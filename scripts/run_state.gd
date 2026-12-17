extends RefCounted
## Pure, deterministic rules + simulation for Dead Mound.
## No engine nodes: headless tests and the renderer both drive `step()`.

const Data = preload("res://scripts/dead_mound_data.gd")

var rng := RandomNumberGenerator.new()
var seed_value := 0
var time := 0.0
var character_id := "ash_keeper"
var arena_id := "dead_mound"
var arena: Dictionary = {}

var player: Dictionary = {}
var weapons: Array = []
var passives: Dictionary = {}
var enemies: Array = []
var projectiles: Array = []
var enemy_shots: Array = []
var pickups: Array = []
var effects: Array = []
var events: Array = []

var resonance := 0
var level := 1
var pending_levels := 0
var current_choices: Array = []
var echo_meter := 0
var echoes_collected := 0
var echo_clears := 0
var kills := 0
var damage_taken := 0.0
var boss_spawned := false
var boss_defeated := false
var boss_ids_spawned: Array = []
var boss_ids_defeated: Array = []
var last_boss_type := ""
var ended := false
var victory := false
var shards_earned := 0
var spawn_timer := 0.0
var next_id := 1
var surge_flags: Dictionary = {}
var talent_bonuses: Dictionary = {}
var endless := false
var deep_layer := 0
var layer_start := 0.0


func start_run(run_seed: int, char_id: String = "ash_keeper", bonuses: Dictionary = {}, arena_choice: String = "dead_mound", endless_mode: bool = false) -> void:
	seed_value = run_seed
	endless = endless_mode
	deep_layer = 0
	layer_start = 0.0
	rng.seed = run_seed
	time = 0.0
	character_id = char_id if Data.CHARACTERS.has(char_id) else "ash_keeper"
	arena_id = arena_choice if Data.ARENAS.has(arena_choice) else "dead_mound"
	arena = Data.arena_by_id(arena_id)
	talent_bonuses = bonuses.duplicate()
	var ch: Dictionary = Data.character_by_id(character_id)
	var dmg_mult: float = float(ch["damage_mult"]) * (1.0 + float(bonuses.get("damage", 0.0)))
	var spd: float = float(ch["speed"]) * (1.0 + float(bonuses.get("speed", 0.0)))
	var area: float = float(ch["area_mult"]) * (1.0 + float(bonuses.get("area", 0.0)))
	var max_hp: float = float(ch["hp"]) + float(bonuses.get("hp", 0.0))
	player = {
		"pos": Data.WORLD_SIZE * 0.5,
		"hp": max_hp,
		"max_hp": max_hp,
		"speed": spd,
		"damage_mult": dmg_mult,
		"area_mult": area,
		"magnet": float(ch["magnet"]) + float(bonuses.get("magnet", 0.0)),
		"hurt_flash": 0.0,
	}
	weapons = []
	passives = {}
	enemies = []
	projectiles = []
	enemy_shots = []
	pickups = []
	effects = []
	events = []
	resonance = 0
	level = 1
	pending_levels = 0
	current_choices = []
	echo_meter = 0
	echoes_collected = 0
	echo_clears = 0
	kills = 0
	damage_taken = 0.0
	boss_spawned = false
	boss_defeated = false
	boss_ids_spawned = []
	boss_ids_defeated = []
	last_boss_type = ""
	ended = false
	victory = false
	shards_earned = 0
	next_id = 1
	surge_flags = {}
	spawn_timer = 0.8
	_add_weapon(str(ch["start_weapon"]))


func _add_weapon(id: String) -> Dictionary:
	var w := {"id": id, "level": 1, "timer": 0.25, "orbit_angle": 0.0, "orbs": []}
	weapons.append(w)
	return w


# ---------------------------------------------------------------- derived stats

func damage_mult_total() -> float:
	return float(player["damage_mult"]) * (1.0 + 0.12 * float(passives.get("heat", 0)))


func area_mult_total() -> float:
	return float(player["area_mult"]) * (1.0 + 0.10 * float(passives.get("ash", 0)))


func move_speed_total() -> float:
	return float(player["speed"]) * (1.0 + 0.06 * float(passives.get("stride", 0)))


func magnet_total() -> float:
	return float(player["magnet"]) + 14.0 * float(passives.get("stride", 0))


func damage_taken_mult() -> float:
	return max(0.2, 1.0 - 0.06 * float(passives.get("grit", 0)))


func echo_gain_mult() -> float:
	return (1.0 + 0.12 * float(passives.get("tide", 0))) * float(arena.get("echo_mult", 1.0))


func weapon_count() -> int:
	return weapons.size()


func has_weapon(id: String) -> bool:
	for w in weapons:
		if w["id"] == id:
			return true
	return false


