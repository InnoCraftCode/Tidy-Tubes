class_name ReminderPlan
extends RefCounted
## When and what the reminders say. Owner's rules of 2026-11-25, the same as Knotlight and Tidy
## Tubes: a first one FIRST_DELAY_MIN after the player leaves, then one every CADENCE_H hours,
## never during the quiet hours (local time, 00:30 to 06:30): a reminder that would land there
## moves to 06:30 and the cadence continues from it. Pure functions: the clock and the time zone
## are passed in. Until 2026-11-25 it was one reminder a day at 19:00.

const FIRST_DELAY_MIN := 1
const CADENCE_H := 3
const QUIET_START_MIN := 30            ## 00:30
const QUIET_END_MIN := 6 * 60 + 30     ## 06:30
const MAX := 12                        ## reminders planned each time the app is left
static var TITLES := [Tr.k("A new puzzle is on the loom"), Tr.k("Today's Purlword is ready"), Tr.k("Five words are waiting"),
	Tr.k("Your daily puzzle is here"), Tr.k("Purl has a new board for you"), Tr.k("Your tapestry wants a stitch"),
	Tr.k("A few words before the next break?"), Tr.k("The columns are waiting for you")]
static var BODIES := [Tr.k("Slide columns and rows until every row is a word."), Tr.k("Can you solve it at par today?"),
	Tr.k("A few minutes, five words, one good feeling."), Tr.k("Keep your streak going with today's board."),
	Tr.k("New letters, new words. Come and weave them."), Tr.k("Everyone gets the same puzzle today. How few moves will you need?"),
	Tr.k("One more level, one more stitch on your tapestry."), Tr.k("Purl kept your place on the loom.")]
## The first reminder, a minute after leaving, speaks to what was just left.
static var FIRST_TITLE := Tr.k("Your puzzle is right where you left it")
static var FIRST_BODY := Tr.k("One more slide and the row might read a word.")


## Unix times (seconds) of the reminders. now: Unix time; offset: local time minus UTC in seconds.
## done_today is kept for callers; the daily texts simply rotate with the others.
static func times(now: int, offset: int, _done_today := false) -> Array[int]:
	var out: Array[int] = []
	var local_t := now + offset + FIRST_DELAY_MIN * 60
	for i in MAX:
		local_t = outside_quiet(local_t)
		out.append(local_t - offset)
		local_t += CADENCE_H * 3600
	return out


static func minute_of_day(local_t: int) -> int:
	return int(posmod(local_t, 86400) / 60)


static func is_quiet(local_t: int) -> bool:
	var m := minute_of_day(local_t)
	return m >= QUIET_START_MIN and m < QUIET_END_MIN


## A local time in the quiet hours moves to their end (06:30 the same day).
static func outside_quiet(local_t: int) -> int:
	if not is_quiet(local_t):
		return local_t
	return local_t - posmod(local_t, 86400) + QUIET_END_MIN * 60


## Text of the i-th reminder of a plan (the first one is about the board just left).
static func title_for(i: int, seed_value: int) -> String:
	return FIRST_TITLE if i == 0 else TITLES[posmod(seed_value + i, TITLES.size())]


static func body_for(i: int, seed_value: int) -> String:
	return FIRST_BODY if i == 0 else BODIES[posmod(seed_value * 3 + i, BODIES.size())]


static func title(n: int) -> String:
	return TITLES[posmod(n, TITLES.size())]


static func body(n: int) -> String:
	return BODIES[posmod(n, BODIES.size())]
