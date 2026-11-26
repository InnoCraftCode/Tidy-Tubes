class_name LoomScreen
extends Control
## One puzzle. Draws and forwards drags only: every decision comes from LoomState / LoomSolver.
## A column follows the finger and snaps to whole tiles on release; a row turns honey-gold
## the moment it reads a word. One move = one column released on a new position.

const SNAP := 0.12               ## seconds for a released column to settle

var main: Node
var level_number := 1
var daily := false
var archive_day := -1            ## a past daily puzzle (daily = true), -1 = today's
var board_theme := ""                  ## themed campaign board ("Animals"...), "" = none

var start_state: LoomState
var state: LoomState
var lit: Array[bool] = []
var par := 0
var moves := 0
var hints := 0
var day := 0

var drag_col := -1
var drag_from := 0.0             ## finger y at press
var drag_px := 0.0               ## how far the dragged column is pulled (down = positive)
var drag_steps := 0              ## whole tiles passed, for the slide tick
var settle := {}                 ## column -> [pixels left, seconds left]
var locked := {}                 ## column -> true (placed by a hint)
var pop := {}                    ## row -> seconds since it lit up (the wave runs across its tiles)
var combo_text := ""             ## "Double!" when one move lights several rows
var combo_t := 0.0
var shake_t := 0.0               ## board shake (combo, win), never with calm animations
var mood := ""                   ## Purl's face: "", "oh", "wink"
var mood_t := 0.0
var floaters: Array = []         ## rising texts: {text, p, t, col}
var flyers: Array = []           ## coins flying to the wallet: {from, t, delay}
var shown_coins := -1.0          ## the wallet counter rolls towards Game.coins
var stars_shown := 0             ## stars of the win card that already landed (one sound each)
var offline_card_due := false    ## the "you're offline" card shows once the win card is up
var won := false
var win_t := 0.0
var earned := 0
var paid := 0                    ## coins this win paid
var doubled := false
var ad_due := false              ## AdPacing allowed an interstitial at this break
var stitched := 0                ## stitches this win added to the tapestry
var history: Array = []          ## undo stack of LoomState (player moves since the last hint)
var share_lines: Array = []      ## per move: {"lit": Array[bool], "hint": bool}, for the daily share
var t := 0.0

## Teaching by showing: on the first levels the column to slide is outlined, with arrows in the
## direction to go (level 1: every move; levels 2-3: after 4 s without action; up to level 10:
## after 10 s). Never on the daily puzzle.
var idle_t := 0.0
var guide: Array = []            ## [column, steps down] or empty
var hop_t := 0.0                 ## Purl hops while > 0
var particles: Array = []
var message := ""
var message_t := 0.0

var board: Control
var overlay: Control
var tools: HBoxContainer
var hint_button: IconButton
var undo_button: IconButton
var home_button: IconButton
var win_panel: VBoxContainer
var dialog: Dialog


func _ready() -> void:
	if daily:
		day = archive_day if archive_day >= 0 else Game.today()
		start_state = PuzzleGen.daily(day, Game.words)
	else:
		start_state = PuzzleGen.level(level_number, Game.words)
		board_theme = PuzzleGen.theme_name(level_number)
	board = Control.new()
	board.clip_contents = true
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.draw.connect(_draw_board)
	add_child(board)
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)
	tools = HBoxContainer.new()
	tools.add_theme_constant_override("separation", 12)
	add_child(tools)
	home_button = IconButton.make("home", "", _back, "plum")
	add_child(home_button)
	tools.alignment = BoxContainer.ALIGNMENT_CENTER
	tools.add_theme_constant_override("separation", 28)
	undo_button = _tool("undo", _undo, "plum")
	hint_button = _tool("bulb", _hint, "gold")
	_tool("restart", restart, "plum")
	resized.connect(_layout)
	restart()
	_layout()
	if AdPacing.banner_allowed(level_number, daily):
		Game.ads.banner_changed.connect(_layout)
		Game.want_banner(self)
		tree_exiting.connect(func():
			Game.ads.banner_changed.disconnect(_layout)
			Game.release_banner(self))


## Out of the puzzle: past puzzles go back to the calendar, the rest to the home screen.
func _back() -> void:
	if archive_day >= 0:
		main.show_archive()
	else:
		main.show_home()


## A round icon tool under the board (undo, hint, restart).
func _tool(kind: String, action: Callable, skin: String) -> IconButton:
	var b := IconButton.make(kind, "", action, skin)
	b.custom_minimum_size = Vector2(112, 112)
	tools.add_child(b)
	return b


func restart() -> void:
	state = start_state
	par = LoomSolver.par(state, Game.words)
	moves = 0
	hints = 0
	drag_col = -1
	settle.clear()
	locked.clear()
	pop.clear()
	particles.clear()
	won = false
	win_t = 0.0
	doubled = false
	history.clear()
	share_lines.clear()
	if win_panel != null:
		win_panel.queue_free()
		win_panel = null
	tools.visible = true
	lit = state.lit_rows(Game.words)
	_acted()
	_refresh_tools()


