class_name PuzzleGen
extends RefCounted
## Builds every puzzle from a number: the campaign level or the day. Same number, same puzzle,
## on every phone (SeedRng). Rules version 2 (2026-11-30, nobody had played version 1). From the
## first public release on, changing anything here or the ORDER of the word files changes the
## existing levels: append only, and keep the FROZEN test green.
##
## Difficulty goes in waves of ten levels (WAVE): it climbs to a peak at the ninth, and the tenth
## is a themed breather. Words come from shuffled decks, so a word rests for a long time before it
## comes back. Four twists join one by one (TWISTS), each first met alone on an easy board.

const DAILY_ROWS := 5
const DAILY_COLS := 5
const THEMES_FROM := 20          ## every 10th level from here is a themed board
const COMBO_FROM := 90           ## peaks mix two twists from here
## Share of the hardest possible par, by place in the wave of ten.
const WAVE := [0.4, 0.5, 0.5, 0.65, 0.7, 0.7, 0.7, 0.85, 1.0, 0.5]
## [name, first level]: a nailed column never moves, tied columns slide together, veiled letters
## hide until their row is a word, mirror columns slide in opposite directions.
const TWISTS := [["nail", 22], ["tie", 42], ["veil", 72], ["mirror", 112]]
const DAILY_WAVE := [0.5, 0.5, 0.7, 0.75, 0.75, 1.0, 1.0]   ## Monday (easy) to Sunday (expert)
const DAILY_TWISTS := [[], [], ["nail"], ["tie"], ["veil"], ["mirror"], ["nail", "veil"]]
## How many words at the start of each file are the everyday ones: early levels use them first.
const COMMON := {3: 321, 4: 700, 5: 620}
const THEME_REST := 20           ## a themed board avoids the words of the levels this close

