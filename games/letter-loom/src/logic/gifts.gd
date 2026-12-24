class_name Gifts
extends RefCounted
## Opt-in rewards on the home screen (owner, 2026-11-26: "more ads for the most money, but follow
## the rules"). Rewarded videos are always the player's choice and pay at once:
## - Free coins: VIDEO_COINS per video, at most VIDEOS_PER_DAY a day (a cap keeps it a bonus).
## - Gift chest: free every CHEST_EVERY_S; a video doubles it, or opens it early (same daily cap).
## Free claims need a connection (offline rewards rule), the videos do anyway. Pure and tested.

const VIDEO_COINS := 25
const VIDEOS_PER_DAY := 10
const CHEST_EVERY_S := 3 * 3600
const CHEST_COINS := [20, 30, 25, 40, 30, 50]


## Videos still allowed today (the count restarts each day).
static func videos_left(today: int, saved_day: int, used: int) -> int:
	return VIDEOS_PER_DAY if saved_day != today else maxi(0, VIDEOS_PER_DAY - used)


## Seconds before the chest is free again (0 = ready; never opened = ready).
static func chest_wait(now_unix: int, last_unix: int) -> int:
	if last_unix <= 0 or now_unix < last_unix: # a clock set back never locks the chest
		return 0
	return maxi(0, CHEST_EVERY_S - (now_unix - last_unix))


## Coins in the chest: changes from one chest to the next.
static func chest_coins(now_unix: int) -> int:
	return CHEST_COINS[posmod(now_unix / CHEST_EVERY_S, CHEST_COINS.size())]


## "2h 05m", "14m", "45s".
static func clock(seconds: int) -> String:
	if seconds >= 3600:
		return Tr.f("%dh %02dm", [seconds / 3600, (seconds % 3600) / 60])
	if seconds >= 60:
		return Tr.f("%dm", seconds / 60)
	return Tr.f("%ds", maxi(0, seconds))
