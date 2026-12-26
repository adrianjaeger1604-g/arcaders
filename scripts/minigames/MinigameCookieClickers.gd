extends Control

const MinigameResultHelper = preload("res://scripts/minigames/MinigameResultHelper.gd")

@onready var players_list = $CenterContainer/VBox/PlayersList
@onready var status_label = $CenterContainer/VBox/StatusLabel
@onready var start_btn = $CenterContainer/VBox/StartGameButton
@onready var close_btn = $CenterContainer/VBox/CloseRoundButton
@onready var back_btn = $CenterContainer/VBox/BackButton
@onready var score_container = get_node_or_null("ScoreContainer")
@onready var pixel_back_btn = get_node_or_null("PixelBackButton")
@onready var bg_tilemap = get_node_or_null("BackgroundTileMap")

var gameplay_bg: TextureRect = null
var gameplay_dim: ColorRect = null

var phase: String = "intro" # intro -> countdown -> play -> await_final -> end / deathmatch_ready
var countdown_time: float = 3.0
var play_time_left: float = 15.0

var player_clicks: Dictionary = {} # Speichert: { player_id: int_click_count }
var round_timer: Timer

var is_deathmatch: bool = false
var deathmatch_round: int = 0
var deathmatch_teams: Array = []
var deathmatch_player_ids: Array[int] = []
var _result_tween: Tween = null

@onready var max_expected_clicks = 120 # Grobe Schätzung für UI-Balkenskalierung

func _load_texture_safe(res_path: String) -> Texture2D:
	if FileAccess.file_exists(res_path):
		var bytes = FileAccess.get_file_as_bytes(res_path)
		if not bytes.is_empty():
			var img = Image.new()
			if img.load_jpg_from_buffer(bytes) == OK or img.load_png_from_buffer(bytes) == OK:
				return ImageTexture.create_from_image(img)
	if ResourceLoader.exists(res_path):
		var t = load(res_path)
		if t is Texture2D:
			return t
	return null

func _setup_gameplay_background():
	var tex = _load_texture_safe("res://assets/minigames/cookie_clickers/bakery_bg.jpg")
	if tex == null:
		tex = _load_texture_safe("res://assets/minigames/coockie_clickers/bakery_bg.jpg")
	if tex == null:
		tex = _load_texture_safe("res://assets/minigames/tip_fast/bakery_bg.jpg")
		
	gameplay_bg = TextureRect.new()
	gameplay_bg.name = "GameplayBackground"
	gameplay_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	gameplay_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gameplay_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	gameplay_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	gameplay_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gameplay_bg.texture = tex
	gameplay_bg.visible = false
	add_child(gameplay_bg)
	
	var insert_idx = 1
	if bg_tilemap:
		insert_idx = bg_tilemap.get_index() + 1
	move_child(gameplay_bg, insert_idx)
	
	# Tönung für optimalen Kontrast von Countdown, Timer & Spieler-Balken auf dem hellen Bäckerei-Hintergrund
	gameplay_dim = ColorRect.new()
	gameplay_dim.name = "GameplayDim"
	gameplay_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	gameplay_dim.color = Color(0.04, 0.03, 0.02, 0.45)
	gameplay_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gameplay_dim.visible = false
	add_child(gameplay_dim)
	move_child(gameplay_dim, insert_idx + 1)

func _ready():
	AudioManager.play_music("cookie_clickers")
	_setup_gameplay_background()
	NetworkManager.message_received.connect(_on_message_received)
	NetworkManager.client_connected.connect(_on_client_reconnected)
	start_btn.pressed.connect(_on_start_pressed)
	back_btn.pressed.connect(_on_back_pressed)
	if pixel_back_btn:
		if "auto_return_to_main_board" in pixel_back_btn and pixel_back_btn.auto_return_to_main_board:
			# PixelBackButton führt cancel_and_return_to_board bereits selbstständig aus
			pass
		else:
			pixel_back_btn.pressed.connect(_on_back_pressed)
	_connect_buttons_sfx(self)
	
	status_label.text = "Erkläre die Regeln... Warten auf Start."
	status_label.visible = false
	players_list.visible = false
	# Handys in der Warteschlange lassen
	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting"
	})
	
	round_timer = Timer.new()
	round_timer.timeout.connect(_on_timer_tick)
	round_timer.wait_time = 0.1 # Tick alle 100ms für smoothe Anzeige
	add_child(round_timer)

