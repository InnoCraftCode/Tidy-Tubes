class_name MapWorld
extends RefCounted
## The landscape under the map's thread (owner, 2026-11-26: "the map looks empty: objects,
## animation, beautiful gardens, birds flying, the sun rising and setting, the player must feel
## he is travelling"). Per chapter a ground and a set piece (MapScenery.biome), props from the
## page seed, a sky band with the sun or the moon, the time-of-day tint, and life: flocks of birds
## with their shadows, clouds sliding over the land faster than it (parallax), butterflies, the
## fountain, ducks, the windmill, chimney smoke, waves and a boat; lit windows, lamps and
## fireflies at night. Everything is drawn by code: the still scenery once per chunk (see "baked
## layers"), what moves every frame into the MapScreen, only what is on screen.

var sky_h := 150.0              ## height of the sky band (taller when the map is the home screen)
const GROUND := {"garden": Color("#9DD36B"), "forest": Color("#6DB65C"), "lake": Color("#8FCC6C"),
	"village": Color("#B7D97E"), "farm": Color("#C9DC86"), "coast": Color("#F0DCA6")}
const PIECE := {"garden": "fountain", "forest": "grove", "lake": "pond", "village": "hamlet",
	"farm": "windmill", "coast": "lighthouse"}
const POOLS := {
	"garden": ["flowerbed", "bush", "tree", "butterflies", "flowers", "bench", "flowerbed"],
	"forest": ["pine", "pine", "tree", "mushrooms", "log", "bush", "pine", "tree"],
	"lake": ["reeds", "tree", "rock", "bush", "flowers", "reeds"],
	"village": ["house", "house", "lamp", "tree", "fence", "flowers", "house"],
	"farm": ["field", "haystack", "fence", "tree", "flowers", "haystack", "bush"],
	"coast": ["umbrella", "palm", "starfish", "rock", "palm", "umbrella"],
}
const PETALS := [Color("#FF8FA3"), Color("#FFD166"), Color("#C38BE8"), Color("#FF9F68"), Color("#FFFFFF"), Color("#6EC6FF")]
const ROOFS := [Color("#E76F51"), Color("#5B8BD9"), Color("#9B6BC9"), Color("#D9534F"), Color("#3FA796")]
## Footprint radius of each prop (default 34): nothing overlaps the road or another prop.
const SIZE := {"field": 92.0, "house": 42.0, "palm": 36.0, "umbrella": 40.0, "flowerbed": 42.0, "tree": 32.0, "bench": 30.0}
const LEAF_DARK := Color("#3E8E41")
const LEAF := Color("#5DB04F")
const LEAF_LIGHT := Color("#8AD06A")
const WATER := Color("#5EC0E8")
const WATER_DEEP := Color("#3A9BD0")
const SAND_ROAD := Color("#EEDDB0")
const BIRD := Color("#3B2F4A")

const LIVE := 0                  ## drawing what moves, on the MapScreen, every frame
const STATIC := 1                ## recording the still scenery into a chunk, once
const LIVE_KINDS := ["butterflies", "house", "lamp"]

var ms                           ## the MapScreen: _node_pos, size, scroll, t, last_level()
var cv: CanvasItem               ## where drawing goes: the MapScreen (LIVE) or a chunk (STATIC)
var mode := LIVE
var layers: Array = []           ## Node2D containers in the plate: ground, details, road, props
## The plate (2026-12-24): the still scenery was ~600 draw calls in every frame. It is now painted
## into one picture, a little taller than the screen, that just slides with the scroll; it is
## painted again only when the scroll leaves it, or the scenery changes.
var plate: SubViewport
var plate_rect: TextureRect
var plate_scroll := 0.0          ## scroll the plate was painted at
var plate_dirty := true
var plate_paints := 0            ## how many times it was painted (tests)
const PLATE_PAD := 320.0         ## scenery painted above and below the screen
const PLATE_MAX := 4096.0        ## largest side in pixels (every OpenGL ES 3 phone does this)
var chunks := {}                 ## "layer:k" -> Node2D: chunk k covers content heights [k, k+1) * chunk_h
var chunk_h := 1280.0
var laid_out_w := -1.0           ## screen size and journey length the days and chunks were made for
var laid_out_h := -1.0
var laid_out_last := -1
var laid_out_map := ""           ## map theme the chunks were recorded with
var theme := {}                  ## the worn map theme (Styles.MAPS)
var leaf_dark := LEAF_DARK
var leaf := LEAF
var leaf_light := LEAF_LIGHT
var days := {}                   ## day (page of 60 levels) -> {props, tufts, patches, placed, pieces}, made when first seen
var flocks: Array = []           ## {x, y, vx, n, ph}
var clouds: Array = []           ## {x, y, s}
const CLOUD_ALPHA := 0.45        ## see draw_clouds
var glows: Array = []            ## [pos, radius, colour] collected while drawing, lit after the tint
var beams: Array = []            ## lighthouse lamps [pos] whose beam turns at night
var next_flock := 1.5
var last_scroll := 0.0
var rnd := RandomNumberGenerator.new()


func _init(screen) -> void:
	ms = screen
	cv = screen
	rnd.randomize()
	for k in 3:
		clouds.append({"x": rnd.randf_range(0.0, 720.0), "y": rnd.randf_range(200.0, 1200.0), "s": rnd.randf_range(0.9, 1.4)})


# ---------------------------------------------------------------- the journey: one long road
# Since 2026-11-26 the map is one continuous road (owner: no page buttons): level n stands at
# content height MARGIN_BOTTOM + (n - 1) * STEP; every 60 levels is one day of travel (dawn to
# night); every 10 levels a chapter with its landscape. Days are made when the road first shows
# them, from the same seed as before (day * 7349 + 11).

const DAY_LEVELS := MapScreen.PER_PAGE


## Content height where day p starts (half a step under its first level).
static func day_start(p: int) -> float:
	return MapScreen.MARGIN_BOTTOM + (p * DAY_LEVELS - 0.5) * MapScreen.STEP


static func day_h() -> float:
	return DAY_LEVELS * MapScreen.STEP


## Ground colour of a landscape in the worn map theme (Autumn, Winter, Candy...).
func _g(b: String) -> Color:
	var base: Color = GROUND[b]
	if theme.is_empty():
		return base
	return base.lerp(Color(String(theme["ground"])), float(theme["mix"]))


## Hills on the horizon in the worn map theme.
func _hill(base: Color) -> Color:
	if theme.is_empty():
		return base
	return base.lerp(Color(String(theme["ground"])).darkened(0.12), float(theme["mix"]))


## Landscape of chapter c (0-based over the whole journey).
static func biome_c(c: int) -> String:
	return MapScenery.biome(c / 6, c % 6)


func _last_chapter() -> int:
	return (ms.last_level() - 1) / 10


## Fraction of its day at a content height: 0 at dawn, 1 at night.
func f_of_yb(yb: float) -> float:
	var last_day: int = (ms.last_level() - 1) / DAY_LEVELS
	var p := clampi(floori((yb - day_start(0)) / day_h()), 0, last_day)
	return clampf((yb - day_start(p)) / day_h(), 0.0, 1.0)


## Fraction of the day at a screen height.
func _f_at(screen_y: float) -> float:
	return f_of_yb(_yb(screen_y))


func _sy(yb: float) -> float:
	return ms.size.y - (yb - ms.scroll)


## Content height (from the bottom of the road) of a screen y at the current scroll.
func _yb(screen_y: float) -> float:
	return ms.size.y - screen_y + ms.scroll


## On screen (LIVE); while recording a chunk (STATIC): its anchor is in that chunk, so each
## thing is recorded in exactly one chunk.
func _visible(y: float, margin := 160.0) -> bool:
	if mode == STATIC:
		return y >= 0.0 and y < ms.size.y
	return y > -margin and y < ms.size.y + margin


## Levels whose surroundings can show on screen now (or in the chunk being recorded).
func _levels() -> Vector2i:
	var step := MapScreen.STEP
	var lo := floori((ms.scroll - 320.0 - MapScreen.MARGIN_BOTTOM) / step) + 1
	var hi := ceili((ms.scroll + ms.size.y + 320.0 - MapScreen.MARGIN_BOTTOM) / step) + 1
	return Vector2i(maxi(1, lo), mini(ms.last_level(), hi))


func _chapters() -> Vector2i:
	var l := _levels()
	return Vector2i((l.x - 1) / 10, mini(_last_chapter(), (l.y - 1) / 10))


## Screen y range of chapter c (bottom, top); the first runs off the bottom, the last off the top.
func _chapter_span(c: int) -> Vector2:
	var bottom: float = ms.size.y + 10.0 if c == 0 else _sy(MapScreen.MARGIN_BOTTOM + (c * 10 - 0.5) * MapScreen.STEP)
	var top: float = -10.0 if c >= _last_chapter() else _sy(MapScreen.MARGIN_BOTTOM + (c * 10 + 9.5) * MapScreen.STEP)
	return Vector2(bottom, top)


