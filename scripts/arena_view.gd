extends Node2D
## Custom-drawn arena + menu ambience for Dead Mound (no external art needed).

const Data = preload("res://scripts/dead_mound_data.gd")

const C_VOID := Color("0a080c")
const C_GROUND := Color("141118")
const C_GROUND2 := Color("1b1620")
const C_BRICK := Color("4a2f2c")
const C_BRICK_HI := Color("6b4238")
const C_STONE := Color("3a3742")
const C_EMBER := Color("ff8a3d")
const C_EMBER_HOT := Color("ffc06a")
const C_CREAM := Color("f2e6cf")
const C_MUTED := Color("a3948a")
const C_TEAL := Color("74d6c4")
const C_DANGER := Color("e2483d")
const C_SHADE := Color("2a2036")
const C_SHADE_HI := Color("46345a")
const C_RUNNER := Color("8a3a2c")
const C_BRUTE := Color("6e3d33")
const C_BOSS := Color("231829")

var main
var _off := Vector2.ZERO
var _vp := Vector2(360, 640)


func _draw() -> void:
	if main == null:
		return
	_vp = get_viewport_rect().size
	if main.mode in ["menu", "characters", "talents", "howto"] or main.run == null:
		_draw_menu_backdrop()
	else:
		_draw_world()


func _hash(x: int, y: int) -> int:
	var h: int = (x * 374761393 + y * 668265263) & 0x7fffffff
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))


func _wp(w: Vector2) -> Vector2:
	return w + _off


