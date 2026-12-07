class_name LambBoard
extends RefCounted
## The Lost Lamb on the Tier 1 board (Tier 1 rework, groundwork G3; plan L-R1, L-R4): the board night's own setup, called from TierBook.board() for `lost_lamb`.
## A LambBoardDirector in place of LostLambDirector (two ways out, an acolyte who guides himself, a Church investigator), the Warning's stretch of 1.0,
## the board's own words, and the shared Unseen reward. MissionBook.lost_lamb(), the single-star Lost Lamb, is untouched.


static func apply(m: MissionDef, p: Dictionary) -> void:
	m.director = LambBoardDirector
	m.stretch = 1.0
	m.brief = PackedStringArray(["A runaway acolyte hides.", "Get him out by a clear gate."])
	m.goal = "Get the acolyte out by a clear gate"
	m.goal_label = "The lamb is free"
	m.lose = "He is taken to the Temple, he dies, or dawn comes"
	m.make_objectives = func() -> Array[Objective]:
		var out: Array[Objective] = [EscortObjective.new("Get the acolyte out", "lamb_out", "lamb_taken", "lamb"),
			ClockObjective.new(false, "Dawn", "dawn")]
		return out
	TierBook.with_unseen(m)
	ScaleBook.install_knobs(m, p)
