extends Control

const TEST_SIZES: Array[int] = [10, 11, 12, 13, 14, 15, 16, 18, 20, 22, 24]
const OUTLINE_OPTIONS: Array[int] = [0, 2, 4, 6]

@onready var left_rows: VBoxContainer = $Margin/MainVBox/PanelsHBox/LeftPanel/Margin/VBox/Rows
@onready var right_rows: VBoxContainer = $Margin/MainVBox/PanelsHBox/RightPanel/Margin/VBox/Rows
@onready var left_header: Label = $Margin/MainVBox/PanelsHBox/LeftPanel/Margin/VBox/HeaderLabel
@onready var outline_bar: HBoxContainer = $Margin/MainVBox/ControlsHBox/OutlineBar
@onready var bg_toggle_btn: Button = $Margin/MainVBox/ControlsHBox/BtnToggleBg
@onready var bg_rect: ColorRect = $Background

var current_outline: int = 6
var bright_bg: bool = false
var left_labels: Array[Label] = []
var outline_buttons: Dictionary = {}

func _ready():
	if GlobalSettingsLayer:
		GlobalSettingsLayer.hide_gear_button()
	_build_outline_buttons()
	_build_sample_rows()
	if bg_toggle_btn:
		bg_toggle_btn.pressed.connect(_on_toggle_bg_pressed)
	_connect_buttons_sfx(self)
	_apply_outline(6)

func _build_outline_buttons():
	if not outline_bar:
		return
	for child in outline_bar.get_children():
		child.queue_free()
	outline_buttons.clear()

	for ol in OUTLINE_OPTIONS:
		var btn: Button = Button.new()
		btn.text = "Outline: %d px" % ol
		btn.custom_minimum_size = Vector2(148, 38)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.theme_type_variation = &"SmallPrimaryButton" if ol == current_outline else &"SmallButton"
		btn.pressed.connect(_apply_outline.bind(ol))
		outline_bar.add_child(btn)
		outline_buttons[ol] = btn

func _build_sample_rows():
	if not left_rows or not right_rows:
		return
	for c in left_rows.get_children():
		c.queue_free()
	for c2 in right_rows.get_children():
		c2.queue_free()
	left_labels.clear()

	for sz in TEST_SIZES:
		var sample_txt: String = "%d px: Pflanzt 1 Wald (+4 MC, +2 Pkt, 46 %%) | ÄÖÜ äöüß 0123456789" % sz
		var row_l: HBoxContainer = _make_row(sz, sample_txt, current_outline, true)
		var row_r: HBoxContainer = _make_row(sz, sample_txt, 0, false)
		left_rows.add_child(row_l)
		right_rows.add_child(row_r)

func _make_row(sz: int, sample_txt: String, ol_size: int, track_left: bool) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var tag: Label = Label.new()
	tag.text = "%2d px" % sz
	tag.custom_minimum_size = Vector2(68, 0)
	tag.add_theme_font_size_override("font_size", 18)
	tag.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25) if sz >= 14 else Color(1.0, 0.55, 0.45))
	tag.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.96))
	tag.add_theme_constant_override("outline_size", 4)
	row.add_child(tag)

	var lbl: Label = Label.new()
	lbl.text = sample_txt
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", sz)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.96))
	lbl.add_theme_constant_override("outline_size", ol_size)
	row.add_child(lbl)

	if track_left:
		left_labels.append(lbl)
	return row

func _apply_outline(ol: int):
	current_outline = ol
	if left_header:
		left_header.text = "MIT OUTLINE (%d px, Standard im Spiel ist 6 px)" % ol
	for lbl in left_labels:
		if is_instance_valid(lbl):
			lbl.add_theme_constant_override("outline_size", ol)
	for k in outline_buttons.keys():
		var b: Button = outline_buttons[k]
		if is_instance_valid(b):
			b.theme_type_variation = &"SmallPrimaryButton" if int(k) == ol else &"SmallButton"

func _on_toggle_bg_pressed():
	bright_bg = not bright_bg
	if bg_rect:
		bg_rect.color = Color(0.32, 0.36, 0.46, 1.0) if bright_bg else Color(0.08, 0.09, 0.14, 1.0)
	if bg_toggle_btn:
		bg_toggle_btn.text = "Hintergrund: Hell" if bright_bg else "Hintergrund: Dunkel"

func _connect_buttons_sfx(node: Node):
	if node is BaseButton:
		if not node.pressed.is_connected(_on_btn_sfx):
			node.pressed.connect(_on_btn_sfx)
	for child in node.get_children():
		_connect_buttons_sfx(child)

func _on_btn_sfx():
	AudioManager.play_sfx("button_press")
