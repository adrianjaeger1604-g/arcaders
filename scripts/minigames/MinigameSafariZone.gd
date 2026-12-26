extends Control

const BALL_TEXTURES: Dictionary = {
	"pokeball": preload("res://assets/minigames/safari_zone/balls/pokeball.svg"),
	"superball": preload("res://assets/minigames/safari_zone/balls/superball.svg"),
	"hyperball": preload("res://assets/minigames/safari_zone/balls/hyperball.svg"),
	"meisterball": preload("res://assets/minigames/safari_zone/balls/meisterball.svg")
}

const MATCH_DURATION_SEC: float = 180.0
const SHINY_SPAWN_CHANCE: float = 0.05
const SHINY_BONUS_POINTS: int = 2
const ENCOUNTER_ANIM_DUR: float = 0.75
const THROW_ANIM_DUR: float = 0.42
const ESCAPED_PAUSE_DUR: float = 0.62
const DRINK_PAUSE_DUR: float = 5.0

const BALL_KEYS: Array[String] = ["pokeball", "superball", "hyperball", "meisterball"]
const START_BALLS: Dictionary = {
	"pokeball": 7,
	"superball": 3,
	"hyperball": 2,
	"meisterball": 1
}
const BALL_BONUS: Dictionary = {
	"pokeball": 0,
	"superball": 20,
	"hyperball": 38,
	"meisterball": 100
}
const BALL_NAMES: Dictionary = {
	"pokeball": "Pokéball",
	"superball": "Superball",
	"hyperball": "Hyperball",
	"meisterball": "Meisterball",
	"skip": "Fliehen"
}

# Summe find_pct = 100
const POKEMON_POOL: Array[Dictionary] = [
	{ "id": "karpador", "name": "Karpador", "rarity": "Gewöhnlich", "find_pct": 12, "points": 1, "base_chance": 72, "img": "res://assets/minigames/safari_zone/pokemon/karpador.png" },
	{ "id": "raupy", "name": "Raupy", "rarity": "Gewöhnlich", "find_pct": 12, "points": 1, "base_chance": 70, "img": "res://assets/minigames/safari_zone/pokemon/raupy.png" },
	{ "id": "pummeluff", "name": "Pummeluff", "rarity": "Gewöhnlich", "find_pct": 9, "points": 2, "base_chance": 62, "img": "res://assets/minigames/safari_zone/pokemon/pummeluff.png" },
	{ "id": "enton", "name": "Enton", "rarity": "Gewöhnlich", "find_pct": 9, "points": 2, "base_chance": 60, "img": "res://assets/minigames/safari_zone/pokemon/enton.png" },
	{ "id": "mauzi", "name": "Mauzi", "rarity": "Gewöhnlich", "find_pct": 8, "points": 2, "base_chance": 58, "img": "res://assets/minigames/safari_zone/pokemon/mauzi.png" },
	{ "id": "pikachu", "name": "Pikachu", "rarity": "Selten", "find_pct": 7, "points": 3, "base_chance": 46, "img": "res://assets/minigames/safari_zone/pokemon/pikachu.png" },
	{ "id": "evoli", "name": "Evoli", "rarity": "Selten", "find_pct": 6, "points": 3, "base_chance": 44, "img": "res://assets/minigames/safari_zone/pokemon/evoli.png" },
	{ "id": "bisasam", "name": "Bisasam", "rarity": "Selten", "find_pct": 6, "points": 4, "base_chance": 40, "img": "res://assets/minigames/safari_zone/pokemon/bisasam.png" },
	{ "id": "schiggy", "name": "Schiggy", "rarity": "Selten", "find_pct": 6, "points": 4, "base_chance": 40, "img": "res://assets/minigames/safari_zone/pokemon/schiggy.png" },
	{ "id": "glumanda", "name": "Glumanda", "rarity": "Selten", "find_pct": 6, "points": 4, "base_chance": 40, "img": "res://assets/minigames/safari_zone/pokemon/glumanda.png" },
	{ "id": "gengar", "name": "Gengar", "rarity": "Episch", "find_pct": 4, "points": 5, "base_chance": 30, "img": "res://assets/minigames/safari_zone/pokemon/gengar.png" },
	{ "id": "relaxo", "name": "Relaxo", "rarity": "Episch", "find_pct": 3, "points": 6, "base_chance": 26, "img": "res://assets/minigames/safari_zone/pokemon/relaxo.png" },
	{ "id": "garados", "name": "Garados", "rarity": "Episch", "find_pct": 3, "points": 6, "base_chance": 25, "img": "res://assets/minigames/safari_zone/pokemon/garados.png" },
	{ "id": "dragoran", "name": "Dragoran", "rarity": "Episch", "find_pct": 2, "points": 7, "base_chance": 22, "img": "res://assets/minigames/safari_zone/pokemon/dragoran.png" },
	{ "id": "glurak", "name": "Glurak", "rarity": "Episch", "find_pct": 2, "points": 7, "base_chance": 20, "img": "res://assets/minigames/safari_zone/pokemon/glurak.png" },
	{ "id": "arktos", "name": "Arktos", "rarity": "Legendär", "find_pct": 2, "points": 9, "base_chance": 14, "img": "res://assets/minigames/safari_zone/pokemon/arktos.png" },
	{ "id": "zapdos", "name": "Zapdos", "rarity": "Legendär", "find_pct": 2, "points": 9, "base_chance": 14, "img": "res://assets/minigames/safari_zone/pokemon/zapdos.png" },
	{ "id": "mewtu", "name": "Mewtu", "rarity": "Legendär", "find_pct": 1, "points": 12, "base_chance": 10, "img": "res://assets/minigames/safari_zone/pokemon/mewtu.png" }
]

enum MatchPhase {
	INTRO,
	POKEDEX_PREVIEW,
	COUNTDOWN,
	PLAYING,
	CATCH_SUMMARY,
	VICTORY
}

enum TeamPhase {
	ENCOUNTER_ANIM,
	CHOOSING,
	THROWING,
	WOBBLING,
	ESCAPED_PAUSE,
	DRINKING,
	OUT_OF_BALLS
}