## Themed boards: all designed words on one subject. Every word must be in the accept lists
## (tested). Append themes at the end only: Collections saves their index.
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
	{"name": "Home",
		"w4": ["DOOR", "WALL", "ROOF", "ROOM", "LAMP", "SOFA", "DESK", "SINK", "BATH", "HALL", "YARD", "OVEN", "TILE", "GATE", "BELL", "LOCK", "SHED", "STEP", "NOOK", "BUNK", "VASE", "IRON", "BOWL", "TRAY", "FORK", "HOOK", "PANE", "DUCT", "VENT", "BEAM"],
		"w5": ["ATTIC", "SHELF", "PORCH", "QUILT", "COUCH", "TABLE", "CHAIR", "FLOOR", "HOUSE", "STAIR", "TOWEL", "BROOM", "BRUSH", "FRAME", "CLOCK", "LINEN", "LODGE", "PATIO", "VILLA", "CABIN", "STOVE", "LIGHT", "PAINT", "BRICK", "PLANK", "LEDGE", "DECOR", "STUDY", "LATCH", "ALARM"]},
	{"name": "Clothes",
		"w4": ["BELT", "BOOT", "COAT", "CAPE", "GOWN", "ROBE", "SHOE", "SOCK", "VEST", "SUIT", "HOOD", "CUFF", "LACE", "SILK", "WOOL", "SASH", "KILT", "TUTU", "CORD", "SEAM", "VEIL", "MITT", "TOGA", "SARI"],
		"w5": ["CLOAK", "SHIRT", "SKIRT", "SCARF", "DRESS", "GLOVE", "APRON", "DENIM", "TWEED", "SATIN", "LINEN", "CLOTH", "JEWEL", "CROWN", "BERET", "PARKA", "SHAWL", "FROCK", "BOOTS", "TUNIC", "PLEAT", "ANKLE", "HEELS", "VISOR", "PLAID", "WEAVE", "WOOLY", "KHAKI", "LAPEL", "JEANS", "BADGE", "BROOD"]},
	{"name": "Sea",
		"w4": ["BOAT", "CRAB", "FISH", "WAVE", "TIDE", "SAIL", "SAND", "PORT", "PIER", "DECK", "REEF", "SURF", "GULL", "CLAM", "KELP", "HULL", "MAST", "DOCK", "COVE", "SEAL", "TUNA", "SWIM", "ORCA", "SALT", "BUOY"],
		"w5": ["COAST", "OCEAN", "BEACH", "SHARK", "WHALE", "CORAL", "SHELL", "CANOE", "FERRY", "YACHT", "SQUID", "PEARL", "DIVER", "OASIS", "OTTER", "SHORE", "FLOAT", "BARGE", "ALGAE", "CONCH", "DEPTH", "INLET", "ISLET", "KAYAK", "KRILL", "CARGO", "CRANE", "FOAMY", "FJORD", "SHOAL", "PRAWN", "TROUT", "NAVAL", "SUNNY"]},
	{"name": "Sport",
		"w4": ["BALL", "GAME", "GOAL", "TEAM", "RACE", "KICK", "JUMP", "RIDE", "SWIM", "GOLF", "POLO", "JUDO", "PASS", "SHOT", "SKIP", "POOL", "RINK", "CLUB", "BOOT", "BIKE", "DIVE", "SURF", "YOGA", "HIKE"],
		"w5": ["MEDAL", "COACH", "TRACK", "SCORE", "SKATE", "RIDER", "MATCH", "FIELD", "SPORT", "RUGBY", "RELAY", "CYCLE", "COURT", "TEMPO", "RACER", "THROW", "CATCH", "BOXER", "SKIER", "RALLY", "CHESS", "BINGO", "DERBY", "DODGE", "FENCE", "ARENA", "PITCH", "TRIAL", "VAULT", "JUDGE", "DRILL", "SWEAT", "SERVE", "SQUAD", "TITLE", "CLIMB"]},
	{"name": "Work",
		"w4": ["DESK", "FILE", "MAIL", "NOTE", "PLAN", "BOOK", "PAGE", "TEAM", "BOSS", "CHEF", "COOK", "FARM", "MILL", "SHOP", "BANK", "TASK", "HIRE", "TYPE", "CARD", "FIRM", "DEAL", "SELL", "SHIP", "CLAY", "TOOL", "LAMP"],
		"w5": ["BAKER", "CLERK", "JUDGE", "NURSE", "PILOT", "COACH", "GUARD", "TUTOR", "ACTOR", "MINER", "MASON", "MEDIC", "MAYOR", "CHIEF", "BUYER", "OWNER", "TRADE", "ORDER", "DRAFT", "PRINT", "PHONE", "PAPER", "STAMP", "SKILL", "STAFF", "SHIFT", "RANCH", "LODGE", "DIARY", "MAKER"]},
	{"name": "Feelings",
		"w4": ["CALM", "GLAD", "KIND", "LOVE", "HOPE", "CARE", "BOLD", "COSY", "KEEN", "WARM", "JOKE", "LUCK", "GRIN", "EASY", "FREE"],
		"w5": ["BRAVE", "HAPPY", "JOLLY", "PROUD", "MERRY", "EAGER", "FUNNY", "SILLY", "LOYAL", "SUNNY", "QUIET", "PEACE", "CHARM", "CHEER", "SMILE", "LAUGH", "TRUST", "DREAM", "FAITH", "GRACE", "LUCKY", "SWEET", "RELAX", "WITTY", "PERKY", "GIDDY", "BLISS", "MIRTH", "HEART", "ENJOY", "MOODY", "SHYLY", "TENSE", "UPSET", "SORRY", "BONNY", "BRAVO", "GLORY", "DANDY", "ZESTY", "PEPPY"]},
]

static var _decks := {}          ## [seed, cols] -> Array of shuffled words (one epoch)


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
	var chosen := themed_words(n, words) if theme_index(n) >= 0 else deck_words(n, words)
	# the waves themselves climb gently over the first few hundred levels
	var share := minf(1.0, float(WAVE[(n - 1) % 10]) + minf(0.15, n / 3000.0))
	return _arrange(n * 7919 + 17, chosen, twists_for(n), share, words)


## The twists of a level (see TWISTS). A twist's first level has it alone.
static func twists_for(n: int) -> Array:
	var known := []
	for t in TWISTS:
		if n == t[1]:
			return [t[0]]
		if n > t[1]:
			known.append(t[0])
	var place := (n - 1) % 10
	if known.is_empty() or not place in [2, 4, 6, 7, 8]:
		return []
	var turn := (n / 10) * 5 + [2, 4, 6, 7, 8].find(place)
	var first: String = known[turn % known.size()]
	if place == 8 and n >= COMBO_FROM:
		var second: String = known[(turn + 1 + (n / 10) % (known.size() - 1)) % known.size()]
		# tied and mirror columns both take a pair: the veil stands in for one of them
		if [first, second].has("tie") and [first, second].has("mirror"):
			second = "veil"
		if second != first:
			return [first, second]
	return [first]


