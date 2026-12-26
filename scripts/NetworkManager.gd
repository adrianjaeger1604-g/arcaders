extends Node

# Signal für andere Skripte, wenn eine Nachricht vom Handy kommt
signal client_connected(player_id, player_name)
signal client_disconnected(player_id)
signal message_received(player_id, data)
signal character_selected(player_id, character)
signal qr_code_ready(texture: ImageTexture)

# QR-Code Cache (damit alle Szenen sofort 0ms Ladezeit haben)
var cached_qr_texture: ImageTexture = null
var cached_qr_url: String = ""
var qr_is_fetching: bool = false
var cached_local_ip: String = ""

const PORT = 8080
const CONTROLLER_WEB_VERSION = 142
const KahlungVideoCacheScript = preload("res://scripts/minigames/KahlungVideoCache.gd")
const QUIET_PACKET_TYPES: Array[String] = [
	"fw_input",
	"ice_climbers_input",
	"cookie_clickers_clicks_batch",
	"tip_fast_clicks_batch",
	"cookie_clicker_clicks_batch",
	"coockie_clickers_clicks_batch",
	"sudoku_cursor",
	"ping"
]
const HTTP_CACHE_MAX_FILE_BYTES: int = 2097152
const HTTP_MAX_CLIENTS: int = 64
const HTTP_HEADER_MAX_BYTES: int = 16384
const HTTP_GRACE_CLOSE_SEC: float = 0.35
const WS_MAX_PACKETS_PER_FRAME: int = 64
const WS_CONNECTING_TIMEOUT_MS: int = 8000
const WS_CLOSING_TIMEOUT_MS: int = 4000
const WS_IDLE_TIMEOUT_MS: int = 25000

var kahlung_video_cache: Node = null

var server := TCPServer.new()
# Speichert WebSocketPeers, Key = Peer-Objekt oder ID
var peers: Array[WebSocketPeer] = []

# Zuweisung von Peer zu Player ID und direkter Rueckwaerts-Index
var peer_to_player_id = {}
var player_id_to_peer: Dictionary = {}

# Speichert bekannte Spielerdaten nach ID: { 1: {"name": "Adri", "score": 0, "connected": true}, ... }
var player_sessions = {}
var next_player_id = 1
var game_session_id = randi() % 900000 + 100000

# Weltweit aktueller Spiel-Zustand, damit reconnectende Handys direkt das richtige UI sehen
var current_game_state = "waiting"
var current_question = ""
var global_state_version: int = 0
var player_state_versions: Dictionary = {}
var peer_last_rx_ms: Dictionary = {}
var peer_connect_ms: Dictionary = {}
var _server_health_timer: float = 0.0
var _last_peer_sweep_ms: int = 0

# Wird true, sobald die Charakterauswahl abgeschlossen ist. Danach koennen keine
# neuen Spieler mehr beitreten - nur bestehende Spieler duerfen sich wieder einloggen.
var game_locked = false

# Globale Einstellungen (Spieloptionen)
var quiz_questions_count = 5
var minigames_count = 20
var team_assignment_mode: String = "quiz_ranking" # "quiz_ranking" oder "manual"
var quiz_anonymous_answers: bool = false

# Charakter-Texturen vorausschauend laden
var character_textures = {
	"Aaron": preload("res://assets/characters/sprites/spr_aaron_idle_1.png"),
	"Anna": preload("res://assets/characters/sprites/spr_anna_idle_1.png"),
	"Cedi": preload("res://assets/characters/sprites/spr_cedric_idle_1.png"),
	"Cedric": preload("res://assets/characters/sprites/spr_cedric_idle_1.png"),
	"Fenna": preload("res://assets/characters/sprites/spr_fenna_idle_1.png"),
	"Finnja": preload("res://assets/characters/sprites/spr_finnja_idle_1.png"),
	"Halank": preload("res://assets/characters/sprites/spr_halank_idle_1.png"),
	"Ida": preload("res://assets/characters/sprites/spr_ida_idle_1.png"),
	"Jan": preload("res://assets/characters/sprites/spr_jan_idle_1.png"),
	"Janek": preload("res://assets/characters/sprites/spr_janek_idle_1.png"),
	"Joshua": preload("res://assets/characters/sprites/spr_joshua_idle_1.png"),
	"Leonie": preload("res://assets/characters/sprites/spr_leonie_idle_1.png"),
	"Lia": preload("res://assets/characters/sprites/spr_lia_idle_1.png"),
	"Luca": preload("res://assets/characters/sprites/spr_luca_idle_1.png"),
	"Marius": preload("res://assets/characters/sprites/spr_marius_idle_1.png"),
	"Mikka": preload("res://assets/characters/sprites/spr_mikka_idle_1.png"),
	"Miles": preload("res://assets/characters/sprites/spr_miles_idle_1.png"),
	"Paul": preload("res://assets/characters/sprites/spr_paul_idle_1.png"),
	"Philippe": preload("res://assets/characters/sprites/spr_philippe_idle_1.png"),
	"Simon": preload("res://assets/characters/sprites/spr_simon_idle_1.png"),
	"Timo": preload("res://assets/characters/sprites/spr_timo_idle_1.png"),
	"Yannick": preload("res://assets/characters/sprites/spr_yannick_idle_1.png")
}

