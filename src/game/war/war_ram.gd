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
## Crusade War 4 (B2): Callable() -> bool, true while a pit, a crack or the fire ahead holds the engine at the lip: it waits and never strikes anything (the director fills it).
var hazard_hold := Callable()
## Crusade War 4 (Z3): the lane it rolls in, so no two engines stand in one another: how far beside its road (ground y, 0: on it) it is to roll and does. The director gives each engine its own (take_lane),
## and steers it onto a bridge's deck. `give_way`: it stands until the engine ahead of it is off the deck.
var lane := 0.0
var aside := 0.0
var give_way := false
## `steered`: its lane is a bridge's deck, however near its road's end. `side_shut`: the edge of a hole lies close beside it, on the side it is to bear to (the director looks).
var steered := false
var side_shut := false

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
## Crusade War 4 (C2), drawing only: the screen px rolled (the wheels turn with it) and the clock of the last blow on the gate or on what holds the road.
var _rolled := 0.0
var _last_strike := -100.0
## Crusade War 4 (Z3): the ground went from under it (sink()): it is drawn going down, not burnt out where it stood.
var _sunk := false
var _moved_at := -100.0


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
	_take_body()


# --- the picture (WarEngineBody) ---------------------------------------------------------------------------------------------------

## Draws the engine in slices, with its helpers and its wreck; null while the old engines are shown (WarEngineArt).
var body: WarEngineBody
## Callable(ground point) -> bool: whether the ground there has fallen away (a wreck that lies there goes down).
var over_hole := Callable()


func _take_body() -> void:
	if body != null or not WarEngineArt.has(_parts_name()):
		return
	y_sort_enabled = true
	body = WarEngineBody.new().setup(self, _parts_name())
	add_child(body)
	body.follow()


## What the body shows now: its side, the wheels' step, the place of the part that moves, a jolt, a lean, and the colour laid over it (white when struck, ice).
func engine_look() -> Dictionary:
	var left := _faces_left()
	var jolt := roundf(WarRig.ram_jolt(since_blow()))
	return {"side": "sw" if left else "se", "wheel": WarEngineArt.wheel(_parts_name(), _rolled), "part": _part_now(), "shift": Vector2(jolt if left else -jolt, 0.0), "sway": sway_now(), "over": over_now(self)}


func _part_now() -> int:
	return WarEngineArt.swing(WarRig.ram_log(blow_in(), since_blow()))


func sway_now() -> float:
	return 0.0


## The colour over an engine that was struck this moment or is frozen.
static func over_now(e: DummyEnemy) -> Color:
	if e._flash > 0.0:
		return Color.WHITE
	return Color(COL_ICE, 0.6 * clampf(e._frozen, 0.0, 1.0)) if e.is_frozen() else Color(1, 1, 1, 0)


## How much of its crew is at work, 0 to 1 (none: it stands).
func engine_hands() -> float:
	var n := crew_beside()
	return float(n) / float(CrusadeMuster.CREW) if n >= CREW_MIN and state != State.DEAD else 0.0


func engine_rolls() -> bool:
	return _clock - _moved_at < 0.25


## Where its map tag hangs: over the roof.
func tag_head() -> float:
	return WarEngineArt.height(_parts_name()) if body != null else super()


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
		_break_down()
	return true


## A power's kill lands here (EnemyField.kill()): it is a blow, and the ram stays up until the last one.
func die(kind: StringName, _source := Vector2.INF) -> void:
	if kind == &"frenzy":
		return  # melee never hurts it
	take_blow(kind)


## The wreck itself (DummyEnemy's death, burnt out where it stands): a subclass with its own blow count (WarTower) calls it on its last blow.
func _wreck() -> void:
	super.die(&"fire")
	if body != null and not _sunk:  # (what goes down with its ground leaves no wreck)
		body.over_hole = over_hole
		body.lights = lights
		body.wreck()


## Its end, told: no blow is left in it (WarTower tells its own).
func _break_down() -> void:
	_blows = RAM_BLOWS
	_wreck()
	ram_wrecked.emit()


## Crusade War 4 (Z3): the ground under it is gone (a pit or a crack opened there, or the bridge that carried it broke). It goes down toward `hole` by its own wreck, whatever blows it had left;
## a wreck that still burns over the hole goes down too, told no second time.
func sink(hole: Vector2) -> void:
	if _sunk:
		return
	_sunk = true
	if state != State.DEAD:
		_break_down()
	super.die(&"pit", hole)
	_flash = 0.0
	if is_instance_valid(body):
		body.sink(hole)


