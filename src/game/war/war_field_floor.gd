class_name WarFieldFloor
extends Node2D
## The War Field's ground: which ground lies where (zone_map()), painted ONCE into a texture by WarGround and drawn as one quad, the way the towns'
## ground is. Over it, once as well: the camp fires' scorch, the flat litter (WarFieldDressing.baked()), the shadows of all that stands and the
## country round the field (WarCountry). The river and the falls live on it (WarRiver, WarFall). Headless has no renderer: nothing is painted.
##
## What lies where, west to east: Halcyon's camp ground; woods, crops and the village; the river in its bed; the battle lane, trampled earth worn
## into the grass either side of the road and fading out at the camp and at the wall; the hill; the wood's dark floor; our camps' trodden corners;
## and, behind the wall, the besieged town (WarTown).

const PIXEL_AA := preload("res://src/core/pixel_aa.gdshader")
## How far the ground reaches north, over the high land; the other ways it goes as far past the map as every town's ground (TownFloor.FILL_MARGIN). No corner of the
## camera's view leaves it (WarFieldCity.drawn()), so nothing past it is painted with care.
const NORTH := 18.0
## ... and east over the besieged town (WarTown).
const EAST := 12.0
const CELL := 0.25
## The cobbles start where the wall's west face is (the wall's own foot is the dark stone under its sprites).
const WALL_X := 35.0
const COBBLE_X := 35.6
const LANE_HALF := 6.4
const ROAD_HALF := 0.85
## The litter whose pictures the painted ground made needless: grass, pebbles and wet earth. The dressing still deals them (its other pieces keep their places).
const OWN: Array[String] = ["tuft_", "stones_", "mud_", "puddle_"]


## Ground an army has cut up: lit clods, their sides, the hollows.
const MUD: Array[Color] = [Color("8a6d4c"), Color("73593d"), Color("5e4831")]
## The crops' colours (the town's own field sprites' golds and browns).
const WHEAT_DAY: Array[Color] = [Color("d2b152"), Color("c29a3c"), Color("dec066"), Color("ad8532")]
const PLOW_DAY: Array[Color] = [Color("6e4f35"), Color("5a3f2a"), Color("7c5a3d"), Color("4a3322")]
const STUBBLE_DAY: Array[Color] = [Color("a89a58"), Color("95894c"), Color("b5a866"), Color("857a42")]
const BURNT_DAY: Array[Color] = [Color("2f2a25"), Color("3d352c"), Color("25211d"), Color("4a4036")]

var field: WarField
## zone_map() as the ground was painted by it (null in a headless run).
var zones: Image
## The living water in its bed (null in a headless run).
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
## How long the last bake took on the CPU in ms (the zone map and the nodes; the GPU draw is not counted): the bench line prints it.
static var last_bake_ms := 0.0


## The baked litter: WarFieldDressing.baked() stamped from the one atlas, over everything the bake painted.
class DecalPaint extends Node2D:
	var floor_node: WarFieldFloor

	func _draw() -> void:
		for d: Dictionary in WarFieldDressing.baked(floor_node.field):
			if floor_node.keeps(d):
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


## The camp fires' scorch.
class ScorchPaint extends Node2D:
	var fires: Array[Vector2] = []

	func _draw() -> void:
		for f in fires:
			draw_circle(f, 0.62, TownFloor.EARTH[3].darkened(0.3))
			draw_circle(f, 0.42, Color("3c342c"))
			for k in 7:
				var h := TownFloor._hash(roundi(f.x * 13.0) + k * 5, roundi(f.y * 7.0) - k)
				var p := f + Vector2(cos(float(h)), sin(float(h))) * (0.55 + float(h % 5) * 0.1)
				draw_circle(p, 0.07 + float(h % 3) * 0.03, Color("4a4238"))


func setup(f: WarField, fires: Array[Vector2]) -> WarFieldFloor:
	field = f
	_road = PackedVector2Array([Vector2(area().position.x, f.road()[0].y)])  # (Crusade War 4: the road comes in from the west, through the edge's trees and the camp)
	_road.append_array(f.road())
	_fires = fires
	name = "Ground"
	return self


static func area() -> Rect2:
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
	add_child(vp)
	# The flat litter (shields, spears, bones, ash) stamped over the ground (CW3 Task 5).
	var decals := DecalPaint.new()
	decals.floor_node = self
	decals.position = -bounds.position
	var scorch := ScorchPaint.new()
	scorch.fires = _fires
	scorch.transform = iso
	var shapes := ShadePaint.new()
	shapes.pieces = standing
	shapes.plain = WarTown.shades()
	shapes.position = -bounds.position
	shapes.material = ShaderMaterial.new()
	(shapes.material as ShaderMaterial).shader = preload("res://src/game/war/war_shade.gdshader")
	var wild := CountryPaint.new()
	wild.pieces = country
	wild.position = -bounds.position
	WarGround.build(self, vp, bounds.position, [scorch, decals], shapes, [wild])
	_texture = vp.get_texture()
	_origin = bounds.position
	var mat := ShaderMaterial.new()
	mat.shader = PIXEL_AA
	material = mat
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


