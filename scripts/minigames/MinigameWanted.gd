extends Control

# ==============================================================================
# WANTED MINISPIEL (SUPER MARIO 64 DS PRINZIP MIT IDLE-CHARAKTEREN)
# ==============================================================================

const BG_PNG := "res://assets/minigames/wanted/wanted_bg.png"
const BG_JPG := "res://assets/minigames/wanted/wanted_bg.jpg"
const THUMBNAIL_PNG := "res://assets/minigames/wanted/wanted_thumbnail.png"
const THUMBNAIL_JPG := "res://assets/minigames/wanted/wanted_thumbnail.jpg"

const TARGET_SCORE: int = 3
const PENALTY_MS: int = 5000
const POSTER_DURATION: float = 1.8
const FOUND_DURATION: float = 2.8

const CHARACTER_POOL: Array[String] = [
	"Aaron", "Anna", "Cedric", "Fenna", "Finnja", "Halank", "Ida", "Jan", "Janek", "Joshua", "Leonie",
	"Lia", "Luca", "Marius", "Mikka", "Miles", "Paul", "Philippe", "Simon", "Timo", "Yannick"
]

# ==============================================================================
# DETERMINISTISCH SYNCHRONISIERTE ARENA (IDENTISCH AUF PC UND HANDYS)
# ==============================================================================

class WantedArenaCanvas extends Control:
	var entities: Array[Dictionary] = []
	var elapsed: float = 0.0
	var found_mode: bool = false
	var target_id: int = -1
	var found_color: Color = Color(1.0, 0.85, 0.3, 1.0)
	var char_textures: Dictionary = {}

	static func eval_bounce(p0: float, v: float, t: float, lo: float, hi: float) -> float:
		var span: float = hi - lo
		if span <= 0.0001:
			return lo
		var period: float = span * 2.0
		var m: float = fposmod((p0 - lo) + v * t, period)
		return lo + (m if m <= span else (period - m))

	func _ready():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw():
		var w: float = size.x
		var h: float = size.y
		if w <= 16.0 or h <= 16.0:
			return

		# Dunkler Gefaengnishof-Hintergrund mit sanft schwenkenden Suchscheinwerfern
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.05, 0.07, 0.12, 0.96), true)
		var spot_color: Color = Color(1.0, 0.84, 0.42, 0.11)
		var spot_radius: float = minf(w, h) * 0.25
		var s1_x: float = w * (0.32 + 0.18 * sin(elapsed * 0.7))
		var s1_y: float = h * (0.36 + 0.18 * cos(elapsed * 0.55))
		var s2_x: float = w * (0.68 - 0.18 * sin(elapsed * 0.62 + 1.2))
		var s2_y: float = h * (0.62 - 0.16 * cos(elapsed * 0.48 + 0.8))
		draw_circle(Vector2(s1_x, s1_y), spot_radius, spot_color)
		draw_circle(Vector2(s2_x, s2_y), spot_radius, spot_color)

		var min_dim: float = minf(w, h)
		var target_entity: Dictionary = {}

		for e in entities:
			var eid: int = int(e.get("id", -1))
			if found_mode and eid == target_id:
				target_entity = e
				continue
			var tint: Color = Color(1.0, 1.0, 1.0, 0.72) if found_mode else Color.WHITE
			_draw_entity(e, w, h, min_dim, false, tint)

		if found_mode and not target_entity.is_empty():
			_draw_entity(target_entity, w, h, min_dim, true, Color.WHITE)

	func _draw_entity(e: Dictionary, w: float, h: float, min_dim: float, highlight: bool, tint: Color):
		var sz: float = float(e.get("sz", 0.105))
		var margin: float = clampf(sz * 0.5, 0.02, 0.4)
		var cx: float = eval_bounce(float(e.get("x0", 0.5)), float(e.get("vx", 0.0)), elapsed, margin, 1.0 - margin) * w
		var cy: float = eval_bounce(float(e.get("y0", 0.5)), float(e.get("vy", 0.0)), elapsed, margin, 1.0 - margin) * h
		var px_sz: float = sz * min_dim

		if highlight:
			var ring_r: float = px_sz * 0.85
			draw_circle(Vector2(cx, cy), ring_r, Color(found_color.r, found_color.g, found_color.b, 0.24))
			draw_arc(Vector2(cx, cy), ring_r, 0.0, TAU, 48, Color(1.0, 0.88, 0.3, 0.98), 4.0)

		var cname: String = str(e.get("c", "Cedric"))
		var tex: Texture2D = char_textures.get(cname, null)
		var dst := Rect2(cx - px_sz * 0.5, cy - px_sz * 0.5, px_sz, px_sz)
		if tex != null:
			draw_texture_rect(tex, dst, false, tint)
		else:
			draw_rect(dst, Color(1.0, 0.85, 0.3, 0.85 * tint.a), true)

