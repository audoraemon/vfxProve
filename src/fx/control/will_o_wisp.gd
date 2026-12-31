class_name WillOWisp
extends FxTimeline
## Will-o'-Wisp (v0.06): a pale light hovers at the aim for WISP_TIME. Up to LURE_MAX citizens within LURE_REACH who
## are going about their day, watching, recovering or regrouping -- nearest first -- walk to it and stand staring in
## a loose ring (Person.lure()), then go back to their day. No danger and no alarm: curiosity. Gather a crowd, then
## strike it. It locks the other slots only while it is cast (busy).
## Its second mode, ENTHRALL: the light burns brighter for ENTHRALL_TIME, and everyone living in the open within ENTHRALL_R of it --
## calm, frightened or fleeing, however many -- walks to a spot on a ring round it and stands there, held by a will nothing breaks
## (Person.compel(), as Voice of God's GATHER); every ENTHRALL_SCAN seconds those who have come within reach since join at once.
## A director's charge joins only within its lure reach, as in LURE, and never while a director has him staring at a light (Person.lured(),
## which would be his being pulled in from afar): one seen so is left alone for the whole of the burn; a soldier only at his post or
## holding, and not hurrying; the fighting, the sleeping and those indoors are left alone. When the light goes out the held are released and go back to their day.
## It waits 75 s (the mode's own cooldown). Quiet, like the lure.

const WISP_TIME := 12.0
const LURE_REACH := 6.0
const LURE_MAX := 25
## A director's charge (Person.answers_lure) answers only a Wisp cast this near him (v0.11.1, Decision 28): a Wisp cast to draw
## bystanders elsewhere does not pull him off his road.
const CHARGE_LURE_R := 3.0
## The ring the drawn stand in, round the light.
const RING := Vector2(0.8, 1.6)
## ENTHRALL: how far the light holds, how long it burns, how often it looks for newcomers.
const ENTHRALL_R := 4.0
const ENTHRALL_TIME := 30.0
const ENTHRALL_SCAN := 0.5
## ENTHRALL's ring spots: the first ring's radius, how much each next ring grows, and the room each held person takes on a ring.
const ENTHRALL_RING0 := 0.8
const ENTHRALL_RING_STEP := 0.6
const ENTHRALL_SPACING := 0.6
## Eight rings reach 5.0 from the light (ENTHRALL_R + 1); past them a person takes the nearest free ground to the edge of the circle on his side.
const ENTHRALL_RINGS := 8
const GLOW := [Color("e8fff4"), Color("9fe8d0"), Color("5cb8a8"), Color("2a6a6a")]
const LIGHT := Color(0.6, 1.0, 0.85)
const SH_WISP := preload("res://shaders/wisp.gdshader")
## Procession (level 5): the light drifts to a new spot at a walk, and those it holds are sent after it this often while it moves.
const PROCESSION_SPEED := DummyEnemy.WALK_SPEED
const REGOAL_EVERY := 0.5
## A moving light re-paths this many slices of the held in turn.
const REGOAL_SLICES := 4
## The least gap between two of the seized heard being taken (sound only).
const TAKE_GAP := 0.4

var _light: QuadFx
var _pool: QuadFx
var _flame: QuadFx
## px the flame's tip trails behind, and where the light was a frame ago.
var _lean := Vector2.ZERO
var _was := Vector2.ZERO
var _enthrall := false
## ENTHRALL: the held, instance id -> ring spot (never keyed by the person: newcomers are taken after some of the held were freed, and two freed
## people who stood at one address are equal keys, so a loop would never end); the seconds since the last look; the ring spots made so far
## (ring by ring).
var _held := {}
## ENTHRALL: those seen staring at a light (lured()) -- a director's pull, not a walk in on his own road -- and so never taken; person -> true.
var _skipped := {}
## ENTHRALL: where in `_spots` the take now under way looks next (everything before it is used or unwalkable).
var _cursor := 0
var _scan := 0.0
var _spots: Array[Vector2] = []
var _rings_made := 0
## This cast's lure cap, lure time and ENTHRALL hold at its ability level (LURE_MAX, WISP_TIME, ENTHRALL_TIME at level 1).
var lv_lure_max := LURE_MAX
var lv_wisp_time := WISP_TIME
var lv_enthrall_time := ENTHRALL_TIME
## Procession (level 5): where the light is now (the cast point at levels 1-4, assigned in _build()), where it drifts to, whether this cast
## has the twist, the lured's offsets from the light (LURE), the spot the held were last set for, and the seconds to the next re-send.
var light_at := Vector2.ZERO
var _dest := Vector2.ZERO
var _procession := false
var _offsets := {}
var _shown := Vector2.ZERO
var _regoal_in := 0.0
## Procession's re-path ticks so far: each tick re-paths one slice of the held (the rest keep their updated spot), all of them when the light arrives.
var _regoal_n := 0
var _motes: PixelParticles
## Sound only: the hovering light's shimmer (a loop, carried with the light), and when the next one seized may be heard (TAKE_GAP).
var _hum: AudioStreamPlayer2D
var _next_take := 0.0


