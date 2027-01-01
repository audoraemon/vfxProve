class_name CageFx
extends FxTimeline
## The Closing Cage (Decree, Tier V; spec 5.9; the user's idea, a bird cage made into law): a ring of brass bars carved
## with law rises round a district of RADIUS about the click, and from T_LAND, over CLOSE_TIME, slides in at an even pace
## toward the middle until it is END_R across the half (1.5 across). Nobody can pass the bars: they are one NO LEAVING law
## (LawZone) whose radius this effect shrinks each frame, so the zone's own clamp pushes everyone held -- people and
## visitors -- inward ahead of the bars. Walking in is free, and whoever walks in during the close is caged too. Whoever
## stood outside RADIUS at the cast is untouched.
##   Cut down  one whose inward step is blocked -- the point the bars would push him to lies in the footprint of a
##             building the bars have not yet felled -- is cut down where he stands (kill kind crushed), the frame the
##             ring reaches him. A visitor too.
##   Crushed   every building the bars reach cracks the frame they touch its footprint (Structure.crack) and falls when
##             they pass its middle (Structure.destroy; the Citadel's parts are dealt the blow through their owner);
##             whoever shelters in it dies with it. One the ring stands across at the cast cracks at once, and falls only
##             if its middle lies inside. Gates, bridges and fields (walkable) are passed through untouched: nobody is
##             pinned against them, and the town's crossings and queues keep them, as Eminent Domain keeps their ruins.
##   The end  at T_LAND + CLOSE_TIME everyone still inside END_R dies (kill kind crushed), and whatever still stands
##             there falls: only the centre point is left.
## Indoors is left to the law as it holds it (LawZone): the one sheltering dies with his
## house. Who dies follows distance and order only, never a roll.
## Level 5 (Dragged Cage): once while it closes a click drags the whole cage toward it, up to DRAG_MAX over DRAG_TIME. The
## people and visitors it holds are carried with it (each still held inside the bars), the ring's reach sweeps the
## buildings on its way (cracked as it touches them, felled as it crosses their middles), and the law's centre moves with it.
## Loud (PowerBook.REACH): its danger lands as the bars stand. Its frame is cheap: each building's distances are taken
## once at the landing and walked in order as the ring closes; only the buildings the ring is passing through are asked
## whether they pin anyone; no list is built per frame.

const RADIUS := 12.0
const END_R := 0.75
const CLOSE_TIME := 30.0
## The bars rise out of the ground, and the law holds from when they stand.
const T_LAND := 0.8
## The bars sink and fade this long after the end (look only).
const FADE := 1.0
## The kill kind of the bars: cut down, crushed with a house the bars fell, and crushed at the end. Its own kind, not
## the town's collapse (a house falling on its shelterers): the body is left whole and lies DummyEnemy.BODY_HOLD
## (Remains.BODY_KINDS), and the death is loud.
const KIND := &"crushed"
## Leeway on distances computed onto the ring.
const EPS := 0.0001
## Dragged Cage (level 5): the furthest the click moves the centre, and how long the move takes.
const DRAG_MAX := 6.0
const DRAG_TIME := 2.0

## The law on the place (LawZone, NO LEAVING), its radius the ring's: laid at T_LAND, lifted at the end. null before.
var law: LawZone
## The ring's radius now.
var radius := RADIUS
## How many the bars have cut down, how many died at the end, and how many buildings they cracked and felled.
var cut := 0
var crushed := 0
var cracked := 0
var felled := 0
## Whether the cage has shut (the end has come).
var shut := false

## Each building the ring reaches, taken once at the landing: the building, its footprint, and the ring's radius when it
## touches it (its farthest corner), passes its middle, and leaves it (its nearest point).
var _s: Array[Structure] = []
var _rect: Array[Rect2] = []
var _far := PackedFloat32Array()
var _mid := PackedFloat32Array()
var _near := PackedFloat32Array()
## The buildings in the order the ring touches them, and in the order it passes their middles (only those inside RADIUS);
## how far along each it has come.
var _by_far := PackedInt32Array()
var _by_mid := PackedInt32Array()
var _touched := 0
var _passed := 0
## The buildings the ring is passing through now (touched, still standing, not yet left): the only ones that can pin.
var _band := PackedInt32Array()
## Those to cut down this frame (kept, cleared after use).
var _doomed: Array = []
var _grind: Node
var _cage: Cage
var _law_cut: LawCut
var _furrow: Furrows
## When the bars' next clang on stone (a building cracked, one cut down) may sound: one at most every CLANG_SOUND_GAP, the
## first after the bars' own clang as they stand (cg_rise), none once the cage shuts (cg_shut).
const CLANG_SOUND_GAP := 0.4
var _next_clang := T_LAND + CLANG_SOUND_GAP