## The props, grass and patches of day p (made once, placed for the current screen width).
func _day(p: int) -> Dictionary:
	if days.has(p):
		return days[p]
	var d := {"props": [], "tufts": [], "patches": [], "placed": [], "pieces": []}
	var rng := SeedRng.new(p * 7349 + 11)
	var base := p * DAY_LEVELS
	for ch in 6:
		var c := p * 6 + ch
		var pool: Array = POOLS[biome_c(c)]
		var lo := MapScreen.MARGIN_BOTTOM + ((base + ch * 10) - 0.5) * MapScreen.STEP
		for k in 34:
			d["props"].append({"kind": pool[rng.below(pool.size())], "level": base + ch * 10 + 1 + rng.below(10),
				"side": 1.0 if rng.below(2) == 0 else -1.0, "dx": 100.0 + rng.below(240),
				"dy": float(rng.below(130)) - 65.0, "s": 0.8 + rng.below(45) / 100.0,
				"c": PETALS[rng.below(PETALS.size())], "roof": ROOFS[rng.below(ROOFS.size())], "seed": rng.below(1000)})
		for k in 8:
			d["patches"].append({"c": c, "x": rng.below(1000) / 1000.0, "r": 60.0 + rng.below(70),
				"yb": lo + rng.below(1000) / 1000.0 * 10.0 * MapScreen.STEP})
		for k in 60:
			d["tufts"].append({"c": c, "x": rng.below(1000) / 1000.0,
				"yb": lo + rng.below(1000) / 1000.0 * 10.0 * MapScreen.STEP})
	_place(p, d)
	days[p] = d
	return d


## Where the set pieces and props of day p stand (content coordinates), nothing on the road or
## on another prop.
func _place(p: int, d: Dictionary) -> void:
	var w: float = ms.size.x
	var last: int = ms.last_level()
	for ch in 6:
		var c := p * 6 + ch
		var best := Vector2.ZERO
		var best_room := -1.0
		for i in range(c * 10 + 3, c * 10 + 9):
			var n: Vector2 = ms._node_pos(i)
			var q := Vector2(w * (0.22 if n.x > w / 2.0 else 0.78), n.y)
			var room := INF
			for j in range(maxi(1, i - 2), mini(last, i + 2) + 1):
				room = minf(room, q.distance_to(ms._node_pos(j)))
			if room > best_room:
				best_room = room
				best = q
		d["pieces"].append({"kind": PIECE[biome_c(c)], "x": best.x, "yb": _yb(best.y), "c": c})
	var placed: Array = [] # [position, radius]
	for pr in d["props"]:
		var i: int = pr["level"]
		var base: Vector2 = ms._node_pos(i)
		var s: float = pr["s"]
		var r: float = SIZE.get(pr["kind"], 34.0) * s
		var q := Vector2(clampf(base.x + pr["side"] * pr["dx"], r, w - r), base.y + pr["dy"])
		if not _clear(q, i, r):
			continue
		var free := true
		for o in placed:
			if q.distance_to(o[0]) < (r + float(o[1])) * 0.8:
				free = false
				break
		if not free:
			continue
		placed.append([q, r])
		d["placed"].append({"kind": pr["kind"], "x": q.x, "yb": _yb(q.y), "s": s, "pr": pr})


## Days that can show now (or in the chunk being recorded).
func _days_here() -> Array:
	var l := _levels()
	var out := []
	for p in range((l.x - 1) / DAY_LEVELS, (l.y - 1) / DAY_LEVELS + 1):
		out.append(_day(p))
	return out


# ---------------------------------------------------------------- baked layers (performance)
# The still scenery (ground, grass, road, bridge, trees, houses...) is recorded ONCE per chunk
# into Node2D chunks drawn behind the MapScreen and only moved when the map scrolls (owner,
# 2026-11-26: "pretty but heavy"). Only what moves is redrawn every frame (mode LIVE). A chunk is
# one screen high; each thing belongs to the chunk holding its anchor point, so nothing is drawn
# twice. Chunks are made around the screen as the road scrolls and dropped far away.

## Creates the plate behind the MapScreen and its four layers (ground, details, road, props).
func make_layers() -> void:
	plate = SubViewport.new()
	plate.disable_3d = true
	plate.gui_disable_input = true
	plate.canvas_item_default_texture_filter = ms.get_viewport().canvas_item_default_texture_filter
	plate.render_target_update_mode = SubViewport.UPDATE_DISABLED
	ms.add_child(plate)
	plate_rect = TextureRect.new()
	plate_rect.show_behind_parent = true
	plate_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate_rect.layout_direction = Control.LAYOUT_DIRECTION_LTR
	plate_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate_rect.stretch_mode = TextureRect.STRETCH_SCALE
	plate_rect.texture = plate.get_texture()
	ms.add_child(plate_rect)
	ms.move_child(plate_rect, 0)
	for k in 4:
		var n := Node2D.new()
		plate.add_child(n)
		layers.append(n)


## Forgets every day and chunk (new screen size, or the road grew by a day).
func reset() -> void:
	for key in chunks:
		var c: Node2D = chunks[key]
		c.get_parent().remove_child(c)
		c.queue_free()
	chunks.clear()
	days.clear()
	plate_dirty = true
	chunk_h = maxf(ms.size.y, 400.0)
	laid_out_w = ms.size.x
	laid_out_h = ms.size.y
	laid_out_last = ms.last_level()
	laid_out_map = Game.map_style
	theme = Styles.find(Game.map_style)
	var leaves: Array = theme.get("leaf", [])
	if leaves.size() == 3:
		leaf_dark = Color(String(leaves[0]))
		leaf = Color(String(leaves[1]))
		leaf_light = Color(String(leaves[2]))


## True when the days and chunks no longer match the screen or the road.
func stale() -> bool:
	return laid_out_w != ms.size.x or laid_out_h != ms.size.y or laid_out_last != ms.last_level() or laid_out_map != Game.map_style


## The chunks the plate shows (they reach a little over their edges), and `extra` more around.
func _k_range(extra: int) -> Vector2i:
	var lo := floori((ms.scroll - PLATE_PAD - 220.0) / chunk_h) - extra
	var hi := floori((ms.scroll + ms.size.y + PLATE_PAD + 220.0) / chunk_h) + extra
	var k_min := floori(ms._min_scroll() / chunk_h)
	var k_max := floori((ms._max_scroll() + ms.size.y) / chunk_h)
	return Vector2i(maxi(lo, k_min), mini(hi, k_max))


func _chunk(li: int, k: int) -> Node2D:
	var key := "%d:%d" % [li, k]
	if chunks.has(key):
		return chunks[key]
	var c := Node2D.new()
	c.visible = false
	c.set_meta("k", k)
	c.draw.connect(_record.bind(c, li, k))
	layers[li].add_child(c)
	chunks[key] = c
	return c


## Moves the chunks with the scroll. A chunk records itself the first time it is shown (showing
## it again would record it again, so a recorded chunk stays shown: the renderer skips what is off
## screen). Chunks on screen are shown first, then one more per frame around them, so scrolling
## on finds the road ready; chunks far away are dropped.
func place_chunks() -> void:
	var near := _k_range(0)
	var around := _k_range(2)
	var waiting: Node2D = null
	for k in range(around.x, around.y + 1):
		for li in layers.size():
			var c := _chunk(li, k)
			if not c.visible:
				if k >= near.x and k <= near.y:
					c.visible = true
					plate_dirty = true
				elif waiting == null:
					waiting = c
	if waiting != null:
		waiting.visible = true
	var far := _k_range(6)
	for key in chunks.keys():
		var c: Node2D = chunks[key]
		var k: int = c.get_meta("k")
		if k < far.x or k > far.y:
			chunks.erase(key)
			c.get_parent().remove_child(c)
			c.queue_free()
			continue
	_place_plate()


## Slides the plate with the scroll, and paints it again when it no longer covers the screen.
func _place_plate() -> void:
	if ms.size.x < 1.0 or ms.size.y < 1.0:
		return
	var tall: float = ms.size.y + PLATE_PAD * 2.0
	var px: float = ms.get_viewport().get_final_transform().get_scale().x # screen pixels per game unit
	px = minf(maxf(px, 0.1), PLATE_MAX / maxf(tall, ms.size.x))
	var want := Vector2i(ceili(ms.size.x * px), ceili(tall * px))
	if plate.size != want:
		plate.size = want
		plate_dirty = true
	if plate_dirty or absf(ms.scroll - plate_scroll) > PLATE_PAD:
		plate_dirty = false
		plate_paints += 1
		plate_scroll = ms.scroll
		plate.canvas_transform = Transform2D(0.0, Vector2(px, px), 0.0, Vector2.ZERO)
		for key in chunks:
			var c: Node2D = chunks[key]
			c.position = Vector2(0, plate_scroll - int(c.get_meta("k")) * chunk_h + PLATE_PAD)
		plate.render_target_update_mode = SubViewport.UPDATE_ONCE
	plate_rect.size = Vector2(plate.size) / px
	# whole pixels: the picture stays sharp while it slides
	plate_rect.position = Vector2(0, roundf((ms.scroll - plate_scroll - PLATE_PAD) * px) / px)


## Shows every chunk around the screen now.
func show_all_chunks() -> void:
	var around := _k_range(2)
	for k in range(around.x, around.y + 1):
		for li in layers.size():
			_chunk(li, k).visible = true


