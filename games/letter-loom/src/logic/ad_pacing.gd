class_name AdPacing
extends RefCounted
## When ads may show (GDD section 8). Owner, 2026-12-24: more ads again: app open past level 3,
## after 5 min away, every 30 min; a banner during Word Rush; more opt-in videos (Gifts, LuckyWheel,
## 30 more seconds in Word Rush). Interstitials stay at one per two wins, AdMob's limit.
## Owner, 2026-12-14: more ads (earlier start, 45 s gap, banner
## from level 2, app open after 15 min away and hourly, an interstitial after a Word Rush run).
## Before that, owner's choices of 2026-11-25: the same rules as Knotlight
## and Tidy Tubes for interstitials, plus a banner and an app open ad.
## - Interstitial: after a campaign win from level MIN_LEVEL + 1 on, at most every EVERY_WINS
##   wins; after a finished daily puzzle or Word Rush run; after a style-shop purchase; when an offer card is
##   closed. Never within MIN_GAP_S of another full-screen ad (rewarded and app open included).
##   AdMob guidance: at most one interstitial per two user actions, so EVERY_WINS stays >= 2.
## - Banner: anchored at the bottom of the puzzle screen from level BANNER_FROM on (the first
##   levels teach) and on daily puzzles; since 2026-11-26 also on the quiet pages (Past puzzles,
##   Word book, Tapestry; content sits above it). Never on the map, the shop, settings or dialogs.
## - Rewarded (always opt-in, paid once the SDK confirms): hints, double coins, streak, past
##   puzzles, star gates, and since 2026-11-26 the home side offers (Gifts: free coins, gift chest
##   double or early), capped at Gifts.VIDEOS_PER_DAY a day.
## - App open: when the game starts or comes back after APP_OPEN_AWAY_S in the background, never
##   on the very first launch, only once the player is past level APP_OPEN_FROM_LEVEL, at most
##   once every APP_OPEN_EVERY_S, and never right after another full-screen ad.
## Clocks are passed in (seconds).

const MIN_LEVEL := 3
const EVERY_WINS := 2
const MIN_GAP_S := 45.0
const BANNER_FROM := 2
const APP_OPEN_FROM_LEVEL := 3
const APP_OPEN_AWAY_S := 300
const APP_OPEN_EVERY_S := 1800
const APP_OPEN_HOLD_S := 3.0       ## longest the opening screen is kept for an ad still loading

var wins := 0
var last_full_screen := -1.0e9


func on_win(level_number: int, now_s: float) -> bool:
	wins += 1
	if level_number <= MIN_LEVEL:
		return false
	if wins % EVERY_WINS != 0:
		return false
	return _gap_ok(now_s)


## A finished daily puzzle: it does not count towards the every-2nd-win rhythm.
func on_daily(now_s: float) -> bool:
	return _gap_ok(now_s)


## A finished Word Rush run (the result card is a natural break).
func on_rush(now_s: float) -> bool:
	return _gap_ok(now_s)


## A completed style-shop purchase (a voluntary pause, as in Knotlight and Tidy Tubes).
func on_purchase(now_s: float) -> bool:
	return _gap_ok(now_s)


## The player dismissed an offer card (keep the streak, open a past puzzle, out of hints).
func on_popup_closed(now_s: float) -> bool:
	return _gap_ok(now_s)


func on_full_screen_ad(now_s: float) -> void:
	last_full_screen = now_s


func _gap_ok(now_s: float) -> bool:
	return now_s - last_full_screen >= MIN_GAP_S


static func banner_allowed(level_number: int, daily: bool) -> bool:
	return daily or level_number >= BANNER_FROM


## Keep the opening screen a little longer? Only while an app open ad may show (due) and is still
## loading, and never more than APP_OPEN_HOLD_S after the game itself is ready.
static func hold_opening(due: bool, ready: bool, held_s: float) -> bool:
	return due and not ready and held_s < APP_OPEN_HOLD_S


## now_unix / last_app_open_unix: wall clock (last = 0 when never shown); away_s: time spent in
## the background (cold start: pass a large number); launches: app starts so far, this one included.
func app_open_allowed(now_unix: int, last_app_open_unix: int, unlocked: int, away_s: int, launches: int, now_s: float) -> bool:
	if launches <= 1 or unlocked <= APP_OPEN_FROM_LEVEL or away_s < APP_OPEN_AWAY_S:
		return false
	if last_app_open_unix > 0 and now_unix - last_app_open_unix < APP_OPEN_EVERY_S:
		return false
	return _gap_ok(now_s)
