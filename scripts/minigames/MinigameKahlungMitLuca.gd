extends Control

const KahlungVideoCacheScript = preload("res://scripts/minigames/KahlungVideoCache.gd")
const POINTS_TO_WIN: int = 3
const FRAME_CACHE_INTERVAL: float = 0.08

enum GamePhase {
	INTRO,
	LOADING,
	READY_TO_PLAY,
	PLAYING,
	BUZZED,
	RESOLVED,
	VICTORY
}

var current_phase: GamePhase = GamePhase.INTRO
var current_round: int = 1

# Video-Pool & aktuelles Video
var video_pool: Array = [] # [{ "path": String, "abs_path": String, "stem": String, "ext": String, "title": String }]
var available_videos: Array = []
var current_video_item: Dictionary = {}
var video_finished_on_last_frame: bool = false
var is_gm_paused: bool = false
var _cached_frame_image: Image = null
var _frame_cache_timer: float = 0.0
var _aspect_locked: bool = false
var _waiting_cache_abs: String = ""
var _ready_video_path: String = ""
var _local_cache_fallback: Node = null
var _is_exiting: bool = false

# Teams & Punktestand
var teams_cache: Array = []
var team_scores: Dictionary = {} # { team_name: int }
var buzzed_player_id: int = -1
var buzzed_team_name: String = ""
var buzzed_player_name: String = ""
var locked_teams_this_video: Array[String] = []
var pending_winning_team: Dictionary = {}

# UI Referenzen
@onready var pixel_back_btn = get_node_or_null("PixelBackButton")
@onready var bg_tilemap = get_node_or_null("BackgroundTileMap")
@onready var gameplay_bg = get_node_or_null("gameplay_bg")
@onready var gameplay_dim = get_node_or_null("gameplay_dim")

# Intro
@onready var intro_container = $IntroContainer
@onready var start_game_button = $IntroContainer/VBox/StartGameButton

# Gameplay Container
@onready var gameplay_container = $GameplayContainer

# Top Header
@onready var score_container = $GameplayContainer/MainVBox/TopHeader/ScoreContainer

# Center Board
@onready var round_label = $GameplayContainer/MainVBox/CenterBoard/RoundLabel
@onready var solution_label = $GameplayContainer/MainVBox/CenterBoard/SolutionLabel
@onready var aspect_container: AspectRatioContainer = $GameplayContainer/MainVBox/CenterBoard/VideoFrame/ClipArea/AspectContainer
@onready var last_frame_rect: TextureRect = $GameplayContainer/MainVBox/CenterBoard/VideoFrame/ClipArea/AspectContainer/LastFrameRect
@onready var video_player: VideoStreamPlayer = $GameplayContainer/MainVBox/CenterBoard/VideoFrame/ClipArea/AspectContainer/VideoPlayer
@onready var empty_folder_overlay = $GameplayContainer/MainVBox/CenterBoard/VideoFrame/ClipArea/EmptyFolderOverlay
@onready var empty_title_label = $GameplayContainer/MainVBox/CenterBoard/VideoFrame/ClipArea/EmptyFolderOverlay/Center/VBox/EmptyTitle
@onready var empty_message_label = $GameplayContainer/MainVBox/CenterBoard/VideoFrame/ClipArea/EmptyFolderOverlay/Center/VBox/EmptyMessage
@onready var btn_rescan_videos = $GameplayContainer/MainVBox/CenterBoard/VideoFrame/ClipArea/EmptyFolderOverlay/Center/VBox/BtnRescanVideos
@onready var ready_overlay: ColorRect = $GameplayContainer/MainVBox/CenterBoard/VideoFrame/ClipArea/ReadyOverlay
@onready var ready_title_label: Label = $GameplayContainer/MainVBox/CenterBoard/VideoFrame/ClipArea/ReadyOverlay/Center/VBox/ReadyTitle
@onready var ready_subtitle_label: Label = $GameplayContainer/MainVBox/CenterBoard/VideoFrame/ClipArea/ReadyOverlay/Center/VBox/ReadySubtitle
@onready var btn_start_video: Button = $GameplayContainer/MainVBox/CenterBoard/VideoFrame/ClipArea/ReadyOverlay/Center/VBox/BtnStartVideo
@onready var buzzed_shield_overlay = $GameplayContainer/MainVBox/CenterBoard/VideoFrame/ClipArea/BuzzedShieldOverlay

