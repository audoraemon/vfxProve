class_name WarFieldDressing
extends RefCounted
## What lies and stands on the War Field besides its camps, farm and edge (Crusade War 3, spec 4.2, CW3-13, CW3-14): an old battlefield and a working
## countryside, so the meadow is never plain. Pure data, a function of the field only (hashes of the place; no draw, no random stream), cached per layout.
## Every piece is {set, at (ground units), flip}. Three layers:
##   - baked: flat things on the ground (shields, spears, helmets, bones, puddles, mud, grass clumps, pebbles, ash), stamped into the ground's bake
##     (WarFieldFloor.DecalPaint); walked over; at most BAKED_MAX;
##   - low: short standing things (stumps, small rocks, reeds on the banks, grave mounds, rails lying down, a dropped standard pole, a log pile), ONE layer
##     under every figure (WarFieldArt &"litter"); walked over; at most LOW_MAX;
##   - tall: broken carts, standing fences, boulders, big bushes, ruined tents, haystacks, lone and dead trees, grave clusters, siege debris, burnt stumps,
##     each its own sorted node; WALKGRID BLOCKERS (solids(), appended to WarFieldCity.blockers()); at most TALL_MAX.
## A piece that fails a clearance is dropped, never a road or a layout moved (CW3-13). Until the art lands every name draws through STAND_IN (CW3-14).

const BAKED_MAX := 600
const LOW_MAX := 160
const TALL_MAX := 24
## The height the spec gives a low piece above its foot (the reed clumps are 16 in the finished art; they stand in the water's edge).
const LOW_PX := 12
## The war litter on the battle lane is this much denser than the meadow's (the lane's own acceptance is raised a little over it, so the sampled ratio clears it).
const LANE_LITTER := 1.6
## Clearances (ground units): a tall piece from every listed path and footprint; a low piece from the road, the ford and the anchors.
const TALL_CLEAR := 0.8
const LOW_ROAD := 0.9
const LOW_SLOT := 0.6
const TALL_SPACING := 2.6
const TALL_LANE := 0.15
const FLANK_SHOT: Array[Vector2] = [Vector2(31.5, -12.8), Vector2(31.5, 12.8)]
## The old stands' strips (see _keep_old_strips): gate, ford, hill. The ford's (no "line") lies OLD_FORD_LINE east of the stream's east bank at the ford.
const OLD_FORD_LINE := 2.5
const OLD_STRIPS: Array[Dictionary] = [
	{"line": Vector2(31.0, 0.0), "facing": Vector2(-1.0, 0.0), "span": 9.0, "back_span": 7.0, "stakes_ahead": 2.5, "stakes_len": 6.0, "barricade_x": 14.0, "oil_x": [24.0]},
	{"facing": Vector2(-1.0, 0.0), "span": 3.6, "back_span": 3.2, "stakes_ahead": 2.0, "stakes_len": WarField.FORD_W, "barricade_x": -13.5, "oil_x": []},
	{"line": Vector2(9.0, -12.6), "facing": Vector2(0.0, 1.0), "span": 6.0, "back_span": 4.0, "stakes_ahead": 2.5, "stakes_len": 6.0, "barricade_x": 10.0, "oil_x": [7.0, 13.0]},
]

