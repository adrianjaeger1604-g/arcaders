extends Control

const CARD_SCENE: PackedScene = preload("res://scenes/minigames/QuizParticipantCard.tscn")

const SPECTRUM_POOL: Array[Dictionary] = [
	{ "left": "Kalt", "right": "Heiß", "solo_clue": "Sauna", "solo_target": 84 },
	{ "left": "Schlechter Job", "right": "Traumjob", "solo_clue": "Feuerwehr", "solo_target": 62 },
	{ "left": "Harmlos", "right": "Lebensgefährlich", "solo_clue": "Fallschirmspringen", "solo_target": 74 },
	{ "left": "Langweilig", "right": "Extrem spannend", "solo_clue": "Zahnarzt-Wartezimmer", "solo_target": 15 },
	{ "left": "Billig", "right": "Luxus", "solo_clue": "Wochenend-Trip nach Paris", "solo_target": 78 },
	{ "left": "Kindisch", "right": "Erwachsen", "solo_clue": "Steuererklärung", "solo_target": 92 },
	{ "left": "Eklig", "right": "Köstlich", "solo_clue": "Lakritz", "solo_target": 46 },
	{ "left": "Leise", "right": "Ohrenbetäubend", "solo_clue": "Konzert in der ersten Reihe", "solo_target": 88 },
	{ "left": "Altmodisch", "right": "Futuristisch", "solo_clue": "Schallplatte", "solo_target": 24 },
	{ "left": "Einfach", "right": "Unmöglich schwer", "solo_clue": "Rückwärtssalto", "solo_target": 79 },
	{ "left": "Schlechtes Geschenk", "right": "Traumgeschenk", "solo_clue": "Socken", "solo_target": 32 },
	{ "left": "Total unnütz", "right": "Lebensnotwendig", "solo_clue": "Kaffeemaschine", "solo_target": 68 },
	{ "left": "Schlecht gealtert", "right": "Zeitlos", "solo_clue": "Tetris", "solo_target": 86 },
	{ "left": "Gruselig", "right": "Niedlich", "solo_clue": "Clown im Dunkeln", "solo_target": 12 },
	{ "left": "Langsam", "right": "Blitzschnell", "solo_clue": "Schulbus", "solo_target": 38 },
	{ "left": "Peinlich", "right": "Cool", "solo_clue": "Karaoke", "solo_target": 58 },
	{ "left": "Trash", "right": "Meisterwerk", "solo_clue": "Sharknado", "solo_target": 18 },
	{ "left": "Unterbewertet", "right": "Überbewertet", "solo_clue": "Avocado-Toast", "solo_target": 74 },
	{ "left": "Trocken", "right": "Klitschnass", "solo_clue": "Wildwasserbahn", "solo_target": 82 },
	{ "left": "Faul", "right": "Hyperaktiv", "solo_clue": "Koala", "solo_target": 14 },
	{ "left": "Schlechte Superkraft", "right": "Beste Superkraft", "solo_clue": "Immer wissen wie spät es ist", "solo_target": 22 },
	{ "left": "Ungesund", "right": "Kerngesund", "solo_clue": "Obstsalat mit Sahne", "solo_target": 54 },
	{ "left": "Chaotisch", "right": "Perfekt organisiert", "solo_clue": "Umzugstag", "solo_target": 20 },
	{ "left": "Schlechter Film", "right": "Oscar-Film", "solo_clue": "Herr der Ringe", "solo_target": 90 },
	{ "left": "Selten", "right": "Alltäglich", "solo_clue": "Vierblättriges Kleeblatt", "solo_target": 15 },
	{ "left": "Weich", "right": "Steinhart", "solo_clue": "Croissant", "solo_target": 28 },
	{ "left": "Kurz", "right": "Endlos lang", "solo_clue": "Montagmorgen-Meeting", "solo_target": 80 },
	{ "left": "Schlechter Geruch", "right": "Himmlischer Duft", "solo_clue": "Benzin an der Tankstelle", "solo_target": 52 },
	{ "left": "Unromantisch", "right": "Ultra-romantisch", "solo_clue": "Picknick bei Sonnenuntergang", "solo_target": 85 },
	{ "left": "Winzig", "right": "Gigantisch", "solo_clue": "Blauwal", "solo_target": 90 },
	{ "left": "Unsicher", "right": "Bombensicher", "solo_clue": "Fahrradschloss", "solo_target": 64 },
	{ "left": "Schlimmer Urlaub", "right": "Traumurlaub", "solo_clue": "Camping im Dauerregen", "solo_target": 16 },
	{ "left": "Kein Hobby", "right": "Volle Leidenschaft", "solo_clue": "Brettpiele sammeln", "solo_target": 78 },
	{ "left": "Schlecht beim Kochen", "right": "Sternekoch", "solo_clue": "Tiefkühlpizza verbrannt", "solo_target": 12 },
	{ "left": "Stumm", "right": "Ohrwurm", "solo_clue": "We Will Rock You", "solo_target": 94 },
	{ "left": "Zufall", "right": "Reines Können", "solo_clue": "Schach", "solo_target": 92 }
]

const TOTAL_ROUNDS: int = 4
const SCALE_MAX: int = 10

enum RoundPhase {
	INTRO,
	CLUE,
	GUESS,
	REVEAL,
	VICTORY
}

var current_phase: RoundPhase = RoundPhase.INTRO
var round_num: int = 0
var is_deathmatch: bool = false
var deathmatch_round: int = 0

var current_spec: Dictionary = {}
var target_val: int = 5
var used_spec_indices: Array[int] = []

var _reveal_anim: float = 0.0
var _reveal_tween: Tween = null

var team_order: Array[String] = []
var team_states: Dictionary = {}
var team_cards: Dictionary = {}
var _tex_cache: Dictionary = {}