## How many chunks around the screen are recorded / all of them (for the loading bar).
func chunks_ready() -> Vector2i:
	if ms.size.y < 200.0:
		return Vector2i(0, 1)
	var around := _k_range(1)
	var done := 0
	var all := 0
	for k in range(around.x, around.y + 1):
		for li in layers.size():
			all += 1
			var key := "%d:%d" % [li, k]
			if chunks.has(key) and chunks[key].has_meta("rec"):
				done += 1
	return Vector2i(done, all)


func _record(c: Node2D, li: int, k: int) -> void:
	var saved: float = ms.scroll
	ms.scroll = k * chunk_h
	cv = c
	mode = STATIC
	match li:
		0: _ground_base()
		1: _ground_details()
		2: _road_static()
		3: _props_static()
	mode = LIVE
	cv = ms
	ms.scroll = saved
	c.set_meta("rec", true)


# ---------------------------------------------------------------- ground, road, props

func _ground_base() -> void:
	var w: float = ms.size.x
	var cs := _chapters()
	for c in range(cs.x, cs.y + 1):
		var span := _chapter_span(c)
		var top := maxf(span.y, 0.0)
		var bottom := minf(span.x, ms.size.y)
		if bottom <= top:
			continue
		cv.draw_rect(Rect2(0, top, w, bottom - top), _g(biome_c(c)))
		var edge := Color(_g(biome_c(c)).darkened(0.5), 0.16)
		var none := Color(edge, 0.0)
		cv.draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(w * 0.3, top), Vector2(w * 0.3, bottom), Vector2(0, bottom)]), PackedColorArray([edge, none, none, edge]))
		cv.draw_polygon(PackedVector2Array([Vector2(w * 0.7, top), Vector2(w, top), Vector2(w, bottom), Vector2(w * 0.7, bottom)]), PackedColorArray([none, edge, edge, none]))


func _ground_details() -> void:
	var w: float = ms.size.x
	var cs := _chapters()
	for c in range(cs.x, mini(cs.y, _last_chapter() - 1) + 1): # soft blend into the next landscape
		var y := _chapter_span(c).y
		if not _visible(y):
			continue
		var b := biome_c(c)
		var nb := biome_c(c + 1)
		cv.draw_polygon(PackedVector2Array([Vector2(0, y - 90), Vector2(w, y - 90), Vector2(w, y + 90), Vector2(0, y + 90)]),
			PackedColorArray([_g(nb), _g(nb), _g(b), _g(b)]))
	for d in _days_here():
		for pa in d["patches"]:
			var py := _sy(pa["yb"])
			var pr: float = pa["r"]
			if not _visible(py, pr):
				continue
			var pb := biome_c(pa["c"])
			var pc: Color = _g(pb).darkened(0.06) if pb != "coast" else Color("#E8CF92")
			Look.glow(cv, Vector2(pa["x"] * w, py + pr * 0.25), pr * 1.9, pr * 1.1, Color(pc.darkened(0.12), 0.55))
			Look.glow(cv, Vector2(pa["x"] * w + pr * 0.3, py - pr * 0.25), pr * 1.5, pr * 0.85, Color(pc.lightened(0.22), 0.6))
			continue
			_ell(Vector2(pa["x"] * w + pr * 0.5, py - pr * 0.2), pr * 0.8, pr * 0.5, pc.lightened(0.05))
		# grass tufts, wheat strokes or sand dots
		for tf in d["tufts"]:
			var y := _sy(tf["yb"])
			if not _visible(y, 20.0):
				continue
			var b := biome_c(tf["c"])
			var p := Vector2(tf["x"] * w, y)
			if b == "coast":
				Look.disc(cv, p, 2.0, Color("#D8BE84"))
				Look.disc(cv, p + Vector2(6, 3), 1.5, Color("#D8BE84"))
			else:
				var g: Color = _g(b).darkened(0.16)
				if Look.sprite(cv, "tuft", p + Vector2(0, -6), 20.0, Look.tint(_g(b).darkened(0.2))):
					continue
				cv.draw_line(p, p + Vector2(-4, -9), g, 2.0, true)
				cv.draw_line(p, p + Vector2(0, -11), g, 2.0, true)
				cv.draw_line(p, p + Vector2(4, -9), g, 2.0, true)
	for c in range(cs.x, cs.y + 1):
		match biome_c(c):
			"coast":
				_sea(_chapter_span(c))
			"lake":
				_river(c)


## What moves on the ground: foam, waves and the boat at sea, the river's current.
func draw_ground_live() -> void:
	var cs := _chapters()
	for c in range(cs.x, cs.y + 1):
		var span := _chapter_span(c)
		if span.x < -200.0 or span.y > ms.size.y + 200.0:
			continue
		match biome_c(c):
			"coast":
				_sea(span)
			"lake":
				_river(c)


## The road under the thread: a sandy trail through every landscape. A chunk draws the stretches
## that start on its levels; they meet under the level nodes, which hide the joint.
func _road_static() -> void:
	var pts := PackedVector2Array()
	var l := _levels()
	for i in range(l.x, mini(l.y, ms.last_level() - 1) + 1):
		var a: Vector2 = ms._node_pos(i)
		if not _visible(a.y):
			_flush_road(pts)
			pts = PackedVector2Array()
			continue
		var b: Vector2 = ms._node_pos(i + 1)
		var mid := (a + b) / 2.0 + Vector2((b.y - a.y) * 0.12, 0)
		for k in 9:
			var u := k / 8.0
			if k > 0 or pts.is_empty():
				pts.append(a.lerp(mid, u).lerp(mid.lerp(b, u), u))
	_flush_road(pts)
	var cs := _chapters()
	for c in range(cs.x, cs.y + 1): # the lake bridge, over the road so the thread crosses the river on it
		if biome_c(c) == "lake":
			var rc := _river_cross(c)
			var at: Vector2 = rc[0]
			if _visible(at.y):
				_bridge(at, rc[1])


func _flush_road(pts: PackedVector2Array) -> void:
	if pts.size() < 2:
		return
	var low := PackedVector2Array()
	for q in pts:
		low.append(q + Vector2(0, 6))
	cv.draw_polyline(low, Color(0, 0, 0, 0.1), 52.0, true)
	cv.draw_polyline(low, Color("#B39A62"), 46.0, true)
	cv.draw_polyline(pts, Color("#CDB57E"), 46.0, true)
	cv.draw_polyline(pts, SAND_ROAD, 36.0, true)
	cv.draw_polyline(pts, Color(1, 1, 1, 0.16), 20.0, true)


## A point is free when it keeps away from the nodes and the road around level i.
func _clear(p: Vector2, i: int, r: float) -> bool:
	var last: int = ms.last_level()
	for j in range(maxi(1, i - 1), mini(last, i + 1) + 1):
		var n: Vector2 = ms._node_pos(j)
		if p.distance_to(n) < r + 62.0:
			return false
		if j < last:
			var m: Vector2 = (n + ms._node_pos(j + 1)) / 2.0
			if p.distance_to(m) < r + 40.0:
				return false
	return true


## Still props, recorded in a chunk: windows and lamps are lit by the hour at their own place.
func _props_static() -> void:
	for d in _days_here():
		for pc in d["pieces"]:
			var p := Vector2(pc["x"], _sy(pc["yb"]))
			if _visible(p.y):
				_piece(pc["kind"], p, 0.0, MapScenery.night(_f_at(p.y)), pc["c"])
		var near_last: Array = [] # far objects first, so the nearest one is drawn over the others
		for pp in d["placed"]:
			var p := Vector2(pp["x"], _sy(pp["yb"]))
			if _visible(p.y):
				near_last.append([p.y, pp])
		near_last.sort_custom(func(a, b): return a[0] < b[0])
		for item in near_last:
			var pp: Dictionary = item[1]
			var p := Vector2(pp["x"], item[0])
			_prop(pp["kind"], p, pp["s"], pp["pr"], 0.0, MapScenery.night(_f_at(p.y)))


## What moves among the props (butterflies, water, ducks, sails, smoke) and the night glows.
func draw_props_live() -> void:
	glows.clear()
	beams.clear()
	var t: float = ms.t
	var night := MapScenery.night(_f_at(ms.size.y * 0.5))
	for d in _days_here():
		for pc in d["pieces"]:
			var p := Vector2(pc["x"], _sy(pc["yb"]))
			if _visible(p.y, 200.0):
				_piece(pc["kind"], p, t, night, pc["c"])
		for pp in d["placed"]:
			if not LIVE_KINDS.has(pp["kind"]):
				continue
			var p := Vector2(pp["x"], _sy(pp["yb"]))
			if _visible(p.y, 100.0):
				_prop(pp["kind"], p, pp["s"], pp["pr"], t, night)


