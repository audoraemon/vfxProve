class_name HiddenFaithWish
extends KeepPlaceWish
## The Hidden Faith (spec §8.5): KeepPlaceWish on the First Prayers shrine, with its own reason line (ruling C15).


## One plain line for why the wish failed or went unanswered; "" while it is granted.
func why_not() -> String:
	if status == Status.DONE:
		return ""
	if not MissionDirector._alive(wisher):
		return "The one who prayed for it died"
	if _director != null and _director.has_method("report_started") and bool(_director.call("report_started")):
		return "A Faithful saw someone go down the well"
	if _harmed or (target != null and Wish.harmed(null, _crowd, target, _blighted)):
		return "The shrine was harmed"
	return "The night ended before the shrine was safe"
