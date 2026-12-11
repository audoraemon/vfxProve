extends RefCounted
## The Cube's Tier 1 chamber as data (Cube Awaken Task 2): CubeChamber's numbers and CubeMaze's layout, deterministic and pinned.

const PINNED := 2918321265


static func run(t) -> void:
	var c := CubeChamber.for_id("cube_t1")
	var m := CubeMaze.of(c)
	t.check(CubeChamber.for_id("nope") == null, "an unknown chamber is null")
	t.check(c.map.size == Vector2(64, 64) and c.map.size.x >= 60.0, "not smaller than Aldermere's 60x60 (§4)")
	t.check(m.entrance_spawns().size() == 2 and m.slots().size() == 4 and m.believer_gates().size() == 2 and m.seats().size() == 8, "Tier 1 parts")
	t.check(c.stones == 3 and c.reserve == 12 and c.dawn == 360.0 and c.full_seconds == 210.0, "Tier 1 numbers")
	t.check(c.parties.map(func(p): return p.soldiers) == [3, 4, 4, 5] and c.party_at(4) == c.party_at(0), "schedule and repeat (§6.2)")
	t.near(c.per_chanter() * 8.0 * 210.0, 100.0, 0.001, "8 chanters ripen in 210 s")
	t.check(m.signature() == CubeMaze.of(c).signature() and m.signature() == PINNED, "the layout is deterministic and pinned (got %d)" % m.signature())
	t.check(CubeMaze.first_valid_seed(c) == c.maze_seed and m.ok, "maze_seed is the first seed from 20261211 that passes")
	t.check(m.entrance_spawns()[0].x < 0.0 and m.entrance_spawns()[1].x > 0.0, "entrance 0 is west, 1 is east (R12)")
	t.check(m.slots().map(func(s): return s.kind) == ["shortcut", "shortcut", "shortcut", "route"], "slots 0-2 shortcuts, 3 the route (R12)")
	t.check(m.reaches_with([]), "all gates down reaches")
	t.check(range(4).all(func(i): return m.reaches_with([i])), "every single gate is legal alone")
	t.check(m.legal_sets(3).size() < _all_subsets(4, 3), "at least one 3-stone set is refused (the rule matters)")
	var cut := 0
	for set: Array in m.legal_sets(3):
		if m.gate_steps_with(set).has(-1) or m.steps_with(set).has(-1):
			cut += 1
	t.check(cut == 0 and m.gate_steps_with([]).size() == 2, "every legal set of up to 3 leaves the court reachable from both entrances and both Believer Gates (%d cut off)" % cut)
	t.check(_best_gain(m) >= 1.5, "the best legal 3-stone set lengthens each entrance's route to >= 1.5x the open one (got %f)" % _best_gain(m))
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


static func _best_gain(m: CubeMaze) -> float:
	var open := m.steps_with([])
	var best := 0.0
	for set: Array in m.legal_sets(3):
		var s := m.steps_with(set)
		best = maxf(best, minf(float(s[0]) / float(open[0]), float(s[1]) / float(open[1])))
	return best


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
