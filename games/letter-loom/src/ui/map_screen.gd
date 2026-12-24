class_name MapScreen
extends Control
## The campaign as a journey (replaces the level grid, 2026-11-25; a living landscape since
## 2026-11-26, the owner found the sewing-table map empty). One continuous road (2026-11-26: no
## page buttons, it just scrolls on): level 1 at the bottom, the thread golden up to the current
## level, Purl waiting on the next one. Every chapter of 10 levels is a landscape with its banner,
## every 60 levels one day of travel (sunrise to night in the sky band, "Day N" for the level in
## the middle of the screen). The road runs to the end of the day the player is in. The scenery and
## its life are drawn by MapWorld. The map scrolls itself (drag + fling, a short glide up to the
## level to play when it opens, a "back to level N" pill when far from it): a Control inside a
## ScrollContainer takes every press on phones. Draws and routes taps only; only what is on screen
## is drawn.

const PER_PAGE := 60             ## levels in one day of travel
const STEP := 150.0              ## vertical distance between two levels
const MARGIN_TOP := 240.0
const MARGIN_BOTTOM := 260.0
const NODE_R := 44.0
const DRAG_START := 14.0
static var CHAPTER_NAMES := {"garden": Tr.k("Flower Gardens"), "forest": Tr.k("Whisper Woods"), "lake": Tr.k("Willow Lake"),
	"village": Tr.k("Thimble Village"), "farm": Tr.k("Windmill Farm"), "coast": Tr.k("Sunny Shore")}

var main: Node
var page := 0                    ## the day under the middle of the screen (header)
var scroll := 0.0                ## content height at the bottom of the screen (0 = under level 1)
var velocity := 0.0
var pressing := false
var dragging := false
var press_at := Vector2.ZERO
var press_scroll := 0.0
var last_y := 0.0
var t := 0.0
var shake := {}                  ## level -> seconds left (locked level tapped)
var world: MapWorld              ## the landscape, its sky and its life
var needs_focus := true          ## scroll to the level to play once the screen knows its height
var glide_to := -1.0             ## scroll target of a glide (-1: none)
var jump: Button                 ## "back to level N" when the road is far from it
var back: Button
var star_total := 0              ## total stars, read once per frame (star gates)
var gates: Array = []            ## closed gates met while drawing, drawn over the nodes
var draw_wait := 0.0             ## seconds before a still map is drawn again
var drawn_scroll := -1.0         ## scroll of the last drawing (a moving map is drawn every frame)
var draw_us := 0                 ## time of the last _draw in microseconds (benchmark)
var embedded := false            ## inside the home screen: it owns the HUD and the bottom bar
var bottom_pad := 0.0            ## the road can scroll this far below level 1 (room for the bar)
var tap_bottom := 0.0            ## taps this close to the bottom belong to the bar, not the map


static func page_of(level: int) -> int:
	return maxi(0, (level - 1) / PER_PAGE)


func _ready() -> void:
	world = MapWorld.new(self)
	world.make_layers()
	if embedded:
		world.sky_h = 196.0
		bottom_pad = 280.0
		tap_bottom = 290.0
	jump = Button.new()
	Look.soften(jump)
	jump.add_theme_font_size_override("font_size", 22)
	jump.visible = false
	jump.pressed.connect(func():
		Sfx.play("slide")
		glide_to = _focus_target())
	add_child(jump)
	if not embedded:
		back = Button.new()
		back.text = Tr.s("Home")
		Look.soften(back)
		back.pressed.connect(func():
			Sfx.play("tap")
			main.show_home())
		add_child(back)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	jump.size = Vector2(250, 58)
	jump.position = Vector2((size.x - 250.0) / 2.0, world.sky_h + 14.0)
	jump.pivot_offset = jump.size / 2.0
	if back != null:
		back.position = Vector2(24, size.y - 118)
		back.size = Vector2(size.x - 48, 92)


## The road reaches the end of the day the player is in.
func last_level() -> int:
	return (page_of(Game.unlocked) + 1) * PER_PAGE


## Rebuilds the scenery and glides to the level to play (after a win moved it on).
func reset_to_current() -> void:
	world.reset()
	needs_focus = true
	velocity = 0.0


