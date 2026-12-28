class_name ReligiousNightTrait
extends CivTrait
## Religious Night (Civilization Traits §5.3): up to PREACHERS of the town's own clergy (no new people: no count of the living changes)
## walk loops through the districts' plazas with VigilRoute's walker, alone, and preach PREACH_STOP seconds at each; the calm citizens
## within PREACH_PULL stop their day, stand near him and listen, and take it up again when the stop ends.
## Use it: a power cast in sight of a preaching crowd turns up to PREACH_TURN of its listeners into Believers, once a stop.
## Lose to it: a sign whose witness stands within PREACH_EAR of a preacher counts twice (sign_scale()).
## A preacher answers the Banishing Rite's call like any calm cleric (answers_rite(): the rite is never weakened by the trait), and his
## route ends; so does it when the town evacuates (he flees with the rest) or he dies. The preachers are the trait's own people
## (ruling R13: every act's director reserves them). With no cleric free the trait is not heard and the plate says so (plate_note()).
## Gain: a listener turned. Cost: a sign doubled that added suspicion.

## Clergy who preach, at the most (fewer when fewer are free).
const PREACHERS := 3
## Seconds a preacher preaches at each plaza.
const PREACH_STOP := 20.0
## Calm citizens this near a preaching preacher stop and listen.
const PREACH_PULL := 4.0
## Listeners a power before the crowd turns into Believers, once a stop.
const PREACH_TURN := 3
## A sign whose witness stands this near a preacher counts EAR_SCALE times.
const PREACH_EAR := 3.0
const EAR_SCALE := 2.0
## The music's mood while a preacher preaches in view.
const MOOD := &"rite"
## The plate's note when no cleric was free (the trait's name goes before it).
const NO_PREACHER := "no preacher could be found"
const PREACHER_LABEL := "PREACHER"
const COLOR := Color("d8b23a")
## Seconds between two looks for listeners.
const TICK := 0.5
## A plaza's anchors (CityDef.anchors()'s "plaza", its quarter points in a row) lie within this of its first: its stop is their middle.
const PLAZA_SPAN := 8.0
## How near the preacher a listener stands: on the line he came from, drawn in to between these.
const LISTEN_NEAR := 1.2
const LISTEN_FAR := 2.2
## A listener's stay is held this long past the stop's end, so his routine never sends him on before the stop lets him go.
const LINGER := 1.0
## A calm citizen whose stay is longer than this is one a director holds in place, never a listener (the traits' mission audit, Task 10).
## A director's hold is a 1000 s stay (MissionDirector._set_down, FestivalDirector.send_to, ProcessionDirector._place) and the routine
## counts it down a second a second (RoutineManager.visit), so it stays above this for 800 s of play, longer than any board night; the
## routine's own stays are 90 s at the most (RoutineManager.STAY, a home stay at NIGHT HOME_STAY_X times as long).
const HELD_STAY := 200.0


## One preacher on his loop.
class Preacher:
	## The cleric (untyped: one who dies may be freed, and a typed field would not hold a freed body).
	var man: Variant
	## His walk: a loop of the plazas, no acolytes.
	var route: VigilRoute
	## Seconds of preaching left at the plaza he stands at; 0 while he walks.
	var left := 0.0
	## A power before this stop's crowd has turned its listeners (PREACH_TURN, once a stop).
	var turned := false
	var listeners: Array[Listener] = []


## One citizen listening, and the day he left to listen, put back when the stop ends.
class Listener:
	var man: Variant
	var id := 0
	## Where he stands to listen.
	var spot := Vector2.ZERO
	## His day: the anchor, the kind of place (RoutineManager.Place) and the stay left there.
	var anchor := Vector2.ZERO
	var place := 0
	var stay := 0.0


var preachers: Array[Preacher] = []
## The plazas' stops, in the order the loops take them.
var stops := PackedVector2Array()
var _crowd: Crowd
## The act's director (Rules.director), whose people are never pulled to listen.
var _director: MissionDirector
## Every citizen listening now (instance id -> true): one listens to one preacher at a time.
var _listening := {}
## No cleric was free: the trait is not heard.
var _none := false
var _tick := 0.0
## The most listeners one cast turned at one stop (ListenersWish: three make it granted).
var most_turned := 0


