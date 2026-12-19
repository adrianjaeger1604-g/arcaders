extends Control

# ==============================================================================
# SUDOKU MINISPIEL (ECHTZEIT KOOP PRO TEAM)
# ==============================================================================

const BG_PNG := "res://assets/minigames/sudoku/sudoku_bg.png"
const BG_JPG := "res://assets/minigames/sudoku/sudoku_bg.jpg"
const THUMBNAIL_PNG := "res://assets/minigames/sudoku/sudoku_thumbnail.png"
const THUMBNAIL_JPG := "res://assets/minigames/sudoku/sudoku_thumbnail.jpg"

const BASE_PUZZLES: Array[Dictionary] = [
	{
		"puzzle": [0, 5, 0, 8, 0, 7, 6, 0, 0, 2, 0, 7, 0, 0, 6, 0, 5, 0, 8, 0, 6, 4, 0, 2, 0, 1, 9, 3, 0, 0, 0, 0, 9, 0, 6, 0, 0, 0, 5, 2, 0, 3, 4, 0, 0, 0, 6, 0, 1, 0, 0, 0, 0, 3, 5, 2, 0, 9, 0, 4, 3, 0, 6, 0, 7, 0, 6, 0, 0, 1, 0, 8, 0, 0, 4, 7, 0, 1, 0, 2, 0],
		"solution": [4, 5, 9, 8, 1, 7, 6, 3, 2, 2, 1, 7, 3, 9, 6, 8, 5, 4, 8, 3, 6, 4, 5, 2, 7, 1, 9, 3, 4, 8, 5, 7, 9, 2, 6, 1, 1, 9, 5, 2, 6, 3, 4, 8, 7, 7, 6, 2, 1, 4, 8, 5, 9, 3, 5, 2, 1, 9, 8, 4, 3, 7, 6, 9, 7, 3, 6, 2, 5, 1, 4, 8, 6, 8, 4, 7, 3, 1, 9, 2, 5]
	},
	{
		"puzzle": [0, 3, 0, 5, 4, 0, 8, 0, 0, 5, 0, 0, 2, 1, 0, 0, 0, 0, 7, 0, 1, 0, 0, 3, 0, 0, 2, 8, 7, 6, 0, 0, 1, 2, 4, 0, 0, 2, 4, 0, 6, 0, 9, 8, 0, 0, 5, 3, 4, 0, 0, 7, 6, 1, 2, 0, 0, 1, 0, 0, 3, 0, 8, 0, 0, 0, 0, 5, 6, 0, 0, 9, 0, 0, 8, 0, 7, 2, 0, 5, 0],
		"solution": [6, 3, 2, 5, 4, 9, 8, 1, 7, 5, 8, 9, 2, 1, 7, 6, 3, 4, 7, 4, 1, 6, 8, 3, 5, 9, 2, 8, 7, 6, 9, 3, 1, 2, 4, 5, 1, 2, 4, 7, 6, 5, 9, 8, 3, 9, 5, 3, 4, 2, 8, 7, 6, 1, 2, 6, 5, 1, 9, 4, 3, 7, 8, 3, 1, 7, 8, 5, 6, 4, 2, 9, 4, 9, 8, 3, 7, 2, 1, 5, 6]
	},
	{
		"puzzle": [1, 7, 0, 6, 0, 0, 3, 0, 0, 0, 0, 8, 7, 1, 0, 0, 0, 0, 6, 0, 2, 9, 5, 4, 8, 0, 7, 4, 2, 0, 3, 9, 0, 0, 0, 0, 0, 0, 7, 4, 0, 5, 9, 0, 0, 0, 0, 0, 0, 7, 8, 0, 4, 1, 7, 0, 6, 1, 2, 9, 4, 0, 3, 0, 0, 0, 0, 3, 6, 2, 0, 0, 0, 0, 3, 0, 0, 7, 0, 8, 6],
		"solution": [1, 7, 4, 6, 8, 2, 3, 9, 5, 9, 5, 8, 7, 1, 3, 6, 2, 4, 6, 3, 2, 9, 5, 4, 8, 1, 7, 4, 2, 5, 3, 9, 1, 7, 6, 8, 8, 1, 7, 4, 6, 5, 9, 3, 2, 3, 6, 9, 2, 7, 8, 5, 4, 1, 7, 8, 6, 1, 2, 9, 4, 5, 3, 5, 4, 1, 8, 3, 6, 2, 7, 9, 2, 9, 3, 5, 4, 7, 1, 8, 6]
	},
	{
		"puzzle": [2, 0, 9, 7, 0, 8, 4, 0, 3, 0, 8, 0, 0, 3, 4, 2, 6, 9, 1, 0, 0, 0, 6, 0, 0, 5, 7, 0, 0, 0, 0, 0, 1, 0, 0, 8, 0, 0, 6, 2, 4, 5, 3, 0, 0, 3, 0, 0, 6, 0, 0, 0, 0, 0, 9, 4, 0, 0, 7, 0, 0, 0, 2, 7, 2, 8, 5, 1, 0, 0, 4, 0, 6, 0, 3, 4, 0, 9, 7, 0, 5],
		"solution": [2, 6, 9, 7, 5, 8, 4, 1, 3, 5, 8, 7, 1, 3, 4, 2, 6, 9, 1, 3, 4, 9, 6, 2, 8, 5, 7, 4, 5, 2, 3, 9, 1, 6, 7, 8, 8, 7, 6, 2, 4, 5, 3, 9, 1, 3, 9, 1, 6, 8, 7, 5, 2, 4, 9, 4, 5, 8, 7, 6, 1, 3, 2, 7, 2, 8, 5, 1, 3, 9, 4, 6, 6, 1, 3, 4, 2, 9, 7, 8, 5]
	},
	{
		"puzzle": [0, 3, 9, 7, 0, 0, 0, 0, 2, 6, 1, 0, 0, 0, 8, 7, 9, 5, 2, 0, 0, 6, 0, 0, 0, 0, 0, 0, 0, 6, 0, 7, 5, 4, 1, 0, 1, 0, 0, 3, 0, 6, 0, 0, 8, 0, 8, 7, 1, 4, 0, 5, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 7, 4, 9, 2, 5, 0, 0, 0, 8, 3, 7, 0, 0, 0, 0, 3, 6, 2, 0],
		"solution": [5, 3, 9, 7, 1, 4, 8, 6, 2, 6, 1, 4, 2, 3, 8, 7, 9, 5, 2, 7, 8, 6, 5, 9, 3, 4, 1, 3, 2, 6, 8, 7, 5, 4, 1, 9, 1, 4, 5, 3, 9, 6, 2, 7, 8, 9, 8, 7, 1, 4, 2, 5, 3, 6, 8, 6, 3, 4, 2, 1, 9, 5, 7, 4, 9, 2, 5, 6, 7, 1, 8, 3, 7, 5, 1, 9, 8, 3, 6, 2, 4]
	},
	{
		"puzzle": [0, 0, 6, 8, 9, 0, 3, 2, 5, 0, 2, 4, 0, 0, 3, 0, 0, 8, 3, 0, 8, 0, 0, 0, 0, 6, 0, 8, 0, 2, 0, 3, 0, 0, 0, 9, 0, 6, 3, 5, 0, 9, 2, 8, 0, 9, 0, 0, 0, 8, 0, 1, 0, 4, 0, 7, 0, 0, 0, 0, 8, 0, 3, 6, 0, 0, 4, 0, 0, 9, 7, 0, 2, 8, 9, 0, 7, 1, 0, 0, 0],
		"solution": [7, 1, 6, 8, 9, 4, 3, 2, 5, 5, 2, 4, 6, 1, 3, 7, 9, 8, 3, 9, 8, 7, 2, 5, 4, 6, 1, 8, 4, 2, 1, 3, 7, 6, 5, 9, 1, 6, 3, 5, 4, 9, 2, 8, 7, 9, 5, 7, 2, 8, 6, 1, 3, 4, 4, 7, 5, 9, 6, 2, 8, 1, 3, 6, 3, 1, 4, 5, 8, 9, 7, 2, 2, 8, 9, 3, 7, 1, 5, 4, 6]
	},
	{
		"puzzle": [0, 4, 0, 0, 0, 6, 3, 0, 0, 0, 0, 3, 8, 0, 0, 6, 2, 4, 0, 0, 6, 4, 3, 0, 9, 0, 8, 3, 8, 2, 1, 7, 0, 0, 0, 6, 0, 1, 0, 0, 0, 0, 0, 8, 0, 7, 0, 0, 0, 5, 8, 4, 1, 3, 8, 0, 4, 0, 1, 5, 7, 0, 0, 5, 2, 7, 0, 0, 3, 1, 0, 0, 0, 0, 1, 7, 0, 0, 0, 3, 0],
		"solution": [9, 4, 8, 5, 2, 6, 3, 7, 1, 1, 5, 3, 8, 9, 7, 6, 2, 4, 2, 7, 6, 4, 3, 1, 9, 5, 8, 3, 8, 2, 1, 7, 4, 5, 9, 6, 4, 1, 5, 3, 6, 9, 2, 8, 7, 7, 6, 9, 2, 5, 8, 4, 1, 3, 8, 3, 4, 9, 1, 5, 7, 6, 2, 5, 2, 7, 6, 8, 3, 1, 4, 9, 6, 9, 1, 7, 4, 2, 8, 3, 5]
	},
	{
		"puzzle": [1, 0, 0, 2, 6, 0, 9, 3, 8, 0, 0, 0, 0, 1, 0, 0, 4, 2, 8, 9, 0, 3, 5, 4, 0, 6, 0, 0, 2, 7, 5, 3, 0, 0, 8, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 6, 0, 0, 8, 1, 2, 5, 4, 0, 8, 0, 1, 4, 3, 0, 9, 7, 9, 3, 0, 0, 7, 0, 0, 0, 0, 7, 4, 6, 0, 2, 5, 0, 0, 3],
		"solution": [1, 5, 4, 2, 6, 7, 9, 3, 8, 6, 7, 3, 8, 1, 9, 5, 4, 2, 8, 9, 2, 3, 5, 4, 7, 6, 1, 4, 2, 7, 5, 3, 6, 1, 8, 9, 5, 1, 8, 4, 9, 2, 3, 7, 6, 3, 6, 9, 7, 8, 1, 2, 5, 4, 2, 8, 5, 1, 4, 3, 6, 9, 7, 9, 3, 1, 6, 7, 8, 4, 2, 5, 7, 4, 6, 9, 2, 5, 8, 1, 3]
	},
	{
		"puzzle": [0, 0, 7, 3, 8, 4, 0, 0, 9, 3, 4, 9, 0, 0, 5, 0, 0, 2, 8, 0, 0, 0, 0, 0, 7, 0, 0, 4, 7, 0, 0, 1, 3, 9, 0, 5, 9, 0, 0, 0, 0, 0, 0, 0, 4, 6, 0, 2, 5, 4, 0, 0, 7, 8, 0, 0, 6, 0, 0, 0, 0, 0, 7, 5, 0, 0, 4, 0, 0, 8, 9, 6, 7, 0, 0, 8, 5, 6, 2, 0, 0],
		"solution": [1, 2, 7, 3, 8, 4, 5, 6, 9, 3, 4, 9, 7, 6, 5, 1, 8, 2, 8, 6, 5, 1, 9, 2, 7, 4, 3, 4, 7, 8, 6, 1, 3, 9, 2, 5, 9, 5, 3, 2, 7, 8, 6, 1, 4, 6, 1, 2, 5, 4, 9, 3, 7, 8, 2, 8, 6, 9, 3, 1, 4, 5, 7, 5, 3, 1, 4, 2, 7, 8, 9, 6, 7, 9, 4, 8, 5, 6, 2, 3, 1]
	},
	{
		"puzzle": [3, 0, 0, 1, 0, 0, 2, 4, 8, 0, 0, 6, 8, 0, 0, 5, 9, 3, 2, 8, 0, 5, 9, 0, 0, 7, 0, 0, 0, 0, 2, 7, 0, 0, 5, 6, 0, 0, 0, 3, 0, 0, 0, 0, 0, 4, 5, 0, 0, 1, 6, 0, 0, 0, 0, 6, 0, 0, 5, 1, 0, 3, 2, 5, 2, 7, 0, 0, 9, 1, 0, 0, 1, 4, 3, 0, 0, 2, 0, 0, 5],
		"solution": [3, 9, 5, 1, 6, 7, 2, 4, 8, 7, 1, 6, 8, 2, 4, 5, 9, 3, 2, 8, 4, 5, 9, 3, 6, 7, 1, 9, 3, 1, 2, 7, 8, 4, 5, 6, 6, 7, 2, 3, 4, 5, 8, 1, 9, 4, 5, 8, 9, 1, 6, 3, 2, 7, 8, 6, 9, 4, 5, 1, 7, 3, 2, 5, 2, 7, 6, 3, 9, 1, 8, 4, 1, 4, 3, 7, 8, 2, 9, 6, 5]
	},
	{
		"puzzle": [0, 7, 5, 0, 8, 0, 2, 0, 1, 0, 0, 3, 5, 0, 0, 0, 0, 0, 6, 2, 1, 0, 0, 7, 0, 5, 4, 1, 0, 0, 0, 0, 5, 7, 4, 6, 0, 9, 6, 0, 0, 0, 5, 2, 0, 7, 5, 8, 2, 0, 0, 0, 0, 9, 5, 1, 0, 6, 0, 0, 9, 7, 3, 0, 0, 0, 0, 0, 9, 4, 0, 0, 2, 0, 9, 0, 4, 0, 1, 6, 0],
		"solution": [9, 7, 5, 4, 8, 6, 2, 3, 1, 8, 4, 3, 5, 1, 2, 6, 9, 7, 6, 2, 1, 9, 3, 7, 8, 5, 4, 1, 3, 2, 8, 9, 5, 7, 4, 6, 4, 9, 6, 3, 7, 1, 5, 2, 8, 7, 5, 8, 2, 6, 4, 3, 1, 9, 5, 1, 4, 6, 2, 8, 9, 7, 3, 3, 6, 7, 1, 5, 9, 4, 8, 2, 2, 8, 9, 7, 4, 3, 1, 6, 5]
	},
	{
		"puzzle": [7, 5, 2, 0, 1, 0, 0, 0, 0, 4, 6, 0, 0, 5, 0, 1, 8, 0, 0, 8, 1, 4, 0, 2, 0, 0, 5, 6, 0, 7, 8, 4, 0, 0, 2, 0, 5, 0, 0, 0, 0, 0, 0, 0, 6, 0, 9, 0, 0, 6, 3, 7, 0, 4, 8, 0, 0, 9, 0, 4, 3, 5, 0, 0, 4, 9, 0, 7, 0, 0, 6, 8, 3, 0, 0, 0, 8, 0, 9, 4, 7],
		"solution": [7, 5, 2, 6, 1, 8, 4, 9, 3, 4, 6, 3, 7, 5, 9, 1, 8, 2, 9, 8, 1, 4, 3, 2, 6, 7, 5, 6, 3, 7, 8, 4, 1, 5, 2, 9, 5, 1, 4, 2, 9, 7, 8, 3, 6, 2, 9, 8, 5, 6, 3, 7, 1, 4, 8, 7, 6, 9, 2, 4, 3, 5, 1, 1, 4, 9, 3, 7, 5, 2, 6, 8, 3, 2, 5, 1, 8, 6, 9, 4, 7]
	}
]

