class_name VeilCastLooks
extends RefCounted
## The cast looks of the Veil review (Task B, spec 4 and 5): what Slumber, Cloak of Night, Dreamless and Shadow Play draw while
## they are cast, and the mark a person Blight made ill carries home. Drawing only: nothing here touches the crowd's state or the
## shared random stream (particles get a seed of their own, made from the cast point and a constant), and every number a look
## needs from the rules (a reach, a time) is handed in by the effect. Each piece frees itself when its time is up; a piece an
## effect made with FxTimeline.track() also goes with the effect. The two that outlive their cast (ShadeFade, BlightMark) join
## SolarisPit.GROUP and free themselves.

## The rot of Blight's mark: a deep green, low in red, so that after the town's day grade (which lifts and warms it) it is still green,
## apart from gold and the Veil's violet on the badge's dark plate (VRB8: day (108,197,65), dusk (93,179,62) measured).
const ROT := Color("3c9646")
## Silver of the threads and the dust.
const SILVER := Color("cfd3e6")
## A pale violet-silver for the glyph over Slumber.
const PALE := Color("e8dcff")


## A seed for a look's own scatter: from where it was cast and a constant, never from the town's stream.
static func seed_of(at: Vector2, salt: int) -> int:
	return int(hash(Vector3i(roundi(at.x * 64.0), roundi(at.y * 64.0), salt)))


## Pixel particles with their own seed, tracked by `fx` (FxParts.particles() draws its seed from ctx.rng, which a look must not).
static func particles(fx: FxTimeline, parent: Node, screen_pos: Vector2, shape: PixelParticles.Shape, ramp: Array,
		seed_value: int) -> PixelParticles:
	var p := PixelParticles.new()
	p.rng.seed = seed_value
	p.shape = shape
	p.ramp = PackedColorArray(ramp)
	p.position = screen_pos
	fx.track(p, parent)
	return p


## Tells a ground look's material (shaders/stones.gdshaderinc) where the town's paving and water lie round `at`, the look's own middle: joints
## and broken slabs are drawn on stones only. In a pocket of the Deep all is stone; on the battlefield nothing is.
static func tell_ground(mat: ShaderMaterial, at := Vector2.ZERO) -> void:
	var city := City.current()
	if city.pocket():
		return
	var stones := Rect2() if city is WarFieldCity else city.town()
	mat.set_shader_parameter(&"paving", _edges(stones, at))
	var water: Array[Vector4] = []
	for w: Rect2 in TownFloor._geo().wet:
		if water.size() < 4:
			water.append(_edges(w, at))
	mat.set_shader_parameter(&"waters", water.size())
	water.resize(4)
	mat.set_shader_parameter(&"water", water)


static func _edges(r: Rect2, at: Vector2) -> Vector4:
	return Vector4(r.position.x - at.x, r.position.y - at.y, r.end.x - at.x, r.end.y - at.y)


## How tall `p` stands on screen, feet to crown, in pixels.
static func head_of(p: Person) -> float:
	return PeopleArt.FIGURE_H + (float(PeopleArt.extra_height(p._design())) if p != null and is_instance_valid(p) else 0.0)


## The Dark lying on the ground round a cast (living_shadow.gdshader; ground units, drawn on ctx.ground, so the iso basis makes it an ellipse of
## the true reach `r`). MIST: a pool that runs out from the middle and sinks away again (Dreamless). RIPPLE: a front of shade that runs out over
## the ground and lets it go behind (Shadow Play). LIDS: shade that comes in from the far side and the near side and meets, as an eye closes
## (Slumber). One quad.
class Wave extends Node2D:
	enum Kind { MIST, RIPPLE, LIDS }
	const SHADER := preload("res://shaders/living_shadow.gdshader")
	var kind := Kind.MIST
	var r := 1.5
	## How dark its middle is (0..0.89).
	var deep := 0.89
	var grow := 0.6
	var hold := 0.4
	var fade := 0.6
	var clock := 0.0
	var _mat := ShaderMaterial.new()

	func _init() -> void:
		_mat.shader = SHADER
		material = _mat

	func life() -> float:
		return grow + hold + fade

	## Ground units of room round it for its torn edge.
	func room() -> float:
		return 0.45 + 0.25 * r if r < 3.2 else 1.25

	func _process(delta: float) -> void:
		clock += delta
		if clock >= life():
			queue_free()
			return
		_show()

	static func _out(k: float) -> float:
		k = clampf(k, 0.0, 1.0)
		return 1.0 - (1.0 - k) * (1.0 - k)

	func _show() -> void:
		var k := clampf(clock / grow, 0.0, 1.0)
		_mat.set_shader_parameter(&"u_time", clock)
		_mat.set_shader_parameter(&"fade", clampf(1.0 - (clock - grow - hold) / fade, 0.0, 1.0))
		match kind:
			Kind.LIDS:
				_mat.set_shader_parameter(&"lids", k * k * (3.0 - 2.0 * k))
			Kind.RIPPLE:
				_mat.set_shader_parameter(&"grow", _out(k))
				# The further it has run, the narrower it is.
				_mat.set_shader_parameter(&"band", r * lerpf(0.5, 0.16, k))
			_:
				_mat.set_shader_parameter(&"grow", _out(k))

	func _draw() -> void:
		var half := r + room()
		_mat.set_shader_parameter(&"r", r)
		_mat.set_shader_parameter(&"room", room())
		_mat.set_shader_parameter(&"deep", deep)
		VeilCastLooks.tell_ground(_mat, position)
		_mat.set_shader_parameter(&"seed", fposmod(position.x * 3.7 + position.y * 1.9, 61.0))
		_show()
		draw_texture_rect(EvernightSky.white(), Rect2(-half, -half, half * 2.0, half * 2.0), false)


