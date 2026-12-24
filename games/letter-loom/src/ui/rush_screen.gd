class_name RushScreen
extends LoomScreen
## Word Rush: small boards against the clock (rules in Rush). Reuses the puzzle screen for the
## board, drags and feedback; only the clock, the score and what follows a solved board differ.
## No hints, no stars, no full-screen ad during a run; when time is up, one rewarded video (the
## player's choice) adds Rush.EXTRA_SECONDS to the same run.

var run_seed := 0
var index := 0                   ## boards solved in this run
var score := 0
var multiplier := 1
var left := Rush.SECONDS
var running := false
var gap := 0.0                   ## short pause on a solved board before the next one
var last_second := 99
var extended := false            ## the extra time of this run was offered already


func _ready() -> void:
	run_seed = int(Time.get_unix_time_from_system()) % 1000000
	super()
	hint_button.visible = false
	_ask(Tr.s("Word Rush"), Tr.f("Solve as many boards as you can in %d seconds. Each one adds %d seconds. Solve several in a row with the fewest moves: your points multiply!", [
		int(Rush.SECONDS), int(Rush.BONUS_SECONDS)]), Tr.s("Start"))


func _wants_banner() -> bool:
	return true


func _make_start() -> void:
	start_state = Rush.board(run_seed, index, Game.words)


func _introduce() -> void:
	pass # twists belong to the campaign


func _ask(title: String, text: String, go: String) -> void:
	dialog = Dialog.open(self, title, text, [[go, func(): _paced(_start_run), false], [Tr.s("Home"), func(): _paced(func(): main.show_home()), true]])
	var opened := dialog
	dialog.tree_exited.connect(func():
		if dialog == opened:
			dialog = null)


## After a finished run: a paced interstitial first when one is due, then what the player chose.
func _paced(go: Callable) -> void:
	if ad_due:
		ad_due = false
		Game.pacing.on_full_screen_ad(Game.now_s())
		Game.ads.show_interstitial(go)
	else:
		go.call()


func _start_run() -> void:
	run_seed += 1
	index = 0
	score = 0
	multiplier = 1
	left = Rush.SECONDS
	last_second = 99
	extended = false
	gap = 0.0
	running = true
	_next_board()


func _next_board() -> void:
	_make_start()
	restart()
	_layout()


func _gui_input(event: InputEvent) -> void:
	if running and gap <= 0.0:
		super(event)


## A solved board: points, time, and the next one after a blink. Never the campaign's win.
func _win() -> void:
	_cancel_drag()
	multiplier = Rush.next_multiplier(multiplier, moves, par)
	var won_points := Rush.points(multiplier, state.rows)
	score += won_points
	index += 1
	left = Rush.time_after(left)
	gap = 0.45
	floaters.append({"text": "+%d" % won_points, "p": _board_rect().get_center(), "t": 0.0, "col": Look.HONEY_DEEP})
	if multiplier > 1:
		combo_text = "x%d" % multiplier
		combo_t = 0.8
	for r in state.rows:
		_row_sparks(r, 5)
	Game.meet_words(state)
	Sfx.play("combo" if multiplier > 1 else "word")
	Game.buzz(20)
	undo_button.disabled = true


func _undo() -> void:
	if running and gap <= 0.0:
		super()


func restart() -> void:
	if is_inside_tree() and state != null and not running:
		return # the restart button does nothing before and after a run
	super()


func _process(delta: float) -> void:
	super(delta)
	if not running:
		return
	var d := minf(delta, 0.1) # back from the background: no big jump
	if gap > 0.0:
		gap -= d
		if gap <= 0.0:
			_next_board()
		return # the clock waits during the blink
	left -= d
	var s := ceili(left)
	if s < last_second:
		last_second = s
		if s <= 5 and s > 0:
			Sfx.play("tap")
	if left <= 0.0:
		_finish()


func _finish() -> void:
	running = false
	left = 0.0
	_cancel_drag()
	if not extended and index > 0 and Game.online and Game.ads.rewarded_ready():
		extended = true
		_offer_time()
		return
	_report()


## Time is up: 30 more seconds for a video, or the result. The clock starts again only once the
## ad is closed (the reward itself arrives while it still covers the game).
func _offer_time() -> void:
	Sfx.play("unlock")
	dialog = Dialog.open(self, Tr.s("Time's up!"), Tr.f("Keep your score and play %d more seconds?", int(Rush.EXTRA_SECONDS)), [
		[Tr.f("+%d s (video)", int(Rush.EXTRA_SECONDS)), _watch_for_time, false],
		[Tr.s("Not now"), _report, true]])
	var opened := dialog
	dialog.tree_exited.connect(func():
		if dialog == opened:
			dialog = null)


func _watch_for_time() -> void:
	var got := [false]
	Game.ads.show_rewarded(func(): got[0] = true, func():
		Game.pacing.on_full_screen_ad(Game.now_s())
		if not is_inside_tree():
			return
		if got[0]:
			left = Rush.EXTRA_SECONDS
			last_second = 99
			running = true
		else:
			_report())


func _report() -> void:
	var best_before: int = Game.rush_best
	var coins := Game.record_rush(index, score)
	ad_due = Game.pacing.on_rush(Game.now_s())
	Telemetry.event("rush_complete", {"boards": index, "score": score, "coins": coins})
	var text := Tr.f("%d points, %d board.", [score, index]) if index == 1 else Tr.f("%d points, %d boards.", [score, index])
	text += ("  " + Tr.f("+%d coins.", coins)) if coins > 0 else ""
	text += "  " + Tr.f("Best: %d.", Game.rush_best)
	var record := score > best_before and score > 0
	Sfx.play("win" if record else "unlock")
	_ask(Tr.s("New record!") if record else Tr.s("Time's up!"), text, Tr.s("Play again"))


func _guide_delay() -> float:
	return -1.0


func _title() -> String:
	return Tr.s("Word Rush")


func _sub() -> String:
	return Tr.f("%d points", score) + ("   x%d" % multiplier if multiplier > 1 else "")


func _draw() -> void:
	super()
	var r := Rect2(40, 146, size.x - 80, 18)
	Look.bar(self, r, left / Rush.SECONDS, Look.TEAL if left > 15.0 else Color("#E4572E"), Look.PAPER_DEEP)
	draw_string(Look.bold(), Vector2(size.x - 172.0 - _coins_w(), 70), Tr.f("%d s", ceili(left)), HORIZONTAL_ALIGNMENT_RIGHT, 130, 34,
		Look.INK if left > 15.0 else Color("#B83A16"))
