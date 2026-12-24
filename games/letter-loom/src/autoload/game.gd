extends Node
## Progress, wallet, settings and services (autoload "Game"). The save is a small versioned
## JSON written atomically (temp file, then rename).

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 4

var words: WordList
var met_words := {}              ## WORD of a family -> true once it stood on a won board (saved)
var collections_claimed := {}    ## Collections.id -> true (saved)
var rush_best := 0               ## best Word Rush score (saved)
var rush_day := -1               ## day of the coins counted in rush_paid (saved)
var rush_paid := 0
var unlocked := 1                ## highest campaign level that can be played
var stars := {}                  ## "level" -> best stars (1-3)
var gift_day := -1               ## day of the free-coin videos counted in gift_videos (saved)
var gift_videos := 0
var missions_day := -1           ## day the mission progress below belongs to (saved)
var missions_progress := {}      ## kind -> count today (saved)
var missions_claimed := {}       ## mission id -> true today (saved)
var missions_bonus := false      ## the all-three bonus claimed today (saved)
var wheel_free_day := -1         ## day of the last free spin (saved)
var wheel_video_day := -1        ## day the video spins below belong to (saved)
var wheel_video_spins := 0
var star_chests_claimed := 0     ## star chests opened (saved), see StarChests
var chest_at := 0                ## Unix time the gift chest was last opened (saved)
var _banner_owners := {}         ## screens that want the banner (shown while any does)
var gates_opened := {}           ## "chapter" -> true: star gates opened with coins or a video
var coins := 0
var hints := Economy.START_HINTS
var daily_day := -1              ## day number of the last TODAY's-daily won (streak clock)
var daily_moves := 0
var daily_stars := 0
var daily_streak := 0
var daily_days := {}             ## "day" -> best stars, today's and past puzzles
var archive_open := {}           ## "day" -> true, past puzzles paid for
var word_book := {}              ## bonus WORD -> day it was first found
var tapestries_claimed := 0
var stitches_seen := 0           ## stitches already shown on the tapestry screen (the rest animate in)
var owned_styles := {}           ## style id -> true (the free defaults are always owned)
var purl_style := "purl.teal"
var tile_style := "tiles.classic"
var bg_style := "bg.cream"
var fx_style := "fx.none"        ## effect around Purl (style shop, 2026-11-26)
var map_style := "map.spring"    ## map theme (style shop, 2026-11-26)
var sound_on := true
var music_on := true
var haptics_on := true
var reduce_motion := false
var large_letters := false
var high_contrast := false
var reminders_on := true
var analytics_on := true         ## usage statistics + crash reports (autoload Telemetry), as Knotlight
var difficulty := PuzzleGen.NORMAL  ## index in PuzzleGen.DIFFICULTIES, chosen in Settings (2026-12-21)
var rows_told := false           ## the "rows slide too" card was shown (saved, rules v3 of 2026-12-21)
var language := ""               ## Tr code chosen in Settings, "" = the phone language (saved, 2026-12-23)
var save_enabled := true         ## tests turn it off
var launches := 0                ## app starts (saved): no app open ad on the very first one
var last_app_open := 0           ## Unix time of the last app open ad (saved)
var paused_at := 0               ## Unix time the app went to the background (0 = in front)
var streak_offer_shown := false  ## once per session
var pending_coins := 0           ## coins earned offline, paid when online again (saved)
var offline_levels := 0          ## levels won in a row offline (saved)
var online := true               ## last connectivity check (assumed online until the first answer)
var _net: HTTPRequest
var _net_busy := false

## Emitted when coins earned offline arrive (amount), so a screen can celebrate.
signal pending_collected(amount: int)
## Emitted when the connection state changes.
signal online_changed(is_online: bool)

const NET_CHECK_URL := "https://connectivitycheck.gstatic.com/generate_204"
const NET_CHECK_EVERY := 30.0
var home_coins := -1.0           ## what the home counters showed last (they roll from there)
var home_stars := -1.0

var ads: AdProvider
var pacing := AdPacing.new()
var _definitions := {}


func _ready() -> void:
	words = WordList.load_default() # the save may choose another language: see load_save
	# Debug builds: a labelled fake ad. Release builds: no ads until the AdMob plugin is wired.
	var admob := AdMobProvider.create()
	if admob != null:
		ads = admob
	else:
		ads = DebugAdProvider.new(self) if OS.is_debug_build() else AdProvider.new()
	load_save()
	_net = HTTPRequest.new()
	_net.timeout = 6.0
	_net.request_completed.connect(_on_net_checked)
	add_child(_net)
	var timer := Timer.new()
	timer.wait_time = NET_CHECK_EVERY
	timer.autostart = true
	timer.timeout.connect(check_connection)
	add_child(timer)
	check_connection.call_deferred()


