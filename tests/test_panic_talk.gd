extends RefCounted
## Market Panic's answer to Mission Talk: who is who (MarketPanicDirector.talk_cast()), which moments are true and when, and that the answer
## only reads. The Festival stays silent.

const ClarityKit := preload("res://tests/clarity_kit.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
const Panic := preload("res://tests/test_market_panic.gd")

const MOMENTS: Array[StringName] = [&"fair", &"warden", &"waiting", &"on_way", &"more_come", &"some_ran", &"warden_gone", &"no_warden",
	&"relief"]
const ROLES: Array[StringName] = [&"goer", &"warden", &"waiting", &"fairgoer", &"newwarden", &"witness"]


static func run(t) -> void:
	t.check(MarketPanicDirector.TALK_MOMENTS == MOMENTS, "the director's moments are the table's")
	t.check(MarketPanicDirector.TALK_ROLES == ROLES, "the director's roles are the table's")
	t.check(FestivalDirector.new().talk_rows() == [], "the Festival says nothing")
	_start(t)
	_goers(t)
	_crowds(t)
	_wardens(t)
	_read_only(t)
	Person.frame_no = -1


static func _cast(d: MarketPanicDirector, eye := Vector2.INF) -> TalkCast:
	var c := TalkCast.new()
	c.eye = eye
	d.talk_cast(c)
	return c


static func _is(d: MarketPanicDirector, moment: StringName) -> bool:
	return _cast(d).now.get(moment, false)


static func _has(d: MarketPanicDirector, role: StringName, who: Variant) -> bool:
	return (_cast(d).people.get(role, []) as Array).has(who)


static func _size(d: MarketPanicDirector, role: StringName) -> int:
	return (_cast(d).people.get(role, []) as Array).size()


static func _kill(s: Dictionary, p: Person) -> void:
	(s.crowd as Crowd)._field.kill(p, &"doom")


## Each way out of `role` takes `p` alone out of it; one that can be undone puts him back. Then he dies, then his body is freed. `more` adds
## ways, or replaces one: name -> [do, undo].
static func _ways_out(t, s: Dictionary, role: StringName, p: Person, more := {}) -> void:
	var d: MarketPanicDirector = s.d
	var was := p.ground_pos
	var ways := {
		"indoors": [func() -> void: p.inside = true, func() -> void: p.inside = false],
		"past the walls": [func() -> void: Kit.arrive(p, ClarityKit.outside_point(was)), func() -> void: Kit.arrive(p, was)],
	}
	ways.merge(more, true)
	var all := _size(d, role)
	for way: String in ways:
		t.check(_has(d, role, p), "%s: holds it before (%s)" % [role, way])
		(ways[way][0] as Callable).call()
		t.check(not _has(d, role, p) and _size(d, role) == all - 1, "%s %s: not" % [role, way])
		(ways[way][1] as Callable).call()
	_kill(s, p)
	t.check(not _has(d, role, p) and _size(d, role) == all - 1, "%s dead: not" % role)
	Kit.free_body(s, p)
	t.check(_size(d, role) == all - 1, "%s freed: skipped, no error" % role)


## The first crowd stands at its spots and talks.
static func _arrive(s: Dictionary) -> void:
	var d: MarketPanicDirector = s.d
	for v: Variant in d.waves[0]:
		Kit.arrive(v as Person, d._spots[(v as Person).get_instance_id()])
	Kit.run_for(s, MarketPanicDirector.TICK * 2.0)


static func _start(t) -> void:
	var s := Panic._world()
	var d: MarketPanicDirector = s.d
	Kit.run_for(s, 1.0)
	var c := _cast(d)
	var true_now := c.now.keys()
	true_now.sort()
	var want: Array = [&"on_way", &"waiting", &"warden"]
	want.sort()
	t.check(true_now == want, "at the start: on the way, waiting, warden and nothing else (%s)" % [true_now])
	t.check(d.talk_rows() == PanicScenes.ROWS, "its words are Market Panic's")
	# (the first crowd stands nearest the fountain: some of it may be at its spots already)
	t.check(_size(d, &"warden") == 3 and _size(d, &"fairgoer") + _size(d, &"goer") == 11 and _size(d, &"fairgoer") > 0 and _size(d, &"waiting") == 33
		and not c.people.has(&"newwarden"), "three wardens, a crowd walking, three waiting (%d %d %d)" % [
		_size(d, &"warden"), _size(d, &"fairgoer"), _size(d, &"waiting")])
	t.check(c.places == [d.heart] and c.voices.is_empty(), "danger is feared for the fair's heart")
	var eye: Vector2 = d.sources[2]
	t.check((_cast(d, eye).near.get(&"bystander") as Vector2).distance_to(eye) < 2.0, "the street nearest the eye")
	Kit.done(s)


static func _goers(t) -> void:
	var s := Panic._world()
	var d: MarketPanicDirector = s.d
	Kit.run_for(s, 1.0)
	var comer := _cast(d).people[&"fairgoer"][0] as Person
	var duty := comer.mind
	_ways_out(t, s, &"fairgoer", comer, {
		"broken": [func() -> void: d._broke[comer] = true, func() -> void: d._broke.erase(comer)],
		"not on duty": [func() -> void: comer.mind = Person.Mind.CALM, func() -> void: comer.mind = duty]})
	Kit.done(s)
	s = Panic._world()
	d = s.d
	_arrive(s)
	t.check(_is(d, &"fair") and not _is(d, &"on_way") and _size(d, &"goer") == 11 and _size(d, &"fairgoer") == 0, "arrived: the fair")
	var p := d.waves[0][0] as Person
	p.inside = true
	t.check(not _has(d, &"goer", p), "indoors: not")
	p.inside = false
	var was := p.ground_pos
	Kit.arrive(p, ClarityKit.outside_point(was))
	t.check(not _has(d, &"goer", p), "past the walls: not")
	Kit.arrive(p, was)
	d._broke[p] = true
	t.check(not _has(d, &"goer", p), "one who broke: not")
	d._broke.erase(p)
	d._arrived.erase(p.get_instance_id())
	t.check(not _has(d, &"goer", p) and not _has(d, &"fairgoer", p), "strolling to a new spot: neither arrived nor coming")
	for v: Variant in d.waves[0]:
		(v as Person).chat_at = Vector2.INF
	(d.waves[0][1] as Person).chat_at = Vector2.ONE
	(d.waves[0][2] as Person).chat_at = Vector2.ZERO
	t.check(not _is(d, &"fair"), "one who talks in each group: no fair talk")
	(d.waves[0][2] as Person).chat_at = Vector2.ONE
	t.check(_is(d, &"fair"), "two of one group talk")
	Kit.free_body(s, p)
	t.check(_size(d, &"goer") == 10, "a freed goer is skipped, no error")
	var w := d.waves[1][0] as Person
	w.inside = true
	t.check(not _has(d, &"waiting", w), "a waiting one indoors: not")
	w.inside = false
	Kit.free_body(s, w)
	t.check(_size(d, &"waiting") == 32, "a freed waiting one is skipped")
	Kit.done(s)


static func _crowds(t) -> void:
	var s := Panic._world()
	var d: MarketPanicDirector = s.d
	_arrive(s)
	t.check(not _is(d, &"more_come") and not _is(d, &"some_ran"), "nothing yet")
	for i in 3:
		_kill(s, d.waves[0][i])
	t.check(not _is(d, &"some_ran"), "three: not yet")
	_kill(s, d.waves[0][3])
	t.check(_is(d, &"some_ran"), "four gone")
	d._send_wave(1)
	Kit.run_for(s, 1.0)
	t.check(_is(d, &"more_come") and _is(d, &"on_way") and _size(d, &"waiting") == 22 and _size(d, &"fairgoer") > 0, "the second crowd sets out")
	for v: Variant in d.waves[1]:
		_kill(s, v)
	t.check(not _is(d, &"more_come"), "nobody left of it")
	d._send_wave(2)
	d._send_wave(3)
	for v: Variant in d.goers:
		if MissionDirector._alive(v):
			_kill(s, v)
	t.check(d.broken() and not _is(d, &"some_ran") and not _is(d, &"fair") and not _cast(d).people.has(&"goer"), "the fair scattered")
	t.check(_cast(d).near.has(&"bystander"), "and there is a street to talk of it in")
	Kit.done(s)

	s = Panic._world()
	d = s.d
	for v: Variant in d.waves[1]:
		_kill(s, v)
	Kit.run_for(s, 1.0)
	t.check(not _is(d, &"more_come"), "a second crowd struck while it waited never comes")
	Kit.done(s)


static func _wardens(t) -> void:
	var s := Panic._world()
	var d: MarketPanicDirector = s.d
	Kit.run_for(s, 1.0)
	var w := d.wards[0]
	var a := w.man as Person
	t.check(_is(d, &"warden") and not _is(d, &"warden_gone") and not _is(d, &"no_warden") and not _is(d, &"relief"), "three on guard")
	Kit.arrive(a, w.post + Vector2(6.0, 0.0))
	t.check(_is(d, &"warden_gone") and not _has(d, &"warden", a) and _is(d, &"warden"), "one away from his post")
	Kit.arrive(a, w.post)
	a.inside = true
	t.check(not _has(d, &"warden", a), "indoors: not on guard")
	a.inside = false
	Kit.free_body(s, a)
	t.check(_is(d, &"warden_gone") and _size(d, &"warden") == 2 and not _is(d, &"relief"), "one freed: gone, no error")
	Kit.run_for(s, HarvestDirector.RELIEF_AFTER + MarketPanicDirector.TICK + Panic.DT)
	var fresh := w.man as Person
	t.check(not _is(d, &"relief") and not _has(d, &"newwarden", fresh), "a relief on his way is not there yet")
	Kit.arrive(fresh, w.post)
	Kit.run_for(s, MarketPanicDirector.TICK * 2.0)
	t.check(_is(d, &"relief") and _has(d, &"newwarden", fresh) and _has(d, &"warden", fresh) and _size(d, &"newwarden") == 1,
		"at the post: the new warden")
	t.check(_is(d, &"warden_gone"), "the first one is still gone")
	var post := w.post
	var beyond := ClarityKit.outside_point(post)
	# (the post goes past the walls with him, so that the walls shut him out, not the distance from it)
	_ways_out(t, s, &"newwarden", fresh, {"past the walls": [
		func() -> void:
			w.post = beyond
			Kit.arrive(fresh, beyond),
		func() -> void:
			w.post = post
			Kit.arrive(fresh, post)]})
	for ward in d.wards:
		if is_instance_valid(ward.man):  # (the new warden's body is freed)
			_kill(s, ward.man as Person)
	t.check(_is(d, &"no_warden") and not _is(d, &"warden") and not _is(d, &"relief") and not _cast(d).people.has(&"warden"), "none on guard")
	Kit.done(s)


static func _private(d: Object) -> Array:
	var out := []
	for p: Dictionary in d.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			out.append([p.name, str(d.get(p.name))])
	return out


static func _tag_texts(d: MissionDirector) -> Array:
	return d.tags().map(func(m: MapTag) -> String: return "%s %s" % [m.label, m.at])


static func _read_only(t) -> void:
	var s := Panic._world()
	var d: MarketPanicDirector = s.d
	_arrive(s)
	var vars := _private(d)
	var tags := _tag_texts(d)
	var before := ClarityKit.snapshot(s)
	for k in 200:
		d.talk_cast(TalkCast.new())
	t.check(vars.size() > 10 and _private(d) == vars, "200 asks change no variable of the director")
	t.check(_tag_texts(d) == tags and ClarityKit.snapshot(s) == before, "nor its tags or the world")
	Kit.done(s)
