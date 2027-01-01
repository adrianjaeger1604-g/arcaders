extends Control

const STARTING_CHIPS: int = 10
const MAX_ROUNDS: int = 7
const SMALL_BLIND_AMT: int = 1
const BIG_BLIND_AMT: int = 2
const PANEL_SIDE_STYLE: StyleBox = preload("res://resources/panel_side_style.tres")

const QUESTION_POOL: Array[Dictionary] = [
	{
		"question": "Wie viele Stufen hat die längste durchgehende Treppe der Welt an der Niesenbahn in der Schweiz?",
		"answer": 11674.0,
		"unit": "Stufen",
		"hint1": "Wer bis ganz oben steigt, bezwingt mehr als zwanzigmal so viele Stufen wie am Südturm des Kölner Doms.",
		"hint2": "Es sind deutlich mehr Stufen als der Mount Everest in Metern hoch ist, aber knapp weniger als die vierfache Höhe der Zugspitze in Metern."
	},
	{
		"question": "Wie viele Minuten dauerte der Britisch Sansibarische Krieg von 1896, der kürzeste anerkannte Krieg der Geschichte?",
		"answer": 38.0,
		"unit": "Minuten",
		"hint1": "Der gesamte Konflikt war schneller vorbei als eine einzige reguläre Halbzeit im Fußball.",
		"hint2": "Zwei Viertel eines NBA Basketballspiels zusammen dauern deutlich kürzer als dieser Krieg."
	},
	{
		"question": "Wie viele Fenster besitzt das Schloss Versailles in Frankreich insgesamt?",
		"answer": 2143.0,
		"unit": "Fenster",
		"hint1": "Das Schloss hat mehr einzelne Fenster, als unsere aktuelle Jahreszahl im Kalender angibt.",
		"hint2": "Wer fünf Jahre lang jeden Tag ein anderes Fenster öffnet, hat es noch nicht geschafft, nach sechs Jahren wäre man knapp fertig."
	},
	{
		"question": "Wie viele Meter tief ist das tiefste künstlich gebohrte Loch der Erde (Kola Bohrung SG 3 in Russland)?",
		"answer": 12262.0,
		"unit": "m",
		"hint1": "Die Bohrung reicht tiefer in die Erde hinab, als der Marianengraben an seiner tiefsten Stelle unter dem Meeresspiegel liegt.",
		"hint2": "Ein normales Passagierflugzeug auf typischer Reiseflughöhe fliegt etwas niedriger, als dieser Schacht tief ist."
	},
	{
		"question": "Wie viele Meter lang ist der Lærdalstunnel in Norwegen, der längste Straßentunnel der Welt?",
		"answer": 24509.0,
		"unit": "m",
		"hint1": "Der Tunnel ist spürbar länger als die halbe Strecke eines klassischen Marathonlaufs.",
		"hint2": "Würde man den Mount Everest dreimal der Länge nach aneinanderlegen, wäre diese Strecke etwas länger als der Tunnel."
	},
	{
		"question": "Wie viele einzelne Glasscheiben bilden zusammen die berühmte Pyramide im Hof des Louvre in Paris?",
		"answer": 673.0,
		"unit": "Scheiben",
		"hint1": "Es sind deutlich mehr Glasscheiben, als ein normales Kalenderjahr Tage hat, aber noch klar unter tausend.",
		"hint2": "Ein verbreiteter Mythos nennt die Zahl des Teufels, doch in Wirklichkeit wurden noch ganz knapp mehr Scheiben verbaut."
	},
	{
		"question": "Wie viele Sekunden dauerte der allererste erfolgreiche Motorflug der Gebrüder Wright im Jahr 1903?",
		"answer": 12.0,
		"unit": "Sekunden",
		"hint1": "Der erste Motorflug der Menschheit war kürzer als eine halbe Minute.",
		"hint2": "Usain Bolt braucht für seinen 100 Meter Weltrekord nur ganz knapp weniger Zeit, als dieser Flug in der Luft war."
	},
	{
		"question": "Wie viele Meter hoch ist die Christusstatue (Cristo Redentor) in Rio de Janeiro allein (ohne Sockel)?",
		"answer": 30.0,
		"unit": "m",
		"hint1": "Ohne ihren Sockel ist diese berühmte Statue deutlich kleiner als die Freiheitsstatue in New York.",
		"hint2": "Ein ausgewachsener Blauwal erreicht der Länge nach ungefähr genau die Höhe dieser Statue."
	},
	{
		"question": "Wie viele ganze Erdjahre braucht der Zwergplanet Pluto für eine einzige komplette Umrundung der Sonne?",
		"answer": 248.0,
		"unit": "Jahre",
		"hint1": "Seit seiner Entdeckung im Jahr 1930 hat Pluto noch nicht einmal die Hälfte einer einzigen Runde geschafft.",
		"hint2": "Ein einziges Pluto Jahr dauert fast exakt so lange, wie die USA seit ihrer Unabhängigkeitserklärung 1776 alt sind."
	},
	{
		"question": "Wie viele einzelne Knochen befinden sich allein in den beiden menschlichen Füßen zusammen?",
		"answer": 52.0,
		"unit": "Knochen",
		"hint1": "In beiden Füßen zusammen steckt ziemlich genau ein Viertel aller Knochen des gesamten menschlichen Körpers.",
		"hint2": "Beide Füße zusammen besitzen genauso viele Knochen, wie ein normales Jahr Kalenderwochen hat."
	},
	{
		"question": "Wie viele ganze Kilometer breit ist der Ärmelkanal an seiner schmalsten Stelle (Straße von Dover)?",
		"answer": 33.0,
		"unit": "km",
		"hint1": "Die schmalste Meerenge zwischen England und Frankreich ist kürzer als eine klassische Marathonstrecke.",
		"hint2": "Die Entfernung in Kilometern entspricht fast exakt der Anzahl der Zähne eines vollständigen Erwachsenengebisses."
	},
	{
		"question": "Wie viele Jahre bevor die Azteken ihre Hauptstadt Tenochtitlán gründeten, begann bereits der Lehrbetrieb an der Universität Oxford?",
		"answer": 229.0,
		"unit": "Jahre",
		"hint1": "Die Universität Oxford ist älter als das Aztekenreich, und zwar um mehr als zwei volle Jahrhunderte.",
		"hint2": "Die Zahl der Jahre dazwischen liegt etwas über der Anzahl aller Knochen im Körper eines erwachsenen Menschen."
	},
	{
		"question": "Wie viele ganze Meter lang war die Seawise Giant, das längste jemals gebaute Schiff der Welt?",
		"answer": 458.0,
		"unit": "m",
		"hint1": "Senkrecht aufgestellt wäre dieser Supertanker deutlich höher gewesen als der Pariser Eiffelturm.",
		"hint2": "Selbst das Empire State Building inklusive Antenne ist noch ein kleines Stück kürzer als dieses Schiff lang war."
	},
	{
		"question": "Wie viele Kilometer pro Stunde erreichte die stärkste jemals offiziell gemessene Windböe der Erde (Barrow Island 1996)?",
		"answer": 408.0,
		"unit": "km/h",
		"hint1": "Diese Böe war deutlich schneller als ein ICE Hochgeschwindigkeitszug im deutschen Linienbetrieb.",
		"hint2": "Selbst ein Formel 1 Rennwagen auf voller Geraden bleibt normalerweise noch unter dieser Geschwindigkeit."
	},
	{
		"question": "Wie viele Minuten reine Spielzeit dauerte das längste Profi Tennismatch der Geschichte (Isner gegen Mahut, Wimbledon 2010)?",
		"answer": 665.0,
		"unit": "Minuten",
		"hint1": "Das Match dauerte länger als die Kinofassung aller drei Herr der Ringe Filme hintereinander.",
		"hint2": "Es lief über elf volle Stunden, blieb aber noch unter einem halben Kalendertag."
	},
	{
		"question": "Wie viele Tonnen wog die komplette Saturn V Mondrakete beim Abheben der Apollo 11 Mission?",
		"answer": 2970.0,
		"unit": "Tonnen",
		"hint1": "Beim Start wog die Rakete mehr als fünf voll beladene Airbus A380 Passagierflugzeuge zusammen.",
		"hint2": "Ein ausgewachsener Blauwal wiegt rund 150 Tonnen, beim Start brachte die Rakete fast zwanzigmal so viel auf die Waage."
	},
	{
		"question": "Wie viele ganze Tage blieb Kosmonaut Waleri Poljakow während seines Weltrekord Flugs am Stück im Weltraum?",
		"answer": 437.0,
		"unit": "Tage",
		"hint1": "Er verbrachte mehr als ein komplettes Kalenderjahr ohne Pause in der Schwerelosigkeit.",
		"hint2": "Sein Rekord dauerte länger als vierzehn Monate, endete aber deutlich vor anderthalb Jahren."
	},
	{
		"question": "Vor wie vielen Millionen Jahren starben die nicht flugfähigen Dinosaurier am Ende der Kreidezeit aus?",
		"answer": 66.0,
		"unit": "Mio. Jahre",
		"hint1": "Die Zahl in Millionen Jahren liegt über einem halben Jahrhundert, aber noch klar unter hundert.",
		"hint2": "Als reine Zahl liegt das Alter ganz knapp über der Anzahl aller Felder eines klassischen Schachbretts."
	},
	{
		"question": "Wie viele Jahre vergingen insgesamt von der Grundsteinlegung des Kölner Doms bis zu seiner offiziellen Vollendung?",
		"answer": 632.0,
		"unit": "Jahre",
		"hint1": "Diese Bauzeit war mehr als doppelt so lang wie das gesamte bisherige Bestehen der USA.",
		"hint2": "Es vergingen spürbar mehr Jahre, als heute Treppenstufen auf die Plattform des Südturms hinaufführen."
	},
	{
		"question": "Wie viele ganze Meter hoch ist Hyperion in Kalifornien, der höchste bekannte lebende Baum der Erde?",
		"answer": 116.0,
		"unit": "m",
		"hint1": "Dieser einzelne Baum überragt die gesamte Freiheitsstatue in New York inklusive Sockel deutlich.",
		"hint2": "Umgestürzt wäre der Baum etwas länger als ein großes Fußballfeld, bleibt aber kleiner als der Kölner Dom."
	}
]

