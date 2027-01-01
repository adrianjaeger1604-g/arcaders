extends Control

const ICON_TEMP: Texture2D = preload("res://assets/minigames/terraforming_mars/icons/mars_temp.svg")
const ICON_OXYGEN: Texture2D = preload("res://assets/minigames/terraforming_mars/icons/mars_oxygen.svg")
const ICON_OCEAN: Texture2D = preload("res://assets/minigames/terraforming_mars/icons/mars_ocean.svg")
const ICON_CITY: Texture2D = preload("res://assets/minigames/terraforming_mars/icons/mars_city.svg")
const ICON_CREDITS: Texture2D = preload("res://assets/minigames/terraforming_mars/icons/mars_credits.svg")
const ICON_FOREST: Texture2D = preload("res://assets/minigames/terraforming_mars/icons/mars_forest.svg")
const ICON_TR: Texture2D = preload("res://assets/minigames/terraforming_mars/icons/mars_tr.svg")
const ICON_INCOME: Texture2D = preload("res://assets/minigames/terraforming_mars/icons/mars_income.svg")
const ICON_STAR: Texture2D = preload("res://assets/ui/icons/pixel/star.svg")

const HEX_RADIUS: int = 3 # 37 Hex-Felder
const START_MC: int = 6
const BASE_GEN_INCOME: int = 3
const HAND_SIZE: int = 4
const SAVE_BONUS_MC: int = 3
const REDRAW_BONUS_MC: int = 1
const OCEAN_ADJ_BONUS_MC: int = 2
const MILESTONE_POINTS: int = 3
const TEMP_STEP_DEG: int = 1
const TARGET_TEMP_C: int = 0
const TEAM_CARD_HEIGHT: float = 176.0

const SAVE_CARD: Dictionary = {
	"id": "save",
	"name": "Sparen (Hand behalten)",
	"cost": 0,
	"kind": "save",
	"tag": "AKTION",
	"needs_hex": false,
	"temp_delta": 0,
	"oxy_delta": 0,
	"ocean_delta": 0,
	"income_delta": 0,
	"vp_bonus": 0,
	"gen_vp": 0,
	"trigger": "",
	"endgame_bonus": "",
	"desc": "Erhalte 3 MC und behalte alle 4 Handkarten."
}

const REDRAW_CARD: Dictionary = {
	"id": "redraw",
	"name": "Neue Hand ziehen",
	"cost": 0,
	"kind": "redraw",
	"tag": "AKTION",
	"needs_hex": false,
	"temp_delta": 0,
	"oxy_delta": 0,
	"ocean_delta": 0,
	"income_delta": 0,
	"vp_bonus": 0,
	"gen_vp": 0,
	"trigger": "",
	"endgame_bonus": "",
	"desc": "Erhalte 1 MC und ziehe nächste Gen 4 neue Karten."
}

const PROJECT_DECK: Array[Dictionary] = [
	# 7 Langzeit-Engines (belohnen lange Partien und geschicktes Timing)
	{ "id": "eng_microbes", "name": "Mikroben-Labor", "cost": 9, "kind": "engine", "tag": "LANGZEIT", "needs_hex": false, "temp_delta": 0, "oxy_delta": 0, "ocean_delta": 0, "income_delta": 0, "vp_bonus": 0, "gen_vp": 1, "trigger": "", "endgame_bonus": "", "desc": "Bringt ab nächster Gen jede Runde 1 Punkt." },
	{ "id": "eng_birds", "name": "Mars-Vögel", "cost": 12, "kind": "engine", "tag": "LANGZEIT", "needs_hex": false, "temp_delta": 0, "oxy_delta": 0, "ocean_delta": 0, "income_delta": 1, "vp_bonus": 0, "gen_vp": 1, "trigger": "", "endgame_bonus": "", "desc": "Dauerhaft +1 Einkommen und ab nächster Gen 1 Punkt pro Runde." },
	{ "id": "eng_fish", "name": "Tiefsee-Fische", "cost": 11, "kind": "engine", "tag": "LANGZEIT", "needs_hex": false, "temp_delta": 0, "oxy_delta": 0, "ocean_delta": 0, "income_delta": 0, "vp_bonus": 1, "gen_vp": 1, "trigger": "", "endgame_bonus": "", "desc": "Sofort +1 Punkt sowie jede folgende Gen 1 weiterer Punkt." },
	{ "id": "eng_zoo", "name": "Mars-Zoo", "cost": 14, "kind": "engine", "tag": "LANGZEIT", "needs_hex": false, "temp_delta": 0, "oxy_delta": 0, "ocean_delta": 0, "income_delta": 0, "vp_bonus": 0, "gen_vp": 2, "trigger": "", "endgame_bonus": "", "desc": "Bringt ab nächster Gen jede Runde 2 Punkte." },
	{ "id": "eng_pets", "name": "Mars-Haustiere", "cost": 7, "kind": "engine", "tag": "LANGZEIT", "needs_hex": false, "temp_delta": 0, "oxy_delta": 0, "ocean_delta": 0, "income_delta": 0, "vp_bonus": 0, "gen_vp": 0, "trigger": "on_city_vp", "endgame_bonus": "", "desc": "Immer +1 Punkt, wenn irgendein Team eine Stadt baut." },
	{ "id": "eng_eco", "name": "Öko-Komplex", "cost": 7, "kind": "engine", "tag": "LANGZEIT", "needs_hex": false, "temp_delta": 0, "oxy_delta": 0, "ocean_delta": 0, "income_delta": 0, "vp_bonus": 0, "gen_vp": 0, "trigger": "on_forest_mc", "endgame_bonus": "", "desc": "Immer +2 MC, wenn irgendein Team einen Wald pflanzt." },
	{ "id": "eng_ocean_corp", "name": "Arktische Algen", "cost": 8, "kind": "engine", "tag": "LANGZEIT", "needs_hex": false, "temp_delta": 0, "oxy_delta": 0, "ocean_delta": 0, "income_delta": 0, "vp_bonus": 0, "gen_vp": 0, "trigger": "on_ocean_combo", "endgame_bonus": "", "desc": "Immer +2 MC und +1 Punkt bei jedem neuen Ozean." },

	# 5 Wirtschaft & Spezial-Bauwerke (bremsen Tempo, stärken Engine oder Position)
	{ "id": "eco_solar", "name": "Solarpark", "cost": 5, "kind": "event", "tag": "WIRTSCHAFT", "needs_hex": false, "temp_delta": 0, "oxy_delta": 0, "ocean_delta": 0, "income_delta": 2, "vp_bonus": 0, "gen_vp": 0, "trigger": "", "endgame_bonus": "", "desc": "Erhöht dein Einkommen dauerhaft um 2 MC pro Gen." },
	{ "id": "eco_mine", "name": "Titan-Mine", "cost": 8, "kind": "event", "tag": "WIRTSCHAFT", "needs_hex": false, "temp_delta": 0, "oxy_delta": 0, "ocean_delta": 0, "income_delta": 3, "vp_bonus": 1, "gen_vp": 0, "trigger": "", "endgame_bonus": "", "desc": "Dauerhaft +3 Einkommen und sofort 1 Bonuspunkt." },
	{ "id": "eco_bank", "name": "Mars-Zentralbank", "cost": 10, "kind": "event", "tag": "WIRTSCHAFT", "needs_hex": false, "temp_delta": 0, "oxy_delta": 0, "ocean_delta": 0, "income_delta": 4, "vp_bonus": 0, "gen_vp": 0, "trigger": "", "endgame_bonus": "", "desc": "Erhöht dein Einkommen dauerhaft um 4 MC pro Gen." },
	{ "id": "eco_research", "name": "Forschungsstation", "cost": 6, "kind": "special", "tag": "SPEZIAL", "needs_hex": true, "temp_delta": 0, "oxy_delta": 0, "ocean_delta": 0, "income_delta": 2, "vp_bonus": 0, "gen_vp": 0, "trigger": "", "endgame_bonus": "", "desc": "Platziere ein Spezialfeld mit Feldboni und +2 Einkommen." },
	{ "id": "eco_industry", "name": "Industrie-Komplex", "cost": 9, "kind": "special", "tag": "SPEZIAL", "needs_hex": true, "temp_delta": 0, "oxy_delta": 0, "ocean_delta": 0, "income_delta": 3, "vp_bonus": 1, "gen_vp": 0, "trigger": "", "endgame_bonus": "", "desc": "Platziere ein Spezialfeld mit Feldboni, +3 Einkommen und +1 Punkt." },

	# 3 Endwertungs-Multiplikatoren
	{ "id": "score_parliament", "name": "Mars-Parlament", "cost": 10, "kind": "event", "tag": "WERTUNG", "needs_hex": false, "temp_delta": 0, "oxy_delta": 0, "ocean_delta": 0, "income_delta": 0, "vp_bonus": 0, "gen_vp": 0, "trigger": "", "endgame_bonus": "per_city_2", "desc": "Am Spielende: +2 Punkte für jede eigene Stadt." },
	{ "id": "score_biosphere", "name": "Biosphären-Bund", "cost": 9, "kind": "event", "tag": "WERTUNG", "needs_hex": false, "temp_delta": 0, "oxy_delta": 0, "ocean_delta": 0, "income_delta": 0, "vp_bonus": 0, "gen_vp": 0, "trigger": "", "endgame_bonus": "per_forest_1", "desc": "Am Spielende: +1 Punkt für jeden eigenen Wald." },
	{ "id": "score_guild", "name": "Handelsgilde", "cost": 9, "kind": "event", "tag": "WERTUNG", "needs_hex": false, "temp_delta": 0, "oxy_delta": 0, "ocean_delta": 0, "income_delta": 0, "vp_bonus": 0, "gen_vp": 0, "trigger": "", "endgame_bonus": "per_3_income_1", "desc": "Am Spielende: +1 Punkt je 3 dauerhaftes Einkommen." },

	# 5 Ozean-Karten
	{ "id": "ocean_source", "name": "Untergrundquelle", "cost": 5, "kind": "ocean", "tag": "OZEAN", "needs_hex": true, "temp_delta": 0, "oxy_delta": 0, "ocean_delta": 1, "income_delta": 0, "vp_bonus": 0, "gen_vp": 0, "trigger": "", "endgame_bonus": "", "desc": "Platziere 1 Ozean auf einem freien Wasserfeld." },
	{ "id": "ocean_aquifer", "name": "Tiefsee-Bohrung", "cost": 6, "kind": "ocean", "tag": "OZEAN", "needs_hex": true, "temp_delta": 0, "oxy_delta": 0, "ocean_delta": 1, "income_delta": 0, "vp_bonus": 1, "gen_vp": 0, "trigger": "", "endgame_bonus": "", "desc": "Platziere 1 Ozean auf einem Wasserfeld und erhalte +1 Punkt." },
	{ "id": "ocean_comet", "name": "Eis-Komet", "cost": 7, "kind": "ocean", "tag": "OZEAN", "needs_hex": true, "temp_delta": 0, "oxy_delta": 0, "ocean_delta": 1, "income_delta": 1, "vp_bonus": 0, "gen_vp": 0, "trigger": "", "endgame_bonus": "", "desc": "Platziere 1 Ozean auf einem Wasserfeld und +1 Einkommen." },
	{ "id": "ocean_melt", "name": "Polarschmelze", "cost": 9, "kind": "ocean", "tag": "OZEAN", "needs_hex": true, "temp_delta": 1, "oxy_delta": 0, "ocean_delta": 1, "income_delta": 0, "vp_bonus": 0, "gen_vp": 0, "trigger": "", "endgame_bonus": "", "desc": "Platziere 1 Ozean und erhöhe die Temperatur um 1 °C." },
	{ "id": "ocean_mega", "name": "Großer Eis-Asteroid", "cost": 13, "kind": "ocean", "tag": "OZEAN", "needs_hex": true, "temp_delta": 2, "oxy_delta": 0, "ocean_delta": 1, "income_delta": 0, "vp_bonus": 1, "gen_vp": 0, "trigger": "", "endgame_bonus": "", "desc": "Platziere 1 Ozean, erhöhe Temperatur um 2 °C und +1 Punkt." },

	# 5 Wald-Karten
	{ "id": "forest_lichen", "name": "Flechten-Feld", "cost": 5, "kind": "forest", "tag": "WALD", "needs_hex": true, "temp_delta": 0, "oxy_delta": 1, "ocean_delta": 0, "income_delta": 0, "vp_bonus": 0, "gen_vp": 0, "trigger": "", "endgame_bonus": "", "desc": "Pflanze 1 Wald auf einem Landfeld (inkl. Feldboni)." },
	{ "id": "forest_moss", "name": "Moos-Plantage", "cost": 6, "kind": "forest", "tag": "WALD", "needs_hex": true, "temp_delta": 0, "oxy_delta": 1, "ocean_delta": 0, "income_delta": 1, "vp_bonus": 0, "gen_vp": 0, "trigger": "", "endgame_bonus": "", "desc": "Pflanze 1 Wald auf einem Landfeld und +1 Einkommen." },
	{ "id": "forest_algae", "name": "Algen-Biosphäre", "cost": 8, "kind": "forest", "tag": "WALD", "needs_hex": true, "temp_delta": 0, "oxy_delta": 1, "ocean_delta": 0, "income_delta": 2, "vp_bonus": 0, "gen_vp": 0, "trigger": "", "endgame_bonus": "", "desc": "Pflanze 1 Wald auf einem Landfeld und +2 Einkommen." },
	{ "id": "forest_gene", "name": "Gen-Forst", "cost": 9, "kind": "forest", "tag": "WALD", "needs_hex": true, "temp_delta": 0, "oxy_delta": 1, "ocean_delta": 0, "income_delta": 0, "vp_bonus": 2, "gen_vp": 0, "trigger": "", "endgame_bonus": "", "desc": "Pflanze 1 Wald auf einem Landfeld und +2 Bonuspunkte." },
	{ "id": "forest_jungle", "name": "Urwald-Kuppel", "cost": 11, "kind": "forest", "tag": "WALD", "needs_hex": true, "temp_delta": 0, "oxy_delta": 2, "ocean_delta": 0, "income_delta": 0, "vp_bonus": 0, "gen_vp": 0, "trigger": "", "endgame_bonus": "", "desc": "Pflanze 1 Wald und erhöhe Sauerstoff zusätzlich um 1%." },

	# 4 Stadt-Karten
	{ "id": "city_outpost", "name": "Krater-Außenposten", "cost": 6, "kind": "city", "tag": "STADT", "needs_hex": true, "temp_delta": 0, "oxy_delta": 0, "ocean_delta": 0, "income_delta": 1, "vp_bonus": 0, "gen_vp": 0, "trigger": "", "endgame_bonus": "", "desc": "Baue 1 Stadt (+1 Einkommen), punktet an Nachbarwäldern." },
	{ "id": "city_dome", "name": "Kuppel-Siedlung", "cost": 8, "kind": "city", "tag": "STADT", "needs_hex": true, "temp_delta": 0, "oxy_delta": 0, "ocean_delta": 0, "income_delta": 2, "vp_bonus": 0, "gen_vp": 0, "trigger": "", "endgame_bonus": "", "desc": "Baue 1 Stadt (+2 Einkommen), punktet an Nachbarwäldern." },
	{ "id": "city_noctis", "name": "Noctis-Stadt", "cost": 11, "kind": "city", "tag": "STADT", "needs_hex": true, "temp_delta": 0, "oxy_delta": 0, "ocean_delta": 0, "income_delta": 2, "vp_bonus": 2, "gen_vp": 0, "trigger": "", "endgame_bonus": "", "desc": "Baue 1 Stadt (+2 Einkommen, +2 Pkt), punktet an Wäldern." },
	{ "id": "city_metro", "name": "Mars-Metropole", "cost": 15, "kind": "city", "tag": "STADT", "needs_hex": true, "temp_delta": 0, "oxy_delta": 0, "ocean_delta": 0, "income_delta": 3, "vp_bonus": 3, "gen_vp": 0, "trigger": "", "endgame_bonus": "", "desc": "Baue 1 Stadt (+3 Einkommen, +3 Pkt), punktet an Wäldern." },

	# 3 Temperatur- & Rush-Karten
	{ "id": "evt_heater", "name": "Wärmetauscher", "cost": 5, "kind": "event", "tag": "TERRAFORM", "needs_hex": false, "temp_delta": 1, "oxy_delta": 0, "ocean_delta": 0, "income_delta": 1, "vp_bonus": 0, "gen_vp": 0, "trigger": "", "endgame_bonus": "", "desc": "Erhöhe die Temperatur um 1 °C und +1 Einkommen." },
	{ "id": "evt_nuke", "name": "Kernkraft-Testfeld", "cost": 7, "kind": "special", "tag": "SPEZIAL", "needs_hex": true, "temp_delta": 2, "oxy_delta": 0, "ocean_delta": 0, "income_delta": 0, "vp_bonus": 0, "gen_vp": 0, "trigger": "", "endgame_bonus": "", "desc": "Setze eine Sperrzone (mit Feldboni) und +2 °C Temperatur." },
	{ "id": "evt_asteroid", "name": "Großer Asteroid", "cost": 9, "kind": "event", "tag": "TERRAFORM", "needs_hex": false, "temp_delta": 2, "oxy_delta": 0, "ocean_delta": 0, "income_delta": 0, "vp_bonus": 1, "gen_vp": 0, "trigger": "", "endgame_bonus": "", "desc": "Erhöhe die Temperatur um 2 °C und +1 Bonuspunkt." }
]

enum GamePhase {
	INTRO,
	CARD_CATALOG,
	PLANNING,
	RESOLVING,
	GEN_RESULT,
	VICTORY
}

enum ResolveSubPhase {
	NONE,
	CARD_SHOW,
	EFFECT_PLAY
}

const STEP_ANIM_DURATION: float = 2.35
var current_step_duration: float = STEP_ANIM_DURATION
var resolve_sub_phase: ResolveSubPhase = ResolveSubPhase.NONE

var card_spotlight_overlay: Control = null
var card_spotlight_dim: ColorRect = null
var card_spotlight_holder: VBoxContainer = null
var card_spotlight_team_pill: PanelContainer = null
var card_spotlight_team_dot: ColorRect = null
var card_spotlight_team_lbl: Label = null
var card_spotlight_card_slot: VBoxContainer = null

var current_phase: GamePhase = GamePhase.INTRO
var generation_num: int = 0
var is_deathmatch: bool = false
var deathmatch_round: int = 0

var target_temp_steps: int = 12
var target_oxygen: int = 8
var target_oceans: int = 5
var milestone_tw_target: int = 6

var temp_steps: int = 0
var oxygen_pct: int = 0
var oceans_placed: int = 0
var last_gen_temp_delta: int = 0
var last_gen_oxy_delta: int = 0
var last_gen_ocean_delta: int = 0

var start_team_idx: int = 0
var resolve_order: Array[String] = []
var resolve_run_id: int = 0
var resolve_skip_requested: bool = false
var resolved_teams_this_gen: Dictionary = {}
var active_anim_team: String = ""
var active_anim_step: Dictionary = {}
var anim_elapsed: float = 0.0
var step_temp_delta: int = 0
var step_oxy_delta: int = 0
var step_ocean_delta: int = 0

var milestones: Dictionary = {
	"gardener": { "name": "Gärtner (3 Wälder)", "winners": [] },
	"mayor": { "name": "Bürgermeister (2 Städte)", "winners": [] },
	"terraformer": { "name": "Terraformer", "winners": [] }
}

var hexes: Array[Dictionary] = [] # 37 hex dicts
var hex_by_coord: Dictionary = {} # "q,r" -> hex_id (int)
var highlight_hex_ids: Dictionary = {} # hex_id -> { "color": Color, "label": String }

var draw_pile: Array[Dictionary] = []
var discard_pile: Array[Dictionary] = []
var built_special_ids: Dictionary = {}

var team_order: Array[String] = []
var team_states: Dictionary = {}
var _tex_cache: Dictionary = {}
var hex_tile_textures: Dictionary = {}
var mars_planet_texture: ImageTexture = null
var mars_space_texture: ImageTexture = null
var _catalog_filter: String = "all"
var _sent_catalog_to_peer: Dictionary = {}
var is_catalog_overlay_open: bool = false
var icon_special: Texture2D = null

@onready var bg_tilemap = get_node_or_null("BackgroundTileMap")
@onready var gameplay_bg = get_node_or_null("GameplayBg")
@onready var gameplay_dim = get_node_or_null("GameplayDim")
@onready var pixel_back_btn = get_node_or_null("PixelBackButton")

@onready var intro_container = $IntroContainer
@onready var start_game_button = $IntroContainer/VBox/StartGameButton

@onready var catalog_backdrop = get_node_or_null("CatalogBackdrop")
@onready var card_catalog_container = $CardCatalogContainer
@onready var catalog_panel = $CardCatalogContainer/Panel
@onready var catalog_scroll = $CardCatalogContainer/Panel/Margin/VBox/CatalogScroll
@onready var catalog_filter_bar = $CardCatalogContainer/Panel/Margin/VBox/FilterBar
@onready var catalog_content = $CardCatalogContainer/Panel/Margin/VBox/CatalogScroll/CatalogContent
@onready var btn_start_match = $CardCatalogContainer/Panel/Margin/VBox/BtnStartMatch
@onready var btn_close_catalog = $CardCatalogContainer/Panel/Margin/VBox/HeaderRow/BtnCloseCatalog
@onready var close_catalog_icon = $CardCatalogContainer/Panel/Margin/VBox/HeaderRow/BtnCloseCatalog/CloseIcon
@onready var btn_open_catalog = $GameplayContainer/MainVBox/ContentHBox/LeftPanel/Margin/VBox/BtnOpenCatalog

@onready var gameplay_container = $GameplayContainer
@onready var score_container = $GameplayContainer/MainVBox/ScoreContainer
@onready var generation_label = $GameplayContainer/MainVBox/ContentHBox/LeftPanel/Margin/VBox/GenerationLabel
@onready var temp_label = $GameplayContainer/MainVBox/ContentHBox/LeftPanel/Margin/VBox/TempBox/TempRow/TempLabel
@onready var temp_bar = $GameplayContainer/MainVBox/ContentHBox/LeftPanel/Margin/VBox/TempBox/TempBar
@onready var oxy_label = $GameplayContainer/MainVBox/ContentHBox/LeftPanel/Margin/VBox/OxyBox/OxyRow/OxyLabel
@onready var oxy_bar = $GameplayContainer/MainVBox/ContentHBox/LeftPanel/Margin/VBox/OxyBox/OxyBar
@onready var ocean_label = $GameplayContainer/MainVBox/ContentHBox/LeftPanel/Margin/VBox/OceanBox/OceanRow/OceanLabel
@onready var ocean_bar = $GameplayContainer/MainVBox/ContentHBox/LeftPanel/Margin/VBox/OceanBox/OceanBar
@onready var milestones_box = $GameplayContainer/MainVBox/ContentHBox/LeftPanel/Margin/VBox/MilestonesBox
@onready var legend_grid = $GameplayContainer/MainVBox/ContentHBox/LeftPanel/Margin/VBox/LegendGrid
@onready var board_canvas = $GameplayContainer/MainVBox/ContentHBox/MarsStagePanel/MarsBoardCanvas
@onready var teams_list = $GameplayContainer/MainVBox/ContentHBox/RightPanel/Margin/VBox/TeamsScroll/TeamsList
@onready var status_label = $GameplayContainer/MainVBox/BottomPanel/Margin/HBox/StatusLabel
@onready var btn_continue = $GameplayContainer/MainVBox/BottomPanel/Margin/HBox/BtnContinue
@onready var winner_overlay = get_node_or_null("MinigameWinnerOverlay")

func _ready():
	AudioManager.play_music("terraforming_mars")
	randomize()
	icon_special = _load_svg_texture_safe("res://assets/minigames/terraforming_mars/icons/mars_special.svg")

	_init_teams()
	_init_hex_grid()
	_configure_targets()
	_init_deck()
	_build_hex_tile_textures()
	_style_parameter_bars()
	_build_symbol_legend()
	_connect_buttons_sfx(self)

	NetworkManager.message_received.connect(_on_network_message)
	NetworkManager.client_connected.connect(_on_client_connected)

	if start_game_button:
		start_game_button.pressed.connect(_on_start_game_pressed)
	if btn_start_match:
		btn_start_match.pressed.connect(_on_start_match_pressed)
	if btn_continue:
		btn_continue.pressed.connect(_on_continue_pressed)
	if btn_open_catalog:
		btn_open_catalog.pressed.connect(_open_in_game_catalog_overlay)
	if btn_close_catalog:
		btn_close_catalog.pressed.connect(_close_in_game_catalog_overlay)
	if catalog_backdrop:
		catalog_backdrop.visible = false
		catalog_backdrop.gui_input.connect(_on_catalog_backdrop_gui_input)
	if close_catalog_icon:
		close_catalog_icon.texture = _load_svg_texture_safe("res://assets/ui/icons/pixel/close.svg")
		close_catalog_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if board_canvas:
		board_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		board_canvas.draw.connect(_on_board_canvas_draw)
		board_canvas.resized.connect(func(): board_canvas.queue_redraw())
	_setup_card_spotlight_overlay()

	if bg_tilemap:
		bg_tilemap.visible = true
	if gameplay_bg:
		gameplay_bg.visible = false
	if gameplay_dim:
		gameplay_dim.visible = false

	intro_container.visible = true
	if card_catalog_container:
		card_catalog_container.visible = false
	gameplay_container.visible = false
	if winner_overlay:
		winner_overlay.visible = false
	if pixel_back_btn:
		pixel_back_btn.visible = true

	_setup_intro_scroll()
	_build_card_catalog_ui()

	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Terraforming Mars",
		"message": "Lest die Regeln! Gleich startet die Partie."
	})