func _draw_menu_backdrop() -> void:
	var t: float = main.anim_time
	draw_rect(Rect2(Vector2.ZERO, _vp), Color("0b090d"))
	# layered ember haze behind the mound
	var cx: float = _vp.x * 0.5
	var horizon: float = _vp.y * 0.70
	for i in range(5):
		var rr: float = _vp.x * (0.62 - 0.1 * i)
		var a: float = 0.035 + 0.012 * i
		draw_circle(Vector2(cx, horizon - 40.0), rr, Color(0.85, 0.32, 0.16, a))
	# stars / drifting ash
	for i in range(46):
		var sx: float = fmod(float(i) * 97.13 + 13.0, _vp.x)
		var base_y: float = fmod(float(i) * 53.7 + 7.0, _vp.y * 0.62)
		var sy: float = base_y + sin(t * (0.25 + (i % 5) * 0.07) + i) * 7.0
		var tw: float = 0.35 + 0.35 * sin(t * 1.3 + float(i) * 1.7)
		draw_circle(Vector2(sx, sy), 1.0 + (i % 3) * 0.4, Color(0.95, 0.82, 0.68, clampf(tw, 0.1, 0.8)))
	# far mound silhouette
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
	# ridge highlight
	draw_polyline(PackedVector2Array([
		Vector2(cx - mw * 0.22, horizon - 6.0),
		Vector2(cx - mw * 0.08, horizon - 58.0),
		Vector2(cx + 0.0, horizon - 78.0),
		Vector2(cx + mw * 0.10, horizon - 48.0),
		Vector2(cx + mw * 0.24, horizon - 2.0),
	]), Color(0.85, 0.42, 0.24, 0.22), 1.5)
	# mound doorway with pulsing ember light
	var door := Vector2(cx, horizon - 4.0)
	var pulse: float = 0.65 + 0.35 * sin(t * 2.2)
	for i in range(4):
		draw_circle(door, 46.0 - i * 9.0, Color(1.0, 0.5, 0.2, 0.05 * pulse + 0.02 * i))
	draw_rect(Rect2(door.x - 16.0, door.y - 22.0, 32.0, 40.0), Color("0d0a0f"))
	draw_circle(Vector2(door.x, door.y - 18.0), 16.0, Color("0d0a0f"))
	draw_arc(Vector2(door.x, door.y - 2.0), 20.0, PI, TAU, 20, Color(0.55, 0.35, 0.28, 0.7), 2.0)
	draw_rect(Rect2(door.x - 9.0, door.y - 12.0, 18.0, 22.0), Color(1.0, 0.52, 0.22, 0.18 * pulse))
	draw_circle(Vector2(door.x, door.y + 2.0), 4.0 + sin(t * 3.0), Color(1.0, 0.7, 0.35, 0.8 * pulse))
	# foreground ridge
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
	# drifting embers
	for i in range(26):
		var ex: float = fmod(float(i) * 73.7 + sin(t * 0.5 + i) * 22.0 + 5000.0, _vp.x)
		var speed: float = 9.0 + (i % 5) * 4.0
		var ey: float = _vp.y - 30.0 - fmod(t * speed + float(i) * 41.0, _vp.y * 0.78)
		var ea: float = 0.25 + 0.3 * sin(t * 2.0 + float(i))
		draw_circle(Vector2(ex, ey), 1.2 + (i % 4) * 0.5, Color(1.0, 0.55, 0.25, clampf(ea, 0.05, 0.7)))
	# vignette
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
	draw_rect(Rect2(Vector2.ZERO, _vp), C_VOID)

	# ---- world bounds and ground
	var origin: Vector2 = _wp(Vector2.ZERO)
	draw_rect(Rect2(origin, view_world), C_GROUND)
	var cell := 64.0
	var cols: int = int(view_world.x / cell)
	var rows: int = int(view_world.y / cell)
	for ty in range(rows):
		for tx in range(cols):
			var h: int = _hash(tx, ty)
			var base := Vector2(origin.x + tx * cell, origin.y + ty * cell)
			if h % 5 == 0:
				draw_rect(Rect2(base, Vector2(cell, cell)), Color(0.115, 0.095, 0.13, 0.55))
			if h % 7 == 0:
				draw_circle(base + Vector2(16 + h % 30, 20 + (h >> 4) % 26), 9.0 + (h % 4) * 2.0, Color(0.08, 0.065, 0.09, 0.55))
			if h % 9 == 0:
				var cx0: float = base.x + 8 + (h % 40)
				var cy0: float = base.y + 12 + ((h >> 3) % 36)
				draw_line(Vector2(cx0, cy0), Vector2(cx0 + 14, cy0 + 6), Color(0.29, 0.22, 0.2, 0.35), 1.0)
				draw_line(Vector2(cx0 + 14, cy0 + 6), Vector2(cx0 + 22, cy0 + 2), Color(0.29, 0.22, 0.2, 0.3), 1.0)
			if h % 17 == 1:
				draw_circle(base + Vector2(30, 34), 1.5, Color(0.85, 0.5, 0.28, 0.35))
	# faint grid
	for tx in range(cols + 1):
		var gx: float = origin.x + tx * cell
		draw_line(Vector2(gx, origin.y), Vector2(gx, origin.y + view_world.y), Color(0.35, 0.28, 0.3, 0.05), 1.0)
	for ty in range(rows + 1):
		var gy: float = origin.y + ty * cell
		draw_line(Vector2(origin.x, gy), Vector2(origin.x + view_world.x, gy), Color(0.35, 0.28, 0.3, 0.05), 1.0)

	# tombstones and ruined posts along the edges (fixed, deterministic)
	var props := [
		Vector2(52, 120), Vector2(664, 210), Vector2(60, 520), Vector2(660, 640),
		Vector2(70, 880), Vector2(650, 1010), Vector2(90, 1190), Vector2(630, 1220),
		Vector2(330, 64), Vector2(180, 1222),
	]
	for i in range(props.size()):
		var pp: Vector2 = props[i]
		var c := _wp(pp)
		if c.x < -30 or c.x > _vp.x + 30 or c.y < -40 or c.y > _vp.y + 40:
			continue
		var tall: float = 20.0 + (i % 3) * 6.0
		draw_rect(Rect2(c.x - 7, c.y - tall + 4, 14, tall), Color(0.22, 0.21, 0.26))
		draw_circle(Vector2(c.x, c.y - tall + 4), 7.0, Color(0.22, 0.21, 0.26))
		draw_rect(Rect2(c.x - 5, c.y - tall + 3, 10, tall - 6), Color(0.28, 0.27, 0.33))
		draw_line(Vector2(c.x, c.y - tall + 1), Vector2(c.x, c.y - 4), Color(0.42, 0.4, 0.46, 0.6), 1.0)
		draw_line(Vector2(c.x - 4, c.y - tall + 8), Vector2(c.x + 4, c.y - tall + 8), Color(0.42, 0.4, 0.46, 0.6), 1.0)
		draw_circle(Vector2(c.x, c.y + 2), 9.0, Color(0, 0, 0, 0.28))

	# border wall (bricks)
	_draw_border(origin, view_world)

	# ---- warm player light on the ground
	var pscr: Vector2 = _wp(ppos)
	for i in range(3):
		draw_circle(pscr, 150.0 - i * 36.0, Color(1.0, 0.62, 0.32, 0.028 + i * 0.012))

	# ---- ground effects
	for ef in run.effects:
		var kind: String = str(ef["kind"])
		if kind in ["nova", "blast", "surge", "echo_clear"]:
			var life_ratio: float = clampf(float(ef["life"]) / max(0.001, float(ef["max_life"])), 0.0, 1.0)
			var c: Vector2 = _wp(ef["pos"])
			var rr: float = float(ef["radius"]) * (1.0 - life_ratio * 0.45)
			match kind:
				"nova", "blast":
					draw_arc(c, rr, 0.0, TAU, 40, Color(C_EMBER.r, C_EMBER.g, C_EMBER.b, life_ratio * 0.85), 3.0)
					draw_arc(c, rr * 0.82, 0.0, TAU, 32, Color(C_EMBER_HOT.r, C_EMBER_HOT.g, C_EMBER_HOT.b, life_ratio * 0.45), 2.0)
				"surge":
					draw_arc(c, rr, 0.0, TAU, 48, Color(C_DANGER.r, C_DANGER.g, C_DANGER.b, life_ratio * 0.6), 4.0)
				"echo_clear":
					draw_circle(c, rr, Color(C_TEAL.r, C_TEAL.g, C_TEAL.b, life_ratio * 0.10))
					draw_arc(c, rr, 0.0, TAU, 56, Color(C_TEAL.r, C_TEAL.g, C_TEAL.b, life_ratio * 0.9), 4.0)
					draw_arc(c, rr * 0.72, 0.0, TAU, 48, Color(0.9, 1.0, 0.97, life_ratio * 0.55), 2.0)
					draw_arc(c, rr * 0.45, 0.0, TAU, 36, Color(C_TEAL.r, C_TEAL.g, C_TEAL.b, life_ratio * 0.45), 2.0)
		elif kind == "hurt":
			var life_ratio2: float = clampf(float(ef["life"]) / max(0.001, float(ef["max_life"])), 0.0, 1.0)
			draw_arc(_wp(ef["pos"]), 14.0 + (1.0 - life_ratio2) * 14.0, 0.0, TAU, 24, Color(C_DANGER.r, C_DANGER.g, C_DANGER.b, life_ratio2), 2.0)

	# ---- pickups
	for pk in run.pickups:
		var pc: Vector2 = _wp(pk["pos"])
		if pc.x < -20 or pc.x > _vp.x + 20 or pc.y < -20 or pc.y > _vp.y + 20:
			continue
		var pulse: float = 0.75 + 0.25 * sin(main.anim_time * 6.0 + pc.x * 0.05)
		var big: bool = int(pk["echo"]) > 1
		var rad: float = (4.2 if big else 3.2) * pulse
		draw_circle(pc, rad * 2.3, Color(1.0, 0.55, 0.25, 0.16))
		var col := C_TEAL if big else C_EMBER_HOT
		var diamond := PackedVector2Array([
			pc + Vector2(0, -rad), pc + Vector2(rad, 0), pc + Vector2(0, rad), pc + Vector2(-rad, 0),
		])
		draw_colored_polygon(diamond, col)
		draw_circle(pc, rad * 0.35, Color(1, 1, 1, 0.85))

	# ---- enemies
	for e in run.enemies:
		_draw_enemy(e)

	# ---- projectiles
	for pr in run.projectiles:
		var p1: Vector2 = _wp(pr["pos"])
		var vel: Vector2 = pr["vel"]
		var dir: Vector2 = vel.normalized() if vel.length() > 0.01 else Vector2.RIGHT
		var rr2: float = float(pr["radius"])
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
			draw_circle(os, orad + 5.0, Color(1.0, 0.5, 0.2, 0.18))
			draw_circle(os, orad, C_EMBER)
			draw_circle(os, orad * 0.6, C_EMBER_HOT)
			draw_circle(os - Vector2(orad * 0.2, orad * 0.2), orad * 0.22, C_CREAM)

	# ---- player
	_draw_player(pscr)

	# ---- foreground effects (beams, death puffs)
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
		elif kind2 == "death":
			var dc: Vector2 = _wp(ef["pos"])
			var dr: float = float(ef["radius"]) * (1.2 - life_ratio3 * 0.6)
			draw_circle(dc, dr, Color(0.45, 0.3, 0.45, 0.35 * life_ratio3))
			draw_circle(dc, dr * 0.55, Color(1.0, 0.6, 0.3, 0.5 * life_ratio3))

	# ---- surge tint + low HP vignette
	if Data.surge_active(run.time):
		var pulse2: float = 0.5 + 0.5 * sin(main.anim_time * 5.0)
		draw_rect(Rect2(Vector2.ZERO, _vp), Color(0.65, 0.08, 0.06, 0.06 + 0.05 * pulse2))
	if float(run.player["hp"]) / max(1.0, float(run.player["max_hp"])) < 0.3:
		var pulse3: float = 0.5 + 0.5 * sin(main.anim_time * 4.0)
		for i in range(4):
			var band: float = 16.0 + i * 10.0
			draw_rect(Rect2(0, 0, _vp.x, band), Color(0.75, 0.08, 0.05, 0.07 + 0.04 * pulse3))
			draw_rect(Rect2(0, _vp.y - band, _vp.x, band), Color(0.75, 0.08, 0.05, 0.07 + 0.04 * pulse3))
	_draw_vignette()


