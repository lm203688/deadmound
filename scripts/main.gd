extends Node2D
## The Hidden Ones: Dead Mound - main scene assembled in code.
## Rules live in run_state.gd (pure + deterministic); this file is presentation,
## input, meta UI and the run loop.

const Data = preload("res://scripts/dead_mound_data.gd")
const RunScript = preload("res://scripts/run_state.gd")
const MetaScript = preload("res://scripts/meta_state.gd")
const ArenaView = preload("res://scripts/arena_view.gd")

const C_INK := Color("0a080c")
const C_PANEL := Color("151017")
const C_PANEL_HI := Color("1e1620")
const C_EMBER := Color("ff8a3d")
const C_EMBER_HOT := Color("ffc06a")
const C_CREAM := Color("f2e6cf")
const C_MUTED := Color("a3948a")
const C_TEAL := Color("74d6c4")
const C_DANGER := Color("e2483d")
const C_BORDER := Color("5b4038")
const C_DIM := Color(0.03, 0.022, 0.034, 0.80)

var meta
var run = null
var mode := "menu"
var overlay_kind := ""
var selected_char := "ash_keeper"
var selected_arena := "dead_mound"
var daily_mode := false
var current_seed := 0
var result_recorded := false
var capture_mode := false
var sound_on := true
var endless_mode := false
var reduce_motion := false
var high_contrast := false
var large_hud := false
var haptics_on := true
var shake := 0.0
var hitstop := 0.0
var anim_time := 0.0
var hint_timer := 0.0
var last_move_dir := Vector2.ZERO

var arena: Node2D
var ui_layer: CanvasLayer
var hud_root: Control
var menu_root: Control
var overlay_root: Control

var hp_bg: ColorRect
var hp_fill: ColorRect
var hp_text: Label
var echo_bg: ColorRect
var echo_fill: ColorRect
var echo_text: Label
var timer_label: Label
var level_label: Label
var kills_label: Label
var weapons_label: Label
var passives_label: Label
var pause_btn: Button
var boss_box: Control
var boss_fill: ColorRect
var boss_name_label: Label
var toast_label: Label
var hint_label: Label
var menu_daily_btn: Button
var menu_talents_btn: Button
var menu_sound_btn: Button
var menu_settings_btn: Button
var menu_endless_btn: Button
var menu_record_label: Label
var menu_shards_label: Label
var toast_tween: Tween

var drag_active := false
var drag_start := Vector2.ZERO
var drag_vec := Vector2.ZERO

var sfx_players: Dictionary = {}
var music_player: AudioStreamPlayer
var heat_layer: CanvasLayer
var heat_rect: ColorRect
var heat_mat: ShaderMaterial
var heat_intensity := 0.0


func _ready() -> void:
	meta = MetaScript.new()
	capture_mode = OS.get_cmdline_user_args().has("--capture")
	if capture_mode:
		meta.save_path = "user://dead_mound_capture_save.json"
		meta.reset()
	else:
		meta.load_save()
	selected_char = meta.last_character if meta.is_char_unlocked(meta.last_character) else "ash_keeper"
	selected_arena = meta.last_arena if meta.arena_unlocked(meta.last_arena) else "dead_mound"
	sound_on = meta.get_setting("sound_on")
	reduce_motion = meta.get_setting("reduce_motion")
	high_contrast = meta.get_setting("high_contrast")
	large_hud = meta.get_setting("large_hud")
	haptics_on = meta.get_setting("haptics")
	AudioServer.set_bus_mute(0, not sound_on)
	_setup_audio()
	arena = ArenaView.new()
	arena.main = self
	add_child(arena)
	_build_heat_haze()
	_build_ui_layer()
	_apply_settings()
	_refresh_menu()
	_back_to_menu()
	if not capture_mode and not meta.seen_onboarding:
		_open_onboarding()
	if not get_viewport().size_changed.is_connected(_on_viewport_resized):
		get_viewport().size_changed.connect(_on_viewport_resized)
	set_process(true)


func _on_viewport_resized() -> void:
	if arena != null:
		arena.queue_redraw()


# ---------------------------------------------------------------- ui helpers

