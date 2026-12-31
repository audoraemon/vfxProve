class_name BreathFx
extends FxTimeline
## Breathing Is Prohibited (Decree, Tier I; spec 5.2): the air goes out of a circle of RADIUS round the click for
## HOLD_TIME, T_LAND after the cast. It shimmers grey-gold and sound dies inside it. Whoever stands inside, or walks in,
## chokes: clutches his throat (Person.scream()) and runs for the nearest edge (Person.panic() from the middle: the run
## goes straight out). CHOKE seconds inside kills (damage kind choke, a quiet collapse); leaving saves him, and stepping
## back in starts the CHOKE seconds again. Any role chokes, soldiers and inquisitors too. One standing where nobody can
## leave (a NO LEAVING law: Leaving Is Prohibited's cell) has nowhere to run: he clutches his throat where he stands, so
## the two together are a sure kill. One indoors is left alone. Hounds and other Visitors
## flee it (Visitors asks the law) and never die of it. The law itself is a LawZone (NO BREATH) laid on the crowd, which
## the town's choices can ask (Crowd.in_law()); this effect steps it on its own clock and keeps its own books: `choking`,
## each one's seconds inside. Who dies follows how long each has stood inside, never a roll. Loud.

const RADIUS := 2.5
const HOLD_TIME := 8.0
const CHOKE := 3.0
## The proclamation, then the air goes out.
const T_LAND := 0.5
## How long one who starts to choke clutches his throat before he runs.
const CLUTCH := 0.35
## The air comes back over this long once the law lifts (look only).
const FADE := 0.6
## The air itself, where it is seen to run (look only).
const AIR := [Color(0.96, 0.98, 1.0, 0.75), Color(0.90, 0.94, 0.98, 0.45), Color(0.86, 0.90, 0.95, 0.20)]
## Leeway on the CHOKE seconds, for clocks summed frame by frame.
const EPS := 0.0001

## Whoever chokes now: Person -> seconds inside since he last came in.
var choking := {}
## The law on the place (LawZone, NO BREATH): laid when the air goes, lifted at the end. null before.
var law: LawZone

## Those choking where they stand (nowhere to run), so each is told once.
var _rooted := {}
var _hush: Hush
var _cut: LawCut

## Level 5 twist (Nobody May Leave): a NO LEAVING law of STAY_TIME seconds laid with the air, so none can run until it
## lifts and the choking has run most of its course. Held by the cast; lifted at the end of the cast, at its early
## end and when it is freed.
const STAY_TIME := 2.0
var _twist := false
var _stay: LawZone

## The airless hush while the law holds (a looping cue, faded as the air comes back), and when the next gasp and the next
## gulp of air may sound: one of each at most every BREATH_SOUND_GAP, however many choke or win free.
const BREATH_SOUND_GAP := 0.4
var _void: Node
var _next_gasp := 0.0
var _next_breathe := 0.0


## This cast's numbers at its ability level (the consts at level 1). The circle is the level's RADIUS times the share of it the aim's
## mouse wheel sized it to (extra "area", Targeting.wheel_area(); whole when not given).
var lv_radius := RADIUS
var lv_hold_time := HOLD_TIME


func _build() -> void:
	lv_radius = float(PowerBook.stat(extra, "breath", "RADIUS", RADIUS)) * float(extra.get("area", 1.0))
	lv_hold_time = float(PowerBook.stat(extra, "breath", "HOLD_TIME", HOLD_TIME))
	_twist = PowerBook.twist_at(extra, "breath")
	duration = T_LAND + lv_hold_time + FADE
	busy = T_LAND
	at(T_LAND, _land)
	at(T_LAND + lv_hold_time, _lift)
	ctx.play(&"br_hush", origin)
	if DominionParts.staged(self):
		_cut = DecreeParts.carve(self, origin, lv_radius, LawCut.Sign.BREATH, minf(lv_radius * 0.52, 1.6), T_LAND)


## The air goes out.
func _land() -> void:
	law = LawZone.circle(origin, lv_radius, [LawZone.NO_BREATH], lv_hold_time)
	law.stepped_by_holder = true
	if ctx.crowd != null:
		ctx.crowd.add_law(law, self)
	else:
		law.hold_by(self)
	if _twist:
		_stay = LawZone.circle(origin, lv_radius, [LawZone.NO_LEAVING], STAY_TIME)
		_stay.stepped_by_holder = true
		# Held by the cast, lifted by its own exit (the crowd's one hook per holder is the air's).
		if ctx.crowd != null:
			ctx.crowd.add_law(_stay)
		_stay.hold_by(self)
	_choke(0.0)
	_void = ctx.play(&"br_void", origin)
	if not DominionParts.staged(self):
		return
	_hush = Hush.over(self)
	track(_hush, ctx.distort)
	# The air goes out of it, and takes the dust of the street along.
	_rush(1.0)
	DecreeParts.pulse(self, origin, lv_radius, Hush.HAZE_LIGHT, 0.5, 0.8)


