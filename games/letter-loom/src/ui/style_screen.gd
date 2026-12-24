class_name StyleScreen
extends Control
## The style shop: Purl's look, Purl's effect, the letter tiles, the board background and the map
## theme, bought with coins (2026-11-26: a full shop, rare items cost a lot and wait for a level).
## A live preview at the top wears the selection (the Map tab shows a little landscape); the
## cards scroll under five tabs; tapping a card wears an owned style or offers to buy it.
## The cards and the still part of the preview are pictures (Baked), painted again only when
## something on them changes; Purl, the weather and the celebration are drawn live on top.
## Cosmetic only. Draws and routes taps only; prices and saving live in Game/Styles.

const KINDS := ["purl", "fx", "tiles", "bg", "map"]
static var KIND_NAMES := {"purl": Tr.k("Purl"), "fx": Tr.k("Effects"), "tiles": Tr.k("Tiles"), "bg": Tr.k("Board"), "map": Tr.k("Map")}
const COLS := 2
const RANK_COLOURS := {"rare": Color("#3E8FE0"), "epic": Color("#A052E0"), "legendary": Color("#E89A12")}
const CARD_H := 104.0
const GAP := 12.0

var main: Node
var kind := "purl"
var t := 0.0
var pressed := -1
var bounce := {}                 ## card index -> seconds left of its "worn" bounce
var particles: Array = []        ## in grid coordinates
var celebrate := 0.0
var shown_coins := 0.0
var tabs: Array[Button] = []
var back: Button
var dialog: Dialog
var grid: Control                ## the scrolling cards, clipped under the tabs
var scroll := 0.0
var press_y := 0.0
var press_scroll := 0.0
var dragging := false
var cards: Baked                 ## every card of the tab, slid by the scroll
var stage: Baked                 ## title, preview panel, its tiles or its landscape
var live: Control                ## over the cards: a bouncing card, the press, sparks, the scroll bar
var live_was := false            ## something was drawn on `live` last frame
var drawn_scroll := -1.0
var calm := 0.0                  ## seconds since the preview was last drawn


func _ready() -> void:
	shown_coins = float(Game.coins)
	for k in KINDS:
		var b := Button.new()
		b.text = Tr.s(KIND_NAMES[k])
		b.add_theme_font_size_override("font_size", 22)
		b.pressed.connect(_tab.bind(k))
		add_child(b)
		tabs.append(b)
	grid = Control.new()
	grid.clip_contents = true
	grid.gui_input.connect(_grid_input)
	add_child(grid)
	cards = Baked.make(_paint_cards)
	grid.add_child(cards)
	live = Control.new()
	live.mouse_filter = Control.MOUSE_FILTER_IGNORE
	live.draw.connect(_draw_live)
	grid.add_child(live)
	stage = Baked.make(_paint_stage)
	stage.show_behind_parent = true
	add_child(stage)
	# back: a round arrow at the top left, like every app (owner, 2026-11-26)
	back = IconButton.make("back", "", func(): main.show_home(), "plum")
	add_child(back)
	resized.connect(_layout)
	_layout()
	_refresh_tabs()


func _tab(k: String) -> void:
	Sfx.play("tap")
	kind = k
	bounce.clear()
	scroll = 0.0
	_refresh_tabs()


func _refresh_tabs() -> void:
	for i in KINDS.size():
		if KINDS[i] == kind:
			tabs[i].remove_theme_stylebox_override("normal")
			tabs[i].remove_theme_stylebox_override("hover")
			tabs[i].remove_theme_stylebox_override("pressed")
			for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
				tabs[i].remove_theme_color_override(state)
		else:
			Look.soften(tabs[i])


func _layout() -> void:
	var w := minf(size.x - 32.0, 660.0)
	var x := (size.x - w) / 2.0
	var tw := (w - 4.0 * 8.0) / 5.0
	for i in tabs.size():
		tabs[i].position = Vector2(x + i * (tw + 8.0), _tabs_y())
		tabs[i].size = Vector2(tw, 70)
		tabs[i].pivot_offset = tabs[i].size / 2.0
	grid.position = Vector2(x, _tabs_y() + 88.0)
	grid.size = Vector2(w, size.y - grid.position.y - 24.0)
	live.size = grid.size
	drawn_scroll = -1.0
	back.position = Vector2(20, 38)
	back.size = Vector2(76, 76)
	back.pivot_offset = back.size / 2.0


