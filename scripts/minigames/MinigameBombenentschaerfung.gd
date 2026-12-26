extends Control

const MATCH_DURATION_SEC: float = 180.0
const MAX_STRIKES: int = 3
const TOTAL_MODULES: int = 4

const WIRE_COLORS: Array[String] = ["ROT", "BLAU", "GELB", "WEISS"]
const BTN_COLORS: Array[String] = ["ROT", "BLAU", "GELB", "WEISS"]
const BTN_WORDS: Array[String] = ["STOPP", "HALTEN", "SPRENGEN", "DRÜCKEN"]
const LED_LABELS: Array[String] = ["SIG", "CAR", "FRK"]

const SYMBOL_COLUMNS: Array = [
	["crown", "eye", "lightning", "anchor", "star", "key"],
	["moon", "skull", "crown", "hourglass", "spiral", "lightning"],
	["spiral", "key", "eye", "moon", "skull", "hourglass"]
]

const SWITCH_CODEWORDS: Dictionary = {
	"ALPHA": [1, 0, 1, 0],
	"DELTA": [0, 1, 1, 0],
	"OMEGA": [1, 1, 0, 1],
	"SIGMA": [0, 0, 1, 1]
}

const MODULE_LABELS: Array[String] = ["KABEL", "KNOPF", "SYMBOLE", "SCHALTER"]

enum MatchPhase {
	INTRO,
	COUNTDOWN,
	PLAYING,
	VICTORY
}

