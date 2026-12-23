class_name Tr
extends RefCounted
## The game's languages (2026-12-23). English text is the key: Tr.s("Home") gives the text in the
## chosen language, or the English when a translation is missing. Tr.f formats after translating.
## Tr.k only marks a text kept in a constant (an array, a dictionary) so the check in
## tests/run_tests.gd finds it; translate it with Tr.s where it is shown.
## Files: res://i18n/<code>.json, {"English text": "translation"}; every key used in the sources
## must be in every file, with the same placeholders (%d, %s), or the tests fail.
## The layout stays left to right in every language (Godot's mirroring put the tool bar off screen
## on an Arabic phone, 2026-11-24); Arabic text itself is shaped and reads right to left.

const LANGS := [["en", "English"], ["fr", "Français"], ["ar", "العربية"], ["es", "Español"],
	["de", "Deutsch"], ["pt", "Português"], ["it", "Italiano"], ["hi", "हिन्दी"], ["zh", "中文"], ["ja", "日本語"]]

static var _loaded := false


static func s(text: String) -> String:
	return String(TranslationServer.translate(text))


static func f(text: String, args) -> String:
	return s(text) % args


static func k(text: String) -> String:
	return text


static func codes() -> Array:
	return LANGS.map(func(l): return l[0])


## The language name in its own language ("Français").
static func name_of(code: String) -> String:
	for l in LANGS:
		if l[0] == code:
			return l[1]
	return code


## The phone's language when the game has it, else English.
static func auto() -> String:
	var code := OS.get_locale_language()
	return code if code in codes() else "en"


## Loads every translation file once (the English needs none).
static func load_all() -> void:
	if _loaded:
		return
	_loaded = true
	for code in codes():
		if code == "en":
			continue
		var path := "res://i18n/%s.json" % code
		if not FileAccess.file_exists(path):
			continue
		var data = JSON.parse_string(FileAccess.get_file_as_string(path))
		if typeof(data) != TYPE_DICTIONARY:
			push_error("Tr: bad file " + path)
			continue
		var t := Translation.new()
		t.locale = code
		for key in data:
			if String(data[key]) != "":
				t.add_message(key, String(data[key]))
		TranslationServer.add_translation(t)


## Chooses the language: "" follows the phone.
static func use(code: String) -> void:
	load_all()
	TranslationServer.set_locale(code if code in codes() else auto())


static func current() -> String:
	var code := TranslationServer.get_locale().substr(0, 2)
	return code if code in codes() else "en"


static func rtl() -> bool:
	return current() == "ar"


## Left-aligned text sits on the right in a right-to-left language.
static func start() -> HorizontalAlignment:
	return HORIZONTAL_ALIGNMENT_RIGHT if rtl() else HORIZONTAL_ALIGNMENT_LEFT
