extends Control

const LevelsScript = preload("res://scripts/minigames/FeuerUndWasserLevels.gd")
const PANEL_SIDE_STYLE: StyleBox = preload("res://resources/panel_side_style.tres")
const ICON_FIRE: Texture2D = preload("res://assets/ui/icons/pixel/fire.svg")
const ICON_WATER: Texture2D = preload("res://assets/ui/icons/pixel/water.svg")

const SNAPSHOT_INTERVAL: float = 0.05
const SNAPSHOT_KEYFRAME_MS: int = 500
const RESET_COOLDOWN_MS: int = 2000

enum GamePhase {
	INTRO,
	COUNTDOWN,
	PLAYING,
	VICTORY
}

class FeuerWasserTeamCanvas extends Control:
	var sim: FeuerUndWasserLevels.TeamWorldSim = null
	var char_textures: Dictionary = {}
	var char_anim_textures: Dictionary = {}
	var char_outline_textures: Dictionary = {}
	var bg_brick_tex: Texture2D = null
	var stone_block_tex: Texture2D = null
	var anim_time: float = 0.0

	const CHANNEL_COLORS: Dictionary = {
		"purple": Color(0.66, 0.34, 0.98, 1.0),
		"gold": Color(1.0, 0.88, 0.20, 1.0),
		"pink": Color(1.0, 0.38, 0.76, 1.0),
		"white": Color(0.95, 0.95, 0.98, 1.0),
		"beige": Color(0.86, 0.76, 0.58, 1.0)
	}

	func _ready():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

	func _is_border_solid(s: Rect2) -> bool:
		if s.position.x <= 0.5 and s.size.x <= 20.0:
			return true
		if s.position.x + s.size.x >= FeuerUndWasserLevels.WORLD_W - 0.5 and s.size.x <= 20.0:
			return true
		if s.position.y <= 0.5 and s.size.y <= 20.0:
			return true
		return false

	func _is_x_blocked_for_moss(x_pos: float, surface_y: float) -> bool:
		for pool in sim.level_def.get("pools", []):
			var pr: Rect2 = pool["rect"]
			if absf(pr.position.y - (surface_y - 4.0)) <= 8.0 or absf(pr.position.y - surface_y) <= 8.0:
				if x_pos >= pr.position.x - 8.0 and x_pos <= pr.position.x + pr.size.x + 8.0:
					return true
		for btn in sim.buttons_state:
			var bp: Vector2 = btn["pos"]
			if absf(bp.y - surface_y) <= 6.0 and absf(x_pos - bp.x) <= 24.0:
				return true
		for lv in sim.levers_state:
			var lp: Vector2 = lv["pos"]
			if absf(lp.y - surface_y) <= 6.0 and absf(x_pos - lp.x) <= 24.0:
				return true
		var doors: Dictionary = sim.level_def.get("doors", {})
		for dkey in ["fire", "water"]:
			if doors.has(dkey):
				var dp: Vector2 = doors[dkey]
				if absf(dp.y - surface_y) <= 6.0 and absf(x_pos - dp.x) <= 24.0:
					return true
		return false

	func _draw():
		var w: float = size.x
		var h: float = size.y
		if w <= 16.0 or h <= 16.0:
			return

		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.07, 0.065, 0.035, 1.0), true)
		if sim == null or sim.level_def.is_empty():
			return

		var scale_f: float = minf(w / FeuerUndWasserLevels.WORLD_W, h / FeuerUndWasserLevels.WORLD_H)
		var world_draw_w: float = FeuerUndWasserLevels.WORLD_W * scale_f
		var world_draw_h: float = FeuerUndWasserLevels.WORLD_H * scale_f
		var ox: float = (w - world_draw_w) * 0.5
		var oy: float = (h - world_draw_h) * 0.5

		# Welt-Raum-Transformation (800 x 480) fuer konsistente Tempel-Kacheln & Deko
		draw_set_transform(Vector2(ox, oy), 0.0, Vector2(scale_f, scale_f))

		# 1. Warme olivbraune Tempelmauer im Hintergrund
		var world_rect: Rect2 = Rect2(0.0, 0.0, FeuerUndWasserLevels.WORLD_W, FeuerUndWasserLevels.WORLD_H)
		if bg_brick_tex != null:
			draw_texture_rect(bg_brick_tex, world_rect, true, Color.WHITE)
		else:
			draw_rect(world_rect, Color(0.17, 0.155, 0.088, 1.0), true)

		# Dezente innere Kammer-Vignette entlang der Raender
		draw_rect(Rect2(16.0, 16.0, FeuerUndWasserLevels.WORLD_W - 32.0, 14.0), Color(0.04, 0.035, 0.015, 0.22), true)
		draw_rect(Rect2(16.0, 16.0, 14.0, FeuerUndWasserLevels.WORLD_H - 36.0), Color(0.04, 0.035, 0.015, 0.22), true)
		draw_rect(Rect2(FeuerUndWasserLevels.WORLD_W - 30.0, 16.0, 14.0, FeuerUndWasserLevels.WORLD_H - 36.0), Color(0.04, 0.035, 0.015, 0.22), true)

		# 2. Haengende Waldtempel-Ranken
		for vn in sim.level_def.get("vines", []):
			var vx: float = float(vn.get("x", 0.0))
			var vy: float = float(vn.get("y", 0.0))
			var vlen: float = float(vn.get("len", 20.0))
			draw_rect(Rect2(vx - 1.0, vy, 2.0, vlen), Color(0.18, 0.32, 0.13, 0.92), true)
			var ly: float = vy + 4.0
			var side_idx: int = 0
			while ly < vy + vlen - 2.0:
				var lx_off: float = -3.0 if (side_idx % 2 == 0) else 1.0
				var leaf_col: Color = Color(0.27, 0.45, 0.19, 0.92) if (side_idx % 2 == 0) else Color(0.18, 0.32, 0.13, 0.92)
				draw_rect(Rect2(vx + lx_off, ly, 3.0, 2.0), leaf_col, true)
				ly += 5.0
				side_idx += 1

		# 3. Flackernde Wandfackeln
		var torches: Array = sim.level_def.get("torches", [])
		for ti in range(torches.size()):
			var tp: Vector2 = torches[ti]
			var flicker: float = sin(anim_time * 6.0 + float(ti) * 1.7)
			var glow_scale: float = 1.0 + flicker * 0.07
			draw_circle(Vector2(tp.x, tp.y - 6.0), 34.0 * glow_scale, Color(1.0, 0.58, 0.16, 0.065))
			draw_circle(Vector2(tp.x, tp.y - 6.0), 18.0 * glow_scale, Color(1.0, 0.68, 0.24, 0.095))
			# Eisenhalterung & Holzgriff
			draw_rect(Rect2(tp.x - 4.0, tp.y - 1.0, 8.0, 3.0), Color(0.20, 0.18, 0.12, 1.0), true)
			draw_rect(Rect2(tp.x - 1.5, tp.y + 1.0, 3.0, 9.0), Color(0.36, 0.22, 0.09, 1.0), true)
			draw_rect(Rect2(tp.x - 2.5, tp.y - 3.0, 5.0, 3.0), Color(0.26, 0.23, 0.15, 1.0), true)
			# Zweistufige Pixelflamme
			var flame_h: float = 8.0 + flicker * 1.5
			draw_rect(Rect2(tp.x - 3.0, tp.y - 3.0 - flame_h, 6.0, flame_h), Color(1.0, 0.48, 0.11, 0.96), true)
			draw_rect(Rect2(tp.x - 1.5, tp.y - 2.5 - flame_h * 0.65, 3.0, flame_h * 0.65), Color(1.0, 0.90, 0.40, 0.98), true)

		# 4. Schienen-Rillen fuer bewegliche Plattformen & Tore
		for mv in sim.movers_state:
			var ip: Vector2 = mv.get("inactive_pos", Vector2.ZERO)
			var ap: Vector2 = mv.get("active_pos", ip)
			var mw_half: float = float(mv["w"]) * 0.5
			var mh_half: float = float(mv["h"]) * 0.5
			var p_start: Vector2 = Vector2(ip.x + mw_half, ip.y + mh_half)
			var p_end: Vector2 = Vector2(ap.x + mw_half, ap.y + mh_half)
			if p_start.distance_to(p_end) > 2.0:
				draw_line(p_start, p_end, Color(0.24, 0.22, 0.12, 0.85), 5.0)
				draw_line(p_start, p_end, Color(0.10, 0.09, 0.048, 0.90), 3.0)

		# 5. Ausgangstueren (hinter den Charakteren zeichnen)
		var doors: Dictionary = sim.level_def.get("doors", {})
		var doors_unlocked: bool = sim.are_all_gems_collected()
		_draw_door(doors.get("fire", Vector2.ZERO), true, doors_unlocked)
		_draw_door(doors.get("water", Vector2.ZERO), false, doors_unlocked)

		# 6. Solide Tempelbloecke im Original Fireboy & Watergirl Olivgold-Look
		var solids: Array = sim.level_def.get("solids", [])
		for si in range(solids.size()):
			var s: Rect2 = solids[si]
			var is_border: bool = _is_border_solid(s)
			var tint: Color = Color(0.76, 0.74, 0.70, 1.0) if is_border else Color.WHITE
			if stone_block_tex != null:
				draw_texture_rect(stone_block_tex, s, true, tint)
			else:
				draw_rect(s, Color(0.45, 0.41, 0.23, 1.0) * tint, true)

			# Unterkanten-Schatten
			var bot_h: float = minf(3.0, s.size.y)
			draw_rect(Rect2(s.position.x, s.position.y + s.size.y - bot_h, s.size.x, bot_h), Color(0.18, 0.16, 0.08, 0.65), true)

			# Begehbare Oberkante mit hellem Sonnensimsen & dezenten Moosbuescheln
			if s.position.y > 16.0 and s.size.x >= 40.0:
				draw_rect(Rect2(s.position.x, s.position.y, s.size.x, minf(2.0, s.size.y)), Color(0.68, 0.64, 0.36, 1.0), true)
				if s.size.y >= 4.0:
					draw_rect(Rect2(s.position.x, s.position.y + 2.0, s.size.x, 1.0), Color(0.54, 0.50, 0.28, 1.0), true)
					draw_rect(Rect2(s.position.x, s.position.y + 3.0, s.size.x, 1.0), Color(0.26, 0.24, 0.12, 1.0), true)

				var mx: float = s.position.x + 14.0
				var tuft_idx: int = 0
				while mx < s.position.x + s.size.x - 16.0:
					var tw_moss: float = 5.0 if (tuft_idx % 2 == 0) else 7.0
					if not _is_x_blocked_for_moss(mx + tw_moss * 0.5, s.position.y):
						draw_rect(Rect2(mx, s.position.y - 1.5, tw_moss, 2.5), Color(0.28, 0.51, 0.18, 1.0), true)
						draw_rect(Rect2(mx + 1.0, s.position.y - 2.5, maxf(2.0, tw_moss - 2.0), 1.5), Color(0.40, 0.67, 0.25, 1.0), true)
					mx += 38.0 + float((si * 13 + tuft_idx * 17) % 24)
					tuft_idx += 1

			draw_rect(s, Color(0.12, 0.11, 0.055, 1.0), false, 1.5)

		# 7. Gefahrenbecken (Lava, Wasser, Gift) mit Steineinfassung & Partikeln
		var pools: Array = sim.level_def.get("pools", [])
		for pi_pool in range(pools.size()):
			var pool: Dictionary = pools[pi_pool]
			var pr: Rect2 = pool["rect"]
			var ptype: String = str(pool["type"])
			var deep_col: Color = Color(0.10, 0.45, 0.13, 0.96)
			var mid_col: Color = Color(0.24, 0.78, 0.18, 0.96)
			var crest_col: Color = Color(0.70, 1.0, 0.30, 0.98)
			var glow_col: Color = Color(0.32, 0.95, 0.28, 0.14)
			if ptype == "lava":
				deep_col = Color(0.71, 0.11, 0.03, 0.98)
				mid_col = Color(0.96, 0.31, 0.08, 0.96)
				crest_col = Color(1.0, 0.82, 0.24, 0.98)
				glow_col = Color(1.0, 0.42, 0.10, 0.16)
			elif ptype == "water":
				deep_col = Color(0.05, 0.33, 0.68, 0.96)
				mid_col = Color(0.13, 0.58, 0.95, 0.96)
				crest_col = Color(0.60, 0.92, 1.0, 0.98)
				glow_col = Color(0.25, 0.78, 1.0, 0.14)

			# Ambient-Schimmer ueber dem Becken
			draw_rect(Rect2(pr.position.x, pr.position.y - 10.0, pr.size.x, 10.0), glow_col, true)
			# Steinbecken-Rand links, rechts und unten
			var rim_col: Color = Color(0.16, 0.145, 0.075, 1.0)
			draw_rect(Rect2(pr.position.x - 2.0, pr.position.y, 2.0, pr.size.y + 2.0), rim_col, true)
			draw_rect(Rect2(pr.position.x + pr.size.x, pr.position.y, 2.0, pr.size.y + 2.0), rim_col, true)
			draw_rect(Rect2(pr.position.x - 2.0, pr.position.y + pr.size.y, pr.size.x + 4.0, 2.0), rim_col, true)

			# Drei Fluessigkeitsschichten
			draw_rect(pr, deep_col, true)
			draw_rect(Rect2(pr.position.x, pr.position.y, pr.size.x, pr.size.y * 0.55), mid_col, true)

			var seg_w: float = 10.0
			var sx: float = pr.position.x
			var seg_idx: int = 0
			while sx < pr.position.x + pr.size.x:
				var sw: float = minf(seg_w, pr.position.x + pr.size.x - sx)
				var bob: float = sin(anim_time * 5.0 + float(seg_idx) * 0.9 + float(pi_pool)) * 1.4
				draw_rect(Rect2(sx, pr.position.y + bob, sw, 2.5), crest_col, true)
				sx += seg_w
				seg_idx += 1

			# Kleine aufsteigende Blasen/Funken
			var bubble_count: int = clampi(int(pr.size.x / 50.0), 2, 4)
			for bi in range(bubble_count):
				var frac: float = (float(bi) + 0.5) / float(bubble_count)
				var bx_b: float = pr.position.x + pr.size.x * frac + sin(anim_time * 2.5 + float(bi) * 2.1) * 4.0
				var phase: float = fmod(anim_time * 0.9 + float(bi) * 0.37 + float(pi_pool) * 0.19, 1.0)
				var by_b: float = pr.position.y - 2.0 - phase * 9.0
				var bcol: Color = crest_col
				bcol.a = (1.0 - phase) * 0.9
				draw_rect(Rect2(bx_b, by_b, 2.0, 2.0), bcol, true)

		# 8. Aufzuege & Tore (Bronze-Stein mit Messingnieten & Kanalbalken)
		for mv in sim.movers_state:
			var ch: String = str(mv["channel"])
			var ch_col: Color = CHANNEL_COLORS.get(ch, Color(0.95, 0.8, 0.3))
			var mr: Rect2 = Rect2(float(mv["x"]), float(mv["y"]), float(mv["w"]), float(mv["h"]))
			draw_rect(mr, Color(0.28, 0.25, 0.16, 1.0), true)
			draw_rect(mr, Color(0.11, 0.10, 0.05, 1.0), false, 1.5)
			if mr.size.x >= mr.size.y:
				var inset_h: float = maxf(4.0, mr.size.y - 8.0)
				var inset_r: Rect2 = Rect2(mr.position.x + 6.0, mr.position.y + (mr.size.y - inset_h) * 0.5, maxf(4.0, mr.size.x - 12.0), inset_h)
				draw_rect(inset_r, ch_col, true)
				draw_rect(Rect2(inset_r.position.x, inset_r.position.y, inset_r.size.x, minf(2.0, inset_r.size.y)), ch_col.lightened(0.35), true)
			else:
				var inset_w: float = maxf(4.0, mr.size.x - 8.0)
				var inset_r: Rect2 = Rect2(mr.position.x + (mr.size.x - inset_w) * 0.5, mr.position.y + 6.0, inset_w, maxf(4.0, mr.size.y - 12.0))
				draw_rect(inset_r, ch_col, true)
				draw_rect(Rect2(inset_r.position.x, inset_r.position.y, minf(2.0, inset_r.size.x), inset_r.size.y), ch_col.lightened(0.35), true)
			# Messing-Nieten in den Ecken
			var rivet_col: Color = Color(0.62, 0.56, 0.33, 1.0)
			draw_rect(Rect2(mr.position.x + 2.0, mr.position.y + 2.0, 2.0, 2.0), rivet_col, true)
			draw_rect(Rect2(mr.position.x + mr.size.x - 4.0, mr.position.y + 2.0, 2.0, 2.0), rivet_col, true)
			draw_rect(Rect2(mr.position.x + 2.0, mr.position.y + mr.size.y - 4.0, 2.0, 2.0), rivet_col, true)
			draw_rect(Rect2(mr.position.x + mr.size.x - 4.0, mr.position.y + mr.size.y - 4.0, 2.0, 2.0), rivet_col, true)

		# 9. Bodenplatten (Steinsockel + leuchtende Druckplatte)
		for btn in sim.buttons_state:
			var ch_col: Color = CHANNEL_COLORS.get(str(btn["channel"]), Color(0.95, 0.8, 0.3))
			var bp: Vector2 = btn["pos"]
			var is_down: bool = bool(btn["pressed"])
			var ped_r: Rect2 = Rect2(bp.x - 18.0, bp.y - 3.5, 36.0, 3.5)
			draw_rect(ped_r, Color(0.30, 0.27, 0.16, 1.0), true)
			draw_rect(ped_r, Color(0.11, 0.10, 0.05, 1.0), false, 1.2)
			var pad_h: float = 3.0 if is_down else 6.5
			var pad_r: Rect2 = Rect2(bp.x - 15.0, bp.y - 3.0 - pad_h, 30.0, pad_h)
			draw_rect(pad_r, ch_col, true)
			draw_rect(Rect2(pad_r.position.x, pad_r.position.y, pad_r.size.x, 1.5), ch_col.lightened(0.35), true)
			draw_rect(pad_r, Color(0.08, 0.07, 0.04, 1.0), false, 1.2)

		# 10. Hebel (Tempel-Sockel + gekippter Hebelarm + leuchtender Griff)
		for lv in sim.levers_state:
			var ch_col: Color = CHANNEL_COLORS.get(str(lv["channel"]), Color(0.95, 0.8, 0.3))
			var lp: Vector2 = lv["pos"]
			var bx: float = lp.x
			var by: float = lp.y
			var is_on: bool = bool(lv["state"])
			var base_r: Rect2 = Rect2(bx - 11.0, by - 5.0, 22.0, 5.0)
			draw_rect(base_r, Color(0.33, 0.30, 0.18, 1.0), true)
			draw_rect(base_r, Color(0.11, 0.10, 0.05, 1.0), false, 1.4)
			draw_rect(Rect2(bx - 1.0, by - 3.5, 2.0, 2.0), Color(0.68, 0.62, 0.36, 1.0), true)
			var base_pt: Vector2 = Vector2(bx + (-2.0 if is_on else 2.0), by - 4.0)
			var tip_pt: Vector2 = Vector2(bx + (FeuerUndWasserLevels.LEVER_ARM_DX if is_on else -FeuerUndWasserLevels.LEVER_ARM_DX), by - FeuerUndWasserLevels.LEVER_ARM_H)
			draw_line(base_pt, tip_pt, Color(0.11, 0.10, 0.05, 1.0), 6.0)
			draw_line(base_pt, tip_pt, ch_col, 4.0)
			draw_circle(tip_pt, 4.5, ch_col.lightened(0.25))
			draw_circle(tip_pt + Vector2(-1.2, -1.2), 1.3, Color(1.0, 1.0, 1.0, 0.85))

		# 11. Holzkisten mit Planken, Kreuzstrebe & Eisenbeschlaegen
		for cr in sim.crates_state:
			var cr_rect: Rect2 = Rect2(float(cr["x"]), float(cr["y"]), float(cr["w"]), float(cr["h"]))
			draw_rect(cr_rect, Color(0.56, 0.37, 0.17, 1.0), true)
			draw_rect(Rect2(cr_rect.position.x, cr_rect.position.y, cr_rect.size.x, 3.0), Color(0.69, 0.47, 0.24, 1.0), true)
			draw_rect(Rect2(cr_rect.position.x, cr_rect.position.y + cr_rect.size.y - 3.0, cr_rect.size.x, 3.0), Color(0.36, 0.22, 0.09, 1.0), true)
			var mid_y_c: float = cr_rect.position.y + cr_rect.size.y * 0.5
			draw_line(Vector2(cr_rect.position.x + 2.0, mid_y_c), Vector2(cr_rect.position.x + cr_rect.size.x - 2.0, mid_y_c), Color(0.36, 0.22, 0.09, 0.75), 1.2)
			draw_line(cr_rect.position + Vector2(3.0, 3.0), cr_rect.position + cr_rect.size - Vector2(3.0, 3.0), Color(0.42, 0.26, 0.11, 1.0), 2.2)
			draw_line(Vector2(cr_rect.position.x + cr_rect.size.x - 3.0, cr_rect.position.y + 3.0), Vector2(cr_rect.position.x + 3.0, cr_rect.position.y + cr_rect.size.y - 3.0), Color(0.42, 0.26, 0.11, 1.0), 2.2)
			var corner_col: Color = Color(0.20, 0.18, 0.13, 1.0)
			var brass_col: Color = Color(0.75, 0.66, 0.38, 1.0)
			for c_off in [Vector2(0.0, 0.0), Vector2(cr_rect.size.x - 5.0, 0.0), Vector2(0.0, cr_rect.size.y - 5.0), Vector2(cr_rect.size.x - 5.0, cr_rect.size.y - 5.0)]:
				draw_rect(Rect2(cr_rect.position + c_off, Vector2(5.0, 5.0)), corner_col, true)
				draw_rect(Rect2(cr_rect.position + c_off + Vector2(1.5, 1.5), Vector2(2.0, 2.0)), brass_col, true)
			draw_rect(cr_rect, Color(0.14, 0.09, 0.03, 1.0), false, 1.8)

		# 12. Facettierte funkelnde Kristalle (Feuer & Wasser Diamanten)
		var gems: Array = sim.level_def.get("gems", [])
		for gi in range(gems.size()):
			if gi < sim.gems_collected.size() and sim.gems_collected[gi]:
				continue
			var gm: Dictionary = gems[gi]
			var gp: Vector2 = gm["pos"]
			var is_fire_gem: bool = (str(gm["element"]) == "fire")
			var g_body: Color = Color(1.0, 0.25, 0.13, 1.0) if is_fire_gem else Color(0.18, 0.77, 1.0, 1.0)
			var g_hi: Color = Color(1.0, 0.72, 0.53, 1.0) if is_fire_gem else Color(0.76, 0.96, 1.0, 1.0)
			var g_sh: Color = Color(0.65, 0.09, 0.03, 1.0) if is_fire_gem else Color(0.05, 0.43, 0.72, 1.0)
			var glow_gem: Color = g_body
			glow_gem.a = 0.22
			var gx_c: float = gp.x
			var gy_c: float = gp.y + sin(anim_time * 4.0 + float(gi)) * 2.5
			var r_d: float = 7.8
			draw_circle(Vector2(gx_c, gy_c), 10.5, glow_gem)
			var p_top: Vector2 = Vector2(gx_c, gy_c - r_d)
			var p_right: Vector2 = Vector2(gx_c + r_d * 0.82, gy_c)
			var p_bot: Vector2 = Vector2(gx_c, gy_c + r_d)
			var p_left: Vector2 = Vector2(gx_c - r_d * 0.82, gy_c)
			var p_center: Vector2 = Vector2(gx_c, gy_c)
			# Dunkle Kontur
			var out_pts: PackedVector2Array = PackedVector2Array([
				p_top + Vector2(0.0, -1.3),
				p_right + Vector2(1.3, 0.0),
				p_bot + Vector2(0.0, 1.3),
				p_left + Vector2(-1.3, 0.0)
			])
			draw_colored_polygon(out_pts, Color(0.09, 0.08, 0.04, 1.0))
			# Facetten
			draw_colored_polygon(PackedVector2Array([p_top, p_center, p_left]), g_hi)
			draw_colored_polygon(PackedVector2Array([p_top, p_right, p_center]), g_body)
			draw_colored_polygon(PackedVector2Array([p_left, p_center, p_bot]), g_body)
			draw_colored_polygon(PackedVector2Array([p_right, p_bot, p_center]), g_sh)
			var glint_alpha: float = 0.55 + 0.45 * sin(anim_time * 6.5 + float(gi) * 1.9)
			draw_rect(Rect2(gx_c - 2.5, gy_c - 4.0, 2.0, 2.0), Color(1.0, 1.0, 1.0, glint_alpha), true)

		# Zurueck in Bildschirm-Koordinaten fuer gestochen scharfe Charaktere & UI-Texte
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Spieler (mit eigenem Pixel-Charakter + Pixel-Art-Stroke)
		var font: Font = get_theme_default_font()
		if font == null:
			font = ThemeDB.fallback_font
		for pi in range(sim.players.size()):
			var p: Dictionary = sim.players[pi]
			var px: float = ox + float(p["x"]) * scale_f
			var py: float = oy + float(p["y"]) * scale_f
			var pw: float = FeuerUndWasserLevels.PLAYER_W * scale_f
			var ph: float = FeuerUndWasserLevels.PLAYER_H * scale_f
			var role: String = str(p["role"])
			var is_fire: bool = (role == "fire")
			var aura_col: Color = Color(1.0, 0.45, 0.16, 1.0) if is_fire else Color(0.22, 0.78, 1.0, 1.0)

			var sprite_size: float = ph * 1.18
			var cx: float = px + pw * 0.5
			var dst_y: float = py + ph - sprite_size
			var sprite_cy: float = dst_y + sprite_size * 0.5
			var char_name: String = str(p["character"])
			var tex: Texture2D = _resolve_player_texture(p, char_name)
			var face_sign: float = 1.0 if int(p["face"]) >= 0 else -1.0
			var is_solo_active: bool = (not sim.is_solo_team) or (pi == sim.active_solo_index)

			draw_set_transform(Vector2(cx, sprite_cy), 0.0, Vector2(face_sign, 1.0))

			if not bool(p["alive"]):
				var dead_out: Texture2D = char_outline_textures.get(tex, null) if tex != null else null
				if dead_out != null and tex != null:
					var dtw_f: float = maxf(1.0, float(tex.get_width()))
					var dth_f: float = maxf(1.0, float(tex.get_height()))
					var dout_w: float = sprite_size * (float(dead_out.get_width()) / dtw_f)
					var dout_h: float = sprite_size * (float(dead_out.get_height()) / dth_f)
					draw_texture_rect(dead_out, Rect2(-dout_w * 0.5, -dout_h * 0.5, dout_w, dout_h), false, Color(1.0, 0.25, 0.2, 0.55))
				else:
					draw_rect(Rect2(-pw * 0.5, -ph * 0.5, pw, ph), Color(1.0, 0.25, 0.2, 0.55), true)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				continue

			if tex != null:
				var out_tex: Texture2D = char_outline_textures.get(tex, null)
				var stroke_col: Color = aura_col
				stroke_col.a = 1.0 if is_solo_active else 0.42
				if out_tex != null:
					var tw_f: float = maxf(1.0, float(tex.get_width()))
					var th_f: float = maxf(1.0, float(tex.get_height()))
					var out_w: float = sprite_size * (float(out_tex.get_width()) / tw_f)
					var out_h: float = sprite_size * (float(out_tex.get_height()) / th_f)
					draw_texture_rect(out_tex, Rect2(-out_w * 0.5, -out_h * 0.5, out_w, out_h), false, stroke_col)
				var sprite_mod: Color = Color.WHITE if is_solo_active else Color(0.80, 0.84, 0.92, 0.85)
				draw_texture_rect(tex, Rect2(-sprite_size * 0.5, -sprite_size * 0.5, sprite_size, sprite_size), false, sprite_mod)
			else:
				draw_rect(Rect2(-pw * 0.5, -ph * 0.5, pw, ph), aura_col, true)

			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

			if font != null:
				var name_fs: int = clampi(int(round(12.0 * scale_f)), 10, 18)
				var label_txt: String = str(p["name"])
				if sim.is_solo_team:
					label_txt = "FEUER" if is_fire else "WASSER"
				var tw: float = maxf(60.0, 96.0 * scale_f)
				var tpos: Vector2 = Vector2(cx - tw * 0.5, dst_y - 5.0 * scale_f)
				draw_string_outline(font, tpos, label_txt, HORIZONTAL_ALIGNMENT_CENTER, tw, name_fs, 4, Color(0.04, 0.04, 0.06, 0.96))
				draw_string(font, tpos, label_txt, HORIZONTAL_ALIGNMENT_CENTER, tw, name_fs, aura_col.lightened(0.35))

		# Tot / Level-Clear Overlays auf dem Team-Viewport
		if sim.respawn_timer > 0.0:
			draw_rect(Rect2(ox, oy, world_draw_w, world_draw_h), Color(0.25, 0.04, 0.04, 0.45), true)
			if font != null:
				var msg_fs: int = clampi(int(round(22.0 * scale_f)), 14, 34)
				var msg_pos: Vector2 = Vector2(ox, oy + world_draw_h * 0.5)
				draw_string_outline(font, msg_pos, sim.last_death_reason, HORIZONTAL_ALIGNMENT_CENTER, world_draw_w, msg_fs, 6, Color(0.04, 0.04, 0.06, 0.98))
				draw_string(font, msg_pos, sim.last_death_reason, HORIZONTAL_ALIGNMENT_CENTER, world_draw_w, msg_fs, Color(1.0, 0.45, 0.45, 1.0))
		elif sim.clear_banner_timer > 0.0:
			draw_rect(Rect2(ox, oy, world_draw_w, world_draw_h), Color(0.04, 0.22, 0.12, 0.45), true)
			if font != null:
				var clr_fs: int = clampi(int(round(26.0 * scale_f)), 16, 40)
				var clr_txt: String = "ALLE 3 LEVEL GESCHAFFT!" if sim.finished_all else ("LEVEL %d GESCHAFFT!" % sim.levels_completed)
				var clr_pos: Vector2 = Vector2(ox, oy + world_draw_h * 0.5)
				draw_string_outline(font, clr_pos, clr_txt, HORIZONTAL_ALIGNMENT_CENTER, world_draw_w, clr_fs, 6, Color(0.04, 0.04, 0.06, 0.98))
				draw_string(font, clr_pos, clr_txt, HORIZONTAL_ALIGNMENT_CENTER, world_draw_w, clr_fs, Color(0.45, 1.0, 0.58, 1.0))

	func _resolve_player_texture(p: Dictionary, char_name: String) -> Texture2D:
		var key: String = char_name.to_lower().strip_edges()
		if key.is_empty() or key == "unknown" or key == "cedi":
			key = "cedric"
		if char_anim_textures.has(key):
			var anim_dict: Dictionary = char_anim_textures[key]
			var code: String = FeuerUndWasserLevels.get_player_anim_code(p)
			if code == "j":
				var jframes: Array = anim_dict.get("jump", [])
				if not jframes.is_empty():
					return jframes[0]
			elif code == "r":
				var rframes: Array = anim_dict.get("run", [])
				if not rframes.is_empty():
					var ridx: int = int(floor(anim_time * 8.0)) % rframes.size()
					return rframes[ridx]
			else:
				var iframes: Array = anim_dict.get("idle", [])
				if not iframes.is_empty():
					var iidx: int = int(floor(anim_time * 2.0)) % iframes.size()
					return iframes[iidx]
		return char_textures.get(char_name, null)

	func _draw_door(door_pos: Vector2, is_fire: bool, is_unlocked: bool):
		var dw: float = 38.0
		var dh: float = 48.0
		var dx: float = door_pos.x - 19.0
		var dy: float = door_pos.y - 48.0
		var stone_body: Color = Color(0.48, 0.44, 0.27, 1.0)
		var stone_hi: Color = Color(0.62, 0.58, 0.36, 1.0)
		var stone_sh: Color = Color(0.30, 0.27, 0.16, 1.0)
		var stone_out: Color = Color(0.12, 0.11, 0.055, 1.0)
		var elem_col: Color = Color(1.0, 0.40, 0.13, 1.0) if is_fire else Color(0.16, 0.72, 1.0, 1.0)

		# Gestufter Steinbogen (Original Forest Temple Form)
		var cap_r: Rect2 = Rect2(dx + 5.0, dy, dw - 10.0, 5.0)
		var mid_r: Rect2 = Rect2(dx + 2.0, dy + 4.0, dw - 4.0, 5.0)
		var body_r: Rect2 = Rect2(dx, dy + 8.0, dw, dh - 8.0)
		draw_rect(body_r, stone_body, true)
		draw_rect(mid_r, stone_body, true)
		draw_rect(cap_r, stone_body, true)
		draw_rect(Rect2(cap_r.position.x, cap_r.position.y, cap_r.size.x, 1.5), stone_hi, true)
		draw_rect(Rect2(dx, dy + 8.0, 2.0, dh - 8.0), stone_hi, true)
		draw_rect(Rect2(dx + dw - 2.0, dy + 8.0, 2.0, dh - 8.0), stone_sh, true)
		draw_rect(body_r, stone_out, false, 1.4)
		draw_rect(mid_r, stone_out, false, 1.2)
		draw_rect(cap_r, stone_out, false, 1.2)

		# Leuchtender Element-Zierstreifen im Bogensturz
		draw_rect(Rect2(dx + 7.0, dy + 5.0, dw - 14.0, 3.0), elem_col if is_unlocked else elem_col.darkened(0.45), true)

		var inner_x: float = dx + 5.5
		var inner_y: float = dy + 11.0
		var inner_w: float = dw - 11.0
		var inner_h: float = dh - 11.0

		if is_unlocked:
			var pulse: float = 0.75 + 0.25 * sin(anim_time * 4.2)
			var inner_col: Color = Color(0.17, 0.06, 0.02, 1.0) if is_fire else Color(0.03, 0.12, 0.22, 1.0)
			draw_rect(Rect2(inner_x, inner_y, inner_w, inner_h), inner_col, true)
			var rim_c: Color = elem_col
			rim_c.a = pulse
			draw_rect(Rect2(inner_x, inner_y, inner_w, inner_h), rim_c, false, 1.6)
			var emblem_tex: Texture2D = ICON_FIRE if is_fire else ICON_WATER
			var esz: float = 18.0
			draw_texture_rect(emblem_tex, Rect2(dx + (dw - esz) * 0.5, inner_y + (inner_h - esz) * 0.5, esz, esz), false, Color.WHITE)
		else:
			draw_rect(Rect2(inner_x, inner_y, inner_w, inner_h), Color(0.10, 0.09, 0.055, 1.0), true)
			var bar_col: Color = Color(0.31, 0.29, 0.22, 1.0)
			var bar_hi: Color = Color(0.47, 0.45, 0.35, 1.0)
			var bar_w: float = 2.0
			for bi in range(1, 4):
				var bx_bar: float = inner_x + inner_w * (float(bi) / 4.0) - bar_w * 0.5
				draw_rect(Rect2(bx_bar, inner_y, bar_w, inner_h), bar_col, true)
				draw_rect(Rect2(bx_bar, inner_y, 1.0, inner_h), bar_hi, true)
			draw_rect(Rect2(inner_x, inner_y + inner_h * 0.38, inner_w, bar_w), bar_col, true)

			# Goldener Tempel-Vorhaengeschloss in Tuer-Mitte
			var lock_cx: float = dx + dw * 0.5
			var lock_cy: float = inner_y + inner_h * 0.56
			var body_w: float = 12.0
			var body_h: float = 10.0
			var shackle_w: float = 8.0
			var shackle_h: float = 6.0
			var shackle_r: Rect2 = Rect2(lock_cx - shackle_w * 0.5, lock_cy - body_h * 0.5 - shackle_h + 1.0, shackle_w, shackle_h)
			draw_rect(shackle_r, Color(0.78, 0.80, 0.72, 1.0), false, 2.0)
			var lock_r: Rect2 = Rect2(lock_cx - body_w * 0.5, lock_cy - body_h * 0.5, body_w, body_h)
			draw_rect(lock_r, Color(0.95, 0.78, 0.24, 1.0), true)
			draw_rect(lock_r, Color(0.08, 0.07, 0.04, 1.0), false, 1.2)
			draw_rect(Rect2(lock_cx - 1.5, lock_cy - 1.5, 3.0, 4.0), Color(0.08, 0.09, 0.12, 1.0), true)

