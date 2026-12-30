class_name WarTown
extends RefCounted
## The besieged town behind the War Field's wall (docs/superpowers/plans/2026-12-29-war-terrain-part3.md): its streets, yards, houses and cathedral, the
## stores of the siege in the lane under the wall, the open square where our reserve archers stand. Pure data in ground units, the same every night;
## looks only: no citizen walks there and nothing of it is solid. All of it is painted into the ground's texture (WarFieldFloor), so it costs
## a battle nothing; only the chimneys' smoke moves (Smoke).
##
## The camera looks from the town's side, so a house stands before the wall: none may cover the wall, its walk or its gate. A picture's pixel that is H
## px up shows what lies H / 32 units west and north of its foot: every house stands so far east that its picture ends short of WALK_IN (test_war_land.gd).

## The wall's face on the town's side (x), and the face of the wall that runs east from the north corner tower (y).
const WALK_IN := 36.3125
const NORTH_IN := -22.625
## The ground's own colours in the town (WarFieldTerrain.T_*), the later over the earlier.
const GROUND: Array[Array] = [
	[WarFieldTerrain.T_PLOT, Rect2(35.5, -24.0, 24.0, 60.0)],
	[WarFieldTerrain.T_COBBLE, Rect2(35.5, -24.0, 2.75, 60.0)],
	[WarFieldTerrain.T_COBBLE, Rect2(35.5, -24.0, 24.0, 2.75)],
	[WarFieldTerrain.T_COBBLE, Rect2(38.25, -14.0, 21.25, 1.25)],
	[WarFieldTerrain.T_COBBLE, Rect2(38.25, 12.75, 21.25, 1.25)],
	[WarFieldTerrain.T_COBBLE, Rect2(44.0, -22.5, 1.0, 8.5)],
	[WarFieldTerrain.T_COBBLE, Rect2(48.5, -14.0, 1.0, 12.25)],
	[WarFieldTerrain.T_COBBLE, Rect2(44.0, 1.75, 1.0, 34.0)],
	[WarFieldTerrain.T_COBBLE, Rect2(35.5, -1.75, 24.0, 3.5)],
	[WarFieldTerrain.T_SQUARE, Rect2(38.25, 1.75, 5.75, 11.0)],
	[WarFieldTerrain.T_SQUARE, Rect2(42.75, -4.25, 5.75, 2.5)],
	[WarFieldTerrain.T_LAWN, Rect2(42.75, -12.75, 5.75, 8.5)],
]
## The houses: [the building, its front corner's x, y], back to front.
const HOUSES: Array[Array] = [
	["gpt_rowhouses_3", 41.5, -18.875], ["cottage_red", 39.8125, -16.3125], ["townhouse_a", 43.5625, -18.875], ["cottage_red", 39.3125, -14.25],
	["townhouse_b", 41.9375, -16.375], ["cottage_blue", 41.0625, -14.375], ["gpt_tenement", 43.625, -16.3125], ["cottage_red", 42.1875, -14.375],
	["gpt_rowhouses_3", 47.875, -18.875], ["townhouse_b", 43.625, -14.375], ["gpt_patrician_3", 48.875, -18.9375], ["gpt_shophouse_3", 39.75, -9.3125],
	["gpt_potter", 47.4375, -16.6875], ["gpt_tenement", 50.5625, -18.9375], ["townhouse_a", 48.875, -16.8125], ["townhouse_b", 40.0, -7.125],
	["gpt_rowhouses_2", 42.375, -9.4375], ["gpt_butcher", 52.4375, -18.875], ["townhouse_b", 50.375, -16.6875], ["gpt_rowhouses", 48.375, -14.3125],
	["townhouse_a", 39.75, -4.8125], ["gpt_tenement", 42.3125, -7.0], ["townhouse_a", 49.875, -14.375], ["gpt_potter", 52.3125, -16.625],
	["gpt_rowhouses", 42.3125, -4.75], ["gpt_rowhouses", 52.4375, -14.25], ["gpt_shophouse_3", 40.9375, -2.0625], ["townhouse_b", 42.375, -2.125],
	["gpt_shophouse", 50.75, -9.75], ["gpt_shophouse_3", 51.9375, -9.875], ["cathedral", 47.5, -4.5], ["townhouse_a", 51.0625, -7.4375],
	["townhouse_a", 53.375, -9.75], ["gpt_bakery", 53.5, -7.5625], ["gpt_shophouse_3", 50.8125, -4.75], ["gpt_well_shrine", 43.4, 3.2],
	["townhouse_a", 52.3125, -4.6875], ["gpt_patrician", 53.25, -4.8125], ["gpt_shophouse", 51.0, -2.125], ["townhouse_b", 52.4375, -2.125],
	["gpt_patrician_4", 53.4375, -2.125], ["gpt_butcher", 47.6875, 4.6875], ["gpt_shophouse_2", 48.875, 4.625], ["gpt_shophouse", 46.375, 7.5],
	["gpt_patrician_4", 47.375, 7.5], ["gpt_rowhouses_3", 51.5, 4.625], ["gpt_shophouse_3", 46.375, 10.1875], ["gpt_shophouse_3", 49.125, 7.5],
	["gpt_rowhouses_3", 40.875, 16.3125], ["townhouse_b", 52.9375, 4.6875], ["gpt_shophouse", 50.3125, 7.4375], ["cottage_blue", 42.0, 16.25],
	["gpt_bakery", 48.25, 10.25], ["gpt_patrician_3", 46.1875, 12.4375], ["cottage_blue", 39.625, 19.0625], ["gpt_shophouse", 40.8125, 19.125],
	["gpt_tenement", 43.6875, 16.25], ["townhouse_a", 50.3125, 10.1875], ["gpt_rowhouses_2", 52.9375, 7.5625], ["cottage_red", 39.3125, 21.5625],
	["gpt_butcher", 48.625, 12.4375], ["gpt_tenement", 42.5, 19.0625], ["gpt_patrician_3", 46.25, 15.625], ["gpt_patrician_3", 49.625, 12.4375],
	["cottage_blue", 43.625, 19.1875], ["gpt_rowhouses", 52.875, 10.25], ["gpt_rowhouses_3", 41.875, 21.625], ["gpt_butcher", 48.125, 15.625],
	["gpt_tenement", 51.3125, 12.5], ["townhouse_a", 40.0, 24.0625], ["townhouse_b", 46.6875, 18.5], ["townhouse_b", 52.8125, 12.5],
	["gpt_butcher", 43.75, 21.6875], ["cottage_red", 39.5, 26.6875], ["gpt_rowhouses_3", 50.6875, 15.625], ["gpt_shophouse_3", 47.875, 18.5],
	["gpt_rowhouses_3", 42.5625, 23.9375], ["gpt_patrician_3", 46.0, 21.3125], ["cottage_blue", 43.6875, 24.0625], ["gpt_shacks", 41.125, 26.8125],
	["townhouse_a", 52.8125, 15.5625], ["gpt_bakery", 50.3125, 18.5], ["gpt_shophouse_3", 42.3125, 26.6875], ["townhouse_a", 39.75, 29.3125],
	["gpt_rowhouses_2", 48.5625, 21.1875], ["gpt_patrician_3", 45.9375, 23.9375], ["townhouse_b", 51.8125, 18.4375],
	["gpt_shophouse_3", 40.9375, 29.375], ["townhouse_a", 43.8125, 26.75], ["gpt_patrician_3", 41.875, 29.375], ["townhouse_b", 47.4375, 24.0],
	["gpt_shophouse", 53.0, 18.5625], ["gpt_patrician_3", 46.0, 26.75], ["gpt_rowhouses", 51.75, 21.25], ["gpt_shophouse_2", 43.6875, 29.4375],
	["gpt_butcher", 49.9375, 23.875], ["gpt_shophouse_3", 52.9375, 21.3125], ["gpt_shophouse_3", 51.125, 23.875], ["gpt_rowhouses_3", 48.625, 26.6875],
	["gpt_patrician_3", 45.9375, 29.4375], ["gpt_shophouse", 49.75, 26.625], ["gpt_butcher", 53.0, 24.0], ["gpt_bakery", 47.75, 29.3125],
	["townhouse_b", 49.25, 29.3125], ["gpt_rowhouses_3", 52.9375, 26.6875], ["gpt_bakery", 51.0625, 29.3125], ["gpt_shophouse_3", 52.875, 29.375],
]
## What stands about: the siege's stores and tents, the churchyard's trees.
const ABOUT: Array[Array] = [
	["yard_crates_2", 37.9, -16.0], ["yard_barrel_1", 37.6, -15.6], ["yard_crates_1", 37.75, -9.9], ["yard_barrel_1", 37.9, -9.5],
	["wild_young_beech_1", 43.1, -12.9], ["wild_apple_1", 43.0, -11.9], ["yard_crates_2", 37.7, -6.4], ["logs_1", 37.9, -4.6],
	["wild_birch_2", 48.0, -12.3], ["wild_young_lime_1", 43.3, -4.7], ["wild_young_oak_1", 48.3, -9.4], ["yard_barrel_1", 37.6, 4.6],
	["wild_lime_3", 48.2, -6.0], ["yard_barrel_3", 37.85, 4.9], ["militia_tent_a", 38.9, 3.9], ["yard_crates_4", 37.8, 9.2],
	["gpt_wagon", 39.9, 12.4], ["militia_tent_b", 43.8, 12.5], ["cart_1", 38.0, 15.6], ["militia_tent_a", 41.7, 12.6],
	["logs_1", 38.0, 17.9], ["yard_barrel_3", 37.8, 20.4],
]
## Where light falls out of the town's windows and doors at night: [x, y, radius in px].
const LIGHTS: Array[Array] = [[40.4, -1.2, 62.0], [45.6, -3.0, 74.0], [51.2, -1.2, 62.0], [44.8, 4.6, 66.0], [40.6, 13.4, 66.0], [47.2, 13.4, 62.0], [37.6, -10.4, 52.0],
	[44.6, -17.0, 66.0], [38.2, 20.4, 56.0], [44.4, 21.6, 66.0]]
