class_name LoomSolver
extends RefCounted
## Exact search for par, hints and tests. Columns are placed left to right and a branch is dropped
## as soon as one row no longer starts like any known word, so only a tiny part of the rows^columns
## positions is ever looked at. One move = one column (with the columns tied to it, mirrored ones
## going the other way) slid by any number of steps. A nailed column never moves. Veils change
## nothing here: they only hide letters from the player.


## Every reachable position (offset vector) in which all rows are words.
static func winning(state: LoomState, words: WordList) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	var starts := PackedStringArray()
	starts.resize(state.rows)
	_place(state, words.prefixes().get(state.cols, {}), 0, starts, {}, state.offset.duplicate(), 0, [1 << 30], out, false)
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
	var out: Array[PackedInt32Array] = []
	var starts := PackedStringArray()
	starts.resize(state.rows)
	_place(state, words.prefixes().get(state.cols, {}), 0, starts, {}, state.offset.duplicate(), 0, [1 << 30], out, true)
	return PackedInt32Array() if out.is_empty() else out[-1]


## Places column c and the ones after it. slid: group -> steps. limit[0]: with `closest`, only
## positions nearer than the best one found so far are kept.
static func _place(state: LoomState, prefixes: Dictionary, c: int, starts: PackedStringArray, slid: Dictionary,
		at: PackedInt32Array, moves: int, limit: Array, out: Array[PackedInt32Array], closest: bool) -> void:
	if closest and moves >= limit[0]:
		return
	if c == state.cols:
		limit[0] = moves
		out.append(at.duplicate())
		return
	var g := state.group[c]
	var known := slid.has(g)
	var tries := state.rows
	if known or (state.nailed >= 0 and state.group[state.nailed] == g):
		tries = 1
	for step in tries:
		var steps: int = slid[g] if known else step
		at[c] = posmod(state.offset[c] + steps * state.dir[c], state.rows)
		var next := PackedStringArray()
		var ok := true
		for r in state.rows:
			var start := starts[r] + state.solved[posmod(r - at[c], state.rows)][c]
			if not prefixes.has(start):
				ok = false
				break
			next.append(start)
		if not ok:
			continue
		if not known:
			slid[g] = steps
		_place(state, prefixes, c + 1, next, slid, at, moves + (1 if not known and steps != 0 else 0), limit, out, closest)
		if not known:
			slid.erase(g)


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
