extends RefCounted
## The Cube's Tier 1 chamber as data (Cube Awaken Task 2): CubeChamber's numbers and CubeMaze's layout, deterministic and pinned.

const PINNED := 3118852982


static func run(t) -> void:
	var c := CubeChamber.for_id("cube_t1")
	var m := CubeMaze.of(c)
	t.check(CubeChamber.for_id("nope") == null, "an unknown chamber is null")
	t.check(c.map.size == Vector2(64, 64) and c.map.size.x >= 60.0, "not smaller than Aldermere's 60x60 (§4)")
	t.check(m.entrance_spawns().size() == 2 and m.slots().size() == 7 and m.believer_gates().size() == 2 and m.seats().size() == 8, "Tier 1 parts")
	t.check(c.stones == 4 and c.reserve == 16 and c.dawn == 360.0 and c.full_seconds == 240.0, "Tier 1 numbers")
	t.check(c.parties.map(func(p): return p.soldiers) == [3, 3, 3, 4] and c.party_at(4) == c.party_at(0), "schedule and repeat (§6.2)")
	t.check(range(4).all(func(n): return c.groups_at(n).size() == [3, 3, 3, 4][n] and c.groups_at(n)[0].after == 0.0 and c.groups_at(n)[1].after < c.groups_at(n)[2].after), "waves of three groups, the fourth of four, one behind the other (first review)")
	t.check(range(4).map(func(n): return c.groups_at(n).map(func(g): return g.entrance)) == [[0, 0, 0], [1, 1, 1], [0, 1, 0], [1, 0, 1, 0]], "west, east, then both sides at once")
	t.near(c.per_chanter() * 8.0 * 240.0, 100.0, 0.001, "8 chanters ripen in 240 s")
	t.check(m.signature() == CubeMaze.of(c).signature() and m.signature() == PINNED, "the layout is deterministic and pinned (got %d)" % m.signature())
	t.check(CubeMaze.first_valid_seed(c) == c.maze_seed and m.ok, "maze_seed is the first seed from 20261211 that passes")
	t.check(m.entrance_spawns()[0].x < 0.0 and m.entrance_spawns()[1].x > 0.0, "entrance 0 is west, 1 is east (R12)")
	t.check(m.slots().map(func(s): return s.kind) == ["shortcut", "shortcut", "shortcut", "route", "shortcut", "shortcut", "route"], "slots 1-3, 5, 6 shortcuts, 4 the west road, 7 the east road (R12, first review)")
	t.check(m.reaches_with([]), "all gates down reaches")
	t.check(range(7).all(func(i): return m.reaches_with([i])), "every single gate is legal alone")
	t.check(m.legal_sets(4).size() < _all_subsets(7, 4), "at least one 4-stone set is refused (the rule matters)")
	var cut := 0
	for set: Array in m.legal_sets(4):
		if m.gate_steps_with(set).has(-1) or m.steps_with(set).has(-1):
			cut += 1
	t.check(cut == 0 and m.gate_steps_with([]).size() == 2, "every legal set of up to 4 leaves the court reachable from both entrances and both Believer Gates (%d cut off)" % cut)
	t.check(_best_gain(m) >= 2.0, "for each entrance a legal 4-stone set makes its road at least twice as long (got %f)" % _best_gain(m))
	for i in 7:
		t.check(_useful(m, i), "gate %d lengthens a road in some legal set (none is for show)" % (i + 1))
	t.check(m.believer_gates().all(func(g): return m.steps_from(g) < _min_entrance(m)), "Believer Gates closer than any entrance (§4)")
	t.check(m.seats().all(func(s): return m.court().has_point(s)) and m.court().has_point(m.stone_at()), "seats and stone in the clearing")
	t.check(m.seats().all(func(s): return s.distance_to(m.stone_at()) >= 1.2), "the stone is not on the ring")
	t.check(m.seats().all(func(s): return is_equal_approx(s.distance_to(m.tree_at()), 2.6)), "seats on a ring of 2.6 round the tree")
	_walls_aligned(t, m)


static func _all_subsets(n: int, max_size: int) -> int:
	var count := 0
	for mask in 1 << n:
		var k := 0
		for i in n:
			if mask & (1 << i):
				k += 1
		if k <= max_size:
			count += 1
	return count


static func _min_entrance(m: CubeMaze) -> int:
	return mini(m.steps_with([])[0], m.steps_with([])[1])


## The worse entrance's best gain: how many times longer its road can be made (each wave comes by one entrance).
static func _best_gain(m: CubeMaze) -> float:
	var open := m.steps_with([])
	var best := [0.0, 0.0]
	for set: Array in m.legal_sets(4):
		var s := m.steps_with(set)
		for k in 2:
			best[k] = maxf(best[k], float(s[k]) / float(open[k]))
	return minf(best[0], best[1])


## Whether raising gate `i` on top of some legal set makes a road longer.
static func _useful(m: CubeMaze, i: int) -> bool:
	for set: Array in m.legal_sets(3):
		if set.has(i):
			continue
		var more := set.duplicate()
		more.append(i)
		if not m.reaches_with(more):
			continue
		var a := m.steps_with(set)
		var b := m.steps_with(more)
		if b[0] > a[0] or b[1] > a[1]:
			return true
	return false


## R17: every wall edge lies on a 0.5 line, so WalkGrid's grown blockers leave the corridors 3.0 wide.
static func _walls_aligned(t, m: CubeMaze) -> void:
	var bad := 0
	for r in m.walls():
		for v: float in [r.position.x, r.position.y, r.end.x, r.end.y]:
			if not is_zero_approx(fposmod(v, 0.5)) and not is_equal_approx(fposmod(v, 0.5), 0.5):
				bad += 1
	t.check(bad == 0 and not m.walls().is_empty(), "wall edges sit on 0.5 lines (%d off)" % bad)
	for s in m.slots():
		t.check(m.walls().all(func(r: Rect2): return not r.intersects(s.rect.grow(-0.01))), "a gate slot is open while down")
