extends RefCounted
## The Lost Lamb's answer to Mission Talk: who is who (LambBoardDirector.talk_cast()), which moments are true and when, the place a
## witness and two bystanders are sought at, and that the answer only reads. The world is test_lost_lamb_rework.gd's.

const Lamb := preload("res://tests/test_lost_lamb_rework.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")

const State := LambBoardDirector.State

const MOMENTS: Array[StringName] = [&"hiding", &"search", &"guard", &"patrol", &"hunters", &"walking", &"halted", &"bolting", &"guided",
	&"doorway", &"pursued", &"seized", &"taken", &"dead", &"one_out", &"dreamt", &"many"]
const ROLES: Array[StringName] = [&"lamb", &"walker", &"halted", &"hidden", &"guided", &"captor", &"caught", &"freed", &"other",
	&"investigator", &"warden", &"patrol", &"searcher", &"dreamer", &"witness"]


static func run(t) -> void:
	_lists(t)
	_start(t)
	_states(t)
	_doorway(t)
	_pursuit(t)
	_seized(t)
	_dreamt(t)
	_won(t)
	_tier2(t)
	_read_only(t)
	Person.frame_no = -1


static func _cast(d: LambBoardDirector) -> TalkCast:
	var c := TalkCast.new()
	d.talk_cast(c)
	return c


static func _is(d: LambBoardDirector, moment: StringName) -> bool:
	return _cast(d).now.get(moment, false)


## Whether exactly the people of `want` hold `role`.
static func _holds(d: LambBoardDirector, role: StringName, want: Array) -> bool:
	var got: Array = _cast(d).people.get(role, [])
	if got.size() != want.size():
		return false
	for one: Variant in want:
		if not got.has(one):
			return false
	return true


static func _wardens(d: LambBoardDirector) -> Array:
	var out: Array = d.ways[0].watchers.duplicate()
	out.append_array(d.ways[1].watchers)
	return out


static func _patrol_men(d: LambBoardDirector) -> Array:
	var out: Array = []
	for squad: Array in d.patrols:
		out.append_array(squad)
	return out


static func _lists(t) -> void:
	t.check(LambBoardDirector.TALK_MOMENTS == MOMENTS, "the director's moments are the table's")
	t.check(LambBoardDirector.TALK_ROLES == ROLES, "the director's roles are the table's")


static func _start(t) -> void:
	var s := Lamb._world()
	var d: LambBoardDirector = s.d
	var c := _cast(d)
	var now := c.now.keys()
	now.sort()
	var want: Array = [&"guard", &"hiding", &"patrol", &"search"]
	want.sort()
	t.check(now == want, "at the start: hiding, search, guard, patrol and nothing else (%s)" % [now])
	t.check(_holds(d, &"lamb", [d.charge]) and _holds(d, &"other", [d.charge]) and _holds(d, &"investigator", [d.investigator]),
		"the lamb and the investigator")
	t.check(_holds(d, &"warden", _wardens(d)) and _holds(d, &"patrol", _patrol_men(d)), "the gates' wardens (one outside the walls) and the patrols")
	t.check(c.near.get(&"witness") == d.return_to and not c.near.has(&"bystander"), "a witness is sought at the Temple's door")
	t.check(c.places == [d.charge.ground_pos], "a danger is feared for the lamb")
	t.check(not c.now.get(&"many", false), "one runaway: not many")
	t.check(d.talk_rows() == LambScenes.ROWS, "the rows are the file's")
	# guard and patrol end with their men; a man outdoors and at his post holds the role.
	var w := Lamb._warden(d, 0)
	var post := w.ground_pos
	Kit.arrive(w, post + Vector2(-6.0, 0.0))
	t.check(not _cast(d).people.get(&"warden", []).has(w) and _is(d, &"guard"), "a warden away from his post has no role")
	Kit.arrive(w, post)
	for v: Variant in _wardens(d):
		Kit.free_body(s, v as Person)
	t.check(not _is(d, &"guard") and not _cast(d).people.has(&"warden"), "no warden left: no guard")
	var man := _patrol_men(d)[0] as Person
	man.inside = true
	t.check(not _cast(d).people.get(&"patrol", []).has(man), "a patrol man indoors has no role")
	for v: Variant in _patrol_men(d):
		Kit.free_body(s, v as Person)
	t.check(not _is(d, &"patrol") and not _cast(d).people.has(&"patrol"), "no patrol left")
	# The investigator sent off the map.
	var inv: Person = d.investigator
	Kit.arrive(inv, ClarityKit.outside_point(inv.ground_pos))
	d.send_off(inv)
	t.check(not _is(d, &"search") and not _cast(d).people.has(&"investigator"), "a sent-off investigator neither searches nor speaks")
	ClarityKit.done(s)


