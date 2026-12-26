extends Control

@onready var minigames_option: OptionButton = $CenterContainer/VBox/SettingsPanel/MarginContainer/SettingsList/MinigamesRow/MinigamesOption
@onready var quiz_row: HBoxContainer = $CenterContainer/VBox/SettingsPanel/MarginContainer/SettingsList/QuizRow
@onready var quiz_option: OptionButton = $CenterContainer/VBox/SettingsPanel/MarginContainer/SettingsList/QuizRow/QuizOption
@onready var quiz_hint_label: Label = $CenterContainer/VBox/SettingsPanel/MarginContainer/SettingsList/QuizRow/QuizHintLabel

@onready var btn_mode_quiz: Button = $CenterContainer/VBox/SettingsPanel/MarginContainer/SettingsList/TeamModeRow/ToggleContainer/BtnQuizRanking
@onready var btn_mode_manual: Button = $CenterContainer/VBox/SettingsPanel/MarginContainer/SettingsList/TeamModeRow/ToggleContainer/BtnManual
@onready var team_mode_desc: Label = $CenterContainer/VBox/SettingsPanel/MarginContainer/SettingsList/TeamModeDesc

@onready var btn_anon_off: Button = $CenterContainer/VBox/SettingsPanel/MarginContainer/SettingsList/QuizAnonRow/ToggleContainer/BtnAnonOff
@onready var btn_anon_on: Button = $CenterContainer/VBox/SettingsPanel/MarginContainer/SettingsList/QuizAnonRow/ToggleContainer/BtnAnonOn
@onready var quiz_anon_desc: Label = $CenterContainer/VBox/SettingsPanel/MarginContainer/SettingsList/QuizAnonDesc

@onready var load_button: Button = $CenterContainer/VBox/ButtonsRow/LoadGameButton
@onready var create_button: Button = $CenterContainer/VBox/ButtonsRow/CreateGameButton
@onready var back_button: PixelBackButton = $PixelBackButton
@onready var save_modal = $SaveGameModal

var is_manual_teams: bool = false
var is_anon_quiz: bool = false

var _option_disabled: StyleBoxFlat

func _ready():
	if GlobalSettingsLayer:
		GlobalSettingsLayer.show_gear_button()
		
	AudioManager.play_music("intro")
	
	back_button.auto_return_to_main_board = false
	back_button.back_requested.connect(_on_back_pressed)
	
	_build_styles()
	minigames_option.get_popup().add_theme_font_size_override("font_size", 24)
	quiz_option.get_popup().add_theme_font_size_override("font_size", 24)
	
	# Initialisiere Minigames Option (Standard: 20)
	var found_mg: bool = false
	for i in range(minigames_option.item_count):
		if minigames_option.get_item_id(i) == NetworkManager.minigames_count:
			minigames_option.select(i)
			found_mg = true
			break
	if not found_mg and minigames_option.item_count > 0:
		minigames_option.select(minigames_option.item_count - 1)
		NetworkManager.minigames_count = minigames_option.get_selected_id()
			
	# Initialisiere Quiz Option (Standard: 5)
	for i in range(quiz_option.item_count):
		if quiz_option.get_item_id(i) == NetworkManager.quiz_questions_count:
			quiz_option.select(i)
			break
			
	is_manual_teams = (NetworkManager.team_assignment_mode == "manual")
	is_anon_quiz = NetworkManager.quiz_anonymous_answers
	
	btn_mode_quiz.pressed.connect(func(): _set_team_mode(false))
	btn_mode_manual.pressed.connect(func(): _set_team_mode(true))
	btn_mode_quiz.mouse_entered.connect(func(): _sync_mode_button_content(btn_mode_quiz, not is_manual_teams, true))
	btn_mode_quiz.mouse_exited.connect(func(): _sync_mode_button_content(btn_mode_quiz, not is_manual_teams, false))
	btn_mode_manual.mouse_entered.connect(func(): _sync_mode_button_content(btn_mode_manual, is_manual_teams, true))
	btn_mode_manual.mouse_exited.connect(func(): _sync_mode_button_content(btn_mode_manual, is_manual_teams, false))
	btn_anon_off.pressed.connect(func(): _set_anon_mode(false))
	btn_anon_on.pressed.connect(func(): _set_anon_mode(true))
	create_button.pressed.connect(_on_create_pressed)
	load_button.pressed.connect(_on_load_pressed)
	
	_update_team_mode_ui()
	_update_anon_mode_ui()
	_connect_buttons_sfx(self)

func _on_load_pressed():
	AudioManager.play_sfx("button_press")
	save_modal.open()

func _connect_buttons_sfx(node: Node):
	if node is Button:
		node.pressed.connect(func(): AudioManager.play_sfx("button_press"))
	for child in node.get_children():
		_connect_buttons_sfx(child)

