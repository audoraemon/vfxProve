extends RefCounted
## The Stone-breaker (Cube higher Awakens §3.2, Task 6): the first raised gate on the all-gates-down road, 10 s of hammering, a stop starts
## the count again, a broken gate's stone comes back in the next Plan, and the Plan marks the gate he will reach first.

const Rig := preload("res://tests/cube_rig.gd")
const FreedLog := preload("res://tests/freed_log.gd")


static func run(t) -> void:
	_first_gate(t)
	_every_door(t)
	_latched(t)
	_breaks(t)
	_restarts(t)
	_killed_mid_count(t)
	_stone_back_once(t)
	_plan_mark(t)
	_bound_still(t)
	_no_gate(t)
	City.use(&"aldermere")


## The slots on the road from `from` to the court with every gate down, in the order a man meets them.
static func _road(d: CubeDirector, from: Vector2) -> Array[int]:
	var up: Array[bool] = []
	up.resize(d.maze.slots().size())
	up.fill(true)
	var out: Array[int] = []
	while true:
		var i := int(CubeBreaker.first_gate(d.maze, from, up).gate)
		if i < 0:
			return out
		out.append(i)
		up[i] = false
	return out


## A cell deeper in the maze whose road holds two gates, both raisable, the farther one entrance 0's: {"at", "gates": nearer first}.
static func _two(d: CubeDirector) -> Dictionary:
	var best := {}
	for x in d.chamber.cells:
		for y in d.chamber.cells:
			var at := d.maze._cell_centre(Vector2i(x, y))
			var road := _road(d, at)
			if road.size() >= 2 and road[1] == _road(d, d.maze.entrance_spawns()[0])[0] and d.maze.reaches_with(road.slice(0, 2)) and (best.is_empty() or d.maze.steps_from(at) > d.maze.steps_from(best.at)):
				best = {"at": at, "gates": road.slice(0, 2)}
	return best


## The gate on a door's road, and two gates deeper in that are not that door's.
static func _probe() -> Dictionary:
	var s := Rig.world("cube_t3")
	var d: CubeDirector = s.d
	var out := _two(d)
	var spawns := d.maze.entrance_spawns()
	for k in spawns.size():
		var road := _road(d, spawns[k])
		if not out.gates.has(road[0]):
			out.merge({"door": k, "gate": road[0]})
			break
	Rig.done(s)
	return out


## A night with `gates` raised and a wave of one group, the breaker its own, by `door`; the Fight begun.
static func _night(door: int, gates: Array, id := "cube_t3") -> Dictionary:
	var s := Rig.world(id)
	var d: CubeDirector = s.d
	for i: int in gates:
		d.toggle_gate(i)
	Rig.wave(s, [{"entrance": door, "soldiers": 3, "breaker": true}])
	d.lone = true
	d.begin()
	return s


static func _rule(s: Dictionary) -> CubeBreaker:
	return (s.d as CubeDirector).rule(&"breaker") as CubeBreaker


## The wave's breaker, or null.
static func _breaker(s: Dictionary) -> Person:
	var r := _rule(s)
	for id: int in r._men:
		return r._man(id)
	return null


## Runs until he hammers; the seconds it took, or -1.
static func _until_blow(s: Dictionary) -> float:
	var r := _rule(s)
	return Rig.until(s, 90.0, func() -> bool: return r.breaks_in() >= 0.0)


