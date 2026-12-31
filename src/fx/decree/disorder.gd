class_name DisorderFx
extends FxTimeline
## Disorder (Decree, Tier III; spec 5.6): for HOLD_TIME, in a circle of RADIUS round the click, every choice goes wrong.
## Nobody is pushed or controlled: each one decides, and decides wrongly. The effect only lays the law (a LawZone of kind
## DISORDER on the crowd, T_LAND after the cast, stepped on the effect's own clock) and shows where it holds; the town's
## own choice points ask it (Crowd.in_law()) and choose wrongly for whoever stands in it:
## - the frightened run toward the danger, not away (Person._flee_local);
## - a guard goes for the farthest one in his sight, not the nearest (Person's fight pick; the Escort type's watchers);
## - a shelter's door leads back out: no building takes him in (ShelterManager.try_shelter);
## - the way out is the farthest gate (EvacuationManager.choose), and no second thought turns him back (_recheck).
## None of it is a roll: the wrong choice is the worst by distance. Loud: a crooked bell tolls T_TOLL after the law
## lands, and that is when its danger lands (PowerBook.IMPACT), so the frightened it reaches already choose wrongly.
## The law shows on the ground for its 15 s: a law cut crooked, its slabs knocked out of their places, over which the ground itself no longer
## keeps its own law: paving stones hang in the air, dust falls upward, and the bell that tolls hangs mouth up. At the lift it all comes down.

const RADIUS := 5.0
const HOLD_TIME := 15.0
## The proclamation, then the law lands; the bell tolls after it.
const T_LAND := 0.6
const T_TOLL := 0.25
## The ring fades this long once the law lifts (look only).
const FADE := 0.6

## The law on the place (LawZone, DISORDER): laid at T_LAND, lifted at the end. null before.
var law: LawZone

var _cut: LawCut
var _loose: Loose
## The two bowls beating out of tune while the law holds (a looping cue, faded at the lift).
var _drone: Node

## Bad Counsel (level 5): this cast's twist (PowerBook.twist_at), read once in _build.
var _twist := false
## Bad Counsel: whoever stood inside the law at the last step (Person -> true), and whoever has already carried it out
## of this cast (Person -> true; once per person per cast). Both are only this cast's own bookkeeping.
var _members := {}
var _carried := {}
## How long a leaver carries the disorder, seconds.
const CARRY_TIME := 8.0


## This cast's numbers at its ability level (the consts at level 1). The circle is the level's RADIUS times the share of it the aim's
## mouse wheel sized it to (extra "area", Targeting.wheel_area(); whole when not given).
var lv_radius := RADIUS
var lv_hold_time := HOLD_TIME


func _build() -> void:
	lv_radius = float(PowerBook.stat(extra, "disorder", "RADIUS", RADIUS)) * float(extra.get("area", 1.0))
	lv_hold_time = float(PowerBook.stat(extra, "disorder", "HOLD_TIME", HOLD_TIME))
	_twist = PowerBook.twist_at(extra, "disorder")
	duration = T_LAND + lv_hold_time + FADE
	busy = T_LAND + T_TOLL
	at(T_LAND, _land)
	at(T_LAND + T_TOLL, _toll)
	at(T_LAND + lv_hold_time, _lift)
	ctx.play(&"di_bell", origin)
	if DominionParts.staged(self):
		_cut = DecreeParts.carve(self, origin, lv_radius, LawCut.Sign.BELL, minf(1.9, lv_radius * 0.42), T_LAND)
		_cut.set_param(&"broken", 1.0)


## The law lands: from now on every choice made inside goes wrong.
func _land() -> void:
	law = LawZone.circle(origin, lv_radius, [LawZone.DISORDER], lv_hold_time)
	law.stepped_by_holder = true
	if ctx.crowd != null:
		ctx.crowd.add_law(law, self)
	else:
		law.hold_by(self)
	_drone = ctx.play(&"di_drone", origin)
	if not DominionParts.staged(self):
		return
	_loose = Loose.new()
	_loose.fx = self
	_loose.z_index = 4
	_loose.add_to_group(SolarisPit.GROUP)  # its stones lie there a while after the cast
	# On the ground, under the houses: a stone that hangs behind a wall is behind it. Drawn in screen pixels.
	_loose.transform = ctx.ground.transform.affine_inverse() * Transform2D(0.0, Iso.ground_to_screen(origin).round())
	ctx.ground.add_child(_loose)


## The bell tolls, mouth up over the middle, and the light in the cut leaps.
func _toll() -> void:
	if not DominionParts.staged(self):
		return
	if is_instance_valid(_cut):
		_cut.flare(0.45, 1.2)
	var bell := Bell.new()
	bell.position = Iso.ground_to_screen(origin).round()
	bell.z_index = 8
	track(bell, ctx.overhead)