# ---------------------------------------------------------------- main step

func step(dt: float, move_dir: Vector2 = Vector2.ZERO) -> void:
	if ended:
		return
	time += dt
	if player["hurt_flash"] > 0.0:
		player["hurt_flash"] = max(0.0, float(player["hurt_flash"]) - dt)

	# player movement
	var dir: Vector2 = move_dir
	if dir.length() > 1.0:
		dir = dir.normalized()
	var pos: Vector2 = player["pos"] + dir * move_speed_total() * dt
	pos.x = clampf(pos.x, 10.0, Data.WORLD_SIZE.x - 10.0)
	pos.y = clampf(pos.y, 10.0, Data.WORLD_SIZE.y - 10.0)
	player["pos"] = pos

	# surges and boss schedule
	for i in range(Data.SURGE_TIMES.size()):
		if not surge_flags.has(i) and time >= float(Data.SURGE_TIMES[i]):
			surge_flags[i] = true
			_trigger_surge(i)
	if endless:
		var si: int = 3
		while time >= float(Data.SURGE_TIMES[Data.SURGE_TIMES.size() - 1]) + Data.DEEP_SURGE_PERIOD * float(si - 2):
			if not surge_flags.has(si):
				surge_flags[si] = true
				_trigger_surge(si)
			si += 1
			if si > 40:
				break
	for b in Data.BOSS_SCHEDULE:
		_maybe_spawn_boss(str(b["type"]), float(b["time"]), 0)
	if endless and deep_layer > 0:
		for i in range(Data.DEEP_BOSS_OFFSETS.size()):
			_maybe_spawn_boss(str(Data.BOSS_SCHEDULE[i]["type"]), layer_start + float(Data.DEEP_BOSS_OFFSETS[i]), deep_layer)

	# regular spawning
	spawn_timer -= dt
	if spawn_timer <= 0.0 and enemies.size() < Data.MAX_ENEMIES:
		var interval: float = Data.spawn_interval(time)
		if Data.surge_active(time):
			interval *= 0.45
		spawn_timer = interval
		var n: int = 1
		if time > 240.0:
			n = 2
		if Data.surge_active(time):
			n += 2
		if endless and deep_layer > 0:
			n += mini(deep_layer, 3)
		for i in range(n):
			if enemies.size() >= Data.MAX_ENEMIES:
				break
			_spawn_enemy(_pick_enemy_type(), Vector2.INF)

	_update_weapons(dt)
	_update_projectiles(dt)
	_update_enemy_shots(dt)
	_update_enemies(dt)
	_reap_enemies()
	if not ended:
		_update_pickups(dt)
	_update_effects(dt)

	if not ended and not endless and time >= Data.RUN_DURATION:
		_end_run(true)


func _boss_key(btype: String, layer: int) -> String:
	return btype if layer <= 0 else "%s#%d" % [btype, layer]


func _maybe_spawn_boss(btype: String, at_time: float, layer: int) -> void:
	var key: String = _boss_key(btype, layer)
	if boss_ids_spawned.has(key) or time < at_time:
		return
	boss_ids_spawned.append(key)
	last_boss_type = btype
	_spawn_enemy(btype, Vector2.INF)
	if btype == "watcher":
		boss_spawned = true
	events.append("boss")


func _begin_deep_layer() -> void:
	deep_layer += 1
	layer_start = time
	effects.append({"kind": "echo_clear", "pos": player["pos"], "radius": 300.0, "life": 0.6, "max_life": 0.6})
	events.append("deep_layer")


func bank_endless() -> void:
	if ended or not endless:
		return
	_end_run(true)


func _pick_enemy_type() -> String:
	var r: float = rng.randf()
	if time < 30.0:
		return "shade"
	if time < 120.0:
		return "runner" if r < 0.22 else "shade"
	if time < 240.0:
		if r < 0.24:
			return "brute"
		if r < 0.48:
			return "runner"
		return "shade"
	if r < 0.30:
		return "brute"
	if r < 0.55:
		return "runner"
	return "shade"


