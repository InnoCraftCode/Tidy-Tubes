class_name Look
extends RefCounted
## Colours, fonts and the theme. Letter Loom is a warm daytime game: cream paper, wooden loom,
## white letter tiles that turn honey-gold when their row reads a word (lit = word, the one
## rule the player reads at a glance).

const PAPER := Color("#FBF1DE")
const PAPER_DEEP := Color("#F1DFBF")
const WOOD := Color("#B98A5A")
const WOOD_DARK := Color("#8A6238")
const INK := Color("#3B2F2F")
const INK_SOFT := Color("#7A6A5E")
const TILE := Color("#FFFFFF")
const HONEY := Color("#FFC857")
const HONEY_DEEP := Color("#E8A32E")
const TEAL := Color("#2A9D8F")
const TEAL_DEEP := Color("#1F7A6F")

static var _bold: Font
static var _text: Font


static func bold() -> Font:
	if _bold == null:
		# glass look: Nunito heavy, a rounded system-like face (Baloo 2 stays the Devanagari fallback)
		_bold = _weighted("res://assets/fonts/Nunito.ttf", 900) if GLASS else _weighted("res://assets/fonts/Baloo2.ttf", 800)
	return _bold


static func font() -> Font:
	if _text == null:
		_text = _weighted("res://assets/fonts/Nunito.ttf", 700)
	return _text


static func _weighted(path: String, weight: int) -> Font:
	var v := FontVariation.new()
	v.base_font = load(path)
	v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	# Other scripts (2026-12-23): Arabic in Baloo Bhaijaan 2 (the Arabic Baloo), Devanagari in Baloo 2
	# (Nunito has none); Chinese and Japanese fall back to the phone's own fonts.
	var fallbacks: Array[Font] = []
	for extra in ["res://assets/fonts/BalooBhaijaan2.ttf", "res://assets/fonts/Baloo2.ttf"]:
		if extra == path:
			continue
		var f := FontVariation.new()
		f.base_font = load(extra)
		f.variation_opentype = v.variation_opentype
		fallbacks.append(f)
	v.fallbacks = fallbacks
	return v


static func box(fill: Color, border: Color, radius := 22) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = border
	b.set_border_width_all(0)
	b.border_width_bottom = 6
	b.set_corner_radius_all(radius)
	b.content_margin_left = 22
	b.content_margin_right = 22
	b.content_margin_top = 12
	b.content_margin_bottom = 16
	return b


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 28
	t.set_stylebox("normal", "Button", ButtonArt.box(Color("#3DB5A6"), TEAL, TEAL_DEEP.darkened(0.15)))
	t.set_stylebox("hover", "Button", ButtonArt.box(Color("#4CC3B4"), Color("#30A597"), TEAL_DEEP.darkened(0.15)))
	t.set_stylebox("pressed", "Button", ButtonArt.box(TEAL, TEAL_DEEP, TEAL_DEEP.darkened(0.25), true))
	t.set_stylebox("disabled", "Button", ButtonArt.box(Color("#CFC3B3"), Color("#BFB2A1"), Color("#A89A88")))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(state, "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.8))
	t.set_color("font_color", "Label", INK)
	return t


## The quieter second-rank button (cream with a wooden edge).
static func soften(b: Button) -> void:
	if GLASS: # a milky see-through key
		b.add_theme_stylebox_override("normal", ButtonArt.box(Color(1, 1, 1, 0.9), Color(1, 0.98, 0.95, 0.72), Color(PLUM_DEEP, 0.4)))
		b.add_theme_stylebox_override("hover", ButtonArt.box(Color(1, 1, 1, 0.95), Color(1, 0.98, 0.95, 0.8), Color(PLUM_DEEP, 0.4)))
		b.add_theme_stylebox_override("pressed", ButtonArt.box(Color(0.97, 0.95, 0.92, 0.9), Color(0.94, 0.91, 0.87, 0.8), Color(PLUM_DEEP, 0.4), true))
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(state, INK)
		return
	b.add_theme_stylebox_override("normal", ButtonArt.box(Color("#FFF8EC"), Color("#F3E2C3"), WOOD))
	b.add_theme_stylebox_override("hover", ButtonArt.box(Color("#FFFBF3"), Color("#F6E8CE"), WOOD))
	b.add_theme_stylebox_override("pressed", ButtonArt.box(Color("#F3E2C3"), Color("#E9D3AC"), WOOD_DARK, true))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, INK)


## The reward button (honey gold): collect, buy, claim.
static func gild(b: Button) -> void:
	b.add_theme_stylebox_override("normal", ButtonArt.box(Color("#FFD979"), HONEY, HONEY_DEEP.darkened(0.15)))
	b.add_theme_stylebox_override("hover", ButtonArt.box(Color("#FFE08F"), Color("#FFCF66"), HONEY_DEEP.darkened(0.15)))
	b.add_theme_stylebox_override("pressed", ButtonArt.box(HONEY, HONEY_DEEP, HONEY_DEEP.darkened(0.3), true))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, INK)


static func star(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var key := col.to_rgba32()
	if not _stars.has(key): # one shape per colour, kept on the graphics chip
		var pts := PackedVector2Array()
		var cols := PackedColorArray() # light from above
		for i in 10:
			var a := -PI / 2.0 + i * PI / 5.0
			var p := Vector2(cos(a), sin(a)) * (1.0 if i % 2 == 0 else 0.45)
			pts.append(p)
			cols.append(col.lightened(0.32).lerp(col.darkened(0.14), clampf((p.y + 1.0) / 2.0, 0.0, 1.0)))
		var parts := []
		parts.resize(Mesh.ARRAY_MAX)
		parts[Mesh.ARRAY_VERTEX] = pts
		parts[Mesh.ARRAY_COLOR] = cols
		parts[Mesh.ARRAY_INDEX] = Geometry2D.triangulate_polygon(pts)
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
		_stars[key] = mesh
	ci.draw_mesh(_stars[key], null, Transform2D(0.0, Vector2(r, r), 0.0, c))


static var _stars := {}


## Letter tiles: honey when the row is a word. High contrast (setting) darkens edges and ink.
## Unlit tiles follow the equipped tile style; lit tiles are honey in every style.
static func tile_fill(lit: bool) -> Color:
	if Game.high_contrast:
		return Color("#FFB627") if lit else Color.WHITE
	return HONEY if lit else Styles.colour(Game.tile_style, "face")


static func tile_edge(lit: bool) -> Color:
	if Game.high_contrast:
		return INK
	return HONEY_DEEP if lit else Styles.colour(Game.tile_style, "edge")


static func tile_ink(lit: bool) -> Color:
	if lit or Game.high_contrast:
		return INK
	return Styles.colour(Game.tile_style, "ink")


## The shared animated background: the equipped paper colour, a faint woven texture, slow
## threads drifting across and a few pale letter tiles floating up. Calm animations: still.
static var _soft: GradientTexture2D


## A round soft-edged light: white in the middle, fading to nothing.
static func soft() -> Texture2D:
	if _soft == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0)])
		_soft = GradientTexture2D.new()
		_soft.gradient = g
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = 128
		_soft.height = 128
	return _soft


static var _disc: Texture2D

## A white disc with a smooth edge, made once. draw_circle() builds a new shape on the graphics
## chip for every circle of every frame; pictures are drawn in batches instead (2026-12-24: the home
## map ran at 20 images a second on the emulator because of it).
static func disc_texture() -> Texture2D:
	if _disc == null:
		var half := 64
		var img := Image.create_empty(half * 2, half * 2, false, Image.FORMAT_RGBA8)
		img.fill(Color(1, 1, 1, 0))
		for y in half:
			for x in half:
				var a := clampf(half - 0.5 - Vector2(x + 0.5, y + 0.5).length(), 0.0, 1.0)
				if a <= 0.0:
					break
				var col := Color(1, 1, 1, a)
				img.set_pixel(half + x, half + y, col)
				img.set_pixel(half - 1 - x, half + y, col)
				img.set_pixel(half + x, half - 1 - y, col)
				img.set_pixel(half - 1 - x, half - 1 - y, col)
		img.generate_mipmaps()
		_disc = ImageTexture.create_from_image(img)
	return _disc