var current_phase: GamePhase = GamePhase.INTRO
var countdown_timer: float = 3.0
var countdown_text: String = "3"
var _countdown_tween: Tween = null
var _snapshot_timer: float = 0.0
var _last_team_snapshot_json: Dictionary = {} # { team_idx: String }
var _last_team_snapshot_ms: Dictionary = {} # { team_idx: int }
var _team_sfx_cd: Dictionary = {} # { "team_idx:sfx": ticks_msec }

var teams_cache: Array = []
var team_sims: Array = [] # Array[FeuerUndWasserLevels.TeamWorldSim]
var team_ui_cards: Array[Dictionary] = []
var player_to_team_idx: Dictionary = {} # { player_id: int }
var _char_anim_textures: Dictionary = {} # { char_key_lower: { "idle": [...], "run": [...], "jump": [...] } }
var _char_outline_textures: Dictionary = {} # { Texture2D: ImageTexture }
var _temple_bg_tex: ImageTexture = null
var _temple_stone_tex: ImageTexture = null
var _is_exiting: bool = false

@onready var bg_tilemap = get_node_or_null("BackgroundTileMap")
@onready var gameplay_bg = get_node_or_null("gameplay_bg")
@onready var gameplay_dim = get_node_or_null("gameplay_dim")
@onready var pixel_back_btn = get_node_or_null("PixelBackButton")