func _spawn_enemy(type_id: String, at: Vector2) -> Dictionary:
	var base: Dictionary = Data.ENEMIES[type_id]
	var p: Vector2 = at
	if not at.is_finite():
		var ang: float = rng.randf_range(0.0, TAU)
		var dist: float = rng.randf_range(185.0, 235.0)
		p = (player["pos"] as Vector2) + Vector2(cos(ang), sin(ang)) * dist
		p.x = clampf(p.x, 16.0, Data.WORLD_SIZE.x - 16.0)
		p.y = clampf(p.y, 16.0, Data.WORLD_SIZE.y - 16.0)
		if p.distance_to(player["pos"]) < 105.0:
			var away: Vector2 = p - (player["pos"] as Vector2)
			if away.length() < 0.01:
				away = Vector2.RIGHT
			p = (player["pos"] as Vector2) + away.normalized() * 120.0
			p.x = clampf(p.x, 16.0, Data.WORLD_SIZE.x - 16.0)
			p.y = clampf(p.y, 16.0, Data.WORLD_SIZE.y - 16.0)
	var hp_mult: float = Data.enemy_hp_mult(time) * float(arena.get("enemy_hp", 1.0))
	var dmg_mult: float = Data.enemy_damage_mult(time) * float(arena.get("enemy_damage", 1.0))
	var spd_mult: float = float(arena.get("enemy_speed", 1.0))
	var layer_hp: float = pow(Data.DEEP_LAYER_HP_MULT, float(deep_layer))
	var layer_dmg: float = pow(Data.DEEP_LAYER_DAMAGE_MULT, float(deep_layer))
	var hp: float = float(base["hp"]) * hp_mult * layer_hp
	var skill_cd: float = float(base.get("skill_cd", 0.0))
	var e := {
		"id": next_id,
		"type": type_id,
		"pos": p,
		"hp": hp,
		"max_hp": hp,
		"speed": float(base["speed"]) * spd_mult,
		"damage": float(base["damage"]) * dmg_mult * layer_dmg,
		"radius": float(base["radius"]),
		"xp": int(base["xp"]),
		"echo": int(base["echo"]),
		"atk_cd": rng.randf_range(0.0, 0.4),
		"orb_cd": 0.0,
		"flash": 0.0,
		"boss": bool(base.get("boss", false)),
		"boss_rank": int(base.get("boss_rank", 0)),
		"skill": str(base.get("skill", "")),
		"skill_cd": skill_cd,
		"skill_timer": skill_cd * 0.55 + rng.randf_range(0.0, 0.6) if skill_cd > 0.0 else 0.0,
		"skill_power": float(base.get("skill_power", 0.0)) * spd_mult,
		"charge_time": 0.0,
		"charge_dir": Vector2.ZERO,
	}
	next_id += 1
	enemies.append(e)
	return e


