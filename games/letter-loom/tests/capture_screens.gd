extends SceneTree
## Renders the screens to PNG for visual review (needs a window, NOT --headless).
##   Godot_v4.7.2-stable_win64_console.exe --path . --script res://tests/capture_screens.gd -- <out_dir> [WxH] [language]
## language: a Tr code ("fr"), default "en"; e.g. -- <out> 540x1200 fr

var main: Control
var out := "user://captures"
var lang := "en"                 ## game language of the shots (a Tr code after the other arguments)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	for a: String in args.slice(1):
		if a in Tr.codes():
			lang = a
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
	var args := OS.get_cmdline_user_args()
	if args.size() > 1 and "x" in args[1]: # second argument: window size, e.g. 720x1100 (short) or 720x1600 (tall)
		var wh := args[1].split("x")
		root.size = Vector2i(int(wh[0]), int(wh[1]))
	var game = root.get_node("Game")
	game.save_enabled = false
	game.language = lang # "en" unless a language code is given after the other arguments
	game.set_language(lang)
	game.rows_told = true # the one-time "Rows slide too" card would cover the board shots
	game.sound_on = false
	game.unlocked = 47
	var today: int = game.today()
	for i in [1, 2, 4, 5, 7, 9, 12]:
		game.daily_days[str(today - i)] = 1 + i % 3
	game.daily_day = today - 1
	game.daily_streak = 5
	for w in ["CUT", "SON", "MANGO", "OCEAN", "TULIP", "BRAVE", "QUILT", "HONEY", "LOOM", "WREN", "MAPLE", "OTTER"]:
		game.word_book[w] = today
	game.coins = 135
	game.hints = 3
	for n in range(1, 47):
		game.stars[str(n)] = 1 + (n * 7) % 3
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(62)
	await _shot("00-splash")
	main.show_home()
	await _frames(40)
	await _shot("01-home")
	main.play_level(1)
	await _frames(60)
	await _shot("02-level-1-guide")
	main.play_level(40)
	await _frames(26)
	var s = main.current
	var h: Array = LoomSolver.hint(s.state, game.words)
	s._apply(s.state.moved(h))
	s.moves = 1
	s.drag_col = (h[1] + 1) % s.state.cols if h[0] == LoomState.ROW or s.state.nailed != (h[1] + 1) % s.state.cols else h[1]
	s.drag_px = 46.0
	await _frames(26)
	await _shot("03-level-40-dragging")
	s.drag_col = -1
	while not s.won:
		s._use_hint()
		await _frames(2)
	await _frames(70)
	await _shot("04-win")
	s._define(s.state.row_text(1))
	await _frames(26)
	await _shot("04b-win-definition")
	s.dialog.queue_free()
	await _frames(2)
	main.play_level(70)
	await _frames(26)
	var big = main.current
	while not big.won:
		big._use_hint()
		await _frames(2)
	await _frames(70)
	await _shot("05-win-5x5")
	main.play_daily()
	await _frames(26)
	await _shot("06-daily")
	main.play_level(81)
	await _frames(26)
	await _shot("09-level-81-tied")
	main.show_levels()
	await _frames(26)
	await _shot("07-map")
	main.show_archive()
	await _frames(26)
	await _shot("10-past-puzzles")
	main.show_tapestry()
	await _frames(26)
	await _shot("11-tapestry")
	main.show_words()
	await _frames(26)
	await _shot("12-word-book")
	main.current._define("QUILT")
	await _frames(26)
	await _shot("13-definition")
	main.play_level(20)
	await _frames(26)
	await _shot("14-level-20-theme")
	game.coins = 900
	main.show_style()
	await _frames(26)
	main.current._buy(2)
	await _frames(8)
	await _shot("15-style-shop")
	main.current._tab("tiles")
	main.current._buy(1)
	main.current._tab("bg")
	main.current._buy(2)
	await _frames(30)
	await _shot("16-style-shop-bg")
	main.play_level(44)
	await _frames(30)
	await _shot("17-level-styled")
	main.show_home()
	await _frames(26)
	main.show_settings()
	await _frames(26)
	await _shot("08-settings")
	# today's puzzle solved: the Daily button counts down; then the first-launch language card
	game.daily_day = game.today()
	game.language = ""
	main.show_home()
	await _frames(40)
	main.current._ask_language()
	await _frames(26)
	await _shot("18-home-language-card")
	quit()