enum GamePhase {
	INTRO,
	ESTIMATE,
	READY_FOR_BET,
	BETTING,
	STREET_END,
	SHOWDOWN,
	VICTORY
}

var current_phase: GamePhase = GamePhase.INTRO
var current_round: int = 0
var is_deathmatch: bool = false
var deathmatch_round: int = 0
var deathmatch_teams: Array[String] = []

var available_questions: Array[Dictionary] = []
var current_question: Dictionary = {}

var seat_order: Array[String] = []
var team_states: Dictionary = {} # { team_name: Dictionary }
var small_blind_seat: int = -1
var big_blind_seat: int = -1
var active_turn_seat: int = -1

var betting_street: int = 1 # 1: Blinds/Pre-Hint, 2: Hint 1, 3: Hint 2, 4: Result
var pot: int = 0
var current_bet: int = 0
var hand_ended_by_fold: bool = false
var last_winner_names: Array[String] = []
var last_showdown_summary: String = ""
var discarded_split_chips: int = 0

var seat_nodes: Dictionary = {} # { team_name: Dictionary of Control refs }
var seat_positions: Dictionary = {} # { team_name: Vector2 }
var seat_angles: Dictionary = {} # { team_name: float }
var table_ellipse_center: Vector2 = Vector2.ZERO
var table_ellipse_rx: float = 380.0
var table_ellipse_ry: float = 140.0

@onready var pixel_back_btn = get_node_or_null("PixelBackButton")
@onready var bg_tilemap = get_node_or_null("BackgroundTileMap")
@onready var gameplay_bg = get_node_or_null("GameplayBg")
@onready var gameplay_dim = get_node_or_null("GameplayDim")

@onready var intro_container = $IntroContainer
@onready var start_game_button = $IntroContainer/VBox/StartGameButton

@onready var gameplay_container = $GameplayContainer
@onready var score_container = $GameplayContainer/MainMargin/MainVBox/TopHeader/ScoreContainer
@onready var round_label = $GameplayContainer/MainMargin/MainVBox/QuestionPanel/VBox/MetaRow/RoundLabel
@onready var phase_badge_label = $GameplayContainer/MainMargin/MainVBox/QuestionPanel/VBox/MetaRow/PhaseBadgeLabel
@onready var question_label = $GameplayContainer/MainMargin/MainVBox/QuestionPanel/VBox/QuestionLabel
@onready var hint1_label = $GameplayContainer/MainMargin/MainVBox/QuestionPanel/VBox/HintsRow/Hint1Box/Hint1Label
@onready var hint2_label = $GameplayContainer/MainMargin/MainVBox/QuestionPanel/VBox/HintsRow/Hint2Box/Hint2Label
@onready var result_label = $GameplayContainer/MainMargin/MainVBox/QuestionPanel/VBox/HintsRow/ResultBox/ResultLabel

@onready var table_stage = $GameplayContainer/MainMargin/MainVBox/TableStage
@onready var table_canvas = $GameplayContainer/MainMargin/MainVBox/TableStage/PokerTableCanvas
@onready var pot_value_label = $GameplayContainer/MainMargin/MainVBox/TableStage/CenterPotOverlay/PotBox/PotValueLabel
@onready var current_bet_label = $GameplayContainer/MainMargin/MainVBox/TableStage/CenterPotOverlay/PotBox/CurrentBetLabel
@onready var side_pot_info_label = $GameplayContainer/MainMargin/MainVBox/TableStage/CenterPotOverlay/PotBox/SidePotInfoLabel
@onready var seats_layer = $GameplayContainer/MainMargin/MainVBox/TableStage/SeatsLayer

@onready var status_label = $GameplayContainer/MainMargin/MainVBox/BottomPanel/HBox/StatusLabel
@onready var btn_force_fold = $GameplayContainer/MainMargin/MainVBox/BottomPanel/HBox/BtnForceFold
@onready var btn_continue = $GameplayContainer/MainMargin/MainVBox/BottomPanel/HBox/BtnContinue
@onready var winner_overlay = $MinigameWinnerOverlay

func _ready():
	AudioManager.play_music("small_blind_big_brain")
	NetworkManager.message_received.connect(_on_network_message)
	NetworkManager.client_connected.connect(_on_client_connected)

	_init_teams()
	_load_gameplay_background()
	_connect_signals()
	_connect_buttons_sfx(self)

	current_phase = GamePhase.INTRO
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
		"title": "Setzen und Schätzen",
		"message": "Erkläre die Regeln... Warten auf Start."
	})

func _exit_tree():
	if NetworkManager.message_received.is_connected(_on_network_message):
		NetworkManager.message_received.disconnect(_on_network_message)
	if NetworkManager.client_connected.is_connected(_on_client_connected):
		NetworkManager.client_connected.disconnect(_on_client_connected)

func _setup_intro_scroll():
	var scroll_area = get_node_or_null("IntroContainer/VBox/ScrollArea")
	var inst_lbl = get_node_or_null("IntroContainer/VBox/ScrollArea/InstructionContainer/Instruction")
	if scroll_area and inst_lbl:
		await get_tree().process_frame
		if is_instance_valid(inst_lbl) and is_instance_valid(scroll_area):
			var content_h = inst_lbl.get_minimum_size().y + 8.0
			scroll_area.custom_minimum_size.y = clampf(content_h, 80.0, 480.0)

func _load_texture_safe(res_path: String) -> Texture2D:
	if FileAccess.file_exists(res_path):
		var bytes = FileAccess.get_file_as_bytes(res_path)
		if not bytes.is_empty():
			var img = Image.new()
			if img.load_png_from_buffer(bytes) == OK or img.load_jpg_from_buffer(bytes) == OK:
				return ImageTexture.create_from_image(img)
	if ResourceLoader.exists(res_path):
		var t = load(res_path)
		if t is Texture2D:
			return t
	return null

func _load_gameplay_background():
	if not gameplay_bg:
		return
	var tex = _load_texture_safe("res://assets/minigames/small_blind_big_brain/small_blind_big_brain_bg.png")
	if tex == null:
		tex = _load_texture_safe("res://assets/minigames/small_blind_big_brain/small_blind_big_brain_bg.jpg")
	if tex != null:
		gameplay_bg.texture = tex

func _init_teams():
	var raw_teams: Array = NetworkManager.computed_teams.duplicate(true)
	if raw_teams.is_empty():
		raw_teams = [
			{"name": "Team Rot", "color": Color(0.95, 0.3, 0.3), "players": [{"name": "Spieler 1", "id": 1, "character": "Cedric"}]},
			{"name": "Team Blau", "color": Color(0.3, 0.6, 1.0), "players": [{"name": "Spieler 2", "id": 2, "character": "Luca"}]},
			{"name": "Team Grün", "color": Color(0.3, 0.85, 0.45), "players": [{"name": "Spieler 3", "id": 3, "character": "Anna"}]}
		]

	seat_order.clear()
	team_states.clear()
	for t in raw_teams:
		var t_name: String = t.get("name", "Team")
		seat_order.append(t_name)
		team_states[t_name] = {
			"team": t,
			"chips": STARTING_CHIPS,
			"eliminated": false,
			"in_deathmatch": false,
			"has_estimate": false,
			"estimate_value": 0.0,
			"estimate_display": "",
			"estimate_by": "",
			"folded": false,
			"all_in": false,
			"street_bet": 0,
			"total_bet": 0,
			"has_acted": false,
			"last_action": "",
			"won_amount": 0
		}

func _connect_signals():
	if start_game_button:
		start_game_button.pressed.connect(_on_start_game_pressed)
	if btn_continue:
		btn_continue.pressed.connect(_on_continue_pressed)
	if btn_force_fold:
		btn_force_fold.pressed.connect(_on_force_fold_pressed)
	if table_canvas:
		table_canvas.draw.connect(_on_poker_table_draw)
	if table_stage:
		table_stage.resized.connect(_layout_seats_and_redraw)

func _connect_buttons_sfx(node: Node):
	if node is BaseButton:
		node.pressed.connect(func(): AudioManager.play_sfx("button_press"))
	for child in node.get_children():
		_connect_buttons_sfx(child)

# ==============================================================================
# SPIELSTART & RUNDENABLAUF
# ==============================================================================

