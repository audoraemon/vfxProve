extends FxTimeline
## Tornado Tempest: spiral wind rune and suction ring -> a tornado forms from swirling dust -> for about ten seconds
## it homes in on the nearest building inside its ring and circles it, grinding it down, then the next, pulling
## enemies, rocks and planks into its spiral -> it unravels, dropping debris, leaving dust clouds, wind ribbons and a
## scarred trail.

const PULL_RADIUS := 3.2
const CORE_RADIUS := 0.6
const T_FORM := 1.0
const FORM_TIME := 1.2
## How long the tornado lives once it has formed.
const LIFETIME := 10.0
const T_END := T_FORM + LIFETIME
const FUNNEL_HEIGHT := 250.0
## Seconds a captured enemy spirals up the funnel before it is flung out.
const CAPTURE_TIME := 1.1
## Roaming: ground speed, fastest turn (radians/s), the ring round the cast point it locks onto buildings in (the
## aim preview draws it), and how much it snakes from side to side on the way.
const WANDER_SPEED := 1.4
const WANDER_TURN_RATE := 1.4
const WANDER_RADIUS := 7.0
const WANDER_SWAY := 0.5
## Lock-on (playtest, 2026-09-27: "softly lock the nearest structure" instead of wandering at random): how often it
## looks again for the nearest building, how much nearer another must be before it switches (so it does not dither
## between two), how close it circles its target instead of driving on, how much it slows there, and the circle it
## drifts round the cast point once nothing is left in the ring.
const LOCK_REPICK := 0.5
const LOCK_SWITCH := 1.0
const LOCK_CLOSE := 1.2
const LOCK_GRIND_SPEED := 0.45
const IDLE_ORBIT := 1.5
const WARM_LIGHT := Color(1.0, 0.78, 0.45)
## Level 5, Twin Funnels: when it dies it splits in two, each running straight apart (WANDER_SPEED) for TWIN_LIFE seconds, pulling within
## TWIN_PULL at TWIN_STRENGTH, catching within TWIN_CORE, a small funnel at TWIN_GROW.
const TWIN_LIFE := 4.0
const TWIN_PULL := 1.8
const TWIN_CORE := 0.4
const TWIN_STRENGTH := 3.0
const TWIN_GROW := 0.45
const TWIN_DAMAGE_R := 0.6


