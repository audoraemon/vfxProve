class_name PassageParts
extends RefCounted
## What Passage's powers share for the eye: the ground that opens onto another place, and the wind that blows through it. Looks only: nothing here
## draws from the god's dice but dice(), which stands in for what the old pictures drew, and no light the crowd or the war asks about is new.

const SH_SKY := preload("res://shaders/sky_well.gdshader")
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


## A wind that goes up round a circle of ground, or comes down on it.
static func wind(fx: FxTimeline, at: Vector2, radius: float, tall: float, seed_value: int, down := false) -> Wind:
	var w := Wind.new()
	w.foot = FxParts.particle_radius(radius)
	w.tall = tall
	w.down = down
	w.seed_value = seed_value
	w.position = Iso.ground_to_screen(at).round()
	fx.track(w, fx.ctx.world)
	return w


## Scraps of cloud and dust, straw, leaves and grit carried round and up a circle of ground. Its middle stays clear: who stands there is seen. Two draw calls.
class Wind extends Node2D:
	const SCRAPS := 24
	const TAIL := 5
	const BITS := 110
	var foot := 113.0
	var tall := 230.0
	var down := false
	var seed_value := 0
	## 0..1: how much of it blows. At 0 it is gone; drive it with blow().
	var strength := 0.0
	var _age := 0.0
	var _night := PassageParts.by_night()
	var _beat := Beat.new()
	var _scraps: Array[Array] = []
	var _bits: Array[Array] = []

	func blow(from: float, to: float, seconds: float, delay := 0.0) -> void:
		var tw := create_tween()
		if delay > 0.0:
			tw.tween_interval(delay)
		tw.tween_property(self, "strength", to, seconds).from(from)

	func _process(delta: float) -> void:
		_age += delta
		if _beat.due(delta):
			queue_redraw()

	## Where a thing is `k` (0-1) of the way up that started at angle `a`, `wide` of the circle out.
	func _at(k: float, a: float, wide: float) -> Vector2:
		var turned := a + k * 3.4 + _age * 0.9
		var out := foot * wide * (1.0 - 0.42 * k) * (1.0 + 0.10 * sin(k * 9.0 + a * 3.0))
		return Vector2(cos(turned) * out, sin(turned) * out * 0.5 - pow(k, 1.35) * tall)

	## What of each scrap and each bit never changes: how much wind it takes, where on its way it starts, how fast it goes, from which angle, how wide, and its looks.
	func _sort_out() -> void:
		for i in SCRAPS:
			var puffs := PackedFloat32Array()
			for j in TAIL:
				puffs.append(ArtKit.hash01(i * 7 + j, 8))
			_scraps.append([ArtKit.hash01(seed_value + i, 11), ArtKit.hash01(seed_value + i, 1), 0.42 + 0.22 * ArtKit.hash01(seed_value + i, 2),
				(float(i * 7 % SCRAPS) + ArtKit.hash01(seed_value + i, 3)) / SCRAPS * TAU, 0.82 + 0.26 * ArtKit.hash01(seed_value + i, 4),
				6.0 + 6.0 * ArtKit.hash01(seed_value + i, 5), int(ArtKit.hash01(i, 6) * 1.6), puffs])
		for i in BITS:
			_bits.append([ArtKit.hash01(seed_value + i, 21), ArtKit.hash01(seed_value + i, 22), ArtKit.hash01(seed_value + i, 23),
				ArtKit.hash01(seed_value + i, 24) * TAU, 0.45 + 0.6 * ArtKit.hash01(seed_value + i, 25)])

	func _draw() -> void:
		if strength <= 0.01:
			return
		if _bits.is_empty():
			_sort_out()
		var dim := Color(0.62, 0.70, 0.95) if _night else Color.WHITE
		if PuffArt.on():
			for near in 2:
				for s: Array in _scraps:
					var own: float = s[0]
					if own > strength:
						continue
					var k := fposmod(s[1] + _age * s[2], 1.0)
					if down:
						k = 1.0 - k
					var a: float = s[3]
					if (sin(a + k * 3.4 + _age * 0.9) > 0.0) != (near == 1):
						continue
					var big: float = s[5] * (0.55 + 0.75 * sin(PI * clampf(k * 0.85 + 0.12, 0.0, 1.0)))
					var show := clampf(minf(k / 0.08, (1.0 - k) / 0.35), 0.0, 1.0) * (0.84 if near == 1 else 0.6)
					var tone := mini(s[6] + (0 if near == 1 else 1), 2)
					for j in range(TAIL - 1, -1, -1):
						var far := float(j)
						var alpha := roundf(show * (1.0 - 0.14 * far) * 6.0) / 6.0
						if alpha <= 0.0:
							continue
						var kk := clampf(k + (0.030 if down else -0.030) * far, 0.0, 1.0)
						var col: Color = (PassageParts.DUST if kk < 0.16 + 0.18 * own else PassageParts.MIST)[tone] * dim
						col.a = alpha
						var at := _at(kk, a, s[4]).round()
						var torn := 0.20 + 0.13 * far + 0.30 * k
						var wide := big * (1.0 - 0.15 * far)
						PuffArt.draw_puff(self, at, wide, s[7][j], torn, col)
						if j < 2:
							PuffArt.draw_puff(self, at, wide, s[7][j], torn, col, PuffArt.Puff.LIT)
		for i in BITS:
			var b: Array = _bits[i]
			if b[0] > strength:
				continue
			var fast: float = b[1]
			var k := fposmod(b[2] + _age * (0.45 + 0.45 * fast), 1.0)
			if down:
				k = 1.0 - k
			var p := _at(k, b[3] + _age * fast, b[4]).round()
			var col: Color = PassageParts.STRAW[i % 5] * dim
			col.a = 1.0 if k < 0.75 else 0.5
			var flat := int(_age * 9.0 + fast * 7.0) % 2 == 0  # (it tumbles)
			draw_rect(Rect2(p, Vector2(3 if flat else 2, 1) if i % 5 == 0 else (Vector2(2, 1) if flat else Vector2(1, 2) if i % 3 == 0 else Vector2.ONE)), col)


