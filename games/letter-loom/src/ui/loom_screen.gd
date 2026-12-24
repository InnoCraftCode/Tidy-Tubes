class_name LoomScreen
extends Control
## One puzzle. Draws and forwards drags only: every decision comes from LoomState / LoomSolver.
## A column follows the finger and snaps to whole tiles on release; a row turns honey-gold
## the moment it reads a word. One move = one column released on a new position.

const SNAP := 0.18               ## seconds for a released column or row to settle
const PICK := 14.0               ## pixels a finger travels before its drag picks a way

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
var telemetry_started := false     ## level_start sent once; later restarts are level_retry
var hints := 0
var day := 0

var drag_col := -1               ## column pulled up or down, -1 = none
var drag_row := -1               ## row pulled left or right, -1 = none
var pressing := false            ## a finger is down on the board (its way may not be chosen yet)
var press_at := Vector2.ZERO     ## where that finger went down
var drag_from := 0.0             ## finger y (column) or x (row) where the drag starts
var drag_px := 0.0               ## how far the line is pulled (down or right = positive)
var drag_steps := 0              ## whole tiles passed, for the slide tick
var settle := {}                 ## column -> [pixels left, seconds left, seconds in all]
var settle_rows := {}            ## row -> [pixels left, seconds left, seconds in all]
var pop := {}                    ## row -> seconds since it lit up (the wave runs across its tiles)
var combo_text := ""             ## "Double!" when one move lights several rows
var combo_t := 0.0
var shake_t := 0.0               ## board shake (combo, win), never with calm animations
var mood := ""                   ## Purl's face: "", "oh", "wink"
var mood_t := 0.0
var floaters: Array = []         ## rising texts: {text, p, t, col}
var flyers: Array = []           ## coins flying to the wallet: {from, t, delay}
var bubble := ""                 ## what Purl is saying (PurlTalk)
var bubble_t := 0.0
var talk := 0                    ## rotates Purl's lines
var almost_said := false         ## "one more row" once per board
var perfect := false             ## won in par moves without a hint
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
var tray_frost: ColorRect         ## glass look: the blurred pane under the board

## Teaching by showing: on the first levels the column to slide is outlined, with arrows in the
## direction to go (level 1: every move; levels 2-3: after 4 s without action; up to level 10:
## after 10 s). Never on the daily puzzle.
var idle_t := 0.0
var board_live := false          ## the board moved in the last frame (see _board_moves)
var board_drawn := []            ## what the last recorded board showed
var draw_wait := 0.0             ## seconds before the title, wallet and help are drawn again
var laid_banner := -1.0          ## banner height the children were last placed for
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
	_make_start()
	if Look.GLASS: # the loom is a pane of frosted glass (behind this screen's own drawing)
		tray_frost = ColorRect.new()
		tray_frost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tray_frost.show_behind_parent = true
		var m := ShaderMaterial.new()
		m.shader = Dialog.FROST
		m.set_shader_parameter("tint", Color(1, 1, 1, 0.32))
		m.set_shader_parameter("radius", 8.0)
		tray_frost.material = m
		add_child(tray_frost)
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
	_introduce.call_deferred()
	if _wants_banner():
		Game.ads.banner_changed.connect(_layout)
		Game.want_banner(self)
		tree_exiting.connect(func():
			Game.ads.banner_changed.disconnect(_layout)
			Game.release_banner(self))


func _wants_banner() -> bool:
	return AdPacing.banner_allowed(level_number, daily)


## The first level of each twist explains it, once (not again when the level is replayed).
static var INTRO := {"nail": [Tr.k("Nailed column"), Tr.k("A column with brass nails never moves. Bring the others to it!")],
	"tie": [Tr.k("Tied columns"), Tr.k("A cord joins two columns: they slide together, in one move.")],
	"veil": [Tr.k("Veiled letters"), Tr.k("Balls of yarn hide some letters. They open when their row reads a word.")],
	"mirror": [Tr.k("Mirror columns"), Tr.k("Slide one up and the other goes down, in one move.")]}
## Rules v3 (2026-12-21): told once to every player, on level ROWS_FROM or the first board after it.
static var ROWS_INTRO := [Tr.k("Rows slide too"), Tr.k("Slide a row left or right: its letters go round. Mix rows and columns to bring every word back.")]


func _introduce() -> void:
	if not is_inside_tree() or dialog != null:
		return
	var card := []
	var twist := PuzzleGen.introduces(level_number)
	if not daily and twist != "" and Game.stars_for(level_number) == 0:
		card = INTRO[twist]
	elif not Game.rows_told and (daily or level_number >= PuzzleGen.ROWS_FROM):
		Game.rows_told = true
		Game.save()
		card = ROWS_INTRO
	if card.is_empty():
		return
	dialog = Dialog.open(self, Tr.s(card[0]), Tr.s(card[1]), [[Tr.s("Let's go"), Callable(), false]])
	var opened := dialog
	dialog.tree_exited.connect(func():
		if dialog == opened:
			dialog = null)


## The board to play (Word Rush brings its own).
func _make_start() -> void:
	if daily:
		day = archive_day if archive_day >= 0 else Game.today()
		start_state = PuzzleGen.daily(day, Game.words)
	else:
		start_state = PuzzleGen.level(level_number, Game.words, Game.difficulty)
		board_theme = PuzzleGen.theme_name(level_number)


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
	if not (self is RushScreen): # a rush reports its run once, at the end
		Telemetry.event("level_retry" if telemetry_started else "level_start", _telemetry_params())
		telemetry_started = true
	state = start_state
	par = LoomSolver.par(state, Game.words)
	moves = 0
	hints = 0
	_cancel_drag()
	settle.clear()
	settle_rows.clear()
	pop.clear()
	particles.clear()
	won = false
	win_t = 0.0
	doubled = false
	perfect = false
	almost_said = false
	bubble_t = 0.0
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
	var play := minf(minf((size.x - 64.0) / state.cols, room / state.rows), 150.0)
	# After a win the board shrinks just enough for the win card to sit under it, so every
	# word stays readable on short screens.
	var fit := minf(play, (_bottom() - 190.0 - _win_card_h() - 60.0) / state.rows)
	return floorf(lerpf(play, maxf(fit, 56.0), _win_u()))


