extends RefCounted
## Mission Talk's words (TrialScenes, WishScenes): each row is one SceneText can read, short and plain enough for two rows of a bubble, true
## by day and by night, and there is something to say for each moment of the design.

const WORDS_W := 118.0
## The wishes that only the death of the one who prays can fail: nobody is left to say it.
const NO_FAILED := ["moneylender", "watchtower", "sign", "barn", "rival_miller"]
## The moments The Trial needs words for (spec section 7), with the least number of rows out loud.
const STAGES := {&"cell": 2, &"before": 2, &"building": 2, &"preach": 2, &"crowd": 2, &"built": 2, &"judge_walks": 2, &"judge_up": 2, &"marched": 2,
	&"square": 2, &"trial": 2, &"stuck": 2, &"won": 2, &"accuser_dead": 2, &"accuser_gone": 2, &"deputy_here": 2, &"second_here": 2, &"fell": 2,
	&"raised": 1, &"wrecked": 2, &"fell_twice": 2, &"after_thrown": 2, &"crowd_back": 2, &"free": 2, &"out": 2, &"known": 2, &"hesta_dead": 1,
	&"after_trial": 2, &"end_verdict": 1, &"end_hesta": 2}
## Every mission with words: its director, its words, and the moments it needs words for with the least number of rows out loud ({} for any but
## The Trial: there each of its roles and moments is used by some row). A director that is a subclass of another mission's names its two lists
## as a fourth and fifth element (moments, roles): it cannot have TALK_MOMENTS and TALK_ROLES of its own.
const MISSIONS := [
	[preload("res://src/game/mission/trial_director.gd"), preload("res://src/game/talk/trial_scenes.gd"), STAGES],
	[preload("res://src/game/mission/starfall_director.gd"), preload("res://src/game/talk/warning_scenes.gd"), {}],
	[preload("res://src/game/mission/omens_director.gd"), preload("res://src/game/talk/omens_scenes.gd"), {}],
	[preload("res://src/game/mission/lamb_board_director.gd"), preload("res://src/game/talk/lamb_scenes.gd"), {}],
	[preload("res://src/game/mission/hide_faithful_director.gd"), preload("res://src/game/talk/faithful_scenes.gd"), {}],
	[preload("res://src/game/mission/bell_ringers_director.gd"), preload("res://src/game/talk/ringers_scenes.gd"), {}],
	[preload("res://src/game/mission/silence_witness_director.gd"), preload("res://src/game/talk/witness_scenes.gd"), {},
		SilenceWitnessDirector.WITNESS_MOMENTS, SilenceWitnessDirector.WITNESS_ROLES],
	[preload("res://src/game/mission/feud_director.gd"), preload("res://src/game/talk/feud_scenes.gd"), {}],
	[preload("res://src/game/mission/prayers_board_director.gd"), preload("res://src/game/talk/prayers_scenes.gd"), {},
		PrayersBoardDirector.PRAYERS_TALK_MOMENTS, PrayersBoardDirector.PRAYERS_TALK_ROLES],
	[preload("res://src/game/mission/miras_house_director.gd"), preload("res://src/game/talk/miras_scenes.gd"), {}],
	[preload("res://src/game/mission/informer_director.gd"), preload("res://src/game/talk/informer_scenes.gd"), {}],
	[preload("res://src/game/mission/tribute_director.gd"), preload("res://src/game/talk/tribute_scenes.gd"), {}],
	[preload("res://src/game/mission/mask_director.gd"), preload("res://src/game/talk/mask_scenes.gd"), {}],
	[preload("res://src/game/mission/harvest_board_director.gd"), preload("res://src/game/talk/harvest_scenes.gd"), {}],
	[preload("res://src/game/mission/usurper_director.gd"), preload("res://src/game/talk/usurper_scenes.gd"), {}],
	[preload("res://src/game/mission/broken_lanterns_director.gd"), preload("res://src/game/talk/lanterns_scenes.gd"), {}],
	[preload("res://src/game/mission/market_panic_director.gd"), preload("res://src/game/talk/panic_scenes.gd"), {}],
]


static func run(t) -> void:
	for mission: Array in MISSIONS:
		var moments: Array = mission[3] if mission.size() > 3 else mission[0].TALK_MOMENTS
		var roles: Array = mission[4] if mission.size() > 4 else mission[0].TALK_ROLES
		_mission(t, mission[1], mission[2], moments, roles)
		if mission[1] != TrialScenes:
			_used(t, mission[1], moments, roles)
		_last_words(t, mission[1])
		_ends(t, mission[0])
	_wishes(t)
	_lines(t)
	_days(t)
	_trial(t)
	_facts(t)


static func _mission(t, scenes, stages: Dictionary, moments: Array, roles: Array) -> void:
	for row: Dictionary in scenes.ROWS:
		var problems := SceneText.problems(row, roles, moments)
		t.check(problems.is_empty(), "%s: %s" % [row.say[0][1], problems])
		t.check(not row.has("wish"), "no wish in the mission's words: %s" % row.say[0][1])
	for when: StringName in stages:
		t.check(_count(scenes.ROWS, when) >= stages[when], "%d rows for %s (%d)" % [stages[when], when, _count(scenes.ROWS, when)])


## Nothing of a director's lists is without words.
static func _used(t, scenes, moments: Array, roles: Array) -> void:
	var seen := {}
	for row: Dictionary in scenes.ROWS:
		for line: Array in row.say:
			seen[SceneText.base(line[0])] = true
		for moment: StringName in [row.when] + row.get("needs", []):
			seen[SceneText.moment_of(moment)] = true
	for role: StringName in roles:
		t.check(seen.has(role), "words for the role %s" % role)
	for moment: StringName in moments:
		t.check(seen.has(moment), "words for the moment %s" % moment)


