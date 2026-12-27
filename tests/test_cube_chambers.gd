extends RefCounted
## The three higher chambers as data (Cube higher Awakens Task 2): CubeChamber's rows and waves, CubeMaze's layout for them (every road can be
## long, no legal set makes all of them long at once), their seats and their pocket cities. The Sapling's own numbers stay in test_cube_maze.

const CityTest := preload("res://tests/test_cube_city.gd")
const Rig := preload("res://tests/cube_rig.gd")
const NEW := ["cube_t2", "cube_t3", "cube_t4"]
## signature() of each new chamber's layout: pins it.
const PINNED := {"cube_t2": 623865408, "cube_t3": 3674500484, "cube_t4": 1588457680}
const W := 0
const E := 1
const N := 2
const S := 3
## The waves as the plan writes them: the entrance of each group, in order; then the group with the bearer and the one with the breaker (-1: none).
const WAVES := {
	"cube_t2": [[[W, W, N], 1, -1], [[E, N, E, N], 1, -1], [[N, W, E, W], 1, -1], [[W, E, N, W, E], 1, -1]],
	"cube_t3": [[[W, N, W, N], 1, 2], [[E, W, E, N], 1, 2], [[N, E, W, N, E], 1, 3], [[W, E, N, W, N], 1, 2]],
	"cube_t4": [[[W, S, N, W], 1, 2], [[E, N, S, E, N], 1, 2], [[S, W, E, S, W], 1, 2], [[N, S, W, E, N, S], 1, 2]],
}


static func run(t) -> void:
	_rows(t)
	_waves(t)
	_layout(t)
	_seats(t)
	_pocket(t)
	_build_time(t)
	_bench(t)


static func _rows(t) -> void:
	var names := ["level", "tier", "stage", "cells", "pitch", "map", "shortcuts", "route_slots", "stones", "seats", "reserve", "stone_south",
		"full_seconds", "dawn", "switch_cost", "rules", "every_road_long", "wait_at_seals", "seal_life"]
	var small := Rect2(-32, -32, 64, 64)
	var big := Rect2(-37, -37, 74, 74)
	var want := {
		"cube_t2": [20, 2, "Young Tree", 12, 4.5, small, 5, 3, 4, 10, 20, 3.4, 255.0, 390.0, 4, [&"bearer"], false, true, 60.0],
		"cube_t3": [30, 3, "Elder Tree", 14, 4.5, big, 6, 3, 5, 12, 24, 3.6, 270.0, 420.0, 5, [&"bearer", &"breaker"], false, true, 60.0],
		"cube_t4": [40, 4, "Ancient Tree", 14, 4.5, big, 5, 4, 5, 12, 28, 3.6, 285.0, 450.0, 6, [&"bearer", &"breaker", &"gaze"], false, true, 60.0],
	}
	var doors := [{"side": &"west", "at": 2}, {"side": &"east", "at": 9}, {"side": &"north", "at": 9}]
	var big_doors := [{"side": &"west", "at": 2}, {"side": &"east", "at": 11}, {"side": &"north", "at": 11}]
	var want_doors := {"cube_t2": doors, "cube_t3": big_doors, "cube_t4": big_doors + [{"side": &"south", "at": 2}]}
	t.check(CubeChamber.IDS == ["cube_t1", "cube_t2", "cube_t3", "cube_t4"], "the four ids (%s)" % [CubeChamber.IDS])
	for id: String in NEW:
		var c := CubeChamber.for_id(id)
		if c == null:
			t.check(false, "%s has a row" % id)
			continue
		t.check(c.id == id, "%s knows its id" % id)
		for i in names.size():
			t.check(c.get(names[i]) == want[id][i], "%s %s is %s (got %s)" % [id, names[i], want[id][i], c.get(names[i])])
		t.check(c.entrances == want_doors[id], "%s doors (%s)" % [id, c.entrances])
		t.check(c.shortcuts + c.route_slots <= 9, "%s: keys 1 to 9 are enough" % id)
	t.check(CubeChamber.for_id("x") == null, "an unknown chamber is null")
	var one := CubeChamber.for_id("cube_t1")
	t.check(one.every_road_long and one.rules.is_empty() and not one.wait_at_seals and one.seal_life == 0.0 and one.tier == 1 and one.stone_south == 3.4,
		"the Sapling keeps its own rules")