func _focus_target() -> float:
	return clampf(_level_yb(Game.unlocked) - size.y * 0.45, _min_scroll(), _max_scroll())


## The level to play a little below the middle of the screen, reached by a short glide.
func _focus() -> void:
	var target := _focus_target()
	needs_focus = false
	if Game.reduce_motion:
		scroll = target
		return
	# travel there: start a few levels back and glide up the road
	scroll = maxf(_min_scroll(), target - STEP * 4.0)
	glide_to = target
	world.last_scroll = scroll


func _content_h() -> float:
	return MARGIN_BOTTOM + (last_level() - 1) * STEP + MARGIN_TOP


func _max_scroll() -> float:
	return maxf(0.0, _content_h() - size.y)


func _min_scroll() -> float:
	return -bottom_pad


## Content height of a level (from under level 1).
func _level_yb(level: int) -> float:
	return MARGIN_BOTTOM + (level - 1) * STEP


## Where a level stands on screen.
func _node_pos(level: int) -> Vector2:
	var y := size.y - (_level_yb(level) - scroll)
	var amp := minf(size.x * 0.30, 220.0)
	var p := page_of(level)
	var x := size.x / 2.0 + sin((level - p * PER_PAGE) * 0.82 + p * 1.3) * amp
	return Vector2(x, y)


## Levels on screen (with a margin).
func _on_screen(margin := 200.0) -> Vector2i:
	var lo := floori((scroll - margin - MARGIN_BOTTOM) / STEP) + 1
	var hi := ceili((scroll + size.y + margin - MARGIN_BOTTOM) / STEP) + 1
	return Vector2i(maxi(1, lo), mini(last_level(), hi))


# ---------------------------------------------------------------- input: drag, fling, tap

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			pressing = true
			glide_to = -1.0
			dragging = false
			press_at = event.position
			press_scroll = scroll
			last_y = event.position.y
			velocity = 0.0
		else:
			if pressing and not dragging:
				_tap(event.position)
			pressing = false
			dragging = false
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		scroll = clampf(scroll + (120.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -120.0), _min_scroll(), _max_scroll())
	elif event is InputEventMouseMotion and pressing:
		if not dragging and absf(event.position.y - press_at.y) > DRAG_START:
			dragging = true
		if dragging:
			var dy: float = event.position.y - last_y
			scroll = clampf(scroll + dy, _min_scroll(), _max_scroll())
			velocity = dy / maxf(get_process_delta_time(), 0.001)
			last_y = event.position.y


## The system took the finger away (call, notification shade, an ad): no half-finished drag.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		pressing = false
		dragging = false
	elif what == NOTIFICATION_APPLICATION_RESUMED and world != null:
		world.plate_dirty = true # the phone may have dropped the picture of the scenery


func _tap(p: Vector2) -> void:
	if p.y < world.sky_h or p.y > size.y - tap_bottom:
		return # under the sky band or the home bar: nodes there are hidden
	var range_ := _on_screen(0.0)
	for level in range(range_.x, range_.y + 1):
		if _node_pos(level).distance_to(p) <= NODE_R + 10.0:
			if level <= Game.unlocked and not _chapter_open(StarGates.chapter_of(level)):
				Sfx.play("tap") # reached but behind a star gate: how to open it
				main.offer_gate(StarGates.chapter_of(level))
			elif level <= Game.unlocked:
				Sfx.play("tap")
				Game.buzz(8)
				main.play_level(level)
			else:
				shake[level] = 0.35
				Sfx.play("nope")
			return