# Phase 2 Status
var current_minigame_index = -1
var minigame_winners = {} # Dictionary mapping minigame_index -> team_color
var computed_teams = [] # Array von Dicts: [{ "name": "Team 1", "color": Color(...), "players": [p1, p2] }]
var quiz_bonus_points: Dictionary = {} # Mapping player_id (int) -> bonus_points (int: 3, 2, 1)
var current_turn_number = 0 # Strikter Runden-Zaehler fuer Teamauswahl
var current_selecting_team_color = Color(0, 0, 0, 0) # Farbe des auswaehlenden Teams
var is_replaying_minigame = false # Flag ob ein bereits gespieltes Spiel wiederholt wird

# Minigame Pool
var minigame_pool = [
	"res://scenes/minigames/Minigame10Sec.tscn",
	"res://scenes/minigames/MinigameCookieClickers.tscn",
	"res://scenes/minigames/MinigameFireEmblem.tscn",
	"res://scenes/minigames/MinigameIceClimbers.tscn",
	"res://scenes/minigames/MinigameHexagon.tscn",
	"res://scenes/minigames/MinigameBetBuddyExtreme.tscn",
	"res://scenes/minigames/MinigameSchmierig.tscn",
	"res://scenes/minigames/MinigameBrainrod.tscn",
	"res://scenes/minigames/MinigameAnagramm.tscn",
	"res://scenes/minigames/MinigameSizeItUp.tscn",
	"res://scenes/minigames/MinigameSudoku.tscn",
	"res://scenes/minigames/MinigameWanted.tscn",
	"res://scenes/minigames/MinigameKahlungMitLuca.tscn",
	"res://scenes/minigames/MinigameFeuerUndWasser.tscn",
	"res://scenes/minigames/MinigameFrageKuerzen.tscn",
	"res://scenes/minigames/MinigameSmallBlindBigBrain.tscn",
	"res://scenes/minigames/MinigameInReihUndGlied.tscn",
	"res://scenes/minigames/MinigameSafariZone.tscn",
	"res://scenes/minigames/MinigameTerraformingMars.tscn",
	"res://scenes/minigames/MinigameRhythmusEcho.tscn",
	"res://scenes/minigames/MinigameBombenentschaerfung.tscn",
	"res://scenes/minigames/MinigameWellenlaenge.tscn"
]
var board_layout = [] # Array of scene paths, index corresponds to card number

# Eingebauter HTTP-Server fuer controller-web (kein Python noetig)
const HTTP_PORT = 8000
const WEB_ROOT = "res://controller-web"
var http_server := TCPServer.new()
var http_clients: Array = [] # [{ "peer": StreamPeerTCP, "buf": String, "t": float }]
var _http_file_cache: Dictionary = {} # file_path -> { "bytes": PackedByteArray, "mime": String }

const MIME_TYPES = {
	"html": "text/html; charset=utf-8", "htm": "text/html; charset=utf-8",
	"js": "application/javascript; charset=utf-8", "css": "text/css; charset=utf-8",
	"json": "application/json", "png": "image/png", "jpg": "image/jpeg",
	"jpeg": "image/jpeg", "gif": "image/gif", "svg": "image/svg+xml",
	"ico": "image/x-icon", "webp": "image/webp", "mp3": "audio/mpeg",
	"wav": "audio/wav", "ogg": "audio/ogg", "woff": "font/woff", "woff2": "font/woff2",
	"ttf": "font/ttf", "otf": "font/otf"
}

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	start_server()
	_start_local_web_server()
	kahlung_video_cache = KahlungVideoCacheScript.new()
	kahlung_video_cache.name = "KahlungVideoCache"
	add_child(kahlung_video_cache)
	kahlung_video_cache.call_deferred("start_prewarm_all", 2)

func _start_local_web_server():
	if http_server.listen(HTTP_PORT) != OK:
		printerr("Fehler: Konnte Web-Server nicht auf Port %d starten (Port belegt?)" % HTTP_PORT)
		return
	print("Web-Server laeuft auf http://%s:%d" % [get_local_ip(), HTTP_PORT])