func _board_rect() -> Rect2:
	var cell := _cell()
	var w := cell * state.cols
	var h := cell * state.rows
	# Centred between the header and the tool bar, so no empty band is left above the tools.
	var top := maxf(200.0, 180.0 + (_bottom() - 180.0 - 150.0 - h) * 0.46)
	top = lerpf(top, minf(top, 190.0), _win_u())
	var jolt := 0.0
	if shake_t > 0.0 and not Game.reduce_motion:
		jolt = sin(shake_t * 80.0) * 9.0 * (shake_t / 0.3)
	return Rect2(floorf((size.x - w) / 2.0 + jolt), floorf(top), w, h)


func _layout() -> void:
	laid_banner = _banner()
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
			if _board_rect().grow(8).has_point(event.position):
				pressing = true
				press_at = event.position
				drag_px = 0.0
				drag_steps = 0
				_acted()
		elif drag_col >= 0 or drag_row >= 0:
			_release()
		else:
			pressing = false # a tap: nothing moves
	elif event is InputEventMouseMotion and pressing:
		if drag_col < 0 and drag_row < 0:
			var moved: Vector2 = event.position - press_at
			if moved.length() < PICK:
				return
			_pick_way(moved)
			if not pressing:
				return
		drag_px = (event.position.y if drag_col >= 0 else event.position.x) - drag_from
		var steps := roundi(drag_px / _cell())
		if steps != drag_steps: # a soft tick each time a tile passes
			drag_steps = steps
			Sfx.play("slide")
			Game.buzz(4)


## A drag cut short by the system (call, notification shade, an ad, app switch): the finger's
## "up" never reaches the game, so the column is let go here instead of staying stuck.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _dragging():
		_release()


## The first few pixels of a drag choose its way: up or down pulls the column under the finger,
## left or right pulls the row.
func _pick_way(moved: Vector2) -> void:
	var b := _board_rect()
	var c := clampi(int((press_at.x - b.position.x) / _cell()), 0, state.cols - 1)
	var r := clampi(int((press_at.y - b.position.y) / _cell()), 0, state.rows - 1)
	settle.clear()
	settle_rows.clear()
	if absf(moved.x) > absf(moved.y):
		drag_row = r
		drag_from = press_at.x
		return
	if not state.can_slide(c):
		pressing = false
		_say(Tr.s("This column is nailed down: slide a row or another column"), 1.8)
		Sfx.play("nope")
		Game.buzz(15) # a short refusal under the finger
		mood = "oh"
		mood_t = 0.8
		return
	drag_col = c
	drag_from = press_at.y


func _dragging() -> bool:
	return pressing or drag_col >= 0 or drag_row >= 0


## Lets go of the board without moving anything (a run that ends, a restart).
func _cancel_drag() -> void:
	drag_col = -1
	drag_row = -1
	pressing = false
	drag_px = 0.0


func _release() -> void:
	var steps := roundi(drag_px / _cell())
	var next: LoomState = null
	if drag_row >= 0:
		settle_rows[drag_row] = [drag_px - steps * _cell(), SNAP, SNAP]
		if posmod(steps, state.cols) != 0:
			next = state.rolled(drag_row, steps)
	elif drag_col >= 0:
		for k in state.tied(drag_col):
			settle[k] = [(drag_px - steps * _cell()) * state.dir[k] * state.dir[drag_col], SNAP, SNAP]
		if posmod(steps, state.rows) != 0:
			next = state.shifted(drag_col, steps)
	_cancel_drag()
	_acted()
	if next != null:
		moves += 1
		history.append(state)
		_apply(next)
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
			Sfx.word(lit.count(true) - 1) # each row adds the next note of the tune
			talk += 1
			_bubble(PurlTalk.for_word(state.row_text(r), talk))
			_row_sparks(r, 9)
			# A word nobody planned for this board: a bonus, paid the first time it is ever found.
			var word := state.row_text(r)
			if not state.solved.has(word) and Game.add_bonus_word(word):
				_say(Tr.f("Bonus word: %s   +%d coins", [word, Economy.BONUS_WORD_COINS]), 2.4)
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
		combo_text = ["", "", Tr.s("Double!"), Tr.s("Triple!"), Tr.s("Amazing!"), Tr.s("Incredible!")][mini(found, 5)]
		combo_t = 1.1
		shake_t = 0.22
		Sfx.play("combo")
		Game.buzz(25)
	if state.is_won(Game.words):
		_win()
	elif found > 0 and not almost_said and state.rows > 2 and lit.count(true) == state.rows - 1:
		almost_said = true
		_bubble(PurlTalk.line(PurlTalk.ALMOST, talk))


## Purl speaks for a moment; an empty text leaves the current bubble alone.
func _bubble(text: String) -> void:
	if text != "":
		bubble = Tr.s(text) # PurlTalk lines, marked with Tr.k
		bubble_t = 1.9


# ---------------------------------------------------------------- hints

func _hint() -> void:
	if won or _dragging() or dialog != null:
		return
	if Game.hints > 0:
		Game.hints -= 1
		Game.save()
		_use_hint()
		return
	var options := []
	if Game.ads.rewarded_ready():
		options.append([Tr.s("Watch a video"), _hint_by_video, false])
	options.append([Tr.f("%d coins", Economy.HINT_PRICE), _hint_by_coins, not options.is_empty()])
	options.append([Tr.s("Not now"), _offer_closed, true])
	dialog = Dialog.open(self, Tr.s("Out of hints"), Tr.s("Purl can make one good move for you."), options)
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
		_say(Tr.s("Not enough coins yet"), 2.0)
		Sfx.play("nope")


func _use_hint() -> void:
	var h := LoomSolver.hint(state, Game.words)
	if h.is_empty() or won:
		return
	hints += 1
	Telemetry.event("hint_used", _telemetry_params())
	history.clear() # a hint is paid for: no undo across it
	settle.clear()
	settle_rows.clear()
	# the line visibly travels to its place
	if h[0] == LoomState.ROW:
		settle_rows[h[1]] = [-float(_signed(h[2], state.cols)) * _cell(), SNAP * 2.0, SNAP * 2.0]
	else:
		for k in state.tied(h[1]):
			settle[k] = [-float(_signed(h[2], state.rows)) * state.dir[k] * state.dir[h[1]] * _cell(), SNAP * 2.0, SNAP * 2.0]
	_acted()
	_apply(state.moved(h))
	share_lines.append({"lit": lit.duplicate(), "hint": true})
	if h[0] == LoomState.ROW:
		_row_sparks(h[1], 9)
	else:
		for k in state.tied(h[1]):
			_column_sparks(k)
	_refresh_tools()


