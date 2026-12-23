class_name ButtonArt
extends RefCounted
## Premium button skins painted once at start-up into small high-density images and used as
## 9-slice boxes: a rounded face with a vertical gradient and a soft top highlight, sitting
## on a darker "depth" edge. Pressed skins sink the face onto the edge, so a press reads as a
## real push. Anti-aliased with a signed distance, cached per colour set.

const W := 60                    ## logical units: two corners and a thin stretchable middle
const H := 96
const SCALE := 3                 ## texels per unit: stays sharp on 1080p and 1440p phones
const RADIUS := 26.0
const DEPTH := 8.0               ## edge under the face at rest
const DEPTH_PRESSED := 3.0

static var _cache := {}


## A 9-slice box whose texture holds SCALE texels per unit. StyleBoxTexture cannot do that:
## it draws corners at the texture's own pixel size.
class HiResBox extends StyleBox:
	var texture: Texture2D
	var left := 0.0
	var top := 0.0
	var right := 0.0
	var bottom := 0.0
	var modulate := Color.WHITE

	func _draw(to_canvas_item: RID, rect: Rect2) -> void:
		if texture != null and left + right <= 0.0: # a whole picture, stretched
			RenderingServer.canvas_item_add_texture_rect(to_canvas_item, rect, texture.get_rid(), false, modulate)
			return
		if texture == null or rect.size.x <= 0.0 or rect.size.y <= 0.0:
			return
		var k := minf(1.0, minf(rect.size.x / (left + right), rect.size.y / (top + bottom)))
		var dx := [0.0, left * k, rect.size.x - right * k, rect.size.x]
		var dy := [0.0, top * k, rect.size.y - bottom * k, rect.size.y]
		var ts := texture.get_size()
		var sx := [0.0, left * ButtonArt.SCALE, ts.x - right * ButtonArt.SCALE, ts.x]
		var sy := [0.0, top * ButtonArt.SCALE, ts.y - bottom * ButtonArt.SCALE, ts.y]
		var rid := texture.get_rid()
		for j in 3:
			for i in 3:
				var w: float = dx[i + 1] - dx[i]
				var h: float = dy[j + 1] - dy[j]
				if w <= 0.0 or h <= 0.0:
					continue
				RenderingServer.canvas_item_add_texture_rect_region(to_canvas_item,
					Rect2(rect.position.x + dx[i], rect.position.y + dy[j], w, h), rid,
					Rect2(sx[i], sy[j], sx[i + 1] - sx[i], sy[j + 1] - sy[j]))


## A whole picture as a box (the 3D letter tile), tinted.
static func picture(tex: Texture2D, tint: Color) -> StyleBox:
	var s := HiResBox.new()
	s.texture = tex
	s.modulate = tint
	return s


## top/bottom: face gradient; edge: the depth under it. pressed: the sunk variant.
## drawn: the drawn key with its ink line whatever the menus look like (the puzzle tiles).
static func box(top: Color, bottom: Color, edge: Color, pressed := false, drawn := false) -> StyleBox:
	var glass := Look.GLASS and not drawn and not Look.ART_3D
	var key := "%s|%s|%s|%s|%s" % [top.to_html(), bottom.to_html(), edge.to_html(), pressed, glass]
	if not _cache.has(key):
		_cache[key] = _make_glass(top, bottom, edge, pressed) if glass else _make(top, bottom, edge, pressed)
	var s := HiResBox.new()
	s.texture = _cache[key]
	s.left = RADIUS + 2.0
	s.right = RADIUS + 2.0
	s.top = RADIUS + 2.0
	s.bottom = RADIUS + DEPTH + 2.0
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 10.0 + (DEPTH - DEPTH_PRESSED if pressed else 0.0)
	s.content_margin_bottom = 18.0 - (DEPTH - DEPTH_PRESSED if pressed else 0.0)
	return s


static func _make(top: Color, bottom: Color, edge: Color, pressed: bool) -> ImageTexture:
	if not Look.ART_3D:
		return _make_drawn(top, bottom, edge, pressed)
	var pw := W * SCALE
	var ph := H * SCALE
	var img := Image.create(pw, ph, false, Image.FORMAT_RGBA8)
	var sink := DEPTH - DEPTH_PRESSED if pressed else 0.0
	var face_top := sink
	var face_bottom := H - DEPTH
	@warning_ignore("integer_division")
	var half := pw / 2 # the skin is symmetric: paint the left half, mirror it
	for y in ph:
		for x in half:
			var px := Vector2(x + 0.5, y + 0.5) / SCALE
			# depth edge: the full rounded rect, offset down
			var ea := edge.a * _coverage(px, Rect2(0, DEPTH, W, H - DEPTH))
			# the face: gradient, a soft highlight on its upper third, a thin light rim on top
			var fa := 0.0
			var face := top
			var f := _coverage(px, Rect2(0, face_top, W, face_bottom - face_top))
			if f > 0.0:
				var u := clampf((px.y - face_top) / (face_bottom - face_top), 0.0, 1.0)
				face = top.lerp(bottom, u)
				var shine := 0.16 * clampf(1.0 - u * 3.0, 0.0, 1.0) + (0.22 if px.y - face_top < 3.0 else 0.0)
				fa = face.a * f
				face = Color(Color(face.r, face.g, face.b).lerp(Color.WHITE, shine), 1.0)
			# face over edge ("over" compositing keeps translucent skins translucent)
			var a := fa + ea * (1.0 - fa)
			var out := Color(0, 0, 0, 0)
			if a > 0.0:
				var rgb := (Color(face.r, face.g, face.b) * fa + Color(edge.r, edge.g, edge.b) * ea * (1.0 - fa)) / a
				out = Color(rgb.r, rgb.g, rgb.b, a)
			img.set_pixel(x, y, out)
			img.set_pixel(pw - 1 - x, y, out)
	return ImageTexture.create_from_image(img)


