class_name GroundSkin
extends RefCounted
## The rich ground (docs/superpowers/specs/2026-12-27-ground-and-shadows.md): roads with wheel tracks and ragged sides, grass in tufts, stones
## laid one by one. TownFloor bakes it into its one floor texture when the town is built, in three passes on the graphics card: a map of which
## ground lies where (MapPaint), how grassy each spot is (ground_fields.gdshader), and the ground itself (ground_skin.gdshader). It costs
## nothing afterwards. `--ground=off` keeps the plain ground.

## Kinds of ground on the map (ground_noise.gdshaderinc's ID_*).
enum Id { MEADOW = 0, COBBLE = 2, FLAG = 3, BLOCK = 4, YARD = 5, FIELD = 6, SAND = 7, LAWN = 8, MUD = 9, STREET = 10 }
## Kinds of way (ground_noise.gdshaderinc's `ways`).
enum Way { TRAIL, ROAD, GRAVEL, TRACK, FOOT }

const WOODS_CELL := 0.5
## Half the width of a foot path from a house's door to the street, and the furthest it goes (ground units).
const FOOT_WIDTH := 0.11
const FOOT_FAR := 2.2
## A field's gate stands here along its front (its painted fence has the gap there); its people have trodden a path to the nearest road.
const FIELD_GATE := 0.47
const FIELD_FAR := 7.0
## A trail that stops this near another way (ground units) runs on into it.
const JOIN_FAR := 1.8
## The most pixels one frame paints: a slow graphics card must not be held up by a whole city at once.
const STRIP_PIXELS := 5000000.0
## How far from a building's foot the ground is "beside a wall", in rings, the widest first.
const WALL_RINGS := [0.42, 0.30, 0.20, 0.11]

## The paving under TownLook.sun(): grey field stones in the streets, pale slabs on the squares. Tan as the walls, they left the town one colour.
const COBBLE_GREY := [Color("d0cbc0"), Color("c1bcb1"), Color("b0aca2"), Color("9d9a92")]
const COBBLE_GAP_GREY := Color("746d64")
const FLAG_PALE := [Color("d9cfba"), Color("ccc2ad"), Color("bcb29e"), Color("aaa190")]
const FLAG_GAP_PALE := Color("6f6557")

## Real streets (docs/superpowers/specs/2026-12-29-streets-and-props.md): the roads inside the walls have kerbs, gutters and the ruts of two wheels,
## the squares a kerb round them, and every house a trodden way to its door. `--streets=off` keeps the plain paving.
## By night a street lamp warms its own post.
const LAMP_WARM := Color(1.9, 1.25, 0.78)
const RUT := 0.33
const RUT_WIDTH := 0.10
const PATH_WIDTH := 0.15
## A door further than this from every street has no way of its own. PATH_CELL is the grid its way is looked for on, PATH_CLEAR how near a wall it runs.
const PATH_FAR := 8.0
const PATH_CELL := 0.14
const PATH_CLEAR := 0.05
static var _paths_city: CityDef = null
static var _plots_city: CityDef = null
## The houses with their door in the side wall (CityDef.side_doors()).
static var _side_city: CityDef = null
static var _side := {}
static var _plots: Array[Rect2] = []
static var _paths: Array = []

static var streets_enabled := true
static var _streets_read := false
static var _streets_on := false
static var enabled := true
static var _read := false
static var _on := false


static func on() -> bool:
	if not _read:
		_read = true
		_on = not "--ground=off" in OS.get_cmdline_user_args()
	return enabled and _on


## The streets are drawn with their kerbs (never in the plain CURRENT look).
static func streets() -> bool:
	if not _streets_read:
		_streets_read = true
		_streets_on = not "--streets=off" in OS.get_cmdline_user_args()
	return streets_enabled and _streets_on and here() and TownLook.active != Town.Look.CURRENT


## The street lamp's sprite set where every lamp of the town is the same one: wood, and iron in the Capital; "" where they are as they were.
static func lamp_set() -> String:
	if not streets():
		return ""
	return "street_lamp_iron" if City.current().id() == &"capital" else "street_lamp_wood"


