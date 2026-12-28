class_name WarElbows
extends RefCounted
## Room for horses (Crusade War, the climax): the places a mounted body's fighters take before the foes they strike, so that no horse stands in another. Each has a foe of his own and stands a blade's length before him, ROOM
## from every other of them, along the front and round its ends; those for whom there is no room wait behind the ones who fight, as far apart. Pure: points in, points out; no node, no random number. WarSquad.elbows asks it at
## each look and sends its men there.

## Between two of them. (Their wedge has 1.2 across and 1.1 back.)
const ROOM := 1.1
## Nearer than this two of them are drawn apart, whatever they are doing.
const KEEP := 1.0
## Nobody goes to a place past one who stands, if the straight way there leads nearer by him than this.
const PASS := 0.85
## How far before his foe a man stands (a blade reaches 0.45).
const BLADE := 0.4
## A foe so near any of them begins the fight; when none is so near as LEAVE it is over.
const ENGAGE := 3.0
const LEAVE := 5.0
## A man goes no farther than this for a foe of his own: he waits behind those who have one. Only when nobody has one so near do they go for whoever is left.
const SEEK := 4.5
## Beside another foe nearer than this, and not behind him, there is no standing.
const BODY := 0.35
## No more foes than this are looked at, the nearest first.
const MOST := 48
## Who waits stands no nearer to a foe than this: at a blade's length he would look idle.
const APART := 1.0
## Who waits presses to the fight: a step nearer to it is worth going so many steps out of his way (1 / DETOUR).
const DETOUR := 0.25
## Round a foe who stands at the end of a front: this far to either side of straight before him.
const ROUND := 1.2

## Whether they fight now, and the way out of the foes' front, from them to us.
var on := false
var out := Vector2.LEFT
## Man's id -> the ground he stands on, and -> the foe he fights (none: he waits).
var at := {}
var foe := {}
var _way := {}


func clear() -> void:
	on = false
	at.clear()
	foe.clear()
	_way.clear()


## One look. `men` (their ids in `ids`) and `foes` (`foe_ids`; `weights`: a lower one is taken first, whatever the way) are where they stand now; `front` is the way out of the foes' front.
func look(ids: PackedInt64Array, men: PackedVector2Array, foe_ids: PackedInt64Array, foes: PackedVector2Array, weights: PackedInt32Array, front: Vector2) -> void:
	var was_at := at
	var was_foe := foe
	var was_way := _way
	at = {}
	foe = {}
	_way = {}
	on = true
	out = front
	var mid := Vector2.ZERO
	for m in men:
		mid += m / float(maxi(men.size(), 1))
	var near := _nearest_first(mid, foes)
	var taken := PackedVector2Array()
	var left: Array[int] = []
	for k in ids.size():
		var j := foe_ids.find(int(was_foe.get(ids[k], 0)))
		if j >= 0:
			var way: Vector2 = was_way[ids[k]]
			var spot := foes[j] + way * BLADE
			if _room(spot, taken, KEEP) and _open(j, way, foes, near) and men[k].distance_to(spot) <= SEEK + 1.0 and _passes(men[k], spot, taken):
				_give(ids[k], spot, foe_ids[j], way)
				taken.append(spot)
				continue
		left.append(k)
	if left.is_empty():
		return
	var spots := PackedVector2Array()
	var spot_foe := PackedInt32Array()
	var ways := PackedVector2Array()
	for j in near:
		for way: Vector2 in [out, out.rotated(ROUND), out.rotated(-ROUND)]:
			var spot := foes[j] + way * BLADE
			if _room(spot, taken, ROOM) and _open(j, way, foes, near):
				spots.append(spot)
				spot_foe.append(j)
				ways.append(way)
	for reach: float in [SEEK, INF]:
		if reach == INF and not taken.is_empty():
			break
		var ways_there: Array[Vector3] = []  # (how far, whose, where: the shortest way of all is given first, so that no two cross)
		for k in left:
			for c in spots.size():
				var d := men[k].distance_to(spots[c])
				if d <= reach:
					ways_there.append(Vector3(d + float(weights[spot_foe[c]]) * 100.0, float(k), float(c)))
		ways_there.sort()
		for row in ways_there:
			var k := int(row.y)
			var c := int(row.z)
			if not at.has(ids[k]) and _room(spots[c], taken, ROOM) and (reach == INF or _passes(men[k], spots[c], taken)):
				_give(ids[k], spots[c], foe_ids[spot_foe[c]], ways[c])
				taken.append(spots[c])
	# Those who wait stand close round the ones who fight, not one behind the other. One who has a place keeps it while it is behind somebody and in that press; then whoever is nearest the front chooses first,
	# so that nobody has to go through those before him.
	var waits: Array[Vector2] = []  # (how far from the front, whose)
	var fights := taken.duplicate()
	var press := sqrt(0.55 * float(left.size())) * ROOM + ROOM  # (half a disc of them, each on 0.87 of ROOM squared, and one place more)
	for k in left:
		if at.has(ids[k]):
			continue
		var old: Vector2 = was_at.get(ids[k], Vector2.INF)
		if not was_foe.has(ids[k]) and old != Vector2.INF and _room(old, taken, ROOM * 0.98) and not _room(old, taken, ROOM * 1.2) and (fights.is_empty() or _far(old, fights) <= press) and _clear(old, foes, near):
			at[ids[k]] = old
			taken.append(old)
			continue
		waits.append(Vector2(_far(men[k], fights), float(k)))
	waits.sort()
	for row in waits:
		var k := int(row.y)
		at[ids[k]] = _behind(men[k], taken, fights, foes, near)
		taken.append(at[ids[k]])


