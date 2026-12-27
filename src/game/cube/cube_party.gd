class_name CubeParty
extends RefCounted
## One of Halcyon's parties in the Cube (Cube Awaken §6.2, §6.3): an inquisitor and soldiers who come in at an entrance and march the maze. Since the
## first review (2026-12-24) a wave is several of them, one behind the other (CubeChamber.groups_at()); each is broken on its own.
## The inquisitor walks to the Lantern stone and, standing beside it for `light_seconds`, lights a counter-ritual (the tree stops growing while
## it burns; if he leaves, is frightened off or dies it goes out). The soldiers go to the clearing by the maze's own roads: one or two stand at
## the open Believer Gate and kill the replacements as they step in, the rest stand the ring and kill the chanting believers. A frightened
## inquisitor runs out along the road to the nearest entrance and leaves alive (the director's flee rule); calm again before he gets there, he
## marches again. With the last inquisitor of the wave gone the soldiers retreat to the nearest entrance;
## while another still walks they fight on. The party is ended when nobody is left in the maze.
## Cube roles, not town ones (§11): post_group -1, corps NONE, no guard job, no duty of the town takes them. No random number is drawn here:
## the spawn spots, the pace and every assignment are fixed (§3).

const BLOW := 0.5
const FIGHT_SECONDS := 20.0
## A blocker goes after a replacement no farther than this from the gate he stands at.
const CHASE := 7.0
## Within this of the stone the inquisitor is "beside it" to begin lighting; once he has begun he may stand a little off (BESIDE_STAY) without
## losing it, so a shuffle on the edge of the first circle does not restart the count.
const BESIDE := 1.8
const BESIDE_STAY := 2.4
## Within this of an entrance's spawn a man who is leaving is out.
const LEAVE_REACH := 2.0
## The ring the soldiers stand on round the tree, from the tree's middle, and the angles of its places (clear of the stone, south). A following group
## takes the places after the groups before it.
const RING_R := 3.4
const RING_ANGLES := [200.0, 340.0, 270.0, 160.0, 20.0, 110.0, 235.0, 305.0, 180.0, 0.0, 252.0, 288.0, 215.0, 325.0, 125.0, 55.0]
## A ring man goes for the chanters once he is within this of the tree (he marches, hurrying, until then).
const ENGAGE := 8.0
## The sideways spread of the party's places in the entrance lane (one apart).
const LANE_GAP := 1.0
## How often the orders are looked at, how often a road is looked at, and how many are sent again per step when the grid changed (the spike's 6).
const LOOK := 0.25
const ROAD_LOOK := 0.5
const REROUTE_PER_STEP := 6
## Distance run from where he stands when the flee rule is asked on its own.
const FLEE_RUN := 9.0
const GOLD := Color("e0b84a")

enum Role { BLOCK, RING, RETREAT }

var inquisitor: Person
var soldiers: Array[Person] = []
## Which group of its wave it is (0 = the first).
var group := 0

var _dref: WeakRef
var _d: CubeDirector:
	get:
		return _dref.get_ref() as CubeDirector if _dref != null else null
var _entrance := 0
## Its first soldier's place on the ring (RING_ANGLES), after the groups before it.
var _ring_from := 0
var _order: Array[Dictionary] = []
var _spawned := 0
var _clock := 0.0
var _marching := false
var _inq_gone := false
var _inq_fled := false
var _lit := false
var _light := 0.0
## Per member (instance id): {"role": Role, "k": int, "left": bool (gone from the maze), "dry": seconds with no road, "look": seconds since the road was looked at}.
var _job := {}
var _members: Array = []
var _look_in := 0.0
var _version := -1
var _dirty: Array = []


## Group `g` of wave number `n` (0-based; the chamber's schedule repeats): its first member is already at the entrance.
static func make(d: CubeDirector, n: int, g := 0) -> CubeParty:
	var p := CubeParty.new()
	p._dref = weakref(d)
	var groups := d.chamber.groups_at(n)
	var spec := groups[g]
	p.group = g
	for k in g:
		p._ring_from += int(groups[k].soldiers) - _blockers(int(groups[k].soldiers))
	p._entrance = int(spec.entrance)
	p._plan(int(spec.soldiers), bool(spec.bearer), bool(spec.breaker))
	p._version = d._grid.version if d._grid != null else -1
	p._spawn_due()
	return p


## How many of a group's soldiers stand at the open Believer Gate.
static func _blockers(soldiers_n: int) -> int:
	return 2 if soldiers_n >= 5 else 1