enum GamePhase {
	INTRO,
	WANTED_POSTER,
	COUNTDOWN,
	HUNTING,
	ROUND_FOUND,
	VICTORY
}

var current_phase: GamePhase = GamePhase.INTRO
var current_round_id: int = 0
var phase_timer: float = 0.0
var round_elapsed: float = 0.0
var countdown_timer: float = 3.0
var countdown_text: String = "3"
var _countdown_tween: Tween = null

var current_target_char: String = "Marius"
var last_target_char: String = ""
var target_entity_id: int = 0
var current_entities: Array[Dictionary] = []

var last_finder_name: String = ""
var last_finder_team: String = ""
var last_finder_color: Color = Color(1.0, 0.85, 0.3, 1.0)

var teams_cache: Array = []
var team_scores: Dictionary = {} # { team_name: int }
var player_lockout_until: Dictionary = {} # { player_id: int (msec) }
var _char_textures: Dictionary = {} # { char_name: Texture2D }

# UI Referenzen
@onready var pixel_back_btn = get_node_or_null("PixelBackButton")
@onready var bg_tilemap = get_node_or_null("BackgroundTileMap")
@onready var gameplay_bg = get_node_or_null("gameplay_bg")
@onready var gameplay_dim = get_node_or_null("gameplay_dim")

@onready var intro_container = $IntroContainer
@onready var start_game_button = $IntroContainer/VBox/StartGameButton

@onready var gameplay_container = $GameplayContainer
@onready var score_container = $GameplayContainer/GameMargin/MainVBox/ScoreContainer
@onready var target_mini_icon = get_node_or_null("GameplayContainer/GameMargin/MainVBox/TargetBanner/TargetMiniIcon")
@onready var status_label = $GameplayContainer/GameMargin/MainVBox/TargetBanner/StatusLabel
@onready var side_wanted_poster: PanelContainer = $GameplayContainer/GameMargin/MainVBox/StageRow/SideWantedPoster
@onready var side_poster_sprite: TextureRect = $GameplayContainer/GameMargin/MainVBox/StageRow/SideWantedPoster/PosterMargin/PosterVBox/PortraitFrame/SidePosterSprite
@onready var side_poster_name_label: Label = $GameplayContainer/GameMargin/MainVBox/StageRow/SideWantedPoster/PosterMargin/PosterVBox/SidePosterNameLabel
@onready var arena_holder = $GameplayContainer/GameMargin/MainVBox/StageRow/ArenaPanel/ArenaHolder
@onready var poster_overlay = $GameplayContainer/GameMargin/MainVBox/StageRow/ArenaPanel/PosterOverlay
@onready var poster_sprite = $GameplayContainer/GameMargin/MainVBox/StageRow/ArenaPanel/PosterOverlay/RevealPosterCard/PosterMargin/PosterVBox/PortraitFrame/PosterSprite
@onready var poster_name_label = $GameplayContainer/GameMargin/MainVBox/StageRow/ArenaPanel/PosterOverlay/RevealPosterCard/PosterMargin/PosterVBox/PosterNameLabel
@onready var countdown_label = $GameplayContainer/GameMargin/MainVBox/StageRow/ArenaPanel/CountdownLabel

