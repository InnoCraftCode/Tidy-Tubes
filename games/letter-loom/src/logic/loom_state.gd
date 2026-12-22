class_name LoomState
extends RefCounted
## The board and its rules. A puzzle is `rows` words of `cols` letters written one under the
## other; every column is a loop of letters that slides up or down, and every row is a loop that
## slides left or right (rules v3, 2026-12-21: rows slide too). The player wins when every row
## reads a word again (any words: the designed ones or others the list knows).
## Tied columns (same `group`) always slide together; a nailed column never slides up or down,
## but rows still slide across it.
## Immutable by convention: shifted() and rolled() return a NEW state. No Node, no drawing.

const COLUMN := 0                       ## move axis: a column (and its tied ones) slides down
const ROW := 1                          ## move axis: a row slides right

var rows := 0
var cols := 0
var solved: PackedStringArray = []      ## the designed words, top to bottom
var tiles: PackedInt32Array = []        ## per cell (r * cols + c): the designed cell its letter comes from
var dir: PackedInt32Array = []          ## per column: 1, or -1 when it slides against its group (mirror)
var nailed := -1                        ## a column that never slides up or down, -1 = none
var veils := {}                         ## Vector2i(designed row, column) -> true: letter hidden until its row is a word
var group: PackedInt32Array = []        ## per column: its group; columns of a group slide together
var trail: Array = []                   ## moves from the designed board to this one, merged: [axis, line, steps]
var par := -1                           ## moves the generator scrambled the board with (-1 = unknown, and on every moved copy)


## A board whose columns are slid down by `offsets` from the designed words.
## groups: one id per column (empty = every column on its own).
static func make(words: Array, offsets: Array, groups: Array = []) -> LoomState:
	var s := LoomState.new()
	s.rows = words.size()
	s.cols = String(words[0]).length()
	for w in words:
		s.solved.append(String(w))
	for c in s.cols:
		s.group.append(int(groups[c]) if c < groups.size() else c)
		s.dir.append(1)
	s.tiles.resize(s.rows * s.cols)
	for r in s.rows:
		for c in s.cols:
			s.tiles[r * s.cols + c] = r * s.cols + c
	var seen := {}
	var out := s
	for c in s.cols:
		if seen.has(s.group[c]):
			continue
		seen[s.group[c]] = true
		if posmod(int(offsets[c]), s.rows) != 0:
			out = out.shifted(c, int(offsets[c]))
	return out


## The designed cell (row, column) whose letter shows at row r, column c.
func source(r: int, c: int) -> Vector2i:
	var k := tiles[r * cols + c]
	return Vector2i(k / cols, k % cols)


## The letter shown at row r of column c.
func letter(r: int, c: int) -> String:
	var k := tiles[r * cols + c]
	return solved[k / cols][k % cols]


func row_text(r: int) -> String:
	var out := ""
	for c in cols:
		out += letter(r, c)
	return out


## The columns that slide with column c (itself included).
func tied(c: int) -> Array[int]:
	var out: Array[int] = []
	for k in cols:
		if group[k] == group[c]:
			out.append(k)
	return out


func has_ties() -> bool:
	for c in cols:
		if tied(c).size() > 1:
			return true
	return false


## The different groups, in column order.
func groups() -> Array[int]:
	var out: Array[int] = []
	for c in cols:
		if not out.has(group[c]):
			out.append(group[c])
	return out


## Column c can slide (it is not nailed, nor tied to the nailed one).
func can_slide(c: int) -> bool:
	return nailed < 0 or group[c] != group[nailed]


## The state after sliding column c (and the columns tied to it) down by `steps`
## (negative = up). Wraps around. A nailed column does not move.
func shifted(c: int, steps: int) -> LoomState:
	var s := _copy()
	if not can_slide(c) or posmod(steps, rows) == 0:
		return s
	for k in cols:
		if group[k] == group[c]:
			var by := steps * dir[k] * dir[c]
			for r in rows:
				s.tiles[r * cols + k] = tiles[posmod(r - by, rows) * cols + k]
	var first := tied(c)[0]
	s._note(COLUMN, first, steps * dir[first] * dir[c], rows)
	return s


## The state after sliding row r right by `steps` (negative = left). Wraps around.
func rolled(r: int, steps: int) -> LoomState:
	var s := _copy()
	if posmod(steps, cols) == 0:
		return s
	for c in cols:
		s.tiles[r * cols + c] = tiles[r * cols + posmod(c - steps, cols)]
	s._note(ROW, r, steps, cols)
	return s


## A move [axis, line, steps]: a column (any column of its group) slid down, or a row slid right.
func moved(move: Array) -> LoomState:
	return shifted(move[1], move[2]) if move[0] == COLUMN else rolled(move[1], move[2])


## Moves that change the board: every group that may slide (one column standing for it) by
## 1..rows-1, and every row by 1..cols-1.
func all_moves() -> Array:
	var out := []
	for g in groups():
		var c := -1
		for k in cols:
			if group[k] == g:
				c = k
				break
		if not can_slide(c):
			continue
		for steps in range(1, rows):
			out.append([COLUMN, c, steps])
	for r in rows:
		for steps in range(1, cols):
			out.append([ROW, r, steps])
	return out


## Two moves on the same column group or the same row (they would merge into one).
func same_line(a: Array, b: Array) -> bool:
	if a.is_empty() or b.is_empty() or a[0] != b[0]:
		return false
	return group[a[1]] == group[b[1]] if a[0] == COLUMN else a[1] == b[1]


## The move that brings the board one step back towards its designed words, [] on the design.
func way_back() -> Array:
	if trail.is_empty():
		return []
	var last: Array = trail[-1]
	var n := rows if last[0] == COLUMN else cols
	return [last[0], last[1], posmod(-int(last[2]), n)]


func has_mirror() -> bool:
	return dir.has(-1)


## The letter at row r of column c is under a veil.
func veiled(r: int, c: int) -> bool:
	return veils.has(source(r, c))


## Which rows read a word right now.
func lit_rows(words: WordList) -> Array[bool]:
	var out: Array[bool] = []
	for r in rows:
		out.append(words.has(row_text(r)))
	return out


func is_won(words: WordList) -> bool:
	for r in rows:
		if not words.has(row_text(r)):
			return false
	return true


func key() -> String:
	return ",".join(Array(tiles))


func _copy() -> LoomState:
	var s := LoomState.new()
	s.rows = rows
	s.cols = cols
	s.solved = solved
	s.group = group
	s.dir = dir
	s.nailed = nailed
	s.veils = veils
	s.tiles = tiles.duplicate()
	s.trail = trail.duplicate()
	return s


## Adds a move to the trail, merged with the last one when it slides the same line.
func _note(axis: int, line: int, steps: int, n: int) -> void:
	if not trail.is_empty() and same_line(trail[-1], [axis, line, steps]):
		var total := posmod(int(trail[-1][2]) + steps, n)
		trail.pop_back()
		if total != 0:
			trail.append([axis, line if axis == ROW else tied(line)[0], total])
		return
	trail.append([axis, line, posmod(steps, n)])