func _draw_border(origin: Vector2, ws: Vector2) -> void:
	var th := 14.0
	draw_rect(Rect2(origin.x - th, origin.y - th, ws.x + th * 2, th), C_BRICK)
	draw_rect(Rect2(origin.x - th, origin.y + ws.y, ws.x + th * 2, th), C_BRICK)
	draw_rect(Rect2(origin.x - th, origin.y, th, ws.y), C_BRICK)
	draw_rect(Rect2(origin.x + ws.x, origin.y, th, ws.y), C_BRICK)
	# brick highlight ticks
	var step := 40.0
	var x: float = origin.x - th
	while x < origin.x + ws.x + th:
		draw_line(Vector2(x, origin.y - th), Vector2(x, origin.y), Color(0.42, 0.26, 0.24, 0.7), 1.0)
		draw_line(Vector2(x, origin.y + ws.y), Vector2(x, origin.y + ws.y + th), Color(0.42, 0.26, 0.24, 0.7), 1.0)
		x += step
	var y: float = origin.y
	while y < origin.y + ws.y:
		draw_line(Vector2(origin.x - th, y), Vector2(origin.x, y), Color(0.42, 0.26, 0.24, 0.7), 1.0)
		draw_line(Vector2(origin.x + ws.x, y), Vector2(origin.x + ws.x + th, y), Color(0.42, 0.26, 0.24, 0.7), 1.0)
		y += step
	draw_rect(Rect2(origin.x - th, origin.y - th, ws.x + th * 2, ws.y + th * 2), Color(0.95, 0.45, 0.2, 0.12), false, 1.5)


