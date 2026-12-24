extends Control
## Root: one screen at a time over a shared animated backdrop. Screens ask `main` to go
## somewhere; they never build each other. Every change of screen cross-fades (the new screen
## rises a little as it appears), and every Button in the game gets the same tactile press:
## it sinks on touch and springs back with a small overshoot.

const FADE_OUT := 0.14
const FADE_IN := 0.24
const SLIDE := 0.34              ## a page sliding in or out

var current: Control
var prepared: Control            ## the home screen being built behind the splash (see prepare_home)
var parked: Control              ## the home screen kept (hidden) while a page is open, reused on back
var backdrop: Control
var _cap: ColorRect               ## fills the top safe margin for screens that ask (see _paint_cap)
var t := 0.0
var _wait := 0.0                 ## seconds before the backdrop is drawn again

## Frame pacing (2026-12-24, phones only): 60 images a second while the player touches the screen or
## something moves, 30 when the screen only breathes: half the work and battery for the same look.
## Also spares 90 / 120 Hz phones the images nobody asked for.
const FPS_AWAKE := 60
const FPS_CALM := 30
const AWAKE_S := 2.5
static var pace := OS.has_feature("mobile")
var awake := AWAKE_S


func _ready() -> void:
	theme = Look.make_theme()
	# The language chosen in Settings, else the phone's (Tr). The layout stays left to right in
	# every language: on an Arabic phone Godot mirrored every container and the tool bar ended up
	# off screen (2026-11-24); Arabic text is still shaped and read right to left.
	Game.set_language(Game.language) # also the puzzle words (a first launch has no save yet)
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	backdrop = Control.new()
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.draw.connect(func(): Look.backdrop(backdrop, backdrop.size, t))
	add_child(backdrop)
	_cap = ColorRect.new()
	_cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cap.visible = false
	add_child(_cap)
	get_tree().node_added.connect(_on_node_added)
	Game.pending_collected.connect(_on_pending_collected)
	show_splash()


func _process(delta: float) -> void:
	t += delta
	Look.parallax = Look.parallax.lerp(Look.parallax_target, minf(1.0, delta * 8.0))
	Look.parallax_target = Vector2.ZERO # the level screen asks again every frame while it wants one
	# the backdrop drifts slowly: 30 times a second is enough, except while it follows a dragged column
	_wait -= delta
	backdrop.visible = not _home_covers()
	if backdrop.visible and (_wait <= 0.0 or Look.parallax.length_squared() > 0.01):
		_wait = Look.CALM_S
		backdrop.queue_redraw()
	_paint_cap()
	if pace:
		_pace(delta)


## The home map is opaque: at rest it hides the whole backdrop, unless the phone keeps a strip
## free at the bottom (gesture bar), where the backdrop shows.
func _home_covers() -> bool:
	if not (current is HomeScreen) or not is_instance_valid(current):
		return false
	var inset := safe_insets()
	return inset.y <= 0.0 and current.modulate.a >= 1.0 and current.position.is_equal_approx(Vector2(0, inset.x))


func _pace(delta: float) -> void:
	awake = maxf(0.0, awake - delta)
	if current != null and is_instance_valid(current) and current.has_method("lively") and current.call("lively"):
		awake = maxf(awake, 0.3)
	var fps := FPS_AWAKE if awake > 0.0 else FPS_CALM
	if Engine.max_fps != fps:
		Engine.max_fps = fps


func _input(_event: InputEvent) -> void:
	awake = AWAKE_S


## The strip beside the camera, above the safe area: a screen whose top is a picture (the sky of
## the home map) continues it there with `safe_top_color()`; otherwise the backdrop shows.
func _paint_cap() -> void:
	var top := safe_insets().x
	var on := top > 0.0 and current != null and is_instance_valid(current) and current.has_method("safe_top_color")
	_cap.visible = on
	if not on:
		return
	_cap.position = Vector2.ZERO
	_cap.size = Vector2(size.x, top + 1.0)
	_cap.color = current.call("safe_top_color")
	_cap.modulate.a = current.modulate.a # fades in with its screen


## Coins earned offline have arrived: a short toast over any screen.
func _on_pending_collected(amount: int) -> void:
	Sfx.play("coin")
	var layer := CanvasLayer.new()
	layer.layer = 80
	var label := Label.new()
	label.text = Tr.f("+%d coins collected", amount)
	label.add_theme_font_override("font", Look.bold())
	label.add_theme_font_size_override("font_size", 40)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Look.PLUM)
	label.add_theme_constant_override("outline_size", 12)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = 150
	label.offset_bottom = 220
	layer.add_child(label)
	add_child(layer)
	var tw := label.create_tween()
	tw.tween_property(label, "offset_top", 110.0, 1.6)
	tw.parallel().tween_property(label, "modulate:a", 0.0, 1.6).set_delay(0.8)
	tw.tween_callback(layer.queue_free)


# ---------------------------------------------------------------- button feel

