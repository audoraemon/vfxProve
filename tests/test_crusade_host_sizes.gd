extends RefCounted
## The Great Host's sizes (Crusade War 4, spec 5.1, Task A1): Halcyon's 600 + 67 a level (the Capital 200 more, at most 1000), our host 0.6 of the believers (8 to 250), the front each side puts in the field as real
## figures, the ranks behind them, and the reserve archers the wall has no slot for. Pure: the muster only.

const UNIT_SHARES := {"H2": 0.12, "H3": 0.14, "H4": 0.07, "H5": 0.09}


static func run(t) -> void:
	_halcyon_size(t)
	_host_for(t)
	_dev_muster(t)
	_split(t)
	_overrides(t)


static func _halcyon_size(t) -> void:
	var ald := []
	for lv in range(1, 10):
		ald.append(CrusadeMuster.halcyon_size(lv, "aldermere"))
	t.check(ald == [600, 667, 734, 801, 868, 935, 1000, 1000, 1000], "Halcyon at Aldermere, levels 1-9: 600 + 67 a level, at most 1000 (%s)" % str(ald))
	var cap := []
	for lv in range(1, 6):
		cap.append(CrusadeMuster.halcyon_size(lv, "capital"))
	t.check(cap == [800, 867, 934, 1000, 1000], "Halcyon at the Capital, levels 1-5: 200 more, at most 1000 (%s)" % str(cap))


static func _host_for(t) -> void:
	t.check(CrusadeMuster.host_for(198) == 119 and CrusadeMuster.host_for(384) == 230 and CrusadeMuster.host_for(427) == 250, "our host: 198 -> 119, 384 -> 230, 427 -> 250 (%d, %d, %d)" % [CrusadeMuster.host_for(198), CrusadeMuster.host_for(384), CrusadeMuster.host_for(427)])
	t.check(CrusadeMuster.host_for(5) == 8 and CrusadeMuster.host_for(0) == 8 and CrusadeMuster.host_for(100000) == 250, "our host is 8 at the least and 250 at the most")


static func _dev_muster(t) -> void:
	var m := CrusadeMuster.make("aldermere", 198, 0)
	t.check(m.crusade == 600 and m.host == 119, "the dev muster (Aldermere, 198, level 1): C 600, H 119 (%d, %d)" % [m.crusade, m.host])
	t.check(m.c_front == CrusadeMuster.FRONT_THEIRS and m.h_front == CrusadeMuster.FRONT_OURS, "the front: 150 of Halcyon's and 50 of ours (%d, %d)" % [m.c_front, m.h_front])
	t.check(m.total(CrusadeMuster.CRUSADE_SIDE) == 600 and m.total(CrusadeMuster.OURS_SIDE) == 119, "the unit counts sum to the full hosts (%d, %d)" % [m.total(CrusadeMuster.CRUSADE_SIDE), m.total(CrusadeMuster.OURS_SIDE)])


