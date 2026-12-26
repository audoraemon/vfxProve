extends RefCounted
## The Three Omens' answer to Mission Talk: which moments are true and when, who holds each role, that the people of one scene are of one
## crowd (the one nearest the eye), and that the answer only reads. The world is test_three_omens.gd's.

const Omens := preload("res://tests/test_three_omens.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
const Tier2Kit := preload("res://tests/tier2_kit.gd")

const MOMENTS: Array[StringName] = [&"sermon", &"late", &"explain", &"first", &"second", &"no_priest", &"priest_lost", &"coming",
	&"two_priests", &"alone", &"judged", &"tolled"]
const ROLES: Array[StringName] = [&"priest", &"people", &"explainer", &"believer", &"beaten", &"flock", &"newpriest", &"lonely",
	&"shocked", &"witness"]


static func run(t) -> void:
	_lists(t)
	_start(t)
	_eye(t)
	_late(t)
	_explain(t)
	_believe(t)
	_priest_gone(t)
	_priest_lost(t)
	_late_priest(t)
	_two_priests(t)
	_alone(t)
	_judged(t)
	_freed_bodies(t)
	_read_only(t)
	Person.frame_no = -1


static func _cast(d: OmensDirector, eye := Vector2.INF) -> TalkCast:
	var c := TalkCast.new()
	c.eye = eye
	d.talk_cast(c)
	return c


static func _is(d: OmensDirector, moment: StringName, eye := Vector2.INF) -> bool:
	return _cast(d, eye).now.get(moment, false)


static func _got(d: OmensDirector, role: StringName, eye := Vector2.INF) -> Array:
	return _cast(d, eye).people.get(role, [])


## Whether exactly the people of `want` hold `role`.
static func _holds(d: OmensDirector, role: StringName, want: Array, eye := Vector2.INF) -> bool:
	var got := _got(d, role, eye)
	return got.size() == want.size() and want.all(func(one: Variant) -> bool: return got.has(one))


static func _world() -> Dictionary:
	var s := Omens._world(0)
	Tier2Kit.run(s, 0.6)
	return s


static func _lists(t) -> void:
	t.check(OmensDirector.TALK_MOMENTS == MOMENTS, "the director's moments are the table's")
	t.check(OmensDirector.TALK_ROLES == ROLES, "the director's roles are the table's")
	var d := OmensDirector.new()
	t.check(d.talk_rows() == OmensScenes.ROWS, "its words are OmensScenes'")


static func _start(t) -> void:
	var s := _world()
	var d := Omens._d(s)
	var c := _cast(d)
	t.check(c.now.keys() == [&"sermon"], "at the start: the sermon and nothing else (%s)" % [c.now.keys()])
	t.check(_holds(d, &"priest", [d.priests[0][0]]) and _holds(d, &"people", d.crowds[0]), "the first crowd's priest and its twelve")
	t.check(c.people.keys() == [&"priest", &"people"] and c.voices.is_empty(), "no other role, no voice (%s)" % [c.people.keys()])
	t.check(c.places == d.spots, "danger is feared at the three spots")
	var p := d.priests[0][0] as Person
	var one := d.crowds[0][0] as Person
	var stand := one.ground_pos
	Kit.arrive(one, stand + Vector2(OmensDirector.ARRIVE + 0.3, 0.0))
	t.check(_got(d, &"people").size() == 11, "one away from his stand is not one of the listeners")
	Kit.arrive(one, stand)
	one.inside = true
	t.check(not _got(d, &"people").has(one), "nor one indoors")
	one.inside = false
	Kit.arrive(one, ClarityKit.outside_point(stand))
	t.check(not _got(d, &"people").has(one), "nor one outside the walls")
	Kit.arrive(one, stand)
	(s.crowd as Crowd)._field.kill(one, &"fire")
	t.check(_got(d, &"people").size() == 11, "nor a dead one")
	p.inside = true
	t.check(_holds(d, &"priest", [d.priests[1][0]]), "a priest indoors: the next crowd's sermon is followed")
	p.inside = false
	for i in 3:
		(d.priests[i][0] as Person).inside = true
	t.check(not _is(d, &"sermon") and _got(d, &"priest").is_empty() and _got(d, &"people").is_empty(), "no priest at his place: no sermon")
	ClarityKit.done(s)


static func _eye(t) -> void:
	var s := _world()
	var d := Omens._d(s)
	for i in 3:
		t.check(_holds(d, &"priest", [d.priests[i][0]], d.spots[i]) and _holds(d, &"people", d.crowds[i], d.spots[i]),
			"the crowd nearest the eye, priest and listeners (%d)" % i)
	ClarityKit.done(s)


static func _late(t) -> void:
	var s := _world()
	var d := Omens._d(s)
	d.timeline._elapsed = OmensDirector.SERMON_END - OmensDirector.TALK_LATE - 0.5
	t.check(not _is(d, &"late"), "more than 45 s left: not late")
	d.timeline._elapsed = OmensDirector.SERMON_END - OmensDirector.TALK_LATE
	t.check(_is(d, &"late") and _is(d, &"sermon"), "45 s left: late")
	d.timeline._elapsed = OmensDirector.SERMON_END
	t.check(not _is(d, &"late") and not _is(d, &"sermon") and not _got(d, &"priest").is_empty(),
		"the sermon over: neither, and the priest can still close it")
	ClarityKit.done(s)


static func _explain(t) -> void:
	var s := _world()
	var d := Omens._d(s)
	t.check(not _is(d, &"explain") and _got(d, &"explainer").is_empty(), "nobody explains yet")
	d._explain[2] = {"left": OmensDirector.EXPLAIN_SECONDS, "e": {}, "plate": true}
	var c := _cast(d, d.spots[0])
	t.check(c.now.get(&"explain", false) and _holds(d, &"explainer", [d.priests[2][0]], d.spots[0])
		and _holds(d, &"people", d.crowds[2], d.spots[0]), "the explaining crowd takes the sermon's roles, whatever the eye")
	d._explain[2].plate = false
	t.check(not _is(d, &"explain"), "no plate shows: no explanation")
	d._explain[2].plate = true
	(d.priests[2][0] as Person).sleep(3.0)
	t.check(not _is(d, &"explain") and _got(d, &"explainer").is_empty(), "a sleeping priest explains nothing")
	(d.priests[2][0] as Person).wake()
	d._explain[2] = {}
	t.check(not _is(d, &"explain"), "done")
	ClarityKit.done(s)


static func _believe(t) -> void:
	var s := _world()
	var d := Omens._d(s)
	t.check(not _is(d, &"first") and not _is(d, &"second") and _got(d, &"believer").is_empty() and _got(d, &"beaten").is_empty(),
		"nobody believes")
	Omens._believe(d, 1, &"madness")
	var c := _cast(d)
	t.check(c.now.get(&"first", false) and not c.now.get(&"second", false), "one believes: first")
	t.check(_holds(d, &"believer", d.crowds[1]) and _holds(d, &"beaten", [d.priests[1][0]]), "its people, and its priest beaten")
	t.check(_holds(d, &"priest", [d.priests[0][0]]) and not _got(d, &"people").has(d.crowds[1][0]) and c.places.size() == 2,
		"a believing crowd has no sermon and no place to fear for")
	var p := d.priests[1][0] as Person
	p.mind = Person.Mind.CONFUSED
	t.check(_got(d, &"beaten").is_empty(), "a confused priest argues with nobody")
	p.mind = Person.Mind.DUTY
	p.inside = true
	t.check(_got(d, &"beaten").is_empty(), "nor one indoors")
	p.inside = false
	var one := d.crowds[1][0] as Person
	one.inside = true
	t.check(not _got(d, &"believer").has(one) and _got(d, &"believer").size() == 11, "a believer indoors says nothing")
	one.inside = false
	Omens._believe(d, 2, &"sleep")
	t.check(_is(d, &"second") and _is(d, &"first"), "two believe: second")
	t.check(_holds(d, &"believer", d.crowds[2], d.spots[2]) and _holds(d, &"beaten", [d.priests[2][0]], d.spots[2]),
		"the believers nearest the eye")
	Omens._believe(d, 0, &"death")
	t.check(not _is(d, &"sermon") and _got(d, &"priest").is_empty() and _got(d, &"people").is_empty(), "all believe: no sermon")
	ClarityKit.done(s)


static func _priest_gone(t) -> void:
	var s := _world()
	var d := Omens._d(s)
	var first := d.priests[1][0] as Person
	t.check(not _is(d, &"no_priest") and not _is(d, &"coming") and _got(d, &"flock").is_empty(), "every crowd has its priest")
	(s.crowd as Crowd)._field.kill(first, &"doom")
	t.check(_is(d, &"no_priest") and _holds(d, &"flock", d.crowds[1]), "killed: no priest, and its people are the flock")
	Tier2Kit.run(s, 0.3)
	var next := d.priests[1][0] as Person
	t.check(next != first and next.inside and _is(d, &"no_priest") and not _is(d, &"coming") and _got(d, &"newpriest").is_empty(),
		"the new one waits in the Temple: still none")
	d._bring_out(next, d.lantern_door())
	next.go_duty(d.post_of(next))
	t.check(_is(d, &"coming") and _holds(d, &"newpriest", [next]) and _is(d, &"no_priest"), "out of doors he is coming")
	next.sleep(3.0)
	t.check(not _is(d, &"coming"), "asleep he does not walk")
	next.wake()
	Kit.arrive(next, d.spots[1] + Vector2(1.0, 0.0))
	next.go_duty(d.post_of(next))
	t.check(_is(d, &"coming") and not _got(d, &"priest", d.spots[1]).has(next), "inside the circle but not arrived: not preaching yet")
	d._arrive_now(next)
	t.check(not _is(d, &"coming") and not _is(d, &"no_priest") and _holds(d, &"priest", [next], d.spots[1]), "arrived: he preaches")
	# A second loss: no third priest.
	(s.crowd as Crowd)._field.kill(next, &"doom")
	Tier2Kit.run(s, 0.3)
	t.check((d.priests[1] as Array).is_empty() and _is(d, &"no_priest"), "lost again: nobody comes")
	Omens._believe(d, 1, &"death")
	t.check(not _is(d, &"no_priest") and _got(d, &"flock").is_empty(), "a believing crowd wants no priest")
	ClarityKit.done(s)


static func _priest_lost(t) -> void:
	var s := _world()
	var d := Omens._d(s)
	var p := d.priests[2][0] as Person
	for mind: Person.Mind in OmensDirector.TALK_LOST:
		p.mind = mind
		t.check(_is(d, &"priest_lost") and _holds(d, &"flock", d.crowds[2]) and not _is(d, &"no_priest"), "not his own man (%d)" % mind)
	p.state = DummyEnemy.State.PULLED
	t.check(not _is(d, &"priest_lost") and not _is(d, &"no_priest"), "lifted: neither moment")
	p.state = DummyEnemy.State.WANDER
	for mind: Person.Mind in [Person.Mind.ASLEEP, Person.Mind.COMPELLED]:
		p.mind = mind
		t.check(not _is(d, &"priest_lost") and not _is(d, &"no_priest"), "asleep or compelled: neither moment (%d)" % mind)
	Kit.arrive(p, d.spots[2] + Vector2(OmensDirector.CIRCLE + 1.0, 0.0))
	t.check(not _is(d, &"priest_lost") and not _is(d, &"no_priest"), "far from his post: not this moment")
	Kit.arrive(p, d.spots[2])
	p.inside = true
	t.check(not _is(d, &"priest_lost"), "nor indoors")
	p.inside = false
	p.mind = Person.Mind.DUTY
	t.check(not _is(d, &"priest_lost") and _got(d, &"flock").is_empty(), "his own man again")
	ClarityKit.done(s)


## A priest who reaches a crowd that already believes never preached to it.
static func _late_priest(t) -> void:
	# A replacement who walks in after the belief.
	var s := _world()
	var d := Omens._d(s)
	(s.crowd as Crowd)._field.kill(d.priests[1][0] as Person, &"doom")
	Tier2Kit.run(s, 0.3)
	var next := d.priests[1][0] as Person
	Omens._believe(d, 1, &"madness")
	t.check(_got(d, &"beaten").is_empty(), "still in the Temple: not beaten")
	d._bring_out(next, d.lantern_door())
	Kit.arrive(next, d.post_of(next))
	Tier2Kit.run(s, 0.6)
	t.check(not d.is_coming(next) and _got(d, &"beaten").is_empty() and not _got(d, &"newpriest").has(next), "walked in late: not beaten")
	ClarityKit.done(s)
	# The bell's second priest: the one who did preach there still is beaten.
	s = _world()
	d = Omens._d(s)
	var lw := LanternWatch.new().setup(s.rules, s.crowd, s.town, null, LanternWatch.KIND_OMEN)
	(s.rules as Rules).lantern = lw
	var first := d.priests[0][0] as Person
	lw.on_toll()
	var second := d.priests[0][1] as Person
	Omens._believe(d, 0, &"death")
	d._bring_out(second, d.lantern_door())
	Kit.arrive(second, d.post_of(second))
	Tier2Kit.run(s, 0.6)
	t.check(not d.is_coming(second) and _holds(d, &"beaten", [first]), "by the bell, after the belief: only the first is beaten")
	ClarityKit.done(s)
	# Arrived before the belief: he preached there.
	s = _world()
	d = Omens._d(s)
	lw = LanternWatch.new().setup(s.rules, s.crowd, s.town, null, LanternWatch.KIND_OMEN)
	(s.rules as Rules).lantern = lw
	lw.on_toll()
	second = d.priests[0][1] as Person
	d._arrive_now(second)
	Omens._believe(d, 0, &"death")
	t.check(_holds(d, &"beaten", d.priests[0]), "arrived before it: both are beaten")
	ClarityKit.done(s)


static func _two_priests(t) -> void:
	var s := _world()
	var d := Omens._d(s)
	var lw := LanternWatch.new().setup(s.rules, s.crowd, s.town, null, LanternWatch.KIND_OMEN)
	(s.rules as Rules).lantern = lw
	t.check(not _is(d, &"tolled") and not _is(d, &"two_priests"), "no bell, one priest each")
	lw.on_toll()
	Tier2Kit.run(s, 0.3)
	t.check(_is(d, &"tolled"), "the bell: tolled")
	var second := d.priests[0][1] as Person
	if second.inside:
		d._bring_out(second, d.lantern_door())
		second.go_duty(d.post_of(second))
	t.check(_is(d, &"coming") and _got(d, &"newpriest").has(second) and not _is(d, &"two_priests"), "the second walks: coming, not two yet")
	d._arrive_now(second)
	t.check(_is(d, &"two_priests") and _holds(d, &"priest", d.priests[0]), "both at their places: two priests, both hold the role")
	second.inside = true
	t.check(not _is(d, &"two_priests") and _got(d, &"priest").size() == 1, "one indoors: one priest")
	second.inside = false
	Kit.free_body(s, second)
	t.check(not _is(d, &"two_priests") and _got(d, &"priest").size() == 1, "one freed: one priest")
	ClarityKit.done(s)


static func _alone(t) -> void:
	var s := _world()
	var d := Omens._d(s)
	t.check(not _is(d, &"alone") and _got(d, &"lonely").is_empty(), "nobody is alone")
	var far := d.spots[0] + Vector2(0.0, OmensDirector.CIRCLE + 2.0)
	for k in range(3, 12):
		Kit.arrive(d.crowds[0][k], far)
	t.check(_is(d, &"alone") and _holds(d, &"lonely", [d.priests[0][0]]), "three left: the priest is lonely")
	t.check(_holds(d, &"priest", [d.priests[1][0]], d.spots[0]), "and the sermon followed is one that has listeners")
	Kit.arrive(d.crowds[0][3], d.spots[0] + Vector2(1.0, 0.0))
	t.check(not _is(d, &"alone"), "four near: not alone")
	Kit.arrive(d.crowds[0][3], far)
	(d.priests[0][0] as Person).inside = true
	t.check(not _is(d, &"alone") and _got(d, &"lonely").is_empty(), "no priest at his place: nobody is lonely")
	ClarityKit.done(s)


static func _judged(t) -> void:
	var s := _world()
	var d := Omens._d(s)
	t.check(not _is(d, &"judged") and _got(d, &"shocked").is_empty(), "nobody is shocked")
	d._judged[2] = d.clock()
	t.check(_is(d, &"judged") and _holds(d, &"shocked", d.crowds[2], d.spots[0]), "the crowd that saw it, whatever the eye")
	var one := d.crowds[2][0] as Person
	one.inside = true
	t.check(not _got(d, &"shocked").has(one), "not one indoors")
	one.inside = false
	d._clock += OmensDirector.JUDGED_SHOW + 0.1
	t.check(not _is(d, &"judged") and _got(d, &"shocked").is_empty(), "the ?! gone: over")
	ClarityKit.done(s)


static func _freed_bodies(t) -> void:
	var s := _world()
	var d := Omens._d(s)
	Kit.free_body(s, d.crowds[0][0])
	Kit.free_body(s, d.priests[0][0])
	t.check(_is(d, &"no_priest") and _got(d, &"flock").size() == 11 and _holds(d, &"priest", [d.priests[1][0]]),
		"a freed priest and listener: skipped")
	Omens._believe(d, 1, &"death")
	Kit.free_body(s, d.crowds[1][0])
	Kit.free_body(s, d.priests[1][0])
	d._judged[1] = d.clock()
	t.check(_got(d, &"believer").size() == 11 and _got(d, &"beaten").is_empty() and _got(d, &"shocked").size() == 11,
		"a freed believer and his beaten priest too")
	ClarityKit.done(s)


## Everything the director holds that a read could change, as text.
static func _private(d: OmensDirector) -> Dictionary:
	var out := {}
	for p: Dictionary in d.get_property_list():
		var name := String(p.name)
		if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE and name.begins_with("_"):
			out[name] = str(d.get(name))
	return out


static func _read_only(t) -> void:
	var s := _world()
	var d := Omens._d(s)
	Omens._believe(d, 2, &"madness")
	(s.crowd as Crowd)._field.kill(d.priests[1][0] as Person, &"doom")
	Tier2Kit.run(s, 0.3)
	var vars := _private(d)
	var report := str(d.report())
	var tags := d.tags().map(func(m: MapTag) -> String: return m.label)
	var before := ClarityKit.snapshot(s)
	var events := d.witness_log.events().size()
	for k in 200:
		d.talk_cast(TalkCast.new())
	t.check(vars.size() > 10 and _private(d) == vars, "200 asks change no variable of the director")
	t.check(str(d.report()) == report and d.tags().map(func(m: MapTag) -> String: return m.label) == tags, "nor its report or tags")
	t.check(ClarityKit.snapshot(s) == before and d.witness_log.events().size() == events, "nor the world")
	ClarityKit.done(s)
