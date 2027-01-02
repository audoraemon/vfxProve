class_name CloakOfNightFx
extends FxTimeline
## Cloak of Night (Veil, Tier 2; spec 5.4): the MOST people nearest the click within MARK_R (3 within 2 in the light, 8 within 4
## in the dark: VeilRules.SIZES; nearest first, a tie by instance id: no luck) are hidden from the watch for SPAN seconds. Each
## carries Person.statuses[&"cloak"] = the seconds left, which this cast counts down and takes off at zero (or when it is cut
## short or freed). What reads it is Person.hidden_from_watch(): the witness check, the watch's and the search's sight, a
## soldier's choice of whom to fight. Not a guise: guised() stays false (the cloaked walk normally, Death's undead do not spare
## them). A second cast on someone cloaked gives them the full SPAN again and takes over their count: each person's owner is
## the cast's instance id, kept on the person (no statics), so one cast ending never lifts another's cloak. Silent: no alarm,
## no fright. Drawn: a cloak of dark cloth on each cloaked person, in the god's overhead layer only. Lands its dusk.

const SPAN := 25.0
## The cloaks are heard to drop this long before they are gone.
const DROP_HEARD := 0.3
## When the cloak has landed: the other slots unlock then (busy), while the cloak runs on (C16, as Unseen Hour's T_FALL).
const T_LAND := 0.5
## The status this lays (Person.hidden_from_watch() reads the same key).
const KEY := &"cloak"
## The person's meta that names the cast keeping his cloak.
const OWNER := &"cloak_owner"

## Averted Eyes: how often the cast looks for the watch near the cloaked (seconds), how near (ground units) and how long he is turned.
const TICK := 0.25
const TURN_R := 2.0
const TURN_TIME := 6.0

## The instance ids of the people this cast cloaked (they may be freed meanwhile).
var _ids: Array[int] = []
## The cast's look while it plays (tests): the strips of cloth on their way.
var cast_look: Node2D
## The shimmers, one per cloaked person.
var shimmers: Array[Node2D] = []
## This cast's span, at its level (SPAN at level 1).
var lv_span := SPAN
## Averted Eyes (level 5, Veil ability levels B2): the twist's gate, the polling accumulator, the watch this cast has turned (instance
## ids: once each) and how many.
var _twist := false
var _tick := 0.0
var _turned := {}
var turned := 0
## The people this cast has eyed without turning them (instance ids: once each).
var _eyed_once := {}


## Whom a click at `at` would cloak: the `most` nearest living people out of doors within `r`, nearest first, a tie by id.
static func marked_at(field: EnemyField, at: Vector2, r := 2.0, most := 3) -> Array[Person]:
	var out: Array[Person] = []
	if field == null:
		return out
	for e in field.in_radius(at, r):
		var p := e as Person
		if p != null and p.is_alive() and not p.inside:
			out.append(p)
	out.sort_custom(func(a: Person, b: Person) -> bool:
		var da := a.ground_pos.distance_squared_to(at)
		var db := b.ground_pos.distance_squared_to(at)
		return da < db if da != db else a.get_instance_id() < b.get_instance_id())
	return out.slice(0, most)


func _build() -> void:
	lv_span = PowerBook.stat(extra, "cloak", "SPAN", SPAN)
	_twist = PowerBook.twist_at(extra, "cloak")
	duration = lv_span
	busy = T_LAND
	var r := VeilParts.size(self, "cloak", "MARK_R")
	var most := int(VeilParts.size(self, "cloak", "MOST"))
	var marked := marked_at(ctx.field if ctx != null else null, origin, r, most)
	VeilParts.land(self, origin, r)
	if ctx != null:
		ctx.play(&"v_cloak", origin)
		at(maxf(lv_span - DROP_HEARD, T_LAND), _drop_sound)
	if ctx != null and ctx.overhead != null and DominionParts.staged(self):
		# The cast's look: shadow runs together at the click, and strips of night cloth fly up out of it to each one it hides.
		var c := VeilCastLooks.CloakCast.new()
		c.from = Iso.ground_to_screen(origin)
		c.land = T_LAND
		for p in marked:
			c.ids.append(p.get_instance_id())
		cast_look = track(c, ctx.overhead) as Node2D
		if ctx.ground != null:
			var pool := VeilCastLooks.Wave.new()
			pool.r = 1.1
			pool.grow = 0.28
			pool.hold = 0.12
			pool.fade = 0.7
			pool.position = origin
			pool.z_index = 2
			track(pool, ctx.ground)
	if marked.is_empty():
		duration = 1.0
		return
	for p in marked:
		p.statuses[KEY] = lv_span
		p.set_meta(OWNER, get_instance_id())
		_ids.append(p.get_instance_id())
	var parent: Node2D = ctx.overhead if ctx.overhead != null else ctx.world
	if parent != null:
		for p in marked:
			var m := CloakShimmer.new()
			m.who_id = p.get_instance_id()
			m.fx_id = get_instance_id()
			m.sync()
			shimmers.append(track(m, parent) as Node2D)


## The person with this instance id, or null if freed.
static func _person(id: int) -> Person:
	return instance_from_id(id) as Person


## Whether this cast still keeps `p`'s cloak: it laid it, no later cast took it over, and it is still on.
func _keeps(p: Person) -> bool:
	return p != null and p.statuses.has(KEY) and int(p.get_meta(OWNER, 0)) == get_instance_id()