class SafariTeamBattleCanvas extends Control:
	var team_state: Dictionary = {}
	var pokemon_tex: Texture2D = null
	var battle_bg_tex: Texture2D = null
	var ball_textures: Dictionary = {}
	var trainer_sprites: Array[AnimatedSprite2D] = []
	var anim_clock: float = 0.0
	var last_trainer_anim: String = ""

	func _ready():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		resized.connect(_layout_trainers)

	func setup_trainers(players: Array):
		for sp in trainer_sprites:
			if is_instance_valid(sp):
				sp.queue_free()
		trainer_sprites.clear()

		var list: Array = players.duplicate()
		if list.is_empty():
			list.append({ "character": "Cedric" })

		for p in list:
			var raw_c: String = str(p.get("character", "Cedric")).strip_edges()
			if raw_c.is_empty() or raw_c == "unknown" or raw_c == "Cedi":
				raw_c = "Cedric"
			var scene_path: String = "res://scenes/characters/" + raw_c + ".tscn"
			if not ResourceLoader.exists(scene_path):
				scene_path = "res://scenes/characters/Cedric.tscn"
			if ResourceLoader.exists(scene_path):
				var ch_scene: PackedScene = load(scene_path)
				var ch_inst: Node = ch_scene.instantiate()
				var sp: AnimatedSprite2D = ch_inst.get_node_or_null("AnimatedSprite2D")
				if sp != null:
					var dup: AnimatedSprite2D = sp.duplicate()
					dup.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					dup.flip_h = false
					add_child(dup)
					trainer_sprites.append(dup)
				ch_inst.free()

		last_trainer_anim = ""
		_layout_trainers()
		set_trainer_anim("idle")

	func _compute_trainer_scale(w: float, h: float) -> float:
		return clampf(minf(w / 360.0, h / 220.0) * 4.5, 3.4, 5.8)

	func _layout_trainers():
		var w: float = size.x
		var h: float = size.y
		if w < 40.0 or h < 40.0 or trainer_sprites.is_empty():
			return
		var trainer_pad: Vector2 = Vector2(w * 0.26, h * 0.78)
		var sc: float = _compute_trainer_scale(w, h)
		var count: int = trainer_sprites.size()
		var spacing: float = clampf(sc * 13.5, 42.0, minf(w * 0.19, 82.0)) if count <= 2 else clampf(sc * 11.5, 34.0, minf(w * 0.14, 62.0))
		for i in range(count):
			var sp: AnimatedSprite2D = trainer_sprites[i]
			if not is_instance_valid(sp):
				continue
			var ox: float = (float(i) - float(count - 1) * 0.5) * spacing
			sp.position = trainer_pad + Vector2(ox, -7.2 * sc)
			sp.scale = Vector2(sc, sc)
			sp.z_index = 4

	func set_trainer_anim(anim_name: String):
		if anim_name == last_trainer_anim:
			return
		last_trainer_anim = anim_name
		for sp in trainer_sprites:
			if is_instance_valid(sp) and sp.sprite_frames and sp.sprite_frames.has_animation(anim_name):
				sp.play(anim_name)

	func _draw():
		var w: float = size.x
		var h: float = size.y
		if w < 24.0 or h < 24.0:
			return

		# 1. GBA Pokémon-Kampf Hintergrund (Pixel-Art Landschaft mit Aspect-Cover)
		if battle_bg_tex != null:
			var tex_sz: Vector2 = battle_bg_tex.get_size()
			if tex_sz.x > 0.0 and tex_sz.y > 0.0:
				var canvas_aspect: float = w / h
				var tex_aspect: float = tex_sz.x / tex_sz.y
				var src_rect: Rect2 = Rect2(Vector2.ZERO, tex_sz)
				if canvas_aspect > tex_aspect:
					var crop_h: float = tex_sz.x / canvas_aspect
					src_rect = Rect2(0.0, (tex_sz.y - crop_h) * 0.5, tex_sz.x, crop_h)
				else:
					var crop_w: float = tex_sz.y * canvas_aspect
					src_rect = Rect2((tex_sz.x - crop_w) * 0.5, 0.0, crop_w, tex_sz.y)
				draw_texture_rect_region(battle_bg_tex, Rect2(0.0, 0.0, w, h), src_rect)
		else:
			# Prozeduraler GBA-Fallback
			draw_rect(Rect2(0.0, 0.0, w, h * 0.16), Color(0.32, 0.72, 0.96, 1.0), true)
			draw_rect(Rect2(0.0, h * 0.16, w, h * 0.16), Color(0.50, 0.83, 0.98, 1.0), true)
			draw_rect(Rect2(0.0, h * 0.32, w, h * 0.18), Color(0.75, 0.94, 1.0, 1.0), true)
			draw_rect(Rect2(0.0, h * 0.49, w, h * 0.22), Color(0.68, 0.89, 0.44, 1.0), true)
			draw_rect(Rect2(0.0, h * 0.71, w, h * 0.29), Color(0.46, 0.77, 0.33, 1.0), true)
			for k in range(9):
				var tx: float = w * (0.04 + float(k) * 0.12)
				var th: float = 18.0 if (k % 2 == 0) else 25.0
				draw_circle(Vector2(tx, h * 0.49), th, Color(0.24, 0.56, 0.27, 1.0))

		# 2. Authentische GBA-Kampfplattformen (Trainer unten links, wildes Pokémon oben rechts)
		var trainer_pad: Vector2 = Vector2(w * 0.26, h * 0.78)
		var enemy_pad: Vector2 = Vector2(w * 0.75, h * 0.53)
		_draw_grass_oval(trainer_pad, w * 0.23, h * 0.105)
		_draw_grass_oval(enemy_pad, w * 0.18, h * 0.085)

		var phase: int = int(team_state.get("phase", TeamPhase.CHOOSING))
		var phase_t: float = float(team_state.get("phase_t", 0.0))
		var enc: Dictionary = team_state.get("encounter", {})
		var is_shiny: bool = bool(enc.get("is_shiny", false))
		var font: Font = get_theme_default_font()
		if font == null:
			font = ThemeDB.fallback_font

		# 3. Oben links: Retro-Infobox des wilden Pokémon (nicht in Trinkpause)
		if phase != TeamPhase.DRINKING and not enc.is_empty():
			var box_w: float = clampf(w * 0.46, 150.0, 240.0)
			var box_h: float = 44.0
			var box_r: Rect2 = Rect2(8.0, 8.0, box_w, box_h)
			draw_rect(box_r, Color(0.08, 0.10, 0.16, 0.92), true)
			var rar: String = str(enc.get("rarity", "Gewöhnlich"))
			var rar_col: Color = Color(0.75, 0.90, 1.0)
			if rar == "Selten":
				rar_col = Color(0.42, 0.84, 1.0)
			elif rar == "Episch":
				rar_col = Color(0.86, 0.48, 1.0)
			elif rar == "Legendär":
				rar_col = Color(1.0, 0.78, 0.24)
			draw_rect(box_r, rar_col, false, 2.0)

			var pname: String = str(enc.get("name", ""))
			if is_shiny:
				pname = "Shiny " + pname
			draw_string(font, Vector2(16.0, 25.0), pname, HORIZONTAL_ALIGNMENT_LEFT, box_w - 16.0, 15, Color(1.0, 0.92, 0.35) if is_shiny else Color.WHITE)
			var sub_txt: String = "%s | %d Pkt | %d %%" % [rar, int(enc.get("points", 1)), int(enc.get("base_chance", 50))]
			draw_string(font, Vector2(16.0, 42.0), sub_txt, HORIZONTAL_ALIGNMENT_LEFT, box_w - 16.0, 12, rar_col)

		# 4. Wildes Pokémon zeichnen (erscheint, schrumpft beim Wurf, versteckt während Wackeln)
		var sprite_sz: float = clampf(minf(w, h) * 0.46, 68.0, 118.0)
		var enemy_center: Vector2 = enemy_pad + Vector2(0.0, -sprite_sz * 0.44)

		if pokemon_tex != null and phase != TeamPhase.DRINKING:
			var draw_poke: bool = true
			var poke_pos: Vector2 = enemy_center
			var poke_scale: float = 1.0
			var poke_mod: Color = Color(1.12, 1.08, 0.70, 1.0) if is_shiny else Color.WHITE

			if phase == TeamPhase.ENCOUNTER_ANIM:
				var p_prog: float = clampf(phase_t / 0.42, 0.0, 1.0)
				poke_pos.x += (1.0 - p_prog) * (w * 0.35)
				poke_mod.a = p_prog
			elif phase == TeamPhase.CHOOSING:
				poke_pos.y += sin(anim_clock * 4.2) * 3.0
			elif phase == TeamPhase.THROWING:
				if phase_t >= 0.72:
					var shrink_t: float = clampf((phase_t - 0.72) / 0.28, 0.0, 1.0)
					poke_scale = lerpf(1.0, 0.1, shrink_t)
					poke_mod = Color(1.0, 1.0, 1.0, 1.0 - shrink_t)
			elif phase == TeamPhase.WOBBLING:
				draw_poke = false
			elif phase == TeamPhase.ESCAPED_PAUSE:
				var pop_t: float = clampf(phase_t / 0.35, 0.0, 1.0)
				poke_scale = lerpf(0.35, 1.0, pop_t)
				poke_mod = Color(1.0, 0.75, 0.75, 1.0)

			if draw_poke:
				var sh_rx: float = sprite_sz * 0.30 * poke_scale
				var sh_ry: float = maxf(4.0, sprite_sz * 0.08 * poke_scale)
				var sh_center: Vector2 = Vector2(poke_pos.x, enemy_pad.y - 2.0)
				_draw_filled_ellipse(sh_center, sh_rx, sh_ry, Color(0.10, 0.24, 0.10, 0.34 * poke_mod.a))
				var sw: float = sprite_sz * poke_scale
				var sh: float = sprite_sz * poke_scale
				draw_texture_rect(pokemon_tex, Rect2(poke_pos.x - sw * 0.5, poke_pos.y - sh * 0.5, sw, sh), false, poke_mod)
				if is_shiny:
					for s_i in range(3):
						var ang: float = anim_clock * 2.5 + float(s_i) * (TAU / 3.0)
						var sp_pos: Vector2 = poke_pos + Vector2(cos(ang), sin(ang)) * (sprite_sz * 0.42)
						draw_circle(sp_pos, 3.0, Color(1.0, 0.94, 0.38, 0.9))

		# 5. Begegnungs-"!" über Trainern beim Erscheinen
		if phase == TeamPhase.ENCOUNTER_ANIM:
			var tr_sc: float = _compute_trainer_scale(w, h)
			var alert_y: float = maxf(76.0, trainer_pad.y - (15.2 * tr_sc + 14.0))
			var alert_pos: Vector2 = Vector2(trainer_pad.x, alert_y)
			draw_rect(Rect2(alert_pos.x - 12.0, alert_pos.y - 20.0, 24.0, 24.0), Color(0.08, 0.1, 0.16, 0.95), true)
			draw_rect(Rect2(alert_pos.x - 12.0, alert_pos.y - 20.0, 24.0, 24.0), Color(1.0, 0.85, 0.2, 1.0), false, 2.0)
			draw_string(font, alert_pos + Vector2(-10.0, -2.0), "!", HORIZONTAL_ALIGNMENT_CENTER, 20.0, 18, Color(1.0, 0.88, 0.25))

		# 6. Fliegender oder wackelnder Ball
		var active_ball: String = str(team_state.get("active_ball", ""))
		var ball_tex: Texture2D = ball_textures.get(active_ball, null)
		if ball_tex != null:
			var b_sz: float = clampf(minf(w, h) * 0.16, 26.0, 38.0)
			if phase == TeamPhase.THROWING:
				var u: float = clampf(phase_t, 0.0, 1.0)
				var start_p: Vector2 = trainer_pad + Vector2(24.0, -42.0)
				var end_p: Vector2 = enemy_pad + Vector2(0.0, -16.0)
				var arc_y: float = -sin(u * PI) * (h * 0.24)
				var cur_p: Vector2 = start_p.lerp(end_p, u) + Vector2(0.0, arc_y)
				draw_set_transform(cur_p, u * TAU * 1.5, Vector2.ONE)
				draw_texture_rect(ball_tex, Rect2(-b_sz * 0.5, -b_sz * 0.5, b_sz, b_sz), false)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			elif phase == TeamPhase.WOBBLING:
				var wob_el: float = float(team_state.get("wobble_elapsed", 0.0))
				var tilt: float = 0.0
				for t_mark in [0.35, 0.90, 1.45]:
					var dt: float = wob_el - t_mark
					if dt >= 0.0 and dt <= 0.28:
						tilt = sin((dt / 0.28) * TAU) * 0.42
				var ball_p: Vector2 = enemy_pad + Vector2(0.0, -b_sz * 0.45)
				draw_set_transform(ball_p, tilt, Vector2.ONE)
				draw_texture_rect(ball_tex, Rect2(-b_sz * 0.5, -b_sz * 0.5, b_sz, b_sz), false)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# 7. Unten rechts: Kampf-Status-Leiste
		var dlg_w: float = clampf(w * 0.50, 165.0, 265.0)
		var dlg_h: float = 34.0
		var dlg_r: Rect2 = Rect2(w - dlg_w - 8.0, h - dlg_h - 8.0, dlg_w, dlg_h)
		draw_rect(dlg_r, Color(0.07, 0.09, 0.14, 0.92), true)
		draw_rect(dlg_r, Color(0.88, 0.72, 0.28, 0.9), false, 2.0)
		var dlg_txt: String = str(team_state.get("battle_msg", "Wähle eine Aktion!"))
		var dlg_col: Color = Color.WHITE
		if phase == TeamPhase.DRINKING:
			dlg_col = Color(0.55, 0.96, 0.65)
		elif phase == TeamPhase.ESCAPED_PAUSE:
			dlg_col = Color(1.0, 0.52, 0.52)
		elif phase == TeamPhase.OUT_OF_BALLS:
			dlg_col = Color(0.75, 0.78, 0.88)
		draw_string(font, Vector2(dlg_r.position.x + 8.0, dlg_r.position.y + 22.0), dlg_txt, HORIZONTAL_ALIGNMENT_CENTER, dlg_w - 16.0, 13, dlg_col)

		# 8. Sanfter Begegnungs-Übergang & Balken beim Kampfeintritt
		if phase == TeamPhase.ENCOUNTER_ANIM:
			if phase_t < 0.30:
				var flash_a: float = sin((phase_t / 0.30) * PI) * 0.22
				draw_rect(Rect2(0.0, 0.0, w, h), Color(1.0, 0.98, 0.90, flash_a), true)
			var wipe_a: float = clampf(1.0 - (phase_t / 0.55), 0.0, 1.0)
			if wipe_a > 0.01:
				var bar_h: float = h * 0.14 * wipe_a
				draw_rect(Rect2(0.0, 0.0, w, bar_h), Color(0.04, 0.05, 0.08, 0.95), true)
				draw_rect(Rect2(0.0, h - bar_h, w, bar_h), Color(0.04, 0.05, 0.08, 0.95), true)

	func _make_ellipse_points(center: Vector2, rx: float, ry: float, segments: int = 32) -> PackedVector2Array:
		var pts: PackedVector2Array = PackedVector2Array()
		for k in range(segments):
			var a: float = TAU * float(k) / float(segments)
			pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
		return pts

	func _draw_filled_ellipse(center: Vector2, rx: float, ry: float, fill_col: Color):
		var pts: PackedVector2Array = _make_ellipse_points(center, rx, ry, 28)
		draw_colored_polygon(pts, fill_col)

	func _draw_grass_oval(center: Vector2, rx: float, ry: float):
		# Weicher Bodenschatten unter der Plattform
		_draw_filled_ellipse(center + Vector2(0.0, ry * 0.24), rx * 1.04, ry * 0.96, Color(0.10, 0.26, 0.12, 0.34))

		# 3D-Unterkante (GBA-Stil Tiefe)
		var lip_offset: Vector2 = Vector2(0.0, maxf(3.0, ry * 0.17))
		var lip_pts: PackedVector2Array = _make_ellipse_points(center + lip_offset, rx, ry, 32)
		draw_colored_polygon(lip_pts, Color(0.24, 0.52, 0.23, 1.0))
		var lip_outline: PackedVector2Array = lip_pts.duplicate()
		lip_outline.append(lip_pts[0])
		draw_polyline(lip_outline, Color(0.13, 0.32, 0.15, 0.92), 2.0, true)

		# Äußerer satter Grasring
		var outer_pts: PackedVector2Array = _make_ellipse_points(center, rx, ry, 32)
		draw_colored_polygon(outer_pts, Color(0.45, 0.80, 0.36, 1.0))

		# Sonnenbeschienene helle Innenfläche (klassischer FireRed/LeafGreen-Look)
		_draw_filled_ellipse(center + Vector2(0.0, -ry * 0.03), rx * 0.84, ry * 0.78, Color(0.68, 0.92, 0.46, 1.0))
		_draw_filled_ellipse(center + Vector2(0.0, -ry * 0.07), rx * 0.56, ry * 0.48, Color(0.80, 0.97, 0.58, 0.72))

		# Dezente Umrandung der oberen Fläche
		var outer_outline: PackedVector2Array = outer_pts.duplicate()
		outer_outline.append(outer_pts[0])
		draw_polyline(outer_outline, Color(0.19, 0.44, 0.19, 0.90), 2.0, true)

		# Kleine Pixel-Grasbüschel am vorderen Rand der Plattform
		var tuft_angles: Array[float] = [0.22, 0.55, 1.15, 2.05, 2.65, 2.95]
		for ang in tuft_angles:
			var base: Vector2 = center + Vector2(cos(ang) * rx * 0.94, sin(ang) * ry * 0.94)
			draw_line(base, base + Vector2(-2.5, -5.0), Color(0.24, 0.54, 0.23, 0.95), 2.0)
			draw_line(base + Vector2(2.0, 0.5), base + Vector2(4.0, -4.0), Color(0.56, 0.86, 0.40, 0.95), 2.0)

