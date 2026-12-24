extends SceneTree
## Google Play screenshots of Purlword (needs a window, NOT --headless): 8 per language, 1080 x 1920,
## no alpha. Every phone shows a REAL screen of the game, in styles sold in its shop; around it: a
## colour per picture, a two-line headline, Purl, and a yarn thread that runs on from one picture
## to the next.
##   Godot_v4.7.2-stable_win64_console.exe --path . --script res://tests/capture_store.gd -- <play-store/purlword> [language] [tablet]
## language: a Tr code ("fr"), default "en". Writes every Play locale of that language:
## en-US in <kit>/screenshots/phone, the others in <kit>/localized/<locale>/screenshots/phone.
## "tablet": the game on a 10:16 screen, as JPEG in screenshots/tablet-7 (1080 x 1920) and tablet-10 (1440 x 2560).
## Headlines: <kit>/tools/captions-marked.json, made by tools/listing-translations.js.
## The feature graphic and the 512 icon come from tests/make_icon.gd.

const PAGE := Vector2(1080, 1920)
const GOLD := Color("#FFD84D")
## name, background top and bottom, phones [shot, centre, width, tilt in degrees] back to front,
## Purls [style, centre, radius, joy, look, effect], stickers [kind, centre, size, tilt]
const PAGES := [
	{"name": "01-slide", "top": "#9A4FD0", "low": "#3A1760", "phones": [["slide", Vector2(540, 1205), 800.0, -3.0]],
		"purls": [["purl.teal", Vector2(915, 1755), 140.0, 1.0, -1.0, ""]],
		"bits": [["tile0", Vector2(80, 690), 130.0, -16.0], ["tile1", Vector2(1005, 720), 120.0, 14.0], ["tile2", Vector2(95, 1580), 140.0, 12.0], ["spark", Vector2(80, 900), 44.0, 0.0], ["spark", Vector2(1000, 1010), 54.0, 0.0]]},
	{"name": "02-words", "top": "#2FB6E8", "low": "#0B4C9A", "phones": [["words", Vector2(540, 1205), 800.0, 3.0]],
		"purls": [["purl.honey", Vector2(160, 1760), 135.0, 1.0, 1.0, ""]],
		"bits": [["tile1", Vector2(90, 640), 120.0, -12.0], ["tile3", Vector2(1000, 740), 130.0, 15.0], ["spark", Vector2(1000, 1500), 56.0, 0.0], ["spark", Vector2(70, 1150), 40.0, 0.0]]},
	{"name": "03-stars", "top": "#FF9A3D", "low": "#D93A55", "phones": [["win", Vector2(540, 1205), 800.0, -2.0]],
		"purls": [["purl.sky", Vector2(925, 1775), 125.0, 1.0, -1.0, ""]],
		"bits": [["star", Vector2(75, 700), 190.0, -18.0], ["star", Vector2(1005, 690), 200.0, 16.0], ["star", Vector2(85, 1620), 170.0, 12.0], ["spark", Vector2(1005, 1150), 50.0, 0.0], ["spark", Vector2(70, 1050), 44.0, 0.0]]},
	{"name": "04-map", "top": "#4CC96B", "low": "#0C6A5C", "phones": [["map_night", Vector2(745, 1130), 620.0, 7.0], ["map_day", Vector2(375, 1270), 680.0, -4.0]],
		"purls": [["purl.teal", Vector2(905, 1720), 140.0, 1.0, -1.0, ""]],
		"bits": [["spark", Vector2(80, 520), 50.0, 0.0]]},
	{"name": "05-rush", "top": "#FF6A5C", "low": "#8E1450", "phones": [["rush", Vector2(540, 1205), 800.0, 3.0]],
		"purls": [["purl.cherry", Vector2(160, 1740), 140.0, 1.0, 1.0, "fx.comet"]],
		"bits": [["stopwatch", Vector2(985, 760), 200.0, 14.0], ["tile2", Vector2(90, 660), 120.0, -14.0], ["spark", Vector2(1005, 1420), 54.0, 0.0]]},
	{"name": "06-daily", "top": "#23C9B4", "low": "#0B5470", "phones": [["daily", Vector2(540, 1205), 800.0, -3.0]],
		"purls": [["purl.rose", Vector2(915, 1750), 140.0, 1.0, -1.0, ""]],
		"bits": [["calendar", Vector2(88, 720), 190.0, -12.0], ["tile3", Vector2(1005, 740), 120.0, 13.0], ["spark", Vector2(75, 1500), 52.0, 0.0]]},
	{"name": "07-styles", "top": "#8C5BFF", "low": "#24104F", "phones": [["shop", Vector2(540, 1205), 780.0, 0.0]],
		"purls": [["purl.lava", Vector2(110, 720), 88.0, 1.0, 1.0, ""], ["purl.rainbow", Vector2(975, 1090), 88.0, 1.0, -1.0, ""], ["purl.diamond", Vector2(105, 1250), 88.0, 1.0, 1.0, ""], ["purl.leopard", Vector2(110, 1740), 110.0, 1.0, 1.0, ""], ["purl.royal", Vector2(925, 1735), 130.0, 1.0, -1.0, "fx.halo"]],
		"bits": [["coin", Vector2(1000, 640), 130.0, 0.0], ["spark", Vector2(1010, 830), 44.0, 0.0], ["spark", Vector2(70, 980), 46.0, 0.0]]},
	{"name": "08-meaning", "top": "#F25FA5", "low": "#6A1B7A", "phones": [["meaning", Vector2(540, 1205), 800.0, 2.0]],
		"purls": [["purl.mint", Vector2(165, 1700), 140.0, 1.0, 1.0, ""]],
		"bits": [["book", Vector2(990, 740), 200.0, 12.0], ["tile0", Vector2(90, 650), 125.0, -14.0], ["spark", Vector2(1000, 1480), 54.0, 0.0]]},
]

