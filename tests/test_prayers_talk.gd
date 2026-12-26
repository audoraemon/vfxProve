extends RefCounted
## First Prayers' answer to Mission Talk (PrayersBoardDirector.talk_cast()): who is who, which moments are true and when at both tiers,
## that the answer only reads, and that the other Prayers and the Sermon say none of Mira's words. The world is test_first_prayers_rework.gd's.

const Prayers := preload("res://tests/test_first_prayers_rework.gd")
const Lamb := preload("res://tests/test_lamb_talk.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")

const MOMENTS: Array[StringName] = [&"need", &"kept", &"led", &"taken", &"guard", &"look", &"dreamt", &"patrol", &"raising", &"raised",
	&"torn", &"answered", &"waits", &"below", &"first", &"second", &"report"]
const ROLES: Array[StringName] = [&"doubter", &"afraid", &"brother", &"guard", &"looker", &"dreamer", &"patrol", &"keeper", &"comer",
	&"below", &"believer", &"runner", &"witness"]


static func run(t) -> void:
	t.check(PrayersBoardDirector.PRAYERS_TALK_MOMENTS == MOMENTS, "the director's moments are the table's")
	t.check(PrayersBoardDirector.PRAYERS_TALK_ROLES == ROLES, "the director's roles are the table's")
	_start(t)
	_answered(t)
	_shepherds(t)
	_watch(t)
	_report(t)
	_tier2(t)
	_read_only(t)
	_silent(t)
	Person.frame_no = -1


static func _cast(d: MissionDirector) -> TalkCast:
	var c := TalkCast.new()
	d.talk_cast(c)
	return c


static func _is(d: MissionDirector, moment: StringName) -> bool:
	return _cast(d).now.get(moment, false)


## Whether exactly the people of `want` hold `role`.
static func _holds(d: MissionDirector, role: StringName, want: Array) -> bool:
	var got: Array = _cast(d).people.get(role, [])
	if got.size() != want.size():
		return false
	for one: Variant in want:
		if not got.has(one):
			return false
	return true


## `p` holds `role` while he is there, and not indoors, outside the walls, dead or freed.
static func _leaves(t, s: Dictionary, d: MissionDirector, role: StringName, p: Person) -> void:
	var has := func() -> bool: return _cast(d).people.get(role, []).has(p)
	t.check(has.call(), "%s: he holds it" % role)
	p.inside = true
	t.check(not has.call(), "%s: not indoors" % role)
	p.inside = false
	var at := p.ground_pos
	Kit.arrive(p, ClarityKit.outside_point(at))
	t.check(not has.call(), "%s: not outside the walls" % role)
	Kit.arrive(p, at)
	t.check(has.call(), "%s: back" % role)
	Kit.free_body(s, p)
	_cast(d)
	t.check(not _cast(d).people.get(role, []).any(func(v: Variant) -> bool: return not is_instance_valid(v)), "%s: nobody freed holds it" % role)


static func _start(t) -> void:
	var s := Prayers._world()
	var d: PrayersBoardDirector = s.d
	var c := _cast(d)
	var now := c.now.keys()
	now.sort()
	var want: Array = [&"guard", &"kept", &"need"]
	want.sort()
	t.check(now == want, "at the start: need, kept, guard and nothing else (%s)" % [now])
	t.check(_holds(d, &"doubter", d.doubters) and _holds(d, &"afraid", d.afraid) and _holds(d, &"brother", d.brothers)
		and _holds(d, &"guard", d.guards), "the doubters, the pairs and the guards")
	t.check(c.near.get(&"witness") == d.door and c.places.size() == 1 + d.doubters.size() + d.afraid.size() and c.places[0] == d.door,
		"a witness at the shrine's door; danger is feared there and for the poor in need")
	t.check(c.voices.is_empty(), "no voice yet")
	t.check(d.talk_rows() == PrayersScenes.ROWS, "the rows are the file's")
	_leaves(t, s, d, &"doubter", d.doubters[0])
	for v: Variant in d.doubters:
		if is_instance_valid(v):
			(v as Person).inside = true
	t.check(not _is(d, &"need") and not _cast(d).people.has(&"doubter"), "no doubter out: no need")
	ClarityKit.done(s)


