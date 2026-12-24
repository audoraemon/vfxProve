class_name CubeBelievers
extends RefCounted
## The god's believers in the Cube (Cube Awaken §6.1, §6.4): a seated ring that chants, a reserve, and replacements that walk in from the
## open Believer Gate to an empty seat, up to `replace_group` together every `replace_gap` seconds while the reserve lasts and no soldier waits for them (CubeDirector.why_waiting()). Director-owned citizens: made through the
## crowd (Crowd._add_person, in `crowd.citizens`), held by an absolute compulsion at their seat (kneeling once there) so a power's fright does
## not move them -- but a damage power still kills them. In Plan nothing is replaced and the walkers stand still. No random number is drawn.

const MARK := Color(1.0, 0.86, 0.45)
const SEATED_AT := 0.45
const FOREVER := 1.0e9
const TOPUP := 5.0
const GAP_SLACK := 0.0001
## How often a walker's road to his seat is looked at (seconds).
const ROAD_LOOK := 0.5
## Where the believers of one group step out, about the gate's middle.
const STEP_OUT: Array[Vector2] = [Vector2.ZERO, Vector2(0.8, 0.0), Vector2(0.0, 0.8), Vector2(0.8, 0.8)]

## Believers still to come.
var reserve := 0
## Which Believer Gate (index into maze.believer_gates()) the replacements use.
var open_gate := 0

## The director, held weakly: it owns this object, and two RefCounteds holding each other are never freed.
var _dref: WeakRef
var _d: CubeDirector:
	get:
		return _dref.get_ref() as CubeDirector if _dref != null else null
## The Person kneeling at each seat, or null.
var _seat_of: Array = []
## Walkers on their way: [Person, seat index, seconds with no road to the seat, seconds since the road was last looked at].
var _walking: Array = []
var _timer := 0.0
## Believers made so far (their looks go round CubeChant.LOOKS).
var _made := 0
var _held := false


func setup(d: CubeDirector) -> CubeBelievers:
	_dref = weakref(d)
	reserve = d.chamber.reserve
	var seats := d.maze.seats()
	for i in seats.size():
		_seat_of.append(null)
	if d.crowd != null:
		for i in seats.size():
			var p := _make(seats[i])
			_grab(p, seats[i], true)
			_seat_of[i] = p
	return self


## The living believers kneeling on a seat.
func seated() -> Array[Person]:
	var out: Array[Person] = []
	for p in _seat_of:
		if _alive(p):
			out.append(p)
	return out


## The seats' kneelers for the art, by seat ([Person or null]).
func by_seat() -> Array:
	return _seat_of


func chanting() -> int:
	return seated().size()


## The living ones on their way to a seat.
func walkers() -> Array[Person]:
	var out: Array[Person] = []
	for w: Array in _walking:
		if _alive(w[0]):
			out.append(w[0])
	return out


func all() -> Array[Person]:
	var out := seated()
	out.append_array(walkers())
	return out


func owns(p: Person) -> bool:
	return all().has(p)


## One step. `held`: the Plan holds the night -- the timer stands still and the walkers stop where they are.
func step(dt: float, held: bool) -> void:
	if _d == null or _d.crowd == null:
		return
	var seats := _d.maze.seats()
	for i in seats.size():
		var p: Variant = _seat_of[i]
		if p == null:
			continue
		if _alive(p):
			_keep(p, seats[i], true)
		else:
			_seat_of[i] = null
	var still: Array = []
	for w: Array in _walking:
		var p: Variant = w[0]
		if not _alive(p):
			continue
		var at: Vector2 = seats[int(w[1])]
		if (p as Person).ground_pos.distance_to(at) < SEATED_AT:
			_seat_of[int(w[1])] = p
			_pace(p, false)
			_keep(p, at, true)
			continue
		_keep(p, at, false)
		_pace(p, held)
		if not held and _cut_off(w, at, dt):
			# No road to his seat for stuck_seconds: he leaves, his seat is free to claim again and he goes back to the reserve (no hidden loss).
			reserve += 1
			_d.crowd._field.kill(p, &"gone")
			continue
		still.append(w)
	_walking = still
	_held = held
	if held:
		return
	var seat := _free_seat()
	if seat < 0 or reserve <= 0:
		_timer = 0.0
		return
	_timer = minf(_timer + dt, _d.chamber.replace_gap)
	if _d.why_waiting() != "":
		return  # they wait inside (third review); the wait counts, so they come the moment the gate is clear
	if _timer >= _d.chamber.replace_gap - GAP_SLACK:
		_timer = 0.0
		for k in _d.chamber.replace_group:
			seat = _free_seat()
			if seat < 0 or reserve <= 0:
				break
			_replace(seat, k)


