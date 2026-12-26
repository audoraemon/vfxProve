extends FxTimeline
const BPX81 := preload("res://src/core/bench_prof.gd")
## Tsunami Breaker: water path telegraph -> a wave wall rises and curls across the lane -> the wall sweeps
## forward, engulfing and carrying enemies -> it crashes in a terminal splash and shockwave ->
## flooded ground with foam, puddles, mist and broken debris.

const LENGTH := 6.5
const WIDTH := 8.0
const T_RISE := 1.0
const RISE_TIME := 0.7
const T_SWEEP := 1.9
const SWEEP_TIME := 2.4
const T_CRASH := T_SWEEP + SWEEP_TIME
const WAVE_HEIGHT := 150.0
## The painted wall is drawn longer than the damage lane so it reads as a colossal wave, like the concept.
const WAVE_VISUAL_WIDTH := 1.15
const CARRY_BAND := 0.8
## Level 5, Backwash: how long after the crash the water draws back, how long the draw takes, and how hard those it
## carried are thrown clear of the start (ground units per second).
const BACKWASH_DELAY := 0.2
const BACKWASH_TIME := 2.4
const BACKWASH_KNOCK := 2.5
const BACKWASH_REACH := 5.0  ## beyond the wall: the splash ring's outer edge, where the crash only knocked people (R12a)
const BACKWASH_SIDE := 1.5  ## each side wider than the lane: the flanks the carry band missed (R12a)
const WATER_LIGHT := Color(0.45, 0.75, 1.0)
const SH_FLOOD := preload("res://shaders/flood_water.gdshader")