## The preachers: for each loop in turn, the free cleric nearest its first plaza. A cleric a director or a wish holds is not free.
func setup(crowd: Crowd, _town: Town, director: MissionDirector, _rng: RandomNumberGenerator) -> void:
	_crowd = crowd
	_director = director
	stops = _stops()
	if not stops.is_empty():
		for i in PREACHERS:
			var first := (i * stops.size()) / PREACHERS
			var p := _pick(director, stops[first])
			if p == null:
				break
			var loop := PackedVector2Array()
			for k in stops.size():
				loop.append(stops[(first + k) % stops.size()])
			var pr := Preacher.new()
			pr.man = p
			pr.route = VigilRoute.new().setup(loop, p, [] as Array[Person])
			pr.route.loop = true
			preachers.append(pr)
			pr.route.start()
			if i == 0:
				_start_at_stop(pr)
	_none = preachers.is_empty()


## The first preacher begins the night at his first stop, preaching (Trait Wishes: the listeners' wish is actionable from 0:00): set down
## there, his duty its plaza, with the whole stop before him; the crowd gathers at the first look. The others walk as ever.
func _start_at_stop(pr: Preacher) -> void:
	var p: Person = pr.man
	var at := pr.route.goal()
	p.ground_pos = at
	p._goal = Vector2.INF
	p._path = PackedVector2Array()
	p.go_duty(at)
	pr.left = PREACH_STOP
	pr.turned = false


## One stop for each plaza of the town: the middle of its anchors, on walkable ground.
func _stops() -> PackedVector2Array:
	var groups: Array = []  # [first anchor, sum, count]
	for g: Vector2 in City.current().anchors().get("plaza", []):
		if not groups.is_empty() and (groups[-1][0] as Vector2).distance_to(g) <= PLAZA_SPAN:
			groups[-1][1] += g
			groups[-1][2] += 1
		else:
			groups.append([g, g, 1])
	var out := PackedVector2Array()
	for e: Array in groups:
		out.append(_walkable((e[1] as Vector2) / float(e[2])))
	return out


## The free cleric nearest `at`, or null: alive, out of doors, not held by `director` (its people and the wishes'), able to take a duty,
## not already preaching.
func _pick(director: MissionDirector, at: Vector2) -> Person:
	var best: Person = null
	var best_d := INF
	for p in _crowd.citizens:
		if not is_instance_valid(p) or not p.is_alive() or p.inside or p.night_indoors or p.profile == null:
			continue
		if not CitizenProfile.is_clergy(p.profile.role) or _preaches(p):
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


func step(rules: Rules, delta: float) -> void:
	if rules != null:
		_director = rules.director
	var evacuating := _crowd != null and _crowd.alarms != null and _crowd.alarms.stage >= AlarmManager.Stage.EVACUATION
	_tick -= delta
	var look := _tick <= 0.0
	if look:
		_tick = TICK
	for pr in preachers:
		_step_one(pr, delta, evacuating, look)


## One preacher's frame: his route ends when he is gone, called to the rite or the town evacuates; at a plaza he preaches PREACH_STOP
## (a fright breaks the stop), then walks on to the next.
func _step_one(pr: Preacher, delta: float, evacuating: bool, look: bool) -> void:
	if not pr.route.active:
		return
	if not _alive(pr.man) or (pr.man as Person).inside or (pr.man as Person).night_indoors:
		_end(pr)
		return
	var p: Person = pr.man
	if _called(p):
		_end(pr)  # the rite has him: his duty is the rite's now, and the route lets him go
		return
	if evacuating:
		_end(pr)
		_crowd.off_duty(p)  # to the gates with the rest
		return
	if pr.left > 0.0:
		pr.left = 0.0 if p.mind != Person.Mind.DUTY else pr.left - delta
		if pr.left <= 0.0:
			_next_stop(pr)
		elif look:
			_tend(pr)
			_pull(pr)
		return
	if p.mind == Person.Mind.DUTY and pr.route.detour == Vector2.INF and p.ground_pos.distance_to(pr.route.goal()) <= VigilRoute.ARRIVE:
		pr.left = PREACH_STOP
		pr.turned = false
		_pull(pr)
		return
	pr.route.step(delta)


## The stop is over (its time is up, or a fright broke it): the listeners take their day up, and he makes for the next plaza -- at once
## on his feet, else when VigilRoute takes him up again.
func _next_stop(pr: Preacher) -> void:
	pr.left = 0.0
	pr.turned = false
	_let_go(pr)
	pr.route.leg = (pr.route.leg + 1) % pr.route.route.size()
	var p: Person = pr.man
	if p.mind == Person.Mind.DUTY:
		p.go_duty(pr.route.goal())


