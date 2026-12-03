extends RefCounted
## v0.08 missions as data: Last Judgement keeps today's mission -- every power, its clock, the chosen difficulty, the
## Citadel's objectives in today's order -- and an unknown id falls back to it.


static func run(t) -> void:
	_tier2_new(t)
	var lj := MissionBook.get_mission(MissionBook.LAST_JUDGEMENT)
	t.check(lj != null and lj.id == "last_judgement" and lj.tier == 5 and lj.scored, "Last Judgement is a scored Tier 5")
	t.near(lj.clock, Rules.MISSION_SECONDS, 0.001, "on today's clock")
	t.check(lj.powers() == PowerBook.keys(), "every power is in its pool")
	t.check(lj.chooses_difficulty() and lj.director == LastJudgementDirector,
		"the player picks its difficulty, and its director only tags (board tags)")
	t.check(lj.response_profile(ResponseProfile.Tier.PREPARED).tier == ResponseProfile.Tier.PREPARED,
		"its town is the chosen tier")
	var reasons := []
	for o in lj.objectives():
		reasons.append(o.reason)
	t.check(reasons == ["citadel", "escapes", "timeout"], "its objectives in today's order (%s)" % [reasons])
	t.check(lj.objectives()[0] != lj.objectives()[0], "each mission gets fresh objectives")
	t.check(lj.bonuses().is_empty(), "and no bonus")
	t.check(Array(lj.default_loadout) == Mission.DEFAULT_LOADOUT, "its default loadout is today's four")
	t.check(MissionBook.get_mission("nonsense").id == MissionBook.LAST_JUDGEMENT, "an unknown id is Last Judgement")
	var ids := []
	for m in MissionBook.all():
		ids.append(m.id)
	t.check(ids == ["warning", "long_night", "last_judgement"], "the book lists them lowest Tier first (%s)" % [ids])

	# The Warning (v0.08 M4): Tier 1, its own small pool and an Unaware town, first on the board.
	var w := MissionBook.warning()
	t.check(w.id == MissionBook.WARNING and w.tier == 1 and w.slots == 3 and w.dp_capacity == 6,
		"The Warning is Tier 1, 3 slots, 6 DP")
	t.check(w.powers() == PowerBook.keys(), "v0.11.2: every power in its draft (%s)" % [w.powers()])
	t.check(w.allows("thorns") and lj.allows("thorns"), "v0.11.2: every power, Thornwall too")
	t.near(w.clock, 120.0, 0.001, "on a 2:00 clock")
	t.check(w.profile == "unaware" and not w.chooses_difficulty() and not w.scored and w.director == WarningDirector,
		"an Unaware town, unscored, with WarningDirector")
	t.check(w.response_profile(ResponseProfile.Tier.GOD_RESISTANT).tier_name() == "Unaware", "whatever difficulty was chosen")
	var w_reasons := []
	for o in w.objectives():
		w_reasons.append(o.reason)
	t.check(w_reasons == ["warning", "lantern", "dawn"], "its objectives in order: no win at the clock's end (v0.11 M1); v0.11.2: the Herald, not the bell, loses (%s)" % [w_reasons])
	t.check(w.bonuses().size() == 1 and w.bonuses()[0].label == "Unseen", "one bonus, Unseen")
	t.check(MissionBook.all()[0].id == MissionBook.WARNING and MissionBook.get_mission(MissionBook.WARNING).id == "warning",
		"it is first in the book")
	for key in w.default_loadout:
		t.check(w.allows(key), "its default loadout is in its pool (%s)" % key)

	# The Lantern campaign's missions (v0.10): found by their ids, never on the board.
	var board := []
	for m in MissionBook.all():
		board.append(m.id)
	for id in [MissionBook.MIRAS_HOUSE, MissionBook.VIGIL_FLAME, MissionBook.BROKEN_LANTERNS,
			MissionBook.FEAST_FESTIVAL, MissionBook.FEAST_PROCESSION]:
		t.check(MissionBook.get_mission(id).id == id, "the campaign's %s is found by its id" % id)
		t.check(not board.has(id), "and it is not on the board (%s)" % id)
	t.check(board == ["warning", "long_night", "last_judgement"], "the board lists what it did (%s)" % [board])

	# Night 2's three missions (M2-M4): Tier 2, an Unaware town, unscored.
	var mh := MissionBook.miras_house()
	var mh_reasons := []
	for o in mh.objectives():
		mh_reasons.append(o.reason)
	t.check(mh.tier == 2 and mh.profile == "unaware" and not mh.scored and mh.director == MirasHouseDirector
		and mh_reasons == ["gaze", "believers"] and is_equal_approx(mh.clock, 150.0),
		"Mira's House is Tier 2, Unaware, on 2:30, lost to the Gaze, won by Believers (%s)" % [mh_reasons])
	var vf := MissionBook.vigil_flame()
	var vf_reasons := []
	for o in vf.objectives():
		vf_reasons.append(o.reason)
	var vf_dp := 0
	for key in vf.default_loadout:
		vf_dp += int(PowerBook.get_power(key).dp)
	t.check(vf.tier == 2 and vf.profile == "unaware" and not vf.scored and vf.director == VigilFlameDirector
		and vf_reasons == ["gaze", "flame", "late"] and is_equal_approx(vf.clock, 180.0),
		"the Vigil Flame is Tier 2, Unaware, on 3:00: lost to the Gaze, won by the flame home, lost at dawn (%s)" % [vf_reasons])
	t.check(vf_dp <= 5 and Array(vf.default_loadout).all(func(k: String) -> bool: return vf.allows(k)),
		"its default loadout is in its pool and fits a bitten Night 2's 5 DP (%d)" % vf_dp)
	t.check(vf.bonuses().size() == 1 and vf.bonuses()[0].label == "Unseen hands", "one bonus, Unseen hands")
	t.check(mh.powers() == PowerBook.keys() and MissionBook.vigil_flame().powers() == PowerBook.keys(),
		"v0.11.2: Mira's House and the Vigil Flame draft from every power (%s)" % [mh.powers()])
	var bl := MissionBook.broken_lanterns()
	t.check(bl.allows("thorns") and bl.allows("heaven") and bl.allows("gravity") and bl.allows("nova"),
		"v0.11.2: Broken Lanterns allows every power, Nova too")
	var bl_reasons := []
	for o in bl.objectives():
		bl_reasons.append(o.reason)
	var bl_dp := 0
	for key in bl.default_loadout:
		bl_dp += int(PowerBook.get_power(key).dp)
	t.check(bl.tier == 2 and bl.profile == "unaware" and not bl.scored and bl.director == BrokenLanternsDirector
		and bl_reasons == ["drained", "gaze", "relit"] and is_equal_approx(bl.clock, 180.0),
		"Broken Lanterns is Tier 2, Unaware, on 3:00: won by six drained, lost to the Gaze or dawn (the toll turns the Lantern, v0.11.2) (%s)" % [bl_reasons])
	t.check(bl_dp <= 5 and Array(bl.default_loadout).all(func(k: String) -> bool: return bl.allows(k)),
		"its default loadout is in its pool and fits a bitten Night 2's 5 DP (%d)" % bl_dp)
	t.check(bl.bonuses().size() == 1 and bl.bonuses()[0].label == "Through the faithful", "one bonus, Through the faithful")
	t.check(ResultsScreen.title_for(true, "held") == "THE NIGHT PASSES", "a held night has its own title")

	# Night 3, the Feast (v0.10): one of The Long Night's middle acts as a night of one act.
	var fe := MissionBook.feast("festival")
	t.check(fe.id == MissionBook.FEAST_FESTIVAL and fe.name == "The Festival" and fe.tier == 3 and fe.has_acts()
		and fe.acts.size() == 1 and fe.first_act().id == "festival" and fe.first_act().is_last()
		and fe.first_act().director == FestivalDirector, "the Feast's Festival is The Long Night's act, alone and last")
	t.check(MissionBook.feast("procession").first_act().director == ProcessionDirector, "and so is the Procession")
	t.check(is_equal_approx(fe.first_act().rite_penalty, BanishingRite.PENALTY)
		and is_equal_approx(MissionBook.feast("procession").first_act().rite_penalty, BanishingRite.PENALTY)
		and is_equal_approx(MissionBook.long_night().act("festival").rite_penalty, MissionBook.NIGHT_RITE_PENALTY),
		"the Feast keeps the 40 s rite; The Long Night's act has 20 (%.0f, %.0f)" % [fe.first_act().rite_penalty,
		MissionBook.long_night().act("festival").rite_penalty])
	t.check(not fe.scored and not MissionBook.feast("procession").scored and MissionBook.long_night().scored,
		"the Feast is an unscored night (v0.10 M5); The Long Night is still scored")
	var warned := NightState.new()
	warned.bell_rang = true
	fe.first_act().night = warned
	t.check(fe.response_profile(ResponseProfile.DEFAULT).tier == ResponseProfile.Tier.ORGANIZED,
		"after a rung bell the Feast's Prepare shows the Organized town")
	t.check(MissionBook.long_night().response_profile(ResponseProfile.DEFAULT).tier_name() == "Unaware",
		"The Long Night still opens on a sleeping town")

	# The Warning rework, section 10: two Tier 1 cards are renamed; ids and the banners derived from the names follow.
	var tc := MissionBook.tax_collector()
	var sh := MissionBook.spoiled_harvest()
	t.check(tc.id == "tax_collector" and tc.name == "The King's Tribute" and tc.intro_banner == "THE KING'S TRIBUTE",
		"the tax collector's card is The King's Tribute, its id unchanged (%s)" % [tc.intro_banner])
	t.check(sh.id == "spoiled_harvest" and sh.name == "The Broken Harvest" and sh.intro_banner == "THE BROKEN HARVEST",
		"the harvest card is The Broken Harvest, its id unchanged (%s)" % [sh.intro_banner])
	t.check(UiTheme.base_font().has_char("'".unicode_at(0)), "the pixel font draws the apostrophe")