static func _waves(t) -> void:
	for id: String in NEW:
		var c := CubeChamber.for_id(id)
		if c == null:
			t.check(false, "%s has a row" % id)
			continue
		var used := {}
		t.check(c.parties.size() == 4 and c.party_at(4) == c.party_at(0), "%s: four waves, repeating" % id)
		for n in 4:
			var groups := c.groups_at(n)
			var row: Array = WAVES[id][n]
			t.check(groups.map(func(g: Dictionary) -> int: return g.entrance) == row[0], "%s wave %d comes by %s" % [id, n + 1, row[0]])
			t.check(range(groups.size()).all(func(i: int) -> bool: return groups[i].soldiers == 3 and groups[i].after == 14.0 * i),
				"%s wave %d: three soldiers a group, 14 s apart" % [id, n + 1])
			for key: Array in [["bearer", row[1]], ["breaker", row[2]]]:
				var with: Array = range(groups.size()).filter(func(i: int) -> bool: return groups[i][key[0]] == true)
				t.check(with == ([] if int(key[1]) < 0 else [key[1]]), "%s wave %d: the %s is in group %d (%s)" % [id, n + 1, key[0], key[1], with])
			t.check(groups.all(func(g: Dictionary) -> bool: return typeof(g.bearer) == TYPE_BOOL and typeof(g.breaker) == TYPE_BOOL), "bools")
			var here := {}
			for g in groups:
				here[g.entrance] = true
				used[g.entrance] = true
			t.check(here.size() >= 2, "%s wave %d comes by two doors at least" % [id, n + 1])
		t.check(used.size() == c.entrances.size(), "%s: every door is used" % id)
	t.check(CubeChamber.for_id("cube_t1").groups_at(0).all(func(g: Dictionary) -> bool: return not g.bearer and not g.breaker), "no bearer in the Sapling")
	t.check(CubeChamber.for_id("cube_t1").largest_wave() == 3, "the Sapling's largest wave is the fourth")
	var tie := CubeChamber.new()
	tie.parties = [{"entrance": 0, "soldiers": 3}, {"entrance": 1, "soldiers": 3}, {"entrance": 0, "soldiers": 1}]
	t.check(tie.largest_wave() == 1, "the later wave on a tie")


## The size-bounded sets of slots, each as {"set", "gains"}: "gains" is empty when the set is refused.
static func _sets(m: CubeMaze) -> Array:
	var out: Array = []
	for mask in 1 << m.slots().size():
		var set: Array[int] = []
		for i in m.slots().size():
			if mask & (1 << i):
				set.append(i)
		if set.size() > m.chamber.stones:
			continue
		var gains: Array[float] = []
		if m.reaches_with(set):
			gains = m.road_gains(set)
		out.append({"set": set, "gains": gains})
	return out


static func _layout(t) -> void:
	t.check(CubeMaze.LONG_ROAD == 1.5, "a road is long at 1.5 times")
	for id: String in NEW:
		var c := CubeChamber.for_id(id)
		if c == null:
			t.check(false, "%s has a row" % id)
			continue
		var m := CubeMaze.of(c)
		var doors := c.entrances.size()
		t.check(m.ok and m.slots().size() == c.shortcuts + c.route_slots and m.believer_gates().size() == 2 and m.seats().size() == c.seats, "%s's parts" % id)
		var places := {}
		for s: Dictionary in m.slots():
			places[s.edge] = true
		t.check(places.size() == m.slots().size(), "%s: no two gates in one place" % id)
		t.check(m.road_gains([]).size() == doors and m.road_gains([]).all(func(g: float) -> bool: return g == 1.0), "%s: open roads gain 1" % id)
		var best: Array[float] = []
		best.resize(doors)
		var refused := {}
		var all_long := 0
		var legal := _sets(m)
		for entry: Dictionary in legal:
			var gains: Array = entry.gains
			if gains.is_empty():
				for i: int in entry.set:
					refused[i] = true
				continue
			if gains.min() >= 1.5:
				all_long += 1
			for k in doors:
				best[k] = maxf(best[k], gains[k])
		for k in doors:
			t.check(best[k] >= 1.5, "%s: the %s road can be made long (%.2f)" % [id, m.entrance_name(k), best[k]])
		t.check(all_long == 0, "%s: no legal set lengthens every road at once (%d do)" % [id, all_long])
		var idle: Array = []
		for i in m.slots().size():
			if refused.has(i):
				continue
			var wanted := legal.any(func(entry: Dictionary) -> bool:
				return entry.set.has(i) and range(doors).any(func(k: int) -> bool: return not entry.gains.is_empty() and entry.gains[k] == best[k]))
			if not wanted:
				idle.append(i + 1)
		t.check(idle.is_empty(), "%s: no gate is for show %s" % [id, idle])
		t.check(CubeMaze.first_valid_seed(c) == c.maze_seed, "%s: maze_seed is the first that passes" % id)
		t.check(m.signature() == PINNED[id], "%s's layout is pinned (got %d)" % [id, m.signature()])
		print("cube layout %s: seed=%d signature=%d best=%s" % [id, c.maze_seed, m.signature(), best])


