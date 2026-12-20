class_name WarSquad
extends RefCounted
## One squad of the War Field (Crusade War spec 5.2-5.4, 11, CW12, CW24, CW28): director-owned Persons on one `side`, no town duties
## (post_group -1, no corps), an order, and formation slots round a lead point. It looks at its orders every LOOK seconds, staggered by
## its index, never per frame; each figure goes for the nearest foe of the other side within its sight, else takes its slot. No RNG.
##
## `spec` (the director fills it from WarUnits): {"tint": Color (optional), "members": [{"unit": "H1", "design": "crusader_footman",
## "n": 10, "role": ""|"bearer"|"priest"|"prophet"|"champion", "stats": WarUnits.stats(unit)}, ...]} -- stats keys health, blow,
## reach (0: melee), swing, pace, fearless, aura {} or {"r", "mult"}. The members stand rank by rank in the order given.

## PRESS (Crusade War 3, CW3-8): hold the lead where it is told (as HOLD does), formed as a line facing the foe, the front rank fighting from its slots: Halcyon's foot at contact with our line.
enum Order { MARCH, HOLD, CHARGE, SHOOT, GUARD, CREW, ROUT, PRESS }

## The two sides' numbers on Person.side.
const SIDE_OURS := 1
const SIDE_HALCYON := 2
const LOOK := 0.25
## How far a figure sees a foe, by order (a ranged figure sees its reach and a little over).
const SIGHT_MARCH := 6.0
const SIGHT_HOLD := 5.0
## A standing melee figure goes out at a shooter this near (a line shot at from beyond its blades answers, never stands and dies).
const SIGHT_SHOOTER := 9.0
const SIGHT_CHARGE := 60.0
const SIGHT_GUARD := 5.0
const SIGHT_CREW := 4.0
const FIGHT_SECONDS := 30.0
## A figure further from its squad's lead than this is a straggler (the figure mark, spec 10.1).
const STRAGGLE := 6.0
const AURA_R := 6.0
## A column forms a line facing the enemy when a foe is within FORM_RANGE of its middle, and goes back to column when none is within FORM_LEAVE.
const FORM_RANGE := 16.0
const FORM_LEAVE := 21.0
## How fast a formation wheels to a new facing (radians a second).
const TURN_RATE := 1.6
## A figure further than this from its slot hurries (runs) to it; a squad whose figures are further than HOLD_BACK_AT from their slots on average
## sets its lead's pace down to HOLD_BACK so the figures catch up (no blob drift).
const CATCH_UP := 0.8
const HOLD_BACK_AT := 0.5
const HOLD_BACK := 0.6
## A squad marching in step goes at this share of the pace its figures could each make: a column keeps its ranks, and a wave that arrives together hits harder than a straggling one.
const MARCH_STEP := 0.8
## The figures walk a little faster than the lead (they stop at their slots), so they close up on it without the lead waiting.
const FIGURE_STEP := 1.0
## How far ahead of its slot a marching figure aims (it stops within Person.GOAL_REACH of its post).
const MARCH_LEAD := 0.85
## A squad with this share of its living fled (panicked) breaks formation and scatters; it forms again when fewer than RALLY_SHARE are still fleeing.
const BREAK_SHARE := 0.5
const RALLY_SHARE := 0.2
const BREAK_MIN := 4
## A squad this size or more carries a banner at its front.
const BANNER_MIN := 5
## A block's figure this near its slot is held to it (_lock).
const LOCK_REACH := 1.0
## Crusade War 3 (spec 3.2, 3.3; CW3-4 to CW3-6): the leash of a front-rank fighter round his slot (ours, Halcyon's, a loose mob's), the lean of the ranks behind him that still strike (a spear over the shoulder),
## and how a pressed file bends back: BEND_PRESS foes within reach make it step back BEND_STEP a look, at most BEND_MAX, and ease forward the same way when the pressure goes.
const LEASH_OURS := 0.5
const LEASH_THEIRS := 0.8
const LEASH_LOOSE := 1.2
const REAR_LEAN := 0.25
## How long after a blow a rank behind the front remembers who struck him (CW3 fix wave).
const THREAT_MEMORY := 2.0
## A slot lock that moves a figure farther than this in one step set him down (Person.warps); a smaller pull is no jump.
const LOCK_JUMP := 0.3
## Paths started per frame by one squad (a look queues every figure's route; step() starts this many a frame, so a block's figures do not all path in one frame).
const SENDS_PER_STEP := 4
const BEND_PRESS := 2
const BEND_STEP := 0.3
const BEND_MAX := 1.2

var side := SIDE_HALCYON
var index := 0
var current_order := Order.HOLD
var target: Variant = Vector2.INF
## Which way the squad faces while it stands (a march faces its target).
var facing := Vector2.RIGHT
var bearer: Person
var priest: Person
var prophet: Person
var champion: Person
## A battalion pins its member squads to one block (Crusade War 2, CW2-2): `anchor` () -> Vector2 is where this squad's lead stands, `face_with` () -> Vector2
## its facing, `shape_from` () -> WarFormation.Shape the shape it takes. All empty (the default) is a plain squad, byte for byte what it was. The squad holds no
## reference to the battalion but these Callables (WarBattalion.release clears them).
var anchor := Callable()
var face_with := Callable()
var shape_from := Callable()
## Whether this squad's march kicks up a trail (a battalion's column does it at its tail only).
var dust_tail := true
## A Callable(p: Person) -> float some other holder's aura answers (the Prophet's, over every squad of ours); empty: none.
var extra_aura := Callable()
## A share of the blow a figure keeps (Callable(Person) -> float, at most 1.0): the wade and the climb of a position (Crusade War 2). Empty: none, nothing changes.
var blow_cut := Callable()
## A squad whose figures only work (a ram's crew): they never pick a foe, so nothing draws them off their charge.
var passive := false
## Crusade War 2: a squad whose figures are set down where they stand (the siege tower's load on the wall walk): its look only reaps the fallen and counts the fled; it never dresses
## ranks, picks a foe or sends a figure anywhere. False (the default) is every squad as it was.
var stationed := false
## Crusade War 3: a set-down squad (as `stationed`: no dress, no path, no slot sends, pace held at nothing) whose figures DO pick foes within their own sight from where they stand and
## shoot (ranged) or strike (WarWallWalk.DECK_REACH) without moving: the archers on the wall walk. False (the default) is every squad as it was.
var perched := false
## Crusade War 3 (CW3-3 to CW3-6): a squad that holds a shield line. Its front rank fights from its slots within a leash, the ranks that strike behind them lean no more than REAR_LEAN, every rank further
## back waits and steps up where a man falls (file by file), and a pressed file bends. Nobody chases. False (the default) is every squad as it was.
var hold_line := false
## Crusade War 3 (CW3-8): a loose mob (the flagellants) charges as one and fights at contact, tethered to its slots by LEASH_LOOSE. False (the default) is every squad as it was.
var loose := false
## How far a loose figure may go from his slot (LEASH_LOOSE; our brawlers, the flank guard, go out as far as the director says).
var loose_leash := LEASH_LOOSE
## Where this squad stands in its block, for the line-break banner ("left", "centre" or "right"; the block sets it when it forms, and it stays after the squad leaves).
var block_place := "centre"
## How often this squad's blows land before any aura (1.0 = a full blow; the director sets less for untrained militia).
var blow_base := 1.0
## A Callable(foe: Person) -> int ranking the foes a figure may pick: a lower rank is taken first, however far (the militia leave the ram's crew for last, the
## veterans take them first); empty: the nearest foe, as before.
var prefer := Callable()
## A rank at or above this is never chosen (the foe is skipped altogether, not merely taken last).
const SKIP_RANK := 99

