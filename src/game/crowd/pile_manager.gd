class_name PileManager
extends RefCounted
const BPX107 := preload("res://src/core/bench_prof.gd")
## Street piles (soldier jobs): when a building falls (Structure.leaves_ruin()) its rubble spills onto the street beside
## it as a pile of one to three cells that closes the way until the guards dig it out. This file chooses the cells,
## places and clears the piles, draws them, and digs them out: ordinary guards until the rally, idle rescue squads after
## it (step()).

const MAX_CELLS := 3
## Diggers a pile works with (the work counts at most this many), the seconds it takes with that many, how near a guard
## must stand to be taken for it, and how often the guards are given work.
const DIGGERS := 2
const SECONDS := 20.0
const REACH := 10.0
const EVERY := 1.0
## Half-size, in cells, of the box the local detour search stays in.
const LOCAL_CELLS := 16
## A pile's gap cell when no gap has been left in it (the gap check, a later task).
const NO_GAP := Vector2i(-2147483648, -2147483648)
const STONE := [Color("6a6a70"), Color("55555c"), Color("46464c")]
const SIDES: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]


class Pile:
	var cells: Array[Vector2i] = []
	var gap := PileManager.NO_GAP
	## Every cell was left open as a slow crossing (no single gap would do).
	var all_open := false
	var site: Structure
	## Dug out so far, 0..1.
	var work := 0.0
	var diggers: Array = []
	## digger -> his assigned dig spot (a Vector2), in the order he took it.
	var spots := {}
	## [PackedVector2Array in screen points, Color]; the first `ceili(size * (1 - work))` are drawn.
	var pieces: Array = []


class PileLayer extends Node2D:
	var mgr: PileManager
	## How many times a redraw was asked for (the tests count it: a pile is drawn when it changes, never every frame).
	var redraws := 0

	func redraw() -> void:
		redraws += 1
		queue_redraw()

	func _draw() -> void:
		var t__ := BPX107.begin()
		_draw__raw()
		BPX107.add(&"d:pile_manager/in", t__)
		BPX107.count(&"nd:pile_manager/in")


	func _draw__raw() -> void:
		if mgr == null:
			return
		for p: Pile in mgr.piles:
			for i in PileManager.visible_pieces(p):
				var piece: Array = p.pieces[i]
				draw_colored_polygon(piece[0], piece[1])


var piles: Array[Pile] = []
var layer: PileLayer
var _crowd: Crowd
var _env: EnvironmentField
var _grid: WalkGrid
var _rng := RandomNumberGenerator.new()
## Pile -> how many pieces were last drawn.
var _shown := {}
## How many times the key-point check (the whole-grid floods) ran: once per pile that needed it, never per frame.
var gap_checks := 0
var _in := 0.0


func setup(crowd: Crowd, env: EnvironmentField, grid: WalkGrid) -> PileManager:
	_crowd = crowd
	_env = env
	_grid = grid
	_rng.seed = crowd._seed + 53
	grid.on_closed = recheck
	return self


## The draw layer, made once, under the people like the ground drawer.
func attach(parent: Node2D) -> void:
	if layer != null and is_instance_valid(layer):
		return
	layer = PileLayer.new()
	layer.name = "PileLayer"
	layer.z_index = -3
	layer.mgr = self
	parent.add_child(layer)


static func visible_pieces(p: Pile) -> int:
	return ceili(p.pieces.size() * (1.0 - p.work))


static func _cell_rect(id: Vector2i) -> Rect2:
	return Rect2(Vector2(id) * WalkGrid.CELL, Vector2(WalkGrid.CELL, WalkGrid.CELL))


func _open_cell(id: Vector2i) -> bool:
	return _grid.grid.is_in_boundsv(id) and not _grid.grid.is_point_solid(id)


