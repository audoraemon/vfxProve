class_name AshBed
extends Node2D
## The ash that settles on the street under Pale Reign (ash_bed.gdshader; ground units, on ctx.ground). It asks its reign only how long it has held and
## how grey the district is now, and goes with it. Looks only.

const SHADER := preload("res://shaders/ash_bed.gdshader")
## How long it takes to lie as thick as it will (seconds).
const SETTLE := 7.0

var reign: PaleReignFx
var mat := ShaderMaterial.new()
var half := 8.0


static func lay(fx: PaleReignFx, r: float) -> AshBed:
	if fx.ctx.ground == null:
		return null
	var n := AshBed.new()
	n.reign = fx
	n.half = r * 1.06
	n.position = fx.origin
	n.mat.set_shader_parameter(&"reach", n.half)
	n.mat.set_shader_parameter(&"r", r)
	n.mat.set_shader_parameter(&"seed", fposmod(fx.origin.x * 3.7 + fx.origin.y * 1.9, 61.0))
	VeilCastLooks.tell_ground(n.mat, n.position)
	n._show()
	fx.track(n, fx.ctx.ground)
	return n


func _init() -> void:
	z_index = 1
	mat.shader = SHADER
	material = mat


func _process(_delta: float) -> void:
	_show()


func _show() -> void:
	if not is_instance_valid(reign):
		visible = false
		return
	var k := minf(reign.shown(), lerpf(0.25, 1.0, clampf(reign.t / SETTLE, 0.0, 1.0)))
	visible = k > 0.02
	mat.set_shader_parameter(&"fallen", k)


func _draw() -> void:
	draw_texture_rect(EvernightSky.white(), Rect2(-half, -half, half * 2.0, half * 2.0), false)