## Tornado: shader funnel volume (`tornado_funnel.gdshader`) between two debris layers, so rocks and planks
## orbit behind and in front of it. Positioned on the ground point.
class Funnel:
	extends Node2D

	const DEBRIS := [Color("6e5234"), Color("8a6a44"), Color("5d6170"), Color("4b4f5b"), Color("3a3032")]
	const SH_FUNNEL := preload("res://shaders/tornado_funnel.gdshader")
	const BASE_R := 26.0
	const TOP_R := 140.0
	const MARGIN := 40.0
	const DEBRIS_COUNT := 110
	const SWOOSH_COUNT := 9
	const SWOOSH_POINTS := 16

	var grow := 0.0
	var fade := 1.0
	var lean := 0.0
	var spin := 2.0
	var lights: LightField
	var ground_pos := Vector2.ZERO
	var rng: RandomNumberGenerator
	var _time := 0.0
	var _debris: Array = []
	## Wind swooshes orbiting outside the funnel: {k, rad, a, len, w, speed}.
	var _swooshes: Array = []
	var _body: QuadFx
	var _back: DebrisLayer
	var _front: DebrisLayer

	func setup() -> void:
		for i in DEBRIS_COUNT:
			_debris.append(_new_chunk(rng.randf()))
		for i in SWOOSH_COUNT:
			_swooshes.append({"k": lerpf(0.12, 0.92, (i + rng.randf()) / SWOOSH_COUNT), "rad": rng.randf_range(1.2, 1.65),
				"a": rng.randf() * TAU, "len": rng.randf_range(1.3, 2.4), "w": rng.randf_range(2.0, 4.0),
				"speed": rng.randf_range(2.2, 3.4)})
		_back = DebrisLayer.new()
		_back.funnel = self
		add_child(_back)
		var w := (TOP_R * 1.35 + 60.0) * 2.0
		var h := FUNNEL_HEIGHT + TOP_R * 0.5 + MARGIN + 20.0
		_body = QuadFx.new().setup(SH_FUNNEL, Vector2(w, h), Vector2(0.5, (h - MARGIN) / h))
		_body.set_param("size", Vector2(w, h))
		_body.set_param("base_margin", MARGIN)
		_body.set_param("height_px", FUNNEL_HEIGHT)
		_body.set_param("base_r", BASE_R)
		_body.set_param("top_r", TOP_R)
		add_child(_body)
		_front = DebrisLayer.new()
		_front.funnel = self
		_front.front = true
		add_child(_front)

	func _new_chunk(h: float) -> Dictionary:
		return {"a": rng.randf() * TAU, "h": h, "speed": rng.randf_range(0.08, 0.2), "size": rng.randf_range(6.0, 15.0),
			"kind": rng.randi() % 5, "rot": rng.randf() * TAU, "plank": rng.randf() < 0.25, "orbit": rng.randf_range(0.8, 1.35)}

	func _process(delta: float) -> void:
		_time += delta
		for c in _debris:
			c.a += delta * spin * lerpf(4.5, 1.4, c.h)
			c.h += delta * c.speed * grow
			c.rot += delta * 6.0
			if c.h > 1.0:
				c.merge(_new_chunk(0.0), true)
		for sw in _swooshes:
			sw.a += delta * spin * sw.speed
		var amb := maxf(lights.ambient, 0.55) if lights else 1.0
		_body.modulate = Color(amb, amb, amb)
		_body.set_param("grow", grow)
		_body.set_param("fade", fade)
		_body.set_param("lean", lean)
		_body.set_param("spin", spin)
		_back.queue_redraw()
		_front.queue_redraw()

	## Funnel radius in px at height fraction k (matches the shader).
	func radius(k: float) -> float:
		return lerpf(BASE_R, TOP_R, pow(clampf(k, 0.0, 1.2), 1.35)) * lerpf(0.35, 1.0, grow)

	func center(k: float) -> Vector2:
		return Vector2(sin(_body.age * 1.3 + k * 2.4) * 8.0 * k + lean * k * k, -k * FUNNEL_HEIGHT * grow)

	func draw_debris(layer: Node2D, front: bool) -> void:
		if grow <= 0.01 or fade <= 0.0:
			return
		var amb := maxf(lights.ambient, 0.55) if lights else 1.0
		_draw_swooshes(layer, front, amb)
		for c in _debris:
			if (sin(c.a) > 0.0) != front:
				continue
			var k: float = c.h
			var r: float = radius(k) * c.orbit
			var p := center(k) + Vector2(cos(c.a) * r, sin(c.a) * r * 0.32)
			var col: Color = DEBRIS[c.kind] * amb * (1.0 if front else 0.7)
			col.a = fade * clampf(k * 6.0, 0.0, 1.0) * clampf((1.0 - k) * 6.0, 0.0, 1.0)
			var s: float = c.size
			if PuffArt.on():
				# The same cut stones and beams that fly off a broken house (PuffArt), turning as the wind rolls them.
				PuffArt.draw_piece(layer, PuffArt.Piece.BEAM if c.plank else PuffArt.Piece.STONE, p.round(), s * (0.95 if c.plank else 0.62), float(c.rot) * 2.0 / PI, col)
			elif c.plank:
				var d := Vector2(cos(c.rot), sin(c.rot)) * s * 1.6
				var n := d.orthogonal().normalized()
				for w in 4:
					var shade := Color(0.1, 0.08, 0.08, col.a) if w == 3 else (col.lightened(0.2) if w == 0 else col)
					layer.draw_line((p - d + n * (w - 1.5)).round(), (p + d + n * (w - 1.5)).round(), shade, -1.0)
			else:
				var q := PackedVector2Array()
				for i in 5:
					var a: float = c.rot + TAU * i / 5.0
					q.append(p + Vector2(cos(a), sin(a)) * s * (0.5 + 0.15 * sin(i * 2.3 + c.kind)))
				layer.draw_colored_polygon(q, Color(0.1, 0.08, 0.08, col.a))
				var inner := PackedVector2Array()
				for v in q:
					inner.append(p + (v - p) * 0.75 + Vector2(-0.5, -0.5))
				layer.draw_colored_polygon(inner, col)

	## Long tapered wind streaks sweeping around the outside of the funnel, split into their front and back halves.
	func _draw_swooshes(layer: Node2D, front: bool, amb: float) -> void:
		for sw in _swooshes:
			var k: float = sw.k
			var rad: float = radius(k) * sw.rad
			var c := center(k)
			var pts: Array[Vector2] = []
			var angs: Array[float] = []
			for i in SWOOSH_POINTS:
				var f := float(i) / (SWOOSH_POINTS - 1)
				var ang: float = sw.a - sw.len * f
				angs.append(ang)
				# Swooshes climb slightly as they wrap around.
				pts.append(c + Vector2(cos(ang) * rad, sin(ang) * rad * 0.3 - f * 10.0))
			for i in SWOOSH_POINTS - 1:
				var mid_ang := (angs[i] + angs[i + 1]) * 0.5
				if (sin(mid_ang) > 0.0) != front:
					continue
				var f0 := float(i) / (SWOOSH_POINTS - 1)
				var f1 := float(i + 1) / (SWOOSH_POINTS - 1)
				# Thick head at the leading end, tapering to a point at the tail.
				var w0: float = sw.w * pow(1.0 - f0, 0.8) * grow
				var w1: float = sw.w * pow(1.0 - f1, 0.8) * grow
				var dirv := (pts[i + 1] - pts[i]).normalized()
				var n := dirv.orthogonal()
				var shade := 1.0 if front else 0.7
				var outer := Color(0.82 * amb * shade, 0.86 * amb * shade, 0.92 * amb * shade, 0.55 * fade)
				var inner := Color(amb * shade, amb * shade, amb * shade, 0.95 * fade)
				layer.draw_primitive(PackedVector2Array([pts[i] + n * w0, pts[i + 1] + n * w1, pts[i + 1] - n * w1, pts[i] - n * w0]),
					PackedColorArray([outer, outer, outer, outer]), PackedVector2Array())
				layer.draw_primitive(PackedVector2Array([pts[i] + n * w0 * 0.4, pts[i + 1] + n * w1 * 0.4, pts[i + 1] - n * w1 * 0.4,
					pts[i] - n * w0 * 0.4]), PackedColorArray([inner, inner, inner, inner]), PackedVector2Array())

	func release_debris(overhead: Node, back: Node) -> void:
		# Everything in the funnel drops out at once.
		var p := PixelParticles.new()
		p.rng.seed = rng.randi()
		p.shape = PixelParticles.Shape.CHUNK
		p.ramp = PackedColorArray(Set2Parts.WOOD)
		p.gravity = 380.0
		p.bounce = true
		p.drag = 0.7
		p.shadows = true
		p.position = position
		overhead.add_child(p)
		for c in _debris:
			var k: float = c.h
			var r: float = radius(k) * c.orbit
			var off := center(k) + Vector2(cos(c.a) * r, 0)
			p.burst(1, {"offset": Vector2(off.x, 0), "velocity": Vector2(-sin(c.a), cos(c.a) * 0.5) * 110.0,
				"alt": Vector2(k * FUNNEL_HEIGHT, k * FUNNEL_HEIGHT), "alt_speed": Vector2(-20, 40),
				"life": Vector2(1.0, 1.8), "size": Vector2(2.0, 6.0)})


