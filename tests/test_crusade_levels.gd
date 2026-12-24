extends RefCounted
## Crusade War 2 Task 1 (spec §6.1; CW2-17, CW2-18): Halcyon's level at a town, the tools it asks for, what the muster can man, and the figures
## each tool takes out of the footmen (C and every other row stay).

const TOOL_NAMES := {"tower": 1, "catapult": 1, "riders": 1}


static func run(t) -> void:
	_tools_for(t)
	_level_of(t)
	_carve(t)
	_small(t)
	_pair_fits_one(t)
	_level_one(t)
	_h10(t)
	_words(t)


static func _tools_for(t) -> void:
	var want := {1: [], 2: ["tower"], 3: ["catapult"], 4: ["riders"], 5: ["tower", "catapult"], 6: ["catapult", "riders"], 7: ["tower", "riders"],
		8: ["tower", "catapult"], 9: ["catapult", "riders"], 10: ["tower", "riders"], 11: ["tower", "catapult"], 12: ["catapult", "riders"], 13: ["tower", "riders"]}
	for level: int in want:
		t.check(Array(CrusadeBook.tools_for(level)) == want[level], "level %d asks for %s (%s)" % [level, want[level], CrusadeBook.tools_for(level)])
	t.check(CrusadeBook.tools_for(0).is_empty() and CrusadeBook.tools_for(-4).is_empty(), "a level below 1 asks for nothing")


static func _level_of(t) -> void:
	var s := GodSlot.make(1, "ruin", 7)
	s.crusades = {"aldermere": 2, "capital": 0}
	t.check(CrusadeBook.level_of(s, "aldermere") == 3 and CrusadeBook.level_of(s, "capital") == 1, "two besieged towns keep separate levels")
	t.check(CrusadeBook.level_of(s, "atlantis") == 1, "an unknown town is level 1")


static func _carve(t) -> void:
	var base := CrusadeMuster.make("aldermere", 198, 0)
	t.check(base.count(WarUnits.H1) == 336 and base.fcount(WarUnits.H1) == 74, "Aldermere 198: 336 footmen (74 of them at the front) before any tool (%d, %d)" % [base.count(WarUnits.H1), base.fcount(WarUnits.H1)])
	for level in range(1, 14):
		var m := CrusadeMuster.make("aldermere", 198, 0, level)
		var asked := CrusadeBook.tools_for(level)
		t.check(m.crusade == CrusadeMuster.halcyon_size(level, "aldermere") and m.host == 119, "level %d: C %d and H 119" % [level, m.crusade])
		t.check(Array(m.tools) == Array(asked), "level %d: Aldermere mans every tool asked (%s)" % [level, m.tools])
		var same_c := m.crusade == base.crusade
		for u in [WarUnits.H2, WarUnits.H3, WarUnits.H4, WarUnits.H5, WarUnits.H6, WarUnits.H7, WarUnits.H8, WarUnits.H9]:
			t.check(m.fcount(u) == base.fcount(u), "level %d: the front of %s unchanged" % [level, u])
			if same_c:
				t.check(m.count(u) == base.count(u), "level %d: %s unchanged" % [level, u])
		var taken := 0
		for tool in m.tools:
			for u: String in CrusadeMuster.tool_figures(tool):
				taken += int(CrusadeMuster.tool_figures(tool)[u])
		t.check(m.fcount(WarUnits.H1) + taken == base.fcount(WarUnits.H1), "level %d: the front's H1 + the tool figures is the front's H1 (%d + %d)" % [level, m.fcount(WarUnits.H1), taken])
		t.check(m.fcount(WarUnits.H1) - CrusadeMuster.GUARD >= CrusadeMuster.TOOL_FOOT_MIN or m.tools.is_empty(), "level %d: at least 16 line footmen remain at the front" % level)
		t.check(m.total(CrusadeMuster.CRUSADE_SIDE) == m.crusade, "level %d: every figure of Halcyon's is counted once (%d of %d)" % [level, m.total(CrusadeMuster.CRUSADE_SIDE), m.crusade])
		var sq_c := 0
		var sq_r := 0
		for sq in m.squads(CrusadeMuster.CRUSADE_SIDE):
			sq_c += int(sq.count)
			sq_r += int(sq.ranks)
		t.check(sq_c == m.c_front and sq_c + sq_r == m.crusade, "level %d: the squads hold the fighters, and with their ranks C (%d + %d)" % [level, sq_c, sq_r])
		t.check(m.total(CrusadeMuster.OURS_SIDE) == m.host, "level %d: our side is untouched" % level)
	var tower := CrusadeMuster.make("aldermere", 198, 0, 2)
	var roles := {}
	for sq in tower.squads(CrusadeMuster.CRUSADE_SIDE):
		roles[sq.role] = int(sq.count) + int(roles.get(sq.role, 0))
	t.check(roles.get("tower_crew") == 4 and roles.get("tower_load") == 8 and not roles.has("cat_crew") and not roles.has("riders"), "the tower: crew 4 and load 8 as named singles (%s)" % [roles])
	t.check(roles.get("line") == 74 - 12 - 6, "the line footmen at the front are what is left: 56 (%s)" % roles.get("line"))
	var cat := CrusadeMuster.make("aldermere", 198, 0, 3)
	var riders := CrusadeMuster.make("aldermere", 198, 0, 4)
	var cr := {}
	for sq in cat.squads(CrusadeMuster.CRUSADE_SIDE):
		cr[sq.role] = int(sq.count)
	var rr := {}
	for sq in riders.squads(CrusadeMuster.CRUSADE_SIDE):
		rr[sq.role] = sq
	t.check(cr.get("cat_crew") == 3 and not cr.has("tower_crew"), "the catapult: a crew of 3")
	t.check(rr.has("riders") and rr["riders"].unit == WarUnits.H10 and rr["riders"].count == 6 and riders.count(WarUnits.H10) == 6, "the riders: six H10")
	var order := []
	for sq in tower.squads(CrusadeMuster.CRUSADE_SIDE):
		order.append(sq.role)
	t.check(order.find("tower_crew") == order.find("crew") + 1 and order.find("tower_load") == order.find("crew") + 2, "the tool singles follow the ram's crew in the list")
	var capital := CrusadeMuster.make("capital", 385, 0, 7)
	t.check(Array(capital.tools) == ["tower", "riders"] and capital.total(CrusadeMuster.CRUSADE_SIDE) == 1000, "the Capital at level 7 mans the tower and the riders, C 1000")