func _nearest_enemy(from: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_d := INF
	for e in enemies:
		var d: float = from.distance_to(e["pos"])
		if d < best_d:
			best_d = d
			best = e
	return best


func _damage_enemy(e: Dictionary, amount: float) -> void:
	if amount <= 0.0:
		return
	e["hp"] = float(e["hp"]) - amount
	e["flash"] = 0.12


func _damage_in_radius(center: Vector2, radius: float, amount: float, skip_boss: bool = false) -> void:
	for e in enemies:
		if skip_boss and bool(e["boss"]):
			continue
		var reach: float = radius + float(e["radius"])
		if center.distance_to(e["pos"]) <= reach:
			_damage_enemy(e, amount)


# ---------------------------------------------------------------- weapons

func _update_weapons(dt: float) -> void:
	var ppos: Vector2 = player["pos"]
	for w in weapons:
		var wid: String = str(w["id"])
		var wd: Dictionary = Data.weapon_at_level(wid, int(w.get("level", 1)))
		if wd.is_empty():
			continue
		var kind: String = str(wd.get("kind", "projectile"))
		var dmg: float = float(wd["damage"]) * damage_mult_total()
		if kind == "orbit":
			var count: int = int(wd["count"])
			var orbit_r: float = float(wd["orbit_radius"]) * area_mult_total()
			var orb_r: float = float(wd["radius"]) * area_mult_total()
			w["orbit_angle"] = float(w["orbit_angle"]) + float(wd["orbit_speed"]) * dt
			var orb_positions: Array = []
			for i in range(count):
				var ang: float = float(w["orbit_angle"]) + TAU * float(i) / float(count)
				var op: Vector2 = ppos + Vector2(cos(ang), sin(ang)) * orbit_r
				orb_positions.append(op)
				for e in enemies:
					if float(e["orb_cd"]) > 0.0:
						continue
					if op.distance_to(e["pos"]) <= orb_r + float(e["radius"]):
						_damage_enemy(e, dmg)
						e["orb_cd"] = 0.36
			w["orbs"] = orb_positions
		elif kind == "nova":
			w["timer"] = float(w["timer"]) - dt
			if float(w["timer"]) <= 0.0:
				var rad: float = float(wd["radius"]) * area_mult_total()
				_damage_in_radius(ppos, rad, dmg)
				effects.append({"kind": "nova", "pos": ppos, "radius": rad, "life": 0.32, "max_life": 0.32})
				w["timer"] = float(wd["cooldown"])
		elif kind == "beam":
			w["timer"] = float(w["timer"]) - dt
			if float(w["timer"]) <= 0.0:
				var target: Dictionary = _nearest_enemy(ppos)
				if target.is_empty():
					w["timer"] = 0.1
				else:
					var bdir: Vector2 = ((target["pos"] as Vector2) - ppos)
					if bdir.length() < 0.01:
						bdir = Vector2.RIGHT
					bdir = bdir.normalized()
					var length: float = float(wd["length"]) * area_mult_total()
					var width: float = float(wd["radius"]) * area_mult_total()
					var endp: Vector2 = ppos + bdir * length
					for e in enemies:
						var ep: Vector2 = e["pos"]
						var seg: Vector2 = endp - ppos
						var tproj: float = clampf((ep - ppos).dot(seg) / max(seg.length_squared(), 0.001), 0.0, 1.0)
						var closest: Vector2 = ppos + seg * tproj
						if closest.distance_to(ep) <= width + float(e["radius"]):
							_damage_enemy(e, dmg)
					effects.append({"kind": "beam", "a": ppos, "b": endp, "radius": width, "life": 0.26, "max_life": 0.26})
					w["timer"] = float(wd["cooldown"])
		elif kind == "chain":
			w["timer"] = float(w["timer"]) - dt
			if float(w["timer"]) <= 0.0:
				var first: Dictionary = {}
				var first_d: float = float(wd["range"]) * area_mult_total()
				for e in enemies:
					var d0: float = ppos.distance_to(e["pos"])
					if d0 <= first_d and (first.is_empty() or d0 < first_d):
						first = e
						first_d = d0
				if first.is_empty():
					w["timer"] = 0.12
				else:
					var visited: Dictionary = {}
					var pts: Array = []
					var cur: Dictionary = first
					var jumps: int = int(wd["count"])
					var jump_range: float = max(70.0, float(wd["range"]) * area_mult_total() * 0.72)
					for j in range(jumps):
						if cur.is_empty():
							break
						visited[cur["id"]] = true
						pts.append(cur["pos"])
						_damage_enemy(cur, dmg)
						var nxt: Dictionary = {}
						var nd: float = jump_range
						for e in enemies:
							if visited.has(e["id"]):
								continue
							var dj: float = (cur["pos"] as Vector2).distance_to(e["pos"])
							if dj <= nd and dj < nd:
								nxt = e
								nd = dj
						cur = nxt
					effects.append({"kind": "chain", "points": pts, "life": 0.24, "max_life": 0.24})
					w["timer"] = float(wd["cooldown"])
		elif kind == "boomerang":
			w["timer"] = float(w["timer"]) - dt
			if float(w["timer"]) <= 0.0:
				var target3: Dictionary = _nearest_enemy(ppos)
				if target3.is_empty():
					w["timer"] = 0.12
				else:
					var bdir3: Vector2 = ((target3["pos"] as Vector2) - ppos)
					if bdir3.length() < 0.01:
						bdir3 = Vector2.RIGHT
					bdir3 = bdir3.normalized()
					var acnt: int = int(wd["count"])
					for i in range(acnt):
						var off: float = 0.0
						if acnt > 1:
							off = (TAU / float(acnt)) * float(i)
						var adir: Vector2 = bdir3.rotated(off) if off != 0.0 else bdir3
						projectiles.append({
							"pos": ppos,
							"vel": adir * float(wd["speed"]),
							"damage": dmg,
							"radius": float(wd["radius"]) * area_mult_total(),
							"life": 4.5,
							"pierce": 99,
							"blast_radius": 0.0,
							"blast_damage": 0.0,
							"hits": {},
							"boomerang": true,
							"age": 0.0,
							"return_time": float(wd["return_time"]),
							"speed": float(wd["speed"]),
							"spin": float(i) * 1.7,
						})
					w["timer"] = float(wd["cooldown"])
		elif kind == "radial":
			w["timer"] = float(w["timer"]) - dt
			if float(w["timer"]) <= 0.0:
				var rcnt: int = int(wd["count"])
				for i in range(rcnt):
					var ang: float = TAU * float(i) / float(rcnt)
					var rdir := Vector2(cos(ang), sin(ang))
					projectiles.append({
						"pos": ppos,
						"vel": rdir * float(wd["speed"]),
						"damage": dmg,
						"radius": float(wd["radius"]) * area_mult_total(),
						"life": 1.15,
						"pierce": int(wd.get("pierce", 0)),
						"blast_radius": 0.0,
						"blast_damage": 0.0,
						"hits": {},
					})
				w["timer"] = float(wd["cooldown"])
		else: # projectile (aimed, spread)
			w["timer"] = float(w["timer"]) - dt
			if float(w["timer"]) <= 0.0:
				var target2: Dictionary = _nearest_enemy(ppos)
				if target2.is_empty():
					w["timer"] = 0.1
				else:
					var base_dir: Vector2 = ((target2["pos"] as Vector2) - ppos)
					if base_dir.length() < 0.01:
						base_dir = Vector2.RIGHT
					base_dir = base_dir.normalized()
					var cnt: int = int(wd["count"])
					var spread: float = float(wd.get("spread", 0.0))
					for i in range(cnt):
						var offset: float = 0.0
						if cnt > 1:
							if spread > 0.0:
								offset = spread * (float(i) - float(cnt - 1) * 0.5)
							else:
								offset = (TAU / float(cnt)) * float(i)
						var d2: Vector2 = base_dir.rotated(offset) if offset != 0.0 else base_dir
						projectiles.append({
							"pos": ppos,
							"vel": d2 * float(wd["speed"]),
							"damage": dmg,
							"radius": float(wd["radius"]) * area_mult_total(),
							"life": 1.8,
							"pierce": int(wd.get("pierce", 0)),
							"blast_radius": float(wd.get("blast_radius", 0.0)),
							"blast_damage": float(wd.get("blast_damage", 0.0)) * damage_mult_total(),
							"hits": {},
						})
					w["timer"] = float(wd["cooldown"])


func _update_projectiles(dt: float) -> void:
	var bounds := Rect2(-20, -20, Data.WORLD_SIZE.x + 40, Data.WORLD_SIZE.y + 40)
	for i in range(projectiles.size() - 1, -1, -1):
		var pr: Dictionary = projectiles[i]
		pr["life"] = float(pr["life"]) - dt
		var remove: bool = float(pr["life"]) <= 0.0
		if bool(pr.get("boomerang", false)):
			pr["age"] = float(pr["age"]) + dt
			var rt: float = float(pr["return_time"])
			if float(pr["age"]) <= rt:
				pr["pos"] = (pr["pos"] as Vector2) + (pr["vel"] as Vector2) * dt
			else:
				var home: Vector2 = (player["pos"] as Vector2) - (pr["pos"] as Vector2)
				if home.length() < 18.0:
					remove = true
				else:
					var spd: float = float(pr["speed"]) * 1.15
					var hdir: Vector2 = home.normalized()
					pr["pos"] = (pr["pos"] as Vector2) + hdir * spd * dt
					pr["vel"] = hdir * spd
		else:
			pr["pos"] = (pr["pos"] as Vector2) + (pr["vel"] as Vector2) * dt
			if not bounds.has_point(pr["pos"]):
				remove = true
		if not remove:
			var hits: Dictionary = pr["hits"]
			for e in enemies:
				if hits.has(e["id"]):
					continue
				if (pr["pos"] as Vector2).distance_to(e["pos"]) <= float(pr["radius"]) + float(e["radius"]):
					hits[e["id"]] = true
					_damage_enemy(e, float(pr["damage"]))
					if float(pr["blast_radius"]) > 0.0:
						_damage_in_radius(pr["pos"], float(pr["blast_radius"]), float(pr["blast_damage"]))
						effects.append({"kind": "blast", "pos": pr["pos"], "radius": float(pr["blast_radius"]), "life": 0.2, "max_life": 0.2})
					if not bool(pr.get("boomerang", false)):
						pr["pierce"] = int(pr["pierce"]) - 1
						if int(pr["pierce"]) < 0:
							remove = true
							break
		if remove:
			projectiles.remove_at(i)


func _fire_enemy_shot(pos: Vector2, dir: Vector2, speed: float, damage: float, radius: float = 4.5, life: float = 3.8) -> void:
	if enemy_shots.size() >= 140:
		return
	enemy_shots.append({
		"pos": pos,
		"vel": dir.normalized() * speed,
		"damage": damage,
		"radius": radius,
		"life": life,
	})


func _update_enemy_shots(dt: float) -> void:
	var bounds := Rect2(-40, -40, Data.WORLD_SIZE.x + 80, Data.WORLD_SIZE.y + 80)
	for i in range(enemy_shots.size() - 1, -1, -1):
		var sh: Dictionary = enemy_shots[i]
		sh["life"] = float(sh["life"]) - dt
		sh["pos"] = (sh["pos"] as Vector2) + (sh["vel"] as Vector2) * dt
		var remove: bool = float(sh["life"]) <= 0.0 or not bounds.has_point(sh["pos"])
		if not remove and (sh["pos"] as Vector2).distance_to(player["pos"]) <= float(sh["radius"]) + Data.PLAYER_RADIUS:
			_hurt_player(float(sh["damage"]))
			remove = true
			if ended:
				enemy_shots.remove_at(i)
				return
		if remove:
			enemy_shots.remove_at(i)


func _update_enemies(dt: float) -> void:
	var ppos: Vector2 = player["pos"]
	for e in enemies:
		if float(e["flash"]) > 0.0:
			e["flash"] = max(0.0, float(e["flash"]) - dt)
		if float(e["atk_cd"]) > 0.0:
			e["atk_cd"] = float(e["atk_cd"]) - dt
		if float(e["orb_cd"]) > 0.0:
			e["orb_cd"] = float(e["orb_cd"]) - dt
		var to_player: Vector2 = ppos - (e["pos"] as Vector2)
		var d: float = to_player.length()
		var aim: Vector2 = to_player / d if d > 0.01 else Vector2.RIGHT
		# boss skills
		var sk: String = str(e.get("skill", ""))
		if sk != "" and float(e.get("charge_time", 0.0)) <= 0.0:
			e["skill_timer"] = float(e["skill_timer"]) - dt
			if float(e["skill_timer"]) <= 0.0:
				e["skill_timer"] = float(e["skill_cd"])
				match sk:
					"charge":
						e["charge_time"] = 0.9
						e["charge_dir"] = aim
						effects.append({"kind": "telegraph", "pos": e["pos"], "dir": aim, "life": 0.35, "max_life": 0.35, "radius": float(e["radius"]) * 4.0})
					"volley":
						var nshots := 8
						var spd: float = float(e["skill_power"])
						var vdmg: float = float(e["damage"]) * 0.65
						for k in range(nshots):
							var ang: float = TAU * float(k) / float(nshots) + time * 0.3
							_fire_enemy_shot(e["pos"] as Vector2, Vector2(cos(ang), sin(ang)), spd, vdmg, 4.5, 3.6)
					"aimed":
						var aspd: float = float(e["skill_power"])
						var admg: float = float(e["damage"]) * 0.6
						for k in range(3):
							var off: float = (float(k) - 1.0) * 0.22
							_fire_enemy_shot(e["pos"] as Vector2, aim.rotated(off), aspd, admg, 4.0, 3.8)
		var contact: float = float(e["radius"]) + Data.PLAYER_RADIUS
		if float(e.get("charge_time", 0.0)) > 0.0:
			e["charge_time"] = max(0.0, float(e["charge_time"]) - dt)
			var ep: Vector2 = (e["pos"] as Vector2) + (e["charge_dir"] as Vector2) * float(e["skill_power"]) * dt
			ep.x = clampf(ep.x, 4.0, Data.WORLD_SIZE.x - 4.0)
			ep.y = clampf(ep.y, 4.0, Data.WORLD_SIZE.y - 4.0)
			e["pos"] = ep
		elif d > 0.01:
			# Walk toward the player but settle on a contact ring (never overlap the keeper).
			var ep2: Vector2 = e["pos"]
			var spd2: float = float(e["speed"])
			if d > contact + 0.25:
				ep2 = ep2 + aim * min(spd2 * dt, d - contact)
			elif d < contact - 1.0:
				ep2 = ep2 - aim * min(spd2 * dt * 0.8, contact - d)
			ep2.x = clampf(ep2.x, 4.0, Data.WORLD_SIZE.x - 4.0)
			ep2.y = clampf(ep2.y, 4.0, Data.WORLD_SIZE.y - 4.0)
			e["pos"] = ep2
		if d <= contact + 0.6 and float(e["atk_cd"]) <= 0.0:
			_hurt_player(float(e["damage"]))
			e["atk_cd"] = 0.85
			if ended:
				return


func _hurt_player(amount: float) -> void:
	if ended or amount <= 0.0:
		return
	amount *= damage_taken_mult()
	player["hp"] = max(0.0, float(player["hp"]) - amount)
	player["hurt_flash"] = 0.2
	damage_taken += amount
	effects.append({"kind": "hurt", "pos": player["pos"], "radius": 18.0, "life": 0.24, "max_life": 0.24})
	events.append("hurt")
	if float(player["hp"]) <= 0.0:
		_end_run(false)


func _reap_enemies() -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var e: Dictionary = enemies[i]
		if float(e["hp"]) > 0.0:
			continue
		kills += 1
		enemies.remove_at(i)
		pickups.append({"pos": e["pos"], "xp": int(e["xp"]), "echo": int(e["echo"])})
		effects.append({"kind": "death", "pos": e["pos"], "radius": float(e["radius"]) * 2.0, "life": 0.22, "max_life": 0.22})
		if bool(e["boss"]):
			boss_ids_defeated.append(str(e["type"]))
			if str(e["type"]) == "watcher":
				boss_defeated = true
				events.append("boss_down")
				if endless:
					_begin_deep_layer()
				else:
					_end_run(true)
					return
			else:
				events.append("elite_down")
				effects.append({"kind": "echo_clear", "pos": e["pos"], "radius": 110.0, "life": 0.45, "max_life": 0.45})


func _update_pickups(dt: float) -> void:
	var ppos: Vector2 = player["pos"]
	var mr: float = magnet_total()
	for i in range(pickups.size() - 1, -1, -1):
		var pk: Dictionary = pickups[i]
		var d: float = ppos.distance_to(pk["pos"])
		if d <= mr:
			var dir: Vector2 = (ppos - (pk["pos"] as Vector2))
			if dir.length() > 0.01:
				var spd: float = max(140.0, mr * 4.0)
				pk["pos"] = (pk["pos"] as Vector2) + dir.normalized() * min(spd * dt, d)
				d = ppos.distance_to(pk["pos"])
			if d <= 12.0:
				pickups.remove_at(i)
				_collect_pickup(pk)
		if ended:
			return


func _collect_pickup(pk: Dictionary) -> void:
	var xp: int = int(pk["xp"])
	resonance += xp
	var echo_gain: int = max(1, int(round(float(int(pk["echo"])) * echo_gain_mult())))
	echo_meter += echo_gain
	echoes_collected += echo_gain
	if echo_meter >= Data.ECHO_CLEAR_MAX:
		echo_meter -= Data.ECHO_CLEAR_MAX
		_echo_clear()
		if ended:
			return
	var need: int = Data.level_threshold(level)
	while resonance >= need:
		resonance -= need
		level += 1
		pending_levels += 1
		events.append("level_up")
		player["hp"] = min(float(player["max_hp"]), float(player["hp"]) + float(player["max_hp"]) * 0.06)
		need = Data.level_threshold(level)
	ensure_choices()


func _echo_clear() -> void:
	echo_clears += 1
	player["hp"] = min(float(player["max_hp"]), float(player["hp"]) + 14.0)
	effects.append({"kind": "echo_clear", "pos": player["pos"], "radius": 280.0, "life": 0.6, "max_life": 0.6})
	events.append("echo_clear")
	for i in range(enemies.size() - 1, -1, -1):
		var e: Dictionary = enemies[i]
		if bool(e["boss"]):
			_damage_enemy(e, 180.0)
			continue
		kills += 1
		effects.append({"kind": "death", "pos": e["pos"], "radius": float(e["radius"]) * 2.0, "life": 0.25, "max_life": 0.25})
		enemies.remove_at(i)
	# boss might have died from the clear; let the normal reap pass handle it on next step
	if float(player["hp"]) <= 0.0:
		_end_run(false)


func _trigger_surge(index: int) -> void:
	var burst: int = 16 + mini(index, 6) * 4
	for i in range(burst):
		if enemies.size() >= Data.MAX_ENEMIES:
			break
		var ang: float = rng.randf_range(0.0, TAU)
		var dist: float = rng.randf_range(120.0, 200.0)
		var p: Vector2 = (player["pos"] as Vector2) + Vector2(cos(ang), sin(ang)) * dist
		p.x = clampf(p.x, 14.0, Data.WORLD_SIZE.x - 14.0)
		p.y = clampf(p.y, 14.0, Data.WORLD_SIZE.y - 14.0)
		_spawn_enemy(_pick_enemy_type(), p)
	effects.append({"kind": "surge", "pos": player["pos"], "radius": 220.0, "life": 0.5, "max_life": 0.5})
	events.append("surge")


func _update_effects(dt: float) -> void:
	for i in range(effects.size() - 1, -1, -1):
		effects[i]["life"] = float(effects[i]["life"]) - dt
		if float(effects[i]["life"]) <= 0.0:
			effects.remove_at(i)


# ---------------------------------------------------------------- upgrades

func _candidate_pool() -> Array:
	var pool: Array = []
	var wanted_passives: Dictionary = {}
	for w in weapons:
		var wid: String = str(w["id"])
		var wd: Dictionary = Data.weapon_by_id(wid)
		if wd.is_empty() or bool(wd.get("evolved", false)):
			continue
		var lv: int = int(w.get("level", 1))
		if lv < 5:
			var nxt: Dictionary = Data.weapon_at_level(wid, lv + 1)
			pool.append({
				"kind": "weapon_up", "id": wid, "weight": 1.6,
				"label": "%s  Lv %d" % [wd["name"], lv + 1],
				"desc": str(wd["desc"]),
				"next": nxt,
			})
		else:
			var evo_id: String = str(wd.get("evolve", ""))
			var req_passive: String = str(wd.get("evolve_passive", ""))
			var req_level: int = int(wd.get("evolve_level", 2))
			if evo_id != "" and Data.WEAPONS.has(evo_id):
				wanted_passives[req_passive] = true
				if int(passives.get(req_passive, 0)) >= req_level:
					var evo: Dictionary = Data.WEAPONS[evo_id]
					pool.append({
						"kind": "evolve", "id": wid, "to": evo_id, "weight": 8.0,
						"label": "EVOLVE: %s" % evo["name"],
						"desc": str(evo["desc"]),
					})
	if weapons.size() < Data.MAX_WEAPON_SLOTS:
		var new_w: float = 1.05 if weapons.size() < 3 else 0.62
		for wid2 in Data.WEAPONS.keys():
			var wd2: Dictionary = Data.WEAPONS[wid2]
			if bool(wd2.get("evolved", false)) or has_weapon(wid2):
				continue
			pool.append({
				"kind": "new_weapon", "id": wid2, "weight": new_w,
				"label": "NEW WEAPON: %s" % wd2["name"],
				"desc": str(wd2["desc"]),
			})
	for pid in Data.PASSIVES.keys():
		var plv: int = int(passives.get(pid, 0))
		if plv < int(Data.PASSIVES[pid]["max"]):
			pool.append({
				"kind": "passive", "id": pid,
				"weight": 1.5 if wanted_passives.has(pid) else 1.0,
				"label": "%s  Lv %d" % [Data.PASSIVES[pid]["name"], plv + 1],
				"desc": str(Data.PASSIVES[pid]["desc"]),
			})
	var hp_ratio: float = float(player["hp"]) / max(1.0, float(player["max_hp"]))
	pool.append({
		"kind": "heal", "id": "heal",
		"weight": 1.8 if hp_ratio < 0.5 else 0.3,
		"label": "SECOND WIND",
		"desc": "Restore 30 health.",
	})
	return pool


func _roll_choices() -> Array:
	var pool: Array = _candidate_pool()
	var out: Array = []
	while out.size() < 3 and not pool.is_empty():
		var total := 0.0
		for c in pool:
			total += float(c["weight"])
		var r: float = rng.randf() * total
		var acc := 0.0
		var pick: int = pool.size() - 1
		for i in range(pool.size()):
			acc += float(pool[i]["weight"])
			if r <= acc:
				pick = i
				break
		var chosen: Dictionary = pool[pick]
		pool.remove_at(pick)
		chosen.erase("weight")
		out.append(chosen)
	while out.size() < 3:
		out.append({
			"kind": "heal", "id": "heal",
			"label": "SECOND WIND",
			"desc": "Restore 30 health.",
		})
	return out


func ensure_choices() -> void:
	if pending_levels > 0 and current_choices.is_empty() and not ended:
		current_choices = _roll_choices()


func apply_choice(index: int) -> bool:
	if index < 0 or index >= current_choices.size() or pending_levels <= 0:
		return false
	var ch: Dictionary = current_choices[index]
	var kind: String = str(ch["kind"])
	var cid: String = str(ch["id"])
	if kind == "weapon_up":
		for w in weapons:
			if w["id"] == cid:
				w["level"] = int(w["level"]) + 1
	elif kind == "new_weapon":
		_add_weapon(cid)
	elif kind == "evolve":
		for w in weapons:
			if w["id"] == cid:
				w["id"] = str(ch["to"])
				w["level"] = 1
				w["evolved"] = true
				w["timer"] = 0.2
		events.append("evolved")
	elif kind == "passive":
		var cur: int = int(passives.get(cid, 0))
		passives[cid] = cur + 1
		if cid == "vitality":
			player["max_hp"] = float(player["max_hp"]) + 18.0
			player["hp"] = min(float(player["max_hp"]), float(player["hp"]) + 18.0)
	elif kind == "heal":
		player["hp"] = min(float(player["max_hp"]), float(player["hp"]) + 30.0)
	current_choices = []
	pending_levels = max(0, pending_levels - 1)
	ensure_choices()
	return true


# ---------------------------------------------------------------- end

func _end_run(win: bool) -> void:
	if ended:
		return
	ended = true
	victory = win
	pending_levels = 0
	current_choices = []
	var bonus_bosses: float = float(boss_ids_defeated.size()) * 2.0
	var layer_bonus: float = float(deep_layer) * Data.DEEP_LAYER_SHARDS
	var base: float = 12.0 if win else 3.0
	var gain: float = base + float(kills) / 14.0 + time / 45.0 + float(echo_clears) * 3.0 + bonus_bosses + layer_bonus
	gain *= (1.0 + float(talent_bonuses.get("shards", 0.0))) * float(arena.get("shard_mult", 1.0))
	shards_earned = int(round(gain))
	events.append("victory" if win else "defeat")


func drain_events() -> Array:
	var out: Array = events.duplicate()
	events.clear()
	return out