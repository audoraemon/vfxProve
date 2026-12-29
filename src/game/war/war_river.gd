class_name WarRiver
extends Node2D
## The War Field's river: one sheet of living water over the bed the ground's bake painted (war_land.gdshader), WarLand.SINK px below the meadow. One
## quad for the field and one for each step of the high land it comes down (WarHighLand); the shader draws water only where the bake left it open.
## The fighters who wade it are drawn down in it (WarLand.dip()). Drawing only: a headless run has no river.

## How often it looks who is near it (seconds), and how far past its banks (ground units).
const LOOK := 0.1
const NEAR := 0.4
## How far south the river is drawn, and how far past its highest fall it comes from (ground units).
const FAR_END := 31.0
const SOURCE := 9.0

var field: WarField
## The river's stretches: {quad (screen px), sink (px it lies under the field's level)}.
var stretches: Array[Dictionary] = []
var _director: WeakRef
var _wait := 0.0
## The fighters near the water, and those drawn lower than they stand.
var _near: Array = []
var _low: Array = []


func setup(f: WarField, floor_node: WarFieldFloor) -> WarRiver:
	field = f
	name = "River"
	var from := FAR_END
	var sink := WarLand.SINK
	for d: Dictionary in WarHighLand.falls():
		_stretch(d.y, from, sink)
		from = d.y
		sink = -float(d.top)
	_stretch(from - SOURCE, from, sink)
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
	m.set_shader_parameter("ford_y", f.ford_y())
	m.set_shader_parameter("night", 1.0 if TownLook.active == Town.Look.NIGHT else 0.0)
	material = m
	return self


## The river between `y0` and `y1` (ground units), `sink` px under the field's level.
func _stretch(y0: float, y1: float, sink: float) -> void:
	var low := Vector2(0.0, sink)
	var x0 := WarField.STREAM_X
	var x1 := WarField.STREAM_X + WarField.STREAM_W
	stretches.append({"sink": sink, "quad": PackedVector2Array([Iso.ground_to_screen(Vector2(x0, y0)) + low, Iso.ground_to_screen(Vector2(x1, y0)) + low,
		Iso.ground_to_screen(Vector2(x1, y1)) + low, Iso.ground_to_screen(Vector2(x0, y1)) + low])})


func _draw() -> void:
	if material == null:
		return
	for d in stretches:
		var deep := Vector2(d.sink, 0.0)
		draw_polygon(d.quad, PackedColorArray([Color.WHITE]), PackedVector2Array([deep, deep, deep, deep]))


## Draws `d`'s fighters down in the water while they wade.
func watch(d: CrusadeDirector) -> void:
	_director = weakref(d)


func _process(delta: float) -> void:
	var d: CrusadeDirector = _director.get_ref() if _director != null else null
	if d == null or d.phase != CrusadeDirector.Phase.BATTLE:  # (once it is over WarRout draws them)
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = LOOK
		_look(d)
	for p: Variant in _near:
		if is_instance_valid(p):
			_wade(p, WarLand.dip(p.ground_pos))


func _look(d: CrusadeDirector) -> void:
	_near.clear()
	for list: Array in [d.halcyon, d.ours]:
		for sq: WarSquad in list:
			for p: Variant in sq.roster():
				if is_instance_valid(p) and p.ground_pos.x > WarField.STREAM_X - NEAR and p.ground_pos.x < WarField.STREAM_X + WarField.STREAM_W + NEAR:
					_near.append(p)
	for i in range(_low.size() - 1, -1, -1):
		var p: Variant = _low[i]
		if not is_instance_valid(p):
			_low.remove_at(i)
		elif not _near.has(p):  # (carried off by a power)
			_wade(p, 0.0)


func _wade(p: Person, low: float) -> void:
	if p.draw_shift.y == low:
		return
	p.draw_shift.y = low
	p._sync_drawn()
	p.queue_redraw()
	if low == 0.0:
		_low.erase(p)
	elif not _low.has(p):
		_low.append(p)