## Whether the lamps burn: nobody lights one at noon. (Asked by the lamps of lamp_set() alone.)
static func lamps_lit() -> bool:
	return TownLook.light_gain(TownLook.active) > 0.0


## The active place has the rich ground: every town; the pockets (the Cube, the battlefield) paint their own.
static func here() -> bool:
	return on() and not City.current().pocket()


## Paints which ground lies where, in ground units under the iso basis: one flat colour each (red: its Id over 16).
class MapPaint extends Node2D:
	var clear: Array[Rect2] = []

	func _draw() -> void:
		GroundSkin.paint_map(self, clear)


## Adds how close the buildings stand (green), over the map.
class WallPaint extends Node2D:
	func _draw() -> void:
		for r: Rect2 in City.current().blockers():
			for ring: float in GroundSkin.WALL_RINGS:
				draw_rect(r.grow(ring), Color(0.0, 0.2, 0.0, 1.0))


## What the old floor painted on top and the rich one keeps: the outcrops, the river with its banks, the cliff.
class KeptPaint extends Node2D:
	var floor_node: TownFloor

	func _draw() -> void:
		floor_node.paint_kept(self)


## Paints the ground into the floor's bake viewport `vp` (its texture's first pixel is the screen point `origin`), a strip a frame; what
## the floor paints over it (`detail`) comes last. Until then the texture is plain grass.
static func build(floor_node: TownFloor, vp: SubViewport, origin: Vector2, detail: Node2D) -> void:
	var size := Vector2(vp.size)
	var iso := Transform2D.IDENTITY.translated(-origin) * Iso.BASIS
	var map_vp := _viewport("GroundMap", vp.size)
	var map := MapPaint.new()
	map.transform = iso
	map.clear = floor_node.keep_clear
	map_vp.add_child(map)
	var walls := WallPaint.new()
	walls.transform = iso
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	walls.material = add
	map_vp.add_child(walls)
	var ways := way_list()
	var tracks := ways.filter(func(w: Array) -> bool: return w[3] == Way.TRACK).size()  # they come last
	var way_tex := _way_texture(ways)
	var field_vp := _viewport("GroundFields", vp.size)
	field_vp.add_child(map_vp)
	var fields := ShaderMaterial.new()
	fields.shader = preload("res://src/game/town/ground_fields.gdshader")
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/game/town/ground_skin.gdshader")
	var woods := _woods_map()
	for pass_of: ShaderMaterial in [fields, m]:
		pass_of.set_shader_parameter("size", size)
		pass_of.set_shader_parameter("origin", origin)
		pass_of.set_shader_parameter("ways", way_tex)
		pass_of.set_shader_parameter("way_count", ways.size() - tracks)
		pass_of.set_shader_parameter("forest_map", woods.tex)
		pass_of.set_shader_parameter("forest_rect", woods.rect)
		pass_of.set_shader_parameter("ids", map_vp.get_texture())
	m.set_shader_parameter("track_count", tracks)
	m.set_shader_parameter("streets", streets())
	m.set_shader_parameter("fields", field_vp.get_texture())
	var near := TownFloor._fill()
	var drawn := TownFloor.drawn_area()
	m.set_shader_parameter("near_rect", Vector4(near.position.x, near.position.y, near.end.x, near.end.y))
	m.set_shader_parameter("far_deep", maxf(near.position.x - drawn.position.x, 0.0))
	m.set_shader_parameter("haze_most", TownFloor.HAZE_MAX)
	m.set_shader_parameter("haze", _rgb(TownFloor.HAZE))
	var grey := TownLook.sun() and TownLook.active != Town.Look.CURRENT
	m.set_shader_parameter("cobble_gap", _rgb(COBBLE_GAP_GREY if grey else TownFloor.COBBLE_MORTAR))
	m.set_shader_parameter("flag_gap", _rgb(FLAG_GAP_PALE if grey else TownFloor.FLAG_MORTAR))
	for e: Array in [["grass_pal", TownFloor.GRASS], ["woods_pal", TownFloor.FOREST], ["block_pal", TownFloor.BLOCK],
			["earth_pal", TownFloor.EARTH], ["road_pal", TownFloor.DIRT], ["sand_pal", TownFloor.SAND], ["cobble_pal", COBBLE_GREY if grey else TownFloor.COBBLE],
			["flag_pal", FLAG_PALE if grey else TownFloor.FLAG], ["pebble_pal", TownFloor.PEBBLE], ["flower_pal", TownFloor.FLOWERS]]:
		var cols := PackedVector3Array()
		for c: Color in e[1]:
			cols.append(_rgb(c))
		m.set_shader_parameter(e[0], cols)
	var circles := PackedVector3Array()
	var plazas: Array = TownFloor._geo().gate_plazas
	var rosettes: Array = TownFloor._geo().rosettes
	for i in mini(mini(plazas.size(), rosettes.size()), 4):
		if (plazas[i] as Rect2).has_point(rosettes[i].at):
			circles.append(Vector3(rosettes[i].at.x, rosettes[i].at.y, float(rosettes[i].radius)))
	m.set_shader_parameter("rosette_count", circles.size())
	circles.resize(4)
	m.set_shader_parameter("rosettes", circles)
	var grass := ColorRect.new()
	grass.size = size
	grass.color = TownFloor.GRASS[1]
	vp.add_child(grass)
	vp.add_child(field_vp)
	var kept := KeptPaint.new()
	kept.floor_node = floor_node
	kept.transform = iso
	_paint(vp, field_vp, fields, m, grass, [kept, detail])


