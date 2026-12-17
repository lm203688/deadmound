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
	_test_arenas()
	_test_new_weapons()
	_test_boss_skills()
	_test_survive_timeline()
	_test_endless()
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
	check(Data.CHARACTERS.size() == 6, "six Keepers")
	check(Data.WEAPONS.size() == 14, "seven base weapons + seven evolutions")
	check(Data.PASSIVES.size() == 6, "six passives")
	check(Data.PASSIVES.has("grit") and Data.PASSIVES.has("tide"), "grit and tide passives exist")
	check(Data.TALENT_BRANCHES.size() == 6, "six talent branches")
	check(Data.TALENT_BRANCHES.size() * Data.TALENT_RANKS == 60, "sixty talent nodes")
	check(Data.ENEMIES.size() == 6, "three lesser enemies plus three bosses")
	check(Data.ARENAS.size() == 4 and Data.ARENA_ORDER.size() == 4, "four arenas")
	check(Data.RUN_DURATION == 480.0, "eight minute run")
	check(Data.BOSS_TIME == 420.0, "watcher at seven minutes")
	check(Data.SURGE_TIMES.size() == 3, "three echo-tide surges")
	check(Data.MAX_WEAPON_SLOTS == 5, "five weapon slots")
	check(Data.SAVE_VERSION == 3, "save version 3")
	check(Data.BOSS_SCHEDULE.size() == 3, "three scheduled bosses")
	check(int(Data.BOSS_SCHEDULE[0]["time"]) == 150 and str(Data.BOSS_SCHEDULE[0]["type"]) == "warden", "2:30 Kiln Warden")
	check(int(Data.BOSS_SCHEDULE[1]["time"]) == 315 and str(Data.BOSS_SCHEDULE[1]["type"]) == "choir", "5:15 Hollow Choir")
	check(int(Data.BOSS_SCHEDULE[2]["time"]) == 420 and str(Data.BOSS_SCHEDULE[2]["type"]) == "watcher", "7:00 The Watcher")
	check(Data.daily_seed("2026-12-17") == Data.daily_seed("2026-12-17"), "daily seed deterministic")
	check(Data.daily_seed("2026-12-17") != Data.daily_seed("2026-12-18"), "daily seed changes by date")
	var evolved_count := 0
	for wid in Data.WEAPONS.keys():
		var w: Dictionary = Data.WEAPONS[wid]
		check(str(w["name"]) != "", "weapon has name: " + wid)
		check(w.has("kind") and w["kind"] in ["projectile", "orbit", "nova", "beam", "chain", "boomerang", "radial"], "weapon kind valid: " + wid)
		if bool(w.get("evolved", false)):
			evolved_count += 1
			check(str(w["desc"]) != "", "evolved weapon described: " + wid)
		else:
			var evo_id: String = str(w.get("evolve", ""))
			check(Data.WEAPONS.has(evo_id), "base weapon has evolution: " + wid)
			check(evo_id != "" and bool(Data.WEAPONS[evo_id].get("evolved", false)), "evolution flagged evolved: " + wid)
			check(Data.PASSIVES.has(str(w.get("evolve_passive", ""))), "evolution passive exists: " + wid)
			var lv1: Dictionary = Data.weapon_at_level(wid, 1)
			var lv5: Dictionary = Data.weapon_at_level(wid, 5)
			check(float(lv5["damage"]) > float(lv1["damage"]), "weapon damage scales: " + wid)
			if w["kind"] in ["projectile", "orbit", "chain", "radial"]:
				check(int(lv5["count"]) > int(lv1["count"]), "weapon count scales: " + wid)
	check(evolved_count == 7, "seven evolved weapons")
	for pid in Data.PASSIVES.keys():
		check(int(Data.PASSIVES[pid]["max"]) == 5, "passive max level 5: " + pid)
		check(str(Data.PASSIVES[pid]["desc"]) != "", "passive described: " + pid)
	for eid in Data.ENEMIES.keys():
		check(str(Data.ENEMIES[eid]["name"]) != "", "enemy named: " + eid)
		check(float(Data.ENEMIES[eid]["hp"]) > 0.0, "enemy hp positive: " + eid)
		if bool(Data.ENEMIES[eid].get("boss", false)):
			check(str(Data.ENEMIES[eid]["skill"]) in ["charge", "volley", "aimed"], "boss has a skill: " + eid)
			check(int(Data.ENEMIES[eid]["boss_rank"]) >= 1, "boss ranked: " + eid)
	check(bool(Data.ENEMIES["warden"].get("boss", false)) and bool(Data.ENEMIES["choir"].get("boss", false)) and bool(Data.ENEMIES["watcher"].get("boss", false)), "three bosses flagged")
	check(int(Data.ENEMIES["watcher"]["boss_rank"]) > int(Data.ENEMIES["choir"]["boss_rank"]) and int(Data.ENEMIES["choir"]["boss_rank"]) > int(Data.ENEMIES["warden"]["boss_rank"]), "boss ranks ascend")
	for aid in Data.ARENA_ORDER:
		check(Data.ARENAS.has(aid), "arena id valid: " + aid)
		var a: Dictionary = Data.ARENAS[aid]
		check(str(a["name"]) != "" and str(a["desc"]) != "", "arena named and described: " + aid)
		check(float(a["enemy_speed"]) > 0.0 and float(a["enemy_hp"]) > 0.0 and float(a["enemy_damage"]) > 0.0, "arena multipliers positive: " + aid)
		check(float(a["echo_mult"]) > 0.0 and float(a["shard_mult"]) >= 1.0, "arena rewards valid: " + aid)
	check(int(Data.ARENAS["dead_mound"]["unlock_wins"]) == 0, "dead mound open by default")
	check(int(Data.ARENAS["brick_kiln"]["unlock_wins"]) == 1, "brick kiln unlocks after one win")
	check(int(Data.ARENAS["drowned_gate"]["unlock_wins"]) == 2, "drowned gate unlocks after two wins")
	check(int(Data.ARENAS["hollow_crown"]["unlock_wins"]) == 3, "hollow crown unlocks after three wins")
	check(float(Data.ARENAS["hollow_crown"]["shard_mult"]) > float(Data.ARENAS["dead_mound"]["shard_mult"]), "deeper arena pays more shards")
	var ad: Dictionary = Data.arena_by_id("brick_kiln")
	check(str(ad.get("id", "")) == "brick_kiln", "arena_by_id sets id")
	ad["name"] = "MUTATED"
	check(str(Data.arena_by_id("brick_kiln")["name"]) == "The Brick Kiln", "arena_by_id returns a copy")
	check(str(Data.arena_by_id("nope")["id"]) == "dead_mound", "unknown arena falls back to dead mound")
	for b in Data.TALENT_BRANCHES:
		check(Data.talent_cost(0) < Data.talent_cost(9), "talent cost rises: " + str(b["id"]))
	for cid in Data.CHARACTERS.keys():
		check(str(Data.CHARACTERS[cid]["start_weapon"]) in Data.WEAPONS, "character starts with real weapon: " + cid)
		check(not bool(Data.WEAPONS[str(Data.CHARACTERS[cid]["start_weapon"])].get("evolved", false)), "starter weapon is a base weapon: " + cid)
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
	var s5 = RunScript.new()
	s5.start_run(5, "glass_monk")
	check(s5.weapons[0]["id"] == "spark_chain", "glass monk starts with spark chain")
	check(float(s5.player["max_hp"]) == 98.0, "glass monk hp 98")
	var s6 = RunScript.new()
	s6.start_run(5, "tide_bearer")
	check(s6.weapons[0]["id"] == "cinder_axe", "tide bearer starts with cinder axe")
	check(float(s6.player["max_hp"]) == 112.0, "tide bearer hp 112")
	var s7 = RunScript.new()
	s7.start_run(5, "cinder_acolyte")
	check(s7.weapons[0]["id"] == "shard_volley", "cinder acolyte starts with shard volley")
	check(float(s7.player["max_hp"]) == 80.0, "cinder acolyte hp 80")
	check(s7.damage_mult_total() > s.damage_mult_total(), "cinder acolyte hits harder than keeper")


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
	var warden: Dictionary = s._spawn_enemy("warden", Vector2(100, 100))
	var choir: Dictionary = s._spawn_enemy("choir", Vector2(140, 100))
	var boss: Dictionary = s._spawn_enemy("watcher", Vector2(180, 100))
	var w_hp: float = warden["hp"]
	var c_hp: float = choir["hp"]
	var boss_hp: float = boss["hp"]
	s.echo_meter = Data.ECHO_CLEAR_MAX - 1
	s.pickups.append({"pos": s.player["pos"], "xp": 1, "echo": 1})
	s._update_pickups(0.1)
	check(s.echo_clears == 1, "full echo meter triggers echo clear")
	check(s.echo_meter == 0, "echo meter resets after clear")
	check(s.enemies.size() == 3, "echo clear deletes only non-boss enemies")
	check(s.kills >= 6, "echo clear counts kills")
	check(is_equal_approx(float(boss["hp"]), boss_hp - 180.0), "echo clear chunks watcher for 180")
	check(is_equal_approx(float(warden["hp"]), w_hp - 180.0), "echo clear chunks kiln warden for 180")
	check(is_equal_approx(float(choir["hp"]), c_hp - 180.0), "echo clear chunks hollow choir for 180")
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
	for c in s3._candidate_pool():
		check(c.has("weight"), "pool candidate carries weight")
		check(str(c["kind"]) != "evolve", "fresh candidate pool has no evolve")
	# grit and tide
	var s4 = RunScript.new()
	s4.start_run(43, "ash_keeper")
	check(is_equal_approx(s4.damage_taken_mult(), 1.0), "no grit means full damage taken")
	check(is_equal_approx(s4.echo_gain_mult(), 1.0), "no tide means base echo gain")
	s4.pending_levels = 1
	s4.current_choices = [{"kind": "passive", "id": "grit", "label": "Grit", "desc": "grit"}]
	s4.apply_choice(0)
	check(is_equal_approx(s4.damage_taken_mult(), 0.94), "grit reduces damage taken by 6% per level")
	s4._hurt_player(10.0)
	check(is_equal_approx(float(s4.player["hp"]), 100.0 - 9.4), "grit reduces contact damage")
	s4.passives["grit"] = 50
	check(is_equal_approx(s4.damage_taken_mult(), 0.2), "damage taken is floored at 20%")
	s4.pending_levels = 1
	s4.current_choices = [{"kind": "passive", "id": "tide", "label": "Tide", "desc": "tide"}]
	s4.apply_choice(0)
	check(is_equal_approx(s4.echo_gain_mult(), 1.12), "tide raises echo gain by 12% per level")
	# weighted pool: with a Lv5 weapon + passive rank 2, evolve is offered and weighted heavily
	var s5 = RunScript.new()
	s5.start_run(44, "ash_keeper")
	s5.weapons[0]["level"] = 5
	s5.passives["heat"] = 2
	var evo_found: bool = false
	var evo_weight := 0.0
	var other_weight := 0.0
	for c in s5._candidate_pool():
		if str(c["kind"]) == "evolve":
			evo_found = true
			check(str(c["id"]) == "ember_dart" and str(c["to"]) == "sun_lance", "evolve candidate maps ember dart -> sun lance")
			evo_weight = float(c["weight"])
		else:
			other_weight = max(other_weight, float(c["weight"]))
			if str(c["kind"]) == "new_weapon":
				check(not bool(Data.WEAPONS[str(c["id"])].get("evolved", false)), "weighted pool excludes evolved weapons")
				check(str(c["id"]) != "ember_dart", "weighted pool excludes owned weapon")
	check(evo_found, "Lv5 weapon + passive rank 2 offers evolution")
	check(evo_weight > other_weight, "evolution is the highest weighted candidate")
	var seen_evolve_roll := false
	for k in range(30):
		var rolls: Array = s5._roll_choices()
		check(rolls.size() == 3, "roll always returns three choices")
		var labels := {}
		var keys_clean := true
		for c in rolls:
			labels[str(c["label"])] = true
			if c.has("weight"):
				keys_clean = false
			if str(c["kind"]) == "evolve":
				seen_evolve_roll = true
		check(labels.size() == 3, "roll choices are distinct")
		check(keys_clean, "roll strips internal weight key")
	check(seen_evolve_roll, "evolution appears in weighted rolls")


