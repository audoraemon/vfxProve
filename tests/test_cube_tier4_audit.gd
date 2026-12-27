extends RefCounted
## The Ancient Tree's audit: every Tier 4 key of the six god types in `cube_t4`, real effects through Rules.cast (Cube higher Awakens Task 14).
## One case a key that misbehaved, asserting the Cube rule's outcome beside a control without it (Task 15): Eminent Domain opened the maze's walls
## and its rubble alone shut a door for good; The Folded Ward's NO WAY IN carried a marcher up the road, and its Pocket Square set him down
## beside the tree. Every other key: one cast, walls and raised gates solid, nobody in a wall. Beside them, what bounds the wave: Dread's dark
## and Sanctuary's wall of people let the marchers go within 60 s, and only Pale Reign on a whole wave fills Halcyon's Gaze in one cast.

const RIG := preload("res://tests/cube_rig.gd")
const CP := preload("res://tests/test_cube_party.gd")
const KIT := preload("res://tools/dev/routes/cube_kit.gd")
const FxStage := preload("res://tests/fx_stage.gd")
const OTHERS := ["tsunami", "cinder", "gatebelow", "pale", "dread", "shadowplay", "allroads", "fenced", "sanctuary"]


static func run(t) -> void:
	GodTree.dev_fill = true
	_all_keys(t)
	_eminent_walls(t)
	_eminent_rubble(t)
	_fold_in(t)
	_pocket(t)
	for key: String in OTHERS:
		_cast_holds(t, key)
	_no_mark(t)
	_holds_end(t)
	_gaze(t)
	GodTree.dev_fill = false
	City.use(&"aldermere")


static func _all_keys(t) -> void:
	var keys: Array[String] = []
	for type: String in GodTree.RING:
		for key in GodTree.keys_for(type, 4):
			if not GodTree.keys_for(type, 3).has(key):
				keys.append(String(key))
	var mine: Array[String] = ["eminent", "foldward"]
	mine.append_array(OTHERS)
	mine.append("anathema")  # refused in the Cube: _no_mark
	keys.sort()
	mine.sort()
	t.check(keys == mine, "the audit covers exactly the six types' Tier 4 keys: %s" % [keys])


static func _world(key: String, level := 1) -> Dictionary:
	var s := RIG.world("cube_t4", PackedStringArray([key]))
	var rules: Rules = s.rules
	var bf := FxStage.make(7)
	var ctx := bf.ctx
	ctx.env = s.env
	ctx.field = s.field
	ctx.crowd = s.crowd
	ctx.rules = rules
	(s.crowd as Crowd).night_mission = true  # the chamber's night, as Mission sets it (Dread needs the dark)
	s["bf"] = bf
	s["fx"] = []
	rules.free_play = true
	rules.levels = {key: level}
	rules.caster = func(sc: GDScript, g: Vector2, e: Dictionary) -> FxTimeline:
		return FxTimeline.cast(sc, ctx, g, e)
	return s


static func _done(s: Dictionary) -> void:
	Person.frame_no = -1
	RIG.done(s)
	FxStage.drop(s.bf)


## Steps the night, the visitors and every effect cast, `seconds` long; `each` after each step. The engine's frame count is stepped by hand:
## a test runs inside one frame, and an unhurried man (a compelled one too) thinks only every other frame, so half of them would never think.
static func _drive(s: Dictionary, seconds: float, each := Callable()) -> void:
	var left := seconds
	while left > 0.001:
		CP._run(s, 0.1, func() -> void:
			Person.frame_no += 1
			for fx in s.fx:
				if is_instance_valid(fx) and not fx.finished:
					fx._process(0.05)
			for pack in (s.crowd as Crowd).visitors:
				pack.step(0.05)
			if each.is_valid():
				each.call())
		left -= 0.1


