class_name WarHazards
extends RefCounted
const BPFwar_hazards := preload("res://src/core/bench_prof.gd")
## What the War Field knows of the ground a power has spoiled for good (Crusade War 4, spec §6): the Solaris pit, the Earthshatter
## crack and the set-2 ground fire today, and any future node that joins the group `fx_lasting` and answers hazard_area().
## Each LOOK it polls that group, diffs the hazards by id against the ones it knows, and marks or clears the walk grid:
## a pit and a crack are blocked (grown by HAZARD_MARGIN), fire is only dear to cross (HAZARD_DEAR times the cost). Both armies
## read the same grid, so both go round. Exists only under CrusadeDirector: a town never makes one, and its people still walk
## into a pit as they always did. It never kills anyone and never moves anyone: whoever stands in a pit when it opens still falls.

## A block halts this far short of a hazard's lip, and looks this many seconds of travel ahead (lane B2 uses them).
const HALT_GAP := 1.0
const HALT_LOOK := 2.0
## A pit's or crack's blocked ground is grown by this much past its own edge.
const HAZARD_MARGIN := 0.5
## What crossing burning ground costs, times the ordinary cost of a cell.
const HAZARD_DEAR := 8.0
## A detour may be this many times the straight way (lane B2 judges it).
const DETOUR_MAX := 2.5
## How often it polls the group (seconds): well inside the hazards' own CHECK_EVERY of 0.1 s plus the margin they are grown by.
const LOOK := 0.1
## Crusade War 4 (B3): how far the hole is DRAWN, against the node's own size: the pit's shader draws it out to radius x 1.06 (the node falls and blocks at radius x 0.9), the crack's spine out to its
## half-width (it falls at 0.9 of it). In a war the registry blocks, halts and keeps clear to the drawn edge; the node's own fall line (`over`) stays what it is, so town missions do not change.
const DRAWN_PIT := 1.06
const DRAWN_CRACK := 1.0
## A figure on the lip, between the fall line and this far past the drawn edge, walks out at this pace (ground units a second).
const STRIP_TRIM := 0.3
const KEEP_PACE := 1.8
## Where the straight walk out of a lip is shut (a wall, the field's edge, a second hole): the nearest way out is searched this far apart, this many ways round, this many rings (6 units).
const OUT_STEP := 0.25
const OUT_DIRS := 16
const OUT_RINGS := 24
const KEEP_PAST := 0.3  # (the drawn outline wobbles by +-0.06 of the radius and the rim is a pixel thick: a figure at rest stands this far past the drawn edge)
## The group every lasting effect joins, and the method that makes one a hazard.
const GROUP := &"fx_lasting"
const BLOCKING: Array[StringName] = [&"pit", &"crack"]

## Bumped when a hazard opens or ends and when a bridge over one stands or is gone: whoever had found no way looks again.
var stamp := 0
## Bumped when a hazard moves or grows (a crack opening, the Wandering Sun carrying a pit): whoever had found no way round it either side looks again (WarRanks), the others keep their side.
var moved := 0

signal opened(id: int)
signal ended(id: int)

var _grid: WalkGrid
var _d = null
var _wait := 0.0
## id -> the area it was last marked with.
var _known := {}
## How many hazards have opened in all (a report reads it).
var opened_count := 0
## Crusade War 4 (B3): id -> {"a", "b", "half"}: a strip of the hazard a standing bridge covers. The walk grid is open over the strip and the hazard's own node spares
## whoever stands on it (its `bridged` Callable), and a point on it is no hit for blocks().
var _bridges := {}
## id -> the node that answers the hazard (the pit or the crack), for the strip's Callable.
var _nodes := {}
## Figures resting on a lip, by instance id (never by figure: a freed figure's address is reused): the ones `_walk_lip` walks out, a step a frame.
var _lip := {}


func setup(d, grid: WalkGrid) -> WarHazards:
	_d = d
	_grid = grid
	return self