static func _answered(t) -> void:
	var s := Prayers._world()
	var d: PrayersBoardDirector = s.d
	var p: Person = d.doubters[0]
	var q: Person = d.doubters[1]
	d._ready_set[p] = true
	t.check(_is(d, &"answered") and _holds(d, &"comer", [p]) and not _cast(d).people.get(&"doubter", []).has(p) and not _is(d, &"waits"),
		"answered: on his way, a comer and no doubter")
	d._waiting[p] = true
	t.check(_is(d, &"waits") and not _is(d, &"answered") and _holds(d, &"comer", [p]), "waits at the ring")
	d._ready_set[q] = true
	t.check(_is(d, &"answered") and not _is(d, &"waits") and _holds(d, &"comer", [q]), "while one walks, only the walker is a comer")
	_leaves(t, s, d, &"comer", q)
	d._waiting.erase(p)
	d._ready_set.erase(p)
	t.check(not _is(d, &"waits") and not _is(d, &"answered"), "over")
	t.check(not _is(d, &"below") and not _cast(d).voices.has(&"below"), "nobody below")
	d._reading[p] = 5.0
	p.inside = true
	var c := _cast(d)
	t.check(c.now.get(&"below", false) and c.voices.get(&"below") == d.door, "below: a voice at the door")
	d._reading.erase(p)
	p.inside = false
	t.check(not _is(d, &"below") and not _is(d, &"first"), "up again")
	d.believers.append(p)
	t.check(_is(d, &"first") and not _is(d, &"second") and _holds(d, &"believer", [p]), "one Believer")
	d.believers.append(d.afraid[0])
	t.check(_is(d, &"second") and _holds(d, &"believer", [p, d.afraid[0]]), "two Believers")
	_leaves(t, s, d, &"believer", p)
	t.check(_is(d, &"first") and not _is(d, &"second"), "one of them died")
	ClarityKit.done(s)


static func _shepherds(t) -> void:
	var s := Prayers._world()
	var d: PrayersBoardDirector = s.d
	var a: Person = d.afraid[0]
	var b: Person = d.brothers[0]
	t.check(_is(d, &"kept") and not _is(d, &"led") and not _is(d, &"taken"), "kept")
	d._shepherd(0)
	t.check(_is(d, &"led") and not _is(d, &"kept") and _holds(d, &"brother", [b]) and _holds(d, &"afraid", [a]),
		"led: only those led speak as brother and afraid")
	b.inside = true
	t.check(not _is(d, &"led") and _is(d, &"kept") and _holds(d, &"afraid", d.afraid), "his brother indoors: no leading")
	b.inside = false
	d._taken_in(0)
	var c := _cast(d)
	t.check(c.now.get(&"taken", false) and not c.now.get(&"led", false) and c.now.get(&"kept", false) and _holds(d, &"afraid", [d.afraid[1]])
		and _holds(d, &"brother", [d.brothers[1]]), "taken while another is kept: no afraid of him, and his brother has no words")
	_leaves(t, s, d, &"brother", d.brothers[1])
	t.check(not _is(d, &"kept"), "the other's brother gone: not kept")
	t.check(_is(d, &"taken") and _holds(d, &"brother", [b]), "no pair left: the brother of the one taken has the last word")
	ClarityKit.done(s)


