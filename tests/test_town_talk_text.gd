extends RefCounted
## Town Talk's words (TalkText): which facts a row needs, and the rules every row keeps -- short plain lines that fit two
## rows of a bubble, and nothing said that the facts cannot show.

## The widest a bubble's words may be (TalkLayer.WORDS_W, spec 4.2).
const WORDS_W := 118.0
const LINE_LETTERS := 42
## The looks a power can have besides the unnatural and a noise only heard, and every word a building can be remembered by.
const LOOKS := [&"lightning", &"fire", &"storm", &"flood", &"quake", &"miasma"]
const BUILDINGS := [&"tavern", &"smithy", &"windmill", &"watermill", &"cathedral", &"bell_tower", &"house", &"market", &"dock", &"barracks",
	&"bridge", &"tower", &"farm", &"citadel"]


static func run(t) -> void:
	_fits(t)
	_fitting(t)
	_shouts(t)
	_rows(t)
	_values(t)
	_enough(t)
	_children(t)
	_quiet_rows(t)
	_reworded(t)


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
	var bare := true
	for i in TalkText.fitting(&"tonight", {}):
		for need: String in TalkText.NEEDS:
			bare = bare and not TalkText.ROWS[i].has(need)
	t.check(bare, "without facts only a row that needs none")


static func _shouts(t) -> void:
	for look: StringName in [&"fire", &"lightning", &"storm", &"flood", &"quake", &"miasma", &"collapse", &"fall", &"any"]:
		t.check(TalkText.SHOUTS.has(look), "there is a shout for %s" % look)
	var said := {}
	for roll in 12:
		said[TalkText.shout(&"fire", roll)] = true
	t.check(said.has("Fire!") and said.has("Run!") and not said.has("The water!"), "a fire's shouts: its own and anybody's")
	t.check(TalkText.shout(&"unnatural", -3) in TalkText.SHOUTS[&"any"], "a look without words shouts anybody's")
	for look: StringName in TalkText.SHOUTS:
		for line in TalkText.SHOUTS[look]:
			t.check(UiTheme.wrap(line, WORDS_W, UiTheme.TEXT_S).size() == 1, "a shout is one short row: %s" % line)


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
			t.check(key in TalkText.NEEDS or key in ["topic", "lines", "solo", "by", "child"], "a known key '%s': %s" % [key, name])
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


## A misspelled value would hide its row for good, so every need's value is one that can come true.
static func _values(t) -> void:
	var allowed := {"event": [&"cast", &"death", &"collapse"], "state": [&"calm", &"uneasy", &"known"], "light": [&"day", &"night"],
		"dead": ["none", "few", "many"], "look": LOOKS + [&"unnatural", &"noise"], "fell": BUILDINGS, "won": [true, false],
		"bell": [true, false], "known": [true, false], "ago": [1, 2, 3], "nights": [0, 1, 2], "quiet": [true, false], "role": CitizenProfile.Role.values()}
	for row: Dictionary in TalkText.ROWS:
		for need: String in allowed:
			if row.has(need):
				var values: Array = row[need] if row[need] is Array else [row[need]]
				for value: Variant in values:
					t.check(value in allowed[need], "'%s' can be %s: %s" % [need, value, row.lines[0]])
		for who: int in row.get("by", []):
			t.check(who >= 0 and who < (1 if row.get("solo", false) else 3), "a speaker the group has: %s" % row.lines[0])


## Enough words for a long night (spec 5.4): by topic, look, building, mission and trade.
static func _enough(t) -> void:
	for want: Array in [[&"daily", 55], [&"now", 48], [&"past", 48], [&"tonight", 50], [&"strange", 8], [&"coming", 8], [&"faith", 10]]:
		t.check(_count({"topic": want[0]}) >= want[1], "%d rows for %s (%d)" % [want[1], want[0], _count({"topic": want[0]})])
	for look: StringName in LOOKS:
		t.check(_count({"topic": &"now", "look": look, "state": &"calm"}) >= 2, "two calm rows for %s" % look)
		for state: StringName in [&"uneasy", &"known"]:
			t.check(_count({"topic": &"now", "look": look, "state": state}) >= 1, "a row for %s in a town that is %s" % [look, state])
		t.check(_count({"topic": &"past", "look": look}) >= 1, "a row for a past %s" % look)
	t.check(_count({"look": &"unnatural"}) >= 3 and _count({"look": &"noise"}) >= 2, "rows for the unnatural and for a noise")
	t.check(_count({"topic": &"now", "event": &"death"}) >= 5, "five rows for a death")
	for fell: StringName in BUILDINGS:
		t.check(_count({"topic": &"now", "event": &"collapse", "fell": fell}) >= 1, "a row for a fallen %s" % fell)
	for id: String in TalkText.MISSIONS:
		t.check(_count({"topic": &"tonight", "mission": id}) >= 2, "two rows for tonight's %s" % id)
		t.check(_count({"topic": &"past", "mission": id, "won": true}) >= 1 and _count({"topic": &"past", "mission": id, "won": false}) >= 1,
			"a won and a lost row for %s" % id)
	for light: StringName in [&"day", &"night"]:
		for state: StringName in [&"calm", &"known"]:
			var found := TalkText.fitting(&"tonight", {"mission": "exodus", "light": light, "state": state})
			t.check(found.size() >= 4, "a mission with no rows of its own has general ones by %s in a town that is %s (%d)" % [light, state, found.size()])
	var once := [CitizenProfile.Role.BELLKEEPER, CitizenProfile.Role.WATCHMAN, CitizenProfile.Role.MAYOR, CitizenProfile.Role.NOBLE, CitizenProfile.Role.ENGINEER]
	for role: int in CitizenProfile.Role.values():
		t.check(_count({"topic": &"daily", "role": role}) >= (1 if role in once else 2), "daily rows for trade %d" % role)
	t.check(_count({"topic": &"daily", "solo": true}) >= 8, "eight lone lines")
	for solo: bool in [true, false]:
		t.check(not TalkText.fitting(&"daily", {"solo": solo, "people": 1 if solo else 2, "role": [], "light": &"night", "state": &"calm"}).is_empty(),
			"anybody has something to say (alone: %s)" % solo)


