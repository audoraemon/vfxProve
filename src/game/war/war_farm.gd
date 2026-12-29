class_name WarFarm
extends RefCounted
## The farmland the War Field lies in (Crusade War polish, lane B): wheat and ploughed fields, hedgerows, stone walls, haystacks, farmsteads and a windmill,
## two of the farmsteads burning, and the torch posts along both lines. Pure data (ground units); the floor paints the fields, WarFieldArt stands the rest.
##
## Where a thing may stand is the rule that keeps the art in step with WalkGrid (as WarFieldScenery's): a standing piece (a farmstead, a haystack, a hedge, a wall)
## is a blocker (WarFarm.solids(), appended to WarFieldCity.blockers()), placed off every road bend, the ford, the knights' flanks, the hill and the
## spear line, so no layout is touched and no route is closed; a field is flat ground (walkable: the lane tramples through it); the windmill stands past
## the map's north edge, where nobody walks; the torch posts are thin poles (visual only, a figure passes beside one).

## Fields: {rect, kind: wheat | plow | stubble | burnt, along: furrows run along "x" or "y"}.
const FIELDS: Array[Dictionary] = [
	{"rect": Rect2(-27.0, -22.8, 12.4, 8.6), "kind": "wheat", "along": "x"},
	{"rect": Rect2(-7.8, -22.8, 7.8, 8.4), "kind": "plow", "along": "x"},
	{"rect": Rect2(17.5, -23.0, 7.2, 5.6), "kind": "wheat", "along": "y"},
	{"rect": Rect2(-27.0, 14.2, 12.4, 8.8), "kind": "wheat", "along": "x"},
	{"rect": Rect2(21.0, 19.2, 4.6, 4.6), "kind": "stubble", "along": "y"},
	{"rect": Rect2(24.6, 10.4, 4.6, 3.2), "kind": "burnt", "along": "x"},
	{"rect": Rect2(-27.0, 8.0, 5.0, 5.0), "kind": "stubble", "along": "y"},
]

## Farmsteads: {set (the atlas name's base), at (the foot), solid (the blocker), burn}. A burning one wears its damaged sprite and flames.
const STEADS: Array[Dictionary] = [
	{"set": "gpt_farmhouse", "at": Vector2(20.6, -14.6), "solid": Rect2(19.4, -15.6, 2.4, 1.6), "burn": false},
	{"set": "barn", "at": Vector2(25.6, -15.4), "solid": Rect2(24.8, -16.2, 1.8, 1.6), "burn": true},
	{"set": "gpt_farmhouse", "at": Vector2(27.6, 15.0), "solid": Rect2(26.4, 14.0, 2.4, 1.6), "burn": true},
	{"set": "barn", "at": Vector2(22.6, 17.2), "solid": Rect2(21.8, 16.4, 1.8, 1.6), "burn": false},
]
## Where a burning steading's flames rise from, in screen pixels off its foot (flames, then the smoke column's root).
const BURN_FLAMES := {
	"gpt_farmhouse": [Vector2(-18.0, -68.0), Vector2(8.0, -78.0), Vector2(30.0, -62.0), Vector2(-34.0, -56.0)],
	"barn": [Vector2(-14.0, -70.0), Vector2(10.0, -76.0), Vector2(30.0, -64.0), Vector2(-30.0, -56.0)],
}
const SMOKE_ROOT := Vector2(0.0, -80.0)

## Haystacks (a blocker each, a metre-wide).
const HAYSTACKS: Array[Vector2] = [Vector2(-18.4, -18.2), Vector2(-16.8, -20.0), Vector2(-22.4, 18.4), Vector2(-20.2, 20.2), Vector2(22.4, -20.2),
	Vector2(-4.6, -19.6)]

