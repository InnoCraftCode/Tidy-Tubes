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
const TITLES := ["A new puzzle is on the loom", "Today's Purlword is ready", "Five words are waiting",
	"Your daily puzzle is here", "Purl has a new board for you", "Your tapestry wants a stitch",
	"A few words before the next break?", "The columns are waiting for you"]
const BODIES := ["Slide columns and rows until every row is a word.", "Can you solve it at par today?",
	"A few minutes, five words, one good feeling.", "Keep your streak going with today's board.",
	"New letters, new words. Come and weave them.", "Everyone gets the same puzzle today. How few moves will you need?",
	"One more level, one more stitch on your tapestry.", "Purl kept your place on the loom."]
## The first reminder, a minute after leaving, speaks to what was just left.
const FIRST_TITLE := "Your puzzle is right where you left it"
const FIRST_BODY := "One more slide and the row might read a word."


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
