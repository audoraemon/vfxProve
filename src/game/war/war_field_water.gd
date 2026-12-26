class_name WarFieldWater
extends Node2D
const BPX161 := preload("res://src/core/bench_prof.gd")
## The stream's moving water (Crusade War 3, CW3-12): one overlay above the baked ground, a quad for each half of the stream in ONE mesh and so
## one draw call, scrolled by war_field_water.gdshader. The ford and the baked water under it stay still. Drawing only: nothing reads it, and a
## headless run draws nothing.

## Pixels a second the water travels along the stream (tune).
const WATER_FLOW := 6.0
## How far the quads stay inside the stream's edge, so the bake's ragged bank shows at the border.
const INSET := 0.1
## The strip each half runs on into the ford, fading to nothing, so the moving water melts into the ford's shallows (no hard edge).
const FEATHER := 1.1

var field: WarField
var _mesh: ArrayMesh
var _quads := 0


func setup(f: WarField) -> WarFieldWater:
	field = f
	name = "Water"
	var verts := PackedVector2Array()
	var idx := PackedInt32Array()
	var cols := PackedColorArray()
	var ps := pieces(f)
	for k in ps.size():
		var r := ps[k]
		_quad(verts, idx, cols, r, 1.0, 1.0)
		# The feather: past the piece's end toward (into) the ford, opaque at the piece, clear at the far end.
		var strip := Rect2(r.position.x, r.end.y, r.size.x, FEATHER) if k == 0 else Rect2(r.position.x, r.position.y - FEATHER, r.size.x, FEATHER)
		_quad(verts, idx, cols, strip, 1.0 if k == 0 else 0.0, 0.0 if k == 0 else 1.0)
		_quads += 1
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = idx
	arrays[Mesh.ARRAY_COLOR] = cols
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if DisplayServer.get_name() != "headless" and WarFieldTerrain.ready():
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://src/game/war/war_field_water.gdshader")
		mat.set_shader_parameter("swatches", WarFieldTerrain.texture())
		mat.set_shader_parameter("water_rect", _rect_vec())
		var fr := WarFieldTerrain.rect(WarFieldTerrain.V_WATER_FLOW)
		mat.set_shader_parameter("flow_rect", Vector4(fr.position.x, fr.position.y, fr.size.x, fr.size.y))
		mat.set_shader_parameter("has_flow", 1.0 if WarFieldTerrain.has_variant(WarFieldTerrain.V_WATER_FLOW) else 0.0)
		mat.set_shader_parameter("flow", WATER_FLOW)
		material = mat
	return self


## One quad of the mesh: `a` is the alpha at the rect's north (low y) edge, `b` at its south edge.
static func _quad(verts: PackedVector2Array, idx: PackedInt32Array, cols: PackedColorArray, r: Rect2, a: float, b: float) -> void:
	var base := verts.size()
	verts.append(Iso.ground_to_screen(r.position))
	verts.append(Iso.ground_to_screen(Vector2(r.end.x, r.position.y)))
	verts.append(Iso.ground_to_screen(r.end))
	verts.append(Iso.ground_to_screen(Vector2(r.position.x, r.end.y)))
	cols.append(Color(1, 1, 1, a))
	cols.append(Color(1, 1, 1, a))
	cols.append(Color(1, 1, 1, b))
	cols.append(Color(1, 1, 1, b))
	idx.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))


static func _rect_vec() -> Vector4:
	var r := WarFieldTerrain.rect(WarFieldTerrain.T_WATER)
	return Vector4(r.position.x, r.position.y, r.size.x, r.size.y)


## The stream's two halves (the ford is the gap), across the whole drawn ground, a little inside the stream's edges.
static func pieces(f: WarField) -> Array[Rect2]:
	var a := WarFieldFloor.area()
	var x0 := WarField.STREAM_X + INSET
	var w := WarField.STREAM_W - INSET * 2.0
	var fr := f.ford().grow(0.1)
	var out: Array[Rect2] = []
	out.append(Rect2(x0, a.position.y, w, fr.position.y - INSET - a.position.y))
	out.append(Rect2(x0, fr.end.y + INSET, w, a.end.y - fr.end.y - INSET))
	return out


## How many quads the one mesh holds (two: no node, no draw for each piece).
func quads() -> int:
	return _quads


func _draw() -> void:
	var t__ := BPX161.begin()
	_draw__raw()
	BPX161.add(&"d:war_field_water", t__)
	BPX161.count(&"nd:war_field_water")


func _draw__raw() -> void:
	if material != null:
		draw_mesh(_mesh, null)