class BombHousingCanvas extends Control:
	var team_name: String = ""
	var team_color: Color = Color.WHITE
	var serial: String = "K4R7"
	var batteries: int = 2
	var led_label: String = "SIG"
	var status: String = "active"
	var defused_count: int = 0
	var current_module_idx: int = 0
	var strikes: int = 0
	var time_left_sec: float = 180.0
	var strike_flash: float = 0.0
	var pulse_t: float = 0.0
	var last_msg: String = "Bereit..."

	func _process(delta: float):
		pulse_t += delta
		if strike_flash > 0.0:
			strike_flash = maxf(0.0, strike_flash - delta * 2.5)
		queue_redraw()

	func trigger_strike_flash():
		strike_flash = 1.0
		queue_redraw()

	func _draw():
		var sz: Vector2 = size
		if sz.x < 60.0 or sz.y < 60.0:
			return

		var font: Font = get_theme_default_font()
		if font == null:
			font = ThemeDB.fallback_font

		# Äußeres Bombe-Gehäuse
		var case_rect: Rect2 = Rect2(Vector2(2.0, 2.0), sz - Vector2(4.0, 4.0))
		var bg_col: Color = Color(0.11, 0.13, 0.19, 0.96)
		if status == "defused":
			bg_col = Color(0.07, 0.19, 0.12, 0.96)
		elif status == "exploded":
			bg_col = Color(0.24, 0.07, 0.08, 0.96)
		elif strike_flash > 0.05:
			bg_col = bg_col.lerp(Color(0.65, 0.12, 0.12, 0.98), strike_flash * 0.65)

		draw_rect(case_rect, bg_col, true)
		var rim_col: Color = Color(0.28, 0.92, 0.45) if status == "defused" else (Color(1.0, 0.28, 0.28) if status == "exploded" else team_color)
		draw_rect(case_rect, rim_col, false, 3.0)

		# Gelb-Schwarze Warnstreifen oben & unten
		var stripe_h: float = 8.0
		var stripe_w: float = 16.0
		var num_s: int = int(ceil((sz.x - 8.0) / stripe_w))
		for i in range(num_s):
			var sx: float = 4.0 + float(i) * stripe_w
			var sw: float = minf(stripe_w, sz.x - 4.0 - sx)
			if sw <= 0.0:
				break
			var sc: Color = Color(0.86, 0.68, 0.16, 0.88) if (i % 2 == 0) else Color(0.08, 0.09, 0.12, 0.95)
			draw_rect(Rect2(sx, 4.0, sw, stripe_h), sc, true)
			draw_rect(Rect2(sx, sz.y - 4.0 - stripe_h, sw, stripe_h), sc, true)

		# Team-Header + Seriennummer / Batterien / LED
		var top_y: float = 20.0
		draw_string_outline(font, Vector2(14.0, top_y + 18.0), team_name, HORIZONTAL_ALIGNMENT_LEFT, sz.x * 0.48, 22, 4, Color(0.02, 0.02, 0.04))
		draw_string(font, Vector2(14.0, top_y + 18.0), team_name, HORIZONTAL_ALIGNMENT_LEFT, sz.x * 0.48, 22, team_color)

		var spec_str: String = "SN:%s | BAT:%d | LED:%s" % [serial, batteries, led_label]
		draw_string(font, Vector2(sz.x * 0.46, top_y + 17.0), spec_str, HORIZONTAL_ALIGNMENT_RIGHT, sz.x * 0.50, 15, Color(0.78, 0.86, 0.98))

		# Mittlere Zeile: Digital-Display links, 3 Strike-X rechts
		var disp_rect: Rect2 = Rect2(14.0, 50.0, sz.x * 0.50, 54.0)
		draw_rect(disp_rect, Color(0.04, 0.05, 0.08, 0.98), true)
		draw_rect(disp_rect, Color(0.32, 0.38, 0.52), false, 2.0)

		var disp_txt: String = ""
		var disp_col: Color = Color(1.0, 0.32, 0.32)
		if status == "defused":
			disp_txt = "ENTSCHÄRFT!"
			disp_col = Color(0.35, 0.98, 0.48)
		elif status == "exploded":
			disp_txt = "EXPLODIERT!"
			disp_col = Color(1.0, 0.25, 0.25)
		else:
			var sec_i: int = maxi(0, int(ceil(time_left_sec)))
			disp_txt = "%02d:%02d" % [sec_i / 60, sec_i % 60]
			disp_col = Color(1.0, 0.36, 0.32) if sec_i <= 30 else Color(1.0, 0.85, 0.28)
		draw_string(font, Vector2(disp_rect.position.x, disp_rect.position.y + 38.0), disp_txt, HORIZONTAL_ALIGNMENT_CENTER, disp_rect.size.x, 30, disp_col)

		# 3 Strike-Lampen
		var strike_x0: float = disp_rect.end.x + 14.0
		var box_w: float = maxf(32.0, (sz.x - strike_x0 - 26.0) / 3.0)
		for s_i in range(MAX_STRIKES):
			var bx: float = strike_x0 + float(s_i) * (box_w + 6.0)
			var sr: Rect2 = Rect2(bx, 50.0, box_w, 54.0)
			var is_lit: bool = (s_i < strikes)
			draw_rect(sr, Color(0.45, 0.08, 0.1, 0.95) if is_lit else Color(0.05, 0.06, 0.1, 0.95), true)
			draw_rect(sr, Color(1.0, 0.32, 0.32) if is_lit else Color(0.3, 0.34, 0.45), false, 2.0)
			draw_string(font, Vector2(sr.position.x, sr.position.y + 38.0), "X", HORIZONTAL_ALIGNMENT_CENTER, sr.size.x, 30, Color(1.0, 0.25, 0.25) if is_lit else Color(0.25, 0.28, 0.36))

		# 4 Modul-Anzeigen
		var mod_y: float = 114.0
		var mod_h: float = maxf(38.0, sz.y - mod_y - 42.0)
		var mod_w: float = (sz.x - 28.0 - 30.0) / 4.0
		for m_i in range(TOTAL_MODULES):
			var mx: float = 14.0 + float(m_i) * (mod_w + 10.0)
			var mr: Rect2 = Rect2(mx, mod_y, mod_w, mod_h)
			var solved: bool = (m_i < defused_count)
			var active_m: bool = (status == "active" and m_i == current_module_idx)
			var m_fill: Color = Color(0.12, 0.42, 0.22, 0.95) if solved else (Color(0.32, 0.24, 0.1, 0.95) if active_m else Color(0.07, 0.08, 0.12, 0.92))
			var pulse_border: Color = Color(1.0, 0.88, 0.32) if (int(pulse_t * 3.0) % 2 == 0) else Color(0.95, 0.55, 0.2)
			var m_rim: Color = Color(0.36, 0.95, 0.48) if solved else (pulse_border if active_m else Color(0.32, 0.38, 0.5))
			draw_rect(mr, m_fill, true)
			draw_rect(mr, m_rim, false, 2.5 if active_m else 2.0)
			var m_title: String = "%d:%s" % [m_i + 1, MODULE_LABELS[m_i]]
			var m_state: String = "OK" if solved else ("AKTIV" if active_m else "OFFEN")
			draw_string(font, Vector2(mr.position.x + 2.0, mr.position.y + mr.size.y * 0.44), m_title, HORIZONTAL_ALIGNMENT_CENTER, mr.size.x - 4.0, 14, Color.WHITE)
			draw_string(font, Vector2(mr.position.x + 2.0, mr.position.y + mr.size.y * 0.80), m_state, HORIZONTAL_ALIGNMENT_CENTER, mr.size.x - 4.0, 13, m_rim)

		# Letzte Statusmeldung ganz unten
		draw_string(font, Vector2(14.0, sz.y - 16.0), last_msg, HORIZONTAL_ALIGNMENT_CENTER, sz.x - 28.0, 15, Color(0.88, 0.93, 1.0))