## Back one move. The move still counts (stars stay honest); undo itself is free.
## What every level event carries (numbers only, nothing about the player).
func _telemetry_params() -> Dictionary:
	if daily:
		return {"daily": true, "archive": archive_day >= 0}
	return {"level": level_number, "daily": false}


func _undo() -> void:
	if won or history.is_empty() or _dragging():
		return
	state = history.pop_back()
	Telemetry.event("level_undo", _telemetry_params())
	lit = state.lit_rows(Game.words)
	settle.clear()
	settle_rows.clear()
	_acted()
	_say(Tr.s("Back one step (moves still count)"), 1.6)
	mood = "oh"
	mood_t = 0.8
	_refresh_tools()


func _define(word: String) -> void:
	var text := Game.definition(word)
	if text == "":
		text = Tr.s("A word from the game's dictionary (no definition yet).")
	Sfx.play("tap")
	dialog = Dialog.open(self, Game.word_text(word), text, [[Tr.s("Close"), Callable(), true]])
	var opened := dialog
	dialog.tree_exited.connect(func():
		if dialog == opened:
			dialog = null)


## Steps down (or right) as the shortest way round a loop of n tiles: more than half a turn down
## is shown as going up.
func _signed(steps: int, n: int) -> int:
	return steps if steps * 2 <= n else steps - n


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
	perfect = hints == 0 and moves <= par
	Game.meet_words(state)
	bubble_t = 0.0
	if perfect:
		_bubble(PurlTalk.line(PurlTalk.PERFECT, talk))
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
	if not (self is RushScreen):
		var p := _telemetry_params()
		p.merge({"stars": earned, "moves": moves, "par": par, "hints": hints})
		Telemetry.event("daily_complete" if daily else "level_complete", p)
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
		# the celebration changes from level to level, and is fuller for a perfect board
		var look_i := (day if daily else level_number) % 3
		var colours: Array = [[Look.HONEY, Look.TEAL, Look.HONEY_DEEP, Look.WOOD], [Color("#E76F51"), Color("#F2B134"), Color("#F7C8D4"), Look.TEAL],
			[Color("#8E6BBF"), Color("#6FB7E8"), Look.HONEY, Color("#F2F0FF")]][look_i]
		for i in (80 if perfect else 46):
			var a := randf_range(-PI * 0.85, -PI * 0.15)
			particles.append({"p": Vector2(randf_range(b.position.x, b.end.x), b.position.y + 20.0),
				"v": Vector2(cos(a), sin(a)) * randf_range(260, 620), "life": randf_range(0.9, 1.6),
				"rot": randf() * TAU, "spin": randf_range(-8, 8),
				"c": colours[i % 4], "shape": look_i})


func _show_win_panel() -> void:
	win_panel = VBoxContainer.new()
	win_panel.add_theme_constant_override("separation", 14)
	add_child(win_panel)
	# one clear main button, the quieter choices share a row under it (2026-12-22)
	var main_b: Button
	if daily:
		main_b = _win_button(Tr.s("Copy my result"), false, win_panel)
		var share := main_b
		share.pressed.connect(func():
			DisplayServer.clipboard_set(Scoring.share_text(day, moves + hints * Scoring.HINT_COST, par, earned, share_lines))
			share.text = Tr.s("Copied!"))
	else:
		main_b = _win_button(Tr.s("Next level"), false, win_panel)
		main_b.add_theme_font_size_override("font_size", 36)
		Look.go(main_b)
		main_b.pressed.connect(func(): _leave(func():
			if Game.level_open(level_number + 1):
				main.play_level(level_number + 1)
			else: # the next chapter is behind a star gate
				main.offer_gate(StarGates.chapter_of(level_number + 1))))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	win_panel.add_child(row)
	var can_double := paid > 0 and Game.ads.rewarded_ready()
	var can_weave := not daily and Game.tapestry_to_claim()
	var home := _win_button(Tr.s("Past puzzles") if archive_day >= 0 else Tr.s("Home"), true, row)
	home.pressed.connect(func(): _leave(_back))
	if can_double:
		var double := _win_button(Tr.s("x2 (video)") if can_weave else Tr.s("x2 coins (video)"), true, row)
		double.pressed.connect(func():
			double.disabled = true
			Game.ads.show_rewarded(_grant_double, func(): Game.pacing.on_full_screen_ad(Game.now_s())))
	if can_weave:
		var weave := _win_button(Tr.s("Tapestry"), false, row)
		Look.gild(weave)
		weave.pressed.connect(func(): _leave(func(): main.show_tapestry()))
	var k := 0
	for b in [main_b] + row.get_children():
		_enter_button(b, k)
		k += 1
	_place_win_panel()
	if offline_card_due:
		offline_card_due = false
		_offline_card.call_deferred()


## Option 2: after every 10 levels won offline, one friendly card. Never blocks.
func _offline_card() -> void:
	if dialog != null or not is_inside_tree():
		return
	var text := Tr.f("Connect to the internet to collect your %d waiting coins and your rewards. You can keep playing offline.", Game.pending_coins)
	dialog = Dialog.open(self, Tr.s("You're offline"), text, [[Tr.s("OK"), Callable(), false]])
	var opened := dialog
	dialog.tree_exited.connect(func():
		if dialog == opened:
			dialog = null)


func _win_button(text: String, soft: bool, parent: Container) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 88 if parent == win_panel else 74)
	if parent != win_panel: # a share of the row under the main button
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 24)
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if soft:
		Look.soften(b)
	b.resized.connect(func():
		b.pivot_offset = b.size / 2.0
		if parent != win_panel: # a long label shrinks before it is cut (German "Wandteppich")
			var fs := 24
			while fs > 14 and b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > b.size.x - b.get_theme_stylebox("normal").get_minimum_size().x - 4.0:
				fs -= 1
			b.add_theme_font_size_override("font_size", fs))
	parent.add_child(b)
	return b


