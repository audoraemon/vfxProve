extends RefCounted
## Grief Task 4: the cry, the tears and the kneeling on a real Mission -- which nights have them, what the talk layer draws,
## and that everybody stands and nothing listens after a restart, a new act, the ending, the Options box and leaving.

const TM := preload("res://tests/test_town_talk_mission.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
## The family the test makes of its own people; no town has so many.
const FAMILY := 9999
## Seconds of one step of the test.
const STEP := 0.05


static func run(t) -> void:
	var live := Settings.live_talk
	TownTalk.enabled = true
	TownTalk.forced = true  # stands in for --talk: the runner is headless
	Settings.live_talk = true
	await _made(t)
	await _cry_then_tear(t)
	await _two_out_loud(t)
	await _folded_and_followed(t)
	await _weeping_and_comfort(t)
	await _restart_and_leaving(t)
	await _next_act(t)
	await _ending(t)
	await _options_box(t)
	TownTalk.enabled = false
	TownTalk.forced = false
	Settings.live_talk = live
	City.use(&"aldermere")


## -- helpers --


static func _griefs(m: Mission) -> Array:
	return m.get_children().filter(func(n: Node) -> bool: return n is Grief and not n.is_queued_for_deletion())


## How many connections of `sig` go to any grief, an old one's too.
static func _heard(sig: Signal) -> int:
	var n := 0
	for c: Dictionary in sig.get_connections():
		if (c.callable as Callable).get_object() is Grief:
			n += 1
	return n


## `p` calm and at rest at `at`, out of doors.
static func _stand(m: Mission, p: Person, at: Vector2) -> void:
	p.inside = false
	p.visible = true
	Kit.arrive(p, at)
	p.state = DummyEnemy.State.WANDER
	p.mind = Person.Mind.CALM
	p.statuses.clear()
	p.stay_left = 60.0
	p.sick_left = 0.0
	p._sync_position()


## A night of `id` under way with `count` grown people alone on the screen, the first three of one family; the crowd holds
## still and the talk, the mission's and grief are stepped by the test only.
static func _town(t, id := MissionBook.WARNING, count := 3) -> Dictionary:
	var m: Mission = await TM._start(t, id)
	m._intro_left = 0.0
	var at := m._grid.nearest_walkable(TownLayout.MARKET_SQUARE.get_center())
	m._bf.camera.zoom_to(1.0)
	m.look_at_ground(at)
	for i in 4:
		await t.process_frame
	m._crowd.process_mode = Node.PROCESS_MODE_DISABLED
	for n: Node in [m._talk, m._mission_talk, m._grief, m._talk_layer]:
		n.set_process(false)
	m._talk.clear()
	m._mission_talk.clear()
	var people: Array = []
	for p: Person in m._crowd.citizens:
		if people.size() < count and p.is_alive() and p.profile != null and not p.soldier and not p.is_child() \
				and not m._crowd.held_by_mission(p) and not m._talk.has_tag(p) and not m._mission_talk.is_named(p.get_instance_id()):
			people.append(p)
		else:
			p.inside = true
	var spots: Array[Vector2] = [Vector2.ZERO, Vector2(1.6, 0.0), Vector2(1.6, 1.2), Vector2(-2.5, 2.5), Vector2(3.5, -2.5)]
	for i in people.size():
		_stand(m, people[i], at + spots[i])
		if i < 3:
			(people[i] as Person).profile.family = FAMILY
	m._grief.comfort_chance = 0.0
	return {"m": m, "p": people, "at": at, "spots": spots}


## Kills the first of the family, and the others stand calm again where they were, startled: nobody kneels in the first
## pause after a fright, so the cry comes first.
static func _kill(w: Dictionary) -> void:
	var m: Mission = w.m
	m._bf.ctx.field.kill(w.p[0], &"smite")
	for i in range(1, (w.p as Array).size()):
		_stand(m, w.p[i], w.at + w.spots[i])
		(w.p[i] as Person).stay_left = 1.0


## The fright is over: they stay where they are for long, and may kneel.
static func _settle(w: Dictionary) -> void:
	for i in range(1, (w.p as Array).size()):
		(w.p[i] as Person).stay_left = 60.0


static func _go(m: Mission, seconds: float) -> void:
	for i in roundi(seconds / STEP):
		m._grief.step(STEP)
		m._talk_layer.advance(STEP)


## Goes on until `done` says so, `most` seconds at most; whether it did.
static func _until(m: Mission, done: Callable, most := 10.0) -> bool:
	for i in roundi(most / STEP):
		if done.call():
			return true
		_go(m, STEP)
	return done.call()


static func _drawn(m: Mission) -> Array:
	return m._talk_layer.drawn()


## The bubbles out loud now, the lines before among them.
static func _loud(m: Mission) -> Array:
	return _drawn(m).filter(func(i: TalkLayer.Item) -> bool: return i.loud and i.kind != TalkLayer.MARK)


static func _bubbles(m: Mission) -> Array:
	return _drawn(m).filter(func(i: TalkLayer.Item) -> bool: return i.kind != TalkLayer.MARK)


static func _tears(m: Mission) -> Array:
	return _drawn(m).filter(func(i: TalkLayer.Item) -> bool: return i.kind == TalkLayer.MARK and i.mark == &"tear")


static func _words_of(m: Mission, items: Array) -> Array:
	return items.map(func(i: TalkLayer.Item) -> String: return " ".join(i.rows))


## Whether everybody stands: nobody drawn on a spot, nobody in a move.
static func _all_stand(m: Mission) -> bool:
	for one: Variant in m._crowd.citizens:
		if is_instance_valid(one) and (one.kept or one.acting >= 0):
			return false
	return true


## Somebody on their knees and the cry over: a night that has something to undo.
static func _kneeling(t, w: Dictionary) -> void:
	var m: Mission = w.m
	_kill(w)
	_go(m, 1.5)
	_settle(w)
	var on_knees := _until(m, func() -> bool: return (w.p as Array).any(func(p: Variant) -> bool: return p.kept))
	t.check(on_knees, "somebody kneels")


## -- the tests --


static func _made(t) -> void:
	var m: Mission = await TM._start(t, MissionBook.WARNING)
	t.check(m._grief != null and _griefs(m).size() == 1, "a night with talk has one Grief")
	if m._grief != null:
		t.check(m._grief.get_index() > m._mission_talk.get_index() and m._grief.is_greater_than(m._crowd),
			"after the mission's talk, and so after the crowd")
		t.check(m._talk_layer._grief == m._grief, "the layer shows it")
		t.check(m._talk_layer.process_priority > m._grief.process_priority, "and runs after it")
		t.check(_heard(m._bf.ctx.field.enemy_killed) == 1, "it hears the deaths once")
	await TM._end(t, m)
	TownTalk.enabled = false
	m = await TM._start(t, MissionBook.WARNING)
	t.check(m._grief == null and _griefs(m).is_empty() and _heard(m._bf.ctx.field.enemy_killed) == 0, "without talk there is none")
	await TM._end(t, m)
	TownTalk.enabled = true


static func _cry_then_tear(t) -> void:
	var w: Dictionary = await _town(t)
	var m: Mission = w.m
	_go(m, 0.5)
	t.check(_drawn(m).is_empty(), "nobody dead: nothing drawn")
	_kill(w)
	var cried := _until(m, func() -> bool: return m._grief.loud != null and not _loud(m).is_empty(), 3.0)
	t.check(cried, "the death of one of a family is cried out loud")
	if cried:
		var cry: String = m._grief.loud.text()
		t.check(_loud(m).size() == 1 and _words_of(m, _loud(m))[0].replace("\n", " ") == cry, "the cry is drawn (%s)" % [_words_of(m, _loud(m))])
		_go(m, 0.3)
		t.check(not _tears(m).is_empty(), "the other mourner has a tear mark beside it")
		t.check(m._grief.screen.has_area() and m._grief.screen == m._talk.screen, "grief sees what the town's talk sees")
		var id: int = m._grief.loud.get_instance_id()
		var over := _until(m, func() -> bool: return m._grief.loud == null or m._grief.loud.get_instance_id() != id)
		_go(m, 0.3)
		t.check(over and _tears(m).any(func(i: TalkLayer.Item) -> bool: return i.talk == id),
			"the cry over, its crier has a tear mark")
		# The last line of the night: nothing of grief stands beside it.
		m._talk_layer.last_words = func() -> bool: return true
		m._talk_layer.advance(STEP)
		t.check(_drawn(m).is_empty() and not m._grief.screen.has_area(), "on the last line nothing of grief shows (%d)" % _drawn(m).size())
	await TM._end(t, m)


static func _two_out_loud(t) -> void:
	var w: Dictionary = await _town(t, MissionBook.WARNING, 5)
	var m: Mission = w.m
	var a: Person = w.p[3]
	var b: Person = w.p[4]
	var s := MissionTalk.Scene.new()
	s.row = {"kind": &"stage", "say": [[&"a", "I saw what I saw."], [&"b", "And what was that?"]]}
	s.people = [a, b]
	s.ids = [a.get_instance_id(), b.get_instance_id()]
	s.roles = [&"a", &"b"]
	s.places = [Vector2.INF, Vector2.INF]
	s.keys = ["a", "b"]
	s.lines = PackedStringArray(["I saw what I saw.", "And what was that?"])
	s.by = [0, 1]
	s.says = [0, 1]
	s.line = 1
	s.mark = &"gavel"
	s.mood = &"law"
	m._mission_talk.loud = s
	_go(m, 0.5)
	t.check(_loud(m).size() == 2, "the mission's line and the one before it (%d)" % _loud(m).size())
	_kill(w)
	var most := 0
	var both := false
	for i in 60:
		_go(m, STEP)
		most = maxi(most, _loud(m).size())
		if m._grief.loud != null and _loud(m).size() == 2 \
				and _loud(m).any(func(item: TalkLayer.Item) -> bool: return item.talk == m._grief.loud.get_instance_id()) \
				and _loud(m).any(func(item: TalkLayer.Item) -> bool: return item.talk == s.get_instance_id()):
			both = true
	t.check(both, "a cry beside the mission's words: two out loud, one of them the cry")
	t.check(most == 2, "never more than two out loud (%d)" % most)
	m._mission_talk.loud = null
	await TM._end(t, m)


static func _folded_and_followed(t) -> void:
	var w: Dictionary = await _town(t)
	var m: Mission = w.m
	_kill(w)
	_until(m, func() -> bool: return m._grief.loud != null, 3.0)
	m._aim.pick(0)
	_go(m, 0.5)
	t.check(_bubbles(m).is_empty() and _tears(m).size() == 2, "a power aimed: marks and no bubble (%d, %d)" % [_bubbles(m).size(), _tears(m).size()])
	m._aim.unfocus()
	m._grief.clear()
	await TM._end(t, m)

	w = await _town(t)
	m = w.m
	var p: Person = w.p[1]
	_kill(w)
	p.mind = Person.Mind.FLEE  # walking: a mark, and no kneeling
	p._goal = p.ground_pos + Vector2(5.0, 0.0)
	(w.p[2] as Person).inside = true
	_go(m, 8.0)
	t.check(_tears(m).size() == 1, "one still to weep, one mark (%d)" % _tears(m).size())
	if _tears(m).size() == 1:
		var mark: TalkLayer.Item = _tears(m)[0]
		var before := mark.box.position
		var thoughts := m._talk_layer.thoughts
		m._talk_layer._since = 0.0
		p.ground_pos += Vector2(0.8, -0.8)
		p._sync_position()
		m._talk_layer.advance(0.02)
		t.check(m._talk_layer.thoughts == thoughts and mark.box.position != before,
			"the mark follows them between two thoughts (%s -> %s)" % [before, mark.box.position])
	await TM._end(t, m)


## `p` on their knees with their first line out loud and on the screen.
static func _weeps_aloud(m: Mission, p: Person) -> bool:
	var scene: MissionTalk.Scene = m._grief.loud
	return p.kept and scene != null and scene.people == [p] and not _loud(m).is_empty() \
		and m._grief._mourners[p.get_instance_id()].phase == Grief.FIRST


static func _weeping_and_comfort(t) -> void:
	var w: Dictionary = await _town(t, MissionBook.WARNING, 4)
	var m: Mission = w.m
	var mourner: Person = w.p[1]
	(w.p[2] as Person).profile.family = -1  # one mourner; the third stands near enough to answer
	(w.p[2] as Person).profile.work = Vector2.INF
	(w.p[2] as Person).profile.home = Vector2(500.0, 500.0)
	m._grief.comfort_chance = 1.0
	_kill(w)
	_go(m, 1.5)
	_settle(w)
	var weeps := _until(m, func() -> bool: return _weeps_aloud(m, mourner))
	t.check(weeps, "the mourner kneels and weeps out loud")
	if not weeps:
		await TM._end(t, m)
		return
	var scene: MissionTalk.Scene = m._grief.loud
	var first := scene.text()
	var answered := _until(m, func() -> bool: return scene.people.size() == 2 and m._grief.marks.has(scene), 12.0)
	t.check(answered, "somebody near answers")
	_go(m, 0.3)
	t.check(_bubbles(m).is_empty() and not _tears(m).is_empty(), "from afar a mark only (%d)" % _bubbles(m).size())
	m._bf.camera.zoom_to(1.2)
	m.look_at_ground(mourner.ground_pos)
	m._bf.camera.position.y -= 50.0  # below the banner that hangs over the middle of the screen
	for i in 4:
		await t.process_frame
	_go(m, 0.3)
	var words := _words_of(m, _bubbles(m)).map(func(line: String) -> String: return line.replace("\n", " "))
	t.check(words.has(scene.text()) and words.has(first), "close up, the answer and the weeping before it (%s)" % [words])
	await TM._end(t, m)


static func _restart_and_leaving(t) -> void:
	var errors := TM.Errors.new()
	OS.add_logger(errors)
	var w: Dictionary = await _town(t)
	var m: Mission = w.m
	_kneeling(t, w)
	var grief: Grief = m._grief
	var field: EnemyField = m._bf.ctx.field
	m.start(PackedStringArray(), 8)
	t.check(m._grief != null and m._grief != grief and _griefs(m).size() == 1, "a restart makes a new one, and leaves one")
	t.check(_heard(m._bf.ctx.field.enemy_killed) == 1 and (field == m._bf.ctx.field or _heard(field.enemy_killed) == 0),
		"with one ear on the new field")
	t.check(_all_stand(m) and m._grief.losses.is_empty(), "everybody stands and nobody is mourned")
	await t.process_frame
	t.check(not is_instance_valid(grief), "the old one is gone")
	await TM._end(t, m)

	for out_first: bool in [true, false]:
		w = await _town(t)
		m = w.m
		_kneeling(t, w)
		grief = m._grief
		field = m._bf.ctx.field
		var people: Array = [w.p[1], w.p[2]]
		if out_first:
			t.root.remove_child(m)  # leaves the tree with its town still there to be asked
		else:
			m._drop_talk()
		t.check(_heard(field.enemy_killed) == 0 and people.all(func(p: Person) -> bool: return not p.kept and p.acting < 0),
			"leaving: nothing listens and they stand (out of the tree first: %s)" % out_first)
		m.queue_free()
		await t.process_frame
		await t.process_frame
		t.check(not is_instance_valid(grief), "and grief is gone")
		City.use(&"aldermere")
	OS.remove_logger(errors)
	t.check(errors.seen.is_empty(), "no error line on the way (%d: %s)" % [errors.seen.size(), errors.seen.slice(0, 3)])


static func _next_act(t) -> void:
	var errors := TM.Errors.new()
	OS.add_logger(errors)
	var w: Dictionary = await _town(t, MissionBook.LONG_NIGHT)
	var m: Mission = w.m
	_kneeling(t, w)
	var grief: Grief = m._grief
	m.next_act(PackedStringArray())
	t.check(m._grief == grief and _griefs(m).size() == 1, "a later act keeps the one grief")
	t.check(_all_stand(m) and grief.loud == null and grief.marks.is_empty(), "nobody is left kneeling by the old act")
	t.check(not grief.losses.is_empty(), "and who was lost is still known")
	t.check(_heard(m._bf.ctx.field.enemy_killed) == 1 and m._talk_layer._grief == grief, "one ear still, and the new layer setup")
	t.check(grief.is_processing(), "and it runs")
	await TM._end(t, m)
	OS.remove_logger(errors)
	t.check(errors.seen.is_empty(), "no error line on the way (%d: %s)" % [errors.seen.size(), errors.seen.slice(0, 3)])


static func _ending(t) -> void:
	var w: Dictionary = await _town(t)
	var m: Mission = w.m
	_kneeling(t, w)
	m._grief.set_process(true)
	m._play_ending("time")
	t.check(_all_stand(m) and m._grief.loud == null and m._grief.marks.is_empty(), "the night ends: everybody stands")
	t.check(not m._grief.is_processing(), "and nobody kneels anew under the last line")
	await TM._end(t, m)


static func _options_box(t) -> void:
	var w: Dictionary = await _town(t)
	var m: Mission = w.m
	_kneeling(t, w)
	Settings.live_talk = false
	_go(m, 0.3)
	t.check(_all_stand(m) and m._grief.loud == null and m._grief.marks.is_empty() and _drawn(m).is_empty(),
		"the Options box off: everybody stands and nothing is drawn")
	Settings.live_talk = true
	await TM._end(t, m)