var match_phase: MatchPhase = MatchPhase.INTRO
var time_remaining: float = MATCH_DURATION_SEC
var timer_paused: bool = false
var _last_displayed_sec: int = -1
var _countdown_timer: float = 0.0
var _countdown_step: String = ""
var _countdown_tween: Tween = null

var team_order: Array[String] = []
var team_states: Dictionary = {}
var team_canvases: Dictionary = {}
var _tex_cache: Dictionary = {}

@onready var bg_tilemap = get_node_or_null("BackgroundTileMap")
@onready var gameplay_bg = get_node_or_null("GameplayBg")
@onready var gameplay_dim = get_node_or_null("GameplayDim")
@onready var pixel_back_btn = get_node_or_null("PixelBackButton")

@onready var intro_container = $IntroContainer
@onready var start_game_button = $IntroContainer/VBox/StartGameButton

@onready var gameplay_container = $GameplayContainer
@onready var score_container = $GameplayContainer/MainVBox/ScoreContainer
@onready var bombs_grid = $GameplayContainer/MainVBox/BombsGrid
@onready var status_label = $GameplayContainer/MainVBox/BottomPanel/Margin/HBox/StatusLabel
@onready var timer_label = $GameplayContainer/MainVBox/BottomPanel/Margin/HBox/TimerLabel
@onready var btn_pause_timer = $GameplayContainer/MainVBox/BottomPanel/Margin/HBox/RightActions/BtnPauseTimer
@onready var btn_finish_now = $GameplayContainer/MainVBox/BottomPanel/Margin/HBox/RightActions/BtnFinishNow
@onready var countdown_label = $CountdownLabel
@onready var winner_overlay = get_node_or_null("MinigameWinnerOverlay")

func _ready():
	AudioManager.play_music("bombenentschaerfung")
	randomize()

	_init_teams()
	_connect_buttons_sfx(self)

	NetworkManager.message_received.connect(_on_network_message)
	NetworkManager.client_connected.connect(_on_client_connected)

	if start_game_button:
		start_game_button.pressed.connect(_on_start_game_pressed)
	if btn_pause_timer:
		btn_pause_timer.pressed.connect(_on_pause_timer_pressed)
	if btn_finish_now:
		btn_finish_now.pressed.connect(_finish_match)

	if bg_tilemap:
		bg_tilemap.visible = true
	if gameplay_bg:
		gameplay_bg.visible = false
	if gameplay_dim:
		gameplay_dim.visible = false

	intro_container.visible = true
	gameplay_container.visible = false
	countdown_label.visible = false
	if winner_overlay:
		winner_overlay.visible = false
	if pixel_back_btn:
		pixel_back_btn.visible = true

	_setup_intro_scroll()

	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Bombenentschärfung",
		"message": "Lest die Regeln! Gleich werden die Rollen verteilt."
	})

func _exit_tree():
	if _countdown_tween and _countdown_tween.is_valid():
		_countdown_tween.kill()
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
		var fallback_names: Array[String] = ["Team Rot", "Team Blau"]
		var fallback_colors: Array[Color] = [
			Color(0.95, 0.35, 0.35, 1.0),
			Color(0.35, 0.65, 1.0, 1.0)
		]
		var fallback_chars: Array[String] = ["Luca", "Anna", "Janek", "Lia"]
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
		var players: Array = t.get("players", [])
		var defuser_id: int = -1
		var roles_by_pid: Dictionary = {}
		if players.size() <= 1:
			if players.size() == 1:
				var pid0: int = _get_player_id(players[0])
				defuser_id = pid0
				roles_by_pid[pid0] = "solo"
		else:
			for p_idx in range(players.size()):
				var pid: int = _get_player_id(players[p_idx])
				if p_idx == 0:
					defuser_id = pid
					roles_by_pid[pid] = "defuser"
				else:
					roles_by_pid[pid] = "expert"

		var bomb: Dictionary = _generate_bomb_for_team()
		team_order.append(t_name)
		team_states[t_name] = {
			"team": t,
			"defuser_id": defuser_id,
			"roles": roles_by_pid,
			"bomb": bomb,
			"status": "active",
			"current_module_idx": 0,
			"defused_count": 0,
			"strikes": 0,
			"finish_elapsed": 9999.0,
			"last_solve_elapsed": 9999.0,
			"cut_wires": [],
			"symbol_progress": [],
			"last_msg": "Modul 1: Kabel prüfen!"
		}

