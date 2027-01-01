class_name RoutineManager
extends RefCounted
## The calm town's day (v0.04): where each calm citizen goes next and how long it stays. The crowd steps it every
## frame; it visits a slice of the citizens so each is seen HZ times a second. A citizen that has arrived counts down
## its stay, then gets its next place by its role's weights (CitizenProfile): home, work, a leisure spot, or an
## errand to a market stall. Movement stays the person's own.

const HZ := 1.0
## Chance of each kind of place next, per role: [home, work, leisure, errand].
const WEIGHTS := {
	CitizenProfile.Role.RESIDENT: [0.45, 0.0, 0.4, 0.15],
	CitizenProfile.Role.CAREGIVER: [0.55, 0.0, 0.3, 0.15],
	CitizenProfile.Role.MERCHANT: [0.2, 0.6, 0.15, 0.05],
	CitizenProfile.Role.CRAFT: [0.2, 0.55, 0.15, 0.1],
	CitizenProfile.Role.LABORER: [0.15, 0.55, 0.1, 0.2],
	CitizenProfile.Role.CLERGY: [0.2, 0.6, 0.2, 0.0],
	CitizenProfile.Role.FARMER: [0.2, 0.6, 0.05, 0.15],
	CitizenProfile.Role.BELLKEEPER: [0.15, 0.75, 0.1, 0.0],
	CitizenProfile.Role.ENGINEER: [0.15, 0.75, 0.1, 0.0],
	# The watchman (v0.08) keeps his gate: work is the gate post his appointment gives him.
	CitizenProfile.Role.WATCHMAN: [0.1, 0.9, 0.0, 0.0],
	# The Mayor and the Prince (v0.09) are placed by The Long Night's directors; these only keep pick() whole.
	CitizenProfile.Role.MAYOR: [0.3, 0.6, 0.1, 0.0],
	CitizenProfile.Role.NOBLE: [0.9, 0.0, 0.1, 0.0],
	# The capital's roles (CitizenProfile.JOBS): the baker keeps the counter, the washer the wash house, the
	# dockworker the quay, the monk the chapel; the beggar has no work and haunts the squares, gates and chapels.
	CitizenProfile.Role.BAKER: [0.2, 0.6, 0.15, 0.05],
	CitizenProfile.Role.WASHER: [0.2, 0.6, 0.15, 0.05],
	CitizenProfile.Role.DOCKWORKER: [0.15, 0.6, 0.1, 0.15],
	CitizenProfile.Role.MONK: [0.2, 0.6, 0.2, 0.0],
	CitizenProfile.Role.BEGGAR: [0.2, 0.0, 0.6, 0.2],
	# A child (Children) has no work: it plays (leisure), stays home, or tags along to the market.
	CitizenProfile.Role.CHILD: [0.3, 0.0, 0.5, 0.2],
}
## A child's weights while the town is lit for night (Town.Look.NIGHT): home, mostly, and never to the market.
const CHILD_NIGHT := [0.8, 0.0, 0.2, 0.0]
## How long a citizen stays (seconds, min and max) at each kind of place.
const STAY := [Vector2(10, 30), Vector2(25, 60), Vector2(8, 25), Vector2(5, 12)]
## An errand is to one of this many market stalls nearest the citizen's home.
const ERRAND_NEAREST := 6
enum Place { HOME, WORK, LEISURE, ERRAND }

## `p` rests indoors in `s` and is about to be hidden, or has just come out of it, before its front (HouseDoors draws both; nothing else listens).
signal goes_in(p: Person, s: Structure)
signal came_out(p: Person, s: Structure)
## `p` sets off from a stay at `from` (Place, or -1) to one at `to`.
signal sent_on(p: Person, from: int, to: int)

var _crowd: Crowd
var _rng := RandomNumberGenerator.new()
## NIGHT (NightRules): citizens stay home more -- the home weight is NightRules.HOME_WEIGHT_X times, and a stay at home HOME_STAY_X times
## as long. Mission sets it; false everywhere else, where nothing below differs from before.
var night := false
var _stalls: Array[Vector2] = []
var _due := 0.0
var _at := 0