func _create_flat_style(bg: Color, border: Color, b_width: int = 4, corner: int = 4) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_width_left = b_width
	s.border_width_top = b_width
	s.border_width_right = b_width
	s.border_width_bottom = b_width
	s.border_color = border
	s.corner_radius_top_left = corner
	s.corner_radius_top_right = corner
	s.corner_radius_bottom_right = corner
	s.corner_radius_bottom_left = corner
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	# Explizit KEINE expand_margins, damit die Buttons beim Hovern nicht wachsen!
	s.expand_margin_left = 0
	s.expand_margin_top = 0
	s.expand_margin_right = 0
	s.expand_margin_bottom = 0
	s.anti_aliasing = false
	return s

func _build_styles():
	# OptionButton Disabled Style ohne expand_margin
	_option_disabled = _create_flat_style(Color(0.32, 0.33, 0.38, 0.8), Color(0.48, 0.50, 0.58, 0.8), 2, 4)
	_option_disabled.content_margin_left = 12
	_option_disabled.content_margin_right = 12
	_option_disabled.content_margin_top = 6
	_option_disabled.content_margin_bottom = 6
	quiz_option.add_theme_stylebox_override("disabled", _option_disabled)

func _apply_button_styles(btn: Button, is_active: bool):
	btn.theme_type_variation = &"SmallPrimaryButton" if is_active else &"SmallButton"

func _sync_mode_button_content(btn: Button, is_active: bool, is_hovered: bool = false):
	var col: Color = Color(1.0, 0.921569, 0.682353, 1.0) if is_hovered else (Color(1.0, 1.0, 1.0, 1.0) if is_active else Color(0.88, 0.91, 0.98, 1.0))
	var icon_node: TextureRect = btn.get_node_or_null("Content/Icon")
	var label_node: Label = btn.get_node_or_null("Content/Label")
	if icon_node:
		icon_node.modulate = col
	if label_node:
		label_node.add_theme_color_override("font_color", col)

func _set_team_mode(manual: bool):
	if is_manual_teams != manual:
		is_manual_teams = manual
		_update_team_mode_ui()

func _set_anon_mode(enabled: bool):
	if is_anon_quiz != enabled:
		is_anon_quiz = enabled
		_update_anon_mode_ui()

func _update_anon_mode_ui():
	_apply_button_styles(btn_anon_off, not is_anon_quiz)
	_apply_button_styles(btn_anon_on, is_anon_quiz)
	if is_anon_quiz:
		quiz_anon_desc.text = "An: Antworten werden beim Aufdecken ohne Spielernamen und in zufälliger Reihenfolge angezeigt."
	else:
		quiz_anon_desc.text = "Aus: Spielernamen und Charaktere sind beim Aufdecken der Antworten sichtbar."

func _update_team_mode_ui():
	_apply_button_styles(btn_mode_quiz, not is_manual_teams)
	_apply_button_styles(btn_mode_manual, is_manual_teams)
	_sync_mode_button_content(btn_mode_quiz, not is_manual_teams, btn_mode_quiz.is_hovered())
	_sync_mode_button_content(btn_mode_manual, is_manual_teams, btn_mode_manual.is_hovered())

	if is_manual_teams:
		team_mode_desc.text = "Manuelle Teams: Teams werden vorab manuell festgelegt. Das Qualifikationsquiz vergibt Bonuspunkte (+3, +2, +1) an die Teams."
		team_mode_desc.modulate = Color(1.0, 0.85, 0.4, 1.0)
	else:
		team_mode_desc.text = "Ranking: Teams werden automatisch anhand der Punkte im Qualifikationsquiz gebildet."
		team_mode_desc.modulate = Color(1.0, 0.85, 0.4, 1.0)
		
	# Quiz-Option ist in beiden Modi aktiv, da in beiden das Qualifikationsquiz gespielt wird
	quiz_option.disabled = false
	quiz_option.modulate = Color(1.0, 1.0, 1.0, 1.0)
	quiz_hint_label.visible = false

func _on_back_pressed():
	var tree = get_tree()
	if tree:
		tree.change_scene_to_file("res://scenes/StartMenu.tscn")

func _on_create_pressed():
	# 1. Vollstaendiger Reset fuer ein neues Spiel (loescht alte Sessions, Teams, Runden)
	NetworkManager.reset_for_new_game()
	
	# 2. Speichere die neu gewaehlten Einstellungen im NetworkManager
	NetworkManager.quiz_questions_count = quiz_option.get_selected_id()
	NetworkManager.minigames_count = minigames_option.get_selected_id()
	NetworkManager.team_assignment_mode = "manual" if is_manual_teams else "quiz_ranking"
	NetworkManager.quiz_anonymous_answers = is_anon_quiz
	
	print("Neues Spiel erstellt mit Optionen:")
	print("- Minispiel Felder: ", NetworkManager.minigames_count)
	print("- Teamerstellung: ", NetworkManager.team_assignment_mode)
	print("- Quiz Fragen: ", NetworkManager.quiz_questions_count)
	print("- Quiz Anonym: ", NetworkManager.quiz_anonymous_answers)
		
	# Weiter zur frischen Anmeldung / QR-Code Lobby
	get_tree().change_scene_to_file("res://scenes/Main.tscn")
