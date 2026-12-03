extends RefCounted
## QuietRings (Tier 1 groundwork G1), on its own: the ring takes the men out at setup and holds them, hushes a walker in play, gives them back when the spot
## stops being held, moves a ring (the doorstep), spares `is_mine` men and gives all back at teardown. (StarfallDirector's use of it is pinned by test_starfall,
## test_warning_rework and test_warning_quiet, and by the Warning's reference rows.)

const DT := 0.05
static var _frame := 0


static func run(t) -> void:
	_keepout(t)
	_setup_and_release(t)
	_mine_and_teardown(t)
	_move_spot(t)
	_move_gives_back(t)
	_after_teardown(t)
	Person.frame_no = -1


static func _world() -> Dictionary:
	City.use(&"aldermere")
	var env := EnvironmentField.new()
	var town := Town.new()
	town.build(env)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = City.current().map()
	var node := Node2D.new()
	var crowd := Crowd.new().setup(field, env, town, grid, node, 3)
	crowd.spawn()
	var d := MissionDirector.new()
	d.setup(null, crowd, town, null)
	return {"env": env, "town": town, "crowd": crowd, "node": node, "d": d, "held": [0] as Array[int], "mine": []}


static func _rings(s: Dictionary, spots: Array[Vector2]) -> QuietRings:
	var q := QuietRings.new()
	q.held_by = func() -> Array[int]: return s.held
	q.is_mine = func(p: Person) -> bool: return (s.mine as Array).has(p)
	q.setup(s.d, spots)
	return q


## A spot on the ground a standing soldier is on (so the ring has a man to move), or Vector2.INF.
static func _soldier_spot(crowd: Crowd) -> Vector2:
	for v: Variant in crowd.soldiers:
		if MissionDirector._alive(v) and not (v as Person).inside:
			return (v as Person).ground_pos
	return Vector2.INF


static func _step(s: Dictionary, q: QuietRings) -> void:
	_frame += 1
	Person.frame_no = _frame
	(s.crowd as Crowd).advance(DT)
	(s.crowd as Crowd).step_people(DT)
	q.step(DT)


static func _keepout(t) -> void:
	var out := QuietRings.keepout_of([Vector2(1, 2), Vector2(-3, 4)] as Array[Vector2])
	t.check(out.size() == 2 and out[0] == Vector3(1, 2, QuietRings.QUIET_R + QuietRings.QUIET_MARGIN), "keepout_of: each spot's ring with its margin (%s)" % [out])


static func _setup_and_release(t) -> void:
	var s := _world()
	var crowd: Crowd = s.crowd
	var at := _soldier_spot(crowd)
	t.check(at != Vector2.INF, "the town has a soldier on the ground to ring")
	var q := _rings(s, [at] as Array[Vector2])
	var spot := q.spot(0)
	var held_n := 0
	var inside := 0
	for v: Variant in crowd.soldiers:
		if MissionDirector._alive(v) and not (v as Person).inside:
			var p := v as Person
			held_n += 1 if q.busy(p) and p.post_held else 0
			inside += 1 if p.ground_pos.distance_to(spot) < QuietRings.QUIET_R else 0
	t.check(held_n >= 1, "setup holds the soldiers it moved (%d)" % held_n)
	t.check(inside == 0, "no soldier is left inside the ring after setup (%d)" % inside)
	t.check(q.keepout().size() == 1 and q.keepout()[0].z == QuietRings.QUIET_R + QuietRings.QUIET_MARGIN, "keepout() reads the spots as set")
	# A walker who strolls into the held ring is turned away (given a goal outside it).
	var w: Person = null
	for v: Variant in crowd.citizens:
		if MissionDirector._alive(v) and not (v as Person).inside and (v as Person).mind == Person.Mind.CALM and not (v as Person).has_goal():
			w = v
			break
	t.check(w != null, "a calm citizen to walk in")
	if w != null:
		w.ground_pos = spot + Vector2(1.0, 0.0)
		q.step(1.0)
		t.check(w.has_goal(), "a calm walker inside a held ring is given a goal out of it")
	# The spot stops being held: the men are given back.
	s.held = [] as Array[int]
	q.step(DT)
	var still := 0
	for v: Variant in crowd.soldiers:
		if MissionDirector._alive(v):
			still += 1 if q.busy(v) or (v as Person).post_held else 0
	t.check(still == 0, "a released spot gives its men back (%d still held)" % still)
	q.teardown()
	_free(s)