@onready var bg_tilemap = get_node_or_null("BackgroundTileMap")
@onready var gameplay_bg = get_node_or_null("GameplayBg")
@onready var gameplay_dim = get_node_or_null("GameplayDim")
@onready var pixel_back_btn = get_node_or_null("PixelBackButton")

@onready var intro_container = $IntroContainer
@onready var start_game_button = $IntroContainer/VBox/StartGameButton

@onready var gameplay_container = $GameplayContainer
@onready var score_container = $GameplayContainer/MainVBox/ScoreContainer
@onready var round_label = $GameplayContainer/MainVBox/StagePanel/Margin/StageVBox/RoundHeader/RoundLabel
@onready var active_team_label = $GameplayContainer/MainVBox/StagePanel/Margin/StageVBox/RoundHeader/ActiveTeamLabel
@onready var clue_label = $GameplayContainer/MainVBox/StagePanel/Margin/StageVBox/RoundHeader/ClueLabel
@onready var dial_canvas = $GameplayContainer/MainVBox/StagePanel/Margin/StageVBox/DialCanvas
@onready var cards_container = $GameplayContainer/MainVBox/CardsContainer
@onready var status_label = $GameplayContainer/MainVBox/BottomPanel/Margin/HBox/StatusLabel
@onready var btn_continue = $GameplayContainer/MainVBox/BottomPanel/Margin/HBox/BtnContinue
@onready var winner_overlay = get_node_or_null("MinigameWinnerOverlay")

func _ready():
	AudioManager.play_music("wellenlaenge")
	randomize()

	_init_teams()
	_build_cards_ui()
	_connect_buttons_sfx(self)

	NetworkManager.message_received.connect(_on_network_message)
	NetworkManager.client_connected.connect(_on_client_connected)

	if start_game_button:
		start_game_button.pressed.connect(_on_start_game_pressed)
	if btn_continue:
		btn_continue.pressed.connect(_on_continue_pressed)
	if dial_canvas:
		dial_canvas.draw.connect(_on_dial_canvas_draw)
		dial_canvas.resized.connect(func(): dial_canvas.queue_redraw())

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
		"title": "Wellenlänge",
		"message": "Lest die Regeln! Gleich starten alle Teams gleichzeitig."
	})

func _exit_tree():
	if _reveal_tween and _reveal_tween.is_valid():
		_reveal_tween.kill()
	if NetworkManager.message_received.is_connected(_on_network_message):
		NetworkManager.message_received.disconnect(_on_network_message)
	if NetworkManager.client_connected.is_connected(_on_client_connected):
		NetworkManager.client_connected.disconnect(_on_client_connected)

func _load_texture_safe(res_path: String) -> Texture2D:
	if res_path.is_empty():
		return null
	if _tex_cache.has(res_path):
		return _tex_cache[res_path]
	if ResourceLoader.exists(res_path):
		var loaded: Resource = ResourceLoader.load(res_path)
		if loaded is Texture2D:
			_tex_cache[res_path] = loaded
			return loaded
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img: Image = Image.new()
		if img.load(abs_path) == OK:
			var itex: ImageTexture = ImageTexture.create_from_image(img)
			_tex_cache[res_path] = itex
			return itex
	return null

func _setup_intro_scroll():
	var scroll_area = get_node_or_null("IntroContainer/VBox/ScrollArea")
	var inst_lbl = get_node_or_null("IntroContainer/VBox/ScrollArea/InstructionContainer/Instruction")
	if scroll_area and inst_lbl:
		await get_tree().process_frame
		if is_instance_valid(inst_lbl) and is_instance_valid(scroll_area):
			var content_h: float = inst_lbl.get_minimum_size().y + 8.0
			scroll_area.custom_minimum_size.y = clampf(content_h, 80.0, 480.0)

func _init_teams():
	team_order.clear()
	team_states.clear()

	var teams: Array = []
	if not NetworkManager.computed_teams.is_empty():
		teams = NetworkManager.computed_teams.duplicate(true)
	else:
		var fallback_names: Array[String] = ["Team Rot", "Team Blau", "Team Grün"]
		var fallback_colors: Array[Color] = [
			Color(0.95, 0.35, 0.35, 1.0),
			Color(0.35, 0.65, 1.0, 1.0),
			Color(0.35, 0.85, 0.45, 1.0)
		]
		var fallback_chars: Array[String] = ["Luca", "Anna", "Janek", "Lia", "Kai", "Mia"]
		for idx in range(fallback_names.size()):
			teams.append({
				"name": fallback_names[idx],
				"color": fallback_colors[idx],
				"players": [
					{ "id": idx * 2 + 1, "name": fallback_chars[idx * 2], "character": fallback_chars[idx * 2] },
					{ "id": idx * 2 + 2, "name": fallback_chars[idx * 2 + 1], "character": fallback_chars[idx * 2 + 1] }
				]
			})

	for t in teams:
		var t_name: String = str(t.get("name", "Team"))
		team_order.append(t_name)
		team_states[t_name] = {
			"team": t,
			"score": 0,
			"in_deathmatch": false,
			"sender_id": -1,
			"is_solo": false,
			"clue": "",
			"has_clue": false,
			"guess_val": 5,
			"has_guess": false,
			"round_pts": 0
		}

func _build_cards_ui():
	for child in cards_container.get_children():
		child.queue_free()
	team_cards.clear()

	var card_w: float = 264.0
	if team_order.size() >= 8:
		card_w = 210.0
	elif team_order.size() == 7:
		card_w = 230.0

	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		var t_dict: Dictionary = st["team"]
		var t_col: Color = t_dict.get("color", Color.WHITE)
		var char_names: Array = []
		for p in t_dict.get("players", []):
			char_names.append(str(p.get("character", "Cedric")))

		var card = CARD_SCENE.instantiate()
		card.custom_minimum_size = Vector2(card_w, 200)
		card.clip_contents = true
		card.disabled = true
		cards_container.add_child(card)
		card.setup(t_name, char_names, t_col)
		_configure_card_layout(card, card_w)
		team_cards[t_name] = card