func _test_boss_and_end() -> void:
	# --- first boss: Kiln Warden at 2:30 does not end the run
	var s = RunScript.new()
	s.start_run(50, "ash_keeper")
	s.player["hp"] = 99999.0
	s.player["max_hp"] = 99999.0
	s.time = 150.0 - 0.05
	s.step(0.1, Vector2.ZERO)
	check(s.boss_ids_spawned.has("warden"), "kiln warden spawns at 2:30")
	check(s.last_boss_type == "warden", "last boss type tracks warden")
	check(not s.boss_spawned, "watcher flag stays false for early boss")
	var warden: Dictionary = {}
	for e in s.enemies:
		if str(e["type"]) == "warden":
			warden = e
	check(not warden.is_empty() and bool(warden["boss"]), "warden is a boss enemy")
	check(s.events.has("boss"), "boss event emitted for warden")
	s._damage_enemy(warden, 99999.0)
	s._reap_enemies()
	check(not s.ended, "killing the kiln warden does not end the run")
	check(not s.boss_defeated, "watcher defeat flag stays false")
	check(s.boss_ids_defeated.has("warden"), "warden recorded as defeated")
	check(s.events.has("elite_down"), "elite_down event emitted")
	# --- second boss: Hollow Choir at 5:15
	var sc = RunScript.new()
	sc.start_run(53, "ash_keeper")
	sc.player["hp"] = 99999.0
	sc.player["max_hp"] = 99999.0
	sc.boss_ids_spawned = ["warden"]
	sc.time = 315.0 - 0.05
	sc.step(0.1, Vector2.ZERO)
	check(sc.boss_ids_spawned.has("choir"), "hollow choir spawns at 5:15")
	check(not sc.ended, "choir spawning does not end the run")
	# --- final boss: The Watcher at 7:00
	var s2 = RunScript.new()
	s2.start_run(50, "ash_keeper")
	s2.player["hp"] = 99999.0
	s2.player["max_hp"] = 99999.0
	s2.boss_ids_spawned = ["warden", "choir"]
	s2.boss_ids_defeated = ["warden", "choir"]
	s2.time = Data.BOSS_TIME - 0.05
	s2.step(0.1, Vector2.ZERO)
	check(s2.boss_spawned, "boss spawns at 7:00")
	var boss: Dictionary = {}
	for e in s2.enemies:
		if str(e["type"]) == "watcher":
			boss = e
	check(not boss.is_empty(), "boss enemy in arena")
	check(boss["type"] == "watcher", "boss is The Watcher")
	check(s2.events.has("boss"), "boss event emitted")
	s2._damage_enemy(boss, 99999.0)
	s2._reap_enemies()
	check(s2.ended and s2.victory, "killing the watcher wins the run")
	check(s2.boss_defeated, "boss defeated flag set")
	check(s2.shards_earned > 0, "victory grants shards")
	check(s2.events.has("victory"), "victory event emitted")
	check(s2.boss_ids_defeated.has("watcher") and s2.boss_ids_defeated.has("warden"), "all boss defeats recorded")
	# --- defeat
	var s3 = RunScript.new()
	s3.start_run(51, "ash_keeper")
	s3.player["hp"] = 1.0
	s3._hurt_player(5.0)
	check(s3.ended and not s3.victory, "zero hp ends run in defeat")
	check(s3.shards_earned >= 0, "defeat still grants some shards")
	check(s3.events.has("defeat"), "defeat event emitted")
	# --- time up win
	var s4 = RunScript.new()
	s4.start_run(52, "ash_keeper")
	s4.player["hp"] = 99999.0
	s4.player["max_hp"] = 99999.0
	for e in s4.enemies:
		e["hp"] = 0.0
	s4.time = Data.RUN_DURATION - 0.05
	s4.step(0.1, Vector2.ZERO)
	check(s4.ended and s4.victory, "surviving to 8:00 wins")

