extends Control

const POINTS_TO_WIN: int = 3
const BG_PNG: String = "res://assets/minigames/anagramm/anagramm_bg.png"
const BG_JPG: String = "res://assets/minigames/anagramm/anagramm_bg.jpg"

enum GamePhase {
	INTRO,
	COUNTDOWN,
	GUESSING,
	BUZZED,
	RESOLVED,
	VICTORY
}

# Feste Reihenfolge (kein Mischen, damit der Spielleiter die Lösungen in exakter Abfolge kennt!)
const ANAGRAM_LIST: Array = [
	{"anagram": "RIGAERT", "solution": "GITARRE"},
	{"anagram": "GUNIPNI", "solution": "PINGUIN"},
	{"anagram": "KOLOSEN", "solution": "KONSOLE"},
	{"anagram": "ZAPFELN", "solution": "PFLANZE"},
	{"anagram": "NACHRED", "solution": "DRACHEN"},
	{"anagram": "TAFELNE", "solution": "ELEFANT"},
	{"anagram": "GOLFMAIN", "solution": "FLAMINGO"},
	{"anagram": "LOKKORDI", "solution": "KROKODIL"},
	{"anagram": "MAYPIDER", "solution": "PYRAMIDE"},
	{"anagram": "PORTEMET", "solution": "TROMPETE"},
	{"anagram": "ZARATEMT", "solution": "MATRATZE"},
	{"anagram": "BAUERENTE", "solution": "ABENTEUER"},
	{"anagram": "WERFERHEU", "solution": "FEUERWEHR"},
	{"anagram": "SAUNATORT", "solution": "ASTRONAUT"},
	{"anagram": "SCHULDENG", "solution": "DSCHUNGEL"},
	{"anagram": "KRAFTLOFE", "solution": "KARTOFFEL"},
	{"anagram": "BLAUESELT", "solution": "BAUSTELLE"},
	{"anagram": "SCHICHTAN", "solution": "NACHTISCH"},
	{"anagram": "FASERWALLS", "solution": "WASSERFALL"},
	{"anagram": "DACHKOLOSE", "solution": "SCHOKOLADE"}
]

var current_phase: GamePhase = GamePhase.INTRO
var current_round: int = 1
var current_anagram_index: int = 0
var current_item: Dictionary = {}
var countdown_timer: float = 0.0
var countdown_text: String = ""

# Teams & Punkte
var teams_cache: Array = []
var team_scores: Dictionary = {} # { team_name: int }
var buzzed_player_id: int = -1
var buzzed_team_name: String = ""
var buzzed_player_name: String = ""
var locked_teams_this_word: Array[String] = []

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
@onready var score_container = $GameplayContainer/TopHeader/ScoreContainer
@onready var round_label = $GameplayContainer/CenterBoard/RoundLabel
@onready var solution_label = $GameplayContainer/CenterBoard/SolutionLabel
@onready var anagram_vbox = $GameplayContainer/CenterBoard/AnagramFrame/Center/AnagramVBox
@onready var anagram_word_label = $GameplayContainer/CenterBoard/AnagramFrame/Center/AnagramVBox/AnagramWordLabel
@onready var letter_count_label = $GameplayContainer/CenterBoard/AnagramFrame/Center/AnagramVBox/LetterCountLabel
@onready var buzzed_shield_overlay = $GameplayContainer/CenterBoard/AnagramFrame/BuzzedShieldOverlay
@onready var countdown_label = $GameplayContainer/CenterBoard/AnagramFrame/CountdownLabel

# Bottom Panel
@onready var active_controls = $GameplayContainer/BottomPanel/Margin/VBox/ActiveControls
@onready var active_status_label = $GameplayContainer/BottomPanel/Margin/VBox/ActiveControls/StatusLabel
@onready var btn_close_round_active = $GameplayContainer/BottomPanel/Margin/VBox/ActiveControls/Center/BtnCloseRound

@onready var buzzed_controls = $GameplayContainer/BottomPanel/Margin/VBox/BuzzedControls
@onready var buzzed_char_icon = $GameplayContainer/CenterBoard/AnagramFrame/BuzzedShieldOverlay/Center/VBox/CharIcon
@onready var buzzed_player_label = $GameplayContainer/CenterBoard/AnagramFrame/BuzzedShieldOverlay/Center/VBox/PlayerNameLabel
@onready var buzzed_team_badge = $GameplayContainer/CenterBoard/AnagramFrame/BuzzedShieldOverlay/Center/VBox/TeamBadge
@onready var btn_correct = $GameplayContainer/BottomPanel/Margin/VBox/BuzzedControls/EvalButtons/BtnCorrect
@onready var btn_wrong = $GameplayContainer/BottomPanel/Margin/VBox/BuzzedControls/EvalButtons/BtnWrong
@onready var btn_close_round_buzzed = $GameplayContainer/BottomPanel/Margin/VBox/BuzzedControls/EvalButtons/BtnCloseRoundBuzzed