func _sb(bg: Color, border: Color, bw: int = 1, radius: int = 8, pad: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.border_width_left = bw
	s.border_width_right = bw
	s.border_width_top = bw
	s.border_width_bottom = bw
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	return s


func _make_label(text: String, fsize: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _style_button(b: Button, fsize: int = 12, accent: bool = false) -> void:
	var border := C_EMBER if accent else C_BORDER
	var bg := Color("2b1c18") if accent else C_PANEL_HI
	b.add_theme_font_size_override("font_size", fsize)
	b.add_theme_color_override("font_color", C_EMBER_HOT if accent else C_CREAM)
	b.add_theme_color_override("font_hover_color", Color("ffffff"))
	b.add_theme_color_override("font_pressed_color", C_EMBER_HOT)
	b.add_theme_color_override("font_focus_color", C_CREAM)
	b.add_theme_color_override("font_disabled_color", Color("6a5a54"))
	b.add_theme_stylebox_override("normal", _sb(bg, border, 1, 8, 10))
	b.add_theme_stylebox_override("hover", _sb(Color("3a251d") if accent else Color("2a1e26"), C_EMBER, 1, 8, 10))
	b.add_theme_stylebox_override("pressed", _sb(Color("1b1114"), C_EMBER_HOT, 2, 8, 10))
	b.add_theme_stylebox_override("disabled", _sb(Color("181218"), Color("2c2328"), 1, 8, 10))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _full_rect(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _make_root() -> Control:
	var r := Control.new()
	r.anchor_left = 0.0
	r.anchor_top = 0.0
	r.anchor_right = 1.0
	r.anchor_bottom = 1.0
	r.offset_left = 0.0
	r.offset_top = 0.0
	r.offset_right = 0.0
	r.offset_bottom = 0.0
	return r


func _top_left_ctrl(c: Control, x: float, y: float, w: float, h: float) -> void:
	c.anchor_left = 0.0
	c.anchor_top = 0.0
	c.anchor_right = 0.0
	c.anchor_bottom = 0.0
	c.offset_left = x
	c.offset_top = y
	c.offset_right = x + w
	c.offset_bottom = y + h


func _top_center_ctrl(c: Control, y: float, w: float, h: float) -> void:
	c.anchor_left = 0.5
	c.anchor_right = 0.5
	c.anchor_top = 0.0
	c.anchor_bottom = 0.0
	c.offset_left = -w * 0.5
	c.offset_right = w * 0.5
	c.offset_top = y
	c.offset_bottom = y + h


func _top_right_ctrl(c: Control, y: float, w: float, h: float, margin_right: float = 10.0) -> void:
	c.anchor_left = 1.0
	c.anchor_right = 1.0
	c.anchor_top = 0.0
	c.anchor_bottom = 0.0
	c.offset_left = -w - margin_right
	c.offset_right = -margin_right
	c.offset_top = y
	c.offset_bottom = y + h


func _bottom_left_ctrl(c: Control, bottom_y: float, w: float, h: float) -> void:
	c.anchor_left = 0.0
	c.anchor_top = 1.0
	c.anchor_right = 0.0
	c.anchor_bottom = 1.0
	c.offset_left = 12.0
	c.offset_right = 12.0 + w
	c.offset_top = bottom_y - h
	c.offset_bottom = bottom_y


func _bottom_center_ctrl(c: Control, bottom_y: float, w: float, h: float) -> void:
	c.anchor_left = 0.5
	c.anchor_right = 0.5
	c.anchor_top = 1.0
	c.anchor_bottom = 1.0
	c.offset_left = -w * 0.5
	c.offset_right = w * 0.5
	c.offset_top = bottom_y - h
	c.offset_bottom = bottom_y


func _outline(l: Label, color: Color = Color(0.03, 0.02, 0.035, 0.95), size: int = 3) -> void:
	l.add_theme_color_override("font_outline_color", color)
	l.add_theme_constant_override("outline_size", size)


# ---------------------------------------------------------------- audio

func _setup_audio() -> void:
	for key in ["hit", "pickup", "levelup", "echo", "hurt", "boss", "victory"]:
		var path := "res://assets/audio/%s.wav" % key
		if ResourceLoader.exists(path):
			var pl := AudioStreamPlayer.new()
			pl.stream = load(path)
			pl.volume_db = -6.0
			add_child(pl)
			sfx_players[key] = pl
	var mpath := "res://assets/audio/music_night.wav"
	if ResourceLoader.exists(mpath):
		var st = load(mpath)
		if st is AudioStreamWAV:
			st.loop_mode = AudioStreamWAV.LOOP_FORWARD
			st.loop_begin = 0
			st.loop_end = int(st.get_length() * float(st.mix_rate))
		music_player = AudioStreamPlayer.new()
		music_player.stream = st
		music_player.volume_db = -13.0
		add_child(music_player)
		music_player.play()


func _build_heat_haze() -> void:
	heat_layer = CanvasLayer.new()
	heat_layer.layer = 1
	add_child(heat_layer)
	heat_rect = ColorRect.new()
	heat_rect.anchor_left = 0.0
	heat_rect.anchor_top = 0.0
	heat_rect.anchor_right = 1.0
	heat_rect.anchor_bottom = 1.0
	heat_rect.offset_left = 0.0
	heat_rect.offset_top = 0.0
	heat_rect.offset_right = 0.0
	heat_rect.offset_bottom = 0.0
	heat_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh_path := "res://assets/heat_haze.gdshader"
	if ResourceLoader.exists(sh_path):
		heat_mat = ShaderMaterial.new()
		heat_mat.shader = load(sh_path)
		heat_mat.set_shader_parameter("intensity", 0.0)
		heat_mat.set_shader_parameter("t", 0.0)
		heat_rect.material = heat_mat
	heat_rect.visible = false
	heat_layer.add_child(heat_rect)


func _setting_value(key: String) -> bool:
	match key:
		"reduce_motion":
			return reduce_motion
		"high_contrast":
			return high_contrast
		"large_hud":
			return large_hud
		"haptics":
			return haptics_on
		"sound_on":
			return sound_on
	return false


func _apply_settings() -> void:
	AudioServer.set_bus_mute(0, not sound_on)
	if hp_text == null:
		return
	var bump: int = 3 if large_hud else 0
	var specs: Array = [
		[hp_text, 9], [echo_text, 8], [timer_label, 24], [level_label, 9],
		[kills_label, 9], [boss_name_label, 10], [toast_label, 15],
		[passives_label, 9], [weapons_label, 9], [hint_label, 9],
	]
	for sp in specs:
		var l: Label = sp[0]
		if l != null:
			l.add_theme_font_size_override("font_size", int(sp[1]) + bump)
	if pause_btn != null:
		pause_btn.add_theme_font_size_override("font_size", 12 + bump)
	if arena != null:
		arena.queue_redraw()


func _vibrate(ms: int) -> void:
	if not haptics_on or reduce_motion:
		return
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


func _add_shake(amount: float) -> void:
	if reduce_motion:
		return
	shake = max(shake, amount)


func _sfx(key: String, pitch: float = 1.0, vol: float = 0.0) -> void:
	if not sound_on:
		return
	var pl: AudioStreamPlayer = sfx_players.get(key, null)
	if pl == null:
		return
	pl.pitch_scale = pitch
	pl.volume_db = -6.0 + vol
	pl.play()


# ---------------------------------------------------------------- build ui

func _build_ui_layer() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 2
	add_child(ui_layer)
	_build_hud()
	_build_menu()
	overlay_root = _make_root()
	overlay_root.visible = false
	overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(overlay_root)


func _build_hud() -> void:
	hud_root = _make_root()
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(hud_root)

	var top_bg := ColorRect.new()
	top_bg.anchor_left = 0.0
	top_bg.anchor_top = 0.0
	top_bg.anchor_right = 1.0
	top_bg.anchor_bottom = 0.0
	top_bg.offset_left = 0.0
	top_bg.offset_top = 0.0
	top_bg.offset_right = 0.0
	top_bg.offset_bottom = 74.0
	top_bg.color = Color(0.035, 0.028, 0.042, 0.80)
	top_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(top_bg)
	var top_line := ColorRect.new()
	top_line.anchor_left = 0.0
	top_line.anchor_top = 0.0
	top_line.anchor_right = 1.0
	top_line.anchor_bottom = 0.0
	top_line.offset_left = 0.0
	top_line.offset_top = 73.0
	top_line.offset_right = 0.0
	top_line.offset_bottom = 74.0
	top_line.color = Color(C_EMBER.r, C_EMBER.g, C_EMBER.b, 0.35)
	top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(top_line)

	hp_bg = ColorRect.new()
	hp_bg.color = Color("2c1b22")
	_top_left_ctrl(hp_bg, 12, 12, 124, 13)
	hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(hp_bg)
	hp_fill = ColorRect.new()
	hp_fill.color = C_EMBER
	hp_fill.position = Vector2.ZERO
	hp_fill.size = Vector2(124, 13)
	hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bg.add_child(hp_fill)
	var hp_gloss := ColorRect.new()
	hp_gloss.color = Color(1, 1, 1, 0.16)
	hp_gloss.position = Vector2(0, 0)
	hp_gloss.size = Vector2(124, 4)
	hp_gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_fill.add_child(hp_gloss)

	hp_text = _make_label("HP 100 / 100", 9, C_CREAM)
	_outline(hp_text, Color(0.03, 0.02, 0.035, 0.9), 2)
	_top_left_ctrl(hp_text, 12, 27, 180, 14)
	hud_root.add_child(hp_text)

	echo_bg = ColorRect.new()
	echo_bg.color = Color("12282b")
	_top_left_ctrl(echo_bg, 12, 47, 124, 8)
	echo_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(echo_bg)
	echo_fill = ColorRect.new()
	echo_fill.color = C_TEAL
	echo_fill.position = Vector2.ZERO
	echo_fill.size = Vector2(0, 8)
	echo_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	echo_bg.add_child(echo_fill)
	echo_text = _make_label("ECHO 0 / 40", 8, C_TEAL)
	_top_left_ctrl(echo_text, 12, 56, 220, 12)
	hud_root.add_child(echo_text)

	timer_label = _make_label("00:00", 24, C_CREAM)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(timer_label, Color(0.03, 0.02, 0.035, 0.95), 4)
	_top_center_ctrl(timer_label, 4, 120, 32)
	hud_root.add_child(timer_label)
	level_label = _make_label("LEVEL 1", 9, C_MUTED)
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(level_label, Color(0.03, 0.02, 0.035, 0.9), 2)
	_top_center_ctrl(level_label, 35, 140, 14)
	hud_root.add_child(level_label)

	kills_label = _make_label("KILLS 0", 9, C_MUTED)
	kills_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_top_right_ctrl(kills_label, 42, 100, 14, 10)
	hud_root.add_child(kills_label)

	pause_btn = Button.new()
	pause_btn.text = "II"
	pause_btn.focus_mode = Control.FOCUS_NONE
	_style_button(pause_btn, 12)
	_top_right_ctrl(pause_btn, 8, 38, 32, 8)
	pause_btn.pressed.connect(_on_pause_pressed)
	hud_root.add_child(pause_btn)

	boss_box = Control.new()
	_top_center_ctrl(boss_box, 78, 240, 26)
	boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(boss_box)
	boss_name_label = _make_label("THE WATCHER", 10, C_EMBER_HOT)
	boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(boss_name_label, Color(0.03, 0.02, 0.035, 0.95), 3)
	boss_name_label.position = Vector2(0, 0)
	boss_name_label.size = Vector2(240, 14)
	boss_box.add_child(boss_name_label)
	var boss_bg := ColorRect.new()
	boss_bg.color = Color("2a1218")
	boss_bg.position = Vector2(0, 17)
	boss_bg.size = Vector2(240, 7)
	boss_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_box.add_child(boss_bg)
	boss_fill = ColorRect.new()
	boss_fill.color = C_DANGER
	boss_fill.position = Vector2.ZERO
	boss_fill.size = Vector2(240, 7)
	boss_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_bg.add_child(boss_fill)
	boss_box.visible = false

	toast_label = _make_label("", 15, C_EMBER_HOT)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_outline(toast_label, Color(0.03, 0.02, 0.035, 0.98), 5)
	_top_center_ctrl(toast_label, 112, 320, 44)
	toast_label.modulate.a = 0.0
	hud_root.add_child(toast_label)

	passives_label = _make_label("", 9, C_TEAL)
	_outline(passives_label, Color(0.03, 0.02, 0.035, 0.92), 3)
	_bottom_left_ctrl(passives_label, -68, 260, 16)
	hud_root.add_child(passives_label)
	weapons_label = _make_label("", 9, C_CREAM)
	_outline(weapons_label, Color(0.03, 0.02, 0.035, 0.92), 3)
	_bottom_left_ctrl(weapons_label, -46, 300, 36)
	weapons_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	hud_root.add_child(weapons_label)

	hint_label = _make_label("Drag to move  ·  Survive until 08:00", 9, Color(0.86, 0.8, 0.74, 0.8))
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(hint_label, Color(0.03, 0.02, 0.035, 0.9), 3)
	_bottom_center_ctrl(hint_label, -16, 280, 14)
	hud_root.add_child(hint_label)


func _build_menu() -> void:
	menu_root = _make_root()
	menu_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(menu_root)

	var vbox := VBoxContainer.new()
	vbox.anchor_left = 0.5
	vbox.anchor_right = 0.5
	vbox.anchor_top = 0.5
	vbox.anchor_bottom = 0.5
	vbox.offset_left = -158.0
	vbox.offset_right = 158.0
	vbox.offset_top = -264.0
	vbox.offset_bottom = 264.0
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 8)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(vbox)

	var kicker := _make_label("T H E   H I D D E N   O N E S", 11, C_EMBER)
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(kicker, Color(0.03, 0.02, 0.03, 0.8), 2)
	vbox.add_child(kicker)

	var title := _make_label("DEAD MOUND", 46, C_CREAM)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(title, Color(0.10, 0.05, 0.05, 0.98), 8)
	title.add_theme_color_override("font_shadow_color", Color(1.0, 0.42, 0.16, 0.35))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 4)
	vbox.add_child(title)

	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(76, 2)
	div.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	div.color = C_EMBER
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(div)

	var subtitle := _make_label("Outlast the night beneath the mound.", 11, C_MUTED)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(subtitle, Color(0.03, 0.02, 0.03, 0.8), 2)
	vbox.add_child(subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(1, 10)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(spacer)

	var play_btn := Button.new()
	play_btn.text = "PLAY"
	play_btn.custom_minimum_size = Vector2(0, 54)
	play_btn.focus_mode = Control.FOCUS_NONE
	_style_button(play_btn, 21, true)
	play_btn.pressed.connect(_on_play_pressed)
	vbox.add_child(play_btn)

	var date_text: String = Time.get_date_string_from_system(false)
	menu_daily_btn = Button.new()
	menu_daily_btn.text = "DAILY NIGHT  ·  " + date_text
	menu_daily_btn.custom_minimum_size = Vector2(0, 44)
	menu_daily_btn.focus_mode = Control.FOCUS_NONE
	_style_button(menu_daily_btn, 13)
	menu_daily_btn.pressed.connect(_on_daily_pressed)
	vbox.add_child(menu_daily_btn)

	menu_talents_btn = Button.new()
	menu_talents_btn.text = "ECHO TALENTS  ·  0 SHARDS"
	menu_talents_btn.custom_minimum_size = Vector2(0, 44)
	menu_talents_btn.focus_mode = Control.FOCUS_NONE
	_style_button(menu_talents_btn, 13)
	menu_talents_btn.pressed.connect(_on_talents_pressed)
	vbox.add_child(menu_talents_btn)

	menu_endless_btn = Button.new()
	menu_endless_btn.text = "ENDLESS NIGHT  ·  WIN ONCE TO UNLOCK"
	menu_endless_btn.custom_minimum_size = Vector2(0, 40)
	menu_endless_btn.focus_mode = Control.FOCUS_NONE
	_style_button(menu_endless_btn, 11)
	menu_endless_btn.pressed.connect(_on_endless_pressed)
	vbox.add_child(menu_endless_btn)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(row)
	var howto_btn := Button.new()
	howto_btn.text = "HOW TO PLAY"
	howto_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	howto_btn.custom_minimum_size = Vector2(0, 38)
	howto_btn.focus_mode = Control.FOCUS_NONE
	_style_button(howto_btn, 9)
	howto_btn.pressed.connect(_on_howto_pressed)
	row.add_child(howto_btn)
	menu_settings_btn = Button.new()
	menu_settings_btn.text = "SETTINGS"
	menu_settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_settings_btn.custom_minimum_size = Vector2(0, 38)
	menu_settings_btn.focus_mode = Control.FOCUS_NONE
	_style_button(menu_settings_btn, 9)
	menu_settings_btn.pressed.connect(_on_settings_pressed)
	row.add_child(menu_settings_btn)
	menu_sound_btn = Button.new()
	menu_sound_btn.text = "SOUND: ON"
	menu_sound_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_sound_btn.custom_minimum_size = Vector2(0, 38)
	menu_sound_btn.focus_mode = Control.FOCUS_NONE
	_style_button(menu_sound_btn, 9)
	menu_sound_btn.pressed.connect(_on_sound_pressed)
	row.add_child(menu_sound_btn)

	menu_record_label = _make_label("BEST 00:00  ·  VICTORIES 0 / 0 RUNS", 9, C_MUTED)
	menu_record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(menu_record_label, Color(0.03, 0.02, 0.03, 0.8), 2)
	vbox.add_child(menu_record_label)

	menu_shards_label = _make_label("SHARDS 0  ·  TALENT RANK 0 / 60", 9, C_EMBER_HOT)
	menu_shards_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(menu_shards_label, Color(0.03, 0.02, 0.03, 0.8), 2)
	vbox.add_child(menu_shards_label)

	var footer := _make_label("v1.0  ·  Offline  ·  No ads  ·  No accounts", 8, Color(0.64, 0.58, 0.54, 0.64))
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(footer)


func _refresh_menu() -> void:
	if menu_record_label == null:
		return
	var best_min: int = int(meta.best_time) / 60
	var best_sec: int = int(meta.best_time) % 60
	menu_record_label.text = "BEST %02d:%02d  ·  VICTORIES %d / %d RUNS" % [best_min, best_sec, meta.victories, meta.runs]
	menu_shards_label.text = "SHARDS %d  ·  TALENT RANK %d / 60" % [meta.shards, meta.total_talent_rank()]
	menu_talents_btn.text = "ECHO TALENTS  ·  %d SHARDS" % meta.shards
	menu_sound_btn.text = "SOUND: ON" if sound_on else "SOUND: OFF"
	menu_endless_btn.text = ("ENDLESS NIGHT  ·  BEST DEPTH %d" % meta.best_depth) if meta.endless_unlocked() else "ENDLESS NIGHT  ·  WIN ONCE TO UNLOCK"
	var date_text: String = Time.get_date_string_from_system(false)
	menu_daily_btn.text = "DAILY NIGHT  ·  " + date_text


# ---------------------------------------------------------------- flow

func _back_to_menu() -> void:
	mode = "menu"
	overlay_kind = ""
	run = null
	result_recorded = false
	drag_active = false
	drag_vec = Vector2.ZERO
	last_move_dir = Vector2.ZERO
	endless_mode = false
	shake = 0.0
	hitstop = 0.0
	overlay_root.visible = false
	hud_root.visible = false
	menu_root.visible = true
	_refresh_menu()
	if arena != null:
		arena.queue_redraw()


func _start_run(seed_override: int = -1, force_daily: bool = false) -> void:
	daily_mode = force_daily
	if force_daily:
		current_seed = Data.daily_seed()
	elif seed_override >= 0:
		current_seed = seed_override
	else:
		current_seed = int(randi() & 0x7fffffff)
	if not meta.is_char_unlocked(selected_char):
		selected_char = "ash_keeper"
	if not meta.arena_unlocked(selected_arena):
		selected_arena = "dead_mound"
	run = RunScript.new()
	run.start_run(current_seed, selected_char, meta.bonuses(), selected_arena, endless_mode)
	shake = 0.0
	hitstop = 0.0
	mode = "playing"
	overlay_kind = ""
	result_recorded = false
	drag_active = false
	drag_vec = Vector2.ZERO
	last_move_dir = Vector2.ZERO
	hint_timer = 5.0
	overlay_root.visible = false
	menu_root.visible = false
	hud_root.visible = true
	hint_label.modulate.a = 1.0
	_refresh_hud(true)
	if force_daily:
		_show_toast("DAILY NIGHT  ·  " + Time.get_date_string_from_system(false), 2.2)
	elif endless_mode:
		_show_toast("ENDLESS NIGHT BEGINS", 2.0)
	else:
		_show_toast("THE NIGHT BEGINS", 1.8)
	_sfx("levelup", 0.8, -4.0)


func debug_start_run(run_seed: int, char_id: String = "ash_keeper", arena_id: String = "dead_mound", endless: bool = false) -> void:
	selected_char = char_id
	selected_arena = arena_id if Data.ARENAS.has(arena_id) else "dead_mound"
	endless_mode = endless
	if not meta.is_char_unlocked(selected_char):
		meta.unlocked_characters.append(selected_char)
	_start_run(run_seed, false)


func _on_play_pressed() -> void:
	endless_mode = false
	_open_arenas()


func _on_endless_pressed() -> void:
	if not meta.endless_unlocked():
		_sfx("hurt", 0.8, -6.0)
		_show_toast("WIN ONCE TO UNLOCK ENDLESS NIGHT", 1.8)
		return
	endless_mode = true
	_open_arenas()


func _on_daily_pressed() -> void:
	endless_mode = false
	selected_char = meta.last_character if meta.is_char_unlocked(meta.last_character) else "ash_keeper"
	_start_run(-1, true)


func _on_talents_pressed() -> void:
	_open_talents()


func _on_howto_pressed() -> void:
	_open_howto()


func _on_settings_pressed() -> void:
	_open_settings()


func _on_sound_pressed() -> void:
	sound_on = not sound_on
	meta.set_setting("sound_on", sound_on)
	_apply_settings()
	_refresh_menu()
	if mode == "settings":
		_open_settings()


func _toggle_setting(key: String) -> void:
	match key:
		"reduce_motion":
			reduce_motion = not reduce_motion
			meta.set_setting("reduce_motion", reduce_motion)
		"high_contrast":
			high_contrast = not high_contrast
			meta.set_setting("high_contrast", high_contrast)
		"large_hud":
			large_hud = not large_hud
			meta.set_setting("large_hud", large_hud)
		"haptics":
			haptics_on = not haptics_on
			meta.set_setting("haptics", haptics_on)
		"sound_on":
			sound_on = not sound_on
			meta.set_setting("sound_on", sound_on)
		_:
			return
	_apply_settings()
	_refresh_menu()
	_sfx("pickup", 1.0, -4.0)
	if mode == "settings":
		_open_settings()


func _on_pause_pressed() -> void:
	if mode == "playing":
		_open_pause()


func _open_pause() -> void:
	if run == null or run.ended:
		return
	mode = "paused"
	drag_active = false
	drag_vec = Vector2.ZERO
	var v := _show_overlay_base("PAUSED")
	var sub := _make_label("The night waits.", 10, C_MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var stats := _make_label(_run_summary_line(), 10, C_CREAM)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(stats)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(1, 8)
	v.add_child(spacer)
	var resume_btn := Button.new()
	resume_btn.text = "RESUME"
	resume_btn.custom_minimum_size = Vector2(0, 46)
	resume_btn.focus_mode = Control.FOCUS_NONE
	_style_button(resume_btn, 14, true)
	resume_btn.pressed.connect(_resume_run)
	v.add_child(resume_btn)
	if run.endless:
		var bank_btn := Button.new()
		bank_btn.text = "BANK SHARDS & END"
		bank_btn.custom_minimum_size = Vector2(0, 46)
		bank_btn.focus_mode = Control.FOCUS_NONE
		_style_button(bank_btn, 14, true)
		bank_btn.pressed.connect(_on_bank_endless)
		v.add_child(bank_btn)
	var restart_btn := Button.new()
	restart_btn.text = "RESTART RUN"
	restart_btn.custom_minimum_size = Vector2(0, 42)
	restart_btn.focus_mode = Control.FOCUS_NONE
	_style_button(restart_btn, 12)
	restart_btn.pressed.connect(func(): _start_run(current_seed if not daily_mode else -1, daily_mode))
	v.add_child(restart_btn)
	var quit_btn := Button.new()
	quit_btn.text = "ABANDON TO TITLE"
	quit_btn.custom_minimum_size = Vector2(0, 42)
	quit_btn.focus_mode = Control.FOCUS_NONE
	_style_button(quit_btn, 12)
	quit_btn.pressed.connect(_back_to_menu)
	v.add_child(quit_btn)


func _on_bank_endless() -> void:
	if run == null or not run.endless or run.ended:
		return
	run.bank_endless()
	_finish_run()


func _resume_run() -> void:
	if run == null or run.ended:
		return
	mode = "playing"
	overlay_kind = ""
	overlay_root.visible = false
	drag_active = false
	drag_vec = Vector2.ZERO


func _run_summary_line() -> String:
	if run == null:
		return ""
	return "TIME %s  ·  KILLS %d  ·  LEVEL %d  ·  ECHO TIDES %d" % [_fmt_time(run.time), run.kills, run.level, run.echo_clears]


func _fmt_time(t: float) -> String:
	var sec: int = int(floor(t))
	return "%02d:%02d" % [sec / 60, sec % 60]


func _open_levelup() -> void:
	if run == null:
		return
	mode = "levelup"
	drag_active = false
	drag_vec = Vector2.ZERO
	var v := _show_overlay_base("CHOOSE AN ECHO")
	var sub := _make_label("Level %d reached. Take one gift." % run.level, 10, C_MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var choices: Array = run.current_choices
	for i in range(choices.size()):
		var c: Dictionary = choices[i]
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 78)
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var kind: String = str(c["kind"])
		var accent: bool = kind in ["evolve", "new_weapon"]
		b.text = "[%d]  %s\n%s" % [i + 1, c["label"], c["desc"]]
		_style_button(b, 11, accent)
		b.pressed.connect(_on_choice_pressed.bind(i))
		v.add_child(b)
	var foot := _make_label("Tap a card, or press 1 · 2 · 3", 8, Color(0.64, 0.58, 0.54, 0.8))
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(foot)


func _on_choice_pressed(index: int) -> void:
	if run == null or mode != "levelup":
		return
	if index < 0 or index >= run.current_choices.size():
		return
	var kind: String = str(run.current_choices[index]["kind"])
	if run.apply_choice(index):
		if kind in ["evolve", "new_weapon"]:
			_sfx("echo", 1.1, -2.0)
		else:
			_sfx("pickup", 1.0, -4.0)
		if run.pending_levels > 0 and not run.current_choices.is_empty():
			_open_levelup()
		else:
			_resume_run()


func _finish_run() -> void:
	if run == null:
		return
	mode = "result"
	drag_active = false
	drag_vec = Vector2.ZERO
	shake = 0.0
	hitstop = 0.0
	if not result_recorded:
		result_recorded = true
		meta.record_run(run.victory, run.time, run.shards_earned, run.kills, selected_char, selected_arena, run.deep_layer)
		_refresh_menu()
		_sfx("victory" if run.victory else "hurt", 0.9, 0.0)
	_open_result()


func _open_result() -> void:
	var win: bool = run.victory
	var title_text := "VICTORY" if win else "THE NIGHT CLAIMS YOU"
	if run.endless:
		title_text = "DESCENT BANKED" if win else "THE DESCENT ENDS"
	var v := _show_overlay_base(title_text)
	var sub_text := "Dawn breaks over the Dead Mound. The Watcher is ash." if win else "The mound keeps what it takes. Rise again."
	if run.endless:
		sub_text = ("Shards banked at layer %d. The mound keeps the rest." % run.deep_layer) if win else ("Layer %d claimed. Shards are still paid for the fall." % run.deep_layer)
	var sub := _make_label(sub_text, 10, C_EMBER_HOT if win else C_MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sub)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(grid)
	var rows := [
		["TIME", _fmt_time(run.time)],
		["KILLS", str(run.kills)],
		["LEVEL", str(run.level)],
		["ECHO TIDES", str(run.echo_clears)],
		["SHARDS EARNED", "+%d" % run.shards_earned],
		["SHARDS TOTAL", str(meta.shards)],
	]
	if run.endless:
		rows.append(["DEEP LAYER", str(run.deep_layer)])
		rows.append(["BEST DEPTH", str(meta.best_depth)])
	for row in rows:
		var k := _make_label(str(row[0]), 10, C_MUTED)
		grid.add_child(k)
		var val := _make_label(str(row[1]), 10, C_CREAM)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(val)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(1, 6)
	v.add_child(spacer)
	var again := Button.new()
	again.text = "RUN AGAIN"
	again.custom_minimum_size = Vector2(0, 46)
	again.focus_mode = Control.FOCUS_NONE
	_style_button(again, 14, true)
	again.pressed.connect(_on_run_again)
	v.add_child(again)
	var title_btn := Button.new()
	title_btn.text = "RETURN TO TITLE"
	title_btn.custom_minimum_size = Vector2(0, 40)
	title_btn.focus_mode = Control.FOCUS_NONE
	_style_button(title_btn, 12)
	title_btn.pressed.connect(_back_to_menu)
	v.add_child(title_btn)


func _on_run_again() -> void:
	var ch: String = selected_char
	_start_run(-1, false)
	selected_char = ch


func _open_arenas() -> void:
	mode = "arenas"
	var v := _show_overlay_base("ENDLESS NIGHT  ·  CHOOSE ARENA" if endless_mode else "CHOOSE AN ARENA")
	var sub_text := "Win runs to descend deeper. Each arena hunts differently." if not endless_mode else "Beat the first night, then every felled Watcher deepens the mound. Death still pays shards."
	var sub := _make_label(sub_text, 9, C_MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sub)
	for aid in Data.ARENA_ORDER:
		var a: Dictionary = Data.arena_by_id(aid)
		var unlocked: bool = meta.arena_unlocked(aid)
		var mods: PackedStringArray = PackedStringArray()
		if float(a["enemy_speed"]) != 1.0:
			mods.append("SPEED x%.2f" % float(a["enemy_speed"]))
		if float(a["enemy_hp"]) != 1.0:
			mods.append("TOUGHNESS x%.2f" % float(a["enemy_hp"]))
		if float(a["enemy_damage"]) != 1.0:
			mods.append("DAMAGE x%.2f" % float(a["enemy_damage"]))
		if float(a["echo_mult"]) != 1.0:
			mods.append("ECHO x%.2f" % float(a["echo_mult"]))
		if float(a["shard_mult"]) != 1.0:
			mods.append("SHARDS x%.2f" % float(a["shard_mult"]))
		var mod_text: String = " · ".join(mods) if mods.size() > 0 else "A BALANCED NIGHT"
		var status := ""
		if unlocked:
			if endless_mode:
				status = "CURRENT  ·  TAP FOR ENDLESS" if aid == selected_arena else "TAP FOR ENDLESS"
			else:
				status = "CURRENT  ·  TAP TO DESCEND" if aid == selected_arena else "TAP TO DESCEND"
		else:
			status = "LOCKED  ·  WIN %d RUN%s TO UNLOCK" % [int(a["unlock_wins"]), "" if int(a["unlock_wins"]) == 1 else "S"]
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 84)
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.text = "%s\n%s\n%s\n%s" % [str(a["name"]).to_upper(), a["desc"], mod_text, status]
		_style_button(b, 9, unlocked and aid == selected_arena)
		b.pressed.connect(_on_arena_pressed.bind(aid))
		v.add_child(b)
	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size = Vector2(0, 36)
	back.focus_mode = Control.FOCUS_NONE
	_style_button(back, 11)
	back.pressed.connect(_back_to_menu)
	v.add_child(back)


func _on_arena_pressed(aid: String) -> void:
	if not Data.ARENAS.has(aid):
		return
	if meta.arena_unlocked(aid):
		selected_arena = aid
		_sfx("pickup", 0.9, -4.0)
		_open_characters()
	else:
		_sfx("hurt", 0.8, -6.0)
		_show_toast("LOCKED  ·  WIN %d RUN%s FIRST" % [int(Data.ARENAS[aid]["unlock_wins"]), "" if int(Data.ARENAS[aid]["unlock_wins"]) == 1 else "S"], 1.8)


func _open_characters() -> void:
	mode = "characters"
	var v := _show_overlay_base("CHOOSE A KEEPER")
	var ar: Dictionary = Data.arena_by_id(selected_arena)
	var arena_lbl := _make_label(("ENDLESS  ·  %s" if endless_mode else "ARENA  ·  %s") % str(ar["name"]).to_upper(), 10, C_TEAL)
	arena_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(arena_lbl)
	var shard_lbl := _make_label("SHARDS  %d" % meta.shards, 10, C_EMBER_HOT)
	shard_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(shard_lbl)
	for cid in Data.CHARACTERS.keys():
		var c: Dictionary = Data.CHARACTERS[cid]
		var unlocked: bool = meta.is_char_unlocked(cid)
		var cost: int = int(c["cost"])
		var status := ""
		if unlocked:
			status = "SELECTED · TAP TO BEGIN" if cid == selected_char else "TAP TO BEGIN"
		else:
			status = "LOCKED · %d SHARDS TO UNLOCK" % cost
		var start_w: String = str(Data.weapon_by_id(str(c["start_weapon"])).get("name", ""))
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 62)
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.text = "%s  ·  %s\n%s  ·  HP %d SPD %d PWR %.2fx\n%s" % [
			c["name"], start_w, c["desc"], int(c["hp"]), int(c["speed"]), float(c["damage_mult"]), status
		]
		_style_button(b, 9, unlocked and cid == selected_char)
		b.pressed.connect(_on_character_pressed.bind(cid))
		v.add_child(b)
	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size = Vector2(0, 36)
	back.focus_mode = Control.FOCUS_NONE
	_style_button(back, 11)
	back.pressed.connect(_open_arenas)
	v.add_child(back)


func _on_character_pressed(cid: String) -> void:
	if not Data.CHARACTERS.has(cid):
		return
	if meta.is_char_unlocked(cid):
		selected_char = cid
		_start_run(-1, false)
		return
	var cost: int = int(Data.CHARACTERS[cid]["cost"])
	if meta.unlock_character(cid):
		selected_char = cid
		_refresh_menu()
		_sfx("echo", 1.0)
		_start_run(-1, false)
	else:
		_sfx("hurt", 0.8, -6.0)
		_show_toast("NEED %d SHARDS  ·  YOU HAVE %d" % [cost, meta.shards], 1.8)


func _open_talents() -> void:
	mode = "talents"
	var v := _show_overlay_base("ECHO TALENTS")
	var shard_lbl := _make_label("SHARDS  %d  ·  RANK  %d / 60" % [meta.shards, meta.total_talent_rank()], 10, C_EMBER_HOT)
	shard_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(shard_lbl)
	for br in Data.TALENT_BRANCHES:
		var bid: String = str(br["id"])
		var rank: int = meta.talent_rank(bid)
		var cost: int = meta.next_talent_cost(bid)
		var cost_text: String = "MAX" if cost < 0 else "%d SHARDS" % cost
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 46)
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "%s   %d / %d    ·    %s\n%s" % [br["name"], rank, Data.TALENT_RANKS, cost_text, br["desc"]]
		_style_button(b, 10, cost >= 0 and meta.shards >= cost)
		b.pressed.connect(_on_talent_pressed.bind(bid))
		v.add_child(b)
	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size = Vector2(0, 38)
	back.focus_mode = Control.FOCUS_NONE
	_style_button(back, 11)
	back.pressed.connect(_back_to_menu)
	v.add_child(back)


