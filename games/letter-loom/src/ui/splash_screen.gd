class_name SplashScreen
extends Control
## The opening (replaces Godot's logo, which is turned off in project.godot): the six tiles of
## PURL drop in one by one with a bounce, WORD slides in under them and lights up, Purl rolls
## in trailing its thread, then the home screen fades in. 1.9 s; a tap skips it.
## Meanwhile the home screen (the map) is built behind it and its scenery recorded; a loading bar
## shows 0-100 % and the splash leaves once it is full (owner, 2026-11-26: "load it at the start,
## show a progress from 0 to 100 %").

const LENGTH := 1.9
const MAX_WAIT := 8.0            ## never keep the player waiting longer than this
const HOLD_AT := 0.9             ## the bar waits here while an app open ad loads (3 s at most)

var main: Node
var t := 0.0
var left := false
var played := {}                 ## sound cues already played
var held := 0.0                  ## seconds waited for the app open ad
var home: Control                ## the home screen being prepared behind
var shown := 0.0                 ## loading bar as drawn (eases towards the real progress)


func _ready() -> void:
	_prepare.call_deferred()


func _prepare() -> void:
	if main != null and main.has_method("prepare_home"):
		home = main.prepare_home()


func _progress() -> float:
	var p: float = home.progress() if is_instance_valid(home) else 1.0
	return minf(p, HOLD_AT) if Game.hold_opening(held) else p


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and t > 0.25 and _progress() >= 1.0:
		_leave()


func _process(delta: float) -> void:
	t += delta
	for i in 4: # a soft tick as each tile lands
		var land := 0.12 + i * 0.09 + 0.22
		if t >= land and not played.has(i):
			played[i] = true
			Sfx.play("tap", 1.0 + i * 0.06)
	if t >= 1.05 and not played.has("word"):
		played["word"] = true
		Sfx.word(2)
	if t >= LENGTH and (not is_instance_valid(home) or home.progress() >= 1.0):
		held += delta
	shown = move_toward(shown, _progress(), 2.5 * delta)
	var played_out := t >= LENGTH or (Game.reduce_motion and t >= 0.6)
	if (played_out and shown >= 1.0) or t >= MAX_WAIT:
		_leave()
	queue_redraw()


func _leave() -> void:
	if left:
		return
	left = true
	main.show_home()
	Game.launches += 1
	Game.save()
	Game.maybe_app_open(1 << 30) # cold start: "away" for as long as it takes


func _tile(at: Vector2, cell: float, ch: String, lit: bool, scale: float, alpha: float) -> void:
	var r := Rect2(at - Vector2(cell, cell) * scale / 2.0, Vector2(cell, cell) * scale).grow(-5)
	if alpha >= 0.99:
		draw_style_box(Look.tile_box(lit), r)
	else:
		_faded_tile(r, lit, alpha)
	var fs := int(cell * 0.56 * scale)
	draw_string(Look.bold(), r.position + Vector2(0, r.size.y * 0.5 + fs * 0.34), ch, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, Color(Look.INK, alpha))


## A tile still fading in: drawn on its own canvas item would be overkill, so a flat stand-in.
func _faded_tile(r: Rect2, lit: bool, alpha: float) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = Color(Look.HONEY if lit else Look.TILE, alpha)
	b.set_corner_radius_all(22)
	draw_style_box(b, r)


func _draw() -> void:
	var cell := minf(110.0, (size.x - 60.0) / 5.0)
	var y := size.y * 0.38
	var x0 := (size.x - cell * 4.0) / 2.0 + cell / 2.0
	for i in 4:
		var start := 0.12 + i * 0.09
		var u := clampf((t - start) / 0.38, 0.0, 1.0)
		if u <= 0.0:
			continue
		var drop: float = (1.0 - float(Tween.interpolate_value(0.0, 1.0, u, 1.0, Tween.TRANS_BOUNCE, Tween.EASE_OUT))) * 260.0
		_tile(Vector2(x0 + i * cell, y - drop), cell, "PURL"[i], false, 1.0, minf(1.0, u * 3.0))
	var lu := clampf((t - 0.75) / 0.35, 0.0, 1.0)
	if lu > 0.0:
		var lit := t >= 1.05
		var pop := 1.0 + (0.12 * sin(clampf((t - 1.05) / 0.25, 0.0, 1.0) * PI) if lit else 0.0)
		var lx := (size.x - cell * 4.0) / 2.0 + cell / 2.0
		for i in 4:
			var slide := (1.0 - ease(lu, 0.3)) * (size.x * 0.6) * (1.0 if i % 2 == 0 else -1.0)
			_tile(Vector2(lx + i * cell + slide, y + cell * 1.15), cell, "WORD"[i], lit, pop, lu)
	# Purl rolls in from the left and stops under the word
	var pu := clampf((t - 0.9) / 0.6, 0.0, 1.0)
	if pu > 0.0:
		var px := lerpf(-60.0, size.x / 2.0, ease(pu, 0.35))
		var hop := absf(sin(pu * PI * 3.0)) * (1.0 - pu) * 0.8
		Look.purl(self, Vector2(px, y + cell * 2.55), 34.0, t, hop, 1.0 if pu >= 1.0 else 0.4)
	var fade := clampf((t - 1.3) / 0.3, 0.0, 1.0)
	draw_string(Look.font(), Vector2(0, y + cell * 3.5), Tr.s("Slide columns and rows. Make every row a word."),
		HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, Color(Look.INK_SOFT, fade))
	_draw_loading(y + cell * 4.3)


## The loading bar: a thread winding onto a track, a small yarn ball rolling at its tip, and the
## percentage.
func _draw_loading(y: float) -> void:
	var a := clampf(t / 0.3, 0.0, 1.0)
	var w := minf(420.0, size.x - 120.0)
	var x := (size.x - w) / 2.0
	var track := StyleBoxFlat.new()
	track.bg_color = Color(Look.PAPER_DEEP, 0.9 * a)
	track.set_corner_radius_all(12)
	draw_style_box(track, Rect2(x, y, w, 24))
	if shown > 0.0:
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(Look.TEAL, a)
		fill.set_corner_radius_all(12)
		draw_style_box(fill, Rect2(x, y, maxf(24.0, w * shown), 24))
	var tip := Vector2(x + maxf(12.0, w * shown), y + 12.0)
	var spin := 0.0 if Game.reduce_motion else t * 6.0
	draw_circle(tip, 17.0, Color(Look.HONEY_DEEP, a))
	draw_circle(tip, 14.0, Color(Look.HONEY, a))
	for k in 3: # the yarn ball turns as it rolls
		var ang := spin + k * PI / 3.0
		draw_line(tip + Vector2(cos(ang), sin(ang)) * 12.0, tip - Vector2(cos(ang), sin(ang)) * 12.0, Color(Look.HONEY_DEEP, a), 2.0, true)
	draw_string(Look.bold(), Vector2(0, y + 64.0), "%d%%" % int(round(shown * 100.0)),
		HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, Color(Look.INK_SOFT, a))