static func _mine_and_teardown(t) -> void:
	var s := _world()
	var crowd: Crowd = s.crowd
	var at := _soldier_spot(crowd)
	var mine: Person = null
	for v: Variant in crowd.citizens:
		if MissionDirector._alive(v) and not (v as Person).inside and (v as Person).mind == Person.Mind.CALM and not (v as Person).has_goal():
			mine = v
			break
	(s.mine as Array).append(mine)
	var q := _rings(s, [at] as Array[Vector2])
	mine.ground_pos = q.spot(0) + Vector2(1.0, 0.0)
	q.step(1.0)
	t.check(not mine.has_goal(), "an is_mine walker in the ring is never turned away")
	# Teardown gives the rest back.
	var held_before := 0
	for v: Variant in crowd.soldiers:
		held_before += 1 if q.busy(v) else 0
	q.teardown()
	var after := 0
	for v: Variant in crowd.soldiers:
		after += 1 if q.busy(v) or (MissionDirector._alive(v) and (v as Person).post_held) else 0
	t.check(held_before >= 0 and after == 0, "teardown lets every man go (%d held before, %d after)" % [held_before, after])
	_free(s)


## move_spot: the ring is read from the new place from then on, and the old place is quiet no more.
static func _move_spot(t) -> void:
	var s := _world()
	var crowd: Crowd = s.crowd
	var at := _soldier_spot(crowd)
	var q := _rings(s, [at] as Array[Vector2])
	var old := q.spot(0)
	var target := old + Vector2(12.0, 0.0)
	var grid: WalkGrid = crowd._grid
	var moved_to := (s.d as MissionDirector)._walkable(target)
	q.move_spot(0, target)
	t.check(q.spot(0) == moved_to and q.keepout()[0].x == moved_to.x and q.keepout()[0].y == moved_to.y, "move_spot moves the spot and its keepout")
	q.move_spot(5, target)
	t.check(q.spot(0) == moved_to, "move_spot on a spot that is not there changes nothing")
	var folk: Array[Person] = []
	for v: Variant in crowd.citizens:
		if MissionDirector._alive(v) and not (v as Person).inside and (v as Person).mind == Person.Mind.CALM and not (v as Person).has_goal():
			folk.append(v)
			if folk.size() == 2:
				break
	t.check(folk.size() == 2, "two calm citizens for the move")
	if folk.size() == 2:
		folk[0].ground_pos = q.spot(0) + Vector2(1.0, 0.0)
		folk[1].ground_pos = old + Vector2(0.5, 0.0)
		var far := folk[1].ground_pos.distance_to(q.spot(0)) > QuietRings.QUIET_R + QuietRings.QUIET_MARGIN + 1.0 and grid != null
		q.step(1.0)
		t.check(folk[0].has_goal(), "a walker in the moved ring is turned away")
		t.check(not far or not folk[1].has_goal(), "a walker at the old place is left alone")
	q.teardown()
	_free(s)


static func _free(s: Dictionary) -> void:
	(s.node as Node2D).free()


## move_spot first gives back every man held for that spot (post restored, post_held off).
static func _move_gives_back(t) -> void:
	var s := _world()
	var crowd: Crowd = s.crowd
	var at := _soldier_spot(crowd)
	var q := _rings(s, [at] as Array[Vector2])
	var held: Array[Person] = []
	for v: Variant in crowd.soldiers:
		if MissionDirector._alive(v) and q.busy(v):
			held.append(v)
	t.check(not held.is_empty(), "the ring holds some men before the move (%d)" % held.size())
	q.move_spot(0, q.spot(0) + Vector2(12.0, 0.0))
	var still := 0
	for p in held:
		still += 1 if q.busy(p) or p.post_held else 0
	t.check(still == 0, "move_spot gives back every man held for the old place (%d still held)" % still)
	q.teardown()
	_free(s)


## After teardown the rings let go of the director and the callables, and step() does nothing.
static func _after_teardown(t) -> void:
	var s := _world()
	var at := _soldier_spot(s.crowd)
	var q := _rings(s, [at] as Array[Vector2])
	q.teardown()
	t.check(q._d == null and not q.held_by.is_valid() and not q.is_mine.is_valid() and q._spots.is_empty(), "teardown breaks the cycle and clears the spots")
	q.step(1.0)
	t.check(q.keepout().is_empty() and not q.busy(null), "step() after teardown is a no-op")
	var plain := QuietRings.new()
	t.check(not plain.gate_checkers, "gate_checkers is off by default")
	_free(s)
