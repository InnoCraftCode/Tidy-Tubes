class_name ButtonArt
extends RefCounted
## Premium button skins painted once at start-up into small images and used as 9-slice
## StyleBoxTextures: a rounded face with a vertical gradient and a soft top highlight, sitting
## on a darker "depth" edge. Pressed skins sink the face onto the edge, so a press reads as a
## real push. Anti-aliased with a signed distance, cached per colour set.

const W := 96
const H := 96
const RADIUS := 26.0
const DEPTH := 8.0               ## edge under the face at rest
const DEPTH_PRESSED := 3.0

static var _cache := {}


## top/bottom: face gradient; edge: the depth under it. pressed: the sunk variant.
static func box(top: Color, bottom: Color, edge: Color, pressed := false) -> StyleBoxTexture:
	var key := "%s|%s|%s|%s" % [top.to_html(), bottom.to_html(), edge.to_html(), pressed]
	if not _cache.has(key):
		_cache[key] = _make(top, bottom, edge, pressed)
	var tex: Texture2D = _cache[key]
	var s := StyleBoxTexture.new()
	s.texture = tex
	s.texture_margin_left = RADIUS + 2.0
	s.texture_margin_right = RADIUS + 2.0
	s.texture_margin_top = RADIUS + 2.0
	s.texture_margin_bottom = RADIUS + DEPTH + 2.0
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 10.0 + (DEPTH - DEPTH_PRESSED if pressed else 0.0)
	s.content_margin_bottom = 18.0 - (DEPTH - DEPTH_PRESSED if pressed else 0.0)
	return s


static func _make(top: Color, bottom: Color, edge: Color, pressed: bool) -> ImageTexture:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var sink := DEPTH - DEPTH_PRESSED if pressed else 0.0
	var face_top := sink
	var face_bottom := H - DEPTH
	for y in H:
		for x in W:
			var px := Vector2(x + 0.5, y + 0.5)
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
			if a <= 0.0:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var rgb := (Color(face.r, face.g, face.b) * fa + Color(edge.r, edge.g, edge.b) * ea * (1.0 - fa)) / a
			img.set_pixel(x, y, Color(rgb.r, rgb.g, rgb.b, a))
	return ImageTexture.create_from_image(img)


## 0..1: how much of the pixel lies inside the rounded rect (1-pixel anti-aliasing).
static func _coverage(p: Vector2, r: Rect2) -> float:
	var c := r.get_center()
	var half := r.size / 2.0 - Vector2(RADIUS, RADIUS)
	var q := (p - c).abs() - half
	var outside := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length()
	var d := outside + minf(maxf(q.x, q.y), 0.0) - RADIUS
	return clampf(0.5 - d, 0.0, 1.0)