## Each LOOK: poll the group, mark what opened, move what moved, clear what ended.
func step(delta: float) -> void:
	var t__ := BPFwar_hazards.begin()
	step__war_hazards(delta)
	BPFwar_hazards.add(&"f:war_hazards.step", t__)
	BPFwar_hazards.count(&"nf:war_hazards.step")


func step__war_hazards(delta: float) -> void:
	if not _lip.is_empty():
		_walk_lip(delta)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = LOOK
	poll()
	_scan_lip()


## One poll of the group now (step() calls it each LOOK; a test calls it by hand).
func poll() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var now := {}
	if tree != null:
		for n: Node in tree.get_nodes_in_group(GROUP):
			if not is_instance_valid(n) or n.is_queued_for_deletion() or not n.has_method(&"hazard_area"):
				continue
			var area: Dictionary = n.call(&"hazard_area")
			if not area.is_empty():
				_to_drawn(n, area)
				now[int(area.id)] = area
				_nodes[int(area.id)] = n
	var gone: Array[int] = []
	for id: int in _known:
		if not now.has(id):
			gone.append(id)
	gone.sort()
	for id in gone:
		_known.erase(id)
		_bridges.erase(id)
		_nodes.erase(id)
		_grid.clear_hazard(id)
		stamp += 1
		ended.emit(id)
	var fresh: Array[int] = []
	for id: int in now:
		fresh.append(id)
	fresh.sort()
	for id in fresh:
		var area: Dictionary = now[id]
		if not _known.has(id):
			_mark(area)
			_known[id] = area
			stamp += 1
			opened_count += 1
			opened.emit(id)
		elif _known[id] != area:  # it moved or grew (a crack opening, the Wandering Sun carrying a pit)
			_mark(area)
			_known[id] = area
			moved += 1


## The area the registry holds is the DRAWN hole (see DRAWN_PIT): the node's own area grown to the drawn edge.
static func _to_drawn(n: Node, area: Dictionary) -> void:
	if area.kind == &"pit" and "radius" in n:
		area.r = maxf(float(area.r), float(n.get(&"radius")) * DRAWN_PIT)
	elif area.kind == &"crack" and "half" in n:
		var half := maxf(float(area.half), float(n.get(&"half")) * DRAWN_CRACK)
		area.r = float(area.r) + (half - float(area.half))
		area.half = half


## Whether `g` falls into hazard `id` as the node itself sees it (its own fall line, not the drawn edge), the bridge's strip spared.
func falls(id: int, g: Vector2) -> bool:
	var n: Variant = _nodes.get(id)
	if n == null or not is_instance_valid(n) or not n.has_method(&"over"):
		return false
	return bool(n.call(&"over", g)) and not on_strip(id, g)


## Whoever rests on the lip, between the node's fall line and the drawn edge (and off a bridge's strip), is listed to walk out to firm ground: no one stands on thin air.
func _scan_lip() -> void:
	if _known.is_empty() or _d == null or _d.crowd == null:
		for id: int in _lip:
			var pv: Variant = instance_from_id(id)
			if pv != null and is_instance_valid(pv):
				(pv as Person).free_pace(get_instance_id())
		_lip.clear()
		return
	for pv: Variant in _d.crowd.soldiers:
		if not is_instance_valid(pv):
			continue
		var p: Person = pv
		if p.is_alive() and not p.inside and not _lip.has(p.get_instance_id()) and not _lip_goal(p.ground_pos).is_empty():
			_lip[p.get_instance_id()] = true
			p.hold_pace(get_instance_id(), 0.0)  # (his own walk waits: a route that leaves the lip along a chord of the rim would cut into the hole)


