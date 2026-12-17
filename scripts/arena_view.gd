extends Node2D
## Custom-drawn arena + menu ambience for Dead Mound (no external art needed).
## Four arena themes share one renderer: dead_mound, brick_kiln, drowned_gate,
## hollow_crown.

const Data = preload("res://scripts/dead_mound_data.gd")

const C_VOID := Color("0a080c")
const C_EMBER := Color("ff8a3d")
const C_EMBER_HOT := Color("ffc06a")
const C_CREAM := Color("f2e6cf")
const C_TEAL := Color("74d6c4")
const C_DANGER := Color("e2483d")
const C_SHADE := Color("2a2036")
const C_SHADE_HI := Color("46345a")
const C_RUNNER := Color("8a3a2c")
const C_BRUTE := Color("6e3d33")
const C_BOSS := Color("231829")

const THEMES := {
	"dead_mound": {
		"ground": Color("141118"), "ground2": Color("1b1620"),
		"wall": Color("4a2f2c"), "wall_hi": Color("6b4238"),
		"accent": Color("ff8a3d"), "prop": "tomb",
		"light": Color(1.0, 0.62, 0.32), "fog": Color(0.65, 0.08, 0.06),
		"grid": Color(0.35, 0.28, 0.3, 0.05),
	},
	"brick_kiln": {
		"ground": Color("1b120e"), "ground2": Color("271810"),
		"wall": Color("6b3a22"), "wall_hi": Color("97552f"),
		"accent": Color("ff9a4a"), "prop": "kiln",
		"light": Color(1.0, 0.55, 0.25), "fog": Color(0.8, 0.32, 0.05),
		"grid": Color(0.5, 0.32, 0.2, 0.06),
	},
	"drowned_gate": {
		"ground": Color("0f1719"), "ground2": Color("132024"),
		"wall": Color("314a4c"), "wall_hi": Color("4f7273"),
		"accent": Color("74d6c4"), "prop": "pool",
		"light": Color(0.5, 0.85, 0.82), "fog": Color(0.05, 0.4, 0.38),
		"grid": Color(0.25, 0.45, 0.45, 0.06),
	},
	"hollow_crown": {
		"ground": Color("15101c"), "ground2": Color("1e1629"),
		"wall": Color("4e3a61"), "wall_hi": Color("775691"),
		"accent": Color("d7a3ff"), "prop": "column",
		"light": Color(0.78, 0.6, 0.95), "fog": Color(0.35, 0.12, 0.5),
		"grid": Color(0.42, 0.32, 0.55, 0.06),
	},
}

var main
var _off := Vector2.ZERO
var _vp := Vector2(360, 640)


func _draw() -> void:
	if main == null:
		return
	_vp = get_viewport_rect().size
	if main.mode in ["menu", "arenas", "characters", "talents", "howto"] or main.run == null:
		_draw_menu_backdrop()
	else:
		_draw_world()


func _hash(x: int, y: int) -> int:
	var h: int = (x * 374761393 + y * 668265263) & 0x7fffffff
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))


func _wp(w: Vector2) -> Vector2:
	return w + _off


func _ellipse_pts(c: Vector2, rx: float, ry: float, n: int = 18) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(n):
		var a: float = TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _fill_ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	draw_colored_polygon(_ellipse_pts(c, rx, ry), col)