# Bottom Panel
@onready var playing_controls = $GameplayContainer/MainVBox/BottomPanel/Margin/PlayingControls
@onready var status_label = $GameplayContainer/MainVBox/BottomPanel/Margin/PlayingControls/StatusLabel
@onready var btn_toggle_pause = $GameplayContainer/MainVBox/BottomPanel/Margin/PlayingControls/BtnTogglePause
@onready var btn_close_round = $GameplayContainer/MainVBox/BottomPanel/Margin/PlayingControls/BtnCloseRound

@onready var buzzed_controls = $GameplayContainer/MainVBox/BottomPanel/Margin/BuzzedControls
@onready var buzzed_char_icon = $GameplayContainer/MainVBox/BottomPanel/Margin/BuzzedControls/BuzzedInfo/BuzzedCharIcon
@onready var buzzed_player_label = $GameplayContainer/MainVBox/BottomPanel/Margin/BuzzedControls/BuzzedInfo/VBox/BuzzedPlayerLabel
@onready var buzzed_team_label = $GameplayContainer/MainVBox/BottomPanel/Margin/BuzzedControls/BuzzedInfo/VBox/BuzzedTeamLabel
@onready var btn_correct = $GameplayContainer/MainVBox/BottomPanel/Margin/BuzzedControls/BtnCorrect
@onready var btn_wrong = $GameplayContainer/MainVBox/BottomPanel/Margin/BuzzedControls/BtnWrong
@onready var btn_buzzed_close_round = $GameplayContainer/MainVBox/BottomPanel/Margin/BuzzedControls/BtnBuzzedCloseRound

@onready var resolved_controls = $GameplayContainer/MainVBox/BottomPanel/Margin/ResolvedControls
@onready var btn_skip_to_end = $GameplayContainer/MainVBox/BottomPanel/Margin/ResolvedControls/BtnSkipToEnd
@onready var btn_next_video = $GameplayContainer/MainVBox/BottomPanel/Margin/ResolvedControls/BtnNextVideo

# Winner Overlay
@onready var winner_overlay = $MinigameWinnerOverlay

func _ready():
	# Keine Hintergrundmusik: Audio kommt ausschließlich aus den Kochvideos
	AudioManager.stop_music(0.3)
	randomize()

	NetworkManager.message_received.connect(_on_network_message)
	NetworkManager.client_connected.connect(_on_client_connected)

	if not AudioManager.music_settings_changed.is_connected(_on_music_settings_changed):
		AudioManager.music_settings_changed.connect(_on_music_settings_changed)

	if video_player:
		video_player.loop = false
		video_player.autoplay = false
		_sync_video_audio_volume()
		video_player.finished.connect(_on_video_finished)

	_init_teams()
	_init_scores()
	_connect_ui_signals()
	_connect_buttons_sfx(self)

	# Initialer Zustand: Erklärseite aktiv
	current_phase = GamePhase.INTRO
	if bg_tilemap:
		bg_tilemap.visible = true
	if gameplay_bg:
		gameplay_bg.visible = false
		_ensure_gameplay_bg_texture()
	if gameplay_dim:
		gameplay_dim.visible = false
	intro_container.visible = true
	gameplay_container.visible = false
	if winner_overlay:
		winner_overlay.visible = false
	if pixel_back_btn:
		pixel_back_btn.visible = true

	_setup_intro_scroll()

	var cache_service: Node = _get_cache_service()
	if cache_service != null:
		if not cache_service.video_cached.is_connected(_on_cache_video_ready):
			cache_service.video_cached.connect(_on_cache_video_ready)
		cache_service.start_prewarm_all(3)
		video_pool = cache_service.scan_videos()
		available_videos = video_pool.duplicate()
		available_videos.shuffle()

	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Kahlung mit Luca",
		"message": "Erkläre die Regeln... Warten auf Start."
	})

func _exit_tree():
	_is_exiting = true
	if is_instance_valid(video_player):
		video_player.stop()
	if AudioManager.music_settings_changed.is_connected(_on_music_settings_changed):
		AudioManager.music_settings_changed.disconnect(_on_music_settings_changed)
	var cache_service: Node = _get_cache_service(false)
	if cache_service != null and cache_service.video_cached.is_connected(_on_cache_video_ready):
		cache_service.video_cached.disconnect(_on_cache_video_ready)

func _sync_video_audio_volume():
	if not is_instance_valid(video_player):
		return
	if AudioManager.music_muted:
		video_player.volume = 0.0
	else:
		video_player.volume_db = clampf(AudioManager.volume_music, -80.0, 24.0)

func _on_music_settings_changed(_vol_db: float, _muted: bool):
	_sync_video_audio_volume()

