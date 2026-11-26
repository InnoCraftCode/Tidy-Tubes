class_name Economy
extends RefCounted
## Coins and hints (GDD section 8). Soft currency only, earned by playing: no purchase.

const START_HINTS := 3
const HINT_PRICE := 40
const WIN_COINS := [0, 10, 15, 20]   ## by stars, for the first clear of a level
const DAILY_COINS := 40
const STREAK_BONUS := 5              ## per day of streak, capped
const STREAK_CAP := 7
const BONUS_WORD_COINS := 2          ## a word nobody planned, found for the first time ever
const ARCHIVE_PRICE := 30            ## open a missed daily puzzle (or a rewarded video)
const ARCHIVE_COINS := 15            ## first win of a past daily puzzle
const ARCHIVE_DAYS := 28             ## how far back past puzzles go
const STREAK_SAVE_PRICE := 60        ## keep the streak after one missed day (or a rewarded video)


## Coins for a campaign win: the first clear pays by stars, a replay pays only the improvement.
static func win_reward(stars_before: int, stars_now: int) -> int:
	return maxi(0, WIN_COINS[clampi(stars_now, 0, 3)] - WIN_COINS[clampi(stars_before, 0, 3)])


static func daily_reward(streak: int) -> int:
	return DAILY_COINS + STREAK_BONUS * clampi(streak - 1, 0, STREAK_CAP)
