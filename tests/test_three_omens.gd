extends RefCounted
## The Three Omens (Tier 2, spec 5.1; plan Task 5 with pre-flight B4, B5, S1-S5, S7, S8, S12, S15, S16, S19, S22, S25, F5, F7): three crowds and
## their priests at three of five spots, the 5 s explanation, the replacement priest, the bell's second priests, the regathering, the win
## checked before the sermon's end, and every read of the director only reads (its WitnessLog attached).

const ClarityKit := preload("res://tests/clarity_kit.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
const Tier2Kit := preload("res://tests/tier2_kit.gd")


static func run(t) -> void:
	_def(t)
	_setup(t)
	_layouts(t)
	_doom_priest(t)
	_doom_beside(t)
	_slept(t)
	_held_no_plate(t)
	_replaced_once(t)
	_toll(t)
	_regather(t)
	_win_first(t)
	_do_nothing(t)
	_words(t)
	_why_not(t)
	_why_not_band(t)
	_toll_banners(t)
	_why_not_freed(t)
	_read_only(t)
	Person.frame_no = -1


## A Three Omens world on layout `layout` (OmensDirector.LAYOUTS[layout], forced through NightVariety.fixed: S15).
static func _world(layout := 0) -> Dictionary:
	var v := NightVariety.fixed([layout])
	return ClarityKit.world(MissionBook.three_omens(), null, func(d: MissionDirector, _r: Rules) -> void: (d as OmensDirector).variety = v)


## Tier2Kit.run() with the people walking too (Crowd.step_people(), as the game's ticker does): the crowds, priests and townsfolk move. The
## frame count the people's LOD staggers by runs on as the engine's would (Person.frame_no; the test runner never advances frames, and a calm
## person off the stagger would bank every skipped second and leap across the map the moment a duty wakes him). run() sets it back.
static func _run(s: Dictionary, seconds: float) -> void:
	var crowd: Crowd = s.crowd
	Tier2Kit.run(s, seconds, func(dt: float) -> void:
		Person.frame_no = maxi(Person.frame_no, 0) + 1
		crowd.step_people(dt))


static func _d(s: Dictionary) -> OmensDirector:
	return s.d as OmensDirector


static func _alive(v: Variant) -> bool:
	return is_instance_valid(v) and (v as Person).is_alive()


## Crowd `i` believes `kind` straight through the ledger (a sign 4 of its members saw, no priest free).
static func _believe(d: OmensDirector, i: int, kind: StringName) -> void:
	var free: Array[bool] = [false, false, false]
	var seen: Array[Person] = []
	for v: Variant in d.crowds[i]:
		if _alive(v) and seen.size() < 4:
			seen.append(v as Person)
	d.ledger.offer({"kind": kind, "time": 0.0, "witnesses": seen}, free)


## A townsman of no crowd set down beside crowd `i`'s priest, where a Doom on him spares the priest (more than 0.85 off) and more than
## NEED_WITNESSES of the members it spares stand within a death's sight (Crowd.day_witness()) of one of its dead (WitnessLog's rule); no member
## stands near the Doom's edge, so who falls is sure. Null for no such place.
static func _doom_target(s: Dictionary, i: int) -> Person:
	var d := _d(s)
	var crowd: Crowd = s.crowd
	var priest := d.priests[i][0] as Person
	var best := Vector2.INF
	var best_n := OmensLedger.NEED_WITNESSES
	for a in 32:
		for r: float in [1.0, 1.3, 1.6, 1.9, 2.2]:
			var at := priest.ground_pos + Vector2.from_angle(TAU * a / 32.0) * r
			if not crowd._grid.walkable(at) or priest.ground_pos.distance_to(at) <= SilentDoom.RADIUS + 0.1:
				continue
			var bodies: Array[Vector2] = [at]
			var edge := false
			for v: Variant in d.crowds[i]:
				var dist := (v as Person).ground_pos.distance_to(at)
				edge = edge or absf(dist - SilentDoom.RADIUS) <= 0.08
				if dist < SilentDoom.RADIUS:
					bodies.append((v as Person).ground_pos)
			if edge:
				continue
			var n := 0
			for v: Variant in d.crowds[i]:
				var g := (v as Person).ground_pos
				if g.distance_to(at) < SilentDoom.RADIUS:
					continue
				for body in bodies:
					if g.distance_to(body) <= Crowd.day_witness() - 0.05:
						n += 1
						break
			if n > best_n:
				best_n = n
				best = at
	if best == Vector2.INF:
		return null
	for p in d._lay_near(best, 40, d._busy()):
		Kit.arrive(p, best)
		p.go_duty(best)
		Kit.arrive(p, best)
		return p
	return null


static func _def(t) -> void:
	var m := MissionBook.three_omens()
	t.check(m.id == MissionBook.THREE_OMENS and m.tier == 2 and m.slots == 4 and is_equal_approx(m.clock, 330.0)
		and m.lantern == LanternWatch.KIND_OMEN and m.director == OmensDirector, "the def: Tier 2, four slots (S19), 5:30, the omen Lantern")
	t.check(m.goal == "Show three crowds three different signs, before the priests' sermon ends" and m.goal_label == "Three crowds believe"
		and m.lose == "The sermon ends with a crowd unconvinced, or dawn comes", "the goal, label and lose are the plan's")
	var o := m.objectives()
	t.check(o.size() == 3 and o[0] is StarsObjective and o[1] is EventObjective and (o[1] as EventObjective).event_id == "sermon"
		and o[1].reason == "sermon" and o[2] is ClockObjective and o[2].reason == "dawn",
		"objectives in order: the crowds, the sermon, dawn (S3: the win is checked before the loss)")
	var unseen := false
	for b in m.bonuses():
		unseen = unseen or b is UnseenObjective
	t.check(not unseen, "no Unseen mark: Omens wants to be seen")
	var ids := PackedStringArray()
	for d in MissionBook.tier2_new_missions():
		ids.append(d.id)
	t.check(ids == PackedStringArray(MissionBook.TIER2_NEW) and ids == PackedStringArray(["three_omens", "feud", "mask", "usurper", "trial"]), "tier2_new_missions() is TIER2_NEW")
	t.check(MissionBook.get_mission("three_omens").id == "three_omens" and MissionBook.is_dev("three_omens"), "found by id, dev-only (B5)")
	var dev_ids := PackedStringArray()
	for d in MissionBook.dev_missions():
		dev_ids.append(d.id)
	t.check(not dev_ids.has("three_omens") and not TierBook.has("three_omens"), "not in dev_missions() nor on a tier tab")
	t.check(TierBook.type_of("three_omens") == "Omens", "its card's type")
	var board := MissionBoard.new()
	board.dev = true
	var dev := Array(board._missions_of(MissionBoard.DEV_TIER))
	t.check(dev.has("three_omens") and dev.find("three_omens") > dev.find(MissionBook.FIRST_TASTE),
		"the DEV tab lists it after the rites (B5)")
	board.tier = MissionBoard.DEV_TIER
	t.check(board.kind_lines("three_omens") == PackedStringArray(["OMENS"]), "its DEV card's type line (%s)" % [board.kind_lines("three_omens")])
	board.free()
	t.check(MissionNeeds.TABLE.has("three_omens") and Places.can_host("three_omens", City.by_id(&"aldermere")), "Aldermere hosts it")
	t.check(MissionSteps.steps("three_omens").size() >= 1 and MissionHints.line("three_omens") != "", "it has a step and a line (S10)")


static func _setup(t) -> void:
	var s := _world(0)
	var d := _d(s)
	t.check(d.crowds.size() == 3 and d.priests.size() == 3 and d.spots.size() == 3, "three crowds, three priests' lists, three spots")
	var ok := true
	for i in 3:
		ok = ok and (d.crowds[i] as Array).size() == OmensDirector.CROWD_SIZE and (d.priests[i] as Array).size() == 1
		ok = ok and OmensDirector.SPOTS.has(d.spots[i])
		var priest := d.priests[i][0] as Person
		ok = ok and priest.ground_pos.distance_to(d.spots[i]) <= 0.3 and CitizenProfile.is_clergy(priest.profile.role)
		for v: Variant in d.crowds[i]:
			ok = ok and _alive(v) and (v as Person).ground_pos.distance_to(d.spots[i]) <= OmensDirector.CIRCLE \
				and not (d.priests[i] as Array).has(v)
	t.check(ok, "each crowd: 12 at one of the five spots, a priest of Halcyon at its heart")
	var apart := true
	for i in 3:
		for j in range(i + 1, 3):
			apart = apart and d.spots[i].distance_to(d.spots[j]) >= OmensDirector.MIN_APART
	t.check(apart, "the crowds stand 2.4 u or more apart")
	# F7: the five spots lie by the places spec 5.1 names.
	var near := [Places.at(&"fountain"), City.current().taverns()[1].get_center(), d.lantern_door(), Places.at(&"main_gate"),
		City.current().wells()[2].get_center()]
	var by := true
	for k in 5:
		by = by and OmensDirector.SPOTS[k].distance_to(near[k]) <= 4.0
	t.check(by, "the five spots: the market fountain, the tavern yard, the Temple steps, the gate square, the mill green")
	t.check(d.ledger.believers() == 0 and d.stars_total() == 3 and d.stars_stopped() == 0, "nobody believes yet; three to win (S2)")
	t.check(is_equal_approx(d.sermon_left(), OmensDirector.SERMON_END), "the sermon counts down from 4:00")
	var tl: Array = d.timeline.upcoming(4)
	t.check(tl.size() >= 1 and String(tl[0].id) == "sermon", "the strip shows the sermon's end")
	ClarityKit.done(s)


## S15 + S16: every layout keeps its crowds apart, reachable from the Temple, and each priest with 4+ of his crowd within a death's sight
## of him and outside a Doom's reach.
static func _layouts(t) -> void:
	var bad := PackedStringArray()
	for i in OmensDirector.LAYOUTS.size():
		var s := _world(i)
		var d := _d(s)
		var grid: WalkGrid = (s.crowd as Crowd)._grid
		var door := d.lantern_door()
		if d.layout != i:
			bad.append("%d: drew %d" % [i, d.layout])
		for a in 3:
			if not grid.walkable(d.spots[a]) or grid.path(door, d.spots[a]).is_empty():
				bad.append("%d: spot %d unreachable" % [i, a])
			for b in range(a + 1, 3):
				if d.spots[a].distance_to(d.spots[b]) < OmensDirector.MIN_APART:
					bad.append("%d: spots %d and %d too close" % [i, a, b])
			var priest := d.priests[a][0] as Person
			var seen := 0
			for v: Variant in d.crowds[a]:
				var dist := (v as Person).ground_pos.distance_to(priest.ground_pos)
				if dist > SilentDoom.RADIUS and dist <= Crowd.day_witness():
					seen += 1
			if seen < OmensLedger.NEED_WITNESSES:
				bad.append("%d: crowd %d has %d in a death's sight of its priest" % [i, a, seen])
		ClarityKit.done(s)
	t.check(OmensDirector.LAYOUTS.size() >= 3 and bad.is_empty(), "every NightVariety choice keeps the crowds 2.4 u apart and reachable (%d layouts; %s)"
		% [OmensDirector.LAYOUTS.size(), "; ".join(bad)])


## Review Focus 1: the cast that kills the priest is also the sign.
static func _doom_priest(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var priest := d.priests[1][0] as Person
	Tier2Kit.cast(s, "doom", priest.ground_pos)
	_run(s, 2.0)
	t.check(not priest.is_alive() and d.ledger.kind_of(1) == &"death", "Doom on a crowd's priest: its crowd believes DEATH (%s)" % d.ledger.kind_of(1))
	t.check(d.ledger.kind_of(0) == &"" and d.ledger.kind_of(2) == &"", "and only that crowd")
	var labels := Kit.labels(d)
	t.check(labels.has("THEY BELIEVE: DEATH"), "its tag says THEY BELIEVE and the kind (%s)" % [labels])
	ClarityKit.done(s)


static func _doom_beside(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var m := _doom_target(s, 0)
	t.check(m != null, "a member stands where a Doom spares the priest and 4 others see it")
	if m == null:
		ClarityKit.done(s)
		return
	var priest := d.priests[0][0] as Person
	Tier2Kit.cast(s, "doom", m.ground_pos)
	_run(s, 1.0)
	var seen := 0
	for e in d.witness_log.events():
		if e.kind == &"death":
			for w: Variant in e.witnesses:
				seen += 1 if (d.crowds[0] as Array).has(w) else 0
	t.check(not m.is_alive() and priest.is_alive() and seen >= OmensLedger.NEED_WITNESSES, "the Doom killed beside the priest; %d of his crowd saw it" % seen)
	t.check(d.explain_left(0) > 0.0 and d.explaining(0), "the free priest explains it (%.2f s left)" % d.explain_left(0))
	var ring := false
	for g in d.tags():
		ring = ring or (g.who == priest and g.ring >= 0.0 and g.label.begins_with("PRIEST"))
	t.check(ring, "his tag shows the explanation's ring (F5)")
	_run(s, OmensDirector.EXPLAIN_SECONDS)
	t.check(d.ledger.kind_of(0) == &"" and d.explain_left(0) == 0.0 and not d.explaining(0), "Doom beside a free priest: explained after 5 s, no belief")
	t.check((s.banners as Array).has(OmensDirector.EXPLAINED_BANNER), "the explanation is bannered")
	ClarityKit.done(s)


## S12: the priest put to sleep in his 5 s lets the sign count; a real Slumber is itself a newer TRANCE sign and takes its place.
static func _slept(t) -> void:
	for real in [false, true]:
		var s := _world(0)
		var d := _d(s)
		var m := _doom_target(s, 0)
		var priest := d.priests[0][0] as Person
		Tier2Kit.cast(s, "doom", m.ground_pos)
		_run(s, 2.0)
		var pending := d.explain_left(0) > 0.0
		if real:
			Tier2Kit.cast(s, "slumber", priest.ground_pos)
		else:
			priest.sleep(10.0)
		_run(s, 1.0)
		if real:
			t.check(pending and d.ledger.kind_of(0) == &"trance", "a real Slumber on the explaining priest: TRANCE replaces the pending sign (%s)" % d.ledger.kind_of(0))
		else:
			t.check(pending and d.ledger.kind_of(0) == &"death" and d.explain_left(0) == 0.0,
				"the priest slept during his 5 s: the sign counts (%s)" % d.ledger.kind_of(0))
		ClarityKit.done(s)


## Task 4's minor: a held kind with a free priest is pending in the ledger, but shows no explaining plate (it cannot make the crowd believe).
static func _held_no_plate(t) -> void:
	var s := _world(0)
	var d := _d(s)
	_believe(d, 2, &"death")
	var m := _doom_target(s, 0)
	Tier2Kit.cast(s, "doom", m.ground_pos)
	_run(s, 1.0)
	var ring := false
	for g in d.tags():
		ring = ring or g.ring >= 0.0
	t.check(d.explain_left(0) > 0.0 and not d.explaining(0) and not ring, "a held kind: the priest's timer runs, but no plate and no ring")
	_run(s, OmensDirector.EXPLAIN_SECONDS)
	t.check(d.ledger.kind_of(0) == &"" and not (s.banners as Array).has(OmensDirector.EXPLAINED_BANNER), "and no explanation banner")
	ClarityKit.done(s)


## The priest of crowd `i` coming from the Temple (not yet at his post), or null.
static func _coming(d: OmensDirector, i: int) -> Person:
	for v: Variant in d.priests[i]:
		if _alive(v) and d.is_coming(v as Person):
			return v as Person
	return null


static func _replaced_once(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var crowd: Crowd = s.crowd
	var first := d.priests[0][0] as Person
	crowd._field.kill(first, &"doom")
	_run(s, 1.0)
	var rep := _coming(d, 0)
	t.check(rep != null and (d.priests[0] as Array).size() == 1 and not (d.priests[0] as Array).has(first), "a dead priest is replaced once")
	t.check(not d.strip_rows().is_empty(), "the strip counts down the new priest")
	if rep == null:
		ClarityKit.done(s)
		return
	var door := d.lantern_door()
	var came_out := Vector2.INF
	var arrived := -1.0
	for k in 900:
		_run(s, Tier2Kit.DT)
		if came_out == Vector2.INF and not rep.inside:
			came_out = rep.ground_pos
		if not d.is_coming(rep):
			arrived = (k + 1) * Tier2Kit.DT + 1.0
			break
	t.check(came_out != Vector2.INF and came_out.distance_to(door) <= 1.0, "he comes out of the Temple's door (%s)" % [came_out])
	t.check(arrived >= 25.0 and arrived <= 45.0 and rep.ground_pos.distance_to(d.spots[0]) <= OmensDirector.CIRCLE,
		"and walks to the crowd in about 30-40 s (%.1f s)" % arrived)
	crowd._field.kill(rep, &"doom")
	_run(s, 45.0)
	var living := 0
	for v: Variant in d.priests[0]:
		living += 1 if _alive(v) else 0
	t.check(living == 0 and _coming(d, 0) == null, "a second loss is not replaced")
	ClarityKit.done(s)


## Review Focus 4 and the bell ruling: every crowd not yet believing gets a second priest, a walking replacement arrives at once, nobody
## holds three, and the Lantern never turns.
static func _toll(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var crowd: Crowd = s.crowd
	var lw := LanternWatch.new().setup(s.rules, crowd, s.town, null, LanternWatch.KIND_OMEN)
	(s.rules as Rules).lantern = lw
	_believe(d, 2, &"madness")
	crowd._field.kill(d.priests[0][0] as Person, &"doom")
	var rep: Person = null
	for k in 900:
		_run(s, Tier2Kit.DT)
		rep = _coming(d, 0)
		if rep != null and not rep.inside and rep.ground_pos.distance_to(d.spots[0]) > 1.5:
			break
	t.check(rep != null and not rep.inside, "the replacement is walking when the bell tolls")
	var lone := d.priests[1][0] as Person
	lw.on_toll()
	t.check(rep != null and rep.ground_pos.distance_to(d.post_of(rep)) <= 0.1 and not d.is_coming(rep), "a walking replacement arrives at once")
	t.check((d.priests[0] as Array).size() == 2 and (d.priests[1] as Array).size() == 2 and (d.priests[1] as Array).has(lone),
		"every crowd not yet believing gets a second priest")
	t.check((d.priests[2] as Array).size() == 1, "a believing crowd gets none")
	t.check(lw.stage == LanternWatch.Stage.ASLEEP and is_equal_approx((s.rules as Rules).clock_rate, 1.0) and not lw.light.on,
		"the Lantern's stage is unchanged")
	lw.on_toll()
	_run(s, 20.0)
	var most := 0
	var settled := true
	for i in 3:
		most = maxi(most, (d.priests[i] as Array).size())
		for v: Variant in d.priests[i]:
			settled = settled and _alive(v) and not d.is_coming(v as Person)
	t.check(most <= OmensDirector.MAX_PRIESTS and settled, "no crowd holds three priests, and the second priests have come (%d)" % most)
	ClarityKit.done(s)


## Review Focus 2 / S8: a crowd under 4 regathers.
static func _regather(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var crowd: Crowd = s.crowd
	var killed := 0
	for v: Variant in (d.crowds[0] as Array).duplicate():
		if killed < 9:
			crowd._field.kill(v as Person, &"doom")
			killed += 1
	_run(s, 30.0)
	var near := 0
	for v: Variant in d.crowds[0]:
		if _alive(v) and (v as Person).ground_pos.distance_to(d.spots[0]) <= 2.0:
			near += 1
	t.check(near >= OmensDirector.CROWD_SIZE, "a crowd under 4 regathers to 12 at its spot within 30 s (%d)" % near)
	ClarityKit.done(s)


## Review Focus 5 (S3, F9): the third belief and the sermon's end in one step win; the same step with no belief loses to the sermon.
static func _win_first(t) -> void:
	for third in [true, false]:
		var s := _world(0)
		var d := _d(s)
		var r: Rules = s.rules
		_believe(d, 0, &"madness")
		_believe(d, 1, &"wonder")
		var priest := d.priests[2][0] as Person
		priest.sleep(30.0)
		d.timeline._elapsed = OmensDirector.SERMON_END - 0.01
		if third:
			var seen: Array[Person] = []
			for v: Variant in d.crowds[2]:
				seen.append(v as Person)
			d.witness_log.event_logged.emit({"kind": &"plague", "key": "blight", "at": d.spots[2], "time": 239.0, "witnesses": seen,
				"victims": [] as Array[Person], "factions": {}})
		(s.crowd as Crowd).advance(Tier2Kit.DT)
		r.advance(Tier2Kit.DT)
		if third:
			t.check(r.finished and r.won and r.over_reason == "omens" and d.timeline.has_come("sermon"),
				"third belief and the 240 s sermon end in one step: won (%s, %s)" % [r.won, r.over_reason])
		else:
			t.check(r.finished and not r.won and r.over_reason == "sermon", "the same step with two believing: lost to the sermon (%s)" % r.over_reason)
		ClarityKit.done(s)


static func _do_nothing(t) -> void:
	var s := _world(0)
	var r: Rules = s.rules
	_run(s, OmensDirector.SERMON_END - 1.0)
	t.check(not r.finished, "nothing ends before the sermon")
	_run(s, 2.0)
	t.check(r.finished and not r.won and r.over_reason == "sermon", "doing nothing: lost at 240 s with reason sermon (%s)" % r.over_reason)
	ClarityKit.done(s)


## The Global Constraint "Read-only" (Task 2's carried check): why_not() and every read of the director change nothing, with its WitnessLog
## attached and an explanation, a coming priest and a regathering under way.
## The Omens' steps and hint lines: a step for every phase the director can be in, each label inside the plate, every line naming no power
## (verbs only) and fitting the three-line plate (the three-playstyles rule is test_mission_text's); and the four why-not banners fit too.
static func _words(t) -> void:
	var d := OmensDirector.new()
	var steps := MissionSteps.steps("three_omens")
	var phases := d.hint_phases()
	var long := PackedStringArray()
	for st: Dictionary in steps:
		if String(st.t).length() > MissionSteps.MAX_LABEL:
			long.append(String(st.t))
	t.check(steps.size() == phases.size() and long.is_empty(), "a step for each of the %d phases, labels short (%s)" % [phases.size(), ", ".join(long)])
	var named := PackedStringArray()
	var wide := PackedStringArray()
	var texts: Array[String] = []
	for ph in phases:
		var line := MissionHints.line("three_omens", ph)
		texts.append(line)
		if line == "" or UiTheme.wrap(line, Hud.HINT_W, UiTheme.TEXT_S).size() > Hud.HINT_LINES:
			wide.append("'%s'" % ph)
		for p: Dictionary in PowerBook.POWERS:
			if line.to_lower().contains(String(p.name).to_lower()):
				named.append(String(p.name))
	for st: Dictionary in steps:
		for p: Dictionary in PowerBook.POWERS:
			if String(st.t).to_lower().contains(String(p.name).to_lower()):
				named.append(String(p.name))
	t.check(wide.is_empty(), "every phase has a hint line that fits the plate (%s)" % ", ".join(wide))
	t.check(named.is_empty() and MissionVerbs.named_in(texts[0]).size() >= 3, "the lines name verbs and no power (%s)" % ", ".join(named))
	var banners := [OmensDirector.HELD_BANNER, OmensDirector.EXPLAINED_BANNER, OmensDirector.WEATHER_BANNER, OmensDirector.FEW_BANNER]
	var fat := PackedStringArray()
	for b: String in banners:
		if UiTheme.wrap(b, Hud.HINT_W, UiTheme.TEXT_S).size() > Hud.HINT_LINES:
			fat.append(b)
	t.check(fat.is_empty() and OmensDirector.HELD_BANNER == "THEY HAVE SEEN THAT - SHOW THEM SOMETHING NEW"
		and OmensDirector.WEATHER_BANNER == "ONCE IS WEATHER - SHOW THEM ANOTHER SIGN", "the banners are the spec's and fit the 3-line plate (%s)" % ", ".join(fat))


## The why-not banners, each by a real cast heard through the HUD (cast_made, before any witness or ledger result: S9).
static func _why_not(t) -> void:
	var all := [OmensDirector.HELD_BANNER, OmensDirector.EXPLAINED_BANNER, OmensDirector.WEATHER_BANNER, OmensDirector.FEW_BANNER]
	# A free priest in reach: a sign that kills nothing of his and leaves him be is explained away.
	var s := _world(0)
	var d := _d(s)
	var hud := ClarityKit.attach_hud(s)
	Tier2Kit.cast(s, "madness", d.spots[0])
	t.check(hud.banners().has(OmensDirector.EXPLAINED_BANNER), "a free priest in reach: THE PRIEST EXPLAINS IT AWAY (%s)" % ", ".join(hud.banners()))
	ClarityKit.done(s)
	# A cast that kills the priest counts: nothing is said.
	s = _world(0)
	d = _d(s)
	hud = ClarityKit.attach_hud(s)
	Tier2Kit.cast(s, "doom", (d.priests[0][0] as Person).ground_pos)
	var said := false
	for b: String in all:
		said = said or hud.banners().has(b)
	t.check(not said, "a cast that kills his priest could count: no banner (%s)" % ", ".join(hud.banners()))
	ClarityKit.done(s)
	# A held kind: another crowd holds it (a free priest too).
	s = _world(0)
	d = _d(s)
	hud = ClarityKit.attach_hud(s)
	_believe(d, 2, &"death")
	Tier2Kit.cast(s, "doom", d.spots[0] + Vector2(0.0, -2.0))
	t.check(hud.banners().has(OmensDirector.HELD_BANNER), "a held kind: THEY HAVE SEEN THAT (%s)" % ", ".join(hud.banners()))
	ClarityKit.done(s)
	# No priest free: a natural sign with no opener opens (ONCE IS WEATHER); an unnatural one counts (nothing said).
	s = _world(0)
	d = _d(s)
	hud = ClarityKit.attach_hud(s)
	(s.crowd as Crowd)._field.kill(d.priests[0][0] as Person, &"doom")
	Tier2Kit.cast(s, "ember", d.spots[0])
	t.check(hud.banners().has(OmensDirector.WEATHER_BANNER), "a natural sign alone: ONCE IS WEATHER (%s)" % ", ".join(hud.banners()))
	var n_before := hud.banners().size()
	Tier2Kit.cast(s, "madness", d.spots[0])
	said = false
	for b: String in all:
		said = said or hud.banners().slice(n_before).has(b)
	t.check(not said, "an unnatural sign with no priest free could count: no banner (%s)" % ", ".join(hud.banners()))
	ClarityKit.done(s)
	# Too few: a crowd cut to three.
	s = _world(0)
	d = _d(s)
	hud = ClarityKit.attach_hud(s)
	var crowd: Crowd = s.crowd
	var k := 0
	for v: Variant in (d.crowds[0] as Array).duplicate():
		if _alive(v) and k < OmensDirector.CROWD_SIZE - 3:
			crowd._field.kill(v as Person, &"doom")
			k += 1
	Tier2Kit.cast(s, "madness", d.spots[0])
	t.check(hud.banners().has(OmensDirector.FEW_BANNER), "three left in sight: TOO FEW SAW IT (%s)" % ", ".join(hud.banners()))
	t.check(d.why_not("madness", Vector2(40.0, 40.0)) == "", "a cast far from every crowd says nothing")
	ClarityKit.done(s)


## I1: the banner counts a sign's witnesses the way WitnessLog does (Crowd.witnesses_of, the sight scaled by day, night or dusk): a sign cast
## about 4.5 u from a crowd's people, where the day's band (0.75) and the night's (0.45) cut a reach short, is judged as the ledger would.
static func _why_not_band(t) -> void:
	var mism := 0
	var seen_few := 0
	var seen_count := 0
	for scale: float in [NightRules.DAY_SIGHT, NightRules.NIGHT_SCALE]:
		for key: String in ["madness", "smite", "ember"]:
			var s := _world(0)
			var d := _d(s)
			var crowd: Crowd = s.crowd
			crowd.sight_scale = scale
			var sight := OmensDirector._sign_sight(key)
			for step in 12:
				var at: Vector2 = d.spots[0] + Vector2.from_angle(TAU * step / 12.0) * (4.0 + 0.1 * step)
				var seen := crowd.witnesses_of([at], sight, [], PowerBook.is_quiet(key))
				var n := 0
				for v: Variant in d.crowds[0]:
					n += 1 if seen.has(v) else 0
				if n == 0:
					continue
				var said := d.why_not(key, at)
				if n < OmensLedger.NEED_WITNESSES:
					seen_few += 1
					if said != OmensDirector.FEW_BANNER:
						mism += 1
				else:
					seen_count += 1
					if said == OmensDirector.FEW_BANNER:
						mism += 1
			ClarityKit.done(s)
	t.check(mism == 0, "the why-not banner counts witnesses as WitnessLog does, by day and at night (%d off)" % mism)
	t.check(seen_few > 0 and seen_count > 0, "the sweep crosses the edge of sight (%d few, %d counted)" % [seen_few, seen_count])


## I2: one bell toll queues at most one banner from the Omens director and the Lantern together.
static func _toll_banners(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var rules: Rules = s.rules
	var lw := LanternWatch.new().setup(rules, s.crowd, s.town, null, LanternWatch.KIND_OMEN)
	rules.lantern = lw
	var got: Array[String] = []
	rules.banner.connect(func(b: String) -> void: got.append(b))
	lw.on_toll()
	var priest_said := got.has(OmensDirector.PRIEST_BANNER)
	t.check(got.size() <= 1 and not priest_said, "a toll queues at most one banner, not one per priest (%s)" % ", ".join(got))
	ClarityKit.done(s)


## A dead member freed but still listed in crowds[i]: the banner's reads skip him without touching the freed object.
static func _why_not_freed(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var gone := 0
	for v: Variant in d.crowds[0]:
		if gone < 3 and is_instance_valid(v) and not d.priests[0].has(v):
			(v as Node).free()
			gone += 1
	var said := d.why_not("madness", d.spots[0])
	t.check(gone == 3 and d.crowds[0].size() == OmensDirector.CROWD_SIZE, "three members freed, still listed (%d)" % gone)
	t.check(said is String, "why_not near a crowd with freed members does not error (%s)" % said)
	ClarityKit.done(s)


static func _read_only(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var crowd: Crowd = s.crowd
	t.check(d.witness_log != null, "the director's WitnessLog is attached")
	var m := _doom_target(s, 0)
	Tier2Kit.cast(s, "doom", m.ground_pos)
	crowd._field.kill(d.priests[1][0] as Person, &"doom")
	_run(s, 1.0)
	ClarityKit.assert_read_only(t, s, "the Three Omens, WitnessLog attached")
	var before := ClarityKit.snapshot(s)
	var log_before := d.witness_log.events().size()
	for k in 3:
		d.tags()
		d.strip_rows()
		d.hint_phase()
		d.hint_phases()
		d.stars_stopped()
		d.stars_total()
		d.sermon_left()
		d.report()
		d.explain_left(0)
		d.explaining(0)
		d.route_points()
	t.check(ClarityKit.snapshot(s) == before and d.witness_log.events().size() == log_before, "the director's reads change nothing")
	ClarityKit.done(s)
