class_name RowRuinWish
extends Wish
## "Let the wind take the lord's row" (Trait Wishes, Dry Wind): three houses standing in a row along one street must all be down, by
## any means -- the wind's carried fire included (a fire the player lit counts as the player's; the trait never starts one). It never fails
## but by its wisher. params: "label", the tag of each house still standing.

## A row is this many houses.
const ROW_COUNT := 3
## The most street between two neighbours' footprints, and the most their centres may be offset across the street (ground units).
const ROW_SPAN := 4.0
const ROW_ALIGN := 1.0

var row: Array[Structure] = []


## Every row of `ROW_COUNT` standing dwellings (RuinWish.fits "house") none of which is in `taken`: each neighbour follows the last along
## the town's x axis or its y axis, across a street of at most ROW_SPAN, their centres aligned within ROW_ALIGN.
static func rows(town: Town, taken: Array) -> Array:
	var houses: Array[Structure] = []
	for s: Structure in town._built:
		if is_instance_valid(s) and not s.destroyed and not taken.has(s) and RuinWish.fits(s, "house"):
			houses.append(s)
	var out := []
	for axis in [Vector2.RIGHT, Vector2.DOWN]:
		for a in houses:
			for b in _next(a, houses, axis):
				for c in _next(b, houses, axis):
					out.append([a, b, c])
	return out


## The houses that follow `s` along `axis` across a street.
static func _next(s: Structure, houses: Array[Structure], axis: Vector2) -> Array[Structure]:
	var out: Array[Structure] = []
	var across := Vector2(axis.y, axis.x)
	for o in houses:
		if o == s:
			continue
		var gap := (o.footprint.position - s.footprint.end).dot(axis)
		var off := absf((o.center() - s.center()).dot(across))
		if gap >= 0.0 and gap <= ROW_SPAN and off <= ROW_ALIGN:
			out.append(o)
	return out


func choose(crowd: Crowd, town: Town, rng: RandomNumberGenerator, taken: Array) -> bool:
	var found := rows(town, taken)
	if found.is_empty() or not super(crowd, town, rng, taken):
		return false
	var pick: Array = found[rng.randi_range(0, found.size() - 1)]
	row.clear()
	for s: Structure in pick:
		row.append(s)
		taken.append(s)
	return true


func places() -> Array[Structure]:
	return row.duplicate()


## Granted the moment the whole row is down.
func _act(_rules: Rules) -> Status:
	if row.is_empty():
		return Status.PENDING
	for s in row:
		if is_instance_valid(s) and not s.destroyed:
			return Status.PENDING
	return Status.DONE


func _target_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	for s in row:
		if is_instance_valid(s) and not s.destroyed:
			out.append(MapTag.place(s.center(), COLOR, String(def.params.get("label", "")), s.height, true))
	return out
