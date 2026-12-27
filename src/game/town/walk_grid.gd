class_name WalkGrid
extends RefCounted
## Where the people of Aldermere may walk: an A* grid over the map at half-unit cells. A standing building
## blocks, its rubble does not, the river blocks except where a bridge still stands, and a fallen bridge
## closes the water under it (CityDef.fallen_bridge(): Aldermere's whole footprint, the capital's water only). The grid is patched in place when a building falls, never rebuilt.

const CELL := 0.5
const BenchProf := preload("res://src/core/bench_prof.gd")

## People are about this wide, so a footprint is grown by it before being stamped solid.
const BODY := 0.15
## How far nearest_walkable() and path() will look for a free cell beside a blocked goal.
const SNAP_CELLS := 8
const STEPS4: Array[Vector2i] = [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]
## The most closed cells opened in a row to join a pocket of open ground to the streets (_join_pockets()).
const LINK_CELLS := 4
## How finely a link's steps are checked for a body's room (_room_between()).
const LINK_SAMPLE := 0.05

var grid := AStarGrid2D.new()
## Rises whenever a cell turns solid or free (stamp()): distance fields built on the grid rebuild on it.
var version := 0

var _env: EnvironmentField
## The town's crossings (Town.bridges).
var _bridges: Array[Structure] = []
## The city's blockers(), grown to the cells they close. Computed once: it lays out every house, garden and tree,
## far too slow to redo each time a building falls (a Cinderfall felling a dozen trees at once hitched ~100 ms).
var _blockers: Array[Rect2] = []
## The street piles' cells, a layer over the ground (Vector2i -> whether the ground under the pile is closed): a pile cell is
## solid until the guards dig it out; whatever stamps it meanwhile (a neighbour freed, a thorn wall, a restore) changes the
## ground under it, which is what the cell becomes when the pile goes.
var _piles := {}
## Called (no arguments) after anything closes cells while the town stands: a bridge falls, a structure is added, restored
## or barred. PileManager re-checks its gap rule on it. One callable, set by the crowd's PileManager.
var on_closed := Callable()
## A pile's gap cells (Vector2i -> pace factor): open, but crossed at a crawl.
var _slow := {}

## The War Field's lasting hazards (set_hazard()), a layer over the ground like the piles: id -> {"cells", "blocked", "weight"}.
var _hz := {}
## The hazards over each cell (cell -> Array of ids), and what the ground under a blocked cell was (cell -> whether it was solid).
var _hz_at := {}
var _hz_under := {}

## The pace a person keeps crossing a pile's gap.
const SLOW_CROSSING := 0.3
## The city's blockers() grown by a body only: what a body standing at a link's cell must keep out of.
var _fences: Array[Rect2] = []
## The solid cheeks of the passages (BuildingTypes.cheeks()): never opened for a link.
var _cheeks: Array[Rect2] = []
## The cells a piece of the town's decor stands in (TownDecor.spots(), baked into the floor or not): never opened for a
## link, so decor only stands where nobody walks (decor_clear()).
var _props := {}
## Cells opened by _join_pockets(): put back open whenever a fall re-stamps the ground round them.
var _links: Array[Vector2i] = []
## What _join_pockets() did, one [cells, centre, links opened (-1: none, left as it is)] per pocket (for the stall probe).
var pockets: Array = []
## The cells of the pockets _join_pockets() found no way out of: open ground with no route to the streets, as the grid
## was set up. on_streets() is false there, so the crowd places nobody in one.
var _off := {}
## Streets a power has cleared through the town (Eminent Domain, open_street()): [origin, dir, length, half] each.
var _streets: Array = []
## hold_shut()'s rects, by the holder's key.
var _held := {}
## Off in every town: a search with no way is run in full each time it is asked. On (a Cube chamber whose marchers wait at seals): the first
## failure at a `version` marks the closed-off part, and later asks into or out of it are answered without a search (_mark_dead_end()).
var remember_dead_ends := false
## The cells of the closed-off parts found at `_dead_version` (Vector2i -> the part's number), and the parts numbered so far.
var _dead := {}
var _dead_version := -1
var _dead_parts := 0


