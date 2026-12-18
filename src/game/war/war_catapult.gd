class_name WarCatapult
extends DummyEnemy
## Halcyon's catapult (Crusade War 2 spec 6.3, CW2-20): a DummyEnemy in the crowd's EnemyField, so the powers find it, that takes blows and not health. It rolls the road from
## camp to its emplacement (WarCatapult.emplacement(), the road CATAPULT_RANGE back from our line) only while CREW_MIN of its crew stand beside it and none is held (a crewman in a
## Leaving Is Prohibited cell cannot load it); with fewer a fresh crew comes after NEW_CREW_SECONDS, CATAPULT_NEW_CREWS times, then it stands for good.
## From its emplacement it throws every CATAPULT_EVERY seconds: the director's `target_provider` names the ground to hit; STONE_WARN seconds before the stone lands `throw_warned`
## fires (the director draws a ground shadow), STONE_FLIGHT before it lands `stone_thrown` fires (the director adds a WarShots STONE), and at the landing `hurt_at` is called
## with STONE_R and STONE_HURT and `stone_landed` fires. No target: it holds, the countdown waits at STONE_WARN. A stone thrown is a crusader blow; the god's spares do not apply.
## Blows: CATAPULT_BLOWS power blows, one per cast, wreck it (it burns out where it stands). Melee never hurts it and nothing lifts, shoves or folds it. A turned crew (the director sets
## `turned`) keeps throwing and asks the provider for Halcyon's own block.

signal blow_taken(left: int)
signal catapult_wrecked
## A stone will land at `at` in `eta` seconds (the shadow).
signal throw_warned(at: Vector2, eta: float)
## The stone leaves the arm: from, to and its flight in seconds.
signal stone_thrown(from: Vector2, to: Vector2, flight: float)
signal stone_landed(at: Vector2)
## A shadow shown for a stone that will never fall (the catapult was wrecked first).
signal throw_cancelled(at: Vector2)
signal emplaced
## Crusade War 2 (CW2-10): the engine struck what holds it on the road (a barricade), once per OBSTACLE_STRIKE.
signal obstacle_struck

const CATAPULT_RANGE := 20.0
const CATAPULT_REACH := 26.0
const CATAPULT_EVERY := 14.0
const CATAPULT_BLOWS := 2
const CATAPULT_NEW_CREWS := 1
## The catapult's pace on the road in ground units a second (the ram's is about a third of it): from camp it is in place well before the gate falls.
const CATAPULT_PACE := 0.7
const OBSTACLE_STRIKE := 4.0
const STONE_WARN := 2.5
const STONE_FLIGHT := 0.9
const STONE_R := 1.6
## Crusade War 3 (CW3-21): while archers stand on the wall walk in reach, every WALL_EVERY-th throw (the first included) is aimed at the wall; the rest keep CW2's largest block.
const WALL_EVERY := 2
const STONE_HURT := 1.5
const CREW_MIN := 2
const CREW_NEAR := 2.5
const NEW_CREW_SECONDS := 20.0
const BLOW_GAP := 0.4
const LIFT_REFUSAL_R := 3.0
const LIFT_WORDS := "TOO HEAVY TO LIFT"
## Its sheet (the war atlas's "catapult" object sheet, PeopleArt.catapult_sheet(), drawn south-west, mirrored south-east): the loaded still (stone in the cup), "throw" (frames 3 to 8 play across
## the 0.5 s after the stone leaves: the arm swings up and over, the stone is gone) and then the arm stays spent while it reloads, the loaded still returning at the warning; "wrecked" holds its last
## frame. The greybox below is drawn while the atlas has none. The stone's flight is WarShots'.
const THROW_FIRST := 3
const WRECK_FPS_C := 12.0

const WOOD := Color("5a3f28")
const WOOD_DARK := Color("3a2818")
const IRON := Color("8c929c")
const STONE_COL := Color("a09890")