## Resting indoors (House Life spec 3a; DAY and NIGHT only, while HouseLife.rest_indoors and the crowd has a HouseRegistry): a calm
## eligible resident who arrives home for a stay goes in on a REST_INSIDE share of stays, hashed from the person and the stay count
## (never the crowd's or this routine's random numbers). Inside as NightRules keeps people (inside, hidden, out of the field) but marked
## Person.rest_indoors, never night_indoors. Out through the door when the stay ends; out at once, running, on fright within
## ShelterManager.CLEAR_REACH of the house, the evacuation, the house burning or under ShelterManager.FLUSH_HP; out as they are when
## they would no longer be eligible (a director takes them, a goal, a changed mind). A collapse kills or traps them as a shelter's.
## How often those resting are looked at (as ShelterManager).
const REST_HZ := 4.0
## Mixed into the rest roll's seed, so it is no other hash's stream.
const REST_SEED := 0x5e57
## How near its home point an arrival must stand to count as home (a stay given up short of the door is not).
const HOME_REACH := 1.5
## Those resting indoors now.
var _resting: Array[Person] = []
## Person instance id -> home stays begun (counted only while resting is on), and the last of them already rolled.
var _stays := {}
var _rolled := {}
var _rest_in := 0.0


func setup(crowd: Crowd, seed_value: int, stalls: Array[Vector2]) -> RoutineManager:
	_crowd = crowd
	_rng.seed = seed_value
	_stalls = stalls
	for p in crowd.citizens:
		# Staggered, so the whole town does not set off at once.
		p.stay_left = _rng.randf_range(0.0, 12.0)
	return self


func step(delta: float) -> void:
	if not _resting.is_empty():
		_rest_in -= delta
		if _rest_in <= 0.0:
			_rest_in = 1.0 / REST_HZ
			watch_rest()
	var n := _crowd.citizens.size()
	if n == 0:
		return
	_due = minf(_due + n * HZ * delta, n)
	var k := int(_due)
	_due -= k
	for j in k:
		# The roster shrinks as people escape or die (Crowd._escapes()): keep the place within it.
		if _at >= n:
			_at = 0
		visit(_at, 1.0 / HZ)
		_at = (_at + 1) % n


## One look at citizen `i`, `dt` seconds after the last: count down its stay once it has arrived, then send it on.
func visit(i: int, dt: float) -> void:
	if not is_instance_valid(_crowd.citizens[i]):
		return
	var p: Person = _crowd.citizens[i]
	if p.profile == null or p.night_indoors or p.home_sick or p.state == DummyEnemy.State.DEAD or p.has_goal():
		return
	if p.mind != Person.Mind.CALM and p.mind != Person.Mind.RECOVER:
		return
	var rests := rests_on()
	if rests and not p.rest_indoors:
		_arrived(p)
	p.stay_left -= dt
	if p.stay_left > 0.0:
		return
	if p.rest_indoors:
		if _held_in(_crowd.houses.house_of(p) if _crowd.houses != null else null):
			p.stay_left = 1.0  # every door shut, or barred by law: he stays in until it opens
			return
		rest_out(p)  # the stay is over: out through the door, then on to the next place
	var place := pick(p.profile, p.last_place)
	var to := destination(p.profile, place)
	if p.mind == Person.Mind.RECOVER:
		# Back to its day, but not onto ground a danger has just left: home instead, or wait a little longer.
		if _crowd.threats.unsafe(to, 1.0):
			place = Place.HOME
			to = p.profile.home
		if _crowd.threats.unsafe(to, 1.0):
			p.stay_left = 4.0
			return
		p.mind = Person.Mind.CALM
		p.awareness = Person.Awareness.UNAWARE
	sent_on.emit(p, p.last_place, place)
	p.last_place = place
	if rests and place == Place.HOME:
		_stays[p.get_instance_id()] = int(_stays.get(p.get_instance_id(), 0)) + 1
	p.stay_left = stay_for(place)
	p.anchor = to
	p.set_goal(to)


## How long a stay at `place` lasts: a draw from its range, and at night a stay at home HOME_STAY_X times as long (one draw either way).
func stay_for(place: Place) -> float:
	var stay := _rng.randf_range(STAY[place].x, STAY[place].y)
	return stay * NightRules.HOME_STAY_X if night and place == Place.HOME else stay


