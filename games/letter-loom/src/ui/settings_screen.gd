class_name SettingsScreen
extends Control
## Settings as a real page (owner, 2026-11-26: "the app must follow the latest UI/UX"): a back
## arrow and the title at the top, then grouped cards of rows (Game, Sound, Reminders, Accessibility,
## About). A setting row has an on/off switch whose knob slides; About rows open with a chevron.
## Draws and routes taps only; the settings live in Game.

const ROW_H := 88.0
## Google Play wants the policy reachable from inside the game too, not only on the store page.
const PRIVACY_URL := "https://innocraftcode.github.io/purlword/privacy-policy/"
## Line under "Difficulty", one per PuzzleGen.DIFFICULTIES entry.
const DIFFICULTY_SUB := ["Very easy: short, relaxing puzzles", "Easy: fewer moves per level",
	"Normal: the levels as designed", "Hard: more moves per level", "Expert: the most moves every time"]

var main: Node
var back: IconButton
var scroll: ScrollContainer
var list: VBoxContainer
var rows: Array = []
var dialog: Dialog
var difficulty_row: SettingRow


func _ready() -> void:
	back = IconButton.make("back", "", func(): main.show_home(), "plum")
	add_child(back)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	_section("Game")
	_group([["Difficulty", DIFFICULTY_SUB[Game.difficulty], _pick_difficulty]])
	difficulty_row = rows.back()
	_section("Sound")
	_group([["Sound effects", "Taps, slides and words", "sound_on"],
		["Music", "Calm loops in menus and levels", "music_on"],
		["Vibration", "A light buzz on taps and wins", "haptics_on"]])
	_section("Reminders")
	_group([["Daily reminder", "A gentle nudge for the daily puzzle", "reminders_on"]])
	_section("Accessibility")
	_group([["Large letters", "Bigger tiles and text in the puzzle", "large_letters"],
		["High contrast", "Stronger colours and outlines", "high_contrast"],
		["Calm animations", "Less motion on every screen", "reduce_motion"]])
	if Telemetry.ready(): # only builds that carry Firebase collect anything
		_section("Privacy")
		_group([["Usage statistics", "Anonymous play stats and crash reports", "analytics_on"]])
	_section("About")
	var about := [["Credits", "Words, definitions, fonts", _credits],
		["Privacy policy", "Opens in your browser", _privacy_policy]]
	if Game.ads.privacy_required():
		about.append(["Privacy options", "Choose how ads use your data", func(): Game.ads.show_privacy()])
	_group(about)
	var version := Label.new()
	version.text = "Purlword %s" % ProjectSettings.get_setting("application/config/version")
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	version.add_theme_color_override("font_color", Look.INK_SOFT)
	version.add_theme_font_size_override("font_size", 20)
	version.custom_minimum_size = Vector2(0, 90)
	list.add_child(version)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	back.position = Vector2(20, 38)
	back.size = Vector2(76, 76)
	back.pivot_offset = back.size / 2.0
	var w := minf(size.x - 40.0, 640.0)
	scroll.position = Vector2((size.x - w) / 2.0, 140)
	scroll.size = Vector2(w, size.y - 140)
	list.custom_minimum_size = Vector2(w, 0)


func _section(title: String) -> void:
	var l := Label.new()
	l.text = title.to_upper()
	l.add_theme_font_override("font", Look.bold())
	l.add_theme_font_size_override("font_size", 19)
	l.add_theme_color_override("font_color", Look.INK_SOFT)
	l.custom_minimum_size = Vector2(0, 56)
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 18)
	pad.add_theme_constant_override("margin_bottom", 8)
	pad.add_child(l)
	list.add_child(pad)


## A card of rows: [title, subtitle, setting name or Callable].
func _group(items: Array) -> void:
	for i in items.size():
		var it: Array = items[i]
		var row := SettingRow.new()
		row.set_meta("juice", true) # no shrinking press on a full-width row
		row.title = it[0]
		row.sub = it[1]
		if it[2] is String:
			row.setting = it[2]
			row.knob = 1.0 if Game.get(row.setting) else 0.0
			row.pressed.connect(_toggle.bind(row.setting))
		else:
			row.pressed.connect(it[2])
		row.first = i == 0
		row.last = i == items.size() - 1
		row.custom_minimum_size = Vector2(0, ROW_H)
		list.add_child(row)
		rows.append(row)


## The five difficulties, the current one in gold. It applies from the next level opened.
func _pick_difficulty() -> void:
	Sfx.play("tap")
	var options := []
	for i in PuzzleGen.DIFFICULTIES.size():
		var pick := i
		var current := i == Game.difficulty
		options.append([PuzzleGen.DIFFICULTIES[i], func(): _set_difficulty(pick), not current, "gold" if current else ""])
	dialog = Dialog.open(self, "Difficulty", "How many moves each level needs. The daily puzzle stays the same for everyone.", options)