static func _paint(vp: SubViewport, field_vp: SubViewport, fields: ShaderMaterial, skin: ShaderMaterial, grass: ColorRect,
		over: Array[Node2D]) -> void:
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	field_vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	for step: Array in [[field_vp, fields], [vp, skin]]:
		var target: SubViewport = step[0]
		for r in strips(Vector2(vp.size)):
			var piece := ColorRect.new()
			piece.position = r.position
			piece.size = r.size
			piece.material = step[1]
			target.add_child(piece)
			target.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			if not is_instance_valid(vp) or not vp.is_inside_tree():  # the town is gone, or the floor is baked again
				for n in over:
					if is_instance_valid(n) and n.get_parent() == null:
						n.free()
				return
			piece.visible = false
			grass.visible = false  # it stays in the texture; drawn again it would cover the strips
	for n in over:
		vp.add_child(n)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	# The map and the fields are done with: their textures are each as large as the floor's.
	field_vp.queue_free()


## The texture cut into level strips of STRIP_PIXELS at the most.
static func strips(size: Vector2) -> Array[Rect2]:
	var n := maxi(1, ceili(size.x * size.y / STRIP_PIXELS))
	var out: Array[Rect2] = []
	for k in n:
		var top := floorf(size.y * k / n)
		out.append(Rect2(0.0, top, size.x, floorf(size.y * (k + 1) / n) - top))
	return out


