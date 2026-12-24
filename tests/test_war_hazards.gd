extends RefCounted
## The War Field's hazard registry and walk grid (Crusade War 4, Task B1, spec §6):
##  - every lasting hazard node answers hazard_area(): a circle for a pit and for fire, a segment for a crack, {} while not armed or once over;
##  - WarHazards marks the walk grid from them: pits and cracks blocked (grown by HAZARD_MARGIN), fire only dear to cross, and clears it
##    again, byte for byte, when they end;
##  - on the War Field, 20 Persons sent across a pit for 100 s all go round or stop at the lip, and the pit's only dead are those standing
##    in it when it opened;
##  - a town keeps today's behaviour: no registry, an untouched grid; and on the War Field a battle with no hazard is the same battle with
##    the registry unset or set (same-run twins, never a recorded constant: F24).

const TD := preload("res://tests/test_crusade_director.gd")
const FxStage := preload("res://tests/fx_stage.gd")
const TownSolaris := preload("res://tests/test_solaris.gd")


static func run(t) -> void:
	await t.process_frame  # the suites start before the root is in the tree, and the registry reads the tree's group
	_areas(t)
	_registry_and_grid(t)
	_restored(t)
	_fire_is_dear(t)
	_blocks_and_detour(t)
	_director_hook(t)
	_pit_crossing(t)
	_round_order(t)
	_town_knows_no_hazard(t)
	_war_twins(t)


## Every cell of the grid, solid and cost: what "byte-equal to before" compares.
static func _snapshot(g: WalkGrid) -> PackedByteArray:
	var out := PackedByteArray()
	var reg := g.grid.region
	for y in range(reg.position.y, reg.end.y):
		for x in range(reg.position.x, reg.end.x):
			var id := Vector2i(x, y)
			out.append(1 if g.grid.is_point_solid(id) else 0)
			out.append(clampi(roundi(g.grid.get_point_weight_scale(id) * 10.0), 0, 255))
	return out


static func _stage_pit(bf: Battlefield, at: Vector2, r: float) -> SolarisPit:
	var pit := SolarisPit.new().setup(bf.ctx.field, at, r, 1.0)
	bf.ctx.world.add_child(pit)
	return pit


## hazard_area() for each of the three kinds: while armed, and {} before and after.
static func _areas(t) -> void:
	var bf := FxStage.make(3)
	var pit := _stage_pit(bf, Vector2(4.0, 3.0), 2.0)
	t.check(pit.hazard_area().is_empty(), "a pit still under the beam is no hazard yet")
	pit.armed = true
	var a := pit.hazard_area()
	t.check(a.kind == &"pit" and a.shape == &"circle" and a.at == Vector2(4.0, 3.0) and is_equal_approx(float(a.r), 2.0 * SolarisPit.FALL_SHARE)
		and a.has("id") and a.has("a") and a.has("b") and a.has("half"), "an armed pit is a circle at its centre, as far as it takes (%s)" % str(a))
	var moved := Vector2(6.0, 3.0)
	pit.move_to(moved)
	t.check(pit.hazard_area().at == moved and pit.hazard_area().id == a.id, "the Wandering Sun carries it: the same hazard, a new place")

	var fis := EarthshatterFx.Fissure.new().setup(bf.ctx.field, Vector2(-5.0, 0.0), Vector2(5.0, 0.0), 0.8, 7)
	bf.ctx.ground.add_child(fis)
	fis.armed = true
	t.check(fis.hazard_area().is_empty(), "a crack that has not opened has no area")
	fis.reach = 4.0
	var c := fis.hazard_area()
	t.check(c.kind == &"crack" and c.shape == &"segment" and c.a == Vector2(-5.0, 0.0) and c.b.is_equal_approx(Vector2(-1.0, 0.0))
		and is_equal_approx(float(c.half), 0.8 * 0.9), "an armed crack is the segment as far as it has opened (%s)" % str(c))
	fis.reach = 6.0
	t.check(fis.hazard_area().b.is_equal_approx(Vector2(1.0, 0.0)) and fis.hazard_area().id == c.id, "it grows as it opens: the same hazard, a longer segment")
	fis.armed = false
	t.check(fis.hazard_area().is_empty(), "not armed: {}")

	var sprite := GroundFireSprite.new().setup(GroundFire.new(Vector2(0.0, 8.0), GroundFire.RADIUS, 1000), bf.ctx)
	var f := sprite.hazard_area()
	t.check(f.kind == &"fire" and f.shape == &"circle" and f.at == Vector2(0.0, 8.0) and is_equal_approx(float(f.r), GroundFire.RADIUS),
		"burning ground is a circle of its radius (%s)" % str(f))
	var ids := {a.id: true, c.id: true, f.id: true}
	t.check(ids.size() == 3, "the three kinds never share an id")
	sprite.patch.out = true
	t.check(sprite.hazard_area().is_empty(), "a fire that is out is {}")
	bf.ctx.field.clear()
	FxStage.drop(bf)