func _get_cache_service(create_fallback: bool = true) -> Node:
	if NetworkManager.kahlung_video_cache != null and is_instance_valid(NetworkManager.kahlung_video_cache):
		return NetworkManager.kahlung_video_cache
	if not create_fallback:
		return _local_cache_fallback
	if _local_cache_fallback == null or not is_instance_valid(_local_cache_fallback):
		_local_cache_fallback = KahlungVideoCacheScript.new()
		_local_cache_fallback.name = "LocalKahlungVideoCache"
		add_child(_local_cache_fallback)
	return _local_cache_fallback

func _ensure_gameplay_bg_texture():
	if not gameplay_bg or gameplay_bg.texture != null:
		return
	var tex = null
	if ResourceLoader.exists("res://assets/minigames/kahlung_mit_luca/kahlung_mit_luca_bg.jpg"):
		tex = load("res://assets/minigames/kahlung_mit_luca/kahlung_mit_luca_bg.jpg")
	if not tex:
		var global_p = ProjectSettings.globalize_path("res://assets/minigames/kahlung_mit_luca/kahlung_mit_luca_bg.jpg")
		if FileAccess.file_exists(global_p):
			var img = Image.load_from_file(global_p)
			if img:
				tex = ImageTexture.create_from_image(img)
	if tex:
		gameplay_bg.texture = tex

func _setup_intro_scroll():
	var scroll_area = get_node_or_null("IntroContainer/VBox/ScrollArea")
	var inst_lbl = get_node_or_null("IntroContainer/VBox/ScrollArea/InstructionContainer/Instruction")
	if scroll_area and inst_lbl:
		await get_tree().process_frame
		if is_instance_valid(inst_lbl) and is_instance_valid(scroll_area):
			var content_h = inst_lbl.get_minimum_size().y + 8.0
			scroll_area.custom_minimum_size.y = clampf(content_h, 80.0, 480.0)

func _init_teams():
	if NetworkManager.computed_teams.is_empty() and not NetworkManager.player_sessions.is_empty():
		NetworkManager.compute_teams()
	teams_cache = NetworkManager.computed_teams.duplicate()
	if teams_cache.is_empty():
		teams_cache = [
			{
				"name": "Team Rot",
				"color": Color(0.95, 0.28, 0.28),
				"players": [{"name": "Spieler 1", "id": 1, "character": "Cedric"}]
			},
			{
				"name": "Team Blau",
				"color": Color(0.25, 0.6, 1.0),
				"players": [{"name": "Spieler 2", "id": 2, "character": "Anna"}]
			}
		]

func _init_scores():
	team_scores.clear()
	for team in teams_cache:
		team_scores[team["name"]] = 0
	_update_score_ui()

func _update_score_ui():
	for child in score_container.get_children():
		child.queue_free()

	for team in teams_cache:
		var team_name = team["name"]
		var team_color = team["color"]
		var score = team_scores.get(team_name, 0)

		var badge = PanelContainer.new()
		var badge_style = StyleBoxFlat.new()
		badge_style.bg_color = Color(0.08, 0.09, 0.14, 0.92)
		badge_style.set_border_width_all(2)
		badge_style.border_color = team_color
		badge_style.set_corner_radius_all(8)
		badge_style.content_margin_left = 12.0
		badge_style.content_margin_right = 12.0
		badge_style.content_margin_top = 6.0
		badge_style.content_margin_bottom = 6.0
		badge.add_theme_stylebox_override("panel", badge_style)

		var hbox = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)

		var dot = ColorRect.new()
		dot.custom_minimum_size = Vector2(14, 14)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = team_color
		hbox.add_child(dot)

		var lbl_name = Label.new()
		lbl_name.text = team_name
		lbl_name.add_theme_color_override("font_color", team_color)
		lbl_name.add_theme_font_size_override("font_size", 22)
		lbl_name.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.96))
		lbl_name.add_theme_constant_override("outline_size", 8)
		hbox.add_child(lbl_name)

		var sep = VSeparator.new()
		hbox.add_child(sep)

		var lbl_pts = Label.new()
		lbl_pts.text = "%d / %d Pkt" % [score, POINTS_TO_WIN]
		if score < 0:
			lbl_pts.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))
		else:
			lbl_pts.add_theme_color_override("font_color", Color.WHITE)
		lbl_pts.add_theme_font_size_override("font_size", 22)
		lbl_pts.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.96))
		lbl_pts.add_theme_constant_override("outline_size", 8)
		hbox.add_child(lbl_pts)

		badge.add_child(hbox)
		score_container.add_child(badge)

