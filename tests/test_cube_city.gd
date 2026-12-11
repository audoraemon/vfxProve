extends RefCounted
## The Cube's map as a pocket city (Cube Awaken Task 3): CubeCity, its walls and void as WalkGrid blockers, and the batched stand-in art.


static func run(t) -> void:
	City.use(&"cube_t1")
	var cc: CubeChamber = (City.current() as CubeCity).chamber
	var maze := CubeMaze.of(cc)
	var s := _world()
	var grid: WalkGrid = s.grid
	var env: EnvironmentField = s.env
	var town: Town = s.town
	t.check(City.current() is CubeCity and City.current().pocket(), "by_id builds the Cube")
	t.check(City.current().id() == &"cube_t1" and City.current().fixed_look() == Town.Look.NIGHT, "its id and its night")
	t.check(City.current().citizens() == 0 and City.current().soldiers() == 0 and City.current().exits().is_empty() \
			and City.current().districts().is_empty() and City.current().structures().is_empty() and City.current().border() == 0.0, "nobody, no exits")
	t.check(env.structures().is_empty(), "no maze piece is a Structure: no power can break one (§4)")
	t.check(maze.walls().all(func(r: Rect2) -> bool: return not grid.walkable(r.get_center())), "every wall is solid")
	t.check(_lane_width(grid, cc, maze) >= 3.0, "every corridor keeps >= 3.0 walkable across (got %f)" % _lane_width(grid, cc, maze))
	t.check(grid.pockets.is_empty(), "one region, nothing carved (R17): %s" % str(grid.pockets))
	t.check(grid.reaches(maze.entrance_spawns()[0], maze.tree_at()) and grid.reaches(maze.entrance_spawns()[1], maze.tree_at()), "open from both entrances")
	t.check(grid.walkable(maze.entrance_spawns()[0]) and grid.walkable(maze.entrance_spawns()[1]), "the spawns stand on open ground")
	t.check(not grid.walkable(Vector2(cc.map.position.x + 0.5, 0.0)) and not grid.walkable(Vector2(0.0, cc.map.position.y + 0.5)), "the cloud void beyond the maze is closed (§4)")
	t.check(maze.seats().all(func(p: Vector2) -> bool: return grid.walkable(p)) and grid.walkable(maze.stone_at()), "seats and stone are open ground")
	t.check(City.current().place(&"tree") == maze.tree_at() and City.current().place(&"stone") == maze.stone_at() \
			and City.current().place(&"entrance_0") == maze.entrance_spawns()[0] and City.current().place(&"entrance_1") == maze.entrance_spawns()[1] \
			and City.current().place(&"nope") == Vector2.INF, "named places")
	# The Town build path with the Cube's floor and a world to stand the art in.
	t.check(town.pocket_art is CubeArt and town.pocket_art.get_parent() == env.world_parent, "the town stands the Cube's art in the world")
	t.check(town.citadel == null, "no Citadel")
	var art := CubeArt.new().setup(maze)
	t.check(art.wall_chunks().size() <= 64 and art.wall_chunks().size() < maze.walls().size(), "walls drawn in <= 64 chunks, never one node per wall (§11): %d" % art.wall_chunks().size())
	art.set_stage(50.0)
	art.set_stone_lit(true)
	art.set_gate(1, true)
	art.set_believer_gate(0)
	art.set_believer_gate(-1)
	_sorting(t, art)
	var gate: Node2D = art.get_node("gate1")
	t.check(art.get_node("seats0").z_index == CubeArt.FLAT_Z and art.get_node("gate0").z_index == CubeArt.FLAT_Z, "flat parts lie under the y-sorted layer")
	t.check(art.get_node("tree0").z_index == 0 and art.get_node("believer0").z_index == 0, "tall parts stay y-sorted")
	art.set_gate(1, false)
	t.check(gate.z_index == CubeArt.FLAT_Z, "a lowered gate is flat again")
	art.set_gate(1, true)
	t.check(gate.z_index == 0, "a raised gate block is y-sorted")
	var bare := CubeArt.new()
	bare.set_stage(10.0)
	bare.set_stone_lit(true)
	bare.set_gate(0, true)
	t.check(true, "setters on an art with no parts are no-ops (no crash)")
	bare.free()
	art.free()
	_done(s)
	City.use(&"aldermere")
	t.check(City.current() is AldermereCity, "the Cube leaves Aldermere active")