func _configure_card_layout(card: Control, card_w: float = 264.0):
	var margin = card.get_node_or_null("MarginContainer")
	if margin:
		margin.add_theme_constant_override("margin_left", 10)
		margin.add_theme_constant_override("margin_right", 10)
		margin.add_theme_constant_override("margin_top", 6)
		margin.add_theme_constant_override("margin_bottom", 6)
	var outer_vbox = card.get_node_or_null("MarginContainer/OuterVBox")
	if outer_vbox:
		outer_vbox.add_theme_constant_override("separation", 4)
	var char_name_box = card.get_node_or_null("MarginContainer/OuterVBox/CharAndNameBox")
	if char_name_box:
		char_name_box.add_theme_constant_override("separation", 2)
	var chars_cont = card.get_node_or_null("MarginContainer/OuterVBox/CharAndNameBox/CharactersContainer")
	if chars_cont:
		chars_cont.custom_minimum_size = Vector2(0, 60)
	var name_lbl = card.get_node_or_null("MarginContainer/OuterVBox/CharAndNameBox/NameLabel")
	if name_lbl:
		name_lbl.custom_minimum_size = Vector2(card_w - 36.0, 0)
		name_lbl.clip_text = true
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var ans_lbl = card.get_node_or_null("MarginContainer/OuterVBox/AnswerHBox/AnswerLabel")
	if ans_lbl:
		ans_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ans_lbl.add_theme_constant_override("line_spacing", 2)
		ans_lbl.add_theme_font_size_override("font_size", 20)
		ans_lbl.max_lines_visible = -1
		ans_lbl.clip_text = false
		ans_lbl.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING

func _fit_clue_for_card(raw_clue: String) -> String:
	var cleaned: String = raw_clue.replace("\r", " ").replace("\n", " ").strip_edges()
	if cleaned.length() > 28:
		return cleaned.substr(0, 25) + "..."
	return cleaned

func _set_card_answer_font_size(card: Control, font_size: int):
	var ans_lbl = card.get_node_or_null("MarginContainer/OuterVBox/AnswerHBox/AnswerLabel")
	if ans_lbl:
		ans_lbl.add_theme_font_size_override("font_size", font_size)

func _on_start_game_pressed():
	if bg_tilemap:
		bg_tilemap.visible = false
	if gameplay_bg:
		var bg_tex: Texture2D = _load_texture_safe("res://assets/minigames/wellenlaenge/wellenlaenge_bg.jpg")
		if bg_tex != null:
			gameplay_bg.texture = bg_tex
		gameplay_bg.visible = true
	if gameplay_dim:
		gameplay_dim.visible = true

	intro_container.visible = false
	gameplay_container.visible = true
	if pixel_back_btn:
		pixel_back_btn.visible = true

	round_num = 0
	is_deathmatch = false
	deathmatch_round = 0
	used_spec_indices.clear()
	_start_next_round()

func _pick_next_spectrum() -> Dictionary:
	var avail: Array[int] = []
	for i in range(SPECTRUM_POOL.size()):
		if not (i in used_spec_indices):
			avail.append(i)
	if avail.is_empty():
		used_spec_indices.clear()
		for i in range(SPECTRUM_POOL.size()):
			avail.append(i)
	var chosen_idx: int = avail[randi() % avail.size()]
	used_spec_indices.append(chosen_idx)
	return SPECTRUM_POOL[chosen_idx].duplicate(true)

func _get_eligible_teams() -> Array[String]:
	var out: Array[String] = []
	for t_name in team_order:
		if is_deathmatch and not bool(team_states[t_name]["in_deathmatch"]):
			continue
		out.append(t_name)
	return out

func _all_clues_submitted() -> bool:
	for t_name in _get_eligible_teams():
		if not bool(team_states[t_name]["has_clue"]):
			return false
	return true

func _all_guesses_submitted() -> bool:
	for t_name in _get_eligible_teams():
		if not bool(team_states[t_name]["has_guess"]):
			return false
	return true

func _count_submitted(flag_key: String) -> int:
	var cnt: int = 0
	for t_name in _get_eligible_teams():
		if bool(team_states[t_name][flag_key]):
			cnt += 1
	return cnt

func _start_next_round():
	if is_deathmatch:
		deathmatch_round += 1
	else:
		round_num += 1

	current_spec = _pick_next_spectrum()
	_reveal_anim = 0.0

	var eligible: Array[String] = _get_eligible_teams()
	var all_solo: bool = not eligible.is_empty()
	for t_name in eligible:
		var pls: Array = team_states[t_name]["team"].get("players", [])
		if pls.size() > 1:
			all_solo = false
			break

	target_val = clampi(int(round(float(current_spec["solo_target"]) / 10.0)), 0, SCALE_MAX) if all_solo else randi_range(0, SCALE_MAX)
	var cur_round_idx: int = deathmatch_round if is_deathmatch else round_num

	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		st["guess_val"] = 5
		st["has_guess"] = false
		st["round_pts"] = 0

		if not (t_name in eligible):
			st["sender_id"] = -1
			st["is_solo"] = false
			st["clue"] = ""
			st["has_clue"] = false
			continue

		var players: Array = st["team"].get("players", [])
		if players.size() <= 1:
			st["is_solo"] = true
			st["sender_id"] = -1
			st["has_clue"] = true
			st["clue"] = str(current_spec["solo_clue"]) if all_solo else "Solo"
		else:
			st["is_solo"] = false
			var sender_idx: int = (cur_round_idx - 1) % players.size()
			st["sender_id"] = _get_player_id(players[sender_idx])
			st["clue"] = ""
			st["has_clue"] = false

	current_phase = RoundPhase.GUESS if _all_clues_submitted() else RoundPhase.CLUE
	_update_all_ui()
	_sync_all_phones()

