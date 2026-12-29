class_name WarLand
extends RefCounted
## The shape of the War Field's land (docs/superpowers/specs/2026-12-29-kak-war-terrain-design.md): where its river's banks run, how far the water
## lies below the meadow, how the ground swells, where men have trodden it. Pure data in ground units, a function of the night's layout only;
## looks only: WarField alone says where anyone may walk. `--terrain=old` keeps the ground as it was (WarFieldFloor's own bake).

## The water lies this many px below the meadow.
const SINK := 15.0
## The banks wander inward from the stream's edges by EDGE_LEAST to EDGE_MOST, never outward: a man beside the water stands on grass.
const EDGE_LEAST := 0.05
const EDGE_MOST := 0.53
## The banks' line reaches past the map both ways, a point every BANK_STEP.
const BANK_FROM := -40.0
const BANK_TO := 40.0
const BANK_STEP := 0.25
## The river runs straight, its whole bed wide, for this far either side of the crossing's middle, and widens to it over BRIDGE_EASE.
const BRIDGE_REACH := 3.0
const BRIDGE_EASE := 2.5

## The ground's swells lie on a grid this wide (ground units); between its points the shader draws a smooth curve.
const RISE_CELL := 1.0

static var forced_old := false
static var _read := false
static var _old := false


## The field as it was before the redesign (`--terrain=old`): for comparing the two.
static func old() -> bool:
	if not _read:
		_read = true
		_old = "--terrain=old" in OS.get_cmdline_user_args()
	return forced_old or _old


## The water's west and east edge (ground x) at `y`.
static func banks(f: WarField, y: float) -> Vector2:
	var near := smoothstep(BRIDGE_REACH, BRIDGE_REACH + BRIDGE_EASE, absf(y - f.ford_y()))
	var most := EDGE_MOST - EDGE_LEAST
	var west := 0.5 + 0.34 * sin(y * 0.63 + 1.3) + 0.16 * sin(y * 1.71 + 0.4)
	var east := 0.5 + 0.34 * sin(y * 0.55 + 4.1) + 0.16 * sin(y * 1.93 + 2.2)
	return Vector2(WarField.STREAM_X + EDGE_LEAST + most * west * near,
		WarField.STREAM_X + WarField.STREAM_W - EDGE_LEAST - most * east * near)


## The banks as a texture one row high: red the west edge, green the east one, less the stream's own x.
static func bank_texture(f: WarField) -> ImageTexture:
	var n := roundi((BANK_TO - BANK_FROM) / BANK_STEP) + 1
	var img := Image.create(n, 1, false, Image.FORMAT_RGF)
	for i in n:
		var b := banks(f, BANK_FROM + float(i) * BANK_STEP)
		img.set_pixel(i, 0, Color(b.x - WarField.STREAM_X, b.y - WarField.STREAM_X, 0.0))
	return ImageTexture.create_from_image(img)


## How high the ground swells at `g`, 0 to 1: the archers' hill, and low slow swells in the meadows. Level where the armies need it: on the road and
## the crossing, along the river, in Halcyon's camp and before the wall. Seen as light and shade only.
static func rise(f: WarField, g: Vector2) -> float:
	var h := WarField.HILL
	var c := h.get_center()
	var q := Vector2((g.x - c.x) / (h.size.x * 0.5 + 1.4), (g.y - c.y) / (h.size.y * 0.5 + 1.4)).length()
	q += (TownFloor._noise(g * 0.42 + Vector2(11.0, 3.0)) - 0.5) * 0.24
	var hill := 1.0 - smoothstep(0.60, 1.04, q)
	var level := smoothstep(1.2, 5.0, absf(g.x - WarField.STREAM_X - WarField.STREAM_W * 0.5) - WarField.STREAM_W * 0.5)
	level *= smoothstep(WarField.CAMP.end.x, WarField.CAMP.end.x + 5.0, g.x) * (1.0 - smoothstep(27.0, 32.0, g.x))
	if level <= 0.0:
		return 0.0
	level *= smoothstep(1.4, 5.2, WarFarm.road_dist(f.road(), g))
	var n := TownFloor._noise(g * 0.16 + Vector2(40.0, 7.0))
	return maxf(hill * minf(1.0, level * 2.0), clampf((n - 0.42) * 1.9, 0.0, 0.55) * level)


## rise() over WarFieldFloor.area(), a texel for every RISE_CELL (its middle).
static func rise_texture(f: WarField) -> ImageTexture:
	var a := WarFieldFloor.area()
	var n := Vector2i((a.size / RISE_CELL).round())
	var data := PackedFloat32Array()
	data.resize(n.x * n.y)
	for j in n.y:
		for i in n.x:
			data[j * n.x + i] = rise(f, a.position + (Vector2(i, j) + Vector2(0.5, 0.5)) * RISE_CELL)
	return ImageTexture.create_from_image(Image.create_from_data(n.x, n.y, false, Image.FORMAT_RF, data.to_byte_array()))