static func _rgb(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


static func _viewport(n: String, size: Vector2i) -> SubViewport:
	var v := SubViewport.new()
	v.name = n
	v.size = size
	v.disable_3d = true
	v.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	return v


## The map, in the order the plain floor lays its ground (TownFloor.paint_ground()); no field is tilled on `clear` ground.
static func paint_map(ci: CanvasItem, clear: Array[Rect2] = []) -> void:
	var geo := TownFloor._geo()
	_lay(ci, TownFloor.drawn_area().grow(400.0), Id.MEADOW)  # past the drawn ground too: the texture is square, the ground a diamond
	for r: Rect2 in geo.wet:
		_lay(ci, r.grow(0.28), Id.MUD)
	for r: Rect2 in geo.rivers:
		_lay(ci, r.grow(0.28), Id.MUD)
	_lay(ci, geo.town, Id.COBBLE)
	for r: Rect2 in geo.paved:
		_lay(ci, r, Id.COBBLE)
	for d: Rect2 in geo.districts:
		_lay(ci, d.grow(-0.12), Id.BLOCK)
	if streets():
		for r in street_rects():
			_lay(ci, r, Id.STREET)
	for h: Rect2 in TownFloor._yards():
		_lay(ci, h, Id.YARD)
	for f: Rect2 in geo.fields:
		if not clear.any(func(k: Rect2) -> bool: return k.intersects(f)):
			_lay(ci, f.grow(0.5), Id.FIELD)
	for b: Rect2 in geo.farm:
		_lay(ci, b.grow(0.6), Id.FIELD)
	for l: Rect2 in geo.lawns:
		_lay(ci, l, Id.LAWN)
	for y: Rect2 in geo.yards:
		_lay(ci, y, Id.SAND)
	for p: Rect2 in geo.plazas:
		_lay(ci, p, Id.FLAG)
	for p: Rect2 in geo.gate_plazas:
		_lay(ci, p.grow(0.3), Id.COBBLE)


## The roads' parts inside the walls (and on a city's other paved ground).
static func street_rects() -> Array[Rect2]:
	var geo := TownFloor._geo()
	var out: Array[Rect2] = []
	for road: Rect2 in geo.roads:
		for within: Rect2 in [geo.town as Rect2] + (geo.paved as Array):
			var r := road.intersection(within)
			if r.has_area():
				out.append(r)
	return out


static func _lay(ci: CanvasItem, r: Rect2, id: Id) -> void:
	if r.has_area():
		ci.draw_rect(r, Color(float(id) / 16.0, 0.0, 0.0, 1.0))


## Every road, trail, path and cart track as straight pieces: [from, to, half its width, Way, how far along it starts]; the tracks last.
static func way_list() -> Array:
	var geo := TownFloor._geo()
	var out: Array = []
	for tr: Array in geo.trails:
		_add_line(out, tr, 0.38, Way.TRAIL)
	for tr: Dictionary in geo.road_trails:
		_add_line(out, tr.points, float(tr.width) * 1.14, Way.ROAD)
	for e: Array in TownFloor.border_roads():
		_add_line(out, e[0], float(e[1]) * 1.13, Way.TRAIL if float(e[1]) < 0.4 else Way.ROAD)
	_join_trails(out, geo.trails)
	for p: Dictionary in geo.paths:
		_add_line(out, p.points, p.width, Way.GRAVEL)
	if streets():
		_door_paths(out)
	else:
		_foot_paths(out, geo.roads)
	if TownLook.active != Town.Look.CURRENT:
		_field_paths(out)
	# Carts have worn the paving toward each gate.
	var plazas: Array = geo.gate_plazas
	for i in mini(plazas.size(), (geo.rosettes as Array).size()):
		var ro: Dictionary = geo.rosettes[i]
		var pl: Rect2 = plazas[i]
		if not pl.has_point(ro.at):
			continue
		for side: float in [-0.32, 0.32]:
			var c: float = ro.across + side
			var a := Vector2(c, pl.position.y - 2.0) if ro.along_y else Vector2(pl.position.x - 2.0, c)
			var b := Vector2(c, pl.end.y + 0.8) if ro.along_y else Vector2(pl.end.x + 0.8, c)
			_add_line(out, [a, b], 0.10, Way.TRACK)
	if streets():
		for r in street_rects():  # and all along the streets, two wheels apart
			var along_y := r.size.y > r.size.x
			var mid := r.get_center()
			for side: float in [-RUT, RUT]:
				var a := Vector2(mid.x + side, r.position.y) if along_y else Vector2(r.position.x, mid.y + side)
				var b := Vector2(mid.x + side, r.end.y) if along_y else Vector2(r.end.x, mid.y + side)
				_add_line(out, [a, b], RUT_WIDTH, Way.TRACK)
	return out


## A trail that ends just short of another way joins it.
static func _join_trails(out: Array, trails: Array) -> void:
	var others := out.duplicate()
	for tr: Array in trails:
		for end: Vector2 in [tr[0], tr[tr.size() - 1]]:
			var best := JOIN_FAR
			var to := Vector2.INF
			for w: Array in others:
				if w[0] in tr and w[1] in tr:
					continue
				var p := Geometry2D.get_closest_point_to_segment(end, w[0], w[1])
				if p.distance_to(end) < best:
					best = p.distance_to(end)
					to = p
			if to != Vector2.INF and best > 0.05:
				_add_line(out, [end, to], 0.38, Way.TRAIL)


## People have trodden a path from each house to the street.
static func _foot_paths(out: Array, roads: Array) -> void:
	for h: Rect2 in City.current().houses():
		var from := h.get_center()
		var best := FOOT_FAR
		var to := Vector2.INF
		for road: Rect2 in roads:
			var p := from.clamp(road.position, road.end)
			var d := p.distance_to(h.position.max(p.min(h.end)))
			if d < best:
				best = d
				to = p
		if to != Vector2.INF:
			_add_line(out, [from, to], FOOT_WIDTH, Way.FOOT)


## Every house's own way from its door (the middle of its front, HouseRegistry's too) to the nearest street, round whatever stands between
## and never through a house: the nearest houses first, so that one deep in its quarter joins the way its neighbours have trodden. The same
## for every bake of a town, so it is worked out once.
static func _door_paths(out: Array) -> void:
	var city := City.current()
	if _paths_city != city:
		_paths_city = city
		_paths = _tread(city, out)
	out.append_array(_paths)


## `open`: the trails and roads of the country, for the houses that stand outside the walls.
static func _tread(city: CityDef, open: Array) -> Array:
	var roads := street_rects()
	var houses: Array[Rect2] = city.houses()
	var solid: Array[Rect2] = houses.duplicate()
	solid.append_array(city.blockers())
	for r: Rect2 in city.taverns() + [city.landmark(&"temple"), city.landmark(&"barracks"), city.landmark(&"smithy"), city.landmark(&"workshop")]:
		solid.append(r)
	if roads.is_empty() or houses.is_empty():
		return []
	var bounds: Rect2 = roads[0]
	for r: Rect2 in roads + houses:
		bounds = bounds.merge(r)
	bounds = bounds.grow(2.0)
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i((bounds.position / PATH_CELL).floor()), Vector2i((bounds.size / PATH_CELL).ceil()) + Vector2i.ONE)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for s in solid:
		var from := Vector2i(((s.position - Vector2.ONE * PATH_CLEAR) / PATH_CELL).ceil())
		var to := Vector2i(((s.end + Vector2.ONE * PATH_CLEAR) / PATH_CELL).floor())
		grid.fill_solid_region(Rect2i(from, to - from + Vector2i.ONE).intersection(grid.region))
	var order: Array = []  # [how far from a street, the house]
	for h in houses + city.more_doors():
		var least := INF
		for p in _streets_near(_door(h), roads, open):
			least = minf(least, _door(h).distance_to(p))
		if least < PATH_FAR:
			order.append([least, h])
	order.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var laid: Array = []
	var trodden := {}
	for o: Array in order:
		var pts := _way_from(o[1], roads, open, solid, grid, trodden, laid)
		if not pts.is_empty():
			_add_line(laid, pts, PATH_WIDTH, Way.FOOT, fposmod((pts[0] as Vector2).x * 7.3 + (pts[0] as Vector2).y * 3.1, 9.0))
	return laid


