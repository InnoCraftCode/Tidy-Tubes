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
		_bold = _weighted("res://assets/fonts/Baloo2.ttf", 800)
	return _bold


static func font() -> Font:
	if _text == null:
		_text = _weighted("res://assets/fonts/Nunito.ttf", 700)
	return _text


static func _weighted(path: String, weight: int) -> Font:
	var v := FontVariation.new()
	v.base_font = load(path)
	v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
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
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + i * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	ci.draw_colored_polygon(pts, col)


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
static func backdrop(ci: CanvasItem, size: Vector2, t: float) -> void:
	var id := Game.bg_style
	var top := Styles.colour(id, "top")
	var bottom := Styles.colour(id, "bottom")
	var thread := Styles.colour(id, "thread")
	var steps := 16
	for i in steps:
		ci.draw_rect(Rect2(0, size.y * i / steps, size.x, size.y / steps + 1.0), top.lerp(bottom, ease((i + 0.5) / steps, 0.8)))
	var tt := 0.0 if Game.reduce_motion else t
	# warm light pouring from the top centre
	for k in 5:
		ci.draw_circle(Vector2(size.x * 0.5, -size.y * 0.05), size.x * (0.35 + k * 0.18), Color(1, 1, 1, 0.07))
	# soft bubbles drifting up
	for k in 9:
		var by := size.y + 80.0 - fmod(tt * (9.0 + k * 2.0) + k * 173.0, size.y + 160.0)
		var bx := size.x * fmod(0.07 + k * 0.29, 1.0) + sin(tt * 0.5 + k) * 20.0
		ci.draw_circle(Vector2(bx, by), 18.0 + (k % 4) * 14.0, Color(1, 1, 1, 0.10))
	for k in 5:
		var pts := PackedVector2Array()
		var y0 := size.y * (0.12 + 0.19 * k)
		for i in 13:
			var x := size.x * (i / 12.0)
			pts.append(Vector2(x, y0 + sin(i * 0.7 + tt * (0.25 + k * 0.05) + k * 1.7) * (18.0 + k * 4.0)))
		ci.draw_polyline(pts, Color(thread, 0.55), 2.5, true)
	for k in 7:
		var speed := 14.0 + k * 3.0
		var y := size.y + 60.0 - fmod(tt * speed + k * 211.0, size.y + 140.0)
		var x := size.x * fmod(0.13 + k * 0.37, 1.0)
		var rot := sin(tt * 0.4 + k) * 0.35
		ci.draw_set_transform(Vector2(x, y), rot, Vector2.ONE)
		var r := Rect2(-18, -18, 36, 36)
		var b := StyleBoxFlat.new()
		b.bg_color = Color(1, 1, 1, 0.35)
		b.set_corner_radius_all(8)
		ci.draw_style_box(b, r)
		ci.draw_string(bold(), Vector2(-18, 9), "LOOMWORD"[k], HORIZONTAL_ALIGNMENT_CENTER, 36, 24, Color(thread.darkened(0.15), 0.5))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A four-point sparkle (for word, star and reward moments).