func _exit_tree():
	resolve_run_id += 1
	_close_in_game_catalog_overlay()
	_hide_card_spotlight()
	resolve_sub_phase = ResolveSubPhase.NONE
	if NetworkManager.message_received.is_connected(_on_network_message):
		NetworkManager.message_received.disconnect(_on_network_message)
	if NetworkManager.client_connected.is_connected(_on_client_connected):
		NetworkManager.client_connected.disconnect(_on_client_connected)

func _process(delta: float):
	if current_phase == GamePhase.RESOLVING and not active_anim_team.is_empty():
		anim_elapsed += delta
		if resolve_sub_phase == ResolveSubPhase.CARD_SHOW and card_spotlight_overlay and card_spotlight_overlay.visible:
			var t_sp: float = clampf(anim_elapsed / maxf(current_step_duration, 0.1), 0.0, 1.0)
			_center_card_spotlight()
			var sp_scale: float = 1.0
			var sp_alpha: float = 1.0
			if t_sp < 0.16:
				var p_in: float = t_sp / 0.16
				var ease_in: float = 1.0 - pow(1.0 - p_in, 3.0)
				sp_scale = lerpf(0.76, 1.0, ease_in)
				sp_alpha = ease_in
			elif t_sp > 0.84:
				var p_out: float = (t_sp - 0.84) / 0.16
				var ease_out: float = p_out * p_out
				sp_scale = lerpf(1.0, 0.88, ease_out)
				sp_alpha = 1.0 - ease_out
			if card_spotlight_holder:
				card_spotlight_holder.scale = Vector2(sp_scale, sp_scale)
				card_spotlight_holder.modulate.a = sp_alpha
			if card_spotlight_dim:
				card_spotlight_dim.modulate.a = sp_alpha
		if board_canvas:
			board_canvas.queue_redraw()

func _style_parameter_bars():
	var specs: Array = [
		[temp_bar, Color(0.95, 0.40, 0.22, 1.0), Color(1.0, 0.56, 0.36, 0.90)],
		[oxy_bar, Color(0.28, 0.84, 0.42, 1.0), Color(0.48, 0.94, 0.56, 0.90)],
		[ocean_bar, Color(0.20, 0.68, 0.98, 1.0), Color(0.42, 0.84, 1.0, 0.90)]
	]
	for entry in specs:
		var bar: ProgressBar = entry[0]
		if bar == null:
			continue
		var fill_col: Color = entry[1]
		var border_col: Color = entry[2]
		bar.custom_minimum_size = Vector2(0, 18)
		bar.show_percentage = false

		var bg_sb: StyleBoxFlat = StyleBoxFlat.new()
		bg_sb.bg_color = Color(0.05, 0.07, 0.13, 0.96)
		bg_sb.border_color = border_col
		bg_sb.set_border_width_all(2)
		bg_sb.set_corner_radius_all(5)
		bar.add_theme_stylebox_override("background", bg_sb)

		var fill_sb: StyleBoxFlat = StyleBoxFlat.new()
		fill_sb.bg_color = fill_col
		fill_sb.set_corner_radius_all(4)
		fill_sb.border_color = fill_col.lightened(0.22)
		fill_sb.set_border_width_all(1)
		bar.add_theme_stylebox_override("fill", fill_sb)

		var tick_cb: Callable = _draw_param_bar_ticks.bind(bar)
		if not bar.draw.is_connected(tick_cb):
			bar.draw.connect(tick_cb)

func _draw_param_bar_ticks(bar: ProgressBar):
	if bar == null:
		return
	var steps: int = int(bar.max_value)
	if steps <= 1:
		return
	var w: float = bar.size.x
	var h: float = bar.size.y
	if w < 12.0 or h < 6.0:
		return
	for i in range(1, steps):
		var x: float = (w * float(i)) / float(steps)
		bar.draw_line(Vector2(x, 2.0), Vector2(x, h - 2.0), Color(0.03, 0.04, 0.08, 0.72), 1.5)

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
			"mc": START_MC,
			"income_bonus": 0,
			"tw": 0,
			"card_vp": 0,
			"milestone_vp": 0,
			"engine_vp": 0,
			"gen_vp_rate": 0,
			"triggers": [],
			"endgame_bonuses": [],
			"engine_names": [],
			"in_deathmatch": false,
			"hand": [],
			"pending_redraw": false,
			"chosen_card_id": "",
			"chosen_hex_id": 0,
			"submitted_by": "",
			"has_submitted": false,
			"last_summary": "",
			"last_play": {},
			"chosen_actions": [],
			"last_plays": [],
			"pending_reactive_notes": []
		}

func _init_hex_grid():
	hexes.clear()
	hex_by_coord.clear()

	var ocean_coords: Array[String] = ["0,0", "1,-1", "-1,1", "2,-2", "-2,1", "0,2", "2,0"]
	var mc_bonus_coords: Array[String] = ["-2,0", "1,-2", "-1,2", "2,-1", "-2,2"]
	var inc_bonus_coords: Array[String] = ["0,-2", "3,-2", "-3,2", "1,2"]
	var temp_bonus_coords: Array[String] = ["-1,-2", "-3,0"]
	var vp_bonus_coords: Array[String] = ["2,1", "0,-3"]

	var hid: int = 1
	for r in range(-HEX_RADIUS, HEX_RADIUS + 1):
		var q_min: int = maxi(-HEX_RADIUS, -r - HEX_RADIUS)
		var q_max: int = mini(HEX_RADIUS, -r + HEX_RADIUS)
		for q in range(q_min, q_max + 1):
			var key: String = "%d,%d" % [q, r]
			var is_oc: bool = (key in ocean_coords)
			var b_type: String = ""
			var b_val: int = 0
			var bon_mc: int = 0
			if not is_oc:
				if key in mc_bonus_coords:
					b_type = "mc"
					b_val = 4
					bon_mc = 4
				elif key in inc_bonus_coords:
					b_type = "income"
					b_val = 2
				elif key in temp_bonus_coords:
					b_type = "temp"
					b_val = 1
				elif key in vp_bonus_coords:
					b_type = "vp"
					b_val = 2

			var elev: float = float((abs(q * 3 + r * 5) % 5)) * 0.015
			hexes.append({
				"id": hid,
				"q": q,
				"r": r,
				"is_ocean_slot": is_oc,
				"bonus_mc": bon_mc,
				"bonus_type": b_type,
				"bonus_val": b_val,
				"elev": elev,
				"tile_type": "empty",
				"owner": "",
				"tile_card_id": ""
			})
			hex_by_coord[key] = hid
			hid += 1

func _init_deck():
	draw_pile.clear()
	discard_pile.clear()
	built_special_ids.clear()
	for card in PROJECT_DECK:
		draw_pile.append(card.duplicate(true))
	draw_pile.shuffle()

func _draw_one_card(exclude_ids: Dictionary, allow_ocean: bool, allow_land: bool, allow_city: bool = true) -> Dictionary:
	for _attempt in range(2):
		if draw_pile.is_empty():
			if discard_pile.is_empty():
				for card in PROJECT_DECK:
					if not built_special_ids.has(str(card["id"])):
						draw_pile.append(card.duplicate(true))
			else:
				draw_pile = discard_pile.duplicate(true)
				discard_pile.clear()
			draw_pile.shuffle()

		for i in range(draw_pile.size()):
			var c: Dictionary = draw_pile[i]
			var cid: String = str(c["id"])
			var ck: String = str(c["kind"])
			if built_special_ids.has(cid):
				continue
			if exclude_ids.has(cid):
				continue
			if ck == "ocean" and not allow_ocean:
				continue
			if ck == "city" and not allow_city:
				continue
			if (ck == "forest" or ck == "city" or ck == "special") and not allow_land:
				continue
			draw_pile.remove_at(i)
			return c.duplicate(true)

	# Fallback ohne Filter gegen Leerlauf (ohne bereits gebaute Spezialplättchen)
	for j in range(draw_pile.size() - 1, -1, -1):
		var fc: Dictionary = draw_pile[j]
		if not built_special_ids.has(str(fc["id"])):
			draw_pile.remove_at(j)
			return fc.duplicate(true)
	for card in PROJECT_DECK:
		if str(card["kind"]) != "special" and not built_special_ids.has(str(card["id"])):
			return card.duplicate(true)
	var fallback: Dictionary = PROJECT_DECK[0]
	return fallback.duplicate(true)

func _configure_targets():
	var n: int = team_order.size()
	if n <= 2:
		target_oceans = 4
		target_oxygen = 6
		target_temp_steps = 10
		milestone_tw_target = 5
	elif n <= 4:
		target_oceans = 5
		target_oxygen = 8
		target_temp_steps = 12
		milestone_tw_target = 6
	else:
		target_oceans = 6
		target_oxygen = 10
		target_temp_steps = 15
		milestone_tw_target = 7

	temp_steps = 0
	oxygen_pct = 0
	oceans_placed = 0
	milestones["gardener"]["winners"] = []
	milestones["mayor"]["winners"] = []
	milestones["terraformer"] = { "name": "Terraformer (%d TW)" % milestone_tw_target, "winners": [] }

func _on_start_game_pressed():
	if bg_tilemap:
		bg_tilemap.visible = false
	if gameplay_bg:
		var bg_tex: Texture2D = _load_texture_safe("res://assets/minigames/terraforming_mars/terraforming_mars_bg.jpg")
		if bg_tex != null:
			gameplay_bg.texture = bg_tex
		gameplay_bg.visible = true
	if gameplay_dim:
		gameplay_dim.visible = true

	intro_container.visible = false
	gameplay_container.visible = false
	is_catalog_overlay_open = false
	if catalog_backdrop:
		catalog_backdrop.visible = false
	if btn_close_catalog:
		btn_close_catalog.visible = false
	if btn_start_match:
		btn_start_match.visible = true
	if catalog_panel:
		catalog_panel.add_theme_stylebox_override("panel", load("res://resources/panel_side_style.tres"))
	if card_catalog_container:
		card_catalog_container.visible = true
	if pixel_back_btn:
		pixel_back_btn.visible = true

	current_phase = GamePhase.CARD_CATALOG
	_catalog_filter = "all"
	_sent_catalog_to_peer.clear()
	_build_card_catalog_ui()
	if catalog_scroll:
		catalog_scroll.scroll_vertical = 0
	_sync_all_phones()

func _load_svg_texture_safe(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var loaded: Resource = ResourceLoader.load(res_path)
		if loaded is Texture2D:
			return loaded
	if FileAccess.file_exists(res_path):
		var svg_str: String = FileAccess.get_file_as_string(res_path)
		if not svg_str.is_empty():
			var img: Image = Image.new()
			if img.load_svg_from_string(svg_str, 2.0) == OK:
				return ImageTexture.create_from_image(img)
	return null

func _open_in_game_catalog_overlay():
	if current_phase == GamePhase.INTRO or current_phase == GamePhase.CARD_CATALOG or current_phase == GamePhase.VICTORY:
		return
	is_catalog_overlay_open = true
	_catalog_filter = "all"
	_build_card_catalog_ui()
	if catalog_scroll:
		catalog_scroll.scroll_vertical = 0
	if catalog_panel:
		catalog_panel.add_theme_stylebox_override("panel", load("res://resources/panel_modal_style.tres"))
	if btn_start_match:
		btn_start_match.visible = false
	if btn_close_catalog:
		btn_close_catalog.visible = true
	if catalog_backdrop:
		catalog_backdrop.visible = true
	if card_catalog_container:
		card_catalog_container.visible = true

func _close_in_game_catalog_overlay():
	if not is_catalog_overlay_open:
		return
	is_catalog_overlay_open = false
	if catalog_backdrop:
		catalog_backdrop.visible = false
	if card_catalog_container:
		card_catalog_container.visible = false
	if btn_close_catalog:
		btn_close_catalog.visible = false

func _on_catalog_backdrop_gui_input(event: InputEvent):
	if not is_catalog_overlay_open:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		AudioManager.play_sfx("button_press")
		_close_in_game_catalog_overlay()

func _on_start_match_pressed():
	if card_catalog_container:
		card_catalog_container.visible = false
	intro_container.visible = false
	gameplay_container.visible = true
	if pixel_back_btn:
		pixel_back_btn.visible = true

	generation_num = 0
	is_deathmatch = false
	deathmatch_round = 0
	start_team_idx = 0
	resolve_run_id += 1
	resolve_skip_requested = false
	resolved_teams_this_gen.clear()
	active_anim_team = ""
	active_anim_step = {}
	_init_deck()
	_start_next_generation()

func _get_catalog_category_for_card(card: Dictionary) -> String:
	var cid: String = str(card.get("id", ""))
	var ck: String = str(card.get("kind", ""))
	var tag: String = str(card.get("tag", ""))
	if cid in ["evt_heater", "evt_nuke", "evt_asteroid"]:
		return "temp"
	if ck == "engine":
		return "engine"
	if tag == "WERTUNG":
		return "scoring"
	if ck == "ocean":
		return "ocean"
	if ck == "forest":
		return "forest"
	if ck == "city":
		return "city"
	return "economy"

func _format_card_exact_effects(card: Dictionary) -> String:
	var cid: String = str(card.get("id", ""))
	var ck: String = str(card.get("kind", ""))
	var needs_hex: bool = bool(card.get("needs_hex", false))
	var field_txt: String = "Kein Feld"
	if needs_hex:
		field_txt = "Wasserfeld" if ck == "ocean" else "Landfeld"

	var parts: Array[String] = []
	var oc_d: int = int(card.get("ocean_delta", 0))
	if oc_d > 0:
		parts.append("+%d Ozean" % oc_d)
	var t_d: int = int(card.get("temp_delta", 0))
	if t_d > 0:
		parts.append("+%d °C Temp" % (t_d * TEMP_STEP_DEG))
	var o_d: int = int(card.get("oxy_delta", 0))
	if ck == "forest":
		if o_d > 1:
			parts.append("+%d %% Extra-O2" % (o_d - 1))
	elif o_d > 0:
		parts.append("+%d %% O2" % o_d)
	var inc_d: int = int(card.get("income_delta", 0))
	if inc_d > 0:
		parts.append("+%d Einkommen" % inc_d)
	var vp_d: int = int(card.get("vp_bonus", 0))
	if vp_d > 0:
		parts.append("+%d Sofort-Pkt" % vp_d)
	var gvp_d: int = int(card.get("gen_vp", 0))
	if gvp_d > 0:
		parts.append("+%d Pkt pro Gen" % gvp_d)

	var trig: String = str(card.get("trigger", ""))
	if trig == "on_city_vp":
		parts.append("+1 Pkt je Stadt (alle Teams)")
	elif trig == "on_forest_mc":
		parts.append("+2 MC je Wald (alle Teams)")
	elif trig == "on_ocean_combo":
		parts.append("+2 MC und +1 Pkt je Ozean")

	var eg: String = str(card.get("endgame_bonus", ""))
	if eg == "per_city_2":
		parts.append("+2 Pkt je eigene Stadt")
	elif eg == "per_forest_1":
		parts.append("+1 Pkt je eigener Wald")
	elif eg == "per_3_income_1":
		parts.append("+1 Pkt je 3 Einkommen")

	if ck == "city":
		parts.append("Stadt (+1 Pkt je Nachbar-Wald)")
	elif ck == "forest":
		parts.append("Wald (+1 Pkt)")
	elif ck == "special":
		parts.append("Spezialfeld (+Feldboni)")
	elif cid == "save":
		parts.append("+%d MC, Hand behalten" % SAVE_BONUS_MC)
	elif cid == "redraw":
		parts.append("+%d MC, 4 neue Karten (nächste Gen)" % REDRAW_BONUS_MC)

	return "%s | %s" % [field_txt, ", ".join(parts)]

func _make_icon_rect(tex: Texture2D, sz: int = 16) -> TextureRect:
	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(sz, sz)
	icon_rect.texture = tex
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return icon_rect

func _find_card_def_by_id(card_id: String) -> Dictionary:
	if card_id == "save":
		return SAVE_CARD
	if card_id == "redraw":
		return REDRAW_CARD
	for card in PROJECT_DECK:
		if str(card.get("id", "")) == card_id:
			return card
	return {}

func _get_card_kind_icon(card: Dictionary) -> Texture2D:
	var ck: String = str(card.get("kind", "event"))
	if ck == "ocean":
		return ICON_OCEAN
	if ck == "forest":
		return ICON_FOREST
	if ck == "city":
		return ICON_CITY
	if ck == "special" and icon_special != null:
		return icon_special
	if ck == "save" or ck == "redraw":
		return ICON_CREDITS
	if ck == "engine":
		return ICON_STAR
	if int(card.get("temp_delta", 0)) > 0:
		return ICON_TEMP
	if int(card.get("income_delta", 0)) > 0:
		return ICON_INCOME
	return ICON_STAR

func _make_effect_chip(text_before: String, tex: Texture2D, text_after: String, tint: Color, icon_sz: int = 15, font_sz: int = 12, tex2: Texture2D = null) -> PanelContainer:
	var chip: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.11, 0.18, 0.92)
	sb.border_color = Color(tint.r, tint.g, tint.b, 0.62)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	chip.add_theme_stylebox_override("panel", sb)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 3)
	if not text_before.is_empty():
		var lbl1: Label = Label.new()
		lbl1.text = text_before
		lbl1.add_theme_font_size_override("font_size", font_sz)
		lbl1.add_theme_color_override("font_color", tint.lightened(0.28))
		hb.add_child(lbl1)
	if tex != null:
		hb.add_child(_make_icon_rect(tex, icon_sz))
	if not text_after.is_empty():
		var lbl2: Label = Label.new()
		lbl2.text = text_after
		lbl2.add_theme_font_size_override("font_size", font_sz)
		lbl2.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
		hb.add_child(lbl2)
	if tex2 != null:
		hb.add_child(_make_icon_rect(tex2, icon_sz))
	chip.add_child(hb)
	return chip

func _build_card_effect_chips(card: Dictionary, icon_sz: int = 15, font_sz: int = 12, centered: bool = false) -> HFlowContainer:
	var flow: HFlowContainer = HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if centered:
		flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 5)
	flow.add_theme_constant_override("v_separation", 4)

	var cid: String = str(card.get("id", ""))
	var ck: String = str(card.get("kind", "event"))
	var oc_d: int = int(card.get("ocean_delta", 0))
	var t_d: int = int(card.get("temp_delta", 0))
	var o_d: int = int(card.get("oxy_delta", 0))
	var inc_d: int = int(card.get("income_delta", 0))
	var vp_d: int = int(card.get("vp_bonus", 0))
	var gvp_d: int = int(card.get("gen_vp", 0))
	var trig: String = str(card.get("trigger", ""))
	var eg: String = str(card.get("endgame_bonus", ""))

	if oc_d > 0:
		flow.add_child(_make_effect_chip("+%d" % oc_d, ICON_OCEAN, "", Color(0.32, 0.78, 1.0), icon_sz, font_sz))
	if t_d > 0:
		flow.add_child(_make_effect_chip("+%d°C" % (t_d * TEMP_STEP_DEG), ICON_TEMP, "", Color(1.0, 0.48, 0.32), icon_sz, font_sz))
	if ck == "forest":
		flow.add_child(_make_effect_chip("+1", ICON_FOREST, "", Color(0.42, 0.92, 0.48), icon_sz, font_sz))
		if o_d > 1:
			flow.add_child(_make_effect_chip("+%d%%" % (o_d - 1), ICON_OXYGEN, "", Color(0.45, 0.92, 0.52), icon_sz, font_sz))
	else:
		if o_d > 0:
			flow.add_child(_make_effect_chip("+%d%%" % o_d, ICON_OXYGEN, "", Color(0.45, 0.92, 0.52), icon_sz, font_sz))
		if ck == "city":
			flow.add_child(_make_effect_chip("+1", ICON_CITY, "", Color(0.62, 0.88, 1.0), icon_sz, font_sz))
		elif ck == "special" and icon_special != null:
			flow.add_child(_make_effect_chip("+1", icon_special, "", Color(0.82, 0.56, 1.0), icon_sz, font_sz))
	if inc_d > 0:
		flow.add_child(_make_effect_chip("+%d" % inc_d, ICON_INCOME, "", Color(1.0, 0.78, 0.32), icon_sz, font_sz))
	if vp_d > 0:
		flow.add_child(_make_effect_chip("+%d" % vp_d, ICON_STAR, "", Color(1.0, 0.88, 0.35), icon_sz, font_sz))
	if gvp_d > 0:
		flow.add_child(_make_effect_chip("+%d" % gvp_d, ICON_STAR, "/Gen", Color(0.55, 0.92, 1.0), icon_sz, font_sz))

	if trig == "on_city_vp":
		flow.add_child(_make_effect_chip("+1", ICON_STAR, "/", Color(0.55, 0.92, 1.0), icon_sz, font_sz, ICON_CITY))
	elif trig == "on_forest_mc":
		flow.add_child(_make_effect_chip("+2", ICON_CREDITS, "/", Color(0.55, 0.92, 1.0), icon_sz, font_sz, ICON_FOREST))
	elif trig == "on_ocean_combo":
		flow.add_child(_make_effect_chip("+2", ICON_CREDITS, "/", Color(0.45, 0.88, 1.0), icon_sz, font_sz, ICON_OCEAN))
		flow.add_child(_make_effect_chip("+1", ICON_STAR, "/", Color(1.0, 0.88, 0.35), icon_sz, font_sz, ICON_OCEAN))

	if eg == "per_city_2":
		flow.add_child(_make_effect_chip("Ende +2", ICON_STAR, "/", Color(1.0, 0.85, 0.35), icon_sz, font_sz, ICON_CITY))
	elif eg == "per_forest_1":
		flow.add_child(_make_effect_chip("Ende +1", ICON_STAR, "/", Color(1.0, 0.85, 0.35), icon_sz, font_sz, ICON_FOREST))
	elif eg == "per_3_income_1":
		flow.add_child(_make_effect_chip("Ende +1", ICON_STAR, "/3", Color(1.0, 0.85, 0.35), icon_sz, font_sz, ICON_INCOME))

	if cid == "save":
		flow.add_child(_make_effect_chip("+%d" % SAVE_BONUS_MC, ICON_CREDITS, "", Color(0.55, 1.0, 0.68), icon_sz, font_sz))
	elif cid == "redraw":
		flow.add_child(_make_effect_chip("+%d" % REDRAW_BONUS_MC, ICON_CREDITS, "", Color(0.55, 1.0, 0.68), icon_sz, font_sz))

	return flow

func _get_card_short_hint(card: Dictionary) -> String:
	var ck: String = str(card.get("kind", "event"))
	var trig: String = str(card.get("trigger", ""))
	if not trig.is_empty():
		return "Effekt bei allen Teams"
	if ck == "city":
		return "Punktet an Nachbarwäldern"
	if ck == "special":
		return "Spezialfeld + Feldboni"
	if ck == "forest":
		return "Landfeld + Feldboni"
	if ck == "ocean":
		return "Wasserfeld"
	return ""

func _get_card_art_texture(card_id: String) -> Texture2D:
	if card_id.is_empty():
		return null
	return _load_texture_safe("res://assets/minigames/terraforming_mars/cards/%s.jpg" % card_id)

func _get_card_frame_color(card: Dictionary) -> Color:
	var ck: String = str(card.get("kind", "event"))
	var tag: String = str(card.get("tag", ""))
	if ck == "engine":
		return Color(0.32, 0.88, 1.0)
	elif ck == "ocean":
		return Color(0.28, 0.68, 1.0)
	elif ck == "forest":
		return Color(0.36, 0.86, 0.44)
	elif ck == "city":
		return Color(0.72, 0.82, 0.94)
	elif ck == "special":
		return Color(0.80, 0.50, 1.0)
	elif ck == "save" or ck == "redraw":
		return Color(0.54, 0.66, 0.86)
	elif tag == "WIRTSCHAFT" or tag == "WERTUNG":
		return Color(1.0, 0.78, 0.28)
	elif tag == "TERRAFORM":
		return Color(1.0, 0.48, 0.28)
	return Color(1.0, 0.80, 0.35)