static func _states(t) -> void:
	var s := Lamb._world()
	var d: LambBoardDirector = s.d
	var p := d.charge
	for case: Array in [[State.SETTING_OUT, &"walking", &"walker"], [State.HALTED, &"halted", &"halted"], [State.BOLTING, &"bolting", &"walker"],
			[State.GUIDED, &"guided", &"guided"]]:
		t.check(not _is(d, case[1]), "not %s yet" % case[1])
		d.state = case[0]
		t.check(_is(d, case[1]) and not _is(d, &"hiding") and _holds(d, case[2], [p]) and not _cast(d).people.has(&"lamb"), "%s: %s" % [case[1], case[2]])
		p.inside = true
		t.check(not _is(d, case[1]) and not _cast(d).people.has(case[2]), "indoors: not %s" % case[1])
		p.inside = false
		d.state = State.HIDING
		t.check(not _is(d, case[1]) and _is(d, &"hiding"), "over: %s" % case[1])
	var at := p.ground_pos
	Kit.arrive(p, ClarityKit.outside_point(at))
	t.check(not _is(d, &"hiding") and not _cast(d).people.has(&"lamb"), "outside the walls he has no role")
	ClarityKit.done(s)


static func _doorway(t) -> void:
	var s := Lamb._world()
	var d: LambBoardDirector = s.d
	var p := d.charge
	t.check(not _is(d, &"doorway") and not _cast(d).voices.has(&"hidden"), "no doorway yet")
	d._hide(d.charges[0])
	t.check(d._hide_house != null and not _is(d, &"doorway"), "walking there he is not yet in it")
	d._take_inside(p, d._hide_house)
	var c := _cast(d)
	t.check(c.now.get(&"doorway", false) and c.voices.get(&"hidden") == d._door and not c.people.has(&"lamb") and c.places == [d._door],
		"inside: a voice at the door, and a danger there is his")
	p.inside = false
	t.check(not _is(d, &"doorway") and not _cast(d).voices.has(&"hidden"), "out again")
	ClarityKit.done(s)


static func _pursuit(t) -> void:
	var s := Lamb._world()
	var d: LambBoardDirector = s.d
	t.check(_is(d, &"search") and not _is(d, &"pursued"), "searching")
	d._inv_pursuing = true
	var inv: Person = d.investigator
	var p := d.charge
	Kit.arrive(inv, p.ground_pos + Vector2(-LambBoardDirector.TALK_CHASE - 1.0, 0.0))
	t.check(not _is(d, &"pursued") and not _is(d, &"search"), "after him from across the town: neither search nor a chase yet")
	Kit.arrive(inv, p.ground_pos + Vector2(-LambBoardDirector.TALK_CHASE + 1.0, 0.0))
	t.check(_is(d, &"pursued") and not _is(d, &"search"), "near enough to see him: pursued, not search")
	p.inside = true
	t.check(not _is(d, &"pursued"), "the boy in a doorway is not seen")
	p.inside = false
	inv.inside = true
	t.check(not _is(d, &"pursued"), "an investigator indoors chases nobody")
	ClarityKit.done(s)