func _on_talent_pressed(bid: String) -> void:
	if meta.buy_talent(bid):
		_sfx("pickup", 1.2)
		_refresh_menu()
		_open_talents()
	else:
		var br: Dictionary = Data.talent_branch_by_id(bid)
		var rank: int = meta.talent_rank(bid)
		if rank >= Data.TALENT_RANKS:
			_show_toast("TALENT ALREADY MAXED", 1.4)
		else:
			var cost: int = Data.talent_cost(rank)
			_sfx("hurt", 0.8, -6.0)
			_show_toast("NEED %d SHARDS  ·  YOU HAVE %d" % [cost, meta.shards], 1.6)


func _open_howto() -> void:
	mode = "howto"
	var v := _show_overlay_base("HOW TO SURVIVE")
	var body := _make_label(
		"• Move by dragging on the arena (WASD / arrow keys on desktop).\n" +
		"• Your weapons fight on their own. Collect embers dropped by fallen echoes.\n" +
		"• Embers fill your level bar — each level offers one of three gifts.\n" +
		"• Weapon gifts reach Lv 5; pair them with the right passive at rank 2 to EVOLVE.\n" +
		"• Collect 40 Echo to trigger the Echo Tide: it wipes every lesser enemy and wounds every boss.\n" +
		"• At 2:00, 4:00 and 6:00 the arena surges. Bosses rise at 2:30 (Kiln Warden), 5:15 (Hollow Choir) and 7:00 (The Watcher).\n" +
		"• Fell the Watcher, or outlast the night until 8:00.\n" +
		"• Seven base arms, each with an evolution. Chain lightning, returning axes and radial volleys reward mixing passives like Grit and Tide.\n" +
		"• Win runs to unlock four arenas and six Keepers. Shards buy permanent talents.\n" +
		"• Endless Night unlocks after your first win: after 8:00 the mound deepens every time you fell a Watcher. Pause to bank your shards.\n" +
		"• Settings holds Reduce Motion, High Contrast, Large HUD and Haptics.\n" +
		"• Daily Night uses the same seed for every keeper on the same date.",
		10, C_CREAM
	)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_constant_override("line_spacing", 3)
	v.add_child(body)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(1, 4)
	v.add_child(spacer)
	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size = Vector2(0, 40)
	back.focus_mode = Control.FOCUS_NONE
	_style_button(back, 12, true)
	back.pressed.connect(_back_to_menu)
	v.add_child(back)