func _refresh_tools() -> void:
	hint_button.badge = str(Game.hints) if Game.hints > 0 else "+"
	hint_button.queue_redraw()
	undo_button.disabled = history.is_empty() or won


func _say(text: String, seconds: float) -> void:
	message = text
	message_t = seconds


# ---------------------------------------------------------------- layout

## The banner's height in this screen's units (0 without one): everything sits above it.
func _banner() -> float:
	return Look.banner_units(self)


func _bottom() -> float:
	return size.y - _banner()


## How far the board has made room for the win card (0 = playing, 1 = card fully shown).
func _win_u() -> float:
	if not won:
		return 0.0
	return 1.0 if Game.reduce_motion else ease(clampf(win_t / 0.4, 0.0, 1.0), 0.4)


func _cell() -> float:
	var room := _bottom() - 180.0 - 150.0 - 90.0 # header, tool bar, help line
	var play := minf(minf((size.x - 64.0) / state.cols, room / state.rows), 132.0)
	# After a win the board shrinks just enough for the win card to sit under it, so every
	# word stays readable on short screens.
	var fit := minf(play, (_bottom() - 190.0 - _win_card_h() - 60.0) / state.rows)
	return floorf(lerpf(play, maxf(fit, 56.0), _win_u()))


func _board_rect() -> Rect2:
	var cell := _cell()
	var w := cell * state.cols
	var h := cell * state.rows
	# Centred in the space between the header and the tool bar, a little above the middle.
	var top := maxf(200.0, 180.0 + (_bottom() - 180.0 - 150.0 - h) * 0.32)
	top = lerpf(top, minf(top, 190.0), _win_u())
	var jolt := 0.0
	if shake_t > 0.0 and not Game.reduce_motion:
		jolt = sin(shake_t * 80.0) * 9.0 * (shake_t / 0.3)
	return Rect2(floorf((size.x - w) / 2.0 + jolt), floorf(top), w, h)


func _layout() -> void:
	if board == null or state == null:
		return
	var b := _board_rect()
	board.position = b.position
	board.size = b.size
	tools.position = Vector2(24, _bottom() - 140)
	tools.size = Vector2(size.x - 48, 112)
	home_button.position = Vector2(18, 22)
	home_button.size = Vector2(76, 76)
	home_button.pivot_offset = home_button.size / 2.0
	if win_panel != null:
		_place_win_panel()


# ---------------------------------------------------------------- input

func _gui_input(event: InputEvent) -> void:
	if won:
		# After the win, a tap on a word shows what it means.
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed \
				and dialog == null and _board_rect().has_point(event.position):
			var r := clampi(int((event.position.y - _board_rect().position.y) / _cell()), 0, state.rows - 1)
			_define(state.row_text(r))
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var b := _board_rect()
			if b.grow(8).has_point(event.position):
				var c := clampi(int((event.position.x - b.position.x) / _cell()), 0, state.cols - 1)
				if locked.has(c):
					_say("This column is already in place", 1.6)
					Sfx.play("nope")
					mood = "oh"
					mood_t = 0.8
					return
				drag_col = c
				drag_from = event.position.y
				drag_px = 0.0
				drag_steps = 0
				for k in state.tied(c):
					settle.erase(k)
				_acted()
		elif drag_col >= 0:
			_release()
	elif event is InputEventMouseMotion and drag_col >= 0:
		drag_px = event.position.y - drag_from
		var steps := roundi(drag_px / _cell())
		if steps != drag_steps: # a soft tick each time a tile passes
			drag_steps = steps
			Sfx.play("slide")
			Game.buzz(4)


func _release() -> void:
	var c := drag_col
	var steps := roundi(drag_px / _cell())
	for k in state.tied(c):
		settle[k] = [drag_px - steps * _cell(), SNAP]
	drag_col = -1
	drag_px = 0.0
	_acted()
	if posmod(steps, state.rows) != 0:
		moves += 1
		history.append(state)
		_apply(state.shifted(c, steps))
		share_lines.append({"lit": lit.duplicate(), "hint": false})
		_refresh_tools()


## Any drag, hint or restart: the idle clock restarts and the guide goes away.
func _acted() -> void:
	idle_t = 0.0
	guide = []


