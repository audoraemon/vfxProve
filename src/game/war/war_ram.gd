class_name WarRam
extends DummyEnemy
## Halcyon's battering ram (Crusade War spec 6.4, CW15, CW16, CW21): a DummyEnemy in the crowd's EnemyField, so the powers find it, that
## takes blows and not health. It rolls the road (a polyline) at the pace that brings it to our gate in ARRIVE_SECONDS, but only while
## at least CREW_MIN of its crew stand beside it; with fewer, a new crew of 4 comes after NEW_CREW_SECONDS (a Callable the director gives
## it), at most NEW_CREWS times, then it stands for the rest of the battle. It strikes the gate every RAM_STRIKE seconds (also only
## with its crew), GATE_BLOWS strikes break it.
## Power blows: any die() (a kill, a burn, a rot taken through the director's Ember and Blight hooks: take_blow()) counts one blow, kinds
## of the same cast within BLOW_GAP count once; RAM_BLOWS wreck it (it burns out where it stands). Melee never hurts it (the figures only
## pick Persons) and nothing lifts, shoves or folds it. Held still inside a Leaving Is Prohibited circle.

signal blow_taken(left: int)
signal ram_wrecked
signal gate_struck(left: int)
signal gate_broken
## Crusade War 2 (CW2-10): the engine struck whatever holds it on the road (a barricade), once per RAM_STRIKE.
signal obstacle_struck

const RAM_BLOWS := 3
const GATE_BLOWS := 8
const RAM_STRIKE := 4.0
const NEW_CREW_SECONDS := 20.0
const NEW_CREWS := 2
const CREW_MIN := 2
## A crew member counts as beside the ram within this.
const CREW_NEAR := 2.5
## Unhindered, the ram stands at the gate this long after it sets out (the gate then falls GATE_BLOWS x RAM_STRIKE later).
const ARRIVE_SECONDS := 200.0
## Two blows of one cast (an area power kills at once) count once.
const BLOW_GAP := 0.4
## Skylift cannot take it up (CW21): a cast aimed within this of it is refused.
const LIFT_REFUSAL_R := 3.0
const LIFT_WORDS := "TOO HEAVY TO LIFT"

const WOOD := Color("5a3f28")
const WOOD_DARK := Color("3a2818")
const IRON := Color("8c929c")
const CLOTH := Color("e8d8a0")
const CLOTH_EDGE := Color("c8a838")

## The crew (Persons the director gives it: WarSquad members), and the Callable() -> Array[Person] that brings a fresh crew, or empty for none.
var crew: Array[Person] = []
var new_crew_provider := Callable()
var crowd: Crowd
## A Callable() -> int, the number of the power cast now (the director counts Rules.cast_made): one cast is one blow however many times its fire, rot or
## lightning lands (Crusade War Task 8). Empty: only BLOW_GAP separates blows.
var cast_serial := Callable()
## Crusade War 2 (CW2-10): Callable() -> bool, true while something on the road holds the ram (a barricade): it stops and strikes it at RAM_STRIKE
## (obstacle_struck) instead of rolling. Empty (the default): the road is clear and nothing here changes.
var obstacle := Callable()

var _road := PackedVector2Array()
var _road_len := 0.0
var _speed := 0.0
var _s := 0.0
var _blows := 0
var _gate := GATE_BLOWS
var _strike_in := RAM_STRIKE
var _new_in := -1.0
var _crews_sent := 0
var _clock := 0.0
var _last_blow := -100.0
var _last_cast := -1
var _struck_show := 0.0
var _broken := false
var _obstacle_held := false


## The ram on `road` (ground points, the first where it starts, the last at our gate), in `field`, drawn under `parent`.
func setup(field: EnemyField, parent: Node, road: PackedVector2Array, crowd_: Crowd = null) -> WarRam:
	crowd = crowd_
	_road = road
	for i in range(1, road.size()):
		_road_len += road[i - 1].distance_to(road[i])
	_speed = _road_len / ARRIVE_SECONDS
	ground_pos = road[0] if road.size() > 0 else Vector2.ZERO
	name = "WarRam"
	look = Look.TROOPER
	if field != null:
		field.add(self)
	if parent != null:
		parent.add_child(self)
	_sync_position()
	return self