var _d: MissionDirector
var _members: Array[Person] = []
var _blow := {}
var _role := {}
var _unit := {}
var _sight := {}
var _auras: Array = []
var _lead := Vector2.ZERO
## The way the figures are lined up front to back when the whole squad takes new slots (a change of shape).
var _dir_for_sort := Vector2.ZERO
var _look_in := 0.0
var _scratch: Array[Person] = []  # _threats' answer (one array, cleared each call: read it before the next call)
var _send_to: Array = []  # [[Person, Vector2, hurried]] routes waiting to start (_queue_send)
var _send_at := {}  # Person -> its row in _send_to
var _fled := 0
## The formation: the squad's unit (its slot style), the shape now, the slots of that shape for the template size, and the slot index each figure holds.
var _unit0 := ""


## The unit code the squad was made from (its slot style): "H1".."H5", "F1".."F4".
func unit() -> String:
	return _unit0
var _shape := WarFormation.Shape.LINE
var _tmpl := PackedVector2Array()
var _tmpl_n := 0
## The file and the rank of every slot of the template (made when first asked for, after the template changes) and how far each file is bent back now (CW3-6).
var _files := PackedInt32Array()
var _ranks := PackedInt32Array()
var _indexed := false
var _bend := {}
var _slot_of := {}
## Whether a foe is near enough that the squad stands as a line (with a margin back to column), and the way to the nearest foe (ZERO: none seen).
var _formed := false
var _foe_dir := Vector2.ZERO
## The lead's pace share while figures straggle behind their slots.
var _pace_scale := 1.0
## Crusade War 3 (CW3-1, CW3-2): how fast the lead moved last frame (a guard's or crew's lead is its thing, so it is measured), and, for a battalion's member, the block's march
## speed (-1: not set, the squad's own). The figures' speed caps are made from them at each look.
var _lead_speed := 0.0
var _block_march := -1.0
## A broken squad (its fled over BREAK_SHARE) runs for `rout_to` (INF: away from its facing) until it rallies; the order it had waits here.
var rout_to := Vector2.INF
var _broken := false
var _saved_order := Order.HOLD
var _saved_target: Variant = Vector2.INF
var _fallen: Array[Dictionary] = []
var _started := 0
## The rng that seeds each figure's own (the director's; null: the crowd's own stream).
var _seeds: RandomNumberGenerator
var _reach0 := {}
## Crusade War 3 (CW3-27, Task 8): a named veteran of ours (Person -> his id in the town's list), and the kills the figures have made. A figure keeps the number of the template slot he was made in
## (`_k_of`), the key his kills are tallied under, so a figure that has fallen still has his count. `_on` is what the last look saw: foe instance id -> {"foe", "k"} (the lowest slot of the figures that
## were on him); at the next look a foe that is dead is credited to that figure. `kill_ledger` (shared by the director over all our squads) keeps a foe from being credited twice.
var named := {}
var kill_ledger := {}
var _k_of := {}
var _kills := {}
var _on := {}


## A squad of `spec` at `at` for `side`, in the order `index` (it looks at its orders every LOOK seconds, offset by its index); `marks`, when
## given, has the squad registered (the side ring and pennant, spec 10.1).
static func make(d: MissionDirector, side_: int, spec: Dictionary, at: Vector2, index_: int, marks: WarMarks = null, seeds: RandomNumberGenerator = null) -> WarSquad:
	var s := WarSquad.new()
	s._d = d
	s._seeds = seeds
	s.side = side_
	s.index = index_
	s.facing = Vector2.RIGHT if side_ == SIDE_HALCYON else Vector2.LEFT
	s._lead = at
	s._look_in = fposmod(float(index_) * 0.07, LOOK)
	var tint: Color = spec.get("tint", Color(0, 0, 0, 0))
	var total := 0
	for m in spec.members:
		total += int(m.n)
	s._unit0 = str(spec.members[0].unit) if not spec.members.is_empty() else ""
	s._shape = WarFormation.shape_for(s._unit0, false)
	s._tmpl_n = total
	s._tmpl = WarFormation.slots(s._unit0, s._shape, total)
	var k := 0
	for m in spec.members:
		for i in int(m.n):
			var p := s._spawn(m, tint, at + s._offset(k))
			if p != null:
				p.set_walk_phase(WarFormation.stagger(s._unit0, s._shape, total, k))  # a ripple down the ranks, not one stride
				s._slot_of[p] = k
				s._k_of[p] = k
				s._members.append(p)
			k += 1
	s._started = s._members.size()
	if marks != null:
		marks.add_squad(s)
	return s


func _spawn(m: Dictionary, tint: Color, at: Vector2) -> Person:
	var crowd := _d.crowd
	var spot := at
	if crowd._grid != null:
		var w := crowd._grid.nearest_walkable(at)
		if w != Vector2.INF:
			spot = w
	var p := crowd.add_soldier(spot, _seeds)
	var st: Dictionary = m.stats
	p.post_group = -1
	p.corps = Person.Corps.NONE
	p.side = side
	p.design_wanted = str(m.design)
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # no green fringe at the key's edge
	p.material = WarPalette.material()  # the one shared palette-key material (CW22): never one per figure
	p.tabard_tint = tint
	p.health = float(st.health)
	var reach := float(st.reach)
	p.fight_reach = reach if reach > 0.0 else Person.FIGHT_REACH
	p.fight_swing = float(st.swing)
	p.pace = float(st.pace)
	p.walk_speed = p._mind_speed()
	if bool(st.fearless):
		p.fearless_left = 1.0e9
	_blow[p] = float(st.blow)
	_role[p] = str(m.get("role", ""))
	_unit[p] = str(m.unit)
	_sight[p] = maxf(p.fight_reach + 2.0, SIGHT_MARCH) if p.fight_reach > 1.0 else SIGHT_MARCH
	match str(m.get("role", "")):
		"bearer":
			bearer = p
		"priest":
			priest = p
		"prophet":
			prophet = p
		"champion":
			champion = p
	var aura: Dictionary = st.get("aura", {})
	if not aura.is_empty():
		_auras.append([p, float(aura.r), float(aura.mult)])
	return p


