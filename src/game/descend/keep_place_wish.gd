class_name KeepPlaceWish
extends MissionWish
## A keep wish on one building (spec §6.2, §7.2): it is never harmed -- no blow, no fire, no rot (Wish.harmed()) -- through the ascent.
## It is held while the building stands whole and fails the first moment it is harmed; Descent.close() grants it on the ascent.
## params: "place" -- "temple", "poor_house", "granary", "shelter" or "shrine" (bind() resolves it, spec §8 and §11) -- and "label", its tag's
## words. The shrine also fails when a report starts (the director's report_started(), the Hidden Faith's rule); a granary also fails when
## its director says it is ruined (ruined(): the Harvest's rot, which the building itself never shows).

## How far from a granary's door the poor house may stand (spec §11.3).
const POOR_R := 6.0
## How far from a focus point a general house may stand (Shared Wish Pool spec 6.3); the Harvest keeps POOR_R, the Lamb has no limit.
const FOCUS_R := 8.0

var target: Structure
var _harmed := false


## The building `place` names, from the director and the town; null when the town cannot give it. The director's own accessors are read
## when it has them (granaries(), hide_spot(), shrine(): the missions' tasks add them); nothing is changed.
func resolve(director: MissionDirector, place: String, taken: Array = []) -> Structure:
	match place:
		"temple":
			for s: Structure in _town._built:
				if is_instance_valid(s) and not s.destroyed and s.role == &"temple":
					return s
		"granary":
			var pool := _granaries(director)
			if not pool.is_empty():
				return pool[rng.randi_range(0, pool.size() - 1)]
		"house", "shelter", "poor_house":  # the two old names are this one place (same result on their homes)
			return _house(director, taken)
		"shrine":
			if director.has_method("shrine"):
				var s := director.call("shrine") as Structure
				if is_instance_valid(s) and not s.destroyed:
					return s
	return null


func bind(director: MissionDirector, taken: Array = []) -> bool:
	target = resolve(director, String(def.params.get("place", "")), taken)
	if target == null:
		return false
	_listen_blight()
	_director = director
	return true


var _director: MissionDirector


## A structure's front door, off its +y face (as MissionDirector._front_of()).
static func door_of(s: Structure) -> Vector2:
	return s.center() + Vector2(0.0, s.footprint.size.y * 0.5 + 0.5)


func _granaries(director: MissionDirector) -> Array[Structure]:
	var out: Array[Structure] = []
	if director.has_method("granaries"):
		for s: Structure in director.call("granaries"):
			if is_instance_valid(s) and not s.destroyed:
				out.append(s)
	return out


## The reach a house may stand from a focus point: the Harvest's POOR_R, the Lamb's whole town, else FOCUS_R.
func focus_r(director: MissionDirector) -> float:
	if director.has_method("granaries"):
		return POOR_R
	if director.has_method("hide_spot"):
		return INF
	return FOCUS_R


## A standing dwelling near a focus point of the director (wish_focus()), drawn with `rng` (no draw for a single point); each point in turn
## from the drawn one until a dwelling stands near it. null for none.
func _house(director: MissionDirector, taken: Array) -> Structure:
	var focus := director.wish_focus()
	if focus.is_empty():
		return null
	var start := rng.randi_range(0, focus.size() - 1) if focus.size() > 1 else 0
	for k in focus.size():
		var at := focus[(start + k) % focus.size()]
		if not at.is_finite():
			continue
		var best := _dwelling_near(director, at, focus_r(director), taken)
		if best != null:
			return best
	return null


## The standing dwelling nearest `at` within `reach` that no other wish or the director set aside, and that is no granary (the Harvest's
## granaries are houses it took); null for none.
func _dwelling_near(director: MissionDirector, at: Vector2, reach: float, others: Array = []) -> Structure:
	var best: Structure = null
	var taken := _granaries(director)
	for s: Structure in _town._built:
		if not is_instance_valid(s) or s.destroyed or not RuinWish.fits(s, "house") or director.reserved_places.has(s) or taken.has(s) or others.has(s):
			continue
		var d := s.center().distance_to(at)
		if d <= reach and (best == null or d < best.center().distance_to(at)):
			best = s
	return best


## Harmed, latched: a repaired or cooled building does not restore a failed wish.
func _check_harm() -> bool:
	if _harmed:
		return true
	if target != null and Wish.harmed(null, _crowd, target, _blighted):
		_harmed = true
	elif _director != null and String(def.params.get("place", "")) == "granary" and _director.has_method("ruined") \
			and bool(_director.call("ruined", target)):
		_harmed = true  # the crown's grain rots without the building being blighted: the director's own Blight path (the Harvest)
	elif _director != null and String(def.params.get("place", "")) == "shrine" and _director.has_method("report_started") \
			and bool(_director.call("report_started")):
		_harmed = true
	return _harmed


func held() -> bool:
	return target != null and not _check_harm()


## Mission Talk: the building is what a danger near is feared for.
func talk_cast(cast: TalkCast) -> void:
	super(cast)
	if is_instance_valid(target):
		cast.places.append(target.center())


## The harm already noted, not held(): that one notes a new harm, and the talk only reads.
func _talk_held() -> bool:
	return target != null and not _harmed


func places() -> Array[Structure]:
	var out := super()
	if is_instance_valid(target):
		out.append(target)
	return out


func _act(_rules: Rules) -> Status:
	return Status.FAILED if target != null and _check_harm() else Status.PENDING


func _target_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if is_instance_valid(target) and not target.destroyed:
		out.append(MapTag.place(target.center(), COLOR, String(def.params.get("label", "")), target.height, true))
	return out


## One plain reason line for a failed or unanswered wish (Wish Rework C15); "" while it is held or granted.
func why_not() -> String:
	if status == Status.DONE or (status == Status.PENDING and held()):
		return ""
	match String(def.params.get("place", "")):
		"shelter":
			return "The house that sheltered him was harmed"
		"poor_house":
			return "The poor house was harmed"
		"house":
			# Shared Wish Pool P4: a general house is named by its label (the widow's, the poor man's), in the wisher's terms.
			var home := String(def.params.get("label", "house")).to_lower()
			return "The %s was harmed" % home if _harmed else "The %s was not kept whole to the end" % home
		"granary":
			if _director != null and target != null and is_instance_valid(target) and not target.destroyed and _director.has_method("ruined") and bool(_director.call("ruined", target)) and target.hp >= target.max_hp:
				return "The farmer's granary rotted"
			return "The farmer's granary was ruined"
		"shrine":
			if _director != null and _director.has_method("report_started") and bool(_director.call("report_started")):
				return "A report was made"
	var name := String(def.params.get("label", "the place")).to_lower()
	return "The %s was harmed" % name if _harmed else "The %s was not kept whole to the end" % name
