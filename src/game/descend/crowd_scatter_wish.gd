class_name CrowdScatterWish
extends Wish
## "Ruin the festival" (Trait Wishes, Festival Night): drive the festival's crowd out of the square. SCATTER_SHARE of the goers must
## be scattered -- dead, gone from the town, panicking, running for shelter or fleeing -- and one who has been scattered stays
## counted for the night, so a goer who calms again is not given back. It is granted the moment the share is reached and never
## fails but by its wisher: nothing waits. The wisher is a lay citizen who is no goer and does not stand in the square.
## params: "label", the tag the square carries.

## The share of the goers that must be scattered.
const SCATTER_SHARE := 0.7

## The festival's goers as they were when the wish was heard (untyped: a goer who dies or leaves is freed, and a typed array would
## not hold a freed body), and each one's instance id taken then, so a goer freed before anyone counted him is still his own.
var goers: Array = []
var _ids: Array[int] = []
## The goers (by instance id) who have been scattered at any time of the night.
var _latched := {}
var _square := Rect2()


func choose(crowd: Crowd, town: Town, rng: RandomNumberGenerator, taken: Array) -> bool:
	_crowd = crowd
	if from_trait == null:
		return false
	var list: Array = from_trait.goers if from_trait is FestivalNightTrait else from_trait.claimed()
	_square = City.current().landmark(&"market_square")
	if list.is_empty() or not _square.has_area():
		return false
	# The wisher first, from the lay citizens out of the square, before anything is taken.
	var held := taken.duplicate()
	held.append_array(from_trait.claimed())
	var pool: Array[Person] = []
	for p in Wish.lay(crowd, held):
		if not _square.has_point(p.ground_pos):
			pool.append(p)
	if pool.is_empty():
		return false
	goers = list.duplicate()
	_ids.clear()
	_latched.clear()
	for p: Variant in goers:
		_ids.append(p.get_instance_id())
	if scattered() >= needed():
		# Nothing is granted for free.
		goers = []
		return false
	wisher = pool[rng.randi_range(0, pool.size() - 1)]
	taken.append(wisher)
	return true


## `p` has been driven off the festival: dead or gone from the town, or in one of the Festival's broken minds or fleeing.
static func is_scattered(p: Variant) -> bool:
	if not MissionDirector._alive(p):
		return true
	var m: Person.Mind = (p as Person).mind
	return m in FestivalDirector.BROKE_MINDS or m == Person.Mind.FLEE


## How many goers are scattered now or have been: latched, so a goer who calms again stays counted.
func scattered() -> int:
	for i in goers.size():
		if is_scattered(goers[i]):
			_latched[_ids[i]] = true
	return _latched.size()


## How many of the goers make the share.
func needed() -> int:
	return ceili(SCATTER_SHARE * float(goers.size()) - 0.0001)


func _act(_rules: Rules) -> Status:
	return Status.DONE if not goers.is_empty() and scattered() >= needed() else Status.PENDING


## "Ruin the festival (+10) 2 / 5".
func hud_text(_rules: Rules) -> String:
	return "%s%s (+%d) %d / %d" % [def.text, trait_tag(), reward, scattered(), needed()]


## The label on the square, pointed at from the edge.
func _target_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if _square.has_area():
		out.append(MapTag.place(_square.get_center(), COLOR, String(def.params.get("label", "")), 0.0, true))
	return out