@onready var intro_container = $IntroContainer
@onready var start_game_button = $IntroContainer/VBox/StartGameButton

@onready var gameplay_container = $GameplayContainer
@onready var score_container = $GameplayContainer/GameMargin/MainVBox/ScoreContainer
@onready var team_grid = $GameplayContainer/GameMargin/MainVBox/TeamGrid
@onready var countdown_label = $GameplayContainer/CountdownLabel
@onready var winner_overlay = get_node_or_null("MinigameWinnerOverlay")

func _ready():
	AudioManager.play_music("feuer_und_wasser")
	randomize()

	_temple_bg_tex = _create_temple_bg_texture()
	_temple_stone_tex = _create_temple_stone_texture()
	_load_character_anim_textures()
	_init_teams()
	_connect_buttons_sfx(self)

	NetworkManager.message_received.connect(_on_network_message)
	NetworkManager.client_connected.connect(_on_client_connected)

	if start_game_button:
		start_game_button.pressed.connect(_on_start_game_pressed)

	if bg_tilemap:
		bg_tilemap.visible = true
	if gameplay_bg:
		gameplay_bg.visible = false
	if gameplay_dim:
		gameplay_dim.visible = false

	intro_container.visible = true
	gameplay_container.visible = false
	if countdown_label:
		countdown_label.visible = false
	if winner_overlay:
		winner_overlay.visible = false
	if pixel_back_btn:
		pixel_back_btn.visible = true

	_setup_intro_scroll()

	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Feuer & Wasser",
		"message": "Lest die Regeln! Gleich geht es los."
	})