static func _is_childs(row: Dictionary) -> bool:
	return row.get("child", false) or row.get("role", -1) is int and row.get("role", -1) == CitizenProfile.Role.CHILD


## Facts that meet every need `row` names, for a group with a child or without one.
static func _meeting(row: Dictionary, child: bool) -> Dictionary:
	var facts := {"child": child, "solo": row.get("solo", false), "people": 1 if row.get("solo", false) else (2 if child else 3)}
	for need: String in TalkText.NEEDS:
		if row.has(need):
			var one: Variant = row[need][0] if row[need] is Array else row[need]
			facts[need] = [one] if need == "role" else one
	return facts


## A child's group gets only a child's rows, and no other group gets one.
static func _children(t) -> void:
	var daily := 0
	var all := 0
	for row: Dictionary in TalkText.ROWS:
		var mine := _is_childs(row)
		all += int(mine)
		t.check(not TalkText.fits(row, _meeting(row, not mine)), "%s: not for %s" % [row.lines[0], "grown-ups" if mine else "a child's ears"])
		if mine:
			t.check(TalkText.fits(row, _meeting(row, true)) and not row.get("solo", false) and (row.get("by", [0, 1]) as Array).max() == 1,
				"a child and one grown-up can say it: %s" % row.lines[0])
			daily += int(row.topic == &"daily")
	t.check(daily >= 10 and all >= 19, "a child has at least 10 daily rows (%d of %d)" % [daily, all])
	t.check(TalkText.fits({"topic": &"daily", "child": true, "lines": []}, {"child": true})
		and not TalkText.fits({"topic": &"daily", "child": true, "lines": []}, {}), "a row marked for a child")
	for lines: Array in [["Can I stay up?", "Until when?", "Until something happens."], ["I counted all the cats.", "How many?", "One. He moves a lot."],
			["I'll be a knight one day.", "Eat your soup first."], ["I can hold my breath forever.", "Show me. Quietly."],
			["Why do you lock the door?", "So the house stays in."], ["My tooth fell out.", "Which one?", "The loud one."],
			["Tell me a story.", "You live in one."], ["Is the priest ever wrong?", "Not out loud."], ["What is a tax?", "A game. We always lose."],
			["Are we rich?", "We have each other.", "So, no."], ["Does the moon see us?", "It has better things to do."],
			["Why must I go to bed?", "Because I want to."], ["Who are you waving at?", "The one up there."],
			["Is the sky allowed to do that?", "Nobody asked it."], ["Will I see the horses?", "From the cellar, yes."],
			["When is the next flood?", "Why?", "I made a boat."]]:
		var row := _row(lines[0])
		t.check(row.get("lines") == lines and row.get("role") == CitizenProfile.Role.CHILD, "a child's row: %s" % lines[0])
	t.check(_row("Does the moon see us?").get("light") == &"night" and _row("Why must I go to bed?").get("light") == &"night"
		and _row("Who are you waving at?").get("by") == [1, 0] and _row("Is the sky allowed to do that?").get("look") == [&"lightning", &"storm"]
		and _row("Will I see the horses?").get("topic") == &"coming" and _row("When is the next flood?").get("look") == &"flood", "with their needs")


static func _row(first: String) -> Dictionary:
	for row: Dictionary in TalkText.ROWS:
		if row.lines[0] == first:
			return row
	return {}


static func _quiet_rows(t) -> void:
	for first: String in ["Quiet night.", "Quiet day.", "Nice day.", "I don't like this quiet."]:
		var row := _row(first)
		t.check(row.get("quiet") == true and not row.has("state"), "needs a quiet night: %s" % first)
	for row: Dictionary in TalkText.ROWS:
		if row.get("solo", false) and row.get("role", -1) in [CitizenProfile.Role.BAKER, CitizenProfile.Role.MERCHANT]:
			t.check(row.get("light") == &"day", "a call to buy is by day: %s" % row.lines[0])


static func _reworded(t) -> void:
	for pair: Array in [["The watchman stares at the sky.", ["Why do watchmen look up?", "It's cheaper than the tavern."]],
			["Who will command us now?", ["Who will command us next?", "The one who shouts more."]],
			["Did they light the shrines?", ["Why so many shrines?", "For the light.", "What are they afraid of?"]],
			["There are men on the wall.", ["Why put men on the wall?", "To look at us.", "From up there?"]],
			["They say the tax man is dead.", ["The tax man had bad luck.", "Good. Who do we pay now?"]]]:
		t.check(_row(pair[0]).is_empty() and _row(pair[1][0]).get("lines") == pair[1], "reworded: %s" % pair[0])
	t.check(not _row("The tax man had bad luck.").has("dead"), "and it claims no death")


static func _count(want: Dictionary) -> int:
	var n := 0
	for row: Dictionary in TalkText.ROWS:
		var same := true
		for key: String in want:
			same = same and row.has(key) and typeof(row[key]) == typeof(want[key]) and row[key] == want[key]
		n += int(same)
	return n


static func _plain(line: String) -> bool:
	for i in line.length():
		var c := line.unicode_at(i)
		if c < 32 or c > 126:
			return false
	return true
