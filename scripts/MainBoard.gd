extends Control

@onready var grid = $VBoxContainer/CenterContainer/MinigameGrid
@onready var score_container = get_node_or_null("VBoxContainer/ScoreContainer")

# Optional QR / Event references (fallback with get_node_or_null)
@onready var show_qr_button = get_node_or_null("ShowQRButton")
@onready var qr_overlay = get_node_or_null("QROverlay")
@onready var qr_instruction_label = get_node_or_null("QROverlay/CenterContainer/VBoxContainer/InstructionLabel")
@onready var qr_texture_rect = get_node_or_null("QROverlay/CenterContainer/VBoxContainer/CenterBox/QRCodeRect")
@onready var close_qr_button = get_node_or_null("QROverlay/CenterContainer/VBoxContainer/CloseQRButton")
@onready var qr_http_request = get_node_or_null("QRHTTPRequest")

@onready var event_overlay = get_node_or_null("EventOverlay")
@onready var event_label = get_node_or_null("EventOverlay/CenterContainer/MessageLabel")

# Overlay für die Wiederholungs-Bestätigung bereits gespielter Minispiele
@onready var repeat_confirm_overlay = get_node_or_null("RepeatConfirmOverlay")
@onready var repeat_confirm_message = get_node_or_null("RepeatConfirmOverlay/PanelContainer/MarginContainer/VBox/MessageLabel")
@onready var btn_confirm_repeat = get_node_or_null("RepeatConfirmOverlay/PanelContainer/MarginContainer/VBox/HBox/BtnConfirmRepeat")
@onready var btn_cancel_repeat = get_node_or_null("RepeatConfirmOverlay/PanelContainer/MarginContainer/VBox/HBox/BtnCancelRepeat")

var card_scene = preload("res://scenes/ui/MinigameCard.tscn")
var pipe_scene = preload("res://scenes/Pipe.tscn")
var spawned_characters: Array = []
var is_transitioning: bool = false
var _pending_repeat_index: int = -1
var is_finale_running: bool = false
var team_score_badges: Dictionary = {}
var team_characters: Dictionary = {}
var finale_fx_layer: FinaleFxLayer = null
var finale_confetti_timer: Timer = null

class FinaleFxLayer extends Control:
	var explosion_particles: Array[Dictionary] = []
	var flash_rings: Array[Dictionary] = []
	var confetti_particles: Array[Dictionary] = []

	func _process(delta: float):
		var dirty: bool = false

		if not flash_rings.is_empty():
			dirty = true
			var next_rings: Array[Dictionary] = []
			for ring in flash_rings:
				ring["age"] = float(ring["age"]) + delta
				if float(ring["age"]) < float(ring["life"]):
					next_rings.append(ring)
			flash_rings = next_rings

		if not explosion_particles.is_empty():
			dirty = true
			var next_exp: Array[Dictionary] = []
			for pt in explosion_particles:
				pt["age"] = float(pt["age"]) + delta
				if float(pt["age"]) >= float(pt["life"]):
					continue
				var vel: Vector2 = pt["vel"]
				vel.y += 560.0 * delta
				vel *= pow(0.92, delta * 60.0)
				pt["vel"] = vel
				pt["pos"] = Vector2(pt["pos"]) + vel * delta
				pt["rot"] = float(pt["rot"]) + float(pt["vrot"]) * delta
				next_exp.append(pt)
			explosion_particles = next_exp

		if not confetti_particles.is_empty():
			dirty = true
			var next_conf: Array[Dictionary] = []
			for cf in confetti_particles:
				cf["age"] = float(cf["age"]) + delta
				var pos: Vector2 = cf["pos"]
				if float(cf["age"]) >= float(cf["life"]) or pos.y > 1160.0:
					continue
				var vel: Vector2 = cf["vel"]
				vel.y += 380.0 * delta
				vel.x *= pow(0.985, delta * 60.0)
				vel.y = minf(vel.y, 440.0)
				var flutter: float = sin(float(cf["age"]) * float(cf["freq"]) + float(cf["phase"])) * float(cf["amp"])
				pos.x += (vel.x + flutter) * delta
				pos.y += vel.y * delta
				cf["vel"] = vel
				cf["pos"] = pos
				cf["rot"] = float(cf["rot"]) + float(cf["vrot"]) * delta
				next_conf.append(cf)
			confetti_particles = next_conf

		if dirty:
			queue_redraw()

	func _draw():
		for ring in flash_rings:
			var t: float = clampf(float(ring["age"]) / maxf(0.01, float(ring["life"])), 0.0, 1.0)
			var r: float = lerpf(10.0, float(ring["max_r"]), t)
			var alpha: float = (1.0 - t) * 0.9
			var col: Color = ring["color"]
			draw_circle(ring["pos"], r * 0.55, Color(1.0, 0.95, 0.72, alpha * 0.55))
			draw_arc(ring["pos"], r, 0.0, TAU, 24, Color(col.r, col.g, col.b, alpha), maxf(2.0, (1.0 - t) * 10.0))

		for pt in explosion_particles:
			var t: float = clampf(float(pt["age"]) / maxf(0.01, float(pt["life"])), 0.0, 1.0)
			var alpha: float = 1.0 - pow(t, 1.4)
			var sz: float = float(pt["size"]) * lerpf(1.0, 0.35, t)
			var col: Color = pt["color"]
			col.a = alpha
			draw_set_transform(pt["pos"], float(pt["rot"]), Vector2.ONE)
			draw_rect(Rect2(-sz * 0.5, -sz * 0.5, sz, sz), col, true)
			draw_rect(Rect2(-sz * 0.5, -sz * 0.5, sz, sz), Color(0.04, 0.04, 0.06, alpha * 0.7), false, 1.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		for cf in confetti_particles:
			var t: float = clampf(float(cf["age"]) / maxf(0.01, float(cf["life"])), 0.0, 1.0)
			var alpha: float = 1.0 if t < 0.8 else clampf((1.0 - t) / 0.2, 0.0, 1.0)
			var col: Color = cf["color"]
			col.a = alpha
			var w: float = float(cf["w"])
			var h: float = float(cf["h"])
			draw_set_transform(cf["pos"], float(cf["rot"]), Vector2(1.0, 0.65 + 0.35 * cos(float(cf["age"]) * 9.0)))
			draw_rect(Rect2(-w * 0.5, -h * 0.5, w, h), col, true)
			draw_rect(Rect2(-w * 0.5, -h * 0.5, w, h), Color(0.04, 0.04, 0.06, alpha * 0.45), false, 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func spawn_explosion(origin: Vector2, team_color: Color):
		flash_rings.append({
			"pos": origin,
			"age": 0.0,
			"life": 0.38,
			"max_r": 96.0,
			"color": Color(1.0, 0.72, 0.24)
		})
		var palette: Array[Color] = [
			team_color,
			Color(1.0, 0.55, 0.14),
			Color(1.0, 0.88, 0.32),
			Color(0.98, 0.28, 0.22),
			Color(0.24, 0.24, 0.28)
		]
		for i in range(26):
			var ang: float = randf_range(0.0, TAU)
			var spd: float = randf_range(160.0, 560.0)
			explosion_particles.append({
				"pos": origin + Vector2(randf_range(-18.0, 18.0), randf_range(-10.0, 10.0)),
				"vel": Vector2(cos(ang), sin(ang)) * spd + Vector2(0.0, -90.0),
				"size": randf_range(8.0, 18.0),
				"color": palette[i % palette.size()],
				"rot": randf_range(0.0, TAU),
				"vrot": randf_range(-12.0, 12.0),
				"age": 0.0,
				"life": randf_range(0.55, 0.95)
			})
		queue_redraw()

	func fire_confetti_volley(accent_color: Color):
		var palette: Array[Color] = [
			accent_color,
			Color(1.0, 0.86, 0.22),
			Color(0.25, 0.85, 1.0),
			Color(1.0, 0.36, 0.45),
			Color(0.42, 0.94, 0.48),
			Color(0.88, 0.45, 1.0),
			Color(1.0, 1.0, 1.0)
		]
		# Linke und rechte Bodenkanone
		for side_idx in range(2):
			var origin: Vector2 = Vector2(90.0, 900.0) if side_idx == 0 else Vector2(1830.0, 900.0)
			for i in range(30):
				var base_ang: float = -PI * 0.28 if side_idx == 0 else -PI * 0.72
				var ang: float = base_ang + randf_range(-0.38, 0.38)
				var spd: float = randf_range(580.0, 1020.0)
				confetti_particles.append({
					"pos": origin,
					"vel": Vector2(cos(ang), sin(ang)) * spd,
					"w": randf_range(10.0, 16.0),
					"h": randf_range(6.0, 10.0),
					"color": palette[i % palette.size()],
					"rot": randf_range(0.0, TAU),
					"vrot": randf_range(-10.0, 10.0),
					"amp": randf_range(24.0, 58.0),
					"freq": randf_range(3.0, 6.5),
					"phase": randf_range(0.0, TAU),
					"age": 0.0,
					"life": randf_range(3.0, 4.4)
				})
		# Zusaetzlicher Regen von oben
		for j in range(26):
			confetti_particles.append({
				"pos": Vector2(randf_range(280.0, 1640.0), randf_range(-60.0, -10.0)),
				"vel": Vector2(randf_range(-65.0, 65.0), randf_range(80.0, 210.0)),
				"w": randf_range(10.0, 16.0),
				"h": randf_range(6.0, 10.0),
				"color": palette[j % palette.size()],
				"rot": randf_range(0.0, TAU),
				"vrot": randf_range(-9.0, 9.0),
				"amp": randf_range(28.0, 62.0),
				"freq": randf_range(2.5, 5.5),
				"phase": randf_range(0.0, TAU),
				"age": 0.0,
				"life": randf_range(3.6, 5.0)
			})
		queue_redraw()

var team_colors = [
	Color(0.95, 0.35, 0.35, 1), # Rot
	Color(0.35, 0.65, 1.0, 1), # Blau
	Color(0.35, 0.85, 0.45, 1), # Gruen
	Color(1.0, 0.9, 0.3, 1), # Gelb
	Color(0.75, 0.45, 0.95, 1), # Lila
	Color(1.0, 0.6, 0.25, 1)  # Orange
]

func _ready():
	AudioManager.play_random_mainboard_music()
	NetworkManager.is_replaying_minigame = false
	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "SPIELBRETT",
		"message": "Das Spielbrett ist bereit! Bitte auf den Hauptbildschirm schauen."
	})
	NetworkManager.sync_team_colors_to_players()
	if repeat_confirm_overlay:
		repeat_confirm_overlay.visible = false
	if btn_confirm_repeat:
		btn_confirm_repeat.pressed.connect(_on_confirm_repeat_pressed)
	if btn_cancel_repeat:
		btn_cancel_repeat.pressed.connect(_on_cancel_repeat_pressed)
	
	if NetworkManager.current_turn_number < NetworkManager.minigame_winners.size():
		NetworkManager.current_turn_number = NetworkManager.minigame_winners.size()
	var board_complete: bool = _is_board_complete()
	var had_last_card_slam: bool = (NetworkManager.current_minigame_index != -1)

	_populate_grid()
	_spawn_players()
	_update_score_bar()
	
	# QR Signalkopplung
	var btn_show_qr = show_qr_button if show_qr_button else find_child("ShowQRButton", true, false)
	var btn_close_qr = close_qr_button if close_qr_button else find_child("CloseQRButton", true, false)
	var http_qr = qr_http_request if qr_http_request else find_child("QRHTTPRequest", true, false)
	
	if btn_show_qr:
		btn_show_qr.pressed.connect(_on_show_qr_button_pressed)
	if btn_close_qr:
		btn_close_qr.pressed.connect(_on_close_qr_button_pressed)

	if had_last_card_slam:
		SaveManager.auto_save()
		_show_save_toast()

	if board_complete:
		is_finale_running = true
		is_transitioning = true
		NetworkManager.current_minigame_index = -1
		_connect_buttons_sfx(self)
		_start_board_finale(had_last_card_slam)
		return
	
	# Zeige das "Team ... ist dran!" Popup zum Rundenstart (nach dem Slam)
	if NetworkManager.computed_teams.size() > 0:
		var active_index = NetworkManager.current_turn_number % NetworkManager.computed_teams.size()
		var active_team = NetworkManager.computed_teams[active_index]
		
		# Wenn gerade ein Spiel beendet wurde, zögern wir das Runden-Popup um 1.6s raus, damit der Slam zuerst kommt!
		if had_last_card_slam:
			var turn_timer = get_tree().create_timer(1.6)
			turn_timer.timeout.connect(func(): 
				show_event_popup(active_team["name"] + " ist dran!", active_team["color"])
				if active_team.has("players"):
					for p in active_team["players"]:
						if p.has("character"):
							AudioManager.play_character_sfx(p["character"], "turn")
			)
		else:
			show_event_popup(active_team["name"] + " ist dran!", active_team["color"])
			if active_team.has("players"):
				for p in active_team["players"]:
					if p.has("character"):
						AudioManager.play_character_sfx(p["character"], "turn")
			
	# Jetzt können wir den minigame_index zurücksetzen, damit die Animation nicht bei Overlay-Updates neu triggert
	NetworkManager.current_minigame_index = -1
	_connect_buttons_sfx(self)

