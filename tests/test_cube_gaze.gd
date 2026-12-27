extends RefCounted
## Halcyon's Gaze (Cube higher Awakens §3.3), in the Ancient Tree's chamber: a marcher's death that another marcher sees adds 8; full, the tree
## stops for 12 s and the meter empties. A death nobody saw adds nothing, the meter waits between waves and never loses the rite. No random
## number: the men are stood by hand, the deaths dealt through EnemyField.kill.

const Rig := preload("res://tests/cube_rig.gd")


static func run(t) -> void:
	_seen(t)
	_one_blow(t)
	_not_deaths(t)
	_look(t)
	_never_loses(t)
	_waits_for_the_fight(t)
	_hud(t)
	_rite_over(t)
	_teardown(t)


## A world with its first group of three soldiers and an inquisitor in the maze, every man but the two the test uses far from them.
static func _night() -> Dictionary:
	var s := Rig.world("cube_t4")
	var d: CubeDirector = s.d
	d.lone = true
	Rig.wave(s, [{"entrance": 0, "soldiers": 3}])
	d.begin()
	Rig.step(s, 3.0)
	return s


static func _gaze(s: Dictionary) -> CubeGaze:
	return (s.d as CubeDirector).rule(&"gaze") as CubeGaze


static func _men(s: Dictionary) -> Array[Person]:
	return (s.d as CubeDirector).marchers()


static func _kill(s: Dictionary, p: Person, kind := &"smite") -> void:
	(s.field as EnemyField).kill(p, kind)


## Two walkable points `near` to `far` apart with a clear line between them (`clear`) or a wall between.
static func _pair(s: Dictionary, near: float, far: float, clear: bool) -> Array[Vector2]:
	var grid: WalkGrid = s.grid
	var map: Rect2 = City.current().map()
	var out: Array[Vector2] = []
	var y := map.position.y + 2.0
	while y < map.end.y - 2.0:
		var x := map.position.x + 2.0
		while x < map.end.x - 2.0:
			var a := Vector2(x, y)
			if grid.walkable(a):
				for k in 16:
					var b := a + Vector2.RIGHT.rotated(TAU * k / 16.0) * (near + far) * 0.5
					if grid.walkable(b) and grid.clear_line(b, a) == clear:
						out = [a, b]
						return out
			x += 1.0
		y += 1.0
	return out


## Stands man 0 at `spots[0]`, man 1 at `spots[1]` and everyone else far from both.
static func _stand(s: Dictionary, spots: Array[Vector2]) -> Array[Person]:
	var men := _men(s)
	men[0].ground_pos = spots[0]
	men[1].ground_pos = spots[1]
	for i in range(2, men.size()):
		men[i].ground_pos = spots[0] + Vector2(200.0 + i, 0.0)
	return men


static func _seen(t) -> void:
	var cases := {
		"in sight": 8.0, "a wall between": 0.0, "too far": 0.0, "asleep": 0.0, "an Unseen Hour": 0.0, "cloaked": 0.0,
		"blind": 0.0, "taken by the Veil": 0.0, "the witness in an Unseen Hour": 0.0,
	}
	for name: String in cases:
		var s := _night()
		var spots := _pair(s, 3.0, 3.0, true)
		if name == "a wall between":
			spots = _pair(s, 4.0, 5.0, false)
		elif name == "too far":
			spots = _pair(s, 7.0, 7.0, true)
		t.check(spots.size() == 2, "%s: two spots found" % name)
		var men := _stand(s, spots)
		if name == "asleep":
			men[1].mind = Person.Mind.ASLEEP
		elif name == "an Unseen Hour":
			(s.crowd as Crowd)._veils.append({"at": spots[0], "r": 1.0, "until": INF})
		elif name == "the witness in an Unseen Hour":
			(s.crowd as Crowd)._veils.append({"at": spots[1], "r": 1.0, "until": INF})
			t.check(not (s.crowd as Crowd).is_veiled(spots[0]), "%s: the dead man is outside it" % name)
		elif name == "cloaked":
			men[0].statuses[&"cloak"] = true
		elif name == "blind":
			men[1].statuses[&"blind"] = true
		_kill(s, men[0], &"void" if name == "taken by the Veil" else &"smite")
		var gaze := _gaze(s)
		t.check(gaze.value == 0.0, "%s: nothing at the blow itself" % name)
		gaze.step(0.05)
		t.check(gaze.value == float(cases[name]), "%s: %.0f (%.0f)" % [name, float(cases[name]), gaze.value])
		Rig.done(s)


