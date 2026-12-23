class_name PuzzleGen
extends RefCounted
## Builds every puzzle from a number: the campaign level or the day. Same number, same puzzle,
## on every phone (SeedRng). Rules version 3 (2026-12-21: rows slide too, every level changed once,
## asked by the owner; version 2 dated 2026-11-30). From the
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
const ROWS_FROM := 4             ## boards are scrambled with row slides from here (rows always slide)
## Share of the hardest possible par, by place in the wave of ten.
const WAVE := [0.4, 0.5, 0.5, 0.65, 0.7, 0.7, 0.7, 0.85, 1.0, 0.5]
## [name, first level]: a nailed column never moves, tied columns slide together, veiled letters
## hide until their row is a word, mirror columns slide in opposite directions.
const TWISTS := [["nail", 22], ["tie", 42], ["veil", 72], ["mirror", 112]]
const DAILY_WAVE := [0.5, 0.5, 0.7, 0.75, 0.75, 1.0, 1.0]   ## Monday (easy) to Sunday (expert)
const DAILY_TWISTS := [[], [], ["nail"], ["tie"], ["veil"], ["mirror"], ["nail", "veil"]]
## How many words at the start of each file are the everyday ones: early levels use them first.
const COMMON := {3: 321, 4: 700, 5: 620}
## Difficulty the player picks in Settings (saved as an index: never reorder). Each step moves the
## wanted share of the hardest par; the daily puzzle and Word Rush stay the same for everyone.
static var DIFFICULTIES := [Tr.k("Very easy"), Tr.k("Easy"), Tr.k("Normal"), Tr.k("Hard"), Tr.k("Expert")]
const DIFFICULTY_SHIFT := [-0.4, -0.2, 0.0, 0.2, 0.4]
const NORMAL := 2
const THEME_REST := 20           ## a themed board avoids the words of the levels this close