@onready var winner_overlay = get_node_or_null("MinigameWinnerOverlay")

var arena_canvas: WantedArenaCanvas = null

func _ready():
	AudioManager.play_music("wanted")
	randomize()

	_preload_character_textures()
	_setup_gameplay_background()
	_init_teams_and_scores()

	if arena_holder:
		arena_canvas = WantedArenaCanvas.new()
		arena_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
		arena_canvas.char_textures = _char_textures
		arena_holder.add_child(arena_canvas)

	NetworkManager.message_received.connect(_on_network_message)
	NetworkManager.client_connected.connect(_on_client_connected)

	if start_game_button:
		start_game_button.pressed.connect(_on_start_game_pressed)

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
	if poster_overlay:
		poster_overlay.visible = false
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
		"title": "Wanted",
		"message": "Regeln werden erklärt. Gleich geht es los!"
	})

func _setup_intro_scroll():
	var scroll_area = get_node_or_null("IntroContainer/VBox/ScrollArea")
	var inst_lbl = get_node_or_null("IntroContainer/VBox/ScrollArea/InstructionContainer/Instruction")
	if scroll_area and inst_lbl:
		await get_tree().process_frame
		if is_instance_valid(inst_lbl) and is_instance_valid(scroll_area):
			var content_h = inst_lbl.get_minimum_size().y + 8.0
			scroll_area.custom_minimum_size.y = clampf(content_h, 80.0, 480.0)
			if content_h <= scroll_area.custom_minimum_size.y:
				scroll_area.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			else:
				scroll_area.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO

func _preload_character_textures():
	_char_textures.clear()
	for cname in CHARACTER_POOL:
		var tex: Texture2D = NetworkManager.character_textures.get(cname, null)
		if tex == null:
			var lower_name := cname.to_lower()
			var path := "res://assets/characters/sprites/spr_%s_idle_1.png" % lower_name
			tex = _load_texture_safe(path)
		if tex != null:
			_char_textures[cname] = tex

func _setup_gameplay_background():
	if gameplay_bg == null:
		return
	var tex = _load_texture_safe(BG_PNG)
	if tex == null:
		tex = _load_texture_safe(BG_JPG)
	if tex == null:
		tex = _load_texture_safe(THUMBNAIL_PNG)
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
# TEAMS & SCOREBOARD
# ==============================================================================

func _init_teams_and_scores():
	if NetworkManager.computed_teams.is_empty() and not NetworkManager.player_sessions.is_empty():
		NetworkManager.compute_teams()
	teams_cache = NetworkManager.computed_teams.duplicate(true)
	if teams_cache.is_empty():
		# Lokaler Editor-Fallback zum direkten Testen der Szene
		teams_cache = [
			{
				"name": "Team Rot",
				"color": Color(0.95, 0.35, 0.35, 1.0),
				"players": [
					{"name": "Spieler 1", "id": 1, "character": "Cedric"}
				]
			},
			{
				"name": "Team Blau",
				"color": Color(0.35, 0.65, 1.0, 1.0),
				"players": [
					{"name": "Spieler 2", "id": 2, "character": "Marius"}
				]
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

		var badge := PanelContainer.new()
		badge.custom_minimum_size = Vector2(0, 46)
		var badge_style := StyleBoxFlat.new()
		badge_style.bg_color = Color(0.08, 0.09, 0.14, 0.92)
		badge_style.set_border_width_all(2)
		badge_style.border_color = t_color
		badge_style.set_corner_radius_all(8)
		badge_style.content_margin_left = 12.0
		badge_style.content_margin_right = 12.0
		badge_style.content_margin_top = 6.0
		badge_style.content_margin_bottom = 6.0
		badge.add_theme_stylebox_override("panel", badge_style)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)

		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(14, 14)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = t_color
		hbox.add_child(dot)

		var lbl_name := Label.new()
		lbl_name.text = t_name
		lbl_name.add_theme_color_override("font_color", t_color)
		lbl_name.add_theme_font_size_override("font_size", 22)
		lbl_name.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.96))
		lbl_name.add_theme_constant_override("outline_size", 8)
		hbox.add_child(lbl_name)

		var sep := VSeparator.new()
		hbox.add_child(sep)

		var lbl_pts := Label.new()
		lbl_pts.text = "%d / %d Pkt" % [pts, TARGET_SCORE]
		lbl_pts.add_theme_color_override("font_color", Color.WHITE)
		lbl_pts.add_theme_font_size_override("font_size", 22)
		lbl_pts.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.96))
		lbl_pts.add_theme_constant_override("outline_size", 8)
		hbox.add_child(lbl_pts)

		badge.add_child(hbox)
		score_container.add_child(badge)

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

	_init_teams_and_scores()
	_update_scoreboard_ui()

	current_round_id = 0
	last_target_char = ""
	_start_next_round()

