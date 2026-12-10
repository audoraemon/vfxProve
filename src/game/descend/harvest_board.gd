class_name HarvestBoard
extends RefCounted
## The Broken Harvest on the Tier 1 board (Tier 1 rework): the board night's own setup, called from TierBook.board() for `spoiled_harvest`.
## The night runs on HarvestBoardDirector (a ledger of the crown's grain, three full granaries, their staged sacks and carters, no grain
## schedule); the single-star MissionBook.spoiled_harvest() and its HarvestDirector are untouched.


## The reserve's objective: a win ends the night "spoiled", a loss (the reserve secured) "fed" (THE CROWN IS FED), so a lost night does not wear the
## win's title. Rules reads `reason` right after check().
class Reserve extends QuotaObjective:
	func check(rules: Rules) -> Status:
		var st := super(rules)
		reason = "fed" if st == Status.FAILED else "spoiled"
		return st


static func apply(m: MissionDef, p: Dictionary) -> void:
	m.director = HarvestBoardDirector
	m.stretch = 1.0
	var quota := int(ScaleBook.knobs(p).get("quota", HarvestBoardDirector.QUOTA))
	var four := ScaleBook.knobs(p).has("store_spots") and (ScaleBook.knobs(p).store_spots as Array).size() == 4
	m.brief = PackedStringArray(["%s granaries hold the crown's grain." % ("Four" if four else "Three"), "Spoil it before the carts bring it in."])
	m.goal = "Spoil the crown's grain before %d of it reaches the Citadel" % quota
	m.goal_label = "The reserve is spoiled"
	m.lose = "%d of the grain reaches the Citadel, or dawn comes" % quota
	m.make_objectives = func() -> Array[Objective]:
		var out: Array[Objective] = [Reserve.new("Spoil the reserve", "spoiled", "Reserve"), ClockObjective.new(false, "Dawn", "dawn")]
		return out
	TierBook.with_unseen(m)
	ScaleBook.install_knobs(m, p)