## Where a house's way begins: before the middle of its front, or before its garden's when that lies across the door.
static func _door(h: Rect2) -> Vector2:
	if _side_city != City.current():
		_side_city = City.current()
		_side = {}
		for r in _side_city.side_doors():
			_side[r] = true
	return _before(h, _side.has(h))


## Before the middle of the front, or before the door in the side wall (`side`: the wall down the x axis, the door a little past its middle).
static func _before(h: Rect2, side: bool) -> Vector2:
	var door := Vector2(h.end.x + 0.04, lerpf(h.end.y, h.position.y, 0.56)) if side else Vector2(h.get_center().x, h.end.y + 0.04)
	var out := Vector2(0.14, 0.0) if side else Vector2(0.0, 0.14)
	if _plots_city != City.current():  # (a town works its gardens out anew for everyone who asks)
		_plots_city = City.current()
		_plots = _plots_city.gardens()
	for g in _plots:
		if g.grow(0.08).has_point(door + out):
			return Vector2(g.end.x + 0.08, clampf(door.y, g.position.y, g.end.y)) if side \
				else Vector2(clampf(door.x, g.position.x, g.end.x), g.end.y + 0.08)
	return door


## The nearest points of the streets, and of the country's roads and trails where `p` is off the streets' ground, the nearest first.
static func _streets_near(p: Vector2, roads: Array[Rect2], open: Array) -> Array:
	var near: Array = roads.map(func(r: Rect2) -> Vector2: return p.clamp(r.position, r.end))
	if not (TownFloor._geo().town as Rect2).has_point(p):
		for w: Array in open:
			var on := Geometry2D.get_closest_point_to_segment(p, w[0], w[1])
			if on.distance_to(p) < PATH_FAR:
				near.append(on)
	near.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(p) < b.distance_squared_to(p))
	return near.slice(0, 3)