var crew: Array[Person] = []
var new_crew_provider := Callable()
var crowd: Crowd
## Callable() -> int: the number of the power cast now (one cast is one blow). Empty: BLOW_GAP separates blows.
var cast_serial := Callable()
## Callable(for_halcyon: bool) -> Vector2: the ground a stone should land on now, or Vector2.INF for no target in reach. True when the crew is turned (Halcyon's own densest block).
var target_provider := Callable()
## Callable(at: Vector2, r: float, hurt: float): the director's blow where a stone lands (it knows whose side to hurt: `turned`).
var hurt_at := Callable()
## Callable(Person) -> bool: whether a crewman is free to work (not held). Empty: not inside a Leaving Is Prohibited cell.
var crew_free := Callable()
var turned := false
## Crusade War 2 (CW2-10): Callable() -> bool, true while something on the road holds it (a barricade): it stops and strikes it every OBSTACLE_STRIKE instead of rolling. Empty: the road is clear.
var obstacle := Callable()

var _road := PackedVector2Array()
var _road_end_s := 0.0
var _s := 0.0
var _speed := CATAPULT_PACE
var _blows := 0
var _clock := 0.0
var _last_blow := -100.0
var _last_cast := -1
var _new_in := -1.0
var _crews_sent := 0
var _next_in := -1.0
var _aim := Vector2.INF
## Stones aimed so far (the wall rota's count: `wall_turn()` reads it, `_throw` moves it when a stone is aimed).
var _aimed := 0
## Every n-th stone falls on the wall (the Siege-master's commander sets 1: every one while archers stand there).
var wall_every := WALL_EVERY
var _flown := false
var _emplaced := false
var _throw_show := 0.0
var _has_thrown := false  # drawing only: the arm is spent until the next stone is loaded
var _over := false
var _obstacle_held := false
var _obstacle_in := OBSTACLE_STRIKE


## The point the catapult stands at for our line's centre (pure): on the road CATAPULT_RANGE back from the road's point nearest `line_centre`, walking back toward the camp until it is
## off the water and the ford. Always a point on the field's road.
static func emplacement(field: WarField, line_centre: Vector2) -> Vector2:
	var road := field.road()
	var total := _length_of(road)
	var near_s := 0.0
	var best := INF
	var s := 0.0
	while s <= total:
		var d := _point_on(road, s).distance_to(line_centre)
		if d < best:
			best = d
			near_s = s
		s += 0.25
	var water := field.stream()
	var ford := field.ford().grow(1.5)
	s = near_s
	var last := _point_on(road, 0.0)
	while s >= 0.0:
		var p := _point_on(road, s)
		last = p
		if p.distance_to(line_centre) >= CATAPULT_RANGE and not ford.has_point(p):
			var wet := false
			for w in water:
				if w.grow(1.0).has_point(p):
					wet = true
					break
			if not wet:
				return p
		s -= 0.25
	return last


## The catapult on `road` (ground points from camp), rolling to `at` (a point on it), in `field`, drawn under `parent`.
func setup(field: EnemyField, parent: Node, road: PackedVector2Array, at: Vector2, crowd_: Crowd = null) -> WarCatapult:
	crowd = crowd_
	_road = road
	_road_end_s = _project(road, at)
	ground_pos = road[0] if road.size() > 0 else Vector2.ZERO
	name = "WarCatapult"
	look = Look.TROOPER
	if field != null:
		field.add(self)
	if parent != null:
		parent.add_child(self)
	_sync_position()
	return self


func _ready() -> void:
	_sync_position()


# --- the road ---------------------------------------------------------------------------------------------------------------------

static func _length_of(road: PackedVector2Array) -> float:
	var n := 0.0
	for i in range(1, road.size()):
		n += road[i - 1].distance_to(road[i])
	return n


static func _point_on(road: PackedVector2Array, s: float) -> Vector2:
	var left := maxf(s, 0.0)
	for i in range(1, road.size()):
		var seg := road[i - 1].distance_to(road[i])
		if left <= seg or i == road.size() - 1:
			return road[i - 1].lerp(road[i], clampf(left / seg, 0.0, 1.0)) if seg > 0.0 else road[i]
		left -= seg
	return road[0] if road.size() > 0 else Vector2.ZERO


