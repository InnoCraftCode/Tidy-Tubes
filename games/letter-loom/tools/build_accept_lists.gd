extends SceneTree
## Builds data/words/accept4.txt and accept5.txt: every word the game ACCEPTS (rows light up for
## them), from the ENABLE word list (public domain, by Alan Beale and others) minus
## data/words/blocked.txt. The words levels are BUILT from stay in words<N>.txt.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/build_accept_lists.gd -- <path to enable1.txt>
## Three-letter words keep the hand-made list only: ENABLE holds 972 of them (1 in 18 random
## rows would light up with a word nobody knows), which confuses the first, teaching levels.


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		print("Usage: -- <path to enable1.txt>")
		quit(1)
		return
	var source := FileAccess.open(args[0], FileAccess.READ)
	if source == null:
		print("Cannot open ", args[0])
		quit(1)
		return
	var blocked := {}
	for w in WordList._split(FileAccess.open("res://data/words/blocked.txt", FileAccess.READ).get_as_text()):
		blocked[String(w).strip_edges().to_lower()] = true
	var lists := {4: [], 5: []}
	for line in source.get_as_text().split("\n", false):
		var word := line.strip_edges().to_lower()
		if lists.has(word.length()) and not blocked.has(word) and WordList._letters_only(word.to_upper()):
			lists[word.length()].append(word)
	for n in lists:
		var words: Array = lists[n]
		words.sort()
		var out := FileAccess.open("res://data/words/accept%d.txt" % n, FileAccess.WRITE)
		var row := PackedStringArray()
		for w in words:
			row.append(w)
			if row.size() == 16:
				out.store_line(" ".join(row))
				row.clear()
		if not row.is_empty():
			out.store_line(" ".join(row))
		out.close()
		print("accept%d.txt: %d words" % [n, words.size()])
	quit()
