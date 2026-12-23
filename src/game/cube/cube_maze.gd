class_name CubeMaze
extends RefCounted
## The Cube's Tier 1 layout as data (Cube Awaken §4, §7.1): a 12 x 12 overgrown maze of 3.5-wide corridors (4.5 pitch, 1.0 walls)
## round the tree's court, two entrances in the outer wall (0 west, 1 east), seven gate slots (five shortcuts a raised gate closes and
## one on each entrance's own way), two Believer Gates near the court, a ring of eight seats and the counter-ritual stone.
## The seeded RNG runs only while the layout is built, once per chamber; reachability is judged on the maze's own cell graph.
## Every wall edge sits on a half-cell (0.5) line, so WalkGrid blockers grown 0.25 per side leave corridors 3.0 wide.

const SEARCH_TRIES := 200
const SEAT_RADIUS := 2.6
const STONE_SOUTH := 3.4
const MIN_GAIN := 1.5

static var _cache := {}

var chamber: CubeChamber
var _n := 12
var _pitch := 4.5
var _wall := 1.0
var _origin := Vector2(-27, -27)
var _entrance_w := Vector2i(0, 2)
var _entrance_e := Vector2i(11, 9)
## Interior wall present on an edge: key Vector3i(x, y, dir), dir 0 = east side of cell, 1 = south side.
var _walls := {}
var _slots: Array[Dictionary] = []
var _believer: Array[Vector2] = []
var _seats: Array[Vector2] = []
var _court := Rect2()
var ok := false


static func of(c: CubeChamber) -> CubeMaze:
	if not _cache.has(c.id):
		var built := CubeMaze.new()._build(c, c.maze_seed)
		if not built.ok:
			push_error("CubeMaze.of: the layout for '%s' (seed %d) fails its own checks" % [c.id, c.maze_seed])
		_cache[c.id] = built
	return _cache[c.id]


## The first seed from `from` upward whose layout passes the checks (how the chamber's maze_seed was pinned); -1 if none in range.
static func first_valid_seed(c: CubeChamber, from: int = 20261211) -> int:
	for s in range(from, from + SEARCH_TRIES):
		if CubeMaze.new()._build(c, s).ok:
			return s
	return -1


func walls() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var h := _wall * 0.5
	for key: Vector3i in _walls:
		if not _walls[key]:
			continue
		var o := _cell_origin(Vector2i(key.x, key.y))
		if key.z == 0:
			out.append(Rect2(o.x + _pitch - h, o.y - h, _wall, _pitch + _wall))
		else:
			out.append(Rect2(o.x - h, o.y + _pitch - h, _pitch + _wall, _wall))
	for i in _n:
		var top := _cell_origin(Vector2i(i, 0))
		var bottom := _cell_origin(Vector2i(i, _n - 1))
		out.append(Rect2(top.x - h, top.y - h, _pitch + _wall, _wall))
		out.append(Rect2(bottom.x - h, bottom.y + _pitch - h, _pitch + _wall, _wall))
		var left := _cell_origin(Vector2i(0, i))
		var right := _cell_origin(Vector2i(_n - 1, i))
		if i != _entrance_w.y:
			out.append(Rect2(left.x - h, left.y - h, _wall, _pitch + _wall))
		if i != _entrance_e.y:
			out.append(Rect2(right.x + _pitch - h, right.y - h, _wall, _pitch + _wall))
	# Lane walls close the strip between the maze and the map's edge on both sides of each entrance (snapped to the 0.5 grid).
	var spawns := entrance_spawns()
	var maze_end := _origin.x + _n * _pitch
	for which in 2:
		var sy := spawns[which].y
		var map: Rect2 = chamber.map
		var x0 := map.position.x if which == 0 else maze_end + h
		var w := (_origin.x - h) - map.position.x if which == 0 else map.end.x - x0
		for dy: float in [-8.0, 8.0]:
			out.append(Rect2(x0, snappedf(sy + dy - h, 0.5), w, _wall))
	return out


## Where marchers appear: just outside the outer wall, in line with the entrance corridor. [west, east].
func entrance_spawns() -> Array[Vector2]:
	var map: Rect2 = chamber.map
	return [Vector2(map.position.x + 1.5, _cell_centre(_entrance_w).y), Vector2(map.end.x - 1.5, _cell_centre(_entrance_e).y)]


