extends RefCounted
## House Life Task 5 (Track D) (docs/superpowers/plans/2026-12-01-kak-house-life.md; spec sections 7 and 9): day life not tied to
## people (washing line, window boxes, birds, the cat on the step), the dog at the door, and the hover.
## Each world is built as the other house suites do (Reg._world) and the three nodes are stepped by hand. HouseLife.moving is off
## headless: this suite turns it on and restores it.

const Reg := preload("res://tests/test_house_registry.gd")
const DT := 0.05


static func run(t) -> void:
	var was_on := HouseLife.on
	var was_moving := HouseLife.moving
	HouseLife.on = true
	HouseLife.moving = true
	_picks(t)
	_day_only(t)
	_dead_family(t)
	_fled_family(t)
	_cat(t)
	_dog(t)
	_hover(t)
	_current(t)
	HouseLife.moving = was_moving
	HouseLife.on = was_on


static func _pts(v: Array) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for x in v:
		out.append(x)
	return out


static func _find(town: Town, cls: Object) -> Node:
	for c in town.get_children():
		if is_instance_of(c, cls):
			return c
	return null


## Steps the three nodes together for `secs`.
static func _run(w: Dictionary, secs: float) -> void:
	var town: Town = w.town
	var day: HouseDayLife = _find(town, HouseDayLife)
	var dogs: HouseDogs = _find(town, HouseDogs)
	var hover: HouseHover = _find(town, HouseHover)
	for i in int(roundf(secs / DT)):
		town.house_life.step(DT)
		day.step(DT)
		dogs.step(DT)
		hover.step(DT)


## The dwellings (not shelters alone) in field order.
static func _dwellings(reg: HouseRegistry) -> Array[Structure]:
	var out: Array[Structure] = []
	for s in reg.houses():
		if reg.is_dwelling(s):
			out.append(s)
	return out


## The first dwelling with residents and `pred`, skipping `skip`.
static func _house(reg: HouseRegistry, pred: Callable, skip: Array = []) -> Structure:
	for s in _dwellings(reg):
		if not skip.has(s) and not reg.residents(s).is_empty() and not s.destroyed and pred.call(s):
			return s
	return null


static func _kill_all(w: Dictionary, reg: HouseRegistry, s: Structure) -> void:
	for p in reg.residents(s):
		(w.field as EnemyField).kill(p, &"test")


static func _picks(t) -> void:
	var w := Reg._world(Town.Look.DAY)
	var town: Town = w.town
	var env: EnvironmentField = w.env
	var reg: HouseRegistry = town.houses
	var day: HouseDayLife = _find(town, HouseDayLife)
	var dogs: HouseDogs = _find(town, HouseDogs)
	var hover: HouseHover = _find(town, HouseHover)
	t.check(day != null and dogs != null and hover != null, "the three nodes exist in DAY")
	var ds := _dwellings(reg)
	var n := ds.size()
	var lines := 0
	var boxes := 0
	var cats := 0
	var dog_n := 0
	var exact := true
	var placed := 0
	var signature: Array = []
	for s in ds:
		var sd := HouseDayLife.seed_of(s)
		exact = exact and HouseDayLife.picked(s, &"line") == (ArtKit.hash01(sd, HouseDayLife.SALT_LINE) < 0.25) \
			and HouseDayLife.picked(s, &"boxes") == (ArtKit.hash01(sd, HouseDayLife.SALT_BOXES) < 1.0 / 3.0) \
			and HouseDayLife.picked(s, &"cat") == (ArtKit.hash01(sd, HouseDayLife.SALT_CAT) < 1.0 / 6.0) \
			and HouseDogs.picked(s) == (ArtKit.hash01(sd, HouseDogs.SALT_DOG) < 1.0 / 3.0)
		lines += 1 if HouseDayLife.picked(s, &"line") else 0
		boxes += 1 if HouseDayLife.picked(s, &"boxes") else 0
		cats += 1 if HouseDayLife.picked(s, &"cat") else 0
		dog_n += 1 if HouseDogs.picked(s) else 0
		placed += 1 if day.has_line(s) else 0
		signature.append([s.footprint.position, HouseDayLife.picked(s, &"line"), HouseDayLife.picked(s, &"boxes"),
			HouseDayLife.picked(s, &"cat"), HouseDogs.picked(s)])
	t.check(n > 20 and exact, "picks are ArtKit.hash01 of the house's seed: a quarter lines, a third boxes, a sixth cats, a third dogs")
	t.check(absf(float(lines) / n - 0.25) < 0.17 and absf(float(boxes) / n - 0.333) < 0.17 and absf(float(cats) / n - 0.167) < 0.15
		and absf(float(dog_n) / n - 0.333) < 0.17, "the shares hold over the town (lines %d, boxes %d, cats %d, dogs %d of %d)" % [lines, boxes, cats, dog_n, n])
	t.check(placed * 2 >= lines, "most picked lines find free ground (%d of %d)" % [placed, lines])
	# Free ground: no post, cloth or span of a line stands on a road cell or a footprint.
	var roads: Array = City.current().roads()
	var clean := true
	var checked := 0
	for s in ds:
		if not day.has_line(s):
			continue
		for g in day.line_points(s):
			checked += 1
			for r: Rect2 in roads:
				clean = clean and not r.has_point(g)
			for o in env.structures():
				clean = clean and not o.footprint.has_point(g)
	t.check(clean and checked > 0, "no washing line stands on a road cell or a footprint (%d points)" % checked)
	# The same seed, the same picks.
	var w2 := Reg._world(Town.Look.DAY)
	var sig2: Array = []
	for s in _dwellings(w2.town.houses):
		sig2.append([s.footprint.position, HouseDayLife.picked(s, &"line"), HouseDayLife.picked(s, &"boxes"),
			HouseDayLife.picked(s, &"cat"), HouseDogs.picked(s)])
	t.check(sig2 == signature, "a second town of the same seed gets the same picks")
	Reg._done(w2)
	# Birds: never more than 6 at once, and some come.
	var most := 0
	var seen_shapes := 0
	for i in int(120.0 / 0.25):
		_run(w, 0.25)
		most = maxi(most, day.birds_up())
		seen_shapes = maxi(seen_shapes, day.shape_count())
	t.check(most >= 1 and most <= HouseDayLife.BIRDS_MAX, "birds come, and never more than %d at once (most %d)" % [HouseDayLife.BIRDS_MAX, most])
	t.check(seen_shapes > 0 and seen_shapes <= HouseDayLife.SHAPE_CAP, "at most %d small shapes at once (most %d)" % [HouseDayLife.SHAPE_CAP, seen_shapes])
	# A birds' perch is a dwelling's roof ridge.
	var ridge_ok := true
	for b in day.perches():
		ridge_ok = ridge_ok and reg.is_dwelling(b)
	t.check(ridge_ok, "birds perch on dwellings only")
	Reg._done(w)