func now_s() -> float:
	return Time.get_ticks_msec() / 1000.0


func today() -> int:
	return PuzzleGen.day_number(int(Time.get_unix_time_from_system()))


# ---------------------------------------------------------------- campaign

func stars_for(level: int) -> int:
	return int(stars.get(str(level), 0))


func total_stars() -> int:
	var total := 0
	for k in stars:
		total += int(stars[k])
	return total


## Returns the coins this win paid.
func record_win(level: int, earned: int) -> int:
	var before := stars_for(level)
	var paid := Economy.win_reward(before, earned)
	stars[str(level)] = maxi(before, earned)
	unlocked = maxi(unlocked, level + 1)
	earn(paid)
	save()
	return paid


## Star gates: is this chapter (0-based, 10 levels) open?
func chapter_open(chapter: int) -> bool:
	return StarGates.is_open(chapter, total_stars(), gates_opened, unlocked)


## A campaign level can be played: reached, and its chapter open.
func level_open(level: int) -> bool:
	return level <= unlocked and chapter_open(StarGates.chapter_of(level))


## Opens a gate for good (paid with coins, or after a rewarded video the SDK confirmed).
func open_gate(chapter: int) -> void:
	gates_opened[str(chapter)] = true
	save()


# ---------------------------------------------------------------- gifts (opt-in videos)

func unix_now() -> int:
	return int(Time.get_unix_time_from_system())


func free_videos_left() -> int:
	return Gifts.videos_left(today(), gift_day, gift_videos)


## Counts one opt-in video against the daily cap (call only after the SDK confirmed the reward).
func use_free_video() -> void:
	if gift_day != today():
		gift_day = today()
		gift_videos = 0
	gift_videos += 1
	save()


func chest_wait() -> int:
	return Gifts.chest_wait(unix_now(), chest_at)


## Opens the chest (times 2 after a video): pays at once, restarts its clock. Returns the coins.
func open_chest(times: int) -> int:
	var amount := Gifts.chest_coins(unix_now()) * maxi(1, times)
	chest_at = unix_now()
	earn(amount)
	save()
	return amount


# ---------------------------------------------------------------- daily missions

## A new day: fresh progress and claims.
func _missions_roll() -> void:
	if missions_day != today():
		missions_day = today()
		missions_progress = {}
		missions_claimed = {}
		missions_bonus = false


func missions_today() -> Array:
	return Missions.of_day(today())


## Something the missions count happened (see Missions for the kinds).
func note_mission(kind: String, amount := 1) -> void:
	_missions_roll()
	missions_progress[kind] = int(missions_progress.get(kind, 0)) + amount
	save()


func mission_progress(i: int) -> int:
	_missions_roll()
	var m: Dictionary = missions_today()[i]
	return mini(int(missions_progress.get(m["kind"], 0)), int(m["goal"]))


## "open", "ready" (done, not claimed) or "claimed".
func mission_state(i: int) -> String:
	_missions_roll()
	var m: Dictionary = missions_today()[i]
	if missions_claimed.has(m["id"]):
		return "claimed"
	return "ready" if Missions.done(m, missions_progress) else "open"


## Pays a finished mission once, online. Returns the coins (0 = nothing paid).
func claim_mission(i: int) -> int:
	if mission_state(i) != "ready" or not online:
		return 0
	var m: Dictionary = missions_today()[i]
	missions_claimed[m["id"]] = true
	earn(int(m["coins"]))
	save()
	return int(m["coins"])


func missions_all_claimed() -> bool:
	for i in Missions.PER_DAY:
		if mission_state(i) != "claimed":
			return false
	return true


## The bonus once all three are claimed, online. Returns the coins (0 = nothing paid).
func claim_missions_bonus() -> int:
	_missions_roll()
	if missions_bonus or not missions_all_claimed() or not online:
		return 0
	missions_bonus = true
	earn(Missions.BONUS_COINS)
	hints += Missions.BONUS_HINTS
	save()
	return Missions.BONUS_COINS


## Something to collect on the missions page (for the badge).
func missions_waiting() -> bool:
	for i in Missions.PER_DAY:
		if mission_state(i) == "ready":
			return true
	return missions_all_claimed() and not missions_bonus


