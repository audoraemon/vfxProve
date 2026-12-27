class_name TownRelief
extends Node
## A TEST (feat/real-light, --real-light): lamplight with a direction. Every standing building's light is worked out once, pixel by
## pixel, from the lamps round it and the way each wall faces (the face maps), and kept in one atlas. The light map (TownPools)
## then draws each building's own light over the ground's pools, back to front, in one draw call: a wall turned to a lamp
## glows, its neighbour round the corner stays in the moonlight. Drawing only.

const FACES := "res://tools/dev/real_light/faces/"
const ATLAS_W := 2048
const PAD := 2
## A lamp reaches this much further up a wall than its pool on the ground, and burns this high at least (ground units).
const REACH := 2.3
const LOW := 0.42
const POWER := 1.9
const MAX_LAMPS := 16

## The fires painted into a building's art: set -> [px in the art, "wall" (on the left wall) or "top" (over the middle), strength].
const PAINTED := {"town_gate": [[Vector2(15, 83), "wall", 0.85], [Vector2(54, 102), "wall", 0.85]],
	"town_tower": [[Vector2(60, 36), "top", 1.3]], "town_tower_corner": [[Vector2(74, 38), "top", 1.3]],
	"citadel_tower": [[Vector2(51, 10), "top", 1.0]], "smithy": [[Vector2(47, 81), "wall", 0.8]], "barracks": [[Vector2(190, 115), "right", 0.8]]}

## Flat tops: set (its name's start) -> how high its deck lies over its foot (px), so a fire on it lights the stones round it.
const DECKS := {"bridge_stone": 17.0, "town_tower_corner": 84.0, "town_tower": 118.0, "town_gate": 62.0, "town_wall": 36.0, "town_postern": 36.0}

static var _read := false
static var _on := false
static var _faces := {}

## Per building drawn: {rect: its place on screen (world px), uv: its place in the atlas (px), y: its front corner's}.
var pieces: Array[Dictionary] = []
var atlas: SubViewport
var _town: Town
var _lamps: Array[Dictionary] = []


static func on() -> bool:
	if not _read:
		_read = true
		_on = "--real-light" in OS.get_cmdline_user_args()
	return _on


## Set `n`'s face map, or null.
static func face_of(n: String) -> Texture2D:
	if not _faces.has(n):
		var img := Image.load_from_file(ProjectSettings.globalize_path(FACES + n + ".png")) if FileAccess.file_exists(FACES + n + ".png") else null
		_faces[n] = ImageTexture.create_from_image(img) if img != null else null
	return _faces[n]


## A light for every painted fire and every flame a building keeps over its sprite (the bridge's and the walls' torches), as
## TownPools.pools_for() lists them.
static func flames(env: EnvironmentField) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in env.structures():
		if not is_instance_valid(s) or s.destroyed or not (s.sprite is Dictionary) or s.sprite.is_empty():
			continue
		var at := Iso.ground_to_screen(s.footprint.end)
		var n := SpriteArt.name_for(s)
		var key := "town_tower_corner" if n.begins_with("town_tower_corner") else ("town_tower" if n.begins_with("town_tower") else n)
		for f: Array in PAINTED.get(key, []):
			var d: Vector2 = f[0] - s.sprite.anchor
			var g := s.footprint.end
			if f[1] == "wall":
				g += Vector2(d.x / 32.0, 0.22)
			elif f[1] == "right":
				g += Vector2(0.22, -d.x / 32.0)
			else:
				g = s.footprint.get_center()
			out.append({"pos": at + d, "radius": 62.0, "color": Structure.TORCH_LIGHT, "flicker": 1.0, "alpha": f[2], "g": g, "aloft": f[1] == "top"})
		if s.kind == Structure.Kind.BRIDGE or s.art.get("torch", false):
			for t: Vector2 in s._flame_tips():
				out.append({"pos": at + t, "radius": 52.0, "color": Structure.TORCH_LIGHT, "flicker": 1.0, "alpha": 0.8,
					"g": Iso.screen_to_ground(at + t + Vector2(0, 26 if s.kind == Structure.Kind.BRIDGE else 22))})
	return out