## Who it would draw from `at`: people within reach it can lure (v0.11.1: soldiers at their post too; a charge only within CHARGE_LURE_R), nearest first, LURE_MAX at most.
static func drawn(field: EnemyField, at: Vector2, cap := LURE_MAX) -> Array[Person]:
	var out: Array[Person] = []
	for e in field.in_radius(at, LURE_REACH):
		var p := e as Person
		if p == null or p.resists_mind() or p.inside:
			continue
		if not p.soldier and not p.answers_lure and p.crowd != null and p.crowd.cordon_blocks(p.ground_pos, at):
			continue  # a cordon's rope lies between him and the light
		if p.answers_lure:
			if p.ground_pos.distance_to(at) <= p.lure_reach and (p.mind == Person.Mind.DUTY or p.mind in Person.LURABLE):
				out.append(p)
		elif p.mind in Person.LURABLE or (p.soldier and p.mind in Person.SOLDIER_LURABLE and not p.hurrying):
			out.append(p)
	out.sort_custom(func(a: Person, b: Person) -> bool:
		return a.ground_pos.distance_squared_to(at) < b.ground_pos.distance_squared_to(at))
	return out.slice(0, cap)


## Who ENTHRALL would take from `at` that is not in `skip` (a Dictionary keyed by instance id): the living in the open within ENTHRALL_R,
## nearest first (ties in field order). Not a fighter, a sleeper or one who resists; a charge only within its lure_reach; a soldier
## only at his post or holding, and not hurrying; not one staring at a light (Person.lured(): a director has pulled him in from afar,
## v0.11.1) -- such a one is put in `lured_out` (a Dictionary the caller keeps) and left out from then on, even when the lure ends.
static func enthralled(field: EnemyField, at: Vector2, skip := {}, lured_out := {}) -> Array[Person]:
	var found: Array = []
	var order := 0
	for e in field.in_radius(at, ENTHRALL_R):
		var p := e as Person
		if p == null or skip.has(p.get_instance_id()) or lured_out.has(p) or not p.is_alive() or p.inside or p.resists_mind() \
				or p.mind == Person.Mind.FIGHT or p.mind == Person.Mind.ASLEEP:
			continue
		if p.lured():
			lured_out[p] = true
			continue
		var d := p.ground_pos.distance_to(at)
		if p.answers_lure:
			if d > p.lure_reach:
				continue
		elif p.soldier and (p.hurrying or not p.mind in Person.SOLDIER_LURABLE):
			continue
		found.append([d, order, p])
		order += 1
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var out: Array[Person] = []
	for f in found:
		out.append(f[2])
	return out


## Procession: true at level 5 while the light burns (not in its last second), as often as the player likes.
func can_follow_up() -> bool:
	return _procession and not finished and t < duration - 1.0


## Procession: the light drifts to `at`, replacing any earlier destination.
func follow_up(at_pos: Vector2, _extra: Dictionary) -> bool:
	if not can_follow_up():
		return false
	_dest = at_pos
	return true


## Procession's preview: where the drawn would stand round the light.
func follow_up_area() -> Dictionary:
	return {"shape": "circle", "r": RING.y}


func _build() -> void:
	light_at = origin
	_dest = origin
	_was = origin
	_shown = origin
	_procession = PowerBook.twist_at(extra, "wisp")
	lv_lure_max = int(PowerBook.stat(extra, "wisp", "LURE_MAX", LURE_MAX))
	lv_wisp_time = float(PowerBook.stat(extra, "wisp", "WISP_TIME", WISP_TIME))
	lv_enthrall_time = float(PowerBook.stat(extra, "wisp", "ENTHRALL_TIME", ENTHRALL_TIME))
	_enthrall = String(extra.get("mode", "")) == "enthrall"
	if _enthrall:
		_build_enthrall()
		return
	duration = lv_wisp_time
	busy = 1.0
	var rng := ctx.rng
	for p in drawn(ctx.field, origin, lv_lure_max):
		var a := rng.randf() * TAU
		var spot := origin + Vector2(cos(a), sin(a)) * rng.randf_range(RING.x, RING.y)
		if p.lure(spot, lv_wisp_time - 0.5, origin, p.lure_reach) and _procession:
			_offsets[p] = spot - origin
	ctx.play(&"q_wisp", origin)
	_hum = ctx.play(&"wisp_hum", origin) as AudioStreamPlayer2D
	_light = FxParts.ground_light(self, origin, 1.4, LIGHT, 0.0, func() -> Vector2: return light_at)
	var motes := FxParts.emitter(self, ctx.overhead, Iso.ground_to_screen(origin) + Vector2(0, -14),
		PixelParticles.Shape.SQUARE, GLOW, 6.0, lv_wisp_time - 1.0,
		{"radius": 4.0, "speed": Vector2(2, 8), "alt": Vector2(0, 4), "alt_speed": Vector2(6, 14),
		"life": Vector2(0.8, 1.4), "size": Vector2(1, 1)})
	motes.gravity = -8.0
	_motes = motes
	_burn()