func _exit_tree():
	_is_exiting = true
	if _countdown_tween and _countdown_tween.is_valid():
		_countdown_tween.kill()
	if NetworkManager.message_received.is_connected(_on_network_message):
		NetworkManager.message_received.disconnect(_on_network_message)
	if NetworkManager.client_connected.is_connected(_on_client_connected):
		NetworkManager.client_connected.disconnect(_on_client_connected)

func _load_anim_tex_safe(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var res: Resource = load(res_path)
		if res is Texture2D:
			return res
	var global_p: String = ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(global_p):
		var img: Image = Image.load_from_file(global_p)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null

func _create_outline_texture(tex: Texture2D) -> ImageTexture:
	if tex == null:
		return null
	if _char_outline_textures.has(tex):
		return _char_outline_textures[tex]
	var src: Image = tex.get_image()
	if src == null or src.is_empty():
		return null
	var img: Image = src.duplicate() as Image
	if img.is_compressed():
		img.decompress()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var sw: int = img.get_width()
	var sh: int = img.get_height()
	var out_img: Image = Image.create(sw + 2, sh + 2, false, Image.FORMAT_RGBA8)
	out_img.fill(Color(0.0, 0.0, 0.0, 0.0))
	for y in range(sh):
		for x in range(sw):
			if img.get_pixel(x, y).a > 0.1:
				for dy in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						out_img.set_pixel(x + 1 + dx, y + 1 + dy, Color(1.0, 1.0, 1.0, 1.0))
	var out_tex: ImageTexture = ImageTexture.create_from_image(out_img)
	_char_outline_textures[tex] = out_tex
	return out_tex

func _load_character_anim_textures():
	_char_anim_textures.clear()
	_char_outline_textures.clear()
	var keys: Array[String] = [
		"aaron", "anna", "cedric", "fenna", "finnja", "halank", "ida", "jan", "janek", "joshua", "leonie",
		"lia", "luca", "marius", "mikka", "miles", "paul", "philippe", "simon", "timo", "yannick"
	]
	for k in keys:
		var base: String = "res://assets/characters/" + k
		var i1: Texture2D = _load_anim_tex_safe(base + "/idle/spr_" + k + "_idle_1.png")
		var i2: Texture2D = _load_anim_tex_safe(base + "/idle/spr_" + k + "_idle_2.png")
		var r1: Texture2D = _load_anim_tex_safe(base + "/run/spr_" + k + "_run_1.png")
		var r2: Texture2D = _load_anim_tex_safe(base + "/run/spr_" + k + "_run_2.png")
		var r3: Texture2D = _load_anim_tex_safe(base + "/run/spr_" + k + "_run_3.png")
		var j1: Texture2D = _load_anim_tex_safe(base + "/jump/spr_" + k + "_jump.png")

		var idle_arr: Array[Texture2D] = []
		if i1 != null:
			idle_arr.append(i1)
			_create_outline_texture(i1)
		if i2 != null:
			idle_arr.append(i2)
			_create_outline_texture(i2)

		var run_arr: Array[Texture2D] = []
		if r1 != null:
			run_arr.append(r1)
			_create_outline_texture(r1)
		if r2 != null:
			run_arr.append(r2)
			_create_outline_texture(r2)
		if r3 != null:
			run_arr.append(r3)
			_create_outline_texture(r3)
		if r2 != null:
			run_arr.append(r2)

		var jump_arr: Array[Texture2D] = []
		if j1 != null:
			jump_arr.append(j1)
			_create_outline_texture(j1)

		_char_anim_textures[k] = {
			"idle": idle_arr,
			"run": run_arr,
			"jump": jump_arr
		}

	for fallback_tex in NetworkManager.character_textures.values():
		if fallback_tex is Texture2D:
			_create_outline_texture(fallback_tex)

func _create_temple_bg_texture() -> ImageTexture:
	var w: int = 64
	var h: int = 64
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var shades: Array[Color] = [
		Color(0.16, 0.145, 0.082, 1.0),
		Color(0.19, 0.173, 0.098, 1.0),
		Color(0.14, 0.128, 0.072, 1.0),
		Color(0.21, 0.19, 0.108, 1.0)
	]
	var mortar: Color = Color(0.09, 0.08, 0.042, 1.0)
	var bevel: Color = Color(0.25, 0.228, 0.13, 1.0)
	var moss: Color = Color(0.16, 0.26, 0.11, 1.0)
	for y in range(h):
		var row: int = y / 16
		var ly: int = y % 16
		var x_shift: int = 16 if (row % 2 == 1) else 0
		for x in range(w):
			var sx: int = (x + x_shift) % w
			var col_idx: int = sx / 32
			var lx: int = sx % 32
			if ly == 15 or lx == 31:
				img.set_pixel(x, y, mortar)
			elif ly == 0 or lx == 0:
				img.set_pixel(x, y, bevel)
			else:
				var brick_hash: int = (row * 7 + col_idx * 13) % shades.size()
				var base_c: Color = shades[brick_hash]
				var px_hash: int = (x * 37 + y * 91 + row * 19) % 47
				if px_hash == 0:
					img.set_pixel(x, y, moss)
				elif px_hash < 5:
					img.set_pixel(x, y, base_c.darkened(0.08))
				elif px_hash > 42:
					img.set_pixel(x, y, base_c.lightened(0.07))
				else:
					img.set_pixel(x, y, base_c)
	return ImageTexture.create_from_image(img)

func _create_temple_stone_texture() -> ImageTexture:
	var w: int = 64
	var h: int = 32
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var shades: Array[Color] = [
		Color(0.43, 0.40, 0.22, 1.0),
		Color(0.48, 0.44, 0.25, 1.0),
		Color(0.39, 0.36, 0.20, 1.0),
		Color(0.51, 0.47, 0.27, 1.0)
	]
	var bevel_hi: Color = Color(0.62, 0.58, 0.34, 1.0)
	var bevel_sh: Color = Color(0.24, 0.22, 0.11, 1.0)
	var mortar: Color = Color(0.15, 0.135, 0.068, 1.0)
	for y in range(h):
		var row: int = y / 16
		var ly: int = y % 16
		var x_shift: int = 16 if (row % 2 == 1) else 0
		for x in range(w):
			var sx: int = (x + x_shift) % w
			var col_idx: int = sx / 32
			var lx: int = sx % 32
			if ly == 15 or lx == 31:
				img.set_pixel(x, y, mortar)
			elif ly == 14 or lx == 30:
				img.set_pixel(x, y, bevel_sh)
			elif ly == 0 or lx == 0:
				img.set_pixel(x, y, bevel_hi)
			else:
				var brick_hash: int = (row * 5 + col_idx * 11) % shades.size()
				var base_c: Color = shades[brick_hash]
				var px_hash: int = (x * 29 + y * 67 + col_idx * 17) % 31
				if px_hash < 3:
					img.set_pixel(x, y, base_c.darkened(0.10))
				elif px_hash > 27:
					img.set_pixel(x, y, base_c.lightened(0.08))
				else:
					img.set_pixel(x, y, base_c)
	return ImageTexture.create_from_image(img)

func _setup_intro_scroll():
	var scroll_area = get_node_or_null("IntroContainer/VBox/ScrollArea")
	var inst_lbl = get_node_or_null("IntroContainer/VBox/ScrollArea/InstructionContainer/Instruction")
	if scroll_area and inst_lbl:
		await get_tree().process_frame
		if is_instance_valid(inst_lbl) and is_instance_valid(scroll_area):
			var content_h: float = inst_lbl.get_minimum_size().y + 8.0
			scroll_area.custom_minimum_size.y = clampf(content_h, 80.0, 480.0)

func _init_teams():
	teams_cache.clear()
	player_to_team_idx.clear()
	_last_team_snapshot_json.clear()
	_last_team_snapshot_ms.clear()

	if not NetworkManager.computed_teams.is_empty():
		teams_cache = NetworkManager.computed_teams.duplicate(true)
	else:
		# Fallback fuer Editor-/Einzeltest ohne Lobby
		var pids: Array = NetworkManager.player_sessions.keys()
		if pids.is_empty():
			NetworkManager.player_sessions[1] = { "name": "Luca", "character": "Luca", "score": 0 }
			NetworkManager.player_sessions[2] = { "name": "Anna", "character": "Anna", "score": 0 }
			pids = [1, 2]
		var fallback_colors: Array[Color] = [
			Color(0.95, 0.35, 0.35, 1.0),
			Color(0.35, 0.65, 1.0, 1.0),
			Color(0.35, 0.85, 0.45, 1.0),
			Color(1.0, 0.85, 0.25, 1.0)
		]
		var p_list: Array = []
		for i in range(pids.size()):
			var pid: int = int(pids[i])
			var sess: Dictionary = NetworkManager.player_sessions.get(pid, {})
			p_list.append({
				"id": pid,
				"name": str(sess.get("name", "Spieler %d" % (i + 1))),
				"character": str(sess.get("character", "Cedric"))
			})
		teams_cache.append({
			"name": "Team 1",
			"color": fallback_colors[0],
			"players": p_list
		})

	for t_idx in range(teams_cache.size()):
		var t: Dictionary = teams_cache[t_idx]
		var t_players: Array = t.get("players", [])
		for p in t_players:
			var pid: int = _get_player_id(p)
			if pid != -1:
				p["id"] = pid
				player_to_team_idx[pid] = t_idx

func _get_player_id(player_dict: Dictionary) -> int:
	if player_dict.has("id"):
		return int(player_dict["id"])
	if player_dict.has("peer_id"):
		return int(player_dict["peer_id"])
	var pname: String = str(player_dict.get("name", ""))
	for pid in NetworkManager.player_sessions.keys():
		if str(NetworkManager.player_sessions[pid].get("name", "")) == pname:
			return int(pid)
	return -1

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

	_build_team_simulations_and_ui()
	_update_scoreboard_ui()
	_send_initial_controller_state()
	_start_countdown()

func _build_team_simulations_and_ui():
	team_sims.clear()
	team_ui_cards.clear()

	for child in team_grid.get_children():
		child.queue_free()

	var t_count: int = teams_cache.size()
	if t_count <= 1:
		team_grid.columns = 1
	elif t_count <= 4:
		team_grid.columns = 2
	else:
		team_grid.columns = 3

	for t_idx in range(t_count):
		var t: Dictionary = teams_cache[t_idx]
		var t_name: String = str(t.get("name", "Team %d" % (t_idx + 1)))
		var t_color: Color = t.get("color", Color.WHITE)
		var raw_players: Array = t.get("players", [])
		var typed_players: Array[Dictionary] = []
		for p in raw_players:
			if p is Dictionary:
				typed_players.append(p)

		var sim: FeuerUndWasserLevels.TeamWorldSim = LevelsScript.TeamWorldSim.new(t_idx, t_name, t_color, typed_players)
		team_sims.append(sim)

		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var card_style: StyleBoxFlat = PANEL_SIDE_STYLE.duplicate() as StyleBoxFlat
		if card_style != null:
			card_style.border_color = t_color
			card_style.border_width_left = 3
			card_style.border_width_top = 3
			card_style.border_width_right = 3
			card_style.border_width_bottom = 3
			card.add_theme_stylebox_override("panel", card_style)

		var margin: MarginContainer = MarginContainer.new()
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 10)
		margin.add_theme_constant_override("margin_top", 8)
		margin.add_theme_constant_override("margin_right", 10)
		margin.add_theme_constant_override("margin_bottom", 8)
		card.add_child(margin)

		var vbox: VBoxContainer = VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_theme_constant_override("separation", 6)
		margin.add_child(vbox)

		var header: HBoxContainer = HBoxContainer.new()
		header.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header.add_theme_constant_override("separation", 10)
		vbox.add_child(header)

		var dot: ColorRect = ColorRect.new()
		dot.custom_minimum_size = Vector2(14, 14)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = t_color
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header.add_child(dot)

		var name_lbl: Label = Label.new()
		name_lbl.text = t_name
		name_lbl.add_theme_font_size_override("font_size", 20)
		name_lbl.add_theme_color_override("font_color", t_color)
		header.add_child(name_lbl)

		var lv_lbl: Label = Label.new()
		lv_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lv_lbl.add_theme_font_size_override("font_size", 18)
		lv_lbl.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0, 1.0))
		header.add_child(lv_lbl)

		var roles_row: HBoxContainer = HBoxContainer.new()
		roles_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		roles_row.add_theme_constant_override("separation", 10)
		header.add_child(roles_row)

		for sp in sim.players:
			var r_box: HBoxContainer = HBoxContainer.new()
			r_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r_box.add_theme_constant_override("separation", 4)
			var r_icon: TextureRect = TextureRect.new()
			r_icon.custom_minimum_size = Vector2(18, 18)
			r_icon.texture = ICON_FIRE if str(sp["role"]) == "fire" else ICON_WATER
			r_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			r_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			r_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r_box.add_child(r_icon)
			var r_lbl: Label = Label.new()
			r_lbl.text = str(sp["name"]) if not sim.is_solo_team else ("Feuer" if str(sp["role"]) == "fire" else "Wasser")
			r_lbl.add_theme_font_size_override("font_size", 15)
			r_lbl.add_theme_color_override("font_color", Color(1.0, 0.65, 0.35) if str(sp["role"]) == "fire" else Color(0.45, 0.85, 1.0))
			r_box.add_child(r_lbl)
			roles_row.add_child(r_box)

		var canvas: FeuerWasserTeamCanvas = FeuerWasserTeamCanvas.new()
		canvas.sim = sim
		canvas.bg_brick_tex = _temple_bg_tex
		canvas.stone_block_tex = _temple_stone_tex
		canvas.char_textures = NetworkManager.character_textures
		canvas.char_anim_textures = _char_anim_textures
		canvas.char_outline_textures = _char_outline_textures
		canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
		canvas.custom_minimum_size = Vector2(260, 170)
		vbox.add_child(canvas)

		team_grid.add_child(card)
		team_ui_cards.append({
			"card": card,
			"level_label": lv_lbl,
			"canvas": canvas
		})

	_update_team_card_headers()

