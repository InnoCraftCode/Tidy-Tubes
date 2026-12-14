@tool
extends EditorPlugin
## Registers the Android export plugin that packages the game's own Android plugins (source:
## android-plugin/): LoomReminders (local reminders), PurlwordAds (AdMob + UMP consent) and
## PurlwordFirebase (Analytics + Crashlytics, only when res://google-services.json exists).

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
		var deps := PackedStringArray([
			"androidx.core:core:1.13.1",
			# same versions as Knotlight and Tidy Tubes (workspace stack, ADR-001)
			"com.google.android.libraries.ads.mobile.sdk:ads-mobile-sdk:1.6.0",
			"com.google.android.ump:user-messaging-platform:4.0.0"])
		if not _firebase().is_empty():
			deps.append_array(PackedStringArray([
				"platform(\"com.google.firebase:firebase-bom:%s\")" % FIREBASE_BOM,
				"com.google.firebase:firebase-analytics",
				"com.google.firebase:firebase-crashlytics",
				"com.google.firebase:firebase-crashlytics-ndk"]))
		return deps

	## Firebase (Analytics + Crashlytics) is in the build only when the git-ignored
	## res://google-services.json exists (Firebase console, project purlword, app
	## com.ben.laama.purlword). Same technique as Knotlight's export plugin.
	const GOOGLE_SERVICES := "res://google-services.json"
	const FIREBASE_BOM := "35.1.0"
	const PACKAGE := "com.ben.laama.purlword"

	## The values PurlwordFirebase needs to start Firebase by hand (the Godot gradle build has
	## no google-services plugin): read from google-services.json for this package. {} = off.
	func _firebase() -> Dictionary:
		if not FileAccess.file_exists(GOOGLE_SERVICES):
			return {}
		var data = JSON.parse_string(FileAccess.get_file_as_string(GOOGLE_SERVICES))
		if typeof(data) != TYPE_DICTIONARY:
			push_warning("google-services.json is not valid JSON: Firebase off")
			return {}
		var info: Dictionary = data.get("project_info", {})
		for client in data.get("client", []):
			var ci: Dictionary = client.get("client_info", {})
			if String(ci.get("android_client_info", {}).get("package_name", "")) != PACKAGE:
				continue
			var keys: Array = client.get("api_key", [])
			return {
				"app_id": String(ci.get("mobilesdk_app_id", "")),
				"api_key": String(keys[0].get("current_key", "")) if not keys.is_empty() else "",
				"project_id": String(info.get("project_id", "")),
				"sender_id": String(info.get("project_number", "")),
				"storage_bucket": String(info.get("storage_bucket", ""))}
		push_warning("google-services.json has no client for " + PACKAGE + ": Firebase off")
		return {}

	## What the google-services Gradle plugin would generate: Firebase Analytics reads
	## google_app_id (and friends) from string resources, not from FirebaseOptions (Knotlight
	## gotcha, 2026-11-12). Written into the gradle build template before every Android export,
	## removed when the JSON is absent.
	const VALUES_XML := "res://android/build/res/values/google-services.xml"

	func _export_begin(features: PackedStringArray, is_debug: bool, path: String, flags: int) -> void:
		if not features.has("android"):
			return
		var fb := _firebase()
		var abs := ProjectSettings.globalize_path(VALUES_XML)
		if fb.is_empty():
			if FileAccess.file_exists(VALUES_XML):
				DirAccess.remove_absolute(abs)
			return
		var rows := {"google_app_id": fb["app_id"], "gcm_defaultSenderId": fb["sender_id"],
			"google_api_key": fb["api_key"], "google_crash_reporting_api_key": fb["api_key"],
			"project_id": fb["project_id"], "google_storage_bucket": fb["storage_bucket"]}
		var xml := "<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<!-- Generated at export by addons/loom_reminders/plugin.gd from google-services.json. -->\n<resources>\n"
		for key in rows:
			if String(rows[key]) != "":
				xml += "    <string name=\"%s\" translatable=\"false\">%s</string>\n" % [key, String(rows[key]).xml_escape()]
		xml += "</resources>\n"
		DirAccess.make_dir_recursive_absolute(abs.get_base_dir())
		var f := FileAccess.open(VALUES_XML, FileAccess.WRITE)
		if f == null:
			push_warning("cannot write " + VALUES_XML + ": Firebase Analytics would stay off")
			return
		f.store_string(xml)
		f.close()

	## The SDK reads the app id from the manifest. Release builds use the production id from the
	## git-ignored admob_ids.cfg when it exists; without it, the game shows no ads at all.
	func _get_android_manifest_application_element_contents(platform: EditorExportPlatform, debug: bool) -> String:
		var app_id := DEMO_APP_ID
		if not debug:
			var cfg := ConfigFile.new()
			if cfg.load("res://admob_ids.cfg") == OK:
				app_id = String(cfg.get_value("admob", "app_id", DEMO_APP_ID))
		var out := '<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="%s"/>\n' % app_id
		var fb := _firebase()
		for key in fb:
			out += '<meta-data android:name="purlword.firebase.%s" android:value="%s"/>\n' % [key, String(fb[key]).xml_escape(true)]
		return out
