extends RefCounted
## Mission Talk Task 1: the player of written scenes. A stub director and stub wishes hand it a cast the test holds, and
## the rows are the test's own.

const CM := preload("res://tests/test_clear_mind.gd")
const SEEN := Rect2(-100000, -100000, 200000, 200000)
const UNSEEN := Rect2(900000, 900000, 10, 10)


class Director extends MissionDirector:
	var stub := TalkCast.new()
	var own: Array = []
	## The places the accuser's voice may speak from, the one nearest the eye.
	var spots: Array[Vector2] = []

	func talk_cast(cast: TalkCast) -> void:
		TestCopy.copy(stub, cast)
		cast.voice_near(&"accuser", spots)

	func talk_rows() -> Array:
		return own


class Prayer extends Wish:
	var stub := TalkCast.new()

	func talk_cast(cast: TalkCast) -> void:
		TestCopy.copy(stub, cast)


class TestCopy:
	static func copy(from: TalkCast, to: TalkCast) -> void:
		for role: StringName in from.people:
			for one: Variant in from.people[role]:
				to.put(role, one)
		to.voices.merge(from.voices, true)
		to.near.merge(from.near, true)
		to.places.append_array(from.places)
		to.now.merge(from.now, true)
		to.left = from.left


static func run(t) -> void:
	_cast_and_text(t)
	_problems(t)
	_order(t)
	_gap(t)
	_once(t)
	_sets(t)
	_set_again(t)
	_unsaid_first(t)
	_silence_anew(t)
	_one_react(t)
	_needs(t)
	_speaker(t)
	_same_speaker(t)
	_far(t)
	_old(t)
	_seen(t)
	_fold(t)
	_run_fits(t)
	_run_short(t)
	_run_late(t)
	_run_spent(t)
	_was_after(t)
	_moments(t)
	_won(t)
	_wish(t)
	_any(t)
	_quiet(t)
	_bystander(t)
	_clear(t)
	_off(t)
	_last(t)
	_still(t)
	_run_speakers(t)
	_marks_off(t)
	_false_moment(t)
	_night(t)
	_named_anew(t)
	_death_reaction(t)
	_wish_waits(t)
	_crowd_marks(t)
	_one_run(t)
	_newest_first(t)
	_last_near(t)
	_last_anywhere(t)
	_ties(t)
	_danger_hush(t)
	_seldom(t)
	_within_a_look(t)
	_dies_at_once(t)
	_no_open_for_the_unable(t)
	_kept_scene_asked_again(t)
	_every_third_frame(t)
	_hidden_and_over(t)
	_answers_near(t)
	_line_before_replaced(t)
	_directors_rows(t)
	_again(t)
	_voice_near(t)
	_role_marks(t)
	_there(t)
	_voice_marks(t)
	_cost(t)


## -- the world --


## `count` calm citizens `apart` units apart in the market, everybody else indoors; a talk whose first words are due.
static func _world(count := 2, apart := 0.6) -> Dictionary:
	var made := CM._setup()
	var crowd: Crowd = made[0]
	var grid: WalkGrid = made[2]
	var at := grid.nearest_walkable(TownLayout.MARKET_SQUARE.get_center())
	var people: Array = []
	for i in crowd.citizens.size():
		var p: Person = crowd.citizens[i]
		p.inside = i >= count
		if i < count:
			_stand(p, at + Vector2(apart * i, 0.0))
			people.append(p)
	var memory := TownMemory.new().setup("warning", [], false, -1)
	memory.watch(crowd, made[1], made[3])
	var town := TownTalk.new().setup(crowd, memory, 5)
	var rules := Rules.new()
	var director := Director.new()
	rules.director = director
	rules.time_left = 300.0
	var talk := MissionTalk.new().setup(town, crowd, 5)
	talk.rows = []
	talk.keep_log = true
	talk.attach(rules)
	return {"made": made, "crowd": crowd, "town": town, "rules": rules, "director": director, "talk": talk,
		"p": people, "at": at, "cast": director.stub}


static func _stand(p: Person, at: Vector2) -> void:
	p.inside = false
	p.soldier = false
	p.mind = Person.Mind.CALM
	p._goal = Vector2.INF
	p.statuses.clear()
	p.profile.role = CitizenProfile.Role.RESIDENT
	p.ground_pos = at
	p._sync_position()


static func _end(w: Dictionary) -> void:
	w.talk.clear()
	w.talk.free()
	w.town.clear()
	w.town.free()
	w.rules.free()
	CM._done(w.made)


static func _run(w: Dictionary, seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		if w.cast.left != INF:
			w.cast.left -= 0.05
		w.talk.step(0.05)


## Past the night's first words, with nothing to say.
static func _begin(w: Dictionary) -> void:
	_run(w, MissionTalk.FIRST_WORDS + 0.1)


## Steps until `done` is true, at most `most` seconds.
static func _until(w: Dictionary, done: Callable, most := 30.0) -> bool:
	for i in roundi(most / 0.05):
		if done.call():
			return true
		_run(w, 0.05)
	return done.call()


static func _say(w: Dictionary) -> String:
	return w.talk.loud.text() if w.talk.loud != null else ""


static func _said(w: Dictionary) -> Array:
	return w.talk.log.map(func(entry: Array) -> String: return entry[3])


static func _row(kind: StringName, when: StringName, say: Array, more := {}) -> Dictionary:
	var row := {"when": when, "kind": kind, "say": say}
	row.merge(more, true)
	return row


static func _a(words: String) -> Array:
	return [&"accuser", words]


static func _h(words: String) -> Array:
	return [&"hesta", words]


static func _two(w: Dictionary) -> void:
	w.cast.put(&"accuser", w.p[0])
	w.cast.put(&"hesta", w.p[1])


## -- the text --


static func _cast_and_text(t) -> void:
	var c := TalkCast.new()
	var gone := Node.new()
	gone.free()
	c.put(&"a", null)
	c.put(&"a", gone)
	t.check(c.people.is_empty(), "null and freed take no role")
	var node := Node.new()
	c.put(&"a", node)
	c.left = 3.0
	c.now[&"x"] = true
	t.check(c.people[&"a"].size() == 1, "a person takes one")
	c.clear()
	t.check(c.people.is_empty() and c.now.is_empty() and c.left == INF, "clear() empties the cast")
	node.free()
	var row := _row(&"stage", &"preach", [_a("x"), _h("y"), [&"bystander2", "z", {"mood": &"worry", "pose": &"cower"}]],
		{"needs": [&"night"], "not": [&"deputy"]})
	t.check(SceneText.fits(row, {&"preach": true, &"night": true}), "fits when all is true")
	t.check(not SceneText.fits(row, {&"preach": true}), "not without a need")
	t.check(not SceneText.fits(row, {&"night": true}), "not without its moment")
	t.check(not SceneText.fits(row, {&"preach": true, &"night": true, &"deputy": true}), "not with what it shuns")
	t.check(SceneText.mood(row, 0) == &"anger" and SceneText.mood(row, 1) == &"sorrow" and SceneText.mood(row, 2) == &"worry",
		"moods by role, or the line's own")
	t.check(SceneText.mark(row, 0) == &"angry" and SceneText.mark(row, 1) == &"tear" and SceneText.mark(row, 2) == &"dots", "marks")
	t.check(SceneText.pose(row, 0) == PeopleArt.ANIMS.find(&"point") and SceneText.pose(row, 1) == PeopleArt.ANIMS.find(&"pray")
		and SceneText.pose(row, 2) == PeopleArt.ANIMS.find(&"cower"), "poses")
	var thanks := _row(&"react", &"granted", [[&"wisher", "Thank you."]], {"wish": "child"})
	t.check(SceneText.mark(thanks, 0) == &"thanks", "a prayer's word when granted is thanks")
	var order: Array = [_row(&"run", &"trial", []), _row(&"react", &"out", []), thanks, row, _ask("child", &"open", "c"),
		_row(&"quiet", &"cell", [])].map(func(r: Dictionary) -> int: return SceneText.urgency(r))
	t.check(order == [6, 5, 4, 3, 2, 1], "urgency: run, the mission's reaction, a wish's, its stage, a wish's, quiet: %s" % [order])


static func _problems(t) -> void:
	var roles := [&"accuser", &"hesta"]
	var moments := [&"trial", &"preach"]
	var good := _row(&"run", &"trial", [_a("x"), _h("y")], {"keep": [1, 0], "set": &"a", "needs": [&"was_preach", &"night"],
		"not": [&"end_verdict", &"after_preach"]})
	t.check(SceneText.problems(good, roles, moments).is_empty(), "a good row: %s" % [SceneText.problems(good, roles, moments)])
	var bad: Array = [
		_row(&"sing", &"preach", [_a("x")]),
		_row(&"stage", &"nothing", [_a("x")]),
		_row(&"stage", &"preach", [_a("x")], {"needs": [&"was_nothing"]}),
		_row(&"stage", &"preach", [[&"baker", "x"]]),
		_row(&"stage", &"preach", []),
		_row(&"stage", &"preach", [_a("1"), _a("2"), _a("3"), _a("4"), _a("5")]),
		_row(&"last", &"preach", [_a("1"), _a("2")]),
		_row(&"stage", &"preach", [_a("This line is far too long to fit in two rows.")]),
		_row(&"stage", &"preach", [[&"accuser", "x", {"mood": &"glee"}]]),
		_row(&"run", &"trial", [_a("x")]),
		_row(&"run", &"trial", [_a("x")], {"keep": [1]}),
		_row(&"quiet", &"preach", [_a("x")], {"set": &"a"}),
		_row(&"stage", &"preach", [_a("x")], {"nedes": []}),
		_row(&"last", &"end_verdikt", [_a("x")]),
		_row(&"last", &"after_end_nothing", [_a("x")]),
	]
	for row: Dictionary in bad:
		t.check(not SceneText.problems(row, roles, moments).is_empty(), "a bad row is found: %s" % row)


## -- the player --


static func _order(t) -> void:
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"stage", &"preach", [_a("s1"), _h("s2"), _a("s3")]), _row(&"react", &"fell", [_h("r1")])]
	_begin(w)
	w.cast.now[&"preach"] = true
	t.check(_until(w, func() -> bool: return _say(w) == "s1"), "the stage scene begins")
	t.check(w.talk.loud.speaker() == w.p[0] and w.talk.loud.before() == "", "its first speaker, no line before")
	_run(w, 0.5)
	w.cast.now[&"fell"] = true
	_run(w, 1.0)
	t.check(_say(w) == "s1", "the present line is finished")
	t.check(_until(w, func() -> bool: return _say(w) != "s1") and _say(w) == "r1", "then the reaction, not the rest: %s" % _say(w))
	_run(w, 20.0)
	t.check(_said(w) == ["s1", "r1"] and w.talk.played == 2, "and the cut scene is not taken up: %s" % [_said(w)])
	_end(w)


