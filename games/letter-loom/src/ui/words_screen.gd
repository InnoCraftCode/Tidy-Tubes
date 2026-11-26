class_name WordsScreen
extends Control
## The word book: every bonus word the player has found (words nobody planned for a board),
## alphabetical. A tap shows what the word means.

var main: Node
var scroll: ScrollContainer
var grid: GridContainer
var back: Button
var dialog: Dialog


func _ready() -> void:
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 12 # a drag scrolls, a tap still presses the word
	add_child(scroll)
	grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	var found: Array = Game.word_book.keys()
	found.sort()
	for w in found:
		var b := Button.new()
		b.text = w
		b.custom_minimum_size = Vector2(0, 72)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		Look.soften(b)
		b.pressed.connect(_define.bind(String(w)))
		grid.add_child(b)
	# back: a round arrow at the top left, like every app (owner, 2026-11-26)
	back = IconButton.make("back", "", func(): main.show_home(), "plum")
	add_child(back)
	resized.connect(_layout)
	_layout()
	# an anchored banner at the bottom of this quiet page (never on the map, the shop or dialogs)
	Game.ads.banner_changed.connect(_layout)
	Game.want_banner(self)
	tree_exiting.connect(func():
		Game.ads.banner_changed.disconnect(_layout)
		Game.release_banner(self))


func _layout() -> void:
	scroll.position = Vector2(28, 210)
	scroll.size = Vector2(size.x - 56, size.y - 210 - 40 - Look.banner_units(self))
	grid.custom_minimum_size = Vector2(scroll.size.x - 8, 0)
	back.position = Vector2(20, 38)
	back.size = Vector2(76, 76)
	back.pivot_offset = back.size / 2.0


func _define(word: String) -> void:
	if dialog != null:
		return
	Sfx.play("tap")
	var text := Game.definition(word)
	dialog = Dialog.open(self, word, text if text != "" else "A word from the game's dictionary (no definition yet).", [["Close", Callable(), true]])
	var opened := dialog
	dialog.tree_exited.connect(func():
		if dialog == opened:
			dialog = null)


func _draw() -> void:
	draw_string(Look.bold(), Vector2(0, 92), "Word book", HORIZONTAL_ALIGNMENT_CENTER, size.x, 52, Look.INK)
	var n := Game.word_book.size()
	var line := "%d bonus word%s found" % [n, "" if n == 1 else "s"]
	draw_string(Look.font(), Vector2(0, 140), line, HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, Look.INK)
	var help := "Tap a word to see what it means." if n > 0 else "Make a row read a word nobody planned: it lands here, +%d coins." % Economy.BONUS_WORD_COINS
	draw_string(Look.font(), Vector2(0, 180), help, HORIZONTAL_ALIGNMENT_CENTER, size.x, 21, Look.INK_SOFT)