## Dragged Cage: whether this cast has the twist, the ring's centre now (the cast's point until a drag), whether the drag has been
## spent and whether it is under way, where it goes from and to and when it began (the effect's clock).
var _twist := false
var _c := Vector2.ZERO
var dragged := false
var _drag_on := false
var _drag_from := Vector2.ZERO
var _drag_to := Vector2.ZERO
var _drag_t0 := 0.0
## The buildings the drag can reach, taken when it begins (indices into these four), what each was to the ring last frame
## (0 wholly inside, 1 across the bars, 2 wholly outside), whether its middle was inside, and whether it has been cracked.
var _ds: Array[Structure] = []
var _dr: Array[Rect2] = []
var _dstate := PackedByteArray()
var _dmid := PackedByteArray()
var _dcrk := PackedByteArray()
## The footprints of the cracked, standing buildings the ring is passing through while it is dragged.
var _dband: Array[Rect2] = []
## Buildings cracked (by instance id) once a drag has begun, so the sorted walk after it never cracks one twice.
var _cracked_ids := {}


## The ring's radius at `time` on the effect's clock: RADIUS until the bars stand, END_R once they have closed, an even
## pace in between.
static func radius_at(time: float, start := RADIUS, close_time := CLOSE_TIME) -> float:
	return lerpf(start, END_R, clampf((time - T_LAND) / close_time, 0.0, 1.0))


## This cast's numbers at its ability level (the consts at level 1). The circle is the level's RADIUS times the share of it the aim's
## mouse wheel sized it to (extra "area", Targeting.wheel_area(); whole when not given).
var lv_radius := RADIUS
var lv_close_time := CLOSE_TIME


func _build() -> void:
	_twist = PowerBook.twist_at(extra, "cage")
	_c = origin
	lv_radius = float(PowerBook.stat(extra, "cage", "RADIUS", RADIUS)) * float(extra.get("area", 1.0))
	lv_close_time = float(PowerBook.stat(extra, "cage", "CLOSE_TIME", CLOSE_TIME))
	radius = lv_radius
	duration = T_LAND + lv_close_time + FADE
	busy = T_LAND
	at(T_LAND, _land)
	at(T_LAND + lv_close_time, _shut)
	ctx.play(&"cg_rise", origin)
	if not DominionParts.staged(self):
		return
	_law_cut = DecreeParts.carve(self, origin, lv_radius, LawCut.Sign.CAGE, 2.0, T_LAND)
	DecreeParts.dust_ring(self, origin, lv_radius, 60, Vector2(3, 7))
	_cage = Cage.new()
	_cage.fx = self
	_cage.position = Iso.ground_to_screen(origin).round()
	_cage.z_index = 4
	track(_cage, ctx.overhead_back)
	ctx.shake.add_trauma(0.25)


## The bars stand: the law holds, and every building the ring will reach is taken down in order.
func _land() -> void:
	_survey(lv_radius)
	law = LawZone.circle(_c, lv_radius, [LawZone.NO_LEAVING], lv_close_time)
	law.stepped_by_holder = true
	if ctx.crowd != null:
		ctx.crowd.add_law(law, self)
	else:
		law.hold_by(self)
	_close(lv_radius)
	_step_law(0.0)  # whoever stands inside is caged from this frame
	_grind = ctx.play(&"cg_grind", origin, -5.0)
	if not DominionParts.staged(self):
		return
	# The light goes from the ring into the bars, which carry the law's edge from now on.
	if _law_cut != null and is_instance_valid(_law_cut):
		_law_cut.tween_param(&"ring_heat", 1.0, 0.0, 2.2)
	_furrow = Furrows.lay(self, _c, lv_radius)
	DecreeParts.dust_ring(self, _c, lv_radius, 60, Vector2(2, 5))
	ctx.shake.add_trauma(0.4)


