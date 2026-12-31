class_name TownWater
extends Node2D
## The rivers and the harbour of the DAY and NIGHT looks as living water (docs/superpowers/specs/2026-12-27-real-light-and-water.md),
## laid over the floor's flat bands: a pale bed at the banks falling to deep water, slow sky, ripples and foam (town_water.gdshader),
## and between them the upside-down images of what stands by the bank, the boats, the bridges and, at night, the lamps' long
## broken streaks (town_reflect.gdshader). It lies on the floor, under the plants, the shadows and the mist. An image goes when
## its building falls or its boat is carried off. Drawing only; `--real-light=off` has the floor's flat bands and glints back.

const WATER := preload("res://src/game/town/town_water.gdshader")
const REFLECT := preload("res://src/game/town/town_reflect.gdshader")
## The shaders' water rects.
const MAX_WATERS := 6
## How much of a bridge's side shows in the water, px up from its foot.
const BRIDGE_UP := 25.0
## A lamp's streak on the water (px).
const STREAK := Vector2(17, 54)
## The west branch's waterfall stays the floor's: this far down from its head (ground units).
const FALL := 0.45

## What lies in the water, for tests: {flat, buildings, boats, floor_boats}.
var counts := {}
var _rects := PackedVector4Array()
var _screen: Array[PackedVector2Array] = []
var _south := -1
var _env: EnvironmentField
var _floor: TownFloor
var _pictures: Array[Picture] = []
var _batches: Array[Batch] = []
var _pools: TownPools
var _streaks: Batch
## The lamps over the water: {i: its pool, x, y: its streak's top (px), a: the strength last drawn}.
var _lamps: Array[Dictionary] = []
var _since := 0.0
## Instance ids of the buildings hit since the last frame.
var _hit := {}


## `trees` and `plants`: the forest's and the plant layer's pieces ({kind, at, size, seed}).
func setup(town: Town, trees: Array[Dictionary], plants: Array[Dictionary]) -> TownWater:
	name = "Water"
	_env = town._env
	_floor = town.floor_node
	add_to_group(&"decor_art")
	transform = Iso.BASIS.affine_inverse()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Lit as the floor's texture is.
	modulate = _floor.tint
	_waters()
	var night := town.look == Town.Look.NIGHT
	add_child(_surface(0, night))
	var pics := Node2D.new()
	pics.name = "Reflections"
	add_child(pics)
	_flat(pics, trees, plants)
	for s in _env.structures():
		_building(pics, s)
	for d in _env.decor():
		if is_instance_valid(d) and d.kind in Decor.BOBS:
			_boat(pics, d.kind, d.seed_value, d.size, d.at, d)
	# The boats the floor paints for good (nothing stands before them) lie under this water: they float on it here.
	var afloat := Node2D.new()
	afloat.name = "Afloat"
	for b in _floor.baked_decor:
		if b.kind in Decor.ON_WATER and TownFloor.bakes(b):
			_float(pics, afloat, b)
	_streaks = Batch.new()
	_streaks.material = _material(REFLECT)
	(_streaks.material as ShaderMaterial).set_shader_parameter("mode", 3)
	pics.add_child(_streaks)
	add_child(_surface(1, night))
	if _south >= 0 and TownFall.on():
		add_child(TownFall.new().setup(night))
	add_child(afloat)
	_env.structure_destroyed.connect(_on_structure)
	_env.structure_restored.connect(_on_structure)
	_env.structure_removed.connect(_on_structure)
	_env.structure_hit.connect(_on_hit)
	_env.decor_removed.connect(_on_decor)
	art_changed()
	return self


func _ready() -> void:
	art_changed()  # the floor has made its glints by now


## The water's ground rects, run on past the drawn ground, so its shore lies only where a bank is. A branch flowing south into the
## river reaches across it: one water, no seam.
func _waters() -> void:
	var city := City.current()
	var river := city.landmark(&"river")
	var west := city.landmark(&"river_west")
	var outer := city.map().grow(city.border())
	for r: Rect2 in TownMist.water_rects().slice(0, MAX_WATERS):
		var o := r
		var shown := r
		if is_equal_approx(o.position.x, outer.position.x):
			o = o.grow_side(SIDE_LEFT, 4.0)
		if is_equal_approx(o.end.x, outer.end.x):
			o = o.grow_side(SIDE_RIGHT, 4.0)
		if west.has_area() and is_equal_approx(r.end.x, west.end.x) and is_equal_approx(r.position.y, west.position.y):
			_south = _rects.size()
			o = o.expand(Vector2(o.position.x, river.end.y))
			shown = r.expand(Vector2(r.position.x, river.end.y))
		_rects.append(Vector4(o.position.x, o.position.y, o.end.x, o.end.y))
		_screen.append(PackedVector2Array([Iso.ground_to_screen(shown.position), Iso.ground_to_screen(Vector2(shown.end.x, shown.position.y)),
			Iso.ground_to_screen(shown.end), Iso.ground_to_screen(Vector2(shown.position.x, shown.end.y))]))