# ==============================================================================
# SUDOKU BRETT ANZEIGE (NUR STARTBRETT ODER GELÖSTES BRETT)
# ==============================================================================

class SudokuBoardCanvas extends Control:
	var puzzle: Array[int] = []
	var solution: Array[int] = []
	var show_solution: bool = false
	var winner_color: Color = Color(0.35, 1.0, 0.55, 1.0)

	func _ready():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true

	func _draw():
		var w: float = size.x
		var h: float = size.y
		if w <= 16.0 or h <= 16.0:
			return

		var grid_size: float = minf(w, h) - 8.0
		var ox: float = (w - grid_size) * 0.5
		var oy: float = (h - grid_size) * 0.5
		var cell: float = grid_size / 9.0

		# Einheitlicher Hintergrund für alle Felder, vorgegebene Zahlen dezent abgesetzt
		draw_rect(Rect2(ox, oy, grid_size, grid_size), Color(0.07, 0.10, 0.17, 0.96), true)
		if puzzle.size() == 81:
			var fixed_col := Color(0.13, 0.20, 0.32, 0.98)
			for idx in range(81):
				if puzzle[idx] > 0:
					var fr: int = idx / 9
					var fc: int = idx % 9
					draw_rect(Rect2(ox + fc * cell, oy + fr * cell, cell, cell), fixed_col, true)

		# Gelöste Felder nach Gewinn leicht in Teamfarbe einfärben
		if show_solution and puzzle.size() == 81 and solution.size() == 81:
			var fill_tint := Color(winner_color.r, winner_color.g, winner_color.b, 0.16)
			for idx in range(81):
				if puzzle[idx] == 0 and solution[idx] > 0:
					var r: int = idx / 9
					var c: int = idx % 9
					draw_rect(Rect2(ox + c * cell, oy + r * cell, cell, cell), fill_tint, true)

		# Dünne Zellenlinien
		var thin_col := Color(0.32, 0.45, 0.65, 0.55)
		for i in range(1, 9):
			if i % 3 == 0:
				continue
			var pos_x: float = ox + i * cell
			var pos_y: float = oy + i * cell
			draw_line(Vector2(pos_x, oy), Vector2(pos_x, oy + grid_size), thin_col, 1.5)
			draw_line(Vector2(ox, pos_y), Vector2(ox + grid_size, pos_y), thin_col, 1.5)

		# Starke 3x3 Blocklinien & Außenrahmen
		var thick_col := Color(0.88, 0.74, 0.36, 0.95)
		for i in range(0, 10, 3):
			var pos_x: float = ox + i * cell
			var pos_y: float = oy + i * cell
			draw_line(Vector2(pos_x, oy), Vector2(pos_x, oy + grid_size), thick_col, 4.0)
			draw_line(Vector2(ox, pos_y), Vector2(ox + grid_size, pos_y), thick_col, 4.0)

		var font: Font = get_theme_default_font()
		if font == null:
			font = ThemeDB.fallback_font
		var font_size: int = int(clampf(cell * 0.58, 22.0, 44.0))
		var baseline_shift: float = (cell + font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
		var outline_col := Color(0.03, 0.04, 0.06, 0.98)
		var given_col := Color(0.96, 0.98, 1.0, 1.0)
		var solved_col := winner_color.lerp(Color.WHITE, 0.25)

		for idx in range(81):
			var r: int = idx / 9
			var c: int = idx % 9
			var given_val: int = puzzle[idx] if puzzle.size() == 81 else 0
			var display_val: int = given_val
			var is_given: bool = given_val > 0

			if not is_given and show_solution and solution.size() == 81:
				display_val = solution[idx]

			if display_val <= 0:
				continue

			var txt := str(display_val)
			var text_pos := Vector2(ox + c * cell, oy + r * cell + baseline_shift)
			var text_col: Color = given_col if is_given else solved_col
			draw_string_outline(font, text_pos, txt, HORIZONTAL_ALIGNMENT_CENTER, cell, font_size, 6, outline_col)
			draw_string(font, text_pos, txt, HORIZONTAL_ALIGNMENT_CENTER, cell, font_size, text_col)

enum GamePhase {
	INTRO,
	COUNTDOWN,
	PLAYING,
	SOLVED,
	VICTORY
}

var current_phase: GamePhase = GamePhase.INTRO
var current_puzzle: Array[int] = []
var current_solution: Array[int] = []
var last_base_index: int = -1
var countdown_timer: float = 3.0
var countdown_text: String = "3"

var teams_cache: Array = []
var team_boards: Dictionary = {} # { team_name: Array[int] }
var team_notes: Dictionary = {} # { team_name: Array[int] (bitmask bits 0..8) }
var team_status_msg: Dictionary = {} # { team_name: String }
var winning_team: Dictionary = {}
var solved_custom_subtitle: String = ""

# UI Referenzen
@onready var pixel_back_btn = get_node_or_null("PixelBackButton")
@onready var bg_tilemap = get_node_or_null("BackgroundTileMap")
@onready var gameplay_bg = get_node_or_null("gameplay_bg")
@onready var gameplay_dim = get_node_or_null("gameplay_dim")

@onready var intro_container = $IntroContainer
@onready var start_game_button = $IntroContainer/VBox/StartGameButton

@onready var gameplay_container = $GameplayContainer
@onready var header_label = $GameplayContainer/GameMargin/MainVBox/HeaderLabel
@onready var canvas_holder = $GameplayContainer/GameMargin/MainVBox/BoardCenter/BoardPanel/SudokuCanvasHolder
@onready var close_round_btn = $GameplayContainer/GameMargin/MainVBox/ActionBox/CloseRoundButton
@onready var next_btn = $GameplayContainer/GameMargin/MainVBox/ActionBox/NextButton
@onready var countdown_label = $GameplayContainer/CountdownLabel

@onready var winner_overlay = get_node_or_null("MinigameWinnerOverlay")

var board_canvas: SudokuBoardCanvas = null

func _ready():
	AudioManager.play_music("sudoku")
	randomize()

	_setup_gameplay_background()
	_init_teams()

	if canvas_holder:
		board_canvas = SudokuBoardCanvas.new()
		board_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
		canvas_holder.add_child(board_canvas)

	NetworkManager.message_received.connect(_on_network_message)
	NetworkManager.client_connected.connect(_on_client_connected)

	if start_game_button:
		start_game_button.pressed.connect(_on_start_game_pressed)
	if close_round_btn:
		close_round_btn.pressed.connect(_on_close_round_pressed)
	if next_btn:
		next_btn.pressed.connect(_on_next_button_pressed)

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
	if close_round_btn:
		close_round_btn.visible = false
	if next_btn:
		next_btn.visible = false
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
		"title": "Sudoku",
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
# TEAMS & SUDOKU GENERATOR (SYMMETRIE-TRANSFORMATIONEN)
# ==============================================================================

func _init_teams():
	if NetworkManager.computed_teams.is_empty() and not NetworkManager.player_sessions.is_empty():
		NetworkManager.compute_teams()
	teams_cache = NetworkManager.computed_teams.duplicate(true)
	if teams_cache.is_empty():
		# Lokaler Editor-Fallback zum direkten Testen der Szene
		teams_cache = [
			{
				"name": "Solo Test",
				"color": Color(0.95, 0.35, 0.35, 1.0),
				"players": [
					{"name": "Spieler 1", "id": 1, "character": "Cedric"}
				]
			}
		]

func _generate_match_sudoku():
	var pool_size: int = BASE_PUZZLES.size()
	var idx: int = randi() % pool_size
	if pool_size > 1 and idx == last_base_index:
		idx = (idx + 1 + (randi() % (pool_size - 1))) % pool_size
	last_base_index = idx
	var base: Dictionary = BASE_PUZZLES[idx]

	# Zufällige Ziffern-Permutation 1..9
	var digits := [1, 2, 3, 4, 5, 6, 7, 8, 9]
	digits.shuffle()
	var perm: Array[int] = [0]
	for d in digits:
		perm.append(int(d))

	# Zufällige Band-/Zeilen- und Stack-/Spalten-Permutationen innerhalb der 3x3 Blöcke
	var bands := [0, 1, 2]
	bands.shuffle()
	var row_map: Array[int] = []
	for b in bands:
		var inner_rows := [0, 1, 2]
		inner_rows.shuffle()
		for ir in inner_rows:
			row_map.append(b * 3 + ir)

	var stacks := [0, 1, 2]
	stacks.shuffle()
	var col_map: Array[int] = []
	for s in stacks:
		var inner_cols := [0, 1, 2]
		inner_cols.shuffle()
		for ic in inner_cols:
			col_map.append(s * 3 + ic)

	var transpose: bool = (randi() % 2) == 1

	current_puzzle.clear()
	current_solution.clear()
	current_puzzle.resize(81)
	current_solution.resize(81)

	for r in range(9):
		for c in range(9):
			var sr: int = row_map[r]
			var sc: int = col_map[c]
			var src_r: int = sc if transpose else sr
			var src_c: int = sr if transpose else sc
			var src_idx: int = src_r * 9 + src_c
			var dst_idx: int = r * 9 + c
			var p_val: int = int(base["puzzle"][src_idx])
			var s_val: int = int(base["solution"][src_idx])
			current_puzzle[dst_idx] = perm[p_val]
			current_solution[dst_idx] = perm[s_val]

# ==============================================================================
# SPIELSTART & STATUS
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

	_init_teams()
	_generate_match_sudoku()

	team_boards.clear()
	team_notes.clear()
	team_status_msg.clear()
	winning_team = {}
	solved_custom_subtitle = ""

	for team in teams_cache:
		var t_name: String = team.get("name", "Team")
		team_boards[t_name] = current_puzzle.duplicate()
		var empty_notes: Array[int] = []
		empty_notes.resize(81)
		empty_notes.fill(0)
		team_notes[t_name] = empty_notes
		team_status_msg[t_name] = ""

	if header_label:
		header_label.text = "Sudoku"
		header_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3, 1.0))

	if board_canvas:
		# Während des Countdowns noch keine Startzahlen zeigen
		board_canvas.puzzle = []
		board_canvas.solution = []
		board_canvas.show_solution = false
		board_canvas.queue_redraw()

	if close_round_btn:
		close_round_btn.visible = false
	if next_btn:
		next_btn.visible = false

	current_phase = GamePhase.COUNTDOWN
	countdown_timer = 3.0
	countdown_text = "3"
	if countdown_label:
		countdown_label.visible = true
		countdown_label.text = "3"
		countdown_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
	AudioManager.play_sfx("countdown_321go")
	_broadcast_state_to_phones()