## Slumber's hush: thin flat shreds of evening mist that sink over the place and come to rest as the lids close (screen space).
class Hush extends Node2D:
	const SHREDS := 9
	const TONES := [Color(0.10, 0.10, 0.15, 0.42), Color(0.30, 0.31, 0.40, 0.34), Color(0.52, 0.53, 0.63, 0.26)]
	## How wide the place is (ground units), and when the hush has come down.
	var r := 1.5
	var down_at := 0.6
	var life := 1.6
	var clock := 0.0

	func _process(delta: float) -> void:
		clock += delta
		if clock >= life:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var semi := Iso.radius_to_screen(r) * 0.86
		for i in SHREDS:
			var h := fposmod(float(i) * 0.618034 + 0.21, 1.0)
			var h2 := fposmod(float(i) * 0.754878 + 0.57, 1.0)
			var late := 0.25 * h2
			var k := clampf((clock - late * down_at) / down_at, 0.0, 1.0)
			var a := clampf(k * 5.0, 0.0, 1.0) * clampf((life - clock) / (0.35 + 0.5 * h), 0.0, 1.0)
			if a <= 0.05:
				continue
			a = ceilf(a * 4.0) / 4.0
			var ang := TAU * h
			var on := Vector2(cos(ang) * semi.x, sin(ang) * semi.y) * sqrt(h2)
			var up := (1.0 - k * (2.0 - k)) * (30.0 + 16.0 * h)
			var at := (on + Vector2(sin(clock * 1.3 + float(i)) * 3.0, -up)).round()
			var wide := 7.0 + 7.0 * h2
			# Long and low: three rows, the lightest on top and to the left.
			draw_rect(Rect2(at + Vector2(-wide * 0.6, 1).round(), Vector2(roundf(wide * 1.5), 1)), Color(TONES[0], TONES[0].a * a))
			draw_rect(Rect2(at + Vector2(-wide, 0).round(), Vector2(roundf(wide * 2.0), 1)), Color(TONES[1], TONES[1].a * a))
			draw_rect(Rect2(at + Vector2(-wide * 0.7, -1).round(), Vector2(roundf(wide), 1)), Color(TONES[2], TONES[2].a * a))


## Slumber's dust sinking onto each sleeper: fine grains that drift down out of the shade, swaying, and lie on his shoulders a moment (screen
## space; one node for every sleeper of the cast).
class DustFall extends Node2D:
	const GRAINS := 11
	var spots: Array[Vector2] = []
	var life := 1.2
	var clock := 0.0

	func _process(delta: float) -> void:
		clock += delta
		if clock >= life:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		for i in spots.size():
			var base: Vector2 = spots[i]
			for j in GRAINS:
				var s := fposmod(float(i * 7 + j * 13) * 0.618034, 1.0)
				var k := (clock - s * 0.35) / 0.7
				if k < 0.0 or k > 1.25:
					continue
				var kk := clampf(k, 0.0, 1.0)
				var y := lerpf(-38.0, -9.0 - 4.0 * s, kk * (2.0 - kk))
				var x := (s * 2.0 - 1.0) * 8.0 + sin(clock * 3.4 + float(j) * 1.9) * 2.0 * (1.0 - kk)
				var a := minf(k * 6.0, 1.0) if k <= 1.0 else (1.25 - k) / 0.25
				var at := (base + Vector2(x, y)).round()
				# Every third grain is a flake: lit on top, its own shade under it.
				if j % 3 == 0:
					draw_rect(Rect2(at + Vector2(0, 1), Vector2(2, 1)), Color(0.20, 0.20, 0.27, 0.8 * a))
					draw_rect(Rect2(at, Vector2(2, 1)), Color(0.78, 0.79, 0.86, 0.95 * a))
				else:
					draw_rect(Rect2(at, Vector2.ONE), Color(0.66, 0.67, 0.76, 0.9 * a))


