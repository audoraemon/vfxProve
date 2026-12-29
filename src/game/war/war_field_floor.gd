class_name WarFieldFloor
extends Node2D
## The War Field's ground (Crusade War dressing pass): the town's own meadow, forest floor, packed earth, dirt trails, cobbles and water palettes
## (TownFloor's), painted ONCE into a texture and drawn as one quad, the way TownFloor bakes the town (a SubViewport that renders once: the
## ground-unit shapes under the iso basis, then the screen-pixel tufts, flowers and pebbles). Headless has no renderer: nothing is baked, nothing
## is drawn.
##
## What it paints, west to east: forest floor round the field and meadow in organic patches; the battle lane, trampled earth worn into the grass
## either side of the road and fading out at the camp and at the wall; Halcyon's camp ground and the scorch of its fires; our camps' trodden
## corners; the road, rutted; the stream with wet banks, glints and the ford's gravel and stepping stones; the hill's lighter grass; the wood's
## dark floor; and, behind the wall, the cobbled street of the besieged town.

const PIXEL_AA := preload("res://src/core/pixel_aa.gdshader")
## How far the baked ground reaches past the map (the camera's zoomed-out view past the field's edge); beyond it WarFieldArt lays a dark fill.
const MARGIN := 8.0
## The new land's own reach: as far past the map as every town's ground (TownFloor.FILL_MARGIN), and north over the high land. No corner of the
## camera's view leaves it (WarFieldCity.drawn()), so nothing past it is painted with care.
const NORTH := 18.0
## ... and east over the besieged town (WarTown).
const EAST := 12.0
const CELL := 0.25
const DETAIL_COUNT := 76000
## The tufts and flowers when the textures carry the grass (tune).
const DETAIL_TEXTURED := 24000
const DETAIL_AREA := 80.0 * 48.0 * 1.45
## The cobbles start where the wall's west face is (the wall's own foot is the dark stone under its sprites).
const WALL_X := 35.0
const COBBLE_X := 35.6
const LANE_HALF := 6.4
const ROAD_HALF := 0.85
const DARK_STONE := Color("6a675f")

const Z_NONE := 0
const Z_MEADOW := 1
const Z_FOREST := 2
const Z_EARTH := 3
const Z_COBBLE := 4
const Z_WATER := 5
const Z_CAMP := 6
const Z_FORD := 7
const Z_WHEAT := 8
const Z_PLOW := 9
const Z_STUBBLE := 10
const Z_BURNT := 11

## The crops' colours (the town's own field sprites' golds and browns).
const WHEAT_DAY: Array[Color] = [Color("d2b152"), Color("c29a3c"), Color("dec066"), Color("ad8532")]
const PLOW_DAY: Array[Color] = [Color("6e4f35"), Color("5a3f2a"), Color("7c5a3d"), Color("4a3322")]
const STUBBLE_DAY: Array[Color] = [Color("a89a58"), Color("95894c"), Color("b5a866"), Color("857a42")]
const BURNT_DAY: Array[Color] = [Color("2f2a25"), Color("3d352c"), Color("25211d"), Color("4a4036")]

## The crops' colours as this night's look has them: the ground's own grass is graded dark at NIGHT, so the gold and brown take the same moon-grade (DAY: as drawn).
const CROP_NIGHT := Color(0.92, 0.88, 0.96)
var _crop_wheat: Array[Color] = []
var _crop_plow: Array[Color] = []
var _crop_stubble: Array[Color] = []
var _crop_burnt: Array[Color] = []
var field: WarField
## The living water in its bed (null on the old terrain and in a headless run).
var river: WarRiver
## The falls on the high land north of the field (as the river).
var falls: WarFall
## Everything that stands on the field ({set, at, up, flip}: WarFieldArt gives it): what casts a shadow.
var standing: Array[Dictionary] = []
## Those of them that are painted into the ground (WarCountry.back()).
var country: Array[Dictionary] = []
var _texture: Texture2D
var _origin := Vector2.ZERO
var _road := PackedVector2Array()
var _fires: Array[Vector2] = []
## Whether the ground is painted from texture files (WarFieldTerrain.ready()) and not CW2's palette fills.
var _tex := false
## How long the last bake took on the CPU in ms (the zone map and the nodes; the GPU draw is not counted): the bench line prints it.
static var last_bake_ms := 0.0


class GroundPaint extends Node2D:
	var floor_node: WarFieldFloor

	func _draw() -> void:
		floor_node.paint_ground(self)


## One screen-space quad under the strokes, drawn by the terrain shader (the textured ground).
class TerrainPaint extends Node2D:
	var size := Vector2.ZERO

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)


class DetailPaint extends Node2D:
	var floor_node: WarFieldFloor

	func _draw() -> void:
		floor_node.paint_detail(self)


## The baked litter: WarFieldDressing.baked() stamped from the one atlas, over everything the bake painted.
class DecalPaint extends Node2D:
	var floor_node: WarFieldFloor

	func _draw() -> void:
		for d: Dictionary in WarFieldDressing.baked(floor_node.field):
			if WarLand.old() or floor_node.keeps(d):
				WarFieldAtlas.draw(self, d.set, Iso.ground_to_screen(d.at).round(), d.flip)


## The shadows of all that stands on the field, painted once: each picture laid down away from the sun, as the towns' are (TownShadows.SUN), all of them
## one flat shade however many overlap. None falls into the river: its water is drawn only where the ground's picture says so.
class ShadePaint extends Node2D:
	## How far a shadow reaches along +x (ground units) for each px of the picture's height.
	const SHADE_REACH := 0.0153
	## A picture this wide (px) stands on more than one point: its shadow starts along its whole base, not at its foot.
	const WIDE := 38.0
	const WALL_SLOPE := 0.6
	## The first and last column of the base, where the picture reaches further than what it shows does on the ground (the mill's sails).
	const BASES := {"windmill": Vector2i(57, 106)}

	var pieces: Array[Dictionary] = []
	## Shade that is no picture's: the town wall's, on the ground behind it (ground units).
	var plain: Array[Rect2] = []
	var _picture: Image
	var _known := {}

	func _draw() -> void:
		var tex := WarFieldAtlas.texture()
		draw_set_transform_matrix(Iso.BASIS)
		for r in plain:
			draw_rect(r, Color.WHITE)
		for d in pieces:
			if not WarFieldAtlas.has(d.set):
				continue
			var a := WarFieldAtlas.anchor(d.set)
			if d.at.x + a.y * SHADE_REACH > WarField.STREAM_X - 0.1 and d.at.x < WarField.STREAM_X + WarField.STREAM_W + 0.3:
				continue
			var side := -1.0 if d.get("flip", false) else 1.0
			var r := WarFieldAtlas.rect(d.set)
			if r.size.x < WIDE or _is_tree(d.set):
				draw_set_transform_matrix(Transform2D(Vector2(side, 0.0), -TownShadows.SUN, WarCountry.foot(d)))
				draw_texture_rect_region(tex, Rect2(-a, r.size), r)
				continue
			var feet := _feet(d.set)
			for x in feet.size():
				var on := WarCountry.foot(d) + Vector2((float(x) - a.x) * side, feet[x] - a.y)
				var next := feet[mini(x + 1, feet.size() - 1)] - feet[x]  # (each column reaches the next one's foot: no gap between them)
				draw_set_transform_matrix(Transform2D(Vector2(side, next), -TownShadows.SUN, on))
				draw_texture_rect_region(tex, Rect2(0.0, -feet[x], 1.3, feet[x]), Rect2(r.position + Vector2(x, 0.0), Vector2(1.0, feet[x])))

	static func _is_tree(n: String) -> bool:
		return n.begins_with("tree_") or n.begins_with("forest_") or n.begins_with("wild_")

	## Where each column of picture `n` stands on the ground (px below its top): its lowest painted px, but never rising faster than a wall does as
	## it runs away from the lowest corner (eaves and shafts hang in the air), and level past the ends of its base.
	func _feet(n: String) -> PackedFloat32Array:
		if _known.has(n):
			return _known[n]
		if _picture == null:
			_picture = WarFieldAtlas.texture().get_image()
			if _picture.is_compressed():
				_picture.decompress()
		var r := Rect2i(WarFieldAtlas.rect(n))
		var out := PackedFloat32Array()
		out.resize(r.size.x)
		for x in r.size.x:
			for y in range(r.size.y - 1, -1, -1):
				if _picture.get_pixel(r.position.x + x, r.position.y + y).a > 0.5:
					out[x] = float(y + 1)
					break
		var base: Vector2i = BASES.get(n.trim_suffix("_damaged"), Vector2i(0, r.size.x - 1))
		var corner := base.x
		for x in range(base.x, base.y + 1):
			if out[x] > out[corner]:
				corner = x
		for x in range(corner + 1, r.size.x):
			out[x] = maxf(out[x], out[x - 1] - WALL_SLOPE) if x <= base.y else out[base.y]
		for x in range(corner - 1, -1, -1):
			out[x] = maxf(out[x], out[x + 1] - WALL_SLOPE) if x >= base.x else out[base.x]
		_known[n] = out
		return out