var match_phase: MatchPhase = MatchPhase.INTRO
var time_remaining: float = MATCH_DURATION_SEC
var timer_paused: bool = false
var _last_displayed_sec: int = -1
var _last_sfx_ms: Dictionary = {}
var _countdown_timer: float = 0.0
var _countdown_step: String = ""
var _countdown_tween: Tween = null
var _pending_winning_team: Dictionary = {}
var _pending_board_points: int = 2

var team_order: Array[String] = []
var team_states: Dictionary = {}
var team_ui_nodes: Dictionary = {}
var _tex_cache: Dictionary = {}

@onready var bg_tilemap = get_node_or_null("BackgroundTileMap")
@onready var gameplay_bg = get_node_or_null("GameplayBg")
@onready var gameplay_dim = get_node_or_null("GameplayDim")
@onready var pixel_back_btn = get_node_or_null("PixelBackButton")

@onready var intro_container = $IntroContainer
@onready var start_game_button = $IntroContainer/VBox/StartGameButton

@onready var pokedex_preview_container = $PokedexPreviewContainer
@onready var preview_left_col = $PokedexPreviewContainer/Panel/Margin/VBox/PreviewColumns/LeftCol
@onready var preview_right_col = $PokedexPreviewContainer/Panel/Margin/VBox/PreviewColumns/RightCol
@onready var btn_start_countdown = $PokedexPreviewContainer/Panel/Margin/VBox/BtnStartCountdown
@onready var countdown_label = $CountdownLabel