func _open_settings() -> void:
	mode = "settings"
	var v := _show_overlay_base("SETTINGS")
	var sub := _make_label("Comfort options are saved between nights.", 9, C_MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var rows: Array = [
		["reduce_motion", "REDUCE MOTION", "No screen shake, hit-stop or heat haze."],
		["high_contrast", "HIGH CONTRAST", "Bright outlines on enemies, shots and embers."],
		["large_hud", "LARGE HUD", "Bigger HUD text on small screens."],
		["haptics", "HAPTICS", "Short vibrations on hits and bosses."],
		["sound_on", "SOUND", "Night music and sound effects."],
	]
	for row in rows:
		var key: String = str(row[0])
		var on: bool = _setting_value(key)
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 42)
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.text = "%s: %s\n%s" % [str(row[1]), "ON" if on else "OFF", str(row[2])]
		_style_button(b, 9, on)
		b.pressed.connect(_toggle_setting.bind(key))
		v.add_child(b)
	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size = Vector2(0, 38)
	back.focus_mode = Control.FOCUS_NONE
	_style_button(back, 11)
	back.pressed.connect(_back_to_menu)
	v.add_child(back)


func _open_onboarding() -> void:
	mode = "onboarding"
	var v := _show_overlay_base("THE MOUND REMEMBERS")
	var body := _make_label(
		"• Drag on the arena to move (WASD / arrows on desktop).\n" +
		"• Your arms strike on their own. Gather embers to level up.\n" +
		"• Each level offers one of three gifts; pair arms with passives to evolve them.\n" +
		"• Fill the Echo bar to loose the Echo Tide.\n" +
		"• Survive 8:00. Three bosses bar the way.\n" +
		"• Win once to unlock deeper arenas, five more Keepers and Endless Night.",
		10, C_CREAM
	)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_constant_override("line_spacing", 3)
	v.add_child(body)
	var go := Button.new()
	go.text = "ENTER THE MOUND"
	go.custom_minimum_size = Vector2(0, 44)
	go.focus_mode = Control.FOCUS_NONE
	_style_button(go, 13, true)
	go.pressed.connect(_dismiss_onboarding)
	v.add_child(go)


