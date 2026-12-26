extends RefCounted
## Mira's House's answer to Mission Talk (MirasHouseDirector.talk_cast()): who is who, which moments are true and when, her door outside
## the walls, and that the answer only reads. The world is test_miras_house.gd's.

const Miras := preload("res://tests/test_miras_house.gd")
const Prayers := preload("res://tests/test_prayers_talk.gd")
const Lamb := preload("res://tests/test_lamb_talk.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")

const MOMENTS: Array[StringName] = [&"grief", &"reading", &"first", &"second", &"third", &"turned", &"inquisitor", &"search", &"crier",
	&"vigil", &"report", &"fire", &"ruined"]
const ROLES: Array[StringName] = [&"mourner", &"believer", &"reader", &"inquisitor", &"crier", &"bearer", &"runner", &"witness"]


static func run(t) -> void:
	t.check(MirasHouseDirector.TALK_MOMENTS == MOMENTS, "the director's moments are the table's")
	t.check(MirasHouseDirector.TALK_ROLES == ROLES, "the director's roles are the table's")
	_start(t)
	_reading(t)
	_turned(t)
	_temple(t)
	_gone(t)
	_outside(t)
	_read_only(t)
	Person.frame_no = -1


static func _cast(d: MissionDirector) -> TalkCast:
	return Prayers._cast(d)


static func _is(d: MissionDirector, moment: StringName) -> bool:
	return Prayers._is(d, moment)


static func _holds(d: MissionDirector, role: StringName, want: Array) -> bool:
	return Prayers._holds(d, role, want)


static func _start(t) -> void:
	var s := Miras._setup()
	var d: MirasHouseDirector = s.d
	var c := _cast(d)
	var now := c.now.keys()
	now.sort()
	var want: Array = [&"grief", &"inquisitor"]
	want.sort()
	t.check(now == want, "at the start: grief and the Inquisitor (%s)" % [now])
	t.check(_holds(d, &"mourner", d.grieving) and _holds(d, &"inquisitor", [d.venn]), "the twelve and Venn")
	t.check(c.near.get(&"witness") == d.door and c.places == [d.door] and c.voices.is_empty(), "the door is witnessed and feared for")
	t.check(d.talk_rows() == MirasScenes.ROWS, "the rows are the file's")
	Prayers._leaves(t, s, d, &"mourner", d.grieving[0])
	Prayers._leaves(t, s, d, &"inquisitor", d.venn)
	t.check(not _is(d, &"inquisitor"), "no Inquisitor")
	Miras._done(s)


static func _reading(t) -> void:
	var s := Miras._setup()
	var d: MirasHouseDirector = s.d
	var p: Person = d.grieving[0]
	d._enter(p)
	var c := _cast(d)
	t.check(c.now.get(&"reading", false) and c.voices.get(&"reader") == d.door and not c.people.get(&"mourner", []).has(p), "inside: a voice")
	d._reading.clear()
	p.inside = false
	t.check(not _is(d, &"reading") and not _is(d, &"first"), "out unread")
	for k in 3:
		d.believers.append(d.grieving[k])
		t.check(_is(d, [&"first", &"second", &"third"][k]) and (k == 2 or not _is(d, [&"second", &"third"][k])), "%d Believers" % (k + 1))
		t.check(not _cast(d).people.get(&"mourner", []).has(d.grieving[k]), "one who has read mourns no more")
	t.check(_holds(d, &"believer", d.believers), "the Believers")
	Prayers._leaves(t, s, d, &"believer", d.believers[2])
	t.check(_is(d, &"second") and not _is(d, &"third"), "one died")
	Miras._done(s)