## Every standing building (walkable ground excepted) some of whose footprint lies inside RADIUS: its distances, once.
func _survey(reach: float) -> void:
	var order_far: Array[int] = []
	var order_mid: Array[int] = []
	for s in ctx.env.structures():
		if not is_instance_valid(s) or s.destroyed or s.walkable:
			continue
		var f := s.footprint
		var near := _c.clamp(f.position, f.end).distance_to(_c)
		if near >= reach:
			continue
		var far := 0.0
		for corner in [f.position, Vector2(f.end.x, f.position.y), f.end, Vector2(f.position.x, f.end.y)]:
			far = maxf(far, (corner as Vector2).distance_to(_c))
		var i := _s.size()
		_s.append(s)
		_rect.append(f)
		_far.append(far)
		_mid.append(f.get_center().distance_to(_c))
		_near.append(near)
		order_far.append(i)
		if _mid[i] < reach:
			order_mid.append(i)
	# Farthest first, and by the order the town lists them where two tie: no roll.
	order_far.sort_custom(func(x: int, y: int) -> bool: return _far[x] > _far[y] if _far[x] != _far[y] else x < y)
	order_mid.sort_custom(func(x: int, y: int) -> bool: return _mid[x] > _mid[y] if _mid[x] != _mid[y] else x < y)
	for i in order_far:
		_by_far.append(i)
	for i in order_mid:
		_by_mid.append(i)


func _fx_process(delta: float) -> void:
	if law == null or shut or not law.alive():
		return
	if _drag_on:
		_drag_frame(clampf((t - _drag_t0) / DRAG_TIME, 0.0, 1.0), radius_at(t, lv_radius, lv_close_time))
	else:
		_close(radius_at(t, lv_radius, lv_close_time))
	# The law's clock starts when the bars stand.
	_step_law(minf(delta, t - T_LAND))


## The law steps with the ring's radius: the zone's own clamp pushes whoever it holds in ahead of the bars.
func _step_law(delta: float) -> void:
	law.radius = radius
	if ctx.crowd != null:
		ctx.crowd.step_law(law, delta)
	else:
		law.step(delta, ctx.field.in_rect(law.bounds()), [])


## The ring comes in to `r`: the buildings it touches crack, those whose middle it passes fall, and whoever it would push
## into a building still standing is cut down.
func _close(r: float) -> void:
	radius = r
	while _touched < _by_far.size() and _far[_by_far[_touched]] >= r - EPS:
		var i := _by_far[_touched]
		_touched += 1
		var s := _s[i]
		if not is_instance_valid(s) or s.destroyed:
			continue
		if _twist and _cracked_ids.has(s.get_instance_id()):
			_band.append(i)  # cracked on the drag: the walk keeps it in the band, no second crack
			continue
		s.crack()
		if _twist:
			_cracked_ids[s.get_instance_id()] = true
		s.shake(2.5)
		cracked += 1
		_band.append(i)
		_spark_at(_ring_point(s.center(), r), 6)
		_clang(_ring_point(s.center(), r))
	while _passed < _by_mid.size() and _mid[_by_mid[_passed]] >= r - EPS:
		var i := _by_mid[_passed]
		_passed += 1
		_fell(i)
	# The band keeps only what the ring is passing through: left behind, or fallen, it pins nobody.
	for k in range(_band.size() - 1, -1, -1):
		var i := _band[k]
		if _near[i] > r or not is_instance_valid(_s[i]) or _s[i].destroyed:
			_band.remove_at(k)
	if law == null or _band.is_empty():
		return
	_cut_pinned(r)


## Whoever the ring would push into a building it is passing through (the band) is cut down where he stands.
func _cut_pinned(r: float) -> void:
	var r2 := r * r
	for body: Variant in law.members:
		if not is_instance_valid(body) or not body.is_alive():
			continue
		var p := body as Person
		if p != null and p.inside:
			continue
		var d: Vector2 = body.ground_pos - _c
		var d2 := d.length_squared()
		if d2 <= r2:
			continue
		var out := sqrt(d2)
		if out - r > LawZone.CARRIED:
			continue  # carried off by something greater: the law lets him go
		if _pinned(_c + d / out * r):
			_doomed.append(body)
	for body: Variant in _doomed:
		_cut(body)
	_doomed.clear()