@onready var gameplay_container = $GameplayContainer
@onready var score_container = $GameplayContainer/MainVBox/ScoreContainer
@onready var pokedex_rows = $GameplayContainer/MainVBox/ContentHBox/PokedexPanel/Margin/VBox/PokedexScroll/PokedexRows
@onready var arenas_grid = $GameplayContainer/MainVBox/ContentHBox/ArenasGrid
@onready var status_label = $GameplayContainer/MainVBox/BottomPanel/Margin/HBox/StatusLabel
@onready var timer_label = $GameplayContainer/MainVBox/BottomPanel/Margin/HBox/TimerLabel
@onready var btn_pause_timer = $GameplayContainer/MainVBox/BottomPanel/Margin/HBox/RightActions/BtnPauseTimer
@onready var btn_finish_now = $GameplayContainer/MainVBox/BottomPanel/Margin/HBox/RightActions/BtnFinishNow
@onready var catch_summary_container = $CatchSummaryContainer
@onready var summary_subtitle = $CatchSummaryContainer/Panel/Margin/VBox/SummarySubtitle
@onready var summary_teams_vbox = $CatchSummaryContainer/Panel/Margin/VBox/SummaryScroll/SummaryTeamsVBox
@onready var btn_summary_continue = $CatchSummaryContainer/Panel/Margin/VBox/BtnSummaryContinue
@onready var winner_overlay = get_node_or_null("MinigameWinnerOverlay")

func _ready():
	AudioManager.play_music("safari_zone")
	randomize()

	_init_teams()
	_populate_pokedex_ui()
	_populate_pokedex_preview_ui()
	_connect_buttons_sfx(self)

	NetworkManager.message_received.connect(_on_network_message)
	NetworkManager.client_connected.connect(_on_client_connected)

	if start_game_button:
		start_game_button.pressed.connect(_on_intro_continue_pressed)
	if btn_start_countdown:
		btn_start_countdown.pressed.connect(_on_start_countdown_pressed)
	if btn_pause_timer:
		btn_pause_timer.pressed.connect(_on_pause_timer_pressed)
	if btn_finish_now:
		btn_finish_now.pressed.connect(_finish_match)
	if btn_summary_continue:
		btn_summary_continue.pressed.connect(_on_summary_continue_pressed)

	if bg_tilemap:
		bg_tilemap.visible = true
	if gameplay_bg:
		gameplay_bg.visible = false
	if gameplay_dim:
		gameplay_dim.visible = false

	intro_container.visible = true
	pokedex_preview_container.visible = false
	gameplay_container.visible = false
	countdown_label.visible = false
	if catch_summary_container:
		catch_summary_container.visible = false
	if winner_overlay:
		winner_overlay.visible = false
	if pixel_back_btn:
		pixel_back_btn.visible = true

	_setup_intro_scroll()

	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Safari-Zone",
		"message": "Lest die Regeln! Gleich startet die 3-Minuten-Jagd."
	})

func _exit_tree():
	if _countdown_tween and _countdown_tween.is_valid():
		_countdown_tween.kill()
	if NetworkManager.message_received.is_connected(_on_network_message):
		NetworkManager.message_received.disconnect(_on_network_message)
	if NetworkManager.client_connected.is_connected(_on_client_connected):
		NetworkManager.client_connected.disconnect(_on_client_connected)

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
		var fallback_names: Array[String] = ["Team Rot", "Team Blau", "Team Grün", "Team Gelb"]
		var fallback_colors: Array[Color] = [
			Color(0.95, 0.35, 0.35, 1.0),
			Color(0.35, 0.65, 1.0, 1.0),
			Color(0.35, 0.85, 0.45, 1.0),
			Color(1.0, 0.85, 0.25, 1.0)
		]
		var fallback_chars: Array[String] = ["Luca", "Anna", "Janek", "Lia"]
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
			"points": 0,
			"caught_count": 0,
			"max_pokemon_pts": 0,
			"best_pokemon_name": "",
			"caught_list": [],
			"balls": START_BALLS.duplicate(true),
			"phase": TeamPhase.ENCOUNTER_ANIM,
			"phase_t": 0.0,
			"wobble_elapsed": 0.0,
			"wobble_stage": 0,
			"break_shake": 0,
			"caught_pending": false,
			"active_ball": "",
			"final_chance": 0,
			"just_escaped": false,
			"battle_msg": "Ein wildes Pokémon!",
			"encounter": {}
		}

func _populate_pokedex_ui():
	if not pokedex_rows:
		return
	for child in pokedex_rows.get_children():
		child.queue_free()

	for entry in POKEMON_POOL:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)

		var icon: TextureRect = TextureRect.new()
		icon.custom_minimum_size = Vector2(24, 24)
		icon.texture = _load_texture_safe(str(entry["img"]))
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(icon)

		var nm: Label = Label.new()
		nm.text = str(entry["name"])
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.add_theme_font_size_override("font_size", 14)
		var rar: String = str(entry["rarity"])
		var rcol: Color = Color(0.82, 0.92, 1.0)
		if rar == "Selten":
			rcol = Color(0.42, 0.84, 1.0)
		elif rar == "Episch":
			rcol = Color(0.86, 0.50, 1.0)
		elif rar == "Legendär":
			rcol = Color(1.0, 0.78, 0.25)
		nm.add_theme_color_override("font_color", rcol)
		nm.clip_text = true
		row.add_child(nm)

		var f_lbl: Label = Label.new()
		f_lbl.custom_minimum_size = Vector2(48, 0)
		f_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		f_lbl.text = "%d %%" % int(entry["find_pct"])
		f_lbl.add_theme_font_size_override("font_size", 13)
		f_lbl.add_theme_color_override("font_color", Color(0.85, 0.9, 0.96))
		row.add_child(f_lbl)

		var p_lbl: Label = Label.new()
		p_lbl.custom_minimum_size = Vector2(36, 0)
		p_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		p_lbl.text = "%d" % int(entry["points"])
		p_lbl.add_theme_font_size_override("font_size", 14)
		p_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30))
		row.add_child(p_lbl)

		var base_c: int = int(entry["base_chance"])
		for bk in ["pokeball", "superball", "hyperball"]:
			var ch: int = _compute_catch_chance(base_c, bk)
			var c_lbl: Label = Label.new()
			c_lbl.custom_minimum_size = Vector2(40, 0)
			c_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			c_lbl.text = "%d%%" % ch
			c_lbl.add_theme_font_size_override("font_size", 13)
			c_lbl.add_theme_color_override("font_color", Color(0.60, 0.95, 0.65) if ch >= 60 else Color(0.92, 0.94, 0.98))
			row.add_child(c_lbl)

		pokedex_rows.add_child(row)