## Indices 0-2 are the first shortcuts, 3 the west entrance's route slot, then the further shortcuts and last the east entrance's route slot.
func slots() -> Array[Dictionary]:
	return _slots


func believer_gates() -> Array[Vector2]:
	return _believer


func seats() -> Array[Vector2]:
	return _seats


func tree_at() -> Vector2:
	return Vector2.ZERO


func stone_at() -> Vector2:
	return Vector2(0.0, STONE_SOUTH)


func court() -> Rect2:
	return _court


## True when the court is reachable from every entrance and from every Believer Gate with exactly these slots raised (their walls
## standing): no raised set may leave a replacement believer without a road to his seat.
func reaches_with(raised: Array) -> bool:
	if steps_with(raised).has(-1):
		return false
	return not gate_steps_with(raised).has(-1)


## Cells from each Believer Gate to the court with these slots raised; -1 where it cannot reach.
func gate_steps_with(raised: Array) -> Array[int]:
	var d := _bfs_court(_raised_edges(raised))
	var out: Array[int] = []
	for g in _believer:
		var c := _cell_at(g)
		out.append(int(d[c]) if d.has(c) else -1)
	return out


## Cells from each entrance to the court over the open edges with these slots raised: [west, east]; -1 where it cannot reach.
func steps_with(raised: Array) -> Array[int]:
	return _entrance_steps(_raised_edges(raised))


## steps_with() for a set of closed edges.
func _entrance_steps(shut: Dictionary) -> Array[int]:
	var d := _bfs_court(shut)
	var out: Array[int] = []
	for e: Vector2i in [_entrance_w, _entrance_e]:
		out.append(int(d[e]) if d.has(e) else -1)
	return out


## Cells from the cell holding `at` to the court with every gate down.
func steps_from(at: Vector2) -> int:
	var c := _cell_at(at)
	var d := _bfs_court({})
	return int(d[c]) if d.has(c) else -1


func _cell_at(at: Vector2) -> Vector2i:
	return Vector2i(clampi(floori((at.x - _origin.x) / _pitch), 0, _n - 1), clampi(floori((at.y - _origin.y) / _pitch), 0, _n - 1))


## Every raised set of at most `stones` slots (as sorted index arrays) that still reaches.
func legal_sets(stones: int) -> Array:
	var out: Array = []
	for mask in 1 << _slots.size():
		var set: Array[int] = []
		for i in _slots.size():
			if mask & (1 << i):
				set.append(i)
		if set.size() <= stones and reaches_with(set):
			out.append(set)
	return out


## A hash of the sorted standing-wall keys and the slots: pins the layout.
func signature() -> int:
	var keys: Array = []
	for key: Vector3i in _walls:
		if _walls[key]:
			keys.append("%d,%d,%d" % [key.x, key.y, key.z])
	keys.sort()
	var parts: Array = []
	for s: Dictionary in _slots:
		var e: Vector3i = s.edge
		parts.append("%d,%d,%d%s" % [e.x, e.y, e.z, s.kind])
	return ("|".join(keys) + "#" + "|".join(parts)).hash()


# --- building -------------------------------------------------------------------------------------------------------------------

