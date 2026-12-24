extends SceneTree
## Headless tests of the rules, the generator and the solver.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/run_tests.gd

## Rules v3 (2026-12-21, rows slide too): every level changed once, asked by the owner.
const FROZEN := "7fdadd4ff56c7f53c68cf52d4b95025bdf9fa2c44071560e23d71f28e64a4f8f"
var passed := 0
var failed := 0
var words: WordList
const KeyScan := preload("res://tools/i18n/key_scan.gd")


var part := ""                   ## the part to run ("" = all)


func _init() -> void:
	Tr.use("en") # the texts compared below are the English ones, whatever the PC's language
	words = WordList.load_default()
	# "-- core" or "-- fr" runs one part, so that the parts can run at the same time (no argument: all)
	var args := OS.get_cmdline_user_args()
	part = args[0] if args.size() > 0 else ""
	if part != "" and part != "core":
		_language_word_tests()
		check(passed > 0, "a part named %s" % part)
		print("Purlword tests (%s): %d passed, %d failed" % [part, passed, failed])
		quit(1 if failed > 0 else 0)
		return
	_word_tests()
	_rng_tests()
	_rule_tests()
	_solver_tests()
	_generator_tests()
	_scoring_tests()
	_economy_tests()
	_pacing_tests()
	_theme_tests()
	_tapestry_tests()
	_bonus_and_share_tests()
	_reminder_tests()
	_progress_tests()
	_style_tests()
	_offline_tests()
	_map_scenery_tests()
	_star_gate_tests()
	_gift_tests()
	_star_chest_tests()
	_mission_tests()
	_wheel_tests()
	_rush_tests()
	_collection_tests()
	_difficulty_tests()
	_frozen_level_tests()
	_i18n_tests()
	if part == "":
		_language_word_tests()
	print("Purlword tests: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: " + what)


func _word_tests() -> void:
	for n in [3, 4, 5]:
		var list := words.of_length(n)
		check(list.size() >= 150, "at least 150 words of %d letters (got %d)" % [n, list.size()])
		var bad := 0
		for w in list:
			if String(w).length() != n or String(w) != String(w).to_upper():
				bad += 1
		check(bad == 0, "every %d-letter word has the right length and case" % n)
	check(words.has("WORD") and not words.has("WXYZ"), "has() knows words from non-words")
	check(words.has("COLOR") and words.has("HONOR") and words.has("ARMOR"),
		"US spellings are accepted")
	check(words.has("FIBRE") and words.has("LITRE") and words.has("GREY") and words.has("GRAY"), "UK spellings are accepted")
	check(words.known.size() > 12000, "the accept lists are loaded (%d words)" % words.known.size())
	var blocked := WordList._split(FileAccess.open("res://data/words/blocked.txt", FileAccess.READ).get_as_text())
	var leaked := 0
	for w in blocked:
		var word := String(w).strip_edges().to_upper()
		if word.length() >= 4 and words.has(word):
			leaked += 1
		for n in [3, 4, 5]:
			if words.of_length(n).has(word):
				leaked += 1
	check(leaked == 0, "no blocked word is accepted or used to build levels")
	for n in [4, 5]:
		var missing := 0
		for w in words.of_length(n):
			if not words.has(w):
				missing += 1
		check(missing == 0, "every %d-letter design word is accepted" % n)
	check(not words.of_length(5).has("HONOR") and not words.of_length(4).has("JUNE"),
		"levels are not built from US-only spellings or proper nouns")
	# The files must not lose entries silently: a typo of the wrong length is dropped by the loader.
	for n in [3, 4, 5]:
		var f := FileAccess.open("res://data/words/words%d.txt" % n, FileAccess.READ)
		var raw := WordList._split(f.get_as_text())
		var seen := {}
		for w in raw:
			var word := String(w).strip_edges()
			check(word.length() == n, "words%d.txt: '%s' has %d letters" % [n, word, n])
			check(not seen.has(word), "words%d.txt: '%s' is listed once" % [n, word])
			seen[word] = true


func _rng_tests() -> void:
	var a := SeedRng.new(12345)
	var b := SeedRng.new(12345)
	var same := true
	for i in 50:
		if a.next() != b.next():
			same = false
	check(same, "same seed, same sequence")
	# Frozen values: if this fails, every existing level and daily puzzle has changed.
	var r := SeedRng.new(1)
	check(r.next() == 96542 and r.next() == 365211588, "SeedRng sequence is frozen (minstd from seed 1 -> state 2)")
	var c := SeedRng.new(0)
	var in_range := true
	for i in 200:
		var v := c.below(5)
		if v < 0 or v > 4:
			in_range = false
	check(in_range, "below(n) stays in range")