## The high land's and the west's trees, stones and windmill (WarCountry.back()).
class CountryPaint extends Node2D:
	var pieces: Array[Dictionary] = []

	func _draw() -> void:
		WarCountry.draw(self, pieces)


## What the rich ground keeps of the old strokes: the camp fires' scorch.
class KeptPaint extends Node2D:
	var floor_node: WarFieldFloor

	func _draw() -> void:
		floor_node.paint_kept(self)


func setup(f: WarField, fires: Array[Vector2]) -> WarFieldFloor:
	field = f
	var k := CROP_NIGHT if TownLook.active == Town.Look.NIGHT else Color.WHITE
	_crop_wheat = _toned(WHEAT_DAY, k)
	_crop_plow = _toned(PLOW_DAY, k)
	_crop_stubble = _toned(STUBBLE_DAY, k)
	_crop_burnt = _toned(BURNT_DAY, k)
	_road = PackedVector2Array([Vector2(area().position.x, f.road()[0].y)])  # (Crusade War 4: the road comes in from the west, through the edge's trees and the camp)
	_road.append_array(f.road())
	_fires = fires
	_tex = WarFieldTerrain.ready()
	name = "Ground"
	return self


static func _toned(base: Array[Color], k: Color) -> Array[Color]:
	var out: Array[Color] = []
	for c in base:
		out.append(Color(c.r * k.r, c.g * k.g, c.b * k.b, c.a))
	return out


static func area() -> Rect2:
	if WarLand.old():
		return WarField.MAP.grow(MARGIN)
	return WarField.MAP.grow(TownFloor.FILL_MARGIN).grow_side(SIDE_TOP, NORTH - TownFloor.FILL_MARGIN).grow_side(SIDE_RIGHT, EAST - TownFloor.FILL_MARGIN)


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		_bake()


## Whether the ground has been painted into its texture (a headless run never does).
func baked() -> bool:
	return _texture != null


func _bake() -> void:
	var t0 := Time.get_ticks_usec()
	var bounds := _iso_bounds(area())
	var vp := SubViewport.new()
	vp.name = "FloorBake"
	vp.size = Vector2i(ceili(bounds.size.x), ceili(bounds.size.y))
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var iso := Transform2D.IDENTITY.translated(-bounds.position) * Iso.BASIS
	if WarLand.old():
		if _tex:
			vp.add_child(_terrain_quad(vp.size, bounds.position))
		var ground := GroundPaint.new()
		ground.floor_node = self
		ground.transform = iso
		vp.add_child(ground)
		var detail := DetailPaint.new()
		detail.floor_node = self
		detail.position = -bounds.position
		vp.add_child(detail)
	# The flat litter (shields, spears, bones, tufts, puddles) stamped over the ground and its strokes, last (CW3 Task 5).
	var decals := DecalPaint.new()
	decals.floor_node = self
	decals.position = -bounds.position
	add_child(vp)
	if WarLand.old():
		vp.add_child(decals)
	else:
		var kept := KeptPaint.new()
		kept.floor_node = self
		kept.transform = iso
		var shapes := ShadePaint.new()
		shapes.pieces = standing
		shapes.plain = WarTown.shades()
		shapes.position = -bounds.position
		shapes.material = ShaderMaterial.new()
		(shapes.material as ShaderMaterial).shader = preload("res://src/game/war/war_shade.gdshader")
		var wild := CountryPaint.new()
		wild.pieces = country
		wild.position = -bounds.position
		WarGround.build(self, vp, bounds.position, [kept, decals], shapes, [wild])
	_texture = vp.get_texture()
	_origin = bounds.position
	var mat := ShaderMaterial.new()
	mat.shader = PIXEL_AA
	material = mat
	if not WarLand.old():
		river = WarRiver.new().setup(field, self)
		add_child(river)
		falls = WarFall.new().setup(field, self)
		falls.hide()  # until the rock behind them is painted (WarGround)
		add_child(falls)
	queue_redraw()
	last_bake_ms = float(Time.get_ticks_usec() - t0) / 1000.0


func _draw() -> void:
	if _texture != null:
		draw_texture(_texture, _origin)


