class_name AldermereCity
extends CityDef
## Aldermere through the shared city format: every method hands back TownLayout's own data (its constants, or its
## static functions' results) unchanged, in the same order, as fresh copies.

## How deep the country drawn past its map's edge is (border()).
const BORDER := 12.0
const LANDMARKS := {
	&"market_square": TownLayout.MARKET_SQUARE, &"temple": TownLayout.TEMPLE,
	&"citadel_court": TownLayout.CITADEL_COURT, &"bell_tower": TownLayout.BELL_TOWER, &"dock": TownLayout.DOCK,
	&"dock_wait": TownLayout.DOCK_WAIT, &"main_gate": TownLayout.MAIN_GATE, &"barracks": TownLayout.BARRACKS,
	&"barracks_yard": TownLayout.BARRACKS_YARD, &"workshop": TownLayout.WORKSHOP, &"smithy": TownLayout.SMITHY,
	&"carpenter": TownLayout.CARPENTER, &"windmill": TownLayout.WINDMILL, &"watermill": TownLayout.WATERMILL,
	&"bridge": TownLayout.BRIDGE, &"fountain_plaza": TownLayout.FOUNTAIN_PLAZA,
	&"carpenter_yard": TownLayout.CARPENTER_YARD, &"tavern_patio": TownLayout.TAVERN_PATIO,
	&"smithy_yard": TownLayout.SMITHY_YARD, &"river": TownLayout.RIVER, &"river_west": TownLayout.RIVER_WEST,
	&"fountain": TownLayout.FOUNTAIN, &"side_gate": TownLayout.SIDE_GATE,
}
## The named points missions read (place()). The Citadel's gate is the literal three of its missions and its wish shared.
const PLACES := {
	&"citadel_gate": Vector2(-10.5, -7.6), &"postern": TownLayout.POSTERN_AT, &"citadel": TownLayout.CITADEL_ORIGIN,
}


func id() -> StringName:
	return &"aldermere"


func wishes() -> bool:
	return true


func map() -> Rect2:
	return TownLayout.MAP


## Its border band (polish 3): the meadow and woods past its map's edge, as the capital's.
func border() -> float:
	return BORDER


func town() -> Rect2:
	return TownLayout.TOWN


func rivers() -> Array[Rect2]:
	return _rects(TownLayout.RIVERS)


func roads() -> Array:
	return TownLayout.ROADS.duplicate(true)


func exits() -> Array[Vector2]:
	var out: Array[Vector2] = []
	out.assign(TownLayout.EXITS)
	return out


## The gates out of the walls: the Main Gate, the Side Gate and the postern.
func gate_exits() -> Array[Vector2]:
	return [TownLayout.MAIN_GATE.get_center(), TownLayout.SIDE_GATE.get_center(), TownLayout.POSTERN_AT]


func districts() -> Array:
	return TownLayout.DISTRICTS.duplicate(true)


func structures() -> Array[Dictionary]:
	return TownLayout.structures().duplicate(true)


func houses() -> Array[Rect2]:
	return TownLayout.houses().duplicate()


func blockers() -> Array[Rect2]:
	return TownLayout.blockers().duplicate()


func anchors() -> Dictionary:
	return TownLayout.anchors().duplicate(true)


func street_props() -> Array[Dictionary]:
	return TownLayout.street_props().duplicate(true)


func side_doors() -> Array[Rect2]:
	return TownLayout.houses().filter(func(r: Rect2) -> bool: return door_in_side(r, TownLayout.is_townhouse(r)))


func gardens() -> Array[Rect2]:
	return TownLayout.gardens().duplicate()


func queue_fans(margin := 0.3) -> Array[PackedVector2Array]:
	return TownLayout.queue_fans(margin).duplicate()


func fields() -> Array[Rect2]:
	return _rects(TownLayout.FIELDS)


func stalls() -> Array[Rect2]:
	return _rects(TownLayout.STALLS)


func stall_steps() -> Array[Vector2]:
	return TownLayout.STALL_STEPS.duplicate()


func fountains() -> Array[Rect2]:
	return _rects(TownLayout.FOUNTAINS)


func wells() -> Array[Rect2]:
	return _rects(TownLayout.WELLS)


func taverns() -> Array[Rect2]:
	return _rects(TownLayout.TAVERNS)


func pastures() -> Array[Rect2]:
	return _rects(TownLayout.PASTURES)