## Boards picked by hand in every language, so that no awkward word lands on the store page (the
## dictionaries hold some): levels of pictures 1, 2, 3 and 8, the row whose meaning is shown,
## the Word Rush seed, the daily puzzle (a day number, as daily boards change with the date).
const PICKS := {
	"en": [75, 90, 41, 107, 1, 104, 5], "fr": [83, 91, 45, 106, 3, 102, 4], "es": [87, 93, 45, 104, 0, 104, 2],
	"de": [88, 92, 45, 102, 1, 103, 4], "pt": [82, 94, 43, 106, 0, 105, 0], "it": [78, 91, 44, 104, 4, 103, 1],
	"ar": [88, 92, 43, 108, 2, 102, 2], "hi": [82, 92, 42, 102, 0, 105, 2], "zh": [75, 92, 41, 104, 3, 104, 3],
	"ja": [80, 93, 41, 108, 2, 104, 0]}
const DAILY_FROM := 20811

## Tablets (third argument "tablet"): one tablet per picture, in a 10:16 screen.
const TABLET_PHONES := {"04-map": [["map_night", Vector2(745, 1010), 560.0, 6.0], ["map_day", Vector2(395, 1240), 680.0, -4.0]]}

var shot := Vector2i(1080, 2160)
var tablet := false
var main: Control
var game
var kit := "user://store"
var lang := "en"
var L                            ## the Look script, loaded once the autoloads exist
var shots := {}                  ## name -> Texture2D of the game
var tiles := ["W", "O", "R", "D"] ## the loose tiles, in the puzzles' language


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		kit = args[0]
	if args.size() > 1 and args[1] in Tr.codes():
		lang = args[1]
	if "tablet" in args:
		tablet = true
		shot = Vector2i(1600, 2560)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _grab(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.generate_mipmaps()
	shots[name] = ImageTexture.create_from_image(img)
	print("Grabbed ", name)


func _wear(purl: String, tiles: String, bg: String, map := "map.spring", fx := "fx.none") -> void:
	game.purl_style = purl
	game.tile_style = tiles
	game.bg_style = bg
	game.map_style = map
	game.fx_style = fx


## Plays the board on screen until one move is left, then holds that move half way.
func _almost() -> void:
	var s = main.current
	while LoomSolver.shortest(s.state, game.words, 1) < 0:
		s._apply(s.state.moved(LoomSolver.hint(s.state, game.words)))
		s.moves += 1
	await _frames(100) # the cheers fade away
	var h: Array = LoomSolver.hint(s.state, game.words)
	var row: bool = h[0] == LoomState.ROW
	if row:
		s.drag_row = h[1]
	else:
		s.drag_col = h[1]
	s.drag_px = 0.35 * s._cell() * (1.0 if s._signed(h[2], s.state.cols if row else s.state.rows) > 0 else -1.0)
	await _frames(6)


func _run() -> void:
	L = load("res://src/ui/look.gd")
	root.size = shot # game units stay 720 wide
	game = root.get_node("Game")
	game.save_enabled = false
	game.language = lang
	game.set_language(lang)
	game.rows_told = true # the "rows slide too" card would cover the board
	game.sound_on = false
	game.music_on = false
	game.ads = AdProvider.new() # store shots never show a test ad or banner
	game.unlocked = 73
	game.coins = 2480
	game.hints = 3
	for n in range(1, 260):
		game.stars[str(n)] = 3 if n % 4 != 0 else 2
	var today: int = game.today()
	for i in [1, 2, 3, 5, 6, 7, 9, 10, 12]:
		game.daily_days[str(today - i)] = 2 + i % 2
	game.daily_day = today - 1
	game.daily_streak = 6
	var book := ["QUILT", "CUT", "SON", "MANGO", "OCEAN", "TULIP", "BRAVE", "HONEY", "WREN", "MAPLE", "OTTER", "PEACH", "CLOUD", "RIVER", "SPOON"]
	if game.words_language != "en": # common words with a definition, in the puzzles' own language
		book = []
		for n in [5, 4]:
			for w in game.words.of_length(n):
				if book.size() < 15 and game.definition(w) != "":
					book.append(w)
		if not book.is_empty(): # word_text: a Hindi tile is a stored code, shown as its syllable
			tiles = Array(String(book[0]).split("")).map(func(c): return game.word_text(c))
	for w in book:
		game.word_book[w] = today
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(220) # the opening plays and opens the home screen (the map) by itself

	var pick: Array = PICKS[lang]
	main.play_level(pick[0])
	await _frames(40)
	await _almost()
	await _grab("slide")
	_wear("purl.honey", "tiles.ocean", "bg.ocean")
	main.play_level(pick[1])
	await _frames(40)
	var s = main.current
	s.drag_col = 1
	s.drag_px = 0.4 * s._cell()
	await _frames(8)
	await _grab("words")
	_wear("purl.sky", "tiles.classic", "bg.sunset")
	main.play_level(pick[2])
	await _frames(40)
	s = main.current
	while not s.won:
		s.moves += 1
		s._apply(s.state.moved(LoomSolver.hint(s.state, game.words)))
		await _frames(2)
	await _frames(110)
	await _grab("win")
	_wear("purl.teal", "tiles.classic", "bg.cream")
	game.unlocked = 73
	main.show_home()
	await _frames(150)
	await _grab("map_day")
	_wear("purl.royal", "tiles.classic", "bg.cream", "map.starlight", "fx.halo")
	game.unlocked = 260
	main.show_home()
	await _frames(150)
	await _grab("map_night")
	_wear("purl.cherry", "tiles.blossom", "bg.rose")
	main.play_rush()
	await _frames(45)
	if main.current.dialog != null:
		main.current.dialog.queue_free()
	await _frames(2)
	main.current.run_seed = pick[5] - 1 # starting a run adds one
	main.current._start_run()
	for k in 4: # four boards solved
		await _frames(2)
		s = main.current
		for m in 8:
			if s.gap > 0.0:
				break
			s.moves += 1
			s._apply(s.state.moved(LoomSolver.hint(s.state, game.words)))
		s._next_board()
		s.gap = 0.0
	await _frames(60)
	s = main.current
	while LoomSolver.shortest(s.state, game.words, 1) < 0: # the fifth, up to its last move
		s.moves += 1
		s._apply(s.state.moved(LoomSolver.hint(s.state, game.words)))
	await _frames(110)
	await _grab("rush")
	_wear("purl.rose", "tiles.mint", "bg.lagoon")
	main.play_daily()
	s = main.current
	s.start_state = PuzzleGen.daily(DAILY_FROM + pick[6], game.words)
	s.restart()
	await _frames(45)
	for m in 8: # one word found already
		if s.lit.count(true) >= 1 or LoomSolver.shortest(s.state, game.words, 1) >= 0:
			break
		s.moves += 1
		s._apply(s.state.moved(LoomSolver.hint(s.state, game.words)))
	await _frames(100)
	await _grab("daily")
	game.coins = 64250
	_wear("purl.royal", "tiles.amethyst", "bg.velvet", "map.spring", "fx.halo")
	main.show_style()
	await _frames(40)
	main.current.scroll = main.current._max_scroll() # the rare and legendary styles
	await _frames(30)
	await _grab("shop")
	_wear("purl.mint", "tiles.blush", "bg.sakura")
	game.coins = 2480
	main.play_level(pick[3]) # a word tapped on a solved board
	await _frames(40)
	s = main.current
	while not s.won:
		s.moves += 1
		s._apply(s.state.moved(LoomSolver.hint(s.state, game.words)))
		await _frames(2)
	await _frames(110)
	main.current._define(s.state.row_text(pick[4]))
	await _frames(40)
	await _grab("meaning")
	# English again: a right-to-left locale would mirror the composing canvas
	game.set_language("en")
	game.reduce_motion = false
	await _frames(2)
	var captions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(kit.path_join("tools/captions-marked.json")))
	for locale: String in captions:
		if locale.get_slice("-", 0) != lang or locale == "en-GB": # Play shows the default pictures there
			continue
		var dir := kit.path_join("screenshots") if locale == "en-US" else kit.path_join("localized/%s/screenshots" % locale)
		for i in PAGES.size():
			if tablet: # JPEG: Play takes it, and the kit stays light
				await _page(PAGES[i], String(captions[locale][i]), [[dir.path_join("tablet-7"), 1.0], [dir.path_join("tablet-10"), 4.0 / 3.0]])
			else:
				await _page(PAGES[i], String(captions[locale][i]), [[dir.path_join("phone"), 1.0]])
	quit()