## Set the squad's order: a point (Vector2), a thing with a ground_pos (a Person, the ram), or a Callable returning a point. A hold or a
## shoot stands at once where it is told; a march, a charge, a guard and a crew move the lead point on in step(). A broken squad keeps its flight
## and takes the order once it rallies.
func order(o: Order, at: Variant = Vector2.INF) -> void:
	if _broken and o != Order.ROUT:
		_saved_order = o
		_saved_target = at
		return
	current_order = o
	target = at
	if o == Order.HOLD or o == Order.SHOOT or o == Order.PRESS:
		var to := _point()
		_lead = to if to != Vector2.INF else centre()
	_look_in = 0.0


## The next look comes in `seconds` (a battalion staggers its members' looks over a few frames after a block-wide order, so their figures do not all path in one frame).
func delay_look(seconds: float) -> void:
	_look_in = maxf(seconds, 0.0)


## Where the order points now (INF for none): a point as it is, a thing's ground_pos, a Callable's answer.
func _point() -> Vector2:
	if target is Vector2:
		return target
	if target is Callable:
		var c: Callable = target
		return c.call() if c.is_valid() else Vector2.INF
	if typeof(target) == TYPE_OBJECT and is_instance_valid(target) and "ground_pos" in target:  # (a wrecked ram is freed: `is` on a freed instance is an error)
		return target.ground_pos
	return Vector2.INF


func step(delta: float) -> void:
	_advance(delta)
	if anchor.is_valid() or hold_line:  # (CW3-3: a shield line keeps its figures on their slots as a block does, so a blow's shove is made good at once)
		_lock(delta)
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK
		_look()
	_drain_sends()


## The lead point moves: along a march or a charge at the squad's slowest pace, to a guarded or crewed thing at once, else it stays. The formation wheels
## to face the foe once it stands as a line, else the way it marches.
func _advance(delta: float) -> void:
	if anchor.is_valid():  # a battalion's member: its lead and facing are the block's
		_lead = anchor.call()
		if face_with.is_valid():
			facing = face_with.call()
		return
	var to := _point()
	var want := Vector2.ZERO
	var moved := 0.0
	match current_order:
		Order.MARCH, Order.CHARGE:
			if to != Vector2.INF and _lead.distance_to(to) > 0.05:
				var v := (to - _lead)
				want = v.normalized()
				var speed := WarPace.lead_speed(_slowest(), _pace_scale, current_order, _rides(), v.length())
				moved = minf(speed * delta, v.length())
				_lead += want * moved
			_lead_speed = moved / delta if delta > 0.0 else 0.0
		Order.GUARD, Order.CREW:
			if to != Vector2.INF:
				moved = _lead.distance_to(to)
				_lead = to
			if delta > 0.0:
				_lead_speed = lerpf(_lead_speed, moved / delta, minf(1.0, 6.0 * delta))  # (the thing's own step, a little smoothed: it moves in its own frames)
		_:
			_lead_speed = 0.0
	if _shape != WarFormation.Shape.COLUMN and _foe_dir != Vector2.ZERO and (current_order == Order.MARCH or current_order == Order.CHARGE or current_order == Order.PRESS):
		want = _foe_dir
	if want != Vector2.ZERO:
		_turn(want, delta)


## A block's figure within one slot of its slot is pulled onto it (a lerp, then exactly): the block moves as one rectangle, no figure drifts about its post. A figure in melee
## contact, one that has broken or one the god holds is left to himself.
## Queue figure `p`'s route to `to` (a figure queued twice keeps his newest): started by _drain_sends a few a frame.
func _queue_send(p: Person, to: Vector2, hurried: bool) -> void:
	if _send_at.has(p):
		_send_to[_send_at[p]] = [p, to, hurried]
		return
	_send_at[p] = _send_to.size()
	_send_to.append([p, to, hurried])


## Start up to SENDS_PER_STEP queued routes (a figure that died since is skipped).
func _drain_sends() -> void:
	if _send_to.is_empty():
		return
	var n := mini(SENDS_PER_STEP, _send_to.size())
	for i in n:
		var row: Array = _send_to[i]
		var p: Person = row[0] if is_instance_valid(row[0]) else null
		if p != null and p.is_alive():
			p.send_to_post(row[1], false, bool(row[2]))
	_send_to = _send_to.slice(n)
	_send_at.clear()
	for i in _send_to.size():
		if is_instance_valid(_send_to[i][0]):
			_send_at[_send_to[i][0]] = i


## How many routes wait to be started (a test reads it).
func sends_waiting() -> int:
	return _send_to.size()


func _lock(delta: float) -> void:
	if current_order == Order.ROUT or _broken:
		return
	var k := minf(1.0, 14.0 * delta)
	for p in _members:
		if not is_instance_valid(p) or p.mind != Person.Mind.POST or p.is_down() or p.held_by_god() or not p.is_alive():
			continue
		var s: int = _slot_of.get(p, -1)
		if s < 0:
			continue
		var slot := _slot_world(s)
		var d := p.ground_pos.distance_to(slot)
		if d >= LOCK_REACH:
			continue
		p.ground_pos = slot if d < 0.06 else p.ground_pos.lerp(slot, k)
		if d > LOCK_JUMP:  # only a real jump is a warp: the audit still sees a locked figure's pace
			p.warps += 1
		p._sync_position()


## The facing wheels toward `want` at TURN_RATE.
func _turn(want: Vector2, delta: float) -> void:
	var diff := facing.angle_to(want)
	var step := clampf(diff, -TURN_RATE * delta, TURN_RATE * delta)
	facing = facing.rotated(step)


func _slowest() -> float:
	var pace := 99.0
	for p in _members:
		if is_instance_valid(p):
			pace = minf(pace, p.pace)
	return pace if pace < 99.0 else 1.0