## Up to three cells in a straight line out from the side of `s` with the most open street along it.
func cells_for(s: Structure) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var longest := maxf(s.footprint.size.x, s.footprint.size.y)
	var n := 3 if longest >= 2.0 else (2 if longest >= 1.0 else 1)
	var sr := WalkGrid.solid_rect(s.footprint)
	var c := WalkGrid.CELL
	# The cells whose centres lie in the solid rect.
	var ix0 := ceili((sr.position.x - c * 0.5) / c)
	var ix1 := floori((sr.end.x - c * 0.5) / c)
	var iy0 := ceili((sr.position.y - c * 0.5) / c)
	var iy1 := floori((sr.end.y - c * 0.5) / c)
	var mid := _grid.world_to_id(sr.get_center())
	# A footprint too thin to hold a cell centre: start from the midpoint cell.
	if ix0 > ix1:
		ix0 = mid.x
		ix1 = mid.x
	if iy0 > iy1:
		iy0 = mid.y
		iy1 = mid.y
	var best := -1
	var best_side := 0
	for side in 4:
		var d := SIDES[side]
		var score := 0
		for depth in range(1, 4):
			if d.y != 0:
				var y := (iy1 if d.y > 0 else iy0) + d.y * depth
				for x in range(ix0, ix1 + 1):
					if _open_cell(Vector2i(x, y)):
						score += 1
			else:
				var x := (ix1 if d.x > 0 else ix0) + d.x * depth
				for y in range(iy0, iy1 + 1):
					if _open_cell(Vector2i(x, y)):
						score += 1
		if score > best:
			best = score
			best_side = side
	var dir := SIDES[best_side]
	var start: Vector2i
	if dir.y != 0:
		start = Vector2i(mid.x, (iy1 if dir.y > 0 else iy0) + dir.y)
	else:
		start = Vector2i((ix1 if dir.x > 0 else ix0) + dir.x, mid.y)
	var walk := _walkable_footprints()
	var rivers := City.current().rivers()
	var exits := _exit_cells()
	for k in n:
		var id := start + dir * k
		if not _open_cell(id) or _in_any(id, walk) or _in_any(id, rivers) or exits.has(id):
			break
		out.append(id)
	return out


func _walkable_footprints() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for s in _env.structures():
		if is_instance_valid(s) and s.walkable:
			out.append(s.footprint)
	return out


func _in_any(id: Vector2i, rects: Array[Rect2]) -> bool:
	var g := _grid.id_to_world(id)
	for r in rects:
		if r.has_point(g):
			return true
	return false


func _exit_cells() -> Dictionary:
	var out := {}
	var city := City.current()
	for g: Vector2 in city.exits():
		out[_grid.world_to_id(g)] = true
	for g: Vector2 in city.gate_exits():
		out[_grid.world_to_id(g)] = true
	return out


## A pile on `cells` (those still open), dropped by `site` or plain stone. Null when no cell is left.
func place(cells: Array[Vector2i], site: Structure = null) -> Pile:
	var p := Pile.new()
	for id in cells:
		if _open_cell(id):
			p.cells.append(id)
	if p.cells.is_empty():
		return null
	p.site = site
	_grid.set_pile(p.cells, true)
	for id in p.cells:
		_crowd.clear_ground(_cell_rect(id))
	_leave_gap(p)
	var area := _cell_rect(p.cells[0])
	for id in p.cells:
		area = area.merge(_cell_rect(id))
	var pal: Array = STONE
	if site != null and is_instance_valid(site):
		pal = site._palette()
	p.pieces = Structure.rubble_polys(area.grow(0.1), Vector2.ZERO, pal, clampi(p.cells.size() * 5, 5, 15), _rng)
	piles.append(p)
	_shown[p] = p.pieces.size()
	_redraw()
	return p


## The gap rule: a pile never seals the last route. When the closed cells cut the town (see _seals), the first cell, nearest
## the pile's middle, that opens the way again is left open as a slow crossing; if none does, every cell is a slow crossing
## (the pile stays drawn, the town is never sealed).
func _leave_gap(p: Pile) -> void:
	# The route points and the "everything open" labelling are made at most once, for the first whole-grid check.
	var ctx := {}
	if not _seals(p.cells, ctx):
		return
	var mid := Vector2.ZERO
	for id in p.cells:
		mid += _grid.id_to_world(id)
	mid /= float(p.cells.size())
	var order: Array[Vector2i] = p.cells.duplicate()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := _grid.id_to_world(a).distance_squared_to(mid)
		var db := _grid.id_to_world(b).distance_squared_to(mid)
		if not is_equal_approx(da, db):
			return da < db
		return a.y < b.y or (a.y == b.y and a.x < b.x))
	for c in order:
		_grid.set_pile([c], false)
		_grid.set_slow(c, WalkGrid.SLOW_CROSSING)
		var shut: Array[Vector2i] = p.cells.duplicate()
		shut.erase(c)
		if not _seals(shut, ctx):
			p.gap = c
			return
		_grid.set_pile([c], true)
		_grid.set_slow(c, 1.0)
	_grid.set_pile(p.cells, false)
	for c in p.cells:
		_grid.set_slow(c, WalkGrid.SLOW_CROSSING)
	p.gap = order[0]
	p.all_open = true


