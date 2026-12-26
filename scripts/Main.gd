extends Control

@onready var http_request = $HTTPRequest
@onready var qr_texture_rect = $CenterContainer/VBoxContainer/CenterBox/QRCodeRect
@onready var instruction_label = $CenterContainer/VBoxContainer/InstructionLabel
@onready var players_title = get_node_or_null("CenterContainer/VBoxContainer/PlayersTitle")
@onready var players_scroll = get_node_or_null("CenterContainer/VBoxContainer/PlayersPanel/Margin/PlayersScroll")
@onready var player_list_container = $CenterContainer/VBoxContainer/PlayersPanel/Margin/PlayersScroll/ListMargin/PlayerListContainer
@onready var start_button = $CenterContainer/VBoxContainer/GameButton

const FIXED_PLAYERS_SCROLL_HEIGHT: float = 166.0

# Dies wäre später die echte gehostete Adresse, z.B. https://arcaders.vercel.app
const CONTROLLER_URL = "http://arcaders-controller.vercel.app/"

func _ready():
	AudioManager.play_music("intro")
	NetworkManager.current_game_state = "join"
	NetworkManager.game_locked = false
	NetworkManager.client_connected.connect(_on_player_connected)
	NetworkManager.client_disconnected.connect(_on_player_disconnected)
	start_button.pressed.connect(_on_start_game_pressed)
	# Button anfangs deaktivieren, bis min. 1 Spieler da ist
	start_button.disabled = NetworkManager.player_sessions.is_empty()
	_update_player_list_text()
	_generate_qr_code()
	_connect_buttons_sfx(self)
	
	var back_btn = get_node_or_null("PixelBackButton")
	if back_btn:
		back_btn.auto_return_to_main_board = false
		back_btn.back_requested.connect(func():
			var tree = get_tree()
			if tree:
				tree.change_scene_to_file("res://scenes/GameSetup.tscn")
		)

func _connect_buttons_sfx(node: Node):
	if node is Button:
		node.pressed.connect(func(): AudioManager.play_sfx("button_press"))
	for child in node.get_children():
		_connect_buttons_sfx(child)