## A filled circle (use this instead of draw_circle in anything drawn again and again).
static func disc(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ellipse(ci, c, r, r, col)


static func ellipse(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color) -> void:
	if rx > 0.0 and ry > 0.0:
		ci.draw_texture_rect(disc_texture(), Rect2(c - Vector2(rx, ry), Vector2(rx, ry) * 2.0), false, col)


## A soft blob of colour (light, shade, haze) centred on c.
static func glow(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color) -> void:
	ci.draw_texture_rect(soft(), Rect2(c - Vector2(rx, ry), Vector2(rx, ry) * 2.0), false, col)


## Depth: the level screen asks for a small shift while a column is dragged; far things move
## less than near ones. main.gd eases `parallax` towards `parallax_target` and clears the target.
static var parallax := Vector2.ZERO
## Time between two drawings of things that only drift: 30 a second, whatever the frame rate
## (a little under 1/30 s so a 30 or 60 fps frame never just misses it).
const CALM_S := 0.028
static var parallax_target := Vector2.ZERO


static func backdrop(ci: CanvasItem, size: Vector2, t: float) -> void:
	var id := Game.bg_style
	var top := Styles.colour(id, "top")
	var bottom := Styles.colour(id, "bottom")
	var thread := Styles.colour(id, "thread")
	var mid := top.lerp(bottom, 0.42)
	var h2 := size.y * 0.5
	ci.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, h2), Vector2(0, h2)]), PackedColorArray([top, top, mid, mid]))
	ci.draw_polygon(PackedVector2Array([Vector2(0, h2), Vector2(size.x, h2), size, Vector2(0, size.y)]), PackedColorArray([mid, mid, bottom, bottom]))
	var tt := 0.0 if Game.reduce_motion else t
	# warm light pouring from the top, deeper colour pooling in the bottom corners
	glow(ci, Vector2(size.x * 0.5, -size.y * 0.04), size.x * 1.05, size.y * 0.55, Color(1, 1, 1, 0.42))
	var deep := bottom.darkened(0.22)
	glow(ci, Vector2(0, size.y), size.x * 0.8, size.y * 0.42, Color(deep, 0.4))
	glow(ci, Vector2(size.x, size.y), size.x * 0.8, size.y * 0.42, Color(deep, 0.4))
	# big balls of yarn far behind, out of focus, drifting slowly
	for k in 4:
		var yw := 170.0 + k * 46.0
		var yy := size.y + yw - fmod(tt * (5.0 + k * 1.6) + k * 517.0, size.y + yw * 2.0)
		var yx := size.x * fmod(0.16 + k * 0.31, 1.0) + sin(tt * 0.23 + k * 2.0) * 26.0
		sprite(ci, "yarn_soft", Vector2(yx, yy) + parallax * 0.6, yw, Color(tint(thread.lerp(top, 0.45)), 0.34))
	# soft lights drifting up
	for k in 9:
		var by := size.y + 80.0 - fmod(tt * (9.0 + k * 2.0) + k * 173.0, size.y + 160.0)
		var bx := size.x * fmod(0.07 + k * 0.29, 1.0) + sin(tt * 0.5 + k) * 20.0
		var br := 30.0 + (k % 4) * 22.0
		glow(ci, Vector2(bx, by) + parallax * 1.0, br, br, Color(1, 1, 1, 0.26))
	for k in 5:
		var pts := PackedVector2Array()
		var y0 := size.y * (0.12 + 0.19 * k)
		for i in 25:
			var x := size.x * (i / 24.0)
			pts.append(Vector2(x, y0 + sin(i * 0.35 + tt * (0.25 + k * 0.05) + k * 1.7) * (18.0 + k * 4.0)))
		ci.draw_polyline(pts, Color(thread.darkened(0.12), 0.16), 7.0, true)
		ci.draw_polyline(pts, Color(thread, 0.6), 3.0, true)
	var tile := icon3d("tile")
	for k in 7:
		var speed := 14.0 + k * 3.0
		var y := size.y + 60.0 - fmod(tt * speed + k * 211.0, size.y + 140.0)
		var x := size.x * fmod(0.13 + k * 0.37, 1.0)
		var rot := sin(tt * 0.4 + k) * 0.35
		ci.draw_set_transform(Vector2(x, y) + parallax * 1.8, rot, Vector2.ONE)
		var r := Rect2(-20, -20, 40, 40)
		if tile != null:
			ci.draw_texture_rect(tile, r, false, Color(1.3, 1.3, 1.3, 0.5))
		else:
			var b := StyleBoxFlat.new()
			b.bg_color = Color(1, 1, 1, 0.35)
			b.set_corner_radius_all(8)
			ci.draw_style_box(b, r)
		ci.draw_string(bold(), Vector2(-18, 8), "LOOMWORD"[k], HORIZONTAL_ALIGNMENT_CENTER, 36, 24, Color(thread.darkened(0.15), 0.5))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A four-point sparkle (for word, star and reward moments).
static func spark(ci: CanvasItem, c: Vector2, r: float, col: Color, rot := 0.0) -> void:
	if r < 0.5: # nothing to see, and a polygon this small cannot be filled
		return
	var pts := PackedVector2Array()
	for i in 8:
		var a := rot + i * PI / 4.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.28))
	ci.draw_colored_polygon(pts, col)


## Stitch colours of the tapestry pictures (keys in Tapestry.PICTURES).
const STITCH := {".": Color("#F6E7CC"), "h": HONEY, "H": HONEY_DEEP, "t": TEAL, "T": TEAL_DEEP,
	"w": WOOD, "W": WOOD_DARK, "r": Color("#E76F51"), "p": Color("#F4A6A0"), "g": Color("#8AB17D"),
	"b": Color("#8EC5E6"), "o": Color("#FFFFFF"), "k": INK}


## A tapestry in a square: stitched cells in colour, the others as a faint promise of the picture.
## fresh / fresh_u: the newest stitch (index in the fill order) pops in as fresh_u goes 0 -> 1.
static func tapestry(ci: CanvasItem, rect: Rect2, k: int, filled: int, fresh := -1, fresh_u := 1.0) -> void:
	var rows := Tapestry.rows_of(k)
	var n := rows.size()
	var cell := rect.size.x / n
	var done := {}
	var order := Tapestry.order(k)
	for i in mini(filled, order.size()):
		done[order[i]] = true
	var fresh_cell := order[fresh] if fresh >= 0 and fresh < order.size() else -1
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("#FFF8EC")
	frame.border_color = WOOD
	frame.set_border_width_all(maxi(2, int(cell * 0.12)))
	frame.set_corner_radius_all(int(cell * 0.3))
	ci.draw_style_box(frame, rect.grow(cell * 0.35))
	for r in n:
		for c in n:
			var col: Color = STITCH.get(rows[r][c], STITCH["."])
			var at := Rect2(rect.position + Vector2(c, r) * cell, Vector2(cell, cell))
			if done.has(r * n + c):
				if r * n + c == fresh_cell and fresh_u < 1.0:
					var pop := sin(fresh_u * PI) * cell * 0.25
					at = at.grow(pop)
					ci.draw_rect(at.grow(cell * 0.12), Color(HONEY, 0.5 * sin(fresh_u * PI)))
				ci.draw_rect(at.grow(-cell * 0.06), col)
				# a stitch: two small diagonal threads
				ci.draw_line(at.position + Vector2(cell * 0.25, cell * 0.25), at.end - Vector2(cell * 0.25, cell * 0.25), Color(col.darkened(0.25), 0.45), maxf(1.0, cell * 0.07), true)
				ci.draw_line(Vector2(at.end.x - cell * 0.25, at.position.y + cell * 0.25), Vector2(at.position.x + cell * 0.25, at.end.y - cell * 0.25), Color(col.darkened(0.25), 0.45), maxf(1.0, cell * 0.07), true)
			else:
				ci.draw_rect(at.grow(-cell * 0.3), Color(col, 0.22))


static func coin(ci: CanvasItem, c: Vector2, r: float) -> void:
	var tex := icon3d("coin")
	if tex != null:
		ci.draw_texture_rect(tex, Rect2(c - Vector2(r, r) * 1.65, Vector2(r, r) * 3.3), false)
		return
	orb(ci, c, r, HONEY, HONEY_DEEP.darkened(0.2))
	orb(ci, c, r * 0.78, Color("#FFE694"), HONEY)
	orb(ci, c, r * 0.36, HONEY_DEEP, Color("#FFD777"), false) # a sunk centre: dark on top
	disc(ci, c + Vector2(-r * 0.38, -r * 0.42), r * 0.13, Color(1, 1, 1, 0.8))


