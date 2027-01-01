class_name MirrorImages
extends Node2D
## What stands beside a pane of Mirrorfold Passage's glass, upside down in it: the houses, walls and towers whose foot is near enough, hung from their base
## line as the river does (TownWater), and everyone who walks past or over it. It lies on the ground layer over the pane. Drawing only.

const SHADER := preload("res://shaders/mirror_image.gdshader")
## How far beyond the pane's edge a person's image still reaches into it (ground units).
const REACH := 1.1

var fx: FxTimeline
var _middle := Vector2.ZERO
var _reach := 0.0
var _pane := PackedVector2Array()
var _mats: Array[ShaderMaterial] = []
var _folk: Folk


## The images of a pane from `start` along `dir`, on the ground layer. Give it the pane's own parameters with put().
func setup(owner_fx: FxTimeline, start: Vector2, dir: Vector2, length: float, half: float) -> MirrorImages:
	fx = owner_fx
	transform = Iso.BASIS.affine_inverse()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_middle = start + dir * length * 0.5
	_reach = length * 0.5 + half + REACH
	# The pane on the screen, and the px a crossing's ring may push an image: a house whose image never comes over it has none.
	var along := dir * (length * 0.5 + 0.3)
	var wide := Vector2(-dir.y, dir.x) * (half + 0.3)
	for corner: Vector2 in [along + wide, along - wide, -along - wide, -along + wide]:
		_pane.append(Iso.ground_to_screen(_middle + corner))
	if fx.ctx.env != null:
		for s: Structure in fx.ctx.env.near(_middle, _reach + 3.0):
			_house(s)
	_folk = Folk.new()
	_folk.images = self
	_folk.material = _material(1)
	add_child(_folk)
	return self


func put(param: StringName, value: Variant) -> void:
	for m in _mats:
		m.set_shader_parameter(param, value)


func _material(mode: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("silver", Vector3(0.80, 0.88, 0.90))
	_mats.append(m)
	return m


func _house(s: Structure) -> void:
	if not is_instance_valid(s) or s.destroyed or s.kind in [Structure.Kind.TREE, Structure.Kind.FARM_FIELD, Structure.Kind.BRIDGE] \
			or s.sprite.is_empty() or s.sprite.has("fit"):
		return
	var sp: Dictionary = s.sprite
	var fp := s.footprint.size
	var region: Rect2 = sp.get("region", Rect2())
	var src := region if region.has_area() else Rect2(Vector2.ZERO, sp.size)
	var m := -1.0 if sp.mirror else 1.0
	var x0: float = src.position.x - sp.anchor.x
	var x1: float = src.end.x - sp.anchor.x
	var foot := Iso.ground_to_screen(s.footprint.end)
	var box := Rect2(minf(x0 * m, x1 * m), -(fp.x + fp.y) * 16.0 - 4.0, x1 - x0, (fp.x + fp.y) * 16.0 + (sp.anchor as Vector2).y + 8.0)
	var at := Rect2(foot + box.position, box.size)
	if Geometry2D.intersect_polygons(_pane, PackedVector2Array([at.position, Vector2(at.end.x, at.position.y), at.end, Vector2(at.position.x, at.end.y)])).is_empty():
		return
	var h := House.new()
	h.stands = s
	h.position = foot
	h.tex = sp.stills.get(s.sprite_state(), sp.stills[&"intact"])
	h.box = box
	var mat := _material(0)
	for k: Array in [["tex_size", h.tex.get_size()], ["anchor", sp.anchor], ["src_at", src.position], ["src_size", src.size], ["fp", fp], ["mirror", m]]:
		mat.set_shader_parameter(k[0], k[1])
	h.material = mat
	add_child(h)


## One building's image. It goes when the building falls.
class House extends Node2D:
	var stands: Structure
	var tex: Texture2D
	var box := Rect2()

	func _process(_delta: float) -> void:
		if not is_instance_valid(stands) or stands.destroyed:
			queue_free()

	func _draw() -> void:
		draw_texture_rect(tex, box, false)


## Everyone near the glass, their feet on their own feet.
class Folk extends Node2D:
	var images: MirrorImages
	var _beat := PassageParts.Beat.new()

	func _process(delta: float) -> void:
		if _beat.due(delta):
			queue_redraw()

	func _draw() -> void:
		var field := images.fx.ctx.field
		if field == null:
			return
		for e in field.fighters_in_radius(images._middle, images._reach):  # (in_radius() would wake the ranks of a battle)
			var p := e as Person
			if p == null or p.inside or not p.visible or p.drawn_atlas == null or not p.drawn_src.has_area() or p._pose_drawn < 0:
				continue
			var foot := (p.get_global_transform() * Transform2D(0.0, p._draw_origin)).origin
			draw_set_transform(foot.round(), 0.0, Vector2(1.0, -1.0))
			draw_texture_rect_region(p.drawn_atlas, p.drawn_dst, p.drawn_src, Color.WHITE, false, false)
			var info := p.silhouette_src()
			var row := (p._pose_drawn >> 2 & 31) * 4 + (p._pose_drawn & 3)
			PeopleArt.draw_cloth(self, info, row, (p._pose_drawn >> 7) % maxi(int(info[4][row]), 1), p.drawn_dst)
		draw_set_transform(Vector2.ZERO)
