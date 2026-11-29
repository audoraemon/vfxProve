class_name TributeBoard
extends RefCounted
## The King's Tribute on the Tier 1 board (Tier 1 rework, Task 1): the board night's own setup, called from TierBook.board() for `tax_collector`. The single-star
## MissionBook.tax_collector() is untouched (W-R1). Three collectors walk their rounds from 0:00 (TributeDirector); the night is won when the coin the crown can
## still secure falls under its quota, lost when 50 is secured or dawn comes (QuotaObjective + the dawn clock). The shared Unseen reward is added last (G7).


static func apply(m: MissionDef) -> void:
	m.director = TributeDirector
	m.brief = PackedStringArray(["Three collectors walk their rounds for the crown.", "Keep half its tribute from the Treasury."])
	m.goal = "Stop the tribute: keep the crown from 50 of its 100 coin before dawn"
	m.goal_label = "The tribute is stopped"
	m.lose = "The crown secures 50 coin, or dawn comes"
	m.make_objectives = func() -> Array[Objective]:
		var out: Array[Objective] = [QuotaObjective.new("Stop the tribute", "quota", "Tribute"), ClockObjective.new(false, "Dawn", "dawn")]
		return out
	TierBook.with_unseen(m)