func update(delta: float) -> void:
	var dscroll: float = ms.scroll - last_scroll
	last_scroll = ms.scroll
	var w: float = ms.size.x
	var h: float = ms.size.y
	# clouds fly above the land: they slide faster than it when the map scrolls (parallax)
	for c in clouds:
		c["y"] += dscroll * 1.45
		if not Game.reduce_motion:
			c["x"] += delta * 14.0
		if c["x"] > w + 220.0:
			c["x"] = -220.0
		if c["y"] > h + 260.0:
			c["y"] = -200.0
			c["x"] = rnd.randf_range(0.0, w)
		elif c["y"] < -260.0:
			c["y"] = h + 200.0
			c["x"] = rnd.randf_range(0.0, w)
	# flocks of birds by day
	for f in flocks:
		f["x"] += f["vx"] * delta
		f["y"] += dscroll * 1.15
	flocks = flocks.filter(func(f): return f["x"] > -260.0 and f["x"] < w + 260.0 and f["y"] > -200.0 and f["y"] < h + 200.0)
	next_flock -= delta
	if next_flock <= 0.0:
		next_flock = rnd.randf_range(5.0, 9.0)
		if not Game.reduce_motion and MapScenery.night(_f_at(h * 0.5)) < 0.5 and flocks.size() < 2:
			var right := rnd.randi() % 2 == 0
			flocks.append({"x": -120.0 if right else w + 120.0, "y": rnd.randf_range(sky_h + 120.0, h - 320.0),
				"vx": rnd.randf_range(80.0, 120.0) * (1.0 if right else -1.0), "n": 3 + rnd.randi() % 3, "ph": rnd.randf() * TAU})


func _prop(kind: String, p: Vector2, s: float, pr: Dictionary, t: float, night: float) -> void:
	var seed: int = pr["seed"]
	var c: Color = pr["c"]
	if mode == LIVE: # only the parts that move or glow
		match kind:
			"butterflies":
				if night < 0.5:
					for k in 2:
						var q := p + Vector2(cos(t * 0.9 + seed + k * 3.0) * 34, sin(t * 1.3 + seed + k * 2.0) * 22 - 14) * s
						_butterfly(q, s, t * 14.0 + k, PETALS[(seed + k * 3) % PETALS.size()])
			"house":
				_house(p, s, pr["roof"], t, seed, night)
			"lamp":
				glows.append([p + Vector2(0, -38) * s, 30.0 * s, Color("#FFD27A")])
		return
	match kind:
		"tree":
			_tree(p, s, t, seed)
		"pine":
			_pine(p, s, t, seed)
		"bush":
			_shadow(p + Vector2(4, 8) * s, 26 * s, 12 * s)
			if not Look.sprite(cv, "bush", p + Vector2(0, -2) * s, 54 * s, Look.tint(leaf)):
				for k in 3:
					Look.disc(cv, p + Vector2(-12 + k * 12, -2 + absf(k - 1) * 4) * s, 13 * s, leaf_dark if k != 1 else leaf)
				Look.disc(cv, p + Vector2(-4, -8) * s, 5 * s, leaf_light)
			Look.disc(cv, p + Vector2(8, 2) * s, 2.5 * s, c)
			Look.disc(cv, p + Vector2(-10, 4) * s, 2.5 * s, c)
		"flowers":
			for k in 5:
				var q := p + Vector2(cos(k * 1.9 + seed) * 16, sin(k * 2.3 + seed) * 10) * s
				_flower(q, 5.0 * s, PETALS[(seed + k) % PETALS.size()])
		"flowerbed":
			_shadow(p + Vector2(0, 4), 42 * s, 24 * s)
			_ell(p, 40 * s, 22 * s, Color("#F4F1E6"))
			_ell(p, 34 * s, 17 * s, Color("#8B5E3C"))
			for row in 3:
				for k in 5:
					var q := p + Vector2(-24 + k * 12, -8 + row * 8) * s
					_flower(q, 3.6 * s, PETALS[(seed + row * 2 + k) % PETALS.size()])
		"butterflies":
			_flower(p, 5.0 * s, c)
		"bench":
			_shadow(p + Vector2(4, 10), 30 * s, 8 * s)
			if Look.sprite(cv, "bench", p + Vector2(0, 2) * s, 60 * s):
				return
			cv.draw_rect(Rect2(p + Vector2(-28, -6) * s, Vector2(56, 8) * s), Color("#A0703F"))
			cv.draw_rect(Rect2(p + Vector2(-28, 4) * s, Vector2(56, 8) * s), Color("#B98A5A"))
			cv.draw_rect(Rect2(p + Vector2(-24, 12) * s, Vector2(5, 8) * s), Color("#6B4A2B"))
			cv.draw_rect(Rect2(p + Vector2(19, 12) * s, Vector2(5, 8) * s), Color("#6B4A2B"))
		"mushrooms":
			if Look.sprite(cv, "mushrooms", p + Vector2(0, 2) * s, 46 * s):
				return
			for k in 3:
				var q := p + Vector2(-14 + k * 14, (k % 2) * 6) * s
				var r := (8.0 + (k % 2) * 3.0) * s
				cv.draw_rect(Rect2(q + Vector2(-2.5 * s, 0), Vector2(5 * s, r)), Color("#F4ECDC"))
				Look.disc(cv, q, r, Color("#E2493B"))
				Look.disc(cv, q + Vector2(-r * 0.4, -r * 0.3), r * 0.22, Color.WHITE)
				Look.disc(cv, q + Vector2(r * 0.35, -r * 0.1), r * 0.16, Color.WHITE)
		"log":
			_shadow(p + Vector2(3, 8), 34 * s, 9 * s)
			if Look.sprite(cv, "log", p, 64 * s):
				return
			cv.draw_rect(Rect2(p + Vector2(-30, -9) * s, Vector2(60, 18) * s), Color("#8A5A32"))
			Look.disc(cv, p + Vector2(30, 0) * s, 9 * s, Color("#D9A86C"))
			cv.draw_arc(p + Vector2(30, 0) * s, 5 * s, 0, TAU, 12, Color("#A97A45"), 1.5, true)
			Look.disc(cv, p + Vector2(-8, -12) * s, 4 * s, leaf)
		"reeds":
			for k in 5:
				var sway := sin(k + seed) * 3.0
				var top := p + Vector2(-12 + k * 6 + sway, -30 - (k % 2) * 6) * s
				cv.draw_line(p + Vector2(-12 + k * 6, 0) * s, top, Color("#4F8F3A"), 2.0 * s, true)
				if k % 2 == 0:
					cv.draw_line(top, top + Vector2(0, 9) * s, Color("#7A4E2A"), 4.0 * s, true)
		"rock":
			_shadow(p + Vector2(4, 6) * s, 22 * s, 9 * s)
			if not Look.sprite(cv, "rock", p, 44 * s):
				_ell(p, 20 * s, 14 * s, Color("#9AA0A6"))
				_ell(p + Vector2(-5, -4) * s, 8 * s, 5 * s, Color("#BFC4C9"))
		"house":
			_house(p, s, pr["roof"], t, seed, night)
		"lamp":
			if Look.sprite(cv, "lamp", p + Vector2(0, -19) * s, 15 * s):
				if night > 0.3:
					Look.glow(cv, p + Vector2(0, -37) * s, 9 * s, 9 * s, Color("#FFE9A8"))
				return
			cv.draw_rect(Rect2(p + Vector2(-2, -34) * s, Vector2(4, 36) * s), Color("#4A4A55"))
			Look.disc(cv, p + Vector2(0, -38) * s, 7 * s, Color("#FFE9A8") if night > 0.3 else Color("#E8E2CF"))
		"fence":
			if Look.sprite(cv, "fence", p + Vector2(2, -4) * s, 72 * s):
				return
			for k in 4:
				cv.draw_rect(Rect2(p + Vector2(-30 + k * 20, -14) * s, Vector2(5, 20) * s), Color("#C9A26B"))
			cv.draw_rect(Rect2(p + Vector2(-30, -10) * s, Vector2(65, 4) * s), Color("#B08850"))
			cv.draw_rect(Rect2(p + Vector2(-30, -2) * s, Vector2(65, 4) * s), Color("#B08850"))
		"field":
			_field(p, s, seed)
		"haystack":
			_shadow(p + Vector2(5, 10) * s, 24 * s, 9 * s)
			if not Look.sprite(cv, "haystack", p + Vector2(0, -5) * s, 42 * s):
				Look.disc(cv, p, 20 * s, Color("#E3B94F"))
				cv.draw_rect(Rect2(p + Vector2(-20, 0) * s, Vector2(40, 10) * s), Color("#E3B94F"))
				for k in 4:
					cv.draw_line(p + Vector2(-14 + k * 9, -10) * s, p + Vector2(-12 + k * 9, 8) * s, Color("#C99A35"), 1.5, true)
		"umbrella":
			_shadow(p + Vector2(8, 10) * s, 30 * s, 12 * s)
			if Look.icon3d("umbrella_a") != null:
				cv.draw_rect(Rect2(p + Vector2(18, 16) * s, Vector2(30, 14) * s), Color("#5B8BD9"))
				Look.sprite(cv, "umbrella_b", p + Vector2(0, -14) * s, 78 * s)
				Look.sprite(cv, "umbrella_a", p + Vector2(0, -14) * s, 78 * s, Look.tint(c))
				return
			for k in 8:
				var a0 := k * TAU / 8.0
				cv.draw_colored_polygon(PackedVector2Array([p, p + Vector2(cos(a0), sin(a0)) * 26 * s, p + Vector2(cos(a0 + TAU / 8.0), sin(a0 + TAU / 8.0)) * 26 * s]),
					c if k % 2 == 0 else Color.WHITE)
			Look.disc(cv, p, 3 * s, Color("#6B4A2B"))
			cv.draw_rect(Rect2(p + Vector2(18, 16) * s, Vector2(30, 14) * s), Color("#5B8BD9")) # a towel
		"palm":
			_shadow(p + Vector2(14, 14) * s, 30 * s, 10 * s)
			if Look.sprite(cv, "palm", p + Vector2(2, 6) * s, 66 * s):
				return
			cv.draw_line(p + Vector2(0, 26) * s, p, Color("#9C6B3C"), 6.0 * s, true)
			for k in 6:
				var a := k * TAU / 6.0 + sin(seed) * 0.05
				var tip := p + Vector2(cos(a), sin(a) * 0.7) * 32 * s
				cv.draw_line(p, tip, Color("#3E9A55"), 7.0 * s, true)
				cv.draw_line(p, tip.lerp(p, 0.15), Color("#6CC46A"), 3.0 * s, true)
			Look.disc(cv, p, 5 * s, Color("#7A5230"))
		"starfish":
			var pts := PackedVector2Array()
			for k in 10:
				var a := k * PI / 5.0 - PI / 2.0 + seed
				pts.append(p + Vector2(cos(a), sin(a)) * (11.0 if k % 2 == 0 else 4.5) * s)
			cv.draw_colored_polygon(pts, Color("#FF8A5C"))


