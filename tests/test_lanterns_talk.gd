extends RefCounted
## Broken Lanterns' answer to Mission Talk: who is who (BrokenLanternsDirector.talk_cast()), which moments are true and when, and that the
## answer only reads. The world is test_broken_lanterns.gd's.

const Lanterns := preload("res://tests/test_broken_lanterns.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")

const MOMENTS: Array[StringName] = [&"round", &"broken", &"hurry", &"relit", &"drained_one", &"praying", &"last_light", &"knights",
	&"guarding", &"passed", &"no_bearer"]
const ROLES: Array[StringName] = [&"bearer", &"acolyte", &"praying", &"kneeler", &"knight", &"witness"]


static func run(t) -> void:
	t.check(BrokenLanternsDirector.TALK_MOMENTS == MOMENTS, "the director's moments are the table's")
	t.check(BrokenLanternsDirector.TALK_ROLES == ROLES, "the director's roles are the table's")
	_start(t)
	_shrines(t)
	_vigil(t)
	_prayers(t)
	_knights(t)
	_last(t)
	_read_only(t)
	Person.frame_no = -1


static func _cast(d: BrokenLanternsDirector, eye := Vector2.INF) -> TalkCast:
	var c := TalkCast.new()
	c.eye = eye
	d.talk_cast(c)
	return c


static func _is(d: BrokenLanternsDirector, moment: StringName) -> bool:
	return _cast(d).now.get(moment, false)


## Whether exactly the people of `want` hold `role`.
static func _holds(d: BrokenLanternsDirector, role: StringName, want: Array) -> bool:
	var got: Array = _cast(d).people.get(role, [])
	if got.size() != want.size():
		return false
	for one: Variant in want:
		if not got.has(one):
			return false
	return true


static func _has(d: BrokenLanternsDirector, role: StringName, who: Variant) -> bool:
	return (_cast(d).people.get(role, []) as Array).has(who)


static func _kill(s: Dictionary, p: Person) -> void:
	(s.crowd as Crowd)._field.kill(p, &"doom")


static func _size(d: BrokenLanternsDirector, role: StringName) -> int:
	return (_cast(d).people.get(role, []) as Array).size()


## Each way out of `role` takes `p` alone out of it; one that can be undone puts him back. Then he dies, then his body is freed. `more` adds
## ways, or replaces one: name -> [do, undo].
static func _ways_out(t, s: Dictionary, d: BrokenLanternsDirector, role: StringName, p: Person, more := {}) -> void:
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


static func _start(t) -> void:
	var s := Lanterns._setup()
	var d: BrokenLanternsDirector = s.d
	Lanterns._run(s, 1.0)
	var c := _cast(d)
	t.check(c.now.keys() == [&"round"], "at the start: the round and nothing else (%s)" % [c.now.keys()])
	t.check(d.talk_rows() == LanternsScenes.ROWS, "its words are the Lanterns'")
	t.check(_holds(d, &"bearer", [d.vigil.bearer]) and _holds(d, &"acolyte", d.vigil.acolytes), "the flame-bearer and two acolytes")
	t.check(not c.people.has(&"praying") and not c.people.has(&"knight") and not c.people.has(&"kneeler") and c.voices.is_empty(),
		"nobody prays, no Knight, no voice")
	t.check(c.places.size() == 6 and c.places.has(d.shrines[0].center()), "danger is feared for the six shrines")
	var eye := d.relight_point(d.shrines[3])
	c = _cast(d, eye)
	t.check(c.near.get(&"witness") == eye and c.near.get(&"bystander") == eye, "witness and bystanders by the standing shrine nearest the eye")
	var b := d.vigil.bearer
	b.inside = true
	t.check(not _is(d, &"round") and not _cast(d).people.has(&"bearer"), "indoors: no bearer, no round")
	b.inside = false
	var was := b.ground_pos
	Kit.arrive(b, ClarityKit.outside_point(was))
	t.check(not _is(d, &"round") and not _cast(d).people.has(&"bearer"), "past the walls: no bearer")
	Kit.arrive(b, was)
	var mind := b.mind
	b.mind = Person.Mind.PANIC
	t.check(not _is(d, &"round"), "running: he walks no round")
	b.mind = mind
	_ways_out(t, s, d, &"acolyte", d.vigil.acolytes[0])
	Lanterns._done(s)


