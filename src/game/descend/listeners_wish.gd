class_name ListenersWish
extends Wish
## "Let them hear my god" (Trait Wishes, Religious Night): cast a power in sight of a preaching crowd that turns LISTENERS of its
## listeners into Believers at one stop -- exactly what the trait's own cast does (ReligiousNightTrait.on_cast(), once a stop), so the
## wish is granted the moment the trait's most turned at one stop reaches LISTENERS. It fails when no preacher is left on his route
## (struck down, called to the rite, evacuated). Heard only when the trait is heard and a preacher is preaching, and never granted at the
## draw. The wisher is a lay citizen of no faith, never one of the trait's own people.

## Listeners one cast must turn.
const LISTENERS := ReligiousNightTrait.PREACH_TURN


func choose(crowd: Crowd, town: Town, rng: RandomNumberGenerator, taken: Array) -> bool:
	var tr := from_trait as ReligiousNightTrait
	if tr == null or not tr.heard() or not tr.preaching() or tr.most_turned >= LISTENERS:
		return false
	return super(crowd, town, rng, taken)


func _act(_rules: Rules) -> Status:
	var tr := from_trait as ReligiousNightTrait
	if tr == null:
		return Status.FAILED
	if tr.most_turned >= LISTENERS:
		return Status.DONE
	return Status.PENDING if tr.preaching() else Status.FAILED


## The preachers' crowds, pointed at from the edge.
func _target_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	var tr := from_trait as ReligiousNightTrait
	if tr != null:
		for at in tr.gatherings():
			out.append(MapTag.place(at, COLOR, "LISTENERS", 0.0, true))
	return out