func _draw_enemy(e: Dictionary) -> void:
	var c: Vector2 = _wp(e["pos"])
	if c.x < -40 or c.x > _vp.x + 40 or c.y < -40 or c.y > _vp.y + 40:
		return
	var r: float = float(e["radius"])
	var typ: String = str(e["type"])
	var flash: float = float(e["flash"])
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
			# streak trail aimed at the player
			var dir: Vector2 = (Vector2.ZERO if c.distance_to(Vector2.ZERO) < 1.0 else Vector2.RIGHT)
			draw_line(c + Vector2(-r, r * 0.3), c + dir * 0.0 + Vector2(-r * 1.8, r * 0.7), Color(0.8, 0.35, 0.2, 0.35), 1.5)
		"brute":
			draw_rect(Rect2(c.x - r, c.y - r, r * 2.0, r * 2.0), C_BRUTE)
			draw_rect(Rect2(c.x - r * 1.25, c.y - r * 0.6, r * 0.5, r * 1.1), Color("52291f"))
			draw_rect(Rect2(c.x + r * 0.75, c.y - r * 0.6, r * 0.5, r * 1.1), Color("52291f"))
			draw_rect(Rect2(c.x - r, c.y - r, r * 2.0, r * 0.5), Color("8a4b37"))
			draw_line(Vector2(c.x - r * 0.5, c.y - r + 2), Vector2(c.x - r * 0.5, c.y + r - 2), Color(0, 0, 0, 0.2), 1.0)
			draw_line(Vector2(c.x + r * 0.2, c.y - r + 2), Vector2(c.x + r * 0.2, c.y + r - 2), Color(0, 0, 0, 0.2), 1.0)
			draw_circle(c + Vector2(-r * 0.38, -r * 0.25), r * 0.15, C_EMBER_HOT)
			draw_circle(c + Vector2(r * 0.38, -r * 0.25), r * 0.15, C_EMBER_HOT)
			# small hp bar
			var ratio: float = clampf(float(e["hp"]) / max(1.0, float(e["max_hp"])), 0.0, 1.0)
			draw_rect(Rect2(c.x - r, c.y - r - 9, r * 2.0, 3.0), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(c.x - r, c.y - r - 9, r * 2.0 * ratio, 3.0), C_DANGER)
		"watcher":
			var t: float = main.anim_time
			# rotating dark spokes / ribs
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
			# slit pupil follows the player
			var pscr: Vector2 = _wp(main.run.player["pos"])
			var look: Vector2 = (pscr - c).normalized() if pscr.distance_to(c) > 0.1 else Vector2.ZERO
			draw_circle(c + look * r * 0.16, r * 0.24, C_EMBER)
			draw_circle(c + look * r * 0.16, r * 0.11, Color("1a0d0a"))
			draw_arc(c, r * 1.12, 0.0, TAU, 40, Color(0.9, 0.45, 0.25, 0.3 + 0.15 * sin(t * 4.0)), 2.0)
	if flash > 0.0:
		draw_circle(c, r + 1.0, Color(1, 1, 1, clampf(flash * 6.0, 0.0, 0.75)))


