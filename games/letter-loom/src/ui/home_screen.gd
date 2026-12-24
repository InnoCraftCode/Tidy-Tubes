class_name HomeScreen
extends Control
## The home screen IS the map (owner, 2026-11-26: "the home page must be the map"): the living
## landscape fills the screen and scrolls; over it, the star and coin pills and the settings gear
## in the sky band, and at the bottom a bar with Play (the level to play), the daily puzzle and
## the other places (past puzzles, tapestry, word book, style shop). Tapping a level on the map
## plays it too. Draws and routes taps only.
## Bottom (owner, 2026-11-26: "the bottom menu is very classic, make it like new games"): a
## floating Play pill, and under it a floating rounded tab bar of bare icons with a raised gold
## Daily button in its centre, cradled by the bar.

var main: Node
var t := 0.0
var hud_wait := 0.016            ## seconds before the HUD is drawn again (offset from the map's)
var map: MapScreen
var overlay: Control             ## HUD pills and the bottom bar, drawn over the map
var buttons: Array[Button] = []
var play_button: Button
var daily_button: Button
var nav: Array[IconButton] = []
var settings_button: IconButton
var tapestry_button: IconButton
var dialog: Dialog
var shown_coins := 0.0           ## counters roll from what the player saw last time
var shown_stars := 0.0
var seen_unlocked := 0           ## Game.unlocked when built (refresh glides on if it moved)
var preparing := false           ## built behind the splash: no entrance yet (see reveal)
var bar_top := 0.0               ## top of the bottom area (set by _layout, steady while buttons rise)
var bar := Rect2()               ## the floating tab bar
var daily_c := Vector2.ZERO      ## centre of the raised Daily button
var panes: Array[ColorRect] = []  ## glass look: the blurred map under the tab bar, then the left and right docks
var coins_button: IconButton     ## side offer: free coins for a video (capped a day)
var chest_button: IconButton     ## side offer: the gift chest, free every 3 hours
var stars_button: IconButton     ## side offer: the star chest, one every 50 stars
var missions_button: IconButton  ## side offer: today's three missions
var rush_button: IconButton      ## Word Rush, on the right under the wheel (from level 10)
var wheel_button: IconButton     ## side offer on the right: the lucky wheel


func _ready() -> void:
	seen_unlocked = Game.unlocked
	map = MapScreen.new()
	map.main = main
	map.embedded = true
	map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(map)
	if Look.GLASS: # frosted panes under the tab bar and the two docks (the HUD draws their rims)
		for i in 3:
			var fr := ColorRect.new()
			fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var m := ShaderMaterial.new()
			m.shader = Dialog.FROST
			m.set_shader_parameter("tint", Color(Look.PLUM_DEEP, 0.42))
			m.set_shader_parameter("radius", 7.0)
			fr.material = m
			add_child(fr)
			panes.append(fr)
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.draw.connect(_draw_hud)
	add_child(overlay)
	play_button = Button.new()
	play_button.add_theme_font_size_override("font_size", 40)
	play_button.add_theme_font_override("font", Look.bold())
	Look.go(play_button)
	play_button.pressed.connect(func():
		Sfx.play("tap")
		if Game.level_open(Game.unlocked):
			main.play_level(Game.unlocked)
		else:
			offer_gate(StarGates.chapter_of(Game.unlocked)))
	_refresh_play()
	add_child(play_button)
	buttons.append(play_button)
	for item in [["calendar", Tr.s("Past"), func(): main.show_archive()],
			["tapestry", Tr.s("Tapestry"), func(): main.show_tapestry()], ["book", Tr.s("Words"), func(): main.show_words()],
			["bag", Tr.s("Shop"), func(): main.show_style()]]:
		var b := IconButton.make(item[0], item[1], item[2], "flat")
		add_child(b)
		nav.append(b)
		buttons.append(b)
	var daily := IconButton.make("star_badge", "", func(): main.play_daily(), "flat")
	daily.icon_color = Color.WHITE
	daily_button = daily
	add_child(daily_button)
	buttons.append(daily_button)
	tapestry_button = nav[1]
	if Game.tapestry_to_claim():
		tapestry_button.badge = "!"
	if Game.book_words().size() > 0:
		nav[2].badge = str(mini(Game.book_words().size(), 99))
	if Game.collections_ready() > 0:
		nav[2].badge = "!"
	coins_button = IconButton.make("", "", _free_coins, "flat")
	add_child(coins_button)
	chest_button = IconButton.make("", "", _chest, "flat")
	add_child(chest_button)
	stars_button = IconButton.make("", "", _star_chest, "flat")
	add_child(stars_button)
	missions_button = IconButton.make("", "", func(): main.show_missions(), "flat")
	add_child(missions_button)
	wheel_button = IconButton.make("", "", func(): main.show_wheel(), "flat")
	add_child(wheel_button)
	rush_button = IconButton.make("", "", func(): main.play_rush(), "flat")
	add_child(rush_button)
	settings_button = IconButton.make("gear", "", _settings, "plum")
	add_child(settings_button)
	shown_coins = Game.home_coins if Game.home_coins >= 0 else float(Game.coins)
	shown_stars = Game.home_stars if Game.home_stars >= 0 else float(Game.total_stars())
	resized.connect(_layout)
	_layout()
	if not preparing:
		_enter.call_deferred()
		_offer_streak.call_deferred()


