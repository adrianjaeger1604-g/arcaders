extends Control

const CARD_SCENE: PackedScene = preload("res://scenes/minigames/QuizParticipantCard.tscn")

const TOTAL_ROUNDS: int = 5
const TAP_TIMEOUT_SEC: float = 35.0
const LISTEN_END_HOLD_SEC: float = 0.85
const SAMPLE_RATE: int = 44100

const PATTERN_POOL: Array[Dictionary] = [
	# Tier 1: 4 Schläge (Sichtbar in Runde 1)
	{ "name": "Stadion-Klatsch", "tier": 1, "count_in_ms": 480, "beats_ms": [0, 480, 960, 1440] },
	{ "name": "Kurzer Galopp", "tier": 1, "count_in_ms": 480, "beats_ms": [0, 260, 520, 1020] },
	{ "name": "Walzer-Tupfer", "tier": 1, "count_in_ms": 500, "beats_ms": [0, 500, 750, 1250] },
	{ "name": "Türklopfer", "tier": 1, "count_in_ms": 460, "beats_ms": [0, 240, 680, 1120] },

	# Tier 2: 5 Schläge (Sichtbar in Runde 2)
	{ "name": "Fünfer-Kick", "tier": 2, "count_in_ms": 460, "beats_ms": [0, 440, 880, 1100, 1540] },
	{ "name": "Klassik-Klopfer", "tier": 2, "count_in_ms": 440, "beats_ms": [0, 420, 630, 840, 1260] },
	{ "name": "Synkopen-Sprung", "tier": 2, "count_in_ms": 460, "beats_ms": [0, 460, 690, 1150, 1610] },
	{ "name": "Rock-Intro", "tier": 2, "count_in_ms": 460, "beats_ms": [0, 230, 460, 920, 1380] },

	# Tier 3: 6 Schläge (Blind ab Runde 3)
	{ "name": "Samba-Puls", "tier": 3, "count_in_ms": 440, "beats_ms": [0, 320, 640, 800, 1120, 1440] },
	{ "name": "Doppel-Klopfer", "tier": 3, "count_in_ms": 440, "beats_ms": [0, 220, 640, 860, 1280, 1720] },
	{ "name": "Bossa-Echo", "tier": 3, "count_in_ms": 430, "beats_ms": [0, 400, 800, 1000, 1400, 1600] },
	{ "name": "Funk-Groove", "tier": 3, "count_in_ms": 440, "beats_ms": [0, 440, 660, 880, 1320, 1540] },

	# Tier 4: 7 Schläge (Blind in Runde 4)
	{ "name": "Siebener-Takt", "tier": 4, "count_in_ms": 420, "beats_ms": [0, 360, 720, 900, 1260, 1620, 1980] },
	{ "name": "Herzschlag-Rush", "tier": 4, "count_in_ms": 420, "beats_ms": [0, 200, 580, 780, 1160, 1360, 1760] },
	{ "name": "Tresillo-Extra", "tier": 4, "count_in_ms": 420, "beats_ms": [0, 340, 680, 910, 1250, 1590, 1930] },

	# Tier 5: 8 Schläge (Blind in Runde 5 & Deathmatch)
	{ "name": "Meister-Break", "tier": 5, "count_in_ms": 420, "beats_ms": [0, 220, 440, 880, 1100, 1320, 1540, 1980] },
	{ "name": "Disco-Achter", "tier": 5, "count_in_ms": 400, "beats_ms": [0, 380, 570, 950, 1140, 1520, 1710, 2090] },
	{ "name": "Endboss-Solo", "tier": 5, "count_in_ms": 400, "beats_ms": [0, 210, 420, 740, 950, 1270, 1480, 1900] }
]

enum RoundPhase {
	INTRO,
	COUNT_IN,
	LISTENING,
	TAPPING,
	REVEAL,
	VICTORY
}

var current_phase: RoundPhase = RoundPhase.INTRO
var round_num: int = 0
var is_deathmatch: bool = false
var deathmatch_round: int = 0

var current_pattern: Dictionary = {}
var is_blind_round: bool = false
var used_pattern_names: Array[String] = []

var _count_in_step: int = 0
var _count_in_timer: float = 0.0
var _listen_elapsed_ms: float = 0.0
var _listen_beat_idx: int = 0
var _listen_done_wait: float = 0.0
var _flash_beat_idx: int = -1
var _flash_alpha: float = 0.0

var _tap_time_left: float = TAP_TIMEOUT_SEC
var _last_displayed_sec: int = -1

var _replay_active: bool = false
var _replay_label: String = ""
var _replay_beats_ms: Array[int] = []
var _replay_is_original: bool = true
var _replay_elapsed_ms: float = 0.0
var _replay_next_idx: int = 0
var _replay_total_ms: float = 1500.0

var _wav_count_tick: AudioStreamWAV = null
var _wav_beat_hit: AudioStreamWAV = null
var _wav_team_hit: AudioStreamWAV = null
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_pool_idx: int = 0

var team_order: Array[String] = []
var team_states: Dictionary = {}
var player_cards: Array[Dictionary] = []
var player_card_by_id: Dictionary = {}
var _tex_cache: Dictionary = {}

@onready var bg_tilemap = get_node_or_null("BackgroundTileMap")
@onready var gameplay_bg = get_node_or_null("GameplayBg")
@onready var gameplay_dim = get_node_or_null("GameplayDim")
@onready var pixel_back_btn = get_node_or_null("PixelBackButton")

@onready var intro_container = $IntroContainer
@onready var start_game_button = $IntroContainer/VBox/StartGameButton

@onready var gameplay_container = $GameplayContainer
@onready var score_container = $GameplayContainer/MainVBox/ScoreContainer
@onready var round_label = $GameplayContainer/MainVBox/StagePanel/Margin/StageVBox/RoundHeader/RoundLabel
@onready var mode_badge = $GameplayContainer/MainVBox/StagePanel/Margin/StageVBox/RoundHeader/ModeBadge
@onready var pattern_label = $GameplayContainer/MainVBox/StagePanel/Margin/StageVBox/RoundHeader/PatternLabel
@onready var rhythm_canvas = $GameplayContainer/MainVBox/StagePanel/Margin/StageVBox/RhythmCanvas
@onready var replay_bar = $GameplayContainer/MainVBox/StagePanel/Margin/StageVBox/ReplayBar
@onready var cards_container = $GameplayContainer/MainVBox/CardsContainer
@onready var status_label = $GameplayContainer/MainVBox/BottomPanel/Margin/HBox/StatusLabel
@onready var timer_label = $GameplayContainer/MainVBox/BottomPanel/Margin/HBox/TimerLabel
@onready var btn_replay_pattern = $GameplayContainer/MainVBox/BottomPanel/Margin/HBox/RightActions/BtnReplayPattern
@onready var btn_continue = $GameplayContainer/MainVBox/BottomPanel/Margin/HBox/RightActions/BtnContinue
@onready var winner_overlay = get_node_or_null("MinigameWinnerOverlay")

