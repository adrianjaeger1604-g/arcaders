extends Node2D

@onready var animation_player = $AnimationPlayer
@onready var camera = $Camera2D

@onready var skip_layer = $SkipLayer
@onready var skip_container = $SkipLayer/SkipContainer
@onready var skip_button = $SkipLayer/SkipContainer/SkipButton
@onready var skip_label = $SkipLayer/SkipContainer/SkipButton/HBox/SkipLabel
@onready var skip_chevron = $SkipLayer/SkipContainer/SkipButton/HBox/ChevronIcon
@onready var app_icon: TextureRect = get_node_or_null("IntroSky/LogoContainer/VBox/Center/IconFrame/AppIcon")

var _logo_tex_open: Texture2D = null
var _logo_tex_blink: Texture2D = null

const MEADOW_CHARACTER_LAYOUT: Array[Dictionary] = [
	# Hintere Wiesenreihe (komplett frei von Horizont-Büschen, Bäumen und Blumen)
	{"name": "Fenna", "pos": Vector2(288, 704), "face_left": false, "wave": 0, "arc": 105.0},
	{"name": "Finnja", "pos": Vector2(660, 704), "face_left": false, "wave": 2, "arc": 95.0},
	{"name": "Halank", "pos": Vector2(915, 704), "face_left": false, "wave": 1, "arc": 95.0},
	{"name": "Ida", "pos": Vector2(1248, 704), "face_left": true, "wave": 0, "arc": 95.0},
	{"name": "Joshua", "pos": Vector2(1575, 704), "face_left": true, "wave": 2, "arc": 100.0},
	{"name": "Leonie", "pos": Vector2(1805, 704), "face_left": true, "wave": 1, "arc": 120.0},
	# Mittlere Wiesenreihe (zwischen Blumen, Baum und vorderer Reihe)
	{"name": "Anna", "pos": Vector2(135, 808), "face_left": false, "wave": 1, "arc": 135.0},
	{"name": "Luca", "pos": Vector2(416, 808), "face_left": true, "wave": 0, "arc": 115.0},
	{"name": "Miles", "pos": Vector2(855, 832), "face_left": false, "wave": 1, "arc": 105.0},
	{"name": "Philippe", "pos": Vector2(1060, 832), "face_left": true, "wave": 2, "arc": 105.0},
	{"name": "Timo", "pos": Vector2(1355, 832), "face_left": false, "wave": 1, "arc": 115.0},
	{"name": "Yannick", "pos": Vector2(1555, 832), "face_left": true, "wave": 0, "arc": 125.0},
	# Vordere Bodenreihe rechts außen (frei neben Simon, unterhalb der rechten Blume)
	{"name": "Lia", "pos": Vector2(1795, 960), "face_left": true, "wave": 2, "arc": 145.0}
]
var meadow_characters: Array[Dictionary] = []

var shake_strength: float = 0.0
var shake_fade: float = 5.0
var rng = RandomNumberGenerator.new()

var skip_fade_tween: Tween
var is_mouse_hovering_skip: bool = false
var hide_timer: float = 0.0
const HIDE_TIMEOUT: float = 2.5
var is_skipped: bool = false

func _ready():
	rng.randomize()
	if GlobalSettingsLayer:
		GlobalSettingsLayer.hide_gear_button()
	# Startet intro_music bei 2:37 (157.0s)
	AudioManager.play_music("intro", 0.5, 157.0, 0.0)
	_logo_tex_open = _load_pixel_tex("res://assets/ui/intro/intro_logo_open.png")
	_logo_tex_blink = _load_pixel_tex("res://assets/ui/intro/intro_logo_blink.png")
	if app_icon:
		app_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		set_logo_blink(false)
	_spawn_meadow_characters()
	# Intro-Animation sofort starten
	animation_player.play("intro")
	
	# Skip UI Setup (initial transparent)
	if skip_button:
		skip_button.focus_mode = Control.FOCUS_NONE
	if skip_chevron and FileAccess.file_exists("res://assets/ui/shared/pixel_chevron_right.svg"):
		var svg_str = FileAccess.get_file_as_string("res://assets/ui/shared/pixel_chevron_right.svg")
		var img = Image.new()
		if img.load_svg_from_string(svg_str, 2.0) == OK:
			skip_chevron.texture = ImageTexture.create_from_image(img)
	skip_container.modulate.a = 0.0
	skip_button.pressed.connect(_on_skip_pressed)
	skip_button.mouse_entered.connect(_on_skip_mouse_entered)
	skip_button.mouse_exited.connect(_on_skip_mouse_exited)

