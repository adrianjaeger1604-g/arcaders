extends Control

const ParticipantCardScene = preload("res://scenes/minigames/QuizParticipantCard.tscn")

const REGULAR_ROUNDS: int = 5
const IMAGES_DIR: String = "res://assets/minigames/brainrod/images"
const THUMBNAIL_PNG: String = "res://assets/minigames/brainrod/brainrod_thumbnail.png"
const THUMBNAIL_JPG: String = "res://assets/minigames/brainrod/brainrod_thumbnail.jpg"
const QUESTION_PROMPT: String = "Wie heißt dieser Brainrod Charakter?"

enum GamePhase {
	INTRO,
	GUESSING,
	REVEALED,
	VICTORY
}

var current_phase: GamePhase = GamePhase.INTRO
var current_round: int = 1
var sudden_death: bool = false
var deathmatch_team_names: Array[String] = []

# Charakter-Pool: [{ "name": String, "path": String }]
var character_pool: Array = []
var available_characters: Array = []
var current_character: Dictionary = {}
var last_character_path: String = ""

# Teams & Punkte
var teams_cache: Array = []
var team_scores: Dictionary = {} # { team_name: int }

# Runden-Status
var player_answers: Dictionary = {} # { player_id: String }
var participant_cards: Dictionary = {} # { player_id: Button }
var selected_card_by_team: Dictionary = {} # { team_name: player_id }

# UI Referenzen
@onready var pixel_back_btn = get_node_or_null("PixelBackButton")
@onready var bg_tilemap = get_node_or_null("BackgroundTileMap")
@onready var gameplay_bg = get_node_or_null("gameplay_bg")
@onready var gameplay_dim = get_node_or_null("gameplay_dim")

# Intro
@onready var intro_container = $IntroContainer
@onready var start_game_button = $IntroContainer/VBox/StartGameButton

# Gameplay
@onready var gameplay_container = $GameplayContainer
@onready var score_container = $GameplayContainer/GameMargin/MainVBox/ScoreContainer
@onready var round_label = $GameplayContainer/GameMargin/MainVBox/HeaderBox/RoundLabel
@onready var prompt_label = $GameplayContainer/GameMargin/MainVBox/HeaderBox/PromptLabel
@onready var image_rect = $GameplayContainer/GameMargin/MainVBox/CharacterImageFrame/ImageRect
@onready var status_label = $GameplayContainer/GameMargin/MainVBox/StatusLabel
@onready var participants_scroll = $GameplayContainer/GameMargin/MainVBox/ParticipantsScroll
@onready var answers_list = $GameplayContainer/GameMargin/MainVBox/ParticipantsScroll/CenterBox/AnswersList
@onready var close_round_btn = $GameplayContainer/GameMargin/MainVBox/ActionBox/CloseRoundButton
@onready var next_round_btn = $GameplayContainer/GameMargin/MainVBox/ActionBox/NextRoundButton

# Winner Overlay
@onready var winner_overlay = get_node_or_null("MinigameWinnerOverlay")

func _ready():
	AudioManager.play_music("brainrod")
	randomize()
	
	_setup_gameplay_background()
	_load_character_pool()
	_init_teams_and_scores()
	
	NetworkManager.message_received.connect(_on_network_message)
	NetworkManager.client_connected.connect(_on_client_connected)
	
	if start_game_button:
		start_game_button.pressed.connect(_on_start_game_pressed)
	if close_round_btn:
		close_round_btn.pressed.connect(_on_close_round_pressed)
	if next_round_btn:
		next_round_btn.pressed.connect(_on_next_round_pressed)
		
	_connect_buttons_sfx(self)
	
	# Initialer Zustand: Erklärseite aktiv
	current_phase = GamePhase.INTRO
	if bg_tilemap:
		bg_tilemap.visible = true
	if gameplay_bg:
		gameplay_bg.visible = false
	if gameplay_dim:
		gameplay_dim.visible = false
	intro_container.visible = true
	gameplay_container.visible = false
	if winner_overlay:
		winner_overlay.visible = false
	if pixel_back_btn:
		pixel_back_btn.visible = true
		
	_setup_intro_scroll()
	
	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Brainrod",
		"message": "Regeln werden erklärt. Gleich geht es los!"
	})