static func _day_only(t) -> void:
	var w := Reg._world(Town.Look.NIGHT)
	var town: Town = w.town
	var day: HouseDayLife = _find(town, HouseDayLife)
	_run(w, 60.0)
	t.check(not day.visible and day.birds_up() == 0 and day.shape_count() == 0, "at NIGHT every piece of day life is hidden")
	var any := 0
	for s in _dwellings(town.houses):
		any += day.pieces(s)
	t.check(any == 0, "and no house has a piece at NIGHT")
	Reg._done(w)
	w = Reg._world(Town.Look.DAY)
	day = _find(w.town, HouseDayLife)
	_run(w, 2.0)
	t.check(day.visible, "by DAY it shows")
	Reg._done(w)


static func _dead_family(t) -> void:
	var w := Reg._world(Town.Look.DAY)
	var town: Town = w.town
	var reg: HouseRegistry = town.houses
	var day: HouseDayLife = _find(town, HouseDayLife)
	var dogs: HouseDogs = _find(town, HouseDogs)
	_run(w, 1.0)
	var s := _house(reg, func(x: Structure) -> bool: return day.pieces(x) > 0 and HouseDogs.picked(x))
	if s == null:
		s = _house(reg, func(x: Structure) -> bool: return day.pieces(x) > 0)
	t.check(s != null, "a lived-in house with day life exists")
	if s == null:
		Reg._done(w)
		return
	var before := day.pieces(s)
	_kill_all(w, reg, s)
	_run(w, 1.0)
	t.check(before > 0 and reg.state(s) == HouseRegistry.State.DEAD and day.pieces(s) == 0 and not day.cat_here(s)
		and not day.line_shown(s) and not day.boxes_shown(s), "a dead family: every piece on the house stops (%d before)" % before)
	var d := dogs.dog_of(s)
	t.check(d == null or not d.present(), "and its dog is gone")
	var perched := false
	for b in day.perches():
		perched = perched or b == s
	t.check(not perched, "and no bird lands on it")
	Reg._done(w)


