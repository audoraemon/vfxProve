extends RefCounted
## Grief Task 5: passers-by leave candles and flowers where somebody died, and nothing of the rules changes.

const TT := preload("res://tests/test_town_talk.gd")


static func run(t) -> void:
	for one: Callable in [_waits, _one_each, _who_lays, _night_and_day, _sharing_and_cap, _not_there, _water_edge, _taken_away, _quiet, _flicker, _atlas]:
		Settings.live_talk = true
		one.call(t)
	Settings.live_talk = true


## A town with `count` calm people side by side on open ground, and places where the first of them stands.
static func _town(count := 1, night := false) -> Dictionary:
	var base := TT._town(count, 0.3)
	var made: Array = base[0]
	var places := GriefPlaces.new().setup(base[1], made[1], night, 5)
	return {"base": base, "crowd": base[1], "env": made[1], "people": base[3], "at": base[4], "places": places}


static func _end(w: Dictionary) -> void:
	(w.places as GriefPlaces).free()
	TT._end(w.base)


static func _run(w: Dictionary, seconds: float) -> void:
	for i in ceili(seconds / 0.05):
		(w.places as GriefPlaces).step(0.05)


static func _count(w: Dictionary, index := 0) -> int:
	return ((w.places as GriefPlaces).places[index].laid as Array).size()


static func _waits(t) -> void:
	var w := _town(4)
	var g: GriefPlaces = w.places
	var before: Array = []
	for p: Person in w.people:
		before.append([p.ground_pos, p.mind, p.stay_left, p.rng.state, p.has_goal()])
	var crowd: Crowd = w.crowd
	var own := crowd._rng.state
	seed(99)
	var drawn := randi()
	seed(99)
	g.add(w.at)
	t.check(g.places.size() == 1, "a death makes a place")
	_run(w, 19.5)
	t.check(_count(w) == 0 and g.laid == 0, "nothing before 20 seconds")
	_run(w, 1.0)
	t.check(_count(w) == 1 and g.laid == 1, "then one is laid")
	_run(w, 10.0)
	t.check(_count(w) == 1, "three walkers in 10 seconds lay one")
	_run(w, 6.0)
	t.check(_count(w) == 2, "the next 15 seconds after the last")
	_run(w, 60.0)
	t.check(_count(w) == 3 and g.laid == 3, "never a fourth")
	var slots := {}
	for one: Dictionary in g.places[0].laid:
		slots[one.slot] = true
	t.check(slots.size() == 3, "each on a spot of its own")
	var same := true
	for i in w.people.size():
		var p: Person = w.people[i]
		same = same and before[i] == [p.ground_pos, p.mind, p.stay_left, p.rng.state, p.has_goal()]
	t.check(same, "the walkers, their places and their generators are untouched")
	t.check(crowd._rng.state == own and randi() == drawn, "so are the crowd's generator and the global one")
	_end(w)


static func _one_each(t) -> void:
	var w := _town(2)
	var g: GriefPlaces = w.places
	var other: Person = w.people[1]
	var at: Vector2 = w.at
	other.ground_pos = at + Vector2(5.0, 0.0)
	g.add(at)
	_run(w, 60.0)
	t.check(_count(w) == 1, "one who stands there for 60 seconds lays one: %d" % _count(w))
	other.ground_pos = at + Vector2(0.3, 0.0)
	_run(w, 16.0)
	t.check(_count(w) == 2, "a second person lays the next: %d" % _count(w))
	var near: Array[Vector2] = [at]
	(w.crowd as Crowd).danger_landed.emit("meteor", near, 2.0)
	_run(w, 40.0)
	t.check(_count(w) == 2, "taken away, the same two may lay again: %d" % _count(w))
	_end(w)


static func _who_lays(t) -> void:
	for how: String in ["one walker", "soldier", "child", "frightened", "indoors", "too far", "kneeling", "parked",
			"not wandering", "down", "frozen"]:
		var w := _town(1)
		var g: GriefPlaces = w.places
		var p: Person = w.people[0]
		var at: Vector2 = w.at
		g.add(at)
		match how:
			"soldier": p.soldier = true
			"child": p.profile.role = CitizenProfile.Role.CHILD
			"frightened": p.mind = Person.Mind.FLEE
			"indoors": p.inside = true
			"too far": p.ground_pos = at + Vector2(1.6, 0.0)
			"kneeling": p.kept = true
			"parked": p.parked = true
			"not wandering": p.state = DummyEnemy.State.KNOCKBACK
			"down": p._down_left = 60.0
			"frozen": p._frozen = 60.0
		_run(w, 21.0)
		t.check(g.places.size() == 1 and _count(w) == (1 if how == "one walker" else 0), "%s: %d laid" % [how, _count(w)])
		p.soldier = false
		p.kept = false
		p.parked = false
		p.state = DummyEnemy.State.WANDER
		p._down_left = 0.0
		p._frozen = 0.0
		_end(w)


