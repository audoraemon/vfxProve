class_name NoLeaveFx
extends FxTimeline
## Leaving Is Prohibited (Decree, Tier I; spec 5.1): a cell of golden amber closes over a patch of ground. T_SEAL after
## the cast, and for HOLD_TIME, nobody and nothing within RADIUS of the click can leave it -- any role, hounds and other
## visitors too. Walking in is free, and whoever walks in afterwards is held as well. They are not held still and their
## minds are their own: they walk, flee, fight as they would, and at the edge they simply cannot go on (set back onto
## it; they hesitate and turn). One inside a building is left alone until it comes out. One carried more than CARRIED beyond the edge by something greater (a
## Mirrorfold, a blast) is free of it. The law itself is a LawZone (NO LEAVING) laid on the crowd, which holds them and
## answers the town's choices (Crowd.in_law()); this effect steps it on its own clock and keeps the books the missions
## read: `bound` (the people held, who wear the bars), `sealed` and `turned_back`. At the end the amber cracks and
## falls away in shards, which hurt no one. Quiet, but for the book entry's "alarm".

const RADIUS := 3.0
const HOLD_TIME := 15.0
const T_SEAL := 0.6
const CARRIED := LawZone.CARRIED
## At most this long after walking in one is bound (the cell takes in whoever stands inside every frame).
const JOIN_EVERY := 0.2
const TURN_EVERY := LawZone.TURN_EVERY
## How high the amber stands over the middle of the circle, in screen pixels.
const DOME_UP := 54.0
## The amber cracks for this long, then its shards fall and fade for FALL_TIME.
const CRACK_TIME := 0.15
const FALL_TIME := 0.65
const SHARDS := 22

## The bound: Person -> seconds until it may be turned back again.
var bound := {}
## Whether the law holds now, and how many times someone has been turned back at the edge.
var sealed := false
var turned_back := 0
## The law on the place (LawZone, NO LEAVING): laid at the seal, lifted at the end. null before the seal.
var law: LawZone
## The amber's shards once it has cracked (empty until then), each [from, velocity, spin, landing time, size, shape]:
## screen pixels from the circle's middle, pixels a second, radians a second, seconds after the crack.
var shards: Array = []

var _cell: Cell
var _cut: LawCut


## This cast's numbers at its ability level (the consts at level 1). The circle is the level's RADIUS times the share of it the aim's
## mouse wheel sized it to (extra "area", Targeting.wheel_area(); whole when not given).
var lv_radius := RADIUS
var lv_hold_time := HOLD_TIME
## Level 5 twist (Held for Trial): the people the cell frees at its end are named criminal for TRIAL_TIME.
const TRIAL_TIME := 15.0
var _twist := false
## Who was named at the end (Person), for the books and the tests.
var named: Array = []
## The amber's hum while the law holds (a looping cue, faded at the lift), and when the next turn at the edge may sound: one
## ting at most every TURN_SOUND_GAP, however many are turned back.
const TURN_SOUND_GAP := 0.5
var _hum: Node
var _next_turn := 0.0


func _build() -> void:
	lv_radius = float(PowerBook.stat(extra, "noleave", "RADIUS", RADIUS)) * float(extra.get("area", 1.0))
	lv_hold_time = float(PowerBook.stat(extra, "noleave", "HOLD_TIME", HOLD_TIME))
	_twist = PowerBook.twist_at(extra, "noleave")
	duration = T_SEAL + lv_hold_time + CRACK_TIME + FALL_TIME
	busy = T_SEAL
	at(T_SEAL, _seal)
	at(T_SEAL + lv_hold_time, _lift)
	ctx.play(&"q_noleave", origin)
	if DominionParts.staged(self):
		_cut = DecreeParts.carve(self, origin, lv_radius, LawCut.Sign.BARS, minf(lv_radius * 0.42, 1.5), T_SEAL)


func _seal() -> void:
	sealed = true
	law = LawZone.circle(origin, lv_radius, [LawZone.NO_LEAVING], lv_hold_time)
	law.stepped_by_holder = true
	if ctx.crowd != null:
		ctx.crowd.add_law(law, self)
	else:
		law.hold_by(self)
	_step_law(0.0)
	_hum = ctx.play(&"law_hum", origin)
	if not DominionParts.staged(self):
		return
	_cell = Cell.over(self)
	_cell.z_index = 4
	track(_cell, ctx.overhead_back)
	DecreeParts.pulse(self, origin, lv_radius, DecreeParts.GILT, 0.5, 1.0)