func _populate_pokedex_preview_ui():
	var col_find_w: float = 70.0
	var col_pts_w: float = 86.0
	var col_ball_w: float = 62.0

	for col in [preview_left_col, preview_right_col]:
		if not col:
			continue
		for child in col.get_children():
			child.queue_free()

		var h_wrap: MarginContainer = MarginContainer.new()
		h_wrap.add_theme_constant_override("margin_left", 10)
		h_wrap.add_theme_constant_override("margin_right", 10)

		var hrow: HBoxContainer = HBoxContainer.new()
		hrow.add_theme_constant_override("separation", 10)
		var h_name: Label = Label.new()
		h_name.text = "Pokémon"
		h_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h_name.add_theme_font_size_override("font_size", 18)
		h_name.add_theme_color_override("font_color", Color(0.78, 0.86, 0.98))
		hrow.add_child(h_name)

		var h_find: Label = Label.new()
		h_find.text = "Fund"
		h_find.custom_minimum_size = Vector2(col_find_w, 0)
		h_find.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h_find.add_theme_font_size_override("font_size", 18)
		h_find.add_theme_color_override("font_color", Color(0.78, 0.86, 0.98))
		hrow.add_child(h_find)

		var h_pts: Label = Label.new()
		h_pts.text = "Pkt"
		h_pts.custom_minimum_size = Vector2(col_pts_w, 0)
		h_pts.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h_pts.add_theme_font_size_override("font_size", 18)
		h_pts.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30))
		hrow.add_child(h_pts)

		for bk in ["pokeball", "superball", "hyperball"]:
			var bi: TextureRect = TextureRect.new()
			bi.custom_minimum_size = Vector2(col_ball_w, 26)
			bi.texture = BALL_TEXTURES.get(bk)
			bi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			bi.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			hrow.add_child(bi)
		h_wrap.add_child(hrow)
		col.add_child(h_wrap)

		var sep: HSeparator = HSeparator.new()
		col.add_child(sep)

	for i in range(POKEMON_POOL.size()):
		var entry: Dictionary = POKEMON_POOL[i]
		var target_col: VBoxContainer = preview_left_col if i < 9 else preview_right_col
		if not target_col:
			continue

		var row_panel: PanelContainer = PanelContainer.new()
		row_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var rsb: StyleBoxFlat = StyleBoxFlat.new()
		rsb.bg_color = Color(0.04, 0.05, 0.08, 0.56 if (i % 2 == 0) else 0.34)
		rsb.set_corner_radius_all(6)
		rsb.content_margin_left = 10.0
		rsb.content_margin_right = 10.0
		rsb.content_margin_top = 4.0
		rsb.content_margin_bottom = 4.0
		row_panel.add_theme_stylebox_override("panel", rsb)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)

		var icon: TextureRect = TextureRect.new()
		icon.custom_minimum_size = Vector2(42, 42)
		icon.texture = _load_texture_safe(str(entry["img"]))
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(icon)

		var nm: Label = Label.new()
		nm.text = str(entry["name"])
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.add_theme_font_size_override("font_size", 22)
		var rar: String = str(entry["rarity"])
		var rcol: Color = Color(0.84, 0.92, 1.0)
		if rar == "Selten":
			rcol = Color(0.42, 0.84, 1.0)
		elif rar == "Episch":
			rcol = Color(0.86, 0.50, 1.0)
		elif rar == "Legendär":
			rcol = Color(1.0, 0.78, 0.25)
		nm.add_theme_color_override("font_color", rcol)
		row.add_child(nm)

		var f_lbl: Label = Label.new()
		f_lbl.custom_minimum_size = Vector2(col_find_w, 0)
		f_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		f_lbl.text = "%d %%" % int(entry["find_pct"])
		f_lbl.add_theme_font_size_override("font_size", 20)
		f_lbl.add_theme_color_override("font_color", Color(0.88, 0.92, 0.98))
		row.add_child(f_lbl)

		var p_lbl: Label = Label.new()
		p_lbl.custom_minimum_size = Vector2(col_pts_w, 0)
		p_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p_lbl.text = "%d Pkt" % int(entry["points"])
		p_lbl.add_theme_font_size_override("font_size", 20)
		p_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30))
		row.add_child(p_lbl)

		var base_c: int = int(entry["base_chance"])
		for bk in ["pokeball", "superball", "hyperball"]:
			var ch: int = _compute_catch_chance(base_c, bk)
			var c_lbl: Label = Label.new()
			c_lbl.custom_minimum_size = Vector2(col_ball_w, 0)
			c_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			c_lbl.text = "%d%%" % ch
			c_lbl.add_theme_font_size_override("font_size", 20)
			c_lbl.add_theme_color_override("font_color", Color(0.55, 0.96, 0.62) if ch >= 60 else Color(0.94, 0.95, 1.0))
			row.add_child(c_lbl)

		row_panel.add_child(row)
		target_col.add_child(row_panel)

func _on_intro_continue_pressed():
	if bg_tilemap:
		bg_tilemap.visible = false
	if gameplay_bg:
		var bg_tex: Texture2D = _load_texture_safe("res://assets/minigames/safari_zone/safari_zone_bg.jpg")
		if bg_tex != null:
			gameplay_bg.texture = bg_tex
		gameplay_bg.visible = true
	if gameplay_dim:
		gameplay_dim.visible = true

	intro_container.visible = false
	gameplay_container.visible = false
	countdown_label.visible = false
	pokedex_preview_container.visible = true
	if pixel_back_btn:
		pixel_back_btn.visible = true

	match_phase = MatchPhase.POKEDEX_PREVIEW
	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Safari-Zone",
		"message": "Schaut euch die Pokémon-Liste auf dem Hauptbildschirm an!"
	})

func _on_start_countdown_pressed():
	pokedex_preview_container.visible = false
	gameplay_container.visible = true
	if pixel_back_btn:
		pixel_back_btn.visible = true

	_build_arenas_grid()
	time_remaining = MATCH_DURATION_SEC
	timer_paused = false
	_last_displayed_sec = -1
	_update_scoreboard_ui()
	_update_timer_ui()
	status_label.text = "Macht euch bereit! Gleich beginnt die Jagd im hohen Gras!"

	match_phase = MatchPhase.COUNTDOWN
	_countdown_timer = 3.0
	_countdown_step = "3"
	AudioManager.play_sfx("countdown_321go")
	_animate_countdown_pop("3", Color(1.0, 0.88, 0.30, 1.0))

	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Safari-Zone",
		"message": "Macht euch bereit! Gleich geht es los!"
	})

func _animate_countdown_pop(txt: String, col: Color):
	if not countdown_label:
		return
	countdown_label.text = txt
	countdown_label.add_theme_color_override("font_color", col)
	countdown_label.visible = true
	countdown_label.modulate.a = 1.0
	countdown_label.pivot_offset = countdown_label.size * 0.5
	countdown_label.scale = Vector2(1.45, 1.45)
	if _countdown_tween and _countdown_tween.is_valid():
		_countdown_tween.kill()
	_countdown_tween = create_tween()
	_countdown_tween.tween_property(countdown_label, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _begin_live_match():
	match_phase = MatchPhase.PLAYING
	status_label.text = "Alle Teams jagen gleichzeitig im hohen Gras!"
	_animate_countdown_pop("GO!", Color(0.45, 1.0, 0.55, 1.0))
	var fade_tw: Tween = create_tween()
	fade_tw.tween_interval(0.55)
	fade_tw.tween_callback(func():
		if is_instance_valid(countdown_label):
			countdown_label.visible = false
	)
	for t_name in team_order:
		_spawn_next_encounter_for_team(t_name, false)
	_sync_all_phones()

func _build_arenas_grid():
	for child in arenas_grid.get_children():
		child.queue_free()
	team_ui_nodes.clear()

	var count: int = team_order.size()
	arenas_grid.columns = 1 if count <= 1 else (2 if count <= 4 else 3)
	var battle_bg_tex: Texture2D = _load_texture_safe("res://assets/minigames/safari_zone/safari_battle_bg.png")

	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		var t_dict: Dictionary = st["team"]
		var t_col: Color = t_dict.get("color", Color.WHITE)

		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color(0.06, 0.08, 0.12, 0.94)
		style.border_color = t_col
		style.set_border_width_all(3)
		style.set_corner_radius_all(10)
		style.content_margin_left = 8.0
		style.content_margin_right = 8.0
		style.content_margin_top = 6.0
		style.content_margin_bottom = 6.0
		card.add_theme_stylebox_override("panel", style)

		var vbox: VBoxContainer = VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 5)

		# Header: Teamname + Ballvorrat + Teampunkte
		var head_row: HBoxContainer = HBoxContainer.new()
		head_row.add_theme_constant_override("separation", 8)

		var nm: Label = Label.new()
		nm.text = t_name
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.add_theme_font_size_override("font_size", 17)
		nm.add_theme_color_override("font_color", t_col)
		nm.clip_text = true
		head_row.add_child(nm)

		var b_labels: Dictionary = {}
		for bk in BALL_KEYS:
			var b_box: HBoxContainer = HBoxContainer.new()
			b_box.add_theme_constant_override("separation", 3)
			var bi: TextureRect = TextureRect.new()
			bi.custom_minimum_size = Vector2(18, 18)
			bi.texture = BALL_TEXTURES.get(bk)
			bi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			bi.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			b_box.add_child(bi)
			var bl: Label = Label.new()
			bl.text = str(START_BALLS[bk])
			bl.add_theme_font_size_override("font_size", 14)
			b_box.add_child(bl)
			head_row.add_child(b_box)
			b_labels[bk] = bl

		var pts_lbl: Label = Label.new()
		pts_lbl.text = "0 Pkt"
		pts_lbl.add_theme_font_size_override("font_size", 17)
		pts_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30))
		head_row.add_child(pts_lbl)
		vbox.add_child(head_row)

		# Kampf-Canvas mit echtem AnimatedSprite2D Trainer-Duo
		var canvas: SafariTeamBattleCanvas = SafariTeamBattleCanvas.new()
		canvas.team_state = st
		canvas.battle_bg_tex = battle_bg_tex
		canvas.ball_textures = BALL_TEXTURES
		canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
		canvas.setup_trainers(t_dict.get("players", []))
		vbox.add_child(canvas)

		card.add_child(vbox)
		arenas_grid.add_child(card)

		team_ui_nodes[t_name] = {
			"card": card,
			"pts_lbl": pts_lbl,
			"ball_labels": b_labels,
			"canvas": canvas
		}