func _update_team_card_headers():
	for i in range(team_sims.size()):
		if i >= team_ui_cards.size():
			break
		var sim: FeuerUndWasserLevels.TeamWorldSim = team_sims[i]
		var lbl: Label = team_ui_cards[i]["level_label"]
		var lv_num: int = mini(sim.level_index + 1, FeuerUndWasserLevels.TOTAL_LEVELS)
		var lv_name: String = str(sim.level_def.get("name", ""))
		var diff: String = str(sim.level_def.get("difficulty", ""))
		lbl.text = "Level %d/%d: %s (%s)" % [lv_num, FeuerUndWasserLevels.TOTAL_LEVELS, lv_name, diff]

func _update_scoreboard_ui():
	if not score_container:
		return
	for child in score_container.get_children():
		child.queue_free()

	for i in range(teams_cache.size()):
		var t: Dictionary = teams_cache[i]
		var t_name: String = str(t.get("name", "Team"))
		var t_color: Color = t.get("color", Color.WHITE)
		var cleared: int = 0
		if i < team_sims.size():
			cleared = team_sims[i].levels_completed

		var badge: PanelContainer = PanelContainer.new()
		badge.custom_minimum_size = Vector2(0, 46)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
		lbl_pts.text = "%d / %d Lvl" % [cleared, FeuerUndWasserLevels.TOTAL_LEVELS]
		lbl_pts.add_theme_font_size_override("font_size", 20)
		lbl_pts.add_theme_color_override("font_color", Color.WHITE)
		hbox.add_child(lbl_pts)

		score_container.add_child(badge)