func _make_catalog_card_box(card: Dictionary) -> PanelContainer:
	var cid: String = str(card.get("id", ""))
	var frame_col: Color = _get_card_frame_color(card)
	var box: PanelContainer = PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.custom_minimum_size = Vector2(210, 276)
	box.clip_contents = false

	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.10, 0.16, 0.96)
	sb.border_color = frame_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	box.add_theme_stylebox_override("panel", sb)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)

	var header_panel: PanelContainer = PanelContainer.new()
	var hsb: StyleBoxFlat = StyleBoxFlat.new()
	hsb.bg_color = frame_col.darkened(0.72)
	hsb.border_color = Color(frame_col.r, frame_col.g, frame_col.b, 0.55)
	hsb.set_border_width_all(1)
	hsb.set_corner_radius_all(6)
	hsb.content_margin_left = 5.0
	hsb.content_margin_right = 5.0
	hsb.content_margin_top = 4.0
	hsb.content_margin_bottom = 4.0
	header_panel.add_theme_stylebox_override("panel", hsb)

	var row1: HBoxContainer = HBoxContainer.new()
	row1.add_theme_constant_override("separation", 5)

	var cost_pill: PanelContainer = PanelContainer.new()
	var csb: StyleBoxFlat = StyleBoxFlat.new()
	var is_std: bool = (cid == "save" or cid == "redraw")
	csb.bg_color = Color(0.09, 0.22, 0.14, 0.95) if is_std else Color(0.18, 0.13, 0.04, 0.96)
	csb.border_color = Color(0.45, 0.94, 0.58) if is_std else Color(1.0, 0.84, 0.30)
	csb.set_border_width_all(1)
	csb.set_corner_radius_all(5)
	csb.content_margin_left = 4.0
	csb.content_margin_right = 4.0
	csb.content_margin_top = 1.0
	csb.content_margin_bottom = 1.0
	cost_pill.add_theme_stylebox_override("panel", csb)

	var cost_hb: HBoxContainer = HBoxContainer.new()
	cost_hb.add_theme_constant_override("separation", 2)
	var cost_lbl: Label = Label.new()
	if cid == "save":
		cost_lbl.text = "+%d" % SAVE_BONUS_MC
		cost_lbl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.68))
	elif cid == "redraw":
		cost_lbl.text = "+%d" % REDRAW_BONUS_MC
		cost_lbl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.68))
	else:
		cost_lbl.text = "%d" % int(card.get("cost", 0))
		cost_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	cost_lbl.add_theme_font_size_override("font_size", 12)
	cost_hb.add_child(cost_lbl)
	cost_hb.add_child(_make_icon_rect(ICON_CREDITS, 13))
	cost_pill.add_child(cost_hb)
	row1.add_child(cost_pill)

	var nm_lbl: Label = Label.new()
	nm_lbl.text = str(card.get("name", ""))
	nm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm_lbl.clip_text = true
	nm_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm_lbl.add_theme_font_size_override("font_size", 13)
	nm_lbl.add_theme_color_override("font_color", Color.WHITE)
	row1.add_child(nm_lbl)

	row1.add_child(_make_icon_rect(_get_card_kind_icon(card), 16))
	header_panel.add_child(row1)
	vb.add_child(header_panel)

	var art_frame: PanelContainer = PanelContainer.new()
	art_frame.custom_minimum_size = Vector2(194, 114)
	art_frame.clip_contents = true
	var asb: StyleBoxFlat = StyleBoxFlat.new()
	asb.bg_color = Color(0.03, 0.04, 0.08, 1.0)
	asb.border_color = frame_col
	asb.set_border_width_all(1)
	asb.set_corner_radius_all(4)
	asb.content_margin_left = 0.0
	asb.content_margin_right = 0.0
	asb.content_margin_top = 0.0
	asb.content_margin_bottom = 0.0
	art_frame.add_theme_stylebox_override("panel", asb)

	var art_tex: Texture2D = _get_card_art_texture(cid)
	var art_rect: TextureRect = TextureRect.new()
	art_rect.custom_minimum_size = Vector2(192, 112)
	art_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art_rect.texture = art_tex
	art_frame.add_child(art_rect)
	vb.add_child(art_frame)

	var eff_box: PanelContainer = PanelContainer.new()
	eff_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var esb: StyleBoxFlat = StyleBoxFlat.new()
	esb.bg_color = Color(0.04, 0.06, 0.11, 0.86)
	esb.border_color = Color(frame_col.r, frame_col.g, frame_col.b, 0.25)
	esb.set_border_width_all(1)
	esb.set_corner_radius_all(6)
	esb.content_margin_left = 6.0
	esb.content_margin_right = 6.0
	esb.content_margin_top = 6.0
	esb.content_margin_bottom = 6.0
	eff_box.add_theme_stylebox_override("panel", esb)

	var eff_vb: VBoxContainer = VBoxContainer.new()
	eff_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eff_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	eff_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	eff_vb.add_theme_constant_override("separation", 6)
	eff_vb.add_child(_build_card_effect_chips(card, 14, 12, true))

	var desc_txt: String = str(card.get("desc", ""))
	if not desc_txt.is_empty():
		var desc_lbl: Label = Label.new()
		desc_lbl.text = desc_txt
		desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc_lbl.add_theme_font_size_override("font_size", 11)
		desc_lbl.add_theme_constant_override("line_spacing", 2)
		desc_lbl.add_theme_color_override("font_color", Color(0.82, 0.90, 0.99))
		eff_vb.add_child(desc_lbl)

	eff_box.add_child(eff_vb)
	vb.add_child(eff_box)

	box.add_child(vb)
	return box

func _build_card_catalog_ui():
	if not catalog_filter_bar or not catalog_content:
		return
	for child in catalog_filter_bar.get_children():
		child.queue_free()
	for child2 in catalog_content.get_children():
		child2.queue_free()

	var categories: Array[Dictionary] = [
		{ "key": "engine", "title": "Langzeit-Engines", "short": "Engines" },
		{ "key": "economy", "title": "Wirtschaft und Spezial", "short": "Wirtschaft" },
		{ "key": "scoring", "title": "Endwertung", "short": "Wertung" },
		{ "key": "ocean", "title": "Ozeane", "short": "Ozeane" },
		{ "key": "forest", "title": "Wälder", "short": "Wälder" },
		{ "key": "city", "title": "Städte", "short": "Städte" },
		{ "key": "temp", "title": "Temperatur und Rush", "short": "Temp" }
	]

	var grouped: Dictionary = {}
	for cat in categories:
		grouped[str(cat["key"])] = []
	for card in PROJECT_DECK:
		var ckey: String = _get_catalog_category_for_card(card)
		if grouped.has(ckey):
			(grouped[ckey] as Array).append(card)

	var all_btn: Button = Button.new()
	all_btn.text = "Alle (%d)" % PROJECT_DECK.size()
	all_btn.custom_minimum_size = Vector2(0, 34)
	all_btn.theme_type_variation = &"SmallPrimaryButton" if _catalog_filter == "all" else &"SmallButton"
	all_btn.pressed.connect(func():
		AudioManager.play_sfx("button_press")
		_catalog_filter = "all"
		_build_card_catalog_ui()
	)
	catalog_filter_bar.add_child(all_btn)

	for cat in categories:
		var cat_key: String = str(cat["key"])
		var cat_cards: Array = grouped[cat_key]
		var f_btn: Button = Button.new()
		f_btn.text = "%s (%d)" % [str(cat["short"]), cat_cards.size()]
		f_btn.custom_minimum_size = Vector2(0, 34)
		f_btn.theme_type_variation = &"SmallPrimaryButton" if _catalog_filter == cat_key else &"SmallButton"
		f_btn.pressed.connect(func():
			AudioManager.play_sfx("button_press")
			_catalog_filter = cat_key
			_build_card_catalog_ui()
		)
		catalog_filter_bar.add_child(f_btn)

	for cat in categories:
		var cat_key: String = str(cat["key"])
		if _catalog_filter != "all" and _catalog_filter != cat_key:
			continue
		var cat_cards: Array = grouped[cat_key]
		if cat_cards.is_empty():
			continue

		var sec_lbl: Label = Label.new()
		sec_lbl.text = "%s (%d Karten)" % [str(cat["title"]), cat_cards.size()]
		sec_lbl.add_theme_font_size_override("font_size", 22)
		sec_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
		catalog_content.add_child(sec_lbl)

		var sep: HSeparator = HSeparator.new()
		catalog_content.add_child(sep)

		var flow: HFlowContainer = HFlowContainer.new()
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flow.add_theme_constant_override("h_separation", 12)
		flow.add_theme_constant_override("v_separation", 12)
		for card in cat_cards:
			flow.add_child(_make_catalog_card_box(card))
		catalog_content.add_child(flow)

	if _catalog_filter == "all":
		var std_lbl: Label = Label.new()
		std_lbl.text = "Standardaktionen (immer statt Projektkarten verfügbar)"
		std_lbl.add_theme_font_size_override("font_size", 22)
		std_lbl.add_theme_color_override("font_color", Color(0.75, 0.86, 1.0))
		catalog_content.add_child(std_lbl)

		var std_sep: HSeparator = HSeparator.new()
		catalog_content.add_child(std_sep)

		var std_flow: HFlowContainer = HFlowContainer.new()
		std_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		std_flow.add_theme_constant_override("h_separation", 12)
		std_flow.add_theme_constant_override("v_separation", 12)
		std_flow.add_child(_make_catalog_card_box(SAVE_CARD))
		std_flow.add_child(_make_catalog_card_box(REDRAW_CARD))
		catalog_content.add_child(std_flow)

func _get_gen_turn_order() -> Array[String]:
	var order: Array[String] = []
	var n: int = team_order.size()
	if n <= 0:
		return order
	for offset in range(n):
		var idx: int = (start_team_idx + offset) % n
		var t_name: String = team_order[idx]
		var st: Dictionary = team_states[t_name]
		if is_deathmatch and not bool(st["in_deathmatch"]):
			continue
		order.append(t_name)
	return order

func _get_turn_pos_for_team(t_name: String) -> int:
	var order: Array[String] = _get_gen_turn_order()
	var idx: int = order.find(t_name)
	if idx == -1:
		return 0
	return idx + 1

func _start_next_generation():
	if (generation_num > 0 or deathmatch_round > 0) and team_order.size() > 0:
		start_team_idx = (start_team_idx + 1) % team_order.size()

	if generation_num > 0 and not is_deathmatch:
		for t_name in team_order:
			var st: Dictionary = team_states[t_name]
			st["mc"] = int(st["mc"]) + _get_team_income(t_name)

	if is_deathmatch:
		deathmatch_round += 1
		for t_name in team_order:
			var st: Dictionary = team_states[t_name]
			if bool(st["in_deathmatch"]):
				st["mc"] = int(st["mc"]) + _get_team_income(t_name)
	else:
		generation_num += 1

	_hide_card_spotlight()
	resolve_sub_phase = ResolveSubPhase.NONE
	highlight_hex_ids.clear()
	resolved_teams_this_gen.clear()
	active_anim_team = ""
	active_anim_step = {}
	anim_elapsed = 0.0
	last_gen_temp_delta = 0
	last_gen_oxy_delta = 0
	last_gen_ocean_delta = 0
	step_temp_delta = 0
	step_oxy_delta = 0
	step_ocean_delta = 0
	resolve_order = _get_gen_turn_order()
	current_phase = GamePhase.PLANNING
	_refill_hands()

	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		st["chosen_card_id"] = ""
		st["chosen_hex_id"] = 0
		st["chosen_actions"] = []
		st["submitted_by"] = ""
		st["has_submitted"] = false
		st["last_summary"] = ""
		st["last_play"] = {}
		st["last_plays"] = []
		st["pending_reactive_notes"] = []

	_update_all_ui()
	_sync_all_phones()

func _refill_hands():
	var has_free_ocean: bool = oceans_placed < target_oceans and _has_free_hex_for_kind("ocean")
	var has_free_land: bool = _has_free_hex_for_kind("forest")
	var has_free_city: bool = _has_free_hex_for_kind("city")

	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		if is_deathmatch and not bool(st["in_deathmatch"]):
			st["hand"] = []
			continue

		var hand: Array = st.get("hand", [])
		if bool(st.get("pending_redraw", false)):
			for old_c in hand:
				var old_cid: String = str(old_c.get("id", ""))
				if str(old_c.get("kind", "")) == "special" and built_special_ids.has(old_cid):
					continue
				var dc: Dictionary = old_c.duplicate(true)
				dc.erase("is_new")
				discard_pile.append(dc)
			hand = []
			st["pending_redraw"] = false

		# Alte Handkarten bleiben erhalten; unspielbare Karten ohne freie Felder oder einmalige Spezialkarten aussortieren
		var kept: Array = []
		var exclude_ids: Dictionary = {}
		for c in hand:
			var cid_k: String = str(c.get("id", ""))
			var ck: String = str(c.get("kind", ""))
			if ck == "special" and built_special_ids.has(cid_k):
				continue
			if ck == "ocean" and not has_free_ocean:
				var dc2: Dictionary = c.duplicate(true)
				dc2.erase("is_new")
				discard_pile.append(dc2)
				continue
			if ck == "city" and not has_free_city:
				var dc_city: Dictionary = c.duplicate(true)
				dc_city.erase("is_new")
				discard_pile.append(dc_city)
				continue
			if (ck == "forest" or ck == "city" or ck == "special") and not has_free_land:
				var dc3: Dictionary = c.duplicate(true)
				dc3.erase("is_new")
				discard_pile.append(dc3)
				continue
			var kept_card: Dictionary = c.duplicate(true)
			kept_card["is_new"] = false
			kept.append(kept_card)
			exclude_ids[cid_k] = true

		while kept.size() < HAND_SIZE:
			var drawn: Dictionary = _draw_one_card(exclude_ids, has_free_ocean, has_free_land, has_free_city)
			drawn["is_new"] = true
			kept.append(drawn)
			exclude_ids[str(drawn.get("id", ""))] = true

		st["hand"] = kept

func _remove_card_from_hand(st: Dictionary, card_id: String):
	var hand: Array = st.get("hand", [])
	for i in range(hand.size()):
		if str(hand[i].get("id", "")) == card_id:
			var removed: Dictionary = hand[i].duplicate(true)
			removed.erase("is_new")
			if str(removed.get("kind", "")) == "special":
				built_special_ids[card_id] = true
			else:
				discard_pile.append(removed)
			hand.remove_at(i)
			break
	st["hand"] = hand

func _has_free_hex_for_kind(kind: String) -> bool:
	if kind == "city":
		return not _get_valid_hex_ids_for_kind("city").is_empty()
	for h in hexes:
		if str(h["tile_type"]) != "empty":
			continue
		if kind == "ocean":
			if bool(h["is_ocean_slot"]):
				return true
		elif kind == "forest" or kind == "special":
			if not bool(h["is_ocean_slot"]):
				return true
	return false

func _get_valid_hex_ids_for_kind(kind: String) -> Array[int]:
	var out: Array[int] = []
	if kind == "ocean":
		for h in hexes:
			if str(h["tile_type"]) == "empty" and bool(h["is_ocean_slot"]):
				out.append(int(h["id"]))
	elif kind == "forest" or kind == "special":
		for h in hexes:
			if str(h["tile_type"]) == "empty" and not bool(h["is_ocean_slot"]):
				out.append(int(h["id"]))
	elif kind == "city":
		for h in hexes:
			if str(h["tile_type"]) == "empty" and not bool(h["is_ocean_slot"]):
				if not _has_adjacent_city(int(h["q"]), int(h["r"])):
					out.append(int(h["id"]))
	return out

func _get_hex_neighbors(q: int, r: int) -> Array[Dictionary]:
	var dirs: Array[Vector2i] = [
		Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
		Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)
	]
	var res: Array[Dictionary] = []
	for d in dirs:
		var k: String = "%d,%d" % [q + d.x, r + d.y]
		if hex_by_coord.has(k):
			var hid: int = int(hex_by_coord[k])
			res.append(hexes[hid - 1])
	return res

func _has_adjacent_city(q: int, r: int) -> bool:
	for nb in _get_hex_neighbors(q, r):
		if str(nb["tile_type"]) == "city":
			return true
	return false

func _count_adjacent_oceans(q: int, r: int) -> int:
	var cnt: int = 0
	for nb in _get_hex_neighbors(q, r):
		if str(nb["tile_type"]) == "ocean":
			cnt += 1
	return cnt

func _find_card_in_hand(st: Dictionary, card_id: String) -> Dictionary:
	if card_id == "save":
		return SAVE_CARD.duplicate(true)
	if card_id == "redraw":
		return REDRAW_CARD.duplicate(true)
	for c in st.get("hand", []):
		if str(c.get("id", "")) == card_id:
			return c
	return {}

func _all_eligible_submitted() -> bool:
	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		if is_deathmatch and not bool(st["in_deathmatch"]):
			continue
		if not bool(st["has_submitted"]):
			return false
	return true

func _reject_tm_action(player_id: int, t_name: String, reason: String):
	print("[TM] Aktion abgelehnt (Spieler %d, Team %s): %s" % [player_id, t_name, reason])
	NetworkManager.send_to_player(player_id, {
		"type": "tm_action_rejected",
		"reason": reason
	})
	if not t_name.is_empty() and team_states.has(t_name) and current_phase != GamePhase.INTRO and current_phase != GamePhase.VICTORY:
		_send_phone_state_for_player(player_id, t_name)

func _on_network_message(player_id: int, data: Dictionary):
	if str(data.get("type", "")) != "tm_action":
		return

	var t_name: String = _get_team_name_for_player(player_id)
	if current_phase != GamePhase.PLANNING:
		_reject_tm_action(player_id, t_name, "Planungsphase ist bereits vorbei.")
		return
	if t_name.is_empty() or not team_states.has(t_name):
		_reject_tm_action(player_id, "", "Team konnte nicht zugeordnet werden.")
		return

	var st: Dictionary = team_states[t_name]
	if is_deathmatch and not bool(st["in_deathmatch"]):
		_send_phone_state_for_player(player_id, t_name)
		return
	if bool(st["has_submitted"]):
		_send_phone_state_for_player(player_id, t_name)
		return

	var raw_actions: Array = data.get("actions", [])
	if raw_actions.is_empty() and data.has("card_id"):
		raw_actions = [{ "card_id": str(data.get("card_id", "")), "hex_id": int(data.get("hex_id", 0)) }]
	if raw_actions.is_empty() or raw_actions.size() > HAND_SIZE:
		_reject_tm_action(player_id, t_name, "Ungültige Anzahl ausgewählter Aktionen.")
		return

	var validated_actions: Array[Dictionary] = []
	if raw_actions.size() == 1:
		var cid0: String = str(raw_actions[0].get("card_id", "")).strip_edges()
		if cid0 == "save" or cid0 == "redraw":
			var fb_card: Dictionary = _find_card_in_hand(st, cid0)
			if fb_card.is_empty() or int(fb_card.get("cost", 0)) > int(st["mc"]):
				_reject_tm_action(player_id, t_name, "Standardaktion aktuell nicht verfügbar.")
				return
			validated_actions.append({
				"card_id": cid0,
				"hex_id": 0,
				"card_name": str(fb_card["name"])
			})

	if validated_actions.is_empty():
		var seen_cards: Dictionary = {}
		var seen_hexes: Dictionary = {}
		var planned_cities: Array[Dictionary] = []
		var total_cost: int = 0
		for raw_entry in raw_actions:
			var cid: String = str(raw_entry.get("card_id", "")).strip_edges()
			var hid: int = int(raw_entry.get("hex_id", 0))
			if cid.is_empty() or cid == "save" or cid == "redraw":
				_reject_tm_action(player_id, t_name, "Ungültige Projektkarte in der Auswahl.")
				return
			if seen_cards.has(cid):
				_reject_tm_action(player_id, t_name, "Jede Projektkarte darf pro Runde nur einmal gewählt werden.")
				return
			var card: Dictionary = _find_card_in_hand(st, cid)
			if card.is_empty():
				_reject_tm_action(player_id, t_name, "Ausgewählte Karte befindet sich nicht mehr auf der Hand.")
				return
			seen_cards[cid] = true
			total_cost += int(card.get("cost", 0))
			if total_cost > int(st["mc"]):
				_reject_tm_action(player_id, t_name, "Nicht genug MC für die ausgewählten Projekte.")
				return

			if bool(card.get("needs_hex", false)):
				var kind: String = str(card.get("kind", ""))
				var valid_ids: Array[int] = _get_valid_hex_ids_for_kind(kind)
				if seen_hexes.has(hid):
					_reject_tm_action(player_id, t_name, "Zwei Projekte dürfen nicht dasselbe Zielfeld belegen.")
					return
				if not (hid in valid_ids):
					_reject_tm_action(player_id, t_name, "Das gewählte Zielfeld ist nicht mehr gültig.")
					return
				if kind == "city":
					var h_obj: Dictionary = hexes[hid - 1]
					var hq: int = int(h_obj["q"])
					var hr: int = int(h_obj["r"])
					for pc in planned_cities:
						var pq: int = int(pc["q"])
						var pr: int = int(pc["r"])
						if (absi(hq - pq) + absi(hq + hr - pq - pr) + absi(hr - pr)) == 2:
							_reject_tm_action(player_id, t_name, "Zwei geplante Städte dürfen nicht direkt nebeneinander liegen.")
							return
					planned_cities.append(h_obj)
				seen_hexes[hid] = true
			else:
				hid = 0

			validated_actions.append({
				"card_id": cid,
				"hex_id": hid,
				"card_name": str(card["name"])
			})

	if validated_actions.is_empty():
		_reject_tm_action(player_id, t_name, "Keine gültige Aktion ausgewählt.")
		return

	var p_name: String = "Teammitglied"
	if NetworkManager.player_sessions.has(player_id):
		p_name = str(NetworkManager.player_sessions[player_id].get("name", p_name))

	st["chosen_actions"] = validated_actions
	st["chosen_card_id"] = str(validated_actions[0]["card_id"])
	st["chosen_hex_id"] = int(validated_actions[0]["hex_id"])
	st["submitted_by"] = p_name
	st["has_submitted"] = true

	AudioManager.play_sfx("button_press")
	_update_teams_list_ui()
	_update_bottom_bar_ui()
	_sync_team_phones(t_name)

	if _all_eligible_submitted():
		_resolve_generation()

func _on_continue_pressed():
	if current_phase == GamePhase.PLANNING:
		for t_name in team_order:
			var st: Dictionary = team_states[t_name]
			if is_deathmatch and not bool(st["in_deathmatch"]):
				continue
			if not bool(st["has_submitted"]):
				st["chosen_actions"] = [{
					"card_id": "save",
					"hex_id": 0,
					"card_name": str(SAVE_CARD["name"])
				}]
				st["chosen_card_id"] = "save"
				st["chosen_hex_id"] = 0
				st["submitted_by"] = "Automatisch"
				st["has_submitted"] = true
		_resolve_generation()
	elif current_phase == GamePhase.RESOLVING:
		resolve_skip_requested = true
	elif current_phase == GamePhase.GEN_RESULT:
		if _are_all_tracks_full() or is_deathmatch:
			_check_end_or_deathmatch()
		else:
			_start_next_generation()

func _resolve_generation():
	_close_in_game_catalog_overlay()
	current_phase = GamePhase.RESOLVING
	resolve_run_id += 1
	var my_run_id: int = resolve_run_id
	resolve_skip_requested = false

	_hide_card_spotlight()
	resolve_sub_phase = ResolveSubPhase.NONE
	highlight_hex_ids.clear()
	resolved_teams_this_gen.clear()
	active_anim_team = ""
	active_anim_step = {}
	anim_elapsed = 0.0
	last_gen_temp_delta = 0
	last_gen_oxy_delta = 0
	last_gen_ocean_delta = 0
	step_temp_delta = 0
	step_oxy_delta = 0
	step_ocean_delta = 0

	var pre_gen_vp: Dictionary = {}
	var pre_triggers: Dictionary = {}
	for t_name in team_order:
		var st0: Dictionary = team_states[t_name]
		pre_gen_vp[t_name] = int(st0["gen_vp_rate"])
		pre_triggers[t_name] = (st0["triggers"] as Array).duplicate()
		st0["last_summary"] = ""
		st0["last_play"] = {}
		st0["last_plays"] = []
		st0["pending_reactive_notes"] = []

	resolve_order = _get_gen_turn_order()

	var action_queue: Array[Dictionary] = []
	for o_idx in range(resolve_order.size()):
		var t_name: String = resolve_order[o_idx]
		var acts: Array = team_states[t_name].get("chosen_actions", [])
		if acts.is_empty():
			var fb_id: String = str(team_states[t_name].get("chosen_card_id", "save"))
			if fb_id.is_empty():
				fb_id = "save"
			action_queue.append({
				"team": t_name,
				"turn_num": o_idx + 1,
				"action_idx": 0,
				"action_total": 1,
				"card_id": fb_id,
				"hex_id": int(team_states[t_name].get("chosen_hex_id", 0))
			})
		else:
			for act_idx in range(acts.size()):
				var a_dict: Dictionary = acts[act_idx]
				action_queue.append({
					"team": t_name,
					"turn_num": o_idx + 1,
					"action_idx": act_idx,
					"action_total": acts.size(),
					"card_id": str(a_dict.get("card_id", "save")),
					"hex_id": int(a_dict.get("hex_id", 0))
				})

	_update_all_ui()
	_sync_all_phones()
	_run_resolution_sequence(my_run_id, action_queue, pre_gen_vp, pre_triggers)

func _set_mouse_filter_ignore_recursive(node: Node):
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_set_mouse_filter_ignore_recursive(child)

