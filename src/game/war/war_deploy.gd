class_name WarDeploy
extends RefCounted
## The deploy's data (Crusade War 2 spec 4.2, 4.3; CW2-6 to CW2-11): pure and static, no node, no RNG. Where our blocks stand at each of the three
## positions (the gate, the ford, the hill), where Halcyon's host marches to meet them, where the three field works go, what each position and work
## costs and gives, and the verbs-only words the Deploy panel shows. GATE answers exactly the numbers the director hard-coded before (the GATE
## invariant: a default deploy leaves every crusade reference as it was).
##
## A row of our blocks is placed by place(): `centre + side * lerp(-span, span, t)`, `side` the row's across axis (the facing turned a quarter), so
## the gate's rows are today's `Vector2(LINE_X + back, lerp(-9, 9, ...))` to the last bit.

const AT: Array[String] = ["gate", "ford", "hill"]
const DEFAULT := {"at": "gate", "works": {}}
## work -> {faith (price each), most (how many may be bought)}.
const WORKS := {"stakes": {"faith": 10, "most": 1}, "oil": {"faith": 8, "most": 2}, "barricade": {"faith": 20, "most": 1}}

## GATE: today's line (CrusadeDirector.LINE_X and its offsets).
const GATE_LINE_X := 31.0
## Crusade War 3 (CW3-9): the veterans are the centre of the front rank, half a step before the spears beside them and behind them (was 1.8, a shield rank before the line). Small enough that a foe
## one reach before the veterans is still within a spear's leash and reach at the line's ends.
const VET_FRONT := 0.3
const BRAWLERS_BACK := 2.5
const PROPHET_BACK := 3.0
## How far short of our front rank Halcyon's host stands (CrusadeDirector.HOST_STANDS_SHORT).
const HOST_STANDS_SHORT := 3.5
## FORD: the line's distance east of the stream's east bank; HILL: the line, on the hill's south crest (Crusade War 3, CW3-19: the archers no longer stand here, they are on the wall).
const FORD_LINE := 2.5
const HILL_LINE := Vector2(9.0, -12.6)
## The perks (tune). Wade and uphill paces and the wade blow are shares of the foe's own; `UPHILL_BLOW` is what every Halcyon blow at a figure on the hill keeps (was bolts only).
const WADE_PACE := 0.45
const WADE_BLOW := 0.5
const UPHILL_BLOW := 0.5
const UPHILL_PACE := 0.55
## CW3 fix wave: what a figure of ours on the hill's crest multiplies his own blow by (our favour only; no Halcyon number is lowered for it).
const CREST_BLOW := 1.5
## CW3 fix wave: a stone that lands on a figure of ours on the crest hurts him this share (the rise and the ground; the stone's own number is unchanged).
const CREST_COVER := 0.5
## Crusade War 3 (CW3-18, CW3-22): the wall archers reach this much farther than their unit row (at every position); a bolt at a figure on the wall walk keeps WALL_COVER (the merlons);
## Halcyon's crossbows stand at FLANK_SHOT at the gate, beside the line's two ends, and shoot the wall archers first.
const WALL_REACH_BONUS := 3.0
const WALL_COVER := 0.6
const FLANK_SHOT: Array[Vector2] = [Vector2(31.5, -12.8), Vector2(31.5, 12.8)]
## The works (tune).
const STAKES_LEN := 6.0
const STAKES_AHEAD := 2.5
const BARRICADE_LEN := 5.0
## The tower's dock at the wall (WarTower, Task 4; moved to the plain curtain, CW2-T6p) and the gate's second oil pot, DOCK_POT_BACK in front of it (on the grass, not under the tower, clear of the load on the wall walk:
## the pot is inside the tower's burn reach OIL_R 2.5 but its fire does not reach the wall, CW2-T6a).
const TOWER_DOCK := Vector2(34.5, -9.2)
const DOCK_POT_BACK := 2.2
const DOCK_POT := Vector2(34.5 - DOCK_POT_BACK, -9.2)
## The barricade and the oil pots stand where the road runs through this x (the stretch every engine path shares), per position.
const BARRICADE_X := {"gate": 14.0, "ford": -13.5, "hill": 10.0}
const OIL_X := {"gate": [24.0], "hill": [7.0, 13.0]}