func _draw_menu_backdrop() -> void:
	var t: float = main.anim_time
	draw_rect(Rect2(Vector2.ZERO, _vp), Color("0b090d"))
	var cx: float = _vp.x * 0.5
	var horizon: float = _vp.y * 0.70
	for i in range(5):
		var rr: float = _vp.x * (0.62 - 0.1 * i)
		var a: float = 0.035 + 0.012 * i
		draw_circle(Vector2(cx, horizon - 40.0), rr, Color(0.85, 0.32, 0.16, a))
	for i in range(46):
		var sx: float = fmod(float(i) * 97.13 + 13.0, _vp.x)
		var base_y: float = fmod(float(i) * 53.7 + 7.0, _vp.y * 0.62)
		var sy: float = base_y + sin(t * (0.25 + (i % 5) * 0.07) + i) * 7.0
		var tw: float = 0.35 + 0.35 * sin(t * 1.3 + float(i) * 1.7)
		draw_circle(Vector2(sx, sy), 1.0 + (i % 3) * 0.4, Color(0.95, 0.82, 0.68, clampf(tw, 0.1, 0.8)))
	var mw: float = _vp.x * 1.25
	var pts := PackedVector2Array([
		Vector2(cx - mw * 0.5, _vp.y + 10.0),
		Vector2(cx - mw * 0.36, horizon + 24.0),
		Vector2(cx - mw * 0.22, horizon - 6.0),
		Vector2(cx - mw * 0.08, horizon - 58.0),
		Vector2(cx + 0.0, horizon - 78.0),
		Vector2(cx + mw * 0.10, horizon - 48.0),
		Vector2(cx + mw * 0.24, horizon - 2.0),
		Vector2(cx + mw * 0.38, horizon + 28.0),
		Vector2(cx + mw * 0.5, _vp.y + 10.0),
	])
	draw_colored_polygon(pts, Color("19131c"))
	draw_polyline(PackedVector2Array([
		Vector2(cx - mw * 0.22, horizon - 6.0),
		Vector2(cx - mw * 0.08, horizon - 58.0),
		Vector2(cx + 0.0, horizon - 78.0),
		Vector2(cx + mw * 0.10, horizon - 48.0),
		Vector2(cx + mw * 0.24, horizon - 2.0),
	]), Color(0.85, 0.42, 0.24, 0.22), 1.5)
	var door := Vector2(cx, horizon - 4.0)
	var pulse: float = 0.65 + 0.35 * sin(t * 2.2)
	for i in range(4):
		draw_circle(door, 46.0 - i * 9.0, Color(1.0, 0.5, 0.2, 0.05 * pulse + 0.02 * i))
	draw_rect(Rect2(door.x - 16.0, door.y - 22.0, 32.0, 40.0), Color("0d0a0f"))
	draw_circle(Vector2(door.x, door.y - 18.0), 16.0, Color("0d0a0f"))
	draw_arc(Vector2(door.x, door.y - 2.0), 20.0, PI, TAU, 20, Color(0.55, 0.35, 0.28, 0.7), 2.0)
	draw_rect(Rect2(door.x - 9.0, door.y - 12.0, 18.0, 22.0), Color(1.0, 0.52, 0.22, 0.18 * pulse))
	draw_circle(Vector2(door.x, door.y + 2.0), 4.0 + sin(t * 3.0), Color(1.0, 0.7, 0.35, 0.8 * pulse))
	var fg := PackedVector2Array([
		Vector2(0, _vp.y),
		Vector2(0, _vp.y - 60.0),
		Vector2(_vp.x * 0.20, _vp.y - 84.0),
		Vector2(_vp.x * 0.42, _vp.y - 52.0),
		Vector2(_vp.x * 0.68, _vp.y - 78.0),
		Vector2(_vp.x, _vp.y - 46.0),
		Vector2(_vp.x, _vp.y),
	])
	draw_colored_polygon(fg, Color("0d0b10"))
	for i in range(26):
		var ex: float = fmod(float(i) * 73.7 + sin(t * 0.5 + i) * 22.0 + 5000.0, _vp.x)
		var speed: float = 9.0 + (i % 5) * 4.0
		var ey: float = _vp.y - 30.0 - fmod(t * speed + float(i) * 41.0, _vp.y * 0.78)
		var ea: float = 0.25 + 0.3 * sin(t * 2.0 + float(i))
		draw_circle(Vector2(ex, ey), 1.2 + (i % 4) * 0.5, Color(1.0, 0.55, 0.25, clampf(ea, 0.05, 0.7)))
	_draw_vignette()


func _draw_vignette() -> void:
	for i in range(6):
		var a: float = 0.06 + 0.02 * i
		var band: float = 14.0 + i * 10.0
		draw_rect(Rect2(0, 0, _vp.x, band), Color(0, 0, 0, a))
		draw_rect(Rect2(0, _vp.y - band, _vp.x, band), Color(0, 0, 0, a))
		draw_rect(Rect2(0, 0, band * 0.7, _vp.y), Color(0, 0, 0, a * 0.8))
		draw_rect(Rect2(_vp.x - band * 0.7, 0, band * 0.7, _vp.y), Color(0, 0, 0, a * 0.8))