func _ready():
	randomize()
	_build_audio_synth_clips()
	_init_teams()
	_build_cards_ui()
	_connect_buttons_sfx(self)

	NetworkManager.message_received.connect(_on_network_message)
	NetworkManager.client_connected.connect(_on_client_connected)

	if start_game_button:
		start_game_button.pressed.connect(_on_start_game_pressed)
	if btn_replay_pattern:
		btn_replay_pattern.pressed.connect(_on_replay_pattern_pressed)
	if btn_continue:
		btn_continue.pressed.connect(_on_continue_pressed)
	if rhythm_canvas:
		rhythm_canvas.draw.connect(_on_rhythm_canvas_draw)
		rhythm_canvas.resized.connect(func(): rhythm_canvas.queue_redraw())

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
		"title": "Rhythmus-Echo",
		"message": "Lest die Regeln! Gleich startet der Taktgeber."
	})

func _exit_tree():
	if NetworkManager.message_received.is_connected(_on_network_message):
		NetworkManager.message_received.disconnect(_on_network_message)
	if NetworkManager.client_connected.is_connected(_on_client_connected):
		NetworkManager.client_connected.disconnect(_on_client_connected)

func _build_audio_synth_clips():
	_wav_count_tick = _synth_tone_wav(0.055, 1120.0, 820.0, 72.0, 0.55, 0.08)
	_wav_beat_hit = _synth_tone_wav(0.145, 240.0, 92.0, 22.0, 0.85, 0.28)
	_wav_team_hit = _synth_tone_wav(0.115, 360.0, 165.0, 28.0, 0.78, 0.22)

	for i in range(4):
		var ap: AudioStreamPlayer = AudioStreamPlayer.new()
		ap.name = "RhythmSfx_%d" % i
		add_child(ap)
		_sfx_pool.append(ap)

func _synth_tone_wav(dur_sec: float, freq_start: float, freq_end: float, decay_rate: float, amp: float, harmonic_mix: float) -> AudioStreamWAV:
	var n_samples: int = maxi(1, int(dur_sec * float(SAMPLE_RATE)))
	var pcm: PackedByteArray = PackedByteArray()
	pcm.resize(n_samples * 2)
	var phase: float = 0.0
	for i in range(n_samples):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = clampf(t / dur_sec, 0.0, 1.0)
		var freq: float = lerpf(freq_start, freq_end, pow(u, 0.55))
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = exp(-t * decay_rate)
		var attack: float = minf(1.0, t / 0.003)
		var sig: float = sin(phase) + sin(phase * 2.0) * harmonic_mix
		var sample: float = clampf(sig * env * attack * amp, -0.98, 0.98)
		pcm.encode_s16(i * 2, clampi(int(sample * 32767.0), -32767, 32767))

	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm
	return wav

func _play_clip(clip: AudioStreamWAV):
	if clip == null or _sfx_pool.is_empty():
		return
	var ap: AudioStreamPlayer = _sfx_pool[_sfx_pool_idx % _sfx_pool.size()]
	_sfx_pool_idx = (_sfx_pool_idx + 1) % _sfx_pool.size()
	ap.stop()
	ap.stream = clip
	ap.play()

func _load_texture_safe(res_path: String) -> Texture2D:
	if res_path.is_empty():
		return null
	if _tex_cache.has(res_path):
		return _tex_cache[res_path]
	if ResourceLoader.exists(res_path):
		var loaded: Resource = ResourceLoader.load(res_path)
		if loaded is Texture2D:
			_tex_cache[res_path] = loaded
			return loaded
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img: Image = Image.new()
		if img.load(abs_path) == OK:
			var itex: ImageTexture = ImageTexture.create_from_image(img)
			_tex_cache[res_path] = itex
			return itex
	return null

func _setup_intro_scroll():
	var scroll_area = get_node_or_null("IntroContainer/VBox/ScrollArea")
	var inst_lbl = get_node_or_null("IntroContainer/VBox/ScrollArea/InstructionContainer/Instruction")
	if scroll_area and inst_lbl:
		await get_tree().process_frame
		if is_instance_valid(inst_lbl) and is_instance_valid(scroll_area):
			var content_h: float = inst_lbl.get_minimum_size().y + 8.0
			scroll_area.custom_minimum_size.y = clampf(content_h, 80.0, 480.0)

func _init_teams():
	team_order.clear()
	team_states.clear()

	var teams: Array = []
	if not NetworkManager.computed_teams.is_empty():
		teams = NetworkManager.computed_teams.duplicate(true)
	else:
		var fallback_names: Array[String] = ["Team Rot", "Team Blau", "Team Grün"]
		var fallback_colors: Array[Color] = [
			Color(0.95, 0.35, 0.35, 1.0),
			Color(0.35, 0.65, 1.0, 1.0),
			Color(0.35, 0.85, 0.45, 1.0)
		]
		var fallback_chars: Array[String] = ["Luca", "Anna", "Janek"]
		for idx in range(fallback_names.size()):
			teams.append({
				"name": fallback_names[idx],
				"color": fallback_colors[idx],
				"players": [{ "id": idx + 1, "name": fallback_chars[idx], "character": fallback_chars[idx] }]
			})

	for t in teams:
		var t_name: String = str(t.get("name", "Team"))
		team_order.append(t_name)
		team_states[t_name] = {
			"team": t,
			"score": 0,
			"in_deathmatch": false,
			"has_submitted": false,
			"submitted_by": "",
			"player_submissions": {},
			"intervals_ms": [],
			"beats_ms": [],
			"avg_err_ms": 999.0,
			"precision_pct": 0
		}