func _preview_rect() -> Rect2:
	return Rect2(40, 150, size.x - 80, 230)


func _tabs_y() -> float:
	return _preview_rect().end.y + 22.0


func _card(i: int) -> Rect2:
	return _place(i, scroll)


func _place(i: int, scrolled: float) -> Rect2:
	var cw := (grid.size.x - 16.0) / COLS
	return Rect2((i % COLS) * (cw + 16.0), 6.0 + (i / COLS) * (CARD_H + GAP) - scrolled, cw, CARD_H)


## Height of all the cards, with room under the last ones for their shadow.
func _cards_h() -> float:
	return ceili(Styles.items(kind).size() / float(COLS)) * (CARD_H + GAP) + 24.0


## Moves at full speed while something moves (main.gd slows the game down otherwise).
func lively() -> bool:
	return dragging or celebrate > 0.0 or not bounce.is_empty() or not particles.is_empty()


func _max_scroll() -> float:
	var rows := ceili(Styles.items(kind).size() / float(COLS))
	return maxf(0.0, rows * (CARD_H + GAP) + 12.0 - grid.size.y)


func _card_at(p: Vector2) -> int:
	for i in Styles.items(kind).size():
		if _card(i).has_point(p):
			return i
	return -1


func _grid_input(event: InputEvent) -> void:
	if dialog != null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			press_y = event.position.y
			press_scroll = scroll
			dragging = false
			pressed = _card_at(event.position)
		else:
			var i := _card_at(event.position)
			if not dragging and i >= 0 and i == pressed:
				_choose(i)
			pressed = -1
			dragging = false
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		scroll = clampf(scroll + (-80.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 80.0), 0.0, _max_scroll())
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		if absf(event.position.y - press_y) > 12.0:
			dragging = true
			pressed = -1
		if dragging:
			scroll = clampf(press_scroll - (event.position.y - press_y), 0.0, _max_scroll())


func _choose(i: int) -> void:
	var item: Dictionary = Styles.items(kind)[i]
	var id: String = item["id"]
	if Game.owns(id):
		if Game.equipped(kind) != id:
			Game.buy_style(id)
			Sfx.play("tap")
		bounce[i] = 0.4
		return
	Sfx.play("tap")
	var need := Styles.level_of(id)
	if need > Game.unlocked:
		dialog = Dialog.open(self, Tr.s(item["name"]), Tr.f("A rare style: reach level %d to unlock it, then it costs %d coins.", [need, item["price"]]),
			[[Tr.s("OK"), Callable(), true]])
	elif Game.coins < int(item["price"]):
		dialog = Dialog.open(self, Tr.s(item["name"]), Tr.f("%d coins needed. Win levels and daily puzzles, open the gift chest and watch free coin videos to earn more.", item["price"]),
			[[Tr.s("OK"), Callable(), true]])
	else:
		dialog = Dialog.open(self, Tr.s(item["name"]), Tr.f("Get %s for %d coins?", [Tr.s(item["name"]), item["price"]]),
			[[Tr.f("Buy  -  %d coins", item["price"]), _buy.bind(i), false, "gold"], [Tr.s("Not now"), Callable(), true]])
	var opened := dialog
	dialog.tree_exited.connect(func():
		if dialog == opened:
			dialog = null)


func _buy(i: int) -> void:
	var item: Dictionary = Styles.items(kind)[i]
	if not Game.buy_style(item["id"]):
		Sfx.play("nope")
		return
	Sfx.play("unlock")
	Game.buzz(30)
	bounce[i] = 0.6
	celebrate = 1.2
	_interstitial_after_purchase()
	if Game.reduce_motion:
		return
	var c := _card(i).get_center()
	for k in 22:
		var a := k * TAU / 22.0
		particles.append({"p": c, "v": Vector2(cos(a), sin(a)) * randf_range(160, 340), "life": randf_range(0.5, 0.9),
			"max": 0.9, "rot": randf() * TAU, "r": randf_range(7, 12), "c": [Look.HONEY, Look.HONEY_DEEP, Color.WHITE][k % 3]})