func _pick_target_character() -> String:
	var candidates: Array[String] = []
	for cname in CHARACTER_POOL:
		if cname != last_target_char:
			candidates.append(cname)
	if candidates.is_empty():
		candidates = CHARACTER_POOL.duplicate()
	var chosen: String = candidates[randi() % candidates.size()]
	last_target_char = chosen
	return chosen

func _build_round_entities(target_char: String, round_num: int):
	var count: int = clampi(95 + (round_num - 1) * 22, 95, 195)
	var sz: float = 0.092
	var margin: float = sz * 0.5
	var span_min: float = margin + 0.01
	var span_max: float = 1.0 - margin - 0.01
	var pattern: int = (round_num - 1) % 4

	var decoys: Array[String] = []
	for cname in CHARACTER_POOL:
		if cname != target_char:
			decoys.append(cname)

	var list: Array[Dictionary] = []
	target_entity_id = 0

	for i in range(count):
		var cname: String = target_char if i == 0 else decoys[randi() % decoys.size()]
		var x0: float = randf_range(span_min, span_max)
		var y0: float = randf_range(span_min, span_max)
		var vx: float = 0.0
		var vy: float = 0.0

		if pattern == 0:
			# Diagonales Mario 64 DS Abprallen
			var sx: float = 1.0 if randi() % 2 == 0 else -1.0
			var sy: float = 1.0 if randi() % 2 == 0 else -1.0
			vx = sx * randf_range(0.14, 0.26)
			vy = sy * randf_range(0.14, 0.26)
		elif pattern == 1:
			# Horizontale Gegenstroeme mit sanfter Hoehendrift
			var dir_x: float = 1.0 if (i % 2 == 0) else -1.0
			vx = dir_x * randf_range(0.18, 0.30)
			vy = (1.0 if randi() % 2 == 0 else -1.0) * randf_range(0.03, 0.08)
		elif pattern == 2:
			# Kreuzmuster (waagerecht und senkrecht gekreuzt)
			if i % 2 == 0:
				vx = (1.0 if randi() % 2 == 0 else -1.0) * randf_range(0.18, 0.28)
				vy = (1.0 if randi() % 2 == 0 else -1.0) * randf_range(0.02, 0.06)
			else:
				vx = (1.0 if randi() % 2 == 0 else -1.0) * randf_range(0.02, 0.06)
				vy = (1.0 if randi() % 2 == 0 else -1.0) * randf_range(0.18, 0.28)
		else:
			# Flotter chaotischer Mix
			vx = (1.0 if randi() % 2 == 0 else -1.0) * randf_range(0.20, 0.34)
			vy = (1.0 if randi() % 2 == 0 else -1.0) * randf_range(0.20, 0.34)

		list.append({
			"id": i,
			"c": cname,
			"x0": snappedf(x0, 0.0001),
			"y0": snappedf(y0, 0.0001),
			"vx": snappedf(vx, 0.0001),
			"vy": snappedf(vy, 0.0001),
			"sz": snappedf(sz, 0.0001)
		})

	list.shuffle()

	# Zielobjekt in den oberen 30% der Zeichenreihenfolge platzieren, damit es fair auffindbar bleibt
	var target_idx: int = -1
	for k in range(list.size()):
		if int(list[k].get("id", -1)) == target_entity_id:
			target_idx = k
			break
	if target_idx != -1:
		var upper_start: int = int(floor(float(list.size()) * 0.70))
		var desired_idx: int = randi_range(upper_start, list.size() - 1)
		if target_idx != desired_idx:
			var tmp: Dictionary = list[desired_idx]
			list[desired_idx] = list[target_idx]
			list[target_idx] = tmp

	current_entities = list