func _setup_intro_scroll():
	var scroll_area = get_node_or_null("IntroContainer/VBox/ScrollArea")
	var inst_lbl = get_node_or_null("IntroContainer/VBox/ScrollArea/InstructionContainer/Instruction")
	if scroll_area and inst_lbl:
		await get_tree().process_frame
		if inst_lbl.size.y <= scroll_area.custom_minimum_size.y:
			scroll_area.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		else:
			scroll_area.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO

func _setup_gameplay_background():
	if gameplay_bg == null:
		return
	var tex = _load_texture_safe(THUMBNAIL_PNG)
	if tex == null:
		tex = _load_texture_safe(THUMBNAIL_JPG)
	if tex:
		gameplay_bg.texture = tex

func _load_texture_safe(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var loaded = load(res_path)
		if loaded is Texture2D:
			return loaded
	var global_p = ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(global_p):
		var img = Image.load_from_file(global_p)
		if img and not img.is_empty():
			return ImageTexture.create_from_image(img)
	if FileAccess.file_exists(res_path):
		var bytes = FileAccess.get_file_as_bytes(res_path)
		if not bytes.is_empty():
			var img_buf = Image.new()
			if img_buf.load_png_from_buffer(bytes) == OK or img_buf.load_jpg_from_buffer(bytes) == OK or img_buf.load_webp_from_buffer(bytes) == OK:
				return ImageTexture.create_from_image(img_buf)
	return null

# ==============================================================================
# DYNAMISCHER CHARAKTER-POOL AUS DATEINAMEN
# ==============================================================================

func _load_character_pool():
	character_pool.clear()
	var seen_names: Dictionary = {}
	var valid_exts = ["jpg", "jpeg", "png", "webp"]
	var search_dirs = [IMAGES_DIR, "res://assets/minigames/brainrod"]
	
	for folder_res in search_dirs:
		# 1. Direkter Dateisystem-Scan (erkennt auch frisch abgelegte oder umbenannte Bilder sofort)
		var global_dir = ProjectSettings.globalize_path(folder_res)
		var dir_fs = DirAccess.open(global_dir)
		if dir_fs:
			dir_fs.list_dir_begin()
			var fname = dir_fs.get_next()
			while fname != "":
				if not dir_fs.current_is_dir():
					var ext = fname.get_extension().to_lower()
					var lower_base = fname.get_basename().to_lower()
					if ext in valid_exts and not ("thumbnail" in lower_base) and not ("_bg" in lower_base):
						var res_p = folder_res + "/" + fname
						if not seen_names.has(res_p):
							seen_names[res_p] = true
							character_pool.append({
								"name": _filename_to_character_name(fname),
								"path": res_p
							})
				fname = dir_fs.get_next()
			dir_fs.list_dir_end()
			
		# 2. Fallback für exportierte Builds (res:// Verzeichnis inkl. .import-Einträge)
		var dir_res = DirAccess.open(folder_res)
		if dir_res:
			dir_res.list_dir_begin()
			var rname = dir_res.get_next()
			while rname != "":
				if not dir_res.current_is_dir():
					var clean_name = rname
					if clean_name.ends_with(".import"):
						clean_name = clean_name.substr(0, clean_name.length() - 7)
					var ext = clean_name.get_extension().to_lower()
					var lower_base = clean_name.get_basename().to_lower()
					if ext in valid_exts and not ("thumbnail" in lower_base) and not ("_bg" in lower_base):
						var res_p = folder_res + "/" + clean_name
						if not seen_names.has(res_p) and (ResourceLoader.exists(res_p) or FileAccess.file_exists(res_p)):
							seen_names[res_p] = true
							character_pool.append({
								"name": _filename_to_character_name(clean_name),
								"path": res_p
							})
				rname = dir_res.get_next()
			dir_res.list_dir_end()
			
	available_characters = character_pool.duplicate()
	available_characters.shuffle()

func _filename_to_character_name(file_name: String) -> String:
	var base = file_name.get_basename().replace("_", " ").strip_edges()
	if base.is_empty():
		return "Unbekannter Brainrod"
	return base

func _pick_next_character() -> Dictionary:
	if character_pool.is_empty():
		_load_character_pool()
	if character_pool.is_empty():
		return {"name": "Brainrod Charakter", "path": THUMBNAIL_JPG}
		
	if available_characters.is_empty():
		available_characters = character_pool.duplicate()
		available_characters.shuffle()
		if available_characters.size() > 1 and available_characters[0].get("path", "") == last_character_path:
			var first_item = available_characters.pop_front()
			available_characters.push_back(first_item)
			
	var chosen = available_characters.pop_front()
	last_character_path = chosen.get("path", "")
	return chosen

# ==============================================================================
# TEAMS & SCOREBOARD
# ==============================================================================

func _init_teams_and_scores():
	teams_cache = NetworkManager.computed_teams.duplicate(true)
	if teams_cache.is_empty():
		# Lokaler Editor-Fallback zum direkten Testen der Szene
		teams_cache = [
			{
				"name": "Team Rot",
				"color": Color(0.95, 0.35, 0.35, 1.0),
				"players": [{"name": "Spieler 1", "id": 1, "character": "Cedric"}]
			},
			{
				"name": "Team Blau",
				"color": Color(0.35, 0.65, 1.0, 1.0),
				"players": [{"name": "Spieler 2", "id": 2, "character": "Anna"}]
			}
		]
	team_scores.clear()
	for team in teams_cache:
		team_scores[team.get("name", "Team")] = 0

func _update_scoreboard_ui():
	if score_container == null:
		return
	for child in score_container.get_children():
		child.queue_free()
		
	for team in teams_cache:
		var t_name: String = team.get("name", "Team")
		var t_color: Color = team.get("color", Color.WHITE)
		var pts: int = team_scores.get(t_name, 0)
		
		var badge = PanelContainer.new()
		badge.custom_minimum_size = Vector2(0, 46)
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.08, 0.09, 0.14, 0.92)
		style.border_color = t_color
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		style.content_margin_left = 16
		style.content_margin_right = 16
		style.content_margin_top = 6
		style.content_margin_bottom = 6
		badge.add_theme_stylebox_override("panel", style)
		
		var hbox = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		hbox.alignment = BoxContainer.ALIGNMENT_CENTER
		
		var dot = ColorRect.new()
		dot.custom_minimum_size = Vector2(14, 14)
		dot.color = t_color
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hbox.add_child(dot)
		
		var lbl_team = Label.new()
		lbl_team.text = t_name
		lbl_team.add_theme_color_override("font_color", t_color)
		lbl_team.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.96))
		lbl_team.add_theme_constant_override("outline_size", 6)
		lbl_team.add_theme_font_size_override("font_size", 20)
		hbox.add_child(lbl_team)
		
		var sep = ColorRect.new()
		sep.custom_minimum_size = Vector2(2, 18)
		sep.color = Color(1, 1, 1, 0.25)
		sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hbox.add_child(sep)
		
		var lbl_pts = Label.new()
		lbl_pts.text = "%d Pkt" % pts
		lbl_pts.add_theme_color_override("font_color", Color.WHITE)
		lbl_pts.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.96))
		lbl_pts.add_theme_constant_override("outline_size", 6)
		lbl_pts.add_theme_font_size_override("font_size", 22)
		hbox.add_child(lbl_pts)
		
		badge.add_child(hbox)
		
		# Nicht-teilnehmende Teams im Deathmatch ausgrauen (Richtlinie 11)
		if sudden_death and not _is_team_in_deathmatch(t_name):
			badge.modulate = Color(0.4, 0.4, 0.4, 0.45)
		else:
			badge.modulate = Color(1.0, 1.0, 1.0, 1.0)
			
		score_container.add_child(badge)

