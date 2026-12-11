class_name CubeBelievers
extends RefCounted
## The god's believers in the Cube (Cube Awaken §6.1, §6.4): a seated ring that chants, a reserve, and replacements that walk in from the
## open Believer Gate to an empty seat, one every `replace_gap` seconds while the reserve lasts. Director-owned citizens: made through the
## crowd (Crowd._add_person, in `crowd.citizens`), held by an absolute compulsion at their seat (kneeling once there) so a power's fright does
## not move them -- but a damage power still kills them. In Plan nothing is replaced and the walkers stand still. No random number is drawn.

const MARK := Color(1.0, 0.86, 0.45)
const SEATED_AT := 0.45
const FOREVER := 1.0e9
const TOPUP := 5.0
const GAP_SLACK := 0.0001

## Believers still to come.
var reserve := 0
## Which Believer Gate (index into maze.believer_gates()) the replacements use.
var open_gate := 0

var _d: CubeDirector
## The Person kneeling at each seat, or null.
var _seat_of: Array = []
## Walkers on their way: [Person, seat index].
var _walking: Array = []
var _timer := 0.0
var _held := false


func setup(d: CubeDirector) -> CubeBelievers:
	_d = d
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
		still.append(w)
	_walking = still
	_held = held
	if held:
		return
	var seat := _free_seat()
	if seat < 0 or reserve <= 0:
		_timer = 0.0
		return
	_timer += dt
	if _timer >= _d.chamber.replace_gap - GAP_SLACK:
		_timer = 0.0
		_replace(seat)


## The next empty seat nobody walks to, or -1.
func _free_seat() -> int:
	for i in _seat_of.size():
		if _seat_of[i] == null and not _walking.any(func(w: Array) -> bool: return int(w[1]) == i):
			return i
	return -1


func _replace(seat: int) -> void:
	var gates := _d.maze.believer_gates()
	var at := gates[open_gate]
	var to := _d.maze.seats()[seat]
	if _d._grid != null and not _d._grid.reaches(at, to):
		for g in gates:
			if _d._grid.reaches(g, to):
				at = g
				break
	reserve -= 1
	var p := _make(at)
	_grab(p, to, false)
	_walking.append([p, seat])


func _make(at: Vector2) -> Person:
	var p := _d.crowd._add_person(false, at)
	_d.crowd.citizens.append(p)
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
