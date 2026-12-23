extends SceneTree
## Renders Word Rush, Purl's bubbles, the last-row glow, the perfect win and the word families
## (needs a window, NOT --headless).
##   Godot_v4.7.2-stable_win64_console.exe --path . --script res://tests/capture_rush.gd -- <out_dir>

var out := "user://captures"
var main: Control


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


func _solve_one() -> void:
	var s = main.current
	var h: Array = LoomSolver.hint(s.state, root.get_node("Game").words)
	if not h.is_empty():
		s.moves += 1
		s._apply(s.state.moved(h))


func _run() -> void:
	root.size = Vector2i(1080, 1920) # store size; game units stay 720 wide
	var game = root.get_node("Game")
	game.save_enabled = false
	game.language = "en" # the shots and checks read the same on any PC
	game.set_language("en") # words and texts in English
	game.sound_on = false
	game.music_on = false
	game.unlocked = 73
	for n in range(1, 73):
		game.stars[str(n)] = 3
	for w in ["TIGER", "HORSE", "EAGLE", "SHEEP", "CAMEL", "BREAD", "LEMON", "TULIP"]:
		game.met_words[w] = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(240)
	await _shot("1-home")
	main.play_rush()
	await _frames(45)
	await _shot("2-rush-start")
	main.current.dialog.queue_free()
	await _frames(2)
	main.current._start_run()
	for k in 4:
		await _frames(2)
		for m in 8:
			if main.current.gap > 0.0:
				break
			_solve_one()
		if k < 3:
			main.current._next_board()
			main.current.gap = 0.0
	await _frames(12)
	await _shot("3-rush-play")
	main.play_level(60) # themed board
	await _frames(45)
	var s = main.current
	while s.lit.count(true) < s.state.rows - 1 and not s.won:
		var before: int = s.lit.count(true)
		_solve_one()
		if s.won or s.moves > 8 or before < 0:
			break
	s._bubble(PurlTalk.ALMOST[0])
	await _frames(20)
	await _shot("4-bubble-or-win")
	main.play_level(61)
	await _frames(45)
	for k in 8:
		if main.current.won:
			break
		_solve_one()
	await _frames(35)
	await _shot("5-perfect")
	main.show_words()
	await _frames(45)
	await _shot("6-families")
	quit()
