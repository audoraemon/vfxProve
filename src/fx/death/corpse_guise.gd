class_name CorpseGuiseFx
extends FxTimeline
## Corpse Guise (Death, Tier III, quiet; spec 5.3): the MOST people nearest the click within MARK_R (by distance, a tie by
## instance id: no luck) pass as the walking dead for SPAN seconds. Each carries Person.statuses[&"guise"] = the seconds
## left, which this effect counts down and takes off at zero (or when it is cut short), so the guised are seen again the
## moment it ends. What reads it is Person.guised(): the watch looks straight past them (EscortDirector._seen_by(), the
## search's trail, MissionDirector.faithful_seeing()/watchers() asked about them, Crowd.nearest_witness() and
## TempleReport's copy of it, a soldier's choice of whom to fight), Death's own undead spare them (Visitors' spare_guise),
## and Person draws them greyed and shambling head down. A second cast on someone already guised gives them the full SPAN
## again and takes over their count. Quiet: no alarm, no fright, no panic -- only a cold breath (q_guise) nobody turns at.

const MARK_R := 2.0
const MOST := 4
const SPAN := 25.0
## The status this lays (Visitors' spare_guise and Person.guised() read the same key).
const KEY := &"guise"
## A breath of cold air rises from each of the guised every BREATH_EVERY seconds (drawn only).
const BREATH_EVERY := 3.0
## Ash and bone, cold to nothing (Death's palette; no green but in the dead's eyes).
const BREATH := [Color(0.92, 0.94, 0.96, 0.45), Color(0.75, 0.78, 0.8, 0.3), Color(0.55, 0.56, 0.58, 0.12), Color(0.4, 0.4, 0.42, 0.0)]
const ASH := [Color(DeathParts.BONE, 0.8), Color(DeathParts.ASH, 0.6), Color(0.35, 0.35, 0.37, 0.3), Color(0.2, 0.2, 0.22, 0.0)]

## Whose count each guised person's guise is (person instance id -> effect instance id): only that effect counts it down
## and takes it off, so an earlier cast ending never ends a later one's guise.
static var _owner := {}

## The people this cast guised.
var marked: Array[Person] = []
## Their instance ids, to let go of the count even for one freed meanwhile.
var _ids: Array[int] = []

## One mark per guised person (a grey shroud and a closed eye), drawn only; they follow the person and free themselves.
var shrouds: Array[Node2D] = []

var _breath_in := BREATH_EVERY * 0.5
## Heard (skill-tree sound pass): whose turn it is to be heard breathing (one of the guised a breath), and the clock a guise
## lifting may be heard again at (at most every LIFT_QUIET).
const LIFT_QUIET := 0.3
var _breath_turn := 0
var _lift_heard := 0.0


## Whom a click at `at` would guise: the MOST nearest living people out of doors within MARK_R, nearest first, a tie by
## instance id.
static func marked_at(field: EnemyField, at: Vector2, r := MARK_R, most := MOST) -> Array[Person]:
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


## This cast's numbers at its ability level (the consts at level 1): the faithful hidden, the reach, the time.
var lv_most := MOST
var lv_mark_r := MARK_R
var lv_span := SPAN

## Deathless (level 5; DL6): the seconds a guised one lies as a body, then the seconds the guise holds after they rise.
const FALL_TIME := 5.0
const RISEN_GUISE := 10.0
var _twist := false
## Person instance id -> seconds left lying (the guise's own count waits meanwhile); id -> health to rise with; ids already spared.
var _fallen := {}
var _health := {}
var _spent := {}


func _build() -> void:
	lv_most = int(PowerBook.stat(extra, "guise", "MOST", MOST))
	lv_mark_r = float(PowerBook.stat(extra, "guise", "MARK_R", MARK_R))
	lv_span = float(PowerBook.stat(extra, "guise", "SPAN", SPAN))
	_twist = PowerBook.twist_at(extra, "guise")
	duration = lv_span
	busy = 0.8
	marked = marked_at(ctx.field, origin, lv_mark_r, lv_most)
	if marked.is_empty():
		duration = 1.0
		return
	for p in marked:
		p.statuses[KEY] = lv_span
		# A cast taking over an earlier one's guise takes its mark too: one mark per person.
		var before := instance_from_id(int(_owner.get(p.get_instance_id(), 0))) as CorpseGuiseFx
		if before != null and before != self:
			before._drop_marks(p)
			before._let_go(p)
		_owner[p.get_instance_id()] = get_instance_id()
		_ids.append(p.get_instance_id())
		if _twist:
			_health[p.get_instance_id()] = maxf(p.health, Person.HEALTH_SOLDIER if p.soldier else Person.HEALTH_CITIZEN)
			p.deathless = Callable(self, "_spare")
			p.deathless_lie = FALL_TIME - Person.GETUP_SECONDS  # up just as the 5 s end
	ctx.play(&"q_guise", origin)
	var parent: Node2D = ctx.overhead if ctx.overhead != null else ctx.world
	if parent != null:
		for p in marked:
			var m := GuiseMark.new()
			m.who = p
			m.fx = self
			m.sync()
			shrouds.append(track(m, parent) as Node2D)
	if DominionParts.staged(self):
		# The grave's cold settles on each of them: ash motes drawn down, and a first breath of cold.
		for p in marked:
			DominionParts.motes(self, p.ground_pos, ASH, 6)
		_breathe(false)