static func _gap(t) -> void:
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"stage", &"preach", [_a("s1")]), _row(&"stage", &"square", [_a("s2")]),
		_row(&"react", &"fell", [_h("r1")]), _row(&"react", &"raised", [_h("r2")])]
	_begin(w)
	w.talk.folded = true
	w.cast.now[&"square"] = true
	_run(w, 0.5)
	w.cast.now[&"preach"] = true  # the newer of the two, so it goes first
	_run(w, 0.5)
	w.talk.folded = false
	_until(w, func() -> bool: return _say(w) == "s1")
	_until(w, func() -> bool: return w.talk.loud == null)
	_run(w, MissionTalk.GAP - 0.3)
	t.check(w.talk.loud == null, "silence after a scene")
	_run(w, 0.5)
	t.check(_say(w) == "s2", "then the next stage scene")
	_until(w, func() -> bool: return w.talk.loud == null)
	w.cast.now[&"fell"] = true
	_run(w, 0.4)
	t.check(_say(w) == "r1", "a reaction needs no gap")
	_end(w)


static func _once(t) -> void:
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"stage", &"preach", [_a("one")]), _row(&"stage", &"preach", [_a("two")]),
		_row(&"stage", &"preach", [_a("three")])]
	_begin(w)
	w.cast.now[&"preach"] = true
	_run(w, 12.0)
	w.cast.now.erase(&"preach")
	_run(w, 2.0)
	w.cast.now[&"preach"] = true
	_run(w, 12.0)
	t.check(w.talk.played == 1 and w.talk.log.size() == 1, "one of three, once a night: %s" % [_said(w)])
	_end(w)


static func _sets(t) -> void:
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"stage", &"stuck", [_a("a1")], {"set": &"a"}), _row(&"stage", &"stuck", [_a("a2")], {"set": &"a"}),
		_row(&"stage", &"stuck", [[&"magistrate", "b1"]], {"set": &"b"}), _row(&"stage", &"stuck", [_h("b2")], {"set": &"b"}),
		_row(&"stage", &"stuck", [_h("plain")])]
	_begin(w)
	w.cast.now[&"stuck"] = true
	_run(w, 25.0)
	var said := _said(w)
	t.check(said.size() == 3, "one from each set: %s" % [said])
	t.check((said.has("a1") != said.has("a2")) and said.has("b2") and said.has("plain"),
		"among those whose speakers are there: %s" % [said])
	_end(w)


## Steps to the end of the scene now being said, or of the next one.
static func _through(w: Dictionary) -> void:
	_until(w, func() -> bool: return w.talk.loud != null, 45.0)
	_until(w, func() -> bool: return w.talk.loud == null)


static func _set_again(t) -> void:
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"stage", &"preach", [_a("one")]), _row(&"stage", &"preach", [_a("two")]),
		_row(&"react", &"fell", [_h("r1")]), _row(&"react", &"fell", [_h("r2")])]
	_begin(w)
	w.cast.now[&"preach"] = true
	_through(w)
	_run(w, MissionTalk.SET_AGAIN - 1.0)
	t.check(w.talk.loud == null and w.talk.played == 1, "a set that has spoken waits out the silence: %s" % [_said(w)])
	w.talk.screen = UNSEEN
	t.check(w.talk.calling().is_empty(), "and does not call meanwhile")
	w.talk.screen = SEEN
	_run(w, 1.5)
	t.check(w.talk.played == 2, "then it speaks again: %s" % [_said(w)])
	_run(w, MissionTalk.SET_AGAIN * 3.0)
	var said := _said(w)
	t.check(said.size() == 2 and said.has("one") and said.has("two"), "each row once a night: %s" % [said])
	w.cast.now[&"fell"] = true
	_run(w, MissionTalk.SET_AGAIN * 3.0)
	t.check(w.talk.played == 3, "a reaction's set does not speak again: %s" % [_said(w)])
	_end(w)


## A set still unsaid goes before one that would speak again, though that one is the more urgent.
static func _unsaid_first(t) -> void:
	var w := _world(3)
	_two(w)
	var wish := _prayer(w, "child", w.p[2])
	w.talk.rows = [_row(&"stage", &"preach", [_a("one")]), _row(&"stage", &"preach", [_a("two")]),
		_ask("child", &"open", "fresh")]
	_begin(w)
	w.cast.now[&"preach"] = true
	_through(w)
	w.talk.screen = UNSEEN
	_run(w, MissionTalk.SET_AGAIN + 1.0)
	wish.stub.now[&"open"] = true
	_run(w, 0.5)
	w.talk.screen = SEEN
	_run(w, 0.05)
	t.check(_say(w) == "fresh", "the unsaid set first: %s" % [_said(w)])
	_end(w)


## Words of any source start the silence anew.
static func _silence_anew(t) -> void:
	var w := _world(3)
	_two(w)
	var wish := _prayer(w, "child", w.p[2])
	w.talk.rows = [_row(&"stage", &"preach", [_a("one")]), _row(&"stage", &"preach", [_a("two")]),
		_ask("child", &"granted", "thanks", &"react")]
	_begin(w)
	w.cast.now[&"preach"] = true
	_through(w)
	_run(w, 20.0)
	wish.stub.now[&"granted"] = true
	_through(w)
	_run(w, MissionTalk.SET_AGAIN - 1.0)
	t.check(w.talk.played == 2, "another's word starts the count again: %s" % [_said(w)])
	_run(w, 1.5)
	t.check(w.talk.played == 3, "then the set speaks again: %s" % [_said(w)])
	_end(w)


static func _one_react(t) -> void:
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"react", &"fell", [_a("a1")]), _row(&"react", &"fell", [_a("a2")]),
		_row(&"react", &"fell", [[&"magistrate", "a3"]]), _row(&"react", &"fell", [_h("b1")], {"set": &"b"}),
		_row(&"react", &"raised", [_a("r1")])]
	_begin(w)
	w.cast.now[&"fell"] = true
	_run(w, 30.0)
	var said := _said(w)
	t.check(said.size() == 2 and said.has("b1") and (said.has("a1") != said.has("a2")),
		"one reaction from each set, among those whose speakers are there: %s" % [said])
	w.cast.now.erase(&"fell")
	_run(w, 1.0)
	w.cast.now[&"fell"] = true
	_run(w, 15.0)
	t.check(_said(w).size() == 2, "the others are spent with it: %s" % [_said(w)])
	_end(w)


static func _needs(t) -> void:
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"stage", &"preach", [_a("s1"), _h("s2")], {"needs": [&"square"]})]
	_begin(w)
	w.cast.now[&"preach"] = true
	w.cast.now[&"square"] = true
	_until(w, func() -> bool: return _say(w) == "s1")
	w.cast.now.erase(&"square")
	_run(w, 0.5)
	t.check(_say(w) == "s1", "the line is finished")
	_run(w, 6.0)
	t.check(w.talk.loud == null and _said(w) == ["s1"], "and the scene ends before the next: %s" % [_said(w)])
	_end(w)


static func _speaker(t) -> void:
	for how: String in ["killed", "freed", "lifted", "indoors", "burning"]:
		var w := _world()
		_two(w)
		w.talk.rows = [_row(&"stage", &"preach", [_a("s1"), _h("s2")])]
		_begin(w)
		w.cast.now[&"preach"] = true
		_until(w, func() -> bool: return _say(w) == "s1")
		var p: Person = w.p[1]
		match how:
			"killed":
				p.state = DummyEnemy.State.DEAD
			"freed":
				w.crowd.citizens.erase(p)
				p.free()
			"lifted":
				p.state = DummyEnemy.State.PULLED
			"indoors":
				p.inside = true
			"burning":
				p.statuses[&"burning"] = 3.0
		_run(w, 0.1)
		t.check(w.talk.loud == null, "%s: the scene ends in mid-line" % how)
		_run(w, 8.0)
		t.check(_said(w) == ["s1"], "%s: and says no more" % how)
		_end(w)


static func _same_speaker(t) -> void:
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"stage", &"preach", [_a("s1"), _a("s2"), _h("s3")])]
	_begin(w)
	w.cast.now[&"preach"] = true
	_until(w, func() -> bool: return _say(w) == "s2")
	t.check(w.talk.loud.speaker() == w.p[0] and w.talk.loud.before() == "" and w.talk.loud.speaker_before() == null,
		"no line before when the same one goes on")
	_until(w, func() -> bool: return _say(w) == "s3")
	t.check(w.talk.loud.before() == "s2" and w.talk.loud.speaker_before() == w.p[0] and w.talk.loud.mood_at(0) == &"anger",
		"the line before when another answers")
	_end(w)


static func _far(t) -> void:
	var w := _world(2, MissionTalk.APART + 0.5)
	_two(w)
	w.talk.rows = [_row(&"stage", &"preach", [_a("s1"), _h("s2")])]
	_begin(w)
	w.cast.now[&"preach"] = true
	_run(w, 3.0)
	t.check(w.talk.loud == null and w.talk.played == 0, "too far apart: nothing")
	_end(w)
	# A row marked "wide": those who call to each other across one thing.
	for off: float in [-0.5, 0.5]:
		w = _world(2, MissionTalk.WIDE + off)
		_two(w)
		w.talk.rows = [_row(&"stage", &"preach", [_a("s1"), _h("s2")], {"wide": true})]
		_begin(w)
		w.cast.now[&"preach"] = true
		_run(w, 12.0)
		t.check(_said(w) == (["s1", "s2"] if off < 0.0 else []), "a wide row at %.1f: %s" % [MissionTalk.WIDE + off, _said(w)])
		_end(w)
	t.check(SceneText.problems(_row(&"stage", &"preach", [_a("No."), _h("No.")], {"wide": true}), [&"accuser", &"hesta"], [&"preach"]).is_empty(), "wide is allowed on two lines")
	for bad: Dictionary in [_row(&"stage", &"preach", [_a("No.")], {"wide": true}), _row(&"stage", &"preach", [_a("No."), _h("No.")], {"wide": 1})]:
		t.check(not SceneText.problems(bad, [&"accuser", &"hesta"], [&"preach"]).is_empty(), "wide is refused here: %s" % [bad])


static func _old(t) -> void:
	for wait: float in [11.7, 12.3]:
		var w := _world()
		_two(w)
		w.talk.rows = [_row(&"react", &"fell", [_a("r1")])]
		w.talk.screen = UNSEEN
		_begin(w)
		w.cast.now[&"fell"] = true
		t.check(_until(w, func() -> bool: return not w.talk.calling().is_empty(), 1.0), "it calls")
		_run(w, wait)
		t.check(w.talk.loud == null, "off the screen it waits")
		w.talk.screen = SEEN
		_run(w, 1.0 if wait < 12.0 else 3.0)
		t.check((_said(w) == ["r1"]) == (wait < 12.0), "after %.1f s: %s" % [wait, _said(w)])
		_end(w)


static func _seen(t) -> void:
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"stage", &"preach", [_a("s1")])]
	w.talk.screen = UNSEEN
	_begin(w)
	w.cast.now[&"preach"] = true
	_run(w, 30.0)
	var calls: Array = w.talk.calling()
	t.check(w.talk.loud == null and calls.size() == 1, "a stage scene waits for its speaker (%d)" % calls.size())
	t.check(not calls.is_empty() and calls[0].who == w.p[0] and calls[0].mark == &"angry" and calls[0].mood == &"anger"
		and calls[0].voice == Vector2.INF, "with its mark: %s" % [calls])
	w.talk.screen = Rect2((w.p[0] as Person).position - Vector2(50, 50), Vector2(100, 100))
	_run(w, 0.5)
	t.check(_say(w) == "s1" and w.talk.calling().is_empty(), "and begins when he is seen")
	_end(w)
	# A voice from a place.
	w = _world()
	w.cast.voices[&"hesta"] = w.at + Vector2(1.0, 0.0)
	w.talk.rows = [_row(&"stage", &"cell", [_h("v1")])]
	w.talk.screen = UNSEEN
	_begin(w)
	w.cast.now[&"cell"] = true
	_run(w, 1.0)
	calls = w.talk.calling()
	t.check(calls.size() == 1 and calls[0].who == null and calls[0].voice == w.at + Vector2(1.0, 0.0), "a voice calls from its place")
	w.talk.screen = SEEN
	_run(w, 0.5)
	t.check(_say(w) == "v1" and w.talk.loud.speaker() == null and w.talk.loud.voice == w.at + Vector2(1.0, 0.0)
		and w.talk.loud.voice_before() == Vector2.INF, "and speaks with no body")
	w.cast.voices.clear()
	_run(w, 0.5)
	t.check(w.talk.loud == null, "a voice no longer there is silent")
	_end(w)