## Purl, the yarn-ball mascot. `hop` 0..1 lifts it, `joy` 0..1 opens a smile, `look` -1..1
## moves the pupils sideways. Blinks on its own with `t`.
## mood: "" normal, "oh" surprised (round mouth, raised brows), "wink" (bonus word).
static func purl(ci: CanvasItem, c: Vector2, r: float, t: float, hop := 0.0, joy := 0.0, look := 0.0, mood := "", shadow := true) -> void:
	var body := Styles.colour(Game.purl_style, "body")
	var deep := Styles.colour(Game.purl_style, "deep")
	# squash on landing, stretch while in the air
	var stretch := 1.0 + 0.12 * hop
	var at := c - Vector2(0, hop * r * 0.9)
	if shadow:
		disc(ci, c + Vector2(0, r * 0.92), r * 0.7 * (1.0 - hop * 0.4), Color(WOOD_DARK, 0.18))
	purl_fx(ci, at, r, t, true)
	# a loose thread trailing behind
	var tail := PackedVector2Array()
	for i in 9:
		var u := i / 8.0
		tail.append(at + Vector2(-r * (0.8 + u * 1.1), r * (0.55 + 0.22 * sin(u * 7.0 + t * 2.0)) * (0.5 + u * 0.5)))
	ci.draw_polyline(tail, deep, 4.0, true)
	ci.draw_set_transform(at, 0.0, Vector2(1.0 / stretch, stretch))
	if not sprite(ci, "purl_body", Vector2.ZERO, r * 2.0, tint(body.lightened(0.08))):
		if not ART_3D: # drawn look: an ink line round the ball
			disc(ci, Vector2.ZERO, r + 2.5, ink_of(deep))
		disc(ci, Vector2.ZERO, r, deep)
		orb(ci, Vector2.ZERO, r - 3.0, body.lightened(0.22), body.darkened(0.14), false)
		for k in 4: # strands of yarn wound around the ball
			var a := -0.9 + k * 0.5
			ci.draw_arc(Vector2(cos(a), sin(a)) * r * 0.25, r * 0.72, a + 0.6, a + 2.3, 14, Color(deep, 0.55), 2.5, true)
	purl_pattern(ci, r, t, deep, Styles.find(Game.purl_style))
	disc(ci, Vector2(-r * 0.38, -r * 0.42), r * 0.16, Color(1, 1, 1, 0.35)) # a little shine
	var blink := fmod(t, 3.4) > 3.25
	for side in [-1.0, 1.0]:
		var eye: Vector2 = Vector2(side * r * 0.34, -r * 0.12)
		if blink or (mood == "wink" and side > 0.0):
			ci.draw_line(eye - Vector2(r * 0.16, 0), eye + Vector2(r * 0.16, 0), INK, 3.0, true)
		else:
			var big := 1.18 if mood == "oh" else 1.0
			disc(ci, eye, r * 0.2 * big, Color.WHITE)
			disc(ci, eye + Vector2(look * r * 0.07, r * 0.02), r * 0.11 * big, INK)
		if mood == "oh":
			ci.draw_line(eye + Vector2(-r * 0.15, -r * 0.34), eye + Vector2(r * 0.15, -r * 0.4), INK, 2.5, true)
	if joy > 0.5 or mood == "wink":
		for side in [-1.0, 1.0]: # rosy cheeks when happy
			disc(ci, Vector2(side * r * 0.55, r * 0.18), r * 0.12, Color("#FF9FB4"))
	var mouth := Vector2(0, r * 0.3)
	if mood == "oh":
		disc(ci, mouth + Vector2(0, r * 0.05), r * 0.12, INK)
	else:
		ci.draw_arc(mouth, r * (0.16 + 0.1 * joy), 0.25, PI - 0.25, 10, INK, 3.0, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	purl_fx(ci, at, r, t, false)


## The pattern of a special Purl (style shop), drawn inside the ball in its local frame.
static func purl_pattern(ci: CanvasItem, r: float, t: float, deep: Color, item: Dictionary) -> void:
	var accent := Color(String(item.get("accent", "#FFFFFF")))
	match String(item.get("pattern", "")):
		"polka":
			for q in [Vector2(-0.45, 0.25), Vector2(0.1, 0.55), Vector2(0.55, 0.2), Vector2(-0.1, -0.62), Vector2(0.5, -0.45), Vector2(-0.62, -0.2)]:
				disc(ci, q * r, r * 0.12, Color(accent, 0.9))
		"stripes":
			for k in 4:
				var a := -0.9 + k * 0.5
				ci.draw_arc(Vector2(cos(a), sin(a)) * r * 0.25, r * 0.72, a + 0.6, a + 2.3, 14, accent, r * 0.13, true)
		"rainbow":
			var cols := [Color("#FF5E5B"), Color("#FFB627"), Color("#5CC93F"), Color("#3FA7F0"), Color("#9B6BD9")]
			for k in 5:
				var a := -1.1 + k * 0.45
				ci.draw_arc(Vector2(cos(a), sin(a)) * r * 0.22, r * 0.7, a + 0.5, a + 2.4, 16, cols[k], r * 0.12, true)
		"gold":
			var u := fmod(t * 0.5, 1.6) - 0.3 # a glint sweeping across now and then
			if u >= 0.0 and u <= 1.0:
				var x := lerpf(-r * 0.8, r * 0.8, u)
				ci.draw_colored_polygon(PackedVector2Array([Vector2(x - r * 0.12, -r * 0.7), Vector2(x + r * 0.08, -r * 0.7),
					Vector2(x + r * 0.12, r * 0.7), Vector2(x - r * 0.08, r * 0.7)]), Color(1, 1, 1, 0.35))
		"galaxy":
			for k in 9:
				var q := Vector2(sin(k * 2.4) * 0.62, cos(k * 1.7) * 0.6) * r
				var tw := 0.5 + 0.5 * sin(t * 3.0 + k * 1.3)
				disc(ci, q, r * (0.035 + 0.03 * tw), Color(1, 1, 1, 0.5 + 0.5 * tw))
			ci.draw_arc(Vector2.ZERO, r * 0.5, t * 0.4, t * 0.4 + 2.2, 16, Color("#B48CFF", 0.6), r * 0.06, true)
		"leopard":
			for q in [Vector2(-0.5, 0.35), Vector2(0.05, 0.68), Vector2(0.58, 0.3), Vector2(-0.05, -0.66), Vector2(0.52, -0.5), Vector2(-0.68, -0.12), Vector2(-0.5, -0.6)]:
				disc(ci, q * r, r * 0.14, Color(accent, 0.9))
				disc(ci, q * r + Vector2(r * 0.03, r * 0.02), r * 0.075, Color("#C98A3E"))
		"marble":
			for k in 4:
				var vein := PackedVector2Array()
				for i in 9:
					var u := i / 8.0 * 2.0 - 1.0
					vein.append(Vector2(u * 0.72, -0.55 + k * 0.38 + sin(u * 4.0 + k * 2.1) * 0.13) * r)
				ci.draw_polyline(vein, Color(accent, 0.55 if k % 2 == 0 else 0.3), r * (0.05 if k % 2 == 0 else 0.03), true)
		"lava":
			var heat := 0.65 + 0.35 * sin(t * 2.2)
			for k in 5:
				var crack := PackedVector2Array()
				for i in 5:
					var a := k * TAU / 5.0 + sin(i * 2.3 + k) * 0.28
					crack.append(Vector2(cos(a), sin(a)) * r * (0.2 + i * 0.17))
				ci.draw_polyline(crack, Color(accent, 0.35 * heat), r * 0.17, true)
				ci.draw_polyline(crack, Color(accent.lightened(0.35), heat), r * 0.06, true)
		"pearl": # soft colours that slide over the surface
			for k in 3:
				var a := t * 0.35 + k * TAU / 3.0
				var tone: Color = [accent, Color("#C9E8FF"), Color("#FFF0C2")][k]
				disc(ci, Vector2(cos(a), sin(a)) * r * 0.38, r * 0.5, Color(tone, 0.28))
			ci.draw_arc(Vector2.ZERO, r * 0.8, 3.5, 4.9, 14, Color(1, 1, 1, 0.8), r * 0.08, true)
		"gem", "diamond": # cut facets, each catching the light in turn
			for k in 8:
				var a0 := k * TAU / 8.0
				var a1 := (k + 1) * TAU / 8.0
				var lit := 0.08 + 0.3 * pow(0.5 + 0.5 * sin(t * 1.6 + k * 1.9), 3.0)
				ci.draw_colored_polygon(PackedVector2Array([Vector2(cos(a0), sin(a0)) * r * 0.45, Vector2(cos(a0), sin(a0)) * r * 0.92,
					Vector2(cos(a1), sin(a1)) * r * 0.92, Vector2(cos(a1), sin(a1)) * r * 0.45]), Color(accent, lit))
				ci.draw_line(Vector2(cos(a0), sin(a0)) * r * 0.45, Vector2(cos(a0), sin(a0)) * r * 0.92, Color(accent, 0.5), 1.5, true)
			ci.draw_arc(Vector2.ZERO, r * 0.45, 0, TAU, 9, Color(accent, 0.5), 1.5, true)
			if String(item["pattern"]) == "diamond":
				for k in 3:
					var tw := maxf(0.0, sin(t * 2.0 + k * 2.1))
					spark(ci, Vector2([-0.62, 0.66, 0.1][k], [-0.5, -0.3, 0.72][k]) * r, r * 0.26 * tw, Color(1, 1, 1, 0.95))
		"royal":
			ci.draw_arc(Vector2.ZERO, r * 0.8, 0.35, PI - 0.35, 18, accent, r * 0.09, true)
			for k in 5:
				var a := 0.5 + k * (PI - 1.0) / 4.0
				disc(ci, Vector2(cos(a), sin(a)) * r * 0.8, r * 0.075, [Color("#FF5E7E"), Color("#6FE0FF"), Color.WHITE, Color("#6FE0FF"), Color("#FF5E7E")][k])
			_crown(ci, Vector2(0, -r * 0.86), r * 0.62, accent)


## A small gold crown standing on `base` (the Royal Purl).
static func _crown(ci: CanvasItem, base: Vector2, w: float, gold: Color) -> void:
	var pts := PackedVector2Array([Vector2(-0.8, 0.12), Vector2(-0.95, -0.75), Vector2(-0.45, -0.3), Vector2(0, -1.0),
		Vector2(0.45, -0.3), Vector2(0.95, -0.75), Vector2(0.8, 0.12)])
	for i in pts.size():
		pts[i] = base + pts[i] * w
	ci.draw_colored_polygon(pts, gold)
	pts.append(pts[0])
	ci.draw_polyline(pts, gold.darkened(0.4), 2.0, true)
	for k in 3:
		disc(ci, base + Vector2([-0.95, 0.0, 0.95][k], [-0.8, -1.05, -0.8][k]) * w, w * 0.13, [Color("#6FE0FF"), Color("#FF5E7E"), Color("#6FE0FF")][k])


## The effect around Purl (style shop): behind = glows and trails, in front = little things
## that float or circle. Still when animations are calm.
static func purl_fx(ci: CanvasItem, at: Vector2, r: float, t: float, behind: bool, shown := {}) -> void:
	var item: Dictionary = Styles.find(Game.fx_style) if shown.is_empty() else shown
	var fx := String(item.get("fx", ""))
	if fx == "":
		return
	var tint := Color(String(item.get("tint", "#FFFFFF")))
	var tt := 0.0 if Game.reduce_motion else t
	match fx:
		"aura":
			if behind:
				var pulse := 0.5 + 0.5 * sin(tt * 2.4)
				disc(ci, at, r * (1.55 + 0.12 * pulse), Color(tint, 0.14))
				disc(ci, at, r * 1.3, Color(tint, 0.22))
				for k in 8:
					var a := tt * 0.6 + k * TAU / 8.0
					ci.draw_line(at + Vector2(cos(a), sin(a)) * r * 1.15, at + Vector2(cos(a), sin(a)) * r * (1.5 + 0.15 * pulse), Color(tint, 0.5), 3.0, true)
		"comet":
			if behind:
				for k in 10:
					var u := k / 10.0
					var q := at + Vector2(-r * (0.6 + u * 2.4), sin(tt * 3.0 - u * 4.0) * r * 0.25 * u)
					disc(ci, q, r * (0.55 - u * 0.45), Color(tint, 0.35 * (1.0 - u)))
		"sparkles":
			if not behind:
				for k in 6:
					var a := tt * 1.2 + k * TAU / 6.0
					var tw := 0.5 + 0.5 * sin(tt * 5.0 + k * 1.7)
					spark(ci, at + Vector2(cos(a), sin(a) * 0.8) * r * 1.5, r * (0.12 + 0.1 * tw), Color(tint, 0.6 + 0.4 * tw), a)
		"hearts":
			if not behind:
				for k in 4:
					var u := fmod(tt * 0.45 + k * 0.25, 1.0)
					var q := at + Vector2(sin(k * 2.1 + u * 5.0) * r * 0.9, -r * (0.6 + u * 1.9))
					_heart(ci, q, r * 0.18 * (1.0 - u * 0.3), Color(tint, 1.0 - u))
		"bubbles":
			if not behind:
				for k in 5:
					var u := fmod(tt * 0.35 + k * 0.2, 1.0)
					var q := at + Vector2(sin(k * 1.9 + u * 6.0) * r * 1.1, -r * (0.4 + u * 2.0))
					ci.draw_arc(q, r * (0.1 + 0.04 * float(k % 3)), 0, TAU, 14, Color(tint, 0.9 * (1.0 - u)), 2.0, true)
					disc(ci, q + Vector2(-2, -2), 1.6, Color(1, 1, 1, 0.8 * (1.0 - u)))
		"petals":
			if not behind:
				for k in 6:
					var a := tt * 0.8 + k * TAU / 6.0
					var q := at + Vector2(cos(a) * r * 1.45, sin(a) * r * 0.9)
					ci.draw_set_transform(q, a * 2.0, Vector2(1.0, 0.55))
					disc(ci, Vector2.ZERO, r * 0.14, Color(tint, 0.9))
					ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"stars":
			if not behind:
				for k in 3:
					var a := tt * 1.6 + k * TAU / 3.0
					var q := at + Vector2(cos(a) * r * 1.6, sin(a) * r * 0.7 - r * 0.2)
					for m in 4: # a short trail
						var b := a - (m + 1) * 0.12
						disc(ci, at + Vector2(cos(b) * r * 1.6, sin(b) * r * 0.7 - r * 0.2), r * (0.08 - m * 0.015), Color(tint, 0.4 - m * 0.09))
					star(ci, q, r * 0.2, tint)
		"notes":
			if not behind:
				for k in 4:
					var u := fmod(tt * 0.4 + k * 0.25, 1.0)
					var q := at + Vector2(sin(k * 2.3 + u * 4.0) * r * 1.2, -r * (0.3 + u * 1.9))
					var c := Color(tint, 1.0 - u)
					disc(ci, q, r * 0.13, c)
					ci.draw_line(q + Vector2(r * 0.11, 0), q + Vector2(r * 0.11, -r * 0.45), c, 2.5, true)
					ci.draw_line(q + Vector2(r * 0.11, -r * 0.45), q + Vector2(r * 0.32, -r * 0.32), c, 2.5, true)
		"snow":
			if not behind:
				for k in 7:
					var u := fmod(tt * 0.3 + k / 7.0, 1.0)
					var q := at + Vector2(sin(k * 1.8 + u * 3.0) * r * 1.5, r * (-1.7 + u * 2.7))
					for m in 3:
						var a := tt * 0.8 + k + m * PI / 3.0
						ci.draw_line(q - Vector2(cos(a), sin(a)) * r * 0.15, q + Vector2(cos(a), sin(a)) * r * 0.15, Color(tint, sin(u * PI)), 2.0, true)
		"butterflies":
			if not behind:
				for k in 3:
					var a := tt * 0.7 + k * TAU / 3.0
					var q := at + Vector2(cos(a) * r * 1.5, sin(a * 2.0) * r * 0.5 - r * 0.6)
					var flap := 0.35 + 0.65 * absf(sin(tt * 7.0 + k))
					var c: Color = [tint, Color("#7CC8F2"), Color("#FF8FC4")][k]
					for side in [-1.0, 1.0]:
						ellipse(ci, q + Vector2(side * r * 0.13 * flap, -r * 0.07), r * 0.15 * flap, r * 0.16, c)
						ellipse(ci, q + Vector2(side * r * 0.1 * flap, r * 0.1), r * 0.1 * flap, r * 0.1, c.lightened(0.25))
					ci.draw_line(q + Vector2(0, -r * 0.14), q + Vector2(0, r * 0.15), INK, 2.0, true)
		"goldrain":
			if not behind:
				for k in 8:
					var u := fmod(tt * 0.5 + k / 8.0, 1.0)
					var q := at + Vector2(sin(k * 2.7) * r * 1.5, r * (-1.8 + u * 2.8))
					var turn := maxf(0.2, absf(cos(tt * 5.0 + k)))
					ellipse(ci, q, r * 0.15 * turn, r * 0.15, Color(tint.darkened(0.25), sin(u * PI)))
					ellipse(ci, q, r * 0.1 * turn, r * 0.1, Color(tint.lightened(0.3), sin(u * PI)))
		"fireworks":
			if behind:
				for k in 3:
					var u := fmod(tt * 0.55 + k / 3.0, 1.0)
					var q := at + Vector2([-1.3, 1.25, 0.1][k], [-0.9, -1.0, -1.7][k]) * r
					var c: Color = [tint, Color("#FFD166"), Color("#6FE0FF")][k]
					for m in 9:
						var d := Vector2.from_angle(m * TAU / 9.0)
						ci.draw_line(q + d * r * 0.7 * u * 0.6, q + d * r * 0.7 * u, Color(c, 1.0 - u), 3.0, true)
						disc(ci, q + d * r * 0.7 * u, r * 0.06, Color(c.lightened(0.4), 1.0 - u))
		"diamonds":
			if not behind:
				for k in 5:
					var a := tt * 0.9 + k * TAU / 5.0
					var q := at + Vector2(cos(a) * r * 1.55, sin(a) * r * 0.95)
					var g := r * (0.17 + 0.03 * sin(tt * 4.0 + k))
					ci.draw_colored_polygon(PackedVector2Array([q + Vector2(-g, -g * 0.3), q + Vector2(-g * 0.55, -g), q + Vector2(g * 0.55, -g), q + Vector2(g, -g * 0.3), q + Vector2(0, g * 1.1)]), tint)
					ci.draw_colored_polygon(PackedVector2Array([q + Vector2(-g * 0.35, -g * 0.3), q + Vector2(g * 0.35, -g * 0.3), q + Vector2(0, g * 1.1)]), Color(1, 1, 1, 0.7))
					spark(ci, q + Vector2(g * 0.7, -g * 0.8), r * 0.14 * maxf(0.0, sin(tt * 3.0 + k * 1.7)), Color.WHITE)
		"halo":
			if behind:
				disc(ci, at, r * 1.75, Color(tint, 0.12))
				for k in 2:
					var a := tt * (0.7 if k == 0 else -0.5)
					for m in 3:
						ci.draw_arc(at, r * (1.32 + k * 0.24), a + m * TAU / 3.0, a + m * TAU / 3.0 + 1.5, 16, Color(tint if k == 0 else Color("#B07CF0"), 0.85), r * 0.07, true)
			else:
				for k in 5:
					var a := tt * 0.7 + k * TAU / 5.0
					spark(ci, at + Vector2(cos(a), sin(a)) * r * 1.44, r * (0.14 + 0.08 * sin(tt * 4.0 + k * 2.0)), Color("#FFF3C4"), a)


static func _heart(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	disc(ci, c + Vector2(-s * 0.5, 0), s * 0.55, col)
	disc(ci, c + Vector2(s * 0.5, 0), s * 0.55, col)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 1.02, s * 0.15), c + Vector2(s * 1.02, s * 0.15), c + Vector2(0, s * 1.25)]), col)