## Whether this cast still keeps `p`'s guise: it laid it, no later cast took it over, and it is still on. A Variant: `p` may be freed.
func _keeps(p: Variant) -> bool:
	return is_instance_valid(p) and (p as Person).statuses.has(KEY) \
		and int(_owner.get((p as Person).get_instance_id(), 0)) == get_instance_id()


func _fx_process(delta: float) -> void:
	for p in marked:
		if not _keeps(p):
			continue
		if _fallen.has(p.get_instance_id()):
			if not p.is_alive():
				# Died again while lying (a second death is not caught): the guise and the shroud go with them.
				_rise(p, false)
				_lift(p)
				continue
			# Lying as a body: the guise waits, and the rise comes when the 5 s are up.
			_fallen[p.get_instance_id()] = float(_fallen[p.get_instance_id()]) - delta
			if float(_fallen[p.get_instance_id()]) <= 0.0:
				_rise(p, true)
			continue
		var left := float(p.statuses[KEY]) - delta
		if left <= 0.0 or not p.is_alive():
			_lift_sound(p)
			_lift(p)
		else:
			p.statuses[KEY] = left
	if not DominionParts.staged(self):
		return
	_breath_in -= delta
	if _breath_in <= 0.0:
		_breath_in = BREATH_EVERY
		_breathe()


## A thin breath of cold air from each of the guised still out of doors.
## `heard`: one of them is heard breathing too, in turn (not with the cast's own cold breath).
func _breathe(heard := true) -> void:
	var out: Array[Person] = []
	for p in marked:
		if _keeps(p) and p.is_alive() and not p.inside:
			out.append(p)
			FxParts.smoke(self, p.foot_px() + Vector2(0, -15), 1.5, 6.0, 0.25, Vector2(6, 14),
				Vector2(1, 2), Vector2(0.6, 1.0), Color(0, 0, 0, 0), BREATH, ctx.overhead)
	if heard and not out.is_empty():
		ctx.play(&"guise_breath", out[_breath_turn % out.size()].ground_pos, 0.0)
		_breath_turn += 1


## Asked by Person.die() of a guised one at level 5: the first death in this cast is a fall, not a death (no kill counted, no
## alarm, nothing to raise or take); a second one in the same cast is not asked (the callable is spent) and kills.
func _spare(who: Person, _kind: StringName) -> bool:
	var id := who.get_instance_id()
	if not _keeps(who) or _spent.has(id):
		return false
	_spent[id] = true
	who.deathless = Callable()
	_fallen[id] = FALL_TIME
	who.hold_pace(get_instance_id(), 0.0)
	duration = maxf(duration, t + FALL_TIME + RISEN_GUISE)
	return true


## `p` gets up (the 5 s are up, or the cast lets go of them): full health, pace free, and when `renew` the guise holds
## RISEN_GUISE more from now. Safe for one freed or dead meanwhile.
func _rise(p: Variant, renew: bool) -> void:
	if p == null or not is_instance_valid(p):
		return
	var who := p as Person
	var id := who.get_instance_id()
	_fallen.erase(id)
	who.free_pace(get_instance_id())
	if who.is_alive():
		who.stand_up()  # the 5 s are up: on his feet now, not a think-tick later
		who.health = float(_health.get(id, who.health))
		if renew and _keeps(who):
			who.statuses[KEY] = RISEN_GUISE


## This cast lets go of `p`'s deathless fall (their guise ended, was taken over, or the cast is over): up now if lying, and
## nothing left to spare them.
func _let_go(p: Variant) -> void:
	if p == null or not is_instance_valid(p):
		return
	var who := p as Person
	if who.deathless == Callable(self, "_spare"):
		who.deathless = Callable()
	if _fallen.has(who.get_instance_id()):
		_rise(who, false)


## `p`'s guise is off: he is seen again.
func _lift(p: Person) -> void:
	_let_go(p)
	p.statuses.erase(KEY)
	_owner.erase(p.get_instance_id())


