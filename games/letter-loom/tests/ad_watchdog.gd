extends SceneTree
## AdMobProvider safety without a device (fake plugin): a full-screen ad that never shows still
## calls its "closed" callback once (the game never waits forever, no reward), a real ad is not
## cut short by the watchdog, and a second ad asked while one is up never steals the first
## one's callback. Takes about 12 s (the watchdog is 5 s).
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ad_watchdog.gd

class FakePlugin:
	extends Object
	var shown := 0
	func showRewarded() -> void: shown += 1
	func showInterstitial() -> void: shown += 1
	func showAppOpen() -> void: shown += 1

var failed := 0


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("%s: %s" % ["ok" if ok else "FAIL", what])
	if not ok:
		failed += 1


func _run() -> void:
	var p: Object = load("res://src/ads/admob_provider.gd").new()
	var fake := FakePlugin.new()
	p.set("plugin", fake)
	var wait: float = p.get("SHOW_WATCHDOG_S") + 0.4
	# 1. the ad never covers the app: done once, no reward
	var done := [0]
	var rewarded := [0]
	p.call("show_rewarded", func(): rewarded[0] += 1, func(): done[0] += 1)
	await create_timer(wait).timeout
	_check(done[0] == 1 and rewarded[0] == 0, "rewarded ad that never showed: done once, no reward")
	# 2. a real ad: the app loses focus, the watchdog stays quiet, the real close pays
	var closed := [0]
	p.call("show_interstitial", func(): closed[0] += 1)
	# 3. asked while one is up: answered at once, the first callback kept
	var second := [0]
	p.call("show_app_open", func(): second[0] += 1)
	_check(second[0] == 1 and fake.shown == 2, "second full-screen ad refused at once, not shown")
	p.call("on_app_focus", false)
	await create_timer(wait).timeout
	_check(closed[0] == 0, "watchdog quiet while a real ad covers the app")
	p.call("_on_interstitial_closed")
	p.call("_on_interstitial_closed") # a stray second signal
	_check(closed[0] == 1, "real close calls back exactly once")
	fake.free()
	print("Ad watchdog: %d failed" % failed)
	quit(1 if failed > 0 else 0)