## How far the wall's shade falls behind it: over the lane, and beside a tower.
const WALL_SHADE := 0.74
const TOWER_SHADE := 1.45
## A plume is drawn this far left of its chimney and this high (chimney_plume.gdshader's quad).
const PLUME := Rect2(-16.0, -62.0, 68.0, 62.0)
const PLUMES := 14


## Everything that is painted into the ground here, as WarCountry's pieces ({set, at, up}).
static func pieces() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for h: Array in HOUSES:
		out.append({"set": "home_" + String(h[0]), "at": Vector2(h[1], h[2]), "up": 0.0})
	for h: Array in ABOUT:
		out.append({"set": String(h[0]), "at": Vector2(h[1], h[2]), "up": 0.0})
	return out


## The town's ground at `g`, 0 where the town does not reach.
static func ground(g: Vector2) -> int:
	for i in range(GROUND.size() - 1, -1, -1):
		if (GROUND[i][1] as Rect2).has_point(g):
			return GROUND[i][0]
	return 0


## The wall's shade on the ground behind it (ground units).
static func shades() -> Array[Rect2]:
	var out: Array[Rect2] = [Rect2(WALK_IN, NORTH_IN, WALL_SHADE, 58.0)]
	for y in WarCurtain.TOWERS:
		out.append(Rect2(WALK_IN, y - 1.3, TOWER_SHADE, 1.3))
	return out


