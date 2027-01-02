class_name GravecallFx
extends FxTimeline
## Gravecall (Death, Tier II; spec 5.2): no body is needed. The first click calls SPIRITS wraiths up out of the ground
## (DeathParts.haunt()), the second (extra["to"]) sends them: they drift through walls, slightly apart, to that spot and haunt a
## circle of HAUNT_R there for HAUNT seconds -- everyone within it flees, afresh each second. A soldier a spirit passes through
## (within PASS_R) is frozen for FREEZE seconds, once per soldier per spirit. At the end every spirit is recalled and thins away.
## It kills nobody (Rules.POWER_KINDS: []). Loud (PowerBook.REACH): the danger counts from T_RISE, when the dead rise.

## The ground breathes, and the spirits stand at T_RISE.
const T_RISE := 0.8
const SPIRITS := 3
## The circle they haunt, how long they haunt it, how long a soldier they pass through stays frozen, how close counts as through.
const HAUNT_R := DeathParts.SPIRIT_FRIGHT_R
const HAUNT := 20.0
const FREEZE := 3.0
const PASS_R := 0.5
## How far apart the three float (at the rise and at the haunt), the longest they take to get there (a farther haunt is drifted
## to faster), how near their spot counts as there, and how often the haunt frightens (a spirit's own rhythm).
const SPREAD := 0.6
const TRAVEL_MAX := 12.0
const ARRIVED := 0.3
const FRIGHT_EVERY := Visitors.FRIGHT_EVERY
## At the end they thin away over FADE.
const FADE := 0.6
## The cold glow under each wraith.
const GLOW := 0.35
## Cold grave light and pale fire (Death's palette).
## Heard (skill-tree sound pass): a soldier frozen at most once every FREEZE_QUIET; the haunt's loop fades over HUSH.
const FREEZE_QUIET := 0.4
const HUSH := 0.8
const PALE := [Color("eaf4ff"), Color("c8f0dc"), Color(0.5, 0.9, 0.7, 0.5), Color(0.2, 0.4, 0.35, 0.0)]
const DUST := [Color(0.85, 0.82, 0.74, 0.5), Color(0.6, 0.6, 0.6, 0.38), Color(0.42, 0.42, 0.44, 0.2), Color(0.3, 0.3, 0.32, 0.0)]

var visitors: Visitors
var spirits: Array[Animal] = []
## Whether they have all reached the spot and are haunting it now.
var haunting := false

var _to := Vector2.ZERO
var _slots: Array[Vector2] = []
var _started := -1.0
var _fright_in := 0.0
var _passed := {}  # spirit -> {soldier: true}
var _ended := false
## A cold glow under each wraith while it haunts (staged only), by the wraith's index in spirits.
var _glows := {}  # int -> QuadFx
## Where each wraith's light last was (_light_at()).
var _lit_at := {}  # int -> Vector2
## This cast's numbers at its ability level (the consts at level 1): the wraiths, the haunt time, a soldier's freeze.
var lv_spirits := SPIRITS
var lv_haunt := HAUNT
var lv_freeze := FREEZE
## The level-5 twist (Swelling Host): a death inside HAUNT_R of the haunt spot, while it haunts, raises one more wraith at the body,
## HOST_MAX at most per cast. `_hearing` is the signal this cast connected (undone on _finish and _exit_tree).
const HOST_MAX := 4
var _twist := false
var _hosted := 0
var _hearing: EnemyField
## The haunt's loop while it plays, and the clock a frozen soldier may be heard again at (sound only).
var _haunt_snd: Node
var _freeze_heard := 0.0