# ---------------------------------------------------------------- modern skin (2026-11-25, "the game still feels classic")

const PLUM := Color("#4A2E5A")          ## HUD pills, outlines of the logo
const PLUM_DEEP := Color("#2F1B3B")
const GO := Color("#5CC93F")            ## the big play button
const GO_DEEP := Color("#2F8A2A")
const BADGE := Color("#F0524A")
const INK_LINE := Color("#1E1027")      ## the drawn look's outline on plum menus


## Glossy letter tile: a gradient face on a darker depth edge (ButtonArt), honey when lit.
static func tile_box(lit: bool) -> StyleBox:
	if Game.high_contrast:
		var b := StyleBoxFlat.new()
		b.bg_color = tile_fill(lit)
		b.border_color = INK
		b.set_border_width_all(3)
		b.border_width_bottom = 6
		b.set_corner_radius_all(18)
		return b
	if lit:
		return ButtonArt.picture(icon3d("tile"), tint(Color("#FFD04A"))) if icon3d("tile") != null else ButtonArt.box(Color("#FFE58F"), Color("#FFB627"), Color("#D2860E"), false, not GLASS)
	var face := Styles.colour(Game.tile_style, "face")
	if icon3d("tile") != null:
		return ButtonArt.picture(icon3d("tile"), tint(face.lightened(0.06)))
	var edge := Styles.colour(Game.tile_style, "edge")
	return ButtonArt.box(face.lightened(0.10), face.darkened(0.06), edge.darkened(0.12), false, not GLASS)


