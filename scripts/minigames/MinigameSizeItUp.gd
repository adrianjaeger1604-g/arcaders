extends Control

const ParticipantCardScene = preload("res://scenes/minigames/QuizParticipantCard.tscn")
const PanelSideStyle = preload("res://resources/panel_side_style.tres")

const REGULAR_ROUNDS: int = 5
const OBJECTS_DIR: String = "res://assets/minigames/size_it_up/objects/"
const THUMBNAIL_PNG: String = "res://assets/minigames/size_it_up/size_it_up_thumbnail.png"
const THUMBNAIL_JPG: String = "res://assets/minigames/size_it_up/size_it_up_thumbnail.jpg"
const BG_PNG: String = "res://assets/minigames/size_it_up/size_it_up_bg.png"
const BG_JPG: String = "res://assets/minigames/size_it_up/size_it_up_bg.jpg"

const MIN_RATIO: float = 0.125
const MAX_RATIO: float = 8.0

const COMPARISON_PAIRS: Array[Dictionary] = [
	{
		"a_id": "giraffe", "a_name": "Giraffe", "a_size_label": "5,5 m", "a_val": 5.5,
		"b_id": "elefant", "b_name": "Afrikanischer Elefant", "b_size_label": "3,3 m", "b_val": 3.3,
		"metric": "Höhe"
	},
	{
		"a_id": "freiheitsstatue", "a_name": "Freiheitsstatue", "a_size_label": "93 m", "a_val": 93.0,
		"b_id": "eiffelturm", "b_name": "Eiffelturm", "b_size_label": "330 m", "b_val": 330.0,
		"metric": "Höhe"
	},
	{
		"a_id": "mensch", "a_name": "Mensch", "a_size_label": "1,75 m", "a_val": 1.75,
		"b_id": "doppeldeckerbus", "b_name": "Doppeldeckerbus", "b_size_label": "4,4 m", "b_val": 4.4,
		"metric": "Höhe"
	},
	{
		"a_id": "traktor", "a_name": "Traktor", "a_size_label": "3,0 m", "a_val": 3.0,
		"b_id": "trex", "b_name": "Tyrannosaurus Rex", "b_size_label": "4,0 m", "b_val": 4.0,
		"metric": "Höhe"
	},
	{
		"a_id": "katze", "a_name": "Hauskatze", "a_size_label": "30 cm", "a_val": 30.0,
		"b_id": "pinguin", "b_name": "Kaiserpinguin", "b_size_label": "115 cm", "b_val": 115.0,
		"metric": "Höhe"
	},
	{
		"a_id": "fussball", "a_name": "Fußball", "a_size_label": "22 cm", "a_val": 22.0,
		"b_id": "bowlingpin", "b_name": "Bowlingpin", "b_size_label": "38 cm", "b_val": 38.0,
		"metric": "Höhe"
	},
	{
		"a_id": "coladose", "a_name": "Coladose", "a_size_label": "11,5 cm", "a_val": 11.5,
		"b_id": "weinflasche", "b_name": "Weinflasche", "b_size_label": "30 cm", "b_val": 30.0,
		"metric": "Höhe"
	},
	{
		"a_id": "koelner_dom", "a_name": "Kölner Dom", "a_size_label": "157 m", "a_val": 157.0,
		"b_id": "pyramide", "b_name": "Cheops Pyramide", "b_size_label": "139 m", "b_val": 139.0,
		"metric": "Höhe"
	},
	{
		"a_id": "fernsehturm", "a_name": "Berliner Fernsehturm", "a_size_label": "368 m", "a_val": 368.0,
		"b_id": "burj_khalifa", "b_name": "Burj Khalifa", "b_size_label": "828 m", "b_val": 828.0,
		"metric": "Höhe"
	},
	{
		"a_id": "kaffeetasse", "a_name": "Kaffeetasse", "a_size_label": "9,5 cm", "a_val": 9.5,
		"b_id": "mikrowelle", "b_name": "Mikrowelle", "b_size_label": "28 cm", "b_val": 28.0,
		"metric": "Höhe"
	},
	{
		"a_id": "ampel", "a_name": "Verkehrsampel", "a_size_label": "95 cm", "a_val": 95.0,
		"b_id": "kuehlschrank", "b_name": "Kühlschrank", "b_size_label": "185 cm", "b_val": 185.0,
		"metric": "Höhe"
	},
	{
		"a_id": "mond", "a_name": "Mond", "a_size_label": "3.474 km", "a_val": 3474.0,
		"b_id": "erde", "b_name": "Erde", "b_size_label": "12.742 km", "b_val": 12742.0,
		"metric": "Durchmesser"
	},
	{
		"a_id": "feuerloescher", "a_name": "Feuerlöscher", "a_size_label": "55 cm", "a_val": 55.0,
		"b_id": "gitarre", "b_name": "Akustikgitarre", "b_size_label": "100 cm", "b_val": 100.0,
		"metric": "Höhe"
	},
	{
		"a_id": "pkw", "a_name": "Kleinwagen", "a_size_label": "1,45 m", "a_val": 1.45,
		"b_id": "strauss", "b_name": "Afrikanischer Strauß", "b_size_label": "2,5 m", "b_val": 2.5,
		"metric": "Höhe"
	},
	{
		"a_id": "tennisball", "a_name": "Tennisball", "a_size_label": "6,7 cm", "a_val": 6.7,
		"b_id": "basketball", "b_name": "Basketball", "b_size_label": "24,2 cm", "b_val": 24.2,
		"metric": "Durchmesser"
	},
	{
		"a_id": "flamingo", "a_name": "Flamingo", "a_size_label": "1,4 m", "a_val": 1.4,
		"b_id": "kamel", "b_name": "Kamel", "b_size_label": "2,15 m", "b_val": 2.15,
		"metric": "Höhe"
	},
	{
		"a_id": "hund", "a_name": "Schäferhund", "a_size_label": "70 cm", "a_val": 70.0,
		"b_id": "kaenguru", "b_name": "Känguru", "b_size_label": "180 cm", "b_val": 180.0,
		"metric": "Höhe"
	},
	{
		"a_id": "igel", "a_name": "Igel", "a_size_label": "15 cm", "a_val": 15.0,
		"b_id": "erdmaennchen", "b_name": "Erdmännchen", "b_size_label": "30 cm", "b_val": 30.0,
		"metric": "Höhe"
	},
	{
		"a_id": "waschmaschine", "a_name": "Waschmaschine", "a_size_label": "85 cm", "a_val": 85.0,
		"b_id": "nashorn", "b_name": "Nashorn", "b_size_label": "185 cm", "b_val": 185.0,
		"metric": "Höhe"
	},
	{
		"a_id": "schiefer_turm", "a_name": "Schiefer Turm von Pisa", "a_size_label": "56 m", "a_val": 56.0,
		"b_id": "rakete", "b_name": "Saturn V Rakete", "b_size_label": "111 m", "b_val": 111.0,
		"metric": "Höhe"
	},
	{
		"a_id": "brandenburger_tor", "a_name": "Brandenburger Tor", "a_size_label": "26 m", "a_val": 26.0,
		"b_id": "big_ben", "b_name": "Big Ben", "b_size_label": "96 m", "b_val": 96.0,
		"metric": "Höhe"
	},
	{
		"a_id": "hydrant", "a_name": "Hydrant", "a_size_label": "85 cm", "a_val": 85.0,
		"b_id": "gorilla", "b_name": "Gorilla", "b_size_label": "170 cm", "b_val": 170.0,
		"metric": "Höhe"
	},
	{
		"a_id": "tischtennisball", "a_name": "Tischtennisball", "a_size_label": "4,0 cm", "a_val": 4.0,
		"b_id": "bowlingkugel", "b_name": "Bowlingkugel", "b_size_label": "21,6 cm", "b_val": 21.6,
		"metric": "Durchmesser"
	},
	{
		"a_id": "toaster", "a_name": "Toaster", "a_size_label": "20 cm", "a_val": 20.0,
		"b_id": "einkaufswagen", "b_name": "Einkaufswagen", "b_size_label": "100 cm", "b_val": 100.0,
		"metric": "Höhe"
	}
]

