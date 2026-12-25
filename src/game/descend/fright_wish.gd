class_name FrightWish
extends Wish
## "Scare off the bully, unharmed" (v0.11 M3, mission spec §5, Fright): frighten the marked citizen -- he panics or runs for shelter
## (the Festival's broken minds, FestivalDirector.BROKE_MINDS) while he lives and is unhurt -- and it is granted. The town's own
## flight (FLEE, its evacuation) is not a fright. "Unharmed" is unhurt: a bully struck at all (his health below a citizen's full,
## Person.HEALTH_CITIZEN -- the frenzy powers panic him as they hit) fails it. His death first, or his leaving the town, fails it
## too; so does the wisher's death (Wish).

## The target's tag (v0.11 M3).
const LABEL := "BULLY"

## The bully (v0.11 M3); with several targets, the first.
var target: Person
## Everyone to frighten: the bully alone, or (Trait Wishes: params "count", "workers") several, each latched once frightened. Untyped: one
## who leaves the town is freed, and a typed array would not hold a freed body.
var targets: Array = []
## The targets frightened so far (by instance id): a latch stays though the mind calms.
var _latched := {}
## The targets' instance ids, taken at the draw (a freed body cannot be asked its id).
var _ids: Array[int] = []


## A lay wisher and the lay bully, or `count` of them (params "count"): two people or none (v0.11 M3), checked before either is taken, so a
## failed choose takes nobody. With the param "workers" the targets are the trait's own workers, all of them, and at least `count`
## must stand (Trait Wishes); a worker already frightened or hurt is no wish.
func choose(crowd: Crowd, town: Town, rng: RandomNumberGenerator, taken: Array) -> bool:
	var count := int(def.params.get("count", 1))
	if def.params.get("workers", false):
		var mine: Array = from_trait.people() if from_trait != null else []
		if mine.size() < count:
			return false
		for p: Person in mine:
			if p.health < Person.HEALTH_CITIZEN or p.mind in FestivalDirector.BROKE_MINDS:
				return false
		if not super(crowd, town, rng, taken):
			return false
		targets = mine
		taken.append_array(mine)
		target = targets[0]
		_take_ids()
		return true
	if Wish.lay(crowd, taken).size() < count + 1 or not super(crowd, town, rng, taken):
		return false
	for k in count:
		var who := Wish.pick_lay(crowd, rng, taken)
		if who == null:
			return false
		targets.append(who)
	target = targets[0]
	_take_ids()
	return true


func _take_ids() -> void:
	_ids.clear()
	for v: Variant in targets:
		_ids.append((v as Person).get_instance_id())


## The wisher and the targets, while their bodies are there (v0.11 M3).
func people() -> Array[Person]:
	var out := super()
	for v: Variant in targets:
		if is_instance_valid(v):
			out.append(v as Person)
	return out


## Mission Talk: everyone to frighten.
func talk_cast(cast: TalkCast) -> void:
	super(cast)
	for v: Variant in targets:
		_talk_put(cast, &"bully", v)


## Granted the moment every target is frightened while he lives unhurt; failed once any is dead or hurt -- judged before his mind, so
## a blow that panics him fails it rather than grants it (v0.11 M3). A target who was frightened and then left the town (his body
## freed) counts as freed, which is what the wish asks for; one who left before he was frightened fails it (Trait Wishes, spec 5.6).
func _act(_rules: Rules) -> Status:
	for i in targets.size():
		var v: Variant = targets[i]
		if not is_instance_valid(v):
			if not _latched.has(_ids[i] if i < _ids.size() else 0):
				return Status.FAILED
		elif not MissionDirector._alive(v) or (v as Person).health < Person.HEALTH_CITIZEN:
			return Status.FAILED
	var all := true
	for i in targets.size():
		var v: Variant = targets[i]
		if is_instance_valid(v):
			var p := v as Person
			if p.mind in FestivalDirector.BROKE_MINDS:
				_latched[p.get_instance_id()] = true
			all = all and _latched.has(p.get_instance_id())
	return Status.DONE if all and not targets.is_empty() else Status.PENDING


## BULLY on him while he is out of doors, pointed at from the edge: he walks the town, and the player must find him (v0.11 M3).
func _target_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	for v: Variant in targets:
		# The trait's own tag already marks its workers: the wish adds none beside it.
		if MissionDirector._alive(v) and not (v as Person).inside and not (from_trait != null and from_trait.people().has(v)):
			out.append(MapTag.person(v as Person, COLOR, String(def.params.get("label", LABEL)), true))
	return out