# ---------------------------------------------------------------- lucky wheel

func wheel_free_ready() -> bool:
	return LuckyWheel.free_ready(today(), wheel_free_day)


func wheel_video_left() -> int:
	return LuckyWheel.video_spins_left(today(), wheel_video_day, wheel_video_spins)


## Pays a drawn slice at once. Returns its index.
func _pay_slice() -> int:
	var i := LuckyWheel.pick(randi() % LuckyWheel.total_weight())
	var prize: Array = LuckyWheel.PRIZES[i]
	if int(prize[1]) > 0:
		earn(int(prize[1]))
	hints += int(prize[2])
	save()
	return i


## The free spin of the day (online). Returns the slice, or -1 when it cannot spin.
func spin_free() -> int:
	if not wheel_free_ready() or not online:
		return -1
	wheel_free_day = today()
	return _pay_slice()


## A spin after a rewarded video the SDK confirmed. Returns the slice, or -1 (cap reached).
func spin_after_video() -> int:
	if wheel_video_left() <= 0:
		return -1
	if wheel_video_day != today():
		wheel_video_day = today()
		wheel_video_spins = 0
	wheel_video_spins += 1
	return _pay_slice()


func star_chests_ready() -> int:
	return StarChests.ready(total_stars(), star_chests_claimed)


## Opens one star chest when one is ready and the game is online: pays coins and a hint at once.
## Returns the coins (0 = nothing opened).
func claim_star_chest() -> int:
	if star_chests_ready() <= 0 or not online:
		return 0
	star_chests_claimed += 1
	var amount := StarChests.coins(star_chests_claimed)
	earn(amount)
	hints += StarChests.HINTS
	save()
	return amount


## The anchored banner shows while at least one screen wants it, so one screen leaving never
## hides the banner of the screen arriving.
func want_banner(owner: Node) -> void:
	_banner_owners[owner.get_instance_id()] = true
	ads.show_banner()


func release_banner(owner: Node) -> void:
	_banner_owners.erase(owner.get_instance_id())
	if _banner_owners.is_empty():
		ads.hide_banner()


# ---------------------------------------------------------------- daily puzzles

func daily_done() -> bool:
	return daily_day == today()


func day_stars(day: int) -> int:
	return int(daily_days.get(str(day), 0))


## Today, a past puzzle already won, or a past puzzle paid for.
func can_play_day(day: int) -> bool:
	return day == today() or daily_days.has(str(day)) or archive_open.has(str(day))


func open_day(day: int) -> void:
	archive_open[str(day)] = true
	save()


## Today's puzzle: only the first win counts (it is one attempt at a score) and it moves the
## streak. A past puzzle: best stars kept, coins on its first win. Returns the coins paid.
func record_daily(day: int, moves: int, earned: int) -> int:
	var key := str(day)
	if day == today():
		if daily_day == day:
			return 0
		daily_streak = daily_streak + 1 if daily_day == day - 1 else 1
		daily_day = day
		daily_moves = moves
		daily_stars = earned
		daily_days[key] = earned
		var paid := Economy.daily_reward(daily_streak)
		earn(paid)
		save()
		return paid
	var first := not daily_days.has(key)
	daily_days[key] = maxi(day_stars(day), earned)
	var paid := Economy.ARCHIVE_COINS if first else 0
	earn(paid)
	save()
	return paid


## The streak as the player sees it: it ends when a day was missed.
func current_streak() -> int:
	return daily_streak if daily_day >= today() - 1 else 0


## Exactly one day missed after a streak of two or more: it can still be saved.
func streak_at_risk() -> bool:
	return daily_day == today() - 2 and daily_streak >= 2


func save_streak() -> void:
	if streak_at_risk():
		daily_day = today() - 1 # the missed day is forgiven, not counted
		save()


# ---------------------------------------------------------------- words and tapestry

## A bonus word: true (and coins) the first time it is ever found.
func add_bonus_word(word: String) -> bool:
	if word_book.has(word):
		return false
	word_book[word] = today()
	earn(Economy.BONUS_WORD_COINS)
	note_mission("bonus_word")
	save()
	return true


## The words of a won board join their families (Collections).
func meet_words(board: LoomState) -> void:
	for r in board.rows:
		var word := board.row_text(r)
		if Collections.family_of(word) >= 0:
			met_words[word] = true


func collections_ready() -> int:
	var n := 0
	for f in (Collections.count() if words_language == "en" else 0): # English families only

		if Collections.ready(f, met_words, collections_claimed):
			n += 1
	return n