func _build() -> void:
	_twist = PowerBook.twist_at(extra, "gravecall")
	lv_spirits = int(PowerBook.stat(extra, "gravecall", "SPIRITS", SPIRITS))
	lv_haunt = float(PowerBook.stat(extra, "gravecall", "HAUNT", HAUNT))
	lv_freeze = float(PowerBook.stat(extra, "gravecall", "FREEZE", FREEZE))
	_to = extra.get("to", origin)
	duration = T_RISE + TRAVEL_MAX + lv_haunt + FADE + 2.0  # a safe ceiling: _end_life() sets the real end
	busy = T_RISE
	var parent: Node2D = ctx.world if ctx.world != null else ctx.overhead
	var grid: WalkGrid = ctx.crowd._grid if ctx.crowd != null else null
	visitors = Visitors.new().setup(ctx.field, ctx.crowd, grid, parent)
	for k in lv_spirits:
		var ang := TAU * float(k) / float(lv_spirits) + 0.5
		_slots.append(_to + Vector2.from_angle(ang) * SPREAD)
	at(T_RISE, _rise)
	if _twist and ctx.field != null:
		_hearing = ctx.field
		_hearing.enemy_killed.connect(_on_killed)
	ctx.play(&"gravecall_rise", origin, 0.0)
	if not DominionParts.staged(self):
		return
	var light := FxParts.ground_light(self, origin, 1.6, DeathParts.GRAVE_GREEN, 0.0)
	light.tween_param("intensity", 0.0, 0.7, T_RISE, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	light.tween_param("intensity", 0.7, 0.0, 1.0, T_RISE)
	OpenGrave.dig(self, origin, T_RISE)
	FxParts.smoke(self, Iso.ground_to_screen(origin), 12.0, 20.0, T_RISE, Vector2(8, 18), Vector2(2, 4), Vector2(0.5, 1.0), Color(DeathParts.GRAVE_GREEN, 0.2), DUST)


## The spirits stand, a little apart, and set off for the second click.
func _rise() -> void:
	var trip := origin.distance_to(_to)
	var base := DeathParts.SPIRIT_SPEED * Animal.DOG_SPEED * Animal.RUN
	var mul := maxf(1.0, trip / (base * TRAVEL_MAX))
	for k in lv_spirits:
		var ang := TAU * float(k) / float(lv_spirits) + 0.5
		var a := DeathParts.haunt(visitors, origin + Vector2.from_angle(ang) * SPREAD * 0.5)
		a.speed_mul *= mul
		spirits.append(a)
		_passed[a] = {}
		if k == 0:
			ctx.play(&"wraith_rise", origin, 0.0)
		if DominionParts.staged(self):
			var at := a.ground_pos
			_lit_at[k] = at
			_glows[k] = FxParts.ground_light(self, at, 1.0, DeathParts.GRAVE_GREEN, GLOW, _light_at.bind(k))
	if DominionParts.staged(self):
		var sp := Iso.ground_to_screen(origin)
		# The light comes up out of the grave and no longer blots out the street.
		var burst := FxParts.bloom(self, sp + Vector2(0, -6), 26.0, DeathParts.PALE_FIRE, 1.0, 1.0)
		burst.tween_param("intensity", 0.34, 0.0, 0.7, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
		burst.life = 0.75
		FxParts.sparks(self, ctx.overhead, sp + Vector2(0, -8), 12, PALE, Vector2(20, 80), Vector2(40, 120))


## Where wraith `k`'s light is: at it; once it is gone, where it was last seen, until the light is out. The light asks the cast by the wraith's
## number: a lambda that held the wraith itself was an engine error every frame once it was freed, and sent the light back to where it rose.
func _light_at(k: int) -> Vector2:
	if k < spirits.size() and is_instance_valid(spirits[k]):
		_lit_at[k] = spirits[k].ground_pos
	return _lit_at[k]


func _fx_process(delta: float) -> void:
	if visitors == null:
		return
	visitors.step(delta)
	if spirits.is_empty() or _ended:
		return
	var all_there := true
	for k in spirits.size():
		var a := spirits[k]
		if not is_instance_valid(a):
			if _glows.has(k):  # a slain wraith's glow goes out with it
				(_glows[k] as QuadFx).tween_param("intensity", GLOW, 0.0, FADE)
				_glows.erase(k)
			continue
		if a.ground_pos.distance_to(_slots[k]) > ARRIVED:
			a.walk_to(_slots[k], delta, null)  # straight through whatever stands between
			all_there = false
		_freeze_soldiers(a)
		if _glows.has(k):
			(_glows[k] as QuadFx).position = a.ground_pos
	if all_there and not haunting:
		haunting = true
		_started = t
		_haunt_snd = ctx.play(&"wraith_haunt", _to, 0.0)
	_fright_in -= delta
	if _fright_in <= 0.0:
		_fright_in = FRIGHT_EVERY
		_haunt_fright()
	if haunting and t - _started >= lv_haunt:
		_end_life()


## Swelling Host: a death inside the haunt circle, while the spirits haunt it, raises one more wraith at the body, which haunts
## there until the cast's haunt ends (it is recalled with the rest). HOST_MAX of them per cast; each cast counts its own.
func _on_killed(e: DummyEnemy, _kind: StringName) -> void:
	if not _twist or not haunting or _ended or _hosted >= HOST_MAX or visitors == null or not is_instance_valid(e):
		return
	var at := e.ground_pos
	if at.distance_to(_to) > HAUNT_R:
		return
	_hosted += 1
	var a := DeathParts.haunt(visitors, at)
	var k := spirits.size()
	spirits.append(a)
	_slots.append(at)
	_passed[a] = {}
	ctx.play(&"wraith_rise", at, -6.0)
	if DominionParts.staged(self):
		_lit_at[k] = at
		_glows[k] = FxParts.ground_light(self, at, 1.0, DeathParts.GRAVE_GREEN, GLOW, _light_at.bind(k))
		OpenGrave.dig(self, at, 0.3, 0.6)
		FxParts.smoke(self, Iso.ground_to_screen(at), 6.0, 20.0, 0.5, Vector2(8, 20), Vector2(2, 4), Vector2(0.5, 1.0), Color(DeathParts.GRAVE_GREEN, 0.2), DUST)


func _unhear() -> void:
	if _hearing != null and is_instance_valid(_hearing) and _hearing.enemy_killed.is_connected(_on_killed):
		_hearing.enemy_killed.disconnect(_on_killed)
	_hearing = null


## The people near the spirits flee: around the spot once they are there, around their middle on the way.
func _haunt_fright() -> void:
	if ctx.crowd == null:
		return
	var mid := Vector2.ZERO
	var n := 0
	for a in spirits:
		if is_instance_valid(a):
			mid += a.ground_pos
			n += 1
	if n == 0:
		return
	ctx.crowd.fright(_to if haunting else mid / float(n), HAUNT_R, 0.5, 2.0, 3.0, 3.0, &"beast")


## A soldier within PASS_R of spirit `a` is rooted for FREEZE, once per soldier per spirit.
func _freeze_soldiers(a: Animal) -> void:
	if ctx.crowd == null:
		return
	var seen: Dictionary = _passed[a]
	ctx.field.wake_radius(a.ground_pos, PASS_R)
	for s: Person in ctx.crowd.soldiers:
		if not is_instance_valid(s) or not s.is_alive() or seen.has(s):
			continue
		if s.ground_pos.distance_to(a.ground_pos) <= PASS_R:
			seen[s] = true
			s.stun(lv_freeze)
			if t >= _freeze_heard:
				_freeze_heard = t + FREEZE_QUIET
				ctx.play(&"wraith_freeze", s.ground_pos, 0.0)


## The 20 s are up: every spirit is recalled and thins away.
func _end_life() -> void:
	if _ended:
		return
	_ended = true
	haunting = false
	_unhear()
	_hush(HUSH)
	if visitors == null:
		return
	if not visitors.living().is_empty():
		ctx.play(&"undead_ash", _to, 0.0)
	for q: QuadFx in _glows.values():
		q.tween_param("intensity", GLOW, 0.0, FADE)
	if DominionParts.staged(self):
		for a in visitors.living():
			FxParts.smoke(self, Iso.ground_to_screen(a.ground_pos), 6.0, 24.0, FADE * 0.5, Vector2(10, 26), Vector2(2, 4), Vector2(0.5, 1.0), Color(0, 0, 0, 0), PALE)
	visitors.recall(FADE)
	duration = t + FADE + 0.1


## The haunt's loop fades over `seconds`, if it is still this cast's to fade (sound only).
func _hush(seconds: float) -> void:
	if _haunt_snd != null and is_instance_valid(_haunt_snd) and _haunt_snd.get_meta(&"cue", &"") == &"wraith_haunt":
		if seconds > 0.0:
			ctx.fade_out(_haunt_snd, seconds)
		elif _haunt_snd is AudioStreamPlayer2D:
			(_haunt_snd as AudioStreamPlayer2D).stop()
	_haunt_snd = null


func _finish() -> void:
	_unhear()
	_hush(HUSH)
	if visitors != null:
		visitors.clear()
	super()


## Freed without _finish (Battlefield.clear_effects() on a restart): the spirits are gone all the same, the pack only queued for
## freeing (its parents may be mid-teardown). After _finish there is nothing left to do here.
func _exit_tree() -> void:
	_unhear()
	_hush(0.0)
	if visitors != null:
		visitors.clear(true)
	spirits.clear()
	super()