static func _iso_bounds(r: Rect2) -> Rect2:
	var box := Rect2(Iso.ground_to_screen(r.position), Vector2.ZERO)
	for c in [Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		box = box.expand(Iso.ground_to_screen(c))
	return box


## The baked ground and the screen point of its first pixel (null until it is made).
func texture() -> Texture2D:
	return _texture


func texture_origin() -> Vector2:
	return _origin


## The road from the drawn ground's west edge to the gate.
func whole_road() -> PackedVector2Array:
	return _road


# --- What is where -----------------------------------------------------------------------------------

## The road's y at x (the polyline's), for the lane to follow.
func road_y(x: float) -> float:
	for i in _road.size() - 1:
		var a := _road[i]
		var b := _road[i + 1]
		if x >= minf(a.x, b.x) and x <= maxf(a.x, b.x) and not is_equal_approx(a.x, b.x):
			return lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
	return _road[0].y if x < _road[0].x else _road[_road.size() - 1].y


## How trampled the ground is at `g`, 0..1: worn round the road between the camp and the wall, thinning out toward the lane's edge, the camp and
## the wall, ragged by noise. The hill and the wood are never trampled.
func lane(g: Vector2) -> float:
	return lane_on(_road, g)


## lane() for a road (pure, no floor needed): the dressing places its tall pieces off the trampled lane with it.
static func lane_on(road: PackedVector2Array, g: Vector2) -> float:
	if g.x < -31.0 or g.x > WALL_X - 0.2 or WarField.HILL.grow(0.5).has_point(g) or WarField.WOOD.has_point(g):
		return 0.0
	var half := LANE_HALF + (TownFloor._noise(Vector2(g.x * 0.3, 3.0)) - 0.5) * 5.0
	var d := absf(g.y - WarFarm.road_y(road, g.x)) / half
	var ends := smoothstep(-31.0, -26.0, g.x) * (1.0 - smoothstep(32.0, WALL_X - 0.2, g.x) * 0.55)
	return clampf((1.0 - d) * ends * 1.15, 0.0, 1.0)


func _near_road(g: Vector2, dist: float) -> bool:
	for i in _road.size() - 1:
		if TownFloor._seg_dist(g, _road[i], _road[i + 1]) < dist:
			return true
	return false


func _in_stream(g: Vector2) -> bool:
	if g.x < WarField.STREAM_X or g.x > WarField.STREAM_X + WarField.STREAM_W:
		return false
	return not field.ford().has_point(g)


## Which ground `g` is, for the tufts and pebbles (the Z_ constants).
func zone(g: Vector2) -> int:
	if g.x >= COBBLE_X:
		return Z_COBBLE
	if _in_stream(g):
		return Z_WATER
	if field.ford().grow(0.1).has_point(g):
		return Z_FORD
	if _near_road(g, 0.9) or lane(g) > 0.55:
		return Z_EARTH
	var fld := WarFarm.field_at(g)
	if not fld.is_empty() and lane(g) < 0.3 and _in_field(fld.rect, g):
		match String(fld.kind):
			"wheat": return Z_WHEAT
			"plow": return Z_PLOW
			"stubble": return Z_STUBBLE
			"burnt": return Z_BURNT
	var st := WarFarm.strip_at(_road, g)
	if not st.is_empty() and lane(g) < 0.3 and float(st.edge) > TownFloor._noise(g * 2.4 + Vector2(14, 6)) * 0.7 - 0.05:
		match String(st.strip.kind):
			"wheat": return Z_WHEAT
			"plow": return Z_PLOW
			"stubble": return Z_STUBBLE
			"burnt": return Z_BURNT
	if WarField.CAMP.has_point(g) and g.x < -29.0:
		return Z_CAMP
	for c: Vector2 in _camp_centres():
		if g.distance_to(c) < 2.6:
			return Z_CAMP
	var m := WarField.MAP
	if not m.grow(-1.2).has_point(g) or WarField.WOOD.has_point(g):
		return Z_FOREST
	return Z_MEADOW


## The centres of our two corner camps (between their tents).
func _camp_centres() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var tents := WarField.OUR_TENTS
	for i in range(0, tents.size(), 2):
		out.append((tents[i].get_center() + tents[i + 1].get_center()) * 0.5)
	return out


## Whether baked litter `d` (WarFieldDressing) lies on the rich ground: none in the river or on its bridge, and none of the pieces that stood in for the
## grass, stones and earth the ground now has of its own.
func keeps(d: Dictionary) -> bool:
	var g: Vector2 = d.at
	if g.x > WarField.STREAM_X - 0.7 and g.x < WarField.STREAM_X + WarField.STREAM_W + 0.7:
		return false
	for own: String in ["tuft_", "stones_", "mud_", "puddle_"]:
		if String(d.set).begins_with(own):
			return false
	for r in WarVillage.solids():
		if r.grow(0.3).has_point(g):
			return false
	return true


func paint_kept(ci: CanvasItem) -> void:
	_scorch(ci)


# --- The zone map (the textured ground's CPU half) ---------------------------------------------------

## Whether the CW2 palette fills run (no texture file): the fallback look, byte for byte.
func uses_fills() -> bool:
	return not _tex


## The terrain quad: the shader that paints every pixel from the zone map and the swatches. `origin` is the bake's top-left in screen pixels.
func _terrain_quad(size: Vector2i, origin: Vector2) -> TerrainPaint:
	var q := TerrainPaint.new()
	q.name = "TerrainPaint"
	q.size = Vector2(size)
	var night: bool = TownLook.active == Town.Look.NIGHT
	var rects: Array[Vector4] = []
	var crops: Array[Vector4] = []
	for id in WarFieldTerrain.SLOTS:
		var r := WarFieldTerrain.rect(id) if (id >= 1 and id <= WarFieldTerrain.T_COBBLE) or WarFieldTerrain.VARIANTS.has(id) else Rect2(0, 0, 1, 1)
		rects.append(Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
		crops.append(Vector4(0, 0, 0, 1.0 if id in WarFieldTerrain.CROPS else 0.0))
	var a := area()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/game/war/war_field_terrain.gdshader")
	mat.set_shader_parameter("zone_map", ImageTexture.create_from_image(zone_map()))
	mat.set_shader_parameter("swatches", WarFieldTerrain.texture())
	mat.set_shader_parameter("swatch_rects", rects)
	mat.set_shader_parameter("swatch_crop", crops)
	mat.set_shader_parameter("crop_night", Vector3(CROP_NIGHT.r, CROP_NIGHT.g, CROP_NIGHT.b))
	mat.set_shader_parameter("area_origin", a.position)
	mat.set_shader_parameter("cell", CELL)
	mat.set_shader_parameter("area_cells", Vector2(roundi(a.size.x / CELL), roundi(a.size.y / CELL)))
	mat.set_shader_parameter("screen_origin", origin)
	mat.set_shader_parameter("night", 1.0 if night else 0.0)
	q.material = mat
	return q


## The ground as a picture of ids: one texel per CELL over area(), R = the terrain (WarFieldTerrain.T_*), G = wear (lane(), 0..1 as 0..255), B = edge
## noise. Pure and deterministic per layout (a headless test reads it); the shader dithers the ids' borders and wears the meadow by G.
## Everything that depends only on the column (the lane, the crops, camps and hill that reach it) is worked out once per column.
func zone_map() -> Image:
	var a := area()
	var nx := roundi(a.size.x / CELL)
	var ny := roundi(a.size.y / CELL)
	var data := PackedByteArray()
	data.resize(nx * ny * 3)
	var road_mask := _road_mask(a, nx, ny)
	var ford := field.ford()
	var ford_g := ford.grow(0.1)
	var m := WarField.MAP
	var camps := _camp_centres()
	var hill := WarField.HILL
	var hill_big := hill.grow(1.4)
	var hill_lane := hill.grow(0.5)
	var wood := WarField.WOOD
	var wood_near := wood.grow(1.1)
	var sx := WarField.STREAM_X
	var sw := WarField.STREAM_W
	var rich := not WarLand.old()
	var fields := WarFarm.fields()
	for i in nx:
		var cx := a.position.x + (float(i) + 0.5) * CELL
		var ry := road_y(cx)
		var lane_on := cx >= -31.0 and cx <= WALL_X - 0.2
		var half := LANE_HALF + (TownFloor._noise(Vector2(cx * 0.3, 3.0)) - 0.5) * 5.0
		var ends := smoothstep(-31.0, -26.0, cx) * (1.0 - smoothstep(32.0, WALL_X - 0.2, cx) * 0.55)
		var in_cobble := cx >= COBBLE_X
		var in_stream := cx >= sx and cx <= sx + sw
		var on_bank := (cx >= sx - 0.35 and cx < sx) or (cx > sx + sw and cx <= sx + sw + 0.35)
		var hill_col := cx >= hill_big.position.x and cx <= hill_big.end.x
		var hill_lane_col := cx >= hill_lane.position.x and cx <= hill_lane.end.x
		var wood_col := cx >= wood.position.x and cx <= wood.end.x
		var wood_near_col := cx >= wood_near.position.x and cx <= wood_near.end.x
		var out_x := maxf(m.position.x - cx, cx - m.end.x)
		var fields_here: Array[Dictionary] = []
		for f: Dictionary in fields:
			var fr: Rect2 = f.rect
			if cx >= fr.position.x and cx <= fr.end.x:
				fields_here.append(f)
		var strips_here: Array[Dictionary] = []
		for sp: Dictionary in WarFarm.STRIPS:
			if cx >= float(sp.x0) and cx <= float(sp.x1):
				strips_here.append(sp)
		var camps_here: Array[Vector2] = []
		for cc: Vector2 in camps:
			if absf(cx - cc.x) < 2.6:
				camps_here.append(cc)
		var village := rich and cx < -13.0
		var camp_col := cx < -29.0 and cx >= WarField.CAMP.position.x and cx <= WarField.CAMP.end.x
		for j in ny:
			var cy := a.position.y + (float(j) + 0.5) * CELL
			var c := Vector2(cx, cy)
			var wear := 0.0
			var id := 0
			var out := maxf(out_x, maxf(m.position.y - cy, cy - m.end.y))
			if in_cobble and rich and cy >= m.position.y:
				id = WarTown.ground(c)
			elif in_cobble and not rich:
				id = WarFieldTerrain.T_COBBLE
			elif in_stream and not ford.has_point(c):
				id = WarFieldTerrain.T_WATER
			elif in_stream and ford_g.has_point(c):
				id = WarFieldTerrain.T_FORD
			elif on_bank and (cy < ford_g.position.y or cy > ford_g.end.y):
				id = WarFieldTerrain.T_BANK
			elif road_mask[j * nx + i] != 0:
				id = WarFieldTerrain.T_ROAD
			elif out >= 1.26 or (rich and cy < m.position.y - 0.4):
				id = (WarCountry.ground(c) if cy < m.position.y else _far_ground(c)) if rich else WarFieldTerrain.T_FOREST
			else:
				if lane_on and not (hill_lane_col and hill_lane.has_point(c)) and not (wood_col and wood.has_point(c)):
					wear = clampf((1.0 - absf(cy - ry) / half) * ends * 1.15, 0.0, 1.0)
				if wear > 0.55:
					id = WarFieldTerrain.T_TRAMPLED
				if id == 0 and village and cy > 0.0:
					id = WarVillage.ground(c)
				if id == 0 and wear < 0.3:
					for f: Dictionary in fields_here:
						if (f.rect as Rect2).has_point(c):
							var fr: Rect2 = f.rect
							var fd := minf(minf(cx - fr.position.x, fr.end.x - cx), minf(cy - fr.position.y, fr.end.y - cy))
							# _in_field's own test, the noise only in the 0.65 band where it can decide (its threshold lies in -0.05..0.65)
							if fd > 0.65 or _in_field(fr, c):
								id = _crop_id(String(f.kind))
							break
					if id == 0:
						for sp: Dictionary in strips_here:
							var d := (cy - ry) * float(sp.side)
							if d < float(sp.d0) or d > float(sp.d1):
								continue
							var edge := minf(minf(cx - float(sp.x0), float(sp.x1) - cx), minf(d - float(sp.d0), float(sp.d1) - d))
							if edge > 0.65 or edge > TownFloor._noise(c * 2.4 + Vector2(14, 6)) * 0.7 - 0.05:
								id = _crop_id(String(sp.kind))
							break
				if id == 0:
					if hill_col and (hill.has_point(c) or (hill_big.has_point(c) and TownFloor._noise(c * 2.3 + Vector2(5, 5)) > 0.52)):
						id = WarFieldTerrain.T_HILL
					elif camp_col and WarField.CAMP.has_point(c):
						id = WarFieldTerrain.T_CAMP
					else:
						for cc: Vector2 in camps_here:
							if c.distance_to(cc) < 2.6:
								id = WarFieldTerrain.T_CAMP
								break
				if id == 0:
					id = WarFieldTerrain.T_MEADOW if out < 0.3 and not wood_near_col else _ground_or_forest(c, out, wood_near_col)
			var o := (j * nx + i) * 3
			data[o] = id
			if wear > 0.0:
				data[o + 1] = clampi(int(wear * 255.0 + 0.5), 0, 255)
			data[o + 2] = ((i * 73856093) ^ (j * 19349663)) & 255
	return Image.create_from_data(nx, ny, false, Image.FORMAT_RGB8, data)


## The ground west and south of the map: the village's yards, woods and clearings.
func _far_ground(c: Vector2) -> int:
	var own := WarVillage.ground(c) if c.y > 0.0 else 0
	if own != 0:
		return own
	return WarFieldTerrain.T_FOREST if WarCountry.wooded(c) else WarFieldTerrain.T_MEADOW


## Forest or meadow at `c` (what _forest_floor lays: the wood and a ragged ring round the map's edge; noise only where it can decide).
func _ground_or_forest(c: Vector2, out: float, wood_near_col: bool) -> int:
	if wood_near_col:
		var wd := _outside(WarField.WOOD, c)
		if wd <= 0.0 or (wd < 1.1 and TownFloor._noise(c * 2.2 + Vector2(2, 8)) > 0.38 + wd * 0.5):
			return WarFieldTerrain.T_FOREST
	if out < 0.3:
		return WarFieldTerrain.T_MEADOW
	if out >= 1.26 or out >= 0.3 + TownFloor._noise(c * 1.7) * 1.6 * 0.6:
		return WarFieldTerrain.T_FOREST
	return WarFieldTerrain.T_MEADOW


## The cells within ROAD_HALF of the road's polyline (1 for road), stamped segment by segment.
func _road_mask(a: Rect2, nx: int, ny: int) -> PackedByteArray:
	var mask := PackedByteArray()
	mask.resize(nx * ny)
	for k in _road.size() - 1:
		var p := _road[k]
		var q := _road[k + 1]
		var lo := Vector2(minf(p.x, q.x), minf(p.y, q.y)) - Vector2(ROAD_HALF, ROAD_HALF)
		var hi := Vector2(maxf(p.x, q.x), maxf(p.y, q.y)) + Vector2(ROAD_HALF, ROAD_HALF)
		var i0 := maxi(floori((lo.x - a.position.x) / CELL), 0)
		var i1 := mini(ceili((hi.x - a.position.x) / CELL), nx - 1)
		var j0 := maxi(floori((lo.y - a.position.y) / CELL), 0)
		var j1 := mini(ceili((hi.y - a.position.y) / CELL), ny - 1)
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				var c := a.position + Vector2((float(i) + 0.5) * CELL, (float(j) + 0.5) * CELL)
				if TownFloor._seg_dist(c, p, q) < ROAD_HALF:
					mask[j * nx + i] = 1
	return mask


static func _crop_id(kind: String) -> int:
	match kind:
		"wheat": return WarFieldTerrain.T_WHEAT
		"plow": return WarFieldTerrain.T_PLOW
		"stubble": return WarFieldTerrain.T_STUBBLE
	return WarFieldTerrain.T_BURNT


# --- Ground-unit layer ------------------------------------------------------------------------------

func paint_ground(ci: CanvasItem) -> void:
	# With textures the terrain quad under this layer has painted the meadow, forest, hill, crops, lane, camp ground, road, water and gravel:
	# what is left here are the strokes a texture cannot place (verges, scorch, ruts, banks' pebbles, stepping stones, the cobbles).
	if uses_fills():
		_meadow(ci)
		_forest_floor(ci)
		_hill(ci)
	_farmland(ci)
	if uses_fills():
		_strips(ci)
		_lane(ci)
	_camps(ci)
	_road_paint(ci)
	_stream(ci)
	_town_side(ci)


## Meadow in organic patches (the town's noise quantised into its grass palette), cell by cell.
func _meadow(ci: CanvasItem) -> void:
	var a := area()
	var nx := int(a.size.x / CELL)
	var ny := int(a.size.y / CELL)
	var pal: Array = TownFloor.GRASS
	for j in ny:
		for i in nx:
			var g := a.position + Vector2(i, j) * CELL
			var c := g + Vector2(CELL, CELL) * 0.5
			var v := clampf(TownFloor._noise(c) * 1.25 - 0.12, 0.0, 0.999)
			ci.draw_rect(Rect2(g, Vector2(CELL, CELL)), pal[int(v * pal.size())])


## Forest floor past the map's edge (a ragged edge in noise) and under the wood.
func _forest_floor(ci: CanvasItem) -> void:
	var a := area()
	var pal: Array = TownFloor.FOREST
	var m := WarField.MAP
	var cell := CELL
	var nx := int(a.size.x / cell)
	var ny := int(a.size.y / cell)
	for j in ny:
		for i in nx:
			var g := a.position + Vector2(i, j) * cell
			var c := g + Vector2(cell, cell) * 0.5
			var out := maxf(maxf(m.position.x - c.x, c.x - m.end.x), maxf(m.position.y - c.y, c.y - m.end.y))
			var edge := TownFloor._noise(c * 1.7) * 1.6
			var wd := _outside(WarField.WOOD, c)
			var wood := wd <= 0.0 or (wd < 1.1 and TownFloor._noise(c * 2.2 + Vector2(2, 8)) > 0.38 + wd * 0.5)
			if not wood and out < 0.3 + edge * 0.6:
				continue
			var v := clampf(TownFloor._noise(c + Vector2(9, 4)) * 1.25 - 0.1, 0.0, 0.999)
			ci.draw_rect(Rect2(g, Vector2(cell, cell)), pal[int(v * pal.size())])


## How far `p` is outside `r` (0 inside).
static func _outside(r: Rect2, p: Vector2) -> float:
	return maxf(maxf(r.position.x - p.x, p.x - r.end.x), maxf(maxf(r.position.y - p.y, p.y - r.end.y), 0.0))


## The hill: lighter, sunnier grass with a ragged edge, as the reference's knolls are.
func _hill(ci: CanvasItem) -> void:
	var h := WarField.HILL.grow(1.6)
	var pal: Array = TownFloor.GRASS
	var nx := int(h.size.x / CELL)
	var ny := int(h.size.y / CELL)
	for j in ny:
		for i in nx:
			var g := h.position + Vector2(i, j) * CELL
			var c := g + Vector2(CELL, CELL) * 0.5
			var inner := WarField.HILL.has_point(c)
			var rim := WarField.HILL.grow(1.4).has_point(c) and TownFloor._noise(c * 2.3 + Vector2(5, 5)) > 0.52
			if not inner and not rim:
				continue
			# the middle is lightest; its south and east side shade a touch darker (light from the left)
			var mid := WarField.HILL.get_center()
			var k := clampf(1.0 - absf(c.x - mid.x) / 8.0, 0.0, 1.0) * clampf(1.0 - absf(c.y - mid.y) / 5.5, 0.0, 1.0)
			var v := clampf(TownFloor._noise(c * 1.1) * 1.2 - 0.1 + k * 0.25, 0.0, 0.999)
			var col: Color = pal[int(v * pal.size())]
			ci.draw_rect(Rect2(g, Vector2(CELL, CELL)), col.lightened(0.04 + k * 0.05) if inner else col)


## Whether `g` is inside a field's ragged edge (the same noise the paint uses).
static func _in_field(r: Rect2, g: Vector2) -> bool:
	var d := minf(minf(g.x - r.position.x, r.end.x - g.x), minf(g.y - r.position.y, r.end.y - g.y))
	return d > TownFloor._noise(g * 2.4 + Vector2(14, 6)) * 0.7 - 0.05


## The farmland (WarFarm.FIELDS): wheat in golden furrow bands, ploughed ridges, stubble and burnt ground with a ragged edge, each field's own hedge-side margin
## of darker meadow. Painted before the lane, so the trampled march paths wear through the crops.
func _farmland(ci: CanvasItem) -> void:
	for f: Dictionary in WarFarm.FIELDS:
		var r: Rect2 = f.rect
		var along_x := String(f.along) == "x"
		var pal: Array[Color] = _crop_wheat
		match String(f.kind):
			"plow": pal = _crop_plow
			"stubble": pal = _crop_stubble
			"burnt": pal = _crop_burnt
		var big := r.grow(0.4)
		var nx := int(big.size.x / CELL) if uses_fills() else 0
		var ny := int(big.size.y / CELL)
		for j in ny:
			for i in nx:
				var g := big.position + Vector2(i, j) * CELL
				var c := g + Vector2(CELL, CELL) * 0.5
				if not _in_field(r, c):
					continue
				var local := fposmod((c.y if along_x else c.x), 0.5)
				var n := TownFloor._noise(c * 1.6 + Vector2(31, 9))
				var ridge := local < 0.25
				var col: Color
				if String(f.kind) == "plow":
					col = pal[0] if ridge else pal[3]
					if ridge and n > 0.6:
						col = pal[2]
				else:
					col = pal[0] if ridge else pal[3]
					if n > 0.66:
						col = pal[1]
					elif n < 0.2:
						col = pal[2]
				ci.draw_rect(Rect2(g, Vector2(CELL, CELL)), col)
		# a darker verge of meadow round the field
		for k in int((r.size.x + r.size.y) * 2.0):
			var h := TownFloor._hash(k * 17 + roundi(r.position.x * 3.0), k * 7 + roundi(r.position.y * 3.0))
			var t := float(h % 1000) / 1000.0
			var side := h % 4
			var p := Vector2.ZERO
			match side:
				0: p = Vector2(r.position.x + t * r.size.x, r.position.y - 0.15)
				1: p = Vector2(r.position.x + t * r.size.x, r.end.y + 0.15)
				2: p = Vector2(r.position.x - 0.15, r.position.y + t * r.size.y)
				_: p = Vector2(r.end.x + 0.15, r.position.y + t * r.size.y)
			ci.draw_rect(Rect2(p, Vector2(CELL, CELL)), (TownFloor.GRASS[4] as Color).darkened(0.12))


## The crop strips beside the road (WarFarm.STRIPS), furrows along the road, painted like the fields.
func _strips(ci: CanvasItem) -> void:
	for sp: Dictionary in WarFarm.STRIPS:
		var pal: Array[Color] = _crop_wheat
		match String(sp.kind):
			"plow": pal = _crop_plow
			"stubble": pal = _crop_stubble
			"burnt": pal = _crop_burnt
		var x := float(sp.x0)
		while x < float(sp.x1):
			var ry := WarFarm.road_y(_road, x + CELL * 0.5)
			var d := float(sp.d0)
			while d < float(sp.d1):
				var c := Vector2(x + CELL * 0.5, ry + float(sp.side) * (d + CELL * 0.5))
				var edge := minf(minf(c.x - float(sp.x0), float(sp.x1) - c.x), minf(d + CELL * 0.5 - float(sp.d0), float(sp.d1) - d - CELL * 0.5))
				if edge > TownFloor._noise(c * 2.4 + Vector2(14, 6)) * 0.7 - 0.05:
					var local := fposmod(d, 0.5)
					var n := TownFloor._noise(c * 1.6 + Vector2(31, 9))
					var ridge := local < 0.25
					var col: Color
					if String(sp.kind) == "plow":
						col = pal[0] if ridge else pal[3]
						if ridge and n > 0.6:
							col = pal[2]
					else:
						col = pal[0] if ridge else pal[3]
						if n > 0.66:
							col = pal[1]
						elif n < 0.2:
							col = pal[2]
					ci.draw_rect(Rect2(Vector2(x, ry + float(sp.side) * (d + CELL * 0.5) - CELL * 0.5), Vector2(CELL, CELL)), col)
				d += CELL
			x += CELL


## The battle lane: trampled earth worn into the meadow, ragged, with worn grass (the palette's dry end) where it thins.
func _lane(ci: CanvasItem) -> void:
	var r := Rect2(-31.0, -22.0, WALL_X + 31.0 - 0.2, 44.0)
	var nx := int(r.size.x / CELL)
	var ny := int(r.size.y / CELL)
	for j in ny:
		for i in nx:
			var g := r.position + Vector2(i, j) * CELL
			var c := g + Vector2(CELL, CELL) * 0.5
			var t := lane(c)
			if t <= 0.0:
				continue
			var n := TownFloor._noise(c * 1.7 + Vector2(11, 7))
			var s := t * 1.5 - 0.25 + (n - 0.5) * 0.8
			var col: Color
			if s > 0.8:
				col = (TownFloor.EARTH[int(clampf(n * 1.3, 0.0, 0.999) * 4.0)] as Color).lerp(TownFloor.GRASS[4], 0.22)
			elif s > 0.5:
				col = (TownFloor.EARTH[2 + int(n * 1.9) % 2] as Color).lerp(TownFloor.GRASS[3], 0.45)
			elif s > 0.3:
				col = (TownFloor.GRASS[3 + int(n * 1.9) % 2] as Color).darkened(0.06)
			else:
				continue
			ci.draw_rect(Rect2(g, Vector2(CELL, CELL)), col)


## Halcyon's camp ground (packed earth with a ragged east edge), the scorch of the fires, and our two corner camps' trodden ground.
func _camps(ci: CanvasItem) -> void:
	var camp := WarField.CAMP.grow(0.0)
	var a := Rect2(camp.position.x - 2.0, camp.position.y - 1.5, camp.size.x + 5.0, camp.size.y + 3.0)
	var nx := int(a.size.x / CELL) if uses_fills() else 0
	var ny := int(a.size.y / CELL)
	for j in ny:
		for i in nx:
			var g := a.position + Vector2(i, j) * CELL
			var c := g + Vector2(CELL, CELL) * 0.5
			var n := TownFloor._noise(c * 1.9 + Vector2(3, 17))
			var inside := c.x < camp.end.x - 0.4 and c.y > camp.position.y + 0.3 and c.y < camp.end.y - 0.3
			var rag := c.x < camp.end.x + 1.8 and c.x >= camp.end.x - 0.4 and n > (c.x - camp.end.x + 0.4) / 2.2 + 0.1
			var ridge := (c.y < camp.position.y + 0.3 or c.y > camp.end.y - 0.3) and c.y > camp.position.y - 1.3 and c.y < camp.end.y + 1.3 and n > 0.62 and c.x < camp.end.x
			if not (inside or rag or ridge):
				continue
			if inside and n > 0.8:
				# a patch of dry grass the feet have not killed
				ci.draw_rect(Rect2(g, Vector2(CELL, CELL)), (TownFloor.GRASS[4] as Color).lerp(TownFloor.EARTH[2], 0.45))
				continue
			var pal: Array = TownFloor.EARTH
			ci.draw_rect(Rect2(g, Vector2(CELL, CELL)), (pal[int(clampf(n * 1.3, 0.0, 0.999) * pal.size())] as Color).lerp(TownFloor.GRASS[4], 0.18))
	# Our camps: trodden earth round each pair of tents, a ragged disc.
	for c: Vector2 in _camp_centres():
		if not uses_fills():
			break
		var rad := 3.4
		var n0 := int(rad * 2.0 / CELL)
		for j in n0:
			for i in n0:
				var g := c - Vector2(rad, rad) + Vector2(i, j) * CELL
				var p := g + Vector2(CELL, CELL) * 0.5
				var d := p.distance_to(c) / rad
				var n := TownFloor._noise(p * 2.1 + Vector2(21, 3))
				if d < 0.55 + n * 0.45 and WarField.MAP.has_point(p):
					var pal: Array = TownFloor.EARTH
					ci.draw_rect(Rect2(g, Vector2(CELL, CELL)), pal[int(clampf(n * 1.2, 0.0, 0.999) * pal.size())])
	_scorch(ci)


## The burnt earth and ash under each camp fire.
func _scorch(ci: CanvasItem) -> void:
	for f: Vector2 in _fires:
		ci.draw_circle(f, 0.62, TownFloor.EARTH[3].darkened(0.3))
		ci.draw_circle(f, 0.42, Color("3c342c"))
		for k in 7:
			var h := TownFloor._hash(roundi(f.x * 13.0) + k * 5, roundi(f.y * 7.0) - k)
			var p := f + Vector2(cos(float(h)), sin(float(h))) * (0.55 + float(h % 5) * 0.1)
			ci.draw_circle(p, 0.07 + float(h % 3) * 0.03, Color("4a4238"))


## The stream across the whole drawn ground (through the woods past the map's edge), the ford's gravel gap in it.
func _stream(ci: CanvasItem) -> void:
	var a := area()
	var x0 := WarField.STREAM_X
	var w := WarField.STREAM_W
	var pieces: Array[Rect2] = [Rect2(x0, a.position.y, w, field.ford().position.y - a.position.y),
		Rect2(x0, field.ford().end.y, w, a.end.y - field.ford().end.y)]
	for p in pieces:
		if not uses_fills():
			continue
		ci.draw_rect(Rect2(p.position.x - 0.35, p.position.y, p.size.x + 0.7, p.size.y), TownFloor.BANK)
		ci.draw_rect(Rect2(p.position.x - 0.12, p.position.y, p.size.x + 0.24, p.size.y), TownFloor.BANK.darkened(0.2))
		ci.draw_rect(p, TownFloor.WATER[0])
		ci.draw_rect(Rect2(p.position.x + p.size.x * 0.15, p.position.y, p.size.x * 0.7, p.size.y), TownFloor.WATER[1])
		ci.draw_rect(Rect2(p.position.x + p.size.x * 0.35, p.position.y, p.size.x * 0.3, p.size.y), TownFloor.WATER[2])
	# Pebbles along both banks, in the town's grey, with gaps; none at the ford.
	var fr := field.ford()
	var y := a.position.y
	while y < a.end.y:
		var h := TownFloor._hash(roundi(y * 9.0), 41)
		y += 0.32 + float(h % 5) * 0.06
		if y > fr.position.y - 0.4 and y < fr.end.y + 0.4:
			continue
		for side in 2:
			var px := x0 - 0.5 - float(h % 3) * 0.08 if side == 0 else x0 + w + 0.5 + float(h % 3) * 0.08
			if (h + side) % 3 == 0:
				ci.draw_circle(Vector2(px, y), 0.1 + float((h + side) % 4) * 0.04, TownFloor.PEBBLE[(h + side) % 3])
	# The ford: a bed of gravel across the gap (the road runs on over it), the water just showing in the gaps, flat stepping stones on it.
	if uses_fills():
		ci.draw_rect(fr, TownFloor.WATER[0])
	var nx := int(fr.size.x / 0.2) if uses_fills() else 0
	var ny := int(fr.size.y / 0.2)
	for j in ny:
		for i in nx:
			var g := fr.position + Vector2(i, j) * 0.2
			var h := TownFloor._hash(i * 7 + 3, j * 11 + roundi(fr.position.y))
			if h % 9 == 0:
				continue
			var col: Color = (TownFloor.SAND[h % 3] as Color).lerp(TownFloor.PEBBLE[h % 3], 0.55)
			ci.draw_rect(Rect2(g, Vector2(0.2, 0.2)), col)
	for k in 6:
		var h := TownFloor._hash(k * 9 + 5, roundi(fr.position.y) + 3)
		var p := Vector2(x0 + 0.3 + float(h % 21) / 21.0 * (w - 0.6), fr.position.y + 0.3 + float(k) / 5.0 * (fr.size.y - 0.6))
		ci.draw_circle(p + Vector2(0.03, 0.03), 0.27, TownFloor.PEBBLE[2].darkened(0.2))
		ci.draw_circle(p, 0.25, TownFloor.PEBBLE[h % 2])
		ci.draw_circle(p + Vector2(-0.06, -0.06), 0.13, TownFloor.PEBBLE[0].lightened(0.12))


## The road: a dark rim first, then the lighter tread, discs of ragged size along it, and the wheel ruts.
func _road_paint(ci: CanvasItem) -> void:
	var width := ROAD_HALF
	for pass_i in (2 if uses_fills() else 0):
		for k in _road.size() - 1:
			var a := _road[k]
			var b := _road[k + 1]
			var steps := maxi(int(a.distance_to(b) / 0.14), 1)
			for i in steps + 1:
				var p := a.lerp(b, float(i) / steps)
				var h := TownFloor._hash(roundi(p.x * 37.0), roundi(p.y * 41.0))
				var r := width * (0.85 + float(h % 23) / 23.0 * 0.35)
				if pass_i == 0:
					ci.draw_circle(p, r + 0.07, TownFloor.DIRT[2])
				else:
					ci.draw_circle(p + Vector2(0.02, -0.02), r * 0.8, (TownFloor.DIRT[h % 2] as Color).lerp(TownFloor.EARTH[1], 0.4))
	# Wheel ruts: two darker tracks along the road, broken here and there.
	for k in _road.size() - 1:
		var a := _road[k]
		var b := _road[k + 1]
		var dir := (b - a).normalized()
		var nrm := Vector2(-dir.y, dir.x)
		var steps := maxi(int(a.distance_to(b) / 0.1), 1)
		for i in steps:
			var p := a.lerp(b, float(i) / steps)
			if field.ford().grow(0.3).has_point(p):
				continue
			var h := TownFloor._hash(roundi(p.x * 3.0), roundi(p.y * 3.0))
			if h % 6 == 0:
				continue
			for sd in [-0.36, 0.36]:
				ci.draw_circle(p + nrm * sd, 0.05, TownFloor.DIRT[2].darkened(0.08))


## Behind the wall: the besieged town's cobbled street, and the wall's own dark footing.
func _town_side(ci: CanvasItem) -> void:
	var a := area()
	var r := Rect2(COBBLE_X, a.position.y, a.end.x - COBBLE_X, a.size.y)
	ci.draw_rect(Rect2(WALL_X, a.position.y, COBBLE_X - WALL_X, a.size.y), DARK_STONE)
	_paving(ci, r, TownFloor.COBBLE, TownFloor.COBBLE_MORTAR, 0.2)
	# a worn dirt apron where the gate lets out, and a few darker slabs along the footing
	ci.draw_rect(Rect2(WALL_X - 0.05, a.position.y, 0.1, a.size.y), DARK_STONE.darkened(0.3))


## Stones in staggered rows with mortar gaps, each a little jittered in size (TownFloor._paving's).
func _paving(ci: CanvasItem, r: Rect2, pal: Array, mortar: Color, stone: float) -> void:
	ci.draw_rect(r, mortar)
	var nx := int(ceilf(r.size.x / stone)) + 1
	var ny := int(ceilf(r.size.y / stone))
	var ox := int(r.position.x * 8.0)
	var oy := int(r.position.y * 8.0)
	for j in ny:
		var shift := stone * 0.5 if j % 2 == 1 else 0.0
		for i in nx:
			var h := TownFloor._hash(i * 3 + ox, j * 5 + oy)
			var shrink := 0.02 + float(h % 5) * 0.008
			var sq := Rect2(r.position + Vector2(i * stone - shift, j * stone), Vector2(stone, stone)).intersection(r).grow(-shrink)
			if sq.size.x <= 0.0 or sq.size.y <= 0.0:
				continue
			var c: Color = pal[h % pal.size()]
			ci.draw_rect(sq, c)
			if h % 3 == 0:
				ci.draw_rect(Rect2(sq.position, Vector2(sq.size.x, 0.04)), c.lightened(0.14))
			elif h % 3 == 1:
				ci.draw_rect(Rect2(sq.position + Vector2(0, sq.size.y - 0.04), Vector2(sq.size.x, 0.04)), c.darkened(0.12))


# --- Screen-pixel layer ---------------------------------------------------------------------------

## Wheat, dense: golden stalks with pale heads in rows along the furrows, a few poppies, and the plough's clods (screen pixels, over the ground).
func _crops(ci: CanvasItem) -> void:
	for f: Dictionary in WarFarm.FIELDS:
		var r: Rect2 = f.rect
		var kind := String(f.kind)
		if kind != "wheat":
			continue
		var along_x := String(f.along) == "x"
		var step := 0.085
		var nx := int(r.size.x / step)
		var ny := int(r.size.y / step)
		for j in ny:
			for i in nx:
				var g := r.position + Vector2(i, j) * step
				var h := TownFloor._hash(i * 7 + roundi(r.position.x * 5.0), j * 13 + roundi(r.position.y * 5.0))
				g += Vector2(float(h % 5), float((h / 5) % 5)) * step * 0.2
				if not _in_field(r, g) or lane(g) > 0.25 or h % 7 == 0:
					continue
				var local := fposmod((g.y if along_x else g.x), 0.5)
				if local > 0.36:  # the gap between rows
					continue
				var p := Iso.ground_to_screen(g).round()
				var c: Color = _crop_wheat[h % 4]
				ci.draw_rect(Rect2(p + Vector2(0, -1), Vector2(1, 3)), c.darkened(0.1))
				ci.draw_rect(Rect2(p + Vector2(0, -2), Vector2(1, 1)), c.lightened(0.3))
				if h % 41 == 0:
					ci.draw_rect(Rect2(p + Vector2(1, -2), Vector2(2, 2)), Color("b8402c"))  # a poppy
	for sp: Dictionary in WarFarm.STRIPS:  # the wheat strips beside the road
		if String(sp.kind) != "wheat":
			continue
		var step := 0.085
		var x := float(sp.x0)
		var i := 0
		while x < float(sp.x1):
			var ry := WarFarm.road_y(_road, x)
			var d := float(sp.d0)
			var j := 0
			while d < float(sp.d1):
				var h := TownFloor._hash(i * 7 + 5, j * 13 + roundi(float(sp.x0) * 5.0))
				var g := Vector2(x + float(h % 5) * step * 0.2, ry + float(sp.side) * (d + float((h / 5) % 5) * step * 0.2))
				var st := WarFarm.strip_at(_road, g)
				if not st.is_empty() and float(st.edge) > TownFloor._noise(g * 2.4 + Vector2(14, 6)) * 0.7 - 0.05 and lane(g) <= 0.25 and h % 7 != 0 \
						and fposmod(float(st.d), 0.5) <= 0.36:
					var p := Iso.ground_to_screen(g).round()
					var c: Color = _crop_wheat[h % 4]
					ci.draw_rect(Rect2(p + Vector2(0, -1), Vector2(1, 3)), c.darkened(0.1))
					ci.draw_rect(Rect2(p + Vector2(0, -2), Vector2(1, 1)), c.lightened(0.3))
					if h % 41 == 0:
						ci.draw_rect(Rect2(p + Vector2(1, -2), Vector2(2, 2)), Color("b8402c"))
				d += step
				j += 1
			x += step
			i += 1


func paint_detail(ci: CanvasItem) -> void:
	_crops(ci)
	var a := area()
	var count := roundi((DETAIL_TEXTURED if _tex else DETAIL_COUNT) * a.get_area() / DETAIL_AREA)
	for i in count:
		var hx := TownFloor._hash(i * 3 + 1, i * 7 + 5)
		var hy := TownFloor._hash(i * 11 + 3, i * 5 + 9)
		var hz := TownFloor._hash(i * 13 + 7, i * 17 + 1)
		var g := a.position + Vector2((float(hx) + float(hz % 10) / 10.0) / 997.0 * a.size.x,
			(float(hy) + float(hz % 7) / 7.0) / 997.0 * a.size.y)
		var z := zone(g)
		if z == Z_NONE or z == Z_COBBLE:
			continue
		var p := Iso.ground_to_screen(g).round()
		match z:
			Z_MEADOW, Z_FOREST:
				var pal: Array = TownFloor.FOREST if z == Z_FOREST else TownFloor.GRASS
				var kind := hz % 23
				# thinner as the ground is worn toward the lane
				if lane(g) > 0.15 and hz % 3 != 0:
					continue
				if kind < 3 and z == Z_MEADOW:
					var col: Color = TownFloor.FLOWERS[(hx + hy) % TownFloor.FLOWERS.size()]
					for k in 3:
						var o := Vector2(float((hz + k * 5) % 5) - 2.0, float((hz + k * 3) % 3) - 1.0) * 2.0
						ci.draw_rect(Rect2(p + o, Vector2(1, 1)), col)
				elif kind < 4:
					ci.draw_rect(Rect2(p, Vector2(2, 1)), TownFloor.PEBBLE[hz % 3])
					ci.draw_rect(Rect2(p, Vector2(1, 1)), (TownFloor.PEBBLE[hz % 3] as Color).lightened(0.2))
				else:
					var dark: Color = (pal[pal.size() - 1] as Color).darkened(0.1)
					var light: Color = (pal[0] as Color).lightened(0.1)
					ci.draw_rect(Rect2(p, Vector2(1, 2)), dark)
					ci.draw_rect(Rect2(p + Vector2(1, -1), Vector2(1, 3)), light if hz % 2 == 0 else dark)
					if hz % 3 == 0:
						ci.draw_rect(Rect2(p + Vector2(2, 0), Vector2(1, 2)), dark)
			Z_EARTH, Z_CAMP:
				if hz % 3 == 0:
					ci.draw_rect(Rect2(p, Vector2(1, 1)), (TownFloor.EARTH[3] as Color).darkened(0.18))
					if hz % 2 == 0:
						ci.draw_rect(Rect2(p + Vector2(1, 0), Vector2(1, 1)), (TownFloor.EARTH[0] as Color).lightened(0.12))
				elif hz % 17 == 0:
					# a stone, lit on its top
					ci.draw_rect(Rect2(p, Vector2(2, 1)), TownFloor.PEBBLE[hz % 3])
					ci.draw_rect(Rect2(p, Vector2(1, 1)), (TownFloor.PEBBLE[hz % 3] as Color).lightened(0.2))
				elif hz % 19 == 0:
					# a boot print: two dark dabs
					ci.draw_rect(Rect2(p, Vector2(2, 1)), (TownFloor.EARTH[3] as Color).darkened(0.3))
					ci.draw_rect(Rect2(p + Vector2(3, 1), Vector2(1, 1)), (TownFloor.EARTH[3] as Color).darkened(0.3))
			Z_WHEAT:
				# stalks: a golden tick with a pale head, thick enough to hide the furrows between rows
				if hz % 5 < 4:
					var wc: Color = _crop_wheat[hz % 4]
					ci.draw_rect(Rect2(p, Vector2(1, 3)), wc.darkened(0.12))
					ci.draw_rect(Rect2(p + Vector2(0, -1), Vector2(1, 1)), wc.lightened(0.22))
			Z_PLOW:
				if hz % 4 == 0:
					ci.draw_rect(Rect2(p, Vector2(2, 1)), (_crop_plow[hz % 4] as Color).lightened(0.1))
				elif hz % 11 == 0:
					ci.draw_rect(Rect2(p, Vector2(2, 1)), TownFloor.PEBBLE[hz % 3])
			Z_STUBBLE:
				if hz % 3 == 0:
					ci.draw_rect(Rect2(p, Vector2(1, 2)), (_crop_stubble[hz % 4] as Color).lightened(0.08))
			Z_BURNT:
				if hz % 3 == 0:
					ci.draw_rect(Rect2(p, Vector2(1, 2)), _crop_burnt[hz % 4])
				elif hz % 13 == 0:
					ci.draw_rect(Rect2(p, Vector2(2, 1)), Color(0.8, 0.45, 0.2, 0.8))  # a glowing ember in the ash
			Z_WATER:
				if hz % 6 == 0:
					ci.draw_rect(Rect2(p, Vector2(3, 1)), Color(0.82, 0.94, 1.0, 0.55))
			Z_FORD:
				if hz % 5 == 0:
					ci.draw_rect(Rect2(p, Vector2(2, 1)), Color(0.82, 0.94, 1.0, 0.4))