static func spark(ci: CanvasItem, c: Vector2, r: float, col: Color, rot := 0.0) -> void:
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
	ci.draw_circle(c, r, HONEY_DEEP)
	ci.draw_circle(c, r * 0.78, HONEY)
	ci.draw_circle(c, r * 0.34, HONEY_DEEP)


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
		ci.draw_circle(c + Vector2(0, r * 0.92), r * 0.7 * (1.0 - hop * 0.4), Color(WOOD_DARK, 0.18))
	purl_fx(ci, at, r, t, true)
	# a loose thread trailing behind
	var tail := PackedVector2Array()
	for i in 9:
		var u := i / 8.0
		tail.append(at + Vector2(-r * (0.8 + u * 1.1), r * (0.55 + 0.22 * sin(u * 7.0 + t * 2.0)) * (0.5 + u * 0.5)))
	ci.draw_polyline(tail, deep, 4.0, true)
	ci.draw_set_transform(at, 0.0, Vector2(1.0 / stretch, stretch))
	ci.draw_circle(Vector2.ZERO, r, deep)
	ci.draw_circle(Vector2.ZERO, r - 3.0, body)
	for k in 4: # strands of yarn wound around the ball
		var a := -0.9 + k * 0.5
		ci.draw_arc(Vector2(cos(a), sin(a)) * r * 0.25, r * 0.72, a + 0.6, a + 2.3, 14, Color(deep, 0.55), 2.5, true)
	_purl_pattern(ci, r, t, deep)
	ci.draw_circle(Vector2(-r * 0.38, -r * 0.42), r * 0.16, Color(1, 1, 1, 0.35)) # a little shine
	var blink := fmod(t, 3.4) > 3.25
	for side in [-1.0, 1.0]:
		var eye: Vector2 = Vector2(side * r * 0.34, -r * 0.12)
		if blink or (mood == "wink" and side > 0.0):
			ci.draw_line(eye - Vector2(r * 0.16, 0), eye + Vector2(r * 0.16, 0), INK, 3.0, true)
		else:
			var big := 1.18 if mood == "oh" else 1.0
			ci.draw_circle(eye, r * 0.2 * big, Color.WHITE)
			ci.draw_circle(eye + Vector2(look * r * 0.07, r * 0.02), r * 0.11 * big, INK)
		if mood == "oh":
			ci.draw_line(eye + Vector2(-r * 0.15, -r * 0.34), eye + Vector2(r * 0.15, -r * 0.4), INK, 2.5, true)
	if joy > 0.5 or mood == "wink":
		for side in [-1.0, 1.0]: # rosy cheeks when happy
			ci.draw_circle(Vector2(side * r * 0.55, r * 0.18), r * 0.12, Color("#FF9FB4"))
	var mouth := Vector2(0, r * 0.3)
	if mood == "oh":
		ci.draw_circle(mouth + Vector2(0, r * 0.05), r * 0.12, INK)
	else:
		ci.draw_arc(mouth, r * (0.16 + 0.1 * joy), 0.25, PI - 0.25, 10, INK, 3.0, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	purl_fx(ci, at, r, t, false)


## The pattern of a special Purl (style shop), drawn inside the ball in its local frame.
static func _purl_pattern(ci: CanvasItem, r: float, t: float, deep: Color) -> void:
	var item := Styles.find(Game.purl_style)
	var accent := Color(String(item.get("accent", "#FFFFFF")))
	match String(item.get("pattern", "")):
		"polka":
			for q in [Vector2(-0.45, 0.25), Vector2(0.1, 0.55), Vector2(0.55, 0.2), Vector2(-0.1, -0.62), Vector2(0.5, -0.45), Vector2(-0.62, -0.2)]:
				ci.draw_circle(q * r, r * 0.12, Color(accent, 0.9))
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
				ci.draw_circle(q, r * (0.035 + 0.03 * tw), Color(1, 1, 1, 0.5 + 0.5 * tw))
			ci.draw_arc(Vector2.ZERO, r * 0.5, t * 0.4, t * 0.4 + 2.2, 16, Color("#B48CFF", 0.6), r * 0.06, true)


## The effect around Purl (style shop): behind = glows and trails, in front = little things
## that float or circle. Still when animations are calm.
static func purl_fx(ci: CanvasItem, at: Vector2, r: float, t: float, behind: bool) -> void:
	var item := Styles.find(Game.fx_style)
	var fx := String(item.get("fx", ""))
	if fx == "":
		return
	var tint := Color(String(item.get("tint", "#FFFFFF")))
	var tt := 0.0 if Game.reduce_motion else t
	match fx:
		"aura":
			if behind:
				var pulse := 0.5 + 0.5 * sin(tt * 2.4)
				ci.draw_circle(at, r * (1.55 + 0.12 * pulse), Color(tint, 0.14))
				ci.draw_circle(at, r * 1.3, Color(tint, 0.22))
				for k in 8:
					var a := tt * 0.6 + k * TAU / 8.0
					ci.draw_line(at + Vector2(cos(a), sin(a)) * r * 1.15, at + Vector2(cos(a), sin(a)) * r * (1.5 + 0.15 * pulse), Color(tint, 0.5), 3.0, true)
		"comet":
			if behind:
				for k in 10:
					var u := k / 10.0
					var q := at + Vector2(-r * (0.6 + u * 2.4), sin(tt * 3.0 - u * 4.0) * r * 0.25 * u)
					ci.draw_circle(q, r * (0.55 - u * 0.45), Color(tint, 0.35 * (1.0 - u)))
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
					ci.draw_circle(q + Vector2(-2, -2), 1.6, Color(1, 1, 1, 0.8 * (1.0 - u)))
		"petals":
			if not behind:
				for k in 6:
					var a := tt * 0.8 + k * TAU / 6.0
					var q := at + Vector2(cos(a) * r * 1.45, sin(a) * r * 0.9)
					ci.draw_set_transform(q, a * 2.0, Vector2(1.0, 0.55))
					ci.draw_circle(Vector2.ZERO, r * 0.14, Color(tint, 0.9))
					ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"stars":
			if not behind:
				for k in 3:
					var a := tt * 1.6 + k * TAU / 3.0
					var q := at + Vector2(cos(a) * r * 1.6, sin(a) * r * 0.7 - r * 0.2)
					for m in 4: # a short trail
						var b := a - (m + 1) * 0.12
						ci.draw_circle(at + Vector2(cos(b) * r * 1.6, sin(b) * r * 0.7 - r * 0.2), r * (0.08 - m * 0.015), Color(tint, 0.4 - m * 0.09))
					star(ci, q, r * 0.2, tint)


static func _heart(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	ci.draw_circle(c + Vector2(-s * 0.5, 0), s * 0.55, col)
	ci.draw_circle(c + Vector2(s * 0.5, 0), s * 0.55, col)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 1.02, s * 0.15), c + Vector2(s * 1.02, s * 0.15), c + Vector2(0, s * 1.25)]), col)