func _dismiss_onboarding() -> void:
	meta.mark_onboarding_seen()
	_back_to_menu()


func _show_overlay_base(title_text: String) -> VBoxContainer:
	overlay_kind = mode
	for c in overlay_root.get_children():
		overlay_root.remove_child(c)
		c.queue_free()
	overlay_root.visible = true
	overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dim := ColorRect.new()
	_full_rect(dim)
	dim.color = C_DIM
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_root.add_child(dim)
	var center := CenterContainer.new()
	_full_rect(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_root.add_child(center)
	var panel := PanelContainer.new()
	var vp: Vector2 = get_viewport_rect().size
	panel.custom_minimum_size = Vector2(minf(332.0, vp.x - 28.0), 0.0)
	panel.add_theme_stylebox_override("panel", _sb(Color(0.082, 0.06, 0.09, 0.985), C_BORDER, 1, 12, 12))
	center.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	margin.add_child(v)
	var ttl := _make_label(title_text, 22 if title_text.length() <= 22 else 18, C_CREAM)
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(ttl, Color(0.04, 0.025, 0.03, 0.95), 4)
	v.add_child(ttl)
	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(1, 2)
	div.color = Color(C_EMBER.r, C_EMBER.g, C_EMBER.b, 0.75)
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(div)
	return v


# ---------------------------------------------------------------- toast

func _show_toast(text: String, duration: float = 1.6) -> void:
	if toast_label == null:
		return
	toast_label.text = text
	toast_label.modulate.a = 1.0
	if toast_tween != null and toast_tween.is_valid():
		toast_tween.kill()
	toast_tween = create_tween()
	toast_tween.tween_interval(duration)
	toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.45)


# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
	anim_time += delta
	if shake > 0.0:
		shake = max(0.0, shake - delta * 26.0)
	var want_heat: float = 0.0
	if run != null and mode in ["playing", "levelup", "paused"] and not reduce_motion:
		if Data.surge_active(run.time):
			want_heat = 1.0
		elif run.endless and run.deep_layer > 0:
			want_heat = 0.55
	heat_intensity = move_toward(heat_intensity, want_heat, delta * 2.4)
	if heat_mat != null:
		heat_mat.set_shader_parameter("intensity", heat_intensity)
		heat_mat.set_shader_parameter("t", anim_time)
	if heat_rect != null:
		heat_rect.visible = heat_intensity > 0.01
	if music_player != null:
		var heat_pitch: float = clampf(float(run.kills) / 300.0, 0.0, 1.0) if run != null else 0.0
		music_player.pitch_scale = 1.0 + heat_pitch * 0.2
	if run != null:
		if mode == "playing":
			if hitstop > 0.0:
				hitstop = max(0.0, hitstop - delta)
			else:
				var mv := _read_move()
				last_move_dir = mv
				run.step(delta, mv)
				_drain_run_events()
				if run.ended:
					_finish_run()
				elif run.pending_levels > 0:
					run.ensure_choices()
					if not run.current_choices.is_empty():
						_open_levelup()
			if hint_timer > 0.0:
				hint_timer -= delta
				hint_label.modulate.a = clampf(hint_timer / 0.6, 0.0, 1.0)
		_update_hud()
	if arena != null:
		arena.queue_redraw()


