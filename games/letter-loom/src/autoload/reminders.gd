extends Node
## The daily-puzzle reminder (autoload "Reminders"). Android: the LoomReminders plugin posts it;
## desktop and tests: no-op. The plan is rebuilt when the app goes to the background and when the
## setting changes; shown reminders are cleared when the player comes back. The Android 13+
## permission is asked once, after a win (a natural break), never at start-up.

var plugin: Object
var asked := false


func _ready() -> void:
	if Engine.has_singleton("LoomReminders"):
		plugin = Engine.get_singleton("LoomReminders")


func supported() -> bool:
	return plugin != null


func allowed() -> bool:
	return supported() and bool(plugin.call("has_permission"))


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		reschedule()
	elif what == NOTIFICATION_APPLICATION_RESUMED and supported():
		plugin.call("cancel_all") # the player is here: clear what was shown


func reschedule() -> void:
	if not supported():
		return
	if not Game.reminders_on or not allowed():
		plugin.call("cancel_all")
		return
	var now := int(Time.get_unix_time_from_system())
	var local_as_utc := int(Time.get_unix_time_from_datetime_dict(Time.get_datetime_dict_from_system(false)))
	var at := PackedInt64Array()
	var titles := PackedStringArray()
	var bodies := PackedStringArray()
	var plan := ReminderPlan.times(now, local_as_utc - now)
	var seed_value := int(now / 86400) + Game.unlocked
	for i in plan.size():
		at.append(plan[i] * 1000)
		titles.append(Tr.s(ReminderPlan.title_for(i, seed_value)))
		bodies.append(Tr.s(ReminderPlan.body_for(i, seed_value)))
	plugin.call("schedule", at, titles, bodies)


## The system prompt (Android 13+), once per session, only while reminders are wanted.
func ask_permission() -> void:
	if not supported() or asked or allowed() or not Game.reminders_on:
		return
	asked = true
	OS.request_permission("android.permission.POST_NOTIFICATIONS")