## The names the dressing uses and the existing atlas sprite each draws through until its art lands (spec 4.2).
const STAND_IN := {
	"tuft_1": "shrub_1", "tuft_2": "shrub_2", "tuft_3": "flowerbed_1", "tuft_4": "flowerbed_2",
	"stones_1": "flowerbed_1", "stones_2": "flowerbed_2", "stones_3": "flowerbed_1",
	"shield_halcyon_1": "debris_halcyon", "shield_halcyon_2": "debris_halcyon", "shield_ours_1": "debris_ours", "shield_ours_2": "debris_ours",
	"spears_1": "debris_halcyon", "spears_2": "debris_ours", "spears_3": "debris_halcyon",
	"helm_1": "debris_ours", "helm_2": "debris_ours", "bones_1": "debris_halcyon", "bones_2": "debris_halcyon",
	"puddle_1": "flowerbed_2", "puddle_2": "flowerbed_2", "mud_1": "flowerbed_1", "ash_pile": "debris_ours",
	"stump_1": "logs_1", "stump_2": "logs_1", "rock_small_1": "shrub_1", "rock_small_2": "shrub_2",
	"reeds_bank_1": "reeds_1", "reeds_bank_2": "reeds_2", "reeds_bank_3": "reeds_1",
	"grave_mound_1": "flowerbed_1", "grave_mound_2": "flowerbed_2", "fence_down_1": "logs_1", "fence_down_2": "logs_1",
	"standard_pole_down": "dropped_banner_ours", "logs_pile": "logs_1",
	"cart_broken": "cart_1", "cart_overturned": "cart_1", "fence_broken_1": "fence_x", "fence_broken_2": "fence_x", "fence_broken_3": "fence_x",
	"boulder_1": "rock_3", "boulder_2": "rock_3", "boulder_3": "rock_3", "bush_big_1": "bush_1", "bush_big_2": "bush_2", "bush_big_3": "bush_3",
	"tent_ruined_ours": "militia_tent_b", "tent_torn_halcyon": "halcyon_pavilion_a", "haystack_2": "haystack", "haystack_3": "haystack",
	"tree_lone_oak": "forest_oak_1", "tree_dead": "forest_pine_2", "tree_birch": "forest_oak_3", "tree_lone_pine": "forest_pine_1",
	"graves_1": "signpost", "graves_2": "signpost", "graves_3": "signpost",
	"siege_debris_1": "barricade_broken", "siege_debris_2": "barricade_broken", "siege_debris_3": "barricade_broken", "siege_debris_4": "barricade_broken",
	"stump_burnt_1": "logs_1", "stump_burnt_2": "logs_1",
}

## A tall piece's foot (half width, half depth in ground units): its WalkGrid blocker. Small, so a figure never has to go far round one.
const FOOT := {
	"cart_broken": Vector2(1.0, 0.55), "cart_overturned": Vector2(1.0, 0.55),
	"fence_broken_1": Vector2(1.1, 0.25), "fence_broken_2": Vector2(1.1, 0.25), "fence_broken_3": Vector2(1.1, 0.25),
	"boulder_1": Vector2(0.65, 0.45), "boulder_2": Vector2(0.6, 0.45), "boulder_3": Vector2(0.65, 0.4),
	"bush_big_1": Vector2(0.55, 0.4), "bush_big_2": Vector2(0.55, 0.4), "bush_big_3": Vector2(0.5, 0.35),
	"tent_ruined_ours": Vector2(1.1, 0.7), "tent_torn_halcyon": Vector2(1.1, 0.7),
	"haystack_2": Vector2(0.6, 0.45), "haystack_3": Vector2(0.65, 0.45),
	"tree_lone_oak": Vector2(0.35, 0.3), "tree_dead": Vector2(0.3, 0.25), "tree_birch": Vector2(0.3, 0.25), "tree_lone_pine": Vector2(0.3, 0.25),
	"graves_1": Vector2(0.8, 0.5), "graves_2": Vector2(0.8, 0.5), "graves_3": Vector2(0.8, 0.5),
	"siege_debris_1": Vector2(0.8, 0.55), "siege_debris_2": Vector2(0.9, 0.55), "siege_debris_3": Vector2(0.9, 0.55), "siege_debris_4": Vector2(0.9, 0.55),
	"stump_burnt_1": Vector2(0.4, 0.3), "stump_burnt_2": Vector2(0.35, 0.3),
}

const BAKED_SETS := ["tuft_1", "tuft_2", "tuft_3", "tuft_4", "stones_1", "stones_2", "stones_3", "shield_halcyon_1", "shield_halcyon_2", "shield_ours_1",
	"shield_ours_2", "spears_1", "spears_2", "spears_3", "helm_1", "helm_2", "bones_1", "bones_2", "puddle_1", "puddle_2", "mud_1", "ash_pile"]
const LOW_SETS := ["stump_1", "stump_2", "rock_small_1", "rock_small_2", "reeds_bank_1", "reeds_bank_2", "reeds_bank_3", "grave_mound_1", "grave_mound_2",
	"fence_down_1", "fence_down_2", "standard_pole_down", "logs_pile"]

