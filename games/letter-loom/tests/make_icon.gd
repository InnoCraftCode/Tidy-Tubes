extends SceneTree
## Renders the Purlword app icon and the Android launcher layers into assets/icons (needs a
## window). Drawn look since 2026-12-22: the tile, the yarn and the WORD tiles carry an ink line,
## Purl is the Blender picture (assets/icons2d/purl_body.png). One bold idea that reads at 48 px: a big golden "P" tile, tilted, wrapped in yarn by
## Purl the yarn ball, on a deep plum sunburst (the colour of the game's HUD; stands out on
## Google Play's white, unlike the old cream icon).
##   Godot_v4.7.2-stable_win64_console.exe --path . --script res://tests/make_icon.gd
## Kinds: "full" (Play 512: full-bleed square, Play applies its own mask), "legacy" (192, rounded
## corners), "fore" (art inside the adaptive safe zone, transparent), "back" (background only),
## "mono" (Android 13 themed icon: one white shape).


var L  ## the Look script, loaded once the autoloads exist (it refers to Game)

const PLUM_HI := Color("#8A4FB0")
const PLUM_MID := Color("#5B2F78")
const PLUM_EDGE := Color("#2A1436")
const YARN := Color("#F0524A")       ## the wrapping thread: coral, the badge colour
const YARN_DEEP := Color("#B8322C")
const INK := Color("#1E1027")        ## the drawn look's ink line


func _init() -> void:
	_run.call_deferred()