func _rule_tests() -> void:
	var s := LoomState.make(["CAT", "DOG", "SUN"], [0, 0, 0])
	check(s.row_text(0) == "CAT" and s.row_text(2) == "SUN", "the designed board reads its words")
	check(s.is_won(words), "the designed board is won")
	var d := s.shifted(1, 1) # middle column one step down: A O U -> U A O
	check(d.row_text(0) == "CUT" and d.row_text(1) == "DAG" and d.row_text(2) == "SON", "a column slides down and wraps")
	check(s.row_text(0) == "CAT", "shifted() does not change the original state")
	check(d.shifted(1, -1).key() == s.key(), "sliding back restores the board")
	check(d.shifted(1, 2).key() == s.key(), "a full turn of a column is the same board")
	check(not d.is_won(words), "a board with a non-word row is not won")
	var lit := d.lit_rows(words)
	check(lit[0] and not lit[1] and lit[2], "only the rows that read a word are lit")
	# Rows slide too (rules v3): left or right, wrapping round.
	var right := s.rolled(0, 1)
	check(right.row_text(0) == "TCA" and right.row_text(1) == "DOG" and s.rolled(0, -1).row_text(0) == "ATC", "a row slides right or left and wraps")
	check(right.rolled(0, -1).key() == s.key() and s.rolled(1, 3).key() == s.key(), "sliding a row back, or a full turn, restores the board")
	check(d.rolled(2, 1).shifted(1, -1).row_text(0) == "CAT", "rows and columns mix on one board")
	# Tied columns: 0 and 2 form one group and slide together.
	var tied := LoomState.make(["CAT", "DOG", "SUN"], [0, 0, 0], [0, 1, 0])
	check(tied.tied(0) == [0, 2] and tied.tied(1) == [1] and tied.has_ties() and not s.has_ties(), "tied() lists the group")
	var both := tied.shifted(2, 1)
	check(both.row_text(0) == "SAN" and both.row_text(1) == "COT", "tied columns slide together")
	check(both.shifted(0, -1).key() == tied.key(), "and slide back together")
	check(LoomSolver.par(both, words) == 1, "a tied pair out of place is one move")
	var column_moves := tied.all_moves().filter(func(m): return m[0] == LoomState.COLUMN)
	check(column_moves.size() == 2 * 2 and tied.all_moves().size() == 4 + 3 * 2, "a tied pair is one move: 2 groups x 2 steps, and 3 rows x 2 steps")
	# Mirror columns: 0 and 2 slide in opposite directions, in one move.
	var mirror := LoomState.make(["CAT", "DOG", "SUN"], [0, 0, 0], [0, 1, 0])
	mirror.dir = PackedInt32Array([1, 1, -1])
	var turned := mirror.shifted(0, 1)
	check(turned.row_text(0) == "SAG" and turned.has_mirror(), "mirror columns go opposite ways")
	check(turned.shifted(2, 1).key() == mirror.key(), "pulling the other mirror column undoes it")
	check(LoomSolver.par(turned, words) == 1, "a mirror pair out of place is one move")
	# A nailed column never slides up or down; rows still carry its letters across.
	var nail := LoomState.make(["CAT", "DOG", "SUN"], [1, 0, 0])
	nail.nailed = 0
	check(nail.shifted(0, 1).key() == nail.key(), "a nailed column does not slide")
	check(nail.rolled(0, 1).key() != nail.key(), "a row slides across the nailed column")
	check(nail.all_moves().filter(func(m): return m[0] == LoomState.COLUMN and m[1] == 0).is_empty(), "the solver never pulls the nailed column")
	# A veil follows its letter, down a column or along a row.
	var veil := LoomState.make(["CAT", "DOG", "SUN"], [0, 0, 0])
	veil.veils = {Vector2i(0, 1): true}
	check(veil.veiled(0, 1) and not veil.veiled(1, 1) and veil.shifted(1, 1).veiled(1, 1), "a veil travels with its letter")
	check(veil.rolled(0, 1).veiled(0, 2) and not veil.rolled(0, 1).veiled(0, 1), "a veil travels along its row")
	var all := s.shifted(0, 1).shifted(1, 1).shifted(2, 1)
	check(all.is_won(words) and all.row_text(0) == "SUN", "every column slid alike is still won")
	# The trail: the way back to the designed words, two slides of one line merged into one.
	var away := s.shifted(1, 1).rolled(0, 1)
	check(away.trail.size() == 2 and away.way_back() == [LoomState.ROW, 0, 2], "the trail keeps the moves, the way back undoes the last")
	check(away.moved(away.way_back()).trail.size() == 1, "going back shortens the trail")
	var twice := s.rolled(2, 1).rolled(2, 1)
	check(twice.trail.size() == 1 and twice.rolled(2, 1).trail.is_empty() and twice.rolled(2, 1).key() == s.key(), "slides of one row merge, a full turn leaves no trail")
	check(both.trail.size() == 1 and both.shifted(0, 1).trail.size() == 1, "slides of tied columns merge too")


func _solver_tests() -> void:
	var s := LoomState.make(["CAT", "DOG", "SUN"], [0, 1, 0])
	check(LoomSolver.par(s, words) == 1, "one column out of place: par 1")
	var h := LoomSolver.hint(s, words)
	check(h.size() == 3 and s.moved(h).is_won(words), "the hint wins a par-1 board")
	check(LoomSolver.par(LoomState.make(["CAT", "DOG", "SUN"], [0, 0, 0]), words) == 0, "a won board has par 0")
	check(LoomSolver.hint(LoomState.make(["CAT", "DOG", "SUN"], [2, 2, 2]), words).is_empty(), "no hint on a won board")
	var row := LoomState.make(["CAT", "DOG", "SUN"], [0, 0, 0]).rolled(1, 1)
	check(LoomSolver.shortest(row, words, 2) == 1 and row.moved(LoomSolver.hint(row, words)).is_won(words), "a row out of place: one move, and the hint finds it")
	# Far from a win, the hint walks back along the trail: it always ends on words.
	var far := LoomState.make(["CAT", "DOG", "SUN"], [0, 0, 0])
	for m in [[LoomState.COLUMN, 0, 1], [LoomState.ROW, 1, 1], [LoomState.COLUMN, 2, 2], [LoomState.ROW, 0, 2], [LoomState.COLUMN, 1, 1]]:
		far = far.moved(m)
	var used := 0
	while not far.is_won(words) and used < 8:
		far = far.moved(LoomSolver.hint(far, words))
		used += 1
	check(far.is_won(words) and used <= 5, "hints win a scrambled board in at most its trail (%d)" % used)


func _generator_tests() -> void:
	var a := PuzzleGen.level(7, words)
	var b := PuzzleGen.level(7, words)
	check(a.key() == b.key() and a.solved == b.solved, "a level number always gives the same puzzle")
	check(PuzzleGen.size_for(1) == [3, 3] and PuzzleGen.size_for(61) == [5, 5], "board sizes grow with the level")
	var last_seen := {}
	var shortest_rest := 9999
	var by_place := {}
	var rolled_levels := 0
	var long_levels := 0
	for n in range(1, 301):
		var p := PuzzleGen.level(n, words)
		var size := PuzzleGen.size_for(n)
		check(p.rows == size[0] and p.cols == size[1], "L%d: board size" % n)
		check(not p.is_won(words), "L%d: starts unsolved" % n)
		var par := LoomSolver.par(p, words)
		var twists := PuzzleGen.twists_for(n)
		check(par >= 1 and par == p.trail.size() and par <= PuzzleGen.hardest(p.rows, p.cols, twists), "L%d: par %d is the scramble, at most the hardest" % [n, par])
		check(n >= PuzzleGen.ROWS_FROM or p.trail.all(func(m): return m[0] == LoomState.COLUMN), "L%d: no row slides in the scramble before ROWS_FROM" % n)
		if n >= PuzzleGen.ROWS_FROM and par >= 2:
			rolled_levels += 1 if p.trail.any(func(m): return m[0] == LoomState.ROW) else 0
			long_levels += 1
		check(p.has_mirror() == twists.has("mirror") and (p.nailed >= 0) == twists.has("nail")
			and p.veils.is_empty() != twists.has("veil") and p.has_ties() == (twists.has("tie") or twists.has("mirror")), "L%d: exactly the planned twists" % n)
		var share := minf(1.0, float(PuzzleGen.WAVE[(n - 1) % 10]) + minf(0.15, n / 3000.0))
		var wanted := maxi(1, roundi(share * PuzzleGen.hardest(p.rows, p.cols, twists)))
		check(absi(par - wanted) <= 1, "L%d: par %d follows the wave (%d)" % [n, par, wanted])
		if n > 120:
			by_place[(n - 1) % 10] = int(by_place.get((n - 1) % 10, 0)) + par
		# Playing the hints wins in exactly par moves.
		var s := p
		var used := 0
		while not s.is_won(words) and used < 10:
			var h := LoomSolver.hint(s, words)
			s = s.moved(h)
			used += 1
		check(s.is_won(words) and used == par, "L%d: hints win in par moves" % n)
		var distinct := {}
		for w in p.solved:
			distinct[w] = true
			if PuzzleGen.theme_index(n) < 0:
				if last_seen.has(w):
					shortest_rest = mini(shortest_rest, n - int(last_seen[w]))
				last_seen[w] = n
		check(distinct.size() == p.rows, "L%d: all words differ" % n)
	check(rolled_levels == long_levels, "every board of 2+ moves from ROWS_FROM has a row slide in it (%d of %d)" % [rolled_levels, long_levels])
	check(shortest_rest >= 60, "a word rests at least 60 levels (shortest %d)" % shortest_rest)
	check(by_place[8] > by_place[0] * 1.4, "the ninth level of a wave is clearly harder than the first (%d, %d)" % [by_place[8], by_place[0]])
	for t in PuzzleGen.TWISTS:
		check(PuzzleGen.twists_for(t[1]) == [t[0]], "%s is first met alone" % t[0])
		for n in range(1, t[1]):
			check(not PuzzleGen.twists_for(n).has(t[0]), "L%d: no %s before its introduction" % [n, t[0]])
	# No shorter way: a plain breadth-first walk over every move finds no win before par (up to 2).
	for n in [1, 2, 3, 5, 9, 22, 35, 42, 75, 119]:
		var p := PuzzleGen.level(n, words)
		var par := LoomSolver.par(p, words)
		var layer := [p]
		var early := false
		for depth in mini(par - 1, 2):
			var next := []
			for st in layer:
				for m in st.all_moves():
					var after: LoomState = st.moved(m)
					early = early or after.is_won(words)
					next.append(after)
			layer = next
		check(not early, "L%d: no win in fewer than par %d moves" % [n, par])
	check(PuzzleGen.weekday(0) == 3 and PuzzleGen.weekday(4) == 0, "1970-01-01 was a Thursday, the 5th a Monday")
	for d in range(20787, 20787 + 28):
		var p := PuzzleGen.daily(d, words)
		check(p != null and LoomSolver.par(p, words) >= 1, "daily %d can be won" % d)
	check(PuzzleGen.day_number(0) == 0 and PuzzleGen.day_number(86400 * 3 + 5) == 3, "day number from a Unix time")
	var d1 := PuzzleGen.daily(20500, words)
	var d2 := PuzzleGen.daily(20500, words)
	var d3 := PuzzleGen.daily(20501, words)
	check(d1.key() == d2.key() and d1.solved == d2.solved, "the daily puzzle is the same for everyone")
	check(d1.solved != d3.solved, "tomorrow's daily is another puzzle")
	check(d1.rows == 5 and d1.cols == 5 and not d1.is_won(words), "the daily is an unsolved 5 x 5")


