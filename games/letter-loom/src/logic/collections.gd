class_name Collections
extends RefCounted
## Word families to complete (2026-11-29): every word standing on a won board counts once for its
## family (the subjects of the themed boards). Three goals per family, each paid once, with a
## connection (offline rewards rule). Pure and tested; Game keeps which words were met.
## Families are PuzzleGen.THEMES in order: saved ids are "<family index>.<goal index>", append only.

const GOALS := [5, 15, 30]
const COINS := [40, 100, 250]

static var _family := {}         ## WORD -> family index, built on first use


static func count() -> int:
	return PuzzleGen.THEMES.size()


static func name_of(family: int) -> String:
	return Tr.s(PuzzleGen.THEMES[family]["name"])


## The family of a word, -1 when it has none.
static func family_of(word: String) -> int:
	if _family.is_empty():
		for i in PuzzleGen.THEMES.size():
			for key in ["w4", "w5"]:
				for w in PuzzleGen.THEMES[i][key]:
					if not _family.has(w):
						_family[w] = i
	return _family.get(word, -1)


static func found(family: int, met: Dictionary) -> int:
	var n := 0
	for w in met:
		if family_of(String(w)) == family:
			n += 1
	return n


static func id(family: int, goal: int) -> String:
	return "%d.%d" % [family, goal]


## The first goal of a family not claimed yet, -1 when the family is complete.
static func next_goal(family: int, claimed: Dictionary) -> int:
	for g in GOALS.size():
		if not claimed.has(id(family, g)):
			return g
	return -1


static func ready(family: int, met: Dictionary, claimed: Dictionary) -> bool:
	var g := next_goal(family, claimed)
	return g >= 0 and found(family, met) >= GOALS[g]