## Where `g`, resting on a lip, has to walk to ({"to": point} past the drawn edge), {} when it is not on one.
func _lip_goal(g: Vector2) -> Dictionary:
	for id: int in _known:
		var area: Dictionary = _known[id]
		if not BLOCKING.has(area.kind):
			continue
		var seg: bool = area.shape == &"segment"
		var c0: Vector2 = area.a if seg else area.at
		var c1: Vector2 = area.b if seg else area.at
		var q := Geometry2D.get_closest_point_to_segment(g, c0, c1)
		var edge := float(area.half) if seg else float(area.r)
		var dist := g.distance_to(q)
		if dist >= edge + KEEP_PAST or falls(id, g) or on_strip(id, g):
			continue
		var out := (g - q) / dist if dist > 0.0001 else Vector2.RIGHT
		var to := q + out * (edge + KEEP_PAST + 0.05)
		if not _way_out(g, to):
			to = _out_search(g, to)
		return {"to": to}
	return {}


## Whether a man resting on a lip at `g` may walk straight to `to`: open ground all the way and there (no wall, inside the field), `to` past the drawn edge of every hole, and never deeper
## into one on the way (I1: the walk out once looked at neither a second hole, nor walls, nor the map's edge).
func _way_out(g: Vector2, to: Vector2) -> bool:
	var steps := maxi(ceili(g.distance_to(to) / 0.2), 1)
	if _grid != null:
		for k in range(1, steps + 1):
			if not _grid.open_ground(g.lerp(to, float(k) / float(steps))):
				return false
	for id: int in _known:
		var area: Dictionary = _known[id]
		if not BLOCKING.has(area.kind):
			continue
		var c := _core(area)
		var edge := _edge(area)
		if _gap(to, c[0], c[1]) < edge + KEEP_PAST and not on_strip(id, to):
			return false
		var was := _gap(g, c[0], c[1])
		for k in range(1, steps):
			var s := g.lerp(to, float(k) / float(steps))
			var gap := _gap(s, c[0], c[1])
			if gap < edge and gap < was - 0.0001 and not on_strip(id, s):
				return false
			was = gap
	return true


## The nearest point `g` may walk out to (_way_out), searched in rings OUT_STEP apart and OUT_DIRS ways round, the nearest ring first; `fallback` when none is within OUT_RINGS rings.
func _out_search(g: Vector2, fallback: Vector2) -> Vector2:
	for k in range(1, OUT_RINGS + 1):
		for j in OUT_DIRS:
			var c := g + Vector2.RIGHT.rotated(TAU * float(j) / float(OUT_DIRS)) * (OUT_STEP * float(k))
			if _way_out(g, c):
				return c
	return fallback


## Each frame the listed figures take a step of KEEP_PACE towards firm ground (their own walk waits meanwhile); one that is there (or gone, or dead) leaves the list and walks on his own again.
func _walk_lip(delta: float) -> void:
	for id: int in _lip.keys():
		var pv: Variant = instance_from_id(id)
		if pv == null or not is_instance_valid(pv) or not (pv as Person).is_alive():
			_lip.erase(id)
			if pv != null and is_instance_valid(pv):
				(pv as Person).free_pace(get_instance_id())  # (a dead man keeps no hold on his pace: only the host wipes a figure it uses again)
			continue
		var p: Person = pv
		var goal := _lip_goal(p.ground_pos)
		if goal.is_empty():
			_lip.erase(id)
			p.free_pace(get_instance_id())
			continue
		p.ground_pos += ((goal.to as Vector2) - p.ground_pos).limit_length(KEEP_PACE * delta)
		p.show_walk(0.25)
		p._sync_position()


func _mark(area: Dictionary) -> void:
	var kind: StringName = area.kind
	var blocked := BLOCKING.has(kind)
	var grow := HAZARD_MARGIN if blocked else 0.0
	var cells: Array[Vector2i]
	if area.shape == &"segment":
		cells = _grid.cells_along(area.a, area.b, float(area.half) + grow)
	else:
		cells = _grid.cells_in_circle(area.at, float(area.r) + grow)
	if blocked and _bridges.has(int(area.id)):  # (a standing bridge opens its strip of the blocked ground)
		var br: Dictionary = _bridges[int(area.id)]
		var open := {}
		for c: Vector2i in _grid.cells_along(br.a, br.b, float(br.half) - STRIP_TRIM):  # (a walker on an open cell stands up to half a cell past its centre: still within the strip)
			open[c] = true
		var rest: Array[Vector2i] = []
		for c: Vector2i in cells:
			if not open.has(c):
				rest.append(c)
		cells = rest
	_grid.set_hazard(int(area.id), cells, blocked, 1.0 if blocked else HAZARD_DEAR)


