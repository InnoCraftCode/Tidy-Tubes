class_name AdMobProvider
extends AdProvider
## Real ads through the PurlwordAds Android plugin (GMA Next-Gen 1.6.0 + UMP 4.0.0): rewarded,
## interstitial, anchored adaptive banner and app open (owner's choice of 2026-11-25).
## Debug builds use Google's demo ids; release builds need res://admob_ids.cfg (git-ignored):
##   [admob]
##   app_id="ca-app-pub-...~..."
##   rewarded="ca-app-pub-.../..."
##   interstitial="ca-app-pub-.../..."
##   banner="ca-app-pub-.../..."
##   app_open="ca-app-pub-.../..."
## Without that file a release shows no ads at all. Rewards are granted once, only if the
## network reported "earned" before the ad closed. Ported from Knotlight's provider.

## Google's demo ad units (https://developers.google.com/admob/android/test-ads).
const DEMO := {"app_id": "ca-app-pub-3940256099942544~3347511713",
	"rewarded": "ca-app-pub-3940256099942544/5224354917",
	"interstitial": "ca-app-pub-3940256099942544/1033173712",
	"banner": "ca-app-pub-3940256099942544/9214589741",
	"app_open": "ca-app-pub-3940256099942544/9257395921"}

var plugin: Object
var earned := false
var pending_reward := Callable()
var pending_done := Callable()
var pending_interstitial := Callable()
var pending_app_open := Callable()
var banner_px := 0
var covered := false             ## the app lost focus since the last full-screen ad was asked for
var _ticket := 0                 ## which full-screen ad the watchdog is guarding

## A full-screen ad that has not covered the app this long after being asked for never showed:
## its "closed" callback is called so the game never waits on it (Next level, rewards...).
const SHOW_WATCHDOG_S := 5.0


## The provider to use on this device: real ads when the plugin and ids exist, else null.
static func create() -> AdMobProvider:
	if not Engine.has_singleton("PurlwordAds"):
		return null
	var ids := DEMO
	if not OS.is_debug_build():
		var cfg := ConfigFile.new()
		if cfg.load("res://admob_ids.cfg") != OK:
			return null # release without production ids: no ads rather than demo ads
		ids = {}
		for k in DEMO:
			ids[k] = String(cfg.get_value("admob", k, ""))
	var p := AdMobProvider.new()
	p.plugin = Engine.get_singleton("PurlwordAds")
	p.plugin.connect("rewarded_earned", p._on_earned)
	p.plugin.connect("rewarded_closed", p._on_rewarded_closed)
	p.plugin.connect("interstitial_closed", p._on_interstitial_closed)
	p.plugin.connect("app_open_closed", p._on_app_open_closed)
	p.plugin.connect("banner_loaded", p._on_banner_loaded)
	p.plugin.initialize(ids["app_id"], ids["rewarded"], ids["interstitial"], ids["banner"], ids["app_open"], "")
	return p


func provider_name() -> String:
	return "admob"


func rewarded_ready() -> bool:
	return plugin.isRewardedReady()


func interstitial_ready() -> bool:
	return plugin.isInterstitialReady()


func app_open_ready() -> bool:
	return plugin.isAppOpenReady()


func show_rewarded(on_reward: Callable, on_done: Callable) -> void:
	if _full_screen_pending():
		on_done.call() # one full-screen ad at a time: never lose the first one's callback
		return
	earned = false
	pending_reward = on_reward
	pending_done = on_done
	_guard()
	plugin.showRewarded()


func show_interstitial(on_done: Callable) -> void:
	if _full_screen_pending():
		on_done.call()
		return
	pending_interstitial = on_done
	_guard()
	plugin.showInterstitial()


func show_app_open(on_done: Callable) -> void:
	if _full_screen_pending():
		on_done.call()
		return
	pending_app_open = on_done
	_guard()
	plugin.showAppOpen()


func _full_screen_pending() -> bool:
	return pending_done.is_valid() or pending_interstitial.is_valid() or pending_app_open.is_valid()


## Game forwards the app focus here: an ad on screen takes the focus away from the game.
func on_app_focus(focused: bool) -> void:
	if not focused:
		covered = true


## Starts the watchdog for the ad just asked for.
func _guard() -> void:
	covered = false
	_ticket += 1
	var ticket := _ticket
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.create_timer(SHOW_WATCHDOG_S, true).timeout.connect(_watchdog.bind(ticket))


## The ad never covered the app: close it on its behalf (no reward: nothing was watched).
## When it did cover the app, the real "closed" signal will come and nothing is done here.
func _watchdog(ticket: int) -> void:
	if ticket != _ticket or covered:
		return
	if pending_done.is_valid():
		earned = false
		_on_rewarded_closed()
	if pending_interstitial.is_valid():
		_on_interstitial_closed()
	if pending_app_open.is_valid():
		_on_app_open_closed()


func show_banner() -> void:
	plugin.showBanner()
	banner_changed.emit.call_deferred() # screens that only listen (tapestry, word book) re-place their content


func hide_banner() -> void:
	plugin.hideBanner()
	banner_changed.emit.call_deferred()


## Banner height in screen pixels (0 when none is showing).
func banner_height_px() -> int:
	return int(plugin.getBannerHeightPx())


func privacy_required() -> bool:
	return plugin.isPrivacyOptionsRequired()


func show_privacy() -> void:
	plugin.showPrivacyOptions()


## Telemetry by name (this script also loads where the autoloads do not exist).
func _event(name: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var t := tree.root.get_node_or_null("Telemetry") if tree != null else null
	if t != null:
		t.event(name, {})


func _on_earned() -> void:
	earned = true


func _on_rewarded_closed() -> void:
	var reward := pending_reward
	var done := pending_done
	pending_reward = Callable()
	pending_done = Callable()
	if earned:
		_event("ad_rewarded")
	if earned and reward.is_valid():
		reward.call() # once: the callable is cleared before calling
	earned = false
	if done.is_valid():
		done.call()


func _on_interstitial_closed() -> void:
	var done := pending_interstitial
	pending_interstitial = Callable()
	_event("ad_interstitial")
	if done.is_valid():
		done.call()


func _on_app_open_closed() -> void:
	var done := pending_app_open
	pending_app_open = Callable()
	if done.is_valid():
		done.call()


func _on_banner_loaded(height_px: int) -> void:
	banner_px = height_px
	banner_changed.emit()
