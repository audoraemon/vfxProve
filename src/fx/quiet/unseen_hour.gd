class_name UnseenHourFx
extends FxTimeline
## Unseen Hour (Veil, Tier III): a patch of the town nobody can see into. T_FALL after the cast, and for VEIL_TIME,
## nothing within RADIUS of the click is seen (Crowd.veil()): a power cast there raises no alarm and nobody looks up
## at it, a death or a collapse there brings no one and is not counted against the god, no danger there is marked,
## no fire there is fought. The people inside go on as they were -- walking, trading, standing guard -- and whatever
## is done to them is done. The veil does not hold the eye out of it: a danger from outside still frightens those
## inside. Quiet when cast; nothing of it is seen but by the god, as an evening over the ground, and (review round, ruling VRC1) a thin
## dark gauze thrown from the click that hangs over the whole circle for as long as the veil lasts.
## Level 5, Eyes Within (Veil ability levels, A3): from the fall to the rise the watch within radius + EYE_RING is eyed (the Pale Eye,
## open-ended, closed when he leaves that ring); everyone within radius joins the cast's insiders, and an insider who walks out of
## the circle is blind for LEAVER_BLIND seconds (Person.blind_for) and leaves the list. The rise and teardown close every eye; the lift
## blinds nobody (VL15). Polled every TICK s.

const RADIUS := 5.0
const VEIL_TIME := 20.0
const T_FALL := 0.7
const KEY := "unseen"
const TICK := 0.25
const EYE_RING := 4.0
const LEAVER_BLIND := 6.0
const DUSK_LIFE := [Color("8d90a6"), Color("4d5068"), Color("262838"), Color(0.06, 0.06, 0.10, 0.5)]

## Whether the veil is down now.
var veiled := false
## The god's blanket over the veiled ground (screen space, overhead_back); null until staged.
var blanket: Blanket
## This cast's size: RADIUS and VEIL_TIME in the light, VeilRules.SIZES' dark numbers when cast in the dark.
var radius := RADIUS
var veil_time := VEIL_TIME

var _twist := false
var _watching := false
var _acc := 0.0
## The watch eyed now, and those who have been inside the circle and not yet walked out (instance id -> Person).
var _eyed := {}
var _insiders := {}
## The still air under the veil, heard while it lies.
var _air: HeldSound


func _build() -> void:
	radius = VeilParts.size(self, "unseen", "RADIUS")
	veil_time = VeilParts.size(self, "unseen", "VEIL_TIME")
	duration = T_FALL + veil_time + 1.0
	busy = T_FALL
	at(T_FALL, _fall)
	at(T_FALL + veil_time, _draw_off)
	_twist = PowerBook.twist_at(extra, "unseen")
	if _twist:
		at(T_FALL + veil_time, _lift)
	ctx.play(&"q_unseen", origin)
	# The blanket is thrown from the click now and lands as the veil falls; its shadow and hem lie on the ground under it. Drawing
	# only: built on whatever layers the context has (none in a bare one), staged or not.
	var layer: Node2D = ctx.overhead_back if ctx.overhead_back != null else ctx.overhead
	if layer != null:
		blanket = Blanket.new()
		blanket.fx = self
		blanket.position = Iso.ground_to_screen(origin).round()
		# Absolute 4 (VRF1): over the world (roofs and people, 0-1) and Evernight's night (2-3), under the aim (Targeting, 5).
		blanket.z_as_relative = false
		blanket.z_index = 4
		track(blanket, layer)
	if ctx.ground != null:
		var hem := Hem.new()
		hem.fx = self
		hem.position = origin
		hem.z_index = 3
		track(hem, ctx.ground)
	if not DominionParts.staged(self):
		return
	# Dusk gathers from above into the middle.
	var down := FxParts.particles(self, ctx.overhead, Iso.ground_to_screen(origin) + Vector2(0, -40), PixelParticles.Shape.PUFF, DUSK_LIFE)
	down.drag = 1.0
	down.gravity = 40.0
	down.burst(24, {"radius": 30.0, "speed": Vector2(6, 20), "dir": PixelParticles.Dir.INWARD, "alt": Vector2(0, 10),
		"alt_speed": Vector2(-20, 0), "life": Vector2(0.5, 0.8), "size": Vector2(2, 3), "size_end_mul": 0.4})


func _fall() -> void:
	veiled = true
	_air = HeldSound.start(ctx, &"q_unseen_hold", origin)
	if ctx.crowd != null:
		ctx.crowd.veil(origin, radius, veil_time)
		VeilParts.land(self, origin, radius)
		if _twist:
			_watching = true
			_tick()
	if not DominionParts.staged(self):
		return
	# The veil settles: the air over the place stands still and heavy.
	var haze := FxParts.heat_haze(self, Iso.ground_to_screen(origin), Iso.radius_to_screen(radius).x * 0.9, 0.9)
	haze.life = veil_time + 0.5
	var eye := VeilCastLooks.ClosingEye.new()
	eye.position = (Iso.ground_to_screen(origin) + Vector2(0, -50)).round()
	track(eye, ctx.overhead)