## How many hazards are in force (cheap: the squads' looks skip all work when it is 0).
func count() -> int:
	return _known.size()


## Whether the ground at `g` has fallen away: inside the drawn edge of a pit or a crack, or less than `lean` outside it (what stands that near the edge goes with it).
func hole_at(g: Vector2, lean := 0.0) -> bool:
	for id: int in _known:
		if BLOCKING.has((_known[id] as Dictionary).kind) and past_edge(id, g) < lean:
			return true
	return false


## The middle of the open hole that `g` falls into, as those who stand there do (falls(): a bridge's strip spared, the lip too); INF on firm ground.
func hole_under(g: Vector2) -> Vector2:
	for id: int in _known:
		var area: Dictionary = _known[id]
		if BLOCKING.has(area.kind) and falls(id, g):
			return Geometry2D.get_closest_point_to_segment(g, area.a, area.b)
	return Vector2.INF


## Whether any ground burns now.
func burns() -> bool:
	for id: int in _known:
		if (_known[id] as Dictionary).kind == &"fire":
			return true
	return false


## The hazards in force, by id.
func active() -> Array:
	var ids: Array[int] = []
	for id: int in _known:
		ids.append(id)
	ids.sort()
	var out := []
	for id in ids:
		out.append((_known[id] as Dictionary).duplicate())
	return out


## The first blocking hazard (a pit or a crack) the straight way a -> b runs into once each is grown by `margin`:
## {id, kind, enter (the lip: where the way first meets it), s (the way from `a` to it)}; {} when the way is clear.
## From inside the grown ground, `enter` is `a` and s is 0.
## `with_fire` also counts burning ground (a block waits for it or goes round); `skip` is a hazard id to leave out (the one a block is going round).
## `skip` may also be an Array of ids. A point (a == b) on a standing bridge's strip is no hit: the strip is open ground.
func blocks(a: Vector2, b: Vector2, margin: float, with_fire := false, skip: Variant = -1) -> Dictionary:
	var best := {}
	var span := b - a
	var point := span.length_squared() < 0.0001
	var skips: Array = skip if skip is Array else [skip]
	for id: int in _known:
		if skips.has(id):
			continue
		if point and not _bridges.is_empty() and on_strip(id, a):
			continue
		var area: Dictionary = _known[id]
		if not (BLOCKING.has(area.kind) or (with_fire and area.kind == &"fire")):
			continue
		var core_a: Vector2 = area.a if area.shape == &"segment" else area.at
		var core_b: Vector2 = area.b if area.shape == &"segment" else area.at
		var reach := (float(area.half) if area.shape == &"segment" else float(area.r)) + margin
		var t := _first_within(a, span, core_a, core_b, reach)
		if t < 0.0:
			continue
		var s := t * span.length()
		if best.is_empty() or s < float(best.s) - 1e-6 or (absf(s - float(best.s)) <= 1e-6 and id < int(best.id)):
			best = {"id": id, "kind": area.kind, "enter": a + span * t, "s": s}
	return best


## Where the straight way a -> b first meets hazard `id` grown by `margin` (`a` itself from inside it), INF when it runs clear: blocks() for one hazard, and no bridge over it counts.
func meets(id: int, a: Vector2, b: Vector2, margin: float) -> Vector2:
	var area: Variant = _known.get(id)
	if area == null:
		return Vector2.INF
	var c := _core(area)
	var t := _first_within(a, b - a, c[0], c[1], _edge(area) + margin)
	return a + (b - a) * t if t >= 0.0 else Vector2.INF