func _process(delta: float):
	if current_phase == GamePhase.COUNTDOWN:
		_process_countdown(delta)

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
			"type": "state_change",
			"state": "waiting",
			"title": "Sudoku",
			"message": "Bereithalten! Start in %s..." % new_text
		})
	elif new_text == "GO!" and current_phase == GamePhase.COUNTDOWN:
		countdown_text = "GO!"
		current_phase = GamePhase.PLAYING

		if board_canvas:
			board_canvas.puzzle = current_puzzle.duplicate()
			board_canvas.solution = current_solution.duplicate()
			board_canvas.show_solution = false
			board_canvas.queue_redraw()

		if close_round_btn:
			close_round_btn.visible = true

		_broadcast_state_to_phones()

		if countdown_label:
			countdown_label.text = "GO!"
			countdown_label.modulate = Color(1.0, 0.9, 0.2, 1.0)
			var tw = create_tween()
			tw.tween_property(countdown_label, "modulate:a", 0.0, 0.5)
			tw.tween_callback(func():
				if is_instance_valid(countdown_label):
					countdown_label.visible = false
			)

func _broadcast_state_to_phones():
	for p_id in NetworkManager.player_sessions.keys():
		_send_current_state_to_player(p_id)

func _send_current_state_to_player(p_id: int):
	var team = _get_team_for_player(p_id)
	var t_name: String = team.get("name", "") if team != null else ""
	var p_score: int = int(NetworkManager.player_sessions.get(p_id, {}).get("score", 0))

	NetworkManager.send_to_player(p_id, {
		"type": "score_update",
		"score": p_score
	})

	if current_phase == GamePhase.INTRO:
		NetworkManager.send_to_player(p_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "Sudoku",
			"message": "Regeln werden erklärt. Gleich geht es los!"
		})
	elif current_phase == GamePhase.COUNTDOWN:
		NetworkManager.send_to_player(p_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "Sudoku",
			"message": "Bereithalten! Start in %s..." % countdown_text
		})
	elif current_phase == GamePhase.PLAYING:
		if team == null:
			NetworkManager.send_to_player(p_id, {
				"type": "state_change",
				"state": "waiting",
				"title": "Sudoku",
				"message": "Bitte schau auf den Hauptbildschirm."
			})
			return
		var board_arr: Array = team_boards.get(t_name, current_puzzle).duplicate()
		var notes_arr: Array = team_notes.get(t_name, []).duplicate()
		if notes_arr.size() != 81:
			notes_arr.resize(81)
			notes_arr.fill(0)
		var t_color: Color = team.get("color", Color(1.0, 0.85, 0.3, 1.0))
		NetworkManager.send_to_player(p_id, {
			"type": "state_change",
			"state": "sudoku",
			"puzzle": current_puzzle.duplicate(),
			"board": board_arr,
			"notes": notes_arr,
			"team_name": t_name,
			"team_color": "#" + t_color.to_html(false),
			"status_msg": str(team_status_msg.get(t_name, ""))
		})
	elif current_phase == GamePhase.SOLVED:
		if winning_team.is_empty():
			NetworkManager.send_to_player(p_id, {
				"type": "state_change",
				"state": "waiting",
				"title": "Runde beendet!",
				"message": "Runde geschlossen! Schau auf den Hauptbildschirm für die Lösung."
			})
		else:
			var w_name: String = winning_team.get("name", "Ein Team")
			NetworkManager.send_to_player(p_id, {
				"type": "state_change",
				"state": "waiting",
				"title": "Sudoku gelöst!",
				"message": "%s hat gewonnen! Schau auf den Hauptbildschirm." % w_name
			})
	else:
		NetworkManager.send_to_player(p_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "Sudoku",
			"message": "Runde beendet. Schau auf den Hauptbildschirm!"
		})

