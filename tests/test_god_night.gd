extends RefCounted
## God P1 Task 5 (spec §9.1, §8, §7): an Endless Night night -- the seeded draw with no repeat (since 2026-12-04 the shuffle bag: every
## tier mission once before any repeats, the user's mission rotation), the god's def (slots, Might, pool, clock),
## Divine Power and Faith banked, the lost and forfeited nights, and Mission's hooks.


static func run(t) -> void:
	GodTree.dev_fill = true
	_draw_no_repeat(t)
	_draw_seeded(t)
	_draw_tier(t)
	_retired(t)
	_bag_first_round(t)
	_bag_rounds(t)
	_bag_seeded(t)
	_bag_hunt(t)
	_bag_town(t)
	_bag_tier_change(t)
	_bag_file(t)
	_bag_old_file(t)
	_def(t)
	_def_empty(t)
	_def_acts(t)
	_dp(t)
	_dp_caught(t)
	_dp_lost(t)
	_tier_scale(t)
	_forfeit(t)
	_wish_seed(t)
	_bests(t)
	_mission_hooks(t)
	_bank_conquest(t)
	_bank_no_conquest(t)
	_fill_paid_to_the_clamp(t)
	_faith_not_doubled(t)
	_hunt_no_conquest(t)
	_forfeit_alive(t)
	_believer_seed(t)
	_results_conquest_line(t)
	_conquer_bonus(t)
	_draw_town(t)
	_gauge(t)
	GodTree.dev_fill = false


static func _slot(type := "ruin", seed_value := 3) -> GodSlot:
	return GodSlot.make(1, type, seed_value)


## A report's "descend" as Descent.report() gives it, for the keys banking reads.
static func _outcome(main: bool, kept: int, earned: int, main_time := 150.0, tier := 1) -> Dictionary:
	return {"won": main, "descend": {"tier": tier, "main": main, "kept": kept, "earned": earned, "main_time": main_time if main else 0.0}}


static func _draw_no_repeat(t) -> void:
	var s := _slot()
	var seen := {}
	var last := ""
	var repeats := 0
	for i in 40:
		var id := GodNight.draw(s)
		seen[id] = true
		if id == last:
			repeats += 1
		s.in_night = id
		GodNight.forfeit(s)
		s.notice = 0  # P1's draw only: the Hunt is P2's and is proved in test_god_lantern
		last = id
	t.check(repeats == 0, "no night is drawn twice in a row (%d repeats in 40)" % repeats)
	var missing := []
	for id in TierBook.missions(1):
		if not seen.has(id):
			missing.append(id)
	t.check(missing.is_empty(), "every Tier 1 mission is drawn at least once in 40 nights (never drawn: %s)" % [missing])


static func _draw_seeded(t) -> void:
	var s := _slot()
	t.check(GodNight.draw(s) == GodNight.draw(s), "the same slot gives the same night (no state changes)")
	var copy := _slot()
	t.check(GodNight.draw(copy) == GodNight.draw(s), "a copy with the same seed and night draws the same")
	var runs: Array[String] = []
	for seed_value in [3, 4]:
		var g := _slot("ruin", seed_value)
		var run := ""
		for i in 10:
			var id := GodNight.draw(g)
			run += id + ","
			g.in_night = id
			GodNight.forfeit(g)
			g.notice = 0  # P1's draw only: the Hunt is P2's and is proved in test_god_lantern
		runs.append(run)
	t.check(runs[0] != runs[1], "seeds 3 and 4 give different ten-night runs (%s | %s)" % [runs[0], runs[1]])


static func _draw_tier(t) -> void:
	var s := _slot()
	s.tier = 2
	var id := GodNight.draw(s)
	t.check(TierBook.missions(2).has(id), "a tier 2 god draws a tier 2 mission (%s)" % id)
	var seen := {}
	for n in range(0, 40):  # played and banked, so the rotation's bag (staging) moves on
		seen[_play(s)] = true
	var keys := seen.keys()
	keys.sort()
	var want := Array(TierBook.missions(2))
	want.sort()
	t.check(keys.size() > 1 and keys.all(func(k: String) -> bool: return want.has(k)) and want == ["feud", "mask", "three_omens", "trial", "usurper"],
		"a Tier 2 god draws only the five new ids (%s)" % [keys])


