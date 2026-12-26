extends Control

const ParticipantCardScene: PackedScene = preload("res://scenes/minigames/QuizParticipantCard.tscn")
const PANEL_SIDE_STYLE: StyleBox = preload("res://resources/panel_side_style.tres")

const REGULAR_ROUNDS: int = 6
const CUT_DURATION: float = 45.0
const ANSWER_DURATION: float = 25.0
const COUNTDOWN_DURATION: float = 3.0
const TIMER_START_GRACE: float = 0.35

const QUESTION_POOL: Array[Dictionary] = [
	{
		"question": "Wie heißt die aktuelle Hauptstadt von Frankreich an der Seine?",
		"answer": "Paris",
		"aliases": ["paris"]
	},
	{
		"question": "Welcher Planet in unserem Sonnensystem wird wegen seines Staubs der Rote Planet genannt?",
		"answer": "Mars",
		"aliases": ["mars", "der mars"]
	},
	{
		"question": "Wie viele Beine hat eine ganz normale ausgewachsene Spinne insgesamt?",
		"answer": "8",
		"aliases": ["8", "acht"]
	},
	{
		"question": "Welches bekannte Tier auf dem Bauernhof legt täglich frische Eier?",
		"answer": "Huhn",
		"aliases": ["huhn", "henne", "huehner"]
	},
	{
		"question": "Aus welcher bekannten gelben Zitrusfrucht presst man sauren Zitronensaft aus?",
		"answer": "Zitrone",
		"aliases": ["zitrone", "zitronen"]
	},
	{
		"question": "In welcher berühmten italienischen Stadt steht der weltbekannte Schiefe Turm?",
		"answer": "Pisa",
		"aliases": ["pisa"]
	},
	{
		"question": "Welcher große hellblaue Ozean liegt direkt zwischen Europa und Amerika?",
		"answer": "Atlantik",
		"aliases": ["atlantik", "atlantischer ozean", "atlantischen ozean"]
	},
	{
		"question": "Wie heißt der grüne klempnernde Bruder von Super Mario mit Mütze?",
		"answer": "Luigi",
		"aliases": ["luigi"]
	},
	{
		"question": "Welches riesige graue Landsäugetier besitzt einen langen beweglichen Rüssel im Gesicht?",
		"answer": "Elefant",
		"aliases": ["elefant", "elefanten"]
	},
	{
		"question": "Bei welcher genauen Temperatur in Grad Celsius beginnt reines Wasser zu kochen?",
		"answer": "100",
		"aliases": ["100", "100 grad", "100 c", "hundert", "hundert grad"]
	},
	{
		"question": "Welche warme Jahreszeit folgt im Kalender direkt nach dem sonnigen Frühling?",
		"answer": "Sommer",
		"aliases": ["sommer", "der sommer"]
	},
	{
		"question": "Aus welchem bekannten Rohstoff der Natur wird gewöhnliches Schreibpapier meistens hergestellt?",
		"answer": "Holz",
		"aliases": ["holz", "baeume", "baum", "zellulose"]
	},
	{
		"question": "Welcher kleine Zauberlehrling mit runder Brille besucht die Schule Hogwarts?",
		"answer": "Harry Potter",
		"aliases": ["harry potter", "potter", "harry"]
	},
	{
		"question": "Wie viele Minuten hat genau eine halbe Stunde auf der Uhr?",
		"answer": "30",
		"aliases": ["30", "dreissig", "30 minuten"]
	},
	{
		"question": "Welches klassische Spielbrett besitzt genau vierundsechzig schwarze und weiße Felder?",
		"answer": "Schach",
		"aliases": ["schach", "schachbrett"]
	},
	{
		"question": "Welcher hell leuchtende Himmelskörper wärmt unsere Erde jeden Tag von oben?",
		"answer": "Sonne",
		"aliases": ["sonne", "die sonne"]
	},
	{
		"question": "Welche bunte Frucht mit vielen kleinen Kernen ergibt bekanntlich roten Ketchup?",
		"answer": "Tomate",
		"aliases": ["tomate", "tomaten"]
	},
	{
		"question": "In welchem bekannten Land stehen die großen alten Pyramiden von Gizeh?",
		"answer": "Ägypten",
		"aliases": ["aegypten", "egypt"]
	},
	{
		"question": "Welcher berühmte schwarzweiße Bär frisst fast den ganzen Tag frischen Bambus?",
		"answer": "Panda",
		"aliases": ["panda", "pandabaer", "grosser panda"]
	},
	{
		"question": "Wie heißt das bekannte weiße kalte Wetterphänomen im Winter aus Eiskristallen?",
		"answer": "Schnee",
		"aliases": ["schnee"]
	},
	{
		"question": "Welche berühmte rote Figur verteilt in Amerika und Europa Geschenke zu Weihnachten?",
		"answer": "Weihnachtsmann",
		"aliases": ["weihnachtsmann", "nikolaus", "santa claus", "santa"]
	},
	{
		"question": "Wie viele Farben besitzt ein ganz normaler leuchtender Regenbogen insgesamt meistens?",
		"answer": "7",
		"aliases": ["7", "sieben"]
	},
	{
		"question": "Welches fleißige gelbschwarze Insekt sammelt Nektar und produziert süßen Honig?",
		"answer": "Biene",
		"aliases": ["biene", "honigbiene", "bienen"]
	},
	{
		"question": "Wie heißt das höchste Gebirge von ganz Europa mit schneebedeckten Gipfeln?",
		"answer": "Alpen",
		"aliases": ["alpen", "die alpen"]
	},
	{
		"question": "Welche gelbe elektrische Maus aus Pokémon setzt besonders gern Donnerblitz ein?",
		"answer": "Pikachu",
		"aliases": ["pikachu"]
	},
	{
		"question": "Welcher große Vogel mit buntem Schwanz kann nicht fliegen, aber sehr schnell rennen?",
		"answer": "Strauß",
		"aliases": ["strauss", "vogel strauss"]
	},
	{
		"question": "In welchem bekannten Monat des Jahres feiern die Menschen jedes Jahr Halloween?",
		"answer": "Oktober",
		"aliases": ["oktober"]
	},
	{
		"question": "Wie nennt man in der Musik das große Tasteninstrument mit schwarzen und weißen Tasten?",
		"answer": "Klavier",
		"aliases": ["klavier", "piano", "fluegel"]
	},
	{
		"question": "Welches bekannte rote Gemüse wächst unter der Erde und ist besonders scharf?",
		"answer": "Radieschen",
		"aliases": ["radieschen", "chili", "rote zwiebel"]
	},
	{
		"question": "Welcher berühmte Detektiv aus Büchern raucht Pfeife und wohnt in der Baker Street?",
		"answer": "Sherlock Holmes",
		"aliases": ["sherlock holmes", "holmes", "sherlock"]
	}
]