## A chapter's set piece. STATIC draws what stands still, LIVE what moves (water, ducks, sails,
## smoke, butterflies) and registers the night glows.
func _piece(kind: String, p: Vector2, t: float, night: float, ch: int) -> void:
	var still := mode != LIVE
	var moving := mode != STATIC
	match kind:
		"fountain":
			# a formal garden: hedge ring, four flower beds, a stone fountain with leaping water
			if still:
				_ell(p, 92, 62, Color("#4E9A45"))
				_ell(p, 84, 55, Color("#E9E2CC"))
				for k in 4:
					var a := k * TAU / 4.0 + PI / 4.0
					var q := p + Vector2(cos(a) * 58, sin(a) * 36)
					_ell(q, 22, 13, Color("#8B5E3C"))
					for m in 5:
						_flower(q + Vector2(-12 + m * 6, (m % 2) * 4 - 2), 3.5, PETALS[(k + m) % PETALS.size()])
				if not Look.sprite(cv, "fountain", p + Vector2(0, -4), 72.0):
					Look.disc(cv, p, 34, Color("#C9C3B0"))
					Look.disc(cv, p, 29, WATER)
					Look.disc(cv, p, 8, Color("#E9E2CC"))
			if moving:
				if not Game.reduce_motion:
					for k in 2:
						var u := fmod(t * 0.6 + k * 0.5, 1.0)
						cv.draw_arc(p, 8.0 + u * 20.0, 0, TAU, 24, Color(1, 1, 1, 0.5 * (1.0 - u)), 2.0, true)
				for k in 8: # droplets leaping out and falling back
					var u := fmod(t * 0.9 + k / 8.0, 1.0)
					var a := k * TAU / 8.0
					var q := p + Vector2(cos(a), sin(a) * 0.7) * u * 22.0 + Vector2(0, -sin(u * PI) * 16.0)
					Look.disc(cv, q, 2.4, Color(1, 1, 1, 0.85))
				if night < 0.5:
					_butterfly(p + Vector2(cos(t * 0.7) * 70, sin(t * 1.1) * 30 - 30), 1.0, t * 13.0, Color("#FFD166"))
		"grove":
			if still:
				for k in 5:
					var a := k * TAU / 5.0
					var q := p + Vector2(cos(a) * 52, sin(a) * 34)
					if k % 2 == 0:
						_pine(q, 1.15, t, k)
					else:
						_tree(q, 1.1, t, k)
				_tree(p, 1.35, t, 9)
				var deer := p + Vector2(70, 46)
				_ell(deer, 16, 8, Color("#B07A48"))
				Look.disc(cv, deer + Vector2(14, -6), 6, Color("#B07A48"))
				cv.draw_line(deer + Vector2(16, -11), deer + Vector2(20, -19), Color("#7A5230"), 2.0, true)
		"pond":
			if still:
				_ell(p + Vector2(0, 6), 90, 56, Color(0, 0, 0, 0.08))
				_ell(p, 88, 54, Color("#7FBF5E"))
				_ell(p, 80, 48, WATER_DEEP)
				_ell(p + Vector2(-6, -4), 70, 40, WATER)
				for k in 3: # lily pads
					var q := p + Vector2(-40 + k * 34, (k % 2) * 18 - 6)
					Look.disc(cv, q, 9, Color("#4FA34A"))
					if k == 1:
						_flower(q + Vector2(2, -2), 3.5, Color("#FF8FA3"))
				for k in 4:
					_reed(p + Vector2(70 + k * 6, 20 - k * 8), t, k)
			if moving:
				for k in 2: # ducks paddling round
					var a := t * 0.35 + k * PI
					var q := p + Vector2(cos(a) * 46, sin(a) * 22)
					var dir := Vector2(-sin(a), cos(a) * 0.5).normalized()
					cv.draw_arc(q - dir * 14.0, 8.0, 0, TAU, 12, Color(1, 1, 1, 0.35), 1.5, true)
					if Look.icon3d("duck") != null:
						cv.draw_set_transform(q + Vector2(0, -4), 0.0, Vector2(1.0 if dir.x >= 0.0 else -1.0, 1.0))
						Look.sprite(cv, "duck", Vector2.ZERO, 30.0)
						cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
						continue
					_ell(q, 11, 7, Color.WHITE)
					Look.disc(cv, q + dir * 9.0 + Vector2(0, -3), 5, Color.WHITE)
					Look.disc(cv, q + dir * 14.0 + Vector2(0, -3), 2.5, Color("#FFA53A"))
					Look.disc(cv, q + dir * 10.0 + Vector2(0, -5), 1.2, Look.INK)
		"hamlet":
			if still:
				_ell(p, 96, 58, Color("#D8C9A3")) # a little square
				_ell(p, 90, 52, Color("#E7DCBF"))
				var well := p + Vector2(-58, 34)
				if not Look.sprite(cv, "well", well + Vector2(0, -10), 36.0):
					Look.disc(cv, well, 14, Color("#9AA0A6"))
					Look.disc(cv, well, 9, WATER_DEEP)
					cv.draw_line(well + Vector2(-14, -16), well + Vector2(14, -16), Color("#8A5A32"), 4.0, true)
			_house(p + Vector2(-46, -22), 1.05, ROOFS[ch % ROOFS.size()], t, ch, night)
			_house(p + Vector2(42, -26), 0.95, ROOFS[(ch + 2) % ROOFS.size()], t, ch + 3, night)
			_house(p + Vector2(0, 30), 1.0, ROOFS[(ch + 4) % ROOFS.size()], t, ch + 5, night)
		"windmill":
			if still:
				_field(p + Vector2(0, 52), 1.15, ch)
				_shadow(p + Vector2(10, 30), 34, 12)
				if not Look.sprite(cv, "windmill", p + Vector2(0, -12), 46.0):
					cv.draw_colored_polygon(PackedVector2Array([p + Vector2(-22, 30), p + Vector2(22, 30), p + Vector2(14, -34), p + Vector2(-14, -34)]), Color("#F2E6D0"))
					cv.draw_colored_polygon(PackedVector2Array([p + Vector2(-18, -32), p + Vector2(18, -32), p + Vector2(0, -54)]), Color("#C0504D"))
					cv.draw_rect(Rect2(p + Vector2(-6, 12), Vector2(12, 18)), Color("#8A5A32"))
			if moving:
				var hub := p + Vector2(0, -32)
				var rot := 0.0 if Game.reduce_motion else t * 1.1
				for k in 4:
					var a := rot + k * PI / 2.0
					var dir := Vector2(cos(a), sin(a))
					var side := Vector2(-dir.y, dir.x)
					var q0 := hub + dir * 8.0
					var q1 := hub + dir * 62.0
					cv.draw_colored_polygon(PackedVector2Array([q0, q1, q1 + side * 13.0, q0 + side * 13.0]), Color(1, 1, 1, 0.92))
					cv.draw_line(q0, q1, Color("#8A5A32"), 3.0, true)
					for m in 4:
						var r := 0.25 + m * 0.22
						cv.draw_line(hub + dir * 62.0 * r, hub + dir * 62.0 * r + side * 13.0, Color("#C9B79A"), 1.2, true)
				Look.disc(cv, hub, 6, Color("#6B4A2B"))
		"lighthouse":
			if still:
				_shadow(p + Vector2(12, 40), 30, 10)
				_ell(p + Vector2(0, 40), 46, 16, Color("#9AA0A6")) # its rock
				if not Look.sprite(cv, "lighthouse", p + Vector2(0, -16), 40.0):
					for k in 4:
						var y0 := 36.0 - k * 18.0
						var wb := 18.0 - k * 2.0
						cv.draw_colored_polygon(PackedVector2Array([p + Vector2(-wb, y0), p + Vector2(wb, y0), p + Vector2(wb - 2, y0 - 18), p + Vector2(-wb + 2, y0 - 18)]),
							Color("#E2493B") if k % 2 == 0 else Color.WHITE)
					cv.draw_rect(Rect2(p + Vector2(-12, -54), Vector2(24, 16)), Color("#FFE9A8") if night > 0.3 else Color("#BFE6FF"))
					cv.draw_colored_polygon(PackedVector2Array([p + Vector2(-15, -54), p + Vector2(15, -54), p + Vector2(0, -68)]), Color("#3B2F4A"))
			if moving:
				glows.append([p + Vector2(0, -46), 46.0, Color("#FFE38A")])
				beams.append(p + Vector2(0, -46))