func _setup_card_spotlight_overlay():
	if not board_canvas:
		return
	if card_spotlight_overlay != null:
		return

	card_spotlight_overlay = Control.new()
	card_spotlight_overlay.name = "CardSpotlightOverlay"
	card_spotlight_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	card_spotlight_overlay.visible = false
	card_spotlight_overlay.clip_contents = true
	card_spotlight_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board_canvas.add_child(card_spotlight_overlay)
	if not board_canvas.resized.is_connected(_center_card_spotlight):
		board_canvas.resized.connect(_center_card_spotlight)

	card_spotlight_dim = ColorRect.new()
	card_spotlight_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	card_spotlight_dim.color = Color(0.02, 0.03, 0.07, 0.54)
	card_spotlight_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_spotlight_overlay.add_child(card_spotlight_dim)

	card_spotlight_holder = VBoxContainer.new()
	card_spotlight_holder.alignment = BoxContainer.ALIGNMENT_CENTER
	card_spotlight_holder.add_theme_constant_override("separation", 12)
	card_spotlight_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_spotlight_overlay.add_child(card_spotlight_holder)

	card_spotlight_team_pill = PanelContainer.new()
	card_spotlight_team_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card_spotlight_team_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_spotlight_holder.add_child(card_spotlight_team_pill)

	var pill_hb: HBoxContainer = HBoxContainer.new()
	pill_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	pill_hb.add_theme_constant_override("separation", 10)
	pill_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_spotlight_team_pill.add_child(pill_hb)

	card_spotlight_team_dot = ColorRect.new()
	card_spotlight_team_dot.custom_minimum_size = Vector2(14, 14)
	card_spotlight_team_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card_spotlight_team_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_hb.add_child(card_spotlight_team_dot)

	card_spotlight_team_lbl = Label.new()
	card_spotlight_team_lbl.add_theme_font_size_override("font_size", 20)
	card_spotlight_team_lbl.add_theme_color_override("font_color", Color.WHITE)
	card_spotlight_team_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.06, 0.96))
	card_spotlight_team_lbl.add_theme_constant_override("outline_size", 6)
	card_spotlight_team_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_hb.add_child(card_spotlight_team_lbl)

	card_spotlight_card_slot = VBoxContainer.new()
	card_spotlight_card_slot.alignment = BoxContainer.ALIGNMENT_CENTER
	card_spotlight_card_slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card_spotlight_card_slot.custom_minimum_size = Vector2(320, 420)
	card_spotlight_card_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_spotlight_holder.add_child(card_spotlight_card_slot)

func _center_card_spotlight():
	if card_spotlight_overlay == null or card_spotlight_holder == null:
		return
	var ov_sz: Vector2 = card_spotlight_overlay.size
	if ov_sz.x < 10.0 or ov_sz.y < 10.0:
		if board_canvas:
			ov_sz = board_canvas.size
	if ov_sz.x < 10.0 or ov_sz.y < 10.0:
		return
	var min_sz: Vector2 = card_spotlight_holder.get_combined_minimum_size()
	var target_sz: Vector2 = Vector2(maxf(320.0, min_sz.x), maxf(474.0, min_sz.y))
	card_spotlight_holder.size = target_sz
	card_spotlight_holder.position = (ov_sz - target_sz) * 0.5
	card_spotlight_holder.pivot_offset = target_sz * 0.5

func _make_spotlight_card_box(card: Dictionary) -> PanelContainer:
	var cid: String = str(card.get("id", ""))
	var frame_col: Color = _get_card_frame_color(card)
	var box: PanelContainer = PanelContainer.new()
	box.custom_minimum_size = Vector2(320, 420)
	box.size = Vector2(320, 420)
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.clip_contents = false

	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.10, 0.16, 0.98)
	sb.border_color = frame_col
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.78)
	sb.shadow_size = 18
	sb.shadow_offset = Vector2(0, 8)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	box.add_theme_stylebox_override("panel", sb)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)

	var header_panel: PanelContainer = PanelContainer.new()
	var hsb: StyleBoxFlat = StyleBoxFlat.new()
	hsb.bg_color = frame_col.darkened(0.70)
	hsb.border_color = Color(frame_col.r, frame_col.g, frame_col.b, 0.65)
	hsb.set_border_width_all(2)
	hsb.set_corner_radius_all(8)
	hsb.content_margin_left = 8.0
	hsb.content_margin_right = 8.0
	hsb.content_margin_top = 6.0
	hsb.content_margin_bottom = 6.0
	header_panel.add_theme_stylebox_override("panel", hsb)

	var row1: HBoxContainer = HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)

	var cost_pill: PanelContainer = PanelContainer.new()
	var csb: StyleBoxFlat = StyleBoxFlat.new()
	var is_std: bool = (cid == "save" or cid == "redraw")
	csb.bg_color = Color(0.09, 0.22, 0.14, 0.96) if is_std else Color(0.18, 0.13, 0.04, 0.96)
	csb.border_color = Color(0.45, 0.94, 0.58) if is_std else Color(1.0, 0.84, 0.30)
	csb.set_border_width_all(1)
	csb.set_corner_radius_all(6)
	csb.content_margin_left = 6.0
	csb.content_margin_right = 6.0
	csb.content_margin_top = 2.0
	csb.content_margin_bottom = 2.0
	cost_pill.add_theme_stylebox_override("panel", csb)

	var cost_hb: HBoxContainer = HBoxContainer.new()
	cost_hb.add_theme_constant_override("separation", 3)
	var cost_lbl: Label = Label.new()
	if cid == "save":
		cost_lbl.text = "+%d" % SAVE_BONUS_MC
		cost_lbl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.68))
	elif cid == "redraw":
		cost_lbl.text = "+%d" % REDRAW_BONUS_MC
		cost_lbl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.68))
	else:
		cost_lbl.text = "%d" % int(card.get("cost", 0))
		cost_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	cost_lbl.add_theme_font_size_override("font_size", 17)
	cost_hb.add_child(cost_lbl)
	cost_hb.add_child(_make_icon_rect(ICON_CREDITS, 18))
	cost_pill.add_child(cost_hb)
	row1.add_child(cost_pill)

	var nm_lbl: Label = Label.new()
	nm_lbl.text = str(card.get("name", ""))
	nm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm_lbl.clip_text = true
	nm_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm_lbl.add_theme_font_size_override("font_size", 20)
	nm_lbl.add_theme_color_override("font_color", Color.WHITE)
	row1.add_child(nm_lbl)

	row1.add_child(_make_icon_rect(_get_card_kind_icon(card), 22))
	header_panel.add_child(row1)
	vb.add_child(header_panel)

	var art_frame: PanelContainer = PanelContainer.new()
	art_frame.custom_minimum_size = Vector2(296, 174)
	art_frame.clip_contents = true
	var asb: StyleBoxFlat = StyleBoxFlat.new()
	asb.bg_color = Color(0.03, 0.04, 0.08, 1.0)
	asb.border_color = frame_col
	asb.set_border_width_all(2)
	asb.set_corner_radius_all(6)
	asb.content_margin_left = 0.0
	asb.content_margin_right = 0.0
	asb.content_margin_top = 0.0
	asb.content_margin_bottom = 0.0
	art_frame.add_theme_stylebox_override("panel", asb)

	var art_rect: TextureRect = TextureRect.new()
	art_rect.custom_minimum_size = Vector2(292, 170)
	art_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art_rect.texture = _get_card_art_texture(cid)
	art_frame.add_child(art_rect)
	vb.add_child(art_frame)

	var eff_box: PanelContainer = PanelContainer.new()
	eff_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var esb: StyleBoxFlat = StyleBoxFlat.new()
	esb.bg_color = Color(0.04, 0.06, 0.11, 0.90)
	esb.border_color = Color(frame_col.r, frame_col.g, frame_col.b, 0.35)
	esb.set_border_width_all(1)
	esb.set_corner_radius_all(8)
	esb.content_margin_left = 10.0
	esb.content_margin_right = 10.0
	esb.content_margin_top = 10.0
	esb.content_margin_bottom = 10.0
	eff_box.add_theme_stylebox_override("panel", esb)

	var eff_vb: VBoxContainer = VBoxContainer.new()
	eff_vb.custom_minimum_size = Vector2(276, 0)
	eff_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eff_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	eff_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	eff_vb.add_theme_constant_override("separation", 10)
	var eff_chips: HFlowContainer = _build_card_effect_chips(card, 20, 16, true)
	eff_chips.custom_minimum_size = Vector2(276, 0)
	eff_vb.add_child(eff_chips)

	var desc_txt: String = str(card.get("desc", ""))
	if not desc_txt.is_empty():
		var desc_lbl: Label = Label.new()
		desc_lbl.text = desc_txt
		desc_lbl.custom_minimum_size = Vector2(276, 0)
		desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc_lbl.add_theme_font_size_override("font_size", 15)
		desc_lbl.add_theme_constant_override("line_spacing", 3)
		desc_lbl.add_theme_color_override("font_color", Color(0.86, 0.93, 1.0))
		eff_vb.add_child(desc_lbl)

	eff_box.add_child(eff_vb)
	vb.add_child(eff_box)

	box.add_child(vb)
	_set_mouse_filter_ignore_recursive(box)
	return box

func _show_card_spotlight(card: Dictionary, t_name: String, t_col: Color, turn_num: int, act_idx: int, act_tot: int):
	if card_spotlight_overlay == null or card_spotlight_card_slot == null:
		return
	for child in card_spotlight_card_slot.get_children():
		card_spotlight_card_slot.remove_child(child)
		child.queue_free()
	card_spotlight_card_slot.add_child(_make_spotlight_card_box(card))

	var psb: StyleBoxFlat = StyleBoxFlat.new()
	psb.bg_color = Color(0.06, 0.08, 0.14, 0.96)
	psb.border_color = t_col
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(8)
	psb.content_margin_left = 14.0
	psb.content_margin_right = 14.0
	psb.content_margin_top = 6.0
	psb.content_margin_bottom = 6.0
	if card_spotlight_team_pill:
		card_spotlight_team_pill.add_theme_stylebox_override("panel", psb)
	if card_spotlight_team_dot:
		card_spotlight_team_dot.color = t_col
	if card_spotlight_team_lbl:
		if act_tot > 1:
			card_spotlight_team_lbl.text = "ZUG #%d (%d/%d): %s" % [turn_num, act_idx + 1, act_tot, t_name]
		else:
			card_spotlight_team_lbl.text = "ZUG #%d: %s" % [turn_num, t_name]

	if card_spotlight_dim:
		card_spotlight_dim.modulate.a = 0.0
	card_spotlight_overlay.visible = true
	_center_card_spotlight()
	if card_spotlight_holder:
		card_spotlight_holder.scale = Vector2(0.76, 0.76)
		card_spotlight_holder.modulate.a = 0.0
	call_deferred("_center_card_spotlight")

func _hide_card_spotlight():
	if card_spotlight_overlay:
		card_spotlight_overlay.visible = false
	if card_spotlight_card_slot:
		for child in card_spotlight_card_slot.get_children():
			card_spotlight_card_slot.remove_child(child)
			child.queue_free()

func _peek_action_card(action_item: Dictionary) -> Dictionary:
	var t_name: String = str(action_item["team"])
	var st: Dictionary = team_states[t_name]
	var cid: String = str(action_item.get("card_id", ""))
	if cid == "save":
		return SAVE_CARD.duplicate(true)
	if cid == "redraw":
		return REDRAW_CARD.duplicate(true)
	var card: Dictionary = _find_card_in_hand(st, cid)
	if card.is_empty():
		return SAVE_CARD.duplicate(true)
	var cost: int = int(card.get("cost", 0))
	if int(st["mc"]) < cost:
		return SAVE_CARD.duplicate(true)
	return card

func _run_resolution_sequence(my_run_id: int, action_queue: Array[Dictionary], pre_gen_vp: Dictionary, pre_triggers: Dictionary):
	var card_dur: float = 1.35
	var tile_eff_dur: float = 1.85
	var other_eff_dur: float = 1.20
	if action_queue.size() >= 8:
		card_dur = 0.90
		tile_eff_dur = 1.30
		other_eff_dur = 0.85
	elif action_queue.size() >= 5:
		card_dur = 1.10
		tile_eff_dur = 1.55
		other_eff_dur = 1.00

	for item in action_queue:
		if resolve_run_id != my_run_id or not is_inside_tree():
			_hide_card_spotlight()
			resolve_sub_phase = ResolveSubPhase.NONE
			return
		var t_name: String = str(item["team"])
		var t_col: Color = team_states[t_name]["team"].get("color", Color.WHITE)
		var turn_n: int = int(item.get("turn_num", 1))
		var act_i: int = int(item.get("action_idx", 0))
		var act_tot: int = int(item.get("action_total", 1))

		# Phase 1: Karte groß über dem Mars-Brett zeigen, bevor der Effekt startet
		if not resolve_skip_requested:
			var preview_card: Dictionary = _peek_action_card(item)
			resolve_sub_phase = ResolveSubPhase.CARD_SHOW
			active_anim_team = t_name
			active_anim_step = {}
			anim_elapsed = 0.0
			current_step_duration = card_dur
			if act_tot > 1:
				status_label.text = "Zug #%d (%d/%d): %s spielt %s" % [turn_n, act_i + 1, act_tot, t_name, str(preview_card.get("name", ""))]
			else:
				status_label.text = "Zug #%d: %s spielt %s" % [turn_n, t_name, str(preview_card.get("name", ""))]
			_show_card_spotlight(preview_card, t_name, t_col, turn_n, act_i, act_tot)
			AudioManager.play_sfx("button_press")
			while anim_elapsed < current_step_duration and not resolve_skip_requested and resolve_run_id == my_run_id and is_inside_tree():
				await get_tree().process_frame
			_hide_card_spotlight()

		if resolve_run_id != my_run_id or not is_inside_tree():
			_hide_card_spotlight()
			resolve_sub_phase = ResolveSubPhase.NONE
			return

		# Phase 2: Effekt ausführen (mit kurzem Zoom auf das platzierte Hex-Feld)
		var step_info: Dictionary = _resolve_single_action_step(item, pre_gen_vp, pre_triggers)
		resolved_teams_this_gen[t_name] = true
		resolve_sub_phase = ResolveSubPhase.EFFECT_PLAY
		active_anim_team = t_name
		active_anim_step = step_info
		anim_elapsed = 0.0

		var has_hex_focus: bool = (bool(step_info.get("built_tile", false)) or bool(step_info.get("conflict_lost", false))) and int(step_info.get("hex_id", 0)) >= 1
		current_step_duration = tile_eff_dur if has_hex_focus else other_eff_dur

		step_temp_delta = int(step_info.get("temp_delta", 0))
		step_oxy_delta = int(step_info.get("oxy_delta", 0))
		step_ocean_delta = int(step_info.get("ocean_delta", 0))
		last_gen_temp_delta += step_temp_delta
		last_gen_oxy_delta += step_oxy_delta
		last_gen_ocean_delta += step_ocean_delta

		if act_tot > 1:
			status_label.text = "Zug #%d (%d/%d): %s spielt %s" % [turn_n, act_i + 1, act_tot, t_name, str(step_info.get("card_name", ""))]
		else:
			status_label.text = "Zug #%d: %s spielt %s" % [turn_n, t_name, str(step_info.get("card_name", ""))]

		if not str(step_info.get("milestone_won", "")).is_empty():
			AudioManager.play_sfx("confetti_pop")
		elif bool(step_info.get("conflict_lost", false)):
			AudioManager.play_sfx("hit")
		elif bool(step_info.get("built_tile", false)) or step_temp_delta > 0 or step_oxy_delta > 0 or step_ocean_delta > 0:
			AudioManager.play_sfx("transformation")
		else:
			AudioManager.play_sfx("button_press")

		_update_all_ui()

		if not resolve_skip_requested:
			while anim_elapsed < current_step_duration and not resolve_skip_requested and resolve_run_id == my_run_id and is_inside_tree():
				await get_tree().process_frame

	if resolve_run_id != my_run_id or not is_inside_tree():
		_hide_card_spotlight()
		resolve_sub_phase = ResolveSubPhase.NONE
		return

	_hide_card_spotlight()
	resolve_sub_phase = ResolveSubPhase.NONE
	active_anim_team = ""
	active_anim_step = {}
	step_temp_delta = 0
	step_oxy_delta = 0
	step_ocean_delta = 0
	current_step_duration = STEP_ANIM_DURATION
	current_phase = GamePhase.GEN_RESULT

	if _are_all_tracks_full():
		status_label.text = "TERRAFORMING ABGESCHLOSSEN! Alle 3 Mars-Leisten sind voll!"
	else:
		status_label.text = "Generation %d ausgewertet! Rechts seht ihr alle gespielten Karten." % generation_num

	_update_all_ui()
	_sync_all_phones()

func _trigger_reactive_bonuses(tile_kind: String, pre_triggers: Dictionary):
	if tile_kind != "city" and tile_kind != "forest" and tile_kind != "ocean":
		return
	for ot_name in resolve_order:
		var ot_st: Dictionary = team_states[ot_name]
		var trigs: Array = pre_triggers.get(ot_name, [])
		var note: String = ""
		if tile_kind == "city" and "on_city_vp" in trigs:
			ot_st["engine_vp"] = int(ot_st["engine_vp"]) + 1
			note = "+1 Haustiere"
		elif tile_kind == "forest" and "on_forest_mc" in trigs:
			ot_st["mc"] = int(ot_st["mc"]) + 2
			note = "+2 Öko-MC"
		elif tile_kind == "ocean" and "on_ocean_combo" in trigs:
			ot_st["mc"] = int(ot_st["mc"]) + 2
			ot_st["engine_vp"] = int(ot_st["engine_vp"]) + 1
			note = "+2 MC/+1 Pkt Arkt. Algen"
		if not note.is_empty():
			if resolved_teams_this_gen.has(ot_name):
				var lp: Dictionary = ot_st.get("last_play", {})
				if not lp.is_empty() and lp.has("gains"):
					(lp["gains"] as Array).append(note)
			else:
				(ot_st["pending_reactive_notes"] as Array).append(note)

func _resolve_single_action_step(action_item: Dictionary, pre_gen_vp: Dictionary, pre_triggers: Dictionary) -> Dictionary:
	var t_name: String = str(action_item["team"])
	var turn_num: int = int(action_item.get("turn_num", 1))
	var action_idx: int = int(action_item.get("action_idx", 0))
	var action_total: int = int(action_item.get("action_total", 1))
	var st: Dictionary = team_states[t_name]
	var t_col: Color = st["team"].get("color", Color.WHITE)
	var card: Dictionary = _find_card_in_hand(st, str(action_item.get("card_id", "")))
	if card.is_empty():
		card = SAVE_CARD.duplicate(true)
	var hid: int = int(action_item.get("hex_id", 0))
	var cid: String = str(card.get("id", ""))

	var base_notes: Array[String] = []
	var g_rate: int = int(pre_gen_vp.get(t_name, 0))
	if action_idx == 0 and g_rate > 0:
		st["engine_vp"] = int(st["engine_vp"]) + g_rate
		base_notes.append("+%d Langzeit-Pkt" % g_rate)
	for rn in st.get("pending_reactive_notes", []):
		base_notes.append(str(rn))
	st["pending_reactive_notes"] = []

	var built_tile: bool = false
	var conflict_lost: bool = false
	var step_t: int = 0
	var step_o: int = 0
	var step_oc: int = 0
	var step_tw: int = 0
	var gains: Array[String] = []
	var callout: String = ""
	var play_rec: Dictionary = {}
	var sum_entry: String = ""

	if cid == "save":
		st["mc"] = int(st["mc"]) + SAVE_BONUS_MC
		gains = ["+%d MC" % SAVE_BONUS_MC, "Handkarten behalten"]
		for bn in base_notes:
			gains.append(bn)
		sum_entry = "Gespart (+%d MC)" % SAVE_BONUS_MC
		play_rec = _make_play_record(card, 0, "Gespart", gains)
		callout = "+%d MC (Gespart)" % SAVE_BONUS_MC
	elif cid == "redraw":
		st["mc"] = int(st["mc"]) + REDRAW_BONUS_MC
		st["pending_redraw"] = true
		gains = ["+%d MC" % REDRAW_BONUS_MC, "Nächste Gen 4 neue Karten"]
		for bn in base_notes:
			gains.append(bn)
		sum_entry = "Neue Hand (+%d MC)" % REDRAW_BONUS_MC
		play_rec = _make_play_record(card, 0, "Neue Hand", gains)
		callout = "+%d MC (Neue Hand)" % REDRAW_BONUS_MC
	elif bool(card.get("needs_hex", false)) and hid >= 1 and hid <= hexes.size():
		var kind: String = str(card.get("kind", ""))
		var cost: int = int(card.get("cost", 0))
		var hex_dict: Dictionary = hexes[hid - 1]

		if int(st["mc"]) < cost:
			st["mc"] = int(st["mc"]) + SAVE_BONUS_MC
			card = SAVE_CARD.duplicate(true)
			gains = ["+%d MC" % SAVE_BONUS_MC, "Handkarten behalten"]
			for bn in base_notes:
				gains.append(bn)
			sum_entry = "Zu teuer, gespart (+%d MC)" % SAVE_BONUS_MC
			play_rec = _make_play_record(card, 0, "Gespart", gains)
			callout = "+%d MC (Gespart)" % SAVE_BONUS_MC
		elif kind == "ocean" and oceans_placed >= target_oceans:
			st["mc"] = int(st["mc"]) - cost
			_remove_card_from_hand(st, cid)
			var eff_oc_full: Dictionary = _apply_card_effects(t_name, card)
			step_t = int(eff_oc_full["temp_steps"])
			step_o = int(eff_oc_full["oxy_steps"])
			step_oc = int(eff_oc_full["ocean_steps"])
			step_tw = int(eff_oc_full["tw"])
			if step_t > 0:
				gains.append("+%d °C Temp" % (step_t * TEMP_STEP_DEG))
			if bool(eff_oc_full["temp_capped"]) and step_t == 0:
				gains.append("Temp voll (0 TW)")
			gains.append("Ozeane voll (0 TW)")
			if int(card.get("income_delta", 0)) > 0:
				gains.append("+%d Einkommen" % int(card.get("income_delta", 0)))
			if int(card.get("vp_bonus", 0)) > 0:
				gains.append("+%d Pkt" % int(card.get("vp_bonus", 0)))
			if step_tw > 0:
				gains.append("+%d TW" % step_tw)
			for bn in base_notes:
				gains.append(bn)
			sum_entry = "%s (%s)" % [str(card["name"]), ", ".join(gains)]
			play_rec = _make_play_record(card, 0, "Ozeane voll", gains)
			callout = "Ozeane voll (0 TW)"
		else:
			var blocked_reason: String = ""
			if str(hex_dict["tile_type"]) != "empty":
				blocked_reason = "Schnelleres Team war zuerst (MC und Karte behalten)"
			elif kind == "city" and _has_adjacent_city(int(hex_dict["q"]), int(hex_dict["r"])):
				blocked_reason = "Nachbar-Stadt schon gebaut (MC und Karte behalten)"

			if not blocked_reason.is_empty():
				conflict_lost = true
				gains = [blocked_reason]
				for bn in base_notes:
					gains.append(bn)
				sum_entry = "%s: %s" % [str(card["name"]), blocked_reason]
				play_rec = _make_play_record(card, hid, "Feld belegt", gains)
				callout = "FELD BELEGT!"
			else:
				st["mc"] = int(st["mc"]) - cost
				_remove_card_from_hand(st, cid)

				hex_dict["tile_type"] = kind
				hex_dict["owner"] = t_name
				hex_dict["tile_card_id"] = cid
				built_tile = true

				var hex_mineral_mc: int = 0
				var hex_inc_gained: int = 0
				var hex_temp_gained: int = 0
				var hex_temp_capped: bool = false
				var hex_vp_gained: int = 0
				var oc_gold: int = 0

				var b_type: String = str(hex_dict["bonus_type"])
				var b_val: int = int(hex_dict["bonus_val"])
				if b_type == "mc" and b_val > 0:
					hex_mineral_mc = b_val
					st["mc"] = int(st["mc"]) + b_val
				elif b_type == "income" and b_val > 0:
					hex_inc_gained = b_val
					st["income_bonus"] = int(st["income_bonus"]) + b_val
				elif b_type == "temp" and b_val > 0:
					var act_ht: int = mini(b_val, target_temp_steps - temp_steps)
					if act_ht > 0:
						temp_steps += act_ht
						st["tw"] = int(st["tw"]) + act_ht
						hex_temp_gained = act_ht
					else:
						hex_temp_capped = true
				elif b_type == "vp" and b_val > 0:
					hex_vp_gained = b_val
					st["card_vp"] = int(st["card_vp"]) + b_val

				var adj_oc: int = _count_adjacent_oceans(int(hex_dict["q"]), int(hex_dict["r"]))
				if adj_oc > 0:
					oc_gold = adj_oc * OCEAN_ADJ_BONUS_MC
					st["mc"] = int(st["mc"]) + oc_gold

				var eff: Dictionary = _apply_card_effects(t_name, card)
				step_t = int(eff["temp_steps"]) + hex_temp_gained
				step_o = int(eff["oxy_steps"])
				step_oc = int(eff["ocean_steps"])
				step_tw = int(eff["tw"]) + hex_temp_gained

				highlight_hex_ids[hid] = {
					"color": t_col,
					"label": "ZUG #%d" % turn_num,
					"card_name": str(card["name"]),
					"team": t_name
				}

				_trigger_reactive_bonuses(kind, pre_triggers)
				for rn2 in st.get("pending_reactive_notes", []):
					base_notes.append(str(rn2))
				st["pending_reactive_notes"] = []

				if step_oc > 0:
					gains.append("+%d Ozean" % step_oc)
				if bool(eff["ocean_capped"]) and step_oc == 0:
					gains.append("Ozeane voll (0 TW)")
				if step_t > 0:
					gains.append("+%d °C Temp" % (step_t * TEMP_STEP_DEG))
				if (bool(eff["temp_capped"]) or hex_temp_capped) and step_t == 0:
					gains.append("Temp voll (0 TW)")
				if step_o > 0:
					gains.append("+%d %% Sauerstoff" % step_o)
				if bool(eff["oxy_capped"]) and step_o == 0:
					gains.append("O2 voll (0 TW)")
				if step_tw > 0:
					gains.append("+%d TW" % step_tw)
				var total_inc: int = int(card.get("income_delta", 0)) + hex_inc_gained
				if total_inc > 0:
					gains.append("+%d Einkommen" % total_inc)
				var total_vp: int = int(card.get("vp_bonus", 0)) + hex_vp_gained
				if total_vp > 0:
					gains.append("+%d Pkt" % total_vp)
				if hex_mineral_mc > 0:
					gains.append("+%d MC Mineralien" % hex_mineral_mc)
				if oc_gold > 0:
					gains.append("+%d MC Ozean-Gold" % oc_gold)
				if kind == "forest":
					gains.append("Wald (+1 Pkt)")
				elif kind == "city":
					gains.append("Stadt gebaut")
				if gains.is_empty():
					gains.append("Gebaut")
				for bn in base_notes:
					gains.append(bn)

				sum_entry = "%s (%s)" % [str(card["name"]), ", ".join(gains)]
				play_rec = _make_play_record(card, hid, "Gebaut", gains)
				callout = ", ".join(gains.slice(0, 2))
	else:
		var cost2: int = int(card.get("cost", 0))
		if int(st["mc"]) < cost2:
			st["mc"] = int(st["mc"]) + SAVE_BONUS_MC
			card = SAVE_CARD.duplicate(true)
			gains = ["+%d MC" % SAVE_BONUS_MC, "Handkarten behalten"]
			for bn in base_notes:
				gains.append(bn)
			sum_entry = "Gespart (+%d MC)" % SAVE_BONUS_MC
			play_rec = _make_play_record(card, 0, "Gespart", gains)
			callout = "+%d MC (Gespart)" % SAVE_BONUS_MC
		else:
			st["mc"] = int(st["mc"]) - cost2
			_remove_card_from_hand(st, cid)
			var eff2: Dictionary = _apply_card_effects(t_name, card)
			step_t = int(eff2["temp_steps"])
			step_o = int(eff2["oxy_steps"])
			step_oc = int(eff2["ocean_steps"])
			step_tw = int(eff2["tw"])
			if step_t > 0:
				gains.append("+%d °C Temp" % (step_t * TEMP_STEP_DEG))
			if bool(eff2["temp_capped"]) and step_t == 0:
				gains.append("Temp voll (0 TW)")
			if step_o > 0:
				gains.append("+%d %% Sauerstoff" % step_o)
			if bool(eff2["oxy_capped"]) and step_o == 0:
				gains.append("O2 voll (0 TW)")
			if step_oc > 0:
				gains.append("+%d Ozean" % step_oc)
			if bool(eff2["ocean_capped"]) and step_oc == 0:
				gains.append("Ozeane voll (0 TW)")
			if step_tw > 0:
				gains.append("+%d TW" % step_tw)
			if int(card.get("income_delta", 0)) > 0:
				gains.append("+%d Einkommen" % int(card.get("income_delta", 0)))
			if int(card.get("vp_bonus", 0)) > 0:
				gains.append("+%d Pkt" % int(card.get("vp_bonus", 0)))
			if int(card.get("gen_vp", 0)) > 0:
				gains.append("+%d Pkt/Gen aktiv" % int(card.get("gen_vp", 0)))
			if not str(card.get("trigger", "")).is_empty():
				gains.append("Dauer-Effekt aktiv")
			if not str(card.get("endgame_bonus", "")).is_empty():
				gains.append("Endwertung aktiv")
			if gains.is_empty():
				gains.append("Aktiviert")
			for bn in base_notes:
				gains.append(bn)

			sum_entry = "%s (%s)" % [str(card["name"]), ", ".join(gains)]
			play_rec = _make_play_record(card, 0, "Ausgespielt", gains)
			callout = ", ".join(gains.slice(0, 2))

	var won_map: Dictionary = _evaluate_milestones()
	var m_won: String = str(won_map.get(t_name, ""))
	if not m_won.is_empty():
		if not play_rec.is_empty() and play_rec.has("gains"):
			(play_rec["gains"] as Array).append("Meilenstein: " + m_won)
		callout = "Meilenstein: " + m_won

	var prev_sum: String = str(st.get("last_summary", ""))
	st["last_summary"] = sum_entry if prev_sum.is_empty() else "%s | %s" % [prev_sum, sum_entry]
	st["last_play"] = play_rec
	(st["last_plays"] as Array).append(play_rec)

	return {
		"team_name": t_name,
		"team_color": t_col,
		"turn_num": turn_num,
		"action_idx": action_idx,
		"action_total": action_total,
		"card_name": str(card.get("name", "")),
		"card_tag": str(card.get("tag", "PROJEKT")),
		"card_kind": str(card.get("kind", "event")),
		"card_cost": int(card.get("cost", 0)),
		"hex_id": hid,
		"built_tile": built_tile,
		"conflict_lost": conflict_lost,
		"gains": gains,
		"temp_delta": step_t,
		"oxy_delta": step_o,
		"ocean_delta": step_oc,
		"tw_delta": step_tw,
		"milestone_won": m_won,
		"callout": callout
	}