## The file: soldier, inquisitor, then the other soldiers. The lantern bearer is the group's first ring soldier; the stone-breaker the next
## one, or the first when the group has no bearer.
func _plan(soldiers_n: int, bearer: bool, breaker: bool) -> void:
	var blockers := _blockers(soldiers_n)
	var k := 0
	for i in soldiers_n + 1:
		if i == 1:
			_order.append({"who": "inquisitor"})
			continue
		var role := Role.BLOCK if k < blockers else Role.RING
		var kind: StringName = &""
		if role == Role.RING and bearer:
			kind = &"bearer"
			bearer = false
		elif role == Role.RING and breaker:
			kind = &"breaker"
			breaker = false
		_order.append({"who": "soldier", "role": role, "k": k + group if role == Role.BLOCK else _ring_from + k - blockers, "kind": kind})
		k += 1


# --- reads ---------------------------------------------------------------------------------------------------------------------

## Whether the counter-ritual burns.
func lit() -> bool:
	return _lit


## Seconds until it burns while he stands lighting it; -1 when nobody is lighting it (not beside the stone, or already lit).
func lighting_left() -> float:
	if _lit or not _lighting():
		return -1.0
	return maxf(_d.chamber.light_seconds - _light, 0.0)


## Seconds until the stone would burn, from the moment the inquisitor walks into the court: his walk to it and the lighting (second review: the
## stone's label and its red line show only now). -1 when he is not in the court, is not on his way (frightened, held, lured) or it burns.
func stone_in() -> float:
	var p := inquisitor
	if _lit or not _marching or not _here(p):
		return -1.0
	if _lighting():
		return lighting_left()
	if p.mind != Person.Mind.DUTY or p.held_by_god() or not _d.maze.court().has_point(p.ground_pos):
		return -1.0
	var walk := maxf(p.ground_pos.distance_to(_d.maze.stone_at()) - BESIDE, 0.0) / maxf(p.walk_speed, 0.1)
	return walk + _d.chamber.light_seconds


## Whether one of its soldiers could strike whoever steps out at `at`: within `reach`, still working (not walking out) and with his wits about him
## (not frightened, asleep, held or lured).
func guards(at: Vector2, reach: float) -> bool:
	for v in soldiers:
		if not _here(v):
			continue
		var p: Person = v
		if p.ground_pos.distance_to(at) > reach or p.held_by_god() or int((_job[p.get_instance_id()] as Dictionary).role) == Role.RETREAT:
			continue
		if not p.mind in [Person.Mind.PANIC, Person.Mind.FLEE, Person.Mind.ASLEEP]:
			return true
	return false


## Every member still in the maze and alive.
func members() -> Array[Person]:
	var out: Array[Person] = []
	for v in _members:
		if _here(v):
			out.append(v as Person)
	return out


func left() -> int:
	return members().size()


## All sent in, and none left in the maze: the inquisitor dead or out, the soldiers dead or out.
func ended() -> bool:
	return _spawned >= _order.size() and left() == 0


## Whether the inquisitor is on his feet and in the maze.
func inquisitor_here() -> bool:
	return _here(inquisitor)


## Whether the inquisitor is dead or out of the maze for good. A group wiped out at one blow is never stepped again, so the roster answers too.
func inquisitor_gone() -> bool:
	return _inq_gone or (_spawned > 1 and not inquisitor_here())


## Whether he ran out of an entrance (not killed).
func fled() -> bool:
	return _inq_fled


func is_member(p: Person) -> bool:
	return p != null and _job.has(p.get_instance_id())


# --- one step -------------------------------------------------------------------------------------------------------------------

func step(dt: float) -> void:
	var d := _d
	if d == null or d.crowd == null:
		return
	_clock += dt
	_spawn_due()
	_forget_the_freed()
	if _marching:
		_inquisitor()
		_light_step(dt)
		_look_in -= dt
		var force := false
		if d._grid != null and d._grid.version != _version:
			_version = d._grid.version
			_dirty = members()
			force = true
		var due := _look_in <= 0.0
		if due:
			_look_in = LOOK
		if due or force:
			_orders(force)
		_roads(dt)
	elif _spawned >= _order.size():
		_march()


## In the maze and in the party: alive, not out of an entrance, and not sick in bed (Blight sends a man home; the Cube has no house, so he is out of it).
func _here(v: Variant) -> bool:
	return v != null and is_instance_valid(v) and (v as Person).is_alive() and not (v as Person).home_sick and not bool((_job.get((v as Person).get_instance_id(), {}) as Dictionary).get("left", false))


