class_name CurfewTrait
extends CivTrait
## Curfew (Civilization Traits §5.2): the town keeps its people at home. CURFEW_INDOORS of the eligible lay citizens (NightRules.eligible(),
## taken after NightRules' own share on a NIGHT look) stay in their houses all night, by day or by night -- indoors but reachable (the user's
## pick, 2026-12-02). Each is hidden as NightRules keeps people (Person.curfew()): nothing that hits out of doors finds him, no sweep or
## routine moves him, and he witnesses nothing. But a house that falls -- burned down, broken by a quake, any other collapse -- kills those
## inside, a house that catches fire sends them running out of the door, and the evacuation calls them out like everyone else; all of it in
## step(), at a quiet point of the frame, as ShelterManager deals with its sheltering. The patrol group takes the barracks yard's spare
## soldiers onto the street beats, CURFEW_PATROL times the walkers (Crowd.join_beat()). It reserves no one (ruling R13), and takes no one a
## director or a wish holds, nor keeps anyone in a building a director or a wish reserved.
## Use it: few witnesses in the streets, houses full of people. Lose to it: twice the patrols; people indoors are out of reach of what hits
## out of doors.
## Gain: a death no witness saw (GazeMeter's rule, as Festival Night's). Cost: a sign that added suspicion whose witness is a patrol soldier.

## The share of the eligible citizens kept at home.
const CURFEW_INDOORS := 0.5
## The street beats' walkers are this many times what they were.
const CURFEW_PATROL := 2.0
## The crowd's post groups the patrols come from and join (Crowd._assign_corps(): yard, walls, Citadel, patrols).
const YARD_GROUP := 0
const PATROL_GROUP := 3
## Seconds between two looks at the houses kept (ShelterManager's pace).
const TEND := 0.25
## How those kept in a fallen house die, by what brought it down (Structure.destroy_kind): burned down, by fire; broken by a quake, the
## quake's own death (pit, which a quake look excuses); any other fall, FALL_KIND (as ShelterManager's sheltering die).
const DEATH_KIND := {&"fire": &"fire", &"shatter": &"pit"}
const FALL_KIND := &"collapse"

## Who is kept at home, by house: Structure -> Array of Person (untyped: one who dies may be freed), in the order they were kept.
var kept := {}
## The yard soldiers sent onto the street beats.
var patrols: Array = []
## Trait Wishes: who a wish keeps at home, and in which house (Person -> Structure); kept first in settle().
var wish_keep := {}
## Trait Wishes: the curfew captain (the wish "Strike down the curfew captain"), walking a street beat; null for none.
var captain: Person
## Whether settle() sent the captain onto a street beat (false when he already walked one).
var captain_placed := false
var _crowd: Crowd
var _rng: RandomNumberGenerator
## Where deaths fell that have not been judged yet (judged in step(), as GazeMeter does).
var _deaths: Array[Vector2] = []
var _tend_in := 0.0


func setup(crowd: Crowd, _town: Town, _director: MissionDirector, rng: RandomNumberGenerator) -> void:
	_crowd = crowd
	_rng = rng


## The town is set (after NightRules): the curfew's share goes home and the patrols double.
func settle(reserved: Array, director: MissionDirector) -> void:
	if _crowd == null:
		return
	for p: Person in wish_keep:
		var home: Structure = wish_keep[p]
		if is_instance_valid(p) and p.is_alive() and is_instance_valid(home) and not home.destroyed:
			keep(p, home)
	_keep_share(reserved, director)
	_double_beats(reserved, director)


## CURFEW_INDOORS of the eligible -- NightRules.eligible(): never one a director or a wish holds, nor one NightRules already keeps -- in the
## night's own order (the trait's RNG, never the crowd's), each kept in the house nearest his home point; none whose house a director or a
## wish has reserved.
func _keep_share(reserved: Array, director: MissionDirector) -> void:
	var houses := standing_houses(_crowd)
	var places: Array = director.reserved_places if director != null else []
	var pool: Array[Person] = []
	var homes := {}
	for p in _crowd.citizens:
		if not NightRules.eligible(p, reserved, director):
			continue
		var home := _nearest(houses, p.profile.home)
		if home == null or places.has(home):
			continue
		pool.append(p)
		homes[p] = home
	if _rng == null:
		_rng = RandomNumberGenerator.new()
	for i in range(pool.size() - 1, 0, -1):  # Fisher-Yates, as NightRules.pick_indoors
		var j := _rng.randi_range(0, i)
		var swap := pool[i]
		pool[i] = pool[j]
		pool[j] = swap
	for p in pool.slice(0, roundi(float(pool.size()) * CURFEW_INDOORS)):
		keep(p, homes[p])