func _col_contains_all(col: Array, subset: Array) -> bool:
	for s in subset:
		if not (s in col):
			return false
	return true

func _generate_bomb_for_team() -> Dictionary:
	var consonants: String = "BCDFGHJKLMNPQRSTVWXZ"
	var all_letters: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
	var vowels: String = "AEIOU"
	var l1: String = all_letters[randi() % all_letters.length()]
	var d1: int = randi_range(1, 9)
	var l2: String = consonants[randi() % consonants.length()]
	var d2: int = randi_range(1, 9)
	var serial: String = "%s%d%s%d" % [l1, d1, l2, d2]
	var serial_last_odd: bool = (d2 % 2 == 1)
	var serial_has_vowel: bool = (l1 in vowels) or (l2 in vowels)

	var batteries: int = randi_range(1, 3)
	var led_label: String = LED_LABELS[randi() % LED_LABELS.size()]

	# Modul 0: Kabel (4 Kabel aus ROT, BLAU, GELB, WEISS)
	var wires: Array[String] = []
	for _w in range(4):
		wires.append(WIRE_COLORS[randi() % WIRE_COLORS.size()])
	var red_count: int = 0
	var blue_count: int = 0
	var yellow_count: int = 0
	var last_red_idx: int = 0
	for i in range(4):
		if wires[i] == "ROT":
			red_count += 1
			last_red_idx = i
		elif wires[i] == "BLAU":
			blue_count += 1
		elif wires[i] == "GELB":
			yellow_count += 1

	var correct_wire_idx: int = 1
	if red_count > 1 and serial_last_odd:
		correct_wire_idx = last_red_idx
	elif wires[3] == "GELB" and red_count == 0:
		correct_wire_idx = 0
	elif blue_count == 1:
		correct_wire_idx = 0
	elif yellow_count > 1:
		correct_wire_idx = 3
	else:
		correct_wire_idx = 1

	# Modul 1: Not-Knopf
	var btn_color: String = BTN_COLORS[randi() % BTN_COLORS.size()]
	var btn_word: String = BTN_WORDS[randi() % BTN_WORDS.size()]
	var strip_color: String = BTN_COLORS[randi() % BTN_COLORS.size()]
	var must_hold: bool = true
	if btn_color == "BLAU" and btn_word == "STOPP":
		must_hold = true
	elif batteries > 1 and btn_word == "SPRENGEN":
		must_hold = false
	elif btn_color == "WEISS" and led_label == "CAR":
		must_hold = true
	elif batteries == 3 and led_label == "FRK":
		must_hold = false
	elif btn_color == "ROT" and btn_word == "HALTEN":
		must_hold = false
	else:
		must_hold = true

	var release_digit: String = "1"
	if strip_color == "BLAU":
		release_digit = "4"
	elif strip_color == "GELB":
		release_digit = "5"

	# Modul 2: Symbole (eindeutige 4er-Auswahl aus einer der 3 Spalten)
	var col_idx: int = randi() % SYMBOL_COLUMNS.size()
	var chosen_col: Array = SYMBOL_COLUMNS[col_idx]
	var picked_indices: Array[int] = [0, 1, 2, 3]
	for _try in range(40):
		var cand: Array[int] = [0, 1, 2, 3, 4, 5]
		cand.shuffle()
		var sub_idx: Array[int] = [cand[0], cand[1], cand[2], cand[3]]
		sub_idx.sort()
		var sub_syms: Array = [chosen_col[sub_idx[0]], chosen_col[sub_idx[1]], chosen_col[sub_idx[2]], chosen_col[sub_idx[3]]]
		var unique: bool = true
		for o_i in range(SYMBOL_COLUMNS.size()):
			if o_i != col_idx and _col_contains_all(SYMBOL_COLUMNS[o_i], sub_syms):
				unique = false
				break
		if unique:
			picked_indices = sub_idx
			break

	var solution_order: Array[String] = []
	for pi in picked_indices:
		solution_order.append(str(chosen_col[pi]))
	var display_grid: Array[String] = solution_order.duplicate()
	display_grid.shuffle()

	# Modul 3: Schalter
	var cw_keys: Array = SWITCH_CODEWORDS.keys()
	var codeword: String = str(cw_keys[randi() % cw_keys.size()])
	var sol_bits: Array[int] = []
	for bit in SWITCH_CODEWORDS[codeword]:
		sol_bits.append(int(bit))
	if serial_has_vowel:
		sol_bits[0] = 1 - sol_bits[0]
	if batteries == 3:
		sol_bits[3] = 1 - sol_bits[3]
	if led_label == "FRK":
		sol_bits[1] = 1 - sol_bits[1]

	return {
		"serial": serial,
		"serial_last_odd": serial_last_odd,
		"serial_has_vowel": serial_has_vowel,
		"batteries": batteries,
		"led_label": led_label,
		"wires": wires,
		"correct_wire_idx": correct_wire_idx,
		"btn_color": btn_color,
		"btn_word": btn_word,
		"strip_color": strip_color,
		"must_hold": must_hold,
		"release_digit": release_digit,
		"symbol_grid": display_grid,
		"symbol_solution": solution_order,
		"codeword": codeword,
		"switch_solution": sol_bits
	}