func _ready() -> void:
	_sync_position()


## The ram is never nudged: a power that shoves, drags, folds or lifts it finds it too heavy.
func knock(_v: Vector2) -> void:
	pass


func pull_step(_center: Vector2, _strength: float, _swirl: float, _delta: float) -> void:
	pass


func fold(_to: Vector2) -> bool:
	return false


func wrap_to(_to: Vector2, _walk_on := true) -> bool:
	return false


## Our gate opens when it breaks: `rect` (the field's gate, ground units) is cleared in `grid` the moment gate_broken fires, so the
## crusade can walk through. Field-agnostic: the caller passes the real gate rect (the wall stays solid around it).
func breach_with(grid: WalkGrid, rect: Rect2) -> void:
	if grid == null:
		return
	gate_broken.connect(func() -> void: grid.stamp(rect, false), CONNECT_ONE_SHOT)


## One blow of a power's (kind): counted unless it is melee (&"frenzy") or of the same cast as the last. True when it counted.
func take_blow(_kind: StringName = &"") -> bool:
	if state == State.DEAD or _blows >= RAM_BLOWS or _clock - _last_blow < BLOW_GAP:
		return false
	var serial := int(cast_serial.call()) if cast_serial.is_valid() else 0
	if serial > 0 and serial == _last_cast:
		return false  # the same cast's later hits
	_last_cast = serial
	_last_blow = _clock
	_blows += 1
	_flash = 0.12
	blow_taken.emit(blows_left())
	if _blows >= RAM_BLOWS:
		super.die(&"fire")
		ram_wrecked.emit()
	return true


## A power's kill lands here (EnemyField.kill()): it is a blow, and the ram stays up until the last one.
func die(kind: StringName, _source := Vector2.INF) -> void:
	if kind == &"frenzy":
		return  # melee never hurts it
	take_blow(kind)


## The wreck itself (DummyEnemy's death, burnt out where it stands): a subclass with its own blow count (WarTower) calls it on its last blow.
func _wreck() -> void:
	super.die(&"fire")


func blows_left() -> int:
	return RAM_BLOWS - _blows


func wrecked() -> bool:
	return state == State.DEAD


func gate_left() -> int:
	return _gate


func gate_is_broken() -> bool:
	return _broken


func at_gate() -> bool:
	return _road_len > 0.0 and _s >= _road_len - 0.01


## Whether the ram has reached its road's end (the gate).
func road_length() -> float:
	return _road_len


func road_progress() -> float:
	return _s


## Where a power that can target the ram would land it (Blight, Ember): its place when it lives and `at` is within `reach`, else Vector2.INF.
func takes(at: Vector2, reach: float) -> Vector2:
	return ground_pos if state != State.DEAD and ground_pos.distance_to(at) <= reach else Vector2.INF


## "heavy" when `key` is Skylift aimed at the ram, else "": the director's cast_refusal() asks it.
func refusal_for(key: String, at: Vector2) -> String:
	if key == "skylift" and state != State.DEAD and ground_pos.distance_to(at) <= LIFT_REFUSAL_R:
		return "heavy"
	return ""


## How many of its crew live and stand beside it.
func crew_beside() -> int:
	var n := 0
	for p in crew:
		if is_instance_valid(p) and p.is_alive() and not p.inside and p.ground_pos.distance_to(ground_pos) <= CREW_NEAR:
			n += 1
	return n


## Seconds until a new crew arrives, or -1 when none is coming (no countdown runs: crew enough, or none left to send).
func new_crew_in() -> float:
	return _new_in


## Whether more crews may still come.
func crews_left() -> int:
	return NEW_CREWS - _crews_sent if new_crew_provider.is_valid() else 0


