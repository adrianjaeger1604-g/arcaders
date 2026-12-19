extends RefCounted
class_name FeuerUndWasserLevels

const WORLD_W: float = 800.0
const WORLD_H: float = 480.0
const PLAYER_W: float = 22.0
const PLAYER_H: float = 28.0
const MOVE_SPEED: float = 195.0
const GRAVITY: float = 1050.0
const JUMP_VEL: float = -435.0
const COYOTE_TIME: float = 0.10
const JUMP_BUFFER: float = 0.12
const DOOR_HOLD_TIME: float = 0.35
const RESPAWN_DELAY: float = 0.75
const CLEAR_BANNER_DURATION: float = 1.4
const TOTAL_LEVELS: int = 3
const LEVER_BASE_HALF_W: float = 11.0
const LEVER_BASE_H: float = 5.0
const LEVER_ARM_DX: float = 16.0
const LEVER_ARM_H: float = 20.0
const LEVER_DEBOUNCE: float = 0.22

static func get_player_anim_code(p: Dictionary) -> String:
	if not bool(p.get("grounded", false)):
		return "j"
	if absf(float(p.get("vx", 0.0))) > 12.0 or absf(float(p.get("input_dir", 0.0))) > 0.05:
		return "r"
	return "i"

static func get_levels() -> Array[Dictionary]:
	return [
		{
			"id": 0,
			"name": "Der Eingangstempel",
			"difficulty": "Einfach",
			"spawns": {
				"fire": Vector2(48.0, 430.0),
				"water": Vector2(92.0, 430.0)
			},
			"solids": [
				Rect2(0.0, 0.0, 16.0, 480.0),
				Rect2(784.0, 0.0, 16.0, 480.0),
				Rect2(0.0, 0.0, 800.0, 16.0),
				Rect2(0.0, 460.0, 800.0, 20.0),
				Rect2(640.0, 404.0, 144.0, 56.0),
				Rect2(708.0, 356.0, 76.0, 48.0),
				Rect2(132.0, 316.0, 548.0, 20.0),
				Rect2(132.0, 172.0, 652.0, 20.0),
				Rect2(370.0, 146.0, 70.0, 26.0)
			],
			"pools": [
				{ "type": "lava", "rect": Rect2(180.0, 456.0, 90.0, 12.0) },
				{ "type": "water", "rect": Rect2(370.0, 456.0, 90.0, 12.0) },
				{ "type": "poison", "rect": Rect2(460.0, 312.0, 88.0, 12.0) }
			],
			"movers": [
				{
					"id": "elev_purple",
					"kind": "elevator",
					"channel": "purple",
					"w": 108.0,
					"h": 18.0,
					"inactive_pos": Vector2(20.0, 172.0),
					"active_pos": Vector2(20.0, 316.0),
					"speed": 125.0
				},
				{
					"id": "gate_gold",
					"kind": "gate",
					"channel": "gold",
					"w": 20.0,
					"h": 90.0,
					"inactive_pos": Vector2(540.0, 82.0),
					"active_pos": Vector2(540.0, 16.0),
					"speed": 150.0
				}
			],
			"buttons": [
				{ "id": "btn_purple_a", "channel": "purple", "pos": Vector2(240.0, 316.0) },
				{ "id": "btn_purple_b", "channel": "purple", "pos": Vector2(200.0, 172.0) }
			],
			"levers": [
				{ "id": "lev_gold", "channel": "gold", "pos": Vector2(405.0, 146.0) }
			],
			"crates": [],
			"doors": {
				"fire": Vector2(640.0, 172.0),
				"water": Vector2(710.0, 172.0)
			},
			"gems": [
				{ "element": "fire", "pos": Vector2(225.0, 434.0) },
				{ "element": "water", "pos": Vector2(415.0, 434.0) },
				{ "element": "fire", "pos": Vector2(310.0, 290.0) },
				{ "element": "water", "pos": Vector2(504.0, 272.0) }
			],
			"torches": [
				Vector2(110.0, 395.0),
				Vector2(500.0, 395.0),
				Vector2(290.0, 248.0),
				Vector2(610.0, 248.0),
				Vector2(255.0, 105.0),
				Vector2(490.0, 105.0)
			],
			"vines": [
				{ "x": 52.0, "y": 16.0, "len": 22.0 },
				{ "x": 186.0, "y": 16.0, "len": 28.0 },
				{ "x": 320.0, "y": 16.0, "len": 18.0 },
				{ "x": 452.0, "y": 16.0, "len": 24.0 },
				{ "x": 602.0, "y": 16.0, "len": 20.0 },
				{ "x": 756.0, "y": 16.0, "len": 26.0 },
				{ "x": 176.0, "y": 192.0, "len": 22.0 },
				{ "x": 356.0, "y": 192.0, "len": 18.0 },
				{ "x": 566.0, "y": 192.0, "len": 26.0 },
				{ "x": 738.0, "y": 192.0, "len": 20.0 },
				{ "x": 164.0, "y": 336.0, "len": 20.0 },
				{ "x": 318.0, "y": 336.0, "len": 24.0 },
				{ "x": 568.0, "y": 336.0, "len": 18.0 }
			]
		},
		{
			"id": 1,
			"name": "Die Doppelkammer",
			"difficulty": "Mittel",
			"spawns": {
				"fire": Vector2(36.0, 430.0),
				"water": Vector2(74.0, 430.0)
			},
			"solids": [
				Rect2(0.0, 0.0, 16.0, 480.0),
				Rect2(784.0, 0.0, 16.0, 480.0),
				Rect2(0.0, 0.0, 800.0, 16.0),
				Rect2(0.0, 460.0, 800.0, 20.0),
				Rect2(112.0, 414.0, 62.0, 46.0),
				Rect2(184.0, 368.0, 440.0, 16.0),
				Rect2(610.0, 316.0, 58.0, 52.0),
				Rect2(16.0, 264.0, 600.0, 16.0),
				Rect2(16.0, 152.0, 124.0, 112.0),
				Rect2(220.0, 152.0, 564.0, 16.0)
			],
			"pools": [
				{ "type": "lava", "rect": Rect2(196.0, 456.0, 210.0, 12.0) },
				{ "type": "water", "rect": Rect2(196.0, 364.0, 210.0, 12.0) },
				{ "type": "poison", "rect": Rect2(430.0, 260.0, 72.0, 12.0) },
				{ "type": "lava", "rect": Rect2(300.0, 148.0, 84.0, 12.0) },
				{ "type": "water", "rect": Rect2(452.0, 148.0, 84.0, 12.0) }
			],
			"movers": [
				{
					"id": "gate_pink",
					"kind": "gate",
					"channel": "pink",
					"w": 18.0,
					"h": 88.0,
					"inactive_pos": Vector2(436.0, 280.0),
					"active_pos": Vector2(436.0, 220.0),
					"speed": 145.0
				},
				{
					"id": "elev_gold",
					"kind": "elevator",
					"channel": "gold",
					"w": 108.0,
					"h": 16.0,
					"inactive_pos": Vector2(668.0, 460.0),
					"active_pos": Vector2(668.0, 264.0),
					"speed": 125.0
				}
			],
			"buttons": [
				{ "id": "btn_pink", "channel": "pink", "pos": Vector2(468.0, 460.0) }
			],
			"levers": [
				{ "id": "lev_gold", "channel": "gold", "pos": Vector2(530.0, 368.0) }
			],
			"crates": [
				{ "id": "crate_1", "pos": Vector2(300.0, 228.0), "w": 36.0, "h": 36.0 }
			],
			"doors": {
				"fire": Vector2(640.0, 152.0),
				"water": Vector2(710.0, 152.0)
			},
			"gems": [
				{ "element": "fire", "pos": Vector2(301.0, 434.0) },
				{ "element": "water", "pos": Vector2(301.0, 342.0) },
				{ "element": "fire", "pos": Vector2(210.0, 240.0) },
				{ "element": "water", "pos": Vector2(78.0, 128.0) },
				{ "element": "fire", "pos": Vector2(342.0, 126.0) },
				{ "element": "water", "pos": Vector2(494.0, 126.0) }
			],
			"torches": [
				Vector2(320.0, 420.0),
				Vector2(555.0, 420.0),
				Vector2(80.0, 330.0),
				Vector2(330.0, 322.0),
				Vector2(265.0, 210.0),
				Vector2(540.0, 210.0),
				Vector2(390.0, 92.0),
				Vector2(575.0, 92.0)
			],
			"vines": [
				{ "x": 58.0, "y": 16.0, "len": 24.0 },
				{ "x": 176.0, "y": 16.0, "len": 20.0 },
				{ "x": 308.0, "y": 16.0, "len": 26.0 },
				{ "x": 468.0, "y": 16.0, "len": 18.0 },
				{ "x": 612.0, "y": 16.0, "len": 22.0 },
				{ "x": 758.0, "y": 16.0, "len": 24.0 },
				{ "x": 248.0, "y": 168.0, "len": 22.0 },
				{ "x": 418.0, "y": 168.0, "len": 18.0 },
				{ "x": 688.0, "y": 168.0, "len": 24.0 },
				{ "x": 48.0, "y": 280.0, "len": 20.0 },
				{ "x": 238.0, "y": 280.0, "len": 22.0 },
				{ "x": 532.0, "y": 280.0, "len": 18.0 },
				{ "x": 242.0, "y": 384.0, "len": 18.0 },
				{ "x": 498.0, "y": 384.0, "len": 20.0 }
			]
		},
		{
			"id": 2,
			"name": "Die Tempelprüfung",
			"difficulty": "Schwer",
			"spawns": {
				"fire": Vector2(34.0, 430.0),
				"water": Vector2(68.0, 430.0)
			},
			"solids": [
				Rect2(0.0, 0.0, 16.0, 480.0),
				Rect2(784.0, 0.0, 16.0, 480.0),
				Rect2(0.0, 0.0, 800.0, 16.0),
				Rect2(0.0, 460.0, 800.0, 20.0),
				Rect2(128.0, 316.0, 534.0, 16.0),
				Rect2(394.0, 188.0, 24.0, 52.0),
				Rect2(128.0, 172.0, 656.0, 16.0),
				Rect2(210.0, 132.0, 48.0, 40.0),
				Rect2(268.0, 90.0, 314.0, 14.0),
				Rect2(548.0, 16.0, 22.0, 28.0),
				Rect2(570.0, 104.0, 22.0, 24.0)
			],
			"pools": [
				{ "type": "poison", "rect": Rect2(120.0, 456.0, 88.0, 12.0) },
				{ "type": "lava", "rect": Rect2(252.0, 456.0, 110.0, 12.0) },
				{ "type": "water", "rect": Rect2(408.0, 456.0, 110.0, 12.0) },
				{ "type": "poison", "rect": Rect2(296.0, 312.0, 68.0, 12.0) },
				{ "type": "poison", "rect": Rect2(180.0, 312.0, 68.0, 12.0) },
				{ "type": "water", "rect": Rect2(290.0, 86.0, 154.0, 12.0) },
				{ "type": "lava", "rect": Rect2(290.0, 168.0, 180.0, 12.0) }
			],
			"movers": [
				{
					"id": "elev_purple",
					"kind": "elevator",
					"channel": "purple",
					"w": 106.0,
					"h": 16.0,
					"inactive_pos": Vector2(670.0, 316.0),
					"active_pos": Vector2(670.0, 460.0),
					"speed": 130.0
				},
				{
					"id": "gate_pink",
					"kind": "gate",
					"channel": "pink",
					"w": 20.0,
					"h": 76.0,
					"inactive_pos": Vector2(396.0, 240.0),
					"active_pos": Vector2(396.0, 174.0),
					"speed": 150.0
				},
				{
					"id": "elev_gold",
					"kind": "elevator",
					"channel": "gold",
					"w": 104.0,
					"h": 16.0,
					"inactive_pos": Vector2(20.0, 172.0),
					"active_pos": Vector2(20.0, 316.0),
					"speed": 130.0
				},
				{
					"id": "gate_white",
					"kind": "gate",
					"channel": "white",
					"w": 18.0,
					"h": 46.0,
					"inactive_pos": Vector2(550.0, 44.0),
					"active_pos": Vector2(550.0, 4.0),
					"speed": 155.0
				},
				{
					"id": "gate_beige",
					"kind": "gate",
					"channel": "beige",
					"w": 18.0,
					"h": 44.0,
					"inactive_pos": Vector2(572.0, 128.0),
					"active_pos": Vector2(572.0, 92.0),
					"speed": 155.0
				}
			],
			"buttons": [
				{ "id": "btn_purple_a", "channel": "purple", "pos": Vector2(580.0, 460.0) },
				{ "id": "btn_purple_b", "channel": "purple", "pos": Vector2(634.0, 316.0) },
				{ "id": "btn_pink", "channel": "pink", "pos": Vector2(506.0, 316.0) },
				{ "id": "btn_gold_a", "channel": "gold", "pos": Vector2(140.0, 316.0) },
				{ "id": "btn_gold_b", "channel": "gold", "pos": Vector2(148.0, 172.0) },
				{ "id": "btn_white", "channel": "white", "pos": Vector2(494.0, 172.0) }
			],
			"levers": [
				{ "id": "lev_beige", "channel": "beige", "pos": Vector2(474.0, 90.0) }
			],
			"crates": [
				{ "id": "crate_2", "pos": Vector2(548.0, 280.0), "w": 36.0, "h": 36.0 }
			],
			"doors": {
				"fire": Vector2(640.0, 172.0),
				"water": Vector2(716.0, 172.0)
			},
			"gems": [
				{ "element": "fire", "pos": Vector2(307.0, 434.0) },
				{ "element": "water", "pos": Vector2(463.0, 434.0) },
				{ "element": "fire", "pos": Vector2(330.0, 272.0) },
				{ "element": "water", "pos": Vector2(367.0, 68.0) },
				{ "element": "fire", "pos": Vector2(380.0, 148.0) },
				{ "element": "water", "pos": Vector2(608.0, 68.0) }
			],
			"torches": [
				Vector2(185.0, 395.0),
				Vector2(520.0, 395.0),
				Vector2(260.0, 250.0),
				Vector2(565.0, 250.0),
				Vector2(175.0, 110.0),
				Vector2(385.0, 134.0),
				Vector2(375.0, 52.0),
				Vector2(612.0, 110.0)
			],
			"vines": [
				{ "x": 60.0, "y": 16.0, "len": 24.0 },
				{ "x": 188.0, "y": 16.0, "len": 20.0 },
				{ "x": 316.0, "y": 16.0, "len": 18.0 },
				{ "x": 452.0, "y": 16.0, "len": 20.0 },
				{ "x": 656.0, "y": 16.0, "len": 24.0 },
				{ "x": 758.0, "y": 16.0, "len": 22.0 },
				{ "x": 166.0, "y": 188.0, "len": 22.0 },
				{ "x": 306.0, "y": 188.0, "len": 20.0 },
				{ "x": 492.0, "y": 188.0, "len": 24.0 },
				{ "x": 728.0, "y": 188.0, "len": 20.0 },
				{ "x": 162.0, "y": 332.0, "len": 22.0 },
				{ "x": 348.0, "y": 332.0, "len": 18.0 },
				{ "x": 560.0, "y": 332.0, "len": 24.0 }
			]
		}
	]