## Every level, three musters, with and without veterans: fighters + ranks + reserve = the host, the budget, the always-fighters, the shares and the wall.
static func _split(t) -> void:
	var always := [WarUnits.H6, WarUnits.H7, WarUnits.H8, WarUnits.H9, WarUnits.H10, WarUnits.F5]
	var bad := PackedStringArray()
	var worst_fighters := 0
	for pair in [["aldermere", 198], ["capital", 384], ["capital", 427]]:
		for lv in range(1, 8):
			for vets in [0, 999]:
				var m := CrusadeMuster.make(pair[0], pair[1], vets, lv)
				var tag := "%s %d lv%d vets %d" % [pair[0], pair[1], lv, m.veterans]
				var theirs_ranks := 0
				var ours_ranks := 0
				for sq in m.squads(CrusadeMuster.CRUSADE_SIDE):
					theirs_ranks += int(sq.ranks)
				for sq in m.squads(CrusadeMuster.OURS_SIDE):
					ours_ranks += int(sq.ranks)
				var theirs_fight := m.fighters(CrusadeMuster.CRUSADE_SIDE)
				var ours_fight := m.fighters(CrusadeMuster.OURS_SIDE)
				if theirs_fight + theirs_ranks != m.crusade:
					bad.append("%s: Halcyon fighters %d + ranks %d != C %d" % [tag, theirs_fight, theirs_ranks, m.crusade])
				if ours_fight + ours_ranks + m.archers_reserve() != m.host:
					bad.append("%s: ours fighters %d + ranks %d + reserve %d != H %d" % [tag, ours_fight, ours_ranks, m.archers_reserve(), m.host])
				var sq_fight := 0
				for sq in m.squads(CrusadeMuster.CRUSADE_SIDE):
					sq_fight += int(sq.count)
				if sq_fight != theirs_fight - 0:
					bad.append("%s: Halcyon's squads hold %d fighters, the muster says %d" % [tag, sq_fight, theirs_fight])
				if m.fighters_planned() > CrusadeMuster.FIGHTER_BUDGET or theirs_fight > CrusadeMuster.FRONT_THEIRS:
					bad.append("%s: fighters %d (Halcyon %d) over the budget" % [tag, m.fighters_planned(), theirs_fight])
				worst_fighters = maxi(worst_fighters, m.fighters_planned())
				for u in always:
					if m.ranks_of(u) != 0:
						bad.append("%s: %s is an always-fighter but has %d ranks" % [tag, u, m.ranks_of(u)])
				for sq in m.squads(CrusadeMuster.CRUSADE_SIDE):
					if ["guard", "crew", "riders", "priest", "bearer", "champion", "tower_crew", "tower_load", "cat_crew"].has(String(sq.role)) and int(sq.ranks) != 0:
						bad.append("%s: the %s squad has ranks" % [tag, sq.role])
				for sq in m.squads(CrusadeMuster.OURS_SIDE):
					if ["shoot", "prophet"].has(String(sq.role)) and int(sq.ranks) != 0:
						bad.append("%s: our %s squad has ranks" % [tag, sq.role])
				for u: String in UNIT_SHARES:
					var today := roundi(m.crusade * float(UNIT_SHARES[u]))
					if u == WarUnits.H4:
						today = maxi(today, CrusadeMuster.KNIGHT_MIN)
					if absi(m.count(u) - today) > 1:
						bad.append("%s: %s is %d, today's share of %d is %d" % [tag, u, m.count(u), m.crusade, today])
				for pair2 in [[WarUnits.F2, 0.25], [WarUnits.F1, 0.5]]:
					var share := roundi(m.host * float(pair2[1]))
					var got := m.count(pair2[0]) + (m.veterans if pair2[0] == WarUnits.F1 else 0)
					if absi(got - share) > 1:
						bad.append("%s: %s is %d, today's share of %d is %d" % [tag, pair2[0], got, m.host, share])
				if m.archers_wall() > 32:
					bad.append("%s: %d archers on the wall" % [tag, m.archers_wall()])
				if m.archers_wall() > m.count(WarUnits.F2) or m.archers_wall() + m.archers_reserve() != m.count(WarUnits.F2):
					bad.append("%s: the wall %d and the reserve %d do not make our %d archers" % [tag, m.archers_wall(), m.archers_reserve(), m.count(WarUnits.F2)])
				if m.veterans_front != mini(m.veterans, floori(m.h_front / 3.0)) or m.count(WarUnits.F4) != m.veterans or m.fcount(WarUnits.F4) != m.veterans_front:
					bad.append("%s: veterans %d, at the front %d, F4 full %d front %d" % [tag, m.veterans, m.veterans_front, m.count(WarUnits.F4), m.fcount(WarUnits.F4)])
				for side in [CrusadeMuster.CRUSADE_SIDE, CrusadeMuster.OURS_SIDE]:
					for sq in m.squads(side):
						if int(sq.ranks) < 0 or int(sq.count) <= 0:
							bad.append("%s: a squad of %d with %d ranks" % [tag, sq.count, sq.ranks])
	t.check(bad.is_empty(), "the split holds at every level, muster and veterans (%d findings: %s)" % [bad.size(), "; ".join(bad.slice(0, 4))])
	t.check(worst_fighters <= CrusadeMuster.FIGHTER_BUDGET and worst_fighters >= 200, "the worst planned fighters are 200-220 (%d)" % worst_fighters)
	# The ranks of a unit are shared among its squads in proportion to their size.
	var cap := CrusadeMuster.make("capital", 427, 0, 7)
	var foot_ranks := 0
	var foot_count := 0
	for sq in cap.squads(CrusadeMuster.CRUSADE_SIDE):
		if sq.role == "line":
			foot_ranks += int(sq.ranks)
			foot_count += int(sq.count)
	t.check(foot_ranks == cap.ranks_of(WarUnits.H1) and foot_count == cap.fcount(WarUnits.H1) - CrusadeMuster.GUARD, "the line footmen's squads share every H1 rank (%d of %d)" % [foot_ranks, cap.ranks_of(WarUnits.H1)])
	var shares := CrusadeMuster._share_out(10, [{"count": 5}, {"count": 5}, {"count": 5}] as Array)
	t.check(shares == PackedInt32Array([4, 3, 3]), "largest remainder, the first squad on a tie: 10 over three equal squads is 4, 3, 3 (%s)" % str(shares))


static func _overrides(t) -> void:
	var was := CrusadeMuster.front_override
	CrusadeMuster.front_override = CrusadeMuster.ALL_FIGHTERS
	var all := CrusadeMuster.make("capital", 427, 0, 7)
	t.check(all.c_front == all.crusade and all.h_front == all.host, "ALL_FIGHTERS: every figure is a fighter (%d, %d)" % [all.c_front, all.h_front])
	var ranks_left := 0
	for side in [CrusadeMuster.CRUSADE_SIDE, CrusadeMuster.OURS_SIDE]:
		for sq in all.squads(side):
			ranks_left += int(sq.ranks)
	t.check(ranks_left == 0, "ALL_FIGHTERS leaves no ranks (%d)" % ranks_left)
	CrusadeMuster.front_override = 20
	var few := CrusadeMuster.make("aldermere", 198, 0)
	t.check(few.c_front == 20 and few.h_front == 20, "a front override of 20 sets both fronts (%d, %d)" % [few.c_front, few.h_front])
	CrusadeMuster.front_override = was