static func _first_gate(t) -> void:
	var s := Rig.world("cube_t3")
	var d: CubeDirector = s.d
	var spawns := d.maze.entrance_spawns()
	var down: Array[bool] = d.raised.duplicate()
	t.check(range(spawns.size()).all(func(k: int) -> bool: return int(CubeBreaker.first_gate(d.maze, spawns[k], down).gate) == -1),
		"no gate raised: none from any entrance")
	for k in spawns.size():
		var road := _road(d, spawns[k])
		var up := down.duplicate()
		up[road[0]] = true
		var one := CubeBreaker.first_gate(d.maze, spawns[k], up)
		t.check(int(one.gate) == road[0], "entrance %d: the gate on its road (%d of %s)" % [k, one.gate, road])
		var slot: Dictionary = d.maze.slots()[road[0]]
		var stand: Vector2 = one.stand
		var near := d.maze._cell_at(stand)
		var edge: Vector3i = slot.edge
		var cells: Array[Vector2i] = [Vector2i(edge.x, edge.y), Vector2i(edge.x, edge.y) + (Vector2i(1, 0) if edge.z == 0 else Vector2i(0, 1))]
		t.check(stand.distance_to(slot.at) <= d.chamber.pitch and cells.has(near), "he stands within a cell of it (%.2f)" % stand.distance_to(slot.at))
		var parent: Dictionary = d.maze._bfs_full(d.maze._court_cells(), {}).parent
		t.check(parent.get(near) == (cells[0] if near == cells[1] else cells[1]), "on the entrance's side")
		d.toggle_gate(road[0])
		t.check(d.raised[road[0]] and d.snap(stand).distance_to(stand) < 0.5, "his place can be stood on with the gate up")
		d.toggle_gate(road[0])
		var other := down.duplicate()
		for i in other.size():
			other[i] = not road.has(i)
		t.check(int(CubeBreaker.first_gate(d.maze, spawns[k], other).gate) == -1, "gates off his road are not his")
	var two := _two(d)
	t.check(not two.is_empty(), "some road deeper in holds two gates")
	var up := down.duplicate()
	up[two.gates[0]] = true
	up[two.gates[1]] = true
	t.check(int(CubeBreaker.first_gate(d.maze, two.at, up).gate) == two.gates[0], "two on the road: the nearer")
	up[two.gates[0]] = false
	t.check(int(CubeBreaker.first_gate(d.maze, two.at, up).gate) == two.gates[1], "that one down: the other")
	Rig.done(s)


## Whether a drawn route passes through slot `i`.
static func _through(d: CubeDirector, route: PackedVector2Array, i: int) -> bool:
	var rect: Rect2 = d.maze.slots()[i].rect
	for n in route.size() - 1:
		for f in 9:
			if rect.has_point(route[n].lerp(route[n + 1], f / 8.0)):
				return true
	return false


## From every door of the two chambers that send him, with the gate on his road up among as many others as the stones allow: he walks in from
## the spawn and that gate, the one the Plan marked, is the first to fall.
static func _every_door(t) -> void:
	for id: String in ["cube_t3", "cube_t4"]:
		var probe := Rig.world(id)
		var doors := (probe.d as CubeDirector).maze.entrance_spawns().size()
		Rig.done(probe)
		for k in doors:
			var s := Rig.world(id)
			var d: CubeDirector = s.d
			var i: int = _road(d, d.maze.entrance_spawns()[k])[0]
			d.toggle_gate(i)
			for j in d.maze.slots().size():
				if j != i and d.stones_free() > 0 and d.maze.reaches_with(d._raised_set() + [j]):
					d.toggle_gate(j)
			var up := d._raised_set()
			Rig.wave(s, [{"entrance": k, "soldiers": 3, "breaker": true}])
			d.lone = true
			var marks := d.tags().filter(func(g: MapTag) -> bool: return g.label.ends_with(CubeBreaker.NOTE))
			t.check(marks.size() == 1 and (marks[0] as MapTag).at == d.maze.slots()[i].at, "%s door %d: gate %d is marked" % [id, k, i + 1])
			d.begin()
			var before := d.route(k).duplicate()
			var took := Rig.until(s, 150.0, func() -> bool: return d._raised_set().size() < up.size())
			t.check(took >= 0.0 and not d.raised[i], "%s door %d: the marked gate falls (%.1f s, up %s, now %s)" % [id, k, took, up, d._raised_set()])
			t.check(not _through(d, before, i) and _through(d, d.route(k), i), "%s door %d: the drawn road goes through it in the same step" % [id, k])
			Rig.done(s)


