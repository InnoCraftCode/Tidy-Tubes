extends SceneTree
## Renders a closed star gate on the map and its dialog (needs a window, NOT --headless).
##   Godot_v4.7.2-stable_win64_console.exe --path . --script res://tests/capture_gate.gd -- <out_dir>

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
	game.unlocked = 21
	for n in range(1, 21):
		game.stars[str(n)] = 1 + n % 2  # 30 stars: chapter 3 asks for 36
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(200)
	main.show_home()
	await _frames(120)
	await _shot("gate-map")
	main.offer_gate(2)
	await _frames(40)
	await _shot("gate-dialog")
	quit()