func _connect_buttons_sfx(node: Node):
	if node is BaseButton:
		node.pressed.connect(func(): AudioManager.play_sfx("button_press"))
	for child in node.get_children():
		_connect_buttons_sfx(child)

func _on_start_pressed():
	if phase != "intro" and phase != "deathmatch_ready":
		return
	AudioManager.play_music("cookie_clickers")
	if _result_tween and _result_tween.is_valid():
		_result_tween.kill()
		_result_tween = null
	if pixel_back_btn:
		pixel_back_btn.visible = true
	phase = "countdown"
	countdown_time = 3.0
	play_time_left = 15.0
	start_btn.visible = false
	back_btn.visible = false
	players_list.visible = false
	for child in players_list.get_children():
		child.queue_free()

	status_label.visible = true
	status_label.text = "3"
	status_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
	status_label.add_theme_font_size_override("font_size", 128)
	AudioManager.play_sfx("countdown_321go")
	
	# Knackige Outlines & Schatten für perfekte Lesbarkeit auf dem Bäckerei-Hintergrund
	status_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	status_label.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.02, 0.95))
	status_label.add_theme_constant_override("outline_size", 16)
	status_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	status_label.add_theme_constant_override("shadow_offset_x", 4)
	status_label.add_theme_constant_override("shadow_offset_y", 4)
	
	# Bäckerei-Hintergrund nach der Erklärseite für das laufende Spiel aktivieren
	if bg_tilemap:
		bg_tilemap.visible = false
	if gameplay_bg:
		gameplay_bg.visible = true
	if gameplay_dim:
		gameplay_dim.visible = true
	
	# Initialisiere teilnehmende Spieler mit 0 Klicks
	player_clicks.clear()
	for p_id in _get_eligible_player_ids():
		player_clicks[p_id] = 0
	
	# Handys bereits auf den Keks-Bildschirm schalten, aber DEAKTIVIERT!
	_send_to_eligible({
		"type": "state_change",
		"state": "minigame_cookie_clickers",
		"enabled": false,
		"countdown_text": "3",
		"remaining_ms": int(round(maxf(0.0, countdown_time) * 1000.0))
	})
	if is_deathmatch:
		_send_inactive_to_eliminated()
		$CenterContainer/VBox/Title.text = "DEATHMATCH" if deathmatch_round <= 1 else ("DEATHMATCH: RUNDE %d" % deathmatch_round)
		$CenterContainer/VBox/Title.visible = true
		$CenterContainer/VBox/Title.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))
		$CenterContainer/VBox/Title.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.02, 0.95))
		$CenterContainer/VBox/Title.add_theme_constant_override("outline_size", 12)
		_update_deathmatch_score_bar()
	else:
		$CenterContainer/VBox/Title.visible = false
		if score_container:
			score_container.visible = false

	round_timer.start()

	# Intro Explanation Screen Label ausblenden
	var inst_box = get_node_or_null("CenterContainer/VBox/InstructionContainer")
	if inst_box:
		inst_box.visible = false
	elif has_node("CenterContainer/VBox/Instruction"):
		$CenterContainer/VBox/Instruction.visible = false

func _on_timer_tick():
	if phase == "countdown":
		countdown_time -= 0.1
		var new_text = ""
		if countdown_time > 2.0:
			new_text = "3"
		elif countdown_time > 1.0:
			new_text = "2"
		elif countdown_time > 0.0:
			new_text = "1"
		else:
			new_text = "GO!"
			
		if new_text != "GO!" and new_text != status_label.text:
			status_label.text = new_text
			_send_to_eligible({
				"type": "cookie_clickers_countdown",
				"countdown_text": new_text,
				"remaining_ms": int(round(maxf(0.0, countdown_time) * 1000.0))
			})
		elif new_text == "GO!" and phase == "countdown":
			phase = "play"
			play_time_left = 15.0
			status_label.text = "GO!"
			status_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.2))
			status_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
			
			# Jetzt die teilnehmenden Handys freischalten
			_send_to_eligible({
				"type": "state_change",
				"state": "minigame_cookie_clickers",
				"enabled": true,
				"countdown_text": "GO!"
			})
			
	elif phase == "play":
		var prev_sec = ceil(play_time_left)
		play_time_left -= 0.1
		var curr_sec = ceil(play_time_left)
		if curr_sec != prev_sec and curr_sec >= 0:
			AudioManager.play_sfx("timer_tick")
			
		if play_time_left > 14.2:
			status_label.text = "GO!"
		else:
			status_label.text = "%.1f" % play_time_left
		
		if play_time_left <= 0:
			round_timer.stop()
			phase = "await_final"
			status_label.text = "STOP!"
			
			# Sofort Handys sperren und zur finalen Klick-Übermittlung auffordern
			_send_to_eligible({
				"type": "state_change",
				"state": "minigame_cookie_clickers",
				"enabled": false,
				"countdown_text": "STOP!"
			})
			
			# Kurze Gnadenfrist (0.35s), damit die letzten WebSocket-Pakete der Handys garantiert eintreffen
			var timer = get_tree().create_timer(0.35)
			timer.timeout.connect(func():
				if phase == "await_final":
					phase = "end"
					_end_game()
			)