## Every change of the board goes through here: lit rows, pops, sounds, the win.
func _apply(next: LoomState) -> void:
	var before := lit
	state = next
	lit = state.lit_rows(Game.words)
	var found := 0
	for r in state.rows:
		if lit[r] and not before[r]:
			pop[r] = 0.0
			found += 1
			Sfx.word(r)
			_row_sparks(r, 9)
			# A word nobody planned for this board: a bonus, paid the first time it is ever found.
			var word := state.row_text(r)
			if not state.solved.has(word) and Game.add_bonus_word(word):
				_say("Bonus word: %s   +%d coins" % [word, Economy.BONUS_WORD_COINS], 2.4)
				var at := _row_centre(r)
				floaters.append({"text": "+%d" % Economy.BONUS_WORD_COINS, "p": at, "t": 0.0, "col": Look.HONEY_DEEP})
				for i in Economy.BONUS_WORD_COINS:
					flyers.append({"from": at, "t": 0.0, "delay": 0.25 + i * 0.12, "value": 1})
				mood = "wink"
				mood_t = 1.4
	if found > 0:
		hop_t = 0.45
		Game.buzz(12)
	if found >= 2 and not state.is_won(Game.words):
		combo_text = ["", "", "Double!", "Triple!", "Amazing!", "Incredible!"][mini(found, 5)]
		combo_t = 1.1
		shake_t = 0.22
		Sfx.play("combo")
		Game.buzz(25)
	if state.is_won(Game.words):
		_win()


# ---------------------------------------------------------------- hints

func _hint() -> void:
	if won or drag_col >= 0 or dialog != null:
		return
	if Game.hints > 0:
		Game.hints -= 1
		Game.save()
		_use_hint()
		return
	var options := []
	if Game.ads.rewarded_ready():
		options.append(["Watch a video", _hint_by_video, false])
	options.append(["%d coins" % Economy.HINT_PRICE, _hint_by_coins, not options.is_empty()])
	options.append(["Not now", _offer_closed, true])
	dialog = Dialog.open(self, "Out of hints", "Purl can put one column in its place.", options)
	var opened := dialog
	dialog.tree_exited.connect(func():
		if dialog == opened:
			dialog = null)


## An offer card dismissed: a paced interstitial may show (owner's choice of 2026-11-25).
func _offer_closed() -> void:
	if Game.pacing.on_popup_closed(Game.now_s()) and Game.ads.interstitial_ready():
		Game.pacing.on_full_screen_ad(Game.now_s())
		Game.ads.show_interstitial(func(): pass)


func _hint_by_video() -> void:
	Game.ads.show_rewarded(_use_hint, func(): Game.pacing.on_full_screen_ad(Game.now_s()))


func _hint_by_coins() -> void:
	if Game.spend(Economy.HINT_PRICE):
		_use_hint()
	else:
		_say("Not enough coins yet", 2.0)
		Sfx.play("nope")


func _use_hint() -> void:
	var h := LoomSolver.hint(state, Game.words)
	if h.is_empty() or won:
		return
	hints += 1
	history.clear() # a hint pins columns: no undo across it
	for k in state.tied(h[0]):
		locked[k] = true
		settle[k] = [-float(_signed(h[1])) * _cell(), SNAP * 2.0] # the column visibly travels to its place
	_acted()
	_apply(state.shifted(h[0], h[1]))
	share_lines.append({"lit": lit.duplicate(), "hint": true})
	for k in state.tied(h[0]):
		_column_sparks(k)
	_refresh_tools()


## Back one move. The move still counts (stars stay honest); undo itself is free.
func _undo() -> void:
	if won or history.is_empty() or drag_col >= 0:
		return
	state = history.pop_back()
	lit = state.lit_rows(Game.words)
	settle.clear()
	_acted()
	_say("Back one step (moves still count)", 1.6)
	mood = "oh"
	mood_t = 0.8
	_refresh_tools()


func _define(word: String) -> void:
	var text := Game.definition(word)
	if text == "":
		text = "A word from the game's dictionary (no definition yet)."
	Sfx.play("tap")
	dialog = Dialog.open(self, word, text, [["Close", Callable(), true]])
	var opened := dialog
	dialog.tree_exited.connect(func():
		if dialog == opened:
			dialog = null)


## Steps down as the shortest way: more than half a turn down is shown as going up.
func _signed(steps_down: int) -> int:
	return steps_down if steps_down * 2 <= state.rows else steps_down - state.rows


func _guide_delay() -> float:
	if daily or won:
		return -1.0
	if level_number == 1:
		return 0.6
	if level_number <= 3:
		return 4.0
	return 10.0 if level_number <= 10 else -1.0


# ---------------------------------------------------------------- win

