extends SceneTree
## Real taps through the viewport (not method calls): after opening a page from the home
## screen and coming back, the home screen must still answer to the finger. Regression for
## "sometimes nothing on the screen can be tapped" (2026-12-10): the parked home screen kept
## the "ignore taps" set while it slid away. Run with a time limit, headless:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_input.gd

var main: Control
var failed := 0


func _init() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


## Real seconds: headless frames are much shorter than 1/60 s, and the slides are timed.
func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _tap(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	root.push_input(m)
	await process_frame
	var hov := root.gui_get_hovered_control()
	if OS.has_environment("PW_DEBUG"):
		print("tap %s on %s (%s) size %s current %s" % [at, hov, hov.get_path() if hov else "-", root.size, main.current])
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(e)
		await process_frame


func _check(ok: bool, what: String) -> void:
	print("%s: %s" % ["ok" if ok else "FAIL", what])
	if not ok:
		failed += 1


func _is(n: Node, cls: String) -> bool:
	return n != null and n.get_script() != null and n.get_script().get_global_name() == cls


func _centre(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func _run() -> void:
	var game = root.get_node("Game")
	game.save_enabled = false
	game.language = "en" # the shots and checks read the same on any PC
	game.set_language("en") # words and texts in English
	game.unlocked = 5
	game.reduce_motion = false
	root.size = Vector2i(720, 1280) # headless windows start at 64 x 64: the buttons would be off screen
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(30)
	main.show_home()
	await _wait(0.8)
	var home: Control = main.current
	var play: Button = home.get("play_button")
	await _tap(_centre(play))
	await _wait(0.5)
	_check(_is(main.current, "LoomScreen"), "fresh home: tapping Play opens the level")
	main.show_home()
	await _wait(0.8)
	for page in ["show_settings", "show_words", "show_missions"]:
		var before: Control = main.current
		main.call(page)
		await _wait(0.8) # the page slides in; the home screen is parked
		main.show_home()
		await _wait(0.8) # back: the parked home screen slides in again
		var h: Control = main.current
		print("  %s: same home reused=%s, play filter=%d" % [page, str(h == before), h.get("play_button").mouse_filter])
		_check(_is(h, "HomeScreen") and h.mouse_behavior_recursive != Control.MOUSE_BEHAVIOR_DISABLED, "home after %s takes taps" % page)
		await _tap(_centre(h.get("play_button")))
		await _wait(0.5)
		_check(_is(main.current, "LoomScreen"), "Play answers after %s and back" % page)
		main.show_home()
		await _wait(0.8)
	# a tap on the home screen while it slides away does nothing
	var leaving: Control = main.current
	var where := _centre(leaving.get("play_button"))
	main.show_settings()
	await process_frame
	await _tap(where)
	await _wait(0.8)
	_check(_is(main.current, "SettingsScreen"), "a tap during the slide does not start a level")
	main.show_home()
	await _wait(0.8)
	# a dialog closed with a tap lets the screen underneath take the next tap
	var hs: Control = main.current
	var d: Control = load("res://src/ui/dialog.gd").open(hs, "Test", "", [["OK", Callable(), false]])
	await _wait(0.5)
	var ok_button: Button = d.find_children("*", "Button", true, false)[0]
	await _tap(_centre(ok_button))
	await _wait(0.5)
	_check(not is_instance_valid(d), "dialog closed by a tap")
	await _tap(_centre(hs.get("play_button")))
	await _wait(0.5)
	_check(_is(main.current, "LoomScreen"), "Play answers after a dialog")
	print("Input smoke: %d failed" % failed)
	quit(1 if failed > 0 else 0)