class TeamWorldSim extends RefCounted:
	var team_index: int = 0
	var team_name: String = "Team 1"
	var team_color: Color = Color.WHITE
	var is_solo_team: bool = false
	var active_solo_index: int = 0

	var level_index: int = 0
	var levels_completed: int = 0
	var finished_all: bool = false

	var players: Array[Dictionary] = []
	var source_team_players: Array[Dictionary] = []

	var level_def: Dictionary = {}
	var movers_state: Array[Dictionary] = []
	var levers_state: Array[Dictionary] = []
	var buttons_state: Array[Dictionary] = []
	var crates_state: Array[Dictionary] = []
	var gems_collected: Array[bool] = []

	var respawn_timer: float = 0.0
	var clear_banner_timer: float = 0.0
	var door_hold_timer: float = 0.0
	var last_death_reason: String = ""
	var last_manual_reset_ms: int = -10000
	var _all_levels: Array[Dictionary] = []

	func _init(t_idx: int, t_name: String, t_color: Color, t_players: Array[Dictionary]):
		team_index = t_idx
		team_name = t_name
		team_color = t_color
		source_team_players = t_players.duplicate(true)
		is_solo_team = source_team_players.size() <= 1
		_all_levels = FeuerUndWasserLevels.get_levels()
		load_level(0)

	func load_level(idx: int):
		level_index = clampi(idx, 0, _all_levels.size() - 1)
		level_def = _all_levels[level_index]
		respawn_timer = 0.0
		clear_banner_timer = 0.0
		door_hold_timer = 0.0
		last_death_reason = ""
		active_solo_index = 0

		movers_state.clear()
		for m in level_def.get("movers", []):
			var ip: Vector2 = m.get("inactive_pos", Vector2.ZERO)
			movers_state.append({
				"id": str(m.get("id", "")),
				"kind": str(m.get("kind", "elevator")),
				"channel": str(m.get("channel", "")),
				"x": ip.x,
				"y": ip.y,
				"dx": 0.0,
				"dy": 0.0,
				"w": float(m.get("w", 40.0)),
				"h": float(m.get("h", 16.0)),
				"inactive_pos": ip,
				"active_pos": m.get("active_pos", ip),
				"speed": float(m.get("speed", 120.0))
			})

		levers_state.clear()
		for lv in level_def.get("levers", []):
			levers_state.append({
				"id": str(lv.get("id", "")),
				"channel": str(lv.get("channel", "")),
				"pos": lv.get("pos", Vector2.ZERO),
				"state": false,
				"cd": 0.0
			})

		buttons_state.clear()
		for btn in level_def.get("buttons", []):
			buttons_state.append({
				"id": str(btn.get("id", "")),
				"channel": str(btn.get("channel", "")),
				"pos": btn.get("pos", Vector2.ZERO),
				"pressed": false
			})

		crates_state.clear()
		for cr in level_def.get("crates", []):
			var cp: Vector2 = cr.get("pos", Vector2.ZERO)
			crates_state.append({
				"id": str(cr.get("id", "")),
				"x": cp.x,
				"y": cp.y,
				"vx": 0.0,
				"vy": 0.0,
				"w": float(cr.get("w", 36.0)),
				"h": float(cr.get("h", 36.0)),
				"grounded": false
			})

		gems_collected.clear()
		for _g in level_def.get("gems", []):
			gems_collected.append(false)

		players.clear()
		var spawns: Dictionary = level_def.get("spawns", {})
		var fire_spawn: Vector2 = spawns.get("fire", Vector2(40.0, 430.0))
		var water_spawn: Vector2 = spawns.get("water", Vector2(80.0, 430.0))

		if is_solo_team:
			var sp: Dictionary = source_team_players[0] if not source_team_players.is_empty() else { "id": 1, "name": "Spieler", "character": "Cedric" }
			var sp_id: int = int(sp.get("id", 1))
			var sp_name: String = str(sp.get("name", "Spieler"))
			var sp_char: String = str(sp.get("character", "Cedric"))
			players.append(_make_player_entry(sp_id, sp_name, sp_char, "fire", fire_spawn))
			players.append(_make_player_entry(sp_id, sp_name, sp_char, "water", water_spawn))
		else:
			for i in range(source_team_players.size()):
				var pinfo: Dictionary = source_team_players[i]
				var role: String = "fire" if (i % 2 == 0) else "water"
				var base_spawn: Vector2 = fire_spawn if role == "fire" else water_spawn
				var offset_x: float = float((i / 2) * 16)
				players.append(_make_player_entry(
					int(pinfo.get("id", -1)),
					str(pinfo.get("name", "Spieler")),
					str(pinfo.get("character", "Cedric")),
					role,
					Vector2(base_spawn.x + offset_x, base_spawn.y)
				))

	func _make_player_entry(pid: int, p_name: String, p_char: String, role: String, spawn: Vector2) -> Dictionary:
		return {
			"id": pid,
			"name": p_name,
			"character": p_char,
			"role": role,
			"x": spawn.x,
			"y": spawn.y,
			"vx": 0.0,
			"vy": 0.0,
			"face": 1,
			"grounded": false,
			"coyote": 0.0,
			"jump_buf": 0.0,
			"input_dir": 0.0,
			"input_jump": false,
			"prev_jump": false,
			"alive": true,
			"in_door": false,
			"lever_cd": 0.0
		}

	func set_player_input(player_id: int, dir: float, jump: bool):
		var clamped_dir: float = clampf(dir, -1.0, 1.0)
		if is_solo_team:
			for i in range(players.size()):
				if i == active_solo_index:
					players[i]["input_dir"] = clamped_dir
					players[i]["input_jump"] = jump
				else:
					players[i]["input_dir"] = 0.0
					players[i]["input_jump"] = false
			return
		for p in players:
			if int(p["id"]) == player_id:
				p["input_dir"] = clamped_dir
				p["input_jump"] = jump

	func swap_solo_character():
		if not is_solo_team or players.size() < 2:
			return
		players[active_solo_index]["input_dir"] = 0.0
		players[active_solo_index]["input_jump"] = false
		active_solo_index = (active_solo_index + 1) % players.size()

	func get_role_for_player(player_id: int) -> String:
		if is_solo_team and active_solo_index < players.size():
			return str(players[active_solo_index]["role"])
		for p in players:
			if int(p["id"]) == player_id:
				return str(p["role"])
		return "fire"

	func get_character_for_player(player_id: int) -> String:
		for p in players:
			if int(p["id"]) == player_id:
				return str(p["character"])
		return "Cedric"

	func are_all_gems_collected() -> bool:
		for collected in gems_collected:
			if not collected:
				return false
		return true

	func _evaluate_channels() -> Dictionary:
		var active: Dictionary = {}
		for btn in buttons_state:
			if bool(btn["pressed"]):
				active[str(btn["channel"])] = true
		for lv in levers_state:
			if bool(lv["state"]):
				active[str(lv["channel"])] = true
		return active

	func _collect_solid_rects(exclude_mover_idx: int = -1, exclude_crate_idx: int = -1) -> Array[Rect2]:
		var list: Array[Rect2] = []
		for s in level_def.get("solids", []):
			list.append(s)
		for i in range(movers_state.size()):
			if i == exclude_mover_idx:
				continue
			var mv: Dictionary = movers_state[i]
			list.append(Rect2(float(mv["x"]), float(mv["y"]), float(mv["w"]), float(mv["h"])))
		for i in range(crates_state.size()):
			if i == exclude_crate_idx:
				continue
			var cr: Dictionary = crates_state[i]
			list.append(Rect2(float(cr["x"]), float(cr["y"]), float(cr["w"]), float(cr["h"])))
		return list

	func _get_lever_surface_y(lv: Dictionary, fx_min: float, fx_max: float) -> float:
		var lpos: Vector2 = lv["pos"]
		var lx: float = lpos.x
		var ly: float = lpos.y
		var is_right: bool = bool(lv["state"])
		var best_y: float = 999999.0

		if fx_max >= lx - FeuerUndWasserLevels.LEVER_BASE_HALF_W and fx_min <= lx + FeuerUndWasserLevels.LEVER_BASE_HALF_W:
			best_y = minf(best_y, ly - FeuerUndWasserLevels.LEVER_BASE_H)

		if is_right:
			if fx_max >= lx - 2.0 and fx_min <= lx + FeuerUndWasserLevels.LEVER_ARM_DX + 1.0:
				var sample_x: float = minf(fx_max, lx + FeuerUndWasserLevels.LEVER_ARM_DX + 1.0)
				var t: float = clampf((sample_x - (lx - 2.0)) / (FeuerUndWasserLevels.LEVER_ARM_DX + 2.0), 0.0, 1.0)
				best_y = minf(best_y, (ly - 4.0) - t * (FeuerUndWasserLevels.LEVER_ARM_H - 4.0))
		else:
			if fx_max >= lx - FeuerUndWasserLevels.LEVER_ARM_DX - 1.0 and fx_min <= lx + 2.0:
				var sample_x: float = maxf(fx_min, lx - FeuerUndWasserLevels.LEVER_ARM_DX - 1.0)
				var t: float = clampf(((lx + 2.0) - sample_x) / (FeuerUndWasserLevels.LEVER_ARM_DX + 2.0), 0.0, 1.0)
				best_y = minf(best_y, (ly - 4.0) - t * (FeuerUndWasserLevels.LEVER_ARM_H - 4.0))

		return best_y

	func step(dt: float) -> Array[String]:
		var events: Array[String] = []
		if finished_all:
			return events

		if clear_banner_timer > 0.0:
			clear_banner_timer -= dt
			if clear_banner_timer <= 0.0:
				clear_banner_timer = 0.0
				if level_index + 1 < _all_levels.size():
					load_level(level_index + 1)
					events.append("next_level")
			return events

		if respawn_timer > 0.0:
			respawn_timer -= dt
			if respawn_timer <= 0.0:
				load_level(level_index)
				events.append("respawned")
			return events

		# 1. Kanaele auswerten & Aufzuege/Tore bewegen
		var channel_active: Dictionary = _evaluate_channels()
		for i in range(movers_state.size()):
			var mv: Dictionary = movers_state[i]
			var is_on: bool = bool(channel_active.get(str(mv["channel"]), false))
			var target: Vector2 = mv["active_pos"] if is_on else mv["inactive_pos"]
			var cur: Vector2 = Vector2(float(mv["x"]), float(mv["y"]))
			var next_pos: Vector2 = cur.move_toward(target, float(mv["speed"]) * dt)
			var dx: float = next_pos.x - cur.x
			var dy: float = next_pos.y - cur.y
			mv["dx"] = dx
			mv["dy"] = dy
			mv["x"] = next_pos.x
			mv["y"] = next_pos.y

			# Auf Plattform stehende Spieler & Kisten mitnehmen
			if absf(dx) > 0.0001 or absf(dy) > 0.0001:
				var top_band: Rect2 = Rect2(cur.x - 2.0, cur.y - 6.0, float(mv["w"]) + 4.0, 12.0)
				for p in players:
					var p_feet: Rect2 = Rect2(float(p["x"]), float(p["y"]) + PLAYER_H - 4.0, PLAYER_W, 8.0)
					if p_feet.intersects(top_band):
						p["x"] = float(p["x"]) + dx
						p["y"] = float(p["y"]) + dy
				for cr in crates_state:
					var cr_feet: Rect2 = Rect2(float(cr["x"]), float(cr["y"]) + float(cr["h"]) - 4.0, float(cr["w"]), 8.0)
					if cr_feet.intersects(top_band):
						cr["x"] = float(cr["x"]) + dx
						cr["y"] = float(cr["y"]) + dy

		# 2. Spieler-Eingaben verarbeiten (Kiste schieben + Schwerkraft/Sprung)
		for p in players:
			if float(p["lever_cd"]) > 0.0:
				p["lever_cd"] = maxf(0.0, float(p["lever_cd"]) - dt)

			var dir: float = float(p["input_dir"])
			var jump_now: bool = bool(p["input_jump"])
			var prev_jump: bool = bool(p["prev_jump"])
			var jump_just_pressed: bool = jump_now and not prev_jump
			var jump_just_released: bool = (not jump_now) and prev_jump
			p["prev_jump"] = jump_now

			if absf(dir) > 0.05:
				p["face"] = 1 if dir > 0.0 else -1
				p["vx"] = dir * MOVE_SPEED
			else:
				p["vx"] = move_toward(float(p["vx"]), 0.0, MOVE_SPEED * 14.0 * dt)

			if bool(p["grounded"]):
				p["coyote"] = COYOTE_TIME
			else:
				p["coyote"] = maxf(0.0, float(p["coyote"]) - dt)

			if jump_just_pressed:
				p["jump_buf"] = JUMP_BUFFER
			else:
				p["jump_buf"] = maxf(0.0, float(p["jump_buf"]) - dt)

			if float(p["jump_buf"]) > 0.0 and float(p["coyote"]) > 0.0:
				p["vy"] = JUMP_VEL
				p["grounded"] = false
				p["coyote"] = 0.0
				p["jump_buf"] = 0.0
				events.append("jump")

			if jump_just_released and float(p["vy"]) < -160.0:
				p["vy"] = float(p["vy"]) * 0.58

			p["vy"] = minf(float(p["vy"]) + GRAVITY * dt, 780.0)

		# 3. Kisten schieben pruefen, falls Spieler horizontal gegen Kiste drueckt
		for ci in range(crates_state.size()):
			var cr: Dictionary = crates_state[ci]
			var cw: float = float(cr["w"])
			var ch: float = float(cr["h"])
			var push_vx: float = 0.0
			for p in players:
				var pv: float = float(p["vx"])
				if absf(pv) < 20.0:
					continue
				var px: float = float(p["x"])
				var py: float = float(p["y"])
				var vertical_overlap: bool = (py + PLAYER_H > float(cr["y"]) + 4.0) and (py < float(cr["y"]) + ch - 4.0)
				if not vertical_overlap:
					continue
				var next_px: float = px + pv * dt
				var p_test: Rect2 = Rect2(next_px, py, PLAYER_W, PLAYER_H)
				var c_rect: Rect2 = Rect2(float(cr["x"]), float(cr["y"]), cw, ch)
				if p_test.intersects(c_rect):
					push_vx = pv * 0.58
			cr["vx"] = push_vx
			cr["vy"] = minf(float(cr["vy"]) + GRAVITY * dt, 780.0)

			var solids_for_crate: Array[Rect2] = _collect_solid_rects(-1, ci)
			var cx: float = float(cr["x"]) + float(cr["vx"]) * dt
			var c_rect_x: Rect2 = Rect2(cx, float(cr["y"]), cw, ch)
			for s in solids_for_crate:
				if c_rect_x.intersects(s):
					if float(cr["vx"]) > 0.0:
						cx = s.position.x - cw
					elif float(cr["vx"]) < 0.0:
						cx = s.position.x + s.size.x
					cr["vx"] = 0.0
					c_rect_x.position.x = cx
			cr["x"] = cx

			var cy: float = float(cr["y"]) + float(cr["vy"]) * dt
			var c_grounded: bool = false
			var c_rect_y: Rect2 = Rect2(cx, cy, cw, ch)
			for s in solids_for_crate:
				if c_rect_y.intersects(s):
					if float(cr["vy"]) > 0.0:
						cy = s.position.y - ch
						c_grounded = true
					elif float(cr["vy"]) < 0.0:
						cy = s.position.y + s.size.y
					cr["vy"] = 0.0
					c_rect_y.position.y = cy
			cr["y"] = cy
			cr["grounded"] = c_grounded

		# 4. Spieler AABB Kollision aufloesen
		var world_solids: Array[Rect2] = _collect_solid_rects()
		for p in players:
			p["prev_y"] = float(p["y"])
			var px: float = float(p["x"]) + float(p["vx"]) * dt
			var py: float = float(p["y"])
			var rect_x: Rect2 = Rect2(px, py, PLAYER_W, PLAYER_H)
			for s in world_solids:
				if rect_x.intersects(s):
					if float(p["vx"]) > 0.0:
						px = s.position.x - PLAYER_W
					elif float(p["vx"]) < 0.0:
						px = s.position.x + s.size.x
					p["vx"] = 0.0
					rect_x.position.x = px
			p["x"] = clampf(px, 16.0, WORLD_W - 16.0 - PLAYER_W)

			py += float(p["vy"]) * dt
			var is_grounded: bool = false
			var rect_y: Rect2 = Rect2(float(p["x"]), py, PLAYER_W, PLAYER_H)
			for s in world_solids:
				if rect_y.intersects(s):
					if float(p["vy"]) > 0.0:
						py = s.position.y - PLAYER_H
						is_grounded = true
					elif float(p["vy"]) < 0.0:
						py = s.position.y + s.size.y
					p["vy"] = 0.0
					rect_y.position.y = py
			p["y"] = py
			p["grounded"] = is_grounded

		# 5a. Hebel nur in Laufrichtung aktivieren (kein Dauer-Umschalten beim Stehenbleiben)
		for lv in levers_state:
			lv["cd"] = maxf(0.0, float(lv.get("cd", 0.0)) - dt)

		for p in players:
			var p_rect: Rect2 = Rect2(float(p["x"]), float(p["y"]), PLAYER_W, PLAYER_H)
			var move_dir: int = 0
			if float(p["input_dir"]) > 0.05 or float(p["vx"]) > 15.0:
				move_dir = 1
			elif float(p["input_dir"]) < -0.05 or float(p["vx"]) < -15.0:
				move_dir = -1

			if move_dir != 0:
				for lv in levers_state:
					if float(lv.get("cd", 0.0)) > 0.0:
						continue
					var lpos: Vector2 = lv["pos"]
					var l_trig: Rect2 = Rect2(lpos.x - 18.0, lpos.y - 24.0, 36.0, 25.0)
					if p_rect.intersects(l_trig):
						if move_dir > 0 and not bool(lv["state"]):
							lv["state"] = true
							lv["cd"] = FeuerUndWasserLevels.LEVER_DEBOUNCE
							events.append("lever")
						elif move_dir < 0 and bool(lv["state"]):
							lv["state"] = false
							lv["cd"] = FeuerUndWasserLevels.LEVER_DEBOUNCE
							events.append("lever")

		# 5b. Feste Rampen-Hitbox fuer Hebel (man kann darauf hochlaufen & stehen)
		for p in players:
			var prev_feet_y: float = float(p.get("prev_y", float(p["y"]))) + PLAYER_H
			for lv in levers_state:
				var lpos: Vector2 = lv["pos"]
				var fx_min: float = float(p["x"]) + 3.0
				var fx_max: float = float(p["x"]) + PLAYER_W - 3.0
				var surf_y: float = _get_lever_surface_y(lv, fx_min, fx_max)
				if surf_y < 99999.0:
					var feet_y: float = float(p["y"]) + PLAYER_H
					if float(p["vy"]) >= 0.0 and feet_y >= surf_y - 1.0 and (feet_y - surf_y) <= 15.0 and prev_feet_y <= surf_y + 15.0:
						var cand_y: float = surf_y - PLAYER_H
						var cand_rect: Rect2 = Rect2(float(p["x"]), cand_y, PLAYER_W, PLAYER_H)
						var blocked: bool = false
						for s in world_solids:
							if cand_rect.intersects(s):
								blocked = true
								break
						if not blocked:
							p["y"] = cand_y
							p["vy"] = 0.0
							p["grounded"] = true
					elif feet_y > surf_y + 15.0 and float(p["y"]) < lpos.y - 4.0:
						if bool(lv["state"]):
							p["x"] = lpos.x + FeuerUndWasserLevels.LEVER_ARM_DX + 1.0 - 3.0
						else:
							p["x"] = lpos.x - FeuerUndWasserLevels.LEVER_ARM_DX - 1.0 - PLAYER_W + 3.0
						p["vx"] = 0.0

		# 6. Bodenplatten aktualisieren (Spieler oder Kiste)
		for btn in buttons_state:
			var was_down: bool = bool(btn["pressed"])
			var bpos: Vector2 = btn["pos"]
			var b_rect: Rect2 = Rect2(bpos.x - 18.0, bpos.y - 10.0, 36.0, 12.0)
			var is_down: bool = false
			for p in players:
				var p_feet: Rect2 = Rect2(float(p["x"]), float(p["y"]) + PLAYER_H - 8.0, PLAYER_W, 10.0)
				if p_feet.intersects(b_rect):
					is_down = true
					break
			if not is_down:
				for cr in crates_state:
					var c_feet: Rect2 = Rect2(float(cr["x"]), float(cr["y"]) + float(cr["h"]) - 8.0, float(cr["w"]), 10.0)
					if c_feet.intersects(b_rect):
						is_down = true
						break
			btn["pressed"] = is_down
			if is_down and not was_down:
				events.append("button")

		# 7. Gefahrenbecken pruefen (kleiner fairer Rand von 4px)
		var pools: Array = level_def.get("pools", [])
		for p in players:
			var role: String = str(p["role"])
			var p_hit: Rect2 = Rect2(float(p["x"]) + 3.0, float(p["y"]) + 4.0, PLAYER_W - 6.0, PLAYER_H - 4.0)
			for pool in pools:
				var pr: Rect2 = pool["rect"]
				var safe_pool: Rect2 = Rect2(pr.position.x + 4.0, pr.position.y, maxf(4.0, pr.size.x - 8.0), pr.size.y)
				if p_hit.intersects(safe_pool):
					var ptype: String = str(pool["type"])
					var fatal: bool = (ptype == "poison") or (ptype == "lava" and role == "water") or (ptype == "water" and role == "fire")
					if fatal:
						p["alive"] = false
						respawn_timer = RESPAWN_DELAY
						if ptype == "lava":
							last_death_reason = "Wasser in Lava gefallen!"
						elif ptype == "water":
							last_death_reason = "Feuer im Wasser erloschen!"
						else:
							last_death_reason = "Giftigen Sumpf berührt!"
						events.append("die")
						return events

		# 8. Kristalle einsammeln
		var gems: Array = level_def.get("gems", [])
		for gi in range(gems.size()):
			if gems_collected[gi]:
				continue
			var gm: Dictionary = gems[gi]
			var gpos: Vector2 = gm["pos"]
			var g_rect: Rect2 = Rect2(gpos.x - 10.0, gpos.y - 10.0, 20.0, 20.0)
			for p in players:
				if str(p["role"]) == str(gm["element"]):
					var p_rect: Rect2 = Rect2(float(p["x"]), float(p["y"]), PLAYER_W, PLAYER_H)
					if p_rect.intersects(g_rect):
						gems_collected[gi] = true
						events.append("gem")
						break

		# 9. Ausgangstueren pruefen (erst entriegelt, wenn alle Kristalle gesammelt sind)
		var doors: Dictionary = level_def.get("doors", {})
		var doors_unlocked: bool = are_all_gems_collected()
		var all_at_doors: bool = doors_unlocked and not players.is_empty()
		if doors_unlocked:
			for p in players:
				var role: String = str(p["role"])
				var dpos: Vector2 = doors.get(role, Vector2(-100.0, -100.0))
				var d_rect: Rect2 = Rect2(dpos.x - 18.0, dpos.y - 44.0, 36.0, 44.0)
				var p_rect: Rect2 = Rect2(float(p["x"]), float(p["y"]), PLAYER_W, PLAYER_H)
				var inside: bool = p_rect.intersects(d_rect)
				p["in_door"] = inside
				if not inside:
					all_at_doors = false
		else:
			for p in players:
				p["in_door"] = false

		if all_at_doors:
			door_hold_timer += dt
			if door_hold_timer >= DOOR_HOLD_TIME:
				levels_completed += 1
				if levels_completed >= TOTAL_LEVELS:
					finished_all = true
					clear_banner_timer = 999.0
					events.append("all_clear")
				else:
					clear_banner_timer = CLEAR_BANNER_DURATION
					events.append("level_clear")
		else:
			door_hold_timer = 0.0

		return events

	func serialize_level_static() -> Dictionary:
		var solids_arr: Array = []
		for s in level_def.get("solids", []):
			solids_arr.append([int(s.position.x), int(s.position.y), int(s.size.x), int(s.size.y)])
		var pools_arr: Array = []
		for pool in level_def.get("pools", []):
			var r: Rect2 = pool["rect"]
			pools_arr.append({
				"t": str(pool["type"]),
				"r": [int(r.position.x), int(r.position.y), int(r.size.x), int(r.size.y)]
			})
		var movers_arr: Array = []
		for mv in movers_state:
			var ip: Vector2 = mv.get("inactive_pos", Vector2.ZERO)
			var ap: Vector2 = mv.get("active_pos", ip)
			movers_arr.append({
				"kind": str(mv["kind"]),
				"ch": str(mv["channel"]),
				"w": int(mv["w"]),
				"h": int(mv["h"]),
				"ix": int(ip.x),
				"iy": int(ip.y),
				"ax": int(ap.x),
				"ay": int(ap.y)
			})
		var btns_arr: Array = []
		for btn in buttons_state:
			var bp: Vector2 = btn["pos"]
			btns_arr.append({ "ch": str(btn["channel"]), "x": int(bp.x), "y": int(bp.y) })
		var levers_arr: Array = []
		for lv in levers_state:
			var lp: Vector2 = lv["pos"]
			levers_arr.append({ "ch": str(lv["channel"]), "x": int(lp.x), "y": int(lp.y) })
		var doors: Dictionary = level_def.get("doors", {})
		var df: Vector2 = doors.get("fire", Vector2.ZERO)
		var dw: Vector2 = doors.get("water", Vector2.ZERO)
		var gems_arr: Array = []
		for gm in level_def.get("gems", []):
			var gp: Vector2 = gm["pos"]
			gems_arr.append({ "el": str(gm["element"]), "x": int(gp.x), "y": int(gp.y) })
		var torches_arr: Array = []
		for tp in level_def.get("torches", []):
			torches_arr.append([int(tp.x), int(tp.y)])
		var vines_arr: Array = []
		for vn in level_def.get("vines", []):
			vines_arr.append([int(vn.get("x", 0)), int(vn.get("y", 0)), int(vn.get("len", 20))])

		return {
			"type": "fw_level",
			"level_index": level_index,
			"levels_completed": levels_completed,
			"level_name": str(level_def.get("name", "")),
			"difficulty": str(level_def.get("difficulty", "")),
			"is_solo": is_solo_team,
			"active_solo_index": active_solo_index,
			"solids": solids_arr,
			"pools": pools_arr,
			"movers_meta": movers_arr,
			"buttons_meta": btns_arr,
			"levers_meta": levers_arr,
			"doors": { "fire": [int(df.x), int(df.y)], "water": [int(dw.x), int(dw.y)] },
			"gems_meta": gems_arr,
			"torches": torches_arr,
			"vines": vines_arr
		}

	func serialize_dynamic_state() -> Dictionary:
		var p_arr: Array = []
		for p in players:
			p_arr.append({
				"r": str(p["role"]),
				"n": str(p["name"]),
				"c": str(p["character"]),
				"x": snappedf(float(p["x"]), 0.1),
				"y": snappedf(float(p["y"]), 0.1),
				"vx": int(round(float(p["vx"]))),
				"vy": int(round(float(p["vy"]))),
				"f": int(p["face"]),
				"st": FeuerUndWasserLevels.get_player_anim_code(p),
				"a": bool(p["alive"]),
				"d": bool(p["in_door"])
			})
		var mv_arr: Array = []
		for mv in movers_state:
			mv_arr.append([snappedf(float(mv["x"]), 0.1), snappedf(float(mv["y"]), 0.1)])
		var btn_arr: Array = []
		for btn in buttons_state:
			btn_arr.append(bool(btn["pressed"]))
		var lv_arr: Array = []
		for lv in levers_state:
			lv_arr.append(bool(lv["state"]))
		var cr_arr: Array = []
		for cr in crates_state:
			cr_arr.append([snappedf(float(cr["x"]), 0.1), snappedf(float(cr["y"]), 0.1), int(cr["w"]), int(cr["h"])])
		var gm_arr: Array = []
		for g in gems_collected:
			gm_arr.append(g)

		return {
			"type": "fw_state",
			"lv": level_index,
			"lc": levels_completed,
			"solo_idx": active_solo_index,
			"dead": respawn_timer > 0.0,
			"cleared": clear_banner_timer > 0.0,
			"p": p_arr,
			"m": mv_arr,
			"b": btn_arr,
			"l": lv_arr,
			"c": cr_arr,
			"g": gm_arr,
			"du": are_all_gems_collected()
		}