# ==============================================================================
# MAßSTABSGETREUE ZEICHENFLÄCHE MIT AUTO-FRAMING
# ==============================================================================

class SizeComparisonCanvas extends Control:
	const TEAM_TINT_SHADER_CODE: String = """shader_type canvas_item;
uniform vec4 team_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 dark_outline = team_color.rgb * 0.22;
	vec3 tinted_fill = clamp(team_color.rgb * (0.62 + lum * 0.55), vec3(0.0), vec3(1.0));
	vec3 out_rgb = mix(dark_outline, tinted_fill, step(0.11, lum));
	COLOR = vec4(out_rgb, tex.a * team_color.a);
}"""

	var tex_a: Texture2D = null
	var tex_b: Texture2D = null
	var ratio: float = 1.0
	var true_ratio: float = -1.0
	var accent_color: Color = Color(1.0, 0.85, 0.3, 1.0)
	var compare_mode: bool = false
	var show_labels: bool = false
	var label_a: String = ""
	var label_b: String = ""
	var unsubmitted: bool = false

	var _guess_rect: TextureRect = null
	var _guess_mat: ShaderMaterial = null

	func _ready():
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ensure_guess_overlay()
		_update_guess_overlay()

	func _notification(what: int):
		if what == NOTIFICATION_RESIZED:
			_update_guess_overlay()

	func _ensure_guess_overlay():
		if _guess_rect != null and is_instance_valid(_guess_rect):
			return
		var shader := Shader.new()
		shader.code = TEAM_TINT_SHADER_CODE
		_guess_mat = ShaderMaterial.new()
		_guess_mat.shader = shader
		_guess_mat.set_shader_parameter("team_color", accent_color)
		_guess_rect = TextureRect.new()
		_guess_rect.name = "TeamGuessOverlay"
		_guess_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_guess_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_guess_rect.stretch_mode = TextureRect.STRETCH_SCALE
		_guess_rect.material = _guess_mat
		_guess_rect.visible = false
		add_child(_guess_rect)

	func refresh():
		_ensure_guess_overlay()
		_update_guess_overlay()
		queue_redraw()

	func _update_guess_overlay():
		_ensure_guess_overlay()
		if _guess_rect == null:
			return
		var layout := _compute_layout()
		if layout.is_empty() or not compare_mode or unsubmitted or tex_b == null:
			_guess_rect.visible = false
			return
		if _guess_mat:
			_guess_mat.set_shader_parameter("team_color", accent_color)
		var r_guess: Rect2 = layout["rect_guess"]
		_guess_rect.texture = tex_b
		_guess_rect.position = r_guess.position
		_guess_rect.size = r_guess.size
		_guess_rect.visible = r_guess.size.x > 0.5 and r_guess.size.y > 0.5

	func _compute_layout() -> Dictionary:
		var w: float = size.x
		var h: float = size.y
		if w <= 8.0 or h <= 8.0:
			return {}

		var pad_x: float = clampf(w * 0.05, 12.0, 28.0)
		var pad_top: float = clampf(h * 0.08, 12.0, 24.0)
		var pad_bottom: float = 34.0 if show_labels else 14.0
		var floor_y: float = h - pad_bottom
		var avail_w: float = maxf(24.0, w - pad_x * 2.0)
		var avail_h: float = maxf(24.0, floor_y - pad_top)

		var ar_a: float = 1.0
		if tex_a != null and tex_a.get_size().y > 0.0:
			ar_a = tex_a.get_size().x / tex_a.get_size().y
		var ar_b: float = 1.0
		if tex_b != null and tex_b.get_size().y > 0.0:
			ar_b = tex_b.get_size().x / tex_b.get_size().y

		if compare_mode:
			var safe_true: float = clampf(true_ratio if true_ratio > 0.0 else ratio, 0.05, 20.0)
			var safe_guess: float = clampf(ratio, 0.05, 20.0)
			var gap_ab: float = clampf(w * 0.05, 8.0, 22.0)
			var gap_bg: float = clampf(w * 0.035, 6.0, 16.0)
			var max_h_factor: float = maxf(1.0, maxf(safe_true, safe_guess))
			var total_w_units: float = maxf(0.3, ar_a + (safe_true + safe_guess) * ar_b)
			var s_h: float = avail_h / max_h_factor
			var s_w: float = maxf(4.0, avail_w - gap_ab - gap_bg) / total_w_units
			var s: float = minf(s_h, s_w)

			var h_a: float = s
			var w_a: float = s * ar_a
			var h_t: float = s * safe_true
			var w_t: float = s * safe_true * ar_b
			var h_g: float = s * safe_guess
			var w_g: float = s * safe_guess * ar_b

			var total_w: float = w_a + gap_ab + w_t + gap_bg + w_g
			var start_x: float = (w - total_w) * 0.5
			var ax: float = start_x
			var tx: float = ax + w_a + gap_ab
			var gx: float = tx + w_t + gap_bg

			return {
				"w": w, "h": h, "pad_x": pad_x, "pad_top": pad_top, "floor_y": floor_y,
				"s": s,
				"rect_a": Rect2(ax, floor_y - h_a, w_a, h_a),
				"rect_b": Rect2(tx, floor_y - h_t, w_t, h_t),
				"rect_guess": Rect2(gx, floor_y - h_g, w_g, h_g)
			}

		var gap: float = clampf(w * 0.06, 10.0, 28.0)
		var safe_ratio: float = clampf(ratio, 0.05, 20.0)
		var s_h2: float = avail_h / maxf(1.0, safe_ratio)
		var s_w2: float = maxf(4.0, avail_w - gap) / maxf(0.2, ar_a + safe_ratio * ar_b)
		var s2: float = minf(s_h2, s_w2)

		var h_a2: float = s2
		var w_a2: float = s2 * ar_a
		var h_b2: float = s2 * safe_ratio
		var w_b2: float = s2 * safe_ratio * ar_b

		var total_w2: float = w_a2 + gap + w_b2
		var start_x2: float = (w - total_w2) * 0.5
		var ax2: float = start_x2
		var bx2: float = start_x2 + w_a2 + gap

		return {
			"w": w, "h": h, "pad_x": pad_x, "pad_top": pad_top, "floor_y": floor_y,
			"s": s2,
			"rect_a": Rect2(ax2, floor_y - h_a2, w_a2, h_a2),
			"rect_b": Rect2(bx2, floor_y - h_b2, w_b2, h_b2),
			"rect_guess": Rect2()
		}

	func _draw():
		var w: float = size.x
		var h: float = size.y
		if w <= 8.0 or h <= 8.0:
			return

		# Blueprint Hintergrund + feines Raster
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.05, 0.08, 0.14, 0.94), true)
		var grid_step: float = 24.0
		var grid_col := Color(0.24, 0.48, 0.78, 0.13)
		var gx: float = grid_step
		while gx < w:
			draw_line(Vector2(gx, 0.0), Vector2(gx, h), grid_col, 1.0)
			gx += grid_step
		var gy: float = grid_step
		while gy < h:
			draw_line(Vector2(0.0, gy), Vector2(w, gy), grid_col, 1.0)
			gy += grid_step

		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.25, 0.52, 0.82, 0.35), false, 2.0)

		var layout := _compute_layout()
		if layout.is_empty():
			return

		var pad_x: float = layout["pad_x"]
		var pad_top: float = layout["pad_top"]
		var floor_y: float = layout["floor_y"]

		# Bodenlinie direkt unterhalb der Objekte zeichnen (y = [floor_y, floor_y + 2])
		draw_line(Vector2(pad_x * 0.6, floor_y + 1.0), Vector2(w - pad_x * 0.6, floor_y + 1.0), Color(0.45, 0.78, 1.0, 0.85), 2.0)

		if unsubmitted:
			var font_u: Font = get_theme_default_font()
			if font_u == null:
				font_u = ThemeDB.fallback_font
			draw_string(font_u, Vector2(0.0, h * 0.5), "Nicht rechtzeitig eingeloggt", HORIZONTAL_ALIGNMENT_CENTER, w, 18, Color(0.65, 0.7, 0.8, 0.85))
			return

		var rect_a: Rect2 = layout["rect_a"]
		var rect_b: Rect2 = layout["rect_b"]
		var rect_guess: Rect2 = layout["rect_guess"]

		if tex_a != null:
			draw_texture_rect(tex_a, rect_a, false)
		else:
			draw_rect(rect_a, Color(0.45, 0.78, 1.0, 0.65), true)

		if tex_b != null:
			draw_texture_rect(tex_b, rect_b, false)
		else:
			draw_rect(rect_b, Color(1.0, 0.85, 0.3, 0.75) if compare_mode else accent_color, true)

		if compare_mode:
			if tex_b == null and rect_guess.size.x > 0.5 and rect_guess.size.y > 0.5:
				draw_rect(rect_guess, accent_color, true)

			# Dezente goldene Vergleichslinie von der wahren Höhe hinüber zur Team-Schätzung
			var lx1: float = maxf(pad_x * 0.4, rect_b.position.x - 4.0)
			var lx2: float = minf(w - pad_x * 0.4, rect_guess.position.x + rect_guess.size.x + 4.0)
			var truth_top_y: float = clampf(rect_b.position.y, pad_top, floor_y - 2.0)
			draw_dashed_line(Vector2(lx1, truth_top_y), Vector2(lx2, truth_top_y), Color(1.0, 0.85, 0.25, 0.72), 2.0, 6.0)

			if show_labels:
				var font_c: Font = get_theme_default_font()
				if font_c == null:
					font_c = ThemeDB.fallback_font
				var lbl_yc: float = floor_y + 21.0
				_draw_centered_caption(font_c, rect_a, w, lbl_yc, "Ref.", 14, Color(0.85, 0.92, 1.0, 0.95))
				_draw_centered_caption(font_c, rect_b, w, lbl_yc, "Echt", 14, Color(1.0, 0.88, 0.3, 0.98))
				_draw_centered_caption(font_c, rect_guess, w, lbl_yc, "Tipp", 14, accent_color)
			return

		# Standard-Ansicht: Falls true_ratio gesetzt ist, gestrichelte goldene Referenzlinie für B zeichnen
		if true_ratio > 0.0:
			var s: float = layout["s"]
			var target_y: float = floor_y - s * true_ratio
			var clipped_above: bool = target_y < pad_top
			var line_y: float = clampf(target_y, pad_top, floor_y - 2.0)
			var lx1_s: float = maxf(pad_x * 0.5, rect_b.position.x - 10.0)
			var lx2_s: float = minf(w - pad_x * 0.5, rect_b.position.x + rect_b.size.x + 10.0)
			var gold := Color(1.0, 0.85, 0.25, 0.96)
			draw_dashed_line(Vector2(lx1_s, line_y), Vector2(lx2_s, line_y), gold, 2.5, 6.0)
			if clipped_above:
				var cx: float = (lx1_s + lx2_s) * 0.5
				var tri := PackedVector2Array([
					Vector2(cx, line_y - 7.0),
					Vector2(cx - 5.0, line_y),
					Vector2(cx + 5.0, line_y)
				])
				draw_colored_polygon(tri, gold)

		if show_labels:
			var font: Font = get_theme_default_font()
			if font == null:
				font = ThemeDB.fallback_font
			var lbl_y: float = floor_y + 21.0
			_draw_centered_caption(font, rect_a, w, lbl_y, label_a, 15, Color(0.85, 0.92, 1.0, 0.95), 90.0)
			_draw_centered_caption(font, rect_b, w, lbl_y, label_b, 15, Color(1.0, 0.9, 0.45, 0.98), 90.0)

	func _draw_centered_caption(font: Font, target_rect: Rect2, canvas_w: float, baseline_y: float, text: String, font_size: int, col: Color, min_w: float = 48.0):
		if text.is_empty():
			return
		var box_w: float = maxf(target_rect.size.x + 10.0, min_w)
		var box_x: float = clampf(target_rect.position.x + target_rect.size.x * 0.5 - box_w * 0.5, 4.0, canvas_w - box_w - 4.0)
		draw_string(font, Vector2(box_x, baseline_y), text, HORIZONTAL_ALIGNMENT_CENTER, box_w, font_size, col)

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