## Tier 2 plan 2, 6A: the five old Omen missions are off the board but a save may still name them.
static func _retired(t) -> void:
	var s := _slot()
	s.tier = 2
	s.bests = {"bell_ringers": {"cleared": true, "fastest": 200.0, "most_wishes": 1}, "feud": {"cleared": true, "fastest": 150.0, "most_wishes": 0}}
	s.last_mission = "informer"
	var file := "user://test_god_retired.cfg"
	t.check(s.write(file) == OK, "the retired-ids save is written")
	var r := GodSlot.read(file)
	t.check(r != null and r.bests.has("bell_ringers") and r.bests.has("feud") and r.last_mission == "informer" and r.tier == 2,
		"a save with retired Tier 2 clears and bests keeps them and Wrath open (%s)" % [r.bests if r != null else null])
	var d := DescendState.new()
	d.cleared = PackedStringArray(["warning", "miras_house", "broken_lanterns", "bell_ringers", "market_panic", "informer"])
	d.open_tier = 3
	var cfg := ConfigFile.new()
	d.write(cfg)
	var back := DescendState.read(cfg)
	t.check(back.cleared.size() == 6 and back.is_open(3) and back.cleared_in(2) == 0 and back.progress_line(2) == "Omen 0 / 3 cleared: Wrath is open",
		"the board's clears keep the retired ids and Wrath open; the progress line counts the live board only (%s)" % back.progress_line(2))
	s.in_night = "bell_ringers"
	t.check(s.write(file) == OK and GodSlot.read(file).in_night == "bell_ringers" and GodNight.def_for(s, "bell_ringers") != null,
		"a god saved mid-night in bell_ringers is still in that night")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	t.check(Game.play_id("feud", "") == "feud" and not MissionBook.is_dev("feud") and Game.play_id("bell_ringers", "") == "" and Game.play_id("festival", "") == "",
		"play_id accepts feud; is_dev(feud) is false")
	var camp_ok := true
	for id in ["miras_house", "broken_lanterns"]:
		var c := Mission.def_for(id, false, null)
		var b := Mission.def_for(id, true, null)
		camp_ok = camp_ok and c != null and c.id == id and b != null and b.id == id and b.tier == 2 and TierBook.known(id)
	t.check(camp_ok, "Mira's House and Broken Lanterns still play as campaign nights (and as board versions at tier 2)")


## Plays the slot's drawn night and banks it as a lost one (the Notice put back to 0 so no Hunt comes); returns the id drawn.
static func _play(s: GodSlot) -> String:
	var id := GodNight.draw(s)
	GodNight.bank(s, id, PackedStringArray(), _outcome(false, 0, 0))
	s.notice = 0
	return id


## The mission rotation (the user, 2026-12-04, "experience all missions first"): a fresh god at any tier meets every mission of that tier
## exactly once in its first five nights.
static func _bag_first_round(t) -> void:
	var bad := []
	for tier in range(1, TierBook.ENDLESS_TOP + 1):
		for sd in range(1, 21):
			var s := _slot("ruin", sd)
			s.tier = tier
			var seen := {}
			for i in TierBook.missions(tier).size():
				seen[_play(s)] = true
			var want := TierBook.missions(tier)
			var ok := seen.size() == want.size()
			for id in want:
				ok = ok and seen.has(id)
			if not ok:
				bad.append([tier, sd, seen.keys()])
	t.check(bad.is_empty(), "tiers 1-2, seeds 1-20: the first five nights are the tier's five missions, once each (%s)" % [bad])
	# Above TierBook.ENDLESS_TOP the old Tier 3-5 missions are hidden: the nights come from Tiers 1-2, never the same twice in a row.
	var high := []
	for tier in range(TierBook.ENDLESS_TOP + 1, 6):
		for sd in range(1, 21):
			var s := _slot("ruin", sd)
			s.tier = tier
			var last := ""
			for i in 10:
				var id := _play(s)
				var tb := TierBook.board_tier(id)
				if tb < 1 or tb > TierBook.ENDLESS_TOP or id == last:
					high.append([tier, sd, i, id])
				last = id
	t.check(high.is_empty(), "tiers 3-5, seeds 1-20: ten nights of Tier 1-2 missions, none twice in a row (%s)" % [high])


