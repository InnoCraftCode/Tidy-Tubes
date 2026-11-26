class_name AdProvider
extends RefCounted
## Every ad goes through this interface (workspace rule). The base class is the "no ads"
## provider: nothing is ever ready, so the game offers coins instead of videos and keeps the
## whole screen for the board. Formats (owner's choice of 2026-11-25): rewarded, interstitial,
## anchored banner, app open. AdMobProvider (Android plugin) and DebugAdProvider subclass it.

## Emitted when the banner appears, disappears or changes height (screens re-layout).
signal banner_changed


func provider_name() -> String:
	return "none"


func rewarded_ready() -> bool:
	return false


func interstitial_ready() -> bool:
	return false


func app_open_ready() -> bool:
	return false


## on_reward is called at most once, and only when the ad network confirms the reward;
## on_done is always called once, after the ad closes or fails.
func show_rewarded(_on_reward: Callable, on_done: Callable) -> void:
	on_done.call()


func show_interstitial(on_done: Callable) -> void:
	on_done.call()


func show_app_open(on_done: Callable) -> void:
	on_done.call()


func show_banner() -> void:
	pass


func hide_banner() -> void:
	pass


## Banner height in screen pixels (0 when none is showing).
func banner_height_px() -> int:
	return 0


func privacy_required() -> bool:
	return false


func show_privacy() -> void:
	pass