## The next kind of place by the role's weights, never the same kind twice running (unless it is the only one).
func pick(pr: CitizenProfile, last: int) -> Place:
	var w: Array = (WEIGHTS[pr.role] as Array).duplicate()
	if pr.role == CitizenProfile.Role.CHILD and TownLook.active == Town.Look.NIGHT:
		w = CHILD_NIGHT.duplicate()
	if not pr.works():
		w[Place.WORK] = 0.0
	if _stalls.is_empty():
		w[Place.ERRAND] = 0.0
	if night:
		w[Place.HOME] *= NightRules.HOME_WEIGHT_X
	var total := 0.0
	for k in w.size():
		if k == last and w.reduce(func(a: float, b: float) -> float: return a + b) > w[k]:
			w[k] = 0.0
		total += w[k]
	var roll := _rng.randf() * total
	for k in w.size():
		roll -= w[k]
		if roll < 0.0:
			return k as Place
	return Place.HOME


func destination(pr: CitizenProfile, place: Place) -> Vector2:
	match place:
		Place.WORK:
			return pr.work
		Place.LEISURE:
			return pr.leisure[_rng.randi_range(0, pr.leisure.size() - 1)] if not pr.leisure.is_empty() else pr.home
		Place.ERRAND:
			var near := _stalls.duplicate()
			near.sort_custom(func(a: Vector2, b: Vector2) -> bool:
				return a.distance_squared_to(pr.home) < b.distance_squared_to(pr.home))
			near = near.slice(0, ERRAND_NEAREST)
			return near[_rng.randi_range(0, near.size() - 1)]
	return pr.home


# --- Resting indoors (House Life spec 3a) -------------------------------------

## Resting indoors is on: the switch, and a HouseRegistry on the crowd (only the DAY and NIGHT looks build one, with HouseLife.on).
## False in CURRENT, where nothing below runs and the routine is exactly as before.
func rests_on() -> bool:
	return HouseLife.rest_indoors and _crowd.houses != null


## Those resting indoors now.
func resting() -> Array[Person]:
	return _resting


## Home stays `p` has begun while resting was on.
func stays(p: Person) -> int:
	return int(_stays.get(p.get_instance_id(), 0)) if is_instance_valid(p) else 0


## `p` has come home and the next look at them may still send them in to rest. Only reads.
func may_go_in(p: Person) -> bool:
	return rests_on() and p.last_place == Place.HOME and stays(p) > int(_rolled.get(p.get_instance_id(), 0))


## Whether stay `stay` of `p` is spent indoors: a hash of the person's own seed and the stay, under REST_INSIDE. Draws nothing.
func rest_roll(p: Person, stay: int) -> bool:
	return ArtKit.hash01(p.rng.seed ^ REST_SEED, stay) < HouseLife.REST_INSIDE


## `p` may rest indoors (or keep resting): NightRules.eligible() as if he stood outdoors -- calm, ordinary, unoccupied, no goal, not
## held in place, not one a director holds (Crowd.held_by_mission(): its reserved and those it calls busy) -- and no door rule on him
## (Every Door, Decree's NO DOORS). Only reads (the `inside` flag is put back as it was).
func may_rest(p: Person) -> bool:
	if not is_instance_valid(p):
		return false
	var was := p.inside
	p.inside = false
	var ok := NightRules.eligible(p, [], null)
	p.inside = was
	return ok and not _crowd.held_by_mission(p) and _crowd.doors() == &"" and not _crowd.in_law(p, LawZone.NO_DOORS)


## The first look at `p` after it arrived home for a stay: the stay's roll, once. In when it says so, the house stands sound and no
## danger is near it.
func _arrived(p: Person) -> void:
	if p.last_place != Place.HOME or p.has_goal():
		return
	var id := p.get_instance_id()
	var n := int(_stays.get(id, 0))
	if n <= int(_rolled.get(id, 0)):
		return
	_rolled[id] = n
	var s := _crowd.houses.house_of(p)
	if s == null or p.profile == null or p.ground_pos.distance_to(p.profile.home) > HOME_REACH:
		return
	if not _sound(s) or not _crowd.threats.nearby(s.center(), ShelterManager.CLEAR_REACH).is_empty():
		return
	if may_rest(p) and rest_roll(p, n):
		rest_in(p, s)


