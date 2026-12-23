class_name Missions
extends RefCounted
## Daily missions (night of 2026-11-27, from the owner's "continue with your own ideas"): three
## small goals a day, the same for everyone on the same day (seeded by the day number), each paying
## coins once done, and a bonus when all three are claimed. Claims need a connection (offline
## rewards rule); progress counts offline too. Pure and tested; Game keeps the progress.
## Kinds counted by the game: "win" (any level or puzzle won), "three_stars", "no_hint" (won
## without a hint), "bonus_word" (a new word for the word book), "daily" (today's puzzle).

const PER_DAY := 3
const BONUS_COINS := 100
const BONUS_HINTS := 1
## Ids are saved (claimed missions): never rename one, append new ones only.
static var POOL := [
	{"id": "win3", "kind": "win", "goal": 3, "coins": 40, "text": Tr.k("Win 3 levels")},
	{"id": "win5", "kind": "win", "goal": 5, "coins": 60, "text": Tr.k("Win 5 levels")},
	{"id": "stars2", "kind": "three_stars", "goal": 2, "coins": 50, "text": Tr.k("Get three stars twice")},
	{"id": "stars4", "kind": "three_stars", "goal": 4, "coins": 80, "text": Tr.k("Get three stars 4 times")},
	{"id": "bonus1", "kind": "bonus_word", "goal": 1, "coins": 40, "text": Tr.k("Find a new bonus word")},
	{"id": "nohint2", "kind": "no_hint", "goal": 2, "coins": 50, "text": Tr.k("Win 2 levels without a hint")},
	{"id": "daily", "kind": "daily", "goal": 1, "coins": 40, "text": Tr.k("Solve today's daily puzzle")},
]


## The three missions of a day: different kinds, picked from the pool by the day number.
static func of_day(day: int) -> Array:
	var rng := SeedRng.new(day * 31 + 7)
	var order := range(POOL.size())
	for i in range(order.size() - 1, 0, -1): # Fisher-Yates with the frozen generator
		var j := rng.below(i + 1)
		var tmp: int = order[i]
		order[i] = order[j]
		order[j] = tmp
	var out := []
	var kinds := {}
	for i in order:
		var m: Dictionary = POOL[i]
		if kinds.has(m["kind"]):
			continue
		kinds[m["kind"]] = true
		out.append(m)
		if out.size() == PER_DAY:
			break
	return out


static func done(m: Dictionary, progress: Dictionary) -> bool:
	return int(progress.get(m["kind"], 0)) >= int(m["goal"])


## Seconds until the next day's missions (days are UTC, like the daily puzzle).
static func seconds_left(now_unix: int) -> int:
	return 86400 - posmod(now_unix, 86400)
