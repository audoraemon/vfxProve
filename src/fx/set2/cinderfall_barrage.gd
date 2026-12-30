extends FxTimeline
## Cinderfall Barrage: a quake and glowing cracks in the ground -> a colossal volcano (tools/dev/fx_sheets/volcano.py) thrusts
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


## Volcano: a mountain of dark rock with lava running down its gullies, baked from land of its own (tools/dev/fx_sheets/volcano.py): pictures of
## it growing, then a loop of the lava while it stands; sinking plays the growing backwards. The lava is a picture apart, so it keeps its own light
## while the rock dims with the scene, and `heat` cools it. `erupting` lets fire out of the crater.
class Volcano:
	extends Node2D

	const SHEET := "res://assets/fx/volcano.png"
	const PLACES := "res://assets/fx/volcano.json"
	const FLOW_FPS := 7.0
	const FLAME_FPS := 11.0
	const CRUST := Color(0.34, 0.20, 0.17)

	static var sheet: Texture2D
	static var places := {}

	var rise := 0.0
	var heat := 1.0
	var sink := 0.0
	var erupting := 0.0
	var lights: LightField
	var ground_pos := Vector2.ZERO
	var _time := 0.0

	static func ready() -> void:
		if sheet == null:
			places = JSON.parse_string(FileAccess.get_file_as_string(PLACES))
			sheet = load(SHEET)

	func _ready() -> void:
		ready()
		position = position.round()

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	## How grown the volcano is: 0 underground, 1 standing. Rising grows it, sinking shrinks it again.
	func _grown() -> float:
		return clampf(rise, 0.0, 1.0) * (1.0 - clampf(sink, 0.0, 1.0))

	func _draw() -> void:
		var g := _grown()
		if g <= 0.001:
			return
		var rises: int = places.rises
		var frame := clampi(ceili(g * rises) - 1, 0, rises - 1)
		var moving := rise < 1.0 or sink > 0.0
		if not moving:
			frame = rises - 1 + int(_time * FLOW_FPS) % int(places.flows)
		var cell := Vector2(places.cell[0], places.cell[1])
		var from := Vector2(frame % int(places.across), frame / int(places.across)) * cell
		var shake := (Vector2(sin(_time * 53.0), cos(_time * 41.0)) * 1.5).round() if moving else Vector2.ZERO
		var dest := Rect2(shake - Vector2(places.foot[0], places.foot[1]), cell)
		if erupting > 0.01:
			_draw_flames(false)
		# The dark rock only dims a little with the scene, so it still reads against the lava.
		var day := lerpf(0.72, 1.0, lights.ambient) if lights else 1.0
		draw_texture_rect_region(sheet, dest, Rect2(from, cell), Color(day, day, day))
		draw_texture_rect_region(sheet, dest, Rect2(from + Vector2(0, places.lava_down), cell), CRUST.lerp(Color.WHITE, smoothstep(0.2, 1.0, heat)))
		if erupting > 0.01:
			_draw_flames(true)

	## Fire standing in the crater while it erupts: tall behind the broken rim, low in front.
	func _draw_flames(front: bool) -> void:
		var top := crater_top() - position
		for k in 3 if front else 4:
			var tall := (20.0 if front else 44.0) * erupting * (0.8 + 0.2 * sin(_time * 3.1 + k * 2.1))
			if tall < 6.0:
				continue
			var frames := FireArt.frames_of("flames", tall, k * 0.27)
			var x := (k - (1.0 if front else 1.5)) * (13.0 if front else 11.0)
			FireArt.draw(self, frames[(int(_time * FLAME_FPS) + k * 3) % frames.size()], (top + Vector2(x, 12.0 if front else 6.0)).round())

	func crater_top() -> Vector2:
		ready()
		return position + Vector2(0, float(places.mouth) * clampf(_grown(), 0.1, 1.0))


