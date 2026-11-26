class_name PuzzleGen
extends RefCounted
## Builds every puzzle from a number: the campaign level or the day. Same number, same puzzle,
## on every phone (SeedRng). Changing anything here or the ORDER of the word files changes the
## existing levels: append words at the end of the files only.

const DAILY_ROWS := 5
const DAILY_COLS := 5
const TIES_FROM := 81            ## first level that may have two columns tied together
const TIES_EVERY := 3            ## then one level in three
const THEMES_FROM := 20          ## every 10th level from here is a themed board

## Themed boards: all designed words on one subject. Every word must be in the accept lists
## (tested). Append themes at the end only: the theme of a level is (level / 10) % count.
const THEMES := [
	{"name": "Animals",
		"w4": ["BEAR", "DEER", "FROG", "GOAT", "HAWK", "LAMB", "LION", "MOLE", "MOTH", "MULE", "SWAN", "TOAD", "WOLF", "DUCK", "CRAB", "SEAL", "FISH", "BIRD", "HARE", "CROW", "DOVE", "LARK", "NEWT", "PONY"],
		"w5": ["CAMEL", "EAGLE", "HORSE", "MOUSE", "OTTER", "ROBIN", "SHEEP", "SNAIL", "TIGER", "ZEBRA", "WHALE", "KOALA", "PANDA", "GOOSE", "LLAMA", "MOOSE", "SHARK", "SKUNK", "SLOTH", "SQUID", "TROUT", "BISON", "FINCH", "HERON", "RAVEN"]},
	{"name": "Kitchen",
		"w4": ["BOWL", "CAKE", "DISH", "FORK", "OVEN", "MEAL", "MILK", "RICE", "SALT", "SOUP", "STEW", "TART", "COOK", "MINT", "HERB", "LIME", "PEAR", "PLUM", "BEAN", "BEEF", "CORN", "LOAF", "TUNA"],
		"w5": ["APPLE", "BACON", "BREAD", "CANDY", "CREAM", "DOUGH", "FLOUR", "FRUIT", "GRAPE", "HONEY", "JUICE", "LEMON", "MELON", "ONION", "PASTA", "PEACH", "PIZZA", "SALAD", "SAUCE", "SPOON", "SUGAR", "TOAST", "WHEAT", "KNIFE", "LADLE", "PLATE", "MANGO", "OLIVE", "SPICE", "COCOA"]},
	{"name": "Garden",
		"w4": ["BUSH", "FERN", "LEAF", "LILY", "MOSS", "POND", "ROSE", "SEED", "SOIL", "STEM", "TREE", "VINE", "WEED", "ROOT", "BULB", "IRIS", "SAGE", "RAKE", "HOSE", "PATH"],
		"w5": ["BLOOM", "DAISY", "GRASS", "HEDGE", "MAPLE", "PETAL", "TULIP", "SHRUB", "THORN", "PLANT", "SHADE", "LILAC", "PEONY", "POPPY", "ASTER", "BASIL", "CEDAR", "BIRCH", "GROVE", "FIELD"]},
	{"name": "Travel",
		"w4": ["BOAT", "SHIP", "ROAD", "TRIP", "TOUR", "CAMP", "DUNE", "CAVE", "CITY", "PORT", "PIER", "TAXI", "BIKE", "TENT", "LAKE", "HIKE", "GATE", "VISA", "SAIL", "RAFT"],
		"w5": ["BEACH", "CABIN", "COAST", "FERRY", "HOTEL", "LODGE", "PLANE", "TRAIN", "ROUTE", "TRAIL", "OASIS", "OCEAN", "RIVER", "CANOE", "YACHT", "GLOBE", "GUIDE", "CARGO", "KAYAK", "TOWER", "PLAZA", "CLIFF", "CORAL"]},
	{"name": "Weather",
		"w4": ["RAIN", "SNOW", "WIND", "MIST", "HAIL", "GUST", "COLD", "WARM", "HEAT", "HAZE", "GALE", "DUSK", "DAWN", "COOL", "DAMP", "CALM"],
		"w5": ["STORM", "CLOUD", "FROST", "SUNNY", "WINDY", "RAINY", "FOGGY", "MISTY", "HUMID", "CHILL", "FLOOD", "SLEET", "DUSTY", "BALMY", "MUGGY"]},
	{"name": "Music",
		"w4": ["BAND", "BASS", "DRUM", "HARP", "HORN", "NOTE", "SONG", "TUNE", "BEAT", "SOLO", "LUTE", "DUET", "HYMN", "JAZZ", "LYRE", "GONG"],
		"w5": ["PIANO", "FLUTE", "BANJO", "CELLO", "CHOIR", "CHORD", "OPERA", "ORGAN", "TEMPO", "TENOR", "VIOLA", "DANCE", "MUSIC", "LYRIC", "RHYME", "WALTZ", "TONES", "SCALE"]},
]