func _is_team_in_deathmatch(team_name: String) -> bool:
	if not sudden_death:
		return true
	return team_name in deathmatch_team_names

# ==============================================================================
# SPIELSTART & RUNDENABLAUF
# ==============================================================================

func _on_start_game_pressed():
	if bg_tilemap:
		bg_tilemap.visible = false
	if gameplay_bg:
		gameplay_bg.visible = true
		if gameplay_bg.texture == null:
			_setup_gameplay_background()
	if gameplay_dim:
		gameplay_dim.visible = true
	if pixel_back_btn:
		pixel_back_btn.visible = true
		
	intro_container.visible = false
	gameplay_container.visible = true
	
	_load_character_pool()
	current_round = 1
	sudden_death = false
	deathmatch_team_names.clear()
	_update_scoreboard_ui()
	_start_round()

func _start_round():
	if bg_tilemap:
		bg_tilemap.visible = false
	if gameplay_bg:
		gameplay_bg.visible = true
	if gameplay_dim:
		gameplay_dim.visible = true
		
	current_phase = GamePhase.GUESSING
	player_answers.clear()
	selected_card_by_team.clear()
	
	# Rundenanzeige
	if sudden_death:
		round_label.text = "DEATHMATCH!"
		round_label.add_theme_color_override("font_color", Color(1.0, 0.32, 0.32, 1.0))
	else:
		round_label.text = "Runde %d / %d" % [current_round, REGULAR_ROUNDS]
		round_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3, 1.0))
		
	# Fragetext setzen (gleicher Knoten wie später der aufgedeckte Name, kein Springen!)
	prompt_label.text = QUESTION_PROMPT
	prompt_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	
	# Charakter auswählen und Bild setzen
	current_character = _pick_next_character()
	var tex = _load_texture_safe(current_character.get("path", ""))
	if image_rect:
		image_rect.texture = tex
		
	# Buttons umschalten
	close_round_btn.visible = true
	next_round_btn.visible = false
	
	# Teilnehmerkarten für alle Spieler aufbauen
	_setup_round_cards()
	_update_guessing_status_label()
	
	# Smartphones synchronisieren
	_broadcast_round_to_phones()

