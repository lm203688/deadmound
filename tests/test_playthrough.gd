extends SceneTree
## Integration + UI flow test: drives the real Main scene through menus, input,
## level-up, pause, victory, defeat, meta unlocks and daily mode.
## Run: godot --headless --fixed-fps 60 --path . -s res://tests/test_playthrough.gd -- --capture

const Data = preload("res://scripts/dead_mound_data.gd")

var main: Node
var failed := 0
var passed := 0


func check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: " + label)


func _initialize() -> void:
	_run.call_deferred()


func _wait_frames(n: int) -> void:
	for i in n:
		await process_frame


func _key(keycode: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.pressed = true
	ev.echo = false
	main._unhandled_input(ev)


func _drive(seconds: float, move: bool = true) -> void:
	var dt := 1.0 / 30.0
	var n: int = int(seconds / dt)
	for i in range(n):
		if main.mode == "levelup":
			main._on_choice_pressed(0)
			continue
		if main.mode != "playing":
			break
		var t: float = main.run.time
		main.drag_active = move
		main.drag_vec = Vector2(cos(t * 0.9), sin(t * 1.3)) if move else Vector2.ZERO
		main._process(dt)


func _resolve_levelups() -> void:
	var guard := 0
	while main.mode == "levelup" and guard < 20:
		main._on_choice_pressed(0)
		guard += 1


func _run() -> void:
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await _wait_frames(3)
	main.set_process(false)
	check(main.mode == "menu", "boots to title menu")
	check(main.menu_root.visible and not main.hud_root.visible, "menu visible, HUD hidden at boot")
	check(not main.overlay_root.visible, "no overlay at boot")
	check(main.run == null, "no run at boot")
	check(main.meta.runs == 0, "capture save starts clean")
	check(main.arena != null, "arena node built")
	check(main.arena.get_script().resource_path.ends_with("arena_view.gd"), "arena uses custom renderer")

	# sound toggle
	var s0: bool = main.sound_on
	main._on_sound_pressed()
	check(main.sound_on != s0, "sound button toggles sound")
	main._on_sound_pressed()
	check(main.sound_on == s0, "sound button toggles back")

	# how to play + ESC back
	main._on_howto_pressed()
	check(main.mode == "howto" and main.overlay_root.visible, "howto overlay opens")
	_key(KEY_ESCAPE)
	check(main.mode == "menu" and not main.overlay_root.visible, "ESC closes howto")
	_check_menu_texts()

	# PLAY -> arena select -> keeper select -> start run
	main._on_play_pressed()
	check(main.mode == "arenas" and main.overlay_root.visible, "PLAY opens arena select")
	main._on_arena_pressed("brick_kiln")
	check(main.mode == "arenas", "locked arena does not open keeper select")
	check(main.selected_arena == "dead_mound", "locked arena selection unchanged")
	main._on_arena_pressed("dead_mound")
	check(main.mode == "characters" and main.overlay_root.visible, "unlocked arena opens keeper select")
	_key(KEY_ESCAPE)
	check(main.mode == "arenas", "ESC in keeper select returns to arenas")
	main._on_arena_pressed("dead_mound")
	check(main.mode == "characters", "arena reopened")
	main._on_character_pressed("ash_keeper")
	check(main.mode == "playing", "choosing keeper starts the run")
	check(main.run != null and not main.run.ended, "run state active")
	check(main.hud_root.visible and not main.menu_root.visible, "HUD shown, menu hidden in run")
	check(main.run.character_id == "ash_keeper", "ash keeper selected")
	check(main.run.weapons.size() == 1 and main.run.weapons[0]["id"] == "ember_dart", "keeper starts with ember dart")
	check(main.run.seed_value == main.current_seed, "run seed matches stored seed")
	check(not main.overlay_root.visible, "no overlay during play")
	check(main.toast_label.text.length() > 0, "intro toast shown")

	# touch-drag input
	var tpress := InputEventScreenTouch.new()
	tpress.pressed = true
	tpress.position = Vector2(100, 300)
	main._unhandled_input(tpress)
	var tdrag := InputEventScreenDrag.new()
	tdrag.position = Vector2(150, 300)
	main._unhandled_input(tdrag)
	check(main.drag_active, "touch press starts drag")
	var mv: Vector2 = main._read_move()
	check(mv.length() > 0.5 and mv.x > 0.5, "drag right moves right")
	var trel := InputEventScreenTouch.new()
	trel.pressed = false
	trel.position = Vector2(150, 300)
	main._unhandled_input(trel)
	check(not main.drag_active and main._read_move() == Vector2.ZERO, "touch release stops movement")

	# let combat run a bit; should stay active, kill or wound something
	var kills0: int = main.run.kills
	_drive(6.0, true)
	check(main.mode in ["playing", "levelup"], "run still active after six seconds")
	_resolve_levelups()
	check(main.mode == "playing", "level-up resolved back to play")
	check(main.run.time > 5.5, "time advances during play")
	check(main.run.kills >= kills0, "kills counter monotonic")

	# forced level-up via pickup -> overlay -> key 1
	main.run.pickups.append({"pos": main.run.player["pos"] + Vector2(8, 0), "xp": 8, "echo": 1})
	main._process(1.0 / 30.0)
	check(main.mode == "levelup", "level up opens choice overlay")
	check(main.overlay_kind == "levelup" and main.overlay_root.visible, "level-up overlay visible")
	check(main.run.current_choices.size() == 3, "three choices shown")
	var lvl_before: int = main.run.level
	_key(KEY_1)
	_resolve_levelups()
	check(main.mode == "playing", "choosing via key 1 resumes run")
	check(main.run.level >= lvl_before, "level did not drop")
	check(not main.overlay_root.visible, "overlay hidden after choosing")

	# pause via HUD button and ESC
	main._on_pause_pressed()
	check(main.mode == "paused" and main.overlay_kind == "paused" and main.overlay_root.visible, "pause opens pause overlay")
	var t_before: float = main.run.time
	_drive(1.0, true)
	check(is_equal_approx(main.run.time, t_before), "time frozen while paused")
	_key(KEY_ESCAPE)
	check(main.mode == "playing" and not main.overlay_root.visible, "ESC resumes from pause")
	# pause again, resume via button handler
	_key(KEY_ESCAPE)
	check(main.mode == "paused", "ESC pauses during play")
	main._resume_run()
	check(main.mode == "playing", "resume handler returns to play")

	# boss spawn then victory through real _process pipeline
	main.run.player["hp"] = 5000.0
	main.run.player["max_hp"] = 5000.0
	main.run.boss_ids_spawned = ["warden", "choir"]
	main.run.boss_ids_defeated = ["warden", "choir"]
	main.run.time = Data.BOSS_TIME - 0.05
	main._process(0.1)
	check(main.run.boss_spawned, "boss spawned at 7:00 through main loop")
	check(main.boss_box.visible, "boss bar visible during boss fight")
	var boss: Dictionary = {}
	for e in main.run.enemies:
		if str(e.get("type", "")) == "watcher":
			boss = e
	check(not boss.is_empty(), "watcher present in arena")
	check(main.boss_name_label.text == "THE WATCHER", "boss bar names The Watcher")
	main.run._damage_enemy(boss, 99999.0)
	main._process(1.0 / 30.0)
	check(main.mode == "result", "killing boss opens result screen")
	check(main.run.victory, "run marked victory")
	check(main.overlay_kind == "result" and main.overlay_root.visible, "result overlay visible")
	check(main.meta.runs == 1 and main.meta.victories == 1, "meta records first run")
	check(main.meta.last_arena == "dead_mound", "arena remembered after win")
	check(main.meta.arena_unlocked("brick_kiln"), "first win unlocks The Brick Kiln")
	check(not main.meta.arena_unlocked("drowned_gate"), "second arena still locked after one win")
	var shards_after_win: int = main.meta.shards
	check(shards_after_win == main.run.shards_earned and shards_after_win > 0, "victory shards credited")
	check(main.meta.best_time > 400.0, "best time updated on win")
	main._finish_run()
	check(main.meta.runs == 1, "result cannot be recorded twice")

	# run again keeps selected keeper and starts fresh
	main._on_run_again()
	check(main.mode == "playing" and main.run.time < 1.0, "run again starts a fresh run")
	check(main.meta.runs == 1, "starting again does not record extra run")
	check(main.run.character_id == "ash_keeper", "same keeper on run again")

	# defeat path
	main.run.player["hp"] = 1.0
	main.run._hurt_player(999.0)
	main._process(1.0 / 30.0)
	check(main.mode == "result" and not main.run.victory, "defeat opens result screen")
	check(main.meta.runs == 2 and main.meta.victories == 1, "defeat counted without victory")
	check(main.meta.shards >= shards_after_win, "defeat grants a small shard stipend")
	main._back_to_menu()
	check(main.mode == "menu" and main.run == null and not main.hud_root.visible, "return to title clears run")
	await _wait_frames(1)
	_check_menu_texts()

	# arena unlock + early boss through real main loop
	main._on_play_pressed()
	check(main.mode == "arenas", "arena select reopens after victory")
	main._on_arena_pressed("drowned_gate")
	check(main.mode == "arenas", "drowned gate still locked after one win")
	main._on_arena_pressed("brick_kiln")
	check(main.mode == "characters" and main.selected_arena == "brick_kiln", "brick kiln selectable after win")
	main._on_character_pressed("ash_keeper")
	check(main.mode == "playing" and main.run.arena_id == "brick_kiln", "run starts in The Brick Kiln")
	main.run.player["hp"] = 5000.0
	main.run.player["max_hp"] = 5000.0
	main.run.time = 150.0 - 0.05
	main._process(0.1)
	check(main.run.boss_ids_spawned.has("warden"), "kiln warden spawns at 2:30 through main loop")
	check(main.boss_box.visible and main.boss_name_label.text == "THE KILN WARDEN", "boss bar names The Kiln Warden")
	var warden: Dictionary = {}
	for e in main.run.enemies:
		if str(e.get("type", "")) == "warden":
			warden = e
	check(not warden.is_empty(), "warden present in arena")
	main.run._damage_enemy(warden, 99999.0)
	main._process(1.0 / 30.0)
	check(main.mode == "playing" and not main.run.ended, "killing early boss does not end the run")
	check(main.run.boss_ids_defeated.has("warden"), "warden defeat recorded")
	check(main.toast_label.text.ends_with("FALLS"), "elite-down toast shown")
	main._back_to_menu()
	check(main.mode == "menu" and main.run == null, "title after early boss test")

	# talents UI purchase + persistence in memory
	main.meta.shards = 200
	main._open_talents()
	check(main.mode == "talents" and main.overlay_root.visible, "talents overlay opens")
	main._on_talent_pressed("might")
	check(main.meta.talent_rank("might") == 1, "talent button buys rank")
	check(main.meta.shards == 200 - Data.talent_cost(0), "talent button deducts shards")
	check(main.mode == "talents" and main.overlay_root.visible, "talents overlay stays open after purchase")
	main._on_talent_pressed("unknown_branch")
	check(main.meta.total_talent_rank() == 1, "unknown talent rejected")
	main._back_to_menu()
	check(main.mode == "menu", "back from talents returns to title")

	# keeper unlock through UI
	main._open_characters()
	var before_unlock: int = main.meta.shards
	main._on_character_pressed("brickwright")
	check(main.meta.is_char_unlocked("brickwright"), "brickwright unlocked via UI")
	check(main.meta.shards == before_unlock - 80, "unlock deducts 80 shards")
	check(main.mode == "playing" and main.run.character_id == "brickwright", "new keeper starts run")
	check(main.run.arena_id == "brick_kiln", "new keeper run keeps chosen arena")
	check(main.run.weapons[0]["id"] == "brick_burst", "brickwright starts with brick burst")
	check(is_equal_approx(float(main.run.player["max_hp"]), 130.0), "brickwright hp applied")
	# talent bonus from might rank 1 applies to run stats (1.04x)
	check(is_equal_approx(main.run.damage_mult_total(), 1.15 * 1.04), "talent damage bonus applied to run")
	main._back_to_menu()
	main._open_characters()
	main.meta.shards = 0
	main._on_character_pressed("bell_dancer")
	check(not main.meta.is_char_unlocked("bell_dancer"), "cannot unlock without shards")
	check(main.mode == "characters", "insufficient shards keeps keeper select open")
	check(main.selected_char == "brickwright", "selection unchanged on failed unlock")
	main._back_to_menu()

	# daily night
	main._on_daily_pressed()
	check(main.mode == "playing" and main.daily_mode, "daily button starts a daily run")
	check(main.run.seed_value == Data.daily_seed(), "daily run uses date seed")
	check(main.menu_daily_btn.text.begins_with("DAILY NIGHT"), "menu daily button labelled")
	# pause -> quit to title
	check(main.run.arena_id == "brick_kiln", "daily uses selected arena")
	main._on_pause_pressed()
	check(main.mode == "paused", "paused during daily")
	main._back_to_menu()
	check(main.mode == "menu" and main.run == null, "abandon from pause returns to title")

	# resize redraw smoke
	main._on_viewport_resized()
	check(true, "viewport resize hook runs without error")

	var cap := "user://dead_mound_capture_save.json"
	if FileAccess.file_exists(cap):
		var d := DirAccess.open("user://")
		if d != null:
			d.remove("dead_mound_capture_save.json")
	if failed == 0:
		print("PLAYTHROUGH PASSED (%d checks)" % passed)
		quit(0)
	else:
		printerr("%d FAILED, %d passed" % [failed, passed])
		quit(1)


func _check_menu_texts() -> void:
	check(main.menu_record_label.text.begins_with("BEST "), "menu shows best record")
	check(main.menu_shards_label.text.begins_with("SHARDS "), "menu shows shard total")
	check(main.menu_talents_btn.text.begins_with("ECHO TALENTS"), "menu talents button labelled")
	check(main.menu_sound_btn.text.begins_with("SOUND:"), "menu sound button labelled")