## A paced interstitial once the celebration had a moment (as in Knotlight).
func _interstitial_after_purchase() -> void:
	if not Game.pacing.on_purchase(Game.now_s()) or not Game.ads.interstitial_ready():
		return
	await get_tree().create_timer(1.1).timeout
	if not is_inside_tree():
		return
	Game.pacing.on_full_screen_ad(Game.now_s())
	Game.ads.show_interstitial(func(): pass)


func _process(delta: float) -> void:
	t += delta
	celebrate = maxf(0.0, celebrate - delta)
	for k in bounce.keys():
		bounce[k] -= delta
		if bounce[k] <= 0.0:
			bounce.erase(k)
	for p in particles:
		p["v"] *= 1.0 - 2.5 * delta
		p["v"] += Vector2(0, 160) * delta
		p["p"] += p["v"] * delta
		p["life"] -= delta
		p["rot"] += 5.0 * delta
	particles = particles.filter(func(p): return p["life"] > 0.0)
	shown_coins = move_toward(shown_coins, float(Game.coins), maxf(40.0, absf(Game.coins - shown_coins) * 3.0) * delta)
	# what the cards show: the tab, what is worn, owned, affordable or reached, and the bouncing holes
	cards.refresh(Vector2(grid.size.x, _cards_h()), [kind, Game.equipped(kind), Game.owned_styles.size(), Game.coins, Game.unlocked, bounce.keys()])
	cards.slide_to(-scroll)
	stage.refresh(Vector2(size.x, _tabs_y()), [kind, Game.tile_style, Game.map_style, Game.high_contrast])
	var busy := pressed >= 0 or not bounce.is_empty() or not particles.is_empty()
	if busy or live_was or scroll != drawn_scroll:
		live.queue_redraw()
		drawn_scroll = scroll
	live_was = busy
	calm += delta
	if calm >= Look.CALM_S:
		calm = 0.0
		queue_redraw()


func _draw() -> void:
	var spin := absf(cos(t * 2.2)) if not Game.reduce_motion else 1.0
	draw_set_transform(Vector2(size.x / 2.0 - 40, 124), 0.0, Vector2(maxf(0.25, spin), 1.0))
	Look.coin(self, Vector2.ZERO, 14)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_string(Look.font(), Vector2(size.x / 2.0 - 18, 134), Styles.money(int(round(shown_coins))), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Look.INK)
	if kind == "map":
		_draw_map_life()
	else:
		var r := _preview_rect()
		var hop := 0.0 if Game.reduce_motion else absf(sin(t * 3.0)) * (0.7 if celebrate > 0.0 else 0.15)
		Look.purl(self, Vector2(r.end.x - 74.0, r.get_center().y + 20.0), 40.0, t, hop, 1.0 if celebrate > 0.0 else 0.5, -0.6)