## "Play 23", or the stars the next chapter still asks for.
func _refresh_play() -> void:
	var ch := StarGates.chapter_of(Game.unlocked)
	if Game.level_open(Game.unlocked):
		play_button.text = Tr.f("Play  %d", Game.unlocked)
	else:
		play_button.text = Tr.f("Unlock  -  %d stars", StarGates.missing(ch, Game.total_stars()))


## A closed star gate: replay levels for stars, or open it now with a video or coins.
func offer_gate(chapter: int) -> void:
	if dialog != null or Game.chapter_open(chapter):
		return
	var have := Game.total_stars()
	var need := StarGates.need(chapter)
	var options := []
	if Game.ads.rewarded_ready():
		options.append([Tr.s("Open it (video)"), func(): _open_gate_by_video(chapter), false])
	options.append([Tr.f("Open it  -  %d coins", StarGates.PRICE), func(): _open_gate_by_coins(chapter), not options.is_empty()])
	options.append([Tr.s("Earn stars"), Callable(), true])
	dialog = Dialog.open(self, Tr.f("Chapter %d is locked", chapter + 1),
		Tr.f("Collect %d stars to open it: you have %d. Replay earlier levels in fewer moves to earn up to 3 stars each.", [need, have]), options)
	var opened := dialog
	dialog.tree_exited.connect(func():
		if dialog == opened:
			dialog = null)


func _open_gate_by_video(chapter: int) -> void:
	Game.ads.show_rewarded(func():
		Game.open_gate(chapter)
		_gate_opened(), func():
		Game.pacing.on_full_screen_ad(Game.now_s()))


func _open_gate_by_coins(chapter: int) -> void:
	if Game.spend(StarGates.PRICE):
		Game.open_gate(chapter)
		Sfx.play("coin")
		_gate_opened()
	else:
		Sfx.play("nope")


func _gate_opened() -> void:
	Sfx.word(2)
	_refresh_play()
	map.queue_redraw()


## Shown again after being parked while a page or a puzzle was open: what may have changed.
## The sky goes on above the safe area, beside the camera (asked by main).
func safe_top_color() -> Color:
	return map.world.sky_top_color() if map != null and map.world != null else Look.PAPER


func refresh() -> void:
	_refresh_play()
	tapestry_button.badge = "!" if Game.tapestry_to_claim() else ""
	nav[2].badge = str(mini(Game.book_words().size(), 99)) if Game.book_words().size() > 0 else ""
	if Game.collections_ready() > 0:
		nav[2].badge = "!"
	for b in nav:
		b.queue_redraw()
	if Game.unlocked != seen_unlocked: # a level was won: travel to the next one
		seen_unlocked = Game.unlocked
		map.reset_to_current()
	map.queue_redraw()


# ---------------------------------------------------------------- side offers (opt-in videos)

## Free coins: a rewarded video the player chooses, paid once the SDK confirms, capped a day.
func _free_coins() -> void:
	if dialog != null:
		return
	if Game.free_videos_left() <= 0:
		_note(Tr.s("Come back tomorrow"), Tr.s("You collected every free video for today."))
	elif not Game.online or not Game.ads.rewarded_ready():
		_note(Tr.s("No video right now"), Tr.s("Videos need a connection. Try again in a moment."))
	else:
		Game.ads.show_rewarded(func():
			Game.earn(Gifts.VIDEO_COINS)
			Game.use_free_video() # saves: count and coins together
			Sfx.play("coin"), func():
			Game.pacing.on_full_screen_ad(Game.now_s()))