## The first t in [0, 1] at which the way a + span * t is within `reach` of the segment c0-c1, or -1. The distance to a segment is
## convex along a straight way, so: look at the start, find the nearest point by ternary search, then bisect up to it.
static func _first_within(a: Vector2, span: Vector2, c0: Vector2, c1: Vector2, reach: float) -> float:
	if _gap(a, c0, c1) <= reach:
		return 0.0
	var lo := 0.0
	var hi := 1.0
	for i in 28:
		var m1 := lo + (hi - lo) / 3.0
		var m2 := hi - (hi - lo) / 3.0
		if _gap(a + span * m1, c0, c1) < _gap(a + span * m2, c0, c1):
			hi = m2
		else:
			lo = m1
	var tmin := (lo + hi) * 0.5
	if _gap(a + span * tmin, c0, c1) > reach:
		return -1.0
	lo = 0.0
	hi = tmin
	for i in 28:
		var m := (lo + hi) * 0.5
		if _gap(a + span * m, c0, c1) <= reach:
			hi = m
		else:
			lo = m
	return hi


static func _gap(p: Vector2, c0: Vector2, c1: Vector2) -> float:
	return Geometry2D.get_closest_point_to_segment(p, c0, c1).distance_to(p)


## `p` moved out to at least `margin` beyond the core of every hazard it lies near (pits, cracks and fire alike), or `p` itself when it is clear already.
func pushed(p: Vector2, margin: float) -> Vector2:
	for pass_i in 2:  # (two hazards side by side: the second push may undo the first a little)
		for id: int in _known:
			var area: Dictionary = _known[id]
			var seg: bool = area.shape == &"segment"
			var c0: Vector2 = area.a if seg else area.at
			var c1: Vector2 = area.b if seg else area.at
			var reach := (float(area.half) if seg else float(area.r)) + margin
			var q := Geometry2D.get_closest_point_to_segment(p, c0, c1)
			var d := p.distance_to(q)
			if d < reach:
				p = q + ((p - q) / d if d > 0.0001 else Vector2.RIGHT) * reach
	return p


## Whether a step from `from` to `to` sets a foot in a pit or a crack (its drawn ground, off a bridge's strip) from firm ground or the strip, or deeper into one: Person._step_blocked() refuses such a step
## (Crowd.hole_check). From inside one (the lip, or the ground just opened) a step out or along its edge is free.
func deeper(from: Vector2, to: Vector2) -> bool:
	for id: int in _known:
		var area: Dictionary = _known[id]
		if not BLOCKING.has(area.kind):
			continue
		var c := _core(area)
		var edge := _edge(area)
		var gap_to := _gap(to, c[0], c[1])
		if gap_to >= edge or on_strip(id, to):
			continue
		var gap_from := _gap(from, c[0], c[1])
		if gap_from >= edge or on_strip(id, from) or gap_to < gap_from - 0.0001:
			return true
	return false


# --- Whoever walks the ground by himself (the ranks of the Great Host, WarRanks) ---

static func _core(area: Dictionary) -> PackedVector2Array:
	return PackedVector2Array([area.a, area.b]) if area.shape == &"segment" else PackedVector2Array([area.at, area.at])


static func _edge(area: Dictionary) -> float:
	return float(area.half) if area.shape == &"segment" else float(area.r)


## How far `g` stands outside the drawn edge of hazard `id` (below 0: over it as drawn); INF when the registry does not know it.
func past_edge(id: int, g: Vector2) -> float:
	var area: Variant = _known.get(id)
	if area == null:
		return INF
	var c := _core(area)
	return _gap(g, c[0], c[1]) - _edge(area)