## A grid and an open stretch of the War Field's west bank to put hazards on.
static func _world() -> Dictionary:
	var s := TD._world(1)
	return s


static func _registry_and_grid(t) -> void:
	var s := _world()
	var grid: WalkGrid = s.grid
	var tree := Engine.get_main_loop() as SceneTree
	var bf := FxStage.make(4)
	var hz := WarHazards.new().setup(s.d, grid)
	var seen: Array[int] = []
	var gone: Array[int] = []
	hz.opened.connect(func(id: int) -> void: seen.append(id))
	hz.ended.connect(func(id: int) -> void: gone.append(id))
	var before := _snapshot(grid)
	var v0 := grid.version
	var at := Vector2(-24.0, 8.0)
	var pit := _stage_pit(bf, at, 3.0)
	hz.poll()
	t.check(seen.is_empty() and grid.hazard_count() == 0 and _snapshot(grid) == before, "an unarmed pit is not marked")
	pit.armed = true
	hz.poll()
	var id := int(pit.hazard_area().id)
	t.check(seen == [id] and grid.hazard_count() == 1 and grid.version > v0, "armed: the registry opens it once and the grid knows it")
	var r := 3.0 * 1.06 + WarHazards.HAZARD_MARGIN  # (the registry holds the DRAWN hole, radius x 1.06, written out)
	t.check(not grid.walkable(at) and not grid.walkable(at + Vector2(r - 0.3, 0.0)) and grid.walkable(at + Vector2(r + 0.8, 0.0)),
		"its ground is blocked out to the lip grown by HAZARD_MARGIN")
	hz.poll()
	t.check(seen.size() == 1, "polling again does not open it twice")
	t.check(hz.active().size() == 1 and hz.active()[0].id == id, "active() lists it")
	var v1 := grid.version
	pit.move_to(at + Vector2(0.0, 4.0))
	hz.poll()
	t.check(grid.walkable(at) and not grid.walkable(at + Vector2(0.0, 4.0)) and grid.hazard_count() == 1 and grid.version > v1,
		"a pit that moved is marked where it is now, and the old ground is open")
	pit.armed = false  # (nothing ends a pit today; a future hazard that ends is {} again)
	hz.poll()
	t.check(gone == [id] and grid.hazard_count() == 0 and _snapshot(grid) == before, "when it ends the grid is byte-equal to before")
	pit.free()
	bf.ctx.field.clear()
	FxStage.drop(bf)
	TD._done(s)
	t.check(tree != null, "(a tree to poll)")


