class_name ReserveWish
extends MissionWish
## "Let no load reach the Citadel all night" (The Crown Shall Starve, WR-7, spec §8.3): a keep wish on the Harvest's reserve. It is held while
## the director's secured() is 0 and fails the moment a load is secured. When nothing is left that could be secured (attainable() 0: every
## store and staged load lost, nothing on the road) the wish is granted at once, irreversibly, without waiting for the ascent. bind() takes it
## only while a load could still be secured (R5): a reserve already empty, or already secured from, gives it nothing to keep.
## No params: it names no place or person, so its only tag is the wisher's.

var _director: MissionDirector
var _failed := false
var _early := false


func bind(director: MissionDirector, _taken: Array = []) -> bool:
	if not (director.has_method("secured") and director.has_method("attainable")):
		return false
	if int(director.call("secured")) > 0 or int(director.call("attainable")) <= 0:
		return false
	_director = director
	return true


## Re-reads the ledger: a load secured breaks the wish for good; nothing left to secure grants it for good.
func _look() -> void:
	if _director == null or _failed or _early:
		return
	if int(_director.call("secured")) > 0:
		_failed = true
	elif int(_director.call("attainable")) <= 0:
		_early = true


func held() -> bool:
	_look()
	return _director != null and not _failed


func _act(_rules: Rules) -> Status:
	_look()
	if _failed:
		return Status.FAILED
	return Status.DONE if _early else Status.PENDING


## One plain line for the results when the wish failed or was left unanswered (C15); "" once granted or while held.
func why_not() -> String:
	if status == Objective.Status.DONE or (status == Objective.Status.PENDING and held()):
		return ""
	return "A load reached the Citadel"