## Whether ground point `g` lies in a building the ring is passing through.
func _pinned(g: Vector2) -> bool:
	if _drag_on:
		for f in _dband:
			if f.has_point(g):
				return true
		return false
	for i in _band:
		if _rect[i].has_point(g):
			return true
	return false


## The point on the ring of `r` nearest `g`.
func _ring_point(g: Vector2, r: float) -> Vector2:
	var d := g - _c
	return _c + (d.normalized() if d.length_squared() > EPS else Vector2.RIGHT) * r


## Cut down by the bars, where he stands.
func _cut(body: Variant) -> void:
	var at_g: Vector2 = body.ground_pos
	var p := body as Person
	if p != null:
		if not ctx.field.kill(p, KIND, _ring_point(at_g, radius + 1.0)):
			return
	else:
		(body as Animal).die()
	cut += 1
	_spark_at(at_g, 10)
	_clang(at_g)
	if DominionParts.staged(self):
		DecreeParts.scatter(self, at_g, 6, 6.0)


## The ring passes building `i`'s middle: whoever shelters in it dies with it, and it falls.
func _fell(i: int) -> void:
	_fell_s(_s[i], _mid[i])


## The same for building `s`, whose middle lies `mid` from the ring's centre.
func _fell_s(s: Structure, mid: float) -> void:
	if not is_instance_valid(s) or s.destroyed:
		return
	if ctx.crowd != null and ctx.crowd.shelters != null:
		for p in ctx.crowd.shelters.throw_out_of(s, 0.0):
			if ctx.field.kill(p, KIND, s.center()):
				crushed += 1
	var from := _ring_point(s.center(), mid + 1.0)
	if s.damage_filter.is_valid():
		s.damage(99999.0, from, &"stone")  # the Citadel's own health decides
	else:
		s.destroy(from, &"stone")
	if s.destroyed:
		felled += 1
	_spark_at(_ring_point(s.center(), radius), 12)


## The cage shuts, END_R across the half: everyone still inside dies, whatever still stands there falls, and the law lifts.
func _shut() -> void:
	if law == null or shut:
		return
	_next_clang = INF
	# Everyone the bars still hold is inside the last ring they stood at; the law brings them in to END_R.
	var reach := maxf(radius, END_R) + EPS
	if _drag_on:
		_drag_frame(1.0, radius)  # the drag is done where it was going
	_close(END_R)
	_step_law(0.0)
	shut = true
	while _passed < _by_mid.size():
		_fell(_by_mid[_passed])
		_passed += 1
	for e in ctx.field.in_radius(_c, reach):
		if ctx.field.kill(e, KIND, _c):
			crushed += 1
	if ctx.crowd != null:
		for pack: Visitors in ctx.crowd.visitors:
			for a in pack.living():
				if a.ground_pos.distance_to(_c) <= reach:
					a.die()
					crushed += 1
	for body: Variant in law.members:
		if is_instance_valid(body) and body is Animal and body.is_alive() and body.ground_pos.distance_to(_c) <= reach:
			body.die()
			crushed += 1
	_lift()
	if _grind != null:
		ctx.fade_out(_grind, 0.3)
		_grind = null
	ctx.play(&"cg_shut", _c)
	if not DominionParts.staged(self):
		return
	_spark_at(_c, 24)
	ctx.flash.call(Color(1.0, 0.85, 0.5, 0.35), 0.25)
	ctx.impact.hitstop(0.05)
	ctx.shake.add_trauma(0.7)
	DecreeParts.scatter(self, _c, 18, 14.0)
	_dust_ring(_c, 1.4, 26)
	if _cage != null and is_instance_valid(_cage):
		_cage.blast()
	# The sign leaps up with the blast and goes cold with the cast.
	if _law_cut != null and is_instance_valid(_law_cut):
		_law_cut.flare(0.5, FADE)