func _draw_world() -> void:
	var run = main.run
	var aid: String = str(run.arena_id)
	var th: Dictionary = THEMES.get(aid, THEMES["dead_mound"])
	var g_col: Color = th["ground"]
	var g2_col: Color = th["ground2"]
	var w_col: Color = th["wall"]
	var whi_col: Color = th["wall_hi"]
	var accent: Color = th["accent"]
	var light_col: Color = th["light"]
	var ppos: Vector2 = run.player["pos"]
	var view_world: Vector2 = Data.WORLD_SIZE
	# camera clamped to the world, centred on the player
	var cam := ppos
	if view_world.x > _vp.x:
		cam.x = clampf(cam.x, _vp.x * 0.5, view_world.x - _vp.x * 0.5)
	else:
		cam.x = view_world.x * 0.5
	if view_world.y > _vp.y:
		cam.y = clampf(cam.y, _vp.y * 0.5, view_world.y - _vp.y * 0.5)
	else:
		cam.y = view_world.y * 0.5
	_off = _vp * 0.5 - cam
	var aw: float = main.anim_time
	# screen shake (disabled under Reduce Motion)
	if float(main.shake) > 0.05 and not bool(main.reduce_motion):
		var sh_amt: float = float(main.shake)
		_off += Vector2(sin(aw * 91.0) * 0.7 + sin(aw * 137.0) * 0.3, cos(aw * 107.0) * 0.7 + sin(aw * 151.0) * 0.3) * sh_amt
	var hc: bool = bool(main.high_contrast)
	draw_rect(Rect2(Vector2.ZERO, _vp), C_VOID)

	# ---- world bounds and ground
	var origin: Vector2 = _wp(Vector2.ZERO)
	draw_rect(Rect2(origin, view_world), g_col)
	var cell := 64.0
	var cols: int = int(view_world.x / cell)
	var rows: int = int(view_world.y / cell)
	for ty in range(rows):
		for tx in range(cols):
			var h: int = _hash(tx, ty)
			var base := Vector2(origin.x + tx * cell, origin.y + ty * cell)
			if h % 5 == 0:
				draw_rect(Rect2(base, Vector2(cell, cell)), Color(g2_col.r, g2_col.g, g2_col.b, 0.6))
			if h % 7 == 0:
				draw_circle(base + Vector2(16 + h % 30, 20 + (h >> 4) % 26), 9.0 + (h % 4) * 2.0, Color(g_col.r * 0.6, g_col.g * 0.6, g_col.b * 0.6, 0.55))
			if h % 9 == 0:
				var cx0: float = base.x + 8 + (h % 40)
				var cy0: float = base.y + 12 + ((h >> 3) % 36)
				draw_line(Vector2(cx0, cy0), Vector2(cx0 + 14, cy0 + 6), Color(accent.r, accent.g, accent.b, 0.16), 1.0)
				draw_line(Vector2(cx0 + 14, cy0 + 6), Vector2(cx0 + 22, cy0 + 2), Color(accent.r, accent.g, accent.b, 0.12), 1.0)
			if h % 17 == 1:
				draw_circle(base + Vector2(30, 34), 1.5, Color(accent.r, accent.g, accent.b, 0.35))
	for tx in range(cols + 1):
		var gx: float = origin.x + tx * cell
		draw_line(Vector2(gx, origin.y), Vector2(gx, origin.y + view_world.y), th["grid"], 1.0)
	for ty in range(rows + 1):
		var gy: float = origin.y + ty * cell
		draw_line(Vector2(origin.x, gy), Vector2(origin.x + view_world.x, gy), th["grid"], 1.0)

	_draw_props(aid, th, origin, aw)
	_draw_border(origin, view_world, w_col, whi_col, accent)

	# ---- player light on the ground
	var pscr: Vector2 = _wp(ppos)
	for i in range(3):
		draw_circle(pscr, 150.0 - i * 36.0, Color(light_col.r, light_col.g, light_col.b, 0.028 + i * 0.012))

	# ---- ground effects
	for ef in run.effects:
		var kind: String = str(ef["kind"])
		if kind in ["nova", "blast", "surge", "echo_clear"]:
			var life_ratio: float = clampf(float(ef["life"]) / max(0.001, float(ef["max_life"])), 0.0, 1.0)
			var c: Vector2 = _wp(ef["pos"])
			var rr: float = float(ef["radius"]) * (1.0 - life_ratio * 0.45)
			match kind:
				"nova", "blast":
					draw_arc(c, rr, 0.0, TAU, 40, Color(accent.r, accent.g, accent.b, life_ratio * 0.85), 3.0)
					draw_arc(c, rr * 0.82, 0.0, TAU, 32, Color(C_EMBER_HOT.r, C_EMBER_HOT.g, C_EMBER_HOT.b, life_ratio * 0.45), 2.0)
				"surge":
					draw_arc(c, rr, 0.0, TAU, 48, Color(C_DANGER.r, C_DANGER.g, C_DANGER.b, life_ratio * 0.6), 4.0)
				"echo_clear":
					var er_col := C_TEAL if aid != "hollow_crown" else accent
					draw_circle(c, rr, Color(er_col.r, er_col.g, er_col.b, life_ratio * 0.10))
					draw_arc(c, rr, 0.0, TAU, 56, Color(er_col.r, er_col.g, er_col.b, life_ratio * 0.9), 4.0)
					draw_arc(c, rr * 0.72, 0.0, TAU, 48, Color(0.9, 1.0, 0.97, life_ratio * 0.55), 2.0)
					draw_arc(c, rr * 0.45, 0.0, TAU, 36, Color(er_col.r, er_col.g, er_col.b, life_ratio * 0.45), 2.0)
		elif kind == "hurt":
			var life_ratio2: float = clampf(float(ef["life"]) / max(0.001, float(ef["max_life"])), 0.0, 1.0)
			draw_arc(_wp(ef["pos"]), 14.0 + (1.0 - life_ratio2) * 14.0, 0.0, TAU, 24, Color(C_DANGER.r, C_DANGER.g, C_DANGER.b, life_ratio2), 2.0)
		elif kind == "telegraph":
			var life_ratio_t: float = clampf(float(ef["life"]) / max(0.001, float(ef["max_life"])), 0.0, 1.0)
			var tp: Vector2 = _wp(ef["pos"])
			var tdir: Vector2 = ef["dir"]
			var tend: Vector2 = tp + tdir * float(ef["radius"]) * 2.2
			draw_line(tp, tend, Color(C_EMBER.r, C_EMBER.g, C_EMBER.b, 0.35 + 0.35 * (1.0 - life_ratio_t)), 5.0 if hc else 3.0)
			draw_arc(tp, float(ef["radius"]), 0.0, TAU, 24, Color(C_EMBER.r, C_EMBER.g, C_EMBER.b, 0.7 * life_ratio_t), 3.0 if hc else 2.0)

	# ---- pickups
	for pk in run.pickups:
		var pc: Vector2 = _wp(pk["pos"])
		if pc.x < -20 or pc.x > _vp.x + 20 or pc.y < -20 or pc.y > _vp.y + 20:
			continue
		var pulse: float = 0.75 + 0.25 * sin(aw * 6.0 + pc.x * 0.05)
		var big: bool = int(pk["echo"]) > 1
		var rad: float = (4.2 if big else 3.2) * pulse * (1.3 if hc else 1.0)
		draw_circle(pc, rad * 2.3, Color(accent.r, accent.g, accent.b, 0.16))
		var col := C_TEAL if big else C_EMBER_HOT
		var diamond := PackedVector2Array([
			pc + Vector2(0, -rad), pc + Vector2(rad, 0), pc + Vector2(0, rad), pc + Vector2(-rad, 0),
		])
		draw_colored_polygon(diamond, col)
		draw_circle(pc, rad * 0.35, Color(1, 1, 1, 0.85))

	# ---- enemies
	for e in run.enemies:
		_draw_enemy(e)

	# ---- enemy shots
	for sh in run.enemy_shots:
		var sc: Vector2 = _wp(sh["pos"])
		var sr: float = float(sh["radius"])
		draw_circle(sc, sr * 2.4, Color(C_DANGER.r, C_DANGER.g, C_DANGER.b, 0.18))
		draw_circle(sc, sr, C_DANGER)
		draw_circle(sc, sr * 0.5, C_EMBER_HOT)
		if hc:
			draw_arc(sc, sr * 1.7, 0.0, TAU, 18, C_CREAM, 2.0)

	# ---- projectiles
	for pr in run.projectiles:
		var p1: Vector2 = _wp(pr["pos"])
		var vel: Vector2 = pr["vel"]
		var dir: Vector2 = vel.normalized() if vel.length() > 0.01 else Vector2.RIGHT
		var rr2: float = float(pr["radius"])
		if bool(pr.get("boomerang", false)):
			var spin: float = aw * 9.0 + float(pr.get("spin", 0.0))
			var ax: Vector2 = Vector2(cos(spin), sin(spin))
			var ay: Vector2 = Vector2(-ax.y, ax.x)
			draw_circle(p1, rr2 * 1.9, Color(C_EMBER.r, C_EMBER.g, C_EMBER.b, 0.2))
			draw_line(p1 - ax * rr2, p1 + ax * rr2, C_CREAM, max(3.0, rr2 * 0.38))
			draw_line(p1 - ay * rr2 * 0.8, p1 + ay * rr2 * 0.8, C_EMBER_HOT, max(3.0, rr2 * 0.3))
			draw_circle(p1, rr2 * 0.36, accent)
			continue
		var evolved: bool = rr2 >= 5.5
		var col: Color = C_EMBER_HOT if evolved else C_EMBER
		draw_line(p1 - dir * (16.0 if evolved else 10.0), p1, Color(col.r, col.g, col.b, 0.35), rr2 * 1.4)
		draw_circle(p1, rr2 * 2.0, Color(col.r, col.g, col.b, 0.22))
		draw_circle(p1, rr2, col)
		draw_circle(p1, rr2 * 0.45, C_CREAM)

	# ---- orbiting cinders
	for w in run.weapons:
		var orbs: Array = w.get("orbs", [])
		for op in orbs:
			var os: Vector2 = _wp(op)
			var halo: bool = str(w["id"]) == "ash_halo"
			var orad: float = 11.5 if halo else 8.0
			draw_circle(os, orad + 5.0, Color(accent.r, accent.g, accent.b, 0.18))
			draw_circle(os, orad, C_EMBER)
			draw_circle(os, orad * 0.6, C_EMBER_HOT)
			draw_circle(os - Vector2(orad * 0.2, orad * 0.2), orad * 0.22, C_CREAM)

	# ---- player
	_draw_player(pscr)

	# ---- foreground effects (beams, chain lightning, death puffs)
	for ef in run.effects:
		var kind2: String = str(ef["kind"])
		var life_ratio3: float = clampf(float(ef["life"]) / max(0.001, float(ef["max_life"])), 0.0, 1.0)
		if kind2 == "beam":
			var a: Vector2 = _wp(ef["a"])
			var b: Vector2 = _wp(ef["b"])
			var wd: float = float(ef["radius"])
			draw_line(a, b, Color(1.0, 0.5, 0.2, 0.28 * life_ratio3), wd * 2.4)
			draw_line(a, b, Color(1.0, 0.68, 0.35, 0.85 * life_ratio3), wd * 1.2)
			draw_line(a, b, Color(1.0, 0.96, 0.85, life_ratio3), max(1.5, wd * 0.45))
			draw_circle(b, wd * 1.3, Color(1.0, 0.7, 0.4, 0.25 * life_ratio3))
		elif kind2 == "chain":
			var pts_arr: Array = ef["points"]
			var prev: Vector2 = pscr
			for i in range(pts_arr.size()):
				var nxtp: Vector2 = _wp(pts_arr[i])
				draw_line(prev, nxtp, Color(0.55, 0.85, 1.0, 0.25 * life_ratio3), 6.0)
				draw_line(prev, nxtp, Color(0.85, 0.95, 1.0, 0.95 * life_ratio3), 2.2)
				draw_circle(nxtp, 4.5 * life_ratio3 + 1.5, Color(0.85, 0.95, 1.0, 0.8 * life_ratio3))
				prev = nxtp
		elif kind2 == "death":
			var dc: Vector2 = _wp(ef["pos"])
			var dr: float = float(ef["radius"]) * (1.2 - life_ratio3 * 0.6)
			draw_circle(dc, dr, Color(0.45, 0.3, 0.45, 0.35 * life_ratio3))
			draw_circle(dc, dr * 0.55, Color(accent.r, accent.g, accent.b, 0.5 * life_ratio3))

	# ---- surge tint + low HP vignette
	if Data.surge_active(run.time):
		var fog: Color = th["fog"]
		var pulse2: float = 0.5 + 0.5 * sin(aw * 5.0)
		draw_rect(Rect2(Vector2.ZERO, _vp), Color(fog.r, fog.g, fog.b, 0.07 + 0.05 * pulse2))
	if float(run.player["hp"]) / max(1.0, float(run.player["max_hp"])) < 0.3:
		var pulse3: float = 0.5 + 0.5 * sin(aw * 4.0)
		for i in range(4):
			var band: float = 16.0 + i * 10.0
			draw_rect(Rect2(0, 0, _vp.x, band), Color(0.75, 0.08, 0.05, 0.07 + 0.04 * pulse3))
			draw_rect(Rect2(0, _vp.y - band, _vp.x, band), Color(0.75, 0.08, 0.05, 0.07 + 0.04 * pulse3))
	_draw_vignette()


