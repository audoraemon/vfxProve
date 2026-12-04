class_name SignWish
extends Wish
## "Show me a sign" (v0.11 M1, spec §5.3, Sign): any power cast within REACH of the wisher while they live and can see it --
## out of doors -- grants it.
## Trait Wishes (Curfew), param "at_home": the wisher is kept at home all night (CurfewTrait.wish_keep) and sees from his window: a cast
## within REACH of his house, while it stands, grants it; the house down and he out alive, the ordinary rule holds.

const REACH := 4.0

## The house the wisher is kept in ("at_home"), the standing, non-walkable house nearest his home point.
var home: Structure
var _seen := false


func choose(crowd: Crowd, town: Town, rng: RandomNumberGenerator, taken: Array) -> bool:
	if not bool(def.params.get("at_home", false)):
		return super(crowd, town, rng, taken)
	var curfew := from_trait as CurfewTrait
	if curfew == null:
		return false
	_crowd = crowd
	var held := taken.duplicate()
	held.append_array(curfew.claimed())
	var houses := CurfewTrait.standing_houses(crowd)
	var pool: Array[Person] = []
	var homes := {}
	for p in Wish.lay(crowd, held):
		var h := CurfewTrait._nearest(houses, p.profile.home)
		if h != null and not held.has(h):
			pool.append(p)
			homes[p] = h
	if pool.is_empty():
		return false
	wisher = pool[rng.randi_range(0, pool.size() - 1)]
	home = homes[wisher]
	taken.append_array([wisher, home])
	curfew.wish_keep[wisher] = home
	return true


## The house, set aside from the director's own choices.
func places() -> Array[Structure]:
	var out: Array[Structure] = []
	if home != null:
		out.append(home)
	return out


func _standing() -> bool:
	return is_instance_valid(home) and not home.destroyed


## The window, pointed at from the screen's edge, while the house stands.
func _target_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if _standing():
		out.append(MapTag.place(home.center(), COLOR, "WINDOW", home.height, true))
	return out


func on_cast(_key: String, at: Vector2) -> void:
	if _standing() and MissionDirector._alive(wisher) and home.distance_to(at) <= REACH:
		_seen = true
	if MissionDirector._alive(wisher) and not wisher.inside and wisher.ground_pos.distance_to(at) <= REACH:
		_seen = true


func _act(_rules: Rules) -> Status:
	return Status.DONE if _seen else Status.PENDING
