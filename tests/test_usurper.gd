extends RefCounted
## The Usurper's world (Tier 2 plan 2, Task 4B; spec 5.4; rulings U1, U2, R3, R7, R8): the people at 0:00 and where Oren walks, the three ways a
## rival falls (death, disgrace seen by his own men, unfit), the alibi, the march to the cells and its countdown, who frees Oren (R3: the freeing
## act's own kind), the order of the falls, the losses, and every read of the director only reading. The ledger's own rules are
## tests/test_usurper_rules.gd.

const ClarityKit := preload("res://tests/clarity_kit.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
const Tier2Kit := preload("res://tests/tier2_kit.gd")


static func run(t) -> void:
	_def(t)
	_setup(t)
	_apart(t)
	_walked_apart(t)
	_slumber(t)
	_blight(t)
	_doom_alibi(t)
	_march(t)
	_cells(t)
	_same_hand(t)
	_same_hand_freed(t)
	_panic_kind(t)
	_warden_lost_unnamed(t)
	_seize_stop(t)
	_vey_first(t)
	_brask_first(t)
	_set_fight(t)
	_oren_killed(t)
	_do_nothing(t)
	_why_not(t)
	_camera(t)
	_words(t)
	_read_only(t)
	_watch_house_falls(t)
	_watch_house_gone(t)
	_sworn_placement(t)
	_sworn_replace(t)
	_replacement_duties(t)
	_replacement_judged(t)
	_unseen_falls(t)
	_held_rival_unseen(t)
	_sworn_disgrace(t)
	_why_sworn(t)
	_council_setup(t)
	_wonder_wins(t)
	_guest_turns(t)
	_guest_rival_out(t)
	_arrests(t)
	_too_few(t)
	_early_call(t)
	_early_fail_waits(t)
	_oren_waits(t)
	_not_seated(t)
	_council_resists_madness(t)
	_madmen_pass_over(t)
	_oren_kept_inside(t)
	_cross_watched(t)
	_dwell_ends_mid_cross(t)
	_early_loss_at_four(t)
	Person.frame_no = -1


## A Usurper world on layout `layout` (UsurperDirector.LAYOUTS[layout], forced through NightVariety.fixed: S15), its COUNCIL_PLANS entry `plan`
## and SWORN_SIDES entry `side` (drawn in that order). The sworn men (Tier 2 review) are let go unless `sworn`: the tests of the older rules see
## every fall reach the ledger, as before.
static func _world(layout := 0, sworn := false, side := 0, plan := 0) -> Dictionary:
	var v := NightVariety.fixed([layout, plan, side])
	var s := ClarityKit.world(MissionBook.usurper(), null, func(d: MissionDirector, _r: Rules) -> void: (d as UsurperDirector).variety = v)
	if not sworn:
		_unsworn(s)
	return s


## Lets every sworn man go (a test of the rules before Tier 2 review): they stand where they are, sworn to nobody.
static func _unsworn(s: Dictionary) -> void:
	var d := _d(s)
	for r: StringName in UsurperLedger.RIVALS:
		for v: Variant in d.sworn.get(r, []):
			if _alive(v):
				(s.crowd as Crowd).off_duty(v as Person)
		d.sworn[r] = [] as Array[Person]


static func _d(s: Dictionary) -> UsurperDirector:
	return s.d as UsurperDirector


static func _alive(v: Variant) -> bool:
	return is_instance_valid(v) and (v as Person).is_alive()


## Four people of no part in the night set down round Oren, so he is seen (the alibi's witnesses).
static func _gather_round_oren(s: Dictionary) -> void:
	var d := _d(s)
	var at := d.oren.ground_pos
	var n := 0
	for p in d._lay_near(at, 8, d._everyone()):
		Kit.arrive(p, d._walkable(at + Vector2.from_angle(float(n) * TAU / 4.0) * 1.2))
		n += 1
		if n >= 4:
			break


## Runs until the wardens march Oren with Oren more than a Silent Doom's dark reach (1.6) from each warden: a Doom on a warden then spares him.
## False when it does not come within `limit` seconds.
static func _march_spaced(s: Dictionary, limit := 40.0) -> bool:
	var d := _d(s)
	var at := 0.0
	while at < limit:
		Tier2Kit.walk(s, 0.5)
		at += 0.5
		if d._march != &"march":
			continue
		var ok := true
		for w in d.wardens:
			ok = ok and w.ground_pos.distance_to(d.oren.ground_pos) > 1.7
		if ok:
			return true
	return false


static func _cast_at(s: Dictionary, key: String, p: Person) -> void:
	Tier2Kit.cast(s, key, p.ground_pos)


static func _def(t) -> void:
	var m := MissionBook.usurper()
	t.check(m.id == "usurper" and m.tier == 2 and m.slots == 4 and m.lantern == LanternWatch.KIND_WATCH and m.director == UsurperDirector,
		"the Usurper's def: tier 2, 4 slots, the watch Lantern, its director")
	t.check(m.win_title == "THE KINGMAKER" and m.lose_titles == {"oren": "OREN IS DEAD", "cells": "OREN IS TAKEN TO THE CELLS",
		"council": "THE COUNCIL NAMES ANOTHER"}, "its results titles: the Kingmaker; Oren dead; Oren taken to the cells; the council names another")
	var objs: Array[Objective] = m.make_objectives.call()
	t.check(objs.size() == 5 and objs[0] is StarsObjective and objs[1] is EventObjective and (objs[1] as EventObjective).event_id == "oren"
		and objs[2] is EventObjective and (objs[2] as EventObjective).event_id == "cells" and objs[3] is EventObjective
		and (objs[3] as EventObjective).event_id == "council" and objs[4] is ClockObjective,
		"its objectives: the rivals and the vote, then the three losses, then dawn (a win and a loss in one step is a win)")
	t.check(m.goal == "Take Vey and Brask out of command and bring Oren to the council with three supporters" and m.goal_label == "Oren named Captain"
		and m.lose == "Oren dies or reaches the cells, too few councillors are left, or the 4:00 vote does not name him",
		"its goal and loss words (spec 5)")
	t.check(not UsurperDirector.DAY_ONLY and not MissionBook.day_only("usurper"), "the Usurper plays both looks")
	t.check(MissionNeeds.of("usurper") == PackedStringArray(["temple", "barracks", "barracks_yard", "market_square"]), "its needs row: the Temple, the barracks and its yard, the market (Oren turns back toward it)")


static func _setup(t) -> void:
	var s := _world(0)
	var d := _d(s)
	t.check(_alive(d.vey) and _alive(d.brask) and _alive(d.oren), "setup: Vey, Brask and Oren stand")
	t.check((d.men[&"vey"] as Array).size() == 3 and (d.men[&"brask"] as Array).size() == 6, "Vey has 3 men (Ruling U1), Brask a drill of 6")
	var near_vey := true
	for v: Variant in d.men[&"vey"]:
		near_vey = near_vey and _alive(v) and (v as Person).ground_pos.distance_to(d.vey.ground_pos) <= 2.25
	t.check(near_vey, "Vey's three men stand within a night's sight (2.25) of him")
	var near_brask := true
	for v: Variant in d.men[&"brask"]:
		near_brask = near_brask and _alive(v) and (v as Person).ground_pos.distance_to(d.brask.ground_pos) <= 2.25
	t.check(near_brask, "Brask's six men stand within a night's sight of him")
	t.check(d.vey.ground_pos.distance_to(UsurperDirector.VEY_BEAT[0]) < 1.0, "Vey is on the north beat")
	t.check(_yard_has(d, d.brask.ground_pos), "Brask drills in the barracks yard")
	t.check(d.oren.ground_pos.distance_to(d.vey.ground_pos) >= UsurperDirector.OREN_APART
		and d.oren.ground_pos.distance_to(d.brask.ground_pos) >= UsurperDirector.OREN_APART, "Oren stands 5 or more from each rival")
	var gold := false
	var rivals := 0
	var edged := true
	for m in d.tags():
		if m.label == "OREN - DO NOT KILL":
			gold = m.color == LegendPanel.TARGET and m.edge
		if m.label == "CAPTAIN VEY" or m.label == "SERGEANT BRASK":
			rivals += 1
			edged = edged and m.edge and m.color == LegendPanel.DANGER
	t.check(gold, "Oren is gold, DO NOT KILL, pointed at from the edge")
	t.check(rivals == 2 and edged, "each rival is red and pointed at")
	t.check(d.keeps_alive(d.oren) and not d.keeps_alive(d.vey) and d.quarry(d.vey) and d.quarry(d.brask) and not d.quarry(d.oren),
		"Oren is kept alive; each rival is a quarry (Blight makes him ill)")
	t.check(d.stars_total() == 3 and d.stars_stopped() == 0, "no rival is out at 0:00 (three stars: the two rivals and the vote)")
	t.check(d.witness_log.event_logged.is_connected(d._on_event) and d.witness_log.building_event_logged.is_connected(d._on_event),
		"R7: both event_logged and building_event_logged are heard")
	ClarityKit.done(s)


static func _yard_has(d: UsurperDirector, at: Vector2) -> bool:
	return d._yard.grow(0.6).has_point(at)


## The least distance from `p` to the segment a-b.
static func _seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


## The least distance from `p` to the rectangle (0 inside it).
static func _rect(p: Vector2, r: Rect2) -> float:
	var q := Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))
	return p.distance_to(q)


