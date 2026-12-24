class_name WheelScreen
extends Control
## Lucky wheel page (night of 2026-11-27): eight slices, a pointer at the top, one free spin a
## day (online) and up to two more for a rewarded video the player chooses. The prize is paid the
## moment the spin starts (leaving early never loses it); the wheel then turns for ~3 s with a
## soft tick on every slice and lands on it. Draws and routes taps only; Game pays.

const SPIN_S := 3.2
const COLORS := [Color("#FFD166"), Color("#2A9D8F"), Color("#FF8FA3"), Color("#6C9FE0"),
	Color("#F4A261"), Color("#9B8BD1"), Color("#7FD8BE"), Color("#E76F51")]

var main: Node
var back: IconButton
var spin_button: Button
var video_button: Button
var dialog: Dialog
var t := 0.0
var angle := 0.0                 ## wheel rotation (radians, clockwise)
var from := 0.0
var to := 0.0
var spin_t := -1.0               ## seconds into the current spin (-1: still)
var result := -1
var last_tick := 0
var confetti: Array = []


func _ready() -> void:
	back = IconButton.make("back", "", func(): main.show_home(), "plum")
	add_child(back)
	spin_button = Button.new()
	Look.go(spin_button)
	spin_button.add_theme_font_size_override("font_size", 34)
	spin_button.pressed.connect(_spin_free)
	add_child(spin_button)
	video_button = Button.new()
	Look.gild(video_button)
	video_button.add_theme_font_size_override("font_size", 26)
	video_button.pressed.connect(_spin_video)
	add_child(video_button)
	resized.connect(_layout)
	_layout()


func _center() -> Vector2:
	return Vector2(size.x / 2.0, 200.0 + _radius() + 20.0)


func _radius() -> float:
	return minf(size.x * 0.40, 280.0)


func _layout() -> void:
	back.position = Vector2(20, 38)
	back.size = Vector2(76, 76)
	back.pivot_offset = back.size / 2.0
	var w := minf(size.x - 80.0, 520.0)
	var y := _center().y + _radius() + 50.0
	spin_button.size = Vector2(w, 92)
	spin_button.position = Vector2((size.x - w) / 2.0, y)
	video_button.size = Vector2(w, 76)
	video_button.position = Vector2((size.x - w) / 2.0, y + 108.0)
	for b in [spin_button, video_button]:
		b.pivot_offset = b.size / 2.0


func _spin_free() -> void:
	if spin_t >= 0.0:
		return
	if not Game.online:
		_note(Tr.s("Connect to spin"), Tr.s("The free spin waits for a connection."))
		return
	var i: int = Game.spin_free()
	if i >= 0:
		_start(i)


func _spin_video() -> void:
	if spin_t >= 0.0 or Game.wheel_video_left() <= 0:
		return
	if not Game.online or not Game.ads.rewarded_ready():
		_note(Tr.s("No video right now"), Tr.s("Videos need a connection. Try again in a moment."))
		return
	Game.ads.show_rewarded(func():
		var i: int = Game.spin_after_video()
		if i >= 0:
			_start(i), func():
		Game.pacing.on_full_screen_ad(Game.now_s()))


## The wheel turns or its confetti falls (main.gd slows the game down otherwise).
func lively() -> bool:
	return spin_t >= 0.0 or not confetti.is_empty()


## Turns the wheel so slice i stops under the pointer, after a few full turns.
func _start(i: int) -> void:
	result = i
	Sfx.play("slide")
	var slice := TAU / LuckyWheel.PRIZES.size()
	var land := -LuckyWheel.slice_angle(i) + randf_range(-0.3, 0.3) * slice
	from = fposmod(angle, TAU)
	to = land + TAU * 5.0
	while to < from + TAU * 4.0:
		to += TAU
	angle = from
	last_tick = int(from / slice)
	if Game.reduce_motion:
		angle = to
		_landed()
		return
	spin_t = 0.0


func _landed() -> void:
	spin_t = -1.0
	var prize: Array = LuckyWheel.PRIZES[result]
	Sfx.play("unlock")
	Game.buzz(30)
	if not Game.reduce_motion:
		var c := _center() + Vector2(0, -_radius())
		for k in 26:
			var a := randf_range(-PI, 0.0)
			confetti.append({"p": c, "v": Vector2(cos(a), sin(a)) * randf_range(200, 520), "life": randf_range(0.8, 1.4),
				"c": COLORS[k % COLORS.size()], "rot": randf() * TAU})
	var title := Tr.f("You won +%d coins!", int(prize[1]))
	if int(prize[1]) <= 0:
		title = Tr.f("You won +%d hint!", int(prize[2])) if int(prize[2]) == 1 else Tr.f("You won +%d hints!", int(prize[2]))
	_note(title, Tr.s("Come back tomorrow for a new free spin."))


func _note(title: String, text: String) -> void:
	if dialog != null:
		return
	dialog = Dialog.open(self, title, text, [[Tr.s("OK"), Callable(), false]])
	var opened := dialog
	dialog.tree_exited.connect(func():
		if dialog == opened:
			dialog = null)