func _test_arenas() -> void:
	var s = RunScript.new()
	s.start_run(70, "ash_keeper", {}, "dead_mound")
	check(s.arena_id == "dead_mound" and str(s.arena["name"]) == "The Dead Mound", "default arena is dead mound")
	var e0: Dictionary = s._spawn_enemy("shade", Vector2(100, 100))
	check(is_equal_approx(float(e0["speed"]), 34.0), "dead mound shade base speed")
	check(is_equal_approx(float(e0["hp"]), 14.0), "dead mound shade base hp")
	check(is_equal_approx(float(e0["damage"]), 6.0), "dead mound shade base damage")
	var sb = RunScript.new()
	sb.start_run(70, "ash_keeper", {}, "brick_kiln")
	check(sb.arena_id == "brick_kiln" and str(sb.arena["name"]) == "The Brick Kiln", "brick kiln selected")
	var eb: Dictionary = sb._spawn_enemy("shade", Vector2(100, 100))
	check(is_equal_approx(float(eb["speed"]), 34.0 * 1.08), "brick kiln raises enemy speed")
	check(is_equal_approx(float(eb["hp"]), 14.0), "brick kiln keeps enemy hp")
	check(is_equal_approx(sb.echo_gain_mult(), 1.0), "brick kiln keeps echo gain")
	check(is_equal_approx(float(sb.arena["shard_mult"]), 1.15), "brick kiln raises shard multiplier")
	var sd = RunScript.new()
	sd.start_run(70, "ash_keeper", {}, "drowned_gate")
	var ed: Dictionary = sd._spawn_enemy("shade", Vector2(100, 100))
	check(is_equal_approx(float(ed["hp"]), 14.0 * 1.10), "drowned gate raises enemy hp")
	check(is_equal_approx(float(ed["speed"]), 34.0), "drowned gate keeps enemy speed")
	check(is_equal_approx(sd.echo_gain_mult(), 1.15), "drowned gate raises echo gain")
	check(is_equal_approx(float(sd.arena["shard_mult"]), 1.15), "drowned gate raises shard multiplier")
	var sh = RunScript.new()
	sh.start_run(70, "ash_keeper", {}, "hollow_crown")
	var eh: Dictionary = sh._spawn_enemy("shade", Vector2(100, 100))
	check(is_equal_approx(float(eh["speed"]), 34.0 * 1.05), "hollow crown raises enemy speed")
	check(is_equal_approx(float(eh["hp"]), 14.0 * 1.05), "hollow crown raises enemy hp")
	check(is_equal_approx(float(eh["damage"]), 6.0 * 1.10), "hollow crown raises enemy damage")
	check(is_equal_approx(float(sh.arena["shard_mult"]), 1.30), "hollow crown raises shard multiplier")
	# echo pickup scales with arena echo multiplier
	sd.echo_meter = 0
	sd.echoes_collected = 0
	sd._collect_pickup({"pos": sd.player["pos"], "xp": 0, "echo": 10})
	check(sd.echoes_collected == 12, "drowned gate echo pickup rounds 10 * 1.15 to 12")
	# shard payout scales with arena multiplier
	var m1 = RunScript.new()
	m1.start_run(71, "ash_keeper", {}, "dead_mound")
	m1.time = 450.0
	m1.kills = 140
	m1.echo_clears = 0
	m1._end_run(false)
	var m2 = RunScript.new()
	m2.start_run(71, "ash_keeper", {}, "brick_kiln")
	m2.time = 450.0
	m2.kills = 140
	m2.echo_clears = 0
	m2._end_run(false)
	check(m1.shards_earned == 23, "dead mound defeat shard payout is base 23")
	check(m2.shards_earned == 26, "brick kiln multiplies shards by 1.15")
	# extra bosses add bonus shards
	var m3 = RunScript.new()
	m3.start_run(71, "ash_keeper", {}, "dead_mound")
	m3.time = 450.0
	m3.kills = 140
	m3.echo_clears = 0
	m3.boss_ids_defeated = ["warden", "choir", "watcher"]
	m3.boss_defeated = true
	m3._end_run(false)
	check(m3.shards_earned == 29, "defeated bosses add two bonus shards each")
	# unknown arena falls back
	var su = RunScript.new()
	su.start_run(72, "ash_keeper", {}, "atlantis")
	check(su.arena_id == "dead_mound" and str(su.arena["id"]) == "dead_mound", "unknown arena start falls back to dead mound")
	# tide scales with arena echo multiplier
	sd.passives["tide"] = 1
	check(is_equal_approx(sd.echo_gain_mult(), 1.15 * 1.12), "arena echo multiplier stacks with tide")


