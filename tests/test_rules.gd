extends SceneTree
## Headless rules tests: godot --headless --path . -s res://tests/test_rules.gd

const Data = preload("res://scripts/dead_mound_data.gd")
const RunScript = preload("res://scripts/run_state.gd")
const MetaScript = preload("res://scripts/meta_state.gd")
const TEST_SAVE := "user://dead_mound_test_save.json"

var failed := 0
var passed := 0


func check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: " + label)


func _cleanup() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		var d := DirAccess.open("user://")
		if d != null:
			d.remove("dead_mound_test_save.json")


func _auto_level(s) -> void:
	if s.pending_levels > 0 and s.current_choices.is_empty():
		s.ensure_choices()
	if s.pending_levels > 0 and not s.current_choices.is_empty():
		s.apply_choice(0)


func _initialize() -> void:
	_cleanup()
	_test_data()
	_test_start_and_spawn()
	_test_damage_drop_and_pickup()
	_test_level_up_and_choices()
	_test_echo_clear()
	_test_evolution_and_passives()
	_test_boss_and_end()
	_test_survive_timeline()
	_test_determinism()
	_test_meta()
	_cleanup()
	if failed == 0:
		print("RULES TESTS PASSED (%d checks)" % passed)
		quit(0)
	else:
		printerr("%d FAILED, %d passed" % [failed, passed])
		quit(1)


func _test_data() -> void:
	check(Data.CHARACTERS.size() == 3, "three playable characters in slice")
	check(Data.WEAPONS.size() == 8, "four base weapons + four evolutions")
	check(Data.TALENT_BRANCHES.size() == 6, "six talent branches")
	check(Data.TALENT_BRANCHES.size() * Data.TALENT_RANKS == 60, "sixty talent nodes")
	check(Data.ENEMIES.size() == 4, "three enemies plus boss")
	check(Data.RUN_DURATION == 480.0, "eight minute run")
	check(Data.BOSS_TIME == 420.0, "boss at seven minutes")
	check(Data.SURGE_TIMES.size() == 3, "three echo-tide surges")
	check(Data.daily_seed("2026-12-17") == Data.daily_seed("2026-12-17"), "daily seed deterministic")
	check(Data.daily_seed("2026-12-17") != Data.daily_seed("2026-12-18"), "daily seed changes by date")
	for wid in Data.WEAPONS.keys():
		var w: Dictionary = Data.WEAPONS[wid]
		check(str(w["name"]) != "", "weapon has name: " + wid)
		check(w.has("kind") and w["kind"] in ["projectile", "orbit", "nova", "beam"], "weapon kind valid: " + wid)
		if not bool(w.get("evolved", false)):
			check(Data.WEAPONS.has(str(w.get("evolve", ""))), "base weapon has evolution: " + wid)
			check(Data.PASSIVES.has(str(w.get("evolve_passive", ""))), "evolution passive exists: " + wid)
			var lv1: Dictionary = Data.weapon_at_level(wid, 1)
			var lv5: Dictionary = Data.weapon_at_level(wid, 5)
			check(float(lv5["damage"]) > float(lv1["damage"]), "weapon damage scales: " + wid)
			if w["kind"] in ["projectile", "orbit"]:
				check(int(lv5["count"]) > int(lv1["count"]), "weapon count scales: " + wid)
	for eid in Data.ENEMIES.keys():
		check(str(Data.ENEMIES[eid]["name"]) != "", "enemy named: " + eid)
		check(float(Data.ENEMIES[eid]["hp"]) > 0.0, "enemy hp positive: " + eid)
	for b in Data.TALENT_BRANCHES:
		check(Data.talent_cost(0) < Data.talent_cost(9), "talent cost rises: " + str(b["id"]))
	for cid in Data.CHARACTERS.keys():
		check(str(Data.CHARACTERS[cid]["start_weapon"]) in Data.WEAPONS, "character starts with real weapon: " + cid)
	check(Data.level_threshold(1) < Data.level_threshold(5), "level curve rises")