func _win() -> void:
	won = true
	win_t = 0.0
	earned = Scoring.stars(moves, hints, par)
	tools.visible = false
	guide = []
	var stitches_before := Game.stitches()
	if daily:
		paid = Game.record_daily(day, moves + hints * Scoring.HINT_COST, earned)
		ad_due = Game.pacing.on_daily(Game.now_s()) and Game.ads.interstitial_ready() # as Knotlight
	else:
		paid = Game.record_win(level_number, earned)
		ad_due = Game.pacing.on_win(level_number, Game.now_s()) and Game.ads.interstitial_ready()
	stitched = Game.stitches() - stitches_before
	# daily missions
	Game.note_mission("win")
	if earned >= 3:
		Game.note_mission("three_stars")
	if hints == 0:
		Game.note_mission("no_hint")
	if daily and archive_day < 0:
		Game.note_mission("daily")
	offline_card_due = Game.note_level_won()
	stars_shown = 0
	shake_t = 0.3
	# the coins of the win fly from the card to the wallet once the stars have landed
	var n := clampi(paid / 4, 1, 8) if paid > 0 and Game.online else 0
	for i in n:
		var value := paid / n + (1 if i < paid % n else 0)
		flyers.append({"from": Vector2.ZERO, "card": true, "t": 0.0, "delay": 1.0 + i * 0.08, "value": value})
	Sfx.play("win")
	Game.buzz(40)
	if daily or level_number >= 2:
		Reminders.ask_permission() # a natural break, never at start-up
	if not Game.reduce_motion:
		var b := _board_rect()
		for i in 46:
			var a := randf_range(-PI * 0.85, -PI * 0.15)
			particles.append({"p": Vector2(randf_range(b.position.x, b.end.x), b.position.y + 20.0),
				"v": Vector2(cos(a), sin(a)) * randf_range(260, 620), "life": randf_range(0.9, 1.6),
				"rot": randf() * TAU, "spin": randf_range(-8, 8),
				"c": [Look.HONEY, Look.TEAL, Look.HONEY_DEEP, Look.WOOD][i % 4]})


func _show_win_panel() -> void:
	win_panel = VBoxContainer.new()
	win_panel.add_theme_constant_override("separation", 12)
	add_child(win_panel)
	if daily:
		var share := _win_button("Copy my result", false)
		share.pressed.connect(func():
			DisplayServer.clipboard_set(Scoring.share_text(day, moves + hints * Scoring.HINT_COST, par, earned, share_lines))
			share.text = "Copied!")
	else:
		var next := _win_button("Next level", false)
		next.add_theme_font_size_override("font_size", 36)
		Look.go(next)
		next.pressed.connect(func(): _leave(func():
			if Game.level_open(level_number + 1):
				main.play_level(level_number + 1)
			else: # the next chapter is behind a star gate
				main.offer_gate(StarGates.chapter_of(level_number + 1))))
	if paid > 0 and Game.ads.rewarded_ready():
		var double := _win_button("Double the coins (video)", true)
		double.pressed.connect(func():
			double.disabled = true
			Game.ads.show_rewarded(_grant_double, func(): Game.pacing.on_full_screen_ad(Game.now_s())))
	if not daily and Game.tapestry_to_claim():
		var weave := _win_button("Tapestry finished! Collect", false)
		Look.gild(weave)
		weave.pressed.connect(func(): _leave(func(): main.show_tapestry()))
	var home := _win_button("Past puzzles" if archive_day >= 0 else "Home", true)
	home.pressed.connect(func(): _leave(_back))
	_place_win_panel()
	if offline_card_due:
		offline_card_due = false
		_offline_card.call_deferred()


## Option 2: after every 10 levels won offline, one friendly card. Never blocks.
func _offline_card() -> void:
	if dialog != null or not is_inside_tree():
		return
	var text := "Connect to the internet to collect your %d waiting coins and your rewards. You can keep playing offline." % Game.pending_coins
	dialog = Dialog.open(self, "You're offline", text, [["OK", Callable(), false]])
	var opened := dialog
	dialog.tree_exited.connect(func():
		if dialog == opened:
			dialog = null)


func _win_button(text: String, soft: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 84)
	if soft:
		Look.soften(b)
	win_panel.add_child(b)
	return b


func _grant_double() -> void:
	if doubled:
		return # rewards are granted once
	doubled = true
	Game.coins += paid
	Game.save()
	for i in clampi(paid / 4, 1, 8):
		flyers.append({"from": Vector2.ZERO, "card": true, "t": 0.0, "delay": 0.1 + i * 0.08,
			"value": paid / clampi(paid / 4, 1, 8) + (1 if i < paid % clampi(paid / 4, 1, 8) else 0)})
	paid *= 2
	Sfx.play("coin")


## Leaving the win card: a paced interstitial first when one is due, then the next screen.
func _leave(go: Callable) -> void:
	Sfx.play("tap")
	if ad_due:
		ad_due = false
		Game.pacing.on_full_screen_ad(Game.now_s())
		Game.ads.show_interstitial(go)
	else:
		go.call()


func _win_card_h() -> float:
	return 226.0 + (win_panel.get_child_count() if win_panel != null else 3) * 96.0


func _win_card() -> Rect2:
	var b := _board_rect()
	var h := _win_card_h()
	return Rect2(40, minf(b.end.y + 34.0, _bottom() - h - 24.0), size.x - 80, h)