func _process(delta: float) -> void:
	t += delta
	if spin_t >= 0.0:
		spin_t += delta
		var u := clampf(spin_t / SPIN_S, 0.0, 1.0)
		angle = lerpf(from, to, 1.0 - pow(1.0 - u, 3.0)) # fast, then slowing down
		var slice := TAU / LuckyWheel.PRIZES.size()
		var tick := int(angle / slice)
		if tick != last_tick:
			last_tick = tick
			Sfx.play("tap", 1.2)
		if u >= 1.0:
			_landed()
	for c in confetti:
		c["v"] += Vector2(0, 600) * delta
		c["p"] += c["v"] * delta
		c["life"] -= delta
		c["rot"] += 6.0 * delta
	confetti = confetti.filter(func(c): return c["life"] > 0.0)
	var busy := spin_t >= 0.0
	var free: bool = Game.wheel_free_ready()
	spin_button.visible = free
	spin_button.disabled = busy
	spin_button.text = Tr.s("Spin  -  free") if Game.online else Tr.s("Connect to spin")
	var left: int = Game.wheel_video_left()
	video_button.visible = not free
	video_button.disabled = busy or left <= 0
	video_button.text = Tr.f("Spin again (video)  -  %d left", left) if left > 0 else Tr.s("New free spin tomorrow")
	queue_redraw()


func _draw() -> void:
	draw_string(Look.bold(), Vector2(0, 92), Tr.s("Lucky wheel"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 50, Look.INK)
	draw_string(Look.font(), Vector2(0, 140), Tr.s("One free spin every day"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, Look.INK_SOFT)
	var c := _center()
	var r := _radius()
	Look.glow(self, c + Vector2(10, 26), (r + 18.0) * 1.25, (r + 18.0) * 1.25, Color(Look.WOOD_DARK, 0.5))
	draw_circle(c, r + 18.0, Look.PLUM_DEEP)
	for k in 24: # little lights around the rim
		var a := k * TAU / 24.0
		var on := (int(t * 6.0) + k) % 2 == 0 if spin_t >= 0.0 else k % 2 == 0
		draw_circle(c + Vector2(cos(a), sin(a)) * (r + 9.0), 4.5, Look.HONEY if on else Color(Look.HONEY, 0.35))
	var n := LuckyWheel.PRIZES.size()
	var slice := TAU / n
	for i in n:
		# slice i spans [i, i+1] * slice clockwise from the top, turned by the wheel's angle
		var a0 := -PI / 2.0 + i * slice + angle
		var pts := PackedVector2Array([c])
		for k in 13:
			var a := a0 + slice * k / 12.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, COLORS[i])
		draw_line(c, c + Vector2(cos(a0), sin(a0)) * r, Color(1, 1, 1, 0.7), 3.0, true)
		var mid := a0 + slice / 2.0
		var at := c + Vector2(cos(mid), sin(mid)) * r * 0.66
		var prize: Array = LuckyWheel.PRIZES[i]
		draw_set_transform(at, mid + PI / 2.0, Vector2.ONE)
		if int(prize[1]) > 0:
			Look.coin(self, Vector2(0, -22), 14)
			draw_string(Look.bold(), Vector2(-50, 16), str(prize[1]), HORIZONTAL_ALIGNMENT_CENTER, 100, 30, Color.WHITE)
		else:
			Look.icon(self, "bulb", Vector2(0, -20), 30.0, Color.WHITE)
			draw_string(Look.bold(), Vector2(-50, 18), "x%d" % int(prize[2]), HORIZONTAL_ALIGNMENT_CENTER, 100, 28, Color.WHITE)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# light across the face, then the 3D rim, hub and pointer over the flat slices
	Look.glow(self, c + Vector2(-r * 0.28, -r * 0.32), r * 0.95, r * 0.95, Color(1, 1, 1, 0.2))
	var rim3d := Look.sprite(self, "wheel_rim", c, (r + 20.0) * 2.0)
	if rim3d:
		for k in 24:
			var la := k * TAU / 24.0
			if ((int(t * 6.0) + k) % 2 == 0) if spin_t >= 0.0 else (k % 2 == 0):
				Look.glow(self, c + Vector2(cos(la), sin(la)) * (r + 20.0) * 0.927, 11, 11, Color(1.0, 0.93, 0.6, 0.95))
	if not Look.sprite(self, "wheel_hub", c, 104.0):
		draw_circle(c, 46.0, Color.WHITE)
		draw_circle(c, 38.0, Look.HONEY)
		Look.star(self, c, 22.0, Color.WHITE)
	# the pointer at the top
	var tip := c + Vector2(0, -r + 18.0)
	if not Look.sprite(self, "wheel_pointer", tip + Vector2(0, -34), 52.0):
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-26, -52), tip + Vector2(26, -52)]), Look.BADGE)
		draw_circle(tip + Vector2(0, -50), 14.0, Look.BADGE)
		draw_circle(tip + Vector2(0, -50), 6.0, Color.WHITE)
	for p in confetti:
		draw_set_transform(p["p"], p["rot"], Vector2.ONE)
		draw_rect(Rect2(-7, -4, 14, 8), Color(p["c"], clampf(p["life"] * 2.0, 0.0, 1.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