enum GamePhase {
	INTRO,
	COUNTDOWN_CUT,
	CUTTING,
	COUNTDOWN_ANSWER,
	ANSWERING,
	REVEAL,
	VICTORY
}

var current_phase: GamePhase = GamePhase.INTRO
var current_round: int = 1
var is_deathmatch: bool = false
var timer_remaining: float = CUT_DURATION
var timer_paused: bool = false
var _last_tick_second: int = -1
var countdown_timer: float = COUNTDOWN_DURATION
var countdown_text: String = "3"
var _countdown_tween: Tween = null
var _timer_grace: float = 0.0

var teams_cache: Array = []
var team_scores: Dictionary = {} # { team_name: int }
var base_scores_this_round: Dictionary = {} # { team_name: int }
var active_team_names: Array[String] = []
var question_deck: Array[Dictionary] = []
var current_question: Dictionary = {}
var current_words: Array[String] = []

# Pro aktivem Team die Daten dieser Runde:
# { team_name: {
#   "team": Dict, "cutter_id": int, "cutter_name": String, "cutter_char": String,
#   "answerer_id": int, "answerer_name": String, "answerer_char": String,
#   "cut_indices": Array[int], "cut_submitted": bool,
#   "shortened_question": String, "cut_count": int,
#   "answer_text": String, "answer_submitted": bool,
#   "is_correct": bool, "round_points": int, "card": Node
# } }
var round_team_data: Dictionary = {}
var round_team_order: Array[String] = []
var participant_cards: Dictionary = {} # { team_name: QuizParticipantCard }
var reveal_ui_refs: Dictionary = {} # { team_name: { "points_lbl": Label, "toggle_btn": Button } }

@onready var pixel_back_btn = get_node_or_null("PixelBackButton")
@onready var bg_tilemap = get_node_or_null("BackgroundTileMap")
@onready var gameplay_bg = get_node_or_null("gameplay_bg")
@onready var gameplay_dim = get_node_or_null("gameplay_dim")

@onready var intro_container = $IntroContainer
@onready var start_game_button = $IntroContainer/VBox/StartGameButton

@onready var gameplay_container = $GameplayContainer
@onready var score_container = $GameplayContainer/GameMargin/MainVBox/ScoreContainer
@onready var round_label = $GameplayContainer/GameMargin/MainVBox/HeaderBox/RoundLabel
@onready var phase_subtitle = $GameplayContainer/GameMargin/MainVBox/HeaderBox/PhaseSubtitle

@onready var active_phase_box = $GameplayContainer/GameMargin/MainVBox/ActivePhaseBox
@onready var timer_label = $GameplayContainer/GameMargin/MainVBox/ActivePhaseBox/TimerPanel/Margin/VBox/TimerTopRow/TimerLabel
@onready var btn_pause_timer = $GameplayContainer/GameMargin/MainVBox/ActivePhaseBox/TimerPanel/Margin/VBox/TimerTopRow/BtnPauseTimer
@onready var btn_skip_phase = $GameplayContainer/GameMargin/MainVBox/ActivePhaseBox/TimerPanel/Margin/VBox/TimerTopRow/BtnSkipPhase
@onready var timer_bar = $GameplayContainer/GameMargin/MainVBox/ActivePhaseBox/TimerPanel/Margin/VBox/TimerBar
@onready var cards_grid = $GameplayContainer/GameMargin/MainVBox/ActivePhaseBox/CardsScroll/CardsCenter/CardsGrid

@onready var reveal_phase_box = $GameplayContainer/GameMargin/MainVBox/RevealPhaseBox
@onready var correct_answer_label = $GameplayContainer/GameMargin/MainVBox/RevealPhaseBox/CorrectAnswerLabel
@onready var results_grid = $GameplayContainer/GameMargin/MainVBox/RevealPhaseBox/ResultsScroll/ResultsGrid
@onready var btn_next_round = $GameplayContainer/GameMargin/MainVBox/RevealPhaseBox/RevealBottomRow/BtnNextRound
@onready var countdown_label = get_node_or_null("GameplayContainer/CountdownLabel")

@onready var winner_overlay = get_node_or_null("MinigameWinnerOverlay")

func _ready():
	AudioManager.play_music("frage_kuerzen")
	randomize()

	_init_teams_and_scores()
	_refill_question_deck()
	_ensure_gameplay_bg_texture()
	_connect_buttons_sfx(self)

	NetworkManager.message_received.connect(_on_network_message)
	NetworkManager.client_connected.connect(_on_client_connected)

	if start_game_button:
		start_game_button.pressed.connect(_on_start_game_pressed)
	if btn_pause_timer:
		btn_pause_timer.pressed.connect(_on_pause_timer_pressed)
	if btn_skip_phase:
		btn_skip_phase.pressed.connect(_on_skip_phase_pressed)
	if btn_next_round:
		btn_next_round.pressed.connect(_on_next_round_pressed)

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
		"title": "Frage kürzen",
		"message": "Lest die Spielregeln auf dem Hauptbildschirm!"
	})

func _exit_tree():
	if _countdown_tween and _countdown_tween.is_valid():
		_countdown_tween.kill()
	if NetworkManager.message_received.is_connected(_on_network_message):
		NetworkManager.message_received.disconnect(_on_network_message)
	if NetworkManager.client_connected.is_connected(_on_client_connected):
		NetworkManager.client_connected.disconnect(_on_client_connected)

func _ensure_gameplay_bg_texture():
	if not gameplay_bg or gameplay_bg.texture != null:
		return
	var res_p: String = "res://assets/minigames/frage_kuerzen/frage_kuerzen_bg.jpg"
	var global_p: String = ProjectSettings.globalize_path(res_p)
	if FileAccess.file_exists(global_p):
		var img: Image = Image.load_from_file(global_p)
		if img != null and not img.is_empty():
			gameplay_bg.texture = ImageTexture.create_from_image(img)