func _forget_the_freed() -> void:
	var keep: Array[Person] = []
	for p in soldiers:
		if is_instance_valid(p):
			keep.append(p)
	soldiers = keep
	var live: Array = []
	for v in _members:
		if is_instance_valid(v):
			live.append(v)
	_members = live
	if inquisitor != null and not is_instance_valid(inquisitor):
		inquisitor = null
	if inquisitor == null and _spawned > 1:
		_inq_gone = true
	elif inquisitor != null and not _here(inquisitor):
		_inq_gone = true


## The members that are due at the entrance by now come in.
func _spawn_due() -> void:
	var d := _d
	while _spawned < _order.size() and _clock >= float(_spawned) * d.chamber.spawn_gap - 0.0001:
		_spawn(_order[_spawned], _spawned)
		_spawned += 1


func _spawn(spec: Dictionary, i: int) -> void:
	var d := _d
	var at := _lane_spot(i)
	var p: Person
	if spec.who == "inquisitor":
		p = d.crowd._add_person(false, at)
		d.crowd.citizens.append(p)
		p.profile = CitizenProfile.new()
		p.profile.role = CitizenProfile.Role.CLERGY
		p.answers_lure = true
		p.lure_reach = WillOWisp.LURE_REACH
		p.go_duty(at)
		inquisitor = p
		CubeArt.dress(p, &"inquisitor")
		_job[p.get_instance_id()] = {"role": -1, "k": 0, "left": false, "dry": 0.0, "look": 0.0}
	else:
		p = d.crowd.add_soldier(at)
		p.post_group = -1
		p.corps = Person.Corps.NONE
		p.tabard_tint = GOLD
		soldiers.append(p)
		CubeArt.dress(p, &"soldier")
		p.send_to_post(at, false, true)
		_job[p.get_instance_id()] = {"role": int(spec.role), "k": int(spec.k), "left": false, "dry": 0.0, "look": 0.0}
	p.pace = d.chamber.pace
	p.walk_speed = p._mind_speed()
	p.hold_pace(get_instance_id(), 0.0)  # they come in together: nobody walks on until the last one is in
	_members.append(p)
	for r in d.rules_on:
		r.on_spawn(p, spec.get("kind", &""), self)


## Where member `i` of the file stands at the entrance: a fixed row across the lane.
func _lane_spot(i: int) -> Vector2:
	var d := _d
	var base := d.maze.entrance_spawns()[_entrance]
	var off := (float(i) - float(_order.size() - 1) * 0.5) * LANE_GAP
	var side := d.maze.entrance_side(_entrance)
	var across := Vector2(off, 0.0) if side == &"north" or side == &"south" else Vector2(0.0, off)
	return d.snap(base + across)


func _march() -> void:
	_marching = true
	for p in members():
		p.free_pace(get_instance_id())
	_orders(true)


# --- orders ---------------------------------------------------------------------------------------------------------------------

func _orders(force: bool) -> void:
	if not _dirty.is_empty():
		# After a change of the roads: REROUTE_PER_STEP of them sent again each step.
		var take := mini(REROUTE_PER_STEP, _dirty.size())
		var now := _dirty.slice(0, take)
		_dirty = _dirty.slice(take)
		if not _dirty.is_empty():
			_look_in = 0.0
		for v in now:
			_order_one(v, true)
		return
	for p in members():
		_order_one(p, force)


func _order_one(p: Person, force: bool) -> void:
	if not _here(p):
		return
	if p == inquisitor:
		if force:
			_march_inquisitor()
	else:
		_soldier(p, force)


func _role_of(p: Person) -> int:
	return int((_job[p.get_instance_id()] as Dictionary).role)