func _test_start_and_spawn() -> void:
	var s = RunScript.new()
	s.start_run(123, "ash_keeper")
	check(not s.ended, "run starts active")
	check(s.time == 0.0, "time starts at zero")
	check(s.weapons.size() == 1 and s.weapons[0]["id"] == "ember_dart", "keeper starts with ember dart")
	check(s.player["pos"] == Data.WORLD_SIZE * 0.5, "player starts at world centre")
	check(float(s.player["hp"]) == 100.0, "keeper hp 100")
	# movement + world bounds
	var p0: Vector2 = s.player["pos"]
	s.step(0.5, Vector2(1, 0))
	check(float(s.player["pos"].x) > p0.x, "move vector moves player")
	s.player["pos"] = Vector2(9, 640)
	s.step(0.5, Vector2(-1, 0))
	check(s.player["pos"].x >= 10.0 - 0.001, "player clamped to world bounds")
	# spawning
	var s2 = RunScript.new()
	s2.start_run(77, "ash_keeper")
	for i in range(180):
		s2.step(1.0 / 60.0, Vector2(1, 0))
	check(s2.enemies.size() > 0, "enemies spawn over time")
	for e in s2.enemies:
		check(e["pos"].x >= 0.0 and e["pos"].x <= Data.WORLD_SIZE.x, "enemy inside world x")
		check(e["hp"] > 0.0, "enemy alive hp positive")
	check(s2.weapons[0]["id"] == "ember_dart", "starting weapon intact")
	# character variants
	var s3 = RunScript.new()
	s3.start_run(5, "brickwright")
	check(s3.weapons[0]["id"] == "brick_burst", "brickwright starts with brick burst")
	check(float(s3.player["max_hp"]) == 130.0, "brickwright hp 130")
	var s4 = RunScript.new()
	s4.start_run(5, "bell_dancer")
	check(s4.weapons[0]["id"] == "ash_ring", "bell dancer starts with ash ring")
	check(s4.move_speed_total() > s.move_speed_total(), "bell dancer is faster than keeper")


func _test_damage_drop_and_pickup() -> void:
	var s = RunScript.new()
	s.start_run(10, "ash_keeper")
	var e: Dictionary = s._spawn_enemy("shade", (s.player["pos"] as Vector2) + Vector2(40, 0))
	var hp0: float = e["hp"]
	s._damage_enemy(e, 5.0)
	check(is_equal_approx(float(e["hp"]), hp0 - 5.0), "damage reduces enemy hp")
	s._damage_enemy(e, 9999.0)
	s._reap_enemies()
	check(s.kills == 1, "dead enemy counted")
	check(s.pickups.size() == 1, "dead enemy drops one echo pickup")
	check(int(s.pickups[0]["xp"]) == 1 and int(s.pickups[0]["echo"]) == 1, "shade drops one resonance/echo")
	# pickup collect via magnet
	s.pickups[0]["pos"] = s.player["pos"] + Vector2(20, 0)
	s._update_pickups(0.5)
	check(s.pickups.is_empty(), "nearby pickup collected")
	check(s.resonance == 1, "resonance added")
	check(s.echo_meter == 1, "echo meter added")
	check(s.echoes_collected == 1, "echoes collected tracked")
	# contact damage
	var s2 = RunScript.new()
	s2.start_run(11, "ash_keeper")
	var e2: Dictionary = s2._spawn_enemy("shade", s2.player["pos"])
	e2["atk_cd"] = 0.0
	var hp_p: float = s2.player["hp"]
	s2._update_enemies(1.0 / 60.0)
	check(float(s2.player["hp"]) < hp_p, "enemy contact hurts player")
	check(s2.damage_taken > 0.0, "damage taken tracked")
	check(float(s2.player["hurt_flash"]) > 0.0, "hurt flash set")


func _test_level_up_and_choices() -> void:
	var s = RunScript.new()
	s.start_run(20, "ash_keeper")
	s.pickups.append({"pos": s.player["pos"], "xp": 8, "echo": 1})
	s._update_pickups(0.1)
	check(s.level == 2, "8 resonance levels up to 2")
	check(s.pending_levels == 1, "one level-up pending")
	check(s.current_choices.size() == 3, "three upgrade choices offered")
	var seen := {}
	for c in s.current_choices:
		check(str(c["label"]) != "" and str(c["desc"]) != "", "choice labelled: " + str(c["label"]))
		seen[str(c["label"])] = true
	check(seen.size() == 3, "choices are distinct")
	var before_weapons: int = s.weapons.size()
	check(s.apply_choice(0) == true, "applying a choice works")
	check(s.pending_levels == 0, "pending level consumed")
	check(s.current_choices.is_empty(), "choices cleared until next level")
	check(s.apply_choice(0) == false, "cannot apply without pending level")
	check(s.weapons.size() >= before_weapons, "weapon count never shrinks")
	# multi-level in one pickup
	var s2 = RunScript.new()
	s2.start_run(21, "ash_keeper")
	s2.pickups.append({"pos": s2.player["pos"], "xp": 50, "echo": 1})
	s2._update_pickups(0.1)
	check(s2.level >= 4, "large pickup causes multiple levels")
	check(s2.pending_levels >= 3, "multiple pending levels stored")
	check(s2.current_choices.size() == 3, "first batch of choices ready")
	s2.apply_choice(0)
	check(s2.current_choices.size() == 3, "next batch rolls immediately while pending")
	# heal fallback works
	var s3 = RunScript.new()
	s3.start_run(22, "ash_keeper")
	s3.player["hp"] = 20.0
	s3.pending_levels = 1
	s3.current_choices = [{"kind": "heal", "id": "heal", "label": "SECOND WIND", "desc": "Restore 30 health."}]
	s3.apply_choice(0)
	check(float(s3.player["hp"]) == 50.0, "heal choice restores 30 hp")