## The win card's buttons pop in one after the other, after the stars.
func _enter_button(b: Button, i: int) -> void:
	if Game.reduce_motion:
		return
	b.modulate.a = 0.0
	b.scale = Vector2(0.7, 0.7)
	var tw := b.create_tween().set_parallel(true)
	tw.tween_property(b, "modulate:a", 1.0, 0.16).set_delay(0.1 + i * 0.08)
	tw.tween_property(b, "scale", Vector2.ONE, 0.34).set_delay(0.1 + i * 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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


## The win card: a honey header with the title, the stars, the rewards as chips, then the buttons.
const WIN_HEAD := 76.0
const WIN_PANEL_Y := 282.0
const WIN_PANEL_H := 88.0 + 14.0 + 74.0


func _win_card_h() -> float:
	return WIN_PANEL_Y + WIN_PANEL_H + 26.0


func _win_card() -> Rect2:
	var b := _board_rect()
	var h := _win_card_h()
	var w := minf(size.x - 80.0, 620.0)
	return Rect2((size.x - w) / 2.0, minf(b.end.y + 34.0, _bottom() - h - 24.0), w, h)


func _place_win_panel() -> void:
	var card := _win_card()
	win_panel.position = card.position + Vector2(28, WIN_PANEL_Y)
	win_panel.size = Vector2(card.size.x - 56, WIN_PANEL_H)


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
	return Vector2(card.get_center().x + (i - 1) * 86.0, card.position.y + WIN_HEAD + 58.0)


func _star_sparks(i: int) -> void:
	if Game.reduce_motion:
		return
	for k in 12:
		var a := k * TAU / 12.0
		_spark(_star_pos(i), Vector2(cos(a), sin(a)) * randf_range(140, 260), [Look.HONEY, Look.HONEY_DEEP, Color.WHITE][k % 3], 0.6)


func _wallet() -> Vector2:
	return Vector2(size.x - 18.0 - _coins_w() + 32.0, 57)


# ---------------------------------------------------------------- per frame

func _process(delta: float) -> void:
	t += delta
	idle_t += delta
	if tray_frost != null:
		var tr := _board_rect().grow(18)
		if tray_frost.position != tr.position or tray_frost.size != tr.size:
			tray_frost.position = tr.position
			tray_frost.size = tr.size
			(tray_frost.material as ShaderMaterial).set_shader_parameter("rect_size", tr.size)
			(tray_frost.material as ShaderMaterial).set_shader_parameter("corner", 34.0)
	# The real banner shows and hides on Android's own thread, without always telling us: the frame is
	# drawn from its live height, so the board and the tools must follow it too (phone, 2026-12-15).
	var banner_now := _banner()
	if not is_equal_approx(banner_now, laid_banner):
		_layout()
	if (drag_col >= 0 or drag_row >= 0) and not Game.reduce_motion: # the backdrop drifts against the pulled line
		var drift := clampf(-drag_px * 0.09, -30.0, 30.0)
		Look.parallax_target = Vector2(drift, 0) if drag_row >= 0 else Vector2(0, drift)
	hop_t = maxf(0.0, hop_t - delta)
	message_t = maxf(0.0, message_t - delta)
	for c in settle.keys():
		settle[c][1] -= delta
		if settle[c][1] <= 0.0:
			settle.erase(c)
	for r in settle_rows.keys():
		settle_rows[r][1] -= delta
		if settle_rows[r][1] <= 0.0:
			settle_rows.erase(r)
	for r in pop.keys():
		pop[r] += delta
		if pop[r] > 0.9:
			pop.erase(r)
	combo_t = maxf(0.0, combo_t - delta)
	shake_t = maxf(0.0, shake_t - delta)
	mood_t = maxf(0.0, mood_t - delta)
	bubble_t = maxf(0.0, bubble_t - delta)
	if not won and level_number > 10 and not daily and dialog == null and idle_t >= 25.0 and idle_t - delta < 25.0:
		_bubble(PurlTalk.line(PurlTalk.LONELY, talk)) # stuck for a while: a kind word, never an ad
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
	if guide.is_empty() and delay >= 0.0 and idle_t >= delay and not _dragging() and dialog == null:
		guide = LoomSolver.hint(state, Game.words)
	if won:
		var before := win_t
		win_t += delta
		# each earned star lands with its own note and a burst of sparkles
		for i in earned:
			var lands := 0.45 + i * 0.15
			if before < lands and win_t >= lands:
				Sfx.play("star", 1.0 + i * 0.12)
				Game.buzz(8 + i * 4) # each star lands a little firmer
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
	draw_wait -= delta
	if draw_wait <= 0.0 or shake_t > 0.0 or won: # title, wallet and help: 30 times a second is enough
		draw_wait = Look.CALM_S
		queue_redraw()
	# the tiles are recorded once and drawn again only while something on the board moves
	var live := _board_moves()
	var shows := [state.get_instance_id(), won, board.size]
	if live or board_live or shows != board_drawn:
		board.queue_redraw()
		board_drawn = shows
	board_live = live
	overlay.queue_redraw()


func _board_moves() -> bool:
	if _dragging() or not settle.is_empty() or not settle_rows.is_empty() or not pop.is_empty():
		return true
	# the last row still to find glows in and out (see _draw_board)
	return not won and not Game.reduce_motion and state.rows > 2 and lit.count(true) == state.rows - 1


## True while something moves that deserves every frame (main.gd slows the game down otherwise).
func lively() -> bool:
	return _dragging() or not settle.is_empty() or not settle_rows.is_empty() or not pop.is_empty() \
		or not particles.is_empty() or not flyers.is_empty() or not floaters.is_empty() \
		or combo_t > 0.0 or hop_t > 0.0 or (won and win_t < 3.0)


## Pixels the column is away from its resting place right now (drag or settling).
func _column_px(c: int) -> float:
	if drag_col >= 0 and state.group[c] == state.group[drag_col]:
		return drag_px * state.dir[c] * state.dir[drag_col]
	if settle.has(c):
		if Game.reduce_motion:
			return 0.0
		var left: float = settle[c][1] / settle[c][2]
		return settle[c][0] * _settle_k(left)
	return 0.0


## Pixels the row is away from its resting place right now (drag or settling).
func _row_px(r: int) -> float:
	if drag_row == r:
		return drag_px
	if settle_rows.has(r):
		if Game.reduce_motion:
			return 0.0
		var left: float = settle_rows[r][1] / settle_rows[r][2]
		return settle_rows[r][0] * _settle_k(left)
	return 0.0


# ---------------------------------------------------------------- drawing

## How much of a released line's offset is still left: it eases home with a small springy
## overshoot (calm animations: a plain ease, no overshoot).
func _settle_k(left: float) -> float:
	var u := clampf(left, 0.0, 1.0)
	if Game.reduce_motion:
		return ease(u, 2.0)
	return float(Tween.interpolate_value(1.0, -1.0, 1.0 - u, 1.0, Tween.TRANS_BACK, Tween.EASE_OUT))


func _coins_text() -> String:
	return Styles.money(int(round(shown_coins if shown_coins >= 0.0 else float(Game.coins))))


## The coins pill grows to the left with the number; the title and the rush clock make room.
func _coins_w() -> float:
	return Look.counter_w(_coins_text(), 30, 56.0, 158.0)


func _title() -> String:
	if daily:
		return Tr.s("Daily puzzle") if archive_day < 0 else Tr.f("Daily  -  %s", ArchiveScreen.date_label(day))
	if board_theme != "":
		return Tr.f("Level %d  -  %s", [level_number, board_theme])
	return Tr.f("Level %d", level_number)


func _sub() -> String:
	return Tr.f("Moves %d  /  Par %d", [moves + hints * Scoring.HINT_COST, par])


func _draw() -> void:
	var title := _title()
	var coins_w := _coins_w()
	var title_w := size.x - 142.0 - coins_w
	var title_fs := 40 if title.length() < 16 else 32
	while title_fs > 22 and Look.bold().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_fs).x > title_w:
		title_fs -= 2
	Look.headline(self, Vector2(100, 76), title, title_w, title_fs, Look.PLUM_DEEP, Color.WHITE, 8, HORIZONTAL_ALIGNMENT_LEFT)
	# moves and par in a pill under the title
	var sub := _sub()
	var sub_w := Look.font().get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 36.0
	Look.pill(self, Rect2(100, 96, sub_w, 40))
	draw_string(Look.font(), Vector2(118, 124), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	# coins pill at the top right
	Look.pill(self, Rect2(size.x - 18.0 - coins_w, 28, coins_w, 58))
	var spin := absf(cos(t * 2.2)) if not Game.reduce_motion else 1.0
	draw_set_transform(_wallet(), 0.0, Vector2(maxf(0.25, spin), 1.0))
	Look.coin(self, Vector2.ZERO, 17)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_string(Look.bold(), Vector2(size.x - 18.0 - coins_w + 56.0, 69), _coins_text(),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
	var b := _board_rect()
	if Look.GLASS: # the glass pane's rim and a bright line along its top (the blur is tray_frost)
		var pane := StyleBoxFlat.new()
		pane.bg_color = Color(1, 1, 1, 0.12)
		pane.set_corner_radius_all(34)
		pane.border_color = Color(1, 1, 1, 0.85)
		pane.set_border_width_all(2)
		pane.anti_aliasing_size = 1.2
		draw_style_box(pane, b.grow(18))
		draw_line(b.position + Vector2(20, -12), Vector2(b.end.x - 20, b.position.y - 12), Color(1, 1, 1, 0.7), 2.5, true)
	else:
		_draw_loom(b)
	_draw_help(b)


## The drawn look's loom: a wooden frame with a bar above and below the letters.
func _draw_loom(b: Rect2) -> void:
	var frame := StyleBoxFlat.new()
	frame.bg_color = Look.PAPER_DEEP
	frame.set_corner_radius_all(26)
	frame.shadow_color = Color(Look.WOOD_DARK, 0.25)
	frame.shadow_size = 10
	frame.shadow_offset = Vector2(0, 6)
	draw_style_box(frame, b.grow(16))
	# the tray is sunk into the loom: shade under the top bar and along the left side, light on the bottom lip
	var tray := b.grow_individual(12, 14, 12, 14)
	var dark := Color(Look.WOOD_DARK, 0.34)
	var clear := Color(Look.WOOD_DARK, 0.0)
	draw_polygon(PackedVector2Array([tray.position, Vector2(tray.end.x, tray.position.y), Vector2(tray.end.x, tray.position.y + 38), Vector2(tray.position.x, tray.position.y + 38)]), PackedColorArray([dark, dark, clear, clear]))
	var side := Color(Look.WOOD_DARK, 0.2)
	draw_polygon(PackedVector2Array([tray.position, tray.position + Vector2(24, 0), Vector2(tray.position.x + 24, tray.end.y), Vector2(tray.position.x, tray.end.y)]), PackedColorArray([side, clear, clear, side]))
	draw_polygon(PackedVector2Array([Vector2(tray.position.x, tray.end.y - 16), Vector2(tray.end.x, tray.end.y - 16), tray.end, Vector2(tray.position.x, tray.end.y)]), PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.45)]))
	for x in [b.position.x - 22.0, b.end.x + 22.0]: # the two uprights of the loom
		draw_set_transform(Vector2(x, b.position.y - 10.0), PI / 2.0, Vector2.ONE)
		Look.beam(self, Rect2(0, -11, b.size.y + 20.0, 22))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for y in [b.position.y - 16.0, b.end.y]:
		if Look.beam(self, Rect2(b.position.x - 36, y - 6, b.size.x + 72, 28)):
			continue
		var bar := StyleBoxFlat.new()
		bar.bg_color = Look.WOOD
		bar.border_color = Look.WOOD_DARK
		bar.border_width_bottom = 5
		bar.set_corner_radius_all(8)
		draw_style_box(bar, Rect2(b.position.x - 28, y, b.size.x + 56, 16))