static func _fold(t) -> void:
	for how: String in ["folded", "unreadable"]:
		var w := _world()
		_two(w)
		w.talk.rows = [_row(&"stage", &"preach", [_a("s1"), _h("s2")])]
		_begin(w)
		w.cast.now[&"preach"] = true
		_until(w, func() -> bool: return _say(w) == "s1")
		_run(w, 1.0)
		var waited: float = w.talk.loud.waited
		w.talk.folded = how == "folded"
		w.talk.readable = how != "unreadable"
		_run(w, 5.0)
		t.check(_say(w) == "s1" and w.talk.loud.waited == waited, "%s: the scene stands still" % how)
		w.talk.folded = false
		w.talk.readable = true
		_until(w, func() -> bool: return _say(w) != "s1")
		t.check(_say(w) == "s2", "%s: and goes on" % how)
		_end(w)


static func _trial_rows(keep: Array) -> Array:
	return [_row(&"run", &"trial", [_a("l1"), _h("l2"), _a("l3"), _h("l4"), _a("l5"), _h("l6")], {"keep": keep})]


## A run scene with `left` seconds, folded between `fold_at` and `open_at` seconds left; says what was left as each line
## began and when the scene ended.
static func _trial(left: float, keep: Array, fold_at := -1.0, open_at := -1.0) -> Dictionary:
	var w := _world()
	_two(w)
	w.talk.rows = _trial_rows(keep)
	_begin(w)
	w.cast.now[&"trial"] = true
	w.cast.left = left
	var began: Array = []
	var heard := 0
	var ended := -INF
	for i in roundi((left + 3.0) / 0.05):
		if w.cast.left <= 0.0:
			w.cast.now.erase(&"trial")  # the verdict: the moment ends
		w.talk.folded = w.cast.left <= fold_at and w.cast.left > open_at
		_run(w, 0.05)
		if w.talk.log.size() > heard:
			heard = w.talk.log.size()
			began.append([w.talk.log[-1][3], w.cast.left])
		elif heard > 0 and w.talk.loud == null and ended == -INF:
			ended = w.cast.left
	var out := {"said": _said(w), "began": began, "ended": ended}
	_end(w)
	return out


static func _run_fits(t) -> void:
	var r := _trial(20.0, [5, 1, 3])
	t.check(r.said == ["l1", "l2", "l3", "l4", "l5", "l6"], "all six lines: %s" % [r.said])
	if r.began.size() == 6:
		t.check(r.began[5][1] >= TownTalk.seconds("l6"), "the last has its own seconds: %f" % r.began[5][1])
		t.check(r.ended <= 0.0 and r.ended >= -0.5, "and stands to the end: %f" % r.ended)


static func _run_short(t) -> void:
	var r := _trial(10.0, [5, 1, 3])
	t.check(r.said == ["l2", "l4", "l6"], "keep says who stays: %s" % [r.said])
	r = _trial(10.0, [0, 1, 3])
	t.check(r.said.size() == 3 and r.said[-1] == "l1", "the first of keep is said last: %s" % [r.said])


static func _run_late(t) -> void:
	var r := _trial(20.0, [5, 1, 3], 18.0, 6.0)
	t.check(r.said.size() < 6 and not r.said.is_empty() and r.said[-1] == "l6", "after the aim, the prayer last: %s" % [r.said])
	t.check(r.ended >= -0.5 and r.began[-1][1] >= TownTalk.seconds("l6") - 0.1,
		"the prayer within the time: began %f, ended %f" % [r.began[-1][1], r.ended])


static func _run_spent(t) -> void:
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"run", &"trial", [_a("first")], {"keep": [0]}), _row(&"run", &"trial", [_h("again")], {"keep": [0]})]
	_begin(w)
	for i in 3:
		w.cast.now[&"trial"] = true
		_run(w, 6.0)
		w.cast.now.erase(&"trial")
		_run(w, 1.0)
	var said := _said(w)
	said.sort()
	t.check(said == ["again", "first"], "each run row once: %s" % [_said(w)])
	# The trial's own scene cuts at once.
	w.talk.rows = [_row(&"stage", &"preach", [_a("s1"), _h("s2")]), _row(&"run", &"crowd", [_h("now")], {"keep": [0]})]
	w.cast.now[&"preach"] = true
	_until(w, func() -> bool: return _say(w) == "s1")
	w.cast.now[&"crowd"] = true
	_run(w, 0.3)
	t.check(_say(w) == "now", "a run scene cuts in mid-line: %s" % _say(w))
	_end(w)


## M-R23: one `run` row for one run, its last line standing until the moment ends.
static func _one_run(t) -> void:
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"run", &"trial", [_a("first"), _h("pray")], {"keep": [1]}),
		_row(&"run", &"trial", [_a("second"), _h("pray again")], {"keep": [1]})]
	_begin(w)
	w.cast.now[&"trial"] = true
	w.cast.left = 12.0
	_run(w, 20.0)
	var one := ["first", "pray"]
	var other := ["second", "pray again"]
	if _said(w) == other:
		other = one
		one = _said(w)
	t.check(_said(w) == one, "one run row while the trial runs: %s" % [_said(w)])
	t.check(_say(w) == one[1], "its last line stands, however few seconds are left: '%s'" % _say(w))
	w.cast.now.erase(&"trial")
	_run(w, 1.0)
	t.check(w.talk.loud == null, "and goes when the moment ends")
	w.cast.now[&"trial"] = true
	w.cast.left = 30.0
	_run(w, 20.0)
	t.check(_said(w) == one + other, "a new start takes another row: %s" % [_said(w)])
	_end(w)


## M-R24: of two ready scenes of the same urgency and source, the one whose moment began last goes first.
static func _newest_first(t) -> void:
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"stage", &"built", [_a("older")]), _row(&"stage", &"judge_walks", [_h("newer")])]
	_begin(w)
	w.talk.folded = true
	w.cast.now[&"built"] = true
	_run(w, 1.0)
	w.cast.now[&"judge_walks"] = true
	_run(w, 1.0)
	w.talk.folded = false
	_run(w, 12.0)
	t.check(_said(w) == ["newer", "older"], "the newest moment first, the older one after: %s" % [_said(w)])
	_end(w)


static func _was_after(t) -> void:
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"react", &"after_trial", [_a("after")]), _row(&"stage", &"was_trial", [_h("was")])]
	_begin(w)
	w.cast.now[&"trial"] = true
	_run(w, 12.0)
	t.check(_said(w) == ["was"], "was_x from the start, after_x not while it holds: %s" % [_said(w)])
	w.cast.now.erase(&"trial")
	_run(w, 2.0)
	t.check(_said(w) == ["was", "after"], "after_x once it ends: %s" % [_said(w)])
	_end(w)
	# M-R26: was_after_x once x has been true and has ended, and still when it begins again.
	w = _world()
	_two(w)
	var not_yet := {"keep": [0], "not": [&"was_after_trial"]}
	w.talk.rows = [_row(&"run", &"trial", [_a("first")], not_yet), _row(&"run", &"trial", [_a("never")], not_yet),
		_row(&"run", &"trial", [_a("again")], {"keep": [0], "needs": [&"was_after_trial"]})]
	_begin(w)
	w.cast.now[&"trial"] = true
	_run(w, 6.0)
	var opened := _said(w)
	t.check(opened == ["first"] or opened == ["never"], "the first start: %s" % [opened])
	w.cast.now.erase(&"trial")
	_run(w, 6.0)
	w.cast.now[&"trial"] = true
	_run(w, 6.0)
	t.check(_said(w) == opened + ["again"], "the second start has its own words: %s" % [_said(w)])
	var now: Dictionary = (w.talk._casts[0] as TalkCast).now
	t.check(now.has(&"was_after_trial") and not now.has(&"after_after_trial") and not now.has(&"was_was_trial")
		and not now.has(&"after_trial"), "was_after stays, and nothing is made of the made moments: %s" % [now.keys()])
	t.check(now.has(&"again_trial") and not now.has(&"again_after_trial") and not now.has(&"was_again_trial"),
		"again_x while x holds once more: %s" % [now.keys()])
	_end(w)


static func _moments(t) -> void:
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"react", &"half", [_a("half")]), _row(&"react", &"known", [_a("known")]),
		_row(&"react", &"danger", [_h("danger")]), _row(&"stage", &"day", [_h("day")])]
	_begin(w)
	_run(w, 6.0)
	t.check(_said(w) == ["day"], "a day night: %s" % [_said(w)])
	w.rules.time_left = 150.0
	_run(w, 6.0)
	t.check(_said(w).has("half") and not _said(w).has("known"), "half the night gone")
	w.crowd.suspicion.know("a test")
	_run(w, 6.0)
	t.check(_said(w).has("known"), "the town knows")
	w.cast.places.append(w.at)
	_run(w, 0.5)
	var far: Array[Vector2] = [w.at + Vector2(20.0, 0.0)]
	w.crowd.danger_landed.emit("ember", far, 1.0)
	_run(w, 1.0)
	t.check(not _said(w).has("danger"), "a far danger is not feared")
	var close: Array[Vector2] = [w.at + Vector2(3.0, 0.0)]
	w.crowd.danger_landed.emit("ember", close, 1.0)
	_run(w, 1.0)
	t.check(_said(w).has("danger"), "a near one is: %s" % [_said(w)])
	_end(w)


static func _won(t) -> void:
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"stage", &"preach", [_a("before")]), _row(&"stage", &"square", [_h("after")], {"won": true})]
	_begin(w)
	w.rules.main_done = true
	w.cast.now[&"preach"] = true
	w.cast.now[&"square"] = true
	_run(w, 20.0)
	t.check(_said(w) == ["after"], "after the win only what asks for it: %s" % [_said(w)])
	_end(w)


static func _prayer(w: Dictionary, id: String, who: Variant) -> Prayer:
	var wish := Prayer.new()
	wish.def = WishDef.new()
	wish.def.id = id
	wish.stub.put(&"wisher", who)
	if w.rules.descent == null:
		w.rules.descent = Descent.new()
	w.rules.descent.wishes.append(wish)
	return wish


static func _ask(id: String, when: StringName, words: String, kind := &"stage") -> Dictionary:
	return _row(kind, when, [[&"wisher", words]], {"wish": id})