## `join_pockets` false leaves pockets of open ground the streets cannot reach as they are (tests of the rules for
## ground with no route; the game always joins them, _join_pockets()).
func setup(env: EnvironmentField, town: Town, join_pockets := true) -> WalkGrid:
	_env = env
	_bridges = town.bridges.duplicate()
	var city := City.current()
	var m := city.map()
	grid.region = Rect2i(Vector2i(floori(m.position.x / CELL), floori(m.position.y / CELL)),
		Vector2i(roundi(m.size.x / CELL), roundi(m.size.y / CELL)))
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = Vector2(CELL, CELL) * 0.5
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for r: Rect2 in city.rivers():
		stamp(r, true)
	# A garden or a yard closes every cell it touches, so nobody is drawn walking through its fence or props.
	for g in city.blockers():
		_blockers.append(g.grow(CELL * 0.5))
		_fences.append(g.grow(BODY))
	for g in _blockers:
		stamp(g, true)
	# Two passes, because a building people walk over has to win against whatever else claimed its cells: the
	# gates sit inside the wall segments' grown footprints, and the bridge sits in the river.
	for s in env.structures():
		_apply(s)
	for s in env.structures():
		_open(s)
	if join_pockets:
		_join_pockets()
	env.structure_destroyed.connect(_on_destroyed)
	env.structure_restored.connect(refresh)
	env.structure_added.connect(refresh)
	env.structure_removed.connect(_reopen)
	return self


func world_to_id(g: Vector2) -> Vector2i:
	return Vector2i(floori(g.x / CELL), floori(g.y / CELL))


func id_to_world(id: Vector2i) -> Vector2:
	return Vector2(id) * CELL + grid.offset


func walkable(g: Vector2) -> bool:
	var id := world_to_id(g)
	return grid.is_in_boundsv(id) and not grid.is_point_solid(id)


## True when a straight walk from `from` to `to` crosses no solid cell (sampled every half cell).
func clear_line(from: Vector2, to: Vector2) -> bool:
	var span := to - from
	var steps := maxi(int(span.length() / (CELL * 0.5)), 1)
	for i in range(1, steps + 1):
		if not walkable(from + span * (float(i) / float(steps))):
			return false
	return true


## Open ground with a route to the streets as the grid was set up: walkable, and not in a pocket _join_pockets() could
## not join.
func on_streets(g: Vector2) -> bool:
	return walkable(g) and not _off.has(world_to_id(g))


## `g` itself when it is free, otherwise the centre of the nearest free cell (searched in rings), or
## Vector2.INF when everything within max_cells is solid. `streets` counts a pocket's cells as solid (on_streets()).
func nearest_walkable(g: Vector2, max_cells := SNAP_CELLS, streets := false) -> Vector2:
	var id := world_to_id(g)
	if grid.is_in_boundsv(id) and not grid.is_point_solid(id) and not (streets and _off.has(id)):
		return g
	var fallback := Vector2.INF
	for r in range(1, max_cells + 1):
		var best := Vector2.INF
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c := id + Vector2i(dx, dy)
				if not grid.is_in_boundsv(c) or grid.is_point_solid(c) or (streets and _off.has(c)):
					continue
				var w := id_to_world(c)
				if fallback == Vector2.INF or w.distance_squared_to(g) < fallback.distance_squared_to(g):
					fallback = w
				if not clear_line(g, w):
					continue
				if best == Vector2.INF or w.distance_squared_to(g) < best.distance_squared_to(g):
					best = w
		if best != Vector2.INF:
			return best
	return fallback


