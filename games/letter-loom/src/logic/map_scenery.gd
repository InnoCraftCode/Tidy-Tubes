class_name MapScenery
extends RefCounted
## What the map shows where (pure, tested). A page of the map is one day of travel: dawn at its
## first level, noon in the middle, sunset, then night at its last level; every chapter of 10
## levels is a different landscape (owner, 2026-11-26: the map looked empty, "the player must
## feel he is travelling": gardens, birds, the sun rising and setting).

const BIOMES := ["garden", "forest", "lake", "village", "farm", "coast"]
const SUN_END := 0.82            ## the sun sets here; then the moon

## Tint over the land: fraction of the page -> colour (alpha = strength).
const LIGHT := [
	[0.00, Color(1.0, 0.55, 0.45, 0.20)],   # dawn
	[0.18, Color(1.0, 0.85, 0.70, 0.06)],
	[0.40, Color(1.0, 1.0, 1.0, 0.0)],      # noon
	[0.62, Color(1.0, 0.80, 0.40, 0.10)],   # golden hour
	[0.78, Color(0.95, 0.42, 0.30, 0.24)],  # sunset
	[0.90, Color(0.16, 0.14, 0.45, 0.34)],  # dusk
	[1.00, Color(0.06, 0.10, 0.38, 0.44)],  # night: moonlit blue, not grey
]
const SKY_TOP := [
	[0.00, Color("#5B6FB5")], [0.18, Color("#6FB7F0")], [0.40, Color("#4FA8F0")], [0.62, Color("#6C9FE0")],
	[0.78, Color("#6A4C9C")], [0.90, Color("#2B2C66")], [1.00, Color("#0E1238")],
]
const SKY_LOW := [
	[0.00, Color("#FFB38A")], [0.18, Color("#CDEBFF")], [0.40, Color("#BFE6FF")], [0.62, Color("#FFE2A8")],
	[0.78, Color("#FF8A5C")], [0.90, Color("#8A4F8F")], [1.00, Color("#1E2456")],
]


## Landscape of a chapter (0-based on its page); each page starts on a different one and shows
## all six.
static func biome(page: int, chapter: int) -> String:
	return BIOMES[posmod(page + chapter, BIOMES.size())]


## How far through the day a point of the page is: 0 at its bottom, 1 at its top.
static func day_at(y_from_bottom: float, content_h: float) -> float:
	return clampf(y_from_bottom / maxf(content_h, 1.0), 0.0, 1.0)


static func light(f: float) -> Color:
	return _key(LIGHT, f)


static func sky_top(f: float) -> Color:
	return _key(SKY_TOP, f)


static func sky_low(f: float) -> Color:
	return _key(SKY_LOW, f)


## 0 by day, 1 at night (lit windows, fireflies, stars).
static func night(f: float) -> float:
	return smoothstep(0.74, 0.92, f)


## Sun (or moon) in the sky band: x across (0..1), h above the horizon (0 = on it, 1 = highest).
static func sun(f: float) -> Dictionary:
	if f <= SUN_END:
		var u := f / SUN_END
		return {"x": 0.08 + 0.84 * u, "h": sin(u * PI), "moon": false}
	var v := (f - SUN_END) / (1.0 - SUN_END)
	return {"x": 0.15 + 0.5 * v, "h": 0.15 + 0.6 * v, "moon": true}


static func _key(keys: Array, f: float) -> Color:
	f = clampf(f, 0.0, 1.0)
	for k in range(1, keys.size()):
		if f <= keys[k][0]:
			var a: float = keys[k - 1][0]
			var b: float = keys[k][0]
			return (keys[k - 1][1] as Color).lerp(keys[k][1], (f - a) / (b - a))
	return keys[keys.size() - 1][1]
