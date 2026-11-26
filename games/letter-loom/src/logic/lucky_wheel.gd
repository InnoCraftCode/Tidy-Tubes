class_name LuckyWheel
extends RefCounted
## Lucky wheel (night of 2026-11-27, from the owner's "continue with your own ideas"): one free
## spin a day (online: a free claim), and up to VIDEO_SPINS more a day for a rewarded video the
## player chooses. Eight prizes with weights: small prizes often, the jackpot rarely. Pure and
## tested; the spin draws a number in [0, total_weight) and pick() turns it into a prize.

const VIDEO_SPINS := 2
## [label, coins, hints, weight]. Order = slices clockwise from the top of the wheel.
const PRIZES := [
	["20", 20, 0, 24],
	["1 hint", 0, 1, 16],
	["40", 40, 0, 20],
	["100", 100, 0, 6],
	["60", 60, 0, 13],
	["2 hints", 0, 2, 9],
	["150", 150, 0, 3],
	["300", 300, 0, 1],
]


static func total_weight() -> int:
	var t := 0
	for p in PRIZES:
		t += int(p[3])
	return t


## The slice a draw in [0, total_weight) lands on.
static func pick(roll: int) -> int:
	var r := clampi(roll, 0, total_weight() - 1)
	for i in PRIZES.size():
		r -= int(PRIZES[i][3])
		if r < 0:
			return i
	return 0


static func free_ready(today: int, last_free_day: int) -> bool:
	return last_free_day != today


static func video_spins_left(today: int, video_day: int, used: int) -> int:
	return VIDEO_SPINS if video_day != today else maxi(0, VIDEO_SPINS - used)


## Angle (radians, clockwise from the top) of the middle of slice i.
static func slice_angle(i: int) -> float:
	return (i + 0.5) * TAU / PRIZES.size()
