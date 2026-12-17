extends SceneTree
## Deterministic screenshot lane for README / store-material checks.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 -s res://scripts/capture_shots.gd -- --capture
## Writes PNGs to $DEADMOUND_SHOT_DIR or res://shots/.

var main: Node
var out_dir := ""


func _initialize() -> void:
	out_dir = OS.get_environment("DEADMOUND_SHOT_DIR")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("res://shots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	_capture.call_deferred()


func _snap(file_name: String) -> void:
	if main != null and main.run != null:
		main._refresh_hud(true)
		if main.arena != null:
			main.arena.queue_redraw()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var path := out_dir.path_join(file_name)
	var err := img.save_png(path)
	print("SHOT ", path, " ", img.get_size(), " err=", err)


func _sim(seconds: float, move_mode: String = "circle", auto_choice: bool = true) -> void:
	var dt := 1.0 / 30.0
	var steps: int = int(seconds / dt)
	for i in range(steps):
		if main.run == null or main.run.ended:
			break
		var t: float = main.run.time
		var mv := Vector2.ZERO
		if move_mode == "circle":
			mv = Vector2(cos(t * 0.9), sin(t * 1.3))
		elif move_mode == "drift":
			mv = Vector2(cos(t * 0.45), sin(t * 0.6)) * 0.6
		main.run.step(dt, mv)
		if auto_choice and main.run.pending_levels > 0:
			main.run.ensure_choices()
			if not main.run.current_choices.is_empty():
				main.run.apply_choice(0)
	if main.run != null:
		main.run.events.clear()


func _force_build() -> void:
	var r = main.run
	r.weapons = [
		{"id": "sun_lance", "level": 1, "timer": 0.0, "orbit_angle": 0.0, "orbs": [], "evolved": true},
		{"id": "ash_halo", "level": 1, "timer": 0.0, "orbit_angle": 0.4, "orbs": [], "evolved": true},
		{"id": "kiln_quake", "level": 1, "timer": 0.6, "orbit_angle": 0.0, "orbs": [], "evolved": true},
		{"id": "cinder_crown", "level": 1, "timer": 0.15, "orbit_angle": 0.0, "orbs": [], "evolved": true},
	]
	r.passives = {"heat": 2, "ash": 2, "stride": 2, "vitality": 1}
	r.player["max_hp"] = 118.0
	r.player["hp"] = 74.0
	r.level = 12


func _capture() -> void:
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await create_timer(0.6).timeout
	# slow the ambience slightly for a stable menu shot
	await _snap("01-menu.png")

	# ---- 02: early run
	main.set_process(false)
	main.debug_start_run(20261217, "ash_keeper")
	_sim(26.0, "circle")
	main._show_toast("THE NIGHT BEGINS", 0.2)
	main.toast_label.modulate.a = 0.0
	await _snap("02-early-run.png")

	# ---- 03: level-up choice overlay
	main.run.pending_levels = 1
	main.run.current_choices = []
	main.run.ensure_choices()
	main.mode = "levelup"
	main._open_levelup()
	await _snap("03-level-up.png")

	# close overlay and continue
	main.mode = "playing"
	main.overlay_root.visible = false
	main.run.pending_levels = 0
	main.run.current_choices = []

	# ---- 04: evolved build vs the Watcher
	_force_build()
	main.run.time = 420.2
	main.run.spawn_timer = 5.0
	if not main.run.boss_spawned:
		main.run.boss_spawned = true
		main.run._spawn_enemy("watcher", (main.run.player["pos"] as Vector2) + Vector2(20, -120))
	for i in range(10):
		var ang: float = TAU * float(i) / 10.0
		main.run._spawn_enemy("shade" if i % 3 else "brute", (main.run.player["pos"] as Vector2) + Vector2(cos(ang), sin(ang)) * (90.0 + (i % 3) * 22.0))
	_sim(2.2, "drift", false)
	main.toast_label.modulate.a = 0.0
	await _snap("04-watcher.png")

	# ---- 05: echo tide wipe
	main.run.echo_meter = 39
	main.run.pickups.append({"pos": (main.run.player["pos"] as Vector2) + Vector2(10, 0), "xp": 1, "echo": 1})
	_sim(0.22, "drift", false)
	main.toast_label.text = "ECHO TIDE"
	main.toast_label.modulate.a = 1.0
	if main.toast_tween != null and main.toast_tween.is_valid():
		main.toast_tween.kill()
	await _snap("05-echo-tide.png")

	# ---- 06: victory result overlay
	main.run.kills = max(main.run.kills, 214)
	main.run.echo_clears = max(main.run.echo_clears, 3)
	main.run._end_run(true)
	main._finish_run()
	await _snap("06-victory.png")

	# ---- 07: talents overlay with some ranks
	main._back_to_menu()
	main.meta.shards = 186
	for br in ["might", "might", "haste", "reach", "vigor", "fortune"]:
		main.meta.buy_talent(br)
	main.meta.shards = 186
	main._refresh_menu()
	main._open_talents()
	await _snap("07-talents.png")

	# ---- 08: keepers overlay
	main.meta.unlock_character("brickwright")
	main.meta.shards = 132
	main.selected_char = "brickwright"
	main.meta.last_character = "brickwright"
	main._open_characters()
	await _snap("08-keepers.png")

	# ---- 09: how to play
	main._back_to_menu()
	main._open_howto()
	await _snap("09-how-to.png")

	var cap := "user://dead_mound_capture_save.json"
	if FileAccess.file_exists(cap):
		var d := DirAccess.open("user://")
		if d != null:
			d.remove("dead_mound_capture_save.json")
	print("CAPTURE DONE")
	quit(0)