extends CanvasLayer

@onready var overlay = $SettingsOverlay
@onready var gear_button = $SettingsButton if has_node("SettingsButton") else $MarginContainer/SettingsButton
@onready var close_button = $SettingsOverlay/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/CloseSettingsButton

@onready var music_mute_btn = $SettingsOverlay/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/MusicRow/MusicMuteButton
@onready var music_mute_icon: TextureRect = $SettingsOverlay/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/MusicRow/MusicMuteButton/IconRect
@onready var music_slider = $SettingsOverlay/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/MusicRow/MusicSlider

@onready var sfx_mute_btn = $SettingsOverlay/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/SFXRow/SFXMuteButton
@onready var sfx_mute_icon: TextureRect = $SettingsOverlay/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/SFXRow/SFXMuteButton/IconRect
@onready var sfx_slider = $SettingsOverlay/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/SFXRow/SFXSlider
@onready var show_qr_button = $SettingsOverlay/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ShowQRButton
@onready var manage_saves_button = get_node_or_null("SettingsOverlay/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ManageSavesButton")
@onready var main_menu_button = $SettingsOverlay/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/MainMenuButton
@onready var save_game_modal = get_node_or_null("SaveGameModal")

@onready var confirm_overlay = $ConfirmOverlay
@onready var confirm_message = $ConfirmOverlay/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ConfirmMessage
@onready var confirm_btn = $ConfirmOverlay/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/HBoxContainer/ConfirmButton
@onready var cancel_btn = $ConfirmOverlay/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/HBoxContainer/CancelButton

@onready var qr_overlay = $QROverlay
@onready var qr_instruction_label = $QROverlay/CenterContainer/VBoxContainer/InstructionLabel
@onready var qr_texture_rect = $QROverlay/CenterContainer/VBoxContainer/CenterBox/QRCodeRect
@onready var qr_players_title: Label = $QROverlay/CenterContainer/VBoxContainer/PlayersTitle
@onready var qr_players_scroll: ScrollContainer = $QROverlay/CenterContainer/VBoxContainer/PlayersPanel/Margin/PlayersScroll
@onready var qr_player_list_container: GridContainer = $QROverlay/CenterContainer/VBoxContainer/PlayersPanel/Margin/PlayersScroll/ListMargin/PlayerListContainer
@onready var close_qr_button = $QROverlay/CenterContainer/VBoxContainer/CloseQRButton
@onready var qr_http_request = $QRHTTPRequest

const FIXED_QR_PLAYERS_SCROLL_HEIGHT: float = 166.0

func hide_gear_button():
	gear_button.visible = false

func show_gear_button():
	gear_button.visible = true

func _update_gear_visibility():
	if not is_inside_tree():
		return
	var tree = get_tree()
	if tree == null:
		return
	var cur = tree.current_scene
	if cur != null and cur.name == "IntroSequence":
		hide_gear_button()
	else:
		show_gear_button()