## Every OREN_BEATS choice is walkable in a straight line and lies OREN_APART or more from everywhere Vey and Brask can stand: Vey's beat, his way
## to the Watch House's door and the door, and the yard.
static func _apart(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var grid: WalkGrid = s.crowd._grid
	var door := d._cells_at
	var yard := d._yard.grow(0.5)
	var vey_a: Vector2 = UsurperDirector.VEY_BEAT[0]
	var vey_b: Vector2 = UsurperDirector.VEY_BEAT[1]
	var worst := INF
	var walk_ok := true
	for i in UsurperDirector.OREN_BEATS.size():
		var a: Vector2 = UsurperDirector.OREN_BEATS[i][0]
		var b: Vector2 = UsurperDirector.OREN_BEATS[i][1]
		walk_ok = walk_ok and grid.walkable(a) and grid.walkable(b)
		var path := grid.path(a, b)
		walk_ok = walk_ok and not path.is_empty()
		var len := 0.0
		var at := a
		for p in path:
			len += at.distance_to(p)
			at = p
		len += at.distance_to(b)
		walk_ok = walk_ok and len <= a.distance_to(b) * 1.2
		var n := ceili(a.distance_to(b) / 0.25)
		for k in n + 1:
			var p := a.lerp(b, float(k) / float(maxi(n, 1)))
			worst = minf(worst, minf(_seg(p, vey_a, vey_b), minf(_seg(p, vey_b, door), minf(p.distance_to(door), _rect(p, yard)))))
	t.check(walk_ok, "every OREN_BEATS beat is walkable in a straight line")
	t.check(worst >= UsurperDirector.OREN_APART, "every OREN_BEATS beat keeps %.1f from Vey's reach and the yard (least %.2f)" % [UsurperDirector.OREN_APART, worst])
	t.check(UsurperDirector.LAYOUTS.size() == UsurperDirector.OREN_BEATS.size() and UsurperDirector.OREN_BEATS.size() == 4, "4 vetted beats, one layout each")
	ClarityKit.done(s)


## Walked: every layout keeps Oren 5 from each rival, and he walks his own beat. (A lambda copies the numbers it sets: they ride in an array.)
static func _walked_apart(t) -> void:
	var worst := INF
	var moved := true
	var on_beat := true
	for layout in UsurperDirector.LAYOUTS.size():
		var s := _world(layout)
		var d := _d(s)
		var a := d.beat[0]
		var b := d.beat[1]
		var first := d.oren.ground_pos
		var seen := [INF, 0.0, 0.0, 0]  # least apart, farthest from the start, farthest off the beat, ticks
		Tier2Kit.walk(s, 50.0, func(_dt: float) -> void:
			seen[3] += 1
			if int(seen[3]) % 10 != 0:
				return
			seen[0] = minf(seen[0], minf(d.oren.ground_pos.distance_to(d.vey.ground_pos), d.oren.ground_pos.distance_to(d.brask.ground_pos)))
			seen[1] = maxf(seen[1], d.oren.ground_pos.distance_to(first))
			seen[2] = maxf(seen[2], _seg(d.oren.ground_pos, a, b)))
		worst = minf(worst, seen[0])
		moved = moved and float(seen[1]) >= 2.0
		on_beat = on_beat and float(seen[2]) <= 1.5
		ClarityKit.done(s)
	t.check(worst >= UsurperDirector.OREN_APART and worst < INF, "every OREN_BEATS choice keeps 5 apart for a night's walk (least %.2f)" % worst)
	t.check(moved and on_beat, "Oren walks his beat on every layout, to and fro, and stays on it")


## Slumber on Vey before his three men: he is disgraced (trance); with only two of them near he is not.
static func _slumber(t) -> void:
	var s := _world(0)
	var d := _d(s)
	Tier2Kit.walk(s, 0.5)
	_cast_at(s, "slumber", d.vey)
	Tier2Kit.walk(s, 3.0)
	t.check(d.vey.mind == Person.Mind.ASLEEP, "Slumber puts Vey to sleep (his men stand outside its circle)")
	t.check(d.ledger.out(&"vey") and d.ledger.kind_of(&"vey") == &"trance" and not d.ledger.accused(),
		"Slumber Vey before his men: disgraced (trance), no accusation")
	t.check(d.stars_stopped() == 1, "one rival out")
	ClarityKit.done(s)
	s = _world(0)
	d = _d(s)
	var third := (d.men[&"vey"] as Array)[2] as Person
	Kit.arrive(third, Vector2(-10.0, 9.0))
	Tier2Kit.walk(s, 0.5)
	_cast_at(s, "slumber", d.vey)
	Tier2Kit.walk(s, 3.0)
	t.check(d.vey.mind == Person.Mind.ASLEEP and not d.ledger.out(&"vey"), "Slumber Vey before only 2 of his men: asleep, not disgraced")
	t.check(d.why_not("slumber", d.vey.ground_pos) == UsurperDirector.TOO_FEW_BANNER, "...and the banner says too few of his men see it")
	Kit.arrive(third, (d.men[&"vey"] as Array)[0].ground_pos + Vector2(0.5, 0.5))
	Tier2Kit.walk(s, 1.0)
	t.check(d.ledger.out(&"vey"), "a third man who comes to see him asleep disgraces him")
	ClarityKit.done(s)


## Blight on Brask: ill, sent home, unfit (plague), no accusation.
static func _blight(t) -> void:
	var s := _world(0)
	var d := _d(s)
	Tier2Kit.walk(s, 0.5)
	_cast_at(s, "blight", d.brask)
	Tier2Kit.walk(s, 8.0)
	t.check(d.brask.ill_left() > 0.0 or d.brask.home_sick, "Blight makes Brask ill (a quarry)")
	t.check(d.ledger.out(&"brask") and d.ledger.kind_of(&"brask") == &"plague" and not d.ledger.accused(), "Brask is unfit (plague), not accused")
	t.check(d.brask.home_sick, "he goes home to bed")
	ClarityKit.done(s)


## Doom on Brask with 4 people seeing Oren far off: out, no accusation. Without them: accused (no_alibi).
static func _doom_alibi(t) -> void:
	var s := _world(0)
	var d := _d(s)
	Tier2Kit.walk(s, 0.5)
	_gather_round_oren(s)
	Tier2Kit.run(s, 0.3)
	t.check(d.alibi_now(d.brask.ground_pos), "four people see Oren, 6 or more from the yard: an alibi now")
	t.check(not d.alibi_now(d.oren.ground_pos + Vector2(2.0, 0.0)), "...but not for a death within 6 of him")
	_cast_at(s, "doom", d.brask)
	Tier2Kit.walk(s, 3.0)
	t.check(not _alive(d.brask) and d.ledger.out(&"brask") and d.ledger.kind_of(&"brask") == &"death" and not d.ledger.accused(),
		"Doom Brask with 4 seeing Oren far off: out, no accusation")
	ClarityKit.done(s)
	s = _world(0)
	d = _d(s)
	Tier2Kit.walk(s, 0.5)
	t.check(not d.alibi_now(d.brask.ground_pos), "alone on his beat, Oren has no alibi")
	_cast_at(s, "doom", d.brask)
	Tier2Kit.walk(s, 3.0)
	t.check(d.ledger.out(&"brask") and d.ledger.accused() and d.ledger.accused_why() == &"no_alibi", "Doom Brask unalibied: accused (no_alibi)")
	ClarityKit.done(s)


## The march: two wardens come for Oren; the countdown shows (strip, tags, the loss warning); Doom on both frees him (R3: a death clears no_alibi).
static func _march(t) -> void:
	var s := _world(0)
	var d := _d(s)
	Tier2Kit.walk(s, 0.5)
	_cast_at(s, "doom", d.brask)
	Tier2Kit.walk(s, 3.0)
	t.check(d.wardens.size() == 2, "two wardens come for Oren")
	var seen_march := _march_spaced(s, 40.0)
	t.check(seen_march, "the wardens seize him within 40 s and march him, spaced")
	var left := d.march_left()
	t.check(left > 30.0 and left < 60.0, "the march is about 45 s (%.1f)" % left)
	var rows := d.strip_rows().filter(func(row: Dictionary) -> bool: return String(row.label) == "Oren reaches the cells")
	t.check(rows.size() == 1 and absf(float(rows[0]["in"]) - left) < 0.01, "the strip counts the march down")
	var labels := Kit.labels(d)
	var cells := false
	var oren_tag := false
	for l: String in labels:
		cells = cells or l.begins_with("CELLS ")
		oren_tag = oren_tag or (l.begins_with("OREN - THE CELLS IN ") and l.ends_with("DO NOT KILL"))
	t.check(cells and oren_tag, "the tags count down: the cells and Oren (still DO NOT KILL)")
	var th := d.threat()
	t.check(th.get("id", &"") == &"cells" and String(th.get("title", "")) == "OREN IS TAKEN TO THE CELLS" and String(th.get("act", "")) == "FREE HIM",
		"the loss warning names the march")
	Tier2Kit.walk(s, 5.0)
	t.check(d.march_left() < left - 3.0, "the countdown runs down")
	for w in d.wardens.duplicate():
		if _alive(w):
			_cast_at(s, "doom", w as Person)
			Tier2Kit.run(s, 0.3)
	Tier2Kit.walk(s, 4.0)
	t.check(_alive(d.oren), "the Doom on the wardens spares Oren (he trails clear of them)")
	t.check(not d.ledger.accused() and d.march_left() == INF and not (s.rules as Rules).finished, "freed by Doom on his wardens: no longer accused, the night goes on")
	t.check(d.wardens.is_empty(), "the wardens are done")
	ClarityKit.done(s)


## Left alone, the march reaches the cells: the night is lost, reason cells.
static func _cells(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var r: Rules = s.rules
	Tier2Kit.walk(s, 0.5)
	_cast_at(s, "doom", d.brask)
	var at := 0.0
	while not r.finished and at < 120.0:
		Tier2Kit.walk(s, 1.0)
		at += 1.0
	t.check(r.finished and not r.won and r.over_reason == "cells", "reaching the cells loses (cells, %s at %.0f s)" % [r.over_reason, at])
	ClarityKit.done(s)


## A world where Vey and Brask are both put to sleep before their men (trance twice: the same hand), with the march begun.
static func _same_hand_world() -> Dictionary:
	var s := _world(0)
	var d := _d(s)
	Tier2Kit.walk(s, 0.5)
	_cast_at(s, "slumber", d.vey)
	Tier2Kit.walk(s, 1.5)
	_cast_at(s, "slumber", d.brask)
	Tier2Kit.walk(s, 3.0)
	return s


## One Scatter takes Vey and Brask at once: accused same_hand, whatever the alibi (Review Focus 3). Both in earth: the second is no accident, but the same hand.
static func _same_hand(t) -> void:
	var s := _world(0)
	var d := _d(s)
	Tier2Kit.walk(s, 0.5)
	Kit.arrive(d.vey, d.brask.ground_pos + Vector2(0.4, 0.0))
	_gather_round_oren(s)
	Tier2Kit.run(s, 0.3)
	d.crowd._field.kill(d.vey, &"scatter")
	d.crowd._field.kill(d.brask, &"scatter")
	Tier2Kit.walk(s, 3.0)
	t.check(d.ledger.out(&"vey") and d.ledger.out(&"brask") and d.ledger.accused() and d.ledger.accused_why() == &"same_hand",
		"one Scatter takes Vey and Brask at once: accused same_hand (an alibi does not help)")
	ClarityKit.done(s)
	s = _same_hand_world()
	d = _d(s)
	t.check(d.ledger.out(&"vey") and d.ledger.out(&"brask") and d.ledger.accused_why() == &"same_hand", "two Slumbers: disgraced twice by trance, accused same_hand (no deaths)")
	ClarityKit.done(s)


## R3: a same_hand accusation clears only after an act of a third kind. Sleeping the wardens (trance, the kind that took both rivals) leaves Oren
## accused and two new wardens come; Doom on them (death) frees him, and with both rivals out the night is won.
static func _same_hand_freed(t) -> void:
	var s := _same_hand_world()
	var d := _d(s)
	var r: Rules = s.rules
	_march_spaced(s)
	var first: Array[Person] = []
	for w in d.wardens:
		first.append(w)
	for w in first:
		_cast_at(s, "slumber", w)
		Tier2Kit.run(s, 0.3)
	Tier2Kit.walk(s, 4.0)
	t.check(d.ledger.accused() and d.ledger.accused_why() == &"same_hand", "wardens put to sleep (the kind that took both rivals): Oren is still accused")
	t.check(d.march_left() == INF and not r.finished, "the march is broken for now")
	var came := false
	for i in 40:
		Tier2Kit.walk(s, 0.5)
		if d.wardens.size() == 2 and d._march != &"":
			came = true
			break
	t.check(came and d.wardens[0] != first[0] and d.wardens[1] != first[0], "...and two new wardens come for him")
	_march_spaced(s)
	for w in d.wardens.duplicate():
		if _alive(w):
			_cast_at(s, "doom", w as Person)
			Tier2Kit.run(s, 0.3)
	Tier2Kit.walk(s, 4.0)
	t.check(_alive(d.oren), "Doom on the new wardens spares Oren")
	t.check(not d.ledger.accused(), "a same_hand accusation clears after an act of a third kind (Doom: death)")
	Tier2Kit.walk(s, 1.0)
	t.check(d.ledger.ready(true) and not r.won and d.stars_stopped() == 2, "both rivals out and Oren free: ready, the win waits for the council")
	ClarityKit.done(s)


## The user's ruling of 2026-12-04 (the one-power win, ruin/tornado seed 2 layout 3): a rival's fall caused by the town's panic counts as the kind of
## the cast that started the panic. A tornado kills Vey (sky, excused); the panic takes Brask, no sign names him: his fall is sky too, so both
## rivals fell to one hand, and a second sky act on the wardens does not free Oren (R3). A fall with no panic behind it stays unnamed.
static func _panic_kind(t) -> void:
	var s := _world(3)
	var d := _d(s)
	Tier2Kit.walk(s, 0.5)
	_cast_at(s, "smite", d.vey)
	Tier2Kit.walk(s, 3.0)
	t.check(d.ledger.kind_of(&"vey") == &"sky", "a sky bolt took Vey: sky (the tornado needs the full town; its kind is the same)")
	d.brask.panic(d.brask.ground_pos + Vector2(2.0, 0.0), 10.0, &"", true, false, true)
	Tier2Kit.walk(s, 1.0)
	d.crowd._field.kill(d.brask, &"fall")
	Tier2Kit.walk(s, 4.0)
	t.check(d.ledger.kind_of(&"brask") == &"sky", "Brask's fall after the bolt's panic is read as sky (the cast that started it)")
	t.check(d.ledger.accused() and d.ledger.accused_why() == &"same_hand", "...so it is one hand twice: Oren is accused, same_hand")
	_march_spaced(s)
	for w in d.wardens.duplicate():
		if _alive(w):
			_cast_at(s, "smite", w as Person)
			Tier2Kit.run(s, 0.3)
	Tier2Kit.walk(s, 4.0)
	t.check(d.ledger.accused() and d.ledger.accused_why() == &"same_hand", "a second sky act on the wardens does not free Oren (R3)")
	ClarityKit.done(s)
	# R23: any fall no sign names (a frenzy's death, no panic seen) takes the kind of the newest sign within 60 s
	s = _world(3)
	d = _d(s)
	Tier2Kit.walk(s, 0.5)
	_cast_at(s, "slumber", (d.men[&"vey"] as Array)[0] as Person)
	Tier2Kit.walk(s, 5.0)
	d.crowd._field.kill(d.brask, &"fall")
	Tier2Kit.walk(s, 4.0)
	t.check(d.ledger.kind_of(&"brask") == &"trance", "R23: Brask's unnamed fall (no panic) after a Slumber 5 s before reads as trance")
	ClarityKit.done(s)
	# a sign cast AFTER the fall must not name it (review fix 1: the sign must be at or before the fall)
	s = _world(3)
	d = _d(s)
	Tier2Kit.walk(s, 0.5)
	d.crowd._field.kill(d.brask, &"fall")
	Tier2Kit.walk(s, 1.0)
	_cast_at(s, "slumber", (d.men[&"vey"] as Array)[0] as Person)
	Tier2Kit.walk(s, 4.0)
	t.check(d.ledger.kind_of(&"brask") == &"unknown", "a sign cast 1 s after the fall does not name it (unknown)")
	ClarityKit.done(s)
	# no sign in the last 60 s: it stays unnamed
	s = _world(3)
	d = _d(s)
	Tier2Kit.walk(s, 0.5)
	d.crowd._field.kill(d.brask, &"fall")
	Tier2Kit.walk(s, 4.0)
	t.check(d.ledger.kind_of(&"brask") == &"unknown", "a fall with no sign in the last 60 s is still unnamed (unknown)")
	ClarityKit.done(s)


## The 4B review's check: a warden lost to a cause no sign names (a fall, no power) frees nobody from a same_hand accusation (the kind is &"": fails closed).
static func _warden_lost_unnamed(t) -> void:
	var s := _same_hand_world()
	var d := _d(s)
	_march_spaced(s)
	for w in d.wardens.duplicate():
		if _alive(w):
			d.crowd._field.kill(w as Person, &"fall")
	Tier2Kit.walk(s, 5.0)
	t.check(d.ledger.accused() and d.ledger.accused_why() == &"same_hand", "both wardens lost to no sign: Oren is still accused (same_hand)")
	t.check(not (s.rules as Rules).finished, "...and the night is not won")
	ClarityKit.done(s)


## A warden that stops short of Oren (the people's own stopping distance, seen at about 1.5 on one night draw) still seizes him: the march must never stall
## with the wardens standing by (it once stood at 92 s until dawn).
static func _seize_stop(t) -> void:
	var s := _same_hand_world()
	var d := _d(s)
	var tries := 0
	while d._march != &"seize" and tries < 40:
		Tier2Kit.walk(s, 0.25)
		tries += 1
	t.check(d._march == &"seize", "the wardens come for Oren")
	# pinned 1.5 from him (a wall or a crowd between them): held there every step
	var hold := func(_dt: float) -> void:
		for w in d.wardens:
			var off: Vector2 = w.ground_pos - d.oren.ground_pos
			w.ground_pos = d.oren.ground_pos + (off.normalized() if off.length() > 0.05 else Vector2.RIGHT) * 1.5
	Tier2Kit.walk(s, 3.0, hold)
	t.check(d._march == &"march", "wardens pinned 1.5 from Oren (past their old 1.2 reach) seize him: the march begins")
	ClarityKit.done(s)


## Vey first: Brask commands and the yard's patrols double.
static func _vey_first(t) -> void:
	var s := _world(0)
	var d := _d(s)
	Tier2Kit.walk(s, 0.5)
	t.check(d.patrol_count() == 2, "the yard has 2 on patrol at the start")
	d.ledger.fall(&"vey", &"disgrace", &"trance", true)
	Tier2Kit.walk(s, 1.0)
	t.check(d.patrol_count() == 4, "Vey out first: Brask's yard patrols double")
	var banners: Array = s.banners
	t.check(banners.has(UsurperDirector.BRASK_BANNER), "...and the town says so")
	t.check(not d.vey_shut(), "Vey is not shut in when he falls first")
	ClarityKit.done(s)


## Brask first: Vey keeps to the Watch House with his men and shows at its door every 30 s for 6 s (Ruling U2).
static func _brask_first(t) -> void:
	var s := _world(0)
	var d := _d(s)
	Tier2Kit.walk(s, 0.5)
	d.ledger.fall(&"brask", &"disgrace", &"trance", true)
	var shows: Array[float] = []
	var shown_for: Array[float] = []
	var st := [0.0, 0, false, 0.0, 0]  # clock, ticks, went in, when the show began, shown now
	Tier2Kit.walk(s, 150.0, func(dt: float) -> void:
		st[0] += dt
		st[1] += 1
		if int(st[1]) % 2 != 0:
			return
		if d.vey.inside:
			st[2] = true
		var out_now := 1 if (bool(st[2]) and not d.vey.inside) else 0
		if out_now == 1 and int(st[4]) == 0:
			shows.append(st[0])
			st[3] = st[0]
		if out_now == 0 and int(st[4]) == 1:
			shown_for.append(float(st[0]) - float(st[3]))
		st[4] = out_now)
	t.check(d.vey_shut(), "Brask out first: Vey keeps to the Watch House")
	t.check(shows.size() >= 3, "Vey shows at the door again and again (%d times in 150 s)" % shows.size())
	var gap_ok := true
	for i in range(1, shows.size()):
		gap_ok = gap_ok and shows[i] - shows[i - 1] <= UsurperDirector.DOOR_EVERY + 2.0 and shows[i] - shows[i - 1] >= UsurperDirector.DOOR_EVERY - 2.0
	t.check(gap_ok, "...every 30 s (no wait over 60 s)")
	var stay_ok := not shown_for.is_empty()
	for v in shown_for:
		stay_ok = stay_ok and v >= UsurperDirector.DOOR_SHOW - 1.5 and v <= UsurperDirector.DOOR_SHOW + 1.5
	t.check(stay_ok, "...for 6 s each time")
	ClarityKit.done(s)
	# at the door he can be reached: Slumber before his men there disgraces him
	s = _world(0)
	d = _d(s)
	Tier2Kit.walk(s, 0.5)
	d.ledger.fall(&"brask", &"disgrace", &"wonder", true)
	var reached := false
	for i in 400:
		Tier2Kit.walk(s, 0.5)
		if not d.vey.inside and d.vey.ground_pos.distance_to(d._cells_at) <= 1.5 and d._shown:
			var left := d.door_left()
			_cast_at(s, "slumber", d.vey)
			reached = left == 0.0
			break
	Tier2Kit.walk(s, 3.0)
	t.check(reached and d.ledger.out(&"vey") and d.stars_stopped() == 2, "Vey reached at the Watch House door: disgraced before his men, both rivals out")
	ClarityKit.done(s)


## R8: a fight a power sets on a rival (a turned soldier, Voice's JUDGE: his mind keeps its own will in it) is no taking: it never disgraces him.
static func _set_fight(t) -> void:
	var s := _world(0)
	var d := _d(s)
	Tier2Kit.walk(s, 0.5)
	d.vey.fight(d.oren, 6.0, Person.SOLDIER_BLOW, Person.FightRule.TARGET_ONLY, 8.0, &"law")
	Tier2Kit.run(s, 1.0)
	t.check(d.vey.mind == Person.Mind.FIGHT, "Vey is set on a fight by a power")
	Tier2Kit.walk(s, 2.0)
	t.check(not d.ledger.out(&"vey") and not d.ledger.accused(), "R8: a fight a power sets is no taking: Vey is not disgraced")
	ClarityKit.done(s)


static func _oren_killed(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var r: Rules = s.rules
	Tier2Kit.walk(s, 0.5)
	s.crowd._field.kill(d.oren, &"doom")
	Tier2Kit.walk(s, 1.0)
	t.check(r.finished and not r.won and r.over_reason == "oren", "Oren killed: lost, reason oren (%s)" % r.over_reason)
	ClarityKit.done(s)


static func _do_nothing(t) -> void:
	var s := _world(0)
	var r: Rules = s.rules
	Tier2Kit.run(s, UsurperDirector.VOTE_AT - 1.0)
	t.check(not r.finished, "nothing ends before the vote")
	Tier2Kit.run(s, 2.0)
	t.check(r.finished and not r.won and r.over_reason == "council", "doing nothing: lost at 4:00, the council names another (%s)" % r.over_reason)
	ClarityKit.done(s)


static func _why_not(t) -> void:
	var s := _world(0)
	var d := _d(s)
	Tier2Kit.walk(s, 0.5)
	var brask := d.brask.ground_pos
	t.check(d.why_not("doom", brask) == UsurperDirector.NO_ALIBI_BANNER, "Doom on Brask while no one sees Oren: NO ONE SAW OREN ELSEWHERE")
	t.check(d.why_not("doom", Vector2(-10.0, 0.0)) == "", "...and a cast that reaches neither rival says nothing")
	_gather_round_oren(s)
	Tier2Kit.run(s, 0.3)
	t.check(d.why_not("doom", brask) == "", "...but with an alibi it says nothing")
	t.check(d.why_not("cloak", brask) == "", "a cloak shows nothing and says nothing")
	d.ledger.fall(&"vey", &"disgrace", &"trance", true)
	t.check(d.why_not("slumber", brask) == UsurperDirector.SAME_HAND_BANNER, "Slumber on Brask after Vey fell to trance: THE SAME HAND TWICE")
	t.check(d.why_not("whisper", brask) == UsurperDirector.SAME_HAND_BANNER, "...whisper is trance too")
	t.check(d.why_not("wisp", brask) == "", "a sign of another kind (wonder) before his men says nothing")
	t.check(UsurperDirector.SAME_HAND_BANNER == "THE SAME HAND TWICE - THEY SUSPECT OREN", "the same-hand words are the spec's")
	ClarityKit.done(s)
	s = _world(0)
	d = _d(s)
	Tier2Kit.walk(s, 0.5)
	_gather_round_oren(s)
	Tier2Kit.run(s, 0.3)
	d.ledger.fall(&"vey", &"death", &"earth", true)
	t.check(d.why_not("smite", d.brask.ground_pos) == UsurperDirector.NO_ACCIDENT_BANNER, "a second natural death (sky after earth): NO ACCIDENT")
	ClarityKit.done(s)


## The steps and hint lines for every phase, verbs only, fitting the plate; the banners fit it too; R3's banner fires on the wardens of a same_hand
## accusation for a kind that took a rival, and not for a third kind.
static func _words(t) -> void:
	var d := UsurperDirector.new()
	var steps := MissionSteps.steps("usurper")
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
		var line := MissionHints.line("usurper", ph)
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
	t.check(named.is_empty(), "the lines name no power (%s)" % ", ".join(named))
	var few := PackedStringArray()
	for line in texts:
		if MissionVerbs.named_in(line).size() < 3:
			few.append(line)
	t.check(few.is_empty(), "every line names verbs of 3 or more playstyles (%s)" % ", ".join(few))
	var fat := PackedStringArray()
	for b: String in [UsurperDirector.SAME_HAND_BANNER, UsurperDirector.NO_ACCIDENT_BANNER, UsurperDirector.NO_ALIBI_BANNER,
			UsurperDirector.TOO_FEW_BANNER, UsurperDirector.STALE_BANNER]:
		if UiTheme.wrap(b, Hud.HINT_W, UiTheme.TEXT_S).size() > Hud.HINT_LINES:
			fat.append(b)
	t.check(fat.is_empty(), "every banner fits the hint plate (%s)" % ", ".join(fat))
	# the phases follow the night
	var s := _same_hand_world()
	var w := _d(s)
	t.check(w.hint_phase() == "accused", "the phase is accused once Oren is")
	_march_spaced(s)
	t.check(w.why_not("slumber", w.wardens[0].ground_pos) == UsurperDirector.STALE_BANNER, "R3: the kind that took the rivals on his wardens: A NEW SIGN FREES HIM")
	t.check(w.why_not("doom", w.wardens[0].ground_pos) == "", "...a third kind says nothing")
	ClarityKit.done(s)


## The camera rests with the Watch House, its yard and Vey's beat clear of the HUD stack.
static func _camera(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var zone := Rect2(Kit.STACK.position, Kit.STACK.size + Vector2(Hud.STACK_PAD, Hud.STACK_PAD))
	var cam := UsurperDirector.CAMERA_AT
	var clear := true
	for g: Vector2 in [UsurperDirector.VEY_BEAT[0], UsurperDirector.VEY_BEAT[1], d._yard.get_center(), d._cells_at]:
		clear = clear and Kit.clear_of_stack(g, cam, zone)
	t.check(clear, "the camera's rest keeps Vey's beat, the yard and the cells clear of the HUD stack")
	for i in UsurperDirector.OREN_BEATS.size():
		var g: Vector2 = UsurperDirector.OREN_BEATS[i][0]
		clear = clear and Kit.clear_of_stack(g, cam, zone)
	t.check(clear, "...and Oren's arrow, on every beat")
	t.check(MissionBook.usurper().camera_at == cam, "the def rests the camera there")
	ClarityKit.done(s)


## Every read of the director changes nothing (why_not, tags, strip rows, the reads), mid-march with Vey shut in and a fall pending.
static func _read_only(t) -> void:
	var s := _world(0)
	var d := _d(s)
	Tier2Kit.walk(s, 0.5)
	_cast_at(s, "doom", d.brask)
	Tier2Kit.walk(s, 12.0)
	ClarityKit.assert_read_only(t, s, "the Usurper, marched")
	var before := ClarityKit.snapshot(s)
	for k in 3:
		d.tags()
		d.strip_rows()
		d.threats()
		d.threat()
		d.hint_phase()
		d.hint_phases()
		d.stars_stopped()
		d.stars_total()
		d.march_left()
		d.door_left()
		d.vey_shut()
		d.patrol_count()
		d.alibi_now(d.brask.ground_pos)
		d.report()
		d.route_points()
	t.check(ClarityKit.snapshot(s) == before, "the director's reads change nothing")
	t.check(d.witness_log != null and d.ledger != null, "the WitnessLog and the ledger are attached")
	ClarityKit.done(s)


## The collapse rule (t2review A, spec §1.4): Vey shut in the Watch House (Brask fell first) dies with it, a rival death of the felling act's kind.
static func _watch_house_falls(t) -> void:
	var s := _world(0)
	var d := _d(s)
	Tier2Kit.walk(s, 0.5)
	d.ledger.fall(&"brask", &"disgrace", &"trance", true)
	for i in 200:
		Tier2Kit.walk(s, 0.5)
		if d.vey.inside and not d._shown:
			break
	var house := d._building_at(Places.at(&"barracks"))
	var vey := d.vey
	t.check(vey.inside and house != null and d.held_in(vey) == house, "Vey shut in is held in the Watch House")
	house.destroy(house.center(), &"smite")
	d.witness_log._events.append({"id": 990, "kind": &"sky", "key": "x", "at": house.center(), "time": d.witness_log._time, "witnesses": [],
		"victims": [], "factions": {}, "subjects": [], "structures": [house]})
	# a later sign of another kind: the town's panic would name it, but the fall's own act names his death
	d.witness_log._events.append({"id": 991, "kind": &"wonder", "key": "x", "at": house.center(), "time": d.witness_log._time, "witnesses": [],
		"victims": [], "factions": {}, "subjects": [], "structures": []})
	Tier2Kit.run(s, UsurperDirector.GRACE + 1.0)
	t.check(not _alive(vey) and d.collapsed_in(vey) == house, "Vey shut in the Watch House dies with it")
	t.check(d.ledger.out(&"vey") and d.ledger.kind_of(&"vey") == &"sky", "a death of the felling kind (%s)" % d.ledger.kind_of(&"vey"))
	ClarityKit.done(s)


## Fix round 1 (t2review A review, Important 1): the Watch House falls while Vey shows at its door -- nobody is shut in a ruin: Vey stays out of
## doors, seen, and can be stopped.
static func _watch_house_gone(t) -> void:
	var s := _world(0)
	var d := _d(s)
	Tier2Kit.walk(s, 0.5)
	d.ledger.fall(&"brask", &"disgrace", &"trance", true)
	var went_in := false
	for i in 400:
		Tier2Kit.walk(s, 0.5)
		went_in = went_in or d.vey.inside
		if went_in and d._shown and not d.vey.inside:
			break
	var vey := d.vey
	t.check(went_in and d._shown and not vey.inside, "Vey shows at the Watch House door")
	d.watch_house.destroy(d.watch_house.center(), &"smite")
	Tier2Kit.walk(s, UsurperDirector.DOOR_EVERY + UsurperDirector.DOOR_SHOW + 2.0)
	t.check(_alive(vey) and not vey.inside and vey.visible and (s.crowd as Crowd)._field._enemies.has(vey) and d.door_left() == INF,
		"Vey after the Watch House fell stays outside (no showing due)")
	var men_out := true
	for v: Variant in d.men.get(&"vey", []):
		men_out = men_out and (not _alive(v) or not (v as Person).inside)
	t.check(men_out, "and so do his men")
	(s.crowd as Crowd)._field.kill(vey, &"fire")
	Tier2Kit.walk(s, UsurperDirector.GRACE + 1.0)
	t.check(d.ledger.out(&"vey"), "and can be stopped: out of command")
	ClarityKit.done(s)


# --- Tier 2 review, C1: sworn men (spec 3.1) ---

## The night look on a built world (NightRules.apply after the director's setup, as the game does).
static func _night(s: Dictionary) -> void:
	NightRules.apply(s.crowd, Town.Look.NIGHT, [], 1, s.d)


## Every SWORN_SIDES entry, day and night: two sworn men per rival, SWORN_NEAR-SWORN_FAR from him, SWORN_APART apart, inside the night's sight
## (2.25) and seeing him; Vey's SWORN_CLEAR from each of his men; Brask's at the yard's ends, clear of his drill's walk (Ruling V7.1).
static func _sworn_placement(t) -> void:
	var near_ok := true
	var apart_ok := true
	var clear_ok := true
	var sees_ok := true
	var count_ok := true
	var worst := PackedStringArray()
	for side in UsurperDirector.SWORN_SIDES.size():
		for night: bool in [false, true]:
			var s := _world(0, true, side)
			var d := _d(s)
			if night:
				_night(s)
			for k in 2:
				for r: StringName in UsurperLedger.RIVALS:
					var rival := d.holder_of(r) as Person
					var list: Array = d.sworn[r]
					count_ok = count_ok and list.size() == UsurperDirector.SWORN and d.sworn_side == side
					for a: Variant in list:
						var p := a as Person
						var dist := p.ground_pos.distance_to(rival.ground_pos)
						if dist < UsurperDirector.SWORN_NEAR - 0.05 or dist > UsurperDirector.SWORN_FAR + 0.05:
							near_ok = false
							worst.append("%s side %d night %s: %.2f from him" % [r, side, night, dist])
						sees_ok = sees_ok and dist <= 2.25 and d._sworn_sees(p, rival.ground_pos)
						for m: Variant in d.men[r]:
							var gap := (m as Person).ground_pos.distance_to(p.ground_pos)
							if gap < (UsurperDirector.SWORN_CLEAR if r == &"vey" else UsurperDirector.SWORN_YARD_CLEAR) - 0.05:
								clear_ok = false
								worst.append("%s side %d: %.2f from a man" % [r, side, gap])
					if list.size() == 2:
						apart_ok = apart_ok and (list[0] as Person).ground_pos.distance_to((list[1] as Person).ground_pos) >= UsurperDirector.SWORN_APART
				Tier2Kit.walk(s, 6.0)  # and once they have walked to their places
			ClarityKit.done(s)
	t.check(count_ok, "two sworn men per rival, on every SWORN_SIDES entry")
	t.check(near_ok, "every sworn man stands 1.7-2.2 from his rival, day and night (%s)" % ", ".join(worst))
	t.check(apart_ok, "the two sworn men of a rival stand 3.3 or more apart")
	t.check(clear_ok, "Vey's sworn men 1.7 or more from his men; Brask's clear of his drill (%s)" % ", ".join(worst))
	t.check(sees_ok, "every sworn man is inside the night's sight (2.25) of his rival and sees him, day and night")


## A rival killed in a sworn man's sight is replaced: no ledger fall, no accusation; the nearest sworn man takes his place and tag, the other
## joins his men.
static func _sworn_replace(t) -> void:
	var s := _world(0, true)
	var d := _d(s)
	Tier2Kit.walk(s, 1.0)
	var old := d.vey
	var pair: Array = (d.sworn[&"vey"] as Array).duplicate()
	(s.crowd as Crowd)._field.kill(old, &"doom")
	Tier2Kit.walk(s, 1.0)
	t.check(d.replaced(&"vey") and pair.has(d.holder_of(&"vey")) and _alive(d.holder_of(&"vey")), "Vey killed before his sworn men: one of them takes his place")
	t.check(not d.ledger.out(&"vey") and not d.ledger.accused() and d.ledger.kind_of(&"vey") == &"" and d.stars_stopped() == 0,
		"...no ledger fall: Vey is not out, no accusation, no kind recorded")
	t.check((s.banners as Array).has(UsurperDirector.SWORN_BANNER), "...and the town says so (%s)" % UsurperDirector.SWORN_BANNER)
	var other: Variant = pair[0] if pair[1] == d.holder_of(&"vey") else pair[1]
	t.check((d.men[&"vey"] as Array).has(other) and (d.sworn[&"vey"] as Array).is_empty(), "the other sworn man joins his men; none is left sworn")
	var labels := Kit.labels(d)
	t.check(labels.has("IN VEY'S PLACE") and not labels.has("CAPTAIN VEY"), "the replacement carries the tag IN VEY'S PLACE")
	ClarityKit.done(s)


## The replacement walks Vey's beat, or drills Brask's yard.
static func _replacement_duties(t) -> void:
	var s := _world(0, true)
	var d := _d(s)
	Tier2Kit.walk(s, 1.0)
	(s.crowd as Crowd)._field.kill(d.vey, &"doom")
	Tier2Kit.walk(s, 1.0)
	var holder := d.holder_of(&"vey") as Person
	var reached := [false, false]
	Tier2Kit.walk(s, 40.0, func(_dt: float) -> void:
		for i in 2:
			if holder.ground_pos.distance_to(UsurperDirector.VEY_BEAT[i]) <= 0.8:
				reached[i] = true)
	t.check(reached[0] and reached[1], "Vey's replacement walks his beat, end to end")
	ClarityKit.done(s)
	s = _world(0, true)
	d = _d(s)
	Tier2Kit.walk(s, 1.0)
	(s.crowd as Crowd)._field.kill(d.brask, &"doom")
	Tier2Kit.walk(s, 8.0)
	holder = d.holder_of(&"brask") as Person
	t.check(d.replaced(&"brask") and holder.ground_pos.distance_to(d._yard.get_center()) <= 0.8 and Kit.labels(d).has("IN BRASK'S PLACE"),
		"Brask's replacement drills the yard from its centre and carries IN BRASK'S PLACE")
	var men_near := 0
	for i in 60:  # the death frightened his men: they come back to the drill when their fright ends
		men_near = 0
		for m: Variant in d.men[&"brask"]:
			if _alive(m) and (m as Person).ground_pos.distance_to(d._yard.get_center()) <= 2.25 + 0.3:
				men_near += 1
		if men_near >= 6:
			break
		Tier2Kit.walk(s, 0.5)
	t.check(men_near >= 6, "his men come back to the drill round the yard's centre, where he stands (%d of 6)" % men_near)
	ClarityKit.done(s)


## The replacement's fall is judged by the full rules (alibi, same hand); there is one replacement per rival.
static func _replacement_judged(t) -> void:
	var s := _world(0, true)
	var d := _d(s)
	Tier2Kit.walk(s, 1.0)
	(s.crowd as Crowd)._field.kill(d.brask, &"doom")
	Tier2Kit.walk(s, 6.0)
	var holder := d.holder_of(&"brask") as Person
	Tier2Kit.cast(s, "doom", holder.ground_pos)
	Tier2Kit.walk(s, 3.0)
	t.check(not _alive(holder) and d.ledger.out(&"brask") and d.ledger.accused() and d.ledger.accused_why() == &"no_alibi",
		"the replacement killed with no one seeing Oren: out, accused (no_alibi) -- the full rules")
	t.check(d.holder_of(&"brask") == holder, "one replacement per rival: his own sworn man (now one of the men) does not take over again")
	ClarityKit.done(s)
	s = _world(0, true)
	d = _d(s)
	Tier2Kit.walk(s, 1.0)
	d.ledger.fall(&"vey", &"death", &"death", true)
	(s.crowd as Crowd)._field.kill(d.brask, &"doom")
	Tier2Kit.walk(s, 6.0)
	_gather_round_oren(s)
	Tier2Kit.run(s, 0.3)
	Tier2Kit.cast(s, "doom", d.holder_of(&"brask").ground_pos)
	Tier2Kit.walk(s, 3.0)
	t.check(d.ledger.out(&"brask") and d.ledger.accused_why() == &"same_hand", "the replacement taken by the kind that took Vey: the same hand")
	ClarityKit.done(s)


## A rival killed with his sworn men asleep, frightened, lured away or dead is out for good.
static func _unseen_falls(t) -> void:
	var ways := ["asleep", "frightened", "lured away", "dead"]
	for way: String in ways:
		var s := _world(0, true)
		var d := _d(s)
		Tier2Kit.walk(s, 1.0)
		for v: Variant in d.sworn[&"vey"]:
			var p := v as Person
			match way:
				"asleep":
					p.sleep(30.0)
				"frightened":
					p.panic(p.ground_pos + Vector2(0.5, 0.0), 2.0, &"", true, false, true)
				"lured away":
					Kit.arrive(p, Vector2(-10.0, 9.0))
					p.go_duty(Vector2(-10.0, 9.0))
				"dead":
					(s.crowd as Crowd)._field.kill(p, &"fall")
		Tier2Kit.walk(s, 0.5)
		(s.crowd as Crowd)._field.kill(d.vey, &"doom")
		Tier2Kit.walk(s, 3.0)
		t.check(d.ledger.out(&"vey") and not d.replaced(&"vey"), "Vey killed with his sworn men %s: out of command, no replacement" % way)
		ClarityKit.done(s)


## A walkable point inside the walls far out of sight of every man in `men` (at least `far` from each).
static func _far_from(s: Dictionary, men: Array, far := 14.0) -> Vector2:
	var crowd: Crowd = s.crowd
	var best := Vector2.INF
	var best_d := -1.0
	for x in range(-16, 17, 2):
		for y in range(-16, 17, 2):
			var g := Vector2(float(x), float(y))
			if not crowd._grid.walkable(g) or Walls.outside(g):
				continue
			var m := INF
			for v: Variant in men:
				if _alive(v):
					m = minf(m, (v as Person).ground_pos.distance_to(g))
			if m > best_d:
				best_d = m
				best = g
	return best if best_d >= far else Vector2.INF


## Final review I2: what the sworn men saw is looked at while the rival is in the god's hand too. Vey whispered away from his sworn men and led
## out of a gate, or confused past their sight and killed while confused, is out: no replacement -- and the why-not said so before. (A lure
## does not take Vey on his beat: Person.lure() refuses a man on duty who does not answer lures, so a confusion stands for the second hold.)
static func _held_rival_unseen(t) -> void:
	for way: String in ["whispered and led out", "confused and killed"]:
		var s := _world(0, true)
		var d := _d(s)
		Tier2Kit.walk(s, 1.0)
		var vey := d.vey
		var saw := d._sworn_seeing(&"vey", vey.ground_pos).size()
		var far := _far_from(s, d.sworn[&"vey"])
		var held := false
		if way.begins_with("whispered"):
			held = vey.whisper(far, 30.0)
		else:
			vey.confuse(30.0)
			held = vey.mind == Person.Mind.CONFUSED
		Kit.arrive(vey, far)  # walked there in the god's hand
		Tier2Kit.walk(s, 1.0)
		var quiet := d.why_not("doom", vey.ground_pos) != UsurperDirector.SWORN_WHY
		var still := vey.held_by_god()
		if way.begins_with("whispered"):
			Kit.arrive(vey, ClarityKit.outside_point(far))
		else:
			(s.crowd as Crowd)._field.kill(vey, &"doom", vey.ground_pos)
		Tier2Kit.walk(s, 3.0)
		t.check(saw > 0 and held and still and far != Vector2.INF and quiet and d.ledger.out(&"vey") and not d.replaced(&"vey"),
			"Vey %s far from his sworn men: out, no replacement, and the why-not did not warn of them (saw %d, held %s/%s, quiet %s, out %s, replaced %s)"
			% [way, saw, held, still, quiet, d.ledger.out(&"vey"), d.replaced(&"vey")])
		ClarityKit.done(s)


## A disgrace seen by a sworn man is a replacement: Slumber on Brask before his men, his sworn men awake past its circle.
static func _sworn_disgrace(t) -> void:
	var s := _world(0, true)
	var d := _d(s)
	Tier2Kit.walk(s, 1.0)
	var old := d.brask
	_cast_at(s, "slumber", old)
	Tier2Kit.walk(s, 3.0)
	t.check(old.mind == Person.Mind.ASLEEP and d.replaced(&"brask") and not d.ledger.out(&"brask") and not d.ledger.accused(),
		"Brask put to sleep before his men with his sworn men awake: replaced, not out")
	ClarityKit.done(s)


## Why-not: a cast that would fell a rival in a sworn man's sight says HIS SWORN MEN WOULD SEE IT; with them gone it does not.
static func _why_sworn(t) -> void:
	var s := _world(0, true)
	var d := _d(s)
	Tier2Kit.walk(s, 1.0)
	t.check(d.why_not("doom", d.vey.ground_pos) == UsurperDirector.SWORN_WHY, "Doom on Vey before his sworn men: HIS SWORN MEN WOULD SEE IT")
	t.check(d.why_not("slumber", d.brask.ground_pos) == UsurperDirector.SWORN_WHY, "Slumber on Brask before his sworn men: the same")
	t.check(UiTheme.wrap(UsurperDirector.SWORN_WHY, Hud.HINT_W, UiTheme.TEXT_S).size() <= Hud.HINT_LINES
		and UiTheme.wrap(UsurperDirector.SWORN_BANNER, Hud.HINT_W, UiTheme.TEXT_S).size() <= Hud.HINT_LINES, "the sworn words fit the hint plate")
	_unsworn(s)
	t.check(d.why_not("doom", d.vey.ground_pos) != UsurperDirector.SWORN_WHY, "...with them let go it says what the ledger says")
	ClarityKit.done(s)


# --- the council (Tier 2 review, spec 3.2-3.3) ---

static func _of_kind(d: UsurperDirector, kind: StringName) -> Array[Person]:
	var out: Array[Person] = []
	for p in d.councillors:
		if d.kind_of_councillor(p) == kind:
			out.append(p)
	return out


static func _guest_of(d: UsurperDirector, r: StringName) -> Person:
	for p in _of_kind(d, &"guest"):
		if d._guest_of.get(p.get_instance_id(), &"") == r:
			return p
	return null


## Both rivals out of command by the ledger (two kinds, an alibi): Oren is ready (UsurperLedger.ready()).
static func _both_out(d: UsurperDirector) -> void:
	d.ledger.fall(&"vey", &"death", &"death", true)
	d.ledger.fall(&"brask", &"disgrace", &"trance", true)


## Three councillors FOR OREN (the two undecided and Vey's guest).
static func _three_for(d: UsurperDirector) -> Array[Person]:
	var out: Array[Person] = []
	for p in _of_kind(d, &"undecided") + [_guest_of(d, &"vey")]:
		d._win(p)
		out.append(p)
	return out


## A logged sign of `kind`/`key` seen by `who` now (as WitnessLog.event_logged gives it).
static func _seen(d: UsurperDirector, kind: StringName, key: String, who: Array) -> void:
	d._on_event({"id": -1, "kind": kind, "key": key, "at": (who[0] as Person).ground_pos, "time": d.witness_log._time, "witnesses": who,
		"victims": [], "factions": {}, "subjects": [], "structures": []})


static func _tag_of(d: UsurperDirector, p: Person) -> MapTag:
	for m in d.tags():
		if m.who == p:
			return m
	return null


## Six councillors, two of each kind, on every COUNCIL_PLANS entry: the undecided at their market spots 2.4 or more apart, each with an untagged
## stranger 2.0 away (outside a night Doom's 1.6, inside the night's quiet sight 2.25); a guest by each rival's party; the outspoken at home.
static func _council_setup(t) -> void:
	var kinds_ok := true
	var apart_ok := true
	var stranger_ok := true
	var guest_ok := true
	var home_ok := true
	var tags_ok := true
	var worst := PackedStringArray()
	t.check(UsurperDirector.COUNCIL_PLANS.size() >= 3, "three or more vetted council plans")
	for i in UsurperDirector.MARKET_SPOTS.size():
		for j in UsurperDirector.MARKET_SPOTS.size():
			if i < j:
				apart_ok = apart_ok and (UsurperDirector.MARKET_SPOTS[i][0] as Vector2).distance_to(UsurperDirector.MARKET_SPOTS[j][0]) >= 2.4
	for plan in UsurperDirector.COUNCIL_PLANS.size():
		var s := _world(0, false, 0, plan)
		var d := _d(s)
		t.check(d.council_plan == plan, "plan %d drawn" % plan)
		for k in 2:
			kinds_ok = kinds_ok and d.councillors.size() == UsurperDirector.COUNCILLORS and _of_kind(d, &"undecided").size() == 2 \
				and _of_kind(d, &"guest").size() == 2 and _of_kind(d, &"outspoken").size() == 2 and d.strangers.size() == 2
			var und := _of_kind(d, &"undecided")
			if und.size() == 2:
				apart_ok = apart_ok and und[0].ground_pos.distance_to(und[1].ground_pos) >= 2.4
			for i in mini(und.size(), d.strangers.size()):
				var gap := und[i].ground_pos.distance_to(d.strangers[i].ground_pos)
				if gap <= 1.6 or gap > 2.25:
					stranger_ok = false
					worst.append("plan %d: stranger %.2f" % [plan, gap])
				stranger_ok = stranger_ok and _tag_of(d, d.strangers[i]) == null
			var gv := _guest_of(d, &"vey")
			var gb := _guest_of(d, &"brask")
			guest_ok = guest_ok and gv != null and gb != null and d._near_party(&"vey", gv.ground_pos) and d._near_party(&"brask", gb.ground_pos) \
				and absf(gb.ground_pos.distance_to(d.brask.ground_pos) - UsurperDirector.GUEST_OFF) < 0.4
			for p in _of_kind(d, &"outspoken"):
				var home := false
				for h: Vector2 in UsurperDirector.HOMES:
					home = home or p.ground_pos.distance_to(d._walkable(h)) <= 0.8
				home_ok = home_ok and home and not d.crowd._grid.path(d._cells_at, p.ground_pos).is_empty()
			for p in d.councillors:
				var m := _tag_of(d, p)
				tags_ok = tags_ok and m != null and m.label == "COUNCILLOR" and m.color == LegendPanel.NOT_YET
			Tier2Kit.walk(s, 4.0)  # and once they have walked to their places
		ClarityKit.done(s)
	t.check(kinds_ok, "six councillors (two undecided, two guests, two outspoken) and two strangers, on every plan")
	t.check(apart_ok, "the undecided stand 2.4 or more apart (every pair of market spots too)")
	t.check(stranger_ok, "each undecided has an untagged stranger outside a night Doom (1.6) and inside the night's sight (2.25) (%s)" % ", ".join(worst))
	t.check(guest_ok, "a guest by each rival's party, Brask's 2.6 from him")
	t.check(home_ok, "the outspoken stand at their homes' doors, with a road to the cells")
	t.check(tags_ok, "every councillor is tagged COUNCILLOR (grey)")
	var s := _world(0)
	var d := _d(s)
	var votes := d.strip_rows().filter(func(row: Dictionary) -> bool: return String(row.label) == "The council votes")
	var free := d.strip_rows().filter(func(row: Dictionary) -> bool: return String(row.label) == "Councillors 6 free - 3 needed")
	t.check(votes.size() == 1 and absf(float(votes[0]["in"]) - UsurperDirector.VOTE_AT) < 1.0 and free.size() == 1,
		"the strip counts the vote down from 0:00 and names the free councillors")
	var th := d.threats().filter(func(x: Dictionary) -> bool: return x.id == &"council")
	t.check(th.size() == 1 and String(th[0].title) == "THE COUNCIL NAMES ANOTHER", "the failed vote is a loss warning from 0:00")
	ClarityKit.done(s)


## An undecided who sees a wonder (a body) is FOR OREN; a fear wins nobody; nor does a wonder seen while he is frightened.
static func _wonder_wins(t) -> void:
	var s := _world(0)
	var d := _d(s)
	Tier2Kit.walk(s, 0.5)
	var und := _of_kind(d, &"undecided")
	var u := und[0]
	_cast_at(s, "doom", d.strangers[0])
	Tier2Kit.walk(s, 3.0)
	t.check(not _alive(d.strangers[0]) and d.supporters().has(u), "the undecided sees his stranger die (a wonder): FOR OREN")
	for i in 60:  # (the fright may have sent him into a house for a while: the shelters' own rule)
		if not u.inside:
			break
		Tier2Kit.walk(s, 0.5)
	var m := _tag_of(d, u)
	t.check(m != null and m.label == "FOR OREN" and m.color == LegendPanel.TARGET, "...tagged FOR OREN (gold) out of doors")
	var u2 := und[1]
	_seen(d, &"madness", "madness", [u2])
	Tier2Kit.run(s, 0.5)
	t.check(not d.supporters().has(u2), "a fear seen wins nobody")
	u2.panic(u2.ground_pos + Vector2(0.6, 0.0), 2.0, &"", true, false, true)
	Tier2Kit.run(s, 0.5)
	_seen(d, &"wonder", "wisp", [u2])
	Tier2Kit.run(s, 0.5)
	t.check(not d.supporters().has(u2), "a wonder seen while he is frightened wins nobody")
	for i in 60:
		Tier2Kit.walk(s, 0.5)
		if not u2.mind in UsurperDirector.FEAR_MINDS:
			break
	Tier2Kit.walk(s, 0.5)
	_seen(d, &"wonder", "wisp", [u2])
	Tier2Kit.run(s, 0.5)
	t.check(d.supporters().has(u2), "...and one seen once his fear has passed does")
	ClarityKit.done(s)


## A guest frightened within GUEST_TURN of his rival's party turns FOR OREN when his fear ends; one frightened far from it does not.
static func _guest_turns(t) -> void:
	var s := _world(0)
	var d := _d(s)
	Tier2Kit.walk(s, 0.5)
	var g := _guest_of(d, &"vey")
	t.check(d._near_party(&"vey", g.ground_pos), "Vey's guest stands within 4.0 of Vey's party")
	g.panic(g.ground_pos + Vector2(0.6, 0.0), 2.0, &"", true, false, true)
	Tier2Kit.run(s, 0.5)
	t.check(not d.supporters().has(g), "...not won while he runs")
	var turned := false
	for i in 60:
		Tier2Kit.walk(s, 0.5)
		if d.supporters().has(g):
			turned = true
			break
	t.check(turned and not g.mind in UsurperDirector.FEAR_MINDS, "...and FOR OREN when his fear ends")
	var b := _guest_of(d, &"brask")
	Kit.arrive(b, d._walkable(Vector2(-10.0, 9.0)))
	b.panic(b.ground_pos + Vector2(0.6, 0.0), 2.0, &"", true, false, true)
	Tier2Kit.run(s, 0.5)
	for i in 40:
		Tier2Kit.walk(s, 0.5)
	t.check(not d.supporters().has(b), "a guest frightened far from his rival's party is not won")
	ClarityKit.done(s)


## A guest whose rival is out of command is won by a wonder, as an undecided is; while his rival commands a wonder does not win him.
static func _guest_rival_out(t) -> void:
	var s := _world(0)
	var d := _d(s)
	Tier2Kit.walk(s, 0.5)
	var gv := _guest_of(d, &"vey")
	var gb := _guest_of(d, &"brask")
	_seen(d, &"wonder", "wisp", [gb])
	Tier2Kit.run(s, 0.5)
	t.check(not d.supporters().has(gb), "a wonder before Brask's guest, Brask in command: not won")
	d.ledger.fall(&"vey", &"death", &"death", true)
	Tier2Kit.run(s, 0.5)
	_seen(d, &"wonder", "wisp", [gv])
	Tier2Kit.run(s, 0.5)
	t.check(d.supporters().has(gv), "Vey out of command: a wonder wins Vey's guest")
	ClarityKit.done(s)


## The arrests at 60 and 120: two watchmen seize an outspoken councillor and march him to the cells, a countdown tag on him; broken with him
## alive he is FOR OREN; reached, he is jailed (held in the Watch House) and out of the vote.
static func _arrests(t) -> void:
	var s := _world(0)
	var d := _d(s)
	Tier2Kit.run(s, UsurperDirector.ARREST_AT[0] - 0.5)
	var a: Dictionary = d.arrests[0]
	t.check(a.state == &"wait" and d.arrest_left(a) < 1.0, "the first arrest is due at 60")
	Tier2Kit.walk(s, 1.0)
	var who := a.who as Person
	t.check(a.state == &"seize" and (a.wardens as Array).size() == 2 and d.kind_of_councillor(who) == &"outspoken",
		"at 60 two watchmen come for an outspoken councillor")
	var marched := false
	for i in 80:
		Tier2Kit.walk(s, 0.5)
		if a.state == &"march":
			marched = true
			break
	var m := _tag_of(d, who)
	t.check(marched and m != null and m.label.begins_with("TO THE CELLS ") and m.edge, "they march him: TO THE CELLS m:ss, pointed at")
	var rows := d.strip_rows().filter(func(row: Dictionary) -> bool: return String(row.label) == "A councillor reaches the cells")
	t.check(rows.size() == 1 and float(rows[0]["in"]) > 5.0 and float(rows[0]["in"]) < 70.0, "the strip counts his march down (%.1f)" %
		(float(rows[0]["in"]) if rows.size() == 1 else -1.0))
	for w: Variant in (a.wardens as Array).duplicate():
		if _alive(w):
			(s.crowd as Crowd)._field.kill(w as Person, &"doom")
	Tier2Kit.walk(s, 1.0)
	t.check(_alive(who) and a.state == &"done" and d.supporters().has(who) and not d.jailed(who), "the march broken with him alive: FOR OREN")
	Tier2Kit.run(s, UsurperDirector.ARREST_AT[1] - d._night - 0.5)
	var b: Dictionary = d.arrests[1]
	Tier2Kit.walk(s, 1.0)
	var second := b.who as Person
	t.check((b.state == &"seize" or b.state == &"march") and second != who, "at 120 the other outspoken councillor is seized")
	var jailed := false
	for i in 200:
		Tier2Kit.walk(s, 0.5)
		if d.jailed(second):
			jailed = true
			break
	var house := d._building_at(Places.at(&"barracks"))
	t.check(jailed and second.inside and d.held_in(second) == house and not d.supporters().has(second) and d.free_councillors() == 5,
		"reaching the cells he is jailed, held in the Watch House, out of the vote (%s at %.0f s)" % [jailed, d._night])
	ClarityKit.done(s)


## Fewer than three free councillors loses at once ("council"); at three free their tags read DO NOT KILL (red).
static func _too_few(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var r: Rules = s.rules
	Tier2Kit.walk(s, 0.5)
	for i in 3:
		(s.crowd as Crowd)._field.kill(d.councillors[i], &"doom")
	Tier2Kit.walk(s, 0.5)
	t.check(d.free_councillors() == 3 and not r.finished, "three free councillors: the night goes on")
	var red := true
	for p in d.councillors:
		if _alive(p):
			var m := _tag_of(d, p)
			red = red and m != null and m.label.ends_with(" - DO NOT KILL") and m.color == LegendPanel.DANGER
	t.check(red, "...and their tags read DO NOT KILL (red)")
	t.check(d.strip_rows().any(func(row: Dictionary) -> bool: return String(row.label) == "Councillors 3 free - 3 needed"), "the strip names three free")
	(s.crowd as Crowd)._field.kill(d.councillors[3], &"doom")
	Tier2Kit.walk(s, 0.5)
	t.check(r.finished and not r.won and r.over_reason == "council", "fewer than three free: lost at once, the council (%s)" % r.over_reason)
	ClarityKit.done(s)


## The early call: both rivals out with Oren free and three supporters, Oren walks to the council at once; the vote 10 s after he arrives wins.
## The stars stay below three until it passes.
static func _early_call(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var r: Rules = s.rules
	Tier2Kit.walk(s, 0.5)
	_both_out(d)
	Tier2Kit.walk(s, 0.5)
	t.check(not d.council_called() and d.stars_stopped() == 2 and d.stars_total() == 3, "both out: two stars of three, no council yet")
	_three_for(d)
	Tier2Kit.walk(s, 0.5)
	t.check(d.council_called() and d._night < UsurperDirector.CALL_AT, "three supporters: the council is called at once (%.0f s)" % d._night)
	var arrived := [-1.0]
	var gathered := [-1.0]
	var seated := [-1.0]
	Tier2Kit.walk(s, 90.0, func(_dt: float) -> void:
		if float(arrived[0]) < 0.0 and d._at_council():
			arrived[0] = d._night
		if float(gathered[0]) < 0.0 and d.vote_passes():
			gathered[0] = d._night
		if float(seated[0]) < 0.0 and d.seated():
			seated[0] = d._night)
	t.check(float(arrived[0]) > 0.0 and float(gathered[0]) >= float(arrived[0]),
		"Oren reaches the council's place (%.1f s), his three gather about him (%.1f s)" % [float(arrived[0]), float(gathered[0])])
	t.check(float(seated[0]) > 0.0 and absf(float(seated[0]) - float(gathered[0]) - UsurperDirector.VOTE_HOLD) < 1.0,
		"the vote is held 10 s after the council gathers (%.1f -> %.1f)" % [float(gathered[0]), float(seated[0])])
	t.check(r.finished and r.won and d.stars_stopped() == 3, "the vote passes: OREN IS NAMED CAPTAIN, the night is won")
	ClarityKit.done(s)


## An early vote that fails does not lose: the council waits for 4:00, where it is judged once more.
static func _early_fail_waits(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var r: Rules = s.rules
	Tier2Kit.walk(s, 0.5)
	_both_out(d)
	var three := _three_for(d)
	var gone := [false]
	Tier2Kit.walk(s, 90.0, func(_dt: float) -> void:
		if not bool(gone[0]) and d._vote_due >= 0.0 and d._night >= d._vote_due - 0.3:
			d._for.erase(three[0].get_instance_id())  # one turns away just before the vote
			gone[0] = true)
	t.check(bool(gone[0]) and d._early_tried and not d.seated() and not r.finished, "the early vote fails with two supporters: no loss, the night goes on")
	d._for[three[0].get_instance_id()] = true
	Kit.arrive(three[0], d.oren.ground_pos + Vector2(1.0, 0.0))
	Tier2Kit.run(s, UsurperDirector.VOTE_AT - d._night - 1.0)
	t.check(not r.finished, "...it waits for 4:00")
	Tier2Kit.run(s, 2.0)
	t.check(r.finished and r.won and d.seated(), "at 4:00 the vote is judged again and passes")
	ClarityKit.done(s)


## Oren waits at COUNCIL_WAIT, OREN_APART or more from any rival in command all the way, until both are out; then he goes to the door. On
## every layout (every beat is on the north wall: his way down crosses by Vey's beat only while Vey stands at its far end).
static func _oren_waits(t) -> void:
	var worst := INF
	var waited := true
	var door := true
	for layout in UsurperDirector.LAYOUTS.size():
		var s := _world(layout)
		var d := _d(s)
		d._called = true  # the council called while both rivals command
		var least := [INF]
		Tier2Kit.walk(s, 100.0, func(_dt: float) -> void:
			for rv: StringName in UsurperLedger.RIVALS:
				if not d.ledger.out(rv) and _alive(d.holder_of(rv)):
					least[0] = minf(float(least[0]), d.oren.ground_pos.distance_to((d.holder_of(rv) as Person).ground_pos)))
		worst = minf(worst, float(least[0]))
		waited = waited and d.oren.ground_pos.distance_to(d._walkable(UsurperDirector.COUNCIL_WAIT)) <= 1.2
		_both_out(d)
		Tier2Kit.walk(s, 20.0)
		door = door and d.oren.ground_pos.distance_to(d._council_at) <= UsurperDirector.COUNCIL_R
		ClarityKit.done(s)
	t.check(worst >= UsurperDirector.OREN_APART, "Oren keeps 5 or more from every rival in command on his way to the council (least %.2f)" % worst)
	t.check(waited, "...and waits at COUNCIL_WAIT while they command, on every layout")
	t.check(door, "both out: he walks on to the council's place at the door")
	# COUNCIL_WAIT's own numbers (spec 3.2)
	var s := _world(0)
	var d := _d(s)
	var w := d._walkable(UsurperDirector.COUNCIL_WAIT)
	var yard := d._yard.grow(0.5)
	var vey_reach := minf(_seg(w, UsurperDirector.VEY_BEAT[0], UsurperDirector.VEY_BEAT[1]), _seg(w, UsurperDirector.VEY_BEAT[1], d._cells_at))
	t.check(_rect(w, yard) >= 5.0 and vey_reach >= 5.0 and w.distance_to(d._cells_at) >= 5.0, "COUNCIL_WAIT is 5 or more from the yard, Vey's beat and the door")
	t.check(d.road_len(w, d._council_at) / Person.PANIC_SPEED <= 8.0, "...and 8 s or less from the door at a run (%.1f)" % (d.road_len(w, d._council_at) / Person.PANIC_SPEED))
	ClarityKit.done(s)


## An accused (and so marched) Oren is not seated: both rivals out, three supporters, the accusation stands at 4:00 -- the vote fails.
static func _not_seated(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var r: Rules = s.rules
	Tier2Kit.walk(s, 0.5)
	_three_for(d)
	d.ledger.fall(&"vey", &"death", &"sky", true)
	d.ledger.fall(&"brask", &"death", &"sky", true)  # the same hand twice: accused
	Tier2Kit.walk(s, 1.0)
	t.check(d.ledger.accused() and not d.council_called() and not d.vote_passes(), "accused: no early call, the vote would fail")
	Tier2Kit.run(s, UsurperDirector.VOTE_AT - d._night + 1.0)
	t.check(not d.seated() and not r.won, "an accused Oren is not seated (%s)" % r.over_reason)
	ClarityKit.done(s)


## The council resists Madness (user decision 2026-12-10, Ruling V7.23): a Madness Bloom cast among Oren, a councillor and two bystanders takes
## the bystanders and never Oren or the councillor -- not the cast, not its spread from the maddened beside them, not an afflict() of its own.
static func _council_resists_madness(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var at := d._walkable(TownLayout.MARKET_SQUARE.get_center())
	var c: Person = d.councillors[0]
	var mine: Array = d._everyone() + d.councillors + [d.oren]
	var by: Array[Person] = []
	for p in (s.crowd as Crowd).citizens:
		if by.size() < 2 and _alive(p) and not p.inside and not mine.has(p) and float(MadnessManager.RESISTANCE.get(MadnessManager.kind_of(p), 0.0)) == 0.0:
			by.append(p)
	Kit.arrive(by[0], at + Vector2(0.3, 0.0))
	Kit.arrive(by[1], at + Vector2(-0.3, 0.0))
	Kit.arrive(c, at + Vector2(0.0, 0.4))
	Kit.arrive(d.oren, at + Vector2(0.0, -0.4))
	Tier2Kit.cast(s, "madness", at)
	Tier2Kit.run(s, 0.5)
	var mad := func(p: Person) -> bool: return p.statuses.has(MadnessManager.STATUS)
	t.check(mad.call(by[0]) and mad.call(by[1]), "a Bloom among the council takes the bystanders")
	t.check(not mad.call(c) and not mad.call(d.oren), "...never the councillor or Oren in its circle")
	Tier2Kit.run(s, 12.0)
	t.check(not mad.call(c) and not mad.call(d.oren), "...nor its spread from the maddened beside them, 12 s on")
	t.check(not (s.crowd as Crowd).madness.afflict(c, 0.5) and not (s.crowd as Crowd).madness.afflict(d.oren, 0.5)
		and c.madness_proof and d.oren.madness_proof, "...and no madness can be laid on them at all (madness_proof)")
	ClarityKit.done(s)


## Madmen pass over the council (Ruling V7.24): a madman's frenzy next to Oren (nearer) and a bystander goes for the bystander; Oren is not struck.
static func _madmen_pass_over(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var at := d._walkable(TownLayout.MARKET_SQUARE.get_center())
	var mine: Array = d._everyone() + d.councillors + [d.oren]
	var two: Array[Person] = []
	for p in (s.crowd as Crowd).citizens:
		if two.size() < 2 and _alive(p) and not p.inside and not mine.has(p):
			two.append(p)
	var madman := two[0]
	var by := two[1]
	var n := 0
	for p in (s.crowd as Crowd).citizens + (s.crowd as Crowd).soldiers:
		if p != madman and p != by and p != d.oren and _alive(p):
			Kit.arrive(p, Vector2(-27.0 + float(n % 20) * 0.3, -27.0 + float(n / 20) * 0.3))  # everyone else far off, out of the madman's sight
			n += 1
	Kit.arrive(madman, at)
	Kit.arrive(d.oren, at + Vector2(0.4, 0.0))
	Kit.arrive(by, at + Vector2(-1.0, 0.0))
	var hp: float = d.oren.health
	madman.fight(null, 10.0, MadnessManager.ATTACK_DAMAGE, Person.FightRule.ANYONE, Person.FIGHT_SIGHT, &"madness")
	var went_by := false
	var went_oren := false
	for k in 30:
		madman.tick(0.1)
		went_by = went_by or madman.fight_target == by
		went_oren = went_oren or madman.fight_target == d.oren
	t.check(went_by and not went_oren, "a madman beside Oren (nearer) and a bystander goes for the bystander, never Oren (by %s, Oren %s)" % [went_by, went_oren])
	t.check(is_equal_approx(d.oren.health, hp), "...and never strikes Oren (health %.2f of %.2f)" % [d.oren.health, hp])
	ClarityKit.done(s)


## Oren never leaves the walls (Ruling V7.30): sent fleeing for the nearest gate from 2.5 inside the wall, or panicked by a fright behind him there, he
## runs but never past the gate -- 30 s on he is inside the walls and the night is not lost on "oren".
static func _oren_kept_inside(t) -> void:
	for how in ["flee", "panic"]:
		var s := _world(0)
		var d := _d(s)
		var exit: Vector2 = d.oren.grid.nearest_exit(d.oren.ground_pos)
		var mid := d._walkable(TownLayout.MARKET_SQUARE.get_center())
		var wall := exit
		while Walls.outside(wall) and wall.distance_to(mid) > 1.0:
			wall += (mid - exit).normalized() * 0.25
		var near := d._walkable(wall + (mid - exit).normalized() * 2.5)
		Kit.arrive(d.oren, near)
		t.check(not Walls.outside(d.oren.ground_pos), "(the test's Oren starts inside the walls: %s)" % d.oren.ground_pos)
		if how == "flee":
			d.oren.flee()
		else:
			d.oren.panic(near + (mid - exit).normalized() * 1.0, 2.0)
		var out := false
		for k in 120:
			Tier2Kit.walk(s, 0.25)
			out = out or (MissionDirector._alive(d.oren) and not d.oren.inside and Walls.outside(d.oren.ground_pos))
		t.check(not out and MissionDirector._alive(d.oren), "a %s Oren 2.5 inside a gate never runs past it (out %s)" % [how, out])
		t.check(not d._lost.has(&"oren"), "...and the night is not lost on Oren (%s)" % how)
		t.check(d.oren.mind != Person.Mind.FLEE, "...nor left standing at the gate in flight (%s; mind %d)" % [how, d.oren.mind])
		ClarityKit.done(s)


## The crossing is watched every look (Ruling V7.5, Tier 2 review fix round 1): Oren starts across with Vey at the far end of his beat; Vey,
## frightened off it, is then held on the crossing's far end ahead of him -- Oren never comes within OREN_APART of him, and goes back to
## COUNCIL_HOLD to wait.
static func _cross_watched(t) -> void:
	var s := _world(0)
	var d := _d(s)
	d._called = true  # the council called while both rivals command
	var hold := d._walkable(UsurperDirector.COUNCIL_HOLD)
	var far: Vector2 = d._walkable(UsurperDirector.CROSS_WAY[UsurperDirector.CROSS_WAY.size() - 1])
	var vey := d.holder_of(&"vey") as Person
	var pinned := [false]
	var least := [INF]
	Tier2Kit.walk(s, 120.0, func(_dt: float) -> void:
		if not bool(pinned[0]):
			var across: bool = d._route.size() > 2 and d._route[0] != hold and d.oren.ground_pos.distance_to(hold) > 0.3
			var gap := d.oren.ground_pos.distance_to(far)
			if across and gap >= 7.0 and gap <= 8.0:
				pinned[0] = true
		if bool(pinned[0]) and MissionDirector._alive(vey) and not d.ledger.out(&"vey"):
			Kit.arrive(vey, far)  # frightened off his beat, he stands on the crossing ahead of Oren
			least[0] = minf(float(least[0]), d.oren.ground_pos.distance_to(vey.ground_pos)))
	t.check(bool(pinned[0]), "(Oren started across with Vey in command)")
	t.check(float(least[0]) >= UsurperDirector.OREN_APART, "a rival met on the crossing: Oren never comes within OREN_APART of him (least %.2f)" % float(least[0]))
	t.check(d.oren.ground_pos.distance_to(hold) <= 1.5, "...he goes back to COUNCIL_HOLD and waits there (%.2f from it)" % d.oren.ground_pos.distance_to(hold))
	ClarityKit.done(s)


## The loss warning always counts to VOTE_AT (Tier 2 review fix round 1): an early vote that would fail never loses, so the council's loss
## threat never counts to it -- support breaks during the early vote's hold and the threat still reads VOTE_AT.
static func _early_loss_at_four(t) -> void:
	var s := _world(0)
	var d := _d(s)
	Tier2Kit.walk(s, 0.5)
	_both_out(d)
	var three := _three_for(d)
	var broke := [false]
	var eta := [INF]
	var want := [-1.0]
	Tier2Kit.walk(s, 90.0, func(_dt: float) -> void:
		if not bool(broke[0]) and d._vote_due >= 0.0 and not d._early_tried and d._night < d._vote_due - 3.0:
			d._for.erase(three[0].get_instance_id())  # one turns away during the hold
			broke[0] = true
			want[0] = UsurperDirector.VOTE_AT - d._night
			for th: Dictionary in d.threats():
				if th.id == &"council":
					eta[0] = float(th.eta))
	t.check(bool(broke[0]), "(the early vote was due and support broke during its hold)")
	t.check(absf(float(eta[0]) - float(want[0])) < 0.5, "the council's loss threat counts to VOTE_AT, not the early vote (eta %.1f, VOTE_AT in %.1f)" % [float(eta[0]), float(want[0])])
	ClarityKit.done(s)


## Vey's dwell at the south end of his beat ends while Oren is on the crossing (Ruling V7.5, fix round 2): Oren at the corner, or just past
## COUNCIL_HOLD, as Vey sets off north on his real beat -- Oren never comes within OREN_APART of him over the walk (turned back to the hold
## or kept on, whichever road stays clear of the beat).
static func _dwell_ends_mid_cross(t) -> void:
	var worst := INF
	var where := ""
	var north := true
	var cw: Array = UsurperDirector.CROSS_WAY
	for f in [1.0, 1.5, 2.0, 2.5, 3.0]:  # on the crossing: CROSS_WAY[1], half way to [2] (the corner), the corner, ...
		for left in [0.25, 1.5]:
			var s := _world(0)
			var d := _d(s)
			d._called = true
			Tier2Kit.walk(s, 0.5)
			var vey := d.holder_of(&"vey") as Person
			Kit.arrive(vey, UsurperDirector.VEY_BEAT[1])
			d._vey_to = 1
			d._vey_dwell = UsurperDirector.VEY_DWELL - left  # `left` seconds of his dwell to come
			var k0 := int(floor(f))
			var at := d._walkable((cw[k0] as Vector2).lerp(cw[mini(k0 + 1, cw.size() - 1)], f - float(k0)))
			Kit.arrive(d.oren, at)
			var route: Array[Vector2] = []
			for k in range(k0 + 1, cw.size()):
				route.append(d._walkable(cw[k]))
			route.append(d._walkable(UsurperDirector.COUNCIL_WAIT))
			d._route = route
			d._route_for = "%s|%s|%s" % [d.ledger.out(&"vey"), d.ledger.out(&"brask"), d._shut]
			var least := [INF]
			var went := [false]
			Tier2Kit.walk(s, 25.0, func(_dt: float) -> void:
				if MissionDirector._alive(vey) and not d.ledger.out(&"vey"):
					least[0] = minf(float(least[0]), d.oren.ground_pos.distance_to(vey.ground_pos))
					went[0] = bool(went[0]) or vey.ground_pos.y < UsurperDirector.VEY_BEAT[1].y - 2.0)
			north = north and bool(went[0])
			if float(least[0]) < worst:
				worst = float(least[0])
				where = "%.1f along, %.2f s left" % [f, left]
			ClarityKit.done(s)
	t.check(north, "(each time Vey's dwell ended and he walked his beat north)")
	t.check(worst >= UsurperDirector.OREN_APART, "Vey's dwell ends with Oren on the crossing: he never comes within OREN_APART (least %.2f, %s)" % [worst, where])