func _make_play_record(card: Dictionary, hex_id: int, status: String, gains: Array[String]) -> Dictionary:
	return {
		"card_id": str(card.get("id", "")),
		"card_name": str(card.get("name", "")),
		"card_tag": str(card.get("tag", "PROJEKT")),
		"card_kind": str(card.get("kind", "event")),
		"card_cost": int(card.get("cost", 0)),
		"card_desc": str(card.get("desc", "")),
		"hex_id": hex_id,
		"status": status,
		"gains": gains.duplicate()
	}

func _tag_color_for_kind(kind: String) -> Color:
	if kind == "ocean":
		return Color(0.32, 0.72, 1.0)
	elif kind == "forest":
		return Color(0.42, 0.90, 0.48)
	elif kind == "city":
		return Color(0.76, 0.84, 0.92)
	elif kind == "engine":
		return Color(0.38, 0.92, 1.0)
	elif kind == "special":
		return Color(0.84, 0.56, 1.0)
	elif kind == "save" or kind == "redraw":
		return Color(0.68, 0.76, 0.92)
	return Color(1.0, 0.80, 0.35)

func _apply_card_effects(t_name: String, card: Dictionary) -> Dictionary:
	var st: Dictionary = team_states[t_name]
	var tw_gained: int = 0
	var actual_t: int = 0
	var actual_o: int = 0
	var actual_oc: int = 0

	var t_steps: int = int(card.get("temp_delta", 0))
	if t_steps > 0:
		actual_t = mini(t_steps, target_temp_steps - temp_steps)
		temp_steps += actual_t
		tw_gained += actual_t

	var o_steps: int = int(card.get("oxy_delta", 0))
	if o_steps > 0:
		actual_o = mini(o_steps, target_oxygen - oxygen_pct)
		oxygen_pct += actual_o
		tw_gained += actual_o

	var oc_steps: int = int(card.get("ocean_delta", 0))
	if oc_steps > 0:
		actual_oc = mini(oc_steps, target_oceans - oceans_placed)
		oceans_placed += actual_oc
		tw_gained += actual_oc

	st["tw"] = int(st["tw"]) + tw_gained
	st["income_bonus"] = int(st["income_bonus"]) + int(card.get("income_delta", 0))
	st["card_vp"] = int(st["card_vp"]) + int(card.get("vp_bonus", 0))

	var g_vp: int = int(card.get("gen_vp", 0))
	if g_vp > 0:
		st["gen_vp_rate"] = int(st["gen_vp_rate"]) + g_vp
		(st["engine_names"] as Array).append("%s (+%d/Gen)" % [str(card["name"]), g_vp])

	var trig: String = str(card.get("trigger", ""))
	if not trig.is_empty():
		(st["triggers"] as Array).append(trig)
		if trig == "on_city_vp":
			(st["engine_names"] as Array).append("Haustiere (+1/Stadt)")
		elif trig == "on_forest_mc":
			(st["engine_names"] as Array).append("Öko (+2 MC/Wald)")
		elif trig == "on_ocean_combo":
			(st["engine_names"] as Array).append("Arkt. Algen (+2 MC,+1/Oz)")

	var eg: String = str(card.get("endgame_bonus", ""))
	if not eg.is_empty():
		(st["endgame_bonuses"] as Array).append(eg)
		if eg == "per_city_2":
			(st["engine_names"] as Array).append("Parlament (2x Stadt)")
		elif eg == "per_forest_1":
			(st["engine_names"] as Array).append("Biosphäre (1x Wald)")
		elif eg == "per_3_income_1":
			(st["engine_names"] as Array).append("Handelsgilde (Eink./3)")

	return {
		"tw": tw_gained,
		"temp_steps": actual_t,
		"oxy_steps": actual_o,
		"ocean_steps": actual_oc,
		"temp_capped": (t_steps > 0 and actual_t < t_steps),
		"oxy_capped": (o_steps > 0 and actual_o < o_steps),
		"ocean_capped": (oc_steps > 0 and actual_oc < oc_steps)
	}

func _evaluate_milestones() -> Dictionary:
	var unlocked_by_team: Dictionary = {}
	var forest_counts: Dictionary = {}
	var city_counts: Dictionary = {}
	for t_name in team_order:
		forest_counts[t_name] = 0
		city_counts[t_name] = 0
	for h in hexes:
		var own: String = str(h["owner"])
		if own.is_empty():
			continue
		if str(h["tile_type"]) == "forest":
			forest_counts[own] = int(forest_counts.get(own, 0)) + 1
		elif str(h["tile_type"]) == "city":
			city_counts[own] = int(city_counts.get(own, 0)) + 1

	if (milestones["gardener"]["winners"] as Array).is_empty():
		var g_win: Array[String] = []
		for t_name in team_order:
			if int(forest_counts[t_name]) >= 3:
				g_win.append(t_name)
		if not g_win.is_empty():
			milestones["gardener"]["winners"] = g_win
			for w in g_win:
				team_states[w]["milestone_vp"] = int(team_states[w]["milestone_vp"]) + MILESTONE_POINTS
				unlocked_by_team[w] = "Gärtner (+%d Pkt)" % MILESTONE_POINTS

	if (milestones["mayor"]["winners"] as Array).is_empty():
		var m_win: Array[String] = []
		for t_name in team_order:
			if int(city_counts[t_name]) >= 2:
				m_win.append(t_name)
		if not m_win.is_empty():
			milestones["mayor"]["winners"] = m_win
			for w in m_win:
				team_states[w]["milestone_vp"] = int(team_states[w]["milestone_vp"]) + MILESTONE_POINTS
				var prev_m: String = str(unlocked_by_team.get(w, ""))
				var txt_m: String = "Bürgermeister (+%d Pkt)" % MILESTONE_POINTS
				unlocked_by_team[w] = txt_m if prev_m.is_empty() else "%s, %s" % [prev_m, txt_m]

	if (milestones["terraformer"]["winners"] as Array).is_empty():
		var t_win: Array[String] = []
		for t_name in team_order:
			if int(team_states[t_name]["tw"]) >= milestone_tw_target:
				t_win.append(t_name)
		if not t_win.is_empty():
			milestones["terraformer"]["winners"] = t_win
			for w in t_win:
				team_states[w]["milestone_vp"] = int(team_states[w]["milestone_vp"]) + MILESTONE_POINTS
				var prev_t: String = str(unlocked_by_team.get(w, ""))
				var txt_t: String = "Terraformer (+%d Pkt)" % MILESTONE_POINTS
				unlocked_by_team[w] = txt_t if prev_t.is_empty() else "%s, %s" % [prev_t, txt_t]

	return unlocked_by_team

func _are_all_tracks_full() -> bool:
	return oceans_placed >= target_oceans and oxygen_pct >= target_oxygen and temp_steps >= target_temp_steps

func _build_symbol_legend():
	if not legend_grid:
		return
	for child in legend_grid.get_children():
		child.queue_free()

	var legend_items: Array[Dictionary] = [
		{ "icon": ICON_CREDITS, "label": "Geld (MC)", "color": Color(1.0, 0.88, 0.35) },
		{ "icon": ICON_INCOME, "label": "Produktion", "color": Color(1.0, 0.78, 0.32) },
		{ "icon": ICON_TR, "label": "TW (Pkt + MC)", "color": Color(0.45, 0.92, 1.0) },
		{ "icon": ICON_STAR, "label": "Siegpunkte", "color": Color(1.0, 0.92, 0.45) },
		{ "icon": ICON_TEMP, "label": "Temperatur", "color": Color(1.0, 0.62, 0.42) },
		{ "icon": ICON_OXYGEN, "label": "Sauerstoff (O2)", "color": Color(1.0, 0.56, 0.52) },
		{ "icon": ICON_OCEAN, "label": "Ozean", "color": Color(0.45, 0.85, 1.0) },
		{ "icon": ICON_FOREST, "label": "Wald (+1 Pkt)", "color": Color(0.50, 0.94, 0.54) }
	]

	for item in legend_items:
		var row: HBoxContainer = HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 6)
		row.add_child(_make_icon_rect(item["icon"], 18))

		var lbl: Label = Label.new()
		lbl.text = str(item["label"])
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.clip_text = true
		lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", item["color"])
		row.add_child(lbl)

		legend_grid.add_child(row)

	var parent_vbox: Node = legend_grid.get_parent()
	if parent_vbox:
		var old_city_row: Node = parent_vbox.get_node_or_null("CityLegendRow")
		if old_city_row:
			old_city_row.queue_free()
		var city_row: HBoxContainer = HBoxContainer.new()
		city_row.name = "CityLegendRow"
		city_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		city_row.add_theme_constant_override("separation", 6)
		city_row.add_child(_make_icon_rect(ICON_CITY, 18))
		var city_lbl: Label = Label.new()
		city_lbl.text = "Stadt (+1 Pkt pro Nachbarwald)"
		city_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		city_lbl.add_theme_font_size_override("font_size", 13)
		city_lbl.add_theme_color_override("font_color", Color(0.80, 0.88, 0.98))
		city_row.add_child(city_lbl)
		parent_vbox.add_child(city_row)
		parent_vbox.move_child(city_row, legend_grid.get_index() + 1)

		var old_spec_row: Node = parent_vbox.get_node_or_null("SpecialLegendRow")
		if old_spec_row:
			old_spec_row.queue_free()
		if icon_special != null:
			var spec_row: HBoxContainer = HBoxContainer.new()
			spec_row.name = "SpecialLegendRow"
			spec_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			spec_row.add_theme_constant_override("separation", 6)
			spec_row.add_child(_make_icon_rect(icon_special, 18))
			var spec_lbl: Label = Label.new()
			spec_lbl.text = "Spezialfeld (platziert + Feldboni)"
			spec_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			spec_lbl.add_theme_font_size_override("font_size", 13)
			spec_lbl.add_theme_color_override("font_color", Color(0.86, 0.68, 1.0))
			spec_row.add_child(spec_lbl)
			parent_vbox.add_child(spec_row)
			parent_vbox.move_child(spec_row, city_row.get_index() + 1)

func _get_team_production(t_name: String) -> int:
	var st: Dictionary = team_states[t_name]
	return BASE_GEN_INCOME + int(st["income_bonus"])

func _get_team_income(t_name: String) -> int:
	var st: Dictionary = team_states[t_name]
	return _get_team_production(t_name) + int(st["tw"])

func _get_team_total_vp(t_name: String) -> int:
	var st: Dictionary = team_states[t_name]
	var total: int = int(st["tw"]) + int(st["card_vp"]) + int(st["milestone_vp"]) + int(st["engine_vp"])
	var own_cities: int = 0
	var own_forests: int = 0

	for h in hexes:
		var tt: String = str(h["tile_type"])
		if str(h["owner"]) != t_name:
			continue
		if tt == "forest":
			own_forests += 1
			total += 1
		elif tt == "city":
			own_cities += 1
			for nb in _get_hex_neighbors(int(h["q"]), int(h["r"])):
				if str(nb["tile_type"]) == "forest":
					total += 1

	for eg in st.get("endgame_bonuses", []):
		if str(eg) == "per_city_2":
			total += own_cities * 2
		elif str(eg) == "per_forest_1":
			total += own_forests
		elif str(eg) == "per_3_income_1":
			total += floori(float(_get_team_income(t_name)) / 3.0)

	return total

func _get_leading_team_names() -> Array[String]:
	var best_vp: int = -1
	var vp_leaders: Array[String] = []
	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		if is_deathmatch and not bool(st["in_deathmatch"]):
			continue
		var vp: int = _get_team_total_vp(t_name)
		if vp > best_vp:
			best_vp = vp
			vp_leaders = [t_name]
		elif vp == best_vp:
			vp_leaders.append(t_name)

	if vp_leaders.size() <= 1:
		return vp_leaders

	# Tiebreaker 1: Meistes Geld (MC)
	var best_mc: int = -1
	var mc_leaders: Array[String] = []
	for t_name in vp_leaders:
		var mc: int = int(team_states[t_name]["mc"])
		if mc > best_mc:
			best_mc = mc
			mc_leaders = [t_name]
		elif mc == best_mc:
			mc_leaders.append(t_name)

	if mc_leaders.size() <= 1:
		return mc_leaders

	# Tiebreaker 2: Höchste Geldproduktion
	var best_prod: int = -1
	var prod_leaders: Array[String] = []
	for t_name in mc_leaders:
		var prod: int = _get_team_production(t_name)
		if prod > best_prod:
			best_prod = prod
			prod_leaders = [t_name]
		elif prod == best_prod:
			prod_leaders.append(t_name)

	return prod_leaders

func _get_tiebreaker_note(win_name: String) -> String:
	var win_vp: int = _get_team_total_vp(win_name)
	var win_mc: int = int(team_states[win_name]["mc"])
	var win_prod: int = _get_team_production(win_name)
	var tied_vp_others: Array[String] = []
	for t_name in team_order:
		if t_name == win_name:
			continue
		var st: Dictionary = team_states[t_name]
		if is_deathmatch and not bool(st["in_deathmatch"]):
			continue
		if _get_team_total_vp(t_name) == win_vp:
			tied_vp_others.append(t_name)
	if tied_vp_others.is_empty():
		return ""
	for ot in tied_vp_others:
		if int(team_states[ot]["mc"]) == win_mc:
			return "Tiebreaker: höhere Produktion (+%d)" % win_prod
	return "Tiebreaker: meistes Geld (%d MC)" % win_mc

func _check_end_or_deathmatch():
	var leaders: Array[String] = _get_leading_team_names()
	if leaders.size() > 1:
		is_deathmatch = true
		for t_name in team_order:
			team_states[t_name]["in_deathmatch"] = (t_name in leaders)
		_start_next_generation()
	else:
		_finish_minigame()

func _finish_minigame():
	_close_in_game_catalog_overlay()
	current_phase = GamePhase.VICTORY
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

	var tb_note: String = _get_tiebreaker_note(win_name)
	var phone_win_msg: String = "%s hat den Mars erfolgreich begrünt!" % win_name
	var custom_sub: String = ""
	if not tb_note.is_empty():
		phone_win_msg = "%s gewinnt (%s)!" % [win_name, tb_note]
		custom_sub = "+%d Punkte für das Spielbrett (%s)" % [board_points, tb_note]

	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Terraforming Mars",
		"message": phone_win_msg
	})

	if winner_overlay:
		winner_overlay.visible = true
		winner_overlay.setup_winner(winning_team, board_points, custom_sub)

func _on_client_connected(player_id: int, _player_name: String = ""):
	_sent_catalog_to_peer.erase(player_id)
	if current_phase == GamePhase.INTRO or current_phase == GamePhase.VICTORY:
		NetworkManager.send_to_player(player_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "Terraforming Mars",
			"message": "Lest die Regeln! Gleich geht es los."
		})
		return
	var t_name: String = _get_team_name_for_player(player_id)
	if not t_name.is_empty():
		_send_phone_state_for_player(player_id, t_name)
	elif current_phase == GamePhase.CARD_CATALOG:
		NetworkManager.send_to_player(player_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "Terraforming Mars",
			"message": "Schaut euch alle 32 Projektkarten auf dem TV an! Gleich startet Generation 1."
		})

func _sync_all_phones():
	for t_name in team_order:
		_sync_team_phones(t_name)

func _sync_team_phones(t_name: String):
	var st: Dictionary = team_states[t_name]
	var t_dict: Dictionary = st["team"]
	for p in t_dict.get("players", []):
		var pid: int = _get_player_id(p)
		if pid != -1:
			_send_phone_state_for_player(pid, t_name)

func _serialize_hexes_for_phone() -> Array[Dictionary]:
	var arr: Array[Dictionary] = []
	for h in hexes:
		var own: String = str(h["owner"])
		var owner_col: String = "#ffffff"
		if not own.is_empty() and team_states.has(own):
			var c: Color = team_states[own]["team"].get("color", Color.WHITE)
			owner_col = "#" + c.to_html(false)
		var q: int = int(h["q"])
		var r: int = int(h["r"])
		var adj_city: bool = _has_adjacent_city(q, r)
		var adj_oceans: int = _count_adjacent_oceans(q, r)
		arr.append({
			"id": int(h["id"]),
			"q": q,
			"r": r,
			"ocean": bool(h["is_ocean_slot"]),
			"bonus": int(h["bonus_mc"]),
			"bonus_type": str(h["bonus_type"]),
			"bonus_val": int(h["bonus_val"]),
			"adj_oceans": adj_oceans,
			"type": str(h["tile_type"]),
			"owner_color": owner_col,
			"adj_city": adj_city
		})
	return arr

func _serialize_catalog_for_phone() -> Array[Dictionary]:
	var arr: Array[Dictionary] = []
	for card in PROJECT_DECK:
		arr.append({
			"id": str(card.get("id", "")),
			"name": str(card.get("name", "")),
			"cost": int(card.get("cost", 0)),
			"kind": str(card.get("kind", "event")),
			"tag": str(card.get("tag", "PROJEKT")),
			"needs_hex": bool(card.get("needs_hex", false)),
			"temp_delta": int(card.get("temp_delta", 0)),
			"oxy_delta": int(card.get("oxy_delta", 0)),
			"ocean_delta": int(card.get("ocean_delta", 0)),
			"income_delta": int(card.get("income_delta", 0)),
			"vp_bonus": int(card.get("vp_bonus", 0)),
			"gen_vp": int(card.get("gen_vp", 0)),
			"trigger": str(card.get("trigger", "")),
			"endgame_bonus": str(card.get("endgame_bonus", "")),
			"category": _get_catalog_category_for_card(card),
			"effects": _format_card_exact_effects(card),
			"desc": str(card.get("desc", ""))
		})
	for std_card in [SAVE_CARD, REDRAW_CARD]:
		arr.append({
			"id": str(std_card.get("id", "")),
			"name": str(std_card.get("name", "")),
			"cost": int(std_card.get("cost", 0)),
			"kind": str(std_card.get("kind", "save")),
			"tag": str(std_card.get("tag", "AKTION")),
			"needs_hex": false,
			"temp_delta": 0,
			"oxy_delta": 0,
			"ocean_delta": 0,
			"income_delta": 0,
			"vp_bonus": 0,
			"gen_vp": 0,
			"trigger": "",
			"endgame_bonus": "",
			"category": "standard",
			"effects": _format_card_exact_effects(std_card),
			"desc": str(std_card.get("desc", ""))
		})
	return arr