## The law lifts: every choice goes right again.
func _lift() -> void:
	_forget()
	if law != null:
		if ctx.crowd != null:
			ctx.crowd.remove_law(law)
		else:
			law.lift()
	_still(0.6)
	if t >= T_LAND + lv_hold_time:
		ctx.play(&"di_lift", origin)
	if is_instance_valid(_cut):
		_cut.cool()
	if is_instance_valid(_loose):
		_loose.drop()


## The drone fades over `seconds`, if the voice is still this law's.
func _still(seconds: float) -> void:
	if _drone != null and is_instance_valid(_drone) and _drone.get_meta(&"cue", &"") == &"di_drone":
		ctx.fade_out(_drone, seconds)
	_drone = null


## Cut short (an act of the night ends): the law is lifted with it.
func end_now() -> void:
	if not finished and law != null and law.alive():
		_lift()
	_forget()
	super()


func _finish() -> void:
	_forget()
	_still(0.3)
	super()


func _exit_tree() -> void:
	_forget()
	_still(0.3)
	super()


func _fx_process(delta: float) -> void:
	if law == null or not law.alive():
		return
	# The law's clock starts when it lands, so it holds to the last frame before the lift.
	var dt := minf(delta, t - T_LAND)
	if ctx.crowd != null:
		ctx.crowd.step_law(law, dt)
	else:
		law.step(dt, [], [])
	if _twist:
		_counsel()


## Bad Counsel: whoever stood inside last step and stands outside now carries the disorder out with them, CARRY_TIME
## seconds, once per person per cast (Person.carried_laws, run down by the person himself). Only the cast's own
## members are looked at, never the whole town; a newcomer joins them when he is seen inside. The carrier spreads
## nothing: standing near one is not standing in a law.
func _counsel() -> void:
	if law == null or not law.alive():
		return
	for p: Variant in _members.keys():
		if not is_instance_valid(p) or not p.is_alive():
			_members.erase(p)
		elif not law.contains(p.ground_pos):
			_members.erase(p)
			if not _carried.has(p):
				_carried[p] = true
				p.carried_laws[LawZone.DISORDER] = maxf(float(p.carried_laws.get(LawZone.DISORDER, 0.0)), CARRY_TIME)
	if ctx.field == null:
		return
	for e in ctx.field.in_rect(law.bounds()):
		var p := e as Person
		if p != null and p.is_alive() and law.contains(p.ground_pos):
			_members[p] = true


## The twist leaves nothing behind: its bookkeeping is dropped (a carried law is the person's own and runs out by itself).
func _forget() -> void:
	_members.clear()
	_carried.clear()


## How much of the ring shows: up as the law lands, whole while it holds, gone as it lifts.
func shown() -> float:
	if t < T_LAND:
		return 0.0
	if t < T_LAND + lv_hold_time:
		return clampf((t - T_LAND) / 0.3, 0.0, 1.0)
	return clampf(1.0 - (t - T_LAND - lv_hold_time) / FADE, 0.0, 1.0)


## The bell, hung mouth up from nothing: it swings, its clapper standing in its mouth, tolls, and then falls -- upward, out of sight.
class Bell extends Node2D:
	const UP := 62.0
	const RISES := 0.28
	const HANGS := 1.7
	const GONE := 0.8
	var age := 0.0

	func _process(delta: float) -> void:
		age += delta
		if age > HANGS + GONE:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var come := 1.0 - pow(1.0 - clampf(age / RISES, 0.0, 1.0), 3.0)
		var go := maxf(age - HANGS, 0.0)
		var up := UP * come + 620.0 * go * go
		var a := minf(clampf(age / 0.12, 0.0, 1.0), clampf((GONE - go) / 0.25, 0.0, 1.0))
		var lean := 24.0 * sin(age * 5.2 + 0.9) * exp(-age * 0.55)
		LawArt.shade(self, Vector2.ZERO, 28.0 - minf(up * 0.06, 14.0), 0.40 * a)
		LawArt.bell(self, Vector2(0.0, -up), lean, true, Color(1.0, 1.0, 1.0, a))


