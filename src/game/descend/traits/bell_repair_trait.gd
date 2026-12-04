class_name BellRepairTrait
extends CivTrait
## Bell Under Repair (Civilization Traits §5.6): a scaffold on the bell tower. The bellkeeper takes three times as long to climb
## (use it), and two workers on the scaffold see across the town (lose to it).
## Gain: a keeper's climb still unfinished BELL_LATE seconds after it would have rung. Cost: a sign a worker witnessed that added suspicion.

## The climb takes this many times as long (8 s -> 24 s; God-Resistant 5 s -> 15 s).
const BELL_CLIMB := 3.0
## How far a worker on the scaffold sees a power or a death (Person.watch_sight).
const SCAFFOLD_SIGHT := 6.0
## Lay citizens put on the scaffold.
const WORKERS := 2
## A climb counts as slowed once it is still going this many seconds past what it would have taken.
const BELL_LATE := 10.0
## Seconds between two looks that keep the workers at their spots.
const TEND := 1.0
const WORKER_LABEL := "WORKER"
const SCAFFOLD_LABEL := "SCAFFOLD"
const COLOR := Color("e0b04a")
## How far outside the tower's footprint a worker stands.
const STAND_OFF := 0.9
## A worker this near his spot when the scaffold comes down goes down with it (the wish "Bring down the scaffold").
const SCAFFOLD_FALL := 1.5

var _crowd: Crowd
var _tower: Rect2
## The workers (untyped: one who leaves the town is freed, and a typed array would not hold a freed body).
var _workers: Array = []
var _spots: Array[Vector2] = []
## Where each worker stands (by instance id).
var _stand := {}
var _bell: BellNetwork
## The profile the trait multiplied (apply_profile()): a raised profile replaces it.
var _profile: ResponseProfile
## What a climb takes without the trait.
var _base := 0.0
## Seconds the present climb has gone on, and whether it has been counted.
var _since := 0.0
var _counted := false
var _last_delta := 0.0
var _tend_in := 0.0
## The scaffold has come down (ScaffoldWish): the climb is the town's own again and the workers are no longer posted.
var scaffold_down := false
## ScaffoldWish draws the SCAFFOLD tag in wish blue, so the trait's own stays hidden.
var hide_scaffold_tag := false


func apply_profile(profile: ResponseProfile) -> void:
	profile.bell_climb *= BELL_CLIMB


func setup(crowd: Crowd, _town: Town, director: MissionDirector, _rng: RandomNumberGenerator) -> void:
	_crowd = crowd
	_profile = crowd.profile
	_tower = City.current().landmark(&"bell_tower")
	_bell = crowd.bell
	if _bell != null:
		_base = _bell.climb / BELL_CLIMB
		_bell.rung.connect(_on_rung)
	if _tower.size == Vector2.ZERO:
		return
	_spots = [Vector2(_tower.position.x - STAND_OFF, _tower.end.y + STAND_OFF), Vector2(_tower.end.x + STAND_OFF, _tower.end.y + STAND_OFF)]
	for i in WORKERS:
		var spot := _walkable(_spots[i % _spots.size()])
		_spots[i % _spots.size()] = spot
		var p := _pick(director, spot)
		if p == null:
			break
		_post(p, spot)
		_workers.append(p)
		_stand[p.get_instance_id()] = spot


## The lay citizen nearest `at` that nobody holds and the trait has not taken, or null.
func _pick(director: MissionDirector, at: Vector2) -> Person:
	var keeper: Person = _bell.keeper if _bell != null else null
	var best: Person = null
	var best_d := INF
	for p in _crowd.citizens:
		if not is_instance_valid(p) or not p.is_alive() or p.inside or p.night_indoors or p == keeper or _workers.has(p):
			continue
		if p.profile == null or CitizenProfile.is_clergy(p.profile.role) or p.soldier:
			continue
		if p.profile.role in [CitizenProfile.Role.ENGINEER, CitizenProfile.Role.BELLKEEPER, CitizenProfile.Role.CHILD]:
			continue
		if director != null and director.reserved.has(p):
			continue
		if not p.can_take_duty():
			continue
		var d := p.ground_pos.distance_to(at)
		if d < best_d:
			best = p
			best_d = d
	return best


func _walkable(at: Vector2) -> Vector2:
	var w: Vector2 = _crowd._grid.nearest_walkable(at) if _crowd._grid != null else at
	return w if w != Vector2.INF else at


func _post(p: Person, spot: Vector2) -> void:
	p.watch_far = true
	p.watch_sight = SCAFFOLD_SIGHT
	p.go_duty(spot)


