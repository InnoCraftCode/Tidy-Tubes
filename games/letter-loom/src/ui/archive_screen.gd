class_name ArchiveScreen
extends Control
## The last four weeks of daily puzzles as a calendar (7 x 4). Today is free; a past day is
## open once won or paid for (rewarded video or coins). Draws and routes taps only.

const COLS := 7
## Month names for the calendar and dates: translated where shown (Tr.s).
static var MONTHS := [Tr.k("Jan"), Tr.k("Feb"), Tr.k("Mar"), Tr.k("Apr"), Tr.k("May"), Tr.k("Jun"), Tr.k("Jul"),
	Tr.k("Aug"), Tr.k("Sep"), Tr.k("Oct"), Tr.k("Nov"), Tr.k("Dec")]
## A date per month, so each language puts the day where it belongs ("20 nov.").
static var DATES := [Tr.k("Jan %d"), Tr.k("Feb %d"), Tr.k("Mar %d"), Tr.k("Apr %d"), Tr.k("May %d"), Tr.k("Jun %d"),
	Tr.k("Jul %d"), Tr.k("Aug %d"), Tr.k("Sep %d"), Tr.k("Oct %d"), Tr.k("Nov %d"), Tr.k("Dec %d")]

var main: Node
var pressed := -1
var back: Button
var dialog: Dialog


## "Nov 20" for a day number (UTC days since 1970).
static func date_label(day: int) -> String:
	var d := Time.get_datetime_dict_from_unix_time(day * 86400)
	return Tr.s(DATES[int(d["month"]) - 1]) % int(d["day"])


func _ready() -> void:
	# back: a round arrow at the top left, like every app (owner, 2026-11-26)
	back = IconButton.make("back", "", func(): main.show_home(), "plum")
	add_child(back)
	resized.connect(_layout)
	_layout()
	# an anchored banner at the bottom of this quiet page (never on the map, the shop or dialogs)
	Game.ads.banner_changed.connect(_layout)
	Game.want_banner(self)
	tree_exiting.connect(func():
		Game.ads.banner_changed.disconnect(_layout)
		Game.release_banner(self))


func _layout() -> void:
	back.position = Vector2(20, 38)
	back.size = Vector2(76, 76)
	back.pivot_offset = back.size / 2.0


func _days() -> Array[int]:
	var out: Array[int] = []
	var today := Game.today()
	for i in Economy.ARCHIVE_DAYS:
		out.append(today - Economy.ARCHIVE_DAYS + 1 + i) # oldest first, today last
	return out


func _cell() -> float:
	return floorf(minf((size.x - 40.0) / COLS, 120.0))


func _grid() -> Rect2:
	var cell := _cell()
	var rows := ceili(Economy.ARCHIVE_DAYS / float(COLS))
	return Rect2((size.x - cell * COLS) / 2.0, 250.0, cell * COLS, cell * rows)


func _day_at(p: Vector2) -> int:
	var g := _grid()
	if not g.has_point(p):
		return -1
	var i := int((p.y - g.position.y) / _cell()) * COLS + int((p.x - g.position.x) / _cell())
	var days := _days()
	return days[i] if i < days.size() else -1


func _gui_input(event: InputEvent) -> void:
	if dialog != null or not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var day := _day_at(event.position)
	if event.pressed:
		pressed = day
	elif day >= 0 and day == pressed:
		_open(day)
		pressed = -1
	queue_redraw()


func _open(day: int) -> void:
	Sfx.play("tap")
	if Game.can_play_day(day):
		main.play_archive(day)
		return
	var options := []
	if Game.ads.rewarded_ready():
		options.append([Tr.s("Watch a video"), _open_by_video.bind(day), false])
	options.append([Tr.f("%d coins", Economy.ARCHIVE_PRICE), _open_by_coins.bind(day), not options.is_empty()])
	options.append([Tr.s("Not now"), _offer_closed, true])
	dialog = Dialog.open(self, date_label(day), Tr.f("Play the puzzle everyone solved that day. Its first win pays %d coins.", Economy.ARCHIVE_COINS), options)
	var opened := dialog
	dialog.tree_exited.connect(func():
		if dialog == opened:
			dialog = null)