## The marked gate is his, wherever his feet take him: moved where another raised gate stands nearer on the road, he still makes for the marked
## one. When it comes down some other way, he looks again from where he stands.
static func _latched(t) -> void:
	var probe := _probe()
	var near: int = probe.gates[0]
	var mine: int = probe.gates[1]
	var s := _night(0, [mine, near])
	var d: CubeDirector = s.d
	var r := _rule(s)
	Rig.step(s, 3.0)
	var p := _breaker(s)
	p.ground_pos = d.snap(probe.at)
	p.anchor = Vector2.INF
	t.check(int(CubeBreaker.first_gate(d.maze, p.ground_pos, d.raised).gate) == near, "from here the other gate is nearer")
	var stand: Vector2 = CubeBreaker.first_gate(d.maze, d.maze.entrance_spawns()[0], d.raised).stand
	t.check(r.order(p, d.party(), true) and p.anchor.is_equal_approx(d.snap(stand)), "he is still sent to the marked gate (%s, %s)" % [p.anchor, stand])
	d.raised[mine] = false
	d._stamp(mine, false)
	d._after_gate(mine)
	stand = CubeBreaker.first_gate(d.maze, p.ground_pos, d.raised).stand
	t.check(r.order(p, d.party(), true) and p.anchor.is_equal_approx(d.snap(stand)), "it is down by another hand: he looks again from where he stands")
	Rig.done(s)


static func _breaks(t) -> void:
	var probe := _probe()
	var gates: Array = probe.gates
	var s := _night(probe.door, gates)
	var d: CubeDirector = s.d
	var r := _rule(s)
	var banners: Array[String] = s.banners
	t.check(banners.has(CubeBreaker.WORDS), "his coming is said")
	Rig.step(s, 3.0)
	var p := _breaker(s)
	p.ground_pos = d.snap(probe.at)
	p.anchor = Vector2.INF
	var blow := _until_blow(s)
	t.check(blow >= 0.0, "he reaches the gate and strikes")
	if blow < 0.0:
		Rig.done(s)
		return
	var i: int = gates[0]
	var stand := d.snap(CubeBreaker.first_gate(d.maze, p.ground_pos, d.raised).stand)
	t.check(p.ground_pos.distance_to(stand) <= CubeBreaker.REACH and p.mind == Person.Mind.POST, "at his post")
	Rig.step(s, 2.0)
	var tags := d.tags()
	var gate_tags := tags.filter(func(g: MapTag) -> bool: return g.label == CubeBreaker.TAG % 8)
	t.check(gate_tags.size() == 1 and (gate_tags[0] as MapTag).at == d.maze.slots()[i].at and (gate_tags[0] as MapTag).edge
		and (gate_tags[0] as MapTag).ring > 0.15 and (gate_tags[0] as MapTag).ring < 0.3, "the gate counts down with a filling ring")
	t.check(tags.any(func(g: MapTag) -> bool: return g.label == CubeBreaker.TAG_MAN and g.who == p and g.edge), "he is tagged")
	t.check(d.strip_rows().any(func(row: Dictionary) -> bool: return row.label == CubeBreaker.ROW), "and on the strip")
	var free := d.stones_free()
	var grid: WalkGrid = s.grid
	var version := grid.version
	var took := Rig.until(s, 12.0, func() -> bool: return not d.raised[i])
	t.check(took >= 0.0 and took + 2.0 >= 9.9 and took + 2.0 <= 10.3, "it falls 10 s after his first blow (%.2f)" % (took + 2.0))
	t.check(grid.walkable(d.maze.slots()[i].at) and grid.version != version, "the grid is open there")
	t.check(r.broken() == [i] and r.holds_stone(i) and d.stones_free() == free, "its stone is not free this wave")
	for k in d.maze.entrance_spawns().size():
		t.check(d.route(k) == grid.path(d.maze.entrance_spawns()[k], d.maze.tree_at()), "route %d is the grid's own at once" % k)
	t.check(r.breaks_in() == -1.0, "no count left")
	# He walks on to the next one and breaks it too.
	var route0 := d.route(0).duplicate()
	var next := Rig.until(s, 90.0, func() -> bool: return not d.raised[gates[1]])
	t.check(next > 9.9 and r.broken() == [i, gates[1]], "after one falls he walks on to the next (%.1f, %s)" % [next, r.broken()])
	t.check(d.route(0) != route0 and not _through(d, route0, gates[1]) and _through(d, d.route(0), gates[1]),
		"route 0 goes through the broken gate in the same step")
	Rig.done(s)


