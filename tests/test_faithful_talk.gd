extends RefCounted
## Hide the Faithful's answer to Mission Talk: who is who (HideFaithfulDirector.talk_cast()), which moments are true and when, the places
## a witness and two bystanders are sought at, and that the answer only reads. The world is test_hide_faithful.gd's.

const Hide := preload("res://tests/test_hide_faithful.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
const LambTalk := preload("res://tests/test_lamb_talk.gd")

const MOMENTS: Array[StringName] = [&"inside", &"search", &"at_door", &"watch", &"slip_out", &"walking", &"hurry", &"trail", &"seized",
	&"taken", &"dead", &"one_out", &"one_inquisitor", &"relief", &"broken"]
const ROLES: Array[StringName] = [&"home", &"inquisitor", &"newcomer", &"guard", &"lamp", &"believer", &"freed", &"captor", &"caught",
	&"witness"]
const STEP := 2.0 * EscortDirector.TICK + 1.0 / 30.0


static func run(t) -> void:
	_lists(t)
	_start(t)
	_search(t)
	_walking(t)
	_seized(t)
	_others(t)
	_won(t)
	_read_only(t)
	Person.frame_no = -1


static func _cast(d: HideFaithfulDirector) -> TalkCast:
	var c := TalkCast.new()
	d.talk_cast(c)
	return c


static func _is(d: HideFaithfulDirector, moment: StringName) -> bool:
	return _cast(d).now.get(moment, false)


## Whether exactly the people of `want` hold `role`.
static func _holds(d: HideFaithfulDirector, role: StringName, want: Array) -> bool:
	var got: Array = _cast(d).people.get(role, [])
	if got.size() != want.size():
		return false
	for one: Variant in want:
		if not got.has(one):
			return false
	return true


static func _men(d: HideFaithfulDirector, i: int) -> Array:
	return (d.households[i] as ExodusDirector.Household).members.map(func(c: EscortDirector.Charge) -> Variant: return c.man)


static func _lists(t) -> void:
	t.check(HideFaithfulDirector.TALK_MOMENTS == MOMENTS, "the director's moments are the table's")
	t.check(HideFaithfulDirector.TALK_ROLES == ROLES, "the director's roles are the table's")


static func _start(t) -> void:
	var s := Hide._world()
	var d: HideFaithfulDirector = s.d
	Kit.run_for(s, 0.3)
	var c := _cast(d)
	var now := c.now.keys()
	now.sort()
	var want: Array = [&"inside", &"search", &"watch"]
	want.sort()
	t.check(now == want, "at the start: inside, search, watch and nothing else (%s)" % [now])
	var doors: Array = d.households.map(func(h: ExodusDirector.Household) -> Vector2: return h.door)
	t.check(doors.has(c.voices.get(&"home")) and c.places.size() == 2, "a voice behind one waiting door, a danger is theirs")
	c.clear()
	c.eye = doors[1]
	d.talk_cast(c)
	t.check(c.voices.get(&"home") == doors[1], "the door the player looks at")
	t.check(_holds(d, &"inquisitor", d.inquisitors) and _holds(d, &"guard", Hide._soldiers(d)), "two inquisitors, eight soldiers, some outside")
	t.check(c.near.get(&"witness") == d.temple_door and not c.near.has(&"bystander") and not _cast(d).people.has(&"lamp"), "a witness at the Temple's door")
	t.check(d.talk_rows() == FaithfulScenes.ROWS, "the rows are the file's")
	for k in Hide._soldiers(d).size():
		if k % 2 == 0:
			Kit.free_body(s, Hide._soldiers(d)[k] as Person)
	t.check(not _is(d, &"watch") and _cast(d).people.get(&"guard", []).size() == 4, "one of each pair: no two of a gate or a patrol")
	ClarityKit.done(s)


static func _search(t) -> void:
	var s := Hide._world()
	var d: HideFaithfulDirector = s.d
	var one := d.inquisitors[0] as Person
	var two := d.inquisitors[1] as Person
	t.check(not _is(d, &"at_door"), "walking")
	d._search_stop = d._clock + 5.0
	Kit.arrive(one, d._search[0].door)
	Kit.arrive(two, (d._search[0].door as Vector2) + Vector2(9.0, 0.0))
	t.check(_is(d, &"at_door") and not _is(d, &"search") and _holds(d, &"inquisitor", [one]), "at a door: only the one there speaks of it")
	Kit.arrive(one, (d._search[0].door as Vector2) + Vector2(9.0, 0.0))
	t.check(not _is(d, &"at_door") and not _is(d, &"search"), "nobody at the door")
	d._search_stop = -1.0
	t.check(_is(d, &"search"), "walking on")
	t.check(not _is(d, &"trail"), "no trail")
	d._trail = 0
	t.check(_is(d, &"trail") and not _is(d, &"search"), "the trail")
	d._trail = -1
	d._search_at = d._search.size()
	t.check(not _is(d, &"search") and not _is(d, &"at_door"), "the list is done")
	ClarityKit.done(s)


static func _walking(t) -> void:
	var s := Hide._world()
	var d: HideFaithfulDirector = s.d
	Hide._clear_watch(d)
	d._come_out(0)
	Kit.run_for(s, STEP)
	var h: ExodusDirector.Household = d.households[0]
	var lead := d.lamp(0).man as Person
	var others := _men(d, 0).filter(func(p: Variant) -> bool: return p != lead)
	t.check(_is(d, &"slip_out") and not _is(d, &"walking") and _holds(d, &"lamp", [lead]) and _holds(d, &"believer", others), "out of the door")
	t.check(_is(d, &"inside"), "the other household still waits")
	Kit.arrive(lead, h.door + Vector2(0.0, HideFaithfulDirector.HF_TALK_DOOR + 1.0))
	t.check(_is(d, &"walking") and not _is(d, &"slip_out"), "farther: walking")
	t.check(not _is(d, &"hurry"), "no hurry")
	d.hurrying = true
	t.check(_is(d, &"hurry"), "hurrying")
	d.hurrying = false
	var two := others[0] as Person
	two.inside = true
	t.check(not _cast(d).people.get(&"believer", []).has(two), "a believer indoors has no role")
	two.inside = false
	Kit.free_body(s, two)
	t.check(_is(d, &"dead") and _holds(d, &"believer", [others[1]]), "a freed believer is dead and skipped")
	h.done = true
	t.check(not _is(d, &"walking") and not _cast(d).people.has(&"lamp") and not _cast(d).people.has(&"believer"), "done: nobody on the way")
	ClarityKit.done(s)


static func _seized(t) -> void:
	var s := Hide._world()
	var d: HideFaithfulDirector = s.d
	Hide._clear_watch(d)
	d._come_out(0)
	Kit.run_for(s, STEP)
	var c0 := d.lamp(0)
	var lead := c0.man as Person
	Kit.arrive(lead, (d.households[0] as ExodusDirector.Household).door + Vector2(0.0, 8.0))
	var by := Hide._soldiers(d)[0] as Person
	Kit.arrive(by, lead.ground_pos + Vector2(1.0, 0.0))
	t.check(not _is(d, &"seized") and not _cast(d).people.has(&"captor"), "nobody is held")
	d._seize(c0, by)
	var c := _cast(d)
	t.check(c.now.get(&"seized", false) and _holds(d, &"captor", [by]) and _holds(d, &"caught", [lead]) and not c.now.get(&"walking", false),
		"seized: captor and caught, and the file does not just walk")
	t.check(c.people.get(&"lamp", []) != [lead] and not c.people.get(&"believer", []).has(lead) and not c.people.get(&"guard", []).has(by),
		"the held one is no lamp, his captor no guard")
	d._release(c0)
	t.check(not _is(d, &"seized") and _holds(d, &"freed", [lead]) and not _cast(d).people.has(&"captor"), "freed")
	d._seize(c0, by)
	Kit.free_body(s, by)
	t.check(not _cast(d).people.has(&"captor") and _is(d, &"seized"), "a freed captor is skipped")
	c0.held = false
	c0.taken = true
	t.check(_is(d, &"taken") and not _is(d, &"seized") and not _cast(d).people.has(&"freed"), "taken")
	t.check(not _is(d, &"one_out"), "none out")
	c0.taken = false
	c0.escaped = true
	t.check(_is(d, &"one_out"), "one out")
	ClarityKit.done(s)


static func _others(t) -> void:
	var s := Hide._world()
	var d: HideFaithfulDirector = s.d
	t.check(not _is(d, &"one_inquisitor") and not _is(d, &"relief") and not _is(d, &"broken"), "both inquisitors, no relief, a whole watch")
	var one := d.inquisitors[1] as Person
	Kit.free_body(s, d.inquisitors[0] as Person)
	t.check(_is(d, &"one_inquisitor") and _holds(d, &"inquisitor", [one]), "one is left")
	Kit.run_for(s, HideFaithfulDirector.HF_SEARCH_RELIEF_AFTER + 1.0)
	var new: Person = d.inquisitors[0]
	t.check(_is(d, &"relief") and not _is(d, &"one_inquisitor") and _holds(d, &"newcomer", [new]), "a relief: the newcomer")
	new.inside = true
	t.check(not _is(d, &"relief") and not _cast(d).people.has(&"newcomer"), "indoors")
	ClarityKit.done(s)
	# A fresh night: nobody has died by the Temple, so people still stand there.
	s = Hide._world()
	d = s.d
	for v: Variant in Hide._soldiers(d):
		(v as Person).mind = Person.Mind.RALLY  # called to the Citadel: nobody dies, so the street stays calm
	Kit.run_for(s, STEP)
	var c := _cast(d)
	t.check(c.now.get(&"broken", false) and not c.people.has(&"guard") and not c.now.get(&"watch", false), "the watch is broken")
	t.check(c.near.get(&"bystander") == d.temple_door, "two who speak of it are sought at the Temple's door")
	t.check(LambTalk.said(s, FaithfulScenes.ROWS, "The soldiers have left the gates."), "and they say it")
	Kit.run_for(s, HideFaithfulDirector.HF_TALK_BROKEN + 1.0)
	t.check(not _cast(d).near.has(&"bystander") and _is(d, &"broken"), "later nobody is sought there")
	ClarityKit.done(s)


static func _won(t) -> void:
	var s := Hide._world()
	var d: HideFaithfulDirector = s.d
	(s.rules as Rules).main_done = true
	var c := _cast(d)
	t.check(c.near.get(&"bystander") == (c.people[&"inquisitor"][0] as Person).ground_pos, "bystanders are sought by an inquisitor")
	for v: Variant in d.inquisitors:
		Kit.free_body(s, v as Person)
	t.check(_cast(d).near.get(&"bystander") == d.temple_door, "with none, at the Temple's door")
	t.check(LambTalk.said(s, FaithfulScenes.ROWS, "The cousins moved out."), "and the two of them say it")
	ClarityKit.done(s)


static func _read_only(t) -> void:
	var s := Hide._world()
	var d: HideFaithfulDirector = s.d
	d._come_out(0)
	Kit.run_for(s, 3.0)
	var vars := LambTalk._private(d)
	var tags := d.tags().map(func(m: MapTag) -> String: return m.label)
	var before := ClarityKit.snapshot(s)
	for k in 200:
		d.talk_cast(TalkCast.new())
	t.check(vars.size() > 10 and LambTalk._private(d) == vars, "200 asks change no variable of the director")
	t.check(d.tags().map(func(m: MapTag) -> String: return m.label) == tags and ClarityKit.snapshot(s) == before, "nor its tags or the world")
	ClarityKit.done(s)
