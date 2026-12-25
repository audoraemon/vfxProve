extends RefCounted
## Mission Talk's words (TrialScenes, WishScenes): each row is one SceneText can read, short and plain enough for two rows of a bubble, true
## by day and by night, and there is something to say for each moment of the design.

const WORDS_W := 118.0
## The wishes that only the death of the one who prays can fail: nobody is left to say it.
const NO_FAILED := ["moneylender", "watchtower", "sign"]
## The moments The Trial needs words for (spec section 7), with the least number of rows out loud.
const STAGES := {&"cell": 2, &"before": 2, &"building": 2, &"preach": 2, &"crowd": 2, &"built": 2, &"judge_walks": 2, &"judge_up": 2, &"marched": 2,
	&"square": 2, &"trial": 2, &"stuck": 2, &"won": 2, &"accuser_dead": 2, &"accuser_gone": 2, &"deputy_here": 2, &"second_here": 2, &"fell": 2,
	&"raised": 1, &"wrecked": 2, &"fell_twice": 2, &"after_thrown": 2, &"crowd_back": 2, &"free": 2, &"out": 2, &"known": 2, &"hesta_dead": 1,
	&"after_trial": 2, &"end_verdict": 1, &"end_hesta": 2}


static func run(t) -> void:
	_trial(t)
	_wishes(t)
	_lines(t)
	_days(t)


static func _trial(t) -> void:
	for row: Dictionary in TrialScenes.ROWS:
		t.check(SceneText.problems(row, TrialDirector.TALK_ROLES, TrialDirector.TALK_MOMENTS).is_empty(),
			"%s: %s" % [row.say[0][1], SceneText.problems(row, TrialDirector.TALK_ROLES, TrialDirector.TALK_MOMENTS)])
		t.check(not row.has("wish"), "no wish in the mission's words: %s" % row.say[0][1])
	for when: StringName in STAGES:
		t.check(_count(TrialScenes.ROWS, when) >= STAGES[when], "%d rows for %s (%d)" % [STAGES[when], when, _count(TrialScenes.ROWS, when)])
	for row: Dictionary in TrialScenes.ROWS:
		if row.kind == &"run":
			t.check((row.keep as Array).size() == (row.say as Array).size() and (row.say as Array)[row.keep[0]][0] == &"hesta" and row.keep[0] == row.say.size() - 1,
				"her prayer is the last line and is never given up: %s" % row.say[0][1])
	t.check(_marked(&"pity") >= 2, "somebody in the crowd pities her")


static func _marked(name: StringName) -> int:
	var n := 0
	for row: Dictionary in TrialScenes.ROWS:
		n += int(row.get("set", &"") == name)
	return n


static func _wishes(t) -> void:
	var ids := {}
	for row: Dictionary in WishScenes.ROWS:
		t.check(SceneText.problems(row, Wish.TALK_ROLES, Wish.TALK_MOMENTS).is_empty(),
			"%s: %s" % [row.say[0][1], SceneText.problems(row, Wish.TALK_ROLES, Wish.TALK_MOMENTS)])
		ids[row.get("wish", "")] = true
	ids.erase("any")
	var want := ["moneylender", "watchtower", "tax_collector", "child", "brother", "sign", "bailiff", "neighbours", "bully", "pressed", "lamb_shelter",
		"lamb_merciful", "unheard_omen", "sacred_mercy", "peaceful_streets", "unseen_famine"]
	var have: Array = ids.keys()
	have.sort()
	want.sort()
	t.check(have == want, "the sixteen wishes of The Trial and no other: %s" % [have])
	for id: String in want:
		var mine := WishScenes.ROWS.filter(func(row: Dictionary) -> bool: return row.wish == id)
		t.check(_count(mine, &"open") >= 2, "%s: two ways to ask" % id)
		t.check(_count(mine, &"granted") >= 1, "%s: words for a wish granted" % id)
		t.check(id in NO_FAILED or _count(mine, &"failed") >= 1, "%s: words for a wish lost" % id)


## Short and plain, and no line twice in one file but the answers that a day and a night form share.
static func _lines(t) -> void:
	var seen := {}
	for row: Dictionary in TrialScenes.ROWS + WishScenes.ROWS:
		var name := ""
		for said: Array in row.say:
			var line: String = said[1]
			name += line + " / "
			t.check(line.length() >= 1 and line.length() <= 42, "1 to 42 letters: %s" % line)
			t.check(line.right(1) in [".", "?", "!"], "ends like a sentence: %s" % line)
			t.check(UiTheme.wrap(line, WORDS_W, UiTheme.TEXT_S).size() <= 2, "two rows at most: %s" % line)
			for i in line.length():
				if line.unicode_at(i) < 32 or line.unicode_at(i) > 126:
					t.check(false, "plain ASCII: %s" % line)
					break
		t.check(not seen.has(name), "said once in the files: %s" % name)
		seen[name] = true


## A line that names the hour stands in a row of that hour, and each such row has its sister for the other light.
static func _days(t) -> void:
	var tonight := RegEx.create_from_string("(?i)\\b(tonight|all night|late)\\b")
	var today := RegEx.create_from_string("(?i)\\b(today|all day)\\b")
	for row: Dictionary in TrialScenes.ROWS + WishScenes.ROWS:
		var needs: Array = row.get("needs", [])
		for said: Array in row.say:
			t.check(tonight.search(said[1]) == null or &"night" in needs, "only in the dark: %s" % said[1])
			t.check(today.search(said[1]) == null or &"day" in needs, "only by day: %s" % said[1])


static func _count(rows: Array, when: StringName) -> int:
	var n := 0
	for row: Dictionary in rows:
		n += int(row.when == when and row.kind != &"quiet")
	return n
