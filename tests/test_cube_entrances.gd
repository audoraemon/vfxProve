extends RefCounted
## Any number of entrances (Cube higher Awakens Task 1): the maze, the city, the director's words and the party's lane work with four, and
## The Sapling is what it was, bit for bit (the literals are from the code before the change).

const CityTest := preload("res://tests/test_cube_city.gd")


static func run(t) -> void:
	_sapling_same(t)
	_four_sides(t)
	_one_region(t)
	_words(t)
	_lane_spot(t)


## A chamber with a door on every side (west 0, east 1, north 2, south 3), built without CubeMaze.of: its layout is not one of the game's.
static func _four() -> CubeChamber:
	var c := CubeChamber.new()
	c.id = "test_four"
	c.route_slots = 4
	c.entrances = [{"side": &"west", "at": 2}, {"side": &"east", "at": 9}, {"side": &"north", "at": 9}, {"side": &"south", "at": 2}]
	return c


static func _maze(c: CubeChamber) -> CubeMaze:
	return CubeMaze.new()._build(c, c.maze_seed)


static func _sapling_same(t) -> void:
	var m := CubeMaze.of(CubeChamber.new())
	t.check(m.signature() == 3118852982, "the Sapling's layout (got %d)" % m.signature())
	t.check(m.entrance_spawns() == [Vector2(-30.5, -15.75), Vector2(30.5, 15.75)], "its two spawns (%s)" % [m.entrance_spawns()])
	t.check(m.walls().hash() == 129247578, "its walls, in order (got %d)" % m.walls().hash())
	t.check(m.slots().hash() == 1248625785, "its slots (got %d)" % m.slots().hash())
	t.check(m.believer_gates().hash() == 641998744, "its Believer Gates (%s)" % [m.believer_gates()])
	t.check(m.seats().hash() == 1711742839, "its seats (%s)" % [m.seats()])
	var blocked := CubeCity.new().blockers()
	t.check(blocked.hash() == 1892812257, "its blockers, in order (got %d)" % blocked.hash())
	t.check(m.entrance_cells() == [Vector2i(0, 2), Vector2i(11, 9)] and m.entrance_name(0) == "WEST" and m.entrance_name(1) == "EAST", "west 0, east 1")


static func _four_sides(t) -> void:
	var m := _maze(_four())
	var spawns := m.entrance_spawns()
	t.check(spawns.size() == 4 and spawns[2] == Vector2(15.75, -30.5) and spawns[3] == Vector2(-15.75, 30.5), "north and south spawns (%s)" % [spawns])
	t.check(m.entrance_cells() == [Vector2i(0, 2), Vector2i(11, 9), Vector2i(9, 0), Vector2i(2, 11)], "their cells (%s)" % [m.entrance_cells()])
	t.check(range(4).map(func(k: int) -> StringName: return m.entrance_side(k)) == [&"west", &"east", &"north", &"south"] \
			and m.entrance_name(2) == "NORTH" and m.entrance_name(3) == "SOUTH", "their sides")
	var lanes := m.lanes()
	t.check(lanes.size() == 4, "a lane a door (%d)" % lanes.size())
	t.check(lanes.size() == 4 and lanes[2].size.x == 16.0 and lanes[2].position.y == -32.0 and lanes[2].end.y == -27.0 and lanes[2].has_point(spawns[2]),
		"the north lane (%s)" % [lanes])
	var walls := m.walls()
	t.check(spawns.all(func(s: Vector2) -> bool: return not walls.any(func(w: Rect2) -> bool: return w.has_point(s))), "no wall holds a spawn")
	t.check(m.steps_with([]).size() == 4 and not m.steps_with([]).has(-1), "one road a door (%s)" % [m.steps_with([])])
	t.check(m.slots().size() == 9 and m.slots().filter(func(s: Dictionary) -> bool: return s.kind == "route").size() == 4, "a route slot a door (%d)" % m.slots().size())


static func _one_region(t) -> void:
	var c := _four()
	var city := CubeCity.new()
	city.chamber = c
	city.maze = _maze(c)
	City.register(&"test_four", city)
	City.use(&"test_four")
	var s: Dictionary = CityTest._world()
	var grid: WalkGrid = s.grid
	t.check(grid.pockets.is_empty(), "one region: %s" % str(grid.pockets))
	for k in city.maze.entrance_spawns().size():
		var spawn := city.maze.entrance_spawns()[k]
		t.check(grid.walkable(spawn) and grid.reaches(spawn, city.maze.tree_at()), "the tree is open from the %s door" % city.maze.entrance_name(k))
	CityTest._done(s)
	City.unregister(&"test_four")
	City.use(&"aldermere")


static func _words(t) -> void:
	t.check(CubeDirector.sides(["WEST"]) == "WEST", "one side")
	t.check(CubeDirector.sides(["WEST", "EAST"]) == "WEST AND EAST", "two sides")
	t.check(CubeDirector.sides(["WEST", "EAST", "NORTH"]) == "WEST, EAST AND NORTH", "three sides")


static func _lane_spot(t) -> void:
	var c := _four()
	var d := CubeDirector.new()
	d.chamber = c
	d.maze = _maze(c)
	for k: int in [0, 2]:
		var p := CubeParty.new()
		p._dref = weakref(d)
		p._entrance = k
		for i in 4:
			p._order.append({"who": "soldier"})
		var at: Array = range(4).map(func(i: int) -> Vector2: return p._lane_spot(i))
		var across := Vector2(0.0, 1.0) if k == 0 else Vector2(1.0, 0.0)
		t.check(range(3).all(func(i: int) -> bool: return (at[i + 1] - at[i]).is_equal_approx(across)),
			"four from the %s stand in a row %s (%s)" % [d.maze.entrance_name(k), "along y" if k == 0 else "along x", at])