## One of the two funnels the tornado leaves when it dies (level 5): plain data, stepped by the tornado's _twins_step().
class Twin:
	extends RefCounted

	var center := Vector2.ZERO
	var heading := 0.0
	var life := TWIN_LIFE
	## The enemies spiralling up this twin: {e, t, a}, as the parent's.
	var captured: Array[Dictionary] = []
	var funnel: Funnel


class DebrisLayer:
	extends Node2D

	var funnel: Funnel
	var front := false

	func _draw() -> void:
		funnel.draw_debris(self, front)


var _center := Vector2.ZERO
var _sigil: SigilRune
var _funnel: Funnel
var _suction: QuadFx
var _dust: PixelParticles
var _pull_lines: PixelParticles
var _light: QuadFx
## A little warm light in the dust round the funnel's foot (it once shone like a fire).
const BASE_GLOW := 0.22
var _base_glow: QuadFx
var _wind: Node
var _pulling := false
var _flung := 0
## Enemies spiralling up the funnel: {e, t, a}.
var _captured: Array[Dictionary] = []
## Roaming state: heading (ground radians), the building it is locked onto and the buildings in its ring, when it
## next looks again, sway phase, speed, distance walked and path samples.
var _heading := 0.0
var _target: Structure
var _ring: Array[Structure] = []
var _repick_in := 0.0
var _sway_phase := 0.0
var _speed := 0.0
var _walked := 0.0
var _next_scar := 0.0
var _path: Array[Vector2] = []
## This cast's pull radius and life, and when it dissipates: the ability level's (PowerBook.stat()), the consts at level 1.
var lv_pull_radius := PULL_RADIUS
var lv_lifetime := LIFETIME
var lv_t_end := T_END
## The two funnels a level-5 tornado leaves when it dies (empty at every other level, and until then).
var twins: Array[Twin] = []