static func _restored(t) -> void:
	var s := _world()
	var grid: WalkGrid = s.grid
	var before := _snapshot(grid)
	var a := grid.cells_in_circle(Vector2(-24.0, 0.0), 3.0)
	var b := grid.cells_in_circle(Vector2(-22.0, 0.0), 3.0)
	t.check(a.size() > 100 and b.size() > 100, "a circle of 3 is a hundred cells and more")
	var seg := grid.cells_along(Vector2(-30.0, -10.0), Vector2(-30.0, -4.0), 0.5)
	t.check(seg.size() >= 12 * 2 and seg.size() <= 14 * 3 + 4, "a segment of 6 and half-width 0.5 is about 14 x 2 cells (%d)" % seg.size())
	grid.set_hazard(1, a, true)
	grid.set_hazard(2, b, true)
	t.check(grid.hazard_count() == 2 and not grid.walkable(Vector2(-24.0, 0.0)) and not grid.walkable(Vector2(-21.0, 0.0)), "two hazards overlap and both block")
	grid.clear_hazard(1)
	t.check(not grid.walkable(Vector2(-22.0, 0.0)) and grid.walkable(Vector2(-26.5, 0.0)), "clearing one leaves the other's cells blocked and frees only its own")
	# The ground changes under a hazard (a building falls there): it is the ground when the hazard goes.
	var cell := grid.world_to_id(Vector2(-22.0, 0.0))
	var spot := Rect2(grid.id_to_world(cell) - Vector2(0.1, 0.1), Vector2(0.2, 0.2))
	grid.stamp(spot, true)
	grid.clear_hazard(2)
	t.check(grid.grid.is_point_solid(cell), "a cell closed while the hazard lay on it stays closed after")
	grid.stamp(spot, false)
	t.check(_snapshot(grid) == before, "every other cell is as it was, byte for byte")
	var v := grid.version
	grid.set_hazard(3, a, false, 4.0)
	grid.clear_hazard(3)
	t.check(grid.version >= v + 2 and _snapshot(grid) == before and grid.hazard_count() == 0, "a dear hazard comes and goes without a trace; each change bumps the version")
	grid.clear_hazard(99)
	t.check(grid.hazard_count() == 0, "clearing one that was never set is nothing")
	TD._done(s)


static func _fire_is_dear(t) -> void:
	var s := _world()
	var grid: WalkGrid = s.grid
	var at := Vector2(-24.0, 0.0)
	var from := at + Vector2(-4.0, 0.0)
	var to := at + Vector2(4.0, 0.0)
	var plain := grid.path(from, to)
	var cells := grid.cells_in_circle(at, 1.5)
	grid.set_hazard(5, cells, false, WarHazards.HAZARD_DEAR)
	t.check(grid.grid.get_point_weight_scale(grid.world_to_id(at)) == WarHazards.HAZARD_DEAR and grid.walkable(at), "fire: the centre costs HAZARD_DEAR times and is still open")
	t.check(grid.pace_at(at) == 1.0, "pace_at is unchanged: whoever is in it walks at his own pace")
	var dear := grid.path(from, to)
	var through := false
	for p in dear:
		if p.distance_to(at) < 1.4:
			through = true
	var through_before := false
	for p in plain:
		if p.distance_to(at) < 1.4:
			through_before = true
	t.check(through_before and not through and not dear.is_empty(), "the route that ran through goes round it (open ground beside it)")
	grid.set_slow(grid.world_to_id(at), 0.5)
	t.check(is_equal_approx(grid.grid.get_point_weight_scale(grid.world_to_id(at)), WarHazards.HAZARD_DEAR * 2.0), "a slow cell under fire costs both")
	grid.set_slow(grid.world_to_id(at), 1.0)
	grid.clear_hazard(5)
	t.check(grid.grid.get_point_weight_scale(grid.world_to_id(at)) == 1.0, "and one cost again when it is out")
	TD._done(s)


