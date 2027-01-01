class_name PassageParts
extends RefCounted
## What Passage's powers share for the eye: the ground that opens onto another place, and its dust, stones and light. Looks only: nothing here
## draws from the god's dice but dice(), which stands in for what the old pictures drew, and no light the crowd or the war asks about is new.

## The ground quad beyond the hole's own radius (ground units): room for the loose stones and the light on them.
const RIM := 1.4
const STRAW := [Color("c9a45c"), Color("8a6a3a"), Color("7d8a4a"), Color("6e665c"), Color("a89c88")]
const DUST := [Color(0.80, 0.72, 0.58), Color(0.68, 0.60, 0.48), Color(0.55, 0.48, 0.40)]
const MIST := [Color(0.86, 0.89, 0.91), Color(0.74, 0.80, 0.87), Color(0.62, 0.70, 0.81)]


static func by_night() -> bool:
	return TownLook.active == Town.Look.NIGHT


## The draws an old picture took from the god's dice, `whole` of randi() and then `parts` of randf(): what is drawn may change, the dice may not.
static func dice(ctx: FxContext, whole: int, parts := 0) -> void:
	for i in whole:
		ctx.rng.randi()
	for i in parts:
		ctx.rng.randf()


## Particles with a seed of their own.
static func grains(fx: FxTimeline, parent: Node, screen_pos: Vector2, shape: PixelParticles.Shape, colors: Array, seed_value: int) -> PixelParticles:
	var p := PixelParticles.new()
	p.rng.seed = seed_value
	p.shape = shape
	p.ramp = PackedColorArray(colors)
	p.position = screen_pos.round()
	fx.track(p, parent)
	return p


## A few motes off someone (or a place) in `ramp`.
static func motes(fx: FxTimeline, at: Vector2, ramp: Array, count := 8) -> void:
	var m := FxParts.particles(fx, fx.ctx.overhead, Iso.ground_to_screen(at) + Vector2(0, -8), PixelParticles.Shape.SQUARE, ramp)
	m.gravity = -24.0
	m.drag = 1.0
	m.burst(count, {"radius": 5.0, "speed": Vector2(4, 16), "alt": Vector2(0, 8), "alt_speed": Vector2(10, 34), "life": Vector2(0.5, 0.9), "size": Vector2(1, 1)})


## A ring of dust that rolls out over the ground from `radius` round `at`; it stands among the people and the houses, so what is before it covers it.
static func dust_ring(fx: FxTimeline, at: Vector2, radius: float, seed_value: int, count := 46, speed := Vector2(40, 110), size := Vector2(4, 8)) -> PixelParticles:
	var p := grains(fx, fx.ctx.world, Iso.ground_to_screen(at), PixelParticles.Shape.PUFF, DUST, seed_value)
	p.drag = 2.8
	var out := FxParts.particle_radius(radius)
	for i in count:
		var way := Vector2.from_angle(TAU * (float(i) + 0.8 * p.rng.randf()) / float(count))
		p.burst(1, {"offset": Vector2(way.x, way.y * 0.5) * out * p.rng.randf_range(0.82, 1.08), "velocity": Vector2(way.x, way.y * 0.5) * p.rng.randf_range(speed.x, speed.y),
			"alt": Vector2(0, 4), "alt_speed": Vector2(3, 20), "life": Vector2(0.45, 1.1), "size": size, "size_end_mul": 1.5})
	return p


## A light the walls, the people and the war know of, without a pool of its own on the ground.
static func light(fx: FxTimeline, at: Vector2, radius: float, color: Color, strength := 0.0) -> QuadFx:
	var l := FxParts.ground_light(fx, at, radius, color, strength)
	l.visible = false
	return l


## A light the walls take that flares up and dies away.
static func flare(fx: FxTimeline, at: Vector2, radius: float, color: Color, strength := 0.6, seconds := 0.7) -> void:
	var l := light(fx, at, radius, color, strength)
	l.tween_param("intensity", strength, 0.0, seconds, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	l.life = seconds + 0.05


## Ground that opens at `at` onto what `shader` shows ("open" and "loose" are driven by the caller, 0 to 1).
static func well(fx: FxTimeline, at: Vector2, radius: float, shader: Shader) -> QuadFx:
	var q := FxParts.quad(fx, shader, Vector2.ONE * (radius + RIM) * 2.0, fx.ctx.ground)
	q.position = at
	q.z_index = 3
	q.set_param("middle", Iso.ground_to_screen(at))
	q.set_param("radius", radius)
	q.set_param("night", 1.0 if by_night() else 0.0)
	return q


## Stones broken out of the paving round `at`, thrown up and out.
static func stones(fx: FxTimeline, at: Vector2, radius: float, count: int, seed_value: int, up := Vector2(90, 260)) -> PixelParticles:
	var p := grains(fx, fx.ctx.overhead, Iso.ground_to_screen(at), PixelParticles.Shape.CHUNK, FxParts.ROCK, seed_value)
	p.gravity = 420.0
	p.bounce = true
	p.drag = 0.6
	p.shadows = true
	p.burst(count, {"radius": FxParts.particle_radius(radius), "speed": Vector2(15, 80), "alt": Vector2(0, 6), "alt_speed": up,
		"life": Vector2(0.8, 1.5), "size": Vector2(1.5, 3.5), "dir": PixelParticles.Dir.OUTWARD})
	return p


## When a picture made of many small pieces is due to be drawn afresh: so many times a second by the player's clock, however fast the frames come and
## however slow the moment runs. Between two beats the last one stays on the screen, which costs next to nothing.
class Beat extends RefCounted:
	var every := 1.0 / 30.0
	var _left := 0.0

	func _init(per_second := 30.0) -> void:
		every = 1.0 / per_second

	func due(delta: float) -> bool:
		_left -= delta / maxf(Engine.time_scale, 0.01)
		if _left > 0.0:
			return false
		_left = maxf(_left + every, 0.0)
		return true