static func _wish(t) -> void:
	var w := _world(4)
	_two(w)
	var one := _prayer(w, "child", w.p[2])
	var two := _prayer(w, "sign", w.p[3])
	w.talk.rows = [_row(&"stage", &"preach", [_a("s1")]), _ask("child", &"open", "c1"), _ask("sign", &"open", "g1"),
		_ask("sign", &"granted", "g2", &"react")]
	_begin(w)
	w.cast.now[&"preach"] = true
	one.stub.now[&"open"] = true
	_run(w, 0.5)
	t.check(_say(w) == "s1", "the mission first: %s" % _say(w))
	_run(w, 20.0)
	t.check(_said(w) == ["s1", "c1"], "then a wish, with its own cast and rows: %s" % [_said(w)])
	two.stub.now[&"open"] = true
	_run(w, 0.5)
	t.check(_say(w) == "g1" and w.talk.loud.speaker() == w.p[3] and w.talk.loud.source == 2, "the other wish its own")
	_run(w, 10.0)
	two.stub.now[&"granted"] = true
	w.cast.now[&"preach"] = false
	_run(w, 0.5)
	t.check(_say(w) == "g2", "a wish's reaction")
	_end(w)


static func _any(t) -> void:
	var w := _world(4)
	var one := _prayer(w, "child", w.p[2])
	var two := _prayer(w, "sign", w.p[3])
	w.talk.rows = [_ask("child", &"open", "own"), _ask("any", &"half", "any")]
	_begin(w)
	one.stub.now[&"half"] = true
	two.stub.now[&"half"] = true
	_run(w, 20.0)
	t.check(_said(w) == ["any"] and one != two, "a row for any wish goes to those with rows of their own: %s" % [_said(w)])
	t.check(w.talk.played == 1, "and not to one without")
	_end(w)


static func _quiet(t) -> void:
	var w := _world(9, 0.3)
	w.cast.put(&"accuser", w.p[0])
	w.cast.put(&"hesta", w.p[1])
	for i in range(2, 8):
		w.cast.put(&"crowd", w.p[i])
	w.talk.rows = [_row(&"quiet", &"square", [_a("qa")]), _row(&"quiet", &"square", [_h("qh")]),
		_row(&"quiet", &"square", [[&"crowd", "qc1"], [&"crowd2", "qc2"]]),
		_row(&"quiet", &"square", [[&"crowd", "qc3"]]), _row(&"stage", &"preach", [_a("s1")])]
	_begin(w)
	w.cast.now[&"square"] = true
	_run(w, 1.0)
	var marks: Array = w.talk.quiet
	var crowd := marks.filter(func(s: MissionTalk.Scene) -> bool: return s.roles[0] == &"crowd").size()
	var who := {}
	var twice := false
	for s: MissionTalk.Scene in marks:
		for p: Variant in s.people:
			twice = twice or who.has(p)
			who[p] = true
	t.check(who.has(w.p[0]) and who.has(w.p[1]), "each main person has a quiet scene")
	t.check(crowd >= 1 and crowd <= 4 and not twice, "at most four of the crowd's (%d), nobody twice" % crowd)
	var first: MissionTalk.Scene = marks.filter(func(s: MissionTalk.Scene) -> bool: return s.roles[0] == &"hesta")[0]
	t.check(first.lines.is_empty() and first.mark == &"tear" and first.mood == &"sorrow", "a mark, no words yet")
	w.talk.open(first)
	t.check(first.text() == "qh" and first.speaker() == w.p[1], "opened, it has its words")
	_run(w, 6.0)
	t.check(not w.talk.quiet.has(first), "said, it ends")
	_run(w, 2.0)
	t.check(not w.talk.quiet.any(func(s: MissionTalk.Scene) -> bool: return s.people.has(w.p[1])), "and she rests")
	w.cast.now[&"preach"] = true
	_run(w, 0.5)
	t.check(_say(w) == "s1", "a scene out loud")
	t.check(not w.talk.quiet.any(func(s: MissionTalk.Scene) -> bool: return s.people.has(w.p[0])), "none for its speaker")
	_end(w)


static func _bystander(t) -> void:
	var w := _world(3, 1.0)
	w.cast.put(&"accuser", w.p[0])
	w.talk.rows = [_row(&"stage", &"preach", [_a("s1"), [&"bystander", "s2"]])]
	var by: Person = w.p[1]
	_begin(w)
	w.cast.now[&"preach"] = true
	_until(w, func() -> bool: return _say(w) == "s1")
	t.check(not w.town._available(by) and w.town._available(w.p[2]), "the nearest is lent from Town Talk")
	_until(w, func() -> bool: return _say(w) == "s2")
	t.check(w.talk.loud.speaker() == by, "and answers")
	_until(w, func() -> bool: return w.talk.loud == null)
	t.check(w.town._lent.is_empty(), "then given back")
	_end(w)
	# A talk of the town's ends when its people are lent.
	w = _world(2, 0.4)
	for i in 60:
		w.town.step(0.05)
	t.check(w.town.talks.size() == 1, "two citizens talk")
	w.town.lend(w.p[0], &"mission")
	t.check(w.town.talks.is_empty(), "lend() ends their talk")
	for i in 600:
		w.town.step(0.05)
	t.check(not w.town.talks.any(func(s: TownTalk.Talk) -> bool: return s.people.has(w.p[0])), "and no search finds him")
	w.town.take_back(w.p[0].get_instance_id(), &"mission")
	t.check(w.town._lent.is_empty(), "take_back() gives him back")
	_end(w)
	# A role sought at a place, and nobody there.
	w = _world(2, 0.5)
	w.cast.near[&"witness"] = w.at + Vector2(30.0, 0.0)
	w.talk.rows = [_row(&"stage", &"preach", [[&"witness", "w1"]])]
	_begin(w)
	w.cast.now[&"preach"] = true
	_run(w, 2.0)
	t.check(w.talk.played == 0, "nobody near: nothing")
	w.cast.near[&"witness"] = w.at
	_run(w, 0.5)
	t.check(_say(w) == "w1", "one near says it")
	_end(w)
	# A scene of bystanders alone is sought where the cast says; one who answers is sought by the speaker, wherever that is.
	w = _world(2, 0.5)
	w.cast.near[&"bystander"] = w.at
	w.talk.rows = [_row(&"stage", &"preach", [[&"bystander", "b1"], [&"bystander2", "b2"]])]
	_begin(w)
	w.cast.now[&"preach"] = true
	_until(w, func() -> bool: return _say(w) == "b2")
	t.check(_say(w) == "b2", "two bystanders talk")
	_end(w)
	w = _world(2, 0.5)
	w.cast.put(&"accuser", w.p[0])
	w.cast.near[&"bystander"] = w.at + Vector2(30.0, 0.0)
	w.talk.rows = [_row(&"stage", &"preach", [[&"bystander", "b1"], _a("s1")])]
	_begin(w)
	w.cast.now[&"preach"] = true
	_until(w, func() -> bool: return _say(w) == "b1")
	t.check(_say(w) == "b1", "the far place keeps no answer from the speaker's side")
	_end(w)
	# A scene found is the same scene at the next look: its bystanders are measured from where they were sought.
	w = _world(2, 0.5)
	w.cast.put(&"accuser", w.p[0])
	w.cast.near[&"bystander"] = w.at + Vector2(30.0, 0.0)
	w.talk.rows = [_row(&"stage", &"preach", [[&"bystander", "b1"], _a("s1")])]
	t.check(_keeps(w), "a mixed scene stands, the cast's place far from its speaker")
	_end(w)
	w = _world(2, 4.0)
	w.cast.near[&"bystander"] = w.at - Vector2(3.0, 0.0)
	w.talk.rows = [_row(&"stage", &"preach", [[&"bystander", "b1"], [&"bystander2", "b2"]])]
	t.check(_keeps(w), "two bystanders' scene stands, the second far from the cast's place")
	_end(w)


## Whether the scene ready before the first words is still the same one some looks later.
static func _keeps(w: Dictionary) -> bool:
	w.cast.now[&"preach"] = true
	_run(w, 1.0)
	var found: Array = w.talk._ready_scenes.get(0, []).duplicate()
	_run(w, 1.0)
	var later: Array = w.talk._ready_scenes.get(0, [])
	return found.size() == 1 and later.size() == 1 and later[0] == found[0]


static func _clear(t) -> void:
	var w := _world(3, 0.5)
	_two(w)
	var rows := [_row(&"stage", &"preach", [_a("s1"), [&"bystander", "s2"]]), _row(&"quiet", &"preach", [_h("q")]),
		_row(&"stage", &"square", [_a("t1")])]
	w.talk.rows = rows
	_begin(w)
	w.cast.now[&"preach"] = true
	_until(w, func() -> bool: return _say(w) == "s1")
	w.talk.clear()
	t.check(w.talk.loud == null and w.talk.quiet.is_empty() and w.town._lent.is_empty(), "clear(): nothing left")
	_run(w, 8.0)
	t.check(_said(w) == ["s1"], "what was said stays said")
	w.talk.attach(null)
	t.check(w.talk.loud == null and w.talk.quiet.is_empty() and w.town._lent.is_empty(), "leaving: nothing left")
	_run(w, 2.0)
	w.talk.attach(w.rules)
	w.cast.now[&"square"] = true
	_run(w, 6.0)
	t.check(_said(w) == ["s1", "t1"], "a second attach() starts fresh, within the same night: %s" % [_said(w)])
	w.talk.setup(w.town, w.crowd, 5)
	w.talk.attach(w.rules)
	w.cast.now.erase(&"square")
	_run(w, 8.0)
	t.check(_said(w) == ["s1", "s2"], "a new night says it again: %s" % [_said(w)])
	_end(w)


## Who is named follows the cast as it was last read.
static func _named_anew(t) -> void:
	var w := _world(3, 0.5)
	var a: int = (w.p[0] as Person).get_instance_id()
	var b: int = (w.p[1] as Person).get_instance_id()
	w.cast.put(&"hesta", w.p[0])
	_run(w, 1.0)
	t.check(w.talk.is_named(a) and not w.talk.is_named(b), "read: the one in the role is named")
	w.cast.people.clear()
	w.cast.put(&"hesta", w.p[1])
	_run(w, 1.0)
	t.check(w.talk.is_named(b) and not w.talk.is_named(a), "read again: the new one, the old no longer")
	w.talk.clear()
	t.check(not w.talk.is_named(b), "cleared: nobody")
	_end(w)


static func _off(t) -> void:
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"stage", &"preach", [_a("s1")]), _row(&"quiet", &"preach", [_h("q")]),
		_row(&"stage", &"square", [_a("t1")])]
	_begin(w)
	w.cast.now[&"preach"] = true
	_until(w, func() -> bool: return _say(w) == "s1")
	Settings.live_talk = false
	_run(w, 0.05)
	t.check(w.talk.loud == null and w.talk.quiet.is_empty() and w.town._lent.is_empty(), "off: cleared at once")
	w.cast.now[&"square"] = true
	_run(w, 10.0)
	t.check(_said(w) == ["s1"], "and silent")
	Settings.live_talk = true
	_run(w, 2.0)
	t.check(_said(w) == ["s1", "t1"], "on again: goes on: %s" % [_said(w)])
	_end(w)