# Paar-Pool für das laufende Match
var available_pairs: Array[Dictionary] = []
var used_object_ids: Dictionary = {} # Verhindert doppelte Objekte/Tiere innerhalb eines Spiels
var current_pair: Dictionary = {}
var last_pair_key: String = ""

# SVG Textur-Cache { obj_id: Texture2D }
var _svg_cache: Dictionary = {}

# Teams & Punkte
var teams_cache: Array = []
var team_scores: Dictionary = {} # { team_name: int }
var team_last_round_points: Dictionary = {} # { team_name: int }

# Runden-Status pro Team
var team_live_ratios: Dictionary = {} # { team_name: float }
var team_touched: Dictionary = {} # { team_name: bool }
var team_submitted_ratios: Dictionary = {} # { team_name: float }
var participant_cards: Dictionary = {} # { team_name: QuizParticipantCard }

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

@onready var guessing_stage = $GameplayContainer/GameMargin/MainVBox/GuessingStage
@onready var image_a_rect = $GameplayContainer/GameMargin/MainVBox/GuessingStage/PreviewRow/CardA/VBox/ImagePanel/ImageA
@onready var name_a_label = $GameplayContainer/GameMargin/MainVBox/GuessingStage/PreviewRow/CardA/VBox/NameA
@onready var metric_label = $GameplayContainer/GameMargin/MainVBox/GuessingStage/PreviewRow/CenterVsBox/MetricBadge/MetricLabel
@onready var image_b_rect = $GameplayContainer/GameMargin/MainVBox/GuessingStage/PreviewRow/CardB/VBox/ImagePanel/ImageB
@onready var name_b_label = $GameplayContainer/GameMargin/MainVBox/GuessingStage/PreviewRow/CardB/VBox/NameB
@onready var status_label = $GameplayContainer/GameMargin/MainVBox/GuessingStage/StatusLabel
@onready var participants_scroll = $GameplayContainer/GameMargin/MainVBox/GuessingStage/ParticipantsScroll
@onready var answers_list = $GameplayContainer/GameMargin/MainVBox/GuessingStage/ParticipantsScroll/CenterBox/AnswersList