func _send_initial_controller_state():
	for sim in team_sims:
		var lv_payload: Dictionary = sim.serialize_level_static()
		var dyn_payload: Dictionary = sim.serialize_dynamic_state()
		for p in sim.source_team_players:
			var pid: int = _get_player_id(p)
			if pid == -1:
				continue
			NetworkManager.send_to_player(pid, {
				"type": "state_change",
				"state": "feuer_wasser",
				"team_name": sim.team_name,
				"team_color": "#" + sim.team_color.to_html(false),
				"role": sim.get_role_for_player(pid),
				"character": sim.get_character_for_player(pid),
				"is_solo": sim.is_solo_team,
				"countdown_text": "3",
				"enabled": false
			})
			NetworkManager.send_to_player(pid, lv_payload)
			NetworkManager.send_to_player(pid, dyn_payload)

func _start_countdown():
	current_phase = GamePhase.COUNTDOWN
	countdown_timer = 3.0
	countdown_text = "3"
	AudioManager.play_sfx("countdown_321go")
	_animate_countdown_pop("3", Color(1.0, 0.85, 0.25, 1.0))
	NetworkManager.broadcast({ "type": "fw_countdown", "text": "3", "enabled": false })

func _animate_countdown_pop(txt: String, col: Color):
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

func _physics_process(delta: float):
	if current_phase == GamePhase.COUNTDOWN:
		countdown_timer -= delta
		var next_txt: String = "3"
		if countdown_timer <= 1.0:
			next_txt = "1"
		elif countdown_timer <= 2.0:
			next_txt = "2"
		if next_txt != countdown_text and countdown_timer > 0.0:
			countdown_text = next_txt
			_animate_countdown_pop(countdown_text, Color(1.0, 0.85, 0.25, 1.0))
			NetworkManager.broadcast({ "type": "fw_countdown", "text": countdown_text, "enabled": false })
		if countdown_timer <= 0.0:
			current_phase = GamePhase.PLAYING
			_animate_countdown_pop("GO!", Color(0.45, 1.0, 0.55, 1.0))
			NetworkManager.broadcast({ "type": "fw_countdown", "text": "GO!", "enabled": true })
			var go_tween: Tween = create_tween()
			go_tween.tween_interval(0.55)
			go_tween.tween_callback(func():
				if is_instance_valid(countdown_label):
					countdown_label.visible = false
			)
		return

	if current_phase != GamePhase.PLAYING:
		return

	var winning_team_idx: int = -1
	var level_changed_any: bool = false

	for i in range(team_sims.size()):
		var sim: FeuerUndWasserLevels.TeamWorldSim = team_sims[i]
		var events: Array[String] = sim.step(delta)
		for ev in events:
			if ev == "jump":
				_send_team_sfx(sim, "jump", 90)
			elif ev == "lever":
				_send_team_sfx(sim, "lever", 100)
			elif ev == "button":
				_send_team_sfx(sim, "button", 100)
			elif ev == "gem":
				_send_team_sfx(sim, "gem", 50)
			elif ev == "die":
				_send_team_event(sim, "die", sim.last_death_reason, "die")
			elif ev == "level_clear":
				level_changed_any = true
				_send_team_event(sim, "level_clear", "LEVEL %d GESCHAFFT!" % sim.levels_completed, "level_clear")
			elif ev == "next_level":
				_update_team_card_headers()
				_send_team_level(sim)
			elif ev == "all_clear":
				AudioManager.play_sfx("confetti_pop")
				_send_team_sfx(sim, "level_clear")
				level_changed_any = true
				if winning_team_idx == -1:
					winning_team_idx = i

		if i < team_ui_cards.size():
			var canvas: FeuerWasserTeamCanvas = team_ui_cards[i]["canvas"]
			canvas.anim_time += delta
			canvas.queue_redraw()

	if level_changed_any:
		_update_scoreboard_ui()

	_snapshot_timer += delta
	if _snapshot_timer >= SNAPSHOT_INTERVAL:
		_snapshot_timer = fmod(_snapshot_timer, SNAPSHOT_INTERVAL)
		_broadcast_team_snapshots()

	if winning_team_idx != -1:
		var winning_team: Dictionary = teams_cache[winning_team_idx]
		_trigger_victory(winning_team)