func _roll_weighted_pokemon() -> Dictionary:
	var roll: int = randi_range(1, 100)
	var acc: int = 0
	var picked: Dictionary = POKEMON_POOL[0]
	for entry in POKEMON_POOL:
		acc += int(entry["find_pct"])
		if roll <= acc:
			picked = entry
			break
	var out: Dictionary = picked.duplicate(true)
	var is_shiny: bool = randf() < SHINY_SPAWN_CHANCE
	out["is_shiny"] = is_shiny
	if is_shiny:
		out["points"] = int(out["points"]) + SHINY_BONUS_POINTS
	return out

func _total_balls_left(st: Dictionary) -> int:
	var balls: Dictionary = st.get("balls", {})
	var sum: int = 0
	for bk in BALL_KEYS:
		sum += int(balls.get(bk, 0))
	return sum

func _spawn_next_encounter_for_team(t_name: String, play_sfx_now: bool = true):
	var st: Dictionary = team_states[t_name]
	if _total_balls_left(st) <= 0:
		st["phase"] = TeamPhase.OUT_OF_BALLS
		st["battle_msg"] = "Keine Bälle mehr!"
		st["encounter"] = {}
		_update_team_arena_ui(t_name)
		_sync_team_phones(t_name)
		_check_all_out_of_balls()
		return

	var enc: Dictionary = _roll_weighted_pokemon()
	st["encounter"] = enc
	st["phase"] = TeamPhase.ENCOUNTER_ANIM
	st["phase_t"] = 0.0
	st["wobble_elapsed"] = 0.0
	st["wobble_stage"] = 0
	st["active_ball"] = ""
	st["just_escaped"] = false
	st["battle_msg"] = "Wildes %s erscheint!" % str(enc["name"])

	if team_ui_nodes.has(t_name):
		var c: SafariTeamBattleCanvas = team_ui_nodes[t_name]["canvas"]
		c.pokemon_tex = _load_texture_safe(str(enc["img"]))
		c.set_trainer_anim("surprised")

	if play_sfx_now:
		_play_sfx_rate_limited("settings_open", 180)
	_update_team_arena_ui(t_name)
	_sync_team_phones(t_name)

func _compute_catch_chance(base_chance: int, ball_key: String) -> int:
	if ball_key == "meisterball":
		return 100
	return clampi(base_chance + int(BALL_BONUS.get(ball_key, 0)), 5, 95)

func _process(delta: float):
	if match_phase == MatchPhase.COUNTDOWN:
		_countdown_timer -= delta
		var next_txt: String = "3"
		if _countdown_timer <= 1.0:
			next_txt = "1"
		elif _countdown_timer <= 2.0:
			next_txt = "2"
		if next_txt != _countdown_step and _countdown_timer > 0.0:
			_countdown_step = next_txt
			_animate_countdown_pop(_countdown_step, Color(1.0, 0.88, 0.30, 1.0))
		if _countdown_timer <= 0.0:
			_begin_live_match()
		return

	if match_phase != MatchPhase.PLAYING:
		return

	if not timer_paused:
		time_remaining -= delta
		if time_remaining <= 0.0:
			time_remaining = 0.0
			_update_timer_ui()
			_finish_match()
			return
		_update_timer_ui()

	for t_name in team_order:
		_step_team_battle(t_name, delta)

func _step_team_battle(t_name: String, delta: float):
	var st: Dictionary = team_states[t_name]
	var ph: int = int(st["phase"])
	var canvas: SafariTeamBattleCanvas = team_ui_nodes[t_name]["canvas"] if team_ui_nodes.has(t_name) else null
	if canvas != null:
		canvas.anim_clock += delta

	if ph == TeamPhase.ENCOUNTER_ANIM:
		st["phase_t"] = float(st["phase_t"]) + delta
		if float(st["phase_t"]) >= ENCOUNTER_ANIM_DUR:
			st["phase"] = TeamPhase.CHOOSING
			st["phase_t"] = 0.0
			st["battle_msg"] = "Ball wählen oder fliehen!"
			if canvas != null:
				canvas.set_trainer_anim("idle")
			_sync_team_phones(t_name)
	elif ph == TeamPhase.THROWING:
		st["phase_t"] = float(st["phase_t"]) + delta / THROW_ANIM_DUR
		if float(st["phase_t"]) >= 1.0:
			st["phase"] = TeamPhase.WOBBLING
			st["phase_t"] = 0.0
			st["wobble_elapsed"] = 0.0
			st["wobble_stage"] = 0
			st["battle_msg"] = "%s wackelt..." % str(BALL_NAMES.get(st["active_ball"], "Ball"))
			if canvas != null:
				canvas.set_trainer_anim("idle")
			_sync_team_phones(t_name)
	elif ph == TeamPhase.WOBBLING:
		var wob_el: float = float(st["wobble_elapsed"]) + delta
		st["wobble_elapsed"] = wob_el
		var next_stage: int = int(st["wobble_stage"])
		var marks: Array[float] = [0.35, 0.90, 1.45]
		if next_stage < 3 and wob_el >= marks[next_stage]:
			var shake_num: int = next_stage + 1
			st["wobble_stage"] = shake_num
			_play_sfx_rate_limited("timer_tick", 120)
			if int(st["break_shake"]) == shake_num:
				_handle_team_breakout(t_name)
				return
		if wob_el >= 1.85 and bool(st["caught_pending"]):
			_handle_team_catch(t_name)
			return
	elif ph == TeamPhase.ESCAPED_PAUSE:
		st["phase_t"] = float(st["phase_t"]) + delta
		if float(st["phase_t"]) >= ESCAPED_PAUSE_DUR:
			st["active_ball"] = ""
			if _total_balls_left(st) <= 0:
				st["phase"] = TeamPhase.OUT_OF_BALLS
				st["battle_msg"] = "Keine Bälle mehr!"
				st["encounter"] = {}
				_sync_team_phones(t_name)
				_check_all_out_of_balls()
			else:
				st["phase"] = TeamPhase.CHOOSING
				st["battle_msg"] = "Erneut versuchen oder fliehen!"
				_sync_team_phones(t_name)
	elif ph == TeamPhase.DRINKING:
		st["phase_t"] = float(st["phase_t"]) + delta
		var rem_s: int = maxi(1, int(ceil(DRINK_PAUSE_DUR - float(st["phase_t"]))))
		st["battle_msg"] = "Trinkpause (%ds)..." % rem_s
		if float(st["phase_t"]) >= DRINK_PAUSE_DUR:
			_spawn_next_encounter_for_team(t_name, true)
			return

	if canvas != null:
		canvas.queue_redraw()