## Every mission's words and the wishes'.
static func _all_rows() -> Array:
	var out: Array = WishScenes.ROWS.duplicate()
	for mission: Array in MISSIONS:
		out.append_array(mission[1].ROWS)
	return out


static func _trial(t) -> void:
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
		"lamb_merciful", "unheard_omen", "sacred_mercy", "peaceful_streets", "unseen_famine", "barn", "sergeant", "heretic", "family_out", "zealot",
		"priest", "eyes_of_the_crown", "fathers_return", "poor_fortune", "merchant_plea", "corrupt_collector", "broken_authority",
		"bloodless_rebellion", "farmers_prayer", "crown_shall_starve", "rival_miller", "lamb_friend", "lamb_fearless", "answer_my_prayer",
		"hidden_faith", "divine_proof", "abandoned_soul"]
	var have: Array = ids.keys()
	have.sort()
	want.sort()
	t.check(have == want, "the thirty-eight wishes with words and no other: %s" % [have])
	for id: String in want:
		var mine := WishScenes.ROWS.filter(func(row: Dictionary) -> bool: return row.wish == id)
		t.check(_count(mine, &"open") >= 2, "%s: two ways to ask" % id)
		t.check(_count(mine, &"granted") >= 1, "%s: words for a wish granted" % id)
		t.check(id in NO_FAILED or _count(mine, &"failed") >= 1, "%s: words for a wish lost" % id)


## Short and plain, and no scene (a row's lines together) twice over all the missions and the wishes; a single line may answer in two rows.
static func _lines(t) -> void:
	var seen := {}
	for row: Dictionary in _all_rows():
		if row.get("anywhere", false):
			t.check(row.kind == &"last" and (row.say as Array).all(func(said: Array) -> bool: return said[0] == &"witness"),
				"from anywhere: a witness's last row only: %s" % row.say[0][1])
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
	for row: Dictionary in _all_rows():
		var needs: Array = row.get("needs", [])
		for said: Array in row.say:
			t.check(tonight.search(said[1]) == null or &"night" in needs, "only in the dark: %s" % said[1])
			t.check(today.search(said[1]) == null or &"day" in needs, "only by day: %s" % said[1])


## The Trial's rows that the final review found untrue at some moment.
static func _facts(t) -> void:
	for words: String in ["Nobody goes home before she is judged.", "We wait. All night, if we must.", "We wait. All day, if we must.",
			"Don't go! Justice takes time!"]:
		t.check(&"out" in _with(words).get("not", []), "not once she is out of the town: %s" % words)
	for words: String in ["It's finished!", "There. Every nail is straight.", "Done. Who pays us?"]:
		for moment: StringName in [&"judge_up", &"trial", &"stuck"]:
			t.check(moment in _with(words).get("not", []), "news only before the judge stands there (%s): %s" % [moment, words])
	t.check(&"known" in _with("Maybe something doesn't want this.").get("needs", []), "only a town that knows says it")
	t.check(not _with("Where is my crowd? We are not finished!").is_empty(), "true whether the crowd ran or died")
	# What is left of `stuck` when the girl has got away and the town knows nothing.
	var left := TrialScenes.ROWS.filter(func(row: Dictionary) -> bool:
		return row.when == &"stuck" and SceneText.fits(row, {&"stuck": true, &"out": true, &"free": true, &"night": true, &"crowd": true}))
	t.check(left.size() >= 5, "there is still enough to say (%d)" % left.size())


static func _with(words: String) -> Dictionary:
	for row: Dictionary in TrialScenes.ROWS:
		if (row.say as Array)[0][1] == words:
			return row
	return {}


## A lost night gets its last word wherever the player looks: every ending with a last row has one of a witness, sought anywhere.
static func _last_words(t, scenes) -> void:
	var ends := {}
	for row: Dictionary in scenes.ROWS:
		if row.kind == &"last" and not row.get("won", false):
			ends[row.when] = ends.get(row.when, false) or row.get("anywhere", false)
	t.check(not ends.is_empty(), "a mission with last words")
	for when: StringName in ends:
		t.check(ends[when], "%s has a last word from anywhere" % when)


## Every reason a mission's night can end with may be asked for by a row.
static func _ends(t, director) -> void:
	var def := _def(director)
	var reasons: Array = def.lose_titles.keys()
	for o: Objective in def.make_objectives.call():
		if o.reason != "":
			reasons.append(o.reason)
	for reason: String in reasons:
		t.check(StringName(reason) in SceneText.END_REASONS, "a reason the night ends with: %s" % reason)


## The def a mission's night is played with: its director's own, or, of a director with no make_def(), the book's.
static func _def(director) -> MissionDef:
	match director:
		StarfallDirector: return TierBook.board("warning")
		OmensDirector: return MissionBook.three_omens()
		LambBoardDirector: return TierBook.board("lost_lamb")
		HideFaithfulDirector: return HuntBook.def(MissionBook.HIDE_FAITHFUL)
		BellRingersDirector: return MissionBook.bell_ringers()
		SilenceWitnessDirector: return MissionBook.silence_witness()
		PrayersBoardDirector: return TierBook.board("first_prayers")
		MirasHouseDirector: return MissionBook.miras_house()
		InformerDirector: return MissionBook.informer()
		TributeDirector: return TierBook.board("tax_collector")
		HarvestBoardDirector: return TierBook.board("spoiled_harvest")
		BrokenLanternsDirector: return MissionBook.broken_lanterns()
		MarketPanicDirector: return MissionBook.market_panic()
	return director.make_def()


static func _count(rows: Array, when: StringName) -> int:
	var n := 0
	for row: Dictionary in rows:
		n += int(row.when == when and row.kind != &"quiet")
	return n