func _reset_countdown_label():
	if _countdown_tween != null and _countdown_tween.is_valid():
		_countdown_tween.kill()
		_countdown_tween = null
	if countdown_label:
		countdown_label.visible = false
		countdown_label.modulate = Color(1.0, 1.0, 1.0, 1.0)

func _start_next_round():
	current_round_id += 1
	current_target_char = _pick_target_character()
	_build_round_entities(current_target_char, current_round_id)

	_reset_countdown_label()
	player_lockout_until.clear()
	round_elapsed = 0.0
	last_finder_name = ""
	last_finder_team = ""

	var target_tex: Texture2D = _char_textures.get(current_target_char, null)
	if target_mini_icon:
		target_mini_icon.texture = target_tex
	if side_poster_sprite:
		side_poster_sprite.texture = target_tex
	if side_poster_name_label:
		side_poster_name_label.text = current_target_char
	if side_wanted_poster:
		side_wanted_poster.modulate.a = 0.0
	if poster_sprite:
		poster_sprite.texture = target_tex
	if poster_name_label:
		poster_name_label.text = current_target_char
	if status_label:
		status_label.text = "GESUCHT: %s" % current_target_char
		status_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3, 1.0))

	if arena_canvas:
		arena_canvas.entities = []
		arena_canvas.elapsed = 0.0
		arena_canvas.found_mode = false
		arena_canvas.target_id = target_entity_id
		arena_canvas.queue_redraw()

	if poster_overlay:
		poster_overlay.visible = true

	current_phase = GamePhase.WANTED_POSTER
	phase_timer = POSTER_DURATION
	AudioManager.play_sfx("settings_open")
	_broadcast_state_to_phones()

func _begin_countdown():
	if poster_overlay:
		poster_overlay.visible = false
	if side_wanted_poster:
		side_wanted_poster.modulate.a = 1.0
	_reset_countdown_label()

	current_phase = GamePhase.COUNTDOWN
	countdown_timer = 3.0
	countdown_text = "3"
	if countdown_label:
		countdown_label.visible = true
		countdown_label.text = "3"
		countdown_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if status_label:
		status_label.text = "GESUCHT: %s" % current_target_char
		status_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3, 1.0))

	AudioManager.play_sfx("countdown_321go")
	_broadcast_state_to_phones()

func _begin_hunting():
	if poster_overlay:
		poster_overlay.visible = false
	if side_wanted_poster:
		side_wanted_poster.modulate.a = 1.0

	round_elapsed = 0.0
	player_lockout_until.clear()

	if arena_canvas:
		arena_canvas.entities = current_entities
		arena_canvas.elapsed = 0.0
		arena_canvas.found_mode = false
		arena_canvas.target_id = target_entity_id
		arena_canvas.queue_redraw()

	if status_label:
		status_label.text = "FINDE %s!" % current_target_char
		status_label.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0, 1.0))

	current_phase = GamePhase.HUNTING
	AudioManager.play_sfx("jump")
	_broadcast_state_to_phones()