func _get_all_players_info() -> Array:
	var list: Array = []
	for team in teams_cache:
		var t_name: String = team.get("name", "Team")
		var t_color: Color = team.get("color", Color.WHITE)
		for p in team.get("players", []):
			var pid = _get_player_id(p)
			list.append({
				"id": pid,
				"name": p.get("name", "Spieler"),
				"character": p.get("character", "Cedric"),
				"team_name": t_name,
				"team_color": t_color
			})
	return list

func _get_active_players_count() -> int:
	var count = 0
	for p in _get_all_players_info():
		if _is_team_in_deathmatch(p["team_name"]):
			count += 1
	return count

func _setup_round_cards():
	participant_cards.clear()
	for child in answers_list.get_children():
		answers_list.remove_child(child)
		child.queue_free()
		
	var all_players = _get_all_players_info()
	var p_count = all_players.size()
	
	if p_count <= 8:
		answers_list.columns = max(1, p_count)
	else:
		answers_list.columns = clampi(int(ceil(float(p_count) / 2.0)), 4, 8)
		
	var rows = int(ceil(float(max(1, p_count)) / float(max(1, answers_list.columns))))
	if rows <= 1:
		participants_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		participants_scroll.custom_minimum_size.y = 196
	else:
		participants_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		participants_scroll.custom_minimum_size.y = 216
	participants_scroll.scroll_vertical = 0
	
	for p in all_players:
		var pid: int = p["id"]
		var t_name: String = p["team_name"]
		var t_color: Color = p["team_color"]
		var in_dm: bool = _is_team_in_deathmatch(t_name)
		
		var card = ParticipantCardScene.instantiate()
		answers_list.add_child(card)
		card.setup(p["name"], [p["character"]], t_color)
		card.set_meta("player_id", pid)
		card.set_meta("team_name", t_name)
		card.set_meta("team_color", t_color)
		card.pressed.connect(func(): AudioManager.play_sfx("button_press"))
		card.pressed.connect(_on_participant_card_pressed.bind(card))
		card.disabled = true
		
		if in_dm:
			card.is_active = true
			card.set_state(0) # State.WAITING ("Tippt gerade...")
			card.modulate = Color(1.0, 1.0, 1.0, 1.0)
		else:
			card.is_active = false
			card.set_custom_answer("Pausiert", 0)
			card.modulate = Color(0.4, 0.4, 0.4, 0.35)
			
		if pid != -1:
			participant_cards[pid] = card