## The standing houses people can be kept in: not destroyed, not walkable.
static func standing_houses(crowd: Crowd) -> Array[Structure]:
	var out: Array[Structure] = []
	for s in crowd._env.structures():
		if is_instance_valid(s) and s.kind == Structure.Kind.HOUSE and not s.destroyed and not s.walkable:
			out.append(s)
	return out


## The house of `houses` nearest `at` (the first of a tie), or null for none.
static func _nearest(houses: Array[Structure], at: Vector2) -> Structure:
	var best: Structure = null
	var best_d := INF
	for s in houses:
		var d := s.distance_to(at)
		if d < best_d:
			best = s
			best_d = d
	return best


## `p` is kept at home in `home`, at his house's point (Person.curfew()).
func keep(p: Person, home: Structure) -> void:
	p.curfew(p.profile.home if p.profile != null else p.ground_pos)
	if not p.curfewed:
		return
	if not kept.has(home):
		kept[home] = []
	(kept[home] as Array).append(p)


## Those still kept at home, alive, house by house.
func held() -> Array[Person]:
	var out: Array[Person] = []
	for s in kept:
		for v: Variant in kept[s]:
			if is_instance_valid(v) and (v as Person).is_alive() and (v as Person).curfewed:
				out.append(v)
	return out


## The house `p` is kept in, or null.
func home_of(p: Person) -> Structure:
	for s in kept:
		if (kept[s] as Array).has(p):
			return s
	return null


## Twice the patrols (CURFEW_PATROL): as many of the barracks yard's spare soldiers as the street beats have walkers join them in pairs,
## the beats with fewest walkers first, each pair from the far side of its beat's loop. Fewer when the yard has fewer to spare.
func _double_beats(reserved: Array, director: MissionDirector) -> void:
	var beats := City.current().street_beats()
	if beats.is_empty():
		return
	var walking: Array[int] = []
	walking.resize(beats.size())
	var total := 0
	for s in _crowd.soldiers:
		if is_instance_valid(s) and s.is_alive() and s.on_beat() and s.beat_index < beats.size():
			walking[s.beat_index] += 1
			total += 1
	var want := roundi(float(total) * (CURFEW_PATROL - 1.0))
	var spare: Array[Person] = []
	for s in _crowd.soldiers:
		if spare.size() >= want:
			break
		if _spare(s, reserved, director):
			spare.append(s)
	var order: Array[int] = []
	for k in beats.size():
		order.append(k)
	order.sort_custom(func(a: int, b: int) -> bool: return walking[a] < walking[b] or (walking[a] == walking[b] and a < b))
	# The captain (a wish's man, so no spare one) walks the first doubled pair in place of one spare soldier; with no pair he walks the
	# beat with the fewest walkers alone.
	var chief := captain if is_instance_valid(captain) and captain.is_alive() and not captain.inside and captain.beat_index < 0 else null
	if chief != null:
		captain_placed = true
		if spare.size() >= 2:
			spare[0] = chief
			chief = null
		else:
			var first := order[0]
			var one: Array[Person] = [captain]
			_crowd.join_beat(one, first, int(beats[first].start) + (beats[first].points as Array).size() / 2)
	for j in spare.size() / 2:
		var k := order[j % order.size()]
		var pair: Array[Person] = [spare[j * 2], spare[j * 2 + 1]]
		_crowd.join_beat(pair, k, int(beats[k].start) + (beats[k].points as Array).size() / 2)
		for p in pair:
			if p != captain:
				patrols.append(p)