func _show_save_toast():
	var toast = Label.new()
	toast.text = "SPIELSTAND GESPEICHERT"
	toast.add_theme_font_size_override("font_size", 24)
	toast.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68, 1.0))
	toast.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1.0))
	toast.add_theme_constant_override("outline_size", 6)
	toast.position = Vector2(1920 - 420, 82)
	toast.z_index = 15
	toast.modulate.a = 0.0
	add_child(toast)
	
	var tw = create_tween()
	tw.tween_property(toast, "modulate:a", 1.0, 0.3)
	tw.tween_interval(1.8)
	tw.tween_property(toast, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func(): toast.queue_free())

func _connect_buttons_sfx(node: Node):
	if node is Button or node is TextureButton:
		node.pressed.connect(func(): AudioManager.play_sfx("button_press"))
	for child in node.get_children():
		_connect_buttons_sfx(child)
	
func _populate_grid():
	var total_minigames = NetworkManager.minigames_count
	
	# Passende Spaltenanzahl ermitteln
	if total_minigames == 12 or total_minigames == 16:
		grid.columns = 4
	elif total_minigames == 20:
		grid.columns = 5
	else: # Default 24
		grid.columns = 6
	
	for i in range(total_minigames):
		var card = card_scene.instantiate()
		
		# Robustes Befüllen des Labels auf der Karte mit Fallback
		var card_label = card.get_node_or_null("BackgroundPanel/Label")
		if not card_label:
			card_label = card.find_child("Label", true, false)
		if card_label:
			card_label.text = str(i + 1)
		
		# We need to know which minigame this is to load the thumbnail.
		var scene_path = ""
		if i < NetworkManager.board_layout.size():
			scene_path = NetworkManager.board_layout[i]
		
		# Look for thumbnail named after the scene
		var scene_file = scene_path.get_file().get_basename() # z.B. "Minigame10Sec" or "PlaceholderMinigame"
		
		var thumb_tex = null
		if "10Sec" in scene_file:
			thumb_tex = _get_thumbnail_safe("res://assets/minigames/10sec/10sec_thumbnail.png")
		elif "CookieClickers" in scene_file or "TipFast" in scene_file or "CookieClicker" in scene_file:
			thumb_tex = _get_thumbnail_safe("res://assets/minigames/cookie_clickers/cookie_clickers_thumbnail.png")
			if not thumb_tex:
				thumb_tex = _get_thumbnail_safe("res://assets/minigames/tip_fast/tip_fast_thumbnail.png")
		elif "FireEmblem" in scene_file:
			thumb_tex = _get_thumbnail_safe("res://assets/minigames/fire_emblem/fire_emblem_thumbnail.png")
		elif "IceClimbers" in scene_file:
			thumb_tex = _get_thumbnail_safe("res://assets/minigames/ice_climbers/ice_climbers_thumbnail.png")
		elif "Hexagon" in scene_file:
			thumb_tex = _get_thumbnail_safe("res://assets/minigames/hexagon/hexagon_thumbnail.png")
			if not thumb_tex:
				thumb_tex = _get_thumbnail_safe("res://assets/minigames/hexagon/hexagon_thumbnail.jpg")
		elif "BetBuddyExtreme" in scene_file or "BetBuddy" in scene_file:
			thumb_tex = _get_thumbnail_safe("res://assets/minigames/bet_buddy_extreme/bet_buddy_extreme_thumbnail.png")
		elif "Schmierig" in scene_file:
			thumb_tex = _get_thumbnail_safe("res://assets/minigames/schmierig/schmierig_thumbnail.png")
			if not thumb_tex:
				thumb_tex = _get_thumbnail_safe("res://assets/minigames/schmierig/schmierig_thumbnail.jpg")
			if not thumb_tex:
				thumb_tex = _get_thumbnail_safe("res://assets/minigames/bet_buddy_extreme/bet_buddy_extreme_thumbnail.jpg")
		elif "Brainrod" in scene_file:
			thumb_tex = _get_thumbnail_safe("res://assets/minigames/brainrod/brainrod_thumbnail.png")
			if not thumb_tex:
				thumb_tex = _get_thumbnail_safe("res://assets/minigames/brainrod/brainrod_thumbnail.jpg")
		elif "Anagramm" in scene_file:
			thumb_tex = _get_thumbnail_safe("res://assets/minigames/anagramm/anagramm_thumbnail.png")
			if not thumb_tex:
				thumb_tex = _get_thumbnail_safe("res://assets/minigames/anagramm/anagramm_thumbnail.jpg")
		elif "SizeItUp" in scene_file:
			thumb_tex = _get_thumbnail_safe("res://assets/minigames/size_it_up/size_it_up_thumbnail.png")
			if not thumb_tex:
				thumb_tex = _get_thumbnail_safe("res://assets/minigames/size_it_up/size_it_up_thumbnail.jpg")
		elif "Sudoku" in scene_file:
			thumb_tex = _get_thumbnail_safe("res://assets/minigames/sudoku/sudoku_thumbnail.png")
			if not thumb_tex:
				thumb_tex = _get_thumbnail_safe("res://assets/minigames/sudoku/sudoku_thumbnail.jpg")
		elif "Wanted" in scene_file:
			thumb_tex = _get_thumbnail_safe("res://assets/minigames/wanted/wanted_thumbnail.png")
			if not thumb_tex:
				thumb_tex = _get_thumbnail_safe("res://assets/minigames/wanted/wanted_thumbnail.jpg")
		elif "Kahlung" in scene_file:
			thumb_tex = _get_thumbnail_safe("res://assets/minigames/kahlung_mit_luca/kahlung_mit_luca_thumbnail.png")
			if not thumb_tex:
				thumb_tex = _get_thumbnail_safe("res://assets/minigames/kahlung_mit_luca/kahlung_mit_luca_thumbnail.jpg")
		elif "FeuerUndWasser" in scene_file:
			thumb_tex = _get_thumbnail_safe("res://assets/minigames/feuer_und_wasser/feuer_und_wasser_thumbnail.png")
			if not thumb_tex:
				thumb_tex = _get_thumbnail_safe("res://assets/minigames/feuer_und_wasser/feuer_und_wasser_thumbnail.jpg")
		elif "FrageKuerzen" in scene_file:
			thumb_tex = _get_thumbnail_safe("res://assets/minigames/frage_kuerzen/frage_kuerzen_thumbnail.png")
			if not thumb_tex:
				thumb_tex = _get_thumbnail_safe("res://assets/minigames/frage_kuerzen/frage_kuerzen_thumbnail.jpg")
		elif "SmallBlind" in scene_file:
			thumb_tex = _get_thumbnail_safe("res://assets/minigames/small_blind_big_brain/small_blind_big_brain_thumbnail.png")
			if not thumb_tex:
				thumb_tex = _get_thumbnail_safe("res://assets/minigames/small_blind_big_brain/small_blind_big_brain_thumbnail.jpg")
		elif "InReihUndGlied" in scene_file:
			thumb_tex = _get_thumbnail_safe("res://assets/minigames/in_reih_und_glied/in_reih_und_glied_thumbnail.png")
			if not thumb_tex:
				thumb_tex = _get_thumbnail_safe("res://assets/minigames/in_reih_und_glied/in_reih_und_glied_thumbnail.jpg")
		elif "SafariZone" in scene_file:
			thumb_tex = _get_thumbnail_safe("res://assets/minigames/safari_zone/safari_zone_thumbnail.png")
			if not thumb_tex:
				thumb_tex = _get_thumbnail_safe("res://assets/minigames/safari_zone/safari_zone_thumbnail.jpg")
		elif "TerraformingMars" in scene_file:
			thumb_tex = _get_thumbnail_safe("res://assets/minigames/terraforming_mars/terraforming_mars_thumbnail.png")
			if not thumb_tex:
				thumb_tex = _get_thumbnail_safe("res://assets/minigames/terraforming_mars/terraforming_mars_thumbnail.jpg")
		elif "RhythmusEcho" in scene_file:
			thumb_tex = _get_thumbnail_safe("res://assets/minigames/rhythmus_echo/rhythmus_echo_thumbnail.png")
			if not thumb_tex:
				thumb_tex = _get_thumbnail_safe("res://assets/minigames/rhythmus_echo/rhythmus_echo_thumbnail.jpg")
		elif "Bombenentschaerfung" in scene_file:
			thumb_tex = _get_thumbnail_safe("res://assets/minigames/bombenentschaerfung/bombenentschaerfung_thumbnail.png")
			if not thumb_tex:
				thumb_tex = _get_thumbnail_safe("res://assets/minigames/bombenentschaerfung/bombenentschaerfung_thumbnail.jpg")
		elif "Wellenlaenge" in scene_file:
			thumb_tex = _get_thumbnail_safe("res://assets/minigames/wellenlaenge/wellenlaenge_thumbnail.png")
			if not thumb_tex:
				thumb_tex = _get_thumbnail_safe("res://assets/minigames/wellenlaenge/wellenlaenge_thumbnail.jpg")
			
		if thumb_tex:
			var status_tex = card.get_node_or_null("BackgroundPanel/StatusTexture")
			if not status_tex:
				status_tex = card.find_child("StatusTexture", true, false)
			if status_tex:
				status_tex.texture = thumb_tex
			if card_label:
				card_label.hide() # Hide number if we have an image
		
		# Check if this minigame was already won
		if NetworkManager.minigame_winners.has(i):
			var winner_data = NetworkManager.minigame_winners[i]
			var winner_color = Color(0,0,0,1)
			var points_won = 2 # standard fallback
			
			if typeof(winner_data) == TYPE_COLOR:
				winner_color = winner_data
			elif typeof(winner_data) == TYPE_DICTIONARY:
				winner_color = winner_data["color"]
				points_won = winner_data["points"]
				
			# Schon gespieltes Spiel bleibt anklickbar zum Wiederholen!
			card.disabled = false
			card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			card.pressed.connect(_on_played_minigame_pressed.bind(i))
			
			var bg_panel = card.get_node_or_null("BackgroundPanel")
			if not bg_panel:
				bg_panel = card.find_child("BackgroundPanel", true, false)
			
			# 1. Thumbnail leicht abdunkeln, damit warme Töne (Gelb/Orange) nicht mit kühlen Teamfarben (Blau) zu Grau verschmelzen
			var status_tex = card.get_node_or_null("BackgroundPanel/StatusTexture")
			if not status_tex:
				status_tex = card.find_child("StatusTexture", true, false)
			if status_tex and thumb_tex:
				status_tex.modulate = Color(0.72, 0.72, 0.72, 1.0)
				
			# 2. Transparenter Farb-Wash über das Thumbnail legen (echtes Alpha-Blending statt destruktives Modulate)
			if bg_panel:
				var color_overlay = ColorRect.new()
				color_overlay.name = "WinnerColorOverlay"
				color_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
				color_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
				color_overlay.color = Color(winner_color.r, winner_color.g, winner_color.b, 0.52)
				bg_panel.add_child(color_overlay)
			
			# 3. Gewinner-Teamname ermitteln für Barrierefreiheit & sofortige Klarheit
			var winner_team_name = ""
			for t in NetworkManager.computed_teams:
				if t.get("color", Color.WHITE).is_equal_approx(winner_color):
					winner_team_name = t.get("name", "")
					break
			if winner_team_name == "":
				for idx in range(team_colors.size()):
					if team_colors[idx].is_equal_approx(winner_color):
						winner_team_name = "Team %d" % (idx + 1)
						break
			
			# 4. Team-Badge am unteren Rand der Karte einbetten
			if bg_panel and winner_team_name != "":
				var team_badge = PanelContainer.new()
				team_badge.name = "WinnerTeamBadge"
				team_badge.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
				team_badge.custom_minimum_size = Vector2(0, 30)
				team_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
				
				var badge_style = StyleBoxFlat.new()
				badge_style.bg_color = Color(0.04, 0.05, 0.09, 0.88)
				badge_style.border_width_top = 2
				badge_style.border_color = winner_color
				badge_style.corner_radius_bottom_left = 12
				badge_style.corner_radius_bottom_right = 12
				badge_style.anti_aliasing = false
				team_badge.add_theme_stylebox_override("panel", badge_style)
				
				var badge_label = Label.new()
				badge_label.text = winner_team_name
				badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				badge_label.add_theme_font_size_override("font_size", 16)
				badge_label.add_theme_color_override("font_color", winner_color)
				badge_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
				badge_label.add_theme_constant_override("outline_size", 6)
				badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
				team_badge.add_child(badge_label)
				
				bg_panel.add_child(team_badge)
				
			# 5. Punktzahl gut lesbar und exakt zentriert anzeigen
			var points_label = Label.new()
			points_label.text = "+" + str(points_won)
			points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			points_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			points_label.set_anchors_preset(Control.PRESET_FULL_RECT)
			points_label.offset_left = 0
			points_label.offset_top = 0
			points_label.offset_right = 0
			points_label.offset_bottom = 0
			points_label.add_theme_font_size_override("font_size", 48)
			points_label.add_theme_color_override("font_color", Color(1, 1, 1, 1)) # Weiss
			points_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1)) # Schwarze Kontur
			points_label.add_theme_constant_override("outline_size", 8)
			points_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			
			if bg_panel:
				bg_panel.add_child(points_label)
				
			# 6. Soliden Farbrahmen im Vordergrund aufziehen
			var border_overlay = card.get_node_or_null("BackgroundPanel/BorderOverlay")
			if not border_overlay:
				border_overlay = card.find_child("BorderOverlay", true, false)
			if border_overlay and bg_panel:
				var border_style = StyleBoxFlat.new()
				border_style.bg_color = Color(0, 0, 0, 0)
				border_style.border_width_left = 5
				border_style.border_width_top = 5
				border_style.border_width_right = 5
				border_style.border_width_bottom = 5
				border_style.border_color = winner_color
				border_style.corner_radius_top_left = 12
				border_style.corner_radius_top_right = 12
				border_style.corner_radius_bottom_right = 12
				border_style.corner_radius_bottom_left = 12
				border_style.anti_aliasing = false
				border_overlay.add_theme_stylebox_override("panel", border_style)
				bg_panel.move_child(border_overlay, bg_panel.get_child_count() - 1)
			
			# Animation check: Ist es das gerade beendete Minispiel?
			if i == NetworkManager.current_minigame_index:
				points_label.pivot_offset = Vector2(128, 72)
				points_label.scale = Vector2(6, 6)
				points_label.modulate.a = 0.0
				
				# Starte die Slam- und Shake-Animation zeitversetzt
				var anim_tween = create_tween()
				anim_tween.tween_interval(0.4)
				
				# Einfliegen / Draufklatschen (Slam) in 0.35s
				anim_tween.tween_property(points_label, "scale", Vector2(1, 1), 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
				anim_tween.parallel().tween_property(points_label, "modulate:a", 1.0, 0.25)
				
				# Am Ende des Slams wackelt der Bildschirm!
				anim_tween.tween_callback(func(): shake_screen(25.0, 0.4))
				
		else:
			# Not played yet, make it playable
			card.pressed.connect(_on_minigame_pressed.bind(i))
			
		grid.add_child(card)

func _on_played_minigame_pressed(minigame_index: int):
	if is_transitioning:
		return
	_pending_repeat_index = minigame_index
	
	# Hole Informationen über das Spiel und den bisherigen Gewinner
	var winner_data = NetworkManager.minigame_winners.get(minigame_index, null)
	var points_won = 2
	var winner_team_name = "Team"
	if winner_data is Dictionary:
		points_won = winner_data.get("points", 2)
		var w_col = winner_data.get("color", Color.BLACK)
		for t in NetworkManager.computed_teams:
			if t.get("color", Color.WHITE).is_equal_approx(w_col):
				winner_team_name = t.get("name", "Team")
				break
	elif winner_data is Color:
		for t in NetworkManager.computed_teams:
			if t.get("color", Color.WHITE).is_equal_approx(winner_data):
				winner_team_name = t.get("name", "Team")
				break
	
	# Ermittle den Namen des Minispiels
	var game_name = "dieses Spiel"
	if minigame_index < NetworkManager.board_layout.size():
		var scene_path = NetworkManager.board_layout[minigame_index]
		var base = scene_path.get_file().get_basename()
		if "10Sec" in base:
			game_name = "10 Sekunden"
		elif "CookieClickers" in base or "TipFast" in base or "CookieClicker" in base:
			game_name = "Cookie Clickers"
		elif "FireEmblem" in base:
			game_name = "Fire Emblem"
		elif "IceClimbers" in base:
			game_name = "Ice Climbers"
		elif "Hexagon" in base:
			game_name = "Hexagon"
		elif "BetBuddyExtreme" in base or "BetBuddy" in base:
			game_name = "Bet Buddy Extreme"
		elif "Schmierig" in base:
			game_name = "Schmierig"
		elif "Brainrod" in base:
			game_name = "Brainrod"
		elif "Anagramm" in base:
			game_name = "Anagramm"
		elif "SizeItUp" in base:
			game_name = "Size It Up"
		elif "Sudoku" in base:
			game_name = "Sudoku"
		elif "Wanted" in base:
			game_name = "Wanted"
		elif "Kahlung" in base:
			game_name = "Kahlung mit Luca"
		elif "FeuerUndWasser" in base:
			game_name = "Feuer & Wasser"
		elif "FrageKuerzen" in base:
			game_name = "Frage kürzen"
		elif "SmallBlind" in base:
			game_name = "Setzen und Schätzen"
		elif "InReihUndGlied" in base:
			game_name = "In Reih und Glied"
		elif "SafariZone" in base:
			game_name = "Safari-Zone"
		elif "TerraformingMars" in base:
			game_name = "Terraforming Mars"
		elif "RhythmusEcho" in base:
			game_name = "Rhythmus-Echo"
		elif "Bombenentschaerfung" in base:
			game_name = "Bombenentschärfung"
		elif "Wellenlaenge" in base:
			game_name = "Wellenlänge"
		elif "Quiz" in base or "Qualifikationsquiz" in base:
			game_name = "Quiz"
	
	if repeat_confirm_message:
		repeat_confirm_message.text = "Soll " + game_name + " (Feld " + str(minigame_index + 1) + ") wirklich wiederholt werden?\n\nDie bisher vergebenen +" + str(points_won) + " Punkte an " + winner_team_name + " werden zurückgesetzt und es kann einen neuen Gewinner geben."
	if repeat_confirm_overlay:
		repeat_confirm_overlay.visible = true

func _on_cancel_repeat_pressed():
	_pending_repeat_index = -1
	if repeat_confirm_overlay:
		repeat_confirm_overlay.visible = false

func _on_confirm_repeat_pressed():
	if repeat_confirm_overlay:
		repeat_confirm_overlay.visible = false
	if _pending_repeat_index == -1 or is_transitioning:
		return
	
	var minigame_index = _pending_repeat_index
	_pending_repeat_index = -1
	
	# 1. Bisher vergebene Punkte zurücksetzen
	if NetworkManager.minigame_winners.has(minigame_index):
		var winner_data = NetworkManager.minigame_winners[minigame_index]
		var points_won = 2
		var winner_color = Color.BLACK
		var selecting_color = Color(0, 0, 0, 0)
		
		if winner_data is Dictionary:
			points_won = winner_data.get("points", 2)
			winner_color = winner_data.get("color", Color.BLACK)
			selecting_color = winner_data.get("selecting_color", Color(0, 0, 0, 0))
		elif winner_data is Color:
			winner_color = winner_data
			
		# Punkte von den Spielern des bisherigen Gewinner-Teams abziehen
		for team in NetworkManager.computed_teams:
			if team.get("color", Color.WHITE).is_equal_approx(winner_color):
				for p in team.get("players", []):
					var p_id = -1
					if p is Dictionary and p.has("id"):
						p_id = int(p["id"])
					elif p is Dictionary and p.has("name"):
						for pid in NetworkManager.player_sessions.keys():
							if NetworkManager.player_sessions[pid].get("name") == p["name"]:
								p_id = int(pid)
								break
					if p_id != -1 and NetworkManager.player_sessions.has(p_id):
						NetworkManager.player_sessions[p_id]["score"] = max(0, NetworkManager.player_sessions[p_id]["score"] - points_won)
						var new_score = NetworkManager.player_sessions[p_id]["score"]
						# Punkte-Update an den Controller senden
						NetworkManager.send_to_player(p_id, {
							"type": "score_update",
							"score": new_score
						})
		
		# Ursprüngliches Auswähl-Team wiederherstellen (für den 3-Punkte-Bonus, falls gespeichert)
		if selecting_color.a > 0.0:
			NetworkManager.current_selecting_team_color = selecting_color
		
		# Aus den gewerteten Spielen entfernen
		NetworkManager.minigame_winners.erase(minigame_index)
	_update_score_bar()
	
	# Markiere als Wiederholung, damit der Runden-Zähler nicht erhöht wird
	NetworkManager.is_replaying_minigame = true
	NetworkManager.current_minigame_index = minigame_index
	
	# Starte den Szenenübergang
	_start_minigame_transition(minigame_index)

func _on_minigame_pressed(minigame_index: int):
	if is_transitioning:
		return
	
	print("Lade Minispiel Index ", minigame_index)
	NetworkManager.current_minigame_index = minigame_index
	NetworkManager.is_replaying_minigame = false
	
	# Speichere welches Team das Spiel ausgesucht hat (bevor wir den Turn-Zaehler erhoehen!)
	if NetworkManager.computed_teams.size() > 0:
		var selecting_index = NetworkManager.current_turn_number % NetworkManager.computed_teams.size()
		NetworkManager.current_selecting_team_color = NetworkManager.computed_teams[selecting_index]["color"]
	
	# Erhoehe den Runden-Zaehler fuer die naechste Wahl
	NetworkManager.current_turn_number += 1
	
	_start_minigame_transition(minigame_index)

func _start_minigame_transition(minigame_index: int):
	if is_transitioning:
		return
	is_transitioning = true
	
	if minigame_index < NetworkManager.board_layout.size():
		var scene_path = NetworkManager.board_layout[minigame_index]
		
		# Wenn Spieler auf dem Feld sind: lass alle in ihre Röhre gehen
		var characters_to_pipe = []
		for char_inst in spawned_characters:
			if is_instance_valid(char_inst):
				characters_to_pipe.append(char_inst)
				
		if characters_to_pipe.size() > 0:
			AudioManager.stop_music(0.8)
			var pending_count = characters_to_pipe.size()
			for char_inst in characters_to_pipe:
				char_inst.pipe_entered.connect(func():
					pending_count -= 1
				)
				# 140 Pixel nach unten in die Röhre einsaugen
				char_inst.enter_pipe(140.0, 130.0, false)
				
			# Warte bis alle Spieler in der Röhre verschwunden sind (Sicherheits-Timeout: 1.5s)
			var max_wait = 1.5
			while pending_count > 0 and max_wait > 0.0:
				await get_tree().process_frame
				max_wait -= get_process_delta_time()
				
			# Kurze Pause nach dem Abtauchen aller Spieler
			await get_tree().create_timer(0.2).timeout
			
		get_tree().change_scene_to_file(scene_path)
	else:
		print("ERROR: Invalider Minispiel-Index oder leeres Layout!")
		is_transitioning = false

func _spawn_players():
	var players = []
	for p_id in NetworkManager.player_sessions.keys():
		var p_data = NetworkManager.player_sessions[p_id].duplicate()
		p_data["id"] = int(p_id)
		players.append(p_data)
		
	var num_players = players.size()
	if num_players == 0:
		return # Keine Spieler verbunden
		
	# Berechne die Teams, falls noch nicht geschehen
	if NetworkManager.computed_teams.size() == 0:
		NetworkManager.compute_teams()
		
	# Bestimme das aktive Team, das gerade an der Reihe ist (strikter sequentieller Runden-Zaehler)
	var active_team = null
	if NetworkManager.computed_teams.size() > 0:
		var active_index = NetworkManager.current_turn_number % NetworkManager.computed_teams.size()
		active_team = NetworkManager.computed_teams[active_index]
		
	var spacing = 180.0 # Horizontaler Abstand zwischen den Charakteren
	if num_players > 8:
		spacing = clamp(1600.0 / (num_players - 1), 130.0, 180.0)
	var center_x = 960.0 # Bildschirmmitte (1920 / 2)
	var start_x = center_x - (spacing * (num_players - 1)) / 2.0
	var pipe_y = 1010.0 # Röhre ragt aus dem Boden (TileMap3 bei y=1024)
	var spawn_y = 882.0 # Charakter steht auf dem Röhrenrand (y=946)
	
	spawned_characters.clear()
	team_characters.clear()
	var spawned_player_data = []
	var board_complete: bool = _is_board_complete()
	
	for i in range(num_players):
		var p_data = players[i]
		var char_name = p_data.get("character", "Cedric")
		if char_name == "" or char_name == "unknown":
			char_name = "Cedric"
			
		print("MAINBOARD DEBUG: Spieler = ", p_data.get("name"), " | Charakter aus Daten = '", p_data.get("character"), "' | Gewählter Name = '", char_name, "'")
			
		# Finde Teamname & Teamfarbe des Spielers und ob er im aktiven Team ist
		var team_color = Color(1, 1, 1, 1) # Fallback Weiß
		var player_team_name: String = ""
		var is_active = false
		var player_id_int: int = int(p_data.get("id", -1))
		
		for team in NetworkManager.computed_teams:
			var matched: bool = false
			for p in team["players"]:
				var tp_id: int = int(p.get("id", -1))
				if (player_id_int != -1 and tp_id == player_id_int) or (p.get("name", "") == p_data.get("name", "")):
					matched = true
					break
			if matched:
				team_color = team["color"]
				player_team_name = str(team.get("name", ""))
				if active_team and active_team["name"] == team["name"]:
					is_active = true
				break
			
		var scene_path = _get_character_scene_path(char_name)
		print("MAINBOARD DEBUG: Scene Path für '", char_name, "' ist '", scene_path, "'")
		
		var char_x = start_x + (i * spacing)
		
		# Röhre unter dem Spieler spawnen (in Teamfarbe, z_index 1)
		var pipe_inst = pipe_scene.instantiate()
		pipe_inst.position = Vector2(char_x, pipe_y)
		pipe_inst.z_index = 1
		if pipe_inst.has_method("set_team_color"):
			pipe_inst.set_team_color(team_color)
			
		# Prüfe, ob dieser Spieler im Qualifikationsquiz Bonuspunkte geholt hat (+3, +2, +1)
		var p_id = int(p_data.get("id", -1))
		if p_id == -1:
			for pid in NetworkManager.player_sessions.keys():
				if NetworkManager.player_sessions[pid].get("name", "") == p_data.get("name", ""):
					p_id = int(pid)
					break
		var bonus = NetworkManager.quiz_bonus_points.get(p_id, 0)
		if pipe_inst.has_method("set_bonus_points"):
			pipe_inst.set_bonus_points(bonus)
			
		add_child(pipe_inst)
		
		var char_scene = load(scene_path)
		if char_scene:
			var char_instance = char_scene.instantiate()
			char_instance.position = Vector2(char_x, spawn_y)
			char_instance.z_index = 0 # Hinter der Röhre (z_index 1)
			char_instance.is_in_cutscene = true # Schaltet Tastatursteuerung aus
			add_child(char_instance)
			spawned_characters.append(char_instance)
			if player_team_name != "":
				if not team_characters.has(player_team_name):
					team_characters[player_team_name] = []
				team_characters[player_team_name].append({
					"instance": char_instance,
					"pipe": pipe_inst,
					"character_name": char_name
				})
			spawned_player_data.append({
				"instance": char_instance,
				"is_active": is_active and not board_complete,
				"x": char_x
			})
			
			# Füge Namenslabel über dem Kopf des Charakters hinzu
			var name_label = Label.new()
			name_label.text = p_data.get("name", "Spieler")
			name_label.add_theme_font_size_override("font_size", 24)
			
			# Label zentrieren (Breite 300, halbe Breite Versatz nach links)
			name_label.custom_minimum_size = Vector2(300, 40)
			name_label.position = Vector2(-150, -110) # 110 Pixel über dem Ursprung des Charakters
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			
			# Setze die Schriftfarbe auf die Teamfarbe
			name_label.add_theme_color_override("font_color", team_color)
			
			# Füge dem Label eine Outline hinzu, damit man es auf blauem Hintergrund perfekt liest
			name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
			name_label.add_theme_constant_override("outline_size", 10) # Etwas dickere Outline für noch bessere Lesbarkeit
			
			char_instance.add_child(name_label)
			
	# Regel für Blickrichtungen & Aktionen anwenden:
	# Alle Spieler schauen auf dem MainBoard immer nach rechts.
	# Spieler, die dran sind: trinken weiterhin.
	for data in spawned_player_data:
		var char_inst = data["instance"]
		var is_act = data["is_active"]
		
		char_inst.face_right()
		if is_act:
			get_tree().create_timer(0.2).timeout.connect(func():
				if is_instance_valid(char_inst):
					char_inst.face_right()
					char_inst.play_drink()
			)
		else:
			get_tree().create_timer(0.2).timeout.connect(func():
				if is_instance_valid(char_inst):
					char_inst.face_right()
			)

func _get_character_scene_path(character_name: String) -> String:
	var formatted_name = character_name
	if formatted_name == "Cedi":
		formatted_name = "Cedric"
		
	var path = "res://scenes/characters/" + formatted_name + ".tscn"
	if ResourceLoader.exists(path):
		return path
		
	# Fallback, falls die spezifische .tscn nicht existiert
	return "res://scenes/characters/Cedric.tscn"

# --- QR Code Steuerung ---

func _on_show_qr_button_pressed():
	if is_transitioning:
		return
	AudioManager.play_sfx("button_press")
	if qr_overlay:
		qr_overlay.visible = true
	_generate_qr_code()

func _on_close_qr_button_pressed():
	if qr_overlay:
		qr_overlay.visible = false

func _generate_qr_code():
	var ip = NetworkManager.get_local_ip(true)
	
	var label = qr_instruction_label if qr_instruction_label else find_child("InstructionLabel", true, false)
	if label:
		label.text = "Scanne den QR Code!\nLokale IP: " + ip
	
	if not NetworkManager.qr_code_ready.is_connected(_on_qr_ready):
		NetworkManager.qr_code_ready.connect(_on_qr_ready)
		
	var http_qr = qr_http_request if qr_http_request else find_child("QRHTTPRequest", true, false)
	var tex = NetworkManager.get_or_request_qr_code(http_qr)
	if tex != null:
		var qr_rect = qr_texture_rect if qr_texture_rect else find_child("QRCodeRect", true, false)
		if qr_rect:
			qr_rect.texture = tex

func _on_qr_ready(texture: ImageTexture):
	var qr_rect = qr_texture_rect if qr_texture_rect else find_child("QRCodeRect", true, false)
	if qr_rect and is_instance_valid(qr_rect):
		qr_rect.texture = texture


func show_event_popup(message: String, team_color: Color = Color.WHITE):
	if event_overlay:
		event_overlay.visible = true
		event_overlay.modulate.a = 0.0
	else:
		var overlay = find_child("EventOverlay", true, false)
		if overlay:
			overlay.visible = true
			overlay.modulate.a = 0.0
			
	var label = event_label if event_label else find_child("MessageLabel", true, false)
	if label:
		label.text = message
		label.add_theme_color_override("font_color", team_color)
	
	var overlay_node = event_overlay if event_overlay else find_child("EventOverlay", true, false)
	if overlay_node:
		var tween = create_tween()
		# Fade in over 0.5 seconds
		tween.tween_property(overlay_node, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		# Wait for 2.0 seconds
		tween.tween_interval(2.0)
		# Fade out over 0.5 seconds
		tween.tween_property(overlay_node, "modulate:a", 0.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		# Set visible to false when done
		tween.tween_callback(func(): overlay_node.visible = false)

func shake_screen(intensity: float = 20.0, duration: float = 0.4):
	AudioManager.play_sfx("camera_shake")
	var shake_tween = create_tween()
	var original_pos = Vector2.ZERO
	
	var steps = 8
	var step_duration = duration / steps
	for j in range(steps - 1):
		var offset = Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity))
		shake_tween.tween_property(self, "position", offset, step_duration)
		intensity *= 0.75 # Dampen the shake effect
		
	shake_tween.tween_property(self, "position", original_pos, step_duration)

func _get_team_total_score(team: Dictionary) -> int:
	for p in team.get("players", []):
		var pid: int = -1
		if p is Dictionary and p.has("id"):
			pid = int(p["id"])
		elif p is Dictionary and p.has("name"):
			for session_pid in NetworkManager.player_sessions.keys():
				if NetworkManager.player_sessions[session_pid].get("name", "") == p["name"]:
					pid = int(session_pid)
					break
		if pid != -1 and NetworkManager.player_sessions.has(pid):
			return int(NetworkManager.player_sessions[pid].get("score", 0))

	# Fallback, falls player_sessions leer oder unvollstaendig ist
	var fallback_total: int = 0
	for p in team.get("players", []):
		if p is Dictionary and p.has("id"):
			fallback_total += int(NetworkManager.quiz_bonus_points.get(int(p["id"]), 0))
	var team_color: Color = team.get("color", Color.WHITE)
	for winner_data in NetworkManager.minigame_winners.values():
		var win_color: Color = Color.BLACK
		var win_pts: int = 2
		if winner_data is Dictionary:
			win_color = winner_data.get("color", Color.BLACK)
			win_pts = int(winner_data.get("points", 2))
		elif winner_data is Color:
			win_color = winner_data
		if win_color.is_equal_approx(team_color):
			fallback_total += win_pts
	return fallback_total

func _update_score_bar():
	if score_container == null:
		return
	team_score_badges.clear()
	for child in score_container.get_children():
		child.queue_free()

	if NetworkManager.computed_teams.is_empty():
		score_container.visible = false
		return

	score_container.visible = true
	for team in NetworkManager.computed_teams:
		var t_name: String = str(team.get("name", "Team"))
		var t_color: Color = team.get("color", Color.WHITE)
		var total_pts: int = _get_team_total_score(team)

		var badge: PanelContainer = PanelContainer.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var badge_style: StyleBoxFlat = StyleBoxFlat.new()
		badge_style.bg_color = Color(0.08, 0.09, 0.14, 0.92)
		badge_style.set_border_width_all(2)
		badge_style.border_color = t_color
		badge_style.set_corner_radius_all(8)
		badge_style.content_margin_left = 14.0
		badge_style.content_margin_right = 14.0
		badge_style.content_margin_top = 6.0
		badge_style.content_margin_bottom = 6.0
		badge.add_theme_stylebox_override("panel", badge_style)

		var hbox := HBoxContainer.new()
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_theme_constant_override("separation", 8)

		var dot := ColorRect.new()
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.custom_minimum_size = Vector2(14, 14)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = t_color
		hbox.add_child(dot)

		var lbl_name := Label.new()
		lbl_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl_name.text = t_name
		lbl_name.add_theme_color_override("font_color", t_color)
		lbl_name.add_theme_font_size_override("font_size", 22)
		lbl_name.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.96))
		lbl_name.add_theme_constant_override("outline_size", 8)
		hbox.add_child(lbl_name)

		var sep := VSeparator.new()
		sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(sep)

		var lbl_pts := Label.new()
		lbl_pts.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl_pts.text = "%d Pkt" % total_pts
		lbl_pts.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35) if total_pts < 0 else Color.WHITE)
		lbl_pts.add_theme_font_size_override("font_size", 22)
		lbl_pts.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.96))
		lbl_pts.add_theme_constant_override("outline_size", 8)
		hbox.add_child(lbl_pts)

		badge.add_child(hbox)
		score_container.add_child(badge)
		team_score_badges[t_name] = badge