static func _fled_family(t) -> void:
	var w := Reg._world(Town.Look.DAY)
	var town: Town = w.town
	var reg: HouseRegistry = town.houses
	var day: HouseDayLife = _find(town, HouseDayLife)
	_run(w, 1.0)
	var s := _house(reg, func(x: Structure) -> bool: return day.has_line(x) or day.has_boxes(x))
	t.check(s != null, "a lived-in house with a line or boxes exists")
	if s == null:
		Reg._done(w)
		return
	var line := day.has_line(s)
	var boxes := day.has_boxes(s)
	for p in reg.residents(s):
		(w.field as EnemyField).remove(p)
		(w.crowd as Crowd).escape(p)
	_run(w, 1.0)
	t.check(reg.state(s) == HouseRegistry.State.FLED, "every resident escaped: FLED")
	t.check(day.line_shown(s) == line and day.boxes_shown(s) == boxes and day.pieces(s) >= (1 if line else 0) + (1 if boxes else 0),
		"a fled family's washing line and window boxes stay")
	Reg._done(w)


static func _cat(t) -> void:
	var w := Reg._world(Town.Look.DAY)
	var town: Town = w.town
	var crowd: Crowd = w.crowd
	var reg: HouseRegistry = town.houses
	var day: HouseDayLife = _find(town, HouseDayLife)
	_run(w, 1.0)
	var a := _house(reg, func(x: Structure) -> bool: return day.cat_here(x))
	var b := _house(reg, func(x: Structure) -> bool: return day.cat_here(x) and FireManager.burns(x), [a])
	t.check(a != null and b != null, "two lived-in houses with a cat on the step exist")
	if a == null or b == null:
		Reg._done(w)
		return
	var door := reg.door_point(a)
	t.check(day.cat_pos(a).distance_to(HouseDoors.step(a, reg)) < 0.7, "the cat sits at the painted door")
	# A power lands within the fear reach: the cat leaves, and comes back after a while.
	crowd.danger_landed.emit("test", _pts([door + Vector2(1.0, 1.0)]), 1.0)
	_run(w, 1.0)
	t.check(not day.cat_here(a), "a power landing near sends the cat away")
	_run(w, HouseDayLife.CAT_AWAY + 2.0)
	t.check(day.cat_here(a), "it comes back (%.0f s)" % HouseDayLife.CAT_AWAY)
	# A power far off does nothing.
	crowd.danger_landed.emit("test", _pts([door + Vector2(HouseLife.FEAR_REACH + 8.0, 0.0)]), 1.0)
	_run(w, 1.0)
	t.check(day.cat_here(a), "one far from the house leaves it")
	# The house burns: the cat leaves and stays away while it burns.
	crowd.fires.ignite(b, 0.6)
	_run(w, 1.0)
	t.check(crowd.fires.is_burning(b) and not day.cat_here(b), "a burning house sends the cat away")
	_run(w, HouseDayLife.CAT_AWAY + 2.0)
	t.check(not day.cat_here(b) or not crowd.fires.is_burning(b), "and it stays away while the house burns")
	Reg._done(w)


static func _dog(t) -> void:
	var w := Reg._world(Town.Look.DAY)
	var town: Town = w.town
	var crowd: Crowd = w.crowd
	var reg: HouseRegistry = town.houses
	var dogs: HouseDogs = _find(town, HouseDogs)
	_run(w, 1.0)
	var picked := func(x: Structure) -> bool: return HouseDogs.picked(x)
	var a := _house(reg, picked)
	var b := _house(reg, picked, [a])
	var c := _house(reg, picked, [a, b])
	var d := _house(reg, picked, [a, b, c])
	t.check(a != null and b != null and c != null and d != null, "four lived-in houses with a dog exist")
	if d == null:
		Reg._done(w)
		return
	# The family lives there: the dog sits at the door point.
	var dog := dogs.dog_of(a)
	t.check(dog != null and dog.present() and dog.state == HouseDogs.State.DOOR
		and dog.pos.distance_to(HouseDoors.step(a, reg)) < 0.2, "while the family lives there, the dog sits at the painted door")
	t.check(dog.breed in Animal.DOGS, "it is one of the town's dog breeds")
	# A resident flees: it trots after the first one, and is gone when they escape.
	var p: Person = reg.residents(a)[0]
	p.ground_pos = reg.door_point(a) + Vector2(5.0, 0.0)
	p.mind = Person.Mind.FLEE
	var start := dog.pos.distance_to(p.ground_pos)
	_run(w, 1.0)
	t.check(dog.state == HouseDogs.State.FOLLOW and dog.pos.distance_to(p.ground_pos) < start - 0.5,
		"a fleeing resident: the dog moves toward them (%.1f -> %.1f)" % [start, dog.pos.distance_to(p.ground_pos)])
	(w.field as EnemyField).remove(p)
	crowd.escape(p)
	_run(w, 0.5)
	t.check(dog.state == HouseDogs.State.GONE and not dog.present(), "and it is gone when they escape")
	# The family dies: the dog is gone.
	var dog_b := dogs.dog_of(b)
	t.check(dog_b.present(), "another dog is there")
	_kill_all(w, reg, b)
	_run(w, 1.0)
	t.check(dog_b.state == HouseDogs.State.GONE and not dog_b.present(), "when the family dies, the dog is gone")
	# A power lands near: it runs off and returns after 20 s.
	var dog_c := dogs.dog_of(c)
	var door := HouseDoors.step(c, reg)
	crowd.danger_landed.emit("test", _pts([door + Vector2(1.0, 0.5)]), 1.0)
	_run(w, 1.0)
	t.check(dog_c.state in [HouseDogs.State.RUN, HouseDogs.State.AWAY], "a power landing near sends the dog off")
	var gone := dog_c.pos.distance_to(door)
	_run(w, 17.0)
	t.check(dog_c.state == HouseDogs.State.AWAY and not dog_c.present(), "it is away at 18 s (ran %.1f)" % gone)
	_run(w, 3.0)
	t.check(dog_c.state in [HouseDogs.State.BACK, HouseDogs.State.DOOR] and (dog_c.present() or dog_c.state == HouseDogs.State.DOOR),
		"it returns after %.0f s" % HouseDogs.AWAY_FOR)
	_run(w, 12.0)
	t.check(dog_c.state == HouseDogs.State.DOOR and dog_c.pos.distance_to(door) < 0.2, "and settles at the door again")
	# A power far away does not trouble it.
	var dog_d := dogs.dog_of(d)
	crowd.danger_landed.emit("test", _pts([reg.door_point(d) + Vector2(HouseLife.FEAR_REACH + 8.0, 0.0)]), 1.0)
	_run(w, 1.0)
	t.check(dog_d.state == HouseDogs.State.DOOR, "a power far off leaves it")
	Reg._done(w)


