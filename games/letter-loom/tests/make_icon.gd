extends SceneTree
## Renders the Purlword app icon, the Android launcher layers and the Play feature graphics (needs
## a window). Bright look since 2026-12-25, one family with the store screenshots: a violet to pink
## sunburst, a golden tile, and Purl the yarn ball in front, big, with shining eyes: a face reads at
## 48 px. Everything is drawn at SS times its size and scaled down, for clean edges.
##   Godot_v4.7.2-stable_win64_console.exe --path . --script res://tests/make_icon.gd [-- <out dir>]
## With <out dir> everything goes there (a trial). Without: assets/icons, and the Play kit.
## Kinds: "full" (Play 512: full-bleed square, Play applies its own mask), "legacy" (192, rounded
## corners), "fore" (art inside the adaptive safe zone, transparent), "back" (background only),
## "mono" (Android 13 themed icon: one white shape).

var L  ## the Look script, loaded once the autoloads exist (it refers to Game)

const SS := 3
const TOP := Color("#B45CFF")        ## background, top to bottom
const LOW := Color("#F0408F")
const GOLD := Color("#FFD43B")
const GOLD_HI := Color("#FFEE9C")
const GOLD_DEEP := Color("#E8901A")
const TEAL := Color("#1FC8B4")
const TEAL_HI := Color("#7BF3DF")
const TEAL_DEEP := Color("#0C7F86")
const INK := Color("#2A1045")


func _init() -> void:
	_run.call_deferred()


## Draws paint(canvas) in a box of `size` and saves it.
func _shoot(size: Vector2i, paint: Callable, clear: bool) -> Image:
	var vp := SubViewport.new()
	vp.size = size * SS
	vp.transparent_bg = clear
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var canvas := Control.new()
	canvas.size = Vector2(size)
	canvas.scale = Vector2(SS, SS)
	canvas.layout_direction = Control.LAYOUT_DIRECTION_LTR
	canvas.draw.connect(func(): paint.call(canvas))
	vp.add_child(canvas)
	root.add_child(vp)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	vp.queue_free()
	return img


func _render(px: int, kind: String, path: String) -> void:
	var img: Image = await _shoot(Vector2i(px, px), func(ci): _paint(ci, float(px), kind), true)
	if kind == "legacy":
		_round_corners(img, px * 0.22)
	img.save_png(path)
	print("Wrote ", path)


## Transparent rounded corners with a one-pixel soft edge.
func _round_corners(img: Image, r: float) -> void:
	var w := img.get_width()
	for y in w:
		for x in w:
			var cx := clampf(x + 0.5, r, w - r)
			var cy := clampf(y + 0.5, r, w - r)
			var d := Vector2(x + 0.5 - cx, y + 0.5 - cy).length() - r
			if d > -1.0:
				var c := img.get_pixel(x, y)
				c.a *= clampf(-d, 0.0, 1.0)
				img.set_pixel(x, y, c)


func _paint(ci: Control, px: float, kind: String) -> void:
	if kind == "mono":
		_paint_mono(ci, px)
		return
	if kind != "fore":
		_background(ci, Vector2(px, px), Vector2(px * 0.5, px * 0.5))
	if kind == "back":
		return
	# adaptive icons keep the art inside the round safe zone
	var s := px * (0.62 if kind == "fore" else 1.0)
	_art(ci, Vector2(px - s, px - s) / 2.0, s)


## Violet to pink, with bright rays out of c and a light heart.
func _background(ci: Control, area: Vector2, c: Vector2) -> void:
	ci.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(area.x, 0), area, Vector2(0, area.y)]), PackedColorArray([TOP, TOP, LOW, LOW]))
	var reach := area.length()
	for i in 14:
		var a := i * TAU / 14.0 + 0.12
		ci.draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - 0.11) * reach, c + Vector2.from_angle(a + 0.11) * reach]),
			PackedColorArray([Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.10), Color(1, 1, 1, 0.10)]))
	_radial(ci, c, area.y * 0.62, Color(1, 0.93, 0.7, 0.62), Color(1, 0.8, 0.9, 0.0))