func _draw_help(b: Rect2) -> void:
	if won:
		return
	var help := Tr.f("%d of %d rows are words", [lit.count(true), state.rows])
	if message_t > 0.0:
		help = message
	elif not guide.is_empty():
		if guide[0] == LoomState.ROW:
			help = Tr.s("Slide this row right") if _signed(guide[2], state.cols) > 0 else Tr.s("Slide this row left")
		else:
			help = Tr.s("Slide this column down") if _signed(guide[2], state.rows) > 0 else Tr.s("Slide this column up")
	elif moves == 0 and hints == 0:
		help = Tr.s("Slide a column up or down, or a row left or right.")
		if state.has_mirror():
			help = Tr.s("Mirror columns: one goes up, the other down.")
		elif state.has_ties():
			help = Tr.s("Two columns are tied: they slide together.")
		elif state.nailed >= 0:
			help = Tr.s("The nailed column never slides up or down.")
		elif not state.veils.is_empty():
			help = Tr.s("Veiled letters show when their row is a word.")
		if board_theme != "":
			help = Tr.f("Theme: %s. Every word is about it.", board_theme if Tr.current() == "de" else board_theme.to_lower())
	# a long help (other languages) wraps on two lines instead of running off the screen
	draw_multiline_string(Look.font(), Vector2(30, b.end.y + 70), help, HORIZONTAL_ALIGNMENT_CENTER, size.x - 60, 26, 2, Look.INK_SOFT)


