extends RefCounted
## Crusade War Task 1 (spec §5.1-§5.3; CW9): the muster's sizes, unit counts and squads, and the roster table.


static func run(t) -> void:
	_sizes(t)
	_counts(t)
	_squads(t)
	_companies(t)
	_veterans(t)
	_roster(t)


static func _sizes(t) -> void:
	var a := CrusadeMuster.make("aldermere", 198, 0)
	t.check(a.host == 119 and a.crusade == 600, "Aldermere 198 believers: H 119, C 600 (%d, %d)" % [a.host, a.crusade])
	var c := CrusadeMuster.make("capital", 385, 0)
	t.check(c.host == 231 and c.crusade == 800, "Capital 385 believers at level 1: H 231, C 800 (%d, %d)" % [c.host, c.crusade])
	var small := CrusadeMuster.make("aldermere", 30, 0)
	t.check(small.host == 18 and small.crusade == 600, "30 believers: H 18, C 600 (%d, %d)" % [small.host, small.crusade])
	for b in [0, 5, 39, 100, 198, 220, 385, 427, 5000]:
		var m := CrusadeMuster.make("capital", b, 0)
		t.check(m.host >= CrusadeMuster.HOST_MIN and m.host <= CrusadeMuster.HOST_MAX and m.crusade <= CrusadeMuster.HALCYON_MAX, "%d believers: H 8 to 250, C at most 1000 (%d, %d)" % [b, m.host, m.crusade])


static func _counts(t) -> void:
	for pair in [["aldermere", 198, 0], ["capital", 385, 6], ["aldermere", 30, 0], ["aldermere", 100, 3]]:
		var m := CrusadeMuster.make(pair[0], pair[1], pair[2])
		t.check(m.total(CrusadeMuster.CRUSADE_SIDE) == m.crusade, "%s %d: Halcyon's unit counts sum to C (%d of %d)" % [pair[0], pair[1], m.total(CrusadeMuster.CRUSADE_SIDE), m.crusade])
		t.check(m.total(CrusadeMuster.OURS_SIDE) == m.host, "%s %d: our unit counts sum to H (%d of %d)" % [pair[0], pair[1], m.total(CrusadeMuster.OURS_SIDE), m.host])
		for u: String in m.units:
			t.check(int(m.units[u]) >= 0, "%s %d: unit %s is not negative" % [pair[0], pair[1], u])
		var sq_c := 0
		var sq_c_ranks := 0
		for sq in m.squads(CrusadeMuster.CRUSADE_SIDE):
			sq_c += int(sq.count)
			sq_c_ranks += int(sq.ranks)
		var sq_o := 0
		var sq_o_ranks := 0
		for sq in m.squads(CrusadeMuster.OURS_SIDE):
			sq_o += int(sq.count)
			sq_o_ranks += int(sq.ranks)
		t.check(sq_c == m.c_front and sq_c + sq_c_ranks == m.crusade, "%s %d: the squads hold the fighters and their ranks every figure (%d + %d of %d)" % [pair[0], pair[1], sq_c, sq_c_ranks, m.crusade])
		t.check(sq_o + sq_o_ranks + m.archers_reserve() == m.host, "%s %d: ours too, with the reserve archers (%d + %d + %d of %d)" % [pair[0], pair[1], sq_o, sq_o_ranks, m.archers_reserve(), m.host])
	var a := CrusadeMuster.make("aldermere", 198, 0)
	t.check(a.count(WarUnits.H6) == 4 and CrusadeMuster.make("aldermere", 100, 0).count(WarUnits.H6) == 4 and CrusadeMuster.make("capital", 385, 0).count(WarUnits.H6) == 4, "priests: four at every size now that C is 600 or more")
	t.check(a.count(WarUnits.H4) >= 2 and a.count(WarUnits.H9) == 1 and a.count(WarUnits.H7) == 3 and a.count(WarUnits.H8) == 4, "knights >= 2, one Champion, three bearers, four crew")
	t.check(a.count(WarUnits.F5) == 1, "one Prophet")


static func _squads(t) -> void:
	var singles := ["priest", "bearer", "champion", "flank", "crew", "guard", "prophet", "gate"]
	for pair in [["aldermere", 198], ["capital", 385]]:
		var m := CrusadeMuster.make(pair[0], pair[1], 0)
		for side in [CrusadeMuster.OURS_SIDE, CrusadeMuster.CRUSADE_SIDE]:
			for sq in m.squads(side):
				if singles.has(sq.role) or sq.has("company"):  # (our spears stand in companies, _companies)
					continue
				var of_unit := m.archers_wall() if sq.unit == WarUnits.F2 else m.fcount(sq.unit)
				var unit_total := of_unit - (CrusadeMuster.GUARD if sq.unit == WarUnits.H1 else 0)
				var fine: bool = sq.count >= 8 and (sq.count <= 12 or unit_total < 16)
				t.check(fine or unit_total < 8, "%s side %d: a %s squad of %d is 8-12 (unit total %d)" % [pair[0], side, sq.unit, sq.count, unit_total])
		var guard := 0
		for sq in m.squads(CrusadeMuster.CRUSADE_SIDE):
			if sq.role == "guard":
				guard = sq.count
		t.check(guard == CrusadeMuster.GUARD, "%s: the Champion's guard is six footmen" % pair[0])


