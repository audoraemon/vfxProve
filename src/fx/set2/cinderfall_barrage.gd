extends FxTimeline
const BPX69 := preload("res://src/core/bench_prof.gd")
## Cinderfall Barrage: magma sigil, quake and glowing ground cracks -> a colossal volcano (PixelLab sprite) thrusts
## out of the ground -> the crater launches giant fire stones -> they rain across the area, bursting into fire ->
## the volcano sinks back into a smoking crater, leaving burning lava pools, glowing cracks, smoke and embers.

const RADIUS := 5.8
## Ground radius of the volcano's footprint (its ring of boulders).
const VOLCANO_RADIUS := 2.4
const T_RISE := 1.2
const RISE_TIME := 1.3
const T_ERUPT := 2.6
const T_BARRAGE := 3.3
const T_BARRAGE_END := 7.0
const T_SINK := 8.2
const STONES := 20
const STONE_KILL := 0.9
## Level 5 twist, Lava Pool: the crater left where the volcano sank stays molten for LAVA_TIME seconds. Whoever steps within LAVA_R
## of the cast point dies (checked every LAVA_TICK); the standing burnables within LAVA_SIDE are set alight at LAVA_FIRE_LEVEL when it
## opens and every LAVA_IGNITE_EVERY seconds after, if they are not already burning.
const LAVA_R := 1.5
const LAVA_TIME := 15.0
const LAVA_TICK := 0.1
const LAVA_IGNITE_EVERY := 3.0
const LAVA_SIDE := 3.0
const LAVA_FIRE_LEVEL := 0.4
## The cast's own length without the twist; its sound and the dimming of the scene end here at every level.
const T_END := 12.0
const LAVA_LIGHT := Color(1.0, 0.45, 0.15)
## Volcanic smoke: dark ash grey, thinning as it rises.
const ASH_SMOKE := [Color(0.42, 0.37, 0.36, 0.85), Color(0.36, 0.33, 0.33, 0.85), Color(0.31, 0.29, 0.3, 0.75),
	Color(0.27, 0.26, 0.28, 0.55), Color(0.24, 0.23, 0.26, 0.3)]