const SMOKE_LIT := Color(0.215, 0.212, 0.258)
const SMOKE_BODY := Color(0.048, 0.046, 0.062)
## Pixels between two puffs of a strand.
const STRAND_STEP := 3.0


## One strand of black smoke along `mid` (screen pixels), `wide` and `thick` (1: whole, toward 0: frayed and thin) at each point, drawn on `ci`:
## a string of the sheet's puffs (PuffArt), every body first, then every lit side over them, so that they join into one rope of smoke with the
## light on its upper left. The puffs travel along it at `run` px/s of `clock`; `own` tells one strand from the next, `tone` how light it is,
## `rough` how lumpy (1: billowing, 0: drawn out smooth). One call to the renderer.
static func strand(ci: CanvasItem, mid: PackedVector2Array, wide: PackedFloat32Array, thick: PackedFloat32Array, clock: float, run: float,
		own: float, fade := 1.0, tone := 1.0, rough := 1.0) -> void:
	if not PuffArt.on() or mid.size() < 2:
		return
	var body := Color(SMOKE_BODY.r * tone, SMOKE_BODY.g * tone, SMOKE_BODY.b * tone)
	var lit := Color(SMOKE_LIT.r * tone, SMOKE_LIT.g * tone, SMOKE_LIT.b * tone)
	var gone := clock * run / STRAND_STEP
	var spots: Array[Vector4] = []  # place, radius, how far frayed
	var picks := PackedFloat32Array()
	var n := -floori(gone)
	var next := fposmod(gone, 1.0) * STRAND_STEP
	var walked := 0.0
	for j in mid.size() - 1:
		var a := mid[j]
		var step := mid[j + 1] - a
		var long := step.length()
		while next <= walked + long and long > 0.0:
			var k := (next - walked) / long
			var h := fposmod(float(n) * 0.618034 + own * 0.37, 1.0)
			var r := lerpf(wide[j], wide[j + 1], k) * (lerpf(1.05, 0.95, rough) + 0.5 * rough * h)
			var th := lerpf(thick[j], thick[j + 1], k)
			var off := step.orthogonal() / long * (fposmod(float(n) * 0.754878 + own, 1.0) - 0.5) * r * 0.9 * rough
			if th > 0.02:
				var at := (a + step * k + off).round()
				spots.append(Vector4(at.x, at.y, r, 1.0 - th))
				picks.append(h)
			next += STRAND_STEP
			n += 1
		walked += long
	for pass_i in 2:
		for i in spots.size():
			var s := spots[i]
			var a := fade * (1.0 if s.w < 0.45 else 0.85 if s.w < 0.7 else 0.6)
			if s.z < 1.5:
				if pass_i == 0:
					ci.draw_rect(Rect2(s.x, s.y, 1.0, 1.0) if s.z < 1.0 else Rect2(s.x, s.y, 2.0, 2.0), Color(body, 0.85 * a))
				continue
			PuffArt.draw_puff(ci, Vector2(s.x, s.y), s.z, picks[i], s.w, Color(body if pass_i == 0 else lit, a),
				PuffArt.Puff.WHOLE if pass_i == 0 else PuffArt.Puff.LIT)