## The gift chest: free every 3 hours (online), a video doubles it or opens it early.
func _chest() -> void:
	if dialog != null:
		return
	var wait := Game.chest_wait()
	var can_video := Game.online and Game.ads.rewarded_ready() and Game.free_videos_left() > 0
	if wait <= 0 and not Game.online:
		_note(Tr.s("Your gift is waiting"), Tr.s("Connect to the internet to open it."))
		return
	var options := []
	if wait <= 0:
		var amount := Game.open_chest(1)
		Sfx.play("coin")
		if can_video:
			options.append([Tr.s("Double it (video)"), func(): Game.ads.show_rewarded(func():
				Game.earn(amount)
				Game.use_free_video() # saves: count and coins together
				Sfx.play("coin"), func(): Game.pacing.on_full_screen_ad(Game.now_s())), false])
		options.append([Tr.s("Collect"), Callable(), not options.is_empty()])
		_open_dialog(Tr.s("Gift chest!"), Tr.f("You found %d coins. The next chest opens in %s.", [amount, Gifts.clock(Gifts.CHEST_EVERY_S)]), options)
		return
	if can_video:
		options.append([Tr.s("Open it now (video)"), func(): Game.ads.show_rewarded(func():
			Game.use_free_video()
			Game.open_chest(1)
			Sfx.play("coin"), func(): Game.pacing.on_full_screen_ad(Game.now_s())), false])
	options.append([Tr.s("Later"), _offer_closed if can_video else Callable(), true])
	_open_dialog(Tr.s("Gift chest"), Tr.f("A new chest opens in %s.", Gifts.clock(wait)), options)


## The star chest: opens with stars (one every 50), pays coins and a hint; waits for a connection.
func _star_chest() -> void:
	if dialog != null:
		return
	if Game.star_chests_ready() <= 0:
		_note(Tr.s("Star chest"), Tr.f("Earn %d more stars to open the next star chest. Replay levels in fewer moves for three stars.", StarChests.missing(Game.total_stars())))
	elif not Game.online:
		_note(Tr.s("Your star chest is waiting"), Tr.s("Connect to the internet to open it."))
	else:
		var amount := Game.claim_star_chest()
		Sfx.play("unlock")
		Game.buzz(30)
		_note(Tr.s("Star chest!"), Tr.f("+%d coins and +%d hint. The next one opens at %d stars.", [amount, StarChests.HINTS,
			(Game.star_chests_claimed + 1) * StarChests.EVERY]))


func _missions_done() -> int:
	var n := 0
	for i in Missions.PER_DAY:
		if Game.mission_state(i) != "open":
			n += 1
	return n


func _note(title: String, text: String) -> void:
	_open_dialog(title, text, [[Tr.s("OK"), Callable(), false]])


func _open_dialog(title: String, text: String, options: Array) -> void:
	dialog = Dialog.open(self, title, text, options)
	var opened := dialog
	dialog.tree_exited.connect(func():
		if dialog == opened:
			dialog = null)


## Shown after being prepared behind the splash: the entrance, the glide up the road, the offers.
func reveal() -> void:
	preparing = false
	map.needs_focus = true
	_enter.call_deferred()
	if Game.language == "":
		_ask_language.call_deferred()
	else:
		_offer_streak.call_deferred()


## First launch, and the first one after the update that brought the languages (2026-12-23): the
## player picks the language of the menus and the puzzles. The phone's language is the gold one;
## closing the card without a choice keeps it.
func _ask_language() -> void:
	if dialog != null:
		return
	var current := Tr.current()
	var options := []
	for pair: Array in Tr.LANGS:
		var code: String = pair[0]
		options.append([String(pair[1]), func(): _choose_language(code), code != current, "gold" if code == current else ""])
	dialog = Dialog.open(self, Tr.s("Language"), "", options, 2)
	var opened := dialog
	dialog.tree_exited.connect(func():
		if dialog == opened:
			dialog = null
		if Game.language == "":
			Game.language = Tr.current()
			Game.save())


func _choose_language(code: String) -> void:
	var changed := code != Tr.current()
	Game.set_language(code)
	Game.save()
	if changed:
		main.language_changed(false) # a fresh home screen, every caption in the new language