## Sorting (Y-sort screen y = depth * 16): every wall piece lies in its chunk's band by its front depth; a person 1.0 in front of
## its near face has more depth than the chunk's sort origin, one 1.0 behind its far face less.
static func _sorting(t, art: CubeArt) -> void:
	var origin_bad := 0
	var band_bad := 0
	var front_bad := 0
	var behind_bad := 0
	var pieces := 0
	for c: Node2D in art.wall_chunks():
		var chunk := c as CubeArt.Chunk
		if not is_equal_approx(chunk.position.y, chunk.front * 16.0):
			origin_bad += 1
		for r: Rect2 in chunk.rects:
			pieces += 1
			var front := r.end.x + r.end.y
			if floori(front / CubeArt.BAND_DEPTH) != chunk.band:
				band_bad += 1
			# 1.0 in front of the near corner (along either near face's normal), 1.0 behind the far corner.
			for p: Vector2 in [r.end + Vector2(1.0, 0.0), r.end + Vector2(0.0, 1.0)]:
				if (p.x + p.y) * 16.0 <= chunk.position.y:
					front_bad += 1
			for p: Vector2 in [r.position - Vector2(1.0, 0.0), r.position - Vector2(0.0, 1.0)]:
				if (p.x + p.y) * 16.0 >= chunk.position.y:
					behind_bad += 1
	t.check(pieces > 0 and origin_bad == 0, "each chunk sorts at its own origin")
	t.check(band_bad == 0, "every wall piece's front depth lies in its chunk's band")
	t.check(front_bad == 0, "a person 1.0 in front of a wall piece sorts in front of its chunk")
	t.check(behind_bad == 0, "a person 1.0 behind a wall piece sorts behind its chunk")


static func _world() -> Dictionary:
	var env := EnvironmentField.new()
	var world := Node2D.new()
	env.world_parent = world
	var ground := Node2D.new()
	var town := Town.new()
	town.look = Town.Look.NIGHT
	town.build(env, ground)
	var grid := WalkGrid.new().setup(env, town)
	return {"env": env, "town": town, "grid": grid, "world": world, "ground": ground}


static func _done(s: Dictionary) -> void:
	(s.town as Town).teardown()
	(s.env as EnvironmentField).clear()
	(s.env as EnvironmentField).free()
	(s.town as Town).free()
	(s.world as Node).free()
	(s.ground as Node).free()


## The narrowest corridor: at each cell centre the longer of the open runs along x and along y (cells of 0.5 -> ground units).
static func _lane_width(grid: WalkGrid, cc: CubeChamber, maze: CubeMaze) -> float:
	var narrowest := INF
	var half := cc.cells * cc.pitch * 0.5
	for cx in cc.cells:
		for cy in cc.cells:
			var c := Vector2(-half + (cx + 0.5) * cc.pitch, -half + (cy + 0.5) * cc.pitch)
			var rx := _run(grid, c, Vector2.RIGHT)
			var ry := _run(grid, c, Vector2.DOWN)
			narrowest = minf(narrowest, maxf(rx, ry))
	return narrowest


## Walkable length through `c` along `dir`, in ground units.
static func _run(grid: WalkGrid, c: Vector2, dir: Vector2) -> float:
	var n := 0
	for side: float in [1.0, -1.0]:
		var k := 0
		while k < 40 and grid.walkable(c + dir * side * (float(k) * WalkGrid.CELL)):
			k += 1
		n += k
	# the centre cell was counted from both sides
	return float(n - 1) * WalkGrid.CELL
