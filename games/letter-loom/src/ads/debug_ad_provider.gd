class_name DebugAdProvider
extends AdProvider
## Desktop and tests only: clearly labelled fake ads (no network, no real ad) so the reward,
## pacing and banner layout can be tested end to end without a phone.

const BANNER_PX := 100

var host: Node
var banner_layer: CanvasLayer


func _init(host_node: Node) -> void:
	host = host_node


func provider_name() -> String:
	return "debug"


func rewarded_ready() -> bool:
	return true


func interstitial_ready() -> bool:
	return true


func app_open_ready() -> bool:
	return true


func show_rewarded(on_reward: Callable, on_done: Callable) -> void:
	_fake("TEST rewarded ad\n(no real ad in debug builds)", func():
		on_reward.call() # granted once, after the "ad" completes
		on_done.call())


func show_interstitial(on_done: Callable) -> void:
	_fake("TEST interstitial\n(no real ad in debug builds)", on_done)


func show_app_open(on_done: Callable) -> void:
	_fake("TEST app open ad\n(no real ad in debug builds)", on_done)


## A grey strip at the bottom of the window, BANNER_PX screen pixels high, like a real banner.
func show_banner() -> void:
	if banner_layer != null:
		banner_layer.visible = true
		banner_changed.emit()
		return
	banner_layer = CanvasLayer.new()
	banner_layer.layer = 90
	var strip := ColorRect.new()
	strip.color = Color(0.25, 0.25, 0.25, 0.92)
	strip.mouse_filter = Control.MOUSE_FILTER_STOP
	strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	var window_h := float(DisplayServer.window_get_size().y)
	var scale := 1.0 if window_h <= 1.0 else host.get_viewport().get_visible_rect().size.y / window_h
	strip.offset_top = -BANNER_PX * scale
	var label := Label.new()
	label.text = "TEST banner"
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color.WHITE)
	strip.add_child(label)
	banner_layer.add_child(strip)
	host.add_child(banner_layer)
	banner_changed.emit()


func hide_banner() -> void:
	if banner_layer != null:
		banner_layer.visible = false
		banner_changed.emit()


func banner_height_px() -> int:
	return BANNER_PX if banner_layer != null and banner_layer.visible else 0


func _fake(text: String, then: Callable) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	var cover := ColorRect.new()
	cover.color = Color(0, 0, 0, 0.92)
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(cover)
	var label := Label.new()
	label.text = text
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 34)
	label.add_theme_color_override("font_color", Color.WHITE)
	cover.add_child(label)
	host.add_child(layer)
	await host.get_tree().create_timer(1.2).timeout
	layer.queue_free()
	then.call()