static func _night_and_day(t) -> void:
	for night: bool in [true, false]:
		var w := _town(3, night)
		var g: GriefPlaces = w.places
		g.add(w.at)
		_run(w, 60.0)
		var arts: Array = (g.places[0].laid as Array).map(func(one: Dictionary) -> int: return one.art)
		var candles := arts.count(GriefPlaces.CANDLE)
		t.check(arts.size() == 3 and candles == (1 if night else 0), "%s: %s" % ["night" if night else "day", arts])
		t.check((arts[0] == GriefPlaces.CANDLE) == night, "the candle comes first, by night only")
		_end(w)


## Deaths until there are `want` places: open ground, away from doors and from one another.
static func _fill(g: GriefPlaces, want: int, from := Vector2(-30.0, -30.0)) -> Vector2:
	var at := from
	while g.places.size() < want and at.y < 30.0:
		g.add(at)
		at.x += 2.5
		if at.x > 30.0:
			at = Vector2(from.x, at.y + 2.5)
	return at


static func _sharing_and_cap(t) -> void:
	var w := _town(1)
	var g: GriefPlaces = w.places
	var at: Vector2 = w.at
	g.add(at)
	g.add(at + Vector2(1.5, 0.0))
	t.check(g.places.size() == 1 and g.places[0].at == at, "two deaths 1.5 units apart are one place")
	g.clear()
	var next := _fill(g, 12)
	t.check(g.places.size() == 12, "twelve places")
	var first: Vector2 = g.places[0].at
	var second: Vector2 = g.places[1].at
	g.places[0].laid.append({"art": 0, "slot": 0})
	while next.y < 30.0 and g.places.any(func(one: Dictionary) -> bool: return one.at == second):
		g.add(next)
		next.x += 2.5
		if next.x > 30.0:
			next = Vector2(-30.0, next.y + 2.5)
	t.check(g.places.size() == 12 and g.places[0].at == first, "a thirteenth: still twelve, the one with flowers stays")
	t.check(not g.places.any(func(one: Dictionary) -> bool: return one.at == second), "the oldest with nothing laid gave way")
	for one: Dictionary in g.places:
		if (one.laid as Array).is_empty():
			one.laid.append({"art": 0, "slot": 0})
	var held: Array = g.places.map(func(one: Dictionary) -> Vector2: return one.at)
	for i in 40:
		g.add(next + Vector2(2.5 * (i % 20), 2.5 * (i / 20)))
	t.check(held == g.places.map(func(one: Dictionary) -> Vector2: return one.at), "all of them laid: a new one is left out")
	_end(w)


static func _not_there(t) -> void:
	var w := _town(1)
	var g: GriefPlaces = w.places
	var crowd: Crowd = w.crowd
	var river: Rect2 = City.current().rivers()[0]
	var wet := river.get_center()
	for i in 40:
		if not crowd.walk_grid().walkable(wet):
			break
		wet.x += 0.5
	t.check(not crowd.walk_grid().walkable(wet), "there is water to try")
	g.add(wet)
	t.check(g.places.is_empty(), "none on water")
	var house: Structure = null
	for s: Structure in (w.env as EnvironmentField).structures():
		var door := Vector2(s.center().x, s.footprint.end.y + HouseRegistry.FRONT)
		if s.kind == Structure.Kind.HOUSE and crowd.walk_grid().walkable(door):
			house = s
			g.add(door)
			break
	t.check(house != null and g.places.is_empty(), "none in a doorway")
	if house != null:
		g.add(house.center())
	t.check(g.places.is_empty(), "none inside a building")
	var gate := Vector2.INF
	for s: Structure in (w.env as EnvironmentField).structures():
		if s.kind == Structure.Kind.GATE and crowd.walk_grid().walkable(s.center()):
			gate = s.center()
			break
	t.check(gate != Vector2.INF, "there is an open gate to try")
	g.add(gate)
	t.check(g.places.is_empty(), "none in a gate")
	_end(w)


## Whether every thing of the first place lies on open ground.
static func _dry(w: Dictionary) -> bool:
	var grid := (w.crowd as Crowd).walk_grid()
	var place: Dictionary = (w.places as GriefPlaces).places[0]
	return (place.laid as Array).all(func(one: Dictionary) -> bool:
		return grid.walkable(Iso.screen_to_ground(GriefPlaces._spot(place, one))))


## A place by the water where at least one of the three spots is in it.
static func _find_edge(w: Dictionary) -> bool:
	var g: GriefPlaces = w.places
	var grid := (w.crowd as Crowd).walk_grid()
	for river: Rect2 in City.current().rivers():
		var around := river.grow(1.0)
		var at := around.position
		while at.y < around.end.y:
			var wet := range(GriefPlaces.SPOTS.size()).any(func(slot: int) -> bool:
				return not grid.walkable(Iso.screen_to_ground(GriefPlaces._spot({"at": at}, {"slot": slot}))))
			if wet and grid.walkable(at):
				g.add(at)
				if not g.places.is_empty():
					return true
			at.x += 0.1
			if at.x >= around.end.x:
				at = Vector2(around.position.x, at.y + 0.1)
	return false