func _test_new_weapons() -> void:
	# --- chain lightning hits the three nearest targets in range
	var s = RunScript.new()
	s.start_run(80, "ash_keeper")
	s.weapons = [{"id": "spark_chain", "level": 1, "timer": 0.0, "orbit_angle": 0.0, "orbs": []}]
	s.spawn_timer = 99.0
	var p0: Vector2 = s.player["pos"]
	var es: Array = []
	for i in range(5):
		es.append(s._spawn_enemy("brute", p0 + Vector2(50 + i * 50, 0)))
	var hps: Array = []
	for i in range(5):
		hps.append(float(es[i]["hp"]))
	s.step(0.01, Vector2.ZERO)
	check(s.enemies.size() == 5, "chain does not kill brutes in one hit")
	check(float(es[0]["hp"]) < hps[0] and float(es[1]["hp"]) < hps[1] and float(es[2]["hp"]) < hps[2] and float(es[3]["hp"]) < hps[3], "chain hits nearest four targets")
	check(is_equal_approx(float(es[4]["hp"]), hps[4]), "chain leaves the fifth target untouched")
	check(is_equal_approx(hps[0] - float(es[0]["hp"]), float(Data.weapon_at_level("spark_chain", 1)["damage"])), "chain deals weapon damage")
	var chain_effect: Dictionary = {}
	for ef in s.effects:
		if str(ef["kind"]) == "chain":
			chain_effect = ef
	check(not chain_effect.is_empty() and (chain_effect["points"] as Array).size() == 4, "chain effect carries four lightning points")
	check(float(s.weapons[0]["timer"]) > 1.0, "chain goes on cooldown after firing")
	# --- boomerang flies out, hits once, returns and is removed
	var s2 = RunScript.new()
	s2.start_run(81, "ash_keeper")
	s2.weapons = [{"id": "cinder_axe", "level": 1, "timer": 0.0, "orbit_angle": 0.0, "orbs": []}]
	s2.spawn_timer = 99.0
	s2._spawn_enemy("shade", (s2.player["pos"] as Vector2) + Vector2(0, -100))
	s2.step(0.01, Vector2.ZERO)
	check(s2.projectiles.size() == 1 and bool(s2.projectiles[0].get("boomerang", false)), "cinder axe throws a boomerang")
	s2.weapons[0]["timer"] = 999.0
	var saw_return := false
	var steps := 0
	while not s2.projectiles.is_empty() and steps < 240:
		s2.spawn_timer = 99.0
		s2.step(0.05, Vector2.ZERO)
		if not s2.projectiles.is_empty():
			var pr: Dictionary = s2.projectiles[0]
			if float(pr["age"]) > float(pr["return_time"]) and (pr["vel"] as Vector2).y > 1.0:
				saw_return = true
		steps += 1
	check(saw_return, "boomerang turns back toward the player")
	check(s2.projectiles.is_empty(), "boomerang is caught by the player")
	check(s2.kills == 1, "boomerang kills the shade on its path")
	check(s2.pickups.size() == 1, "boomerang kill drops one pickup")
	# --- radial volley fires evenly-spaced shards
	var s3 = RunScript.new()
	s3.start_run(82, "ash_keeper")
	s3.weapons = [{"id": "shard_volley", "level": 1, "timer": 0.0, "orbit_angle": 0.0, "orbs": []}]
	s3.spawn_timer = 99.0
	s3._spawn_enemy("brute", (s3.player["pos"] as Vector2) + Vector2(80, 0))
	s3.step(0.01, Vector2.ZERO)
	check(s3.projectiles.size() == 10, "shard volley fires ten shards")
	var angles: Array = []
	for pr2 in s3.projectiles:
		var v: Vector2 = pr2["vel"]
		check(is_equal_approx(v.length(), 200.0), "shard speed matches weapon data")
		check(int(pr2["pierce"]) == 1, "shard volley pierces once")
		angles.append(v.angle())
	var unique_angles := {}
	for a in angles:
		unique_angles[snappedf(float(a), 0.001)] = true
	check(unique_angles.size() == 10, "radial shards fan out evenly")
	for i in range(14):
		s3.spawn_timer = 99.0
		s3.step(0.04, Vector2.ZERO)
	check(int(s3.enemies[0]["hp"]) < int(s3.enemies[0]["max_hp"]) or s3.kills > 0, "radial shards damage a target at close range")
	# evolved weapon stats
	var sl: Dictionary = Data.WEAPONS["storm_loom"]
	check(bool(sl["evolved"]) and int(sl["count"]) == 7, "storm loom chains seven targets")
	var rw: Dictionary = Data.WEAPONS["ruin_wheel"]
	check(bool(rw["evolved"]) and int(rw["count"]) == 3, "ruin wheel throws three axes")
	var nc: Dictionary = Data.WEAPONS["nova_choir"]
	check(bool(nc["evolved"]) and int(nc["count"]) == 16 and int(nc["pierce"]) == 3, "nova choir fires sixteen piercing shards")


