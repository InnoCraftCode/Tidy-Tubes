extends SceneTree
## Renders the daily missions page and the home offers column (needs a window, NOT --headless).
##   Godot_v4.7.2-stable_win64_console.exe --path . --script res://tests/capture_missions.gd -- <out_dir>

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
	game.unlocked = 30
	var list: Array = game.missions_today()
	game.note_mission(list[0]["kind"], int(list[0]["goal"]))
	game.note_mission(list[1]["kind"], 1)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(220)
	await _shot("missions-home")
	main.show_missions()
	await _frames(40)
	await _shot("missions-page")
	main.current._claim(0)
	game.note_mission(list[1]["kind"], 9)
	game.note_mission(list[2]["kind"], 9)
	main.current._claim(1)
	main.current._claim(2)
	await _frames(20)
	await _shot("missions-bonus")
	quit()
