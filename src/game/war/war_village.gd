class_name WarVillage
extends RefCounted
## The farm village by Halcyon's camp (docs/superpowers/plans/2026-12-29-war-terrain-part3.md): farmhouses, cottages, a chapel and a well round a lane, yards,
## fences and kitchen gardens, and a watermill on the river's west bank. Its people have fled: nobody is seen in it and no window is lit.
## Pure data in ground units, the same every night.
##
## Where its solid pieces may stand was measured (WarLand.STEPS): nobody trod on SOLID_GROUND in 102 battles, nor within SPARE of any of them, so walking
## and fighting stay as they were.
## Lanes, yards, gardens and fences are only drawn. The rest of the village lies past the map's south edge, where nobody walks, in front of everyone.

const SOLID_GROUND := Rect2(-33.0, 19.0, 15.0, 4.0)
const SPARE := 1.49
## The houses on the map: {set (the atlas's name), at (the front corner), foot (its solid's size, west and north of that corner)}. Each is sorted among the figures.
const HOUSES: Array[Dictionary] = [
	{"set": "empty_gpt_farmhouse", "at": Vector2(-28.0, 21.6), "foot": Vector2(2.1, 1.1)},
	{"set": "empty_cottage_red", "at": Vector2(-25.4, 20.6), "foot": Vector2(0.95, 0.75)},
	{"set": "empty_gpt_chapel", "at": Vector2(-30.8, 22.9), "foot": Vector2(2.0, 1.2)},
	{"set": "empty_cottage_blue", "at": Vector2(-24.0, 22.9), "foot": Vector2(0.95, 0.75)},
	{"set": "empty_well", "at": Vector2(-22.6, 20.7), "foot": Vector2(0.5, 0.5)},
	{"set": "empty_gpt_hut", "at": Vector2(-18.3, 22.9), "foot": Vector2(1.15, 0.85)},
]
## The houses past the map's south edge, and the mill, whose wheel stands in the river: [set, x, y].
const SOUTH: Array[Array] = [
	["empty_gpt_farmhouse", -29.4, 26.7], ["empty_gpt_granary", -26.4, 26.5], ["empty_cottage_red", -23.2, 26.0], ["empty_cottage_blue", -18.6, 26.0],
	["empty_barn", -15.9, 26.9], ["empty_watermill", -11.1, 26.6], ["empty_gpt_orchard", -31.9, 28.8], ["empty_gpt_beehives", -20.2, 28.0],
	["empty_gpt_hut", -25.0, 28.6], ["haystack", -17.6, 28.4], ["cart_1", -21.2, 26.4], ["logs_1", -22.4, 26.3],
]
## What is painted into the ground of the yards: gardens (their corner is the far one), tools, a cart.
const LOW: Array[Array] = [
	["yard_garden_1", -27.9, 21.6], ["yard_garden_2", -27.9, 22.3], ["yard_garden_3", -26.6, 21.4], ["yard_garden_1", -20.4, 21.5], ["yard_garden_4", -19.0, 20.6],
	["yard_garden_2", -25.6, 21.2], ["yard_barrel_1", -26.9, 20.9], ["yard_crates_2", -23.7, 21.9], ["yard_barrel_3", -27.6, 20.8],
	["wild_apple_1", -32.6, 20.2], ["wild_apple_2", -31.7, 19.4], ["wild_bush_2", -29.4, 19.4], ["wild_shrub_1", -27.0, 19.5], ["wild_bush_4", -16.4, 19.6],
	["wild_apple_3", -16.2, 21.4], ["wild_bush_1", -15.1, 22.8],
]
## Yard and garden fences: [picture, from, to] along one axis; a post each half unit.
const FENCES: Array[Array] = [
	["wild_fence_x", Vector2(-31.4, 19.1), Vector2(-26.9, 19.1)], ["wild_fence_y", Vector2(-26.9, 19.1), Vector2(-26.9, 20.4)],
	["wild_fence_x", Vector2(-28.4, 23.2), Vector2(-25.4, 23.2)], ["wild_fence_y", Vector2(-28.4, 21.6), Vector2(-28.4, 23.2)],
	["wild_fence_x", Vector2(-20.7, 23.3), Vector2(-15.0, 23.3)], ["wild_fence_y", Vector2(-20.7, 21.0), Vector2(-20.7, 23.3)],
	["wild_fence_x", Vector2(-24.9, 19.3), Vector2(-23.3, 19.3)],
]
## Trodden yards.
const YARDS: Array[Rect2] = [Rect2(-31.2, 19.3, 6.8, 2.6), Rect2(-25.8, 19.6, 4.2, 4.2), Rect2(-20.4, 20.6, 4.6, 3.0), Rect2(-32.6, 22.0, 4.0, 2.0),
	Rect2(-31.0, 24.6, 9.0, 3.0), Rect2(-21.0, 24.6, 8.4, 3.2)]