## One look: reap the fallen, count the fled, pick the shape, dress the ranks, then each figure fights or takes its slot.
func _look() -> void:
	credit_kills()
	var live: Array[Person] = []
	for p in _members:
		if is_instance_valid(p) and p.is_alive():
			live.append(p)
		else:
			_fallen.append({"unit": _unit.get(p, ""), "role": _role.get(p, ""), "named_id": int(named.get(p, -1))})
	_members = live
	_fled = 0
	if _members.is_empty():
		return
	if stationed:
		for p in _members:
			if p.mind == Person.Mind.PANIC or p.mind == Person.Mind.FLEE or p.mind == Person.Mind.CONFUSED:
				_fled += 1
		return
	if perched:
		_look_perched()
		return
	var foes: Array[Person] = []
	var scan := _spread() + (SIGHT_CHARGE if current_order == Order.CHARGE else FORM_LEAVE)
	var at := centre()
	if current_order != Order.ROUT and _d != null and _d.crowd != null and _d.crowd._field != null:
		for e in _d.crowd._field.in_radius(at, scan):
			var q := e as Person
			if q != null and q.side != 0 and q.side != side and q.is_alive() and not q.inside and not q.is_down():
				foes.append(q)
	var active: Array[Person] = []
	for p in _members:
		if p.mind == Person.Mind.PANIC or p.mind == Person.Mind.FLEE or p.mind == Person.Mind.CONFUSED:
			_fled += 1  # (Discord's confusion counts as flight: half a death, until it wears off, spec 8)
			_cap(p, INF)
			_unleash(p)
			continue
		if p.is_down() or p.held_by_god() or p.whisper_held():
			_cap(p, INF)
			_unleash(p)
			continue  # a whisper's order (the attack order on a crusader foe) is the god's: the squad does not take him back
		active.append(p)
	_judge_break()
	_pick_shape(foes, at)
	_dress(active)
	_update_bend(active, foes)
	var behind := 0.0
	var n_ring := active.size()
	var k_ring := 0
	var march := march_speed()  # (CW3-2: the caps below are made from the squad's march speed, its lead's speed now and, for riders, its gallop)
	var gallop := WarPace.gallop_speed(_slowest(), _pace_scale) if _rides() else 0.0
	for p in active:
		p.blow_scale = aura(p)
		if current_order == Order.MARCH:
			if not is_equal_approx(float(p.pace_holds.get(get_instance_id(), 1.0)), FIGURE_STEP):
				p.hold_pace(get_instance_id(), FIGURE_STEP)  # the whole column steps at one pace, the lead's
		elif p.pace_holds.has(get_instance_id()):
			p.free_pace(get_instance_id())
		var slot := _slot_pos(p, k_ring, n_ring)
		k_ring += 1
		if current_order == Order.ROUT:
			_cap(p, WarPace.rout_speed(gallop if gallop > 0.0 else march))
			_unleash(p)
			_run(p, slot)
			continue
		behind += p.ground_pos.distance_to(slot)
		var blow: float = _blow.get(p, 0.0)
		var foe: Person = null
		var lash := _leash_for(p)  # (CW3-4: -1 for a figure that is not tethered; else how far from his slot he may go)
		if lash >= 0.0:
			p.leash = {"at": slot, "r": lash}
		elif not p.leash.is_empty():
			p.leash = {}
		if blow > 0.0 and not passive:
			if _may_engage(p, foes):
				foe = _nearest(p, foes, slot, lash + p.fight_reach if lash >= 0.0 else -1.0)
			elif hold_line:
				var threats := _threats(p, foes)  # (CW3 fix wave: a rank behind the front still strikes back at a foe at his own blade who came from behind or the flank, or who has just hit him)
				if not threats.is_empty():
					foe = _nearest(p, threats, slot, lash + p.fight_reach if lash >= 0.0 else -1.0)
		if foe != null:
			_note_on(p, foe)
			_cap(p, WarPace.dress_cap(gallop) if gallop > 0.0 else WarPace.contact_cap(march))
			if p.mind != Person.Mind.FIGHT or p.fight_target != foe:
				p.fight(foe, FIGHT_SECONDS, blow, Person.FightRule.TARGET_ONLY, maxf(_sight_for(p), SIGHT_SHOOTER if foe.fight_reach > 3.0 and p.fight_reach < 3.0 else 0.0))
			continue
		if p.mind == Person.Mind.FIGHT:
			p.stop_fighting()
		if gallop > 0.0:
			_cap(p, WarPace.dress_cap(gallop))
		elif current_order == Order.CREW:
			_cap(p, WarPace.crew_cap(_lead_speed, DummyEnemy.WALK_SPEED * p.pace, p.ground_pos.distance_to(_lead)))
		else:
			_cap(p, WarPace.dress_cap(_lead_speed, march, p.ground_pos.distance_to(slot)))
		var aim := slot + (facing * MARCH_LEAD if current_order == Order.MARCH else Vector2.ZERO)  # a figure stops short of its post: aim a step ahead of a moving slot
		var off := p.anchor.distance_to(aim)
		if p.mind != Person.Mind.POST or off > (0.15 if current_order == Order.MARCH else 0.6):
			var hurried: bool = current_order == Order.CHARGE or p.ground_pos.distance_to(slot) > CATCH_UP
			if p.mind == Person.Mind.POST and p.nudge_post(aim):  # (CW3-2: a slot that moved a little moves the route's last point; a new route starts at the cell behind him, and a figure no longer sprints to make that up)
				p.hurrying = hurried
			else:
				_queue_send(p, aim, hurried)
		if anchor.is_valid() and p.mind == Person.Mind.POST:
			p.stand_face = facing  # a block's figure stands on its spot facing the block's way, never shifting about
	_pace_scale = 1.0
	if not active.is_empty() and current_order == Order.MARCH:
		var mean := behind / float(active.size())
		if mean > HOLD_BACK_AT:  # the lead waits for the ranks to dress: down to HOLD_BACK of its pace at 0.8 units of mean slot error
			_pace_scale = lerpf(1.0, HOLD_BACK, clampf((mean - HOLD_BACK_AT) / 0.5, 0.0, 1.0))


## A perched squad's look: the figures stay where they were set down (pace held at nothing, no goal, no path) and each picks a foe within his own sight and shoots or strikes it.
func _look_perched() -> void:
	var id := get_instance_id()
	var at := centre()
	var far := 0.0
	var reach := 0.0
	for p in _members:
		far = maxf(far, p.ground_pos.distance_to(at))
		reach = maxf(reach, p.fight_reach)
	var foes: Array[Person] = []
	if _d != null and _d.crowd != null and _d.crowd._field != null:
		for e in _d.crowd._field.in_radius(at, far + reach + 1.0):
			var q := e as Person
			if q != null and q.side != 0 and q.side != side and q.is_alive() and not q.inside and not q.is_down():
				foes.append(q)
	for p in _members:
		if p.mind == Person.Mind.PANIC or p.mind == Person.Mind.FLEE or p.mind == Person.Mind.CONFUSED:
			_fled += 1
			continue
		if p.is_down() or p.held_by_god() or p.whisper_held():
			continue
		if not p.pace_holds.has(id):
			p.hold_pace(id, 0.0)
			p.post = p.ground_pos  # (a fight's end sends him back to his post: it is where he stands)
		p.blow_scale = aura(p)
		var blow: float = _blow.get(p, 0.0)
		var foe: Person = null
		if blow > 0.0 and not passive:
			foe = _nearest(p, foes)
		if foe != null:
			_note_on(p, foe)
			if p.mind != Person.Mind.FIGHT or p.fight_target != foe:
				p.fight(foe, FIGHT_SECONDS, blow, Person.FightRule.TARGET_ONLY, _sight_for(p))
			continue
		if p.mind == Person.Mind.FIGHT:
			p.stop_fighting()
		if p.mind != Person.Mind.HOLD:
			p.hold_ground()


