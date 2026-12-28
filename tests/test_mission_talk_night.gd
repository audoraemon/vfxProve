extends RefCounted
## Mission Talk Task 5: the written scenes on a real Mission -- which nights have them, every act, the restart and leaving,
## the pause, the Options box, and the night's ending: the last line in the slow motion, and nothing left after it.

const TM := preload("res://tests/test_town_talk_mission.gd")
const MT := preload("res://tests/test_mission_talk.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
## Words for any night at once, said by whoever holds the accuser's role: the moment is the talk's own.
const ROWS: Array = [
	{"when": &"night", "kind": &"stage", "say": [[&"accuser", "I saw what I saw."], [&"accuser", "And I will say it again."]]},
	{"when": &"day", "kind": &"stage", "say": [[&"accuser", "I saw what I saw."], [&"accuser", "And I will say it again."]]},
]


static func run(t) -> void:
	var live := Settings.live_talk
	TownTalk.enabled = true
	TownTalk.forced = true  # stands in for --talk: the runner is headless
	Settings.live_talk = true
	await _made(t)
	await _intro(t)
	await _acts(t)
	await _restart_and_leaving(t)
	await _pause(t)
	await _off_by_option(t)
	await _verdict(t)
	await _only_the_last(t)
	await _no_words_no_pose(t)
	await _verdict_unseen(t)
	await _ascent(t)
	TownTalk.enabled = false
	TownTalk.forced = false
	Settings.live_talk = live
	City.use(&"aldermere")


## -- helpers --


static func _talks_of(m: Mission) -> Array:
	return m.get_children().filter(func(n: Node) -> bool: return n is MissionTalk and not n.is_queued_for_deletion())


## How many connections of `sig` go to any mission talk, an old one's too.
static func _heard(sig: Signal) -> int:
	var n := 0
	for c: Dictionary in sig.get_connections():
		if (c.callable as Callable).get_object() is MissionTalk:
			n += 1
	return n


static func _frames(t, n: int) -> void:
	for i in n:
		await t.process_frame


## The night under way, the camera close over `p`, who is called out of doors to stand at `at`.
static func _call_out(t, m: Mission, p: Person, at: Vector2) -> void:
	m._intro_left = 0.0
	m._director._bring_out(p, at)
	Kit.arrive(p, at)
	p.state = DummyEnemy.State.WANDER
	p.mind = Person.Mind.CALM
	p.statuses.clear()
	m._crowd.process_mode = Node.PROCESS_MODE_DISABLED  # he stays where he was put
	await _look(t, m, at)


static func _look(t, m: Mission, at: Vector2) -> void:
	m._bf.camera.zoom_to(1.0)
	m.look_at_ground(at)
	await _frames(t, 4)


## A citizen speaks ROWS out loud as the accuser of a stub director; [the director the act had, the speaker].
static func _speak(t, m: Mission) -> Array:
	var p: Person = m._crowd.citizens.filter(func(one: Person) -> bool:
		return one.is_alive() and not one.is_child() and not m._crowd.held_by_mission(one))[0]
	var stub := MT.Director.new()
	stub.crowd = m._crowd
	var real: MissionDirector = m._rules.director
	m._rules.director = stub
	stub.stub.put(&"accuser", p)
	m._intro_left = 0.0
	var at := m._grid.nearest_walkable(TownLayout.MARKET_SQUARE.get_center())
	m._bf.ctx.field.add(p)
	p.inside = false
	p.visible = true
	Kit.arrive(p, at)
	p.state = DummyEnemy.State.WANDER
	p.mind = Person.Mind.CALM
	p.statuses.clear()
	m._crowd.process_mode = Node.PROCESS_MODE_DISABLED
	m._mission_talk.rows = ROWS
	await _look(t, m, at)
	for i in 200:
		if m._mission_talk.loud != null:
			break
		m._mission_talk.step(0.05)
	return [real, p]


static func _words(m: Mission) -> Array:
	return m._talk_layer.drawn().map(func(i: TalkLayer.Item) -> String: return " ".join(i.rows))


static func _quiet_person(m: Mission, p: Person) -> bool:
	return p.acting < 0 and not m._talk._lent.has(p.get_instance_id())


## -- which nights --


static func _made(t) -> void:
	var m: Mission = await TM._start(t, MissionBook.TRIAL)
	var made := m._mission_talk != null
	t.check(made and _talks_of(m).size() == 1, "The Trial has a mission talk")
	if made:
		t.check(m._mission_talk.get_parent() == m and m._mission_talk.get_index() > m._talk.get_index(),
			"a sibling of the town's talk, after it")
		t.check(m._talk_layer._mission == m._mission_talk, "the layer shows it")
		t.check(m._mission_talk._rules == m._rules and not m._mission_talk.rows.is_empty(), "it watches the act's rules")
		t.check(_heard(m._crowd.danger_landed) == 1, "and hears the dangers once (%d)" % _heard(m._crowd.danger_landed))
	await TM._end(t, m)

	for night: Array in [["cube_t1", MissionBook.cube_t1().default_loadout, "", "the Cube"],
			[CrusadeBook.ID, MissionBook.crusade().default_loadout, "", "the War Field"],
			[MissionBook.REMEMBRANCE, PackedStringArray(["wisp"]), "wisp", "a remembrance"]]:
		m = await TM._start(t, night[0], night[1], night[2])
		t.check(m.started() and m._mission_talk == null and _talks_of(m).is_empty(), "%s has none" % night[3])
		await TM._end(t, m)

	TownTalk.enabled = false
	m = await TM._start(t, MissionBook.TRIAL)
	t.check(m._mission_talk == null and _talks_of(m).is_empty() and _heard(m._crowd.danger_landed) == 0, "talk off: nothing is made")
	m.start(PackedStringArray(), 8)
	t.check(m._mission_talk == null and _talks_of(m).is_empty(), "nor on a restart")
	await TM._end(t, m)
	TownTalk.enabled = true


## The first words' clock stands during the intro: nobody speaks in the moment the player gets the camera.
static func _intro(t) -> void:
	var m: Mission = await TM._start(t, MissionBook.TRIAL)
	var talk := m._mission_talk
	m._intro_left = 30.0
	var before := talk._clock
	talk.step(8.0)
	t.check(talk._clock == before, "the clock stands in the intro (%.2f -> %.2f)" % [before, talk._clock])
	m._intro_left = 0.0
	talk.step(1.0)
	t.check(is_equal_approx(talk._clock, before + 1.0), "and runs once the night has begun")
	t.check(talk.rows.has(TrialScenes.ROWS[0]), "The Trial's words are read")
	await TM._end(t, m)


static func _acts(t) -> void:
	var m: Mission = await TM._start(t, MissionBook.LONG_NIGHT)
	var talk: MissionTalk = m._mission_talk
	t.check(talk != null, "The Long Night has a mission talk")
	if talk == null:
		await TM._end(t, m)
		return
	var made := await _speak(t, m)
	var p: Person = made[1]
	t.check(talk.loud != null and p.acting >= 0 and m._talk._lent.has(p.get_instance_id()), "somebody speaks, lent by the town")
	m._rules.director = made[0]
	m.next_act(PackedStringArray())
	t.check(m._mission_talk == talk and _talks_of(m).size() == 1, "a later act keeps the one mission talk")
	t.check(talk.loud == null and talk.quiet.is_empty() and talk._casts.is_empty(), "no scene of the old act goes on")
	t.check(_quiet_person(m, p), "and its speaker is let go")
	t.check(talk._rules == m._rules and m._talk_layer._mission == talk, "it watches the new act's rules")
	t.check(_heard(m._crowd.danger_landed) == 1, "one ear on the town still")
	await TM._end(t, m)


static func _restart_and_leaving(t) -> void:
	var errors := TM.Errors.new()
	OS.add_logger(errors)
	var m: Mission = await TM._start(t, MissionBook.TRIAL)
	await _speak(t, m)
	var talk: MissionTalk = m._mission_talk
	var old_crowd := m._crowd
	m.start(PackedStringArray(), 8)
	t.check(talk != null and m._mission_talk != null and m._mission_talk != talk and _talks_of(m).size() == 1,
		"a restart in mid-scene makes a new one, and leaves one")
	t.check(_heard(old_crowd.danger_landed) == 0 and _heard(m._crowd.danger_landed) == 1, "with its ear on the new town only")
	t.check(m._mission_talk != null and m._mission_talk.loud == null and m._mission_talk.played == 0, "nothing of the old night speaks")
	await _frames(t, 2)
	t.check(not is_instance_valid(talk), "the old one is gone")
	await _speak(t, m)
	talk = m._mission_talk
	var crowd := m._crowd
	t.root.remove_child(m)  # leaves the tree with its town still there to be asked
	t.check(_heard(crowd.danger_landed) == 0, "leaving lets the town go")
	m.queue_free()
	await _frames(t, 2)
	t.check(not is_instance_valid(talk), "and the mission talk with it")
	City.use(&"aldermere")
	OS.remove_logger(errors)
	t.check(errors.seen.is_empty(), "no error line on the way (%d: %s)" % [errors.seen.size(), errors.seen.slice(0, 3)])


static func _pause(t) -> void:
	var m: Mission = await TM._start(t, MissionBook.TRIAL)
	await _speak(t, m)
	var talk: MissionTalk = m._mission_talk
	t.check(talk != null and talk.loud != null, "somebody speaks")
	if talk == null or talk.loud == null:
		await TM._end(t, m)
		return
	m.set_frozen(true)
	m.set_pause_hidden(true)
	var age: float = talk.loud.age
	await t.create_timer(1.0).timeout
	t.check(talk.loud != null and talk.loud.age == age and not m._talk_layer.visible, "under pause the line stands still, hidden")
	m.set_frozen(false)
	m.set_pause_hidden(false)
	await _frames(t, 8)
	t.check(talk.loud != null and talk.loud.age > age and m._talk_layer.visible, "and goes on after it")
	await TM._end(t, m)


static func _off_by_option(t) -> void:
	var m: Mission = await TM._start(t, MissionBook.TRIAL)
	var made := await _speak(t, m)
	var p: Person = made[1]
	var talk: MissionTalk = m._mission_talk
	t.check(talk != null and talk.loud != null and p.acting >= 0, "somebody speaks")
	if talk != null:
		Settings.live_talk = false
		await _frames(t, 3)
		t.check(talk.loud == null and talk.quiet.is_empty() and _quiet_person(m, p), "the box off in mid-scene: nobody is held")
		t.check(m._talk_layer.drawn().is_empty(), "and nothing is drawn (%s)" % str(_words(m)))
		Settings.live_talk = true
	await TM._end(t, m)


## -- the ending --


## The Trial with the Magistrate called out to his place and seen.
static func _judged(t) -> Mission:
	var m: Mission = await TM._start(t, MissionBook.TRIAL)
	var d := m._director as TrialDirector
	await _call_out(t, m, d.magistrate, d.magistrate_stand)
	return m


static func _verdict(t) -> void:
	var m: Mission = await _judged(t)
	var judge: Person = (m._director as TrialDirector).magistrate
	var talk: MissionTalk = m._mission_talk
	if talk == null:
		t.check(false, "The Trial has a mission talk at its end")
		await TM._end(t, m)
		return
	m._rules._finish(false, "verdict")
	t.check(m._ending and talk.loud != null and Array(talk.loud.lines) == ["Guilty."] and talk.loud.speaker() == judge,
		"a lost Trial: the Magistrate says Guilty (%s)" % [talk.loud.lines if talk.loud != null else null])
	await _frames(t, 8)
	var drawn: Array = m._talk_layer.drawn()
	t.check(m._ending and drawn.size() == 1 and drawn[0].kind == TalkLayer.BUBBLE and drawn[0].loud and _words(m) == ["Guilty."],
		"one bubble and nothing else: no mark, no other words (%s)" % str(_words(m)))
	var banner := m._hud.banner_rect(m._hud.view_size().x)
	t.check(banner.has_area() and drawn.size() == 1 and not (drawn[0] as TalkLayer.Item).box.intersects(banner),
		"off the banner's plate (%s)" % banner)
	t.check(judge.acting >= 0, "he points as he says it")
	await t.create_timer(2.0, true, false, true).timeout
	t.check(m._ending and talk.loud != null and _words(m) == ["Guilty."], "it stands for the slow motion, in real time")
	if m._ending:
		await m.finished
	await _frames(t, 3)
	t.check(talk.loud == null and talk.quiet.is_empty() and m._talk_layer.drawn().is_empty(), "after the ending nothing is left")
	t.check(_quiet_person(m, judge), "and nobody is held or posed")
	await TM._end(t, m)


## What of `m` is drawn: [Town Talk's marks, the quiet scenes', the edge marks], beside the words.
static func _drawn_of(m: Mission) -> Array:
	var town: Array = m._talk.talks.map(func(o: TownTalk.Talk) -> int: return o.get_instance_id())
	var still: Array = m._mission_talk.quiet.map(func(o: MissionTalk.Scene) -> int: return o.get_instance_id())
	var out := [0, 0, 0]
	for i: TalkLayer.Item in m._talk_layer.drawn():
		if i.pinned:
			out[2] += 1
		elif town.has(i.talk):
			out[0] += 1
		elif still.has(i.talk):
			out[1] += 1
	return out


## M-R21: a town's talk, a quiet scene and an edge mark are on the screen at the decision; only the last line stays.
static func _only_the_last(t) -> void:
	var m: Mission = await _judged(t)
	var d := m._director as TrialDirector
	var talk: MissionTalk = m._mission_talk
	var rows: Array = TrialScenes.ROWS.filter(func(r: Dictionary) -> bool: return r.kind == &"last")
	for when: StringName in [&"night", &"day"]:
		rows.append({"when": when, "kind": &"quiet", "say": [[&"carpenter", "Hold the nail."]]})
		rows.append({"when": when, "kind": &"stage", "say": [[&"accuser", "I saw what I saw."]]})
	talk.rows = rows
	m._director._bring_out(d.carpenters[0], d.magistrate_stand + Vector2(-2.0, 1.0))
	Kit.arrive(d.carpenters[0], d.magistrate_stand + Vector2(-2.0, 1.0))
	var far := Vector2.INF  # inside the walls and off the screen: the Accuser stands there, for the HUD to point at
	for k in range(6, 40):
		for way: Vector2 in [Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(1, 1)]:
			var at := m._grid.nearest_walkable(d.magistrate_stand + way * k)
			if far == Vector2.INF and not Walls.outside(at) and not talk.screen.grow(48.0).has_point(Iso.ground_to_screen(at)):
				far = at
	m._director._bring_out(d.accuser, far)
	Kit.arrive(d.accuser, far)
	d.accuser.state = DummyEnemy.State.WANDER
	d.accuser.mind = Person.Mind.CALM
	d.accuser.statuses.clear()
	for i in 600:
		if not m._talk.talks.is_empty():
			break
		m._talk.step(0.05)
	await _frames(t, 30)
	var there := _drawn_of(m)
	for i in 40:  # who talks first depends on how fast the frames ran, and that talk may be off the screen: wait for one that is on it
		if there[0] > 0:
			break
		for k in 20:
			m._talk.step(0.05)
		await _frames(t, 12)
		there = _drawn_of(m)
	t.check(there[0] > 0, "a town's talk is drawn (%s)" % str(there))
	t.check(there[1] > 0, "a quiet scene is drawn (%s)" % str(there))
	t.check(there[2] > 0, "an edge mark is drawn (%s)" % str(there))
	var still: Array = talk.quiet.duplicate()
	var ready: Dictionary = talk._ready_scenes.duplicate(true)
	m._rules._finish(false, "verdict")
	# finish() ends every other scene; put back, so the layer's own rule is what keeps them off the screen.
	talk.quiet.append_array(still)
	talk._ready_scenes.merge(ready)
	await _frames(t, 30)
	t.check(not m._talk.talks.is_empty() and not talk.quiet.is_empty() and not talk.calling().is_empty(),
		"there is something of each to draw")
	t.check(m._talk_layer.drawn().size() == 1 and _words(m) == ["Guilty."], "only Guilty is left (%s)" % str(_words(m)))
	talk.quiet.clear()
	await TM._end(t, m)


## A line that cannot be shown (too far out) is not acted either.
static func _no_words_no_pose(t) -> void:
	var m: Mission = await _judged(t)
	var judge: Person = (m._director as TrialDirector).magistrate
	m._rules._finish(false, "verdict")
	m._bf.camera.zoom_to(0.55)  # (only an ending leaves the camera this far out: play holds it at ZOOM_MIN)
	await _frames(t, 8)
	t.check(m._mission_talk.loud != null and _words(m).is_empty(), "too far out: no words (%s)" % str(_words(m)))
	t.check(judge.acting < 0, "and no pose")
	m._bf.camera.zoom_to(1.0)
	m.look_at_ground(judge.ground_pos)
	await _frames(t, 8)
	t.check(_words(m) == ["Guilty."] and judge.acting >= 0, "close again: the words and the move")
	await TM._end(t, m)


static func _verdict_unseen(t) -> void:
	var m: Mission = await _judged(t)
	var talk: MissionTalk = m._mission_talk
	if talk == null:
		await TM._end(t, m)
		return
	var judge: Person = (m._director as TrialDirector).magistrate
	var far := judge.ground_pos + Vector2(30.0, -30.0)
	await _look(t, m, far)
	t.check(not talk.screen.has_point(judge.position), "the Magistrate is off the screen")
	m._rules._finish(false, "verdict")
	await _frames(t, 8)
	t.check(m._ending and talk.loud == null and m._talk_layer.drawn().is_empty(), "nothing is said (%s)" % str(_words(m)))
	await TM._end(t, m)

	# Seen at the decision, then looked away from: the line goes away.
	m = await _judged(t)
	talk = m._mission_talk
	judge = (m._director as TrialDirector).magistrate
	m._rules._finish(false, "verdict")
	await _frames(t, 4)
	t.check(talk.loud != null, "the line is said")
	m.look_at_ground(judge.ground_pos + Vector2(30.0, -30.0))
	await _frames(t, 8)
	t.check(talk.loud == null and m._talk_layer.drawn().is_empty() and judge.acting < 0,
		"its speaker off the screen: it goes away (%s %s %d %s %s)" % [talk.loud != null, _words(m), judge.acting, talk.screen, judge.position])
	await TM._end(t, m)


static func _ascent(t) -> void:
	City.use(&"aldermere")
	var m: Mission = load("res://scenes/mission.tscn").instantiate()
	m.autostart = false
	m.mission_id = MissionBook.TRIAL
	m.board = true
	m.forced_mission_wishes = [WishPool.find("sacred_mercy")]
	t.root.add_child(m)
	if not m.is_prewarmed:
		await m.prewarmed
	m.start(PackedStringArray(), 7)
	var talk: MissionTalk = m._mission_talk
	var wish: Wish = null
	if m._descent != null:
		for w: Wish in m._descent.wishes:
			if w.def.id == "sacred_mercy":
				wish = w
	t.check(talk != null and wish != null and MissionDirector._alive(wish.wisher), "a board Trial with a keep wish and its wisher")
	if talk != null and wish != null:
		await _call_out(t, m, wish.wisher, m._grid.nearest_walkable(TownLayout.MARKET_SQUARE.get_center()))
		m._rules._hold(m._rules.objectives[0])  # the main objective done, the night held
		t.check(m.ascend(), "the god ascends")
		t.check(wish.status == Objective.Status.DONE, "the keep wish is granted")
		t.check(talk.loud != null and Array(talk.loud.lines) == ["My children can be wed there too."],
			"its wisher says the last line (%s)" % [talk.loud.lines if talk.loud != null else null])
		await _frames(t, 8)
		t.check(_words(m).size() == 1 and m._talk_layer.drawn()[0].loud, "alone on the screen (%s)" % str(_words(m)))
		if m._ending:
			await m.finished
		await _frames(t, 3)
		t.check(talk.loud == null and m._talk_layer.drawn().is_empty() and _quiet_person(m, wish.wisher), "after the ascent nothing is left")
	await TM._end(t, m)