func _draw_board() -> void:
	var cell := _cell()
	if cell < 8.0:
		return # not laid out yet
	if not _dragging():
		for r in state.rows: # a warm glow behind every row that reads a word
			if lit[r]:
				var halo := StyleBoxFlat.new()
				halo.bg_color = Color(Look.HONEY, 0.22 + (0.18 * sin(pop[r] / 0.9 * PI) if pop.has(r) else 0.0))
				halo.set_corner_radius_all(int(cell * 0.22))
				board.draw_style_box(halo, Rect2(0, r * cell, board.size.x, cell).grow(-1))
		if not won and state.rows > 2 and lit.count(true) == state.rows - 1:
			# almost there: the last row glows softly, waiting for its word
			var wait_row := lit.find(false)
			var ring := StyleBoxFlat.new()
			ring.draw_center = false
			ring.border_color = Color(Look.HONEY_DEEP, 0.6 if Game.reduce_motion else 0.45 + 0.35 * sin(t * 4.0))
			ring.set_border_width_all(4)
			ring.set_corner_radius_all(int(cell * 0.22))
			board.draw_style_box(ring, Rect2(0, wait_row * cell, board.size.x, cell).grow(-2))
	var rolling := {} # rows on the move left or right: drawn on their own, over the columns
	for r in state.rows:
		if drag_row == r or settle_rows.has(r):
			rolling[r] = true
	for c in state.cols:
		var px := _column_px(c)
		var whole := floori(px / cell)
		var rest := px - whole * cell
		var held := drag_col >= 0 and state.group[c] == state.group[drag_col]
		var moving := held or settle.has(c)
		for k in range(-1, state.rows + 1):
			if rolling.has(k) and not moving:
				continue
			var r := posmod(k - whole, state.rows)
			var glow := lit[r] and (not moving or won) and k >= 0 and k < state.rows
			_draw_tile(Rect2(c * cell, k * cell + rest, cell, cell).grow(-5), r, c, c, glow, held, cell)
	for r: int in rolling:
		var px := _row_px(r)
		var whole := floori(px / cell)
		var rest := px - whole * cell
		var held := drag_row == r
		for k in range(-1, state.cols + 1):
			var c := posmod(k - whole, state.cols)
			_draw_tile(Rect2(k * cell + rest, r * cell, cell, cell).grow(-5), r, c, posmod(k, state.cols), won and lit[r], held, cell)


## One tile: the letter at row r, column c of the state, drawn in `rect`; `slot` is the board
## column it stands over (the nail tints the slot, not the letter).
func _draw_tile(rect: Rect2, r: int, c: int, slot: int, glow: bool, held: bool, cell: float) -> void:
	var flash := 0.0
	if glow and pop.has(r) and not Game.reduce_motion:
		# the wave: each tile of the new word jumps a moment after its left neighbour, squashes
		# a little as it lands and flashes white
		var u := clampf((pop[r] - slot * 0.06) / 0.3, 0.0, 1.0)
		var bump := sin(u * PI)
		var squash := sin(clampf((u - 0.7) / 0.3, 0.0, 1.0) * PI) * 4.0
		rect = rect.grow_individual(6.0 * bump + squash, 6.0 * bump - squash, 6.0 * bump + squash, 6.0 * bump - squash)
		rect.position.y -= 8.0 * bump
		flash = (1.0 - u) * 0.55 if u > 0.0 else 0.0
	if held:
		rect = rect.grow(2.0)
		# a lifted line casts a soft shadow
		var lift := StyleBoxFlat.new()
		lift.bg_color = Color(Look.WOOD_DARK, 0.22)
		lift.set_corner_radius_all(int(cell * 0.2))
		board.draw_style_box(lift, Rect2(rect.position + Vector2(0, 8), rect.size))
	# every tile rests on the tray: a soft shadow down and to the right, wider under a lifted line
	Look.glow(board, rect.get_center() + Vector2(4, rect.size.y * (0.52 if held else 0.45)), rect.size.x * (0.6 if held else 0.52), rect.size.y * (0.26 if held else 0.2), Color(0.32, 0.18, 0.05, 0.42 if held else 0.34))
	board.draw_style_box(Look.tile_box(glow), rect)
	if flash > 0.0:
		var fb := StyleBoxFlat.new()
		fb.bg_color = Color(1, 1, 1, flash)
		fb.set_corner_radius_all(int(cell * 0.2))
		board.draw_style_box(fb, rect.grow(-3))
	if slot == state.nailed and not glow: # a darker wood tint: this column does not slide up or down
		var fixed := StyleBoxFlat.new()
		fixed.bg_color = Color(Look.WOOD, 0.28)
		fixed.set_corner_radius_all(int(cell * 0.2))
		board.draw_style_box(fixed, rect.grow(-2))
	if not glow and not won and state.veiled(r, c):
		# a ball of yarn hides the letter until its row reads a word
		var m := rect.get_center() - Vector2(0, 4)
		var br := rect.size.x * 0.27
		if Look.sprite(board, "yarn", m, br * 2.3):
			return
		Look.disc(board, m, br, Color("#8E6BBF"))
		for turn in 3:
			board.draw_arc(m, br * (0.85 - turn * 0.25), 0.4 + turn * 0.9, 3.4 + turn * 0.9, 14, Color(1, 1, 1, 0.45), 3.0, true)
		return
	var size_px := int(cell * (0.68 if Game.large_letters else 0.56))
	board.draw_string(Look.bold(), rect.position + Vector2(0, rect.size.y * 0.5 + size_px * 0.34),
		Game.words.tile(state.letter(r, c)), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, size_px, Look.tile_ink(glow))