func _layer(to: Control, paint: Callable, at := Vector2.ZERO, tilt := 0.0, zoom := 1.0) -> Control:
	var c := Control.new()
	c.position = at
	c.rotation_degrees = tilt
	c.scale = Vector2(zoom, zoom)
	c.draw.connect(func(): paint.call(c))
	to.add_child(c)
	return c


func _page(page: Dictionary, caption: String, outputs: Array) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(PAGE)
	vp.disable_3d = true
	vp.msaa_2d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var canvas := Control.new()
	canvas.size = PAGE
	canvas.layout_direction = Control.LAYOUT_DIRECTION_LTR
	vp.add_child(canvas)
	root.add_child(vp)
	_layer(canvas, _backdrop.bind(Color(String(page["top"])), Color(String(page["low"]))))
	_layer(canvas, _yarn)
	if tablet and TABLET_PHONES.has(page["name"]):
		for p: Array in TABLET_PHONES[page["name"]]:
			_phone(canvas, shots[p[0]], p[1], p[2], p[3])
	else:
		for p: Array in page["phones"]:
			if tablet:
				_phone(canvas, shots[p[0]], Vector2(540, 1110), 850.0, p[3] * 0.7)
			else:
				_phone(canvas, shots[p[0]], p[1], p[2], p[3])
	for b: Array in page["bits"]:
		if b[2] > 0.0:
			_layer(canvas, _bit.bind(b[0], b[2]), b[1], b[3])
	for p: Array in page["purls"]: # drawn at the game's size and enlarged: the face keeps its line weight
		_layer(canvas, _purl.bind(p[0], p[3], p[4], p[5]), p[1], 0.0, p[2] / 40.0)
	_headline(canvas, caption)
	for o: Array in outputs: # the same picture at each size: drawn again larger, never stretched
		vp.size = Vector2i(PAGE * float(o[1]))
		canvas.scale = Vector2(o[1], o[1])
		await _frames(5)
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8) # Play: no alpha channel
		DirAccess.make_dir_recursive_absolute(o[0])
		var path: String = String(o[0]).path_join(page["name"])
		if tablet:
			img.save_jpg(path + ".jpg", 0.93)
		else:
			img.save_png(path + ".png")
		print("Wrote ", path)
	vp.queue_free()