func _lift() -> void:
	sealed = false
	if _twist:
		_name_the_freed()
	if law != null:
		if ctx.crowd != null:
			ctx.crowd.remove_law(law)
		else:
			law.lift()
	for p: Variant in bound:
		if is_instance_valid(p):
			p.clear_badge()
	bound.clear()
	_crack()
	_hush(0.5)
	ctx.play(&"law_crack", origin)
	if _cut != null and is_instance_valid(_cut):
		_cut.cool()


func _fx_process(delta: float) -> void:
	if not sealed or law == null:
		return
	# The law's clock starts at the seal, so it holds to the last frame before the lift.
	_step_law(minf(delta, t - T_SEAL))


## One frame of the law, then the books: whoever it holds now is bound and wears the bars; whoever it has let go (or
## who has died or gone) is bound no more.
func _step_law(delta: float) -> void:
	if ctx.crowd != null:
		ctx.crowd.step_law(law, delta)
	else:
		law.step(delta, ctx.field.in_rect(law.bounds()), [])
	turned_back = law.turned_back
	if not law.turned.is_empty() and t >= _next_turn:
		_next_turn = t + TURN_SOUND_GAP
		ctx.play(&"law_turn", law.turned[0][1])
	if _cell != null and is_instance_valid(_cell):
		for e: Array in law.turned:
			var edge: Vector2 = e[1]
			_cell.strike((edge - origin).angle())
	var left := maxf(T_SEAL + lv_hold_time - t, 0.1)
	var held := 0
	for body: Variant in law.members:
		if not is_instance_valid(body):
			continue
		var p := body as Person
		if p == null:
			continue
		held += 1
		if not bound.has(p):
			p.set_badge(DecreeParts.BARS, DecreeParts.GILT, left)
		bound[p] = law.members[p]
	if bound.size() > held:
		for p: Variant in bound.keys():
			if not law.members.has(p):
				bound.erase(p)
				if is_instance_valid(p):
					p.clear_badge()


## The hum fades over `seconds`, if the voice is still this cell's.
func _hush(seconds: float) -> void:
	if _hum != null and is_instance_valid(_hum) and _hum.get_meta(&"cue", &"") == &"law_hum":
		ctx.fade_out(_hum, seconds)
	_hum = null


func _finish() -> void:
	_hush(0.3)
	super()


func _exit_tree() -> void:
	_hush(0.3)
	super()


## Held for Trial: whoever the cell holds at its end, and still stands inside it, is named criminal (LawMark) for TRIAL_TIME
## -- the faithful (ctx.rules.director.faithful) excepted. Every guard who sees one goes for him. Quiet: no alarm of its own.
func _name_the_freed() -> void:
	var faithful: Array = []
	if ctx.rules != null and is_instance_valid(ctx.rules) and ctx.rules.director != null:
		faithful = ctx.rules.director.faithful
	for p: Variant in bound:
		var who := p as Person
		if who == null or not is_instance_valid(who) or not who.is_alive() or who.inside:
			continue
		if who.ground_pos.distance_to(origin) > lv_radius + 0.5 or faithful.has(who):
			continue
		LawMark.set_law(who, LawMark.CRIMINAL, TRIAL_TIME, get_instance_id())
		named.append(who)


## The amber cracks: its shards, laid out over the dome by order (a golden-angle spread), never by a roll.
func _crack() -> void:
	shards.clear()
	var half := Cell.half_axes(lv_radius)
	for i in SHARDS:
		var round_at := TAU * fposmod(float(i) * 0.618034, 1.0)
		var up := lerpf(0.12, 1.2, fposmod(float(i) * 0.381966 + 0.17, 1.0))
		var from := Vector2(half.x * cos(up) * cos(round_at), half.y * cos(up) * sin(round_at) - DOME_UP * sin(up))
		var vel := Vector2(cos(round_at) * 34.0 * cos(up), -18.0 - 30.0 * sin(up))
		# It falls to the ground beneath it: from.y + vel.y * s + G * s^2 / 2 = floor.
		var drop := DOME_UP * sin(up)
		var land := (-vel.y + sqrt(vel.y * vel.y + 2.0 * Cell.FALL_G * drop)) / Cell.FALL_G
		var spin := (2.0 + float(i % 3)) * (1.0 if i % 2 == 0 else -1.0)
		shards.append([from, vel, spin, land, 4.0 + float(i % 3) * 2.0, i % 3])


