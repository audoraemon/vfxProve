extends RefCounted
## The Mask (Tier 2 plan 2, Task 3B; rulings R4, R5, R9, R12; pre-flight B1, S17-S20, F10): the def, the world (four groups of three at four of six
## places, two Eyes, one timid and one aloof innocent a group, a bystander each), the tests as moves, the warned escorted runs, the warden shield,
## the walk-out, the Temple door, and every read of the director only reads (its WitnessLog attached).

const ClarityKit := preload("res://tests/clarity_kit.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
const Tier2Kit := preload("res://tests/tier2_kit.gd")


static func run(t) -> void:
	_def(t)
	_setup(t)
	_fair(t)
	_tornado(t)
	_body(t)
	_doom_timid(t)
	_doom_passer(t)
	_slumber_shaken(t)
	_doom_escort(t)
	_freed_eye(t)
	_masked(t)
	_far_bystander(t)
	_wall(t)
	_inside_walls(t)
	_deathmark_shield(t)
	_area_death(t)
	_seen(t)
	_blast(t)
	_seal(t)
	_walk_out(t)
	_win_first(t)
	_words(t)
	_why_not(t)
	_partly_seen(t)
	_read_only(t)
	_temple_falls(t)
	Person.frame_no = -1


## A Mask world on LAYOUTS[layout], EYE_PLANS[eye_plan], ROLE_PLANS[role_plan] (forced through NightVariety.fixed: S15).
static func _world(layout := 0, eye_plan := 0, role_plan := 0) -> Dictionary:
	var v := NightVariety.fixed([layout, eye_plan, role_plan])
	return ClarityKit.world(MissionBook.mask(), null, func(d: MissionDirector, _r: Rules) -> void: (d as MaskDirector).variety = v)


static func _d(s: Dictionary) -> MaskDirector:
	return s.d as MaskDirector


static func _alive(v: Variant) -> bool:
	return is_instance_valid(v) and (v as Person).is_alive()


## The suspect of `role` in group `g`.
static func _of(d: MaskDirector, g: int, role: int) -> Person:
	for p: Person in d.groups[g]:
		if d.ledger._roles.get(p.get_instance_id(), -1) == role:
			return p
	return null


## The group of the first Eye / of the second.
static func _eye_group(d: MaskDirector, k: int) -> int:
	return d.group_of(d.eyes[k])


## A body of the group's bystander lies 1.0 to 1.3 from two members: kill him the way a Doom does, at his place.
static func _kill(s: Dictionary, p: Person, key := "doom") -> void:
	(s.crowd as Crowd)._field.kill(p, StringName(key), p.ground_pos)


## The ledger unmasks `eye` (both tests of his group seen by all three, R12) without a sign in the world: he can then be killed or held (R19).
static func _unmask(d: MaskDirector, eye: Person) -> void:
	var g := d.group_of(eye)
	var seen: Array[Person] = []
	for p: Person in d.groups[g]:
		seen.append(p)
	d.ledger.test(g, &"fear", &"sky", seen)
	d.ledger.test(g, &"wonder", &"death", seen)


static func _def(t) -> void:
	var m := MissionBook.mask()
	t.check(m.id == MissionBook.MASK and m.tier == 2 and m.slots == 4 and m.lantern == LanternWatch.KIND_WATCH and m.director == MaskDirector
		and MaskDirector.DAY_ONLY and MissionBook.day_only("mask"), "the def: Tier 2, four slots (S19), the watch Lantern, day only (R9)")
	t.check(m.win_title == "THE SEER" and m.lose_titles == {"report": "THE EYES REACH THE TEMPLE"}, "its titles")
	var o := m.objectives()
	t.check(o.size() == 3 and o[0] is StarsObjective and o[1] is EventObjective and (o[1] as EventObjective).event_id == "report"
		and o[1].reason == "report" and o[2] is ClockObjective and o[2].reason == "dawn",
		"objectives in order: the Eyes, the report, dawn (S3: a win is checked before a loss)")
	var unseen := false
	for b in m.bonuses():
		unseen = unseen or b is UnseenObjective
	t.check(not unseen, "no Unseen mark")
	t.check(MaskDirector.PLACES.size() == 6 and MaskDirector.LAYOUTS.size() >= 6 and MaskDirector.EYE_PLANS.size() == 6
		and MaskDirector.ROLE_PLANS.size() == 6, "six places and the vetted draws")


static func _setup(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	t.check(d.suspects.size() == 12 and d.groups.size() == 4 and d.eyes.size() == 2 and d.bystanders.size() == 4 and d.far_bystanders.size() == 4,
		"setup: 12 suspects, 4 groups, 2 Eyes, 4 bystanders and 4 far ones (R20) (%d, %d, %d, %d)" % [d.suspects.size(), d.groups.size(), d.eyes.size(),
		d.bystanders.size()])
	var shape := true
	var one_each := true
	for g in 4:
		shape = shape and (d.groups[g] as Array).size() == 3
		var timid := 0
		var aloof := 0
		var eye := 0
		for p: Person in d.groups[g]:
			match int(d.ledger._roles[p.get_instance_id()]):
				MaskLedger.Role.TIMID:
					timid += 1
				MaskLedger.Role.ALOOF:
					aloof += 1
				MaskLedger.Role.EYE:
					eye += 1
		one_each = one_each and timid == 1 and aloof == 1 and eye == (1 if MaskDirector.EYE_PLANS[0].has(g) else 0)
	t.check(shape and one_each, "each group: three suspects, one timid, one aloof, the third an Eye in the two groups of the plan (R5)")
	var places := PackedStringArray()
	for k: int in MaskDirector.LAYOUTS[0]:
		places.append(str(MaskDirector.PLACES[k]))
	var at := PackedStringArray()
	for v in d.places:
		at.append(str(v))
	t.check(at == places, "the four groups stand at the layout's four places")
	var apart := true
	for a in 4:
		for b in range(a + 1, 4):
			apart = apart and d.places[a].distance_to(d.places[b]) >= MaskDirector.APART
	t.check(apart, "groups 2.4 u or more apart")
	var held := true
	for v: Variant in d.suspects:
		var p := v as Person
		held = held and p.mind == Person.Mind.DUTY and p.ground_pos.distance_to(d.stand_of(p)) < 0.01 and p.fearless_left > 0.0
	t.check(held, "the suspects stand on duty at their stands, steady")
	t.check(d.stars_stopped() == 0 and d.stars_total() == 2 and not d.warned() and not d.departed() and d.witness_log != null, "nothing stopped, nobody warned")
	var labels := Kit.labels(d)
	t.check(labels.size() == 12 and labels.all(func(l: String) -> bool: return l == "?"), "twelve suspects, every one '?'")
	ClarityKit.done(s)


## Every LAYOUTS, EYE_PLANS and ROLE_PLANS choice is fair (the others at 0): walkable stands with a road to the door, a bystander 1.0-1.3 from
## two members and out of a Doom's reach of all, groups apart, every place a walk of about WALK_SECONDS, and a planned run of at least MIN_RUN.
static func _fair(t) -> void:
	var bad := PackedStringArray()
	var lists := [MaskDirector.LAYOUTS.size(), MaskDirector.EYE_PLANS.size(), MaskDirector.ROLE_PLANS.size()]
	for which in 3:
		for k in int(lists[which]):
			var picks := [0, 0, 0]
			picks[which] = k
			var s := _world(picks[0], picks[1], picks[2])
			var d := _d(s)
			var crowd: Crowd = s.crowd
			var door := d.lantern_door()
			var tag := "%d/%d" % [which, k]
			if d.suspects.size() != 12 or d.eyes.size() != 2 or d.bystanders.size() != 4:
				bad.append("%s counts" % tag)
			for g in 4:
				var stands := d.stands_of(g)
				var by := d.bystander_at(g)
				for j in 3:
					if not crowd._grid.walkable(stands[j]) or crowd._grid.path(stands[j], door).is_empty():
						bad.append("%s stand %d.%d" % [tag, g, j])
					var dist := by.distance_to(stands[j])
					if dist <= SilentDoom.RADIUS + 0.1 or dist > Crowd.day_witness() - 0.1:
						bad.append("%s bystander %d: %.2f from member %d" % [tag, g, dist, j])
					for j2 in range(j + 1, 3):
						if stands[j].distance_to(stands[j2]) < 0.75:  # apart (R19: a strike over two of them is shrugged off by both)
							bad.append("%s members %d.%d/%d too close" % [tag, g, j, j2])
				if not crowd._grid.walkable(by):
					bad.append("%s bystander %d off the ground" % [tag, g])
				# R20: the far bystander stands outside a lift's reach of every member and inside the day's quiet-sign sight of all three.
				var far: Vector2 = d.far_bystander_at(g)
				if not crowd._grid.walkable(far) or Walls.outside(far):
					bad.append("%s far bystander %d off the ground" % [tag, g])
				for j in 3:
					var fd: float = far.distance_to(stands[j])
					if fd <= SkyliftFx.RADIUS + 0.2 or fd > Suspicion.QUIET_SIGN_SIGHT * NightRules.DAY_SIGHT - 0.45:
						bad.append("%s far bystander %d: %.2f from member %d" % [tag, g, fd, j])
					# R22: a run from a stand, whichever way, ends inside the walls.
					for w in 8:
						var dir := Vector2.from_angle(TAU * float(w) / 8.0)
						if Walls.outside(d._kept_in(stands[j], stands[j] + dir * MaskDirector.HOME_AWAY)):
							bad.append("%s run %d.%d dir %d leaves the walls" % [tag, g, j, w])
				for g2 in 4:
					if g2 != g:
						for st in d.stands_of(g2):
							if st.distance_to(far) <= SkyliftFx.RADIUS + 0.15:
								bad.append("%s far bystander %d near group %d" % [tag, g, g2])
				var road := d.road_len(d.places[g], door)
				if road < 16.0 or road > 27.0:
					bad.append("%s place %d road %.0f" % [tag, g, road])
				for g2 in range(g + 1, 4):
					if d.places[g].distance_to(d.places[g2]) < MaskDirector.APART:
						bad.append("%s groups %d/%d near" % [tag, g, g2])
			var plan := d._plan_pair(d.eyes[0], d.eyes[1])
			var first: Dictionary = plan.a
			var second: Dictionary = plan.b
			var secs := 0.0
			for x: float in first.secs:
				secs += x
			var secs2 := 0.0
			for x: float in second.secs:
				secs2 += x
			if secs < MaskDirector.MIN_RUN or secs2 < MaskDirector.MIN_RUN:
				bad.append("%s run %.1f/%.1f s" % [tag, secs, secs2])
			var near_apart: bool = not MaskDirector._clear_of(MaskDirector._positions(d._polyline(d.eyes[0].ground_pos, (first.pts as Array)[0], d.lantern_door()), 1.0, d.lantern_door()),
				MaskDirector._positions(d._polyline(d.eyes[1].ground_pos, (second.pts as Array)[0], d.lantern_door()), 1.0, d.lantern_door()))
			if (first.pts as Array)[0].distance_to((second.pts as Array)[0]) < MaskDirector.APART or near_apart:
				bad.append("%s routes near" % tag)
			ClarityKit.done(s)
	t.check(bad.is_empty(), "every LAYOUTS, EYE_PLANS and ROLE_PLANS choice is fair (%s)" % ", ".join(bad))


## The people of group `g` that saw group `g`'s stand centre, and a loud sign cast at it. A fear test: the plain ones run home, the timid and the
## Eye run toward the Temple for 4 s, then stop.
static func _tornado(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	var g := _eye_group(d, 0)
	var crowd: Crowd = s.crowd
	var timid := _of(d, g, MaskLedger.Role.TIMID)
	var aloof := _of(d, g, MaskLedger.Role.ALOOF)
	var eye := d.eyes[0]
	var door := d.lantern_door()
	var before := {}
	for p: Person in d.groups[g]:
		before[p] = p.ground_pos
	Tier2Kit.cast(s, "smite", d.places[g] + Vector2(2.2, 0.0))
	Tier2Kit.walk(s, 3.0)
	t.check(d.reacted_with(timid) == &"temple" and d.reacted_with(eye) == &"temple" and d.reacted_with(aloof) == &"home",
		"a loud sign (a Smite) seen by a group: the timid and the Eye run for the Temple, the aloof one home (%s %s %s)" % [d.reacted_with(timid), d.reacted_with(eye), d.reacted_with(aloof)])
	t.check(eye.ground_pos.distance_to(door) < (before[eye] as Vector2).distance_to(door) - 1.0
		and aloof.ground_pos.distance_to(d.places[g] + Vector2(2.2, 0.0)) > (before[aloof] as Vector2).distance_to(d.places[g] + Vector2(2.2, 0.0)) + 1.0,
		"the Eye gained on the Temple, the aloof one gained on distance from the sign")
	Tier2Kit.walk(s, 3.0)
	var run_end := eye.ground_pos
	Tier2Kit.walk(s, 2.0)
	t.check(eye.ground_pos.distance_to(run_end) < 0.8, "after 4 s the Eye has stopped (moved %.2f)" % eye.ground_pos.distance_to(run_end))
	Tier2Kit.walk(s, 26.0)
	var home := true
	for p: Person in d.groups[g]:
		home = home and p.ground_pos.distance_to(d.stand_of(p)) < 1.0
	t.check(home, "and they all come back to their stands")
	t.check(not d.ledger.cleared(eye) and not d.ledger.cleared(timid) and d.ledger.cleared(aloof), "the fear test clears the aloof one only")
	ClarityKit.done(s)


## A body seen by a group (the bystander's, S20): all stare but the aloof one and the Eye.
static func _body(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	var g := _eye_group(d, 0)
	var eye := d.eyes[0]
	var aloof := _of(d, g, MaskLedger.Role.ALOOF)
	var timid := _of(d, g, MaskLedger.Role.TIMID)
	Tier2Kit.cast(s, "doom", (d.bystanders[g] as Person).ground_pos)
	Tier2Kit.walk(s, 3.0)
	t.check(not _alive(d.bystanders[g]) and d.reacted_with(timid) == &"stare" and d.reacted_with(aloof) == &"pass" and d.reacted_with(eye) == &"pass",
		"a body seen by a group: all stare but the aloof one and the Eye (%s %s %s)" % [d.reacted_with(timid), d.reacted_with(aloof), d.reacted_with(eye)])
	t.check(not d.warned(), "a stranger's body warns no one")
	t.check(d.ledger.cleared(timid) and not d.ledger.cleared(eye) and not d.ledger.cleared(aloof), "the wonder test clears the timid one only")
	ClarityKit.done(s)


## Both Eyes warned at once (R19: an innocent can no longer be harmed, so the warning is called as the director calls it): two escorted runs.
static func _doom_timid(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	var g := _eye_group(d, 0)
	var timid := _of(d, g, MaskLedger.Role.TIMID)
	Tier2Kit.cast(s, "doom", timid.ground_pos)
	Tier2Kit.walk(s, 1.5)
	t.check(_alive(timid) and not d.warned() and not (s.banners as Array).has(MaskDirector.INNOCENT_BANNER),
		"Doom a timid suspect: he shrugs it off and nobody is warned (R19)")
	d._warn_all(MaskDirector.INNOCENT_BANNER)
	Tier2Kit.walk(s, 0.5)
	var both := d.warned_eye(d.eyes[0]) and d.warned_eye(d.eyes[1])
	t.check(both and d.escort_of(d.eyes[0]).size() == 2 and d.escort_of(d.eyes[1]).size() == 2, "both Eyes run, two wardens each")
	var long := true
	for e in d.eyes:
		long = long and d.route_seconds(e) >= MaskDirector.MIN_RUN
	t.check(long and (d.route_of(d.eyes[0])[0] as Vector2).distance_to(d.route_of(d.eyes[1])[0]) >= MaskDirector.APART, "each run at least 35 s, the routes 2.4 apart")
	Tier2Kit.walk(s, 12.0)
	var closed := true
	var gaps := PackedStringArray()
	for e in d.eyes:
		for w in d.escort_of(e):
			closed = closed and w.ground_pos.distance_to(e.ground_pos) <= MaskDirector.SHIELD_R
			gaps.append("%.2f" % w.ground_pos.distance_to(e.ground_pos))
	t.check(closed and gaps.size() == 4, "the wardens close to the Eyes' heels (%s)" % ", ".join(gaps))
	var apart := true
	for k in 20:
		Tier2Kit.walk(s, 1.0)
		apart = apart and d.eyes[0].ground_pos.distance_to(d.eyes[1].ground_pos) >= MaskDirector.APART - 0.3
	t.check(apart, "the runners stay 2.4 apart")
	var edge := false
	for m in d.tags():
		edge = edge or (m.label == "EYE - RUNNING" and m.edge)
	t.check(edge, "a running Eye is edge-arrowed")
	ClarityKit.done(s)


static func _doom_passer(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	var by := d.bystanders[0] as Person
	Tier2Kit.cast(s, "doom", by.ground_pos)
	Tier2Kit.walk(s, 2.0)
	t.check(not _alive(by) and not d.warned() and not (s.banners as Array).has(MaskDirector.INNOCENT_BANNER), "Doom a passer-by: no one warned")
	ClarityKit.done(s)


## An escorted Eye: both Eyes are warned (as an innocent's harm warns them), and 26 s later the wardens are at their heels.
static func _escorted(s: Dictionary) -> void:
	var d := _d(s)
	d._warn_all(MaskDirector.INNOCENT_BANNER)
	Tier2Kit.walk(s, 26.0)


static func _slumber_shaken(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	_escorted(s)
	var eye := d.eyes[0]
	t.check(d.warned_eye(eye) and not d._guards(eye).is_empty(), "the Eye runs with a warden on guard")
	var at := eye.ground_pos
	eye.sleep(30.0)
	t.check(eye.is_asleep(), "the Slumber lays him")
	Tier2Kit.walk(s, 1.0)
	t.check(not eye.is_asleep(), "a Slumber on an escorted Eye alone: shaken off within 1 s")
	var walked := 0.0
	var last := eye.ground_pos
	for k in 6:
		Tier2Kit.walk(s, 0.5)
		walked += eye.ground_pos.distance_to(last)
		last = eye.ground_pos
	t.check(walked > 1.5, "and he runs on (%.2f walked in 3 s)" % walked)
	# A wide sleep -- his wardens down too -- holds him.
	for w in d.escort_of(eye):
		w.sleep(30.0)
	eye.sleep(30.0)
	Tier2Kit.walk(s, 2.0)
	t.check(eye.is_asleep(), "a wide sleep over all three holds him")
	ClarityKit.done(s)


## A Doom on the Eye and his escort (all within 0.8): stopped.
static func _doom_escort(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	_escorted(s)
	var eye := d.eyes[0]
	var near := true
	for w in d.escort_of(eye):
		near = near and w.ground_pos.distance_to(eye.ground_pos) <= 0.8
	t.check(near and d.escort_of(eye).size() == 2, "the escort stands within 0.8 of him")
	Tier2Kit.cast(s, "doom", eye.ground_pos)
	Tier2Kit.walk(s, 1.5)
	t.check(d.stopped(eye) and not _alive(eye) and d.stars_stopped() == 1, "a Doom on the Eye and his escort: stopped")
	ClarityKit.done(s)


## R4a: a mark on an escorted Eye alone fails; with his wardens gone it kills.
static func _deathmark_shield(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	_escorted(s)
	var eye := d.eyes[0]
	Tier2Kit.cast(s, "deathmark", eye.ground_pos)
	Tier2Kit.walk(s, DeathMarkFx.MARK_TIME + 2.0)
	t.check(_alive(eye) and not d.stopped(eye), "a Death Mark on an escorted Eye alone fails (the shield, R4a)")
	for w in d.escort_of(eye):
		Kit.arrive(w, eye.ground_pos + Vector2(3.0, 0.0))
		(s.crowd as Crowd)._field.kill(w, &"doom")
	Tier2Kit.walk(s, 1.0)
	Tier2Kit.cast(s, "deathmark", eye.ground_pos)
	Tier2Kit.walk(s, DeathMarkFx.MARK_TIME + 2.0)
	t.check(d.stopped(eye), "with his wardens down the mark kills him")
	ClarityKit.done(s)


## An Eye stopped in sight of the other's group warns the other; unseen, nobody.
static func _seen(t) -> void:
	for seen in [true, false]:
		var s := _world(0, 0, 0)
		var d := _d(s)
		var a := d.eyes[0]
		var b := d.eyes[1]
		_unmask(d, a)  # only an unmasked Eye can be killed (R19)
		if seen:
			# The first Eye stands where the other Eye's group looks on (an Eye is no innocent: the move is no harm).
			Kit.arrive(a, d.stands_of(d.group_of(b))[0] + Vector2(1.2, 0.0))
		Tier2Kit.cast(s, "doom", a.ground_pos)
		Tier2Kit.walk(s, 2.5)
		if seen:
			t.check(d.stopped(a) and d.warned_eye(b) and (s.banners as Array).has(MaskDirector.SEEN_BANNER)
				and not (s.banners as Array).has(MaskDirector.INNOCENT_BANNER), "an Eye stopped in sight of the other's group warns the other")
		else:
			t.check(d.stopped(a) and not d.warned() and not (s.banners as Array).has(MaskDirector.SEEN_BANNER), "unseen, nobody is warned")
		ClarityKit.done(s)


## A blast on a masked Eye that also tests his group: he shrugs it off (R19, an area death too), and the test goes on for the others.
static func _blast(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	var g := _eye_group(d, 0)
	var eye := d.eyes[0]
	var timid := _of(d, g, MaskLedger.Role.TIMID)
	Tier2Kit.cast(s, "smite", eye.ground_pos)
	Tier2Kit.walk(s, 3.0)
	t.check(_alive(eye) and not d.stopped(eye) and d.stars_stopped() == 0 and not d.warned(),
		"a blast on a masked Eye that tests his group: he shrugs it off and nobody is warned (R19)")
	t.check(d.ledger.candidates(g).size() <= 2 and d.reacted_with(timid) != &"", "and the others of his group reacted to it (%s)" % d.reacted_with(timid))
	ClarityKit.done(s)


## F10: an Eye arriving at a door sealed by No Leaving waits there until it lapses.
static func _seal(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	var door := d.lantern_door()
	var eye := d.eyes[0]
	Tier2Kit.cast(s, "noleave", door)
	Tier2Kit.run(s, 1.5)
	t.check((s.crowd as Crowd).law_at(door, LawZone.NO_LEAVING) != null, "the seal holds on the door")
	d._leave()
	Kit.arrive(eye, door + Vector2(0.4, 0.0))
	d._last_pos[eye.get_instance_id()] = eye.ground_pos  # he walked there (a jump would be a lift, which a masked suspect shrugs off: R19)
	Tier2Kit.walk(s, 3.0)
	t.check(not d._filed and not (s.rules as Rules).finished and not d.stopped(eye), "No Leaving on the Temple door: an Eye arriving waits there")
	Tier2Kit.walk(s, NoLeaveFx.HOLD_TIME + 1.0)
	t.check(d._filed and (s.rules as Rules).finished and not (s.rules as Rules).won and (s.rules as Rules).over_reason == "report",
		"until it lapses: then the report is filed and the night lost (%s)" % (s.rules as Rules).over_reason)
	ClarityKit.done(s)


## R4b: at 180 s every suspect walks for the Temple, the innocents too.
static func _walk_out(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	Tier2Kit.walk(s, MaskDirector.LEAVE_AT - 1.0)
	var home := true
	for v: Variant in d.suspects:
		home = home and (v as Person).ground_pos.distance_to(d.stand_of(v as Person)) < 1.0
	t.check(home and not d.departed(), "before 3:00 they all stand where they were")
	Tier2Kit.walk(s, 12.0)
	var moving := 0
	for v: Variant in d.suspects:
		if (v as Person).ground_pos.distance_to(d.stand_of(v as Person)) > 2.0 and (v as Person).mind == Person.Mind.DUTY:
			moving += 1
	t.check(d.departed() and moving >= 10, "at 3:00 every suspect, the innocents too, walks out (%d of 12 on the way)" % moving)
	var r: Rules = s.rules
	t.check(not r.finished, "nothing ends before the Eyes arrive")
	Tier2Kit.walk(s, 50.0)
	var inside := 0
	for v: Variant in d.suspects:
		if (v as Person).inside:
			inside += 1
	t.check(r.finished and not r.won and r.over_reason == "report", "doing nothing: lost when an Eye reaches the Temple, reason report (%s, %s)" % [r.over_reason, d.report_left()])
	t.check(inside >= 3, "the innocents went into the Temple (%d inside)" % inside)
	ClarityKit.done(s)


## A win and a loss in one step is a win (S3).
static func _win_first(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	var r: Rules = s.rules
	for e in d.eyes:
		_unmask(d, e)
		(s.crowd as Crowd)._field.kill(e, &"doom")
	d._file_report()
	(s.crowd as Crowd).advance(Tier2Kit.DT)
	r.advance(Tier2Kit.DT)
	t.check(r.finished and r.won and d.stars_stopped() == 2 and d.timeline.has_come("report"),
		"both stopped and an Eye's arrival in one step: won (%s, %s)" % [r.won, r.over_reason])
	ClarityKit.done(s)


## The steps and lines: a step for each phase, labels short, each line fits the plate, names verbs of three playstyles and no power (R5: none names an Eye).
static func _words(t) -> void:
	var d := MaskDirector.new()
	var steps := MissionSteps.steps("mask")
	var phases := d.hint_phases()
	var long := PackedStringArray()
	for st: Dictionary in steps:
		if String(st.t).length() > MissionSteps.MAX_LABEL:
			long.append(String(st.t))
	t.check(steps.size() == phases.size() and long.is_empty(), "a step for each of the %d phases, labels short (%s)" % [phases.size(), ", ".join(long)])
	var named := PackedStringArray()
	var wide := PackedStringArray()
	var thin := PackedStringArray()
	for ph in phases:
		var line := MissionHints.line("mask", ph)
		if line == "" or UiTheme.wrap(line, Hud.HINT_W, UiTheme.TEXT_S).size() > Hud.HINT_LINES:
			wide.append("'%s'" % ph)
		if MissionPlaystyles.in_text(line).size() < MissionPlaystyles.MIN_STYLES:
			thin.append("'%s'" % ph)
		for p: Dictionary in PowerBook.POWERS:
			if line.to_lower().contains(String(p.name).to_lower()):
				named.append(String(p.name))
	for st: Dictionary in steps:
		for p: Dictionary in PowerBook.POWERS:
			if String(st.t).to_lower().contains(String(p.name).to_lower()):
				named.append(String(p.name))
	t.check(wide.is_empty() and thin.is_empty() and named.is_empty(), "every phase's line fits the plate, names three playstyles and no power (%s %s %s)" % [wide, thin, named])
	t.check(MaskDirector.make_def().goal.length() > 0 and not MaskDirector.make_def().goal.to_lower().contains("watch"), "the goal is worded, and no Watch tell (R5)")
	var fat := PackedStringArray()
	for b: String in [MaskDirector.HELD_BANNER, MaskDirector.FEW_BANNER, MaskDirector.INNOCENT_BANNER, MaskDirector.SEEN_BANNER, MaskDirector.LEAVE_BANNER,
			MaskDirector.REPORT_BANNER, MaskDirector.SHIELD_BANNER, MaskDirector.MASK_BANNER]:
		if UiTheme.wrap(b, Hud.HINT_W, UiTheme.TEXT_S).size() > Hud.HINT_LINES:
			fat.append(b)
	t.check(fat.is_empty() and MaskDirector.HELD_BANNER == "THEY HAVE SEEN THAT - TRY ANOTHER SIGN" and MaskDirector.FEW_BANNER == "NOT ALL OF THEM SAW IT",
		"banners fit the plate (%s)" % ", ".join(fat))


## Each why-not by a real cast, judged at the cast (before the log hears of it): the group has seen the kind; too few saw it; a different sign
## could count; and the answer is the same whoever stands there (an Eye or not).
static func _why_not(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	var g := 0
	var at: Vector2 = d.places[g] + Vector2.from_angle(1.545) * 1.6  # between two members: no one is struck
	t.check(d.why_not("smite", at) == "", "a sign no group has seen: no banner")
	Tier2Kit.cast(s, "smite", at)
	Tier2Kit.walk(s, 2.0)
	t.check(d.why_not("smite", at) == MaskDirector.HELD_BANNER, "each why_not fires for its case: a kind the group has seen (%s)" % d.why_not("smite", at))
	t.check(d.why_not("scatter", at) == "", "a sign of another kind could count: no banner")
	t.check(d.why_not("doom", at) == "" and d.why_not("smite", Vector2(-40.0, -40.0)) == "", "a kill and a cast that reaches nobody say nothing")
	var arc := d.stands_of(1)
	var stand := arc[0]
	var out := (stand - (arc[1] + arc[2]) * 0.5).normalized()  # away from the other two of the arc
	var lone: Vector2 = stand + out * 3.2
	t.check(d.why_not("wisp", lone) == MaskDirector.FEW_BANNER, "one of a group in sight: NOT ALL OF THEM SAW IT (%s)" % d.why_not("wisp", lone))
	var first := d.why_not("smite", at) + "|" + d.why_not("wisp", lone)
	ClarityKit.done(s)
	# The same casts in a world whose roles sit in other slots (an Eye or a plain man stands where he stood): the same words.
	var s2 := _world(0, 0, 3)
	var d2 := _d(s2)
	Tier2Kit.cast(s2, "smite", at)
	Tier2Kit.walk(s2, 2.0)
	t.check(first == d2.why_not("smite", at) + "|" + d2.why_not("wisp", lone) and d2.eyes[0] != null, "why_not at the same spot is the same whoever stands there")
	ClarityKit.done(s2)


## R27 (final review I2): a fear test the Eye missed counts for nothing and uses nothing up; the same kind again, seen by all, unmasks him.
static func _partly_seen(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	var g := _eye_group(d, 0)
	var eye := d.eyes[0]
	var all: Array[Person] = []
	var missing: Array[Person] = []
	for p: Person in d.groups[g]:
		all.append(p)
		if p != eye:
			missing.append(p)
	t.check(d.ledger.test(g, &"fear", &"plague", missing).result == &"too_few" and not d.ledger.has_seen(g, &"plague"),
		"R27: a fear test the Eye missed does not count and uses no kind up")
	d.ledger.test(g, &"wonder", &"death", all)
	t.check(d.ledger.masked(eye), "...so the wonder test alone proves nobody")
	t.check(d.ledger.test(g, &"fear", &"plague", all).result == &"tested" and d.ledger.unmasked(eye),
		"...and the same fear kind again, seen by all, counts: the Eye is unmasked")
	ClarityKit.done(s)


static func _read_only(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	var g := _eye_group(d, 0)
	var eye := d.eyes[0]
	var plain := _of(d, g, MaskLedger.Role.TIMID)
	# Before anything: an Eye and a plain suspect read alike.
	var tags_eye: Array = []
	var tags_plain: Array = []
	for m in d.tags():
		if m.who == eye:
			tags_eye = [m.label, m.color, m.edge]
		if m.who == plain:
			tags_plain = [m.label, m.color, m.edge]
	t.check(tags_eye == tags_plain and not tags_eye.is_empty(), "tags give the same answer for an Eye and a plain suspect before unmasking (Review Focus 2)")
	var asked_eye := d.why_not("smite", eye.ground_pos)
	var asked_plain := d.why_not("smite", plain.ground_pos)
	t.check(asked_eye == asked_plain, "why_not aimed at an Eye equals why_not aimed at a plain suspect")
	Tier2Kit.cast(s, "smite", d.places[g] + Vector2(2.2, 0.0))
	Tier2Kit.walk(s, 2.0)
	ClarityKit.assert_read_only(t, s, "the Mask, WitnessLog attached")
	var before := ClarityKit.snapshot(s)
	var log_before := d.witness_log.events().size()
	for k in 3:
		d.tags()
		d.strip_rows()
		d.threats()
		d.hint_phase()
		d.hint_phases()
		d.stars_stopped()
		d.stars_total()
		d.report()
		d.report_left()
		d.warned()
		d.route_points()
		d.escort_of(eye)
		d.stopped(eye)
	t.check(ClarityKit.snapshot(s) == before and d.witness_log.events().size() == log_before, "the director's reads change nothing")
	ClarityKit.done(s)


## Fix round 1 (I1): a death no cast claims (fire, plague, a hound) that takes the Eye's warden too is no single-target kill: it is not spared.
static func _area_death(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	_escorted(s)
	var eye := d.eyes[0]
	var crowd: Crowd = s.crowd
	t.check(not d._guards(eye).is_empty(), "the escort stands guard")
	var wards := d.escort_of(eye)
	crowd._field.kill(eye, &"fire", eye.ground_pos)  # the Eye first, his wardens alive: the area death reaches them in the same breath
	for w in wards:
		crowd._field.kill(w, &"fire", w.ground_pos)
	t.check(d.stopped(eye) and not _alive(eye), "an escorted Eye dies of a fire that also reaches his wardens")
	# Fix round 2: a same-kind cast far away (an Ember across the town) spares nobody who dies of fire here.
	var s3 := _world(0, 0, 0)
	var d3 := _d(s3)
	_escorted(s3)
	var eye3 := d3.eyes[0]
	Tier2Kit.cast(s3, "ember", eye3.ground_pos + Vector2(12.0, 0.0))
	(s3.crowd as Crowd)._field.kill(eye3, &"fire", eye3.ground_pos)
	t.check(d3.stopped(eye3) and not _alive(eye3), "an Ember cast far away does not spare an Eye who dies of fire beside his wardens")
	ClarityKit.done(s3)
	# Fix round 3: an older cast that reaches the Eye (beyond credit_near's own 1.2) still counts when a newer same-kind cast was laid far away:
	# a Hellspark (reach 1.5) 1.4 from him on the side away from his warden misses that warden, so the shield holds.
	var s4 := _world(0, 0, 0)
	var d4 := _d(s4)
	_escorted(s4)
	var eye4 := d4.eyes[0]
	var guard := d4._guards(eye4)[0]
	var away := (eye4.ground_pos - guard.ground_pos).normalized()
	var r4: Rules = s4.rules
	r4._casts.append({"key": "hellspark", "at": eye4.ground_pos + away * 1.4, "fx": null, "buildings": 0, "kills": 0, "chained": false, "until": 1.0e9})
	r4._casts.append({"key": "hellspark", "at": eye4.ground_pos + Vector2(12.0, 0.0), "fx": null, "buildings": 0, "kills": 0, "chained": false, "until": 1.0e9})
	(s4.crowd as Crowd)._field.kill(eye4, &"fire", eye4.ground_pos)
	t.check(_alive(eye4) and not d4.stopped(eye4), "an older cast that reaches the Eye still shields him when a newer same-kind cast was laid far away")
	ClarityKit.done(s4)
	# Fix round 4: a cast is judged by the reach it kills with, not its level-1 area. A Gathered Storm Smite (grow 2.5: kill reach 0.6 x 2.5 =
	# 1.5, area r 0.6) laid 1.4 from the Eye on the side away from his warden kills him and misses that warden, so the shield holds.
	var s5 := _world(0, 0, 0)
	var d5 := _d(s5)
	_escorted(s5)
	var eye5 := d5.eyes[0]
	var guard5 := d5._guards(eye5)[0]
	var away5 := (eye5.ground_pos - guard5.ground_pos).normalized()
	var bolt := SmiteFx.new()
	bolt.grow = 2.5
	(s5.rules as Rules)._casts.append({"key": "smite", "at": eye5.ground_pos + away5 * 1.4, "fx": bolt, "buildings": 0, "kills": 0,
		"chained": false, "until": 1.0e9})
	(s5.crowd as Crowd)._field.kill(eye5, &"lightning", eye5.ground_pos)
	t.check(_alive(eye5) and not d5.stopped(eye5), "a grown Smite whose kill reach (not its area) holds the Eye is judged, and his warden shields him")
	ClarityKit.done(s5)
	bolt.free()
	# Fix round 4: a mark kills its man where he stands, however far he walked from where it was laid: judged by whom it marked.
	var s6 := _world(0, 0, 0)
	var d6 := _d(s6)
	_escorted(s6)
	var eye6 := d6.eyes[0]
	Tier2Kit.cast(s6, "deathmark", eye6.ground_pos)
	(s6.rules as Rules)._casts.back()["at"] = eye6.ground_pos + Vector2(5.0, 0.0)  # as though he had walked 5 from the spot since
	Tier2Kit.walk(s6, DeathMarkFx.MARK_TIME + 2.0)
	t.check(_alive(eye6) and not d6.stopped(eye6), "a Death Mark laid where the Eye stood still fails near a warden after he walked away from it")
	ClarityKit.done(s6)
	var s2 := _world(0, 0, 0)
	var d2 := _d(s2)
	_escorted(s2)
	var eye2 := d2.eyes[0]
	Tier2Kit.cast(s2, "deathmark", eye2.ground_pos)
	Tier2Kit.walk(s2, DeathMarkFx.MARK_TIME + 2.0)
	t.check(_alive(eye2) and not d2.stopped(eye2), "a single-target kill near a warden still fails")
	ClarityKit.done(s)
	ClarityKit.done(s2)


## A killed Eye whose body is freed is still an Eye: it is no harm to an innocent and warns nobody (found by the Mask gate's first Veil run).
static func _freed_eye(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	var eye := d.eyes[0]
	_unmask(d, eye)
	Tier2Kit.cast(s, "doom", eye.ground_pos)
	Tier2Kit.walk(s, 1.0)
	t.check(not _alive(eye) and d.stopped(eye), "a Doom took the unmasked Eye (precondition)")
	eye.free()
	Tier2Kit.walk(s, 1.0)
	t.check(not d.warned() and d.stars_stopped() == 1, "a killed Eye whose body is freed warns nobody")
	ClarityKit.done(s)


## R19: a suspect not yet unmasked shrugs off what the god does to him, Eye or innocent alike (so it tells nothing). The decision on area deaths: a
## masked suspect shrugs off every death -- a wide one, and one no cast claims (fire, plague, a hound) too -- else a wide strike over a group stops
## its Eye by a guess. A hold is shaken off, a lift sets him back, a burning is put out. Only an unmasked Eye can be killed or held.
static func _masked(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	var crowd: Crowd = s.crowd
	var g := _eye_group(d, 0)
	var eye := d.eyes[0]
	var timid := _of(d, g, MaskLedger.Role.TIMID)
	Tier2Kit.cast(s, "doom", timid.ground_pos)
	Tier2Kit.walk(s, 1.5)
	Tier2Kit.cast(s, "doom", eye.ground_pos)
	Tier2Kit.walk(s, 1.5)
	t.check(_alive(timid) and _alive(eye) and not d.stopped(eye) and not d.warned() and not (s.banners as Array).has(MaskDirector.INNOCENT_BANNER),
		"a single-target kill fails on a masked suspect, an Eye or an innocent alike, and warns nobody (R19)")
	crowd._field.kill(eye, &"fire", eye.ground_pos)
	crowd._field.kill(timid, &"plague", timid.ground_pos)
	t.check(_alive(eye) and _alive(timid), "a death no cast claims (fire, plague) is shrugged off by a masked suspect too")
	eye.sleep(30.0)
	Tier2Kit.walk(s, 1.0)
	t.check(not eye.is_asleep(), "a hold on a masked suspect is shaken off within a look")
	Tier2Kit.cast(s, "ember", timid.ground_pos)
	Tier2Kit.walk(s, 1.0)
	t.check(not timid.burning() and not d.warned(), "a masked suspect set alight is put out, and nobody is warned")
	var stand := d.stand_of(eye)
	Tier2Kit.cast(s, "skylift", eye.ground_pos, {"to": ClarityKit.outside_point(eye.ground_pos)})
	Tier2Kit.walk(s, SkyliftFx.T_TAKE + 1.5)
	t.check(not Walls.outside(eye.ground_pos) and eye.ground_pos.distance_to(stand) < 3.0 and not d.stopped(eye) and not d.warned(),
		"a lift of a masked suspect sets him back where he stood (%.2f from his stand)" % eye.ground_pos.distance_to(stand))
	t.check(d.keeps_alive(eye) and d.keeps_alive(timid) and not d.keeps_alive(d.bystanders[(g + 1) % 4]), "the masked are kept alive; a bystander is not")
	_unmask(d, eye)
	t.check(not d.keeps_alive(eye), "an unmasked Eye is not kept alive")
	Tier2Kit.cast(s, "doom", eye.ground_pos)
	Tier2Kit.walk(s, 1.5)
	t.check(not _alive(eye) and d.stopped(eye), "only an unmasked Eye can be killed: a Doom takes him")
	ClarityKit.done(s)


## R20: each group has a second bystander out of a lift's reach of its members and inside their sight; a Skylift on him is a wonder test.
static func _far_bystander(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	var g := _eye_group(d, 0)
	var eye := d.eyes[0]
	var timid := _of(d, g, MaskLedger.Role.TIMID)
	var aloof := _of(d, g, MaskLedger.Role.ALOOF)
	var far := d.far_bystanders[g] as Person
	var stands := {}
	for p: Person in d.groups[g]:
		stands[p] = p.ground_pos
	t.check(d.test_of({"kind": &"vanishing", "key": "skylift", "victims": []}) == &"wonder", "a lift is a wonder test (R20)")
	Tier2Kit.cast(s, "skylift", far.ground_pos, {"to": ClarityKit.outside_point(far.ground_pos)})
	Tier2Kit.walk(s, 3.0)
	var lifted := false
	for p: Person in d.groups[g]:
		lifted = lifted or p.ground_pos.distance_to(stands[p]) > MaskDirector.JUMP
	t.check(not lifted and d.reacted_with(timid) == &"stare" and d.reacted_with(aloof) == &"pass" and d.reacted_with(eye) == &"pass",
		"a Skylift on the far bystander takes no member and tests his group: all stare but the aloof one and the Eye (%s %s %s)"
		% [d.reacted_with(timid), d.reacted_with(aloof), d.reacted_with(eye)])
	t.check(d.ledger.cleared(timid) and not d.ledger.cleared(eye) and not d.warned(), "the wonder clears the timid one, and warns nobody")
	ClarityKit.done(s)


## R21: being walled in by No Leaving is a fear test (WALL); Breath on the bystander gives the wonder body (DEATH), its air no test of its own.
## Decree tests a group in two casts.
static func _wall(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	var g := _eye_group(d, 0)
	var eye := d.eyes[0]
	var timid := _of(d, g, MaskLedger.Role.TIMID)
	var aloof := _of(d, g, MaskLedger.Role.ALOOF)
	t.check(d.test_of({"kind": &"wall", "key": "noleave", "victims": []}) == &"fear" and d.test_of({"kind": &"death", "key": "breath", "victims": []}) == &"",
		"No Leaving is a fear test; Breath's air alone is none (R21)")
	Tier2Kit.cast(s, "breath", (d.bystanders[g] as Person).ground_pos)
	Tier2Kit.walk(s, 6.0)
	t.check(not _alive(d.bystanders[g]) and _alive(timid) and _alive(eye) and d.ledger.cleared(timid) and not d.ledger.cleared(eye),
		"Breath on the bystander: his body is the wonder; the group shrugs the air off (%s %s %s)" % [d.reacted_with(timid), d.reacted_with(aloof), d.reacted_with(eye)])
	Tier2Kit.walk(s, 12.0)
	Tier2Kit.cast(s, "noleave", d.places[g])
	Tier2Kit.walk(s, 3.0)
	t.check(d.reacted_with(timid) == &"temple" and d.reacted_with(eye) == &"temple" and d.reacted_with(aloof) == &"home",
		"walled in by No Leaving: the timid and the Eye run for the Temple, the aloof one home (%s %s %s)" % [d.reacted_with(timid), d.reacted_with(eye), d.reacted_with(aloof)])
	t.check(d.ledger.unmasked(eye) and not d.warned(), "two casts unmask the Eye")
	ClarityKit.done(s)


## R22: fleeing past the walls is no harm, and a run from any stand ends inside the walls (layout 0: group 1 stands at the east-edge place).
static func _inside_walls(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	var g := 1
	var sign_at: Vector2 = d.places[g] + Vector2(-2.4, 0.0)
	Tier2Kit.cast(s, "smite", sign_at)
	var out := false
	for k in 16:
		Tier2Kit.walk(s, 0.5)
		for p: Person in d.groups[g]:
			out = out or Walls.outside(p.ground_pos)
	t.check(not out and not d.warned(), "a fear sign west of the east-edge group: every run stays inside the walls")
	var aloof := _of(d, g, MaskLedger.Role.ALOOF)
	var past := ClarityKit.outside_point(aloof.ground_pos)
	Kit.arrive(aloof, past)
	d._last_pos[aloof.get_instance_id()] = past
	t.check(not d._harmed(aloof), "a suspect past the walls is not harmed (R22)")
	ClarityKit.done(s)


## The collapse rule (t2review A, spec §1.4): innocents gone into the Temple at the walk-out die with it.
static func _temple_falls(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	Tier2Kit.run(s, 0.5)
	var temple := d._building_at(Places.at(&"temple"))
	var door := d.lantern_door()
	d._leave()
	var inn: Array[Person] = []
	for v: Variant in d.suspects:
		var p := v as Person
		if not d.eyes.has(p) and inn.size() < 2:
			Kit.arrive(p, door)
			d._walk_out(p, door)
			inn.append(p)
	t.check(temple != null and temple.role == &"temple" and inn.size() == 2 and inn.all(func(p: Person) -> bool: return p.inside and d.held_in(p) == temple),
		"innocents at the door go into the Temple, held in it")
	temple.destroy(temple.center(), &"smite")
	Tier2Kit.run(s, 0.5)
	t.check(inn.all(func(p: Person) -> bool: return not _alive(p) and d.collapsed_in(p) == temple), "a Temple fall kills the innocents inside")
	ClarityKit.done(s)