@onready var reveal_stage = $GameplayContainer/GameMargin/MainVBox/RevealStage
@onready var truth_canvas_holder = $GameplayContainer/GameMargin/MainVBox/RevealStage/TruthPanel/TruthVBox/TruthCanvasHolder
@onready var truth_facts_label = $GameplayContainer/GameMargin/MainVBox/RevealStage/TruthPanel/TruthVBox/TruthFactsLabel
@onready var team_answers_scroll = $GameplayContainer/GameMargin/MainVBox/RevealStage/TeamAnswersScroll
@onready var team_answers_grid = $GameplayContainer/GameMargin/MainVBox/RevealStage/TeamAnswersScroll/TeamAnswersMargin/TeamAnswersGrid

@onready var close_round_btn = $GameplayContainer/GameMargin/MainVBox/ActionBox/CloseRoundButton
@onready var next_round_btn = $GameplayContainer/GameMargin/MainVBox/ActionBox/NextRoundButton

# Winner Overlay
@onready var winner_overlay = get_node_or_null("MinigameWinnerOverlay")

var truth_canvas: SizeComparisonCanvas = null

func _ready():
	AudioManager.play_random_quiz_music()
	randomize()
	
	_setup_gameplay_background()
	_preload_svg_pool()
	_init_teams_and_scores()
	
	if truth_canvas_holder:
		truth_canvas = SizeComparisonCanvas.new()
		truth_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
		truth_canvas.show_labels = true
		truth_canvas_holder.add_child(truth_canvas)
		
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
		"title": "Size It Up",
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
# TIGHT-CROPPED SVG LADEN & POOL-VERWALTUNG
# ==============================================================================