func _process(delta: float) -> void:
	t += delta
	if size.y > 200.0 and world.stale():
		world.reset() # first frame with a real size, a resize, or the road grew by a day
	if needs_focus and size.y > 200.0:
		_focus()
	if glide_to >= 0.0:
		scroll = lerpf(scroll, glide_to, 1.0 - pow(0.08, delta))
		if absf(scroll - glide_to) < 1.0:
			scroll = glide_to
			glide_to = -1.0
	if not pressing and absf(velocity) > 5.0:
		scroll = clampf(scroll + velocity * delta, _min_scroll(), _max_scroll())
		velocity *= pow(0.04, delta) # fling slows down smoothly
		if scroll <= _min_scroll() or scroll >= _max_scroll():
			velocity = 0.0
	for k in shake.keys():
		shake[k] -= delta
		if shake[k] <= 0.0:
			shake.erase(k)
	var mid_level := clampi(roundi((scroll + size.y * 0.5 - MARGIN_BOTTOM) / STEP) + 1, 1, last_level())
	page = page_of(mid_level)
	# far from the level to play: a pill to glide back to it
	var cur_y := _node_pos(Game.unlocked).y
	var far := cur_y < world.sky_h - 40.0 or cur_y > size.y - tap_bottom + 40.0
	if far != jump.visible:
		jump.visible = far
	if far:
		jump.text = Tr.f("Level %d", Game.unlocked) + ("   v" if cur_y > size.y / 2.0 else "   ^")
	world.update(delta)
	world.place_chunks()
	draw_wait -= delta
	if draw_wait <= 0.0 or scroll != drawn_scroll or not shake.is_empty(): # still map: clouds and water drift slowly
		drawn_scroll = scroll
		draw_wait = Look.CALM_S
		queue_redraw()


# ---------------------------------------------------------------- drawing

func _visible(y: float, margin := 120.0) -> bool:
	return y > -margin and y < size.y + margin


func _chapter_open(chapter: int) -> bool:
	return StarGates.is_open(chapter, star_total, Game.gates_opened, Game.unlocked)


func _draw() -> void:
	var t0 := Time.get_ticks_usec()
	star_total = Game.total_stars()
	# the still scenery is in the recorded chunks behind this screen (MapWorld)
	world.draw_ground_live()
	world.draw_props_live()
	world.draw_sky_life()
	world.draw_tint()
	world.draw_lights()
	_draw_thread()
	var range_ := _on_screen(120.0)
	for level in range(range_.x, range_.y + 1):
		var p := _node_pos(level)
		if (level - 1) % 10 == 0:
			_draw_chapter(level, p)
		_draw_node(level, p)
	for g in gates: # over the first level of a closed chapter
		_draw_gate(g[0], g[1])
	gates.clear()
	# Purl waits on the next level to play
	var at := _node_pos(Game.unlocked)
	if _visible(at.y):
		var hop := 0.0 if Game.reduce_motion else absf(sin(t * 3.0)) * 0.35
		Look.purl(self, at + Vector2(0, -NODE_R - 44.0), 30.0, t, hop, 0.8, 0.0)
	world.draw_clouds()
	_draw_header()
	draw_us = Time.get_ticks_usec() - t0


func _draw_thread() -> void:
	var done := Game.unlocked
	var range_ := _on_screen(200.0)
	var line := PackedVector2Array()
	var lit := true
	for level in range(range_.x, mini(range_.y, last_level() - 1) + 1):
		var a := _node_pos(level)
		var b := _node_pos(level + 1)
		var seg_lit := level < done
		if seg_lit != lit and line.size() > 0:
			_flush_thread(line, lit)
			line = PackedVector2Array()
		lit = seg_lit
		# a gentle curve between two levels, like a thread laid on the table
		var mid := (a + b) / 2.0 + Vector2((b.y - a.y) * 0.12, 0)
		for k in 9:
			if k == 0 and line.size() > 0:
				continue
			var u := k / 8.0
			line.append(a.lerp(mid, u).lerp(mid.lerp(b, u), u))
	_flush_thread(line, lit)


func _flush_thread(line: PackedVector2Array, lit: bool) -> void:
	if line.size() < 2:
		return
	var shadow := PackedVector2Array()
	for q in line:
		shadow.append(q + Vector2(0, 4))
	draw_polyline(shadow, Color(Look.WOOD_DARK, 0.18), 12.0, true)
	draw_polyline(line, Look.HONEY_DEEP if lit else Color(Look.WOOD, 0.45), 10.0, true)
	draw_polyline(line, Look.HONEY if lit else Color(Look.PAPER_DEEP, 0.9), 5.0, true)
	if not lit: # running stitches on the thread still to sew
		for k in range(0, line.size() - 1, 2):
			draw_line(line[k], line[k + 1], Color(Look.WOOD, 0.55), 3.0, true)