## The open cell to step out to from `g`, standing on a closed cell in `r` (a falling footprint, a pile cell): the nearest open
## cell reached from `g` by going only through closed cells inside `r` grown by a cell -- so out over the footprint's own edge,
## on the street's side, never through a fence, a garden or a wall beyond it. Searched in rings of 4-way steps (A* only
## cuts a corner where nothing is in its way), nearest first, ties by (y, x). `g` itself when it is open; Vector2.INF when no
## open cell borders the footprint (searched at least SNAP_CELLS steps, and across the whole of `r`).
func step_out_of(g: Vector2, r: Rect2) -> Vector2:
	var id := world_to_id(g)
	if grid.is_in_boundsv(id) and not grid.is_point_solid(id):
		return g
	var inside := r.grow(CELL)
	var seen := {id: true}
	var ring: Array[Vector2i] = [id]
	var steps := maxi(SNAP_CELLS, ceili(maxf(r.size.x, r.size.y) / CELL) + 2)
	for step in steps:
		var next: Array[Vector2i] = []
		var best := Vector2i.MAX
		var best_d := INF
		for c in ring:
			for d4 in STEPS4:
				var n := c + d4
				if seen.has(n) or not grid.is_in_boundsv(n):
					continue
				seen[n] = true
				var w := id_to_world(n)
				if not grid.is_point_solid(n):
					var d := w.distance_squared_to(g)
					if d < best_d or (d == best_d and (n.y < best.y or (n.y == best.y and n.x < best.x))):
						best = n
						best_d = d
				elif inside.has_point(w):
					next.append(n)
		if best != Vector2i.MAX:
			return id_to_world(best)
		if next.is_empty():
			break
		ring = next
	return Vector2.INF


## Waypoints from `from` to `to` in ground units (empty when there is no route). A goal inside a building
## routes to the nearest free cell beside it, so "walk home" works even though home is solid.
func path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var start := nearest_walkable(from)
	var goal := nearest_walkable(to)
	if start == Vector2.INF or goal == Vector2.INF:
		return PackedVector2Array()
	var a := world_to_id(start)
	var b := world_to_id(goal)
	if remember_dead_ends:
		if _dead_version != version:
			_dead.clear()
			_dead_version = version
		if _dead.get(a, -1) != _dead.get(b, -1):
			return PackedVector2Array()
	var t0 := BenchProf.begin()
	var out := grid.get_point_path(a, b)
	if BenchProf.on:
		BenchProf.add(&"paths", t0)
		BenchProf.count(&"path_calls")
	if remember_dead_ends and out.is_empty():
		_mark_dead_end(a, b)
	return out


## No way leads from `a` to `b`: find which of the two is shut in, and number its part. Both are flooded a cell at a time in turn until one
## runs out, so the cost is that of the smaller part (a sealed court, not the maze round it). 4-way steps join what A* joins (regions()).
func _mark_dead_end(a: Vector2i, b: Vector2i) -> void:
	var seen: Array[Dictionary] = [{a: true}, {b: true}]
	var queues: Array[Array] = [[a], [b]]
	var heads: Array[int] = [0, 0]
	while true:
		for k in 2:
			if heads[k] >= queues[k].size():
				_dead_parts += 1
				for c: Vector2i in queues[k]:
					_dead[c] = _dead_parts
				return
			var from: Vector2i = queues[k][heads[k]]
			heads[k] += 1
			for step in STEPS4:
				var n := from + step
				if not seen[k].has(n) and grid.is_in_boundsv(n) and not grid.is_point_solid(n):
					seen[k][n] = true
					queues[k].append(n)


## The closest exit there is still a route to, or Vector2.INF when the town is sealed.
func nearest_exit(from: Vector2) -> Vector2:
	var exits: Array[Vector2] = []
	for e: Vector2 in City.current().exits():
		exits.append(e)
	exits.sort_custom(func(a: Vector2, b: Vector2): return a.distance_squared_to(from) < b.distance_squared_to(from))
	for e in exits:
		if not path(from, e).is_empty():
			return e
	return Vector2.INF


## Mark every cell whose centre lies in `rect` solid or free.
func stamp(rect: Rect2, solid: bool) -> void:
	version += 1
	var c0 := world_to_id(rect.position)
	var c1 := world_to_id(rect.end)
	for y in range(c0.y, c1.y + 1):
		for x in range(c0.x, c1.x + 1):
			var id := Vector2i(x, y)
			if grid.is_in_boundsv(id) and rect.has_point(id_to_world(id)):
				if _piles.has(id):
					_piles[id] = solid  # under a pile: the ground changes, the pile still closes the cell
				elif _hz_under.has(id):
					_hz_under[id] = solid  # under a hazard: the same
				else:
					grid.set_point_solid(id, solid)


