extends SceneTree
## Renders one board of each twist and the card that introduces the first (needs a window).
##   Godot_v4.7.2-stable_win64_console.exe --path . --script res://tests/capture_twists.gd -- <out_dir>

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
	var game = root.get_node("Game")
	game.save_enabled = false
	game.language = "en" # the shots and checks read the same on any PC
	game.set_language("en") # words and texts in English
	game.sound_on = false
	game.music_on = false
	game.unlocked = 400
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(200)
	for n in [22, 42, 72, 112, 149, 60]:
		main.play_level(n)
		await _frames(40)
		if n != 22 and main.current.dialog != null:
			main.current.dialog.queue_free()
			await _frames(4)
		if n == 72: # one column mid-drag, to see a veil travel
			main.current.drag_col = 1
			main.current.drag_px = 40.0
		await _frames(4)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("twist-%03d.png" % n))
		print("Captured level ", n, " ", PuzzleGen.twists_for(n), " ", PuzzleGen.theme_name(n))
	quit()