func _load_pixel_tex(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var loaded: Resource = ResourceLoader.load(res_path)
		if loaded is Texture2D:
			return loaded
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img: Image = Image.new()
		if img.load(abs_path) == OK:
			return ImageTexture.create_from_image(img)
	return null

func set_logo_blink(is_blinking: bool):
	if not app_icon:
		return
	if is_blinking and _logo_tex_blink != null:
		app_icon.texture = _logo_tex_blink
	elif _logo_tex_open != null:
		app_icon.texture = _logo_tex_open

func _spawn_meadow_characters():
	meadow_characters.clear()
	var cedric_node: Node = get_node_or_null("Cedric")
	var insert_idx: int = cedric_node.get_index() if cedric_node != null else get_child_count()

	for spec in MEADOW_CHARACTER_LAYOUT:
		var ch_name: String = str(spec["name"])
		if get_node_or_null(ch_name) != null:
			continue
		var scene_path: String = "res://scenes/characters/" + ch_name + ".tscn"
		if not ResourceLoader.exists(scene_path):
			continue
		var ch_scene: PackedScene = load(scene_path)
		if ch_scene == null:
			continue
		var ch_inst: Node = ch_scene.instantiate()
		ch_inst.name = ch_name
		ch_inst.position = spec["pos"]
		ch_inst.z_index = 0
		if "is_in_cutscene" in ch_inst:
			ch_inst.is_in_cutscene = true
		if "cutscene_gravity_enabled" in ch_inst:
			ch_inst.cutscene_gravity_enabled = false
		if "mute_sfx" in ch_inst:
			ch_inst.mute_sfx = true

		add_child(ch_inst)
		move_child(ch_inst, insert_idx)
		insert_idx += 1

		if bool(spec["face_left"]):
			if ch_inst.has_method("face_left"):
				ch_inst.face_left()
		else:
			if ch_inst.has_method("face_right"):
				ch_inst.face_right()

		meadow_characters.append({
			"node": ch_inst,
			"wave": int(spec["wave"]),
			"arc": float(spec["arc"])
		})

func meadow_drink_wave(wave_idx: int):
	for entry in meadow_characters:
		if int(entry["wave"]) != wave_idx:
			continue
		var ch: Node = entry["node"]
		if is_instance_valid(ch) and ch.has_method("play_drink"):
			ch.play_drink(false)

func meadow_all_surprised():
	var pipe: Node = get_node_or_null("Pipe")
	var pipe_x: float = pipe.global_position.x if pipe != null else 949.0
	for entry in meadow_characters:
		var ch: Node = entry["node"]
		if not is_instance_valid(ch):
			continue
		if ch.global_position.x > pipe_x + 12.0:
			if ch.has_method("face_left"):
				ch.face_left()
		elif ch.global_position.x < pipe_x - 12.0:
			if ch.has_method("face_right"):
				ch.face_right()
		if ch.has_method("play_surprised"):
			ch.play_surprised()

func meadow_all_drink():
	for entry in meadow_characters:
		var ch: Node = entry["node"]
		if is_instance_valid(ch) and ch.has_method("play_drink"):
			ch.play_drink(false)

func meadow_all_jump_into_pipe():
	for entry in meadow_characters:
		var ch: Node = entry["node"]
		if is_instance_valid(ch) and ch.has_method("jump_into_pipe"):
			ch.jump_into_pipe("Pipe", float(entry["arc"]))

func meadow_all_enter_pipe():
	for entry in meadow_characters:
		var ch: Node = entry["node"]
		if is_instance_valid(ch) and ch.has_method("enter_pipe"):
			ch.enter_pipe()

func _input(event):
	if is_skipped:
		return
	if event is InputEventMouseMotion:
		_show_skip_prompt()
	elif event is InputEventKey and event.is_pressed():
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			_on_skip_pressed()

func _process(delta):
	if shake_strength > 0:
		shake_strength = lerpf(shake_strength, 0, shake_fade * delta)
		camera.offset = Vector2(rng.randf_range(-shake_strength, shake_strength), rng.randf_range(-shake_strength, shake_strength))
		
	if hide_timer > 0.0 and not is_mouse_hovering_skip:
		hide_timer -= delta
		if hide_timer <= 0.0:
			_hide_skip_prompt()

func _show_skip_prompt():
	hide_timer = HIDE_TIMEOUT
	if skip_fade_tween and skip_fade_tween.is_valid():
		skip_fade_tween.kill()
	skip_fade_tween = create_tween()
	skip_fade_tween.tween_property(skip_container, "modulate:a", 1.0, 0.25).set_trans(Tween.TRANS_SINE)

func _hide_skip_prompt():
	if is_mouse_hovering_skip or is_skipped:
		return
	if skip_fade_tween and skip_fade_tween.is_valid():
		skip_fade_tween.kill()
	skip_fade_tween = create_tween()
	skip_fade_tween.tween_property(skip_container, "modulate:a", 0.0, 0.5).set_trans(Tween.TRANS_SINE)

func _on_skip_mouse_entered():
	is_mouse_hovering_skip = true
	if skip_label:
		skip_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.3, 1.0))
	if skip_chevron:
		skip_chevron.modulate = Color(1.0, 0.9, 0.3, 1.0)
	_show_skip_prompt()

func _on_skip_mouse_exited():
	is_mouse_hovering_skip = false
	if skip_label:
		skip_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.9))
	if skip_chevron:
		skip_chevron.modulate = Color(1.0, 1.0, 1.0, 1.0)
	hide_timer = HIDE_TIMEOUT

func _on_skip_pressed():
	if is_skipped:
		return
	is_skipped = true
	AudioManager.play_sfx("button_press")
	get_tree().change_scene_to_file("res://scenes/StartMenu.tscn")

func shake_camera(strength: float = 20.0):
	shake_strength = strength
	AudioManager.play_sfx("camera_shake")

func _on_animation_player_animation_finished(anim_name):
	# Wenn die intro-Animation fertig ist (oder eine andere), machen wir weiter
	if anim_name == "intro" and not is_skipped:
		is_skipped = true
		print("Intro beendet - wechsle zum Hauptmenü!")
		get_tree().change_scene_to_file("res://scenes/StartMenu.tscn")