## Silent Doom: over each one it takes a strand of black smoke comes down out of the air, winds once round him and, at the strike, draws tight
## and comes apart (screen space; one node for the cast). It follows him by instance id until the strike.
class DoomStrand extends Node2D:
	const POINTS := 24
	## How high over him it starts, and how long it takes to come apart after the strike.
	const UP := 62.0
	const APART := 0.55
	## [person id (0: an empty spot), feet (screen), how tall he is]
	var spots: Array = []
	var strike := 0.45
	var clock := 0.0

	func add(feet: Vector2, p: Person = null) -> void:
		spots.append([p.get_instance_id() if p != null else 0, feet, VeilCastLooks.head_of(p) if p != null else 12.0])

	func _process(delta: float) -> void:
		clock += delta
		if clock >= strike + APART:
			queue_free()
			return
		if clock < strike:
			for s: Array in spots:
				var p := instance_from_id(int(s[0])) as Person if int(s[0]) != 0 else null
				if p != null:
					s[1] = p.foot_px()
		queue_redraw()

	func _draw() -> void:
		var down := clampf(clock / (strike * 0.8), 0.0, 1.0)
		down = down * (2.0 - down)
		var apart := clampf((clock - strike) / APART, 0.0, 1.0)
		# It lets go from its upper end; what is round him frays last.
		var from := apart * 1.1
		if from >= down:
			return
		for i in spots.size():
			var feet: Vector2 = spots[i][1]
			var tall: float = spots[i][2]
			var side := 1.0 if i % 2 == 0 else -1.0
			var mid := PackedVector2Array()
			var wide := PackedFloat32Array()
			var thick := PackedFloat32Array()
			for j in POINTS + 1:
				var u := lerpf(from, down, float(j) / float(POINTS))
				var pt := Vector2.ZERO
				var seen := 1.0
				if u < 0.55:
					# Down out of the air in a slow curve.
					var k := u / 0.55
					pt = Vector2(side * (13.0 * (1.0 - k) * cos(k * 2.6 - clock * 1.2) + 7.0 * k), lerpf(-tall - UP * 0.72, -tall * 0.86, k))
				else:
					# Once and a half round him, tighter at the strike; where it is behind him he hides it.
					var k := (u - 0.55) / 0.45
					var ang := k * TAU * 1.5
					var tight := lerpf(1.0, 0.6, clampf((clock - strike * 0.85) / 0.12, 0.0, 1.0)) + 1.6 * apart
					pt = Vector2(side * cos(ang) * 7.0 * tight, lerpf(-tall * 0.86, -tall * 0.25, k) + sin(ang) * 2.5)
					seen = smoothstep(-0.55, -0.1, sin(ang))
				pt.y -= 10.0 * apart * u
				mid.append(feet + pt + Vector2(sin(u * 9.0 - clock * 5.0 + float(i)) * 1.2, 0.0))
				wide.append(maxf((0.9 + 2.6 * smoothstep(0.0, 0.45, u)) * (1.0 - 0.45 * smoothstep(down - 0.10, down, u)) * (1.0 + 0.5 * apart), 0.6))
				thick.append(smoothstep(0.0, 0.30, u) * (1.0 - apart) * seen)
			VeilCastLooks.strand(self, mid, wide, thick, clock, 46.0, float(i))


## A strip of night cloth along `pts` (screen pixels), `wide` at each point and turning over in the air by `turn` (-1..1: the side that faces us,
## 0 edge on), drawn on `ci` in whole pixels, a short row across it at every step: the lit edge above, the cloth, its own shade below.
static func ribbon(ci: CanvasItem, pts: PackedVector2Array, wide: PackedFloat32Array, turn: PackedFloat32Array, a := 1.0) -> void:
	var last := Vector2(INF, INF)
	for i in pts.size() - 1:
		var along := pts[i + 1] - pts[i]
		var level := absf(along.x) >= absf(along.y)
		var steps := maxi(ceili(maxf(absf(along.x), absf(along.y))), 1)
		for j in steps:
			var k := float(j) / float(steps)
			var at := (pts[i] + along * k).round()
			if (at.x == last.x) if level else (at.y == last.y):
				continue
			last = at
			var side := lerpf(turn[i], turn[i + 1], k)
			var w := maxf(roundf(lerpf(wide[i], wide[i + 1], k) * absf(side)), 0.0)
			var lit := Color(0.27, 0.28, 0.36, a) if side > 0.0 else Color(0.12, 0.126, 0.18, a)
			var body := Color(0.085, 0.09, 0.135, a) if side > 0.0 else Color(0.035, 0.037, 0.06, a)
			var shade := Color(0.022, 0.024, 0.042, a)
			var across := Vector2(0, 1) if level else Vector2(1, 0)
			if w < 1.0:
				ci.draw_rect(Rect2(at, Vector2.ONE), shade)
				continue
			ci.draw_rect(Rect2(at - across * w, Vector2.ONE), lit)
			ci.draw_rect(Rect2(at - across * (w - 1.0), Vector2.ONE + across * (w * 2.0 - 2.0)), body)
			ci.draw_rect(Rect2(at + across * w, Vector2.ONE), shade)


