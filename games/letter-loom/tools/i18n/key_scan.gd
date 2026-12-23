extends RefCounted
## Finds the translation keys in the sources (shared by tools/extract_strings.gd and the i18n test
## in tests/run_tests.gd): the string literal given first to Tr.s(, Tr.f( or Tr.k(. Comments and
## other strings are skipped, so a Tr.s("...") written in a comment is not a key. Escapes are read
## as GDScript reads them (\" \' \\ \n \t \r \uXXXX).

const CALLS := ["Tr.s(", "Tr.f(", "Tr.k("]
const PLACEHOLDER := "%(?:%|[-+ 0*#]*\\d*(?:\\.\\d+)?[sdcoxXfv])"


## {key: "src/.../file.gd:line"} (first place the key is used), every .gd under root.
static func scan(root := "res://src") -> Dictionary:
	var out := {}
	for path: String in _files(root):
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for i in lines.size():
			for key: String in keys_in_line(lines[i]):
				if not out.has(key):
					out[key] = "%s:%d" % [path.trim_prefix("res://"), i + 1]
	return out


## The keys on one line of GDScript.
static func keys_in_line(line: String) -> Array[String]:
	var found: Array[String] = []
	var i := 0
	var n := line.length()
	while i < n:
		var ch := line[i]
		if ch == "#":
			break # the rest of the line is a comment
		if ch == "\"" or ch == "'":
			var lit := _literal(line, i)
			var code := line.substr(0, i).strip_edges(false, true)
			for call: String in CALLS:
				if code.ends_with(call) and lit[0] != null:
					found.append(String(lit[0]))
			i = int(lit[1])
			continue
		i += 1
	return found


## Placeholders of a text, sorted ("%d", "%s", "%%", "%.1f").
static func placeholders(text: String) -> Array[String]:
	var re := RegEx.create_from_string(PLACEHOLDER)
	var out: Array[String] = []
	for m: RegExMatch in re.search_all(text):
		out.append(m.get_string())
	out.sort()
	return out


## [value or null when the line ends inside it, index after the closing quote].
static func _literal(line: String, start: int) -> Array:
	var quote := line[start]
	var text := ""
	var i := start + 1
	while i < line.length():
		var ch := line[i]
		if ch == "\\" and i + 1 < line.length():
			var e := line[i + 1]
			match e:
				"n": text += "\n"
				"t": text += "\t"
				"r": text += "\r"
				"u":
					text += char(line.substr(i + 2, 4).hex_to_int())
					i += 4
				_: text += e # \" \' \\
			i += 2
			continue
		if ch == quote:
			return [text, i + 1]
		text += ch
		i += 1
	return [null, i]


static func _files(dir: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f: String in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub: String in d.get_directories():
		out.append_array(_files(dir.path_join(sub)))
	out.sort()
	return out