func _update_player_list_text():
	# Alte UI Elemente entfernen
	for child in player_list_container.get_children():
		player_list_container.remove_child(child)
		child.queue_free()
		
	var player_count: int = NetworkManager.player_sessions.size()
	if player_count == 0:
		if players_title:
			players_title.text = "Beigetretene:"
		player_list_container.columns = 1
		var empty_lbl: Label = Label.new()
		empty_lbl.text = "Warte auf Spielende..."
		empty_lbl.theme_type_variation = "H3"
		empty_lbl.modulate = Color(0.7, 0.75, 0.85, 0.75)
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_lbl.custom_minimum_size = Vector2(0, FIXED_PLAYERS_SCROLL_HEIGHT - 8.0)
		player_list_container.add_child(empty_lbl)
		if players_scroll:
			players_scroll.scroll_vertical = 0
		start_button.disabled = true
		return
		
	player_list_container.columns = 2
	var sorted_ids: Array = NetworkManager.player_sessions.keys().duplicate()
	sorted_ids.sort_custom(func(a, b): return int(a) < int(b))

	var online_count: int = 0
	for sid in sorted_ids:
		var session_data: Dictionary = NetworkManager.player_sessions[sid]
		if bool(session_data.get("connected", false)):
			online_count += 1

	if players_title:
		players_title.text = "Beigetretene (%d / %d online):" % [online_count, player_count]
	
	var row_style: StyleBoxFlat = StyleBoxFlat.new()
	row_style.bg_color = Color(0.04, 0.05, 0.08, 0.55)
	row_style.set_corner_radius_all(6)
	row_style.content_margin_left = 14.0
	row_style.content_margin_top = 6.0
	row_style.content_margin_right = 10.0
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

	var has_players: bool = false
	for idx in range(sorted_ids.size()):
		has_players = true
		var pid: int = int(sorted_ids[idx])
		var player: Dictionary = NetworkManager.player_sessions[sorted_ids[idx]]
		var p_name: String = str(player.get("name", "Unbekannt"))
		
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
		
		var label: Label = Label.new()
		var is_conn: bool = bool(player.get("connected", false))
		label.text = p_name
		if not is_conn:
			label.modulate = Color(0.75, 0.75, 0.75, 0.85)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.add_theme_font_size_override("font_size", 26)
		label.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.96))
		label.add_theme_constant_override("outline_size", 6)
		hbox.add_child(label)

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
		
		var kick_btn: Button = Button.new()
		kick_btn.text = "X"
		
		var btn_normal: StyleBoxFlat = StyleBoxFlat.new()
		btn_normal.bg_color = Color(0.85, 0.22, 0.22, 1.0)
		btn_normal.border_width_left = 2
		btn_normal.border_width_top = 2
		btn_normal.border_width_right = 2
		btn_normal.border_width_bottom = 2
		btn_normal.border_color = Color(1.0, 0.45, 0.45, 0.9)
		btn_normal.corner_radius_top_left = 4
		btn_normal.corner_radius_top_right = 4
		btn_normal.corner_radius_bottom_right = 4
		btn_normal.corner_radius_bottom_left = 4
		btn_normal.content_margin_left = 2
		btn_normal.content_margin_top = 0
		btn_normal.content_margin_right = 0
		btn_normal.content_margin_bottom = 0
		btn_normal.expand_margin_left = 0
		btn_normal.expand_margin_top = 0
		btn_normal.expand_margin_right = 0
		btn_normal.expand_margin_bottom = 0

		var btn_hover: StyleBoxFlat = btn_normal.duplicate()
		btn_hover.bg_color = Color(1.0, 0.32, 0.32, 1.0)
		btn_hover.border_color = Color(1.0, 0.8, 0.8, 1.0)

		var btn_pressed: StyleBoxFlat = btn_normal.duplicate()
		btn_pressed.bg_color = Color(0.65, 0.15, 0.15, 1.0)
		btn_pressed.border_color = Color(0.8, 0.3, 0.3, 1.0)

		kick_btn.add_theme_stylebox_override("normal", btn_normal)
		kick_btn.add_theme_stylebox_override("hover", btn_hover)
		kick_btn.add_theme_stylebox_override("pressed", btn_pressed)
		kick_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		kick_btn.add_theme_color_override("font_color", Color.WHITE)
		kick_btn.add_theme_color_override("font_hover_color", Color.WHITE)
		kick_btn.add_theme_color_override("font_pressed_color", Color(0.9, 0.9, 0.9))
		kick_btn.add_theme_font_size_override("font_size", 18)
		kick_btn.custom_minimum_size = Vector2(30, 30)
		kick_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		kick_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		
		kick_btn.pressed.connect(func():
			AudioManager.play_sfx("button_press")
			NetworkManager.kick_player(pid)
		)
		hbox.add_child(kick_btn)
		
		row_panel.add_child(hbox)
		player_list_container.add_child(row_panel)
	
	if player_count == 1:
		var empty_col_spacer: Control = Control.new()
		empty_col_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_col_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		player_list_container.add_child(empty_col_spacer)
	
	start_button.disabled = not has_players

func _on_player_connected(player_id, player_name):
	_update_player_list_text()

func _on_player_disconnected(player_id):
	# Call deferred to ensure NetworkManager has removed the player from the dictionary first
	call_deferred("_update_player_list_text")

func _on_start_game_pressed():
	print("Lobby voll, wechsle zur Charakterauswahl...")
	var tree = get_tree()
	if tree:
		tree.change_scene_to_file("res://scenes/CharacterSelect.tscn")

func _generate_qr_code():
	var ip = NetworkManager.get_local_ip(true)
	instruction_label.text = "Scanne den QR Code!\nLokale IP: " + ip
	
	if not NetworkManager.qr_code_ready.is_connected(_on_qr_ready):
		NetworkManager.qr_code_ready.connect(_on_qr_ready)
		
	var tex = NetworkManager.get_or_request_qr_code(http_request)
	if tex != null:
		qr_texture_rect.texture = tex

func _on_qr_ready(texture: ImageTexture):
	if is_instance_valid(qr_texture_rect):
		qr_texture_rect.texture = texture