func _on_message_received(player_id, data):
	var msg_type = data.get("type", "")
	var is_click_msg = msg_type in [
		"cookie_clickers_click", "tip_fast_click", "cookie_clicker_click", "coockie_clickers_click",
		"cookie_clickers_clicks_batch", "tip_fast_clicks_batch", "cookie_clicker_clicks_batch", "coockie_clickers_clicks_batch"
	]
	if is_click_msg and (phase == "play" or phase == "await_final"):
		var pid: int = int(player_id)
		if not _is_player_eligible(pid):
			return
		if not player_clicks.has(pid):
			player_clicks[pid] = 0
			
		if data.has("total_clicks"):
			var tot = int(data.get("total_clicks", 0))
			if tot > player_clicks[pid]:
				player_clicks[pid] = tot
		else:
			var clicks_delta = int(data.get("clicks", 1))
			player_clicks[pid] += clicks_delta

func _update_player_ui(p_id, text_to_show):
	var node_name = "Player_" + str(p_id)
	var label = players_list.get_node_or_null(node_name)
	
	if label == null:
		label = Label.new()
		label.name = node_name
		label.add_theme_font_size_override("font_size", 28)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		players_list.add_child(label)
		
	label.text = text_to_show

func _get_player_id(player_dict: Dictionary) -> int:
	if player_dict.has("id"):
		return int(player_dict["id"])
	for pid in NetworkManager.player_sessions.keys():
		if NetworkManager.player_sessions[pid].get("name") == player_dict.get("name"):
			return int(pid)
	return -1

func _get_team_for_player(p_id: int) -> Dictionary:
	for team in NetworkManager.computed_teams:
		for player in team.get("players", []):
			if _get_player_id(player) == p_id:
				return team
	return {}

func _is_player_eligible(p_id: int) -> bool:
	if not is_deathmatch:
		return true
	return p_id in deathmatch_player_ids

func _get_eligible_player_ids() -> Array[int]:
	var ids: Array[int] = []
	if not is_deathmatch:
		for raw_pid in NetworkManager.player_sessions.keys():
			ids.append(int(raw_pid))
		return ids
	for pid in deathmatch_player_ids:
		if NetworkManager.player_sessions.has(pid):
			ids.append(pid)
	return ids

func _send_to_eligible(payload: Dictionary):
	if not is_deathmatch:
		NetworkManager.broadcast(payload)
		return
	for pid in _get_eligible_player_ids():
		NetworkManager.send_to_player(pid, payload)

func _send_inactive_to_eliminated():
	if not is_deathmatch:
		return
	for raw_pid in NetworkManager.player_sessions.keys():
		var pid: int = int(raw_pid)
		if not _is_player_eligible(pid):
			NetworkManager.send_to_player(pid, {
				"type": "state_change",
				"state": "inactive",
				"title": "DEATHMATCH",
				"message": "Deathmatch! Nur die führenden Teams spielen um den Sieg."
			})