## The free cell nearest to `p`, at most `reach` cells away; Vector2i.MAX when there is none.
static func _free_cell(grid: AStarGrid2D, p: Vector2, reach: int) -> Vector2i:
	var best := Vector2i.MAX
	var least := INF
	var mid := Vector2i((p / PATH_CELL).round())
	for x in range(-reach, reach + 1):
		for y in range(-reach, reach + 1):
			var c := mid + Vector2i(x, y)
			var d := (Vector2(c) * PATH_CELL).distance_squared_to(p)
			if d < least and grid.is_in_boundsv(c) and not grid.is_point_solid(c):
				least = d
				best = c
	return best


static func _on_street(p: Vector2, roads: Array[Rect2]) -> bool:
	for r in roads:
		if r.has_point(p):
			return true
	return false


## The way from house `h`'s door, or from its front when a neighbour stands too near the wall its door is in; [] when it is shut in.
static func _way_from(h: Rect2, roads: Array[Rect2], open: Array, solid: Array[Rect2], grid: AStarGrid2D, trodden: Dictionary, laid: Array) -> Array:
	var pts := _way_of(h, _door(h), _side.has(h), roads, open, solid, grid, trodden, laid)
	return pts if not pts.is_empty() or not _side.has(h) else _way_of(h, _before(h, false), false, roads, open, solid, grid, trodden, laid)


## A way from `door`: its bends, door first.
static func _way_of(h: Rect2, door: Vector2, side: bool, roads: Array[Rect2], open: Array, solid: Array[Rect2], grid: AStarGrid2D, trodden: Dictionary,
		laid: Array) -> Array:
	var start := _free_cell(grid, door + (Vector2(0.1, 0.0) if side else Vector2(0.0, 0.1)), 3)
	if start == Vector2i.MAX or (Vector2(start).x * PATH_CELL < h.end.x if side else Vector2(start).y * PATH_CELL < h.end.y):
		return []
	var cells: Array[Vector2i] = []
	for p: Vector2 in _streets_near(door, roads, open):
		var goal := _free_cell(grid, p, 9)  # (a barrel or a lamp may stand right there at the kerb)
		if goal == Vector2i.MAX:
			continue
		var found := grid.get_id_path(start, goal)
		for i in found.size():  # as far as the first street or trodden way it meets
			if trodden.has(found[i]) or _on_street(Vector2(found[i]) * PATH_CELL, roads):
				found = found.slice(0, i + 1)
				break
		if not found.is_empty() and (cells.is_empty() or found.size() < cells.size()):
			cells = found
	if cells.is_empty() or cells.size() * PATH_CELL > PATH_FAR * 1.6:
		return []
	var line: Array = [door]
	for c in cells:
		line.append(Vector2(c) * PATH_CELL)
	if trodden.has(cells[-1]):  # onto the middle of the way it joins
		var on := Vector2.INF
		for w: Array in laid:
			var p := Geometry2D.get_closest_point_to_segment(line[-1], w[0], w[1])
			if p.distance_to(line[-1]) < on.distance_to(line[-1]):
				on = p
		if on != Vector2.INF:
			line.append(on)
	for c in cells:
		trodden[c] = true
	# Drawn tight: from each bend straight on to the furthest point in sight.
	var by: Array[Rect2] = []
	for s in solid:
		if s.intersects(h.grow(PATH_FAR * 1.6)):
			by.append(s.grow(0.02))
	var pts: Array = [door]
	var i := 0
	while i < line.size() - 1:
		var j := line.size() - 1
		while j > i + 1 and _through_any([line[i], line[j]], by):
			j -= 1
		pts.append(line[j])
		i = j
	return pts


