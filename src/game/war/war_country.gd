class_name WarCountry
extends RefCounted
## What grows and stands on the War Field's land (docs/superpowers/plans/2026-12-29-war-terrain-part2.md): the woods, stones, orchard and windmill of the
## high land and the west, painted into the ground's texture (back()); the woods south of the map, in front of everyone (front()); the deep wood on
## the map (wood()) and the open grove at its east end, where wide ranks march through (grove()). Pure data by hashes of the place: the same every
## night, no random draw. Looks only: every piece on the map stands in WarField.WOOD, which is solid as it was.
##
## A piece is {set (WarFieldAtlas), at (its foot, ground units), up (px the ground under it is raised)}; none is mirrored, for all are lit from the
## upper left. A tree covers what lies behind it on
## the screen, a unit north and west for every 32 px of its height: so the deep wood's north and west rims are low (tallest_at()).

const GIANTS := ["wild_beech_1", "wild_giant_oak_1", "wild_lime_1", "wild_giant_spruce_1", "wild_giant_elm_1", "wild_beech_2", "wild_giant_oak_2",
	"wild_giant_spruce_2", "wild_giant_fir_1"]
const TALL := ["wild_beech_3", "wild_oak_1", "wild_lime_2", "wild_elm_1", "wild_spruce_1", "wild_oak_3", "wild_fir_1", "wild_lime_3", "wild_birch_1", "wild_spruce_2",
	"wild_beech_2", "wild_russet_1"]
const LOWER := ["wild_lime_3", "wild_oak_2", "wild_elm_2", "wild_birch_2", "wild_fir_2", "wild_spruce_2"]
const YOUNG := ["wild_young_beech_1", "wild_young_oak_1", "wild_young_spruce_1", "wild_young_lime_1", "wild_young_elm_1", "wild_young_fir_1", "wild_young_birch_1",
	"wild_young_oak_2", "wild_young_spruce_2"]
const DARK := ["wild_spruce_1", "wild_giant_spruce_2", "wild_fir_1", "wild_spruce_2", "wild_giant_fir_1", "wild_fir_2", "wild_giant_spruce_1", "wild_birch_1"]
const LOW := ["wild_bush_1", "wild_bush_2", "wild_bush_3", "wild_bush_4", "wild_bush_5", "wild_shrub_1", "wild_shrub_2"]
const STONES := ["wild_stone_1", "wild_stone_4", "wild_stone_2", "wild_stone_6", "wild_stone_5", "wild_stone_3", "wild_stone_6"]
const APPLES := ["wild_apple_1", "wild_apple_2", "wild_apple_3"]

## The windmill's knoll: on the lowest rock step, over the hill.
const MILL := Vector2(9.0, -28.2)
const MILL_CLEAR := 3.0
## No tree stands between these x north and south of the map: the river and its falls stay in sight.
const RIVER_CLEAR := Vector2(-13.7, -6.6)
## How far a wood reaches north, west and south of the map (ground units): as far as a tree's crown can be seen from.
const NORTH := -44.0
const WEST := -50.0
const EAST := 55.0
const SOUTH := 33.0
## The deep wood's east end; the grove is the rest of WarField.WOOD.
const DEEP_END := 7.6
## The grove's trees.
const GROVE := [Vector2(9.6, 19.6), Vector2(11.4, 15.2), Vector2(13.4, 21.4), Vector2(15.0, 17.6), Vector2(17.4, 14.6), Vector2(18.6, 20.4)]


## 0 to 1, one of many for each place (`i`, `j`).
static func roll(i: int, j: int, salt: int) -> float:
	var n := ((i * 73856093) ^ (j * 19349663) ^ (salt * 83492791)) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	n = n ^ (n >> 15)
	return float(n & 0xffff) / 65536.0


static func _pick(list: Array, r: float) -> String:
	return list[mini(int(r * float(list.size())), list.size() - 1)]


## Whether the land at `g`, past the map, is wooded; else it is a clearing.
static func wooded(g: Vector2) -> bool:
	return TownFloor._noise(g * 0.34 + Vector2(17.0, 5.0)) > (0.30 if g.y < WarField.MAP.position.y else 0.36)


## The ground past the map's edge (WarFieldTerrain.T_*): the terraces' crops, the woods' floor, meadow in the clearings.
static func ground(g: Vector2) -> int:
	var crop := WarHighLand.crop(g)
	if crop != 0:
		return crop
	if g.y < WarField.MAP.position.y and (g.y > WarHighLand.front(2, g.x) or g.distance_to(MILL) < MILL_CLEAR):
		return WarFieldTerrain.T_MEADOW
	return WarFieldTerrain.T_FOREST if wooded(g) else WarFieldTerrain.T_MEADOW