func _draw_node(level: int, p: Vector2) -> void:
	var stars := Game.stars_for(level)
	var open := level <= Game.unlocked and _chapter_open(StarGates.chapter_of(level))
	var current := level == Game.unlocked and open
	if shake.has(level) and not Game.reduce_motion:
		p.x += sin(shake[level] * 60.0) * 8.0
	var r := NODE_R
	if current and not Game.reduce_motion:
		r += 3.0 * sin(t * 4.0)
		Look.disc(self, p, r + 14.0 + 4.0 * sin(t * 4.0), Color(Look.TEAL, 0.18))
	Look.disc(self, p + Vector2(0, 6), r, Color(Look.WOOD_DARK, 0.25))
	var face := Look.TEAL if current else (Look.HONEY if stars > 0 else (Look.TILE if open else Look.PAPER_DEEP))
	var edge := Look.TEAL_DEEP if current else (Look.HONEY_DEEP if stars > 0 else (Look.PAPER_DEEP.darkened(0.18) if open else Look.PAPER_DEEP.darkened(0.08)))
	if not Look.sprite(self, "node", p - Vector2(0, 2), r * 2.0 + 4.0, Look.tint(face)):
		# drawn look: an ink ring, the darker lip, the face, and a crisp highlight
		var ink_line := Look.ink_of(edge)
		Look.disc(self, p, r + 3.0, ink_line)
		Look.disc(self, p, r, edge)
		Look.disc(self, p - Vector2(0, 5), r - 1.0, ink_line)
		Look.disc(self, p - Vector2(0, 5), r - 3.5, face)
		Look.gloss(self, p - Vector2(0, 5), r - 3.5, 0.55)
	var ink := Color.WHITE if current else (Look.INK if open else Color(Look.INK_SOFT, 0.55))
	var fs := 30 if level < 1000 else (24 if level < 10000 else 18)
	draw_string(Look.bold(), p + Vector2(-r, fs * 0.3 - 4.0), str(level), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, ink)
	if not open:
		draw_arc(p + Vector2(0, r + 4), 7.0, PI, TAU, 10, Color(Look.INK_SOFT, 0.6), 3.0, true) # a small padlock
		draw_rect(Rect2(p + Vector2(-9, r + 3), Vector2(18, 13)), Color(Look.INK_SOFT, 0.6))
	for s in 3:
		var at := p + Vector2((s - 1) * 22.0, r + 18.0 - (6.0 if s == 1 else 0.0))
		if open and stars > 0:
			Look.star(self, at, 11.0, Look.HONEY_DEEP if s < stars else Color(Look.INK, 0.15))
	var theme := PuzzleGen.theme_name(level)
	if theme != "" and open:
		var tag := Rect2(p + Vector2(-58, -r - 40), Vector2(116, 30))
		var b := Look.card(Look.TEAL, 15, 3, 3.0)
		draw_style_box(b, tag)
		draw_string(Look.font(), tag.position + Vector2(0, 22), theme, HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 18, Color.WHITE)