## Time left before the next daily puzzle, as a clock (H:MM:SS reads the same in every language).
func _next_daily_in() -> String:
	var left := 86400 - posmod(int(Time.get_unix_time_from_system()), 86400)
	return "%d:%02d:%02d" % [left / 3600, (left / 60) % 60, left % 60]


## How much of the map's scenery is recorded (0..1), for the splash's loading bar.
func progress() -> float:
	var r: Vector2i = map.world.chunks_ready()
	return 0.0 if r.y == 0 else float(r.x) / r.y


## The bar's buttons rise into place one after the other.
func _enter() -> void:
	if Game.reduce_motion:
		return
	for i in buttons.size():
		var b := buttons[i]
		var rest := b.position
		b.position.y += 60.0
		b.modulate.a = 0.0
		var tw := b.create_tween().set_parallel(true)
		tw.tween_property(b, "position:y", rest.y, 0.42).set_delay(0.08 + i * 0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "modulate:a", 1.0, 0.25).set_delay(0.08 + i * 0.05)


func _layout() -> void:
	bar = Rect2(16, size.y - 18.0 - 100.0, size.x - 32.0, 100.0)
	daily_c = Vector2(size.x / 2.0, bar.position.y + 6.0)
	var slot := bar.size.x / 5.0
	for i in nav.size(): # two tabs each side of the raised Daily button
		var k := i if i < 2 else i + 1
		nav[i].position = Vector2(bar.position.x + k * slot, bar.position.y)
		nav[i].size = Vector2(slot, bar.size.y)
	daily_button.size = Vector2(112, 112)
	daily_button.position = daily_c - Vector2(56, 56)
	var pw := minf(440.0, size.x - 96.0)
	play_button.size = Vector2(pw, 92)
	play_button.position = Vector2((size.x - pw) / 2.0, daily_c.y - 58.0 - 22.0 - 92.0)
	bar_top = play_button.position.y - 10.0
	_stack_sides()
	settings_button.position = Vector2(size.x - 90, 18)
	settings_button.size = Vector2(72, 72)
	for b in buttons + [settings_button]:
		b.pivot_offset = b.size / 2.0


const SIDE_W := 84.0               ## one side offer (its disc and its tag)
const SIDE_H := 100.0
const SIDE_STEP := 106.0
const SIDE_ZOOM := 0.84            ## the offers are drawn a little smaller than their design size


func _sides() -> Array:
	return [[[coins_button, "coins"], [chest_button, "chest"], [stars_button, "stars"], [missions_button, "missions"]],
		[[wheel_button, "wheel"], [rush_button, "rush"]]]


func _offer_shown(kind: String) -> bool:
	if kind == "coins":
		return Game.free_videos_left() > 0
	if kind == "rush":
		return Game.unlocked >= Rush.FROM_LEVEL
	return true


## The side offers stand in two tidy docks, left and right of the map, under the sky band;
## a hidden offer leaves no gap (2026-12-22).
func _stack_sides() -> void:
	var top := 196.0 + 30.0
	var sides := _sides()
	for s in 2:
		var k := 0
		for it in sides[s]:
			var b: IconButton = it[0]
			b.visible = _offer_shown(it[1])
			b.size = Vector2(SIDE_W, SIDE_H)
			b.pivot_offset = b.size / 2.0
			b.position = Vector2(18.0 if s == 0 else size.x - 18.0 - SIDE_W, top + k * SIDE_STEP)
			if b.visible:
				k += 1
	_place_panes()


## Lays the frosted panes under the tab bar and the docks (the docks follow their visible offers).
func _place_panes() -> void:
	if panes.is_empty():
		return
	_pane(panes[0], bar, 34.0)
	var sides := _sides()
	for s in 2:
		var shown: Array = (sides[s] as Array).filter(func(it): return (it[0] as IconButton).visible)
		if shown.is_empty():
			panes[s + 1].visible = false
			continue
		var first: IconButton = shown[0][0]
		var last: IconButton = shown[-1][0]
		_pane(panes[s + 1], Rect2(first.position.x - 6.0, first.position.y - 8.0, SIDE_W + 12.0, last.position.y + SIDE_H - first.position.y + 12.0), 40.0)


func _pane(p: ColorRect, r: Rect2, corner: float) -> void:
	p.visible = true
	p.position = r.position
	p.size = r.size
	var m := p.material as ShaderMaterial
	m.set_shader_parameter("rect_size", r.size)
	m.set_shader_parameter("corner", minf(corner, r.size.y / 2.0))