func _preload_svg_pool():
	for pair in COMPARISON_PAIRS:
		_load_svg_texture(pair.get("a_id", ""))
		_load_svg_texture(pair.get("b_id", ""))

func _load_svg_texture(obj_id: String) -> Texture2D:
	if obj_id.is_empty():
		return null
	if _svg_cache.has(obj_id):
		return _svg_cache[obj_id]
		
	var res_path := OBJECTS_DIR + obj_id + ".svg"
	var bytes := PackedByteArray()
	if FileAccess.file_exists(res_path):
		bytes = FileAccess.get_file_as_bytes(res_path)
	else:
		var global_p := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(global_p):
			bytes = FileAccess.get_file_as_bytes(global_p)
			
	if not bytes.is_empty():
		var img := Image.new()
		var err := img.load_svg_from_buffer(bytes, 4.0)
		if err == OK and not img.is_empty():
			var used: Rect2i = img.get_used_rect()
			if used.size.x > 0 and used.size.y > 0 and used != Rect2i(Vector2i.ZERO, img.get_size()):
				img = img.get_region(used)
			var tex := ImageTexture.create_from_image(img)
			_svg_cache[obj_id] = tex
			return tex
			
	if ResourceLoader.exists(res_path):
		var fallback = load(res_path)
		if fallback is Texture2D:
			_svg_cache[obj_id] = fallback
			return fallback
	return null

func _pick_next_pair() -> Dictionary:
	if available_pairs.is_empty():
		available_pairs = COMPARISON_PAIRS.duplicate(true)
		available_pairs.shuffle()
		used_object_ids.clear()
		if available_pairs.size() > 1:
			var first_key := _get_pair_key(available_pairs[0])
			if first_key == last_pair_key:
				var moved: Dictionary = available_pairs.pop_front()
				available_pairs.push_back(moved)
				
	var chosen_idx: int = -1
	for i in range(available_pairs.size()):
		var candidate: Dictionary = available_pairs[i]
		var a_id: String = candidate.get("a_id", "")
		var b_id: String = candidate.get("b_id", "")
		if not used_object_ids.has(a_id) and not used_object_ids.has(b_id):
			chosen_idx = i
			break
			
	if chosen_idx == -1:
		used_object_ids.clear()
		available_pairs = COMPARISON_PAIRS.duplicate(true)
		available_pairs.shuffle()
		if available_pairs.size() > 1 and _get_pair_key(available_pairs[0]) == last_pair_key:
			var moved2: Dictionary = available_pairs.pop_front()
			available_pairs.push_back(moved2)
		chosen_idx = 0
		
	var chosen: Dictionary = available_pairs[chosen_idx]
	available_pairs.remove_at(chosen_idx)
	used_object_ids[chosen.get("a_id", "")] = true
	used_object_ids[chosen.get("b_id", "")] = true
	last_pair_key = _get_pair_key(chosen)
	return chosen

func _get_pair_key(pair: Dictionary) -> String:
	return "%s_%s" % [pair.get("a_id", ""), pair.get("b_id", "")]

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
				"players": [
					{"name": "Spieler 1", "id": 1, "character": "Cedric"},
					{"name": "Spieler 2", "id": 2, "character": "Anna"}
				]
			},
			{
				"name": "Team Blau",
				"color": Color(0.35, 0.65, 1.0, 1.0),
				"players": [
					{"name": "Spieler 3", "id": 3, "character": "Finnja"},
					{"name": "Spieler 4", "id": 4, "character": "Luca"}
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
		
		# Kompakter Badge Container exakt nach Schmierig-Standard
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
		lbl_pts.text = "%d Pkt" % pts
		lbl_pts.add_theme_color_override("font_color", Color.WHITE)
		lbl_pts.add_theme_font_size_override("font_size", 22)
		lbl_pts.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.96))
		lbl_pts.add_theme_constant_override("outline_size", 8)
		hbox.add_child(lbl_pts)
		
		badge.add_child(hbox)
		
		if sudden_death and not _is_team_in_deathmatch(t_name):
			badge.modulate = Color(0.4, 0.4, 0.4, 0.45)
		else:
			badge.modulate = Color(1.0, 1.0, 1.0, 1.0)
			
		score_container.add_child(badge)

