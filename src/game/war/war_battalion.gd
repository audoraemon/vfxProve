class_name WarBattalion
extends RefCounted
const BenchProf := preload("res://src/core/bench_prof.gd")
## One block of the War Field (Crusade War 2, spec 3, CW2-1 to CW2-4): up to BATTALION_SQUADS squads of one unit, one role and one wave under one banner. A battalion
## is a grid of squads, not one bigger squad: it owns a lead point and a facing and pins each member's lead to them at a fixed offset (the squad's `anchor`, `face_with` and
## `shape_from` Callables), so the members' own slot grids join into one block with no seam while every rule built on the squad (a turn, a rout, a hand-over to a crew,
## Discord's count, the escorts) stays the squad's. A member that routs, turns or is handed to a crew leaves (`release`) and acts as a plain squad under the order it had;
## it does not rejoin. The rest close up, centred. Marching with no foe near the members stand one behind another, each in its own column (a long column of three files
## under one banner: it fits the ford); formed, holding, charging or shooting they stand abreast, each in its own line (one wide block of two to four ranks).
## The block's own decisions read the members' looks (formed, foe direction, pace share) and move once a frame; nothing is allocated in `step` except when the members change.
## Pure of the director: no node, no RNG. The squads' Callables capture the battalion, so a battalion no one will use again must be `dissolve`d (the director does at teardown).

## How much later each member of a block takes a block-wide order up than the one before (seconds), so the block does not path in one frame.
const LOOK_STAGGER := 0.05
const BATTALION_SQUADS := 3
## A column whose trail is still bent marches on before it forms its line, unless a foe stands this near one of its men.
const FORM_NOW := 8.0
## How a block stands: its members one behind another, or side by side.
const COLUMN := 0
const ABREAST := 1
## Which (unit, role) pairs of the muster form blocks: Halcyon's line footmen, pikes and crossbows. Ours form none: our spears and veterans stand in the line's companies (the Battle Line, BL-2:
## plain squads in one grid), our archers on the wall walk (CW3-16). The loose mobs (flagellants, brawlers), the single figures, the crews, the guard and the knights are never grouped.
const GROUPED := ["H1:line", "H2:hold", "H3:shoot"]

## A column follows its lead's trail: the lead drops a point every TRAIL_STEP of ground it covers (TRAIL_POINTS of them, a ring), and a member `back` units behind the lead stands
## where the trail is that far back, so the column bends round a corner as a snake does instead of swinging like a rod.
const TRAIL_STEP := 0.5
const TRAIL_POINTS := 128

## The way the block faces (the members take it); its lead is the middle of its front.
var facing := Vector2.RIGHT
## The front the block turns to now (ZERO: it stands as it is). For the traces, as WarSquad.want_front.
var want_front := Vector2.ZERO
## Whether the block is in contact, all its members counted as one body (WarSquad.Contact).
var clash := WarSquad.Contact.new()
var last_front := WarSquad.LastFront.new()
var _lead := Vector2.ZERO
var _members: Array[WarSquad] = []
var _arr := ABREAST
var _order := WarSquad.Order.HOLD
var _target: Variant = Vector2.INF
## Each member's offset from the block's lead (x across the facing, y back from the front), for the arrangement now.
var _off := {}
## Members that left since the last `take_left` (the director gives each its own route).
var _left: Array[WarSquad] = []
var _dirty := true
## Crusade War 4 (B2): the block holds at a hazard's edge (its lead goes no further than `_halt_at`), and on a detour it marches in column whatever the foe.
var halted := false
var force_column := false
## Crusade War 4 (B3): at most this many files across in column while it crosses a bridge (0: as it was); the members keep to it too.
var max_files := 0
var _halt_at := Vector2.INF
var _halt_told := false
var _halt_id := -1
var _hz_in := 0.0
var _trail := Trail.new()
const STRAIGHT_TOL := 0.003
## Crusade War 4 (A4): a column of one squad on the road from beyond the map's west edge (a body of the later waves, a column of ranks). It keeps the trail and the column a block has, so its ranks follow the
## road round its bends; the director lets it go (`release`) where it forms up. `wait`: the column stands where it is on the road (the road ahead is taken), its order kept.
var solo := false
var wait := false
## Crusade War 4 (A4): a pressing block turns to its members' foes only when they lie more than PRESS_HOLD off its facing, and then until they are within PRESS_DONE. Their foes flicker from look to
## look; turning with every flicker, when every turn was a wheel, swung the block, its rows of ranks five to eight deep most of all, up to 12 units a second at the back.
const PRESS_HOLD := 0.35
const PRESS_DONE := 0.05
var _wheeling := false
## Marching and turning like men (M2 to M4): the block has taken a new front in one go and more than a few of its men are still on their way to their places in it (WarSquad.TURN_WALK, HALF_STEP, TURN_HOME).
var _turning := false
## The column's length along the trail (the last member's offset and depth), and the next look for a foe within FORM_NOW while it waits to straighten.
var _length := 0.0
var _near_in := 0.0
var _near := false