func _connect_ui_signals():
	if start_game_button:
		start_game_button.pressed.connect(_on_start_game_pressed)
	if btn_rescan_videos:
		btn_rescan_videos.pressed.connect(_on_rescan_videos_pressed)
	if btn_start_video:
		btn_start_video.pressed.connect(_on_start_video_pressed)
	if btn_toggle_pause:
		btn_toggle_pause.pressed.connect(_on_toggle_pause_pressed)
	if btn_close_round:
		btn_close_round.pressed.connect(_on_close_round_pressed)
	if btn_buzzed_close_round:
		btn_buzzed_close_round.pressed.connect(_on_close_round_pressed)
	if btn_correct:
		btn_correct.pressed.connect(_on_eval_correct_pressed)
	if btn_wrong:
		btn_wrong.pressed.connect(_on_eval_wrong_pressed)
	if btn_skip_to_end:
		btn_skip_to_end.pressed.connect(_on_skip_to_end_pressed)
	if btn_next_video:
		btn_next_video.pressed.connect(_on_next_video_pressed)

func _on_start_game_pressed():
	AudioManager.stop_music(0.3)

	if bg_tilemap:
		bg_tilemap.visible = false
	if gameplay_bg:
		_ensure_gameplay_bg_texture()
		gameplay_bg.visible = true
	if gameplay_dim:
		gameplay_dim.visible = true
	if pixel_back_btn:
		pixel_back_btn.visible = true

	intro_container.visible = false
	gameplay_container.visible = true
	current_round = 1
	_start_or_show_pool()

func _on_rescan_videos_pressed():
	_reload_and_start()

func _start_or_show_pool():
	if video_pool.is_empty():
		_reload_and_start()
		return
	empty_folder_overlay.visible = false
	_start_new_round()

func _reload_and_start():
	var cache_service: Node = _get_cache_service()
	cache_service.start_prewarm_all(3)
	video_pool = cache_service.scan_videos()
	available_videos = video_pool.duplicate()
	available_videos.shuffle()

	if video_pool.is_empty():
		_show_empty_folder_state()
		return

	empty_folder_overlay.visible = false
	_start_new_round()

# ==============================================================================
# LEERZUSTAND & RUNDENAUSWAHL
# ==============================================================================

func _show_empty_folder_state():
	current_phase = GamePhase.INTRO
	_waiting_cache_abs = ""
	_ready_video_path = ""
	pending_winning_team = {}
	if video_player:
		video_player.stop()
		video_player.visible = false
	if last_frame_rect:
		last_frame_rect.visible = false
	if ready_overlay:
		ready_overlay.visible = false
	buzzed_shield_overlay.visible = false
	empty_folder_overlay.visible = true
	empty_title_label.text = "KEINE VIDEOS GEFUNDEN"
	btn_rescan_videos.visible = true

	var folder_hint: String = "assets/minigames/kahlung_mit_luca/videos/"
	empty_message_label.text = "Lege deine .mp4 Kochvideos im Querformat in folgendem Ordner ab:\n%s\n\nDer Dateiname (z. B. Ratatouille.mp4) wird bei der Auflösung als Gericht angezeigt." % folder_hint

	playing_controls.visible = true
	buzzed_controls.visible = false
	resolved_controls.visible = false
	btn_toggle_pause.visible = false
	btn_close_round.visible = false
	status_label.text = "Warte auf Videos im Ordner assets/minigames/kahlung_mit_luca/videos/"

	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Kahlung mit Luca",
		"message": "Warten auf Kochvideos..."
	})

# ==============================================================================
# RUNDENSTEUERUNG & VIDEO-ABLAUF
# ==============================================================================

func _pop_next_video_item(cache_service: Node) -> Dictionary:
	if available_videos.is_empty():
		available_videos = video_pool.duplicate()
		available_videos.shuffle()
	for i in range(available_videos.size()):
		var candidate: Dictionary = available_videos[i]
		if cache_service.is_cached(candidate):
			available_videos.remove_at(i)
			return candidate
	return available_videos.pop_front()