## How far back from `from`, against `out`, the last of them stands.
func depth(from: Vector2) -> float:
	var most := 0.0
	for id: int in at:
		most = maxf(most, ((at[id] as Vector2) - from).dot(out))
	return most


func _give(id: int, spot: Vector2, foe_id: int, way: Vector2) -> void:
	at[id] = spot
	foe[id] = foe_id
	_way[id] = way


## The place behind one of `taken`, ROOM from all of them, that is nearest to `fights` (the places of those who fight; the way there counts DETOUR as much) and that he can get to; else he stays where he is, if he has room
## there; else the best of those places, whoever stands between.
func _behind(from: Vector2, taken: PackedVector2Array, fights: PackedVector2Array, foes: PackedVector2Array, near: PackedInt32Array) -> Vector2:
	var best := from
	var best_d := INF
	var any := from
	var any_d := INF
	var side := Vector2(-out.y, out.x)
	for s in taken:
		for off: Vector2 in [out * ROOM, out * ROOM * 0.87 + side * ROOM * 0.5, out * ROOM * 0.87 - side * ROOM * 0.5, out * ROOM * 0.5 + side * ROOM * 0.87, out * ROOM * 0.5 - side * ROOM * 0.87]:
			var spot := s + off * 1.01
			var d := (0.0 if fights.is_empty() else _far(spot, fights)) + from.distance_to(spot) * DETOUR
			if d >= best_d or not _room(spot, taken, ROOM) or not _clear(spot, foes, near):
				continue
			if d < any_d:
				any = spot
				any_d = d
			if _passes(from, spot, taken):
				best = spot
				best_d = d
	return best if best_d < INF or _room(from, taken, KEEP) else any


## From `at` to the nearest of `front`.
static func _far(at: Vector2, front: PackedVector2Array) -> float:
	var out := INF
	for f in front:
		out = minf(out, at.distance_to(f))
	return out


static func _room(spot: Vector2, taken: PackedVector2Array, room: float) -> bool:
	for t in taken:
		if t.distance_squared_to(spot) < room * room - 0.0001:
			return false
	return true


## Whether the straight way from `a` to `b` leads by all of `taken` with PASS between (one he already stands so near to does not hold him, if he goes away from him).
static func _passes(a: Vector2, b: Vector2, taken: PackedVector2Array) -> bool:
	var way := b - a
	var len2 := way.length_squared()
	if len2 < 0.01:
		return true
	for t in taken:
		var u := clampf((t - a).dot(way) / len2, 0.0, 1.0)
		if u > 0.0 and t.distance_squared_to(a + way * u) < PASS * PASS:
			return false
	return true


## Whether no foe stands within APART of `spot`.
static func _clear(spot: Vector2, foes: PackedVector2Array, near: PackedInt32Array) -> bool:
	for j in near:
		if foes[j].distance_squared_to(spot) < APART * APART:
			return false
	return true


## Whether the ground before foe `j`, on the side `way`, is open: no other of them stands there.
static func _open(j: int, way: Vector2, foes: PackedVector2Array, near: PackedInt32Array) -> bool:
	var spot := foes[j] + way * BLADE
	for i in near:
		if i == j:
			continue
		var off := foes[i] - spot
		if off.dot(way) > -0.1 and absf(off.cross(way)) < BODY and off.dot(way) < 1.0:
			return false
	return true


static func _nearest_first(mid: Vector2, foes: PackedVector2Array) -> PackedInt32Array:
	var order: Array[int] = []
	for j in foes.size():
		order.append(j)
	order.sort_custom(func(a: int, b: int) -> bool:
		var da := foes[a].distance_squared_to(mid)
		var db := foes[b].distance_squared_to(mid)
		return da < db if da != db else a < b)
	return PackedInt32Array(order.slice(0, MOST))