## Cloak of Night's cast: out of the shadow that runs together at the click strips of night cloth fly up to each person it hides, where they close
## round him (CloakOfNightFx.CloakShimmer). Screen space; one node for the cast, following each person by instance id.
class CloakCast extends Node2D:
	## Where the strips come up (the click).
	var from := Vector2.ZERO
	var ids: Array[int] = []
	## When the strips arrive (the cast's T_LAND).
	var land := 0.5
	var clock := 0.0
	## When the first strip leaves the ground, how long a strip takes to run in round him once it is there, and the strips for each.
	const FLY_FROM := 0.10
	const WRAP := 0.3
	const EACH := 2

	func life() -> float:
		return land + WRAP

	func _process(delta: float) -> void:
		clock += delta
		if clock >= life():
			queue_free()
			return
		queue_redraw()

	func _who(id: int) -> Person:
		return instance_from_id(id) as Person

	func _draw() -> void:
		for id in ids:
			var p := _who(id)
			if p == null or not p.is_alive() or p.inside:
				continue
			for j in EACH:
				# One after another, each by its own way, to his shoulders and his waist.
				_draw_strip(p.foot_px() + Vector2((float(j) - 0.5) * 3.0, -VeilCastLooks.head_of(p) * (0.85 - 0.35 * float(j))), float(id % 7) + float(j) * 2.1, j)

	static func _bez(a: Vector2, c: Vector2, b: Vector2, u: float) -> Vector2:
		return a.lerp(c, u).lerp(c.lerp(b, u), u)

	func _draw_strip(to: Vector2, own: float, j: int) -> void:
		var late := 0.07 * float(j)
		var head_k := clampf((clock - FLY_FROM - late) / (land - FLY_FROM - 0.14), 0.0, 1.0)
		var tail_k := clampf((clock - land + 0.14 - late) / 0.28, 0.0, 1.0)
		if head_k <= 0.0 or tail_k >= 1.0:
			return
		# It leaves the ground slowly and is quick when it gets there.
		head_k = head_k * head_k * (3.0 - 2.0 * head_k)
		var start := from + Vector2((float(j) - 0.5) * 9.0, float(j % 2) * 4.0)
		var ctrl := (start + to) * 0.5 + Vector2((float(j) - 0.5) * 24.0, -30.0 - 9.0 * float(j))
		var pts := PackedVector2Array()
		var wide := PackedFloat32Array()
		var turn := PackedFloat32Array()
		var n := 18
		for i in n + 1:
			var k := float(i) / float(n)
			var u := lerpf(maxf(tail_k, head_k - 0.62), head_k, k)
			pts.append(_bez(start, ctrl, to, u) + Vector2(0, sin(k * 8.0 - clock * 20.0 + own) * 2.6 * (1.0 - k)))
			# It runs out thin behind, and turns over as it flies.
			wide.append(2.2 * smoothstep(0.0, 0.45, k) * (1.0 - 0.45 * smoothstep(0.85, 1.0, k)))
			turn.append(cos(k * 6.5 - clock * 12.0 + own * 1.7))
		VeilCastLooks.ribbon(self, pts, wide, turn)


## Dreamless: the shade that gathers under each sitter while he rests. It runs in from the wall behind him, widens and deepens as the rest
## runs out, and sinks away once he is found. One quad for each sitter, all in one batch (dusk_ground.gdshader), on the ground.
class Gather extends Node2D:
	const SHADER := preload("res://shaders/dusk_ground.gdshader")
	const ROOM := 0.45
	var threads: Threads

	func _init() -> void:
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		mat.set_shader_parameter(&"room", ROOM)
		material = mat

	func _process(_delta: float) -> void:
		if not is_instance_valid(threads):
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(threads):
			return
		var left := threads._left(threads._fx())
		for e: Array in threads.entries:
			var shown := clampf((threads.clock - float(e[2])) / 1.6, 0.0, 1.0) * lerpf(1.0, 0.55, left)
			if float(e[3]) >= 0.0:
				shown *= 1.0 - clampf((threads.clock - float(e[3])) / Threads.SNAP, 0.0, 1.0)
			if shown <= 0.0:
				continue
			var at := Iso.screen_to_ground((e[1] as Vector2) + Vector2(0, 9))
			var r := lerpf(0.95, 0.5, left)
			var half := r + ROOM
			draw_texture_rect(EvernightSky.white(), Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0), false,
				Color(r / 32.0, fposmod(at.x * 3.7 + at.y * 1.9, 61.0) / 64.0, shown, 1.0))