# ---------------------------------------------------------------- modern skin (2026-11-25, "the game still feels classic")

const PLUM := Color("#4A2E5A")          ## HUD pills, outlines of the logo
const PLUM_DEEP := Color("#2F1B3B")
const GO := Color("#5CC93F")            ## the big play button
const GO_DEEP := Color("#2F8A2A")
const BADGE := Color("#F0524A")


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
		return ButtonArt.box(Color("#FFE58F"), Color("#FFB627"), Color("#D2860E"))
	var face := Styles.colour(Game.tile_style, "face")
	var edge := Styles.colour(Game.tile_style, "edge")
	return ButtonArt.box(face.lightened(0.10), face.darkened(0.06), edge.darkened(0.12))


## The big green play button.
static func go(b: Button) -> void:
	b.add_theme_stylebox_override("normal", ButtonArt.box(Color("#8BE36A"), GO, GO_DEEP))
	b.add_theme_stylebox_override("hover", ButtonArt.box(Color("#9BEB7C"), Color("#6AD24C"), GO_DEEP))
	b.add_theme_stylebox_override("pressed", ButtonArt.box(GO, Color("#47B02F"), GO_DEEP.darkened(0.2), true))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, Color.WHITE)
	b.add_theme_color_override("font_outline_color", GO_DEEP)
	b.add_theme_constant_override("outline_size", 8)


## A HUD pill (dark plum, rounded) behind a counter.
static func pill(ci: CanvasItem, r: Rect2) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = Color(PLUM, 0.88)
	b.set_corner_radius_all(int(r.size.y / 2.0))
	b.shadow_color = Color(PLUM_DEEP, 0.25)
	b.shadow_size = 4
	b.shadow_offset = Vector2(0, 3)
	ci.draw_style_box(b, r)


