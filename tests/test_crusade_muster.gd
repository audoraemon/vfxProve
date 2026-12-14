extends RefCounted
## Crusade War Task 1 (spec §5.1-§5.3; CW9): the muster's sizes, unit counts and squads, and the roster table.


static func run(t) -> void:
	_sizes(t)
	_counts(t)
	_squads(t)
	_veterans(t)
	_roster(t)


static func _sizes(t) -> void:
	var a := CrusadeMuster.make("aldermere", 198, 0)
	t.check(a.host == 39 and a.crusade == 117, "Aldermere 198 believers: H 39, C 117 (%d, %d)" % [a.host, a.crusade])
	var c := CrusadeMuster.make("capital", 385, 0)
	t.check(c.host == 50 and c.crusade == 150, "Capital 385 believers: capped to H 50, C 150 (%d, %d)" % [c.host, c.crusade])
	var small := CrusadeMuster.make("aldermere", 30, 0)
	t.check(small.host == 8 and small.crusade == 24, "30 believers: HOST_MIN 8, C 24 (%d, %d)" % [small.host, small.crusade])
	for b in [0, 5, 39, 100, 198, 220, 385, 427, 5000]:
		var m := CrusadeMuster.make("capital", b, 0)
		t.check(m.host + m.crusade <= CrusadeMuster.FIGURES_CAP, "%d believers: H + C <= 200 (%d)" % [b, m.host + m.crusade])


static func _counts(t) -> void:
	for pair in [["aldermere", 198, 0], ["capital", 385, 6], ["aldermere", 30, 0], ["aldermere", 100, 3]]:
		var m := CrusadeMuster.make(pair[0], pair[1], pair[2])
		t.check(m.total(CrusadeMuster.CRUSADE_SIDE) == m.crusade, "%s %d: Halcyon's unit counts sum to C (%d of %d)" % [pair[0], pair[1], m.total(CrusadeMuster.CRUSADE_SIDE), m.crusade])
		t.check(m.total(CrusadeMuster.OURS_SIDE) == m.host, "%s %d: our unit counts sum to H (%d of %d)" % [pair[0], pair[1], m.total(CrusadeMuster.OURS_SIDE), m.host])
		for u: String in m.units:
			t.check(int(m.units[u]) >= 0, "%s %d: unit %s is not negative" % [pair[0], pair[1], u])
		var sq_c := 0
		for sq in m.squads(CrusadeMuster.CRUSADE_SIDE):
			sq_c += int(sq.count)
		var sq_o := 0
		for sq in m.squads(CrusadeMuster.OURS_SIDE):
			sq_o += int(sq.count)
		t.check(sq_c == m.crusade and sq_o == m.host, "%s %d: the squads hold every figure (%d, %d)" % [pair[0], pair[1], sq_c, sq_o])
	var a := CrusadeMuster.make("aldermere", 198, 0)
	t.check(CrusadeMuster.make("aldermere", 100, 0).count(WarUnits.H6) == 3 and a.count(WarUnits.H6) == 4 and CrusadeMuster.make("capital", 385, 0).count(WarUnits.H6) == 4, "priests: 3 below C 90 (C 60), 4 at or above (C 117, 150)")
	t.check(a.count(WarUnits.H4) >= 2 and a.count(WarUnits.H9) == 1 and a.count(WarUnits.H7) == 3 and a.count(WarUnits.H8) == 4, "knights >= 2, one Champion, three bearers, four crew")
	t.check(a.count(WarUnits.F5) == 1, "one Prophet")


static func _squads(t) -> void:
	var singles := ["priest", "bearer", "champion", "flank", "crew", "guard", "prophet", "gate"]
	for pair in [["aldermere", 198], ["capital", 385]]:
		var m := CrusadeMuster.make(pair[0], pair[1], 0)
		for side in [CrusadeMuster.OURS_SIDE, CrusadeMuster.CRUSADE_SIDE]:
			for sq in m.squads(side):
				if singles.has(sq.role):
					continue
				var unit_total := m.count(sq.unit) - (CrusadeMuster.GUARD if sq.unit == WarUnits.H1 else 0)
				var fine: bool = sq.count >= 8 and (sq.count <= 12 or unit_total < 16)
				t.check(fine or unit_total < 8, "%s side %d: a %s squad of %d is 8-12 (unit total %d)" % [pair[0], side, sq.unit, sq.count, unit_total])
		var guard := 0
		for sq in m.squads(CrusadeMuster.CRUSADE_SIDE):
			if sq.role == "guard":
				guard = sq.count
		t.check(guard == CrusadeMuster.GUARD, "%s: the Champion's guard is six footmen" % pair[0])


static func _veterans(t) -> void:
	var m := CrusadeMuster.make("aldermere", 198, 99)
	t.check(m.veterans == 13 and m.veterans == int(floor(m.host / 3.0)), "veterans are capped at floor(H / 3) = 13 (%d)" % m.veterans)
	t.check(m.count(WarUnits.F4) == 13 and m.count(WarUnits.F1) == 20 - 13, "veterans are taken from the spearmen (F1 %d, F4 %d)" % [m.count(WarUnits.F1), m.count(WarUnits.F4)])
	var none := CrusadeMuster.make("aldermere", 198, 0)
	t.check(none.count(WarUnits.F1) == 20 and none.count(WarUnits.F4) == 0, "no veterans: all 20 spearmen")
	var tiny := CrusadeMuster.make("aldermere", 30, 9)
	t.check(tiny.veterans == 2, "a host of 8 keeps at most 2 veterans (%d)" % tiny.veterans)
	t.check(CrusadeMuster.veteran_cap("aldermere") == 14 and CrusadeMuster.veteran_cap("capital") == 16, "the whole-town cap: Aldermere 14, Capital 16 (%d, %d)" % [CrusadeMuster.veteran_cap("aldermere"), CrusadeMuster.veteran_cap("capital")])


static func _roster(t) -> void:
	for u in WarUnits.HALCYON + WarUnits.OURS:
		var st := WarUnits.stats(u)
		t.check(WarUnits.known(u) and st.has("health") and st.has("blow") and st.has("reach") and st.has("swing") and st.has("pace") and st.has("fearless") and st.has("aura"), "%s has the full stat row" % u)
		t.check(WarUnits.design(u) != "" and PeopleArt.has(WarUnits.stand_in(u)), "%s has a design name and an existing stand-in (%s)" % [u, WarUnits.stand_in(u)])
	t.near(WarUnits.stats(WarUnits.H9).health, 8.0, 0.001, "the Champion has 8 health")
	t.check(WarUnits.stats(WarUnits.H5).fearless and not WarUnits.stats(WarUnits.H1).fearless, "only the flagellants are fearless")
	t.near(WarUnits.stats(WarUnits.H3).reach, 7.0, 0.001, "crossbows reach 7")
	t.near(WarUnits.stats(WarUnits.H7).aura.mult, 1.25, 0.001, "the bearer's aura is x1.25")
	t.check(WarUnits.stats("zzz").is_empty() and WarUnits.design("zzz") == "", "an unknown unit has no row")