static func _last(t) -> void:
	var w := _world(3, 0.6)
	_two(w)
	var wish := _prayer(w, "child", w.p[2])
	wish.stub.now[&"granted"] = true
	w.talk.rows = [_ask("child", &"granted", "thanks", &"last"),
		_row(&"last", &"end_verdict", [[&"magistrate", "Nobody."]]),
		_row(&"last", &"end_verdict", [_a("Guilty.")]), _row(&"last", &"end_dawn", [_h("Dawn.")]), _row(&"stage", &"preach", [_h("s1"), _a("s2")])]
	_begin(w)
	w.cast.now[&"preach"] = true
	_until(w, func() -> bool: return _say(w) == "s1")
	w.talk.finish("verdict", false)
	t.check(_say(w) == "Guilty.", "the first fitting row with a speaker: %s" % _say(w))
	_run(w, 20.0)
	t.check(_say(w) == "Guilty." and w.talk.quiet.is_empty(), "it stands, alone")
	w.talk.screen = UNSEEN
	w.talk.finish("verdict", false)
	t.check(w.talk.loud == null and w.town._lent.is_empty(), "nobody seen: nothing")
	w.talk.screen = SEEN
	w.talk.finish("ascended", true)
	t.check(_say(w) == "thanks", "a won night takes a granted wish's thanks: %s" % _say(w))
	w.talk.finish("dawn", false)
	t.check(_say(w) == "Dawn.", "dawn is a lost night with its own line: %s" % _say(w))
	w.talk.finish("escape", false)
	t.check(w.talk.loud == null, "a lost night without a line is silent")
	_end(w)


## M-R29: after a fall nobody near is calm, so a `last` row's witness is any living adult within 8 who can open his
## mouth; every other row keeps the old rule.
static func _last_near(t) -> void:
	var w := _world(5, 1.0)
	var spot: Vector2 = w.at
	var child: Person = w.p[0]
	var soldier: Person = w.p[1]
	var fleeing: Person = w.p[2]
	var sleeper: Person = w.p[3]
	var far: Person = w.p[4]
	for guard: Person in (w.crowd as Crowd).soldiers:
		guard.inside = true  # the town's own watch is out of this
	child.profile.role = CitizenProfile.Role.CHILD
	child.ground_pos = spot + Vector2(1.0, 0.0)
	soldier.soldier = true
	soldier.ground_pos = spot + Vector2(6.0, 0.0)
	fleeing.mind = Person.Mind.FLEE
	fleeing.ground_pos = spot + Vector2(0.0, 7.0)
	sleeper.sleep(600.0)
	sleeper.ground_pos = spot + Vector2(0.0, 2.0)
	far.ground_pos = spot + Vector2(-8.5, 0.0)
	w.cast.near[&"witness"] = spot
	w.talk.rows = [_row(&"last", &"end_hesta", [[&"witness", "She was still in there."]])]
	_begin(w)
	w.talk.finish("hesta", false)
	t.check(w.talk.loud != null and w.talk.loud.speaker() == soldier, "a soldier 6 units off says the last line")
	_run(w, 3.0)
	t.check(_say(w) == "She was still in there.", "and it stands")
	soldier.inside = true
	w.talk.finish("hesta", false)
	t.check(w.talk.loud != null and w.talk.loud.speaker() == fleeing, "a fleeing citizen 7 off, when he is gone")
	_run(w, 3.0)
	t.check(_say(w) == "She was still in there.", "it stands though he runs")
	fleeing.inside = true
	w.talk.finish("hesta", false)
	t.check(w.talk.loud == null, "a child, a sleeper and one 8.5 off: nothing (%s)" % _say(w))
	_end(w)
	# Every other row: calm, within 5, no soldier.
	w = _world(3, 1.0)
	var by: Person = w.p[1]
	var other: Person = w.p[2]
	w.cast.put(&"accuser", w.p[0])
	w.talk.rows = [_row(&"react", &"fell", [_a("s1"), [&"bystander", "s2"]])]
	by.soldier = true
	other.mind = Person.Mind.FLEE
	_begin(w)
	w.cast.now[&"fell"] = true
	_run(w, 3.0)
	t.check(w.talk.played == 0, "no soldier and nobody fleeing for a row in play")
	by.soldier = false
	by.ground_pos = w.at + Vector2(6.0, 0.0)
	_run(w, 3.0)
	t.check(w.talk.played == 0, "nor anybody 6 off")
	_end(w)


## A last row marked "anywhere": when none is found at its place and on the screen, it is sought where the player looks.
static func _last_anywhere(t) -> void:
	var w := _world(3, 0.6)
	for guard: Person in (w.crowd as Crowd).soldiers:
		guard.inside = true
	var looked: Vector2 = w.at
	var place: Vector2 = looked + Vector2(20.0, -20.0)
	var here: Person = w.p[0]
	var there: Person = w.p[1]
	(w.p[2] as Person).inside = true
	there.inside = true
	var narrow := Rect2(Iso.ground_to_screen(looked) - Vector2(100, 60), Vector2(200, 120))
	w.cast.near[&"witness"] = place
	var marked := _row(&"last", &"end_hesta", [[&"witness", "From any street."]], {"anywhere": true})
	var bound := _row(&"last", &"end_hesta", [[&"witness", "In that house."]])
	w.talk.rows = [bound, marked]
	_begin(w)
	w.talk.screen = narrow
	w.talk.finish("hesta", false)
	t.check(_say(w) == "From any street." and w.talk.loud.speaker() == here, "nobody at the place: the marked row, where the player looks (%s)" % _say(w))
	# Somebody at the place, and on the screen, goes first.
	_stand(there, looked + Vector2(3.0, -3.0))
	w.cast.near[&"witness"] = there.ground_pos
	w.talk.screen = SEEN
	w.talk.finish("hesta", false)
	t.check(w.talk.loud != null and w.talk.loud.speaker() == there, "at its place a row goes first")
	w.cast.near[&"witness"] = place
	there.inside = true
	w.talk.rows = [bound]
	w.talk.screen = narrow
	w.talk.finish("hesta", false)
	t.check(w.talk.loud == null, "an unmarked row stays silent (%s)" % _say(w))
	# A won night: a wish's row at its place goes before the mission's from anywhere.
	var wish := _prayer(w, "child", here)
	wish.stub.now[&"granted"] = true
	w.talk.rows = [_row(&"last", &"end_hesta", [[&"witness", "From any street."]], {"anywhere": true, "won": true}), _ask("child", &"granted", "thanks", &"last")]
	w.talk.screen = narrow
	w.talk.finish("hesta", true)
	t.check(_say(w) == "thanks", "a wished night's own rows are untouched (%s)" % _say(w))
	for bad: Dictionary in [_row(&"stage", &"preach", [[&"witness", "No."]], {"anywhere": true}),
			_row(&"last", &"end_hesta", [_a("No.")], {"anywhere": true}), _row(&"last", &"end_hesta", [[&"witness", "No."]], {"anywhere": 1})]:
		t.check(not SceneText.problems(bad, [&"accuser", &"witness"], [&"preach"]).is_empty(), "anywhere is true or false, on a witness's last row: %s" % bad)
	t.check(SceneText.problems(marked, [&"witness"], []).is_empty(), "a marked row is in order")
	_end(w)


## Of equal scenes (urgency, source and the clock their moment began) the talk's own generator draws the one that opens.
static func _ties(t) -> void:
	var w := _world()
	_two(w)
	var rows := [_row(&"stage", &"preach", [_a("a")], {"set": &"a"}), _row(&"stage", &"preach", [_a("b")], {"set": &"b"}),
		_row(&"stage", &"preach", [_a("c")], {"set": &"c"})]
	var before: Array = [(w.crowd as Crowd)._rng.state, (w.p[0] as Person).rng.state, (w.p[1] as Person).rng.state]
	var opened := {}
	for night in 40:
		w.talk.setup(w.town, w.crowd, night)
		w.talk.rows = rows
		w.talk.keep_log = true
		w.talk.attach(w.rules)
		w.cast.now[&"preach"] = true
		_until(w, func() -> bool: return w.talk.loud != null)
		opened[_say(w)] = true
	t.check(opened.size() == 3, "each of three equal sets opens some night (%s)" % [opened.keys()])
	t.check(before == [(w.crowd as Crowd)._rng.state, (w.p[0] as Person).rng.state, (w.p[1] as Person).rng.state], "and draws no number of the game's")
	_end(w)


## A blow lands on `at`, which `cast` holds as a place of its own.
static func _blow(w: Dictionary, at: Vector2) -> void:
	(w.crowd as Crowd).danger_landed.emit("heaven", [at] as Array[Vector2], 2.0)


## M-R31: while a source's `danger` holds, its `stage` and `quiet` rows of two or more speakers wait.
static func _danger_hush(t) -> void:
	# A scene that is ready waits; a lone voice and a reaction go on.
	var w := _world()
	_two(w)
	w.cast.places.append(w.at)
	w.talk.rows = [_row(&"stage", &"built", [_a("two1"), _h("two2")]), _row(&"stage", &"preach", [_a("lone")]),
		_row(&"react", &"fell", [_a("r1"), _h("r2")])]
	_begin(w)
	_blow(w, w.at)
	for moment: StringName in [&"built", &"preach", &"fell"]:
		w.cast.now[moment] = true
	_run(w, MissionTalk.DANGER_SECONDS - 0.3)
	t.check(_said(w) == ["r1", "r2", "lone"], "in danger: the reaction and the lone voice, not the two: %s" % [_said(w)])
	_run(w, 10.0)
	t.check(_said(w) == ["r1", "r2", "lone", "two1", "two2"], "the two after it: %s" % [_said(w)])
	_end(w)
	# One out loud ends after its present line.
	w = _world()
	_two(w)
	w.cast.places.append(w.at)
	w.talk.rows = [_row(&"stage", &"preach", [_a("s1"), _h("s2")])]
	_begin(w)
	w.cast.now[&"preach"] = true
	_until(w, func() -> bool: return _say(w) == "s1")
	_blow(w, w.at)
	_run(w, 0.5)
	t.check(_say(w) == "s1", "the present line stands: '%s'" % _say(w))
	_run(w, 20.0)
	t.check(_said(w) == ["s1"] and w.talk.loud == null, "and the next is not said: %s" % [_said(w)])
	_end(w)
	# A quiet scene of two goes, and may come back.
	w = _world(3, 0.6)
	w.cast.put(&"crowd", w.p[0])
	w.cast.put(&"crowd", w.p[1])
	w.cast.places.append(w.at)
	w.talk.rows = [_row(&"quiet", &"square", [[&"crowd", "q1"], [&"crowd2", "q2"]])]
	_begin(w)
	w.cast.now[&"square"] = true
	_run(w, 2.0)
	t.check(w.talk.quiet.size() == 1, "a quiet scene of two")
	_blow(w, w.at)
	_run(w, 1.0)
	t.check(w.talk.quiet.is_empty() and w.town._lent.is_empty(), "goes when danger begins")
	_run(w, 9.0)
	t.check(w.talk.quiet.is_empty(), "stays away while it holds")
	_run(w, 4.0)
	t.check(w.talk.quiet.size() == 1, "and comes back after")
	_end(w)
	# A row that asks for danger is said in it.
	w = _world()
	_two(w)
	w.cast.places.append(w.at)
	w.talk.rows = [_row(&"stage", &"preach", [_a("d1"), _h("d2")], {"needs": [&"danger"]})]
	_begin(w)
	_blow(w, w.at)
	w.cast.now[&"preach"] = true
	_run(w, 8.0)
	t.check(_said(w) == ["d1", "d2"], "a row that needs danger: %s" % [_said(w)])
	_end(w)
	# A wish's danger is its own.
	w = _world(5, 0.6)
	_two(w)
	var wish := _prayer(w, "child", w.p[2])
	wish.stub.places.append(w.p[2].ground_pos + Vector2(0.0, 40.0))
	w.talk.rows = [_row(&"stage", &"preach", [_a("m1"), _h("m2")]),
		_row(&"stage", &"open", [[&"wisher", "w1"], [&"bystander", "w2"]], {"wish": "child"})]
	_begin(w)
	_blow(w, wish.stub.places[0])
	wish.stub.now[&"open"] = true
	w.cast.now[&"preach"] = true
	_run(w, MissionTalk.DANGER_SECONDS - 0.5)
	t.check(_said(w) == ["m1", "m2"], "the mission goes on, the wish waits: %s" % [_said(w)])
	_run(w, 10.0)
	t.check(_said(w) == ["m1", "m2", "w1", "w2"], "and speaks after: %s" % [_said(w)])
	_end(w)