func _draw_player(c: Vector2) -> void:
	var run = main.run
	var p: Dictionary = run.player
	var t: float = main.anim_time
	draw_circle(c + Vector2(0, 9), 9.0, Color(0, 0, 0, 0.4))
	# lantern / cloak colours per character
	var body_col := Color("2a2230")
	var trim := C_CREAM
	match str(run.character_id):
		"brickwright":
			body_col = Color("4d2c24")
			trim = C_EMBER_HOT
		"bell_dancer":
			body_col = Color("1d3a3c")
			trim = C_TEAL
	draw_circle(c, 9.5, body_col)
	draw_arc(c, 9.5, 0.0, TAU, 24, trim, 1.6)
	# head / hood
	draw_circle(c + Vector2(0, -9.0), 6.0, trim)
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(-7.5, -9.5), c + Vector2(0, -20.0), c + Vector2(7.5, -9.5),
	]), body_col)
	draw_circle(c + Vector2(-2.1, -9.0), 1.0, Color("141018"))
	draw_circle(c + Vector2(2.1, -9.0), 1.0, Color("141018"))
	# role accessory + weapon trail
	if str(run.character_id) == "brickwright":
		draw_rect(Rect2(c.x + 8.0, c.y - 5.0, 5.0, 13.0), Color("7c4a3a"))
		draw_rect(Rect2(c.x + 7.0, c.y - 6.0, 8.0, 4.0), C_EMBER_HOT)
	elif str(run.character_id) == "bell_dancer":
		draw_arc(c + Vector2(-11.0, 1.0), 4.0, PI * 0.1, PI * 0.9, 10, C_TEAL, 2.0)
		draw_circle(c + Vector2(-11.0, 4.0), 1.6, C_EMBER_HOT)
	else:
		var bob: float = sin(t * 5.0) * 1.0
		draw_circle(c + Vector2(12.0, 1.0 + bob), 6.5, Color(1.0, 0.55, 0.2, 0.22))
		draw_circle(c + Vector2(12.0, 1.0 + bob), 3.2, C_EMBER_HOT)
		draw_circle(c + Vector2(12.0, 1.0 + bob), 1.5, C_CREAM)
	if float(p.get("hurt_flash", 0.0)) > 0.0:
		draw_circle(c, 12.0, Color(1.0, 0.2, 0.15, 0.45))
	# direction pips
	var move: Vector2 = main.last_move_dir
	if move.length() > 0.1:
		draw_circle(c + move.normalized() * 14.0, 1.8, C_CREAM)