static func _cast(s: Dictionary, at: Vector2, extra := {}) -> FxTimeline:
	var fx: FxTimeline = (s.rules as Rules).cast(0, at, extra)
	if fx != null:
		(s.fx as Array).append(fx)
	return fx


static func _knot(d: CubeDirector) -> Vector2:
	var men := d.marchers()
	var best := Vector2.ZERO
	var n := -1
	for p in men:
		var c := men.filter(func(q: Person) -> bool: return q.ground_pos.distance_to(p.ground_pos) <= 6.0).size()
		if c > n:
			n = c
			best = p.ground_pos
	return best


## The centres of the cells of `rect`.
static func _cells(rect: Rect2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var y := rect.position.y + WalkGrid.CELL * 0.5
	while y < rect.end.y:
		var x := rect.position.x + WalkGrid.CELL * 0.5
		while x < rect.end.x:
			out.append(Vector2(x, y))
			x += WalkGrid.CELL
		y += WalkGrid.CELL
	return out


static func _solid(grid: WalkGrid, rects: Array) -> Dictionary:
	var out := {}
	for r: Rect2 in rects:
		for c in _cells(r):
			if not grid.walkable(c):
				out[c] = true
	return out


static func _opened(grid: WalkGrid, cells: Dictionary) -> int:
	return cells.keys().filter(func(c: Vector2) -> bool: return grid.walkable(c)).size()


static func _stone(d: CubeDirector) -> Vector2:
	return d.maze.stone_at() if d._grid.walkable(d.maze.stone_at()) else d.snap(d.maze.stone_at())


static func _doors_reaching(s: Dictionary) -> Array:
	var d: CubeDirector = s.d
	return range(d.maze.entrance_spawns().size()).map(func(e: int) -> bool: return (s.grid as WalkGrid).reaches(d.maze.entrance_spawns()[e], _stone(d)))


## Eminent Domain clears its strip and in the Cube opens no street (MissionDirector.opens_streets()): every maze wall cell stays solid. Control,
## under a director that does not say so: it opens them.
static func _eminent_walls(t) -> void:
	for rule_on in [true, false]:
		var s := _world("eminent")
		var d: CubeDirector = s.d
		d.begin()
		var grid: WalkGrid = s.grid
		var cells := _solid(grid, d.maze.walls())
		var at := _stone(d)
		if not rule_on:
			(s.rules as Rules).director = MissionDirector.new()
		var fx := _cast(s, at, {"dir": Vector2(1, 0), "to": at + Vector2(3, 0)})
		_drive(s, 5.0)
		var open := _opened(grid, cells)
		if rule_on:
			t.check(fx != null and open == 0, "Eminent Domain opens no maze wall cell (%d open)" % open)
		else:
			t.check(fx != null and open > 0, "control: with streets opened the strip leaves %d wall cells walkable" % open)
		_done(s)


## Eminent Domain lays no law rubble where the director cuts seals short (nothing in the Cube clears it): every door still reaches the stone. Control,
## in a chamber that cuts no seal: the rubble alone shuts the west door.
static func _eminent_rubble(t) -> void:
	for rule_on in [true, false]:
		var s := _world("eminent")
		var d: CubeDirector = s.d
		var life := d.chamber.seal_life
		if not rule_on:
			d.chamber.seal_life = 0.0
		d.begin()
		t.check(_doors_reaching(s).all(func(v: bool) -> bool: return v), "every door reaches the stone before the cast")
		var path := (s.grid as WalkGrid).path(d.maze.entrance_spawns()[0], d.maze.tree_at())
		var to: Vector2 = CubeDirector._along(path, 4.0)
		var fx := _cast(s, to - Vector2(4, 0), {"dir": Vector2(1, 0), "to": to}) as EminentFx
		_drive(s, 69.0)
		if rule_on:
			t.check(fx != null and fx.heaps.is_empty() and _doors_reaching(s).all(func(v: bool) -> bool: return v),
				"Eminent Domain lays no heaps and shuts no door")
		else:
			t.check(fx != null and not _doors_reaching(s)[0], "control: without the rule, 69 s on, its rubble alone still shuts the west door")
		d.chamber.seal_life = life
		_done(s)


## The most road a marcher gains on the tree in any half second over 15 s (a march makes about 2).
static func _best_gain(s: Dictionary) -> float:
	var d: CubeDirector = s.d
	var tree := d.maze.tree_at()
	var most := 0.0
	for k in 30:
		var was := {}
		for p in d.marchers():
			was[p.get_instance_id()] = d._road(p.ground_pos, tree)
		_drive(s, 0.5)
		for p in d.marchers():
			if was.has(p.get_instance_id()):
				most = maxf(most, float(was[p.get_instance_id()]) - d._road(p.ground_pos, tree))
	return most


## The Folded Ward's NO WAY IN stops a marcher at the edge where the fold would carry him toward the tree. Control, without the send rule: he
## comes out up the road.
static func _fold_in(t) -> void:
	var got: Array[float] = []
	for rule_on in [true, false]:
		var s := _world("foldward")
		var d: CubeDirector = s.d
		d.lone = true
		d.begin()
		_drive(s, 6.0)
		if not rule_on:
			d.crowd.send_rule = Callable()
		_cast(s, Vector2(-20.53249, -5.032485), {"mode": "in"})
		got.append(_best_gain(s))
		_done(s)
	t.check(got[0] < 4.0, "The Folded Ward, NO WAY IN: no marcher gains road by the fold (%.1f in half a second)" % got[0])
	t.check(got[1] > 6.0, "control: without the rule one gains %.1f" % got[1])


## Pocket Square (level 5) sets no marcher down nearer the tree by road, wherever the click says. Control, without the send rule: beside the tree.
static func _pocket(t) -> void:
	for rule_on in [true, false]:
		var s := _world("foldward", 5)
		var d: CubeDirector = s.d
		d.lone = true
		d.begin()
		_drive(s, 6.0)
		var tree := d.maze.tree_at()
		var inq := d.party().inquisitor
		var fx := _cast(s, inq.ground_pos) as FoldedWardFx
		_drive(s, FoldedWardFx.T_FOLD + fx.lv_span + 0.3)
		if not rule_on:
			d.crowd.send_rule = Callable()
		var before := d._road(inq.ground_pos, tree)
		var set_down := fx.follow_up(tree + Vector2(2.6, 0.0), {})
		_drive(s, 0.3)
		var after := d._road(inq.ground_pos, tree)
		if rule_on:
			t.check(set_down and after >= before - 1.0 and (s.grid as WalkGrid).walkable(inq.ground_pos),
				"Pocket Square sets the inquisitor down no nearer the tree (road %.1f -> %.1f)" % [before, after])
		else:
			t.check(set_down and before > 20.0 and after < 8.0, "control: without the rule he is set down beside the tree (%.1f -> %.1f)" % [before, after])
		_done(s)


static func _in_wall(s: Dictionary) -> Array:
	var d: CubeDirector = s.d
	var grid: WalkGrid = s.grid
	var people: Array = d.marchers()
	people.append_array(d.believers.all())
	return people.filter(func(p: Person) -> bool:
		if not p.is_alive() or p.inside or grid.walkable(p.ground_pos):
			return false
		var near := grid.nearest_walkable(p.ground_pos, 2)
		return near == Vector2.INF or near.distance_to(p.ground_pos) > WalkGrid.CELL)


## Anathema has no building to mark in the Cube: the cast is refused (the director's cast_refusal()).
static func _no_mark(t) -> void:
	var s := _world("anathema")
	var d: CubeDirector = s.d
	d.begin()
	_drive(s, 3.0)
	t.check(_cast(s, _knot(d)) == null, "anathema: refused in the Cube, nothing is cast")
	_done(s)


## One cast on the thickest knot of the first wave, the plan's gates up (a gate the breaker broke is not the cast's).
static func _cast_holds(t, key: String) -> void:
	var s := _world(key)
	var d: CubeDirector = s.d
	var grid: WalkGrid = s.grid
	var cells := _solid(grid, d.maze.walls())
	var gates: Array = KIT.plan_gates(d.chamber.id, [0])
	for g: int in gates:
		d.toggle_gate(g)
	d.begin()
	_drive(s, 20.0)
	for g: int in gates:
		if d.raised[g]:
			cells.merge(_solid(grid, [d.maze.slots()[g].rect]))
	var at := _knot(d)
	var fx := _cast(s, at, {"dir": Vector2(1, 0), "to": at + Vector2(3.0, 2.0)})
	_drive(s, 14.0)
	for g: int in (d.rule(&"breaker") as CubeBreaker).broken():
		for c in _cells(d.maze.slots()[g].rect):
			cells.erase(c)
	var open := _opened(grid, cells)
	var walled := _in_wall(s)
	t.check(fx != null and open == 0 and walled.is_empty(), "%s: cast, walls and raised gates solid (%d open), nobody in a wall (%d)" % [key, open, walled.size()])
	_done(s)


## The longest a man of the first group, away from the stone and not fighting, stands in one place over 80 s; -1 when `key` was refused.
static func _longest_still(key: String) -> float:
	var s := _world(key if key != "" else "dread", 5)
	var d: CubeDirector = s.d
	d.lone = true
	d.begin()
	_drive(s, 12.0)
	var inq := d.party().inquisitor
	var path := d._grid.path(d.snap(inq.ground_pos), _stone(d))
	var fx: FxTimeline = null
	if key == "dread":
		fx = _cast(s, CubeDirector._along(path, 8.0))
	elif key == "sanctuary":
		fx = _cast(s, inq.ground_pos, {"to": CubeDirector._along(path, 5.0)})  # the party itself is the wall, across its own road
	var cast_ok := fx != null
	var still := {}
	var longest := 0.0
	for i in 160:
		var was := {}
		for p in d.marchers():
			was[p.get_instance_id()] = p.ground_pos
		_drive(s, 0.5)
		for p in d.marchers():
			var id := p.get_instance_id()
			var held := was.has(id) and p.mind != Person.Mind.FIGHT and p.ground_pos.distance_to(d.maze.stone_at()) > 6.0 \
				and p.ground_pos.distance_to(was[id]) < 0.05
			still[id] = float(still.get(id, 0.0)) + 0.5 if held else 0.0
			longest = maxf(longest, still[id])
	_done(s)
	return longest if key == "" or cast_ok else -1.0


## Neither shuts a grid cell; both hold people, and at their highest level both let go within a minute.
static func _holds_end(t) -> void:
	var free := _longest_still("")
	for key in ["dread", "sanctuary"]:
		var held := _longest_still(key)
		t.check(held > free + 10.0 and held < 60.0, "%s at level 5 holds a marcher %.1f s (%.1f with no cast), under the minute" % [key, held, free])


## One Pale Reign: a few groups' deaths leave the Gaze short of full; a whole wave in the maze fills it (12 s without growth).
static func _gaze(t) -> void:
	for when in [30.0, 100.0]:
		var s := _world("pale")
		var d: CubeDirector = s.d
		d.begin()
		_drive(s, when)
		var gaze := d.rule(&"gaze") as CubeGaze
		var peak := [gaze.value, false]
		_cast(s, _knot(d))
		_drive(s, 22.0, func() -> void:
			peak[0] = maxf(peak[0], gaze.value)
			peak[1] = peak[1] or gaze.looking() > 0.0)
		if when < 50.0:
			t.check(peak[0] > 0.0 and not peak[1], "Pale Reign on an early wave: the Gaze reaches %d, no look" % int(peak[0]))
		else:
			t.check(peak[1], "Pale Reign on a whole wave fills the Gaze: Halcyon looks")
		_done(s)