static func _blocks_and_detour(t) -> void:
	var s := _world()
	var grid: WalkGrid = s.grid
	var bf := FxStage.make(5)
	var hz := WarHazards.new().setup(s.d, grid)
	var at := Vector2(-24.0, 0.0)
	var pit := _stage_pit(bf, at, 3.0)
	pit.armed = true
	var fis := EarthshatterFx.Fissure.new().setup(bf.ctx.field, Vector2(-30.0, 10.0), Vector2(-20.0, 10.0), 0.6, 3)
	bf.ctx.ground.add_child(fis)
	fis.armed = true
	fis.reach = 8.0
	hz.poll()
	t.check(hz.blocks(Vector2(-34.0, 6.0), Vector2(-14.0, 6.0), 0.0).is_empty(), "a way past both is clear")
	var hit := hz.blocks(Vector2(-34.0, 0.0), Vector2(-14.0, 0.0), 0.0)
	var lip := 3.0 * 1.06  # (the drawn rim)
	t.check(not hit.is_empty() and hit.kind == &"pit" and absf(float(hit.enter.x) - (-24.0 - lip)) < 0.01 and absf(float(hit.s) - (10.0 - lip)) < 0.01,
		"a straight way into the pit meets its lip (%s)" % str(hit))
	var wide := hz.blocks(Vector2(-34.0, 0.0), Vector2(-14.0, 0.0), WarHazards.HALT_GAP)
	t.check(absf(float(wide.s) - (10.0 - lip - WarHazards.HALT_GAP)) < 0.01, "grown by HALT_GAP it is met a gap sooner")
	var inside := hz.blocks(at, at + Vector2(5.0, 0.0), 0.0)
	t.check(not inside.is_empty() and float(inside.s) == 0.0 and inside.enter == at, "from inside it is met at once")
	var along := hz.blocks(Vector2(-25.0, 4.0), Vector2(-25.0, 16.0), 0.0)
	t.check(not along.is_empty() and along.kind == &"crack" and absf(float(along.enter.y) - (10.0 - 0.6)) < 0.01, "a way across the crack meets its edge (%s)" % str(along))
	var d := hz.detour(Vector2(-34.0, 0.0), Vector2(-14.0, 0.0))
	var clear := not d.is_empty()
	for p in d:
		if p.distance_to(at) < lip:
			clear = false
	t.check(clear, "the detour round the pit keeps out of it")
	t.check(not hz.closed(Vector2(-34.0, 0.0), Vector2(-14.0, 0.0)), "open ground round it: not closed")
	# A crack the whole width of the map leaves no way: the bank's two ends are cut.
	var wall := EarthshatterFx.Fissure.new().setup(bf.ctx.field, Vector2(-30.0, -23.5), Vector2(-30.0, 23.5), 0.8, 9)
	bf.ctx.ground.add_child(wall)
	wall.armed = true
	wall.reach = 47.0
	hz.poll()
	t.check(hz.closed(Vector2(-34.0, 0.0), Vector2(-26.0, 0.0)), "a crack across the whole bank closes the way")
	t.check(hz.detour(Vector2(-34.0, 0.0), Vector2(-26.0, 0.0)).is_empty(), "and there is no detour")
	t.check(not hz.closed(Vector2(-34.0, 3.0), Vector2(-34.0, -3.0)), "a way that does not cross it is not closed")
	for n: Node in [pit, fis, wall]:
		n.free()
	bf.ctx.field.clear()
	FxStage.drop(bf)
	TD._done(s)