func _material(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	var six := _rects.duplicate()
	six.resize(MAX_WATERS)
	m.set_shader_parameter("water", six)
	m.set_shader_parameter("waters", _rects.size())
	return m


## One layer of the water, a polygon for each rect (0 the water, 1 what lies on it). Where two rects overlap (a basin on the river),
## the later one draws only its own part: the shader leaves out what an earlier rect holds.
func _surface(layer: int, night: bool) -> Node2D:
	var n := Node2D.new()
	n.name = "Surface%d" % layer
	for i in _screen.size():
		var mat := _material(WATER)
		mat.set_shader_parameter("layer", layer)
		mat.set_shader_parameter("south", _south)
		mat.set_shader_parameter("own", i)
		mat.set_shader_parameter("night", 1.0 if night else 0.0)
		if _south >= 0 and not TownFall.on():
			mat.set_shader_parameter("head", City.current().landmark(&"river_west").position.y + FALL)
		var poly := Polygon2D.new()
		poly.polygon = _screen[i]
		poly.material = mat
		n.add_child(poly)
	return n


## Whether screen point `p` lies on water.
func wet(p: Vector2) -> bool:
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
			if wet(foot + Vector2(x, y)):
				return true
			y += 10.0
	return false


## The trees and reeds: one triangle array for each texture they share.
func _flat(into: Node2D, trees: Array[Dictionary], plants: Array[Dictionary]) -> void:
	var all: Array[Dictionary] = []
	for t in trees:
		_plant(all, DecorSprites.tree_set(t.kind, t.get("seed", 0), (t.get("size", Vector2.ZERO) as Vector2).y, true), t.at, null)
	for d in plants:
		if d.get("kind", -1) == Decor.Kind.REEDS:
			_plant(all, DecorSprites.plant_set(d, true), d.at, null)
	for d in _env.decor():
		if is_instance_valid(d) and d.kind in [Decor.Kind.OAK, Decor.Kind.PINE]:
			_plant(all, DecorSprites.tree_set(d.kind, d.seed_value, d.size.y, true), d.at, d)
	for s in _env.structures():
		if is_instance_valid(s) and s.kind == Structure.Kind.TREE and not s.sprite.is_empty():
			_plant(all, {"tex": s.sprite.stills[&"intact"], "size": s.sprite.size, "anchor": s.sprite.anchor}, s.footprint.end, s)
	all.sort_custom(func(a, b): return a.at.y < b.at.y)
	var by := {}
	for e in all:
		if not by.has(e.art.tex):
			by[e.art.tex] = []
		by[e.art.tex].append(e)
	for tex: Texture2D in by:
		var n := Batch.new()
		n.tex = tex
		n.items = by[tex]
		n.material = _material(REFLECT)
		(n.material as ShaderMaterial).set_shader_parameter("mode", 1)
		into.add_child(n)
		_batches.append(n)
	counts["flat"] = all.size()


func _plant(into: Array[Dictionary], art: Dictionary, at: Vector2, ref: Object) -> void:
	if art.is_empty():
		return
	var foot := Iso.ground_to_screen(at)
	if _reaches(foot, (art.size as Vector2).x * 0.3, (art.anchor as Vector2).y):
		into.append({"art": art, "at": foot, "ref": ref, "live": ref != null})


func _building(into: Node2D, s: Structure) -> void:
	if not is_instance_valid(s) or s.destroyed or s.kind in [Structure.Kind.TREE, Structure.Kind.FARM_FIELD] or s.sprite.is_empty() \
			or s.sprite.has("fit"):
		return
	var sp: Dictionary = s.sprite
	var at := Iso.ground_to_screen(s.footprint.end)
	var fp := s.footprint.size
	var bridge: bool = s.kind == Structure.Kind.BRIDGE
	var tall: float = BRIDGE_UP if bridge else (sp.anchor as Vector2).y
	if not (_reaches(at, 4.0, tall) or _reaches(at + Vector2(-32, -16) * fp.x, 2.0, tall) or _reaches(at + Vector2(32, -16) * fp.y, 2.0, tall)
			or _reaches(at + Vector2(32, -16) * fp.y * 0.5, 2.0, tall) or _reaches(at + Vector2(-32, -16) * fp.x * 0.5, 2.0, tall)):
		return
	var region: Rect2 = sp.get("region", Rect2())
	var src := region if region.has_area() else Rect2(Vector2.ZERO, sp.size)
	var m := -1.0 if sp.mirror else 1.0
	var q := Picture.new()
	q.position = at
	q.tex = sp.stills.get(s.sprite_state(), sp.stills[&"intact"])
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
	_hang(into, q, s, "buildings")


## A boat's or a jetty's image, hung column by column from its hull's lowest pixel.
func _boat(into: Node2D, kind: int, seed_value: int, bulk: Vector2, at: Vector2, ref: Object) -> Picture:
	var n := DecorSprites.name_for(kind, seed_value, bulk, at, true)
	var s := DecorSprites.decor_set(n) if n != "" else {}
	if s.is_empty():
		return null
	var img: Image = (s.tex as Texture2D).get_image()
	if img == null:
		return null
	if img.is_compressed():
		img.decompress()
	var size: Vector2 = s.size
	var low := Image.create(int(size.x), 1, false, Image.FORMAT_R8)
	for x in int(size.x):
		var y := int(size.y) - 1
		while y > 0 and img.get_pixel(x, y).a < 0.5:
			y -= 1
		low.set_pixel(x, 0, Color(float(y) / 255.0, 0, 0))
	var q := _hull(s.tex, size, s.anchor, ImageTexture.create_from_image(low))
	q.position = Iso.ground_to_screen(at)
	_hang(into, q, ref, "boats")
	return q


## The image of a hull `size` px across; `low`: its lowest pixel in each column (R8, one row).
func _hull(tex: Texture2D, size: Vector2, anchor: Vector2, low: Texture2D) -> Picture:
	var q := Picture.new()
	q.tex = tex
	q.box = Rect2(-anchor.x, -40.0, size.x, size.y + 40.0)
	var mat := _material(REFLECT)
	for k: Array in [["mode", 2], ["tex_size", tex.get_size()], ["anchor", anchor], ["src_size", size], ["hull", low], ["strength", 0.7]]:
		mat.set_shader_parameter(k[0], k[1])
	q.material = mat
	return q


## The image of a boat under way (RiverLife), which moves it along with the boat and frees it.
func afloat(art: Dictionary) -> Node2D:
	var q := _hull(art.tex, art.size, art.anchor, art.low)
	get_node(^"Reflections").add_child(q)
	return q


## Baked piece `b` afloat on this water, with its image under it.
func _float(pics: Node2D, afloat: Node2D, b: Dictionary) -> void:
	var under := _boat(pics, b.kind, b.seed, b.size, b.at, null)
	if under == null:
		return
	var s := DecorSprites.decor_set(DecorSprites.name_for(b.kind, b.seed, b.size, b.at, true))
	var top := Picture.new()
	top.position = under.position
	top.tex = under.tex
	top.box = Rect2(-s.anchor, s.size)
	top.modulate = b.get("tint", Color.WHITE)
	top.material = Decor.material_for(b.kind) if b.kind in Decor.BOBS else PixelAa.material()
	PixelAa.blend(top)
	afloat.add_child(top)
	counts["floor_boats"] = counts.get("floor_boats", 0) + 1


func _hang(into: Node2D, q: Picture, ref: Object, what: String) -> void:
	q.ref = ref
	q.live = ref != null
	into.add_child(q)
	_pictures.append(q)
	counts[what] = counts.get(what, 0) + 1


## NIGHT's streaks: every lamp of `pools` whose image falls on the water, as strong as its pool is now.
func light(pools: TownPools) -> void:
	_pools = pools
	for l in pools.lamp_points():
		var foot := Iso.ground_to_screen(l.g)
		var top := Vector2((l.pos as Vector2).x, foot.y + maxf(foot.y - (l.pos as Vector2).y, 4.0) - 6.0).round()
		if wet(top + Vector2(0, 4)) or wet(top + Vector2(0, STREAK.y * 0.6)):
			_lamps.append({"i": l.i, "at": top, "a": -1.0})
	counts["lamps"] = _lamps.size()
	pools.damp(_screen)
	_streak()


## Draws the streaks again when a lamp over the water went out, came back or dimmed.
func _streak() -> void:
	if not is_instance_valid(_pools):
		return
	var changed := false
	for l in _lamps:
		var a := _pools.share_of(l.i)
		if absf(a - float(l.a)) > 0.03 or (a == 0.0 and l.a != 0.0):
			l.a = a
			changed = true
	if changed:
		_streaks.streaks = _lamps
		_streaks.queue_redraw()


func _process(delta: float) -> void:
	_since += delta
	if _since > 0.2:
		_since = 0.0
		_streak()
	refresh()


## Buildings that were hit show their cracks in the water too (a blow is told before it cracks the walls).
func refresh() -> void:
	for id: int in _hit:
		var s := instance_from_id(id) as Structure
		if s != null:
			_on_structure(s)
	_hit.clear()


func _on_hit(s: Structure, _amount := 0.0, _kind := &"") -> void:
	_hit[s.get_instance_id()] = true


## Whether what an image shows is still there.
static func _stands(ref) -> bool:
	return is_instance_valid(ref) and not (ref as Node).is_queued_for_deletion() and not (ref.down if ref is Decor else ref.destroyed)


func _on_structure(s: Structure, _a = null, _b = null) -> void:
	for q in _pictures:
		if not is_same(q.ref, s):
			continue
		q.visible = _stands(s)
		var tex: Texture2D = s.sprite.stills.get(s.sprite_state()) if q.visible and not s.sprite.is_empty() else null
		if tex != null and tex != q.tex and tex.get_size() == q.tex.get_size():
			q.tex = tex
			q.queue_redraw()
	if s.kind == Structure.Kind.TREE:
		for b in _batches:
			b.queue_redraw()


func _on_decor(d: Decor) -> void:
	for q in _pictures:
		if is_same(q.ref, d):
			q.visible = false
			q.ref = null
	for b in _batches:
		for e in b.items:
			if e.live and is_same(e.ref, d):
				e.ref = null
				b.queue_redraw()


## F7: the drawn art keeps the floor's own water.
func art_changed() -> void:
	visible = SpriteArt.on()
	if is_instance_valid(_floor):
		var glints := _floor.get_node_or_null("RiverGlints")
		if glints != null:
			(glints as Node2D).visible = not visible


## Plants of one texture, or the lamps' streaks, in one triangle array.
class Batch extends Node2D:
	var tex: Texture2D
	## {art: {tex, size, anchor}, at: its foot (px), ref: the Structure or Decor it is, live: whether it has one}.
	var items: Array = []
	var streaks: Array[Dictionary] = []
	var _pts := PackedVector2Array()
	var _uvs := PackedVector2Array()
	var _cols := PackedColorArray()
	var _idx := PackedInt32Array()

	func _quad(r: Rect2, u: Rect2, near: Color, far: Color) -> void:
		var o := _pts.size()
		_pts.append_array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		_uvs.append_array([u.position, Vector2(u.end.x, u.position.y), u.end, Vector2(u.position.x, u.end.y)])
		_cols.append_array([near, near, far, far])
		_idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3])

	func _draw() -> void:
		_pts.clear()
		_uvs.clear()
		_cols.clear()
		_idx.clear()
		for e in items:
			if e.live and not TownWater._stands(e.ref):
				continue
			var s: Dictionary = e.art
			var tall: float = s.anchor.y
			var ts := (s.tex as Texture2D).get_size()
			_quad(Rect2(((e.at as Vector2) + Vector2(-s.anchor.x, 0.0)).round(), Vector2(s.size.x, tall)),
				Rect2(0.0, tall / ts.y, s.size.x / ts.x, -tall / ts.y), Color.WHITE, Color(1, 1, 1, 1.0 - clampf(tall / 90.0, 0.0, 1.0)))
		for l in streaks:
			if l.a > 0.01:
				var c := Color(1, 1, 1, clampf(l.a, 0.0, 1.0))
				_quad(Rect2((l.at as Vector2) - Vector2(TownWater.STREAK.x * 0.5, 0.0), TownWater.STREAK), Rect2(0, 0, 1, 1), c, c)
		if not _idx.is_empty():
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _idx, _pts, _cols, _uvs, PackedInt32Array(),
				PackedFloat32Array(), tex.get_rid() if tex != null else RID())


## One image (or a floating boat): `tex` over `box`; the shader finds its pixels.
class Picture extends Node2D:
	var tex: Texture2D
	var box := Rect2()
	var ref
	var live := false

	func _draw() -> void:
		draw_texture_rect(tex, box, false)