## Something closed cells while piles lie in the street (a bridge fell, a thorn wall grew, a structure was restored or a
## postern barred): the gap rule is checked again for every live pile, in placement order, once per such event (never per
## frame). A pile with no gap yet leaves one now if it seals; one whose gap no longer saves the route opens every cell as a
## slow crossing.
func recheck() -> void:
	if piles.is_empty():
		return
	for p in piles:
		if p.all_open:
			continue
		if p.gap == NO_GAP:
			_leave_gap(p)
			continue
		var shut: Array[Vector2i] = []
		for id in p.cells:
			if id != p.gap and _grid.is_pile(id):
				shut.append(id)
		if not _seals(shut, {}):
			continue
		for id in shut:
			if not _held_closed(id, p):
				_grid.set_pile([id] as Array[Vector2i], false)
		for id in p.cells:
			_grid.set_slow(id, WalkGrid.SLOW_CROSSING)
		p.all_open = true


## Whether another pile still leaves `id` as a slow crossing.
func _kept_slow(id: Vector2i, but: Pile) -> bool:
	for q in piles:
		if q != but and q.cells.has(id) and q.gap == id:
			return true
	return false


## Whether the closed `cells` (a pile's, all solid now) cut a route that was open with them open. First the cheap local
## question: do the open cells right around the pile still join each other inside a small box (a way round)? If so, no.
## Otherwise two whole-grid floods (`ctx` keeps the first, cells open, for the other candidates of the same pile): the
## route points are labelled by the piece of town they are in, and it seals if two points that shared a piece with the cells
## open are in different pieces with them closed. Every flood is 4-way: the grid takes a diagonal only when nothing is in
## its way, so what A* reaches is what a 4-way flood reaches.
func _seals(cells: Array[Vector2i], ctx: Dictionary) -> bool:
	if cells.is_empty():
		return false
	var g := _grid.grid
	var region := g.region
	var lo := cells[0]
	var hi := cells[0]
	var ring: Array[Vector2i] = []
	for id in cells:
		lo = Vector2i(mini(lo.x, id.x), mini(lo.y, id.y))
		hi = Vector2i(maxi(hi.x, id.x), maxi(hi.y, id.y))
	for y in range(lo.y - 1, hi.y + 2):
		for x in range(lo.x - 1, hi.x + 2):
			var id := Vector2i(x, y)
			if cells.has(id) or not _open_cell(id):
				continue
			for c in cells:
				if maxi(absi(c.x - x), absi(c.y - y)) <= 1:
					ring.append(id)
					break
	if ring.size() < 2:
		return false
	var box := Rect2i(lo - Vector2i(LOCAL_CELLS, LOCAL_CELLS), hi - lo + Vector2i(2 * LOCAL_CELLS + 1, 2 * LOCAL_CELLS + 1)).intersection(region)
	var seen := _flood(ring[0], box)
	var joined := true
	for id in ring:
		if seen[_at(id, box)] == 0:
			joined = false
			break
	if joined:
		return false
	if ctx.is_empty():
		gap_checks += 1
		var pts: Array[Vector2i] = []
		for w in _crowd.route_points():
			var id := _grid.world_to_id(w)
			if _open_cell(id):
				pts.append(id)
		ctx["pts"] = pts
		ctx["before"] = PackedInt32Array()
		if pts.size() >= 2:
			# "Before" is the pile's cells open on the ground under them (one a thorn wall closed meanwhile stays closed).
			var opened: Array[Vector2i] = []
			for id in cells:
				if _grid.ground_open(id):
					g.set_point_solid(id, false)
					opened.append(id)
			ctx["before"] = _components(pts, region)
			for id in opened:
				g.set_point_solid(id, true)
	var points: Array[Vector2i] = ctx["pts"]
	if points.size() < 2:
		return false
	var before: PackedInt32Array = ctx["before"]
	var after := _components(points, region)
	var then := {}
	for id in points:
		var k := _at(id, region)
		if before[k] == 0:
			continue
		if then.has(before[k]):
			if int(then[before[k]]) != after[k]:
				return true
		else:
			then[before[k]] = after[k]
	return false