## A standing building that blocks: its footprint, grown by a body's width, is solid.
func _apply(s: Structure) -> void:
	if not is_instance_valid(s) or (s.destroyed and not s.leaves_ruin()) or s.walkable:
		return
	stamp(solid_rect(s.footprint), true)


## The ground a footprint closes: grown by a body's width, and at least a cell across each way, so that something
## thinner (a fence, a notice board, a sliver of wall: none at Aldermere) still closes the cells it stands in, as it
## blocks the people walking into it.
static func solid_rect(footprint: Rect2) -> Rect2:
	var r := footprint.grow(BODY)
	if r.size.x < CELL:
		r = r.grow_individual((CELL - r.size.x) * 0.5, 0.0, (CELL - r.size.x) * 0.5, 0.0)
	if r.size.y < CELL:
		r = r.grow_individual(0.0, (CELL - r.size.y) * 0.5, 0.0, (CELL - r.size.y) * 0.5)
	return r


## A standing building people walk over — a gate, the bridge, a field: its own footprint is open again,
## whatever a neighbour's margin or the river did to those cells. One standing over the water (a capital set:
## BuildingTypes.OVER_WATER, the ferry landing) is open on its dry part only: the river under it stays closed. One
## walked through a passage (a capital set: BuildingTypes.PASSAGE, the Keep's gate, the alley steps) is open there
## only: its cheeks either side are solid, as they stand (not grown by a body, which would close the passage too).
func _open(s: Structure) -> void:
	if not is_instance_valid(s) or s.destroyed or not s.walkable:
		return
	stamp(s.footprint, false)
	if s.role == CapitalPlots.ROLE:
		for r: Rect2 in BuildingTypes.cheeks(s.art_tag, s.footprint):
			stamp(r, true)
			_cheeks.append(r)
	if s.role == CapitalPlots.ROLE and BuildingTypes.over_water(s.art_tag):
		for r: Rect2 in City.current().rivers():
			if r.intersects(s.footprint):
				stamp(r.intersection(s.footprint), true)


## A street pile closes (on) or opens (off) these cells. Off gives the cell back the ground under the pile: one something
## else closed while the pile lay there (a thorn wall, a restored stall) stays closed.
func set_pile(ids: Array[Vector2i], on: bool) -> void:
	for id in ids:
		if not grid.is_in_boundsv(id):
			if on:
				_piles[id] = true
			else:
				_piles.erase(id)
			continue
		if on:
			if not _piles.has(id):
				_piles[id] = grid.is_point_solid(id)
			grid.set_point_solid(id, true)
		elif _piles.has(id):
			if _hz_under.has(id):
				_hz_under[id] = bool(_piles[id])  # a hazard still closes it: the ground is what it goes back to
			else:
				grid.set_point_solid(id, bool(_piles[id]))
			_piles.erase(id)
	version += 1


func is_pile(id: Vector2i) -> bool:
	return _piles.has(id)


## Whether the ground at `id` is open, a pile on it left aside.
func ground_open(id: Vector2i) -> bool:
	if not grid.is_in_boundsv(id):
		return false
	if _piles.has(id):
		return not bool(_piles[id])
	return not grid.is_point_solid(id)


## Make `id` a slow crossing (factor < 1: the route costs 1/factor there, people walk at that share of their pace);
## factor 1.0 puts it back to an ordinary cell.
func set_slow(id: Vector2i, factor: float) -> void:
	if not grid.is_in_boundsv(id):
		return
	if factor < 1.0:
		_slow[id] = factor
		grid.set_point_weight_scale(id, 1.0 / factor)
	else:
		_slow.erase(id)
		grid.set_point_weight_scale(id, 1.0)
	if _hz_at.has(id):
		_hz_refresh(id)