static func _water_edge(t) -> void:
	var w := _town(3)
	var g: GriefPlaces = w.places
	var found := _find_edge(w)
	t.check(found, "there is a water's edge to try")
	if found:
		var at: Vector2 = g.places[0].at
		for p: Person in w.people:
			p.ground_pos = at
		_run(w, 60.0)
		t.check(_count(w) == 3 and _dry(w), "three laid, none in the water")
		g.clear()
		var river: Rect2 = City.current().rivers()[0]
		var wet := river.get_center()
		while (w.crowd as Crowd).walk_grid().walkable(wet):
			wet.x += 0.5
		g.places.append({"at": wet, "age": 0.0, "laid": [], "since": 0.0, "by": []})
		for p: Person in w.people:
			p.ground_pos = wet
		_run(w, 30.0)
		var here := Iso.ground_to_screen(wet).round()
		t.check(_count(w) > 0 and (g.places[0].laid as Array).all(
			func(one: Dictionary) -> bool: return GriefPlaces._spot(g.places[0], one) == here), "no dry spot: the place itself")
	_end(w)


static func _taken_away(t) -> void:
	var w := _town(1)
	var g: GriefPlaces = w.places
	var at: Vector2 = w.at
	var crowd: Crowd = w.crowd
	g.add(at)
	_run(w, 21.0)
	var far: Array[Vector2] = [at + Vector2(9.0, 0.0)]
	crowd.danger_landed.emit("meteor", far, 2.0)
	t.check(_count(w) == 1, "a danger elsewhere leaves it")
	var near: Array[Vector2] = [at + Vector2(1.0, 0.0)]
	crowd.danger_landed.emit("meteor", near, 2.0)
	t.check(_count(w) == 0 and g.places.size() == 1, "a danger there takes it away")
	_run(w, 19.5)
	t.check(_count(w) == 0, "not filled again at once")
	_run(w, 1.0)
	t.check(_count(w) == 1, "but after 20 seconds")
	var fallen := Structure.new().setup(Rect2(at - Vector2(0.5, 0.5), Vector2.ONE), 20.0, Structure.Kind.BLOCK, 1)
	(w.env as EnvironmentField).structure_destroyed.emit(fallen, &"smite")
	t.check(_count(w) == 0, "a building fallen over it takes it away")
	fallen.free()
	g.clear()
	t.check(g.places.is_empty() and g.laid == 2, "cleared: no place, and the night's count stays")
	g.leave_town()
	t.check(not crowd.danger_landed.is_connected(g._on_danger), "nothing listens after the town is left")
	_end(w)


static func _quiet(t) -> void:
	var w := _town(1)
	var g: GriefPlaces = w.places
	var crowd: Crowd = w.crowd
	g.add(w.at)
	_run(w, 21.0)
	crowd.alarms.stage = AlarmManager.Stage.EVACUATION
	_run(w, 40.0)
	t.check(_count(w) == 1 and g.visible, "from the evacuation on nothing more is laid, and what lies stays")
	g.add(w.at + Vector2(5.0, 0.0))
	t.check(g.places.size() == 1, "and no place is made")
	crowd.alarms.stage = AlarmManager.Stage.NORMAL
	Settings.live_talk = false
	_run(w, 40.0)
	g.add(w.at + Vector2(5.0, 0.0))
	t.check(_count(w) == 1 and g.places.size() == 1 and not g.visible, "Town talk off: nothing made or laid, nothing shown")
	Settings.live_talk = true
	_run(w, 0.1)
	t.check(g.visible, "and shown again")
	_end(w)


static func _flicker(t) -> void:
	var w := _town(1, true)
	var g: GriefPlaces = w.places
	g.add(w.at)
	_run(w, 2.0)
	t.check(g.frame == 0, "no candle, no flicker")
	_run(w, 19.0)
	var seen := {}
	for i in 40:
		g.step(0.05)
		seen[g.frame] = true
	t.check(seen.size() == 2, "a candle on the screen flickers")
	Person.view = Rect2(Vector2(100000.0, 100000.0), Vector2.ONE)
	var held := g.frame
	_run(w, 2.0)
	t.check(g.frame == held, "one off the screen does not")
	Person.view = Rect2()
	_end(w)


static func _atlas(t) -> void:
	var atlas := GriefPlaces.atlas()
	t.check(atlas != null and atlas == GriefPlaces.atlas(), "one atlas, made once")
	t.check(GriefPlaces.REGIONS.size() == 5 and GriefPlaces.REGIONS.all(
		func(r: Rect2) -> bool: return Rect2(Vector2.ZERO, atlas.get_size()).encloses(r)), "three flowers and two candle frames in it")
	var image := atlas.get_image()
	for i in GriefPlaces.CANDLE:
		var region := Rect2i(GriefPlaces.REGIONS[i])
		var inked := 0
		var outlined := 0
		for y in region.size.y:
			for x in region.size.x:
				var c := image.get_pixelv(region.position + Vector2i(x, y))
				if c.a > 0.9:
					inked += 1
				elif absf(c.a - 0.6) < 0.01:
					outlined += 1
		t.check(region.size == Vector2i(13, 9) and inked >= 30 and outlined >= 15,
			"bunch %d: 13x9, painted and outlined (%d, %d)" % [i, inked, outlined])
