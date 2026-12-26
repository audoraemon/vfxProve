class_name WarDeploy
extends RefCounted
## The deploy's data (Crusade War 2 spec 4.2, 4.3; The Battle Line spec 6): pure and static, no node, no RNG. Our army always stands before the gate and faces Halcyon's camp: where our squads
## stand, where Halcyon's host marches to meet them, where the three field works go, what the wall gives. (Where along the line each company stands: WarBattleLine.companies.)

const DEFAULT := {"works": {}}
## work -> {most (how many may be laid)}. (Crusade War 4: no price; the captains lay the works for nothing.)
const WORKS := {"stakes": {"most": 1}, "oil": {"most": 2}, "barricade": {"most": 1}}

## The line's home (x), before the gate.
const GATE_LINE_X := 28.0
## The reserve's two posts stand this far behind the line and this far to each side of its middle; the Prophet this far behind.
const RESERVE_BACK := 3.0
const RESERVE_SIDE := 3.5
const PROPHET_BACK := 3.0
## How far short of our front rank Halcyon's host stands (CrusadeDirector.HOST_STANDS_SHORT).
const HOST_STANDS_SHORT := 3.5
## Crusade War 3 (CW3-18, CW3-22): the wall archers reach this much farther than their unit row; a bolt at a figure on the wall walk keeps WALL_COVER (the merlons);
## Halcyon's crossbows stand at FLANK_SHOT, beside the line's two ends, and shoot the wall archers first.
const WALL_REACH_BONUS := 5.0
const WALL_COVER := 0.6
const FLANK_SHOT: Array[Vector2] = [Vector2(31.5, -12.8), Vector2(31.5, 12.8)]
## The works (tune): out in front, past the farthest place the line steps to.
const STAKES_LEN := 6.0
const STAKES_AHEAD := 5.0
const BARRICADE_LEN := 5.0
## The tower's dock at the wall (WarTower, Task 4; moved to the plain curtain, CW2-T6p) and the gate's second oil pot, DOCK_POT_BACK in front of it (on the grass, not under the tower, clear of the load on the wall walk:
## the pot is inside the tower's burn reach OIL_R 2.5 but its fire does not reach the wall, CW2-T6a).
const TOWER_DOCK := Vector2(34.5, -9.2)
const DOCK_POT_BACK := 2.2
const DOCK_POT := Vector2(34.5 - DOCK_POT_BACK, -9.2)
## The barricade and the road's oil pot stand where the road runs through this x (the stretch every engine path shares).
const BARRICADE_X := 14.0
const OIL_X := 20.5


## A clamped copy of `d`: only the known works, each between 0 and its most (a non-number is 0), none of zero. Any other key (an old save's or outcome's "at") is dropped.
static func valid(d: Dictionary) -> Dictionary:
	var out := {"works": {}}
	var w: Variant = d.get("works", {})
	if w is Dictionary:
		for k: String in WORKS:
			var n := 0
			if (w as Dictionary).has(k):
				var v: Variant = (w as Dictionary)[k]
				if v is int or v is float:
					n = clampi(int(v), 0, int(WORKS[k].most))
			if n > 0:
				out.works[k] = n
	return out


## Where our squads stand. `line`: the shieldwall's centre and `facing`: the way it looks (toward Halcyon), `line_span` the half-span along the line's across axis; `veterans` is the line's centre
## (their row is the front row); `prophet` behind it; `reserve` the two halves' posts, left (+side_of(facing)) first; `archers`/`archers_span` the wall walk's middle and half length.
static func anchors(field: WarField) -> Dictionary:
	var line := Vector2(GATE_LINE_X, 0.0)
	var facing := Vector2(-1.0, 0.0)
	var a := {"line": line, "facing": facing, "line_span": 9.0}
	# CW3-16: the archers stand on the wall walk (WarWallWalk's slots, never a row of the line's rows)
	a["archers"] = Vector2(WarWallWalk.FRONT_X, 0.0)
	a["archers_span"] = WarWallWalk.Y_LAST
	var back := line - facing * RESERVE_BACK
	var side := side_of(facing) * RESERVE_SIDE
	a["reserve"] = [back + side, back - side]
	a["prophet"] = line - facing * PROPHET_BACK
	a["veterans"] = line
	return a


