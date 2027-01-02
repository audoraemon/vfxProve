class_name WarGround
extends RefCounted
## Paints the War Field's rich ground into its one texture, in four passes on the graphics card, a strip a frame (docs/superpowers/plans/
## 2026-12-29-war-terrain-part1.md): which ground lies where (war_ground_map.gdshader, from WarFieldFloor.zone_map()), how grassy it is
## (war_ground_fields.gdshader), the ground itself (the towns' own ground_skin.gdshader), and what only this field has: rises, crops, the river's
## bed (war_land.gdshader). It costs nothing afterwards. Plain grass until it is done.

## The hazy country starts this far past the map's edge.
const HAZE_FROM := 1.0
## ... and takes this much more to be as hazy as it gets: the high land behind the field keeps its colours.
const HAZE_DEEP := 26.0

## How many grounds are being painted now (tools/dev/field_shots.gd waits until none is).
static var painting := 0


## Builds the passes under `vp` (the floor's bake; its first pixel is the screen point `origin`) and paints them; over the finished ground come
## `over`, then the shadows (`shapes` draws them white), then `top`.
static func build(floor_node: WarFieldFloor, vp: SubViewport, origin: Vector2, over: Array[Node2D], shapes: Node2D, top: Array[Node2D]) -> void:
	var f := floor_node.field
	var size := Vector2(vp.size)
	var a := WarFieldFloor.area()
	var area := Vector4(a.position.x, a.position.y, a.size.x, a.size.y)
	var zones := floor_node.zone_map()
	floor_node.zones = zones
	var zone_tex := ImageTexture.create_from_image(zones)
	var ways := WarLand.ways(floor_node.whole_road())
	var way_tex := GroundSkin._way_texture(ways)
	var map_vp := GroundSkin._viewport("WarMap", vp.size)
	var field_vp := GroundSkin._viewport("WarFields", vp.size)
	var skin_vp := GroundSkin._viewport("WarSkin", vp.size)
	field_vp.add_child(map_vp)
	skin_vp.add_child(field_vp)
	var map := _material(preload("res://src/game/war/war_ground_map.gdshader"))
	var fields := _material(preload("res://src/game/war/war_ground_fields.gdshader"))
	var skin := _material(preload("res://src/game/town/ground_skin.gdshader"))
	var land := _material(preload("res://src/game/war/war_land.gdshader"))
	var woods := _woods(zones)
	for m: ShaderMaterial in [map, fields, skin, land]:
		m.set_shader_parameter("size", size)
		m.set_shader_parameter("origin", origin)
		m.set_shader_parameter("ways", way_tex)
		m.set_shader_parameter("way_count", ways.size())
		m.set_shader_parameter("forest_map", woods)
		m.set_shader_parameter("forest_rect", area)
	map.set_shader_parameter("zones", zone_tex)
	map.set_shader_parameter("zones_soft", zone_tex)
	map.set_shader_parameter("area", area)
	for m: ShaderMaterial in [fields, skin, land]:
		m.set_shader_parameter("ids", map_vp.get_texture())
	for m: ShaderMaterial in [skin, land]:
		m.set_shader_parameter("fields", field_vp.get_texture())
	var near := WarField.MAP.grow(HAZE_FROM)
	skin.set_shader_parameter("near_rect", Vector4(near.position.x, near.position.y, a.end.x, near.end.y))  # (the town is near)
	for m: ShaderMaterial in [skin, land]:
		m.set_shader_parameter("far_deep", HAZE_DEEP)
		m.set_shader_parameter("haze_most", TownFloor.HAZE_MAX)
		m.set_shader_parameter("haze", GroundSkin._rgb(TownFloor.HAZE))
	skin.set_shader_parameter("streets", true)
	skin.set_shader_parameter("cobble_gap", GroundSkin._rgb(GroundSkin.COBBLE_GAP_GREY))
	skin.set_shader_parameter("flag_gap", GroundSkin._rgb(GroundSkin.FLAG_GAP_PALE))
	for e: Array in [["grass_pal", TownFloor.GRASS], ["woods_pal", TownFloor.FOREST], ["block_pal", TownFloor.BLOCK], ["earth_pal", TownFloor.EARTH],
			["road_pal", TownFloor.DIRT], ["sand_pal", TownFloor.SAND], ["cobble_pal", GroundSkin.COBBLE_GREY], ["flag_pal", GroundSkin.FLAG_PALE],
			["pebble_pal", TownFloor.PEBBLE], ["flower_pal", TownFloor.FLOWERS.map(WarNight.unlit)]]:
		skin.set_shader_parameter(e[0], _colours(e[1]))
	for e: Array in [["grass_pal", TownFloor.GRASS], ["earth_pal", TownFloor.EARTH], ["road_pal", TownFloor.DIRT], ["pebble_pal", TownFloor.PEBBLE],
			["wheat_pal", WarFieldFloor.WHEAT_DAY], ["plow_pal", WarFieldFloor.PLOW_DAY], ["stubble_pal", WarFieldFloor.STUBBLE_DAY],
			["burnt_pal", WarFieldFloor.BURNT_DAY]]:
		land.set_shader_parameter(e[0], _colours(e[1]))
	land.set_shader_parameter("skin", skin_vp.get_texture())
	land.set_shader_parameter("area", area)
	land.set_shader_parameter("rises", WarLand.rise_texture(f))
	land.set_shader_parameter("rise_cell", WarLand.RISE_CELL)
	land.set_shader_parameter("banks", WarLand.bank_texture(f))
	land.set_shader_parameter("bank_line", Vector2(WarLand.BANK_FROM, WarLand.BANK_STEP))
	land.set_shader_parameter("stream_x", WarField.STREAM_X)
	land.set_shader_parameter("sink", WarLand.SINK)
	land.set_shader_parameter("ford_y", f.ford_y())
	land.set_shader_parameter("steps", WarHighLand.texture())
	land.set_shader_parameter("step_line", Vector2(WarHighLand.X_FROM, WarHighLand.X_STEP))
	land.set_shader_parameter("high_from", WarField.MAP.position.y)
	land.set_shader_parameter("most_high", WarHighLand.MOST)
	land.set_shader_parameter("bed_deep", WarHighLand.BED)
	land.set_shader_parameter("rock", preload("res://assets/pixellab/warfield/ridge.png"))
	land.set_shader_parameter("night", TownLook.active == Town.Look.NIGHT)
	var rows: Array[Vector4] = []
	for d: Dictionary in WarFarm.FIELDS:
		var r: Rect2 = d.rect
		if d.along == "y" and rows.size() < 4:
			rows.append(Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
	rows.resize(4)
	land.set_shader_parameter("rows_y", rows)
	var grass := ColorRect.new()
	grass.size = size
	grass.color = TownFloor.GRASS[1]
	vp.add_child(grass)
	vp.add_child(skin_vp)
	# The shadows are drawn into a picture that is needed no more by then: a CanvasGroup here would keep a second picture of the whole ground for good.
	var shade := ColorRect.new()
	shade.size = size
	shade.material = _material(preload("res://src/game/war/war_shade_lay.gdshader"))
	(shade.material as ShaderMaterial).set_shader_parameter("shapes", field_vp.get_texture())
	(shade.material as ShaderMaterial).set_shader_parameter("colour", TownLook.tree_shadow_colour(TownLook.active))
	var last: Array[CanvasItem] = []
	last.append_array(over)
	last.append(shade)
	last.append_array(top)
	_paint(vp, [[map_vp, map], [field_vp, fields], [skin_vp, skin], [vp, land]], grass, skin_vp, field_vp, shapes, last)


static func _paint(vp: SubViewport, passes: Array, grass: ColorRect, done_with: SubViewport, spare: SubViewport, shapes: Node2D, last: Array[CanvasItem]) -> void:
	painting += 1
	for p: Array in passes:
		(p[0] as SubViewport).render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	for p: Array in passes:
		var target: SubViewport = p[0]
		for r in GroundSkin.strips(Vector2(vp.size)):
			var piece := ColorRect.new()
			piece.position = r.position
			piece.size = r.size
			piece.material = p[1]
			target.add_child(piece)
			target.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			if _gone(vp, [shapes] + last):
				return
			piece.visible = false
			grass.visible = false  # it stays in the texture; drawn again it would cover the strips
	var black := ColorRect.new()
	black.size = Vector2(vp.size)
	black.color = Color.BLACK
	spare.add_child(black)
	spare.add_child(shapes)
	spare.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if _gone(vp, last):
		return
	for n in last:
		vp.add_child(n)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if _gone(vp, []):
		return
	for n in last:
		n.hide()
	done_with.queue_free()  # the other passes' textures are each as large as the floor's
	painting -= 1
	var floor_node := vp.get_parent() as WarFieldFloor
	if floor_node != null and floor_node.falls != null:
		floor_node.falls.show()


## Whether the field is gone, or its floor is baked again: then `orphans` that hang nowhere yet are freed and the painting is over.
static func _gone(vp: SubViewport, orphans: Array) -> bool:
	if is_instance_valid(vp) and vp.is_inside_tree():
		return false
	painting -= 1
	for n: Variant in orphans:
		if is_instance_valid(n) and n.get_parent() == null:
			n.free()
	return true


static func _material(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	return m


static func _colours(pal: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for c: Color in pal:
		out.append(GroundSkin._rgb(c))
	return out


## Where trees stand (255), a texel for every two of the zone map's each way.
static func _woods(zones: Image) -> ImageTexture:
	var src := zones.get_data()
	var w := zones.get_width()
	var n := Vector2i(w / 2, zones.get_height() / 2)
	var data := PackedByteArray()
	data.resize(n.x * n.y)
	for j in n.y:
		for i in n.x:
			if src[(j * 2 * w + i * 2) * 3] == WarFieldTerrain.T_FOREST:
				data[j * n.x + i] = 255
	return ImageTexture.create_from_image(Image.create_from_data(n.x, n.y, false, Image.FORMAT_R8, data))