## The Battle Line: our spears are three companies and the veterans the front of the centre; each company's squads hold its men, and the front's 25 are shared by them, at least one to each.
static func _companies(t) -> void:
	for row: Array in [["aldermere", 198, 0], ["aldermere", 198, 12], ["capital", 385, 0], ["capital", 385, 76], ["aldermere", 30, 20]]:
		var m := CrusadeMuster.make(row[0], row[1], row[2])
		var want := WarBattleLine.companies(m.count(WarUnits.F1), m.count(WarUnits.F4))
		var men := {}
		var front := 0
		var least := 99
		var order := []
		for sq in m.squads(CrusadeMuster.OURS_SIDE):
			if String(sq.role) != "line" and String(sq.role) != "gate":
				t.check(not sq.has("company"), "%s: a %s squad is of no company" % [str(row), sq.role])
				continue
			var key := "%s:%s" % [sq.get("company", ""), sq.unit]
			men[key] = int(men.get(key, 0)) + int(sq.count) + int(sq.ranks)
			least = mini(least, int(sq.count))
			if sq.unit == WarUnits.F1:
				front += int(sq.count)
				order.append(String(sq.get("company", "")))
		var ok := true
		for c in want:
			ok = ok and int(men.get("%s:F1" % c.name, 0)) == int(c.spears) and int(men.get("%s:F4" % c.name, 0)) == int(c.vets)
		t.check(ok and front == m.fcount(WarUnits.F1) and least >= 1, "%s: the companies' squads hold their men, %d of them fighters, at least one to a squad (%s, %d at the least)" % [str(row), front, str(men), least])
		t.check(order == ["left", "centre", "right"].filter(func(n: String) -> bool: return men.has("%s:F1" % n)), "%s: left, centre, right (%s)" % [str(row), str(order)])


static func _veterans(t) -> void:
	var m := CrusadeMuster.make("aldermere", 198, 99)
	t.check(m.veterans == 39 and m.veterans == int(floor(m.host / 3.0)), "veterans are capped at floor(H / 3) = 39 (%d)" % m.veterans)
	t.check(m.count(WarUnits.F4) == 39 and m.count(WarUnits.F1) == 60 - 39, "veterans are taken from the spearmen (F1 %d, F4 %d)" % [m.count(WarUnits.F1), m.count(WarUnits.F4)])
	t.check(m.veterans_front == 16 and m.fcount(WarUnits.F4) == 16 and m.ranks_of(WarUnits.F4) == 23, "the front keeps a third of its 50 as veterans (16); the other 23 are ranks (%d, %d)" % [m.fcount(WarUnits.F4), m.ranks_of(WarUnits.F4)])
	var none := CrusadeMuster.make("aldermere", 198, 0)
	t.check(none.count(WarUnits.F1) == 60 and none.count(WarUnits.F4) == 0 and none.fcount(WarUnits.F1) == 25, "no veterans: all 60 spearmen, 25 of them at the front")
	var tiny := CrusadeMuster.make("aldermere", 30, 9)
	t.check(tiny.veterans == 6, "a host of 18 keeps at most 6 veterans (%d)" % tiny.veterans)
	t.check(CrusadeMuster.veteran_cap("aldermere") == floori(CrusadeMuster.host_for(Conquest.population("aldermere")) / 3.0) and CrusadeMuster.veteran_cap("capital") == 83, "the whole-town cap: a third of the host (Capital 83; %d, %d)" % [CrusadeMuster.veteran_cap("aldermere"), CrusadeMuster.veteran_cap("capital")])
	var named := CrusadeMuster.make("aldermere", 198, 39, 1, -1, [{"id": 0, "kills": 5}, {"id": 1, "kills": 3}])
	t.check(named.named.size() == 2 and named.named.size() <= named.veterans_front, "the named veterans are the front's first (%d)" % named.named.size())


static func _roster(t) -> void:
	for u in WarUnits.HALCYON + WarUnits.OURS:
		var st := WarUnits.stats(u)
		t.check(WarUnits.known(u) and st.has("health") and st.has("blow") and st.has("reach") and st.has("swing") and st.has("pace") and st.has("fearless") and st.has("aura"), "%s has the full stat row" % u)
		t.check(WarUnits.design(u) != "" and PeopleArt.has(WarUnits.design(u)), "%s has a design name the atlas holds (%s)" % [u, WarUnits.design(u)])
	t.near(WarUnits.stats(WarUnits.H9).health, 8.0, 0.001, "the Champion has 8 health")
	t.check(WarUnits.stats(WarUnits.H5).fearless and not WarUnits.stats(WarUnits.H1).fearless, "only the flagellants are fearless")
	t.near(WarUnits.stats(WarUnits.H3).reach, 7.0, 0.001, "crossbows reach 7")
	t.near(WarUnits.stats(WarUnits.H7).aura.mult, 1.25, 0.001, "the bearer's aura is x1.25")
	t.check(WarUnits.stats("zzz").is_empty() and WarUnits.design("zzz") == "", "an unknown unit has no row")