## ENTHRALL: the light burns brighter and longer, dew glints where its hold ends, and everyone near is taken at once.
func _build_enthrall() -> void:
	duration = lv_enthrall_time
	busy = 1.0
	_next_take = TAKE_GAP  # the first taking is heard in the cast itself
	_take()
	ctx.play(&"wisp_enthrall", origin)
	_hum = ctx.play(&"wisp_hum", origin) as AudioStreamPlayer2D
	_light = FxParts.ground_light(self, origin, 2.2, LIGHT, 0.0, func() -> Vector2: return light_at)
	var motes := FxParts.emitter(self, ctx.overhead, Iso.ground_to_screen(origin) + Vector2(0, -14),
		PixelParticles.Shape.SQUARE, GLOW, 10.0, lv_enthrall_time - 1.0,
		{"radius": 5.0, "speed": Vector2(2, 8), "alt": Vector2(0, 4), "alt_speed": Vector2(6, 14),
		"life": Vector2(0.8, 1.4), "size": Vector2(1, 1)})
	motes.gravity = -8.0
	_motes = motes
	_burn()


## The flame itself; and (ENTHRALL) the dew its cold leaves on the ground where its hold ends.
func _burn() -> void:
	# The town and the crowd ask about _light, which stays as it was but unseen; the pool one sees is softer, so pale stones do not burn out in it.
	_light.visible = false
	_pool = FxParts.quad(self, FxParts.SH_LIGHT, Vector2.ONE * (5.6 if _enthrall else 3.6), ctx.ground)
	_pool.z_index = 6
	_pool.set_param("color", LIGHT)
	_pool.set_param("soft", true)
	_pool.set_param("intensity", 0.0)
	var size := Vector2(56, 70) if _enthrall else Vector2(44, 54)
	_flame = FxParts.quad(self, SH_WISP, size, ctx.overhead, Vector2(0.5, (size.y - 12.0) / size.y))
	_flame.set_param("size_px", size)
	_flame.set_param("tall", 36.0 if _enthrall else 26.0)
	_flame.set_param("wide", 7.5 if _enthrall else 5.5)
	_flame.set_param("fade", 0.0)
	_flame.set_param("bright", 1.32 if WindowLight.by_night() else 1.0)
	if _enthrall:
		var dew := Dew.new()
		dew.fx = self
		dew.z_index = 3
		dew.glints = Node2D.new()
		track(dew.glints, ctx.overhead)
		track(dew, ctx.ground)


## Take everyone newly within reach: each walks to the next free ring spot and stands there for as long as the light burns.
func _take() -> void:
	if _shown != light_at:
		_regoal()
	var left := maxf(duration - t, 0.5)
	var used := {}
	for id: int in _held:
		var q := instance_from_id(id) as Person
		if q != null and q.mind == Person.Mind.COMPELLED:
			used[_held[id]] = true
	_cursor = 0
	for p in enthralled(ctx.field, light_at, _held, _skipped):
		var spot := _next_spot(p, used)
		if spot == Vector2.INF:
			continue
		if p.compel(spot, left, Person.WILL_ABSOLUTE, GLOW[1], false, &""):
			_held[p.get_instance_id()] = spot
			used[spot] = true
			if t >= _next_take:
				_next_take = t + TAKE_GAP
				ctx.play(&"wisp_take", p.ground_pos)


## The nearest free spot on the rings round the light that `p` can stand on: rings grow outward, each spot used once (`used`); the
## rings are made only as they are needed and the look goes on from where the last one left off. With the rings full, the nearest
## free ground to the circle's edge on his side of the light (else nothing: he is tried again at the next look).
func _next_spot(p: Person, used: Dictionary) -> Vector2:
	while true:
		while _cursor >= _spots.size():
			if _rings_made >= ENTHRALL_RINGS:
				return _edge_spot(p, used)
			_make_ring()
		var spot := _spots[_cursor]
		if used.has(spot) or (p.grid != null and not p.grid.walkable(spot)):
			_cursor += 1
			continue
		return spot
	return Vector2.INF