## The lane from the camp road through the gap in the hedge to the village street, and the street from the west to the mill.
const LANE_X := -20.6
const LANE: Array[Vector2] = [Vector2(LANE_X, 13.5), Vector2(-21.2, 17.0), Vector2(-21.3, 24.1)]
const STREET: Array[Vector2] = [Vector2(-44.0, 25.4), Vector2(-34.0, 24.3), Vector2(-21.3, 24.1), Vector2(-14.2, 24.4), Vector2(-13.7, 26.8)]
const LANE_HALF := 0.36
## No crop grows this near a lane.
const LANE_CLEAR := 0.62
## The wheat the village keeps on the map: WarFarm's field north of its yards.
const WHEAT := Rect2(-27.0, 14.2, 12.4, 3.4)
## Past the south edge no wood grows before the village.
const OPEN := Rect2(-34.0, 23.0, 20.4, 12.0)


static func solid_of(d: Dictionary) -> Rect2:
	return Rect2((d.at as Vector2) - (d.foot as Vector2), d.foot)


## What the village closes to walkers (both looks, so that the old and the new field are one battle).
static func solids() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for d: Dictionary in HOUSES:
		out.append(solid_of(d))
	return out


## The yards' low things and fences, painted into the ground, as WarCountry's pieces ({set, at, up}).
static func low() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d: Array in LOW:
		out.append({"set": String(d[0]), "at": Vector2(d[1], d[2]), "up": 0.0})
	for d: Array in FENCES:
		var a: Vector2 = d[1]
		var b: Vector2 = d[2]
		var n := roundi(a.distance_to(b) / 0.5)
		for i in n:
			out.append({"set": String(d[0]), "at": a.lerp(b, float(i) / float(n)), "up": 0.0})
	return out


## The houses past the south edge, as WarCountry's pieces.
static func south() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d: Array in SOUTH:
		out.append({"set": String(d[0]), "at": Vector2(d[1], d[2]), "up": 0.0})
	return out


## The lanes as the ground's ways (WarLand.ways()): from the camp road at LANE_X, and the street.
static func lanes(road: PackedVector2Array) -> Array:
	var out: Array = []
	for line: Array in [[Vector2(LANE_X, WarFarm.road_y(road, LANE_X))] + LANE, STREET]:
		var along := 0.0
		for i in line.size() - 1:
			var a: Vector2 = line[i]
			var b: Vector2 = line[i + 1]
			out.append([a, b, LANE_HALF, GroundSkin.Way.TRAIL, along])
			along += a.distance_to(b)
	return out


static func near_lane(g: Vector2) -> bool:
	for line: Array in [LANE, STREET]:
		for i in line.size() - 1:
			if TownFloor._seg_dist(g, line[i], line[i + 1]) < LANE_CLEAR:
				return true
	return absf(g.x - LANE_X) < LANE_CLEAR and g.y > 0.0 and g.y < 13.6


## The village's ground at `g` (WarFieldTerrain.T_*), 0 where it changes nothing.
static func ground(g: Vector2) -> int:
	if g.x > -13.0 or g.y < 0.0 or g.x < -45.0:
		return 0
	if near_lane(g):
		return WarFieldTerrain.T_MEADOW
	if g.y < 17.0:
		return 0
	for r in YARDS:
		if r.has_point(g):
			var edge := minf(minf(g.x - r.position.x, r.end.x - g.x), minf(g.y - r.position.y, r.end.y - g.y))
			if edge > TownFloor._noise(g * 1.9 + Vector2(3.0, 11.0)) * 0.9 - 0.1:
				return WarFieldTerrain.T_CAMP
	return WarFieldTerrain.T_MEADOW if OPEN.has_point(g) or SOLID_GROUND.grow(0.8).has_point(g) else 0