func _send_phone_state_for_player(player_id: int, t_name: String):
	var st: Dictionary = team_states[t_name]
	if is_deathmatch and not bool(st["in_deathmatch"]):
		NetworkManager.send_to_player(player_id, {
			"type": "state_change",
			"state": "inactive",
			"title": "DEATHMATCH",
			"message": "Deathmatch! Nur die führenden Teams spielen um den Sieg."
		})
		return

	var current_temp_c: int = TARGET_TEMP_C - (target_temp_steps - temp_steps) * TEMP_STEP_DEG
	var card: Dictionary = _find_card_in_hand(st, str(st.get("chosen_card_id", "")))
	var hex_snapshot: Array[Dictionary] = _serialize_hexes_for_phone()

	var gen_recap: Array[Dictionary] = []
	if current_phase == GamePhase.GEN_RESULT:
		var recap_order: Array[String] = resolve_order if not resolve_order.is_empty() else _get_gen_turn_order()
		for r_idx in range(recap_order.size()):
			var rt_name: String = recap_order[r_idx]
			var rst: Dictionary = team_states[rt_name]
			if is_deathmatch and not bool(rst["in_deathmatch"]):
				continue
			var rcol: Color = rst["team"].get("color", Color.WHITE)
			gen_recap.append({
				"turn_pos": r_idx + 1,
				"team_name": rt_name,
				"team_color": "#" + rcol.to_html(false),
				"vp": _get_team_total_vp(rt_name),
				"last_play": rst.get("last_play", {}),
				"last_plays": rst.get("last_plays", [])
			})

	var phase_str: String = "result"
	if current_phase == GamePhase.CARD_CATALOG:
		phase_str = "catalog"
	elif current_phase == GamePhase.PLANNING:
		phase_str = "plan"
	elif current_phase == GamePhase.RESOLVING:
		phase_str = "resolving"

	var payload: Dictionary = {
		"type": "state_change",
		"state": "terraforming_mars",
		"phase": phase_str,
		"turn_pos": _get_turn_pos_for_team(t_name),
		"temp_full": temp_steps >= target_temp_steps,
		"oxy_full": oxygen_pct >= target_oxygen,
		"oceans_full": oceans_placed >= target_oceans,
		"generation": generation_num,
		"is_deathmatch": is_deathmatch,
		"deathmatch_round": deathmatch_round,
		"team_name": t_name,
		"mc": int(st["mc"]),
		"income": _get_team_production(t_name),
		"tw": int(st["tw"]),
		"vp": _get_team_total_vp(t_name),
		"gen_vp_rate": int(st["gen_vp_rate"]),
		"engines": st.get("engine_names", []),
		"hand_size": HAND_SIZE,
		"temp_c": current_temp_c,
		"temp_target_c": TARGET_TEMP_C,
		"oxy_pct": oxygen_pct,
		"oxy_target": target_oxygen,
		"oceans": oceans_placed,
		"oceans_target": target_oceans,
		"gen_deltas": {
			"temp_deg": last_gen_temp_delta * TEMP_STEP_DEG,
			"oxy": last_gen_oxy_delta,
			"oceans": last_gen_ocean_delta
		},
		"gen_recap": gen_recap,
		"hand": st.get("hand", []),
		"save_card": SAVE_CARD,
		"redraw_card": REDRAW_CARD,
		"hexes": hex_snapshot,
		"has_submitted": bool(st["has_submitted"]),
		"chosen_actions": st.get("chosen_actions", []),
		"chosen_card_name": str(card.get("name", "")),
		"chosen_hex_id": int(st.get("chosen_hex_id", 0)),
		"submitted_by": str(st.get("submitted_by", "")),
		"last_summary": str(st.get("last_summary", ""))
	}
	if not _sent_catalog_to_peer.has(player_id):
		payload["catalog_cards"] = _serialize_catalog_for_phone()
		_sent_catalog_to_peer[player_id] = true

	NetworkManager.send_to_player(player_id, payload)

# ==============================================================================
# UI AKTUALISIERUNG & 37-HEX MARS-KARTE
# ==============================================================================

func _update_all_ui():
	_update_scoreboard_ui()
	_update_left_panel_ui()
	_update_teams_list_ui()
	_update_bottom_bar_ui()
	if board_canvas:
		board_canvas.queue_redraw()

func _update_scoreboard_ui():
	for child in score_container.get_children():
		child.queue_free()

	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		var col: Color = st["team"].get("color", Color.WHITE)
		var vp: int = _get_team_total_vp(t_name)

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
		lbl_pts.text = "%d Pkt" % vp
		lbl_pts.add_theme_color_override("font_color", Color.WHITE)
		lbl_pts.add_theme_font_size_override("font_size", 19)
		hbox.add_child(lbl_pts)

		badge.add_child(hbox)
		if is_deathmatch and not bool(st["in_deathmatch"]):
			badge.modulate = Color(0.4, 0.4, 0.4, 0.45)
		score_container.add_child(badge)

func _update_left_panel_ui():
	if is_deathmatch:
		generation_label.text = "DEATHMATCH (RUNDE %d)" % deathmatch_round
		generation_label.add_theme_color_override("font_color", Color(1.0, 0.38, 0.38))
	else:
		generation_label.text = "GENERATION %d" % generation_num
		generation_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))

	temp_label.clip_text = true
	oxy_label.clip_text = true
	ocean_label.clip_text = true

	var cur_temp_c: int = TARGET_TEMP_C - (target_temp_steps - temp_steps) * TEMP_STEP_DEG
	if current_phase == GamePhase.RESOLVING and step_temp_delta > 0:
		temp_label.text = "Temp: %d / %d °C (+%d°)" % [cur_temp_c, TARGET_TEMP_C, step_temp_delta * TEMP_STEP_DEG]
		temp_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.35))
	elif current_phase == GamePhase.GEN_RESULT and last_gen_temp_delta > 0:
		temp_label.text = "Temp: %d / %d °C (+%d°)" % [cur_temp_c, TARGET_TEMP_C, last_gen_temp_delta * TEMP_STEP_DEG]
		temp_label.add_theme_color_override("font_color", Color.WHITE)
	else:
		temp_label.text = "Temperatur: %d °C / %d °C" % [cur_temp_c, TARGET_TEMP_C]
		temp_label.add_theme_color_override("font_color", Color.WHITE)
	temp_bar.max_value = float(target_temp_steps)
	temp_bar.value = float(temp_steps)
	temp_bar.queue_redraw()

	if current_phase == GamePhase.RESOLVING and step_oxy_delta > 0:
		oxy_label.text = "O2: %d / %d %% (+%d%%)" % [oxygen_pct, target_oxygen, step_oxy_delta]
		oxy_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.35))
	elif current_phase == GamePhase.GEN_RESULT and last_gen_oxy_delta > 0:
		oxy_label.text = "O2: %d / %d %% (+%d%%)" % [oxygen_pct, target_oxygen, last_gen_oxy_delta]
		oxy_label.add_theme_color_override("font_color", Color.WHITE)
	else:
		oxy_label.text = "Sauerstoff: %d %% / %d %%" % [oxygen_pct, target_oxygen]
		oxy_label.add_theme_color_override("font_color", Color.WHITE)
	oxy_bar.max_value = float(target_oxygen)
	oxy_bar.value = float(oxygen_pct)
	oxy_bar.queue_redraw()

	if current_phase == GamePhase.RESOLVING and step_ocean_delta > 0:
		ocean_label.text = "Ozeane: %d / %d (+%d)" % [oceans_placed, target_oceans, step_ocean_delta]
		ocean_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.35))
	elif current_phase == GamePhase.GEN_RESULT and last_gen_ocean_delta > 0:
		ocean_label.text = "Ozeane: %d / %d (+%d)" % [oceans_placed, target_oceans, last_gen_ocean_delta]
		ocean_label.add_theme_color_override("font_color", Color.WHITE)
	else:
		ocean_label.text = "Ozeane: %d / %d" % [oceans_placed, target_oceans]
		ocean_label.add_theme_color_override("font_color", Color.WHITE)
	ocean_bar.max_value = float(target_oceans)
	ocean_bar.value = float(oceans_placed)
	ocean_bar.queue_redraw()

	for child in milestones_box.get_children():
		child.queue_free()

	var milestone_meta: Dictionary = {
		"gardener": { "title": "Gärtner", "target": "3", "icon": ICON_FOREST, "tint": Color(0.42, 0.92, 0.48) },
		"mayor": { "title": "Bürgermeister", "target": "2", "icon": ICON_CITY, "tint": Color(0.62, 0.88, 1.0) },
		"terraformer": { "title": "Terraformer", "target": "%d" % milestone_tw_target, "icon": ICON_TR, "tint": Color(1.0, 0.72, 0.28) }
	}

	for m_key in ["gardener", "mayor", "terraformer"]:
		var ms: Dictionary = milestones[m_key]
		var m_info: Dictionary = milestone_meta[m_key]
		var winners: Array = ms["winners"]
		var is_claimed: bool = not winners.is_empty()
		var win_col: Color = Color(0.95, 0.78, 0.25)
		if is_claimed:
			win_col = team_states[str(winners[0])]["team"].get("color", win_col)

		var box: PanelContainer = PanelContainer.new()
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = win_col.darkened(0.74) if is_claimed else Color(0.12, 0.11, 0.15, 0.90)
		sb.bg_color.a = 0.92
		sb.border_color = win_col if is_claimed else Color(0.95, 0.78, 0.25, 0.80)
		sb.border_width_left = 4
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.set_corner_radius_all(8)
		sb.content_margin_left = 10.0
		sb.content_margin_right = 10.0
		sb.content_margin_top = 8.0
		sb.content_margin_bottom = 8.0
		box.add_theme_stylebox_override("panel", sb)

		var main_hb: HBoxContainer = HBoxContainer.new()
		main_hb.add_theme_constant_override("separation", 10)

		var icon_badge: PanelContainer = PanelContainer.new()
		icon_badge.custom_minimum_size = Vector2(38, 38)
		icon_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var ib_sb: StyleBoxFlat = StyleBoxFlat.new()
		ib_sb.bg_color = win_col.darkened(0.60) if is_claimed else Color(0.20, 0.16, 0.08, 0.92)
		ib_sb.border_color = Color(win_col.r, win_col.g, win_col.b, 0.75) if is_claimed else Color(0.95, 0.78, 0.25, 0.55)
		ib_sb.set_border_width_all(1)
		ib_sb.set_corner_radius_all(6)
		icon_badge.add_theme_stylebox_override("panel", ib_sb)

		var ib_cc: CenterContainer = CenterContainer.new()
		ib_cc.add_child(_make_icon_rect(m_info["icon"], 26))
		icon_badge.add_child(ib_cc)
		main_hb.add_child(icon_badge)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 3)

		var top_hb: HBoxContainer = HBoxContainer.new()
		top_hb.add_theme_constant_override("separation", 6)

		var title_lbl: Label = Label.new()
		title_lbl.text = str(m_info["title"])
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.add_theme_font_size_override("font_size", 16)
		title_lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.78))
		top_hb.add_child(title_lbl)

		var req_hb: HBoxContainer = HBoxContainer.new()
		req_hb.add_theme_constant_override("separation", 3)
		var req_lbl: Label = Label.new()
		req_lbl.text = str(m_info["target"])
		req_lbl.add_theme_font_size_override("font_size", 15)
		req_lbl.add_theme_color_override("font_color", m_info["tint"])
		req_hb.add_child(req_lbl)
		req_hb.add_child(_make_icon_rect(m_info["icon"], 15))
		top_hb.add_child(req_hb)
		vb.add_child(top_hb)

		var bot_hb: HBoxContainer = HBoxContainer.new()
		bot_hb.add_theme_constant_override("separation", 6)

		var stat_lbl: Label = Label.new()
		stat_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stat_lbl.clip_text = true
		stat_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if not is_claimed:
			stat_lbl.text = "Noch offen"
			stat_lbl.add_theme_font_size_override("font_size", 14)
			stat_lbl.add_theme_color_override("font_color", Color(0.74, 0.82, 0.94))
		else:
			var win_name: String = ", ".join(winners)
			stat_lbl.text = "Gesichert: %s" % win_name
			stat_lbl.add_theme_font_size_override("font_size", 14)
			stat_lbl.add_theme_color_override("font_color", win_col.lightened(0.22))
		bot_hb.add_child(stat_lbl)

		var rew_hb: HBoxContainer = HBoxContainer.new()
		rew_hb.add_theme_constant_override("separation", 2)
		var rew_lbl: Label = Label.new()
		rew_lbl.text = "+%d" % MILESTONE_POINTS
		rew_lbl.add_theme_font_size_override("font_size", 14)
		rew_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
		rew_hb.add_child(rew_lbl)
		rew_hb.add_child(_make_icon_rect(ICON_STAR, 14))
		bot_hb.add_child(rew_hb)
		vb.add_child(bot_hb)

		main_hb.add_child(vb)
		box.add_child(main_hb)
		milestones_box.add_child(box)

func _update_teams_list_ui():
	for child in teams_list.get_children():
		child.queue_free()

	var display_order: Array[String] = _get_gen_turn_order()
	for extra_t in team_order:
		if not (extra_t in display_order):
			display_order.append(extra_t)

	for t_name in display_order:
		var st: Dictionary = team_states[t_name]
		var t_col: Color = st["team"].get("color", Color.WHITE)
		var turn_pos: int = _get_turn_pos_for_team(t_name)
		var is_active_anim: bool = (current_phase == GamePhase.RESOLVING and t_name == active_anim_team)

		var box: PanelContainer = PanelContainer.new()
		box.custom_minimum_size = Vector2(0, TEAM_CARD_HEIGHT)
		box.clip_contents = true
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = Color(0.11, 0.13, 0.22, 0.94) if is_active_anim else Color(0.04, 0.05, 0.08, 0.62)
		sb.border_color = Color(1.0, 0.88, 0.35) if is_active_anim else t_col
		sb.set_border_width_all(4 if is_active_anim else 2)
		sb.set_corner_radius_all(8)
		sb.content_margin_left = 10.0
		sb.content_margin_right = 10.0
		sb.content_margin_top = 8.0
		sb.content_margin_bottom = 8.0
		box.add_theme_stylebox_override("panel", sb)

		if is_deathmatch and not bool(st["in_deathmatch"]):
			box.modulate = Color(0.42, 0.42, 0.46, 0.48)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)

		var row1: HBoxContainer = HBoxContainer.new()
		row1.add_theme_constant_override("separation", 6)

		if turn_pos > 0:
			var ord_lbl: Label = Label.new()
			ord_lbl.text = "#%d" % turn_pos
			ord_lbl.add_theme_font_size_override("font_size", 15)
			ord_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.32) if turn_pos == 1 else Color(0.72, 0.78, 0.90))
			row1.add_child(ord_lbl)

		for p in st["team"].get("players", []):
			var char_name: String = str(p.get("character", "Cedric"))
			var tex = NetworkManager.character_textures.get(char_name)
			if tex == null:
				tex = NetworkManager.character_textures.get("Cedi")
			if tex != null:
				var c_icon: TextureRect = TextureRect.new()
				c_icon.custom_minimum_size = Vector2(24, 24)
				c_icon.texture = tex
				c_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				c_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				c_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				row1.add_child(c_icon)

		var nm: Label = Label.new()
		nm.text = t_name
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.add_theme_color_override("font_color", t_col)
		nm.add_theme_font_size_override("font_size", 17)
		nm.clip_text = true
		row1.add_child(nm)

		var vp_hb: HBoxContainer = HBoxContainer.new()
		vp_hb.add_theme_constant_override("separation", 4)
		var vp_lbl: Label = Label.new()
		vp_lbl.text = "%d" % _get_team_total_vp(t_name)
		vp_lbl.add_theme_color_override("font_color", Color.WHITE)
		vp_lbl.add_theme_font_size_override("font_size", 17)
		vp_hb.add_child(vp_lbl)
		vp_hb.add_child(_make_icon_rect(ICON_STAR, 16))
		row1.add_child(vp_hb)
		vb.add_child(row1)

		var row2: HBoxContainer = HBoxContainer.new()
		row2.add_theme_constant_override("separation", 10)

		var mc_hb: HBoxContainer = HBoxContainer.new()
		mc_hb.add_theme_constant_override("separation", 4)
		mc_hb.add_child(_make_icon_rect(ICON_CREDITS, 17))
		var mc_val_lbl: Label = Label.new()
		mc_val_lbl.text = "%d" % int(st["mc"])
		mc_val_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
		mc_val_lbl.add_theme_font_size_override("font_size", 15)
		mc_hb.add_child(mc_val_lbl)
		row2.add_child(mc_hb)

		var inc_hb: HBoxContainer = HBoxContainer.new()
		inc_hb.add_theme_constant_override("separation", 4)
		inc_hb.add_child(_make_icon_rect(ICON_INCOME, 17))
		var inc_val_lbl: Label = Label.new()
		inc_val_lbl.text = "+%d" % _get_team_production(t_name)
		inc_val_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.32))
		inc_val_lbl.add_theme_font_size_override("font_size", 15)
		inc_hb.add_child(inc_val_lbl)
		row2.add_child(inc_hb)

		var tw_hb: HBoxContainer = HBoxContainer.new()
		tw_hb.add_theme_constant_override("separation", 4)
		tw_hb.add_child(_make_icon_rect(ICON_TR, 17))
		var tw_val_lbl: Label = Label.new()
		tw_val_lbl.text = "%d" % int(st["tw"])
		tw_val_lbl.add_theme_color_override("font_color", Color(0.45, 0.92, 1.0))
		tw_val_lbl.add_theme_font_size_override("font_size", 15)
		tw_hb.add_child(tw_val_lbl)
		row2.add_child(tw_hb)
		vb.add_child(row2)

		var eng_names: Array = st.get("engine_names", [])
		var eng_lbl: Label = Label.new()
		eng_lbl.custom_minimum_size = Vector2(0, 18)
		eng_lbl.clip_text = true
		eng_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		eng_lbl.add_theme_font_size_override("font_size", 13)
		if eng_names.is_empty():
			eng_lbl.add_theme_color_override("font_color", Color(0.55, 0.60, 0.70, 0.72))
			eng_lbl.text = "Engines: Keine"
		else:
			eng_lbl.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
			eng_lbl.text = "Engines: " + ", ".join(eng_names)
		vb.add_child(eng_lbl)

		var play_box: PanelContainer = PanelContainer.new()
		play_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		play_box.clip_contents = true
		var psb: StyleBoxFlat = StyleBoxFlat.new()
		psb.bg_color = Color(0.06, 0.08, 0.14, 0.88)
		psb.set_border_width_all(1)
		psb.set_corner_radius_all(6)
		psb.content_margin_left = 8.0
		psb.content_margin_right = 8.0
		psb.content_margin_top = 5.0
		psb.content_margin_bottom = 5.0

		if is_deathmatch and not bool(st["in_deathmatch"]):
			psb.border_color = Color(0.35, 0.35, 0.42, 0.7)
			play_box.add_theme_stylebox_override("panel", psb)
			var act_lbl: Label = Label.new()
			act_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
			act_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			act_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			act_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			act_lbl.max_lines_visible = 2
			act_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			act_lbl.add_theme_font_size_override("font_size", 14)
			act_lbl.text = "Nicht im Deathmatch"
			act_lbl.add_theme_color_override("font_color", Color(0.65, 0.65, 0.7))
			play_box.add_child(act_lbl)
		elif current_phase == GamePhase.PLANNING:
			var submitted: bool = bool(st["has_submitted"])
			psb.border_color = Color(0.35, 0.85, 0.45, 0.75) if submitted else Color(0.32, 0.40, 0.56, 0.65)
			play_box.add_theme_stylebox_override("panel", psb)
			var act_lbl2: Label = Label.new()
			act_lbl2.size_flags_vertical = Control.SIZE_EXPAND_FILL
			act_lbl2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			act_lbl2.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			act_lbl2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			act_lbl2.max_lines_visible = 2
			act_lbl2.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			act_lbl2.add_theme_font_size_override("font_size", 14)
			if submitted:
				var c_acts: Array = st.get("chosen_actions", [])
				act_lbl2.text = "Eingeloggt (%d Karten)!" % c_acts.size() if c_acts.size() > 1 else "Eingeloggt!"
				act_lbl2.add_theme_color_override("font_color", Color(0.42, 1.0, 0.55))
			else:
				act_lbl2.text = "Plant geheim..."
				act_lbl2.add_theme_color_override("font_color", Color(0.75, 0.82, 0.95))
			play_box.add_child(act_lbl2)
		elif current_phase == GamePhase.RESOLVING and not resolved_teams_this_gen.has(t_name):
			psb.border_color = Color(0.32, 0.40, 0.56, 0.65)
			play_box.add_theme_stylebox_override("panel", psb)
			var wait_lbl: Label = Label.new()
			wait_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
			wait_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			wait_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			wait_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			wait_lbl.max_lines_visible = 2
			wait_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			wait_lbl.add_theme_font_size_override("font_size", 14)
			wait_lbl.text = "Zug #%d wartet..." % maxi(1, turn_pos)
			wait_lbl.add_theme_color_override("font_color", Color(0.75, 0.82, 0.95))
			play_box.add_child(wait_lbl)
		else:
			var plays: Array = st.get("last_plays", [])
			if plays.is_empty():
				var single_lp: Dictionary = st.get("last_play", {})
				if not single_lp.is_empty():
					plays = [single_lp]
			if plays.is_empty():
				psb.border_color = Color(0.32, 0.40, 0.56, 0.65)
				play_box.add_theme_stylebox_override("panel", psb)
				var act_lbl3: Label = Label.new()
				act_lbl3.size_flags_vertical = Control.SIZE_EXPAND_FILL
				act_lbl3.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				act_lbl3.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				act_lbl3.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				act_lbl3.max_lines_visible = 2
				act_lbl3.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				act_lbl3.add_theme_font_size_override("font_size", 14)
				act_lbl3.text = str(st.get("last_summary", ""))
				act_lbl3.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
				play_box.add_child(act_lbl3)
			elif plays.size() == 1:
				var lp: Dictionary = plays[0]
				var c_kind: String = str(lp.get("card_kind", "event"))
				var tag_col: Color = _tag_color_for_kind(c_kind)
				psb.border_color = tag_col
				play_box.add_theme_stylebox_override("panel", psb)

				var c_def: Dictionary = _find_card_def_by_id(str(lp.get("card_id", "")))
				if c_def.is_empty():
					c_def = { "id": str(lp.get("card_id", "")), "kind": c_kind }

				var lp_cid: String = str(lp.get("card_id", ""))
				var lp_art: Texture2D = _get_card_art_texture(lp_cid)
				var outer_hb: HBoxContainer = HBoxContainer.new()
				outer_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				outer_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
				outer_hb.add_theme_constant_override("separation", 10)

				if lp_art != null:
					var mini_frame: PanelContainer = PanelContainer.new()
					mini_frame.custom_minimum_size = Vector2(66, 44)
					mini_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
					mini_frame.clip_contents = true
					var msb: StyleBoxFlat = StyleBoxFlat.new()
					msb.bg_color = Color(0.03, 0.04, 0.08, 1.0)
					msb.border_color = tag_col
					msb.set_border_width_all(1)
					msb.set_corner_radius_all(4)
					msb.content_margin_left = 0.0
					msb.content_margin_right = 0.0
					msb.content_margin_top = 0.0
					msb.content_margin_bottom = 0.0
					mini_frame.add_theme_stylebox_override("panel", msb)
					var mini_tr: TextureRect = TextureRect.new()
					mini_tr.custom_minimum_size = Vector2(64, 42)
					mini_tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					mini_tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
					mini_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					mini_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
					mini_tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					mini_tr.texture = lp_art
					mini_frame.add_child(mini_tr)
					outer_hb.add_child(mini_frame)

				var pvb: VBoxContainer = VBoxContainer.new()
				pvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				pvb.size_flags_vertical = Control.SIZE_EXPAND_FILL
				pvb.alignment = BoxContainer.ALIGNMENT_CENTER
				pvb.add_theme_constant_override("separation", 4)

				var phb: HBoxContainer = HBoxContainer.new()
				phb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				phb.add_theme_constant_override("separation", 6)

				phb.add_child(_make_icon_rect(_get_card_kind_icon(c_def), 16))

				var cname_lbl: Label = Label.new()
				cname_lbl.text = str(lp.get("card_name", ""))
				cname_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				cname_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				cname_lbl.clip_text = true
				cname_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				cname_lbl.add_theme_font_size_override("font_size", 14)
				cname_lbl.add_theme_color_override("font_color", Color.WHITE)
				phb.add_child(cname_lbl)

				var c_cost: int = int(lp.get("card_cost", 0))
				if c_cost > 0:
					var cost_hb1: HBoxContainer = HBoxContainer.new()
					cost_hb1.size_flags_vertical = Control.SIZE_SHRINK_CENTER
					cost_hb1.add_theme_constant_override("separation", 2)
					var r_lbl: Label = Label.new()
					r_lbl.text = "%d" % c_cost
					r_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
					r_lbl.add_theme_font_size_override("font_size", 12)
					r_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
					cost_hb1.add_child(r_lbl)
					cost_hb1.add_child(_make_icon_rect(ICON_CREDITS, 13))
					phb.add_child(cost_hb1)
				pvb.add_child(phb)

				var status_str: String = str(lp.get("status", ""))
				var is_warn_status: bool = (status_str == "Konflikt verloren" or status_str == "Feld belegt" or status_str == "Ozeane voll")
				if not is_warn_status and not str(c_def.get("id", "")).is_empty():
					pvb.add_child(_build_card_effect_chips(c_def, 13, 11))
				else:
					var gains_arr: Array = lp.get("gains", [])
					if not gains_arr.is_empty():
						var gains_lbl: Label = Label.new()
						var prefix: String = "%s: " % status_str if is_warn_status else ""
						gains_lbl.text = prefix + ", ".join(gains_arr)
						gains_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
						gains_lbl.max_lines_visible = 2
						gains_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
						gains_lbl.add_theme_font_size_override("font_size", 12)
						gains_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.35) if is_warn_status else Color(0.52, 1.0, 0.62))
						pvb.add_child(gains_lbl)

				outer_hb.add_child(pvb)
				play_box.add_child(outer_hb)
			elif plays.size() == 2:
				var last_kind: String = str(plays[plays.size() - 1].get("card_kind", "event"))
				psb.border_color = _tag_color_for_kind(last_kind)
				play_box.add_theme_stylebox_override("panel", psb)

				var pvb2: VBoxContainer = VBoxContainer.new()
				pvb2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				pvb2.size_flags_vertical = Control.SIZE_EXPAND_FILL
				pvb2.alignment = BoxContainer.ALIGNMENT_CENTER
				pvb2.add_theme_constant_override("separation", 2)

				for p_item in plays:
					var m_kind: String = str(p_item.get("card_kind", "event"))
					var m_tag_col: Color = _tag_color_for_kind(m_kind)
					var m_cost: int = int(p_item.get("card_cost", 0))
					var m_def: Dictionary = _find_card_def_by_id(str(p_item.get("card_id", "")))
					if m_def.is_empty():
						m_def = { "id": str(p_item.get("card_id", "")), "kind": m_kind }

					var hdr_hb: HBoxContainer = HBoxContainer.new()
					hdr_hb.add_theme_constant_override("separation", 4)
					hdr_hb.add_child(_make_icon_rect(_get_card_kind_icon(m_def), 14))
					var hdr_lbl: Label = Label.new()
					hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					hdr_lbl.clip_text = true
					hdr_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
					hdr_lbl.add_theme_font_size_override("font_size", 12)
					hdr_lbl.add_theme_color_override("font_color", Color.WHITE)
					hdr_lbl.text = str(p_item.get("card_name", ""))
					hdr_hb.add_child(hdr_lbl)
					if m_cost > 0:
						var mc_l: Label = Label.new()
						mc_l.text = "%d" % m_cost
						mc_l.add_theme_font_size_override("font_size", 11)
						mc_l.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
						hdr_hb.add_child(mc_l)
						hdr_hb.add_child(_make_icon_rect(ICON_CREDITS, 12))
					pvb2.add_child(hdr_hb)

					var mg_arr: Array = p_item.get("gains", [])
					var mg_lbl: Label = Label.new()
					mg_lbl.clip_text = true
					mg_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
					mg_lbl.add_theme_font_size_override("font_size", 11)
					var m_stat: String = str(p_item.get("status", ""))
					var m_warn: bool = (m_stat == "Konflikt verloren" or m_stat == "Feld belegt" or m_stat == "Ozeane voll")
					mg_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.35) if m_warn else m_tag_col.lerp(Color(0.55, 1.0, 0.65), 0.55))
					mg_lbl.text = ", ".join(mg_arr)
					pvb2.add_child(mg_lbl)

				play_box.add_child(pvb2)
			else:
				var last_kind3: String = str(plays[plays.size() - 1].get("card_kind", "event"))
				psb.border_color = _tag_color_for_kind(last_kind3)
				play_box.add_theme_stylebox_override("panel", psb)

				var pvb3: VBoxContainer = VBoxContainer.new()
				pvb3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				pvb3.size_flags_vertical = Control.SIZE_EXPAND_FILL
				pvb3.alignment = BoxContainer.ALIGNMENT_CENTER
				pvb3.add_theme_constant_override("separation", 1)

				for p_item3 in plays:
					var m3_def: Dictionary = _find_card_def_by_id(str(p_item3.get("card_id", "")))
					if m3_def.is_empty():
						m3_def = { "id": str(p_item3.get("card_id", "")), "kind": str(p_item3.get("card_kind", "event")) }
					var hb3: HBoxContainer = HBoxContainer.new()
					hb3.add_theme_constant_override("separation", 4)
					hb3.add_child(_make_icon_rect(_get_card_kind_icon(m3_def), 12))
					var c_lbl3: Label = Label.new()
					c_lbl3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					c_lbl3.clip_text = true
					c_lbl3.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
					c_lbl3.add_theme_font_size_override("font_size", 11)
					var stat3: String = str(p_item3.get("status", ""))
					var warn3: bool = (stat3 == "Konflikt verloren" or stat3 == "Feld belegt" or stat3 == "Ozeane voll")
					c_lbl3.add_theme_color_override("font_color", Color(1.0, 0.78, 0.35) if warn3 else Color(0.82, 0.96, 1.0))
					var g3: String = ", ".join(p_item3.get("gains", []))
					c_lbl3.text = "%s: %s" % [str(p_item3.get("card_name", "")), g3]
					hb3.add_child(c_lbl3)
					pvb3.add_child(hb3)

				play_box.add_child(pvb3)
		vb.add_child(play_box)

		box.add_child(vb)
		teams_list.add_child(box)

