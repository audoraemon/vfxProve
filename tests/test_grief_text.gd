extends RefCounted
## Grief Task 3: the words of grief are short enough, ask only for facts there are, say no he or she of the dead, and have
## something for every mourner. The names are nobody else's.

const FORBIDDEN := ["he", "she", "him", "her", "his", "hers", "husband", "wife", "son", "daughter", "sister", "brother",
	"mother", "father"]
const LONGEST := "PERRIN"
const TIES := [&"family", &"talk", &"work", &"home"]
const STATES := [&"calm", &"uneasy", &"known"]


static func run(t) -> void:
	_rows(t)
	_cover(t)
	_names(t)
	_true_words(t)


static func _rows(t) -> void:
	var known: Array = Array(GriefText.NEEDS) + ["line", "lines", "topic", "kin", "solo", "by"]
	var word := RegEx.create_from_string("[a-z]+")
	var long: Array = []
	var keys: Array = []
	var bad: Array = []
	for table: Array in [GriefText.CRY, GriefText.WEEP, GriefText.COMFORT, GriefText.LATER]:
		for row: Dictionary in table:
			for key: String in row:
				if not key in known:
					keys.append(key)
			for line: String in row.get("lines", [row.get("line", "")]):
				var said := GriefText.named(line, LONGEST.capitalize())
				if said.is_empty() or said.length() > 42 or said.contains("{"):
					long.append(said)
				for found: RegExMatch in word.search_all(line.to_lower()):
					if found.get_string() in FORBIDDEN:
						bad.append(line)
	t.check(long.is_empty(), "every line at most 42 letters with the name in: %s" % str(long))
	t.check(keys.is_empty(), "every key of a row is known: %s" % str(keys))
	t.check(bad.is_empty(), "no he or she, no husband or son: %s" % str(bad))


static func _fits(row: Dictionary, facts: Dictionary) -> bool:
	for need: String in GriefText.NEEDS:
		if row.has(need) and not (facts.has(need) and TalkText._met(row[need], facts[need])):
			return false
	return true


static func _cover(t) -> void:
	for tie: StringName in TIES:
		for state: StringName in STATES:
			t.check(GriefText.WEEP.any(func(row: Dictionary) -> bool: return _fits(row, {"tie": tie, "state": state})),
				"something to say for %s in a %s town" % [tie, state])
	for set_of: String in ["one", "both", "solo"]:
		var plain := 0
		for row: Dictionary in GriefText.LATER:
			var mine: bool = row.get("solo", false) if set_of == "solo" else row.get("kin", &"") == StringName(set_of)
			if mine and not row.has("state") and not row.has("tie") and not row.has("look"):
				plain += 1
		t.check(plain >= 3, "%d later rows for %s that need nothing else" % [plain, set_of])


static func _names(t) -> void:
	var seen := {}
	for name in GriefText.NAMES:
		seen[name] = true
	t.check(seen.size() >= 40 and seen.size() == GriefText.NAMES.size(), "%d names, each once" % seen.size())
	t.check(Array(GriefText.NAMES).all(func(n: String) -> bool: return n.length() <= 6), "at most 6 letters")
	var any := RegEx.create_from_string("\\b(" + "|".join(GriefText.NAMES) + ")\\b")
	var taken: Array = []
	var dirs: Array = ["res://src"]
	while not dirs.is_empty():
		var dir: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(dir):
			dirs.append(dir.path_join(sub))
		for file in DirAccess.get_files_at(dir):
			if file.ends_with(".gd") and file != "grief_text.gd":
				for found: RegExMatch in any.search_all(FileAccess.get_file_as_string(dir.path_join(file))):
					taken.append("%s in %s" % [found.get_string(), file])
	t.check(taken.is_empty(), "no name is a word anywhere else in the code: %s" % str(taken))


## The game knows no blood likeness, and not every death is quick.
static func _true_words(t) -> void:
	var said := str(GriefText.CRY) + str(GriefText.WEEP) + str(GriefText.COMFORT) + str(GriefText.LATER)
	t.check(not said.contains("eyes."), "nobody has the dead one's eyes")
	t.check(not GriefText.COMFORT.any(func(row: Dictionary) -> bool: return row.line.contains("quick")), "no comfort calls a death quick")