func _ready():
	overlay.visible = false
	qr_overlay.visible = false
	
	# Connect buttons
	gear_button.pressed.connect(_on_gear_pressed)
	close_button.pressed.connect(_on_close_pressed)
	show_qr_button.pressed.connect(_on_show_qr_pressed)
	if manage_saves_button:
		manage_saves_button.pressed.connect(_on_manage_saves_pressed)
	close_qr_button.pressed.connect(_on_close_qr_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	
	confirm_overlay.visible = false
	confirm_btn.pressed.connect(_on_confirm_return_pressed)
	cancel_btn.pressed.connect(_on_cancel_confirm_pressed)
	
	music_mute_btn.pressed.connect(_on_music_mute_pressed)
	sfx_mute_btn.pressed.connect(_on_sfx_mute_pressed)
	
	music_slider.value_changed.connect(_on_music_slider_changed)
	sfx_slider.value_changed.connect(_on_sfx_slider_changed)
	
	_update_ui_state()
	_connect_buttons_sfx(self)
	
	get_tree().tree_changed.connect(_update_gear_visibility)
	_update_gear_visibility()

	if not NetworkManager.client_connected.is_connected(_on_qr_client_connected):
		NetworkManager.client_connected.connect(_on_qr_client_connected)
	if not NetworkManager.client_disconnected.is_connected(_on_qr_client_disconnected):
		NetworkManager.client_disconnected.connect(_on_qr_client_disconnected)

func _connect_buttons_sfx(node: Node):
	if node is BaseButton:
		node.pressed.connect(func(): AudioManager.play_sfx("button_press"))
	for child in node.get_children():
		_connect_buttons_sfx(child)

func _on_gear_pressed():
	overlay.visible = true
	confirm_overlay.visible = false
	
	var current_scene_name = ""
	if get_tree().current_scene:
		current_scene_name = get_tree().current_scene.name
	
	# Hide QR button on Main screen (Lobby)
	if current_scene_name == "Main":
		show_qr_button.hide()
	else:
		show_qr_button.show()
		
	# Zeige "Zurück zum Hauptmenü" auf dem MainBoard und während Minispielen
	if _can_show_main_menu_button():
		main_menu_button.show()
	else:
		main_menu_button.hide()
		
	if manage_saves_button:
		if current_scene_name == "GameSetup" or current_scene_name == "Main":
			manage_saves_button.hide()
		else:
			manage_saves_button.show()
		
	_update_ui_state()

func _is_in_minigame() -> bool:
	if not is_inside_tree():
		return false
	var cur = get_tree().current_scene
	if cur == null:
		return false
	var path = cur.scene_file_path
	if path.begins_with("res://scenes/minigames/"):
		return true
	if NetworkManager.current_minigame_index != -1:
		return true
	return false

func _can_show_main_menu_button() -> bool:
	var cur = get_tree().current_scene
	if cur == null:
		return false
	var cur_name = cur.name
	if cur_name == "StartMenu" or cur_name == "IntroSequence":
		return false
	if cur_name == "MainBoard" or _is_in_minigame():
		return true
	return false

func _on_manage_saves_pressed():
	overlay.visible = false
	if save_game_modal:
		save_game_modal.open()

func _on_main_menu_pressed():
	if _is_in_minigame():
		overlay.visible = false
		confirm_message.text = "Der Fortschritt dieses Minispiels wird gelöscht!\n\nMöchtest du wirklich zum Hauptmenü zurückkehren?"
		confirm_overlay.visible = true
	else:
		_execute_return_to_main_menu()

func _on_cancel_confirm_pressed():
	confirm_overlay.visible = false
	overlay.visible = true

func _on_confirm_return_pressed():
	confirm_overlay.visible = false
	overlay.visible = false
	
	# Minispiel sauber abbrechen (nur dekrementieren, falls das Spiel abgebrochen wurde und noch nicht gewertet ist)
	if NetworkManager.current_turn_number > 0 and NetworkManager.current_minigame_index != -1:
		if not NetworkManager.minigame_winners.has(NetworkManager.current_minigame_index):
			if not NetworkManager.is_replaying_minigame:
				NetworkManager.current_turn_number -= 1
	NetworkManager.is_replaying_minigame = false
	NetworkManager.current_minigame_index = -1
	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting"
	})
	
	_execute_return_to_main_menu()

func _execute_return_to_main_menu():
	overlay.visible = false
	confirm_overlay.visible = false
	AudioManager.stop_music()
	if SaveManager and NetworkManager.computed_teams.size() > 0:
		SaveManager.auto_save()
	get_tree().change_scene_to_file("res://scenes/StartMenu.tscn")

func _on_close_pressed():
	overlay.visible = false
	confirm_overlay.visible = false

func _on_music_mute_pressed():
	AudioManager.toggle_music_mute()
	_update_ui_state()

func _on_sfx_mute_pressed():
	AudioManager.toggle_sfx_mute()
	_update_ui_state()

func _on_music_slider_changed(value: float):
	AudioManager.set_music_volume(value)

func _on_sfx_slider_changed(value: float):
	AudioManager.set_sfx_volume(value)

var icon_speaker_on = preload("res://assets/ui/icons/icon_speaker_on.png")
var icon_speaker_muted = preload("res://assets/ui/icons/icon_speaker_muted.png")

func _update_ui_state():
	music_mute_btn.text = ""
	music_mute_btn.icon = null
	music_mute_icon.texture = icon_speaker_muted if AudioManager.music_muted else icon_speaker_on
	
	sfx_mute_btn.text = ""
	sfx_mute_btn.icon = null
	sfx_mute_icon.texture = icon_speaker_muted if AudioManager.sfx_muted else icon_speaker_on
	
	music_slider.set_value_no_signal(AudioManager.volume_music)
	sfx_slider.set_value_no_signal(AudioManager.volume_sfx)

func _on_show_qr_pressed():
	overlay.visible = false
	qr_overlay.visible = true
	_generate_qr_code()
	_update_qr_player_list()
	if qr_players_scroll:
		qr_players_scroll.scroll_vertical = 0

func _on_close_qr_pressed():
	qr_overlay.visible = false

func _on_qr_client_connected(_player_id, _player_name):
	if qr_overlay and qr_overlay.visible:
		call_deferred("_update_qr_player_list")

func _on_qr_client_disconnected(_player_id):
	if qr_overlay and qr_overlay.visible:
		call_deferred("_update_qr_player_list")

