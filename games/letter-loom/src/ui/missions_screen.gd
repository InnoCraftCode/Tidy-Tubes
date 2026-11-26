class_name MissionsScreen
extends Control
## Daily missions page (night of 2026-11-27): three cards with a progress bar and a Claim button,
## then the bonus card once all three are claimed, and the time until tomorrow's missions. Claims
## need a connection (the button says "Connect" offline, as in Tidy Tubes). A quiet page: it shows
## the anchored banner, far below the buttons. Draws and routes taps only; Game keeps the state.

const CARD_H := 150.0

var main: Node
var back: IconButton
var claims: Array[Button] = []
var bonus: Button
var dialog: Dialog
var t := 0.0
var pop := {}                    ## card index -> seconds left of its "claimed" pop


func _ready() -> void:
	back = IconButton.make("back", "", func(): main.show_home(), "plum")
	add_child(back)
	for i in Missions.PER_DAY:
		var b := Button.new()
		Look.gild(b)
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(_claim.bind(i))
		add_child(b)
		claims.append(b)
	bonus = Button.new()
	Look.go(bonus)
	bonus.add_theme_font_size_override("font_size", 26)
	bonus.pressed.connect(_claim_bonus)
	add_child(bonus)
	resized.connect(_layout)
	_layout()
	Game.ads.banner_changed.connect(_layout)
	Game.want_banner(self)
	tree_exiting.connect(func():
		Game.ads.banner_changed.disconnect(_layout)
		Game.release_banner(self))


func _card(i: int) -> Rect2:
	var w := minf(size.x - 40.0, 640.0)
	return Rect2((size.x - w) / 2.0, 190.0 + i * (CARD_H + 18.0), w, CARD_H)


func _layout() -> void:
	back.position = Vector2(20, 38)
	back.size = Vector2(76, 76)
	back.pivot_offset = back.size / 2.0
	for i in claims.size():
		var r := _card(i)
		claims[i].size = Vector2(170, 64)
		claims[i].position = Vector2(r.end.x - 190.0, r.position.y + 18.0) # top right, clear of the count
		claims[i].pivot_offset = claims[i].size / 2.0
	var rb := _card(Missions.PER_DAY)
	bonus.size = Vector2(rb.size.x - 40.0, 72)
	bonus.position = Vector2(rb.position.x + 20.0, rb.position.y + 86.0)
	bonus.pivot_offset = bonus.size / 2.0


func _claim(i: int) -> void:
	if not Game.online:
		_note("Connect to collect", "Your reward waits safely. Connect to the internet to collect it.")
		return
	var paid := Game.claim_mission(i)
	if paid > 0:
		Sfx.play("coin")
		Game.buzz(20)
		pop[i] = 0.5


func _claim_bonus() -> void:
	if not Game.online:
		_note("Connect to collect", "Your reward waits safely. Connect to the internet to collect it.")
		return
	var paid := Game.claim_missions_bonus()
	if paid > 0:
		Sfx.play("unlock")
		Game.buzz(30)
		pop[Missions.PER_DAY] = 0.6


func _note(title: String, text: String) -> void:
	if dialog != null:
		return
	dialog = Dialog.open(self, title, text, [["OK", Callable(), false]])
	var opened := dialog
	dialog.tree_exited.connect(func():
		if dialog == opened:
			dialog = null)


func _process(delta: float) -> void:
	t += delta
	for k in pop.keys():
		pop[k] -= delta
		if pop[k] <= 0.0:
			pop.erase(k)
	for i in claims.size():
		var state := Game.mission_state(i)
		claims[i].visible = state == "ready"
		claims[i].text = "Claim" if Game.online else "Connect"
	var all := Game.missions_all_claimed()
	bonus.visible = all and not Game.missions_bonus
	bonus.text = ("Open the bonus  -  +%d coins" % Missions.BONUS_COINS) if Game.online else "Connect to collect"
	queue_redraw()


func _draw() -> void:
	draw_string(Look.bold(), Vector2(0, 92), "Daily missions", HORIZONTAL_ALIGNMENT_CENTER, size.x, 48, Look.INK)
	draw_string(Look.font(), Vector2(0, 140), "New missions in %s" % Gifts.clock(Missions.seconds_left(Game.unix_now())),
		HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, Look.INK_SOFT)
	var list := Game.missions_today()
	for i in list.size():
		_draw_mission(i, list[i])
	_draw_bonus()


func _box(r: Rect2, done: bool) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = Color("#FFF8EC") if not done else Color("#EAF7EF")
	b.border_color = Color(Look.WOOD, 0.4) if not done else Color(Look.TEAL, 0.6)
	b.set_border_width_all(2)
	b.border_width_bottom = 6
	b.set_corner_radius_all(24)
	b.shadow_color = Color(Look.WOOD_DARK, 0.15)
	b.shadow_size = 6
	b.shadow_offset = Vector2(0, 4)
	draw_style_box(b, r)


func _draw_mission(i: int, m: Dictionary) -> void:
	var r := _card(i)
	var state := Game.mission_state(i)
	if pop.has(i) and not Game.reduce_motion:
		r = r.grow(6.0 * sin(pop[i] / 0.5 * PI))
	_box(r, state == "claimed")
	draw_string(Look.bold(), r.position + Vector2(26, 46), m["text"], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 230.0, 26, Look.INK)
	Look.coin(self, r.position + Vector2(38, 92), 13)
	draw_string(Look.bold(), r.position + Vector2(58, 101), "+%d" % int(m["coins"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Look.HONEY_DEEP)
	# progress bar
	var goal := int(m["goal"])
	var have := Game.mission_progress(i)
	var bar := Rect2(r.position.x + 26.0, r.end.y - 34.0, r.size.x - 250.0, 16.0)
	var track := StyleBoxFlat.new()
	track.bg_color = Look.PAPER_DEEP
	track.set_corner_radius_all(8)
	draw_style_box(track, bar)
	if have > 0:
		var fill := StyleBoxFlat.new()
		fill.bg_color = Look.TEAL
		fill.set_corner_radius_all(8)
		draw_style_box(fill, Rect2(bar.position, Vector2(maxf(16.0, bar.size.x * have / float(goal)), bar.size.y)))
	draw_string(Look.font(), Vector2(bar.end.x + 12.0, bar.end.y + 2.0), "%d / %d" % [have, goal], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Look.INK_SOFT)
	if state == "claimed":
		Look.icon(self, "check", Vector2(r.end.x - 70.0, r.position.y + 50.0), 46.0, Look.TEAL)


func _draw_bonus() -> void:
	var r := _card(Missions.PER_DAY)
	r.size.y = 176.0
	var claimed := Game.missions_bonus
	if pop.has(Missions.PER_DAY) and not Game.reduce_motion:
		r = r.grow(8.0 * sin(pop[Missions.PER_DAY] / 0.6 * PI))
	_box(r, claimed)
	Look.icon(self, "chest", r.position + Vector2(56, 46), 52.0, Color.WHITE)
	var title := "Bonus collected!" if claimed else "Finish all three for a bonus chest"
	draw_string(Look.bold(), r.position + Vector2(100, 40), title, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 120.0, 24, Look.INK)
	if not bonus.visible:
		draw_string(Look.font(), r.position + Vector2(100, 72), "+%d coins and +%d hint" % [Missions.BONUS_COINS, Missions.BONUS_HINTS],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Look.INK_SOFT)