static var _cache := {}
static var _farm: Array[Rect2] = []


static func _h(a: int, b: int, c := 0) -> int:
	var x: int = ((a * 73856093) ^ (b * 19349663) ^ (c * 83492791)) & 0x7fffffff
	x = ((x ^ (x >> 13)) * 1274126177) & 0x7fffffff
	return (x ^ (x >> 16)) % 1000003


## A hash as a number in [0, 1).
static func _r(a: int, b: int, c := 0) -> float:
	return float(_h(a, b, c) % 10000) / 10000.0


## Which layer `n` belongs to: &"baked", &"low", &"tall" ("" for a name the dressing does not know).
static func layer_of(n: String) -> StringName:
	if n in BAKED_SETS:
		return &"baked"
	if n in LOW_SETS:
		return &"low"
	return &"tall" if FOOT.has(n) else &""


static func baked(field: WarField) -> Array[Dictionary]:
	return _layout(field).baked


static func low(field: WarField) -> Array[Dictionary]:
	return _layout(field).low


static func tall(field: WarField) -> Array[Dictionary]:
	return _layout(field).tall


## The tall pieces' foot rects, in the same order as tall(): the WalkGrid blockers.
static func solids(field: WarField) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for d: Dictionary in tall(field):
		out.append(foot_rect(d))
	return out


static func foot_rect(d: Dictionary) -> Rect2:
	var half: Vector2 = FOOT.get(d.set, Vector2(0.4, 0.3))
	return Rect2((d.at as Vector2) - half, half * 2.0)


## The paths and footprints no tall piece stands near (spec 4.2), for this layout: [{p: PackedVector2Array (a path, one point for a spot) or Rect2, pad}]. A piece's
## clearance from an item is its distance minus the item's pad (a block's width). The tests read the same list.
static func clear_of(field: WarField) -> Array[Dictionary]:
	return _layout(field).clear


## The least clearance of `g` from the listed items (distance minus pad).
static func clearance(items: Array[Dictionary], g: Vector2) -> float:
	var best := INF
	for it: Dictionary in items:
		var d := INF
		if it.p is Rect2:
			var r: Rect2 = it.p
			d = g.distance_to(Vector2(clampf(g.x, r.position.x, r.end.x), clampf(g.y, r.position.y, r.end.y)))
		else:
			var pts: PackedVector2Array = it.p
			if pts.size() == 1:
				d = g.distance_to(pts[0])
			else:
				for i in pts.size() - 1:
					d = minf(d, g.distance_to(Geometry2D.get_closest_point_to_segment(g, pts[i], pts[i + 1])))
		best = minf(best, d - float(it.pad))
	return best


# --- the layout (cached) ---------------------------------------------------------------------------------------------

static func _layout(field: WarField) -> Dictionary:
	var key := str(field.picks())
	if _cache.has(key):
		return _cache[key]
	var clear := _clear_of(field)
	var out := {"clear": clear, "baked": _baked(field), "low": _low(field, clear), "tall": _tall(field, clear)}
	_cache[key] = out
	return out


static func _path(pts: Array, pad := 0.0) -> Dictionary:
	var p := PackedVector2Array()
	for v: Vector2 in pts:
		p.append(v)
	return {"p": p, "pad": pad}


static func _clear_of(field: WarField) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append({"p": field.road(), "pad": 0.0})
	out.append({"p": field.knight_line(), "pad": 0.0})
	for list: Array[Vector2] in [field.squad_starts(), field.priest_starts(), field.bearer_starts()]:
		for g: Vector2 in list:
			out.append(_path([g], 0.5))
	out.append(_path([field.champion_start()], 0.5))
	out.append({"p": WarRiders.entry(field).lane, "pad": 0.0})
	out.append({"p": WarTower.road_for(field), "pad": 0.0})
	out.append(_path([WarTower.TOWER_DOCK], 1.0))
	out.append(_path([field.gate_front()], 1.0))
	for fs: Vector2 in FLANK_SHOT:
		out.append(_path([fs], 1.0))
	# the wall walk's ground strip (the archers stand on the curtain; their slots' x are east of the dressing's limit anyway)
	out.append(_path([Vector2(WarWallWalk.FRONT_X, -18.0), Vector2(WarWallWalk.FRONT_X, 18.0)], 0.5))
	_keep_old_strips(field, out)
	if WarMorale.knob("t-clear", 0.0) > 0.0:
		out.append({"p": Rect2(18.0, -9.0, 10.0, 18.0), "pad": 0.0})
	return out