## The air rushes out over the edge (`way` 1) or slams back into the middle (-1): dust along the ground, and streaks of it.
func _rush(way: float) -> void:
	var at := Iso.ground_to_screen(origin)
	var far := lv_radius * FxParts.PX_PER_UNIT_MAJOR
	var dir := PixelParticles.Dir.OUTWARD if way > 0.0 else PixelParticles.Dir.INWARD
	var dust := DecreeParts.grains(self, ctx.overhead_back, at, PixelParticles.Shape.PUFF, DecreeParts.STONE_DUST)
	dust.drag = 2.6
	var streaks := Streaks.new()
	streaks.position = at.round()
	streaks.far = far
	streaks.way = way
	track(streaks, ctx.overhead_back)
	for i in 3:
		var ring := far * ((0.35 + 0.3 * i) if way > 0.0 else (0.75 + 0.2 * i))
		dust.burst(14, {"radius": ring, "dir": dir, "speed": Vector2(60, 170), "alt": Vector2(1, 5), "alt_speed": Vector2(4, 22),
			"life": Vector2(0.5, 1.2), "size": Vector2(3, 6), "size_end_mul": 1.8})


## The air comes back: the law is lifted, and whoever was choking breathes again.
func _lift() -> void:
	_lift_stay()
	if law != null:
		if ctx.crowd != null:
			ctx.crowd.remove_law(law)
		else:
			law.lift()
	choking.clear()
	_rooted.clear()
	_quiet_void(0.5)
	if t >= T_LAND + lv_hold_time:
		ctx.play(&"br_return", origin)
	if DominionParts.staged(self):
		_rush(-1.0)
		if _cut != null and is_instance_valid(_cut):
			_cut.cool()


## The hush fades over `seconds`, if the voice is still this circle's.
func _quiet_void(seconds: float) -> void:
	if _void != null and is_instance_valid(_void) and _void.get_meta(&"cue", &"") == &"br_void":
		ctx.fade_out(_void, seconds)
	_void = null


## Cut short (an act of the night ends): the law is lifted with it.
func end_now() -> void:
	if not finished and law != null and law.alive():
		_lift()
	_lift_stay()
	super()


func _finish() -> void:
	_lift_stay()
	_quiet_void(0.3)
	super()


func _exit_tree() -> void:
	_lift_stay()
	_quiet_void(0.3)
	super()


## The seal on the air is lifted (once): this cast's own NO LEAVING law, and nobody else's.
func _lift_stay() -> void:
	if _stay == null:
		return
	if ctx != null and ctx.crowd != null:
		ctx.crowd.remove_law(_stay)
	else:
		_stay.lift()
	_stay = null


func _fx_process(delta: float) -> void:
	if law == null or not law.alive():
		return
	# The law's clock starts when the air goes, so it holds to the last frame before the lift.
	var dt := minf(delta, t - T_LAND)
	if _stay != null:
		if ctx.crowd != null:
			ctx.crowd.step_law(_stay, dt)
		if _stay.left <= LawZone.EPS:
			_lift_stay()
	if ctx.crowd != null:
		ctx.crowd.step_law(law, dt)
	else:
		law.step(dt, [], [])
	_choke(dt)


## One frame of the choking: whoever stands inside now chokes (a newcomer from 0, the rest `delta` more), whoever is
## not inside any more breathes again and is forgotten, and whoever has stood inside CHOKE seconds dies. One rooted by a
## NO LEAVING law that has lifted runs for the edge at once.
func _choke(delta: float) -> void:
	for e in ctx.field.in_rect(law.bounds()):
		var p := e as Person
		if p == null or p.inside or not law.contains(p.ground_pos):
			continue
		if choking.has(p):
			choking[p] = float(choking[p]) + delta
		else:
			choking[p] = 0.0
			_rooted.erase(p)
			_gasp(p)
		if not _rooted.has(p) and _held(p):
			# Nowhere to run: he clutches his throat where he stands until it is over.
			_rooted[p] = true
			p.scream(CHOKE - float(choking[p]) + 0.2)
		elif _rooted.has(p) and not _held(p):
			# The cell lifted mid-choke: there is somewhere to run again, and leaving still saves him.
			_rooted.erase(p)
			_gasp(p)
	for p: Variant in choking.keys():
		if not is_instance_valid(p) or not p.is_alive() or p.inside or not law.contains(p.ground_pos):
			# Out of the circle on his own feet, alive: a great gulp of air.
			if is_instance_valid(p) and p.is_alive() and not p.inside and t >= _next_breathe:
				_next_breathe = t + BREATH_SOUND_GAP
				ctx.play(&"br_breathe", p.ground_pos)
			choking.erase(p)
			_rooted.erase(p)
			continue
		if float(choking[p]) >= CHOKE - EPS:
			choking.erase(p)
			_rooted.erase(p)
			ctx.field.kill(p, &"choke", p.ground_pos)