func _on_network_message(player_id: int, data: Dictionary):
	var msg_type: String = str(data.get("type", ""))
	var t_name: String = _get_team_name_for_player(player_id)
	if t_name.is_empty() or not team_states.has(t_name):
		return
	var st: Dictionary = team_states[t_name]
	if is_deathmatch and not bool(st["in_deathmatch"]):
		return

	if current_phase == RoundPhase.CLUE and msg_type == "wl_submit_clue":
		if bool(st["is_solo"]) or player_id != int(st["sender_id"]) or bool(st["has_clue"]):
			return
		var txt: String = str(data.get("clue", "")).strip_edges()
		if txt.is_empty():
			return
		st["clue"] = txt
		st["has_clue"] = true
		AudioManager.play_sfx("button_press")

		if _all_clues_submitted():
			_enter_guess_phase()
		else:
			_update_header_and_buttons()
			_update_cards_ui()
			if dial_canvas:
				dial_canvas.queue_redraw()
			_sync_team_phones(t_name)

	elif current_phase == RoundPhase.GUESS:
		if not bool(st["is_solo"]) and player_id == int(st["sender_id"]):
			return
		if bool(st["has_guess"]):
			return
		if msg_type == "wl_dial_preview":
			st["guess_val"] = clampi(int(data.get("val", 5)), 0, SCALE_MAX)
		elif msg_type == "wl_lock_guess":
			st["guess_val"] = clampi(int(data.get("val", 5)), 0, SCALE_MAX)
			st["has_guess"] = true
			AudioManager.play_sfx("button_press")
			_update_header_and_buttons()
			_update_cards_ui()
			if dial_canvas:
				dial_canvas.queue_redraw()
			_sync_team_phones(t_name)

func _enter_guess_phase():
	current_phase = RoundPhase.GUESS
	_update_all_ui()
	_sync_all_phones()

func _on_continue_pressed():
	if current_phase == RoundPhase.CLUE:
		for t_name in _get_eligible_teams():
			var st: Dictionary = team_states[t_name]
			if not bool(st["has_clue"]):
				st["clue"] = "Kein Hinweis"
				st["has_clue"] = true
		_enter_guess_phase()
	elif current_phase == RoundPhase.GUESS:
		_reveal_round()
	elif current_phase == RoundPhase.REVEAL:
		if not is_deathmatch and round_num < TOTAL_ROUNDS:
			_start_next_round()
		else:
			_check_end_or_deathmatch()

func _score_active_diff(diff: int) -> int:
	if diff == 0:
		return 4
	elif diff == 1:
		return 3
	elif diff == 2:
		return 2
	return 0

func _reveal_round():
	if current_phase == RoundPhase.REVEAL:
		return
	current_phase = RoundPhase.REVEAL

	var best_pts: int = 0
	var top_teams: Array[String] = []
	for t_name in _get_eligible_teams():
		var st: Dictionary = team_states[t_name]
		var g_val: int = int(st["guess_val"])
		var diff: int = absi(g_val - target_val)
		var pts: int = _score_active_diff(diff)
		st["round_pts"] = pts
		st["score"] = int(st["score"]) + pts
		if pts > best_pts:
			best_pts = pts
			top_teams = [t_name]
		elif pts == best_pts and pts > 0:
			top_teams.append(t_name)

	if best_pts == 4:
		AudioManager.play_sfx("confetti_pop")
	elif best_pts >= 2:
		AudioManager.play_sfx("healing")
	else:
		AudioManager.play_sfx("missed_punch")

	if _reveal_tween and _reveal_tween.is_valid():
		_reveal_tween.kill()
	_reveal_anim = 0.0
	_reveal_tween = create_tween()
	_reveal_tween.tween_method(func(v: float):
		_reveal_anim = v
		if dial_canvas:
			dial_canvas.queue_redraw()
	, 0.0, 1.0, 0.62).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	_update_scoreboard_ui()
	_update_header_and_buttons()
	_update_cards_ui()

	if best_pts > 0:
		status_label.text = "Zielzone: %d! Beste Runde (+%d Pkt): %s" % [target_val, best_pts, ", ".join(top_teams)]
	else:
		status_label.text = "Zielzone war %d. Leider kein Treffer in dieser Runde!" % target_val

	_sync_all_phones()
	if dial_canvas:
		dial_canvas.queue_redraw()

func _get_leading_team_names() -> Array[String]:
	var best_sc: int = -1
	var leaders: Array[String] = []
	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		if is_deathmatch and not bool(st["in_deathmatch"]):
			continue
		var sc: int = int(st["score"])
		if sc > best_sc:
			best_sc = sc
			leaders = [t_name]
		elif sc == best_sc:
			leaders.append(t_name)
	return leaders

func _check_end_or_deathmatch():
	var leaders: Array[String] = _get_leading_team_names()
	if leaders.size() > 1:
		is_deathmatch = true
		for t_name in team_order:
			team_states[t_name]["in_deathmatch"] = (t_name in leaders)
		_start_next_round()
	else:
		_finish_minigame()

func _finish_minigame():
	current_phase = RoundPhase.VICTORY
	var leaders: Array[String] = _get_leading_team_names()
	if leaders.is_empty():
		return

	var win_name: String = leaders[0]
	var winning_team: Dictionary = team_states[win_name]["team"]
	var board_points: int = 2
	if NetworkManager.current_minigame_index != -1:
		if NetworkManager.current_selecting_team_color == winning_team.get("color"):
			board_points = 3

		NetworkManager.minigame_winners[NetworkManager.current_minigame_index] = {
			"color": winning_team.get("color"),
			"points": board_points,
			"selecting_color": NetworkManager.current_selecting_team_color
		}

		for p in winning_team.get("players", []):
			var pid: int = _get_player_id(p)
			if pid != -1 and NetworkManager.player_sessions.has(pid):
				NetworkManager.player_sessions[pid]["score"] += board_points

	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Wellenlänge",
		"message": "%s liegt genau auf einer Wellenlänge!" % win_name
	})

	if winner_overlay:
		winner_overlay.visible = true
		winner_overlay.setup_winner(winning_team, board_points)