func _drain_run_events() -> void:
	if run == null:
		return
	for ev in run.drain_events():
		match str(ev):
			"hurt":
				_sfx("hurt", randf_range(0.9, 1.1), -2.0)
				_add_shake(4.0)
				_vibrate(20)
			"level_up":
				_sfx("levelup", 1.0, -2.0)
				_vibrate(10)
			"echo_clear":
				_show_toast("ECHO TIDE", 1.2)
				_sfx("echo", 0.9, 0.0)
				_add_shake(6.0)
				if not reduce_motion:
					hitstop = max(hitstop, 0.05)
			"surge":
				_show_toast("THE MOUND STIRS", 1.5)
				_sfx("boss", 1.15, -4.0)
				_add_shake(3.0)
			"boss":
				var bname: String = str(Data.ENEMIES.get(run.last_boss_type, {}).get("name", "A WARDEN")).to_upper()
				_show_toast("%s RISES" % bname, 2.2)
				_sfx("boss", 0.85, 0.0)
				_add_shake(5.0)
				_vibrate(30)
			"elite_down":
				var ed_name: String = ""
				if run.boss_ids_defeated.size() > 0:
					ed_name = str(Data.ENEMIES.get(str(run.boss_ids_defeated.back()), {}).get("name", "")).to_upper()
				_show_toast("%s FALLS" % ed_name if ed_name != "" else "A BOSS FALLS", 1.8)
				_sfx("echo", 0.8, -2.0)
				_add_shake(5.0)
				if not reduce_motion:
					hitstop = max(hitstop, 0.05)
				_vibrate(25)
			"boss_down":
				_show_toast("THE WATCHER FALLS", 1.8)
				_add_shake(6.0)
				if not reduce_motion:
					hitstop = max(hitstop, 0.07)
				_vibrate(40)
			"deep_layer":
				_show_toast("THE MOUND DEEPENS  ·  LAYER %d" % run.deep_layer, 2.4)
				_sfx("boss", 1.0, 0.0)
				_add_shake(7.0)
				if not reduce_motion:
					hitstop = max(hitstop, 0.08)
				_vibrate(60)
			"evolved":
				_show_toast("WEAPON EVOLVED", 1.4)
				if not reduce_motion:
					hitstop = max(hitstop, 0.04)