func market_piles() -> Array[Rect2]:
	return _rects(TownLayout.MARKET_PILES)


func torches() -> Array[Vector2]:
	var out: Array[Vector2] = []
	out.assign(TownLayout.TORCHES)
	return out


func ship_at() -> Vector2:
	return TownLayout.SHIP_AT


## Captured Halcyon banners (Crusade War 2): on the outer faces of the south and east walls, which the camera sees, beside the Main Gate
## (its towers stand at x 0.1-1.7 and 3.7-5.3) and the Side Gate (towers at y 6.4-8.0 and 10.0-11.6), clear of the wall towers.
const TROPHY_SPOTS := [
	Vector2(-0.9, 16.05), Vector2(6.5, 16.05), Vector2(16.05, 5.2), Vector2(16.05, 12.5), Vector2(-2.2, 16.05), Vector2(16.05, 4.0),
]


func trophy_spots() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for p: Vector2 in TROPHY_SPOTS:
		out.append(p)
	return out


## Exactly the rects TownFloor painted from TownLayout before the city format, in the same order.
func floor_areas() -> Dictionary:
	var building_yards: Array[Rect2] = [TownLayout.TEMPLE.grow(0.35), TownLayout.SMITHY.grow(0.3),
		TownLayout.WORKSHOP.grow(0.3), TownLayout.CARPENTER.grow(0.3), TownLayout.CARPENTER_YARD.grow(0.2)]
	for t: Rect2 in TownLayout.TAVERNS:
		building_yards.append(t.grow(0.3))
	var farm := _rects(TownLayout.BARNS)
	farm.append_array([TownLayout.WINDMILL, TownLayout.WATERMILL])
	var plazas: Array[Rect2] = [TownLayout.MARKET_SQUARE, TownLayout.CITADEL_COURT, TownLayout.FOUNTAIN_PLAZA]
	var yards: Array[Rect2] = [TownLayout.BARRACKS_YARD]
	var crossings: Array[Rect2] = [TownLayout.BRIDGE]
	return {
		&"plazas": plazas, &"yards": yards, &"gate_plazas": _rects(TownLayout.GATE_PLAZAS),
		&"building_yards": building_yards, &"farm": farm, &"crossings": crossings,
	}


func trails() -> Array:
	return TownLayout.TRAILS.duplicate(true)


func road_trails() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for line: Array in TownLayout.ROAD_TRAILS:
		out.append({"points": line.duplicate(), "width": 0.5})
	return out


func outcrops() -> Array:
	return TownLayout.OUTCROPS.duplicate(true)


## The Main Gate's plaza (its ruts north-south, down the plaza's middle) and the Side Gate's (west-east, along the east
## road at y 9).
func rosettes() -> Array[Dictionary]:
	var r: Array = TownLayout.ROSETTES
	var out: Array[Dictionary] = [
		{"at": r[0][0], "radius": r[0][1], "along_y": true, "across": (TownLayout.GATE_PLAZAS[0] as Rect2).get_center().x},
		{"at": r[1][0], "radius": r[1][1], "along_y": false, "across": 9.0},
	]
	return out


func boats() -> Array[Vector2]:
	return _points(TownLayout.BOATS)


func scarecrows() -> Array[Vector2]:
	return _points(TownLayout.SCARECROWS)


func signposts() -> Array[Vector2]:
	return _points(TownLayout.SIGNPOSTS)


func carts() -> Array[Vector2]:
	return _points(TownLayout.CARTS)


func citadel_origin() -> Vector2:
	return TownLayout.CITADEL_ORIGIN


func landmark(name: StringName) -> Rect2:
	return LANDMARKS.get(name, Rect2())


func place(name: StringName) -> Vector2:
	return PLACES.get(name, Vector2.INF)


func gate_towers() -> Array[Rect2]:
	return _rects(TownLayout.GATE_TOWERS)


func barns() -> Array[Rect2]:
	return _rects(TownLayout.BARNS)


## Aldermere's consts are the source of truth for its missions: it never overrides one (v0.12).
func mission_overrides(_mission_id: String) -> Dictionary:
	return {}


static func _points(src: Array) -> Array[Vector2]:
	var out: Array[Vector2] = []
	out.assign(src)
	return out


## A fresh typed copy of one of TownLayout's (untyped, read-only) Rect2 constants.
static func _rects(src: Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	out.assign(src)
	return out