## Pays the next goal of a family, once, with a connection. Returns the coins (0 = nothing paid).
func claim_collection(family: int) -> int:
	if not online or not Collections.ready(family, met_words, collections_claimed):
		return 0
	var goal := Collections.next_goal(family, collections_claimed)
	collections_claimed[Collections.id(family, goal)] = true
	coins += Collections.COINS[goal]
	save()
	return Collections.COINS[goal]


## A Word Rush run ended: best score and capped coins. Returns the coins paid.
func record_rush(boards: int, score: int) -> int:
	if rush_day != today():
		rush_day = today()
		rush_paid = 0
	var amount := Rush.coins(boards, rush_paid)
	rush_paid += amount
	rush_best = maxi(rush_best, score)
	earn(amount)
	save()
	return amount


## The game and puzzle language (2026-12-23): the texts (Tr), then the words, their definitions and
## the decks of the level generator. "" follows the phone.
func set_language(code: String) -> void:
	language = code
	Tr.use(code)
	var puzzles := WordList.language_of(Tr.current())
	if puzzles != words_language:
		words_language = puzzles
		words = WordList.load_for(puzzles)
		_definitions.clear()
		PuzzleGen.reset(puzzles == "en", 5 if words.of_length(5).size() >= 600 else 4)


var words_language := "en"       ## language of the puzzle words (English when the game language has none)


## The word book of the current puzzle language: a word found in another language waits there
## (an English word in the Arabic book showed reversed, without its definition).
func book_words() -> Array:
	var out := []
	for w in word_book.keys():
		if words.known.has(w):
			out.append(w)
	out.sort()
	return out


## A word as the player reads it (see WordList.shown).
func word_text(word: String) -> String:
	return words.shown(word)


func definition(word: String) -> String:
	if _definitions.is_empty():
		var f := FileAccess.open(WordList.folder_of(words_language) + "definitions.txt", FileAccess.READ)
		if f != null:
			for line in f.get_as_text().split("\n", false):
				var bar := line.find("|")
				if bar > 0:
					_definitions[line.substr(0, bar)] = line.substr(bar + 1)
	return _definitions.get(word, "")


## Every star is one stitch: campaign stars plus daily puzzle stars.
func stitches() -> int:
	var total := total_stars()
	for k in daily_days:
		total += int(daily_days[k])
	return total


func tapestry_to_claim() -> bool:
	return Tapestry.completed(stitches()) > tapestries_claimed


func claim_tapestry() -> void:
	if not tapestry_to_claim() or not online:
		return
	tapestries_claimed += 1
	coins += Tapestry.REWARD_COINS
	hints += Tapestry.REWARD_HINTS
	save()


# ---------------------------------------------------------------- style shop

func owns(id: String) -> bool:
	return int(Styles.find(id).get("price", 0)) == 0 or owned_styles.has(id)


func equipped(kind: String) -> String:
	match kind:
		"purl":
			return purl_style
		"tiles":
			return tile_style
		"fx":
			return fx_style
		"map":
			return map_style
	return bg_style


## Buys (when needed and affordable) and wears a style. Returns false when coins are short.
func buy_style(id: String) -> bool:
	var item := Styles.find(id)
	if item.is_empty() or item["id"] != id:
		return false
	if not owns(id):
		if Styles.level_of(id) > unlocked: # rare styles wait for the player to get that far
			return false
		if not spend(int(item["price"])):
			return false
		owned_styles[id] = true
		_event("shop_purchase", {"item": id, "price": int(item["price"])})
	match Styles.kind_of(id):
		"purl":
			purl_style = id
		"tiles":
			tile_style = id
		"bg":
			bg_style = id
		"fx":
			fx_style = id
		"map":
			map_style = id
	save()
	return true


# ---------------------------------------------------------------- connection and offline rewards

## Asks a tiny Google endpoint whether the internet answers (no data sent but the request).
func check_connection() -> void:
	if _net == null or _net_busy:
		return
	_net_busy = true
	if _net.request(NET_CHECK_URL, [], HTTPClient.METHOD_GET) != OK:
		_net_busy = false
		set_online(false)