# ---------------------------------------------------------------- landscape pieces

## The sea along the left of the shore chapter: the water is still (recorded), the foam, the
## waves and the boat move.
func _sea(span: Vector2) -> void:
	var t: float = ms.t
	var top := maxf(span.y, 0.0 if mode == STATIC else -40.0)
	var bottom := minf(span.x, ms.size.y if mode == STATIC else ms.size.y + 40.0)
	if bottom - top < 2.0:
		return
	var sea := PackedVector2Array()
	var foam := PackedVector2Array()
	var y := top
	sea.append(Vector2(0, top))
	while true:
		var yb: float = ms.size.y - y + ms.scroll
		var x := 74.0 + sin(yb * 0.018) * 14.0
		sea.append(Vector2(x, y))
		foam.append(Vector2(x + 3.0 + sin(t * 2.0 + yb * 0.05) * 3.0, y))
		if y >= bottom:
			break
		y = minf(y + 16.0, bottom)
	sea.append(Vector2(0, bottom))
	if mode == STATIC:
		cv.draw_colored_polygon(sea, WATER)
		return
	cv.draw_polyline(foam, Color(1, 1, 1, 0.8), 4.0, true)
	# wave lines out at sea and a boat bobbing along the shore
	for k in 6:
		var wy := top + fmod(k * 97.0 + 30.0, maxf(bottom - top, 1.0))
		var wx := 18.0 + fmod(k * 23.0, 30.0) + sin(t + k) * 4.0
		cv.draw_arc(Vector2(wx, wy), 8.0, PI * 1.1, PI * 1.9, 6, Color(1, 1, 1, 0.55), 2.0, true)
	var mid := (top + bottom) / 2.0 + sin(t * 0.25) * 80.0
	if mid > top + 30.0 and mid < bottom - 30.0:
		var bob := sin(t * 2.0) * 2.0
		var b := Vector2(36, mid + bob)
		if Look.sprite(cv, "boat", b + Vector2(1, -10), 38.0):
			return
		cv.draw_colored_polygon(PackedVector2Array([b + Vector2(-16, 0), b + Vector2(16, 0), b + Vector2(10, 9), b + Vector2(-10, 9)]), Color("#8A5A32"))
		cv.draw_line(b, b + Vector2(0, -30), Color("#6B4A2B"), 2.0, true)
		cv.draw_colored_polygon(PackedVector2Array([b + Vector2(2, -28), b + Vector2(2, -4), b + Vector2(18, -6)]), Color.WHITE)
		cv.draw_colored_polygon(PackedVector2Array([b + Vector2(-2, -24), b + Vector2(-2, -6), b + Vector2(-13, -7)]), Color("#E2493B"))


## Where the road crosses the lake river: [point on screen, road direction].
func _river_cross(ch: int) -> Array:
	var i := ch * 10 + 5
	var a: Vector2 = ms._node_pos(i)
	var b: Vector2 = ms._node_pos(i + 1)
	var mid := (a + b) / 2.0 + Vector2((b.y - a.y) * 0.12, 0)
	return [a.lerp(mid, 0.5).lerp(mid.lerp(b, 0.5), 0.5), (b - a).normalized()]


## A river across the lake chapter between its 5th and 6th levels (the bridge is on the road
## layer). The water is still, the current moves.
func _river(ch: int) -> void:
	var t: float = ms.t
	var w: float = ms.size.x
	var cross: Vector2 = _river_cross(ch)[0]
	if not _visible(cross.y, 120.0):
		return
	if mode == STATIC:
		var up := PackedVector2Array()
		var down := PackedVector2Array()
		var x := -10.0
		while x <= w + 10.0:
			var wob := sin(x * 0.012 + ch) * 18.0
			up.append(Vector2(x, cross.y - 30.0 + wob))
			down.append(Vector2(x, cross.y + 30.0 + wob))
			x += 20.0
		var poly := up.duplicate()
		var back := down.duplicate()
		back.reverse()
		poly.append_array(back)
		cv.draw_colored_polygon(poly, WATER)
		cv.draw_polyline(up, Color("#7FBF5E").darkened(0.1), 4.0, true)
		cv.draw_polyline(down, Color("#7FBF5E").darkened(0.1), 4.0, true)
		return
	for k in 7: # current
		var u := fmod(t * 0.08 + k / 7.0, 1.0)
		var px := u * w
		var py := cross.y + sin(px * 0.012 + ch) * 18.0 + (k % 3 - 1) * 12.0
		cv.draw_line(Vector2(px, py), Vector2(px + 22, py), Color(1, 1, 1, 0.5), 2.0, true)


func _bridge(cross: Vector2, dir: Vector2) -> void:
	if Look.icon3d("bridge") != null:
		cv.draw_set_transform(cross + dir * 4.0, dir.angle(), Vector2.ONE)
		Look.glow(cv, Vector2(0, 6), 62, 40, Color(0, 0, 0, 0.22))
		Look.sprite(cv, "bridge", Vector2.ZERO, 108.0)
		cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var side := Vector2(-dir.y, dir.x)
	for sgn in [-1.0, 1.0]:
		cv.draw_line(cross - dir * 46.0 + side * 31.0 * sgn + Vector2(0, 5), cross + dir * 54.0 + side * 31.0 * sgn + Vector2(0, 5), Color(0, 0, 0, 0.15), 6.0, true)
	for k in 7:
		var o := cross + dir * (-42.0 + k * 14.0)
		cv.draw_colored_polygon(PackedVector2Array([o - side * 30.0, o + side * 30.0, o + side * 30.0 + dir * 11.0, o - side * 30.0 + dir * 11.0]),
			Color("#B98A5A") if k % 2 == 0 else Color("#A87A4C"))
	for sgn in [-1.0, 1.0]:
		cv.draw_line(cross - dir * 46.0 + side * 31.0 * sgn, cross + dir * 54.0 + side * 31.0 * sgn, Color("#7A5230"), 5.0, true)


func _tree(p: Vector2, s: float, t: float, seed: int) -> void:
	var sway := 0.0 if Game.reduce_motion else sin(t * 1.2 + seed) * 2.0 * s
	_shadow(p + Vector2(10, 22) * s, 30 * s, 11 * s)
	cv.draw_rect(Rect2(p + Vector2(-4, 4) * s, Vector2(8, 20) * s), Color("#8A5A32"))
	if not Look.sprite(cv, "tree_top", p + Vector2(sway, -8 * s), 60 * s, Look.tint(leaf)):
		Look.disc(cv, p + Vector2(sway, -6 * s), 26 * s, leaf_dark)
		Look.disc(cv, p + Vector2(sway - 5 * s, -11 * s), 20 * s, leaf)
		Look.disc(cv, p + Vector2(sway - 10 * s, -17 * s), 9 * s, leaf_light)
	if seed % 3 == 0: # some trees bear fruit
		for k in 3:
			Look.disc(cv, p + Vector2(sway + (-8 + k * 9) * s, (-2 + (k % 2) * 6) * s), 3.2 * s, Color("#E2493B"))


func _pine(p: Vector2, s: float, t: float, seed: int) -> void:
	var sway := 0.0 if Game.reduce_motion else sin(t * 1.1 + seed) * 1.5 * s
	_shadow(p + Vector2(10, 24) * s, 24 * s, 9 * s)
	cv.draw_rect(Rect2(p + Vector2(-4, 12) * s, Vector2(8, 14) * s), Color("#7A4E2A"))
	if Look.sprite(cv, "pine_top", p + Vector2(sway * 0.5, -15 * s), 54 * s, Look.tint(leaf_dark.lerp(leaf, 0.5))):
		return
	for k in 3:
		var y := 14.0 - k * 16.0
		var wb := 26.0 - k * 6.0
		cv.draw_colored_polygon(PackedVector2Array([p + Vector2(-wb, y) * s, p + Vector2(wb, y) * s, p + Vector2(sway / s, y - 26.0) * s]),
			leaf_dark if k % 2 == 0 else leaf)


func _reed(p: Vector2, t: float, k: int) -> void:
	var sway := sin(t * 1.6 + k) * 3.0
	cv.draw_line(p, p + Vector2(sway, -26), Color("#4F8F3A"), 2.0, true)
	cv.draw_line(p + Vector2(sway, -26), p + Vector2(sway, -18), Color("#7A4E2A"), 4.0, true)


