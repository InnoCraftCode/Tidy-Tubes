@tool
extends EditorPlugin
## Registers the Android export plugin that packages the game's own Android plugins (source:
## android-plugin/): LoomReminders (local reminders) and PurlwordAds (AdMob + UMP consent).

var export_plugin: AndroidExportPlugin


func _enter_tree() -> void:
	export_plugin = AndroidExportPlugin.new()
	add_export_plugin(export_plugin)


func _exit_tree() -> void:
	remove_export_plugin(export_plugin)
	export_plugin = null


class AndroidExportPlugin extends EditorExportPlugin:
	const PLUGIN := "loom_reminders"
	## Google's demo app id: debug builds only (https://developers.google.com/admob/android/test-ads).
	const DEMO_APP_ID := "ca-app-pub-3940256099942544~3347511713"

	func _get_name() -> String:
		return "LoomReminders"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
		return PackedStringArray([PLUGIN + "/bin/LoomReminders-" + ("debug" if debug else "release") + ".aar"])

	func _get_android_dependencies(platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
		return PackedStringArray([
			"androidx.core:core:1.13.1",
			# same versions as Knotlight and Tidy Tubes (workspace stack, ADR-001)
			"com.google.android.libraries.ads.mobile.sdk:ads-mobile-sdk:1.6.0",
			"com.google.android.ump:user-messaging-platform:4.0.0"])

	## The SDK reads the app id from the manifest. Release builds use the production id from the
	## git-ignored admob_ids.cfg when it exists; without it, the game shows no ads at all.
	func _get_android_manifest_application_element_contents(platform: EditorExportPlatform, debug: bool) -> String:
		var app_id := DEMO_APP_ID
		if not debug:
			var cfg := ConfigFile.new()
			if cfg.load("res://admob_ids.cfg") == OK:
				app_id = String(cfg.get_value("admob", "app_id", DEMO_APP_ID))
		return '<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="%s"/>\n' % app_id