func _broadcast_team_snapshots():
	var now_ms: int = Time.get_ticks_msec()
	for sim in team_sims:
		var json_str: String = JSON.stringify(sim.serialize_dynamic_state())
		var prev_str: String = str(_last_team_snapshot_json.get(sim.team_index, ""))
		var prev_ms: int = int(_last_team_snapshot_ms.get(sim.team_index, 0))
		if json_str == prev_str and (now_ms - prev_ms) < SNAPSHOT_KEYFRAME_MS:
			continue
		_last_team_snapshot_json[sim.team_index] = json_str
		_last_team_snapshot_ms[sim.team_index] = now_ms
		for p in sim.source_team_players:
			var pid: int = _get_player_id(p)
			if pid != -1:
				NetworkManager.send_raw_text_to_player(pid, json_str)

func _send_team_level(sim: FeuerUndWasserLevels.TeamWorldSim):
	_last_team_snapshot_json.erase(sim.team_index)
	_last_team_snapshot_ms.erase(sim.team_index)
	var lv_payload: Dictionary = sim.serialize_level_static()
	var dyn_payload: Dictionary = sim.serialize_dynamic_state()
	for p in sim.source_team_players:
		var pid: int = _get_player_id(p)
		if pid != -1:
			NetworkManager.send_to_player(pid, lv_payload)
			NetworkManager.send_to_player(pid, dyn_payload)

