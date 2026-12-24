extends SceneTree
## Cost of a still frame, screen by screen (needs a window, NOT --headless). Vsync off, no frame cap:
##   Godot_v4.7.2-stable_win64_console.exe --path . --disable-vsync --script res://tests/perf_screens.gd
## frame = whole frame (ms), script = _process of the game, cpu / gpu = rendering, calls = draw calls.

const WARM := 90
const FRAMES := 240


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(540, 1200)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var game = root.get_node("Game")
	game.save_enabled = false
	game.language = "en"
	game.set_language("en")
	game.rows_told = true
	game.sound_on = false
	game.unlocked = 47
	for n in range(1, 47):
		game.stars[str(n)] = 3
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	while main.current == null or main.current.get_script().get_global_name() != &"HomeScreen":
		await process_frame
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	await _measure("home")
	for page in ["show_archive", "show_tapestry", "show_words", "show_style", "show_settings", "show_wheel", "show_missions"]:
		main.call(page)
		await _measure(page.trim_prefix("show_"))
		main.show_home()
		await create_timer(0.5).timeout
	for n in [1, 12, 47]:
		main.play_level(n)
		await _measure("level %d" % n)
	quit()


func _measure(label: String) -> void:
	await create_timer(0.8).timeout
	for i in WARM:
		await process_frame
	Engine.max_fps = 0 # the game's own cap would hide the cost
	var script := 0.0
	var cpu := 0.0
	var gpu := 0.0
	var vp := root.get_viewport_rid()
	var from := Time.get_ticks_usec()
	for i in FRAMES:
		await process_frame
		Engine.max_fps = 0
		script += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	var frame := (Time.get_ticks_usec() - from) / 1000.0 / FRAMES
	print("PERF %-10s frame %5.2f  script %5.2f  cpu %5.2f  gpu %5.2f  calls %d" % [label, frame, script / FRAMES, cpu / FRAMES, gpu / FRAMES,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