func _on_start_game_pressed():
	if bg_tilemap:
		bg_tilemap.visible = false
	if gameplay_bg:
		var bg_tex: Texture2D = _load_texture_safe("res://assets/minigames/bombenentschaerfung/bombenentschaerfung_bg.jpg")
		if bg_tex != null:
			gameplay_bg.texture = bg_tex
		gameplay_bg.visible = true
	if gameplay_dim:
		gameplay_dim.visible = true

	intro_container.visible = false
	gameplay_container.visible = true
	if pixel_back_btn:
		pixel_back_btn.visible = true

	time_remaining = MATCH_DURATION_SEC
	timer_paused = false
	_last_displayed_sec = -1
	_build_bombs_grid()
	_update_scoreboard_ui()
	_update_timer_ui()
	_start_countdown()

func _build_bombs_grid():
	for child in bombs_grid.get_children():
		child.queue_free()
	team_canvases.clear()

	bombs_grid.columns = 1 if team_order.size() <= 1 else (2 if team_order.size() <= 4 else 3)

	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		var bomb: Dictionary = st["bomb"]
		var t_col: Color = st["team"].get("color", Color.WHITE)

		var cv: BombHousingCanvas = BombHousingCanvas.new()
		cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cv.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cv.custom_minimum_size = Vector2(360, 210)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.team_name = t_name
		cv.team_color = t_col
		cv.serial = str(bomb["serial"])
		cv.batteries = int(bomb["batteries"])
		cv.led_label = str(bomb["led_label"])
		cv.time_left_sec = time_remaining
		bombs_grid.add_child(cv)
		team_canvases[t_name] = cv

func _start_countdown():
	match_phase = MatchPhase.COUNTDOWN
	_countdown_step = "3"
	_countdown_timer = 3.0
	AudioManager.play_sfx("countdown_321go")
	_show_countdown_text("3")
	status_label.text = "Macht euch bereit! Rollen stehen auf den Smartphones."

	for t_name in team_order:
		_sync_team_phones(t_name, "countdown")