func _lift() -> void:
	if law != null and law.alive():
		if ctx.crowd != null:
			ctx.crowd.remove_law(law)
		else:
			law.lift()


## Dragged Cage: whether the click can still drag the cage (the bars stand, it has not shut, and it has not been dragged yet).
func can_follow_up() -> bool:
	return _twist and not dragged and law != null and law.alive() and not shut and not finished


## Dragged Cage: the cage's centre moves up to DRAG_MAX toward `at_pos` over DRAG_TIME. False when it cannot be dragged, or the
## click lies on the centre.
func follow_up(at_pos: Vector2, _extra: Dictionary) -> bool:
	if not can_follow_up():
		return false
	var d := at_pos - _c
	var dist := d.length()
	if dist <= EPS:
		return false
	dragged = true
	_drag_on = true
	_drag_from = _c
	_drag_to = _c + d / dist * minf(DRAG_MAX, dist)
	_drag_t0 = t
	_drag_begin()
	if _cage != null and is_instance_valid(_cage):
		# The place it goes to is cut anew; the furrows it has ploughed stay behind.
		if _law_cut != null and is_instance_valid(_law_cut):
			_law_cut.cool()
		_law_cut = LawCut.lay(self, _drag_to, 0.0, LawCut.Sign.CAGE, 2.0, DRAG_TIME)
		if _furrow != null and is_instance_valid(_furrow):
			_furrow.done = true
		_furrow = null
	return true


## Dragged Cage's preview: the ring as it stands now.
func follow_up_area() -> Dictionary:
	return {"shape": "circle", "r": radius}


## The buildings the drag can reach, and how each stands to the ring now.
func _drag_begin() -> void:
	_cracked_ids.clear()
	for k in _touched:
		var s := _s[_by_far[k]]
		if is_instance_valid(s):
			_cracked_ids[s.get_instance_id()] = true
	_ds.clear()
	_dr.clear()
	_dstate.clear()
	_dmid.clear()
	_dcrk.clear()
	var reach := radius + DRAG_MAX + EPS
	for s in ctx.env.structures():
		if not is_instance_valid(s) or s.destroyed or s.walkable:
			continue
		var f := s.footprint
		if _c.clamp(f.position, f.end).distance_to(_c) >= reach:
			continue
		_ds.append(s)
		_dr.append(f)
		_dstate.append(_state_of(f, _c, radius))
		_dmid.append(1 if f.get_center().distance_to(_c) < radius - EPS else 0)
		_dcrk.append(1 if _cracked_ids.has(s.get_instance_id()) else 0)
	_dband.clear()


## 0 when footprint `f` lies wholly inside the ring of `r` about `c`, 2 wholly outside it, 1 when the bars cross it.
static func _state_of(f: Rect2, c: Vector2, r: float) -> int:
	if c.clamp(f.position, f.end).distance_to(c) >= r:
		return 2
	var far := 0.0
	for corner in [f.position, Vector2(f.end.x, f.position.y), f.end, Vector2(f.position.x, f.end.y)]:
		far = maxf(far, (corner as Vector2).distance_to(c))
	return 1 if far >= r - EPS else 0