func _is_team_in_deathmatch(team_name: String) -> bool:
	if not sudden_death:
		return true
	return team_name in deathmatch_team_names

func _get_active_teams_count() -> int:
	var c: int = 0
	for team in teams_cache:
		if _is_team_in_deathmatch(team.get("name", "")):
			c += 1
	return c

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
	
	available_pairs = COMPARISON_PAIRS.duplicate(true)
	available_pairs.shuffle()
	used_object_ids.clear()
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
	team_live_ratios.clear()
	team_touched.clear()
	team_submitted_ratios.clear()
	team_last_round_points.clear()
	
	for team in teams_cache:
		var t_name: String = team.get("name", "")
		team_live_ratios[t_name] = 1.0
		team_touched[t_name] = false
		
	current_pair = _pick_next_pair()
	
	if sudden_death:
		round_label.text = "DEATHMATCH!"
		round_label.add_theme_color_override("font_color", Color(1.0, 0.32, 0.32, 1.0))
	else:
		round_label.text = "Runde %d / %d" % [current_round, REGULAR_ROUNDS]
		round_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3, 1.0))
		
	var a_name: String = current_pair.get("a_name", "Objekt A")
	var b_name: String = current_pair.get("b_name", "Objekt B")
	var metric: String = current_pair.get("metric", "Höhe")
	
	prompt_label.text = "Wie groß ist %s im Vergleich zu %s?" % [b_name, a_name]
	prompt_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	
	if image_a_rect:
		image_a_rect.texture = _load_svg_texture(current_pair.get("a_id", ""))
	if image_b_rect:
		image_b_rect.texture = _load_svg_texture(current_pair.get("b_id", ""))
	if name_a_label:
		name_a_label.text = a_name
	if name_b_label:
		name_b_label.text = b_name
	if metric_label:
		metric_label.text = "Verglichen wird:\n%s" % metric
		
	guessing_stage.visible = true
	reveal_stage.visible = false
	close_round_btn.visible = true
	next_round_btn.visible = false
	
	_setup_team_status_cards()
	_update_guessing_status_label()
	_broadcast_round_to_phones()

func _setup_team_status_cards():
	participant_cards.clear()
	for child in answers_list.get_children():
		answers_list.remove_child(child)
		child.queue_free()
		
	var t_count: int = teams_cache.size()
	answers_list.columns = mini(6, maxi(1, t_count))
	
	var rows: int = int(ceil(float(maxi(1, t_count)) / float(maxi(1, answers_list.columns))))
	if rows <= 1:
		participants_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		participants_scroll.custom_minimum_size.y = 194
	elif rows == 2:
		participants_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		participants_scroll.custom_minimum_size.y = 386
	else:
		participants_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		participants_scroll.custom_minimum_size.y = 386
	participants_scroll.clip_contents = true
	participants_scroll.scroll_vertical = 0
	
	for team in teams_cache:
		var t_name: String = team.get("name", "Team")
		var t_color: Color = team.get("color", Color.WHITE)
		var in_dm: bool = _is_team_in_deathmatch(t_name)
		
		var chars: Array = []
		for p in team.get("players", []):
			chars.append(p.get("character", "Cedric"))
		if chars.is_empty():
			chars.append("Cedric")
			
		var card = ParticipantCardScene.instantiate()
		answers_list.add_child(card)
		card.setup(t_name, chars, t_color)
		card.disabled = true
		
		if in_dm:
			card.is_active = true
			card.set_state(0) # WAITING: "Tippt gerade..."
			card.modulate = Color(1.0, 1.0, 1.0, 1.0)
		else:
			card.is_active = false
			card.set_custom_answer("Pausiert", 0)
			card.modulate = Color(0.4, 0.4, 0.4, 0.35)
			
		participant_cards[t_name] = card

func _update_guessing_status_label():
	var active_total: int = _get_active_teams_count()
	var submitted_count: int = team_submitted_ratios.size()
	if active_total > 0 and submitted_count >= active_total:
		status_label.text = "Alle %d Teams haben eingeloggt! Bereit zur Auflösung." % active_total
		status_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.32, 1.0))
	else:
		status_label.text = "Eingereichte Teams: %d / %d" % [submitted_count, active_total]
		status_label.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0, 0.95))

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
			"title": "Size It Up",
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
		elif team_submitted_ratios.has(t_name):
			NetworkManager.send_to_player(p_id, {
				"type": "state_change",
				"state": "waiting",
				"title": "Size It Up",
				"message": "Schätzung eingereicht! Warte auf die anderen Teams."
			})
		else:
			NetworkManager.send_to_player(p_id, {
				"type": "state_change",
				"state": "size_it_up",
				"a_id": current_pair.get("a_id", ""),
				"a_name": current_pair.get("a_name", ""),
				"b_id": current_pair.get("b_id", ""),
				"b_name": current_pair.get("b_name", ""),
				"metric": current_pair.get("metric", "Höhe"),
				"ratio": team_live_ratios.get(t_name, 1.0)
			})
	else:
		NetworkManager.send_to_player(p_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "Size It Up",
			"message": "Bitte schau auf den Hauptbildschirm."
		})

# ==============================================================================
# NETZWERK-EINGABEN & LIVE TEAM-SYNCHRONISATION
# ==============================================================================