func _setup_intro_scroll():
	var scroll_area = get_node_or_null("IntroContainer/VBox/ScrollArea")
	var inst_lbl = get_node_or_null("IntroContainer/VBox/ScrollArea/InstructionContainer/Instruction")
	if scroll_area and inst_lbl:
		await get_tree().process_frame
		if is_instance_valid(inst_lbl) and is_instance_valid(scroll_area):
			var content_h: float = inst_lbl.get_minimum_size().y + 8.0
			scroll_area.custom_minimum_size.y = clampf(content_h, 80.0, 480.0)

func _init_teams_and_scores():
	teams_cache.clear()
	team_scores.clear()
	active_team_names.clear()

	if not NetworkManager.computed_teams.is_empty():
		teams_cache = NetworkManager.computed_teams.duplicate(true)
	else:
		# Fallback fuer direkten Editor-Test
		var pids: Array = NetworkManager.player_sessions.keys()
		if pids.is_empty():
			NetworkManager.player_sessions[1] = { "name": "Luca", "character": "Luca", "score": 0 }
			NetworkManager.player_sessions[2] = { "name": "Anna", "character": "Anna", "score": 0 }
			NetworkManager.player_sessions[3] = { "name": "Cedric", "character": "Cedric", "score": 0 }
			NetworkManager.player_sessions[4] = { "name": "Finnja", "character": "Finnja", "score": 0 }
			pids = [1, 2, 3, 4]
		var fallback_colors: Array[Color] = [
			Color(0.95, 0.35, 0.35, 1.0),
			Color(0.35, 0.65, 1.0, 1.0)
		]
		for ti in range(2):
			var start_i: int = ti * 2
			if start_i >= pids.size():
				break
			var plist: Array = []
			for j in range(2):
				var idx: int = start_i + j
				if idx < pids.size():
					var pid: int = int(pids[idx])
					var sess: Dictionary = NetworkManager.player_sessions.get(pid, {})
					plist.append({
						"id": pid,
						"name": str(sess.get("name", "Spieler")),
						"character": str(sess.get("character", "Cedric"))
					})
			teams_cache.append({
				"name": "Team %d" % (ti + 1),
				"color": fallback_colors[ti],
				"players": plist
			})

	for t in teams_cache:
		var t_name: String = str(t.get("name", "Team"))
		team_scores[t_name] = 0
		active_team_names.append(t_name)
		for p in t.get("players", []):
			if p is Dictionary:
				p["id"] = _get_player_id(p)

func _get_player_id(player_dict: Dictionary) -> int:
	if player_dict.has("id") and int(player_dict["id"]) != -1:
		return int(player_dict["id"])
	if player_dict.has("peer_id"):
		return int(player_dict["peer_id"])
	var pname: String = str(player_dict.get("name", ""))
	for pid in NetworkManager.player_sessions.keys():
		if str(NetworkManager.player_sessions[pid].get("name", "")) == pname:
			return int(pid)
	return -1

func _refill_question_deck():
	question_deck = QUESTION_POOL.duplicate(true)
	question_deck.shuffle()

func _pop_next_question() -> Dictionary:
	if question_deck.is_empty():
		_refill_question_deck()
	return question_deck.pop_front()

func _on_start_game_pressed():
	if current_phase != GamePhase.INTRO:
		return

	if bg_tilemap:
		bg_tilemap.visible = false
	if gameplay_bg:
		gameplay_bg.visible = true
	if gameplay_dim:
		gameplay_dim.visible = true
	if pixel_back_btn:
		pixel_back_btn.visible = true

	intro_container.visible = false
	gameplay_container.visible = true

	current_round = 1
	is_deathmatch = false
	_start_new_round()

func _start_new_round():
	current_question = _pop_next_question()
	var q_text: String = str(current_question.get("question", ""))
	var raw_words: PackedStringArray = q_text.split(" ", false)
	current_words.clear()
	for w in raw_words:
		current_words.append(w)

	base_scores_this_round = team_scores.duplicate()
	round_team_data.clear()
	round_team_order.clear()
	timer_paused = false
	if btn_pause_timer:
		btn_pause_timer.text = "Pause"

	for t in teams_cache:
		var t_name: String = str(t.get("name", "Team"))
		if not (t_name in active_team_names):
			continue
		var plist: Array = t.get("players", [])
		if plist.is_empty():
			continue

		var c_idx: int = (current_round - 1) % plist.size()
		var a_idx: int = (current_round % plist.size()) if plist.size() > 1 else 0
		var cutter: Dictionary = plist[c_idx]
		var answerer: Dictionary = plist[a_idx]

		round_team_order.append(t_name)
		round_team_data[t_name] = {
			"team": t,
			"cutter_id": _get_player_id(cutter),
			"cutter_name": str(cutter.get("name", "Spieler 1")),
			"cutter_char": str(cutter.get("character", "Cedric")),
			"answerer_id": _get_player_id(answerer),
			"answerer_name": str(answerer.get("name", "Spieler 2")),
			"answerer_char": str(answerer.get("character", "Cedric")),
			"cut_indices": [],
			"cut_submitted": false,
			"shortened_question": q_text,
			"cut_count": 0,
			"answer_text": "",
			"answer_submitted": false,
			"is_correct": false,
			"round_points": 0
		}

	_update_scoreboard_ui()
	_begin_cut_countdown()

func _get_phase_token() -> String:
	if current_phase == GamePhase.COUNTDOWN_CUT or current_phase == GamePhase.CUTTING:
		return "r%d_cut" % current_round
	if current_phase == GamePhase.COUNTDOWN_ANSWER or current_phase == GamePhase.ANSWERING:
		return "r%d_ans" % current_round
	return ""

func _animate_countdown_pop(txt: String, col: Color, auto_hide: bool = false):
	if not countdown_label:
		return
	countdown_label.text = txt
	countdown_label.add_theme_color_override("font_color", col)
	countdown_label.visible = true
	countdown_label.modulate.a = 1.0
	countdown_label.scale = Vector2(1.45, 1.45)
	countdown_label.pivot_offset = countdown_label.size * 0.5
	if _countdown_tween and _countdown_tween.is_valid():
		_countdown_tween.kill()
	_countdown_tween = create_tween()
	_countdown_tween.tween_property(countdown_label, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if auto_hide:
		_countdown_tween.tween_interval(0.32)
		_countdown_tween.tween_callback(func():
			if is_instance_valid(countdown_label):
				countdown_label.visible = false
		)

func _set_round_header_label():
	if is_deathmatch:
		round_label.text = "DEATHMATCH (RUNDE %d)" % current_round
		round_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.35, 1.0))
	else:
		round_label.text = "RUNDE %d / %d" % [current_round, REGULAR_ROUNDS]
		round_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25, 1.0))