func _process_http():
	if http_server.is_listening():
		while http_server.is_connection_available():
			if http_clients.size() >= HTTP_MAX_CLIENTS:
				var oldest: Dictionary = http_clients[0]
				var old_peer: StreamPeerTCP = oldest.get("peer", null)
				if old_peer != null:
					old_peer.disconnect_from_host()
				http_clients.remove_at(0)
			var tcp = http_server.take_connection()
			tcp.set_no_delay(true)
			http_clients.append({"peer": tcp, "buf": "", "t": 0.0, "send_buf": PackedByteArray(), "send_pos": 0, "done_t": -1.0})

	var dt: float = get_process_delta_time()
	for i in range(http_clients.size() - 1, -1, -1):
		var c = http_clients[i]
		var peer: StreamPeerTCP = c["peer"]
		peer.poll()
		var status: int = peer.get_status()
		if status == StreamPeerTCP.STATUS_NONE or status == StreamPeerTCP.STATUS_ERROR:
			http_clients.remove_at(i)
			continue
		c["t"] += dt
		if status == StreamPeerTCP.STATUS_CONNECTING:
			if c["t"] > 5.0:
				peer.disconnect_from_host()
				http_clients.remove_at(i)
			continue

		var done_t: float = float(c.get("done_t", -1.0))
		if done_t >= 0.0:
			done_t += dt
			c["done_t"] = done_t
			if done_t >= HTTP_GRACE_CLOSE_SEC:
				peer.disconnect_from_host()
				http_clients.remove_at(i)
			continue

		var s_buf: PackedByteArray = c["send_buf"]
		if not s_buf.is_empty():
			if _flush_http_send_buf(c, peer):
				c["done_t"] = 0.0
				c["send_buf"] = PackedByteArray()
			elif c["t"] > 15.0:
				peer.disconnect_from_host()
				http_clients.remove_at(i)
			continue

		var avail: int = peer.get_available_bytes()
		if avail > 0:
			var res = peer.get_partial_data(mini(avail, HTTP_HEADER_MAX_BYTES))
			if res[0] == OK:
				c["buf"] += (res[1] as PackedByteArray).get_string_from_utf8()
		if c["buf"].length() > HTTP_HEADER_MAX_BYTES and c["buf"].find("\r\n\r\n") == -1:
			peer.disconnect_from_host()
			http_clients.remove_at(i)
			continue
		if c["buf"].find("\r\n\r\n") != -1:
			_serve_http(c, c["buf"])
			c["buf"] = ""
			c["t"] = 0.0
			if _flush_http_send_buf(c, peer):
				c["done_t"] = 0.0
				c["send_buf"] = PackedByteArray()
		elif c["t"] > 5.0:
			peer.disconnect_from_host()
			http_clients.remove_at(i)

func _flush_http_send_buf(client_entry: Dictionary, peer: StreamPeerTCP) -> bool:
	var s_buf: PackedByteArray = client_entry["send_buf"]
	var s_pos: int = int(client_entry["send_pos"])
	var chunks: int = 0
	while s_pos < s_buf.size() and chunks < 4:
		var chunk_end: int = mini(s_pos + 65536, s_buf.size())
		var res = peer.put_partial_data(s_buf.slice(s_pos, chunk_end))
		var sent_bytes: int = int(res[1])
		if res[0] != OK or sent_bytes <= 0:
			break
		s_pos += sent_bytes
		chunks += 1
	client_entry["send_pos"] = s_pos
	return s_pos >= s_buf.size()

func _serve_http(client_entry: Dictionary, request: String):
	var parts = request.get_slice("\r\n", 0).split(" ")
	var method: String = "GET" if parts.is_empty() else parts[0].to_upper()
	var path = "/" if parts.size() < 2 else parts[1]
	path = path.get_slice("?", 0).get_slice("#", 0).uri_decode()
	if path.ends_with("/"):
		path += "index.html"
	if ".." in path:
		_queue_http(client_entry, 403, "text/plain", "Forbidden".to_utf8_buffer(), false, method == "HEAD")
		return
	var file_path = WEB_ROOT + path
	var is_static_cacheable: bool = not path.ends_with(".html") and not path.ends_with(".htm")
	if _http_file_cache.has(file_path):
		var cached: Dictionary = _http_file_cache[file_path]
		_queue_http(client_entry, 200, str(cached["mime"]), cached["bytes"], is_static_cacheable, method == "HEAD")
		return
	if not FileAccess.file_exists(file_path):
		_queue_http(client_entry, 404, "text/plain", ("Not found: " + path).to_utf8_buffer(), false, method == "HEAD")
		return
	var body = FileAccess.get_file_as_bytes(file_path)
	var mime = MIME_TYPES.get(file_path.get_extension().to_lower(), "application/octet-stream")
	if body.size() <= HTTP_CACHE_MAX_FILE_BYTES:
		_http_file_cache[file_path] = { "bytes": body, "mime": mime }
	_queue_http(client_entry, 200, mime, body, is_static_cacheable, method == "HEAD")

func _queue_http(client_entry: Dictionary, code: int, mime: String, body: PackedByteArray, allow_cache: bool = false, head_only: bool = false):
	var status = {200: "OK", 403: "Forbidden", 404: "Not Found"}.get(code, "OK")
	var cache_hdr: String = "Cache-Control: public, max-age=86400\r\n" if (code == 200 and allow_cache) else "Cache-Control: no-store, no-cache, must-revalidate, max-age=0\r\nPragma: no-cache\r\nExpires: 0\r\n"
	var header = "HTTP/1.1 %d %s\r\nContent-Type: %s\r\nContent-Length: %d\r\n%sConnection: close\r\n\r\n" % [code, status, mime, body.size(), cache_hdr]
	var full_pkt = header.to_utf8_buffer()
	if not head_only:
		full_pkt.append_array(body)
	client_entry["send_buf"] = full_pkt
	client_entry["send_pos"] = 0

func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		http_server.stop()
		server.stop()

func ensure_servers_running():
	if not server.is_listening():
		start_server()
	if not http_server.is_listening():
		_start_local_web_server()
	get_local_ip(true)
	_sweep_stale_peers(Time.get_ticks_msec())