## The tallest picture (px) that may stand at `g` in the deep wood: over the wood's north and west rims it rises no more than 10 px.
static func tallest_at(g: Vector2) -> float:
	var w := WarField.WOOD
	return 10.0 + 32.0 * minf(g.x - w.position.x, g.y - w.position.y)


static func _tall_px(set: String) -> float:
	return WarFieldAtlas.anchor(set).y if WarFieldAtlas.has(set) else 0.0


static func _piece(set: String, at: Vector2) -> Dictionary:
	return {"set": set, "at": at, "up": WarHighLand.high(at)}


## Whether any of a piece with its foot at `g` can be seen: how high it is lifted and how tall it is move it north-west on the level.
static func _painted(g: Vector2) -> bool:
	return WarFieldFloor.area().grow_individual(0.5, 0.5, 4.0, 4.0).has_point(g - Vector2.ONE * WarHighLand.high(g) / 32.0)


## A wood over `r`, a tree every `step` or so: `allow(at) -> int` says what may stand there: 0 nothing, 1 low growth, 2 young trees, 3 any.
static func _grow(out: Array[Dictionary], r: Rect2, step: float, salt: int, dark: bool, allow: Callable) -> void:
	for j in ceili(r.size.y / step):
		for i in ceili(r.size.x / step):
			var at := r.position + Vector2((float(i) + 0.5 * float(j % 2) + 0.15 + 0.7 * roll(i, j, salt)) * step, (float(j) + 0.15 + 0.7 * roll(i, j, salt + 1)) * step)
			var may: int = allow.call(at) if r.has_point(at) else 0
			if may == 0:
				continue
			var kind := roll(i, j, salt + 2)
			var which := roll(i, j, salt + 3)
			var set := ""
			if may == 1 or kind < 0.14:
				set = _pick(LOW, which)
			elif may == 2 or kind < 0.28:
				set = _pick(YOUNG, which)
			elif kind < 0.33:
				set = _pick(STONES, which)
			elif dark and kind < 0.80:
				set = _pick(DARK, which)
			else:
				set = _pick(TALL if kind < 0.86 else GIANTS, which)
			out.append(_piece(set, at))


static func _clear_of_river(g: Vector2) -> bool:
	return g.x < RIVER_CLEAR.x or g.x > RIVER_CLEAR.y


## Everything that stands past the map's north and west edge, back to front: nobody ever stands behind it, so it is painted into the ground.
static func back() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var m := WarField.MAP
	# The high land's woods: thick on the heights, open on the lowest step, none on a face's lip or right under one.
	_grow(out, Rect2(WEST, NORTH, EAST - WEST, m.position.y - 0.6 - NORTH), 1.16, 300, true, func(at: Vector2) -> int:
		if not _clear_of_river(at) or WarHighLand.crop(at) != 0 or at.distance_to(MILL) < MILL_CLEAR or WarHighLand.lip(at) < 0.42 or not _painted(at):
			return 0
		if at.y > WarHighLand.front(2, at.x):
			return 1 if roll(int(at.x * 8.0), int(at.y * 8.0), 9) < 0.30 else 0
		if wooded(at):
			return 3
		return 1 if roll(int(at.x * 8.0), int(at.y * 8.0), 10) < 0.35 else 0)
	# Bushes and fallen stones along the faces' feet.
	for i in range(2, WarHighLand.STEPS):
		var x := WEST
		var k := 0
		while x < EAST:
			k += 1
			x += 0.9 + 1.5 * roll(k, i, 21)
			var at := Vector2(x, WarHighLand.front(i, x) + 0.32 + 0.35 * roll(k, i, 22))
			if roll(k, i, 23) < 0.62 and _clear_of_river(at) and WarHighLand.crop(at) == 0 and at.y < m.position.y - 0.3 and _painted(at):
				out.append(_piece(_pick(STONES if roll(k, i, 24) < 0.42 else LOW, roll(k, i, 25)), at))
	# The orchard on the upper terrace, in two rows, and what the lower one's farmer left standing.
	for k in 9:
		var at := Vector2(-28.8 + float(k / 2) * 1.95 + float(k % 2) * 0.9, -29.25 - float(k % 2) * 1.15)
		out.append(_piece(_pick(APPLES, roll(k, 0, 31)), at + Vector2(roll(k, 1, 31) - 0.5, roll(k, 2, 31) - 0.5) * 0.3))
	for d: Array in [["wild_scarecrow", Vector2(-18.4, -26.6)], ["haystack", Vector2(-25.6, -26.0)], ["haystack", Vector2(-23.8, -26.9)]]:
		out.append(_piece(d[0], d[1]))
	out.append(_piece("windmill", MILL))
	# West of Halcyon's camp, but for the road that comes in there.
	_grow(out, Rect2(WEST, m.position.y - 0.4, m.position.x - 0.9 - WEST, SOUTH + 24.0), 1.3, 400, false, func(at: Vector2) -> int:
		if absf(at.y) < 1.9 or not _painted(at):
			return 0
		if absf(at.y) < 3.2 or at.x > m.position.x - 1.8:
			return 1
		return 3 if wooded(at) or at.x > m.position.x - 6.0 else (1 if roll(int(at.x * 8.0), int(at.y * 8.0), 11) < 0.3 else 0))
	_sort(out)
	return out