func _draw_props(aid: String, th: Dictionary, origin: Vector2, aw: float) -> void:
	match str(th["prop"]):
		"tomb":
			var props := [
				Vector2(52, 120), Vector2(664, 210), Vector2(60, 520), Vector2(660, 640),
				Vector2(70, 880), Vector2(650, 1010), Vector2(90, 1190), Vector2(630, 1220),
				Vector2(330, 64), Vector2(180, 1222),
			]
			for i in range(props.size()):
				var c: Vector2 = _wp(props[i])
				if c.x < -30 or c.x > _vp.x + 30 or c.y < -40 or c.y > _vp.y + 40:
					continue
				var tall: float = 20.0 + (i % 3) * 6.0
				draw_rect(Rect2(c.x - 7, c.y - tall + 4, 14, tall), Color(0.22, 0.21, 0.26))
				draw_circle(Vector2(c.x, c.y - tall + 4), 7.0, Color(0.22, 0.21, 0.26))
				draw_rect(Rect2(c.x - 5, c.y - tall + 3, 10, tall - 6), Color(0.28, 0.27, 0.33))
				draw_line(Vector2(c.x, c.y - tall + 1), Vector2(c.x, c.y - 4), Color(0.42, 0.4, 0.46, 0.6), 1.0)
				draw_line(Vector2(c.x - 4, c.y - tall + 8), Vector2(c.x + 4, c.y - tall + 8), Color(0.42, 0.4, 0.46, 0.6), 1.0)
				draw_circle(Vector2(c.x, c.y + 2), 9.0, Color(0, 0, 0, 0.28))
		"kiln":
			var kilns := [
				Vector2(80, 180), Vector2(640, 240), Vector2(70, 560), Vector2(650, 700),
				Vector2(90, 960), Vector2(630, 1080), Vector2(360, 90), Vector2(250, 1210), Vector2(520, 1200),
			]
			for i in range(kilns.size()):
				var c2: Vector2 = _wp(kilns[i])
				if c2.x < -40 or c2.x > _vp.x + 40 or c2.y < -50 or c2.y > _vp.y + 50:
					continue
				var gl: float = 0.65 + 0.35 * sin(aw * 2.5 + float(i) * 1.4)
				draw_circle(c2 + Vector2(0, -6), 30.0, Color(1.0, 0.45, 0.15, 0.08 * gl))
				draw_rect(Rect2(c2.x - 19, c2.y - 24, 38, 42), Color("5a2e1c"))
				draw_circle(c2 + Vector2(0, -24), 19.0, Color("5a2e1c"))
				draw_rect(Rect2(c2.x - 14, c2.y - 22, 28, 36), Color("2a140e"))
				draw_circle(c2 + Vector2(0, -22), 14.0, Color("2a140e"))
				draw_rect(Rect2(c2.x - 9, c2.y - 14, 18, 22), Color(1.0, 0.5, 0.2, 0.55 + 0.35 * gl))
				draw_rect(Rect2(c2.x - 22, c2.y + 12, 44, 6), Color("7a4026"))
				draw_line(Vector2(c2.x - 12, c2.y - 34), Vector2(c2.x - 12, c2.y - 48), Color(0.25, 0.15, 0.12), 2.0)
				draw_line(Vector2(c2.x + 12, c2.y - 34), Vector2(c2.x + 12, c2.y - 48), Color(0.25, 0.15, 0.12), 2.0)
				draw_circle(c2 + Vector2(0, 4), 18.0, Color(0, 0, 0, 0.22))
		"pool":
			var pools := [
				Vector2(120, 200), Vector2(600, 320), Vector2(100, 600), Vector2(620, 760),
				Vector2(120, 1000), Vector2(560, 1120), Vector2(360, 130), Vector2(230, 1180),
			]
			for i in range(pools.size()):
				var c3: Vector2 = _wp(pools[i])
				if c3.x < -60 or c3.x > _vp.x + 60 or c3.y < -60 or c3.y > _vp.y + 60:
					continue
				var rx: float = 28.0 + (i % 3) * 9.0
				var ry: float = 16.0 + (i % 2) * 5.0
				_fill_ellipse(c3, rx, ry, Color(0.10, 0.26, 0.29, 0.72))
				_fill_ellipse(c3 + Vector2(0, -2), rx * 0.78, ry * 0.62, Color(0.17, 0.38, 0.4, 0.55))
				var sh: float = sin(aw * 2.0 + float(i)) * 4.0
				draw_line(c3 + Vector2(-rx * 0.5 + sh, -2), c3 + Vector2(rx * 0.1 + sh, -2), Color(0.58, 0.86, 0.84, 0.35), 1.5)
				# reeds on the bank
				for r in range(3):
					var rp: Vector2 = c3 + Vector2(rx * 0.75 + r * 4.0, ry * 0.2)
					draw_line(rp, rp + Vector2(2.0, -16.0 - r * 3.0), Color(0.3, 0.46, 0.36, 0.8), 1.5)
			# gate pillars top and bottom
			for gy in [70.0, 1210.0]:
				var gp: Vector2 = _wp(Vector2(360, gy))
				for side in [-70.0, 70.0]:
					draw_rect(Rect2(gp.x + side - 12, gp.y - 26, 24, 52), Color("3c5a5c"))
					draw_rect(Rect2(gp.x + side - 16, gp.y - 32, 32, 8), Color("557d7e"))
					draw_circle(gp + Vector2(side, -36), 6.0, Color(0.45, 0.85, 0.82, 0.4))
		"column":
			var cols := [
				Vector2(80, 160), Vector2(640, 220), Vector2(70, 520), Vector2(650, 680),
				Vector2(90, 960), Vector2(630, 1080), Vector2(180, 1220), Vector2(540, 1220),
				Vector2(360, 72),
			]
			for i in range(cols.size()):
				var c4: Vector2 = _wp(cols[i])
				if c4.x < -40 or c4.x > _vp.x + 40 or c4.y < -60 or c4.y > _vp.y + 60:
					continue
				var ch: float = 44.0 + (i % 3) * 10.0
				draw_rect(Rect2(c4.x - 11, c4.y - ch, 22, ch), Color("3a2e4c"))
				draw_rect(Rect2(c4.x - 8, c4.y - ch, 8, ch), Color("4f3f66"))
				draw_rect(Rect2(c4.x - 16, c4.y - ch - 6, 32, 7), Color("6b5488"))
				draw_rect(Rect2(c4.x - 16, c4.y - 4, 32, 7), Color("594673"))
				draw_line(Vector2(c4.x - 3, c4.y - ch * 0.7), Vector2(c4.x + 2, c4.y - ch * 0.4), Color(0, 0, 0, 0.35), 1.5)
				draw_circle(c4 + Vector2(0, 3), 15.0, Color(0, 0, 0, 0.25))
			# faint crown sigil in the centre
			var sig: Vector2 = _wp(Data.WORLD_SIZE * 0.5)
			draw_arc(sig, 150.0, 0.0, TAU, 64, Color(0.84, 0.64, 1.0, 0.12), 2.0)
			draw_arc(sig, 110.0, 0.0, TAU, 48, Color(0.84, 0.64, 1.0, 0.10), 1.5)
			for k in range(5):
				var ang2: float = aw * 0.2 + TAU * float(k) / 5.0
				draw_line(sig + Vector2(cos(ang2), sin(ang2)) * 110.0, sig + Vector2(cos(ang2), sin(ang2)) * 150.0, Color(0.84, 0.64, 1.0, 0.10), 1.5)