static func _shrines(t) -> void:
	var s := Lanterns._setup()
	var d: BrokenLanternsDirector = s.d
	Lanterns._away(d)
	Lanterns._run(s, 1.0)
	var sh := d.shrines[1]
	Lanterns._break(sh)
	var c := _cast(d, d.relight_point(d.shrines[4]))
	t.check(c.now.get(&"broken", false) and not c.now.get(&"round", false) and not c.now.get(&"drained_one", false),
		"a shrine breaks: broken, no round, none drained")
	t.check(c.near.get(&"bystander") == d.relight_point(sh), "the bystanders stand by the broken one, wherever the eye is")
	t.check(c.now.get(&"hurry", false) == (d.vigil.detour != Vector2.INF) and c.now.get(&"hurry", false), "the bearer hurries to it")
	Kit.arrive(d.vigil.bearer, d.relight_point(sh))
	Lanterns._run(s, Lanterns.DT * 2.0)
	t.check(_is(d, &"relit") and not _is(d, &"broken") and not _is(d, &"hurry"), "relit: said, and nothing is broken")
	Lanterns._away(d)
	Lanterns._break(sh)
	t.check(not _is(d, &"relit") and _is(d, &"broken"), "broken again: it is not lit")
	Lanterns._run(s, BrokenLanternsDirector.DRAIN_SECONDS + 1.0)
	t.check(_is(d, &"drained_one") and not _is(d, &"broken") and not _is(d, &"hurry"), "drained: drained_one, nothing broken")
	var two := d.shrines[2]
	Lanterns._break(two)
	c = _cast(d, d.relight_point(two))
	t.check(c.near.get(&"bystander") == d.relight_point(sh), "with one drained the bystanders stand by a drained one")
	t.check(c.places.size() == 4 and not c.places.has(sh.center()), "danger for the standing four")
	for other in d.standing_shrines():
		Lanterns._break(other)
	c = _cast(d)
	t.check(not c.near.has(&"witness") and c.places.is_empty(), "no shrine stands: no witness sought")
	Kit.arrive(d.vigil.bearer, d.temple_door)
	t.check(_cast(d).people.has(&"bearer"), "with time left the bearer is cast, none standing or not")
	(s.rules as Rules).time_left = 0.0
	t.check(not _cast(d).people.has(&"bearer"), "at dawn with none standing the bearer says nothing of a light")
	Lanterns._done(s)


static func _vigil(t) -> void:
	var s := Lanterns._setup()
	var d: BrokenLanternsDirector = s.d
	Lanterns._run(s, 1.0)
	var first := d.vigil.bearer
	t.check(not _is(d, &"passed") and not _is(d, &"no_bearer"), "the first bearer carries it")
	_kill(s, first)
	t.check(not _cast(d).people.has(&"bearer") and not _is(d, &"no_bearer"), "dead, before an acolyte takes it: no bearer yet")
	Lanterns._run(s, 1.0)
	t.check(_is(d, &"passed") and _holds(d, &"bearer", [d.vigil.bearer]) and d.vigil.bearer != first, "an acolyte carries the flame")
	t.check(not _has(d, &"acolyte", d.vigil.bearer), "and is no acolyte any more")
	for p in d.vigil.walkers():
		Kit.free_body(s, p)
	t.check(_is(d, &"no_bearer") and not _is(d, &"passed") and not _cast(d).people.has(&"bearer") and not _cast(d).people.has(&"acolyte"),
		"all three gone, freed: nobody carries it, no error")
	Lanterns._run(s, 1.0)
	t.check(_is(d, &"no_bearer") and not _is(d, &"round"), "and so it stays")
	Lanterns._done(s)


static func _prayers(t) -> void:
	var s := Lanterns._setup()
	var d: BrokenLanternsDirector = s.d
	Lanterns._away(d)
	Lanterns._run(s, 1.0)
	Lanterns._break(d.shrines[0])
	t.check(not d.praying.is_empty() and not _is(d, &"praying"), "sent to pray, on their way: nobody prays yet")
	for k: Variant in d.praying.keys():
		Kit.arrive(k as Person, d.praying[k][1])
	t.check(_is(d, &"praying") and _holds(d, &"praying", d.praying.keys()), "at their places they pray")
	var p := d.praying.keys()[0] as Person
	p.inside = true
	t.check(not _has(d, &"praying", p), "indoors: not")
	p.inside = false
	var place: Vector2 = d.praying[p][1]
	d.praying[p][1] = ClarityKit.outside_point(place)  # his place goes with him: it is the walls that shut him out, not the distance
	Kit.arrive(p, d.praying[p][1])
	t.check(not _has(d, &"praying", p), "past the walls: not")
	d.praying[p][1] = place
	Kit.arrive(p, d.praying[p][1])
	var mind := p.mind
	p.mind = Person.Mind.PANIC
	t.check(not _has(d, &"praying", p), "running: not")
	p.mind = mind
	var left: Array = d.praying.keys()
	left.erase(p)
	Kit.free_body(s, p)
	t.check(_holds(d, &"praying", left), "a freed one is skipped, no error")
	Lanterns._done(s)