static func _small(t) -> void:
	var was := CrusadeMuster.front_override
	CrusadeMuster.front_override = 20  # (a front this small is a test's: the muster is never below 150 fighters now)
	for level in range(1, 14):
		var m := CrusadeMuster.make("aldermere", 30, 0, level)
		t.check(m.tools.is_empty() and m.count(WarUnits.H10) == 0, "a front of 20 at level %d brings no tool" % level)
		var plain := CrusadeMuster.make("aldermere", 30, 0)
		t.check(m.squads(CrusadeMuster.CRUSADE_SIDE).size() == plain.squads(CrusadeMuster.CRUSADE_SIDE).size(), "a front of 20 at level %d marches as level 1 does" % level)
	CrusadeMuster.front_override = was


static func _pair_fits_one(t) -> void:
	# Find a front where the tower fits but the catapult after it does not: a pair keeps the first only.
	var was := CrusadeMuster.front_override
	var found := false
	for front in range(30, 151, 3):
		CrusadeMuster.front_override = front
		var m := CrusadeMuster.make("aldermere", 198, 0, 5)
		var asked := CrusadeBook.tools_for(5)
		if m.tools.size() == 1:
			found = true
			t.check(m.tools[0] == asked[0], "a front of %d: a pair that fits one tool keeps the first (%s)" % [front, m.tools])
			var line := m.fcount(WarUnits.H1) - CrusadeMuster.GUARD
			t.check(line >= CrusadeMuster.TOOL_FOOT_MIN, "a front of %d: the one tool leaves 16 line footmen (%d)" % [front, line])
			var without := CrusadeMuster.make("aldermere", 198, 0, 2)
			t.check(without.tools == m.tools, "a front of %d: the same muster brings the same tower alone" % front)
	t.check(found, "some front fits only one tool of a pair")
	# The tool that does not fit is dropped whole, the first included.
	for front in range(30, 151, 3):
		CrusadeMuster.front_override = front
		var m := CrusadeMuster.make("aldermere", 198, 0, 2)
		var h1 := CrusadeMuster.make("aldermere", 198, 0).fcount(WarUnits.H1)
		t.check((m.tools.size() == 1) == (maxi(h1 - 12 - CrusadeMuster.GUARD, 0) >= CrusadeMuster.TOOL_FOOT_MIN), "a front of %d: the tower comes exactly when 16 line footmen remain" % front)
	CrusadeMuster.front_override = was