## Themed boards: all designed words on one subject. Every word must be in the accept lists
## (tested). Append themes at the end only: Collections saves their index.
static var THEMES := [
	{"name": Tr.k("Animals"),
		"w4": ["BEAR", "DEER", "FROG", "GOAT", "HAWK", "LAMB", "LION", "MOLE", "MOTH", "MULE", "SWAN", "TOAD", "WOLF", "DUCK", "CRAB", "SEAL", "FISH", "BIRD", "HARE", "CROW", "DOVE", "LARK", "NEWT", "PONY"],
		"w5": ["CAMEL", "EAGLE", "HORSE", "MOUSE", "OTTER", "ROBIN", "SHEEP", "SNAIL", "TIGER", "ZEBRA", "WHALE", "KOALA", "PANDA", "GOOSE", "LLAMA", "MOOSE", "SHARK", "SKUNK", "SLOTH", "SQUID", "TROUT", "BISON", "FINCH", "HERON", "RAVEN"]},
	{"name": Tr.k("Kitchen"),
		"w4": ["BOWL", "CAKE", "DISH", "FORK", "OVEN", "MEAL", "MILK", "RICE", "SALT", "SOUP", "STEW", "TART", "COOK", "MINT", "HERB", "LIME", "PEAR", "PLUM", "BEAN", "BEEF", "CORN", "LOAF", "TUNA"],
		"w5": ["APPLE", "BACON", "BREAD", "CANDY", "CREAM", "DOUGH", "FLOUR", "FRUIT", "GRAPE", "HONEY", "JUICE", "LEMON", "MELON", "ONION", "PASTA", "PEACH", "PIZZA", "SALAD", "SAUCE", "SPOON", "SUGAR", "TOAST", "WHEAT", "KNIFE", "LADLE", "PLATE", "MANGO", "OLIVE", "SPICE", "COCOA"]},
	{"name": Tr.k("Garden"),
		"w4": ["BUSH", "FERN", "LEAF", "LILY", "MOSS", "POND", "ROSE", "SEED", "SOIL", "STEM", "TREE", "VINE", "WEED", "ROOT", "BULB", "IRIS", "SAGE", "RAKE", "HOSE", "PATH"],
		"w5": ["BLOOM", "DAISY", "GRASS", "HEDGE", "MAPLE", "PETAL", "TULIP", "SHRUB", "THORN", "PLANT", "SHADE", "LILAC", "PEONY", "POPPY", "ASTER", "BASIL", "CEDAR", "BIRCH", "GROVE", "FIELD"]},
	{"name": Tr.k("Travel"),
		"w4": ["BOAT", "SHIP", "ROAD", "TRIP", "TOUR", "CAMP", "DUNE", "CAVE", "CITY", "PORT", "PIER", "TAXI", "BIKE", "TENT", "LAKE", "HIKE", "GATE", "VISA", "SAIL", "RAFT"],
		"w5": ["BEACH", "CABIN", "COAST", "FERRY", "HOTEL", "LODGE", "PLANE", "TRAIN", "ROUTE", "TRAIL", "OASIS", "OCEAN", "RIVER", "CANOE", "YACHT", "GLOBE", "GUIDE", "CARGO", "KAYAK", "TOWER", "PLAZA", "CLIFF", "CORAL"]},
	{"name": Tr.k("Weather"),
		"w4": ["RAIN", "SNOW", "WIND", "MIST", "HAIL", "GUST", "COLD", "WARM", "HEAT", "HAZE", "GALE", "DUSK", "DAWN", "COOL", "DAMP", "CALM"],
		"w5": ["STORM", "CLOUD", "FROST", "SUNNY", "WINDY", "RAINY", "FOGGY", "MISTY", "HUMID", "CHILL", "FLOOD", "SLEET", "DUSTY", "BALMY", "MUGGY"]},
	{"name": Tr.k("Music"),
		"w4": ["BAND", "BASS", "DRUM", "HARP", "HORN", "NOTE", "SONG", "TUNE", "BEAT", "SOLO", "LUTE", "DUET", "HYMN", "JAZZ", "LYRE", "GONG"],
		"w5": ["PIANO", "FLUTE", "BANJO", "CELLO", "CHOIR", "CHORD", "OPERA", "ORGAN", "TEMPO", "TENOR", "VIOLA", "DANCE", "MUSIC", "LYRIC", "RHYME", "WALTZ", "TONES", "SCALE"]},
	{"name": Tr.k("Home"),
		"w4": ["DOOR", "WALL", "ROOF", "ROOM", "LAMP", "SOFA", "DESK", "SINK", "BATH", "HALL", "YARD", "OVEN", "TILE", "GATE", "BELL", "LOCK", "SHED", "STEP", "NOOK", "BUNK", "VASE", "IRON", "BOWL", "TRAY", "FORK", "HOOK", "PANE", "DUCT", "VENT", "BEAM"],
		"w5": ["ATTIC", "SHELF", "PORCH", "QUILT", "COUCH", "TABLE", "CHAIR", "FLOOR", "HOUSE", "STAIR", "TOWEL", "BROOM", "BRUSH", "FRAME", "CLOCK", "LINEN", "LODGE", "PATIO", "VILLA", "CABIN", "STOVE", "LIGHT", "PAINT", "BRICK", "PLANK", "LEDGE", "DECOR", "STUDY", "LATCH", "ALARM"]},
	{"name": Tr.k("Clothes"),
		"w4": ["BELT", "BOOT", "COAT", "CAPE", "GOWN", "ROBE", "SHOE", "SOCK", "VEST", "SUIT", "HOOD", "CUFF", "LACE", "SILK", "WOOL", "SASH", "KILT", "TUTU", "CORD", "SEAM", "VEIL", "MITT", "TOGA", "SARI"],
		"w5": ["CLOAK", "SHIRT", "SKIRT", "SCARF", "DRESS", "GLOVE", "APRON", "DENIM", "TWEED", "SATIN", "LINEN", "CLOTH", "JEWEL", "CROWN", "BERET", "PARKA", "SHAWL", "FROCK", "BOOTS", "TUNIC", "PLEAT", "ANKLE", "HEELS", "VISOR", "PLAID", "WEAVE", "WOOLY", "KHAKI", "LAPEL", "JEANS", "BADGE", "BROOD"]},
	{"name": Tr.k("Sea"),
		"w4": ["BOAT", "CRAB", "FISH", "WAVE", "TIDE", "SAIL", "SAND", "PORT", "PIER", "DECK", "REEF", "SURF", "GULL", "CLAM", "KELP", "HULL", "MAST", "DOCK", "COVE", "SEAL", "TUNA", "SWIM", "ORCA", "SALT", "BUOY"],
		"w5": ["COAST", "OCEAN", "BEACH", "SHARK", "WHALE", "CORAL", "SHELL", "CANOE", "FERRY", "YACHT", "SQUID", "PEARL", "DIVER", "OASIS", "OTTER", "SHORE", "FLOAT", "BARGE", "ALGAE", "CONCH", "DEPTH", "INLET", "ISLET", "KAYAK", "KRILL", "CARGO", "CRANE", "FOAMY", "FJORD", "SHOAL", "PRAWN", "TROUT", "NAVAL", "SUNNY"]},
	{"name": Tr.k("Sport"),
		"w4": ["BALL", "GAME", "GOAL", "TEAM", "RACE", "KICK", "JUMP", "RIDE", "SWIM", "GOLF", "POLO", "JUDO", "PASS", "SHOT", "SKIP", "POOL", "RINK", "CLUB", "BOOT", "BIKE", "DIVE", "SURF", "YOGA", "HIKE"],
		"w5": ["MEDAL", "COACH", "TRACK", "SCORE", "SKATE", "RIDER", "MATCH", "FIELD", "SPORT", "RUGBY", "RELAY", "CYCLE", "COURT", "TEMPO", "RACER", "THROW", "CATCH", "BOXER", "SKIER", "RALLY", "CHESS", "BINGO", "DERBY", "DODGE", "FENCE", "ARENA", "PITCH", "TRIAL", "VAULT", "JUDGE", "DRILL", "SWEAT", "SERVE", "SQUAD", "TITLE", "CLIMB"]},
	{"name": Tr.k("Work"),
		"w4": ["DESK", "FILE", "MAIL", "NOTE", "PLAN", "BOOK", "PAGE", "TEAM", "BOSS", "CHEF", "COOK", "FARM", "MILL", "SHOP", "BANK", "TASK", "HIRE", "TYPE", "CARD", "FIRM", "DEAL", "SELL", "SHIP", "CLAY", "TOOL", "LAMP"],
		"w5": ["BAKER", "CLERK", "JUDGE", "NURSE", "PILOT", "COACH", "GUARD", "TUTOR", "ACTOR", "MINER", "MASON", "MEDIC", "MAYOR", "CHIEF", "BUYER", "OWNER", "TRADE", "ORDER", "DRAFT", "PRINT", "PHONE", "PAPER", "STAMP", "SKILL", "STAFF", "SHIFT", "RANCH", "LODGE", "DIARY", "MAKER"]},
	{"name": Tr.k("Feelings"),
		"w4": ["CALM", "GLAD", "KIND", "LOVE", "HOPE", "CARE", "BOLD", "COSY", "KEEN", "WARM", "JOKE", "LUCK", "GRIN", "EASY", "FREE"],
		"w5": ["BRAVE", "HAPPY", "JOLLY", "PROUD", "MERRY", "EAGER", "FUNNY", "SILLY", "LOYAL", "SUNNY", "QUIET", "PEACE", "CHARM", "CHEER", "SMILE", "LAUGH", "TRUST", "DREAM", "FAITH", "GRACE", "LUCKY", "SWEET", "RELAX", "WITTY", "PERKY", "GIDDY", "BLISS", "MIRTH", "HEART", "ENJOY", "MOODY", "SHYLY", "TENSE", "UPSET", "SORRY", "BONNY", "BRAVO", "GLORY", "DANDY", "ZESTY", "PEPPY"]},
]

