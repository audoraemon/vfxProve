class_name LambBoard
extends RefCounted
## The Lost Lamb on the Tier 1 board (Tier 1 rework, groundwork G3; plan L-R1, L-R4): the board night's own setup, called from TierBook.board() for `lost_lamb`.
## A LambBoardDirector in place of LostLambDirector (two ways out, an acolyte who guides himself, a Church investigator), the Warning's stretch of 1.0,
## the board's own words, and the shared Unseen reward. MissionBook.lost_lamb(), the single-star Lost Lamb, is untouched.
## Tier 2 (Mission Cards §6.4): the profile's knobs (`faithful_count`, `need`, `searchers`, ...) go on the director; `need` is the objective's too, and the
## words speak of the faithful. At Tier 1 there are no knobs and nothing here changes.


static func apply(m: MissionDef, p: Dictionary) -> void:
	m.director = LambBoardDirector
	m.stretch = 1.0
	m.brief = PackedStringArray(["A runaway acolyte hides.", "Get him out by a clear gate."])
	m.goal = "Get the acolyte out by a clear gate"
	m.goal_label = "The lamb is free"
	m.lose = "He is taken to the Temple, he dies, or dawn comes"
	var need := int(p.get("need", 1))
	var label := "Get the acolyte out"
	if int(p.get("faithful_count", 1)) > 1:
		var n := int(p.get("faithful_count", 1))
		m.brief = PackedStringArray(["%s faithful hide; the Temple's searchers follow." % _word(n).capitalize(), "Get %s of them out by a clear gate." % _word(need)])
		m.goal = "Get %s of the %s faithful out by a clear gate" % [_word(need), _word(n)]
		m.goal_label = "The faithful are free"
		m.lose = "%s can no longer get out (taken to the Temple or dead), or dawn comes" % ("Too many" if n - need > 1 else "Two")
		label = "Get %s of %s out" % [_word(need), _word(n)]
	m.make_objectives = func() -> Array[Objective]:
		var out: Array[Objective] = [EscortObjective.new(label, "lamb_out", "lamb_taken", "lamb", need),
			ClockObjective.new(false, "Dawn", "dawn")]
		return out
	TierBook.with_unseen(m)
	ScaleBook.install_knobs(m, p)


## A small count in words.
static func _word(n: int) -> String:
	return ["none", "one", "two", "three", "four", "five"][n] if n >= 0 and n <= 5 else str(n)