## Dreamless's thread: over each sitter a thin silver thread rises and thins as his rest runs out (read from the effect), and
## snaps when he is found or freed (screen space; one node for the cast).
class Threads extends Node2D:
	var fx_id := 0
	## [person id, screen base, since (clock), snapped at (clock; -1: not), height at the snap]
	var entries: Array = []
	var clock := 0.0
	const SNAP := 0.9

	func add(p: Person) -> void:
		entries.append([p.get_instance_id(), p.foot_px() + Vector2(0, -9), clock, -1.0, 0.0])

	func _fx() -> DreamlessFx:
		return instance_from_id(fx_id) as DreamlessFx

	## Whether he still rests under this cast.
	static func resting(fx: DreamlessFx, p: Person) -> bool:
		return fx != null and p != null and p.is_alive() and fx.rests(p)

	## The share of the rest still to run (1 at the sit, 0 at the find).
	func _left(fx: DreamlessFx) -> float:
		return clampf(fx.rest_left() / fx.lv_rest, 0.0, 1.0) if fx != null else 0.0

	func _height(fx: DreamlessFx, since: float) -> float:
		var grow := clampf((clock - since) / 0.5, 0.0, 1.0)
		return lerpf(16.0, 28.0, _left(fx)) * grow

	## How many threads are still up (tests).
	func up() -> int:
		var n := 0
		for e: Array in entries:
			if float(e[3]) < 0.0:
				n += 1
		return n

	func _process(delta: float) -> void:
		clock += delta
		var fx := _fx()
		var live := false
		for e: Array in entries:
			if float(e[3]) >= 0.0:
				live = live or clock - float(e[3]) < SNAP
				continue
			var p := instance_from_id(int(e[0])) as Person
			if resting(fx, p):
				e[1] = p.foot_px() + Vector2(0, -9)
				live = true
			else:
				e[4] = _height(fx, float(e[2]))
				e[3] = clock
				live = true
		if not live and (fx == null or not entries.is_empty()):
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var fx := _fx()
		var left := _left(fx)
		for e: Array in entries:
			var base: Vector2 = e[1]
			if float(e[3]) < 0.0:
				_thread(base, _height(fx, float(e[2])), left, 0.0, 1.0)
			else:
				var ks := (clock - float(e[3])) / SNAP
				if ks >= 1.0:
					continue
				var h: float = e[4]
				var a := 1.0 - ks * ks
				# The snap: a spark where it breaks; the top drifts off upward, the stub falls back.
				_thread(base + Vector2(0, -h * 0.5 - ks * 16.0), h * 0.5, 1.0, h * 0.5, a)
				_thread(base + Vector2(0, ks * 2.0), h * 0.5 * (1.0 - ks), 1.0, 0.0, a)
				# What breaks off drifts down in short ends.
				for k in 5:
					var q := fposmod(float(k) * 0.618034 + 0.13, 1.0)
					var at := (base + Vector2(sin(clock * 3.0 + q * 9.0) * 3.0 + (q - 0.5) * 12.0 * ks, -h * (0.35 + 0.5 * q) + 12.0 * ks * ks)).round()
					draw_rect(Rect2(at, Vector2(1, 2) if k % 2 == 0 else Vector2(2, 1)), Color(VeilCastLooks.SILVER, 0.8 * a))

	## One thread of height `h` up from `base`: a single line as fine as a spider's, hanging on nothing, that catches the light in places and
	## sways; it frays (gaps) as `left` runs low.
	func _thread(base: Vector2, h: float, left: float, phase: float, a: float) -> void:
		var steps := int(h)
		for y in steps:
			var fy := float(y) + phase
			var fray := fposmod(sin(fy * 12.9898) * 43758.5453, 1.0)
			if fray > left + 0.7:
				continue
			var up := float(y) / maxf(h, 1.0)
			var at := (base + Vector2(sin(fy * 0.16 + clock * 1.1) * 2.4 * up, -float(y))).round()
			# Where it turns to the light it shines; between, it is hardly there.
			var shine := 0.5 + 0.5 * sin(fy * 0.42 - clock * 2.6)
			var al := (0.45 + 0.5 * shine * shine) * a * (1.0 - 0.45 * up)
			draw_rect(Rect2(at + Vector2(1, 0), Vector2.ONE), Color(0.03, 0.03, 0.05, 0.34 * al))
			draw_rect(Rect2(at, Vector2.ONE), Color(VeilCastLooks.PALE if shine > 0.9 else VeilCastLooks.SILVER, al))


## Shadow Play's peel: each shadow lies stretched on the ground from its owner's feet and stands up into him (his own
## silhouette, Person.silhouette_src()), then the black body and silver edge go on (screen space; one node for the cast).
class Peel extends Node2D:
	var ids: Array[int] = []
	var clock := 0.0
	const RISE := 0.7
	const MELT := 0.2

	func _process(delta: float) -> void:
		clock += delta
		if clock >= RISE + MELT:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := clampf(clock / RISE, 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)
		var a := clampf(1.0 - (clock - RISE) / MELT, 0.0, 1.0)
		# It lies away from the light, as the town's own shadows do, then comes up off the stones.
		var ky := lerpf(-0.34, 1.0, k)
		var skew := lerpf(-1.15, 0.0, k)
		for id in ids:
			var p := instance_from_id(id) as Person
			if p == null or not p.is_alive() or p.inside:
				continue
			var sil := ShadowPlayFx.sil_of(p)
			if sil.size == Vector2.ZERO:
				continue
			var feet := p.foot_px()
			draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(skew, ky), feet))
			# As thin as a shadow while it lies, a body when it stands; the light finds its edge as it comes up.
			if k > 0.35:
				for d: Vector2 in [Vector2(-1, 0), Vector2(0, -1)]:
					draw_texture_rect_region(p.drawn_atlas, Rect2(p.drawn_dst.position + d, p.drawn_dst.size), sil,
						Color(ShadowPlayFx.EDGE, a * (k - 0.35) / 0.65), false, false)
			draw_texture_rect_region(p.drawn_atlas, p.drawn_dst, sil, Color(VeilParts.BLACK, a * lerpf(0.5, 1.0, k)), false, false)
		draw_set_transform_matrix(Transform2D.IDENTITY)