func reset_for_new_game():
	print("NetworkManager: Vollstaendiger Reset fuer NEUES Spiel!")
	ensure_servers_running()
	player_sessions.clear()
	peer_to_player_id.clear()
	player_id_to_peer.clear()
	next_player_id = 1
	game_session_id = randi() % 900000 + 100000
	current_game_state = "join"
	current_question = ""
	global_state_version = 0
	player_state_versions.clear()
	game_locked = false
	current_minigame_index = -1
	minigame_winners.clear()
	computed_teams.clear()
	quiz_bonus_points.clear()
	current_turn_number = 0
	current_selecting_team_color = Color(0, 0, 0, 0)
	is_replaying_minigame = false
	board_layout.clear()
	
	if SaveManager:
		SaveManager.current_save_path = ""
		
	# Alle verbundenen Handys informieren, dass ein komplett neues Spiel gestartet wurde
	broadcast({
		"type": "new_game_started",
		"game_session_id": game_session_id,
		"state": "join"
	})

func generate_board_layout():
	randomize()
	board_layout.clear()
	
	var available_pool = minigame_pool.duplicate()
	var total_cards = minigames_count
	if total_cards == 20:
		available_pool.erase("res://scenes/minigames/Minigame10Sec.tscn")
		available_pool.erase("res://scenes/minigames/MinigameBombenentschaerfung.tscn")
	
	for i in range(total_cards):
		if available_pool.size() > 0:
			# Pick a random game from the pool
			var random_index = randi() % available_pool.size()
			board_layout.append(available_pool[random_index])
			available_pool.remove_at(random_index)
		else:
			# Pool is empty, use placeholder
			board_layout.append("res://scenes/minigames/PlaceholderMinigame.tscn")
			
	# Shuffle the board layout so the order is random
	board_layout.shuffle()

func compute_teams():
	# Wenn die Teams im manuellen Modus bereits durch den Gamemaster festgelegt wurden,
	# behalten wir diese Zuweisung bei.
	if team_assignment_mode == "manual" and not computed_teams.is_empty():
		sync_team_colors_to_players()
		return

	computed_teams.clear()
	
	var players = []
	for p_id in player_sessions:
		var p_data = player_sessions[p_id].duplicate()
		p_data["id"] = p_id
		if p_data.get("character", "") == "" or p_data.get("character", "") == "unknown":
			p_data["character"] = "Cedi"
			player_sessions[p_id]["character"] = "Cedi"
		players.append(p_data)
		
	players.sort_custom(func(a, b): return a.get("score", 0) > b.get("score", 0))
	
	var team_colors = [
		Color(0.95, 0.35, 0.35, 1), # Rot
		Color(0.35, 0.65, 1.0, 1), # Blau
		Color(0.35, 0.85, 0.45, 1), # Gruen
		Color(1.0, 0.9, 0.3, 1), # Gelb
		Color(0.75, 0.45, 0.95, 1), # Lila
		Color(1.0, 0.6, 0.25, 1)  # Orange
	]
	
	var team_color_names = [
		"Team Rot", "Team Blau", "Team Grün", 
		"Team Gelb", "Team Lila", "Team Orange"
	]
	
	var num_players = players.size()
	var team_index = 0
	
	for i in range(ceil(num_players / 2.0)):
		var team_data = {
			"name": team_color_names[team_index % team_color_names.size()],
			"color": team_colors[team_index % team_colors.size()],
			"players": []
		}
		
		# Player 1 (Bester)
		team_data["players"].append(players[i])
		
		# Player 2 (Schlechtester), falls nicht der Mittlere
		if i != (num_players - 1 - i):
			team_data["players"].append(players[num_players - 1 - i])
			
		computed_teams.append(team_data)
		team_index += 1
	sync_team_colors_to_players()

func finalize_quiz_ranking_and_bonus():
	if team_assignment_mode == "manual":
		quiz_bonus_points.clear()
		
		var players = []
		for p_id in player_sessions.keys():
			var p = player_sessions[p_id].duplicate()
			p["id"] = int(p_id)
			players.append(p)
			
		# Sortiere Spieler absteigend nach Quiz-Punkten
		players.sort_custom(func(a, b): return a.get("score", 0) > b.get("score", 0))
		
		# Standard-Sport-Ranking mit Gleichstand-Behandlung (nur für Punkte > 0)
		for p in players:
			var s = p.get("score", 0)
			if s <= 0:
				continue
			var better_count = 0
			for other in players:
				if other.get("score", 0) > s:
					better_count += 1
			var rank = better_count + 1
			var bonus = 0
			if rank == 1:
				bonus = 3
			elif rank == 2:
				bonus = 2
			elif rank == 3:
				bonus = 1
				
			if bonus > 0:
				quiz_bonus_points[int(p["id"])] = bonus
				
		print("[NetworkManager] Quiz-Bonuspunkte für manuelle Teams berechnet: ", quiz_bonus_points)
		
		# Jedem Team die Bonuspunkte seiner Spieler als Start-Gesamtpunkte gutschreiben
		for team in computed_teams:
			var team_total = 0
			for tp in team.get("players", []):
				var pid = int(tp.get("id", -1))
				if pid != -1 and quiz_bonus_points.has(pid):
					team_total += quiz_bonus_points[pid]
					
			for tp in team.get("players", []):
				var pid = int(tp.get("id", -1))
				if pid != -1 and player_sessions.has(pid):
					player_sessions[pid]["score"] = team_total
					send_to_player(pid, {
						"type": "score_update",
						"score": team_total
					})
			print("[NetworkManager] Team '", team.get("name", ""), "' startet mit ", team_total, " Gesamtpunkten.")
	else:
		# Im Quiz-Ranking-Modus gibt es keine Start-Bonuspunkte, das Quiz diente nur der Teambildung
		quiz_bonus_points.clear()
		for pid in player_sessions.keys():
			player_sessions[pid]["score"] = 0
			send_to_player(pid, {
				"type": "score_update",
				"score": 0
			})
		print("[NetworkManager] Quiz-Ranking abgeschlossen: Alle Spieler starten Phase 2 mit 0 Punkten.")