func _on_start_game_pressed():
	intro_container.visible = false
	if bg_tilemap:
		bg_tilemap.visible = false
	if gameplay_bg:
		gameplay_bg.visible = true
	if gameplay_dim:
		gameplay_dim.visible = true
	if pixel_back_btn:
		pixel_back_btn.visible = true

	gameplay_container.visible = true
	available_questions = QUESTION_POOL.duplicate(true)
	available_questions.shuffle()

	current_round = 0
	is_deathmatch = false
	deathmatch_round = 0
	deathmatch_teams.clear()
	small_blind_seat = -1
	big_blind_seat = -1

	_build_seat_cards()
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_layout_seats_and_redraw()
	_start_next_hand()

func _start_next_hand():
	current_round += 1
	if is_deathmatch:
		deathmatch_round += 1

	if available_questions.is_empty():
		available_questions = QUESTION_POOL.duplicate(true)
		available_questions.shuffle()
	current_question = available_questions.pop_front()

	# Rundenwerte zurücksetzen
	pot = 0
	current_bet = 0
	betting_street = 1
	active_turn_seat = -1
	hand_ended_by_fold = false
	last_winner_names.clear()
	last_showdown_summary = ""
	discarded_split_chips = 0

	for t_name in seat_order:
		var st: Dictionary = team_states[t_name]
		if st["chips"] <= 0:
			st["eliminated"] = true
		st["has_estimate"] = false
		st["estimate_value"] = 0.0
		st["estimate_display"] = ""
		st["estimate_by"] = ""
		st["folded"] = false
		st["all_in"] = false
		st["street_bet"] = 0
		st["total_bet"] = 0
		st["has_acted"] = false
		st["last_action"] = "Ausgeschieden" if st["eliminated"] else ""
		st["won_amount"] = 0

	# Prüfen ob vor Handbeginn nur noch <= 1 Team übrig ist
	var eligible: Array[int] = _get_eligible_seats_for_hand()
	if eligible.size() <= 1:
		_finish_minigame()
		return

	# Small Blind & Big Blind im Uhrzeigersinn rotieren
	if small_blind_seat == -1:
		small_blind_seat = eligible[0]
	else:
		small_blind_seat = _next_eligible_seat_after(small_blind_seat)
	big_blind_seat = _next_eligible_seat_after(small_blind_seat)

	# Blinds einsammeln
	var sb_name: String = seat_order[small_blind_seat]
	var bb_name: String = seat_order[big_blind_seat]
	var sb_paid: int = _deduct_chips(sb_name, SMALL_BLIND_AMT)
	var bb_paid: int = _deduct_chips(bb_name, BIG_BLIND_AMT)
	current_bet = maxi(sb_paid, bb_paid)

	team_states[sb_name]["last_action"] = "Small Blind (%d)" % sb_paid if not team_states[sb_name]["all_in"] else "ALL-IN (%d)" % sb_paid
	team_states[bb_name]["last_action"] = "Big Blind (%d)" % bb_paid if not team_states[bb_name]["all_in"] else "ALL-IN (%d)" % bb_paid

	current_phase = GamePhase.ESTIMATE
	_update_all_ui()
	_sync_all_phones()

func _deduct_chips(team_name: String, amount: int) -> int:
	var st: Dictionary = team_states[team_name]
	var actual: int = mini(maxi(0, amount), int(st["chips"]))
	st["chips"] -= actual
	st["street_bet"] += actual
	st["total_bet"] += actual
	pot += actual
	if st["chips"] <= 0:
		st["chips"] = 0
		st["all_in"] = true
	return actual

func _get_eligible_seats_for_hand() -> Array[int]:
	var res: Array[int] = []
	for i in range(seat_order.size()):
		var t_name: String = seat_order[i]
		var st: Dictionary = team_states[t_name]
		if st["eliminated"]:
			continue
		if is_deathmatch and not st["in_deathmatch"]:
			continue
		res.append(i)
	return res

func _next_eligible_seat_after(from_seat: int) -> int:
	var n: int = seat_order.size()
	for offset in range(1, n + 1):
		var idx: int = (from_seat + offset) % n
		var t_name: String = seat_order[idx]
		var st: Dictionary = team_states[t_name]
		if st["eliminated"]:
			continue
		if is_deathmatch and not st["in_deathmatch"]:
			continue
		return idx
	return from_seat

func _next_betting_seat_after(from_seat: int, only_needing_action: bool = true) -> int:
	var n: int = seat_order.size()
	for offset in range(1, n + 1):
		var idx: int = (from_seat + offset) % n
		var t_name: String = seat_order[idx]
		var st: Dictionary = team_states[t_name]
		if not _is_team_active_in_hand(st):
			continue
		if st["all_in"]:
			continue
		if only_needing_action and st["has_acted"] and st["street_bet"] >= current_bet:
			continue
		return idx
	return -1

func _is_team_active_in_hand(st: Dictionary) -> bool:
	if st["eliminated"] or st["folded"]:
		return false
	if is_deathmatch and not st["in_deathmatch"]:
		return false
	return true

func _count_non_folded() -> int:
	var c: int = 0
	for t_name in seat_order:
		if _is_team_active_in_hand(team_states[t_name]):
			c += 1
	return c

func _get_actionable_team_names() -> Array[String]:
	var res: Array[String] = []
	for t_name in seat_order:
		var st: Dictionary = team_states[t_name]
		if _is_team_active_in_hand(st) and not st["all_in"]:
			res.append(t_name)
	return res

# ==============================================================================
# PHASENWECHSEL: SCHÄTZEN -> SETZRUNDE -> HINWEISE -> SHOWDOWN
# ==============================================================================

func _check_all_estimates_submitted():
	for idx in _get_eligible_seats_for_hand():
		var st: Dictionary = team_states[seat_order[idx]]
		if not st["has_estimate"]:
			return
	current_phase = GamePhase.READY_FOR_BET
	AudioManager.play_sfx("settings_open")
	_update_all_ui()
	_sync_all_phones()

func _begin_betting_street(street_num: int):
	betting_street = street_num
	current_phase = GamePhase.BETTING

	if street_num >= 2:
		current_bet = 0
		for t_name in seat_order:
			var st: Dictionary = team_states[t_name]
			st["street_bet"] = 0
			st["has_acted"] = false
			if _is_team_active_in_hand(st):
				st["last_action"] = "ALL-IN" if st["all_in"] else "Wartet..."

	# Startspieler im Uhrzeigersinn bestimmen
	var first_seat: int = -1
	var eligible_in_hand: int = _count_non_folded()
	if street_num == 1:
		if eligible_in_hand <= 2:
			# Heads-Up: Small Blind beginnt vor dem ersten Hinweis
			if not team_states[seat_order[small_blind_seat]]["all_in"]:
				first_seat = small_blind_seat
			else:
				first_seat = _next_betting_seat_after(small_blind_seat, true)
		else:
			first_seat = _next_betting_seat_after(big_blind_seat, true)
	else:
		# Ab Hinweis 1: Small Blind (bzw. nächstes aktives Team ab Small Blind) beginnt
		var start_ref: int = (small_blind_seat - 1 + seat_order.size()) % seat_order.size()
		first_seat = _next_betting_seat_after(start_ref, true)

	# Falls niemand mehr setzen kann (oder nur 1 Team nicht All-In und schon ausgeglichen), Setzrunde überspringen
	var actionable: Array[String] = _get_actionable_team_names()
	if eligible_in_hand <= 1:
		_resolve_fold_win()
		return
	if actionable.is_empty():
		_finish_current_street()
		return
	if actionable.size() == 1 and int(team_states[actionable[0]]["street_bet"]) >= current_bet:
		_finish_current_street()
		return

	active_turn_seat = first_seat
	if active_turn_seat == -1:
		_finish_current_street()
		return

	_update_all_ui()
	_sync_all_phones()

func _advance_turn_or_street():
	if _count_non_folded() <= 1:
		_resolve_fold_win()
		return

	var actionable: Array[String] = _get_actionable_team_names()
	if actionable.is_empty():
		_finish_current_street()
		return
	if actionable.size() == 1 and int(team_states[actionable[0]]["street_bet"]) >= current_bet:
		_finish_current_street()
		return

	var next_seat: int = _next_betting_seat_after(active_turn_seat, true)
	if next_seat == -1:
		_finish_current_street()
		return

	active_turn_seat = next_seat
	_update_all_ui()
	_sync_all_phones()

func _finish_current_street():
	active_turn_seat = -1
	if _count_non_folded() <= 1:
		_resolve_fold_win()
		return

	if betting_street >= 4:
		_resolve_showdown()
		return

	current_phase = GamePhase.STREET_END
	AudioManager.play_sfx("settings_open")
	_update_all_ui()
	_sync_all_phones()

func _resolve_fold_win():
	hand_ended_by_fold = true
	active_turn_seat = -1
	current_phase = GamePhase.SHOWDOWN
	_settle_pots_with_winner_logic(true)
	AudioManager.play_sfx("confetti_pop")
	_update_all_ui()
	_sync_all_phones()

func _resolve_showdown():
	hand_ended_by_fold = false
	active_turn_seat = -1
	current_phase = GamePhase.SHOWDOWN
	_settle_pots_with_winner_logic(false)
	AudioManager.play_sfx("confetti_pop")
	_update_all_ui()
	_sync_all_phones()