func _start_new_round():
	AudioManager.stop_music(0.2)
	_waiting_cache_abs = ""
	_ready_video_path = ""

	if bg_tilemap:
		bg_tilemap.visible = false
	if gameplay_bg:
		gameplay_bg.visible = true
	if gameplay_dim:
		gameplay_dim.visible = true

	locked_teams_this_video.clear()
	pending_winning_team = {}
	buzzed_player_id = -1
	buzzed_team_name = ""
	buzzed_player_name = ""
	video_finished_on_last_frame = false
	is_gm_paused = false
	_cached_frame_image = null
	_frame_cache_timer = 0.0
	_aspect_locked = false

	round_label.text = "VIDEO %d" % current_round
	solution_label.text = "Was wird hier gekocht?"
	solution_label.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0, 1.0))
	solution_label.visible = true

	empty_folder_overlay.visible = false
	if ready_overlay:
		ready_overlay.visible = false
	buzzed_shield_overlay.visible = false
	last_frame_rect.visible = false
	last_frame_rect.texture = null
	aspect_container.ratio = 16.0 / 9.0

	var cache_service: Node = _get_cache_service()
	current_video_item = _pop_next_video_item(cache_service)
	var playable: String = cache_service.get_playable_path(current_video_item)
	if not playable.is_empty():
		cache_service.prioritize_item(current_video_item, 3)
		_enter_ready_to_play(playable)
		return

	# Video wird gerade mit Priorität im Hintergrund vorbereitet
	var cache: Dictionary = cache_service.build_cache_paths(current_video_item)
	_waiting_cache_abs = str(cache.get("abs", ""))
	cache_service.prioritize_item(current_video_item, 3)

	current_phase = GamePhase.LOADING
	if video_player:
		video_player.stop()
		video_player.visible = false

	empty_title_label.text = "VIDEO WIRD GELADEN..."
	empty_message_label.text = "Das Kochvideo wird einmalig für die Wiedergabe vorbereitet. Bitte kurz warten!"
	btn_rescan_videos.visible = false
	empty_folder_overlay.visible = true

	playing_controls.visible = true
	buzzed_controls.visible = false
	resolved_controls.visible = false
	btn_toggle_pause.visible = false
	btn_close_round.visible = false
	status_label.text = "Video %d wird vorbereitet..." % current_round

	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Kahlung mit Luca",
		"message": "Video wird geladen..."
	})

func _on_cache_video_ready(abs_cache: String, res_cache: String, error_msg: String):
	if _is_exiting or current_phase != GamePhase.LOADING:
		return
	if abs_cache != _waiting_cache_abs:
		return

	_waiting_cache_abs = ""
	if not error_msg.is_empty() or res_cache.is_empty():
		current_phase = GamePhase.INTRO
		empty_title_label.text = "VIDEO KONNTE NICHT GELADEN WERDEN"
		empty_message_label.text = error_msg
		btn_rescan_videos.visible = true
		empty_folder_overlay.visible = true
		status_label.text = "Fehler beim Vorbereiten des Videos."
		return

	_enter_ready_to_play(res_cache)

func _enter_ready_to_play(playable_path: String):
	current_phase = GamePhase.READY_TO_PLAY
	_ready_video_path = playable_path

	if video_player:
		video_player.stop()
		video_player.visible = false
	if last_frame_rect:
		last_frame_rect.visible = false

	empty_folder_overlay.visible = false
	buzzed_shield_overlay.visible = false
	if ready_overlay:
		ready_overlay.visible = true
	if ready_title_label:
		ready_title_label.text = "VIDEO %d BEREIT" % current_round
	if ready_subtitle_label:
		ready_subtitle_label.text = "Klicke auf Video starten, sobald alle Teams bereit sind."

	playing_controls.visible = true
	buzzed_controls.visible = false
	resolved_controls.visible = false
	btn_toggle_pause.visible = false
	btn_close_round.visible = false
	status_label.text = "Video %d ist bereit! Starte das Video, wenn alle bereit sind." % current_round

	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Kahlung mit Luca",
		"message": "Gleich geht es los! Schau auf den Hauptbildschirm."
	})

func _on_start_video_pressed():
	if current_phase != GamePhase.READY_TO_PLAY or _ready_video_path.is_empty():
		return
	var target_path: String = _ready_video_path
	_ready_video_path = ""
	if ready_overlay:
		ready_overlay.visible = false
	_begin_video_playback(target_path)

func _begin_video_playback(video_path: String):
	current_phase = GamePhase.PLAYING
	empty_folder_overlay.visible = false
	if ready_overlay:
		ready_overlay.visible = false
	buzzed_shield_overlay.visible = false

	playing_controls.visible = true
	buzzed_controls.visible = false
	resolved_controls.visible = false
	btn_toggle_pause.visible = true
	btn_toggle_pause.text = "Video pausieren"
	btn_close_round.visible = true
	status_label.text = "Buzzer aktiv! Wer erkennt zuerst, was gekocht wird?"

	_play_stream_from_path(video_path)
	_broadcast_buzzer_state()

