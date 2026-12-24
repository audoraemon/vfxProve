extends RefCounted
## Town Talk's words (TalkText): which facts a row needs, and the rules every row keeps -- short plain lines that fit two
## rows of a bubble, and nothing said that the facts cannot show.

## The widest a bubble's words may be (TalkLayer.WORDS_W, spec 4.2).
const WORDS_W := 118.0
const LINE_LETTERS := 42


static func run(t) -> void:
	_fits(t)
	_fitting(t)
	_shouts(t)
	_rows(t)


static func _fits(t) -> void:
	var row := {"topic": &"past", "mission": "tax_collector", "won": true, "lines": ["a.", "b."]}
	t.check(TalkText.fits(row, {"mission": "tax_collector", "won": true}), "every need met")
	t.check(not TalkText.fits(row, {"mission": "tax_collector", "won": false}), "one need not met")
	t.check(not TalkText.fits(row, {"mission": "tax_collector"}), "a missing fact never matches")
	t.check(TalkText.fits({"topic": &"daily", "role": 12, "lines": []}, {"role": [3, 12]}), "a need found in a fact's list")
	t.check(not TalkText.fits({"topic": &"daily", "solo": true, "lines": []}, {}), "a lone line is not for a group")
	t.check(not TalkText.fits({"topic": &"daily", "by": [0, 1, 2], "lines": []}, {"people": 2}), "three speakers need three people")
	t.check(TalkText.fits({"topic": &"daily", "by": [0, 1, 2], "lines": []}, {"people": 3}), "and three are enough")
	t.check(TalkText.fits({"topic": &"daily", "solo": true, "lines": ["a."]}, {"solo": true, "people": 1}), "one alone says a lone line")
	t.check(not TalkText.fits({"topic": &"daily", "lines": ["a.", "b."]}, {"solo": true, "people": 1}), "and no group's line")
	t.check(TalkText.fits({"topic": &"past", "look": &"fire", "lines": []}, {"look": ["storm", "fire"]}), "a saved night's words match a row's")
	t.check(TalkText.fits({"topic": &"daily", "role": [3, 12], "lines": []}, {"role": 12}), "a fact found in a need's list")


static func _fitting(t) -> void:
	var facts := {"mission": "trial", "light": &"night"}
	var found := TalkText.fitting(&"tonight", facts)
	t.check(not found.is_empty(), "the trial's night has a row")
	var right := true
	for i in found:
		right = right and TalkText.ROWS[i].topic == &"tonight" and TalkText.fits(TalkText.ROWS[i], facts)
	t.check(right, "fitting() gives rows of its topic that fit")
	t.check(TalkText.fitting(&"tonight", {}).is_empty(), "no facts, no row about tonight")


static func _shouts(t) -> void:
	for look: StringName in [&"fire", &"lightning", &"storm", &"flood", &"quake", &"miasma", &"collapse", &"any"]:
		t.check(TalkText.SHOUTS.has(look), "there is a shout for %s" % look)
	var said := {}
	for roll in 12:
		said[TalkText.shout(&"fire", roll)] = true
	t.check(said.has("Fire!") and said.has("Run!") and not said.has("The water!"), "a fire's shouts: its own and anybody's")
	t.check(TalkText.shout(&"unnatural", -3) in TalkText.SHOUTS[&"any"], "a look without words shouts anybody's")
	for look: StringName in TalkText.SHOUTS:
		for line in TalkText.SHOUTS[look]:
			t.check(TalkText.shout(look, 0) != "" and UiTheme.wrap(line, WORDS_W, UiTheme.TEXT_S).size() == 1, "a shout is one short row: %s" % line)


static func _rows(t) -> void:
	var tonight := RegEx.create_from_string("(?i)\\btonight\\b")
	var today := RegEx.create_from_string("(?i)\\btoday\\b")
	var god := RegEx.create_from_string("(?i)\\bgods?\\b")
	var seen := {}
	for row: Dictionary in TalkText.ROWS:
		var lines: Array = row.get("lines", [])
		var name := " / ".join(PackedStringArray(lines))
		var topic: StringName = row.get("topic", &"")
		t.check(topic in TalkText.TOPICS, "a known topic: %s" % name)
		for key: String in row:
			t.check(key in TalkText.NEEDS or key in ["topic", "lines", "solo", "by"], "a known key '%s': %s" % [key, name])
		if row.get("solo", false):
			t.check(lines.size() == 1, "a lone line is one line: %s" % name)
		else:
			t.check(lines.size() >= 2 and lines.size() <= 4, "2 to 4 lines: %s" % name)
		if row.has("by"):
			t.check((row.by as Array).size() == lines.size(), "a speaker for each line: %s" % name)
		t.check(not seen.has(name), "no two rows say the same: %s" % name)
		seen[name] = true
		var knows: bool = row.get("known", false) or row.get("state", &"") in [&"known", &"uneasy"]
		for line: String in lines:
			t.check(line.length() >= 1 and line.length() <= LINE_LETTERS, "1 to %d letters: %s" % [LINE_LETTERS, line])
			t.check(_plain(line), "plain ASCII: %s" % line)
			t.check(line.right(1) in [".", "?", "!"], "ends like a sentence: %s" % line)
			t.check(UiTheme.wrap(line, WORDS_W, UiTheme.TEXT_S).size() <= 2, "two rows at most: %s" % line)
			if tonight.search(line) != null:
				t.check(row.get("light", &"") == &"night", "'tonight' only in the dark: %s" % name)
			if today.search(line) != null:
				t.check(row.get("light", &"") == &"day", "'today' only by day: %s" % name)
			if god.search(line) != null:
				t.check(topic in [&"strange", &"faith"] or knows, "a god is named only by those who suspect one: %s" % name)
		if row.has("mission"):
			var id: String = row.mission
			t.check(id in TalkText.MISSIONS or (id == "crusade" and topic == &"past"), "a known mission '%s': %s" % [id, name])
	t.check(TalkText.MISSIONS.size() == 17, "the seventeen missions")


static func _plain(line: String) -> bool:
	for i in line.length():
		var c := line.unicode_at(i)
		if c < 32 or c > 126:
			return false
	return true