func _begin_cut_countdown():
	current_phase = GamePhase.COUNTDOWN_CUT
	countdown_timer = COUNTDOWN_DURATION
	countdown_text = "3"
	timer_remaining = CUT_DURATION
	timer_paused = false
	if btn_pause_timer:
		btn_pause_timer.text = "Pause"
		btn_pause_timer.disabled = true
	if btn_skip_phase:
		btn_skip_phase.disabled = true

	_set_round_header_label()
	phase_subtitle.text = "Macht euch bereit: Spieler 1 kürzt gleich die Frage!"
	active_phase_box.visible = true
	reveal_phase_box.visible = false
	if timer_bar:
		timer_bar.max_value = CUT_DURATION
		timer_bar.value = CUT_DURATION
	_update_timer_ui()

	_rebuild_participant_cards(true)
	AudioManager.play_sfx("countdown_321go")
	_animate_countdown_pop("3", Color(1.0, 0.85, 0.25, 1.0))
	_sync_all_phones_for_current_phase()

func _begin_cutting_phase():
	current_phase = GamePhase.CUTTING
	timer_remaining = CUT_DURATION
	_timer_grace = TIMER_START_GRACE
	_last_tick_second = -1
	if btn_pause_timer:
		btn_pause_timer.disabled = false
	if btn_skip_phase:
		btn_skip_phase.disabled = false

	_set_round_header_label()
	phase_subtitle.text = "Phase 1: Spieler 1 streicht auf dem Handy überflüssige Wörter!"
	active_phase_box.visible = true
	reveal_phase_box.visible = false
	if timer_bar:
		timer_bar.max_value = CUT_DURATION
		timer_bar.value = CUT_DURATION
	_update_timer_ui()

	_animate_countdown_pop("GO!", Color(0.45, 1.0, 0.55, 1.0), true)
	NetworkManager.broadcast({
		"type": "fk_countdown",
		"phase_token": _get_phase_token(),
		"text": "GO!",
		"unlocked": true
	})
	_sync_all_phones_for_current_phase()

func _begin_answer_countdown():
	for t_name in round_team_order:
		var td: Dictionary = round_team_data[t_name]
		var sanitized: Array[int] = _sanitize_cut_indices(td.get("cut_indices", []))
		td["cut_indices"] = sanitized
		td["cut_count"] = sanitized.size()
		td["shortened_question"] = _build_shortened_question(sanitized)
		td["cut_submitted"] = true

	current_phase = GamePhase.COUNTDOWN_ANSWER
	countdown_timer = COUNTDOWN_DURATION
	countdown_text = "3"
	timer_remaining = ANSWER_DURATION
	timer_paused = false
	if btn_pause_timer:
		btn_pause_timer.text = "Pause"
		btn_pause_timer.disabled = true
	if btn_skip_phase:
		btn_skip_phase.disabled = true

	_set_round_header_label()
	phase_subtitle.text = "Macht euch bereit: Spieler 2 beantwortet gleich die gekürzte Frage!"
	active_phase_box.visible = true
	reveal_phase_box.visible = false
	if timer_bar:
		timer_bar.max_value = ANSWER_DURATION
		timer_bar.value = ANSWER_DURATION
	_update_timer_ui()

	_rebuild_participant_cards(false)
	AudioManager.play_sfx("countdown_321go")
	_animate_countdown_pop("3", Color(1.0, 0.85, 0.25, 1.0))
	_sync_all_phones_for_current_phase()

func _begin_answering_phase():
	current_phase = GamePhase.ANSWERING
	timer_remaining = ANSWER_DURATION
	_timer_grace = TIMER_START_GRACE
	_last_tick_second = -1
	if btn_pause_timer:
		btn_pause_timer.disabled = false
	if btn_skip_phase:
		btn_skip_phase.disabled = false

	_set_round_header_label()
	phase_subtitle.text = "Phase 2: Spieler 2 beantwortet jetzt die gekürzte Frage!"
	active_phase_box.visible = true
	reveal_phase_box.visible = false
	if timer_bar:
		timer_bar.max_value = ANSWER_DURATION
		timer_bar.value = ANSWER_DURATION
	_update_timer_ui()

	_animate_countdown_pop("GO!", Color(0.45, 1.0, 0.55, 1.0), true)
	NetworkManager.broadcast({
		"type": "fk_countdown",
		"phase_token": _get_phase_token(),
		"text": "GO!",
		"unlocked": true
	})
	_sync_all_phones_for_current_phase()

func _begin_reveal_phase():
	current_phase = GamePhase.REVEAL
	if countdown_label:
		countdown_label.visible = false

	for t_name in round_team_order:
		var td: Dictionary = round_team_data[t_name]
		td["answer_submitted"] = true
		var ans: String = str(td.get("answer_text", ""))
		var ok: bool = _is_answer_correct(ans, current_question)
		td["is_correct"] = ok
		var pts: int = int(td.get("cut_count", 0)) if ok else 0
		td["round_points"] = pts
		team_scores[t_name] = int(base_scores_this_round.get(t_name, 0)) + pts

	AudioManager.play_sfx("confetti_pop")
	_update_scoreboard_ui()

	round_label.text = "AUFLÖSUNG (RUNDE %d)" % current_round if is_deathmatch else "AUFLÖSUNG (RUNDE %d / %d)" % [current_round, REGULAR_ROUNDS]
	phase_subtitle.text = "Prüft gestrichene Wörter, Antworten und vergebene Punkte!"
	active_phase_box.visible = false
	reveal_phase_box.visible = true

	correct_answer_label.text = "Lösung: %s" % str(current_question.get("answer", ""))

	_build_reveal_cards()

	var leaders_now: Array[String] = _get_tied_leaders()
	if current_round >= REGULAR_ROUNDS and leaders_now.size() == 1:
		btn_next_round.text = "SIEGEREHRUNG"
	elif current_round >= REGULAR_ROUNDS and leaders_now.size() > 1:
		btn_next_round.text = "DEATHMATCH STARTEN"
	else:
		btn_next_round.text = "NÄCHSTE RUNDE"

	_sync_all_phones_for_current_phase()