func _build_cards_ui():
	for child in cards_container.get_children():
		child.queue_free()
	player_cards.clear()
	player_card_by_id.clear()

	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		var t_dict: Dictionary = st["team"]
		var t_col: Color = t_dict.get("color", Color.WHITE)
		for p in t_dict.get("players", []):
			var pid: int = _get_player_id(p)
			var p_name: String = str(p.get("name", t_name))
			var char_name: String = str(p.get("character", "Cedric"))

			var card = CARD_SCENE.instantiate()
			card.custom_minimum_size = Vector2(190, 180)
			card.clip_contents = true
			card.disabled = true
			cards_container.add_child(card)
			card.setup(p_name, [char_name], t_col)

			player_cards.append({
				"player_id": pid,
				"player_name": p_name,
				"team_name": t_name,
				"card": card
			})
			if pid != -1:
				player_card_by_id[pid] = card

func _on_start_game_pressed():
	AudioManager.stop_music(0.4)
	if bg_tilemap:
		bg_tilemap.visible = false
	if gameplay_bg:
		var bg_tex: Texture2D = _load_texture_safe("res://assets/minigames/rhythmus_echo/rhythmus_echo_bg.jpg")
		if bg_tex != null:
			gameplay_bg.texture = bg_tex
		gameplay_bg.visible = true
	if gameplay_dim:
		gameplay_dim.visible = true

	intro_container.visible = false
	gameplay_container.visible = true
	if pixel_back_btn:
		pixel_back_btn.visible = true

	round_num = 0
	is_deathmatch = false
	deathmatch_round = 0
	used_pattern_names.clear()
	_start_next_round()

func _pick_pattern_for_tier(target_tier: int) -> Dictionary:
	var pool: Array[Dictionary] = []
	for p in PATTERN_POOL:
		if int(p["tier"]) == target_tier and not (str(p["name"]) in used_pattern_names):
			pool.append(p)
	if pool.is_empty():
		for p in PATTERN_POOL:
			if int(p["tier"]) == target_tier:
				pool.append(p)
	if pool.is_empty():
		pool = PATTERN_POOL.duplicate()
	var chosen: Dictionary = pool[randi() % pool.size()].duplicate(true)
	used_pattern_names.append(str(chosen["name"]))
	return chosen

func _start_next_round():
	if is_deathmatch:
		deathmatch_round += 1
		is_blind_round = true
		current_pattern = _pick_pattern_for_tier(5)
	else:
		round_num += 1
		is_blind_round = (round_num >= 3)
		var tier: int = clampi(round_num, 1, 5)
		current_pattern = _pick_pattern_for_tier(tier)

	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		st["has_submitted"] = false
		st["submitted_by"] = ""
		st["player_submissions"] = {}
		st["intervals_ms"] = []
		st["beats_ms"] = []
		st["avg_err_ms"] = 999.0
		st["precision_pct"] = 0

	_begin_count_in()

func _begin_count_in():
	current_phase = RoundPhase.COUNT_IN
	_replay_active = false
	_count_in_step = 1
	_count_in_timer = float(current_pattern.get("count_in_ms", 450)) / 1000.0
	_flash_beat_idx = -1
	_flash_alpha = 0.0

	_update_scoreboard_ui()
	_update_cards_for_round()
	_update_header_and_buttons()
	_sync_all_phones()
	_play_clip(_wav_count_tick)
	if rhythm_canvas:
		rhythm_canvas.queue_redraw()

func _begin_listening():
	current_phase = RoundPhase.LISTENING
	_listen_elapsed_ms = 0.0
	_listen_beat_idx = 0
	_listen_done_wait = 0.0
	_flash_beat_idx = -1
	_flash_alpha = 0.0
	_update_header_and_buttons()
	if rhythm_canvas:
		rhythm_canvas.queue_redraw()

func _begin_tapping():
	current_phase = RoundPhase.TAPPING
	_tap_time_left = TAP_TIMEOUT_SEC
	_last_displayed_sec = -1
	_flash_beat_idx = -1
	_flash_alpha = 0.0
	_update_header_and_buttons()
	_update_timer_ui()
	_sync_all_phones()
	if rhythm_canvas:
		rhythm_canvas.queue_redraw()

func _process(delta: float):
	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 3.4)
		if rhythm_canvas:
			rhythm_canvas.queue_redraw()

	if current_phase == RoundPhase.COUNT_IN:
		_count_in_timer -= delta
		if _count_in_timer <= 0.0:
			_count_in_step += 1
			if _count_in_step <= 4:
				_count_in_timer += float(current_pattern.get("count_in_ms", 450)) / 1000.0
				_play_clip(_wav_count_tick)
				if rhythm_canvas:
					rhythm_canvas.queue_redraw()
			else:
				_begin_listening()
		return

	if current_phase == RoundPhase.LISTENING:
		var beats: Array = current_pattern.get("beats_ms", [])
		_listen_elapsed_ms += delta * 1000.0
		while _listen_beat_idx < beats.size() and _listen_elapsed_ms >= float(beats[_listen_beat_idx]):
			_play_clip(_wav_beat_hit)
			if not is_blind_round:
				_flash_beat_idx = _listen_beat_idx
				_flash_alpha = 1.0
			_listen_beat_idx += 1
			if rhythm_canvas:
				rhythm_canvas.queue_redraw()

		if _listen_beat_idx >= beats.size():
			_listen_done_wait += delta
			if _listen_done_wait >= LISTEN_END_HOLD_SEC:
				_begin_tapping()
		return

	if current_phase == RoundPhase.TAPPING:
		_tap_time_left = maxf(0.0, _tap_time_left - delta)
		_update_timer_ui()
		if _tap_time_left <= 0.0:
			_reveal_round()
		return

	if current_phase == RoundPhase.REVEAL and _replay_active:
		_replay_elapsed_ms += delta * 1000.0
		while _replay_next_idx < _replay_beats_ms.size() and _replay_elapsed_ms >= float(_replay_beats_ms[_replay_next_idx]):
			_play_clip(_wav_beat_hit if _replay_is_original else _wav_team_hit)
			_flash_beat_idx = _replay_next_idx
			_flash_alpha = 1.0
			_replay_next_idx += 1
		if _replay_elapsed_ms >= _replay_total_ms:
			_replay_active = false
		if rhythm_canvas:
			rhythm_canvas.queue_redraw()

func _on_replay_pattern_pressed():
	if current_phase != RoundPhase.TAPPING:
		return
	_begin_count_in()

func _get_expected_player_ids_for_team(t_name: String) -> Array[int]:
	var out: Array[int] = []
	var t_dict: Dictionary = team_states[t_name]["team"]
	for p in t_dict.get("players", []):
		var pid: int = _get_player_id(p)
		if pid != -1 and not (pid in out):
			out.append(pid)
	return out