func _process(delta: float):
	if current_phase == GamePhase.WANTED_POSTER:
		phase_timer -= delta
		if phase_timer <= 0.0:
			_begin_countdown()
	elif current_phase == GamePhase.COUNTDOWN:
		_process_countdown(delta)
	elif current_phase == GamePhase.HUNTING:
		round_elapsed += delta
		if arena_canvas:
			arena_canvas.elapsed = round_elapsed
			arena_canvas.queue_redraw()
	elif current_phase == GamePhase.ROUND_FOUND:
		phase_timer -= delta
		if phase_timer <= 0.0:
			var winner := _check_target_score_winner()
			if not winner.is_empty():
				_trigger_victory(winner)
			else:
				_start_next_round()

func _process_countdown(delta: float):
	countdown_timer -= delta
	var new_text := ""
	if countdown_timer > 2.0:
		new_text = "3"
	elif countdown_timer > 1.0:
		new_text = "2"
	elif countdown_timer > 0.0:
		new_text = "1"
	else:
		new_text = "GO!"

	if new_text != "GO!" and new_text != countdown_text:
		countdown_text = new_text
		if countdown_label:
			countdown_label.text = new_text
		NetworkManager.broadcast({
			"type": "wanted_countdown",
			"round_id": current_round_id,
			"text": new_text
		})
	elif new_text == "GO!" and current_phase == GamePhase.COUNTDOWN:
		countdown_text = "GO!"
		_begin_hunting()
		if countdown_label:
			countdown_label.text = "GO!"
			countdown_label.modulate = Color(1.0, 0.9, 0.2, 1.0)
			countdown_label.visible = true
			if _countdown_tween != null and _countdown_tween.is_valid():
				_countdown_tween.kill()
			_countdown_tween = create_tween()
			_countdown_tween.tween_property(countdown_label, "modulate:a", 0.0, 0.5)
			_countdown_tween.tween_callback(func():
				if is_instance_valid(countdown_label):
					countdown_label.visible = false
			)

func _check_target_score_winner() -> Dictionary:
	for team in teams_cache:
		var t_name: String = team.get("name", "")
		if int(team_scores.get(t_name, 0)) >= TARGET_SCORE:
			return team
	return {}

# ==============================================================================
# NETZWERK SYNCHRONISATION & TREFFER-LOGIK
# ==============================================================================

func _broadcast_state_to_phones():
	for p_id in NetworkManager.player_sessions.keys():
		_send_current_state_to_player(p_id)

func _send_current_state_to_player(p_id: int):
	var team = _get_team_for_player(p_id)
	var t_name: String = team.get("name", "") if team != null else ""
	var team_score: int = int(team_scores.get(t_name, 0))

	NetworkManager.send_to_player(p_id, {
		"type": "score_update",
		"score": team_score
	})

	if current_phase == GamePhase.INTRO or current_phase == GamePhase.VICTORY:
		NetworkManager.send_to_player(p_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "Wanted",
			"message": "Regeln werden erklärt. Gleich geht es los!" if current_phase == GamePhase.INTRO else "Spiel beendet. Schau auf den Hauptbildschirm!"
		})
	elif current_phase == GamePhase.WANTED_POSTER:
		NetworkManager.send_to_player(p_id, {
			"type": "state_change",
			"state": "wanted",
			"subphase": "poster",
			"round_id": current_round_id,
			"target_char": current_target_char
		})
	elif current_phase == GamePhase.COUNTDOWN:
		NetworkManager.send_to_player(p_id, {
			"type": "state_change",
			"state": "wanted",
			"subphase": "countdown",
			"round_id": current_round_id,
			"target_char": current_target_char,
			"countdown_text": countdown_text
		})
	elif current_phase == GamePhase.HUNTING:
		var now_ms: int = Time.get_ticks_msec()
		var until_ms: int = int(player_lockout_until.get(p_id, 0))
		var rem_ms: int = maxi(0, until_ms - now_ms)
		NetworkManager.send_to_player(p_id, {
			"type": "state_change",
			"state": "wanted",
			"subphase": "hunting",
			"round_id": current_round_id,
			"target_char": current_target_char,
			"entities": current_entities,
			"elapsed": round_elapsed,
			"penalty_remaining_ms": rem_ms
		})
	elif current_phase == GamePhase.ROUND_FOUND:
		NetworkManager.send_to_player(p_id, {
			"type": "state_change",
			"state": "wanted",
			"subphase": "found",
			"round_id": current_round_id,
			"target_char": current_target_char,
			"target_id": target_entity_id,
			"entities": current_entities,
			"elapsed": round_elapsed,
			"finder_name": last_finder_name,
			"team_name": last_finder_team,
			"team_color": "#" + last_finder_color.to_html(false)
		})