static func _turned(t) -> void:
	var s := Miras._setup()
	var d: MirasHouseDirector = s.d
	var p: Person = d.grieving[0]
	t.check(not _is(d, &"turned"), "nobody turned away")
	# A Faithful at the door and a whisper that brings him to it: he is turned away.
	var f: Person = d.faithful[0]
	Kit.arrive(f, d.door + Vector2(1.0, 0.0))
	Miras._bring(d, p)
	d._doors()
	t.check(d._turned.has(p), "turned away at the door")
	t.check(not _is(d, &"turned"), "while the whisper holds him he says nothing of it")
	p.leave_shelter(false)
	p.statuses.clear()
	p.mind = Person.Mind.CALM
	t.check(_is(d, &"turned") and _holds(d, &"mourner", [p]), "free to speak: he says it, and only he")
	d._talk_turned[p.get_instance_id()] = d.timeline.elapsed() - MirasHouseDirector.TALK_TURNED - 1.0
	t.check(not _is(d, &"turned") and _cast(d).people.mourner.size() == d.grieving.size(), "old news")
	Miras._done(s)


static func _temple(t) -> void:
	var s := Miras._setup()
	var d: MirasHouseDirector = s.d
	t.check(not _is(d, &"search") and not _is(d, &"crier") and not _is(d, &"vigil") and not _is(d, &"report"), "nothing yet")
	d._venn_starts()
	t.check(_is(d, &"search") and not _is(d, &"inquisitor") and _holds(d, &"inquisitor", [d.venn]), "searching")
	d.venn_searching = false
	t.check(not _is(d, &"search") and _is(d, &"inquisitor"), "search over before its time")
	d.believers.append(d.grieving[0])
	d._shout()
	t.check(_is(d, &"crier") and _holds(d, &"crier", [d.grieving[0]]), "the crier")
	Prayers._leaves(t, s, d, &"crier", d.grieving[0])
	t.check(not _is(d, &"crier"), "no cry")
	d._vigil_passes()
	t.check(d.vigil != null and _is(d, &"vigil") and _holds(d, &"bearer", [d.vigil.bearer]), "the Vigil")
	Prayers._leaves(t, s, d, &"bearer", d.vigil.bearer)
	t.check(not _is(d, &"vigil"), "no bearer")
	d._report(d.venn, d.temple_door)
	t.check(_is(d, &"report") and _holds(d, &"runner", [d.venn]) and not _cast(d).people.has(&"inquisitor") and not _is(d, &"inquisitor"),
		"Venn running is a runner")
	Prayers._leaves(t, s, d, &"runner", d.venn)
	t.check(not _is(d, &"report"), "no runner")
	Miras._done(s)


static func _gone(t) -> void:
	var s := Miras._setup()
	var d: MirasHouseDirector = s.d
	t.check(not _is(d, &"fire") and not _is(d, &"ruined"), "the house stands")
	d._burn()
	t.check(_is(d, &"fire") and not _is(d, &"ruined") and not _is(d, &"grief"), "the priests burn it")
	d.house.destroy(d.house.center(), &"fire")
	t.check(_is(d, &"fire") and not _is(d, &"ruined"), "and it falls: still their fire")
	Miras._done(s)
	s = Miras._setup()
	d = s.d
	d.house.destroy(d.house.center(), &"fire")
	d._flush()
	t.check(_is(d, &"ruined") and not _is(d, &"fire") and not _is(d, &"grief"), "brought down before they came")
	Miras._done(s)


static func _outside(t) -> void:
	var s := Miras._setup()
	var d: MirasHouseDirector = s.d
	var p: Person = d.grieving[0]
	d.door = ClarityKit.outside_point(d.door)
	Kit.arrive(p, d.door)
	t.check(_cast(d).people.get(&"mourner", []).has(p), "a door outside the walls: those beyond them are there")
	Miras._done(s)


static func _read_only(t) -> void:
	var s := Miras._setup()
	var d: MirasHouseDirector = s.d
	d._enter(d.grieving[1])
	d.believers.append(d.grieving[2])
	d._vigil_passes()
	var vars := Lamb._private(d)
	var report := str(d.report())
	var tags := d.tags().map(func(m: MapTag) -> String: return m.label)
	var before := ClarityKit.snapshot(s)
	for k in 200:
		d.talk_cast(TalkCast.new())
	t.check(vars.size() > 10 and Lamb._private(d) == vars, "200 asks change no variable of the director")
	t.check(str(d.report()) == report and d.tags().map(func(m: MapTag) -> String: return m.label) == tags, "nor its report or tags")
	t.check(ClarityKit.snapshot(s) == before, "nor the world")
	Miras._done(s)