func _test_echo_clear() -> void:
	var s = RunScript.new()
	s.start_run(30, "ash_keeper")
	for i in range(6):
		s._spawn_enemy("shade", (s.player["pos"] as Vector2) + Vector2(60 + i * 12, 20))
	var boss: Dictionary = s._spawn_enemy("watcher", Vector2(100, 100))
	var boss_hp: float = boss["hp"]
	s.echo_meter = Data.ECHO_CLEAR_MAX - 1
	s.pickups.append({"pos": s.player["pos"], "xp": 1, "echo": 1})
	s._update_pickups(0.1)
	check(s.echo_clears == 1, "full echo meter triggers echo clear")
	check(s.echo_meter == 0, "echo meter resets after clear")
	check(s.enemies.size() == 1 and bool(s.enemies[0]["boss"]), "echo clear deletes non-boss enemies")
	check(s.kills >= 6, "echo clear counts kills")
	check(is_equal_approx(float(boss["hp"]), boss_hp - 180.0), "echo clear chunks boss for 180")
	var has_effect := false
	for ef in s.effects:
		if ef["kind"] == "echo_clear":
			has_effect = true
	check(has_effect, "echo clear spawns an effect ring")
	# surge schedule
	var s2 = RunScript.new()
	s2.start_run(31, "ash_keeper")
	s2.time = 119.5
	s2.player["hp"] = 100000.0
	s2.player["max_hp"] = 100000.0
	s2.step(0.7, Vector2.ZERO)
	check(s2.surge_flags.has(0), "first surge fires at 2:00")
	check(s2.enemies.size() >= 16, "surge spawns a burst of enemies")
	check(s2.events.has("surge"), "surge event emitted")


func _test_evolution_and_passives() -> void:
	var s = RunScript.new()
	s.start_run(40, "ash_keeper")
	s.weapons[0] = {"id": "ember_dart", "level": 5, "timer": 0.1, "orbit_angle": 0.0, "orbs": [{}]}
	s.passives["heat"] = 2
	s.pending_levels = 1
	s.current_choices = [{"kind": "evolve", "id": "ember_dart", "to": "sun_lance", "label": "EVOLVE: Sun Lance", "desc": "Evolved."}]
	check(s.apply_choice(0) == true, "evolution choice applies")
	check(s.has_weapon("sun_lance"), "ember dart evolved into sun lance")
	check(not s.has_weapon("ember_dart"), "base weapon replaced")
	var wd: Dictionary = Data.weapon_at_level("sun_lance", 1)
	check(int(wd["count"]) == 3 and float(wd["blast_radius"]) > 0.0, "sun lance has 3 lances and blast")
	# passive effects
	var s2 = RunScript.new()
	s2.start_run(41, "ash_keeper")
	var base_dmg: float = s2.damage_mult_total()
	var base_area: float = s2.area_mult_total()
	var base_speed: float = s2.move_speed_total()
	var base_hp: float = float(s2.player["max_hp"])
	var base_magnet: float = s2.magnet_total()
	for pid in ["heat", "ash", "stride", "vitality"]:
		s2.pending_levels = 1
		s2.current_choices = [{"kind": "passive", "id": pid, "label": pid, "desc": "passive"}]
		check(s2.apply_choice(0) == true, "apply passive " + pid)
	check(s2.damage_mult_total() > base_dmg, "heat raises damage")
	check(s2.area_mult_total() > base_area, "ash raises area")
	check(s2.move_speed_total() > base_speed, "stride raises speed")
	check(s2.magnet_total() > base_magnet, "stride raises magnet")
	check(float(s2.player["max_hp"]) == base_hp + 18.0, "vitality raises max hp")
	check(float(s2.player["hp"]) == base_hp + 18.0, "vitality heals")
	check(int(s2.passives["heat"]) == 1, "passive level stored")
	# choice pool never offers evolved weapons raw
	var s3 = RunScript.new()
	s3.start_run(42, "ash_keeper")
	var pool: Array = s3._roll_choices()
	for c in pool:
		if c["kind"] == "new_weapon":
			check(not bool(Data.WEAPONS[str(c["id"])].get("evolved", false)), "pool does not offer evolved weapon raw")
		if c["kind"] == "evolve":
			check(false, "fresh run should not offer evolution")