func _rebuild_participant_cards(is_cut_phase: bool):
	for child in cards_grid.get_children():
		child.queue_free()
	participant_cards.clear()

	var count: int = round_team_order.size()
	cards_grid.columns = clampi(count, 1, 3)

	for t_name in round_team_order:
		var td: Dictionary = round_team_data[t_name]
		var t: Dictionary = td["team"]
		var t_color: Color = t.get("color", Color.WHITE)
		var card: Control = ParticipantCardScene.instantiate() as Control
		card.custom_minimum_size = Vector2(210, 185)
		cards_grid.add_child(card)

		var p_char: String = str(td["cutter_char"]) if is_cut_phase else str(td["answerer_char"])
		card.call("setup", t_name, [p_char], t_color)
		var name_lbl: Label = card.get_node_or_null("MarginContainer/OuterVBox/CharAndNameBox/NameLabel") as Label
		if name_lbl != null:
			name_lbl.clip_text = false
			name_lbl.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		participant_cards[t_name] = card

func _build_reveal_cards():
	for child in results_grid.get_children():
		child.queue_free()
	reveal_ui_refs.clear()

	results_grid.columns = 1 if round_team_order.size() <= 1 else 2

	for t_name in round_team_order:
		var td: Dictionary = round_team_data[t_name]
		var t: Dictionary = td["team"]
		var t_color: Color = t.get("color", Color.WHITE)
		var cut_indices: Array = td.get("cut_indices", [])
		var cut_count: int = int(td.get("cut_count", 0))
		var is_ok: bool = bool(td.get("is_correct", false))
		var pts: int = int(td.get("round_points", 0))
		var ans_txt: String = str(td.get("answer_text", "")).strip_edges()
		if ans_txt.is_empty():
			ans_txt = "(keine Antwort)"

		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var card_style: StyleBoxFlat = PANEL_SIDE_STYLE.duplicate() as StyleBoxFlat
		if card_style != null:
			card_style.border_color = t_color
			card_style.border_width_left = 3
			card_style.border_width_top = 3
			card_style.border_width_right = 3
			card_style.border_width_bottom = 3
			card.add_theme_stylebox_override("panel", card_style)

		var margin: MarginContainer = MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 16)
		margin.add_theme_constant_override("margin_top", 12)
		margin.add_theme_constant_override("margin_right", 16)
		margin.add_theme_constant_override("margin_bottom", 12)
		card.add_child(margin)

		var vbox: VBoxContainer = VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 8)
		margin.add_child(vbox)

		# Kopfzeile: Team + Rollen + Punkte
		var top_row: HBoxContainer = HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 10)
		vbox.add_child(top_row)

		var dot: ColorRect = ColorRect.new()
		dot.custom_minimum_size = Vector2(14, 14)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = t_color
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_row.add_child(dot)

		var hdr_lbl: Label = Label.new()
		hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hdr_lbl.text = "%s (Kürzer: %s | Antworter: %s)" % [t_name, str(td["cutter_name"]), str(td["answerer_name"])]
		hdr_lbl.add_theme_font_size_override("font_size", 18)
		hdr_lbl.add_theme_color_override("font_color", t_color)
		hdr_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		top_row.add_child(hdr_lbl)

		var pts_lbl: Label = Label.new()
		pts_lbl.text = "+%d Pkt" % pts if is_ok else "0 Pkt"
		pts_lbl.add_theme_font_size_override("font_size", 22)
		pts_lbl.add_theme_color_override("font_color", Color(0.42, 1.0, 0.56) if is_ok else Color(1.0, 0.45, 0.45))
		top_row.add_child(pts_lbl)

		# Wort-fuer-Wort Aufschluesselung (ohne extra Rahmen, nur dezente dunkle Flaeche)
		var word_panel: PanelContainer = PanelContainer.new()
		var word_style: StyleBoxFlat = StyleBoxFlat.new()
		word_style.bg_color = Color(0.04, 0.05, 0.08, 0.5)
		word_style.set_corner_radius_all(6)
		word_style.content_margin_left = 12
		word_style.content_margin_right = 12
		word_style.content_margin_top = 8
		word_style.content_margin_bottom = 8
		word_panel.add_theme_stylebox_override("panel", word_style)
		vbox.add_child(word_panel)

		var inner_v: VBoxContainer = VBoxContainer.new()
		inner_v.add_theme_constant_override("separation", 8)
		word_panel.add_child(inner_v)

		var cut_word_noun: String = "1 Wort" if cut_count == 1 else "%d Wörter" % cut_count
		var words_header: Label = Label.new()
		words_header.text = "%s hat %s gestrichen:" % [str(td["cutter_name"]), cut_word_noun]
		words_header.add_theme_font_size_override("font_size", 18)
		words_header.add_theme_color_override("font_color", Color(0.86, 0.88, 0.94, 1.0))
		words_header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		inner_v.add_child(words_header)

		var words_flow: HFlowContainer = HFlowContainer.new()
		words_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words_flow.add_theme_constant_override("h_separation", 8)
		words_flow.add_theme_constant_override("v_separation", 6)
		words_flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner_v.add_child(words_flow)

		for wi in range(current_words.size()):
			var is_cut: bool = wi in cut_indices
			var word_lbl: Label = Label.new()
			word_lbl.text = current_words[wi]
			word_lbl.add_theme_font_size_override("font_size", 20)
			word_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if is_cut:
				word_lbl.add_theme_color_override("font_color", Color(1.0, 0.56, 0.56, 0.72))
				var outline_bar: ColorRect = ColorRect.new()
				outline_bar.color = Color(0.04, 0.04, 0.06, 0.95)
				outline_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
				outline_bar.anchor_left = 0.0
				outline_bar.anchor_right = 1.0
				outline_bar.anchor_top = 0.5
				outline_bar.anchor_bottom = 0.5
				outline_bar.offset_left = -2.0
				outline_bar.offset_right = 2.0
				outline_bar.offset_top = -2.5
				outline_bar.offset_bottom = 2.5
				word_lbl.add_child(outline_bar)

				var strike_bar: ColorRect = ColorRect.new()
				strike_bar.color = Color(1.0, 0.30, 0.30, 1.0)
				strike_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
				strike_bar.anchor_left = 0.0
				strike_bar.anchor_right = 1.0
				strike_bar.anchor_top = 0.5
				strike_bar.anchor_bottom = 0.5
				strike_bar.offset_left = -1.0
				strike_bar.offset_right = 1.0
				strike_bar.offset_top = -1.5
				strike_bar.offset_bottom = 1.5
				word_lbl.add_child(strike_bar)
			else:
				word_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
			words_flow.add_child(word_lbl)

		# Antwort + Spielleiter-Korrektur-Button
		var foot_row: HBoxContainer = HBoxContainer.new()
		foot_row.add_theme_constant_override("separation", 12)
		vbox.add_child(foot_row)

		var ans_vbox: VBoxContainer = VBoxContainer.new()
		ans_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ans_vbox.add_theme_constant_override("separation", 2)
		foot_row.add_child(ans_vbox)

		var ans_meta_lbl: Label = Label.new()
		ans_meta_lbl.text = "Antwort von %s:" % str(td["answerer_name"])
		ans_meta_lbl.add_theme_font_size_override("font_size", 15)
		ans_meta_lbl.add_theme_color_override("font_color", Color(0.75, 0.80, 0.90))
		ans_vbox.add_child(ans_meta_lbl)

		var ans_lbl: Label = Label.new()
		ans_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ans_lbl.text = ans_txt
		ans_lbl.add_theme_font_size_override("font_size", 32)
		ans_lbl.add_theme_color_override("font_color", Color.WHITE)
		ans_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.06, 0.96))
		ans_lbl.add_theme_constant_override("outline_size", 8)
		ans_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ans_vbox.add_child(ans_lbl)

		var toggle_btn: Button = Button.new()
		toggle_btn.custom_minimum_size = Vector2(150, 36)
		toggle_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		toggle_btn.add_theme_font_size_override("font_size", 16)
		toggle_btn.pressed.connect(_on_toggle_team_correct.bind(t_name))
		_apply_override_btn_style(toggle_btn, is_ok, cut_count)
		foot_row.add_child(toggle_btn)

		results_grid.add_child(card)
		reveal_ui_refs[t_name] = {
			"points_lbl": pts_lbl,
			"toggle_btn": toggle_btn
		}

	_connect_buttons_sfx(results_grid)

