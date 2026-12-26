extends RefCounted
## The King's Tribute's answer to Mission Talk: who is who (TributeDirector.talk_cast()), which moments are true and when, the places a witness
## and two bystanders are sought at, and that the answer only reads. The world is test_tribute_rework.gd's.

const Rework := preload("res://tests/test_tribute_rework.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")

const MOMENTS: Array[StringName] = [&"round", &"escorted", &"knock", &"carry", &"homeward", &"secured", &"one_down", &"last_one", &"murder",
	&"deputy", &"dropped", &"shut", &"sealed", &"ruined"]
const ROLES: Array[StringName] = [&"collector", &"knocker", &"debtor", &"homeward", &"escort", &"deputy", &"home", &"witness"]
const DT := 0.05


static func run(t) -> void:
	var views := [Person.view, Structure.view]  # (as in test_tribute_rework.gd: off screen a person does not step in a headless loop)
	Person.view = Rect2()
	Structure.view = Rect2()
	_lists(t)
	_start(t)
	_knock(t)
	_homeward(t)
	_removals(t)
	_murder(t)
	_losses(t)
	_two_events(t)
	_two_owners(t)
	_doorless(t)
	_gone(t)
	_won(t)
	_tier2(t)
	_read_only(t)
	Person.view = views[0]
	Structure.view = views[1]
	Person.frame_no = -1


static func _cast(d: TributeDirector, eye := Vector2.INF) -> TalkCast:
	var c := TalkCast.new()
	c.eye = eye
	d.talk_cast(c)
	return c


static func _is(d: TributeDirector, moment: StringName) -> bool:
	return _cast(d).now.get(moment, false)


## Whether exactly the people of `want` hold `role`.
static func _holds(d: TributeDirector, role: StringName, want: Array) -> bool:
	var got: Array = _cast(d).people.get(role, [])
	if got.size() != want.size():
		return false
	for one: Variant in want:
		if not got.has(one):
			return false
	return true


static func _targets(d: TributeDirector, which: Array) -> Array:
	return which.map(func(i: int) -> Person: return d.quarries[i].target)


## The news is old: past the time a reaction to it may wait.
static func _old_news(d: TributeDirector) -> void:
	d._clock += d.mission_delta(TributeDirector.TALK_NEWS) + 1.0


static func _lists(t) -> void:
	t.check(TributeDirector.TALK_MOMENTS == MOMENTS, "the director's moments are the table's")
	t.check(TributeDirector.TALK_ROLES == ROLES, "the director's roles are the table's")
	var old := TaxCollectorDirector.new()
	var c := TalkCast.new()
	old.talk_cast(c)
	t.check(old.talk_rows().is_empty() and c.people.is_empty() and c.now.is_empty(), "the single-star Tax Collector has no words")


static func _start(t) -> void:
	var s := Rework._world()
	var d: TributeDirector = s.d
	var c := _cast(d)
	t.check(c.now.keys() == [&"round"], "at the start: the round and nothing else (%s)" % [c.now.keys()])
	t.check(_holds(d, &"collector", _targets(d, [0, 1, 2])), "all three are collectors")
	t.check(c.places == _targets(d, [0, 1, 2]).map(func(p: Person) -> Vector2: return p.ground_pos), "a danger is feared for them")
	t.check(c.near.get(&"witness") == d.treasury() and not c.near.has(&"bystander"), "a witness is sought at the Treasury, bystanders nowhere yet")
	var doors: Array = d.houses().map(func(h: Structure) -> Vector2: return d.house_door(h))
	t.check(c.voices.get(&"home") in doors and not c.voices.has(&"debtor"), "a voice at a door still to come")
	var far: Vector2 = doors.back()
	t.check(_cast(d, far).voices.get(&"home") == far, "the door nearest the eye")
	t.check(d.talk_rows() == TributeScenes.ROWS, "the rows are the file's")
	ClarityKit.done(s)