func _place_win_panel() -> void:
	var card := _win_card()
	win_panel.position = card.position + Vector2(28, 212)
	win_panel.size = Vector2(card.size.x - 56, card.size.y - 226)


# ---------------------------------------------------------------- effects

func _row_centre(r: int) -> Vector2:
	var b := _board_rect()
	return Vector2(b.get_center().x, b.position.y + (r + 0.5) * _cell())


func _spark(at: Vector2, v: Vector2, col: Color, life: float) -> void:
	particles.append({"p": at, "v": v, "life": life, "max": life, "rot": randf() * TAU, "spin": randf_range(-6, 6),
		"c": col, "kind": "spark", "g": 120.0, "drag": 2.5, "r": randf_range(6.0, 11.0)})


func _row_sparks(r: int, n: int) -> void:
	if Game.reduce_motion:
		return
	var b := _board_rect()
	var y := b.position.y + (r + 0.5) * _cell()
	for i in n:
		var a := randf_range(-PI, 0.0)
		_spark(Vector2(randf_range(b.position.x, b.end.x), y + randf_range(-20, 20)), Vector2(cos(a), sin(a)) * randf_range(80, 220),
			[Look.HONEY, Color.WHITE, Look.HONEY_DEEP][i % 3], randf_range(0.45, 0.8))


func _column_sparks(c: int) -> void:
	if Game.reduce_motion:
		return
	var b := _board_rect()
	var x := b.position.x + (c + 0.5) * _cell()
	for i in 8:
		var a := randf_range(0.0, TAU)
		_spark(Vector2(x + randf_range(-20, 20), randf_range(b.position.y, b.end.y)), Vector2(cos(a), sin(a)) * randf_range(60, 160),
			[Look.TEAL, Color.WHITE, Look.HONEY][i % 3], randf_range(0.4, 0.7))


func _star_pos(i: int) -> Vector2:
	var card := _win_card()
	return Vector2(card.get_center().x + (i - 1) * 76.0, card.position.y + 106)


func _star_sparks(i: int) -> void:
	if Game.reduce_motion:
		return
	for k in 12:
		var a := k * TAU / 12.0
		_spark(_star_pos(i), Vector2(cos(a), sin(a)) * randf_range(140, 260), [Look.HONEY, Look.HONEY_DEEP, Color.WHITE][k % 3], 0.6)


func _wallet() -> Vector2:
	return Vector2(size.x - 144, 57)


# ---------------------------------------------------------------- per frame

func _process(delta: float) -> void:
	t += delta
	idle_t += delta
	hop_t = maxf(0.0, hop_t - delta)
	message_t = maxf(0.0, message_t - delta)
	for c in settle.keys():
		settle[c][1] -= delta
		if settle[c][1] <= 0.0:
			settle.erase(c)
	for r in pop.keys():
		pop[r] += delta
		if pop[r] > 0.9:
			pop.erase(r)
	combo_t = maxf(0.0, combo_t - delta)
	shake_t = maxf(0.0, shake_t - delta)
	mood_t = maxf(0.0, mood_t - delta)
	if mood_t <= 0.0:
		mood = ""
	if shown_coins < 0.0:
		shown_coins = float(Game.coins)
	for f in floaters:
		f["t"] += delta
	floaters = floaters.filter(func(f): return f["t"] < 1.2)
	var landed := 0
	for f in flyers:
		f["t"] += delta
		if f["t"] - f["delay"] >= 0.55 and not f.get("done", false):
			f["done"] = true
			landed += 1
	if landed > 0:
		Sfx.play("coin", 1.0 + randf() * 0.1)
	flyers = flyers.filter(func(f): return not f.get("done", false))
	# The wallet counts up only for coins that have arrived.
	var in_flight := 0
	for f in flyers:
		in_flight += int(f["value"])
	shown_coins = move_toward(shown_coins, float(Game.coins - in_flight), maxf(20.0, absf(Game.coins - shown_coins) * 4.0) * delta)
	if shake_t > 0.0:
		_layout()
	var delay := _guide_delay()
	if guide.is_empty() and delay >= 0.0 and idle_t >= delay and drag_col < 0 and dialog == null:
		guide = LoomSolver.hint(state, Game.words)
	if won:
		var before := win_t
		win_t += delta
		# each earned star lands with its own note and a burst of sparkles
		for i in earned:
			var lands := 0.45 + i * 0.15
			if before < lands and win_t >= lands:
				Sfx.play("star", 1.0 + i * 0.12)
				_star_sparks(i)
		if before < 0.5 and win_t >= 0.5 and win_panel == null:
			_show_win_panel()
		if before < 0.6:
			_layout() # the board is making room for the card
	for p in particles:
		p["v"] += Vector2(0, p.get("g", 900.0)) * delta
		p["v"] *= 1.0 - p.get("drag", 0.0) * delta
		p["p"] += p["v"] * delta
		p["life"] -= delta
		p["rot"] += p["spin"] * delta
	particles = particles.filter(func(p): return p["life"] > 0.0)
	queue_redraw()
	board.queue_redraw()
	overlay.queue_redraw()