# ==============================================================================
# ECHTZEIT TEAM-SYNCHRONISATION & VALIDIERUNG
# ==============================================================================

func _on_client_connected(player_id: int, _player_name: String = ""):
	_send_current_state_to_player(player_id)

func _on_network_message(player_id: int, data: Dictionary):
	var msg_type: String = str(data.get("type", ""))
	if msg_type != "sudoku_set_cell" and msg_type != "sudoku_toggle_note" and msg_type != "sudoku_cursor":
		return
	if current_phase != GamePhase.PLAYING:
		return

	var team = _get_team_for_player(player_id)
	if team == null:
		return
	var t_name: String = team.get("name", "")
	if not team_boards.has(t_name):
		return

	var sender_name: String = str(NetworkManager.player_sessions.get(player_id, {}).get("name", "Teampartner"))

	if msg_type == "sudoku_cursor":
		var cursor_idx: int = clampi(int(data.get("index", -1)), -1, 80)
		_send_to_team(team, {
			"type": "sudoku_partner_cursor",
			"from_id": player_id,
			"from_name": sender_name,
			"index": cursor_idx
		}, player_id)
		return

	var idx: int = int(data.get("index", -1))
	if idx < 0 or idx >= 81:
		return
	if current_puzzle.size() != 81 or current_puzzle[idx] != 0:
		return

	var board: Array = team_boards[t_name]
	var notes: Array = team_notes[t_name]

	if msg_type == "sudoku_set_cell":
		var value: int = int(data.get("value", 0))
		if value < 0 or value > 9:
			return
		var prev_val: int = int(board[idx])
		board[idx] = value
		if value > 0:
			notes[idx] = 0
			_clear_peer_notes(notes, idx, value)
		elif prev_val == 0:
			notes[idx] = 0

		if _is_board_full(board):
			if _is_board_solved_valid(board):
				_on_team_solved(team)
				return
			else:
				var err_msg := "Noch nicht richtig! Mindestens eine Zahl stimmt nicht."
				team_status_msg[t_name] = err_msg
				_send_to_team(team, {
					"type": "sudoku_team_sync",
					"board": board.duplicate(),
					"notes": notes.duplicate(),
					"changed_index": idx,
					"from_id": player_id,
					"from_name": sender_name,
					"status_kind": "error",
					"status_msg": err_msg
				})
				return
		else:
			team_status_msg[t_name] = ""
			_send_to_team(team, {
				"type": "sudoku_team_sync",
				"board": board.duplicate(),
				"notes": notes.duplicate(),
				"changed_index": idx,
				"from_id": player_id,
				"from_name": sender_name,
				"status_kind": "normal",
				"status_msg": "%s hat ein Feld geändert." % sender_name
			})
			return

	elif msg_type == "sudoku_toggle_note":
		var digit: int = int(data.get("digit", 0))
		if digit < 1 or digit > 9:
			return
		if int(board[idx]) != 0:
			return
		notes[idx] = int(notes[idx]) ^ (1 << (digit - 1))
		_send_to_team(team, {
			"type": "sudoku_team_sync",
			"board": board.duplicate(),
			"notes": notes.duplicate(),
			"changed_index": idx,
			"from_id": player_id,
			"from_name": sender_name,
			"status_kind": "normal",
			"status_msg": "%s bearbeitet Notizen." % sender_name
		})

