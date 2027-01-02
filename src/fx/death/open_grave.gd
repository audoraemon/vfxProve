class_name OpenGrave
extends Node2D
## The grave Gravecall's dead come out of: the paving breaks open over the cast's rise, a pit stands open with a cold light in it while they climb
## out, then the earth runs back in, so that nobody walks over a hole for long, and turned soil stays until the haunt is over
## (open_grave.gdshader; ground units, on ctx.ground). Looks only: no number from the god's rng, nothing asks it anything. It outlives its cast
## (SolarisPit.GROUP: a restart frees it) and frees itself.

const SHADER := preload("res://shaders/open_grave.gdshader")
## Half the quad's side (ground units).
const REACH := 1.7
## How long it stands open once it is open, how long the earth takes to run back, how long the soil takes to wear away (seconds).
const STAND := 2.4
const FILL := 1.5
const WEAR := 4.0

var fx_id := 0
var opens := 0.8
var mat := ShaderMaterial.new()
var _clock := 0.0
var _worn := -1.0


## Opens one at `at` for the cast `fx`, over `opens` seconds, `size` of a grown grave. None on water.
static func dig(fx: FxTimeline, at: Vector2, opens_in: float, size := 1.0) -> OpenGrave:
	if fx.ctx.ground == null or DecreeParts.wet(at):
		return null
	var g := OpenGrave.new()
	g.fx_id = fx.get_instance_id()
	g.opens = maxf(opens_in, 0.05)
	g.position = at
	g.mat.set_shader_parameter(&"reach", REACH)
	g.mat.set_shader_parameter(&"pit", Vector2(0.80, 0.42) * size)
	g.mat.set_shader_parameter(&"seed", fposmod(at.x * 3.7 + at.y * 1.9, 61.0))
	VeilCastLooks.tell_ground(g.mat, at)
	g._show()
	fx.ctx.ground.add_child(g)
	return g


func _init() -> void:
	z_index = 1
	mat.shader = SHADER
	material = mat
	add_to_group(SolarisPit.GROUP)


func _process(delta: float) -> void:
	_clock += delta
	# The soil wears away once the cast is over (its dead are gone).
	if _worn < 0.0 and filled() >= 1.0 and instance_from_id(fx_id) == null:
		_worn = 0.0
	elif _worn >= 0.0:
		_worn += delta
		if _worn >= WEAR:
			queue_free()
			return
	_show()


func open_now() -> float:
	var k := clampf(_clock / opens, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


func filled() -> float:
	return clampf((_clock - opens - STAND) / FILL, 0.0, 1.0)


func _show() -> void:
	mat.set_shader_parameter(&"open", open_now())
	mat.set_shader_parameter(&"filled", filled())
	mat.set_shader_parameter(&"cold", open_now() * (1.0 - clampf((_clock - opens - STAND * 0.9) / (FILL * 0.5), 0.0, 1.0)))
	mat.set_shader_parameter(&"gone", clampf(_worn / WEAR, 0.0, 1.0))


func _draw() -> void:
	draw_texture_rect(EvernightSky.white(), Rect2(-REACH, -REACH, REACH * 2.0, REACH * 2.0), false)