func _send_team_sfx(sim: FeuerUndWasserLevels.TeamWorldSim, sfx_name: String, min_gap_ms: int = 0):
	if min_gap_ms > 0:
		var now_ms: int = Time.get_ticks_msec()
		var cd_key: String = "%d:%s" % [sim.team_index, sfx_name]
		var prev_ms: int = int(_team_sfx_cd.get(cd_key, -10000))
		if now_ms - prev_ms < min_gap_ms:
			return
		_team_sfx_cd[cd_key] = now_ms

	var json_str: String = JSON.stringify({
		"type": "fw_event",
		"event": "sfx",
		"sfx": sfx_name
	})
	for p in sim.source_team_players:
		var pid: int = _get_player_id(p)
		if pid != -1:
			NetworkManager.send_raw_text_to_player(pid, json_str)

func _send_team_event(sim: FeuerUndWasserLevels.TeamWorldSim, ev_kind: String, ev_msg: String, sfx_name: String = ""):
	var payload: Dictionary = {
		"type": "fw_event",
		"event": ev_kind,
		"message": ev_msg
	}
	if not sfx_name.is_empty():
		payload["sfx"] = sfx_name
	var json_str: String = JSON.stringify(payload)
	for p in sim.source_team_players:
		var pid: int = _get_player_id(p)
		if pid != -1:
			NetworkManager.send_raw_text_to_player(pid, json_str)

func _on_network_message(player_id: int, data: Dictionary):
	if current_phase != GamePhase.PLAYING:
		return
	if not player_to_team_idx.has(player_id):
		return
	var t_idx: int = int(player_to_team_idx[player_id])
	if t_idx < 0 or t_idx >= team_sims.size():
		return
	var sim: FeuerUndWasserLevels.TeamWorldSim = team_sims[t_idx]
	var msg_type: String = str(data.get("type", ""))

	if msg_type == "fw_input":
		var dir: float = float(data.get("dir", 0.0))
		var jump: bool = bool(data.get("jump", false))
		sim.set_player_input(player_id, dir, jump)
	elif msg_type == "fw_swap":
		if sim.is_solo_team:
			sim.swap_solo_character()
			NetworkManager.send_to_player(player_id, {
				"type": "fw_event",
				"event": "role_swap",
				"role": sim.get_role_for_player(player_id),
				"solo_idx": sim.active_solo_index,
				"sfx": "lever"
			})
	elif msg_type == "fw_reset":
		var now_ms: int = Time.get_ticks_msec()
		if now_ms - sim.last_manual_reset_ms >= RESET_COOLDOWN_MS and sim.clear_banner_timer <= 0.0 and not sim.finished_all:
			sim.last_manual_reset_ms = now_ms
			sim.load_level(sim.level_index)
			_send_team_sfx(sim, "lever", 100)
			_send_team_level(sim)

func _on_client_connected(player_id: int, _player_name: String = ""):
	if current_phase == GamePhase.INTRO or current_phase == GamePhase.VICTORY:
		NetworkManager.send_to_player(player_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "Feuer & Wasser",
			"message": "Bitte schau auf den Hauptbildschirm."
		})
		return

	if not player_to_team_idx.has(player_id):
		return
	var t_idx: int = int(player_to_team_idx[player_id])
	if t_idx < 0 or t_idx >= team_sims.size():
		return
	var sim: FeuerUndWasserLevels.TeamWorldSim = team_sims[t_idx]
	var is_cd: bool = (current_phase == GamePhase.COUNTDOWN)
	NetworkManager.send_to_player(player_id, {
		"type": "state_change",
		"state": "feuer_wasser",
		"team_name": sim.team_name,
		"team_color": "#" + sim.team_color.to_html(false),
		"role": sim.get_role_for_player(player_id),
		"character": sim.get_character_for_player(player_id),
		"is_solo": sim.is_solo_team,
		"countdown_text": countdown_text if is_cd else "GO!",
		"enabled": not is_cd
	})
	NetworkManager.send_to_player(player_id, sim.serialize_level_static())
	NetworkManager.send_to_player(player_id, sim.serialize_dynamic_state())

func _trigger_victory(winning_team: Dictionary):
	current_phase = GamePhase.VICTORY
	if countdown_label:
		countdown_label.visible = false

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
			var pid: int = _get_player_id(p)
			if pid != -1 and NetworkManager.player_sessions.has(pid):
				NetworkManager.player_sessions[pid]["score"] += points

	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Feuer & Wasser",
		"message": "%s hat alle 3 Level geschafft!" % str(winning_team.get("name", "Ein Team"))
	})

	if winner_overlay:
		winner_overlay.visible = true
		winner_overlay.setup_winner(winning_team, points)

func _connect_buttons_sfx(node: Node):
	if node is BaseButton:
		node.pressed.connect(func(): AudioManager.play_sfx("button_press"))
	for child in node.get_children():
		_connect_buttons_sfx(child)