static func _seized(t) -> void:
	var s := Lamb._world()
	var d: LambBoardDirector = s.d
	var p := d.charge
	var by := _patrol_men(d)[0] as Person
	t.check(not _is(d, &"seized") and not _cast(d).people.has(&"captor"), "nobody holds him")
	d._seize(d.charges[0], by)
	var c := _cast(d)
	t.check(c.now.get(&"seized", false) and _holds(d, &"captor", [by]) and _holds(d, &"caught", [p]), "seized: the captor and the caught")
	t.check(not c.now.get(&"hiding", false) and not c.now.get(&"search", false) and not c.now.get(&"guard", false) and not c.now.get(&"patrol", false)
		and not c.people.has(&"lamb") and not c.people.has(&"other") and c.places.is_empty(), "no looking for him while he is held")
	t.check(not c.people.get(&"patrol", []).has(by) and not c.people.has(&"freed"), "the captor is no patrol man meanwhile")
	d._release(d.charges[0])
	t.check(not _is(d, &"seized") and _holds(d, &"freed", [p]) and _holds(d, &"lamb", [p]) and not _cast(d).people.has(&"captor"), "freed")
	d._seize(d.charges[0], by)
	t.check(not _cast(d).people.has(&"freed"), "seized again: not freed")
	d.charges[0].held = false
	d.charges[0].taken = true
	Kit.arrive(by, d.return_to)
	c = _cast(d)
	t.check(c.now.get(&"taken", false) and not c.now.get(&"seized", false) and _holds(d, &"captor", [by]) and not c.people.has(&"freed"),
		"taken back: his captor has the last word")
	t.check(c.near.get(&"witness") == d.return_to, "a witness at the Temple")
	Kit.arrive(by, d.return_to + Vector2(LambBoardDirector.TALK_TEMPLE + 1.0, 0.0))
	t.check(not _cast(d).people.has(&"captor"), "walked off: no word at the Temple from him")
	Kit.arrive(by, d.return_to)
	Kit.free_body(s, p)
	t.check(_is(d, &"taken") and _holds(d, &"captor", [by]) and not _is(d, &"dead"), "a taken man's body freed later: still taken")
	Kit.free_body(s, by)
	t.check(not _cast(d).people.has(&"captor") and _is(d, &"taken"), "a freed captor is skipped")
	ClarityKit.done(s)
	# A warden outside the walls seizes him: both are there.
	s = Lamb._world()
	d = s.d
	var outer := Lamb._warden(d, 1, 1)
	d._seize(d.charges[0], outer)
	Kit.arrive(d.charge, ClarityKit.outside_point(d.charge.ground_pos))
	Kit.arrive(outer, d.charge.ground_pos)
	t.check(_holds(d, &"captor", [outer]) and _holds(d, &"caught", [d.charge]), "seized outside the walls: captor and caught")
	ClarityKit.done(s)
	s = Lamb._world()
	d = s.d
	t.check(not _is(d, &"dead"), "alive")
	var where := d.charge.ground_pos
	(s.crowd as Crowd)._field.kill(d.charge, &"fire")
	var c2 := _cast(d)
	t.check(c2.now.get(&"dead", false) and not c2.people.has(&"lamb") and c2.near.get(&"witness") == where, "killed: dead, a witness sought there")
	Kit.free_body(s, d.charges[0].man as Person)
	t.check(_is(d, &"dead") and _cast(d).near.get(&"witness") == where, "and after the body is gone")
	ClarityKit.done(s)


static func _dreamt(t) -> void:
	var s := Lamb._world()
	var d: LambBoardDirector = s.d
	t.check(not _is(d, &"dreamt"), "nobody forgot")
	var w := Lamb._warden(d, 0)
	d._forgot[w.get_instance_id()] = true
	t.check(_is(d, &"dreamt") and _holds(d, &"dreamer", [w]) and not _cast(d).people.get(&"warden", []).has(w), "he forgot: a dreamer, no warden")
	w.inside = true
	t.check(not _is(d, &"dreamt"), "gone indoors")
	d._forgot[(d.investigator as Person).get_instance_id()] = true
	t.check(_holds(d, &"dreamer", [d.investigator]) and not _cast(d).people.has(&"investigator") and not _is(d, &"search"),
		"a forgetful investigator looks for nobody")
	ClarityKit.done(s)