func _house(p: Vector2, s: float, roof: Color, t: float, seed: int, night: float) -> void:
	var chimney := p + Vector2(14, -26) * s
	var lit := Color("#FFD66B")
	if mode == LIVE:
		if night > 0.1:
			for wx in [-16.0, 8.0]:
				glows.append([p + Vector2(wx + 4.5, 4.5) * s, 18.0 * s, lit])
		if not Game.reduce_motion: # smoke puffs from the chimney
			for k in 3:
				var u := fmod(t * 0.35 + k / 3.0 + seed * 0.13, 1.0)
				var q := chimney + Vector2(3.5 * s + sin(u * 5.0 + seed) * 5.0, -u * 34.0 * s)
				Look.disc(cv, q, (3.0 + u * 6.0) * s, Color(0.95, 0.95, 0.95, 0.55 * (1.0 - u)))
		return
	_shadow(p + Vector2(10, 24) * s, 34 * s, 10 * s)
	if Look.icon3d("house_body") != null:
		var hc := p + Vector2(0, -4) * s
		Look.sprite(cv, "house_body", hc, 96 * s)
		Look.sprite(cv, "house_roof", hc, 96 * s, Look.tint(roof))
		Look.sprite(cv, "house_lit", hc, 96 * s, Color(1, 1, 1, night))
		return
	cv.draw_rect(Rect2(p + Vector2(-24, -6) * s, Vector2(48, 30) * s), Color("#FFF3DC"))
	cv.draw_rect(Rect2(p + Vector2(-24, 18) * s, Vector2(48, 6) * s), Color("#E8D7B5"))
	cv.draw_colored_polygon(PackedVector2Array([p + Vector2(-30, -4) * s, p + Vector2(30, -4) * s, p + Vector2(0, -32) * s]), roof)
	cv.draw_colored_polygon(PackedVector2Array([p + Vector2(-30, -4) * s, p + Vector2(0, -32) * s, p + Vector2(-4, -32) * s, p + Vector2(-34, -4) * s]), roof.darkened(0.2))
	cv.draw_rect(Rect2(chimney, Vector2(7, 12) * s), Color("#A0522D"))
	cv.draw_rect(Rect2(p + Vector2(-5, 8) * s, Vector2(10, 16) * s), Color("#8A5A32"))
	for wx in [-16.0, 8.0]:
		cv.draw_rect(Rect2(p + Vector2(wx, 0) * s, Vector2(9, 9) * s), Color("#9FD3F2").lerp(lit, night))


func _field(p: Vector2, s: float, seed: int) -> void:
	var rows := 7
	var wfield := 150.0 * s
	var hfield := 96.0 * s
	var tl := p - Vector2(wfield, hfield) / 2.0
	var crop := Color("#E7C95A") if seed % 2 == 0 else Color("#8FCB55")
	cv.draw_rect(Rect2(tl + Vector2(4, 6), Vector2(wfield, hfield)), Color(0, 0, 0, 0.08))
	cv.draw_rect(Rect2(tl, Vector2(wfield, hfield)), Color("#B08850"))
	for r in rows:
		var y := tl.y + (r + 0.5) * hfield / rows
		cv.draw_line(Vector2(tl.x + 6, y), Vector2(tl.x + wfield - 6, y), crop if r % 2 == 0 else crop.darkened(0.12), hfield / rows * 0.7, true)


func _flower(p: Vector2, r: float, c: Color) -> void:
	if Look.sprite(cv, "flower", p, r * 3.7, Look.tint(c)):
		Look.orb(cv, p, r * 0.62, Color("#FFE08A"), Color("#E8A32E"), false)
		return
	for k in 5:
		Look.disc(cv, p + Vector2(cos(k * TAU / 5.0), sin(k * TAU / 5.0)) * r, r * 0.8, c)
	Look.disc(cv, p, r * 0.6, Color("#FFC857"))


func _butterfly(p: Vector2, s: float, phase: float, c: Color) -> void:
	var flap := 0.35 + 0.65 * absf(sin(phase))
	for sgn in [-1.0, 1.0]:
		cv.draw_set_transform(p + Vector2(sgn * 5.0 * flap * s, 0), 0.0, Vector2(flap, 1.0))
		Look.disc(cv, Vector2(0, -3) * s, 6.0 * s, c)
		Look.disc(cv, Vector2(0, 4) * s, 4.0 * s, c.darkened(0.15))
	cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	cv.draw_line(p + Vector2(0, -6) * s, p + Vector2(0, 6) * s, Look.INK, 2.0, true)


## The one shadow every object casts: soft, down and to the right (the light is at the top left).
func _shadow(c: Vector2, rx: float, ry: float) -> void:
	Look.glow(cv, c + Vector2(rx * 0.14, ry * 0.25), rx * 1.4, ry * 1.6, Color(0.04, 0.1, 0.04, 0.36))


func _ell(c: Vector2, rx: float, ry: float, col: Color) -> void:
	Look.ellipse(cv, c, rx, ry, col)


# ---------------------------------------------------------------- life above the land

## The clouds themselves, drawn after the road and its levels: they fly over everything, and are
## thin enough for a level number to read through one. (Under the road, as before 2026-12-21,
## a cloud looked like a rug: the road and the padlocks crossed it.)
func draw_clouds() -> void:
	var night := MapScenery.night(_f_at(ms.size.y * 0.5))
	for c in clouds:
		var p := Vector2(c["x"], c["y"])
		var s: float = c["s"]
		var shade := Color("#D6E4F5").lerp(Color(0.45, 0.48, 0.66), night)
		var col := Color.WHITE.lerp(Color(0.62, 0.65, 0.82), night)
		if Look.sprite(cv, "cloud", p + Vector2(0, -2) * s, 184 * s, Color(Look.tint(col), CLOUD_ALPHA)):
			continue
		_ell(p + Vector2(0, 14) * s, 86 * s, 24 * s, Color(shade, CLOUD_ALPHA * 0.9))
		for k in 5:
			var r := (36.0 - absf(k - 2) * 7.0) * s
			Look.disc(cv, p + Vector2(-56 + k * 28, -absf(k - 2) * -6.0 - 4.0) * s, r, Color(shade, CLOUD_ALPHA * 0.92))
			Look.disc(cv, p + Vector2(-56 + k * 28 - 3, -absf(k - 2) * -6.0 - 9.0) * s, r * 0.9, Color(col, CLOUD_ALPHA))


## Cloud shadows and birds, with the weather (drawn before the tint: dusk greys them).
func draw_sky_life() -> void:
	var t: float = ms.t
	_weather(t)
	for c in clouds:
		var p := Vector2(c["x"], c["y"])
		var s: float = c["s"]
		for k in 5:
			Look.disc(cv, p + Vector2(70, 110) + Vector2(-56 + k * 28, 0) * s, (36.0 - absf(k - 2) * 6.0) * s, Color(0.1, 0.2, 0.1, 0.08))
	for f in flocks:
		var dir := 1.0 if f["vx"] > 0.0 else -1.0
		for k in int(f["n"]):
			var row := (k + 1) / 2
			var off := Vector2(-dir * row * 30.0, (row * 18.0) * (1.0 if k % 2 == 0 else -1.0))
			var p := Vector2(f["x"], f["y"] + sin(t * 1.5 + f["ph"]) * 8.0) + off
			var flap := sin(t * 11.0 + f["ph"] + k)
			_bird(p + Vector2(28, 52), flap, Color(0, 0, 0, 0.12))
			_bird(p, flap, BIRD)