## Hedgerows: runs {from, to} along one axis; a bush every HEDGE_STEP, and a thin blocker under each.
const HEDGES: Array[Dictionary] = [
	{"from": Vector2(-27.0, -13.7), "to": Vector2(-21.8, -13.7)},
	{"from": Vector2(-19.2, -13.7), "to": Vector2(-14.8, -13.7)},
	{"from": Vector2(-27.0, 13.5), "to": Vector2(-21.8, 13.5)},
	{"from": Vector2(-19.2, 13.5), "to": Vector2(-14.8, 13.5)},
]
const HEDGE_STEP := 0.95
const HEDGE_W := 0.6
## Stone walls: runs {from, to, axis}; a wall piece every WALL_STEP along it.
const WALLS: Array[Dictionary] = [
	{"from": Vector2(-7.8, -14.0), "to": Vector2(-0.2, -14.0), "axis": "x"},
	{"from": Vector2(-14.5, 14.8), "to": Vector2(-14.5, 22.2), "axis": "y"},
	{"from": Vector2(17.4, -17.2), "to": Vector2(24.2, -17.2), "axis": "x"},
]
const WALL_STEP := 1.75
const WALL_W := 0.5
## The windmill, past the map's north edge behind the hill, and its piece of the tree rows to clear.
const WINDMILL := Vector2(9.0, -25.4)
const WINDMILL_CLEAR := 3.6

## Stakes and barricades in front of our line (x), clear of the road (the gap in the middle): {at}. Visual only, on the ground under every figure.
const STAKE_X := 22.0
const STAKE_YS: Array[float] = [-9.4, -6.6, -3.8, 3.8, 6.6, 9.4]
## Torch posts along both lines (visual only; a thin pole a figure passes beside). Halcyon's at the camp's east edge, ours behind the spear line's rear row.
const TORCH_POSTS: Array[Vector2] = [Vector2(-27.4, -12.5), Vector2(-27.4, -6.0), Vector2(-27.4, 6.0), Vector2(-27.4, 12.5),
	Vector2(30.0, -12.4), Vector2(30.0, -8.2), Vector2(30.0, -4.6), Vector2(30.0, 4.6), Vector2(30.0, 8.2), Vector2(30.0, 12.4)]
## A post's flame, in screen pixels off its foot.
const POST_FLAME := Vector2(0.0, -21.0)
## Where the wall's believers stand along its top (ground y, the wall's front x): their count is set in WarCheer.
const WALL_CHEER_Y: Array[float] = [-19.4, -17.2, -9.8, -8.0, 5.0, 9.2, 11.2, 18.8, 21.0]


## The fields as they lie: on the redesigned land the village (WarVillage) keeps only the north strip of the wheat it stands in.
static func fields() -> Array[Dictionary]:
	if WarLand.old():
		return FIELDS
	var out: Array[Dictionary] = []
	for f: Dictionary in FIELDS:
		out.append({"rect": WarVillage.WHEAT, "kind": f.kind, "along": f.along} if (f.rect as Rect2).encloses(WarVillage.WHEAT) else f)
	return out


## Every blocker the farmland adds (stood on by the art): steadings, haystacks, hedgerows and stone walls.
static func solids() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for s: Dictionary in STEADS:
		out.append(s.solid)
	for h: Vector2 in HAYSTACKS:
		out.append(Rect2(h - Vector2(0.5, 0.5), Vector2(1.0, 1.0)))
	for h: Dictionary in HEDGES:
		out.append(_run_rect(h.from, h.to, HEDGE_W))
	for w: Dictionary in WALLS:
		out.append(_run_rect(w.from, w.to, WALL_W))
	return out


static func _run_rect(a: Vector2, b: Vector2, w: float) -> Rect2:
	if is_equal_approx(a.y, b.y):  # a run along x
		return Rect2(minf(a.x, b.x), a.y - w * 0.5, absf(b.x - a.x), w)
	return Rect2(a.x - w * 0.5, minf(a.y, b.y), w, absf(b.y - a.y))  # along y


## The bushes of a hedgerow run: ground points, one every HEDGE_STEP.
static func hedge_points(h: Dictionary) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var a: Vector2 = h.from
	var b: Vector2 = h.to
	var n := maxi(int(a.distance_to(b) / HEDGE_STEP), 1)
	for i in n + 1:
		out.append(a.lerp(b, float(i) / float(n)))
	return out


## The wall pieces of a stone wall run: ground points where a piece starts.
static func wall_points(w: Dictionary) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var a: Vector2 = w.from
	var b: Vector2 = w.to
	var n := maxi(int(ceilf(a.distance_to(b) / WALL_STEP)), 1)
	for i in n:
		out.append(a.lerp(b, float(i) / float(n)))
	return out


