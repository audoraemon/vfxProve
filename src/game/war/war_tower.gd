class_name WarTower
extends WarRam
## Halcyon's siege tower (Crusade War 2 spec 6.2, CW2-19): a WarRam that rolls the ram's road to its last bend and then its own leg to the dock on our wall (TOWER_DOCK),
## docks there TOWER_ARRIVE seconds into the night when it set out at TOWER_START (the director builds it with wave 2), and never strikes the gate itself: its work is the unbar.
## Rolling it is a ram's: only while CREW_MIN of its crew stand beside it, one fresh crew (TOWER_NEW_CREWS) after NEW_CREW_SECONDS, then it stands for good.
## Blows: TOWER_BLOWS power blows wreck it, one per cast, and a fire kind counts two (wood; a burning oil pot under it is fire); two burns of one cast count once, and a cast's fire
## and its lightning count the heavier of the two. Melee never hurts it (the figures only pick Persons) and nothing lifts, shoves or folds it.
## Docked (`docked`): LAND_SECONDS later its load (`load_provider`, 8 Persons the director carved from the footmen) stands on the wall walk (`landed(figures)`), a place only arrows
## and powers reach. UNBAR_SECONDS count down while at least UNBAR_MIN of the load stand unbroken (`unbar_counts`: a fled, discorded or dead figure does not count); at 0
## `unbarred(UNBAR_BLOWS)` fires once, and the director turns it into gate blows and takes the load down into the town. The crew is not needed once docked.
##
## The wall walk is solid ground in the WalkGrid (the wall is a blocker, and nothing here clears it): the load is set down on it and held (stationed), never sent anywhere. A figure
## is placed with wrap_to(slot, false) and then hold_ground() (mind HOLD, no goal, no path) with its pace held at nothing, so even a squad that still lists it and sends it to a
## slot cannot move it and no path is ever planned from it that it could walk.

signal docked
signal landed(figures: Array)
signal unbarred(blows: int)
signal tower_wrecked
## Crusade War 4 (C2): the ramp has fallen flat on the wall (once, RAMP_DROP after it docked).
signal ramp_down

const TOWER_BLOWS := 3
const TOWER_ARRIVE := 205.0
const TOWER_START := 84.0
const TOWER_NEW_CREWS := 1
## Where it stands against the wall, north of the gate, against the plain curtain between the wall towers at y -14 and -4.4 (CW2-T6p): the front of the wall (x 35), a little in front of it, its wheels on the grass.
const TOWER_DOCK := Vector2(34.5, -9.2)
const LAND_SECONDS := 6.0
const UNBAR_SECONDS := 20.0
const UNBAR_MIN := 3
const UNBAR_BLOWS := 4
## The load's size and its places on the wall walk: two ranks of four on the walk (ground x at the walk's front, WALK_H px above the ground), clear of the gate's opening (y -2..2). The figures step off the ramp
## (RAMP_X, at the ramp's top) and walk to their places over CROSS_SECONDS: drawn WALK_H px up (`deck_h`) and above the wall's single sprite (z_index 1), their feet on the ground x the logic reads.
const LOAD_SIZE := 8
const SLOT_XS: Array[float] = [WarWallWalk.FRONT_X, WarWallWalk.BACK_X]
const SLOT_DYS: Array[float] = [-1.35, -0.45, 0.45, 1.35]
const WALK_H := WarWallWalk.WALK_H
const RAMP_X := 35.1
const DOOR := 0.22
const CROSS_SECONDS := 1.5
## How long a crossing figure keeps showing his walk clip after each step of the crossing (Person.show_walk), longer than a frame so the clip never flickers.
const WALK_SHOW := 0.4
## They come out of the tower's door at the ramp's top, this share of the walk's height, and walk along the walk to their places.
const RAMP_TOP := 0.8
const FIRE_KINDS: Array[StringName] = [&"fire", &"burn"]
## Its sheet (the war atlas's "tower" object sheet, PeopleArt.tower_sheet(), drawn south-west and mirrored south-east like the ram's): the roll cycle turns while it moves, the docked
## still (bridge down) shows once it stands at the wall, and the wreck plays "wrecked" and holds its last frame. The greybox below is drawn while the atlas has none.
const DOCKED_Z := 1
const ROLL_FPS_T := 6.0
const WRECK_FPS_T := 12.0

