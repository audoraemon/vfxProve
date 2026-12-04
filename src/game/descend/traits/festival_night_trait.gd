class_name FestivalNightTrait
extends CivTrait
## Festival Night (Civilization Traits §5.1): the town holds a feast. FESTIVAL_SHARE of the calm lay citizens go to the market
## square and stay, so the outskirts are nearly empty (use it: a death out there goes unseen, one strike in the packed square hits
## many) and the square holds hundreds of eyes (lose to it: anything cast there is seen). The gathering is the Festival mission's own
## (FestivalDirector.gather_pool() and send_to()). It reserves no one (ruling R13): the people it moves stay free for directors.
## Gain: a death outside the square that no witness saw. Cost: a sign that added suspicion whose witness stands in the square.

## The share of the eligible citizens who go to the square.
const FESTIVAL_SHARE := 0.6
## The mood the night's music takes.
const MOOD := &"festival"

## Who went to the square (untyped: one who dies or leaves is freed, and a typed array would not hold a freed body).
var goers: Array = []
var _crowd: Crowd
var _square := Rect2()
## Where deaths outside the square fell and have not been judged yet (judged in step(), as GazeMeter does).
var _deaths: Array[Vector2] = []


func setup(crowd: Crowd, _town: Town, director: MissionDirector, rng: RandomNumberGenerator) -> void:
	_crowd = crowd
	_square = City.current().landmark(&"market_square")
	if not _square.has_area():
		return
	var c := _square.get_center()
	var held: Array = director.reserved if director != null else []
	var pool := FestivalDirector.gather_pool(crowd, held, c)
	# The outskirts empty out: which citizens go is the night's draw, not who happens to stand nearest.
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := pool[i]
		pool[i] = pool[j]
		pool[j] = swap
	for p in pool.slice(0, ceili(pool.size() * FESTIVAL_SHARE)):
		goers.append(p)
		FestivalDirector.send_to(p, crowd._spot_near(c, _square.size.x * 0.4, rng))


## The living goers (Trait Wishes): the festival's own wishes reach them, no other wish does.
func claimed() -> Array:
	var out: Array = []
	for p in goers:
		if MissionDirector._alive(p):
			out.append(p)
	return out


func on_killed(e: DummyEnemy, _kind: StringName) -> void:
	if _square.has_area() and not _square.has_point(e.ground_pos):
		_deaths.append(e.ground_pos)


## Each death noted outside the square is judged as GazeMeter judges one: unseen when Crowd.nearest_witness() finds no one, and not
## while the crowd is still judging a Silent Doom's victims (a cast's victims never witness each other).
func step(_rules: Rules, _delta: float) -> void:
	if _deaths.is_empty() or _crowd == null or not _crowd._doomed.is_empty():
		return
	for at in _deaths:
		if _crowd.nearest_witness(at) == null:
			gain += 1
	_deaths.clear()


func on_sign(witness: Person, _points: Array[Vector2], _look: StringName, _heard: bool, _added: float) -> void:
	if _square.has_area() and is_instance_valid(witness) and _square.has_point(witness.ground_pos):
		cost += 1


func music_mood() -> StringName:
	return MOOD


func gain_text() -> String:
	return "%d deaths unseen in the empty streets" % gain


func cost_text() -> String:
	return "%d signs seen in the square" % cost
