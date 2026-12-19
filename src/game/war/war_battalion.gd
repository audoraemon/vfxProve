class_name WarBattalion
extends RefCounted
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
## How a block stands: its members one behind another, or side by side.
const COLUMN := 0
const ABREAST := 1
## Which (unit, role) pairs of the muster form blocks: Halcyon's line footmen, pikes and crossbows, our spears (our archers stand on the wall walk, CW3-16, and form no block). The loose mobs (flagellants, brawlers), the
## single figures, the crews, the guard, the knights and the veterans are never grouped.
const GROUPED := ["H1:line", "H2:hold", "H3:shoot", "F1:line"]

## A column follows its lead's trail: the lead drops a point every TRAIL_STEP of ground it covers (TRAIL_POINTS of them, a ring), and a member `back` units behind the lead stands
## where the trail is that far back, so the column bends round a corner as a snake does instead of swinging like a rod.
const TRAIL_STEP := 0.5
const TRAIL_POINTS := 128

## The way the block faces (the members take it); its lead is the middle of its front.
var facing := Vector2.RIGHT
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
var _trail := PackedVector2Array()
var _trail_head := 0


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
## the block's lead; in column, end to end, one gap back between the depths, the first at the front.
static func offsets(units: PackedStringArray, ns: PackedInt32Array, arrangement: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var count := units.size()
	if count == 0:
		return out
	if arrangement == COLUMN:
		var back := 0.0
		for i in count:
			out.append(Vector2(0.0, back))
			back += WarFormation.extent(units[i], WarFormation.Shape.COLUMN, ns[i], true).y + WarFormation.BLOCK_GAP_Y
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
	b._trail.resize(TRAIL_POINTS)
	b._rebuild()
	var sum := Vector2.ZERO
	var across := Vector2(-b.facing.y, b.facing.x)
	for m in b._members:
		var o: Vector2 = b._off[m]
		sum += m.lead() - across * o.x + b.facing * o.y
	b._lead = sum / float(maxi(b._members.size(), 1))
	b._seed_trail()
	for m in b._members:
		m.anchor = b._anchor_of.bind(m)
		m.face_with = b._face_of.bind(m)
		m.shape_from = b._shape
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
	if (o == WarSquad.Order.HOLD or o == WarSquad.Order.SHOOT or o == WarSquad.Order.PRESS) and not _members.is_empty() and _members[0].in_battalion():
		var to := _point()
		_lead = to if to != Vector2.INF else _lead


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


## Move the block: members that broke or died out leave, the arrangement follows the members' looks, the lead marches, the facing wheels.
func step(delta: float) -> void:
	_cull()
	if _members.size() < 2 or not _members[0].in_battalion():
		return
	var formed := false
	var foe := Vector2.ZERO
	var scale := 1.0
	var slowest := 99.0
	for m in _members:
		formed = formed or m.formed()
		if foe == Vector2.ZERO:
			foe = m.foe_dir()
		scale = minf(scale, m.pace_scale())
		slowest = minf(slowest, m.slowest_pace())
	var want_arr := COLUMN if _order == WarSquad.Order.MARCH and not formed else ABREAST
	if want_arr != _arr:
		_arr = want_arr
		_dirty = true
		if _arr == COLUMN:
			_seed_trail()  # a column forming stands in a straight line behind the lead, to follow him from there
	if _dirty:
		_rebuild()
	var want := Vector2.ZERO
	var moved := 0.0
	if _order == WarSquad.Order.MARCH or _order == WarSquad.Order.CHARGE:
		var to := _point()
		if to != Vector2.INF and _lead.distance_to(to) > 0.05:
			var v := to - _lead
			want = v.normalized()
			var speed := WarPace.lead_speed(slowest if slowest < 99.0 else 1.0, scale, _order, false, v.length())
			moved = minf(speed * delta, v.length())
			_lead += want * moved
			if _lead.distance_squared_to(_trail[_trail_head]) >= TRAIL_STEP * TRAIL_STEP:
				_trail_head = (_trail_head + 1) % TRAIL_POINTS
				_trail[_trail_head] = _lead
		if _arr != COLUMN and foe != Vector2.ZERO:
			want = foe
	elif _order == WarSquad.Order.PRESS and _arr != COLUMN and foe != Vector2.ZERO:
		want = foe  # (CW3-8: a block that presses wheels to face our line, so contact reads as two lines)
	var now := moved / delta if delta > 0.0 else 0.0  # (CW3-2: the members cap their figures' dressing and contact by the block's speed)
	var march := WarPace.march_speed(slowest if slowest < 99.0 else 1.0, scale)
	for m in _members:
		m.set_block_speeds(now, march)
	if want != Vector2.ZERO:
		var diff := facing.angle_to(want)
		facing = facing.rotated(clampf(diff, -WarSquad.TURN_RATE * delta, WarSquad.TURN_RATE * delta))


## The block stands at `lead_` facing `face` at once, abreast, every member's figures set on their slots (the deploy: placed, never walked).
func place_at(lead_: Vector2, face: Vector2) -> void:
	facing = face.normalized() if face != Vector2.ZERO else facing
	_lead = lead_
	_arr = ABREAST
	_dirty = true
	_rebuild()
	_seed_trail()
	for m in _members:
		if m.in_battalion():
			m.snap(_anchor_of(m), _face_of(m))


## Members that routed or fell out leave; with one member left it is a plain squad.
func _cull() -> void:
	var gone: WarSquad = null  # (the common frame has none: nothing is built)
	for m in _members:
		if m.in_battalion() and (m.broken() or m.living() == 0):
			gone = m
			break
	if gone != null:
		release(gone)
		_cull()  # (another may have left in the same frame)


## `sq` leaves the block (it routs, turns, is handed to a crew, or has none left): it acts as a plain squad under the order it had, and the others close up centred.
func release(sq: WarSquad) -> void:
	if not sq.in_battalion() or not _members.has(sq):
		return
	_plain(sq)
	_left.append(sq)
	var rest: Array[WarSquad] = []
	for m in _members:
		if m != sq:
			rest.append(m)
	_members = rest
	if _members.size() == 1:  # the last one alone is a plain squad too (the block is only a name for the order now)
		_plain(_members[0])
		_off.clear()
		return
	_rebuild()


func _plain(sq: WarSquad) -> void:
	sq.anchor = Callable()
	sq.face_with = Callable()
	sq.shape_from = Callable()
	sq.dust_tail = true
	_off.erase(sq)
	sq.reslot()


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


## The figures alive in the block.
func alive() -> int:
	var n := 0
	for m in _members:
		n += m.living()
	return n


## The mean of the living figures of the block (Vector2.ZERO when none).
func centre() -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for m in _members:
		var k := m.living()
		if k > 0:
			sum += m.centre() * float(k)
			n += k
	return sum / float(n) if n > 0 else Vector2.ZERO


## The figure that carries the block's banner: the first slot of the middle member abreast, of the first member in column; null when the block is too small or broken.
func banner_carrier() -> Person:
	if _members.is_empty() or alive() < WarSquad.BANNER_MIN:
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


## Where member `sq` stands relative to the block's lead for the arrangement now (x across, y back).
func offset_of(sq: WarSquad) -> Vector2:
	return _off.get(sq, Vector2.ZERO)


func _anchor_of(sq: WarSquad) -> Vector2:
	var o: Vector2 = _off.get(sq, Vector2.ZERO)
	if _arr == COLUMN:
		return _on_trail(o.y)
	return _lead + Vector2(-facing.y, facing.x) * o.x - facing * o.y


## A member's facing: the block's, or in column the way the trail runs where he stands.
func _face_of(sq: WarSquad) -> Vector2:
	if _arr != COLUMN:
		return facing
	var o: Vector2 = _off.get(sq, Vector2.ZERO)
	var ahead := _on_trail(maxf(o.y - 0.5, 0.0))
	var behind := _on_trail(o.y + 0.5)
	var d := ahead - behind
	return d.normalized() if d.length_squared() > 0.0001 else facing


## The point of the trail `back` units behind the lead (the lead itself for 0; the oldest point when the trail is shorter).
func _on_trail(back: float) -> Vector2:
	if back <= 0.0:
		return _lead
	var prev := _lead
	var left := back
	for i in TRAIL_POINTS:
		var q := _trail[posmod(_trail_head - i, TRAIL_POINTS)]
		var seg := prev.distance_to(q)
		if seg >= left:
			return prev.lerp(q, left / seg) if seg > 0.0001 else q
		left -= seg
		prev = q
	return prev


## The trail laid straight behind the lead along the facing (a column that has just formed has no past).
func _seed_trail() -> void:
	if _trail.size() != TRAIL_POINTS:
		_trail.resize(TRAIL_POINTS)
	_trail_head = TRAIL_POINTS - 1
	for i in TRAIL_POINTS:
		_trail[i] = _lead - facing * TRAIL_STEP * float(TRAIL_POINTS - 1 - i)


func _shape() -> int:
	return WarFormation.Shape.COLUMN if _arr == COLUMN else WarFormation.Shape.LINE


## The offsets again, from the members' units and starting sizes (when the members or the arrangement change).
func _rebuild() -> void:
	_dirty = false
	var units := PackedStringArray()
	var ns := PackedInt32Array()
	for m in _members:
		units.append(m.unit())
		ns.append(m.started())
	var offs := offsets(units, ns, _arr)
	_off.clear()
	for i in _members.size():
		_off[_members[i]] = offs[i]
		if _arr == ABREAST:  # (CW3-7: where the member stands in the line, for the banner of a line that breaks; across runs from the block's left to its right)
			_members[i].block_place = "left" if i == 0 else ("right" if i == _members.size() - 1 else "centre")
	_tails()


## In column only the last member kicks up dust (one trail behind the block); abreast every member does.
func _tails() -> void:
	for i in _members.size():
		_members[i].dust_tail = _arr != COLUMN or i == _members.size() - 1
