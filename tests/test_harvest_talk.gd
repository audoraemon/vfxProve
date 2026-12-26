extends RefCounted
## The Broken Harvest's answer to Mission Talk: who is who (HarvestBoardDirector.talk_cast()), which moments are true and when, the places a
## witness and two bystanders are sought at, and that the answer only reads. The world is test_broken_harvest_rework.gd's.

const Rework := preload("res://tests/test_broken_harvest_rework.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")

const MOMENTS: Array[StringName] = [&"loading", &"watch", &"haul", &"back", &"half_fed", &"fire", &"burnt", &"rot", &"spoiled",
	&"spoiled_twice", &"no_carter", &"new_carter", &"one_keeper"]
const ROLES: Array[StringName] = [&"carter", &"keeper", &"hauler", &"returner", &"jobless", &"newcarter", &"witness", &"sooty",
	&"smoked", &"rotwatch", &"rotcarter", &"lonely", &"waiter"]
const DT := 0.05


static func run(t) -> void:
	var views := [Person.view, Structure.view]
	Person.view = Rect2()
	Structure.view = Rect2()
	_lists(t)
	_start(t)
	_road(t)
	_keepers(t)
	_fire(t)
	_rot(t)
	_spoiled(t)
	_carter_loss(t)
	_apart(t)
	_relieved(t)
	_emptied(t)
	_gone(t)
	_tier2(t)
	_read_only(t)
	Person.view = views[0]
	Structure.view = views[1]
	Person.frame_no = -1


static func _cast(d: HarvestBoardDirector, eye := Vector2.INF) -> TalkCast:
	var c := TalkCast.new()
	c.eye = eye
	d.talk_cast(c)
	return c


static func _is(d: HarvestBoardDirector, moment: StringName) -> bool:
	return _cast(d).now.get(moment, false)


## Whether exactly the people of `want` hold `role`.
static func _holds(d: HarvestBoardDirector, role: StringName, want: Array) -> bool:
	var got: Array = _cast(d).people.get(role, [])
	if got.size() != want.size():
		return false
	for one: Variant in want:
		if not got.has(one):
			return false
	return true


static func _guards(d: HarvestBoardDirector, which: Array) -> Array:
	var out := []
	for i: int in which:
		out.append_array(d.guards(d.targets[i]))
	return out


static func _carters(d: HarvestBoardDirector, which: Array) -> Array:
	return which.map(func(i: int) -> Person: return d.carter_of(d.targets[i]))


## The news is old: past the time a reaction to it may wait.
static func _old_news(d: HarvestBoardDirector) -> void:
	d._clock += d.mission_delta(HarvestBoardDirector.TALK_NEWS) + 1.0


static func _lists(t) -> void:
	t.check(HarvestBoardDirector.TALK_MOMENTS == MOMENTS, "the director's moments are the table's")
	t.check(HarvestBoardDirector.TALK_ROLES == ROLES, "the director's roles are the table's")
	var old := HarvestDirector.new()
	var c := TalkCast.new()
	old.talk_cast(c)
	t.check(old.talk_rows().is_empty() and c.people.is_empty() and c.now.is_empty(), "the single-star Harvest has no words")


static func _start(t) -> void:
	var s := Rework._world()
	var d: HarvestBoardDirector = s.d
	t.check(not _is(d, &"loading"), "nobody has lifted a sack yet")
	Rework._run(s, 1.0)
	var c := _cast(d)
	t.check(c.now.keys().size() == 2 and c.now.has(&"loading") and c.now.has(&"watch"), "at the start: loading and watch (%s)" % [c.now.keys()])
	t.check(_holds(d, &"carter", _carters(d, [0, 1, 2])) and _holds(d, &"keeper", _guards(d, [0, 1, 2])), "three carters load, six keepers")
	t.check(c.places == d.targets.map(func(g: Structure) -> Vector2: return d.doors[g]), "a danger is feared for the doors")
	t.check(c.near.get(&"witness") == d.citadel_door, "a witness is sought at the Citadel's gate")
	for g in d.targets:
		t.check(_cast(d, d.doors[g]).near.get(&"bystander") == d.doors[g], "bystanders by the granary the player looks at")
	t.check(d.talk_rows() == HarvestScenes.ROWS, "the rows are the file's")
	Rework._done(s)