static func _knock(t) -> void:
	var s := Rework._world()
	var d: TributeDirector = s.d
	var a := d.quarries[0]
	var door: Vector2 = a.stop_doors[0]
	t.check(not _is(d, &"knock") and not _is(d, &"carry"), "before the knock: neither knock nor carry")
	Rework._knock_at(s, a)
	var c := _cast(d, door)
	t.check(c.now.get(&"knock", false) and _holds(d, &"knocker", [a.target]) and c.voices.get(&"debtor") == door, "he knocks: the collector and the voice at that door")
	t.check(c.voices.get(&"home") != door, "the other voice is at another door")
	var b := d.quarries[1]
	Rework._knock_at(s, b)
	c = _cast(d, b.stop_doors[0])
	t.check(c.voices.get(&"debtor") == b.stop_doors[0] and c.people[&"knocker"] == [b.target], "of two knocks, the one nearest the eye")
	Rework._run(s, TributeDirector.COLLECT + 0.5, false)
	t.check(not _is(d, &"knock") and _cast(d).people.get(&"knocker", []).is_empty() and not _cast(d).voices.has(&"debtor"), "after it: no knock, no knocker")
	t.check(_is(d, &"carry") and _holds(d, &"collector", [a.target, b.target]), "coin in the satchel: those who carry are the collectors")
	ClarityKit.done(s)


static func _homeward(t) -> void:
	var s := Rework._world()
	var d: TributeDirector = s.d
	var a := d.quarries[0]
	Rework._carrying(s, a, 2)
	t.check(not _is(d, &"homeward"), "a door left: not homeward")
	Rework._carrying(s, a, 1)
	t.check(_is(d, &"homeward") and _holds(d, &"homeward", [a.target]) and not _is(d, &"secured"), "no door left, coin with him: homeward")
	Rework._clear_round(s.crowd, a.target)
	Kit.arrive(a.target, d.treasury())
	Rework._run(s, AssassinateDirector.TICK + DT * 2.0, false)
	var c := _cast(d)
	t.check(c.now.get(&"secured", false) and not c.now.get(&"homeward", false), "at the Treasury: secured, homeward no longer")
	t.check(_holds(d, &"collector", _targets(d, [1, 2])) and c.people.get(&"homeward", []).is_empty(), "he is indoors and says nothing")
	t.check(c.near.get(&"bystander") == d.treasury(), "two bystanders are sought at the Treasury")
	var away := d.treasury() + Vector2(20.0, 0.0)
	t.check(_cast(d, away).near.get(&"witness") == away and _cast(d, d.treasury() + Vector2(2.0, 0.0)).near.get(&"witness") == d.treasury(),
		"a witness is sought at the Treasury, or where the player looks when that is elsewhere")
	var round_men := _targets(d, [1, 2])
	d.ledger.quota = d.ledger.secured
	Rework._carrying(s, d.quarries[1], 1)
	t.check(d.ledger.lost() and _holds(d, &"collector", round_men), "the night lost: every collector out of doors may have the last word")
	ClarityKit.done(s)
	s = Rework._world()
	d = s.d
	a = d.quarries[0]
	a.leg = a.stops.size()
	t.check(not _is(d, &"homeward"), "an empty satchel: not homeward")
	ClarityKit.done(s)


static func _removals(t) -> void:
	var s := Rework._world()
	var d: TributeDirector = s.d
	for q in d.quarries:
		Rework._clear_round(s.crowd, q.target)
	t.check(not _is(d, &"one_down") and not _is(d, &"last_one"), "nobody removed yet")
	Rework._kill(s, d.quarries[0])
	var taker: Person = null
	for i in [1, 2]:
		if d.quarries[i].stops.size() > 3:
			taker = d.quarries[i].target
	t.check(_is(d, &"one_down") and not _is(d, &"last_one") and not _is(d, &"murder"), "one removed unseen: one_down, no murder")
	t.check(taker != null and _holds(d, &"collector", [taker]), "while it is news, the one who got his doors speaks")
	_old_news(d)
	t.check(_holds(d, &"collector", _targets(d, [1, 2])), "later, all on the round")
	Kit.free_body(s, d.quarries[1].target)
	Rework._run(s, DT * 3.0, false)
	t.check(_is(d, &"last_one") and _holds(d, &"collector", _targets(d, [2])), "one left, a body freed: last_one")
	ClarityKit.done(s)


static func _murder(t) -> void:
	var s := Rework._world()
	var d: TributeDirector = s.d
	var q := d.quarries[0]
	var at := q.target.ground_pos
	var seer: Person = (s.crowd as Crowd).citizens.filter(func(p: Person) -> bool: return not d._is_collector(p))[0]
	Kit.arrive(seer, at + Vector2(1.0, 0.0))
	seer.inside = false
	Rework._kill(s, q)
	var c := _cast(d)
	t.check(c.now.get(&"murder", false) and c.near.get(&"bystander") == at, "a seen death: murder, and bystanders by the spot")
	ClarityKit.done(s)