func _draw_border(origin: Vector2, ws: Vector2, wall: Color, wall_hi: Color, accent: Color) -> void:
	var th := 14.0
	draw_rect(Rect2(origin.x - th, origin.y - th, ws.x + th * 2, th), wall)
	draw_rect(Rect2(origin.x - th, origin.y + ws.y, ws.x + th * 2, th), wall)
	draw_rect(Rect2(origin.x - th, origin.y, th, ws.y), wall)
	draw_rect(Rect2(origin.x + ws.x, origin.y, th, ws.y), wall)
	var step := 40.0
	var x: float = origin.x - th
	while x < origin.x + ws.x + th:
		draw_line(Vector2(x, origin.y - th), Vector2(x, origin.y), Color(wall_hi.r, wall_hi.g, wall_hi.b, 0.75), 1.0)
		draw_line(Vector2(x, origin.y + ws.y), Vector2(x, origin.y + ws.y + th), Color(wall_hi.r, wall_hi.g, wall_hi.b, 0.75), 1.0)
		x += step
	var y: float = origin.y
	while y < origin.y + ws.y:
		draw_line(Vector2(origin.x - th, y), Vector2(origin.x, y), Color(wall_hi.r, wall_hi.g, wall_hi.b, 0.75), 1.0)
		draw_line(Vector2(origin.x + ws.x, y), Vector2(origin.x + ws.x + th, y), Color(wall_hi.r, wall_hi.g, wall_hi.b, 0.75), 1.0)
		y += step
	draw_rect(Rect2(origin.x - th, origin.y - th, ws.x + th * 2, ws.y + th * 2), Color(accent.r, accent.g, accent.b, 0.14), false, 1.5)