## Final crash: tall tapered spikes of water fanning up out of the impact, layered cyan / pale / white, that
## shoot up fast and then collapse. Screen space, positioned on the impact point.
class SplashBurst:
	extends Node2D

	const LAYERS := [Color(0.25, 0.6, 0.98, 0.85), Color(0.55, 0.85, 1.0, 0.95), Color(0.95, 1.0, 1.0, 1.0)]

	var grow := 0.0
	var fall := 0.0
	var _spikes: Array = []

	func setup(rng: RandomNumberGenerator, count: int, reach: float) -> void:
		for i in count:
			var k := (float(i) + rng.randf()) / count
			var ang := lerpf(-1.15, 1.15, k) + rng.randf_range(-0.08, 0.08)
			var length := reach * rng.randf_range(0.45, 1.0) * (1.0 - 0.45 * absf(ang) / 1.15)
			_spikes.append({"x": rng.randf_range(-reach * 0.35, reach * 0.35) * absf(ang), "ang": ang, "len": length,
				"w": rng.randf_range(5.0, 11.0), "delay": rng.randf() * 0.25})
		_spikes.sort_custom(func(a, b): return a.len > b.len)

	func _process(_delta: float) -> void:
		var t__ := BPX81.begin()
		_process__raw(_delta)
		BPX81.add(&"p:tsunami_breaker/in", t__)


	func _process__raw(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var t__ := BPX81.begin()
		_draw__raw()
		BPX81.add(&"d:tsunami_breaker/in", t__)
		BPX81.count(&"nd:tsunami_breaker/in")


	func _draw__raw() -> void:
		for sp in _spikes:
			var g := clampf((grow - sp.delay) / (1.0 - sp.delay), 0.0, 1.0)
			if g <= 0.0:
				continue
			var l: float = sp.len * (1.0 - pow(1.0 - g, 3.0)) * (1.0 - fall * 0.6)
			var dirv := Vector2.from_angle(-PI * 0.5 + sp.ang)
			var base := Vector2(sp.x, 0) + Vector2(0, fall * 30.0)
			var n := dirv.orthogonal()
			for li in LAYERS.size():
				var k := 1.0 - li * 0.3
				var w: float = sp.w * k * (1.0 - fall * 0.5)
				var col: Color = LAYERS[li]
				col.a *= 1.0 - fall
				var pts := PackedVector2Array([(base + n * w * 0.5).round(), (base - n * w * 0.5).round(),
					(base + dirv * l * (1.0 - li * 0.12)).round()])
				draw_colored_polygon(pts, col)


## Broken planks and beam frames floating on the flood, bobbing and drifting with the current.
## Drawn on the ground plane (ground units).
class Flotsam:
	extends Node2D

	const WOOD := Color("7a5a38")
	const WOOD_LIT := Color("9a7650")
	const WOOD_DARK := Color("4a3422")
	const FOAM := Color(0.9, 0.97, 1.0, 0.85)

	var drift := Vector2.ZERO
	var alpha := 1.0
	var _pieces: Array = []
	var _time := 0.0

	func setup(rng: RandomNumberGenerator, count: int, area_len: float, area_w: float, dir: Vector2) -> void:
		var side := dir.orthogonal()
		for i in count:
			var p := dir * rng.randf_range(0.8, area_len) + side * rng.randf_range(-area_w * 0.45, area_w * 0.45)
			var frame := rng.randf() < 0.35
			_pieces.append({"pos": p, "angle": rng.randf() * TAU, "len": rng.randf_range(0.7, 1.4),
				"frame": frame, "phase": rng.randf() * TAU, "spin": rng.randf_range(-0.25, 0.25)})

	func _process(delta: float) -> void:
		var t__ := BPX81.begin()
		_process__raw(delta)
		BPX81.add(&"p:tsunami_breaker/in", t__)


	func _process__raw(delta: float) -> void:
		_time += delta
		position += drift * delta
		drift = drift.lerp(Vector2.ZERO, minf(0.6 * delta, 1.0))
		modulate.a = alpha
		queue_redraw()

	func _plank(center: Vector2, angle: float, length: float, w: float) -> void:
		var ax := Vector2.from_angle(angle) * length * 0.5
		var sd := Vector2.from_angle(angle + PI * 0.5) * w * 0.5
		var pts := PackedVector2Array([center - ax - sd, center + ax - sd, center + ax + sd, center - ax + sd])
		# Foam lip around the plank, dark wet underside, lit top and a lighter edge.
		var foam := PackedVector2Array()
		for q in pts:
			foam.append(center + (q - center) * 1.35)
		draw_colored_polygon(foam, FOAM)
		draw_colored_polygon(pts, WOOD_DARK)
		var top := PackedVector2Array()
		for q in pts:
			top.append(center + (q - center) * 0.8 + Vector2(-0.02, -0.02))
		draw_colored_polygon(top, WOOD)
		draw_colored_polygon(PackedVector2Array([top[0], top[1], top[1].lerp(top[2], 0.35), top[0].lerp(top[3], 0.35)]), WOOD_LIT)

	func _draw() -> void:
		var t__ := BPX81.begin()
		_draw__raw()
		BPX81.add(&"d:tsunami_breaker/in", t__)
		BPX81.count(&"nd:tsunami_breaker/in")


	func _draw__raw() -> void:
		for pc in _pieces:
			var bob := sin(_time * 2.2 + pc.phase) * 0.04
			# Screen-up in ground units is (-1, -1).
			var c: Vector2 = pc.pos + Vector2(-bob, -bob)
			var a: float = pc.angle + sin(_time * 0.8 + pc.phase) * 0.15 + _time * pc.spin
			if pc.frame:
				_plank(c, a, pc.len, 0.15)
				_plank(c, a + PI * 0.5, pc.len * 0.8, 0.15)
				_plank(c + Vector2.from_angle(a) * pc.len * 0.3, a + PI * 0.5, pc.len * 0.7, 0.12)
			else:
				_plank(c, a, pc.len, 0.2)

var _dir := Vector2(1, 0)
var _side := Vector2(0, 1)
var _lane: LanePath
var _wave: TsunamiWave
var _front := 0.0
var _sweeping := false
var _carried: Array[DummyEnemy] = []
var _flood: QuadFx
var _roar: Node
var _spray: PixelParticles
var _foam: PixelParticles
## Mist rolling off the crest.
var _mist: PixelParticles
var _light: QuadFx
## This cast's run and wall breadth: the ability level's (PowerBook.stat()), the consts at level 1.
var lv_length := LENGTH
var lv_width := WIDTH
## Backwash (level 5): the water drawing back, where its edge is, when it began, and who it has caught.
var _backwashing := false
var _back_front := 0.0
var _back_t0 := 0.0
var _dragged: Array[DummyEnemy] = []


func _build() -> void:
	lv_length = float(PowerBook.stat(extra, "tsunami", "LENGTH", LENGTH))
	lv_width = float(PowerBook.stat(extra, "tsunami", "WIDTH", WIDTH))
	duration = 9.5
	_dir = (extra.get("dir", Vector2(1, 0)) as Vector2).normalized()
	_side = _dir.orthogonal()
	_lane = Set2Parts.lane(self, origin, _dir, lv_length, lv_width, Color("6ac8ff"), "water")
	var swirl := Set2Parts.sigil(self, origin, 1.3, Color("6ac8ff"), "spiral")
	swirl.z_index = 9
	# Darker scene while the wave is up so the bright water and foam pop, like the concept's dark backdrop.
	ctx.impact.dim(1.0, 1.2)
	ctx.play(&"ts_surge", origin)
	at(T_RISE, _rise)
	at(T_SWEEP, _sweep)
	at(T_CRASH, _crash)
	at(T_RISE, func(): create_tween().tween_property(swirl, "alpha", 0.0, 0.4))


func _wall_screen(front: float) -> Array:
	# Endpoints of the wall line on screen, left-to-right, and its screen angle.
	var a := Iso.ground_to_screen(origin + _dir * front - _side * lv_width * 0.5)
	var b := Iso.ground_to_screen(origin + _dir * front + _side * lv_width * 0.5)
	if a.x > b.x:
		var tmp := a
		a = b
		b = tmp
	return [a, b]


func _place_wave() -> void:
	var ends := _wall_screen(_front)
	_wave.position = (((ends[0] as Vector2) + (ends[1] as Vector2)) * 0.5).round()


func _rise() -> void:
	ctx.play(&"ts_rise", origin)
	_wave = TsunamiWave.new()
	_wave.dir = _dir
	_wave.width = lv_width * WAVE_VISUAL_WIDTH
	# Keep each rolling hood about the same size on the wider wall.
	_wave.hoods = roundf(lv_width * WAVE_VISUAL_WIDTH / 1.9)
	_wave.max_height = WAVE_HEIGHT
	_wave.seed = ctx.rng.randf()
	# Above the world like the other titans: a tall diagonal wall sorts badly against castle walls.
	track(_wave, ctx.overhead_back)
	_place_wave()
	# Form: water gathers into a low foaming swell, then heaves up into a wall and the hoods curl over.
	var rise := _wave.create_tween()
	rise.tween_property(_wave, "height", 0.3, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	rise.tween_property(_wave, "height", 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var curl := _wave.create_tween()
	curl.tween_interval(0.45)
	curl.tween_property(_wave, "curl", 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	ctx.shake.add_trauma(0.4)
	var burst := FxParts.particles(self, ctx.overhead, _wave.position, PixelParticles.Shape.SQUARE, Set2Parts.FOAM_LIFE)
	burst.gravity = 320.0
	burst.drag = 0.8
	burst.burst(90, {"radius": 60.0, "speed": Vector2(10, 60), "alt": Vector2(0, 20), "alt_speed": Vector2(80, 240),
		"life": Vector2(0.6, 1.2), "size": Vector2(1, 3)})
	_spray = FxParts.emitter(self, ctx.overhead, Vector2.ZERO, PixelParticles.Shape.SQUARE, Set2Parts.FOAM_LIFE, 170.0,
		T_CRASH - t, {"radius": 0.0, "speed": Vector2(10, 60), "alt_speed": Vector2(40, 180), "life": Vector2(0.4, 1.0),
			"size": Vector2(1, 3)})
	_spray.gravity = 300.0
	_mist = FxParts.emitter(self, ctx.overhead, Vector2.ZERO, PixelParticles.Shape.SQUARE, Set2Parts.FOAM_LIFE, 60.0,
		T_CRASH - t, {"radius": 0.0, "speed": Vector2(4, 20), "alt_speed": Vector2(10, 40), "life": Vector2(0.5, 1.0),
			"size": Vector2(1, 2)})
	_foam = FxParts.emitter(self, ctx.overhead_back, Vector2.ZERO, PixelParticles.Shape.PUFF, FxParts.MIST_LIFE, 22.0,
		T_CRASH - t, {"radius": 0.0, "speed": Vector2(4, 20), "alt": Vector2(0, 20), "alt_speed": Vector2(6, 20),
			"life": Vector2(0.6, 1.0), "size": Vector2(2, 4), "size_end_mul": 1.4})
	_light = FxParts.ground_light(self, origin, 3.0, WATER_LIGHT, 0.0)
	_light.tween_param("intensity", 0.0, 0.35, RISE_TIME)
	var light := _light
	ctx.lights.register_quad(light, origin, 3.4, WATER_LIGHT, func(): return origin + _dir * _front)
	_flood = FxParts.quad(self, SH_FLOOD, Vector2(lv_length, lv_width), ctx.ground, Vector2(0.0, 0.5))
	_flood.set_param("width", lv_width)
	_flood.set_param("seed", ctx.rng.randf() * 10.0)
	_flood.z_index = 2


func _sweep() -> void:
	_sweeping = true
	_roar = ctx.play(&"ts_roar", origin, -2.0)
	create_tween().tween_property(_lane, "alpha", 0.0, 0.6)


func _fx_process(delta: float) -> void:
	if _backwashing:
		_backwash_step(delta)
	if _wave == null or not is_instance_valid(_wave):
		return
	if _sweeping:
		var k := clampf((t - T_SWEEP) / SWEEP_TIME, 0.0, 1.0)
		_front = lv_length * (k * k * (3.0 - 2.0 * k) * 0.35 + k * 0.65)
		# Enemies in the wall band are swept up and carried along.
		for e in ctx.field.in_lane(origin, _dir, lv_width * 0.5 + 0.2, _front - CARRY_BAND, _front + 0.3):
			if not e in _carried:
				_carried.append(e)
				e.flash(0.1)
				# Tumble in the whitewater in front of the wall instead of vanishing behind it.
				e.z_index = 9
		for i in _carried.size():
			var e: DummyEnemy = _carried[i]
			if is_instance_valid(e) and e.is_alive():
				var target := origin + _dir * (_front + 0.25) + _side * clampf((e.ground_pos - origin).dot(_side), -lv_width * 0.5, lv_width * 0.5)
				e.ground_pos = e.ground_pos.lerp(target, minf(12.0 * delta, 1.0))
				e.state = DummyEnemy.State.PULLED
				e.lift_target = 12.0 + 7.0 * sin(t * 6.0 + i * 1.9)
		ctx.env.damage_lane(origin, _dir, lv_width * 0.5, _front - 0.3, _front + 0.3, &"water")
		ctx.shake.add_trauma(0.35 * delta)
	_place_wave()
	var ends := _wall_screen(_front)
	var mid := ((ends[0] as Vector2) + (ends[1] as Vector2)) * 0.5
	var half := (ends[1] as Vector2).distance_to(ends[0]) * 0.5
	if is_instance_valid(_spray):
		_spray.spec["offset"] = mid + Iso.ground_to_screen(_dir) * 0.8 + Vector2(0, -_wave.lip_height())
		_spray.spec["radius"] = half
	if is_instance_valid(_mist):
		_mist.spec["offset"] = mid + Vector2(0, -_wave.lip_height() * 1.05)
		_mist.spec["radius"] = half
	if is_instance_valid(_foam):
		_foam.spec["offset"] = mid
		_foam.spec["radius"] = half
	_size_flood()


## The flood quad covers the lane as far as the water's edge reaches.
func _size_flood() -> void:
	if _flood != null and is_instance_valid(_flood):
		_flood.position = origin
		_flood.rotation = _dir.angle()
		_flood.visible = _front > 0.2
		_flood.size = Vector2(maxf(_front, 0.01), lv_width)
		_flood.set_param("length", maxf(_front, 0.01))
		_flood.queue_redraw()


# --- Level 5: the Backwash ----------------------------------------------------

## The water draws back along the lane (R12). Not lethal: whoever is alive, in the open and in the lane behind the receding edge
## is carried with it and set down at the start, knocked clear. Nothing is hit again.
func _backwash(start: float) -> void:
	_backwashing = true
	_back_t0 = start
	_back_front = lv_length + BACKWASH_REACH
	ctx.play(&"ts_surge", origin + _dir * lv_length, -4.0)


func _backwash_step(delta: float) -> void:
	var k := clampf((t - _back_t0) / BACKWASH_TIME, 0.0, 1.0)
	_back_front = (lv_length + BACKWASH_REACH) * (1.0 - k)
	_front = minf(_back_front, lv_length)  # the flood and its light stay on the lane; the drag reaches further
	for e in ctx.field.in_lane(origin, _dir, lv_width * 0.5 + BACKWASH_SIDE, _back_front - CARRY_BAND, lv_length + BACKWASH_REACH + 0.5):
		var p := e as Person
		if e in _dragged or (p != null and p.inside):
			continue
		_dragged.append(e)
		e.flash(0.1)
	for i in _dragged.size():
		var e: DummyEnemy = _dragged[i]
		if is_instance_valid(e) and e.is_alive():
			var target := origin + _dir * maxf(_back_front - 0.25, 0.0) + _side * clampf((e.ground_pos - origin).dot(_side), -lv_width * 0.5, lv_width * 0.5)
			e.ground_pos = e.ground_pos.lerp(target, minf(12.0 * delta, 1.0))
			e.state = DummyEnemy.State.PULLED
			e.lift_target = 12.0 + 7.0 * sin(t * 6.0 + i * 1.9)
	_size_flood()
	if k >= 1.0:
		_set_down()


## The water is back at the start: everyone it carried is put down there, on their own side of the lane, and knocked away from it.
func _set_down() -> void:
	_backwashing = false
	for e in _dragged:
		if is_instance_valid(e) and e.is_alive():
			e.ground_pos = origin + _side * clampf((e.ground_pos - origin).dot(_side), -lv_width * 0.5, lv_width * 0.5)
			e.release()
			e.knock(-_dir * BACKWASH_KNOCK)
	_dragged.clear()


func _crash() -> void:
	_sweeping = false
	ctx.fade_out(_roar, 0.3)
	ctx.play(&"ts_crash", origin + _dir * lv_length)
	var g := origin + _dir * lv_length
	var sp := Iso.ground_to_screen(g)
	ctx.impact.impact_frame(0.05, ctx.impact.focus_of(sp), Color(0.9, 0.97, 1.0), Color(0.02, 0.1, 0.25))
	ctx.impact.hitstop(0.08)
	ctx.impact.aberration(3.0, 0.4)
	ctx.impact.dim(0.15, 0.8)
	ctx.flash.call(Color(0.85, 0.95, 1.0, 0.4), 0.3)
	ctx.shake.add_trauma(0.95)
	ctx.shake.kick(_dir.normalized() * 6.0)
	var fall := _wave.create_tween().set_parallel()
	fall.tween_property(_wave, "height", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(_wave, "fade", 0.0, 0.35)
	fall.chain().tween_callback(_wave.queue_free)
	_light.tween_param("intensity", 0.35, 0.0, 0.8)

	# Terminal splash: a towering burst of water spikes and spray fanning up and out.
	var ends := _wall_screen(lv_length)
	for i in 4:
		var bp: Vector2 = (ends[0] as Vector2).lerp(ends[1], 0.14 + i * 0.24)
		var splash := SplashBurst.new()
		splash.setup(ctx.rng, 16, ctx.rng.randf_range(170.0, 240.0))
		splash.position = bp.round()
		track(splash, ctx.overhead)
		var tw := splash.create_tween()
		tw.tween_property(splash, "grow", 1.0, 0.35).set_delay(i * 0.05)
		tw.tween_property(splash, "fall", 1.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(splash.queue_free)
	for i in 7:
		var p: Vector2 = (ends[0] as Vector2).lerp(ends[1], (i + 0.5) / 7.0)
		Set2Parts.glow_column(self, p, 30.0, ctx.rng.randf_range(90.0, 170.0), WATER_LIGHT, 0.9, 0.5)
		var jet := FxParts.particles(self, ctx.overhead, p, PixelParticles.Shape.STREAK, Set2Parts.WATER_LIFE)
		jet.gravity = 360.0
		jet.drag = 0.6
		jet.streak_len = 0.06
		jet.burst(40, {"radius": 10.0, "speed": Vector2(20, 140), "alt": Vector2(0, 20), "alt_speed": Vector2(160, 380),
			"life": Vector2(0.6, 1.3), "size": Vector2(2, 4)})
		var foam := FxParts.particles(self, ctx.overhead, p, PixelParticles.Shape.SQUARE, Set2Parts.FOAM_LIFE)
		foam.gravity = 340.0
		foam.drag = 0.5
		foam.burst(30, {"radius": 14.0, "speed": Vector2(40, 180), "alt": Vector2(10, 50), "alt_speed": Vector2(80, 300),
			"life": Vector2(0.6, 1.3), "size": Vector2(1, 3)})
	# Radial splash streaks fanning out across the ground, like water slapped flat.
	var rays := FxParts.ground_rays(self, g, 4.2, Color(0.8, 0.94, 1.0), 40.0)
	rays.tween_param("reach", 0.2, 1.0, 0.35, 0.0, Tween.TRANS_EXPO, Tween.EASE_OUT)
	rays.tween_param("intensity", 1.4, 0.0, 0.7, 0.15)
	rays.life = 0.9
	var wave := FxParts.shockwave(self, g, 3.2, Set2Parts.WATER)
	wave.z_index = 9
	wave.set_param("thickness", 0.12)
	wave.tween_param("progress", 0.05, 1.0, 0.6, 0.0, Tween.TRANS_EXPO, Tween.EASE_OUT)
	wave.tween_param("fade", 1.0, 0.0, 0.3, 0.35)
	wave.life = 0.7
	var refract := FxParts.refract_ring(self, g, 3.6, Color(0.85, 0.95, 1.0))
	refract.tween_param("progress", 0.05, 1.0, 0.7, 0.0, Tween.TRANS_CUBIC, Tween.EASE_OUT)
	refract.life = 0.72
	var bloom := FxParts.bloom(self, sp + Vector2(0, -40), 110.0, WATER_LIGHT, 1.0, 0.8)
	bloom.tween_param("intensity", 1.0, 0.0, 0.6)
	bloom.life = 0.62
	FxParts.debris(self, sp, 40, 60.0, Vector2(60, 240), Set2Parts.WOOD, Vector2(2, 5), true)
	FxParts.debris(self, sp, 20, 60.0, Vector2(60, 220), FxParts.ROCK, Vector2(2, 4), true)
	var mist := FxParts.particles(self, ctx.overhead_back, sp, PixelParticles.Shape.PUFF, FxParts.MIST_LIFE)
	mist.drag = 1.2
	mist.burst(18, {"radius": 70.0, "dir": PixelParticles.Dir.OUTWARD, "speed": Vector2(20, 70), "alt": Vector2(0, 30),
		"alt_speed": Vector2(6, 30), "life": Vector2(0.9, 1.6), "size": Vector2(3, 6), "size_end_mul": 1.5})

	for e in _carried:
		if is_instance_valid(e) and e.is_alive():
			ctx.field.kill(e, &"water", e.ground_pos - _dir)
	for e in ctx.field.in_radius(g, 3.0):
		ctx.field.kill(e, &"water", g)
	ctx.field.knock_from(g, 3.0, 5.0, 6.0)
	ctx.env.damage_radius(g, 3.0, 99999.0, &"water")
	at(t + 0.5, _aftermath)
	if PowerBook.twist_at(extra, "tsunami"):
		at(t + BACKWASH_DELAY, _backwash.bind(t + BACKWASH_DELAY))


func _aftermath() -> void:
	ctx.play(&"ts_drip", origin, -6.0)
	# Flooded lane: the water calms, broken planks float and drift, puddles spill past the end,
	# ripples and mist.
	if _flood != null and is_instance_valid(_flood):
		_flood.tween_param("settle", 0.0, 0.6, 1.2)
		_flood.tween_param("fade", 1.0, 0.0, 1.5, duration - t - 1.6)
	var flot := Flotsam.new()
	flot.setup(ctx.rng, 9, lv_length + 0.5, lv_width, _dir)
	flot.position = origin
	flot.drift = _dir * 0.6
	flot.z_index = 3
	track(flot, ctx.ground)
	create_tween().tween_property(flot, "alpha", 0.0, 1.2).set_delay(duration - t - 1.4)
	for i in 6:
		var g := origin + _dir * ctx.rng.randf_range(lv_length - 0.5, lv_length + 1.8) + _side * ctx.rng.randf_range(-lv_width * 0.6, lv_width * 0.6)
		var puddle := FxParts.frost_ground(self, g, ctx.rng.randf_range(0.35, 0.8))
		puddle.set_param("plate", Color(0.18, 0.42, 0.68, 0.6))
		puddle.set_param("crack", Color(0.6, 0.82, 0.98, 0.2))
		puddle.set_param("progress", 1.0)
		puddle.tween_param("fade", 1.0, 0.0, 1.2, duration - t - 1.3)
	for i in 10:
		var g := origin + _dir * ctx.rng.randf_range(0.5, lv_length) + _side * ctx.rng.randf_range(-lv_width * 0.4, lv_width * 0.4)
		var ripple := FxParts.rings(self, g, 0.7, Color(0.8, 0.93, 1.0), 2, 10.0)
		ripple.set_param("scan", 0.0)
		ripple.set_param("fill", 0.0)
		ripple.set_param("crosshair", 0.0)
		ripple.set_param("alpha", 0.0)
		var delay := ctx.rng.randf_range(0.0, 2.0)
		ripple.tween_param("reveal", 0.1, 1.0, 1.2, delay)
		ripple.tween_param("alpha", 0.28, 0.0, 1.2, delay)
		ripple.life = 3.5
	FxParts.emitter(self, ctx.overhead_back, Iso.ground_to_screen(origin + _dir * lv_length * 0.6), PixelParticles.Shape.PUFF,
		FxParts.MIST_LIFE, 6.0, duration - t - 1.5, {
			"radius": FxParts.particle_radius(lv_length * 0.5), "speed": Vector2(2, 10), "alt": Vector2(0, 8),
			"alt_speed": Vector2(3, 10), "life": Vector2(1.2, 2.0), "size": Vector2(3, 6), "size_end_mul": 1.4,
		})
	FxParts.emitter(self, ctx.overhead, Iso.ground_to_screen(origin + _dir * lv_length * 0.6), PixelParticles.Shape.SQUARE,
		Set2Parts.WATER_LIFE, 20.0, duration - t - 1.5, {
			"radius": FxParts.particle_radius(lv_length * 0.5), "alt": Vector2(0, 30), "alt_speed": Vector2(-40, -10),
			"life": Vector2(0.4, 0.8), "size": Vector2(1, 1),
		})
	at(duration - 1.3, func(): ctx.impact.dim(0.0, 0.6))