func _settle_pots_with_winner_logic(by_fold: bool):
	last_winner_names.clear()
	discarded_split_chips = 0

	var ans: float = float(current_question.get("answer", 0.0))

	# Alle eindeutigen positiven total_bet Levels sammeln für saubere Side Pots
	var levels_dict: Dictionary = {}
	for t_name in seat_order:
		var tb: int = int(team_states[t_name]["total_bet"])
		if tb > 0:
			levels_dict[tb] = true
	var levels: Array = levels_dict.keys()
	levels.sort()

	var total_distributed: int = 0
	var prev_lvl: int = 0
	var refund_notes: Array[String] = []

	for lvl in levels:
		var slice_pot: int = 0
		var contributors_count: int = 0
		var eligible: Array[String] = []
		for t_name in seat_order:
			var st: Dictionary = team_states[t_name]
			var tb: int = int(st["total_bet"])
			if tb > prev_lvl:
				slice_pot += mini(tb - prev_lvl, lvl - prev_lvl)
				contributors_count += 1
			if _is_team_active_in_hand(st) and tb >= lvl:
				eligible.append(t_name)

		prev_lvl = lvl
		if slice_pot <= 0 or eligible.is_empty():
			continue

		if eligible.size() == 1:
			var sole: String = eligible[0]
			team_states[sole]["chips"] += slice_pot
			if by_fold or contributors_count > 1:
				team_states[sole]["won_amount"] += slice_pot
				total_distributed += slice_pot
				if not (sole in last_winner_names):
					last_winner_names.append(sole)
			else:
				refund_notes.append("%s erhält %d ungedeckte Chips zurück" % [sole, slice_pot])
			continue

		# Gewinner dieses Side Pots nach geringstem Abstand zum Ergebnis ermitteln
		var winners: Array[String] = []
		if by_fold:
			winners = eligible.duplicate()
		else:
			var best_diff: float = INF
			for e_name in eligible:
				var diff: float = abs(float(team_states[e_name]["estimate_value"]) - ans)
				if diff < best_diff - 0.0001:
					best_diff = diff
					winners = [e_name]
				elif abs(diff - best_diff) <= 0.0001:
					winners.append(e_name)

		var share: int = int(slice_pot / winners.size())
		var rem: int = slice_pot % winners.size()
		discarded_split_chips += rem
		for w_name in winners:
			team_states[w_name]["chips"] += share
			team_states[w_name]["won_amount"] += share
			total_distributed += share
			if not (w_name in last_winner_names):
				last_winner_names.append(w_name)

	# Teams mit 0 Chips für dieses Minispiel eliminieren
	var eliminated_now: Array[String] = []
	for t_name in seat_order:
		var st: Dictionary = team_states[t_name]
		if not st["eliminated"] and int(st["chips"]) <= 0:
			st["eliminated"] = true
			eliminated_now.append(t_name)

	var parts: Array[String] = []
	if by_fold and not last_winner_names.is_empty():
		var w0: String = last_winner_names[0]
		parts.append("Alle anderen haben gepasst! %s gewinnt %d Chips." % [w0, int(team_states[w0]["won_amount"])])
	elif not last_winner_names.is_empty():
		var win_texts: Array[String] = []
		for w_name in last_winner_names:
			win_texts.append("%s (+%d Chips)" % [w_name, int(team_states[w_name]["won_amount"])])
		parts.append("Pot geht an: %s." % ", ".join(win_texts))
	if discarded_split_chips > 0:
		parts.append("Ungerader Split: %d Restchip verfällt." % discarded_split_chips)
	if not refund_notes.is_empty():
		parts.append(", ".join(refund_notes) + ".")
	if not eliminated_now.is_empty():
		parts.append("Ausgeschieden: %s!" % ", ".join(eliminated_now))

	last_showdown_summary = " ".join(parts)

func _on_continue_pressed():
	if current_phase == GamePhase.ESTIMATE:
		for idx in _get_eligible_seats_for_hand():
			var st: Dictionary = team_states[seat_order[idx]]
			if not st["has_estimate"]:
				st["has_estimate"] = true
				st["estimate_value"] = 0.0
				st["estimate_display"] = _format_number(0.0, current_question.get("unit", ""))
				st["estimate_by"] = "Standard"
		_begin_betting_street(1)
	elif current_phase == GamePhase.READY_FOR_BET:
		_begin_betting_street(1)
	elif current_phase == GamePhase.STREET_END:
		if betting_street < 4:
			_begin_betting_street(betting_street + 1)
		else:
			_resolve_showdown()
	elif current_phase == GamePhase.SHOWDOWN:
		var alive: Array[String] = _get_alive_team_names()
		if alive.size() <= 1:
			_finish_minigame()
		elif is_deathmatch or current_round >= MAX_ROUNDS:
			var leaders: Array[String] = _get_leading_team_names()
			if leaders.size() > 1:
				_start_deathmatch(leaders)
			else:
				_finish_minigame()
		else:
			_start_next_hand()

func _on_force_fold_pressed():
	if current_phase != GamePhase.BETTING or active_turn_seat == -1:
		return
	var t_name: String = seat_order[active_turn_seat]
	var to_call: int = maxi(0, current_bet - int(team_states[t_name].get("street_bet", 0)))
	if to_call == 0:
		_apply_betting_action(t_name, "check_call", 0)
	else:
		_apply_betting_action(t_name, "fold", 0)

func _start_deathmatch(leaders: Array[String]):
	is_deathmatch = true
	deathmatch_teams = leaders.duplicate()
	for t_name in seat_order:
		team_states[t_name]["in_deathmatch"] = (t_name in leaders)
	AudioManager.play_sfx("warning")
	_start_next_hand()

func _get_alive_team_names() -> Array[String]:
	var res: Array[String] = []
	for t_name in seat_order:
		if not team_states[t_name]["eliminated"]:
			res.append(t_name)
	return res

func _get_leading_team_names() -> Array[String]:
	var max_chips: int = -1
	for t_name in seat_order:
		var c: int = int(team_states[t_name]["chips"])
		if c > max_chips:
			max_chips = c
	var res: Array[String] = []
	for t_name in seat_order:
		if int(team_states[t_name]["chips"]) == max_chips:
			res.append(t_name)
	return res

func _finish_minigame():
	current_phase = GamePhase.VICTORY
	var leaders: Array[String] = _get_leading_team_names()
	var win_name: String = leaders[0] if not leaders.is_empty() else seat_order[0]
	var win_state: Dictionary = team_states[win_name]
	var win_team: Dictionary = win_state["team"]

	var points: int = 2
	if NetworkManager.current_minigame_index != -1:
		if NetworkManager.current_selecting_team_color == win_team.get("color"):
			points = 3

		NetworkManager.minigame_winners[NetworkManager.current_minigame_index] = {
			"color": win_team.get("color"),
			"points": points,
			"selecting_color": NetworkManager.current_selecting_team_color
		}

		for p in win_team.get("players", []):
			var pid: int = _get_player_id(p)
			if pid != -1 and NetworkManager.player_sessions.has(pid):
				NetworkManager.player_sessions[pid]["score"] += points

	if winner_overlay:
		var sub: String = "%s gewinnt mit %d Chips! (+%d Punkte für das Spielbrett)" % [win_name, int(win_state["chips"]), points]
		winner_overlay.setup_winner(win_team, points, sub)

# ==============================================================================
# NETZWERK & HANDY EINGABEN
# ==============================================================================

func _on_network_message(player_id: int, data: Dictionary):
	var msg_type: String = data.get("type", "")
	if msg_type == "sbbb_estimate":
		if current_phase != GamePhase.ESTIMATE:
			return
		var t_name: String = _get_team_name_for_player(player_id)
		if t_name == "" or not team_states.has(t_name):
			return
		var st: Dictionary = team_states[t_name]
		if st["eliminated"] or (is_deathmatch and not st["in_deathmatch"]):
			return
		if st["has_estimate"]:
			return # Erste Eingabe im Team zählt sofort

		var raw_str: String = str(data.get("value", "")).strip_edges()
		var parsed = _parse_estimate_string(raw_str)
		if not parsed["ok"]:
			return

		var p_name: String = "Spieler"
		if NetworkManager.player_sessions.has(player_id):
			p_name = NetworkManager.player_sessions[player_id].get("name", "Spieler")

		st["has_estimate"] = true
		st["estimate_value"] = parsed["value"]
		st["estimate_display"] = _format_number(parsed["value"], current_question.get("unit", ""))
		st["estimate_by"] = p_name
		st["last_action"] = "Geschätzt (%s)" % p_name
		AudioManager.play_sfx("button_press")

		_update_all_ui()
		_sync_team_phones(t_name)
		_check_all_estimates_submitted()

	elif msg_type == "sbbb_action":
		if current_phase != GamePhase.BETTING or active_turn_seat == -1:
			return
		var active_team_name: String = seat_order[active_turn_seat]
		var sender_team: String = _get_team_name_for_player(player_id)
		if sender_team != active_team_name:
			return
		var action: String = str(data.get("action", ""))
		var raise_add: int = int(data.get("raise_add", 1))
		_apply_betting_action(active_team_name, action, raise_add)