static func _still(t) -> void:
	var with_talk := _checksum(true)
	var without := _checksum(false)
	t.check(with_talk[0] == without[0], "a minute of Mission Talk moves nobody and draws no number of theirs")
	t.check(with_talk[1] > 0, "and there was talk (%d)" % with_talk[1])


static func _checksum(talking: bool) -> Array:
	var w := _world(20, 0.3)
	_two(w)
	w.cast.put(&"crowd", w.p[2])
	w.talk.rows = [_row(&"stage", &"preach", [_a("s1"), _h("s2"), [&"bystander", "s3"]]),
		_row(&"quiet", &"preach", [[&"crowd", "q"]])]
	var said := 0
	if talking:
		w.cast.now[&"preach"] = true
		_run(w, 60.0)
		said = w.talk.log.size()
	var sum: Array = [w.crowd._rng.state]
	for p: Person in w.p:
		sum.append([p.ground_pos, p.mind, p._goal, p.rng.state])
	_end(w)
	return [sum, said]


## A run scene of Hesta and two of the crowd: `gone` are killed before it begins, `dies` once `after` has been said.
static func _speakers(gone: Array, dies: Array, after := "", say := []) -> Dictionary:
	var w := _world(3, 0.6)
	w.cast.put(&"hesta", w.p[0])
	w.cast.put(&"crowd", w.p[1])
	w.cast.put(&"crowd", w.p[2])
	var lines: Array = say if not say.is_empty() else [_h("l1"), [&"crowd", "l2"], _h("l3")]
	w.talk.rows = [_row(&"run", &"trial", lines, {"keep": [2, 1, 0]})]
	_begin(w)
	for i: int in gone:
		(w.p[i] as Person).state = DummyEnemy.State.DEAD
	w.cast.now[&"trial"] = true
	w.cast.left = 12.0
	var second: Variant = null
	for i in 300:
		_run(w, 0.05)
		if _say(w) == after:
			for k: int in dies:
				(w.p[k] as Person).state = DummyEnemy.State.DEAD
		if _say(w) == "l2" and second == null:
			second = w.talk.loud.speaker()
	var out := {"said": _said(w), "second": second, "p": w.p.duplicate()}
	_end(w)
	return out


static func _run_speakers(t) -> void:
	var r := _speakers([], [1], "l1")
	t.check(r.said == ["l1", "l2", "l3"] and r.second == r.p[2], "another of the crowd takes the line: %s" % [r.said])
	r = _speakers([], [1, 2], "l1")
	t.check(r.said == ["l1", "l3"], "no crowd left: the line is given up, the prayer comes: %s" % [r.said])
	r = _speakers([1, 2], [])
	t.check(r.said == ["l1", "l3"], "and so from the start: %s" % [r.said])
	r = _speakers([], [1, 2], "l2")
	t.check(r.said == ["l1", "l2", "l3"], "a death in mid-line: the prayer comes: %s" % [r.said])
	r = _speakers([], [], "", [[&"accuser", "l1"], [&"crowd", "l2"], _h("l3")])
	t.check(r.said == ["l2", "l3"], "the first speaker missing: it begins with the next line: %s" % [r.said])
	r = _speakers([], [0], "l1")
	t.check(r.said == ["l1"], "Hesta gone: the scene ends: %s" % [r.said])
	r = _speakers([0], [])
	t.check(r.said == [], "and without her none begins: %s" % [r.said])


static func _marks_off(t) -> void:
	for how: String in ["off", "rules freed"]:
		var w := _world()
		_two(w)
		w.talk.rows = [_row(&"stage", &"preach", [_a("s1")])]
		w.talk.screen = UNSEEN
		_begin(w)
		w.cast.now[&"preach"] = true
		_run(w, 1.0)
		t.check(w.talk.calling().size() == 1, "%s: it calls first" % how)
		if how == "off":
			Settings.live_talk = false
		else:
			w.rules.free()
		_run(w, 0.05)
		t.check(w.talk.calling().is_empty(), "%s: no mark is left" % how)
		Settings.live_talk = true
		if how != "off":
			w.rules = Rules.new()
		_end(w)


static func _false_moment(t) -> void:
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"stage", &"was_trial", [_a("was")]), _row(&"stage", &"after_trial", [_h("after")])]
	_begin(w)
	w.cast.now[&"trial"] = false
	_run(w, 8.0)
	t.check(_said(w).is_empty(), "a moment written false was never true: %s" % [_said(w)])
	_end(w)


static func _night(t) -> void:
	var w := _world()
	_two(w)
	w.town._memory._night = true
	w.talk.attach(w.rules)
	w.talk.rows = [_row(&"stage", &"night", [_a("night")]), _row(&"stage", &"day", [_h("day")])]
	_begin(w)
	_run(w, 10.0)
	t.check(_said(w) == ["night"], "a night: %s" % [_said(w)])
	_end(w)


static func _death_reaction(t) -> void:
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"stage", &"preach", [_a("s1"), _h("s2")]), _row(&"react", &"accuser_dead", [_h("he is dead")])]
	_begin(w)
	w.cast.now[&"preach"] = true
	_until(w, func() -> bool: return _say(w) == "s1")
	_run(w, 0.5)
	(w.p[0] as Person).state = DummyEnemy.State.DEAD
	w.cast.now[&"accuser_dead"] = true
	_run(w, 0.5)
	t.check(_say(w) == "he is dead" and _said(w) == ["s1", "he is dead"], "the reaction follows at once: %s" % [_said(w)])
	_end(w)


static func _wish_waits(t) -> void:
	var w := _world(4)
	_two(w)
	var wish := _prayer(w, "child", w.p[2])
	w.talk.rows = [_row(&"stage", &"preach", [_a("s1")]), _row(&"stage", &"square", [_a("s2")]),
		_ask("child", &"open", "w1")]
	_begin(w)
	w.cast.now[&"preach"] = true
	_until(w, func() -> bool: return _say(w) == "s1")
	_until(w, func() -> bool: return w.talk.loud == null)
	w.cast.now[&"square"] = true
	wish.stub.now[&"open"] = true
	_run(w, MissionTalk.GAP - 0.5)
	t.check(w.talk.loud == null, "a wish's stage waits while the mission's scene is held by the gap: %s" % _say(w))
	_run(w, 0.8)
	t.check(_say(w) == "s2", "the mission's comes first: %s" % _say(w))
	_run(w, 8.0)
	t.check(_said(w) == ["s1", "s2", "w1"], "then the wish's: %s" % [_said(w)])
	_end(w)
	# M-R28: a wish's `react` goes before the mission's `stage`, and after the mission's `react`.
	for case: Array in [[&"stage", &"preach", ["w1", "m1"], "a wish's reaction before the mission's stage"],
			[&"react", &"fell", ["m1", "w1"], "the mission's reaction before a wish's"]]:
		w = _world(4)
		_two(w)
		wish = _prayer(w, "child", w.p[2])
		w.talk.rows = [_row(case[0], case[1], [_a("m1")]), _ask("child", &"open", "w1", &"react")]
		_begin(w)
		w.talk.folded = true
		w.cast.now[case[1]] = true
		wish.stub.now[&"open"] = true
		_run(w, 1.0)
		w.talk.folded = false
		_run(w, 12.0)
		t.check(_said(w) == case[2], "%s: %s" % [case[3], _said(w)])
		_end(w)
	# It cuts the mission's stage scene at the end of the present line, and not its reaction.
	for case: Array in [[&"stage", &"preach", ["m1", "w1"], "a wish's reaction cuts a stage scene between lines"],
			[&"react", &"fell", ["m1", "m2", "w1"], "and lets the mission's reaction end"]]:
		w = _world(4)
		_two(w)
		wish = _prayer(w, "child", w.p[2])
		w.talk.rows = [_row(case[0], case[1], [_a("m1"), _h("m2")]), _ask("child", &"open", "w1", &"react")]
		_begin(w)
		w.cast.now[case[1]] = true
		_until(w, func() -> bool: return _say(w) == "m1")
		wish.stub.now[&"open"] = true
		_run(w, 1.0)
		t.check(_say(w) == "m1", "the present line is finished")
		_run(w, 20.0)
		t.check(_said(w) == case[2], "%s: %s" % [case[3], _said(w)])
		_end(w)


static func _crowd_marks(t) -> void:
	var w := _world(12, 0.3)
	for i in 12:
		w.cast.put(&"crowd", w.p[i])
	w.talk.rows = [_row(&"quiet", &"square", [[&"crowd", "q1"], [&"crowd2", "q2"]])]
	_begin(w)
	w.cast.now[&"square"] = true
	_run(w, 2.0)
	t.check(w.talk.quiet.size() == 4, "four marks of the crowd's, one a scene: %d" % w.talk.quiet.size())
	_end(w)


## Not a timing gate (this laptop is shared): it prints what 100 looks cost with as many rows as the game has.
## Task 9: what need not be done each frame is not. The ready scenes are searched after a look or at a line's end, while
## a scene stands and while nobody speaks.
static func _seldom(t) -> void:
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"stage", &"preach", [_a("She knelt in the dark and called on a god that is not ours, I saw it."), _h("two")])]
	w.cast.now[&"preach"] = true
	_begin(w)
	_until(w, func() -> bool: return w.talk.loud != null)
	var bests: int = w.talk.bests
	_run(w, 1.0)
	t.check(w.talk.loud != null and w.talk.bests - bests <= 5, "a second of a standing scene: %d searches" % (w.talk.bests - bests))
	_until(w, func() -> bool: return w.talk.loud == null)
	_run(w, 0.5)
	bests = w.talk.bests
	_run(w, 1.0)
	t.check(w.talk.loud == null and w.talk.bests - bests <= 5, "a second with nobody speaking: %d searches" % (w.talk.bests - bests))
	_end(w)


## A line begins within one look of its moment, and of the player's eye coming to it.
static func _within_a_look(t) -> void:
	for kind: StringName in [&"stage", &"react"]:
		var w := _world()
		_two(w)
		w.talk.rows = [_row(kind, &"preach", [_a("one")])]
		_begin(w)
		_run(w, 1.0)
		w.cast.now[&"preach"] = true
		var took := 0
		while w.talk.loud == null and took < 40:
			_run(w, 0.05)
			took += 1
		t.check(took * 0.05 <= MissionTalk.LOOK_EVERY + 0.051, "a %s line begins within a look (%.2f s)" % [kind, took * 0.05])
		_end(w)
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"stage", &"preach", [_a("one")])]
	w.cast.now[&"preach"] = true
	w.talk.screen = UNSEEN
	_begin(w)
	_run(w, 1.0)
	w.talk.screen = SEEN
	_run(w, 0.05)
	t.check(w.talk.loud != null, "come to see him: the next frame he speaks")
	_end(w)