## Plain scenery keep-clears, NOT positions of ours (our army stands where WarDeploy.anchors says, before the gate): the strips the gate's, the ford's and the hill's old stands left open.
## They keep the field's look, and every solid on it, as the user accepted it in Crusade War 4, round 1; moving or dropping one moves the scenery and the walk grid with it.
static func _keep_old_strips(field: WarField, out: Array[Dictionary]) -> void:
	var road := field.road()
	var fy := field.ford_y()
	var bank := WarField.STREAM_X + WarField.STREAM_W
	for i in OLD_STRIPS.size():
		var o: Dictionary = OLD_STRIPS[i]
		var line: Vector2 = o.line if o.has("line") else Vector2(bank + OLD_FORD_LINE, fy)
		var facing: Vector2 = o.facing
		var side := WarDeploy.side_of(facing)
		# each block row was a strip a body deep: its centre line, padded by half the row's depth
		for row: Array in [[line, float(o.span)], [line - facing * 2.5, float(o.back_span)]]:
			var c: Vector2 = row[0]
			out.append(_path([c - side * float(row[1]), c + side * float(row[1])], 0.7))
		out.append(_path([line - facing * 3.0], 0.7))
		out.append(_path([line + facing * 0.3], 0.7))
		for lane in 6:
			out.append(_path([line + facing * 3.5 + side * lerpf(-float(o.span), float(o.span), (float(lane) + 0.5) / 6.0)], 0.5))
		var ahead: Vector2 = line + facing * float(o.stakes_ahead)
		out.append(_path([ahead - side * float(o.stakes_len) * 0.5, ahead + side * float(o.stakes_len) * 0.5], 0.5))
		var hit := WarDeploy.road_at_x(road, float(o.barricade_x))
		var across := Vector2(-hit.dir.y, hit.dir.x) * WarDeploy.BARRICADE_LEN * 0.5
		out.append(_path([hit.point - across, hit.point + across], 0.5))
		var pots: Array[Vector2] = []
		for x: float in o.oil_x:
			pots.append(WarDeploy.road_at_x(road, x).point)
		if not o.has("line"):
			pots = [Vector2(WarField.STREAM_X - 0.5, fy), Vector2(bank + 0.5, fy)]
		elif pots.size() == 1:
			pots.append(WarDeploy.DOCK_POT)
		for pot in pots:
			out.append(_path([pot], 0.6))
		out.append(_path([WarCatapult.emplacement(field, line)], 1.6))


# --- placement tests ---------------------------------------------------------------------------------------------------

## Whether `g` is in the stream's water (the ford is shallow and not water here), grown by `pad`.
static func _wet(field: WarField, g: Vector2, pad: float) -> bool:
	for r: Rect2 in field.stream():
		if r.grow(pad).has_point(g):
			return true
	return false


static func _tents(field: WarField, g: Vector2, pad: float) -> bool:
	for r: Rect2 in field.tents() + field.our_tents():
		if r.grow(pad).has_point(g):
			return true
	return false


## The centres of our corner camps (WarFieldFloor's camp ground).
static func _our_camps() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var t := WarField.OUR_TENTS
	for i in range(0, t.size(), 2):
		out.append((t[i].get_center() + t[i + 1].get_center()) * 0.5)
	return out


static func _in_crop(g: Vector2, pad: float) -> bool:
	for f: Dictionary in WarFarm.FIELDS:
		if (f.rect as Rect2).grow(pad).has_point(g):
			return true
	return false