func _scoring_tests() -> void:
	check(Scoring.stars(3, 0, 3) == 3, "par = 3 stars")
	check(Scoring.stars(5, 0, 3) == 2 and Scoring.stars(6, 0, 3) == 1, "two moves over par = 2 stars, more = 1")
	check(Scoring.stars(2, 1, 3) == 2, "a hint costs two moves")
	var text := Scoring.share_text(20500, 4, 3, 2)
	check(text.contains("Purlword #20500") and text.contains("4 moves") and text.contains("par 3"), "the share text has day, moves and par")


func _economy_tests() -> void:
	check(Economy.win_reward(0, 3) == 20 and Economy.win_reward(0, 1) == 10, "a first clear pays by stars")
	check(Economy.win_reward(2, 3) == 5, "a replay pays only the improvement")
	check(Economy.win_reward(3, 3) == 0 and Economy.win_reward(3, 1) == 0, "no coins for a replay that is not better")
	check(Economy.daily_reward(1) == 40 and Economy.daily_reward(3) == 50, "the daily pays more with the streak")
	check(Economy.daily_reward(100) == Economy.daily_reward(8), "the streak bonus is capped")


func _pacing_tests() -> void:
	# Owner's rules of 2026-11-25 (as Knotlight): every 2nd win; since 2026-12-14 from level 4, 45 s apart.
	var p := AdPacing.new()
	var shown := 0
	for level in range(1, 4):
		if p.on_win(level, level * 100.0):
			shown += 1
	check(shown == 0, "no interstitial during the first three levels")
	var q := AdPacing.new()
	check(not q.on_win(20, 1000.0), "not on the first win of a session")
	check(q.on_win(21, 1100.0), "allowed on the second win")
	q.on_full_screen_ad(1100.0)
	check(not q.on_win(22, 1120.0) and not q.on_win(23, 1140.0), "never within 45 s of another full-screen ad")
	check(not q.on_win(24, 1200.0) and q.on_win(25, 1210.0), "then again every second win")
	check(AdPacing.new().on_win(4, 500.0) == false and AdPacing.MIN_LEVEL == 3, "interstitials start after level 3")
	var r := AdPacing.new()
	check(r.on_daily(500.0) and r.on_rush(500.0) and r.on_purchase(500.0) and r.on_popup_closed(500.0), "after a daily, a rush run, a purchase or a closed offer card")
	r.on_full_screen_ad(500.0)
	check(not r.on_daily(530.0) and not r.on_rush(535.0) and not r.on_purchase(540.0) and not r.on_popup_closed(544.0), "all respect the 45 s gap")
	check(r.wins == 0, "they do not count as level wins")
	check(AdPacing.EVERY_WINS >= 2, "AdMob: at most one interstitial per two user actions")
	# banner: puzzle screen only, not on the teaching levels
	check(not AdPacing.banner_allowed(1, false), "no banner on the first level")
	check(AdPacing.banner_allowed(2, false) and AdPacing.banner_allowed(1, true), "banner from level 2 and on daily puzzles")
	# app open: never on the first launch, only past level 3, after 5 min away, every 30 min
	var o := AdPacing.new()
	var now := 1800000000
	check(not o.app_open_allowed(now, 0, 50, 1 << 30, 1, 10.0), "no app open ad on the very first launch")
	check(not o.app_open_allowed(now, 0, 3, 1 << 30, 5, 10.0) and o.app_open_allowed(now, 0, 4, 1 << 30, 5, 10.0), "app open ads start at level 4")
	check(o.app_open_allowed(now, 0, 50, 1 << 30, 5, 10.0), "a cold start may show one")
	check(AdPacing.hold_opening(true, false, 0.0) and AdPacing.hold_opening(true, false, 2.9), "the opening waits for a due ad")
	check(not AdPacing.hold_opening(true, false, 3.0), "but 3 s at most")
	check(not AdPacing.hold_opening(false, false, 0.0) and not AdPacing.hold_opening(true, true, 0.0), "and not when none is due or it is ready")
	check(not o.app_open_allowed(now, 0, 50, 299, 5, 10.0), "not after a short break (under 5 min)")
	check(o.app_open_allowed(now, 0, 50, 300, 5, 10.0), "after 5 minutes away")
	check(not o.app_open_allowed(now, now - 1799, 50, 1 << 30, 5, 10.0) and o.app_open_allowed(now, now - 1800, 50, 1 << 30, 5, 10.0), "at most one every 30 minutes")
	o.on_full_screen_ad(100.0)
	check(not o.app_open_allowed(now, 0, 50, 1 << 30, 5, 120.0), "never right after another full-screen ad")