## Sets the drawing of `e`, an engine that goes down with its ground, as deep as it has fallen (the way DummyEnemy._draw_fallen draws a figure): in toward the hole, tilting, smaller and smaller.
## False once nothing of it is left to draw.
static func set_falling(e: DummyEnemy) -> bool:
	var k := fallen_part(e)
	if k >= 1.0:
		return false
	var at := e._fly * minf(k * k * 1.3, 1.0) + Vector2(0.0, 10.0 * k * k)
	e.draw_set_transform(e._draw_origin + at.round(), e._spin * 0.3 * k * k, Vector2.ONE * (1.0 - 0.95 * pow(k, 2.2)))
	return true


## How far `e` has fallen, 0 at the edge to 1 out of sight.
static func fallen_part(e: DummyEnemy) -> float:
	return clampf(e._dead_time / 1.4, 0.0, 1.0)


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
	rope.step(delta)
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
	if not at_gate() and _road_shut(delta):
		return
	if _obstacle_step(delta):
		return
	if not at_gate():
		_anim += delta
		_go_on(delta)
		if at_gate():
			_strike_in = RAM_STRIKE
		return
	_strike_in -= delta
	if _strike_in <= 0.0:
		_strike_in = RAM_STRIKE
		_gate -= 1
		_struck_show = 0.35
		_last_strike = _clock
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
		_last_strike = _clock
		obstacle_struck.emit()
	return true


## Its lane from here on, and it stands there at once (it has not set out yet).
func take_lane(y: float) -> void:
	lane = y
	ground_pos.y += y - aside
	aside = y
	_sync_position()


## A step along its road, bearing over to its lane; it ends its road on the road itself: when a bridge led it further aside than the rest of its road brings it back, it bears over before it rolls on.
func _go_on(delta: float) -> void:
	var by := _speed * delta
	var left := _road_len - _s
	if absf(aside) > WarRig.LANE_RATE * left + by and (not steered or left <= by):
		if not side_shut:
			aside = WarRig.bear(aside, 0.0, by)
		elif left > by:
			_s += by
		_roll_to(_point(_s) + Vector2(0.0, aside))
		return
	_s = minf(_s + by, _road_len)
	aside = WarRig.bear(aside, lane, by, INF if steered else _road_len - _s)
	_roll_to(_point(_s) + Vector2(0.0, aside))


## Whether it may not roll on: it gives way, or a hazard lies ahead (it waits at the lip, bearing over to the deck when a bridge stands off its lane; where the hole's edge is in the way of that it rolls
## back along its road until it can pass).
func _road_shut(delta: float) -> bool:
	if give_way:
		return true
	if not hazard_hold.is_valid() or not bool(hazard_hold.call()):
		return false
	if aside != lane:
		if not side_shut:
			aside = WarRig.bear(aside, lane, _speed * delta)
		elif steered:
			_s = maxf(_s - _speed * delta, 0.0)
		_roll_to(_point(_s) + Vector2(0.0, aside))
	return true


## Moves the ram to ground point `to` and counts the screen distance rolled (the wheels turn with it, never on their own clock).
func _roll_to(to: Vector2) -> void:
	_rolled += Iso.ground_to_screen(ground_pos).distance_to(Iso.ground_to_screen(to))
	_moved_at = _clock
	ground_pos = to


## The rope the swing haulers hold (CW4 C3 art round 1): drawn from their hands to the log's rear end while they haul.
var rope := WarRope.new()


## Where the crew stand, as a ground offset from the ram, for the `k`th of `n`: the authored push points while it rolls, the two ropemen's haul points while a blow is coming; the
## CW1 ring of WarRig.crew_offset where there are no parts.
func crew_stand(k: int, n: int) -> Vector2:
	var hauls := crew_hauls(k, n)
	var px := WarParts.crew_px(_parts_name(), "sw" if _faces_left() else "se", &"haul" if hauls else &"push", k)
	return Iso.screen_to_ground(px) if px != Vector2.INF else WarRig.crew_offset(StringName(_parts_name()), k, n, heading())


## Where he is drawn, as the same offset: at the larger engine's wheels and ropes (CrusadeDirector._crew_drawn). The rules keep him at crew_stand().
func crew_seen(k: int, n: int) -> Vector2:
	var px := WarEngineArt.crew_px(_parts_name(), "sw" if _faces_left() else "se", &"haul" if crew_hauls(k, n) else &"push", k) if body != null else Vector2.INF
	return Iso.screen_to_ground(px) if px != Vector2.INF else crew_stand(k, n)