## A lasting hazard (a pit, a crack, burning ground) on these cells. `blocked` makes them solid until clear_hazard(): what
## was there before is put back exactly, as a pile does it (set_pile()). Not blocked, only the route's cost over them
## rises (`weight` times, 1.0 and up): the cells stay open and pace_at() stays as it was. A hazard set again under the same
## id replaces its cells. Every change bumps `version`.
func set_hazard(id: int, cells: Array[Vector2i], blocked: bool, weight := 1.0) -> void:
	var touched: Array[Vector2i] = []
	if _hz.has(id):
		touched.append_array(_hz[id].cells)
	_hz[id] = {"cells": cells.duplicate(), "blocked": blocked, "weight": maxf(weight, 1.0)}
	for c in cells:
		if grid.is_in_boundsv(c):
			touched.append(c)
			if not _hz_at.has(c):
				_hz_at[c] = []
			if not (_hz_at[c] as Array).has(id):
				(_hz_at[c] as Array).append(id)
	_hz_flush(id, touched)
	version += 1


## The hazard `id` is over: its cells go back to what they were (a cell another hazard still covers keeps that one's).
func clear_hazard(id: int) -> void:
	if not _hz.has(id):
		return
	var touched: Array[Vector2i] = []
	touched.append_array(_hz[id].cells)
	_hz.erase(id)
	_hz_flush(id, touched)
	version += 1


## Whether the ground at `g` is open but for a hazard: a cell a pit or a crack has closed counts as what it was before.
func open_ground(g: Vector2) -> bool:
	var c := world_to_id(g)
	if not grid.is_in_boundsv(c):
		return false
	return not bool(_hz_under[c]) if _hz_under.has(c) else not grid.is_point_solid(c)


func hazard_count() -> int:
	return _hz.size()


## `id` leaves every cell in `touched` that its (new) cell list no longer holds, then the cells are brought up to date.
func _hz_flush(id: int, touched: Array[Vector2i]) -> void:
	var keep := {}
	if _hz.has(id):
		for c: Vector2i in _hz[id].cells:
			keep[c] = true
	for c in touched:
		if not keep.has(c) and _hz_at.has(c):
			(_hz_at[c] as Array).erase(id)
	for c in touched:
		if grid.is_in_boundsv(c):
			_hz_refresh(c)


## One cell under the hazards over it: solid while any blocks it (and the ground under is remembered), the dearest weight
## of the rest otherwise; with none it is the ground again.
func _hz_refresh(c: Vector2i) -> void:
	var ids: Array = _hz_at.get(c, [])
	var shut := false
	var dear := 1.0
	for i in ids:
		var h: Dictionary = _hz[i]
		if bool(h.blocked):
			shut = true
		dear = maxf(dear, float(h.weight))
	if shut:
		if not _hz_under.has(c):
			_hz_under[c] = grid.is_point_solid(c)
			grid.set_point_solid(c, true)
	elif _hz_under.has(c):
		grid.set_point_solid(c, bool(_hz_under[c]))
		_hz_under.erase(c)
	if ids.is_empty():
		_hz_at.erase(c)
	grid.set_point_weight_scale(c, dear / float(_slow[c]) if _slow.has(c) else dear)


## The cells whose centres lie within `r` of `at`.
func cells_in_circle(at: Vector2, r: float) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var c0 := world_to_id(at - Vector2(r, r))
	var c1 := world_to_id(at + Vector2(r, r))
	var r2 := r * r
	for y in range(c0.y, c1.y + 1):
		for x in range(c0.x, c1.x + 1):
			var id := Vector2i(x, y)
			if grid.is_in_boundsv(id) and id_to_world(id).distance_squared_to(at) <= r2:
				out.append(id)
	return out


## The cells whose centres lie within `half` of the segment a-b.
func cells_along(a: Vector2, b: Vector2, half: float) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var c0 := world_to_id(Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2(half, half))
	var c1 := world_to_id(Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2(half, half))
	var h2 := half * half
	for y in range(c0.y, c1.y + 1):
		for x in range(c0.x, c1.x + 1):
			var id := Vector2i(x, y)
			if grid.is_in_boundsv(id):
				var w := id_to_world(id)
				if Geometry2D.get_closest_point_to_segment(w, a, b).distance_squared_to(w) <= h2:
					out.append(id)
	return out