func _theme_tests() -> void:
	for t in PuzzleGen.THEMES:
		for n in [4, 5]:
			var list: Array = t["w%d" % n]
			check(list.size() >= 12, "theme %s has at least 12 words of %d letters" % [t["name"], n])
			var seen := {}
			for w in list:
				check(String(w).length() == n, "theme %s: %s has %d letters" % [t["name"], w, n])
				check(words.has(String(w)), "theme %s: %s is an accepted word" % [t["name"], w])
				check(not seen.has(w), "theme %s: %s is listed once" % [t["name"], w])
				seen[w] = true
	check(PuzzleGen.theme_name(10) == "" and PuzzleGen.theme_name(21) == "", "ordinary levels have no theme")
	check(PuzzleGen.theme_name(20) != "" and PuzzleGen.theme_name(30) != PuzzleGen.theme_name(20), "every 10th level from 20 is themed, themes rotate")
	for n in [20, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120]:
		var p := PuzzleGen.level(n, words)
		var pool: Array = PuzzleGen.THEMES[PuzzleGen.theme_index(n)]["w%d" % p.cols]
		var on_theme := true
		for w in p.solved:
			if not pool.has(w):
				on_theme = false
		check(on_theme, "L%d: every designed word is on its theme" % n)


func _tapestry_tests() -> void:
	var keys := ".hHtTwWrpgbok"
	for k in 12:
		var rows := Tapestry.rows_of(k)
		var n := rows.size()
		var square := n >= 6
		var valid := true
		for r in rows:
			if r.length() != n:
				square = false
			for i in r.length():
				if not keys.contains(r[i]):
					valid = false
		check(square, "tapestry %d is a square picture" % k)
		check(valid, "tapestry %d uses only stitch colours" % k)
		var order := Tapestry.order(k)
		var seen := {}
		for i in order:
			seen[i] = true
		check(order.size() == n * n and seen.size() == n * n, "tapestry %d: the stitch order covers every cell once" % k)
	check(Tapestry.rows_of(7) == Tapestry.rows_of(7) and Tapestry.rows_of(7) != Tapestry.rows_of(8), "quilts are fixed and differ")
	check(Tapestry.name_of(0) == "Heart" and Tapestry.name_of(5) == "Quilt No. 1", "tapestry names")
	var first := Tapestry.stitches_of(0)
	check(Tapestry.locate(0) == [0, 0] and Tapestry.locate(first - 1) == [0, first - 1], "stitches fill the first tapestry")
	check(Tapestry.locate(first) == [1, 0] and Tapestry.completed(first) == 1, "a full tapestry moves on to the next")
	check(Tapestry.completed(first + Tapestry.stitches_of(1) + 3) == 2, "two finished tapestries")


func _bonus_and_share_tests() -> void:
	var s := LoomState.make(["CAT", "DOG", "SUN"], [0, 0, 0])
	check(Scoring.bonus_rows(s, words).is_empty(), "the designed words are not bonus words")
	var moved := s.shifted(1, 1) # CUT DAG SON
	var bonus := Scoring.bonus_rows(moved, words)
	check(bonus.has("CUT") and bonus.has("SON") and not bonus.has("DAG"), "other real words are bonus words")
	var text := Scoring.share_text(20500, 3, 2, 2, [{"lit": [true, false, false], "hint": false},
		{"lit": [true, true, false], "hint": true}, {"lit": [true, true, true], "hint": false}])
	var lines := text.split("\n")
	check(lines.size() == 5 and lines[2] == "🟨⬜⬜" and lines[3] == "🟨🟨⬜ 💡" and lines[4] == "🟨🟨🟨", "the share grid shows lit rows per move and hints")
	check(not text.contains("CAT") and not text.contains("DOG"), "the share text never shows the words")
	var long := []
	for i in 14:
		long.append({"lit": [false], "hint": false})
	check(Scoring.share_text(1, 14, 2, 1, long).split("\n").size() == 2 + 1 + Scoring.SHARE_LINES, "a long game is cut to the last lines")


func _reminder_tests() -> void:
	# Rules of 2026-11-25 (as Knotlight and Tidy Tubes): 1 min after leaving, then every 3 h,
	# nothing from 00:30 to 06:30 local time.
	var day := 20500 * 86400
	var times := ReminderPlan.times(day + 15 * 3600, 0)
	check(times.size() == ReminderPlan.MAX, "a full plan of %d reminders" % ReminderPlan.MAX)
	check(times[0] == day + 15 * 3600 + 60 and times[1] == times[0] + 3 * 3600, "1 min after leaving, then every 3 h")
	for start_h in [0, 2, 6, 11, 17, 22, 23]:
		for bias_h in [-5, 0, 1, 9]:
			var now: int = day + start_h * 3600 + 17 * 60
			var plan := ReminderPlan.times(now, bias_h * 3600)
			var quiet := 0
			var gaps := true
			for k in plan.size():
				var m := ReminderPlan.minute_of_day(plan[k] + bias_h * 3600)
				if m >= 30 and m < 390:
					quiet += 1
				if k > 0 and plan[k] - plan[k - 1] < 3 * 3600:
					gaps = false
			check(quiet == 0 and gaps and plan[0] > now, "quiet hours and 3 h gaps (leave %02d:17, UTC%+d)" % [start_h, bias_h])
	var late := ReminderPlan.times(day + 23 * 3600 + 45 * 60, 0)
	check(late[1] == day + 86400 + 6 * 3600 + 30 * 60 and late[2] == late[1] + 3 * 3600, "02:46 moves to 06:30, the cadence continues")
	check(ReminderPlan.title_for(0, 4) == ReminderPlan.FIRST_TITLE, "the first reminder speaks to the board just left")
	check(ReminderPlan.title_for(1, 4) != ReminderPlan.title_for(2, 4), "consecutive reminders change their title")