## Board size for a campaign level: [rows, cols]. Small boards teach, then 5 x 5 forever.
static func size_for(level: int) -> Array:
	if level <= 3:
		return [3, 3]
	if level <= 12:
		return [3, 4]
	if level <= 30:
		return [4, 4]
	if level <= 60:
		return [4, 5]
	return [5, 5]


static func level(n: int, words: WordList) -> LoomState:
	var s := size_for(n)
	var t := theme_index(n)
	var pool: Array = [] if t < 0 else THEMES[t]["w%d" % s[1]]
	return build(n * 7919 + 17, s[0], s[1], words, has_tie(n), pool)


## Index in THEMES of a themed level, -1 for an ordinary one.
static func theme_index(n: int) -> int:
	if n < THEMES_FROM or n % 10 != 0:
		return -1
	return (n / 10) % THEMES.size()


static func theme_name(n: int) -> String:
	var t := theme_index(n)
	return "" if t < 0 else THEMES[t]["name"]


## Levels where two columns are tied and slide together (a new idea once 5 x 5 is familiar).
static func has_tie(n: int) -> bool:
	return n >= TIES_FROM and n % TIES_EVERY == 0


## Days since 1970-01-01 (UTC) for a Unix time: the number of the daily puzzle.
static func day_number(unix_time: int) -> int:
	return int(floor(unix_time / 86400.0))


static func daily(day: int, words: WordList) -> LoomState:
	return build(day * 104729 + 5, DAILY_ROWS, DAILY_COLS, words)


## `rows` different words of `cols` letters, then every column slid at random. The scramble is
## redrawn until it needs enough moves (the hardest possible is cols - 1: the other columns
## can always be brought to the one left alone).
## With `tie`, two columns form one group; the scramble slides groups, so the designed words
## can always be reached again.
static func build(seed_value: int, rows: int, cols: int, words: WordList, tie := false, theme_pool: Array = []) -> LoomState:
	var rng := SeedRng.new(seed_value)
	var pool: Array = theme_pool if not theme_pool.is_empty() else words.of_length(cols)
	var chosen := []
	while chosen.size() < rows:
		var w: String = pool[rng.below(pool.size())]
		if not chosen.has(w):
			chosen.append(w)
	var groups := []
	for c in cols:
		groups.append(c)
	if tie:
		var a := rng.below(cols)
		var b := (a + 1 + rng.below(cols - 1)) % cols
		groups[b] = groups[a]
	var wanted := maxi(1, cols - (3 if tie else 2))
	var best: LoomState = null
	var best_par := -1
	for attempt in 40:
		var slide := {}
		var offsets := []
		for c in cols:
			if not slide.has(groups[c]):
				slide[groups[c]] = rng.below(rows)
			offsets.append(slide[groups[c]])
		var state := LoomState.make(chosen, offsets, groups)
		var p := LoomSolver.par(state, words)
		if p > best_par:
			best = state
			best_par = p
		if p >= wanted:
			break
	return best
