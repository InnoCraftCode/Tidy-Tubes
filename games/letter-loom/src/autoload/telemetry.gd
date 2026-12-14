extends Node
## Analytics and crash reports (autoload "Telemetry"): Firebase through the PurlwordFirebase
## plugin on Android builds that carry a google-services.json; a no-op everywhere else (desktop,
## tests). Both follow the player's "Usage statistics" setting (Game.analytics_on).
## Event names follow Knotlight and Tidy Tubes where they mean the same thing (one vocabulary for
## the workspace dashboards): screen_view, level_start, level_complete, level_retry, level_undo,
## hint_used, daily_complete, rush_complete, shop_purchase, ad_rewarded, ad_interstitial.
## Never send anything that identifies the player (no names, no free text).

var plugin: Object


func _ready() -> void:
	if Engine.has_singleton("PurlwordFirebase"):
		plugin = Engine.get_singleton("PurlwordFirebase")
	apply_consent()


func ready() -> bool:
	return plugin != null and bool(plugin.call("is_ready"))


func apply_consent() -> void:
	if ready():
		plugin.call("set_enabled", Game.analytics_on)


## name: snake_case, 40 chars max; params: String / int / float / bool values.
func event(name: String, params := {}) -> void:
	if ready():
		plugin.call("event", name, params)


## A breadcrumb for the next crash report.
func log(message: String) -> void:
	if ready():
		plugin.call("log", message)


func record_error(message: String) -> void:
	if ready():
		plugin.call("record_error", message)


## Debug builds only: forces a crash to check that reports reach the Firebase console.
func test_crash() -> void:
	if ready() and OS.is_debug_build():
		plugin.call("test_crash")