func _apply_override_btn_style(btn: Button, is_ok: bool, cut_count: int):
	btn.theme_type_variation = &"SmallButton"
	if is_ok:
		btn.text = "Als Falsch (0)"
		btn.add_theme_color_override("font_color", Color(1.0, 0.68, 0.70))
	else:
		btn.text = "Als Richtig (+%d)" % cut_count
		btn.add_theme_color_override("font_color", Color(0.62, 0.96, 0.72))

func _on_toggle_team_correct(t_name: String):
	if current_phase != GamePhase.REVEAL or not round_team_data.has(t_name):
		return
	var td: Dictionary = round_team_data[t_name]
	var next_ok: bool = not bool(td.get("is_correct", false))
	td["is_correct"] = next_ok
	var cut_count: int = int(td.get("cut_count", 0))
	var pts: int = cut_count if next_ok else 0
	td["round_points"] = pts
	team_scores[t_name] = int(base_scores_this_round.get(t_name, 0)) + pts

	if reveal_ui_refs.has(t_name):
		var refs: Dictionary = reveal_ui_refs[t_name]
		var pts_lbl: Label = refs["points_lbl"]
		var toggle_btn: Button = refs["toggle_btn"]
		pts_lbl.text = "+%d Pkt" % pts if next_ok else "0 Pkt"
		pts_lbl.add_theme_color_override("font_color", Color(0.42, 1.0, 0.56) if next_ok else Color(1.0, 0.45, 0.45))
		_apply_override_btn_style(toggle_btn, next_ok, cut_count)

	_update_scoreboard_ui()

	var leaders_now: Array[String] = _get_tied_leaders()
	if current_round >= REGULAR_ROUNDS and leaders_now.size() == 1:
		btn_next_round.text = "SIEGEREHRUNG"
	elif current_round >= REGULAR_ROUNDS and leaders_now.size() > 1:
		btn_next_round.text = "DEATHMATCH STARTEN"
	else:
		btn_next_round.text = "NÄCHSTE RUNDE"

func _process(delta: float):
	if current_phase == GamePhase.COUNTDOWN_CUT or current_phase == GamePhase.COUNTDOWN_ANSWER:
		countdown_timer -= delta
		var next_txt: String = "3"
		if countdown_timer <= 1.0:
			next_txt = "1"
		elif countdown_timer <= 2.0:
			next_txt = "2"
		if next_txt != countdown_text and countdown_timer > 0.0:
			countdown_text = next_txt
			_animate_countdown_pop(countdown_text, Color(1.0, 0.85, 0.25, 1.0))
			NetworkManager.broadcast({
				"type": "fk_countdown",
				"phase_token": _get_phase_token(),
				"text": countdown_text,
				"unlocked": false
			})
		if countdown_timer <= 0.0:
			if current_phase == GamePhase.COUNTDOWN_CUT:
				_begin_cutting_phase()
			else:
				_begin_answering_phase()
		return

	if current_phase != GamePhase.CUTTING and current_phase != GamePhase.ANSWERING:
		return
	if timer_paused:
		return

	if _timer_grace > 0.0:
		_timer_grace = maxf(0.0, _timer_grace - delta)
		return

	timer_remaining -= delta
	var cur_sec: int = maxi(0, ceili(timer_remaining))
	if cur_sec <= 5 and cur_sec > 0 and cur_sec != _last_tick_second:
		_last_tick_second = cur_sec
		AudioManager.play_sfx("timer_tick")

	_update_timer_ui()

	if timer_remaining <= 0.0:
		if current_phase == GamePhase.CUTTING:
			_begin_answer_countdown()
		elif current_phase == GamePhase.ANSWERING:
			_begin_reveal_phase()

func _update_timer_ui():
	var secs: int = maxi(0, ceili(timer_remaining))
	if timer_label:
		timer_label.text = "%d s" % secs
		if secs <= 5:
			timer_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35, 1.0))
		else:
			timer_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.35, 1.0))
	if timer_bar:
		timer_bar.value = maxf(0.0, timer_remaining)

func _on_pause_timer_pressed():
	timer_paused = not timer_paused
	if btn_pause_timer:
		btn_pause_timer.text = "Weiter" if timer_paused else "Pause"

func _on_skip_phase_pressed():
	if current_phase == GamePhase.CUTTING:
		_begin_answer_countdown()
	elif current_phase == GamePhase.ANSWERING:
		_begin_reveal_phase()

func _on_next_round_pressed():
	if current_phase != GamePhase.REVEAL:
		return

	if current_round < REGULAR_ROUNDS:
		current_round += 1
		_start_new_round()
		return

	var leaders: Array[String] = _get_tied_leaders()
	if leaders.size() <= 1:
		var win_name: String = leaders[0] if not leaders.is_empty() else ""
		var winning_team: Dictionary = {}
		for t in teams_cache:
			if str(t.get("name", "")) == win_name:
				winning_team = t
				break
		_trigger_victory(winning_team)
	else:
		is_deathmatch = true
		active_team_names = leaders
		current_round += 1
		_start_new_round()