## Chunky text with an outline and a drop shadow (titles, the logo).
static func headline(ci: CanvasItem, pos: Vector2, text: String, width: float, size: int, fill: Color,
		outline := PLUM, outline_w := 10, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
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


## Small vector icons. c = centre, s = size in px.
static func icon(ci: CanvasItem, kind: String, c: Vector2, s: float, col: Color) -> void:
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
		"calendar":
			var r := Rect2(c - Vector2(s * 0.46, s * 0.36), Vector2(s * 0.92, s * 0.84))
			ci.draw_rect(r, Color(col, 0.2))
			ci.draw_rect(r, col, false, w)
			ci.draw_rect(Rect2(r.position, Vector2(r.size.x, s * 0.2)), col)
			for k in 2:
				ci.draw_line(c + Vector2((k * 2 - 1) * s * 0.22, -s * 0.48), c + Vector2((k * 2 - 1) * s * 0.22, -s * 0.28), col, w, true)
			for k in 6:
				ci.draw_circle(c + Vector2(-s * 0.25 + (k % 3) * s * 0.25, s * 0.08 + (k / 3) * s * 0.22), s * 0.06, col)
		"tapestry":
			var r := Rect2(c - Vector2(s * 0.42, s * 0.42), Vector2(s * 0.84, s * 0.84))
			ci.draw_rect(r, Color(col, 0.2))
			ci.draw_rect(r, col, false, w)
			var h := c + Vector2(0, s * 0.06)
			ci.draw_circle(h + Vector2(-s * 0.12, -s * 0.1), s * 0.14, col)
			ci.draw_circle(h + Vector2(s * 0.12, -s * 0.1), s * 0.14, col)
			ci.draw_colored_polygon(PackedVector2Array([h + Vector2(-s * 0.26, -s * 0.06), h + Vector2(s * 0.26, -s * 0.06), h + Vector2(0, s * 0.24)]), col)
		"book":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.32), c + Vector2(-s * 0.5, -s * 0.42), c + Vector2(-s * 0.5, s * 0.36), c + Vector2(0, s * 0.46)]), Color(col, 0.25))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.32), c + Vector2(s * 0.5, -s * 0.42), c + Vector2(s * 0.5, s * 0.36), c + Vector2(0, s * 0.46)]), Color(col, 0.25))
			ci.draw_polyline(PackedVector2Array([c + Vector2(0, s * 0.46), c + Vector2(-s * 0.5, s * 0.36), c + Vector2(-s * 0.5, -s * 0.42), c + Vector2(0, -s * 0.32), c + Vector2(s * 0.5, -s * 0.42), c + Vector2(s * 0.5, s * 0.36), c + Vector2(0, s * 0.46), c + Vector2(0, -s * 0.32)]), col, w, true)
		"bag":
			var r := Rect2(c - Vector2(s * 0.42, s * 0.2), Vector2(s * 0.84, s * 0.66))
			var b := StyleBoxFlat.new()
			b.bg_color = col
			b.set_corner_radius_all(int(s * 0.12))
			ci.draw_style_box(b, r)
			ci.draw_arc(c + Vector2(0, -s * 0.2), s * 0.22, PI, TAU, 14, col, w, true)
		"gear":
			for k in 8:
				var a := k * TAU / 8.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * s * 0.28, c + Vector2(cos(a), sin(a)) * s * 0.48, col, s * 0.16, true)
			ci.draw_circle(c, s * 0.34, col)
			ci.draw_circle(c, s * 0.13, Color(0, 0, 0, 0.35))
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
			ci.draw_circle(g, s * 0.26, col)
			ci.draw_colored_polygon(PackedVector2Array([g + Vector2(-s * 0.18, s * 0.14), g + Vector2(s * 0.18, s * 0.14), g + Vector2(s * 0.11, s * 0.3), g + Vector2(-s * 0.11, s * 0.3)]), col)
			ci.draw_line(c + Vector2(-s * 0.11, s * 0.31), c + Vector2(s * 0.11, s * 0.31), col, w, true)
			ci.draw_line(c + Vector2(-s * 0.08, s * 0.4), c + Vector2(s * 0.08, s * 0.4), col, w, true)
			ci.draw_circle(g + Vector2(-s * 0.09, -s * 0.08), s * 0.07, Color(1, 1, 1, 0.7))
		"star":
			star(ci, c, s * 0.5, col)
		"list": # a clipboard with ticked lines (missions)
			var board := StyleBoxFlat.new()
			board.bg_color = col
			board.set_corner_radius_all(int(s * 0.1))
			ci.draw_style_box(board, Rect2(c - Vector2(s * 0.36, s * 0.42), Vector2(s * 0.72, s * 0.9)))
			ci.draw_rect(Rect2(c + Vector2(-s * 0.14, -s * 0.5), Vector2(s * 0.28, s * 0.14)), HONEY_DEEP)
			for k in 3:
				var y := -s * 0.16 + k * s * 0.22
				ci.draw_polyline(PackedVector2Array([c + Vector2(-s * 0.24, y), c + Vector2(-s * 0.17, y + s * 0.07), c + Vector2(-s * 0.06, y - s * 0.06)]), TEAL, w, true)
				ci.draw_line(c + Vector2(0, y), c + Vector2(s * 0.24, y), Color(INK, 0.5), w * 0.8, true)
		"chest": # a little treasure chest
			var body := Rect2(c + Vector2(-s * 0.44, -s * 0.06), Vector2(s * 0.88, s * 0.5))
			ci.draw_rect(body, Color("#B5733A"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.44, -s * 0.06), c + Vector2(-s * 0.36, -s * 0.36),
				c + Vector2(s * 0.36, -s * 0.36), c + Vector2(s * 0.44, -s * 0.06)]), Color("#D18A47"))
			ci.draw_rect(Rect2(c + Vector2(-s * 0.46, -s * 0.1), Vector2(s * 0.92, s * 0.08)), HONEY_DEEP)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.06, -s * 0.36), Vector2(s * 0.12, s * 0.8)), HONEY)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.09, -s * 0.06), Vector2(s * 0.18, s * 0.16)), HONEY_DEEP)
		"chevron": # ›: this row opens something
			ci.draw_polyline(PackedVector2Array([c + Vector2(-s * 0.16, -s * 0.36), c + Vector2(s * 0.2, 0), c + Vector2(-s * 0.16, s * 0.36)]), col, w * 1.4, true)
		"back": # a rounded arrow pointing left
			ci.draw_line(c + Vector2(s * 0.36, 0), c + Vector2(-s * 0.3, 0), col, w * 1.5, true)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-s * 0.02, -s * 0.32), c + Vector2(-s * 0.34, 0), c + Vector2(-s * 0.02, s * 0.32)]), col, w * 1.5, true)
			ci.draw_circle(c + Vector2(-s * 0.34, 0), w * 0.75, col)
		"home":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.46), c + Vector2(s * 0.48, -s * 0.04), c + Vector2(-s * 0.48, -s * 0.04)]), col)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.34, -s * 0.06), Vector2(s * 0.68, s * 0.5)), col)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.1, s * 0.16), Vector2(s * 0.2, s * 0.28)), Color(0, 0, 0, 0.3))
		"play":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.3, -s * 0.4), c + Vector2(s * 0.42, 0), c + Vector2(-s * 0.3, s * 0.4)]), col)
		"check":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-s * 0.36, 0), c + Vector2(-s * 0.08, s * 0.28), c + Vector2(s * 0.4, -s * 0.3)]), col, w * 1.6, true)