func _on_client_connected(player_id: int, _player_name: String = ""):
	if current_phase == RoundPhase.INTRO or current_phase == RoundPhase.VICTORY:
		NetworkManager.send_to_player(player_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "Wellenlänge",
			"message": "Lest die Regeln! Gleich starten alle Teams gleichzeitig."
		})
		return
	var t_name: String = _get_team_name_for_player(player_id)
	if not t_name.is_empty():
		_send_phone_state_for_player(player_id, t_name)

func _sync_all_phones():
	for t_name in team_order:
		_sync_team_phones(t_name)

func _sync_team_phones(t_name: String):
	var st: Dictionary = team_states[t_name]
	var t_dict: Dictionary = st["team"]
	for p in t_dict.get("players", []):
		var pid: int = _get_player_id(p)
		if pid != -1:
			_send_phone_state_for_player(pid, t_name)

func _send_phone_state_for_player(player_id: int, t_name: String):
	var st: Dictionary = team_states[t_name]
	if is_deathmatch and not bool(st["in_deathmatch"]):
		NetworkManager.send_to_player(player_id, {
			"type": "state_change",
			"state": "inactive",
			"title": "DEATHMATCH",
			"message": "Deathmatch! Nur die führenden Teams spielen um den Sieg."
		})
		return

	var role: String = "guesser"
	if not bool(st["is_solo"]) and player_id == int(st["sender_id"]):
		role = "sender"

	var ph: String = "wait"
	if current_phase == RoundPhase.CLUE:
		ph = "clue" if (role == "sender" and not bool(st["has_clue"])) else "wait"
	elif current_phase == RoundPhase.GUESS:
		ph = "guess" if (role == "guesser" and not bool(st["has_guess"])) else "wait"
	elif current_phase == RoundPhase.REVEAL:
		ph = "reveal"

	var t_col: Color = st["team"].get("color", Color.WHITE)
	var payload: Dictionary = {
		"type": "state_change",
		"state": "wellenlaenge",
		"phase": ph,
		"role": role,
		"round_num": deathmatch_round if is_deathmatch else round_num,
		"total_rounds": TOTAL_ROUNDS,
		"is_deathmatch": is_deathmatch,
		"left_label": str(current_spec.get("left", "")),
		"right_label": str(current_spec.get("right", "")),
		"team_color": "#" + t_col.to_html(false),
		"has_clue": bool(st["has_clue"]),
		"has_guess": bool(st["has_guess"]),
		"dial_val": int(st["guess_val"]),
		"guess_val": int(st["guess_val"]),
		"round_pts": int(st["round_pts"])
	}
	if role == "sender" or current_phase == RoundPhase.GUESS or current_phase == RoundPhase.REVEAL:
		payload["clue"] = str(st["clue"])
	if role == "sender" or current_phase == RoundPhase.REVEAL:
		payload["target_val"] = target_val

	NetworkManager.send_to_player(player_id, payload)

func _update_all_ui():
	_update_scoreboard_ui()
	_update_header_and_buttons()
	_update_cards_ui()
	if dial_canvas:
		dial_canvas.queue_redraw()

func _update_scoreboard_ui():
	for child in score_container.get_children():
		child.queue_free()

	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		var col: Color = st["team"].get("color", Color.WHITE)
		var sc: int = int(st["score"])

		var badge: PanelContainer = PanelContainer.new()
		badge.custom_minimum_size = Vector2(0, 46)
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color(0.08, 0.09, 0.14, 0.92)
		style.border_color = col
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		style.content_margin_left = 14.0
		style.content_margin_right = 14.0
		style.content_margin_top = 6.0
		style.content_margin_bottom = 6.0
		badge.add_theme_stylebox_override("panel", style)

		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)

		var dot: ColorRect = ColorRect.new()
		dot.custom_minimum_size = Vector2(14, 14)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = col
		hbox.add_child(dot)

		var lbl_name: Label = Label.new()
		lbl_name.text = t_name
		lbl_name.add_theme_color_override("font_color", col)
		lbl_name.add_theme_font_size_override("font_size", 19)
		hbox.add_child(lbl_name)

		var sep: Label = Label.new()
		sep.text = "|"
		sep.add_theme_color_override("font_color", Color(0.55, 0.6, 0.7))
		sep.add_theme_font_size_override("font_size", 19)
		hbox.add_child(sep)

		var lbl_pts: Label = Label.new()
		lbl_pts.text = "%d Pkt" % sc
		lbl_pts.add_theme_color_override("font_color", Color.WHITE)
		lbl_pts.add_theme_font_size_override("font_size", 19)
		hbox.add_child(lbl_pts)

		badge.add_child(hbox)
		if is_deathmatch and not bool(st["in_deathmatch"]):
			badge.modulate = Color(0.4, 0.4, 0.4, 0.45)
		score_container.add_child(badge)

