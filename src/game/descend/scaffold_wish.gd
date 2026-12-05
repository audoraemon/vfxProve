class_name ScaffoldWish
extends Wish
## "Bring down the scaffold" (Trait Wishes, Bell Under Repair): hit the bell tower -- any harm, a blow or a fire -- and the scaffold on it
## comes down (BellRepairTrait.drop_scaffold()): the bellkeeper's climb is the town's own again, and the workers who stood on it die in
## the fall. The tower itself stands and the bell rings as ever; only the x3 climb is over. The wish is granted the first frame the tower
## is hit, burning or destroyed. Only a wish heard this night brings the scaffold down. It never fails, but by its wisher's death.

## The tower, the wish's one building.
var tower: Structure
var _trait: BellRepairTrait


## A lay wisher, and a bell tower that stands whole and cold and is no other wish's: false for any town that cannot give both.
func choose(crowd: Crowd, town: Town, rng: RandomNumberGenerator, taken: Array) -> bool:
	_trait = from_trait as BellRepairTrait
	if _trait == null:
		return false
	var st := _trait.tower()
	if st == null or st.destroyed or st.hp < st.max_hp or taken.has(st) or _burning(crowd, st):
		return false
	if not super(crowd, town, rng, taken):
		return false
	tower = st
	taken.append(st)
	_trait.hide_scaffold_tag = true  # this wish draws the tag, in its own colour
	return true


static func _burning(crowd: Crowd, s: Structure) -> bool:
	return crowd.fires != null and crowd.fires.is_burning(s)


func places() -> Array[Structure]:
	var out := super()
	if is_instance_valid(tower):
		out.append(tower)
	return out


## Granted the first frame the tower is harmed, set alight or down: the scaffold falls with it.
func _act(_rules: Rules) -> Status:
	if not is_instance_valid(tower) or _trait == null:
		return Status.PENDING
	if tower.destroyed or tower.hp < tower.max_hp or _burning(_crowd, tower):
		_trait.drop_scaffold()
		return Status.DONE
	return Status.PENDING


## A failed wish (its wisher died) gives the trait's own tag back.
func check(rules: Rules) -> Status:
	var was := status
	var s := super(rules)
	if was == Status.PENDING and s == Status.FAILED and _trait != null and not _trait.scaffold_down:
		_trait.hide_scaffold_tag = false
	return s


## SCAFFOLD on the tower, pointed at from the edge.
func _target_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if is_instance_valid(tower):
		out.append(MapTag.place(tower.footprint.get_center(), COLOR, String(def.params.get("label", "SCAFFOLD")), tower.height))
	return out