func _update_guessing_status_label():
	status_label.text = ""
	status_label.visible = false

func _broadcast_round_to_phones():
	for p_id in NetworkManager.player_sessions.keys():
		_send_current_state_to_player(p_id)

func _send_current_state_to_player(p_id: int):
	var team = _get_team_for_player(p_id)
	var t_name: String = team.get("name", "") if team != null else ""
	var current_score: int = team_scores.get(t_name, 0)
	
	NetworkManager.send_to_player(p_id, {
		"type": "score_update",
		"score": current_score
	})
	
	if current_phase == GamePhase.INTRO:
		NetworkManager.send_to_player(p_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "Brainrod",
			"message": "Regeln werden erklärt. Gleich geht es los!"
		})
	elif current_phase == GamePhase.GUESSING:
		if sudden_death and not _is_team_in_deathmatch(t_name):
			NetworkManager.send_to_player(p_id, {
				"type": "state_change",
				"state": "inactive",
				"title": "DEATHMATCH",
				"message": "Deathmatch! Nur die führenden Teams spielen um den Sieg."
			})
		elif player_answers.has(p_id):
			NetworkManager.send_to_player(p_id, {
				"type": "state_change",
				"state": "waiting",
				"title": "Brainrod",
				"message": "Tipp eingereicht! Warte auf die anderen Spieler."
			})
		else:
			NetworkManager.send_to_player(p_id, {
				"type": "state_change",
				"state": "quiz",
				"question": QUESTION_PROMPT
			})
	else:
		NetworkManager.send_to_player(p_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "Brainrod",
			"message": "Bitte schau auf den Hauptbildschirm."
		})

# ==============================================================================
# NETZWERK-EINGABEN DER SPIELER
# ==============================================================================

func _on_network_message(player_id: int, data: Dictionary):
	if data.get("type", "") != "quiz_answer":
		return
	if current_phase != GamePhase.GUESSING:
		return
		
	var team = _get_team_for_player(player_id)
	if team == null:
		return
	var t_name: String = team.get("name", "")
	if sudden_death and not _is_team_in_deathmatch(t_name):
		return
	if player_answers.has(player_id):
		return
		
	var raw_text: String = str(data.get("answer", "")).strip_edges()
	if raw_text.is_empty():
		return
		
	player_answers[player_id] = raw_text
	AudioManager.play_sfx("button_press")
	
	# Smartphone dieses Spielers in den Wartezustand schalten
	NetworkManager.send_to_player(player_id, {
		"type": "state_change",
		"state": "waiting",
		"title": "Brainrod",
		"message": "Tipp eingereicht! Warte auf die Auflösung."
	})
	
	# Karte auf "Eingereicht!" schalten (Antwort bleibt noch verdeckt)
	var card = participant_cards.get(player_id)
	if card and is_instance_valid(card) and card.has_method("set_answer"):
		card.set_answer(raw_text)
		
	_update_guessing_status_label()