func _update_deathmatch_score_bar():
	if not score_container:
		return
	for child in score_container.get_children():
		child.queue_free()
	if not is_deathmatch or NetworkManager.computed_teams.is_empty():
		score_container.visible = false
		return
	score_container.visible = true

	var dm_names: Array[String] = []
	for t in deathmatch_teams:
		dm_names.append(str(t.get("name", "")))

	for team in NetworkManager.computed_teams:
		var t_name: String = str(team.get("name", "Team"))
		var t_col: Color = team.get("color", Color.WHITE)
		var in_dm: bool = t_name in dm_names

		var badge: PanelContainer = PanelContainer.new()
		badge.custom_minimum_size = Vector2(0, 46)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color(0.08, 0.09, 0.14, 0.92)
		style.border_color = t_col
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		style.content_margin_left = 14.0
		style.content_margin_right = 14.0
		style.content_margin_top = 6.0
		style.content_margin_bottom = 6.0
		badge.add_theme_stylebox_override("panel", style)

		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_theme_constant_override("separation", 8)
		badge.add_child(hbox)

		var dot: ColorRect = ColorRect.new()
		dot.custom_minimum_size = Vector2(14, 14)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.color = t_col
		hbox.add_child(dot)

		var name_lbl: Label = Label.new()
		name_lbl.text = t_name
		name_lbl.add_theme_font_size_override("font_size", 18)
		name_lbl.add_theme_color_override("font_color", t_col)
		hbox.add_child(name_lbl)

		var sep: Label = Label.new()
		sep.text = "|"
		sep.add_theme_font_size_override("font_size", 18)
		sep.add_theme_color_override("font_color", Color(0.55, 0.6, 0.7))
		hbox.add_child(sep)

		var status_lbl: Label = Label.new()
		status_lbl.text = "IM DEATHMATCH" if in_dm else "RAUS"
		status_lbl.add_theme_font_size_override("font_size", 18)
		status_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35) if in_dm else Color(0.75, 0.78, 0.85))
		hbox.add_child(status_lbl)

		if not in_dm:
			badge.modulate = Color(0.4, 0.4, 0.4, 0.45)

		score_container.add_child(badge)