func _update_header_and_buttons():
	var eligible_cnt: int = _get_eligible_teams().size()
	if is_deathmatch:
		round_label.text = "DEATHMATCH %d" % deathmatch_round
		round_label.add_theme_color_override("font_color", Color(1.0, 0.38, 0.38))
	else:
		round_label.text = "RUNDE %d / %d" % [round_num, TOTAL_ROUNDS]
		round_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))

	if current_phase == RoundPhase.CLUE:
		var clue_cnt: int = _count_submitted("has_clue")
		active_team_label.text = "PHASE 1: HINWEISE"
		active_team_label.add_theme_color_override("font_color", Color(0.45, 0.9, 1.0))
		clue_label.text = "Hinweise: %d / %d" % [clue_cnt, eligible_cnt]
		status_label.text = "Ein Sender pro Team sieht die Zielzone und sendet geheim ein Hinweiswort."
		btn_continue.text = "Weiter zum Einstellen"
	elif current_phase == RoundPhase.GUESS:
		var guess_cnt: int = _count_submitted("has_guess")
		active_team_label.text = "PHASE 2: LEISTEN EINSTELLEN"
		active_team_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
		clue_label.text = "Eingeloggt: %d / %d" % [guess_cnt, eligible_cnt]
		if _all_guesses_submitted():
			status_label.text = "Alle Teams haben eingeloggt! Klicke auf AUFLÖSEN für das Ergebnis."
		else:
			status_label.text = "Alle Partner sehen ihr Hinweiswort und stellen gleichzeitig ihre Leiste ein!"
		btn_continue.text = "AUFLÖSEN"
	elif current_phase == RoundPhase.REVEAL:
		active_team_label.text = "AUFLÖSUNG (ZIEL: %d)" % target_val
		active_team_label.add_theme_color_override("font_color", Color(0.42, 0.95, 0.56))
		clue_label.text = "Alle Leisten und Hinweise aufgedeckt!"
		if not is_deathmatch and round_num < TOTAL_ROUNDS:
			btn_continue.text = "NÄCHSTE RUNDE"
		else:
			var leaders: Array[String] = _get_leading_team_names()
			btn_continue.text = "DEATHMATCH" if leaders.size() > 1 else "SIEGEREHRUNG"

func _update_cards_ui():
	for t_name in team_order:
		if not team_cards.has(t_name):
			continue
		var st: Dictionary = team_states[t_name]
		var card = team_cards[t_name]
		if is_deathmatch and not bool(st["in_deathmatch"]):
			card.modulate = Color(0.4, 0.4, 0.4, 0.45)
			_set_card_answer_font_size(card, 18)
			card.set_custom_answer("Zuschauer", 2)
			continue

		card.modulate = Color.WHITE
		if current_phase == RoundPhase.CLUE:
			_set_card_answer_font_size(card, 20)
			if bool(st["has_clue"]):
				card.set_answer("Eingereicht!")
			else:
				card.set_custom_answer("Tippt gerade...", 0)
		elif current_phase == RoundPhase.GUESS:
			_set_card_answer_font_size(card, 20)
			if bool(st["has_guess"]):
				card.set_answer("Eingereicht!")
			else:
				card.set_custom_answer("Tippt gerade...", 0)
		elif current_phase == RoundPhase.REVEAL:
			var clue_str: String = str(st.get("clue", ""))
			var disp_clue: String = _fit_clue_for_card(clue_str)
			var clue_display: String = disp_clue if not disp_clue.is_empty() else "Kein Hinweis"
			var g_val: int = int(st.get("guess_val", 5))
			var pts: int = int(st.get("round_pts", 0))
			var reveal_font_size: int = 17
			if clue_display.length() > 20:
				reveal_font_size = 14
			elif clue_display.length() > 12:
				reveal_font_size = 15
			_set_card_answer_font_size(card, reveal_font_size)
			var pts_str: String = "+%d Pkt" % pts if pts > 0 else "0 Pkt"
			var card_txt: String = "Hinweis: %s\nTipp: %d (%s)" % [clue_display, g_val, pts_str]
			card.set_custom_answer(card_txt, 3 if pts > 0 else 2)

func _val_to_angle(v: float) -> float:
	return PI * (1.0 - clampf(v / float(SCALE_MAX), 0.0, 1.0))

func _draw_wedge(center: Vector2, r_in: float, r_out: float, v_start: float, v_end: float, col: Color):
	var pts: PackedVector2Array = PackedVector2Array()
	var steps: int = 16
	for i in range(steps + 1):
		var v: float = lerpf(v_start, v_end, float(i) / float(steps))
		var a: float = _val_to_angle(v)
		pts.append(center + Vector2(cos(a), -sin(a)) * r_out)
	for i in range(steps, -1, -1):
		var v2: float = lerpf(v_start, v_end, float(i) / float(steps))
		var a2: float = _val_to_angle(v2)
		pts.append(center + Vector2(cos(a2), -sin(a2)) * r_in)
	dial_canvas.draw_colored_polygon(pts, col)