func _progress_tests() -> void:
	var g = load("res://src/autoload/game.gd").new()
	g.save_enabled = false
	g.words = words
	var today: int = g.today()
	# streak
	g.daily_day = today - 2
	g.daily_streak = 4
	check(g.current_streak() == 0 and g.streak_at_risk(), "one missed day: the streak is at risk")
	g.save_streak()
	check(g.current_streak() == 4 and not g.streak_at_risk(), "a saved streak is kept")
	var paid: int = g.record_daily(today, 5, 3)
	check(g.daily_streak == 5 and paid == Economy.daily_reward(5), "today's puzzle moves the streak and pays")
	check(g.record_daily(today, 3, 3) == 0 and g.daily_streak == 5, "today's puzzle counts once")
	g.daily_day = today - 3
	g.daily_streak = 6
	check(not g.streak_at_risk() and g.current_streak() == 0, "two missed days cannot be saved")
	# past puzzles
	check(not g.can_play_day(today - 5), "a past day starts locked")
	g.open_day(today - 5)
	check(g.can_play_day(today - 5), "a paid past day opens")
	check(g.record_daily(today - 5, 6, 2) == Economy.ARCHIVE_COINS and g.record_daily(today - 5, 4, 3) == 0, "a past day pays once")
	check(g.day_stars(today - 5) == 3 and g.daily_streak == 6, "a past day keeps its best stars and never moves the streak")
	# bonus words and stitches
	var coins: int = g.coins
	check(g.add_bonus_word("CUT") and not g.add_bonus_word("CUT"), "a bonus word counts once")
	check(g.coins == coins + Economy.BONUS_WORD_COINS, "a new bonus word pays")
	g.stars = {"1": 3, "2": 2}
	check(g.stitches() == 5 + 3 + 3, "stitches = campaign stars + daily stars")
	g.stars["3"] = Tapestry.stitches_of(0)
	check(g.tapestry_to_claim(), "a finished tapestry can be collected")
	var hints: int = g.hints
	g.claim_tapestry()
	check(not g.tapestry_to_claim() and g.hints == hints + Tapestry.REWARD_HINTS, "collecting pays once")
	check(g.definition("HONEY").begins_with("A sweet"), "definitions load")
	g.free()


func _style_tests() -> void:
	var ids := {}
	for kind in Styles.KINDS:
		var list := Styles.items(kind)
		check(list.size() >= 4, "style shop has at least 4 %s styles" % kind)
		check(int(list[0]["price"]) == 0, "the first %s style is free" % kind)
		for it in list:
			check(not ids.has(it["id"]), "style id %s is unique" % it["id"])
			ids[it["id"]] = true
			check(Styles.kind_of(it["id"]) == kind, "style id %s starts with its kind" % it["id"])
			check(it["id"] == list[0]["id"] or int(it["price"]) > 0, "%s has a price" % it["id"])
	check(Styles.find("purl.nothing")["id"] == "purl.teal", "an unknown id falls back to the free style")
	# lit rows must stay readable in every tile style: unlit faces never look like honey
	for it in Styles.TILES:
		var face := Color(String(it["face"]))
		check(absf(face.h - Color("#FFC857").h) > 0.04 or face.s < 0.3, "%s tiles cannot be mistaken for a lit row" % it["id"])
	var g = load("res://src/autoload/game.gd").new()
	g.save_enabled = false
	g.coins = 310
	check(g.owns("purl.teal") and not g.owns("purl.rose"), "free styles are owned from the start")
	check(g.buy_style("purl.rose") and g.coins == 10 and g.purl_style == "purl.rose", "buying spends coins and wears the style")
	check(not g.buy_style("purl.plum") and g.coins == 10 and g.purl_style == "purl.rose", "no purchase without enough coins")
	check(g.buy_style("purl.teal") and g.purl_style == "purl.teal" and g.coins == 10, "wearing an owned style is free")
	check(g.buy_style("purl.rose") and g.coins == 10, "a bought style is never paid twice")
	check(not g.buy_style("tiles.nothing"), "an unknown style cannot be bought")
	check(g._style({"purl_style": "purl.plum"}, "purl_style", "purl") == "purl.teal", "a saved style that is not owned falls back")
	check(g._style({}, "bg_style", "bg") == "bg.cream" and g._style({"tile_style": ""}, "tile_style", "tiles") == "tiles.classic",
		"a save from before the style shop gets the free styles")
	check(g._style({"bg_style": "tiles.mint"}, "bg_style", "bg") == "bg.cream", "a style of the wrong kind falls back")
	g.coins = 100000
	g.unlocked = 10
	check(not g.buy_style("map.winter") and g.map_style == "map.spring" and g.coins == 100000, "a rare style waits for its level")
	g.unlocked = 200
	check(g.buy_style("map.winter") and g.map_style == "map.winter" and g.coins == 89000, "a rare style can be bought at its level")
	check(g.buy_style("fx.sparkles") and g.fx_style == "fx.sparkles", "effects are bought and worn")
	check(g._style({}, "fx_style", "fx") == "fx.none" and g._style({}, "map_style", "map") == "map.spring", "older saves get no effect and the spring map")
	var rare := 0
	for kind in Styles.KINDS:
		for it in Styles.items(kind):
			if int(it["price"]) >= 5000:
				rare += 1
				check(Styles.level_of(it["id"]) >= 35, "%s is rare: it waits for a level" % it["id"])
	check(rare >= 8, "the shop has rare styles to chase")
	var total := 0
	for kind in Styles.KINDS:
		var last := -1
		for it in Styles.items(kind):
			total += 1
			check(int(it["price"]) >= last, "%s: cheapest first" % it["id"])
			last = int(it["price"])
	check(total >= 90, "the shop is full (%d styles)" % total)
	for it in Styles.TILES: # letters stay readable on every tile (WCAG AA)
		var a := Color(String(it["face"])).srgb_to_linear().get_luminance()
		var b := Color(String(it["ink"])).srgb_to_linear().get_luminance()
		check((maxf(a, b) + 0.05) / (minf(a, b) + 0.05) >= 4.5, "%s letters are readable" % it["id"])
	check(Styles.rank_of("purl.rose") == "" and Styles.rank_of("purl.candy") == "rare" and Styles.rank_of("purl.gold") == "epic" and Styles.rank_of("purl.royal") == "legendary", "ranks follow the price")
	check(Styles.money(950) == "950" and Styles.money(60000) == "60\u00a0000" and Styles.money(1234567) == "1\u00a0234\u00a0567", "prices are easy to read")
	check(Tapestry.order(3) == Tapestry.order(3) and Tapestry.total_before(2) == Tapestry.stitches_of(0) + Tapestry.stitches_of(1), "tapestry caches and totals")
	g.free()


func _offline_tests() -> void:
	# Owner's "option 1 + 2" (2026-11-25): rewards need a connection, play never does.
	var st := {"coins": 10, "pending": 0, "offline_levels": 0}
	OfflineRewards.earn(st, 15, false)
	check(st["coins"] == 10 and st["pending"] == 15, "coins earned offline wait in the pending purse")
	OfflineRewards.earn(st, 5, true)
	check(st["coins"] == 15 and st["pending"] == 15, "coins earned online go straight to the purse")
	var due := 0
	for i in 25:
		if OfflineRewards.level_won(st, false):
			due += 1
	check(due == 2 and st["offline_levels"] == 25, "the offline card comes after every 10 levels won offline")
	check(not OfflineRewards.level_won(st, true) and st["offline_levels"] == 0, "a level won online resets the count")
	st["offline_levels"] = 7
	check(OfflineRewards.collect(st) == 15 and st["coins"] == 30 and st["pending"] == 0 and st["offline_levels"] == 0, "back online: the waiting coins arrive")
	var g = load("res://src/autoload/game.gd").new()
	g.save_enabled = false
	g.words = words
	g.online = false
	var before: int = g.coins
	var paid: int = g.record_win(1, 3)
	check(paid > 0 and g.coins == before and g.pending_coins == paid, "an offline win keeps its coins waiting")
	check(g.add_bonus_word("CUT") and g.pending_coins == paid + Economy.BONUS_WORD_COINS, "an offline bonus word waits too")
	g.stars["2"] = Tapestry.stitches_of(0)
	g.claim_tapestry()
	check(g.tapestries_claimed == 0, "the tapestry reward cannot be collected offline")
	var waiting: int = g.pending_coins
	g.set_online(true)
	check(g.coins == before + waiting and g.pending_coins == 0, "the waiting coins arrive when the game is online")
	g.claim_tapestry()
	check(g.tapestries_claimed == 1, "online, the tapestry reward is collected")
	g.free()