## The road a lead has come by, a point every TRAIL_STEP: the block's, and that of a squad with ranks which marches in column by itself (WarSquad._road). The lead is told to it each time, as it stands now.
class Trail:
	var pts := PackedVector2Array()
	var head := 0
	## Crusade War 4: how far the trail runs straight behind the lead. A column's ranks move rigidly with the lead while their depth is within it; past it the trail has bent under them.
	## `odo` is the ground the lead has covered, `turn_odo` where it last turned off the heading `ref_dir` (by more than STRAIGHT_TOL radians).
	var odo := 0.0
	var turn_odo := 0.0
	var ref_dir := Vector2.ZERO
	## The road from the lead back as it was last measured, as far as anybody has asked: the lead and the points behind him, and how far behind him along the road each of them lies (ascending from 0). Everybody
	## who stands on the road asks it at every frame, and the lead moves once in it, so it is measured once for all of them. It holds for the lead `_line[0]` and the points as they were at `_measured` (`_laid`
	## counts their changes).
	var _line := PackedVector2Array()
	var _far := PackedFloat64Array()
	var _laid := 0
	var _measured := -1

	func _init() -> void:
		pts.resize(TRAIL_POINTS)

	## Laid straight behind `lead` along `face` (a column that has just formed has no past).
	func lay(lead: Vector2, face: Vector2) -> void:
		head = TRAIL_POINTS - 1
		for i in TRAIL_POINTS:
			pts[i] = lead - face * TRAIL_STEP * float(TRAIL_POINTS - 1 - i)
		_laid += 1
		odo = float(TRAIL_POINTS) * TRAIL_STEP
		turn_odo = 0.0
		ref_dir = face  # (laid straight: the whole trail is straight along the facing)

	## The lead has gone on to `lead`.
	func follow(lead: Vector2) -> void:
		if lead.distance_squared_to(pts[head]) < TRAIL_STEP * TRAIL_STEP:
			return
		var seg_dir := (lead - pts[head]).normalized()
		odo += lead.distance_to(pts[head])
		if ref_dir == Vector2.ZERO or absf(ref_dir.angle_to(seg_dir)) > STRAIGHT_TOL:
			ref_dir = seg_dir
			turn_odo = odo
		head = (head + 1) % TRAIL_POINTS
		pts[head] = lead
		_laid += 1

	func straight() -> float:
		return odo - turn_odo

	## The road is measured from `lead` to `back` behind him, or to its oldest point.
	func _measure(lead: Vector2, back: float) -> void:
		if _measured != _laid or _line[0] != lead:
			_measured = _laid
			_line = PackedVector2Array([lead])
			_far = PackedFloat64Array([0.0])
		var n := _line.size() - 1  # (so many of its points are measured)
		var walked := _far[n]
		var prev := _line[n]
		while walked < back and n < TRAIL_POINTS:
			var q := pts[posmod(head - n, TRAIL_POINTS)]
			walked += prev.distance_to(q)
			_line.append(q)
			_far.append(walked)
			prev = q
			n += 1

	func at(lead: Vector2, back: float) -> Vector2:
		if back <= 0.0:
			return lead
		if _measured != _laid or _line[0] != lead or _far[_far.size() - 1] < back:
			_measure(lead, back)
		var i := _far.bsearch(back)  # (the first point that lies as far back or farther)
		if i >= _far.size():
			return _line[i - 1] + _past() * (back - _far[i - 1])
		var seg := _line[i - 1].distance_to(_line[i])
		return _line[i - 1].lerp(_line[i], (back - _far[i - 1]) / seg) if seg > 0.0001 else _line[i]

	## The way the road came to its oldest point: past it, it goes on straight.
	func _past() -> Vector2:
		return pts[posmod(head + 2, TRAIL_POINTS)].direction_to(pts[posmod(head + 1, TRAIL_POINTS)])

	## The points of the trail at each of `backs` (units behind the lead, in any order), as at() gives them: a column's ranks ask for a few dozen at once.
	func points(lead: Vector2, backs: PackedFloat32Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		out.resize(backs.size())
		_measure(lead, 0.0)
		var line := _line
		var far := _far
		var reach := far[far.size() - 1]
		for k in backs.size():
			var back := backs[k]
			if back <= 0.0:
				out[k] = lead
				continue
			if back > reach:
				_measure(lead, back)
				reach = far[far.size() - 1]
			var i := far.bsearch(back)
			if i >= far.size():
				out[k] = line[i - 1] + _past() * (back - far[i - 1])  # (the trail is shorter than the column)
				continue
			var q := line[i]
			var seg := line[i - 1].distance_to(q)
			out[k] = line[i - 1].lerp(q, (back - far[i - 1]) / seg) if seg > 0.0001 else q
		return out

	## The part of it behind the point `back` units behind `lead`, `side` off it, as a road of its own: that of a member who leaves the column and marches on (WarSquad.take_road).
	func from(lead: Vector2, back: float, side: Vector2) -> Trail:
		var t := Trail.new()
		var k := 0
		var prev := lead
		var walked := 0.0
		while k < TRAIL_POINTS:  # (the first point behind him)
			var q := pts[posmod(head - k, TRAIL_POINTS)]
			walked += prev.distance_to(q)
			if walked >= back:
				break
			prev = q
			k += 1
		var last := pts[posmod(head + 1, TRAIL_POINTS)]
		var on := _past()
		if k == TRAIL_POINTS:
			last += on * (back - walked)
		for i in TRAIL_POINTS:
			var j := k + i
			var q := pts[posmod(head - j, TRAIL_POINTS)] if j < TRAIL_POINTS else last + on * TRAIL_STEP * float(j - TRAIL_POINTS + 1)
			t.pts[TRAIL_POINTS - 1 - i] = q + side
		t.head = TRAIL_POINTS - 1
		t.odo = odo
		t.turn_odo = odo - maxf(straight() - back, 0.0)  # (where the bend lies before him he does not know what is straight behind him: he takes it for bent until he has gone that far)
		t.ref_dir = ref_dir if straight() > back else Vector2.ZERO
		return t


## Crusade War 4: how a member goes to a new place in the block (a column forming, a line forming, the others closing up when one has left). His place never jumps, for his figures walk and the
## ranks are drawn on it: a member whose place in the column is behind him stands until the lead has gone that far, then follows; one whose place is ahead comes up along the trail at a
## figure's own catch-up pace; across, both ease over while they go. A march that ends before the whole column has fallen in leaves nobody waiting: the lead stands, so a member whose place is still
## behind him turns about and walks back to it, and one who stands beside the column crosses over to it once the next behind him has gone back. `home`: he stands in his place (the usual case: nothing is worked out for him).
class Walk:
	var home := true
	var back := 0.0  # how far behind the lead he stands, along the trail
	var side := Vector2.ZERO  # and how far off it, in the world
	var straight := 0.0  # the ground he goes straight on before he eases over (a file's last man clears the line the block stood in first)
	var speed := 0.0
	var way := Vector2.ZERO  # the way he walks when it is not the way he faces (ZERO: it is)
	var face := Vector2.ZERO  # the way he faces while the trail sets it, or while he turns on to the block's in his place, swung at SWING_RUN (ZERO: the block's facing sets it, or he has just come to the trail)

## Across, at most this share of the ground he covers.
const EASE := 0.5
## A member further than this from his place ahead holds the lead back, as straggling figures do.
const LAGS := 0.5
## Coming up, his facing turns from the trail's to the block's over the last of the way.
const FACE_OVER := 4.0
## Crusade War 4 (I2): a member whose facing the trail sets (in column, or still coming up behind the lead) swings it round a bend no faster than the farthest slot of his figures goes
## SWING_RUN units a second: a man's step, as a pressed file's (WarSquad.BEND_STEP). Taken straight off the trail over one unit, a sharp bend (a block that halted at a point of its way and
## set off another way) swung a member's front round at more than twice his block's pace, and the figures locked on their slots with it. It holds for either side: our blocks
## (CrusadeDirector's) march in column and form a line as Halcyon's do, and their members swing at the same pace. A look, not a balance number.
const SWING_RUN := 0.8
var _walk := {}


## The groups of `entries` (a muster's `squads()` list: {"unit", "count", "role"}) that form blocks: indices into the list, consecutive entries of one unit and one role,
## at most BATTALION_SQUADS each, in muster order. A group of one is a plain squad and is not returned; the entries that are never grouped are in no group.
static func plan(entries: Array) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	var i := 0
	while i < entries.size():
		var key := _key(entries[i])
		if key == "":
			i += 1
			continue
		var run := PackedInt32Array([i])
		var j := i + 1
		while j < entries.size() and run.size() < BATTALION_SQUADS and _key(entries[j]) == key:
			run.append(j)
			j += 1
		if run.size() >= 2:
			out.append(run)
		i = j
	return out


## "H1:line" for a muster entry that may form a block, else "".
static func _key(e: Dictionary) -> String:
	var k := "%s:%s" % [e.unit, e.role]
	return k if GROUPED.has(k) else ""


## The offsets (x across, y back from the front) of each member's lead for `arrangement`: abreast, the grids side by side, each one figure gap from the next, centred on
## the block's lead; in column, end to end, one gap back between the depths (a member's ranks `ranks[i]` count in its depth; `max_cols`: the most files across, 0 for the style's own), the first at the front.
static func offsets(units: PackedStringArray, ns: PackedInt32Array, arrangement: int, ranks := PackedInt32Array(), max_cols := 0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var count := units.size()
	if count == 0:
		return out
	if arrangement == COLUMN:
		var back := 0.0
		for i in count:
			out.append(Vector2(0.0, back))
			var behind := ranks[i] if i < ranks.size() else 0  # (Crusade War 4: a member's ranks stand behind its figures, so the next member starts behind them)
			back += WarFormation.extent_ranked(units[i], WarFormation.Shape.COLUMN, ns[i], behind, true, max_cols).y + WarFormation.BLOCK_GAP_Y
		return out
	var left := 0.0
	var spans := PackedFloat32Array()
	for i in count:
		var w := WarFormation.extent(units[i], WarFormation.Shape.LINE, ns[i], true).x
		spans.append(w)
		out.append(Vector2(left + w * 0.5, 0.0))
		left += w + WarFormation.BLOCK_GAP_X
	var total := left - WarFormation.BLOCK_GAP_X
	for i in count:
		out[i].x -= total * 0.5
	return out


## Crusade War 4 (A4): a column of `sq` alone on the road (see `solo`): it marches in column on the block's trail until the director lets it go.
static func make_solo(sq: WarSquad) -> WarBattalion:
	var members: Array[WarSquad] = [sq]
	var b := make(members, COLUMN)
	b.solo = true
	sq.solo_block = true
	return b


## The members' leads in the world for a block whose front middle is `lead` facing `face`: where a battalion's squads are made.
static func points(units: PackedStringArray, ns: PackedInt32Array, arrangement: int, lead: Vector2, face: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var across := Vector2(-face.y, face.x)
	for o in offsets(units, ns, arrangement):
		out.append(lead + across * o.x - face * o.y)
	return out


## A battalion of `members` (at least two, as they stand now: the block's lead and facing are read from them) and its callables set on each.
static func make(members: Array[WarSquad], arrangement := ABREAST) -> WarBattalion:
	var b := WarBattalion.new()
	b._members = members.duplicate()
	b._arr = arrangement
	if not members.is_empty():
		b.facing = members[0].facing
	b._off = {}
	b._rebuild()
	var sum := Vector2.ZERO
	var across := Vector2(-b.facing.y, b.facing.x)
	for m in b._members:
		var o: Vector2 = b._off[m]
		sum += m.lead() - across * o.x + b.facing * o.y
	b._lead = sum / float(maxi(b._members.size(), 1))
	b._seed_trail()
	if arrangement == COLUMN and not members.is_empty() and members[0].own_road() != null:
		b._trail = members[0].own_road().from(b._lead, 0.0, Vector2.ZERO)  # (the first of them was on a road of his own: the column goes on along it)
	for m in b._members:
		m.anchor = b._anchor_of.bind(m)
		m.face_with = b._face_of.bind(m)
		m.bears_banner = b._bears.bind(m)
		m.shape_from = b._shape
		m.column_trail = b.trail_points
		m.column_back = b._back_of.bind(m)
		m.column_side = b._side_of.bind(m)
		m.column_straight = b.straight_back
		m.dust_tail = true
		m.reslot()
	b._tails()
	return b


func lead() -> Vector2:
	if _members.size() == 1 and not _members[0].in_battalion():
		return _members[0].lead()  # the last one, now a plain squad: the block's lead is his
	return _lead


func members() -> Array[WarSquad]:
	return _members


func arrangement() -> int:
	return _arr


## The order of the block now (WarSquad.Order) and the point or thing it means.
func current_order() -> int:
	return _order


func target() -> Variant:
	return _target


## Every member takes the order; the block's lead takes a hold or a shoot where it is told, and marches or charges in `step`.
func order(o: WarSquad.Order, at: Variant = Vector2.INF) -> void:
	_order = o
	_target = at
	var k := 0
	for m in _members:
		m.order(o, at)
		m.delay_look(float(k) * LOOK_STAGGER)  # (CW3 fix wave: a block-wide order is taken up one member a few frames after the next)
		k += 1
	if (o == WarSquad.Order.HOLD or o == WarSquad.Order.SHOOT) and not _members.is_empty() and _members[0].in_battalion():
		var to := _point()
		if to != Vector2.INF:
			_ranks_keep()
			for m in _members:
				var w: Walk = _walk[m]
				if not w.home and w.back > 0.0:
					w.back += _lead.distance_to(to)  # (the lead is set down ahead: he is that much further behind it)
			_lead = to
			for m in _members:
				m.follow_block()


## The lead is about to be set down somewhere else (or the members' leads are): the ranks behind them stay where they stand and walk after it.
func _ranks_keep() -> void:
	for m in _members:
		m.ranks_stand()
		m.ranks_let_go()


## Crusade War 4 (I1): the block's front has fallen into a hole that opened under it: its lead is set back to `to`, on firm ground at the side its living stand on, and it holds there. The ranks and the figures walk
## to their places behind it.
func fall_back(to: Vector2) -> void:
	_ranks_keep()
	_lead = to
	_halt_at = to
	_seed_trail()


## Where the order points now: a point, a thing's ground_pos, or a Callable's answer (INF for none).
func _point() -> Vector2:
	if _target is Vector2:
		return _target
	if _target is Callable:
		var c: Callable = _target
		return c.call() if c.is_valid() else Vector2.INF
	if typeof(_target) == TYPE_OBJECT and is_instance_valid(_target) and "ground_pos" in _target:
		return _target.ground_pos
	return Vector2.INF


## Move the block: members that broke or died out leave, the arrangement follows the members' looks, the lead marches, the facing turns (walked or wheeled).
func step(delta: float) -> void:
	var t__ := BenchProf.begin()
	step__raw(delta)
	BenchProf.add(&"bt:step", t__)


func step__raw(delta: float) -> void:
	_cull()
	if _members.size() < (1 if solo else 2) or not _members[0].in_battalion():
		_turning = false
		return
	_turning = _turning and _still_turns()
	var at_blows := Vector2i.ZERO
	for m in _members:
		at_blows += m.blows
	clash.note(at_blows.x, at_blows.y, delta)
	if clash.on and _order == WarSquad.Order.CHARGE:
		for m in _members:
			m.charge_on()
		_turning = false
	var share := WarSquad.HALF_STEP if _turning else 1.0
	var formed := false
	var foe := Vector2.ZERO
	var scale := 1.0
	var slowest := 99.0
	var coming := solo
	for m in _members:
		if m.offstage:
			return  # (the block waits beyond the map's edge for its time: nothing moves)
		coming = coming or m.coming()
		formed = formed or m.formed()
		foe += m.foe_dir()  # (the way all the members see their foes: turning to the nearest foe of one member alone swung the whole block, and its deep ranks with it, at every look)
		scale = minf(scale, m.pace_scale())
		slowest = minf(slowest, m.slowest_pace())
	var want_arr := COLUMN if coming or (_order == WarSquad.Order.MARCH and not formed) else ABREAST  # (a block still coming on from beyond the edge stays a column until its last man is on the map)
	if force_column and (_order == WarSquad.Order.MARCH or _order == WarSquad.Order.CHARGE):
		want_arr = COLUMN
	if want_arr == ABREAST and _arr == COLUMN and _straightens(delta):
		want_arr = COLUMN
	var walked: Array[PackedVector2Array] = []
	if want_arr != _arr:
		for m in _members:
			walked.append(m.rank_points_now())  # (CW4 A4: the ranks stand where they stood when the block forms anew, and walk from there)
		_leave_places()
		_arr = want_arr
		_dirty = true
		_near = false  # (an answer about the last column says nothing of this one)
		_near_in = 0.0
		if _arr == COLUMN and _all_up():
			_seed_trail()  # a column forming stands in a straight line behind the lead, to follow him from there
	if _dirty:
		_rebuild()
	if _lagging():
		scale = minf(scale, WarSquad.HOLD_BACK)
	var want := Vector2.ZERO
	var way := Vector2.ZERO  # (that of its march)
	var moved := 0.0
	var from := _lead
	var front := _members[0].front_to  # (a body with a place on our front stands square to it, whoever is at its flank)
	if _order != WarSquad.Order.MARCH and _order != WarSquad.Order.CHARGE:
		clear_halt()
	if _order == WarSquad.Order.MARCH or _order == WarSquad.Order.CHARGE:
		var to := _point()
		_hazard_look(delta, to)
		if halted and _halt_at != Vector2.INF:
			to = _halt_at
		if to != Vector2.INF and _lead.distance_to(to) > 0.05 and not wait:
			var v := to - _lead
			want = v.normalized()
			way = want
			var speed := WarPace.lead_speed(slowest if slowest < 99.0 else 1.0, scale, _order, false, v.length())
			moved = minf(speed * share * delta, v.length())
			_lead += want * moved
			_trail.follow(_lead)
		if _arr != COLUMN and front != Vector2.ZERO:
			want = front
		elif _arr != COLUMN and foe != Vector2.ZERO:
			want = foe
	elif _order == WarSquad.Order.PRESS:
		var to := _point()
		if to != Vector2.INF and _lead != to:  # (CW4 A4: the lead walks the last of the way to the point it presses; set down there, the block's ranks sprang forward)
			moved = minf(WarPace.march_speed(slowest if slowest < 99.0 else 1.0, 1.0) * share * delta, _lead.distance_to(to))
			_lead = _lead.move_toward(to, moved)
		if _arr != COLUMN and front != Vector2.ZERO:
			want = front
		elif _arr != COLUMN and foe != Vector2.ZERO:
			var off := absf(facing.angle_to(foe))
			_wheeling = off > PRESS_HOLD or (_wheeling and off > PRESS_DONE)
			if _wheeling:
				want = foe  # (CW3-8: a block that presses wheels to face our line, so contact reads as two lines)
	var step_ := _lead - from
	var left := _lead.distance_to(_point()) if step_ != Vector2.ZERO else 0.0
	var now := moved / delta if delta > 0.0 else 0.0  # (CW3-2: the members cap their figures' dressing and contact by the block's speed)
	var march := WarPace.march_speed(slowest if slowest < 99.0 else 1.0, scale)
	_walk_on(delta, moved, slowest)
	for m in _members:
		var w: Walk = _walk[m]
		m.set_block_speeds(now if w.home else w.speed, march, w.way)
		var on := step_ if w.home else _anchor_of(m) - m.lead()  # (one who still comes up along the trail goes its way, and it may bend)
		m.goes(on, left if w.home else w.back - (_off[m] as Vector2).y, delta)
	want_front = want
	last_front.goes(moved, want != Vector2.ZERO and want == way)
	if _arr == COLUMN:
		last_front.forget()
	var keeps := last_front.keeps(want, delta) and not clash.on
	if want != Vector2.ZERO and not keeps:
		var diff := facing.angle_to(want)
		var rate := WarSquad.TURN_RATE  # (a column's ranks follow the trail round its bends, not the facing; a block without ranks turns as it always did)
		if _arr != COLUMN:
			var reach := 0.0
			for m in _members:
				if m.carries_ranks():
					reach = maxf(reach, m.rank_reach(_off.get(m, Vector2.ZERO)))
			if reach > 0.0:
				rate = WarSquad.wheel_rate(reach)  # (CW4 A4 fix 1: a block's farthest rank walks no faster than WHEEL_RUN)
		var stops := _turn_stops() if absf(diff) >= WarSquad.TURN_WALK else (&"forming" if _forms() else &"")
		if stops == &"" and absf(diff) >= (WarSquad.TURN_AGAIN if _turning else WarSquad.TURN_WALK):
			_face_anew(want.normalized(), absf(diff) / rate)
		elif stops != &"forming" and (not _turning or (stops != &"" and absf(diff) >= WarSquad.TURN_WALK)):  # (as WarSquad._turn: the front is dressed when the men are in their places)
			last_front.eases(facing, diff)
			facing = facing.rotated(clampf(diff, -rate * delta, rate * delta))
	_swing_faces(delta)
	if walked.size() == _members.size():  # (once the block has formed anew and moved this frame: they stand where they stood and walk from there)
		for k in _members.size():
			_members[k].follow_block()
			_members[k].walk_from(walked[k])


## Whether the block still waits for the last men of a turn (M4).
func turning() -> bool:
	return _turning


func _still_turns() -> bool:
	var t__ := BenchProf.begin()
	var r__: bool = _still_turns__raw()
	BenchProf.add(&"bt:_still_turns", t__)
	return r__


func _still_turns__raw() -> bool:
	var n := Vector2i.ZERO
	var any := false
	for m in _members:
		n += m.turn_count()
		any = any or m.turning()
	return any and float(n.x) < WarSquad.TURN_HOME * float(n.y)


## Why the block may not take a new front in one go, its men walking to it, &"" when it may: abreast, with ranks behind it, every member ready (WarSquad.turn_stops), and not in contact as one body. &"forming": it has just
## formed abreast, and a member has yet to take the line's shape: it turns when he has (within a look).
func _turn_stops() -> StringName:
	if _arr == COLUMN:
		return &"column"
	if not _carries_ranks():
		return &"bare"
	var forming := false
	for m in _members:
		var why := m.turn_stops(true)
		if why == &"column":
			forming = true
		elif why != &"":
			return why
	if clash.on:
		return &"fights"
	return &"forming" if forming else &""


func _carries_ranks() -> bool:
	for m in _members:
		if m.carries_ranks():
			return true
	return false


## Whether the block has formed abreast and a member with ranks has yet to take the line's shape (within a look).
func _forms() -> bool:
	if _arr == COLUMN or not _carries_ranks():
		return false
	for m in _members:
		if m.shape() == WarFormation.Shape.COLUMN:
			return true
	return false


## The block faces `want` from now on, `seconds` being the time it took to wheel there (WarSquad._face_anew, for all its members as one body). It turns round the end man of its front row on the side it turns to, unless
## a member is still coming up along the trail (moving the lead would shift him), one of its men fights, or it has a place on our front. (A block with a man still beyond the map's edge is a column.)
func _face_anew(want: Vector2, seconds: float) -> void:
	var s := signf(facing.angle_to(want))
	var was: Array[PackedVector2Array] = []
	var home := true
	var end := Vector2.ZERO
	var most := -INF
	for m in _members:
		was.append(m.turn_begin())
		home = home and (_walk[m] as Walk).home and m.fighting() == 0
		var e: Vector2 = m.front_end(s) + (_off[m] as Vector2)
		if e.x * s > most:
			most = e.x * s
			end = e
	var pivot := _lead
	if home and _members[0].side == WarSquad.SIDE_HALCYON and _members[0].front_to == Vector2.ZERO:
		var stays := _lead + WarSquad.in_world(end, facing)
		var to := stays - WarSquad.in_world(end, want)
		if _members[0].lead_may_turn(_lead, to, _order, _point(), halted) and WarSquad.faces_after(to, want, _members):
			pivot = stays
			_lead = to
	last_front.left(facing)
	facing = want
	_turning = true
	for k in _members.size():
		_walk_turn(_members[k], was[k], pivot, seconds)


## Member `m` takes his lead and facing from the block as it stands now, and when that is another place or front than he had, his men walk there from where they stand (`was`). (One still coming up along the trail keeps
## his own: this frame's march is no new place.)
func _walk_turn(m: WarSquad, was: PackedVector2Array, pivot: Vector2, seconds: float) -> void:
	var lead0 := m.lead()
	var face0 := m.facing
	m.follow_block()
	if absf(face0.angle_to(m.facing)) > 0.05 or lead0.distance_to(m.lead()) > 0.2:
		m.turn_walk(was, pivot, seconds)


## Whether a column that would form keeps its column: it is marching on to somewhere, its trail is still bent within its length, and no foe stands within FORM_NOW of one of its men. Formed round a
## bend, its rear ranks would have to run to their places abreast.
func _straightens(delta: float) -> bool:
	if (_order != WarSquad.Order.MARCH and _order != WarSquad.Order.CHARGE) or wait or halted or straight_back() >= _length:
		return false
	var to := _point()
	if to == Vector2.INF or _lead.distance_to(to) <= 0.05:
		return false  # (it can march no further: it forms where it stands)
	_near_in -= delta
	if _near_in <= 0.0:
		_near_in = WarSquad.LOOK
		_near = false
		for m in _members:
			_near = _near or m.foe_within(FORM_NOW)
	return not _near


## Crusade War 4 (B2): each LOOK of the squads the block asks the hazards about its lead's next stretch (through its first member's hazard_check): a hit holds the lead
## short of the edge and tells the director once; a clear way lets it go on.
func _hazard_look(delta: float, to: Vector2) -> void:
	var m0 := _members[0]
	if not m0.hazard_check.is_valid():
		return
	_hz_in -= delta
	if _hz_in > 0.0:
		return
	_hz_in = WarSquad.LOOK
	var hit := m0.lip_probe(_lead, to, WarPace.march_speed(m0.slowest_pace(), m0.pace_scale()), _members)
	if hit.is_empty():
		clear_halt()
		return
	_halt_at = hit.halt_at
	halted = true
	if int(hit.id) != _halt_id:
		_halt_id = int(hit.id)  # (another hazard took over the halt: it is told again)
		_halt_told = false
	if not _halt_told and _lead.distance_to(_halt_at) <= 0.15:  # (it tells the director once it stands there)
		_halt_told = true
		m0.hazard_report(hit)


## Keeps the block's column to at most `files` files (0 puts it back): the members' slots and the block's spacing change, the figures walk to them.
func narrow(files: int) -> void:
	if max_files == files:
		return
	_leave_places()  # (the members behind the first stand further back, or nearer, in a column of other files: they walk there)
	max_files = files
	for m in _members:
		m.narrow(files)
	_dirty = true


## The director took the block off the hazard (a detour, a bridge): it marches again at once.
func clear_halt() -> void:
	halted = false
	_halt_told = false
	_halt_id = -1


## Every member leaves his place as he stands now (the arrangement or the members are about to change): from here he walks to the new one.
func _leave_places() -> void:
	for m in _members:
		var w: Walk = _walk.get(m)
		if w == null:
			continue
		w.straight = 0.0
		if w.home:
			var at := _anchor_of(m)
			w.back = _back_of(m)
			w.side = at - _on_trail(w.back)
			w.home = false


## Whether every member is up with the lead (none is behind him on the trail).
func _all_up() -> bool:
	for m in _members:
		if (_walk[m] as Walk).back > 0.01:
			return false
	return true


## Whether a member has yet to come up to his place: the lead goes slowly until he has.
func _lagging() -> bool:
	for m in _members:
		var w: Walk = _walk[m]
		if not w.home and w.back > float((_off[m] as Vector2).y) + LAGS:
			return true
	return false


## The members on their way go on: the lead has just covered `moved`.
func _walk_on(delta: float, moved: float, slowest: float) -> void:
	var t__ := BenchProf.begin()
	_walk_on__raw(delta, moved, slowest)
	BenchProf.add(&"bt:_walk_on", t__)


func _walk_on__raw(delta: float, moved: float, slowest: float) -> void:
	var most := WarPace.DRESS_CAP * WarPace.march_speed(slowest if slowest < 99.0 else 1.0, 1.0) * delta  # the most a place moves in this frame
	var stands := _arr == COLUMN and moved <= 0.0  # (the march is over: nothing pulls the column on any more)
	for i in _members.size():
		var m := _members[i]
		var w: Walk = _walk[m]
		w.way = Vector2.ZERO
		if w.home:
			continue
		var o: Vector2 = _off[m]
		var own := moved
		if stands and w.back < o.y:
			own = minf(most, o.y - w.back)
			w.back = o.y if own < most else w.back + own
			w.way = -_face_of(m)
		elif w.back < o.y:
			var stay := minf(moved, o.y - w.back)
			w.back += stay
			own = moved - stay
		elif w.back > o.y:
			var up := minf(maxf(most - moved, 0.0), w.back - o.y)
			w.back -= up
			own = moved + up
		var to := Vector2.ZERO if _arr == COLUMN else Vector2(-facing.y, facing.x) * o.x - facing * o.y
		if w.back > o.y:
			to += facing * (w.side - to).dot(facing)  # (still coming up: he eases across only, the way ahead is the trail's)
		var over := 0.0
		if stands and w.back <= o.y:
			var next: WarSquad = _members[i + 1] if i + 1 < _members.size() else null
			if own <= 0.0 and (next == null or (_walk[next] as Walk).back > float((_off[next] as Vector2).y) - 0.001):  # (he is back himself, and the one behind him has left the ground he crosses to)
				w.straight = 0.0
				over = minf(most, w.side.distance_to(to))
				w.way = w.side.direction_to(to)
				w.side = w.side.move_toward(to, over)
		elif w.straight > 0.0:
			w.straight -= own
		elif w.back >= o.y:
			over = minf(maxf(EASE * own, most - own), w.side.distance_to(to))
			w.side = w.side.move_toward(to, over)
		w.speed = Vector2(own, over).length() / delta if delta > 0.0 else 0.0
		w.home = is_equal_approx(w.back, o.y) and w.side.distance_squared_to(to) < 0.000001


## Crusade War 4 (A4): the block stands in column with its lead at `lead_` facing `face`, its trail laid straight behind it (beyond the map's edge, where it waits for its time).
func column_at(lead_: Vector2, face: Vector2) -> void:
	facing = face.normalized() if face != Vector2.ZERO else facing
	_lead = lead_
	_arr = COLUMN
	_near = false
	_near_in = 0.0
	_walk.clear()
	_dirty = true
	_rebuild()
	_seed_trail()


## The block stands at `lead_` facing `face` at once, abreast, every member's figures set on their slots (the deploy: placed, never walked).
func place_at(lead_: Vector2, face: Vector2) -> void:
	facing = face.normalized() if face != Vector2.ZERO else facing
	_lead = lead_
	_arr = ABREAST
	_walk.clear()
	_dirty = true
	_rebuild()
	_seed_trail()
	for m in _members:
		if m.in_battalion():
			m.snap(_anchor_of(m), _face_of(m))


## Members that routed or fell out leave; with one member left it is a plain squad.
func _cull() -> void:
	var t__ := BenchProf.begin()
	_cull__raw()
	BenchProf.add(&"bt:_cull", t__)


func _cull__raw() -> void:
	var gone: WarSquad = null  # (the common frame has none: nothing is built)
	for m in _members:
		if m.in_battalion() and (m.broken() or not m.any_alive()):
			gone = m
			break
	if gone != null:
		release(gone)
		_cull()  # (another may have left in the same frame)


## `sq` leaves the block (it routs, turns, is handed to a crew, or has none left): it acts as a plain squad under the order it had, and the others close up centred.
func release(sq: WarSquad) -> void:
	if not sq.in_battalion() or not _members.has(sq):
		return
	_leave_places()
	_plain(sq)
	sq.narrow(0)  # (it keeps no file limit of the block it left)
	_left.append(sq)
	var rest: Array[WarSquad] = []
	for m in _members:
		if m != sq:
			rest.append(m)
	_members = rest
	if _members.size() == 1 and not solo:  # the last one alone is a plain squad too (the block is only a name for the order now)
		_plain(_members[0])
		_off.clear()
		return
	_rebuild()


func _plain(sq: WarSquad) -> void:
	var was := sq.rank_points_now()  # (Crusade War 4: its ranks walk from where they stand in the block to their places as a squad of its own)
	var road: Trail = _trail.from(_lead, _back_of(sq), _side_of(sq)) if sq.shape() == WarFormation.Shape.COLUMN and sq.carries_ranks() else null
	sq.anchor = Callable()
	sq.face_with = Callable()
	sq.bears_banner = Callable()
	sq.shape_from = Callable()
	sq.column_trail = Callable()
	sq.column_back = Callable()
	sq.column_side = Callable()
	sq.column_straight = Callable()
	sq.dust_tail = true
	sq.solo_block = false
	_off.erase(sq)
	_walk.erase(sq)
	if road != null:
		sq.take_road(road, true)  # (it marches on in column along the road it was on)
	sq.reslot()
	sq.walk_from(was)


## Every member back to a plain squad (teardown: the Callables on the squads capture this battalion).
func dissolve() -> void:
	for m in _members:
		_plain(m)
	_off.clear()
	_members = []


## The squads that left since the last call (the list is cleared).
func take_left() -> Array[WarSquad]:
	if _left.is_empty():
		return _left  # (the usual frame: nothing to hand over, nothing allocated)
	var out := _left
	_left = []
	return out


## Whether `sq` is one of the block now.
func has(sq: WarSquad) -> bool:
	return _members.has(sq) and sq.in_battalion()


## The fighters alive in the block.
func alive() -> int:
	var n := 0
	for m in _members:
		n += m.living()
	return n


## The whole block on the field: its fighters and the ranks standing behind them (what "is the block gone" asks).
func alive_count() -> int:
	var n := 0
	for m in _members:
		n += m.alive_count()
	return n


## Whether anybody of the block lives (alive_count() > 0).
func any_alive() -> bool:
	for m in _members:
		if m.any_alive():
			return true
	return false


## The mean of the living of the block, each member's own middle weighted by its figures and ranks (Vector2.ZERO when none).
func centre() -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for m in _members:
		var k := m.alive_count()
		if k > 0:
			sum += m.centre() * float(k)
			n += k
	return sum / float(n) if n > 0 else Vector2.ZERO


## The figure that carries the block's banner: the first slot of the middle member abreast, of the first member in column; null when the block is too small or broken.
func banner_carrier() -> Person:
	if _members.is_empty() or solo:  # (a column of one squad carries its own: WarSquad.banner_carrier)
		return null
	var n := 0
	for o in _members:
		n += o.living()
		if n >= WarSquad.BANNER_MIN:
			break  # (the banners ask at every frame: enough of them is all they want to know)
	if n < WarSquad.BANNER_MIN:
		return null
	var m: WarSquad = _members[0] if _arr == COLUMN else _members[_members.size() / 2]
	var p := m.front_figure()
	if p != null:
		return p
	for o in _members:
		p = o.front_figure()
		if p != null:
			return p
	return null


## Whether member `sq`'s front man is the one banner_carrier() asks first (Crusade War 4 A6: he never rests).
func _bears(sq: WarSquad) -> bool:
	if _members.is_empty() or solo:
		return false
	return sq == (_members[0] if _arr == COLUMN else _members[_members.size() / 2])


## Where member `sq` stands relative to the block's lead for the arrangement now (x across, y back).
func offset_of(sq: WarSquad) -> Vector2:
	return _off.get(sq, Vector2.ZERO)


## How far behind the block's lead (along the trail) member `sq`'s front rank stands in column.
func _back_of(sq: WarSquad) -> float:
	var t__ := BenchProf.begin()
	BenchProf.tally(&"n:bt:_back_of", 1)
	var r__: float = _back_of__raw(sq)
	BenchProf.add(&"bt:_back_of", t__)
	return r__


func _back_of__raw(sq: WarSquad) -> float:
	var w: Walk = _walk.get(sq)
	return float((_off.get(sq, Vector2.ZERO) as Vector2).y) if w == null or w.home else w.back


## How far off the trail (in the world) he stands while he is on his way to his place in the column.
func _side_of(sq: WarSquad) -> Vector2:
	var w: Walk = _walk.get(sq)
	return Vector2.ZERO if w == null or w.home else w.side


func _anchor_of(sq: WarSquad) -> Vector2:
	var t__ := BenchProf.begin()
	BenchProf.tally(&"n:bt:_anchor_of", 1)
	var r__: Vector2 = _anchor_of__raw(sq)
	BenchProf.add(&"bt:_anchor_of", t__)
	return r__


func _anchor_of__raw(sq: WarSquad) -> Vector2:
	var w: Walk = _walk.get(sq)
	if w != null and not w.home:
		return _on_trail(w.back) + w.side
	var o: Vector2 = _off.get(sq, Vector2.ZERO)
	if _arr == COLUMN:
		return _on_trail(o.y)
	return _lead + Vector2(-facing.y, facing.x) * o.x - facing * o.y


## A member's facing: the block's, or in column the way the trail runs where he stands, swung round its bends at SWING_RUN.
func _face_of(sq: WarSquad) -> Vector2:
	var t__ := BenchProf.begin()
	BenchProf.tally(&"n:bt:_face_of", 1)
	var r__: Vector2 = _face_of__raw(sq)
	BenchProf.add(&"bt:_face_of", t__)
	return r__


func _face_of__raw(sq: WarSquad) -> Vector2:
	var w: Walk = _walk.get(sq)
	if w != null and w.face != Vector2.ZERO:
		return w.face
	return _trail_face(sq)


## Each member whose facing the trail sets turns toward the way it runs where he stands, his farthest figure's slot at SWING_RUN at most. One who comes to his place abreast still
## turning goes on at that pace until he faces as the block does (I2 fix 1: dropped at once, he swung the rest of the way in one frame), and only then follows the block's facing as before.
func _swing_faces(delta: float) -> void:
	var t__ := BenchProf.begin()
	_swing_faces__raw(delta)
	BenchProf.add(&"bt:_swing_faces", t__)


func _swing_faces__raw(delta: float) -> void:
	for m in _members:
		var w: Walk = _walk.get(m)
		if w == null:
			continue
		if _arr != COLUMN and m.carries_ranks() and m.shape() != WarFormation.Shape.COLUMN:
			if w.face != Vector2.ZERO:  # (he has taken the line's shape: from now on he faces as the block does, still coming up or not, and his men walk to their places in it. As a stiff body he swung round every bend of the trail)
				var stood := m.turn_begin()
				w.face = Vector2.ZERO
				m.follow_block()
				m.turn_walk(stood, m.lead(), 0.0, true)
			continue
		var home := _arr != COLUMN and _back_of(m) <= 0.0  # (in his place abreast: the block's facing is his)
		if w.face == Vector2.ZERO:
			if not home:
				w.face = _trail_face(m)  # (just come to the trail: he takes its way at once, as before)
			continue
		var to := facing if home else _trail_face(m)
		var turn := w.face.angle_to(to)
		var most := SWING_RUN / maxf(m.front_reach(), 0.01) * delta
		if absf(turn) <= most:
			w.face = Vector2.ZERO if home else to
		else:
			w.face = w.face.rotated(signf(turn) * most).normalized()


## The way the trail runs where a member stands (the block's facing for one in his place abreast; coming up, eased toward it over FACE_OVER).
func _trail_face(sq: WarSquad) -> Vector2:
	var t__ := BenchProf.begin()
	BenchProf.tally(&"n:bt:_trail_face", 1)
	var r__: Vector2 = _trail_face__raw(sq)
	BenchProf.add(&"bt:_trail_face", t__)
	return r__


func _trail_face__raw(sq: WarSquad) -> Vector2:
	var back := _back_of(sq)
	var lines := _arr != COLUMN  # (he stands in the line, or turns to it as he comes up)
	if lines and sq.carries_ranks():
		if sq.shape() != WarFormation.Shape.COLUMN:
			return facing
		lines = false  # (he has yet to take the line's shape, and goes in column so long)
	if lines and back <= 0.0:
		return facing
	var ahead := _on_trail(maxf(back - 0.5, 0.0))
	var behind := _on_trail(back + 0.5)
	var d := ahead - behind
	if d.length_squared() <= 0.0001:
		return facing
	if lines and back < FACE_OVER:
		return facing.rotated(facing.angle_to(d) * back / FACE_OVER)
	return d.normalized()


## The point of the trail `back` units behind the lead (the lead itself for 0; the oldest point when the trail is shorter).
func trail_point(back: float) -> Vector2:
	return _on_trail(back)


## The points of the trail at each of `backs` (units behind the lead, ascending).
func trail_points(backs: PackedFloat32Array) -> PackedVector2Array:
	var t__ := BenchProf.begin()
	var r__: PackedVector2Array = trail_points__raw(backs)
	BenchProf.add(&"bt:trail_points", t__)
	return r__


func trail_points__raw(backs: PackedFloat32Array) -> PackedVector2Array:
	return _trail.points(_lead, backs)


## How far behind the lead the trail runs straight now (units): a column no deeper than this moves as a rigid rod behind the lead.
func straight_back() -> float:
	return _trail.straight()


func _on_trail(back: float) -> Vector2:
	var t__ := BenchProf.begin()
	var r__: Vector2 = _on_trail__raw(back)
	BenchProf.add(&"bt:_on_trail", t__)
	return r__


func _on_trail__raw(back: float) -> Vector2:
	return _trail.at(_lead, back)


## The trail laid straight behind the lead along the facing.
func _seed_trail() -> void:
	_trail.lay(_lead, facing)


func _shape() -> int:
	return WarFormation.Shape.COLUMN if _arr == COLUMN else WarFormation.Shape.LINE


## The offsets again, from the members' units and starting sizes (when the members or the arrangement change).
func _rebuild() -> void:
	_dirty = false
	var units := PackedStringArray()
	var ns := PackedInt32Array()
	var rk := PackedInt32Array()
	for m in _members:
		units.append(m.unit())
		ns.append(m.started())
		rk.append(m.started_ranks())
	var offs := offsets(units, ns, _arr, rk, max_files)
	_off.clear()
	for i in _members.size():
		_off[_members[i]] = offs[i]
		var w: Walk = _walk.get(_members[i])
		if w == null:
			w = Walk.new()
			w.back = offs[i].y
			_walk[_members[i]] = w
		elif _arr == COLUMN and not w.home and w.back <= 0.0:  # (a column forming: he goes straight on until his own last man has cleared the line the block stood in)
			w.straight = WarFormation.extent_ranked(units[i], WarFormation.Shape.COLUMN, ns[i], rk[i], true, max_files).y
		if _arr == ABREAST:  # (CW3-7: where the member stands in the line, for the banner of a line that breaks; across runs from the block's left to its right)
			_members[i].block_place = "left" if i == 0 else ("right" if i == _members.size() - 1 else "centre")
	if _arr == COLUMN and not _members.is_empty():
		var last := _members.size() - 1
		_length = offs[last].y + WarFormation.extent_ranked(units[last], WarFormation.Shape.COLUMN, ns[last], rk[last], true, max_files).y
	_tails()


## In column only the last member kicks up dust (one trail behind the block); abreast every member does.
func _tails() -> void:
	for i in _members.size():
		_members[i].dust_tail = _arr != COLUMN or i == _members.size() - 1