func _apply_betting_action(team_name: String, action: String, raise_add: int):
	var st: Dictionary = team_states[team_name]
	if st["has_acted"] and int(st["street_bet"]) >= current_bet:
		return

	var to_call: int = maxi(0, current_bet - int(st["street_bet"]))
	var chips_avail: int = int(st["chips"])

	if action == "fold":
		st["folded"] = true
		st["has_acted"] = true
		st["last_action"] = "Gepasst"
		AudioManager.play_sfx("missed_punch")
		_advance_turn_or_street()
	elif action == "check_call":
		var pay: int = _deduct_chips(team_name, to_call)
		st["has_acted"] = true
		if st["all_in"]:
			st["last_action"] = "ALL-IN! (%d)" % int(st["street_bet"])
			AudioManager.play_sfx("dmg_buff")
		elif pay == 0:
			st["last_action"] = "Geschoben"
			AudioManager.play_sfx("button_press")
		else:
			st["last_action"] = "Mitgegangen (%d)" % int(st["street_bet"])
			AudioManager.play_sfx("button_press")
		_advance_turn_or_street()
	elif action == "raise":
		if chips_avail <= to_call:
			# Reicht nicht zum Erhöhen: als Call/All-In werten
			_apply_betting_action(team_name, "check_call", 0)
			return
		var max_add: int = chips_avail - to_call
		var clamped_add: int = clampi(raise_add, 1, max_add)
		var total_pay: int = to_call + clamped_add
		_deduct_chips(team_name, total_pay)
		current_bet = int(st["street_bet"])
		st["has_acted"] = true
		# Alle anderen aktiven Teams müssen auf die Erhöhung erneut reagieren
		for other_name in seat_order:
			if other_name != team_name:
				var o_st: Dictionary = team_states[other_name]
				if _is_team_active_in_hand(o_st) and not o_st["all_in"]:
					o_st["has_acted"] = false
		if st["all_in"]:
			st["last_action"] = "ALL-IN! (%d)" % int(st["street_bet"])
			AudioManager.play_sfx("transformation")
		else:
			st["last_action"] = "Erhöht auf %d" % int(st["street_bet"])
			AudioManager.play_sfx("dmg_buff")
		_advance_turn_or_street()

func _on_client_connected(player_id: int, _player_name: String = ""):
	if current_phase == GamePhase.INTRO:
		NetworkManager.send_to_player(player_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "Setzen und Schätzen",
			"message": "Erkläre die Regeln... Warten auf Start."
		})
	elif current_phase == GamePhase.VICTORY:
		NetworkManager.send_to_player(player_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "SPIEL BEENDET",
			"message": "Schau auf den Hauptbildschirm!"
		})
	else:
		_sync_player_phone(player_id)

func _sync_all_phones():
	for pid in NetworkManager.player_sessions.keys():
		_sync_player_phone(pid)

func _sync_team_phones(team_name: String):
	for pid in NetworkManager.player_sessions.keys():
		if _get_team_name_for_player(pid) == team_name:
			_sync_player_phone(pid)

func _sync_player_phone(player_id: int):
	var t_name: String = _get_team_name_for_player(player_id)
	if t_name == "" or not team_states.has(t_name):
		NetworkManager.send_to_player(player_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "Setzen und Schätzen",
			"message": "Bitte schau auf den Hauptbildschirm."
		})
		return

	var st: Dictionary = team_states[t_name]
	var round_txt: String = "DEATHMATCH (Runde %d)" % deathmatch_round if is_deathmatch else ("Frage %d / %d" % [current_round, MAX_ROUNDS])
	var hints_list: Array = []
	if betting_street >= 2 or current_phase == GamePhase.SHOWDOWN:
		hints_list.append("Hinweis 1: " + str(current_question.get("hint1", "")))
	if betting_street >= 3 or current_phase == GamePhase.SHOWDOWN:
		hints_list.append("Hinweis 2: " + str(current_question.get("hint2", "")))
	if betting_street >= 4 or current_phase == GamePhase.SHOWDOWN:
		hints_list.append("Ergebnis: " + _format_number(float(current_question.get("answer", 0.0)), current_question.get("unit", "")))

	var payload: Dictionary = {
		"type": "state_change",
		"state": "small_blind",
		"round": current_round,
		"round_label": round_txt,
		"team_name": t_name,
		"chips": int(st["chips"]),
		"pot": pot,
		"current_bet": current_bet,
		"street_bet": int(st["street_bet"]),
		"question": str(current_question.get("question", "")),
		"unit": str(current_question.get("unit", "")),
		"has_estimate": bool(st["has_estimate"]),
		"my_estimate": str(st["estimate_display"]),
		"estimate_by": str(st["estimate_by"]),
		"hints": hints_list,
		"phase": "waiting",
		"status_title": "Warten",
		"status_message": "Bitte schau auf den Hauptbildschirm."
	}

	if st["eliminated"]:
		payload["phase"] = "eliminated"
		payload["status_title"] = "Ausgeschieden"
		payload["status_message"] = "Eure Chips sind aufgebraucht. Schaut den anderen Teams zu!"
	elif is_deathmatch and not st["in_deathmatch"]:
		payload["phase"] = "inactive"
		payload["status_title"] = "DEATHMATCH"
		payload["status_message"] = "Deathmatch! Nur die führenden Teams spielen um den Sieg."
	elif current_phase == GamePhase.ESTIMATE:
		if st["has_estimate"]:
			payload["phase"] = "waiting"
			payload["status_title"] = "Schätzung gespeichert!"
			payload["status_message"] = "Warte auf die anderen Teams..."
		else:
			payload["phase"] = "estimate"
	elif current_phase == GamePhase.READY_FOR_BET:
		payload["phase"] = "waiting"
		payload["status_title"] = "Alle Schätzungen da!"
		payload["status_message"] = "Setzrunde 1 startet gleich auf dem Hauptbildschirm."
	elif current_phase == GamePhase.BETTING:
		if st["folded"]:
			payload["phase"] = "waiting"
			payload["status_title"] = "Gepasst"
			payload["status_message"] = "Ihr habt in dieser Frage gepasst."
		elif st["all_in"]:
			payload["phase"] = "waiting"
			payload["status_title"] = "ALL-IN!"
			payload["status_message"] = "Alle eure Chips sind im Pot. Viel Glück beim Showdown!"
		elif active_turn_seat != -1 and seat_order[active_turn_seat] == t_name:
			var to_call: int = maxi(0, current_bet - int(st["street_bet"]))
			var chips_avail: int = int(st["chips"])
			var other_act: int = 0
			for o_name in _get_actionable_team_names():
				if o_name != t_name:
					other_act += 1
			var max_raise_add: int = maxi(0, chips_avail - to_call) if other_act > 0 else 0
			payload["phase"] = "bet"
			payload["to_call"] = to_call
			payload["call_cost"] = mini(to_call, chips_avail)
			payload["can_raise"] = (max_raise_add >= 1)
			payload["max_raise_add"] = max_raise_add
		else:
			var turn_team: String = seat_order[active_turn_seat] if active_turn_seat != -1 else "Team"
			payload["phase"] = "waiting"
			payload["status_title"] = "%s ist am Zug" % turn_team
			payload["status_message"] = "Aktueller Einsatz: %d Chips (Pot: %d)" % [current_bet, pot]
	elif current_phase == GamePhase.STREET_END:
		payload["phase"] = "waiting"
		payload["status_title"] = "Setzrunde abgeschlossen"
		payload["status_message"] = "Der nächste Hinweis wird auf dem Hauptbildschirm aufgedeckt."
	elif current_phase == GamePhase.SHOWDOWN:
		payload["phase"] = "waiting"
		if t_name in last_winner_names:
			payload["status_title"] = "Runde gewonnen!"
			payload["status_message"] = "+%d Chips gewonnen! Gesamt: %d Chips" % [int(st["won_amount"]), int(st["chips"])]
		else:
			payload["status_title"] = "Showdown abgeschlossen"
			payload["status_message"] = "Dein Kontostand: %d Chips" % int(st["chips"])

	NetworkManager.send_to_player(player_id, payload)

# ==============================================================================
# UI AKTUALISIERUNG & TISCH-DARSTELLUNG
# ==============================================================================

const SEAT_CARD_SIZE: Vector2 = Vector2(256.0, 136.0)
const SEAT_ACTION_WIDTH: float = 230.0
const SEAT_ACTION_HEIGHT: float = 42.0

