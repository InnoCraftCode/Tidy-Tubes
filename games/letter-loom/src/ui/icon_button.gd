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
var glass := false               ## the glass skin: a highlight is drawn along the top


static func make(icon_kind: String, label: String, action: Callable, skin := "teal") -> IconButton:
	var b := IconButton.new()
	b.kind = icon_kind
	b.caption = label
	if Look.GLASS and skin in ["plum", "gold"]:
		# iPhone-like glass key: the screen behind blurred and tinted (plum, or honey for the hint),
		# a light rim and a bright highlight along its top edge
		var gold := skin == "gold"
		b.glass = true
		b.add_theme_stylebox_override("normal", Look.glass_key(Color(1, 1, 1, 0.08)))
		b.add_theme_stylebox_override("hover", Look.glass_key(Color(1, 1, 1, 0.12)))
		b.add_theme_stylebox_override("pressed", Look.glass_key(Color(1, 1, 1, 0.16), true))
		b.add_theme_stylebox_override("disabled", Look.glass_key(Color(1, 1, 1, 0.04)))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		Look.frost_under(b, Color(Look.HONEY, 0.72) if gold else Color(Look.PLUM_DEEP, 0.5))
		b.icon_color = Look.INK if gold else Color.WHITE
		skin = ""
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
	if glass: # the specular highlight of the glass along its upper edge
		var r := minf(size.x, size.y) / 2.0 - 4.0
		var c := size / 2.0
		if size.x > size.y + 4.0: # a capsule: a straight line between the two ends
			draw_line(Vector2(r + 6.0, 6.0), Vector2(size.x - r - 6.0, 6.0), Color(1, 1, 1, 0.5), 2.0, true)
		else:
			draw_arc(c, r, PI * 1.15, PI * 1.85, 24, Color(1, 1, 1, 0.6), 2.5, true)
	var col := icon_color if not disabled else Color(icon_color, 0.4)
	var sink := 3.0 if button_pressed or is_pressed() else 0.0
	if caption == "":
		Look.icon(self, kind, Vector2(size.x / 2.0, size.y / 2.0 - 3.0 + sink), minf(size.x, size.y) * 0.46, col)
	else:
		var s := minf(size.y * 0.46, 54.0)
		Look.icon(self, kind, Vector2(size.x / 2.0, size.y * 0.38 + sink), s, col)
		draw_string(Look.font(), Vector2(0, size.y - 22.0 + sink), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, 19, col)
	if badge != "":
		var at := Vector2(size.x - 14.0, 14.0)
		Look.disc(self, at, 17.0, Color.WHITE)
		Look.disc(self, at, 14.0, Look.BADGE)
		draw_string(Look.bold(), at + Vector2(-17, 7), badge, HORIZONTAL_ALIGNMENT_CENTER, 34, 20, Color.WHITE)