func _build(c: CubeChamber, seed_value: int) -> CubeMaze:
	chamber = c
	_n = c.cells
	_pitch = c.pitch
	_wall = c.wall
	_origin = -Vector2(_n, _n) * _pitch * 0.5
	var lo := _n / 2 - 1
	_court = Rect2(_cell_origin(Vector2i(lo, lo)), Vector2(2, 2) * _pitch)
	_walls.clear()
	_slots.clear()
	_believer.clear()
	_seats.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for x in _n:
		for y in _n:
			if x < _n - 1:
				_walls[Vector3i(x, y, 0)] = true
			if y < _n - 1:
				_walls[Vector3i(x, y, 1)] = true
	# A perfect maze (recursive backtracker) ...
	var seen := {Vector2i(0, 0): true}
	var stack: Array[Vector2i] = [Vector2i(0, 0)]
	while not stack.is_empty():
		var cur: Vector2i = stack.back()
		var options: Array[Vector2i] = []
		for nb in _neighbours(cur):
			if not seen.has(nb):
				options.append(nb)
		if options.is_empty():
			stack.pop_back()
			continue
		var pick: Vector2i = options[rng.randi() % options.size()]
		_walls[_edge_between(cur, pick)] = false
		seen[pick] = true
		stack.append(pick)
	# ... with the court (the four middle cells) made one open room.
	for e: Vector3i in [Vector3i(lo, lo, 0), Vector3i(lo, lo + 1, 0), Vector3i(lo, lo, 1), Vector3i(lo + 1, lo, 1)]:
		_walls[e] = false
	var tree := _bfs_full(_court_cells(), {})
	# The shortcut slots, greedily: the interior wall whose opening shortens the entrances' routes the most (summed over both),
	# at least 7 from the tree and 8 apart from the ones already chosen. From the fourth on they are judged with the first three shut, so
	# raising those three is no longer the whole answer: the gates left open matter, and which road to lengthen changes with the entrance.
	var chosen: Array[Vector2] = []
	var cuts: Array[Dictionary] = []
	for _round in c.shortcuts:
		var shut := {}
		if _round >= 3:
			for k in 3:
				shut[cuts[k].edge] = true
		var base := _entrance_steps(shut)
		var best_edge := Vector3i(-1, -1, -1)
		var best_gain := -1
		var keys: Array = _walls.keys()
		keys.sort_custom(func(p: Vector3i, q: Vector3i) -> bool: return p.x * 1000 + p.y * 10 + p.z < q.x * 1000 + q.y * 10 + q.z)
		for e: Vector3i in keys:
			if not _walls[e]:
				continue
			var mid := _edge_mid(e)
			if mid.length() < 7.0:
				continue
			var near := false
			for o: Vector2 in chosen:
				if o.distance_to(mid) < 8.0:
					near = true
			if near:
				continue
			_walls[e] = false
			var now := _entrance_steps(shut)
			_walls[e] = true
			var gain := (base[0] - now[0]) + (base[1] - now[1])
			if gain > best_gain:
				best_gain = gain
				best_edge = e
		if best_gain < 0:
			ok = false
			return self
		_walls[best_edge] = false
		chosen.append(_edge_mid(best_edge))
		cuts.append({"edge": best_edge, "rect": _rect_of_edge(best_edge), "at": _edge_mid(best_edge), "kind": "shortcut"})
	# The route slots: a corridor on each entrance's own way to the court, at 40% of it (the west one keeps its old place, slot 3).
	for i in cuts.size():
		if i == 3:
			_slots.append(_route_slot(tree.parent, _entrance_w))
		_slots.append(cuts[i])
	if c.route_slots > 1:
		# The east one stands on the road the east party walks once the player has shut the two shortcuts that lengthen it most, so it is
		# a further answer there and not a gate on a road nobody takes.
		var pair := {}
		var longest := -1
		for a in cuts.size():
			for b in a:
				var shut := {cuts[a].edge: true, cuts[b].edge: true}
				var len := _entrance_steps(shut)[1]
				if len > longest:
					longest = len
					pair = shut
		_slots.append(_route_slot(_bfs_full(_court_cells(), pair).parent, _entrance_e))
	_make_believer_gates()
	_make_seats()
	ok = _valid()
	return self


## A slot on the way from `entrance` to the court (`parent`: each cell's next one toward it), at 40% of it.
func _route_slot(parent: Dictionary, entrance: Vector2i) -> Dictionary:
	var way: Array[Vector2i] = [entrance]
	while parent.has(way.back()):
		way.append(parent[way.back()])
	var at_i := int(way.size() * 0.4)
	var e := _edge_between(way[at_i], way[at_i + 1])
	return {"edge": e, "rect": _rect_of_edge(e), "at": _edge_mid(e), "kind": "route"}


## Two Believer Gates on corridor cells 2-3 steps from the court, one north and one south of it.
func _make_believer_gates() -> void:
	var d := _bfs_court({})
	var lo := _n / 2 - 1
	var best := {}
	for c: Vector2i in d:
		var dist: int = d[c]
		if dist < 2 or dist > 3:
			continue
		var side := 0 if c.y < lo else (1 if c.y > lo + 1 else -1)
		if side < 0:
			continue
		var rank := Vector3i(dist, c.x, c.y)
		if not best.has(side) or _rank_less(rank, best[side]):
			best[side] = rank
	for side in 2:
		if best.has(side):
			var r: Vector3i = best[side]
			_believer.append(_cell_centre(Vector2i(r.y, r.z)))