## Pixels the column is away from its resting place right now (drag or settling).
func _column_px(c: int) -> float:
	if drag_col >= 0 and state.group[c] == state.group[drag_col]:
		return drag_px
	if settle.has(c):
		if Game.reduce_motion:
			return 0.0
		var left: float = settle[c][1] / (SNAP * (2.0 if locked.has(c) else 1.0))
		return settle[c][0] * ease(clampf(left, 0.0, 1.0), 2.0)
	return 0.0


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	var title := "Level %d" % level_number
	if daily:
		title = "Daily puzzle" if archive_day < 0 else "Daily  -  %s" % ArchiveScreen.date_label(day)
	elif board_theme != "":
		title = "Level %d  -  %s" % [level_number, board_theme]
	Look.headline(self, Vector2(100, 76), title, size.x - 300, 40 if title.length() < 16 else 32, Color.WHITE, Look.PLUM, 8, HORIZONTAL_ALIGNMENT_LEFT)
	# moves and par in a pill under the title
	var sub := "Moves %d  /  Par %d" % [moves + hints * Scoring.HINT_COST, par]
	var sub_w := Look.font().get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 36.0
	Look.pill(self, Rect2(100, 96, sub_w, 40))
	draw_string(Look.font(), Vector2(118, 124), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	# coins pill at the top right
	Look.pill(self, Rect2(size.x - 176, 28, 158, 58))
	var spin := absf(cos(t * 2.2)) if not Game.reduce_motion else 1.0
	draw_set_transform(_wallet(), 0.0, Vector2(maxf(0.25, spin), 1.0))
	Look.coin(self, Vector2.ZERO, 17)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_string(Look.bold(), Vector2(size.x - 120, 69), str(int(round(shown_coins if shown_coins >= 0.0 else Game.coins))),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
	var b := _board_rect()
	# The loom: a wooden frame with a bar above and below the letters.
	var frame := StyleBoxFlat.new()
	frame.bg_color = Look.PAPER_DEEP
	frame.set_corner_radius_all(26)
	frame.shadow_color = Color(Look.WOOD_DARK, 0.25)
	frame.shadow_size = 10
	frame.shadow_offset = Vector2(0, 6)
	draw_style_box(frame, b.grow(16))
	for y in [b.position.y - 16.0, b.end.y]:
		var bar := StyleBoxFlat.new()
		bar.bg_color = Look.WOOD
		bar.border_color = Look.WOOD_DARK
		bar.border_width_bottom = 5
		bar.set_corner_radius_all(8)
		draw_style_box(bar, Rect2(b.position.x - 28, y, b.size.x + 56, 16))
	if won:
		return
	var help := "%d of %d rows are words" % [lit.count(true), state.rows]
	if message_t > 0.0:
		help = message
	elif not guide.is_empty():
		var s := _signed(guide[1])
		help = "Slide this column %s" % ("down" if s > 0 else "up")
	elif moves == 0 and hints == 0:
		help = "Two columns are tied: they slide together." if state.has_ties() else "Slide a column up or down."
		if board_theme != "":
			help = "Theme: %s. Every word is about it." % board_theme.to_lower()
	draw_string(Look.font(), Vector2(0, b.end.y + 70), help, HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, Look.INK_SOFT)


func _draw_board() -> void:
	var cell := _cell()
	if cell < 8.0:
		return # not laid out yet
	if drag_col < 0:
		for r in state.rows: # a warm glow behind every row that reads a word
			if lit[r]:
				var halo := StyleBoxFlat.new()
				halo.bg_color = Color(Look.HONEY, 0.22 + (0.18 * sin(pop[r] / 0.9 * PI) if pop.has(r) else 0.0))
				halo.set_corner_radius_all(int(cell * 0.22))
				board.draw_style_box(halo, Rect2(0, r * cell, board.size.x, cell).grow(-1))
	for c in state.cols:
		var px := _column_px(c)
		var whole := floori(px / cell)
		var rest := px - whole * cell
		var held := drag_col >= 0 and state.group[c] == state.group[drag_col]
		var moving := held or settle.has(c)
		for k in range(-1, state.rows + 1):
			var r := posmod(k - whole, state.rows)
			var glow := lit[r] and (not moving or won) and k >= 0 and k < state.rows
			var rect := Rect2(c * cell, k * cell + rest, cell, cell).grow(-5)
			if glow and pop.has(r) and not Game.reduce_motion:
				# the wave: each tile of the new word jumps a moment after its left neighbour
				var u := clampf((pop[r] - c * 0.06) / 0.3, 0.0, 1.0)
				var bump := sin(u * PI)
				rect = rect.grow(6.0 * bump)
				rect.position.y -= 8.0 * bump
			if held:
				rect = rect.grow(2.0)
			if held: # a lifted column casts a soft shadow
				var lift := StyleBoxFlat.new()
				lift.bg_color = Color(Look.WOOD_DARK, 0.22)
				lift.set_corner_radius_all(int(cell * 0.2))
				board.draw_style_box(lift, Rect2(rect.position + Vector2(0, 8), rect.size))
			board.draw_style_box(Look.tile_box(glow), rect)
			var size_px := int(cell * (0.68 if Game.large_letters else 0.56))
			board.draw_string(Look.bold(), rect.position + Vector2(0, rect.size.y * 0.5 + size_px * 0.34),
				state.letter(r, c), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, size_px, Look.tile_ink(glow))
		if locked.has(c):
			board.draw_circle(Vector2(c * cell + cell - 16, 16), 7, Look.TEAL)


## Above the board: the guide, Purl, confetti and the win card.
func _draw_overlay() -> void:
	var b := _board_rect()
	var cell := _cell()
	if not guide.is_empty() and not won and drag_col < 0:
		var dir := 1.0 if _signed(guide[1]) > 0 else -1.0
		for c in state.tied(guide[0]):
			_draw_guide_column(Rect2(b.position.x + c * cell, b.position.y, cell, b.size.y), dir, cell)
	# Tied columns: a teal cord over the top bar joins them, with a knot above each.
	for g in state.groups():
		var members: Array[int] = []
		for c in state.cols:
			if state.group[c] == g:
				members.append(c)
		if members.size() < 2:
			continue
		var y := b.position.y - 34.0
		var first := b.position.x + (members[0] + 0.5) * cell
		var last := b.position.x + (members[members.size() - 1] + 0.5) * cell
		overlay.draw_line(Vector2(first, y), Vector2(last, y), Look.TEAL_DEEP, 6.0, true)
		for c in members:
			var x := b.position.x + (c + 0.5) * cell
			overlay.draw_line(Vector2(x, y), Vector2(x, b.position.y - 8.0), Look.TEAL_DEEP, 6.0, true)
			overlay.draw_circle(Vector2(x, y), 11.0, Look.TEAL_DEEP)
			overlay.draw_circle(Vector2(x, y), 7.0, Look.TEAL)
	# Purl sits on the top bar, looks at the dragged column and hops when a word appears.
	var hop := 0.0 if Game.reduce_motion else sin(clampf(hop_t / 0.45, 0.0, 1.0) * PI)
	if won and not Game.reduce_motion:
		hop = absf(sin(win_t * 6.0)) * clampf(1.0 - win_t / 2.5, 0.0, 1.0)
	var look := 0.0
	if drag_col >= 0:
		look = clampf((b.position.x + (drag_col + 0.5) * cell - (b.end.x - 30.0)) / 200.0, -1.0, 1.0)
	Look.purl(overlay, Vector2(b.end.x - 30.0, b.position.y - 44.0), 27.0, t, hop, 1.0 if won or hop_t > 0.0 else 0.0, look, mood)
	for p in particles:
		var alpha := clampf(p["life"] * 2.0, 0.0, 1.0)
		if p.get("kind", "") == "spark":
			var k: float = p["life"] / p["max"]
			Look.spark(overlay, p["p"], p["r"] * (0.4 + 0.6 * sin(k * PI)), Color(p["c"], alpha), p["rot"])
			continue
		overlay.draw_set_transform(p["p"], p["rot"], Vector2.ONE)
		overlay.draw_rect(Rect2(-7, -4, 14, 8), Color(p["c"], alpha))
	overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for f in floaters: # "+2" rising from a bonus word
		var u: float = f["t"] / 1.2
		var at: Vector2 = f["p"] - Vector2(0, 90.0 * ease(u, 0.4))
		var grow := 1.0 + 0.35 * sin(clampf(u * 4.0, 0.0, 1.0) * PI)
		overlay.draw_set_transform(at, 0.0, Vector2(grow, grow))
		overlay.draw_string(Look.bold(), Vector2(-60, 14), f["text"], HORIZONTAL_ALIGNMENT_CENTER, 120, 44, Color(Look.INK, 1.0 - u))
		overlay.draw_string(Look.bold(), Vector2(-62, 11), f["text"], HORIZONTAL_ALIGNMENT_CENTER, 120, 44, Color(f["col"], 1.0 - u))
	overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for f in flyers: # coins arcing up to the wallet
		var u := clampf((f["t"] - f["delay"]) / 0.55, 0.0, 1.0)
		if u <= 0.0:
			continue
		var from: Vector2 = _star_pos(1) + Vector2(0, 50) if f.get("card", false) else f["from"]
		var to := _wallet()
		var mid := (from + to) / 2.0 + Vector2(-80, -60)
		var e := ease(u, 0.6)
		var at := from.lerp(mid, e).lerp(mid.lerp(to, e), e)
		Look.coin(overlay, at, 14.0 * (1.0 - 0.3 * u))
	if combo_t > 0.0:
		var u := 1.0 - combo_t / 1.1
		var size_k: float = Tween.interpolate_value(0.4, 0.6, clampf(u / 0.25, 0.0, 1.0), 1.0, Tween.TRANS_BACK, Tween.EASE_OUT)
		var alpha := clampf(combo_t / 0.3, 0.0, 1.0)
		var at := Vector2(b.get_center().x, b.position.y + b.size.y * 0.5 - 30.0 * u)
		overlay.draw_set_transform(at, -0.08, Vector2(size_k, size_k))
		overlay.draw_string(Look.bold(), Vector2(-300, 26), combo_text, HORIZONTAL_ALIGNMENT_CENTER, 600, 92, Color(Look.WOOD_DARK, alpha))
		overlay.draw_string(Look.bold(), Vector2(-304, 20), combo_text, HORIZONTAL_ALIGNMENT_CENTER, 600, 92, Color(Look.HONEY, alpha))
		overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if won:
		_draw_win()


func _draw_guide_column(col: Rect2, dir: float, cell: float) -> void:
	var pulse := 0.5 if Game.reduce_motion else 0.5 + 0.5 * sin(t * 5.0)
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = Color(Look.TEAL, 0.55 + 0.45 * pulse)
	ring.set_border_width_all(5)
	ring.set_corner_radius_all(int(cell * 0.2))
	overlay.draw_style_box(ring, col.grow(2))
	var travel := 0.0 if Game.reduce_motion else fmod(t * 0.9, 1.0)
	for i in 3: # chevrons moving the way the column must go
		var u := fmod(travel + i / 3.0, 1.0)
		var y := col.get_center().y + dir * (u - 0.5) * col.size.y * 0.7
		var tip := Vector2(col.get_center().x, y + dir * 12.0)
		var alpha := sin(u * PI)
		overlay.draw_polyline(PackedVector2Array([tip + Vector2(-22, -dir * 22.0), tip, tip + Vector2(22, -dir * 22.0)]),
			Color(Look.TEAL_DEEP, alpha), 8.0, true)


func _draw_win() -> void:
	var card := _win_card()
	var u := clampf(win_t / 0.35, 0.0, 1.0)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(Look.TILE, u)
	box.border_color = Color(Look.HONEY_DEEP, u)
	box.set_border_width_all(3)
	box.set_corner_radius_all(30)
	box.shadow_color = Color(Look.WOOD_DARK, 0.3 * u)
	box.shadow_size = 14
	overlay.draw_style_box(box, card)
	overlay.draw_string(Look.bold(), Vector2(card.position.x, card.position.y + 58), "Every row is a word!",
		HORIZONTAL_ALIGNMENT_CENTER, card.size.x, 38, Color(Look.INK, u))
	for i in 3:
		var appear := clampf((win_t - 0.25 - i * 0.15) / 0.2, 0.0, 1.0)
		var c := _star_pos(i)
		Look.star(overlay, c, 28.0, Color(Look.PAPER_DEEP, u))
		if i < earned and appear > 0.0:
			# each star spins in from big to its place, with a small overshoot
			var k: float = Tween.interpolate_value(1.8, -0.8, appear, 1.0, Tween.TRANS_BACK, Tween.EASE_OUT)
			var turn := (1.0 - appear) * -1.6
			var glow := 0.0 if Game.reduce_motion else 0.5 + 0.5 * sin(t * 4.0 + i)
			overlay.draw_circle(c, 34.0, Color(Look.HONEY, 0.18 * glow * appear))
			overlay.draw_set_transform(c, turn, Vector2(k, k))
			Look.star(overlay, Vector2.ZERO, 28.0, Look.HONEY_DEEP)
			Look.star(overlay, Vector2(-3, -4), 13.0, Color(1, 1, 1, 0.35))
			overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var line := []
	if paid > 0 and not Game.online:
		line.append("+%d coins waiting (offline)" % paid)
	elif paid > 0:
		var counted := int(round(paid * clampf((win_t - 0.8) / 0.6, 0.0, 1.0)))
		line.append("+%d coins" % counted)
	if stitched > 0:
		line.append("+%d stitch%s" % [stitched, "" if stitched == 1 else "es"])
	if daily and archive_day < 0 and Game.current_streak() > 1:
		line.append("streak %d" % Game.current_streak())
	overlay.draw_string(Look.font(), Vector2(card.position.x, card.position.y + 160), "   -   ".join(line),
		HORIZONTAL_ALIGNMENT_CENTER, card.size.x, 25, Color(Look.INK, u))
	overlay.draw_string(Look.font(), Vector2(card.position.x, card.position.y + 196), "Tap a word to see what it means",
		HORIZONTAL_ALIGNMENT_CENTER, card.size.x, 21, Color(Look.INK_SOFT, u))
