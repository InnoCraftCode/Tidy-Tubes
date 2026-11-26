class_name IconButton
extends Button
## A button with a drawn icon (Look.icon). With a caption, the icon sits above a small label
## (bottom navigation); without one, it is centred (round tool buttons). A badge shows a number
## or "!" on its corner (hints left, a reward waiting). Pressing it uses the shared button feel
## of main.gd (it is a Button).

var kind := ""
var caption := ""
var badge := ""
var icon_color := Color.WHITE
var round := false


static func make(icon_kind: String, label: String, action: Callable, skin := "teal") -> IconButton:
	var b := IconButton.new()
	b.kind = icon_kind
	b.caption = label
	match skin:
		"soft":
			Look.soften(b)
			b.icon_color = Look.INK
		"gold":
			Look.gild(b)
			b.icon_color = Look.INK
		"flat": # no box: an icon (and caption) sitting on a bar drawn by the screen
			for st in ["normal", "hover", "pressed", "focus", "disabled"]:
				b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
			b.icon_color = Color(1, 1, 1, 0.92)
		"plum":
			b.add_theme_stylebox_override("normal", ButtonArt.box(Color("#6E4A82"), Look.PLUM, Look.PLUM_DEEP))
			b.add_theme_stylebox_override("hover", ButtonArt.box(Color("#7C5690"), Color("#563766"), Look.PLUM_DEEP))
			b.add_theme_stylebox_override("pressed", ButtonArt.box(Look.PLUM, Color("#3C2449"), Look.PLUM_DEEP.darkened(0.2), true))
	b.pressed.connect(func():
		Sfx.play("tap")
		action.call())
	return b


func _draw() -> void:
	var col := icon_color if not disabled else Color(icon_color, 0.4)
	var sink := 3.0 if button_pressed or is_pressed() else 0.0
	if caption == "":
		Look.icon(self, kind, Vector2(size.x / 2.0, size.y / 2.0 - 3.0 + sink), minf(size.x, size.y) * 0.46, col)
	else:
		var s := minf(size.y * 0.42, 46.0)
		Look.icon(self, kind, Vector2(size.x / 2.0, size.y * 0.40 + sink), s, col)
		draw_string(Look.font(), Vector2(0, size.y - 22.0 + sink), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, 19, col)
	if badge != "":
		var at := Vector2(size.x - 14.0, 14.0)
		draw_circle(at, 17.0, Color.WHITE)
		draw_circle(at, 14.0, Look.BADGE)
		draw_string(Look.bold(), at + Vector2(-17, 7), badge, HORIZONTAL_ALIGNMENT_CENTER, 34, 20, Color.WHITE)