static func _restarts(t) -> void:
	var probe := _probe()
	var road: Array = [probe.gate]
	var s := _night(probe.door, road)
	var d: CubeDirector = s.d
	var r := _rule(s)
	t.check(_until_blow(s) >= 0.0, "he strikes")
	Rig.step(s, 9.0)
	t.check(r.breaks_in() > 0.0 and r.breaks_in() < 1.2 and d.raised[road[0]], "at 9 s the gate still stands (%.2f)" % r.breaks_in())
	var p := _breaker(s)
	p.stun(0.5)
	Rig.step(s, 0.1)
	t.check(r.breaks_in() == -1.0, "stopped: no count")
	t.check(_until_blow(s) >= 0.0 and r.breaks_in() > 9.8, "and it starts again from 10 (%.2f)" % r.breaks_in())
	var took := Rig.until(s, 12.0, func() -> bool: return not d.raised[road[0]])
	t.check(took >= 9.7 and took <= 10.3, "the gate falls a full count later (%.2f)" % took)
	Rig.done(s)


static func _killed_mid_count(t) -> void:
	var probe := _probe()
	var road: Array = [probe.gate]
	var s := _night(probe.door, road)
	var d: CubeDirector = s.d
	var r := _rule(s)
	t.check(_until_blow(s) >= 0.0, "he strikes")
	Rig.step(s, 5.0)
	var p := _breaker(s)
	p.die(&"smite")
	t.check(r.breaks_in() == -1.0, "dead: no count")
	(s.crowd as Crowd).soldiers.erase(p)
	(s.field as EnemyField).remove(p)
	p.free()
	var log := FreedLog.new()
	OS.add_logger(log)
	Rig.step(s, 8.0)
	OS.remove_logger(log)
	t.check(log.n == 0, "freed: no engine complaint (%d %s)" % [log.n, log.first])
	t.check(d.raised[road[0]] and r.breaks_in() == -1.0, "freed: the gate stands")
	t.check(not d.tags().any(func(g: MapTag) -> bool: return g.label == CubeBreaker.TAG_MAN or g.label.begins_with("BREAKS")), "no tag")
	t.check(d.strip_rows().all(func(row: Dictionary) -> bool: return row.label != CubeBreaker.ROW), "no row")
	Rig.done(s)


static func _stone_back_once(t) -> void:
	var probe := _probe()
	var i: int = probe.gate
	# A second gate, off his road, stays up through it all.
	var other: int = probe.gates[0]
	for last: bool in [false, true]:
		var s := _night(probe.door, [i, other])
		var d: CubeDirector = s.d
		var r := _rule(s)
		t.check(d.raised[i] and d.raised[other] and d.stones_free() == 3, "two gates up: three stones")
		t.check(_until_blow(s) >= 0.0, "he strikes")
		var most := [d.stones_free()]
		var each := func() -> void:
			if d.phase == CubeDirector.Phase.FIGHT:
				most[0] = maxi(most[0], d.stones_free())
		if last:
			# The breaker hammers after the wave has walked and before its end is judged, so a break as the wave ends is: everyone gone, the
			# gate broken, and the same step ends the wave.
			for q in d.marchers():
				q.die(&"smite")
			r._break(i)
			t.check(d.phase == CubeDirector.Phase.FIGHT and d.stones_free() == 3, "broken as the wave ends: still three stones")
		else:
			Rig.step(s, 11.0, each)
			t.check(not d.raised[i] and d.phase == CubeDirector.Phase.FIGHT and d.stones_free() == 3, "mid-wave: broken, still three stones")
			for q in d.marchers():
				q.die(&"smite")
		t.check(Rig.until(s, 20.0, func() -> bool: return d.phase == CubeDirector.Phase.PLAN) >= 0.0, "the wave ends")
		t.check(most[0] == 3, "stones never rose in the Fight (%d, last %s)" % [most[0], last])
		var up := d.raised.count(true)
		t.check(up == 1 and d.stones_free() == 4 and r.broken().is_empty(), "next Plan: 5 minus the %d still raised (%d)" % [up, d.stones_free()])
		Rig.done(s)