func start_server():
	if server.listen(PORT) != OK:
		printerr("Fehler: Konnte WebSocket-Server nicht auf Port %d starten!" % PORT)
		return
	print("WebSocket Server laeuft auf Port %d" % PORT)

func _process(delta):
	_server_health_timer += delta
	if _server_health_timer >= 2.0:
		_server_health_timer = 0.0
		if not server.is_listening():
			start_server()
		if not http_server.is_listening():
			_start_local_web_server()

	_process_http()
	# Akzeptiere alle neuen TCP-Verbindungen im aktuellen Frame
	if server.is_listening():
		while server.is_connection_available():
			var tcp_peer = server.take_connection()
			tcp_peer.set_no_delay(true) # Schaltet Nagles Algorithmus ab -> 0ms TCP-Buffering
			var ws_peer = WebSocketPeer.new()
			ws_peer.outbound_buffer_size = 262144
			ws_peer.inbound_buffer_size = 262144
			ws_peer.accept_stream(tcp_peer)
			peers.append(ws_peer)
			var now_ms: int = Time.get_ticks_msec()
			peer_last_rx_ms[ws_peer] = now_ms
			peer_connect_ms[ws_peer] = now_ms
			print("Neuer potenzieller Client verbunden")

	poll_network()

func _physics_process(_delta):
	# Poll auch im Physics-Loop, damit Echtzeit-Eingaben sofort im aktuellen Frame verarbeitet werden
	poll_network()

func _detach_peer_at(index: int, peer: WebSocketPeer):
	peers.remove_at(index)
	peer_last_rx_ms.erase(peer)
	peer_connect_ms.erase(peer)
	if peer_to_player_id.has(peer):
		var p_id = peer_to_player_id[peer]
		peer_to_player_id.erase(peer)
		if player_id_to_peer.get(p_id, null) == peer:
			player_id_to_peer.erase(p_id)
		if player_sessions.has(p_id):
			player_sessions[p_id]["connected"] = false
		emit_signal("client_disconnected", p_id)

func _sweep_stale_peers(now_ms: int):
	for i in range(peers.size() - 1, -1, -1):
		var peer: WebSocketPeer = peers[i]
		if peer == null:
			peers.remove_at(i)
			continue
		var st: int = peer.get_ready_state()
		var stale: bool = false
		if st == WebSocketPeer.STATE_CLOSED:
			stale = true
		elif st == WebSocketPeer.STATE_CONNECTING:
			var c_ms: int = int(peer_connect_ms.get(peer, now_ms))
			if now_ms - c_ms > WS_CONNECTING_TIMEOUT_MS:
				stale = true
		elif st == WebSocketPeer.STATE_CLOSING:
			var c_ms2: int = int(peer_connect_ms.get(peer, now_ms))
			var rx_ms2: int = int(peer_last_rx_ms.get(peer, c_ms2))
			if now_ms - rx_ms2 > WS_CLOSING_TIMEOUT_MS:
				stale = true
		elif st == WebSocketPeer.STATE_OPEN:
			var last_rx: int = int(peer_last_rx_ms.get(peer, now_ms))
			if now_ms - last_rx > WS_IDLE_TIMEOUT_MS:
				stale = true
		if stale:
			if st != WebSocketPeer.STATE_CLOSED:
				peer.close(1001, "Timeout")
			_detach_peer_at(i, peer)

func poll_network():
	# Verarbeite existierende Verbindungen
	# Rückwärts durchlaufen, damit wir peers entfernen können
	for i in range(peers.size() - 1, -1, -1):
		var peer = peers[i]
		peer.poll()

		var state = peer.get_ready_state()

		if state == WebSocketPeer.STATE_OPEN:
			var pkt_count: int = 0
			while peer.get_available_packet_count() > 0 and pkt_count < WS_MAX_PACKETS_PER_FRAME:
				var packet = peer.get_packet()
				var packet_string = packet.get_string_from_utf8()
				#print("Raw packet: ", packet_string)
				_handle_packet(peer, packet_string)
				pkt_count += 1

		elif state == WebSocketPeer.STATE_CLOSED:
			print("Client getrennt. Code: ", peer.get_close_code(), ", Grund: ", peer.get_close_reason())
			_detach_peer_at(i, peer)

	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_peer_sweep_ms >= 1000:
		_last_peer_sweep_ms = now_ms
		_sweep_stale_peers(now_ms)