## The picture of each one a power takes, carried up in the wind while they themselves already stand elsewhere: add() them before they are moved.
class Swept extends Node2D:
	const LIFE := 0.55
	const HIGH := 210.0
	var middle := Vector2.ZERO
	var _who: Array = []
	var _age := 0.0

	func add(e: Node2D) -> void:
		var p := e as Person
		if p == null or not p.drawn_src.has_area() or p.drawn_atlas == null or p._pose_drawn < 0:
			return
		var info := p.silhouette_src()
		var row := (p._pose_drawn >> 2 & 31) * 4 + (p._pose_drawn & 3)
		var foot := (p.get_global_transform() * Transform2D(0.0, p._draw_origin)).origin
		_who.append([p.drawn_atlas, p.drawn_src, p.drawn_dst, foot, info, row, (p._pose_drawn >> 7) % maxi(int(info[4][row]), 1)])

	func _process(delta: float) -> void:
		_age += delta
		if _age >= LIFE:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		for i in _who.size():
			var w: Array = _who[i]
			var k := clampf(_age / LIFE * (1.25 - 0.25 * ArtKit.hash01(i, 2)), 0.0, 1.0)
			var from: Vector2 = (w[3] as Vector2) - middle
			var turned := Vector2(from.x, from.y * 2.0).rotated(k * 2.2) * (1.0 - 0.35 * k)
			var at := (middle + Vector2(turned.x, turned.y * 0.5) + Vector2(0, -k * k * HIGH)).round()
			var fade := Color(1, 1, 1, ceilf((1.0 - smoothstep(0.45, 1.0, k)) * 5.0) / 5.0)
			if fade.a <= 0.0:
				continue
			draw_set_transform(at)
			draw_texture_rect_region(w[0], w[2], w[1], fade, false, false)
			PeopleArt.draw_cloth(self, w[4], w[5], w[6], w[2], fade)
		draw_set_transform(Vector2.ZERO)