## Whether the `k`th of `n` is a ropeman now: the last two of the crew, from the moment a blow is coming (the ram is at its gate).
func crew_hauls(k: int, n: int) -> bool:
	var haulers := mini(2, n - 2) if n > 2 else 0
	return hauls_rope() and k >= n - haulers and blow_in() < INF


## Whether this engine has a swing rope to haul (the ram's; the siege tower strikes nothing).
func hauls_rope() -> bool:
	return true


## The screen offset (from the ram's draw origin) of the rope's tied end: the log's rear end, taken from the same pose the log is drawn with (INF without parts).
func rope_anchor() -> Vector2:
	if body != null:
		var back := 1.9 * sin(deg_to_rad(WarRig.ram_log(blow_in(), since_blow())))  # (metres; the log hangs on ropes that long)
		return WarEngineArt.point("ram", "sw" if _faces_left() else "se", "rope") + Vector2(-7.0 if _faces_left() else 7.0, 3.5) * back
	var e := WarParts.engine(_parts_name(), "sw" if _faces_left() else "se")
	if e.is_empty() or not e.parts.has("log"):
		return Vector2.INF
	return WarParts.part_point(e, _parts_pose(e), "log")


## Screen px rolled so far.
func rolled_px() -> float:
	return _rolled


## Seconds until its next blow on the gate or on what holds the road (INF when it is not at either, or has none to come).
func blow_in() -> float:
	if state == State.DEAD or _broken or not (at_gate() or _obstacle_held):
		return INF
	return maxf(_strike_in, 0.0)


## Seconds since its last blow (INF when it has struck none).
func since_blow() -> float:
	return _clock - _last_strike if _last_strike > -50.0 else INF


## The ground direction it rolls now (a unit vector; the road's leg under it).
func heading() -> Vector2:
	var d := _point(minf(_s + 0.2, _road_len)) - _point(maxf(_s - 0.2, 0.0))
	return d.normalized() if d.length_squared() > 0.000001 else Vector2.RIGHT


## The wheel frame its parts show now (WarRig.wheel_frame over the distance rolled, with the wheel's own radius and frame count), or -1 when it draws today's sheet.
func wheel_frame_now() -> int:
	var e := WarParts.engine(_parts_name(), "sw" if _faces_left() else "se")
	if e.is_empty():
		return -1
	var spec := WarParts.wheel_spec(e)
	return WarRig.wheel_frame(_rolled, float(spec[0]), int(spec[1]))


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
	return rope.signature() * 1000003 + int(_s * 6.0) * 31 + int(_struck_show * 24.0) * 7 + int(_flash * 40.0) + _blows * 100003 + int(state) + (SIDE_LEFT_SIG if _faces_left() else 0) + _parts_signature()


## The PixelLab ram (the war atlas's object sheet, PeopleArt.ram_sheet()): its roll is a short wheel cycle (turning while it moves), a gate blow plays "hit" (the
## log driven back and forth) across _struck_show, and its wreck plays "wrecked" as it burns out and fades. Drawn south-east (the road
## runs east, which is south-east on the screen) or, when the road bends back, the south-west sheet.
const SIDE_LEFT_SIG := 1000000007
const HIT_SHOW := 0.35
const WRECK_FPS := 8.0
const ROLL_FPS := 5.0  # the roll cycle (8 frames) turns while the ram moves (_anim only advances while it rolls)
const SHEET_CELL := Vector2(48, 48)


## Whether it is drawn facing left (its sw art): the crew face the same way.
func drawn_left() -> bool:
	return _faces_left()


## Whether the ram heads left on the screen, judged on the road leg under it (the road runs east: right).
func _faces_left() -> bool:
	if _road.size() < 2:
		return false
	var a := _point(maxf(_s - 0.2, 0.0))
	var b := _point(minf(_s + 0.2, _road_len))
	var d := b - a
	return d.x - d.y < 0.0


## Where in the war atlas today's sheet draws the ram now (the fallback when parts.json has no ram): the roll cycle, the hit clip across a blow, the wreck.
func sheet_src(sheet: Dictionary) -> Rect2:
	var side := "sw" if _faces_left() else "se"
	var clip := "roll"
	var frame := int(_anim * ROLL_FPS) % int(sheet.rows.roll.frames)
	if state == State.DEAD and not _sunk:
		clip = "wrecked"
		frame = mini(int(_dead_time * WRECK_FPS), int(sheet.rows.wrecked.frames) - 1)
	elif _struck_show > 0.0:
		clip = "hit"
		var n := int(sheet.rows.hit.frames)
		frame = clampi(int((1.0 - _struck_show / HIT_SHOW) * float(n)), 0, n - 1)
	var row := int(sheet.rows[clip][side])
	var o: Array = sheet.origin
	return Rect2(Vector2(o[0], o[1]) + Vector2(frame, row) * SHEET_CELL, SHEET_CELL)