## Shadow Play in the dark: a soldier's shadow fading where it stands, made an event -- it stretches up thin and pale-edged, a ring
## of shreds runs out from its feet, dark motes rise. Outlives the cast (it ends on the same frame): SolarisPit.GROUP, frees itself.
class ShadeFade extends Node2D:
	var sil := Rect2()
	var dst := Rect2()
	var atlas: Texture2D
	var clock := 0.0
	const LIFE := 1.4

	func take(p: Person, seed_value: int) -> void:
		sil = ShadowPlayFx.sil_of(p)
		dst = p.drawn_dst
		atlas = p.drawn_atlas
		position = p.foot_px()
		add_to_group(SolarisPit.GROUP)
		var m := PixelParticles.new()
		m.rng.seed = seed_value
		m.shape = PixelParticles.Shape.PUFF
		m.ramp = PackedColorArray([Color("4d5068"), Color("262838"), Color("0c0c14"), Color(0.03, 0.03, 0.05, 0.4)])
		m.gravity = -30.0
		m.drag = 1.2
		m.burst(9, {"radius": 6.0, "speed": Vector2(2, 10), "alt": Vector2(4, 24), "alt_speed": Vector2(16, 40),
			"life": Vector2(0.7, 1.2), "size": Vector2(2, 3), "size_end_mul": 1.3})
		m.show_behind_parent = true  # the motes behind the thinning silhouette, not over it
		add_child(m)

	func _process(delta: float) -> void:
		clock += delta
		if clock >= LIFE:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := clampf(clock / LIFE, 0.0, 1.0)
		# What he stood in runs out over the stones in shreds.
		for i in 9:
			var h := fposmod(float(i) * 0.618034 + 0.27, 1.0)
			var out := Vector2.from_angle(TAU * float(i) / 9.0 + h) * Vector2(1.0, 0.5) * (4.0 + 20.0 * k * (0.5 + h))
			var w := roundf(lerpf(5.0, 1.0, k) * (0.6 + 0.6 * h))
			draw_rect(Rect2((out - Vector2(w, 0.0)).round(), Vector2(w * 2.0, 1.0 if h > 0.5 else 2.0)), Color(VeilParts.BLACK, ceilf((1.0 - k) * 3.0) / 3.0 * 0.66))
		if sil.size == Vector2.ZERO or dst.size == Vector2.ZERO:
			return
		var sx := lerpf(1.0, 0.25, k * k)
		var sy := lerpf(1.0, 2.1, k)
		var a := 1.0 - k
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, sy))
		for d: Vector2 in [Vector2(-1, 0), Vector2(0, -1)]:
			draw_texture_rect_region(atlas, Rect2(dst.position + d, dst.size), sil, Color(ShadowPlayFx.EDGE, 0.9 * a), false, false)
		draw_texture_rect_region(atlas, dst, sil, Color(VeilParts.BLACK, a), false, false)
		draw_set_transform(Vector2.ZERO)