func _draw_enemy(e: Dictionary) -> void:
	var c: Vector2 = _wp(e["pos"])
	if c.x < -40 or c.x > _vp.x + 40 or c.y < -40 or c.y > _vp.y + 40:
		return
	var r: float = float(e["radius"])
	var typ: String = str(e["type"])
	var flash: float = float(e["flash"])
	var t: float = main.anim_time
	draw_circle(c + Vector2(0, r * 0.72), r * 0.8, Color(0, 0, 0, 0.35))
	match typ:
		"shade":
			draw_circle(c, r, C_SHADE)
			draw_arc(c, r, 0.0, TAU, 20, C_SHADE_HI, 1.5)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-r * 0.9, -r * 0.2), c + Vector2(0, -r * 1.55), c + Vector2(r * 0.9, -r * 0.2),
			]), Color("1a1424"))
			draw_circle(c + Vector2(-r * 0.34, -r * 0.08), r * 0.2, C_CREAM)
			draw_circle(c + Vector2(r * 0.34, -r * 0.08), r * 0.2, C_CREAM)
			draw_circle(c + Vector2(-r * 0.34, -r * 0.08), r * 0.09, C_EMBER)
			draw_circle(c + Vector2(r * 0.34, -r * 0.08), r * 0.09, C_EMBER)
		"runner":
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(0, -r * 1.2), c + Vector2(r, r * 0.7), c + Vector2(-r, r * 0.7),
			]), C_RUNNER)
			draw_arc(c, r, 0.0, TAU, 16, Color(1.0, 0.55, 0.35, 0.55), 1.2)
			draw_circle(c + Vector2(-r * 0.3, 0), r * 0.18, C_EMBER_HOT)
			draw_circle(c + Vector2(r * 0.3, 0), r * 0.18, C_EMBER_HOT)
			draw_line(c + Vector2(-r, r * 0.3), c + Vector2(-r * 1.8, r * 0.7), Color(0.8, 0.35, 0.2, 0.35), 1.5)
		"brute":
			draw_rect(Rect2(c.x - r, c.y - r, r * 2.0, r * 2.0), C_BRUTE)
			draw_rect(Rect2(c.x - r * 1.25, c.y - r * 0.6, r * 0.5, r * 1.1), Color("52291f"))
			draw_rect(Rect2(c.x + r * 0.75, c.y - r * 0.6, r * 0.5, r * 1.1), Color("52291f"))
			draw_rect(Rect2(c.x - r, c.y - r, r * 2.0, r * 0.5), Color("8a4b37"))
			draw_line(Vector2(c.x - r * 0.5, c.y - r + 2), Vector2(c.x - r * 0.5, c.y + r - 2), Color(0, 0, 0, 0.2), 1.0)
			draw_line(Vector2(c.x + r * 0.2, c.y - r + 2), Vector2(c.x + r * 0.2, c.y + r - 2), Color(0, 0, 0, 0.2), 1.0)
			draw_circle(c + Vector2(-r * 0.38, -r * 0.25), r * 0.15, C_EMBER_HOT)
			draw_circle(c + Vector2(r * 0.38, -r * 0.25), r * 0.15, C_EMBER_HOT)
			_draw_small_hp(c, r, e)
		"warden":
			var charging: bool = float(e.get("charge_time", 0.0)) > 0.0
			if charging:
				var cd: Vector2 = e.get("charge_dir", Vector2.RIGHT)
				for k in range(3):
					draw_line(c - cd * (r + 8 + k * 7), c - cd * (r + 24 + k * 9), Color(1.0, 0.6, 0.3, 0.35), 3.0)
			# furnace golem
			draw_rect(Rect2(c.x - r, c.y - r * 0.85, r * 2.0, r * 1.8), Color("6a3824"))
			draw_rect(Rect2(c.x - r * 1.15, c.y - r * 0.5, r * 0.45, r * 1.2), Color("4f2919"))
			draw_rect(Rect2(c.x + r * 0.7, c.y - r * 0.5, r * 0.45, r * 1.2), Color("4f2919"))
			draw_rect(Rect2(c.x - r * 0.7, c.y - r * 1.25, r * 0.42, r * 0.5), Color("8a4a2c"))
			draw_rect(Rect2(c.x + r * 0.28, c.y - r * 1.25, r * 0.42, r * 0.5), Color("8a4a2c"))
			draw_line(Vector2(c.x - r * 0.72, c.y - r * 0.85), Vector2(c.x + r * 0.72, c.y - r * 0.85), Color("a85c34"), 2.0)
			# furnace mouth
			var glow: float = 0.65 + 0.35 * sin(t * 6.0)
			draw_rect(Rect2(c.x - r * 0.42, c.y - r * 0.1, r * 0.84, r * 0.6), Color("1c0e0a"))
			draw_rect(Rect2(c.x - r * 0.3, c.y, r * 0.6, r * 0.36), Color(1.0, 0.5, 0.18, 0.65 + 0.3 * glow))
			draw_circle(c + Vector2(0, r * 0.16), r * 0.2, Color(1.0, 0.8, 0.4, glow))
			draw_circle(c + Vector2(-r * 0.34, -r * 0.42), r * 0.14, C_EMBER_HOT)
			draw_circle(c + Vector2(r * 0.34, -r * 0.42), r * 0.14, C_EMBER_HOT)
		"choir":
			# floating bell-chapel with three masks
			var floaty: float = sin(t * 2.4) * 2.5
			var fc: Vector2 = c + Vector2(0, floaty)
			draw_arc(fc, r * 1.55, 0.0, TAU, 28, Color(0.5, 0.85, 0.82, 0.35 + 0.15 * sin(t * 3.0)), 1.5)
			draw_colored_polygon(PackedVector2Array([
				fc + Vector2(-r * 1.05, r * 0.9), fc + Vector2(-r * 0.55, -r * 0.5),
				fc + Vector2(0, -r * 1.2), fc + Vector2(r * 0.55, -r * 0.5), fc + Vector2(r * 1.05, r * 0.9),
			]), Color("2d2744"))
			draw_arc(fc + Vector2(0, 0), r * 0.95, PI * 1.08, PI * 1.92, 20, Color("5f5585"), 2.0)
			for k in [-1, 0, 1]:
				var mc: Vector2 = fc + Vector2(float(k) * r * 0.52, -r * 0.12 + absf(float(k)) * r * 0.12)
				draw_circle(mc, r * 0.3, C_CREAM)
				draw_circle(mc + Vector2(0, r * 0.09), r * 0.13, Color("151020"))
				if k == 0:
					draw_circle(mc + Vector2(0, r * 0.09), r * 0.06, C_TEAL)
			# dangling bells
			for k in [-1, 1]:
				var bp: Vector2 = fc + Vector2(float(k) * r * 0.72, r * 0.65)
				draw_line(fc + Vector2(float(k) * r * 0.72, r * 0.25), bp, Color("8a7f9a"), 1.5)
				draw_circle(bp, r * 0.16, C_EMBER_HOT)
		"watcher":
			for i in range(8):
				var ang: float = t * 0.5 + TAU * float(i) / 8.0
				var inner: Vector2 = c + Vector2(cos(ang), sin(ang)) * r * 0.8
				var outer: Vector2 = c + Vector2(cos(ang), sin(ang)) * r * 1.55
				draw_line(inner, outer, Color(0.55, 0.32, 0.75, 0.55), 3.0)
				draw_circle(outer, 2.2, Color(1.0, 0.55, 0.3, 0.8))
			draw_circle(c, r, C_BOSS)
			draw_arc(c, r, 0.0, TAU, 36, Color(0.75, 0.45, 0.9, 0.65), 2.5)
			draw_circle(c, r * 0.66, Color("120d18"))
			draw_circle(c, r * 0.52, C_CREAM)
			var pscr: Vector2 = _wp(main.run.player["pos"])
			var look: Vector2 = (pscr - c).normalized() if pscr.distance_to(c) > 0.1 else Vector2.ZERO
			draw_circle(c + look * r * 0.16, r * 0.24, C_EMBER)
			draw_circle(c + look * r * 0.16, r * 0.11, Color("1a0d0a"))
			draw_arc(c, r * 1.12, 0.0, TAU, 40, Color(0.9, 0.45, 0.25, 0.3 + 0.15 * sin(t * 4.0)), 2.0)
		_:
			draw_circle(c, r, C_SHADE)
	if bool(main.high_contrast):
		draw_arc(c, r + 1.8, 0.0, TAU, 26, Color(1.0, 0.96, 0.86, 0.95), 2.4)
	if flash > 0.0:
		draw_circle(c, r + 1.0, Color(1, 1, 1, clampf(flash * 6.0, 0.0, 0.95 if bool(main.high_contrast) else 0.75)))