## The twist a level introduces, "" for none.
static func introduces(n: int) -> String:
	for t in TWISTS:
		if n == t[1]:
			return t[0]
	return ""


# ------------------------------------------------------------------ words

## One epoch of the deck: the everyday words first, the others after, each half shuffled in two
## parts that keep their place from epoch to epoch. A word therefore rests for at least about half
## of the deck before it comes back.
static func _deck(seed_value: int, cols: int, epoch: int, words: WordList) -> Array:
	var key := [seed_value, cols, epoch, words.of_length(cols).size()]
	if _decks.has(key):
		return _decks[key]
	var pool := words.of_length(cols)
	var common := mini(int(COMMON.get(cols, pool.size())), pool.size())
	var out := []
	for span in [[0, common], [common, pool.size()]]:
		var part := pool.slice(span[0], span[1])
		_shuffle(part, SeedRng.new(seed_value * 31 + cols))
		var half := part.size() / 2
		for piece in [part.slice(0, half), part.slice(half)]:
			_shuffle(piece, SeedRng.new(seed_value * 131 + cols * 17 + epoch * 7919 + out.size()))
			out.append_array(piece)
	if _decks.size() > 12:
		_decks.clear()
	_decks[key] = out
	return out


static func _shuffle(list: Array, rng: SeedRng) -> void:
	for i in range(list.size() - 1, 0, -1): # Fisher-Yates with the frozen generator
		var j := rng.below(i + 1)
		var keep = list[i]
		list[i] = list[j]
		list[j] = keep


## `count` words from place `start` of an endless deck.
static func _deal(seed_value: int, cols: int, start: int, count: int, words: WordList) -> Array:
	var n := words.of_length(cols).size()
	var out := []
	var i := start
	while out.size() < count:
		var w: String = _deck(seed_value, cols, i / n, words)[i % n]
		if not out.has(w):
			out.append(w)
		i += 1
	return out


## The words an ordinary level is built from.
static func deck_words(n: int, words: WordList) -> Array:
	var s := size_for(n)
	var start := (n - 1) * 3
	if n > 60:
		start = 30 * 4 + (n - 61) * 5
	elif n > 30:
		start = (n - 31) * 4
	elif n > 12:
		start = 9 * 3 + (n - 13) * 4
	elif n > 3:
		start = (n - 4) * 3
	return _deal(2026, s[1], start, s[0], words)


static func themed_words(n: int, words: WordList) -> Array:
	var s := size_for(n)
	var near := {}
	for k in range(maxi(1, n - THEME_REST), n + THEME_REST + 1):
		if theme_index(k) < 0:
			for w in deck_words(k, words):
				near[w] = true
		elif k != n: # two themes may share words ("BEACH")
			for w in THEMES[theme_index(k)]["w%d" % s[1]]:
				near[w] = true
	var pool: Array = THEMES[theme_index(n)]["w%d" % s[1]].duplicate()
	_shuffle(pool, SeedRng.new(theme_index(n) * 101 + s[1]))
	var start := (n / 10 / THEMES.size()) * int(s[0])
	var out := []
	for pass_i in 2: # rested words first; the others only if the theme runs out of them
		for i in pool.size():
			var w: String = pool[(start + i) % pool.size()]
			if out.size() < s[0] and not out.has(w) and (pass_i == 1 or not near.has(w)):
				out.append(w)
	return out


## Index in THEMES of a themed level, -1 for an ordinary one.
static func theme_index(n: int) -> int:
	if n < THEMES_FROM or n % 10 != 0:
		return -1
	return (n / 10) % THEMES.size()


static func theme_name(n: int) -> String:
	var t := theme_index(n)
	return "" if t < 0 else THEMES[t]["name"]


# ------------------------------------------------------------------ days

## Days since 1970-01-01 (UTC) for a Unix time: the number of the daily puzzle.
static func day_number(unix_time: int) -> int:
	return int(floor(unix_time / 86400.0))


