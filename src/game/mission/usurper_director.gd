class_name UsurperDirector
extends MissionDirector
## The Usurper (Tier 2 plan 2): a stub until its own task fills it (Task 1B registers it, so the four missions' branches never edit the shared
## files). Its def is the Tier 2 frame with the watch Lantern and only the clock's loss.

## Whether the mission always plays by day (MissionBook.day_only(), GodNight.look_for).
const DAY_ONLY := false

## A test sets it in Kit.world()'s `before`; -1 draws from NightVariety.
static var forced_layout := -1


static func make_def() -> MissionDef:
	var m := MissionBook._tier2(MissionBook.USURPER, "The Usurper", PackedStringArray(["Two rivals want the Citadel.",
		"Act before dawn."]))
	m.slots = 4
	m.goal = "The Usurper: not built yet"
	m.goal_label = "The Usurper"
	m.lose = "Dawn comes"
	m.default_loadout = PackedStringArray(["doom", "slumber", "wisp", "smite"])
	m.director = UsurperDirector
	m.lantern = LanternWatch.KIND_WATCH
	m.make_objectives = func() -> Array[Objective]:
		var out: Array[Objective] = [ClockObjective.new(false, "Dawn", "dawn")]
		return out
	return m
