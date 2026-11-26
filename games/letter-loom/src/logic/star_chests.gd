class_name StarChests
extends RefCounted
## Star chests (night of 2026-11-27, from the owner's "continue with your own ideas"): every
## EVERY stars in total opens one chest, so replaying old levels for three stars pays. The
## reward grows a little with each chest, plus a hint. Claiming is a free claim: it needs a
## connection (offline rewards rule); the chest simply waits. Pure and tested.

const EVERY := 50
const FIRST_COINS := 60
const STEP_COINS := 20
const MAX_COINS := 200
const HINTS := 1


## Chests earned by these stars and not claimed yet.
static func ready(total_stars: int, claimed: int) -> int:
	return maxi(0, total_stars / EVERY - claimed)


## Stars still missing for the next chest (after the ones ready).
static func missing(total_stars: int) -> int:
	return EVERY - total_stars % EVERY


## Coins in chest number n (1 = the first one ever).
static func coins(n: int) -> int:
	return mini(MAX_COINS, FIRST_COINS + STEP_COINS * maxi(0, n - 1))