static func _road(t) -> void:
	var s := Rework._world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	t.check(not _is(d, &"haul") and not _is(d, &"back") and not _is(d, &"half_fed"), "before: no haul, no walk back")
	Rework._load_now(s, g)
	var c := d.carter_of(g)
	Rework._arrive(c, d.doors[g] + Vector2(2.0, 0.0))
	t.check(_is(d, &"haul") and _holds(d, &"hauler", [c]) and not _is(d, &"back"), "the load on the road: the hauler")
	Rework._arrive(c, d.citadel_door)
	Rework._run(s, DT * 2.0)
	Rework._arrive(c, d.doors[g] + Vector2(3.0, 0.0))
	t.check(not _is(d, &"haul") and _is(d, &"back") and _holds(d, &"returner", [c]), "delivered, on the way back: the returner")
	t.check(not _is(d, &"half_fed"), "20 of 60 is not half")
	Rework._arrive(c, d.doors[g])
	t.check(not _is(d, &"back"), "at the door again: no longer")
	Rework._load_now(s, g)
	Rework._arrive(c, d.citadel_door)
	Rework._run(s, DT * 2.0)
	t.check(_is(d, &"half_fed"), "40 of 60 secured")
	Rework._done(s)
	# A carter who has delivered nothing does not walk back.
	s = Rework._world()
	d = s.d
	Rework._arrive(d.carter_of(d.targets[1]), d.doors[d.targets[1]] + Vector2(3.0, 0.0))
	t.check(not _is(d, &"back") and not _is(d, &"haul"), "away from the door but never at the Citadel: not the way back")
	Rework._done(s)


static func _keepers(t) -> void:
	var s := Rework._world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	Rework._run(s, DT * 2.0)
	t.check(not _is(d, &"one_keeper") and _holds(d, &"lonely", []), "two at every door")
	var two := d.guards(g)
	Rework._kill_people(s, [two[0]])
	Rework._run(s, DT * 2.0)
	t.check(_is(d, &"one_keeper") and _holds(d, &"lonely", [two[1]]), "one down: the one left is lonely")
	t.check(_holds(d, &"keeper", _guards(d, [0, 1, 2])), "and all on guard are keepers")
	Rework._kill_people(s, [two[1]])
	Rework._kill_people(s, _guards(d, [1, 2]))
	Rework._run(s, DT * 2.0)
	t.check(not _is(d, &"one_keeper") and not _is(d, &"watch") and _holds(d, &"keeper", []), "none left: neither")
	Rework._done(s)


static func _fire(t) -> void:
	var s := Rework._world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[1]
	Rework._run(s, DT * 2.0)
	t.check(not _is(d, &"fire") and _holds(d, &"sooty", []), "no fire yet")
	(s.crowd as Crowd).fires.ignite(g, 0.5)
	Rework._run(s, 1.0)
	var c := _cast(d, d.doors[d.targets[0]])
	t.check(c.now.get(&"fire", false) and _holds(d, &"sooty", _guards(d, [1])), "it burns: its own watch is sooty")
	t.check(_holds(d, &"keeper", _guards(d, [0, 2])) and _holds(d, &"carter", _carters(d, [0, 2])), "and nobody there minds the rest")
	t.check(c.near.get(&"bystander") == d.doors[g], "bystanders by the fire, wherever the player looks")
	Rework._run(s, 4.0)
	t.check(not _is(d, &"fire") and _holds(d, &"sooty", _guards(d, [1])) and not _is(d, &"burnt"), "beaten out: its watch is still sooty")
	_old_news(d)
	t.check(_holds(d, &"sooty", []), "later, nobody is")
	(s.crowd as Crowd).fires.ignite(g, 0.5)
	Rework._run(s, 1.0)
	g.destroy(g.center(), &"smite")
	Rework._run(s, DT * 3.0)
	t.check(_is(d, &"spoiled") and _holds(d, &"sooty", []) and _holds(d, &"smoked", []) and not _is(d, &"burnt"), "it falls burning: nobody is sooty")
	var watch := d.watchmen(d.targets[2])
	d._spoil(d.targets[2], "fire")
	t.check(_is(d, &"burnt") and _holds(d, &"smoked", watch), "a granary burnt down: its watch is smoked")
	Rework._done(s)


static func _rot(t) -> void:
	var s := Rework._world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	Rework._run(s, 1.0)
	t.check(not _is(d, &"rot") and _holds(d, &"rotwatch", []) and _holds(d, &"rotcarter", []), "no rot yet")
	d.blighted(g.center())
	Rework._run(s, DT * 2.0)
	t.check(_is(d, &"rot") and _holds(d, &"rotcarter", _carters(d, [0])) and _holds(d, &"rotwatch", _guards(d, [0])), "it rots: its carter and its watch")
	t.check(_holds(d, &"carter", _carters(d, [1, 2])) and _holds(d, &"keeper", _guards(d, [1, 2])), "they speak of nothing else; the others load on")
	var watch := d.watchmen(g)
	Rework._run(s, HarvestBoardDirector.ROT)
	t.check(not _is(d, &"rot") and _is(d, &"spoiled") and not _is(d, &"burnt"), "rotted: spoiled, not burnt")
	t.check(_holds(d, &"jobless", watch), "its watchmen have nothing to guard")
	Rework._done(s)


