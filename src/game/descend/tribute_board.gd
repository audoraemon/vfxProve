class_name TributeBoard
extends RefCounted
## The King's Tribute on the Tier 1 board (Tier 1 rework, Task 1): the board night's own setup, called from TierBook.board() for `tax_collector`. The single-star
## MissionBook.tax_collector() is untouched (W-R1). Three collectors walk their rounds from 0:00 (TributeDirector); the night is won when the coin the crown can
## still secure falls under its quota, lost when its quota (drawn each night, T1-R14) is secured or dawn comes (QuotaObjective + the dawn clock). The shared Unseen reward is added last (G7).


static func apply(m: MissionDef, p: Dictionary) -> void:
	m.director = TributeDirector
	m.brief = PackedStringArray(["Three collectors walk their rounds for the crown.", "Keep its tribute from the Treasury."])
	m.goal = "Stop the tribute: keep the crown short of its quota before dawn"
	m.goal_label = "The tribute is stopped"
	m.lose = "The crown secures its quota, or dawn comes"
	m.make_objectives = func() -> Array[Objective]:
		var out: Array[Objective] = [QuotaObjective.new("Stop the tribute", "quota", "Tribute"), ClockObjective.new(false, "Dawn", "dawn")]
		return out
	if m.tier >= 2:
		m.stretch = 1.0  # (Mission Cards §5) the events keep Tier 1 times; only dawn moves
	TierBook.with_unseen(m)
	ScaleBook.install_knobs(m, p)