static func _watch(t) -> void:
	var s := Prayers._world()
	var d: PrayersBoardDirector = s.d
	var g: Person = d.guards[0]
	var h: Person = d.guards[1]
	t.check(_is(d, &"guard") and not _is(d, &"look") and not _is(d, &"dreamt") and not _is(d, &"patrol"), "two watch")
	d._look_until[g] = d._t + 10.0
	t.check(_is(d, &"look") and _holds(d, &"looker", [g]) and _holds(d, &"guard", [h]) and not _is(d, &"guard"), "one looks away")
	d._look_until.erase(g)
	t.check(not _is(d, &"look") and _is(d, &"guard"), "looks back")
	d._dreamt[g] = true
	t.check(_is(d, &"dreamt") and _holds(d, &"dreamer", [g]) and _holds(d, &"guard", [h]) and not _is(d, &"guard"), "one forgot")
	_leaves(t, s, d, &"dreamer", g)
	t.check(not _is(d, &"dreamt"), "gone")
	d._look_until.clear()  # (a death is a wonder: the other looked)
	_leaves(t, s, d, &"guard", h)
	t.check(not _is(d, &"guard") and not _cast(d).people.has(&"guard"), "no guard left")
	ClarityKit.done(s)


static func _report(t) -> void:
	var s := Prayers._world()
	var d: PrayersBoardDirector = s.d
	var runner: Person = d.guards[0]
	t.check(not _is(d, &"report"), "no report")
	d._report(runner, d.temple_door)
	t.check(_is(d, &"report") and _holds(d, &"runner", [runner]) and not _cast(d).people.get(&"guard", []).has(runner),
		"a runner is a runner, not a guard")
	_leaves(t, s, d, &"runner", runner)
	t.check(not _is(d, &"report"), "no runner left")
	ClarityKit.done(s)


static func _tier2(t) -> void:
	var s := Prayers._world2()
	var d: PrayersBoardDirector = s.d
	var c := _cast(d)
	t.check(c.now.get(&"patrol", false) and c.now.get(&"raising", false) and not c.now.get(&"guard", false) and not c.now.get(&"raised", false)
		and not c.now.get(&"torn", false), "tier 2 at the start: a patrol, a keeper on his way, no shrine")
	t.check(_holds(d, &"patrol", d.guards) and _holds(d, &"keeper", [d.keeper]), "the patrol's two and the keeper")
	d._raise()
	t.check(_is(d, &"raised") and not _is(d, &"raising") and _holds(d, &"keeper", [d.keeper]), "raised")
	d._tear_down()
	c = _cast(d)
	t.check(c.now.get(&"torn", false) and not c.now.get(&"raised", false) and c.now.get(&"raising", false), "torn down, to be raised again")
	d._raise()
	t.check(_is(d, &"raised") and _is(d, &"torn"), "raised again")
	_leaves(t, s, d, &"keeper", d.keeper)
	_leaves(t, s, d, &"patrol", d.guards[0])
	t.check(not _is(d, &"patrol"), "one of the two left: no patrol talk")
	ClarityKit.done(s)


static func _read_only(t) -> void:
	for s: Dictionary in [Prayers._world(), Prayers._world2()]:
		var d: PrayersBoardDirector = s.d
		Prayers._run(s, 3.0)
		var vars := Lamb._private(d)
		var report := str(d.report())
		var tags := d.tags().map(func(m: MapTag) -> String: return m.label)
		var before := ClarityKit.snapshot(s)
		for k in 200:
			d.talk_cast(TalkCast.new())
		t.check(vars.size() > 10 and Lamb._private(d) == vars, "200 asks change no variable of the director")
		t.check(str(d.report()) == report and d.tags().map(func(m: MapTag) -> String: return m.label) == tags, "nor its report or tags")
		t.check(ClarityKit.snapshot(s) == before, "nor the world")
		ClarityKit.done(s)


static func _silent(t) -> void:
	for d: MissionDirector in [FirstPrayersDirector.new(), SermonDirector.new()]:
		var c := TalkCast.new()
		d.talk_cast(c)
		t.check(d.talk_rows().is_empty() and c.now.is_empty() and c.people.is_empty() and c.near.is_empty(), "%s says nothing of Mira's" % d)