func _map_scenery_tests() -> void:
	# The map is a journey (owner, 2026-11-26): six landscapes per page, one day per page.
	for page in 4:
		var seen := {}
		for c in 6:
			seen[MapScenery.biome(page, c)] = true
		check(seen.size() == 6, "page %d shows the six landscapes" % page)
	check(MapScenery.biome(0, 0) != MapScenery.biome(1, 0), "each page starts on another landscape")
	check(is_zero_approx(MapScenery.sun(0.0)["h"]) and not MapScenery.sun(0.0)["moon"], "the day starts with the sun on the horizon")
	check(MapScenery.sun(MapScenery.SUN_END / 2.0)["h"] > 0.99, "the sun is highest mid-way")
	check(MapScenery.sun(MapScenery.SUN_END)["h"] < 0.01, "the sun sets before the night")
	check(MapScenery.sun(0.95)["moon"], "the moon comes out at night")
	check(MapScenery.night(0.3) == 0.0 and MapScenery.night(1.0) == 1.0, "night only at the end of the page")
	check(MapScenery.light(0.4).a == 0.0 and MapScenery.light(1.0).a > 0.4, "no tint at noon, a dark one at night")
	check(MapScenery.day_at(-5.0, 100.0) == 0.0 and MapScenery.day_at(150.0, 100.0) == 1.0, "the day fraction stays in 0..1")


func _star_gate_tests() -> void:
	check(StarGates.chapter_of(1) == 0 and StarGates.chapter_of(10) == 0 and StarGates.chapter_of(11) == 1, "gates: chapters of 10 levels")
	check(StarGates.first_level(3) == 31, "gates: first level of a chapter")
	check(StarGates.need(0) == 0 and StarGates.need(1) == 18 and StarGates.need(5) == 90, "gates: 18 stars per chapter behind")
	check(StarGates.is_open(0, 0, {}, 1), "gates: the first chapter is always open")
	check(not StarGates.is_open(1, 17, {}, 11), "gates: 17 stars do not open chapter 2")
	check(StarGates.is_open(1, 18, {}, 11), "gates: 18 stars open chapter 2")
	check(StarGates.is_open(1, 0, {"1": true}, 11), "gates: a bought gate stays open")
	check(StarGates.is_open(1, 0, {}, 12), "gates: a chapter already played in stays open (old saves)")
	check(not StarGates.is_open(2, 30, {}, 21), "gates: arriving at a new chapter checks its stars")
	check(StarGates.missing(2, 30) == 6 and StarGates.missing(1, 40) == 0, "gates: stars still missing")
	# with 2 stars a level (par + 2 moves) a player never meets a closed gate
	var stars := 0
	var ok := true
	for level in range(1, 301):
		if level % StarGates.LEVELS == 1 and not StarGates.is_open(StarGates.chapter_of(level), stars, {}, level):
			ok = false
		stars += 2
	check(ok, "gates: 2 stars a level always pass")


func _gift_tests() -> void:
	check(Gifts.videos_left(100, 99, 6) == Gifts.VIDEOS_PER_DAY, "gifts: the video count restarts each day")
	check(Gifts.videos_left(100, 100, 4) == Gifts.VIDEOS_PER_DAY - 4 and Gifts.videos_left(100, 100, Gifts.VIDEOS_PER_DAY + 3) == 0, "gifts: daily video cap")
	check(Gifts.chest_wait(1000, 0) == 0, "gifts: a chest never opened is ready")
	check(Gifts.chest_wait(10000, 10000) == Gifts.CHEST_EVERY_S, "gifts: a chest just opened waits 3 hours")
	check(Gifts.chest_wait(10000 + Gifts.CHEST_EVERY_S, 10000) == 0, "gifts: ready again after 3 hours")
	check(Gifts.chest_wait(5000, 9000) == 0, "gifts: a clock set back never locks the chest")
	var all_ok := true
	for k in 20:
		all_ok = all_ok and Gifts.CHEST_COINS.has(Gifts.chest_coins(k * 7919))
	check(all_ok, "gifts: chest coins come from the table")
	check(Gifts.clock(7500) == "2h 05m" and Gifts.clock(840) == "14m" and Gifts.clock(45) == "45s", "gifts: clock text")


func _star_chest_tests() -> void:
	check(StarChests.ready(49, 0) == 0 and StarChests.ready(50, 0) == 1 and StarChests.ready(160, 1) == 2, "star chests: one every 50 stars")
	check(StarChests.ready(40, 3) == 0, "star chests: never negative")
	check(StarChests.missing(34) == 16 and StarChests.missing(100) == 50, "star chests: stars to the next one")
	check(StarChests.coins(1) == 60 and StarChests.coins(2) == 80 and StarChests.coins(50) == StarChests.MAX_COINS, "star chests: growing, capped reward")
	var g = load("res://src/autoload/game.gd").new()
	g.save_enabled = false
	for n in range(1, 21):
		g.stars[str(n)] = 3 # 60 stars: one chest
	g.online = false
	check(g.claim_star_chest() == 0 and g.star_chests_claimed == 0, "star chests: offline, the chest waits")
	g.online = true
	var coins_before: int = g.coins
	var hints_before: int = g.hints
	check(g.claim_star_chest() == 60 and g.coins == coins_before + 60 and g.hints == hints_before + 1, "star chests: online, coins and a hint")
	check(g.claim_star_chest() == 0 and g.star_chests_claimed == 1, "star chests: paid once")
	g.free()