func _edge_spot(p: Person, used: Dictionary) -> Vector2:
	if p.grid == null:
		return Vector2.INF
	var dir := (p.ground_pos - light_at).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT
	var spot: Vector2 = p.grid.nearest_walkable(light_at + dir * ENTHRALL_R, 6)
	return Vector2.INF if spot == Vector2.INF or used.has(spot) else spot


func _make_ring() -> void:
	var radius := ENTHRALL_RING0 + ENTHRALL_RING_STEP * float(_rings_made)
	var n := maxi(floori(TAU * radius / ENTHRALL_SPACING), 6)
	var offset := 0.5 * float(_rings_made)
	for k in n:
		var a := offset + TAU * float(k) / float(n)
		_spots.append(light_at + Vector2(cos(a), sin(a)) * radius)
	_rings_made += 1


## The light goes out (or is cut short): everyone still held by it is released; the dead stay dead.
func _release_all() -> void:
	for id: int in _held:
		var p := instance_from_id(id) as Person
		if p != null and p.is_alive() and p.mind == Person.Mind.COMPELLED and p.anchor == _held[id]:
			p.release_compulsion()
	_held.clear()


## Procession: the light drifts toward its destination, never past it.
func _drift(delta: float) -> void:
	if light_at == _dest:
		return
	var to := _dest - light_at
	var step := PROCESSION_SPEED * delta
	light_at = _dest if to.length() <= step else light_at + to.normalized() * step
	if is_instance_valid(_light):
		_light.position = light_at
	if is_instance_valid(_motes):
		_motes.position = Iso.ground_to_screen(light_at) + Vector2(0, -14)
	if _hum_live():
		_hum.position = Iso.ground_to_screen(light_at)  # the shimmer goes with the light


## Procession: those the light holds are sent after it. LURE: each lured person is re-sent to the light plus its own offset; ENTHRALL: the
## ring's spots and the held shift by how far the light has moved since they were last set, and each held person's anchor and goal follow.
func _regoal() -> void:
	var d := light_at - _shown
	_shown = light_at
	if _enthrall:
		for i in _spots.size():
			_spots[i] += d
		var arrived := light_at == _dest
		var slice := _regoal_n % REGOAL_SLICES
		_regoal_n += 1
		var i := -1
		for id: int in _held.keys():
			i += 1
			var p := instance_from_id(id) as Person
			if p == null or not p.is_alive() or p.mind != Person.Mind.COMPELLED:
				continue
			if p.anchor != _held[id]:
				# Another power has compelled them since (the same guard as _release_all()): no longer ours, and not taken again.
				_held.erase(id)
				_skipped[p] = true
				continue
			var spot: Vector2 = _held[id] + d
			_held[id] = spot
			p.anchor = spot
			if not arrived and i % REGOAL_SLICES != slice:
				continue  # one A* per person every REGOAL_SLICES ticks, not every tick
			var goal: Vector2 = p.grid.nearest_walkable(spot, 6) if p.grid != null and not p.grid.walkable(spot) else spot
			if goal != Vector2.INF:
				p.redirect(goal)
		return
	for p in _offsets.keys():
		if not is_instance_valid(p) or not p.is_alive():
			_offsets.erase(p)
			continue
		var spot: Vector2 = light_at + _offsets[p]
		if p.grid != null and not p.grid.walkable(spot):
			spot = p.grid.nearest_walkable(spot, 6)
		if spot == Vector2.INF or not p.relure(spot):
			_offsets.erase(p)


func end_now() -> void:
	if _enthrall and not finished:
		_release_all()
	super.end_now()


## The light goes out, at its end or cut short: the shimmer fades and the light is heard going.
func _finish() -> void:
	if not finished:
		_hush(0.6)
		ctx.play(&"wisp_out", light_at)
	super._finish()


## Freed without _finish (a restart clears the effects): the shimmer stops at once (no fade: its parents may be mid-teardown).
func _exit_tree() -> void:
	if _hum_live():
		_hum.stop()
	_hum = null
	super._exit_tree()


## Whether the shimmer's player is still this light's (the pool may have handed it to another cue since).
func _hum_live() -> bool:
	return is_instance_valid(_hum) and _hum.get_meta(&"cue", &"") == &"wisp_hum"


func _hush(seconds: float) -> void:
	if _hum_live():
		ctx.fade_out(_hum, seconds)
	_hum = null