func step(_rules: Rules, delta: float) -> void:
	_last_delta = delta
	_tend_in -= delta
	if _tend_in <= 0.0:
		_tend_in = TEND
		_tend()
	if _bell == null:
		return
	if _bell.state != BellNetwork.State.CLIMBING:
		_since = 0.0
		_counted = false
		return
	_since += delta
	_check(_since)


## Keeps the workers who are alive on their spots: one back to calm walks back; the dead and the freed are dropped.
func _tend() -> void:
	if scaffold_down:
		return
	for i in range(_workers.size() - 1, -1, -1):
		var v: Variant = _workers[i]
		if not is_instance_valid(v) or not (v as Person).is_alive():
			_workers.remove_at(i)
			continue
		var p: Person = v
		var spot: Vector2 = _stand.get(p.get_instance_id(), p.ground_pos)
		if p.mind == Person.Mind.CALM and not p.inside and p.ground_pos.distance_to(spot) > Person.GOAL_REACH:
			p.go_duty(spot)


## A climb that has gone on `seconds` counts once it is BELL_LATE past the climb it would have been.
func _check(seconds: float) -> void:
	if not _counted and not scaffold_down and seconds >= _base + BELL_LATE:
		_counted = true
		gain += 1


## The bell rang: a climb that finished within a frame of the mark counts too.
func _on_rung() -> void:
	_check(_since + _last_delta + 0.0001)


func on_killed(e: DummyEnemy, _kind: StringName) -> void:
	var p := e as Person
	if p != null:
		_workers.erase(p)  # a dead worker is no witness, and his tag goes


func on_sign(witness: Person, _points: Array[Vector2], _look: StringName, _heard: bool, _added: float) -> void:
	if is_instance_valid(witness) and witness.is_alive() and _workers.has(witness):
		cost += 1


## The bell tower's structure, null when the town has none.
func tower() -> Structure:
	if _crowd == null or _crowd._env == null:
		return null
	for s in _crowd._env.structures():
		if s.art_tag == &"bell_tower":
			return s
	return null


## The scaffold comes down (ScaffoldWish; a night that heard "Bring down the scaffold" only): the climb goes back to what it was, the
## workers' far watch ends, each worker still near his spot dies in the fall. The tower stands and the bell rings as ever.
func drop_scaffold() -> void:
	if scaffold_down:
		return
	scaffold_down = true
	hide_scaffold_tag = true
	# Only what still carries the x3 is divided: a profile raised between acts (Crowd.raise_profile()) is a fresh, unmultiplied one.
	if _crowd.profile != null and _crowd.profile == _profile:
		_crowd.profile.bell_climb /= BELL_CLIMB  # BellNetwork.restore() rebuilds the climb from the profile
	if _bell != null:
		var floor_climb: float = _crowd.profile.bell_climb * _crowd.climb_scale if _crowd.profile != null else _base
		_bell.climb = maxf(_bell.climb / BELL_CLIMB, floor_climb)  # (a stand-in keeper's own slowdown stays; never below the town's own)
	for v: Variant in _workers.duplicate():
		if not is_instance_valid(v):
			continue
		var p := v as Person
		p.watch_far = false
		p.watch_sight = 0.0
		if p.is_alive() and p.ground_pos.distance_to(_stand.get(p.get_instance_id(), p.ground_pos)) <= SCAFFOLD_FALL:
			_crowd._field.kill(p, &"collapse", p.ground_pos)


func people() -> Array[Person]:
	var out: Array[Person] = []
	for v: Variant in _workers:
		if is_instance_valid(v) and (v as Person).is_alive():
			out.append(v)
	return out


func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if _tower.size != Vector2.ZERO and not scaffold_down and not hide_scaffold_tag:
		var top := 0.0
		var st := tower()
		if st != null:
			top = st.height
		out.append(MapTag.place(_tower.get_center(), COLOR, SCAFFOLD_LABEL, top))
	for v: Variant in _workers:
		if is_instance_valid(v) and (v as Person).is_alive():
			out.append(MapTag.person(v, COLOR, WORKER_LABEL))
	return out


func release() -> void:
	for v: Variant in _workers:
		if is_instance_valid(v):
			(v as Person).watch_far = false
			(v as Person).watch_sight = 0.0
	_workers.clear()
	if _bell != null and _bell.rung.is_connected(_on_rung):
		_bell.rung.disconnect(_on_rung)


func gain_text() -> String:
	return "%d bell climbs slowed" % gain


func cost_text() -> String:
	return "%d signs seen from the scaffold" % cost
