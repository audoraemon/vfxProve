class_name ReunionWish
extends Wish
## "Let the lovers meet" (Trait Wishes, Festival Night), guarded mode: the wisher is a girl among the festival's goers, her father
## another goer of her household, and her lover a lay citizen outside the square, sent to wait just beyond its edge. While her father
## is by, nothing happens: she is not sent anywhere. Once he is gone (GoneWish.gone(): dead, gone from the town, frightened or
## sheltering -- latched), she walks to the lover, re-aimed every RETARGET while she is calm, and it is granted the moment she is
## within MEET_REACH of him. It fails when she dies (Wish) or the lover dies or leaves the town.
## params: "mode", "guarded" (the escort mode is a later task's: choose() is false for it).

## How near she must come to him, how far beyond the square's edge he waits, and how often she is re-aimed.
const MEET_REACH := 1.0
const LOVER_EDGE := 1.5
const RETARGET := 0.5
## She is re-aimed only when her goal is further than this from him: a walk begun again every half second goes nowhere.
const AIM_SLACK := 0.3

var father: Person
var lover: Person
## Where the lover waits.
var meet_at := Vector2.INF
var _father_gone := false
var _retarget_in := 0.0


func choose(crowd: Crowd, _town: Town, rng: RandomNumberGenerator, taken: Array) -> bool:
	_crowd = crowd
	if String(def.params.get("mode", "")) != "guarded" or from_trait == null:
		return false
	var square := City.current().landmark(&"market_square")
	if not square.has_area():
		return false
	# Households of two goers or more, in the crowd's order.
	var mine := from_trait.claimed()
	var homes := {}
	for p in Wish.lay(crowd, taken):
		if mine.has(p) and p.profile.family >= 0:
			if not homes.has(p.profile.family):
				homes[p.profile.family] = []
			homes[p.profile.family].append(p)
	var pairs: Array = []
	for h: Array in homes.values():
		for girl: Person in h:
			for dad: Person in h:
				if dad != girl and not GoneWish.gone(dad, true):
					pairs.append([girl, dad])
	if pairs.is_empty():
		return false
	var pair: Array = pairs[rng.randi_range(0, pairs.size() - 1)]
	var held := taken.duplicate()
	held.append_array(mine)
	var pool: Array[Person] = []
	for p in Wish.lay(crowd, held):
		if not square.has_point(p.ground_pos):
			pool.append(p)
	if pool.is_empty():
		return false
	var first := rng.randi_range(0, pool.size() - 1)
	for k in pool.size():
		var cand := pool[(first + k) % pool.size()]
		var spot := _meeting_point(crowd, square, cand.ground_pos)
		if spot != Vector2.INF:
			wisher = pair[0]
			father = pair[1]
			lover = cand
			meet_at = spot
			FestivalDirector.send_to(lover, meet_at)
			taken.append_array([wisher, father, lover])
			return true
	return false


## A walkable point LOVER_EDGE outside the edge of `square` nearest `from`, outside it; INF for none.
static func _meeting_point(crowd: Crowd, square: Rect2, from: Vector2) -> Vector2:
	var edge := Vector2(clampf(from.x, square.position.x, square.end.x), clampf(from.y, square.position.y, square.end.y))
	var out := from - edge
	if out == Vector2.ZERO:
		# Inside the square: out through the nearest side.
		var sides := [[from.x - square.position.x, Vector2.LEFT], [square.end.x - from.x, Vector2.RIGHT],
			[from.y - square.position.y, Vector2.UP], [square.end.y - from.y, Vector2.DOWN]]
		sides.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		out = sides[0][1]
		edge = from + out * sides[0][0]
	var at := edge + out.normalized() * LOVER_EDGE
	if crowd._grid != null:
		at = crowd._grid.nearest_walkable(at)
	return at if at != Vector2.INF and not square.has_point(at) else Vector2.INF


func people() -> Array[Person]:
	var out := super()
	for p: Variant in [father, lover]:
		if is_instance_valid(p):
			out.append(p as Person)
	return out


## Whether her father has gone, latched.
func father_gone() -> bool:
	if not _father_gone and GoneWish.gone(father, true):
		_father_gone = true
	return _father_gone


## Once her father is gone she is sent to the lover every RETARGET while she is calm.
func step(_rules: Rules, delta: float) -> void:
	if status != Status.PENDING or not father_gone():
		return
	_retarget_in -= delta
	if _retarget_in > 0.0:
		return
	_retarget_in = RETARGET
	if MissionDirector._alive(wisher) and MissionDirector._alive(lover) and wisher.mind == Person.Mind.CALM 			and wisher.goal().distance_to(lover.ground_pos) > AIM_SLACK:
		FestivalDirector.send_to(wisher, lover.ground_pos)


func _act(_rules: Rules) -> Status:
	var gone := father_gone()
	if not MissionDirector._alive(lover):
		return Status.FAILED
	if gone and MissionDirector._alive(wisher) and wisher.ground_pos.distance_to(lover.ground_pos) <= MEET_REACH:
		return Status.DONE
	return Status.PENDING


## GIRL on the wisher in place of WISH, FATHER while he is by, LOVER.
func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if status != Status.PENDING:
		return out
	if MissionDirector._alive(wisher) and not wisher.inside:
		out.append(MapTag.person(wisher, COLOR, "GIRL", true))
	if not father_gone() and MissionDirector._alive(father) and not father.inside:
		out.append(MapTag.person(father, COLOR, "FATHER", true))
	if MissionDirector._alive(lover) and not lover.inside:
		out.append(MapTag.person(lover, COLOR, "LOVER", true))
	return out