static func _knights(t) -> void:
	var s := Lanterns._setup()
	var d: BrokenLanternsDirector = s.d
	Lanterns._away(d)
	Lanterns._run(s, 1.0)
	t.check(not _is(d, &"knights") and not _is(d, &"guarding"), "no Knights yet")
	d._knights_come()
	t.check(_is(d, &"knights") and not _is(d, &"guarding") and _holds(d, &"knight", d.knights), "just come: they speak, none guards")
	d._talk_knights_at -= BrokenLanternsDirector.TALK_JUST_COME + 1.0
	t.check(_is(d, &"knights") and not _cast(d).people.has(&"knight"), "long on the way: silent")
	for k in d.knights:
		Kit.arrive(k, d._guard_place(d.guarding[k], k))
	t.check(_is(d, &"guarding") and _holds(d, &"knight", d.knights), "at their posts they guard")
	var k := d.knights[0]
	var was := k.ground_pos
	Kit.arrive(k, was + Vector2(6.0, 0.0))
	t.check(not _has(d, &"knight", k), "led off his post: not")
	Kit.arrive(k, was)
	k.inside = true
	t.check(not _has(d, &"knight", k), "indoors: not")
	k.inside = false
	var post := k.mind
	k.mind = Person.Mind.CALM
	t.check(not _has(d, &"knight", k), "no longer on post: not")
	k.mind = post
	var rest: Array = d.knights.slice(1)
	Kit.free_body(s, k)
	t.check(_holds(d, &"knight", rest), "a freed Knight is skipped")
	for one: Variant in rest:
		Kit.free_body(s, one)
	t.check(not _is(d, &"knights") and not _is(d, &"guarding") and not _cast(d).people.has(&"knight"), "all gone: no Knights")
	Lanterns._done(s)


static func _last(t) -> void:
	var s := Lanterns._setup()
	var d: BrokenLanternsDirector = s.d
	Lanterns._away(d)
	Lanterns._run(s, 1.0)
	for i in 5:
		Lanterns._break(d.shrines[i])
	t.check(not _is(d, &"last_light"), "five broken, not drained: not yet")
	Lanterns._run(s, BrokenLanternsDirector.DRAIN_SECONDS + 1.0)
	var last := d.shrines[5]
	t.check(d.kneel_shrine == last and _is(d, &"last_light"), "five drained: the kneelers' shrine stands")
	t.check(not _cast(d).people.has(&"kneeler"), "kneelers on their way: not yet")
	for k in d.kneelers:
		Kit.arrive(k, d.praying[k][1])
	t.check(_holds(d, &"kneeler", d.kneelers) and _holds(d, &"praying", d.kneelers), "there, they are kneelers and pray")
	t.check(_cast(d).near.get(&"witness") == d.relight_point(last), "a witness is sought by the last shrine")
	var gone: Person = d.kneelers[0]
	var place: Vector2 = d.praying[gone][1]
	var beyond := ClarityKit.outside_point(place)
	# (his place in `praying` goes past the walls with him, so that the walls shut him out, not the distance)
	_ways_out(t, s, d, &"kneeler", gone, {"past the walls": [
		func() -> void:
			d.praying[gone][1] = beyond
			Kit.arrive(gone, beyond),
		func() -> void:
			d.praying[gone][1] = place
			Kit.arrive(gone, place)]})
	Lanterns._run(s, BrokenLanternsDirector.TICK * 2.0)
	Lanterns._break(last)
	t.check(not _is(d, &"last_light") and not _cast(d).people.has(&"kneeler"), "broken: no last light")
	Lanterns._done(s)


static func _private(d: Object) -> Array:
	var out := []
	for p: Dictionary in d.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			out.append([p.name, str(d.get(p.name))])
	return out


static func _tag_texts(d: MissionDirector) -> Array:
	return d.tags().map(func(m: MapTag) -> String: return "%s %s" % [m.label, m.at])


static func _read_only(t) -> void:
	var s := Lanterns._setup()
	var d: BrokenLanternsDirector = s.d
	d._knights_come()
	Lanterns._break(d.shrines[0])
	Lanterns._run(s, 3.0)
	var vars := _private(d)
	var report := str(d.report())
	var tags := _tag_texts(d)
	var before := ClarityKit.snapshot(s)
	for k in 200:
		d.talk_cast(TalkCast.new())
	t.check(vars.size() > 10 and _private(d) == vars, "200 asks change no variable of the director")
	t.check(str(d.report()) == report and _tag_texts(d) == tags, "nor its report or tags")
	t.check(ClarityKit.snapshot(s) == before, "nor the world")
	Lanterns._done(s)