## The share of his pace a person keeps standing at `g` (1.0 at once when no cell is slow).
func pace_at(g: Vector2) -> float:
	if _slow.is_empty():
		return 1.0
	return float(_slow.get(world_to_id(g), 1.0))


## Whether there is a route from `from` to `to`.
func reaches(from: Vector2, to: Vector2) -> bool:
	return not path(from, to).is_empty()


## Stamp a standing building again: one people walk over opens its way, anything else closes its ground. For a
## fallen building rebuilt (v0.05) and a postern barred (Town.bar_postern()).
func refresh(s: Structure) -> void:
	if s.walkable:
		_open(s)
	else:
		_apply(s)
		_reopen_links(solid_rect(s.footprint))
	_closed()


## Cells closed after the town was laid out: tell the piles (their gap rule is re-checked once per such event).
func _closed() -> void:
	if on_closed.is_valid():
		on_closed.call()


## Ground someone else holds shut (a raised gate in the Cube): a structure that ends on it does not open it. It only records the rect -- the
## holder stamps it -- and `on` false lets it go. No town holds any.
func hold_shut(key: int, rect: Rect2, on: bool) -> void:
	if on:
		_held[key] = rect
	else:
		_held.erase(key)


## A structure taken away (a thorn wall withering, v0.06): its ground opens, a ruin's too.
func _reopen(s: Structure) -> void:
	if s in _bridges:
		_on_destroyed(s, &"")
		return
	_free_ground(s)


## A strip of the town cleared for a street (Eminent Domain): `length` along `dir` from `origin`, `half` either side. Its
## cells open -- the river and anything still standing in it excepted -- and stay open: a fall beside it that stamps the
## town's blockers (a yard, a garden) again opens the street after them (_on_destroyed()).
func open_street(origin: Vector2, dir: Vector2, length: float, half: float) -> void:
	var st := [origin, dir.normalized(), length, half]
	_streets.append(st)
	_open_street(st, _street_box(st))


## The box round a street's corners.
static func _street_box(st: Array) -> Rect2:
	var o: Vector2 = st[0]
	var along: Vector2 = st[1] * float(st[2])
	var across: Vector2 = (st[1] as Vector2).orthogonal() * float(st[3])
	var box := Rect2(o + across, Vector2.ZERO).expand(o - across).expand(o + along + across).expand(o + along - across)
	return box


## Open the street `st`'s cells inside `area`: those whose centre lies in the strip, off the river, clear of anything
## standing that blocks.
func _open_street(st: Array, area: Rect2) -> void:
	var box := _street_box(st)
	if not box.intersects(area, true):
		return
	box = box.intersection(area)
	var o: Vector2 = st[0]
	var dir: Vector2 = st[1]
	var side := dir.orthogonal()
	var rivers := City.current().rivers()
	var fixed := City.current().fixed_solids()
	version += 1
	var c0 := world_to_id(box.position)
	var c1 := world_to_id(box.end)
	for y in range(c0.y, c1.y + 1):
		for x in range(c0.x, c1.x + 1):
			var id := Vector2i(x, y)
			if not grid.is_in_boundsv(id):
				continue
			var g := id_to_world(id)
			var rel := g - o
			var along := rel.dot(dir)
			if along < 0.0 or along > float(st[2]) or absf(rel.dot(side)) > float(st[3]) or _env.blocked(g, BODY):
				continue
			var wet := false
			for r: Rect2 in rivers:
				wet = wet or r.has_point(g)
			for r: Rect2 in fixed:
				wet = wet or r.has_point(g)  # (a place's own solids no power opens: the War Field's wall and wood)
			if not wet:
				grid.set_point_solid(id, false)


## A structure fell: a bridge closes the river; a building (leaves_ruin()) stays a blocked ruin; anything else opens
## its ground (rubble is walkable).
func _on_destroyed(s: Structure, _kind: StringName) -> void:
	if s in _bridges:
		for r: Rect2 in City.current().fallen_bridge(s.footprint):
			stamp(r, true)
		_closed()
		return
	if s.leaves_ruin():
		return
	_free_ground(s)


