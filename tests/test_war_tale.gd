extends RefCounted
## WarTale: which part of the battle it is, from made-up counts (docs/superpowers/specs/2027-01-02-war-sound-in-a-mans-ears.md).


## `seconds` of the same counts; returns the part at the end.
static func _go(tale: WarTale, seconds: float, fighting := 0, broken := 0, gap := INF, over := false, shots := 0.0) -> WarTale.Part:
	var left := 0.0
	for i in int(seconds / 0.1):
		left += shots * 0.1
		while left >= 1.0:
			tale.shot()
			left -= 1.0
		tale.tell(0.1, fighting, broken, gap, over)
	return tale.part


static func run(t) -> void:
	var tale := WarTale.new()
	t.check(_go(tale, 20.0) == WarTale.Part.WAITING and not tale.held, "nobody near: the wait")
	t.check(_go(tale, 5.0, 0, 0, INF, false, 1.0) == WarTale.Part.WAITING, "a few single shots are not yet a rain")
	t.check(_go(tale, 5.0, 0, 0, INF, false, 6.0) == WarTale.Part.ARROWS, "six a second are")
	t.check(_go(tale, 4.0) == WarTale.Part.WAITING, "and it stops with them")
	_go(tale, 1.0, 0, 0, 30.0)
	var calm := tale.fear
	_go(tale, 1.0, 0, 0, 11.0)
	t.check(calm == float(WarTale.FEAR[WarTale.Part.WAITING]) and tale.fear == 0.5 and not tale.held, "they come nearer, and fear grows")
	_go(tale, 1.0, 0, 0, 4.0)
	t.check(tale.fear == 1.0 and tale.held and float(tale.beds().host) < 0.1, "the lines are about to meet: nobody makes a sound")
	_go(tale, WarTale.BREATH_FOR, 0, 0, 4.0)
	t.check(not tale.held, "but not for ever, if they do not meet")
	_go(tale, 1.0, 0, 0, 20.0)
	_go(tale, 0.5, 0, 0, 4.0)
	t.check(tale.held, "drawn apart and come again, they hold it again")
	t.check(_go(tale, 0.2, 30, 0, 1.0) == WarTale.Part.CLASH and not tale.held, "they meet")
	t.check(_go(tale, 3.0, 30) == WarTale.Part.CLASH and _go(tale, 3.0, 40) == WarTale.Part.GRIND, "the meeting is short, the grind long")
	t.check(_go(tale, 1.5, 2) == WarTale.Part.GRIND, "a fight that catches its breath is not over")
	t.check(_go(tale, 1.0, 40) == WarTale.Part.GRIND, "and it is no new meeting when it goes on")
	t.check(_go(tale, 1.0, 30, 2) == WarTale.Part.BREAKING and _go(tale, 5.0, 30) == WarTale.Part.BREAKING and _go(tale, 4.0, 30) == WarTale.Part.GRIND, "squads run: the breaking, for a while")
	t.check(_go(tale, 10.0) == WarTale.Part.SILENCE and float(tale.beds().after) == 1.0, "the fight dies: the quiet")
	_go(tale, 1.0, 0, 0, 4.0)
	t.check(not tale.held, "so soon after a fight nobody holds his breath")
	t.check(_go(tale, WarTale.QUIET_FOR) == WarTale.Part.WAITING, "and then the next wait")
	t.check(_go(tale, 1.0, 30) == WarTale.Part.CLASH, "a new meeting after a rest")
	t.check(_go(tale, 2.0, 30, 0, INF, true) == WarTale.Part.BREAKING and _go(tale, 5.0, 0, 0, INF, true) == WarTale.Part.SILENCE, "decided: the cheer first, then the quiet")
	t.check(_go(tale, 60.0, 0, 0, INF, true) == WarTale.Part.SILENCE, "which stays")
	t.check(_go(WarTale.new(), 3.0, 0, 3) == WarTale.Part.WAITING, "who runs where nobody fought breaks nothing")
	for part: WarTale.Part in WarTale.Part.values():
		t.check(WarTale.RARE.has(part) and WarTale.FEAR.has(part), "part %d has its small sounds and its fear" % part)