func _mission_tests() -> void:
	var a := Missions.of_day(20000)
	check(a.size() == Missions.PER_DAY, "missions: three a day")
	var kinds := {}
	for m in a:
		kinds[m["kind"]] = true
	check(kinds.size() == Missions.PER_DAY, "missions: three different kinds")
	check(Missions.of_day(20000) == a, "missions: the same for everyone on a day")
	var differ := false
	for d in range(20001, 20010):
		differ = differ or Missions.of_day(d) != a
	check(differ, "missions: they change from day to day")
	check(Missions.done({"kind": "win", "goal": 3}, {"win": 3}) and not Missions.done({"kind": "win", "goal": 3}, {"win": 2}), "missions: done at the goal")
	check(Missions.seconds_left(86400 * 5 + 100) == 86300, "missions: time to the next day")
	var g = load("res://src/autoload/game.gd").new()
	g.save_enabled = false
	var today: int = g.today()
	var list: Array = g.missions_today()
	var first: Dictionary = list[0]
	for i in int(first["goal"]):
		g.note_mission(first["kind"])
	check(g.mission_state(0) == "ready", "missions: a finished mission can be claimed")
	g.online = false
	check(g.claim_mission(0) == 0 and g.mission_state(0) == "ready", "missions: offline, the reward waits")
	g.online = true
	var before: int = g.coins
	check(g.claim_mission(0) == int(first["coins"]) and g.coins == before + int(first["coins"]), "missions: online, paid once")
	check(g.claim_mission(0) == 0 and g.mission_state(0) == "claimed", "missions: never paid twice")
	check(g.claim_missions_bonus() == 0, "missions: no bonus before all three")
	for i in range(1, list.size()):
		for k in int(list[i]["goal"]):
			g.note_mission(list[i]["kind"])
		g.claim_mission(i)
	var hints_before: int = g.hints
	check(g.claim_missions_bonus() == Missions.BONUS_COINS and g.hints == hints_before + Missions.BONUS_HINTS, "missions: the bonus after all three")
	check(g.claim_missions_bonus() == 0, "missions: the bonus is paid once")
	g.missions_day = today - 1 # a new day: everything starts again
	check(g.mission_state(0) == "open" and g.mission_progress(0) == 0, "missions: a new day starts fresh")
	g.free()


func _wheel_tests() -> void:
	var total := LuckyWheel.total_weight()
	check(LuckyWheel.pick(0) == 0 and LuckyWheel.pick(total - 1) == LuckyWheel.PRIZES.size() - 1, "wheel: the draw covers every slice")
	var counts := {}
	for roll in total:
		var i := LuckyWheel.pick(roll)
		counts[i] = int(counts.get(i, 0)) + 1
	var ok := true
	for i in LuckyWheel.PRIZES.size():
		ok = ok and int(counts.get(i, 0)) == int(LuckyWheel.PRIZES[i][3])
	check(ok, "wheel: each slice comes up as often as its weight")
	check(int(LuckyWheel.PRIZES[7][3]) == 1 and int(LuckyWheel.PRIZES[7][1]) == 300, "wheel: the jackpot is the rarest")
	check(LuckyWheel.free_ready(100, 99) and not LuckyWheel.free_ready(100, 100), "wheel: one free spin a day")
	check(LuckyWheel.video_spins_left(100, 99, 2) == LuckyWheel.VIDEO_SPINS and LuckyWheel.video_spins_left(100, 100, LuckyWheel.VIDEO_SPINS) == 0, "wheel: video spins capped a day")
	var g = load("res://src/autoload/game.gd").new()
	g.save_enabled = false
	g.online = false
	check(g.spin_free() < 0, "wheel: offline, the free spin waits")
	g.online = true
	var coins_before: int = g.coins
	var hints_before: int = g.hints
	var i: int = g.spin_free()
	var prize: Array = LuckyWheel.PRIZES[i]
	check(i >= 0 and g.coins == coins_before + int(prize[1]) and g.hints == hints_before + int(prize[2]), "wheel: the free spin pays its slice")
	check(g.spin_free() < 0, "wheel: the free spin is once a day")
	var spins := 0
	while spins < 20 and g.spin_after_video() >= 0:
		spins += 1
	check(spins == LuckyWheel.VIDEO_SPINS, "wheel: %d video spins a day" % LuckyWheel.VIDEO_SPINS)
	g.free()


func _rush_tests() -> void:
	for i in 14:
		var b := Rush.board(123, i, words)
		check(b != null and LoomSolver.par(b, words) >= 1, "rush: board %d can be solved and is not already won" % i)
		check(b.solved == Rush.board(123, i, words).solved, "rush: board %d is the same for a seed" % i)
	check(Rush.next_multiplier(1, 2, 2) == 2 and Rush.next_multiplier(4, 3, 2) == 1, "rush: the multiplier rises at par, else falls to 1")
	check(Rush.next_multiplier(Rush.MAX_MULTIPLIER, 1, 2) == Rush.MAX_MULTIPLIER, "rush: the multiplier is capped")
	check(Rush.time_after(Rush.SECONDS) == Rush.SECONDS and Rush.time_after(10.0) == 10.0 + Rush.BONUS_SECONDS, "rush: bonus time, never above the start")
	check(Rush.coins(0, 0) == 0 and Rush.coins(3, 0) == 9 and Rush.coins(999, 0) == Rush.COINS_PER_RUN, "rush: coins by board, capped a run")
	check(Rush.coins(999, Rush.COINS_PER_DAY - 5) == 5 and Rush.coins(999, Rush.COINS_PER_DAY) == 0, "rush: coins capped a day")
	var g = load("res://src/autoload/game.gd").new()
	g.save_enabled = false
	check(g.record_rush(4, 300) == 12 and g.rush_best == 300, "rush: a run pays and sets the best")
	g.record_rush(1, 100)
	check(g.rush_best == 300, "rush: a worse run keeps the best")
	g.rush_day -= 1
	g.rush_paid = Rush.COINS_PER_DAY
	check(g.record_rush(2, 10) == 6, "rush: a new day pays again")
	g.online = false
	var purse: int = g.coins
	g.record_rush(2, 10)
	check(g.coins == purse and g.pending_coins == 6, "rush: offline, the coins wait")
	g.free()


func _collection_tests() -> void:
	check(Collections.family_of("TIGER") == 0 and Collections.family_of("PIANO") == 5 and Collections.family_of("QQQQ") == -1, "collections: a word knows its family")
	for f in Collections.count():
		var all := {}
		for w in PuzzleGen.THEMES[f]["w4"] + PuzzleGen.THEMES[f]["w5"]:
			all[w] = true
		check(Collections.found(f, all) >= Collections.GOALS[2], "collections: %s can be completed (%d words)" % [Collections.name_of(f), Collections.found(f, all)])
		check(PurlTalk.FAMILY.size() > f and PurlTalk.FAMILY[f].size() > 0, "purl: has something to say about %s" % Collections.name_of(f))
	var g = load("res://src/autoload/game.gd").new()
	g.save_enabled = false
	check(g.claim_collection(0) == 0, "collections: nothing to claim at the start")
	g.meet_words(LoomState.make(["TIGER", "HORSE", "EAGLE", "SHEEP", "CAMEL"], [0, 0, 0, 0, 0]))
	check(g.met_words.size() == 5 and g.collections_ready() == 1, "collections: a won board fills its family")
	g.online = false
	check(g.claim_collection(0) == 0, "collections: offline, the reward waits")
	g.online = true
	var before: int = g.coins
	check(g.claim_collection(0) == Collections.COINS[0] and g.coins == before + Collections.COINS[0], "collections: online, paid")
	check(g.claim_collection(0) == 0, "collections: never paid twice")
	g.free()
	for group in PurlTalk.FAMILY + [PurlTalk.ALMOST, PurlTalk.PERFECT, PurlTalk.LONELY]:
		for text in group:
			check(String(text).length() <= 17, "purl: '%s' is short enough to leave the move counter readable" % text)
	check(PurlTalk.for_word("QQQQ", 3) == "" and PurlTalk.for_word("TIGER", 0) != PurlTalk.for_word("TIGER", 1), "purl: quiet on other words, lines rotate")