static var _decks := {}          ## [seed, cols] -> Array of shuffled words (one epoch)
static var themes_on := true     ## themed boards need the English theme lists (off for other languages)
static var max_cols := 5         ## 4 for a language with too few words of five tiles (Chinese)


## A new word list (another language): forget the decks built from the old one.
static func reset(with_themes: bool, cols := 5) -> void:
	_decks.clear()
	themes_on = with_themes
	max_cols = cols


## Board size for a campaign level: [rows, cols]. Small boards teach, then 5 x 5 forever.
static func size_for(level: int) -> Array:
	var s := _size_for(level)
	return [s[0], mini(s[1], max_cols)]


static func _size_for(level: int) -> Array:
	if level <= 3:
		return [3, 3]
	if level <= 12:
		return [3, 4]
	if level <= 30:
		return [4, 4]
	if level <= 60:
		return [4, 5]
	return [5, 5]


## A campaign level. `difficulty` is the player's choice in Settings (see DIFFICULTIES): the words
## and twists stay the same, only the number of moves the board needs changes. NORMAL is the
## campaign as designed, so its boards never change.
static func level(n: int, words: WordList, difficulty := NORMAL) -> LoomState:
	var chosen := themed_words(n, words) if theme_index(n) >= 0 else deck_words(n, words)
	# the waves themselves climb gently over the first few hundred levels
	var share := minf(1.0, float(WAVE[(n - 1) % 10]) + minf(0.15, n / 3000.0))
	if difficulty != NORMAL:
		share = clampf(share + float(DIFFICULTY_SHIFT[clampi(difficulty, 0, DIFFICULTIES.size() - 1)]), 0.1, 1.0)
	return _arrange(n * 7919 + 17, chosen, twists_for(n), share, words, n >= ROWS_FROM)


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
	if not themes_on or n < THEMES_FROM or n % 10 != 0:
		return -1
	return (n / 10) % THEMES.size()


