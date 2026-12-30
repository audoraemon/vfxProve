class_name WarFall
extends Node2D
## The river's falls over the high land's rock faces (WarHighLand.falls()): one node, one shader, a quad a fall. Drawing only: a headless run has none.

## How far a quad reaches past the fall for its mist and its pool (px): to each side, over its lip, under its foot.
const SIDE := 16.0
const OVER := 6.0
const UNDER := 26.0


func setup(f: WarField, floor_node: WarFieldFloor) -> WarFall:
	name = "Falls"
	field = f
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/game/war/war_fall.gdshader")
	m.set_shader_parameter("ground", floor_node.texture())
	m.set_shader_parameter("size", floor_node.texture().get_size())
	m.set_shader_parameter("origin", floor_node.texture_origin())
	m.set_shader_parameter("night", 1.0 if TownLook.active == Town.Look.NIGHT else 0.0)
	material = m
	return self


var field: WarField


func _draw() -> void:
	var falls := WarHighLand.falls()
	falls.reverse()  # the highest is the furthest
	for i in falls.size():
		var d := falls[i]
		var b := WarLand.banks(field, d.y)
		var a := Iso.ground_to_screen(Vector2(b.x, d.y))
		var c := Iso.ground_to_screen(Vector2(b.y, d.y))
		var mid := ((a + c) * 0.5).round() - Vector2(0.0, d.foot)
		var half := (c.x - a.x) * 0.5
		var tall: float = d.top - d.foot
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		# The face runs half a pixel down for each to the right.
		for q: Vector2 in [Vector2(-half - SIDE, tall + OVER), Vector2(half + SIDE, tall + OVER), Vector2(half + SIDE, -UNDER), Vector2(-half - SIDE, -UNDER)]:
			pts.append(mid + Vector2(q.x, q.x * 0.5 - q.y))
			uvs.append(q)
		var own := Color(tall / 256.0, half / 256.0, float(i) / 256.0)
		draw_polygon(pts, PackedColorArray([own, own, own, own]), uvs)