## Callable() -> Array[Person]: the load, fetched when it lands.
var load_provider := Callable()
## Callable(Person) -> bool: whether a figure of the load counts toward the unbar. Empty: alive and not fled, frightened or confused.
var unbar_counts := Callable()

var _tower_blows := 0
var _cast_w := 0
var _dock_clock := 0.0
## Seconds the load has been crossing its ramp (CROSS_SECONDS: arrived).
var _cross := 99.0
var _landed := false
var _unbar_left := UNBAR_SECONDS
var _unbarred := false
var _over := false
var _load: Array[Person] = []


## The road to the tower's dock: the ram's `road` without its last point (the gate's front), which is where the last bend's leg to the gate would run on, and `dock` at the end.
## `bend_road` is already the road to the last bend: the helper `road_to_bend()` makes it from a field's road.
func setup_tower(field: EnemyField, parent: Node, bend_road: PackedVector2Array, dock: Vector2, crowd_: Crowd = null) -> WarTower:
	var road := bend_road.duplicate()
	road.append(dock)
	setup(field, parent, road, crowd_)
	_speed = _road_len / maxf(TOWER_ARRIVE - TOWER_START, 1.0)
	name = "WarTower"
	return self


## A field's road to its last bend: the full road without the gate's front.
static func road_to_bend(field: WarField) -> PackedVector2Array:
	var road := field.road()
	road.remove_at(road.size() - 1)
	return road


## The tower's road to its dock for a field (the road to the last bend, then the leg to TOWER_DOCK).
static func road_for(field: WarField) -> PackedVector2Array:
	var road := road_to_bend(field)
	road.append(TOWER_DOCK)
	return road


## The load's n-th place on the wall walk for a tower docked at `dock`.
static func wall_slot(i: int, dock: Vector2 = TOWER_DOCK) -> Vector2:
	return Vector2(SLOT_XS[(i / SLOT_DYS.size()) % SLOT_XS.size()], dock.y + SLOT_DYS[i % SLOT_DYS.size()])


# --- blows ---------------------------------------------------------------------------------------------------------------------

## One blow of a power's (kind): melee never; a fire kind counts two; one cast counts once (the heavier of its hits). True when it counted.
func take_blow(kind: StringName = &"") -> bool:
	if state == State.DEAD or _tower_blows >= TOWER_BLOWS or kind == &"frenzy":
		return false
	var w := 2 if kind in FIRE_KINDS else 1
	var serial := int(cast_serial.call()) if cast_serial.is_valid() else 0
	var same := serial == _last_cast if serial > 0 else _clock - _last_blow < BLOW_GAP
	var add := w
	if same:
		if w <= _cast_w:
			return false
		add = w - _cast_w
	_last_cast = serial
	_cast_w = w
	_last_blow = _clock
	_tower_blows = mini(_tower_blows + add, TOWER_BLOWS)
	_blows = _tower_blows
	_flash = 0.12
	blow_taken.emit(blows_left())
	if _tower_blows >= TOWER_BLOWS:
		_break_down()
	return true


func _break_down() -> void:
	_tower_blows = TOWER_BLOWS
	_blows = _tower_blows
	_wreck()
	tower_wrecked.emit()


func blows_left() -> int:
	return TOWER_BLOWS - _tower_blows


func crews_left() -> int:
	return TOWER_NEW_CREWS - _crews_sent if new_crew_provider.is_valid() else 0


# --- the road, the dock, the load ---------------------------------------------------------------------------------------------------

func is_docked() -> bool:
	return at_gate()


func has_landed() -> bool:
	return _landed


func is_unbarred() -> bool:
	return _unbarred


## The battle is over (the director calls it): the tower docks, lands and unbars nothing more.
func halt() -> void:
	_over = true
	_load_home()


func _wreck() -> void:
	_load_home()
	super()


## The men still on the ramp are drawn where they stand.
func _load_home() -> void:
	for p: Variant in _load:
		if is_instance_valid(p) and (p as Person).homeward:
			(p as Person).come_from(Vector2.ZERO)


