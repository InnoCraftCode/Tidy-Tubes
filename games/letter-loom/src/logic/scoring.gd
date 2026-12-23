class_name Scoring
extends RefCounted
## Stars, bonus words and the text a player shares after a daily puzzle. Pure functions.

const HINT_COST := 2             ## a hint counts as this many moves
const SHARE_LINES := 10          ## longest grid in the shared text


## 3 stars at par, 2 within two moves of it, 1 otherwise.
static func stars(moves: int, hints: int, par: int) -> int:
	var total := moves + hints * HINT_COST
	if total <= par:
		return 3
	return 2 if total <= par + 2 else 1


## Rows that read a word nobody planned for this board (they earn a bonus).
static func bonus_rows(state: LoomState, words: WordList) -> Array[String]:
	var out: Array[String] = []
	for r in state.rows:
		var word := state.row_text(r)
		if words.has(word) and not state.solved.has(word):
			out.append(word)
	return out


## The spoiler-free text for the clipboard: the day, stars, moves and one line per move showing
## which rows were words after it (a hint is marked), never the letters.
## history: Array of {"lit": Array[bool], "hint": bool}.
static func share_text(day: int, moves: int, par: int, star_count: int, history: Array = []) -> String:
	var args := [day, "⭐".repeat(star_count), moves, par]
	var out := Tr.f("Purlword #%d  %s\n%d move (par %d)", args) if moves == 1 else Tr.f("Purlword #%d  %s\n%d moves (par %d)", args)
	var shown := history.slice(maxi(0, history.size() - SHARE_LINES))
	if history.size() > SHARE_LINES:
		out += "\n…"
	for step in shown:
		var line := ""
		for on in step["lit"]:
			line += "🟨" if on else "⬜"
		if step.get("hint", false):
			line += " 💡"
		out += "\n" + line
	return out