func _play_stream_from_path(video_path: String):
	var global_video_path := ProjectSettings.globalize_path(video_path)

	var stream := VideoStreamTheora.new()
	if FileAccess.file_exists(video_path):
		stream.file = video_path
	elif FileAccess.file_exists(global_video_path):
		stream.file = global_video_path
	else:
		status_label.text = "Videodatei konnte nicht geladen werden: %s" % video_path
		return

	video_player.stop()
	video_player.stream = stream
	video_player.loop = false
	video_player.paused = false
	_sync_video_audio_volume()
	video_player.visible = true
	video_player.play()

func _process(delta: float):
	if (current_phase != GamePhase.PLAYING and current_phase != GamePhase.RESOLVED) or video_finished_on_last_frame:
		return
	if not is_instance_valid(video_player) or not video_player.is_playing() or video_player.paused:
		return

	_frame_cache_timer += delta
	if _cached_frame_image == null or _frame_cache_timer >= FRAME_CACHE_INTERVAL:
		_capture_current_video_frame()
		_frame_cache_timer = 0.0

func _capture_current_video_frame():
	if not is_instance_valid(video_player):
		return
	var vtex: Texture2D = video_player.get_video_texture()
	if vtex == null:
		return
	var w: int = vtex.get_width()
	var h: int = vtex.get_height()
	if w <= 0 or h <= 0:
		return

	if not _aspect_locked and aspect_container:
		aspect_container.ratio = clampf(float(w) / float(h), 0.5, 3.0)
		_aspect_locked = true

	var img: Image = vtex.get_image()
	if img != null and not img.is_empty():
		_cached_frame_image = img

func _show_final_video_frame(allow_extract: bool = true):
	var cache_service: Node = _get_cache_service()
	var final_tex: Texture2D = null
	if cache_service != null:
		if allow_extract:
			final_tex = cache_service.get_or_extract_last_frame_texture(current_video_item)
		else:
			final_tex = cache_service.get_cached_last_frame_texture(current_video_item)

	if final_tex == null and _cached_frame_image != null and not _cached_frame_image.is_empty():
		final_tex = ImageTexture.create_from_image(_cached_frame_image)

	if final_tex != null and last_frame_rect:
		var tw: int = final_tex.get_width()
		var th: int = final_tex.get_height()
		if tw > 0 and th > 0 and aspect_container:
			aspect_container.ratio = clampf(float(tw) / float(th), 0.5, 3.0)
			_aspect_locked = true
		last_frame_rect.texture = final_tex
		last_frame_rect.visible = true

	if video_player:
		video_player.visible = false

func _on_video_finished():
	if current_phase != GamePhase.PLAYING and current_phase != GamePhase.BUZZED and current_phase != GamePhase.RESOLVED:
		return

	video_finished_on_last_frame = true
	_capture_current_video_frame()
	_show_final_video_frame(current_phase == GamePhase.RESOLVED)

	if btn_toggle_pause:
		btn_toggle_pause.visible = false

	if current_phase == GamePhase.PLAYING:
		status_label.text = "Video beendet: Das letzte Bild bleibt stehen. Drückt den Buzzer, wenn ihr die Antwort wisst!"
	elif current_phase == GamePhase.RESOLVED:
		if btn_skip_to_end:
			btn_skip_to_end.visible = false
		if btn_next_video:
			btn_next_video.visible = true

func _on_toggle_pause_pressed():
	if current_phase != GamePhase.PLAYING or video_finished_on_last_frame:
		return
	is_gm_paused = not is_gm_paused
	if video_player:
		video_player.paused = is_gm_paused
	if is_gm_paused:
		btn_toggle_pause.text = "Video fortsetzen"
		status_label.text = "Video vom Spielleiter pausiert. Buzzer bleiben aktiv!"
	else:
		btn_toggle_pause.text = "Video pausieren"
		status_label.text = "Buzzer aktiv! Wer erkennt zuerst, was gekocht wird?"

# ==============================================================================
# BUZZER & NETZWERK
# ==============================================================================

func _on_network_message(player_id: int, data: Dictionary):
	var msg_type = data.get("type", "")
	if msg_type == "buzz":
		if current_phase == GamePhase.PLAYING and buzzed_player_id == -1:
			var team = _get_team_for_player(player_id)
			var team_name = team.get("name", "")
			if team_name in locked_teams_this_video:
				return
			_handle_buzz(player_id, team)