static func _spoiled(t) -> void:
	var s := Rework._world()
	var d: HarvestBoardDirector = s.d
	var a := d.targets[0]
	var b := d.targets[1]
	var at_a := d.watchmen(a)
	var at_b := d.watchmen(b)
	t.check(not _is(d, &"spoiled") and _holds(d, &"jobless", []), "nothing spoiled")
	a.destroy(a.center(), &"smite")
	Rework._run(s, DT * 3.0)
	t.check(_is(d, &"spoiled") and not _is(d, &"spoiled_twice") and _holds(d, &"jobless", at_a), "one spoiled")
	t.check(_holds(d, &"keeper", _guards(d, [1, 2])), "its men are keepers no more")
	t.check(_cast(d, d.citadel_door).near.get(&"bystander") == d.doors[a], "bystanders by the one just spoiled")
	_old_news(d)
	b.destroy(b.center(), &"smite")
	Rework._run(s, DT * 3.0)
	t.check(_is(d, &"spoiled_twice") and _holds(d, &"jobless", at_a + at_b), "two: all their watchmen are jobless")
	at_a[0].inside = true
	t.check(not _cast(d).people[&"jobless"].has(at_a[0]), "indoors: no role")
	Rework._done(s)


static func _carter_loss(t) -> void:
	var s := Rework._world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	Rework._run(s, DT * 2.0)
	t.check(not _is(d, &"no_carter") and not _is(d, &"new_carter") and _holds(d, &"waiter", []), "everybody has a carter")
	Rework._kill_people(s, [d.carter_of(g)])
	Rework._run(s, DT * 2.0)
	t.check(_is(d, &"no_carter") and _holds(d, &"waiter", _guards(d, [0])), "no carter: its watch waits")
	Rework._run(s, HarvestBoardDirector.RELIEF_AFTER + 1.0)
	var c := d.carter_of(g)
	Rework._arrive(c, d.doors[g] + Vector2(9.0, 0.0))
	t.check(not _is(d, &"new_carter") and not _is(d, &"no_carter"), "sent, but far off")
	Rework._arrive(c, d.doors[g])
	t.check(_is(d, &"new_carter") and _holds(d, &"newcarter", [c]), "come to the door")
	Rework._load_now(s, g)
	t.check(not _is(d, &"new_carter"), "with his first load he is new no more")
	Rework._done(s)


## Two things befall two granaries: each watch speaks of its own.
static func _apart(t) -> void:
	var s := Rework._world()
	var d: HarvestBoardDirector = s.d
	Rework._run(s, DT * 2.0)
	var first := d.guards(d.targets[0])
	Rework._kill_people(s, [first[0]])
	Rework._run(s, 1.0)
	d.blighted(d.targets[1].center())
	Rework._run(s, DT * 2.0)
	t.check(_holds(d, &"lonely", [first[1]]), "A lost a watchman, B rots: only A's is lonely")
	t.check(_holds(d, &"rotwatch", _guards(d, [1])), "and only B's watch the rot")
	Rework._done(s)
	s = Rework._world()
	d = s.d
	Rework._run(s, DT * 2.0)
	var other := d.guards(d.targets[1])
	Rework._kill_people(s, [d.carter_of(d.targets[0]), other[0]])
	Rework._run(s, DT * 2.0)
	t.check(_holds(d, &"waiter", _guards(d, [0])) and _holds(d, &"lonely", [other[1]]), "A has no carter, B one watchman")
	Rework._done(s)


## A granary's watch goes from two to none, and one relief comes.
static func _relieved(t) -> void:
	var s := Rework._world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	Rework._run(s, DT * 2.0)
	Rework._kill_people(s, d.guards(g))
	Rework._run(s, DT * 2.0)
	t.check(not _is(d, &"one_keeper") and _holds(d, &"lonely", []), "nobody left to be lonely")
	Rework._run(s, HarvestDirector.RELIEF_AFTER + 1.0)
	var w: Variant = d.watch_posts[g][0]
	Rework._arrive(d.watch_posts[g][1].man, w.post + Vector2(9.0, 0.0))
	Rework._arrive(w.man, w.post)
	t.check(_is(d, &"one_keeper") and _holds(d, &"lonely", [w.man]), "the first relief stands alone")
	Rework._done(s)


