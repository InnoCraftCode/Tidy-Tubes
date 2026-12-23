extends SceneTree
## Google Play kit for Purlword (needs a window, NOT --headless): 8 captioned phone screenshots
## (1080 x 1920, no alpha) from the real screens. The feature graphic and the 512 icon are made
## by tests/make_icon.gd.
##   Godot_v4.7.2-stable_win64_console.exe --path . --script res://tests/capture_store.gd -- <kit folder> [language]
## Writes <kit>/screenshots/phone/01-...png .. 08-...png. language: a Tr code ("fr"), default "en"
## (the in-game texts only: the captions below stay in English).
## Captions live in CAPTIONS (keep them in sync with listing.json "captions").

const CAPTIONS := [
	["01-slide", "Slide columns and rows.\nMake every row a word."],
	["02-light", "One slide can light\nup a whole row"],
	["03-stars", "Solve it in the fewest\nmoves for three stars"],
	["04-daily", "A new daily puzzle,\nthe same for everyone"],
	["05-map", "Travel a living map,\nfrom dawn to night"],
	["06-tapestry", "Every star stitches\nyour tapestry"],
	["07-words", "Learn what every\nword means"],
	["08-style", "Dress up Purl\nand your board"],
]

var main: Control
var out := "user://store"
var lang := "en"                 ## game language of the shots (a Tr code after the other arguments)
var L                            ## the Look script, loaded once the autoloads exist
var shots := {}                  ## name -> Image (1080 x 1920 game frame)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	for a: String in args.slice(1):
		if a in Tr.codes():
			lang = a
	DirAccess.make_dir_recursive_absolute(out.path_join("screenshots/phone"))
	DirAccess.make_dir_recursive_absolute(out.path_join("graphics"))
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _grab(name: String) -> void:
	await RenderingServer.frame_post_draw
	shots[name] = root.get_texture().get_image()
	print("Grabbed ", name)


func _run() -> void:
	L = load("res://src/ui/look.gd")
	root.size = Vector2i(1080, 1920) # store size; game units stay 720 wide
	var game = root.get_node("Game")
	game.save_enabled = false
	game.language = lang # "en" unless a language code is given after the other arguments
	game.set_language(lang)
	game.rows_told = true # the "rows slide too" card would cover the board
	game.sound_on = false
	game.music_on = false
	game.ads = AdProvider.new() # store shots never show a test ad or banner
	game.unlocked = 73
	game.coins = 480
	game.hints = 3
	for n in range(1, 73):
		game.stars[str(n)] = 3 if n % 4 != 0 else 2
	var today: int = game.today()
	for i in [1, 2, 3, 5, 6, 7, 9, 10, 12]:
		game.daily_days[str(today - i)] = 2 + i % 2
	game.daily_day = today - 1
	game.daily_streak = 6
	for w in ["CUT", "SON", "MANGO", "OCEAN", "TULIP", "BRAVE", "QUILT", "HONEY", "WREN", "MAPLE", "OTTER", "PEACH", "CLOUD", "RIVER", "SPOON"]:
		game.word_book[w] = today
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(220) # the opening plays and opens the home screen (the map) by itself
	# 01: a fresh level, the first column being slid
	main.play_level(74)
	await _frames(30)
	var s0 = main.current
	s0.drag_col = 1
	s0.drag_px = 0.4 * s0._cell()
	await _frames(10)
	await _grab("01-slide")
	s0.drag_col = -1
	# a level mid-solve: one row already lit, a column being dragged
	# a level where, one move from the end, some rows already read words
	var pick := 62
	for n in range(40, 200):
		var st := PuzzleGen.level(n, game.words)
		while LoomSolver.shortest(st, game.words, 1) < 0:
			st = st.moved(LoomSolver.hint(st, game.words))
		if st.lit_rows(game.words).count(true) >= 2:
			pick = n
			break
	main.play_level(pick)
	await _frames(30)
	var s = main.current
	# every move but the last: most rows already read words, the last column is on its way
	while LoomSolver.shortest(s.state, game.words, 1) < 0:
		var step: Array = LoomSolver.hint(s.state, game.words)
		s._apply(s.state.moved(step))
		s.moves += 1
	var h: Array = LoomSolver.hint(s.state, game.words)
	if h[0] == LoomState.ROW:
		s.drag_row = h[1]
	else:
		s.drag_col = h[1]
	s.drag_px = 0.45 * s._cell() * (1.0 if s._signed(h[2], s.state.cols if h[0] == LoomState.ROW else s.state.rows) > 0 else -1.0)
	await _frames(10)
	await _grab("02-light")
	s._cancel_drag()
	while not s.won:
		var hh: Array = LoomSolver.hint(s.state, game.words)
		s.moves += 1
		s._apply(s.state.moved(hh))
		await _frames(2)
	await _frames(80)
	await _grab("03-stars")
	main.play_daily()
	await _frames(30)
	await _grab("04-daily")
	main.show_home() # the home screen is the living map since 2026-11-26
	await _frames(150)
	await _grab("05-map")
	game.stars["999"] = 30 # the second tapestry half woven
	main.show_tapestry()
	await _frames(240)
	await _grab("06-tapestry")
	main.show_words()
	await _frames(30)
	main.current._define("QUILT")
	await _frames(30)
	await _grab("07-words")
	game.coins = 6000
	main.show_style()
	await _frames(40)
	main.current.scroll = main.current._max_scroll() # the rare styles at the end of the list
	await _frames(2)
	main.current._buy(12) # the Rainbow Purl, a rare style
	await _frames(12)
	await _grab("08-style")
	for c in CAPTIONS:
		await _compose(c[0], c[1])
	# The feature graphic and the 512 icon come from tests/make_icon.gd (one brand source).
	quit()