## How much of the amber shows: up as the law lands, whole while it holds and as it cracks, gone once it has fallen.
func shown() -> float:
	if t >= T_SEAL + lv_hold_time + CRACK_TIME:
		return 0.0
	return clampf((t - T_SEAL) / 0.3, 0.0, 1.0)


## The cell: a dome of golden amber over the circle (shaders/amber_cell.gdshader), drawn over the people it holds. It grows out of the cut in
## the ground, rings where someone is turned back, cracks at the end, and falls to the ground beneath it in lumps that lie there a while.
class Cell extends QuadFx:
	const SH := preload("res://shaders/amber_cell.gdshader")
	const SH_DYE := preload("res://shaders/amber_dye.gdshader")
	const STRIKE_LIFE := 0.5
	const STRIKES := 8
	const FALL_G := 420.0
	## The amber's colours, for its lumps.
	const LUMPS := [Color(1.0, 0.82, 0.40), Color(0.96, 0.64, 0.18), Color(0.80, 0.44, 0.09)]
	var fx: NoLeaveFx
	## The same solid drawn first, as a dye over what lies behind it.
	var _dye: QuadFx
	var _strikes := PackedVector2Array()
	var _broken := false

	## The ground circle's half width and half height on screen.
	static func half_axes(r := RADIUS) -> Vector2:
		return Vector2(r * 32.0 * sqrt(2.0), r * 16.0 * sqrt(2.0))

	static func over(on: NoLeaveFx) -> Cell:
		var c := Cell.new()
		var h := half_axes(on.lv_radius)
		var tall := sqrt(h.y * h.y + DOME_UP * DOME_UP)
		var wide := Vector2(h.x * 2.0 + 4.0, tall + h.y + 4.0)
		var foot := Vector2(0.5, (tall + 2.0) / wide.y)
		c.setup(SH, wide, foot)
		c.fx = on
		c.position = Iso.ground_to_screen(on.origin).round()
		c._dye = QuadFx.new().setup(SH_DYE, wide, foot)
		c._dye.show_behind_parent = true
		c.add_child(c._dye)
		for q: QuadFx in [c, c._dye]:
			q.set_param(&"from", c.position)
			q.set_param(&"half_axes", h)
			q.set_param(&"up", DOME_UP)
			q.set_param(&"rise", 0.0)
		c._strikes.resize(STRIKES)
		c._strikes.fill(Vector2(0.0, -1.0))
		c.set_param(&"hits", c._strikes)
		return c

	## Someone is turned back at the edge, at `angle` (on the ground) from the middle.
	func strike(angle: float) -> void:
		var slot := 0
		for i in STRIKES:
			if _strikes[i].y < 0.0:
				slot = i
				break
			if _strikes[i].y > _strikes[slot].y:
				slot = i
		# On screen the ground circle is turned an eighth of a turn.
		_strikes[slot] = Vector2(angle + PI * 0.25, 0.0)

	func _process(delta: float) -> void:
		super(delta)
		var broke := fx.t - (T_SEAL + fx.lv_hold_time)
		if broke >= CRACK_TIME:
			if not _broken:
				_broken = true
				DecreeParts.leave_lumps(fx, position, fx.shards, LUMPS, FALL_G)
			queue_free()
			return
		for q: QuadFx in [self, _dye]:
			q.set_param(&"rise", fx.shown())
			q.set_param(&"crack", clampf(broke / CRACK_TIME, 0.0, 1.0))
		var any := false
		for i in STRIKES:
			if _strikes[i].y >= 0.0:
				any = true
				var age_now := _strikes[i].y + delta
				_strikes[i].y = age_now if age_now < STRIKE_LIFE else -1.0
		if any:
			set_param(&"hits", _strikes)