func _has_team_all_submitted(t_name: String) -> bool:
	var subs: Dictionary = team_states[t_name].get("player_submissions", {})
	var expected: Array[int] = _get_expected_player_ids_for_team(t_name)
	if expected.is_empty():
		return not subs.is_empty()
	for pid in expected:
		if not subs.has(pid):
			return false
	return true

func _on_network_message(player_id: int, data: Dictionary):
	if current_phase != RoundPhase.TAPPING:
		return
	var msg_type: String = str(data.get("type", ""))
	if msg_type == "rhythmus_rerecord":
		var rr_team: String = _get_team_name_for_player(player_id)
		if rr_team.is_empty() or not team_states.has(rr_team):
			return
		var rr_st: Dictionary = team_states[rr_team]
		if is_deathmatch and not bool(rr_st["in_deathmatch"]):
			return
		var rr_subs: Dictionary = rr_st.get("player_submissions", {})
		if not rr_subs.has(player_id):
			_send_phone_state_for_player(player_id, rr_team, [])
			return
		rr_subs.erase(player_id)
		rr_st["player_submissions"] = rr_subs
		rr_st["has_submitted"] = not rr_subs.is_empty()
		if rr_subs.is_empty():
			rr_st["submitted_by"] = ""
			rr_st["intervals_ms"] = []
			rr_st["beats_ms"] = []
		else:
			var first_key = rr_subs.keys()[0]
			var first_sub: Dictionary = rr_subs[first_key]
			rr_st["submitted_by"] = str(first_sub.get("name", ""))
			rr_st["intervals_ms"] = first_sub.get("intervals_ms", [])
			rr_st["beats_ms"] = first_sub.get("beats_ms", [])
		if player_card_by_id.has(player_id):
			player_card_by_id[player_id].set_custom_answer("Tippt gerade...", 0)
		AudioManager.play_sfx("button_press")
		_send_phone_state_for_player(player_id, rr_team, [])
		if rhythm_canvas:
			rhythm_canvas.queue_redraw()
		return
	if msg_type != "rhythmus_submit":
		return

	var t_name: String = _get_team_name_for_player(player_id)
	if t_name.is_empty() or not team_states.has(t_name):
		return

	var st: Dictionary = team_states[t_name]
	if is_deathmatch and not bool(st["in_deathmatch"]):
		return
	var subs: Dictionary = st.get("player_submissions", {})
	if subs.has(player_id):
		return

	var raw_intervals = data.get("intervals_ms", [])
	if not (raw_intervals is Array):
		return
	var target_beats: Array = current_pattern.get("beats_ms", [])
	var expected_intervals: int = maxi(1, target_beats.size() - 1)
	if (raw_intervals as Array).size() != expected_intervals:
		return

	var clean_intervals: Array[int] = []
	var cum_beats: Array[int] = [0]
	var acc: int = 0
	for iv in raw_intervals:
		var clamped_iv: int = clampi(int(iv), 50, 3000)
		clean_intervals.append(clamped_iv)
		acc += clamped_iv
		cum_beats.append(acc)

	var p_name: String = "Teammitglied"
	if NetworkManager.player_sessions.has(player_id):
		p_name = str(NetworkManager.player_sessions[player_id].get("name", p_name))

	subs[player_id] = {
		"name": p_name,
		"intervals_ms": clean_intervals,
		"beats_ms": cum_beats,
		"avg_err_ms": 999.0,
		"precision_pct": 0
	}
	st["player_submissions"] = subs
	st["has_submitted"] = true
	st["submitted_by"] = p_name
	st["intervals_ms"] = clean_intervals
	st["beats_ms"] = cum_beats

	if player_card_by_id.has(player_id):
		player_card_by_id[player_id].set_answer("Eingereicht!")

	AudioManager.play_sfx("button_press")
	_send_phone_state_for_player(player_id, t_name, [])
	if rhythm_canvas:
		rhythm_canvas.queue_redraw()

	if _all_eligible_submitted():
		_reveal_round()

func _all_eligible_submitted() -> bool:
	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		if is_deathmatch and not bool(st["in_deathmatch"]):
			continue
		if not _has_team_all_submitted(t_name):
			return false
	return true

func _on_continue_pressed():
	if current_phase == RoundPhase.TAPPING:
		_reveal_round()
	elif current_phase == RoundPhase.REVEAL:
		if not is_deathmatch and round_num < TOTAL_ROUNDS:
			_start_next_round()
		else:
			_check_end_or_deathmatch()

func _compute_target_intervals() -> Array[int]:
	var beats: Array = current_pattern.get("beats_ms", [])
	var out: Array[int] = []
	for i in range(1, beats.size()):
		out.append(int(beats[i]) - int(beats[i - 1]))
	return out