func _refresh_hud(full: bool = false) -> void:
	if run == null or hp_text == null:
		return
	var hp: float = float(run.player["hp"])
	var mhp: float = max(1.0, float(run.player["max_hp"]))
	var ratio: float = clampf(hp / mhp, 0.0, 1.0)
	hp_fill.size.x = 124.0 * ratio
	hp_fill.color = C_DANGER if ratio < 0.3 else C_EMBER
	hp_text.text = "HP %d / %d" % [int(ceil(hp)), int(ceil(mhp))]
	var er: float = clampf(float(run.echo_meter) / float(Data.ECHO_CLEAR_MAX), 0.0, 1.0)
	echo_fill.size.x = 124.0 * er
	echo_fill.color = C_EMBER_HOT if er >= 0.999 else C_TEAL
	echo_text.text = "ECHO TIDE READY" if er >= 0.999 else "ECHO %d / %d" % [run.echo_meter, Data.ECHO_CLEAR_MAX]
	echo_text.add_theme_color_override("font_color", C_EMBER_HOT if er >= 0.999 else C_TEAL)
	level_label.text = "LEVEL %d%s%s" % [run.level, ("  ·  +%d" % run.pending_levels) if run.pending_levels > 0 else "", ("  ·  DEEP %d" % run.deep_layer) if run.endless and run.deep_layer > 0 else ""]
	timer_label.text = _fmt_time(run.time)
	kills_label.text = "KILLS %d" % run.kills
	var wparts: PackedStringArray = PackedStringArray()
	for w in run.weapons:
		var wd: Dictionary = Data.weapon_by_id(str(w["id"]))
		if wd.is_empty():
			continue
		var evolved: bool = bool(wd.get("evolved", false))
		wparts.append("%s%s Lv%d" % ["★ " if evolved else "", wd["name"], int(w.get("level", 1))])
	weapons_label.text = "   ".join(wparts)
	var pparts: PackedStringArray = PackedStringArray()
	for pid in run.passives.keys():
		var pd: Dictionary = Data.PASSIVES.get(pid, {})
		if pd.is_empty():
			continue
		pparts.append("%s %d" % [pd["name"], int(run.passives[pid])])
	passives_label.text = "   ".join(pparts)
	# boss bar
	var boss: Dictionary = {}
	var boss_rank: int = -1
	for e in run.enemies:
		if bool(e.get("boss", false)) and int(e.get("boss_rank", 0)) > boss_rank:
			boss = e
			boss_rank = int(e.get("boss_rank", 0))
	if not boss.is_empty():
		boss_box.visible = true
		var br: float = clampf(float(boss["hp"]) / max(1.0, float(boss["max_hp"])), 0.0, 1.0)
		boss_fill.size.x = 240.0 * br
		var bd: Dictionary = Data.ENEMIES.get(str(boss["type"]), {})
		boss_name_label.text = str(bd.get("name", "BOSS")).to_upper()
	else:
		boss_box.visible = false


func _update_hud() -> void:
	_refresh_hud(false)


# ---------------------------------------------------------------- input

func _read_move() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		v.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v.y += 1.0
	if v.length() > 0.01:
		return v.normalized()
	if drag_active and drag_vec.length() > 0.05:
		return drag_vec
	return Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.keycode
		if key == KEY_ESCAPE:
			if mode == "playing":
				_open_pause()
			elif mode == "paused":
				_resume_run()
			elif mode == "characters":
				_open_arenas()
			elif mode == "onboarding":
				_dismiss_onboarding()
			elif mode in ["arenas", "talents", "howto", "settings"]:
				_back_to_menu()
			get_viewport().set_input_as_handled()
			return
		if mode == "levelup" and run != null:
			if key == KEY_1 or key == KEY_KP_1:
				_on_choice_pressed(0)
			elif key == KEY_2 or key == KEY_KP_2:
				_on_choice_pressed(1)
			elif key == KEY_3 or key == KEY_KP_3:
				_on_choice_pressed(2)
			get_viewport().set_input_as_handled()
		return
	if mode != "playing":
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			drag_active = true
			drag_start = event.position
			drag_vec = Vector2.ZERO
		else:
			drag_active = false
			drag_vec = Vector2.ZERO
	elif event is InputEventScreenDrag:
		if drag_active:
			var delta: Vector2 = event.position - drag_start
			var strength: float = delta.length() / 42.0
			if strength < 0.16:
				drag_vec = Vector2.ZERO
			else:
				drag_vec = delta.normalized() * minf(1.0, strength)