func _build() -> void:
	lv_pull_radius = float(PowerBook.stat(extra, "tornado", "PULL_RADIUS", PULL_RADIUS))
	lv_lifetime = float(PowerBook.stat(extra, "tornado", "LIFETIME", LIFETIME))
	lv_t_end = T_FORM + lv_lifetime
	duration = lv_t_end + 2.8
	if PowerBook.twist_at(extra, "tornado"):
		duration = lv_t_end + maxf(2.8, TWIN_LIFE + 0.6)
	_center = origin
	_heading = ctx.rng.randf() * TAU
	_sway_phase = ctx.rng.randf() * TAU
	_sigil = Set2Parts.sigil(self, origin, 2.4, Color("dfeaf5"), "spiral")
	_suction = FxParts.rings(self, origin, lv_pull_radius, Color("cfdcea"), 3, 26.0)
	_suction.z_index = 8
	_suction.set_param("crosshair", 0.0)
	_suction.set_param("fill", 0.05)
	_suction.set_param("color", Color(0.8, 0.86, 0.92, 0.55))
	_suction.tween_param("reveal", 0.0, 1.0, 0.7, 0.0, Tween.TRANS_CUBIC, Tween.EASE_OUT)
	ctx.impact.dim(0.8, 1.0)
	ctx.play(&"tn_gust", origin, -4.0)
	var motes := FxParts.emitter(self, ctx.overhead, Iso.ground_to_screen(origin), PixelParticles.Shape.STREAK,
		Set2Parts.WIND_LIFE, 40.0, T_FORM, {
			"radius": FxParts.particle_radius(2.4), "dir": PixelParticles.Dir.INWARD, "speed": Vector2(60, 140),
			"alt": Vector2(0, 8), "life": Vector2(0.4, 0.8), "size": Vector2(2, 4),
		})
	motes.streak_len = 0.08
	at(T_FORM, _form)
	at(lv_t_end, _dissipate)