func _on_dial_canvas_draw():
	if not dial_canvas:
		return
	var sz: Vector2 = dial_canvas.size
	if sz.x < 120.0 or sz.y < 120.0:
		return

	var font: Font = dial_canvas.get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font

	var rad: float = minf(sz.x * 0.22, sz.y * 0.48)
	var center: Vector2 = Vector2(sz.x * 0.5, sz.y * 0.88)

	# Links & Rechts Spektrum Boxen neben dem Rad
	var card_w: float = clampf(sz.x * 0.5 - rad - 150.0, 220.0, 360.0)
	var left_rect: Rect2 = Rect2(14.0, center.y - rad * 0.55 - 32.0, card_w, 92.0)
	var right_rect: Rect2 = Rect2(sz.x - 14.0 - card_w, center.y - rad * 0.55 - 32.0, card_w, 92.0)

	dial_canvas.draw_rect(left_rect, Color(0.08, 0.16, 0.28, 0.92), true)
	dial_canvas.draw_rect(left_rect, Color(0.36, 0.82, 1.0), false, 2.5)
	dial_canvas.draw_string(font, Vector2(left_rect.position.x + 8.0, left_rect.position.y + 26.0), "LINKS (0)", HORIZONTAL_ALIGNMENT_CENTER, left_rect.size.x - 16.0, 15, Color(0.55, 0.9, 1.0))
	dial_canvas.draw_string(font, Vector2(left_rect.position.x + 8.0, left_rect.position.y + 62.0), str(current_spec.get("left", "")), HORIZONTAL_ALIGNMENT_CENTER, left_rect.size.x - 16.0, 22, Color.WHITE)

	dial_canvas.draw_rect(right_rect, Color(0.26, 0.14, 0.08, 0.92), true)
	dial_canvas.draw_rect(right_rect, Color(1.0, 0.65, 0.25), false, 2.5)
	dial_canvas.draw_string(font, Vector2(right_rect.position.x + 8.0, right_rect.position.y + 26.0), "RECHTS (10)", HORIZONTAL_ALIGNMENT_CENTER, right_rect.size.x - 16.0, 15, Color(1.0, 0.82, 0.45))
	dial_canvas.draw_string(font, Vector2(right_rect.position.x + 8.0, right_rect.position.y + 62.0), str(current_spec.get("right", "")), HORIZONTAL_ALIGNMENT_CENTER, right_rect.size.x - 16.0, 22, Color.WHITE)

	# Äußerer Halbkreis & Skalenstriche
	var bg_pts: PackedVector2Array = PackedVector2Array([center])
	for i in range(49):
		var a: float = PI * (1.0 - float(i) / 48.0)
		bg_pts.append(center + Vector2(cos(a), -sin(a)) * rad)
	dial_canvas.draw_colored_polygon(bg_pts, Color(0.11, 0.14, 0.22, 0.96))

	if current_phase == RoundPhase.REVEAL and _reveal_anim > 0.02:
		var t_f: float = float(target_val)
		_draw_wedge(center, 10.0, rad, maxf(0.0, t_f - 2.5), minf(float(SCALE_MAX), t_f + 2.5), Color(0.24, 0.78, 0.96, 0.92 * _reveal_anim))
		_draw_wedge(center, 10.0, rad, maxf(0.0, t_f - 1.5), minf(float(SCALE_MAX), t_f + 1.5), Color(0.96, 0.54, 0.18, 0.95 * _reveal_anim))
		_draw_wedge(center, 10.0, rad, maxf(0.0, t_f - 0.5), minf(float(SCALE_MAX), t_f + 0.5), Color(1.0, 0.86, 0.28, 0.98 * _reveal_anim))
	else:
		# Geschlossene Metall-Blende
		var sh_pts: PackedVector2Array = PackedVector2Array([center])
		for j in range(49):
			var a_s: float = PI * (1.0 - float(j) / 48.0)
			sh_pts.append(center + Vector2(cos(a_s), -sin(a_s)) * rad)
		dial_canvas.draw_colored_polygon(sh_pts, Color(0.16, 0.20, 0.30, 0.96))
		dial_canvas.draw_string(font, Vector2(center.x - 160.0, center.y - rad * 0.45), "ZIELZONE VERDECKT", HORIZONTAL_ALIGNMENT_CENTER, 320.0, 18, Color(0.75, 0.84, 0.96, 0.85))

	# Messing-Rahmen & Skalenstriche 0 bis 10
	var rim_pts: PackedVector2Array = PackedVector2Array()
	for r_i in range(49):
		var a_r: float = PI * (1.0 - float(r_i) / 48.0)
		rim_pts.append(center + Vector2(cos(a_r), -sin(a_r)) * rad)
	dial_canvas.draw_polyline(rim_pts, Color(0.88, 0.72, 0.28), 4.0, true)
	dial_canvas.draw_line(center - Vector2(rad, 0.0), center + Vector2(rad, 0.0), Color(0.88, 0.72, 0.28), 4.0)

	for tk in range(0, SCALE_MAX + 1):
		var a_t: float = _val_to_angle(float(tk))
		var dir_t: Vector2 = Vector2(cos(a_t), -sin(a_t))
		dial_canvas.draw_line(center + dir_t * (rad - 8.0), center + dir_t * (rad + 6.0), Color(1.0, 0.92, 0.65, 0.9), 2.2)

	# In der Auflösung alle Team-Leisten in Teamfarbe zeichnen (aufgefächert & überlappungsfrei)
	var badge_entries: Array[Dictionary] = []
	if current_phase == RoundPhase.REVEAL:
		var val_groups: Dictionary = {}
		for t_name in _get_eligible_teams():
			var st: Dictionary = team_states[t_name]
			var g_val: int = clampi(int(st["guess_val"]), 0, SCALE_MAX)
			var t_col: Color = st["team"].get("color", Color.WHITE)
			if not val_groups.has(g_val):
				val_groups[g_val] = []
			val_groups[g_val].append({
				"team": t_name,
				"val": g_val,
				"color": t_col
			})

		var drawn_needles: Array[Dictionary] = []
		for g_val in range(0, SCALE_MAX + 1):
			if not val_groups.has(g_val):
				continue
			var grp: Array = val_groups[g_val]
			var k: int = grp.size()
			var base_a: float = _val_to_angle(float(g_val))
			var spread_step: float = minf(0.032, 0.14 / float(maxi(1, k - 1))) if k > 1 else 0.0
			var per_ring: int = 1 if (g_val == 0 or g_val == SCALE_MAX) else 3

			for idx in range(k):
				var entry: Dictionary = grp[idx]
				var t_col: Color = entry["color"]
				var na: float = base_a
				if k > 1:
					na = clampf(base_a + (float(idx) - float(k - 1) * 0.5) * spread_step, 0.015, PI - 0.015)
				var dir_needle: Vector2 = Vector2(cos(na), -sin(na))
				drawn_needles.append({
					"dir": dir_needle,
					"color": t_col,
					"shared": (k > 1)
				})

				var ring_idx: int = idx / per_ring
				var col_idx: int = idx % per_ring
				var row_start: int = ring_idx * per_ring
				var row_count: int = mini(per_ring, k - row_start)
				var r_ring: float = rad + 56.0 + float(ring_idx) * 36.0
				var ang_step: float = 35.0 / maxf(180.0, r_ring)
				var a_badge: float = base_a
				if g_val == 0:
					a_badge = PI - 0.045 - float(col_idx) * ang_step
				elif g_val == SCALE_MAX:
					a_badge = 0.045 + float(col_idx) * ang_step
				else:
					a_badge = base_a + (float(col_idx) - float(row_count - 1) * 0.5) * ang_step

				var badge_pos: Vector2 = center + Vector2(cos(a_badge), -sin(a_badge)) * r_ring
				badge_entries.append({
					"edge": center + dir_needle * rad,
					"pos": badge_pos,
					"val": g_val,
					"color": t_col
				})

		# 1. Dunkle Umrandung für alle Nadeln
		for n_entry in drawn_needles:
			var n_dir: Vector2 = n_entry["dir"]
			var n_tip: Vector2 = center + n_dir * (rad - 2.0)
			var outline_w: float = 7.0 if bool(n_entry["shared"]) else 8.0
			dial_canvas.draw_line(center, n_tip, Color(0.03, 0.04, 0.08, 0.92), outline_w, true)

		# 2. Farbige Team-Linien darüber, damit keine Kontur eine Teamfarbe verdeckt
		for n_entry in drawn_needles:
			var n_dir: Vector2 = n_entry["dir"]
			var n_col: Color = n_entry["color"]
			var n_tip: Vector2 = center + n_dir * (rad - 2.0)
			var line_w: float = 4.2 if bool(n_entry["shared"]) else 5.0
			dial_canvas.draw_line(center, n_tip, n_col, line_w, true)

		# 3. Verbindungslinien zu den äußeren Team-Badges (vor Skalen-Zahlen)
		for b_entry in badge_entries:
			var b_col: Color = b_entry["color"]
			var b_edge: Vector2 = b_entry["edge"]
			var b_pos: Vector2 = b_entry["pos"]
			dial_canvas.draw_line(b_edge, b_pos, Color(b_col.r, b_col.g, b_col.b, 0.78), 2.0, true)

	# Äußere Skalen-Zahlen 0 bis 10 nach Nadeln und Verbindungslinien zeichnen, damit sie immer sichtbar bleiben
	for tk_lbl in range(0, SCALE_MAX + 1):
		var a_lbl: float = _val_to_angle(float(tk_lbl))
		var dir_lbl: Vector2 = Vector2(cos(a_lbl), -sin(a_lbl))
		var lbl_pos: Vector2 = center + dir_lbl * (rad + 22.0) + Vector2(-14.0, 5.5)
		dial_canvas.draw_string_outline(font, lbl_pos, str(tk_lbl), HORIZONTAL_ALIGNMENT_CENTER, 28.0, 16, 4, Color(0.02, 0.02, 0.04))
		dial_canvas.draw_string(font, lbl_pos, str(tk_lbl), HORIZONTAL_ALIGNMENT_CENTER, 28.0, 16, Color(1.0, 0.94, 0.72))

	# 4. Äußere Team-Badges obenauf zeichnen, damit jedes Team klar lesbar bleibt
	for b_entry in badge_entries:
		var b_pos: Vector2 = b_entry["pos"]
		var b_col: Color = b_entry["color"]
		var b_val_str: String = str(int(b_entry["val"]))
		dial_canvas.draw_circle(b_pos, 16.0, Color(0.04, 0.05, 0.08, 0.96))
		dial_canvas.draw_circle(b_pos, 13.5, b_col)
		dial_canvas.draw_string_outline(font, b_pos + Vector2(-18.0, 5.5), b_val_str, HORIZONTAL_ALIGNMENT_CENTER, 36.0, 15, 3, Color(0.02, 0.02, 0.04))
		dial_canvas.draw_string(font, b_pos + Vector2(-18.0, 5.5), b_val_str, HORIZONTAL_ALIGNMENT_CENTER, 36.0, 15, Color.WHITE)

	dial_canvas.draw_circle(center, 18.0, Color(0.95, 0.8, 0.28))
	dial_canvas.draw_circle(center, 11.0, Color(0.1, 0.12, 0.18))