func _fade() -> float:
	return clampf(minf(t / 0.5, (duration - t) / 1.0), 0.0, 1.0)


## The light breathes with the flame, and the flame bobs and trails.
func _fx_process(delta: float) -> void:
	if _procession:
		_drift(delta)
		_regoal_in -= delta
		if _shown != light_at and (_regoal_in <= 0.0 or light_at == _dest):
			_regoal_in = REGOAL_EVERY
			_regoal()
	if _enthrall:
		_scan += delta
		if t >= duration:
			_release_all()
		elif _scan >= ENTHRALL_SCAN:
			_scan = fmod(_scan, ENTHRALL_SCAN)
			_take()
	if is_instance_valid(_light):
		_light.set_param("intensity", (0.65 if _enthrall else 0.4) * _fade() * (0.85 + 0.15 * sin(t * 6.0)))
	if is_instance_valid(_pool):
		_pool.position = light_at
		_pool.set_param("intensity", (0.34 if _enthrall else 0.26) * _fade() * (0.88 + 0.12 * sin(t * 6.0)))
	if is_instance_valid(_flame):
		var way := (Iso.ground_to_screen(light_at) - Iso.ground_to_screen(_was)) / maxf(delta, 0.001)
		_was = light_at
		_lean = _lean.lerp((-way * 0.32).limit_length(14.0), 1.0 - exp(-5.0 * delta))
		_flame.position = (Iso.ground_to_screen(light_at) + Vector2(0, -7.0 + sin(t * 2.2) * 2.0)).round()
		_flame.set_param("fade", _fade())
		_flame.set_param("lean", Vector2(_lean.x, _lean.y))


## Dew on the ground where the light's hold ends: drops and frosted joints that catch it by turns, thickest on the line itself.
class Dew extends Node2D:
	const DROPS := 300
	const GLINT_HZ := 20.0
	var fx: WillOWisp
	## The drops lie on the ground, under everyone's feet; what glints is drawn over the night, or nobody would see it.
	var glints: Node2D
	## [px from the light, 0 to 1 how near the line, when it glints]
	var _drops: Array = []
	## The places and moments of those that can glint.
	var _spots := PackedVector2Array()
	var _when := PackedFloat32Array()
	var _beat := -1

	func _ready() -> void:
		transform = Iso.BASIS.affine_inverse()
		var dice := RandomNumberGenerator.new()
		dice.seed = hash(fx.origin)
		for i in DROPS:
			var a := TAU * (float(i) + dice.randf()) / DROPS
			var off := dice.randf_range(-1.0, 1.0)
			var r := ENTHRALL_R + off * absf(off) * 0.30
			_drops.append([Iso.ground_to_screen(Vector2.from_angle(a) * r).round(), 1.0 - absf(off), dice.randf() * TAU])
			if 1.0 - absf(off) > 0.30:
				_spots.append(_drops[-1][0])
				_when.append(_drops[-1][2])
		glints.draw.connect(_draw_glints)

	func _process(_delta: float) -> void:
		var at := Iso.ground_to_screen(fx.light_at).round()
		position = Iso.BASIS.affine_inverse() * at
		glints.position = at
		# The drops are drawn once and only fade; what glints is drawn anew GLINT_HZ times a second.
		modulate.a = fx._fade()
		glints.modulate.a = modulate.a
		var beat := int(fx.t * GLINT_HZ)
		if beat != _beat:
			_beat = beat
			glints.queue_redraw()

	func _draw() -> void:
		for d: Array in _drops:
			var near: float = d[1]
			# The wet stone, and the drop on it, lit from the upper left.
			draw_rect(Rect2((d[0] as Vector2) - Vector2(1, 0), Vector2(5 if near > 0.5 else 3, 2)), Color(0.04, 0.10, 0.14, 0.40))
			draw_rect(Rect2(d[0], Vector2(2 if near > 0.5 else 1, 1)), Color(GLOW[0] if near > 0.5 else GLOW[1], 0.45 + 0.40 * near))

	func _draw_glints() -> void:
		for i in _spots.size():
			var glint := sin(fx.t * 1.9 + _when[i])
			if glint > 0.62:
				var a := floorf(minf((glint - 0.62) / 0.16, 1.0) * 3.0 + 0.5) / 3.0 * 0.72
				glints.draw_rect(Rect2(_spots[i], Vector2(2, 1)), Color(GLOW[1], a))
				if glint > 0.93:
					glints.draw_rect(Rect2(_spots[i] - Vector2(0, 1), Vector2(1, 3)), Color(GLOW[0], a * 0.8))
