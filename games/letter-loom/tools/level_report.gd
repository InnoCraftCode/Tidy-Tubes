extends SceneTree
## Measures the campaign (backlog A-01): par by stretch and by place in the wave, twists, rows
## already lit, rest between two uses of a word, and the time a level takes to build.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/level_report.gd -- 1000


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var count := int(args[0]) if args.size() > 0 else 1000
	var words := WordList.load_default()
	words.prefixes()
	for n in [3, 4, 5]:
		print("design words of %d letters: %d" % [n, words.of_length(n).size()])
	var bands := [[1, 12], [13, 30], [31, 60], [61, 160], [161, 400], [401, count]]
	var seen := {}
	var uses := {}
	var rest := 99999
	var rest_all := 99999
	var slowest := 0
	var total_us := 0
	var place := {}
	for b in bands:
		var pars := {}
		var twists := {}
		var ways := 0
		for n in range(b[0], mini(b[1], count) + 1):
			var t0 := Time.get_ticks_usec()
			var p := PuzzleGen.level(n, words)
			var us := Time.get_ticks_usec() - t0
			slowest = maxi(slowest, us)
			total_us += us
			var par := LoomSolver.par(p, words)
			pars[par] = int(pars.get(par, 0)) + 1
			ways += p.lit_rows(words).count(true)
			var label := "+".join(PuzzleGen.twists_for(n))
			twists[label if label != "" else "plain"] = int(twists.get(label if label != "" else "plain", 0)) + 1
			if n > 120:
				if not place.has((n - 1) % 10):
					place[(n - 1) % 10] = []
				place[(n - 1) % 10].append(par)
			for w in p.solved:
				if seen.has(w):
					rest_all = mini(rest_all, n - int(seen[w]))
					if PuzzleGen.theme_index(n) < 0 and PuzzleGen.theme_index(int(seen[w])) < 0:
						rest = mini(rest, n - int(seen[w]))
				seen[w] = n
				uses[w] = int(uses.get(w, 0)) + 1
		print("levels %s  par %s  rows lit at start %.2f  %s" % [str(b), str(pars), float(ways) / maxi(1, b[1] - b[0] + 1), str(twists)])
	for k in 10:
		var sum := 0
		for v in place.get(k, []):
			sum += v
		print("place %d of the wave: average par %.2f" % [k + 1, float(sum) / maxi(1, place.get(k, []).size())])
	var most := 0
	for w in uses:
		most = maxi(most, uses[w])
	print("distinct words %d, most used %d times, shortest rest %d levels (themed boards included: %d)" % [seen.size(), most, rest, rest_all])
	print("build time: average %.1f ms, slowest %.1f ms" % [total_us / 1000.0 / count, slowest / 1000.0])
	quit()