func _handle_packet(peer: WebSocketPeer, data_string: String):
	var json = JSON.new()
	var err = json.parse(data_string)
	if err != OK:
		print("JSON Parse Error: ", json.get_error_message())
		return
		
	var data = json.get_data()
	peer_last_rx_ms[peer] = Time.get_ticks_msec()
	var rcv_type: String = str(data.get("type", "")) if typeof(data) == TYPE_DICTIONARY else ""
	if rcv_type == "ping":
		var pid_ping: int = int(peer_to_player_id.get(peer, -1))
		send_to_peer(peer, {
			"type": "pong",
			"t": data.get("t", 0),
			"sv": global_state_version,
			"psv": int(player_state_versions.get(pid_ping, 0))
		})
		return
	# Debugausgabe ohne hochfrequente Eingabepakete
	if not (rcv_type in QUIET_PACKET_TYPES):
		print("SERVER RCV: ", data)
	
	if typeof(data) == TYPE_DICTIONARY:
		if data.has("type") and data["type"] == "join":
			var client_session_id = int(data.get("game_session_id", 0))
			var is_manual_join: bool = bool(data.get("manual_join", false))

			# Wenn das Handy eine alte Session-ID schickt und wir uns in einer neuen Spiel-Lobby befinden:
			if not is_manual_join and client_session_id != 0 and client_session_id != game_session_id and not game_locked:
				print("Client hat veraltete Game-Session-ID (%d vs %d) -> Sende new_game_started Reset" % [client_session_id, game_session_id])
				send_to_peer(peer, {
					"type": "new_game_started",
					"game_session_id": game_session_id,
					"state": "join"
				})
				return
				
			var player_name = data.get("name", "Unknown").strip_edges()
			
			# Falls dieser Peer vorher an eine andere Spieler-ID gebunden war:
			if peer_to_player_id.has(peer):
				var old_p_id = peer_to_player_id[peer]
				if old_p_id != -1 and player_sessions.has(old_p_id):
					player_sessions[old_p_id]["connected"] = false
				if player_id_to_peer.get(old_p_id, null) == peer:
					player_id_to_peer.erase(old_p_id)
				peer_to_player_id.erase(peer)
			
			# Prüfe, ob es schon eine Session mit diesem Namen gibt (Reconnect / Account-Wechsel, case-insensitive)
			var existing_id = -1
			for id in player_sessions.keys():
				if player_sessions[id]["name"].strip_edges().to_lower() == player_name.to_lower():
					existing_id = id
					break
			
			var p_id = -1
			if existing_id == -1 and game_locked:
				print("Join abgelehnt (Spiel laeuft bereits): ", player_name)
				send_to_peer(peer, {
					"type": "join_rejected",
					"reason": "Dieser Spieler existiert im aktuell laufenden Spiel nicht."
				})
				return
			if existing_id != -1:
				# Session gefunden -> Wiederanmeldung / Wechsel
				p_id = existing_id
				player_sessions[p_id]["connected"] = true
				player_sessions[p_id]["id"] = p_id
				print("Spieler RECONNECT / WECHSEL: ", player_name, " ID: ", p_id)
			else:
				# Neuer Spieler
				p_id = next_player_id
				next_player_id += 1
				player_sessions[p_id] = {
					"id": p_id,
					"name": player_name,
					"score": 0,
					"connected": true,
					"character": ""
				}
				print("Spieler NEU beigetreten: ", player_name, " ID: ", p_id)

			# Säubere alte/tote Peers, die noch dieser p_id zugeordnet waren
			for old_peer in peer_to_player_id.keys():
				if old_peer != peer and peer_to_player_id[old_peer] == p_id:
					peer_to_player_id.erase(old_peer)
					peer_last_rx_ms.erase(old_peer)
					peer_connect_ms.erase(old_peer)
					old_peer.close(1000, "Replaced")
					old_peer.poll()
					peers.erase(old_peer)
			peer_to_player_id[peer] = p_id
			player_id_to_peer[p_id] = peer
			
			# Sende Bestätigung zurück. Dazu auch direkt den aktuellen State und die game_session_id
			var t_info: Dictionary = get_player_team_info(p_id)
			var response = {
				"type": "join_accept",
				"player_id": p_id,
				"name": player_sessions[p_id]["name"],
				"game_session_id": game_session_id,
				"web_version": CONTROLLER_WEB_VERSION,
				"sv": global_state_version,
				"psv": int(player_state_versions.get(p_id, 0)),
				"current_state": current_game_state,
				"question": current_question,
				"score": player_sessions[p_id]["score"],
				"team_name": str(t_info.get("team_name", "")),
				"team_color": str(t_info.get("team_color", ""))
			}
			send_to_peer(peer, response)
			emit_signal("client_connected", p_id, player_sessions[p_id]["name"])
			
		elif data.has("type") and data["type"] == "leave_game":
			var p_id = int(data.get("player_id", -1))
			if p_id == -1 and peer_to_player_id.has(peer):
				p_id = peer_to_player_id[peer]
			if p_id != -1 and player_sessions.has(p_id):
				var p_name = player_sessions[p_id].get("name", "Unbekannt")
				print("Spieler meldet sich ab (Session bleibt gespeichert): ", p_name, " ID: ", p_id)
				player_sessions[p_id]["connected"] = false
				peer_to_player_id.erase(peer)
				if player_id_to_peer.get(p_id, null) == peer:
					player_id_to_peer.erase(p_id)
				emit_signal("client_disconnected", p_id)
			send_to_peer(peer, { "type": "left_game_confirmed" })
			
		elif data.has("type") and data["type"] == "select_character":
			var p_id = int(data.get("player_id", -1))
			if p_id == -1 and peer_to_player_id.has(peer):
				p_id = peer_to_player_id[peer]
			if p_id != -1 and player_sessions.has(p_id):
				var chosen_char = data.get("character", "Cedi")
				if chosen_char == "" or chosen_char == "unknown":
					chosen_char = "Cedi"
				player_sessions[p_id]["character"] = chosen_char
				print("Spieler ", player_sessions[p_id]["name"], " hat Charakter gewaehlt: ", player_sessions[p_id]["character"])
				emit_signal("character_selected", p_id, player_sessions[p_id]["character"])
			else:
				print("ERR: Konnte select_character nicht zuordnen. p_id:", p_id, " player_sessions:", player_sessions)
				
		elif data.has("type") and data["type"] == "sync_request":
			var sync_pid: int = int(peer_to_player_id.get(peer, -1))
			if sync_pid != -1 and player_sessions.has(sync_pid):
				var sync_tinfo: Dictionary = get_player_team_info(sync_pid)
				send_to_player(sync_pid, {
					"type": "team_update",
					"team_name": str(sync_tinfo.get("team_name", "")),
					"team_color": str(sync_tinfo.get("team_color", ""))
				})
				emit_signal("client_connected", sync_pid, player_sessions[sync_pid]["name"])

		else:
			# Eine andere Nachricht (z.B. buzz, quiz_answer, ice_climbers_input)
			# Priorisiere immer den tatsächlich authentifizierten Peer:
			var p_id = peer_to_player_id.get(peer, -1)
			if p_id == -1 and data.has("player_id"):
				p_id = int(data["player_id"])
			emit_signal("message_received", p_id, data)

