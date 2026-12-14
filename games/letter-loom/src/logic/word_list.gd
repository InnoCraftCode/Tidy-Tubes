class_name WordList
extends RefCounted
## The words the game knows (whitespace separated files in data/words, see NOTICE.txt there).
## Two roles: the DESIGN words levels are built from (words<N>.txt, common, hand-made) and the
## much larger set a player is ALLOWED to form (accept<N>.txt). Plain data: no Node, no drawing.

var by_length := {}              ## design words: length -> Array[String], in file order (generation order!)
var _prefixes := {}              ## see prefixes()
var _prefixes_of := -1           ## how many words `_prefixes` was built from
var known := {}                  ## every accepted WORD -> true (design words included)


static func load_default() -> WordList:
	var w := WordList.new()
	for n in [3, 4, 5]:
		w.add_file("res://data/words/words%d.txt" % n, n)
	for n in [4, 5]:
		w.add_accept_file("res://data/words/accept%d.txt" % n, n)
	return w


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


func of_length(n: int) -> Array:
	return by_length.get(n, [])


static func _split(text: String) -> Array:
	var out := []
	for line in text.split("\n", false):
		for word in line.split(" ", false):
			out.append(word)
	return out


static func _letters_only(word: String) -> bool:
	for i in word.length():
		var c := word.unicode_at(i)
		if c < 65 or c > 90:
			return false
	return true
