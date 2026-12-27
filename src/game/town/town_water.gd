class_name TownWater
extends Node2D
## A TEST (feat/real-light, --real-light): the rivers as living water over the floor's flat bands: depth, slow sky, ripples and
## foam (town_water.gdshader), and between the two the upside-down images of what stands by the bank, the boats, the bridge and,
## at night, the lamps' long streaks (town_reflect.gdshader). Drawing only; lies on the floor, under the plants.

const WATER := preload("res://src/game/town/town_water.gdshader")
const REFLECT := preload("res://src/game/town/town_reflect.gdshader")
## How much of a bridge's side shows in the water, px up from its foot.
const BRIDGE_UP := 25.0
## A lamp's streak on the water (px).
const STREAK := Vector2(17, 54)
## The west branch's waterfall stays the floor's: this far down from its head (ground units).
const FALL := 0.45

var _rects := PackedVector4Array()
var _screen: Array[PackedVector2Array] = []
var _south := -1
var counts := {}


func setup(town: Town, trees: Array[Dictionary], plants: Array[Dictionary]) -> TownWater:
	name = "Water"
	transform = Iso.BASIS.affine_inverse()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var west := City.current().landmark(&"river_west")
	var river := City.current().landmark(&"river")
	for r: Rect2 in TownMist.water_rects():
		var o := r
		var outer := City.current().map().grow(City.current().border())
		if is_equal_approx(o.position.x, outer.position.x):
			o = o.grow_side(SIDE_LEFT, 4.0)
		if is_equal_approx(o.end.x, outer.end.x):
			o = o.grow_side(SIDE_RIGHT, 4.0)
		if west.has_area() and is_equal_approx(r.end.x, west.end.x) and is_equal_approx(r.position.y, west.position.y):
			_south = _rects.size()
			o = o.expand(Vector2(o.position.x, river.end.y))
		_rects.append(Vector4(o.position.x, o.position.y, o.end.x, o.end.y))
		_screen.append(_poly(r))
	add_child(_surface(0, town.look))
	var pics := Node2D.new()
	pics.name = "Reflections"
	add_child(pics)
	_flat(pics, trees, plants, town)
	for s in town._env.structures():
		_building(pics, s)
	for d in town._env.decor():
		if is_instance_valid(d) and d.kind in Decor.BOBS:
			_boat(pics, d)
	# The boats the floor paints for good (nothing stands before them) lie under this water: they float on it here.
	var floated: Array[Node2D] = []
	for b in town.floor_node.baked_decor:
		if b.kind in Decor.ON_WATER and TownFloor.bakes(b):
			var q := _boat_at(pics, b.kind, b.seed, b.size, b.at)
			if q != null:
				var top := Picture.new()
				top.position = q.position
				top.tex = q.tex
				top.box = Rect2(-q.anchor, q.tex.get_size())
				top.material = Decor.material_for(b.kind)
				floated.append(top)
				counts["floor boats"] = counts.get("floor boats", 0) + 1
	if town.look == Town.Look.NIGHT:
		_lamps(pics, town)
	add_child(_surface(1, town.look))
	for d in floated:
		add_child(d)
	modulate = town.floor_node.tint
	return self