## One frame of the drag, `k` (0..1) of the way: the centre moves, those the law holds are carried with it, and the ring (of `r`) cracks
## and fells what it sweeps, then cuts down whoever it pins against a building it is passing through. At k = 1 the drag ends and the
## sorted walk of the closing is taken again for where the cage now stands.
func _drag_frame(k: float, r: float) -> void:
	var to := _drag_from.lerp(_drag_to, k)
	var move := to - _c
	_c = to
	law.a = _c
	law.b = _c
	radius = r
	if _cage != null and is_instance_valid(_cage):
		_cage.position = Iso.ground_to_screen(_c).round()
	if _grind != null and is_instance_valid(_grind) and _grind.get_meta(&"cue", &"") == &"cg_grind":
		(_grind as Node2D).position = Iso.ground_to_screen(_c)  # the grind goes with the cage's centre
	if move.length_squared() > 0.0:
		for body: Variant in law.members:
			if not is_instance_valid(body) or not body.is_alive():
				continue
			var p := body as Person
			if p != null and p.inside:
				continue
			body.ground_pos += move
			if p == null:
				(body as Animal).sync_position()
	_dband.clear()
	for j in _ds.size():
		var s := _ds[j]
		if not is_instance_valid(s) or s.destroyed:
			continue
		var f := _dr[j]
		var st := _state_of(f, _c, r)
		if _dcrk[j] == 0 and (st == 1 or st != _dstate[j]):
			_dcrk[j] = 1
			_cracked_ids[s.get_instance_id()] = true
			s.crack()
			s.shake(2.5)
			cracked += 1
			_spark_at(_ring_point(s.center(), r), 6)
			_clang(_ring_point(s.center(), r))
		_dstate[j] = st
		var mid := f.get_center().distance_to(_c)
		var inside_mid := 1 if mid < r - EPS else 0
		if inside_mid != _dmid[j]:
			_dmid[j] = inside_mid
			_fell_s(s, mid)
			if s.destroyed:
				continue
		if _dcrk[j] == 1 and _c.clamp(f.position, f.end).distance_to(_c) <= r:
			_dband.append(f)
	if not _dband.is_empty():
		# Carried into a building the bars are passing through: crushed against it.
		var r2 := r * r
		for body: Variant in law.members:
			if not is_instance_valid(body) or not body.is_alive():
				continue
			var p := body as Person
			if p != null and p.inside:
				continue
			if (body.ground_pos - _c).length_squared() <= r2 and _pinned(body.ground_pos):
				_doomed.append(body)
		for body: Variant in _doomed:
			_cut(body)
		_doomed.clear()
		_cut_pinned(r)
	if k >= 1.0:
		_drag_on = false
		_ds.clear()
		_dr.clear()
		_dband.clear()
		_resurvey(r)
		if _cage != null and is_instance_valid(_cage) and not shut:
			_furrow = Furrows.lay(self, _c, r)


## The closing's sorted walk, taken again for the cage's new place: every standing building the bars still reach, farthest first.
func _resurvey(r: float) -> void:
	_s.clear()
	_rect.clear()
	_far.clear()
	_mid.clear()
	_near.clear()
	_by_far.clear()
	_by_mid.clear()
	_band.clear()
	_touched = 0
	_passed = 0
	_survey(r)


## Cut short (an act of the night ends): the law is lifted, and nobody more dies of it.
func end_now() -> void:
	if not finished:
		shut = true
		_drag_on = false
		_lift()
		if _grind != null:
			ctx.fade_out(_grind, 0.3)
			_grind = null
	super()


func _exit_tree() -> void:
	if not shut and law != null:
		shut = true
		_drag_on = false
		if ctx.crowd == null or is_instance_valid(ctx.crowd):
			_lift()
	super()


## A brass bar strikes stone at ground point `g`, unless one has just sounded.
func _clang(g: Vector2) -> void:
	if t >= _next_clang:
		_next_clang = t + CLANG_SOUND_GAP
		ctx.play(&"cg_clang", g)


## Dust thrown out all round ground point `g` (look only).
func _dust_ring(g: Vector2, r: float, count: int) -> void:
	var dust := DecreeParts.grains(self, ctx.overhead_back, Iso.ground_to_screen(g), PixelParticles.Shape.PUFF, DecreeParts.STONE_DUST)
	dust.drag = 2.0
	dust.burst(count, {"radius": r * FxParts.PX_PER_UNIT_MAJOR, "dir": PixelParticles.Dir.OUTWARD, "speed": Vector2(30, 110),
		"alt_speed": Vector2(6, 34), "life": Vector2(0.6, 1.3), "size": Vector2(3, 6), "size_end_mul": 1.8})


## Sparks where the bars cut, at ground point `g` (look only).
func _spark_at(g: Vector2, count: int) -> void:
	if _cage != null and is_instance_valid(_cage):
		_cage.spark(Iso.ground_to_screen(g) - _cage.position, count)


## How high the bars stand (0..1): rising out of the ground, standing through the close, sinking once it has shut.
func standing() -> float:
	if t < T_LAND:
		var k := clampf(t / T_LAND, 0.0, 1.0)
		return 1.0 - (1.0 - k) * (1.0 - k)
	if t < T_LAND + lv_close_time:
		return 1.0
	return clampf(1.0 - (t - T_LAND - lv_close_time) / FADE, 0.0, 1.0)


