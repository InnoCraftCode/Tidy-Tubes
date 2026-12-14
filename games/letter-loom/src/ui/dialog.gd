class_name Dialog
extends Control
## A card over a dimmed screen: title, a line of text, stacked buttons. It pops in with a
## small overshoot while the backdrop darkens, and shrinks away when a button is pressed.
## options: Array of [label, action (Callable), soft (bool)]; a fourth item "gold" makes a
## reward button. The action runs at once; the card frees itself after its exit animation.

const IN := 0.26
const OUT := 0.14

var card: PanelContainer
var dim := 0.0
var closing := false


static func open(host: Control, title: String, text: String, options: Array) -> Dialog:
	var d := Dialog.new()
	d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	d.mouse_filter = Control.MOUSE_FILTER_STOP
	host.add_child(d)
	d._build(title, text, options)
	Sfx.play("pop")
	return d


func _build(title: String, text: String, options: Array) -> void:
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	card = PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Look.TILE
	box.border_color = Look.HONEY
	box.set_border_width_all(4)
	box.set_corner_radius_all(32)
	box.set_content_margin_all(30)
	box.shadow_color = Color(Look.WOOD_DARK, 0.35)
	box.shadow_size = 18
	box.shadow_offset = Vector2(0, 10)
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
	for o in options:
		var b := Button.new()
		b.text = o[0]
		b.custom_minimum_size = Vector2(0, 88)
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
		list.add_child(b)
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
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Look.INK, 0.5 * dim))