## The burning farmsteads' foot points (smoke columns, night lights).
static func burning() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for s: Dictionary in STEADS:
		if s.burn:
			out.append(s.at)
	return out


## The sprite a steading wears.
static func stead_sprite(s: Dictionary) -> String:
	return "%s_damaged" % s.set if s.burn else String(s.set)


## The field `g` lies in, or {} (kind, rect).
static func field_at(g: Vector2) -> Dictionary:
	for f: Dictionary in fields():
		if (f.rect as Rect2).has_point(g):
			return f
	return {}


# --- the road's side (polish round 2): what the game camera frames from the first second ----------------------------------------------------
# The road is drawn per night (NightVariety), so what lies beside it is measured from the road: crop strips along it and, past them, a rhythm of
# hedges, walls, rocks, fences, a wayside cross and a wagon. All of it is flat or visual-only (never a blocker, never nearer the road than MIN_ROAD),
# so no route is touched and the refs do not move.

## Crop strips beside the road: {x0, x1, side (-1 north, +1 south), d0, d1 (distance from the road), kind}. Furrows run along the road.
const STRIPS: Array[Dictionary] = [
	{"x0": -24.5, "x1": -14.5, "side": -1, "d0": 4.6, "d1": 9.0, "kind": "wheat"},
	{"x0": -24.5, "x1": -14.5, "side": 1, "d0": 4.6, "d1": 8.4, "kind": "plow"},
	{"x0": -6.5, "x1": 2.5, "side": 1, "d0": 4.8, "d1": 8.8, "kind": "wheat"},
	{"x0": -6.5, "x1": 1.0, "side": -1, "d0": 4.6, "d1": 8.0, "kind": "stubble"},
	{"x0": 6.0, "x1": 16.0, "side": 1, "d0": 4.8, "d1": 7.0, "kind": "wheat"},
	{"x0": 19.0, "x1": 25.0, "side": -1, "d0": 4.5, "d1": 8.0, "kind": "burnt"},
	{"x0": 19.0, "x1": 25.0, "side": 1, "d0": 4.6, "d1": 6.8, "kind": "wheat"},
]
## Nothing of the dressing stands nearer the road than this (a figure walks the road and its shoulders).
const MIN_ROAD := 3.3


static func road_y(road: PackedVector2Array, x: float) -> float:
	for i in road.size() - 1:
		var a := road[i]
		var b := road[i + 1]
		if x >= minf(a.x, b.x) and x <= maxf(a.x, b.x) and not is_equal_approx(a.x, b.x):
			return lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
	return road[0].y if x < road[0].x else road[road.size() - 1].y


## How far `g` is from the road (the polyline's nearest point).
static func road_dist(road: PackedVector2Array, g: Vector2) -> float:
	var best := 1.0e9
	for i in road.size() - 1:
		var c := Geometry2D.get_closest_point_to_segment(g, road[i], road[i + 1])
		best = minf(best, g.distance_to(c))
	return best


## The strip `g` lies in and how far inside its edge (<= 0: outside), or {}.
static func strip_at(road: PackedVector2Array, g: Vector2) -> Dictionary:
	for s: Dictionary in STRIPS:
		if g.x < s.x0 or g.x > s.x1:
			continue
		var d := (g.y - road_y(road, g.x)) * float(s.side)
		if d < s.d0 or d > s.d1:
			continue
		return {"strip": s, "edge": minf(minf(g.x - float(s.x0), float(s.x1) - g.x), minf(d - float(s.d0), float(s.d1) - d)), "d": d}
	return {}


## The landmark on the hill: a ruined watchtower (tall, sorted with the figures, visual only).
const HILL_TOWER := Vector2(11.0, -14.6)