func setup(town: Town, pools: Array[Dictionary]) -> TownRelief:
	name = "Relief"
	_town = town
	for p in pools:
		var g: Vector2 = p.g
		var up := maxf((Iso.ground_to_screen(g).y - (p.pos as Vector2).y) / 38.0 + (0.45 if p.get("aloft", false) else 0.12), LOW)
		_lamps.append({"at": Vector3(g.x, g.y, up), "reach": float(p.radius) / 45.25 * REACH,
			"power": float(p.get("alpha", TownPools.TORCH_ALPHA)) * POWER})
	return self


func _ready() -> void:
	atlas = SubViewport.new()
	atlas.name = "ReliefAtlas"
	atlas.disable_3d = true
	atlas.transparent_bg = true
	atlas.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(atlas)
	var todo: Array[Dictionary] = []
	for s in _town._env.structures():
		var d := _piece(s)
		if not d.is_empty():
			todo.append(d)
	# What stands in front of a building (a tree by a tower) has its own light, or it would wear the wall's behind it.
	var walls := todo.duplicate()
	for d in _town._env.decor():
		var c := _card(d, walls)
		if not c.is_empty():
			todo.append(c)
	todo.sort_custom(func(a, b): return a.src.size.y > b.src.size.y)
	var at := Vector2(PAD, PAD)
	var row := 0.0
	for d in todo:
		var sz: Vector2 = d.src.size
		if at.x + sz.x + PAD * 2 > ATLAS_W:
			at = Vector2(PAD, at.y + row + PAD)
			row = 0.0
		d["uv"] = Rect2(at, sz)
		at.x += ceilf(sz.x) + PAD
		row = maxf(row, ceilf(sz.y))
		_bake(d)
		pieces.append(d)
	atlas.size = Vector2i(ATLAS_W, int(at.y + row + PAD))
	pieces.sort_custom(func(a, b): return a.y < b.y if a.flat == b.flat else a.flat)


## A standing building's place on screen and in its art, or {}.
func _piece(s: Structure) -> Dictionary:
	if not is_instance_valid(s) or s.destroyed or s.kind == Structure.Kind.FARM_FIELD or not (s.sprite is Dictionary) or s.sprite.is_empty():
		return {}
	var n := SpriteArt.name_for(s)
	var face := face_of(n)
	if face == null:
		return {}
	var sp: Dictionary = s.sprite
	var region: Rect2 = sp.get("region", Rect2())
	var src := region if region.has_area() else Rect2(Vector2.ZERO, sp.size)
	var m := -1.0 if sp.mirror else 1.0
	var at := Iso.ground_to_screen(s.footprint.end)
	var tl := src.position - (sp.anchor as Vector2)
	return {"s": s, "src": src, "face": face, "art": sp.stills[&"intact"], "anchor": sp.anchor, "mirror": m, "run": region.has_area(),
		"rect": Rect2(at + (tl if m > 0.0 else Vector2(-tl.x - src.size.x, tl.y)), src.size), "y": at.y, "flat": s.z_index < 0, "name": n}


## A piece of decor that stands in front of one of `walls`, or {}: an upright card with its own art's shape.
func _card(d: Decor, walls: Array[Dictionary]) -> Dictionary:
	if not is_instance_valid(d) or d.down or d.kind in Decor.ON_WATER:
		return {}
	var n := DecorSprites.name_for(d.kind, d.seed_value, d.size, d.at)
	var set_ := DecorSprites.decor_set(n) if n != "" else {}
	if d.kind in [Decor.Kind.OAK, Decor.Kind.PINE]:
		set_ = DecorSprites.tree_set(d.kind, d.seed_value, d.size.y)
	if set_.is_empty() or d.kind in DecorSprites.RUNS:
		return {}
	var sc := ArtTuning.scale(d.tuning_key()) * d.scale_mul
	var at := Iso.ground_to_screen(d.at)
	var m := -1.0 if DecorSprites.flipped(d.kind, d.seed_value) else 1.0
	var tl: Vector2 = -(set_.anchor as Vector2)
	var rect := Rect2(at + (tl if m > 0.0 else Vector2(-tl.x - set_.size.x, tl.y)) * sc, set_.size * sc)
	for w in walls:
		if w.y < at.y and not w.flat and (w.rect as Rect2).intersects(rect):
			return {"s": d, "src": Rect2(Vector2.ZERO, set_.size), "face": null, "art": set_.tex, "anchor": set_.anchor, "mirror": m, "run": false,
				"rect": rect, "y": at.y, "flat": false, "name": n}
	return {}