func _backdrop(ci: Control, top: Color, low: Color) -> void:
	ci.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(PAGE.x, 0), PAGE, Vector2(0, PAGE.y)]), PackedColorArray([top, top, low, low]))
	var c := Vector2(540, 1000)
	for i in 18: # sun rays that fade outwards
		var a := i * TAU / 18.0 + 0.09
		ci.draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - 0.085) * 1500.0, c + Vector2.from_angle(a + 0.085) * 1500.0]),
			PackedColorArray([Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.03)]))
	L.glow(ci, c, 760, 900, Color(1, 1, 1, 0.28))


## A twisted thread, one wave per picture: it leaves on the right where the next picture picks it up.
func _yarn(ci: Control) -> void:
	var pts := PackedVector2Array()
	for i in 121:
		var x := -30.0 + i * 9.5
		pts.append(Vector2(x, 1330.0 + 150.0 * sin(x / PAGE.x * TAU)))
	var low := PackedVector2Array()
	for p in pts:
		low.append(p + Vector2(0, 12))
	ci.draw_polyline(low, Color(0, 0, 0, 0.18), 30.0, true)
	ci.draw_polyline(pts, Color("#E08A1E"), 30.0, true)
	ci.draw_polyline(pts, GOLD, 22.0, true)
	for i in range(1, pts.size() - 1, 2):
		var d := (pts[i + 1] - pts[i - 1]).normalized()
		var n := d.orthogonal()
		ci.draw_line(pts[i] - n * 10.0 - d * 6.0, pts[i] + n * 10.0 + d * 6.0, Color("#E08A1E", 0.75), 3.5, true)