static func _at(id: Vector2i, box: Rect2i) -> int:
	return (id.y - box.position.y) * box.size.x + (id.x - box.position.x)


## The open cells 4-way connected to `start` inside `box`, as a byte per cell of the box (1 = reached).
func _flood(start: Vector2i, box: Rect2i) -> PackedByteArray:
	var seen := PackedByteArray()
	seen.resize(box.size.x * box.size.y)
	if not box.has_point(start) or _grid.grid.is_point_solid(start):
		return seen
	var stack: Array[Vector2i] = [start]
	seen[_at(start, box)] = 1
	while not stack.is_empty():
		var id: Vector2i = stack.pop_back()
		for d in SIDES:
			var n := id + d
			if not box.has_point(n):
				continue
			var k := _at(n, box)
			if seen[k] != 0 or _grid.grid.is_point_solid(n):
				continue
			seen[k] = 1
			stack.append(n)
	return seen


## The 4-way pieces of open town that hold `starts`, as a number per cell of `box` (0 = not reached; 1.. = the piece of the
## first start that reached it).
func _components(starts: Array[Vector2i], box: Rect2i) -> PackedInt32Array:
	var label := PackedInt32Array()
	label.resize(box.size.x * box.size.y)
	var next := 0
	for start in starts:
		if not box.has_point(start) or _grid.grid.is_point_solid(start) or label[_at(start, box)] != 0:
			continue
		next += 1
		var stack: Array[Vector2i] = [start]
		label[_at(start, box)] = next
		while not stack.is_empty():
			var id: Vector2i = stack.pop_back()
			for d in SIDES:
				var n := id + d
				if not box.has_point(n):
					continue
				var k := _at(n, box)
				if label[k] != 0 or _grid.grid.is_point_solid(n):
					continue
				label[k] = next
				stack.append(n)
	return label


func on_fall(s: Structure) -> void:
	if s.leaves_ruin():
		place(cells_for(s), s)


## Whether another pile still holds `id` as a closed cell (one placed on this pile's gap).
func _held_closed(id: Vector2i, but: Pile) -> bool:
	for q in piles:
		if q != but and q.cells.has(id) and q.gap != id and not q.all_open:
			return true
	return false


func clear_pile(p: Pile) -> void:
	for id in p.cells:
		if not _held_closed(id, p):
			_grid.set_pile([id] as Array[Vector2i], false)
	for id in p.cells:
		if not _kept_slow(id, p):
			_grid.set_slow(id, 1.0)
	piles.erase(p)
	_shown.erase(p)
	_redraw()


func step(delta: float) -> void:
	# Backwards: a pile worked through leaves the list.
	for i in range(piles.size() - 1, -1, -1):
		_dig(piles[i], delta)
	_in -= delta
	if _in <= 0.0:
		_in = EVERY
		_assign()
	var changed := false
	for p in piles:
		var v := visible_pieces(p)
		if _shown.get(p, -1) != v:
			_shown[p] = v
			changed = true
	if changed:
		_redraw()


func centre(p: Pile) -> Vector2:
	var mid := Vector2.ZERO
	for id in p.cells:
		mid += _grid.id_to_world(id)
	return mid / float(maxi(p.cells.size(), 1))


## Where a digger stands: the walkable cells 4-adjacent to the pile (not its own), nearest its middle first, ties by (y, x).
func dig_spots(p: Pile) -> Array[Vector2]:
	var ids: Array[Vector2i] = []
	for c in p.cells:
		for d in SIDES:
			var n := c + d
			if not p.cells.has(n) and not ids.has(n) and _open_cell(n):
				ids.append(n)
	var mid := centre(p)
	ids.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := _grid.id_to_world(a).distance_squared_to(mid)
		var db := _grid.id_to_world(b).distance_squared_to(mid)
		if not is_equal_approx(da, db):
			return da < db
		return a.y < b.y or (a.y == b.y and a.x < b.x))
	var out: Array[Vector2] = []
	for id in ids:
		out.append(_grid.id_to_world(id))
	return out


## The piles with fewer than DIGGERS living diggers, in placement order.
func needing_hands() -> Array[Pile]:
	var out: Array[Pile] = []
	for p in piles:
		var n := 0
		for d in p.diggers:
			if is_instance_valid(d) and (d as Person).is_alive():
				n += 1
		if n < DIGGERS:
			out.append(p)
	return out


