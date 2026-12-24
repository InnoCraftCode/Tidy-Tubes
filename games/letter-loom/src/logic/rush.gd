class_name Rush
extends RefCounted
## Word Rush (2026-11-29, owner: "more in the game, attractive for players"): 90 seconds of small
## boards, optional, never needed to progress. A solved board gives points and a little time; solving
## it in par moves in a row raises a multiplier. Coins are capped a day so it cannot be farmed.
## Pure and tested. It never touches the campaign: boards come from their own seeds.

const FROM_LEVEL := 10           ## the mode appears on the map once this level is reached
const SECONDS := 90.0
const BONUS_SECONDS := 4.0       ## per solved board
const EXTRA_SECONDS := 30.0       ## once a run, when time is up, for a rewarded video
const COINS_PER_BOARD := 3
const COINS_PER_RUN := 45
const COINS_PER_DAY := 120
const MAX_MULTIPLIER := 5


## The board number `index` (0-based) of a run: 3 x 3 to warm up, then 3 x 4, then 4 x 4.
static func board(run_seed: int, index: int, words: WordList) -> LoomState:
	var rows := 3 if index < 8 else 4
	var cols := 3 if index < 2 else 4
	return PuzzleGen.build(run_seed * 48611 + index * 7919 + 101, rows, cols, words)


## The multiplier after a board: one more when it was solved in par moves, else back to 1.
static func next_multiplier(now: int, moves: int, par: int) -> int:
	return mini(now + 1, MAX_MULTIPLIER) if moves <= par else 1


static func points(multiplier: int, rows: int) -> int:
	return 10 * rows * multiplier


static func time_after(left: float) -> float:
	return minf(SECONDS, left + BONUS_SECONDS)


## Coins of a run, given what the mode already paid today.
static func coins(boards: int, paid_today: int) -> int:
	return clampi(mini(boards * COINS_PER_BOARD, COINS_PER_RUN), 0, maxi(0, COINS_PER_DAY - paid_today))