func _render(px: int, kind: String, path: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(px, px)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var canvas := Control.new()
	canvas.size = Vector2(px, px)
	canvas.draw.connect(func(): _paint(canvas, float(px), kind))
	vp.add_child(canvas)
	root.add_child(vp)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	if kind == "legacy":
		_round_corners(img, px * 0.22)
	img.save_png(path)
	vp.queue_free()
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
		_background(ci, px)
	if kind == "back":
		return
	# adaptive icons keep the art inside the 66/108 safe circle
	var s := px * (0.70 if kind == "fore" else 1.0)
	var o := Vector2((px - s) / 2.0, (px - s) / 2.0)
	_art(ci, o, s)


## Deep plum with a lighter heart at c, soft rays and a faint knitted texture; px is the scale,
## area the size to fill (a square of px by default).
func _background(ci: Control, px: float, area := Vector2.ZERO, c := Vector2(-1, -1)) -> void:
	if area == Vector2.ZERO:
		area = Vector2(px, px)
	if c.x < 0.0:
		c = Vector2(px * 0.5, px * 0.44)
	ci.draw_rect(Rect2(Vector2.ZERO, area), PLUM_EDGE)
	_radial(ci, c, maxf(px * 0.95, area.x - c.x + px * 0.2), PLUM_MID, PLUM_EDGE)
	# sunburst rays, like the home screen
	var reach := area.length() * 1.2
	for i in 16:
		var a := i * TAU / 16.0
		var pts := PackedVector2Array([c, c + Vector2(cos(a - 0.09), sin(a - 0.09)) * reach, c + Vector2(cos(a + 0.09), sin(a + 0.09)) * reach])
		ci.draw_colored_polygon(pts, Color(1, 1, 1, 0.045))
	_radial(ci, c, px * 0.42, Color(PLUM_HI, 0.85), Color(PLUM_HI, 0.0))
	# knit stitches: rows of small Vs, barely there
	var step := px / 13.0
	for row in int(area.y / (step * 0.8)) + 2:
		for col in int(area.x / step) + 2:
			var p := Vector2(col * step + (step * 0.5 if row % 2 == 1 else 0.0), row * step * 0.8)
			var v := PackedVector2Array([p + Vector2(-step * 0.22, -step * 0.14), p + Vector2(0, step * 0.14), p + Vector2(step * 0.22, -step * 0.14)])
			ci.draw_polyline(v, Color(1, 1, 1, 0.035), maxf(1.0, px / 260.0), true)


func _radial(ci: CanvasItem, c: Vector2, r: float, inner: Color, outer: Color) -> void:
	var n := 64
	for i in n:
		var a0 := i * TAU / n
		var a1 := (i + 1) * TAU / n
		ci.draw_polygon(PackedVector2Array([c, c + Vector2(cos(a0), sin(a0)) * r, c + Vector2(cos(a1), sin(a1)) * r]),
			PackedColorArray([inner, outer, outer]))


## The tile, the yarn and Purl, in a square of side s at o.
func _art(ci: Control, o: Vector2, s: float) -> void:
	var tile_c := o + Vector2(s * 0.46, s * 0.45)
	var side := s * 0.50
	var tilt := -0.14
	var purl_c := o + Vector2(s * 0.71, s * 0.71)
	var purl_r := s * 0.155

	# soft drop shadow under the tile
	ci.draw_set_transform(tile_c + Vector2(s * 0.02, s * 0.045), tilt, Vector2.ONE)
	var sh := StyleBoxFlat.new()
	sh.bg_color = Color(0, 0, 0, 0.30)
	sh.set_corner_radius_all(int(side * 0.22))
	sh.shadow_color = Color(0, 0, 0, 0.25)
	sh.shadow_size = int(s * 0.03)
	ci.draw_style_box(sh, Rect2(-side / 2, -side / 2, side, side))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# One strand of Purl's own yarn, in tile coordinates: out of Purl, across the tile's lower face,
	# out past its left edge, round the top-left corner and away behind the tile. All of it is
	# drawn under the tile first, then the part across the face again on top: a real wrap.
	var k := side
	var across := _bezier(Vector2(0.30, 0.47) * k, Vector2(0.0, 0.52) * k, Vector2(-0.40, 0.44) * k, Vector2(-0.64, 0.26) * k, 24)
	var around := _bezier(Vector2(-0.64, 0.26) * k, Vector2(-0.88, 0.04) * k, Vector2(-0.62, -0.88) * k, Vector2(0.18, -0.42) * k, 32)
	ci.draw_set_transform(tile_c, tilt, Vector2.ONE)
	var whole := across.duplicate()
	whole.append_array(around)
	_thread(ci, whole, s)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# the golden tile: an ink line round it, a thick edge, a flat face with its own ink line
	ci.draw_set_transform(tile_c, tilt, Vector2.ONE)
	var line := side * 0.035
	var edge := StyleBoxFlat.new()
	edge.bg_color = L.HONEY_DEEP
	edge.border_color = INK
	edge.set_border_width_all(int(line))
	edge.set_corner_radius_all(int(side * 0.22))
	ci.draw_style_box(edge, Rect2(-side / 2, -side / 2, side, side * 1.08).grow(line * 0.5))
	var face := StyleBoxFlat.new()
	face.bg_color = L.HONEY
	face.border_color = INK
	face.set_border_width_all(int(line))
	face.set_corner_radius_all(int(side * 0.22))
	ci.draw_style_box(face, Rect2(-side / 2, -side / 2, side, side).grow(line * 0.5))
	var gloss := StyleBoxFlat.new()
	gloss.bg_color = Color("#FFE7A8")
	gloss.corner_radius_top_left = int(side * 0.2)
	gloss.corner_radius_top_right = int(side * 0.2)
	gloss.corner_radius_bottom_left = int(side * 0.4)
	gloss.corner_radius_bottom_right = int(side * 0.4)
	ci.draw_style_box(gloss, Rect2(-side * 0.42, -side * 0.45, side * 0.84, side * 0.34))
	var fs := int(side * 0.78)
	var font: Font = L.bold()
	var asc := font.get_ascent(fs)
	var desc := font.get_descent(fs)
	var base := Vector2(-side / 2, (asc - desc) * 0.5 - side * 0.02)
	ci.draw_string(font, base + Vector2(0, side * 0.05), "P", HORIZONTAL_ALIGNMENT_CENTER, side, fs, Color(L.PLUM_DEEP, 0.35))
	ci.draw_string(font, base, "P", HORIZONTAL_ALIGNMENT_CENTER, side, fs, L.PLUM)
	# the strand in front, across the lower face
	_thread(ci, across, s)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Purl, happy, winking, hugging the corner
	L.purl(ci, purl_c, purl_r, 0.5, 0.0, 1.0, -0.6, "wink", false)

	# two sparks
	L.spark(ci, o + Vector2(s * 0.80, s * 0.20), s * 0.055, Color("#FFE7A3"), 0.2)
	L.spark(ci, o + Vector2(s * 0.88, s * 0.36), s * 0.028, Color("#FFE7A3"), 0.5)
	L.spark(ci, o + Vector2(s * 0.16, s * 0.84), s * 0.03, Color(1, 1, 1, 0.8), 0.1)


func _bezier(a: Vector2, b: Vector2, c: Vector2, d: Vector2, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		var u := 1.0 - t
		pts.append(a * u * u * u + b * 3.0 * u * u * t + c * 3.0 * u * t * t + d * t * t * t)
	return pts


## A plump strand of yarn: dark outline, coral body, a light twist on top.
func _thread(ci: CanvasItem, pts: PackedVector2Array, s: float) -> void:
	var w := s * 0.034
	ci.draw_polyline(pts, INK, w * 1.6, true)
	ci.draw_polyline(pts, L.TEAL, w, true)
	var hi := PackedVector2Array()
	for p in pts:
		hi.append(p + Vector2(-w * 0.12, -w * 0.18))
	ci.draw_polyline(hi, Color(1, 1, 1, 0.35), w * 0.3, true)


## Android 13 themed icon: the tilted tile outline with its P, and Purl's round body.
func _paint_mono(ci: Control, px: float) -> void:
	var s := px * 0.70
	var o := Vector2((px - s) / 2.0, (px - s) / 2.0)
	var tile_c := o + Vector2(s * 0.46, s * 0.45)
	var side := s * 0.50
	ci.draw_set_transform(tile_c, -0.14, Vector2.ONE)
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
	ci.draw_circle(o + Vector2(s * 0.71, s * 0.71), s * 0.155, Color.WHITE)


## Google Play feature graphic, 1024 x 500, no alpha: the icon art on the left, the name and the
## promise on the right, on the same plum sunburst.
func _render_feature(path: String) -> void:
	var size := Vector2i(1024, 500)
	var vp := SubViewport.new()
	vp.size = size
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var canvas := Control.new()
	canvas.size = Vector2(size)
	canvas.draw.connect(func(): _paint_feature(canvas, Vector2(size)))
	vp.add_child(canvas)
	root.add_child(vp)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.save_png(path)
	vp.queue_free()
	print("Wrote ", path)


func _paint_feature(ci: Control, area: Vector2) -> void:
	_background(ci, 620.0, area, Vector2(260, 240))
	_art(ci, Vector2(28, 18), 470.0)
	var font: Font = L.bold()
	ci.draw_string_outline(font, Vector2(500, 212), "Purlword", HORIZONTAL_ALIGNMENT_LEFT, -1, 118, 18, INK)
	ci.draw_string_outline(font, Vector2(500, 206), "Purlword", HORIZONTAL_ALIGNMENT_LEFT, -1, 118, 14, INK)
	ci.draw_string(font, Vector2(500, 206), "Purlword", HORIZONTAL_ALIGNMENT_LEFT, -1, 118, Color.WHITE)
	ci.draw_string(L.font(), Vector2(506, 256), "Slide columns and rows.", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("#EBDDF5"))
	ci.draw_string(L.font(), Vector2(506, 292), "Make every row a word.", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("#EBDDF5"))
	var cell := 74.0
	for c in 4:
		var r := Rect2(Vector2(506 + c * (cell + 12), 322), Vector2(cell, cell))
		var edge := StyleBoxFlat.new()
		edge.bg_color = L.HONEY_DEEP
		edge.border_color = INK
		edge.set_border_width_all(4)
		edge.set_corner_radius_all(16)
		ci.draw_style_box(edge, Rect2(r.position, r.size + Vector2(0, 8)).grow(2))
		var face := StyleBoxFlat.new()
		face.bg_color = L.HONEY
		face.border_color = INK
		face.set_border_width_all(4)
		face.set_corner_radius_all(16)
		ci.draw_style_box(face, r.grow(2))
		var shine := StyleBoxFlat.new()
		shine.bg_color = Color(1, 1, 1, 0.45)
		shine.set_corner_radius_all(4)
		ci.draw_style_box(shine, Rect2(r.position + Vector2(10, 7), Vector2(r.size.x - 20, 7)))
		ci.draw_string(font, r.position + Vector2(0, 56), "WORD"[c], HORIZONTAL_ALIGNMENT_CENTER, cell, 48, L.PLUM)
	L.spark(ci, Vector2(890, 120), 20.0, Color("#FFE7A3"), 0.3)
	L.spark(ci, Vector2(930, 330), 12.0, Color("#FFE7A3"), 0.6)


func _run() -> void:
	L = load("res://src/ui/look.gd")
	DirAccess.make_dir_recursive_absolute("res://assets/icons")
	await _render(512, "full", "res://assets/icons/icon_512.png")
	await _render(192, "legacy", "res://assets/icons/launcher_192.png")
	await _render(432, "fore", "res://assets/icons/launcher_foreground_432.png")
	await _render(432, "back", "res://assets/icons/launcher_background_432.png")
	await _render(432, "mono", "res://assets/icons/launcher_monochrome_432.png")
	# the Play kit, when the workspace is around: same art, one source
	var kit := ProjectSettings.globalize_path("res://").path_join("../../play-store/purlword/graphics").simplify_path()
	if DirAccess.dir_exists_absolute(kit):
		await _render_feature(kit.path_join("feature-graphic-1024x500.png"))
		Image.load_from_file(ProjectSettings.globalize_path("res://assets/icons/icon_512.png")).save_png(kit.path_join("icon-512.png"))
		print("Wrote ", kit.path_join("icon-512.png"))
	quit()