## The nearest pile needing hands to `crew[0]` gets the whole crew, at a walk. False when there is none.
func take_squad(crew: Array) -> bool:
	if crew.is_empty():
		return false
	var from: Vector2 = (crew[0] as Person).ground_pos
	var best: Pile = null
	var best_d := INF
	var spots: Array[Vector2] = []
	for p in needing_hands():
		var d := centre(p).distance_to(from)
		if d < best_d:
			var here := dig_spots(p)
			if not here.is_empty():
				best = p
				best_d = d
				spots = here
	if best == null:
		return false
	for m: Person in crew:
		if m.held_by_god():
			continue  # in the god's hand: he goes back to the squad's post by himself
		best.spots[m] = spots[best.diggers.size() % spots.size()]
		best.diggers.append(m)
		m.send_to_post(best.spots[m])
	return true


func digging(p: Variant) -> bool:
	if not is_instance_valid(p):
		return false
	for q in piles:
		if q.diggers.has(p):
			return true
	return false


## `p` stops digging (no walk: whoever calls this sends him).
func release(p: Variant) -> void:
	for q in piles:
		q.diggers.erase(p)
		q.spots.erase(p)


## One frame of work on `p`: the diggers at their spots dig; a pile worked through is cleared and its diggers go back.
func _dig(p: Pile, delta: float) -> void:
	var counting := 0
	for d in p.diggers:
		if not is_instance_valid(d):
			continue
		var m: Person = d
		var at: Variant = p.spots.get(m)
		if m.is_alive() and at is Vector2 and not m.has_goal() and m.ground_pos.distance_to(at) <= RescueManager.DIG_REACH:
			counting += 1
			m.dig_shown = 0.3
	if counting > 0:
		p.work += delta / SECONDS * float(mini(counting, DIGGERS)) / float(DIGGERS)
	if p.work < 1.0:
		return
	var crew: Array = p.diggers.duplicate()
	clear_pile(p)
	for d in crew:
		if not is_instance_valid(d) or not (d as Person).is_alive():
			continue
		var m: Person = d
		if _crowd.guard_jobs.job_of(m) == p:
			_crowd.guard_jobs.release(m)  # walks a guard home by itself, unless the god holds him
			if m.held_by_god():
				m.back_to_post()
		else:
			m.back_to_post()


## Every EVERY seconds: diggers who left the job are dropped (and a stranded one walks home), and until the rally the
## guards near each pile are taken to fill its hands.
func _assign() -> void:
	var jobs := _crowd.guard_jobs
	for p in piles:
		for d in p.diggers.duplicate():
			var m: Person = d if is_instance_valid(d) else null
			var at: Variant = p.spots.get(d)
			if m != null and m.is_alive() and (m.held_by_god() or (m.mind == Person.Mind.POST and at is Vector2 and m.anchor.is_equal_approx(at))):
				continue
			p.diggers.erase(d)
			p.spots.erase(d)
			# Whoever reaches here no longer stands at his dig spot (dead, fighting, or sent elsewhere by someone -- a
			# director's send_to_post() wins): nobody is walked home over that order.
			if m != null and jobs.job_of(m) == p:
				jobs.release(m)
	var stage := _crowd.alarms.stage
	if not jobs.is_open() or stage < _crowd.profile.fire_from or stage >= AlarmManager.Stage.EVACUATION:
		return
	for p in piles:
		if DIGGERS - p.diggers.size() <= 0:
			continue
		var spots := dig_spots(p)
		if spots.is_empty():
			continue
		var on := 0
		for d in p.diggers:
			if jobs.job_of(d) == p:
				on += 1
		for g in jobs.pick(centre(p), REACH, on, DIGGERS - p.diggers.size()):
			p.spots[g] = spots[p.diggers.size() % spots.size()]
			jobs.take(g, p, p.spots[g])
			p.diggers.append(g)
			g.send_to_post(p.spots[g])


## Every pile cell opens again, the list empties (a restart).
func clear() -> void:
	for p in piles:
		_grid.set_pile(p.cells, false)
		for id in p.cells:
			_grid.set_slow(id, 1.0)
	piles.clear()
	_shown.clear()
	_in = 0.0
	_redraw()


## The draw layer goes with the crowd's other drawers.
func free_layer() -> void:
	if layer != null and is_instance_valid(layer):
		layer.queue_free()
	layer = null


func _redraw() -> void:
	if layer != null and is_instance_valid(layer):
		layer.redraw()