func _get_team_name_for_player(player_id: int) -> String:
	for t_name in team_order:
		var t_dict: Dictionary = team_states[t_name]["team"]
		for p in t_dict.get("players", []):
			if _get_player_id(p) == player_id:
				return t_name
	return ""

func _get_player_id(player_dict: Dictionary) -> int:
	if player_dict.has("id"):
		var raw_id: int = int(player_dict["id"])
		if NetworkManager.player_sessions.is_empty() or NetworkManager.player_sessions.has(raw_id):
			return raw_id
	if player_dict.has("peer_id"):
		var raw_peer_id: int = int(player_dict["peer_id"])
		if NetworkManager.player_sessions.is_empty() or NetworkManager.player_sessions.has(raw_peer_id):
			return raw_peer_id
	var target_name: String = str(player_dict.get("name", "")).strip_edges().to_lower()
	if not target_name.is_empty():
		for pid in NetworkManager.player_sessions.keys():
			var s_name: String = str(NetworkManager.player_sessions[pid].get("name", "")).strip_edges().to_lower()
			if s_name == target_name:
				return int(pid)
	if player_dict.has("id"):
		return int(player_dict["id"])
	if player_dict.has("peer_id"):
		return int(player_dict["peer_id"])
	return -1

func _connect_buttons_sfx(node: Node):
	if node is BaseButton:
		if not node.pressed.is_connected(_on_any_button_sfx):
			node.pressed.connect(_on_any_button_sfx)
	for child in node.get_children():
		_connect_buttons_sfx(child)

func _on_any_button_sfx():
	AudioManager.play_sfx("button_press")