static func _near_farm(g: Vector2, pad: float) -> bool:
	if _farm.is_empty():
		_farm = WarFarm.solids()
	for r: Rect2 in _farm:
		if r.grow(pad).has_point(g):
			return true
	for s: Dictionary in WarFarm.STEADS:
		if (s.at as Vector2).distance_to(g) < 3.0:
			return true
	return false


# --- baked --------------------------------------------------------------------------------------------------------------

static func _baked(field: WarField) -> Array[Dictionary]:
	var road := field.road()
	var m := WarField.MAP
	var cells: Array[Dictionary] = []
	var step := 1.5
	var nx := int(m.size.x / step)
	var ny := int(m.size.y / step)
	for j in ny:
		for i in nx:
			var g := m.position + Vector2((float(i) + _r(i, j, 1)) * step, (float(j) + _r(i, j, 2)) * step)
			if g.x >= WarFieldFloor.COBBLE_X - 0.3 or _wet(field, g, 0.2):
				continue
			var lane := WarFieldFloor.lane_on(road, g)
			var meadow_p := 0.27
			var p := meadow_p * LANE_LITTER * 1.4 if lane > 0.3 else meadow_p
			if _r(i, j, 3) >= p:
				continue
			cells.append({"g": g, "lane": lane, "k": _h(i, j, 4)})
	# keep the cap by dropping the pieces with the highest hash (an even thinning)
	if cells.size() > BAKED_MAX:
		cells.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.k < b.k)
		cells.resize(BAKED_MAX)
	var out: Array[Dictionary] = []
	for c: Dictionary in cells:
		var g: Vector2 = c.g
		out.append({"set": _baked_set(g, float(c.lane), int(c.k)), "at": g, "flip": (int(c.k) / 7) % 2 == 1})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.x + a.at.y < b.at.x + b.at.y)
	return out


## What lies at `g`: on the lane, the war's litter; on the meadow, grass clumps and pebbles with the odd bone, puddle or ash.
static func _baked_set(g: Vector2, lane: float, k: int) -> String:
	var r := float(k % 1000) / 1000.0
	var v := 1 + (k / 1000) % 2
	if lane > 0.3:
		var ours := g.x > 8.0 or (g.x > -6.0 and (k / 3) % 2 == 0)
		if r < 0.30:
			return ("shield_ours_%d" if ours else "shield_halcyon_%d") % v
		if r < 0.48:
			return "spears_%d" % (1 + (k / 11) % 3)
		if r < 0.58:
			return "helm_%d" % v
		if r < 0.70:
			return "bones_%d" % v
		if r < 0.80:
			return "mud_1"
		if r < 0.88:
			return "puddle_%d" % v
		if r < 0.96:
			return "stones_%d" % (1 + (k / 11) % 3)
		return "ash_pile"
	if r < 0.46:
		return "tuft_%d" % (1 + (k / 11) % 4)
	if r < 0.70:
		return "stones_%d" % (1 + (k / 11) % 3)
	if r < 0.78:
		return "puddle_%d" % v
	if r < 0.84:
		return "mud_1"
	if r < 0.90:
		return "bones_%d" % v
	if r < 0.95:
		return "spears_%d" % (1 + (k / 11) % 3)
	return "ash_pile"


# --- low ------------------------------------------------------------------------------------------------------------------

## A low piece may stand at `g` (water aside, which only reeds do): inside the map, off the road, the ford, every anchor's slot and the tents.
static func _low_ok(field: WarField, clear: Array[Dictionary], g: Vector2, wet_ok := false) -> bool:
	if not WarField.MAP.grow(-0.4).has_point(g) or g.x > 34.0:
		return false
	if not wet_ok and _wet(field, g, 0.3):
		return false
	if field.ford().grow(0.6).has_point(g) or WarFarm.road_dist(field.road(), g) < LOW_ROAD:
		return false
	if _tents(field, g, 0.6) or WarField.WOOD.has_point(g):
		return false
	return clearance(clear, g) >= LOW_SLOT


