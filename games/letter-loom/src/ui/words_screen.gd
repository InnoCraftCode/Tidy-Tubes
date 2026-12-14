class_name WordsScreen
extends Control
## The word book: every bonus word the player has found (words nobody planned for a board),
## alphabetical. A tap shows what the word means.

var main: Node
var scroll: ScrollContainer
var column: VBoxContainer
var families: Array[Button] = []  ## one card per word family (Collections), above the bonus words
var grid: GridContainer
var back: Button
var dialog: Dialog


func _ready() -> void:
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 12 # a drag scrolls, a tap still presses the word
	add_child(scroll)
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	for f in Collections.count():
		var card := Button.new()
		card.custom_minimum_size = Vector2(0, 92)
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		Look.soften(card)
		card.pressed.connect(_family.bind(f))
		card.draw.connect(_draw_family.bind(card, f))
		column.add_child(card)
		families.append(card)
	grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(grid)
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
	column.custom_minimum_size = Vector2(scroll.size.x - 8, 0)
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


## A family card: claims its reward when one waits, else says what is missing.
func _family(f: int) -> void:
	if dialog != null:
		return
	var coins := Game.claim_collection(f)
	var text := ""
	if coins > 0:
		Sfx.play("unlock")
		Game.buzz(25)
		text = "+%d coins! Your %s collection grows." % [coins, Collections.name_of(f).to_lower()]
	elif Collections.ready(f, Game.met_words, Game.collections_claimed):
		text = "Connect to the internet to collect your reward."
	else:
		Sfx.play("tap")
		var g := Collections.next_goal(f, Game.collections_claimed)
		text = "Every reward collected. Well done!" if g < 0 else "Win boards with %s words: %d of %d found. Reward: %d coins." % [
			Collections.name_of(f).to_lower(), Collections.found(f, Game.met_words), Collections.GOALS[g], Collections.COINS[g]]
	dialog = Dialog.open(self, Collections.name_of(f), text, [["OK", Callable(), false]])
	var opened := dialog
	dialog.tree_exited.connect(func():
		if dialog == opened:
			dialog = null)
	families[f].queue_redraw()


func _draw_family(card: Button, f: int) -> void:
	var g := Collections.next_goal(f, Game.collections_claimed)
	var n := Collections.found(f, Game.met_words)
	var goal: int = Collections.GOALS[g if g >= 0 else Collections.GOALS.size() - 1]
	var ready := Collections.ready(f, Game.met_words, Game.collections_claimed)
	card.draw_string(Look.bold(), Vector2(24, 40), Collections.name_of(f), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Look.INK)
	var right := "Complete" if g < 0 else ("Collect  +%d" % Collections.COINS[g] if ready else "%d / %d" % [n, goal])
	card.draw_string(Look.bold(), Vector2(card.size.x - 264, 40), right, HORIZONTAL_ALIGNMENT_RIGHT, 240, 24, Look.TEAL_DEEP if ready or g < 0 else Look.INK_SOFT)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(Look.WOOD_DARK, 0.15)
	track.set_corner_radius_all(8)
	var r := Rect2(24, 56, card.size.x - 48, 16)
	card.draw_style_box(track, r)
	var w := r.size.x * clampf(float(n) / goal, 0.0, 1.0)
	if w >= 16.0:
		var fill := StyleBoxFlat.new()
		fill.bg_color = Look.HONEY_DEEP if ready else Look.TEAL
		fill.set_corner_radius_all(8)
		card.draw_style_box(fill, Rect2(r.position, Vector2(w, 16)))


func _draw() -> void:
	draw_string(Look.bold(), Vector2(0, 92), "Word book", HORIZONTAL_ALIGNMENT_CENTER, size.x, 52, Look.INK)
	var n := Game.word_book.size()
	var line := "%d bonus word%s found" % [n, "" if n == 1 else "s"]
	draw_string(Look.font(), Vector2(0, 140), line, HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, Look.INK)
	var help := "Tap a word to see what it means." if n > 0 else "Make a row read a word nobody planned: it lands here, +%d coins." % Economy.BONUS_WORD_COINS
	draw_string(Look.font(), Vector2(0, 180), help, HORIZONTAL_ALIGNMENT_CENTER, size.x, 21, Look.INK_SOFT)