## The first breath that will not come: he clutches his throat, then runs straight out for the nearest edge.
func _gasp(p: Person) -> void:
	if t >= _next_gasp:
		_next_gasp = t + BREATH_SOUND_GAP
		ctx.play(&"br_gasp", p.ground_pos)
	if _held(p):
		return
	p.panic(origin, lv_radius, &"choke", false)
	p.scream(CLUTCH)


## Whether `p` stands where nobody can leave.
func _held(p: Person) -> bool:
	return ctx.crowd != null and ctx.crowd.in_law(p, LawZone.NO_LEAVING)


## How much of the haze shows: up as the air goes, whole while the law holds, gone as the air comes back.
func shown() -> float:
	if t < T_LAND:
		return 0.0
	if t < T_LAND + lv_hold_time:
		return clampf((t - T_LAND) / 0.3, 0.0, 1.0)
	return clampf(1.0 - (t - T_LAND - lv_hold_time) / FADE, 0.0, 1.0)


## The circle without air: what lies in it loses its colour and the air shivers at its edge (shaders/airless.gdshader); the dust still in the
## air hangs where it was. Over each one choking, the air he has left: a bubble that empties. His breath is drawn out of him, over the edge.
class Hush extends QuadFx:
	const SH := preload("res://shaders/airless.gdshader")
	const HAZE_LIGHT := Color(0.86, 0.8, 0.62)
	## How high over a person's feet his breath is shown.
	const HEAD := 27.0
	const VAPOUR := [Color(0.95, 0.98, 1.0, 0.75), Color(0.90, 0.95, 1.0, 0.50), Color(0.86, 0.92, 1.0, 0.25)]
	const VAPOUR_EVERY := 0.12
	## The bubble's sizes: its picture's side, and how many steps it empties in.
	const SIDE := 11
	const STEPS := 9
	static var _bubbles: ImageTexture
	var fx: BreathFx
	var _vapour: PixelParticles
	var _next := 0.0
	var _motes: Motes

	## The ground circle's half width and half height on screen.
	static func half_axes(r := RADIUS) -> Vector2:
		return Vector2(r * 32.0 * sqrt(2.0), r * 16.0 * sqrt(2.0))

	static func over(on: BreathFx) -> Hush:
		var h := Hush.new()
		var half := half_axes(on.lv_radius)
		h.setup(SH, half * 2.26)
		h.fx = on
		h.position = Iso.ground_to_screen(on.origin).round()
		h.set_param(&"from", h.position)
		h.set_param(&"half_axes", half)
		h.set_param(&"amount", 0.0)
		return h

	func _ready() -> void:
		super()
		_vapour = DecreeParts.grains(fx, fx.ctx.overhead_back, position, PixelParticles.Shape.PUFF, VAPOUR)
		_vapour.auto_free = false
		_vapour.drag = 0.4
		_motes = Motes.new()
		_motes.fx = fx
		_motes.position = position
		_motes.z_index = 1
		fx.track(_motes, fx.ctx.distort)

	func _process(delta: float) -> void:
		super(delta)
		if fx.t > fx.duration:
			queue_free()
			return
		set_param(&"amount", fx.shown())
		if fx.t < _next:
			return
		_next = fx.t + VAPOUR_EVERY
		for body: Variant in fx.choking:
			if not is_instance_valid(body):
				continue
			var at := (body as Person).foot_px() - position
			var out := Vector2(at.x, at.y * 2.0).normalized() * 46.0
			_vapour.burst(1, {"offset": at, "alt": Vector2(15, 19), "alt_speed": Vector2(3, 12), "velocity": Vector2(out.x, out.y * 0.5),
				"life": Vector2(0.45, 0.9), "size": Vector2(1.6, 2.6), "size_end_mul": 2.0})

	## A bubble of air in STEPS stages, from full to empty: a thin dark rim that pales toward the light, the air in it nearly clear, a glint on
	## its upper left.
	static func bubbles() -> ImageTexture:
		if _bubbles != null:
			return _bubbles
		var img := Image.create_empty(SIDE * STEPS, SIDE, false, Image.FORMAT_RGBA8)
		var mid := SIDE / 2
		for n in STEPS:
			var full := 1.0 - float(n) / float(STEPS - 1)
			for y in SIDE:
				for x in SIDE:
					var d := Vector2(x - mid, y - mid).length()
					if d > 5.3:
						continue
					var lit := x + y < SIDE - 3
					var col := Color(0.72, 0.80, 0.86, 0.85) if lit else Color(0.12, 0.15, 0.20, 0.85)
					if d <= 4.3:
						# It empties from the top.
						var level := (float(y - mid) + 4.5) / 9.0
						if level >= 1.0 - full:
							col = Color(0.62, 0.78, 0.88, 0.85) if d > 3.2 or x + y > SIDE + 1 else Color(0.84, 0.92, 0.97, 0.70)
						else:
							col = Color(0.10, 0.12, 0.17, 0.30)
						if Vector2i(x, y) in [Vector2i(3, 3), Vector2i(4, 3), Vector2i(3, 4)]:
							col = Color("ffffff")
					img.set_pixel(n * SIDE + x, y, col)
		_bubbles = ImageTexture.create_from_image(img)
		return _bubbles


