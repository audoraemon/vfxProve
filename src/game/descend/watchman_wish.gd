class_name WatchmanWish
extends MissionWish
## A deed about one of the Warning's three watchmen (Wish Rework spec §8.1; StarfallDirector's accessors, spec §9). bind() draws which star with the
## wish's own RNG, from the stars not yet stopped; the man himself is read from the director on the first look after the warnings are set up
## (the watchmen are appointed in the director's first step, after the wishes are bound).
## params: "mode" -- "home" (A Father's Return: the FATHER is alive, his warning no longer his, and he reaches his home door) or "at_post"
## (Eyes of the Crown: the CROWN'S EYE's warning is stopped while he still holds his post) -- and "label", the man's tag.
## home: the runner walks him home once the director lets go of him (released()), re-aimed every RETARGET unless a power holds him, and lets go
## while he carries a warning again (a relay), until it is dead. He dying first fails it. at_post: failed the moment his warning sets off.

## How near his door the father must come.
const HOME_REACH := 1.0
## The father is re-aimed this often, and only when his goal is further than AIM_SLACK from the door (a walk begun again every half second goes nowhere).
const RETARGET := 0.5
const AIM_SLACK := 0.3

## The star drawn (an index into the director's stars), -1 until bind() has drawn it.
var index := -1
## The man: null until the warnings are set up. Untyped reads go through MissionDirector._alive(): his body may be freed.
var person: Person
var _dir: MissionDirector
var _home := Vector2.INF
var _gone := false
var _ran := false
var _retarget_in := 0.0
var _walking := false


func mode() -> String:
	return String(def.params.get("mode", ""))


func bind(director: MissionDirector, _taken: Array = []) -> bool:
	if not (director.has_method("star_stopped") and director.has_method("watchman") and director.has_method("released")):
		return false
	var open: Array[int] = []
	for i in director.stars_total():
		if not bool(director.call("star_stopped", i)):
			open.append(i)
	if open.is_empty():
		return false
	index = open[rng.randi_range(0, open.size() - 1)]
	_dir = director
	return true


## His door on walkable ground (the husband's rule); INF when he has no home.
func _door_of(p: Person) -> Vector2:
	var door := p.profile.home if p.profile != null else Vector2.INF
	if door != Vector2.INF and _crowd != null and _crowd._grid != null:
		var snap := _crowd._grid.nearest_walkable(door)
		door = snap if snap != Vector2.INF else door
	return door


## Reads the man once his star is set up: null before, and a star the town gave nobody for is a man gone.
func _resolve() -> void:
	if person != null or _gone or _dir == null or index < 0:
		return
	var p := _dir.call("watchman", index) as Person
	if p != null:
		person = p
		_home = _door_of(p)
	elif bool(_dir.call("star_ready", index)):
		_gone = true


func step(_rules: Rules, delta: float) -> void:
	if status != Status.PENDING or _dir == null:
		return
	_resolve()
	if mode() != "home" or person == null or not MissionDirector._alive(person) or _home == Vector2.INF:
		return
	if not bool(_dir.call("released", person)):
		_walking = false  # a warning is his again (a relay): the runner lets go until it is dead
		return
	_retarget_in -= delta
	if _retarget_in > 0.0:
		return
	_retarget_in = RETARGET
	if person.mind in WarningDirector.HELD or person.mind in [Person.Mind.PANIC, Person.Mind.FLEE, Person.Mind.FIGHT]:
		return  # a power holds him: only a man on his feet is sent
	if person.goal().distance_to(_home) > AIM_SLACK or not person.has_goal():
		if person.ground_pos.distance_to(_home) > HOME_REACH:
			person.go_duty(_home)
			_walking = true


func _act(_rules: Rules) -> Status:
	if _dir == null:
		return Status.PENDING
	_resolve()
	if _gone:
		return Status.FAILED
	if mode() == "at_post":
		return _eye()
	if person == null:
		return Status.PENDING
	if not MissionDirector._alive(person):
		return Status.FAILED
	if _home != Vector2.INF and bool(_dir.call("released", person)) and person.ground_pos.distance_to(_home) <= HOME_REACH:
		return Status.DONE
	return Status.PENDING


## Eyes of the Crown: stopped before he sets off is granted; a warning that has set off (his own, or a relay's after he fell at his post) fails it.
func _eye() -> Status:
	if not bool(_dir.call("star_ready", index)):
		return Status.PENDING
	if bool(_dir.call("star_running", index)):
		_ran = true
	if _ran:
		return Status.FAILED
	if bool(_dir.call("star_stopped", index)):
		return Status.DONE
	return Status.PENDING


## Mission Talk: the watchman while he is there -- of Eyes of the Crown only while his warning waits at his post; `act` while the
## father, sent home, is not turned back.
func talk_cast(cast: TalkCast) -> void:
	super(cast)
	if _dir == null:
		return
	if status == Status.PENDING and _walking_home():
		cast.now[&"act"] = true
	if not _talk_there(person):
		return
	if mode() != "at_post" or bool(_dir.call("at_post", index)):
		cast.put(&"watchman", person)


## He has been sent home and nothing turns him back: no warning is his, no fright, fight or power holds him. Not his goal of the
## moment: between two sendings he may have none.
func _walking_home() -> bool:
	return _walking and MissionDirector._alive(person) and person.can_take_duty() and person.mind != Person.Mind.PANIC \
			and not person.mind in WarningDirector.HELD and bool(_dir.call("released", person))


## The man's tag, edge-arrowed; the father's door once the warning is out of his hands.
func _target_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if person == null or not MissionDirector._alive(person) or person.inside:
		return out
	out.append(MapTag.person(person, COLOR, String(def.params.get("label", "")), true))
	if mode() == "home" and _home != Vector2.INF and _dir != null and bool(_dir.call("released", person)):
		out.append(MapTag.place(_home, COLOR, "HOME", 0.0, false))
	return out


## One plain reason line for a wish that failed or was left unanswered (Wish Rework C15).
func why_not() -> String:
	if mode() == "at_post":
		return "The Crown's eye set off with his warning" if _ran else "His warning was not stopped at his post"
	if _gone or (person != null and not MissionDirector._alive(person)):
		return "Your father died before he got home"
	return "Your father did not get home"


func release() -> void:
	if is_instance_valid(_crowd) and _walking and MissionDirector._alive(person) and person.mind == Person.Mind.DUTY and person.goal().distance_to(_home) <= AIM_SLACK:
		_crowd.off_duty(person)
	_walking = false
	super()