## The molten pool of the level 5 twist: the decal and the light it keeps burning on the ground at the cast point. Flickers
## the light; `fade` (tweened over the last second) dims it.
class LavaPool:
	extends Node2D

	var light: QuadFx
	var fade := 1.0
	var _time := 0.0

	func _process(delta: float) -> void:
		_time += delta
		if light != null and is_instance_valid(light):
			light.set_param("intensity", fade * (0.8 + 0.2 * sin(_time * 9.0)))


## Flaming boulder: a tumbling rock with molten seams (volcano.png), wrapped in fire that it drags behind it (flame_tail.gdshader).
class FireStone:
	extends Node2D

	const SH_TAIL := preload("res://shaders/flame_tail.gdshader")
	const TUMBLE_FPS := 10.0

	var size := 20.0
	var dir := Vector2(0, 1)
	var seed := 0.0
	var _time := 0.0
	var _row := 0

	func _ready() -> void:
		Volcano.ready()
		var sizes: Array = Volcano.places.sizes
		for i in sizes.size():
			if absf(float(sizes[i]) - size * 0.55) < absf(float(sizes[_row]) - size * 0.55):
				_row = i
		var r := float(sizes[_row])
		var tail := QuadFx.new().setup(SH_TAIL, Vector2(r * 8.0, r * 3.0), Vector2(1.5 / 8.0, 0.5))
		tail.show_behind_parent = true
		tail.rotation = (-dir).angle()
		tail.set_param("length_px", tail.size.x)
		tail.set_param("width_px", tail.size.y)
		tail.set_param("seed", seed)
		add_child(tail)

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var cell: Array = Volcano.places.boulders[_row]
		var n := float(cell[2])
		var turn := int(_time * TUMBLE_FPS + seed * 8.0) % int(Volcano.places.turns)
		draw_texture_rect_region(Volcano.sheet, Rect2(Vector2(-n, -n) * 0.5, Vector2(n, n)).abs(), Rect2(float(cell[0]) + turn * n, float(cell[1]), n, n))