@onready var resolved_controls = $GameplayContainer/BottomPanel/Margin/VBox/ResolvedControls
@onready var resolved_summary_label = $GameplayContainer/BottomPanel/Margin/VBox/ResolvedControls/ResolvedSummaryLabel
@onready var btn_next_round = get_node_or_null("GameplayContainer/BottomPanel/Margin/VBox/ResolvedControls/Center/BtnNextRound")

# Winner Overlay
@onready var winner_overlay = get_node_or_null("MinigameWinnerOverlay")

func _ready():
	AudioManager.play_random_quiz_music()
	
	_setup_gameplay_background()
	_init_teams()
	_init_scores()
	
	NetworkManager.message_received.connect(_on_network_message)
	NetworkManager.client_connected.connect(_on_client_connected)
	
	_connect_ui_signals()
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
	if countdown_label:
		countdown_label.visible = false
	if winner_overlay:
		winner_overlay.visible = false
	if pixel_back_btn:
		pixel_back_btn.visible = true
		
	_setup_intro_scroll()
	
	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Anagramm",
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
	var tex = _load_texture_safe(BG_PNG)
	if tex == null:
		tex = _load_texture_safe(BG_JPG)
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
			if img_buf.load_png_from_buffer(bytes) == OK or img_buf.load_jpg_from_buffer(bytes) == OK:
				return ImageTexture.create_from_image(img_buf)
	return null

# ==============================================================================
# TEAMS & PUNKTEANZEIGE
# ==============================================================================

func _init_teams():
	teams_cache = NetworkManager.computed_teams.duplicate(true)
	if teams_cache.is_empty():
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

func _init_scores():
	team_scores.clear()
	for t in teams_cache:
		team_scores[t.get("name", "Team")] = 0
	_update_score_ui()

func _update_score_ui():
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
		lbl_pts.text = "%d / %d Pkt" % [pts, POINTS_TO_WIN]
		lbl_pts.add_theme_color_override("font_color", Color.WHITE)
		lbl_pts.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.96))
		lbl_pts.add_theme_constant_override("outline_size", 6)
		lbl_pts.add_theme_font_size_override("font_size", 22)
		hbox.add_child(lbl_pts)
		
		badge.add_child(hbox)
		score_container.add_child(badge)

# ==============================================================================
# SIGNALE & RUNDENABLAUF
# ==============================================================================

func _connect_ui_signals():
	if start_game_button:
		start_game_button.pressed.connect(_on_start_game_pressed)
	if btn_close_round_active:
		btn_close_round_active.pressed.connect(_on_close_round_pressed)
	if btn_close_round_buzzed:
		btn_close_round_buzzed.pressed.connect(_on_close_round_pressed)
	if btn_correct:
		btn_correct.pressed.connect(_on_eval_correct_pressed)
	if btn_wrong:
		btn_wrong.pressed.connect(_on_eval_wrong_pressed)
	if btn_next_round == null:
		btn_next_round = find_child("BtnNextRound", true, false)
	if btn_next_round and not btn_next_round.pressed.is_connected(_on_next_round_pressed):
		btn_next_round.pressed.connect(_on_next_round_pressed)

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
	current_round = 1
	current_anagram_index = 0
	_start_new_round()

func _format_spaced_uppercase(word: String) -> String:
	var upper = word.to_upper()
	var chars: Array[String] = []
	for i in range(upper.length()):
		chars.append(upper.substr(i, 1))
	return " ".join(chars)

func _process(delta: float):
	if current_phase == GamePhase.COUNTDOWN:
		countdown_timer -= delta
		var new_text: String = ""
		if countdown_timer > 2.0:
			new_text = "3"
		elif countdown_timer > 1.0:
			new_text = "2"
		elif countdown_timer > 0.0:
			new_text = "1"
		if new_text != "" and new_text != countdown_text:
			countdown_text = new_text
			if countdown_label:
				countdown_label.text = new_text
		if countdown_timer <= 0.0:
			_begin_guessing_phase()