func _reveal_round():
	if current_phase == RoundPhase.REVEAL:
		return
	current_phase = RoundPhase.REVEAL
	_replay_active = false

	var target_ivs: Array[int] = _compute_target_intervals()
	var best_err: float = 999999.0
	var round_winners: Array[String] = []

	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		if is_deathmatch and not bool(st["in_deathmatch"]):
			continue
		var subs: Dictionary = st.get("player_submissions", {})
		if subs.is_empty() or target_ivs.is_empty():
			st["avg_err_ms"] = 999.0
			st["precision_pct"] = 0
			continue

		var best_sub: Dictionary = {}
		var best_sub_err: float = 999999.0
		for pid_key in subs.keys():
			var sub: Dictionary = subs[pid_key]
			var ivs: Array = sub.get("intervals_ms", [])
			if ivs.size() != target_ivs.size():
				sub["avg_err_ms"] = 999.0
				sub["precision_pct"] = 0
				continue
			var sum_err: float = 0.0
			for i in range(target_ivs.size()):
				sum_err += absf(float(ivs[i]) - float(target_ivs[i]))
			var avg_err: float = sum_err / float(target_ivs.size())
			var pct: int = clampi(int(round(100.0 * (1.0 - avg_err / 320.0))), 0, 100)
			sub["avg_err_ms"] = avg_err
			sub["precision_pct"] = pct
			if avg_err < best_sub_err:
				best_sub_err = avg_err
				best_sub = sub

		if best_sub.is_empty():
			st["avg_err_ms"] = 999.0
			st["precision_pct"] = 0
			continue

		st["avg_err_ms"] = float(best_sub["avg_err_ms"])
		st["precision_pct"] = int(best_sub["precision_pct"])
		st["intervals_ms"] = best_sub["intervals_ms"]
		st["beats_ms"] = best_sub["beats_ms"]
		st["submitted_by"] = str(best_sub["name"])

		var team_best_err: float = float(st["avg_err_ms"])
		if team_best_err < best_err - 0.5:
			best_err = team_best_err
			round_winners = [t_name]
		elif absf(team_best_err - best_err) <= 0.5:
			round_winners.append(t_name)

	if not round_winners.is_empty():
		for w_name in round_winners:
			team_states[w_name]["score"] = int(team_states[w_name]["score"]) + 1
		AudioManager.play_sfx("confetti_pop")
	else:
		AudioManager.play_sfx("missed_punch")

	# Cards pro Spieler aktualisieren (Gewinner Treffer: SELECTED, Andere: REVEALED)
	for entry in player_cards:
		var pid: int = int(entry["player_id"])
		var t_name: String = str(entry["team_name"])
		var card = entry["card"]
		if not is_instance_valid(card):
			continue
		var st: Dictionary = team_states[t_name]
		if is_deathmatch and not bool(st["in_deathmatch"]):
			card.set_custom_answer("Nicht aktiv", 2)
			continue
		var subs: Dictionary = st.get("player_submissions", {})
		if not subs.has(pid):
			card.set_custom_answer("Keine Eingabe", 2)
			continue
		var sub: Dictionary = subs[pid]
		var sub_err: float = float(sub.get("avg_err_ms", 999.0))
		var txt: String = "%d %% (%d ms)" % [int(sub.get("precision_pct", 0)), int(round(sub_err))]
		if (t_name in round_winners) and absf(sub_err - best_err) <= 0.5:
			card.set_custom_answer(txt, 3)
		else:
			card.set_custom_answer(txt, 2)

	_build_replay_bar()
	_update_scoreboard_ui()
	_update_header_and_buttons()

	if round_winners.is_empty():
		status_label.text = "Keine Eingaben!"
	else:
		status_label.text = "Sieger (%d ms): %s (+1 Pkt)" % [int(round(best_err)), ", ".join(round_winners)]

	_sync_all_phones(round_winners)
	if rhythm_canvas:
		rhythm_canvas.queue_redraw()

func _build_replay_bar():
	for child in replay_bar.get_children():
		child.queue_free()

	var orig_btn: Button = Button.new()
	orig_btn.text = "Original hören"
	orig_btn.custom_minimum_size = Vector2(165, 36)
	orig_btn.theme_type_variation = &"SmallPrimaryButton"
	orig_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	orig_btn.pressed.connect(func():
		AudioManager.play_sfx("button_press")
		var beats_copy: Array[int] = []
		for b in current_pattern.get("beats_ms", []):
			beats_copy.append(int(b))
		_start_replay("ORIGINAL", beats_copy, true)
	)
	replay_bar.add_child(orig_btn)

	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		if is_deathmatch and not bool(st["in_deathmatch"]):
			continue
		var b_arr: Array = st.get("beats_ms", [])
		if b_arr.is_empty():
			continue
		var t_btn: Button = Button.new()
		var subs_cnt_btn: int = (st.get("player_submissions", {}) as Dictionary).size()
		t_btn.text = "%s (%s)" % [t_name, str(st.get("submitted_by", ""))] if subs_cnt_btn > 1 else "%s hören" % t_name
		t_btn.custom_minimum_size = Vector2(165, 36)
		t_btn.theme_type_variation = &"SmallButton"
		t_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var local_name: String = t_name
		t_btn.pressed.connect(func():
			AudioManager.play_sfx("button_press")
			var copy_b: Array[int] = []
			for bv in team_states[local_name].get("beats_ms", []):
				copy_b.append(int(bv))
			_start_replay(local_name, copy_b, false)
		)
		replay_bar.add_child(t_btn)

	replay_bar.visible = true

func _start_replay(label_txt: String, beats_ms: Array[int], is_orig: bool):
	_replay_label = label_txt
	_replay_beats_ms = beats_ms
	_replay_is_original = is_orig
	_replay_elapsed_ms = 0.0
	_replay_next_idx = 0
	var max_ms: int = _get_reveal_max_ms()
	_replay_total_ms = float(max_ms) + 280.0
	_replay_active = true
	if rhythm_canvas:
		rhythm_canvas.queue_redraw()

func _get_reveal_max_ms() -> int:
	var max_ms: int = 1200
	var orig: Array = current_pattern.get("beats_ms", [])
	if not orig.is_empty():
		max_ms = maxi(max_ms, int(orig[orig.size() - 1]))
	for t_name in team_order:
		var st_m: Dictionary = team_states[t_name]
		var b_arr: Array = st_m.get("beats_ms", [])
		if not b_arr.is_empty():
			max_ms = maxi(max_ms, int(b_arr[b_arr.size() - 1]))
		var subs_m: Dictionary = st_m.get("player_submissions", {})
		for sub_v in subs_m.values():
			var sb_arr: Array = sub_v.get("beats_ms", [])
			if not sb_arr.is_empty():
				max_ms = maxi(max_ms, int(sb_arr[sb_arr.size() - 1]))
	return max_ms

func _get_leading_team_names() -> Array[String]:
	var best_sc: int = -1
	var leaders: Array[String] = []
	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		if is_deathmatch and not bool(st["in_deathmatch"]):
			continue
		var sc: int = int(st["score"])
		if sc > best_sc:
			best_sc = sc
			leaders = [t_name]
		elif sc == best_sc:
			leaders.append(t_name)
	return leaders

func _check_end_or_deathmatch():
	var leaders: Array[String] = _get_leading_team_names()
	if leaders.size() > 1:
		is_deathmatch = true
		for t_name in team_order:
			team_states[t_name]["in_deathmatch"] = (t_name in leaders)
		_start_next_round()
	else:
		_finish_minigame()

func _finish_minigame():
	current_phase = RoundPhase.VICTORY
	var leaders: Array[String] = _get_leading_team_names()
	if leaders.is_empty():
		return

	var win_name: String = leaders[0]
	var winning_team: Dictionary = team_states[win_name]["team"]
	var board_points: int = 2
	if NetworkManager.current_minigame_index != -1:
		if NetworkManager.current_selecting_team_color == winning_team.get("color"):
			board_points = 3

		NetworkManager.minigame_winners[NetworkManager.current_minigame_index] = {
			"color": winning_team.get("color"),
			"points": board_points,
			"selecting_color": NetworkManager.current_selecting_team_color
		}

		for p in winning_team.get("players", []):
			var pid: int = _get_player_id(p)
			if pid != -1 and NetworkManager.player_sessions.has(pid):
				NetworkManager.player_sessions[pid]["score"] += board_points

	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Rhythmus-Echo",
		"message": "%s beweist das beste Taktgefühl!" % win_name
	})

	if winner_overlay:
		winner_overlay.visible = true
		winner_overlay.setup_winner(winning_team, board_points)