func _radial(ci: CanvasItem, c: Vector2, r: float, inner: Color, outer: Color) -> void:
	for i in 64:
		ci.draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(i * TAU / 64.0) * r, c + Vector2.from_angle((i + 1) * TAU / 64.0) * r]),
			PackedColorArray([inner, outer, outer]))


## The golden tile behind, Purl big in front, in a square of side s at o.
func _art(ci: Control, o: Vector2, s: float) -> void:
	_tile(ci, o + Vector2(0.385, 0.375) * s, s * 0.56, -0.16, "P", Vector2(-0.10, -0.12)) # clear of Purl
	_ball(ci, o + Vector2(0.625, 0.635) * s, s * 0.295)
	L.spark(ci, o + Vector2(0.83, 0.17) * s, s * 0.085, Color.WHITE, 0.0)
	L.spark(ci, o + Vector2(0.935, 0.31) * s, s * 0.035, Color.WHITE, 0.0)
	L.spark(ci, o + Vector2(0.12, 0.84) * s, s * 0.06, Color.WHITE, 0.0)


## A thick golden letter tile, lit from above.
func _tile(ci: Control, c: Vector2, side: float, tilt: float, letter: String, shift := Vector2.ZERO) -> void:
	ci.draw_set_transform(c, tilt, Vector2.ONE)
	var line := side * 0.04
	var box := Rect2(-side / 2, -side / 2, side, side)
	var edge := StyleBoxFlat.new()
	edge.bg_color = GOLD_DEEP
	edge.border_color = INK
	edge.set_border_width_all(ceili(line))
	edge.set_corner_radius_all(int(side * 0.25))
	edge.corner_detail = 16
	edge.shadow_color = Color(0.2, 0.0, 0.3, 0.4)
	edge.shadow_size = ceili(side * 0.06)
	edge.shadow_offset = Vector2(0, side * 0.05)
	ci.draw_style_box(edge, Rect2(box.position, Vector2(side, side * 1.11)).grow(line))
	var face := StyleBoxFlat.new()
	face.bg_color = GOLD
	face.set_corner_radius_all(int(side * 0.22))
	face.corner_detail = 16
	ci.draw_style_box(face, box)
	var shine := StyleBoxFlat.new()
	shine.bg_color = GOLD_HI
	shine.set_corner_radius_all(int(side * 0.16))
	shine.corner_radius_bottom_left = int(side * 0.3)
	shine.corner_radius_bottom_right = int(side * 0.3)
	shine.corner_detail = 16
	ci.draw_style_box(shine, Rect2(-side * 0.43, -side * 0.44, side * 0.86, side * 0.36))
	var fs := int(side * (0.74 if letter == "W" else 0.84))
	var font: Font = L.bold()
	var base := Vector2(-side / 2, fs * 0.355) + shift * side # half the height of a capital: centred on the face
	ci.draw_string(font, base + Vector2(0, side * 0.04), letter, HORIZONTAL_ALIGNMENT_CENTER, side, fs, Color(GOLD_DEEP, 0.8))
	ci.draw_string(font, base, letter, HORIZONTAL_ALIGNMENT_CENTER, side, fs, Color("#5A1F8C"))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Purl for the shop window: the mascot of the game with a bigger, livelier face.