func _show_countdown_text(txt: String):
	if not countdown_label:
		return
	countdown_label.visible = true
	countdown_label.text = txt
	countdown_label.scale = Vector2(1.45, 1.45)
	countdown_label.pivot_offset = countdown_label.size * 0.5
	if _countdown_tween and _countdown_tween.is_valid():
		_countdown_tween.kill()
	_countdown_tween = create_tween()
	_countdown_tween.tween_property(countdown_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _begin_playing():
	match_phase = MatchPhase.PLAYING
	if countdown_label:
		countdown_label.visible = false
	status_label.text = "Die Zeit läuft! Redet laut und entschärft alle 4 Module."
	for t_name in team_order:
		_sync_team_phones(t_name)

func _process(delta: float):
	if match_phase == MatchPhase.COUNTDOWN:
		_countdown_timer -= delta
		var next_step: String = ""
		if _countdown_timer > 2.0:
			next_step = "3"
		elif _countdown_timer > 1.0:
			next_step = "2"
		elif _countdown_timer > 0.0:
			next_step = "1"
		else:
			_begin_playing()
			return
		if next_step != _countdown_step:
			_countdown_step = next_step
			_show_countdown_text(_countdown_step)
		return

	if match_phase != MatchPhase.PLAYING:
		return
	if not timer_paused:
		time_remaining = maxf(0.0, time_remaining - delta)
		_update_timer_ui()
		for t_name in team_order:
			if team_canvases.has(t_name):
				team_canvases[t_name].time_left_sec = time_remaining
		if time_remaining <= 0.0:
			_finish_match()

func _fmt_time(sec_f: float) -> String:
	var sec_i: int = maxi(0, int(ceil(sec_f)))
	return "%02d:%02d" % [sec_i / 60, sec_i % 60]

func _on_network_message(player_id: int, data: Dictionary):
	if match_phase != MatchPhase.PLAYING:
		return
	if str(data.get("type", "")) != "bomb_action":
		return

	var t_name: String = _get_team_name_for_player(player_id)
	if t_name.is_empty() or not team_states.has(t_name):
		return

	var st: Dictionary = team_states[t_name]
	if str(st["status"]) != "active":
		return

	var roles: Dictionary = st["roles"]
	var p_role: String = str(roles.get(player_id, "expert"))
	if p_role != "defuser" and p_role != "solo":
		return

	var bomb: Dictionary = st["bomb"]
	var m_idx: int = int(st["current_module_idx"])
	var req_mod: String = str(data.get("module", ""))

	if m_idx == 0 and req_mod == "wires":
		var w_idx: int = int(data.get("wire_idx", -1))
		if w_idx < 0 or w_idx >= 4:
			return
		var cut_arr: Array = st["cut_wires"]
		if w_idx in cut_arr:
			return
		cut_arr.append(w_idx)
		if w_idx == int(bomb["correct_wire_idx"]):
			_on_module_solved(t_name, "Kabel %d richtig durchtrennt!" % (w_idx + 1))
		else:
			_on_bomb_strike(t_name, "Falsches Kabel (%d) geschnitten!" % (w_idx + 1))
	elif m_idx == 1 and req_mod == "button":
		var mode: String = str(data.get("mode", "tap"))
		var must_hold: bool = bool(bomb["must_hold"])
		if mode == "tap":
			if not must_hold:
				_on_module_solved(t_name, "Not-Knopf korrekt angetippt!")
			else:
				_on_bomb_strike(t_name, "Not-Knopf hätte gehalten werden müssen!")
		elif mode == "release":
			if not must_hold:
				_on_bomb_strike(t_name, "Not-Knopf hätte nur kurz getippt werden dürfen!")
			else:
				var dig: String = str(bomb["release_digit"])
				var submitted_t: String = str(data.get("timer_str", ""))
				var ok_dig: bool = (dig in submitted_t) or (dig in _fmt_time(time_remaining)) or (dig in _fmt_time(time_remaining + 1.0)) or (dig in _fmt_time(maxf(0.0, time_remaining - 1.0)))
				if ok_dig:
					_on_module_solved(t_name, "Not-Knopf bei Ziffer %s losgelassen!" % dig)
				else:
					_on_bomb_strike(t_name, "Falsche Sekunde beim Loslassen (Ziel: %s)!" % dig)
	elif m_idx == 2 and req_mod == "symbols":
		var sym_id: String = str(data.get("symbol_id", ""))
		var sol_order: Array = bomb["symbol_solution"]
		var prog: Array = st["symbol_progress"]
		var step: int = prog.size()
		if step < sol_order.size() and sym_id == str(sol_order[step]):
			prog.append(sym_id)
			AudioManager.play_sfx("button_press")
			if prog.size() >= sol_order.size():
				_on_module_solved(t_name, "Alle 4 Symbole in richtiger Reihenfolge!")
			else:
				_sync_canvas(t_name)
				_sync_team_phones(t_name)
		else:
			st["symbol_progress"] = []
			_on_bomb_strike(t_name, "Falsches Symbol! Reihenfolge zurückgesetzt.")
	elif m_idx == 3 and req_mod == "switches":
		var raw_bits = data.get("bits", [])
		if not (raw_bits is Array) or (raw_bits as Array).size() != 4:
			return
		var sol_bits: Array = bomb["switch_solution"]
		var all_match: bool = true
		for i in range(4):
			if int((raw_bits as Array)[i]) != int(sol_bits[i]):
				all_match = false
				break
		if all_match:
			_on_module_solved(t_name, "Schalter-Codewort %s bestätigt!" % str(bomb["codeword"]))
		else:
			_on_bomb_strike(t_name, "Falscher Schalter-Code!")

func _on_module_solved(t_name: String, msg: String):
	var st: Dictionary = team_states[t_name]
	var elapsed: float = MATCH_DURATION_SEC - time_remaining
	st["defused_count"] = int(st["defused_count"]) + 1
	st["current_module_idx"] = int(st["current_module_idx"]) + 1
	st["last_solve_elapsed"] = elapsed
	st["last_msg"] = msg

	if int(st["defused_count"]) >= TOTAL_MODULES:
		st["status"] = "defused"
		st["finish_elapsed"] = elapsed
		st["last_msg"] = "BOMBE ENTSCHÄRFT in %d s!" % int(round(elapsed))
		AudioManager.play_sfx("confetti_pop")
	else:
		AudioManager.play_sfx("healing")

	_sync_canvas(t_name)
	_update_scoreboard_ui()
	_sync_team_phones(t_name)
	_check_all_bombs_finished()

func _on_bomb_strike(t_name: String, msg: String):
	var st: Dictionary = team_states[t_name]
	st["strikes"] = int(st["strikes"]) + 1
	st["last_msg"] = msg

	if team_canvases.has(t_name):
		team_canvases[t_name].trigger_strike_flash()

	if int(st["strikes"]) >= MAX_STRIKES:
		st["status"] = "exploded"
		st["last_msg"] = "BOOM! 3 Fehler erreicht!"
		AudioManager.play_sfx("asteroid_explosion")
	else:
		AudioManager.play_sfx("hit")

	_sync_canvas(t_name)
	_update_scoreboard_ui()
	_sync_team_phones(t_name)
	_check_all_bombs_finished()

func _sync_canvas(t_name: String):
	if not team_canvases.has(t_name):
		return
	var st: Dictionary = team_states[t_name]
	var cv: BombHousingCanvas = team_canvases[t_name]
	cv.status = str(st["status"])
	cv.defused_count = int(st["defused_count"])
	cv.current_module_idx = int(st["current_module_idx"])
	cv.strikes = int(st["strikes"])
	cv.last_msg = str(st["last_msg"])
	cv.queue_redraw()

func _check_all_bombs_finished():
	for t_name in team_order:
		if str(team_states[t_name]["status"]) == "active":
			return
	_finish_match()

func _on_pause_timer_pressed():
	if match_phase != MatchPhase.PLAYING:
		return
	timer_paused = not timer_paused
	btn_pause_timer.text = "Weiter" if timer_paused else "Pause"

func _finish_match():
	if match_phase == MatchPhase.VICTORY:
		return
	match_phase = MatchPhase.VICTORY
	AudioManager.play_sfx("confetti_pop")

	var ranked: Array[Dictionary] = []
	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		ranked.append({
			"name": t_name,
			"defused_count": int(st["defused_count"]),
			"exploded": (str(st["status"]) == "exploded"),
			"strikes": int(st["strikes"]),
			"finish_elapsed": float(st["finish_elapsed"]),
			"last_solve_elapsed": float(st["last_solve_elapsed"]),
			"tie_roll": randf()
		})

	# Tiebreaker: 1. Gelöste Module, 2. Nicht explodiert, 3. Weniger Fehler, 4. Schnellere Zeit
	ranked.sort_custom(func(a, b):
		if int(a["defused_count"]) != int(b["defused_count"]):
			return int(a["defused_count"]) > int(b["defused_count"])
		if bool(a["exploded"]) != bool(b["exploded"]):
			return not bool(a["exploded"])
		if int(a["strikes"]) != int(b["strikes"]):
			return int(a["strikes"]) < int(b["strikes"])
		if not is_equal_approx(float(a["finish_elapsed"]), float(b["finish_elapsed"])):
			return float(a["finish_elapsed"]) < float(b["finish_elapsed"])
		if not is_equal_approx(float(a["last_solve_elapsed"]), float(b["last_solve_elapsed"])):
			return float(a["last_solve_elapsed"]) < float(b["last_solve_elapsed"])
		return float(a["tie_roll"]) > float(b["tie_roll"])
	)

	var win_entry: Dictionary = ranked[0]
	var win_name: String = str(win_entry["name"])
	var winning_team: Dictionary = team_states[win_name]["team"]
	var reason_txt: String = "%s gewinnt mit %d / %d Modulen (%d Fehler)!" % [win_name, int(win_entry["defused_count"]), TOTAL_MODULES, int(win_entry["strikes"])]
	status_label.text = reason_txt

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
		"title": "Bombenentschärfung",
		"message": reason_txt
	})

	if winner_overlay:
		winner_overlay.visible = true
		winner_overlay.setup_winner(winning_team, board_points)