func _test_boss_and_end() -> void:
	var s = RunScript.new()
	s.start_run(50, "ash_keeper")
	s.player["hp"] = 99999.0
	s.player["max_hp"] = 99999.0
	s.time = Data.BOSS_TIME - 0.05
	s.step(0.1, Vector2.ZERO)
	check(s.boss_spawned, "boss spawns at 7:00")
	var boss: Dictionary = {}
	for e in s.enemies:
		if bool(e["boss"]):
			boss = e
	check(not boss.is_empty(), "boss enemy in arena")
	check(boss["type"] == "watcher", "boss is The Watcher")
	check(s.events.has("boss"), "boss event emitted")
	s._damage_enemy(boss, 99999.0)
	s._reap_enemies()
	check(s.ended and s.victory, "killing boss wins the run")
	check(s.boss_defeated, "boss defeated flag set")
	check(s.shards_earned > 0, "victory grants shards")
	check(s.events.has("victory"), "victory event emitted")
	# defeat
	var s2 = RunScript.new()
	s2.start_run(51, "ash_keeper")
	s2.player["hp"] = 1.0
	s2._hurt_player(5.0)
	check(s2.ended and not s2.victory, "zero hp ends run in defeat")
	check(s2.shards_earned >= 0, "defeat still grants some shards")
	check(s2.events.has("defeat"), "defeat event emitted")
	# time up win
	var s3 = RunScript.new()
	s3.start_run(52, "ash_keeper")
	s3.player["hp"] = 99999.0
	s3.player["max_hp"] = 99999.0
	for e in s3.enemies:
		e["hp"] = 0.0
	s3.time = Data.RUN_DURATION - 0.05
	s3.step(0.1, Vector2.ZERO)
	check(s3.ended and s3.victory, "surviving to 8:00 wins")


func _test_survive_timeline() -> void:
	# A buffed run exercises the full 8-minute timeline (sprites, surges, boss, pickups/levels).
	var s = RunScript.new()
	s.start_run(60, "ash_keeper")
	s.player["hp"] = 1.0e9
	s.player["max_hp"] = 1.0e9
	s.player["magnet"] = 400.0
	s.weapons = [
		{"id": "sun_lance", "level": 1, "timer": 0.0, "orbit_angle": 0.0, "orbs": []},
		{"id": "ash_halo", "level": 1, "timer": 0.0, "orbit_angle": 0.0, "orbs": []},
		{"id": "kiln_quake", "level": 1, "timer": 0.0, "orbit_angle": 0.0, "orbs": []},
		{"id": "cinder_crown", "level": 1, "timer": 0.0, "orbit_angle": 0.0, "orbs": []},
	]
	var dt := 0.25
	var steps := int(Data.RUN_DURATION / dt) + 4
	for i in range(steps):
		var ang: float = s.time * 0.6
		s.step(dt, Vector2(cos(ang), sin(ang)))
		_auto_level(s)
		if s.ended:
			break
	check(s.ended and s.victory, "buffed run finishes with victory at 8:00")
	check(s.boss_spawned, "boss spawned during full run")
	check(s.kills > 100, "full run kills many enemies")
	check(s.level > 1, "full run levels up")
	check(s.echo_clears >= 1, "full run triggers echo clears")
	check(s.boss_defeated or s.time >= Data.RUN_DURATION - 0.3, "full run ends by killing the boss or reaching 8:00")