## Candidates on a jittered grid over `area`: [{g, k}].
static func _grid(area: Rect2, step: float, salt: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var nx := maxi(int(area.size.x / step), 1)
	var ny := maxi(int(area.size.y / step), 1)
	for j in ny:
		for i in nx:
			out.append({"g": area.position + Vector2((float(i) + _r(i, j, salt)) * step, (float(j) + _r(i, j, salt + 1)) * step), "k": _h(i, j, salt + 2)})
	return out


static func _low(field: WarField, clear: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var road := field.road()
	var fy := field.ford_y()
	var wood := WarField.WOOD
	# stumps along the wood's front and the map's north and south margins
	var stump_c: Array[Dictionary] = _grid(Rect2(wood.position.x - 2.0, wood.position.y - 3.0, wood.size.x + 4.0, 2.6), 1.7, 10)
	stump_c.append_array(_grid(Rect2(-36.0, WarField.MAP.position.y + 0.6, 70.0, 1.6), 2.2, 12))
	stump_c.append_array(_grid(Rect2(-36.0, WarField.MAP.end.y - 2.2, 70.0, 1.6), 2.2, 14))
	_take(out, field, clear, stump_c, 30, func(k: int) -> String: return "stump_%d" % (1 + k % 2))
	# small rocks in the open
	_take(out, field, clear, _grid(Rect2(-33.0, -22.5, 66.0, 45.0), 2.1, 20), 45, func(k: int) -> String: return "rock_small_%d" % (1 + k % 2))
	# grave mounds behind the hill and at the wood's front
	var graves: Array[Dictionary] = _grid(Rect2(0.0, -22.8, 18.0, 3.0), 1.6, 30)
	graves.append_array(_grid(Rect2(wood.position.x - 1.0, wood.position.y - 2.4, wood.size.x + 2.0, 1.8), 1.6, 32))
	_take(out, field, clear, graves, 14, func(k: int) -> String: return "grave_mound_%d" % (1 + k % 2))
	# rails lying beside the crop strips
	var rails: Array[Dictionary] = []
	for c: Dictionary in _grid(Rect2(-25.0, -1.0, 50.0, 2.0), 2.5, 40):
		var g: Vector2 = c.g
		var side := 1.0 if int(c.k) % 2 == 0 else -1.0
		rails.append({"g": Vector2(g.x, WarFarm.road_y(road, g.x) + side * (4.4 + float(int(c.k) % 40) * 0.07)), "k": c.k})
	_take(out, field, clear, rails, 14, func(k: int) -> String: return "fence_down_%d" % (1 + k % 2))
	# reed clumps on both banks, off the ford (spaced along the stream)
	var reeds: Array[Dictionary] = []
	var y := WarField.MAP.position.y + 1.0
	var n := 0
	while y < WarField.MAP.end.y - 0.8:
		for bank in 2:
			var x := WarField.STREAM_X + 0.3 if bank == 0 else WarField.STREAM_X + WarField.STREAM_W - 0.3
			var yy := y + _r(n, bank, 50) * 1.1
			if absf(yy - fy) > 3.2:
				reeds.append({"g": Vector2(x, yy), "k": _h(n, bank, 51)})
		y += 3.0
		n += 1
	_take(out, field, clear, reeds, 28, func(k: int) -> String: return "reeds_bank_%d" % (1 + k % 3), true)
	# a standard pole dropped by the lane, a log pile at the wood's edge
	var poles: Array[Dictionary] = []
	for c: Dictionary in _grid(Rect2(-22.0, -1.0, 48.0, 2.0), 3.2, 60):
		var g: Vector2 = c.g
		var side := 1.0 if int(c.k) % 2 == 0 else -1.0
		poles.append({"g": Vector2(g.x, WarFarm.road_y(road, g.x) + side * (1.3 + float(int(c.k) % 30) * 0.06)), "k": c.k})
	_take(out, field, clear, poles, 6, func(_k: int) -> String: return "standard_pole_down")
	_take(out, field, clear, _grid(Rect2(wood.position.x - 2.0, wood.position.y - 3.4, wood.size.x + 4.0, 3.0), 2.6, 70), 12, func(_k: int) -> String: return "logs_pile")
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.x + a.at.y < b.at.x + b.at.y)
	if out.size() > LOW_MAX:
		out.resize(LOW_MAX)
	return out


## Take up to `quota` valid candidates in hash order (an even thinning); `name_of(k)` names each.
static func _take(out: Array[Dictionary], field: WarField, clear: Array[Dictionary], cands: Array[Dictionary], quota: int, name_of: Callable, wet_ok := false) -> void:
	cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.k < b.k)
	var got := 0
	for c: Dictionary in cands:
		if got >= quota:
			return
		if not _low_ok(field, clear, c.g, wet_ok):
			continue
		out.append({"set": name_of.call(int(c.k)), "at": c.g, "flip": (int(c.k) / 5) % 2 == 1})
		got += 1