func _build_seat_cards():
	for child in seats_layer.get_children():
		child.queue_free()
	seat_nodes.clear()

	for i in range(seat_order.size()):
		var t_name: String = seat_order[i]
		var st: Dictionary = team_states[t_name]
		var t_dict: Dictionary = st["team"]
		var t_col: Color = t_dict.get("color", Color.WHITE)

		var card: PanelContainer = PanelContainer.new()
		card.custom_minimum_size = SEAT_CARD_SIZE
		card.size = SEAT_CARD_SIZE
		card.clip_contents = true
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color(0.07, 0.09, 0.13, 0.94)
		style.border_color = t_col
		style.set_border_width_all(3)
		style.set_corner_radius_all(10)
		style.content_margin_left = 10.0
		style.content_margin_right = 10.0
		style.content_margin_top = 7.0
		style.content_margin_bottom = 7.0
		style.anti_aliasing = false
		card.add_theme_stylebox_override("panel", style)

		var vbox: VBoxContainer = VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 3)
		vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE

		# Zeile 1: Sitznummer + Teamname
		var top_row: HBoxContainer = HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 6)
		top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var seat_lbl: Label = Label.new()
		seat_lbl.text = "#%d" % (i + 1)
		seat_lbl.add_theme_font_size_override("font_size", 15)
		seat_lbl.add_theme_color_override("font_color", Color(0.75, 0.82, 0.95, 0.9))
		top_row.add_child(seat_lbl)

		var name_lbl: Label = Label.new()
		name_lbl.text = t_name
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.add_theme_font_size_override("font_size", 18)
		name_lbl.add_theme_color_override("font_color", t_col)
		name_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05, 0.96))
		name_lbl.add_theme_constant_override("outline_size", 5)
		name_lbl.clip_text = true
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		top_row.add_child(name_lbl)

		vbox.add_child(top_row)

		# Zeile 2: Charaktere + Chips + Einsatz
		var mid_row: HBoxContainer = HBoxContainer.new()
		mid_row.add_theme_constant_override("separation", 8)
		mid_row.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var players_arr: Array = t_dict.get("players", [])
		var icon_px: float = 36.0 if players_arr.size() <= 3 else 26.0
		var chars_row: HBoxContainer = HBoxContainer.new()
		chars_row.add_theme_constant_override("separation", 4)
		chars_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for p in players_arr:
			var char_name: String = p.get("character", "Cedric")
			var tex = NetworkManager.character_textures.get(char_name)
			if tex == null:
				tex = NetworkManager.character_textures.get("Cedi")
			if tex != null:
				var icon: TextureRect = TextureRect.new()
				icon.custom_minimum_size = Vector2(icon_px, icon_px)
				icon.texture = tex
				icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
				chars_row.add_child(icon)
		mid_row.add_child(chars_row)

		var info_col: VBoxContainer = VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_col.add_theme_constant_override("separation", 2)
		info_col.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var chips_lbl: Label = Label.new()
		chips_lbl.text = "10 Chips"
		chips_lbl.clip_text = true
		chips_lbl.add_theme_font_size_override("font_size", 17)
		chips_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.3))
		info_col.add_child(chips_lbl)

		var bet_lbl: Label = Label.new()
		bet_lbl.text = "Einsatz: 0"
		bet_lbl.clip_text = true
		bet_lbl.add_theme_font_size_override("font_size", 14)
		bet_lbl.add_theme_color_override("font_color", Color(0.72, 0.9, 1.0))
		info_col.add_child(bet_lbl)

		mid_row.add_child(info_col)
		vbox.add_child(mid_row)

		# Zeile 3: Aktion / Status / Showdown-Schätzung (feste Höhe, immer sichtbar gegen Springen)
		var action_lbl: Label = Label.new()
		action_lbl.text = ""
		action_lbl.visible = true
		action_lbl.custom_minimum_size = Vector2(SEAT_ACTION_WIDTH, SEAT_ACTION_HEIGHT)
		action_lbl.size = Vector2(SEAT_ACTION_WIDTH, SEAT_ACTION_HEIGHT)
		action_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		action_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		action_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		action_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		action_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		action_lbl.clip_text = false
		action_lbl.max_lines_visible = 2
		action_lbl.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		action_lbl.add_theme_constant_override("line_spacing", 1)
		action_lbl.add_theme_font_size_override("font_size", 14)
		action_lbl.add_theme_color_override("font_color", Color.WHITE)
		vbox.add_child(action_lbl)

		card.add_child(vbox)
		seats_layer.add_child(card)

		seat_nodes[t_name] = {
			"card": card,
			"style": style,
			"team_color": t_col,
			"chips_lbl": chips_lbl,
			"bet_lbl": bet_lbl,
			"action_lbl": action_lbl
		}

func _layout_seats_and_redraw():
	if not table_stage or seat_order.is_empty():
		return
	var stage_size: Vector2 = table_stage.size
	if stage_size.x < 100.0 or stage_size.y < 100.0:
		return

	table_ellipse_center = stage_size * 0.5
	table_ellipse_rx = clampf(stage_size.x * 0.30, 260.0, 520.0)
	table_ellipse_ry = clampf(stage_size.y * 0.25, 110.0, 175.0)

	var n: int = seat_order.size()
	var seat_rx: float = table_ellipse_rx + 150.0
	var seat_ry: float = table_ellipse_ry + 92.0
	var start_angle: float = PI if n == 2 else (-PI * 0.72)

	for i in range(n):
		var t_name: String = seat_order[i]
		if not seat_nodes.has(t_name):
			continue
		var angle: float = start_angle + (TAU * float(i) / float(n))
		seat_angles[t_name] = angle
		var pos_center: Vector2 = table_ellipse_center + Vector2(cos(angle) * seat_rx, sin(angle) * seat_ry)

		var card: PanelContainer = seat_nodes[t_name]["card"]
		var act_lbl: Label = seat_nodes[t_name]["action_lbl"]
		if act_lbl != null:
			act_lbl.custom_minimum_size = Vector2(SEAT_ACTION_WIDTH, SEAT_ACTION_HEIGHT)
		var c_size: Vector2 = SEAT_CARD_SIZE

		var top_left: Vector2 = pos_center - c_size * 0.5
		top_left.x = clampf(top_left.x, 20.0, stage_size.x - c_size.x - 20.0)
		top_left.y = clampf(top_left.y, 14.0, stage_size.y - c_size.y - 14.0)
		card.custom_minimum_size = c_size
		card.position = top_left
		card.size = c_size
		card.pivot_offset = c_size * 0.5
		card.scale = Vector2.ONE
		card.z_index = 1
		seat_positions[t_name] = top_left + c_size * 0.5

	if table_canvas:
		table_canvas.queue_redraw()

func _update_all_ui():
	_update_scoreboard_ui()
	_update_question_panel_ui()
	_update_pot_ui()
	_update_seat_cards_ui()
	_update_bottom_bar_ui()
	_layout_seats_and_redraw()
	call_deferred("_layout_seats_and_redraw")

func _update_scoreboard_ui():
	for child in score_container.get_children():
		child.queue_free()

	for i in range(seat_order.size()):
		var t_name: String = seat_order[i]
		var st: Dictionary = team_states[t_name]
		var col: Color = st["team"].get("color", Color.WHITE)

		var badge = PanelContainer.new()
		badge.custom_minimum_size = Vector2(0, 46)
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.08, 0.09, 0.14, 0.92)
		style.border_color = col
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		style.content_margin_left = 14.0
		style.content_margin_right = 14.0
		style.content_margin_top = 6.0
		style.content_margin_bottom = 6.0
		badge.add_theme_stylebox_override("panel", style)

		var hbox = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)

		var dot = ColorRect.new()
		dot.custom_minimum_size = Vector2(12, 12)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = col
		hbox.add_child(dot)

		var lbl_name = Label.new()
		lbl_name.text = "%s:" % t_name
		lbl_name.add_theme_color_override("font_color", col)
		lbl_name.add_theme_font_size_override("font_size", 19)
		lbl_name.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05, 0.96))
		lbl_name.add_theme_constant_override("outline_size", 4)
		hbox.add_child(lbl_name)

		var lbl_chips = Label.new()
		if st["eliminated"]:
			lbl_chips.text = "RAUS"
			lbl_chips.add_theme_color_override("font_color", Color(0.95, 0.35, 0.35))
		else:
			lbl_chips.text = "%d Chips" % int(st["chips"])
			lbl_chips.add_theme_color_override("font_color", Color(1.0, 0.88, 0.3))
		lbl_chips.add_theme_font_size_override("font_size", 19)
		lbl_chips.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05, 0.96))
		lbl_chips.add_theme_constant_override("outline_size", 4)
		hbox.add_child(lbl_chips)

		badge.add_child(hbox)
		if st["eliminated"] or (is_deathmatch and not st["in_deathmatch"]):
			badge.modulate = Color(0.42, 0.42, 0.42, 0.48)
		score_container.add_child(badge)

func _update_question_panel_ui():
	if is_deathmatch:
		round_label.text = "DEATHMATCH (RUNDE %d)" % deathmatch_round
		round_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))
	else:
		round_label.text = "FRAGE %d / %d" % [current_round, MAX_ROUNDS]
		round_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))

	match current_phase:
		GamePhase.ESTIMATE:
			phase_badge_label.text = "SCHÄTZPHASE (GEHEIM)"
		GamePhase.READY_FOR_BET:
			phase_badge_label.text = "SCHÄTZUNGEN KOMPLETT"
		GamePhase.BETTING:
			phase_badge_label.text = "SETZRUNDE %d / 4" % betting_street
		GamePhase.STREET_END:
			phase_badge_label.text = "SETZRUNDE %d BEENDET" % betting_street
		GamePhase.SHOWDOWN:
			phase_badge_label.text = "SHOWDOWN"
		_:
			phase_badge_label.text = ""

	question_label.text = str(current_question.get("question", ""))

	var show_h1: bool = (betting_street >= 2 and current_phase != GamePhase.ESTIMATE) or current_phase == GamePhase.SHOWDOWN
	var show_h2: bool = (betting_street >= 3 and current_phase != GamePhase.ESTIMATE) or current_phase == GamePhase.SHOWDOWN
	var show_res: bool = (betting_street >= 4 and current_phase != GamePhase.ESTIMATE) or current_phase == GamePhase.SHOWDOWN

	if show_h1:
		hint1_label.text = "Hinweis 1: " + str(current_question.get("hint1", ""))
		hint1_label.add_theme_color_override("font_color", Color(0.9, 0.96, 1.0))
	else:
		hint1_label.text = "Hinweis 1: Verdeckt"
		hint1_label.add_theme_color_override("font_color", Color(0.55, 0.62, 0.74, 0.7))

	if show_h2:
		hint2_label.text = "Hinweis 2: " + str(current_question.get("hint2", ""))
		hint2_label.add_theme_color_override("font_color", Color(0.95, 0.9, 0.65))
	else:
		hint2_label.text = "Hinweis 2: Verdeckt"
		hint2_label.add_theme_color_override("font_color", Color(0.55, 0.62, 0.74, 0.7))

	if show_res:
		var ans_str: String = _format_number(float(current_question.get("answer", 0.0)), current_question.get("unit", ""))
		result_label.text = "Ergebnis: %s" % ans_str
		result_label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55))
	else:
		result_label.text = "Ergebnis: Verdeckt"
		result_label.add_theme_color_override("font_color", Color(0.55, 0.62, 0.74, 0.7))