func _form() -> void:
	ctx.play(&"tn_form", origin)
	_wind = ctx.play(&"tn_wind", origin, -2.0)
	create_tween().tween_property(_sigil, "alpha", 0.0, 0.6)
	_funnel = Funnel.new()
	_funnel.rng = ctx.rng
	_funnel.lights = ctx.lights
	_funnel.ground_pos = origin
	_funnel.position = Iso.ground_to_screen(origin)
	_funnel.setup()
	# Overhead like the other titans: long castle walls sort badly against a 250 px tall funnel.
	track(_funnel, ctx.overhead_back)
	create_tween().tween_property(_funnel, "grow", 1.0, FORM_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ctx.shake.add_trauma(0.4)
	var ring := FxParts.shockwave(self, origin, 2.6, Set2Parts.WIND)
	ring.z_index = 9
	ring.set_param("thickness", 0.14)
	ring.tween_param("progress", 0.05, 1.0, 0.6, 0.0, Tween.TRANS_EXPO, Tween.EASE_OUT)
	ring.tween_param("fade", 1.0, 0.0, 0.3, 0.3)
	ring.life = 0.65
	# Golden dust churning around the base.
	_dust = FxParts.emitter(self, ctx.overhead_back, Vector2.ZERO, PixelParticles.Shape.PUFF, Set2Parts.DUST_CLOUD, 44.0,
		lv_t_end - t + 0.3, {
			"radius": 36.0, "dir": PixelParticles.Dir.OUTWARD, "speed": Vector2(40, 110), "alt": Vector2(0, 10),
			"alt_speed": Vector2(6, 22), "life": Vector2(0.6, 1.1), "size": Vector2(3, 6), "size_end_mul": 1.7,
		})
	_dust.drag = 1.0
	# Pull streak lines rushing in toward the funnel.
	_pull_lines = FxParts.emitter(self, ctx.overhead, Vector2.ZERO, PixelParticles.Shape.STREAK, Set2Parts.WIND_LIFE, 34.0,
		lv_t_end - t, {
			"radius": FxParts.particle_radius(lv_pull_radius), "dir": PixelParticles.Dir.INWARD, "speed": Vector2(90, 170),
			"alt": Vector2(2, 26), "life": Vector2(0.35, 0.7), "size": Vector2(3, 5),
		})
	_pull_lines.streak_len = 0.1
	_light = FxParts.ground_light(self, origin, 2.4, WARM_LIGHT, 0.0)
	_light.set_param("flicker", 0.6)
	_light.tween_param("intensity", 0.0, 0.7, FORM_TIME)
	_base_glow = FxParts.bloom(self, Iso.ground_to_screen(origin) + Vector2(0, -18), 70.0, WARM_LIGHT, 0.0, 0.55)
	_base_glow.tween_param("intensity", 0.0, BASE_GLOW, FORM_TIME)
	ctx.lights.register_quad(_light, origin, 2.6, WARM_LIGHT, func(): return _center)
	_pulling = true


## Roaming: the tornado homes in on the nearest building in its ring, snaking a little on the way, and once close
## circles it slowly, grinding it down, until it falls and the next nearest takes its place. With nothing left in the
## ring it drifts round the cast point. The turn rate keeps every change of course soft.
func _wander(delta: float) -> void:
	_repick_in -= delta
	if _repick_in <= 0.0 or not is_instance_valid(_target) or _target.destroyed:
		_repick_in = LOCK_REPICK
		if _ring.is_empty():
			_ring = ctx.env.near(origin, WANDER_RADIUS + 1.0)
		_target = pick_target(_center, origin, _target, _ring)
	var goal: Vector2
	var close := false
	if _target != null:
		goal = _target.center()
		close = _target.distance_to(_center) < LOCK_CLOSE
	else:
		var a := t * 0.5 + _sway_phase
		goal = origin + Vector2(cos(a), sin(a)) * IDLE_ORBIT
	var to := goal - _center
	var sway := WANDER_SWAY * (0.65 * sin(t * 1.9 + _sway_phase) + 0.35 * sin(t * 3.1 + _sway_phase * 1.7))
	var want := to.angle() + sway * minf(to.length() / 2.0, 1.0)
	if close:
		# Circle the building rather than park on it: aim a little to one side of it.
		want += 1.0
	var diff := angle_difference(_heading, want)
	_heading += clampf(diff, -WANDER_TURN_RATE * delta, WANDER_TURN_RATE * delta)
	# Eases off a little through sharp turns, and a lot while grinding.
	var target := WANDER_SPEED * (0.85 + 0.15 * sin(t * 1.7)) * (1.0 - 0.3 * minf(absf(diff) / 1.5, 1.0))
	if close:
		target *= LOCK_GRIND_SPEED
	_speed = move_toward(_speed, target, 1.8 * delta)
	var step := Vector2.from_angle(_heading) * _speed * delta
	_center += step
	_walked += step.length()


## The building to head for: the nearest standing one (not decor, not a wall, not ground people walk on) with its
## centre within WANDER_RADIUS of `origin`, measured to its footprint. `current` is kept unless another is at least
## LOCK_SWITCH nearer. Null when none are left in the ring.
static func pick_target(center: Vector2, origin: Vector2, current: Structure, structures: Array) -> Structure:
	var best: Structure = null
	var best_d := INF
	for s in structures:
		if not _lockable(s, origin):
			continue
		var d: float = s.distance_to(center)
		if d < best_d:
			best_d = d
			best = s
	if best != current and _lockable(current, origin) and current.distance_to(center) < best_d + LOCK_SWITCH:
		return current
	return best


static func _lockable(s: Structure, origin: Vector2) -> bool:
	return is_instance_valid(s) and not s.destroyed and not s.walkable and s.role != &"decor" and s.role != &"wall" \
		and s.center().distance_to(origin) <= WANDER_RADIUS


func _fx_process(delta: float) -> void:
	if _funnel == null or not is_instance_valid(_funnel):
		return
	var prev := _center
	if _pulling and t >= T_FORM + FORM_TIME * 0.6:
		_wander(delta)
	var sp := Iso.ground_to_screen(_center)
	_funnel.position = sp.round()
	_funnel.ground_pos = _center
	var move := Iso.ground_to_screen(_center) - Iso.ground_to_screen(prev)
	_funnel.lean = lerpf(_funnel.lean, clampf(-move.x / maxf(delta, 0.001) * 0.9, -30.0, 30.0), minf(3.0 * delta, 1.0))
	_suction.position = _center
	if is_instance_valid(_light):
		_light.position = _center
	if is_instance_valid(_base_glow):
		_base_glow.position = (sp + Vector2(0, -18)).round()
	if is_instance_valid(_dust):
		_dust.spec["offset"] = sp
	if is_instance_valid(_pull_lines):
		_pull_lines.spec["offset"] = sp
	if not _pulling:
		_twins_step(delta)
		return
	var strength := curve([[T_FORM, 0.5], [T_FORM + FORM_TIME, 2.6], [lv_t_end, 3.0]])
	ctx.field.pull(_center, lv_pull_radius, strength, 1.4, delta)
	# Enemies reaching the core are caught: they circle up the funnel, then get flung out.
	for e in ctx.field.in_radius(_center, CORE_RADIUS):
		if not _captured.any(func(c): return c.e == e):
			var rel := e.ground_pos - _center
			_captured.append({"e": e, "t": 0.0, "a": rel.angle() if rel.length() > 0.01 else ctx.rng.randf() * TAU})
	var keep: Array[Dictionary] = []
	for c in _captured:
		if not is_instance_valid(c.e):
			continue  # freed while in the funnel's grip: a typed assignment of it is a runtime error
		var e: DummyEnemy = c.e
		if not e.is_alive():
			continue
		c.t += delta
		var k: float = clampf(c.t / CAPTURE_TIME, 0.0, 1.0)
		c.a += delta * lerpf(9.0, 4.0, k)
		var height := k * FUNNEL_HEIGHT * 0.7
		# Funnel radius at that height, px -> ground units (a ground unit is ~36 px across).
		var r := _funnel.radius(height / FUNNEL_HEIGHT) * 0.8 / 36.0
		e.ground_pos = _center + Vector2(cos(c.a), sin(c.a)) * r
		e.lift_target = height
		if k >= 1.0:
			_fling(e)
		else:
			keep.append(c)
	_captured = keep
	ctx.env.damage_radius(_center, 1.1, 140.0 * delta, &"wind")
	ctx.env.shake_radius(_center, lv_pull_radius, 1.5)
	ctx.shake.add_trauma(0.25 * delta)
	# Scarred swirl decal and turbulence ribbons left behind every so often along the wandering path.
	if _walked >= _next_scar:
		_next_scar += 0.9
		_path.append(_center)
		var scar := FxParts.decal(self, _center, 1.3, Color("8a7258"), Color("c8ae86"), Color(0.2, 0.16, 0.12, 0.7), 1.0)
		scar.set_param("heat", 0.35)
		scar.tween_param("fade", 1.0, 0.0, 1.2, duration - t - 1.3)
		var trail := FxParts.emitter(self, ctx.overhead, sp, PixelParticles.Shape.STREAK, Set2Parts.WIND_LIFE, 10.0, 1.2, {
			"radius": 30.0, "speed": Vector2(40, 90), "angle": Vector2(-0.3, 0.3) + Vector2.ONE * (_heading + PI),
			"alt": Vector2(2, 30), "life": Vector2(0.5, 1.0), "size": Vector2(3, 5),
		})
		trail.streak_len = 0.12


## Ground point the sandbox camera follows while the tornado wanders.
func camera_focus() -> Vector2:
	return _center


func _fling(e: DummyEnemy) -> void:
	_fling_from(e, _center, _heading)


func _fling_from(e: DummyEnemy, from: Vector2, heading: float) -> void:
	var side := Vector2.from_angle(heading).orthogonal() * (1.0 if _flung % 2 == 0 else -1.0)
	ctx.field.kill(e, &"wind", from - side)
	_flung += 1
	if _flung % 3 == 0:
		ctx.play(&"tn_gust", _center, -10.0)


func _dissipate() -> void:
	_pulling = false
	for c in _captured:
		if is_instance_valid(c.e) and (c.e as DummyEnemy).is_alive():
			_fling(c.e)
	_captured.clear()
	ctx.play(&"tn_dissipate", _center)
	ctx.fade_out(_wind, 1.0)
	ctx.field.release_all()
	_funnel.release_debris(ctx.overhead, ctx.overhead_back)
	_funnel.spin = 0.8
	var tw := create_tween()
	tw.tween_property(_funnel, "fade", 0.0, 0.9)
	tw.parallel().tween_property(_funnel, "grow", 1.25, 0.9)
	create_tween().tween_property(_suction, "modulate:a", 0.0, 0.5)
	_suction.tween_param("alpha", 1.0, 0.0, 0.5)
	if is_instance_valid(_light):
		_light.tween_param("intensity", 0.7, 0.0, 0.8)
	if is_instance_valid(_base_glow):
		_base_glow.tween_param("intensity", BASE_GLOW, 0.0, 0.8)
		_base_glow.life = _base_glow.age + 0.85
	var sp := Iso.ground_to_screen(_center)
	var cloud := FxParts.particles(self, ctx.overhead_back, sp, PixelParticles.Shape.PUFF, Set2Parts.DUST_CLOUD)
	cloud.drag = 1.1
	cloud.burst(30, {"radius": 44.0, "dir": PixelParticles.Dir.OUTWARD, "speed": Vector2(20, 80), "alt": Vector2(0, 30),
		"alt_speed": Vector2(4, 22), "life": Vector2(1.2, 2.0), "size": Vector2(3, 7), "size_end_mul": 1.6})
	# Fading wind ribbons curling across the scarred path.
	for i in 5:
		var g: Vector2 = _path[ctx.rng.randi() % _path.size()] if not _path.is_empty() else _center
		g += Vector2(ctx.rng.randf_range(-1.0, 1.0), ctx.rng.randf_range(-1.0, 1.0))
		var ribbon := FxParts.emitter(self, ctx.overhead, Iso.ground_to_screen(g), PixelParticles.Shape.STREAK,
			Set2Parts.WIND_LIFE, 6.0, 2.0, {
				"radius": 20.0, "speed": Vector2(30, 70), "alt": Vector2(2, 14), "life": Vector2(0.8, 1.4), "size": Vector2(4, 6),
			})
		ribbon.streak_len = 0.15
	at(duration - 1.2, func(): ctx.impact.dim(0.0, 0.6))
	if PowerBook.twist_at(extra, "tornado"):
		_split()


## Level 5: two small funnels at the place it died, running apart at right angles to its last heading. Their funnels' debris draws from
## generators of their own, so the cast's ctx.rng is not touched.
func _split() -> void:
	for i in 2:
		var tw := Twin.new()
		tw.center = _center
		tw.heading = _heading + (PI * 0.5 if i == 0 else -PI * 0.5)
		var f := Funnel.new()
		f.rng = RandomNumberGenerator.new()
		f.rng.seed = 4242 + i
		f.lights = ctx.lights
		f.ground_pos = _center
		f.position = Iso.ground_to_screen(_center).round()
		f.setup()
		f.grow = TWIN_GROW
		track(f, ctx.overhead_back)
		tw.funnel = f
		twins.append(tw)
	var ring := FxParts.shockwave(self, _center, 1.8, Set2Parts.WIND)
	ring.z_index = 9
	ring.set_param("thickness", 0.14)
	ring.tween_param("progress", 0.05, 1.0, 0.5, 0.0, Tween.TRANS_EXPO, Tween.EASE_OUT)
	ring.tween_param("fade", 1.0, 0.0, 0.25, 0.25)
	ring.life = 0.55


## The twins' frame: each runs straight, pulls only what is within TWIN_PULL of it, catches at its core and flings as the parent does,
## until its life runs out (then its captives are flung, the stragglers it pulled are let go, the funnel fades).
func _twins_step(delta: float) -> void:
	if twins.is_empty():
		return
	for tw in twins:
		tw.center += Vector2.from_angle(tw.heading) * WANDER_SPEED * delta
		tw.life -= delta
		ctx.field.pull_near(tw.center, TWIN_PULL, TWIN_STRENGTH, 1.4, delta)
		for e in ctx.field.in_radius(tw.center, TWIN_CORE):
			if not twins.any(func(o): return o.captured.any(func(c): return c.e == e)):
				var rel := e.ground_pos - tw.center
				tw.captured.append({"e": e, "t": 0.0, "a": rel.angle() if rel.length() > 0.01 else 0.0})
		var keep: Array[Dictionary] = []
		for c in tw.captured:
			if not is_instance_valid(c.e):
				continue  # as the parent's
			var e: DummyEnemy = c.e
			if not e.is_alive():
				continue
			c.t += delta
			var k: float = clampf(c.t / CAPTURE_TIME, 0.0, 1.0)
			c.a += delta * lerpf(9.0, 4.0, k)
			var height := k * FUNNEL_HEIGHT * 0.7
			var r := tw.funnel.radius(height / FUNNEL_HEIGHT) * 0.8 / 36.0
			e.ground_pos = tw.center + Vector2(cos(c.a), sin(c.a)) * r
			e.lift_target = height
			if k >= 1.0:
				_fling_from(e, tw.center, tw.heading)
			else:
				keep.append(c)
		tw.captured = keep
		ctx.env.damage_radius(tw.center, TWIN_DAMAGE_R, 140.0 * delta, &"wind")
		tw.funnel.position = Iso.ground_to_screen(tw.center).round()
		tw.funnel.ground_pos = tw.center
	for tw in twins.duplicate():
		if tw.life <= 0.0:
			_end_twin(tw)
	if twins.is_empty():
		ctx.field.release_all()


func _end_twin(tw: Twin) -> void:
	for c in tw.captured:
		if is_instance_valid(c.e) and (c.e as DummyEnemy).is_alive():
			_fling_from(c.e, tw.center, tw.heading)
	tw.captured.clear()
	create_tween().tween_property(tw.funnel, "fade", 0.0, 0.5)
	twins.erase(tw)