func _update_timer_ui():
	var sec_left: int = maxi(0, int(ceil(time_remaining)))
	if sec_left == _last_displayed_sec:
		return
	_last_displayed_sec = sec_left
	timer_label.text = _fmt_time(time_remaining)
	if sec_left <= 30 and sec_left > 0:
		timer_label.add_theme_color_override("font_color", Color(1.0, 0.34, 0.34))
		if sec_left <= 10:
			AudioManager.play_sfx("timer_tick")
	else:
		timer_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.3))

func _update_scoreboard_ui():
	for child in score_container.get_children():
		child.queue_free()

	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		var col: Color = st["team"].get("color", Color.WHITE)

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
		lbl_pts.text = "%d / %d (%dX)" % [int(st["defused_count"]), TOTAL_MODULES, int(st["strikes"])]
		lbl_pts.add_theme_color_override("font_color", Color(1.0, 0.38, 0.38) if str(st["status"]) == "exploded" else Color.WHITE)
		lbl_pts.add_theme_font_size_override("font_size", 19)
		hbox.add_child(lbl_pts)

		badge.add_child(hbox)
		score_container.add_child(badge)

func _on_client_connected(player_id: int, _player_name: String = ""):
	if match_phase == MatchPhase.INTRO or match_phase == MatchPhase.VICTORY:
		NetworkManager.send_to_player(player_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "Bombenentschärfung",
			"message": "Lest die Regeln! Gleich werden die Rollen verteilt."
		})
		return
	var t_name: String = _get_team_name_for_player(player_id)
	if not t_name.is_empty():
		_send_phone_state_for_player(player_id, t_name)