static func _level_one(t) -> void:
	for pair in [["aldermere", 198], ["capital", 385], ["aldermere", 30], ["aldermere", 100]]:
		var a := CrusadeMuster.make(pair[0], pair[1], 3)
		var b := CrusadeMuster.make(pair[0], pair[1], 3, 1, -1)
		var sa := a.squads(CrusadeMuster.CRUSADE_SIDE)
		var sb := b.squads(CrusadeMuster.CRUSADE_SIDE)
		var same := sa.size() == sb.size()
		for i in mini(sa.size(), sb.size()):
			same = same and sa[i] == sb[i]
		t.check(same and a.tools.is_empty() and a.units == b.units and a.level == 1 and a.champion == -1, "%s %d: level 1 squads are today's list, element by element" % pair)
		for role in ["tower_crew", "tower_load", "cat_crew", "riders"]:
			for sq in sa:
				t.check(sq.role != role, "%s %d: level 1 has no %s" % [pair[0], pair[1], role])
	var named := CrusadeMuster.make("aldermere", 198, 0, 1, 3)
	t.check(named.champion == 3 and CrusadeMuster.make("aldermere", 198, 0, 1, 9).champion == -1, "the Champion index is kept, one out of range reads -1")
	var s := GodSlot.make(1, "ruin", 7)
	s.believers = {"aldermere": 198}
	s.crusades = {"aldermere": 1}
	s.relics = PackedStringArray(["aurelian"])
	var m := CrusadeBook.muster_for(s, "aldermere")
	t.check(m.level == 2 and m.champion == 1 and Array(m.tools) == ["tower"], "muster_for passes the town's level and the next Champion (%d, %d, %s)" % [m.level, m.champion, m.tools])


static func _h10(t) -> void:
	var st := WarUnits.stats(WarUnits.H10)
	t.near(st.health, 4.0, 0.001, "the rider has 4.0 health")
	t.near(st.blow, 0.8, 0.001, "the rider's blow is 0.8")
	t.near(st.swing, 0.8, 0.001, "the rider's swing is 0.8")
	t.near(st.pace, 1.8, 0.001, "the rider's pace is 1.8")
	t.check(st.reach == WarUnits.MELEE and not st.fearless, "the rider is melee and not fearless")
	t.check(WarUnits.HALCYON.has(WarUnits.H10) and WarUnits.is_halcyon(WarUnits.H10), "H10 is Halcyon's")
	t.check(WarUnits.design(WarUnits.H10) == "halcyon_rider" and PeopleArt.has(WarUnits.design(WarUnits.H10)) and PeopleArt.has("halcyon_rider_captain"), "the rider wears its own art (and the captain's design is in the atlas)")
	t.check(WarFormation.STYLES.has("H10") and WarFormation.STYLES["H10"] == WarFormation.STYLES["H4"], "the rider's slots are the knights' wedge")


static func _words(t) -> void:
	for tool in CrusadeBook.TOOLS:
		var w := CrusadeBook.tool_words(tool)
		t.check(w.has("name") and w.has("brings") and w.has("answer") and String(w.answer) != "", "%s has its words" % tool)
		for key in ["name", "brings", "answer"]:
			for power in ["Smite", "Ember", "Blight", "Skylift", "Windfall", "Silent Doom", "Death Mark", "Whisper", "Discord", "Leaving Is Prohibited"]:
				t.check(not String(w[key]).contains(power), "%s %s names no power (%s)" % [tool, key, power])
	t.check(CrusadeBook.tool_words("moat").is_empty(), "an unknown tool has no words")
	t.check(CrusadeBook.PAIRS.size() == 3 and CrusadeBook.TOOLS.size() == 3, "three tools, three pairs")