func _start_new_round():
	if bg_tilemap:
		bg_tilemap.visible = false
	if gameplay_bg:
		gameplay_bg.visible = true
	if gameplay_dim:
		gameplay_dim.visible = true

	current_phase = GamePhase.COUNTDOWN
	locked_teams_this_word.clear()
	buzzed_player_id = -1
	buzzed_team_name = ""
	buzzed_player_name = ""

	current_item = ANAGRAM_LIST[current_anagram_index % ANAGRAM_LIST.size()]

	round_label.text = "Runde %d" % current_round
	solution_label.text = "Mach dich bereit..."
	solution_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	solution_label.visible = true
	buzzed_shield_overlay.visible = false
	if anagram_vbox:
		anagram_vbox.visible = false
	if countdown_label:
		countdown_label.text = "3"
		countdown_label.visible = true

	countdown_timer = 3.0
	countdown_text = "3"

	active_controls.visible = true
	buzzed_controls.visible = false
	resolved_controls.visible = false
	if btn_close_round_active:
		btn_close_round_active.disabled = true
	active_status_label.text = "Gleich erscheint das neue Anagramm!"

	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Anagramm",
		"message": "Runde %d startet gleich! Mach dich bereit..." % current_round
	})
	AudioManager.play_sfx("countdown_321go")

func _begin_guessing_phase():
	current_phase = GamePhase.GUESSING
	var anagram_raw: String = str(current_item.get("anagram", "")).to_upper()

	if countdown_label:
		countdown_label.visible = false
	if anagram_vbox:
		anagram_vbox.visible = true
	buzzed_shield_overlay.visible = false

	solution_label.text = "Welches Wort steckt in diesem Anagramm?"
	solution_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	solution_label.visible = true

	anagram_word_label.text = _format_spaced_uppercase(anagram_raw)
	anagram_word_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.78, 1.0))
	var f_size: int = 88 if anagram_raw.length() <= 8 else 76
	anagram_word_label.add_theme_font_size_override("font_size", f_size)
	letter_count_label.text = "%d Buchstaben" % anagram_raw.length()

	active_controls.visible = true
	buzzed_controls.visible = false
	resolved_controls.visible = false
	if btn_close_round_active:
		btn_close_round_active.disabled = false
	active_status_label.text = "Buzzer aktiv! Wer löst das Anagramm zuerst?"

	_broadcast_buzzer_state()

# ==============================================================================
# BUZZER & AUSWERTUNG
# ==============================================================================

func _on_network_message(player_id: int, data: Dictionary):
	if data.get("type", "") != "buzz":
		return
	if current_phase == GamePhase.GUESSING and buzzed_player_id == -1:
		var team = _get_team_for_player(player_id)
		var team_name: String = team.get("name", "")
		if team_name in locked_teams_this_word:
			return
		_handle_player_buzz(player_id, team)

func _handle_player_buzz(player_id: int, team: Dictionary):
	current_phase = GamePhase.BUZZED
	buzzed_player_id = player_id
	buzzed_team_name = team.get("name", "Team")
	var team_color: Color = team.get("color", Color.WHITE)
	
	var p_name: String = "Spieler"
	var p_char: String = "Cedric"
	if NetworkManager.player_sessions.has(player_id):
		p_name = NetworkManager.player_sessions[player_id].get("name", "Spieler")
		p_char = NetworkManager.player_sessions[player_id].get("character", "Cedric")
	else:
		for p in team.get("players", []):
			if _get_player_id(p) == player_id:
				p_name = p.get("name", "Spieler")
				p_char = p.get("character", "Cedric")
				break
	buzzed_player_name = p_name
	
	AudioManager.play_sfx("button_press")
	
	# Anagramm sofort verdecken!
	buzzed_shield_overlay.visible = true
	if anagram_vbox:
		anagram_vbox.visible = false
	
	# Smartphones informieren und sperren
	NetworkManager.broadcast({
		"type": "buzzer_locked",
		"player_name": p_name,
		"team_name": buzzed_team_name
	})
	
	# Bottom Panel auf Auswertung umschalten
	active_controls.visible = false
	buzzed_controls.visible = true
	resolved_controls.visible = false
	
	buzzed_player_label.text = p_name
	buzzed_team_badge.text = buzzed_team_name
	buzzed_team_badge.add_theme_color_override("font_color", team_color)
	
	if NetworkManager.character_textures.has(p_char):
		buzzed_char_icon.texture = NetworkManager.character_textures[p_char]
	elif NetworkManager.character_textures.has("Cedi"):
		buzzed_char_icon.texture = NetworkManager.character_textures["Cedi"]

func _on_eval_correct_pressed():
	AudioManager.play_sfx("confetti_pop")
	
	team_scores[buzzed_team_name] = team_scores.get(buzzed_team_name, 0) + 1
	_update_score_ui()
	
	_resolve_current_word("%s (%s) hat das Anagramm gelöst! (+1 Punkt)" % [buzzed_player_name, buzzed_team_name])
	
	if team_scores[buzzed_team_name] >= POINTS_TO_WIN:
		var winning_team = _get_team_by_name(buzzed_team_name)
		_trigger_victory(winning_team)

