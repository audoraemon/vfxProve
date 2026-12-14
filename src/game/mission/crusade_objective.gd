class_name CrusadeObjective
extends Objective
## The Crusade's one primary objective (Crusade War spec 0, 6.5): DONE the moment the director calls the field won (the host broken or the
## Champion felled), FAILED the moment it calls it lost (the gate, the host, dawn). Its row is the goal as the def words it ("Drive the
## crusade from <town> before dawn"); the four verb-only steps under it are the director's hud_rows(), ticked as their routes complete.
## The win is judged by the director before any loss (CW11), so the winning strike never also loses.


func _init() -> void:
	label = "Drive the crusade from the town"
	reason = "broken"


func check(rules: Rules) -> Status:
	var d := rules.director as CrusadeDirector if rules != null else null
	if d == null:
		return Status.PENDING
	match d.phase:
		CrusadeDirector.Phase.WON:
			reason = d.reason()
			return Status.DONE
		CrusadeDirector.Phase.LOST:
			reason = d.reason()
			return Status.FAILED
	return Status.PENDING


## The def's goal line (it names the besieged town), else the label.
func hud_text(rules: Rules) -> String:
	if rules != null and rules.mission != null and rules.mission.goal != "":
		return rules.mission.goal
	return label