var _center_px := Vector2.ZERO
var _volcano: Volcano
var _cracks: CrackNet
## The fires the stones light where they fall.
var _fires: FlameField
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
	# The earth warns: glowing cracks spread out.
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
	ring.set_param("thickness", 0.16)
	ring.tween_param("progress", 0.2, 1.0, 1.2, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	ring.tween_param("fade", 1.0, 0.0, 0.9, 0.6)
	ring.life = 1.55
	FxParts.soot(self, origin, VOLCANO_RADIUS * 1.35)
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
	ctx.impact.hitstop(0.08)
	ctx.impact.aberration(3.0, 0.4)
	ctx.flash.call(Color(1.0, 0.6, 0.3, 0.16), 0.3)
	ctx.shake.add_trauma(1.0)
	ctx.shake.kick(Vector2(0, -8))
	var blast := FxParts.bloom(self, _center_px + Vector2(0, -16), 110.0, LAVA_LIGHT, 1.5, 0.8)
	blast.tween_param("intensity", 1.5, 0.0, 0.6, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	blast.life = 0.62
	# Fire breaks out all round the edge of the hole, then the mountain comes through it.
	for k in 7:
		var way := Vector2.from_angle(TAU * k / 7.0 + 0.4)
		var b := FireBlast.new()
		b.size = [38.0, 27.0, 52.0, 27.0, 38.0, 27.0, 38.0][k]
		b.pick = k / 7.0
		b.speed = 0.85 + 0.06 * k
		b.position = Iso.ground_to_screen(origin + way * VOLCANO_RADIUS * 0.72)
		track(b, ctx.overhead)
	var fire_ring := FxParts.shockwave(self, origin, VOLCANO_RADIUS + 1.2, FxParts.FIRE)
	fire_ring.z_index = 9
	fire_ring.set_param("thickness", 0.16)
	fire_ring.tween_param("progress", 0.3, 1.0, 0.7, 0.0, Tween.TRANS_EXPO, Tween.EASE_OUT)
	fire_ring.tween_param("fade", 1.0, 0.0, 0.7, 0.3)
	fire_ring.life = 1.05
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
		var dust := FxParts.particles(self, layer, at_pos, PixelParticles.Shape.PUFF, ASH_SMOKE)
		dust.drag = 1.2
		dust.burst(2, {
			"radius": 8.0, "speed": Vector2(20, 50), "angle": Vector2(out_angle - 0.6, out_angle + 0.6),
			"alt": Vector2(0, 6), "alt_speed": Vector2(8, 24), "life": Vector2(0.8, 1.4), "size": Vector2(4, 7),
			"size_end_mul": 1.6,
		})


func _erupt() -> void:
	ctx.play(&"cf_erupt", origin)
	ctx.impact.hitstop(0.07)
	ctx.impact.aberration(3.0, 0.4)
	ctx.flash.call(Color(1.0, 0.7, 0.35, 0.16), 0.3)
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
	for k in 3:  # the crater's own blast, from behind its rim
		var b := FireBlast.new()
		b.size = [52.0, 38.0, 38.0][k]
		b.pick = k * 0.4
		b.speed = 0.75 + 0.1 * k
		b.position = top - _volcano.position + Vector2([0, -16, 17][k], [4, 8, 8][k])
		track(b, _behind)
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
	# Burning gas thrown out of the ground, its light, and flaming shrapnel.
	var flash := FxParts.bloom(self, sp + Vector2(0, -10), 50.0, LAVA_LIGHT, 1.4, 0.8)
	flash.tween_param("intensity", 1.4, 0.0, 0.4)
	flash.life = 0.42
	ctx.rng.randi()  # (the number the old fireball's puffs took)
	FxParts.sparks(self, ctx.overhead, sp, 26, FxParts.FIRE_LIFE, Vector2(70, 240), Vector2(60, 280))
	FxParts.debris(self, sp, 12, 5.0, Vector2(50, 180), FxParts.HOT_ROCK, Vector2(2.0, 5.0), true)
	var ring := FxParts.shockwave(self, g, 1.7, FxParts.FIRE)
	ring.set_param("thickness", 0.15)
	ring.tween_param("progress", 0.12, 1.0, 0.5, 0.0, Tween.TRANS_EXPO, Tween.EASE_OUT)
	ring.tween_param("fade", 1.0, 0.0, 0.5, 0.2)
	ring.life = 0.75
	var light := FxParts.ground_light(self, g, 1.8, LAVA_LIGHT)
	# Short-lived: every live light is sampled by each enemy and building per frame.
	light.tween_param("intensity", 1.3, 0.0, 1.0, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	light.life = 1.05
	# The blast, the soot it leaves with embers in the paving's joints, cracks, and small fires that burn on.
	FxParts.soot(self, g, 1.15)
	FxParts.blast(self, sp, 42.0)
	if _fires == null:
		_fires = FlameField.new()
		track(_fires, stand_layer())
	var lasts := maxf(duration - t - 1.0, 1.5)
	_fires.add(sp + Vector2(-9, -3), 17.0, lasts * 0.7)
	_fires.add(sp + Vector2(10, 1), 12.0, lasts * 0.55)
	_fires.add(sp + Vector2(0, 5), 21.0, lasts)
	var cracks := CrackNet.new()
	cracks.place(g)
	cracks.z_index = 7
	cracks.redraw_every = 0.15
	cracks.build_radial(ctx.rng, 5, 1.3, ctx.rng.randf() * TAU, 0.6, 2, 0.15, Vector2i(1, 1))
	track(cracks, ctx.ground)
	cracks.create_tween().tween_property(cracks, "progress", 1.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var cool := cracks.create_tween()
	cool.tween_property(cracks, "hot", 0.0, 0.5)
	cool.parallel().tween_property(cracks, "heat", 0.12, 3.0)
	cool.tween_interval(maxf(duration - t - 4.6, 0.1))
	cool.tween_property(cracks, "fade", 0.0, 1.0)
	FxParts.emitter(self, ctx.overhead, sp, PixelParticles.Shape.SQUARE, FxParts.EMBER_LIFE, 5.0, lasts, {
		"radius": 8.0, "speed": Vector2(0, 8), "alt_speed": Vector2(18, 50), "life": Vector2(0.5, 1.1), "size": Vector2(1, 1),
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
