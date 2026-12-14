class_name LoomState
extends RefCounted
## The board and its rules. A puzzle is `rows` words of `cols` letters written one under the
## other; every column is a loop of letters that slides up or down. The player wins when every
## row reads a word again (any words: the designed ones or others the list knows).
## Tied columns (same `group`) always slide together.
## Immutable by convention: shifted() returns a NEW state. No Node, no drawing.

var rows := 0
var cols := 0
var solved: PackedStringArray = []      ## the designed words, top to bottom
var offset: PackedInt32Array = []       ## per column: steps it is slid down from the design
var dir: PackedInt32Array = []          ## per column: 1, or -1 when it slides against its group (mirror)
var nailed := -1                        ## a column that never moves, -1 = none
var veils := {}                         ## Vector2i(designed row, column) -> true: letter hidden until its row is a word
var group: PackedInt32Array = []        ## per column: its group; columns of a group slide together


## groups: one id per column (empty = every column on its own).
static func make(words: Array, offsets: Array, groups: Array = []) -> LoomState:
	var s := LoomState.new()
	s.rows = words.size()
	s.cols = String(words[0]).length()
	for w in words:
		s.solved.append(String(w))
	for c in s.cols:
		s.offset.append(posmod(int(offsets[c]), s.rows))
		s.group.append(int(groups[c]) if c < groups.size() else c)
		s.dir.append(1)
	return s


## The letter shown at row r of column c.
func letter(r: int, c: int) -> String:
	return solved[posmod(r - offset[c], rows)][c]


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


## The state after sliding column c (and the columns tied to it) down by `steps`
## (negative = up). Wraps around.
func shifted(c: int, steps: int) -> LoomState:
	var s := with_offsets(offset)
	if c == nailed:
		return s
	for k in cols:
		if group[k] == group[c]:
			s.offset[k] = posmod(offset[k] + steps * dir[k] * dir[c], rows)
	return s


func has_mirror() -> bool:
	return dir.has(-1)


## The letter at row r of column c is under a veil.
func veiled(r: int, c: int) -> bool:
	return veils.has(Vector2i(posmod(r - offset[c], rows), c))


func with_offsets(offsets: PackedInt32Array) -> LoomState:
	var s := LoomState.new()
	s.rows = rows
	s.cols = cols
	s.solved = solved
	s.group = group
	s.dir = dir
	s.nailed = nailed
	s.veils = veils
	s.offset = offsets.duplicate()
	return s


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
	return ",".join(Array(offset))