## Seconds until it docks at its present pace (0 once docked).
func eta() -> float:
	if at_gate():
		return 0.0
	return (_road_len - _s) / maxf(_speed, 0.0001)


## Seconds left on the unbar (UNBAR_SECONDS until the load has landed).
func unbar_left() -> float:
	return _unbar_left


## The load on the wall (empty before it lands).
func load_figures() -> Array[Person]:
	return _load


## How many of the load count toward the unbar now.
func unbar_standing() -> int:
	var n := 0
	for p: Variant in _load:
		if _counts(p):
			n += 1
	return n


func _counts(p: Variant) -> bool:  # (untyped: a figure that climbed down and was freed is still in the landed list)
	if not is_instance_valid(p) or not p.is_alive():
		return false
	if unbar_counts.is_valid():
		return bool(unbar_counts.call(p))
	return p.mind != Person.Mind.PANIC and p.mind != Person.Mind.FLEE and p.mind != Person.Mind.CONFUSED


## Whether the unbar is counting down this moment.
func unbar_running() -> bool:
	return _landed and not _unbarred and state != State.DEAD and not _over and unbar_standing() >= UNBAR_MIN


func step(delta: float) -> void:
	if state == State.DEAD or _over or _unbarred:
		return
	if not at_gate():
		var beside := crew_beside()
		if beside < CREW_MIN:
			_wait_for_crew(delta)
		else:
			_new_in = -1.0
		if beside < CREW_MIN or _held_still():
			return
		if _road_shut(delta):
			return  # (CW4 B2: waits at a hazard's lip)
		_anim += delta
		_go_on(delta)
		if at_gate():
			_new_in = -1.0
			_dock_clock = 0.0
			z_index = DOCKED_Z  # it leans on the wall, in front of the wall pieces' towers beside it (their sort point is nearer the camera than the dock's)
			docked.emit()
		return
	var before := _dock_clock
	_dock_clock += delta
	if WarRig.ramp_thud(before, _dock_clock):
		ramp_down.emit()
	if not _landed:
		if _dock_clock >= maxf(LAND_SECONDS, WarRig.RAMP_DROP):  # the load pours over the ramp: never before it is down
			_land()
		return
	if _cross < CROSS_SECONDS:
		_cross_ramp(delta)
	if unbar_standing() >= UNBAR_MIN:
		_unbar_left = maxf(_unbar_left - delta, 0.0)
		if _unbar_left <= 0.0:
			_unbarred = true
			unbarred.emit(UNBAR_BLOWS)


func _land() -> void:
	_landed = true
	_load.clear()
	if load_provider.is_valid():
		var got: Variant = load_provider.call()
		if got is Array:
			for p in got:
				if p is Person and is_instance_valid(p) and p.is_alive() and _load.size() < LOAD_SIZE:
					_load.append(p)
	var placed: Array[Person] = []
	for i in _load.size():
		var slot := wall_slot(i, _dock_point())
		if station(_load[i], Vector2(RAMP_X, slot.y)):
			_load[i].z_index = DOCKED_Z
			_load[i].deck_h = WALK_H * RAMP_TOP
			placed.append(_load[i])
	_load = placed
	_cross = 0.0
	landed.emit(_load)


## The load crossing the ramp onto the wall walk: each figure glides from the ramp foot to his place, rising to the walk's height as he goes.
func _cross_ramp(delta: float) -> void:
	_cross = minf(_cross + delta, CROSS_SECONDS)
	var k := smoothstep(0.0, 1.0, _cross / CROSS_SECONDS)
	for i in _load.size():
		var p := _load[i]
		if not is_instance_valid(p):
			continue
		if not p.is_alive():
			if p.homeward:
				p.come_from(Vector2.ZERO)
			continue
		var slot := wall_slot(i, _dock_point())
		if p.ground_pos.distance_to(Vector2(p.ground_pos.x, slot.y)) > 1.0 or p.ground_pos.x < RAMP_X - 0.6:
			if p.homeward:
				p.come_from(Vector2.ZERO)
			continue  # a figure a power carried off the ramp is not walked back
		p.ground_pos = Vector2(lerpf(RAMP_X, slot.x, k), slot.y)
		p._sync_position()
		p.deck_h = WALK_H * lerpf(RAMP_TOP, 1.0, k)
		if body != null:  # (all come out of the one doorway, and spread on the walk)
			var narrow := clampf(slot.y - _dock_point().y, -DOOR, DOOR) - (slot.y - _dock_point().y)
			p.come_from(Iso.ground_to_screen(Vector2(0.0, narrow)) * (1.0 - k))
		if _cross < CROSS_SECONDS:
			p.show_walk(WALK_SHOW)  # the ramp is a walk, not a glide: he shows his walk clip (CW3-24)