## Where smoke leaves the town's chimneys (screen px): of the houses far enough from the wall that no plume drifts before its walk, evenly picked.
static func chimneys() -> Array[Vector2]:
	var all: Array[Vector2] = []
	for h: Array in HOUSES:
		var set := "home_" + String(h[0])
		var c := WarFieldAtlas.chimney(set)
		if c == Vector2.INF:
			continue
		var tip := Iso.ground_to_screen(Vector2(h[1], h[2])).round() + c - WarFieldAtlas.anchor(set)
		if Iso.screen_to_ground(tip + PLUME.position).x > WALK_IN + 0.2:
			all.append(tip)
	var out: Array[Vector2] = []
	for i in mini(PLUMES, all.size()):
		out.append(all[i * all.size() / PLUMES])
	return out


## The hearths' smoke: one still quad a chimney, moved by the towns' own shader.
class Smoke extends Node2D:
	func setup(night: bool) -> Smoke:
		name = "TownSmoke"
		z_index = 2
		var m := ShaderMaterial.new()
		m.shader = preload("res://src/game/town/chimney_plume.gdshader")
		m.set_shader_parameter("night", 1.0 if night else 0.0)
		material = m
		return self

	func _draw() -> void:
		var tips := WarTown.chimneys()
		for i in tips.size():
			var r := Rect2(tips[i] + PLUME.position, PLUME.size)
			var own := Color(float(i * 37 % 100) / 100.0, 0.55 + 0.45 * float(i * 5 % 3) * 0.5, PLUME.size.y / 80.0)
			draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([own]),
				PackedVector2Array([Vector2(PLUME.position.x, PLUME.size.y), PLUME.size + Vector2(PLUME.position.x, 0.0), Vector2(PLUME.end.x, 0.0), Vector2(PLUME.position.x, 0.0)]))