## Blight's mark on a person it made ill: a small sickness glyph over the head in the rot colour -- the game's own badge
## (Person.set_badge()), kept up while he walks home sick (until he is indoors) or, a quarry, while he is ill -- and a faint drift of
## rot motes where he passes. A badge another power set is left alone (then only the motes show), and one that replaces ours ends
## our claim. Two casts on one man share the glyph: only the last mark standing lets it go (VRB9). A citizen sent home keeps it until
## indoors; a quarry keeps it while ill_left() runs, hidden while he is inside and back when he comes out (VRB10). SolarisPit.GROUP;
## frees itself, clearing our badge, when he is home, well, dead or gone.
class BlightMark extends Node2D:
	const SICK: Array[int] = [0b00100, 0b01110, 0b11101, 0b11111, 0b01110]
	## The badge's seconds, renewed every frame while he is ill (a badge runs down on its own: one never outlives the mark by more).
	const HOLD := 0.5
	const TRAIL := 6
	const EVERY := 0.3
	var who_id := 0
	## Whether this mark keeps the SICK glyph over him (shared with any other Blight mark on him).
	var owns := false
	## How many live marks keep each person's glyph: person id -> count (drawing only; never read by the town).
	static var _holders := {}
	var clock := 0.0
	var _trail: Array[Vector2] = []
	var _next := 0.0

	func _who() -> Person:
		return instance_from_id(who_id) as Person

	## Starts on `p` (just made ill): the badge goes on unless another power's is up.
	func start(p: Person) -> void:
		who_id = p.get_instance_id()
		add_to_group(SolarisPit.GROUP)
		# Ours to keep when nothing is up, or when another Blight mark's SICK glyph is (then it is shared).
		owns = p.badge_left <= 0.0 or p.badge_glyph == SICK
		if owns:
			_holders[who_id] = int(_holders.get(who_id, 0)) + 1
			if shown(p):
				p.set_badge(SICK, VeilCastLooks.ROT, HOLD)

	## Whether `p` is still ill: a citizen sent home until he is indoors; a quarry while his illness runs (indoors or not).
	static func ill(p: Person) -> bool:
		if p == null or not is_instance_valid(p) or not p.is_alive():
			return false
		if p.home_sick:
			return not p.inside
		return p.ill_left() > 0.0

	## Whether his mark shows now (he is out of doors).
	static func shown(p: Person) -> bool:
		return ill(p) and not p.inside

	func _process(delta: float) -> void:
		var p := _who()
		if not ill(p):
			_drop()
			queue_free()
			return
		clock += delta
		var out := shown(p)
		if owns:
			if p.badge_left > 0.0 and p.badge_glyph != SICK:
				_release()  # another power's badge came over ours: it stays
			elif out:
				p.set_badge(SICK, VeilCastLooks.ROT, HOLD)
			elif p.badge_glyph == SICK:
				p.clear_badge()  # a quarry gone indoors: hidden until he comes out
		visible = out
		if not out:
			return
		if clock >= _next:
			_next = clock + EVERY
			_trail.push_front(p.foot_px())
			if _trail.size() > TRAIL:
				_trail.pop_back()
		queue_redraw()

	## Gives up this mark's share of the glyph (the count goes down; nothing else).
	func _release() -> void:
		if not owns:
			return
		owns = false
		var n := int(_holders.get(who_id, 1)) - 1
		if n <= 0:
			_holders.erase(who_id)
		else:
			_holders[who_id] = n

	## Lets the glyph go: cleared only when this was the last Blight mark keeping it, and only when it is still SICK.
	func _drop() -> void:
		var was := owns
		_release()
		if not was or _holders.has(who_id):
			return
		var p := _who()
		if p != null and is_instance_valid(p) and p.badge_glyph == SICK:
			p.clear_badge()

	func _exit_tree() -> void:
		_drop()

	## Freed off the tree (no _exit_tree): its share is still given up.
	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			_drop()

	func _draw() -> void:
		# Rot motes rising and fading where he walked (the oldest faintest).
		var ph := fposmod(clock / EVERY, 1.0)
		for i in _trail.size():
			var age := (float(i) + ph) / float(TRAIL)
			var at: Vector2 = _trail[i]
			for j in 3:
				var x := (float(j) - 1.0) * 4.0 + sin(clock * 2.0 + float(i * 3 + j)) * 1.5
				var y := -4.0 - age * 16.0 - float(j % 2) * 5.0
				var sz := 2.0 if (i + j) % 2 == 0 else 1.0
				draw_rect(Rect2((at + Vector2(x, y)).round(), Vector2.ONE * sz), Color(VeilCastLooks.ROT, 0.7 * (1.0 - age)))


## The sign of Unseen Hour: a great eye opens out of the dark over the place, looks once, and shuts; then nobody sees. Painted as PaleEye's are.
class ClosingEye extends Node2D:
	const LARGE := 2.0
	## Its upper lid at each step, and when it has shut (seconds), how long it lasts, how long it takes to come and to go.
	const LIDS := [1.0, 0.72, 0.42, 0.16, 0.0]
	const SHUT_FROM := 0.55
	const SHUT_IN := 0.45
	const LIFE := 2.5
	const FADE := 0.3
	static var _pictures: Array[ImageTexture] = []
	var clock := 0.0

	func _init() -> void:
		z_index = 8
		if _pictures.is_empty():
			for open: float in LIDS:
				_pictures.append(ImageTexture.create_from_image(PaleEye._paint(open, LARGE)))

	func _process(delta: float) -> void:
		clock += delta
		if clock >= LIFE:
			queue_free()
			return
		queue_redraw()

	func lid() -> int:
		return clampi(floori((clock - SHUT_FROM) / SHUT_IN * float(LIDS.size() - 1)) + 1, 0, LIDS.size() - 1) if clock >= SHUT_FROM else 0

	func _draw() -> void:
		var tex := _pictures[lid()]
		var a := minf(clock / FADE, (LIFE - clock) / FADE)
		draw_texture(tex, (-tex.get_size() * 0.5).round(), Color(1, 1, 1, ceilf(clampf(a, 0.0, 1.0) * 4.0) / 4.0))