func _on_network_message(player_id: int, data: Dictionary):
	var msg_type: String = str(data.get("type", ""))
	if msg_type != "size_it_up_scale" and msg_type != "size_it_up_submit":
		return
	if current_phase != GamePhase.GUESSING:
		return
		
	var team = _get_team_for_player(player_id)
	if team == null:
		return
	var t_name: String = team.get("name", "")
	if sudden_death and not _is_team_in_deathmatch(t_name):
		return
	if team_submitted_ratios.has(t_name):
		return
		
	var raw_ratio: float = clampf(float(data.get("ratio", 1.0)), MIN_RATIO, MAX_RATIO)
	
	if msg_type == "size_it_up_scale":
		team_live_ratios[t_name] = raw_ratio
		team_touched[t_name] = true
		
		var sender_name: String = "Teampartner"
		if NetworkManager.player_sessions.has(player_id):
			sender_name = str(NetworkManager.player_sessions[player_id].get("name", "Teampartner"))
			
		for p in team.get("players", []):
			var mate_id := _get_player_id(p)
			if mate_id != -1 and mate_id != player_id:
				NetworkManager.send_to_player(mate_id, {
					"type": "size_it_up_team_sync",
					"ratio": raw_ratio,
					"from_name": sender_name
				})
				
	elif msg_type == "size_it_up_submit":
		team_live_ratios[t_name] = raw_ratio
		team_touched[t_name] = true
		team_submitted_ratios[t_name] = raw_ratio
		AudioManager.play_sfx("button_press")
		
		# Alle Spieler des Teams sofort auf den Warten-Screen setzen
		for p in team.get("players", []):
			var pid := _get_player_id(p)
			if pid != -1:
				NetworkManager.send_to_player(pid, {
					"type": "state_change",
					"state": "waiting",
					"title": "Size It Up",
					"message": "Schätzung für %s eingeloggt! Warte auf die Auflösung." % t_name
				})
				
		# Statuskarte aktualisieren (Antwort bleibt verdeckt bis Auflösung)
		var card = participant_cards.get(t_name)
		if card and is_instance_valid(card) and card.has_method("set_answer"):
			card.set_answer(_format_factor(raw_ratio))
			
		_update_guessing_status_label()

func _on_client_connected(player_id: int, _player_name: String = ""):
	_send_current_state_to_player(player_id)

# ==============================================================================
# AUFLÖSUNG & PRÄZISIONSPUNKTE
# ==============================================================================

func _calculate_precision_points(guessed_ratio: float, true_ratio: float) -> int:
	var safe_guess: float = clampf(guessed_ratio, 0.05, 20.0)
	var safe_true: float = maxf(0.01, true_ratio)
	var log_err: float = abs(log(safe_guess / safe_true))
	const PERFECT_TOL: float = 0.04
	var max_log_err: float = log(4.5)
	if log_err <= PERFECT_TOL:
		return 100
	var t: float = clampf(1.0 - ((log_err - PERFECT_TOL) / (max_log_err - PERFECT_TOL)), 0.0, 1.0)
	return int(round(100.0 * t))

func _format_factor(val: float) -> String:
	return ("%.2fx" % val).replace(".", ",")

func _on_close_round_pressed():
	if current_phase != GamePhase.GUESSING:
		return
		
	current_phase = GamePhase.REVEALED
	AudioManager.play_sfx("settings_open")
	
	var a_val: float = maxf(0.001, float(current_pair.get("a_val", 1.0)))
	var b_val: float = maxf(0.001, float(current_pair.get("b_val", 1.0)))
	var true_ratio: float = b_val / a_val
	
	var a_name: String = current_pair.get("a_name", "Objekt A")
	var b_name: String = current_pair.get("b_name", "Objekt B")
	var a_size_lbl: String = current_pair.get("a_size_label", "")
	var b_size_lbl: String = current_pair.get("b_size_label", "")
	var metric: String = current_pair.get("metric", "Höhe")
	
	var tex_a := _load_svg_texture(current_pair.get("a_id", ""))
	var tex_b := _load_svg_texture(current_pair.get("b_id", ""))
	
	# Auto-Lock für aktive Teams, die bereits skaliert haben, aber noch nicht eingeloggt hatten
	var best_round_pts: int = -1
	for team in teams_cache:
		var t_name: String = team.get("name", "")
		if not _is_team_in_deathmatch(t_name):
			continue
		if not team_submitted_ratios.has(t_name) and team_touched.get(t_name, false):
			team_submitted_ratios[t_name] = float(team_live_ratios.get(t_name, 1.0))
			
		var pts: int = 0
		if team_submitted_ratios.has(t_name):
			pts = _calculate_precision_points(float(team_submitted_ratios[t_name]), true_ratio)
		team_last_round_points[t_name] = pts
		if team_scores.has(t_name):
			team_scores[t_name] += pts
		if team_submitted_ratios.has(t_name) and pts > best_round_pts:
			best_round_pts = pts
			
	_update_scoreboard_ui()
	
	# Titel & Info-Zeilen aktualisieren
	prompt_label.text = "Auflösung (%s): %s gegen %s" % [metric, a_name, b_name]
	prompt_label.add_theme_color_override("font_color", Color(0.35, 1.0, 0.55, 1.0))
	
	if truth_canvas:
		truth_canvas.compare_mode = false
		truth_canvas.show_labels = true
		truth_canvas.tex_a = tex_a
		truth_canvas.tex_b = tex_b
		truth_canvas.ratio = true_ratio
		truth_canvas.true_ratio = -1.0
		truth_canvas.label_a = a_size_lbl
		truth_canvas.label_b = b_size_lbl
		truth_canvas.unsubmitted = false
		truth_canvas.refresh()
		
	if truth_facts_label:
		truth_facts_label.text = "%s: %s   |   %s: %s\nWahrer Faktor: %s" % [
			a_name, a_size_lbl, b_name, b_size_lbl, _format_factor(true_ratio)
		]
		
	_build_reveal_team_cards(tex_a, tex_b, true_ratio, best_round_pts)
	
	guessing_stage.visible = false
	reveal_stage.visible = true
	close_round_btn.visible = false
	next_round_btn.visible = true
	if not sudden_death and current_round >= REGULAR_ROUNDS:
		next_round_btn.text = "AUSWERTUNG"
	else:
		next_round_btn.text = "WEITER"
		
	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Size It Up",
		"message": "%s (%s) gegen %s (%s) | Schau auf den Hauptbildschirm!" % [a_name, a_size_lbl, b_name, b_size_lbl]
	})