## Tier 2 plan 2, Task 1B: the four stubs, DAY_ONLY by id, and the results' titles from the def.
static func _tier2_new(t) -> void:
	t.check(MissionBook.TIER2_NEW == ["three_omens", "feud", "mask", "usurper", "trial"], "TIER2_NEW lists the five ids in order")
	var built := true
	var bad := PackedStringArray()
	for id: String in MissionBook.TIER2_NEW:
		var m := MissionBook.get_mission(id)
		var lantern := LanternWatch.KIND_OMEN if id == MissionBook.THREE_OMENS else LanternWatch.KIND_WATCH
		if m.id != id or m.tier != 2 or m.slots != 4 or m.lantern != lantern or m.director == null:
			bad.append(id)
			built = false
	t.check(built, "each TIER2_NEW id builds its own def at tier 2 with 4 slots and the watch Lantern (omens: the omen Lantern) (bad: %s)" % ", ".join(bad))
	t.check(MissionBook.feud().director == FeudDirector and MissionBook.mask().director == MaskDirector
		and MissionBook.usurper().director == UsurperDirector and MissionBook.trial().director == TrialDirector, "each builder reads its director's make_def()")
	var only := {}
	for id: String in MissionBook.TIER2_NEW:
		only[id] = MissionBook.day_only(id)
	t.check(only["three_omens"] and only["feud"] == FeudDirector.DAY_ONLY and only["mask"] == MaskDirector.DAY_ONLY
		and only["usurper"] == UsurperDirector.DAY_ONLY and only["trial"] == TrialDirector.DAY_ONLY and not MissionBook.day_only("warning")
		and not MissionBook.day_only("nonsense"), "day_only: three_omens yes; feud/mask/usurper/trial follow their director's DAY_ONLY (%s)" % [only])
	var omens := MissionBook.three_omens()
	var plain := MissionBook.feud()
	t.check(ResultsScreen.title_for(true, "omens", omens) == "THE HERALD" and ResultsScreen.title_for(false, "sermon", omens) == "THE SERMON ENDS"
		and ResultsScreen.title_for(false, "dawn", omens) == ResultsScreen.title_for(false, "dawn")
		and ResultsScreen.title_for(true, "x", plain) == ResultsScreen.title_for(true, "x")
		and ResultsScreen.title_for(false, "sermon", plain) == ResultsScreen.title_for(false, "sermon")
		and ResultsScreen.title_for(false, "sermon") == "THE CROWD BELIEVES",
		"title_for: a won three_omens reads THE HERALD; a lost one by sermon reads THE SERMON ENDS; a def without titles changes nothing")
