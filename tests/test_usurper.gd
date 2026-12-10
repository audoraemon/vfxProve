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
	_sworn_disgrace(t)
	_why_sworn(t)
	Person.frame_no = -1


## A Usurper world on layout `layout` (UsurperDirector.LAYOUTS[layout], forced through NightVariety.fixed: S15), its SWORN_SIDES entry `side`.
## The sworn men (Tier 2 review) are let go unless `sworn`: the tests of the older rules see every fall reach the ledger, as before.
static func _world(layout := 0, sworn := false, side := 0) -> Dictionary:
	var v := NightVariety.fixed([layout, side])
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
	t.check(m.win_title == "THE KINGMAKER" and m.lose_titles == {"oren": "OREN IS DEAD", "cells": "OREN IS TAKEN TO THE CELLS"},
		"its results titles: the Kingmaker; Oren dead; Oren taken to the cells")
	var objs: Array[Objective] = m.make_objectives.call()
	t.check(objs.size() == 4 and objs[0] is StarsObjective and objs[1] is EventObjective and (objs[1] as EventObjective).event_id == "oren"
		and objs[2] is EventObjective and (objs[2] as EventObjective).event_id == "cells" and objs[3] is ClockObjective,
		"its objectives: both rivals, then the two deadlines, then dawn (a win and a loss in one step is a win)")
	t.check(not UsurperDirector.DAY_ONLY and not MissionBook.day_only("usurper"), "the Usurper plays both looks")
	t.check(MissionNeeds.of("usurper") == PackedStringArray(["temple", "barracks", "barracks_yard"]), "its needs row: the Temple, the barracks and its yard")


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
	t.check(d.stars_total() == 2 and d.stars_stopped() == 0, "no rival is out at 0:00")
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
	var rows := d.strip_rows()
	t.check(rows.size() == 1 and String(rows[0].label) == "Oren reaches the cells" and absf(float(rows[0]["in"]) - left) < 0.01, "the strip counts the march down")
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
	t.check(r.finished and r.won, "both rivals out and Oren free: the night is won")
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
	Tier2Kit.run(s, 329.0)
	t.check(not r.finished, "nothing ends before dawn")
	Tier2Kit.run(s, 3.0)
	t.check(r.finished and not r.won and r.over_reason == "dawn", "doing nothing: lost at dawn (%s)" % r.over_reason)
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