## His route is over for good: his listeners go back to their day; he is nobody's preacher.
func _end(pr: Preacher) -> void:
	pr.route.active = false
	pr.route.finished = true
	pr.left = 0.0
	_let_go(pr)


## Calm citizens within PREACH_PULL of the preaching `pr` stop and listen: each walks to a spot near him and stands there, calm.
func _pull(pr: Preacher) -> void:
	var at: Vector2 = (pr.man as Person).ground_pos
	for p in _crowd.citizens:
		if not is_instance_valid(p) or p.ground_pos.distance_to(at) > PREACH_PULL or not _may_listen(p):
			continue
		var l := Listener.new()
		l.man = p
		l.id = p.get_instance_id()
		l.spot = _spot(at, p.ground_pos)
		l.anchor = p.anchor
		l.place = p.last_place
		l.stay = p.stay_left
		pr.listeners.append(l)
		_listening[l.id] = true
		p.anchor = l.spot
		p.last_place = RoutineManager.Place.LEISURE
		p.stay_left = pr.left + LINGER
		p.set_goal(l.spot)


## Whether `p` may stop to listen: a calm lay citizen out of doors (no cleric, child, engineer or bellkeeper), not listening already, not
## held in place by a director (a stay over HELD_STAY), and none of the act director's people or the wishes' (its reserved list) nor busy
## with its work.
func _may_listen(p: Person) -> bool:
	if not p.is_alive() or p.soldier or p.inside or p.night_indoors or p.mind != Person.Mind.CALM or p.profile == null or p.engineer_duty:
		return false
	if CitizenProfile.is_clergy(p.profile.role) or p.profile.role in [CitizenProfile.Role.ENGINEER, CitizenProfile.Role.BELLKEEPER,
			CitizenProfile.Role.CHILD]:
		return false
	if _listening.has(p.get_instance_id()):
		return false
	if p.stay_left > HELD_STAY:
		return false  # a director holds him in place (the Festival's goers, the Procession's Prince and attendants): he is the director's
	return _director == null or not (_director.reserved.has(p) or _director.busy(p))


## Where a listener coming from `from` stands: on that line from the preacher at `at`, LISTEN_NEAR to LISTEN_FAR from him.
func _spot(at: Vector2, from: Vector2) -> Vector2:
	var off := from - at
	var d := off.length()
	if d < 0.001:
		return _walkable(at + Vector2(0.0, LISTEN_NEAR))
	return _walkable(at + off / d * clampf(d, LISTEN_NEAR, LISTEN_FAR))


## Drops the listeners no longer listening -- dead, freed, frightened or sent elsewhere -- leaving their day as it now is.
func _tend(pr: Preacher) -> void:
	for i in range(pr.listeners.size() - 1, -1, -1):
		var l := pr.listeners[i]
		if not _listens(l):
			_listening.erase(l.id)
			pr.listeners.remove_at(i)


## `l` still stands listening: alive, calm, out of doors, his anchor still the trait's spot.
func _listens(l: Listener) -> bool:
	if not _alive(l.man):
		return false
	var p: Person = l.man
	return p.mind == Person.Mind.CALM and not p.inside and p.anchor == l.spot


## Every listener still listening takes his day up where he left it: his anchor, his kind of place and his stay, walking back to it.
func _let_go(pr: Preacher) -> void:
	for l in pr.listeners:
		_listening.erase(l.id)
		if not _listens(l):
			continue
		var p: Person = l.man
		p.anchor = l.anchor
		p.last_place = l.place
		p.stay_left = l.stay
		if p.ground_pos.distance_to(l.anchor) > Person.GOAL_REACH:
			p.set_goal(l.anchor)
	pr.listeners.clear()


## A power cast at `at` in sight of a preaching crowd -- the preacher or a listener within the cast's sign sight of it (the reach a cast
## is witnessed from, Crowd.sign_witness(), by the night's sight) -- turns up to PREACH_TURN listeners of no faith into Believers, once a
## stop. A cast with nothing to see (no look) or under a veil is no sign.
func on_cast(key: String, at: Vector2) -> void:
	if _crowd == null or PowerBook.look(key) == Suspicion.NONE or _crowd.is_veiled(at):
		return
	var reach: Array = PowerBook.REACH.get(key, PowerBook.REACH_DEFAULT)
	var sight := (Suspicion.QUIET_SIGN_SIGHT if PowerBook.is_quiet(key) else float(reach[0])) * _crowd.sight_scale
	for pr in preachers:
		if pr.left <= 0.0 or pr.turned or not pr.route.active or not _alive(pr.man) or not _sees(pr, at, sight):
			continue
		var n := 0
		for l in pr.listeners:
			if n >= PREACH_TURN:
				break
			if _listens(l) and BelieverRoll.eligible(l.man, []):
				(l.man as Person).profile.faith = CitizenProfile.Faith.BELIEVER
				n += 1
		if n > 0:
			pr.turned = true
			gain += n
			most_turned = maxi(most_turned, n)