func _update_bottom_bar_ui():
	if current_phase == GamePhase.PLANNING:
		var order_now: Array[String] = _get_gen_turn_order()
		var start_name: String = order_now[0] if not order_now.is_empty() else ""
		status_label.text = "Zug #1 beginnt: %s! Alle wählen geheim (4 Handkarten, Sparen oder Neue Hand)." % start_name
		btn_continue.text = "AUFLÖSEN"
		btn_continue.visible = true
	elif current_phase == GamePhase.RESOLVING:
		btn_continue.text = "ÜBERSPRINGEN"
		btn_continue.visible = true
	else:
		if _are_all_tracks_full() or is_deathmatch:
			var leaders: Array[String] = _get_leading_team_names()
			btn_continue.text = "DEATHMATCH" if leaders.size() > 1 else "SIEGEREHRUNG"
		else:
			btn_continue.text = "NÄCHSTE GENERATION"
		btn_continue.visible = true

func _px_hash(x: int, y: int, seed_v: int) -> int:
	var n: int = x * 374761393 + y * 668265263 + seed_v * 1442695041
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return n & 255

func _build_hex_tile_textures():
	hex_tile_textures.clear()
	var sz: int = 48
	var keys: Array[String] = [
		"land", "ocean_slot", "bonus_mc", "bonus_income", "bonus_temp",
		"bonus_vp", "ocean", "forest", "city", "special"
	]
	for k_idx in range(keys.size()):
		var tkey: String = keys[k_idx]
		var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		var seed_v: int = (k_idx + 1) * 97
		for y in range(sz):
			for x in range(sz):
				var h: int = _px_hash(x, y, seed_v)
				var h2: int = _px_hash(x >> 1, y >> 1, seed_v + 31)
				var col: Color = Color(0.45, 0.20, 0.12, 1.0)

				if tkey == "land":
					col = Color(0.45, 0.20, 0.12, 1.0)
					var ripple: float = sin(float(y) * 0.42 + float(x) * 0.14)
					if ripple > 0.50:
						col = col.lightened(0.04)
					elif ripple < -0.55:
						col = col.darkened(0.05)
					if (x + y) % 2 == 0 and h < 70:
						col = col.darkened(0.05)
					elif h > 228:
						col = col.lightened(0.06)
					var d1: float = Vector2(float(x - 16), float(y - 16)).length()
					if d1 < 4.2:
						col = col.darkened(0.14)
					elif d1 < 5.2 and (x + y) > 32:
						col = col.lightened(0.07)

				elif tkey == "ocean_slot":
					col = Color(0.09, 0.21, 0.37, 1.0)
					var rad_dist: float = Vector2(float(x - 24), float(y - 24)).length()
					if int(rad_dist) % 8 == 0:
						col = col.lightened(0.06)
					elif h < 75:
						col = col.darkened(0.06)

				elif tkey == "bonus_mc":
					col = Color(0.49, 0.26, 0.13, 1.0)
					if h2 < 75:
						col = col.darkened(0.06)
					elif h2 > 205:
						col = col.lightened(0.06)

				elif tkey == "bonus_income":
					col = Color(0.46, 0.31, 0.14, 1.0)
					if y % 8 == 0:
						col = col.darkened(0.06)
					elif h2 > 195:
						col = col.lightened(0.05)

				elif tkey == "bonus_temp":
					col = Color(0.46, 0.18, 0.13, 1.0)
					if h2 < 80:
						col = col.darkened(0.07)
					elif h2 > 205:
						col = col.lightened(0.07)

				elif tkey == "bonus_vp":
					col = Color(0.35, 0.21, 0.44, 1.0)
					if h2 < 80:
						col = col.darkened(0.06)
					elif h2 > 200:
						col = col.lightened(0.06)

				elif tkey == "ocean":
					col = Color(0.08, 0.38, 0.72, 1.0)
					var w_band: float = sin(float(y) * 0.50 + float(x) * 0.16)
					if w_band > 0.60:
						col = col.lightened(0.07)
					elif w_band < -0.55:
						col = col.darkened(0.07)

				elif tkey == "forest":
					col = Color(0.11, 0.40, 0.18, 1.0)
					if h2 > 180:
						col = col.lightened(0.06)
					elif h2 < 65:
						col = col.darkened(0.06)

				elif tkey == "city":
					col = Color(0.20, 0.26, 0.36, 1.0)
					if x % 12 == 0 or y % 12 == 0:
						col = col.darkened(0.07)
					elif h2 > 205:
						col = col.lightened(0.05)

				elif tkey == "special":
					col = Color(0.20, 0.19, 0.27, 1.0)
					if x % 12 == 0 or y % 12 == 0:
						col = col.darkened(0.06)
					elif h2 > 205:
						col = col.lightened(0.04)

				img.set_pixel(x, y, col)
		hex_tile_textures[tkey] = ImageTexture.create_from_image(img)
	_build_mars_backdrop_textures()

func _build_mars_backdrop_textures():
	# 1. Deep-Space-Pixel-Art-Hintergrund (192x144) mit Nebel, Sternen und Phobos
	var sw: int = 192
	var sh: int = 144
	var s_img: Image = Image.create(sw, sh, false, Image.FORMAT_RGBA8)
	for sy in range(sh):
		var vy: float = float(sy) / float(sh - 1)
		for sx in range(sw):
			var vx: float = float(sx) / float(sw - 1)
			var base_col: Color = Color(0.03, 0.04, 0.09, 1.0).lerp(Color(0.06, 0.08, 0.16, 1.0), vy * 0.85)
			var wisp_warm: float = sin(vx * 5.2 + vy * 3.1) * cos(vx * 2.4 - vy * 4.3)
			var wisp_cool: float = cos(vx * 4.6 - vy * 2.8) * sin(vx * 3.0 + vy * 5.0)
			if wisp_warm > 0.34 and (sx + sy) % 2 == 0:
				base_col = base_col.lerp(Color(0.24, 0.10, 0.08, 1.0), (wisp_warm - 0.34) * 0.42)
			elif wisp_cool > 0.36 and (sx + sy) % 2 == 1:
				base_col = base_col.lerp(Color(0.08, 0.17, 0.30, 1.0), (wisp_cool - 0.36) * 0.48)
			var sh1: int = _px_hash(sx, sy, 701)
			if sh1 == 254:
				base_col = Color(0.95, 0.96, 1.0, 1.0)
			elif sh1 == 253:
				base_col = Color(0.70, 0.84, 1.0, 1.0)
			elif sh1 == 252:
				base_col = Color(1.0, 0.86, 0.62, 1.0)
			elif sh1 >= 249:
				base_col = Color(0.46, 0.54, 0.72, 1.0)
			s_img.set_pixel(sx, sy, base_col)

	# Kreuzförmige Funkelsterne
	var twinkles: Array[Vector2i] = [
		Vector2i(14, 58), Vector2i(172, 22), Vector2i(168, 118),
		Vector2i(28, 122), Vector2i(156, 68), Vector2i(42, 12)
	]
	for tw in twinkles:
		if tw.x > 1 and tw.x < sw - 2 and tw.y > 1 and tw.y < sh - 2:
			s_img.set_pixel(tw.x, tw.y, Color(1.0, 0.98, 0.90, 1.0))
			s_img.set_pixel(tw.x - 1, tw.y, Color(0.72, 0.84, 1.0, 1.0))
			s_img.set_pixel(tw.x + 1, tw.y, Color(0.72, 0.84, 1.0, 1.0))
			s_img.set_pixel(tw.x, tw.y - 1, Color(0.72, 0.84, 1.0, 1.0))
			s_img.set_pixel(tw.x, tw.y + 1, Color(0.72, 0.84, 1.0, 1.0))

	# Kleiner Marsmond Phobos oben links
	var mx: float = 20.0
	var my: float = 22.0
	var mr: float = 6.4
	for py in range(14, 31):
		for px in range(12, 29):
			var dx: float = float(px) - mx
			var dy: float = float(py) - my
			var d: float = sqrt(dx * dx + dy * dy)
			if d <= mr:
				var mcol: Color = Color(0.56, 0.50, 0.46, 1.0)
				if dx + dy < -2.0:
					mcol = Color(0.74, 0.68, 0.62, 1.0)
				elif dx + dy > 2.8:
					mcol = Color(0.30, 0.25, 0.24, 1.0)
				var mc1: float = Vector2(float(px) - 18.0, float(py) - 21.0).length()
				if mc1 < 1.8:
					mcol = mcol.darkened(0.24)
				if d > mr - 1.0:
					mcol = mcol.darkened(0.22)
				s_img.set_pixel(px, py, mcol)

	mars_space_texture = ImageTexture.create_from_image(s_img)

	# 2. Texturierte Mars-Oberfläche (160x160, kreismaskiert) für den Rand um die 37 Hex-Felder
	var pw: int = 160
	var pc: float = 79.5
	var pr: float = 78.5
	var p_img: Image = Image.create(pw, pw, false, Image.FORMAT_RGBA8)

	# Krater vor allem auf dem sichtbaren äußeren Planetenring (0.76..0.93)
	var craters: Array[Dictionary] = [
		{ "x": -0.76, "y": -0.34, "r": 0.10 },
		{ "x": -0.82, "y": 0.22, "r": 0.08 },
		{ "x": -0.58, "y": 0.64, "r": 0.11 },
		{ "x": -0.18, "y": 0.84, "r": 0.07 },
		{ "x": 0.34, "y": 0.78, "r": 0.10 },
		{ "x": 0.74, "y": 0.44, "r": 0.09 },
		{ "x": 0.84, "y": -0.12, "r": 0.10 },
		{ "x": 0.68, "y": -0.52, "r": 0.08 },
		{ "x": -0.46, "y": -0.68, "r": 0.07 },
		{ "x": 0.14, "y": -0.80, "r": 0.06 }
	]

	for y in range(pw):
		for x in range(pw):
			var nx: float = (float(x) - pc) / pr
			var ny: float = (float(y) - pc) / pr
			var dist: float = sqrt(nx * nx + ny * ny)
			if dist > 1.0:
				p_img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
				continue

			var h: int = _px_hash(x, y, 313)
			var h2: int = _px_hash(x >> 1, y >> 1, 521)
			var col: Color = Color(0.31, 0.12, 0.07, 1.0)

			# Windgeprägte Mars-Dünen und Basalt-Canyons
			var band: float = sin(ny * 14.0 + sin(nx * 5.0) * 1.4) * 0.5 + 0.5
			var canyon: float = cos((nx * 6.5 - ny * 4.2) + sin(ny * 8.0) * 0.7)
			if band > 0.68:
				col = col.lightened(0.10)
			elif band < 0.28:
				col = col.darkened(0.12)
			if canyon > 0.72:
				col = col.darkened(0.18)
			elif h2 > 208:
				col = col.lightened(0.08)
			elif h2 < 52:
				col = col.darkened(0.10)
			if (x + y) % 2 == 0 and h < 64:
				col = col.darkened(0.06)
			elif h > 236:
				col = col.lightened(0.07)

			# Krater mit Schattenbecken und hellem Rand
			for cr in craters:
				var cx_n: float = float(cr["x"])
				var cy_n: float = float(cr["y"])
				var cr_r: float = float(cr["r"])
				var cdx: float = nx - cx_n
				var cdy: float = ny - cy_n
				var cd: float = sqrt(cdx * cdx + cdy * cdy)
				if cd < cr_r * 0.78:
					col = col.darkened(0.28)
					if cdx + cdy < -cr_r * 0.15:
						col = col.darkened(0.12)
				elif cd < cr_r:
					if cdx + cdy > 0.0:
						col = col.lightened(0.20)
					else:
						col = col.darkened(0.18)

			# Nördliche Polarkappe und südlicher Frostsaum
			var north_wave: float = sin(nx * 10.0) * 0.035 + cos(nx * 21.0) * 0.015
			if ny < -0.77 + north_wave:
				var ice_col: Color = Color(0.84, 0.93, 1.0, 1.0)
				if ny > -0.82 + north_wave or h2 < 90:
					ice_col = Color(0.56, 0.72, 0.86, 1.0)
				col = ice_col
			elif ny > 0.90 + sin(nx * 12.0) * 0.025 and h2 > 110:
				col = Color(0.72, 0.82, 0.92, 1.0)

			# Sphärische 3D-Beleuchtung von oben links und Limb-Darkening
			var light_val: float = (-nx * 0.55 - ny * 0.55)
			if light_val > 0.25:
				col = col.lightened(clampf((light_val - 0.25) * 0.24, 0.0, 0.18))
			elif light_val < -0.15:
				col = col.darkened(clampf((-light_val - 0.15) * 0.36, 0.0, 0.34))
			if dist > 0.86:
				col = col.darkened(clampf((dist - 0.86) / 0.14 * 0.42, 0.0, 0.42))

			p_img.set_pixel(x, y, col)

	mars_planet_texture = ImageTexture.create_from_image(p_img)

func _draw_empty_hex_accents(pos: Vector2, hex_r: float, h: Dictionary):
	var hid_int: int = int(h.get("id", 1))
	var b_type: String = str(h.get("bonus_type", ""))
	if bool(h.get("is_ocean_slot", false)):
		board_canvas.draw_arc(pos, hex_r * 0.52, 0.2, PI - 0.2, 12, Color(0.28, 0.62, 0.95, 0.28), 1.5)
		return
	if b_type.is_empty():
		var ox: float = float((hid_int * 7) % 13 - 6)
		var oy: float = float((hid_int * 11) % 11 - 5)
		var c_pos: Vector2 = pos + Vector2(ox, oy)
		var c_rad: float = hex_r * 0.20
		board_canvas.draw_circle(c_pos, c_rad, Color(0.26, 0.10, 0.06, 0.26))
		board_canvas.draw_arc(c_pos, c_rad, 0.1, 2.8, 10, Color(0.68, 0.38, 0.22, 0.28), 1.2)
		var r_pos: Vector2 = pos - Vector2(ox * 0.9, oy * 0.8)
		board_canvas.draw_rect(Rect2(r_pos.x - 2.5, r_pos.y - 1.5, 5.0, 2.5), Color(0.62, 0.32, 0.18, 0.25))

func _draw_special_tile_art(pos: Vector2, hex_r: float, card_id: String):
	var s: float = hex_r / 42.0
	if card_id == "eco_research":
		# Forschungsstation: Solarflügel, Observatoriums-Kuppel und Radar
		board_canvas.draw_rect(Rect2(pos.x - 15.0 * s, pos.y - 6.0 * s, 30.0 * s, 16.0 * s), Color(0.13, 0.16, 0.25))
		board_canvas.draw_rect(Rect2(pos.x - 20.0 * s, pos.y - 2.0 * s, 6.0 * s, 9.0 * s), Color(0.14, 0.44, 0.78))
		board_canvas.draw_rect(Rect2(pos.x + 14.0 * s, pos.y - 2.0 * s, 6.0 * s, 9.0 * s), Color(0.14, 0.44, 0.78))
		board_canvas.draw_rect(Rect2(pos.x - 20.0 * s, pos.y - 2.0 * s, 6.0 * s, 9.0 * s), Color(0.45, 0.88, 1.0), false, 1.2)
		board_canvas.draw_rect(Rect2(pos.x + 14.0 * s, pos.y - 2.0 * s, 6.0 * s, 9.0 * s), Color(0.45, 0.88, 1.0), false, 1.2)
		var dome_c: Vector2 = pos + Vector2(-2.0 * s, 1.0 * s)
		board_canvas.draw_circle(dome_c, 10.0 * s, Color(0.85, 0.90, 0.96))
		board_canvas.draw_arc(dome_c, 10.0 * s, 0.0, PI, 14, Color(0.42, 0.50, 0.64), 2.0)
		board_canvas.draw_line(dome_c + Vector2(-4.0 * s, -5.0 * s), dome_c + Vector2(5.0 * s, -1.0 * s), Color(0.32, 0.92, 1.0), 2.4)
		var dish_c: Vector2 = pos + Vector2(10.0 * s, -9.0 * s)
		board_canvas.draw_line(pos + Vector2(6.0 * s, -2.0 * s), dish_c, Color(0.75, 0.82, 0.92), 1.8)
		board_canvas.draw_arc(dish_c, 5.5 * s, PI * 0.65, PI * 1.65, 10, Color(0.95, 0.98, 1.0), 2.2)
		board_canvas.draw_arc(dish_c + Vector2(2.0 * s, -2.0 * s), 8.5 * s, -PI * 0.45, PI * 0.05, 8, Color(0.42, 0.90, 1.0, 0.78), 1.4)
	elif card_id == "eco_industry":
		# Industrie-Komplex: Fabrikhalle, Silo, Zwillingsschornsteine & Hochofen
		board_canvas.draw_rect(Rect2(pos.x - 16.0 * s, pos.y + 4.0 * s, 32.0 * s, 8.0 * s), Color(0.18, 0.18, 0.22))
		board_canvas.draw_rect(Rect2(pos.x + 2.0 * s, pos.y - 16.0 * s, 3.8 * s, 17.0 * s), Color(0.46, 0.45, 0.52))
		board_canvas.draw_rect(Rect2(pos.x + 8.5 * s, pos.y - 14.0 * s, 3.8 * s, 15.0 * s), Color(0.42, 0.41, 0.48))
		board_canvas.draw_rect(Rect2(pos.x + 2.0 * s, pos.y - 13.0 * s, 3.8 * s, 2.2 * s), Color(0.96, 0.52, 0.20))
		board_canvas.draw_rect(Rect2(pos.x + 8.5 * s, pos.y - 11.0 * s, 3.8 * s, 2.2 * s), Color(0.96, 0.52, 0.20))
		board_canvas.draw_circle(pos + Vector2(5.0 * s, -19.5 * s), 2.6 * s, Color(0.84, 0.88, 0.94, 0.52))
		board_canvas.draw_circle(pos + Vector2(11.5 * s, -17.5 * s), 2.4 * s, Color(0.84, 0.88, 0.94, 0.45))
		board_canvas.draw_rect(Rect2(pos.x - 15.0 * s, pos.y - 7.0 * s, 8.0 * s, 15.0 * s), Color(0.62, 0.68, 0.76))
		board_canvas.draw_arc(pos + Vector2(-11.0 * s, -7.0 * s), 4.0 * s, PI, TAU, 10, Color(0.82, 0.88, 0.96), 2.0)
		var hall: PackedVector2Array = PackedVector2Array([
			pos + Vector2(-7.0 * s, -2.0 * s),
			pos + Vector2(1.0 * s, -8.0 * s),
			pos + Vector2(1.0 * s, -3.0 * s),
			pos + Vector2(14.0 * s, -3.0 * s),
			pos + Vector2(14.0 * s, 8.0 * s),
			pos + Vector2(-7.0 * s, 8.0 * s)
		])
		board_canvas.draw_colored_polygon(hall, Color(0.32, 0.36, 0.44))
		board_canvas.draw_polyline(PackedVector2Array([hall[0], hall[1], hall[2], hall[3], hall[4], hall[5], hall[0]]), Color(0.12, 0.14, 0.18), 1.4)
		board_canvas.draw_rect(Rect2(pos.x - 3.5 * s, pos.y + 1.0 * s, 4.5 * s, 4.5 * s), Color(1.0, 0.68, 0.18))
		board_canvas.draw_rect(Rect2(pos.x + 3.5 * s, pos.y + 1.0 * s, 4.5 * s, 4.5 * s), Color(1.0, 0.86, 0.35))
	elif card_id == "evt_nuke":
		# Kernkraft-Testfeld: Dunkler Krater, Warnring & Strahlen-Symbol
		board_canvas.draw_circle(pos, 15.5 * s, Color(0.12, 0.11, 0.14, 0.94))
		board_canvas.draw_arc(pos, 15.5 * s, 0.0, TAU, 24, Color(0.98, 0.66, 0.16, 0.95), 2.4)
		board_canvas.draw_circle(pos, 12.2 * s, Color(0.95, 0.72, 0.12, 0.94))
		var blade_angles: Array[float] = [-PI * 0.5, PI / 6.0, 5.0 * PI / 6.0]
		for ang_b in blade_angles:
			var a1: float = ang_b - PI / 6.0
			var a2: float = ang_b + PI / 6.0
			var wedge: PackedVector2Array = PackedVector2Array([
				pos + Vector2(cos(a1), sin(a1)) * (3.2 * s),
				pos + Vector2(cos(a1), sin(a1)) * (10.8 * s),
				pos + Vector2(cos(ang_b), sin(ang_b)) * (11.2 * s),
				pos + Vector2(cos(a2), sin(a2)) * (10.8 * s),
				pos + Vector2(cos(a2), sin(a2)) * (3.2 * s)
			])
			board_canvas.draw_colored_polygon(wedge, Color(0.08, 0.08, 0.10))
		board_canvas.draw_circle(pos, 2.6 * s, Color(0.08, 0.08, 0.10))
	else:
		board_canvas.draw_circle(pos, 11.0 * s, Color(1.0, 0.76, 0.25, 0.92))
		board_canvas.draw_circle(pos, 6.0 * s, Color(0.18, 0.14, 0.28))
		board_canvas.draw_arc(pos, 14.0 * s, 0.0, TAU, 20, Color(0.52, 0.92, 1.0, 0.95), 2.2)