static func _through_any(pts: Array, solid: Array[Rect2]) -> bool:
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var n := maxi(ceili(a.distance_to(b) / 0.12), 1)
		for k in n + 1:
			for r in solid:
				if r.has_point(a.lerp(b, float(k) / n)):
					return true
	return false


## A winding path from each field's gate, and each barn's door, to the nearest road or trail.
static func _field_paths(out: Array) -> void:
	var city := City.current()
	var roads := out.filter(func(w: Array) -> bool: return w[3] == Way.TRAIL or w[3] == Way.ROAD)
	var from: Array[Vector2] = []
	for f: Rect2 in city.fields():
		from.append(Vector2(f.position.x + f.size.x * FIELD_GATE, f.end.y))
	for b: Rect2 in city.barns():
		from.append(Vector2(b.get_center().x, b.end.y))
	for i in from.size():
		var best := FIELD_FAR
		var to := Vector2.INF
		for w: Array in roads:
			var p := Geometry2D.get_closest_point_to_segment(from[i], w[0], w[1])
			if p.distance_to(from[i]) < best and not _through_field(from[i], p):
				best = p.distance_to(from[i])
				to = p
		if to == Vector2.INF or best < 0.4:
			continue
		var side := (to - from[i]).orthogonal().normalized() * best * 0.13 * (1.0 if i % 2 == 0 else -1.0)
		_add_line(out, [from[i], from[i].lerp(to, 0.35) + side, from[i].lerp(to, 0.7) - side * 0.5, to], FOOT_WIDTH * 1.35, Way.FOOT)


## Whether the way from `a` to `b` runs through a field's crop.
static func _through_field(a: Vector2, b: Vector2) -> bool:
	for f: Rect2 in City.current().fields():
		for k in 21:
			if f.grow(-0.15).has_point(a.lerp(b, k / 20.0)):
				return true
	return false


static func _add_line(out: Array, pts: Array, width: float, kind: Way, along := 0.0) -> void:
	for i in pts.size() - 1:
		out.append([pts[i], pts[i + 1], width, kind, along])
		along += (pts[i] as Vector2).distance_to(pts[i + 1])


static func _way_texture(ways: Array) -> ImageTexture:
	var n := maxi(ways.size(), 1)
	var img := Image.create(n, 2, false, Image.FORMAT_RGBAF)
	for i in ways.size():
		var w: Array = ways[i]
		img.set_pixel(i, 0, Color(w[0].x, w[0].y, w[1].x, w[1].y))
		img.set_pixel(i, 1, Color(w[2], float(w[3]), w[4], 0.0))
	return ImageTexture.create_from_image(img)


## Where the woods grow, over the whole drawn ground, a WOODS_CELL square a texel: {tex, rect (x, y, width, depth)}.
static func _woods_map() -> Dictionary:
	var r := TownFloor.drawn_area()
	var near := TownFloor._fill()
	var n := Vector2i((r.size / WOODS_CELL).ceil())
	var data := PackedByteArray()
	data.resize(n.x * n.y)
	for j in n.y:
		for i in n.x:
			var g := r.position + (Vector2(i, j) + Vector2(0.5, 0.5)) * WOODS_CELL
			var woods := TownFloor._forest(g) if near.has_point(g) else TownFloor.band_forest(g)
			data[j * n.x + i] = 255 if woods else 0
	var img := Image.create_from_data(n.x, n.y, false, Image.FORMAT_R8, data)
	return {"tex": ImageTexture.create_from_image(img), "rect": Vector4(r.position.x, r.position.y, n.x * WOODS_CELL, n.y * WOODS_CELL)}
