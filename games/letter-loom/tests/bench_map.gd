extends SceneTree
## Measures the map's draw time on this machine (needs a window, NOT --headless).
##   Godot_v4.7.2-stable_win64_console.exe --path . --script res://tests/bench_map.gd
## Prints the mean and worst _draw time (ms) and FPS while idle, while scrolling, and at night.

func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _measure(map, label: String, n: int, scroll_step: float) -> void:
	var total := 0
	var worst := 0
	var t0 := Time.get_ticks_usec()
	for i in n:
		if scroll_step != 0.0:
			map.scroll = clampf(map.scroll + scroll_step, map._min_scroll(), map._max_scroll())
		await process_frame
		total += map.draw_us
		worst = maxi(worst, map.draw_us)
	var secs := (Time.get_ticks_usec() - t0) / 1e6
	print("%-10s draw mean %.2f ms  worst %.2f ms  | %.0f fps (vsync off)" % [label, total / 1000.0 / n, worst / 1000.0, n / secs])


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.size = Vector2i(720, 1280)
	var game = root.get_node("Game")
	game.save_enabled = false
	game.language = "en" # the shots and checks read the same on any PC
	game.set_language("en") # words and texts in English
	game.sound_on = false
	game.music_on = false
	game.unlocked = 107
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(30)
	main.show_home()
	await _frames(90)
	var map = main.current.map
	map.glide_to = -1.0
	await _measure(map, "idle", 240, 0.0)
	await _measure(map, "scrolling", 240, 25.0)
	map.scroll = map._max_scroll()
	await _measure(map, "night", 240, 0.0)
	quit()


func _init() -> void:
	_run.call_deferred()