## The big green play button.
static func go(b: Button) -> void:
	b.add_theme_stylebox_override("normal", ButtonArt.box(Color("#8BE36A"), GO, GO_DEEP))
	b.add_theme_stylebox_override("hover", ButtonArt.box(Color("#9BEB7C"), Color("#6AD24C"), GO_DEEP))
	b.add_theme_stylebox_override("pressed", ButtonArt.box(GO, Color("#47B02F"), GO_DEEP.darkened(0.2), true))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, Color.WHITE)
	b.add_theme_color_override("font_outline_color", GO_DEEP)
	b.add_theme_constant_override("outline_size", 4 if GLASS else 8)


## Width of a counter pill (stars, coins): it grows with the number, `before` = room for its icon.
static func counter_w(text: String, font_size: int, before: float, least: float) -> float:
	return maxf(least, before + bold().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 24.0)


## A HUD pill (dark plum, rounded) behind a counter.
static func pill(ci: CanvasItem, r: Rect2) -> void:
	var b := StyleBoxFlat.new()
	b.set_corner_radius_all(int(r.size.y / 2.0))
	if GLASS: # a dark frosted pill with a faint light rim
		ci.draw_style_box(glass(PLUM, int(r.size.y / 2.0), 3.0), r)
		return
	if not ART_3D: # drawn look: a hard shadow under it, a flat face and an ink line
		b.bg_color = Color(PLUM_DEEP, 0.85)
		ci.draw_style_box(b, Rect2(r.position + Vector2(0, 4), r.size))
		b.bg_color = PLUM
		b.border_color = INK_LINE
		b.set_border_width_all(3)
		ci.draw_style_box(b, r)
		return
	b.bg_color = Color(PLUM, 0.88)
	b.shadow_color = Color(PLUM_DEEP, 0.25)
	b.shadow_size = 4
	b.shadow_offset = Vector2(0, 3)
	ci.draw_style_box(b, r)


const CARD_INK := Color("#3A2A33")    ## the drawn look's outline on cream cards

## Soft glass (owner, 2026-12-23: "the design is not like we are in 2026"): menus and cards are
## frosted panes, a little see-through, with a thin light rim, big corners and a soft coloured
## shadow instead of the ink line and the hard drop. The puzzle tiles and the map keep the
## drawn look. false brings back the drawn cards.
const GLASS := true
const GLASS_SHADOW := Color(0.18, 0.08, 0.22, 0.16)


## A frosted pane behind a control's own drawing: what is under it, blurred and tinted. corner < 0
## makes it round (a circle or a capsule). Follows the control's size.
static func frost_under(c: Control, tint: Color, corner := -1.0, rect := Rect2()) -> ColorRect:
	var fr := ColorRect.new()
	fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fr.show_behind_parent = true
	# never mirrored: in Arabic the inherited right-to-left layout moved the pane off its button
	fr.layout_direction = Control.LAYOUT_DIRECTION_LTR
	var m := ShaderMaterial.new()
	m.shader = Dialog.FROST
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("radius", 6.0)
	fr.material = m
	c.add_child(fr)
	var fit := func():
		var r := rect if rect.size != Vector2.ZERO else Rect2(Vector2.ZERO, c.size)
		fr.set_anchors_preset(Control.PRESET_TOP_LEFT)
		fr.position = r.position
		fr.size = r.size
		m.set_shader_parameter("rect_size", r.size)
		m.set_shader_parameter("corner", minf(r.size.x, r.size.y) / 2.0 if corner < 0.0 else corner)
	c.resized.connect(fit)
	fit.call()
	return fr


## A glass key's rim (a StyleBoxFlat): a faint fill, a light edge, a soft shadow; round when big radius.
static func glass_key(fill: Color, pressed := false) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = Color(fill, fill.a * (1.4 if pressed else 1.0))
	b.set_corner_radius_all(999)
	b.border_color = Color(1, 1, 1, 0.55)
	b.set_border_width_all(2)
	b.anti_aliasing_size = 1.2
	b.set_content_margin_all(8) # no shadow: it would show through the see-through face
	return b


## The outline of a drawn menu shape: the ink line, or a light rim in the glass look.
static func edge_line() -> Color:
	return Color(1, 1, 1, 0.9) if GLASS else INK_LINE