## The words on the ram's map tag now: "RAM - GATE n" while it is rolling or at the gate, "NEW CREW n" while one comes, "RAM STANDS" with none to come.
func tag_words() -> String:
	if state == State.DEAD:
		return ""
	if _new_in > 0.0:
		return "NEW CREW %d" % ceili(_new_in)
	if crew_beside() < CREW_MIN and crews_left() == 0:
		return "RAM STANDS"
	return "RAM - GATE %d" % _gate


func tick(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	_struck_show = maxf(_struck_show - delta, 0.0)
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


## One step of the ram's work: crew, roll, strike. Public so a test (and the director) can drive it without the engine's frames.
func step(delta: float) -> void:
	if state == State.DEAD or _broken:
		return
	var beside := crew_beside()
	if beside < CREW_MIN:
		_wait_for_crew(delta)
	else:
		_new_in = -1.0
	if beside < CREW_MIN or _held_still():
		return
	if _obstacle_step(delta):
		return
	if not at_gate():
		_anim += delta
		_s = minf(_s + _speed * delta, _road_len)
		ground_pos = _point(_s)
		if at_gate():
			_strike_in = RAM_STRIKE
		return
	_strike_in -= delta
	if _strike_in <= 0.0:
		_strike_in = RAM_STRIKE
		_gate -= 1
		_struck_show = 0.35
		gate_struck.emit(_gate)
		if _gate <= 0:
			_broken = true
			gate_broken.emit()


## Crusade War 2: held by an obstacle on the road, the engine strikes it every RAM_STRIKE (the first a full RAM_STRIKE after it was held) and does not roll.
## True while held. With no obstacle Callable this is a no-op that never reads a thing.
func _obstacle_step(delta: float) -> bool:
	if not obstacle.is_valid() or at_gate() or not bool(obstacle.call()):
		_obstacle_held = false
		return false
	if not _obstacle_held:
		_obstacle_held = true
		_strike_in = RAM_STRIKE
	_strike_in -= delta
	if _strike_in <= 0.0:
		_strike_in = RAM_STRIKE
		_struck_show = 0.35
		obstacle_struck.emit()
	return true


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


## Held still inside a Leaving Is Prohibited circle.
func _held_still() -> bool:
	return crowd != null and crowd.in_law(self, LawZone.NO_LEAVING)


## The ground point `s` along the road.
func _point(s: float) -> Vector2:
	var left := s
	for i in range(1, _road.size()):
		var seg := _road[i - 1].distance_to(_road[i])
		if left <= seg or i == _road.size() - 1:
			return _road[i - 1].lerp(_road[i], clampf(left / seg, 0.0, 1.0)) if seg > 0.0 else _road[i]
		left -= seg
	return _road[0] if _road.size() > 0 else ground_pos


func _in_view() -> bool:
	return true


func _art_signature() -> int:
	if state == State.DEAD:
		return int(_dead_time * 1000.0) + 1
	return int(_s * 6.0) * 31 + int(_struck_show * 24.0) * 7 + int(_flash * 40.0) + _blows * 100003 + int(state) + (SIDE_LEFT_SIG if _faces_left() else 0)


## The PixelLab ram (the war atlas's object sheet, PeopleArt.ram_sheet()): its roll is a short wheel cycle (turning while it moves), a gate blow plays "hit" (the
## log driven back and forth) across _struck_show, and its wreck plays "wrecked" as it burns out and fades. Drawn south-east (the road
## runs east, which is south-east on the screen) or, when the road bends back, the south-west sheet.
const SIDE_LEFT_SIG := 1000000007
const HIT_SHOW := 0.35
const WRECK_FPS := 8.0
const ROLL_FPS := 5.0  # the roll cycle (8 frames) turns while the ram moves (_anim only advances while it rolls)
const SHEET_CELL := Vector2(48, 48)


## Whether the ram heads left on the screen, judged on the road leg under it (the road runs east: right).
func _faces_left() -> bool:
	if _road.size() < 2:
		return false
	var a := _point(maxf(_s - 0.2, 0.0))
	var b := _point(minf(_s + 0.2, _road_len))
	var d := b - a
	return d.x - d.y < 0.0


func _draw_sprite(sheet: Dictionary) -> void:
	var side := "sw" if _faces_left() else "se"
	var clip := "roll"
	var frame := int(_anim * ROLL_FPS) % int(sheet.rows.roll.frames)
	if state == State.DEAD:
		clip = "wrecked"
		frame = mini(int(_dead_time * WRECK_FPS), int(sheet.rows.wrecked.frames) - 1)
	elif _struck_show > 0.0:
		clip = "hit"
		var n := int(sheet.rows.hit.frames)
		frame = clampi(int((1.0 - _struck_show / HIT_SHOW) * float(n)), 0, n - 1)
	var row := int(sheet.rows[clip][side])
	var o: Array = sheet.origin
	var so: Array = sheet.sil
	var foot := Vector2(sheet.foot[0], sheet.foot[1])
	var src := Rect2(Vector2(o[0], o[1]) + Vector2(frame, row) * SHEET_CELL, SHEET_CELL)
	var dst := Rect2(-foot, SHEET_CELL)
	var atlas := PeopleArt.war_atlas()
	_draw_shadow(Rect2(-12, -2, 24, 4), COL_SHADOW)
	draw_texture_rect_region(atlas, dst, src)
	var over := Color(1, 1, 1, 0)
	if _flash > 0.0:
		over = Color.WHITE
	elif is_frozen():
		over = Color(COL_ICE, 0.6 * clampf(_frozen, 0.0, 1.0))  # (a wreck is drawn burnt already: no char overlay)
	if over.a > 0.01:
		draw_texture_rect_region(atlas, dst, Rect2(Vector2(so[0], so[1]) + Vector2(frame, row) * SHEET_CELL, SHEET_CELL), over)
	if is_frozen() and state != State.DEAD:
		_draw_ice_shell()


## The art: the sheet's ram, else a box on wheels with a cloth roof and a ram's log slung under it, facing the gate (the road runs east):
## drawn with _px, no texture.
func _draw_all() -> void:
	draw_set_transform(_draw_origin)
	if SpriteArt.on() and PeopleArt.war_atlas() != null and not PeopleArt.ram_sheet().is_empty():
		_draw_sprite(PeopleArt.ram_sheet())
		return
	if state == State.DEAD:
		_draw_shadow(Rect2(-9, -1, 18, 3), COL_SHADOW)
		_px(-8, -5, 16, 4, COL_CHAR)
		_px(-6, -7, 12, 2, COL_DARK)
		_px(-9, -2, 4, 2, COL_DARK)
		_px(5, -2, 4, 2, COL_DARK)
		return
	_draw_shadow(Rect2(-10, -1, 20, 3), COL_SHADOW)
	var kick := 3 if _struck_show > 0.0 else 0
	_px(-8 + kick, -4, 18, 2, WOOD_DARK)  # the log
	_px(10 + kick, -5, 3, 4, IRON)  # its iron head
	_px(-8, -9, 15, 6, WOOD)  # the body
	_px(-8, -9, 15, 1, WOOD_DARK)
	_px(-9, -13, 17, 4, CLOTH)  # the roof cloth
	_px(-9, -13, 17, 1, CLOTH_EDGE)
	_px(-1, -14, 1, 4, CLOTH_EDGE)  # the sun-cross: two strokes of gold
	_px(-3, -12, 5, 1, CLOTH_EDGE)
	var spoke := int(_s * 3.0) % 2
	_px(-8, -3, 3, 3, COL_DARK)
	_px(4, -3, 3, 3, COL_DARK)
	_px(-7, -2 + spoke, 1, 1, IRON)
	_px(5, -2 + spoke, 1, 1, IRON)
	if is_frozen():
		_draw_ice_shell()