static func _one_blow(t) -> void:
	var s := _night()
	var men := _stand(s, _pair(s, 3.0, 3.0, true))
	_kill(s, men[0])
	_kill(s, men[1])
	_gaze(s).step(0.05)
	t.check(_gaze(s).value == 0.0, "two killed at one blow with nobody else near do not witness each other (%.0f)" % _gaze(s).value)
	Rig.done(s)


static func _not_deaths(t) -> void:
	var s := _night()
	var d: CubeDirector = s.d
	var men := _stand(s, _pair(s, 3.0, 3.0, true))
	var gaze := _gaze(s)
	d.party()._leave(men[0])
	gaze.step(0.05)
	t.check(gaze.value == 0.0, "a man who leaves by an entrance is no death")
	var believer: Person = d.believers.all()[0]
	believer.ground_pos = men[1].ground_pos
	_kill(s, believer)
	gaze.step(0.05)
	t.check(gaze.value == 0.0, "nor is a believer's death his men's")
	d.party().rout()
	gaze.step(0.05)
	t.check(gaze.value == 0.0, "nor a rout")
	Rig.done(s)


## Fills the meter to one death short and lets a seen death do the rest.
static func _fill(s: Dictionary) -> void:
	var gaze := _gaze(s)
	var men := _stand(s, _pair(s, 3.0, 3.0, true))
	gaze.value = CubeGaze.FULL - CubeGaze.SEEN
	_kill(s, men[0])
	gaze.step(0.05)


static func _look(t) -> void:
	var s := _night()
	var d: CubeDirector = s.d
	var gaze := _gaze(s)
	var banners: Array[String] = s.banners
	t.check(banners.has(CubeGaze.WARNING), "the first wave says what he watches: %s" % [banners])
	_keep_away(s)
	t.check(d.believers.chanting() > 0, "believers chant before the look (%d)" % d.believers.chanting())
	gaze.value = 12.0 * CubeGaze.SEEN
	t.check(gaze.value == 96.0 and gaze.looking() == 0.0 and gaze.stops_growth() == "", "twelve leave him looking away")
	var men := _stand(s, _pair(s, 3.0, 3.0, true))
	_kill(s, men[0])
	gaze.step(0.05)
	t.check(gaze.value == CubeGaze.FULL, "the thirteenth fills it, held at 100 (%.0f)" % gaze.value)
	t.check(gaze.looking() == CubeGaze.LOOK and gaze.stops_growth() == CubeGaze.WHY and d.not_growing() == CubeGaze.WHY, "and he looks, 12 s")
	t.check(banners.has("HALCYON LOOKS INTO THE CUBE - THE TREE STOPS FOR 12 SECONDS"), "with the banner")
	var g0 := d.growth.value
	men = _men(s)
	men[2].ground_pos = men[0].ground_pos  # a soldier, seen by one (the inquisitor lives: the wave goes on)
	_kill(s, men[2])
	Rig.step(s, 11.5, func() -> void: _keep_away(s))
	t.check(d.growth.value == g0 and gaze.value == CubeGaze.FULL and gaze.looking() > 0.0, "the tree stands; a death in the look adds nothing (%.2f -> %.2f)" % [g0, d.growth.value])
	Rig.step(s, 1.0, func() -> void: _keep_away(s))
	t.check(gaze.looking() == 0.0 and gaze.value == 0.0 and gaze.stops_growth() == "", "after 12 s he looks away and it is empty (%.0f)" % gaze.value)
	Rig.step(s, 3.0, func() -> void: _keep_away(s))
	t.check(d.growth.value > g0, "and the tree grows again (%.2f -> %.2f)" % [g0, d.growth.value])
	Rig.done(s)