## The day opens only from the provider's reward callback (granted once, after the SDK confirms).
func _open_by_video(day: int) -> void:
	Game.ads.show_rewarded(func(): Game.open_day(day), func(): _after_video(day))


func _after_video(day: int) -> void:
	Game.pacing.on_full_screen_ad(Game.now_s())
	if Game.can_play_day(day):
		main.play_archive(day)


func _open_by_coins(day: int) -> void:
	if Game.spend(Economy.ARCHIVE_PRICE):
		Game.open_day(day)
		main.play_archive(day)
	else:
		Sfx.play("nope")


func _offer_closed() -> void:
	if Game.pacing.on_popup_closed(Game.now_s()) and Game.ads.interstitial_ready():
		Game.pacing.on_full_screen_ad(Game.now_s())
		Game.ads.show_interstitial(func(): pass)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_string(Look.bold(), Vector2(0, 96), Tr.s("Past puzzles"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 52, Look.INK)
	draw_string(Look.font(), Vector2(0, 150), Tr.s("The daily puzzles of the last four weeks"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, Look.INK_SOFT)
	var streak := Game.current_streak()
	draw_string(Look.font(), Vector2(0, 196), Tr.f("Streak: %d day", streak) if streak == 1 else Tr.f("Streak: %d days", streak), HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, Look.INK)
	var g := _grid()
	var cell := _cell()
	var today := Game.today()
	var days := _days()
	for i in days.size():
		var day := days[i]
		var rect := Rect2(g.position + Vector2((i % COLS) * cell, (i / COLS) * cell), Vector2(cell, cell)).grow(-5)
		if day == pressed:
			rect = rect.grow(-3)
		var won := Game.day_stars(day)
		var open := Game.can_play_day(day)
		var tile := StyleBoxFlat.new()
		tile.set_corner_radius_all(int(cell * 0.18))
		tile.border_width_bottom = 5
		if day == today:
			tile.bg_color = Look.TEAL
			tile.border_color = Look.TEAL_DEEP
		elif won > 0:
			tile.bg_color = Look.HONEY
			tile.border_color = Look.HONEY_DEEP
		elif open:
			tile.bg_color = Look.TILE
			tile.border_color = Look.PAPER_DEEP.darkened(0.14)
		else:
			tile.bg_color = Color(Look.PAPER_DEEP, 0.75)
			tile.border_color = Color(Look.WOOD, 0.3)
		if Look.GLASS: # glass: a light rim, a soft lift for the days you can play
			tile.bg_color = Color(tile.bg_color, tile.bg_color.a * (0.92 if open or won > 0 else 0.6))
			tile.border_color = Color(1, 1, 1, 0.85 if open or won > 0 else 0.4)
			tile.set_border_width_all(2)
			if open or won > 0:
				tile.shadow_color = Look.GLASS_SHADOW
				tile.shadow_size = 8
				tile.shadow_offset = Vector2(0, 3)
		elif not Look.ART_3D and (open or won > 0): # drawn look: an ink line round the days you can play
			tile.border_color = Look.ink_of(tile.bg_color) if day == today or won > 0 else Look.CARD_INK
			tile.set_border_width_all(3)
			tile.border_width_bottom = 6
		draw_style_box(tile, rect)
		var d := Time.get_datetime_dict_from_unix_time(day * 86400)
		var ink := Color.WHITE if day == today else (Look.INK if open or won > 0 else Look.INK_SOFT)
		draw_string(Look.bold(), rect.position + Vector2(0, rect.size.y * 0.52), str(int(d["day"])),
			HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, int(cell * 0.32), ink)
		if int(d["day"]) == 1 or i == 0:
			draw_string(Look.font(), rect.position + Vector2(0, 20), Tr.s(MONTHS[int(d["month"]) - 1]),
				HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 15, ink)
		for s in won:
			Look.star(self, Vector2(rect.get_center().x + (s - 1) * cell * 0.19, rect.end.y - cell * 0.18), cell * 0.075, Look.INK)