func _is_board_complete() -> bool:
	var total: int = NetworkManager.minigames_count
	if total <= 0 or NetworkManager.computed_teams.is_empty():
		return false
	for i in range(total):
		if not NetworkManager.minigame_winners.has(i):
			return false
	return true

func _start_board_finale(had_last_card_slam: bool):
	if not is_inside_tree():
		return

	# Auf den letzten Slam der finalen Karte warten
	var initial_wait: float = 1.5 if had_last_card_slam else 0.7
	await get_tree().create_timer(initial_wait).timeout
	if not is_inside_tree():
		return

	# Musik ausblenden & Stille schaffen
	AudioManager.stop_music(0.9)
	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "FINALE",
		"message": "Alle Spiele sind gespielt! Schau auf den Hauptbildschirm!"
	})
	await get_tree().create_timer(1.1).timeout
	if not is_inside_tree():
		return

	# Partikel-Ebene für Explosionen und Konfetti einrichten
	finale_fx_layer = FinaleFxLayer.new()
	finale_fx_layer.name = "FinaleFxLayer"
	finale_fx_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	finale_fx_layer.z_index = 25
	finale_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(finale_fx_layer)

	# Teams nach Gesamtpunkten einordnen
	var ranked: Array[Dictionary] = []
	var max_score: int = -999999
	for team in NetworkManager.computed_teams:
		var t_name: String = str(team.get("name", "Team"))
		var t_col: Color = team.get("color", Color.WHITE)
		var pts: int = _get_team_total_score(team)
		if pts > max_score:
			max_score = pts
		ranked.append({
			"team": team,
			"name": t_name,
			"color": t_col,
			"score": pts
		})

	var winner_teams: Array[Dictionary] = []
	var eliminated_teams: Array[Dictionary] = []
	for entry in ranked:
		if int(entry["score"]) == max_score:
			winner_teams.append(entry)
		else:
			eliminated_teams.append(entry)

	eliminated_teams.sort_custom(func(a, b): return int(a["score"]) < int(b["score"]))

	# Teams vom niedrigsten Punktestand aufwärts eliminieren
	for elim in eliminated_teams:
		if not is_inside_tree():
			return
		var elim_name: String = str(elim["name"])
		var elim_color: Color = elim["color"]
		var badge: Control = team_score_badges.get(elim_name, null)

		if badge != null and is_instance_valid(badge):
			badge.pivot_offset = badge.size * 0.5
			var warn_tw: Tween = create_tween()
			for s_i in range(4):
				var rot_val: float = 0.08 if (s_i % 2 == 0) else -0.08
				warn_tw.tween_property(badge, "rotation", rot_val, 0.08)
				warn_tw.parallel().tween_property(badge, "scale", Vector2(1.12, 1.12), 0.08)
				warn_tw.parallel().tween_property(badge, "modulate", Color(1.4, 0.45, 0.35, 1.0), 0.08)
			await warn_tw.finished
			if not is_inside_tree():
				return

			var burst_pos: Vector2 = badge.global_position + badge.size * 0.5
			var orig_size: Vector2 = badge.size
			AudioManager.play_sfx("asteroid_explosion")
			shake_screen(15.0, 0.30)
			if finale_fx_layer and is_instance_valid(finale_fx_layer):
				finale_fx_layer.spawn_explosion(burst_pos, elim_color)

			# Badge sofort optisch leeren und Breite sanft auf 0 schrumpfen, damit übrige Badges zusammenrutschen
			badge.clip_contents = true
			for child in badge.get_children():
				child.queue_free()
			badge.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
			badge.rotation = 0.0
			badge.scale = Vector2.ONE
			badge.modulate = Color.WHITE
			badge.custom_minimum_size = orig_size

			var collapse_tw: Tween = create_tween()
			collapse_tw.tween_property(badge, "custom_minimum_size:x", 0.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			collapse_tw.tween_callback(func():
				if is_instance_valid(badge):
					badge.queue_free()
			)
			await collapse_tw.finished
			if not is_inside_tree():
				return
			team_score_badges.erase(elim_name)

		await get_tree().create_timer(0.22).timeout
		if not is_inside_tree():
			return

		# Spieler des eliminierten Teams in ihre Röhren einziehen
		var team_chars: Array = team_characters.get(elim_name, [])
		var chars_to_pipe: Array = []
		for ch_entry in team_chars:
			var ch_inst = ch_entry.get("instance", null)
			if ch_inst != null and is_instance_valid(ch_inst):
				if ch_inst.has_method("play_surprised"):
					ch_inst.play_surprised()
				chars_to_pipe.append(ch_inst)

		if not chars_to_pipe.is_empty():
			await get_tree().create_timer(0.28).timeout
			if not is_inside_tree():
				return
			var pending_pipe_count: Array[int] = [chars_to_pipe.size()]
			for ch_inst in chars_to_pipe:
				if is_instance_valid(ch_inst):
					ch_inst.pipe_entered.connect(func(): pending_pipe_count[0] -= 1, CONNECT_ONE_SHOT)
					ch_inst.enter_pipe(140.0, 145.0, false)
			var pipe_wait: float = 1.4
			while pending_pipe_count[0] > 0 and pipe_wait > 0.0:
				await get_tree().process_frame
				if not is_inside_tree():
					return
				pipe_wait -= get_process_delta_time()

		await get_tree().create_timer(0.55).timeout
		if not is_inside_tree():
			return

	# Kurze Wartepause in Stille, wenn nur noch das Siegerteam steht
	await get_tree().create_timer(1.4).timeout
	if not is_inside_tree():
		return

	# Spiele in der Mitte verschwinden lassen
	if grid and is_instance_valid(grid):
		var cards: Array = grid.get_children()
		var max_vanish_wait: float = 0.0
		for c_idx in range(cards.size()):
			var c = cards[c_idx]
			if is_instance_valid(c):
				c.pivot_offset = c.size * 0.5
				var delay_s: float = float(c_idx) * 0.016
				max_vanish_wait = maxf(max_vanish_wait, delay_s + 0.34)
				var c_tw: Tween = create_tween()
				c_tw.tween_interval(delay_s)
				c_tw.tween_property(c, "scale", Vector2(0.65, 0.65), 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
				c_tw.parallel().tween_property(c, "modulate:a", 0.0, 0.30)
		if max_vanish_wait > 0.0:
			await get_tree().create_timer(max_vanish_wait).timeout
			if not is_inside_tree():
				return
		grid.visible = false

	await get_tree().create_timer(0.25).timeout
	if not is_inside_tree():
		return

	# Siegeranzeige in der Mitte aufbauen ("... gewinnt!")
	var win_names: Array[String] = []
	var win_player_names: Array[String] = []
	var win_color: Color = Color(1.0, 0.88, 0.28)
	for w in winner_teams:
		var w_name: String = str(w["name"])
		win_names.append(w_name)
		var t_dict: Dictionary = w["team"]
		for p in t_dict.get("players", []):
			win_player_names.append(str(p.get("name", "Spieler")))
	if winner_teams.size() == 1:
		win_color = winner_teams[0]["color"]

	var headline_text: String = ""
	if win_names.size() == 1:
		headline_text = "%s gewinnt!" % win_names[0]
	else:
		headline_text = "%s gewinnen!" % " & ".join(win_names)

	var center_parent: Control = $VBoxContainer/CenterContainer
	var victory_box: VBoxContainer = VBoxContainer.new()
	victory_box.name = "FinaleVictoryBox"
	victory_box.alignment = BoxContainer.ALIGNMENT_CENTER
	victory_box.add_theme_constant_override("separation", 18)

	var headline_lbl: Label = Label.new()
	headline_lbl.theme_type_variation = &"H1"
	headline_lbl.text = headline_text
	headline_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	headline_lbl.add_theme_font_size_override("font_size", 86)
	headline_lbl.add_theme_color_override("font_color", win_color)
	headline_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.98))
	headline_lbl.add_theme_constant_override("outline_size", 18)
	headline_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
	headline_lbl.add_theme_constant_override("shadow_offset_x", 0)
	headline_lbl.add_theme_constant_override("shadow_offset_y", 8)
	victory_box.add_child(headline_lbl)

	var pts_lbl: Label = Label.new()
	pts_lbl.text = "%d Punkte" % max_score
	pts_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pts_lbl.add_theme_font_size_override("font_size", 34)
	pts_lbl.add_theme_color_override("font_color", Color.WHITE)
	pts_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.96))
	pts_lbl.add_theme_constant_override("outline_size", 10)
	victory_box.add_child(pts_lbl)

	if not win_player_names.is_empty():
		var members_lbl: Label = Label.new()
		members_lbl.text = ", ".join(win_player_names)
		members_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		members_lbl.add_theme_font_size_override("font_size", 26)
		members_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
		members_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.96))
		members_lbl.add_theme_constant_override("outline_size", 8)
		victory_box.add_child(members_lbl)

	var spacer_ctrl: Control = Control.new()
	spacer_ctrl.custom_minimum_size = Vector2(0, 12)
	spacer_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	victory_box.add_child(spacer_ctrl)

	var btn_main_menu: Button = Button.new()
	btn_main_menu.text = "HAUPTMENÜ"
	btn_main_menu.theme_type_variation = &"SecondaryButton"
	btn_main_menu.custom_minimum_size = Vector2(240, 48)
	btn_main_menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_main_menu.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_main_menu.modulate.a = 0.0
	btn_main_menu.disabled = true
	btn_main_menu.pressed.connect(func():
		AudioManager.play_sfx("button_press")
		AudioManager.stop_music(0.5)
		var tree = get_tree()
		if tree:
			tree.change_scene_to_file("res://scenes/Main.tscn")
	)
	victory_box.add_child(btn_main_menu)

	center_parent.add_child(victory_box)
	victory_box.modulate.a = 0.0
	await get_tree().process_frame
	if not is_inside_tree() or not is_instance_valid(victory_box):
		return
	victory_box.pivot_offset = victory_box.size * 0.5
	victory_box.scale = Vector2(0.35, 0.35)

	var pop_tw: Tween = create_tween().set_parallel(true)
	pop_tw.tween_property(victory_box, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop_tw.tween_property(victory_box, "modulate:a", 1.0, 0.32)

	# Hauptmenü Button nach kurzer Feierzeit einblenden
	var menu_tw: Tween = create_tween()
	menu_tw.tween_interval(2.4)
	menu_tw.tween_callback(func():
		if is_instance_valid(btn_main_menu):
			btn_main_menu.disabled = false
	)
	menu_tw.tween_property(btn_main_menu, "modulate:a", 1.0, 0.45)

	# Konfetti sofort und anschließend immer wieder schießen
	if finale_fx_layer and is_instance_valid(finale_fx_layer):
		finale_fx_layer.fire_confetti_volley(win_color)
	AudioManager.play_sfx("confetti-pop-sound-effect")

	finale_confetti_timer = Timer.new()
	finale_confetti_timer.wait_time = 2.2
	finale_confetti_timer.autostart = true
	finale_confetti_timer.timeout.connect(func():
		if not is_inside_tree():
			return
		if finale_fx_layer and is_instance_valid(finale_fx_layer):
			finale_fx_layer.fire_confetti_volley(win_color)
		AudioManager.play_sfx("confetti-pop-sound-effect")
	)
	add_child(finale_confetti_timer)

	# Sieger springen und trinken danach
	for w in winner_teams:
		var w_name: String = str(w["name"])
		for ch_entry in team_characters.get(w_name, []):
			var ch_name: String = str(ch_entry.get("character_name", "Cedric"))
			var ch_inst = ch_entry.get("instance", null)
			AudioManager.play_character_sfx(ch_name, "win")
			if ch_inst != null and is_instance_valid(ch_inst):
				_celebrate_winner_character(ch_inst)

	# Handys über den Gesamtsieg informieren
	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "SIEGER!",
		"message": "%s (%d Punkte)" % [headline_text, max_score]
	})