static func _clean(at: String) -> String:
	return at if at in AT else "gate"


## A clamped copy of `d`: a known position (else gate), only the known works, each between 0 and its most (a non-number is 0), none of zero.
static func valid(d: Dictionary) -> Dictionary:
	var out := {"at": _clean(str(d.get("at", "gate"))), "works": {}}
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


## The Faith the works of `d` cost (the position is free).
static func price(d: Dictionary) -> int:
	var v := valid(d)
	var sum := 0
	for k: String in v.works:
		sum += int(WORKS[k].faith) * int(v.works[k])
	return sum


## Where our blocks stand at `at`. `line`: the shieldwall's centre and `facing`: the way it looks (toward Halcyon); each row is a centre and a
## half-span along the line's across axis: `line_span`, `brawlers`/`brawlers_span` (`archers`/`archers_span` are the wall walk's middle and half length, not a row); `prophet` and `veterans` are single
## spots (the veterans a front rank before the line, so `veterans` is toward the foe from `line`).
static func anchors(field: WarField, at: String) -> Dictionary:
	var line := Vector2(GATE_LINE_X, 0.0)
	var facing := Vector2(-1.0, 0.0)
	var spans := [9.0, 7.0]  # line, brawlers
	match _clean(at):
		"ford":
			line = Vector2(WarField.STREAM_X + WarField.STREAM_W + FORD_LINE, field.ford_y())
			spans = [3.6, 3.2]
		"hill":
			line = HILL_LINE
			facing = Vector2(0.0, 1.0)
			spans = [6.0, 4.0]
	var a := {"at": _clean(at), "line": line, "facing": facing, "line_span": float(spans[0])}
	# CW3-16: the archers stand on the wall walk at every position (WarWallWalk's slots, never a row of the line's rows): `archers` is the walk's middle and `archers_span` its half length along y
	a["archers"] = Vector2(WarWallWalk.FRONT_X, 0.0)
	a["archers_span"] = WarWallWalk.Y_LAST
	a["brawlers"] = line - facing * BRAWLERS_BACK
	a["brawlers_span"] = float(spans[1])
	a["prophet"] = line - facing * PROPHET_BACK
	a["veterans"] = line + facing * VET_FRONT
	return a


## Crusade War 3 (CW3-10): where the flank guard stands, behind each end of our line: `end` 0 or 1 (the row's two ends), `depth` the half-squad's turn at that end (each further one stands FLANK_DEEP back).
const FLANK_SHARE := 0.85
const FLANK_DEEP := 1.6


static func flank_post(a: Dictionary, end: int, depth := 0) -> Vector2:
	var sign := -1.0 if end == 0 else 1.0
	return a.brawlers + side_of(a.facing) * sign * float(a.brawlers_span) * FLANK_SHARE - a.facing * FLANK_DEEP * float(depth)


## The across axis of a row of `facing`: (0, 1) when facing west, so a gate row runs south as its index grows.
static func side_of(facing: Vector2) -> Vector2:
	return Vector2(facing.y, -facing.x)


## Square `k` of `total` of the row `row` ("line", "brawlers") of anchors `a`: today's lerp(-span, span, (k + 0.5) / total) along the row.
static func place(a: Dictionary, row: String, k: int, total: int) -> Vector2:
	var span := float(a["%s_span" % row]) if row != "line" else float(a.line_span)
	var centre: Vector2 = a.line if row == "line" else a[row]
	return centre + side_of(a.facing) * lerpf(-span, span, (float(k) + 0.5) / float(maxi(total, 1)))


## Where Halcyon's host `lane` (0..5, left to right) marches to: the shieldwall's front less HOST_STANDS_SHORT, spread along the line.
static func host_target(field: WarField, at: String, lane: int) -> Vector2:
	var a := anchors(field, at)
	return a.line + a.facing * HOST_STANDS_SHORT + side_of(a.facing) * lerpf(-float(a.line_span), float(a.line_span), (float(lane % 6) + 0.5) / 6.0)