func get_player_team_info(p_id: int) -> Dictionary:
	var p_session: Dictionary = player_sessions.get(p_id, {})
	var p_name: String = str(p_session.get("name", "")).strip_edges().to_lower()
	for team in computed_teams:
		for p in team.get("players", []):
			var tp_id: int = int(p.get("id", -1))
			var tp_name: String = str(p.get("name", "")).strip_edges().to_lower()
			if tp_id == p_id or (not p_name.is_empty() and tp_name == p_name):
				var col: Color = team.get("color", Color.WHITE)
				return {
					"team_name": str(team.get("name", "")),
					"team_color": "#" + col.to_html(false)
				}
	return { "team_name": "", "team_color": "" }

func sync_team_colors_to_players():
	for p_id in player_id_to_peer.keys():
		var pid_int: int = int(p_id)
		var info: Dictionary = get_player_team_info(pid_int)
		send_to_player(pid_int, {
			"type": "team_update",
			"team_name": str(info.get("team_name", "")),
			"team_color": str(info.get("team_color", ""))
		})

func send_to_peer(peer: WebSocketPeer, message_dict: Dictionary):
	if peer == null or peer.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	var payload := message_dict
	if payload.get("type", "") == "state_change" and not payload.has("web_version"):
		payload = payload.duplicate()
		payload["web_version"] = CONTROLLER_WEB_VERSION
	var json_string = JSON.stringify(payload)
	peer.send_text(json_string)
	peer.poll() # Erzwinge sofortiges Senden

func send_to_player(p_id: int, message_dict: Dictionary):
	var peer: WebSocketPeer = player_id_to_peer.get(p_id, null)
	if peer == null:
		return
	if peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
		var out_payload: Dictionary = message_dict
		var s_type: String = str(message_dict.get("type", ""))
		if s_type == "state_change" or s_type.ends_with("_countdown"):
			var next_psv: int = int(player_state_versions.get(p_id, 0)) + 1
			player_state_versions[p_id] = next_psv
			out_payload = message_dict.duplicate()
			out_payload["psv"] = next_psv
			out_payload["sv"] = global_state_version
		send_to_peer(peer, out_payload)
	else:
		player_id_to_peer.erase(p_id)
		peer_to_player_id.erase(peer)

func send_raw_text_to_player(p_id: int, json_string: String):
	var peer: WebSocketPeer = player_id_to_peer.get(p_id, null)
	if peer == null:
		return
	if peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
		peer.send_text(json_string)
		peer.poll()
	else:
		player_id_to_peer.erase(p_id)
		peer_to_player_id.erase(peer)

func kick_player(p_id: int):
	if player_sessions.has(p_id):
		# Client benachrichtigen
		send_to_player(p_id, {"type": "kicked"})
		
		# Verbindung schließen
		var peer: WebSocketPeer = player_id_to_peer.get(p_id, null)
		if peer != null:
			peer_to_player_id.erase(peer)
			player_id_to_peer.erase(p_id)
			peer_last_rx_ms.erase(peer)
			peer.close(1000, "Kicked")
				
		# Session entfernen
		player_sessions.erase(p_id)
		emit_signal("client_disconnected", p_id)
		print("Spieler ", p_id, " wurde gekickt.")

func broadcast(message_dict: Dictionary):
	var payload: Dictionary = message_dict
	var b_type: String = str(payload.get("type", ""))
	var duplicated: bool = false
	# Wenn wir den state broadcasten, sichern wir ihn intern für spätere Reconnects!
	if b_type == "state_change":
		if payload.has("state"):
			current_game_state = payload["state"]
		if payload.has("question"):
			current_question = payload["question"]
		if not payload.has("web_version"):
			payload = payload.duplicate()
			duplicated = true
			payload["web_version"] = CONTROLLER_WEB_VERSION
	if b_type == "state_change" or b_type.ends_with("_countdown") or b_type == "buzzer_locked" or b_type == "buzzer_unlocked":
		global_state_version += 1
		if not duplicated:
			payload = payload.duplicate()
			duplicated = true
		payload["sv"] = global_state_version

	var json_string = JSON.stringify(payload)
	var sent_count = 0
	for peer in peers:
		if peer != null and peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
			peer.send_text(json_string)
			peer.poll() # Erzwinge sofortiges Senden
			sent_count += 1
			
	if message_dict.has("type") and message_dict["type"] == "state_change":
		print("DEBUG: state_change '", current_game_state, "' broadcasted to ", sent_count, " peers.")