func _dock_point() -> Vector2:
	return _road[_road.size() - 1] if _road.size() > 0 else TOWER_DOCK


## Set `p` down at `at` and hold him there: no goal, no path, no pace of his own. He is never sent to walk the wall (it is solid ground in the grid).
func station(p: Person, at: Vector2) -> bool:
	if not p.wrap_to(at, false):
		return false
	p.hold_ground()
	p.hold_pace(get_instance_id(), 0.0)
	p.braced = true  # (CW3-20: a blow on the wall walk does not shove him off it)
	return true


## Let a figure of the load go (the director takes it down into the town).
func let_go(p: Person) -> void:
	if is_instance_valid(p):
		p.free_pace(get_instance_id())
		p.braced = false
		p.deck_h = 0.0
		p.z_index = 0


# --- the words --------------------------------------------------------------------------------------------------------------------

func tag_words() -> String:
	if state == State.DEAD or _over:
		return ""
	if not at_gate():
		if _new_in > 0.0:
			return "NEW CREW %d" % ceili(_new_in)
		if crew_beside() < CREW_MIN and crews_left() == 0:
			return "TOWER STANDS"
		return "TOWER - WALL IN ~%d s" % ceili(eta())
	if _unbarred:
		return ""
	if not _landed:
		return "LOAD LANDS %d" % ceili(maxf(LAND_SECONDS - _dock_clock, 0.0))
	if unbar_standing() < UNBAR_MIN:
		return "UNBAR HELD %d" % ceili(_unbar_left)
	return "UNBARRING %d" % ceili(_unbar_left)


# --- drawing ------------------------------------------------------------------------------------------------------------------------

## One frame of the sheet: wrecked once dead, the docked still at the wall, else the roll cycle (frame index from _anim, which only advances while it rolls).
func sheet_src(sheet: Dictionary) -> Rect2:
	var side := "sw" if _faces_left() else "se"
	var clip := "docked" if at_gate() else "roll"
	var frame := 0
	if state == State.DEAD and not _sunk:
		clip = "wrecked"
		frame = mini(int(_dead_time * WRECK_FPS_T), int(sheet.rows.wrecked.frames) - 1)
	elif clip == "roll":
		frame = int(_anim * ROLL_FPS_T) % int(sheet.rows.roll.frames)
	var cell := Vector2(sheet.cell[0], sheet.cell[1])
	var row := int(sheet.rows[clip][side])
	var o: Array = sheet.origin
	return Rect2(Vector2(o[0], o[1]) + Vector2(frame, row) * cell, cell)


func art_mode() -> StringName:
	if SpriteArt.on() and PeopleArt.war_atlas() != null and not PeopleArt.tower_sheet().is_empty():
		if state != State.DEAD and not WarParts.engine("tower", "sw" if _faces_left() else "se").is_empty():
			return &"parts"
		return &"sheet"
	return &"box"


func _draw_sheet(sheet: Dictionary) -> void:
	var cell := Vector2(sheet.cell[0], sheet.cell[1])
	var o: Array = sheet.origin
	var foot := Vector2(sheet.foot[0], sheet.foot[1])
	var src := sheet_src(sheet)
	var dst := Rect2(-foot, cell)
	var atlas := PeopleArt.war_atlas()
	if not _sunk:
		_draw_shadow(Rect2(-12, -2, 24, 4), COL_SHADOW)
	draw_texture_rect_region(atlas, dst, src, Color.WHITE, false, false)
	var over := Color(COL_CHAR, 0.8 * fallen_part(self)) if _sunk else Color(1, 1, 1, 0)
	if _flash > 0.0:
		over = Color.WHITE
	elif is_frozen():
		over = Color(COL_ICE, 0.6 * clampf(_frozen, 0.0, 1.0))
	if over.a > 0.01:
		var so: Array = sheet.sil
		draw_texture_rect_region(atlas, dst, Rect2(src.position - Vector2(o[0], o[1]) + Vector2(so[0], so[1]), cell), over, false, false)
	if is_frozen() and state != State.DEAD:
		_draw_ice_shell()