## Notes that `p` is on `foe` at this look: the foe's credit, if he falls before the next look, goes to the lowest slot of the figures on him.
func _note_on(p: Person, foe: Person) -> void:
	var k: int = _k_of.get(p, -1)
	if k < 0:
		return
	var id := foe.get_instance_id()
	if not _on.has(id) or int(_on[id].k) > k:
		_on[id] = {"foe": foe, "k": k}


## Credits the foes the last look saw us on that are dead now (a freed foe is dead), each to the figure that was on him (the lower slot when two were), once over every squad of ours; then
## forgets them. An arrow counts the same: the archer was on the foe at the last look.
func credit_kills() -> void:
	for id: int in _on:
		var foe: Variant = _on[id].foe
		var dead: bool = not is_instance_valid(foe) or not (foe as Person).is_alive()
		if dead and not kill_ledger.has(id):
			kill_ledger[id] = true
			if not Person.blade_kills.has(id):
				continue  # (CW3 fix wave: a god's power, a stone or a bite felled him: no veteran's credit)
			var k := int(_on[id].k)
			_kills[k] = int(_kills.get(k, 0)) + 1
	_on.clear()


## How many foes `p` (of this squad, living or fallen) has brought down.
func kills_of(p: Person) -> int:
	return int(_kills.get(_k_of.get(p, -1), 0))


## The tally of every figure the squad was made with: [{"k": slot, "kills": n, "named_id": id or -1, "alive": bool}] (a fallen figure's too; its Person is not read after it is freed).
func tally() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p: Variant in _k_of:
		var alive := is_instance_valid(p) and (p as Person).is_alive()
		out.append({"k": int(_k_of[p]), "kills": int(_kills.get(_k_of[p], 0)), "named_id": int(named.get(p, -1)), "alive": alive})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.k) < int(b.k))
	return out


## A squad whose fled are BREAK_SHARE of its living breaks and runs; it forms again, under the order it had, once fewer than RALLY_SHARE are still fleeing.
func _judge_break() -> void:
	var n := _members.size()
	if not _broken:
		if n >= BREAK_MIN and float(_fled) >= float(n) * BREAK_SHARE and current_order != Order.GUARD and current_order != Order.CREW:
			_broken = true
			_saved_order = current_order
			_saved_target = target
			current_order = Order.ROUT
			target = Vector2.INF
			_formed = false
			_foe_dir = Vector2.ZERO
	elif float(_fled) < float(n) * RALLY_SHARE:
		_broken = false
		current_order = _saved_order
		target = _saved_target
		_slot_of.clear()
		_look_in = 0.0


## Figure `p` goes at most `v` a second from now on (INF: no cap); his walking pace follows at once.
func _cap(p: Person, v: float) -> void:
	if p.speed_cap != v:
		p.speed_cap = v
		p.refresh_pace()


func _run(p: Person, to: Vector2) -> void:
	if p.mind == Person.Mind.FIGHT:
		p.stop_fighting()
	if p.mind != Person.Mind.POST or p.anchor.distance_to(to) > 0.6:
		_queue_send(p, to, true)


## The shape the squad stands in now (a wedge unit is always a wedge): a line when a foe is within FORM_RANGE (FORM_LEAVE once formed), else a
## column on the march. A change of shape has the figures take their new slots front to back along the way they will face.
func _pick_shape(foes: Array[Person], at: Vector2) -> void:
	if current_order == Order.GUARD or current_order == Order.CREW or current_order == Order.ROUT:
		_foe_dir = Vector2.ZERO
		return
	var near := INF
	var near_pos := Vector2.INF
	for q in foes:
		var d := q.ground_pos.distance_to(at)
		if d < near:
			near = d
			near_pos = q.ground_pos
	_foe_dir = (near_pos - at).normalized() if near_pos != Vector2.INF and near <= FORM_LEAVE else Vector2.ZERO
	_formed = near <= (FORM_LEAVE if _formed else FORM_RANGE)
	var column := current_order == Order.MARCH and not _formed
	var want_shape: int = int(shape_from.call()) if shape_from.is_valid() else WarFormation.shape_for(_unit0, column)
	if want_shape != _shape:
		_shape = want_shape
		_tmpl_n = 0  # the slots of the new shape are made in _dress()
		_indexed = false
		_bend.clear()
		_slot_of.clear()
		var to := _point()
		_dir_for_sort = _foe_dir if _foe_dir != Vector2.ZERO else ((to - _lead).normalized() if current_order == Order.MARCH and to != Vector2.INF and to != _lead else facing)


## Dress the ranks: the figures keep the slot they hold; a hole (a death, a fled figure, a figure that has left) is filled from the rear, the
## figure of the highest slot taking the free slot nearest to him. A squad with no slots yet (a new shape) lines its figures up front to back
## along the way it will face.
func _dress(active: Array[Person]) -> void:
	var n := active.size()
	var size := maxi(maxi(_started, _members.size()), 1)
	if _tmpl_n != size or _tmpl.size() != size:
		if _tmpl_n == 0 or _tmpl.size() != size:
			_tmpl = WarFormation.slots(_unit0, _shape, size, in_battalion())
			_indexed = false
		_tmpl_n = size
	for pv: Variant in _slot_of.keys():  # (untyped: a crew the powers killed whole is freed before its squad dresses again)
		if not is_instance_valid(pv):
			_slot_of.erase(pv)
			continue
		if not active.has(pv):
			_slot_of.erase(pv)
	if _slot_of.is_empty() and n > 0:
		var dir := _dir_for_sort if _dir_for_sort != Vector2.ZERO else facing
		var across := Vector2(-dir.y, dir.x)
		var mid := centre()
		var order_: Array[Person] = active.duplicate()
		order_.sort_custom(func(a: Person, b: Person) -> bool:
			var da := (a.ground_pos - mid).dot(dir)
			var db := (b.ground_pos - mid).dot(dir)
			if absf(da - db) > 0.45:
				return da > db
			return absf((a.ground_pos - mid).dot(across)) < absf((b.ground_pos - mid).dot(across)))
		for i in n:
			_slot_of[order_[i]] = i
		return
	if hold_line:
		_dress_files(active, n)
		return
	var held := {}
	var pending: Array[Person] = []
	for p in active:
		var s: int = _slot_of.get(p, -1)
		if s >= 0 and s < n and not held.has(s):
			held[s] = true
		else:
			pending.append(p)
	if pending.is_empty():
		return
	pending.sort_custom(func(a: Person, b: Person) -> bool: return int(_slot_of.get(a, 1 << 20)) < int(_slot_of.get(b, 1 << 20)))
	for p in pending:
		var best := -1
		var best_d := INF
		for s in n:
			if held.has(s):
				continue
			var d := p.ground_pos.distance_squared_to(_slot_world(s))
			if d < best_d:
				best_d = d
				best = s
		if best >= 0:
			held[best] = true
			_slot_of[p] = best