func _paint_stage(ci: CanvasItem) -> void:
	ci.draw_string(Look.bold(), Vector2(0, 92), Tr.s("Style shop"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 52, Look.INK)
	if kind == "map":
		_paint_map_preview(ci)
	else:
		_paint_preview(ci)


func _paint_cards(ci: CanvasItem) -> void:
	var items := Styles.items(kind)
	for i in items.size():
		if not bounce.has(i): # a bouncing card is drawn live
			_draw_card(ci, i, items[i], _place(i, 0.0))


func _draw_live() -> void:
	var items := Styles.items(kind)
	for i in bounce:
		_draw_card(live, i, items[i], _card(i))
	if pressed >= 0 and not bounce.has(pressed):
		var shade := StyleBoxFlat.new()
		shade.bg_color = Color(Look.INK, 0.1)
		shade.set_corner_radius_all(28)
		live.draw_style_box(shade, _card(pressed))
	for p in particles:
		var k: float = p["life"] / p["max"]
		Look.spark(live, p["p"], p["r"] * (0.4 + 0.6 * sin(k * PI)), Color(p["c"], clampf(p["life"] * 2.0, 0.0, 1.0)), p["rot"])
	if _max_scroll() > 0.0: # a thin bar shows there is more below
		var frac := scroll / _max_scroll()
		var bar_h := grid.size.y * grid.size.y / (grid.size.y + _max_scroll())
		live.draw_rect(Rect2(grid.size.x - 5.0, frac * (grid.size.y - bar_h), 4.0, bar_h), Color(Look.INK, 0.2))


## What the selection looks like: two rows of tiles, the lower one lit (Purl stands beside them).
func _paint_preview(ci: CanvasItem) -> void:
	var r := _preview_rect()
	var panel := Look.card(Color("#FFFAF0"), 28, 3, 6.0)
	if Look.ART_3D:
		panel.bg_color = Color(1, 1, 1, 0.45)
		panel.border_color = Color(Look.WOOD, 0.35)
		panel.set_border_width_all(2)
	ci.draw_style_box(panel, r)
	var cell := minf(66.0, (r.size.x - 180.0) / 5.0)
	var x0 := r.position.x + 28.0
	var y0 := r.get_center().y - cell
	for row in 2:
		var word: String = ["SHINY", "STYLE"][row]
		var lit := row == 1
		for c in 5:
			var tile := Rect2(x0 + c * cell, y0 + row * cell, cell, cell).grow(-4)
			ci.draw_style_box(Look.tile_box(lit), tile)
			var fs := int(cell * 0.56)
			ci.draw_string(Look.bold(), tile.position + Vector2(0, tile.size.y * 0.5 + fs * 0.34), word[c],
				HORIZONTAL_ALIGNMENT_CENTER, tile.size.x, fs, Look.tile_ink(lit))


## The Map tab: a little landscape in the worn theme.
func _paint_map_preview(ci: CanvasItem) -> void:
	var r := _preview_rect()
	var th := Styles.find(Game.map_style)
	var ground := Color("#9DD36B").lerp(Color(String(th["ground"])), float(th["mix"]))
	var leaves: Array = th["leaf"]
	var panel := Look.card(ground, 28, 3, 6.0)
	if Look.ART_3D:
		panel.border_color = ground.darkened(0.25)
		panel.set_border_width_all(3)
	ci.draw_style_box(panel, r)
	var road := PackedVector2Array()
	for k in 13:
		var u := k / 12.0
		road.append(Vector2(lerpf(r.position.x + 30.0, r.end.x - 30.0, u), r.get_center().y + 30.0 + sin(u * 5.0) * 30.0))
	ci.draw_polyline(road, Color("#CDB57E"), 30.0, true)
	ci.draw_polyline(road, Color("#EEDDB0"), 22.0, true)
	for k in 5:
		var p := Vector2(r.position.x + 70.0 + k * (r.size.x - 140.0) / 4.0, r.position.y + 70.0 + (k % 2) * 110.0)
		ci.draw_circle(p + Vector2(8, 20), 22.0, Color(0, 0, 0, 0.12))
		ci.draw_rect(Rect2(p + Vector2(-4, 4), Vector2(8, 18)), Color("#8A5A32"))
		ci.draw_circle(p + Vector2(0, -6), 24.0, Color(String(leaves[0])))
		ci.draw_circle(p + Vector2(-5, -11), 18.0, Color(String(leaves[1])))
		ci.draw_circle(p + Vector2(-10, -17), 8.0, Color(String(leaves[2])))
	ci.draw_string(Look.bold(), r.position + Vector2(0, 40), Tr.s(th["name"]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 30, Color.WHITE)


## Its weather, and Purl on the road.
func _draw_map_life() -> void:
	var r := _preview_rect()
	var th := Styles.find(Game.map_style)
	var leaves: Array = th["leaf"]
	var tt := 0.0 if Game.reduce_motion else t
	for k in 18:
		var x := r.position.x + fmod(k * 97.0 + tt * 10.0, r.size.x)
		var y := r.position.y + fmod(k * 53.0 + tt * (30.0 + k), r.size.y)
		match String(th["weather"]):
			"snow":
				draw_circle(Vector2(x, y), 3.0, Color(1, 1, 1, 0.9))
			"leaves":
				draw_circle(Vector2(x, y), 5.0, Color(String(leaves[1])))
			"sprinkles":
				draw_line(Vector2(x, y), Vector2(x + 6, y + 4), [Color("#FF5E9C"), Color("#5CC9F5"), Color("#FFD166")][k % 3], 3.0, true)
			"fireflies":
				draw_circle(Vector2(x, y), 3.0, Color(0.95, 1.0, 0.7, 0.5 + 0.5 * sin(tt * 3.0 + k)))
			"petals":
				Look.ellipse(self, Vector2(x, y), 6.0, 3.5, [Color("#FF9FC2"), Color("#FFD6E6"), Color("#D9B8FF")][k % 3])
			"bubbles":
				Look.disc(self, Vector2(x, r.position.y + r.end.y - y), 5.0 + k % 4, Color(1, 1, 1, 0.35))
			"sand":
				draw_line(Vector2(x, y), Vector2(minf(x + 20.0, r.end.x), y - 2.0), Color(1.0, 0.95, 0.78, 0.7), 2.0, true)
			"embers":
				Look.disc(self, Vector2(x, r.position.y + r.end.y - y), 3.0, Color(1.0, 0.65, 0.25, 0.55 + 0.45 * sin(tt * 4.0 + k)))
			"stars":
				Look.spark(self, Vector2(x, y), 5.0 + 3.0 * sin(tt * 2.2 + k), Color(1.0, 0.97, 0.8, 0.9), k)
	var hop := 0.0 if Game.reduce_motion else absf(sin(t * 3.0)) * 0.2
	Look.purl(self, Vector2(r.get_center().x, r.get_center().y + 4.0), 30.0, t, hop, 0.6, 0.0)


func _draw_card(ci: CanvasItem, i: int, item: Dictionary, r: Rect2) -> void:
	var id: String = item["id"]
	var worn := Game.equipped(kind) == id
	var owned := Game.owns(id)
	var need := Styles.level_of(id)
	var locked := not owned and need > Game.unlocked
	var grow := 0.0
	if bounce.has(i) and not Game.reduce_motion:
		grow = 8.0 * sin(bounce[i] / 0.6 * PI)
	r = r.grow(grow)
	var tt := 1.3 # a still picture: the live Purl above shows the movement
	var face := Color("#FFF8EC") if not worn else Color("#FFF1CC")
	if locked:
		face = Color("#EFE6D8")
	var box := Look.card(face, 22, 3, 5.0)
	if Look.ART_3D:
		box.border_color = Look.HONEY_DEEP if worn else Color(Look.WOOD, 0.45)
		box.set_border_width_all(4 if worn else 2)
		box.border_width_bottom = 7
	ci.draw_style_box(box, r)
	if worn and not Look.ART_3D: # the worn style: a honey ring inside the ink line
		var ring := StyleBoxFlat.new()
		ring.draw_center = false
		ring.border_color = Look.HONEY_DEEP
		ring.set_border_width_all(4)
		ring.set_corner_radius_all(19)
		ci.draw_style_box(ring, r.grow(-3))
	var rank := Styles.rank_of(id)
	if rank != "" and not worn: # precious styles wear a coloured rim
		var rim := StyleBoxFlat.new()
		rim.draw_center = false
		rim.border_color = Color(RANK_COLOURS[rank], 0.55 if locked else 0.95)
		rim.set_border_width_all(3)
		rim.set_corner_radius_all(20)
		ci.draw_style_box(rim, r.grow(-2))
	var sw := Vector2(r.position.x + 52.0, r.get_center().y)
	match kind:
		"purl":
			ci.draw_circle(sw, 30.0, Styles.colour(id, "deep"))
			ci.draw_circle(sw, 27.0, Styles.colour(id, "body"))
			if item.has("pattern"):
				ci.draw_set_transform(sw)
				Look.purl_pattern(ci, 27.0, tt, Styles.colour(id, "deep"), item)
				ci.draw_set_transform(Vector2.ZERO)
			ci.draw_circle(sw + Vector2(-9, -8), 5.0, Color(1, 1, 1, 0.45))
		"fx":
			var tint := Styles.colour(id, "tint")
			ci.draw_circle(sw, 30.0, Color(tint, 0.25))
			if item["fx"] != "":
				Look.purl_fx(ci, sw + Vector2(0, 6), 17.0, tt, true, item)
			ci.draw_circle(sw + Vector2(0, 6), 14.0, Look.TEAL)
			if item["fx"] != "":
				Look.purl_fx(ci, sw + Vector2(0, 6), 17.0, tt, false, item)
		"tiles":
			var tile := Rect2(sw - Vector2(28, 28), Vector2(56, 56))
			var b := StyleBoxFlat.new()
			b.bg_color = Styles.colour(id, "face")
			b.border_color = Styles.colour(id, "edge")
			b.border_width_bottom = 5
			if not Look.ART_3D:
				b.border_color = Look.ink_of(Styles.colour(id, "edge"))
				b.set_border_width_all(3)
				b.border_width_bottom = 6
			b.set_corner_radius_all(12)
			ci.draw_style_box(b, tile)
			ci.draw_string(Look.bold(), tile.position + Vector2(0, 40), "A", HORIZONTAL_ALIGNMENT_CENTER, 56, 32, Styles.colour(id, "ink"))
		"bg":
			var sq := Rect2(sw - Vector2(28, 28), Vector2(56, 56))
			var b := StyleBoxFlat.new()
			var c0 := Styles.colour(id, "top")
			var c1 := Styles.colour(id, "bottom")
			var q := sq.grow(-3)
			ci.draw_polygon(PackedVector2Array([q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)]), PackedColorArray([c0, c0, c1, c1]))
			b.draw_center = false # the real gradient shows through the frame
			b.border_color = Styles.colour(id, "thread")
			b.set_border_width_all(4)
			b.set_corner_radius_all(14)
			ci.draw_style_box(b, sq)
			ci.draw_line(sq.position + Vector2(8, 34), sq.end - Vector2(8, 18), Styles.colour(id, "thread").darkened(0.1), 3.0, true)
		"map":
			var sq := Rect2(sw - Vector2(30, 30), Vector2(60, 60))
			var b := StyleBoxFlat.new()
			b.bg_color = Color("#9DD36B").lerp(Styles.colour(id, "ground"), float(item["mix"]))
			b.set_corner_radius_all(14)
			ci.draw_style_box(b, sq)
			var leaves: Array = item["leaf"]
			ci.draw_circle(sw + Vector2(-8, 2), 13.0, Color(String(leaves[0])))
			ci.draw_circle(sw + Vector2(10, -6), 11.0, Color(String(leaves[1])))
			if item["weather"] == "snow":
				for k in 5:
					ci.draw_circle(sw + Vector2(-20 + k * 10, -20 + (k % 2) * 8), 2.5, Color.WHITE)
	var tx := r.position.x + 96.0
	if rank != "":
		ci.draw_string(Look.bold(), Vector2(tx, r.position.y + 24.0), Tr.s(Styles.RANK_NAMES[rank]), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 104.0, 16, RANK_COLOURS[rank].darkened(0.25))
	# a long name shrinks to fit (German "Sonnenuntergang" was cut)
	var name_fs := 26
	while name_fs > 17 and Look.bold().get_string_size(Tr.s(item["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, name_fs).x > r.size.x - 104.0:
		name_fs -= 1
	ci.draw_string(Look.bold(), Vector2(tx, r.get_center().y + (2 if rank != "" else -4)), Tr.s(item["name"]), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 104.0, name_fs, Look.INK)
	var sub := Tr.s("Wearing") if worn else (Tr.s("Owned") if owned else "")
	if sub != "":
		ci.draw_string(Look.font(), Vector2(tx, r.get_center().y + 28), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 21,
			Look.TEAL_DEEP if worn else Look.INK_SOFT)
	elif locked:
		ci.draw_arc(Vector2(tx + 9, r.get_center().y + 15), 6.0, PI, TAU, 10, Look.INK_SOFT, 2.5, true)
		ci.draw_rect(Rect2(tx + 1, r.get_center().y + 15, 16, 12), Look.INK_SOFT)
		var gate := Tr.f("Level %d", need)
		ci.draw_string(Look.font(), Vector2(tx + 24, r.get_center().y + 29), gate, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Look.INK_SOFT)
		var px := tx + 24 + Look.font().get_string_size(gate, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 20.0
		var cost := Styles.money(int(item["price"]))
		if px + 13.0 + Look.font().get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x < r.end.x - 8.0: # the price too, when there is room
			Look.coin(ci, Vector2(px, r.get_center().y + 22), 8)
			ci.draw_string(Look.font(), Vector2(px + 13, r.get_center().y + 29), cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Look.INK_SOFT)
	else:
		Look.coin(ci, Vector2(tx + 11, r.get_center().y + 20), 11)
		ci.draw_string(Look.font(), Vector2(tx + 28, r.get_center().y + 29), Styles.money(int(item["price"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 21,
			Look.INK if Game.coins >= int(item["price"]) else Look.INK_SOFT)