func _fx_process(delta: float) -> void:
	var keeps := false
	for id in _ids:
		var p := _person(id)
		if not _keeps(p):
			continue
		var left := float(p.statuses[KEY]) - delta
		if left <= 0.0 or not p.is_alive():
			_lift(p)
		else:
			p.statuses[KEY] = left
			keeps = true
	if _twist and keeps:
		_tick += delta
		if _tick >= TICK:
			_tick = 0.0
			_avert()


## Averted Eyes (level 5): the watch within TURN_R of a man this cast keeps -- alive, out of doors, not held by another Veil power, not
## turned by this cast before -- is eyed and turned away for TURN_TIME. Nearest to the cloaked first (the cloaked in the order they
## were marked), a tie by instance id: no luck. The turned run down on their own timer, so ending the cast turns nobody back.
func _avert() -> void:
	if ctx == null or ctx.field == null or ctx.crowd == null:
		return
	for id in _ids:
		var c := _person(id)
		if not _keeps(c):
			continue
		var near: Array[Person] = []
		for e in ctx.field.in_radius(c.ground_pos, TURN_R):
			var w := e as Person
			if (w != null and w != c and w.is_alive() and not w.inside and ctx.crowd.is_watch(w)
					and not _turned.has(w.get_instance_id()) and not VeilParts.held(w)):
				near.append(w)
		near.sort_custom(func(a: Person, b: Person) -> bool:
			var da := a.ground_pos.distance_squared_to(c.ground_pos)
			var db := b.ground_pos.distance_squared_to(c.ground_pos)
			return da < db if da != db else a.get_instance_id() < b.get_instance_id())
		for w in near:
			if w.ground_pos.distance_to(c.ground_pos) > TURN_R or _turned.has(w.get_instance_id()):
				continue
			if _eyed_only(w):
				# The spared, a man the god or the mission holds and one on a duty: eyed (once), never turned (VL67, VL68).
				if not _eyed_once.has(w.get_instance_id()):
					_eyed_once[w.get_instance_id()] = true
					PaleEye.mark(self, w, "cloak")
				continue
			if w.turn_away(TURN_TIME):
				_turned[w.get_instance_id()] = true
				turned += 1
				PaleEye.mark(self, w, "cloak")


## Whether `w` is only eyed, never turned: one of the spared (the god's believers, whom the mission keeps alive), one the god's own
## Dominion power holds, one the mission holds (a seizer with his charge) or one on a duty.
func _eyed_only(w: Person) -> bool:
	return ctx.crowd.spared(w) or w.held_by_god() or ctx.crowd.held_by_mission(w) or w.mind == Person.Mind.DUTY


## Their time is up: one cloak is heard to drop, the nearest to where the player looks (sound only).
func _drop_sound() -> void:
	var spots: Array[Vector2] = []
	for id in _ids:
		var p := _person(id)
		if _keeps(p) and p.is_alive():
			spots.append(p.ground_pos)
	if not spots.is_empty():
		ctx.play(&"v_cloak_off", HeldSound.nearest(ctx, spots))


func _lift(p: Person) -> void:
	p.statuses.erase(KEY)
	p.remove_meta(OWNER)


## Every cloak this cast still keeps comes off. Safe to call twice, and for people freed meanwhile.
func _release() -> void:
	for id in _ids:
		var p := _person(id)
		if _keeps(p):
			_lift(p)
	_ids.clear()


func _finish() -> void:
	_release()
	super()


func _exit_tree() -> void:
	_release()
	super()


## Freed without finishing (an effect layer torn down outside the tree): the cloaks still come off.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_release()


## The cloak on one person, for as long as `fx_id`'s cast keeps him: a hood and a long dark cloth, open down the front so he is still known by
## his clothes (night_cloak.gdshader; 2027-01-01). Drawn only (no simulation state); it frees itself when the cloak lifts or he is gone, and
## hides while he is indoors.
class CloakShimmer extends Node2D:
	const SHADER := preload("res://shaders/night_cloak.gdshader")
	const SPAN := Vector2(40.0, 56.0)
	const FEET := Vector2(20.0, 48.0)
	var who_id := 0
	var fx_id := 0
	var _head := PeopleArt.FIGURE_H
	var _clock := 0.0
	var _mat := ShaderMaterial.new()

	func _init() -> void:
		_mat.shader = SHADER
		_mat.set_shader_parameter(&"span", SPAN)
		_mat.set_shader_parameter(&"feet", FEET)
		material = _mat

	func _fx() -> CloakOfNightFx:
		return instance_from_id(fx_id) as CloakOfNightFx

	func _who() -> Person:
		return instance_from_id(who_id) as Person

	func sync() -> void:
		var who := _who()
		if who == null:
			return
		position = who.foot_px()
		_head = VeilCastLooks.head_of(who)
		_show()

	func _process(delta: float) -> void:
		var fx := _fx()
		var who := _who()
		if fx == null or who == null or not fx._keeps(who):
			queue_free()
			return
		_clock += delta
		sync()
		visible = who.is_alive() and not who.inside

	func _show() -> void:
		_mat.set_shader_parameter(&"head", _head)
		_mat.set_shader_parameter(&"clock", _clock)
		_mat.set_shader_parameter(&"seed", float(who_id % 23))
		_mat.set_shader_parameter(&"shut", shut())

	## 0..1: how far it has closed round him, from the ground up, as the strip of cloth reaches him.
	func shut() -> float:
		return clampf((_clock - T_LAND * 0.8) / 0.35, 0.0, 1.0)

	func _draw() -> void:
		draw_texture_rect(EvernightSky.white(), Rect2(-FEET, SPAN), false)