## How much dust a foot raises at `g`, by the ground as it was painted: 1 on dry earth, less in grass and crops, none on stone and water.
func dry(g: Vector2) -> float:
	var a := area()
	if zones == null or not a.has_point(g):
		return 0.0
	var c := zones.get_pixel(int((g.x - a.position.x) / CELL), int((g.y - a.position.y) / CELL))
	match c.r8:
		WarFieldTerrain.T_WATER, WarFieldTerrain.T_FORD, WarFieldTerrain.T_COBBLE, WarFieldTerrain.T_SQUARE:
			return 0.0
		WarFieldTerrain.T_WHEAT:
			return 0.35
		WarFieldTerrain.T_MEADOW, WarFieldTerrain.T_FOREST, WarFieldTerrain.T_HILL, WarFieldTerrain.T_BANK, WarFieldTerrain.T_LAWN:
			return lerpf(0.10, 1.0, smoothstep(0.15, 0.6, c.g))
	return 1.0


## From now on the ground wears where `tread` counts feet.
func wear(tread: WarTread) -> void:
	if _texture == null:
		return
	var a := WarTread.area()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/game/war/war_tread.gdshader")
	mat.set_shader_parameter("size", Vector2(_texture.get_size()))
	mat.set_shader_parameter("origin", _origin)
	mat.set_shader_parameter("worn", tread.texture())
	mat.set_shader_parameter("worn_rect", Vector4(a.position.x, a.position.y, a.size.x, a.size.y))
	mat.set_shader_parameter("grass_pal", WarGround._colours(TownFloor.GRASS))
	mat.set_shader_parameter("earth_pal", WarGround._colours(TownFloor.EARTH))
	mat.set_shader_parameter("wheat_pal", WarGround._colours(WHEAT_DAY))
	mat.set_shader_parameter("mud_pal", WarGround._colours(MUD))
	mat.set_shader_parameter("night", TownLook.active == Town.Look.NIGHT)
	material = mat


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


## The centres of our two corner camps (between their tents).
func _camp_centres() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var tents := WarField.OUR_TENTS
	for i in range(0, tents.size(), 2):
		out.append((tents[i].get_center() + tents[i + 1].get_center()) * 0.5)
	return out


## Whether baked litter `d` (WarFieldDressing) lies on the ground: none in the river or on its bridge, and none of the pieces the ground has of its own (OWN).
func keeps(d: Dictionary) -> bool:
	var g: Vector2 = d.at
	if g.x > WarField.STREAM_X - 0.7 and g.x < WarField.STREAM_X + WarField.STREAM_W + 0.7:
		return false
	for own: String in OWN:
		if String(d.set).begins_with(own):
			return false
	for r in WarVillage.solids():
		if r.grow(0.3).has_point(g):
			return false
	return true


# --- The zone map ----------------------------------------------------------------------------------------

## The ground as a picture of ids: one texel per CELL over area(), R = the terrain (WarFieldTerrain.T_*), G = wear (lane(), 0..1 as 0..255), B = edge
## noise. Pure and deterministic per layout (a headless test reads it); war_ground_map.gdshader bends the ids' borders and wears the meadow by G.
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
		var village := cx < -13.0
		var camp_col := cx < -29.0 and cx >= WarField.CAMP.position.x and cx <= WarField.CAMP.end.x
		for j in ny:
			var cy := a.position.y + (float(j) + 0.5) * CELL
			var c := Vector2(cx, cy)
			var wear := 0.0
			var id := 0
			var out := maxf(out_x, maxf(m.position.y - cy, cy - m.end.y))
			if in_cobble and cy >= m.position.y:
				id = WarTown.ground(c)
			elif in_stream and not ford.has_point(c):
				id = WarFieldTerrain.T_WATER
			elif in_stream and ford_g.has_point(c):
				id = WarFieldTerrain.T_FORD
			elif on_bank and (cy < ford_g.position.y or cy > ford_g.end.y):
				id = WarFieldTerrain.T_BANK
			elif road_mask[j * nx + i] != 0:
				id = WarFieldTerrain.T_ROAD
			elif out >= 1.26 or cy < m.position.y - 0.4:
				id = WarCountry.ground(c) if cy < m.position.y else _far_ground(c)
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


## Forest or meadow at `c`: the wood and a ragged ring round the map's edge (noise only where it can decide).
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


## How far `p` is outside `r` (0 inside).
static func _outside(r: Rect2, p: Vector2) -> float:
	return maxf(maxf(r.position.x - p.x, p.x - r.end.x), maxf(maxf(r.position.y - p.y, p.y - r.end.y), 0.0))


## Whether `g` is inside a field's ragged edge (the same noise the paint uses).
static func _in_field(r: Rect2, g: Vector2) -> bool:
	var d := minf(minf(g.x - r.position.x, r.end.x - g.x), minf(g.y - r.position.y, r.end.y - g.y))
	return d > TownFloor._noise(g * 2.4 + Vector2(14, 6)) * 0.7 - 0.05
