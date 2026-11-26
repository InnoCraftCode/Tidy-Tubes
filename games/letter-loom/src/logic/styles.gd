class_name Styles
extends RefCounted
## The style shop catalogue (GDD section 8c): Purl's look, Purl's effect, the letter tiles, the
## background and the map theme. Bought with coins only, cosmetic only. Lit rows always stay
## honey-gold in every style: "lit = word" is the one rule the player reads, no skin may hide it.
## Ids are saved: never rename one; append new items only.
## 2026-11-26 (owner: "fill the store with skins and animations, the maps too, make them hard to
## get"): patterned Purls, Purl effects and map themes, with high prices and some "level" gates.
## Optional keys: "level" (reach it before buying), "pattern"/"accent" (Purl), effect and map data.

const PURL := [
	{"id": "purl.teal", "name": "Teal", "price": 0, "body": "#2A9D8F", "deep": "#1F7A6F"},
	{"id": "purl.rose", "name": "Rose", "price": 150, "body": "#E76F51", "deep": "#B9533A"},
	{"id": "purl.honey", "name": "Honey", "price": 150, "body": "#F2B134", "deep": "#C98A17"},
	{"id": "purl.lavender", "name": "Lavender", "price": 200, "body": "#9B8BD1", "deep": "#7465AE"},
	{"id": "purl.sky", "name": "Sky", "price": 200, "body": "#5DADE2", "deep": "#3A86BB"},
	{"id": "purl.forest", "name": "Forest", "price": 250, "body": "#5E9E5B", "deep": "#41763F"},
	{"id": "purl.plum", "name": "Plum", "price": 300, "body": "#A05C8E", "deep": "#7A3F6C"},
	{"id": "purl.mint", "name": "Mint", "price": 450, "body": "#7FD8BE", "deep": "#4FAF93"},
	{"id": "purl.cherry", "name": "Cherry", "price": 700, "body": "#D7263D", "deep": "#A11528"},
	{"id": "purl.midnight", "name": "Midnight", "price": 900, "body": "#2E3A6E", "deep": "#1B2347", "level": 20},
	{"id": "purl.polka", "name": "Polka", "price": 1200, "body": "#FF8FA3", "deep": "#D9667C", "pattern": "polka", "accent": "#FFFFFF", "level": 25},
	{"id": "purl.candy", "name": "Candy", "price": 1800, "body": "#FFFFFF", "deep": "#E5C9D3", "pattern": "stripes", "accent": "#F0524A", "level": 35},
	{"id": "purl.rainbow", "name": "Rainbow", "price": 2500, "body": "#FFF4E0", "deep": "#E8C9A0", "pattern": "rainbow", "level": 50},
	{"id": "purl.gold", "name": "Gold", "price": 4000, "body": "#F7C948", "deep": "#B8860B", "pattern": "gold", "level": 80},
	{"id": "purl.galaxy", "name": "Galaxy", "price": 5000, "body": "#2B1E5A", "deep": "#140C33", "pattern": "galaxy", "level": 120},
]
## Effects around Purl (on the map, in the puzzle, in the shop).
const FX := [
	{"id": "fx.none", "name": "None", "price": 0, "fx": "", "tint": "#FFFFFF"},
	{"id": "fx.sparkles", "name": "Sparkles", "price": 900, "fx": "sparkles", "tint": "#FFD166"},
	{"id": "fx.hearts", "name": "Hearts", "price": 1200, "fx": "hearts", "tint": "#FF6B8B"},
	{"id": "fx.bubbles", "name": "Bubbles", "price": 1200, "fx": "bubbles", "tint": "#7CC8F2"},
	{"id": "fx.petals", "name": "Petals", "price": 1800, "fx": "petals", "tint": "#FF9FC2", "level": 30},
	{"id": "fx.stars", "name": "Shooting stars", "price": 2600, "fx": "stars", "tint": "#FFE38A", "level": 45},
	{"id": "fx.aura", "name": "Golden aura", "price": 3800, "fx": "aura", "tint": "#FFC93C", "level": 70},
	{"id": "fx.comet", "name": "Comet trail", "price": 4800, "fx": "comet", "tint": "#9EE7FF", "level": 100},
]
const TILES := [
	{"id": "tiles.classic", "name": "Classic", "price": 0, "face": "#FFFFFF", "edge": "#DCC7A3", "ink": "#3B2F2F"},
	{"id": "tiles.mint", "name": "Mint", "price": 200, "face": "#E6F6EF", "edge": "#B3D9C6", "ink": "#24453A"},
	{"id": "tiles.blush", "name": "Blush", "price": 200, "face": "#FDEDEC", "edge": "#E6C0BE", "ink": "#4A2B2B"},
	{"id": "tiles.linen", "name": "Linen", "price": 250, "face": "#F6EEDF", "edge": "#D3C09C", "ink": "#3B2F2F"},
	{"id": "tiles.slate", "name": "Slate", "price": 350, "face": "#33405A", "edge": "#1E2738", "ink": "#FBF1DE"},
	{"id": "tiles.lilac", "name": "Lilac", "price": 600, "face": "#EFE7FF", "edge": "#C4B2EC", "ink": "#3A2A5C"},
	{"id": "tiles.lemon", "name": "Lemon", "price": 600, "face": "#FFF8D6", "edge": "#E8D27A", "ink": "#4A3C10"},
	{"id": "tiles.ocean", "name": "Ocean", "price": 1100, "face": "#DDF3FF", "edge": "#7FB8DA", "ink": "#0F3550", "level": 25},
	{"id": "tiles.coal", "name": "Coal", "price": 1600, "face": "#2A2A30", "edge": "#111114", "ink": "#FFD166", "level": 40},
	{"id": "tiles.rosegold", "name": "Rose gold", "price": 2400, "face": "#F8D9CF", "edge": "#C98D7B", "ink": "#4A2420", "level": 60},
]
const BACKGROUNDS := [
	{"id": "bg.cream", "name": "Honey", "price": 0, "top": "#FFF0D2", "bottom": "#FFC48F", "thread": "#F2AE70"},
	{"id": "bg.meadow", "name": "Meadow", "price": 250, "top": "#EEFADF", "bottom": "#A8DD84", "thread": "#86C766"},
	{"id": "bg.dusk", "name": "Dusk", "price": 250, "top": "#F4EAFF", "bottom": "#C7A6F0", "thread": "#AC86DA"},
	{"id": "bg.ocean", "name": "Ocean", "price": 250, "top": "#E3F6FF", "bottom": "#86C8EE", "thread": "#64B0DE"},
	{"id": "bg.sunset", "name": "Sunset", "price": 300, "top": "#FFE8D6", "bottom": "#FF9C88", "thread": "#F27E6A"},
	{"id": "bg.mint", "name": "Mint", "price": 700, "top": "#E9FFF6", "bottom": "#8FE3C3", "thread": "#5CC9A2"},
	{"id": "bg.rose", "name": "Rose", "price": 900, "top": "#FFEFF4", "bottom": "#FFAFC6", "thread": "#F38BA8", "level": 20},
	{"id": "bg.night", "name": "Night sky", "price": 2000, "top": "#3A3F7A", "bottom": "#1C1F45", "thread": "#7B82D8", "level": 50},
]
## Map themes: the ground leans towards "ground" by "mix", trees take "leaf" colours, and a
## weather drifts over the land.
const MAPS := [
	{"id": "map.spring", "name": "Spring", "price": 0, "ground": "#9DD36B", "mix": 0.0, "leaf": ["#3E8E41", "#5DB04F", "#8AD06A"], "weather": ""},
	{"id": "map.autumn", "name": "Autumn", "price": 3000, "ground": "#E3A857", "mix": 0.8, "leaf": ["#B5541C", "#E07A2E", "#F2B045"], "weather": "leaves", "level": 40},
	{"id": "map.winter", "name": "Winter", "price": 4000, "ground": "#F2F7FF", "mix": 0.86, "leaf": ["#2F6B5A", "#4F8F7A", "#E8F4FF"], "weather": "snow", "level": 60},
	{"id": "map.candy", "name": "Candy land", "price": 5000, "ground": "#FFC2DD", "mix": 0.85, "leaf": ["#E05297", "#FF8FC4", "#FFD1E8"], "weather": "sprinkles", "level": 90},
	{"id": "map.twilight", "name": "Twilight", "price": 6000, "ground": "#8A7FD6", "mix": 0.8, "leaf": ["#3B2F7A", "#5B4FB0", "#9D8FEA"], "weather": "fireflies", "level": 120},
]
const KINDS := {"purl": PURL, "fx": FX, "tiles": TILES, "bg": BACKGROUNDS, "map": MAPS}


static func items(kind: String) -> Array:
	return KINDS.get(kind, [])


static func kind_of(id: String) -> String:
	return id.get_slice(".", 0)


## The item with this id, or the free default of its kind when the id is unknown.
static func find(id: String) -> Dictionary:
	var list := items(kind_of(id))
	for it in list:
		if it["id"] == id:
			return it
	return list[0] if not list.is_empty() else {}


static func default_of(kind: String) -> String:
	return items(kind)[0]["id"]


static func colour(id: String, key: String) -> Color:
	return Color(String(find(id).get(key, "#FF00FF")))


## Level the player must reach before buying (0 = none).
static func level_of(id: String) -> int:
	return int(find(id).get("level", 0))