## Volcano: PixelLab-drawn mountain of dark rock slabs with glowing lava between them (`volcano_sprite.gdshader`),
## animated with two PixelLab clips. Rising, a low mound slides up out of the ground (clipped at the ground line)
## and the rise clip grows it into the peak; standing, the idle clip keeps lava flowing and the crater bubbling;
## sinking plays the rise backwards and drops it underground. `erupting` fans flames out of the crater and `heat`
## cools the lava.
class Volcano:
	extends Node2D

	const RISE_STRIP := preload("res://assets/pixellab/volcano/volcano_rise.png")
	const IDLE_STRIP := preload("res://assets/pixellab/volcano/volcano_idle.png")
	const SH := preload("res://shaders/volcano_sprite.gdshader")
	const FRAME := 168
	const SCALE := 1.4
	const IDLE_FPS := 8.0
	## Share of the rise spent sliding the mound up out of the ground before the peak starts growing.
	const EMERGE := 0.25
	## Sprite rows (px from the top): where the middle of the mountain's base meets the ground, its lowest pixel, and
	## the top of the mound in the first rise frame.
	const BASE_Y := 118.0
	const BOTTOM_Y := 160.0
	const MOUND_TOP := 96.0
	## Crater mouth in sprite px.
	const CRATER := Vector2(82, 37)

	var rise := 0.0
	var heat := 1.0
	var sink := 0.0
	var erupting := 0.0
	var lights: LightField
	var ground_pos := Vector2.ZERO
	var _mat: ShaderMaterial
	var _time := 0.0
	var _rise_frames := 1
	var _idle_frames := 1

	func _ready() -> void:
		_rise_frames = int(RISE_STRIP.get_width() / float(FRAME))
		_idle_frames = int(IDLE_STRIP.get_width() / float(FRAME))
		_mat = ShaderMaterial.new()
		_mat.shader = SH
		_mat.set_shader_parameter(&"clip_y", (BOTTOM_Y - BASE_Y) * SCALE)
		material = _mat

	func _process(delta: float) -> void:
		var t__ := BPX69.begin()
		_process__raw(delta)
		BPX69.add(&"p:cinderfall_barrage/in", t__)


	func _process__raw(delta: float) -> void:
		_time += delta
		_mat.set_shader_parameter(&"u_time", _time)
		_mat.set_shader_parameter(&"heat", heat)
		# The dark rock only dims a little with the scene, so its slabs still read against the lava.
		_mat.set_shader_parameter(&"ambient", lerpf(0.8, 1.0, lights.ambient) if lights else 1.0)
		queue_redraw()

	## How grown the volcano is: 0 underground, 1 standing. Rising grows it, sinking shrinks it again.
	func _grown() -> float:
		return clampf(rise, 0.0, 1.0) * (1.0 - clampf(sink, 0.0, 1.0))

	## How far below its resting place the sprite is drawn while the mound slides up out of (or back into) the ground.
	func _drop() -> float:
		var g := _grown()
		return 0.0 if g >= EMERGE else (1.0 - g / EMERGE) * (BOTTOM_Y - MOUND_TOP + 4.0) * SCALE

	func _draw() -> void:
		var t__ := BPX69.begin()
		_draw__raw()
		BPX69.add(&"d:cinderfall_barrage/in", t__)
		BPX69.count(&"nd:cinderfall_barrage/in")


	func _draw__raw() -> void:
		var g := _grown()
		if g <= 0.001:
			return
		var tex: Texture2D = RISE_STRIP
		var frame := 0
		if rise >= 1.0 and sink <= 0.0:
			tex = IDLE_STRIP
			frame = int(_time * IDLE_FPS) % maxi(_idle_frames - 1, 1)
		elif g > EMERGE:
			frame = int(round((g - EMERGE) / (1.0 - EMERGE) * (_rise_frames - 1)))
		var size := Vector2(FRAME, FRAME) * SCALE
		var moving := rise < 1.0 or sink > 0.0
		var shake := Vector2(sin(_time * 53.0), cos(_time * 41.0)) * 1.5 if moving else Vector2.ZERO
		var dest := Rect2((Vector2(-size.x * 0.5, -BASE_Y * SCALE + _drop()) + shake).round(), size)
		draw_texture_rect_region(tex, dest, Rect2(frame * FRAME, 0, FRAME, FRAME))
		_draw_flames()

	## Flames licking up out of the crater while it erupts.
	func _draw_flames() -> void:
		if erupting <= 0.01:
			return
		var top := crater_top() - position
		for k in 7:
			var x := (k / 6.0 - 0.5) * 26.0
			var f := 0.6 + 0.4 * sin(_time * 17.0 + k * 2.1)
			var tall := (20.0 + 30.0 * f) * erupting * (1.0 - absf(x) / 26.0)
			var base := top + Vector2(x, 0)
			var lean := sin(_time * 5.0 + k) * 4.0
			draw_colored_polygon(PackedVector2Array([base + Vector2(-5, 0), base + Vector2(lean, -tall), base + Vector2(5, 0)]),
				Color(1.0, 0.45, 0.1, 0.9))
			draw_colored_polygon(PackedVector2Array([base + Vector2(-2.5, 0), base + Vector2(lean * 0.6, -tall * 0.6),
				base + Vector2(2.5, 0)]), Color(1.0, 0.86, 0.45))

	func crater_top() -> Vector2:
		return position + Vector2((CRATER.x - FRAME * 0.5) * SCALE, (CRATER.y - BASE_Y) * SCALE + _drop())


## The molten pool of the level 5 twist: the decal and the light it keeps burning on the ground at the cast point. Flickers
## the light; `fade` (tweened over the last second) dims it.
class LavaPool:
	extends Node2D

	var light: QuadFx
	var fade := 1.0
	var _time := 0.0

	func _process(delta: float) -> void:
		var t__ := BPX69.begin()
		_process__raw(delta)
		BPX69.add(&"p:cinderfall_barrage/in", t__)


	func _process__raw(delta: float) -> void:
		_time += delta
		if light != null and is_instance_valid(light):
			light.set_param("intensity", fade * (0.8 + 0.2 * sin(_time * 9.0)))