func _clear_peer_notes(notes: Array, cell_idx: int, digit: int):
	var bit_clear: int = ~(1 << (digit - 1))
	var r: int = cell_idx / 9
	var c: int = cell_idx % 9
	var br: int = (r / 3) * 3
	var bc: int = (c / 3) * 3
	for k in range(9):
		var ri: int = r * 9 + k
		notes[ri] = int(notes[ri]) & bit_clear
		var ci: int = k * 9 + c
		notes[ci] = int(notes[ci]) & bit_clear
		var bi: int = (br + (k / 3)) * 9 + (bc + (k % 3))
		notes[bi] = int(notes[bi]) & bit_clear

func _is_board_full(board: Array) -> bool:
	if board.size() != 81:
		return false
	for v in board:
		var iv: int = int(v)
		if iv < 1 or iv > 9:
			return false
	return true

func _is_board_solved_valid(board: Array) -> bool:
	if board.size() != 81 or current_puzzle.size() != 81:
		return false
	for i in range(81):
		var val: int = int(board[i])
		if val < 1 or val > 9:
			return false
		if current_puzzle[i] != 0 and val != current_puzzle[i]:
			return false

	const FULL_MASK: int = 0x3FE # Bits 1..9 gesetzt
	for u in range(9):
		var rm: int = 0
		var cm: int = 0
		var bm: int = 0
		var br: int = (u / 3) * 3
		var bc: int = (u % 3) * 3
		for k in range(9):
			rm |= 1 << int(board[u * 9 + k])
			cm |= 1 << int(board[k * 9 + u])
			bm |= 1 << int(board[(br + (k / 3)) * 9 + (bc + (k % 3))])
		if rm != FULL_MASK or cm != FULL_MASK or bm != FULL_MASK:
			return false
	return true