static func _poly(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([Iso.ground_to_screen(r.position), Iso.ground_to_screen(Vector2(r.end.x, r.position.y)),
		Iso.ground_to_screen(r.end), Iso.ground_to_screen(Vector2(r.position.x, r.end.y))])


func _material(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	var six := _rects.duplicate()
	six.resize(6)
	m.set_shader_parameter("water", six)
	m.set_shader_parameter("waters", mini(_rects.size(), 6))
	return m


func _surface(layer: int, look) -> Node2D:
	var n := Node2D.new()
	n.name = "Surface%d" % layer
	n.material = _material(WATER)
	(n.material as ShaderMaterial).set_shader_parameter("layer", layer)
	(n.material as ShaderMaterial).set_shader_parameter("south", _south)
	if _south >= 0:
		(n.material as ShaderMaterial).set_shader_parameter("head", City.current().landmark(&"river_west").position.y + FALL)
	(n.material as ShaderMaterial).set_shader_parameter("night", 1.0 if look == Town.Look.NIGHT else 0.0)
	for p in _screen:
		var poly := Polygon2D.new()
		poly.polygon = p
		poly.use_parent_material = true
		n.add_child(poly)
	return n


func _wet(p: Vector2) -> bool:
	var g := Iso.screen_to_ground(p)
	for r in _rects:
		if g.x > r.x and g.y > r.y and g.x < r.z and g.y < r.w:
			return true
	return false


## Whether the image of something `half` px either side of screen point `foot` and `tall` px high can reach the water.
func _reaches(foot: Vector2, half: float, tall: float) -> bool:
	for x: float in [-half, 0.0, half]:
		var y := 2.0
		while y < tall:
			if _wet(foot + Vector2(x, y)):
				return true
			y += 10.0
	return false


## The trees and reeds: one triangle array for each texture they share.
func _flat(into: Node2D, trees: Array[Dictionary], plants: Array[Dictionary], town: Town) -> void:
	var by := {}
	var add := func(tex: Texture2D, src: Rect2, anchor: Vector2, at: Vector2) -> void:
		var tall := anchor.y
		if not _reaches(at, src.size.x * 0.3, tall):
			return
		if not by.has(tex):
			by[tex] = [PackedVector2Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array(), 0]
		var b: Array = by[tex]
		var o: int = b[0].size()
		var tl := (at + Vector2(-anchor.x, 0.0)).round()
		var ts := tex.get_size()
		b[0].append_array([tl, tl + Vector2(src.size.x, 0), tl + Vector2(src.size.x, tall), tl + Vector2(0, tall)])
		var y0 := (src.position.y + anchor.y) / ts.y
		var y1 := src.position.y / ts.y
		var x0 := src.position.x / ts.x
		var x1 := src.end.x / ts.x
		b[1].append_array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])
		var far := Color(1, 1, 1, 1.0 - clampf(tall / 90.0, 0.0, 1.0))
		b[2].append_array([Color.WHITE, Color.WHITE, far, far])
		b[3].append_array([o, o + 1, o + 2, o, o + 2, o + 3])
		b[4] += 1
	var all: Array[Dictionary] = []
	for t in trees:
		var s := DecorSprites.tree_set(t.kind, t.get("seed", 0), (t.get("size", Vector2.ZERO) as Vector2).y)
		if not s.is_empty():
			all.append({"s": s, "at": t.at})
	for d in plants:
		if d.get("kind", -1) == Decor.Kind.REEDS:
			var s := DecorSprites.plant_set(d)
			if not s.is_empty():
				all.append({"s": s, "at": d.at})
	for s in town._env.structures():
		if is_instance_valid(s) and s.kind == Structure.Kind.TREE and s.sprite is Dictionary and not s.sprite.is_empty():
			all.append({"s": {"tex": s.sprite.stills[&"intact"], "size": s.sprite.size, "anchor": s.sprite.anchor}, "at": s.footprint.end})
	all.sort_custom(func(a, b): return a.at.x + a.at.y < b.at.x + b.at.y)
	for e in all:
		var s: Dictionary = e.s
		add.call(s.tex, s.get("src", Rect2(Vector2.ZERO, s.size)), s.anchor, Iso.ground_to_screen(e.at))
	for tex: Texture2D in by:
		var n := Batch.new()
		n.tex = tex
		n.data = by[tex]
		n.material = _material(REFLECT)
		(n.material as ShaderMaterial).set_shader_parameter("mode", 1)
		into.add_child(n)
		counts["flat"] = counts.get("flat", 0) + int(by[tex][4])