## Caption on a honey band, the real screen below in a rounded frame, 1080 x 1920, RGB.
func _compose(name: String, caption: String) -> void:
	var tex := ImageTexture.create_from_image(shots[name])
	await _render(Vector2i(1080, 1920), func(ci: Control):
		ci.draw_rect(Rect2(0, 0, 1080, 1920), L.PAPER)
		ci.draw_rect(Rect2(0, 0, 1080, 1920), Color(L.HONEY, 0.18))
		var band := StyleBoxFlat.new()
		band.bg_color = L.TEAL
		band.corner_radius_bottom_left = 60
		band.corner_radius_bottom_right = 60
		ci.draw_style_box(band, Rect2(0, 0, 1080, 400))
		var lines := caption.split("\n")
		for i in lines.size():
			ci.draw_string(L.bold(), Vector2(0, 170 + i * 104), lines[i], HORIZONTAL_ALIGNMENT_CENTER, 1080, 86, Color.WHITE)
		var frame := Rect2(150, 450, 780, 1386.7) # 720 x 1280 scaled by 1.083
		var shadow := StyleBoxFlat.new()
		shadow.bg_color = Color(L.WOOD_DARK, 0.25)
		shadow.set_corner_radius_all(48)
		ci.draw_style_box(shadow, frame.grow(10).grow_side(SIDE_BOTTOM, 10))
		var rim := StyleBoxFlat.new()
		rim.bg_color = L.INK
		rim.set_corner_radius_all(44)
		ci.draw_style_box(rim, frame.grow(12))
		ci.draw_texture_rect(tex, frame, false),
		out.path_join("screenshots/phone/%s.png" % name))


func _render(px: Vector2i, paint: Callable, path: String) -> void:
	var vp := SubViewport.new()
	vp.size = px
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var canvas := Control.new()
	canvas.size = Vector2(px)
	canvas.draw.connect(func(): paint.call(canvas))
	vp.add_child(canvas)
	root.add_child(vp)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8) # Play: no alpha channel
	img.save_png(path)
	vp.queue_free()
	print("Wrote ", path)