# --- tall -----------------------------------------------------------------------------------------------------------------

static func _tall_ok(field: WarField, clear: Array[Dictionary], road: PackedVector2Array, set: String, g: Vector2, out: Array[Dictionary], farm_tall: Array[Vector2]) -> bool:
	var half: Vector2 = FOOT[set]
	var reach := maxf(half.x, half.y)
	if not WarField.MAP.grow(-0.9).has_point(g) or g.x > WarFieldScenery.EAST_LIMIT:
		return false
	if WarFieldFloor.lane_on(road, g) >= TALL_LANE:
		return false
	if clearance(clear, g) < TALL_CLEAR + reach:
		return false
	if _wet(field, g, 1.0 + reach) or field.ford().grow(1.2 + reach).has_point(g):
		return false
	if _tents(field, g, 1.4 + reach) or WarField.CAMP.grow(0.8).has_point(g) or WarField.WALL.has_point(g):
		return false
	for c: Vector2 in _our_camps():
		if g.distance_to(c) < 3.4:
			return false
	if WarField.WOOD.grow(0.6 + reach).has_point(g) or _near_farm(g, 0.9 + reach):
		return false
	if not set.begins_with("fence") and _in_crop(g, 0.4):
		return false
	for f: Vector2 in farm_tall:
		if f.distance_to(g) < 1.9:
			return false
	for d: Dictionary in out:
		if (d.at as Vector2).distance_to(g) < TALL_SPACING:
			return false
	return true