static func theme_name(n: int) -> String:
	var t := theme_index(n)
	return "" if t < 0 else Tr.s(THEMES[t]["name"])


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


## The hardest par a board of this shape gets: one move per column group that may slide, and one
## more for the rows (rules v3).
static func hardest(rows: int, cols: int, twists: Array) -> int:
	var groups := cols - (1 if twists.has("tie") or twists.has("mirror") else 0)
	if twists.has("nail") or twists.has("mirror"):
		return groups # the nail or the mirror pair already fixes where every row goes, nearly
	return groups - ceili(float(groups) / rows) + 1


## Slides the chosen words away from each other, `wanted` moves for the wanted share of the hardest
## par, then proves (up to LoomSolver.DEEP moves) that no shorter way wins: that number is the par.
## Row slides join the scramble when `with_rows` (campaign from ROWS_FROM).
static func _arrange(seed_value: int, chosen: Array, twists: Array, share: float, words: WordList, with_rows := true) -> LoomState:
	var rng := SeedRng.new(seed_value)
	var rows := chosen.size()
	var cols := String(chosen[0]).length()
	var groups := []
	var dirs := []
	var zero := []
	for c in cols:
		groups.append(c)
		dirs.append(1)
		zero.append(0)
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
	var design := LoomState.make(chosen, zero, groups)
	design.dir = PackedInt32Array(dirs)
	design.nailed = nailed
	design.veils = veils
	var wanted := maxi(1, roundi(share * hardest(rows, cols, twists)))
	var moves := design.all_moves()
	var column_moves := moves.filter(func(m): return m[0] == LoomState.COLUMN)
	var row_moves := moves.filter(func(m): return m[0] == LoomState.ROW)
	var best: LoomState = null
	var best_score := 99
	for attempt in 40:
		var state := design
		var rolled := 0
		for i in wanted:
			# rows and columns mixed; the last move of a long scramble is a row now and then
			var use_rows := with_rows and (rng.below(2) == 0 or (i == wanted - 1 and rolled == 0 and wanted >= 2))
			var pool: Array = row_moves if use_rows else column_moves
			var m: Array = pool[rng.below(pool.size())]
			while not state.trail.is_empty() and state.same_line(state.trail[-1], m):
				m = pool[rng.below(pool.size())]
			if m[0] == LoomState.ROW:
				rolled += 1
			state = state.moved(m)
		if state.trail.size() != wanted or state.is_won(words):
			continue # two slides cancelled out or merged, or it reads words again
		if LoomSolver.shortest(state, words, mini(wanted - 1, LoomSolver.DEEP)) > 0:
			continue # a shorter way wins
		# rows already lit at the start make a board look half done
		var score := maxi(0, state.lit_rows(words).count(true) - 1)
		if score < best_score:
			best = state
			best_score = score
		if score == 0:
			break
	if best == null: # never seen in the tests; one move from the words still makes a fair board
		best = design.moved(column_moves[0] if not column_moves.is_empty() else row_moves[0])
	best.par = best.trail.size()
	return best