## The cage: a wall of gilded bronze as a cathedral builds it (LawArcade), standing among the houses, its band of letters over every roof. Light
## comes up out of the cut between its bars and stands higher the closer it comes; as it gets small, ribs close over the top and it is a
## shrine. It grinds: the pillars shiver, their feet throw sparks and dust in turn, and sparks fly wherever they crack a building or cut
## someone down. When it shuts, a pillar of light goes up out of it and it sinks into the ground.
class Cage extends Node2D:
	## The letters catch fire from the near side round, from the landing on, this long.
	const KINDLE := 1.6
	## Sparks: how many at once at most, how long each lives, how hard it falls, how often the pillars throw one off.
	const SPARKS := 96
	const SPARK_LIFE := 0.4
	const SPARK_G := 260.0
	const GRIND_EVERY := 0.09
	const EMBERS := [Color("fff3c4"), Color("ffc24a"), Color("e07a1e"), Color("8a3d12")]
	## Motes of light that rise out of the shrine.
	const MOTES := [Color("fff0b8"), Color("ffd36a"), Color("e8a23a"), Color("a8661e")]
	var fx: CageFx
	var wall: LawArcade
	var _dust: PixelParticles
	var _motes: PixelParticles
	var _sp_pos := PackedVector2Array()
	var _sp_vel := PackedVector2Array()
	var _sp_age := PackedFloat32Array()
	var _sp_next := 0
	var _sp_live := 0
	var _grind_in := 0.0
	var _grind_k := 0

	## The ground circle of `r`'s half width and half height on screen.
	static func half_axes(r: float) -> Vector2:
		return Vector2(r * 32.0 * sqrt(2.0), r * 16.0 * sqrt(2.0))

	func _ready() -> void:
		_sp_pos.resize(SPARKS)
		_sp_vel.resize(SPARKS)
		_sp_age.resize(SPARKS)
		_sp_age.fill(SPARK_LIFE)
		wall = LawArcade.raise(fx, fx.origin, fx.radius)
		add_child(wall)
		_dust = DecreeParts.grains(fx, fx.ctx.overhead_back, Vector2.ZERO, PixelParticles.Shape.PUFF, DecreeParts.STONE_DUST)
		_dust.auto_free = false
		_dust.drag = 1.6
		_dust.wind = FxParts.WIND
		_motes = DecreeParts.grains(fx, fx.ctx.overhead_back, Vector2.ZERO, PixelParticles.Shape.SQUARE, MOTES)
		_motes.auto_free = false
		_motes.gravity = -26.0
		_place()

	## `count` sparks thrown from `at` (screen pixels from the middle), up and out, by order (no roll).
	func spark(at: Vector2, count: int) -> void:
		for k in count:
			var i := _sp_next
			_sp_next = (_sp_next + 1) % SPARKS
			var a := -PI * (0.1 + 0.8 * fposmod(float(k + _sp_next) * 0.618034, 1.0))
			var speed := 50.0 + 70.0 * fposmod(float(k) * 0.381966 + 0.2, 1.0)
			_sp_pos[i] = at
			_sp_vel[i] = Vector2(cos(a), sin(a)) * speed
			_sp_age[i] = 0.0
		_sp_live = mini(_sp_live + count, SPARKS)

	## The pillar of light, and what glows on after it.
	func blast() -> void:
		wall.blast()
		_motes.burst(40, {"offset": position, "radius": 30.0, "dir": PixelParticles.Dir.OUTWARD, "speed": Vector2(4, 40), "alt": Vector2(0, 120),
			"alt_speed": Vector2(20, 90), "life": Vector2(0.8, 2.0), "size": Vector2(1, 2.4)})

	func _place() -> void:
		var up := fx.standing()
		# How far it has closed, 0 to 1: the light grows with it, slowly at first.
		var near := clampf(1.0 - (fx.radius - END_R) / maxf(fx.lv_radius - END_R, 0.01), 0.0, 1.0)
		var flood := 0.30 + 0.70 * near * near
		wall.stand(fx._c, fx.radius)
		wall.tell(&"standing", up)
		wall.tell(&"now", fx.t)
		wall.tell(&"shiver", 0.6 if fx.t >= T_LAND and not fx.shut else 0.0)
		wall.tell(&"lit", clampf((fx.t - T_LAND) / KINDLE, 0.0, 1.0))
		wall.tell(&"flood", flood)
		wall.tell(&"holds", 0.45 + 0.45 * near)
		wall.hem.set_param(&"flood", flood)
		wall.hem.set_param(&"heat", up)

	func _process(delta: float) -> void:
		if fx.t > fx.duration:
			queue_free()
			return
		_place()
		# From the newest back: the first cold one ends it, all before it are colder.
		_sp_live = 0
		while _sp_live < SPARKS:
			var i := posmod(_sp_next - 1 - _sp_live, SPARKS)
			if _sp_age[i] >= SPARK_LIFE:
				break
			_sp_age[i] += delta
			_sp_vel[i] += Vector2(0.0, SPARK_G * delta)
			_sp_pos[i] += _sp_vel[i] * delta
			_sp_live += 1
		# The grind: the bars' feet throw sparks and dust in turn while they close, and dust all round as they come up.
		if not fx.shut:
			_grind_in -= delta
			if _grind_in <= 0.0:
				_grind_in = GRIND_EVERY
				_grind_k += 1
				var h := half_axes(fx.radius)
				var n := LawArcade.bays_at(fx.radius)
				if fx.t >= T_LAND:
					spark(Vector2.from_angle(PI + TAU * float((_grind_k * 37) % n) / float(n)) * h, 2)
				for j in (2 if fx.t >= T_LAND else 8):
					var foot := Vector2.from_angle(TAU * fposmod(float(_grind_k * 8 + j) * 0.618034, 1.0)) * h
					_dust.burst(1, {"offset": position + foot, "radius": 4.0, "speed": Vector2(3, 16), "alt_speed": Vector2(6, 22),
						"life": Vector2(0.6, 1.2), "size": Vector2(2, 4), "size_end_mul": 1.8})
		queue_redraw()

	## The sparks: two pixels each along their flight, cooling from white to a dull red.
	func _draw() -> void:
		for n in range(_sp_live, 0, -1):
			var i := posmod(_sp_next - n, SPARKS)
			var k := _sp_age[i] / SPARK_LIFE
			if k >= 1.0:
				continue
			var c: Color = EMBERS[mini(int(k * 4.0), 3)]
			draw_rect(Rect2(_sp_pos[i].round(), Vector2(2.0, 2.0) if k < 0.4 else Vector2.ONE), c)
			draw_rect(Rect2((_sp_pos[i] - _sp_vel[i] * 0.022).round(), Vector2.ONE), Color(c, 0.6))