static func _tall(field: WarField, clear: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var road := field.road()
	var farm_tall: Array[Vector2] = []
	for d: Dictionary in WarFarm.dressing(field):
		if d.tall:
			farm_tall.append(d.at)
	var bends: Array[Vector2] = []
	for p: Vector2 in WarField.ROADS[field.picks()[0]]:
		bends.append(p)
	var h0 := _h(field.picks()[0] + 3, field.picks()[1] + 5, 99)
	# The scenes, each from a few places in order (the first that clears every rule): where the dressing reads as a place.
	# graves behind the hill and at the wood's front
	_scene(out, field, clear, road, farm_tall, "graves_1", [Vector2(6.0, -21.6), Vector2(4.0, -21.8), Vector2(8.5, -21.8)])
	_scene(out, field, clear, road, farm_tall, "graves_2", [Vector2(14.5, -21.6), Vector2(12.0, -21.8), Vector2(16.5, -21.0)])
	_scene(out, field, clear, road, farm_tall, "graves_3", [Vector2(-3.0, 12.0), Vector2(0.5, 12.0), Vector2(-5.0, 12.0), Vector2(22.0, 12.2), Vector2(24.0, 13.0)])
	# a wrecked cart by the road's bend (on the side with the room), an overturned one by the ford's west bank
	for bi in bends.size():
		var b := bends[bi]
		var side := 1.0 if (h0 / (bi + 1)) % 2 == 0 else -1.0
		_scene(out, field, clear, road, farm_tall, "cart_broken" if bi == 0 else "cart_overturned",
			[b + Vector2(1.0, side * 8.0), b + Vector2(-1.5, side * 9.0), b + Vector2(2.5, -side * 8.0), b + Vector2(-2.0, -side * 9.0)])
	# standing fences with gaps along the crop fields, north and south
	for fx in [-20.0, -3.0, 9.0, 21.0]:
		var n := WarFarm.road_y(road, fx)
		_scene(out, field, clear, road, farm_tall, "fence_broken_%d" % (1 + posmod(int(fx), 3)),
			[Vector2(fx, n - 9.4), Vector2(fx + 1.5, n + 9.6), Vector2(fx - 1.5, n - 10.2), Vector2(fx + 3.0, n + 10.2)])
	# abandoned tents: ours near our corner camps, Halcyon's torn ones past its camp
	_scene(out, field, clear, road, farm_tall, "tent_ruined_ours", [Vector2(23.0, -14.2), Vector2(21.0, -13.6), Vector2(24.6, -14.6), Vector2(25.5, -16.0)])
	_scene(out, field, clear, road, farm_tall, "tent_ruined_ours", [Vector2(24.6, 15.6), Vector2(26.0, 16.6), Vector2(23.0, 16.0), Vector2(27.5, 15.6)])
	_scene(out, field, clear, road, farm_tall, "tent_torn_halcyon", [Vector2(-26.4, -12.8), Vector2(-25.4, -12.4), Vector2(-24.0, -12.6), Vector2(-28.6, -12.6)])
	_scene(out, field, clear, road, farm_tall, "tent_torn_halcyon", [Vector2(-25.0, 13.6), Vector2(-23.5, 13.7), Vector2(-21.5, 13.5), Vector2(-28.6, 13.4)])
	# a siege-debris heap by Halcyon's camp, and one more on the way
	_scene(out, field, clear, road, farm_tall, "siege_debris_%d" % (1 + posmod(h0, 4)), [Vector2(-26.0, -10.4), Vector2(-25.0, -11.4), Vector2(-27.0, -9.6), Vector2(-24.5, -12.4)])
	_scene(out, field, clear, road, farm_tall, "siege_debris_%d" % (1 + posmod(h0 / 5, 4)), [Vector2(-20.5, 12.6), Vector2(-19.5, 12.8), Vector2(-17.0, 12.5), Vector2(-12.5, 12.5)])
	# the fill: lone trees, boulders, bushes, haystacks, burnt stumps over the open meadows, until the budget is spent
	var kinds := ["tree_lone_oak", "boulder_%d", "bush_big_%d", "haystack_%d", "tree_birch", "boulder_%d", "tree_dead", "bush_big_%d", "tree_lone_pine", "stump_burnt_%d",
		"boulder_%d", "tree_lone_oak", "haystack_%d", "bush_big_%d", "tree_dead", "tree_birch", "stump_burnt_%d", "tree_lone_pine"]
	var i := 0
	while out.size() < TALL_MAX and i < 400:
		var k: String = kinds[i % kinds.size()]
		var h := _h(i, field.picks()[0] * 7 + field.picks()[1], 17)
		var set := k
		if k.begins_with("haystack"):
			set = "haystack_%d" % (2 + h % 2)
		elif k.begins_with("stump"):
			set = "stump_burnt_%d" % (1 + h % 2)
		elif "%d" in k:
			set = k % (1 + h % 3)
		var g := Vector2(lerpf(-26.0, 32.0, _r(i, 1, 18)), lerpf(-22.0, 22.0, _r(i, 2, 19)))
		if _tall_ok(field, clear, road, set, g, out, farm_tall):
			out.append({"set": set, "at": g, "flip": (h / 3) % 2 == 1})
		i += 1
	return out


## One scene piece: the listed places in order, then rings round the first one (so a crowded corner still finds its nearest room); the first that clears every rule.
static func _scene(out: Array[Dictionary], field: WarField, clear: Array[Dictionary], road: PackedVector2Array, farm_tall: Array[Vector2], set: String, places: Array) -> void:
	if out.size() >= TALL_MAX:
		return
	var tries: Array[Vector2] = []
	for g: Vector2 in places:
		tries.append(g)
	for r in [1.6, 3.0, 4.6, 6.4]:
		for k in 10:
			tries.append(places[0] + Vector2.from_angle((float(k) + 0.5) * TAU / 10.0) * float(r))
	for g: Vector2 in tries:
		if _tall_ok(field, clear, road, set, g, out, farm_tall):
			out.append({"set": set, "at": g, "flip": (_h(int(g.x * 10.0), int(g.y * 10.0), 3) / 3) % 2 == 1})
			return