func _get_tied_leaders() -> Array[String]:
	var max_score: int = -999999
	for t_name in active_team_names:
		var sc: int = int(team_scores.get(t_name, 0))
		if sc > max_score:
			max_score = sc
	var leaders: Array[String] = []
	for t_name in active_team_names:
		if int(team_scores.get(t_name, 0)) == max_score:
			leaders.append(t_name)
	return leaders

func _update_scoreboard_ui():
	if not score_container:
		return
	for child in score_container.get_children():
		child.queue_free()

	for t in teams_cache:
		var t_name: String = str(t.get("name", "Team"))
		var t_color: Color = t.get("color", Color.WHITE)
		var sc: int = int(team_scores.get(t_name, 0))
		var is_active: bool = (t_name in active_team_names)

		var badge: PanelContainer = PanelContainer.new()
		badge.custom_minimum_size = Vector2(0, 46)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if is_deathmatch and not is_active:
			badge.modulate = Color(0.4, 0.4, 0.4, 0.45)

		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color(0.08, 0.09, 0.14, 0.92)
		style.border_color = t_color
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		style.content_margin_left = 14
		style.content_margin_right = 14
		style.content_margin_top = 6
		style.content_margin_bottom = 6
		badge.add_theme_stylebox_override("panel", style)

		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_theme_constant_override("separation", 10)
		badge.add_child(hbox)

		var dot: ColorRect = ColorRect.new()
		dot.custom_minimum_size = Vector2(14, 14)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = t_color
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(dot)

		var lbl_name: Label = Label.new()
		lbl_name.text = t_name
		lbl_name.add_theme_font_size_override("font_size", 20)
		lbl_name.add_theme_color_override("font_color", t_color)
		hbox.add_child(lbl_name)

		var sep: Label = Label.new()
		sep.text = "|"
		sep.add_theme_font_size_override("font_size", 18)
		sep.add_theme_color_override("font_color", Color(0.45, 0.48, 0.56))
		hbox.add_child(sep)

		var lbl_pts: Label = Label.new()
		lbl_pts.text = "%d Pkt" % sc
		lbl_pts.add_theme_font_size_override("font_size", 20)
		lbl_pts.add_theme_color_override("font_color", Color.WHITE if sc >= 0 else Color(1.0, 0.4, 0.4))
		hbox.add_child(lbl_pts)

		score_container.add_child(badge)

func _sync_all_phones_for_current_phase():
	for pid in NetworkManager.player_sessions.keys():
		_send_phone_state_for_player(int(pid))

func _send_phone_state_for_player(pid: int):
	if current_phase == GamePhase.INTRO or current_phase == GamePhase.VICTORY:
		NetworkManager.send_to_player(pid, {
			"type": "state_change",
			"state": "waiting",
			"title": "Frage kürzen",
			"message": "Bitte schau auf den Hauptbildschirm."
		})
		return

	var t_name: String = _find_team_name_for_player(pid)
	if t_name.is_empty() or not (t_name in active_team_names) or not round_team_data.has(t_name):
		if is_deathmatch:
			NetworkManager.send_to_player(pid, {
				"type": "state_change",
				"state": "inactive",
				"title": "DEATHMATCH",
				"message": "Deathmatch! Nur die führenden Teams spielen um den Sieg."
			})
		else:
			NetworkManager.send_to_player(pid, {
				"type": "state_change",
				"state": "waiting",
				"title": "Frage kürzen",
				"message": "Bitte schau auf den Hauptbildschirm."
			})
		return

	var td: Dictionary = round_team_data[t_name]
	if current_phase == GamePhase.REVEAL:
		NetworkManager.send_to_player(pid, {
			"type": "state_change",
			"state": "waiting",
			"title": "Auflösung Runde %d" % current_round,
			"message": "Lösung: %s | Schau auf den Hauptbildschirm!" % str(current_question.get("answer", ""))
		})
		return

	if current_phase == GamePhase.COUNTDOWN_CUT or current_phase == GamePhase.CUTTING:
		var is_locked: bool = (current_phase == GamePhase.COUNTDOWN_CUT)
		if pid == int(td["cutter_id"]):
			if bool(td["cut_submitted"]):
				NetworkManager.send_to_player(pid, {
					"type": "state_change",
					"state": "waiting",
					"title": "Frage gekürzt!",
					"message": "Warte auf die anderen Teams..."
				})
			else:
				var word_arr: Array = []
				for w in current_words:
					word_arr.append(w)
				NetworkManager.send_to_player(pid, {
					"type": "state_change",
					"state": "frage_kuerzen_cut",
					"phase_token": _get_phase_token(),
					"locked": is_locked,
					"countdown_text": countdown_text if is_locked else "GO!",
					"round": current_round,
					"total_rounds": REGULAR_ROUNDS,
					"is_deathmatch": is_deathmatch,
					"partner_name": str(td["answerer_name"]),
					"words": word_arr,
					"max_cut": maxi(0, word_arr.size() - 1)
				})
		else:
			NetworkManager.send_to_player(pid, {
				"type": "state_change",
				"state": "waiting",
				"title": "Frage kürzen",
				"message": "Warte auf %s... Gleich bekommst du die gekürzte Frage!" % str(td["cutter_name"])
			})
		return

	if current_phase == GamePhase.COUNTDOWN_ANSWER or current_phase == GamePhase.ANSWERING:
		var is_locked: bool = (current_phase == GamePhase.COUNTDOWN_ANSWER)
		if pid == int(td["answerer_id"]):
			if bool(td["answer_submitted"]):
				NetworkManager.send_to_player(pid, {
					"type": "state_change",
					"state": "waiting",
					"title": "Antwort eingereicht!",
					"message": "Warte auf die Auflösung..."
				})
			else:
				NetworkManager.send_to_player(pid, {
					"type": "state_change",
					"state": "frage_kuerzen_answer",
					"phase_token": _get_phase_token(),
					"locked": is_locked,
					"countdown_text": countdown_text if is_locked else "GO!",
					"round": current_round,
					"total_rounds": REGULAR_ROUNDS,
					"is_deathmatch": is_deathmatch,
					"cutter_name": str(td["cutter_name"]),
					"cut_count": int(td["cut_count"]),
					"shortened_question": str(td["shortened_question"])
				})
		else:
			NetworkManager.send_to_player(pid, {
				"type": "state_change",
				"state": "waiting",
				"title": "Antwortphase",
				"message": "%s beantwortet gleich deine gekürzte Frage!" % str(td["answerer_name"]) if is_locked else "%s beantwortet jetzt deine gekürzte Frage!" % str(td["answerer_name"])
			})