## The director makes the registry when it begins, and steps it.
static func _director_hook(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	TD._run(s, 1.0)
	t.check(d.hazards != null and d.hazards.active().is_empty(), "the War Field's director has a registry, with nothing in it")
	var bf := FxStage.make(6)
	var pit := _stage_pit(bf, Vector2(-24.0, -8.0), 2.0)
	pit.armed = true
	TD._run(s, 0.3)
	t.check(d.hazards.active().size() == 1 and (s.grid as WalkGrid).hazard_count() == 1, "an armed pit is seen within a LOOK of the battle's steps")
	pit.free()
	TD._run(s, 0.3)
	t.check(d.hazards.active().is_empty() and (s.grid as WalkGrid).hazard_count() == 0, "a freed one is gone from both")
	FxStage.drop(bf)
	TD._done(s)


## 20 Persons sent across a pit for 100 s: all go round or stop at the lip; the pit's only dead stood in it when it opened.
static func _pit_crossing(t) -> void:
	var s := _world()
	var grid: WalkGrid = s.grid
	var crowd: Crowd = s.crowd
	var bf := FxStage.make(7)
	var hz := WarHazards.new().setup(s.d, grid)
	var at := Vector2(-24.0, 0.0)
	var r := 3.0
	var pit := _stage_pit(bf, at, r)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var walkers: Array[Person] = []
	for i in 20:
		var y := -4.0 + 8.0 * float(i) / 19.0
		var p := crowd.add_soldier(Vector2(-33.0, y), rng)
		p.field = bf.ctx.field
		bf.ctx.field.add(p)
		walkers.append(p)
	var in_a := crowd.add_soldier(at + Vector2(0.4, 0.2), rng)
	var in_b := crowd.add_soldier(at + Vector2(-1.0, 0.5), rng)
	for p: Person in [in_a, in_b]:
		bf.ctx.field.add(p)
	pit.armed = true  # it opens under two of them, with the 20 on their way
	hz.poll()
	for i in 20:
		walkers[i].send_to_post(Vector2(-15.0, walkers[i].ground_pos.y))
	var closest := INF
	var steps := 0
	for k in 1000:
		steps += 1
		Person.frame_no += 1
		for p: Person in crowd.soldiers.duplicate():
			if is_instance_valid(p):
				p.frame(TD.DT)
		pit.advance(TD.DT)
		hz.step(TD.DT)
		for p in walkers:
			if p.is_alive():
				closest = minf(closest, p.ground_pos.distance_to(at))
	var alive := 0
	var over := 0
	for p in walkers:
		if p.is_alive():
			alive += 1
		if p.ground_pos.x > -19.0:
			over += 1
	t.check(not in_a.is_alive() and not in_b.is_alive() and in_a._kind == &"pit", "the two who stood in it when it opened fell")
	t.check(alive == 20 and pit.fallen == 2, "nobody else: the pit's dead are the two (%d alive, %d fallen)" % [alive, pit.fallen])
	t.check(closest >= r * SolarisPit.FALL_SHARE + 0.2, "none came nearer than the lip (closest %.2f of %.2f)" % [closest, r * SolarisPit.FALL_SHARE])
	t.check(over >= 15, "and nearly all went round it and on (%d of 20 are past it)" % over)
	pit.free()
	bf.ctx.field.clear()
	FxStage.drop(bf)
	TD._done(s)


## A walk grid whose ground is open but for the spots listed (centre, radius): water or a wall beside a hole, laid exactly where a step round it would land.
class ShutGrid extends WalkGrid:
	var shut: Array[Vector3] = []

	func open_ground(g: Vector2) -> bool:
		for c in shut:
			if g.distance_to(Vector2(c.x, c.y)) <= c.z:
				return false
		return true


## CW4 I2 fix 1: the order of a step round a hole (WarHazards.step_round). A man 5 from a pit's middle (drawn edge 3.0, his margin 0.4: the edge he walks is 3.4) aims straight through it.
## (1) His first hand's step at the edge is shut and the other hand's is open: he turns back and goes round the other way at the edge, as before C2 (his own distance is never tried
## while the edge leads on). (2) Both hands are shut at the edge: he goes round at his own distance on his first hand, and so does a man who had turned back already (C2: before it he
## stood for ever on a bank beside a hole).
static func _round_order(t) -> void:
	var grid := ShutGrid.new()
	var hz := WarHazards.new().setup(null, grid)
	var near: Array[Dictionary] = [{"id": 1, "shape": &"circle", "at": Vector2.ZERO, "r": 3.0}]
	var from := Vector2(0.0, 5.0)
	var aim := Vector2(0.0, -10.0)
	var reach := 0.5
	var margin := 0.4
	var edge := 3.0 + margin
	var left := (from + Vector2(-reach, 0.0)).normalized()  # (the way round on hand +1: his out (0, 1) turned a quarter, then out from the middle)
	var right := (from + Vector2(reach, 0.0)).normalized()
	grid.shut = [Vector3(left.x * edge, left.y * edge, 0.3)]
	var r: Array = hz.step_round(from, aim, reach, margin, 1, near)
	var at: Vector2 = r[0]
	t.check(int(r[1]) == -2 and at.distance_to(right * edge) < 0.01,
		"(1) shut at the edge on his first hand, open on the other: he turns back and goes round the other way at the edge (%s, hand %d; at the edge on the other hand: %s)" % [str(at), int(r[1]), str(right * edge)])
	grid.shut = [Vector3(left.x * edge, left.y * edge, 0.3), Vector3(right.x * edge, right.y * edge, 0.3)]
	r = hz.step_round(from, aim, reach, margin, 1, near)
	at = r[0]
	t.check(int(r[1]) == 1 and at.distance_to(left * from.length()) < 0.01,
		"(2) shut at the edge on both hands: he goes round at his own distance on his first hand (%s, hand %d; there: %s)" % [str(at), int(r[1]), str(left * from.length())])
	r = hz.step_round(from, aim, reach, margin, 2, near)
	at = r[0]
	t.check(int(r[1]) == 2 and at.distance_to(left * from.length()) < 0.01,
		"(2) and one who had turned back already goes on round at his own distance (%s, hand %d)" % [str(at), int(r[1])])
	grid.shut.append(Vector3(left.x * from.length(), left.y * from.length(), 0.3))
	grid.shut.append(Vector3(right.x * from.length(), right.y * from.length(), 0.3))
	r = hz.step_round(from, aim, reach, margin, 1, near)
	t.check(r[0] == from and int(r[1]) == -2, "and with no way at the edge or at his own distance he stands, turned back, as before (%s, hand %d)" % [str(r[0]), int(r[1])])


## A checksum of where every soldier of the crowd stands.
static func _sum(crowd: Crowd) -> String:
	var out := PackedStringArray()
	for p: Person in crowd.soldiers:
		if is_instance_valid(p):
			out.append("%d:%.3f,%.3f" % [1 if p.is_alive() else 0, p.ground_pos.x, p.ground_pos.y])
	return "\n".join(out).sha256_text()


## A town with an armed Solaris pit has no registry and no hazard on its grid, and 30 s of its people run the same twice. (That a town is what it was before the hazards, the town reference rows prove.)
static func _town_knows_no_hazard(t) -> void:
	var sums: Array[String] = []
	for round in 2:
		var made := TownSolaris._setup()
		var crowd: Crowd = made[0]
		var grid: WalkGrid = made[2]
		var ctx: FxContext = made[5]
		var at := Vector2(2.75, 11.25)
		var pit := SolarisPit.new().setup(ctx.field, at, 2.0, 1.0)
		ctx.world.add_child(pit)
		pit.armed = true
		for i in 300:
			Person.frame_no += 1
			for p: Person in crowd.soldiers.duplicate() + crowd.citizens.duplicate():
				if is_instance_valid(p):
					p.frame(0.1)
			pit.advance(0.1)
		sums.append(_sum(crowd))
		t.check(grid.hazard_count() == 0 and not (grid.walkable(at) == false), "a town's pit blocks nothing on the grid: nobody there knows to go round")
		TownSolaris._done(made)
	t.check(sums[0] == sums[1], "and 30 s of the town's people are the same twice over")


## On the War Field, with no hazard, the registry unset and the registry set are the same battle (30 s of every soldier's place).
static func _war_twins(t) -> void:
	var sums: Array[String] = []
	for with_registry in [false, true]:
		var s := TD._world(2)
		var d: CrusadeDirector = s.d
		TD._run(s, 0.5)
		if not with_registry:
			d.hazards = null
		TD._run(s, 30.0)
		sums.append(_sum(s.crowd))
		t.check((d.hazards != null) == with_registry and (s.grid as WalkGrid).hazard_count() == 0, "twin %s: no hazard on the grid" % str(with_registry))
		TD._done(s)
	t.check(sums[0] == sums[1], "30 s of a hazard-free battle: the registry unset and set give the same places")