## Round after round: never the same mission twice in a row (a new round never opens with the one that closed the last), every round is the
## whole tier once, and the rounds are shuffled anew (not one order repeated).
static func _bag_rounds(t) -> void:
	var repeats := 0
	var bad_rounds := 0
	var reshuffled := 0
	for sd in range(1, 41):
		var s := _slot("ruin", sd)
		var last := ""
		var orders := {}
		for r in 4:
			var order := PackedStringArray()
			for i in 5:
				var id := _play(s)
				if id == last:
					repeats += 1
				last = id
				order.append(id)
			var sorted := order.duplicate()
			sorted.sort()
			var want := TierBook.missions(1)
			want.sort()
			if sorted != want:
				bad_rounds += 1
			orders[",".join(order)] = true
		if orders.size() > 1:
			reshuffled += 1
	t.check(repeats == 0, "four rounds for seeds 1-40: no night repeats the one before (%d repeats)" % repeats)
	t.check(bad_rounds == 0, "every round of five is the tier's five missions (%d bad rounds)" % bad_rounds)
	t.check(reshuffled == 40, "each god's rounds are shuffled anew (%d of 40)" % reshuffled)


## The same slot draws the same night until one counts (quit from Prepare and return); the bag's state alone decides, not the draw.
static func _bag_seeded(t) -> void:
	var s := _slot("ruin", 12)
	_play(s)
	_play(s)
	var twin := _slot("ruin", 12)
	_play(twin)
	_play(twin)
	var a := GodNight.draw(s)
	t.check(a == GodNight.draw(s) and a == GodNight.draw(twin) and s.bags == twin.bags,
		"two draws and a twin god agree (%s, %s)" % [a, GodNight.draw(twin)])
	t.check(s.bag_left().size() == 3 and s.bag_left().has(a), "drawing takes nothing from the bag (%s)" % [s.bag_left()])
	var other := _slot("ruin", 13)
	var runs := PackedStringArray()
	for g: GodSlot in [_slot("ruin", 12), other]:
		var run := ""
		for i in 5:
			run += _play(g) + ","
		runs.append(run)
	t.check(runs[0] != runs[1], "two seeds shuffle differently (%s | %s)" % [runs[0], runs[1]])


## The Hunt interrupts the bag without taking from it; the night after it is the bag's next, and not the mission played before the Hunt.
static func _bag_hunt(t) -> void:
	var bad := []
	for sd in range(1, 31):
		var s := _slot("ruin", sd)
		for i in sd % 5 + 1:  # 1..5 nights: the fifth closes the round, so the Hunt falls at a round's end too
			_play(s)
		var played := s.bags.duplicate(true)
		var before := s.last_mission
		s.notice = GodSlot.NOTICE_MAX
		var hunt := GodNight.draw(s)
		GodNight.bank(s, hunt, PackedStringArray(), _outcome(true, 0, 0))
		var next := GodNight.draw(s)
		if not GodNight.is_hunt(hunt) or s.bags != played or s.before_hunt != before \
				or next == before or not s.bag_left().has(next):
			bad.append([sd, hunt, next, before, s.bags])
	t.check(bad.is_empty(), "seeds 1-30: the Hunt takes nothing from the bag and the next night is the bag's, not the one before the Hunt (%s)" % [bad])
	# Only the mission before the Hunt is left in the bag: the bag wins (no other mission is in this round).
	var s := _slot("ruin", 5)
	var all := TierBook.missions(1)
	s.bags = {1: {"round": 0, "played": PackedStringArray([all[0], all[1], all[2], all[3]])}}
	s.before_hunt = all[4]
	s.last_mission = String(GodNight.HUNTS[0].id)
	t.check(GodNight.draw(s) == all[4], "the last of the bag is drawn even when it was played before the Hunt (%s)" % GodNight.draw(s))


## A town that does not host the bag's next passes it over: it stays in the bag for a night elsewhere. A town that hosts none of what is
## left draws another hostable mission (not the last) and leaves the bag as it is; a town that hosts nothing draws "".
static func _bag_town(t) -> void:
	var s := _slot("ruin", 8)
	var first := GodNight.draw(s)
	var skip := func(id: String) -> bool: return id != first
	var here := GodNight.draw_hosted(s, skip)
	t.check(here != first and here != "" and s.bag_left().has(here), "a town without %s draws the bag's next it hosts (%s)" % [first, here])
	GodNight.bank(s, here, PackedStringArray(), _outcome(false, 0, 0))
	s.notice = 0
	# the draw is the seeded pick of the unplayed (Mission Cards R5), so the passed-over mission stays in the bag and may come, not "comes first"
	var ever_first := false
	for n in 30:
		s.night += 1  # a new night, a new seeded pick; the bag is untouched
		ever_first = ever_first or GodNight.draw(s) == first
		t.check(s.bag_left().has(GodNight.draw(s)), "a town that hosts it draws from the unplayed")
	t.check(s.bag_left().has(first) and ever_first, "the passed-over %s stays in the bag and comes in a town that hosts it" % first)
	_play(s)
	var only := s.bag_left()
	var none_left := func(id: String) -> bool: return not only.has(id)
	var fallback := GodNight.draw_hosted(s, none_left)
	t.check(fallback != "" and not only.has(fallback) and fallback != s.last_mission,
		"a town hosting none of the bag draws another hostable mission, not the last (%s)" % fallback)
	var left_before := s.bag_left()
	GodNight.bank(s, fallback, PackedStringArray(), _outcome(false, 0, 0))
	s.notice = 0
	t.check(s.bag_left() == left_before, "and that night leaves the bag as it was (%s)" % [s.bag_left()])
	t.check(GodNight.draw_hosted(s, func(_id: String) -> bool: return false) == "", "a town hosting nothing draws \"\"")