func _free_ground(s: Structure) -> void:
	stamp(solid_rect(s.footprint), false)
	# Freeing a footprint can free cells a standing neighbour or the river still needs, so put those back...
	var area := solid_rect(s.footprint).grow(CELL)
	for r: Rect2 in City.current().rivers():
		if area.intersects(r):
			stamp(area.intersection(r), true)
	for other in _env.structures():
		if other != s and is_instance_valid(other) and (not other.destroyed or other.leaves_ruin()) \
				and not other.walkable \
				and solid_rect(other.footprint).intersects(area):
			_apply(other)
	var stamped := area
	for g in _blockers:
		if g.intersects(area):
			stamp(g, true)
			stamped = stamped.merge(g)
	for st: Array in _streets:
		_open_street(st, stamped)
	_reopen_links(area)
	# ...and then open the ways through again, so a gate beside a fallen wall stays passable.
	for other in _env.structures():
		if other != s and is_instance_valid(other) and not other.destroyed and other.walkable \
				and other.footprint.intersects(area):
			_open(other)
	for held: Rect2 in _held.values():
		if held.intersects(area):
			stamp(held, true)


## Open ground the streets cannot reach (a corner behind a garden, the yard behind the citadel): every pocket of open
## cells off the largest region, the streets, is joined to them through the fewest closed cells (at most LINK_CELLS) a
## body has room in -- shut only by a garden's half-cell grow or a thin thing's one-cell minimum, never a footprint's
## margin, a fence, the river, a passage's cheek or a piece of decor. A pocket with no such way out is left as it is,
## its cells remembered (on_streets() false there), so the crowd places nobody in it. Run once, at setup; pockets joined
## to each other first are joined as one.
func _join_pockets() -> void:
	var labels := PackedInt32Array()
	var regions := _label(labels)
	if regions.size() < 2:
		return
	for d: Dictionary in TownDecor.spots():
		var ext := Rect2(d.at, d.size).abs()
		var c0 := world_to_id(ext.position - Vector2.ONE * CELL)
		var c1 := world_to_id(ext.end + Vector2.ONE * CELL)
		for y in range(c0.y, c1.y + 1):
			for x in range(c0.x, c1.x + 1):
				if not decor_clear(Vector2i(x, y), d.at, d.size):
					_props[Vector2i(x, y)] = true
	var main := 0
	for k in regions.size():
		if regions[k].size() > regions[main].size():
			main = k
	var joined := {main: true}
	var left: Array[int] = []
	for k in regions.size():
		if k != main:
			left.append(k)
	left.sort_custom(func(a: int, b: int) -> bool: return regions[a].size() > regions[b].size())
	var grew := true
	while grew:
		grew = false
		for k in left.duplicate():
			var link := _link(regions[k], labels, joined)
			if link.is_empty():
				continue
			for id: Vector2i in link:
				grid.set_point_solid(id, false)
				_links.append(id)
				labels[(id.y - grid.region.position.y) * grid.region.size.x + (id.x - grid.region.position.x)] = main
			pockets.append([regions[k].size(), _centre(regions[k]), link.size()])
			joined[k] = true
			left.erase(k)
			grew = true
	for k in left:
		pockets.append([regions[k].size(), _centre(regions[k]), -1])
		for id: Vector2i in regions[k]:
			_off[id] = true
	version += 1


func _centre(cells: Array) -> Vector2:
	var sum := Vector2.ZERO
	for id: Vector2i in cells:
		sum += id_to_world(id)
	return sum / float(cells.size())


## Whether a cell may be walked beside a piece of decor at `at` (TownDecor.spots()): never the cell a point-sized piece
## stands in, and never one whose centre is within a body of a piece's ground (`size` from `at`: a bench's run). A
## bench's end just inside a cell leaves it free while a body at its centre keeps clear of the bench.
func decor_clear(id: Vector2i, at: Vector2, size: Vector2) -> bool:
	if size == Vector2.ZERO and world_to_id(at) == id:
		return false
	var ext := Rect2(at, size).abs()
	var c := id_to_world(id)
	return c.clamp(ext.position, ext.end).distance_to(c) > BODY


