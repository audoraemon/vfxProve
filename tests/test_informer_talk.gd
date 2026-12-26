extends RefCounted
## The Informer's answer to Mission Talk: who is who (InformerDirector.talk_cast()), which moments are true and when, that nothing of
## the informer is told before he is found, and that the answer only reads. The helpers are test_informer.gd's.

const Inf := preload("res://tests/test_informer.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
const LambTalk := preload("res://tests/test_lamb_talk.gd")

const MOMENTS: Array[StringName] = [&"idle", &"word", &"turned", &"turned_two", &"found", &"hiding", &"tolled"]
const ROLES: Array[StringName] = [&"idle", &"pal", &"contact", &"friend", &"done", &"donefriend", &"informer", &"witness"]


static func run(t) -> void:
	_secret(t)
	_lists(t)
	_start(t)
	_word(t)
	_away(t)
	_turned(t)
	_found(t)
	_lost(t)
	_names(t)
	_tolled(t)
	_read_only(t)
	Person.frame_no = -1


static func _cast(d: InformerDirector, eye := Vector2.INF) -> TalkCast:
	var c := TalkCast.new()
	c.eye = eye
	d.talk_cast(c)
	return c


static func _is(d: InformerDirector, moment: StringName) -> bool:
	return _cast(d).now.get(moment, false)


## Whether exactly the people of `want` hold `role`.
static func _holds(d: InformerDirector, role: StringName, want: Array) -> bool:
	var got: Array = _cast(d).people.get(role, [])
	if got.size() != want.size():
		return false
	for one: Variant in want:
		if not got.has(one):
			return false
	return true


## A cast as text, its people by where they stand, so that two nights can be compared.
static func _told(c: TalkCast) -> String:
	var people := {}
	for role: StringName in c.people:
		people[role] = (c.people[role] as Array).map(func(p: Person) -> String: return str(p.ground_pos.snappedf(0.01)))
	return str([people, c.voices, c.near, c.places, c.now])


## The power's grip on `c`'s contact has passed.
static func _free(c: InformerDirector.Contact) -> void:
	(c.man as Person).mind = Person.Mind.CALM


## `c`'s company back at their spots.
static func _stand(c: InformerDirector.Contact) -> void:
	for k in c.company.size():
		Kit.arrive(c.company[k], c.spots[k])


## Where every contact stands, one of the lists a talk draws from.
static func _men(d: InformerDirector, from := 0) -> Array:
	return d.contacts.slice(from).map(func(c: InformerDirector.Contact) -> Variant: return c.man)


static func _secret(t) -> void:
	var told := []
	for at: Vector2 in [InformerDirector.LODGING_AT, Vector2(12.0, 10.0)]:
		var s := Kit.world(MissionBook.informer(), null, func(e: MissionDirector, _r: Rules) -> void: (e as InformerDirector).lodging_at = at)
		var d: InformerDirector = s.d
		var night := [d.lodging.center(), d.quarries[0].target.ground_pos, _told(_cast(d)), _told(_cast(d, at))]
		d._visit(0)
		night.append(_told(_cast(d)))
		told.append(night)
		ClarityKit.done(s)
	t.check(told[0][0] != told[1][0] and told[0][1] != told[1][1], "the two nights lodge him apart")
	t.check(told[0].slice(2) == told[1].slice(2), "and give the same cast, word come or not")
	var s := Inf._world()
	var d: InformerDirector = s.d
	Inf._turn_all(s, d)
	d.found = false  # all but the finding, so that every list is in play
	var q := d.quarries[0]
	var eyes := [Vector2.INF, q.target.ground_pos, d.hide_door]
	var before := eyes.map(func(e: Vector2) -> String: return _told(_cast(d, e)))
	d.hideout = d.contacts[0].house
	d.hide_door = d.contacts[0].door
	d.lodging = d.contacts[1].house
	q.target = (s.crowd as Crowd).citizens.back()
	q.target.ground_pos = d.contacts[0].door
	var after := eyes.map(func(e: Vector2) -> String: return _told(_cast(d, e)))
	t.check(before == after, "another informer, lodging and hiding place: the same cast")
	var c := _cast(d)
	t.check(not c.people.has(&"informer") and not c.voices.has(&"informer"), "nobody is him")
	ClarityKit.done(s)


static func _lists(t) -> void:
	t.check(InformerDirector.TALK_MOMENTS == MOMENTS, "the director's moments are the table's")
	t.check(InformerDirector.TALK_ROLES == ROLES, "the director's roles are the table's")


static func _start(t) -> void:
	var s := Inf._world()
	var d: InformerDirector = s.d
	var c := _cast(d)
	t.check(c.now.keys() == [&"idle"], "at the start only idle (%s)" % [c.now.keys()])
	var mates: Array = []
	for one in d.contacts:
		mates.append_array(one.company)
	t.check(_holds(d, &"idle", _men(d)) and _holds(d, &"pal", mates), "four idle, their company pals")
	t.check(c.places == d.contacts.map(func(one: InformerDirector.Contact) -> Vector2: return one.door), "a danger at a door is theirs")
	t.check(c.near.get(&"witness") == d.safe_at and c.near.get(&"bystander") == d.safe_at and c.voices.is_empty(), "the Temple's door")
	t.check(d.talk_rows() == InformerScenes.ROWS, "the rows are the file's")
	var one := d.contacts[0].man as Person
	one.inside = true
	t.check(not _cast(d).people.get(&"idle", []).has(one), "indoors: no role")
	one.inside = false
	Kit.arrive(one, Vector2(500.0, 500.0))
	t.check(not _cast(d).people.get(&"idle", []).has(one), "beyond the walls: none")
	var mate := d.contacts[1].company[0] as Person
	Kit.free_body(s, mate)
	t.check(not _cast(d).people.get(&"pal", []).has(mate) and _cast(d).people[&"pal"].size() == mates.size() - 1, "a freed pal is skipped")
	for man: Variant in _men(d):
		(man as Person).inside = true
	t.check(not _is(d, &"idle") and not _cast(d).people.has(&"idle"), "none there: not idle")
	ClarityKit.done(s)


static func _word(t) -> void:
	var s := Inf._world()
	var d: InformerDirector = s.d
	var first := d.contacts[0]
	t.check(not _is(d, &"word") and not _cast(d).people.has(&"contact") and not _cast(d).people.has(&"friend"), "no word yet")
	d._visit(0)
	t.check(_is(d, &"word") and _is(d, &"idle"), "word, and others still wait")
	t.check(_holds(d, &"contact", [first.man]) and _holds(d, &"friend", first.company), "the contact and his company")
	t.check(_holds(d, &"idle", _men(d, 1)) and not _cast(d).people[&"pal"].has(first.company[0]), "who has word is not idle")
	(first.man as Person).inside = true
	t.check(not _is(d, &"word") and not _cast(d).people.has(&"contact"), "indoors: not there")
	(first.man as Person).inside = false
	Inf._clear(d, first)
	Inf._whisper(s, first)
	t.check(first.turned and not _is(d, &"word") and not _cast(d).people.has(&"contact") and not _cast(d).people.has(&"friend"), "turned")
	ClarityKit.done(s)


## A contact or a friend led off the door says nothing of standing at it, and has his words again once back.
static func _away(t) -> void:
	var s := Inf._world()
	var d: InformerDirector = s.d
	var c := d.contacts[0]
	var man := c.man as Person
	var mate := c.company[0] as Person
	var off := c.door + Vector2(InformerDirector.INF_TALK_DOOR + 1.0, 0.0)
	for word: bool in [false, true]:
		if word:
			d._visit(0)
		var role: StringName = &"contact" if word else &"idle"
		var friends: StringName = &"friend" if word else &"pal"
		Kit.arrive(man, off)
		t.check(not _cast(d).people.get(role, []).has(man) and _cast(d).people.get(friends, []).has(mate), "%s led off: no role" % role)
		t.check(not word or not _is(d, &"word"), "and no word moment")
		Kit.arrive(man, c.door)
		t.check(_cast(d).people.get(role, []).has(man) and _is(d, &"word" if word else &"idle"), "%s back: it again" % role)
		Kit.arrive(mate, off)
		t.check(not _cast(d).people.get(friends, []).has(mate), "%s led off: no role" % friends)
		Kit.arrive(mate, c.spots[0])
		t.check(_cast(d).people.get(friends, []).has(mate), "%s back" % friends)
	for one: Variant in _men(d, 1):
		Kit.arrive(one, (one as Person).ground_pos + Vector2(InformerDirector.INF_TALK_DOOR + 1.0, 0.0))
	t.check(not _is(d, &"idle"), "no contact without word at his door: not idle")
	Kit.arrive(mate, off)
	(s.crowd as Crowd)._field.kill(man, &"doom")
	t.check(d.cold and not _cast(d).people[&"friend"].has(mate) and _cast(d).people[&"friend"].size() == c.company.size() - 1,
		"lost: only the company still by the door")
	ClarityKit.done(s)


static func _turned(t) -> void:
	var s := Inf._world()
	var d: InformerDirector = s.d
	var first := d.contacts[0]
	var second := d.contacts[1]
	t.check(not _is(d, &"turned") and not _cast(d).people.has(&"done") and not _cast(d).people.has(&"donefriend"), "none has talked")
	d._visit(0)
	Inf._clear(d, first)
	Inf._whisper(s, first)
	t.check(first.turned and not _is(d, &"turned"), "still held: nothing to say yet")
	_free(first)
	t.check(_is(d, &"turned") and not _is(d, &"turned_two"), "one has")
	t.check(_holds(d, &"done", [first.man]), "he is done")
	_stand(first)  # _clear() had sent them off so that nobody saw the whisper
	t.check(_holds(d, &"donefriend", first.company), "his company at the door")
	var mate := first.company[0] as Person
	Kit.arrive(mate, first.door + Vector2(InformerDirector.INF_TALK_DOOR + 1.0, 0.0))
	t.check(not _cast(d).people.get(&"donefriend", []).has(mate), "gone from the door")
	d._visit(1)
	Inf._clear(d, second)
	Inf._whisper(s, second)
	t.check(_is(d, &"turned") and not _is(d, &"turned_two"), "the second is still held")
	_free(second)
	t.check(_is(d, &"turned_two") and _holds(d, &"done", [first.man, second.man]), "two have")
	_stand(second)
	t.check(_holds(d, &"donefriend", second.company), "the company of the last")
	t.check(LambTalk.said(s, InformerScenes.ROWS, "People mutter to themselves now."), "two bystanders at the Temple's door say it")
	(first.man as Person).inside = true
	t.check(_holds(d, &"done", [second.man]), "indoors: not done's")
	Kit.free_body(s, second.man as Person)
	t.check(not _cast(d).people.has(&"done") and _is(d, &"turned_two"), "a freed one is skipped; they talked")
	t.check(not d.cold, "his death after his turn is nothing")
	ClarityKit.done(s)


static func _found(t) -> void:
	var s := Inf._world()
	var d: InformerDirector = s.d
	var q := d.quarries[0]
	t.check(not _is(d, &"found") and not _is(d, &"hiding"), "not yet")
	Inf._turn_all(s, d)
	var c := _cast(d)
	t.check(c.now.get(&"found", false) and _holds(d, &"informer", [q.target]), "found, in the street")
	t.check(c.near.get(&"bystander") == q.target.ground_pos and c.places.is_empty(), "bystanders by him; no door to fear for")
	Kit.arrive(q.target, Vector2(500.0, 500.0))
	t.check(not _is(d, &"found") and not _cast(d).people.has(&"informer"), "beyond the walls: not there")
	Kit.arrive(q.target, d.hide_door)
	d._alarm(q)
	Kit.arrive(q.target, d.hide_door)
	d._arrive(q)
	c = _cast(d)
	t.check(q.state == AssassinateDirector.State.HIDING and c.now.get(&"hiding", false) and not c.now.get(&"found", false)
		and not c.people.has(&"informer") and not c.voices.has(&"informer"), "hiding: run indoors, nobody to see or hear")
	d._come_out(q)
	q.state = AssassinateDirector.State.WALKING
	t.check(_is(d, &"found") and not _is(d, &"hiding") and _holds(d, &"informer", [q.target]), "out again")
	Kit.free_body(s, q.target)
	t.check(not _is(d, &"found") and not _cast(d).people.has(&"informer"), "dead and freed")
	ClarityKit.done(s)


static func _lost(t) -> void:
	var s := Inf._world()
	var d: InformerDirector = s.d
	var second := d.contacts[1]
	(s.crowd as Crowd)._field.kill(second.man as Person, &"doom")
	var c := _cast(d)
	t.check(d.cold and c.near.get(&"witness") == second.door and _holds(d, &"friend", second.company), "the lost one's door and company")
	t.check(not c.people.has(&"idle") and not c.people.has(&"contact") and not c.people.has(&"pal"), "nobody else")
	t.check(_last(s, "cold") == _words(&"end_cold", &"friend"), "and they say it")
	ClarityKit.done(s)


static func _names(t) -> void:
	var s := Inf._world()
	var d: InformerDirector = s.d
	for i in d.contacts.size():
		d._visit(i)
	d._names_in()
	t.check(not d.found and _cast(d).near.get(&"witness") == d.safe_at and not _is(d, &"found") and not _cast(d).voices.has(&"informer"),
		"by the back lanes: nobody has seen him")
	ClarityKit.done(s)
	s = Inf._world()
	d = s.d
	Inf._turn_all(s, d)
	var q := d.quarries[0]
	Kit.arrive(q.target, d.safe_at)
	d._reach_safe(q)
	var c := _cast(d)
	t.check(c.now.get(&"found", false) and c.voices.get(&"informer") == d.safe_at and not c.people.has(&"informer"), "in: heard at the door")
	t.check(_last(s, "names") == _words(&"end_names", &"informer"), "and he says it")
	ClarityKit.done(s)


## The words of the row `role` says at `when`.
static func _words(when: StringName, role: StringName) -> String:
	for row: Dictionary in InformerScenes.ROWS:
		if row.when == when and row.say[0][0] == role:
			return row.say[0][1]
	return "no such row"


## The line the night ends with for `reason`, "" for none.
static func _last(s: Dictionary, reason: String) -> String:
	var live := Settings.live_talk
	Settings.live_talk = true
	var talk := MissionTalk.new().setup(null, s.crowd, 5)
	talk.attach((s.d as MissionDirector).rules)
	talk.finish(reason, false)
	var out: String = talk.loud.lines[0] if talk.loud != null else ""
	talk.leave_town()
	talk.free()
	Settings.live_talk = live
	return out


static func _tolled(t) -> void:
	var s := Inf._world()
	var d: InformerDirector = s.d
	var rules: Rules = s.rules
	var lw := LanternWatch.new().setup(rules, s.crowd, s.town, null, rules.mission.lantern)
	rules.lantern = lw
	t.check(not _is(d, &"tolled"), "no bell")
	lw.tolled = true
	t.check(_is(d, &"tolled"), "tolled")
	ClarityKit.done(s)


static func _read_only(t) -> void:
	for path: String in ["turned", "found", "lost"]:
		var s := Inf._world()
		var d: InformerDirector = s.d
		if path == "found":
			Inf._turn_all(s, d)
		else:
			d._visit(0)
			Inf._clear(d, d.contacts[0])
			Inf._whisper(s, d.contacts[0])
		if path == "lost":
			(s.crowd as Crowd)._field.kill(d.contacts[1].man as Person, &"doom")
		Kit.run_for(s, 3.0)
		t.check(d.found == (path == "found") and d.cold == (path == "lost"), "%s: on that path" % path)
		var vars := LambTalk._private(d)
		var tags := d.tags().map(func(m: MapTag) -> String: return m.label)
		var before := ClarityKit.snapshot(s)
		for k in 200:
			d.talk_cast(TalkCast.new())
		t.check(vars.size() > 10 and LambTalk._private(d) == vars, "%s: 200 asks change no variable of the director" % path)
		t.check(d.tags().map(func(m: MapTag) -> String: return m.label) == tags and ClarityKit.snapshot(s) == before, "nor its tags or the world")
		ClarityKit.done(s)