## Where the water is drawn for something that stands in it at `g`: SINK px lower than the meadow would be.
static func on_water(g: Vector2) -> Vector2:
	return Iso.ground_to_screen(g) + Vector2(0.0, SINK)


## Where the foot of piece `d` ({set, at}) is drawn (screen px): the reeds stand in the water under the far bank or on the lip of the near one,
## whatever the banks do there; everything else where it is.
static func foot(f: WarField, d: Dictionary) -> Vector2:
	var g: Vector2 = d.at
	if old() or not String(d.set).begins_with("reeds_"):
		return Iso.ground_to_screen(g)
	var b := banks(f, g.y)
	if g.x < WarField.STREAM_X + WarField.STREAM_W * 0.5:
		return on_water(Vector2(b.x + 0.32, g.y))
	return Iso.ground_to_screen(Vector2(b.y + 0.02, g.y))


## The pictures the field's trees and bushes are drawn with now (WarCountry's), of the old ones' size.
const REDRAWN := {"forest_oak_1": "wild_beech_3", "forest_oak_2": "wild_oak_2", "forest_oak_3": "wild_lime_3", "forest_pine_1": "wild_spruce_2",
	"forest_pine_2": "wild_fir_2", "tree_lone_oak": "wild_young_oak_1", "tree_birch": "wild_birch_2", "tree_lone_pine": "wild_fir_2",
	"rock_1": "wild_stone_1", "rock_2": "wild_stone_2", "rock_3": "wild_stone_3", "boulder_1": "wild_stone_1", "boulder_2": "wild_stone_3",
	"boulder_3": "wild_stone_4", "rock_small_1": "wild_stone_6", "rock_small_2": "wild_stone_6",
	"bush_1": "wild_bush_1", "bush_2": "wild_bush_2", "bush_3": "wild_bush_3", "reeds_1": "river_reeds_1", "reeds_2": "river_reeds_2"}


## The picture a piece is drawn with: on the new land the trees, bushes and reeds are the redrawn ones.
static func picture(set: String) -> String:
	return set if old() else String(REDRAWN.get(set, set))


## Whether a piece is drawn mirrored: never a redrawn one, whose light comes from the upper left.
static func mirrored(d: Dictionary) -> bool:
	return d.get("flip", false) and (old() or not REDRAWN.has(d.set))


## Whether `g` (ground units, at the meadow's height) lies between the banks.
static func in_bed(f: WarField, g: Vector2) -> bool:
	var b := banks(f, g.y)
	return g.x > b.x and g.x < b.y


## The field on the screen, while its river is drawn sunk (WarFieldArt sets it; never in a headless run). For drawing only.
static var here: WarField = null
## The bridge's deck covers the river this far either side of the crossing's middle.
const DECK_HALF := 2.3


## Whether `g` is water on the field on the screen: between the banks and not on the bridge.
static func wet(g: Vector2) -> bool:
	return here != null and g.x > WarField.STREAM_X and g.x < WarField.STREAM_X + WarField.STREAM_W and absf(g.y - here.ford_y()) > DECK_HALF and in_bed(here, g)


## How many px lower than the meadow a man at `g` is drawn: SINK in the river, where a wide line's ranks wade, 0 on land. He goes down the far bank
## in a step and comes up the near one slowly, so he is never drawn on the near meadow.
static func dip(g: Vector2) -> float:
	if not wet(g):
		return 0.0
	var b := banks(here, g.y)
	return roundf(SINK * minf(1.0, minf((g.x - b.x) / 0.35, b.y - g.x)))


## The ways men and carts have worn (GroundSkin's list): the road, wide and rutted.
static func ways(road: PackedVector2Array) -> Array:
	var out: Array = []
	var along := 0.0
	for i in road.size() - 1:
		out.append([road[i], road[i + 1], 0.72, GroundSkin.Way.ROAD, along])
		along += road[i].distance_to(road[i + 1])
	out.append_array(WarVillage.lanes(road))
	return out


## Where men trod in 102 whole battles (tools/dev/field_heat.gd: every road, crossing, flank and rear, both sizes of host): one line for each ground
## unit of y from -24, one letter for each of x from -40: `.` nobody, `+` under ten man-seconds in all, `#` more. For building only: anything solid the
## redesign adds stands where nobody trod. Not read in play.
const STEPS := "res://tools/dev/refs/war_footsteps.txt"


static func steps() -> PackedStringArray:
	return FileAccess.get_file_as_string(STEPS).strip_edges().split("\n", false) if FileAccess.file_exists(STEPS) else PackedStringArray()


## Whether anyone trod on `r` (ground units) in those battles. Off the map nobody did.
static func walked(r: Rect2) -> bool:
	var lines := steps()
	for y in range(floori(r.position.y), ceili(r.end.y)):
		for x in range(floori(r.position.x), ceili(r.end.x)):
			var j := y + 24
			var i := x + 40
			if j >= 0 and j < lines.size() and i >= 0 and i < lines[j].length() and lines[j][i] != ".":
				return true
	return false