func _offer_streak() -> void:
	if not Game.streak_at_risk() or Game.streak_offer_shown or dialog != null:
		return
	Game.streak_offer_shown = true
	var options := []
	if Game.ads.rewarded_ready():
		options.append([Tr.s("Keep it (video)"), _save_streak_by_video, false])
	options.append([Tr.f("Keep it  -  %d coins", Economy.STREAK_SAVE_PRICE), _save_streak_by_coins, not options.is_empty()])
	options.append([Tr.s("Let it go"), _offer_closed, true])
	dialog = Dialog.open(self, Tr.s("Keep your streak?"), Tr.f("You missed yesterday's puzzle. Your %d-day streak can still be saved today.", Game.daily_streak), options)
	var opened := dialog
	dialog.tree_exited.connect(func():
		if dialog == opened:
			dialog = null)


func _offer_closed() -> void:
	if Game.pacing.on_popup_closed(Game.now_s()) and Game.ads.interstitial_ready():
		Game.pacing.on_full_screen_ad(Game.now_s())
		Game.ads.show_interstitial(func(): pass)


func _save_streak_by_video() -> void:
	Game.ads.show_rewarded(Game.save_streak, func():
		Game.pacing.on_full_screen_ad(Game.now_s())
		queue_redraw())


func _save_streak_by_coins() -> void:
	if Game.spend(Economy.STREAK_SAVE_PRICE):
		Game.save_streak()
		Sfx.play("coin")
	else:
		Sfx.play("nope")



func _settings() -> void:
	main.show_settings()


func _process(delta: float) -> void:
	t += delta
	shown_coins = move_toward(shown_coins, float(Game.coins), maxf(30.0, absf(Game.coins - shown_coins) * 2.5) * delta)
	shown_stars = move_toward(shown_stars, float(Game.total_stars()), maxf(6.0, absf(Game.total_stars() - shown_stars) * 2.5) * delta)
	Game.home_coins = shown_coins
	Game.home_stars = shown_stars
	# a finished tapestry waiting: its button wiggles every few seconds
	if Game.tapestry_to_claim() and not Game.reduce_motion:
		var wig := fmod(t, 2.6)
		tapestry_button.rotation = sin(wig * 22.0) * 0.06 * maxf(0.0, 1.0 - wig / 0.6)
	# the play button breathes gently: it is the thing to tap
	if not Game.reduce_motion and not play_button.is_pressed():
		var k := 1.0 + 0.025 * sin(t * 3.2)
		play_button.scale = Vector2(k, k)
	_stack_sides()
	hud_wait -= delta
	if hud_wait <= 0.0: # small slow movements only: 30 times a second is enough
		hud_wait = Look.CALM_S
		overlay.queue_redraw()


## The map is on the move (main.gd slows the game down otherwise).
func lively() -> bool:
	return map.pressing or map.glide_to >= 0.0 or absf(map.velocity) > 5.0 or not map.shake.is_empty()


