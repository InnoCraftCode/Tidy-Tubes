class_name Styles
extends RefCounted
## The style shop catalogue (GDD section 8c): Purl's look, Purl's effect, the letter tiles, the
## background and the map theme. Bought with coins only, cosmetic only. Lit rows always stay
## honey-gold in every style: "lit = word" is the one rule the player reads, no skin may hide it.
## Ids are saved: never rename one; append new items only.
## 2026-11-26 (owner: "fill the store with skins and animations, the maps too, make them hard to
## get"): patterned Purls, Purl effects and map themes, with high prices and some "level" gates.
## 2026-12-24 (owner: "fill the shop and make the purchases expensive"): twice as many items, prices
## two to three times higher, ranks by price (rank_of). Styles bought before keep working for free.
## Optional keys: "level" (reach it before buying), "pattern"/"accent" (Purl), effect and map data.

static var PURL := [
	{"id": "purl.teal", "name": Tr.k("Teal"), "price": 0, "body": "#2A9D8F", "deep": "#1F7A6F"},
	{"id": "purl.rose", "name": Tr.k("Rose"), "price": 300, "body": "#E76F51", "deep": "#B9533A"},
	{"id": "purl.honey", "name": Tr.k("Honey"), "price": 300, "body": "#F2B134", "deep": "#C98A17"},
	{"id": "purl.lavender", "name": Tr.k("Lavender"), "price": 400, "body": "#9B8BD1", "deep": "#7465AE"},
	{"id": "purl.sky", "name": Tr.k("Sky"), "price": 400, "body": "#5DADE2", "deep": "#3A86BB"},
	{"id": "purl.forest", "name": Tr.k("Forest"), "price": 500, "body": "#5E9E5B", "deep": "#41763F"},
	{"id": "purl.plum", "name": Tr.k("Plum"), "price": 700, "body": "#A05C8E", "deep": "#7A3F6C"},
	{"id": "purl.peach", "name": Tr.k("Peach"), "price": 900, "body": "#FFB58A", "deep": "#D9875B"},
	{"id": "purl.mint", "name": Tr.k("Mint"), "price": 1000, "body": "#7FD8BE", "deep": "#4FAF93"},
	{"id": "purl.cocoa", "name": Tr.k("Cocoa"), "price": 1200, "body": "#8A5A44", "deep": "#5E3A2A"},
	{"id": "purl.cherry", "name": Tr.k("Cherry"), "price": 1600, "body": "#D7263D", "deep": "#A11528"},
	{"id": "purl.denim", "name": Tr.k("Denim"), "price": 1800, "body": "#4A6FA5", "deep": "#31507D", "level": 15},
	{"id": "purl.midnight", "name": Tr.k("Midnight"), "price": 2200, "body": "#2E3A6E", "deep": "#1B2347", "level": 20},
	{"id": "purl.polka", "name": Tr.k("Polka"), "price": 3000, "body": "#FF8FA3", "deep": "#D9667C", "pattern": "polka", "accent": "#FFFFFF", "level": 25},
	{"id": "purl.candy", "name": Tr.k("Candy"), "price": 4500, "body": "#FFFFFF", "deep": "#E5C9D3", "pattern": "stripes", "accent": "#F0524A", "level": 35},
	{"id": "purl.leopard", "name": Tr.k("Leopard"), "price": 6000, "body": "#E9B872", "deep": "#B9823F", "pattern": "leopard", "accent": "#5A3418", "level": 45},
	{"id": "purl.rainbow", "name": Tr.k("Rainbow"), "price": 7000, "body": "#FFF4E0", "deep": "#E8C9A0", "pattern": "rainbow", "level": 50},
	{"id": "purl.marble", "name": Tr.k("Marble"), "price": 9000, "body": "#F4F1EE", "deep": "#BDB5AE", "pattern": "marble", "accent": "#8D8580", "level": 60},
	{"id": "purl.gold", "name": Tr.k("Gold"), "price": 12000, "body": "#F7C948", "deep": "#B8860B", "pattern": "gold", "level": 80},
	{"id": "purl.lava", "name": Tr.k("Lava"), "price": 14000, "body": "#3A2226", "deep": "#1E1013", "pattern": "lava", "accent": "#FF7A2F", "level": 90},
	{"id": "purl.galaxy", "name": Tr.k("Galaxy"), "price": 16000, "body": "#2B1E5A", "deep": "#140C33", "pattern": "galaxy", "level": 120},
	{"id": "purl.pearl", "name": Tr.k("Pearl"), "price": 18000, "body": "#FBF3EE", "deep": "#D8C6C8", "pattern": "pearl", "accent": "#F6C6E0", "level": 110},
	{"id": "purl.crystal", "name": Tr.k("Crystal"), "price": 22000, "body": "#BFEBFF", "deep": "#7FC0E0", "pattern": "gem", "accent": "#FFFFFF", "level": 130},
	{"id": "purl.ruby", "name": Tr.k("Ruby"), "price": 28000, "body": "#D81E4B", "deep": "#8E0E2E", "pattern": "gem", "accent": "#FFB3C4", "level": 150},
	{"id": "purl.emerald", "name": Tr.k("Emerald"), "price": 32000, "body": "#12A06A", "deep": "#0A6A46", "pattern": "gem", "accent": "#B6FFDD", "level": 170},
	{"id": "purl.diamond", "name": Tr.k("Diamond"), "price": 45000, "body": "#EAF6FF", "deep": "#A9C8E0", "pattern": "diamond", "accent": "#FFFFFF", "level": 200},
	{"id": "purl.royal", "name": Tr.k("Royal"), "price": 60000, "body": "#6A2FB5", "deep": "#431A7A", "pattern": "royal", "accent": "#FFD34D", "level": 250},
]
## Effects around Purl (on the map, in the puzzle, in the shop).
static var FX := [
	{"id": "fx.none", "name": Tr.k("None"), "price": 0, "fx": "", "tint": "#FFFFFF"},
	{"id": "fx.sparkles", "name": Tr.k("Sparkles"), "price": 2200, "fx": "sparkles", "tint": "#FFD166"},
	{"id": "fx.hearts", "name": Tr.k("Hearts"), "price": 3000, "fx": "hearts", "tint": "#FF6B8B"},
	{"id": "fx.bubbles", "name": Tr.k("Bubbles"), "price": 3000, "fx": "bubbles", "tint": "#7CC8F2"},
	{"id": "fx.notes", "name": Tr.k("Music notes"), "price": 3500, "fx": "notes", "tint": "#8E6BE0", "level": 20},
	{"id": "fx.petals", "name": Tr.k("Petals"), "price": 4500, "fx": "petals", "tint": "#FF9FC2", "level": 30},
	{"id": "fx.snow", "name": Tr.k("Snowflakes"), "price": 5000, "fx": "snow", "tint": "#DFF3FF", "level": 35},
	{"id": "fx.stars", "name": Tr.k("Shooting stars"), "price": 6500, "fx": "stars", "tint": "#FFE38A", "level": 45},
	{"id": "fx.butterflies", "name": Tr.k("Butterflies"), "price": 8000, "fx": "butterflies", "tint": "#FF9A4D", "level": 55},
	{"id": "fx.aura", "name": Tr.k("Golden aura"), "price": 10000, "fx": "aura", "tint": "#FFC93C", "level": 70},
	{"id": "fx.comet", "name": Tr.k("Comet trail"), "price": 13000, "fx": "comet", "tint": "#9EE7FF", "level": 100},
	{"id": "fx.goldrain", "name": Tr.k("Gold rain"), "price": 18000, "fx": "goldrain", "tint": "#FFC93C", "level": 110},
	{"id": "fx.fireworks", "name": Tr.k("Fireworks"), "price": 24000, "fx": "fireworks", "tint": "#FF6BA8", "level": 140},
	{"id": "fx.diamonds", "name": Tr.k("Diamonds"), "price": 32000, "fx": "diamonds", "tint": "#BDEBFF", "level": 170},
	{"id": "fx.halo", "name": Tr.k("Royal halo"), "price": 50000, "fx": "halo", "tint": "#FFD34D", "level": 220},
]
static var TILES := [
	{"id": "tiles.classic", "name": Tr.k("Classic"), "price": 0, "face": "#FFFFFF", "edge": "#DCC7A3", "ink": "#3B2F2F"},
	{"id": "tiles.mint", "name": Tr.k("Mint"), "price": 400, "face": "#E6F6EF", "edge": "#B3D9C6", "ink": "#24453A"},
	{"id": "tiles.blush", "name": Tr.k("Blush"), "price": 400, "face": "#FDEDEC", "edge": "#E6C0BE", "ink": "#4A2B2B"},
	{"id": "tiles.linen", "name": Tr.k("Linen"), "price": 500, "face": "#F6EEDF", "edge": "#D3C09C", "ink": "#3B2F2F"},
	{"id": "tiles.slate", "name": Tr.k("Slate"), "price": 800, "face": "#33405A", "edge": "#1E2738", "ink": "#FBF1DE"},
	{"id": "tiles.mocha", "name": Tr.k("Mocha"), "price": 1000, "face": "#E9DAD0", "edge": "#B79A88", "ink": "#3E2620"},
	{"id": "tiles.sage", "name": Tr.k("Sage"), "price": 1000, "face": "#E4ECD9", "edge": "#AFC09A", "ink": "#2F3F22"},
	{"id": "tiles.lilac", "name": Tr.k("Lilac"), "price": 1400, "face": "#EFE7FF", "edge": "#C4B2EC", "ink": "#3A2A5C"},
	{"id": "tiles.lemon", "name": Tr.k("Lemon"), "price": 1400, "face": "#FFF8D6", "edge": "#E8D27A", "ink": "#4A3C10"},
	{"id": "tiles.blossom", "name": Tr.k("Blossom"), "price": 1800, "face": "#FFE3EE", "edge": "#EDA9C4", "ink": "#5A1F3A", "level": 15},
	{"id": "tiles.ocean", "name": Tr.k("Ocean"), "price": 2600, "face": "#DDF3FF", "edge": "#7FB8DA", "ink": "#0F3550", "level": 25},
	{"id": "tiles.coal", "name": Tr.k("Coal"), "price": 4000, "face": "#2A2A30", "edge": "#111114", "ink": "#FFD166", "level": 40},
	{"id": "tiles.jade", "name": Tr.k("Jade"), "price": 5000, "face": "#BFE8D2", "edge": "#5FAF8A", "ink": "#0F3D2A", "level": 45},
	{"id": "tiles.rosegold", "name": Tr.k("Rose gold"), "price": 6500, "face": "#F8D9CF", "edge": "#C98D7B", "ink": "#4A2420", "level": 60},
	{"id": "tiles.amethyst", "name": Tr.k("Amethyst"), "price": 8000, "face": "#6E4AA8", "edge": "#45297A", "ink": "#F8EEFF", "level": 65},
	{"id": "tiles.sapphire", "name": Tr.k("Sapphire"), "price": 11000, "face": "#1F4FA8", "edge": "#12306E", "ink": "#EAF2FF", "level": 85},
	{"id": "tiles.ruby", "name": Tr.k("Ruby"), "price": 14000, "face": "#A81338", "edge": "#6B0820", "ink": "#FFEAF0", "level": 105},
	{"id": "tiles.emerald", "name": Tr.k("Emerald"), "price": 18000, "face": "#0E6B4A", "edge": "#07402B", "ink": "#E6FFF3", "level": 125},
	{"id": "tiles.pearl", "name": Tr.k("Pearl"), "price": 24000, "face": "#FCF6F6", "edge": "#D9BFCB", "ink": "#4A3040", "level": 145},
	{"id": "tiles.obsidian", "name": Tr.k("Obsidian"), "price": 28000, "face": "#17151F", "edge": "#3E2F66", "ink": "#D9C8FF", "level": 165},
	{"id": "tiles.platinum", "name": Tr.k("Platinum"), "price": 36000, "face": "#DDE3EA", "edge": "#8E9BAA", "ink": "#1F2933", "level": 190},
	{"id": "tiles.diamond", "name": Tr.k("Diamond"), "price": 50000, "face": "#E3F6FF", "edge": "#6FC3EC", "ink": "#0B3A5C", "level": 230},
]
static var BACKGROUNDS := [
	{"id": "bg.cream", "name": Tr.k("Honey"), "price": 0, "top": "#FFF0D2", "bottom": "#FFC48F", "thread": "#F2AE70"},
	{"id": "bg.meadow", "name": Tr.k("Meadow"), "price": 500, "top": "#EEFADF", "bottom": "#A8DD84", "thread": "#86C766"},
	{"id": "bg.dusk", "name": Tr.k("Dusk"), "price": 500, "top": "#F4EAFF", "bottom": "#C7A6F0", "thread": "#AC86DA"},
	{"id": "bg.ocean", "name": Tr.k("Ocean"), "price": 500, "top": "#E3F6FF", "bottom": "#86C8EE", "thread": "#64B0DE"},
	{"id": "bg.sunset", "name": Tr.k("Sunset"), "price": 700, "top": "#FFE8D6", "bottom": "#FF9C88", "thread": "#F27E6A"},
	{"id": "bg.peach", "name": Tr.k("Peach"), "price": 900, "top": "#FFF1E6", "bottom": "#FFC2A1", "thread": "#F39B74"},
	{"id": "bg.lavender", "name": Tr.k("Lavender"), "price": 1300, "top": "#F6F0FF", "bottom": "#C9B6F2", "thread": "#A58CDD"},
	{"id": "bg.mint", "name": Tr.k("Mint"), "price": 1600, "top": "#E9FFF6", "bottom": "#8FE3C3", "thread": "#5CC9A2"},
	{"id": "bg.rose", "name": Tr.k("Rose"), "price": 2200, "top": "#FFEFF4", "bottom": "#FFAFC6", "thread": "#F38BA8", "level": 20},
	{"id": "bg.lagoon", "name": Tr.k("Lagoon"), "price": 3000, "top": "#E2FFFB", "bottom": "#6FD6CF", "thread": "#3DB4AE", "level": 30},
	{"id": "bg.sakura", "name": Tr.k("Sakura"), "price": 4000, "top": "#FFF4F8", "bottom": "#FFB9D2", "thread": "#F088AE", "level": 40},
	{"id": "bg.night", "name": Tr.k("Night sky"), "price": 5000, "top": "#3A3F7A", "bottom": "#1C1F45", "thread": "#7B82D8", "level": 50},
	{"id": "bg.silk", "name": Tr.k("Autumn silk"), "price": 6500, "top": "#FFF0DC", "bottom": "#E9A66B", "thread": "#C97B3C", "level": 55},
	{"id": "bg.arctic", "name": Tr.k("Arctic"), "price": 8500, "top": "#F7FCFF", "bottom": "#AFD8F2", "thread": "#7DB8DE", "level": 70},
	{"id": "bg.champagne", "name": Tr.k("Champagne"), "price": 12000, "top": "#FFFBF0", "bottom": "#EBD3A0", "thread": "#CDA95F", "level": 95},
	{"id": "bg.rosegold", "name": Tr.k("Rose gold"), "price": 16000, "top": "#FFF3EE", "bottom": "#E8AE9C", "thread": "#C67F6B", "level": 120},
	{"id": "bg.opal", "name": Tr.k("Opal"), "price": 26000, "top": "#F3FFFB", "bottom": "#C9B8F5", "thread": "#7FD3D0", "level": 160},
	{"id": "bg.velvet", "name": Tr.k("Royal velvet"), "price": 40000, "top": "#F5E8FF", "bottom": "#A070D6", "thread": "#D9A93A", "level": 210},
]
## Map themes: the ground leans towards "ground" by "mix", trees take "leaf" colours, and a
## weather drifts over the land.
static var MAPS := [
	{"id": "map.spring", "name": Tr.k("Spring"), "price": 0, "ground": "#9DD36B", "mix": 0.0, "leaf": ["#3E8E41", "#5DB04F", "#8AD06A"], "weather": ""},
	{"id": "map.autumn", "name": Tr.k("Autumn"), "price": 8000, "ground": "#E3A857", "mix": 0.8, "leaf": ["#B5541C", "#E07A2E", "#F2B045"], "weather": "leaves", "level": 40},
	{"id": "map.sakura", "name": Tr.k("Sakura"), "price": 10000, "ground": "#CFE8A9", "mix": 0.6, "leaf": ["#E0709B", "#FF9FC2", "#FFD6E6"], "weather": "petals", "level": 50},
	{"id": "map.winter", "name": Tr.k("Winter"), "price": 11000, "ground": "#F2F7FF", "mix": 0.86, "leaf": ["#2F6B5A", "#4F8F7A", "#E8F4FF"], "weather": "snow", "level": 60},
	{"id": "map.tropics", "name": Tr.k("Tropics"), "price": 13000, "ground": "#7FE0B0", "mix": 0.75, "leaf": ["#0E8A6A", "#21B58A", "#8FF0B8"], "weather": "bubbles", "level": 75},
	{"id": "map.candy", "name": Tr.k("Candy land"), "price": 14000, "ground": "#FFC2DD", "mix": 0.85, "leaf": ["#E05297", "#FF8FC4", "#FFD1E8"], "weather": "sprinkles", "level": 90},
	{"id": "map.twilight", "name": Tr.k("Twilight"), "price": 18000, "ground": "#8A7FD6", "mix": 0.8, "leaf": ["#3B2F7A", "#5B4FB0", "#9D8FEA"], "weather": "fireflies", "level": 120},
	{"id": "map.dunes", "name": Tr.k("Golden dunes"), "price": 22000, "ground": "#F1CF87", "mix": 0.88, "leaf": ["#6F8F3A", "#93B04E", "#D6D98A"], "weather": "sand", "level": 130},
	{"id": "map.lavender", "name": Tr.k("Lavender fields"), "price": 26000, "ground": "#C3A9EE", "mix": 0.72, "leaf": ["#5B7F4A", "#8A6BD0", "#CDB6FF"], "weather": "petals", "level": 150},
	{"id": "map.volcano", "name": Tr.k("Volcano"), "price": 38000, "ground": "#6B4A4A", "mix": 0.86, "leaf": ["#3A2626", "#7A2E22", "#E8622C"], "weather": "embers", "level": 180},
	{"id": "map.starlight", "name": Tr.k("Starlight"), "price": 60000, "ground": "#4A5AA8", "mix": 0.85, "leaf": ["#26306E", "#4C63C4", "#A9C2FF"], "weather": "stars", "level": 250},
]
static var KINDS := {"purl": PURL, "fx": FX, "tiles": TILES, "bg": BACKGROUNDS, "map": MAPS}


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


## How precious a style is, by its price: "" (everyday), "rare", "epic" or "legendary".
const RANKS := [[25000, "legendary"], [10000, "epic"], [4000, "rare"]]
static var RANK_NAMES := {"rare": Tr.k("Rare"), "epic": Tr.k("Epic"), "legendary": Tr.k("Legendary")}


static func rank_of(id: String) -> String:
	var price := int(find(id).get("price", 0))
	for r in RANKS:
		if price >= int(r[0]):
			return r[1]
	return ""


## 25000 -> "25 000": long prices read at a glance (a no-break space, so never split).
static func money(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "\u00a0" + s.right(3) + out
		s = s.left(-3)
	return ("-" if n < 0 else "") + s + out
