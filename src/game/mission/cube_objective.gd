class_name CubeObjective
extends Objective
## The Cube's win (Cube Awaken §5.2): the chamber's tree (its `stage`) ripens before dawn; until then it stays PENDING, and it fails
## with the director's own loss (CubeDirector.lost_reason(): too few believers left to ripen it). While the plan holds the night its line says so (the HUD's one place for it).


func _init() -> void:
	label = "Grow the Sapling"
	reason = "ripened"


func check(rules: Rules) -> Status:
	var d := rules.director as CubeDirector if rules != null else null
	if d == null or d.growth == null:
		return Status.PENDING
	label = "Grow the %s" % d.chamber.stage
	if d.growth.ripe():
		reason = "ripened"
		return Status.DONE
	var lost := d.lost_reason()
	if lost != "":
		reason = lost
		return Status.FAILED
	return Status.PENDING


func hud_text(rules: Rules) -> String:
	var d := rules.director as CubeDirector if rules != null else null
	if d != null and d.phase == CubeDirector.Phase.PLAN:
		return CubeDirector.PLANNING
	return "Grow the %s" % d.chamber.stage if d != null and d.chamber != null else label