func _on_node_added(node: Node) -> void:
	if node is Button and not node.has_meta("juice"):
		node.set_meta("juice", true)
		node.button_down.connect(_press.bind(node))
		node.button_up.connect(_release.bind(node))
		node.mouse_entered.connect(_hover.bind(node, true))
		node.mouse_exited.connect(_hover.bind(node, false))


func _press(b: Button) -> void:
	if b.disabled:
		return
	Game.buzz(6)
	_scale_to(b, Vector2(0.94, 0.94), 0.07, Tween.TRANS_QUAD)


func _release(b: Button) -> void:
	_scale_to(b, Vector2.ONE, 0.28, Tween.TRANS_BACK)


func _hover(b: Button, on: bool) -> void:
	if b.disabled or b.is_pressed() or DisplayServer.is_touchscreen_available():
		return
	_scale_to(b, Vector2(1.03, 1.03) if on else Vector2.ONE, 0.15, Tween.TRANS_SINE)


func _scale_to(b: Button, to: Vector2, seconds: float, trans: Tween.TransitionType) -> void:
	if not is_instance_valid(b) or not b.is_inside_tree():
		return
	b.pivot_offset = b.size / 2.0
	if Game.reduce_motion:
		b.scale = Vector2.ONE
		return
	var tw := b.create_tween()
	tw.tween_property(b, "scale", to, seconds).set_trans(trans).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- screens

## Test hook: [top, bottom] margins in screen units; a negative x means "ask the device".
static var safe_override := Vector2(-1, -1)


## The margins a phone needs at the top (notch, punch-hole camera) and the bottom (gesture bar),
## in this root's units. Zero on a desktop and whenever the window already sits inside the safe area.
func safe_insets() -> Vector2:
	if safe_override.x >= 0.0:
		return safe_override
	if not OS.has_feature("mobile"):
		return Vector2.ZERO
	var win := Vector2(DisplayServer.window_get_size())
	var safe := DisplayServer.get_display_safe_area()
	if win.y <= 1.0 or safe.size.y <= 0:
		return Vector2.ZERO
	var k := size.y / win.y
	return Vector2(clampf(safe.position.y, 0.0, win.y * 0.08), clampf(win.y - safe.end.y, 0.0, win.y * 0.08)) * k


## Keeps a screen inside the safe area; the shared backdrop still fills the whole window.
func _fit(screen: Control) -> void:
	var inset := safe_insets()
	screen.offset_top = inset.x
	screen.offset_bottom = -inset.y
	screen.clip_contents = inset != Vector2.ZERO # nothing of the screen shows in the margins


func _swap(screen: Control) -> void:
	var old := current
	current = screen
	awake = AWAKE_S
	Telemetry.event("screen_view", {"screen_name": String(screen.get_script().get_global_name())})
	Music.play("level" if screen is LoomScreen else "home")
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fit(screen)
	# a screen coming back (the parked home screen) had its taps switched off when it left
	screen.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	if screen.get_parent() == null:
		add_child(screen)
	else:
		move_child(screen, -1) # prepared behind the splash: bring it to the front
	var dir := _slide_dir(old, screen)
	if old != null:
		# no tap reaches the old screen while it leaves. One switch for the whole screen, undone
		# in one place when it comes back: setting every child to "ignore" (as before 2026-12-10)
		# was never undone, so the home screen reused after a page took no taps at all.
		old.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
		if Game.reduce_motion:
			old.queue_free()
		elif dir != 0:
			_slide(old, screen, dir)
			return
		else:
			var out := old.create_tween()
			out.tween_property(old, "modulate:a", 0.0, FADE_OUT)
			out.tween_callback(old.queue_free)
	if Game.reduce_motion:
		return
	screen.modulate.a = 0.0
	var tw := screen.create_tween().set_parallel(true)
	tw.tween_property(screen, "modulate:a", 1.0, FADE_IN).set_delay(FADE_OUT * 0.5)
	var rest := screen.position.y # the safe-area margin, when the phone has one
	screen.position.y = rest + 36.0
	tw.tween_property(screen, "position:y", rest, FADE_IN + 0.1).set_delay(FADE_OUT * 0.5) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Pages open from the home screen like in a native app (owner, 2026-11-26): they slide in from
## the right and leave to the right on back. 1 = forward, -1 = back, 0 = the usual cross-fade
## (splash, puzzles).
func _slide_dir(old: Control, screen: Control) -> int:
	var page := func(c: Control) -> bool:
		return c is ArchiveScreen or c is TapestryScreen or c is WordsScreen or c is StyleScreen or c is SettingsScreen or c is MissionsScreen or c is WheelScreen
	if old is HomeScreen and page.call(screen):
		return 1
	if screen is HomeScreen and old != null and page.call(old):
		return -1
	return 0