func _draw_hex_bonus_chip(font: Font, center_pos: Vector2, text_str: String, icon_tex: Texture2D, text_col: Color, icon_sz: float, font_sz: int):
	var tw: float = font.get_string_size(text_str, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz).x
	var gap: float = 3.0
	var total_w: float = tw + gap + icon_sz
	var start_x: float = center_pos.x - total_w * 0.5
	var text_pos: Vector2 = Vector2(start_x, center_pos.y + float(font_sz) * 0.35)
	board_canvas.draw_string_outline(font, text_pos, text_str, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, 5, Color(0.02, 0.02, 0.04, 1.0))
	board_canvas.draw_string(font, text_pos, text_str, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, text_col)
	var icon_pos: Vector2 = Vector2(start_x + tw + gap, center_pos.y - icon_sz * 0.5)
	board_canvas.draw_texture_rect(icon_tex, Rect2(icon_pos + Vector2(1.0, 1.0), Vector2(icon_sz, icon_sz)), false, Color(0.02, 0.02, 0.04, 0.85))
	board_canvas.draw_texture_rect(icon_tex, Rect2(icon_pos, Vector2(icon_sz, icon_sz)), false, Color.WHITE)

func _on_board_canvas_draw():
	if not board_canvas:
		return
	var sz: Vector2 = board_canvas.size
	if sz.x < 80.0 or sz.y < 80.0:
		return

	var center: Vector2 = sz * 0.5
	var max_dim: float = minf(sz.x, sz.y)
	var hex_r: float = clampf(max_dim / 12.6, 26.0, 52.0)

	# Deep-Space-Hintergrund unskaliert über das gesamte Mars-Feld zeichnen
	board_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if mars_space_texture != null:
		board_canvas.draw_texture_rect(mars_space_texture, Rect2(Vector2.ZERO, sz), false)

	# Kurzer sanfter Kamera-Zoom auf das platzierte Hex-Feld während EFFECT_PLAY
	var cam_scale: float = 1.0
	var cam_focus: Vector2 = center
	if current_phase == GamePhase.RESOLVING and resolve_sub_phase == ResolveSubPhase.EFFECT_PLAY and not active_anim_step.is_empty():
		var z_built: bool = bool(active_anim_step.get("built_tile", false))
		var z_blocked: bool = bool(active_anim_step.get("conflict_lost", false))
		var z_hid: int = int(active_anim_step.get("hex_id", 0))
		if (z_built or z_blocked) and z_hid >= 1 and z_hid <= hexes.size():
			var z_t: float = clampf(anim_elapsed / maxf(current_step_duration, 0.1), 0.0, 1.0)
			var zoom_w: float = 1.0
			if z_t < 0.24:
				var p_in: float = z_t / 0.24
				zoom_w = p_in * p_in * (3.0 - 2.0 * p_in)
			elif z_t > 0.72:
				var p_out: float = (z_t - 0.72) / 0.28
				zoom_w = 1.0 - (p_out * p_out * (3.0 - 2.0 * p_out))
			var zh: Dictionary = hexes[z_hid - 1]
			var zq: float = float(zh["q"])
			var zr: float = float(zh["r"])
			var z_target: Vector2 = center + Vector2(
				hex_r * sqrt(3.0) * (zq + zr * 0.5),
				hex_r * 1.5 * zr
			)
			cam_scale = lerpf(1.0, 1.68, zoom_w)
			cam_focus = center.lerp(z_target, zoom_w)
			board_canvas.draw_set_transform(center - cam_focus * cam_scale, 0.0, Vector2(cam_scale, cam_scale))

	# Fortschritt für dynamische Mars-Atmosphäre
	var total_target: float = float(target_temp_steps + target_oxygen + target_oceans)
	var progress: float = 0.0
	if total_target > 0.0:
		progress = clampf(float(temp_steps + oxygen_pct + oceans_placed) / total_target, 0.0, 1.0)

	# Planet-Scheibe mit dynamischer Atmosphäre (rot -> himmelblau) & texturierter Oberfläche
	var planet_r: float = hex_r * 6.62
	var atmo_col: Color = Color(0.95, 0.42, 0.22, 0.18).lerp(Color(0.28, 0.68, 1.0, 0.28), progress)
	var rim_col: Color = Color(0.92, 0.48, 0.24, 0.78).lerp(Color(0.45, 0.82, 1.0, 0.92), progress)
	var surf_col: Color = Color(0.22, 0.08, 0.05, 0.96).lerp(Color(0.14, 0.13, 0.18, 0.96), progress * 0.45)

	board_canvas.draw_circle(center, planet_r + 18.0, atmo_col)
	board_canvas.draw_circle(center, planet_r + 7.0, Color(atmo_col.r, atmo_col.g, atmo_col.b, atmo_col.a * 1.35))
	if mars_planet_texture != null:
		var planet_rect: Rect2 = Rect2(center - Vector2(planet_r, planet_r), Vector2(planet_r * 2.0, planet_r * 2.0))
		var planet_mod: Color = Color.WHITE.lerp(Color(0.86, 0.94, 1.0, 1.0), progress * 0.24)
		board_canvas.draw_texture_rect(mars_planet_texture, planet_rect, false, planet_mod)
	else:
		board_canvas.draw_circle(center, planet_r, surf_col)
	# Subtile Polarkappen-Schimmer oben
	board_canvas.draw_circle(center + Vector2(0.0, -planet_r * 0.76), planet_r * 0.26, Color(0.86, 0.94, 1.0, 0.08 + progress * 0.12))
	board_canvas.draw_arc(center, planet_r, 0.0, TAU, 84, rim_col, 3.2, true)

	var font: Font = board_canvas.get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font

	var white_cols: PackedColorArray = PackedColorArray([
		Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE
	])

	for h in hexes:
		var q: float = float(h["q"])
		var r: float = float(h["r"])
		var pos: Vector2 = center + Vector2(
			hex_r * sqrt(3.0) * (q + r * 0.5),
			hex_r * 1.5 * r
		)

		var shadow_poly: PackedVector2Array = PackedVector2Array()
		var poly: PackedVector2Array = PackedVector2Array()
		var inner_poly: PackedVector2Array = PackedVector2Array()
		var hex_uvs: PackedVector2Array = PackedVector2Array()
		for k in range(6):
			var ang: float = deg_to_rad(60.0 * float(k) - 30.0)
			var dir_v: Vector2 = Vector2(cos(ang), sin(ang))
			shadow_poly.append(pos + Vector2(0.0, 3.0) + dir_v * (hex_r - 1.5))
			poly.append(pos + dir_v * (hex_r - 2.0))
			inner_poly.append(pos + dir_v * (hex_r - 6.0))
			hex_uvs.append(Vector2(0.5, 0.5) + dir_v * 0.48)

		board_canvas.draw_colored_polygon(shadow_poly, Color(0.02, 0.02, 0.04, 0.55))

		var ttype: String = str(h["tile_type"])
		var own: String = str(h["owner"])
		var owner_col: Color = Color(0.88, 0.72, 0.28)
		if not own.is_empty() and team_states.has(own):
			owner_col = team_states[own]["team"].get("color", owner_col)

		var adj_oc: int = _count_adjacent_oceans(int(h["q"]), int(h["r"]))
		var fill_col: Color = Color(0.45, 0.20, 0.12, 0.96)
		var border_col: Color = Color(0.75, 0.38, 0.22, 0.85)
		var border_w: float = 2.0
		var tex_key: String = "land"

		if ttype == "empty":
			if bool(h["is_ocean_slot"]):
				fill_col = Color(0.09, 0.21, 0.37, 0.96)
				border_col = Color(0.32, 0.72, 1.0, 0.95)
				border_w = 2.4
				tex_key = "ocean_slot"
			elif str(h["bonus_type"]) == "mc":
				fill_col = Color(0.49, 0.26, 0.13, 0.97)
				border_col = Color(0.96, 0.78, 0.28, 0.95)
				border_w = 2.4
				tex_key = "bonus_mc"
			elif str(h["bonus_type"]) == "income":
				fill_col = Color(0.46, 0.31, 0.14, 0.97)
				border_col = Color(1.0, 0.68, 0.22, 0.95)
				border_w = 2.4
				tex_key = "bonus_income"
			elif str(h["bonus_type"]) == "temp":
				fill_col = Color(0.54, 0.19, 0.14, 0.97)
				border_col = Color(1.0, 0.45, 0.32, 0.95)
				border_w = 2.4
				tex_key = "bonus_temp"
			elif str(h["bonus_type"]) == "vp":
				fill_col = Color(0.35, 0.21, 0.44, 0.97)
				border_col = Color(0.84, 0.56, 1.0, 0.95)
				border_w = 2.4
				tex_key = "bonus_vp"

			if adj_oc > 0:
				border_col = Color(0.35, 0.92, 1.0, 0.98)
				border_w = 2.8
		elif ttype == "ocean":
			fill_col = Color(0.08, 0.42, 0.76, 0.98)
			border_col = owner_col
			border_w = 3.5
			tex_key = "ocean"
		elif ttype == "forest":
			fill_col = Color(0.11, 0.43, 0.19, 0.98)
			border_col = owner_col
			border_w = 3.5
			tex_key = "forest"
		elif ttype == "city":
			fill_col = Color(0.22, 0.28, 0.38, 0.98)
			border_col = owner_col
			border_w = 4.0
			tex_key = "city"
		elif ttype == "special":
			fill_col = Color(0.30, 0.21, 0.42, 0.98)
			border_col = owner_col
			border_w = 3.5
			tex_key = "special"

		var hex_tex: Texture2D = hex_tile_textures.get(tex_key, null)
		if hex_tex != null:
			board_canvas.draw_polygon(poly, white_cols, hex_uvs, hex_tex)
		else:
			board_canvas.draw_colored_polygon(poly, fill_col)

		# Subtiler 3D-Licht/Schatten-Bevel am Hex-Rand
		var top_rim: PackedVector2Array = PackedVector2Array([poly[3], poly[4], poly[5], poly[0]])
		var bot_rim: PackedVector2Array = PackedVector2Array([poly[0], poly[1], poly[2], poly[3]])
		board_canvas.draw_polyline(top_rim, Color(1.0, 0.94, 0.84, 0.24), 2.0, true)
		board_canvas.draw_polyline(bot_rim, Color(0.02, 0.02, 0.05, 0.42), 2.2, true)

		var closed_poly: PackedVector2Array = poly.duplicate()
		closed_poly.append(poly[0])
		board_canvas.draw_polyline(closed_poly, border_col, border_w, true)

		# Spezielle Kachel-Artworks zeichnen
		if ttype == "ocean":
			board_canvas.draw_colored_polygon(inner_poly, Color(0.14, 0.58, 0.92, 0.24))
			var drop_sz: float = hex_r * 0.96
			var drop_rect: Rect2 = Rect2(pos - Vector2(drop_sz * 0.5, drop_sz * 0.5), Vector2(drop_sz, drop_sz))
			board_canvas.draw_texture_rect(ICON_OCEAN, drop_rect, false)
		elif ttype == "forest":
			board_canvas.draw_colored_polygon(inner_poly, Color(0.18, 0.56, 0.26, 0.20))
			var tree_offsets: Array[Vector2] = [
				Vector2(-8.0, -7.0), Vector2(8.0, -7.0),
				Vector2(-11.0, 5.0), Vector2(11.0, 5.0), Vector2(0.0, 1.0)
			]
			for toff in tree_offsets:
				var tp: Vector2 = pos + toff
				board_canvas.draw_rect(Rect2(tp.x - 1.5, tp.y + 4.0, 3.0, 4.0), Color(0.38, 0.22, 0.12))
				var tri: PackedVector2Array = PackedVector2Array([
					tp + Vector2(0.0, -9.0),
					tp + Vector2(-7.0, 4.5),
					tp + Vector2(7.0, 4.5)
				])
				board_canvas.draw_colored_polygon(tri, Color(0.28, 0.84, 0.34))
				var hi_tri: PackedVector2Array = PackedVector2Array([
					tp + Vector2(0.0, -9.0),
					tp + Vector2(-3.5, 0.0),
					tp + Vector2(1.5, 0.0)
				])
				board_canvas.draw_colored_polygon(hi_tri, Color(0.48, 0.96, 0.52, 0.72))
				board_canvas.draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color(0.07, 0.24, 0.10), 1.4)
		elif ttype == "city":
			board_canvas.draw_colored_polygon(inner_poly, Color(0.28, 0.36, 0.48, 0.24))
			board_canvas.draw_circle(pos + Vector2(0.0, 2.0), 16.0, Color(0.55, 0.85, 1.0, 0.22))
			board_canvas.draw_arc(pos + Vector2(0.0, 2.0), 16.0, PI, TAU, 18, Color(0.76, 0.92, 1.0, 0.90), 2.0)
			board_canvas.draw_rect(Rect2(pos.x - 13.0, pos.y + 1.0, 4.0, 9.0), Color(0.62, 0.70, 0.82))
			board_canvas.draw_rect(Rect2(pos.x - 9.0, pos.y - 4.0, 5.5, 14.0), Color(0.76, 0.84, 0.94))
			board_canvas.draw_rect(Rect2(pos.x - 3.0, pos.y - 11.0, 7.0, 21.0), Color(0.92, 0.96, 1.0))
			board_canvas.draw_line(pos + Vector2(0.5, -11.0), pos + Vector2(0.5, -16.0), Color(0.85, 0.95, 1.0), 1.6)
			board_canvas.draw_rect(Rect2(pos.x + 4.5, pos.y - 6.0, 5.5, 16.0), Color(0.72, 0.78, 0.90))
			board_canvas.draw_rect(Rect2(pos.x + 10.5, pos.y + 0.0, 4.0, 10.0), Color(0.58, 0.66, 0.78))
			board_canvas.draw_rect(Rect2(pos.x - 1.0, pos.y - 8.0, 3.0, 3.0), Color(1.0, 0.88, 0.35))
			board_canvas.draw_rect(Rect2(pos.x - 1.0, pos.y - 2.0, 3.0, 3.0), Color(1.0, 0.88, 0.35))
			board_canvas.draw_rect(Rect2(pos.x + 6.0, pos.y - 3.0, 2.5, 2.5), Color(0.55, 0.92, 1.0))
		elif ttype == "special":
			board_canvas.draw_colored_polygon(inner_poly, Color(0.24, 0.22, 0.34, 0.20))
			_draw_special_tile_art(pos, hex_r, str(h.get("tile_card_id", "")))
		else:
			_draw_empty_hex_accents(pos, hex_r, h)
			var b_type_draw: String = str(h["bonus_type"])
			var total_mc_show: int = (int(h["bonus_val"]) if b_type_draw == "mc" else 0) + adj_oc * OCEAN_ADJ_BONUS_MC
			var chips: Array[Dictionary] = []

			if total_mc_show > 0:
				chips.append({ "text": "+%d" % total_mc_show, "icon": ICON_CREDITS, "color": Color.WHITE })
			var b_val_draw: int = int(h["bonus_val"])
			if b_type_draw == "income":
				chips.append({ "text": "+%d" % b_val_draw, "icon": ICON_INCOME, "color": Color.WHITE })
			elif b_type_draw == "temp":
				chips.append({ "text": "+%d°" % (b_val_draw * TEMP_STEP_DEG), "icon": ICON_TEMP, "color": Color.WHITE })
			elif b_type_draw == "vp":
				chips.append({ "text": "+%d" % b_val_draw, "icon": ICON_STAR, "color": Color.WHITE })

			if chips.size() == 1:
				var c0: Dictionary = chips[0]
				_draw_hex_bonus_chip(font, pos, str(c0["text"]), c0["icon"], c0["color"], 18.0, 15)
			elif chips.size() >= 2:
				var ct: Dictionary = chips[0]
				var cb: Dictionary = chips[1]
				_draw_hex_bonus_chip(font, pos + Vector2(0.0, -10.5), str(ct["text"]), ct["icon"], ct["color"], 15.0, 13)
				_draw_hex_bonus_chip(font, pos + Vector2(0.0, 10.5), str(cb["text"]), cb["icon"], cb["color"], 15.0, 13)

		# Aktives Bau-Highlight
		var hid_int: int = int(h["id"])
		if highlight_hex_ids.has(hid_int):
			board_canvas.draw_polyline(closed_poly, Color.WHITE, 4.5, true)

		# Dauerhafter Teamfarbenkreis auf bebauten Plättchen (außer Ozeanen)
		if (ttype == "forest" or ttype == "city" or ttype == "special") and not own.is_empty():
			var owner_dot_pos: Vector2 = pos + Vector2(0.0, -hex_r + 8.0)
			board_canvas.draw_circle(owner_dot_pos, 9.5, Color(0.04, 0.05, 0.09, 0.96))
			board_canvas.draw_circle(owner_dot_pos, 7.5, owner_col)
			board_canvas.draw_arc(owner_dot_pos, 7.5, 0.0, TAU, 16, Color(1.0, 1.0, 1.0, 0.55), 1.2, true)

	# Aktive Zug-Animation & Spotlight-Banner während der Auswertung
	if current_phase == GamePhase.RESOLVING and resolve_sub_phase == ResolveSubPhase.EFFECT_PLAY and not active_anim_step.is_empty():
		var t_prog: float = clampf(anim_elapsed / maxf(current_step_duration, 0.1), 0.0, 1.0)
		var step_col: Color = active_anim_step.get("team_color", Color.YELLOW)
		var step_hid: int = int(active_anim_step.get("hex_id", 0))
		var is_built: bool = bool(active_anim_step.get("built_tile", false))
		var is_blocked: bool = bool(active_anim_step.get("conflict_lost", false))
		var callout_str: String = str(active_anim_step.get("callout", ""))
		var rise_y: float = t_prog * 26.0
		var fade_a: float = clampf(1.25 - t_prog, 0.0, 1.0)

		if (is_built or is_blocked) and step_hid >= 1 and step_hid <= hexes.size():
			var ah: Dictionary = hexes[step_hid - 1]
			var aq: float = float(ah["q"])
			var ar: float = float(ah["r"])
			var apos: Vector2 = center + Vector2(
				hex_r * sqrt(3.0) * (aq + ar * 0.5),
				hex_r * 1.5 * ar
			)
			var pulse_scale: float = 1.0 + sin(minf(t_prog * 2.5, 1.0) * PI) * 0.24
			var ring_col: Color = Color(1.0, 0.35, 0.28) if is_blocked else step_col

			var glow_poly: PackedVector2Array = PackedVector2Array()
			for gk in range(6):
				var gang: float = deg_to_rad(60.0 * float(gk) - 30.0)
				glow_poly.append(apos + Vector2(cos(gang), sin(gang)) * ((hex_r - 1.0) * pulse_scale))
			glow_poly.append(glow_poly[0])
			board_canvas.draw_polyline(glow_poly, Color(ring_col.r, ring_col.g, ring_col.b, 0.95), 5.0, true)

			var expand_r: float = hex_r * (0.95 + t_prog * 0.85)
			board_canvas.draw_arc(apos, expand_r, 0.0, TAU, 36, Color(ring_col.r, ring_col.g, ring_col.b, fade_a * 0.85), 3.0, true)

			if is_blocked:
				var x_col: Color = Color(1.0, 0.32, 0.28, 0.95)
				board_canvas.draw_line(apos + Vector2(-14.0, -14.0), apos + Vector2(14.0, 14.0), x_col, 4.0)
				board_canvas.draw_line(apos + Vector2(14.0, -14.0), apos + Vector2(-14.0, 14.0), x_col, 4.0)

			if not callout_str.is_empty():
				var cpos: Vector2 = Vector2(apos.x - 110.0, apos.y - hex_r - 10.0 - rise_y)
				var c_draw_col: Color = Color(1.0, 0.48, 0.35, fade_a) if is_blocked else Color(1.0, 0.95, 0.55, fade_a)
				board_canvas.draw_string_outline(font, cpos, callout_str, HORIZONTAL_ALIGNMENT_CENTER, 220.0, 16, 4, Color(0.02, 0.02, 0.05, fade_a))
				board_canvas.draw_string(font, cpos, callout_str, HORIZONTAL_ALIGNMENT_CENTER, 220.0, 16, c_draw_col)
		else:
			var kind_str: String = str(active_anim_step.get("card_kind", "event"))
			var tag_ring_col: Color = _tag_color_for_kind(kind_str)
			var wave_r: float = planet_r * (0.28 + t_prog * 0.78)
			board_canvas.draw_arc(center, wave_r, 0.0, TAU, 64, Color(tag_ring_col.r, tag_ring_col.g, tag_ring_col.b, fade_a * 0.9), 4.5, true)
			if not callout_str.is_empty():
				var cpos2: Vector2 = Vector2(center.x - 160.0, center.y - 12.0 - rise_y)
				board_canvas.draw_string_outline(font, cpos2, callout_str, HORIZONTAL_ALIGNMENT_CENTER, 320.0, 20, 5, Color(0.02, 0.02, 0.05, fade_a))
				board_canvas.draw_string(font, cpos2, callout_str, HORIZONTAL_ALIGNMENT_CENTER, 320.0, 20, Color(1.0, 0.94, 0.52, fade_a))

		# Transform zurücksetzen, damit das obere Banner unskaliert im Frame sitzt
		board_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		var banner_w: float = minf(sz.x - 24.0, 580.0)
		var banner_rect: Rect2 = Rect2(center.x - banner_w * 0.5, 10.0, banner_w, 66.0)
		board_canvas.draw_rect(banner_rect, Color(0.05, 0.06, 0.12, 0.95), true)
		board_canvas.draw_rect(banner_rect, step_col, false, 3.0)

		var b_turn: int = int(active_anim_step.get("turn_num", 1))
		var b_act_idx: int = int(active_anim_step.get("action_idx", 0))
		var b_act_tot: int = int(active_anim_step.get("action_total", 1))
		var b_team: String = str(active_anim_step.get("team_name", ""))
		var b_tag: String = str(active_anim_step.get("card_tag", "PROJEKT"))
		var b_cname: String = str(active_anim_step.get("card_name", ""))
		var line1: String = "ZUG #%d (%d/%d): %s | [%s] %s" % [b_turn, b_act_idx + 1, b_act_tot, b_team, b_tag, b_cname] if b_act_tot > 1 else "ZUG #%d: %s | [%s] %s" % [b_turn, b_team, b_tag, b_cname]
		var l1_pos: Vector2 = Vector2(banner_rect.position.x + 12.0, banner_rect.position.y + 26.0)
		board_canvas.draw_string_outline(font, l1_pos, line1, HORIZONTAL_ALIGNMENT_CENTER, banner_w - 24.0, 18, 4, Color(0.02, 0.02, 0.04, 0.96))
		board_canvas.draw_string(font, l1_pos, line1, HORIZONTAL_ALIGNMENT_CENTER, banner_w - 24.0, 18, Color.WHITE)

		var g_list: Array = active_anim_step.get("gains", [])
		var line2: String = ", ".join(g_list)
		if line2.length() > 64:
			line2 = line2.substr(0, 61) + "..."
		var l2_pos: Vector2 = Vector2(banner_rect.position.x + 12.0, banner_rect.position.y + 52.0)
		var l2_col: Color = Color(1.0, 0.72, 0.35) if is_blocked else Color(0.56, 1.0, 0.66)
		board_canvas.draw_string_outline(font, l2_pos, line2, HORIZONTAL_ALIGNMENT_CENTER, banner_w - 24.0, 15, 3, Color(0.02, 0.02, 0.04, 0.96))
		board_canvas.draw_string(font, l2_pos, line2, HORIZONTAL_ALIGNMENT_CENTER, banner_w - 24.0, 15, l2_col)

		var ms_won: String = str(active_anim_step.get("milestone_won", ""))
		if not ms_won.is_empty():
			var ms_rect: Rect2 = Rect2(center.x - 190.0, banner_rect.position.y + 72.0, 380.0, 28.0)
			board_canvas.draw_rect(ms_rect, Color(0.24, 0.18, 0.04, 0.96), true)
			board_canvas.draw_rect(ms_rect, Color(1.0, 0.85, 0.25), false, 2.0)
			var ms_pos: Vector2 = Vector2(ms_rect.position.x + 8.0, ms_rect.position.y + 20.0)
			board_canvas.draw_string(font, ms_pos, "MEILENSTEIN: " + ms_won, HORIZONTAL_ALIGNMENT_CENTER, 364.0, 15, Color(1.0, 0.92, 0.38))
	else:
		board_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _get_team_name_for_player(player_id: int) -> String:
	for t_name in team_order:
		var t_dict: Dictionary = team_states[t_name]["team"]
		for p in t_dict.get("players", []):
			if _get_player_id(p) == player_id:
				return t_name
	var sess_name: String = ""
	if NetworkManager.player_sessions.has(player_id):
		sess_name = str(NetworkManager.player_sessions[player_id].get("name", "")).strip_edges().to_lower()
	if not sess_name.is_empty():
		for t_name in team_order:
			var t_dict2: Dictionary = team_states[t_name]["team"]
			for p2 in t_dict2.get("players", []):
				var tp_name: String = str(p2.get("name", "")).strip_edges().to_lower()
				if not tp_name.is_empty() and tp_name == sess_name:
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