## The drawn look: an ink outline round the whole key, a flat face, a flat darker edge under it
## with an ink line between the two, and a crisp white highlight along the top of the face.
static func _make_drawn(top: Color, bottom: Color, edge: Color, pressed: bool) -> ImageTexture:
	const LINE := 3.0
	var pw := W * SCALE
	var ph := H * SCALE
	var img := Image.create(pw, ph, false, Image.FORMAT_RGBA8)
	var sink := DEPTH - DEPTH_PRESSED if pressed else 0.0
	var face_bottom := H - DEPTH
	var ink := Look.ink_of(edge)
	var face := top.lerp(bottom, 0.35)
	var whole := Rect2(0, sink, W, H - sink)
	var inside := whole.grow(-LINE)
	var face_line := Rect2(LINE, sink + LINE, W - LINE * 2.0, face_bottom - sink - LINE)
	var face_rect := Rect2(LINE, sink + LINE, W - LINE * 2.0, face_bottom - sink - LINE * 2.0)
	var shine := Rect2(LINE + 7.0, sink + LINE + 4.0, W - LINE * 2.0 - 14.0, 6.0)
	@warning_ignore("integer_division")
	var half := pw / 2 # the skin is symmetric: paint the left half, mirror it
	for y in ph:
		for x in half:
			var px := Vector2(x + 0.5, y + 0.5) / SCALE
			var out := Color(0, 0, 0, 0)
			out = _over(out, ink, _coverage(px, whole))
			out = _over(out, edge, _coverage(px, inside, RADIUS - LINE))
			out = _over(out, ink, _coverage(px, face_line, RADIUS - LINE))
			out = _over(out, face, _coverage(px, face_rect, RADIUS - LINE))
			out = _over(out, Color(1, 1, 1, 0.5 * face.a), _coverage(px, shine, 3.0))
			img.set_pixel(x, y, out)
			img.set_pixel(pw - 1 - x, y, out)
	return ImageTexture.create_from_image(img)


## The glass look: no ink line. A face with a vertical gradient and a glossy upper half, a bright
## rim along its top, and under it a soft shadow of the button's own colour instead of a hard
## edge. Pressed, the face sinks and the shadow tightens.
static func _make_glass(top: Color, bottom: Color, edge: Color, pressed: bool) -> ImageTexture:
	var pw := W * SCALE
	var ph := H * SCALE
	var img := Image.create(pw, ph, false, Image.FORMAT_RGBA8)
	var sink := DEPTH - DEPTH_PRESSED if pressed else 0.0
	var face_rect := Rect2(1.5, sink + 1.0, W - 3.0, H - DEPTH - 1.0)
	var shadow_rect := Rect2(4.0, sink + 4.0, W - 8.0, H - sink - 5.0)
	var shadow := Color(edge, (0.28 if pressed else 0.45) * edge.a)
	var rim := face_rect.grow(-1.6)
	@warning_ignore("integer_division")
	var half := pw / 2
	for y in ph:
		for x in half:
			var px := Vector2(x + 0.5, y + 0.5) / SCALE
			var out := Color(0, 0, 0, 0)
			out = _over(out, shadow, _soft(px, shadow_rect, RADIUS - 2.0, 4.0))
			var f := _coverage(px, face_rect)
			if f > 0.0:
				var u := clampf((px.y - face_rect.position.y) / face_rect.size.y, 0.0, 1.0)
				var face := top.lerp(bottom, u)
				face = Color(Color(face.r, face.g, face.b).lerp(Color.WHITE, 0.14 * clampf(1.0 - u * 2.2, 0.0, 1.0)), face.a)
				out = _over(out, face, f)
				# the bright rim: inside the face, outside the slightly smaller face, strongest on top
				var edge_k := f * (1.0 - _coverage(px, rim, RADIUS - 1.6))
				out = _over(out, Color(1, 1, 1, 0.55 * clampf(1.2 - u * 1.6, 0.15, 1.0)), edge_k)
			img.set_pixel(x, y, out)
			img.set_pixel(pw - 1 - x, y, out)
	return ImageTexture.create_from_image(img)


## Like _coverage, with a wide feathered edge (units): soft shadows.
static func _soft(p: Vector2, r: Rect2, radius: float, feather: float) -> float:
	var c := r.get_center()
	var half := r.size / 2.0 - Vector2(radius, radius)
	var q := (p - c).abs() - half
	var d := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - radius
	return clampf(0.5 - d / feather, 0.0, 1.0)


## col laid over dst with coverage k ("over" compositing, so translucent skins stay translucent).
static func _over(dst: Color, col: Color, k: float) -> Color:
	var fa := col.a * k
	if fa <= 0.0:
		return dst
	var a := fa + dst.a * (1.0 - fa)
	var rgb := (Color(col.r, col.g, col.b) * fa + Color(dst.r, dst.g, dst.b) * dst.a * (1.0 - fa)) / a
	return Color(rgb.r, rgb.g, rgb.b, a)


## 0..1: how much of the texel lies inside the rounded rect (1-texel anti-aliasing).
static func _coverage(p: Vector2, r: Rect2, radius := RADIUS) -> float:
	var c := r.get_center()
	var half := r.size / 2.0 - Vector2(radius, radius)
	var q := (p - c).abs() - half
	var outside := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length()
	var d := outside + minf(maxf(q.x, q.y), 0.0) - radius
	return clampf(0.5 - d * SCALE, 0.0, 1.0)