## 0 = Monday ... 6 = Sunday (1970-01-01 was a Thursday).
static func weekday(day: int) -> int:
	return posmod(day + 3, 7)


static func daily(day: int, words: WordList) -> LoomState:
	var d := weekday(day)
	var chosen := _deal(4099, DAILY_COLS, posmod(day, 100000) * DAILY_ROWS, DAILY_ROWS, words)
	return _arrange(day * 104729 + 5, chosen, DAILY_TWISTS[d], DAILY_WAVE[d], words)


# ------------------------------------------------------------------ boards

## A plain board from any seed (Word Rush): random everyday words, then scrambled.
static func build(seed_value: int, rows: int, cols: int, words: WordList, share := 0.7) -> LoomState:
	var rng := SeedRng.new(seed_value)
	var pool := words.of_length(cols)
	var common := mini(int(COMMON.get(cols, pool.size())), pool.size())
	var chosen := []
	while chosen.size() < rows:
		var w: String = pool[rng.below(common)]
		if not chosen.has(w):
			chosen.append(w)
	return _arrange(seed_value, chosen, [], share, words)


## The hardest par a board of this shape can have.
static func hardest(rows: int, cols: int, twists: Array) -> int:
	var groups := cols - (1 if twists.has("tie") or twists.has("mirror") else 0)
	if twists.has("nail"):
		return groups - 1
	if twists.has("mirror"):
		return groups - 1 # the mirror pair already fixes where every row goes, nearly
	return groups - ceili(float(groups) / rows)


## Scrambles the chosen words with the twists until the par is the wanted share of the hardest.
static func _arrange(seed_value: int, chosen: Array, twists: Array, share: float, words: WordList) -> LoomState:
	var rng := SeedRng.new(seed_value)
	var rows := chosen.size()
	var cols := String(chosen[0]).length()
	var groups := []
	var dirs := []
	for c in cols:
		groups.append(c)
		dirs.append(1)
	if twists.has("tie") or twists.has("mirror"):
		var a := rng.below(cols)
		var b := (a + 1 + rng.below(cols - 1)) % cols
		groups[b] = groups[a]
		if twists.has("mirror"):
			dirs[b] = -1
	var nailed := -1
	if twists.has("nail"):
		var alone := []
		for c in cols:
			if groups.count(groups[c]) == 1:
				alone.append(c)
		nailed = alone[rng.below(alone.size())]
	var veils := {}
	if twists.has("veil"):
		while veils.size() < rows - 2: # different rows, so no word is hidden more than once
			var cell := Vector2i(veils.size(), rng.below(cols))
			veils[cell] = true
	var wanted := maxi(1, roundi(share * hardest(rows, cols, twists)))
	var best: LoomState = null
	var best_gap := 99.0
	for attempt in 150:
		var slide := {}
		var offsets := []
		for c in cols:
			if not slide.has(groups[c]):
				slide[groups[c]] = rng.below(rows)
			offsets.append(slide[groups[c]] * dirs[c])
		var state := LoomState.make(chosen, offsets, groups)
		for c in cols:
			state.dir[c] = dirs[c]
		state.nailed = nailed
		state.veils = veils
		var reach := _design_par(state)
		if best != null and reach < wanted:
			continue # cannot be harder than the way back to its own words
		var p := LoomSolver.par(state, words)
		if p < 1:
			continue
		# rows already lit at the start make a board look half done
		var gap := absf(p - wanted) + (0.4 * maxi(0, state.lit_rows(words).count(true) - 1))
		if gap < best_gap:
			best = state
			best_gap = gap
		if gap == 0.0:
			break
	return best


## Moves back to the designed words, in any rotation: never less than the par.
static func _design_par(state: LoomState) -> int:
	var best := 99
	for k in state.rows:
		var d := 0
		var ok := true
		for g in state.groups():
			var steps := -1
			for c in state.cols:
				if state.group[c] == g:
					var need := posmod((k - state.offset[c]) * state.dir[c], state.rows)
					if steps >= 0 and steps != need:
						ok = false
					steps = need
			if steps != 0:
				d += 1
				ok = ok and (state.nailed < 0 or state.group[state.nailed] != g)
		if ok:
			best = mini(best, d)
	return best
