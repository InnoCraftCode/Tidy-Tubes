extends SceneTree
## Renders the opening with its loading bar, then the home screen it opens (needs a window).
##   Godot_v4.7.2-stable_win64_console.exe --path . --script res://tests/capture_splash.gd -- <out_dir>
## Prints how long the scenery took to record and when the home screen appeared.

var out := "user://captures"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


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
	game.unlocked = 23
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var start := Time.get_ticks_msec()
	var full_at := -1
	var shots := {12: "splash-a", 40: "splash-b", 90: "splash-c"}
	for f in 400:
		await process_frame
		if shots.has(f):
			await _shot(shots[f])
		if full_at < 0 and main.prepared != null and main.prepared.progress() >= 1.0:
			full_at = Time.get_ticks_msec() - start
		if main.current != null and "map" in main.current:
			print("Scenery ready after %d ms, home shown after %d ms (frame %d)" % [full_at, Time.get_ticks_msec() - start, f])
			break
	for f in 60:
		await process_frame
	await _shot("splash-d-home")
	quit()