func _rank_less(a: Vector3i, b: Vector3i) -> bool:
	if a.x != b.x:
		return a.x < b.x
	if a.y != b.y:
		return a.y < b.y
	return a.z < b.z


## Eight seats on a ring round the tree at 22.5 + k * 45 degrees, so the stone (south of the tree) is nowhere near a seat.
func _make_seats() -> void:
	for k in chamber.seats:
		var a := deg_to_rad(22.5 + 360.0 / chamber.seats * k)
		_seats.append(tree_at() + Vector2(cos(a), sin(a)) * SEAT_RADIUS)


func _valid() -> bool:
	var n := chamber.shortcuts + chamber.route_slots
	if _slots.size() != n or _believer.size() != 2:
		return false
	if not reaches_with([]):
		return false
	for i in n:
		if not reaches_with([i]):
			return false
	var legal := legal_sets(chamber.stones)
	var all := 0
	for mask in 1 << n:
		var count := 0
		for i in n:
			if mask & (1 << i):
				count += 1
		if count <= chamber.stones:
			all += 1
	if legal.size() >= all:
		return false
	var open := steps_with([])
	var best := 0.0
	for set: Array in legal:
		var s := steps_with(set)
		best = maxf(best, minf(float(s[0]) / float(open[0]), float(s[1]) / float(open[1])))
	if best < MIN_GAIN:
		return false
	var nearest := mini(open[0], open[1])
	for g in _believer:
		if steps_from(g) >= nearest:
			return false
	return true


# --- cells ----------------------------------------------------------------------------------------------------------------------

func _cell_origin(c: Vector2i) -> Vector2:
	return _origin + Vector2(c) * _pitch


func _cell_centre(c: Vector2i) -> Vector2:
	return _cell_origin(c) + Vector2(_pitch, _pitch) * 0.5


func _court_cells() -> Array[Vector2i]:
	var lo := _n / 2 - 1
	return [Vector2i(lo, lo), Vector2i(lo + 1, lo), Vector2i(lo, lo + 1), Vector2i(lo + 1, lo + 1)]


func _edge_between(a: Vector2i, b: Vector2i) -> Vector3i:
	if a.x != b.x:
		return Vector3i(mini(a.x, b.x), a.y, 0)
	return Vector3i(a.x, mini(a.y, b.y), 1)


func _edge_mid(e: Vector3i) -> Vector2:
	var a := Vector2i(e.x, e.y)
	var b := a + (Vector2i(1, 0) if e.z == 0 else Vector2i(0, 1))
	return (_cell_centre(a) + _cell_centre(b)) * 0.5


func _rect_of_edge(e: Vector3i) -> Rect2:
	var o := _cell_origin(Vector2i(e.x, e.y))
	var h := _wall * 0.5
	if e.z == 0:
		return Rect2(o.x + _pitch - h, o.y + h, _wall, _pitch - _wall)
	return Rect2(o.x + h, o.y + _pitch - h, _pitch - _wall, _wall)


func _neighbours(c: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nb := c + d
		if nb.x >= 0 and nb.y >= 0 and nb.x < _n and nb.y < _n:
			out.append(nb)
	return out


func _raised_edges(raised: Array) -> Dictionary:
	var out := {}
	for i in raised:
		out[_slots[int(i)].edge] = true
	return out


## Distances (cells) from the court over open edges, with `extra` edges also closed.
func _bfs_court(extra: Dictionary) -> Dictionary:
	return _bfs_full(_court_cells(), extra).dist


func _bfs_full(from: Array[Vector2i], extra: Dictionary) -> Dictionary:
	var dist := {}
	var parent := {}
	var queue: Array[Vector2i] = []
	for c in from:
		dist[c] = 0
		queue.append(c)
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for nb in _neighbours(c):
			var e := _edge_between(c, nb)
			if dist.has(nb) or _walls.get(e, true) or extra.has(e):
				continue
			dist[nb] = dist[c] + 1
			parent[nb] = c
			queue.append(nb)
	return {"dist": dist, "parent": parent}
