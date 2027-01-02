class_name LowAir
extends Node2D
## Air that lies low on the stones (low_air.gdshader; ground units, on ctx.ground). FOUL is Pestilence's: it wells up at the aim, crawls to each one the
## cast makes sick, lies round his feet and thins, and flies find the sick (Flies). COLD is the breath of the grave round Death's own dead (breath()).
## Looks only: the people are handed in, no number from the god's rng. It outlives its cast (SolarisPit.GROUP: a restart frees it) and frees itself.

const SHADER := preload("res://shaders/low_air.gdshader")
## The shader's own room for the sick.
const MOST := 7
## Foul air has reached them by now (the cast infects at 0.4 s), lies until LIE and is gone at LIFE (seconds).
const CRAWL := 0.45
const LIE := 2.2
const LIFE := 7.5
## The grave's cold: the pale grey of breath on a cold morning, by day lighter than the stones it lies on.
const COLD := [Vector3(0.430, 0.465, 0.470), Vector3(0.660, 0.695, 0.690), Vector3(0.900, 0.925, 0.910)]

var mat := ShaderMaterial.new()
var half := 2.0
## How long it takes to come up, when it begins to thin, when it is gone.
var comes := 0.18
var lie := LIE
var life := LIFE
var _clock := 0.0


## Lays it at `at` for the people `sick`, and sends the flies after them.
static func lay(fx: FxTimeline, at: Vector2, sick: Array[Person]) -> LowAir:
	if fx.ctx.ground == null:
		return null
	var n := LowAir.new()
	var off := PackedVector2Array()
	for p in sick:
		if off.size() < MOST:
			off.append(p.ground_pos - at)
			n.half = maxf(n.half, (p.ground_pos - at).length() + 1.3)
	var many := off.size()
	off.resize(MOST)
	n.position = at
	n.mat.set_shader_parameter(&"reach", n.half)
	n.mat.set_shader_parameter(&"sick", off)
	n.mat.set_shader_parameter(&"many", many)
	n.mat.set_shader_parameter(&"seed", fposmod(at.x * 3.7 + at.y * 1.9, 61.0))
	n._show()
	fx.ctx.ground.add_child(n)
	if many > 0 and fx.ctx.overhead_back != null:
		var f := Flies.new()
		for p in sick:
			f.ids.append(p.get_instance_id())
		fx.ctx.overhead_back.add_child(f)
	return n


## The grave's cold round `at`, `r` ground units wide: it gathers over `comes_in` seconds, lies `lies` seconds and thins as long again. None on water.
static func breath(fx: FxTimeline, at: Vector2, r := 0.8, comes_in := 0.6, lies := 1.0, thick := 0.7) -> LowAir:
	if fx.ctx.ground == null or DecreeParts.wet(at):
		return null
	var n := LowAir.new()
	n.half = r * 2.2
	n.comes = comes_in
	n.lie = comes_in + lies
	n.life = n.lie + maxf(lies, 0.8)
	n.position = at
	n.mat.set_shader_parameter(&"reach", n.half)
	n.mat.set_shader_parameter(&"well", r)
	n.mat.set_shader_parameter(&"thick", thick)
	n.mat.set_shader_parameter(&"seed", fposmod(at.x * 3.7 + at.y * 1.9, 61.0))
	for i in 3:
		n.mat.set_shader_parameter([&"low", &"mid", &"high"][i], COLD[i])
	n._show()
	fx.ctx.ground.add_child(n)
	return n


func _init() -> void:
	z_index = 2
	mat.shader = SHADER
	material = mat
	add_to_group(SolarisPit.GROUP)


func _process(delta: float) -> void:
	_clock += delta
	if _clock >= life:
		queue_free()
		return
	_show()


func _show() -> void:
	var k := clampf(_clock / CRAWL, 0.0, 1.0)
	mat.set_shader_parameter(&"crawl", k * (2.0 - k))
	mat.set_shader_parameter(&"left", clampf(_clock / comes, 0.0, 1.0) * (1.0 - smoothstep(lie, life, _clock)))


func _draw() -> void:
	draw_texture_rect(EvernightSky.white(), Rect2(-half, -half, half * 2.0, half * 2.0), false)


## A few flies round the head of each one it made sick, while he is sick (screen space, one node for the cast, each followed by instance id).
class Flies extends Node2D:
	const EACH := 4
	## They find him one after another from here on, and lose him by LIFE.
	const FROM := 0.7
	const LIFE := 16.0
	var ids: Array[int] = []
	var clock := 0.0

	func _init() -> void:
		add_to_group(SolarisPit.GROUP)

	func _process(delta: float) -> void:
		clock += delta
		if clock >= LIFE:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		for i in ids.size():
			var p := instance_from_id(ids[i]) as Person
			if p == null or not p.is_alive() or p.inside or p.sick_left <= 0.0:
				continue
			var head := p.foot_px() + Vector2(0, -VeilCastLooks.head_of(p) * 0.8)
			for j in EACH:
				var own := float(i * EACH + j) * 2.399
				var t := clock - FROM - 0.35 * float(j)
				if t <= 0.0:
					continue
				var far := 1.0 + 5.0 * maxf(1.0 - t / 0.8, 0.0) + 6.0 * smoothstep(LIFE - 2.0, LIFE, clock)
				var at := head + Vector2(sin(t * (3.1 + 0.37 * float(j)) + own) * 7.0 + sin(t * 9.3 + own * 2.0) * 2.0,
					cos(t * (2.3 + 0.41 * float(j)) + own * 1.7) * 4.0 + sin(t * 7.1 + own) * 1.5) * far
				at = at.round()
				# A dark body, and at every other beat a wing that catches the light.
				draw_rect(Rect2(at, Vector2.ONE), Color(0.07, 0.07, 0.06, 0.95))
				if fposmod(t * 11.0 + own, 1.0) < 0.45:
					draw_rect(Rect2(at + Vector2(0, -1), Vector2.ONE), Color(0.62, 0.63, 0.58, 0.55))
