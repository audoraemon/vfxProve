class_name RotCreep
extends Node2D
## Blight's mould on the building it holds: it comes up the two walls that are seen and stays while the building is blighted
## (rot_creep.gdshader). It stands in the y-sorted world just before the building, as DarkLap does. Looks only: it reads the building's
## footprint once and never touches it. It outlives its cast (SolarisPit.GROUP: a restart frees it) and frees itself when the building is
## healed, destroyed, taken or gone.

const SHADER := preload("res://shaders/rot_creep.gdshader")
const HIGH := 34.0
## How long the mould takes to come up, and how often the building is looked at afterwards (seconds).
const GROW := 2.6
const LOOK := 0.5

var house: Structure
var mat := ShaderMaterial.new()
var _box := Rect2()
var _clock := 0.0
var _next := 0.0


## Dresses `s` in `world` unless it already wears its mould or has no walls to climb. Returns the node, or null.
static func grow_on(world: Node, s: Structure) -> RotCreep:
	if world == null or not is_instance_valid(s) or not s.blighted or not s.kind in DarkLap.WALLED:
		return null
	for n in world.get_tree().get_nodes_in_group(SolarisPit.GROUP) if world.is_inside_tree() else []:
		if n is RotCreep and (n as RotCreep).house == s and not n.is_queued_for_deletion():
			return null
	var c := RotCreep.new()
	c._dress(s)
	world.add_child(c)
	return c


func _dress(s: Structure) -> void:
	house = s
	add_to_group(SolarisPit.GROUP)
	mat.shader = SHADER
	material = mat
	var f := s.footprint
	position = Iso.ground_to_screen(f.end) + Vector2(0, 1)
	var left := Iso.ground_to_screen(Vector2(f.position.x, f.end.y)) - position
	var right := Iso.ground_to_screen(Vector2(f.end.x, f.position.y)) - position
	_box = Rect2(left.x, minf(left.y, right.y) - HIGH, right.x - left.x, -minf(left.y, right.y) + HIGH + 3.0)
	mat.set_shader_parameter(&"origin", position)
	mat.set_shader_parameter(&"span", f.size)
	mat.set_shader_parameter(&"high", HIGH)
	mat.set_shader_parameter(&"grown", 0.0)
	mat.set_shader_parameter(&"seed", fposmod(f.end.x * 3.7 + f.end.y * 1.9, 47.0))


func _process(delta: float) -> void:
	_clock += delta
	if _clock < GROW + 0.1:
		var k := clampf(_clock / GROW, 0.0, 1.0)
		mat.set_shader_parameter(&"grown", k * (2.0 - k))
	elif _clock < _next:
		return
	_next = _clock + LOOK
	if not is_instance_valid(house) or not house.blighted or house.destroyed or house.taken:
		queue_free()


func _draw() -> void:
	draw_texture_rect(EvernightSky.white(), _box, false)