func _send_to_team(team: Dictionary, payload: Dictionary, exclude_player_id: int = -1):
	for p in team.get("players", []):
		var pid: int = _get_player_id(p)
		if pid != -1 and pid != exclude_player_id and NetworkManager.player_sessions.has(pid):
			NetworkManager.send_to_player(pid, payload)

# ==============================================================================
# AUFLÖSUNG & GEWINNEROVERLAY
# ==============================================================================

func _on_team_solved(team: Dictionary):
	current_phase = GamePhase.SOLVED
	winning_team = team
	solved_custom_subtitle = ""
	AudioManager.play_sfx("confetti_pop")

	if close_round_btn:
		close_round_btn.visible = false
	if countdown_label:
		countdown_label.visible = false

	var w_name: String = team.get("name", "Team")
	var w_color: Color = team.get("color", Color(0.35, 1.0, 0.55, 1.0))

	if header_label:
		header_label.text = "GELÖST! %s gewinnt!" % w_name
		header_label.add_theme_color_override("font_color", w_color)

	if board_canvas:
		var solved_board: Array[int] = []
		for v in team_boards.get(w_name, current_solution):
			solved_board.append(int(v))
		if solved_board.size() != 81:
			solved_board = current_solution.duplicate()
		board_canvas.puzzle = current_puzzle.duplicate()
		board_canvas.solution = solved_board
		board_canvas.winner_color = w_color
		board_canvas.show_solution = true
		board_canvas.queue_redraw()

	if next_btn:
		next_btn.text = "WEITER"
		next_btn.visible = true

	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Sudoku gelöst!",
		"message": "%s hat das Sudoku zuerst gelöst! Schau auf den Hauptbildschirm." % w_name
	})