## A soldier's work: out when his inquisitor is gone (or he is cut off), else the gate or the ring.
func _soldier(p: Person, force: bool) -> void:
	var d := _d
	var job: Dictionary = _job[p.get_instance_id()]
	if p.held_by_god() or (p.mind == Person.Mind.FIGHT and p._ordered):
		return  # the god's hand is on him (Mind Whisper's attack order too, a fight he was set on): it gives him back to what he was doing (his saved order) when it lifts
	if _inq_gone and int(job.role) != Role.RETREAT and d.wave_broken():
		job.role = Role.RETREAT
		force = true
	elif int(job.role) == Role.RETREAT and not job.has("exit"):
		force = true
	if int(job.role) == Role.RETREAT:
		if force or not job.has("exit"):
			job["exit"] = d.nearest_entrance(p.ground_pos)
		var out: Vector2 = job["exit"]
		if out == Vector2.INF:
			_leave(p)  # he reaches no entrance: nothing is left for him to do in the maze
			return
		if p.ground_pos.distance_to(out) <= LEAVE_REACH:
			_leave(p)
			return
		if force or p.mind != Person.Mind.POST or not p.anchor.is_equal_approx(out):
			p.send_to_post(out, false, true)
		return
	for r in d.rules_on:
		if r.order(p, self, force):
			return  # a chamber's rule has its own work for him
	var foe := _foe(p, int(job.role))
	if foe != null:
		if p.mind != Person.Mind.FIGHT or p.fight_target != foe:
			p.fight(foe, FIGHT_SECONDS, BLOW, Person.FightRule.TARGET_ONLY)
		return
	var spot := _spot(p)
	if force or p.mind != Person.Mind.POST or not p.anchor.is_equal_approx(spot) or not p.hurrying:
		p.send_to_post(spot, false, true)


## Where a working soldier stands: the open Believer Gate (a second blocker one step toward the tree), or his place on the ring.
func _spot(p: Person) -> Vector2:
	var d := _d
	var job: Dictionary = _job[p.get_instance_id()]
	if int(job.role) == Role.BLOCK:
		var gate := d.maze.believer_gates()[d.believers.open_gate]
		var toward := (d.maze.tree_at() - gate).normalized()
		return d.snap(gate + toward * 1.2 * float(job.k))
	var a := deg_to_rad(float(RING_ANGLES[int(job.k) % RING_ANGLES.size()]))
	return d.snap(d.maze.tree_at() + Vector2.RIGHT.rotated(a) * RING_R)


## Who he fights now, or null: a blocker, the nearest replacement near his gate; a ring man, the nearest chanting believer (else any
## believer still walking in).
func _foe(p: Person, role: int) -> Person:
	var d := _d
	if role == Role.BLOCK:
		var gate := d.maze.believer_gates()[d.believers.open_gate]
		return _nearest(d.believers.walkers(), p.ground_pos, gate, CHASE)
	if p.ground_pos.distance_to(d.maze.tree_at()) > ENGAGE:
		return null  # still marching: the fight is in the clearing
	var seated := _nearest(d.believers.seated(), p.ground_pos, Vector2.INF, INF)
	if seated != null:
		return seated
	return _nearest(d.believers.walkers(), p.ground_pos, Vector2.INF, INF)


## The one of `list` nearest `from` (within `reach` of `centre` when given), the earlier on a tie; null for none.
static func _nearest(list: Array[Person], from: Vector2, centre: Vector2, reach: float) -> Person:
	var best: Person = null
	var best_d := INF
	for q in list:
		if centre != Vector2.INF and q.ground_pos.distance_to(centre) > reach:
			continue
		var dd := q.ground_pos.distance_to(from)
		if dd < best_d - 0.0001:
			best_d = dd
			best = q
	return best


# --- the inquisitor ------------------------------------------------------------------------------------------------------------

## He marches to the stone; a fright turns him for the door, and when it wears off he marches again. Shut off from every door by a power's
## walls where the chamber's marchers wait at seals (the maze itself still has a road, as in _roads()), he stays and waits.
func _inquisitor() -> void:
	var p := inquisitor
	if not _here(p):
		return
	var d := _d
	var job: Dictionary = _job[p.get_instance_id()]
	if int(job.role) == Role.RETREAT:
		# Cut off from the stone: he is walking out (_roads), and is out at the door.
		var door: Vector2 = job.get("exit", Vector2.INF)
		if door == Vector2.INF or p.ground_pos.distance_to(door) <= LEAVE_REACH:
			_inq_fled = door != Vector2.INF
			_leave(p)
		return
	var frightened := p.mind == Person.Mind.PANIC or p.mind == Person.Mind.FLEE or (p.mind == Person.Mind.COMPELLED and p.is_running())
	if frightened:
		var out := d.nearest_entrance(p.ground_pos)  # two A* searches: only a frightened inquisitor needs them
		var shut := out == Vector2.INF and d.chamber.wait_at_seals and d.maze.road_to_court(p.ground_pos, d._raised_set())
		if not shut and (out == Vector2.INF or p.ground_pos.distance_to(out) <= LEAVE_REACH):
			_inq_fled = true
			_leave(p)
			return
		if p.mind == Person.Mind.FLEE and not p.has_goal():
			# The town's flight has no door here: the flee rule (the one authority, R6) says where the road out goes; "stay" holds him.
			var to := d.crowd.flee_point(p, p.ground_pos)
			if to.distance_to(p.ground_pos) > 0.05:
				p.set_goal(to)
		return
	if p.mind == Person.Mind.DUTY:
		if not p.has_goal() and p.ground_pos.distance_to(d.maze.stone_at()) > BESIDE * 0.6:
			_march_inquisitor()  # his road ran out short of the stone (a corner, a change of the grid): on again
		return
	if (p.mind == Person.Mind.CALM or p.mind == Person.Mind.RECOVER or p.mind == Person.Mind.OBSERVE) and not p.held_by_god():
		_march_inquisitor()