static func _plan_mark(t) -> void:
	var s := Rig.world("cube_t3")
	var d: CubeDirector = s.d
	var spawns := d.maze.entrance_spawns()
	var a: int = _road(d, spawns[0])[0]
	var b: int = _road(d, spawns[1])[0]
	Rig.wave(s, [{"entrance": 0, "soldiers": 3, "breaker": true}])
	d.lone = true
	var marked := func() -> Array:
		return d.tags().filter(func(g: MapTag) -> bool: return g.label.ends_with(CubeBreaker.NOTE)).map(func(g: MapTag) -> String: return g.label)
	t.check(marked.call().is_empty(), "no gate up: no mark")
	d.toggle_gate(b)
	t.check(marked.call().is_empty(), "a gate off his road: no mark")
	d.toggle_gate(a)
	t.check(marked.call() == ["%d UP%s" % [a + 1, CubeBreaker.NOTE]], "his road's gate is marked: %s" % [marked.call()])
	Rig.wave(s, [{"entrance": 1, "soldiers": 3, "breaker": true}])
	t.check(marked.call() == ["%d UP%s" % [b + 1, CubeBreaker.NOTE]], "the mark follows the next breaker's door: %s" % [marked.call()])
	d.toggle_gate(b)
	t.check(marked.call().is_empty(), "lowered, the mark goes")
	Rig.wave(s, [{"entrance": 0, "soldiers": 3}])
	t.check(marked.call().is_empty() and d.raised[a], "no breaker next: no mark")
	# The mark's gates are worked out again only when a gate or the wave changes.
	var r := _rule(s)
	Rig.wave(s, [{"entrance": 0, "soldiers": 3, "breaker": true}])
	var builds := r._mark_builds
	for i in 3:
		t.check(r._marked() == [a], "the mark's gate")
	t.check(r._mark_builds == builds + 1, "worked out once (%d)" % (r._mark_builds - builds))
	d.toggle_gate(a)
	t.check(r._marked().is_empty() and r._mark_builds == builds + 2, "and again when a gate moves")
	Rig.done(s)


## The frame a gate breaks he still holds the step line, before he is bound for the next.
static func _bound_still(t) -> void:
	var probe := _probe()
	var s := _night(probe.door, probe.gates)
	var r := _rule(s)
	Rig.until(s, 20.0, func() -> bool: return _breaker(s) != null)
	var d: CubeDirector = s.d
	var p := _breaker(s)
	p.ground_pos = d.snap(probe.at)
	p.anchor = Vector2.INF
	r._men[p.get_instance_id()].mark = -1
	Rig.step(s, 0.1)
	t.check(r.wants_step(), "bound for a gate, the step is his")
	var first := int(CubeBreaker.first_gate(d.maze, p.ground_pos, d.raised).gate)
	r._break(first)
	var next := int(CubeBreaker.first_gate(d.maze, p.ground_pos, d.raised).gate)
	t.check(next >= 0 and int(r._men[p.get_instance_id()].mark) == next and r.wants_step(), "on the frame it breaks he is bound for the next (%d, %d)" % [first, next])
	Rig.done(s)


static func _no_gate(t) -> void:
	var s := _night(0, [])
	var d: CubeDirector = s.d
	var r := _rule(s)
	Rig.step(s, 3.0)
	var p := _breaker(s)
	t.check(p != null, "the wave has a breaker")
	var party := d.party()
	var arrived := Rig.until(s, 90.0, func() -> bool:
		return not is_instance_valid(p) or p.ground_pos.distance_to(d.maze.tree_at()) <= CubeParty.RING_R + 1.0 or p.mind == Person.Mind.FIGHT)
	t.check(arrived >= 0.0 and is_instance_valid(p), "with every gate down he walks to the ring")
	t.check(r.breaks_in() == -1.0 and r.broken().is_empty() and not r.order(p, party, true), "and is a ring soldier")
	Rig.done(s)