func _test_determinism() -> void:
	var a = RunScript.new()
	var b = RunScript.new()
	a.start_run(98765, "brickwright")
	b.start_run(98765, "brickwright")
	var dt := 1.0 / 60.0
	for i in range(1200):
		var t: float = i * dt
		var move := Vector2(cos(t * 1.3), sin(t * 0.9))
		a.step(dt, move)
		b.step(dt, move)
		_auto_level(a)
		_auto_level(b)
	check(a.time == b.time, "same seed -> same time")
	check(a.kills == b.kills, "same seed -> same kills")
	check(a.player["pos"] == b.player["pos"], "same seed -> same position")
	check(a.enemies.size() == b.enemies.size(), "same seed -> same enemy count")
	check(a.resonance == b.resonance and a.echo_meter == b.echo_meter, "same seed -> same resources")
	check(a.level == b.level and a.pending_levels == b.pending_levels, "same seed -> same progression")
	var pa: Array = a.pickups.duplicate(true)
	var pb: Array = b.pickups.duplicate(true)
	check(pa.size() == pb.size(), "same seed -> same pickups")
	var c = RunScript.new()
	c.start_run(98766, "brickwright")
	for i in range(600):
		c.step(dt, Vector2(cos(i * dt * 1.3), sin(i * dt * 0.9)))
		_auto_level(c)
	check(c.enemies.size() != a.enemies.size() or c.player["pos"] != a.player["pos"], "different seed diverges")


func _test_meta() -> void:
	var m = MetaScript.new()
	m.save_path = TEST_SAVE
	check(m.shards == 0, "fresh meta has no shards")
	check(m.is_char_unlocked("ash_keeper"), "keeper unlocked by default")
	check(not m.is_char_unlocked("brickwright"), "brickwright locked by default")
	check(m.buy_talent("might") == false, "cannot buy talent without shards")
	m.record_run(true, 480.0, 60, 120, "ash_keeper")
	check(m.shards == 60, "run rewards added")
	check(m.runs == 1 and m.victories == 1, "run counters updated")
	check(m.best_time == 480.0 and m.best_kills == 120, "best stats updated")
	var cost: int = Data.talent_cost(0)
	check(m.buy_talent("might") == true, "buy first might rank")
	check(m.talent_rank("might") == 1, "talent rank incremented")
	check(m.shards == 60 - cost, "talent cost deducted")
	check(m.bonuses()["damage"] > 0.0, "talent grants damage bonus")
	check(m.unlock_character("brickwright") == false, "not enough shards after buying")
	m.record_run(true, 300.0, 40, 80, "ash_keeper")
	check(m.shards >= 80 or m.unlock_character("brickwright"), "second run grants more shards")
	# force enough for unlock test
	m.shards = 100
	check(m.unlock_character("brickwright") == true, "unlock brickwright with 80 shards")
	check(m.is_char_unlocked("brickwright"), "brickwright now unlocked")
	check(m.buy_talent("nope") == false, "unknown branch rejected")
	for i in range(15):
		m.shards = 9999
		m.buy_talent("haste")
	check(m.talent_rank("haste") == Data.TALENT_RANKS, "talent capped at max rank")
	check(m.buy_talent("haste") == false, "maxed talent cannot be bought")
	check(m.save() == true, "meta saves")
	var m2 = MetaScript.new()
	m2.save_path = TEST_SAVE
	check(m2.load_save() == true, "meta loads")
	check(m2.shards == m.shards, "loaded shards match")
	check(m2.talent_rank("might") == 1 and m2.talent_rank("haste") == Data.TALENT_RANKS, "loaded talents match")
	check(m2.is_char_unlocked("brickwright"), "loaded unlocked character")
	# forged save: negative shards and out-of-range ranks are clamped
	var f := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "shards": -50, "talents": {"might": 99, "haste": -3}, "unlocked_characters": ["hacker", "bell_dancer"]}))
	f.close()
	var m3 = MetaScript.new()
	m3.save_path = TEST_SAVE
	check(m3.load_save() == true, "forged meta loads")
	check(m3.shards == 0, "negative shards clamped to zero")
	check(m3.talent_rank("might") == Data.TALENT_RANKS, "forged rank clamped to max")
	check(m3.talent_rank("haste") == 0, "negative rank clamped to zero")
	check(not m3.is_char_unlocked("hacker"), "unknown character ignored")
	check(m3.is_char_unlocked("bell_dancer"), "known character kept")
	m3.reset()
	check(m3.shards == 0 and m3.total_talent_rank() == 0 and not m3.is_char_unlocked("bell_dancer"), "reset clears meta")
	_cleanup()