## Whether walker `w` has had no road to `at` for the chamber's stuck_seconds (the road is looked at every ROAD_LOOK seconds).
func _cut_off(w: Array, at: Vector2, dt: float) -> bool:
	w[3] = float(w[3]) + dt
	if float(w[3]) < ROAD_LOOK:
		return false
	var looked := float(w[3])
	w[3] = 0.0
	if _d._grid == null or _d._grid.reaches((w[0] as Person).ground_pos, at):
		w[2] = 0.0
		return false
	w[2] = float(w[2]) + looked
	return float(w[2]) >= _d.chamber.stuck_seconds - GAP_SLACK


## How many would come out next: the empty seats nobody walks to, at most a group and the reserve.
func waiting() -> int:
	var empty := 0
	for i in _seat_of.size():
		if not _alive(_seat_of[i]) and not _walking.any(func(w: Array) -> bool: return int(w[1]) == i):
			empty += 1
	return mini(mini(empty, _d.chamber.replace_group), maxi(reserve, 0))


## Seconds until they come out (the gate counted clear).
func next_in() -> float:
	return maxf(_d.chamber.replace_gap - _timer, 0.0)


## The next empty seat nobody walks to, or -1.
func _free_seat() -> int:
	for i in _seat_of.size():
		if _seat_of[i] == null and not _walking.any(func(w: Array) -> bool: return int(w[1]) == i):
			return i
	return -1


## One replacement for `seat`, the `nth` of his group: they step out side by side, not on one spot.
func _replace(seat: int, nth := 0) -> void:
	var gates := _d.maze.believer_gates()
	var to := _d.maze.seats()[seat]
	var order: Array[Vector2] = [gates[open_gate]]
	for k in gates.size():
		if k != open_gate:
			order.append(gates[k])
	var at := Vector2.INF
	for g in order:
		if _d._grid == null or _d._grid.reaches(g, to):
			at = g
			break
	if at == Vector2.INF:
		return  # no gate has a road to the seat: nobody is sent and the reserve is kept
	reserve -= 1
	var p := _make(_d.snap(at + STEP_OUT[nth % STEP_OUT.size()]))
	_grab(p, to, false)
	_walking.append([p, seat, 0.0, 0.0])


func _make(at: Vector2) -> Person:
	var p := _d.crowd._add_person(false, at)
	p.profile = CitizenProfile.new()
	p.profile.faith = CitizenProfile.Faith.BELIEVER  # the believer view counts the god's own chanters (Targeting.believers_in)
	_d.crowd.citizens.append(p)
	p.design_wanted = CubeChant.LOOKS[_made % CubeChant.LOOKS.size()]
	_made += 1
	CubeArt.dress(p, &"believer")
	return p


## A compulsion with no end, to `spot`: the believer goes there and stays; `kneel` once he is there.
func _grab(p: Person, spot: Vector2, kneel: bool) -> void:
	p.compel(spot, FOREVER, Person.WILL_ABSOLUTE, MARK, false, &"kneel" if kneel else &"")
	p.fearless_left = maxf(p.fearless_left, TOPUP)


## Keeps the hold on: a release (a power, a gate check) is taken up again, and fearlessness topped up.
func _keep(p: Person, spot: Vector2, kneel: bool) -> void:
	if p.mind != Person.Mind.COMPELLED or p.compel_will < Person.WILL_ABSOLUTE:
		_grab(p, spot, kneel)
	elif kneel and p.compel_pose != &"kneel":
		p.compel_pose = &"kneel"
	p.fearless_left = maxf(p.fearless_left, TOPUP)


func _pace(p: Person, held: bool) -> void:
	if held:
		p.hold_pace(get_instance_id(), 0.0)
	else:
		p.free_pace(get_instance_id())


static func _alive(p: Variant) -> bool:
	return p != null and is_instance_valid(p) and (p as Person).is_alive()