func _end_game():
	$CenterContainer/VBox/Title.text = "Deathmatch Ergebnis" if is_deathmatch else "Ergebnis"
	$CenterContainer/VBox/Title.visible = true
	$CenterContainer/VBox/Title.remove_theme_color_override("font_color")
	$CenterContainer/VBox/Title.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.02, 0.95))
	$CenterContainer/VBox/Title.add_theme_constant_override("outline_size", 12)
	players_list.visible = true
	if is_deathmatch:
		_update_deathmatch_score_bar()
	
	var inst_box = get_node_or_null("CenterContainer/VBox/InstructionContainer")
	if inst_box:
		inst_box.visible = false
	
	status_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
	status_label.add_theme_font_size_override("font_size", 40)
	status_label.text = "ZEIT ABGELAUFEN!"
	status_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	status_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	status_label.add_theme_constant_override("outline_size", 8)
	status_label.remove_theme_color_override("font_shadow_color")
	status_label.remove_theme_constant_override("shadow_offset_x")
	status_label.remove_theme_constant_override("shadow_offset_y")
	status_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	status_label.add_theme_constant_override("shadow_offset_x", 0)
	status_label.add_theme_constant_override("shadow_offset_y", 0)
	close_btn.visible = false
	back_btn.visible = false
	start_btn.visible = false
	
	if player_clicks.is_empty():
		NetworkManager.broadcast({
			"type": "state_change",
			"state": "waiting"
		})
		status_label.text = "Niemand hat teilgenommen!"
		status_label.modulate.a = 1.0
		back_btn.visible = true
		return
		
	# Finde alle Bestplatzierten (Meiste Klicks)
	var best_clicks: int = -1
	for p_id in player_clicks:
		var clicks: int = int(player_clicks[p_id])
		if clicks > best_clicks:
			best_clicks = clicks
			
	var top_player_ids: Array[int] = []
	for p_id in player_clicks:
		if int(player_clicks[p_id]) == best_clicks:
			top_player_ids.append(int(p_id))
			
	# Update max_expected für Balkenskalierung
	max_expected_clicks = max(10, best_clicks)
			
	# Lösche alte Platzhalter
	for child in players_list.get_children():
		child.queue_free()
		
	# Zeige animierte Balken (Wie im Leaderboard)
	var sorted_players = []
	for p_id in player_clicks:
		sorted_players.append({"id": int(p_id), "clicks": int(player_clicks[p_id])})
		
	# Spieler in Join-Reihenfolge anzeigen (nicht nach Klicks sortieren,
	# damit man nicht vorab sieht, wer gewonnen hat!)
	sorted_players.sort_custom(func(a, b): return a["id"] < b["id"])
	
	# 1 Spalte zentriert für bis zu 4 Spieler, ab 5 Spieler 2 Spalten (wie im Leaderboard)
	players_list.columns = 2 if sorted_players.size() > 4 else 1
	players_list.add_theme_constant_override("v_separation", 16)
	players_list.add_theme_constant_override("h_separation", 36 if players_list.columns == 2 else 20)
	
	var bar_max_clicks: int = max(1, best_clicks)
	
	# Führende Teams bestimmen
	var tied_teams: Array = []
	var tied_team_names: Array[String] = []
	for pid in top_player_ids:
		var t_dict: Dictionary = _get_team_for_player(pid)
		if not t_dict.is_empty():
			var t_name: String = str(t_dict.get("name", ""))
			if not (t_name in tied_team_names):
				tied_team_names.append(t_name)
				tied_teams.append(t_dict)
				
	var is_tie: bool = false
	if not NetworkManager.computed_teams.is_empty():
		is_tie = tied_teams.size() > 1
	else:
		is_tie = top_player_ids.size() > 1
		
	# Aufsteigender Spannungs-Sound synchron zu den Balken
	if best_clicks > 0:
		AudioManager.play_rising_sfx(MinigameResultHelper.RISE_DURATION)
	
	var i: int = 0
	for p_data in sorted_players:
		var should_celebrate: bool = (not is_tie) and (int(p_data["id"]) in top_player_ids)
		_create_result_bar(int(p_data["id"]), int(p_data["clicks"]), i, should_celebrate, bar_max_clicks)
		i += 1
		
	var reveal_delay: float = (MinigameResultHelper.RISE_DURATION + 0.1) if best_clicks > 0 else 0.4
	if _result_tween and _result_tween.is_valid():
		_result_tween.kill()
		
	if is_tie:
		# Gleichstand auf Platz 1: Deathmatch vorbereiten
		phase = "deathmatch_ready"
		is_deathmatch = true
		deathmatch_round += 1
		deathmatch_teams = tied_teams
		deathmatch_player_ids.clear()
		if not tied_teams.is_empty():
			for t in tied_teams:
				for p in t.get("players", []):
					var member_id: int = _get_player_id(p)
					if member_id != -1 and not (member_id in deathmatch_player_ids):
						deathmatch_player_ids.append(member_id)
		else:
			for pid in top_player_ids:
				deathmatch_player_ids.append(pid)
				
		# Handys im Status halten: Teilnehmer warten auf Start, Ausgeschiedene direkt sperren
		_send_to_eligible({
			"type": "state_change",
			"state": "waiting",
			"title": "DEATHMATCH",
			"message": "Gleichstand! Gleich startet das Deathmatch."
		})
		_send_inactive_to_eliminated()
		
		var display_tied: Array[String] = []
		if not tied_team_names.is_empty():
			display_tied = tied_team_names
		else:
			for pid in top_player_ids:
				if NetworkManager.player_sessions.has(pid):
					display_tied.append(str(NetworkManager.player_sessions[pid].get("name", "Spieler")))
				else:
					display_tied.append("Spieler %d" % pid)
					
		status_label.text = "GLEICHSTAND! DEATHMATCH: %s (%d Klicks)" % [", ".join(display_tied), best_clicks]
		status_label.add_theme_font_size_override("font_size", 34)
		status_label.add_theme_color_override("font_color", Color(1.0, 0.38, 0.38))
		status_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
		status_label.add_theme_constant_override("outline_size", 10)
		status_label.modulate = Color(1.0, 1.0, 1.0, 0.0)
		start_btn.text = "DEATHMATCH STARTEN"
		start_btn.visible = false
		
		_result_tween = create_tween()
		_result_tween.tween_interval(reveal_delay)
		_result_tween.tween_callback(func():
			AudioManager.play_sfx("timer_tick")
			_update_deathmatch_score_bar()
			start_btn.visible = true
		)
		_result_tween.tween_property(status_label, "modulate:a", 1.0, 0.4)
		return
		
	# Eindeutiges Gewinner-Team ermittelt
	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting"
	})
	
	var winning_team = tied_teams[0] if not tied_teams.is_empty() else null
	if winning_team != null:
		var winner_names: Array[String] = []
		for pid in top_player_ids:
			if NetworkManager.player_sessions.has(pid):
				winner_names.append(str(NetworkManager.player_sessions[pid].get("name", "Spieler")))
		var p_name_str: String = " & ".join(winner_names) if not winner_names.is_empty() else str(winning_team.get("name", "Team"))
		status_label.text = "Gewinner: %s (%s) mit %d Klicks!" % [p_name_str, str(winning_team["name"]), best_clicks]
		status_label.add_theme_font_size_override("font_size", 38)
		status_label.add_theme_color_override("font_color", winning_team["color"])
		status_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
		status_label.add_theme_constant_override("outline_size", 10)
		status_label.remove_theme_color_override("font_shadow_color")
		status_label.remove_theme_constant_override("shadow_offset_x")
		status_label.remove_theme_constant_override("shadow_offset_y")
		status_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		status_label.add_theme_constant_override("shadow_offset_x", 0)
		status_label.add_theme_constant_override("shadow_offset_y", 0)
		
		# Verstecke das Label initial, um es am Ende der Animation einzublenden (in reiner Teamfarbe ohne Farbstich)
		status_label.modulate = Color(1.0, 1.0, 1.0, 0.0)
		
		_result_tween = create_tween()
		_result_tween.tween_interval(reveal_delay)
		_result_tween.tween_callback(func(): 
			AudioManager.play_sfx("confetti-pop-sound-effect")
			if winning_team.has("players"):
				for p in winning_team["players"]:
					if p.has("character"):
						AudioManager.play_character_sfx(p["character"], "win")
			back_btn.visible = true
		)
		_result_tween.tween_property(status_label, "modulate:a", 1.0, 0.4)
		
		# Punkt an das Team vergeben
		if NetworkManager.current_minigame_index != -1:
			var points = 2
			if NetworkManager.current_selecting_team_color == winning_team["color"]:
				points = 3
			
			NetworkManager.minigame_winners[NetworkManager.current_minigame_index] = {
				"color": winning_team["color"],
				"points": points,
				"selecting_color": NetworkManager.current_selecting_team_color
			}
			
			for p in winning_team.get("players", []):
				var p_id = _get_player_id(p)
				if p_id != -1 and NetworkManager.player_sessions.has(p_id):
					NetworkManager.player_sessions[p_id]["score"] += points
					
			print("Minigame " + str(NetworkManager.current_minigame_index) + " gewonnen von " + winning_team["name"] + " (+" + str(points) + " Punkte)")
	else:
		var solo_pid: int = top_player_ids[0] if not top_player_ids.is_empty() else -1
		if solo_pid != -1 and NetworkManager.player_sessions.has(solo_pid):
			status_label.text = "Gewinner: %s mit %d Klicks!" % [str(NetworkManager.player_sessions[solo_pid].get("name", "Spieler")), best_clicks]
		else:
			status_label.text = "Kein Gewinner-Team ermittelt?"
		status_label.modulate.a = 1.0
		back_btn.visible = true