func _on_net_checked(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_net_busy = false
	set_online(result == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 400)


func set_online(value: bool) -> void:
	var changed := value != online
	online = value
	if online and pending_coins > 0:
		var st := _offline_state()
		var amount := OfflineRewards.collect(st)
		_apply_offline_state(st)
		save()
		pending_collected.emit(amount)
	elif online and offline_levels > 0:
		offline_levels = 0
		save()
	if changed:
		online_changed.emit(online)


## Coins from play: into the purse online, into the pending purse offline. Returns the amount.
func earn(amount: int) -> int:
	var st := _offline_state()
	OfflineRewards.earn(st, amount, online)
	_apply_offline_state(st)
	return amount


## A level won (campaign or daily): true when the "you're offline" card is due.
func note_level_won() -> bool:
	var st := _offline_state()
	var due := OfflineRewards.level_won(st, online)
	_apply_offline_state(st)
	save()
	return due


func _offline_state() -> Dictionary:
	return {"coins": coins, "pending": pending_coins, "offline_levels": offline_levels}


func _apply_offline_state(st: Dictionary) -> void:
	coins = st["coins"]
	pending_coins = st["pending"]
	offline_levels = st["offline_levels"]


# ---------------------------------------------------------------- app open ad

## The opening screen asks this each frame once the game is ready: wait for the app open ad?
## (launches is counted when the opening ends, hence the + 1.)
func hold_opening(held_s: float) -> bool:
	if ads.provider_name() != "admob" or not online:
		return false
	var now := int(Time.get_unix_time_from_system())
	var due := pacing.app_open_allowed(now, last_app_open, unlocked, 1 << 30, launches + 1, now_s())
	return AdPacing.hold_opening(due, ads.app_open_ready(), held_s)


## Called once when the opening screen ends (cold start) and when the app comes back to the
## front. Shows an app open ad when AdPacing allows it and one is loaded.
func maybe_app_open(away_s: int) -> void:
	var now := int(Time.get_unix_time_from_system())
	if not pacing.app_open_allowed(now, last_app_open, unlocked, away_s, launches, now_s()) or not ads.app_open_ready():
		return
	last_app_open = now
	pacing.on_full_screen_ad(now_s())
	save()
	ads.show_app_open(func(): pass)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if ads != null and ads.has_method("on_app_focus"):
			ads.call("on_app_focus", what == NOTIFICATION_APPLICATION_FOCUS_IN)
	if what == NOTIFICATION_APPLICATION_RESUMED:
		check_connection()
	if what == NOTIFICATION_APPLICATION_PAUSED:
		paused_at = int(Time.get_unix_time_from_system())
	elif what == NOTIFICATION_APPLICATION_RESUMED and paused_at > 0:
		var away := int(Time.get_unix_time_from_system()) - paused_at
		paused_at = 0
		maybe_app_open(away)


# ---------------------------------------------------------------- wallet and feel

func spend(price: int) -> bool:
	if coins < price:
		return false
	coins -= price
	save()
	return true


func buzz(ms: int) -> void:
	if haptics_on:
		Input.vibrate_handheld(ms)


# ---------------------------------------------------------------- save

## Telemetry by name: tests load this script without the autoloads, where the identifier fails.
func _event(name: String, params := {}) -> void:
	var t := get_node_or_null("/root/Telemetry")
	if t != null:
		t.event(name, params)


func save() -> void:
	if not save_enabled:
		return
	var data := {"met_words": met_words, "collections_claimed": collections_claimed,
		"rush_best": rush_best, "rush_day": rush_day, "rush_paid": rush_paid, "version": SAVE_VERSION, "unlocked": unlocked, "stars": stars, "coins": coins, "hints": hints,
		"daily_day": daily_day, "daily_moves": daily_moves, "daily_stars": daily_stars, "daily_streak": daily_streak,
		"daily_days": daily_days, "archive_open": archive_open, "gates_opened": gates_opened, "gift_day": gift_day, "gift_videos": gift_videos, "chest_at": chest_at, "star_chests_claimed": star_chests_claimed, "wheel_free_day": wheel_free_day, "wheel_video_day": wheel_video_day, "wheel_video_spins": wheel_video_spins, "missions_day": missions_day, "missions_progress": missions_progress, "missions_claimed": missions_claimed, "missions_bonus": missions_bonus, "word_book": word_book,
		"tapestries_claimed": tapestries_claimed, "stitches_seen": stitches_seen, "owned_styles": owned_styles,
		"purl_style": purl_style, "tile_style": tile_style, "bg_style": bg_style, "fx_style": fx_style, "map_style": map_style,
		"sound_on": sound_on, "music_on": music_on, "haptics_on": haptics_on, "reduce_motion": reduce_motion,
		"pending_coins": pending_coins, "offline_levels": offline_levels, "launches": launches, "last_app_open": last_app_open, "large_letters": large_letters, "high_contrast": high_contrast, "reminders_on": reminders_on, "analytics_on": analytics_on, "difficulty": difficulty, "rows_told": rows_told, "language": language}
	var f := FileAccess.open(SAVE_PATH + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data))
	f.close()
	DirAccess.rename_absolute(SAVE_PATH + ".tmp", SAVE_PATH)


