class_name DarkLap
extends Node2D
## The Dark at the foot of a house: it has reached the walls and climbs them a little way, torn and slowly stirring (dark_lap.gdshader). It
## stands in the y-sorted world just before the house, so whoever walks before the house is before it too. Looks only: it reads the house's
## footprint once and never touches the house.

const SHADER := preload("res://shaders/dark_lap.gdshader")
## How far up a wall it can get (px), and how many houses a cast dresses.
const HIGH := 26.0
const MOST := 30
## What has walls to climb.
const WALLED := [Structure.Kind.HOUSE, Structure.Kind.TEMPLE, Structure.Kind.BARRACKS, Structure.Kind.KEEP, Structure.Kind.TOWER,
	Structure.Kind.BLOCK, Structure.Kind.SHRINE]

var house: Structure
var mat := ShaderMaterial.new()
var _box := Rect2()
## How near the house's nearest corner and how far its farthest is from the circle's middle (ground units), and what the material was told last.
var _near := 0.0
var _far := 0.0
var _told_r := -1.0
var _told_amount := -1.0


## One for each house whose walls stand within `r` of `at`, kept until `fx` ends.
static func round_houses(fx: FxTimeline, at: Vector2, r: float, seed_value: int) -> Array[DarkLap]:
	var out: Array[DarkLap] = []
	if fx.ctx.world == null or fx.ctx.env == null:
		return out
	for s: Structure in fx.ctx.env.near(at, r):
		if out.size() >= MOST or not is_instance_valid(s) or s.destroyed or s.taken or not s.kind in WALLED:
			continue
		var lap := DarkLap.new()
		lap._dress(s, at, float((seed_value + out.size() * 31) % 83))
		fx.track(lap, fx.ctx.world)
		out.append(lap)
	return out


func _dress(s: Structure, at: Vector2, seed_value: float) -> void:
	house = s
	visible = false
	mat.shader = SHADER
	material = mat
	var f := s.footprint
	position = Iso.ground_to_screen(f.end) + Vector2(0, 1)
	var left := Iso.ground_to_screen(Vector2(f.position.x, f.end.y)) - position
	var right := Iso.ground_to_screen(Vector2(f.end.x, f.position.y)) - position
	_box = Rect2(left.x - 3.0, minf(left.y, right.y) - HIGH, right.x - left.x + 6.0, -minf(left.y, right.y) + HIGH + 6.0)
	_near = at.distance_to(at.clamp(f.position, f.end))
	for c: Vector2 in [f.position, f.end, Vector2(f.position.x, f.end.y), Vector2(f.end.x, f.position.y)]:
		_far = maxf(_far, c.distance_to(at))
	mat.set_shader_parameter(&"origin", position)
	mat.set_shader_parameter(&"foot", f.end - at)
	mat.set_shader_parameter(&"span", f.size)
	mat.set_shader_parameter(&"high", HIGH)
	mat.set_shader_parameter(&"seed", seed_value)


## The dark is `r` ground units wide now and shows by `amount`.
func reach(r: float, amount: float) -> void:
	visible = amount > 0.0 and r + 0.3 > _near and is_instance_valid(house) and not house.destroyed and not house.taken
	if not visible:
		return
	# Once the circle is well past the house its walls are climbed as high as they will be: nothing more to tell.
	var upto := minf(r, _far + 2.0)
	if upto != _told_r:
		_told_r = upto
		mat.set_shader_parameter(&"r", upto)
	if amount != _told_amount:
		_told_amount = amount
		mat.set_shader_parameter(&"amount", amount)


func _draw() -> void:
	draw_texture_rect(EvernightSky.white(), _box, false)