## Above the board: the guide, Purl, confetti and the win card.
func _draw_overlay() -> void:
	var b := _board_rect()
	var cell := _cell()
	if not guide.is_empty() and not won and not _dragging():
		if guide[0] == LoomState.ROW:
			var right := 1.0 if _signed(guide[2], state.cols) > 0 else -1.0
			_draw_guide(Rect2(b.position.x, b.position.y + guide[1] * cell, b.size.x, cell), Vector2(right, 0), cell)
		else:
			var down := 1.0 if _signed(guide[2], state.rows) > 0 else -1.0
			for c in state.tied(guide[1]):
				_draw_guide(Rect2(b.position.x + c * cell, b.position.y, cell, b.size.y), Vector2(0, down * state.dir[c] * state.dir[guide[1]]), cell)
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
		var mirror := false
		for c in members:
			mirror = mirror or state.dir[c] < 0
		for c in members:
			var x := b.position.x + (c + 0.5) * cell
			overlay.draw_line(Vector2(x, y), Vector2(x, b.position.y - 8.0), Look.TEAL_DEEP, 6.0, true)
			Look.disc(overlay, Vector2(x, y), 11.0, Look.TEAL_DEEP)
			Look.disc(overlay, Vector2(x, y), 7.0, Color("#F28C5B") if mirror else Look.TEAL)
			if mirror: # arrows on the cord: one up, the other down
				var up := -1.0 if state.dir[c] > 0 else 1.0
				var tip := Vector2(x, y + up * 25.0)
				overlay.draw_polyline(PackedVector2Array([tip + Vector2(-11, -up * 11.0), tip, tip + Vector2(11, -up * 11.0)]), Color("#C85A28"), 6.0, true)
	if state.nailed >= 0: # two brass nails through the bars
		var nx := b.position.x + (state.nailed + 0.5) * cell
		for ny in [b.position.y - 8.0, b.end.y + 8.0]:
			Look.disc(overlay, Vector2(nx, ny + 2.0), 12.0, Look.WOOD_DARK)
			Look.disc(overlay, Vector2(nx, ny), 11.0, Color("#D9A441"))
			Look.disc(overlay, Vector2(nx - 3.0, ny - 3.0), 4.0, Color(1, 1, 1, 0.6))
	# Purl sits on the top bar, looks at the dragged column and hops when a word appears.
	var hop := 0.0 if Game.reduce_motion else sin(clampf(hop_t / 0.45, 0.0, 1.0) * PI)
	if won and not Game.reduce_motion:
		hop = absf(sin(win_t * 6.0)) * clampf(1.0 - win_t / 2.5, 0.0, 1.0)
	var look := 0.0
	if drag_col >= 0:
		look = clampf((b.position.x + (drag_col + 0.5) * cell - (b.end.x - 30.0)) / 200.0, -1.0, 1.0)
	elif drag_row >= 0:
		look = clampf(drag_px / 200.0, -1.0, 1.0)
	Look.purl(overlay, Vector2(b.end.x - 30.0, b.position.y - 44.0), 27.0, t, hop, 1.0 if won or hop_t > 0.0 else 0.0, look, mood)
	if bubble_t > 0.0:
		_draw_bubble(Vector2(b.end.x - 66.0, b.position.y - 60.0))
	for p in particles:
		var alpha := clampf(p["life"] * 2.0, 0.0, 1.0)
		if p.get("kind", "") == "spark":
			var k: float = p["life"] / p["max"]
			Look.spark(overlay, p["p"], p["r"] * (0.4 + 0.6 * sin(k * PI)), Color(p["c"], alpha), p["rot"])
			continue
		overlay.draw_set_transform(p["p"], p["rot"], Vector2.ONE)
		match int(p.get("shape", 0)):
			1:
				Look.disc(overlay, Vector2(-3, 0), 5.5, Color(p["c"], alpha)) # petals
				Look.disc(overlay, Vector2(3, 0), 5.5, Color(p["c"], alpha))
			2:
				Look.disc(overlay, Vector2.ZERO, 8.0, Color(p["c"], alpha)) # little balls of yarn
				overlay.draw_arc(Vector2.ZERO, 4.5, 0.3, 3.4, 8, Color(1, 1, 1, 0.5 * alpha), 1.5)
			_:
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


## Purl's speech bubble, to the left of Purl, its tail at `tip`.
func _draw_bubble(tip: Vector2) -> void:
	var a := clampf(bubble_t / 0.25, 0.0, 1.0)
	var w := Look.bold().get_string_size(bubble, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 36.0
	var r := Rect2(maxf(12.0, tip.x - 14.0 - w), tip.y - 24.0, w, 46)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1, 1, 1, 0.96 * a)
	box.set_corner_radius_all(20)
	box.shadow_color = Color(Look.WOOD_DARK, 0.22 * a)
	box.shadow_size = 8
	overlay.draw_style_box(box, r)
	overlay.draw_colored_polygon(PackedVector2Array([Vector2(r.end.x - 4, tip.y - 8), tip, Vector2(r.end.x - 4, tip.y + 10)]), Color(1, 1, 1, 0.96 * a))
	overlay.draw_string(Look.bold(), r.position + Vector2(0, 32), bubble, HORIZONTAL_ALIGNMENT_CENTER, w, 24, Color(Look.INK, a))