func _handle_buzz(player_id: int, team: Dictionary):
	current_phase = GamePhase.BUZZED
	buzzed_player_id = player_id
	buzzed_team_name = team.get("name", "Einzelspieler")

	var p_name = "Spieler"
	var p_char = "Cedric"
	if NetworkManager.player_sessions.has(player_id):
		p_name = NetworkManager.player_sessions[player_id].get("name", "Spieler")
		p_char = NetworkManager.player_sessions[player_id].get("character", "Cedric")
	buzzed_player_name = p_name

	AudioManager.play_sfx("button_press")

	# Video sofort anhalten und mit Sichtschutz verdecken
	_capture_current_video_frame()
	if video_player and not video_finished_on_last_frame:
		video_player.paused = true
	buzzed_shield_overlay.visible = true

	NetworkManager.broadcast({
		"type": "buzzer_locked",
		"player_name": p_name,
		"team_name": buzzed_team_name
	})

	playing_controls.visible = false
	buzzed_controls.visible = true
	resolved_controls.visible = false

	buzzed_player_label.text = p_name
	buzzed_team_label.text = buzzed_team_name
	buzzed_team_label.add_theme_color_override("font_color", team.get("color", Color.WHITE))

	if p_char != "" and NetworkManager.character_textures.has(p_char):
		buzzed_char_icon.texture = NetworkManager.character_textures[p_char]
		buzzed_char_icon.visible = true
	else:
		buzzed_char_icon.visible = false

func _on_eval_correct_pressed():
	AudioManager.play_sfx("confetti_pop")

	team_scores[buzzed_team_name] = team_scores.get(buzzed_team_name, 0) + 1
	_update_score_ui()

	if team_scores[buzzed_team_name] >= POINTS_TO_WIN:
		pending_winning_team = _get_team_by_name(buzzed_team_name)
	else:
		pending_winning_team = {}

	_resolve_current_video(true)

func _on_eval_wrong_pressed():
	AudioManager.play_sfx("missed_punch")

	if not buzzed_team_name in locked_teams_this_video:
		locked_teams_this_video.append(buzzed_team_name)

	var remaining_teams = 0
	for t in teams_cache:
		if not t["name"] in locked_teams_this_video:
			remaining_teams += 1

	buzzed_player_id = -1
	buzzed_team_name = ""
	buzzed_player_name = ""
	current_phase = GamePhase.PLAYING
	buzzed_shield_overlay.visible = false

	if not video_finished_on_last_frame and video_player and not is_gm_paused:
		video_player.paused = false

	playing_controls.visible = true
	buzzed_controls.visible = false
	resolved_controls.visible = false
	btn_toggle_pause.visible = not video_finished_on_last_frame

	if remaining_teams <= 0:
		locked_teams_this_video.clear()
		status_label.text = "Alle Teams lagen falsch! Alle Buzzer sind wieder freigeschaltet!"
	else:
		status_label.text = "Falsch! Das Video läuft weiter für die übrigen Teams."

	if video_finished_on_last_frame:
		status_label.text += " (Letztes Bild bleibt stehen.)"

	_broadcast_buzzer_state()

func _on_close_round_pressed():
	_resolve_current_video(false)

func _resolve_current_video(continue_video: bool = false):
	current_phase = GamePhase.RESOLVED
	buzzed_shield_overlay.visible = false

	var title: String = current_video_item.get("title", "Unbekanntes Gericht")
	solution_label.text = "Lösung: %s" % title
	solution_label.add_theme_color_override("font_color", Color(0.35, 1.0, 0.55, 1.0))
	solution_label.visible = true

	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Kahlung mit Luca",
		"message": "Auflösung: %s" % title
	})

	playing_controls.visible = false
	buzzed_controls.visible = false
	resolved_controls.visible = true
	if btn_next_video:
		btn_next_video.text = "SIEGEREHRUNG" if not pending_winning_team.is_empty() else "WEITER"

	if continue_video and not video_finished_on_last_frame and video_player != null:
		if last_frame_rect:
			last_frame_rect.visible = false
		video_player.visible = true
		video_player.paused = false
		_sync_video_audio_volume()
		if btn_skip_to_end:
			btn_skip_to_end.visible = true
		if btn_next_video:
			btn_next_video.visible = false
	else:
		video_finished_on_last_frame = true
		_capture_current_video_frame()
		if video_player:
			video_player.stop()
		_show_final_video_frame(true)
		if btn_skip_to_end:
			btn_skip_to_end.visible = false
		if btn_next_video:
			btn_next_video.visible = true

func _on_skip_to_end_pressed():
	if current_phase != GamePhase.RESOLVED:
		return
	video_finished_on_last_frame = true
	_capture_current_video_frame()
	if video_player:
		video_player.stop()
	_show_final_video_frame(true)
	if btn_skip_to_end:
		btn_skip_to_end.visible = false
	if btn_next_video:
		btn_next_video.visible = true

func _on_next_video_pressed():
	if not pending_winning_team.is_empty():
		var winner: Dictionary = pending_winning_team
		pending_winning_team = {}
		_trigger_victory(winner)
		return
	current_round += 1
	_start_new_round()