func _slide(old: Control, screen: Control, dir: int) -> void:
	var w := size.x
	var page: Control = screen if dir > 0 else old
	var under: Control = old if dir > 0 else screen
	move_child(page, -1) # the page always slides over the home screen
	# pages are see-through over the shared backdrop: give the moving one its own copy
	var sheet := Control.new()
	sheet.show_behind_parent = true
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.draw.connect(func(): Look.backdrop(sheet, sheet.size, t))
	page.add_child(sheet)
	page.move_child(sheet, 0)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if dir > 0:
		page.position.x = w
		tw.tween_property(page, "position:x", 0.0, SLIDE)
		tw.tween_property(under, "position:x", -w * 0.25, SLIDE)
		tw.tween_property(under, "modulate", Color(0.75, 0.75, 0.8), SLIDE)
	else:
		under.position.x = -w * 0.25
		under.modulate = Color(0.75, 0.75, 0.8)
		tw.tween_property(page, "position:x", w, SLIDE)
		tw.tween_property(under, "position:x", 0.0, SLIDE)
		tw.tween_property(under, "modulate", Color.WHITE, SLIDE)
	tw.chain().tween_callback(func():
		if is_instance_valid(old) and old is HomeScreen and dir > 0:
			_park(old) # its map stays recorded: going back is instant
		elif is_instance_valid(old):
			old.queue_free()
		if is_instance_valid(sheet) and dir > 0:
			sheet.queue_free())


func show_splash() -> void:
	var s := SplashScreen.new()
	s.main = self
	_swap(s)


## Builds the home screen (the map) behind the splash, invisible, so its scenery is recorded
## while the splash plays; the splash shows the progress and opens it when it is ready.
func prepare_home() -> Control:
	if prepared == null:
		prepared = HomeScreen.new()
		prepared.main = self
		prepared.preparing = true
		prepared.modulate.a = 0.0
		prepared.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_fit(prepared)
		add_child(prepared)
		move_child(prepared, current.get_index() if current != null else 1)
	return prepared


## Keeps the home screen hidden and idle while a page is open.
func _park(home: Control) -> void:
	if is_instance_valid(parked) and parked != home:
		parked.queue_free()
	parked = home
	home.visible = false
	home.process_mode = Node.PROCESS_MODE_DISABLED
	home.position.x = 0.0
	home.modulate = Color.WHITE


func show_home() -> void:
	var s: Control = prepared
	prepared = null
	if s == null and is_instance_valid(parked):
		s = parked
		parked = null
		s.visible = true
		s.process_mode = Node.PROCESS_MODE_INHERIT
		s.refresh()
	elif s == null:
		s = HomeScreen.new()
		s.main = self
	else:
		s.modulate.a = 1.0
		s.reveal()
	_swap(s)


## The map is the home screen since 2026-11-26.
func show_levels() -> void:
	show_home()


func play_level(n: int) -> void:
	var s := LoomScreen.new()
	s.main = self
	s.level_number = n
	_swap(s)


## A closed star gate was tapped (map, Play, Next level): the home screen explains how to open it.
func offer_gate(chapter: int) -> void:
	if not (current is HomeScreen):
		show_home()
	current.offer_gate.call_deferred(chapter)


func play_rush() -> void:
	var s := RushScreen.new()
	s.main = self
	_swap(s)


func play_daily() -> void:
	var s := LoomScreen.new()
	s.main = self
	s.daily = true
	_swap(s)


func play_archive(day: int) -> void:
	var s := LoomScreen.new()
	s.main = self
	s.daily = true
	s.archive_day = day
	_swap(s)


func show_archive() -> void:
	var s := ArchiveScreen.new()
	s.main = self
	_swap(s)


func show_tapestry() -> void:
	var s := TapestryScreen.new()
	s.main = self
	_swap(s)


func show_words() -> void:
	var s := WordsScreen.new()
	s.main = self
	_swap(s)


func show_wheel() -> void:
	var s := WheelScreen.new()
	s.main = self
	_swap(s)


func show_missions() -> void:
	var s := MissionsScreen.new()
	s.main = self
	_swap(s)


func show_settings() -> void:
	var s := SettingsScreen.new()
	s.main = self
	_swap(s)


## A new language was picked in Settings: the parked home screen keeps the captions it was built
## with, so it is dropped (a fresh one is built on the way back), and Settings is rebuilt.
## From the first-launch card (back_to_settings false): a fresh home screen instead.
func language_changed(back_to_settings := true) -> void:
	if is_instance_valid(parked):
		parked.queue_free()
	parked = null
	if back_to_settings:
		show_settings()
	else:
		show_home()


func show_style() -> void:
	var s := StyleScreen.new()
	s.main = self
	_swap(s)


## Android back: a past puzzle goes back to the calendar, other screens to the home screen,
## the home screen leaves the game.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if current is SplashScreen:
			return
		if not (current is RushScreen) and _close_dialog(current): # Rush cards have no "just close"
			return # an open card closes first: Back never leaves the game from under it
		if current is LoomScreen and current.archive_day >= 0:
			show_archive()
		elif current is HomeScreen:
			get_tree().quit()
		else:
			show_home()


## Closes the open Dialog of a screen, if any (its buttons' actions do not run).
func _close_dialog(screen: Node) -> bool:
	if screen == null:
		return false
	for d in screen.find_children("*", "Dialog", true, false):
		if not d.closing:
			d.close()
			return true
	return false