func _test_boss_skills() -> void:
	# Kiln Warden telegraphs and charges
	var s = RunScript.new()
	s.start_run(90, "ash_keeper")
	s.player["hp"] = 99999.0
	s.player["max_hp"] = 99999.0
	s.spawn_timer = 99.0
	var w: Dictionary = s._spawn_enemy("warden", (s.player["pos"] as Vector2) + Vector2(170, 0))
	w["skill_timer"] = 0.0
	var wx0: float = w["pos"].x
	s._update_enemies(0.02)
	check(float(w["charge_time"]) > 0.0, "warden starts charging when skill timer elapses")
	check((w["charge_dir"] as Vector2).x < -0.9, "warden charges toward the player")
	var tele := false
	for ef in s.effects:
		if str(ef["kind"]) == "telegraph":
			tele = true
	check(tele, "warden charge emits a telegraph effect")
	s._update_enemies(0.5)
	check(float(w["pos"].x) < wx0 - 60.0, "warden charge covers ground quickly")
	check(float(w["charge_time"]) < 0.4, "warden charge time counts down")
	# Hollow Choir fires an eight-way volley
	var s2 = RunScript.new()
	s2.start_run(91, "ash_keeper")
	s2.player["hp"] = 99999.0
	s2.player["max_hp"] = 99999.0
	s2.spawn_timer = 99.0
	var c: Dictionary = s2._spawn_enemy("choir", (s2.player["pos"] as Vector2) + Vector2(200, 0))
	c["skill_timer"] = 0.0
	s2._update_enemies(0.02)
	check(s2.enemy_shots.size() == 8, "hollow choir fires eight shots")
	# Watcher fires a three-shot aimed fan
	var s3 = RunScript.new()
	s3.start_run(92, "ash_keeper")
	s3.player["hp"] = 99999.0
	s3.player["max_hp"] = 99999.0
	s3.spawn_timer = 99.0
	var wt: Dictionary = s3._spawn_enemy("watcher", (s3.player["pos"] as Vector2) + Vector2(200, 0))
	wt["skill_timer"] = 0.0
	s3._update_enemies(0.02)
	check(s3.enemy_shots.size() == 3, "watcher fires three aimed shots")
	var left := false
	for sh in s3.enemy_shots:
		if (sh["vel"] as Vector2).y < -1.0:
			left = true
	check(left, "watcher fan spreads sideways")
	# enemy shot travelling hits the player and is removed
	s3.enemy_shots = [{"pos": s3.player["pos"] + Vector2(8, 0), "vel": Vector2(-300, 0), "damage": 7.0, "radius": 4.0, "life": 2.0}]
	var hp_before: float = float(s3.player["hp"])
	s3._update_enemy_shots(0.03)
	check(is_equal_approx(hp_before - float(s3.player["hp"]), 7.0), "enemy shot damages the player")
	check(s3.enemy_shots.is_empty(), "enemy shot is removed after hitting")
	# enemy shot expires and is removed out of bounds
	s3.enemy_shots = [{"pos": Vector2(10, 10), "vel": Vector2(0, 0), "damage": 3.0, "radius": 4.0, "life": 0.05}]
	s3._update_enemy_shots(0.1)
	check(s3.enemy_shots.is_empty(), "enemy shot expires")
	s3.enemy_shots = [{"pos": Vector2(-200, 100), "vel": Vector2(-10, 0), "damage": 3.0, "radius": 4.0, "life": 2.0}]
	s3._update_enemy_shots(1.0)
	check(s3.enemy_shots.is_empty(), "enemy shot leaving the world is removed")
	# enemy shots are capped
	s3.enemy_shots.clear()
	for i in range(200):
		s3._fire_enemy_shot(Vector2(300, 300), Vector2.RIGHT, 100.0, 1.0)
	check(s3.enemy_shots.size() == 140, "enemy shots capped at 140")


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
		{"id": "storm_loom", "level": 1, "timer": 0.0, "orbit_angle": 0.0, "orbs": []},
		{"id": "ruin_wheel", "level": 1, "timer": 0.0, "orbit_angle": 0.0, "orbs": []},
		{"id": "nova_choir", "level": 1, "timer": 0.0, "orbit_angle": 0.0, "orbs": []},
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
	check(s.boss_ids_spawned.has("warden") and s.boss_ids_spawned.has("choir") and s.boss_ids_spawned.has("watcher"), "all three bosses appear in a full run")