## The distance along `road` of the point nearest `p`.
static func _project(road: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	var at := 0.0
	var run := 0.0
	for i in range(1, road.size()):
		var a := road[i - 1]
		var b := road[i]
		var seg := a.distance_to(b)
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		var d := q.distance_to(p)
		if d < best:
			best = d
			at = run + a.distance_to(q)
		run += seg
	return at


# --- what the powers may do to it -------------------------------------------------------------------------------------------

func knock(_v: Vector2) -> void:
	pass


func pull_step(_center: Vector2, _strength: float, _swirl: float, _delta: float) -> void:
	pass


func fold(_to: Vector2) -> bool:
	return false


func wrap_to(_to: Vector2, _walk_on := true) -> bool:
	return false


## One blow of a power's (kind): counted unless it is melee (&"frenzy") or of the same cast as the last. True when it counted.
func take_blow(_kind: StringName = &"") -> bool:
	if state == State.DEAD or _blows >= CATAPULT_BLOWS or _clock - _last_blow < BLOW_GAP:
		return false
	var serial := int(cast_serial.call()) if cast_serial.is_valid() else 0
	if serial > 0 and serial == _last_cast:
		return false
	_last_cast = serial
	_last_blow = _clock
	_blows += 1
	_flash = 0.12
	blow_taken.emit(blows_left())
	if _blows >= CATAPULT_BLOWS:
		_wreck()
	return true


func _wreck() -> void:
	var cancelled := _aim
	_next_in = -1.0
	_aim = Vector2.INF
	super.die(&"fire")
	if cancelled != Vector2.INF:
		throw_cancelled.emit(cancelled)
	catapult_wrecked.emit()


func die(kind: StringName, _source := Vector2.INF) -> void:
	if kind == &"frenzy":
		return  # melee never hurts it
	take_blow(kind)


func blows_left() -> int:
	return CATAPULT_BLOWS - _blows


func wrecked() -> bool:
	return state == State.DEAD


## Where a power that can target it would land it (Blight, Ember): its place when it lives and `at` is within `reach`, else Vector2.INF.
func takes(at: Vector2, reach: float) -> Vector2:
	return ground_pos if state != State.DEAD and ground_pos.distance_to(at) <= reach else Vector2.INF


## "heavy" when `key` is Skylift aimed at the catapult itself (its crew may be lifted), else "".
func refusal_for(key: String, at: Vector2) -> String:
	if key == "skylift" and state != State.DEAD and ground_pos.distance_to(at) <= LIFT_REFUSAL_R:
		return "heavy"
	return ""


# --- crew and clock ----------------------------------------------------------------------------------------------------------

func _free(p: Person) -> bool:
	if crew_free.is_valid():
		return bool(crew_free.call(p))
	return crowd == null or not crowd.in_law(p, LawZone.NO_LEAVING)


## How many of its crew live, stand beside it and are free to work.
func crew_beside() -> int:
	var n := 0
	for p in crew:
		if is_instance_valid(p) and p.is_alive() and not p.inside and p.ground_pos.distance_to(ground_pos) <= CREW_NEAR and _free(p):
			n += 1
	return n


func crews_left() -> int:
	return CATAPULT_NEW_CREWS - _crews_sent if new_crew_provider.is_valid() else 0


## Seconds until a new crew arrives, or -1 when none is coming.
func new_crew_in() -> float:
	return _new_in


func is_emplaced() -> bool:
	return _emplaced


func road_progress() -> float:
	return _s


## Seconds until the next stone lands, or -1 when no countdown runs (rolling, wrecked, or stopped).
## Whether the stone to be aimed next is one of the wall's (the 1st, 3rd, ... of the rota): the director asks its `target_provider` question with this in hand. The count moves when a stone is
## aimed (never when the provider is only asked), so asking again and again in a frame or a wait answers the same.
func wall_turn() -> bool:
	return _aimed % maxi(wall_every, 1) == 0


func next_in() -> float:
	return _next_in


## The ground the stone in the air or under its shadow will land on, or INF.
func aim() -> Vector2:
	return _aim


## The battle is over (the director calls it): no more stones, no shadows left to land.
func stand_down() -> void:
	_over = true
	if _aim != Vector2.INF:
		var cancelled := _aim
		_aim = Vector2.INF
		throw_cancelled.emit(cancelled)
	_next_in = -1.0


func tag_words() -> String:
	if state == State.DEAD or _over:
		return ""
	if _new_in > 0.0:
		return "NEW CREW %d" % ceili(_new_in)
	if crew_beside() < CREW_MIN and crews_left() == 0:
		return "CATAPULT STANDS"
	if not _emplaced:
		return "CATAPULT - ROLLING"
	if _aim == Vector2.INF and _next_in <= STONE_WARN + 0.01:
		return "CATAPULT - HOLDS"
	return "CATAPULT - NEXT %d" % ceili(maxf(_next_in, 0.0))


func tick(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	_throw_show = maxf(_throw_show - delta, 0.0)
	if state == State.DEAD:
		_tick_death(delta)
		_sync_position()
		return
	_clock += delta
	if _frozen > 0.0:
		_frozen = maxf(_frozen - delta, 0.0)
		if _frozen <= 0.0 and _on_thaw.is_valid():
			var cb := _on_thaw
			_on_thaw = Callable()
			cb.call(self)
		_sync_position()
		return
	step(delta)
	_sync_position()


## One step of its work: crew, roll, throw. Public so a test (and the director) can drive it without the engine's frames.
func step(delta: float) -> void:
	if state == State.DEAD or _over:
		return
	var beside := crew_beside()
	if beside < CREW_MIN:
		_wait_for_crew(delta)
	else:
		_new_in = -1.0
	if not _emplaced:
		if beside >= CREW_MIN and not _held_still():
			if _obstacle_step(delta):
				return
			_anim += delta
			_s = minf(_s + _speed * delta, _road_end_s)
			ground_pos = _point_on(_road, _s)
			if _s >= _road_end_s - 0.01:
				_emplaced = true
				_next_in = CATAPULT_EVERY
				emplaced.emit()
		return
	_throw(delta, beside >= CREW_MIN and not _held_still())


## Held by an obstacle on its road: it strikes it every OBSTACLE_STRIKE (the first a full OBSTACLE_STRIKE after it was held) and does not roll. True while held.
func _obstacle_step(delta: float) -> bool:
	if not obstacle.is_valid() or not bool(obstacle.call()):
		_obstacle_held = false
		return false
	if not _obstacle_held:
		_obstacle_held = true
		_obstacle_in = OBSTACLE_STRIKE
	_obstacle_in -= delta
	if _obstacle_in <= 0.0:
		_obstacle_in = OBSTACLE_STRIKE
		obstacle_struck.emit()
	return true


func _throw(delta: float, working: bool) -> void:
	if _aim == Vector2.INF:
		# Loading: the countdown runs while the crew works; at the warning mark it needs a target.
		if not working:
			return
		if _next_in > STONE_WARN:
			_next_in = maxf(_next_in - delta, STONE_WARN)
		if _next_in > STONE_WARN + 0.001:
			return
		var at: Vector2 = target_provider.call(turned) if target_provider.is_valid() else Vector2.INF
		if at == Vector2.INF:
			return  # nothing in reach: it holds
		_aim = at
		_aimed += 1
		_flown = false
		_next_in = STONE_WARN
		throw_warned.emit(at, STONE_WARN)
		return
	_next_in -= delta
	if not _flown and _next_in <= STONE_FLIGHT:
		_flown = true
		_throw_show = 0.5
		_has_thrown = true
		stone_thrown.emit(ground_pos, _aim, STONE_FLIGHT)
	if _next_in <= 0.0:
		var at := _aim
		_aim = Vector2.INF
		_next_in = CATAPULT_EVERY
		if hurt_at.is_valid():
			hurt_at.call(at, STONE_R, STONE_HURT)
		stone_landed.emit(at)


func _wait_for_crew(delta: float) -> void:
	if crews_left() <= 0:
		_new_in = -1.0
		return
	if _new_in < 0.0:
		_new_in = NEW_CREW_SECONDS
	_new_in -= delta
	if _new_in <= 0.0:
		_new_in = -1.0
		_crews_sent += 1
		var fresh: Variant = new_crew_provider.call()
		if fresh is Array:
			for p in fresh:
				if p is Person:
					crew.append(p)


func _held_still() -> bool:
	return crowd != null and crowd.in_law(self, LawZone.NO_LEAVING)


# --- drawing ------------------------------------------------------------------------------------------------------------------

func _in_view() -> bool:
	return true


func _faces_left() -> bool:
	if _road.size() < 2:
		return false
	var d := _point_on(_road, minf(_s + 0.2, _road_end_s)) - _point_on(_road, maxf(_s - 0.2, 0.0))
	return d.x - d.y < 0.0


## Whether the arm is spent: it has thrown and the next stone is not yet loaded (loaded again at the throw's warning mark).
func _spent() -> bool:
	return _has_thrown and _aim == Vector2.INF and _next_in > STONE_WARN and state != State.DEAD


func _draw_sheet(sheet: Dictionary) -> void:
	var side := "sw" if _faces_left() else "se"
	var clip := "loaded"
	var frame := 0
	if state == State.DEAD:
		clip = "wrecked"
		frame = mini(int(_dead_time * WRECK_FPS_C), int(sheet.rows.wrecked.frames) - 1)
	elif _throw_show > 0.0:
		clip = "throw"
		var n := int(sheet.rows.throw.frames)
		frame = clampi(THROW_FIRST + int((1.0 - _throw_show / 0.5) * float(n - THROW_FIRST)), THROW_FIRST, n - 1)
	elif _spent():
		clip = "throw"
		frame = int(sheet.rows.throw.frames) - 1
	var cell := Vector2(sheet.cell[0], sheet.cell[1])
	var row := int(sheet.rows[clip][side])
	var o: Array = sheet.origin
	var foot := Vector2(sheet.foot[0], sheet.foot[1])
	var src := Rect2(Vector2(o[0], o[1]) + Vector2(frame, row) * cell, cell)
	var dst := Rect2(-foot, cell)
	var atlas := PeopleArt.war_atlas()
	_draw_shadow(Rect2(-12, -2, 24, 4), COL_SHADOW)
	draw_texture_rect_region(atlas, dst, src)
	var over := Color(1, 1, 1, 0)
	if _flash > 0.0:
		over = Color.WHITE
	elif is_frozen():
		over = Color(COL_ICE, 0.6 * clampf(_frozen, 0.0, 1.0))
	if over.a > 0.01:
		var so: Array = sheet.sil
		draw_texture_rect_region(atlas, dst, Rect2(Vector2(so[0], so[1]) + Vector2(frame, row) * cell, cell), over)
	if is_frozen() and state != State.DEAD:
		_draw_ice_shell()


func _art_signature() -> int:
	if state == State.DEAD:
		return int(_dead_time * 1000.0) + 1
	return int(_s * 6.0) * 31 + int(_throw_show * 24.0) * 7 + (3 if _spent() else 0) + int(_flash * 40.0) + _blows * 100003 + int(state) + (1000000007 if _faces_left() else 0)


func _draw_all() -> void:
	draw_set_transform(_draw_origin)
	if SpriteArt.on() and PeopleArt.war_atlas() != null and not PeopleArt.catapult_sheet().is_empty():
		_draw_sheet(PeopleArt.catapult_sheet())
		return
	if state == State.DEAD:
		_draw_shadow(Rect2(-9, -1, 18, 3), COL_SHADOW)
		_px(-8, -4, 16, 3, COL_CHAR)
		_px(-4, -7, 8, 3, COL_DARK)
		return
	_draw_shadow(Rect2(-10, -1, 20, 3), COL_SHADOW)
	_px(-9, -5, 18, 3, WOOD_DARK)  # the base frame
	_px(-8, -3, 3, 3, COL_DARK)  # wheels
	_px(5, -3, 3, 3, COL_DARK)
	_px(-3, -11, 2, 6, WOOD)  # the upright
	_px(2, -11, 2, 6, WOOD)
	var arm := 0 if _throw_show <= 0.0 else 5  # the arm flung up
	_px(-7, -9 - arm, 14, 2, WOOD)  # the throwing arm
	_px(-9, -10 - arm, 4, 3, IRON)  # the counterweight
	if _throw_show <= 0.0 and _emplaced:
		_px(5, -11, 3, 3, STONE_COL)  # the stone in the sling
	if is_frozen():
		_draw_ice_shell()
