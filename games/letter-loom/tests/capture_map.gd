extends SceneTree
## Renders the map at several points of the day for visual review (needs a window, NOT --headless).
##   Godot_v4.7.2-stable_win64_console.exe --path . --script res://tests/capture_map.gd -- <out_dir>
## Shots: the opening glide, then dawn, morning, noon, golden hour, sunset, dusk and night.

var out := "user://captures"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("Captured ", name)


func _run() -> void:
	root.size = Vector2i(1080, 1920) # store size; game units stay 720 wide
	var game = root.get_node("Game")
	game.save_enabled = false
	game.language = "en" # the shots and checks read the same on any PC
	game.set_language("en") # words and texts in English
	game.sound_on = false
	game.music_on = false
	game.unlocked = 107 # day 2: the road runs to level 120
	for n in range(1, 107):
		game.stars[str(n)] = 1 + (n * 7) % 3
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(40)
	main.show_levels()
	await _frames(20)
	await _shot("map-0-glide")
	await _frames(80)
	await _shot("map-1-arrived")
	var map: Control = main.current.map if "map" in main.current else main.current
	var names := ["dawn", "morning", "noon", "golden", "sunset", "dusk", "night", "next-dawn"]
	var at := [0.0, 0.17, 0.36, 0.55, 0.70, 0.84, 0.97, 1.05]
	for k in names.size():
		map.glide_to = -1.0
		map.needs_focus = false
		# the middle of the screen at that point of day 1 (1.05: across into day 2)
		map.scroll = clampf(map.world.day_start(0) + at[k] * map.world.day_h() - map.size.y * 0.5, map._min_scroll(), map._max_scroll())
		map.world.last_scroll = map.scroll
		await _frames(30)
		await _shot("map-%d-%s" % [k + 2, names[k]])
	quit()
