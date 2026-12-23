extends SceneTree
## Renders the home screen (the map) for visual review (needs a window, NOT --headless).
##   Godot_v4.7.2-stable_win64_console.exe --path . --script res://tests/capture_home.gd -- <out_dir> [unlocked]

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


func _run() -> void:
	root.size = Vector2i(1080, 1920) # store size; game units stay 720 wide
	var args := OS.get_cmdline_user_args()
	var game = root.get_node("Game")
	game.save_enabled = false
	game.language = "en" # the shots and checks read the same on any PC
	game.set_language("en") # words and texts in English
	game.sound_on = false
	game.music_on = false
	for unlocked in ([int(args[1])] if args.size() > 1 else [1, 23]):
		game.unlocked = unlocked
		for n in range(1, unlocked):
			game.stars[str(n)] = 1 + (n * 7) % 3
		var main: Control = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		await _frames(30)
		main.show_home()
		await _frames(120)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("home-level-%d.png" % unlocked))
		print("Captured home ", unlocked)
		main.queue_free()
		await _frames(3)
	quit()