## Flaming boulder: dark cracked rock glowing through molten seams, wrapped in fire that streams into a long tail.
class FireStone:
	extends Node2D

	var size := 20.0
	var dir := Vector2(0, 1)
	var seed := 0.0
	var _time := 0.0
	var _rock := PackedVector2Array()

	func _ready() -> void:
		for k in 9:
			var a := seed + TAU * k / 9.0
			_rock.append(Vector2(cos(a), sin(a) * 0.85) * size * (0.75 + 0.25 * fposmod(sin(seed * 7.0 + k * 1.3) * 91.7, 1.0)))

	func _process(delta: float) -> void:
		var t__ := BPX69.begin()
		_process__raw(delta)
		BPX69.add(&"p:cinderfall_barrage/in", t__)


	func _process__raw(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var t__ := BPX69.begin()
		_draw__raw()
		BPX69.add(&"d:cinderfall_barrage/in", t__)
		BPX69.count(&"nd:cinderfall_barrage/in")


	func _draw__raw() -> void:
		var fwd := dir.normalized()
		var back := -fwd
		var side := back.orthogonal()
		# Flame tail: outer red, orange body, yellow core; long, tapering and flickering.
		for layer in 3:
			var width: float = size * [1.35, 1.0, 0.6][layer]
			var length: float = minf(size * 7.0, 140.0) * [1.0, 0.76, 0.47][layer]
			var col: Color = [Color(0.85, 0.18, 0.05, 0.75), Color(1.0, 0.45, 0.1, 0.9), Color(1.0, 0.85, 0.4, 1.0)][layer]
			var steps := 8
			var left := PackedVector2Array()
			var right := PackedVector2Array()
			for k in steps + 1:
				var f := float(k) / steps
				var wob := sin(_time * 35.0 + k * 1.9 + layer) * size * 0.2 * f
				var mid := back * length * f + side * wob
				left.append(mid + side * width * (1.0 - f))
				right.append(mid - side * width * (1.0 - f))
			# Quad strip: never self-intersects even while the tail wobbles.
			for k in steps:
				draw_primitive(PackedVector2Array([left[k], left[k + 1], right[k + 1], right[k]]),
					PackedColorArray([col, col, col, col]), PackedVector2Array())
		# Fire wrapping the rock, swelling behind it.
		for layer in 2:
			var col: Color = [Color(1.0, 0.42, 0.1, 0.9), Color(1.0, 0.78, 0.32)][layer]
			for k in 4:
				var r: float = size * [1.3, 1.1, 0.85, 0.6][k] * (1.0 if layer == 0 else 0.72)
				r *= 1.0 + 0.1 * sin(_time * 28.0 + k * 1.7 + layer)
				draw_circle(back * size * 0.45 * k, r, col)
		# Rock with a face lit by the fire, and glowing seams.
		var rock := PackedVector2Array()
		for p in _rock:
			rock.append(p.rotated(_time * 2.5))
		draw_colored_polygon(rock, Color("2a1e1c"))
		var lit := PackedVector2Array()
		for p in rock:
			lit.append(p * 0.62 + fwd * size * 0.18)
		draw_colored_polygon(lit, Color("4c3830"))
		# Glowing seams: two bent cracks running in from the edge, off to either side of the middle.
		for k in [1, 5]:
			var a: Vector2 = rock[k] * 0.92
			var m: Vector2 = rock[k] * 0.5 + rock[(k + 3) % 9] * 0.15
			var e: Vector2 = rock[(k + 2) % 9] * 0.45
			draw_polyline(PackedVector2Array([a, m, e]), Color("ff8a2a"), 2.0 if size >= 18.0 else -1.0)
			draw_polyline(PackedVector2Array([a, m, e]), Color("ffd070"), -1.0)


var _center_px := Vector2.ZERO
var _sigil: SigilRune
var _volcano: Volcano
var _cracks: CrackNet
var _glow: QuadFx
## Drawn just behind the volcano (its child, positioned from the volcano's foot): what the crater throws out rises
## from behind its rim instead of covering the mountain, while still drawing above buildings.
var _behind: Node2D
var _plume: PixelParticles
var _lava_voice: Node
var _quake := 0.0
## This cast's stone count and rain radius: the ability level's (PowerBook.stat()), the consts at level 1.
var lv_stones := STONES
var lv_radius := RADIUS
## The Lava Pool (level 5): whether it is burning now and until when (effect clock).
var pool_open := false
var pool_until := 0.0
var _pool_kill_in := 0.0
var _pool_fire_in := 0.0


func _build() -> void:
	lv_stones = int(PowerBook.stat(extra, "cinder", "STONES", STONES))
	lv_radius = float(PowerBook.stat(extra, "cinder", "RADIUS", RADIUS))
	duration = T_END
	if PowerBook.twist_at(extra, "cinder"):
		# The pool burns on after the volcano has sunk; the slots unlock as at every level.
		duration = T_SINK + LAVA_TIME + 1.0
		busy = T_END
	_center_px = Iso.ground_to_screen(origin)

	_sigil = Set2Parts.sigil(self, origin, 3.2, Color("ff5a22"), "magma")
	var outer := FxParts.rings(self, origin, lv_radius, Color("ff5a2a"), 2, 22.0)
	outer.z_index = 8
	outer.set_param("crosshair", 0.0)
	outer.set_param("fill", 0.06)
	outer.tween_param("reveal", 0.0, 1.0, 0.8, 0.0, Tween.TRANS_CUBIC, Tween.EASE_OUT)
	outer.tween_param("alpha", 1.0, 0.0, 0.6, T_BARRAGE_END)
	var glow := FxParts.ground_light(self, origin, 3.4, LAVA_LIGHT, 0.0)
	glow.tween_param("intensity", 0.0, 1.0, T_RISE)
	glow.tween_param("intensity", 1.0, 0.35, 2.0, T_ERUPT)
	glow.tween_param("intensity", 0.35, 0.0, 1.5, T_SINK)
	ctx.impact.dim(0.5, 1.0)
	ctx.play(&"cf_rumble", origin)
	_quake = 0.25
	# The earth warns: glowing cracks spread out under the sigil.
	_cracks = CrackNet.new()
	_cracks.place(origin)
	_cracks.z_index = 7
	_cracks.heat = 0.7
	_cracks.hot = 0.3
	_cracks.redraw_every = 0.1
	_cracks.star = false
	_cracks.build_radial(ctx.rng, 10, 3.6, ctx.rng.randf() * TAU, 0.85, 6, 0.22, Vector2i(2, 3))
	track(_cracks, ctx.ground)
	var spread := create_tween()
	spread.tween_interval(0.3)
	spread.tween_property(_cracks, "progress", 1.0, T_RISE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	at(T_RISE, _rise)
	at(T_ERUPT, _erupt)
	_schedule_barrage()
	at(T_SINK, _sink)


func _fx_process(delta: float) -> void:
	if _quake > 0.0:
		ctx.shake.add_trauma(_quake * delta * 2.0)
		ctx.env.shake_radius(origin, lv_radius, _quake * 4.0)
	# Nothing survives inside the standing volcano: whatever wanders into its foot is burned and thrown back out.
	if _volcano != null and is_instance_valid(_volcano) and _volcano.rise > 0.0 and _volcano.sink < 0.9:
		for e in ctx.field.in_radius(origin, VOLCANO_RADIUS + 0.3):
			ctx.field.kill(e, &"cinder", origin)
	if pool_open:
		_tend_pool(delta)


func _rise() -> void:
	ctx.play(&"cf_rise", origin)
	_quake = 1.0
	create_tween().tween_property(_sigil, "alpha", 0.0, 0.6)
	create_tween().tween_property(_cracks, "heat", 1.0, 0.4)
	_volcano = Volcano.new()
	_volcano.lights = ctx.lights
	_volcano.ground_pos = origin
	_volcano.position = _center_px
	# Above buildings and castle walls like the other titans, sorted with the smoke of the impacts round it.
	track(_volcano, stand_layer())
	create_tween().tween_property(_volcano, "rise", 1.0, RISE_TIME).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	# Molten glow on the ground round the foot of the mountain (on the ground only, so the rock stays dark).
	_glow = FxParts.ground_light(self, origin, VOLCANO_RADIUS * 1.8, LAVA_LIGHT, 0.0)
	_glow.tween_param("intensity", 0.0, 0.9, RISE_TIME)
	var ring := FxParts.shockwave(self, origin, 3.4, FxParts.DUST_RING)
	ring.set_param("thickness", 0.14)
	ring.tween_param("progress", 0.1, 1.0, 0.8, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	ring.tween_param("fade", 1.0, 0.0, 0.4, 0.5)
	ring.life = 0.95
	var crater := FxParts.decal(self, origin, VOLCANO_RADIUS * 1.5, Color("ff6a1a"), Color("ffd27a"))
	crater.z_index = 1
	crater.tween_param("heat", 1.0, 0.3, 6.0)
	crater.tween_param("fade", 1.0, 0.0, 1.2, duration - t - 1.3)
	_behind = Node2D.new()
	_behind.show_behind_parent = true
	_volcano.add_child(_behind)
	# Rock and dust tearing loose round the foot of the mountain as it shoulders up.
	for k in 3:
		at(t + k * 0.3, _rise_burst)
	at(t + RISE_TIME, func(): _quake = 0.2)
	_break_through()


## The ground bursts open where the volcano breaks through: a flash and hitstop, a fire blast with light spikes, a
## fiery shockwave racing out across the footprint, fireballs, flying rock and sparks. Every enemy inside the
## footprint dies, every structure it touches is smashed, and the ones just outside are thrown back.
func _break_through() -> void:
	ctx.impact.impact_frame(0.05, ctx.impact.focus_of(_center_px), Color(1.0, 0.85, 0.6), Color(0.15, 0.03, 0.0))
	ctx.impact.hitstop(0.08)
	ctx.impact.aberration(3.0, 0.4)
	ctx.flash.call(Color(1.0, 0.6, 0.3, 0.35), 0.3)
	ctx.shake.add_trauma(1.0)
	ctx.shake.kick(Vector2(0, -8))
	var blast := FxParts.bloom(self, _center_px + Vector2(0, -16), 110.0, LAVA_LIGHT, 1.5, 0.8)
	blast.tween_param("intensity", 1.5, 0.0, 0.6, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	blast.life = 0.62
	var spikes := FxParts.screen_rays(self, _center_px + Vector2(0, -10), 170.0, Color(1.0, 0.62, 0.25), 32.0, 0.8)
	spikes.set_param("inner", 0.08)
	spikes.tween_param("intensity", 2.0, 0.0, 0.5, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	spikes.life = 0.52
	var fire_ring := FxParts.shockwave(self, origin, VOLCANO_RADIUS + 1.2, FxParts.FIRE)
	fire_ring.z_index = 9
	fire_ring.set_param("thickness", 0.18)
	fire_ring.tween_param("progress", 0.05, 1.0, 0.45, 0.0, Tween.TRANS_EXPO, Tween.EASE_OUT)
	fire_ring.tween_param("fade", 1.0, 0.0, 0.3, 0.2)
	fire_ring.life = 0.55
	var fireball := FxParts.particles(self, ctx.overhead, _center_px, PixelParticles.Shape.PUFF, FxParts.FIRE_LIFE)
	fireball.drag = 1.8
	fireball.burst(34, {
		"radius": 18.0, "dir": PixelParticles.Dir.OUTWARD, "speed": Vector2(80, 230), "alt": Vector2(0, 10),
		"alt_speed": Vector2(40, 170), "life": Vector2(0.35, 0.75), "size": Vector2(4, 8), "size_end_mul": 1.5,
	})
	FxParts.debris(self, _center_px, 36, 22.0, Vector2(120, 320), FxParts.HOT_ROCK, Vector2(3.0, 7.0), true)
	FxParts.sparks(self, ctx.overhead, _center_px, 70, FxParts.FIRE_LIFE, Vector2(120, 360), Vector2(80, 320))
	for e in ctx.field.in_radius(origin, VOLCANO_RADIUS + 0.3):
		ctx.field.kill(e, &"stone", origin)
	ctx.field.knock_from(origin, VOLCANO_RADIUS + 0.3, VOLCANO_RADIUS + 2.5, 7.0)
	ctx.env.damage_radius(origin, VOLCANO_RADIUS + 0.3, 99999.0, &"stone")


## Rocks and dust bursting out round the rim of the volcano's base, thrown outward; the far side of the rim goes
## behind the mountain so none of it covers its face.
func _rise_burst() -> void:
	for i in 9:
		var a := TAU * (i + ctx.rng.randf()) / 9.0
		var sp := Iso.ground_to_screen(origin + Vector2.from_angle(a) * VOLCANO_RADIUS * 0.95)
		var off := sp - _center_px
		var out_angle := atan2(off.y * 2.0, off.x)
		var far := off.y < 0.0
		var layer: Node = _behind if far else ctx.overhead
		var at_pos := off if far else sp
		var rocks := FxParts.particles(self, layer, at_pos, PixelParticles.Shape.CHUNK, FxParts.HOT_ROCK)
		rocks.gravity = 420.0
		rocks.bounce = true
		rocks.drag = 0.6
		rocks.shadows = true
		rocks.burst(3, {
			"radius": 6.0, "speed": Vector2(60, 160), "angle": Vector2(out_angle - 0.5, out_angle + 0.5),
			"alt": Vector2(0, 6), "alt_speed": Vector2(60, 200), "life": Vector2(0.8, 1.6), "size": Vector2(2.5, 5.0),
		})
		var dust := FxParts.particles(self, layer, at_pos, PixelParticles.Shape.PUFF, Set2Parts.DUST_CLOUD)
		dust.drag = 1.2
		dust.burst(2, {
			"radius": 8.0, "speed": Vector2(20, 50), "angle": Vector2(out_angle - 0.6, out_angle + 0.6),
			"alt": Vector2(0, 6), "alt_speed": Vector2(8, 24), "life": Vector2(0.8, 1.4), "size": Vector2(4, 7),
			"size_end_mul": 1.6,
		})


func _erupt() -> void:
	ctx.play(&"cf_erupt", origin)
	ctx.impact.impact_frame(0.05, ctx.impact.focus_of(_volcano.crater_top()), Color(1.0, 0.9, 0.7), Color(0.12, 0.02, 0.0))
	ctx.impact.hitstop(0.07)
	ctx.impact.aberration(3.0, 0.4)
	ctx.flash.call(Color(1.0, 0.7, 0.35, 0.4), 0.3)
	ctx.shake.add_trauma(0.9)
	ctx.shake.kick(Vector2(0, -7))
	var tw := create_tween()
	tw.tween_property(_volcano, "erupting", 1.0, 0.15)
	tw.tween_interval(T_BARRAGE_END - T_ERUPT)
	tw.tween_property(_volcano, "erupting", 0.0, 1.0)
	var top := _volcano.crater_top()
	var bloom := FxParts.bloom(self, top, 55.0, LAVA_LIGHT, 0.8, 0.9)
	bloom.tween_param("intensity", 0.8, 0.0, 0.5, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	bloom.life = 0.52
	var rays := FxParts.screen_rays(self, top + Vector2(0, -20), 120.0, Color(1.0, 0.72, 0.38), 30.0, 1.0)
	rays.set_param("inner", 0.2)
	rays.tween_param("intensity", 1.0, 0.0, 0.5)
	rays.life = 0.55
	# Behind the volcano, so it all rises out of the crater instead of covering the mountain: a lava fountain, a
	# spray of hot rock and giant fire stones hurled into the sky.
	var local_top := top - _volcano.position
	var fountain := FxParts.emitter(self, _behind, local_top, PixelParticles.Shape.SQUARE, FxParts.FIRE_LIFE, 170.0, 1.2, {
		"radius": 8.0, "speed": Vector2(20, 120), "alt_speed": Vector2(140, 340), "life": Vector2(0.5, 1.0),
		"size": Vector2(1, 3),
	})
	fountain.gravity = 380.0
	var rocks := FxParts.particles(self, _behind, local_top, PixelParticles.Shape.CHUNK, FxParts.HOT_ROCK)
	rocks.gravity = 420.0
	rocks.drag = 0.6
	rocks.burst(55, {
		"radius": 10.0, "speed": Vector2(50, 230), "alt": Vector2(0, 6), "alt_speed": Vector2(120, 320),
		"life": Vector2(1.2, 2.2), "size": Vector2(2.5, 6.5), "dir": PixelParticles.Dir.OUTWARD,
	})
	for i in 5:
		var s := FireStone.new()
		s.size = ctx.rng.randf_range(22.0, 30.0)
		s.seed = ctx.rng.randf() * 10.0
		s.dir = Vector2(ctx.rng.randf_range(-0.55, 0.55), -1.0)
		s.position = local_top
		track(s, _behind)
		var fly := s.create_tween()
		fly.tween_interval(i * 0.08)
		fly.tween_property(s, "position", local_top + Vector2(s.dir.x * 280.0, -420.0), 0.75) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fly.tween_callback(s.queue_free)
	# Ash plume rising from behind the summit.
	_plume = FxParts.emitter(self, _behind, local_top, PixelParticles.Shape.PUFF, ASH_SMOKE, 30.0, duration - t - 2.0, {
		"radius": 16.0, "speed": Vector2(4, 18), "alt": Vector2(0, 8), "alt_speed": Vector2(50, 110),
		"life": Vector2(1.8, 3.0), "size": Vector2(6, 10), "size_end_mul": 1.8,
	})
	_plume.drag = 0.4
	_plume.underglow = Color("ff5a1a")
	_plume.underglow_life = 0.35
	_lava_voice = ctx.play(&"cf_lava", origin, -6.0)


func _schedule_barrage() -> void:
	var placed: Array[Vector2] = []
	var misses := 0
	while placed.size() < lv_stones and misses < 800:
		var a := ctx.rng.randf() * TAU
		var d := lerpf(VOLCANO_RADIUS + 0.6, lv_radius, sqrt(ctx.rng.randf()))
		var g := origin + Vector2.RIGHT.rotated(a) * d
		var ok := true
		for q in placed:
			if q.distance_to(g) < 1.1:
				ok = false
				break
		if ok:
			placed.append(g)
			misses = 0
		else:
			misses += 1
	for i in placed.size():
		var when := lerpf(T_BARRAGE, T_BARRAGE_END - 0.5, float(i) / placed.size()) + ctx.rng.randf_range(-0.08, 0.08)
		at(when, _drop_stone.bind(placed[i]))


func _drop_stone(g: Vector2) -> void:
	var target := Iso.ground_to_screen(g)
	var side := signf(target.x - _center_px.x)
	if side == 0.0:
		side = 1.0
	var start := target + Vector2(-side * ctx.rng.randf_range(90, 170), -ctx.rng.randf_range(280, 340))
	var s := FireStone.new()
	s.size = ctx.rng.randf_range(17.0, 25.0)
	s.seed = ctx.rng.randf() * 10.0
	s.dir = (target - start).normalized()
	s.position = start
	track(s, ctx.overhead)
	if ctx.rng.randf() < 0.5:
		ctx.play(&"cf_fall", g, -8.0)
	var fall := 0.5
	var tw := s.create_tween()
	tw.tween_property(s, "position", target, fall).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		s.queue_free()
		_stone_impact(g))
	# Ash smoke and embers streaming off the falling stone.
	var trail := FxParts.emitter(self, ctx.overhead_back, Vector2.ZERO, PixelParticles.Shape.PUFF, ASH_SMOKE, 36.0, fall, {
		"radius": 4.0, "speed": Vector2(2, 10), "alt_speed": Vector2(4, 14), "life": Vector2(0.6, 1.1),
		"size": Vector2(3, 5), "size_end_mul": 2.0,
	})
	var embers := FxParts.emitter(self, ctx.overhead, Vector2.ZERO, PixelParticles.Shape.SQUARE, FxParts.EMBER_LIFE, 50.0, fall, {
		"radius": 6.0, "speed": Vector2(10, 40), "alt_speed": Vector2(-10, 20), "life": Vector2(0.3, 0.6),
		"size": Vector2(1, 2),
	})
	var follow := func(k: float) -> void:
		var p: Vector2 = start.lerp(target, k * k)
		trail.spec["offset"] = p
		embers.spec["offset"] = p
	create_tween().tween_method(follow, 0.0, 1.0, fall)


func _stone_impact(g: Vector2) -> void:
	var sp := Iso.ground_to_screen(g)
	ctx.play(&"cf_impact", g, -2.0)
	ctx.shake.add_trauma(0.25)
	# Spiky burst of fire: flame spikes, a flash, fireball puffs rolling out and flaming shrapnel.
	var burst := FxParts.screen_rays(self, sp + Vector2(0, -6), 72.0, Color(1.0, 0.6, 0.22), 22.0, 0.75)
	burst.set_param("inner", 0.05)
	burst.tween_param("intensity", 1.9, 0.0, 0.4, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	burst.life = 0.42
	var flash := FxParts.bloom(self, sp + Vector2(0, -10), 50.0, LAVA_LIGHT, 1.4, 0.8)
	flash.tween_param("intensity", 1.4, 0.0, 0.4)
	flash.life = 0.42
	var fire := FxParts.particles(self, ctx.overhead, sp, PixelParticles.Shape.PUFF, FxParts.FIRE_LIFE)
	fire.drag = 2.2
	fire.burst(16, {
		"radius": 8.0, "dir": PixelParticles.Dir.OUTWARD, "speed": Vector2(40, 130), "alt": Vector2(0, 8),
		"alt_speed": Vector2(30, 110), "life": Vector2(0.3, 0.6), "size": Vector2(3, 6), "size_end_mul": 1.5,
	})
	FxParts.sparks(self, ctx.overhead, sp, 26, FxParts.FIRE_LIFE, Vector2(70, 240), Vector2(60, 280))
	FxParts.debris(self, sp, 12, 5.0, Vector2(50, 180), FxParts.HOT_ROCK, Vector2(2.0, 5.0), true)
	var ring := FxParts.shockwave(self, g, 1.5, FxParts.FIRE)
	ring.set_param("thickness", 0.16)
	ring.tween_param("progress", 0.05, 1.0, 0.3, 0.0, Tween.TRANS_EXPO, Tween.EASE_OUT)
	ring.tween_param("fade", 1.0, 0.0, 0.2, 0.15)
	ring.life = 0.4
	var light := FxParts.ground_light(self, g, 1.8, LAVA_LIGHT)
	# Short-lived: every live light is sampled by each enemy and building per frame.
	light.tween_param("intensity", 1.3, 0.0, 1.0, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	light.life = 1.05
	# Scorched crater with a glowing lava pool and cracks, flames licking up and a thin smoke column.
	var scorch := FxParts.decal(self, g, 1.05, Color("ff6a1a"), Color("ffd27a"), Color(0.08, 0.05, 0.04, 0.75))
	scorch.tween_param("heat", 1.0, 0.25, 2.0)
	scorch.tween_param("fade", 1.0, 0.0, 1.2, duration - t - 1.3)
	var pool := FxParts.decal(self, g, 0.42, Color("ffb040"), Color("fff0b8"), Color(1.0, 0.52, 0.12, 0.95))
	pool.z_index = 2
	pool.tween_param("heat", 1.0, 0.6, 3.0)
	pool.tween_param("fade", 1.0, 0.0, 1.2, duration - t - 1.3)
	var cracks := CrackNet.new()
	cracks.place(g)
	cracks.z_index = 7
	cracks.redraw_every = 0.15
	cracks.build_radial(ctx.rng, 5, 1.3, ctx.rng.randf() * TAU, 0.6, 2, 0.15, Vector2i(1, 1))
	track(cracks, ctx.ground)
	cracks.create_tween().tween_property(cracks, "progress", 1.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var cool := cracks.create_tween()
	cool.tween_property(cracks, "hot", 0.0, 0.5)
	cool.parallel().tween_property(cracks, "heat", 0.75, 2.5)
	cool.tween_interval(maxf(duration - t - 4.3, 0.1))
	cool.tween_property(cracks, "fade", 0.0, 1.0)
	FxParts.emitter(self, ctx.overhead, sp, PixelParticles.Shape.PUFF, FxParts.FIRE_LIFE, 12.0, maxf(duration - t - 1.0, 1.5), {
		"radius": 6.0, "speed": Vector2(0, 6), "alt_speed": Vector2(16, 44), "life": Vector2(0.3, 0.6),
		"size": Vector2(1.5, 3.5), "size_end_mul": 0.3,
	})
	FxParts.smoke(self, sp, 6.0, 5.0, duration - t - 2.5, Vector2(14, 32), Vector2(3, 6), Vector2(1.4, 2.2), Color(0, 0, 0, 0),
		ASH_SMOKE, stand_layer())
	for e in ctx.field.in_radius(g, STONE_KILL):
		ctx.field.kill(e, &"cinder", g)
	ctx.field.knock_from(g, STONE_KILL, 1.8, 4.5)
	ctx.env.damage_radius(g, 1.1, 70.0, &"cinder")


func _sink() -> void:
	if PowerBook.twist_at(extra, "cinder"):
		_open_pool()
	_quake = 0.3
	ctx.play(&"cf_rise", origin, -8.0)
	create_tween().tween_property(_volcano, "heat", 0.35, 1.2)
	var tw := create_tween()
	tw.tween_property(_volcano, "sink", 1.0, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): _quake = 0.0)
	if is_instance_valid(_glow):
		_glow.tween_param("intensity", 0.9, 0.0, 1.4)
	# The ground cracks cool to embers and fade out at the end.
	var cool := create_tween()
	cool.tween_property(_cracks, "heat", 0.6, 1.4)
	cool.tween_interval(maxf(duration - T_SINK - 2.6, 0.1))
	cool.tween_property(_cracks, "fade", 0.0, 1.0)
	FxParts.smoke(self, _center_px, FxParts.PX_PER_UNIT_MAJOR * 1.5, 18.0, 1.6, Vector2(15, 40), Vector2(5, 9),
		Vector2(1.2, 2.2), Color(0, 0, 0, 0), Set2Parts.DUST_CLOUD)
	# Smoking crater left behind: a molten pool and a column of ash smoke.
	var pool := FxParts.decal(self, origin, 0.9, Color("ffb040"), Color("fff0b8"), Color(1.0, 0.5, 0.12, 0.95))
	pool.z_index = 2
	pool.tween_param("fade", 0.0, 1.0, 1.2)
	pool.tween_param("heat", 1.0, 0.5, 2.5)
	pool.tween_param("fade", 1.0, 0.0, 1.0, duration - t - 1.2)
	FxParts.smoke(self, _center_px, 14.0, 12.0, duration - t - 1.4, Vector2(30, 70), Vector2(5, 9), Vector2(1.6, 2.6),
		Color("ff5a1a"), ASH_SMOKE)
	var haze := FxParts.heat_haze(self, _center_px, 110.0, 1.6)
	haze.tween_param("strength", 1.6, 0.0, 1.5, 1.2)
	haze.life = 2.8
	FxParts.emitter(self, ctx.overhead, _center_px, PixelParticles.Shape.SQUARE, FxParts.EMBER_LIFE, 30.0, duration - t - 0.6, {
		"radius": FxParts.particle_radius(lv_radius * 0.8), "alt": Vector2(0, 6), "alt_speed": Vector2(12, 40),
		"speed": Vector2(0, 10), "life": Vector2(0.6, 1.4), "size": Vector2(1, 1),
	})
	at(T_END - 1.3, func():
		ctx.fade_out(_lava_voice, 1.2)
		ctx.impact.dim(0.0, 0.6))


## Level 5: the crater stays molten. The first kill sweep and the first ignition come with the next step of the effect.
func _open_pool() -> void:
	pool_open = true
	pool_until = t + LAVA_TIME
	_pool_kill_in = 0.0
	_pool_fire_in = 0.0
	if not DominionParts.staged(self):
		return
	var pool := LavaPool.new()
	track(pool, ctx.ground)
	var decal := FxParts.decal(self, origin, LAVA_R, Color("ffb040"), Color("fff0b8"), Color(1.0, 0.5, 0.12, 0.95))
	decal.z_index = 3
	decal.tween_param("fade", 0.0, 1.0, 0.6)
	decal.tween_param("heat", 1.0, 0.7, LAVA_TIME - 1.0)
	decal.tween_param("fade", 1.0, 0.0, 1.0, LAVA_TIME - 1.0)
	var light := FxParts.ground_light(self, origin, LAVA_R * 2.2, LAVA_LIGHT, 0.0)
	pool.light = light
	pool.fade = 0.0
	create_tween().tween_property(pool, "fade", 1.0, 0.6)
	create_tween().tween_property(pool, "fade", 0.0, 1.0).set_delay(LAVA_TIME - 1.0)


## Every LAVA_TICK: whoever is in the pool dies. Every LAVA_IGNITE_EVERY: what burns beside it is set alight.
func _tend_pool(delta: float) -> void:
	if t >= pool_until:
		pool_open = false
		return
	_pool_kill_in -= delta
	if _pool_kill_in <= 0.0:
		_pool_kill_in = LAVA_TICK
		for e in ctx.field.in_radius(origin, LAVA_R):
			var p := e as Person
			if p != null and p.inside:
				continue
			ctx.field.kill(e, &"cinder", origin)
	_pool_fire_in -= delta
	if _pool_fire_in <= 0.0:
		_pool_fire_in = LAVA_IGNITE_EVERY
		for s in ctx.env.near(origin, LAVA_SIDE):
			if not is_instance_valid(s) or s.destroyed or not FireManager.burns(s) or s.distance_to(origin) > LAVA_SIDE:
				continue
			if ctx.crowd != null:
				if not ctx.crowd.fires.is_burning(s):
					ctx.crowd.fires.ignite(s, LAVA_FIRE_LEVEL)
			else:
				# No town to keep the fire: the heat itself is fire's blow.
				s.damage(1.0, origin, &"fire")