func _on_client_connected(player_id: int, _player_name: String = ""):
	if current_phase == RoundPhase.INTRO or current_phase == RoundPhase.VICTORY:
		NetworkManager.send_to_player(player_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "Rhythmus-Echo",
			"message": "Lest die Regeln! Gleich startet der Taktgeber."
		})
		return
	var t_name: String = _get_team_name_for_player(player_id)
	if not t_name.is_empty():
		_send_phone_state_for_player(player_id, t_name, [])

func _sync_all_phones(round_winners: Array[String] = []):
	for t_name in team_order:
		_sync_team_phones(t_name, round_winners)

func _sync_team_phones(t_name: String, round_winners: Array[String] = []):
	var st: Dictionary = team_states[t_name]
	var t_dict: Dictionary = st["team"]
	for p in t_dict.get("players", []):
		var pid: int = _get_player_id(p)
		if pid != -1:
			_send_phone_state_for_player(pid, t_name, round_winners)

func _send_phone_state_for_player(player_id: int, t_name: String, round_winners: Array[String]):
	var st: Dictionary = team_states[t_name]
	if is_deathmatch and not bool(st["in_deathmatch"]):
		NetworkManager.send_to_player(player_id, {
			"type": "state_change",
			"state": "inactive",
			"title": "DEATHMATCH",
			"message": "Deathmatch! Nur die führenden Teams spielen um den Sieg."
		})
		return

	var ph_str: String = "listen"
	if current_phase == RoundPhase.TAPPING:
		ph_str = "tap"
	elif current_phase == RoundPhase.REVEAL:
		ph_str = "reveal"

	var target_beats: Array = current_pattern.get("beats_ms", [])
	var subs: Dictionary = st.get("player_submissions", {})
	var player_submitted: bool = subs.has(player_id)
	var own_sub: Dictionary = subs.get(player_id, {})
	var expected_pids: Array[int] = _get_expected_player_ids_for_team(t_name)

	NetworkManager.send_to_player(player_id, {
		"type": "state_change",
		"state": "rhythmus_echo",
		"phase": ph_str,
		"round_num": deathmatch_round if is_deathmatch else round_num,
		"total_rounds": TOTAL_ROUNDS,
		"is_deathmatch": is_deathmatch,
		"is_blind": is_blind_round,
		"pattern_name": str(current_pattern.get("name", "Beat")),
		"expected_beats": target_beats.size(),
		"has_submitted": player_submitted,
		"submitted_by": str(own_sub.get("name", "")),
		"best_player_name": str(st.get("submitted_by", "")),
		"own_submitted": player_submitted,
		"own_precision_pct": int(own_sub.get("precision_pct", 0)),
		"own_avg_err_ms": int(round(float(own_sub.get("avg_err_ms", 999.0)))),
		"team_submitted_count": subs.size(),
		"team_total_players": maxi(1, expected_pids.size()),
		"precision_pct": int(st["precision_pct"]),
		"avg_err_ms": int(round(float(st["avg_err_ms"]))),
		"won_round": (t_name in round_winners),
		"round_winners": round_winners
	})

func _update_scoreboard_ui():
	for child in score_container.get_children():
		child.queue_free()

	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		var col: Color = st["team"].get("color", Color.WHITE)
		var sc: int = int(st["score"])

		var badge: PanelContainer = PanelContainer.new()
		badge.custom_minimum_size = Vector2(0, 46)
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color(0.08, 0.09, 0.14, 0.92)
		style.border_color = col
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		style.content_margin_left = 14.0
		style.content_margin_right = 14.0
		style.content_margin_top = 6.0
		style.content_margin_bottom = 6.0
		badge.add_theme_stylebox_override("panel", style)

		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)

		var dot: ColorRect = ColorRect.new()
		dot.custom_minimum_size = Vector2(14, 14)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = col
		hbox.add_child(dot)

		var lbl_name: Label = Label.new()
		lbl_name.text = t_name
		lbl_name.add_theme_color_override("font_color", col)
		lbl_name.add_theme_font_size_override("font_size", 19)
		hbox.add_child(lbl_name)

		var sep: Label = Label.new()
		sep.text = "|"
		sep.add_theme_color_override("font_color", Color(0.55, 0.6, 0.7))
		sep.add_theme_font_size_override("font_size", 19)
		hbox.add_child(sep)

		var lbl_pts: Label = Label.new()
		lbl_pts.text = "%d Pkt" % sc
		lbl_pts.add_theme_color_override("font_color", Color.WHITE)
		lbl_pts.add_theme_font_size_override("font_size", 19)
		hbox.add_child(lbl_pts)

		badge.add_child(hbox)
		if is_deathmatch and not bool(st["in_deathmatch"]):
			badge.modulate = Color(0.4, 0.4, 0.4, 0.45)
		score_container.add_child(badge)

func _update_cards_for_round():
	for entry in player_cards:
		var pid: int = int(entry["player_id"])
		var t_name: String = str(entry["team_name"])
		var card = entry["card"]
		if not is_instance_valid(card):
			continue
		var st: Dictionary = team_states[t_name]
		if is_deathmatch and not bool(st["in_deathmatch"]):
			card.modulate = Color(0.4, 0.4, 0.4, 0.45)
			card.set_custom_answer("Zuschauer", 2)
		else:
			card.modulate = Color.WHITE
			var subs: Dictionary = st.get("player_submissions", {})
			if subs.has(pid):
				card.set_answer("Eingereicht!")
			else:
				card.set_custom_answer("Tippt gerade...", 0)

