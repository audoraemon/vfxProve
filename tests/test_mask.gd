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
	_loop_timing(t)
	_regroup(t)
	_loop_plans(t)
	_eyes_apart(t)
	_walk_alike(t)
	_slot_order(t)
	_tornado(t)
	_body(t)
	_doom_timid(t)
	_doom_passer(t)
	_slumber_shaken(t)
	_doom_escort(t)
	_freed_eye(t)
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
static func _world(layout := 0, eye_plan := 0, role_plan := 0, loop_plan := 0) -> Dictionary:
	var v := NightVariety.fixed([layout, eye_plan, role_plan, loop_plan])
	return ClarityKit.world(MissionBook.mask(), null, func(d: MissionDirector, _r: Rules) -> void: (d as MaskDirector).variety = v)


static func _d(s: Dictionary) -> MaskDirector:
	return s.d as MaskDirector


## Group `g`'s stop now, its keeper, its far onlooker and its facing (R-T7: a group walks between two stops).
static func _here(d: MaskDirector, g: int) -> Vector2:
	return d.stop_point(g)


static func _keeper(d: MaskDirector, g: int) -> Person:
	return d.keeper_of(g, d.stop_of(g))


static func _onlooker(d: MaskDirector, g: int) -> Person:
	return d.onlooker_of(g, d.stop_of(g))


static func _face(d: MaskDirector, g: int) -> float:
	return float((d.loop_faces[g] as Array)[d.stop_of(g)])


## Walks the world until group `g` stands chatting at a stop with at least `left` seconds of it to come (at most `most` seconds).
static func _until_chat(s: Dictionary, g: int, left := 10.0, most := 60.0) -> void:
	var d := _d(s)
	var waited := 0.0
	while not (d.chatting(g) and d.chat_left(g) >= left and _settled(d, g)) and waited < most:
		Tier2Kit.walk(s, 0.5)
		waited += 0.5


## Every living member of group `g` stands at his slot.
static func _settled(d: MaskDirector, g: int) -> bool:
	for p: Person in d.groups[g]:
		if _alive(p) and p.ground_pos.distance_to(d.stand_of(p)) > MaskDirector.AT_SLOT:
			return false
	return true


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
	t.check(MaskDirector.PLACES.size() == 5 and MaskDirector.LAYOUTS.size() == 5 and MaskDirector.EYE_PLANS.size() == 6
		and MaskDirector.ROLE_PLANS.size() == 6 and MaskDirector.LOOP_STOPS.size() == 5 and MaskDirector.LOOP_FACES.size() == 5
		and MaskDirector.LOOP_PLANS.size() == 2, "five places of two stops each (R-T7) and the vetted draws")