## What the bars plough as they come in: a furrow behind each foot, earth and broken stone thrown up on both sides of it
## (shaders/furrows.gdshader). On the ground, under the people; it stays a while after the cage has gone.
class Furrows extends QuadFx:
	const SH := preload("res://shaders/furrows.gdshader")
	const STAYS := 9.0
	const FILLS := 5.0
	var fx: CageFx
	## Ploughed no further: the cage has been dragged off, or has shut.
	var done := false
	var _left := 0.0

	static func lay(on: CageFx, at: Vector2, r: float) -> Furrows:
		var f := Furrows.new()
		f.setup(SH, Vector2.ONE * (r + 0.4) * 2.0)
		f.fx = on
		f.position = at
		f.z_index = 2
		f.set_param(&"from", Iso.ground_to_screen(at).round())
		f.set_param(&"outer", r)
		f.set_param(&"inner", r)
		DecreeParts.mark_water(f)
		f.add_to_group(SolarisPit.GROUP)
		on.ctx.ground.add_child(f)
		return f

	func _process(delta: float) -> void:
		super(delta)
		if not done:
			if not is_instance_valid(fx) or fx.finished or fx.shut:
				done = true
			if is_instance_valid(fx):
				set_param(&"inner", fx.radius)
			return
		_left += delta
		if _left > STAYS:
			set_param(&"fade", ceilf(clampf(1.0 - (_left - STAYS) / FILLS, 0.0, 1.0) * 6.0) / 6.0)
			if _left > STAYS + FILLS:
				queue_free()