func _update_pot_ui():
	pot_value_label.text = "%d CHIPS" % pot
	current_bet_label.text = "Aktueller Einsatz: %d Chips" % current_bet

	var all_in_count: int = 0
	for t_name in seat_order:
		var st: Dictionary = team_states[t_name]
		if _is_team_active_in_hand(st) and st["all_in"]:
			all_in_count += 1
	if all_in_count > 0:
		side_pot_info_label.text = "All In aktiv: Side Pots werden beim Showdown automatisch berechnet"
		side_pot_info_label.visible = true
	else:
		side_pot_info_label.visible = false

func _update_seat_cards_ui():
	for i in range(seat_order.size()):
		var t_name: String = seat_order[i]
		if not seat_nodes.has(t_name):
			continue
		var st: Dictionary = team_states[t_name]
		var ui: Dictionary = seat_nodes[t_name]
		var card: PanelContainer = ui["card"]
		var style: StyleBoxFlat = ui["style"]
		var t_col: Color = ui["team_color"]

		var is_turn: bool = (current_phase == GamePhase.BETTING and i == active_turn_seat)
		var is_winner: bool = (current_phase == GamePhase.SHOWDOWN and (t_name in last_winner_names))

		ui["chips_lbl"].text = "%d Chips" % int(st["chips"])
		ui["bet_lbl"].text = "Einsatz: %d" % int(st["street_bet"])

		var act_lbl: Label = ui["action_lbl"]
		if st["eliminated"]:
			act_lbl.text = "Ausgeschieden"
			act_lbl.add_theme_color_override("font_color", Color(0.85, 0.4, 0.4))
		elif is_deathmatch and not st["in_deathmatch"]:
			act_lbl.text = "Nicht im Deathmatch"
			act_lbl.add_theme_color_override("font_color", Color(0.65, 0.65, 0.7))
		elif current_phase == GamePhase.ESTIMATE:
			if st["has_estimate"]:
				act_lbl.text = "Schätzung abgegeben!"
				act_lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55))
			else:
				act_lbl.text = "Schätzt gerade..."
				act_lbl.add_theme_color_override("font_color", Color(0.75, 0.82, 0.95))
		elif current_phase == GamePhase.SHOWDOWN:
			if st["folded"]:
				act_lbl.text = "Gepasst (verdeckt)"
				act_lbl.add_theme_color_override("font_color", Color(0.6, 0.6, 0.65))
			elif hand_ended_by_fold:
				act_lbl.text = "Gewinnt ohne Aufdecken (+%d)" % int(st["won_amount"])
				act_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.25))
			else:
				var diff: float = abs(float(st["estimate_value"]) - float(current_question.get("answer", 0.0)))
				var diff_str: String = _format_number(diff, "")
				if is_winner:
					act_lbl.text = "Schätzung: %s (Abst. %s) +%d!" % [st["estimate_display"], diff_str, int(st["won_amount"])]
					act_lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55))
				else:
					act_lbl.text = "Schätzung: %s (Abst. %s)" % [st["estimate_display"], diff_str]
					act_lbl.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
		else:
			if is_turn:
				act_lbl.text = "AM ZUG!"
				act_lbl.add_theme_color_override("font_color", t_col.lightened(0.35))
			elif st["folded"]:
				act_lbl.text = "Gepasst"
				act_lbl.add_theme_color_override("font_color", Color(0.62, 0.62, 0.66))
			elif st["all_in"]:
				act_lbl.text = "ALL-IN!"
				act_lbl.add_theme_color_override("font_color", Color(1.0, 0.55, 0.25))
			else:
				act_lbl.text = str(st["last_action"])
				act_lbl.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))

		act_lbl.visible = true

		# Rahmen & Transparenz hervorheben (konstante Rahmenbreite 3px, damit sich die Kartengröße nie ändert)
		style.set_border_width_all(3)
		style.shadow_size = 0
		if st["eliminated"] or (is_deathmatch and not st["in_deathmatch"]):
			card.modulate = Color(0.48, 0.48, 0.52, 0.55)
			style.border_color = t_col
			style.bg_color = Color(0.06, 0.07, 0.1, 0.85)
		elif st["folded"]:
			card.modulate = Color(0.65, 0.65, 0.7, 0.72)
			style.border_color = Color(0.35, 0.38, 0.45)
			style.bg_color = Color(0.06, 0.07, 0.1, 0.88)
		elif is_turn:
			card.modulate = Color(1, 1, 1, 1)
			style.border_color = t_col.lightened(0.28)
			style.bg_color = Color(t_col.r * 0.24, t_col.g * 0.24, t_col.b * 0.24, 0.96)
			style.shadow_color = Color(t_col.r, t_col.g, t_col.b, 0.45)
			style.shadow_size = 8
		elif is_winner:
			card.modulate = Color(1, 1, 1, 1)
			style.border_color = Color(0.35, 1.0, 0.5)
			style.bg_color = Color(0.07, 0.16, 0.1, 0.96)
		else:
			card.modulate = Color(1, 1, 1, 1)
			style.border_color = t_col
			style.bg_color = Color(0.07, 0.09, 0.13, 0.94)

func _update_bottom_bar_ui():
	btn_force_fold.visible = false
	btn_continue.visible = false

	match current_phase:
		GamePhase.ESTIMATE:
			status_label.text = "Jedes Team gibt auf dem Smartphone eine Schätzung ab (ohne Eingabe gilt 0)."
			btn_continue.text = "WEITER"
			btn_continue.visible = true
		GamePhase.READY_FOR_BET:
			status_label.text = "Alle Schätzungen sind eingeloggt! Startet jetzt Setzrunde 1."
			btn_continue.text = "SETZRUNDE 1"
			btn_continue.visible = true
		GamePhase.BETTING:
			var t_name: String = seat_order[active_turn_seat] if active_turn_seat != -1 else "Team"
			var st: Dictionary = team_states.get(t_name, {})
			var to_call: int = maxi(0, current_bet - int(st.get("street_bet", 0)))
			if to_call == 0:
				status_label.text = "%s ist im Uhrzeigersinn am Zug (Schieben oder Erhöhen)." % t_name
				btn_force_fold.text = "Zug schieben"
			else:
				status_label.text = "%s ist im Uhrzeigersinn am Zug (Mitgehen: %d Chips, Erhöhen oder Passen)." % [t_name, to_call]
				btn_force_fold.text = "Zug passen"
			btn_force_fold.visible = true
		GamePhase.STREET_END:
			if betting_street == 1:
				status_label.text = "Setzrunde 1 beendet! Deckt jetzt den ersten Hinweis auf."
				btn_continue.text = "HINWEIS 1"
			elif betting_street == 2:
				status_label.text = "Setzrunde 2 beendet! Deckt jetzt den zweiten Hinweis auf."
				btn_continue.text = "HINWEIS 2"
			elif betting_street == 3:
				status_label.text = "Setzrunde 3 beendet! Deckt jetzt das Ergebnis für die letzte Setzrunde auf."
				btn_continue.text = "ERGEBNIS"
			else:
				status_label.text = "Letzte Setzrunde beendet! Weiter zum Showdown."
				btn_continue.text = "SHOWDOWN"
			btn_continue.visible = true
		GamePhase.SHOWDOWN:
			status_label.text = last_showdown_summary
			var alive: Array[String] = _get_alive_team_names()
			if alive.size() <= 1:
				btn_continue.text = "SIEGEREHRUNG"
			elif is_deathmatch or current_round >= MAX_ROUNDS:
				var leaders: Array[String] = _get_leading_team_names()
				btn_continue.text = "DEATHMATCH" if leaders.size() > 1 else "SIEGEREHRUNG"
			else:
				btn_continue.text = "NÄCHSTE FRAGE"
			btn_continue.visible = true