## Holds every man of the wave at his entrance's side of the maze, far from the chanters.
static func _keep_away(s: Dictionary) -> void:
	var d: CubeDirector = s.d
	for p in d.marchers():
		p.ground_pos = d.maze.entrance_spawns()[0]


static func _never_loses(t) -> void:
	var s := Rig.world("cube_t4")
	var d: CubeDirector = s.d
	var gaze := _gaze(s)
	d.quiet = true
	d.begin()
	d.grow(60.0)
	var clock := 0.0
	var looks := 0
	while clock < 200.0:
		if gaze.looking() == 0.0:
			gaze._open(d)
			looks += 1
		Rig.step(s, 1.0)
		clock += 1.0
	t.check(looks >= 15 and d.phase == CubeDirector.Phase.FIGHT and d.lost_reason() == "", "filled again and again for 200 s: still fighting (%d looks, %s)" % [looks, d.lost_reason()])
	Rig.done(s)


static func _waits_for_the_fight(t) -> void:
	var s := _night()
	var d: CubeDirector = s.d
	var gaze := _gaze(s)
	_fill(s)
	Rig.step(s, 6.0)
	for p in _men(s):
		d.party()._leave(p)
	Rig.step(s, 0.05)
	t.check(d.phase == CubeDirector.Phase.PLAN, "the wave is over")
	var left := gaze.looking()
	t.near(left, 6.0, 0.11, "6 s of the look are left")
	Rig.step(s, 20.0)
	d.begin()
	t.check(gaze.looking() == left and gaze.value == CubeGaze.FULL and gaze.stops_growth() == CubeGaze.WHY, "and still left at the next Begin (%.2f)" % gaze.looking())
	Rig.done(s)


static func _hud(t) -> void:
	var s := _night()
	var d: CubeDirector = s.d
	var gaze := _gaze(s)
	var men := _stand(s, _pair(s, 3.0, 3.0, true))
	_kill(s, men[0])
	gaze.step(0.05)
	t.check(d.hud_lines().has("HALCYON'S GAZE 8%"), "the HUD counts it: %s" % [d.hud_lines()])
	t.near(Hud.bar_fraction("HALCYON'S GAZE 8%"), 0.08, 0.001, "as a bar")
	t.check(not d.strip_rows().any(func(r: Dictionary) -> bool: return r.label == CubeGaze.ROW), "nothing to count down yet")
	_fill(s)
	t.check(d.strip_rows().any(func(r: Dictionary) -> bool: return r.label == CubeGaze.ROW and r["in"] == 12.0), "the look counts down on the strip: %s" % [d.strip_rows()])
	Rig.done(s)


## Dawn during a look: the rite is over, so nothing counts down and the column goes dark.
static func _rite_over(t) -> void:
	var s := _night()
	var d: CubeDirector = s.d
	var gaze := _gaze(s)
	_fill(s)
	var column := CubeGaze.Column.new()
	column.gaze = weakref(gaze)
	t.check(column.target() == 1.0, "lit while he looks")
	(s.rules as Rules).time_left = 0.0
	Rig.step(s, 0.05)
	t.check(d.phase == CubeDirector.Phase.LOST and gaze.looking() > 0.0, "dawn ends the rite in the middle of the look")
	t.check(not d.strip_rows().any(func(r: Dictionary) -> bool: return r.label == CubeGaze.ROW), "no countdown over the ended night: %s" % [d.strip_rows()])
	t.check(column.target() == 0.0, "and the column goes dark")
	column.free()
	Rig.done(s)


static func _teardown(t) -> void:
	var s := _night()
	var field: EnemyField = s.field
	var gaze := _gaze(s)
	var mine := func() -> int:
		return field.enemy_killed.get_connections().filter(func(c: Dictionary) -> bool: return (c.callable as Callable).get_object() == gaze).size()
	t.check(mine.call() == 1, "the Gaze listens for deaths")
	gaze.teardown()
	t.check(mine.call() == 0, "and no more after teardown (%d)" % mine.call())
	Rig.done(s)
