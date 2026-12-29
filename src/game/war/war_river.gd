class_name WarRiver
extends Node2D
## The War Field's river: one sheet of living water over the bed the ground's bake painted (war_land.gdshader), WarLand.SINK px below the meadow. One
## quad, one draw call; the shader draws water only where the bake left it open. Drawing only: a headless run draws nothing.

var field: WarField
var _quad := PackedVector2Array()


func setup(f: WarField, floor_node: WarFieldFloor) -> WarRiver:
	field = f
	name = "River"
	var a := WarFieldFloor.area()
	var low := Vector2(0.0, WarLand.SINK)
	var x0 := WarField.STREAM_X
	var x1 := WarField.STREAM_X + WarField.STREAM_W
	_quad = PackedVector2Array([Iso.ground_to_screen(Vector2(x0, a.position.y)), Iso.ground_to_screen(Vector2(x1, a.position.y)),
		Iso.ground_to_screen(Vector2(x1, a.end.y)) + low, Iso.ground_to_screen(Vector2(x0, a.end.y)) + low])
	if DisplayServer.get_name() == "headless" or floor_node.texture() == null:
		return self
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/game/war/war_river.gdshader")
	m.set_shader_parameter("ground", floor_node.texture())
	m.set_shader_parameter("size", floor_node.texture().get_size())
	m.set_shader_parameter("origin", floor_node.texture_origin())
	m.set_shader_parameter("banks", WarLand.bank_texture(f))
	m.set_shader_parameter("bank_line", Vector2(WarLand.BANK_FROM, WarLand.BANK_STEP))
	m.set_shader_parameter("stream_x", WarField.STREAM_X)
	m.set_shader_parameter("sink", WarLand.SINK)
	m.set_shader_parameter("ford_y", f.ford_y())
	m.set_shader_parameter("night", 1.0 if TownLook.active == Town.Look.NIGHT else 0.0)
	material = m
	return self


func _draw() -> void:
	if material != null:
		draw_colored_polygon(_quad, Color.WHITE)