## Heard: `p` breathes in as the guise comes off (alive and out of doors), at most every LIFT_QUIET.
func _lift_sound(p: Person) -> void:
	if p.is_alive() and not p.inside and t >= _lift_heard:
		_lift_heard = t + LIFT_QUIET
		ctx.play(&"guise_lift", p.ground_pos, 0.0)


func _finish() -> void:
	for p in marked:
		if _keeps(p):
			_lift_sound(p)
	_release()
	_free_marks()
	super()


## Marks on `p` (a cast took his guise over) go now.
func _drop_marks(p: Person) -> void:
	for i in range(shrouds.size() - 1, -1, -1):
		var m := shrouds[i]
		if not is_instance_valid(m):
			shrouds.remove_at(i)
		elif (m as GuiseMark).who == p:
			m.queue_free()
			shrouds.remove_at(i)


func _free_marks() -> void:
	for m in shrouds:
		if is_instance_valid(m):
			m.queue_free()
	shrouds.clear()


func _exit_tree() -> void:
	_unspare_all()
	_free_marks()
	super()


## Freed without finishing (its parent torn down mid-night): the guise still comes off and the count is let go.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_unspare_all()
		_release()
		_free_marks()


## Level 5: every callable this cast laid is cleared and everyone lying gets up (nothing left behind). No-op below level 5.
func _unspare_all() -> void:
	if not _twist:
		return
	for id in _ids:
		_let_go(instance_from_id(id))


## Every guise this cast still keeps comes off, and its share of _owner is let go (for one freed meanwhile too). Safe to call twice.
func _release() -> void:
	_unspare_all()
	for p in marked:
		if _keeps(p):
			_lift(p)
	for id in _ids:
		if int(_owner.get(id, 0)) == get_instance_id():
			_owner.erase(id)
	_ids.clear()


## The mark over one guised person: a winding sheet of old grave linen round him, head to knee (winding_sheet.gdshader), and a closed eye over his
## head, for as long as `fx` keeps his guise. While he lies as a body only the eye is there. Drawn only (no simulation state); frees itself when the
## guise lifts or he is gone.
class GuiseMark extends Node2D:
	const SHADER := preload("res://shaders/winding_sheet.gdshader")
	const SPAN_PX := Vector2(28, 40)
	const FEET := Vector2(14, 34)
	## The shut eye, row by row: b the bone curve of the lid and its lashes, l the dark plate under it, as under the watch's open eye (Person._glyph()), so that it reads on any ground.
	const EYE: Array[String] = ["lllllllll", "lllllllll", "lllllllll", "lbblllbbl", "llbbbbbll", "lbllbllbl", "lllllllll"]
	const LID := Color(0.12, 0.08, 0.02)
	## How long the sheet takes to wind round him (seconds).
	const WIND := 0.7
	var who: Person
	var fx: CorpseGuiseFx
	var _head := 17.0
	var _clock := 0.0
	var _sheet: Sheet

	func sync() -> void:
		if not is_instance_valid(who):
			return
		position = who.foot_px()
		_head = VeilCastLooks.head_of(who)

	func _ready() -> void:
		_sheet = Sheet.new()
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter(&"span", SPAN_PX)
		m.set_shader_parameter(&"feet", FEET)
		m.set_shader_parameter(&"seed", float((who.get_instance_id() if is_instance_valid(who) else 0) % 97))
		_sheet.material = m
		_sheet.show_behind_parent = true
		add_child(_sheet)
		_dress()

	func _dress() -> void:
		if _sheet == null:
			return
		_sheet.visible = is_instance_valid(fx) and is_instance_valid(who) and not fx._fallen.has(who.get_instance_id())
		var m := _sheet.material as ShaderMaterial
		m.set_shader_parameter(&"head", _head)
		m.set_shader_parameter(&"clock", _clock)
		m.set_shader_parameter(&"wound", clampf(_clock / WIND, 0.0, 1.0))

	func _process(delta: float) -> void:
		if fx == null or not is_instance_valid(fx) or not fx._keeps(who):
			queue_free()
			return
		_clock += delta
		sync()
		visible = who.is_alive() and not who.inside
		_dress()
		queue_redraw()

	func _draw() -> void:
		if fx == null or not is_instance_valid(fx) or not fx._keeps(who):
			return
		var at := Vector2(-4, -_head - 6.0 - EYE.size())
		# The closed eye.
		for y in EYE.size():
			for x in EYE[y].length():
				var c := EYE[y][x]
				if c != ".":
					draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), DeathParts.BONE if c == "b" else LID)


	class Sheet extends Node2D:
		func _draw() -> void:
			draw_texture_rect(EvernightSky.white(), Rect2(-FEET, SPAN_PX), false)