func _ball(ci: Control, c: Vector2, r: float, body := TEAL, hi := TEAL_HI, deep := TEAL_DEEP) -> void:
	for k in 6: # soft shadow
		ci.draw_circle(c + Vector2(0, r * 0.12), r * (1.06 + k * 0.03), Color(0.2, 0.0, 0.3, 0.07), true, -1.0, true)
	# the loose end of the yarn
	var tail := _bezier(c + Vector2(-0.55, 0.72) * r, c + Vector2(-1.0, 1.25) * r, c + Vector2(-1.25, 0.75) * r, c + Vector2(-1.62, 1.12) * r, 30)
	ci.draw_polyline(tail, INK, r * 0.21, true)
	ci.draw_circle(tail[-1], r * 0.105, INK, true, -1.0, true)
	ci.draw_polyline(tail, body, r * 0.11, true)
	ci.draw_circle(tail[-1], r * 0.055, body, true, -1.0, true)
	ci.draw_circle(c, r * 1.075, INK, true, -1.0, true)
	# the ball, lighter towards the top left
	var steps := 40
	for k in steps:
		var u := float(k) / (steps - 1)
		var tone := deep.lerp(body, minf(u * 2.2, 1.0)).lerp(hi, maxf(u - 0.45, 0.0) * 1.1)
		ci.draw_circle(c + Vector2(-0.30, -0.36) * r * u, r * (1.0 - 0.72 * u), tone, true, -1.0, true)
	# strands wound round it: arcs of big circles, kept inside the ball
	for w: Array in [[Vector2(-1.15, -1.1), 1.35], [Vector2(-1.15, -1.1), 1.02], [Vector2(-1.15, -1.1), 0.70], [Vector2(-1.15, -1.1), 1.68], [Vector2(1.35, -0.75), 1.10], [Vector2(1.35, -0.75), 0.86], [Vector2(1.35, -0.75), 0.62],
			[Vector2(0.75, 1.5), 1.02], [Vector2(0.75, 1.5), 0.78], [Vector2(-0.95, 1.35), 0.92]]:
		var run := PackedVector2Array()
		for i in 241:
			var p: Vector2 = w[0] + Vector2.from_angle(i * TAU / 240.0) * float(w[1])
			if p.length() < 0.965:
				run.append(c + p * r)
			elif run.size() > 1:
				_strand(ci, run, r, hi, deep)
				run = PackedVector2Array()
			else:
				run = PackedVector2Array()
		if run.size() > 1:
			_strand(ci, run, r, hi, deep)
	# shine
	ci.draw_set_transform(c + Vector2(-0.50, -0.66) * r, -0.62, Vector2(1.0, 0.5))
	ci.draw_circle(Vector2.ZERO, r * 0.21, Color(1, 1, 1, 0.75), true, -1.0, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# eyes
	for side: float in [-1.0, 1.0]:
		var e := c + Vector2(side * 0.37, -0.10) * r
		ci.draw_set_transform(e, 0.0, Vector2(0.88, 1.0))
		ci.draw_circle(Vector2.ZERO, r * 0.335, INK, true, -1.0, true)
		ci.draw_circle(Vector2.ZERO, r * 0.29, Color.WHITE, true, -1.0, true)
		ci.draw_circle(Vector2(-side * 0.035, 0.02) * r, r * 0.205, INK, true, -1.0, true)
		ci.draw_circle(Vector2(-0.075, -0.075) * r, r * 0.085, Color.WHITE, true, -1.0, true)
		ci.draw_circle(Vector2(0.06, 0.10) * r, r * 0.04, Color.WHITE, true, -1.0, true)
		ci.draw_set_transform(c + Vector2(side * 0.70, 0.27) * r, 0.0, Vector2(1.0, 0.68))
		ci.draw_circle(Vector2.ZERO, r * 0.145, Color("#FF7FA8"), true, -1.0, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# an open smile with a tongue
	_mouth(ci, c + Vector2(0, 0.27) * r, r * 0.30, r * 0.36, INK)
	_mouth(ci, c + Vector2(0, 0.305) * r, r * 0.235, r * 0.275, Color("#8E1546"))
	ci.draw_set_transform(c + Vector2(0, 0.49) * r, 0.0, Vector2(1.0, 0.62))
	ci.draw_circle(Vector2.ZERO, r * 0.115, Color("#FF6F91"), true, -1.0, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A groove between two turns of yarn, with the light on its lower side.
func _strand(ci: Control, run: PackedVector2Array, r: float, hi: Color, deep: Color) -> void:
	var lit := PackedVector2Array()
	for p in run:
		lit.append(p + Vector2(0.02, 0.035) * r)
	ci.draw_polyline(lit, Color(hi, 0.45), r * 0.035, true)
	ci.draw_polyline(run, Color(deep, 0.85), r * 0.045, true)


## A half-moon, flat side up.
func _mouth(ci: Control, c: Vector2, w: float, h: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 33:
		var a := PI * i / 32.0
		pts.append(c + Vector2(cos(a) * w, sin(a) * h))
	ci.draw_colored_polygon(pts, col)


func _bezier(a: Vector2, b: Vector2, c: Vector2, d: Vector2, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		var u := 1.0 - t
		pts.append(a * u * u * u + b * 3.0 * u * u * t + c * 3.0 * u * t * t + d * t * t * t)
	return pts


## Android 13 themed icon: the tilted tile outline with its P, and Purl's round body.
func _paint_mono(ci: Control, px: float) -> void:
	var s := px * 0.63
	var o := Vector2((px - s) / 2.0, (px - s) / 2.0)
	var tile_c := o + Vector2(0.385, 0.375) * s
	var side := s * 0.56
	ci.draw_set_transform(tile_c, -0.16, Vector2.ONE)
	var b := StyleBoxFlat.new()
	b.draw_center = false
	b.border_color = Color.WHITE
	b.set_border_width_all(int(side * 0.08))
	b.set_corner_radius_all(int(side * 0.22))
	ci.draw_style_box(b, Rect2(-side / 2, -side / 2, side, side))
	var fs := int(side * 0.78)
	var font: Font = L.bold()
	ci.draw_string(font, Vector2(-side / 2, (font.get_ascent(fs) - font.get_descent(fs)) * 0.5 - side * 0.02), "P",
		HORIZONTAL_ALIGNMENT_CENTER, side, fs, Color.WHITE)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var c := o + Vector2(0.625, 0.635) * s # the ball hides the tile behind it, then its outline and face
	var r := s * 0.295
	ci.draw_circle(c, r * 1.12, Color(0, 0, 0, 1), true, -1.0, true) # black = cut out, see _run
	ci.draw_circle(c, r, Color.WHITE, true, -1.0, true)
	for way: float in [-1.0, 1.0]:
		ci.draw_circle(c + Vector2(way * 0.37, -0.10) * r, r * 0.20, Color(0, 0, 0, 1), true, -1.0, true)
	_mouth(ci, c + Vector2(0, 0.27) * r, r * 0.30, r * 0.34, Color(0, 0, 0, 1))



## Google Play feature graphic, 1024 x 500, no alpha: Purl, and the name as two solved rows of
## the game, PURL over WORD, with the first headline of the screenshots under it.
func _paint_feature(ci: Control, caption: String) -> void:
	var area := Vector2(1024, 500)
	_background(ci, area, Vector2(250, 250))
	# the yarn of the screenshots, right across
	var pts := PackedVector2Array()
	for i in 121:
		var x := -20.0 + i * 9.0
		pts.append(Vector2(x, 440.0 + 26.0 * sin(x / 1024.0 * TAU + 0.6)))
	ci.draw_polyline(pts, INK, 27.0, true)
	ci.draw_polyline(pts, GOLD, 17.0, true)
	for i in range(1, pts.size() - 1, 2):
		var d := (pts[i + 1] - pts[i - 1]).normalized()
		ci.draw_line(pts[i] - d.orthogonal() * 7.0 - d * 4.0, pts[i] + d.orthogonal() * 7.0 + d * 4.0, GOLD_DEEP, 3.0, true)
	_ball(ci, Vector2(236, 262), 172.0)
	for r in 2:
		for i in 4:
			_tile(ci, Vector2(542 + i * 122, 92 + r * 128), 104.0, [-0.05, 0.03, -0.02, 0.05][(i + r) % 4], ["PURL", "WORD"][r][i])
	# the promise on one line, as large as fits
	var font: Font = L.bold()
	var text := caption.replace("*", "")
	var parts := text.split("\n")
	var fs := 46
	var gap := 12.0
	while fs > 20 and font.get_string_size(parts[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + font.get_string_size(parts[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + gap > 545.0:
		fs -= 1
	var w0 := font.get_string_size(parts[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var w1 := font.get_string_size(parts[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var two := fs < 30 # too long for one line: two lines read better than small type
	if two:
		fs = 36
		w0 = font.get_string_size(parts[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		w1 = font.get_string_size(parts[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var rtl := text.unicode_at(0) >= 0x0600 and text.unicode_at(0) < 0x0700
	var left := 725.0 - (w0 + w1 + gap) / 2.0
	for i in 2:
		var at := Vector2(left + ((w0 + gap) if i == 1 else 0.0), 352)
		if rtl: # Arabic: the first part stands on the right
			at.x = left + ((w1 + gap) if i == 0 else 0.0)
		if two:
			at = Vector2(725.0 - [w0, w1][i] / 2.0, 332 + i * 42)
		ci.draw_string_outline(font, at + Vector2(0, 4), parts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 12, Color(INK, 0.5))
		ci.draw_string_outline(font, at, parts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 11, INK)
		ci.draw_string(font, at, parts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, GOLD if i == 1 else Color.WHITE)
	for p: Array in [[Vector2(52, 70), 26.0], [Vector2(432, 62), 20.0], [Vector2(985, 40), 18.0], [Vector2(66, 396), 16.0], [Vector2(462, 300), 13.0]]:
		L.spark(ci, p[0], p[1], Color.WHITE, 0.0)


func _render_feature(caption: String, path: String) -> void:
	var img: Image = await _shoot(Vector2i(1024, 500), func(ci): _paint_feature(ci, caption), false)
	img.convert(Image.FORMAT_RGB8)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	img.save_png(path)
	print("Wrote ", path)


func _run() -> void:
	L = load("res://src/ui/look.gd")
	var args := OS.get_cmdline_user_args()
	var icons := ProjectSettings.globalize_path("res://assets/icons")
	var real := ProjectSettings.globalize_path("res://").path_join("../../play-store/purlword").simplify_path()
	var kit := real
	if args.size() > 0:
		icons = args[0]
		kit = args[0]
	DirAccess.make_dir_recursive_absolute(icons)
	await _render(512, "full", icons.path_join("icon_512.png"))
	await _render(192, "legacy", icons.path_join("launcher_192.png"))
	await _render(432, "fore", icons.path_join("launcher_foreground_432.png"))
	await _render(432, "back", icons.path_join("launcher_background_432.png"))
	var mono: Image = await _shoot(Vector2i(432, 432), func(ci): _paint_mono(ci, 432.0), true)
	for y in 432: # what is black becomes transparent: only the white shape stays
		for x in 432:
			var c := mono.get_pixel(x, y)
			mono.set_pixel(x, y, Color(1, 1, 1, clampf(c.a * c.r, 0.0, 1.0)))
	mono.save_png(icons.path_join("launcher_monochrome_432.png"))
	if not DirAccess.dir_exists_absolute(real): # the Play kit, when the workspace is around
		quit()
		return
	DirAccess.make_dir_recursive_absolute(kit.path_join("graphics"))
	Image.load_from_file(icons.path_join("icon_512.png")).save_png(kit.path_join("graphics/icon-512.png"))
	var captions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(real.path_join("tools/captions-marked.json")))
	for locale: String in captions:
		if locale != "en-GB":
			await _render_feature(String(captions[locale][0]), kit.path_join("graphics" if locale == "en-US" else "localized/%s/graphics" % locale).path_join("feature-graphic-1024x500.png"))
	quit()