static func _hover(t) -> void:
	var w := Reg._world(Town.Look.DAY)
	var town: Town = w.town
	var reg: HouseRegistry = town.houses
	var hover: HouseHover = _find(town, HouseHover)
	var aim := Targeting.new()
	hover.targeting = aim
	var s := _house(reg, func(x: Structure) -> bool: return reg.residents(x).size() >= 3)
	t.check(s != null, "a house with three or more residents exists")
	if s == null:
		aim.free()
		Reg._done(w)
		return
	var at := [s.center()]
	hover.mouse_fn = func() -> Vector2: return at[0]
	_run(w, 0.2)
	t.check(hover.hovered == null, "0.2 s on a house is not enough")
	_run(w, 0.2)
	t.check(hover.hovered == s, "after 0.3 s on its footprint, the house is hovered")
	# The rings: exactly the living residents outside.
	var fam := reg.residents(s)
	fam[0].night_indoors = true
	fam[0].inside = true
	(w.field as EnemyField).kill(fam[1], &"test")
	var want: Array[Person] = []
	for p in fam:
		if p.is_alive() and not p.inside and not p.night_indoors and not p.rest_indoors:
			want.append(p)
	_run(w, 0.3)
	var got := hover.ring_targets()
	var same := got.size() == want.size()
	for p in want:
		same = same and got.has(p)
	t.check(want.size() >= 1 and same and hover.ring_count() == want.size(),
		"rings go to exactly the living residents outside (%d of %d)" % [got.size(), fam.size()])
	# Mouse leaves: cleared.
	at[0] = Vector2(-50.0, -50.0)
	_run(w, 0.1)
	t.check(hover.hovered == null and hover.ring_count() == 0, "it clears when the mouse leaves")
	# A power aimed: no hover at all.
	at[0] = s.center()
	aim.slot = 0
	_run(w, 1.0)
	t.check(hover.hovered == null and hover.ring_count() == 0, "none while a power is aimed")
	aim.slot = -1
	_run(w, 0.4)
	t.check(hover.hovered == s, "and it comes back when the power is put down")
	# A shelter that nobody lives in is not a dwelling: no hover.
	var temple: Structure = null
	for h in reg.houses():
		if not reg.is_dwelling(h):
			temple = h
			break
	if temple != null:
		at[0] = temple.center()
		_run(w, 1.0)
		t.check(hover.hovered == null, "a shelter that is no dwelling is not hovered")
	aim.free()
	Reg._done(w)


static func _current(t) -> void:
	var w := Reg._world(Town.Look.CURRENT)
	var town: Town = w.town
	t.check(town.houses == null and _find(town, HouseDayLife) == null and _find(town, HouseDogs) == null
		and _find(town, HouseHover) == null, "CURRENT has none of the three nodes")
	Reg._done(w)
