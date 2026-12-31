class_name TownGrade
extends CanvasLayer
## The DAY and NIGHT colour grade (Town.Look): one full-screen pass over the finished world and under the Battlefield's
## glow, post and flash layers and the HUD, so spell glows and flashes stay bright whatever the look. It grades the
## colour, then multiplies in the light map (TownPools' buffer): lit = graded + base * light (town_grade.gdshader).

## The canvas layer of the grade; Battlefield's glow sits above.
const LAYER := 1

var look := 0
var rect: ColorRect
var mat: ShaderMaterial
## The town's lights, for the powers' among them (glare_lights()); null: none.
var lights: LightField
## A power's light counts from this intensity up, fully from FULL; its reach against its glow's on the ground.
const GLARE_FAINT := 0.08
const GLARE_FULL := 0.35
const GLARE_REACH := 1.25
const GLARES := 6
var _glares := -1


## The shader's colour transform in GDScript (the same formula, for the tests): `c` ungraded, `g` the TownLook.grade()
## dictionary. `around`: the luminance round the pixel (the shader's screen mip, for DAY's tone split); by default its own,
## so the split does nothing. `near`: how far a power's own light falls there (glare_near()). Returns the graded colour.
static func grade_pixel(c: Color, g: Dictionary, around := -1.0, near := 0.0) -> Color:
	var lum := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
	var t := smoothstep(float(g.split) - float(g.spread), float(g.split) + float(g.spread), lum)
	var gain: Vector3 = g.gain
	var warm: Vector3 = g.warm
	var cool: Vector3 = g.cool
	var lift: Vector3 = g.lift
	var out := Vector3(c.r, c.g, c.b) * gain * cool.lerp(warm, t) + lift
	var amt := float(g.get("local_amt", 0.0))
	if amt > 0.0:
		var d := lum - (lum if around < 0.0 else around)
		var k := clampf(signf(d) * maxf(absf(d) - float(g.get("local_dead", 0.0)), 0.0) * amt, -0.35, 0.35)
		var tint: Vector3 = g.get("local_warm", Vector3.ONE) if k > 0.0 else g.get("local_cool", Vector3.ONE)
		out = (out * (1.0 + k) * Vector3.ONE.lerp(tint, minf(absf(k) * 4.0, 1.0))).max(Vector3.ZERO)
	var l0 := out.x * 0.299 + out.y * 0.587 + out.z * 0.114
	out = Vector3(l0, l0, l0).lerp(out, float(g.get("saturation", 1.0)))
	var pv := float(g.get("pivot", 0.45))
	out = (out - Vector3(pv, pv, pv)) * float(g.get("contrast", 1.0)) + Vector3(pv, pv, pv)
	var top := out.x * 0.299 + out.y * 0.587 + out.z * 0.114
	out *= 1.0 - float(g.get("shoulder", 0.0)) * smoothstep(float(g.get("knee", 0.45)), 1.0, top)
	var glum := out.x * 0.299 + out.y * 0.587 + out.z * 0.114
	var blueness := smoothstep(0.08, 0.22, c.b - maxf(c.r, c.g))
	var dark := 1.0 - smoothstep(0.55, 0.95, lum)
	out = out.lerp(Vector3(glum, glum, glum) * Vector3(0.92, 1.0, 1.1), float(g.get("calm", 0.0)) * blueness * dark)
	var ember := smoothstep(0.6, 0.9, c.r) * smoothstep(0.2, 0.45, c.r - c.b) * float(g.keep_lit)
	var glare := smoothstep(0.975, 0.995, c.r) * smoothstep(0.90, 0.96, c.g)  # white-hot light, and bright fire among light
	var fire := smoothstep(0.94, 0.99, c.r) * smoothstep(0.20, 0.45, c.r - c.b) * smoothstep(0.62, 0.78, around if amt > 0.0 else 0.0)
	ember = maxf(ember, maxf(glare, fire) * float(g.get("keep_glare", 0.0)) * near)
	var flame := smoothstep(0.50, 0.85, c.r) * smoothstep(0.38, 0.58, c.r - c.b)  # TownMood: a power's fire under an alarmed day sky
	ember = maxf(ember, flame * float(g.get("keep_fire", 0.0)) * near)
	var src := Vector3(c.r, c.g, c.b)
	var res := out.lerp(src, ember)
	return Color(clampf(res.x, 0.0, 1.0), clampf(res.y, 0.0, 1.0), clampf(res.z, 0.0, 1.0), 1.0)


