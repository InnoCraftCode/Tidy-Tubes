class_name WordList
extends RefCounted
## The words the game knows (whitespace separated files in data/words, see NOTICE.txt there).
## Two roles: the DESIGN words levels are built from (words<N>.txt, common, hand-made) and the
## much larger set a player is ALLOWED to form (accept<N>.txt). Plain data: no Node, no drawing.

var by_length := {}              ## design words: length -> Array[String], in file order (generation order!)
var _prefixes := {}              ## see prefixes()
var _prefixes_of := -1           ## how many words `_prefixes` was built from
var known := {}                  ## every accepted WORD -> true (design words included)
## Other scripts (2026-12-23). A word is a string with one character per tile. Arabic, Chinese and
## Japanese tiles are their own characters; a Hindi tile (an akshara, several code points) is a
## private-use character listed in tiles.txt (line i = character U+E000 + i). Arabic words are kept in
## the order the tiles stand (left to right), so a row reads right to left: shown() turns them back.
var tiles := {}                  ## tile character -> what the tile shows (Hindi)
var rtl := false                 ## words are stored reversed (Arabic)


static func load_default() -> WordList:
	return load_for("en")


## The words of a language (2026-12-23): English in data/words, the others in data/words/<code>
## (generated from Wiktionary and FrequencyWords, CC BY-SA 4.0, see the NOTICE.txt there).
## A language without its own words plays the English ones.
static func load_for(code: String) -> WordList:
	var w := WordList.new()
	var dir := folder_of(code)
	w.rtl = code == "ar" and dir != "res://data/words/"
	if FileAccess.file_exists(dir + "tiles.txt"):
		var lines := FileAccess.get_file_as_string(dir + "tiles.txt").split("\n", false)
		for i in lines.size():
			w.tiles[String.chr(0xE000 + i)] = lines[i].strip_edges()
	for n in [3, 4, 5]:
		w.add_file(dir + "words%d.txt" % n, n)
	for n in [4, 5]:
		w.add_accept_file(dir + "accept%d.txt" % n, n)
	return w


## Where the words of a language are ("res://data/words/" for English and unknown languages).
static func folder_of(code: String) -> String:
	if code != "en" and FileAccess.file_exists("res://data/words/%s/words5.txt" % code):
		return "res://data/words/%s/" % code
	return "res://data/words/"


## The language the puzzles are in for a game language (English when it has no words yet).
static func language_of(code: String) -> String:
	return "en" if folder_of(code) == "res://data/words/" else code


## Words a player may form but levels are never built from.
func add_accept_file(path: String, length: int) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Cannot open word list: %s" % path)
		return
	for raw in _split(f.get_as_text()):
		var word := String(raw).strip_edges().to_upper()
		if word.length() == length and _letters_only(word):
			known[word] = true


func add_file(path: String, length: int) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Cannot open word list: %s" % path)
		return
	add_words(_split(f.get_as_text()), length)


func add_words(words: Array, length: int) -> void:
	if not by_length.has(length):
		by_length[length] = []
	for raw in words:
		var word := String(raw).strip_edges().to_upper()
		if word.length() != length or known.has(word) or not _letters_only(word):
			continue
		known[word] = true
		by_length[length].append(word)


## Word length -> every beginning of the known words of that length, whole words included.
## A solver asks for the table of its board's width.
func prefixes() -> Dictionary:
	if _prefixes_of != known.size():
		_prefixes.clear()
		_prefixes_of = known.size()
		for w in known:
			var by: Dictionary = _prefixes.get_or_add(String(w).length(), {})
			for n in range(1, String(w).length() + 1):
				by[String(w).left(n)] = true
	return _prefixes


func has(word: String) -> bool:
	return known.has(word)


## What one tile shows.
func tile(ch: String) -> String:
	return tiles.get(ch, ch)


## A word as a player reads it (Hindi aksharas put back, Arabic in reading order).
func shown(word: String) -> String:
	var out := ""
	for i in word.length():
		out += tile(word[i])
	if rtl:
		var back := ""
		for i in range(word.length() - 1, -1, -1):
			back += tile(word[i])
		out = back
	return out


func of_length(n: int) -> Array:
	return by_length.get(n, [])


static func _split(text: String) -> Array:
	var out := []
	for line in text.split("\n", false):
		for word in line.split(" ", false):
			out.append(word)
	return out


const EXTRA_LETTERS := [196, 214, 220, 209]   ## Ä Ö Ü (German) and Ñ (Spanish) are tiles of their own


static func _letters_only(word: String) -> bool:
	for i in word.length():
		var c := word.unicode_at(i)
		if c < 128 and (c < 65 or c > 90): # Latin: A-Z only; other scripts: their own characters
			return false
		if c >= 128 and c < 0x0600 and not c in EXTRA_LETTERS: # accented Latin is written without accents
			return false
	return true