## What it draws now: &"parts" (from parts.json), &"sheet" (today's sheet), &"box" (the greybox, no atlas).
func art_mode() -> StringName:
	if SpriteArt.on() and PeopleArt.war_atlas() != null and not PeopleArt.ram_sheet().is_empty():
		if state != State.DEAD and not WarParts.engine(_parts_name(), "sw" if _faces_left() else "se").is_empty():
			return &"parts"
		return &"sheet"
	return &"box"


func _draw_sprite(sheet: Dictionary) -> void:
	var o: Array = sheet.origin
	var so: Array = sheet.sil
	var foot := Vector2(sheet.foot[0], sheet.foot[1])
	var src := sheet_src(sheet)
	var dst := Rect2(-foot, SHEET_CELL)
	var atlas := PeopleArt.war_atlas()
	if not _sunk:
		_draw_shadow(Rect2(-12, -2, 24, 4), COL_SHADOW)
	draw_texture_rect_region(atlas, dst, src, Color.WHITE, false, false)
	var over := Color(COL_CHAR, 0.8 * fallen_part(self)) if _sunk else Color(1, 1, 1, 0)
	if _flash > 0.0:
		over = Color.WHITE
	elif is_frozen():
		over = Color(COL_ICE, 0.6 * clampf(_frozen, 0.0, 1.0))  # (a wreck is drawn burnt already: no char overlay)
	if over.a > 0.01:
		draw_texture_rect_region(atlas, dst, Rect2(src.position - Vector2(o[0], o[1]) + Vector2(so[0], so[1]), SHEET_CELL), over, false, false)
	if is_frozen() and state != State.DEAD:
		_draw_ice_shell()


## The parts' name in parts.json, and what its pose adds to the art signature (a pose that moves a pixel must redraw; the sheet's own signature is unchanged when no parts are in use).
func _parts_name() -> String:
	return "ram"


func _parts_signature() -> int:
	if state == State.DEAD or WarParts.engine(_parts_name(), "se").is_empty():
		return 0
	return 7 + wheel_frame_now() * 13 + int(WarRig.ram_log(blow_in(), since_blow()) * 4.0) * 101 + int(WarRig.ram_jolt(since_blow()) * 4.0) * 1009


## The pose of the parts now: the log by WarRig.ram_log timed to the next blow, the carriage shoved back by the blow, the wheel by the distance rolled.
func _parts_pose(e: Dictionary) -> Dictionary:
	var dir := -1.0 if _faces_left() else 1.0
	var swing := WarRig.ram_log(blow_in(), since_blow())
	var jolt := roundf(WarRig.ram_jolt(since_blow()))
	return {
		"shift": Vector2(-jolt * dir, 0.0),
		"wheel": wheel_frame_now(),
		"parts": {"log": [swing * dir, Vector2(swing * 0.1 * dir, 0.0)]},
	}


## The ram's parts drawn: the body, the log on its pivot, the wheel; the white silhouette over them for a hit's flash and the ice.
func _draw_parts(e: Dictionary) -> void:
	_draw_shadow(Rect2(-12, -2, 24, 4), COL_SHADOW)
	var pose := _parts_pose(e)
	WarParts.draw(self, _draw_origin, e, pose)
	if not rope.ends().is_empty() and rope_anchor() != Vector2.INF:
		draw_set_transform(_draw_origin)
		rope.draw(self, rope_anchor())
	var over := Color(1, 1, 1, 0)
	if _flash > 0.0:
		over = Color.WHITE
	elif is_frozen():
		over = Color(COL_ICE, 0.6 * clampf(_frozen, 0.0, 1.0))
	if over.a > 0.01:
		WarParts.draw(self, _draw_origin, e, pose, over)
	if is_frozen() and state != State.DEAD:
		_draw_ice_shell()


## The art: the sheet's ram, else a box on wheels with a cloth roof and a ram's log slung under it, facing the gate (the road runs east):
## drawn with _px, no texture.
func _draw_all() -> void:
	if body != null:
		return
	draw_set_transform(_draw_origin)
	if _sunk and not set_falling(self):
		return
	var mode := art_mode()
	if mode == &"parts":
		_draw_parts(WarParts.engine(_parts_name(), "sw" if _faces_left() else "se"))
		return
	if mode == &"sheet":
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