## A cloth banner at the start of every chapter of 10 levels.
func _draw_chapter(level: int, p: Vector2) -> void:
	var chapter := (level - 1) / 10 + 1
	var left := p.x > size.x / 2.0
	var w := 230.0
	var at := Vector2(p.x - w - 70.0 if left else p.x + 70.0, p.y - 20.0)
	at.x = clampf(at.x, 12.0, size.x - w - 12.0)
	var r := Rect2(at, Vector2(w, 66))
	var b := Look.card(Color("#FFF8EC"), 14, 3, 4.0)
	if Look.ART_3D:
		b.border_color = Look.WOOD
		b.set_border_width_all(3)
	draw_style_box(b, r)
	draw_string(Look.bold(), r.position + Vector2(0, 29), Tr.f("Chapter %d", chapter), HORIZONTAL_ALIGNMENT_CENTER, w, 24, Look.INK)
	var land := Tr.s(CHAPTER_NAMES[MapWorld.biome_c(chapter - 1)])
	if _chapter_open(chapter - 1):
		draw_string(Look.font(), r.position + Vector2(0, 52), land, HORIZONTAL_ALIGNMENT_CENTER, w, 19, Look.TEAL_DEEP)
	else:
		# a star gate: the stars it asks for, and a rope with a padlock across the road
		var label := "%d / %d" % [mini(star_total, StarGates.need(chapter - 1)), StarGates.need(chapter - 1)]
		var lw := Look.bold().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var sx := r.position.x + (w - lw - 26.0) / 2.0
		Look.star(self, Vector2(sx + 9.0, r.position.y + 46.0), 10.0, Look.HONEY_DEEP)
		draw_string(Look.bold(), Vector2(sx + 24.0, r.position.y + 53.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Look.HONEY_DEEP)
		gates.append([level, p])
	# little stitches along the banner edge
	for k in 9:
		var x := r.position.x + 14.0 + k * (w - 28.0) / 8.0
		draw_line(Vector2(x, r.end.y - 6), Vector2(x + 8, r.end.y - 6), Color(Look.WOOD, 0.7), 2.0, true)


## A closed star gate across the first level of its chapter: two posts, a red rope over the
## level, and a padlock that swings a little.
func _draw_gate(level: int, p: Vector2) -> void:
	var below := _node_pos(level - 1) if level > 1 else p + Vector2(0, STEP)
	var at := p + Vector2(0, 16)     # across the chapter's first level, clear of the theme tags
	var dir := (p - below).normalized()
	var side := Vector2(-dir.y, dir.x)
	var a := at - side * 46.0
	var b := at + side * 46.0
	for post in [a, b]:
		draw_rect(Rect2(post + Vector2(-5, -26), Vector2(10, 32)), Look.WOOD_DARK)
		Look.disc(self, post + Vector2(0, -27), 7.0, Look.HONEY_DEEP)
	var sag := at + Vector2(0, -6)
	var rope := PackedVector2Array()
	for k in 11:
		var u := k / 10.0
		rope.append(a.lerp(sag, u).lerp(sag.lerp(b, u), u) + Vector2(0, -14))
	draw_polyline(rope, Color("#C0392B"), 6.0, true)
	var swing := 0.0 if Game.reduce_motion else sin(t * 2.2) * 0.18
	var lock := at + Vector2(0, -2)
	draw_set_transform(lock, swing, Vector2.ONE)
	draw_arc(Vector2(0, -2), 9.0, PI, TAU, 12, Look.INK, 4.0, true)
	draw_rect(Rect2(-12, -2, 24, 20), Look.HONEY)
	draw_rect(Rect2(-12, -2, 24, 20), Look.HONEY_DEEP, false, 2.0)
	Look.disc(self, Vector2(0, 7), 3.0, Look.INK)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The sky band: the time of day, the day of travel under the middle of the screen, its levels.
func _draw_header() -> void:
	world.draw_sky()
	var shade := Color(0, 0, 0, 0.35)
	var y0 := 80.0 if embedded else 0.0      # the home HUD row sits above the day title
	var big := 40 if embedded else 44
	draw_string(Look.bold(), Vector2(2, 65 + y0), Tr.f("Day %d", page + 1), HORIZONTAL_ALIGNMENT_CENTER, size.x, big, shade)
	draw_string(Look.bold(), Vector2(0, 62 + y0), Tr.f("Day %d", page + 1), HORIZONTAL_ALIGNMENT_CENTER, size.x, big, Color.WHITE)
	var sub := Tr.f("Levels %d - %d", [page * PER_PAGE + 1, (page + 1) * PER_PAGE])
	draw_string(Look.font(), Vector2(1, 97 + y0), sub, HORIZONTAL_ALIGNMENT_CENTER, size.x, 21, shade)
	draw_string(Look.font(), Vector2(0, 95 + y0), sub, HORIZONTAL_ALIGNMENT_CENTER, size.x, 21, Color(1, 1, 1, 0.92))
	if embedded:
		return
	var foot := StyleBoxFlat.new()
	foot.bg_color = Color(Look.PAPER, 0.9)
	draw_style_box(foot, Rect2(0, size.y - 136, size.x, 136))