func _sync_team_phones(t_name: String, override_phase: String = ""):
	var st: Dictionary = team_states[t_name]
	var t_dict: Dictionary = st["team"]
	for p in t_dict.get("players", []):
		var pid: int = _get_player_id(p)
		if pid != -1:
			_send_phone_state_for_player(pid, t_name, override_phase)

func _send_phone_state_for_player(player_id: int, t_name: String, override_phase: String = ""):
	var st: Dictionary = team_states[t_name]
	var roles: Dictionary = st["roles"]
	var p_role: String = str(roles.get(player_id, "expert"))
	var bomb: Dictionary = st["bomb"]

	var ph: String = override_phase
	if ph.is_empty():
		ph = "play" if match_phase == MatchPhase.PLAYING else "countdown"

	var payload: Dictionary = {
		"type": "state_change",
		"state": "bomb_defusal",
		"phase": ph,
		"role": p_role,
		"team_name": t_name,
		"status": str(st["status"]),
		"current_module_idx": int(st["current_module_idx"]),
		"defused_count": int(st["defused_count"]),
		"total_modules": TOTAL_MODULES,
		"strikes": int(st["strikes"]),
		"max_strikes": MAX_STRIKES,
		"time_left_sec": int(ceil(time_remaining)),
		"last_msg": str(st["last_msg"])
	}

	if p_role == "defuser" or p_role == "solo":
		payload["bomb"] = {
			"serial": str(bomb["serial"]),
			"batteries": int(bomb["batteries"]),
			"led_label": str(bomb["led_label"]),
			"wires": bomb["wires"],
			"cut_wires": st["cut_wires"],
			"btn_color": str(bomb["btn_color"]),
			"btn_word": str(bomb["btn_word"]),
			"strip_color": str(bomb["strip_color"]),
			"symbol_grid": bomb["symbol_grid"],
			"symbol_progress": st["symbol_progress"],
			"codeword": str(bomb["codeword"])
		}

	NetworkManager.send_to_player(player_id, payload)

func _get_team_name_for_player(player_id: int) -> String:
	for t_name in team_order:
		var t_dict: Dictionary = team_states[t_name]["team"]
		for p in t_dict.get("players", []):
			if _get_player_id(p) == player_id:
				return t_name
	return ""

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
		if not node.pressed.is_connected(_on_any_button_sfx):
			node.pressed.connect(_on_any_button_sfx)
	for child in node.get_children():
		_connect_buttons_sfx(child)

func _on_any_button_sfx():
	AudioManager.play_sfx("button_press")