## The veil is drawn off and the town is heard again (sound only).
func _draw_off() -> void:
	_hush(1.4)
	ctx.play(&"q_unseen_off", origin)


func _hush(seconds: float) -> void:
	if _air != null:
		_air.let_go(seconds)
	_air = null


func _rise() -> void:
	veiled = false


## Eyes Within: one poll. The watch within the eye ring is eyed (and unmarked when he leaves it); everyone within the circle joins the
## insiders; an insider now outside it (alive, out of doors, not one the town spares) is blind for LEAVER_BLIND seconds and is let go.
func _tick() -> void:
	var crowd := ctx.crowd
	if crowd == null or ctx.field == null:
		return
	var in_ring := {}
	for e in ctx.field.in_radius(origin, radius + EYE_RING):
		var p := e as Person
		if p == null or not p.is_alive() or p.inside:
			continue
		var id := p.get_instance_id()
		if p.ground_pos.distance_to(origin) <= radius:
			_insiders[id] = p
		if crowd.is_watch(p):
			in_ring[id] = p
			if not _eyed.has(id):
				PaleEye.mark(self, p, KEY, INF)
				_eyed[id] = p
	for id in _eyed.keys():
		var q: Person = _eyed[id] if is_instance_valid(_eyed[id]) else null
		if not in_ring.has(id):
			if is_instance_valid(q):
				PaleEye.unmark(self, q)
			_eyed.erase(id)
	for id in _insiders.keys():
		var w: Person = _insiders[id] if is_instance_valid(_insiders[id]) else null
		if not is_instance_valid(w) or not w.is_alive():
			_insiders.erase(id)
		elif not w.inside and w.ground_pos.distance_to(origin) > radius:
			if not crowd.spared(w):
				w.blind_for(LEAVER_BLIND)
			_insiders.erase(id)


## The rise: every eye of the cast closes, the list is let go, nobody is blinded by the lift (VL15).
func _lift() -> void:
	_rise()
	_undo()


func _undo() -> void:
	_watching = false
	if not _eyed.is_empty() or _twist:
		PaleEye.release(self)
	_eyed.clear()
	_insiders.clear()


func _fx_process(delta: float) -> void:
	if not _watching:
		return
	_acc += delta
	while _acc >= TICK:
		_acc -= TICK
		_tick()


func _finish() -> void:
	_hush(0.3)
	_undo()
	super._finish()


func _exit_tree() -> void:
	_hush(0.3)
	_undo()
	super._exit_tree()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_hush(0.3)
		_undo()


## How far the blanket has spread (0 at the click .. 1 at the veil's edge): thrown out over Blanket.THROW, a little past the edge
## before it settles back onto the circle; it billows a little wider as it lifts at the end.
func spread() -> float:
	var u := clampf(t / Blanket.THROW, 0.0, 1.0)
	var k := u * (2.0 - u) + 0.1 * sin(PI * u) * u
	return maxf(k, 0.04) * (1.0 + 0.12 * lifting())


## How far the blanket has lifted away at the end (0 while it hangs .. 1 gone), over the last second of the cast.
func lifting() -> float:
	return clampf(t - T_FALL - veil_time, 0.0, 1.0)


## The evening under the gauze (living_shadow.gdshader; ground units, ctx.ground): a light shade over the stones that follows the sheet out to
## the veil's true edge and lifts with it. Its edge hardly wanders, so the circle can be read off it.
class Hem extends Node2D:
	const SHADER := preload("res://shaders/living_shadow.gdshader")
	const ROOM := 0.9
	## How dark the evening is: two steps, people and marks stay plain.
	const DEEP := 0.56
	var fx: UnseenHourFx
	var _mat := ShaderMaterial.new()

	func _ready() -> void:
		_mat.shader = SHADER
		material = _mat
		_mat.set_shader_parameter(&"r", fx.radius)
		_mat.set_shader_parameter(&"room", ROOM)
		_mat.set_shader_parameter(&"deep", DEEP)
		_mat.set_shader_parameter(&"rag", 0.3)
		_mat.set_shader_parameter(&"seed", fposmod(position.x * 3.7 + position.y * 1.9, 61.0))
		_show()

	func _process(_delta: float) -> void:
		# Its cast freed outright (outside the tree, no _exit_tree): it goes too.
		if not is_instance_valid(fx) or fx.t > fx.duration:
			queue_free()
			return
		_show()

	func _show() -> void:
		_mat.set_shader_parameter(&"u_time", fx.t)
		_mat.set_shader_parameter(&"grow", minf(fx.spread(), 1.05))
		_mat.set_shader_parameter(&"fade", clampf(fx.t / 0.3, 0.0, 1.0) * (1.0 - fx.lifting()))

	func _draw() -> void:
		var half := fx.radius + ROOM
		draw_texture_rect(EvernightSky.white(), Rect2(-half, -half, half * 2.0, half * 2.0), false)