## Crusade War 3 (CW3-10): where the flank guard stands, at the reserve's posts: `end` 0 the right one, 1 the left (as the row's two ends); `depth` the half-squad's turn at that end (each
## further one stands FLANK_DEEP back).
const FLANK_DEEP := 1.6


static func flank_post(a: Dictionary, end: int, depth := 0) -> Vector2:
	return (a.reserve as Array)[1 - end] - a.facing * FLANK_DEEP * float(depth)


## The across axis of a row of `facing`: (0, 1) when facing west, so a gate row runs south as its index grows.
static func side_of(facing: Vector2) -> Vector2:
	return Vector2(facing.y, -facing.x)


## Where Halcyon's host `lane` (0..5, left to right) marches to: the shieldwall's front less HOST_STANDS_SHORT, spread along the line.
static func host_target(field: WarField, lane: int) -> Vector2:
	var a := anchors(field)
	return a.line + a.facing * HOST_STANDS_SHORT + side_of(a.facing) * lerpf(-float(a.line_span), float(a.line_span), (float(lane % 6) + 0.5) / 6.0)


## The works' places: stakes `PackedVector2Array` of two ends, oil an Array[Vector2] of two pots (the road's and the dock's), barricade a PackedVector2Array of two ends.
static func work_spots(field: WarField) -> Dictionary:
	var a := anchors(field)
	var side := side_of(a.facing)
	# stakes: a row before the line's centre across its front
	var sc: Vector2 = a.line + a.facing * STAKES_AHEAD
	var stakes := PackedVector2Array([sc - side * STAKES_LEN * 0.5, sc + side * STAKES_LEN * 0.5])
	var road := field.road()
	var oil: Array[Vector2] = [road_at_x(road, OIL_X).point, DOCK_POT]
	var hit := road_at_x(road, BARRICADE_X)
	var across := Vector2(-hit.dir.y, hit.dir.x)
	var barricade := PackedVector2Array([hit.point - across * BARRICADE_LEN * 0.5, hit.point + across * BARRICADE_LEN * 0.5])
	return {"stakes": stakes, "oil": oil, "barricade": barricade}


## The first point of polyline `road` at x = `x`: {point, dir (unit, along the road), s (arc length)}.
static func road_at_x(road: PackedVector2Array, x: float) -> Dictionary:
	var s := 0.0
	for i in range(1, road.size()):
		var a := road[i - 1]
		var b := road[i]
		if (a.x - x) * (b.x - x) <= 0.0 and not is_equal_approx(a.x, b.x):
			var t := (x - a.x) / (b.x - a.x)
			var p := a.lerp(b, t)
			return {"point": p, "dir": (b - a).normalized(), "s": s + a.distance_to(p)}
		s += a.distance_to(b)
	return {"point": road[road.size() - 1], "dir": Vector2.RIGHT, "s": s}


## The arc length along `road` of the point nearest `p`.
static func road_s(road: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	var best_s := 0.0
	var s := 0.0
	for i in range(1, road.size()):
		var a := road[i - 1]
		var b := road[i]
		var seg := b - a
		var len2 := seg.length_squared()
		var t := clampf((p - a).dot(seg) / len2, 0.0, 1.0) if len2 > 0.0 else 0.0
		var q := a + seg * t
		var d := q.distance_to(p)
		if d < best:
			best = d
			best_s = s + a.distance_to(q)
		s += a.distance_to(b)
	return best_s


## What the wall gives (every number a share of the foe's own, or a distance): our wall archers reach `wall_reach` farther, and a bolt at a figure on the wall walk keeps `wall_cover` of its hurt.
static func perks() -> Dictionary:
	return {"wall_reach": WALL_REACH_BONUS, "wall_cover": WALL_COVER}