func _sight_for(p: Person) -> float:
	if perched:
		return p.fight_reach + 0.5 if p.fight_reach > 1.0 else WarWallWalk.DECK_REACH
	var base: float = _sight.get(p, SIGHT_MARCH)
	match current_order:
		Order.HOLD, Order.PRESS:
			return minf(base, maxf(SIGHT_HOLD, p.fight_reach + 0.5))
		Order.CHARGE:
			return SIGHT_CHARGE
		Order.SHOOT:
			return p.fight_reach + 0.5 if p.fight_reach > 1.0 else SIGHT_HOLD
		Order.GUARD:
			return SIGHT_GUARD
		Order.CREW:
			return SIGHT_CREW
	return base


## Whether figure `p` may go for a foe now: in a line the front rank fights and the ranks behind hold their slots (unless a foe is at his own blade), a
## loose unit and a shooting line all fight, and a guard, a crew or a march in column fight as ever.
func _may_engage(p: Person, foes: Array[Person]) -> bool:
	if hold_line and current_order != Order.GUARD and current_order != Order.CREW:
		# CW3-3: the line's front rank fights, and so does a second rank that strikes over its shoulder (engage 2: spears and pikes, from the slot); every rank behind waits, whatever stands at its blade
		_index()
		var kk: int = _slot_of.get(p, 0)
		return kk >= 0 and kk < _ranks.size() and _ranks[kk] < int(WarFormation.style(_unit0).get("engage", 1))
	if _shape == WarFormation.Shape.COLUMN or current_order == Order.GUARD or current_order == Order.CREW or current_order == Order.CHARGE:
		return true
	var st := WarFormation.style(_unit0)
	if bool(st.get("all", false)):
		return true
	var k: int = _slot_of.get(p, 0)
	if WarFormation.rank_of(_unit0, _shape, _tmpl_n, k, in_battalion()) < int(st.get("engage", 1)):
		return true
	for q in foes:
		if is_instance_valid(q) and q.ground_pos.distance_squared_to(p.ground_pos) <= 2.6:
			return true
	return false


## The foes a rank that may not engage still answers (CW3 fix wave): one within his own reach who stands behind him or on his flank (more than 60 degrees off the squad's facing),
## or who struck him within the last two seconds.
func _threats(p: Person, foes: Array[Person]) -> Array[Person]:
	_scratch.clear()
	var reach := p.fight_reach + 0.6
	var reach2 := reach * reach
	var now: float = _d.crowd.clock() if _d != null and _d.crowd != null else 0.0
	var hitter: Person = null
	if p.struck_by != null and now - p.struck_at <= THREAT_MEMORY:
		hitter = p.struck_by.get_ref() as Person
	var at := p.ground_pos
	for q in foes:
		if not is_instance_valid(q):
			continue
		var off := q.ground_pos - at
		var d2 := off.length_squared()
		if d2 > reach2 or not q.is_alive():
			continue
		if q == hitter or off.dot(facing) < 0.5 * sqrt(d2):
			_scratch.append(q)
	return _scratch


## Where figure `p` (the `k`th of `n` active) stands now: a guard or a crew rings its charge, a broken squad's figure runs to its own scatter point, else the
## slot he holds in the formation.
func _slot_pos(p: Person, k: int, n: int) -> Vector2:
	match current_order:
		Order.GUARD, Order.CREW:
			var a := TAU * float(k) / float(maxi(n, 1))
			return _lead + Vector2.from_angle(a) * (1.5 if current_order == Order.GUARD else 1.2)
		Order.ROUT:
			var dest := rout_to if rout_to != Vector2.INF else _lead - facing * 40.0
			var j: int = _slot_of.get(p, k)
			return dest + Vector2.from_angle(float(j) * 2.399963) * (2.0 + float(j % 5) * 1.3)
	return _slot_world(_slot_of.get(p, k))


## Slot `s` of the template in the world: across the facing, back behind the front rank, round the lead point.
func _slot_world(s: int) -> Vector2:
	if s < 0 or s >= _tmpl.size():
		return _lead
	return _lead + _offset(s)


## The template slot `s` as an offset from the lead for the facing now.
func _offset(s: int) -> Vector2:
	if s < 0 or s >= _tmpl.size():
		return Vector2.ZERO
	var across := Vector2(-facing.y, facing.x)
	var back: float = _tmpl[s].y
	if not _bend.is_empty():
		_index()
		back += float(_bend.get(_files[s], 0.0))  # (CW3-6: a pressed file steps back, all its ranks together)
	return across * _tmpl[s].x - facing * back


func _nearest(p: Person, foes: Array[Person], slot := Vector2.INF, lim := -1.0) -> Person:
	var sight := _sight_for(p)
	var lim_sq := lim * lim
	var best: Person = null
	var best_d := sight * sight
	var best_rank := 1 << 30
	for q in foes:
		if not is_instance_valid(q) or not q.is_alive():
			continue
		var d := q.ground_pos.distance_squared_to(p.ground_pos)
		var reach_sq := sight * sight
		if current_order == Order.HOLD and q.fight_reach > 3.0 and p.fight_reach < 3.0:
			reach_sq = maxf(reach_sq, SIGHT_SHOOTER * SIGHT_SHOOTER)
		if d > reach_sq:
			continue
		if lim >= 0.0 and q.ground_pos.distance_squared_to(slot) > lim_sq:
			continue  # (CW3-4: a leashed figure takes only a foe within reach of his slot's leash, whatever else he sees)
		var rank := int(prefer.call(q)) if prefer.is_valid() else 0
		if rank >= SKIP_RANK:
			continue
		if rank < best_rank or (rank == best_rank and d <= best_d):
			best_rank = rank
			best_d = d
			best = q
	return best


## The file and the rank of every slot of the template now (made when the template changes).
func _index() -> void:
	if _indexed and _files.size() == _tmpl.size():
		return
	var n := maxi(_tmpl_n, _tmpl.size())
	_files = WarFormation.files_of(_unit0, _shape, n, in_battalion())
	_ranks = WarFormation.ranks_of_slots(_unit0, _shape, n, in_battalion())
	_indexed = true


## How far from his slot figure `p` may go (CW3-4), or -1 for a figure that is not tethered: a loose mob's LEASH_LOOSE, a line's front rank its side's leash, the ranks behind it that strike REAR_LEAN.
func _leash_for(p: Person) -> float:
	if not (hold_line or loose) or current_order == Order.GUARD or current_order == Order.CREW or current_order == Order.ROUT:
		return -1.0
	if loose:
		return loose_leash
	_index()
	var k: int = _slot_of.get(p, 0)
	if k >= 0 and k < _ranks.size() and _ranks[k] > 0:
		return REAR_LEAN
	return LEASH_OURS if side == SIDE_OURS else LEASH_THEIRS