func _on_poker_table_draw():
	if table_ellipse_rx <= 0.0:
		return

	var c: Vector2 = table_ellipse_center
	var rx: float = table_ellipse_rx
	var ry: float = table_ellipse_ry

	# 1. Dunkler Schatten unter dem Tisch
	_draw_filled_ellipse(table_canvas, c + Vector2(0, 12), rx + 30.0, ry + 26.0, Color(0.0, 0.0, 0.0, 0.55))
	# 2. Mahagoni-Holzrand
	_draw_filled_ellipse(table_canvas, c, rx + 26.0, ry + 22.0, Color(0.28, 0.14, 0.08, 1.0))
	# 3. Goldener Innenrahmen
	_draw_ellipse_outline(table_canvas, c, rx + 26.0, ry + 22.0, Color(0.88, 0.72, 0.28, 0.95), 4.0)
	_draw_ellipse_outline(table_canvas, c, rx + 6.0, ry + 5.0, Color(0.88, 0.72, 0.28, 0.95), 3.0)
	# 4. Grüner Casino-Filz
	_draw_filled_ellipse(table_canvas, c, rx, ry, Color(0.06, 0.28, 0.16, 1.0))
	_draw_filled_ellipse(table_canvas, c, rx * 0.86, ry * 0.84, Color(0.08, 0.34, 0.20, 1.0))
	_draw_ellipse_outline(table_canvas, c, rx * 0.74, ry * 0.72, Color(0.88, 0.75, 0.35, 0.25), 2.0)

	# 5. Uhrzeigersinn-Pfeile auf dem Filzrand
	for k in range(8):
		var a: float = (TAU * float(k) / 8.0) + 0.12
		var p: Vector2 = c + Vector2(cos(a) * rx * 0.91, sin(a) * ry * 0.90)
		var tang: Vector2 = Vector2(-sin(a) * rx, cos(a) * ry).normalized()
		var p_tip: Vector2 = p + tang * 10.0
		var perp: Vector2 = Vector2(-tang.y, tang.x)
		table_canvas.draw_colored_polygon(
			PackedVector2Array([p_tip, p - tang * 4.0 + perp * 5.0, p - tang * 4.0 - perp * 5.0]),
			Color(1.0, 0.88, 0.4, 0.35)
		)

	# 6. Gesetzte Pot-Münzen (näher zur Mitte) und Spieler-Chipstapel am Platz
	var font = table_canvas.get_theme_default_font()
	if not font:
		font = ThemeDB.fallback_font

	for i in range(seat_order.size()):
		var t_name: String = seat_order[i]
		if not seat_angles.has(t_name):
			continue
		var angle: float = float(seat_angles[t_name])
		var st: Dictionary = team_states[t_name]
		var t_col: Color = st["team"].get("color", Color.WHITE)

		if current_phase == GamePhase.BETTING and i == active_turn_seat and seat_positions.has(t_name):
			var s_pos: Vector2 = seat_positions[t_name]
			var dir: Vector2 = (s_pos - c).normalized()
			var p_start: Vector2 = c + dir * minf(rx * 0.42, 110.0)
			var p_end: Vector2 = s_pos - dir * 68.0
			table_canvas.draw_line(p_start, p_end, Color(t_col.r, t_col.g, t_col.b, 0.65), 6.0, true)

		# Gesetzte Münzen des Teams im aktuellen Pot (näher an der Tischmitte)
		var total_in_pot: int = int(st.get("total_bet", 0))
		if total_in_pot > 0:
			var bet_pos: Vector2 = c + Vector2(cos(angle) * (rx * 0.44), sin(angle) * (ry * 0.56))
			_draw_chip_token(table_canvas, bet_pos, 16.0, t_col, Color(0.08, 0.1, 0.15, 0.95), total_in_pot, font, 15)

		# Verbleibender Chipstapel direkt an der Spielerseite des Tischrands (neutrales Weiß statt Gelb)
		var stack_chips: int = int(st.get("chips", 0))
		if not st.get("eliminated", false) and stack_chips > 0:
			var stack_pos: Vector2 = c + Vector2(cos(angle) * (rx * 0.84), sin(angle) * (ry * 0.83))
			_draw_chip_token(table_canvas, stack_pos, 17.0, Color(0.95, 0.96, 0.99, 1.0), Color(0.16, 0.19, 0.24, 0.96), stack_chips, font, 15)

		# Small Blind & Big Blind Chip direkt auf dem Feld neben dem Spieler
		var is_eligible_blind: bool = not st.get("eliminated", false) and (not is_deathmatch or st.get("in_deathmatch", false))
		if is_eligible_blind and (i == small_blind_seat or i == big_blind_seat):
			var ds_da: float = Vector2(-sin(angle) * (rx * 0.84), cos(angle) * (ry * 0.83)).length()
			var blind_angle: float = angle + (44.0 / maxf(ds_da, 1.0))
			var blind_pos: Vector2 = c + Vector2(cos(blind_angle) * (rx * 0.84), sin(blind_angle) * (ry * 0.83))
			if i == small_blind_seat:
				_draw_blind_chip_token(table_canvas, blind_pos, 16.5, Color(0.38, 0.84, 1.0), Color(0.07, 0.20, 0.34, 0.98), "SB", font, 13)
			else:
				_draw_blind_chip_token(table_canvas, blind_pos, 16.5, Color(1.0, 0.52, 0.18), Color(0.34, 0.11, 0.05, 0.98), "BB", font, 13)

func _draw_chip_token(canvas: CanvasItem, pos: Vector2, radius: float, ring_col: Color, inner_col: Color, value_int: int, font: Font, font_size: int):
	canvas.draw_circle(pos, radius + 2.5, Color(0.04, 0.04, 0.06, 0.96))
	canvas.draw_circle(pos, radius, ring_col)
	canvas.draw_circle(pos, radius - 4.0, inner_col)

	var txt: String = str(value_int)
	var ascent: float = font.get_ascent(font_size)
	var baseline_y: float = pos.y + ascent * 0.25
	var box_w: float = radius * 2.4
	var text_pos: Vector2 = Vector2(pos.x - box_w * 0.5 + 1.0, baseline_y)
	canvas.draw_string_outline(font, text_pos, txt, HORIZONTAL_ALIGNMENT_CENTER, box_w, font_size, 4, Color(0.02, 0.02, 0.04, 0.98))
	canvas.draw_string(font, text_pos, txt, HORIZONTAL_ALIGNMENT_CENTER, box_w, font_size, Color.WHITE)

func _draw_blind_chip_token(canvas: CanvasItem, pos: Vector2, radius: float, ring_col: Color, inner_col: Color, label_txt: String, font: Font, font_size: int):
	canvas.draw_circle(pos, radius + 2.5, Color(0.04, 0.04, 0.06, 0.96))
	canvas.draw_circle(pos, radius, ring_col)
	for k in range(4):
		var notch_angle: float = float(k) * PI * 0.5
		var dir: Vector2 = Vector2(cos(notch_angle), sin(notch_angle))
		canvas.draw_line(pos + dir * (radius - 3.5), pos + dir * (radius - 0.5), Color(1.0, 1.0, 1.0, 0.9), 2.5)
	canvas.draw_circle(pos, radius - 3.5, inner_col)

	var ascent: float = font.get_ascent(font_size)
	var baseline_y: float = pos.y + ascent * 0.25
	var box_w: float = radius * 2.4
	var text_pos: Vector2 = Vector2(pos.x - box_w * 0.5 + 1.0, baseline_y)
	canvas.draw_string_outline(font, text_pos, label_txt, HORIZONTAL_ALIGNMENT_CENTER, box_w, font_size, 4, Color(0.02, 0.02, 0.04, 0.98))
	canvas.draw_string(font, text_pos, label_txt, HORIZONTAL_ALIGNMENT_CENTER, box_w, font_size, Color.WHITE)

func _draw_filled_ellipse(canvas: CanvasItem, center: Vector2, rx: float, ry: float, col: Color):
	var pts = PackedVector2Array()
	var steps: int = 56
	for k in range(steps):
		var a: float = TAU * float(k) / float(steps)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	canvas.draw_colored_polygon(pts, col)

func _draw_ellipse_outline(canvas: CanvasItem, center: Vector2, rx: float, ry: float, col: Color, width: float):
	var pts = PackedVector2Array()
	var steps: int = 56
	for k in range(steps + 1):
		var a: float = TAU * float(k) / float(steps)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	canvas.draw_polyline(pts, col, width, true)

# ==============================================================================
# HILFSFUNKTIONEN
# ==============================================================================

func _parse_estimate_string(raw: String) -> Dictionary:
	var s: String = raw.strip_edges().replace(" ", "")
	if s.is_empty():
		return {"ok": false, "value": 0.0}
	# Deutsche Tausenderpunkte entfernen, falls Komma als Dezimaltrenner vorliegt oder exakt 3er-Gruppen vorliegen
	if "," in s:
		s = s.replace(".", "").replace(",", ".")
	elif s.count(".") == 1:
		var parts = s.split(".")
		if parts.size() == 2 and parts[1].length() == 3 and parts[0].is_valid_int() and parts[1].is_valid_int():
			s = parts[0] + parts[1]
	elif s.count(".") > 1:
		s = s.replace(".", "")

	if not s.is_valid_float():
		return {"ok": false, "value": 0.0}
	return {"ok": true, "value": s.to_float()}

func _format_number(val: float, unit: String) -> String:
	var s: String = ""
	if is_equal_approx(val, round(val)):
		s = str(int(round(val)))
	else:
		s = ("%.2f" % val).rstrip("0").rstrip(".").replace(".", ",")
	if unit != "":
		return "%s %s" % [s, unit]
	return s

func _get_team_name_for_player(player_id: int) -> String:
	for t_name in seat_order:
		var t_dict: Dictionary = team_states[t_name]["team"]
		for p in t_dict.get("players", []):
			if _get_player_id(p) == player_id:
				return t_name
	return seat_order[0] if not seat_order.is_empty() else ""

func _get_player_id(player_dict: Dictionary) -> int:
	if player_dict.has("id"):
		return int(player_dict["id"])
	if player_dict.has("peer_id"):
		return int(player_dict["peer_id"])
	for pid in NetworkManager.player_sessions.keys():
		if NetworkManager.player_sessions[pid].get("name") == player_dict.get("name"):
			return int(pid)
	return -1