func _find_team_name_for_player(pid: int) -> String:
	for t in teams_cache:
		for p in t.get("players", []):
			if p is Dictionary and _get_player_id(p) == pid:
				return str(t.get("name", ""))
	return ""

func _sanitize_cut_indices(raw_indices: Array) -> Array[int]:
	var cleaned: Array[int] = []
	var max_allowed: int = maxi(0, current_words.size() - 1)
	for entry in raw_indices:
		var idx: int = int(entry)
		if idx >= 0 and idx < current_words.size() and not (idx in cleaned):
			if cleaned.size() < max_allowed:
				cleaned.append(idx)
	cleaned.sort()
	return cleaned

func _build_shortened_question(cut_indices: Array[int]) -> String:
	var kept: Array[String] = []
	for i in range(current_words.size()):
		if not (i in cut_indices):
			kept.append(current_words[i])
	if kept.is_empty() and not current_words.is_empty():
		kept.append(current_words[0])
	return " ".join(kept)

func _on_network_message(player_id: int, data: Dictionary):
	var msg_type: String = str(data.get("type", ""))
	var t_name: String = _find_team_name_for_player(player_id)
	if t_name.is_empty() or not (t_name in active_team_names) or not round_team_data.has(t_name):
		return

	var td: Dictionary = round_team_data[t_name]

	if current_phase == GamePhase.CUTTING and player_id == int(td["cutter_id"]):
		if msg_type == "fk_cut_draft":
			if not bool(td["cut_submitted"]):
				td["cut_indices"] = _sanitize_cut_indices(data.get("cut_indices", []))
		elif msg_type == "fk_cut_submit":
			if bool(td["cut_submitted"]):
				return
			td["cut_indices"] = _sanitize_cut_indices(data.get("cut_indices", []))
			td["cut_submitted"] = true
			AudioManager.play_sfx("button_press")
			if participant_cards.has(t_name):
				var card: Node = participant_cards[t_name]
				card.set_answer("Eingereicht!")

			var all_done: bool = true
			for tn in round_team_order:
				if not bool(round_team_data[tn]["cut_submitted"]):
					all_done = false
					break
			if all_done:
				_begin_answer_countdown()

	elif current_phase == GamePhase.ANSWERING and player_id == int(td["answerer_id"]):
		if msg_type == "fk_answer_draft":
			if not bool(td["answer_submitted"]):
				td["answer_text"] = str(data.get("answer", ""))
		elif msg_type == "fk_answer_submit":
			if bool(td["answer_submitted"]):
				return
			td["answer_text"] = str(data.get("answer", "")).strip_edges()
			td["answer_submitted"] = true
			AudioManager.play_sfx("button_press")
			if participant_cards.has(t_name):
				var card: Node = participant_cards[t_name]
				card.set_answer("Eingereicht!")

			var all_done: bool = true
			for tn in round_team_order:
				if not bool(round_team_data[tn]["answer_submitted"]):
					all_done = false
					break
			if all_done:
				_begin_reveal_phase()

func _on_client_connected(player_id: int, _player_name: String = ""):
	_send_phone_state_for_player(player_id)

func _normalize_text(txt: String) -> String:
	var s: String = txt.to_lower().strip_edges()
	s = s.replace("ä", "ae").replace("ö", "oe").replace("ü", "ue").replace("ß", "ss")
	var out: String = ""
	for i in range(s.length()):
		var c: String = s[i]
		var code: int = c.unicode_at(0)
		var is_alnum: bool = (code >= 48 and code <= 57) or (code >= 97 and code <= 122) or c == " "
		if is_alnum:
			out += c
	var parts: PackedStringArray = out.split(" ", false)
	var clean_parts: Array[String] = []
	for idx in range(parts.size()):
		var w: String = parts[idx]
		if idx == 0 and (w == "der" or w == "die" or w == "das" or w == "ein" or w == "eine" or w == "einen"):
			continue
		clean_parts.append(w)
	return " ".join(clean_parts)

func _levenshtein(a: String, b: String) -> int:
	var n: int = a.length()
	var m: int = b.length()
	if n == 0:
		return m
	if m == 0:
		return n
	var prev: Array[int] = []
	for j in range(m + 1):
		prev.append(j)
	for i in range(1, n + 1):
		var curr: Array[int] = [i]
		for j in range(1, m + 1):
			var cost: int = 0 if a[i - 1] == b[j - 1] else 1
			var val: int = mini(mini(curr[j - 1] + 1, prev[j] + 1), prev[j - 1] + cost)
			curr.append(val)
		prev = curr
	return prev[m]

func _is_answer_correct(submitted: String, q: Dictionary) -> bool:
	var norm_sub: String = _normalize_text(submitted)
	if norm_sub.is_empty():
		return false

	var candidates: Array[String] = [_normalize_text(str(q.get("answer", "")))]
	for al in q.get("aliases", []):
		candidates.append(_normalize_text(str(al)))

	for target in candidates:
		if target.is_empty():
			continue
		if norm_sub == target:
			return true
		var is_numeric: bool = target.is_valid_int()
		if not is_numeric:
			var dist: int = _levenshtein(norm_sub, target)
			if target.length() >= 8 and dist <= 2:
				return true
			elif target.length() >= 4 and dist <= 1:
				return true
	return false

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
			if p is Dictionary:
				var pid: int = _get_player_id(p)
				if pid != -1 and NetworkManager.player_sessions.has(pid):
					NetworkManager.player_sessions[pid]["score"] += points

	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Frage kürzen",
		"message": "%s hat Frage kürzen gewonnen!" % str(winning_team.get("name", "Ein Team"))
	})

	if winner_overlay:
		winner_overlay.visible = true
		winner_overlay.setup_winner(winning_team, points)

func _connect_buttons_sfx(node: Node):
	if node is BaseButton:
		if not node.pressed.is_connected(_play_btn_sfx):
			node.pressed.connect(_play_btn_sfx)
	for child in node.get_children():
		_connect_buttons_sfx(child)

func _play_btn_sfx():
	AudioManager.play_sfx("button_press")