static func _losses(t) -> void:
	# Dropped.
	var s := Rework._world()
	var d: TributeDirector = s.d
	var q := d.quarries[0]
	Rework._carrying(s, q, 1)
	Rework._clear_round(s.crowd, q.target)
	t.check(not _is(d, &"dropped"), "no satchel dropped yet")
	ClarityKit.apply(s, "scare", q.target)
	Rework._run(s, 0.6, false)
	t.check(_is(d, &"dropped") and _cast(d).near.get(&"bystander") == q.target.ground_pos, "dropped, and bystanders where it fell")
	ClarityKit.done(s)
	# Shut.
	s = Rework._world()
	d = s.d
	q = d.quarries[0]
	Rework._clear_round(s.crowd, q.target)
	Rework._knock_at(s, q)
	t.check(not _is(d, &"shut"), "no door shut yet")
	ClarityKit.apply(s, "confuse", q.target)
	Rework._run(s, DT * 3.0, false)
	t.check(_is(d, &"shut") and not _is(d, &"sealed") and not _is(d, &"ruined"), "confused at the door: shut")
	t.check(_cast(d).people.get(&"collector", []) in [[], [q.target]], "only he says he knocked")
	_old_news(d)
	t.check(_cast(d).people.get(&"collector", []).size() == 3, "later, all on the round")
	ClarityKit.done(s)
	# Sealed.
	s = Rework._world()
	d = s.d
	q = d.quarries[0]
	Rework._clear_round(s.crowd, q.target)
	Rework._seal(s, q.stop_doors[0])
	Rework._knock_at(s, q)
	t.check(_is(d, &"sealed") and not _is(d, &"shut") and _holds(d, &"collector", [q.target]), "sealed: the one at that door")
	ClarityKit.done(s)
	# Ruined.
	s = Rework._world()
	d = s.d
	var house := d.quarries[1].stops[2]
	var door := d.house_door(house)
	(s.crowd as Crowd).fires.ignite(house, 0.6)
	Rework._run(s, DT * 4.0, false)
	var c := _cast(d, door)
	t.check(c.now.get(&"ruined", false) and _holds(d, &"collector", _targets(d, [1])), "ruined: the collector whose debtor it was")
	t.check(c.near.get(&"bystander") == door and c.voices.get(&"home") != door, "bystanders by the house, no voice from it")
	ClarityKit.done(s)


## One street for the bystanders: the newest of their events alone is true, and sought where it happened, wherever the player looks.
static func _two_events(t) -> void:
	var s := Rework._world()
	var d: TributeDirector = s.d
	var a := d.quarries[0]
	Rework._carrying(s, a, 3)
	Rework._clear_round(s.crowd, a.target)
	Kit.arrive(a.target, d.treasury())
	Rework._run(s, AssassinateDirector.TICK + DT * 2.0, false)
	var b := d.quarries[1]
	Rework._carrying(s, b, 1)
	Rework._clear_round(s.crowd, b.target)
	ClarityKit.apply(s, "scare", b.target)
	Rework._run(s, 0.6, false)
	var c := _cast(d, d.treasury())
	t.check(c.now.get(&"dropped", false) and not c.now.get(&"secured", false), "the newer event alone")
	var street: Vector2 = c.near.get(&"bystander", Vector2.INF)
	t.check(street.distance_to(b.target.ground_pos) < 2.0 and street.distance_to(d.treasury()) > 2.0, "sought where it happened, though the player looks at the older one")
	ClarityKit.done(s)