## `s` may be rested in: standing, not burning, at FLUSH_HP or more.
func _sound(s: Structure) -> bool:
	return is_instance_valid(s) and not s.destroyed and s.hp >= s.max_hp * ShelterManager.FLUSH_HP \
		and (_crowd.fires == null or not _crowd.fires.is_burning(s))


## `p` goes into its house `s` to rest: hidden and out of the field where it stands, as NightRules keeps people indoors.
func rest_in(p: Person, s: Structure) -> void:
	if not is_instance_valid(p) or p.inside or s == null:
		return
	goes_in.emit(p, s)
	p.rest_indoors = true
	p.inside = true
	p.visible = false
	_crowd._field.remove(p)
	_resting.append(p)


## `p` stops resting: out through its house's door point, seen and back in the field. Nothing moves one something else already took
## out (inside cleared elsewhere).
func rest_out(p: Person) -> void:
	_resting.erase(p)
	if not is_instance_valid(p) or not p.rest_indoors:
		return
	p.rest_indoors = false
	if not p.inside:
		return
	p.inside = false
	p.visible = true
	var s := _crowd.houses.house_of(p) if _crowd.houses != null else null
	var door := _crowd.houses.door_point(s) if s != null else Vector2.INF
	if door == Vector2.INF and p.profile != null:
		door = p.profile.home
	if door != Vector2.INF:
		p.ground_pos = door
	_crowd._field.add(p)
	if s != null:
		came_out.emit(p, s)


## Holding everyone in `s`: every door shut (Every Door) or Decree's NO DOORS on it. Nobody comes out then but by a collapse.
func _held_in(s: Structure) -> bool:
	return _crowd.doors_shut() or (not _crowd.laws.is_empty() and is_instance_valid(s) and _crowd.law_at(s.center(), LawZone.NO_DOORS) != null)


## One look at those resting (REST_HZ): the collapse rule, then the flushes (evacuation, burning or hit, fright near), then anyone no
## longer eligible comes out as he is.
func watch_rest() -> void:
	var evacuating := _crowd.alarms.stage >= AlarmManager.Stage.EVACUATION
	var trapped := {}
	for p in _resting.duplicate():
		if not is_instance_valid(p) or not p.is_alive() or not p.rest_indoors:
			_resting.erase(p)
			if is_instance_valid(p):
				p.rest_indoors = false
			continue
		var s := _crowd.houses.house_of(p) if _crowd.houses != null else null
		if s == null or not is_instance_valid(s):
			rest_out(p)
			continue
		if s.destroyed:
			_collapse(p, s, trapped)
			continue
		if _held_in(s):
			continue
		if evacuating:
			rest_out(p)
			p.mind = Person.Mind.CALM
			p.flee()
			continue
		if not _sound(s):
			rest_out(p)
			p.panic(s.center(), s.footprint.size.length() * 0.5)
			continue
		var near := _crowd.threats.nearby(s.center(), ShelterManager.CLEAR_REACH)
		if not near.is_empty():
			rest_out(p)
			var th: Dictionary = near[0]
			p.panic(th.at, float(th.radius), th.kind)
			continue
		if not may_rest(p):
			rest_out(p)
	for s in trapped:
		_crowd.rescue.trap(trapped[s], s)


## `p` was resting in `s` when it fell (HouseLife.REST_COLLAPSE_KILLS): trapped under the rubble for the rescue squads at the share a
## shelter's are (gathered in `trapped`, Structure -> people), else killed, each by his own roll as ShelterManager rolls. With the rule
## off, out running.
func _collapse(p: Person, s: Structure, trapped: Dictionary) -> void:
	if not HouseLife.REST_COLLAPSE_KILLS:
		rest_out(p)
		p.panic(s.center(), s.footprint.size.length() * 0.5)
		return
	if _crowd.rescue != null and p.rng.randf() < RescueManager.TRAPPED_SHARE:
		_resting.erase(p)
		p.rest_indoors = false  # trapped, not inside (HouseRegistry counts them as dust)
		var list: Array = trapped.get(s, [])
		list.append(p)
		trapped[s] = list
		return
	rest_out(p)
	p.ground_pos = s.center()
	_crowd._field.kill(p, &"collapse", s.center())
