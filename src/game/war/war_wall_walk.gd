class_name WarWallWalk
extends RefCounted
## The wall walk (Crusade War 3 spec 5.1, CW3-17): the strip of the curtain beside and above the gate where every archer of ours stands. A pure table of slots: two ranks
## (FRONT_X, BACK_X: the siege tower's load numbers, WarTower.SLOT_XS) at y +-3 to +-11 in steps of one on both sides of the gate, clear of the wall towers' front corners
## (TOWER_Y). The figures on it are set down and never pathed (the wall is solid in the WalkGrid); a move along it is the director's glide at DECK_PACE. The walk is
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
## The walk itself runs on past the last slot to the next wall tower's corner: room to press together in.
const Y_END := 13.0
## A docked tower on a full wall presses the archers near it together along the walk: as near as this to each other, and no nearer than LOAD_CLEAR to the places its load lands on (the nearest of them
## stand within DECK_REACH of it and fight it).
const PRESSED := 0.45
const LOAD_CLEAR := 1.0
## A slot this close to a wall tower's front corner is not used (a tower's footing is no place to stand).
const TOWER_CLEAR := 0.6
## Where along the walk (y) a place is left free: the towers' front corners of the wall the walk was made for. The walk of today's wall is paved there too
## (WarCurtain), but the men stand as the battle was proven.
const TOWER_Y: Array[float] = [-4.4, 6.8, -14.0, 14.0, -22.6, 24.6]
## Where our reserve archers stand (Crusade War 4, ranks only): open ground behind the gate, off its lane (the gate's opening is y -2 to 2).
const RESERVE := Vector2(41.0, 7.0)
## Crusade War 4 (A4): where an archer of the reserve comes up onto the walk, behind the curtain: two stairs on each side of the gate, one at the gatehouse (between the gate's opening and the first slot)
## and one past the last slot (short of the next wall tower). From either, every slot of its side is within 6 units (8 s at DECK_PACE).
const STAIRS: Array[Vector2] = [Vector2(BACK_X, -2.4), Vector2(BACK_X, -12.0), Vector2(BACK_X, 2.4), Vector2(BACK_X, 12.0)]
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


## The stairs nearest `slot` on its own side of the gate (the gate's opening is no walk to cross).
static func stairs_for(slot: Vector2) -> Vector2:
	var best := STAIRS[0]
	var best_d := INF
	for s in STAIRS:
		if (s.y < 0.0) != (slot.y < 0.0):
			continue
		var d := s.distance_to(slot)
		if d < best_d:
			best_d = d
			best = s
	return best


static func _near_tower(y: float) -> bool:
	for ty: float in TOWER_Y:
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


## Whether a ground point is on the walk (a slot, the strip between slots, the end of the walk).
static func on_walk(at: Vector2) -> bool:
	return at.x >= FRONT_X - 0.3 and at.x <= BACK_X + 0.3 and absf(at.y) >= Y_FIRST - 0.5 and absf(at.y) <= Y_END + 0.3


## A tower docked at `dock` takes the walk's slots within GIVE_WAY of it (and the load's own places): every slot in `taken` that lies there moves to the nearest free slot
## toward the gate on its side (the front rank first, the back rank when the front is full; a full side sends it to the nearest free slot clear of the dock on his own side). Returns {old slot: new slot} for the slots that move.
## Where the free slots do not suffice (the Great Host's wall is full), the men of that rank press together along the walk (`_press`). Deterministic: the slots nearest the gate move first.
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
	for side in [-1, 1]:
		for x: float in [FRONT_X, BACK_X]:
			for s in movers:
				if not out.has(s) and side_of(s.y) == side and is_equal_approx(s.x, x):
					_press(out, taken, side, x, dock)
					break
	return out


## The men of one rank on one side of the gate make room for the load where no slot is free: in the order they stand, so nobody walks through another, those on the gate's side of the dock close up toward the
## gate and the others toward the walk's far end, each to the place nearest his own. `out` gets their moves. More men than the walk has places for (a dock hard by the gate) stay where they are.
static func _press(out: Dictionary, taken: Array[Vector2], side: int, x: float, dock: Vector2) -> void:
	var men: Array[Vector2] = []  # their slots as they were
	for s in taken:
		var now: Vector2 = out.get(s, s)
		if side_of(now.y) == side and is_equal_approx(now.x, x):
			men.append(s)
	men.sort_custom(func(a: Vector2, b: Vector2) -> bool: return absf((out.get(a, a) as Vector2).y) < absf((out.get(b, b) as Vector2).y))
	var far := dock.y * float(side)  # how far along this side the dock stands
	var half := float(WarTower.SLOT_DYS.max()) + LOAD_CLEAR
	var gateward := PackedFloat32Array()
	var outward := PackedFloat32Array()
	if far + half <= Y_END and not _near_tower((far + half) * float(side)):
		outward.append(far + half)
	var y := Y_FIRST
	while y <= Y_END + 0.001:
		if not _near_tower(y * float(side)):
			if y <= far - half - PRESSED + 0.001:
				gateward.append(y)
			elif y >= far + half + PRESSED - 0.001:
				outward.append(y)
		y += 0.5
	if far - half >= Y_FIRST and not _near_tower((far - half) * float(side)):
		gateward.append(far - half)
	if men.size() > gateward.size() + outward.size():
		return
	var n := 0  # how many go toward the gate
	for s in men:
		n += 1 if absf((out.get(s, s) as Vector2).y) < far else 0
	n = clampi(n, men.size() - outward.size(), gateward.size())
	var hi := gateward.size() - 1
	for k in range(n - 1, -1, -1):
		var at := _nearest_place(gateward, k, hi, absf((out.get(men[k], men[k]) as Vector2).y))
		_send(out, men[k], Vector2(x, gateward[at] * float(side)))
		hi = at - 1
	var lo := 0
	for k in range(n, men.size()):
		var at := _nearest_place(outward, lo, outward.size() - (men.size() - k), absf((out.get(men[k], men[k]) as Vector2).y))
		_send(out, men[k], Vector2(x, outward[at] * float(side)))
		lo = at + 1


static func _nearest_place(places: PackedFloat32Array, from: int, to: int, y: float) -> int:
	var best := from
	for i in range(from, to + 1):
		if absf(places[i] - y) < absf(places[best] - y) - 0.0001:
			best = i
	return best


static func _send(out: Dictionary, from: Vector2, to: Vector2) -> void:
	if from.is_equal_approx(to):
		out.erase(from)
	else:
		out[from] = to


static func _in_the_way(s: Vector2, dock: Vector2) -> bool:
	if absf(s.y - dock.y) <= GIVE_WAY:
		return true
	for i in WarTower.LOAD_SIZE:
		if WarTower.wall_slot(i, dock).distance_to(s) < 0.05:
			return true
	return false