func _on_client_connected(player_id: int, _player_name: String = ""):
	_send_current_state_to_player(player_id)

# ==============================================================================
# AUFLÖSUNG & MANUELLE PUNKTVERGABE DURCH DEN GAMEMASTER
# ==============================================================================

func _on_close_round_pressed():
	if current_phase != GamePhase.GUESSING:
		return
		
	current_phase = GamePhase.REVEALED
	selected_card_by_team.clear()
	
	# Charakter-Name an exakt derselben Stelle wie die Frage einblenden (kein Springen!)
	var real_name: String = current_character.get("name", "Unbekannt")
	prompt_label.text = real_name
	prompt_label.add_theme_color_override("font_color", Color(0.3, 1.0, 0.5, 1.0))
	
	# Buttons umschalten
	close_round_btn.visible = false
	next_round_btn.visible = true
	if not sudden_death and current_round >= REGULAR_ROUNDS:
		next_round_btn.text = "AUSWERTUNG"
	else:
		next_round_btn.text = "WEITER"
		
	# Alle Smartphones auf Warten schalten
	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Brainrod",
		"message": "Auflösung: %s" % real_name
	})
	
	# Alle Spielerantworten auf den Karten aufdecken und für GM klickbar machen
	for child in answers_list.get_children():
		if not (child is Button) or not child.has_method("set_state"):
			continue
		var pid: int = child.get_meta("player_id", -1)
		var t_name: String = child.get_meta("team_name", "")
		var in_dm: bool = _is_team_in_deathmatch(t_name)
		
		if not in_dm:
			child.is_active = false
			child.disabled = true
			child.set_custom_answer("Pausiert", 2)
			child.modulate = Color(0.4, 0.4, 0.4, 0.35)
		elif player_answers.has(pid):
			child.is_active = true
			child.disabled = false
			child.set_state(2) # State.REVEALED (zeigt raw_answer)
			child.modulate = Color(1.0, 1.0, 1.0, 1.0)
		else:
			child.is_active = false
			child.disabled = true
			child.set_custom_answer("Keine Antwort", 2)
			child.modulate = Color(0.65, 0.65, 0.65, 0.78)
			
	_update_reveal_status_label()

func _on_participant_card_pressed(card: Button):
	if current_phase != GamePhase.REVEALED:
		return
	if not card.is_active:
		return
		
	var pid: int = card.get_meta("player_id", -1)
	var t_name: String = card.get_meta("team_name", "")
	if t_name.is_empty():
		return
		
	if selected_card_by_team.has(t_name) and selected_card_by_team[t_name] == pid:
		# Erneuter Klick auf dieselbe Karte nimmt die Punktvergabe für dieses Team zurück
		selected_card_by_team.erase(t_name)
		card.set_state(2) # State.REVEALED
	else:
		# Falls bereits ein anderes Teammitglied desselben Teams markiert war, dessen Markierung lösen
		if selected_card_by_team.has(t_name):
			var prev_pid: int = selected_card_by_team[t_name]
			var prev_card = participant_cards.get(prev_pid)
			if prev_card and is_instance_valid(prev_card) and prev_card.has_method("set_state"):
				prev_card.set_state(2)
		selected_card_by_team[t_name] = pid
		card.set_state(3) # State.SELECTED (Teamfarbe gefüllt)
		
	_update_reveal_status_label()

func _update_reveal_status_label():
	status_label.visible = true
	if selected_card_by_team.is_empty():
		status_label.text = "Klicke auf die beste Antwort für +1 Punkt (bei Volltreffer auch mehrere Teams möglich)"
		status_label.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0, 0.95))
	else:
		var chosen_teams: Array[String] = []
		for team in teams_cache:
			var tn: String = team.get("name", "")
			if selected_card_by_team.has(tn):
				chosen_teams.append(tn)
		status_label.text = "Punktvergabe (+1 Punkt): %s" % ", ".join(chosen_teams)
		status_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.32, 1.0))