## Streaks of the air itself as it rushes out over the edge (`way` 1) or back in (-1), all in one draw call. They follow the order they are laid
## out in; nothing is rolled.
class Streaks extends Node2D:
	const COUNT := 36
	const LIVES := 0.42
	var far := 100.0
	var way := 1.0
	var _age := 0.0

	func _process(delta: float) -> void:
		_age += delta
		if _age > LIVES:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for i in COUNT:
			var k := _age / lerpf(0.20, LIVES, fposmod(float(i) * 0.754878, 1.0))
			if k >= 1.0:
				continue
			var out := Vector2.from_angle(float(i) * 2.399963) * Vector2(1.0, 0.5)
			var from := (0.35 + 0.3 * float(i % 3)) if way > 0.0 else (0.75 + 0.2 * float(i % 3))
			var speed := lerpf(170.0, 320.0, fposmod(float(i) * 0.618034, 1.0)) * way
			var head := out * (far * from + speed * _age) - Vector2(0.0, 4.0 + 22.0 * fposmod(float(i) * 0.381966, 1.0))
			points.append((head - out * speed * 0.07).round())
			points.append(head.round())
			colors.append(AIR[mini(int(k * AIR.size()), AIR.size() - 1)])
		if not points.is_empty():
			draw_multiline_colors(points, colors)


## The dust that hung in the air when it went: it stays exactly where it was, and drops when the air is back. And the bubbles.
class Motes extends Node2D:
	const COUNT := 34
	var fx: BreathFx

	func _process(_delta: float) -> void:
		if fx.t > fx.duration:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var a := fx.shown()
		if a <= 0.0:
			return
		var h := Hush.half_axes(fx.lv_radius)
		var over := maxf(fx.t - T_LAND - fx.lv_hold_time, 0.0)
		for i in COUNT:
			var ang := TAU * fposmod(float(i) * 0.618034, 1.0)
			var r := sqrt(fposmod(float(i) * 0.381966 + 0.11, 1.0)) * 0.93
			var up := 6.0 + 30.0 * fposmod(float(i) * 0.7548, 1.0)
			var p := Vector2(h.x * r * cos(ang), h.y * r * sin(ang)).round()
			up = maxf(up - 260.0 * over * over, 0.0)
			var big := 2.0 if i % 4 == 0 else 1.0
			draw_rect(Rect2(p, Vector2(big, 1.0)), Color(0.0, 0.0, 0.0, 0.28 * a))
			draw_rect(Rect2(p - Vector2(0.0, roundf(up)), Vector2(big, big)), Color(0.96, 0.95, 0.90, 0.80 * a))
		var tex := Hush.bubbles()
		for body: Variant in fx.choking:
			if not is_instance_valid(body):
				continue
			var gone := clampf(float(fx.choking[body]) / CHOKE, 0.0, 1.0)
			var at := ((body as Person).foot_px() - position + Vector2(0.0, -Hush.HEAD)).round()
			draw_texture_rect_region(tex, Rect2(at - Vector2(Hush.SIDE / 2, Hush.SIDE), Vector2(Hush.SIDE, Hush.SIDE)),
				Rect2(roundi(gone * (Hush.STEPS - 1)) * Hush.SIDE, 0, Hush.SIDE, Hush.SIDE), Color(1.0, 1.0, 1.0, a))