func _test_endless() -> void:
	# normal run: bank_endless is a no-op and 8:00 still ends the night
	var n = RunScript.new()
	n.start_run(111, "ash_keeper")
	n.bank_endless()
	check(not n.ended, "bank_endless does nothing outside endless")
	n.time = 479.95
	n.step(0.1, Vector2.ZERO)
	check(n.ended and n.victory, "normal run still wins at 8:00")

	# endless run: watcher spawns at 7:00, felling it deepens the layer instead of ending
	var s = RunScript.new()
	s.start_run(4242, "tide_bearer", {}, "dead_mound", true)
	check(s.endless, "endless flag set")
	check(s.deep_layer == 0, "endless starts at layer 0")
	s.time = 419.9
	s.step(0.2, Vector2.ZERO)
	var watcher: Dictionary = {}
	for e in s.enemies:
		if str(e["type"]) == "watcher":
			watcher = e
	check(not watcher.is_empty(), "endless spawns the watcher at 7:00")
	check(not s.boss_ids_spawned.has("warden#1"), "no deep boss before the first descent")
	s.events.clear()
	s._damage_enemy(watcher, 99999.0)
	s.events.clear()
	s._reap_enemies()
	check(s.deep_layer == 1, "felling the watcher deepens to layer 1")
	check(not s.ended, "felling the watcher does not end an endless run")
	check(s.events.has("deep_layer"), "deep_layer event queued")
	check(s.layer_start == s.time, "layer start stamped")
	# scaled stats for layer 1
	var w1: Dictionary = s._spawn_enemy("warden", (s.player["pos"] as Vector2) + Vector2(60, 0))
	var exp_hp: float = 340.0 * Data.enemy_hp_mult(s.time) * Data.DEEP_LAYER_HP_MULT
	var exp_dmg: float = 12.0 * Data.enemy_damage_mult(s.time) * Data.DEEP_LAYER_DAMAGE_MULT
	check(is_equal_approx(float(w1["max_hp"]), exp_hp), "layer 1 warden hp scaled by 1.35")
	check(is_equal_approx(float(w1["damage"]), exp_dmg), "layer 1 warden damage scaled by 1.18")
	# layer 1 schedule: warden +45, choir +120, watcher +180 from layer start
	s.time = s.layer_start + 44.0
	s.step(0.01, Vector2.ZERO)
	check(not s.boss_ids_spawned.has("warden#1"), "layer 1 warden not yet at +44s")
	s.time = s.layer_start + 45.05
	s.step(0.01, Vector2.ZERO)
	check(s.boss_ids_spawned.has("warden#1"), "layer 1 warden rises at +45s")
	s.time = s.layer_start + 120.05
	s.step(0.01, Vector2.ZERO)
	check(s.boss_ids_spawned.has("choir#1"), "layer 1 choir rises at +120s")
	s.time = s.layer_start + 180.05
	s.step(0.01, Vector2.ZERO)
	check(s.boss_ids_spawned.has("watcher#1"), "layer 1 watcher rises at +180s")
	check(s.last_boss_type == "watcher", "last boss type updates in deep layer")
	# 8:00 no longer ends an endless run; deep surges continue every 2:00
	var s2 = RunScript.new()
	s2.start_run(777, "ash_keeper", {}, "dead_mound", true)
	s2.time = 479.9
	s2.events.clear()
	s2.step(0.2, Vector2.ZERO)
	check(not s2.ended, "endless does not end at 8:00")
	check(s2.surge_flags.has(3) and s2.events.has("surge"), "deep surge fires at 8:00")
	check(Data.surge_active(482.0) and not Data.surge_active(495.0), "deep surge window is 12s")
	s2.time = 599.9
	s2.events.clear()
	s2.step(0.2, Vector2.ZERO)
	check(s2.surge_flags.has(4), "next deep surge fires at 10:00")
	# felling the layer-1 watcher moves to layer 2
	var wl1: Dictionary = {}
	for e in s.enemies:
		if str(e["type"]) == "watcher" and bool(e["boss"]):
			wl1 = e
	check(not wl1.is_empty(), "layer 1 watcher exists")
	s._damage_enemy(wl1, 999999.0)
	s._reap_enemies()
	check(s.deep_layer == 2, "second watcher kill reaches layer 2")
	check(not s.ended, "layer 2 run still alive")
	# bank: ends with victory and pays the deep-layer shard bonus
	var before: float = float(s.kills) / 14.0 + s.time / 45.0 + float(s.echo_clears) * 3.0 + float(s.boss_ids_defeated.size()) * 2.0 + 12.0 + 20.0
	s.events.clear()
	s.bank_endless()
	check(s.ended and s.victory, "banking ends an endless run as a victory")
	check(s.events.has("victory"), "banking queues victory event")
	check(s.shards_earned == int(round(before * 1.0)), "banked shards include 10 per deep layer")
	check(s.shards_earned >= 30, "deep layers add shard bonus")
	# dying in endless ends without victory but still pays shards
	var s3 = RunScript.new()
	s3.start_run(555, "ash_keeper", {}, "dead_mound", true)
	s3.time = 100.0
	s3.deep_layer = 2
	s3.player["hp"] = 1.0
	s3._hurt_player(50.0)
	check(s3.ended and not s3.victory, "death in endless ends without victory")
	check(s3.shards_earned > 0, "death in endless still pays shards")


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
	check(m.last_arena == "dead_mound", "fresh meta starts in dead mound")
	check(m.arena_unlocked("dead_mound"), "dead mound unlocked at zero wins")
	check(not m.arena_unlocked("brick_kiln"), "brick kiln locked at zero wins")
	check(not m.arena_unlocked("drowned_gate") and not m.arena_unlocked("hollow_crown"), "deeper arenas locked at zero wins")
	check(not m.arena_unlocked("atlantis"), "unknown arena is never unlocked")
	check(m.unlocked_arena_count() == 1, "one arena unlocked at start")
	check(not m.endless_unlocked(), "endless locked on a fresh save")
	check(m.best_depth == 0 and not m.seen_onboarding, "fresh best depth and onboarding flag")
	check(m.get_setting("reduce_motion") == false and m.get_setting("high_contrast") == false and m.get_setting("large_hud") == false, "comfort settings default off")
	check(m.get_setting("haptics") == true and m.get_setting("sound_on") == true, "haptics and sound default on")
	check(m.get_setting("nope") == false and m.set_setting("nope", true) == false, "unknown setting rejected")
	check(m.set_setting("reduce_motion", true) == true and m.get_setting("reduce_motion"), "reduce motion toggles on")
	check(m.set_setting("high_contrast", true) and m.get_setting("high_contrast"), "high contrast toggles on")
	check(m.set_setting("sound_on", false) and not m.get_setting("sound_on"), "sound setting persists")
	check(m.buy_talent("might") == false, "cannot buy talent without shards")
	m.record_run(true, 480.0, 60, 120, "ash_keeper")
	check(m.shards == 60, "run rewards added")
	check(m.runs == 1 and m.victories == 1, "run counters updated")
	check(m.endless_unlocked(), "endless unlocks after one win")
	check(m.arena_unlocked("brick_kiln"), "brick kiln unlocks after one win")
	check(not m.arena_unlocked("drowned_gate"), "drowned gate still locked after one win")
	check(m.unlocked_arena_count() == 2, "two arenas unlocked after one win")
	check(m.best_time == 480.0 and m.best_kills == 120, "best stats updated")
	var cost: int = Data.talent_cost(0)
	check(m.buy_talent("might") == true, "buy first might rank")
	check(m.talent_rank("might") == 1, "talent rank incremented")
	check(m.shards == 60 - cost, "talent cost deducted")
	check(m.bonuses()["damage"] > 0.0, "talent grants damage bonus")
	check(m.unlock_character("brickwright") == false, "not enough shards after buying")
	m.record_run(true, 300.0, 40, 80, "ash_keeper", "brick_kiln")
	check(m.shards >= 80 or m.unlock_character("brickwright"), "second run grants more shards")
	check(m.last_arena == "brick_kiln", "winning in brick kiln remembers the arena")
	check(m.arena_unlocked("drowned_gate"), "drowned gate unlocks after two wins")
	m.record_run(false, 120.0, 5, 10, "ash_keeper", "hollow_crown")
	check(m.last_arena == "brick_kiln", "locked arena id is not remembered")
	m.record_run(true, 620.0, 95, 310, "ash_keeper", "dead_mound", 2)
	check(m.best_depth == 2, "best deep layer recorded")
	m.record_run(false, 510.0, 20, 140, "ash_keeper", "dead_mound", 1)
	check(m.best_depth == 2, "lower deep layer does not lower best depth")
	m.mark_onboarding_seen()
	check(m.seen_onboarding, "onboarding marked seen")
	m.record_run(true, 400.0, 10, 30, "ash_keeper", "drowned_gate")
	check(m.unlocked_arena_count() == 4, "hollow crown unlocks after three wins")
	check(m.last_arena == "drowned_gate", "last arena updates to drowned gate")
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
	check(m2.last_arena == "drowned_gate", "loaded last arena")
	check(m2.arena_unlocked("hollow_crown"), "loaded victories unlock hollow crown")
	check(m2.endless_unlocked(), "loaded save keeps endless unlocked")
	check(m2.best_depth == 2, "loaded best depth")
	check(m2.seen_onboarding, "loaded onboarding flag")
	check(m2.get_setting("reduce_motion") and m2.get_setting("high_contrast"), "loaded comfort settings")
	check(m2.get_setting("large_hud") == false and m2.get_setting("haptics") == true, "loaded defaults for untouched settings")
	check(m2.get_setting("sound_on") == false, "loaded sound setting")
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
	check(m3.last_arena == "dead_mound", "v1 forged save without last_arena defaults to dead mound")
	check(m3.get_setting("reduce_motion") == false and m3.get_setting("haptics") == true, "v1 save gets default settings")
	check(m3.best_depth == 0 and not m3.seen_onboarding, "v1 save gets default depth and onboarding")
	# forged arena state: locked arena is clamped back to dead mound
	var m4 = MetaScript.new()
	m4.save_path = TEST_SAVE
	m4.from_dict({"version": 2, "shards": 5, "victories": 0, "last_arena": "hollow_crown"})
	check(m4.last_arena == "dead_mound", "forged locked last_arena falls back to dead mound")
	m4.from_dict({"version": 2, "shards": 5, "victories": 3, "last_arena": "hollow_crown"})
	check(m4.last_arena == "hollow_crown", "unlocked last_arena is kept")
	check(m4.unlocked_arena_count() == 4, "three victories unlock all arenas")
	m4.from_dict({"version": 2, "shards": 5, "victories": 2, "last_arena": "atlantis"})
	check(m4.last_arena == "dead_mound", "unknown last_arena falls back to dead mound")
	m3.reset()
	check(m3.shards == 0 and m3.total_talent_rank() == 0 and not m3.is_char_unlocked("bell_dancer"), "reset clears meta")
	check(m3.best_depth == 0 and not m3.seen_onboarding and not m3.endless_unlocked(), "reset clears endless progress")
	check(m3.get_setting("sound_on") == true and m3.get_setting("reduce_motion") == false, "reset restores default settings")
	# v2 save (no settings key) upgrades cleanly
	m4.from_dict({"version": 2, "shards": 12, "victories": 1, "best_time": 300.0, "talents": {"might": 2}})
	check(m4.shards == 12 and m4.victories == 1 and m4.talent_rank("might") == 2, "v2 save loads in v3 build")
	check(m4.endless_unlocked() and m4.get_setting("haptics"), "v2 save gains endless and default settings")
	check(m4.best_depth == 0 and not m4.seen_onboarding, "v2 save defaults depth and onboarding")
	_cleanup()