func _set_difficulty(value: int) -> void:
	Game.difficulty = value
	Game.save()
	difficulty_row.sub = DIFFICULTY_SUB[value]
	difficulty_row.queue_redraw()


func _toggle(setting: String) -> void:
	Sfx.play("tap")
	Game.set(setting, not Game.get(setting))
	Game.save()
	if setting == "music_on":
		Music.set_enabled(Game.music_on)
	if setting == "haptics_on":
		Game.buzz(20)
	if setting == "analytics_on":
		Telemetry.apply_consent()
	if setting == "reminders_on":
		Reminders.reschedule()


## Licences that must be shown in the game (WordNet asks for its notice on every copy).
func _credits() -> void:
	Sfx.play("tap")
	var lines := [
		"Words: ENABLE word list (public domain).",
		"Definitions: WordNet 3.0, Copyright 2006 by Princeton University. All rights reserved. Provided 'as is', without warranties; full licence in the game files (data/words/WORDNET-LICENSE.txt).",
		"Fonts: Baloo 2 and Nunito, SIL Open Font License.",
		"Music, sounds and art: made for Purlword."]
	dialog = Dialog.open(self, "Credits", "\n".join(lines), [["Close", Callable(), false]])


## The address is shown when no browser can open it.
func _privacy_policy() -> void:
	Sfx.play("tap")
	if OS.shell_open(PRIVACY_URL) != OK:
		dialog = Dialog.open(self, "Privacy policy", PRIVACY_URL, [["Close", Callable(), false]])


func _draw() -> void:
	draw_string(Look.bold(), Vector2(0, 92), "Settings", HORIZONTAL_ALIGNMENT_CENTER, size.x, 52, Look.INK)


## One row of a settings card: title and subtitle on the left, a sliding switch (a setting) or a
## chevron (opens something) on the right. Rounded corners on the first and last rows of a card.
class SettingRow extends Button:
	var title := ""
	var sub := ""
	var setting := ""
	var first := false
	var last := false
	var knob := 0.0                  ## 0 = off, 1 = on, slides between

	func _init() -> void:
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())

	func _process(delta: float) -> void:
		if setting == "":
			return
		var target := 1.0 if Game.get(setting) else 0.0
		if knob != target:
			knob = target if Game.reduce_motion else move_toward(knob, target, delta * 6.0)
			queue_redraw()

	func _draw() -> void:
		var card := StyleBoxFlat.new()
		card.bg_color = Color(1, 1, 1, 0.9) if not is_pressed() else Color("#FFF3DC")
		if not Look.ART_3D:
			card.bg_color = Color("#FFFCF6") if not is_pressed() else Color("#FFF0D2")
			card.border_color = Look.CARD_INK
			card.border_width_left = 3
			card.border_width_right = 3
			card.border_width_top = 3 if first else 0
			card.border_width_bottom = 3 if last else 0
			if last:
				card.shadow_color = Color(Look.CARD_INK, 0.85)
				card.shadow_size = 1
				card.shadow_offset = Vector2(0, 5)
		var r := 22 if first else 0
		var r2 := 22 if last else 0
		card.corner_radius_top_left = r
		card.corner_radius_top_right = r
		card.corner_radius_bottom_left = r2
		card.corner_radius_bottom_right = r2
		draw_style_box(card, Rect2(Vector2.ZERO, size))
		if not last:
			draw_line(Vector2(24, size.y - 1), Vector2(size.x, size.y - 1), Color(Look.INK, 0.08), 2.0)
		draw_string(Look.bold(), Vector2(24, 40), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 140, 26, Look.INK)
		draw_string(Look.font(), Vector2(24, 68), sub, HORIZONTAL_ALIGNMENT_LEFT, size.x - 140, 19, Look.INK_SOFT)
		var c := Vector2(size.x - 62, size.y / 2.0)
		if setting == "":
			Look.icon(self, "chevron", c + Vector2(30, 0), 24.0, Color(Look.INK, 0.4))
			return
		var track := StyleBoxFlat.new()
		track.bg_color = Look.PAPER_DEEP.lerp(Look.TEAL, knob)
		track.set_corner_radius_all(20)
		if not Look.ART_3D:
			track.border_color = Look.CARD_INK
			track.set_border_width_all(3)
		var tr := Rect2(c - Vector2(34, 20), Vector2(68, 40))
		draw_style_box(track, tr)
		var kx := lerpf(tr.position.x + 20.0, tr.end.x - 20.0, knob)
		draw_circle(Vector2(kx, c.y + 2), 16.0, Color(0, 0, 0, 0.15))
		if not Look.ART_3D:
			draw_circle(Vector2(kx, c.y), 15.0, Look.CARD_INK)
			draw_circle(Vector2(kx, c.y), 12.0, Color.WHITE)
		else:
			draw_circle(Vector2(kx, c.y), 16.0, Color.WHITE)
