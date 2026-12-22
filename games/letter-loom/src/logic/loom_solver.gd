class_name LoomSolver
extends RefCounted
## Short exact searches for the generator, hints and tests (rules v3: rows slide too).
## With rows and columns both sliding, the positions of a 5 x 5 board run into the millions, so
## nothing searches them all: a board is built by sliding lines away from its words (PuzzleGen),
## the search here only proves that no shorter way exists up to a few moves, and the way back
## along the board's trail always exists. One move = one column (with the columns tied to it,
## mirrored ones going the other way) or one row, slid by any number of steps. A nailed column
## never slides up or down. Veils change nothing here: they only hide letters from the player.

const DEEP := 3                  ## longest search the generator runs to prove a par


## The shortest list of moves (at most `depth`) that makes every row a word; [] when none is that
## short or the board is already won.
static func within(state: LoomState, words: WordList, depth: int) -> Array:
	if state.is_won(words):
		return []
	var moves := state.all_moves()
	for d in range(1, depth + 1):
		var path := []
		if _search(state, words, moves, d, path):
			return path
	return []


## Fewest moves that win from here when it is at most `depth`, else -1 (0 = already won).
static func shortest(state: LoomState, words: WordList, depth := DEEP) -> int:
	if state.is_won(words):
		return 0
	var path := within(state, words, depth)
	return -1 if path.is_empty() else path.size()


## The par of a board: the generator's number when it has one, else a short search, else the
## length of the way back along its trail.
static func par(state: LoomState, words: WordList) -> int:
	if state.par >= 0:
		return state.par
	var found := shortest(state, words, 2)
	return found if found >= 0 else state.trail.size()


## One move towards a win: [axis, line, steps], or [] when already won.
## A win within two moves is shown first; otherwise one step back along the board's trail
## (the way to its designed words, which always exists).
static func hint(state: LoomState, words: WordList) -> Array:
	if state.is_won(words):
		return []
	var path := within(state, words, 2)
	if not path.is_empty():
		return path[0]
	return state.way_back()


static func _search(state: LoomState, words: WordList, moves: Array, left: int, path: Array) -> bool:
	if left == 1:
		var last := _winning_move(state, words, moves, path[-1] if not path.is_empty() else [])
		if last.is_empty():
			return false
		path.append(last)
		return true
	for m in moves:
		if not path.is_empty() and state.same_line(path[-1], m):
			continue # two slides of one line are one move
		path.append(m)
		if _search(state.moved(m), words, moves, left - 1, path):
			return true
		path.pop_back()
	return false


## A single move that wins from here, [] when there is none. A row slide changes one row only,
## so it can only win when every other row already reads a word.
static func _winning_move(state: LoomState, words: WordList, moves: Array, previous: Array) -> Array:
	var bad := []
	for r in state.rows:
		if not words.has(state.row_text(r)):
			bad.append(r)
			if bad.size() > 1:
				break
	for m in moves:
		if not previous.is_empty() and state.same_line(previous, m):
			continue
		if m[0] == LoomState.ROW:
			if bad.size() != 1 or m[1] != bad[0]:
				continue
			var text := state.row_text(m[1])
			var turned := text.substr(state.cols - m[2]) + text.substr(0, state.cols - m[2])
			if words.has(turned):
				return m
		elif _column_wins(state, words, m[1], m[2]):
			return m
	return []


## Every row reads a word once column c (and its group) slides down by `steps`; no copy made.
static func _column_wins(state: LoomState, words: WordList, c: int, steps: int) -> bool:
	for r in state.rows:
		var text := ""
		for k in state.cols:
			if state.group[k] == state.group[c]:
				text += state.letter(posmod(r - steps * state.dir[k] * state.dir[c], state.rows), k)
			else:
				text += state.letter(r, k)
		if not words.has(text):
			return false
	return true