## Every 4-connected region of open cells (a route joins two cells only through such steps: a diagonal step needs both
## its sides open), largest first.
func regions() -> Array:
	var out := _label(PackedInt32Array())
	out.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	return out


## The regions of open cells, each an Array[Vector2i], in scan order; `labels` (one per cell of the region, row by row)
## is filled with each cell's region index, -1 where solid.
func _label(labels: PackedInt32Array) -> Array:
	var reg := grid.region
	var w := reg.size.x
	labels.resize(reg.size.x * reg.size.y)
	labels.fill(-1)
	var out: Array = []
	for y in range(reg.position.y, reg.end.y):
		for x in range(reg.position.x, reg.end.x):
			var i := (y - reg.position.y) * w + (x - reg.position.x)
			if labels[i] >= 0 or grid.is_point_solid(Vector2i(x, y)):
				continue
			var comp: Array[Vector2i] = []
			var q: Array[Vector2i] = [Vector2i(x, y)]
			labels[i] = out.size()
			while not q.is_empty():
				var c: Vector2i = q.pop_back()
				comp.append(c)
				for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
					var n := c + d
					if not grid.is_in_boundsv(n) or grid.is_point_solid(n):
						continue
					var j := (n.y - reg.position.y) * w + (n.x - reg.position.x)
					if labels[j] < 0:
						labels[j] = out.size()
						q.append(n)
			out.append(comp)
	return out


## The fewest closed cells (at most LINK_CELLS, a body having room all the way) leading from `comp` to a region in
## `joined`, by a breadth-first walk over the cells a link may open; empty when there is none.
func _link(comp: Array, labels: PackedInt32Array, joined: Dictionary) -> Array[Vector2i]:
	var reg := grid.region
	var from := {}
	var frontier: Array[Vector2i] = []
	for id: Vector2i in comp:
		from[id] = id
		frontier.append(id)
	for depth in LINK_CELLS + 1:
		var next: Array[Vector2i] = []
		for c in frontier:
			for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
				var n := c + d
				if from.has(n) or not grid.is_in_boundsv(n):
					continue
				if not grid.is_point_solid(n):
					var lab := labels[(n.y - reg.position.y) * reg.size.x + (n.x - reg.position.x)]
					if joined.has(lab) and depth > 0 and _room_between(id_to_world(c), id_to_world(n)):
						var out: Array[Vector2i] = []
						var k := c
						while from[k] != k:
							out.append(k)
							k = from[k]
						return out
					continue
				if depth < LINK_CELLS and not _props.has(n) and _room_at(id_to_world(n)) and _room_between(id_to_world(c), id_to_world(n)):
					from[n] = c
					next.append(n)
		frontier = next
	return [] as Array[Vector2i]


## Whether a body may stand at `g`: clear of every standing footprint's margin, every fence, the river and the cheeks.
func _room_at(g: Vector2) -> bool:
	if _env.blocked(g, BODY):
		return false
	for r: Rect2 in _fences:
		if r.has_point(g):
			return false
	for r: Rect2 in City.current().rivers():
		if r.has_point(g):
			return false
	for r: Rect2 in _cheeks:
		if r.has_point(g):
			return false
	return true


## Whether a body walking straight from `a` to `b` keeps room all the way (the ends excepted: either may be open
## ground already).
func _room_between(a: Vector2, b: Vector2) -> bool:
	var n := maxi(ceili(a.distance_to(b) / LINK_SAMPLE), 1)
	for k in range(1, n):
		if not _room_at(a.lerp(b, float(k) / float(n))):
			return false
	return true


## The links inside `area` opened again, where a body still has room (a wall added since closes one for good).
func _reopen_links(area: Rect2) -> void:
	for id in _links:
		var g := id_to_world(id)
		if not area.has_point(g) or _env.blocked(g, BODY):
			continue
		if _piles.has(id):
			_piles[id] = false  # under a pile: the link's ground is open again, the pile still closes it
		elif grid.is_point_solid(id):
			grid.set_point_solid(id, false)
			version += 1