static func _setup(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	t.check(d.suspects.size() == 12 and d.groups.size() == 4 and d.eyes.size() == 2 and d.all_keepers().size() == 8 and d.all_onlookers().size() == 8,
		"setup: 12 suspects, 4 groups, 2 Eyes, a keeper and a far onlooker (R20) at each of the 8 stops (%d, %d, %d, %d)" % [d.suspects.size(),
		d.groups.size(), d.eyes.size(), d.all_keepers().size()])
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
	t.check(at == places, "the four groups walk at the layout's four places")
	var stalls := 0
	for g in 4:
		for k in 2:
			var st := d.stall_of(g, k)
			if st != null and st.kind == Structure.Kind.MARKET_STALL and st.role == MaskDirector.STALL_ROLE and st.footprint.size.is_equal_approx(MaskDirector.STALL_SIZE) \
					and st.center().distance_to(d.stops_of(g)[k] - Vector2.from_angle(float((d.loop_faces[g] as Array)[k])) * MaskDirector.STALL_BACK) < 0.01:
				stalls += 1
	t.check(stalls == 8, "a stall at each stop, 0.9 x 0.7, 1.1 behind its centre, role mask_stall (%d)" % stalls)
	var held := true
	for v: Variant in d.suspects:
		var p := v as Person
		held = held and p.mind == Person.Mind.DUTY and p.ground_pos.distance_to(d.stand_of(p)) < 0.01 and p.fearless_left > 0.0
	t.check(held, "the suspects stand on duty at their slots, steady")
	t.check(d.stars_stopped() == 0 and d.stars_total() == 2 and not d.warned() and not d.departed() and d.witness_log != null, "nothing stopped, nobody warned")
	var labels := Kit.labels(d)
	t.check(labels.count("?") == 12 and labels.has("WALK-OUT IN 3:00") and labels.size() == 13, "twelve suspects, every one '?', and the walk-out's countdown on the Temple (%s)" % [labels])
	ClarityKit.done(s)


## Every stop vetted (R-T7; layouts 0 and 1 between them draw all five places): walkable with WALL_ROOM, a road to the Temple door of 16-26 u,
## three slots on walkable ground with a road to the door, the keeper 0.95 from each (out of a Doom's reach, in a death's sight: S20), the far
## onlooker out of a lift's reach and in day sight of all three (R20), far from every other group's slots, runs kept inside the walls (R22).
static func _fair(t) -> void:
	var bad := PackedStringArray()
	for layout in 2:
		var s := _world(layout)
		var d := _d(s)
		var crowd: Crowd = s.crowd
		var door := d.lantern_door()
		for g in 4:
			for k in 2:
				var tag := "L%d g%d stop %d" % [layout, g, k]
				var c: Vector2 = d.stops_of(g)[k]
				if not crowd._grid.walkable(c):
					bad.append("%s off the ground" % tag)
				for w in 8:
					if Walls.outside(c + Vector2.from_angle(TAU * float(w) / 8.0) * MaskDirector.WALL_ROOM):
						bad.append("%s wall room" % tag)
						break
				var road := d.road_len(c, door)
				if road < 16.0 or road > 26.0:
					bad.append("%s road %.1f" % [tag, road])
				var slots := d.stands_of(g, k)
				var keeper := d.keeper_at(g, k)
				var far := d.onlooker_at(g, k)
				if not crowd._grid.walkable(far) or Walls.outside(far):
					bad.append("%s onlooker off the ground" % tag)
				for j in 3:
					if not crowd._grid.walkable(slots[j]) or crowd._grid.path(slots[j], door).is_empty():
						bad.append("%s slot %d" % [tag, j])
					var kd := keeper.distance_to(slots[j])
					if kd <= SilentDoom.RADIUS + 0.1 or kd > Crowd.day_witness() - 0.1:
						bad.append("%s keeper %.2f from slot %d" % [tag, kd, j])
					var fd := far.distance_to(slots[j])
					if fd <= SkyliftFx.RADIUS + 0.2 or fd > Suspicion.QUIET_SIGN_SIGHT * NightRules.DAY_SIGHT - 0.45:
						bad.append("%s onlooker %.2f from slot %d" % [tag, fd, j])
					for w in 8:
						var dir := Vector2.from_angle(TAU * float(w) / 8.0)
						if Walls.outside(d._kept_in(slots[j], slots[j] + dir * MaskDirector.HOME_AWAY)):
							bad.append("%s run %d dir %d leaves the walls" % [tag, j, w])
				for g2 in 4:
					if g2 == g:
						continue
					for k2 in 2:
						for st in d.stands_of(g2, k2):
							if st.distance_to(far) <= SkyliftFx.RADIUS + 0.15:
								bad.append("%s onlooker near group %d" % [tag, g2])
		var plan := d._plan_pair(d.eyes[0], d.eyes[1])
		var secs := 0.0
		for x: float in plan.a.secs:
			secs += x
		var secs2 := 0.0
		for x: float in plan.b.secs:
			secs2 += x
		if secs < MaskDirector.MIN_RUN or secs2 < MaskDirector.MIN_RUN:
			bad.append("L%d run %.1f/%.1f s" % [layout, secs, secs2])
		ClarityKit.done(s)
	t.check(bad.is_empty(), "every stop vetted: walkable, wall room, 16-26 u road to the Temple; at every stop: keeper 0.95 from each member, far onlooker out of a lift's reach and in day sight of all three (%s)" % ", ".join(bad))
	var legs := true
	var sep := INF
	for k in MaskDirector.LOOP_STOPS.size():
		var two: Array = MaskDirector.LOOP_STOPS[k]
		var leg := (two[0] as Vector2).distance_to(two[1])
		legs = legs and two.size() == 2 and leg >= 3.0 and leg <= 4.5 and (two[0] as Vector2).is_equal_approx(MaskDirector.PLACES[k])
		for k2 in range(k + 1, MaskDirector.LOOP_STOPS.size()):
			for a: Vector2 in two:
				for b: Vector2 in MaskDirector.LOOP_STOPS[k2]:
					sep = minf(sep, a.distance_to(b))
	t.check(legs, "legs 3.0-4.5 (two stops a place, the first its PLACE)")
	t.check(sep >= 6.0, "stops of different places >= 6.0 apart (%.2f)" % sep)
	# Every EYE_PLANS and ROLE_PLANS choice: a planned run of at least MIN_RUN, the two routes apart.
	var runs := PackedStringArray()
	for which in 2:
		for k in 6:
			var picks := [0, 0, 0]
			picks[which + 1] = k
			var s := _world(picks[0], picks[1], picks[2])
			var d := _d(s)
			var plan := d._plan_pair(d.eyes[0], d.eyes[1])
			var secs := 0.0
			for x: float in plan.a.secs:
				secs += x
			var secs2 := 0.0
			for x: float in plan.b.secs:
				secs2 += x
			var near_apart: bool = not MaskDirector._clear_of(MaskDirector._positions(d._polyline(d.eyes[0].ground_pos, (plan.a.pts as Array)[0], d.lantern_door()), 1.0, d.lantern_door()),
				MaskDirector._positions(d._polyline(d.eyes[1].ground_pos, (plan.b.pts as Array)[0], d.lantern_door()), 1.0, d.lantern_door()))
			if secs < MaskDirector.MIN_RUN or secs2 < MaskDirector.MIN_RUN or (plan.a.pts as Array)[0].distance_to((plan.b.pts as Array)[0]) < MaskDirector.APART or near_apart:
				runs.append("%d/%d %.1f/%.1f" % [which, k, secs, secs2])
			ClarityKit.done(s)
	t.check(runs.is_empty(), "every EYE_PLANS and ROLE_PLANS choice plans two runs of MIN_RUN, apart (%s)" % ", ".join(runs))


## Spec 2.1 with R-T7: a group chats CHAT_SECONDS, walks the leg in LEG_SECONDS, chats at the other stop and walks back: 40 s there and back.
static func _loop_timing(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	var g := 0
	var first := d.stop_of(g)
	var left_at := -1.0
	var back_at := -1.0
	var there := -1.0
	var spread := 0.0
	var arrive := {}
	var tt := 0.0
	while tt < 42.0:
		Tier2Kit.walk(s, 0.25)
		tt += 0.25
		if left_at < 0.0 and d.stop_of(g) != first:
			left_at = tt
		if left_at > 0.0 and there < 0.0 and d.chatting(g):
			there = tt
		if there > 0.0 and back_at < 0.0 and d.stop_of(g) == first:
			back_at = tt
		if not d.chatting(g):
			var mid := Vector2.ZERO
			for p: Person in d.groups[g]:
				mid += p.ground_pos / 3.0
			for p: Person in d.groups[g]:
				spread = maxf(spread, p.ground_pos.distance_to(mid))
				if p.ground_pos.distance_to(d.stand_of(p)) <= MaskDirector.AT_SLOT and not arrive.has(p):
					arrive[p] = tt
		else:
			arrive.clear()
	t.check(absf(left_at - MaskDirector.CHAT_SECONDS) <= 0.5 and absf(there - left_at - MaskDirector.LEG_SECONDS) <= 1.0
		and absf(back_at - (there + MaskDirector.CHAT_SECONDS)) <= 0.75,
		"a loop is 40 s: chat 15, walk 5, chat 15, walk 5 back (left %.1f, there %.1f, back %.1f)" % [left_at, there, back_at])
	t.check(spread <= 1.0, "the three walk at most 1.0 from their middle (%.2f)" % spread)
	ClarityKit.done(s)
	# They arrive together: each member within AT_SLOT of his slot within a second of the others, as the leg ends.
	var s2 := _world(1, 0, 0)
	var d2 := _d(s2)
	Tier2Kit.walk(s2, MaskDirector.CHAT_SECONDS + 0.25)
	var times := {}
	var t2 := 0.0
	while t2 < MaskDirector.LEG_SECONDS + 3.0:
		Tier2Kit.walk(s2, 0.25)
		t2 += 0.25
		for p: Person in d2.groups[0]:
			if not times.has(p) and p.ground_pos.distance_to(d2.stand_of(p)) <= 0.4:
				times[p] = t2
	var lo := INF
	var hi := -INF
	for v: float in times.values():
		lo = minf(lo, v)
		hi = maxf(hi, v)
	t.check(times.size() == 3 and hi - lo <= 1.0 and hi <= MaskDirector.LEG_SECONDS + 1.0, "and arrive together (%s)" % [times.values()])
	ClarityKit.done(s2)


## After a reaction the group regroups at its stop and walks on within BACK_MAX of the last reaction's end.
static func _regroup(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	var g := 0
	Tier2Kit.walk(s, 1.0)
	var stop := d.stop_of(g)
	Tier2Kit.cast(s, "smite", d.stop_point(g) + Vector2.from_angle(_face(d, g) + PI * 0.5) * 2.6)
	var tt := 0.0
	var ended := -1.0
	var on := -1.0
	while tt < 30.0 and on < 0.0:
		Tier2Kit.walk(s, 0.25)
		tt += 0.25
		var any := false
		for p: Person in d.groups[g]:
			any = any or d._moves.has(p.get_instance_id())
		if any:
			ended = -1.0
		elif ended < 0.0 and tt > 1.0:
			ended = tt
		if d.stop_of(g) != stop:
			on = tt
	t.check(ended > 0.0 and on > 0.0 and on - ended <= MaskDirector.BACK_MAX + 0.5,
		"after a reaction the group regroups at its stop and walks on within 8 s (ended %.1f, on %.1f)" % [ended, on])
	ClarityKit.done(s)


## Every LOOP_PLANS entry: group 0 starts at that stop (the odd groups at the other) and walks to the other after its chat.
static func _loop_plans(t) -> void:
	var ok := true
	for k in MaskDirector.LOOP_PLANS.size():
		var s := _world(0, 0, 0, k)
		var d := _d(s)
		var starts := d.stop_of(0) == int(MaskDirector.LOOP_PLANS[k]) and d.stop_of(1) == 1 - d.stop_of(0)
		Tier2Kit.walk(s, MaskDirector.CHAT_SECONDS + MaskDirector.LEG_SECONDS + 1.0)
		var at := true
		for p: Person in d.groups[0]:
			at = at and p.ground_pos.distance_to(d.stands_of(0, 1 - int(MaskDirector.LOOP_PLANS[k]))[int(d._slot_of[p.get_instance_id()])]) <= MaskDirector.AT_SLOT
		ok = ok and starts and at and d.loop_plan == k
		ClarityKit.done(s)
	t.check(ok, "every LOOP_PLANS entry walked once with NightVariety.fixed")


## The Eyes stay APART on the walks, the walk-out and the runs, and reach the door ARRIVE_GAP or more apart (one world per layout, the walk-out
## called at once so the whole walk is watched).
static func _eyes_apart(t) -> void:
	var near := PackedStringArray()
	var gaps := PackedStringArray()
	for layout in MaskDirector.LAYOUTS.size():
		var s := _world(layout, layout % MaskDirector.EYE_PLANS.size(), 0, layout % 2)
		var d := _d(s)
		var door := d.lantern_door()
		var closest := INF
		for k in 40:  # two loops
			Tier2Kit.walk(s, 1.0)
			closest = minf(closest, d.eyes[0].ground_pos.distance_to(d.eyes[1].ground_pos))
		d._leave()
		var reached := {}
		var tt := 0.0
		while tt < 75.0 and reached.size() < 2:
			Tier2Kit.walk(s, 0.25)
			tt += 0.25
			for e in d.eyes:
				if _alive(e) and not reached.has(e) and e.ground_pos.distance_to(door) <= MaskDirector.REPORT_R:
					reached[e] = tt
				d._filed = false
			# (round the door the arrival gap keeps them apart: spec 2.7, as MaskDirector._positions leaves out the door's zone)
			if reached.is_empty() and d.eyes[0].ground_pos.distance_to(door) > 4.0 and d.eyes[1].ground_pos.distance_to(door) > 4.0:
				closest = minf(closest, d.eyes[0].ground_pos.distance_to(d.eyes[1].ground_pos))
		if closest < MaskDirector.APART:
			near.append("L%d %.2f" % [layout, closest])
		var v: Array = reached.values()
		if v.size() < 2 or absf(float(v[0]) - float(v[1])) < MaskDirector.ARRIVE_GAP - 0.5:
			gaps.append("L%d %s" % [layout, v])
		ClarityKit.done(s)
	t.check(near.is_empty(), "the Eyes stay >= 2.4 apart on the walks and the walk-out (%s)" % ", ".join(near))
	t.check(gaps.is_empty(), "and reach the door >= 6 s apart (%s)" % ", ".join(gaps))


## Spec 2.1, Review Focus 2: an Eye and an innocent walk alike -- one pace at a stop, a leg's pace from its road alone, a slot by the order they
## were set down (not by role).
static func _walk_alike(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	var g := d.group_of(d.eyes[0])
	var eye := d.eyes[0]
	var same := true
	for p: Person in d.groups[g]:
		same = same and is_equal_approx(p.pace, MaskDirector.SUSPECT_PACE)
	# A real leg: each member's road to his next slot and the time he takes to reach it. An Eye walking at any other pace than his road
	# asks (the innocents' rule) would reach it at another time than they do.
	var first := d.stop_of(g)
	var waited := 0.0
	while d.stop_of(g) == first and waited < MaskDirector.CHAT_SECONDS + 1.0:
		Tier2Kit.walk(s, 0.25)
		waited += 0.25
	var road := {}
	for p: Person in d.groups[g]:
		road[p] = d.road_len(p.ground_pos, d._slot_point(g, p))
	var times := {}
	var tt := 0.0
	while tt < MaskDirector.LEG_SECONDS + 3.0:
		Tier2Kit.walk(s, 0.25)
		tt += 0.25
		for p: Person in d.groups[g]:
			if not times.has(p) and p.ground_pos.distance_to(d._slot_point(g, p)) <= 0.4:
				times[p] = tt
	var alike := times.size() == 3 and float(road[eye]) > 1.0
	var words := PackedStringArray()
	for p: Person in d.groups[g]:
		words.append("%s %.1f m %.2f s" % ["eye" if p == eye else "inn", float(road[p]), float(times.get(p, -1.0))])
		if p != eye and times.has(p) and times.has(eye):
			alike = alike and absf(float(times[eye]) - float(times[p])) <= 0.75
	t.check(same and alike and float(times.get(eye, INF)) <= MaskDirector.LEG_SECONDS + 1.0,
		"an Eye and an innocent walk alike: one pace, and a leg's road walked in the same time (%s)" % ", ".join(words))
	# Nothing shows on an Eye who does not run: his tag is every suspect's "?", even with a ward laid on him, and the why-not never says WARD.
	var inn: Person = null
	for p: Person in d.groups[g]:
		if p != eye:
			inn = p
	d._add_ward(eye, [&"death"] as Array[StringName])
	var labels := {}
	for m in d.tags():
		if m.who == eye or m.who == inn:
			labels[m.who] = m.label
	t.check(not d.warned_eye(eye) and labels.get(eye, "") == "?" and labels.get(inn, "") == "?" and d.why_not("doom", eye.ground_pos) != MaskDirector.WARD_BANNER,
		"no ward and no tag on an Eye who does not run (%s | %s)" % [labels.get(eye, ""), labels.get(inn, "")])
	ClarityKit.done(s)


## Review Focus 2 (final review, the deferred B minor): an Eye's slot is drawn like anyone's. In every ROLE_PLANS world each member's slot is the
## order he was set down in (never his role), his place is that slot's stand, the stands do not move with the roles, and the Eye's slot takes
## every value over the plans.
static func _slot_order(t) -> void:
	var eye_slots := {}
	var by_order := true
	var formation := true
	var stands0 := []
	var bad := PackedStringArray()
	for r in MaskDirector.ROLE_PLANS.size():
		var s := _world(0, 0, r)
		var d := _d(s)
		for g in d.groups.size():
			var ms: Array = d.groups[g]
			var stands := d.stands_of(g)
			if r == 0:
				stands0.append(stands)
			elif stands != stands0[g]:
				formation = false
				bad.append("plan %d group %d stands moved" % [r, g])
			for j in ms.size():
				var p: Person = ms[j]
				var slot := int(d._slot_of.get(p.get_instance_id(), -1))
				if slot != j or d._slot_point(g, p) != stands[j]:
					by_order = false
					bad.append("plan %d group %d member %d slot %d" % [r, g, j, slot])
				if d.eyes.has(p):
					eye_slots[slot] = true
		ClarityKit.done(s)
	t.check(by_order and formation, "every member's slot is the order he was set down in, at that slot's stand, whatever the roles (%s)" % ", ".join(bad))
	t.check(eye_slots.size() == 3, "over ROLE_PLANS the Eye stands in every slot (%s)" % [eye_slots.keys()])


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
	var sign_at := _here(d, g) + Vector2(2.2, 0.0)
	Tier2Kit.cast(s, "smite", sign_at)
	Tier2Kit.walk(s, 3.0)
	t.check(d.reacted_with(timid) == &"temple" and d.reacted_with(eye) == &"temple" and d.reacted_with(aloof) == &"home",
		"a loud sign (a Smite) seen by a group: the timid and the Eye run for the Temple, the aloof one home (%s %s %s)" % [d.reacted_with(timid), d.reacted_with(eye), d.reacted_with(aloof)])
	t.check(eye.ground_pos.distance_to(door) < (before[eye] as Vector2).distance_to(door) - 1.0
		and aloof.ground_pos.distance_to(sign_at) > (before[aloof] as Vector2).distance_to(sign_at) + 1.0,
		"the Eye gained on the Temple, the aloof one gained on distance from the sign")
	Tier2Kit.walk(s, 3.0)
	var run_end := eye.ground_pos
	Tier2Kit.walk(s, 2.0)
	t.check(eye.ground_pos.distance_to(run_end) < 0.8, "after 4 s the Eye has stopped (moved %.2f)" % eye.ground_pos.distance_to(run_end))
	_until_chat(s, g, 0.5, 40.0)
	t.check(_settled(d, g), "and they come back together to their slots (the group walks on)")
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
	Tier2Kit.cast(s, "doom", _keeper(d, g).ground_pos)
	Tier2Kit.walk(s, 3.0)
	t.check(not _alive(_keeper(d, g)) and d.reacted_with(timid) == &"stare" and d.reacted_with(aloof) == &"pass" and d.reacted_with(eye) == &"pass",
		"a body seen by a group: all stare but the aloof one and the Eye (%s %s %s)" % [d.reacted_with(timid), d.reacted_with(aloof), d.reacted_with(eye)])
	t.check(not d.warned(), "a stranger's body warns no one")
	t.check(d.ledger.cleared(timid) and not d.ledger.cleared(eye) and not d.ledger.cleared(aloof), "the wonder test clears the timid one only")
	ClarityKit.done(s)


## Both Eyes warned at once (Tier 2 review: an innocent killed in sight of an Eye's group, spec 2.3): two escorted runs.
static func _doom_timid(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	var g := _eye_group(d, 0)
	var timid := _of(d, g, MaskLedger.Role.TIMID)
	Tier2Kit.cast(s, "doom", timid.ground_pos + (timid.ground_pos - _here(d, g)).normalized() * 0.4)
	Tier2Kit.walk(s, 2.0)
	var both := d.warned_eye(d.eyes[0]) and d.warned_eye(d.eyes[1])
	t.check(not _alive(timid) and (s.banners as Array).has(MaskDirector.INNOCENT_BANNER) and both and d.escort_of(d.eyes[0]).size() == 2
		and d.escort_of(d.eyes[1]).size() == 2, "Doom a timid suspect in his group's sight: he dies, both Eyes run, two wardens each")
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
		edge = edge or (m.label.begins_with("EYE - ") and m.edge)
	t.check(edge, "a running Eye is edge-arrowed")
	ClarityKit.done(s)


static func _doom_passer(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	var by := _keeper(d, 0)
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
			var near_b: Vector2 = d.stands_of(d.group_of(b))[0]
			var spot := near_b + (near_b - d.stop_point(d.group_of(b))).normalized() * 1.3  # outside the ring, 1.3 from its first slot
			Kit.arrive(a, spot)
			d._last_pos[a.get_instance_id()] = spot
		Tier2Kit.cast(s, "doom", a.ground_pos)
		Tier2Kit.walk(s, 2.5)
		if seen:
			t.check(d.stopped(a) and d.warned_eye(b) and (s.banners as Array).has(MaskDirector.SEEN_BANNER)
				and not (s.banners as Array).has(MaskDirector.INNOCENT_BANNER), "an Eye stopped in sight of the other's group warns the other")
		else:
			t.check(d.stopped(a) and not d.warned() and not (s.banners as Array).has(MaskDirector.SEEN_BANNER), "unseen, nobody is warned")
		ClarityKit.done(s)


## A blast on a masked Eye kills him (the mask comes off, Tier 2 review): the other Eye runs at once, seen or not (spec 2.4).
static func _blast(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	var eye := d.eyes[0]
	var g := d.group_of(eye)
	var mid := Vector2.ZERO
	for p: Person in d.groups[g]:
		mid += p.ground_pos / 3.0
	Tier2Kit.cast(s, "smite", eye.ground_pos + (eye.ground_pos - mid).normalized() * 0.3)
	Tier2Kit.walk(s, 3.0)
	t.check(not _alive(eye) and d.stopped(eye) and d.stars_stopped() == 1 and d.warned_eye(d.eyes[1])
		and (s.banners as Array).has(MaskDirector.UNMASKED_BANNER) and d.warded(d.eyes[1]).has(&"sky"),
		"a blast on a masked Eye stops him: the other runs, warded against SKY (%s)" % [d.warded(d.eyes[1])])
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
		home = home and (v as Person).ground_pos.distance_to(d.stop_point(d.group_of(v as Person))) < 5.0
	t.check(home and not d.departed(), "before 3:00 they all walk their stalls")
	Tier2Kit.walk(s, 25.0)
	var moving := 0
	for v: Variant in d.suspects:
		if (v as Person).inside or ((v as Person).ground_pos.distance_to(d.stand_of(v as Person)) > 2.0 and (v as Person).mind == Person.Mind.DUTY):
			moving += 1
	t.check(d.departed() and moving >= 9, "at 3:00 every suspect, the innocents too, walks out (%d of 12 on the way or in)" % moving)
	var r: Rules = s.rules
	t.check(not r.finished, "nothing ends before the Eyes arrive")
	Tier2Kit.walk(s, 50.0)
	var inside := 0
	for v: Variant in d.suspects:
		if (v as Person).inside:
			inside += 1
	t.check(r.finished and not r.won and r.over_reason == "report", "doing nothing: lost when an Eye reaches the Temple, reason report (%s, %s)" % [r.over_reason, d.report_left()])
	t.check(inside >= 1, "the innocents who reached the door went into the Temple (%d inside; the groups arrive 6 s apart, the night ends at the first Eye)" % inside)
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
			MaskDirector.REPORT_BANNER, MaskDirector.SHIELD_BANNER, MaskDirector.SOONER_BANNER, MaskDirector.UNMASKED_BANNER, MaskDirector.MAY_BE_INNOCENT,
			MaskDirector.WARD_BANNER]:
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
	var at: Vector2 = _here(d, g) + Vector2.from_angle(_face(d, g) + MaskDirector.ARC * 0.5) * 1.6  # between two members: no one is struck
	t.check(d.why_not("smite", at) == "", "a sign no group has seen: no banner")
	Tier2Kit.cast(s, "smite", at)
	Tier2Kit.walk(s, 2.0)
	t.check(d.why_not("smite", at) == MaskDirector.HELD_BANNER, "each why_not fires for its case: a kind the group has seen (%s)" % d.why_not("smite", at))
	t.check(d.why_not("wisp", at) == "", "a sign of another kind could count: no banner")
	t.check(d.why_not("doom", _keeper(d, 3).ground_pos) == "" and d.why_not("smite", Vector2(-40.0, -40.0)) == "",
		"a kill that takes no suspect and a cast that reaches nobody say nothing")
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
	Tier2Kit.cast(s, "smite", _here(d, g) + Vector2(2.2, 0.0))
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


## R20: each group has a second bystander out of a lift's reach of its members and inside their sight; a Skylift on him is a wonder test.
static func _far_bystander(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	var g := _eye_group(d, 0)
	var eye := d.eyes[0]
	var timid := _of(d, g, MaskLedger.Role.TIMID)
	var aloof := _of(d, g, MaskLedger.Role.ALOOF)
	var far := _onlooker(d, g)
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
	# The smallest circle (Targeting.AREA_MIN) laid behind the keeper, away from the group: his body only (the mask is off, Tier 2 review).
	Tier2Kit.cast(s, "breath", _keeper(d, g).ground_pos - Vector2.from_angle(_face(d, g)) * 0.8, {"area": Targeting.AREA_MIN})
	Tier2Kit.walk(s, 6.0)
	t.check(not _alive(_keeper(d, g)) and _alive(timid) and _alive(eye) and d.ledger.cleared(timid) and not d.ledger.cleared(eye),
		"Breath on the bystander alone: his body is the wonder (%s %s %s)" % [d.reacted_with(timid), d.reacted_with(aloof), d.reacted_with(eye)])
	_until_chat(s, g, 6.0)
	Tier2Kit.cast(s, "noleave", _here(d, g))
	Tier2Kit.walk(s, 3.0)
	t.check(d.reacted_with(timid) == &"temple" and d.reacted_with(eye) == &"temple" and d.reacted_with(aloof) == &"home",
		"walled in by No Leaving: the timid and the Eye run for the Temple, the aloof one home (%s %s %s)" % [d.reacted_with(timid), d.reacted_with(eye), d.reacted_with(aloof)])
	t.check(d.ledger.unmasked(eye) and not d.warned(), "two casts unmask the Eye")
	ClarityKit.done(s)


## R22: fleeing past the walls is no harm, and a run from any stand ends inside the walls (layout 0: group 1 stands at the east-edge place).
static func _inside_walls(t) -> void:
	var s := _world(0, 0, 0)
	var d := _d(s)
	var g := 0  # layout 0: group 0 chats at the east lane (13, 2) first
	var sign_at: Vector2 = _here(d, g) + Vector2(-2.4, 0.0)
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
	t.check(not d._killed(aloof, aloof.get_instance_id()), "a suspect past the walls by his own flight is not killed (R22)")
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