func _handle_team_breakout(t_name: String):
	var st: Dictionary = team_states[t_name]
	st["phase"] = TeamPhase.ESCAPED_PAUSE
	st["phase_t"] = 0.0
	st["active_ball"] = ""
	st["just_escaped"] = true
	st["battle_msg"] = "Ausgebrochen! Weiter versuchen!"
	_play_sfx_rate_limited("missed_punch", 140)
	_update_team_arena_ui(t_name)
	_sync_team_phones(t_name)

func _handle_team_catch(t_name: String):
	var st: Dictionary = team_states[t_name]
	var enc: Dictionary = st["encounter"]
	var pts: int = int(enc.get("points", 1))
	st["points"] = int(st["points"]) + pts
	st["caught_count"] = int(st["caught_count"]) + 1
	if pts > int(st["max_pokemon_pts"]):
		st["max_pokemon_pts"] = pts
		st["best_pokemon_name"] = str(enc.get("name", ""))

	var caught_arr: Array = st["caught_list"]
	caught_arr.append({
		"name": str(enc.get("name", "Pokémon")),
		"img": str(enc.get("img", "")),
		"points": pts,
		"rarity": str(enc.get("rarity", "Häufig")),
		"is_shiny": bool(enc.get("is_shiny", false))
	})

	st["phase"] = TeamPhase.DRINKING
	st["phase_t"] = 0.0
	st["active_ball"] = ""
	st["battle_msg"] = "Gefangen! +%d Pkt (Trinkpause)" % pts
	if team_ui_nodes.has(t_name):
		team_ui_nodes[t_name]["canvas"].set_trainer_anim("drink")

	_play_sfx_rate_limited("healing", 180)
	_play_sfx_rate_limited("drink", 250)
	_update_scoreboard_ui()
	_update_team_arena_ui(t_name)
	_sync_team_phones(t_name)

func _on_network_message(player_id: int, data: Dictionary):
	if match_phase != MatchPhase.PLAYING:
		return
	if str(data.get("type", "")) != "safari_action":
		return

	var t_name: String = _get_team_name_for_player(player_id)
	if t_name.is_empty() or not team_states.has(t_name):
		return

	var st: Dictionary = team_states[t_name]
	if int(st["phase"]) != TeamPhase.CHOOSING:
		return

	var action: String = str(data.get("action", "")).strip_edges().to_lower()
	if action == "skip":
		st["phase"] = TeamPhase.DRINKING
		st["phase_t"] = 0.0
		st["active_ball"] = ""
		st["just_escaped"] = false
		st["battle_msg"] = "Geflohen! Kurze Trinkpause..."
		if team_ui_nodes.has(t_name):
			team_ui_nodes[t_name]["canvas"].set_trainer_anim("drink")
		_play_sfx_rate_limited("drink", 250)
		_update_team_arena_ui(t_name)
		_sync_team_phones(t_name)
		return

	if not (action in BALL_KEYS):
		return
	var balls: Dictionary = st["balls"]
	if int(balls.get(action, 0)) <= 0:
		return

	balls[action] = int(balls[action]) - 1
	var base_c: int = int(st["encounter"].get("base_chance", 50))
	var ch: int = _compute_catch_chance(base_c, action)
	var roll: int = randi_range(1, 100)
	var caught: bool = (roll <= ch)

	st["phase"] = TeamPhase.THROWING
	st["phase_t"] = 0.0
	st["active_ball"] = action
	st["final_chance"] = ch
	st["caught_pending"] = caught
	st["just_escaped"] = false
	if caught:
		st["break_shake"] = 0
	else:
		var margin: int = roll - ch
		if margin <= 16:
			st["break_shake"] = 3
		elif margin <= 36:
			st["break_shake"] = 2
		else:
			st["break_shake"] = 1

	st["battle_msg"] = "%s geworfen (%d %%)!" % [str(BALL_NAMES.get(action, "Ball")), ch]
	if team_ui_nodes.has(t_name):
		team_ui_nodes[t_name]["canvas"].set_trainer_anim("jump")

	_play_sfx_rate_limited("jump", 120)
	_update_team_arena_ui(t_name)
	_sync_team_phones(t_name)

func _check_all_out_of_balls():
	for t_name in team_order:
		if int(team_states[t_name]["phase"]) != TeamPhase.OUT_OF_BALLS:
			return
	_finish_match()

func _on_pause_timer_pressed():
	if match_phase != MatchPhase.PLAYING:
		return
	timer_paused = not timer_paused
	btn_pause_timer.text = "Weiter" if timer_paused else "Pause"

func _finish_match():
	if match_phase == MatchPhase.CATCH_SUMMARY or match_phase == MatchPhase.VICTORY:
		return
	match_phase = MatchPhase.CATCH_SUMMARY

	var ranked: Array[Dictionary] = []
	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		ranked.append({
			"name": t_name,
			"points": int(st["points"]),
			"caught_count": int(st["caught_count"]),
			"max_pokemon_pts": int(st["max_pokemon_pts"]),
			"best_pokemon_name": str(st["best_pokemon_name"]),
			"tie_roll": randf()
		})

	# Tiebreaker: 1. Punkte, 2. Anzahl gefangene Pokémon, 3. Stärkstes Pokémon, 4. Zufall
	ranked.sort_custom(func(a, b):
		if int(a["points"]) != int(b["points"]):
			return int(a["points"]) > int(b["points"])
		if int(a["caught_count"]) != int(b["caught_count"]):
			return int(a["caught_count"]) > int(b["caught_count"])
		if int(a["max_pokemon_pts"]) != int(b["max_pokemon_pts"]):
			return int(a["max_pokemon_pts"]) > int(b["max_pokemon_pts"])
		return float(a["tie_roll"]) > float(b["tie_roll"])
	)

	var win_entry: Dictionary = ranked[0]
	var win_name: String = str(win_entry["name"])
	var winning_team: Dictionary = team_states[win_name]["team"]

	var reason_txt: String = "%s gewinnt mit %d Punkten (%d Pokémon)!" % [win_name, int(win_entry["points"]), int(win_entry["caught_count"])]
	if ranked.size() >= 2 and int(ranked[0]["points"]) == int(ranked[1]["points"]):
		if int(ranked[0]["caught_count"]) > int(ranked[1]["caught_count"]):
			reason_txt = "Tiebreaker (Meiste Pokémon): %s gewinnt mit %d Gefangenen!" % [win_name, int(win_entry["caught_count"])]
		elif int(ranked[0]["max_pokemon_pts"]) > int(ranked[1]["max_pokemon_pts"]):
			reason_txt = "Tiebreaker (Stärkstes Pokémon %s): %s gewinnt!" % [str(win_entry["best_pokemon_name"]), win_name]
		else:
			reason_txt = "Tiebreaker (Zufall): %s gewinnt die Safari-Zone!" % win_name
	status_label.text = reason_txt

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

	_pending_winning_team = winning_team
	_pending_board_points = board_points

	NetworkManager.broadcast({
		"type": "state_change",
		"state": "waiting",
		"title": "Safari-Zone",
		"message": reason_txt
	})

	gameplay_container.visible = false
	countdown_label.visible = false
	_populate_catch_summary_ui(ranked, reason_txt)
	if catch_summary_container:
		catch_summary_container.visible = true