func _building(into: Node2D, s: Structure) -> void:
	if not is_instance_valid(s) or s.destroyed or s.kind in [Structure.Kind.TREE, Structure.Kind.FARM_FIELD] \
			or not (s.sprite is Dictionary) or s.sprite.is_empty():
		return
	var sp: Dictionary = s.sprite
	var at := Iso.ground_to_screen(s.footprint.end)
	var fp := s.footprint.size
	var size: Vector2 = sp.size
	var tall: float = (sp.anchor as Vector2).y
	var bridge: bool = s.kind == Structure.Kind.BRIDGE
	if bridge:
		tall = BRIDGE_UP
	if not (_reaches(at, 4.0, tall) or _reaches(at + Vector2(-32, -16) * fp.x, 2.0, tall) or _reaches(at + Vector2(32, -16) * fp.y, 2.0, tall)
			or _reaches(at + Vector2(32, -16) * fp.y * 0.5, 2.0, tall)):
		return
	var region: Rect2 = sp.get("region", Rect2())
	var src := region if region.has_area() else Rect2(Vector2.ZERO, size)
	var m := -1.0 if sp.mirror else 1.0
	var q := Picture.new()
	q.position = at
	q.tex = sp.stills[&"intact"]
	var x0: float = src.position.x - sp.anchor.x
	var x1: float = src.end.x - sp.anchor.x
	if m < 0.0:
		var keep := x0
		x0 = -x1
		x1 = -keep
	q.box = Rect2(x0, -(fp.x + fp.y) * 16.0 - 4.0, x1 - x0, (fp.x + fp.y) * 16.0 + tall + 8.0)
	var mat := _material(REFLECT)
	for k: Array in [["mode", 0], ["tex_size", q.tex.get_size()], ["anchor", sp.anchor], ["src_at", src.position], ["src_size", src.size],
			["fp", fp], ["mirror", m], ["up_max", BRIDGE_UP if bridge else 1000.0]]:
		mat.set_shader_parameter(k[0], k[1])
	q.material = mat
	into.add_child(q)
	counts["buildings"] = counts.get("buildings", 0) + 1


func _boat(into: Node2D, d: Decor) -> void:
	_boat_at(into, d.kind, d.seed_value, d.size, d.at)


func _boat_at(into: Node2D, kind: int, seed_value: int, bulk: Vector2, at: Vector2) -> Picture:
	var n := DecorSprites.name_for(kind, seed_value, bulk, at, true)
	var s := DecorSprites.decor_set(n) if n != "" else {}
	if s.is_empty():
		return null
	var img: Image = (s.tex as Texture2D).get_image()
	var size: Vector2 = s.size
	var low := Image.create(int(size.x), 1, false, Image.FORMAT_R8)
	for x in int(size.x):
		var y := int(size.y) - 1
		while y > 0 and img.get_pixel(x, y).a < 0.5:
			y -= 1
		low.set_pixel(x, 0, Color(float(y) / 255.0, 0, 0))
	var q := Picture.new()
	q.position = Iso.ground_to_screen(at)
	q.tex = s.tex
	q.anchor = s.anchor
	q.box = Rect2(-s.anchor.x, -40.0, size.x, size.y + 40.0)
	var mat := _material(REFLECT)
	for k: Array in [["mode", 2], ["tex_size", q.tex.get_size()], ["anchor", s.anchor], ["src_size", size], ["hull", ImageTexture.create_from_image(low)],
			["strength", 0.7]]:
		mat.set_shader_parameter(k[0], k[1])
	q.material = mat
	into.add_child(q)
	counts["boats"] = counts.get("boats", 0) + 1
	return q


func _lamps(into: Node2D, town: Town) -> void:
	var data := [PackedVector2Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array(), 0]
	for l in TownPools.pools_for(town):
		var foot := Iso.ground_to_screen(l.g)
		var up := maxf(foot.y - (l.pos as Vector2).y, 4.0)
		var top := (foot + Vector2(0, up - 6.0)).round()
		if not (_wet(top + Vector2(0, 4)) or _wet(top + Vector2(0, STREAK.y * 0.6))):
			continue
		var o: int = data[0].size()
		var x := (l.pos as Vector2).x
		data[0].append_array([Vector2(x - STREAK.x * 0.5, top.y), Vector2(x + STREAK.x * 0.5, top.y), Vector2(x + STREAK.x * 0.5, top.y + STREAK.y),
			Vector2(x - STREAK.x * 0.5, top.y + STREAK.y)])
		data[1].append_array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		data[2].append_array([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
		data[3].append_array([o, o + 1, o + 2, o, o + 2, o + 3])
		data[4] += 1
	counts["lamps"] = data[4]
	if data[4] == 0:
		return
	var n := Batch.new()
	n.data = data
	n.material = _material(REFLECT)
	(n.material as ShaderMaterial).set_shader_parameter("mode", 3)
	into.add_child(n)


class Batch extends Node2D:
	var tex: Texture2D
	var data: Array

	func _draw() -> void:
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), data[3], data[0], data[2], data[1], PackedInt32Array(),
			PackedFloat32Array(), tex.get_rid() if tex != null else RID())


class Picture extends Node2D:
	var tex: Texture2D
	var anchor := Vector2.ZERO
	var box := Rect2()

	func _draw() -> void:
		draw_texture_rect(tex, box, false)