func _update_header_and_buttons():
	if is_deathmatch:
		round_label.text = "DEATHMATCH (%d)" % deathmatch_round
		round_label.add_theme_color_override("font_color", Color(1.0, 0.38, 0.38))
	else:
		round_label.text = "RUNDE %d / %d" % [round_num, TOTAL_ROUNDS]
		round_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))

	if is_blind_round:
		mode_badge.text = "BLIND-MODUS"
		mode_badge.add_theme_color_override("font_color", Color(1.0, 0.42, 0.42))
	else:
		mode_badge.text = "SICHTBAR"
		mode_badge.add_theme_color_override("font_color", Color(0.36, 0.88, 1.0))

	var beats: Array = current_pattern.get("beats_ms", [])
	pattern_label.text = "%s (%d Schläge)" % [str(current_pattern.get("name", "Beat")), beats.size()]

	if current_phase == RoundPhase.COUNT_IN or current_phase == RoundPhase.LISTENING:
		replay_bar.visible = false
		btn_replay_pattern.disabled = true
		btn_continue.visible = false
		timer_label.visible = true
		timer_label.text = ""
		_last_displayed_sec = -1
		status_label.text = "Blind-Modus: Genau zuhören!" if is_blind_round else "Zuhören und zuschauen!"
	elif current_phase == RoundPhase.TAPPING:
		replay_bar.visible = false
		btn_replay_pattern.disabled = false
		btn_continue.visible = true
		btn_continue.text = "AUFLÖSEN"
		timer_label.visible = true
		status_label.text = "Jetzt am Handy nachtippen!"
	elif current_phase == RoundPhase.REVEAL:
		btn_replay_pattern.disabled = true
		btn_continue.visible = true
		timer_label.visible = true
		timer_label.text = ""
		_last_displayed_sec = -1
		if not is_deathmatch and round_num < TOTAL_ROUNDS:
			btn_continue.text = "NÄCHSTE RUNDE"
		else:
			var leaders: Array[String] = _get_leading_team_names()
			btn_continue.text = "DEATHMATCH" if leaders.size() > 1 else "SIEGEREHRUNG"

func _update_timer_ui():
	var sec_left: int = maxi(0, int(ceil(_tap_time_left)))
	if sec_left == _last_displayed_sec:
		return
	_last_displayed_sec = sec_left
	timer_label.text = "%d s" % sec_left
	if sec_left <= 8 and sec_left > 0:
		timer_label.add_theme_color_override("font_color", Color(1.0, 0.36, 0.36))
	else:
		timer_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.3))