func _on_close_round_pressed():
	if current_phase != GamePhase.PLAYING:
		return

	current_phase = GamePhase.SOLVED
	if close_round_btn:
		close_round_btn.visible = false
	if countdown_label:
		countdown_label.visible = false
	if next_btn:
		next_btn.text = "WEITER"
		next_btn.visible = true

	var best_correct: int = -1
	var best_wrong: int = 999
	var leading_teams: Array = []

	for team in teams_cache:
		var t_name: String = team.get("name", "")
		var board: Array = team_boards.get(t_name, [])
		var correct_cnt: int = 0
		var wrong_cnt: int = 0
		if board.size() == 81 and current_puzzle.size() == 81 and current_solution.size() == 81:
			for i in range(81):
				if current_puzzle[i] != 0:
					continue
				var val: int = int(board[i])
				if val == current_solution[i]:
					correct_cnt += 1
				elif val != 0:
					wrong_cnt += 1
		if correct_cnt > best_correct or (correct_cnt == best_correct and wrong_cnt < best_wrong):
			best_correct = correct_cnt
			best_wrong = wrong_cnt
			leading_teams = [team]
		elif correct_cnt == best_correct and wrong_cnt == best_wrong:
			leading_teams.append(team)

	if leading_teams.size() == 1 and best_correct > 0:
		winning_team = leading_teams[0]
		solved_custom_subtitle = ""
		AudioManager.play_sfx("confetti_pop")

		var w_name: String = winning_team.get("name", "Team")
		var w_color: Color = winning_team.get("color", Color(0.35, 1.0, 0.55, 1.0))

		if header_label:
			header_label.text = "RUNDE BEENDET! %s gewinnt (%d richtige Felder)!" % [w_name, best_correct]
			header_label.add_theme_color_override("font_color", w_color)

		if board_canvas:
			board_canvas.puzzle = current_puzzle.duplicate()
			board_canvas.solution = current_solution.duplicate()
			board_canvas.winner_color = w_color
			board_canvas.show_solution = true
			board_canvas.queue_redraw()

		NetworkManager.broadcast({
			"type": "state_change",
			"state": "waiting",
			"title": "Runde beendet!",
			"message": "Runde geschlossen! %s liegt vorn (%d richtige Felder). Schau auf den Hauptbildschirm." % [w_name, best_correct]
		})
	else:
		winning_team = {}
		AudioManager.play_sfx("settings_open")

		if best_correct > 0:
			solved_custom_subtitle = "Gleichstand mit je %d richtigen Feldern!" % best_correct
			if header_label:
				header_label.text = "RUNDE BEENDET! Gleichstand (%d richtige Felder)" % best_correct
		else:
			solved_custom_subtitle = "Kein Team konnte richtige Felder eintragen!"
			if header_label:
				header_label.text = "RUNDE BEENDET! Lösung angezeigt"

		if header_label:
			header_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3, 1.0))

		if board_canvas:
			board_canvas.puzzle = current_puzzle.duplicate()
			board_canvas.solution = current_solution.duplicate()
			board_canvas.winner_color = Color(1.0, 0.85, 0.3, 1.0)
			board_canvas.show_solution = true
			board_canvas.queue_redraw()

		NetworkManager.broadcast({
			"type": "state_change",
			"state": "waiting",
			"title": "Runde beendet!",
			"message": "Runde geschlossen! Schau auf den Hauptbildschirm für die Lösung."
		})

func _on_next_button_pressed():
	if current_phase != GamePhase.SOLVED:
		return
	_trigger_victory(winning_team)

func _trigger_victory(team_dict: Dictionary):
	current_phase = GamePhase.VICTORY

	var points: int = 2
	if not team_dict.is_empty() and NetworkManager.current_minigame_index != -1:
		if NetworkManager.current_selecting_team_color == team_dict.get("color"):
			points = 3

		NetworkManager.minigame_winners[NetworkManager.current_minigame_index] = {
			"color": team_dict.get("color"),
			"points": points,
			"selecting_color": NetworkManager.current_selecting_team_color
		}

		for p in team_dict.get("players", []):
			var pid := _get_player_id(p)
			if pid != -1 and NetworkManager.player_sessions.has(pid):
				NetworkManager.player_sessions[pid]["score"] += points

	if winner_overlay:
		winner_overlay.visible = true
		winner_overlay.setup_winner(team_dict, points, solved_custom_subtitle)

# ==============================================================================
# HELFER FUNKTIONEN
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