## A spare soldier of the yard: an ordinary one (no corps, no drill, no beat) standing at the post the town gave him, that no director
## or wish holds, no mission keeps and no guard job has taken.
func _spare(s: Person, reserved: Array, director: MissionDirector) -> bool:
	return is_instance_valid(s) and s.is_alive() and s.post_group == YARD_GROUP and s.corps == Person.Corps.NONE \
		and s.drill_face == Vector2.INF and s.beat_index < 0 and not s.inside and s.mind == Person.Mind.POST and not s.post_held \
		and s.post.is_equal_approx(s.town_post) and s.anchor.is_equal_approx(s.post) and s.statuses.is_empty() \
		and not reserved.has(s) and not (director != null and director.busy(s)) and not _crowd.held_by_mission(s) \
		and not (_crowd.guard_jobs != null and _crowd.guard_jobs.on_job(s))


## The houses kept are looked at every TEND; each death noted is judged as GazeMeter judges one: unseen when Crowd.nearest_witness() finds no
## one, and not while the crowd is still judging a Silent Doom's victims.
func step(_rules: Rules, delta: float) -> void:
	if not kept.is_empty() and _crowd != null:
		_tend_in -= delta
		if _tend_in <= 0.0:
			_tend_in = TEND
			_tend()
	if _deaths.is_empty() or _crowd == null or not _crowd._doomed.is_empty():
		return
	for at in _deaths:
		if _crowd.nearest_witness(at) == null:
			gain += 1
	_deaths.clear()


## A fallen house kills those inside; else, unless its door is barred, the evacuation calls them out to the gates and a fire on it sends
## them running.
func _tend() -> void:
	var evacuating := _crowd.alarms.stage >= AlarmManager.Stage.EVACUATION
	for v: Variant in kept.keys():
		if not is_instance_valid(v) or (v as Structure).destroyed:
			_fall(v)
		elif _barred(v):
			continue
		elif evacuating:
			_out(v, true)
		elif _crowd.fires != null and _crowd.fires.is_burning(v):
			_out(v, false)


## Nobody comes out of `s` while every door is shut (Every Door) or Decree's NO DOORS holds where it stands, as ShelterManager's
## sheltering stay: a house that burns down then takes them with it.
func _barred(s: Structure) -> bool:
	return _crowd.doors_shut() or (not _crowd.laws.is_empty() and _crowd.law_at(s.center(), LawZone.NO_DOORS) != null)


## The house `v` has fallen: everyone kept in it dies at its door, a death of how it fell (DEATH_KIND, else FALL_KIND).
func _fall(v: Variant) -> void:
	var people: Array = kept[v]
	kept.erase(v)
	var s: Structure = v if is_instance_valid(v) else null
	var kind: StringName = DEATH_KIND.get(s.destroy_kind, FALL_KIND) if s != null else FALL_KIND
	for q: Variant in people:
		if not is_instance_valid(q) or not (q as Person).is_alive() or not (q as Person).curfewed:
			continue
		var p: Person = q
		p.end_curfew()
		_crowd._field.kill(p, kind, s.center() if s != null else p.ground_pos)


## Everyone kept in `s` comes out of his door: to the gates when the town evacuates (as Crowd._evacuate() sends everyone), else running from
## the fire on his house (as ShelterManager's flush sends its sheltering); an ordinary citizen from then on.
func _out(s: Structure, evacuating: bool) -> void:
	var people: Array = kept[s]
	kept.erase(s)
	for q: Variant in people:
		if not is_instance_valid(q) or not (q as Person).is_alive() or not (q as Person).curfewed:
			continue
		var p: Person = q
		p.end_curfew()
		if evacuating:
			p.flee()
		else:
			p.panic(s.center(), s.footprint.size.length() * 0.5)


func on_killed(e: DummyEnemy, _kind: StringName) -> void:
	_deaths.append(e.ground_pos)


func on_sign(witness: Person, _points: Array[Vector2], _look: StringName, _heard: bool, _added: float) -> void:
	if is_instance_valid(witness) and witness.soldier and witness.post_group == PATROL_GROUP:
		cost += 1


func release() -> void:
	kept.clear()
	patrols.clear()
	wish_keep.clear()
	captain = null
	captain_placed = false


func gain_text() -> String:
	return "%d deaths unseen" % gain


func cost_text() -> String:
	return "%d signs seen by the patrols" % cost