func _create_result_bar(p_id: int, clicks: int, index: int, should_celebrate: bool, max_val: int):
	var p_name = NetworkManager.player_sessions[p_id]["name"] if NetworkManager.player_sessions.has(p_id) else "Unbekannt"
	var team_color = MinigameResultHelper.get_player_team_color(p_id)
	var is_two_cols = players_list.columns == 2
	
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10 if is_two_cols else 12)
	
	var left_box_w = 110 if is_two_cols else 130
	var bar_w = 320 if is_two_cols else 460
	
	var left_box = HBoxContainer.new()
	left_box.alignment = BoxContainer.ALIGNMENT_CENTER
	left_box.custom_minimum_size = Vector2(left_box_w, 0)
	
	var char_name_vbox = VBoxContainer.new()
	char_name_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	char_name_vbox.custom_minimum_size = Vector2(left_box_w, 0)
	char_name_vbox.add_theme_constant_override("separation", 4)
	
	# Char Holder für freies Springen (ohne Layout-Verschiebung)
	var char_holder = Control.new()
	char_holder.custom_minimum_size = Vector2(64, 64)
	char_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var char_icon = TextureRect.new()
	char_icon.size = Vector2(64, 64)
	char_icon.position = Vector2.ZERO
	char_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	char_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	char_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	
	var character_name = ""
	if NetworkManager.player_sessions.has(p_id):
		character_name = NetworkManager.player_sessions[p_id].get("character", "")
	if character_name == "" or not NetworkManager.character_textures.has(character_name):
		character_name = "Cedi"
	if NetworkManager.character_textures.has(character_name):
		char_icon.texture = NetworkManager.character_textures[character_name]
	char_holder.add_child(char_icon)
	char_name_vbox.add_child(char_holder)
	
	var name_label = Label.new()
	name_label.text = p_name
	name_label.add_theme_font_size_override("font_size", 18 if is_two_cols else 22)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.custom_minimum_size = Vector2(left_box_w, 0)
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	name_label.add_theme_constant_override("outline_size", 6)
	char_name_vbox.add_child(name_label)
	
	left_box.add_child(char_name_vbox)
	row.add_child(left_box)
	
	# Styled Progress Bar in Teamfarbe
	var bar_data = MinigameResultHelper.create_styled_bar(max_val, team_color, Vector2(bar_w, 40))
	var bar = bar_data["bar"]
	var score_label = bar_data["label"]
	score_label.text = "0 Klicks"
	score_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	score_label.add_theme_constant_override("outline_size", 6)
	row.add_child(bar_data["container"])
	
	# Symmetrischer Ausgleichs-Spacer rechts NUR bei 1 Spalte
	if not is_two_cols:
		var right_spacer = MinigameResultHelper.create_balancing_spacer(left_box.custom_minimum_size.x)
		row.add_child(right_spacer)
	
	players_list.add_child(row)
	
	# Balken-Animation (alle starten synchron und steigen gleich schnell)
	var duration = MinigameResultHelper.RISE_DURATION * (float(clicks) / float(max_val))
	if clicks > 0:
		var tween = create_tween().set_parallel(true)
		tween.tween_property(bar, "value", float(clicks), duration).set_trans(Tween.TRANS_LINEAR)
		tween.tween_method(func(val: float): score_label.text = str(int(round(val))) + " Klicks", 0.0, float(clicks), duration).set_trans(Tween.TRANS_LINEAR)
		
		# Pop-Effekt am Ende
		bar.pivot_offset = bar.custom_minimum_size / 2.0
		var pop = create_tween()
		pop.tween_interval(duration)
		pop.tween_property(bar, "scale", Vector2(1.06, 1.15), 0.08)
		pop.tween_property(bar, "scale", Vector2.ONE, 0.15)
	
	# Gewinner-Sprung (ohne Pokal!)
	if should_celebrate:
		var t = create_tween()
		t.tween_interval(duration + 0.1)
		t.tween_callback(func(): MinigameResultHelper.celebrate_winner(char_icon, character_name))

