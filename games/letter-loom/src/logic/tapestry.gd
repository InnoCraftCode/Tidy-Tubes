class_name Tapestry
extends RefCounted
## The long-term goal (GDD section 3b): every star the player earns is one stitch. Stitches fill
## the current tapestry in a fixed scattered order; a finished tapestry pays a reward and the
## next one starts. The first five are hand-drawn pictures, then quilt patterns are generated
## forever. Pure data: no Node, no drawing. NEVER reorder PICTURES (progress would move).

## Stitch colours (keys used in the pictures; drawn by Look.STITCH).
## . cream  h honey  H honey deep  t teal  T teal deep  w wood  W wood dark
## r rose  p pink  g green  b sky  o white  k ink
static var PICTURES := [
	{"name": Tr.k("Heart"), "rows": [
		"........",
		".rr..rr.",
		"rprrrrrr",
		"rprrrrrr",
		"rrrrrrrr",
		".rrrrrr.",
		"..rrrr..",
		"...rr..."]},
	{"name": Tr.k("Teacup"), "rows": [
		"...b..b...",
		"....b..b..",
		"...b..b...",
		"..........",
		"TTTTTTTT..",
		"tttttttTT.",
		"tthhhhtt.T",
		"tttttttTT.",
		".tttttt...",
		"wWWWWWWWw."]},
	{"name": Tr.k("Cottage"), "rows": [
		"............",
		".....rr.....",
		"....rrrr....",
		"...rrrrrr...",
		"..rrrrrrrr..",
		".rrrrrrrrrr.",
		"..hhhhhhhh..",
		"..hbbhhwwh..",
		"..hbbhhwwh..",
		"..hhhhhwwh..",
		"gggggggggggg",
		"gtgggtgggtgg"]},
	{"name": Tr.k("Sailboat"), "rows": [
		"......W.....",
		"......Wo....",
		"......Woo...",
		"......Wooo..",
		".....pWoooo.",
		"....ppWooooo",
		"...pppWooooo",
		"......W.....",
		".wwwwwwwwww.",
		"..wwwwwwww..",
		"bbbbbbbbbbbb",
		"btbbbtbbbtbb"]},
	{"name": Tr.k("Purl"), "rows": [
		"............",
		"....TTTT....",
		"..TTttttTT..",
		".TttttttttT.",
		".TttoktoktT.",
		"TttttttttttT",
		"TtttkkkktttT",
		"TttttttttttT",
		".TttttttttT.",
		"..TTttttTT..",
		"....TTTT.hh.",
		"........hh.."]},
]
const QUILT_SIZE := 12
const QUILT_PALETTES := ["thr", "rpg", "bto", "hwg", "pbt", "gWh"]
const REWARD_COINS := 100
const REWARD_HINTS := 2

static var _rows := {}           ## k -> PackedStringArray (drawn every frame: computed once)
static var _orders := {}         ## k -> PackedInt32Array


static func name_of(k: int) -> String:
	return Tr.s(PICTURES[k]["name"]) if k < PICTURES.size() else Tr.f("Quilt No. %d", k - PICTURES.size() + 1)


## The picture of tapestry k as rows of stitch keys (square).
static func rows_of(k: int) -> PackedStringArray:
	if not _rows.has(k):
		_rows[k] = _make_rows(k)
	return _rows[k]


static func _make_rows(k: int) -> PackedStringArray:
	if k < PICTURES.size():
		return PackedStringArray(PICTURES[k]["rows"])
	# A quilt: one quadrant drawn from the seed, mirrored both ways, so it always looks designed.
	var rng := SeedRng.new(k * 7907 + 3)
	var colours: String = QUILT_PALETTES[k % QUILT_PALETTES.size()]
	var half := QUILT_SIZE / 2
	var quad := []
	for r in half:
		var line := ""
		for c in half:
			var pick := rng.below(5)
			line += "." if pick == 4 or (r + c) % 5 == 0 else colours[pick % 3]
		quad.append(line)
	var out := PackedStringArray()
	for r in QUILT_SIZE:
		var src: String = quad[r if r < half else QUILT_SIZE - 1 - r]
		out.append(src + src.reverse())
	return out


static func size_of(k: int) -> int:
	return rows_of(k).size()


static func stitches_of(k: int) -> int:
	return size_of(k) * size_of(k)


## The order cells are stitched in (indices r * size + c), scattered so the picture appears
## everywhere at once, the same on every phone.
static func order(k: int) -> PackedInt32Array:
	if not _orders.has(k):
		_orders[k] = _make_order(k)
	return _orders[k]


static func _make_order(k: int) -> PackedInt32Array:
	var n := stitches_of(k)
	var out := PackedInt32Array()
	for i in n:
		out.append(i)
	var rng := SeedRng.new(k * 31 + 7)
	for i in range(n - 1, 0, -1):
		var j := rng.below(i + 1)
		var tmp := out[i]
		out[i] = out[j]
		out[j] = tmp
	return out


## For a total of stitches earned: [tapestry index, stitches already in it].
static func locate(total: int) -> Array:
	var k := 0
	var left := maxi(0, total)
	while left >= stitches_of(k):
		left -= stitches_of(k)
		k += 1
	return [k, left]


## Stitches in all the tapestries before tapestry k.
static func total_before(k: int) -> int:
	var total := 0
	for i in k:
		total += stitches_of(i)
	return total


## How many tapestries a total of stitches has finished.
static func completed(total: int) -> int:
	return locate(total)[0]