func setup(look_value, light: Texture2D = null) -> TownGrade:
	name = "Grade"
	layer = LAYER
	look = look_value
	rect = ColorRect.new()
	rect.name = "GradeRect"
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mat = ShaderMaterial.new()
	mat.shader = preload("res://src/game/town/town_grade.gdshader")
	mat.set_shader_parameter("night_sky", 1.0 if look_value == Town.Look.NIGHT else 0.0)
	var g := TownLook.grade(look_value)
	for k: String in g:
		mat.set_shader_parameter(k, g[k])
	var atm := TownLook.atmosphere(look_value)
	for k: String in atm:
		mat.set_shader_parameter(k, atm[k])
	if light != null:
		mat.set_shader_parameter("light_tex", light)
		mat.set_shader_parameter("light_gain", TownLook.light_gain(look_value))
		mat.set_shader_parameter("light_warm", TownLook.light_warm(look_value))
		var mix := TownLook.light_mix(look_value)
		for k: String in mix:
			mat.set_shader_parameter(k, mix[k])
	# A pocket's own grade over its look's (the Cube's moonlit marble).
	var own := City.current().look_grade()
	for k: String in own:
		mat.set_shader_parameter(k, own[k])
	rect.material = mat
	add_child(rect)
	return self


## The powers' lights burning in `field` (never the torches, the lamps or the fires that stay), the strongest first:
## [world px x, y, reach px, strength 0-1].
static func glare_lights(field: LightField) -> PackedVector4Array:
	var out: Array[Vector4] = []
	for l in field._dynamic:
		var s := smoothstep(GLARE_FAINT, GLARE_FULL, float(l.intensity))
		if s > 0.0:
			var at := Iso.ground_to_screen(l.pos)
			out.append(Vector4(at.x, at.y, maxf(Iso.radius_to_screen(float(l.radius)).x * GLARE_REACH, 1.0), s))
	if out.size() > GLARES:
		out.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.w * a.z > b.w * b.z)
		out.resize(GLARES)
	return PackedVector4Array(out)


## How far the lights `list` (glare_lights()) fall at world pixel `wp`, 0-1: round each on the ground and all the way up over it, where its
## beam stands. The shader's glare_near().
static func glare_near(wp: Vector2, list: PackedVector4Array) -> float:
	var near := 0.0
	for l in list:
		var d := (wp - Vector2(l.x, l.y)) / l.z
		near = maxf(near, (1.0 - smoothstep(0.7, 1.0, Vector2(d.x, maxf(d.y, 0.0) * 2.0).length())) * l.w)
	return near


func _enter_tree() -> void:
	if not RenderingServer.frame_pre_draw.is_connected(follow_view):
		RenderingServer.frame_pre_draw.connect(follow_view)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(follow_view):
		RenderingServer.frame_pre_draw.disconnect(follow_view)


## The light map's dither is locked to the world: hand the shader the view (its size, origin and zoom) just before each
## frame is drawn.
func follow_view() -> void:
	if not is_inside_tree() or mat == null:
		return
	var vp := get_viewport()
	var ct := vp.canvas_transform
	mat.set_shader_parameter("view_size", vp.get_visible_rect().size)
	mat.set_shader_parameter("view_origin", ct.origin)
	mat.set_shader_parameter("view_zoom", ct.get_scale().x)
	if not is_instance_valid(lights) or (lights._dynamic.is_empty() and _glares == 0):
		return
	var at := glare_lights(lights)
	if at.size() != _glares:
		_glares = at.size()
		mat.set_shader_parameter("glare_count", _glares)
	if _glares > 0:
		at.resize(GLARES)
		mat.set_shader_parameter("glare_at", at)


## The shader's light step (town_grade.gdshader light_at) in GDScript, for the tests: the light `m` (0..1) at a world
## cell, cut into `steps` levels through the 4x4 Bayer dither.
static func light_step(m: float, cell: Vector2i, steps: float) -> float:
	const B := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
	var b := (float(B[posmod(cell.y, 4) * 4 + posmod(cell.x, 4)]) + 0.5) / 16.0
	return floorf(m * steps + b) / steps


## The shader's lift cap (town_grade.gdshader lift_cap) in GDScript, for the tests: what a beam or the sun glow lifts the dry
## colour `dry` to (`lifted`) is eased so no channel passes `cap`; a channel already past it is left as it was.
static func lift_capped(dry: Color, lifted: Color, cap: float) -> Color:
	var out := Color(0, 0, 0, 1)
	for i in 3:
		var room := maxf(cap - dry[i], 1.0e-4)
		out[i] = dry[i] + room * (1.0 - exp(-maxf(lifted[i] - dry[i], 0.0) / room))
	return out