## The two round offers on the left: free coins (a coin with a play mark) and the gift chest
## (a bouncing chest with "Open!" when ready, else its countdown).
func _draw_offers(o: Control) -> void:
	var items := []
	for side in _sides():
		var shown: Array = (side as Array).filter(func(it): return (it[0] as IconButton).visible)
		items.append_array(shown)
		if shown.is_empty() or Look.ART_3D:
			continue
		# the dock: a plum rail with an ink line behind the offers of one side
		var first: IconButton = shown[0][0]
		var last: IconButton = shown[-1][0]
		var dock := Rect2(first.position.x - 6.0, first.position.y - 8.0, SIDE_W + 12.0, last.position.y + SIDE_H - first.position.y + 12.0)
		var db := StyleBoxFlat.new()
		db.bg_color = Color(Look.PLUM, 0.18 if Look.GLASS else 0.72)
		db.border_color = Color(1, 1, 1, 0.22) if Look.GLASS else Look.INK_LINE
		db.set_border_width_all(2 if Look.GLASS else 3)
		db.set_corner_radius_all(40)
		o.draw_style_box(db, dock)
		o.draw_line(dock.position + Vector2(26, 7), Vector2(dock.end.x - 26, dock.position.y + 7), Color(1, 1, 1, 0.16), 3.0, true)
	for it in items:
		var b: IconButton = it[0]
		var kind: String = it[1]
		var c := b.position + Vector2(b.size.x / 2.0, 40.0)
		var ready := kind == "coins" or (Game.chest_wait() <= 0 if kind == "chest" else Game.star_chests_ready() > 0)
		if kind == "missions":
			ready = Game.missions_waiting()
		elif kind == "wheel":
			ready = Game.wheel_free_ready()
		elif kind == "rush":
			ready = false
		var bob := 0.0 if Game.reduce_motion or not ready else absf(sin(t * 2.6 + (0.0 if kind == "coins" else 1.4))) * -6.0
		c.y += bob
		var zoom := SIDE_ZOOM if not Look.ART_3D else 1.0
		o.draw_set_transform(c * (1.0 - zoom), 0.0, Vector2(zoom, zoom)) # everything below shrinks round the disc
		if Look.ART_3D:
			Look.disc(o, c + Vector2(0, 4), 42.0, Color(0, 0, 0, 0.18))
			Look.disc(o, c + Vector2(0, 5), 43.0, Color(0, 0, 0, 0.22))
			Look.orb(o, c, 42.0, Color("#7D5893"), Look.PLUM_DEEP)
		else: # drawn: a hard shadow, an ink ring and a cream face
			Look.disc(o, c + Vector2(0, 5), 41.0, Color(Look.PLUM_DEEP, 0.35) if Look.GLASS else Color(Look.INK_LINE, 0.55))
			Look.disc(o, c, 39.0 if Look.GLASS else 41.0, Look.edge_line())
		Look.orb(o, c, 36.0, Color.WHITE, Color("#F0DBB8"))
		if kind == "wheel":
			var spin := 0.0 if Game.reduce_motion else t * (1.6 if ready else 0.3)
			var wheel3d := Look.icon3d("wheel")
			if wheel3d != null:
				o.draw_set_transform(c, spin, Vector2(zoom, zoom))
				o.draw_texture_rect(wheel3d, Rect2(-34, -34, 68, 68), false)
				o.draw_set_transform(c * (1.0 - zoom), 0.0, Vector2(zoom, zoom))
			for k in (0 if wheel3d != null else 8):
				var a0 := spin + k * TAU / 8.0
				var pts := PackedVector2Array([c])
				for m in 5:
					var a := a0 + (TAU / 8.0) * m / 4.0
					pts.append(c + Vector2(cos(a), sin(a)) * 32.0)
				o.draw_colored_polygon(pts, WheelScreen.COLORS[k])
			if wheel3d == null:
				Look.disc(o, c, 8.0, Color.WHITE)
			o.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -26), c + Vector2(-8, -42), c + Vector2(8, -42)]), Look.BADGE)
		elif kind == "rush":
			# a stopwatch whose hand turns
			if not Look.sprite(o, "stopwatch", c + Vector2(0, -1.5), 50.0):
				o.draw_rect(Rect2(c.x - 5, c.y - 31, 10, 9), Look.PLUM_DEEP)
				Look.disc(o, c + Vector2(0, 3), 24.0, Look.PLUM_DEEP)
				Look.disc(o, c + Vector2(0, 3), 19.0, Look.HONEY)
			var ha := -PI / 2.0 if Game.reduce_motion else t * 1.5
			o.draw_line(c + Vector2(0, 3), c + Vector2(0, 3) + Vector2(cos(ha), sin(ha)) * 15.0, Look.PLUM_DEEP, 4.0, true)
		elif kind == "missions":
			Look.icon(o, "target", c + Vector2(-2, 2), 48.0, Color.WHITE)
			o.draw_arc(c, 38.0, -PI / 2.0, -PI / 2.0 + TAU * _missions_done() / float(Missions.PER_DAY), 32, Look.TEAL, 5.0, true)
		elif kind == "stars":
			# a ring fills towards the next chest; the chest glows when one is ready
			var frac := 1.0 if ready else float(Game.total_stars() % StarChests.EVERY) / StarChests.EVERY
			o.draw_arc(c, 39.0, -PI / 2.0, -PI / 2.0 + TAU * frac, 32, Look.HONEY_DEEP, 6.0, true)
			Look.icon(o, "chest_gold", c + Vector2(0, 4), 40.0, Color.WHITE)
			Look.star(o, c + Vector2(0, -20), 11.0, Look.HONEY)
		elif kind == "coins":
			Look.coin(o, c + Vector2(-4, -2), 20)
			Look.disc(o, c + Vector2(20, 18), 15.0, Look.TEAL)
			Look.icon(o, "play", c + Vector2(21, 18), 16.0, Color.WHITE)
		else:
			Look.icon(o, "chest", c, 46.0, Color.WHITE)
		Look.gloss(o, c, 36.0, 0.24)
		var label := "+%d" % Gifts.VIDEO_COINS if kind == "coins" else (Tr.s("Open!") if ready else Gifts.clock(Game.chest_wait()))
		if kind == "wheel":
			label = Tr.s("Free!") if ready else (Tr.s("Spin") if Game.wheel_video_left() > 0 else Tr.s("Tomorrow"))
		if kind == "missions":
			label = Tr.s("Claim!") if ready else (Tr.s("Done") if Game.missions_bonus else "%d/%d" % [_missions_done(), Missions.PER_DAY])
		if kind == "rush":
			label = Tr.s("Rush") if Game.rush_best == 0 else str(Game.rush_best)
		if kind == "stars":
			label = Tr.s("Open!") if ready else "%d/%d" % [Game.total_stars() % StarChests.EVERY, StarChests.EVERY]
		var offline := not Game.online and (kind == "coins" or ready)
		if offline: # as in Tidy Tubes: the reward waits for a connection
			label = Tr.s("Connect")
		var lw := Look.bold().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 22.0
		var tag := Rect2(c.x - lw / 2.0, c.y + 34.0 - bob, lw, 28)
		var tb := StyleBoxFlat.new()
		tb.bg_color = Look.TEAL if kind == "coins" else (Color("#FF7A45") if ready else Color(Look.PLUM_DEEP, 0.9))
		if offline:
			tb.bg_color = Color("#8A8F98")
		tb.set_corner_radius_all(14)
		if not Look.ART_3D:
			tb.border_color = Look.edge_line()
			tb.set_border_width_all(2 if Look.GLASS else 3)
		o.draw_style_box(tb, tag)
		o.draw_string(Look.bold(), tag.position + Vector2(0, 21), label, HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 18, Color.WHITE)
		o.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Over the map: the pills in the sky band, the offline note, the bottom bar.