## The kinds of cluster, in the order they repeat along the road. {kind, d (from the road), tall}.
const RHYTHM: Array[String] = ["hedge", "cross", "rocks", "fence", "wall", "wagon", "hay", "hedge", "signs", "rocks", "wall", "fence", "ruin", "hedge", "cart", "rocks"]
## A second ring farther out (9 to 13 from the road), phase-shifted, so the middle distance is dressed as well as the shoulders.
const RHYTHM2: Array[String] = ["tree", "hay", "hedge", "tree", "rocks", "wall", "tree", "hedge", "fence", "tree", "hay", "rocks"]
const RHYTHM_D := {"tree": 10.5, "hedge": 5.0, "cross": 3.8, "rocks": 4.6, "fence": 5.6, "wall": 6.2, "wagon": 4.6, "hay": 6.0, "signs": 3.8, "ruin": 8.0, "cart": 5.0}
const FLOWERS := ["flowers_1", "flowers_2", "flowers_3", "flowerbed_1", "flowerbed_2"]
## Sprites that stand tall (their own node, sorted with the figures).
const TALL := ["gpt_wagon", "gpt_waysidecross", "gpt_farmhouse_ruins", "gpt_watchtower_ruins", "gpt_milestone"]


static func _h(a: int, b: int) -> int:
	return TownFloor._hash(a * 7 + 11, b * 13 + 3)


## Whether a piece may stand at `g`: inside the map, off the road's shoulders, the stream, the camps, the wall, the wood and the hill.
static func ok(f: WarField, road: PackedVector2Array, g: Vector2) -> bool:
	if not WarField.MAP.grow(-1.8).has_point(g) or g.x < -25.0 or g.x > 25.6:
		return false
	if road_dist(road, g) < MIN_ROAD:
		return false
	if g.x > WarField.STREAM_X - 0.9 and g.x < WarField.STREAM_X + WarField.STREAM_W + 0.9:
		return false
	if WarField.WOOD.grow(0.6).has_point(g) or WarField.HILL.grow(0.6).has_point(g) or WarField.WALL.has_point(g):
		return false
	for r: Rect2 in f.tents() + f.our_tents():
		if r.grow(1.4).has_point(g):
			return false
	for r: Rect2 in solids():
		if r.grow(0.9).has_point(g):
			return false
	for s: Dictionary in STEADS:
		if (s.at as Vector2).distance_to(g) < 2.6:
			return false
	return true


## The road's dressing for this night's road: [{set, at, tall}], visual only.
static func dressing(f: WarField) -> Array[Dictionary]:
	var road := f.road()
	var out: Array[Dictionary] = []
	var slot := 0
	var x := -24.5
	while x <= 25.0:
		var kind: String = RHYTHM[slot % RHYTHM.size()]
		var h := _h(slot, 5)
		var side := 1 if (slot + h % 3) % 2 == 0 else -1
		var d: float = float(RHYTHM_D.get(kind, 5.0)) + float(h % 7) * 0.12
		var base := Vector2(x, road_y(road, x) + float(side) * d)
		_cluster(out, f, road, kind, base, h, side)
		x += 2.7 + float(h % 9) * 0.1
		slot += 1
	slot = 0
	x = -23.0
	while x <= 25.0:  # the outer ring
		var kind2: String = RHYTHM2[slot % RHYTHM2.size()]
		var h2 := _h(slot + 40, 9)
		var side2 := -1 if (slot + h2 % 3) % 2 == 0 else 1
		var d2: float = (float(RHYTHM_D.get(kind2, 9.5)) if kind2 == "tree" else 9.0) + float(h2 % 7) * 0.3
		_cluster(out, f, road, kind2, Vector2(x, road_y(road, x) + float(side2) * d2), h2, side2)
		x += 3.0 + float(h2 % 9) * 0.12
		slot += 1
	# wildflowers, rocks and shrubs between: the grass is never flat
	var k := 0
	x = -24.8
	while x <= 25.0:
		for side in [-1, 1]:
			var h := _h(k, 17 + side)
			var g := Vector2(x + float(h % 10) * 0.1, road_y(road, x) + float(side) * (MIN_ROAD + 0.2 + float((h / 10) % 100) * 0.11))
			if ok(f, road, g):
				var pick := h % 9
				var set: String = "rock_%d" % (1 + h % 3) if pick == 0 else ("shrub_%d" % (1 + h % 2) if pick == 1 else ("bush_%d" % (1 + h % 3) if pick == 2 else FLOWERS[h % FLOWERS.size()]))
				out.append({"set": set, "at": g, "tall": false})
		x += 0.5
		k += 1
	# trees and thickets in the middle distance (flat layer, 7+ from the road where nobody stands behind one)
	x = -24.0
	k = 0
	while x <= 25.0:
		for side in [-1, 1]:
			var h := _h(k, 61 + side)
			var g := Vector2(x + float(h % 10) * 0.2, road_y(road, x) + float(side) * (7.0 + float((h / 10) % 70) * 0.1))
			if ok(f, road, g):
				var pick := h % 7
				var set: String = "forest_oak_%d" % (1 + h % 3) if pick < 3 else ("forest_pine_%d" % (1 + h % 2) if pick == 3 else ("bush_%d" % (1 + h % 3)))
				out.append({"set": set, "at": g, "tall": false})
		x += 1.7
		k += 1
	if WarField.HILL.has_point(HILL_TOWER):
		out.append({"set": "gpt_watchtower_ruins", "at": HILL_TOWER, "tall": true})
	return out