## The works' places at `at`: stakes `PackedVector2Array` of two ends, oil an Array[Vector2] of two pots, barricade a PackedVector2Array of two ends.
static func work_spots(field: WarField, at: String) -> Dictionary:
	var a := anchors(field, at)
	var pos := _clean(at)
	var side := side_of(a.facing)
	# stakes: a row before the line's centre across its front; at the ford it keeps to the crossing's width, off the water
	var ahead := STAKES_AHEAD
	var row_len := STAKES_LEN
	if pos == "ford":
		ahead = 2.0
		row_len = WarField.FORD_W
	var sc: Vector2 = a.line + a.facing * ahead
	var stakes := PackedVector2Array([sc - side * row_len * 0.5, sc + side * row_len * 0.5])
	var road := field.road()
	var oil: Array[Vector2] = []
	match pos:
		"ford":
			var fy := field.ford_y()
			oil = [Vector2(WarField.STREAM_X - 0.5, fy), Vector2(WarField.STREAM_X + WarField.STREAM_W + 0.5, fy)]
		"gate":
			oil = [road_at_x(road, float(OIL_X.gate[0])).point, DOCK_POT]
		"hill":
			oil = [road_at_x(road, float(OIL_X.hill[0])).point, road_at_x(road, float(OIL_X.hill[1])).point]
	var hit := road_at_x(road, float(BARRICADE_X[pos]))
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


## What the position does to the fight (every number a share of the foe's own, or a distance). Every position: `wall_reach` (our wall archers reach this much farther) and `wall_cover`
## (a bolt at a figure on the wall walk keeps this share). Ford: `wade_pace`, `wade_blow` (in the ford rect). Hill: `uphill_blow` (every blow at a figure on the hill keeps this share),
## `uphill_pace` (a foe walking the hill keeps this share of his pace), `crest_blow` (a figure of ours on the hill multiplies his blow by it) and `crest_cover` (a stone on one of ours there keeps this share of its hurt).
static func perks(at: String) -> Dictionary:
	var out := {"wall_reach": WALL_REACH_BONUS, "wall_cover": WALL_COVER}
	match _clean(at):
		"ford":
			out["wade_pace"] = WADE_PACE
			out["wade_blow"] = WADE_BLOW
		"hill":
			out["uphill_blow"] = UPHILL_BLOW
			out["uphill_pace"] = UPHILL_PACE
			out["crest_blow"] = CREST_BLOW
			out["crest_cover"] = CREST_COVER
	return out


## The panel's lines for `at` (verbs only, no power named): {name, gives, costs}. The archers are on the wall at every position (CW3-16), so the words say where they are.
static func words(at: String) -> Dictionary:
	match _clean(at):
		"ford":
			return {"name": "THE FORD",
				"gives": "Stand on the east bank. They cross in a narrow column, wade slowly, and fight weaker in the water.",
				"costs": "The gate is far behind you. The tower lands unopposed, and routed squads run a long way. Your archers stay on the wall, far behind the line."}
		"hill":
			return {"name": "THE HILL",
				"gives": "Stand on the crest: foes climb slowly and fight weaker uphill; your line strikes harder and stones fall softer there.",
				"costs": "The road to the gate lies open beside your line. The tower lands unopposed, and the knights ride straight at you. Your archers stay on the wall, far behind the line."}
	return {"name": "THE GATE",
		"gives": "Archers shoot from the wall over your line.",
		"costs": "They have the whole field to form up in. The first fight comes late."}


## The panel's line for a work: {name, gives}, verbs only.
static func work_words(work: String) -> Dictionary:
	match work:
		"stakes":
			return {"name": "STAKES", "gives": "Slow every foe in the row. A horseman that rides in is hurt and halts."}
		"oil":
			return {"name": "OIL POT", "gives": "Light it with fire from above. It burns the ground and what stands on it."}
		"barricade":
			return {"name": "BARRICADE", "gives": "Slow the crossing. Engines stop and break it before they roll on."}
	return {}
