class_name Dialog
extends Control
## A card over a dimmed screen: title, a line of text, stacked buttons. It pops in with a
## small overshoot while the backdrop darkens, and shrinks away when a button is pressed.
## options: Array of [label, action (Callable), soft (bool)]; a fourth item "gold" makes a
## reward button. The action runs at once; the card frees itself after its exit animation.
## columns > 1 lays the buttons out in a compact grid (shorter buttons), for long lists such as
## the language picker; the default single column is unchanged.

const IN := 0.26
const OUT := 0.14

const FROST := preload("res://src/ui/frost.gdshader")

var card: PanelContainer
var frost: ColorRect             ## the glass look: the screen behind, blurred (Look.GLASS)
var dim := 0.0
var closing := false


static func open(host: Control, title: String, text: String, options: Array, columns := 1) -> Dialog:
	var d := Dialog.new()
	d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	d.mouse_filter = Control.MOUSE_FILTER_STOP
	host.add_child(d)
	d._build(title, text, options, columns)
	Sfx.play("pop")
	return d


func _build(title: String, text: String, options: Array, columns := 1) -> void:
	if Look.GLASS:
		# a fresh copy of the screen: the home screen's glass panes already took one, without the HUD
		var copy := BackBufferCopy.new()
		copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
		add_child(copy)
		frost = ColorRect.new()
		frost.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var m := ShaderMaterial.new()
		m.shader = FROST
		frost.material = m
		add_child(frost)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	card = PanelContainer.new()
	var box := Look.card(Look.TILE, 32, 4, 8.0)
	box.set_content_margin_all(30)
	if Look.GLASS:
		box.content_margin_top = 26
	if Look.ART_3D:
		box.border_color = Look.HONEY
		box.set_border_width_all(4)
	card.add_theme_stylebox_override("panel", box)
	card.custom_minimum_size = Vector2(minf(size.x - 64.0, 560.0), 0)
	centre.add_child(card)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 14)
	card.add_child(list)
	var head := Label.new()
	head.text = title
	head.add_theme_font_override("font", Look.bold())
	head.add_theme_font_size_override("font_size", 40)
	list.add_child(head)
	if text != "":
		var body := Label.new()
		body.text = text
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_theme_color_override("font_color", Look.INK_SOFT)
		list.add_child(body)
	var holder: Container = list
	if columns > 1:
		var grid := GridContainer.new()
		grid.columns = columns
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		list.add_child(grid)
		holder = grid
	for o in options:
		var b := Button.new()
		b.text = o[0]
		b.custom_minimum_size = Vector2(0, 88)
		if columns > 1: # the cells share the card width evenly
			b.custom_minimum_size = Vector2(0, 76)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.clip_text = true
		if o.size() > 3 and o[3] == "gold":
			Look.gild(b)
		elif o[2]:
			Look.soften(b)
		var action: Callable = o[1]
		b.pressed.connect(func():
			Sfx.play("tap")
			close()
			if action.is_valid():
				action.call())
		holder.add_child(b)
	if Game.reduce_motion:
		dim = 1.0
		return
	card.modulate.a = 0.0
	card.scale = Vector2(0.82, 0.82)
	_appear.call_deferred()


func _appear() -> void:
	card.pivot_offset = card.size / 2.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(card, "scale", Vector2.ONE, IN).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "modulate:a", 1.0, IN * 0.6)
	tw.tween_property(self, "dim", 1.0, IN)


## Shrinks the card away, then frees the dialog. Safe to call twice.
func close() -> void:
	if closing:
		return
	closing = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE # the screen underneath takes taps at once
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	if Game.reduce_motion:
		queue_free()
		return
	card.pivot_offset = card.size / 2.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(card, "scale", Vector2(0.9, 0.9), OUT).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(card, "modulate:a", 0.0, OUT)
	tw.tween_property(self, "dim", 0.0, OUT)
	tw.chain().tween_callback(queue_free)


func _process(_delta: float) -> void:
	if frost != null:
		# the whole window, also the strip under the status bar the screens leave free
		var k := get_global_transform().get_scale()
		frost.size = get_viewport_rect().size / k
		frost.global_position = Vector2.ZERO
		(frost.material as ShaderMaterial).set_shader_parameter("amount", dim)
		return
	queue_redraw()


func _draw() -> void:
	if frost == null:
		draw_rect(Rect2(Vector2.ZERO, size), Color(Look.INK, 0.5 * dim))
