extends SceneTree
## Lists every translation key of the game (Tr.s / Tr.f / Tr.k in res://src) into
## tools/i18n/keys.json: {"English text": "src/.../file.gd:line"}, sorted by key.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/extract_strings.gd
## With "-- --sync" it also brings every i18n/<code>.json up to date: a missing file is created,
## a missing key is added with an empty value; translations already there are kept, and keys no
## longer used are left for tests/run_tests.gd to report (a translator may still want them).

const KeyScan := preload("res://tools/i18n/key_scan.gd")
const OUT := "res://tools/i18n/keys.json"


func _init() -> void:
	var keys := KeyScan.scan()
	_write(OUT, keys)
	print("extract_strings: %d keys -> %s" % [keys.size(), OUT])
	if "--sync" in OS.get_cmdline_user_args():
		for code: String in Tr.codes():
			if code != "en":
				_sync(code, keys)
	quit()


func _sync(code: String, keys: Dictionary) -> void:
	var path := "res://i18n/%s.json" % code
	var have := {}
	if FileAccess.file_exists(path):
		var data = JSON.parse_string(FileAccess.get_file_as_string(path))
		if typeof(data) == TYPE_DICTIONARY:
			have = data
	var added := 0
	for key: String in keys:
		if not have.has(key):
			have[key] = ""
			added += 1
	_write(path, have)
	print("extract_strings: %s.json  %d keys, %d added" % [code, have.size(), added])


## UTF-8 without a BOM, two-space indents, keys sorted.
func _write(path: String, data: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "  ", true) + "\n")
	f.close()