func _draw_small_hp(c: Vector2, r: float, e: Dictionary) -> void:
	var ratio: float = clampf(float(e["hp"]) / max(1.0, float(e["max_hp"])), 0.0, 1.0)
	draw_rect(Rect2(c.x - r, c.y - r - 9, r * 2.0, 3.0), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(c.x - r, c.y - r - 9, r * 2.0 * ratio, 3.0), C_DANGER)


func _draw_player(c: Vector2) -> void:
	var run = main.run
	var p: Dictionary = run.player
	var t: float = main.anim_time
	var th: Dictionary = THEMES.get(str(run.arena_id), THEMES["dead_mound"])
	var accent: Color = th["accent"]
	draw_circle(c + Vector2(0, 9), 9.0, Color(0, 0, 0, 0.4))
	var body_col := Color("2a2230")
	var trim := C_CREAM
	match str(run.character_id):
		"brickwright":
			body_col = Color("4d2c24")
			trim = C_EMBER_HOT
		"bell_dancer":
			body_col = Color("1d3a3c")
			trim = C_TEAL
		"glass_monk":
			body_col = Color("232c44")
			trim = Color("9cc8ff")
		"tide_bearer":
			body_col = Color("193a3c")
			trim = Color("8ee0d1")
		"cinder_acolyte":
			body_col = Color("3c1d28")
			trim = Color("ffb28a")
	draw_circle(c, 9.5, body_col)
	draw_arc(c, 9.5, 0.0, TAU, 24, trim, 1.6)
	draw_circle(c + Vector2(0, -9.0), 6.0, trim)
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(-7.5, -9.5), c + Vector2(0, -20.0), c + Vector2(7.5, -9.5),
	]), body_col)
	draw_circle(c + Vector2(-2.1, -9.0), 1.0, Color("141018"))
	draw_circle(c + Vector2(2.1, -9.0), 1.0, Color("141018"))
	match str(run.character_id):
		"brickwright":
			draw_rect(Rect2(c.x + 8.0, c.y - 5.0, 5.0, 13.0), Color("7c4a3a"))
			draw_rect(Rect2(c.x + 7.0, c.y - 6.0, 8.0, 4.0), C_EMBER_HOT)
		"bell_dancer":
			draw_arc(c + Vector2(-11.0, 1.0), 4.0, PI * 0.1, PI * 0.9, 10, C_TEAL, 2.0)
			draw_circle(c + Vector2(-11.0, 4.0), 1.6, C_EMBER_HOT)
		"glass_monk":
			draw_line(c + Vector2(10.0, -8.0), c + Vector2(13.0, 12.0), C_CREAM, 2.0)
			draw_circle(c + Vector2(13.0, -8.0), 2.6, Color("9cc8ff"))
		"tide_bearer":
			draw_arc(c + Vector2(12.0, 1.0), 5.0, -PI * 0.5, PI * 0.5, 8, C_TEAL, 2.0)
			draw_circle(c + Vector2(12.0, -4.0), 2.6, C_EMBER_HOT)
		"cinder_acolyte":
			for k in range(3):
				var a2: float = t * 2.0 + TAU * float(k) / 3.0
				draw_circle(c + Vector2(cos(a2), sin(a2)) * 13.0, 2.0, C_EMBER_HOT)
		_:
			var bob: float = sin(t * 5.0) * 1.0
			draw_circle(c + Vector2(12.0, 1.0 + bob), 6.5, Color(accent.r, accent.g, accent.b, 0.22))
			draw_circle(c + Vector2(12.0, 1.0 + bob), 3.2, C_EMBER_HOT)
			draw_circle(c + Vector2(12.0, 1.0 + bob), 1.5, C_CREAM)
	if float(p.get("hurt_flash", 0.0)) > 0.0:
		draw_circle(c, 12.0, Color(1.0, 0.2, 0.15, 0.45))
	var move: Vector2 = main.last_move_dir
	if move.length() > 0.1:
		draw_circle(c + move.normalized() * 14.0, 1.8, C_CREAM)