func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return
	unlocked = maxi(1, int(d.get("unlocked", 1)))
	stars = _dict(d, "stars")
	coins = maxi(0, int(d.get("coins", 0)))                      # version 1 saves had no wallet
	hints = maxi(0, int(d.get("hints", Economy.START_HINTS)))
	daily_day = int(d.get("daily_day", -1))
	daily_moves = int(d.get("daily_moves", 0))
	daily_stars = int(d.get("daily_stars", 0))
	daily_streak = int(d.get("daily_streak", 0))
	daily_days = _dict(d, "daily_days")
	if daily_days.is_empty() and daily_day >= 0 and daily_stars > 0: # version 2 kept only the last daily
		daily_days[str(daily_day)] = daily_stars
	archive_open = _dict(d, "archive_open")
	gates_opened = _dict(d, "gates_opened")
	met_words = _dict(d, "met_words")
	collections_claimed = _dict(d, "collections_claimed")
	rush_best = maxi(0, int(d.get("rush_best", 0)))
	rush_day = int(d.get("rush_day", -1))
	rush_paid = maxi(0, int(d.get("rush_paid", 0)))
	gift_day = int(d.get("gift_day", -1))
	gift_videos = maxi(0, int(d.get("gift_videos", 0)))
	chest_at = maxi(0, int(d.get("chest_at", 0)))
	star_chests_claimed = maxi(0, int(d.get("star_chests_claimed", 0)))
	wheel_free_day = int(d.get("wheel_free_day", -1))
	wheel_video_day = int(d.get("wheel_video_day", -1))
	wheel_video_spins = maxi(0, int(d.get("wheel_video_spins", 0)))
	missions_day = int(d.get("missions_day", -1))
	missions_progress = _dict(d, "missions_progress")
	missions_claimed = _dict(d, "missions_claimed")
	missions_bonus = bool(d.get("missions_bonus", false))
	word_book = _dict(d, "word_book")
	tapestries_claimed = maxi(0, int(d.get("tapestries_claimed", 0)))
	launches = maxi(0, int(d.get("launches", 0)))
	pending_coins = maxi(0, int(d.get("pending_coins", 0)))
	offline_levels = maxi(0, int(d.get("offline_levels", 0)))
	last_app_open = maxi(0, int(d.get("last_app_open", 0)))
	stitches_seen = maxi(0, int(d.get("stitches_seen", 0)))
	owned_styles = _dict(d, "owned_styles")
	purl_style = _style(d, "purl_style", "purl")
	tile_style = _style(d, "tile_style", "tiles")
	bg_style = _style(d, "bg_style", "bg")
	fx_style = _style(d, "fx_style", "fx")
	map_style = _style(d, "map_style", "map")
	sound_on = bool(d.get("sound_on", true))
	music_on = bool(d.get("music_on", true))
	haptics_on = bool(d.get("haptics_on", true))
	reduce_motion = bool(d.get("reduce_motion", false))
	large_letters = bool(d.get("large_letters", false))
	high_contrast = bool(d.get("high_contrast", false))
	reminders_on = bool(d.get("reminders_on", true))
	analytics_on = bool(d.get("analytics_on", true))
	difficulty = clampi(int(d.get("difficulty", PuzzleGen.NORMAL)), 0, PuzzleGen.DIFFICULTIES.size() - 1)
	rows_told = bool(d.get("rows_told", false))
	language = String(d.get("language", ""))
	set_language(language)


## A saved style id, or the free default when it is unknown or no longer owned.
func _style(d: Dictionary, key: String, kind: String) -> String:
	var id := String(d.get(key, ""))
	if id == "" or Styles.kind_of(id) != kind or Styles.find(id).get("id", "") != id or not owns(id):
		return Styles.default_of(kind) # saves older than the style shop, unknown or unowned ids
	return id


func _dict(d: Dictionary, key: String) -> Dictionary:
	var v = d.get(key, {})
	return v if typeof(v) == TYPE_DICTIONARY else {}