func _on_client_connected(player_id: int, _player_name: String = ""):
	_send_current_state_to_player(player_id)

func _on_network_message(player_id: int, data: Dictionary):
	if str(data.get("type", "")) != "wanted_tap":
		return
	if current_phase != GamePhase.HUNTING:
		return
	if int(data.get("round_id", -1)) != current_round_id:
		return

	var team = _get_team_for_player(player_id)
	if team == null:
		return

	var now_ms: int = Time.get_ticks_msec()
	if now_ms < int(player_lockout_until.get(player_id, 0)):
		return

	var tapped_id: int = int(data.get("entity_id", -1))
	if tapped_id == target_entity_id:
		var t_name: String = team.get("name", "Team")
		var t_color: Color = team.get("color", Color(1.0, 0.85, 0.3, 1.0))
		var sender_name: String = str(NetworkManager.player_sessions.get(player_id, {}).get("name", "Spieler"))

		team_scores[t_name] = int(team_scores.get(t_name, 0)) + 1
		_update_scoreboard_ui()

		last_finder_name = sender_name
		last_finder_team = t_name
		last_finder_color = t_color

		current_phase = GamePhase.ROUND_FOUND
		phase_timer = FOUND_DURATION
		AudioManager.play_sfx("confetti_pop")

		if status_label:
			status_label.text = "%s (%s) hat %s gefunden!" % [sender_name, t_name, current_target_char]
			status_label.add_theme_color_override("font_color", t_color)

		if arena_canvas:
			arena_canvas.elapsed = round_elapsed
			arena_canvas.found_mode = true
			arena_canvas.found_color = t_color
			arena_canvas.queue_redraw()

		for p in team.get("players", []):
			var pid: int = _get_player_id(p)
			if pid != -1 and NetworkManager.player_sessions.has(pid):
				NetworkManager.send_to_player(pid, {
					"type": "score_update",
					"score": int(team_scores[t_name])
				})

		NetworkManager.broadcast({
			"type": "wanted_round_found",
			"round_id": current_round_id,
			"finder_name": sender_name,
			"team_name": t_name,
			"team_color": "#" + t_color.to_html(false),
			"target_char": current_target_char,
			"target_id": target_entity_id,
			"elapsed": round_elapsed
		})
	else:
		player_lockout_until[player_id] = now_ms + PENALTY_MS
		AudioManager.play_sfx("missed_punch")
		NetworkManager.send_to_player(player_id, {
			"type": "wanted_penalty",
			"duration_ms": PENALTY_MS
		})

# ==============================================================================
# GEWINNEROVERLAY & HILFSFUNKTIONEN
# ==============================================================================

func _trigger_victory(winning_team: Dictionary):
	current_phase = GamePhase.VICTORY
	_reset_countdown_label()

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
			var pid := _get_player_id(p)
			if pid != -1 and NetworkManager.player_sessions.has(pid):
				NetworkManager.player_sessions[pid]["score"] += points

	if winner_overlay:
		winner_overlay.visible = true
		winner_overlay.setup_winner(winning_team, points)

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