func _broadcast_buzzer_state():
	for pid in NetworkManager.player_sessions.keys():
		var p_team = _get_team_for_player(pid)
		var t_name = p_team.get("name", "")
		if t_name in locked_teams_this_video:
			NetworkManager.send_to_player(pid, {
				"type": "state_change",
				"state": "inactive",
				"title": "BUZZER GESPERRT",
				"message": "Falsche Antwort! Dein Team ist gesperrt, bis alle anderen Teams geraten haben."
			})
		else:
			NetworkManager.send_to_player(pid, {
				"type": "state_change",
				"state": "buzzer",
				"game": "kahlung_mit_luca",
				"round": current_round
			})
			NetworkManager.send_to_player(pid, {
				"type": "buzzer_unlocked"
			})

func _on_client_connected(player_id: int, _player_name: String = ""):
	if current_phase == GamePhase.INTRO or current_phase == GamePhase.LOADING or current_phase == GamePhase.READY_TO_PLAY or current_phase == GamePhase.RESOLVED:
		NetworkManager.send_to_player(player_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "Kahlung mit Luca",
			"message": "Warten auf nächste Runde..."
		})
	elif current_phase == GamePhase.PLAYING:
		var p_team = _get_team_for_player(player_id)
		if p_team.get("name") in locked_teams_this_video:
			NetworkManager.send_to_player(player_id, {
				"type": "state_change",
				"state": "inactive",
				"title": "BUZZER GESPERRT",
				"message": "Falsche Antwort! Dein Team ist gesperrt, bis alle anderen Teams geraten haben."
			})
		else:
			NetworkManager.send_to_player(player_id, {
				"type": "state_change",
				"state": "buzzer",
				"game": "kahlung_mit_luca",
				"round": current_round
			})
			NetworkManager.send_to_player(player_id, {
				"type": "buzzer_unlocked"
			})
	elif current_phase == GamePhase.BUZZED:
		var p_team = _get_team_for_player(player_id)
		if p_team.get("name") in locked_teams_this_video:
			NetworkManager.send_to_player(player_id, {
				"type": "state_change",
				"state": "inactive",
				"title": "BUZZER GESPERRT",
				"message": "Falsche Antwort! Dein Team ist gesperrt."
			})
		else:
			NetworkManager.send_to_player(player_id, {
				"type": "state_change",
				"state": "buzzer",
				"game": "kahlung_mit_luca",
				"round": current_round
			})
			NetworkManager.send_to_player(player_id, {
				"type": "buzzer_locked",
				"player_name": buzzed_player_name,
				"team_name": buzzed_team_name
			})

# ==============================================================================
# SIEG & TURNIERWERTUNG
# ==============================================================================

func _trigger_victory(winning_team: Dictionary):
	current_phase = GamePhase.VICTORY
	if is_instance_valid(video_player):
		video_player.paused = true

	var points = 2
	if winning_team != null and NetworkManager.current_minigame_index != -1:
		if NetworkManager.current_selecting_team_color == winning_team.get("color"):
			points = 3

		NetworkManager.minigame_winners[NetworkManager.current_minigame_index] = {
			"color": winning_team.get("color"),
			"points": points,
			"selecting_color": NetworkManager.current_selecting_team_color
		}

		for p in winning_team.get("players", []):
			var pid = _get_player_id(p)
			if pid != -1 and NetworkManager.player_sessions.has(pid):
				NetworkManager.player_sessions[pid]["score"] += points

	if winner_overlay:
		winner_overlay.visible = true
		winner_overlay.setup_winner(winning_team, points)

# ==============================================================================
# HELPER FUNKTIONEN
# ==============================================================================

func _get_team_for_player(player_id: int) -> Dictionary:
	for team in teams_cache:
		for p in team.get("players", []):
			if _get_player_id(p) == player_id:
				return team
	return {"name": "Einzelspieler", "color": Color(0.9, 0.8, 0.2), "players": []}

func _get_team_by_name(team_name: String) -> Dictionary:
	for team in teams_cache:
		if team.get("name") == team_name:
			return team
	return {}

func _get_player_id(player_dict: Dictionary) -> int:
	if player_dict.has("id"):
		return int(player_dict["id"])
	elif player_dict.has("peer_id"):
		return int(player_dict["peer_id"])
	return -1

func _connect_buttons_sfx(node: Node):
	if node is Button:
		node.pressed.connect(func(): AudioManager.play_sfx("button_press"))
	for child in node.get_children():
		_connect_buttons_sfx(child)
