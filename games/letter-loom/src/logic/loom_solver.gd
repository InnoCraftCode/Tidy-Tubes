class_name LoomSolver
extends RefCounted
## Exhaustive search: a board has rows^groups reachable positions (3125 at most for 5 x 5), so
## every winning position can be listed. Used for par, hints and tests.
## One move = one column (with the columns tied to it) slid by any number of steps.


## Every reachable position (offset vector) in which all rows are words.
static func winning(state: LoomState, words: WordList) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	var groups := state.groups()
	var total := 1
	for g in groups:
		total *= state.rows
	var probe := state.with_offsets(state.offset)
	for index in total:
		var n := index
		for gi in groups.size():
			var steps := n % state.rows
			n /= state.rows
			for c in state.cols:
				if state.group[c] == groups[gi]:
					probe.offset[c] = posmod(state.offset[c] + steps, state.rows)
		if probe.is_won(words):
			out.append(probe.offset.duplicate())
	return out


## Groups that differ between the state and a reachable position = moves needed to get there.
static func distance(state: LoomState, target: PackedInt32Array) -> int:
	var d := 0
	for g in state.groups():
		for c in state.cols:
			if state.group[c] == g and state.offset[c] != target[c]:
				d += 1
				break
	return d


## The winning position closest to the current one (empty when there is none).
static func nearest(state: LoomState, words: WordList) -> PackedInt32Array:
	var best := PackedInt32Array()
	var best_d := 1 << 30
	for w in winning(state, words):
		var d := distance(state, w)
		if d < best_d:
			best_d = d
			best = w
	return best


## Fewest moves that win from here, -1 when the board cannot be won.
static func par(state: LoomState, words: WordList) -> int:
	var target := nearest(state, words)
	return -1 if target.is_empty() else distance(state, target)


## A column to slide and the steps (down) that bring it to the nearest winning position:
## [column, steps], or [] when already won or unwinnable.
static func hint(state: LoomState, words: WordList) -> Array:
	var target := nearest(state, words)
	if target.is_empty():
		return []
	for c in state.cols:
		if state.offset[c] != target[c]:
			return [c, posmod(target[c] - state.offset[c], state.rows)]
	return []