func _unleash(p: Person) -> void:
	if not p.leash.is_empty():
		p.leash = {}


## Dress a line file by file (CW3-5): the figure behind a gap in the same file steps up first (the file closes forward, every rank), then the figures that hold no place (a rank that has gone, a
## figure that has left) take the holes that remain, front rank first, the nearest to each. With none left behind, the line shortens from its ends (the template is centre-out).
func _dress_files(active: Array[Person], n: int) -> void:
	_index()
	var by_slot := {}
	var pending: Array[Person] = []
	for p in active:
		var k: int = _slot_of.get(p, -1)
		if k >= 0 and k < n and not by_slot.has(k):
			by_slot[k] = p
		else:
			pending.append(p)
	var per_file := {}
	for k in n:
		var f: int = _files[k] if k < _files.size() else 0
		if not per_file.has(f):
			per_file[f] = []
		(per_file[f] as Array).append(k)
	for f: int in per_file:
		var ks: Array = per_file[f]
		var figs: Array[Person] = []
		for k: int in ks:
			if by_slot.has(k):
				figs.append(by_slot[k])
		for i in ks.size():
			var k2: int = ks[i]
			if i < figs.size():
				by_slot[k2] = figs[i]
				_slot_of[figs[i]] = k2
			else:
				by_slot.erase(k2)
	for k in n:
		if by_slot.has(k) or pending.is_empty():
			continue
		var best := 0
		var best_d := INF
		var at := _slot_world(k)
		for i in pending.size():
			var d := pending[i].ground_pos.distance_squared_to(at)
			if d < best_d:
				best_d = d
				best = i
		var q: Person = pending[best]
		pending.remove_at(best)
		by_slot[k] = q
		_slot_of[q] = k


## A pressed file bends back, an eased one comes forward (CW3-6): each front-rank figure counts the foes within his reach (and a half step) at this look; BEND_PRESS of them step his file back
## BEND_STEP, fewer ease it forward BEND_STEP, between 0 and BEND_MAX. Only a standing line bends (a march, a charge, a rout straighten it).
func _update_bend(active: Array[Person], foes: Array[Person]) -> void:
	if not hold_line or _shape != WarFormation.Shape.LINE or (current_order != Order.HOLD and current_order != Order.PRESS) or foes.is_empty():
		if not _bend.is_empty():
			_bend.clear()
		return
	_index()
	var pressed := {}
	for p in active:
		var k: int = _slot_of.get(p, -1)
		if k < 0 or k >= _ranks.size() or _ranks[k] != 0:
			continue
		var near := 0
		var reach_sq := (p.fight_reach + 0.5) * (p.fight_reach + 0.5)
		for q in foes:
			if is_instance_valid(q) and q.ground_pos.distance_squared_to(p.ground_pos) <= reach_sq:
				near += 1
		pressed[_files[k]] = near >= BEND_PRESS
	var next := {}
	for f: int in pressed:
		var b: float = _bend.get(f, 0.0)
		b = minf(b + BEND_STEP, BEND_MAX) if bool(pressed[f]) else b - BEND_STEP
		if b > 0.001:
			next[f] = b
	_bend = next


## How far file `file` is bent back now (0: none).
func file_bend(file: int) -> float:
	return float(_bend.get(file, 0.0))


## Where this squad stands in its block: "left", "centre" or "right" (the banner of a broken line names it).
func place_in_block() -> String:
	return block_place


func _spread() -> float:
	return WarFormation.GAP_SPREAD * ceilf(sqrt(float(maxi(_members.size(), 1)))) * 1.5


## The shape the squad stands in now (WarFormation.Shape): a column on the march, a line facing the foe, the knights' wedge.
func shape() -> int:
	return _shape


## Whether a foe is near enough that the squad stands formed (as a line facing him).
func formed() -> bool:
	return _formed


## Whether the squad has broken and runs (its fled over BREAK_SHARE, until it rallies).
func broken() -> bool:
	return _broken


## Whether its unit rides (the knights' squad: a charge of hooves raises more dust).
func mounted() -> bool:
	return _unit0 == WarUnits.H4 or _unit0 == WarUnits.H10


## Whether its lead gallops on a charge (CW3-1): the riders and the Champion.
func _rides() -> bool:
	return mounted() or _unit0 == WarUnits.H9


## The squad's lead's speed on a march now (CW3-2): a block's member reads the block's.
func march_speed() -> float:
	if anchor.is_valid() and _block_march >= 0.0:
		return _block_march
	return WarPace.march_speed(_slowest(), _pace_scale)


## How fast the lead moved last frame.
func lead_speed_now() -> float:
	return _lead_speed


## A battalion tells its member how fast the block's lead moved this frame and what the block's march speed is.
func set_block_speeds(now: float, march: float) -> void:
	_lead_speed = now
	_block_march = march


## The rank (0: the front) of the slot `p` holds now; -1 for a figure with none (down, fled, held).
func rank_of(p: Person) -> int:
	if not _slot_of.has(p):
		return -1
	return WarFormation.rank_of(_unit0, _shape, _tmpl_n, int(_slot_of[p]), in_battalion())


## The ground point `p`'s slot is at (INF for a figure with none).
func slot_of(p: Person) -> Vector2:
	if not _slot_of.has(p):
		return Vector2.INF
	return _slot_world(int(_slot_of[p]))


## Where the squad's dust is kicked up (INF when it is not marching or charging): behind the last rank, so the trail follows the column.
func dust_point() -> Vector2:
	if not dust_tail or _broken or _members.is_empty() or (current_order != Order.MARCH and current_order != Order.CHARGE) or _lead.distance_to(_point() if _point() != Vector2.INF else _lead) <= 0.05:
		return Vector2.INF
	var depth := 0.0
	if not _tmpl.is_empty():
		depth = _tmpl[_tmpl.size() - 1].y
	return _lead - facing * (depth + 0.9)


## The figure that carries the squad's banner (the one in the first slot) when the squad is a body of BANNER_MIN or more on the march or in line; null else.
func banner_carrier() -> Person:
	if in_battalion() or _members.size() < BANNER_MIN:
		return null  # a battalion's block carries one banner (WarBattalion.banner_carrier)
	return front_figure()


## The figure in the first slot (a living one that is not down), or null while the squad is broken, guarding or crewing: the block's banner stands on him.
func front_figure() -> Person:
	if _broken or current_order == Order.GUARD or current_order == Order.CREW or current_order == Order.ROUT:
		return null
	var best: Person = null
	var best_s := 1 << 30
	for p in _members:
		if is_instance_valid(p) and p.is_alive() and not p.is_down():
			var k: int = _slot_of.get(p, 1 << 29)
			if k < best_s:
				best_s = k
				best = p
	return best