func _draw_hud() -> void:
	var o := overlay
	if bar_top > 0.0:
		# the land sinks into shade under Play and the bar: what they cover reads as "behind",
		# not as half-hidden levels and stars
		var from := bar_top - 110.0
		var dark := Color(0.07, 0.16, 0.10)
		var full := minf(bar_top + 110.0, size.y) # full shade from the middle of Play down
		o.draw_polygon(PackedVector2Array([Vector2(0, from), Vector2(size.x, from), Vector2(size.x, full), Vector2(0, full)]),
			PackedColorArray([Color(dark, 0.0), Color(dark, 0.0), Color(dark, 0.72), Color(dark, 0.72)]))
		o.draw_rect(Rect2(0, full, size.x, size.y - full), Color(dark, 0.72))
	var stars_text := Styles.money(int(round(shown_stars)))
	var stars_w := Look.counter_w(stars_text, 32, 62.0, 150.0)
	Look.pill(o, Rect2(20, 22, stars_w, 62))
	var pulse := 1.0 if Game.reduce_motion else 1.0 + 0.08 * sin(t * 3.0)
	o.draw_set_transform(Vector2(54, 53), 0.0, Vector2(pulse, pulse))
	Look.icon(o, "star3d", Vector2.ZERO, 42.0, Color.WHITE)
	o.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	o.draw_string(Look.bold(), Vector2(82, 66), stars_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color.WHITE)
	var coins_text := Styles.money(int(round(shown_coins)))
	var coins_x := 20.0 + stars_w + 14.0
	Look.pill(o, Rect2(coins_x, 22, Look.counter_w(coins_text, 32, 62.0, 180.0), 62))
	var spin := absf(cos(t * 2.2)) if not Game.reduce_motion else 1.0
	o.draw_set_transform(Vector2(coins_x + 34.0, 53), 0.0, Vector2(maxf(0.25, spin), 1.0))
	Look.coin(o, Vector2.ZERO, 18)
	o.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	o.draw_string(Look.bold(), Vector2(coins_x + 62.0, 66), coins_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color.WHITE)
	if Game.pending_coins > 0 or not Game.online:
		# offline: the waiting coins, and why (just under the sky band)
		var note := Tr.f("Offline  -  %d coins waiting", Game.pending_coins) if Game.pending_coins > 0 else Tr.s("Offline: rewards wait for a connection")
		var w := Look.font().get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 32.0
		var y := map.world.sky_h + 84.0 # centred, under the "level N" pill; offers on both sides
		Look.pill(o, Rect2((size.x - w) / 2.0, y, w, 38))
		o.draw_string(Look.font(), Vector2((size.x - w) / 2.0 + 16.0, y + 26), note, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Look.HONEY)
	_draw_offers(o)
	# the floating tab bar, a soft light along its top edge
	var box := StyleBoxFlat.new()
	box.bg_color = Color(Look.PLUM_DEEP, 0.95)
	box.set_corner_radius_all(34)
	box.border_color = Color(1, 1, 1, 0.10)
	box.border_width_top = 2
	box.shadow_color = Color(0, 0, 0, 0.28)
	box.shadow_size = 18
	box.shadow_offset = Vector2(0, 6)
	if Look.GLASS: # a dark frosted bar: see-through, a faint light rim all round
		box.bg_color = Color(Look.PLUM_DEEP, 0.12)
		box.border_color = Color(1, 1, 1, 0.3)
		box.set_border_width_all(2)
		box.shadow_size = 0 # it would show through the see-through face
	elif not Look.ART_3D: # drawn look: an ink line round the bar instead of a soft glow
		box.border_color = Look.INK_LINE
		box.set_border_width_all(4)
		box.border_width_top = 4
	o.draw_style_box(box, bar)
	# the raised Daily button, cradled by the bar, with a slow turning glow while it waits
	Look.disc(o, daily_c, 64.0, Color(Look.PLUM_DEEP, 0.95))
	if not Game.daily_done() and not Game.reduce_motion:
		var glow := 0.5 + 0.5 * sin(t * 2.4)
		Look.disc(o, daily_c, 58.0 + glow * 6.0, Color(Look.HONEY, 0.25 * glow))
	if not Look.ART_3D:
		Look.disc(o, daily_c + Vector2(0, 2), 55.0 if Look.GLASS else 56.0, Look.edge_line())
	Look.disc(o, daily_c + Vector2(0, 5), 52.0, Look.HONEY_DEEP)
	if not Look.ART_3D:
		Look.disc(o, daily_c, 52.0, Look.ink_of(Look.HONEY_DEEP))
	Look.disc(o, daily_c, 49.0 if not Look.ART_3D else 52.0, Look.HONEY)
	if Look.ART_3D:
		Look.disc(o, daily_c + Vector2(-16, -20), 14.0, Color(1, 1, 1, 0.35))
	else:
		Look.gloss(o, daily_c, 49.0, 0.6)
	# today's puzzle solved: the button counts down to the next one (a new puzzle every UTC day)
	var label := _next_daily_in() if Game.daily_done() else Tr.s("Daily")
	o.draw_string(Look.bold(), Vector2(daily_c.x - 60.0, bar.position.y + 86.0), label, HORIZONTAL_ALIGNMENT_CENTER, 120.0, 19, Color(1, 1, 1, 0.92))
	if Game.daily_done(): # a green check badge at the button's edge (the star stays in the middle)
		var m := daily_c + Vector2(38, 30)
		Look.disc(o, m, 17.0, Look.edge_line())
		Look.disc(o, m, 14.0, Color("#4FB56A"))
		var pts := PackedVector2Array([m + Vector2(-7, 0), m + Vector2(-2, 5), m + Vector2(7, -5)])
		o.draw_polyline(pts, Color.WHITE, 4.0, true)
	var streak := Game.current_streak()
	if streak > 1: # the streak on a small flame-coloured tag
		var tag := Rect2(daily_c + Vector2(-30, -74), Vector2(60, 28))
		var tb := StyleBoxFlat.new()
		tb.bg_color = Color("#FF7A45")
		tb.set_corner_radius_all(14)
		if not Look.ART_3D:
			tb.border_color = Look.edge_line()
			tb.set_border_width_all(2 if Look.GLASS else 3)
		o.draw_style_box(tb, tag)
		o.draw_string(Look.bold(), tag.position + Vector2(0, 21), "%d" % streak, HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 18, Color.WHITE)