func _on_rhythm_canvas_draw():
	if not rhythm_canvas:
		return
	var sz: Vector2 = rhythm_canvas.size
	if sz.x < 80.0 or sz.y < 80.0:
		return

	var font: Font = rhythm_canvas.get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	var center: Vector2 = sz * 0.5

	if current_phase == RoundPhase.COUNT_IN:
		var pulse_col: Color = Color(1.0, 0.42, 0.42) if is_blind_round else Color(1.0, 0.86, 0.3)
		var cr: float = minf(68.0, sz.y * 0.24)
		rhythm_canvas.draw_circle(center, cr, Color(0.08, 0.1, 0.18, 0.85))
		rhythm_canvas.draw_arc(center, cr, 0.0, TAU, 48, pulse_col, 4.0, true)
		var cnt_str: String = "%d" % _count_in_step
		var ascent: float = font.get_ascent(72)
		rhythm_canvas.draw_string_outline(font, Vector2(center.x - 100.0, center.y + ascent * 0.32), cnt_str, HORIZONTAL_ALIGNMENT_CENTER, 200.0, 72, 10, Color(0.02, 0.02, 0.04))
		rhythm_canvas.draw_string(font, Vector2(center.x - 100.0, center.y + ascent * 0.32), cnt_str, HORIZONTAL_ALIGNMENT_CENTER, 200.0, 72, pulse_col)
		var sub: String = "OHREN AUF! BLIND-MODUS" if is_blind_round else "GLEICH ZUHÖREN!"
		rhythm_canvas.draw_string(font, Vector2(center.x - 220.0, center.y - cr - 22.0), sub, HORIZONTAL_ALIGNMENT_CENTER, 440.0, 22, pulse_col)
		return

	if current_phase == RoundPhase.LISTENING:
		var beats: Array = current_pattern.get("beats_ms", [])
		if is_blind_round:
			# Keine Timeline im Blind-Modus: ruhige akustische Welle
			for i in range(13):
				var bx: float = center.x + float(i - 6) * 28.0
				var wave_h: float = 20.0 + absf(sin(float(i) * 0.7)) * 28.0
				rhythm_canvas.draw_rect(Rect2(bx - 7.0, center.y - wave_h * 0.5, 14.0, wave_h), Color(0.32, 0.65, 0.95, 0.45), true)
			var blind_msg: String = "BLIND-MODUS: NUR ZUHÖREN!"
			rhythm_canvas.draw_string_outline(font, Vector2(center.x - 260.0, center.y - 68.0), blind_msg, HORIZONTAL_ALIGNMENT_CENTER, 520.0, 28, 6, Color(0.02, 0.02, 0.04))
			rhythm_canvas.draw_string(font, Vector2(center.x - 260.0, center.y - 68.0), blind_msg, HORIZONTAL_ALIGNMENT_CENTER, 520.0, 28, Color(1.0, 0.45, 0.45))
			var beat_cnt_msg: String = "%d Schläge insgesamt" % beats.size()
			rhythm_canvas.draw_string(font, Vector2(center.x - 200.0, center.y + 68.0), beat_cnt_msg, HORIZONTAL_ALIGNMENT_CENTER, 400.0, 20, Color(0.84, 0.92, 1.0))
			return

		# Sichtbarer Modus in Runde 1 und 2
		var pad_x: float = 90.0
		var track_w: float = maxf(200.0, sz.x - pad_x * 2.0)
		var max_b_ms: float = maxf(1000.0, float(beats[beats.size() - 1])) if not beats.is_empty() else 1000.0
		rhythm_canvas.draw_line(Vector2(pad_x, center.y), Vector2(pad_x + track_w, center.y), Color(0.45, 0.55, 0.75, 0.8), 4.0)
		for i in range(beats.size()):
			var frac: float = float(beats[i]) / max_b_ms
			var bx: float = pad_x + frac * track_w
			var played: bool = (i < _listen_beat_idx)
			var is_curr: bool = (i == _flash_beat_idx and _flash_alpha > 0.05)
			var col: Color = Color(1.0, 0.88, 0.3) if played else Color(0.28, 0.35, 0.52)
			var rad: float = 16.0 if is_curr else 12.0
			if is_curr:
				rhythm_canvas.draw_circle(Vector2(bx, center.y), 28.0, Color(1.0, 0.88, 0.3, _flash_alpha * 0.45))
			rhythm_canvas.draw_circle(Vector2(bx, center.y), rad, col)
			rhythm_canvas.draw_arc(Vector2(bx, center.y), rad, 0.0, TAU, 24, Color.WHITE if is_curr else Color(0.05, 0.06, 0.1), 2.5)
		return

	if current_phase == RoundPhase.TAPPING:
		var ready_cnt: int = 0
		var eligible_cnt: int = 0
		for t_name in team_order:
			var st: Dictionary = team_states[t_name]
			if is_deathmatch and not bool(st["in_deathmatch"]):
				continue
			var exp_p: int = maxi(1, _get_expected_player_ids_for_team(t_name).size())
			eligible_cnt += exp_p
			ready_cnt += mini(exp_p, (st.get("player_submissions", {}) as Dictionary).size())
		var beats_n: int = (current_pattern.get("beats_ms", []) as Array).size()
		var t_head: String = "JETZT NACHTIPPEN! (%d Schläge)" % beats_n
		rhythm_canvas.draw_string_outline(font, Vector2(center.x - 280.0, center.y - 16.0), t_head, HORIZONTAL_ALIGNMENT_CENTER, 560.0, 32, 6, Color(0.02, 0.02, 0.04))
		rhythm_canvas.draw_string(font, Vector2(center.x - 280.0, center.y - 16.0), t_head, HORIZONTAL_ALIGNMENT_CENTER, 560.0, 32, Color(0.42, 0.92, 1.0))
		var t_sub: String = "Eingereicht: %d von %d Spielern" % [ready_cnt, eligible_cnt]
		rhythm_canvas.draw_string(font, Vector2(center.x - 220.0, center.y + 34.0), t_sub, HORIZONTAL_ALIGNMENT_CENTER, 440.0, 22, Color(1.0, 0.88, 0.35))
		return

	if current_phase == RoundPhase.REVEAL:
		var orig_beats: Array = current_pattern.get("beats_ms", [])
		var max_ms: float = float(_get_reveal_max_ms())
		var left_x: float = 250.0
		var right_x: float = sz.x - 40.0
		var span_w: float = maxf(200.0, right_x - left_x)

		var rows: Array[Dictionary] = [{
			"label": "ORIGINAL (%d Schläge)" % orig_beats.size(),
			"color": Color(1.0, 0.86, 0.28),
			"beats": orig_beats,
			"is_orig": true
		}]
		for t_name in team_order:
			var st: Dictionary = team_states[t_name]
			if is_deathmatch and not bool(st["in_deathmatch"]):
				continue
			var t_col: Color = st["team"].get("color", Color.WHITE)
			var subs_r: Dictionary = st.get("player_submissions", {})
			if subs_r.is_empty():
				rows.append({
					"label": "%s (Keine Eingabe)" % t_name,
					"color": t_col,
					"beats": [],
					"is_orig": false
				})
			else:
				for pid_r in subs_r.keys():
					var sub_r: Dictionary = subs_r[pid_r]
					var info_str: String = "%s: %s (%d %%)" % [t_name, str(sub_r.get("name", "")), int(sub_r.get("precision_pct", 0))] if subs_r.size() > 1 else "%s (%d %%)" % [t_name, int(sub_r.get("precision_pct", 0))]
					rows.append({
						"label": info_str,
						"color": t_col,
						"beats": sub_r.get("beats_ms", []),
						"is_orig": false
					})

		var row_count: int = rows.size()
		var top_y: float = 28.0
		var usable_h: float = maxf(120.0, sz.y - 46.0)
		var row_step: float = usable_h / float(maxi(1, row_count))
		var lbl_font_sz: int = 14 if row_count > 7 else 17

		for r_idx in range(row_count):
			var row: Dictionary = rows[r_idx]
			var ry: float = top_y + row_step * (float(r_idx) + 0.5)
			var r_col: Color = row["color"]
			var r_beats: Array = row["beats"]

			rhythm_canvas.draw_string_outline(font, Vector2(10.0, ry + 5.0), str(row["label"]), HORIZONTAL_ALIGNMENT_LEFT, 225.0, lbl_font_sz, 3, Color(0.02, 0.02, 0.04))
			rhythm_canvas.draw_string(font, Vector2(10.0, ry + 5.0), str(row["label"]), HORIZONTAL_ALIGNMENT_LEFT, 225.0, lbl_font_sz, r_col)
			rhythm_canvas.draw_line(Vector2(left_x, ry), Vector2(right_x, ry), Color(r_col.r, r_col.g, r_col.b, 0.38), 3.0)

			# Referenzlinien vom Original in schwachem Gold
			if not bool(row["is_orig"]):
				for ob in orig_beats:
					var ox: float = left_x + (float(ob) / max_ms) * span_w
					rhythm_canvas.draw_line(Vector2(ox, ry - 12.0), Vector2(ox, ry + 12.0), Color(1.0, 0.86, 0.28, 0.35), 1.5)

			for b_i in range(r_beats.size()):
				var bx: float = left_x + (float(r_beats[b_i]) / max_ms) * span_w
				var rad: float = 10.0 if bool(row["is_orig"]) else (6.5 if row_count > 7 else 8.5)
				rhythm_canvas.draw_circle(Vector2(bx, ry), rad, r_col)
				rhythm_canvas.draw_arc(Vector2(bx, ry), rad, 0.0, TAU, 18, Color(0.04, 0.05, 0.09), 2.0)

		if _replay_active:
			var px: float = left_x + clampf(_replay_elapsed_ms / max_ms, 0.0, 1.05) * span_w
			rhythm_canvas.draw_line(Vector2(px, 12.0), Vector2(px, sz.y - 12.0), Color(1.0, 1.0, 1.0, 0.92), 3.0)
			rhythm_canvas.draw_string(font, Vector2(left_x, 18.0), "Spiele ab: %s" % _replay_label, HORIZONTAL_ALIGNMENT_LEFT, 320.0, 15, Color(0.45, 0.94, 1.0))

func _get_team_name_for_player(player_id: int) -> String:
	for t_name in team_order:
		var t_dict: Dictionary = team_states[t_name]["team"]
		for p in t_dict.get("players", []):
			if _get_player_id(p) == player_id:
				return t_name
	return ""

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
		if not node.pressed.is_connected(_on_any_button_sfx):
			node.pressed.connect(_on_any_button_sfx)
	for child in node.get_children():
		_connect_buttons_sfx(child)

func _on_any_button_sfx():
	AudioManager.play_sfx("button_press")