## The aura on figure `p` now: the best multiplier of a bearer or Prophet of this squad within AURA_R (their own stats), else
## `extra_aura`'s, else 1.0.
func aura(p: Person) -> float:
	var best := blow_base
	for a in _auras:
		var h: Person = a[0]
		if is_instance_valid(h) and h.is_alive() and h != p and h.ground_pos.distance_to(p.ground_pos) <= float(a[1]):
			best = maxf(best, float(a[2]))
	if extra_aura.is_valid():
		best = maxf(best, float(extra_aura.call(p)))
	if blow_cut.is_valid():
		best *= float(blow_cut.call(p))
	return best


## The blow figure `p` strikes with now: his unit's blow times his aura and the director's cut (what a fight of his would deal; CW3-20's deck melee uses it).
func blow_of(p: Person) -> float:
	return float(_blow.get(p, 0.0)) * aura(p)


## How many of the squad's living figures are fighting now (no list is built: the director counts engagement every look).
func fighting() -> int:
	var n := 0
	for p in _members:
		if is_instance_valid(p) and p.is_alive() and p.mind == Person.Mind.FIGHT:
			n += 1
	return n


func members() -> Array[Person]:
	var live: Array[Person] = []
	for p in _members:
		if is_instance_valid(p) and p.is_alive():
			live.append(p)
	return live


func alive() -> int:
	return members().size()


## How many were placed at the start.
func started() -> int:
	return _started


## The slots again, for a block (close) or a plain squad (its own gaps): the figures stand where the new slots are at once (a battalion forming or letting go).
func reslot() -> void:
	var size := maxi(maxi(_started, _members.size()), 1)
	_tmpl = WarFormation.slots(_unit0, _shape, size, in_battalion())
	_tmpl_n = size
	_indexed = false
	if in_battalion():
		for p in _members:
			if is_instance_valid(p) and p.is_alive() and p.mind != Person.Mind.FIGHT:
				var k: int = _slot_of.get(p, -1)
				if k >= 0:
					p.ground_pos = _slot_world(k)
					p.warps += 1
					p._sync_position()


## The squad stands at `lead_` facing `face` at once (the deploy places our blocks, it never walks them): every living figure is set on the slot it holds
## (the nearest walkable spot to it), at rest at his post.
func snap(lead_: Vector2, face: Vector2) -> void:
	_lead = lead_
	facing = face.normalized() if face != Vector2.ZERO else facing
	var grid: WalkGrid = _d.crowd._grid if _d != null and _d.crowd != null else null
	for p in _members:
		if not is_instance_valid(p) or not p.is_alive():
			continue
		var k: int = _slot_of.get(p, -1)
		if k < 0:
			continue
		var at := _slot_world(k)
		if grid != null:
			var w := grid.nearest_walkable(at)
			if w != Vector2.INF:
				at = w
		p.ground_pos = at
		p.warps += 1
		p._sync_position()
		p.anchor = at


## The reach of every figure gains `extra` over what it was made with (the hill's archers, spec 4.2): the sight follows it. 0 puts it back.
func set_reach_bonus(extra: float) -> void:
	for p in _members:
		if not is_instance_valid(p):
			continue
		if not _reach0.has(p):
			_reach0[p] = p.fight_reach
		p.fight_reach = float(_reach0[p]) + extra
		_sight[p] = maxf(p.fight_reach + 2.0, SIGHT_MARCH) if p.fight_reach > 1.0 else SIGHT_MARCH


## Whether a battalion holds this squad in its block.
func in_battalion() -> bool:
	return anchor.is_valid()


## What a battalion reads each frame (no array is built): the pace the slowest figure can make, the lead's pace share while figures straggle, the way to the
## nearest foe seen at the last look (ZERO: none), and how many are alive.
func slowest_pace() -> float:
	return _slowest()


func pace_scale() -> float:
	return _pace_scale


func foe_dir() -> Vector2:
	return _foe_dir


func living() -> int:
	var n := 0
	for p in _members:
		if is_instance_valid(p) and p.is_alive():
			n += 1
	return n


## The squad's centre: the mean of its living (Vector2.ZERO when none).
func centre() -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for p in _members:
		if is_instance_valid(p) and p.is_alive():
			sum += p.ground_pos
			n += 1
	return sum / float(n) if n > 0 else Vector2.ZERO


## Where the squad means to be (the lead point), so a mark can sit there before the figures have gathered.
func lead() -> Vector2:
	return _lead


## How many of its figures were running scared at the last look.
func fled() -> int:
	return _fled


## `n` living figures with no role move to `other` (a ram's fresh crew sent from a footman squad): their blow, unit and sight go with them.
## The figures handed over, fewer than `n` when the squad has fewer to spare; `skip` (a Callable(p) -> bool) names figures that are not to go.
func hand_to(other: WarSquad, n: int, skip := Callable()) -> Array[Person]:
	var out: Array[Person] = []
	var keep: Array[Person] = []
	for p in _members:
		var spared := skip.is_valid() and is_instance_valid(p) and bool(skip.call(p))  # (a figure the god holds takes no job)
		if out.size() < n and not spared and is_instance_valid(p) and p.is_alive() and str(_role.get(p, "")) == "":
			out.append(p)
		else:
			keep.append(p)
	_members = keep
	for p in out:
		other._members.append(p)
		other._blow[p] = _blow.get(p, 0.0)
		other._role[p] = ""
		other._unit[p] = _unit.get(p, "")
		other._sight[p] = _sight.get(p, SIGHT_MARCH)
		_blow.erase(p)
		_role.erase(p)
		_unit.erase(p)
		_sight.erase(p)
		_slot_of.erase(p)
	return out


## `list` leave the squad quietly: no fall is recorded for them (the load that climbs down the wall is not dead; a figure lifted off the wall goes back to a squad of the host).
func release_figures(list: Array) -> void:
	var keep: Array[Person] = []
	for p in _members:
		if list.has(p):
			if is_instance_valid(p):
				p.speed_cap = INF
				p.leash = {}
			_blow.erase(p)
			_role.erase(p)
			_unit.erase(p)
			_sight.erase(p)
			_slot_of.erase(p)
		else:
			keep.append(p)
	_members = keep


## Figures that have fallen since the last call, [{unit, role}], for the director's morale: the list is cleared.
func take_fallen() -> Array[Dictionary]:
	var out := _fallen
	_fallen = []
	return out


## Whether `p` is a straggler: away from the squad's lead by more than STRAGGLE (spec 10.1).
func straggler(p: Person) -> bool:
	return p.ground_pos.distance_to(_lead) > STRAGGLE


## The role of `p` in this squad ("", "bearer", "priest", "prophet" or "champion").
func role_of(p: Person) -> String:
	return str(_role.get(p, ""))


## The figures as placed, living or not (read only; the marks walk it without building an array).
func roster() -> Array[Person]:
	return _members