## The woods south of the map, and the village's houses there: in front of everyone. The first row of trees is young, so the map's last strip stays in sight.
static func front() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var m := WarField.MAP
	_grow(out, Rect2(m.position.x - 0.6, m.end.y + 0.7, WarFieldScenery.EAST_LIMIT - m.position.x + 0.6, SOUTH - m.end.y), 1.4, 500, false, func(at: Vector2) -> int:
		if not _clear_of_river(at) or at.x > WarFieldScenery.EAST_LIMIT or WarVillage.OPEN.has_point(at):
			return 0
		if at.y < m.end.y + 1.7:
			return 2 if wooded(at) else (1 if roll(int(at.x * 8.0), int(at.y * 8.0), 12) < 0.4 else 0)
		return 3 if wooded(at) else (1 if roll(int(at.x * 8.0), int(at.y * 8.0), 13) < 0.3 else 0))
	out.append_array(WarVillage.south())
	_sort(out)
	return out


## The deep wood: close trees of every size over undergrowth, low along its north and west rims.
static func wood() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var w := WarField.WOOD
	var step := 1.22
	for j in ceili(w.size.y / step) + 1:
		for i in ceili((DEEP_END - w.position.x) / step):
			var at := w.position + Vector2((float(i) + 0.5 * float(j % 2) + 0.2 + 0.5 * roll(i, j, 41)) * step, (float(j) + 0.25 + 0.5 * roll(i, j, 42)) * step)
			if at.x > DEEP_END or at.y > w.end.y - 0.3:  # (men walk right south of it)
				continue
			var most := tallest_at(at)
			var which := roll(i, j, 43)
			var set := _pick(GIANTS, which)
			if roll(i, j, 44) < 0.45 or _tall_px(set) > most:
				set = _pick(TALL, which)
			if _tall_px(set) > most:
				set = _pick(LOWER, which)
			if _tall_px(set) > most or roll(i, j, 45) < 0.10:
				set = _pick(YOUNG, which)
			if _tall_px(set) > most:
				set = _pick(LOW, which)
			if _tall_px(set) <= most:
				out.append(_piece(set, at))
	# Undergrowth in clumps along the rims and at the grove's side.
	for k in 34:
		var clump := (float(k / 3) + roll(k / 3, 0, 47)) / 11.4
		var off := Vector2(roll(k, 1, 47) - 0.5, roll(k, 2, 47) - 0.5) * 1.5
		var deep := roll(k / 3, 3, 47)
		out.append(_piece(_pick(LOW, roll(k, 4, 47)), Vector2(w.position.x + 0.75 + clump * (DEEP_END - w.position.x), w.position.y + 0.85 + off.y * 0.5 + deep * 0.5) + Vector2(off.x, 0.0)))
		if k % 2 == 0:
			out.append(_piece(_pick(LOW, roll(k, 5, 47)), Vector2(w.position.x + 0.85 + off.x * 0.5 + deep * 0.5, w.position.y + 1.0 + clump * (w.size.y - 2.0) + off.y)))
			out.append(_piece(_pick(LOW, roll(k, 6, 47)), Vector2(DEEP_END - 0.6 + deep * 2.4 + off.x * 0.6, w.position.y + 1.0 + clump * (w.size.y - 2.0) + off.y)))
	_sort(out)
	return out


## The grove: a few trees far apart, each sorted among the men who pass between them.
static func grove() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k in GROVE.size():
		out.append(_piece(LOWER[k % 5], GROVE[k]))
	return out


## The high land's own trees are put where the old rows were, so the fence there ends before the terraces.
static func fences() -> Array[Dictionary]:
	return WarFieldScenery.fences().filter(func(d: Dictionary) -> bool: return d.y > 0.0 or float(d.from) > RIVER_CLEAR.x)


static func _sort(list: Array[Dictionary]) -> void:
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.x + a.at.y < b.at.x + b.at.y)


## Where a piece's foot is drawn (screen px).
static func foot(d: Dictionary) -> Vector2:
	return (Iso.ground_to_screen(d.at) - Vector2(0.0, float(d.get("up", 0.0)))).round()


## Draws pieces (back to front) on `ci`, whose first pixel is the screen point `origin`.
static func draw(ci: CanvasItem, list: Array[Dictionary], origin := Vector2.ZERO) -> void:
	for d in list:
		WarFieldAtlas.draw(ci, d.set, foot(d) - origin)