## The blanket (spec 5, ruling VRC1; redrawn 2027-01-01 as real cloth): a wide, thin, dark gauze hanging over the veiled circle in screen
## space, raised above the ground so it reads as hanging over the town, not lying on it. Thrown from the click it spreads to the veil's
## edge, settles with a slow ripple, hangs by nine points of its edge with pleats and sagging folds, and lifts away at the end. Thin enough
## that people and roofs under it stay readable. One quad (night_gauze.gdshader), which reads the same height() as here.
class Blanket extends Node2D:
	const SHADER := preload("res://shaders/night_gauze.gdshader")
	## How long the throw takes from the click to the edge (it lands a little after the veil falls).
	const THROW := T_FALL + 0.6
	## How high the sheet hangs at its middle, and how far its edge droops from there, in screen pixels.
	const LIFT := 30.0
	const DROOP := 16.0
	## How high the throw arcs on its way out, and how far it lifts away at the end.
	const ARC := 34.0
	const AWAY := 70.0
	## The edge's scallops (where it sags between the points it hangs from), and the room its loose threads hang in.
	const SCALLOPS := 9
	const FRINGE := 14.0
	## The widest it gets (spread()), for the quad.
	const WIDEST := 1.14
	## 1 when the game runs headless (nothing is drawn), 0 when not, -1 not asked yet.
	static var _headless := -1
	var fx: UnseenHourFx
	var _mat := ShaderMaterial.new()
	var _box := Rect2()

	func _ready() -> void:
		_mat.shader = SHADER
		material = _mat
		var semi := Iso.radius_to_screen(fx.radius) * WIDEST
		var up := semi.y + LIFT + ARC + 10.0
		_box = Rect2(-semi.x - 6.0, -up, semi.x * 2.0 + 12.0, up + semi.y + FRINGE)
		_box = Rect2(_box.position.floor(), _box.size.ceil())
		_mat.set_shader_parameter(&"span", _box.size)
		_mat.set_shader_parameter(&"click", -_box.position)
		_mat.set_shader_parameter(&"seed", fposmod(position.x * 0.37 + position.y * 0.19, 61.0))
		_show()

	func _process(_delta: float) -> void:
		# Its cast freed outright (outside the tree, no _exit_tree): it goes too.
		if not is_instance_valid(fx) or fx.t > fx.duration:
			queue_free()
			return
		# Nothing to draw when the game runs headless (scripted rows: no rule reads the sheet).
		if not headless():
			_show()

	static func headless() -> bool:
		if _headless < 0:
			_headless = 1 if DisplayServer.get_name() == "headless" else 0
		return _headless == 1

	## How high its middle hangs now, how far its edge droops now, how strong the landing's ripple still is.
	func lifted() -> float:
		var u := clampf(fx.t / THROW, 0.0, 1.0)
		return LIFT * u + ARC * sin(PI * u) + AWAY * pow(fx.lifting(), 2.0)

	func droop() -> float:
		return DROOP * (1.0 - 0.7 * fx.lifting())

	func ripple() -> float:
		return 7.0 * exp(-(fx.t - THROW) * 0.8) if fx.t > THROW else 0.0

	## The sheet's height above the ground (screen pixels) at `rho` (0 middle .. 1 edge) and angle `ang`, now. The shader's height() is the same.
	func height(rho: float, ang: float) -> float:
		# The edge sags most between the points it hangs from, less as it lifts away.
		var scallop := 0.6 + 0.4 * (0.5 - 0.5 * cos(float(SCALLOPS) * ang))
		var z := lifted() - droop() * pow(rho, 3.0) * scallop
		# The landing's ripple runs out from the middle and dies away; then only a slow breath stirs it.
		z += ripple() * sin(rho * 9.0 - maxf(fx.t - THROW, 0.0) * 5.0) * rho
		return z + 2.0 * sin(fx.t * 1.1 + rho * 4.0 + ang * 2.0) * rho

	func _show() -> void:
		_mat.set_shader_parameter(&"semi", Iso.radius_to_screen(fx.radius) * fx.spread())
		_mat.set_shader_parameter(&"lift", lifted())
		_mat.set_shader_parameter(&"droop", droop())
		_mat.set_shader_parameter(&"ripple", ripple())
		_mat.set_shader_parameter(&"run", maxf(fx.t - THROW, 0.0) * 5.0)
		_mat.set_shader_parameter(&"clock", fx.t)
		_mat.set_shader_parameter(&"fade", clampf(fx.t / 0.25, 0.0, 1.0) * (1.0 - fx.lifting()))

	func _draw() -> void:
		draw_texture_rect(EvernightSky.white(), _box, false)