static func _won(t) -> void:
	var s := Lamb._world()
	var d: LambBoardDirector = s.d
	var rules: Rules = s.rules
	d._escape(d.charges[0])
	t.check(_is(d, &"one_out") and not _is(d, &"hiding") and not _is(d, &"search") and not _cast(d).people.has(&"lamb"), "out: nobody looks for him")
	rules.main_done = true
	var c := _cast(d)
	t.check(not c.now.get(&"one_out", false), "won: not one_out")
	t.check(c.near.get(&"bystander") == (d.investigator as Person).ground_pos, "two bystanders are sought by the investigator")
	Kit.free_body(s, d.investigator as Person)
	t.check(_cast(d).near.get(&"bystander") == d.return_to, "with no investigator, at the Temple's door")
	t.check(said(s, LambScenes.ROWS, "The little priest got away."), "and the two of them say it")
	ClarityKit.done(s)


static func _tier2(t) -> void:
	var s := Lamb._world2()
	var d: LambBoardDirector = s.d
	var men: Array = d.charges.map(func(c: EscortDirector.Charge) -> Variant: return c.man)
	t.check(men.size() == 3 and _holds(d, &"lamb", men) and _holds(d, &"other", men), "three faithful are three lambs")
	t.check(_cast(d).places.size() == 3 and not _is(d, &"hunters"), "a danger is feared for each; no searchers yet")
	t.check(_is(d, &"many"), "three runaways: many")
	d._hunt()
	t.check(_is(d, &"hunters") and _holds(d, &"searcher", d.hunters) and not _is(d, &"pursued"), "searchers out: hunters, and no chase yet")
	d._seize(d.charges[1], d.hunters[0])
	t.check(_holds(d, &"caught", [men[1]]) and _holds(d, &"lamb", [men[0], men[2]]) and _holds(d, &"searcher", [d.hunters[1]]), "one held, two free")
	Kit.arrive(men[0] as Person, (men[0] as Person).ground_pos)
	d._seize(d.charges[0], d.hunters[1])
	var cast := TalkCast.new()
	for i in 2:
		cast.clear()
		cast.eye = (men[i] as Person).ground_pos
		d.talk_cast(cast)
		t.check(cast.people.get(&"caught") == [men[i]] and cast.people.get(&"captor") == [d.charges[i].seizer], "two held: the pair the player looks at")
	d._release(d.charges[0])
	Kit.free_body(s, men[2] as Person)
	t.check(_is(d, &"dead") and _holds(d, &"other", [men[0]]) and _is(d, &"many"), "one died, one is left to say it; still many")
	d.charges[1].held = false
	d.charges[1].taken = true
	Kit.free_body(s, men[1] as Person)
	t.check(_is(d, &"taken") and _cast(d).near.get(&"witness") == d.return_to, "one taken (his body freed): the night goes on, a witness at the Temple")
	ClarityKit.done(s)


static func _read_only(t) -> void:
	var s := Lamb._world()
	var d: LambBoardDirector = s.d
	Lamb._run(s, 3.0)
	var vars := _private(d)
	var report := str(d.report())
	var tags := d.tags().map(func(m: MapTag) -> String: return m.label)
	var before := ClarityKit.snapshot(s)
	for k in 200:
		d.talk_cast(TalkCast.new())
	t.check(vars.size() > 10 and _private(d) == vars, "200 asks change no variable of the director")
	t.check(str(d.report()) == report and d.tags().map(func(m: MapTag) -> String: return m.label) == tags, "nor its report or tags")
	t.check(ClarityKit.snapshot(s) == before, "nor the world")
	ClarityKit.done(s)


## Whether the row of `rows` that begins with `words` is said, on a night as `s` stands.
static func said(s: Dictionary, rows: Array, words: String) -> bool:
	var live := Settings.live_talk
	Settings.live_talk = true
	var talk := MissionTalk.new().setup(null, s.crowd, 5)
	talk.rows = rows.filter(func(row: Dictionary) -> bool: return row.say[0][1] == words)
	talk.attach((s.d as MissionDirector).rules)
	for i in 200:
		talk.step(0.05)
		if talk.loud != null:
			break
	var heard := talk.loud != null
	talk.leave_town()
	talk.free()
	Settings.live_talk = live
	return heard


## Everything the director holds that a read could change, as text.
static func _private(d: MissionDirector) -> Dictionary:
	var out := {}
	for p: Dictionary in d.get_property_list():
		if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			out[String(p.name)] = str(d.get(String(p.name)))
	return out