# ==============================================================================
#                      NETZWERK-IP & QR-CODE HELPER
# ==============================================================================

# Ermittelt die lokale IP stabil und prueft bei Bedarf gegen aktuelle Interfaces
func get_local_ip(force_refresh: bool = false) -> String:
	var all_ips = IP.get_local_addresses()
	if not force_refresh and cached_local_ip != "" and cached_local_ip != "localhost" and (cached_local_ip in all_ips):
		return cached_local_ip

	var prev_ip: String = cached_local_ip
	var resolved_ip: String = ""
	var candidates_192: Array[String] = []
	var candidates_10: Array[String] = []
	var candidates_172: Array[String] = []

	for ip in all_ips:
		# Nur IPv4
		if not ip.contains(".") or ip.contains(":"):
			continue
		if ip.ends_with(".1") or ip.ends_with(".255") or ip.begins_with("127.") or ip.begins_with("169.254."):
			continue
		# Virtuelle Interfaces ausschließen (VirtualBox 192.168.56.x, Windows Hotspot etc.)
		if ip.begins_with("192.168.56.") or ip.begins_with("192.168.137."):
			continue

		if ip.begins_with("192.168."):
			candidates_192.append(ip)
		elif ip.begins_with("10."):
			candidates_10.append(ip)
		elif ip.begins_with("172."):
			candidates_172.append(ip)

	# Priorität 1: Echtes Heimnetzwerk WLAN/LAN (192.168.x.x)
	if not candidates_192.is_empty():
		resolved_ip = candidates_192[0]
	# Priorität 2: 10.x.x.x Firmen/Uni-Netzwerk
	elif not candidates_10.is_empty():
		resolved_ip = candidates_10[0]
	# Priorität 3: 172.x.x.x
	elif not candidates_172.is_empty():
		resolved_ip = candidates_172[0]
	else:
		resolved_ip = "localhost"

	if resolved_ip != prev_ip:
		cached_qr_texture = null
		cached_qr_url = ""
	cached_local_ip = resolved_ip
	return cached_local_ip

# Gibt die einheitliche Web-Controller URL zurück (ohne dynamische Millisekunden)
func get_join_url() -> String:
	var ip = get_local_ip()
	return "http://" + ip + ":" + str(HTTP_PORT) + "/?ip=" + ip

# Liefert den QR Code sofort zurück (RAM-Cache oder Festplatten-Cache), oder fordert ihn einmalig an
func get_or_request_qr_code(http_req: HTTPRequest = null) -> ImageTexture:
	ensure_servers_running()
	var current_url = get_join_url()
	
	# 1. Texture bereits im RAM?
	if cached_qr_texture != null and cached_qr_url == current_url:
		return cached_qr_texture
		
	# 2. Auf Festplatte als PNG zwischengespeichert?
	var cache_file_path = "user://cached_qr.png"
	var url_file_path = "user://cached_qr_url.txt"
	if FileAccess.file_exists(cache_file_path) and FileAccess.file_exists(url_file_path):
		var saved_url = FileAccess.get_file_as_string(url_file_path).strip_edges()
		if saved_url == current_url:
			var img = Image.new()
			if img.load(cache_file_path) == OK:
				cached_qr_texture = ImageTexture.create_from_image(img)
				cached_qr_url = current_url
				print("NetworkManager: QR Code blitzschnell (0ms) aus lokalem Festplatten-Cache geladen!")
				return cached_qr_texture
				
	# 3. Falls noch nicht gecacht: Im Hintergrund anfordern (nur einmal!)
	if http_req and not qr_is_fetching:
		qr_is_fetching = true
		cached_qr_url = current_url
		var api_url = "https://api.qrserver.com/v1/create-qr-code/?size=300x300&data=" + current_url.uri_encode()
		http_req.timeout = 5.0
		if not http_req.request_completed.is_connected(_on_internal_qr_completed):
			http_req.request_completed.connect(_on_internal_qr_completed)
		http_req.request(api_url)
		
	return null

func _on_internal_qr_completed(result, response_code, headers, body):
	qr_is_fetching = false
	if result == HTTPRequest.RESULT_SUCCESS and response_code == 200:
		var image = Image.new()
		if image.load_png_from_buffer(body) == OK:
			cached_qr_texture = ImageTexture.create_from_image(image)
			image.save_png("user://cached_qr.png")
			var f = FileAccess.open("user://cached_qr_url.txt", FileAccess.WRITE)
			if f:
				f.store_string(cached_qr_url)
				f.close()
			print("NetworkManager: QR Code erfolgreich geladen und fuer zukuenftige Starts gecacht!")
			emit_signal("qr_code_ready", cached_qr_texture)
			return
			
	print("NetworkManager: Warnung: Konnte QR Code von qrserver nicht laden (HTTP %s)." % str(response_code))
