extends SceneTree
## Builds data/words/definitions.txt ("WORD|short definition", one per line) for every word the
## game knows, from WordNet 3.0 (Princeton University, see data/words/NOTICE.txt and
## data/words/WORDNET-LICENSE.txt, which must ship with the game).
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/build_definitions.gd -- <WordNet-3.0/dict folder>
##
## For each word: the most used sense (index files list senses by frequency; the part of speech
## with the most tagged senses wins), its gloss up to the first ";" (examples dropped). Inflected
## forms (CATS, RAN, BIGGER) use WordNet's own rules and exception lists, shown as "cat: ...".

const POS := ["noun", "verb", "adj", "adv"]
const SUFFIXES := {
	"noun": [["s", ""], ["ses", "s"], ["xes", "x"], ["zes", "z"], ["ches", "ch"], ["shes", "sh"], ["men", "man"], ["ies", "y"]],
	"verb": [["s", ""], ["ies", "y"], ["es", "e"], ["es", ""], ["ed", "e"], ["ed", ""], ["ing", "e"], ["ing", ""]],
	"adj": [["er", ""], ["est", ""], ["er", "e"], ["est", "e"]],
	"adv": [],
}
const MAX_LEN := 110

var dict := ""
var index := {}          ## pos -> {lemma: [first offset, tagged senses]}
var exceptions := {}     ## pos -> {inflected: base}
var data := {}           ## pos -> FileAccess


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		print("Usage: -- <path to WordNet-3.0/dict>")
		quit(1)
		return
	dict = args[0]
	for pos in POS:
		_load_index(pos)
		_load_exceptions(pos)
		data[pos] = FileAccess.open(dict.path_join("data." + pos), FileAccess.READ)
		if data[pos] == null:
			print("Cannot open data.", pos)
			quit(1)
			return
	var words := WordList.load_default()
	var all: Array = words.known.keys()
	all.sort()
	var out := FileAccess.open("res://data/words/definitions.txt", FileAccess.WRITE)
	var found := 0
	for w in all:
		var text := define(String(w).to_lower())
		if text != "":
			out.store_line("%s|%s" % [w, text])
			found += 1
	out.close()
	print("definitions.txt: %d of %d words defined" % [found, all.size()])
	quit()


func _load_index(pos: String) -> void:
	var table := {}
	var f := FileAccess.open(dict.path_join("index." + pos), FileAccess.READ)
	while not f.eof_reached():
		var line := f.get_line()
		if line == "" or line.begins_with(" "):
			continue
		var parts := line.split(" ", false)
		# lemma pos synset_cnt p_cnt [ptr_symbol x p_cnt] sense_cnt tagsense_cnt synset_offset...
		var p_cnt := int(parts[3])
		var tagged := int(parts[5 + p_cnt])
		var first := int(parts[6 + p_cnt])
		table[parts[0]] = [first, tagged]
	index[pos] = table


func _load_exceptions(pos: String) -> void:
	var table := {}
	var f := FileAccess.open(dict.path_join(pos + ".exc"), FileAccess.READ)
	if f != null:
		while not f.eof_reached():
			var parts := f.get_line().split(" ", false)
			if parts.size() >= 2:
				table[parts[0]] = parts[1]
	exceptions[pos] = table


## The base forms WordNet would look up for `word` in `pos`, the word itself first.
func bases(word: String, pos: String) -> Array:
	var out := []
	if index[pos].has(word):
		out.append(word)
	if exceptions[pos].has(word) and index[pos].has(exceptions[pos][word]):
		out.append(exceptions[pos][word])
	for rule in SUFFIXES[pos]:
		if word.ends_with(rule[0]) and word.length() > rule[0].length() + 1:
			var base: String = word.substr(0, word.length() - rule[0].length()) + rule[1]
			if index[pos].has(base) and not out.has(base):
				out.append(base)
	return out


func define(word: String) -> String:
	var best_pos := ""
	var best_base := ""
	var best_tagged := -1
	for pos in POS:
		for base in bases(word, pos):
			var tagged: int = index[pos][base][1]
			# the word itself beats an inflection; then the most used part of speech
			var score := tagged + (100000 if base == word else 0)
			if score > best_tagged:
				best_tagged = score
				best_pos = pos
				best_base = base
	if best_pos == "":
		return ""
	var f: FileAccess = data[best_pos]
	f.seek(index[best_pos][best_base][0])
	var line := f.get_line()
	var bar := line.find("| ")
	if bar < 0:
		return ""
	var gloss := line.substr(bar + 2).split(";")[0].strip_edges()
	if gloss.begins_with("\""):
		return ""
	if gloss.length() > MAX_LEN:
		gloss = gloss.substr(0, MAX_LEN - 3).strip_edges() + "..."
	gloss = gloss.left(1).to_upper() + gloss.substr(1)
	if best_base != word:
		gloss = "%s: %s" % [best_base.replace("_", " "), gloss]
	return gloss
