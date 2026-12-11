class_name CubeObjective
extends Objective
## The Cube's win (Cube Awaken §5.2): the Sapling ripens before dawn; until then it stays PENDING, so dawn is the only loss. While the plan
## holds the night its line says so (the HUD's one place for it).


func _init() -> void:
	label = "Grow the Sapling"
	reason = "ripened"


func check(rules: Rules) -> Status:
	var d := rules.director as CubeDirector if rules != null else null
	return Status.DONE if d != null and d.growth != null and d.growth.ripe() else Status.PENDING


func hud_text(rules: Rules) -> String:
	var d := rules.director as CubeDirector if rules != null else null
	if d != null and d.phase == CubeDirector.Phase.PLAN:
		return CubeDirector.PLANNING
	return label