func _celebrate_winner_character(char_inst):
	if not is_instance_valid(char_inst) or not is_inside_tree():
		return
	for jump_idx in range(2):
		if not is_instance_valid(char_inst) or not is_inside_tree():
			return
		char_inst.face_right()
		char_inst.velocity.y = -430.0 if jump_idx == 0 else -450.0
		AudioManager.play_sfx("jump")

		# Kurz warten, bis die Figur sicher abgehoben ist
		var lift_wait: float = 0.15
		while lift_wait > 0.0 and is_instance_valid(char_inst) and is_inside_tree() and char_inst.is_on_floor():
			await get_tree().physics_frame
			lift_wait -= get_physics_process_delta_time()

		# Warten bis zur Landung auf der Röhre
		var air_wait: float = 1.0
		while air_wait > 0.0 and is_instance_valid(char_inst) and is_inside_tree() and not char_inst.is_on_floor():
			await get_tree().physics_frame
			air_wait -= get_physics_process_delta_time()

		if jump_idx == 0 and is_inside_tree():
			await get_tree().create_timer(0.12).timeout

	if is_instance_valid(char_inst) and is_inside_tree():
		char_inst.face_right()
		char_inst.play_drink(true)

func _get_thumbnail_safe(png_path: String) -> Texture2D:
	if ResourceLoader.exists(png_path):
		var loaded = load(png_path)
		if loaded is Texture2D:
			return loaded
	if FileAccess.file_exists(png_path):
		var bytes = FileAccess.get_file_as_bytes(png_path)
		var img = Image.new()
		if img.load_png_from_buffer(bytes) == OK or img.load_jpg_from_buffer(bytes) == OK:
			return ImageTexture.create_from_image(img)
	return null

func _get_fire_emblem_thumbnail() -> Texture2D:
	return _get_thumbnail_safe("res://assets/minigames/fire_emblem/fire_emblem_thumbnail.png")

func _get_ice_climbers_thumbnail() -> Texture2D:
	return _get_thumbnail_safe("res://assets/minigames/ice_climbers/ice_climbers_thumbnail.png")
