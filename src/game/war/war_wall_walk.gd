class_name WarWallWalk
extends RefCounted
## The wall walk (Crusade War 3 spec 5.1, CW3-17): the strip of the curtain beside and above the gate where every archer of ours stands. A pure table of slots: two ranks
## (FRONT_X, BACK_X: the siege tower's load numbers, WarTower.SLOT_XS) at y +-3 to +-11 in steps of one on both sides of the gate, clear of the wall towers' front corners
## (WarFieldArt.TOWER_Y). The figures on it are set down and never pathed (the wall is solid in the WalkGrid); a move along it is the director's glide at DECK_PACE. The walk is
## drawn `deck_h(y)` pixels up, above the wall's single sprite.

const FRONT_X := 36.2
const BACK_X := 36.9
const WALK_H := 72.0
## The glide along the walk, ground units a second.
const DECK_PACE := 0.8
## A tower docked at the wall moves the figures within this of its dock along the walk (spec 5.4).
const GIVE_WAY := 2.4
## How far a figure on the walk strikes (the deck melee between the landed load and an archer).
const DECK_REACH := 1.1
const Y_FIRST := 3.0
const Y_LAST := 11.0
## A slot this close to a wall tower's front corner is not used (a tower's footing is no place to stand).
const TOWER_CLEAR := 0.6
## The drawn height of a span of the walk: [y_from, y_to, px] rows, the gatehouse taller than the curtain. Empty: 72 everywhere, until the art's captures give measured rows.
const DECK_H_TABLE: Array = []

static var _slots: Array[Vector2] = []


## Every slot, in the order the archers fill them: the front rank first, then the back; within a rank nearest the gate first, north and south in turn (north first).
## 16 front and 16 back.
static func slots() -> Array[Vector2]:
	if _slots.is_empty():
		for x in [FRONT_X, BACK_X]:
			var north: Array[float] = []
			var south: Array[float] = []
			var y := Y_FIRST
			while y <= Y_LAST + 0.001:
				if not _near_tower(y):
					south.append(y)
				if not _near_tower(-y):
					north.append(-y)
				y += 1.0
			var i := 0
			while i < north.size() or i < south.size():
				if i < north.size():
					_slots.append(Vector2(x, north[i]))
				if i < south.size():
					_slots.append(Vector2(x, south[i]))
				i += 1
	return _slots.duplicate()


static func _near_tower(y: float) -> bool:
	for ty: float in WarFieldArt.TOWER_Y:
		if absf(y - ty) < TOWER_CLEAR - 0.001:
			return true
	return false


## -1: the gate's north side (y below 0), 1: its south side.
static func side_of(y: float) -> int:
	return -1 if y < 0.0 else 1


## How many pixels up the walk is drawn at ground y (72 unless the table says otherwise).
static func deck_h(y: float) -> float:
	for row: Array in DECK_H_TABLE:
		if y >= float(row[0]) and y <= float(row[1]):
			return float(row[2])
	return WALK_H


## Whether a ground point is on the walk (a slot or the strip between slots).
static func on_walk(at: Vector2) -> bool:
	return at.x >= FRONT_X - 0.3 and at.x <= BACK_X + 0.3 and absf(at.y) >= Y_FIRST - 0.5 and absf(at.y) <= Y_LAST + 0.5


## A tower docked at `dock` takes the walk's slots within GIVE_WAY of it (and the load's own places): every slot in `taken` that lies there moves to the nearest free slot
## toward the gate on its side (the front rank first, the back rank when the front is full; a full side sends it to the nearest free slot clear of the dock on his own side). Returns {old slot: new slot} for the slots that move; a slot with nowhere to go
## stays out of it. Deterministic: the slots nearest the gate move first.
static func give_way(taken: Array[Vector2], dock: Vector2) -> Dictionary:
	var out := {}
	var used := {}
	for s in taken:
		used[s] = true
	var movers: Array[Vector2] = []
	for s in taken:
		if _in_the_way(s, dock):
			movers.append(s)
	movers.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return absf(a.y) < absf(b.y) or (is_equal_approx(absf(a.y), absf(b.y)) and (a.x < b.x or (is_equal_approx(a.x, b.x) and a.y < b.y))))
	var all := slots()
	for s in movers:
		var best := Vector2.INF
		var best_d := INF
		var best_rank := 9
		for c in all:
			if used.has(c) or _in_the_way(c, dock) or side_of(c.y) != side_of(s.y) or absf(c.y) >= absf(s.y):
				continue
			var rank := 0 if is_equal_approx(c.x, FRONT_X) else 1
			var d := c.distance_to(s)
			if rank < best_rank or (rank == best_rank and d < best_d - 0.0001):
				best_rank = rank
				best_d = d
				best = c
		if best == Vector2.INF:  # that side is full toward the gate: the nearest free slot on his own side clear of the dock (never across the gate: the glide would cross the dock, and his squad is that side's)
			for c in all:
				if used.has(c) or _in_the_way(c, dock) or side_of(c.y) != side_of(s.y):
					continue
				var d := c.distance_to(s)
				if d < best_d - 0.0001:
					best_d = d
					best = c
		if best != Vector2.INF:
			out[s] = best
			used[best] = true
			used.erase(s)
	return out


static func _in_the_way(s: Vector2, dock: Vector2) -> bool:
	if absf(s.y - dock.y) <= GIVE_WAY:
		return true
	for i in WarTower.LOAD_SIZE:
		if WarTower.wall_slot(i, dock).distance_to(s) < 0.05:
			return true
	return false