static func _put(out: Array[Dictionary], f: WarField, road: PackedVector2Array, set: String, g: Vector2) -> void:
	if ok(f, road, g):
		out.append({"set": set, "at": g, "tall": TALL.has(set)})


static func _cluster(out: Array[Dictionary], f: WarField, road: PackedVector2Array, kind: String, b: Vector2, h: int, side: int) -> void:
	match kind:
		"hedge":
			for i in 4:
				_put(out, f, road, "bush_%d" % (1 + (i + h) % 3), b + Vector2(float(i) * HEDGE_STEP, 0.0))
			_put(out, f, road, "flowers_1", b + Vector2(0.5, -0.7 * float(side)))
			_put(out, f, road, "flowers_3", b + Vector2(2.3, -0.7 * float(side)))
		"wall":
			for i in 3:
				_put(out, f, road, "stone_wall_x", b + Vector2(float(i) * WALL_STEP, 0.0))
			_put(out, f, road, "shrub_1", b + Vector2(0.4, 0.9 * float(side)))
		"rocks":
			_put(out, f, road, "rock_1", b)
			_put(out, f, road, "rock_2", b + Vector2(0.9, 0.3))
			_put(out, f, road, "rock_3", b + Vector2(1.7, -0.2))
			_put(out, f, road, "flowers_2", b + Vector2(0.4, 0.8))
			_put(out, f, road, "shrub_2", b + Vector2(2.1, 0.5))
		"fence":
			for i in 8:
				_put(out, f, road, "fence_x", b + Vector2(float(i) * 0.5, 0.0))
			_put(out, f, road, "flowers_1", b + Vector2(1.0, 0.8))
		"hay":
			_put(out, f, road, "haystack", b)
			_put(out, f, road, "haystack", b + Vector2(1.4, 0.6))
			_put(out, f, road, "flowers_2", b + Vector2(0.4, -0.9))
		"wagon":
			_put(out, f, road, "gpt_wagon", b)
			_put(out, f, road, "logs_1", b + Vector2(1.8, 0.4))
		"cross":
			_put(out, f, road, "gpt_waysidecross", b)
			_put(out, f, road, "flowerbed_1", b + Vector2(-0.6, 0.5))
			_put(out, f, road, "flowerbed_2", b + Vector2(0.7, 0.4))
		"signs":
			_put(out, f, road, "signpost", b)
			_put(out, f, road, "gpt_milestone", b + Vector2(1.6, 0.3))
		"ruin":
			_put(out, f, road, "gpt_farmhouse_ruins", b)
			_put(out, f, road, "rock_2", b + Vector2(2.2, 0.6))
		"tree":
			var pine := h % 4 == 0
			_put(out, f, road, ("forest_pine_%d" % (1 + h % 2)) if pine else ("forest_oak_%d" % (1 + h % 3)), b)
			_put(out, f, road, "shrub_1", b + Vector2(0.9, 0.5))
			_put(out, f, road, "flowers_3", b + Vector2(-0.8, 0.7))
		"cart":
			_put(out, f, road, "cart_1", b)
			_put(out, f, road, "haystack", b + Vector2(1.8, 0.3))
