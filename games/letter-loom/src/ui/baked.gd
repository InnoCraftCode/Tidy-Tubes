class_name Baked
extends TextureRect
## A still drawing kept as one picture: `painter` (a Callable taking the CanvasItem to draw on, in
## game units) runs again only when `refresh` gets a new key, so a page full of cards costs one
## draw call a frame instead of hundreds. Used by the style shop (2026-12-24), as MapWorld.plate
## is for the map. See-through parts stay see-through.

const MAX_SIDE := 4096.0         ## largest side in pixels (every OpenGL ES 3 phone does this)

var painter: Callable
var paints := 0                  ## how many times it was painted (tests)
var px := 1.0                    ## pixels per game unit
var _view: SubViewport
var _pen: Node2D
var _key: Variant = null


static func make(draw_it: Callable) -> Baked:
	var b := Baked.new()
	b.painter = draw_it
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.layout_direction = Control.LAYOUT_DIRECTION_LTR
	b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	b.stretch_mode = TextureRect.STRETCH_SCALE
	b._view = SubViewport.new()
	b._view.disable_3d = true
	b._view.gui_disable_input = true
	b._view.transparent_bg = true
	b._view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	b.add_child(b._view)
	b._pen = Node2D.new()
	b._pen.draw.connect(func(): b.painter.call(b._pen))
	b._view.add_child(b._pen)
	b.texture = b._view.get_texture()
	var mix := CanvasItemMaterial.new() # colours drawn over nothing come out already multiplied by their alpha
	mix.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	b.material = mix
	return b


## Sets the size in game units and paints again when `key` (anything the drawing depends on), the
## size or the screen's scale changed.
func refresh(area: Vector2, key: Variant) -> void:
	if not is_inside_tree() or area.x < 1.0 or area.y < 1.0:
		return
	px = get_viewport().get_final_transform().get_scale().x # screen pixels per game unit
	px = minf(maxf(px, 0.1), MAX_SIDE / maxf(area.x, area.y))
	var full := [area, px, key]
	size = area
	if full == _key:
		return
	_key = full
	paints += 1
	_view.canvas_item_default_texture_filter = get_viewport().canvas_item_default_texture_filter
	_view.size = Vector2i((area * px).ceil())
	_view.oversampling_override = px # letters as sharp as on the screen itself
	_view.canvas_transform = Transform2D(0.0, Vector2(px, px), 0.0, Vector2.ZERO)
	size = Vector2(_view.size) / px
	_pen.queue_redraw()
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


## Slides the picture by whole pixels: it stays sharp while it moves.
func slide_to(y: float) -> void:
	position = Vector2(0, roundf(y * px) / px)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		_key = null # the phone may have dropped the picture