## The hazards (pits, cracks and fire) whose ground, grown by `grow`, reaches into `box`, by id.
func near_box(box: Rect2, grow: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: int in _known:
		var area: Dictionary = _known[id]
		var c := _core(area)
		if Rect2(c[0], Vector2.ZERO).expand(c[1]).grow(_edge(area) + grow).intersects(box, true):
			out.append(area)
	return out


## The box round the hazards of `near`, each grown by `margin`: whoever stands outside it is open_at() for certain.
func reach_of(near: Array[Dictionary], margin: float) -> Rect2:
	var out := Rect2()
	for area in near:
		var c := _core(area)
		var one := Rect2(c[0], Vector2.ZERO).expand(c[1]).grow(_edge(area) + margin + 0.01)
		out = one if not out.has_area() else out.merge(one)
	return out


## Whether `p` is at least `margin` clear of every hazard in `near`, or on the strip of a bridge.
func open_at(p: Vector2, margin: float, near: Array[Dictionary]) -> bool:
	for area in near:
		var c := _core(area)
		if _gap(p, c[0], c[1]) < _edge(area) + margin and not on_strip(int(area.id), p):
			return false
	return true


## `p`, or the nearest point `margin` clear of the hazards in `near` when it lies in one (a point on a bridge's strip stays).
func clear_of(p: Vector2, margin: float, near: Array[Dictionary]) -> Vector2:
	for pass_i in 2:
		for area in near:
			var c := _core(area)
			var q := Geometry2D.get_closest_point_to_segment(p, c[0], c[1])
			var d := p.distance_to(q)
			var reach := _edge(area) + margin
			if d < reach - 0.0005 and not on_strip(int(area.id), p):
				p = q + ((p - q) / d if d > 0.0001 else Vector2.RIGHT) * reach
	return p


## One step of `reach` from `from` towards `aim` for a man who sets no foot nearer a hazard than `margin`: straight on where the way is clear; over the bridge when one stands over the hole between him and `aim`; else
## along the hole's edge. `hand` is the way he has chosen (0: none yet; 1 or -1: round the hole that way; 2 or -2: he has met water or a wall the other way and turned back; BY_BRIDGE). [where he stands then,
## his hand]; where he stood when no way leads on.
const BY_BRIDGE := 3
func step_round(from: Vector2, aim: Vector2, reach: float, margin: float, hand: int, near: Array[Dictionary]) -> Array:
	if reach <= 0.0001:
		return [from, hand]
	var hit := _first_in_way(from, aim, margin, near)
	var on := from.move_toward(aim, reach)
	var dry := ground_leads(from, on, aim)
	if hand != BY_BRIDGE and hit.is_empty() and dry:
		return [on, 0]
	var goal := aim
	for area in ([hit] if hand != BY_BRIDGE and not hit.is_empty() else near):
		var id := int(area.id)
		if not _bridges.has(id) or not bool((_bridges[id] as Dictionary).done):
			continue
		var deck := _over_deck(_bridges[id], from, aim, margin)
		if deck.is_empty():
			continue
		hand = BY_BRIDGE
		goal = deck.to
		margin = minf(margin, KEEP_PAST + 0.1)
		hit = {} if bool(deck.on) else _first_in_way(from, goal, margin, near)
		if hit.is_empty():
			return [from.move_toward(goal, reach), hand]  # (on the planks, or on open ground to their end)
		break
	if goal == aim and hand == BY_BRIDGE:
		return [on if hit.is_empty() and dry else from, 0]  # (he is over)
	if hit.is_empty():
		return [from, hand]  # (water or a wall)
	var by_bridge := hand == BY_BRIDGE
	if by_bridge:
		hand = 0
	var c := _core(hit)
	var q := Geometry2D.get_closest_point_to_segment(from, c[0], c[1])
	var gap := from.distance_to(q)
	var edge := _edge(hit) + margin
	var out := (from - q) / gap if gap > 0.0001 else (from - goal).normalized()
	if out == Vector2.ZERO:
		out = Vector2.RIGHT
	if gap < edge - 0.02:  # (he stands nearer than he may: out first)
		var clear := from + out * minf(edge - gap, reach)
		return [clear if _ground(from, clear) else from, BY_BRIDGE if by_bridge else hand]
	if hand == 0:
		hand = _shorter_hand(from, goal, q, out, c)
	var tried: Array[int] = []
	for turn in 2:
		var along := _round_at(from, out, reach, c, hand, edge)
		if _ground(from, along) and _clear_but(along, margin, near, int(hit.id)):
			return [along, BY_BRIDGE if by_bridge else hand]
		tried.append(hand)
		if absi(hand) >= 2 or turn == 1:
			break
		hand = -2 * int(signf(hand))
	if gap > edge + 0.02:  # (CW4 I2: the edge shut on every hand he may take, a river bank beside the hole, one who stands farther out than the edge goes round at his own distance, his hands in the same order: drawn in to the edge, a man on the bank by the ford stood for ever)
		for h in tried:
			var along := _round_at(from, out, reach, c, h, gap)
			if _ground(from, along) and _clear_but(along, margin, near, int(hit.id)):
				return [along, BY_BRIDGE if by_bridge else h]
	return [from, 2 * int(signf(hand))]


## The point a step of `reach` round the core `c` on `hand` lands on, `dist` from the core: his way out from it (`out`) turned a quarter that way, then set out to `dist`.
static func _round_at(from: Vector2, out: Vector2, reach: float, c: PackedVector2Array, hand: int, dist: float) -> Vector2:
	var along := from + out.rotated(signf(hand) * PI * 0.5) * reach
	var q2 := Geometry2D.get_closest_point_to_segment(along, c[0], c[1])
	return q2 + (along - q2).normalized() * dist


## The first hazard of `near` the straight way from -> aim comes nearer than `margin` to, the whole of a way along a bridge's strip spared; {} for none.
func _first_in_way(from: Vector2, aim: Vector2, margin: float, near: Array[Dictionary]) -> Dictionary:
	var best := {}
	var best_t := INF
	for area in near:
		var id := int(area.id)
		if on_strip(id, from) and on_strip(id, aim):
			continue
		var c := _core(area)
		var t := _first_within(from, aim - from, c[0], c[1], _edge(area) + margin - 0.03)
		if t >= 0.0 and t < best_t:
			best = area
			best_t = t
	return best


## How the finished bridge `br` serves the way from -> aim: {"to": the point to go to, "on": he is on it, or at its end}; {} when it does not lie between them.
func _over_deck(br: Dictionary, from: Vector2, aim: Vector2, margin: float) -> Dictionary:
	var a: Vector2 = br.a
	var b: Vector2 = br.b
	var d := (b - a).normalized()
	var side := Vector2(-d.y, d.x)
	var mid := (a + b) * 0.5
	var ahead := (aim - mid).dot(d) >= 0.0
	var here := (from - mid).dot(d)
	var on := Geometry2D.get_closest_point_to_segment(from, a, b).distance_to(from) <= float(br.half)
	if not on and (here >= 0.0) == ahead:
		return {}
	var file := side * clampf(margin - KEEP_PAST - 0.3, -0.45, 0.45)  # (those who go by the bridge keep their files on it)
	var past := 0.6
	if on:
		return {"to": (b + d * (past + margin) if ahead else a - d * (past + margin)) + file, "on": true}
	var gate := (a - d * past if ahead else b + d * past) + file
	if from.distance_to(gate) <= 0.35:
		return {"to": (a if ahead else b) + file, "on": true}
	return {"to": gate, "on": false}


## Which way round the hole is the shorter from `from` to `goal`: 1 or -1.
static func _shorter_hand(from: Vector2, goal: Vector2, q: Vector2, out: Vector2, c: PackedVector2Array) -> int:
	if c[0].distance_squared_to(c[1]) > 0.01:
		var by_a := from.distance_to(c[0]) + c[0].distance_to(goal)
		var by_b := from.distance_to(c[1]) + c[1].distance_to(goal)
		var end := (c[0] if by_a <= by_b else c[1]) - from
		var turn := out.rotated(PI * 0.5).dot(end)
		if absf(turn) > 0.01:
			return 1 if turn > 0.0 else -1
	return 1 if out.cross(goal - q) >= 0.0 else -1


## Whether a man can set his foot on `to`: open ground, but for the hazards themselves; one who stands where nobody could walk (the camp's tents) goes on as he likes.
func _ground(from: Vector2, to: Vector2) -> bool:
	return _grid == null or _grid.open_ground(to) or not _grid.open_ground(from)


## Whether a man on his way to `aim` may step from -> to: as _ground(), and into the water when his place itself lies in it (the ranks of a wide line stand where nobody walks).
func ground_leads(from: Vector2, to: Vector2, aim: Vector2) -> bool:
	return _ground(from, to) or not _grid.open_ground(aim)


func _clear_but(p: Vector2, margin: float, near: Array[Dictionary], id: int) -> bool:
	for area in near:
		if int(area.id) == id:
			continue
		var c := _core(area)
		if _gap(p, c[0], c[1]) < _edge(area) + minf(margin, KEEP_PAST) and not on_strip(int(area.id), p):
			return false
	return true


## A route over the grid with every hazard blocked (fire dear): empty when there is none. B2 judges its length against DETOUR_MAX.
func detour(from: Vector2, to: Vector2) -> PackedVector2Array:
	if _grid == null:
		return PackedVector2Array()
	return _grid.path(from, to)


## Whether a hazard lies across the straight way and no route goes round it.
func closed(from: Vector2, to: Vector2) -> bool:
	return not blocks(from, to, 0.0).is_empty() and detour(from, to).is_empty()


## Whether hazard `id` is in force now.
func has(id: int) -> bool:
	return _known.has(id)


## The hazard `id`'s area (a copy), {} when it is not in force.
func area_of(id: int) -> Dictionary:
	return (_known[id] as Dictionary).duplicate() if _known.has(id) else {}


## A bridge stands over hazard `id` along a-b, `half` either side of the line: the walk grid opens that strip of the hazard, its node spares whoever stands within `half` of the
## line (the open cells, the drawn deck and the spared ground are one width), and a point there is no hit for blocks(). `done` false: the planks laid so far (the strip grows as they
## are laid; bridged_ids() counts only a finished bridge). False when the hazard is not in force.
func bridge(id: int, a: Vector2, b: Vector2, half: float, done := true) -> bool:
	if not _known.has(id):
		return false
	_bridges[id] = {"a": a, "b": b, "half": half, "cover": half, "done": done}
	stamp += 1
	_mark(_known[id])
	var node: Variant = _nodes.get(id)
	if node != null and is_instance_valid(node) and "bridged" in node:
		node.set(&"bridged", Callable(self, &"_strip_at").bind(id))
	return true


## The bridge over `id` is gone (broken, abandoned): the strip is hazard ground again, and whoever still stands on it falls at the node's next look.
func unbridge(id: int) -> void:
	if not _bridges.has(id):
		return
	_bridges.erase(id)
	stamp += 1
	var node: Variant = _nodes.get(id)
	if node != null and is_instance_valid(node) and "bridged" in node:
		node.set(&"bridged", Callable())
	if _known.has(id):
		_mark(_known[id])


## The node that answers hazard `id` (the pit or the crack), null when there is none.
func node_of(id: int) -> Node2D:
	var n: Variant = _nodes.get(id)
	return n as Node2D if n != null and is_instance_valid(n) else null


## The ids of the hazards a finished bridge stands over now, sorted.
func bridged_ids() -> Array:
	var out := []
	for id: int in _bridges.keys():
		if bool((_bridges[id] as Dictionary).done):
			out.append(id)
	out.sort()
	return out


## Whether `g` stands on the strip of the bridge over hazard `id`.
func on_strip(id: int, g: Vector2) -> bool:
	if not _bridges.has(id):
		return false
	var br: Dictionary = _bridges[id]
	return Geometry2D.get_closest_point_to_segment(g, br.a, br.b).distance_to(g) <= float(br.cover)


func _strip_at(g: Vector2, id: int) -> bool:
	return on_strip(id, g)