func _on_eval_wrong_pressed():
	AudioManager.play_sfx("missed_punch")
	
	if not buzzed_team_name in locked_teams_this_word:
		locked_teams_this_word.append(buzzed_team_name)
		
	var remaining_teams = 0
	for t in teams_cache:
		if not t.get("name", "") in locked_teams_this_word:
			remaining_teams += 1
			
	buzzed_player_id = -1
	buzzed_team_name = ""
	buzzed_player_name = ""
	current_phase = GamePhase.GUESSING
	buzzed_shield_overlay.visible = false
	if anagram_vbox:
		anagram_vbox.visible = true
	
	active_controls.visible = true
	buzzed_controls.visible = false
	resolved_controls.visible = false
	
	if remaining_teams <= 0:
		# Alle Teams lagen einmal falsch: alle Buzzer wieder freigeben!
		locked_teams_this_word.clear()
		active_status_label.text = "Alle Teams lagen falsch! Alle Buzzer sind wieder aktiv!"
	else:
		active_status_label.text = "Buzzer wieder aktiv für die übrigen Teams!"
		
	_broadcast_buzzer_state()

func _on_close_round_pressed():
	_resolve_current_word("Runde geschlossen! Kein Team erhält einen Punkt.")

func _resolve_current_word(summary_text: String):
	current_phase = GamePhase.RESOLVED
	buzzed_shield_overlay.visible = false
	if anagram_vbox:
		anagram_vbox.visible = true
	
	var scrambled: String = str(current_item.get("anagram", "")).to_upper()
	var sol: String = str(current_item.get("solution", "")).to_upper()
	solution_label.text = "ANAGRAMM: %s" % _format_spaced_uppercase(scrambled)
	solution_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	solution_label.visible = true
	
	# Im Hauptkasten das aufgelöste Wort groß in Grün zeigen
	anagram_word_label.text = _format_spaced_uppercase(sol)
	anagram_word_label.add_theme_color_override("font_color", Color(0.35, 1.0, 0.55, 1.0))
	
	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Anagramm",
		"message": "Lösung: %s" % sol
	})
	
	active_controls.visible = false
	buzzed_controls.visible = false
	resolved_controls.visible = true
	resolved_summary_label.text = summary_text

func _on_next_round_pressed():
	current_round += 1
	current_anagram_index += 1
	_start_new_round()

func _broadcast_buzzer_state():
	for pid in NetworkManager.player_sessions.keys():
		var p_team = _get_team_for_player(pid)
		var t_name: String = p_team.get("name", "")
		if t_name in locked_teams_this_word:
			NetworkManager.send_to_player(pid, {
				"type": "state_change",
				"state": "inactive",
				"title": "BUZZER GESPERRT",
				"message": "Falsche Antwort! Dein Team ist gesperrt, bis alle anderen Teams geraten haben."
			})
		else:
			NetworkManager.send_to_player(pid, {
				"type": "state_change",
				"state": "buzzer",
				"game": "anagramm",
				"round": current_round
			})
			NetworkManager.send_to_player(pid, {
				"type": "buzzer_unlocked"
			})

func _on_client_connected(player_id: int, _player_name: String = ""):
	if current_phase == GamePhase.INTRO:
		NetworkManager.send_to_player(player_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "Anagramm",
			"message": "Regeln werden erklärt. Gleich geht es los!"
		})
	elif current_phase == GamePhase.COUNTDOWN:
		NetworkManager.send_to_player(player_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "Anagramm",
			"message": "Runde %d startet gleich! Mach dich bereit..." % current_round
		})
	elif current_phase == GamePhase.GUESSING:
		var p_team = _get_team_for_player(player_id)
		if p_team.get("name", "") in locked_teams_this_word:
			NetworkManager.send_to_player(player_id, {
				"type": "state_change",
				"state": "inactive",
				"title": "BUZZER GESPERRT",
				"message": "Falsche Antwort! Dein Team ist gesperrt, bis alle anderen Teams geraten haben."
			})
		else:
			NetworkManager.send_to_player(player_id, {
				"type": "state_change",
				"state": "buzzer",
				"game": "anagramm",
				"round": current_round
			})
			if buzzed_player_id == -1:
				NetworkManager.send_to_player(player_id, {
					"type": "buzzer_unlocked"
				})
	else:
		NetworkManager.send_to_player(player_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "Anagramm",
			"message": "Bitte schau auf den Hauptbildschirm."
		})

# ==============================================================================
# SIEG & TURNIERWERTUNG
# ==============================================================================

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

func _get_team_for_player(player_id: int) -> Dictionary:
	for team in teams_cache:
		for p in team.get("players", []):
			if _get_player_id(p) == player_id:
				return team
	return {"name": "Einzelspieler", "color": Color(0.9, 0.8, 0.2), "players": []}

func _get_team_by_name(team_name: String) -> Dictionary:
	for team in teams_cache:
		if team.get("name", "") == team_name:
			return team
	return {}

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