## A speaker's death is seen the same frame, out loud; a quiet mark goes within a tenth of a second; and one who has died
## while his scene waited its turn never begins it.
static func _dies_at_once(t) -> void:
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"stage", &"preach", [_a("one"), _a("more")])]
	w.cast.now[&"preach"] = true
	_begin(w)
	_until(w, func() -> bool: return w.talk.loud != null)
	_run(w, 0.3)
	(w.p[0] as Person).state = DummyEnemy.State.DEAD
	_run(w, 0.05)
	t.check(w.talk.loud == null, "out loud: at once")
	_end(w)
	w = _world()
	_two(w)
	w.talk.rows = [_row(&"quiet", &"preach", [_a("one")])]
	w.cast.now[&"preach"] = true
	_begin(w)
	_run(w, 1.0)
	t.check(w.talk.quiet.size() == 1, "a mark over him")
	(w.p[0] as Person).state = DummyEnemy.State.DEAD
	_run(w, 0.15)
	t.check(w.talk.quiet.is_empty(), "and gone within a tenth of a second of his death")
	_end(w)
	w = _world(2, 0.6)
	_two(w)
	w.talk.rows = [_row(&"stage", &"preach", [_a("one")]), _row(&"stage", &"cell", [_h("two")])]
	w.cast.now[&"preach"] = true
	w.cast.now[&"cell"] = true
	_begin(w)
	_until(w, func() -> bool: return w.talk.loud != null)
	var other: int = 1 if w.talk.loud.people[0] == w.p[0] else 0
	_until(w, func() -> bool: return w.talk.loud == null)
	_run(w, MissionTalk.GAP - 0.1)
	(w.p[other] as Person).state = DummyEnemy.State.DEAD
	_run(w, 0.3)
	t.check(w.talk.loud == null, "he died while his scene waited: it does not begin")
	_end(w)


## A mark is opened by the player's eye, maybe after its speaker can speak no more and before the talk has asked him.
## Then nothing is said, and the row is not spent.
static func _no_open_for_the_unable(t) -> void:
	for panic: bool in [false, true]:
		var w := _world()
		_two(w)
		w.talk.rows = [_row(&"quiet", &"preach", [_a("one")])]
		w.cast.now[&"preach"] = true
		_begin(w)
		_run(w, 1.0)
		var s: MissionTalk.Scene = w.talk.quiet[0]
		if panic:
			(w.p[0] as Person).mind = Person.Mind.PANIC
		else:
			(w.p[0] as Person).state = DummyEnemy.State.DEAD
		w.talk.open(s)
		t.check(s.lines.is_empty() and w.talk.quiet.is_empty() and _said(w).is_empty() and not w.talk._said.has(s.key),
			"opened when he can say nothing (%s): no words, the row not spent" % ("panic" if panic else "dead"))
		_end(w)


## The scene found for later is asked about again when its turn comes: its speaker has died since the last look.
static func _kept_scene_asked_again(t) -> void:
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"stage", &"preach", [_a("one"), _a("more")]), _row(&"react", &"cell", [_h("answer")])]
	w.cast.now[&"preach"] = true
	_begin(w)
	_until(w, func() -> bool: return w.talk.loud != null)
	w.cast.now[&"cell"] = true
	_run(w, 0.5)
	_until(w, func() -> bool: return w.talk.loud.waited >= w.talk.loud.hold - 0.075)
	(w.p[1] as Person).state = DummyEnemy.State.DEAD
	w.talk._since = 0.0  # no look in this step: only the kept scene can tell
	_run(w, 0.1)
	t.check(not _said(w).has("answer"), "the more urgent scene does not begin with a dead speaker (%s)" % [_said(w)])
	_end(w)


## The game steps the written talk every third frame with the time of all three, in another frame than the town's talk.
static func _every_third_frame(t) -> void:
	var w := _world()
	var mine: Array = []
	var towns: Array = []
	for frame in 9:
		var clock: float = w.talk._clock
		var now: float = w.town._now
		w.talk._process(0.01)
		w.town._process(0.01)
		if w.talk._clock != clock:
			mine.append(frame)
			t.check(mine.size() == 1 or is_equal_approx(w.talk._clock - clock, 0.03), "with the time of three frames")
		if w.town._now != now:
			towns.append(frame)
	t.check(mine.size() == 3 and towns.size() == 3, "a step every third frame (%s, %s)" % [mine, towns])
	t.check(mine.all(func(f: int) -> bool: return not towns.has(f)), "never in the town talk's frame")
	_end(w)


## M-R37: a scene that is hidden ends at the look that finds its moment over; the reaction that waited is said once the
## player looks again.
static func _hidden_and_over(t) -> void:
	for how: String in ["folded", "unreadable"]:
		for kind: StringName in [&"stage", &"run"]:
			var w := _world()
			_two(w)
			var more := {"keep": [1, 0]} if kind == &"run" else {}
			w.talk.rows = [_row(kind, &"preach", [_a("s1"), _h("s2")], more), _row(&"react", &"fell", [_h("r1")])]
			_begin(w)
			w.cast.now[&"preach"] = true
			_until(w, func() -> bool: return _say(w) == "s1")
			var name := "%s %s" % [how, kind]
			t.check(not w.town._lent.is_empty() and (w.p[0] as Person).acting >= 0, "%s: its people are lent and posed" % name)
			w.talk.folded = how == "folded"
			w.talk.readable = how != "unreadable"
			_run(w, 1.0)
			t.check(_say(w) == "s1", "%s: still true, it stands" % name)
			w.cast.now.erase(&"preach")
			w.cast.now[&"fell"] = true
			_run(w, MissionTalk.LOOK_EVERY + 0.1)
			t.check(w.talk.loud == null, "%s: over while hidden: it ends at the next look: %s" % [name, _say(w)])
			t.check(w.town._lent.is_empty() and (w.p[0] as Person).acting == -1 and (w.p[1] as Person).acting == -1,
				"%s: nobody is lent or posed" % name)
			_run(w, 2.0)
			t.check(w.talk.loud == null, "%s: nothing while hidden" % name)
			w.talk.folded = false
			w.talk.readable = true
			_run(w, 12.0)
			t.check(_said(w) == ["s1", "r1"], "%s: the line does not come back, the reaction is said: %s" % [name, _said(w)])
			_end(w)


## M-R38: who answers must be near enough at each next line and when a quiet scene opens. A voice keeps its own rules.
static func _answers_near(t) -> void:
	var off := Vector2(MissionTalk.STRAY + 0.5, 0.0)
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"stage", &"preach", [_a("s1"), _h("s2")])]
	_begin(w)
	w.cast.now[&"preach"] = true
	_until(w, func() -> bool: return _say(w) == "s1")
	_stand(w.p[1], w.at + off)
	_run(w, 8.0)
	t.check(_said(w) == ["s1"] and w.talk.loud == null and w.town._lent.is_empty(), "the answerer has gone too far: %s" % [_said(w)])
	_end(w)
	w = _world()
	_two(w)
	w.talk.rows = [_row(&"stage", &"preach", [_a("s1"), _h("s2")])]
	_begin(w)
	w.cast.now[&"preach"] = true
	_until(w, func() -> bool: return _say(w) == "s1")
	_stand(w.p[1], w.at + Vector2(MissionTalk.STRAY - 0.5, 0.0))
	_run(w, 8.0)
	t.check(_said(w) == ["s1", "s2"], "one who walked a little still answers: %s" % [_said(w)])
	_end(w)
	# A quiet scene: at its opening, and between its lines.
	for when: String in ["open", "line"]:
		w = _world()
		_two(w)
		w.talk.rows = [_row(&"quiet", &"preach", [_a("q1"), _h("q2")])]
		_begin(w)
		w.cast.now[&"preach"] = true
		_until(w, func() -> bool: return w.talk.quiet.size() == 1)
		var s: MissionTalk.Scene = w.talk.quiet[0]
		if when == "open":
			_stand(w.p[1], w.at + off)
			w.talk.open(s)
			t.check(not w.talk.quiet.has(s) and w.talk.log.is_empty(), "too far to open: %s" % [_said(w)])
		else:
			w.talk.open(s)
			_stand(w.p[1], w.at + off)
			_run(w, 8.0)
			t.check(_said(w) == ["q1"] and not w.talk.quiet.has(s), "too far for the second line: %s" % [_said(w)])
		_end(w)
	# A voice with no body answers from where it is, however far the one who asked has walked.
	w = _world()
	w.cast.put(&"accuser", w.p[0])
	w.cast.voices[&"hesta"] = w.at + Vector2(1.0, 0.0)
	w.talk.rows = [_row(&"stage", &"preach", [_a("s1"), _h("s2")])]
	_begin(w)
	w.cast.now[&"preach"] = true
	_until(w, func() -> bool: return _say(w) == "s1")
	_stand(w.p[0], w.at - off)
	_run(w, 8.0)
	t.check(_said(w) == ["s1", "s2"], "a voice keeps its own rules: %s" % [_said(w)])
	_end(w)
	# A run scene gives up the lines of one who has gone too far from the one it is about.
	w = _world()
	_two(w)
	w.talk.rows = [_row(&"run", &"trial", [_a("l1"), _h("l2"), _a("l3"), _h("l4")], {"keep": [3, 1, 0, 2]})]
	_begin(w)
	w.cast.now[&"trial"] = true
	_until(w, func() -> bool: return _say(w) == "l1")
	_stand(w.p[0], w.at - off)
	_run(w, 16.0)
	t.check(_said(w) == ["l1", "l2", "l4"], "and the run goes on without him: %s" % [_said(w)])
	_end(w)


## The line before is never drawn over one who has taken the slot of the one who said it.
static func _line_before_replaced(t) -> void:
	var w := _world(3)
	w.cast.put(&"accuser", w.p[0])
	w.cast.put(&"accuser", w.p[2])
	w.cast.put(&"hesta", w.p[1])
	w.talk.rows = [_row(&"run", &"trial", [_a("c1"), _h("h1"), _a("c2"), _h("end")], {"keep": [3, 0, 1, 2]})]
	_begin(w)
	w.cast.now[&"trial"] = true
	_until(w, func() -> bool: return _say(w) == "c1")
	(w.p[0] as Person).state = DummyEnemy.State.DEAD
	_until(w, func() -> bool: return _say(w) == "h1", 8.0)
	var s: MissionTalk.Scene = w.talk.loud
	t.check(_say(w) == "h1" and s.people.has(w.p[2]), "another takes the slot: %s" % _say(w))
	t.check(s != null and s.before() == "" and s.speaker_before() == null and s.voice_before() == Vector2.INF,
		"the dead man's line is not drawn over him")
	_until(w, func() -> bool: return _say(w) == "c2", 8.0)
	t.check(_say(w) == "c2" and s.before() == "h1" and s.speaker_before() == w.p[1], "the next line before is as ever")
	_end(w)


