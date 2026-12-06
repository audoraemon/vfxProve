class_name GoneWish
extends Wish
## "Drive the festival master out" (Trait Wishes): one marked person must be gone -- dead, gone from the town, or turned by the god
## (RescueWish.turned_man(): panicking, fleeing, confused, whispered, compelled, fighting, held), and, when the wish is guarding,
## sheltering too. It is granted the first frame he is gone and stays granted; it never fails but by its wisher. Nothing waits: he
## is as gone the moment he is frightened as when he is dead.
## params: "label", the target's tag; "from", "goers" (a living goer of the trait whose night hears it), "soldier" (one of
## PunishWish.soldiers()) or "miller" (RivalWish: any lay townsman); "edge", the tag pointed at from the screen's edge; "guarding", a man running for shelter is gone too.

var target: Person
## Which men count as gone: with `guarding` a man who runs for shelter too.
var guarding := false
var _gone := false


## `p` is gone (a Variant: a freed body is not a Person any more): freed or dead, turned by the god, and with `guarding` sheltering.
static func gone(p: Variant, guarding_too: bool) -> bool:
	if not MissionDirector._alive(p):
		return true
	var q := p as Person
	return RescueWish.turned_man(q) or (guarding_too and q.mind == Person.Mind.SHELTER)


func choose(crowd: Crowd, town: Town, rng: RandomNumberGenerator, taken: Array) -> bool:
	_crowd = crowd
	guarding = bool(def.params.get("guarding", false))
	var held := taken.duplicate()
	if from_trait != null:
		held.append_array(from_trait.claimed())
	var pool: Array[Person] = []
	match String(def.params.get("from", "")):
		"goers":
			if from_trait == null:
				return false
			var mine := from_trait.claimed()
			for p in Wish.lay(crowd, taken):
				if mine.has(p) and not gone(p, guarding):
					pool.append(p)
		"soldier":
			for p in PunishWish.soldiers(crowd, held):
				if not gone(p, guarding):
					pool.append(p)
		"miller":  # (WR-7, RivalWish) any lay townsman but the wisher, who is taken out of the pool below
			for p in Wish.lay(crowd, held):
				if not gone(p, guarding) and not Walls.outside(p.ground_pos):  # (one already beyond the walls is no prayer)
					pool.append(p)
			if pool.size() < 2:
				return false
	# Wisher and target both found before either is taken.
	if pool.is_empty() or Wish.lay(crowd, held).is_empty() or not super(crowd, town, rng, taken):
		return false
	pool.erase(wisher)  # (only a lay pool can hold him)
	target = pool[rng.randi_range(0, pool.size() - 1)]
	taken.append(target)
	return true


func people() -> Array[Person]:
	var out := super()
	var v: Variant = target
	if is_instance_valid(v):
		out.append(v as Person)
	return out


## Granted the first frame he is gone; latched.
func _act(_rules: Rules) -> Status:
	if not _gone and gone(target, guarding):
		_gone = true
	return Status.DONE if _gone else Status.PENDING


func _target_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if MissionDirector._alive(target) and not target.inside:
		out.append(MapTag.person(target, COLOR, String(def.params.get("label", "")), bool(def.params.get("edge", false))))
	return out