## A god that rises a tier starts that tier's bag: every mission of the new tier is in it, and the old tier's bag is kept.
static func _bag_tier_change(t) -> void:
	var s := _slot("ruin", 4)
	_play(s)
	_play(s)
	s.tier = 2
	var left := s.bag_left()
	left.sort()
	var want := TierBook.missions(2)
	want.sort()
	t.check(left == want, "at tier 2 the bag holds the five Tier 2 missions (%s)" % [left])
	var seen := {}
	for i in 5:
		seen[_play(s)] = true
	t.check(seen.size() == 5 and int(s.bags[2].round) == 1 and (s.bags[2].played as PackedStringArray).is_empty(),
		"and its first five nights are those five, once each (%s; %s)" % [seen.keys(), s.bags])
	t.check(s.bags[1].played.size() == 2 and int(s.bags[1].round) == 0 and s.bag_left(1).size() == 3, "and the Tier 1 bag is kept (%s)" % [s.bags[1]])


## The bag is saved with the god and read back; the read god draws what the god drew.
static func _bag_file(t) -> void:
	var file := "user://test_god_night_bag.cfg"
	var s := _slot("ruin", 21)
	for i in 7:
		_play(s)
	s.write(file)
	var back := GodSlot.read(file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	t.check(back != null and back.bags == s.bags and int(s.bags[1].round) == 1 and s.bags[1].played.size() == 2,
		"the bag round-trips (%s)" % [back.bags if back != null else "no slot"])
	t.check(back != null and GodNight.draw(back) == GodNight.draw(s), "and the read god draws the same night")


## A file from before the rotation (no bag keys) reads as a fresh bag: the whole tier, and its first draw is not the last mission. Unknown
## or other-tier ids in a bag are dropped.
static func _bag_old_file(t) -> void:
	var file := "user://test_god_night_bag_old.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value(GodSlot.SECTION, "type", "ruin")
	cfg.set_value(GodSlot.SECTION, "seed", 33)
	cfg.set_value(GodSlot.SECTION, "night", 9)
	cfg.set_value(GodSlot.SECTION, "last_mission", "lost_lamb")
	cfg.save(file)
	var old := GodSlot.read(file)
	t.check(old != null and old.bags.is_empty() and old.bag_left().size() == TierBook.missions(1).size(),
		"an old file reads a fresh bag of the whole tier")
	var ok := true
	for sd in range(1, 31):
		old.seed = sd
		ok = ok and GodNight.draw(old) != "lost_lamb"
	t.check(ok, "and its first draw is never the last mission played (seeds 1-30)")
	var seen := {}
	old.seed = 33
	for i in 5:
		seen[_play(old)] = true
	t.check(seen.size() == 5, "then the five Tier 1 missions come once each (%s)" % [seen.keys()])
	cfg.set_value(GodSlot.SECTION, "bag_tier", 1)
	cfg.set_value(GodSlot.SECTION, "bag_round", 2)
	cfg.set_value(GodSlot.SECTION, "bag_played", PackedStringArray(["warning", "bishop", "no_such", "warning"]))
	cfg.save(file)
	var junk := GodSlot.read(file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	t.check(junk != null and junk.bags == {1: {"round": 2, "played": PackedStringArray(["warning"])}},
		"other-tier, unknown and repeated ids are dropped (%s)" % [junk.bags if junk != null else "no slot"])


static func _def(t) -> void:
	var s := _slot()
	s.bought = {"might": 2, "slot": 1, "clock": 2}
	var d := GodNight.def_for(s, "warning")
	t.check(d.slots == 4, "slots are the god's: 3 + 1 (%d)" % d.slots)
	t.check(d.dp_capacity == 8, "Might is the tier's 6 + 2 (%d)" % d.dp_capacity)
	t.check(d.pool == s.in_tree(), "the pool is the god's draftable abilities (%s)" % [d.pool])
	t.check(is_equal_approx(d.clock, TierBook.clock(1) + 30.0), "the clock is the tier's + 30 s (%s)" % d.clock)
	t.check(is_equal_approx(d.stretch, TierBook.board("warning").stretch), "the event stretch keeps the tier's (%s)" % d.stretch)
	t.check(d.director == StarfallDirector, "The Warning keeps its StarfallDirector")
	t.check(d.tier == 1, "the night is on the god's tier (%d)" % d.tier)


static func _def_empty(t) -> void:
	GodTree.dev_fill = false
	var s := _slot()
	s.learned = {}
	var d := GodNight.def_for(s, "warning")
	t.check(d.pool == PackedStringArray([GodNight.NO_POWERS]), "a god with nothing to draft gets the sentinel pool (%s)" % [d.pool])
	t.check(not d.allows("smite"), "and no power is allowed (not every power)")
	GodTree.dev_fill = true


static func _def_acts(t) -> void:
	var s := _slot()
	s.tier = 5
	s.bought = {"might": 1, "slot": 2, "clock": 1}
	var d := GodNight.def_for(s, "long_night")
	var plain := TierBook.board("long_night")
	t.check(d.has_acts() and d.acts.size() == plain.acts.size(), "The Long Night keeps its acts (%d)" % d.acts.size())
	for i in d.acts.size():
		var a: ActDef = d.acts[i]
		var b: ActDef = plain.acts[i]
		t.check(a.slots == s.slots(), "act %s: the god's slots (%d)" % [a.id, a.slots])
		t.check(a.dp_capacity == s.max_might(), "act %s: the god's Might (%d)" % [a.id, a.dp_capacity])
		t.check(a.pool == s.in_tree(), "act %s: the god's pool" % a.id)
		t.check(is_equal_approx(a.clock, b.clock + s.extra_clock()), "act %s: its board clock + the Faith clock (%s vs %s)" % [a.id, a.clock, b.clock])


static func _dp(t) -> void:
	var s := _slot()
	var out := GodNight.bank(s, "warning", PackedStringArray(["smite"]), _outcome(true, 2, 30))
	t.check(out.divine_power == 120, "main plus two wishes at tier 1 is 120 Divine Power (%d)" % out.divine_power)
	t.check(s.level == 3 and out.level == 3, "120 Divine Power is level 3 (%d)" % s.level)
	t.check(s.points == 2 and out.points == 2, "two levels, two points (%d)" % s.points)
	t.check(s.faith == 30 and out.faith == 30 and out.faith_total == 30, "30 believers are 30 Faith (%d)" % s.faith)
	t.check(s.night == 1 and out.night == 1, "the night counts (%d)" % s.night)
	t.check(s.last_mission == "warning", "the mission is remembered (%s)" % s.last_mission)
	t.check(s.carried == {"smite": 1}, "the drafted ability is carried once (%s)" % [s.carried])
	t.check(s.loadout.is_empty(), "bank no longer remembers a loadout")
	t.check(out.bar == [s.divine_power, s.need()], "the bar is the god's (%s)" % [out.bar])
	t.check(out.notice == 10 and out.notice_change == 10, "this fixture has no ascent, so it is a caught win: Notice +10 (%d)" % out.notice)
	t.check(out.believers == 30, "believers banked: 30 (%d)" % out.believers)


static func _dp_caught(t) -> void:
	var s := _slot()
	var out := GodNight.bank(s, "warning", PackedStringArray(["smite"]), _outcome(true, 0, 10))
	t.check(out.divine_power == 80, "caught after the main objective: only the main's 80 (%d)" % out.divine_power)
	t.check(s.faith == 10, "its believers still bank (%d)" % s.faith)


static func _dp_lost(t) -> void:
	var s := _slot()
	var out := GodNight.bank(s, "warning", PackedStringArray(["smite"]), _outcome(false, 0, 0))
	t.check(out.divine_power == 0 and s.faith == 0, "a lost night earns nothing (%d, %d)" % [out.divine_power, s.faith])
	t.check(s.night == 1 and s.last_mission == "warning", "but it counts and is remembered (%d, %s)" % [s.night, s.last_mission])


static func _tier_scale(t) -> void:
	var s := _slot()
	s.tier = 3
	var out := GodNight.bank(s, "tax_collector", PackedStringArray(), _outcome(true, 1, 0, 150.0, 3))
	t.check(out.divine_power == 300, "tier 3, main, one wish: 240 + 60 = 300 (%d)" % out.divine_power)
	t.check(GodNight.divine_power({"tier": 3, "main": true, "kept": 1}) == 300, "divine_power() reads a report's descend")


static func _forfeit(t) -> void:
	var s := _slot()
	s.in_night = "tax_collector"
	s.faith = 7
	var level := s.level
	var out := GodNight.forfeit(s)
	t.check(s.night == 1 and s.last_mission == "tax_collector" and s.in_night == "", "a forfeit counts the night and closes it (%d, %s, %s)" % [s.night, s.last_mission, s.in_night])
	t.check(s.faith == 7 and s.level == level, "and earns nothing")
	t.check(out.line == "Night 1 was abandoned: a lost night. Lantern Notice +25%." and out.night == 1, "its line (%s)" % out.line)


static func _wish_seed(t) -> void:
	var s := _slot()
	var a := GodNight.wish_seed(s, "warning")
	t.check(a == GodNight.wish_seed(_slot(), "warning"), "the wish seed is stable for the same slot, night and id")
	t.check(a != GodNight.wish_seed(s, "tax_collector"), "and differs by mission")
	s.night += 1
	t.check(a != GodNight.wish_seed(s, "warning"), "and differs after the night counts")


static func _bests(t) -> void:
	var s := _slot()
	GodNight.bank(s, "warning", PackedStringArray(["smite"]), _outcome(true, 1, 5, 200.0))
	var out := GodNight.bank(s, "warning", PackedStringArray(["smite"]), _outcome(true, 2, 5, 150.0))
	t.check(s.bests.get("warning", {}) == {"cleared": true, "fastest": 150.0, "most_wishes": 2}, "the bests keep the fastest and the most wishes (%s)" % [s.bests])
	t.check(out.bests.size() == 2, "both are reported as new (%s)" % [out.bests])
	t.check(s.carried.get("smite", 0) == 2, "two nights, carried twice")


## A gauge night (Might gauge, Task 4): the def carries the gauge, the seal, the god's type and every learned key; bank counts the keys cast.
static func _gauge(t) -> void:
	var s := _slot()
	s.bought = {"might": 2, "slot": 3}
	var keys := s.in_tree()
	s.sealed = keys[0]
	s.seal_nights = 2
	s.loadout = PackedStringArray(["ember"])
	var defs: Array = [GodNight.def_for(s, "warning"), GodNight.def_for(s, "first_taste"), GodNight.def_for(s, GodNight.HUNTS[0].id)]
	var long := GodNight.def_for(s, "long_night")
	for a: ActDef in long.acts:
		defs.append(a)
	defs.append(long)
	for d: MissionDef in defs:
		t.check(d.pool == s.in_tree() and d.pool.has(s.sealed), "%s: the pool is every learned key, the sealed one too" % d.id)
		t.check(d.sealed == s.sealed and d.god_type == s.type, "%s: the seal and the god's type (%s, %s)" % [d.id, d.sealed, d.god_type])
		t.check(d.might_capacity == s.max_might() and is_equal_approx(d.might_refill, s.refill_seconds()) and d.gauge(),
			"%s: the gauge's size and refill (%d, %s)" % [d.id, d.might_capacity, d.might_refill])
	t.check(is_equal_approx(s.refill_seconds(), 45.0), "the fixture's refill is 45 s")
	var plain := TierBook.board("warning", null)
	t.check(not plain.gauge() and plain.sealed == "" and plain.god_type == "" and plain.might_capacity == 0, "a board def has no gauge")
	var before := s.carried.duplicate()
	var other := keys[1]
	GodNight.bank(s, "warning", PackedStringArray([keys[0]]), _outcome(true, 0, 0))
	t.check(int(s.carried.get(keys[0], 0)) == int(before.get(keys[0], 0)) + 1, "a cast key is carried once more")
	t.check(int(s.carried.get(other, 0)) == int(before.get(other, 0)), "a key not cast is unchanged")
	t.check(s.loadout == PackedStringArray(["ember"]), "bank leaves the loadout alone (%s)" % [s.loadout])
	t.check(GodNight.night_loadout(s) == s.in_tree(), "night_loadout is everything learned")
	s.learned = {}
	t.check(GodNight.night_loadout(s).is_empty(), "nothing learned: an empty loadout")


static func _mission_hooks(t) -> void:
	var s := _slot()
	var m := Mission.new()
	m.night_def = func() -> MissionDef: return GodNight.def_for(s, "warning")
	t.check(m._mission_def(PackedStringArray()).pool == s.in_tree(), "night_def replaces the mission's def")
	t.check(m.restart_locked == false, "R restarts unless locked")
	t.check(m.has_signal("clock_started"), "the mission announces its clock starting")
	t.check(m.has_signal("decided") and m.report_on_decision == false, "the mission can report when a run is decided; off unless Endless sets it (review M1)")
	m.free()


static func _conquest_entry(alive: int, lost := 2) -> Dictionary:
	return {"town": "aldermere", "carried_alive": alive, "named": 0, "fill": 0, "lost": lost}


static func _bank_conquest(t) -> void:
	var s := _slot()
	s.believers["aldermere"] = 50
	var out := _outcome(true, 0, 30)
	out.descend["main"] = true
	out["conquest"] = _conquest_entry(48)
	var res := GodNight.bank(s, "tax_collector", PackedStringArray(["smite"]), out)
	t.check(int(s.believers.aldermere) == 48 and int(res.conquest.count) == 48, "the roll's 48 survivors become the town's count (%s)" % [s.believers])
	t.check(int(res.faith) == 30 * GodSlot.FAITH_PER_BELIEVER and s.faith == int(res.faith), "Faith is still exactly what was earned (%s)" % [res.faith])


static func _bank_no_conquest(t) -> void:
	var s := _slot()
	s.believers["aldermere"] = 50
	var res := GodNight.bank(s, "tax_collector", PackedStringArray(["smite"]), _outcome(true, 0, 5))
	t.check(int(s.believers.aldermere) == 50 and res.conquest == {}, "an outcome without a conquest leaves the counts alone and says {} (%s)" % [res.conquest])


static func _hunt_no_conquest(t) -> void:
	var s := _slot()
	s.believers["aldermere"] = 50
	s.notice = 100
	t.check(GodNight.is_hunt(GodNight.draw(s)), "the Hunt is due")
	var out := _outcome(true, 0, 5)
	out["conquest"] = _conquest_entry(10)
	var res := GodNight.bank(s, GodNight.draw(s), PackedStringArray(["smite"]), out)
	t.check(int(s.believers.aldermere) == 50 and res.conquest == {}, "a Hunt changes no town count (%s)" % [s.believers])


static func _forfeit_alive(t) -> void:
	var s := _slot()
	s.believers["aldermere"] = 50
	s.last_town = "aldermere"
	s.in_night = "tax_collector"
	var out := GodNight.forfeit(s, 41)
	t.check(int(s.believers.aldermere) == 41 and int(out.conquest.count) == 41 and out.conquest.town == "aldermere", "a forfeit keeps who was alive (%s)" % [s.believers])
	var s2 := _slot()
	s2.believers["aldermere"] = 50
	s2.in_night = "tax_collector"
	var out2 := GodNight.forfeit(s2)
	t.check(int(s2.believers.aldermere) == 50 and int(out2.conquest.count) == 50, "no count given keeps the saved one (%s)" % [s2.believers])


static func _believer_seed(t) -> void:
	var s := _slot()
	var a := GodNight.believer_seed(s, "warning")
	t.check(a == GodNight.believer_seed(_slot(), "warning") and a != GodNight.wish_seed(s, "warning"), "the believer seed is stable and its own")
	s.night += 1
	t.check(a != GodNight.believer_seed(s, "warning"), "and differs by night")


static func _results_conquest_line(t) -> void:
	var base := {"god": {"divine_power": 5, "levels": [], "capped": false, "believers": 1, "faith": 1, "faith_total": 1, "notice": 0, "night": 2}}
	var plain := ResultsScreen.god_lines(base)
	var with_c := base.duplicate(true)
	with_c.god["conquest"] = {"town": "aldermere", "percent": 12, "converts": 4, "lost": 1}
	var got := ResultsScreen.god_lines(with_c)
	t.check(got.size() == plain.size() + 1 and got[got.size() - 2] == "Aldermere 12%   converts +4   believers lost 1" and got[got.size() - 1] == "Night 2",
		"the conquest line sits before the Night line (%s)" % [got])
	t.check(ResultsScreen.god_lines(base) == plain, "without it the lines are as before")


static func _faith_not_doubled(t) -> void:
	var s := _slot()
	s.believers["aldermere"] = 0
	var out := _outcome(true, 0, 40)
	out.descend["main"] = true
	out["conquest"] = {"town": "aldermere", "carried_alive": 30, "named": 2, "fill": 6, "lost": 0}
	var before := s.faith
	var res := GodNight.bank(s, "tax_collector", PackedStringArray(["smite"]), out)
	t.check(int(res.faith) == 46 * GodSlot.FAITH_PER_BELIEVER and s.faith == before + int(res.faith), "Faith is the earned plus the fill (%s)" % [res.faith])
	t.check(int(res.conquest.count) == 38 and int(res.conquest.converts) == 8, "the count is 38 (%s)" % [res.conquest])
	var s2 := _slot()
	var o2 := _outcome(true, 0, 40)
	o2.descend["main"] = true
	var r2 := GodNight.bank(s2, "tax_collector", PackedStringArray(["smite"]), o2)
	t.check(int(r2.faith) == 40 * GodSlot.FAITH_PER_BELIEVER, "with no conquest entry, Faith is the earned alone (%s)" % [r2.faith])


## Final review 6: Faith for a fill is paid for the converts actually banked beyond the named ones, not the fill asked for: a town one
## short of full pays for one convert although three were asked.
static func _fill_paid_to_the_clamp(t) -> void:
	var pop := Conquest.population("aldermere")
	var s := _slot()
	var out := _outcome(true, 0, 30)
	out.descend["main"] = true
	out["conquest"] = {"town": "aldermere", "carried_alive": pop - 1, "named": 0, "fill": 3, "lost": 0}
	var res := GodNight.bank(s, "tax_collector", PackedStringArray(["smite"]), out)
	t.check(int(res.conquest.count) == pop, "setup: the town is filled to its people (%s)" % [res.conquest])
	t.check(int(res.faith) == (30 + 1) * GodSlot.FAITH_PER_BELIEVER + Conquest.CONQUER_FAITH,
		"a fill of 3 into a town one short pays for 1 convert (%s)" % [res.faith])
	var s2 := _slot()
	var o2 := _outcome(true, 0, 30)
	o2.descend["main"] = true
	o2["conquest"] = {"town": "aldermere", "carried_alive": pop - 2, "named": 1, "fill": 3, "lost": 0}
	var r2 := GodNight.bank(s2, "tax_collector", PackedStringArray(["smite"]), o2)
	t.check(int(r2.faith) == (30 + 1) * GodSlot.FAITH_PER_BELIEVER + Conquest.CONQUER_FAITH,
		"the named take their place first: pop-2 carried, 1 named, fill 3 pays 1 (%s)" % [r2.faith])


## A conquered town pays Faith on a banked ordinary night, over what the night earned and the fill paid.
static func _conquer_bonus(t) -> void:
	var s := _slot()
	var pop := Conquest.population("aldermere")
	var out := _outcome(true, 0, 30)
	out["conquest"] = {"town": "aldermere", "carried_alive": pop - 5, "named": 0, "fill": 5, "lost": 0}
	var res := GodNight.bank(s, "tax_collector", PackedStringArray(["smite"]), out)
	t.check(Conquest.conquered(s, "aldermere") and int(res.conquer_faith) == Conquest.CONQUER_FAITH, "the night fills the town: conquered, bonus 5 (%s)" % [res.get("conquer_faith")])
	t.check(int(res.faith) == (30 + 5) * GodSlot.FAITH_PER_BELIEVER + Conquest.CONQUER_FAITH and s.faith == int(res.faith),
		"the night pays earned + fill + the conquered bonus (%s)" % [res.faith])
	var plain := _slot()
	var res2 := GodNight.bank(plain, "tax_collector", PackedStringArray(["smite"]), _outcome(true, 0, 30))
	t.check(int(res2.conquer_faith) == 0, "no conquered town: no bonus")
	var lines := ResultsScreen.god_lines({"god": res})
	t.check(lines.has("Conquered towns: Faith +5"), "the results say it (%s)" % [lines])


## Aldermere's draw is as it was; the Capital's is proved in test_capital_god_night.
static func _draw_town(t) -> void:
	var same := true
	for night in range(0, 31):
		for sd in range(1, 21):
			var s := _slot("ruin", sd)
			s.night = night
			same = same and GodNight.draw(s) == GodNight.draw(s, "aldermere")
	t.check(same, "draw(slot) is draw(slot, aldermere) for nights 0..30 and seeds 1..20")
	var cap := GodNight.draw(_slot(), "capital")
	t.check(cap == "" or MissionBook.hostable(cap, City.by_id(&"capital")), "the Capital draws only what it hosts (%s)" % cap)