## A granary with nothing left in it has no watch to talk about.
static func _emptied(t) -> void:
	var s := Rework._world()
	var d: HarvestBoardDirector = s.d
	Rework._run(s, 1.0)
	t.check(_is(d, &"watch") and _is(d, &"loading"), "grain at the doors")
	for i in 3:
		d.ledger.lose_source(d.store_key(i))
		d.ledger.lose_source(d.sacks_key(i))
	t.check(not d.targets.any(d.razed) and not _is(d, &"watch") and not _is(d, &"loading"), "no grain anywhere: no watch, no loading")
	t.check(_holds(d, &"keeper", _guards(d, [0, 1, 2])), "the watchmen are keepers still")
	Rework._done(s)


## Whoever goes indoors, leaves the walls, dies or is freed no longer holds a role.
static func _gone(t) -> void:
	var s := Rework._world()
	var d: HarvestBoardDirector = s.d
	Rework._run(s, 1.0)
	var p := d.carter_of(d.targets[0])
	var w: Person = d.guards(d.targets[0])[0]
	p.inside = true
	w.inside = true
	t.check(_holds(d, &"carter", _carters(d, [1, 2])) and not _cast(d).people[&"keeper"].has(w), "indoors: no role")
	p.inside = false
	w.inside = false
	Rework._arrive(p, ClarityKit.outside_point(p.ground_pos))
	t.check(_holds(d, &"carter", _carters(d, [1, 2])), "beyond the walls: no role")
	Kit.free_body(s, p)
	Kit.free_body(s, w)
	t.check(_holds(d, &"carter", _carters(d, [1, 2])) and _cast(d).people[&"keeper"].size() == 5, "freed: no role, no error")
	Rework._run(s, DT * 2.0)
	Rework._load_now(s, d.targets[1])
	Kit.free_body(s, d.carter_of(d.targets[1]))
	t.check(_holds(d, &"hauler", []), "a freed hauler")
	Rework._load_now(s, d.targets[2])
	var c := d.carter_of(d.targets[2])
	Rework._arrive(c, d.citadel_door)
	Rework._run(s, DT * 2.0)
	Rework._arrive(c, d.doors[d.targets[2]] + Vector2(3.0, 0.0))
	t.check(_holds(d, &"returner", [c]), "one on his way back")
	Kit.free_body(s, c)
	t.check(_holds(d, &"returner", []) and not _is(d, &"back"), "a freed returner: no role, no error")
	Rework._done(s)


static func _tier2(t) -> void:
	var s := Rework._world2()
	var d: HarvestBoardDirector = s.d
	Rework._run(s, 1.0)
	t.check(d.targets.size() == 4 and _holds(d, &"keeper", _guards(d, [0, 1, 2, 3])) and _cast(d).places.size() == 4, "four granaries, eight keepers")
	t.check(_holds(d, &"carter", _carters(d, [0, 1, 2, 3])), "four carters load")
	Rework._load_now(s, d.targets[2])
	for i in [0, 1]:
		d.targets[i].destroy(d.targets[i].center(), &"smite")
	Rework._run(s, DT * 3.0)
	t.check(_is(d, &"spoiled_twice") and _is(d, &"haul") and not _cast(d).people.get(&"hauler", []).is_empty(), "two still stand: the haulers speak")
	Rework._done(s)


static func _read_only(t) -> void:
	var s := Rework._world2()
	var d: HarvestBoardDirector = s.d
	Rework._load_now(s, d.targets[0])
	(s.crowd as Crowd).fires.ignite(d.targets[1], 0.5)
	d.blighted(d.targets[2].center())
	Rework._run(s, 1.0)
	var vars := _private(d)
	var report := str(d.report())
	var tags := d.tags().map(func(m: MapTag) -> String: return m.label)
	var before := ClarityKit.snapshot(s)
	for k in 200:
		d.talk_cast(TalkCast.new())
	t.check(vars.size() > 10 and _private(d) == vars, "200 asks change no variable of the director")
	t.check(str(d.report()) == report and d.tags().map(func(m: MapTag) -> String: return m.label) == tags, "nor its report or tags")
	t.check(ClarityKit.snapshot(s) == before, "nor the world")
	Rework._done(s)


static func _private(d: HarvestBoardDirector) -> Dictionary:
	var out := {}
	for p: Dictionary in d.get_property_list():
		var name := String(p.name)
		if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE and name.begins_with("_"):
			out[name] = str(d.get(name))
	return out