## What has come loose: slabs of the paving, lifted out of the ground where it is open, that hang and turn over their own shadows as long as the
## law holds; grit and dust between them that fall upward. drop(): they weigh something again, fall, break and lie there a while. Nothing is
## rolled: places, sizes and turns follow the order they were laid out in.
class Loose extends Node2D:
	const MOST := 40
	const FALL := 760.0
	const LIES := 6.0
	const SINKS := 1.0
	var fx: DisorderFx
	## Each: [foot (px from this node), how high it hangs, kind, its own beat, when it comes loose].
	var _slabs: Array = []
	var _rising: PixelParticles
	var _grit: PixelParticles
	var _age := 0.0
	var _dropped := -1.0
	var _landed := PackedByteArray()
	var _middle := Vector2.ZERO

	func _ready() -> void:
		var r := fx.lv_radius
		_middle = Iso.ground_to_screen(fx.origin).round()
		for i in 90:
			if _slabs.size() >= MOST:
				break
			# Round the rim first, then inward, by the golden angle.
			var rim := i % 3 != 2
			var far := r * (0.90 - 0.10 * fposmod(float(i) * 0.381966, 1.0)) if rim else r * sqrt(0.08 + 0.56 * fposmod(float(i) * 0.754878, 1.0))
			var g := fx.origin + Vector2.from_angle(float(i) * 2.399963) * far
			if not _open(g):
				continue
			_slabs.append([Iso.ground_to_screen(g).round() - _middle, 9.0 + 25.0 * fposmod(float(i) * 0.569840, 1.0), i,
				float(i) * 1.7, 0.45 * fposmod(float(i) * 0.618034, 1.0)])
		_landed.resize(_slabs.size())
		_rising = DecreeParts.grains(fx, fx.ctx.overhead_back, _middle, PixelParticles.Shape.PUFF, DecreeParts.STONE_DUST)
		_rising.gravity = -70.0
		_rising.auto_free = false
		_grit = DecreeParts.grains(fx, fx.ctx.overhead_back, _middle, PixelParticles.Shape.SQUARE, DecreeParts.CHIPS)
		_grit.gravity = -95.0
		_grit.auto_free = false
		_grit.shadows = true
		var reach := r * FxParts.PX_PER_UNIT_MAJOR * 0.92
		_rising.spec = {"radius": reach, "alt_speed": Vector2(1, 10), "life": Vector2(0.9, 1.6), "size": Vector2(1.5, 3), "size_end_mul": 0.7}
		_grit.spec = {"radius": reach, "alt_speed": Vector2(0, 8), "life": Vector2(0.8, 1.35), "size": Vector2(1, 2.2)}
		_rising.rate = 5.0 * r
		_grit.rate = 7.0 * r
		_rising.emitting = true
		_grit.emitting = true

	## Open ground: nothing stands there for a slab to come up through.
	func _open(g: Vector2) -> bool:
		if DecreeParts.wet(g):
			return false
		if fx.ctx.env == null:
			return true
		for s in fx.ctx.env.near(g, 0.5):
			if is_instance_valid(s) and not s.destroyed and s.footprint.grow(0.35).has_point(g):
				return false
		return true

	func drop() -> void:
		if _dropped >= 0.0:
			return
		_dropped = _age
		for p: Variant in [_rising, _grit]:
			if is_instance_valid(p):
				(p as PixelParticles).emitting = false
				(p as PixelParticles).gravity = FALL * 0.5

	func _process(delta: float) -> void:
		_age += delta
		if _dropped < 0.0 and (not is_instance_valid(fx) or fx.finished):
			drop()
		if _dropped >= 0.0 and _age - _dropped > LIES:
			queue_free()
			return
		if _dropped < 0.0 or _age - _dropped < 1.0 or _age - _dropped > LIES - SINKS:
			queue_redraw()

	func _height(i: int) -> float:
		var s: Array = _slabs[i]
		var since := _age - float(s[4])
		if since <= 0.0:
			return -1.0
		var k := clampf(since / 0.9, 0.0, 1.0)
		var h := float(s[1]) * (1.0 - pow(1.0 - k, 3.0) + 0.16 * sin(k * PI)) + 2.2 * sin(_age * 1.3 + float(s[3])) * k
		if _dropped >= 0.0:
			var f := _age - _dropped
			h -= 0.5 * FALL * f * f
			if h <= 0.0 and _landed[i] == 0:
				_landed[i] = 1
				if i % 2 == 0 and is_instance_valid(_rising):
					_rising.burst(3, {"offset": s[0], "radius": 6.0, "speed": Vector2(10, 40), "alt_speed": Vector2(6, 22),
						"life": Vector2(0.3, 0.6), "size": Vector2(2, 4), "size_end_mul": 1.6})
		return maxf(h, 0.0)

	func _draw() -> void:
		var sink := 0.0
		if _dropped >= 0.0:
			sink = ceilf(clampf((_age - _dropped - LIES + SINKS) / SINKS, 0.0, 1.0) * 5.0) / 5.0
		var heights := PackedFloat32Array()
		# The holes they came out of, and their shadows there.
		for i in _slabs.size():
			var h := _height(i)
			heights.append(h)
			if h < 0.0:
				continue
			var foot: Vector2 = _slabs[i][0]
			LawArt.shade(self, foot, 9.0 - minf(h * 0.12, 4.0), 0.46 * (1.0 - sink))
		var turn_now := _age if _dropped < 0.0 else _dropped
		for i in _slabs.size():
			if heights[i] < 0.0:
				continue
			var s: Array = _slabs[i]
			var turn := 0.05 * float(s[3]) + 0.06 * turn_now * (1.0 if i % 2 == 0 else -1.0)
			LawArt.slab(self, int(s[2]), (s[0] as Vector2) + Vector2(0.0, -heights[i] - 5.0), turn, Color(1.0, 1.0, 1.0, 1.0 - sink))