## The difficulty picked in Settings: Normal is the campaign as designed, the other four keep the
## words and twists and only move the number of moves a board needs.
func _difficulty_tests() -> void:
	check(PuzzleGen.DIFFICULTIES.size() == PuzzleGen.DIFFICULTY_SHIFT.size() and PuzzleGen.DIFFICULTIES[PuzzleGen.NORMAL] == "Normal", "difficulty: five names, Normal in the middle")
	var totals := [0, 0, 0, 0, 0]
	var same_board := true
	var same_words := true
	var count := 0
	for n in range(4, 200, 3):
		var normal := PuzzleGen.level(n, words)
		same_board = same_board and PuzzleGen.level(n, words, PuzzleGen.NORMAL).key() == normal.key()
		for d in PuzzleGen.DIFFICULTIES.size():
			var s := PuzzleGen.level(n, words, d)
			same_words = same_words and s.solved == normal.solved and s.group == normal.group and s.nailed == normal.nailed
			totals[d] += LoomSolver.par(s, words)
		count += 1
	check(same_board, "difficulty: Normal gives exactly the designed boards")
	check(same_words, "difficulty: every difficulty keeps the words and twists of the level")
	for d in range(1, totals.size()):
		check(totals[d] >= totals[d - 1], "difficulty: %s needs at least as many moves as %s (%d vs %d over %d levels)" % [PuzzleGen.DIFFICULTIES[d], PuzzleGen.DIFFICULTIES[d - 1], totals[d], totals[d - 1], count])
	check(totals[0] < totals[2] and totals[4] > totals[2], "difficulty: Very easy is clearly easier and Expert clearly harder than Normal %s" % str(totals))
	print("difficulty: total par over %d levels %s" % [count, str(totals)])


## The campaign must never change by accident: a fingerprint of 120 levels and 30 dailies.
func _frozen_level_tests() -> void:
	var text := ""
	for n in range(1, 121):
		var s := PuzzleGen.level(n, words)
		text += "%s|%s|%s|%s|%d|%s;" % [",".join(Array(s.solved)), s.key(), ",".join(Array(s.group)), ",".join(Array(s.dir)), s.nailed, str(s.veils.keys())]
	for d in range(20780, 20810):
		var s := PuzzleGen.daily(d, words)
		text += "%s|%s;" % [",".join(Array(s.solved)), s.key()]
	check(text.sha256_text() == FROZEN, "levels: the first 120 levels and 30 dailies are unchanged (%s)" % text.sha256_text())


## Every text the player sees is translated in every language (Tr): each key found in the sources
## (Tr.s / Tr.f / Tr.k, the scan of tools/extract_strings.gd) is in i18n/<code>.json, not empty,
## with the same placeholders; a key the sources no longer use is reported as stale.
func _i18n_tests() -> void:
	var keys := KeyScan.scan()
	check(keys.size() > 100, "i18n: the scan finds the game's texts (%d keys)" % keys.size())
	check(not keys.has(""), "i18n: no empty key")
	for code: String in Tr.codes():
		if code == "en":
			continue
		var path := "res://i18n/%s.json" % code
		var data = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		if typeof(data) != TYPE_DICTIONARY:
			check(false, "i18n: %s is missing or not a JSON object" % path)
			continue
		var missing := 0
		var empty := 0
		var mismatched: Array[String] = []
		var stale: Array[String] = []
		for key: String in keys:
			if not data.has(key):
				missing += 1
			elif String(data[key]).strip_edges() == "":
				empty += 1
			elif KeyScan.placeholders(String(data[key])) != KeyScan.placeholders(key):
				mismatched.append(key)
		for key: String in data:
			if not keys.has(key):
				stale.append(key)
		print("i18n %s: %d keys, %d missing, %d empty, %d placeholder mismatches, %d stale" % [code, keys.size(), missing, empty, mismatched.size(), stale.size()])
		for key: String in mismatched:
			print("  %s placeholders differ: %s" % [code, key.c_escape()])
		for key: String in stale:
			print("  %s stale (no longer used): %s" % [code, key.c_escape()])
		var problems := missing + empty + mismatched.size() + stale.size()
		if problems == 0:
			passed += 1
		else:
			failed += problems


## Every language with its own words (data/words/<code>) builds real levels: right size, unsolved at
## the start, every designed row a word of the list, solved by playing the hints (2026-12-23).
func _language_word_tests() -> void:
	PuzzleGen.reset(false)
	for code in Tr.codes():
		if code == "en" or WordList.language_of(code) == "en" or (part != "" and part != code):
			continue
		var w := WordList.load_for(code)
		# as Game.set_language: boards stay 4 columns wide when a language has few words of 5 tiles (hi, zh).
		# Decks are cached by word count: two languages may have the same count, so reset each time.
		var cols := 5 if w.of_length(5).size() >= 600 else 4
		PuzzleGen.reset(false, cols)
		var enough := w.of_length(5).size() >= 900 and w.of_length(4).size() >= 400 if cols == 5 else w.of_length(4).size() >= 900 and w.of_length(3).size() >= 250
		check(enough, "%s: enough design words (%d of 5, %d of 4, %d of 3)" % [code, w.of_length(5).size(), w.of_length(4).size(), w.of_length(3).size()])
		# vulgar, violent or political words never build a level (tools/words/not_in_levels.json, 2026-12-24)
		var barred: PackedStringArray = String(JSON.parse_string(FileAccess.get_file_as_string("res://tools/words/not_in_levels.json"))[code]).split(" ")
		var leaked := []
		for n in [3, 4, 5]:
			for word in w.of_length(n):
				if w.shown(word) in barred:
					leaked.append(w.shown(word))
		check(barred.size() > 15 and leaked.is_empty(), "%s: no barred word builds a level (%s)" % [code, " ".join(leaked)])
		var started := Time.get_ticks_msec()
		var bad := 0
		for n in [1, 2, 3, 5, 8, 13, 21, 34, 55, 89, 144, 233, 377]:
			var p := PuzzleGen.level(n, w)
			var ok := not p.is_won(w) and p.cols <= cols
			var s := p
			var used := 0
			while not s.is_won(w) and used < 12:
				var h := LoomSolver.hint(s, w)
				if h.is_empty():
					break
				s = s.moved(h)
				used += 1
			ok = ok and s.is_won(w)
			bad += 0 if ok else 1
		check(bad == 0, "%s: 13 sample levels unsolved at start and won by the hints (%d bad)" % [code, bad])
		print("  words %s: %d/%d/%d design words, 13 levels in %d ms" % [code, w.of_length(3).size(), w.of_length(4).size(), w.of_length(5).size(), Time.get_ticks_msec() - started])
	PuzzleGen.reset(true)