func _phone(to: Control, tex: Texture2D, centre: Vector2, w: float, tilt: float) -> void:
	var size := Vector2(w, w * float(shot.y) / shot.x)
	var holder := _layer(to, func(ci: Control):
		var body := StyleBoxFlat.new()
		body.bg_color = Color("#17121F")
		body.border_color = Color("#6B6279")
		body.set_border_width_all(4)
		body.set_corner_radius_all(int(w * (0.05 if tablet else 0.105)))
		body.corner_detail = 16
		body.shadow_color = Color(0.05, 0.0, 0.1, 0.4)
		body.shadow_size = 46
		body.shadow_offset = Vector2(0, 26)
		ci.draw_style_box(body, Rect2(-size / 2.0, size).grow(28 if tablet else 20)), centre, tilt)
	var screen := TextureRect.new()
	screen.texture = tex
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.size = size
	screen.position = -size / 2.0
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;
uniform vec2 size;
uniform float r;
void fragment() {
	vec2 q = abs(UV * size - size * 0.5) - size * 0.5 + r;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
	COLOR.a *= clamp(0.5 - d, 0.0, 1.0);
}"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("size", size)
	mat.set_shader_parameter("r", w * (0.03 if tablet else 0.085))
	screen.material = mat
	holder.add_child(screen)


func _purl(ci: Control, style: String, joy: float, look: float, fx: String) -> void:
	game.purl_style = style
	game.fx_style = fx if fx != "" else "fx.none"
	L.disc(ci, Vector2(0, 38), 34.0, Color(0.05, 0, 0.1, 0.28))
	L.purl(ci, Vector2.ZERO, 40.0, 1.3, 0.0, joy, look, "", false)


func _bit(ci: Control, kind: String, s: float) -> void:
	if kind == "spark":
		L.spark(ci, Vector2.ZERO, s, Color(1, 1, 1, 0.95))
	elif kind == "coin":
		L.coin(ci, Vector2.ZERO, s / 2.0)
	elif kind.begins_with("tile"):
		var box := StyleBoxFlat.new()
		box.bg_color = Color("#FFDF4F")
		box.border_color = Color("#D89A1C")
		box.border_width_bottom = int(s * 0.12)
		box.set_corner_radius_all(int(s * 0.2))
		box.shadow_color = Color(0.05, 0, 0.1, 0.3)
		box.shadow_size = 16
		box.shadow_offset = Vector2(0, 10)
		ci.draw_style_box(box, Rect2(-s / 2.0, -s / 2.0, s, s))
		var ch: String = tiles[int(kind.right(1)) % tiles.size()]
		var fs := int(s * 0.62)
		var f: Font = L.bold()
		ci.draw_string(f, Vector2(-s / 2.0, -s * 0.06 + (f.get_ascent(fs) - f.get_descent(fs)) / 2.0), ch, HORIZONTAL_ALIGNMENT_CENTER, s, fs, L.INK)
	else:
		L.sprite(ci, kind, Vector2.ZERO, s)


## Two lines, *golden* words, the largest type that fits: the text stays in the top fifth.
func _headline(to: Control, caption: String) -> void:
	var f: Font = L.bold()
	var lines := caption.split("\n")
	var fs := 118
	while fs > 60:
		var wide := 0.0
		for l in lines:
			wide = maxf(wide, f.get_string_size(l.replace("*", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		if wide <= 980.0:
			break
		fs -= 2
	_layer(to, func(ci: Control):
		var step := 132.0
		for i in lines.size():
			var text := lines[i].replace("*", "")
			var at := Vector2(0, 150.0 + i * step + (118 - fs) * -0.15)
			ci.draw_string_outline(f, at + Vector2(0, 9), text, HORIZONTAL_ALIGNMENT_CENTER, PAGE.x, fs, 22, Color(0.1, 0.02, 0.18, 0.45))
			ci.draw_string_outline(f, at, text, HORIZONTAL_ALIGNMENT_CENTER, PAGE.x, fs, 18, Color("#2A1240"))
			ci.draw_string(f, at, text, HORIZONTAL_ALIGNMENT_CENTER, PAGE.x, fs, GOLD if "*" in lines[i] else Color.WHITE))
