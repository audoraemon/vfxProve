extends RefCounted
## Launching a board family at a tier (Mission Cards §8): --at-tier=N, Mission.def_for(at_tier), and the Tier 2 gate scenarios of the Tier 1 families.

const GT2 := preload("res://tools/dev/routes/god_t2.gd")


static func run(t) -> void:
	t.check(Mission.wanted_tier(PackedStringArray(["--at-tier=2"])) == 2, "flag read")
	t.check(Mission.wanted_tier(PackedStringArray()) == 0, "absent is 0")
	t.check(Mission.wants_board(PackedStringArray(["--at-tier=2"])), "--at-tier implies --board")
	t.check(not Mission.wants_board(PackedStringArray(["--mission=warning"])), "no flag, no board")
	var d := Mission.def_for("warning", true, null, 2)
	t.check(d.tier == 2 and d.slots == 4 and is_equal_approx(d.clock, 330.0), "warning at tier 2: tier, 4 slots, 5:30")
	t.check(Mission.def_for("warning", true, null).tier == 1, "no flag: own tier")
	t.check(Mission.def_for("warning", false, null, 2).tier != 2, "off the board the tier is ignored")
	var ids := {"warning_t2": "warning", "tax_t2": "tax_collector", "harvest_t2": "spoiled_harvest", "lamb_t2": "lost_lamb", "prayers_t2": "first_prayers"}
	for s in ids:
		t.check(GT2.AT_TIERS.get(s, 0) == 2, "%s is played at tier 2" % s)
		t.check(GT2.SCENARIOS.has(s) and GT2.FILES.has(s) and GT2.MISSION_IDS.has(s), "%s wired" % s)
		t.check(GT2.MISSION_IDS[s] == ids[s], "%s plays %s" % [s, ids[s]])
		t.check(GT2.filled(s).is_empty() or GT2.filled(s).size() == GodTree.RING.size(), "%s is a stub or fully written (its family task, Mission Cards §8)" % s)
		t.check(Mission.def_for(ids[s], true, null, 2).tier == 2, "%s def at tier 2" % s)
