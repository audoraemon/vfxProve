class_name GroundSkin
extends RefCounted
## The rich ground (docs/superpowers/specs/2026-12-27-ground-and-shadows.md): roads with wheel tracks and ragged sides, grass in tufts, stones
## laid one by one. TownFloor bakes it into its one floor texture when the town is built, in three passes on the graphics card: a map of which
## ground lies where (MapPaint), how grassy each spot is (ground_fields.gdshader), and the ground itself (ground_skin.gdshader). It costs
## nothing afterwards. `--ground=off` keeps the plain ground.

## Kinds of ground on the map (ground_noise.gdshaderinc's ID_*).
enum Id { MEADOW = 0, COBBLE = 2, FLAG = 3, BLOCK = 4, YARD = 5, FIELD = 6, SAND = 7, LAWN = 8, MUD = 9 }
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

static var enabled := true
static var _read := false
static var _on := false


static func on() -> bool:
	if not _read:
		_read = true
		_on = not "--ground=off" in OS.get_cmdline_user_args()
	return enabled and _on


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


static func _add_line(out: Array, pts: Array, width: float, kind: Way) -> void:
	var along := 0.0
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