func _populate_catch_summary_ui(ranked: Array[Dictionary], reason_txt: String):
	if summary_subtitle:
		summary_subtitle.text = reason_txt
	if not summary_teams_vbox:
		return
	for child in summary_teams_vbox.get_children():
		child.queue_free()

	for idx in range(ranked.size()):
		var entry: Dictionary = ranked[idx]
		var t_name: String = str(entry["name"])
		var st: Dictionary = team_states[t_name]
		var team_dict: Dictionary = st["team"]
		var t_col: Color = team_dict.get("color", Color.WHITE)
		var caught_arr: Array = st.get("caught_list", [])

		var box: PanelContainer = PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color(0.04, 0.05, 0.08, 0.62)
		style.border_color = t_col
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		style.content_margin_left = 14
		style.content_margin_right = 14
		style.content_margin_top = 10
		style.content_margin_bottom = 12
		box.add_theme_stylebox_override("panel", style)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 8)
		box.add_child(vb)

		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		vb.add_child(hb)

		var name_lbl: Label = Label.new()
		name_lbl.text = "#%d  %s" % [idx + 1, t_name]
		name_lbl.add_theme_color_override("font_color", t_col)
		name_lbl.add_theme_font_size_override("font_size", 22)
		hb.add_child(name_lbl)

		var spacer: Control = Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(spacer)

		var stats_lbl: Label = Label.new()
		stats_lbl.text = "%d Pkt | %d Pokémon gefangen" % [int(entry["points"]), int(entry["caught_count"])]
		stats_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35, 1.0) if idx == 0 else Color(0.92, 0.95, 1.0, 1.0))
		stats_lbl.add_theme_font_size_override("font_size", 20)
		hb.add_child(stats_lbl)

		var sep: HSeparator = HSeparator.new()
		vb.add_child(sep)

		if caught_arr.is_empty():
			var empty_lbl: Label = Label.new()
			empty_lbl.text = "Keine Pokémon gefangen."
			empty_lbl.add_theme_color_override("font_color", Color(0.68, 0.72, 0.8, 1.0))
			empty_lbl.add_theme_font_size_override("font_size", 17)
			vb.add_child(empty_lbl)
		else:
			var flow: HFlowContainer = HFlowContainer.new()
			flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			flow.add_theme_constant_override("h_separation", 10)
			flow.add_theme_constant_override("v_separation", 10)
			vb.add_child(flow)

			for c in caught_arr:
				var is_shiny: bool = bool(c.get("is_shiny", false))
				var card: PanelContainer = PanelContainer.new()
				var card_style: StyleBoxFlat = StyleBoxFlat.new()
				card_style.bg_color = Color(0.08, 0.1, 0.16, 0.88)
				card_style.border_color = Color(1.0, 0.85, 0.25, 0.85) if is_shiny else Color(0.38, 0.44, 0.56, 0.65)
				card_style.set_border_width_all(1)
				card_style.set_corner_radius_all(6)
				card_style.content_margin_left = 8
				card_style.content_margin_right = 10
				card_style.content_margin_top = 6
				card_style.content_margin_bottom = 6
				card.add_theme_stylebox_override("panel", card_style)

				var chb: HBoxContainer = HBoxContainer.new()
				chb.add_theme_constant_override("separation", 8)
				card.add_child(chb)

				var icon: TextureRect = TextureRect.new()
				icon.custom_minimum_size = Vector2(48, 48)
				icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				icon.texture = _load_texture_safe(str(c.get("img", "")))
				chb.add_child(icon)

				var cvb: VBoxContainer = VBoxContainer.new()
				cvb.alignment = BoxContainer.ALIGNMENT_CENTER
				cvb.add_theme_constant_override("separation", 2)
				chb.add_child(cvb)

				var p_lbl: Label = Label.new()
				p_lbl.text = str(c.get("name", "")) + (" (Shiny)" if is_shiny else "")
				p_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35, 1.0) if is_shiny else Color.WHITE)
				p_lbl.add_theme_font_size_override("font_size", 16)
				cvb.add_child(p_lbl)

				var pts_lbl: Label = Label.new()
				pts_lbl.text = "+%d Pkt" % int(c.get("points", 1))
				pts_lbl.add_theme_color_override("font_color", Color(0.5, 0.95, 0.58, 1.0))
				pts_lbl.add_theme_font_size_override("font_size", 15)
				cvb.add_child(pts_lbl)

				flow.add_child(card)

		summary_teams_vbox.add_child(box)

func _on_summary_continue_pressed():
	if match_phase != MatchPhase.CATCH_SUMMARY:
		return
	match_phase = MatchPhase.VICTORY
	if catch_summary_container:
		catch_summary_container.visible = false
	AudioManager.play_sfx("confetti_pop")
	if winner_overlay:
		winner_overlay.visible = true
		winner_overlay.setup_winner(_pending_winning_team, _pending_board_points)

func _update_timer_ui():
	var sec_left: int = maxi(0, int(ceil(time_remaining)))
	if sec_left == _last_displayed_sec:
		return
	_last_displayed_sec = sec_left
	var mm: int = sec_left / 60
	var ss: int = sec_left % 60
	timer_label.text = "%02d:%02d" % [mm, ss]
	if sec_left <= 15:
		timer_label.add_theme_color_override("font_color", Color(1.0, 0.36, 0.36))
	else:
		timer_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30))

func _update_scoreboard_ui():
	for child in score_container.get_children():
		child.queue_free()

	for t_name in team_order:
		var st: Dictionary = team_states[t_name]
		var col: Color = st["team"].get("color", Color.WHITE)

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
		lbl_pts.text = "%d Pkt (%d)" % [int(st["points"]), int(st["caught_count"])]
		lbl_pts.add_theme_color_override("font_color", Color.WHITE)
		lbl_pts.add_theme_font_size_override("font_size", 19)
		hbox.add_child(lbl_pts)

		badge.add_child(hbox)
		score_container.add_child(badge)

func _update_team_arena_ui(t_name: String):
	if not team_ui_nodes.has(t_name):
		return
	var st: Dictionary = team_states[t_name]
	var ui: Dictionary = team_ui_nodes[t_name]
	ui["pts_lbl"].text = "%d Pkt" % int(st["points"])
	var balls: Dictionary = st["balls"]
	var b_labels: Dictionary = ui["ball_labels"]
	for bk in BALL_KEYS:
		var cnt: int = int(balls.get(bk, 0))
		var bl: Label = b_labels[bk]
		bl.text = str(cnt)
		bl.add_theme_color_override("font_color", Color(0.45, 0.45, 0.5) if cnt <= 0 else Color.WHITE)
	var canvas: SafariTeamBattleCanvas = ui["canvas"]
	if canvas:
		canvas.queue_redraw()

func _on_client_connected(player_id: int, _player_name: String = ""):
	if match_phase != MatchPhase.PLAYING:
		NetworkManager.send_to_player(player_id, {
			"type": "state_change",
			"state": "waiting",
			"title": "Safari-Zone",
			"message": "Lest die Regeln! Gleich geht es los."
		})
		return
	var t_name: String = _get_team_name_for_player(player_id)
	if not t_name.is_empty():
		_send_phone_state_for_player(player_id, t_name)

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

func _send_phone_state_for_player(player_id: int, t_name: String):
	var st: Dictionary = team_states[t_name]
	var ph: int = int(st["phase"])
	var ph_key: String = "choosing"
	if ph == TeamPhase.ENCOUNTER_ANIM:
		ph_key = "encounter_anim"
	elif ph == TeamPhase.THROWING or ph == TeamPhase.WOBBLING:
		ph_key = "wobbling"
	elif ph == TeamPhase.ESCAPED_PAUSE:
		ph_key = "escaped"
	elif ph == TeamPhase.DRINKING:
		ph_key = "drinking"
	elif ph == TeamPhase.OUT_OF_BALLS:
		ph_key = "out_of_balls"

	var enc: Dictionary = st.get("encounter", {})
	NetworkManager.send_to_player(player_id, {
		"type": "state_change",
		"state": "safari_zone",
		"phase": ph_key,
		"team_name": t_name,
		"team_points": int(st["points"]),
		"caught_count": int(st["caught_count"]),
		"pokemon_name": str(enc.get("name", "")),
		"pokemon_rarity": str(enc.get("rarity", "")),
		"pokemon_points": int(enc.get("points", 1)),
		"base_chance": int(enc.get("base_chance", 50)),
		"is_shiny": bool(enc.get("is_shiny", false)),
		"balls": st["balls"],
		"active_ball_label": str(BALL_NAMES.get(st["active_ball"], "")),
		"just_escaped": bool(st["just_escaped"]),
		"battle_msg": str(st["battle_msg"])
	})

func _play_sfx_rate_limited(sfx_name: String, min_gap_ms: int):
	var now_ms: int = Time.get_ticks_msec()
	var prev_ms: int = int(_last_sfx_ms.get(sfx_name, -10000))
	if now_ms - prev_ms < min_gap_ms:
		return
	_last_sfx_ms[sfx_name] = now_ms
	AudioManager.play_sfx(sfx_name)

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