func _bake(d: Dictionary) -> void:
	var s = d.s
	var foot := Rect2(s.at, Vector2.ZERO) if s is Decor else (s as Structure).footprint
	var box: Vector2 = (d.src.size as Vector2).ceil() + Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/game/town/relief_bake.gdshader")
	var art: Texture2D = d.art
	for k: String in {"art": 0, "face": 0, "anchor": 0, "mirror": 0, "run": 0}:
		mat.set_shader_parameter(k, d[k])
	mat.set_shader_parameter("tex_size", art.get_size())
	mat.set_shader_parameter("src_at", d.src.position)
	mat.set_shader_parameter("src_size", box)
	mat.set_shader_parameter("corner", foot.end)
	mat.set_shader_parameter("fp", foot.size)
	mat.set_shader_parameter("card", s is Decor)
	for k: String in DECKS:
		if (d.name as String).begins_with(k):
			mat.set_shader_parameter("deck", DECKS[k])
			break
	var near: Array[Dictionary] = []
	for l in _lamps:
		var g := Vector2(l.at.x, l.at.y)
		if g.distance_to(g.clamp(foot.position, foot.end)) < l.reach:
			near.append(l)
	near.sort_custom(func(a, b): return a.power * a.reach - Vector2(a.at.x, a.at.y).distance_to(foot.end) > b.power * b.reach - Vector2(b.at.x, b.at.y).distance_to(foot.end))
	var lamp := PackedVector4Array()
	var power := PackedFloat32Array()
	for l in near.slice(0, MAX_LAMPS):
		lamp.append(Vector4(l.at.x, l.at.y, l.at.z, l.reach))
		power.append(l.power)
	mat.set_shader_parameter("count", lamp.size())
	lamp.resize(MAX_LAMPS)
	power.resize(MAX_LAMPS)
	mat.set_shader_parameter("lamp", lamp)
	mat.set_shader_parameter("power", power)
	var q := Quad.new()
	q.box = Rect2(Vector2.ZERO, box)
	q.position = d.uv.position
	q.material = mat
	atlas.add_child(q)


## The node that draws every building's light into the light map, over the pools.
func canvas() -> Node2D:
	var c := Lights.new()
	c.relief = self
	c.name = "ReliefLights"
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/game/town/relief_light.gdshader")
	mat.set_shader_parameter("atlas", atlas.get_texture())
	c.material = mat
	return c


class Quad extends Node2D:
	var box := Rect2()

	func _draw() -> void:
		draw_rect(box, Color.WHITE)


	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


class Lights extends Node2D:
	var relief: TownRelief
	var drawn := 0

	func _draw() -> void:
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var idx := PackedInt32Array()
		var size := Vector2(relief.atlas.size)
		for d in relief.pieces:
			var s = d.s
			if not is_instance_valid(s) or (s.down if s is Decor else s.destroyed):
				continue
			var r: Rect2 = d.rect
			var u := Rect2(d.uv.position / size, d.uv.size / size)
			var o := pts.size()
			var x0 := u.position.x if d.mirror > 0.0 else u.end.x
			var x1 := u.end.x if d.mirror > 0.0 else u.position.x
			pts.append_array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
			uvs.append_array([Vector2(x0, u.position.y), Vector2(x1, u.position.y), Vector2(x1, u.end.y), Vector2(x0, u.end.y)])
			for k in [0, 1, 2, 0, 2, 3]:
				idx.append(o + k)
		drawn = pts.size() / 4
		if not idx.is_empty():
			var cols := PackedColorArray()
			cols.resize(pts.size())
			cols.fill(Color.WHITE)
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs)