func _build_reveal_team_cards(tex_a: Texture2D, tex_b: Texture2D, true_ratio: float, best_round_pts: int):
	for child in team_answers_grid.get_children():
		team_answers_grid.remove_child(child)
		child.queue_free()
		
	var display_teams: Array = []
	for team in teams_cache:
		var t_name: String = team.get("name", "")
		if not sudden_death or _is_team_in_deathmatch(t_name):
			display_teams.append(team)
			
	var cols: int = 2 if display_teams.size() <= 4 else 3
	var rows: int = int(ceil(float(max(1, display_teams.size())) / float(cols)))
	team_answers_grid.columns = cols
	if team_answers_scroll:
		team_answers_scroll.clip_contents = true
		team_answers_scroll.custom_minimum_size.y = 292 if rows <= 1 else 590
		team_answers_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if rows <= 2 else ScrollContainer.SCROLL_MODE_AUTO
		team_answers_scroll.scroll_vertical = 0
		
	for team in display_teams:
		var t_name: String = team.get("name", "Team")
		var t_color: Color = team.get("color", Color.WHITE)
		var has_sub: bool = team_submitted_ratios.has(t_name)
		var guessed_ratio: float = float(team_submitted_ratios.get(t_name, 1.0))
		var pts: int = int(team_last_round_points.get(t_name, 0))
		var is_best: bool = has_sub and best_round_pts >= 0 and pts == best_round_pts and best_round_pts > 0
		
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 280)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		
		var style := PanelSideStyle.duplicate() as StyleBoxFlat
		style.bg_color = Color(0.08, 0.09, 0.14, 0.94)
		style.border_color = Color(1.0, 0.85, 0.25, 1.0) if is_best else t_color
		style.set_border_width_all(3)
		style.set_corner_radius_all(10)
		style.content_margin_left = 12.0
		style.content_margin_right = 12.0
		style.content_margin_top = 10.0
		style.content_margin_bottom = 10.0
		card.add_theme_stylebox_override("panel", style)
		
		var vbox := VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_theme_constant_override("separation", 6)
		
		# Kopfzeile: Teamname + Punkte
		var header := HBoxContainer.new()
		header.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header.add_theme_constant_override("separation", 8)
		
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(12, 12)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = t_color
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header.add_child(dot)
		
		var lbl_team := Label.new()
		lbl_team.text = t_name
		lbl_team.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_team.add_theme_color_override("font_color", t_color)
		lbl_team.add_theme_font_size_override("font_size", 20)
		lbl_team.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.96))
		lbl_team.add_theme_constant_override("outline_size", 6)
		lbl_team.clip_text = true
		lbl_team.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		header.add_child(lbl_team)
		
		if is_best:
			var crown := PixelIcon.create("trophy", "T", Color(1.0, 0.85, 0.25, 1.0))
			crown.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			header.add_child(crown)
			
		var lbl_pts := Label.new()
		lbl_pts.text = "+%d Pkt" % pts
		lbl_pts.add_theme_color_override("font_color", Color(1.0, 0.88, 0.3, 1.0) if is_best else Color(0.35, 1.0, 0.55, 1.0) if pts >= 70 else Color.WHITE)
		lbl_pts.add_theme_font_size_override("font_size", 22)
		lbl_pts.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.96))
		lbl_pts.add_theme_constant_override("outline_size", 6)
		header.add_child(lbl_pts)
		
		vbox.add_child(header)
		
		# Vergleichs-Canvas: Wahrheit (Referenz + Echtes Objekt B) und Team-Schätzung in Teamfarbe daneben
		var canvas := SizeComparisonCanvas.new()
		canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
		canvas.custom_minimum_size = Vector2(0, 190)
		canvas.compare_mode = true
		canvas.tex_a = tex_a
		canvas.tex_b = tex_b
		canvas.ratio = guessed_ratio
		canvas.true_ratio = true_ratio
		canvas.accent_color = t_color
		canvas.show_labels = true
		canvas.unsubmitted = not has_sub
		vbox.add_child(canvas)
		canvas.refresh()
		
		# Fußzeile mit Faktor & Genauigkeit
		var footer := Label.new()
		if has_sub:
			var pct_ratio := clampf((1.0 - minf(1.0, abs(log(maxf(0.05, guessed_ratio) / maxf(0.01, true_ratio))) / log(4.5))) * 100.0, 0.0, 100.0)
			if pts == 100:
				pct_ratio = 100.0
			footer.text = "Euer Faktor: %s   |   Genauigkeit: %d%%" % [_format_factor(guessed_ratio), int(round(pct_ratio))]
		else:
			footer.text = "Keine Schätzung abgegeben"
		footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		footer.add_theme_font_size_override("font_size", 16)
		footer.add_theme_color_override("font_color", Color(0.88, 0.92, 1.0, 0.95))
		footer.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.96))
		footer.add_theme_constant_override("outline_size", 6)
		vbox.add_child(footer)
		
		card.add_child(vbox)
		team_answers_grid.add_child(card)

# ==============================================================================
# RUNDENWECHSEL, DEATHMATCH & SIEGEREHRUNG
# ==============================================================================

func _on_next_round_pressed():
	if current_phase != GamePhase.REVEALED:
		return
		
	if not sudden_death and current_round < REGULAR_ROUNDS:
		current_round += 1
		_start_round()
		return
		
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
			var pid := _get_player_id(p)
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