static func _seats(t) -> void:
	t.check(CubeMaze.of(CubeChamber.new()).seats()[0].is_equal_approx(Vector2.from_angle(deg_to_rad(22.5)) * 2.6), "the Sapling's first seat is at 22.5 degrees")
	for id: String in NEW:
		var c := CubeChamber.for_id(id)
		if c == null:
			t.check(false, "%s has a row" % id)
			continue
		var m := CubeMaze.of(c)
		var seats := m.seats()
		t.check(m.stone_at() == Vector2(0.0, c.stone_south) and m.court().has_point(m.stone_at()), "%s: the stone is south of the tree" % id)
		t.check(seats.all(func(s: Vector2) -> bool: return is_equal_approx(s.distance_to(m.tree_at()), 2.6) and m.court().has_point(s)), "%s: seats on the ring" % id)
		t.check(seats.all(func(s: Vector2) -> bool: return s.distance_to(m.stone_at()) >= 1.2), "%s: the stone is off the ring" % id)
		t.check(range(seats.size()).all(func(k: int) -> bool: return seats[k].distance_to(seats[(k + 1) % seats.size()]) >= 1.3), "%s: seats 1.3 apart" % id)


static func _pocket(t) -> void:
	for id: String in NEW:
		t.check(City.has(StringName(id)) and not City.ids().has(StringName(id)), "%s is a pocket, not a town" % id)
	if not City.has(&"cube_t4"):
		return
	t.check((City.by_id(&"cube_t4") as CubeCity).chamber.id == "cube_t4", "by_id builds the Ancient Tree's ground")
	for id: String in NEW:
		City.use(StringName(id))
		var s: Dictionary = CityTest._world()
		var grid: WalkGrid = s.grid
		var maze := (City.current() as CubeCity).maze
		t.check(grid.pockets.is_empty(), "%s: one region: %s" % [id, grid.pockets])
		t.check(maze.entrance_spawns().all(func(p: Vector2) -> bool: return grid.walkable(p) and grid.reaches(p, maze.tree_at())), "%s: the tree is open from every door" % id)
		t.check(maze.seats().all(func(p: Vector2) -> bool: return grid.walkable(p)), "%s: the seats are open ground" % id)
		# 14 x 14: the stone at 3.6 stands in a cell the court's south wall closes (at 3.5 or less, a seat of twelve would be within 1.2 of it),
		# so its visitor is sent to the nearest open one, well inside CubeParty.BESIDE.
		var beside := grid.nearest_walkable(maze.stone_at())
		t.check(beside.distance_to(maze.stone_at()) <= 0.5 and grid.reaches(maze.entrance_spawns()[0], beside), "%s: open ground beside the stone (%s)" % [id, beside])
		CityTest._done(s)
		City.use(&"aldermere")


static func _build_time(t) -> void:
	for id: String in CubeChamber.IDS:
		var c := CubeChamber.for_id(id)
		if c == null:
			t.check(false, "%s has a row" % id)
			continue
		CubeMaze._cache.erase(id)
		var from := Time.get_ticks_usec()
		CubeMaze.of(c)
		var ms := (Time.get_ticks_usec() - from) / 1000.0
		print("cube layout %s: built in %.1f ms" % [id, ms])
		t.check(ms <= 1000.0, "%s builds within a second (%.0f ms)" % [id, ms])


## `--bench` in a chamber with rules times its largest wave, every group in the maze at once: the peak the frame rate is judged on.
static func _bench(t) -> void:
	var c := CubeChamber.for_id("cube_t4")
	var men := 0
	for g in c.groups_at(c.largest_wave()):
		men += int(g.soldiers) + 1
	t.check(c.largest_wave() == 3 and men == 24, "the Ancient Tree's largest wave is the fourth, 24 people (wave %d, %d)" % [c.largest_wave() + 1, men])
	var s := Rig.world("cube_t4")
	var d: CubeDirector = s.d
	d.bench()
	t.check(d.phase == CubeDirector.Phase.FIGHT and d.parties_sent == 4, "bench begins with the largest wave (%d sent)" % d.parties_sent)
	Rig.step(s, 4.0)
	t.check(d.parties().size() == 6 and d.marchers().size() == 24,
		"every group of it is in within 4 s (%d groups, %d people)" % [d.parties().size(), d.marchers().size()])
	Rig.done(s)