func _update_qr_player_list():
	if qr_player_list_container == null:
		return
	for child in qr_player_list_container.get_children():
		qr_player_list_container.remove_child(child)
		child.queue_free()

	var player_count: int = NetworkManager.player_sessions.size()
	if player_count == 0:
		if qr_players_title:
			qr_players_title.text = "Spieler:"
		qr_player_list_container.columns = 1
		var empty_lbl: Label = Label.new()
		empty_lbl.text = "Noch keine Spielenden angemeldet."
		empty_lbl.theme_type_variation = "H3"
		empty_lbl.modulate = Color(0.7, 0.75, 0.85, 0.75)
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_lbl.custom_minimum_size = Vector2(0, FIXED_QR_PLAYERS_SCROLL_HEIGHT - 8.0)
		qr_player_list_container.add_child(empty_lbl)
		return

	var sorted_ids: Array = NetworkManager.player_sessions.keys().duplicate()
	sorted_ids.sort_custom(func(a, b): return int(a) < int(b))

	var online_count: int = 0
	for sid in sorted_ids:
		var session_data: Dictionary = NetworkManager.player_sessions[sid]
		if bool(session_data.get("connected", false)):
			online_count += 1

	if qr_players_title:
		qr_players_title.text = "Spieler (%d / %d online):" % [online_count, player_count]

	qr_player_list_container.columns = 2

	var row_style: StyleBoxFlat = StyleBoxFlat.new()
	row_style.bg_color = Color(0.04, 0.05, 0.08, 0.55)
	row_style.set_corner_radius_all(6)
	row_style.content_margin_left = 14.0
	row_style.content_margin_top = 6.0
	row_style.content_margin_right = 12.0
	row_style.content_margin_bottom = 6.0
	row_style.anti_aliasing = false

	var online_dot_style: StyleBoxFlat = StyleBoxFlat.new()
	online_dot_style.bg_color = Color(0.22, 0.85, 0.42, 1.0)
	online_dot_style.set_corner_radius_all(6)
	online_dot_style.anti_aliasing = false

	var offline_dot_style: StyleBoxFlat = StyleBoxFlat.new()
	offline_dot_style.bg_color = Color(0.88, 0.32, 0.32, 1.0)
	offline_dot_style.set_corner_radius_all(6)
	offline_dot_style.anti_aliasing = false

	for idx in range(sorted_ids.size()):
		var player: Dictionary = NetworkManager.player_sessions[sorted_ids[idx]]
		var p_name: String = str(player.get("name", "Unbekannt"))
		var is_conn: bool = bool(player.get("connected", false))

		var row_panel: PanelContainer = PanelContainer.new()
		row_panel.custom_minimum_size = Vector2(0, 48)
		row_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_panel.add_theme_stylebox_override("panel", row_style)

		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)

		var idx_lbl: Label = Label.new()
		idx_lbl.text = "%d." % (idx + 1)
		idx_lbl.custom_minimum_size = Vector2(34, 0)
		idx_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		idx_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		idx_lbl.add_theme_font_size_override("font_size", 24)
		idx_lbl.add_theme_color_override("font_color", Color(0.95, 0.8, 0.35, 0.95))
		idx_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.96))
		idx_lbl.add_theme_constant_override("outline_size", 4)
		hbox.add_child(idx_lbl)

		var name_lbl: Label = Label.new()
		name_lbl.text = p_name
		if not is_conn:
			name_lbl.modulate = Color(0.75, 0.75, 0.75, 0.85)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_lbl.clip_text = true
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_lbl.add_theme_font_size_override("font_size", 26)
		name_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.96))
		name_lbl.add_theme_constant_override("outline_size", 6)
		hbox.add_child(name_lbl)

		var status_box: HBoxContainer = HBoxContainer.new()
		status_box.add_theme_constant_override("separation", 6)
		status_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		status_box.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var status_dot: PanelContainer = PanelContainer.new()
		status_dot.custom_minimum_size = Vector2(12, 12)
		status_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		status_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		status_dot.add_theme_stylebox_override("panel", online_dot_style if is_conn else offline_dot_style)
		status_box.add_child(status_dot)

		var status_lbl: Label = Label.new()
		status_lbl.text = "Online" if is_conn else "Offline"
		status_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		status_lbl.add_theme_font_size_override("font_size", 20)
		status_lbl.add_theme_color_override("font_color", Color(0.35, 0.92, 0.52, 1.0) if is_conn else Color(0.95, 0.45, 0.45, 1.0))
		status_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.96))
		status_lbl.add_theme_constant_override("outline_size", 4)
		status_box.add_child(status_lbl)

		hbox.add_child(status_box)
		row_panel.add_child(hbox)
		qr_player_list_container.add_child(row_panel)

	if player_count == 1:
		var empty_col_spacer: Control = Control.new()
		empty_col_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_col_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		qr_player_list_container.add_child(empty_col_spacer)

func _generate_qr_code():
	var ip = NetworkManager.get_local_ip(true)
	qr_instruction_label.text = "Scanne den QR Code!\nLokale IP: " + ip
	
	if not NetworkManager.qr_code_ready.is_connected(_on_qr_ready):
		NetworkManager.qr_code_ready.connect(_on_qr_ready)
		
	var tex = NetworkManager.get_or_request_qr_code(qr_http_request)
	if tex != null:
		qr_texture_rect.texture = tex

func _on_qr_ready(texture: ImageTexture):
	if is_instance_valid(qr_texture_rect):
		qr_texture_rect.texture = texture