func _march_inquisitor() -> void:
	var p := inquisitor
	if _here(p) and p.can_take_duty():
		p.go_duty(_d.snap(_d.maze.stone_at()))


## Whether he stands lighting: beside the stone, calm and on his feet.
func _lighting() -> bool:
	var p := inquisitor
	if not _here(p) or not _marching:
		return false
	var reach := BESIDE_STAY if _light > 0.0 else BESIDE
	return p.ground_pos.distance_to(_d.maze.stone_at()) <= reach and p.mind == Person.Mind.DUTY and not p.held_by_god()


func _light_step(dt: float) -> void:
	if _lighting():
		_light += dt
		if not _lit and _light >= _d.chamber.light_seconds - 0.0001:
			_lit = true
			_d.stone_lit()
	else:
		_light = 0.0
		if _lit:
			_lit = false
			_d.stone_out()


# --- roads and leaving ---------------------------------------------------------------------------------------------------------

## A member with no road to where he is going for `stuck_seconds` leaves (§6.3): out by the nearest entrance if he has a road to one, else
## he is simply gone (he reaches nothing). Looked at every ROAD_LOOK. Where the chamber's marchers wait at seals (`wait_at_seals`), only a
## man the maze itself cuts off from the court counts: a power's wall he waits out.
func _roads(dt: float) -> void:
	var d := _d
	if d._grid == null:
		return
	for p in members():
		var job: Dictionary = _job[p.get_instance_id()]
		job.look = float(job.look) + dt
		if float(job.look) < ROAD_LOOK:
			continue
		var looked := float(job.look)
		job.look = 0.0
		if p.held_by_god():
			job.dry = 0.0
			continue
		var to := _goal_of(p, job)
		if to == Vector2.INF or d._grid.reaches(p.ground_pos, to) or (d.chamber.wait_at_seals and d.maze.road_to_court(p.ground_pos, d._raised_set())):
			job.dry = 0.0
			continue
		job.dry = float(job.dry) + looked
		if float(job.dry) < d.chamber.stuck_seconds - 0.0001:
			continue
		if d.nearest_entrance(p.ground_pos) == Vector2.INF:
			if p == inquisitor:
				_inq_gone = true
			_leave(p)
		elif p == inquisitor:
			_inq_gone = true
			_inq_fled = true
			job.exit = d.nearest_entrance(p.ground_pos)
			p.go_duty(job.exit)
			job.role = Role.RETREAT
			job.dry = 0.0
		else:
			job.role = Role.RETREAT
			job.dry = 0.0
			_soldier(p, true)


func _goal_of(p: Person, job: Dictionary) -> Vector2:
	if p == inquisitor:
		if not _inq_gone:
			return _d.maze.stone_at()
		var door := _d.nearest_entrance(p.ground_pos)
		return door if door != Vector2.INF else _d.maze.entrance_spawns()[0]
	if int(job.role) == Role.RETREAT:
		var out: Vector2 = job.get("exit", Vector2.INF)
		return out if out != Vector2.INF else _d.maze.entrance_spawns()[0]
	return _spot(p)


## The wave is broken: whoever is still in the maze slips away into the clouds (CubeChamber.rout_seconds after the last inquisitor).
func rout() -> void:
	for p in members():
		_leave(p)


## `p` is out of the Cube alive (an entrance reached): off the field, off the rosters.
func _leave(p: Person) -> void:
	var d := _d
	(_job[p.get_instance_id()] as Dictionary).left = true
	if p == inquisitor:
		_inq_gone = true
	if is_instance_valid(d.crowd._field):
		d.crowd._field.remove(p)
	d.crowd.citizens.erase(p)
	d.crowd.soldiers.erase(p)
	p.queue_free()