func _art_signature() -> int:
	if state == State.DEAD:
		return int(_dead_time * 1000.0) + 1
	return int(_s * 6.0) * 31 + int(_anim * ROLL_FPS_T) * 7919 + int(_flash * 40.0) + _tower_blows * 100003 + int(state) + (1 if _landed else 0) * 17 + (SIDE_LEFT_SIG if _faces_left() else 0) + _parts_signature()


func _parts_name() -> String:
	return "tower"


func _part_now() -> int:
	return ramp_frame()


func engine_rolls() -> bool:
	return super() and not at_gate()


## The tower has no swing rope and never strikes: no blow is ever coming (the ram's strike clock does not run in its step), whatever its dock.
func blow_in() -> float:
	return INF


func hauls_rope() -> bool:
	return false


## The ramp's fall in degrees now (0 while it rolls, 0 to 90 over RAMP_DROP from the dock, then flat).
func ramp_angle() -> float:
	return WarRig.ramp(_dock_clock) if at_gate() and state != State.DEAD else 0.0


## The lean in degrees: the rolling tower sways with the distance rolled (a standing one is still); docked it stands true against the wall.
func sway_now() -> float:
	return 0.0 if at_gate() else WarRig.sway(_s)


## The ramp's strip frame now (0 raised over the doorway while it rolls or waits, 1..4 falling, 5 down); it follows the same clock as ramp_angle().
func ramp_frame() -> int:
	return WarRig.ramp_frame(_dock_clock) if at_gate() and state != State.DEAD else 0


func _parts_signature() -> int:
	if state == State.DEAD or WarParts.engine("tower", "se").is_empty():
		return 0
	return 7 + wheel_frame_now() * 13 + int(sway_now() * 20.0) * 101 + ramp_frame() * 1009


func _parts_pose(_e: Dictionary) -> Dictionary:
	return {
		"sway": sway_now(),
		"wheel": wheel_frame_now(),
		"frames": {"ramp": ramp_frame()},  # the ramp's strip (raised, falling x4, down): drawn by frame, never turned
	}


func _draw_all() -> void:
	if body != null:
		return
	draw_set_transform(_draw_origin)
	if _sunk and not set_falling(self):
		return
	var mode := art_mode()
	if mode == &"parts":
		_draw_parts(WarParts.engine("tower", "sw" if _faces_left() else "se"))
		return
	if mode == &"sheet":
		_draw_sheet(PeopleArt.tower_sheet())
		return
	if state == State.DEAD:
		_draw_shadow(Rect2(-9, -1, 18, 3), COL_SHADOW)
		_px(-8, -5, 16, 4, COL_CHAR)
		_px(-5, -9, 10, 4, COL_DARK)
		return
	_draw_shadow(Rect2(-10, -1, 20, 3), COL_SHADOW)
	_px(-8, -4, 16, 3, WOOD_DARK)  # the base
	_px(-7, -26, 14, 22, WOOD)  # the tall body
	_px(-7, -26, 14, 1, WOOD_DARK)
	_px(-7, -15, 14, 1, WOOD_DARK)  # its floors
	_px(-6, -30, 12, 4, CLOTH)  # the cloth roof
	_px(-6, -30, 12, 1, CLOTH_EDGE)
	_px(-1, -31, 1, 3, CLOTH_EDGE)
	if at_gate():
		_px(7, -22, 6, 2, WOOD_DARK)  # the bridge laid on the wall
	else:
		_px(7, -22, 2, 6, WOOD_DARK)  # the bridge raised
	var spoke := int(_s * 3.0) % 2
	_px(-8, -3, 3, 3, COL_DARK)
	_px(5, -3, 3, 3, COL_DARK)
	_px(-7, -2 + spoke, 1, 1, IRON)
	_px(6, -2 + spoke, 1, 1, IRON)
	if is_frozen():
		_draw_ice_shell()