## The weather of the map theme: falling leaves, snow, candy sprinkles or fireflies. Each flake
## follows its own path from the clock (nothing to keep), drifting with the scroll.
func _weather(t: float) -> void:
	var kind := String(theme.get("weather", ""))
	if kind == "":
		return
	var w: float = ms.size.x
	var h: float = ms.size.y
	var tt := 0.0 if Game.reduce_motion else t
	var count: int = {"snow": 46, "leaves": 20, "sprinkles": 28, "fireflies": 24, "petals": 26, "bubbles": 16, "sand": 30, "embers": 30, "stars": 30}.get(kind, 20)
	for k in count:
		var speed := 40.0 + fmod(k * 37.0, 50.0)
		var y := fmod(k * 263.1 + tt * speed + ms.scroll * 0.3, h - sky_h + 40.0) + sky_h - 20.0
		var x := fmod(k * 137.5 + sin(tt * 0.7 + k) * 24.0 + tt * 8.0, w + 40.0) - 20.0
		match kind:
			"snow":
				Look.disc(cv, Vector2(x, y), 2.0 + fmod(k * 1.7, 3.0), Color(1, 1, 1, 0.85))
			"leaves":
				var col: Color = [Color("#E07A2E"), Color("#F2B045"), Color("#B5541C")][k % 3]
				cv.draw_set_transform(Vector2(x, y), tt * 2.0 + k, Vector2(1.0, 0.5))
				Look.disc(cv, Vector2.ZERO, 7.0, col)
				cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"sprinkles":
				var col: Color = [Color("#FF5E9C"), Color("#5CC9F5"), Color("#FFD166"), Color("#8BE38F")][k % 4]
				var a := tt * 3.0 + k
				cv.draw_line(Vector2(x, y) - Vector2(cos(a), sin(a)) * 5.0, Vector2(x, y) + Vector2(cos(a), sin(a)) * 5.0, col, 3.0, true)
			"fireflies":
				var blink := 0.5 + 0.5 * sin(tt * 3.0 + k * 1.7)
				Look.disc(cv, Vector2(x, y), 9.0, Color(0.85, 1.0, 0.55, 0.18 * blink))
				Look.disc(cv, Vector2(x, y), 2.6, Color(0.95, 1.0, 0.7, 0.9 * blink))
			"petals":
				cv.draw_set_transform(Vector2(x, y), tt * 1.4 + k, Vector2(1.0, 0.5))
				Look.disc(cv, Vector2.ZERO, 6.5, [Color("#FF9FC2"), Color("#FFD6E6"), Color("#D9B8FF")][k % 3])
				cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"bubbles": # they rise
				var up := sky_h + h - y
				Look.disc(cv, Vector2(x, up), 5.0 + fmod(k * 2.3, 6.0), Color(1, 1, 1, 0.22))
				Look.disc(cv, Vector2(x - 2, up - 2), 2.0, Color(1, 1, 1, 0.8))
			"sand":
				var gust := fmod(k * 137.5 + tt * (90.0 + speed), w + 80.0) - 40.0
				cv.draw_line(Vector2(gust, y), Vector2(gust + 22.0, y - 2.0), Color(1.0, 0.95, 0.78, 0.6), 2.0, true)
			"embers":
				var glow_a := 0.55 + 0.45 * sin(tt * 4.0 + k * 1.3)
				Look.disc(cv, Vector2(x, sky_h + h - y), 7.0, Color(1.0, 0.45, 0.1, 0.22 * glow_a))
				Look.disc(cv, Vector2(x, sky_h + h - y), 2.4, Color(1.0, 0.75, 0.35, glow_a))
			"stars":
				var shine := 0.5 + 0.5 * sin(tt * 2.2 + k * 2.1)
				Look.spark(cv, Vector2(x, y), 4.0 + 5.0 * shine, Color(1.0, 0.97, 0.8, 0.35 + 0.6 * shine), k)


func _bird(p: Vector2, flap: float, col: Color) -> void:
	var lift := flap * 7.0
	cv.draw_polyline(PackedVector2Array([p + Vector2(-13, -lift), p + Vector2(-5, -2 - lift * 0.3), p, p + Vector2(5, -2 - lift * 0.3), p + Vector2(13, -lift)]),
		col, 3.0, true)


## The time-of-day tint over the land, in strips so dusk can come down from the top.
func draw_tint() -> void:
	var w: float = ms.size.x
	var top := sky_h
	var h: float = ms.size.y
	var strips := 6
	for k in strips:
		var y0 := top + (h - top) * k / strips
		var y1 := top + (h - top) * (k + 1) / strips
		var c0 := MapScenery.light(_f_at(y0))
		var c1 := MapScenery.light(_f_at(y1))
		if c0.a < 0.005 and c1.a < 0.005:
			continue
		cv.draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(w, y0), Vector2(w, y1), Vector2(0, y1)]),
			PackedColorArray([c0, c0, c1, c1]))


## Night lights: windows, lamps, the lighthouse, fireflies.
func draw_lights() -> void:
	var t: float = ms.t
	var night := MapScenery.night(_f_at(ms.size.y * 0.5))
	if night < 0.05:
		return
	for g in glows:
		var p: Vector2 = g[0]
		var r: float = g[1]
		var c: Color = g[2]
		Look.disc(cv, p, r, Color(c, 0.16 * night))
		Look.disc(cv, p, r * 0.55, Color(c, 0.30 * night))
	for o in beams: # the lighthouse beam sweeping the shore
		var a: float = ms.t * 1.2
		cv.draw_polygon(PackedVector2Array([o, o + Vector2(cos(a - 0.13), sin(a - 0.13)) * 260.0, o + Vector2(cos(a + 0.13), sin(a + 0.13)) * 260.0]),
			PackedColorArray([Color(1, 0.95, 0.6, 0.45 * night), Color(1, 0.95, 0.6, 0.0), Color(1, 0.95, 0.6, 0.0)]))
	var w: float = ms.size.x
	var h: float = ms.size.y
	for k in 22:
		var y := fmod(k * 263.1 + ms.scroll, h - sky_h) + sky_h
		var p := Vector2(fmod(k * 137.5, w) + sin(t * 0.7 + k) * 18.0, y + cos(t * 0.9 + k * 2.0) * 12.0)
		var blink := 0.5 + 0.5 * sin(t * 3.0 + k * 1.7)
		Look.disc(cv, p, 8.0, Color(0.85, 1.0, 0.45, 0.16 * night * blink))
		Look.disc(cv, p, 2.4, Color(0.95, 1.0, 0.6, 0.9 * night * blink))


# ---------------------------------------------------------------- the sky band (header)

## The colour at the very top of the sky band, for the strip above the safe area.
func sky_top_color() -> Color:
	return MapScenery.sky_top(_f_at(sky_h))


func draw_sky() -> void:
	var w: float = ms.size.x
	var t: float = ms.t
	var f := _f_at(sky_h)
	var night := MapScenery.night(f)
	var top := MapScenery.sky_top(f)
	var low := MapScenery.sky_low(f)
	cv.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, sky_h), Vector2(0, sky_h)]),
		PackedColorArray([top, top, low, low]))
	if night > 0.0:
		for k in 26:
			var p := Vector2(fmod(k * 97.3 + 13.0, w), fmod(k * 41.7, sky_h - 40.0) + 6.0)
			var tw := 0.6 + 0.4 * sin(t * 2.0 + k * 1.3)
			Look.disc(cv, p, 1.6 + (k % 3) * 0.5, Color(1, 1, 0.9, night * tw))
	var horizon := sky_h - 26.0
	var sun := MapScenery.sun(f)
	var sp := Vector2(w * float(sun["x"]), horizon - float(sun["h"]) * (horizon - 34.0))
	if sun["moon"]:
		Look.disc(cv, sp, 30.0, Color(1, 1, 0.9, 0.12))
		Look.disc(cv, sp, 18.0, Color("#F4F1E0"))
		Look.disc(cv, sp + Vector2(-5, -4), 4.0, Color("#DEDACB"))
		Look.disc(cv, sp + Vector2(6, 5), 3.0, Color("#DEDACB"))
	else:
		var warm := Color("#FFD84D").lerp(Color("#FF8A3D"), 1.0 - float(sun["h"]))
		Look.disc(cv, sp, 50.0, Color(warm, 0.18))
		Look.disc(cv, sp, 34.0, Color(warm, 0.3))
		var spin := 0.0 if Game.reduce_motion else t * 0.3
		for k in 12:
			var a := spin + k * TAU / 12.0
			cv.draw_line(sp + Vector2(cos(a), sin(a)) * 27.0, sp + Vector2(cos(a), sin(a)) * 38.0, Color(warm, 0.55), 3.0, true)
		Look.disc(cv, sp, 22.0, warm)
		Look.disc(cv, sp + Vector2(-6, -6), 7.0, Color(1, 1, 1, 0.35))
	# small clouds drifting in the sky
	for k in 3:
		var cx := fmod(t * (6.0 + k * 3.0) + k * 280.0, w + 200.0) - 100.0
		var cy := 30.0 + k * 22.0
		var cc := Color(1, 1, 1, 0.75).lerp(Color(0.6, 0.6, 0.8, 0.5), night)
		for m in 3:
			Look.disc(cv, Vector2(cx + m * 18.0, cy + (m % 2) * -6.0), 13.0 - absf(m - 1) * 3.0, cc)
	# hills on the horizon hide the sun when it rises and sets
	var back := PackedVector2Array([Vector2(0, sky_h)])
	var front := PackedVector2Array([Vector2(0, sky_h)])
	var x := 0.0
	while x <= w + 20.0:
		back.append(Vector2(x, horizon - 4.0 - absf(sin(x * 0.009 + 0.6)) * 22.0))
		front.append(Vector2(x, horizon + 8.0 - absf(sin(x * 0.014 + 2.0)) * 14.0))
		x += 20.0
	back.append(Vector2(w, sky_h))
	front.append(Vector2(w, sky_h))
	var tint := MapScenery.light(f)
	cv.draw_colored_polygon(back, _hill(Color("#7FB069")).lerp(Color(tint.r, tint.g, tint.b), tint.a * 1.6).darkened(0.1 + night * 0.4))
	cv.draw_colored_polygon(front, _hill(Color("#5E9E4E")).lerp(Color(tint.r, tint.g, tint.b), tint.a * 1.6).darkened(night * 0.45))
	# a soft shadow where the sky band meets the map
	cv.draw_polygon(PackedVector2Array([Vector2(0, sky_h), Vector2(w, sky_h), Vector2(w, sky_h + 14.0), Vector2(0, sky_h + 14.0)]),
		PackedColorArray([Color(0, 0, 0, 0.22), Color(0, 0, 0, 0.22), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