## The preacher or one of his listeners stands within `sight` of `at`.
func _sees(pr: Preacher, at: Vector2, sight: float) -> bool:
	if (pr.man as Person).ground_pos.distance_to(at) <= sight * _crowd.mist_share((pr.man as Person).ground_pos, at, true):
		return true
	for l in pr.listeners:
		if _listens(l) and (l.man as Person).ground_pos.distance_to(at) <= sight * _crowd.mist_share((l.man as Person).ground_pos, at, true):
			return true
	return false


func on_killed(e: DummyEnemy, _kind: StringName) -> void:
	for pr in preachers:
		if pr.route.active and is_instance_valid(pr.man) and pr.man == e:
			_end(pr)  # a dead preacher preaches no more, and his crowd goes back to its day


func sign_scale(witness: Person, _points: Array[Vector2], _look: StringName, _heard: bool) -> float:
	return EAR_SCALE if _in_ear(witness) else 1.0


## A sign that added suspicion and that the ear doubled costs one (ruling R14). A seen unnatural look takes no trait's scale (the town
## knows at once, Suspicion.sign()), so the ear doubled nothing.
func on_sign(witness: Person, _points: Array[Vector2], look: StringName, heard: bool, _added: float) -> void:
	if look == Suspicion.UNNATURAL and not heard:
		return
	if _in_ear(witness):
		cost += 1


## The living `witness` stands within PREACH_EAR of a preacher on his route.
func _in_ear(witness: Person) -> bool:
	if not is_instance_valid(witness) or not witness.is_alive():
		return false
	for pr in preachers:
		if pr.route.active and _alive(pr.man) and witness.ground_pos.distance_to((pr.man as Person).ground_pos) <= PREACH_EAR:
			return true
	return false


## A preacher on his route answers the rite as a calm cleric would (BanishingRite._recruit(), through Crowd.answers_rite()); one
## frightened off it does not, like any cleric.
func answers_rite(p: Person) -> bool:
	for pr in preachers:
		if pr.route.active and is_instance_valid(pr.man) and pr.man == p:
			return p.mind == Person.Mind.DUTY
	return false


## The Banishing Rite has called `p` to its ring.
func _called(p: Person) -> bool:
	if _crowd.rite == null:
		return false
	for e: Array in _crowd.rite.circle:
		if is_instance_valid(e[0]) and e[0] == p:
			return true
	return false


func _preaches(p: Person) -> bool:
	for pr in preachers:
		if is_instance_valid(pr.man) and pr.man == p:
			return true
	return false


## The rite's mood while a preacher preaches in view (the camera's view, as a person's own on-screen check reads it; none without one).
func music_mood() -> StringName:
	for pr in preachers:
		if pr.left > 0.0 and pr.route.active and _alive(pr.man) \
				and (not Person.view.has_area() or Person.view.has_point((pr.man as Person).position)):
			return MOOD
	return &""


func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	for p in people():
		out.append(MapTag.person(p, COLOR, PREACHER_LABEL))
	return out


## The living preachers still on their routes.
func people() -> Array[Person]:
	var out: Array[Person] = []
	for pr in preachers:
		if pr.route.active and _alive(pr.man):
			out.append(pr.man)
	return out


func heard() -> bool:
	return not _none


## Some preacher is still on his route: alive, not called to the rite, not sent running.
func preaching() -> bool:
	for pr in preachers:
		if pr.route.active and _alive(pr.man) and not _called(pr.man as Person):
			return true
	return false


## Where each preacher stands while he preaches (ListenersWish's tags).
func gatherings() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for pr in preachers:
		if pr.left > 0.0 and pr.route.active and _alive(pr.man):
			out.append((pr.man as Person).ground_pos)
	return out


func plate_note() -> String:
	return NO_PREACHER if _none else ""


func release() -> void:
	for pr in preachers:
		_end(pr)
	_listening.clear()


func gain_text() -> String:
	return "%d listeners turned" % gain


func cost_text() -> String:
	return "%d signs heard by preachers" % cost


static func _alive(p: Variant) -> bool:
	return is_instance_valid(p) and (p as Person).is_alive()
