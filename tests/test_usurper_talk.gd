extends RefCounted
## The Usurper's answer to Mission Talk: who is who (UsurperDirector.talk_cast()), which moments are true and when, and that the answer only
## reads. The world is test_usurper.gd's.

const Usurper := preload("res://tests/test_usurper.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
const Tier2Kit := preload("res://tests/tier2_kit.gd")

const MOMENTS: Array[StringName] = [&"street", &"yard", &"wall", &"market", &"outspoken", &"arrest", &"jailed", &"friend",
	&"three_friends", &"vey_out", &"brask_out", &"one_out", &"both_out", &"shut", &"replaced", &"accused", &"wardens", &"march", &"council",
	&"gathered"]
const ROLES: Array[StringName] = [&"vey", &"veyman", &"sworn", &"brask", &"braskman", &"oren", &"councillor", &"stranger",
	&"outspoken", &"arrested", &"warden", &"prisoner", &"friend", &"veyinside", &"standin", &"witness", &"undecided", &"asker"]


static func run(t) -> void:
	_lists(t)
	_start(t)
	_rivals(t)
	_oren(t)
	_council_people(t)
	_outs(t)
	_shut_in(t)
	_replaced(t)
	_march(t)
	_arrest(t)
	_council(t)
	_end(t)
	_read_only(t)
	Person.frame_no = -1


static func _cast(d: UsurperDirector, eye := Vector2.INF) -> TalkCast:
	var c := TalkCast.new()
	c.eye = eye
	d.talk_cast(c)
	return c


static func _is(d: UsurperDirector, moment: StringName) -> bool:
	return _cast(d).now.get(moment, false)


## Whether exactly the people of `want` hold `role`.
static func _holds(d: UsurperDirector, role: StringName, want: Array) -> bool:
	var got: Array = _cast(d).people.get(role, [])
	if got.size() != want.size():
		return false
	for one: Variant in want:
		if not got.has(one):
			return false
	return true


static func _world(sworn := false) -> Dictionary:
	var s := Usurper._world(0, sworn)
	Tier2Kit.walk(s, 0.5)
	return s


static func _kill(s: Dictionary, p: Person) -> void:
	(s.crowd as Crowd)._field.kill(p, &"doom")


static func _lists(t) -> void:
	t.check(UsurperDirector.TALK_MOMENTS == MOMENTS, "the director's moments are the table's")
	t.check(UsurperDirector.TALK_ROLES == ROLES, "the director's roles are the table's")


static func _start(t) -> void:
	var s := _world()
	var d := Usurper._d(s)
	var c := _cast(d)
	var true_now := c.now.keys()
	true_now.sort()
	var want: Array = [&"market", &"outspoken", &"street", &"wall", &"yard"]
	want.sort()
	t.check(true_now == want, "at the start: street, yard, wall, market, outspoken and nothing else (%s)" % [true_now])
	t.check(d.talk_rows() == UsurperScenes.ROWS, "its words are the Usurper's")
	t.check(_holds(d, &"vey", [d.vey]) and _holds(d, &"brask", [d.brask]) and _holds(d, &"oren", [d.oren]), "the three officers")
	t.check(_holds(d, &"veyman", d.men[&"vey"]) and _holds(d, &"braskman", d.men[&"brask"]) and _holds(d, &"stranger", d.strangers),
		"Vey's men, Brask's drill, the two strangers")
	t.check(_holds(d, &"councillor", d.councillors) and _holds(d, &"outspoken", Usurper._of_kind(d, &"outspoken"))
		and not c.people.has(&"friend"), "six councillors not won, two of them outspoken, no friend")
	t.check(c.places == [d.vey.ground_pos, d._yard.get_center()], "danger is feared for Vey and the yard (%s)" % str(c.places))
	t.check((c.near.get(&"witness") as Vector2).distance_to(d.oren.ground_pos) < 0.5 and not c.near.has(&"bystander") and c.voices.is_empty(),
		"a witness is sought where Oren is; no voice yet")
	ClarityKit.done(s)


static func _rivals(t) -> void:
	for r: StringName in [&"vey", &"brask"]:
		var moment := &"street" if r == &"vey" else &"yard"
		var man := &"veyman" if r == &"vey" else &"braskman"
		var s := _world()
		var d := Usurper._d(s)
		var p: Person = d.person_of(r)
		var was := p.ground_pos
		p.inside = true
		t.check(not _is(d, moment) and not _cast(d).people.has(r), "%s indoors: no %s" % [r, moment])
		p.inside = false
		Kit.arrive(p, ClarityKit.outside_point(was))
		t.check(not _is(d, moment) and not _cast(d).people.has(r), "%s past the walls: no %s" % [r, moment])
		Kit.arrive(p, was)
		t.check(_is(d, moment), "%s back" % moment)
		var first: Person = d.men[r][0]
		var rest: Array = (d.men[r] as Array).slice(1)
		Kit.free_body(s, first)
		t.check(_holds(d, man, rest), "a freed man of %s is skipped" % r)
		Kit.free_body(s, p)
		t.check(not _is(d, moment) and not _cast(d).people.has(r), "%s freed: no %s, no error" % [r, moment])
		ClarityKit.done(s)
	var s := _world(true)
	var d := Usurper._d(s)
	t.check(_holds(d, &"sworn", d.sworn[&"vey"]), "Vey's two sworn men")
	_kill(s, d.sworn[&"vey"][0])
	t.check(_holds(d, &"sworn", [d.sworn[&"vey"][1]]), "a dead one is not")
	ClarityKit.done(s)


static func _oren(t) -> void:
	var s := _world()
	var d := Usurper._d(s)
	var was := d.oren.ground_pos
	Kit.arrive(d.oren, Vector2(3.5, 8.5))
	t.check(not _is(d, &"wall") and _holds(d, &"oren", [d.oren]), "away from his beat he is not on his wall")
	Kit.arrive(d.oren, was)
	t.check(_is(d, &"wall"), "on it again")
	d._called = true
	t.check(not _is(d, &"wall"), "once the council is called: not the wall")
	d._called = false
	d.oren.inside = true
	t.check(not _is(d, &"wall") and not _cast(d).people.has(&"oren"), "indoors: no Oren")
	d.oren.inside = false
	d.ledger.fall(&"vey", &"death", &"doom", false)
	t.check(_is(d, &"accused") and not _is(d, &"wall"), "accused: not the unaccused man on the wall")
	Kit.free_body(s, d.oren)
	t.check(not _is(d, &"wall") and not _is(d, &"accused") and not _cast(d).people.has(&"oren"), "freed: nothing of him, no error")
	ClarityKit.done(s)


static func _council_people(t) -> void:
	var s := _world()
	var d := Usurper._d(s)
	t.check(not _is(d, &"friend"), "no friend yet")
	var und := Usurper._of_kind(d, &"undecided")
	t.check(_holds(d, &"undecided", und) and _holds(d, &"asker", d.strangers), "two pairs chat: each undecided and the stranger beside him")
	var home := d.strangers[1].ground_pos
	d.strangers[1].ground_pos = home + (home - und[1].ground_pos)  # twice as far: 4.0
	t.check(_holds(d, &"undecided", [und[0]]) and _holds(d, &"asker", [d.strangers[0]]), "one who walked off is no longer in the chat, nor is his councillor")
	d.strangers[1].ground_pos = home
	d._win(und[0])
	t.check(_holds(d, &"undecided", [und[1]]) and _holds(d, &"asker", [d.strangers[1]]), "one won: his stranger does not turn to the other councillor")
	t.check(_is(d, &"friend") and not _is(d, &"three_friends") and _holds(d, &"friend", [und[0]])
		and not (_cast(d).people[&"councillor"] as Array).has(und[0]), "one won: friend, and no councillor any more")
	d._win(und[1])
	d._win(Usurper._guest_of(d, &"vey"))
	t.check(_is(d, &"three_friends"), "three: three_friends")
	_kill(s, und[1])
	t.check(not _is(d, &"three_friends") and _is(d, &"friend"), "one dies: not three")
	for p in d.councillors:
		if Usurper._alive(p):
			d._win(p)
	t.check(not _is(d, &"market") and not _cast(d).people.has(&"councillor"), "all won: no councillor, no market")
	var out := Usurper._of_kind(d, &"outspoken")
	out[0].inside = true
	t.check(_holds(d, &"outspoken", [out[1]]) and _is(d, &"outspoken"), "an outspoken one indoors is not there")
	Kit.free_body(s, out[0])
	Kit.free_body(s, out[1])
	Kit.free_body(s, d.strangers[0])
	t.check(not _is(d, &"outspoken") and not _cast(d).people.has(&"outspoken") and _holds(d, &"stranger", [d.strangers[1]]),
		"freed ones are skipped")
	ClarityKit.done(s)


static func _outs(t) -> void:
	var s := _world()
	var d := Usurper._d(s)
	t.check(not _is(d, &"vey_out") and not _is(d, &"one_out") and not _is(d, &"both_out"), "both command at first")
	d.ledger.fall(&"vey", &"disgrace", &"trance", true)
	var c := _cast(d)
	t.check(c.now.get(&"vey_out", false) and c.now.get(&"one_out", false) and not c.now.get(&"brask_out", false)
		and not c.now.get(&"street", false) and not c.people.has(&"vey") and c.people.has(&"veyman"), "Vey out: his men remain")
	d.ledger.fall(&"brask", &"death", &"death", true)
	c = _cast(d)
	t.check(c.now.get(&"both_out", false) and c.now.get(&"brask_out", false) and not c.now.get(&"one_out", false)
		and not c.now.get(&"yard", false) and not c.people.has(&"brask"), "both out")
	ClarityKit.done(s)


static func _shut_in(t) -> void:
	var s := _world()
	var d := Usurper._d(s)
	d.ledger.fall(&"brask", &"disgrace", &"trance", true)
	Tier2Kit.walk(s, 0.5)
	t.check(d.vey_shut() and not _is(d, &"shut") and not _is(d, &"street"), "called to the house, still walking: neither street nor shut")
	for i in 120:
		Tier2Kit.walk(s, 0.5)
		if d.vey.inside:
			break
	var c := _cast(d)
	t.check(c.now.get(&"shut", false) and c.voices.get(&"veyinside") == d._cells_at and not c.people.has(&"vey"),
		"inside: shut, a voice at the door")
	t.check(c.near.get(&"bystander") == d._cells_at, "people are sought at the door")
	var temple := Places.rect(&"temple")
	var at := d._walkable(Vector2(temple.get_center().x, temple.end.y + 0.5))
	t.check(_cast(d, at).near.get(&"bystander") == at, "or at the Temple, the eye there")
	for i in 120:
		Tier2Kit.walk(s, 0.5)
		if not d.vey.inside:
			break
	c = _cast(d)
	t.check(not c.near.has(&"bystander"), "while he shows himself nobody says he hides")
	t.check(c.now.get(&"shut", false) and not c.voices.has(&"veyinside") and c.people.get(&"vey", []) == [d.vey]
		and not c.now.get(&"street", false), "at the door: still shut in, no voice from inside")
	d.watch_house.destroy(d.watch_house.center(), &"blast")
	t.check(not _is(d, &"shut"), "the Watch House down: not shut")
	ClarityKit.done(s)


static func _replaced(t) -> void:
	var s := _world(true)
	var d := Usurper._d(s)
	Tier2Kit.walk(s, 0.5)
	t.check(not _is(d, &"replaced"), "nobody in another's place")
	var old := d.vey
	_kill(s, old)
	Tier2Kit.walk(s, 1.0)
	var c := _cast(d)
	t.check(d.replaced(&"vey") and c.now.get(&"replaced", false) and c.people.get(&"standin", []) == [d.vey], "a sworn man holds it")
	t.check(not c.people.has(&"vey") and not c.now.get(&"street", false) and not c.people.has(&"sworn"), "he is not Vey himself")
	d.vey.inside = true
	t.check(_is(d, &"replaced") and not _cast(d).people.has(&"standin"), "indoors he holds it still, and says nothing")
	d.vey.inside = false
	d.ledger.fall(&"vey", &"disgrace", &"trance", true)
	t.check(not _is(d, &"replaced") and _is(d, &"vey_out") and not _cast(d).people.has(&"standin"), "out too: nobody holds it")
	ClarityKit.done(s)
	# The stand-in shut in after Brask's fall is not the Captain: no word of him hiding.
	s = _world(true)
	d = Usurper._d(s)
	_kill(s, d.vey)
	Tier2Kit.walk(s, 1.0)
	d.ledger.fall(&"brask", &"disgrace", &"trance", true)
	for i in 120:
		Tier2Kit.walk(s, 0.5)
		if d.vey.inside:
			break
	c = _cast(d)
	t.check(d.replaced(&"vey") and d.vey.inside and not c.now.get(&"shut", false) and not c.voices.has(&"veyinside")
		and not c.near.has(&"bystander"), "the stand-in indoors: not shut, no voice, nobody says it")
	ClarityKit.done(s)


static func _march(t) -> void:
	var s := _world()
	var d := Usurper._d(s)
	d.ledger.fall(&"vey", &"death", &"doom", false)
	t.check(not _is(d, &"wardens") and not _is(d, &"march"), "no warden yet")
	d._begin_seize()
	t.check(_is(d, &"wardens") and not _is(d, &"march") and _holds(d, &"warden", d.wardens), "they come for him")
	for i in 120:
		Tier2Kit.walk(s, 0.5)
		if d._march == &"march":
			break
	t.check(_is(d, &"march") and not _is(d, &"wardens") and _holds(d, &"warden", d.wardens), "they march him")
	Kit.free_body(s, d.wardens[0])
	t.check(_holds(d, &"warden", [d.wardens[1]]) and _is(d, &"march"), "a freed warden is skipped")
	_kill(s, d.wardens[1])
	t.check(not _is(d, &"march") and not _cast(d).people.has(&"warden"), "no warden left: no march")
	ClarityKit.done(s)


static func _arrest(t) -> void:
	var s := _world()
	var d := Usurper._d(s)
	Tier2Kit.run(s, UsurperDirector.ARREST_AT[0])
	var a: Dictionary = d.arrests[0]
	var who: Person = a.who
	t.check(a.state == &"seize" and not _is(d, &"arrest") and (_cast(d).people[&"outspoken"] as Array).has(who), "coming: not yet an arrest")
	for i in 120:
		Tier2Kit.walk(s, 0.5)
		if a.state == &"march":
			break
	var c := _cast(d)
	t.check(c.now.get(&"arrest", false) and c.people.get(&"arrested", []) == [who] and _holds(d, &"warden", a.wardens),
		"marched off: arrest, arrested, warden")
	t.check(not (c.people.get(&"outspoken", []) as Array).has(who) and not (c.people.get(&"councillor", []) as Array).has(who),
		"the arrested one is neither free nor a councillor at large")
	# Oren's march at the same time: the one the player looks at is told.
	d.ledger.fall(&"vey", &"death", &"doom", false)
	d._begin_seize()
	var mine := _cast(d, d.oren.ground_pos)
	var theirs := _cast(d, who.ground_pos)
	t.check(mine.now.get(&"wardens", false) and not mine.now.get(&"arrest", false) and mine.people.get(&"warden", []) == d.wardens,
		"the eye on Oren: his wardens")
	t.check(theirs.now.get(&"arrest", false) and not theirs.now.get(&"wardens", false) and theirs.people.get(&"warden", []) != d.wardens,
		"the eye on the arrest: its wardens")
	d._lose(&"cells", "x")
	var last := _cast(d, who.ground_pos)
	t.check(last.people.get(&"warden", []) == d.wardens and not last.people.has(&"arrested"),
		"the night lost at the cells: Oren's wardens, whatever the eye is on")
	ClarityKit.done(s)
	# And into the cells, in a night where nobody comes for Oren.
	s = _world()
	d = Usurper._d(s)
	Tier2Kit.run(s, UsurperDirector.ARREST_AT[0])
	a = d.arrests[0]
	who = a.who as Person
	for i in 400:
		if d.jailed(who):
			break
		Tier2Kit.walk(s, 0.5)
	c = _cast(d)
	t.check(d.jailed(who) and c.now.get(&"jailed", false) and c.voices.get(&"prisoner") == d._cells_at
		and not (c.people.get(&"arrested", []) as Array).has(who), "in the cells: jailed, a voice at the door")
	Kit.free_body(s, who)
	t.check(not _is(d, &"jailed") and not _cast(d).voices.has(&"prisoner"), "gone: no voice")
	ClarityKit.done(s)


static func _council(t) -> void:
	var s := _world()
	var d := Usurper._d(s)
	t.check(not _is(d, &"council"), "not called")
	d._called = true
	t.check(_is(d, &"council") and not _is(d, &"gathered"), "called")
	Usurper._both_out(d)
	Kit.arrive(d.oren, d._council_at)
	t.check(_is(d, &"gathered"), "Oren at the council's door")
	d.oren.inside = true
	t.check(not _is(d, &"gathered"), "indoors he does not stand there")
	d.oren.inside = false
	d._seated = true
	t.check(not _is(d, &"council") and not _is(d, &"gathered") and not _is(d, &"market"), "seated: no council, no market")
	ClarityKit.done(s)


static func _end(t) -> void:
	var s := _world()
	var d := Usurper._d(s)
	var at := d.oren.ground_pos
	Kit.free_body(s, d.oren)
	Tier2Kit.walk(s, 0.5)
	t.check((_cast(d).near.get(&"witness") as Vector2).distance_to(at) < 0.5, "Oren gone: a witness where he was last")
	d._lose(&"council", "x")
	t.check(_cast(d).near.get(&"witness") == d._cells_at, "the council lost: at the Watch House")
	ClarityKit.done(s)


## Everything the director holds that a read could change, as text.
static func _private(d: UsurperDirector) -> Dictionary:
	var out := {}
	for p: Dictionary in d.get_property_list():
		var name := String(p.name)
		if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE and name.begins_with("_"):
			out[name] = str(d.get(name))
	return out


static func _read_only(t) -> void:
	var s := _world(true)
	var d := Usurper._d(s)
	d.ledger.fall(&"brask", &"death", &"doom", false)
	d._begin_seize()
	Tier2Kit.walk(s, 30.0)
	var vars := _private(d)
	var tags := d.tags().map(func(m: MapTag) -> String: return m.label)
	var before := ClarityKit.snapshot(s)
	for k in 200:
		d.talk_cast(TalkCast.new())
	t.check(vars.size() > 10 and _private(d) == vars, "200 asks change no variable of the director")
	t.check(d.tags().map(func(m: MapTag) -> String: return m.label) == tags, "nor its tags")
	t.check(ClarityKit.snapshot(s) == before, "nor the world")
	ClarityKit.done(s)