func _on_back_pressed():
	AudioManager.stop_music()
	if NetworkManager.current_turn_number > 0:
		if NetworkManager.current_minigame_index == -1 or not NetworkManager.minigame_winners.has(NetworkManager.current_minigame_index):
			if not NetworkManager.is_replaying_minigame:
				NetworkManager.current_turn_number -= 1
	NetworkManager.is_replaying_minigame = false
	if not NetworkManager.minigame_winners.has(NetworkManager.current_minigame_index):
		NetworkManager.current_minigame_index = -1
	var tree = get_tree()
	if tree:
		tree.change_scene_to_file("res://scenes/MainBoard.tscn")

func _on_client_reconnected(p_id: int, p_name: String):
	if is_deathmatch and not _is_player_eligible(p_id):
		NetworkManager.send_to_player(p_id, {
			"type": "state_change",
			"state": "inactive",
			"title": "DEATHMATCH",
			"message": "Deathmatch! Nur die führenden Teams spielen um den Sieg."
		})
		return
	# Wenn ein Spieler während des Klickens wiederverbindet, schicken wir ihn direkt wieder auf den Klick-Bildschirm!
	if phase == "play":
		NetworkManager.send_to_player(p_id, {
			"type": "state_change",
			"state": "minigame_cookie_clickers",
			"enabled": true,
			"countdown_text": "GO!"
		})
	elif phase == "countdown":
		var current_text = status_label.text
		NetworkManager.send_to_player(p_id, {
			"type": "state_change",
			"state": "minigame_cookie_clickers",
			"enabled": false,
			"countdown_text": current_text,
			"remaining_ms": int(round(maxf(0.0, countdown_time) * 1000.0))
		})
	elif phase == "deathmatch_ready":
		NetworkManager.send_to_player(p_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "DEATHMATCH",
			"message": "Gleichstand! Gleich startet das Deathmatch."
		})
	else:
		NetworkManager.send_to_player(p_id, {
			"type": "state_change",
			"state": "waiting"
		})
