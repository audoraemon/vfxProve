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
const STAKE_X := 28.2
const STAKE_YS: Array[float] = [-9.4, -6.6, -3.8, 3.8, 6.6, 9.4]
## Torch posts along both lines (visual only; a thin pole a figure passes beside). Halcyon's at the camp's east edge, ours in front of the spear line.
const TORCH_POSTS: Array[Vector2] = [Vector2(-27.4, -12.5), Vector2(-27.4, -6.0), Vector2(-27.4, 6.0), Vector2(-27.4, 12.5),
	Vector2(25.4, -12.4), Vector2(25.4, -8.2), Vector2(25.4, -4.6), Vector2(25.4, 4.6), Vector2(25.4, 8.2), Vector2(25.4, 12.4)]
## A post's flame, in screen pixels off its foot.
const POST_FLAME := Vector2(0.0, -21.0)
## Where the wall's believers stand along its top (ground y, the wall's front x): their count is set in WarCheer.
const WALL_CHEER_Y: Array[float] = [-19.4, -17.2, -9.8, -8.0, 5.0, 9.2, 11.2, 18.8, 21.0]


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
	for f: Dictionary in FIELDS:
		if (f.rect as Rect2).has_point(g):
			return f
	return {}