## A frosted pane. drop > 0 lifts it (a wider, softer shadow); 0 lays it flat.
static func glass(fill: Color, radius := 28, drop := 5.0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	var light := fill.get_luminance() > 0.55
	b.bg_color = Color(fill.lerp(Color.WHITE, 0.25 if light else 0.0), fill.a * (0.86 if light else 0.78))
	b.set_corner_radius_all(radius)
	b.border_color = Color(1, 1, 1, (0.9 if light else 0.28) * fill.a)
	b.set_border_width_all(2)
	b.anti_aliasing_size = 1.2
	if drop > 0.0:
		b.shadow_color = Color(GLASS_SHADOW, GLASS_SHADOW.a * fill.a * minf(1.6, 0.6 + drop / 8.0))
		b.shadow_size = int(10 + drop * 2.0)
		b.shadow_offset = Vector2(0, 3.0 + drop * 0.6)
	return b


## A card of the drawn look (2026-12-22): a hard shadow under it, a flat face and an ink line.
## Dialogs, list rows, shop cards, panels and the win card all use it, so every page matches the
## map and the menus. The face is kept opaque: the shadow would show through a see-through one.
static func card(fill: Color, radius := 22, line := 3, drop := 5.0) -> StyleBoxFlat:
	if GLASS:
		return glass(fill, radius + 6, drop)
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.set_corner_radius_all(radius)
	if ART_3D:
		b.shadow_color = Color(WOOD_DARK, 0.18 * fill.a)
		b.shadow_size = 8
		b.shadow_offset = Vector2(0, 4)
		return b
	b.border_color = Color(CARD_INK, fill.a)
	b.set_border_width_all(line)
	if drop > 0.0:
		b.shadow_color = Color(CARD_INK, 0.85 * fill.a)
		b.shadow_size = 1
		b.shadow_offset = Vector2(0, drop)
	return b


## A drawn progress bar: a sunk track with an ink line and a fill with a light stripe on top.
static func bar(ci: CanvasItem, r: Rect2, frac: float, fill: Color, track := PAPER_DEEP) -> void:
	var rad := int(r.size.y / 2.0)
	var tb := StyleBoxFlat.new()
	tb.bg_color = Color(track, track.a * 0.7) if GLASS else track
	tb.set_corner_radius_all(rad)
	if not ART_3D and not GLASS:
		tb.border_color = CARD_INK
		tb.set_border_width_all(2)
	ci.draw_style_box(tb, r)
	var w := r.size.x * clampf(frac, 0.0, 1.0)
	if w < r.size.y:
		return
	var fb := StyleBoxFlat.new()
	fb.bg_color = fill
	fb.set_corner_radius_all(rad)
	if not ART_3D and not GLASS:
		fb.border_color = CARD_INK
		fb.set_border_width_all(2)
	var fr := Rect2(r.position, Vector2(w, r.size.y))
	ci.draw_style_box(fb, fr)
	if r.size.y >= 14.0:
		ci.draw_line(fr.position + Vector2(rad, r.size.y * 0.32), Vector2(fr.end.x - rad, fr.position.y + r.size.y * 0.32),
			Color(1, 1, 1, 0.45), maxf(2.0, r.size.y * 0.16), true)


## Chunky text with an outline and a drop shadow (titles, the logo).
static func headline(ci: CanvasItem, pos: Vector2, text: String, width: float, size: int, fill: Color,
		outline := PLUM, outline_w := 10, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	if GLASS: # a soft drop shadow and a thin edge instead of the thick cartoon outline
		ci.draw_string(bold(), pos + Vector2(0, 3), text, align, width, size, Color(PLUM_DEEP, 0.18))
		if outline_w > 0 and fill.get_luminance() > 0.7:
			ci.draw_string_outline(bold(), pos, text, align, width, size, 6, Color(outline, 0.9))
		ci.draw_string(bold(), pos, text, align, width, size, fill)
		return
	ci.draw_string_outline(bold(), pos + Vector2(0, 5), text, align, width, size, outline_w, Color(PLUM_DEEP, 0.35))
	ci.draw_string_outline(bold(), pos, text, align, width, size, outline_w, outline)
	ci.draw_string(bold(), pos, text, align, width, size, fill)


## The anchored banner's height in a screen's units (0 without one): content sits above it.
static func banner_units(screen: Control) -> float:
	var px := Game.ads.banner_height_px()
	if px <= 0:
		return 0.0
	var window_h := float(DisplayServer.window_get_size().y)
	if window_h <= 1.0: # headless runs have no window: treat screen pixels as viewport units
		return float(px)
	return minf(px * screen.get_viewport_rect().size.y / window_h, screen.size.y * 0.25)


static var _unit := PackedVector2Array()


static func _al(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, col.a * a)


## A polygon filled with a vertical gradient (light from above). The thin smooth rim keeps
## its edge from looking jagged. In the drawn look (ART_3D false) the fill is flat and the rim
## is an ink line: the shape's own colour, much darker, as thick as the shape allows.
static func grad_poly(ci: CanvasItem, pts: PackedVector2Array, top: Color, bottom: Color, rim := true) -> void:
	var y0 := INF
	var y1 := -INF
	var x0 := INF
	var x1 := -INF
	for p in pts:
		y0 = minf(y0, p.y)
		y1 = maxf(y1, p.y)
		x0 = minf(x0, p.x)
		x1 = maxf(x1, p.x)
	if not ART_3D:
		var flat := top.lerp(bottom, 0.4)
		ci.draw_colored_polygon(pts, flat)
		if rim and flat.a > 0.85:
			var loop := pts.duplicate()
			loop.append(pts[0])
			ci.draw_polyline(loop, ink_of(bottom), clampf(minf(x1 - x0, y1 - y0) * 0.06, 1.5, 4.5), true)
		return
	var cols := PackedColorArray()
	for p in pts:
		cols.append(top.lerp(bottom, (p.y - y0) / maxf(y1 - y0, 0.001)))
	ci.draw_polygon(pts, cols)
	if rim:
		var loop := pts.duplicate()
		loop.append(pts[0])
		cols.append(cols[0])
		ci.draw_polyline_colors(loop, cols, 1.0, true)


static func grad_rect(ci: CanvasItem, r: Rect2, top: Color, bottom: Color) -> void:
	grad_poly(ci, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), top, bottom, false)


## A rounded rectangle with a vertical gradient; the top or bottom corners can stay square.
static func grad_rr(ci: CanvasItem, r: Rect2, top: Color, bottom: Color, radius: float, rim := true, round_bottom := true, round_top := true) -> void:
	var rad := minf(radius, minf(r.size.x, r.size.y) / 2.0)
	var pts := PackedVector2Array()
	for k in 4: # top right, bottom right, bottom left, top left
		var cr := rad if (round_bottom if k == 1 or k == 2 else round_top) else 0.0
		var corner := Vector2(r.end.x - cr if k < 2 else r.position.x + cr, r.end.y - cr if k == 1 or k == 2 else r.position.y + cr)
		if cr <= 0.0:
			pts.append(corner)
			continue
		for m in 6:
			var a := -PI / 2.0 + k * PI / 2.0 + m * PI / 10.0
			pts.append(corner + Vector2(cos(a), sin(a)) * cr)
	grad_poly(ci, pts, top, bottom, rim)


## A disc with a vertical gradient.
static func orb(ci: CanvasItem, c: Vector2, r: float, top: Color, bottom: Color, rim := true) -> void:
	if _unit.is_empty():
		for k in 40:
			_unit.append(Vector2(cos(k * TAU / 40.0), sin(k * TAU / 40.0)))
	var pts := PackedVector2Array()
	for u in _unit:
		pts.append(c + u * r)
	grad_poly(ci, pts, top, bottom, rim)


## A soft light on the upper half of a round shape: what makes it read as glossy. In the drawn
## look: a crisp white highlight up and to the left, as an illustrator would draw it.
static func gloss(ci: CanvasItem, c: Vector2, r: float, strength := 0.5) -> void:
	if _unit.is_empty():
		orb(ci, c, 0.0, Color.TRANSPARENT, Color.TRANSPARENT, false)
	var pts := PackedVector2Array()
	if not ART_3D:
		ellipse(ci, c + Vector2(-r * 0.32, -r * 0.46), r * 0.3, r * 0.15, Color(1, 1, 1, minf(0.85, strength * 1.3)))
		return
	for u in _unit:
		pts.append(c + Vector2(u.x * r * 0.74, -r * 0.42 + u.y * r * 0.46))
	grad_poly(ci, pts, Color(1, 1, 1, strength), Color(1, 1, 1, 0.0), false)


static func _chest(ci: CanvasItem, c: Vector2, s: float, body_col: Color, lid: Color, band: Color, strap: Color, lock: Color) -> void:
	ci.draw_rect(Rect2(c + Vector2(-s * 0.42, s * 0.4), Vector2(s * 0.84, s * 0.1)), Color(0, 0, 0, 0.2))
	grad_rect(ci, Rect2(c + Vector2(-s * 0.44, -s * 0.06), Vector2(s * 0.88, s * 0.5)), body_col.lightened(0.2), body_col.darkened(0.28))
	grad_poly(ci, PackedVector2Array([c + Vector2(-s * 0.36, -s * 0.36), c + Vector2(s * 0.36, -s * 0.36),
		c + Vector2(s * 0.44, -s * 0.06), c + Vector2(-s * 0.44, -s * 0.06)]), lid.lightened(0.35), lid.darkened(0.08))
	ci.draw_line(c + Vector2(-s * 0.3, -s * 0.31), c + Vector2(s * 0.3, -s * 0.31), Color(1, 1, 1, 0.45), maxf(1.5, s * 0.05), true)
	grad_rect(ci, Rect2(c + Vector2(-s * 0.46, -s * 0.1), Vector2(s * 0.92, s * 0.09)), band.lightened(0.3), band.darkened(0.12))
	grad_rect(ci, Rect2(c + Vector2(-s * 0.06, -s * 0.36), Vector2(s * 0.12, s * 0.8)), strap.lightened(0.35), strap.darkened(0.12))
	grad_rr(ci, Rect2(c + Vector2(-s * 0.1, -s * 0.08), Vector2(s * 0.2, s * 0.2)), lock.lightened(0.45), lock.darkened(0.15), s * 0.05)
	disc(ci, c + Vector2(0, s * 0.02), s * 0.035, Color(0, 0, 0, 0.45))


static var _tex3d := {}


## The ink line of a drawn shape: its own colour, much darker and a little purple.
static func ink_of(col: Color) -> Color:
	return Color(col.darkened(0.55).lerp(PLUM_DEEP, 0.25), col.a)
## Drawn 2D look (owner, 2026-12-22): the pictures come from assets/icons2d (cartoon shading and an
## ink line, rendered by tools/blender/render_drawn.py) and every shape drawn in code uses flat
## colours and an ink outline. true brings back the 3D renders of assets/icons3d.
const ART_3D := false


## The rendered 3D picture of an icon, or null when there is none (tools/render_icons_3d.gd
## makes them). The model fills about 64 % of its picture.
static func icon3d(kind: String) -> Texture2D:
	if not _tex3d.has(kind):
		var path := "res://assets/%s/%s.png" % ["icons3d" if ART_3D else "icons2d", kind]
		_tex3d[kind] = load(path) if ResourceLoader.exists(path) else null
	return _tex3d[kind]


## Tint for the grey 3D sprites (tile, node, foliage): their lit grey is about 0.75, so the
## colour is raised to land on the wanted colour where the light falls.
static func tint(col: Color) -> Color:
	return Color(col.r / 0.75, col.g / 0.75, col.b / 0.75, col.a)


## Draws a rendered 3D sprite centred on `centre`, `width` wide. False when the picture is missing.
static func sprite(ci: CanvasItem, kind: String, centre: Vector2, width: float, modulate := Color.WHITE) -> bool:
	var tex := icon3d(kind)
	if tex == null:
		return false
	var size := Vector2(width, width * tex.get_height() / tex.get_width())
	ci.draw_texture_rect(tex, Rect2(centre - size / 2.0, size), false, modulate)
	return true


## The wooden bar of the loom across rect: round ends kept, the middle stretched. False = no picture.
static func beam(ci: CanvasItem, rect: Rect2) -> bool:
	var tex := icon3d("beam")
	if tex == null:
		return false
	var ts := tex.get_size()
	var cap := ts.y * 1.3
	var dcap := rect.size.y * 1.3
	ci.draw_texture_rect_region(tex, Rect2(rect.position, Vector2(dcap, rect.size.y)), Rect2(0, 0, cap, ts.y))
	ci.draw_texture_rect_region(tex, Rect2(rect.position.x + dcap, rect.position.y, rect.size.x - dcap * 2.0, rect.size.y), Rect2(cap, 0, ts.x - cap * 2.0, ts.y))
	ci.draw_texture_rect_region(tex, Rect2(rect.end.x - dcap, rect.position.y, dcap, rect.size.y), Rect2(ts.x - cap, 0, cap, ts.y))
	return true


## Small vector icons. c = centre, s = size in px. Coloured icons only take the alpha of col.
static func icon(ci: CanvasItem, kind: String, c: Vector2, s: float, col: Color) -> void:
	var tex: Texture2D = icon3d("star") if kind == "star3d" else (null if kind == "star" else icon3d(kind))
	if tex != null:
		ci.draw_texture_rect(tex, Rect2(c - Vector2(s, s) * 0.78, Vector2(s, s) * 1.56), false, Color(1, 1, 1, col.a))
		return
	var w := maxf(2.0, s * 0.11)
	match kind:
		"map":
			var pts := PackedVector2Array([c + Vector2(-s * 0.5, -s * 0.36), c + Vector2(-s * 0.17, -s * 0.48),
				c + Vector2(s * 0.17, -s * 0.36), c + Vector2(s * 0.5, -s * 0.48), c + Vector2(s * 0.5, s * 0.36),
				c + Vector2(s * 0.17, s * 0.48), c + Vector2(-s * 0.17, s * 0.36), c + Vector2(-s * 0.5, s * 0.48)])
			ci.draw_colored_polygon(pts, Color(col, 0.25))
			pts.append(pts[0])
			ci.draw_polyline(pts, col, w, true)
			ci.draw_line(c + Vector2(-s * 0.17, -s * 0.48), c + Vector2(-s * 0.17, s * 0.36), col, w * 0.8, true)
			ci.draw_line(c + Vector2(s * 0.17, -s * 0.36), c + Vector2(s * 0.17, s * 0.48), col, w * 0.8, true)
		"calendar": # a paper page with a red header
			var r := Rect2(c - Vector2(s * 0.46, s * 0.38), Vector2(s * 0.92, s * 0.86))
			grad_rr(ci, Rect2(r.position + Vector2(0, s * 0.08), r.size), Color(0, 0, 0, 0.32 * col.a), Color(0, 0, 0, 0.32 * col.a), s * 0.16, false)
			grad_rr(ci, r, _al(Color.WHITE, col.a), _al(Color("#DDD2BF"), col.a), s * 0.16)
			grad_rr(ci, Rect2(r.position, Vector2(r.size.x, s * 0.3)), _al(Color("#FF8478"), col.a), _al(BADGE.darkened(0.08), col.a), s * 0.16, true, false)
			for k in 2:
				var x := (k * 2 - 1) * s * 0.22
				ci.draw_line(c + Vector2(x, -s * 0.5), c + Vector2(x, -s * 0.3), Color(0, 0, 0, 0.25 * col.a), w * 1.5, true)
				ci.draw_line(c + Vector2(x, -s * 0.5), c + Vector2(x, -s * 0.3), _al(Color.WHITE, col.a), w * 1.0, true)
			for k in 6:
				var at := c + Vector2(-s * 0.25 + (k % 3) * s * 0.25, s * 0.08 + (s * 0.22 if k >= 3 else 0.0))
				disc(ci, at, s * 0.07, _al(HONEY_DEEP, col.a) if k == 4 else Color(INK_SOFT, 0.5 * col.a))
		"tapestry": # a woven cloth hanging from a rod, with a fringe
			var cloth := Rect2(c + Vector2(-s * 0.38, -s * 0.36), Vector2(s * 0.76, s * 0.72))
			ci.draw_rect(Rect2(cloth.position + Vector2(s * 0.03, s * 0.06), cloth.size), Color(0, 0, 0, 0.28 * col.a))
			for k in 4:
				var fx := cloth.position.x + cloth.size.x * (0.125 + k * 0.25)
				ci.draw_line(Vector2(fx, cloth.end.y - 1.0), Vector2(fx, cloth.end.y + s * 0.13), _al(HONEY, col.a), w * 0.9, true)
			grad_rect(ci, cloth, _al(Color.WHITE, col.a), _al(PAPER_DEEP, col.a))
			var cell := cloth.size / 3.0
			for k in 9:
				var weave := BADGE if k == 4 else (TEAL if k % 2 == 0 else HONEY)
				@warning_ignore("integer_division")
				var at := Rect2(cloth.position + Vector2((k % 3) * cell.x, (k / 3) * cell.y), cell).grow(-s * 0.025)
				grad_rect(ci, at, _al(weave.lightened(0.3), col.a), _al(weave.darkened(0.12), col.a))
			ci.draw_line(c + Vector2(-s * 0.5, -s * 0.4), c + Vector2(s * 0.5, -s * 0.4), _al(WOOD_DARK, col.a), w * 1.5, true)
			ci.draw_line(c + Vector2(-s * 0.48, -s * 0.42), c + Vector2(s * 0.48, -s * 0.42), _al(Color("#E0B584"), col.a), w * 0.6, true)
			orb(ci, c + Vector2(-s * 0.5, -s * 0.4), w * 1.1, _al(WOOD, col.a), _al(WOOD_DARK.darkened(0.2), col.a))
			orb(ci, c + Vector2(s * 0.5, -s * 0.4), w * 1.1, _al(WOOD, col.a), _al(WOOD_DARK.darkened(0.2), col.a))
		"book": # an open book: teal cover, paper pages, a red bookmark
			grad_poly(ci, PackedVector2Array([c + Vector2(0, -s * 0.24), c + Vector2(s * 0.52, -s * 0.38), c + Vector2(s * 0.52, s * 0.42), c + Vector2(0, s * 0.52), c + Vector2(-s * 0.52, s * 0.42), c + Vector2(-s * 0.52, -s * 0.38)]), _al(Color("#49C2B2"), col.a), _al(TEAL_DEEP.darkened(0.15), col.a))
			grad_poly(ci, PackedVector2Array([c + Vector2(0, -s * 0.3), c + Vector2(0, s * 0.42), c + Vector2(-s * 0.45, s * 0.32), c + Vector2(-s * 0.45, -s * 0.42)]), _al(Color.WHITE, col.a), _al(Color("#E3D8C3"), col.a))
			grad_poly(ci, PackedVector2Array([c + Vector2(0, -s * 0.3), c + Vector2(s * 0.45, -s * 0.42), c + Vector2(s * 0.45, s * 0.32), c + Vector2(0, s * 0.42)]), _al(Color("#F6EEDF"), col.a), _al(Color("#CFC2A8"), col.a))
			for k in 3:
				var y := -s * 0.22 + k * s * 0.18
				ci.draw_line(c + Vector2(-s * 0.37, y), c + Vector2(-s * 0.09, y + s * 0.075), Color(INK_SOFT, 0.45 * col.a), w * 0.7, true)
				if k > 0:
					ci.draw_line(c + Vector2(s * 0.09, y + s * 0.075), c + Vector2(s * 0.37, y), Color(INK_SOFT, 0.45 * col.a), w * 0.7, true)
			grad_poly(ci, PackedVector2Array([c + Vector2(s * 0.2, -s * 0.355), c + Vector2(s * 0.34, -s * 0.39), c + Vector2(s * 0.34, -s * 0.08), c + Vector2(s * 0.27, -s * 0.16), c + Vector2(s * 0.2, -s * 0.05)]), _al(Color("#FF8478"), col.a), _al(BADGE.darkened(0.2), col.a))
		"bag": # a shop bag with a star on it
			var r := Rect2(c - Vector2(s * 0.42, s * 0.2), Vector2(s * 0.84, s * 0.66))
			var coral := Color("#FF7A45")
			ci.draw_arc(c + Vector2(0, -s * 0.2), s * 0.22, PI, TAU, 14, _al(Color.WHITE, col.a), w * 1.1, true)
			grad_rr(ci, Rect2(r.position + Vector2(0, s * 0.08), r.size), Color(0, 0, 0, 0.32 * col.a), Color(0, 0, 0, 0.32 * col.a), s * 0.14, false)
			grad_rr(ci, r, _al(Color("#FFA273"), col.a), _al(coral.darkened(0.22), col.a), s * 0.14)
			grad_rr(ci, Rect2(r.position + Vector2(s * 0.06, s * 0.04), Vector2(r.size.x - s * 0.12, r.size.y * 0.4)), Color(1, 1, 1, 0.4 * col.a), Color(1, 1, 1, 0.0), s * 0.1, false)
			disc(ci, c + Vector2(-s * 0.22, -s * 0.1), w * 0.6, _al(coral.darkened(0.4), col.a))
			disc(ci, c + Vector2(s * 0.22, -s * 0.1), w * 0.6, _al(coral.darkened(0.4), col.a))
			star(ci, c + Vector2(0, s * 0.19), s * 0.19, _al(Color("#FFF3D6"), col.a))
		"gear":
			for k in 8:
				var a := k * TAU / 8.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * s * 0.28, c + Vector2(cos(a), sin(a)) * s * 0.48, col, s * 0.16, true)
			disc(ci, c, s * 0.34, col)
			disc(ci, c, s * 0.13, Color(0, 0, 0, 0.35))
		"undo":
			ci.draw_arc(c + Vector2(s * 0.05, s * 0.05), s * 0.32, -PI * 0.9, PI * 0.55, 18, col, w * 1.3, true)
			var tip := c + Vector2(-s * 0.27, -s * 0.12)
			ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(-s * 0.16, -s * 0.06), tip + Vector2(s * 0.12, -s * 0.2), tip + Vector2(s * 0.06, s * 0.14)]), col)
		"restart":
			ci.draw_arc(c, s * 0.34, -PI * 0.35, PI * 1.45, 20, col, w * 1.3, true)
			var tip := c + Vector2(cos(-PI * 0.35), sin(-PI * 0.35)) * s * 0.34
			ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(s * 0.16, -s * 0.06), tip + Vector2(-s * 0.08, -s * 0.2), tip + Vector2(-s * 0.04, s * 0.14)]), col)
		"bulb":
			var g := c + Vector2(0, -s * 0.06)
			for k in 5: # little rays: the idea lights up
				var a := -PI * 0.5 + (k - 2) * 0.55
				ci.draw_line(g + Vector2(cos(a), sin(a)) * s * 0.36, g + Vector2(cos(a), sin(a)) * s * 0.5, col, w * 0.8, true)
			disc(ci, g, s * 0.26, col)
			ci.draw_colored_polygon(PackedVector2Array([g + Vector2(-s * 0.18, s * 0.14), g + Vector2(s * 0.18, s * 0.14), g + Vector2(s * 0.11, s * 0.3), g + Vector2(-s * 0.11, s * 0.3)]), col)
			ci.draw_line(c + Vector2(-s * 0.11, s * 0.31), c + Vector2(s * 0.11, s * 0.31), col, w, true)
			ci.draw_line(c + Vector2(-s * 0.08, s * 0.4), c + Vector2(s * 0.08, s * 0.4), col, w, true)
			disc(ci, g + Vector2(-s * 0.09, -s * 0.08), s * 0.07, Color(1, 1, 1, 0.7))
		"star":
			star(ci, c, s * 0.5, col)
		"star_badge": # a star with a little depth under it (the Daily button)
			star(ci, c + Vector2(0, s * 0.08), s * 0.5, _al(HONEY_DEEP.darkened(0.35), col.a))
			star(ci, c, s * 0.5, col)
		"target": # a bullseye with a dart (missions): bold enough to read small
			disc(ci, c + Vector2(0, s * 0.06), s * 0.46, Color(0, 0, 0, 0.22 * col.a))
			orb(ci, c, s * 0.46, _al(Color("#FF8478"), col.a), _al(BADGE.darkened(0.22), col.a))
			orb(ci, c, s * 0.33, _al(Color.WHITE, col.a), _al(Color("#DDD5C8"), col.a))
			orb(ci, c, s * 0.2, _al(Color("#FF8478"), col.a), _al(BADGE.darkened(0.22), col.a))
			disc(ci, c, s * 0.07, _al(Color.WHITE, col.a))
			gloss(ci, c, s * 0.46, 0.35 * col.a)
			ci.draw_line(c, c + Vector2(s * 0.4, -s * 0.4), _al(PLUM_DEEP, col.a), w, true)
			grad_poly(ci, PackedVector2Array([c + Vector2(s * 0.28, -s * 0.52), c + Vector2(s * 0.52, -s * 0.52), c + Vector2(s * 0.52, -s * 0.28)]), _al(HONEY, col.a), _al(HONEY_DEEP, col.a))
		"chest": # a little wooden treasure chest
			_chest(ci, c, s, Color("#B5733A"), Color("#D18A47"), HONEY_DEEP, HONEY, HONEY_DEEP)
		"chest_gold": # the star chest: gold, plum bands, a red gem
			_chest(ci, c, s, HONEY_DEEP, HONEY, PLUM, PLUM, BADGE)
		"chevron": # ›: this row opens something
			ci.draw_polyline(PackedVector2Array([c + Vector2(-s * 0.16, -s * 0.36), c + Vector2(s * 0.2, 0), c + Vector2(-s * 0.16, s * 0.36)]), col, w * 1.4, true)
		"back": # a rounded arrow pointing left
			ci.draw_line(c + Vector2(s * 0.36, 0), c + Vector2(-s * 0.3, 0), col, w * 1.5, true)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-s * 0.02, -s * 0.32), c + Vector2(-s * 0.34, 0), c + Vector2(-s * 0.02, s * 0.32)]), col, w * 1.5, true)
			disc(ci, c + Vector2(-s * 0.34, 0), w * 0.75, col)
		"home":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.46), c + Vector2(s * 0.48, -s * 0.04), c + Vector2(-s * 0.48, -s * 0.04)]), col)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.34, -s * 0.06), Vector2(s * 0.68, s * 0.5)), col)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.1, s * 0.16), Vector2(s * 0.2, s * 0.28)), Color(0, 0, 0, 0.3))
		"play":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.3, -s * 0.4), c + Vector2(s * 0.42, 0), c + Vector2(-s * 0.3, s * 0.4)]), col)
		"check":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-s * 0.36, 0), c + Vector2(-s * 0.08, s * 0.28), c + Vector2(s * 0.4, -s * 0.3)]), col, w * 1.6, true)