## The mission's director gives its words: a mission needs no edit of the talk.
static func _directors_rows(t) -> void:
	var w := _world()
	_two(w)
	var row := _row(&"stage", &"preach", [_a("our own")])
	w.director.own = [row]
	w.talk._own_rows = false
	w.talk.attach(w.rules)
	t.check(w.talk.rows.has(row) and w.talk.rows.has(WishScenes.ROWS[0]) and not w.talk.rows.has(TrialScenes.ROWS[0]),
		"the director's rows and the wishes'")
	_begin(w)
	w.cast.now[&"preach"] = true
	_run(w, 1.0)
	t.check(_said(w) == ["our own"], "and they are said: %s" % [_said(w)])
	_end(w)
	t.check(MissionDirector.new().talk_rows().is_empty(), "a mission with no words has none")
	t.check(TrialDirector.new().talk_rows() == TrialScenes.ROWS, "The Trial has its own")


## `again_x`: from the second time `x` begins; `not: [was_after_x]` keeps a row to the first.
static func _again(t) -> void:
	var w := _world()
	_two(w)
	w.talk.rows = [_row(&"react", &"again_fell", [_a("again")]), _row(&"react", &"fell", [_h("first")], {"not": [&"was_after_fell"]})]
	_begin(w)
	w.cast.now[&"fell"] = true
	_run(w, 6.0)
	t.check(_said(w) == ["first"], "the first time: %s" % [_said(w)])
	w.cast.now.erase(&"fell")
	_run(w, 1.0)
	t.check(not (w.talk._casts[0] as TalkCast).now.has(&"again_fell"), "not while it is over")
	w.cast.now[&"fell"] = true
	_run(w, 6.0)
	t.check(_said(w) == ["first", "again"], "the second time: %s" % [_said(w)])
	_end(w)
	# Over before anybody could speak: at the second time only the `again_` row is true.
	w = _world()
	_two(w)
	w.talk.rows = [_row(&"react", &"again_fell", [_a("again")]), _row(&"react", &"fell", [_h("first")], {"not": [&"was_after_fell"]})]
	w.cast.now[&"fell"] = true
	_run(w, 1.0)
	w.cast.now.erase(&"fell")
	_run(w, 1.0)
	w.cast.now[&"fell"] = true
	_run(w, 9.0)
	t.check(_said(w) == ["again"], "a row of the first time only is not said later: %s" % [_said(w)])
	_end(w)
	t.check(SceneText.problems(_row(&"react", &"again_fell", [_a("x")], {"not": [&"again_trial"]}), [&"accuser"], [&"fell", &"trial"]).is_empty(),
		"SceneText knows again_")
	t.check(not SceneText.problems(_row(&"react", &"again_nothing", [_a("x")]), [&"accuser"], [&"fell"]).is_empty(), "and what it is made of")
	for never: StringName in [&"again_after_fell", &"again_was_fell"]:
		t.check(not SceneText.problems(_row(&"react", never, [_a("x")]), [&"accuser"], [&"fell"]).is_empty(), "nothing makes %s" % never)


## A voice speaks from the spot nearest what the player looks at; the talk tells the cast where that is.
static func _voice_near(t) -> void:
	var spots: Array[Vector2] = [Vector2(2, 2), Vector2(20, 4), Vector2(4, 30)]
	var c := TalkCast.new()
	t.check(c.eye == Vector2.INF and c.voice_near(&"a", spots) == spots[0] and c.voices[&"a"] == spots[0], "nobody knows: the first")
	c.eye = Vector2(5, 27)
	t.check(c.voice_near(&"a", spots) == spots[2] and c.voices[&"a"] == spots[2], "else the nearest")
	c.clear()
	t.check(c.eye == Vector2(5, 27), "clear() leaves the eye")
	var none: Array[Vector2] = []
	t.check(c.voice_near(&"a", none) == Vector2.INF and c.voices.is_empty(), "no spot, no voice")
	var w := _world()
	w.director.spots = spots
	var mid := Iso.ground_to_screen(spots[1])
	w.talk.screen = Rect2(mid - Vector2(200, 100), Vector2(400, 200))
	_run(w, 0.3)
	var cast: TalkCast = w.talk._casts[0]
	t.check(cast.eye.is_equal_approx(spots[1]) and cast.voices[&"accuser"] == spots[1], "the middle of the screen: %s" % [cast.eye])
	w.talk.screen = Rect2()
	_run(w, 0.3)
	t.check(cast.eye == Vector2.INF and cast.voices[&"accuser"] == spots[0], "everything seen: no eye")
	_end(w)


## At most CROWD_QUIET marks of any one role, not only of the crowd.
static func _role_marks(t) -> void:
	var w := _world(12, 0.3)
	for i in 12:
		w.cast.put(&"guard", w.p[i])
	w.talk.rows = [_row(&"quiet", &"square", [[&"guard", "q1"]]), _row(&"quiet", &"square", [[&"guard", "q2"]]),
		_row(&"quiet", &"square", [[&"guard", "q3"]]), _row(&"quiet", &"square", [[&"guard", "q4"]])]
	_begin(w)
	w.cast.now[&"square"] = true
	_run(w, 2.0)
	t.check(w.talk.quiet.size() == MissionTalk.CROWD_QUIET, "four marks of one role: %d" % w.talk.quiet.size())
	_end(w)


## Who may be seen speaking: a director puts only the living who are out of doors, in the town unless `outside` is asked.
static func _there(t) -> void:
	var w := _world(3, 1.0)
	var d := MissionDirector.new()
	var inside: Person = w.p[1]
	inside.inside = true
	var far: Person = w.p[2]
	far.ground_pos = Vector2(-60, -60)
	t.check(Walls.outside(far.ground_pos), "the far one is outside the walls")
	t.check(d._talk_there(w.p[0]) and not d._talk_there(inside) and not d._talk_there(far) and not d._talk_there(null), "who is there")
	t.check(d._talk_there(far, true) and not d._talk_there(inside, true), "outside the walls when asked")
	var cast := TalkCast.new()
	d._talk_put(cast, &"a", w.p)
	t.check(cast.people[&"a"] == [w.p[0]], "only those there")
	cast.clear()
	d._talk_put(cast, &"a", w.p, true)
	t.check(cast.people[&"a"] == [w.p[0], far], "and those outside")
	d.leaving.append(w.p[0])
	t.check(not d._talk_there(w.p[0]), "nobody who is leaving")
	_end(w)


## A voice's quiet mark goes with the voice: when the eye moves it, and when its spot leaves the list.
static func _voice_marks(t) -> void:
	var w := _world()
	var spots: Array[Vector2] = [w.at, w.at + Vector2(20, 4)]
	w.director.spots = spots
	w.talk.rows = [_row(&"quiet", &"square", [[&"accuser", "q1"]]), _row(&"quiet", &"square", [[&"accuser", "q2"]])]
	var look := func(spot: Vector2) -> void:
		w.talk.screen = Rect2(Iso.ground_to_screen(spot) - Vector2(200, 100), Vector2(400, 200))
	var marks := func() -> Array:
		return w.talk.quiet.map(func(s: MissionTalk.Scene) -> Vector2: return s.places[0])
	look.call(spots[0])
	_begin(w)
	w.cast.now[&"square"] = true
	_run(w, 1.0)
	t.check(marks.call() == [spots[0]], "a voice's mark: %s" % [marks.call()])
	look.call(spots[1])
	_run(w, 0.5)
	t.check(marks.call() == [spots[1]], "the mark goes with the eye: %s" % [marks.call()])
	var one: Array[Vector2] = [spots[0]]
	w.director.spots = one
	_run(w, 0.5)
	t.check(marks.call() == [spots[0]], "a spot that left the list keeps no mark: %s" % [marks.call()])
	# An opened one ends its line where it was.
	w.director.spots = spots
	look.call(spots[0])
	_run(w, 0.5)
	var read: MissionTalk.Scene = w.talk.quiet[0]
	w.talk.open(read)
	look.call(spots[1])
	_run(w, 0.5)
	t.check(w.talk.quiet == [read] and read.places[0] == spots[0], "the opened one says its line: %s" % [marks.call()])
	_until(w, func() -> bool: return not w.talk.quiet.has(read))
	t.check(not w.talk.quiet.has(read), "and ends")
	_end(w)


static func _cost(t) -> void:
	var w := _world(30, 0.3)
	var crowd: Crowd = w.crowd
	while crowd.citizens.size() < 400:
		var extra := Person.new()
		extra.profile = CitizenProfile.new()
		# Out of doors, over the town round the market: the look for a bystander has to pass them all.
		extra.ground_pos = w.at + Vector2(6.0 + float(crowd.citizens.size() % 20), float(crowd.citizens.size() / 20) - 10.0)
		crowd.citizens.append(extra)
	var roles: Array[StringName] = [&"accuser", &"magistrate", &"hesta", &"guard", &"warden", &"carpenter", &"crowd"]
	var counts := [1, 1, 1, 2, 2, 2, 8]
	var at := 0
	for i in roles.size():
		for n: int in counts[i]:
			w.cast.put(roles[i], w.p[at])
			at += 1
	var moments: Array[StringName] = [&"before", &"cell", &"building", &"preach", &"crowd", &"built", &"judge_walks",
		&"judge_up", &"marched", &"square", &"trial", &"stuck", &"free", &"out", &"accuser_dead", &"accuser_gone",
		&"deputy_here", &"second_here", &"thrown", &"fell"]
	var rows: Array = []
	var kinds: Array[StringName] = [&"stage", &"stage", &"react", &"quiet", &"stage"]
	for i in 140:
		var say: Array = [[roles[i % roles.size()], "Line %d a." % i], [&"bystander" if i % 4 == 0 else roles[(i + 3) % roles.size()], "Line %d b." % i]]
		rows.append(_row(kinds[i % kinds.size()], moments[(i / 3) % moments.size()], say))
	var ids := ["child", "sign", "brother", "bully", "pressed", "bailiff", "moneylender", "watchtower", "tax_collector",
		"neighbours", "lamb_shelter", "lamb_merciful", "unheard_omen", "sacred_mercy", "peaceful_streets", "unseen_famine"]
	for i in 115:
		rows.append(_ask(ids[i % ids.size()], &"open" if i % 3 == 0 else &"granted", "Wish %d." % i))
	for i in 3:
		_prayer(w, ids[i], w.p[20 + i]).stub.now[&"open"] = true
	w.talk.rows = rows
	for moment: StringName in [&"preach", &"crowd", &"built", &"building"]:
		w.cast.now[moment] = true
	w.talk.screen = UNSEEN
	_begin(w)
	_run(w, 2.0)
	var spent := [0, 0, 0, 0]
	var worst := 0
	for i in 100:
		var from := Time.get_ticks_usec()
		w.talk._refresh(i % 4)
		var took := Time.get_ticks_usec() - from
		spent[i % 4] += took
		worst = maxi(worst, took)
	print("COST 100 looks: %.1f ms (the mission's %.3f ms a look, a wish's %.3f ms, worst %.3f ms; %d rows, %d citizens)" % [
		(spent[0] + spent[1] + spent[2] + spent[3]) / 1000.0, spent[0] / 25000.0, (spent[1] + spent[2] + spent[3]) / 75000.0,
		worst / 1000.0, rows.size(), crowd.citizens.size()])
	t.check(w.talk.quiet.size() > 0, "the looks had work to do")
	_end(w)