## The guide on a column or a row: a pulsing outline and chevrons moving the way it must go
## (`way` is one of the four unit directions).
func _draw_guide(area: Rect2, way: Vector2, cell: float) -> void:
	var pulse := 0.5 if Game.reduce_motion else 0.5 + 0.5 * sin(t * 5.0)
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = Color(Look.TEAL, 0.55 + 0.45 * pulse)
	ring.set_border_width_all(5)
	ring.set_corner_radius_all(int(cell * 0.2))
	overlay.draw_style_box(ring, area.grow(2))
	var travel := 0.0 if Game.reduce_motion else fmod(t * 0.9, 1.0)
	var side := Vector2(absf(way.y), absf(way.x))
	var reach := absf(way.dot(area.size))
	for i in 3: # chevrons moving the way the line must go
		var u := fmod(travel + i / 3.0, 1.0)
		var tip := area.get_center() + way * ((u - 0.5) * reach * 0.7 + 12.0)
		var alpha := sin(u * PI)
		overlay.draw_polyline(PackedVector2Array([tip - way * 22.0 - side * 22.0, tip, tip - way * 22.0 + side * 22.0]),
			Color(Look.TEAL_DEEP, alpha), 8.0, true)


func _draw_win() -> void:
	var card := _win_card()
	var u := clampf(win_t / 0.35, 0.0, 1.0)
	# the card pops in from a little smaller, with an overshoot
	var k := 1.0 if Game.reduce_motion else float(Tween.interpolate_value(0.86, 0.14, u, 1.0, Tween.TRANS_BACK, Tween.EASE_OUT))
	var o := card.get_center() * (1.0 - k)
	overlay.draw_set_transform(o, 0.0, Vector2(k, k))
	overlay.draw_style_box(Look.card(Color(Look.TILE, u), 30, 4, 8.0), card)
	var head := StyleBoxFlat.new()
	head.bg_color = Color(Color("#FFB84D") if perfect else Look.HONEY, u)
	head.corner_radius_top_left = 30
	head.corner_radius_top_right = 30
	if not Look.ART_3D:
		head.border_color = Color(Look.CARD_INK, u)
		head.set_border_width_all(4)
	var hr := Rect2(card.position, Vector2(card.size.x, WIN_HEAD))
	if Look.GLASS: # a glossy honey band inside the pane's rim, no ink line
		var base := Color("#FFB84D") if perfect else Look.HONEY
		Look.grad_rr(overlay, hr.grow(-2.0), Color(base.lightened(0.22), u), Color(base.darkened(0.04), u), 34.0, false, false)
	else:
		overlay.draw_style_box(head, hr)
	overlay.draw_line(hr.position + Vector2(34, 14), Vector2(hr.end.x - 34, hr.position.y + 14), Color(1, 1, 1, 0.4 * u), 5.0, true)
	if u > 0.2:
		Look.headline(overlay, Vector2(card.position.x, card.position.y + 54), Tr.s("Perfect!") if perfect else Tr.s("Every row is a word!"),
			card.size.x, 38, Color.WHITE, Look.HONEY_DEEP.darkened(0.35) if Look.GLASS else Look.INK_LINE, 7 if Look.GLASS else 10)
	for i in 3:
		var appear := clampf((win_t - 0.25 - i * 0.15) / 0.2, 0.0, 1.0)
		var c := _star_pos(i)
		Look.star(overlay, c, 38.0, Color(Look.CARD_INK, 0.18 * u))
		Look.star(overlay, c, 32.0, Color(Look.PAPER_DEEP, u))
		if i < earned and appear > 0.0:
			# each star spins in from big to its place, with a small overshoot
			var ks: float = Tween.interpolate_value(1.8, -0.8, appear, 1.0, Tween.TRANS_BACK, Tween.EASE_OUT)
			var turn := (1.0 - appear) * -1.6
			var glow := 0.0 if Game.reduce_motion else 0.5 + 0.5 * sin(t * 4.0 + i)
			Look.disc(overlay, c, 44.0, Color(Look.HONEY, 0.2 * glow * appear))
			overlay.draw_set_transform(o + c * k, turn, Vector2(k * ks, k * ks))
			Look.star(overlay, Vector2(0, 4), 39.0, Color(Look.CARD_INK, 0.5))
			Look.star(overlay, Vector2.ZERO, 39.0, Look.CARD_INK)
			Look.star(overlay, Vector2.ZERO, 33.0, Look.HONEY_DEEP)
			Look.star(overlay, Vector2(-3, -5), 15.0, Color(1, 1, 1, 0.4))
			overlay.draw_set_transform(o, 0.0, Vector2(k, k))
	# the rewards of the win, as chips
	var chips := []
	if paid > 0 and not Game.online:
		chips.append(["coin", Tr.f("+%d waiting", paid)])
	elif paid > 0:
		chips.append(["coin", "+%d" % int(round(paid * clampf((win_t - 0.8) / 0.6, 0.0, 1.0)))])
	if stitched > 0:
		chips.append(["tapestry", Tr.f("+%d stitch", stitched) if stitched == 1 else Tr.f("+%d stitches", stitched)])
	if daily and archive_day < 0 and Game.current_streak() > 1:
		chips.append(["calendar", Tr.f("%d days", Game.current_streak())])
	var widths := []
	var total := 0.0
	for ch in chips:
		var w := Look.bold().get_string_size(ch[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 64.0
		widths.append(w)
		total += w + 12.0
	var x := card.get_center().x - (total - 12.0) / 2.0
	var y := card.position.y + WIN_HEAD + 112.0
	for n in chips.size():
		var r := Rect2(x, y, widths[n], 46)
		overlay.draw_style_box(Look.card(Color(Color("#FFF8EC"), u), 23, 3, 3.0), r)
		var ic := r.position + Vector2(26, 23)
		if chips[n][0] == "coin":
			Look.coin(overlay, ic, 13)
		else:
			Look.icon(overlay, chips[n][0], ic, 26.0, Color(Look.TEAL_DEEP, u))
		overlay.draw_string(Look.bold(), r.position + Vector2(48, 32), chips[n][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(Look.INK, u))
		x += widths[n] + 12.0
	var hint_y := card.position.y + WIN_PANEL_Y - 16.0 if not chips.is_empty() else y + 32.0 # no chips: it takes their place
	overlay.draw_string(Look.font(), Vector2(card.position.x, hint_y), Tr.s("Tap a word to see what it means"),
		HORIZONTAL_ALIGNMENT_CENTER, card.size.x, 21, Color(Look.INK_SOFT, u))
	overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