## Two doors lost while both are news: the newest one's collector, and the round's and the bag's lines only as far as they are his.
static func _two_owners(t) -> void:
	var s := Rework._world()
	var d: TributeDirector = s.d
	Rework._carrying(s, d.quarries[0], 1)
	(s.crowd as Crowd).fires.ignite(d.quarries[1].stops[2], 0.6)
	Rework._run(s, DT * 4.0, false)
	(s.crowd as Crowd).fires.ignite(d.quarries[2].stops[2], 0.6)
	Rework._run(s, DT * 4.0, false)
	t.check(_holds(d, &"collector", _targets(d, [2])), "of two fresh owners, the newest event's")
	t.check(not _is(d, &"carry") and _is(d, &"round"), "he carries nothing and has a door left, whatever another carries")
	d.quarries[2].leg = d.quarries[2].stops.size()
	t.check(not _is(d, &"round"), "no door left for him: no round, whatever the others have")
	_old_news(d)
	t.check(_is(d, &"round") and _is(d, &"carry") and _holds(d, &"collector", _targets(d, [0])), "later, the round's carriers")
	ClarityKit.done(s)


static func _doorless(t) -> void:
	var s := Rework._world()
	var d: TributeDirector = s.d
	Rework._carrying(s, d.quarries[0], 3)
	t.check(_is(d, &"round") and not _is(d, &"carry") and _holds(d, &"collector", _targets(d, [1, 2])), "no door left: no line of the round is his")
	for i in [1, 2]:
		d.quarries[i].leg = d.quarries[i].stops.size()
	t.check(not _is(d, &"round") and _is(d, &"carry") and _holds(d, &"collector", _targets(d, [0])), "no door left to anyone: the carrier")
	ClarityKit.done(s)


## Whoever goes indoors, leaves the walls or dies no longer holds a role.
static func _gone(t) -> void:
	var s := Rework._world()
	var d: TributeDirector = s.d
	var p: Person = d.quarries[0].target
	p.inside = true
	t.check(_holds(d, &"collector", _targets(d, [1, 2])), "indoors: no role")
	p.inside = false
	Kit.arrive(p, ClarityKit.outside_point(p.ground_pos))
	t.check(_holds(d, &"collector", _targets(d, [1, 2])), "beyond the walls: no role")
	Kit.free_body(s, p)
	t.check(_holds(d, &"collector", _targets(d, [1, 2])), "freed: no role, no error")
	ClarityKit.done(s)


static func _won(t) -> void:
	var s := Rework._world()
	var d: TributeDirector = s.d
	for q in d.quarries:
		Rework._clear_round(s.crowd, q.target)
	for i in 3:
		Rework._kill(s, d.quarries[i])
	Rework._run(s, DT * 3.0, false)
	var c := _cast(d)
	t.check((s.rules as Rules).main_done or (s.rules as Rules).won, "the night is won")
	t.check(c.voices.has(&"home") and c.near.has(&"bystander"), "a voice behind a door and a street for two bystanders")
	ClarityKit.done(s)


static func _tier2(t) -> void:
	var s := Rework._world_t2()
	var d: TributeDirector = s.d
	var q := d.quarries[0]
	var guard: Person = q.guards[0]
	for o in d.quarries:
		Kit.arrive(o.guards[0], o.target.ground_pos + Vector2(0.6, 0.0))
	t.check(_is(d, &"escorted") and _holds(d, &"escort", d.quarries.map(func(o: AssassinateDirector.Quarry) -> Person: return o.guards[0])), "each walks with his guard")
	Kit.arrive(guard, q.target.ground_pos + Vector2(9.0, 0.0))
	t.check(not _cast(d).people.get(&"escort", []).has(guard), "a guard far behind has no role")
	Rework._carrying(s, q, 1)
	Kit.arrive(guard, q.target.ground_pos + Vector2(0.6, 0.0))
	t.check(not _is(d, &"deputy"), "no deputy yet")
	Rework._kill(s, q)
	Rework._run(s, 1.0, false)
	t.check(_is(d, &"deputy") and _holds(d, &"deputy", [guard]) and _is(d, &"one_down"), "the guard took up the satchel: the deputy")
	t.check(not _cast(d).people.get(&"escort", []).has(guard), "and is nobody's escort")
	ClarityKit.done(s)


static func _read_only(t) -> void:
	var s := Rework._world_t2()
	var d: TributeDirector = s.d
	Rework._carrying(s, d.quarries[0], 1)
	(s.crowd as Crowd).fires.ignite(d.quarries[1].stops[2], 0.6)
	Rework._run(s, 1.0, false)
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


static func _private(d: TributeDirector) -> Dictionary:
	var out := {}
	for p: Dictionary in d.get_property_list():
		var name := String(p.name)
		if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE and name.begins_with("_"):
			out[name] = str(d.get(name))
	return out