# ==============================================================================
# RUNDENWECHSEL, DEATHMATCH & SIEGEREHRUNG
# ==============================================================================

func _on_next_round_pressed():
	if current_phase != GamePhase.REVEALED:
		return
		
	# Ausgewählte Team-Punkte gutschreiben (+1 Punkt pro ausgewähltem Team)
	for t_name in selected_card_by_team.keys():
		if team_scores.has(t_name):
			team_scores[t_name] += 1
			
	_update_scoreboard_ui()
	
	# Reguläre Runden 1 bis 4 -> nächste Runde starten
	if not sudden_death and current_round < REGULAR_ROUNDS:
		current_round += 1
		_start_round()
		return
		
	# Nach Runde 5 oder nach einer Deathmatch-Runde: Führende Teams prüfen
	_evaluate_standings()

func _evaluate_standings():
	var candidate_teams: Array = []
	for team in teams_cache:
		var t_name: String = team.get("name", "")
		if not sudden_death or _is_team_in_deathmatch(t_name):
			candidate_teams.append(team)
			
	if candidate_teams.is_empty():
		_trigger_victory({})
		return
		
	var highest_score: int = -999
	var leading_teams: Array = []
	for team in candidate_teams:
		var t_name: String = team.get("name", "")
		var s: int = team_scores.get(t_name, 0)
		if s > highest_score:
			highest_score = s
			leading_teams = [team]
		elif s == highest_score:
			leading_teams.append(team)
			
	if leading_teams.size() == 1:
		_trigger_victory(leading_teams[0])
	else:
		# Gleichstand auf Platz 1 -> Deathmatch zwischen den führenden Teams!
		sudden_death = true
		deathmatch_team_names.clear()
		for lt in leading_teams:
			deathmatch_team_names.append(lt.get("name", ""))
		current_round += 1
		_update_scoreboard_ui()
		_start_round()

func _trigger_victory(winning_team: Dictionary):
	current_phase = GamePhase.VICTORY
	
	var points: int = 2
	if not winning_team.is_empty() and NetworkManager.current_minigame_index != -1:
		if NetworkManager.current_selecting_team_color == winning_team.get("color"):
			points = 3
			
		NetworkManager.minigame_winners[NetworkManager.current_minigame_index] = {
			"color": winning_team.get("color"),
			"points": points,
			"selecting_color": NetworkManager.current_selecting_team_color
		}
		
		for p in winning_team.get("players", []):
			var pid = _get_player_id(p)
			if pid != -1 and NetworkManager.player_sessions.has(pid):
				NetworkManager.player_sessions[pid]["score"] += points
				
	if winner_overlay:
		winner_overlay.visible = true
		winner_overlay.setup_winner(winning_team, points)

# ==============================================================================
# HELPER FUNKTIONEN
# ==============================================================================

func _get_team_for_player(player_id: int) -> Variant:
	for team in teams_cache:
		for p in team.get("players", []):
			if _get_player_id(p) == player_id:
				return team
	return null

func _get_player_id(player_dict: Dictionary) -> int:
	if player_dict.has("id"):
		return int(player_dict["id"])
	if player_dict.has("peer_id"):
		return int(player_dict["peer_id"])
	for pid in NetworkManager.player_sessions.keys():
		if NetworkManager.player_sessions[pid].get("name") == player_dict.get("name"):
			return int(pid)
	return -1

func _connect_buttons_sfx(node: Node):
	if node is BaseButton:
		node.pressed.connect(func(): AudioManager.play_sfx("button_press"))
	for child in node.get_children():
		_connect_buttons_sfx(child)
