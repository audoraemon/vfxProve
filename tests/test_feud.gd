extends RefCounted
## The Feud's world (Tier 2 plan 2, task 2B): three patrols of two watchmen and two wardens on three of the vetted beats, the acts read from
## the people (blamed, attack, shame) through the WitnessLog, the grudge, the Truce Captains and the Concord, the Suspicion latch, and every
## read of the director only reads. FeudLedger's own rules are tests/test_feud_rules.gd's.

const ClarityKit := preload("res://tests/clarity_kit.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
const Tier2Kit := preload("res://tests/tier2_kit.gd")


static func run(t) -> void:
	_def(t)
	_setup(t)
	_layouts(t)
	_doom_warden(t)
	_unblamed(t)
	_living_victim(t)
	_partner_blind(t)
	_smite_ember(t)
	_same_kind(t)
	_two_beats(t)
	_post_fire(t)
	_destruction(t)
	_shame_and_attack(t)
	_captains(t)
	_known(t)
	_do_nothing(t)
	_held_away(t)
	_win_first(t)
	_toll(t)
	_why_not(t)
	_read_only(t)
	Person.frame_no = -1


## A Feud world on layout `layout` (FeudDirector.LAYOUTS[layout], forced through NightVariety.fixed: S15). `march` false holds the patrols.
static func _world(layout := 0, march := true, captains := false) -> Dictionary:
	var v := NightVariety.fixed([layout])
	var s := ClarityKit.world(MissionBook.feud(), null, func(d: MissionDirector, _r: Rules) -> void: (d as FeudDirector).variety = v)
	(s.d as FeudDirector).marching = march
	(s.d as FeudDirector).captains_act = captains
	return s


static func _d(s: Dictionary) -> FeudDirector:
	return s.d as FeudDirector


static func _alive(v: Variant) -> bool:
	return is_instance_valid(v) and (v as Person).is_alive()


## Man `k` of district `i`'s column (0 watch, 1 warden, 2 watch, 3 warden).
static func _man(d: FeudDirector, i: int, k: int) -> Person:
	return d._column(i)[k] as Person


## The patrols calm after a loud cast (the survivors run, then come back): let them, then put every living man back on his slot, so the next
## cast finds the column as it was.
static func _settle(s: Dictionary) -> void:
	var d := _d(s)
	Tier2Kit.walk(s, 12.0)
	for i in d.patrols.size():
		var col := d._column(i)
		for k in 4:
			if _alive(col[k]):
				var m := col[k] as Person
				m.go_duty(d.slot(i, k))
				Kit.arrive(m, d.slot(i, k))


static func _def(t) -> void:
	var m := MissionBook.feud()
	t.check(m.id == MissionBook.FEUD and m.tier == 2 and m.slots == 4 and is_equal_approx(m.clock, 330.0) and m.lantern == LanternWatch.KIND_WATCH
		and m.director == FeudDirector and FeudDirector.DAY_ONLY and MissionBook.day_only("feud"), "the def: Tier 2, four slots, 5:30, the watch Lantern, day only")
	t.check(m.win_title == "THE PUPPET MASTER" and m.lose_titles == {"concord": "THE CONCORD IS SIGNED"}, "the results titles")
	var o := m.objectives()
	t.check(o.size() == 3 and o[0] is StarsObjective and o[1] is EventObjective and (o[1] as EventObjective).event_id == "concord"
		and o[1].reason == "concord" and o[2] is ClockObjective and o[2].reason == "dawn", "objectives in order: brawls, the Concord, dawn (S3)")
	var unseen := false
	for b in m.bonuses():
		unseen = unseen or b is UnseenObjective
	t.check(not unseen, "no Unseen mark: the Feud wants to be seen")
	t.check(MissionNeeds.TABLE.has("feud") and Places.can_host("feud", City.by_id(&"aldermere")), "Aldermere hosts it")


static func _setup(t) -> void:
	var s := _world(0)
	var d := _d(s)
	t.check(d.patrols.size() == 3 and d.captains.size() == 2 and d.ledger != null and d.witness_log != null, "three patrols, two captains, a ledger and a log")
	var ok := true
	var apart := true
	var partner := true
	var nearest := true
	var far_sight := true
	for i in 3:
		var p: Dictionary = d.patrols[i]
		ok = ok and (p.watch as Array).size() == 2 and (p.wardens as Array).size() == 2
		var col := d._column(i)
		for k in 4:
			var m := col[k] as Person
			ok = ok and _alive(m) and d.side_of(m) == (FeudDirector.WARDENS if k % 2 == 1 else FeudDirector.WATCH) and m.side == d.side_of(m)
			far_sight = far_sight and m.watch_far
			var mate := col[(k + 2) % 4] as Person
			partner = partner and absf(m.ground_pos.distance_to(mate.ground_pos) - 2.6) <= 0.05
			var other := minf(m.ground_pos.distance_to((col[(k + 1) % 4] as Person).ground_pos), m.ground_pos.distance_to((col[(k + 3) % 4] as Person).ground_pos))
			nearest = nearest and other < m.ground_pos.distance_to(mate.ground_pos)
		for j in range(i + 1, 3):
			for a in d._column(i):
				for b in d._column(j):
					apart = apart and (a as Person).ground_pos.distance_to((b as Person).ground_pos) >= 2.4
	t.check(ok and far_sight, "each patrol: two watchmen and two wardens, their sides set, all on watch (watch_far)")
	t.check(apart, "no man of one patrol within 2.4 u of another patrol's")
	t.check(partner, "same-side partners stand 2.6 apart")
	t.check(nearest, "each man's nearest other-side man is nearer than his partner")
	var beats := PackedInt32Array()
	for i in 3:
		beats.append(int(d.patrols[i].beat))
	t.check(FeudDirector.LAYOUTS[0] == Array(beats), "the three patrols walk three of the five beats (%s)" % [beats])
	t.check(d.captains[0] != null and d.captains[1] != null and d.captains_at_hall() and d.hall != null, "both captains wait at the Hall")
	t.check(d.stars_total() == 2 and d.stars_stopped() == 0 and is_equal_approx(d.concord_left(), FeudDirector.CONCORD_AT), "two brawls to win; the Concord counts down from 4:30")
	var tl: Array = d.timeline.upcoming(4)
	t.check(not tl.is_empty() and String(tl[0].id) == "concord", "the strip shows the Concord")
	var labels := Kit.labels(d)
	var grudge := false
	var hall := false
	for l in labels:
		grudge = grudge or String(l).begins_with("GRUDGE")
		hall = hall or l == "HALL"
	t.check(grudge and hall and Kit.edged(d, "TEMPLE CAPTAIN") and Kit.edged(d, "WATCH CAPTAIN"), "tags: each district's grudge, the Hall, both captains edge-arrowed (%s)" % [labels])
	ClarityKit.done(s)


## S15: every beat's edges lie on clear ground inside the walls, and every layout keeps the formation on its whole beat (the column of four
## marched round: partners within a death's sight of each other, a man of the other side always nearer than the partner).
static func _layouts(t) -> void:
	var bad := PackedStringArray()
	var s0 := _world(0)
	var grid: WalkGrid = (s0.crowd as Crowd)._grid
	for b in FeudDirector.BEATS.size():
		var pts: Array = FeudDirector.BEATS[b]
		for k in pts.size():
			var a: Vector2 = pts[k]
			var c: Vector2 = pts[(k + 1) % pts.size()]
			var dir := (c - a).normalized()
			for n in int(a.distance_to(c) / 0.25) + 1:
				var at := a + dir * (0.25 * float(n))
				for off in [-0.35, 0.0, 0.35]:
					var q: Vector2 = at + dir.orthogonal() * off
					if not grid.walkable(q) or Walls.outside(q):
						bad.append("beat %d edge %d at %s" % [b, k, q])
						break
	ClarityKit.done(s0)
	t.check(bad.is_empty(), "every beat's edges are clear ground inside the walls (%s)" % ["; ".join(bad.slice(0, 4))])
	var viol := PackedStringArray()
	for i in FeudDirector.LAYOUTS.size():
		var s := _world(i)
		var d := _d(s)
		if d.layout != i:
			viol.append("%d: drew %d" % [i, d.layout])
		var worst := 0.0
		for step in 160:
			Tier2Kit.walk(s, 0.5)
			for j in 3:
				var col := d._column(j)
				for k in 4:
					var m := col[k] as Person
					if not _alive(m):
						continue
					var mate := col[(k + 2) % 4] as Person
					var pd := m.ground_pos.distance_to(mate.ground_pos)
					var other := minf(m.ground_pos.distance_to((col[(k + 1) % 4] as Person).ground_pos), m.ground_pos.distance_to((col[(k + 3) % 4] as Person).ground_pos))
					worst = maxf(worst, pd)
					if pd > FeudDirector.PATROL_SIGHT * 0.74 or other >= pd:
						viol.append("%d: patrol %d man %d at %.0f s: partner %.2f, other %.2f" % [i, j, k, step * 0.5, pd, other])
						break
		ClarityKit.done(s)
	t.check(FeudDirector.LAYOUTS.size() >= 3 and viol.is_empty(), "every NightVariety choice keeps the formation on its whole beat (%d layouts; %s)"
		% [FeudDirector.LAYOUTS.size(), "; ".join(viol.slice(0, 3))])


## Doom a warden: his partner sees it, a watchman is nearest.
static func _doom_warden(t) -> void:
	var s := _world(0, false)
	var d := _d(s)
	var victim := _man(d, 0, 1)
	var plated := [_man(d, 0, 0), _man(d, 0, 2)]
	Tier2Kit.cast(s, "doom", victim.ground_pos)
	Tier2Kit.walk(s, 2.0)
	t.check(not victim.is_alive() and is_equal_approx(d.ledger.grudge(0), 50.0) and d.ledger.kinds(0) == [&"death"] and d.ledger.grudge(1) == 0.0,
		"Doom a warden: his partner sees it, a watchman is nearest: +50 (%s)" % [d.ledger.grudge(0)])
	t.check(d.blamed_plate(plated[0]) == "BLAMED" or d.blamed_plate(plated[1]) == "BLAMED", "the BLAMED plate is on the watchman")
	var tag := false
	for g in d.tags():
		tag = tag or g.label == "BLAMED"
	t.check(tag, "and its tag shows it")
	ClarityKit.done(s)


## F2: no man of the other side nearest: nothing.
static func _unblamed(t) -> void:
	var s := _world(0, false)
	var d := _d(s)
	var far := Vector2(-12.0, 8.0)
	for k in [0, 2]:
		Kit.arrive(_man(d, 0, k), far + Vector2(float(k), 0.0))
	var victim := _man(d, 0, 1)
	Tier2Kit.cast(s, "doom", victim.ground_pos)
	Tier2Kit.walk(s, 2.0)
	t.check(not victim.is_alive() and d.ledger.grudge(0) == 0.0 and d.ledger.grudge(1) == 0.0 and d.ledger.grudge(2) == 0.0,
		"a harm with no other-side man nearest: grudge 0 (%s)" % [d.report().grudge])
	ClarityKit.done(s)


## A victim still alive when his event settles (burning, sick) has moved on by the time the harm is read: he is no side-mate of his own.
static func _living_victim(t) -> void:
	var s := _world(0, false)
	var d := _d(s)
	var victim := _man(d, 0, 1)
	var e := WitnessLog._event("ember", victim.ground_pos, d.witness_log._time, [_man(d, 0, 3), _man(d, 0, 0)] as Array[Person], [] as Array[Person])
	e["factions"] = {&"watch": _man(d, 0, 0), &"wardens": _man(d, 0, 1)}
	d._pending["x:burn"] = {"m": victim, "token": "burn", "age": 0.0, "pos": victim.ground_pos}
	victim.ground_pos += Vector2(0.5, 0.0)  # he ran, burning, before the event settled
	d.witness_log._log(e)
	e.witnesses.append(victim)
	d._read(0.05)
	t.check(is_equal_approx(d.ledger.grudge(0), 50.0) and d.ledger.kinds(0) == [&"fire"], "a living burning man who ran: blamed, himself not his side's nearest (%s)" % [d.ledger.grudge(0)])
	ClarityKit.done(s)


## The partner did not see it: nothing rises.
static func _partner_blind(t) -> void:
	var s := _world(0, false)
	var d := _d(s)
	var victim := _man(d, 0, 1)
	var e := WitnessLog._event("smite", victim.ground_pos, d.witness_log._time, [_man(d, 0, 0)] as Array[Person], [victim] as Array[Person])
	e["factions"] = {&"watch": _man(d, 0, 0), &"wardens": _man(d, 0, 3)}
	(s.crowd as Crowd)._field.kill(victim, &"smite")
	d.witness_log._log(e)
	Tier2Kit.run(s, 0.2)
	t.check(d.ledger.grudge(0) == 0.0, "blame does not raise when the same-side partner did not see it (%s)" % [d.ledger.grudge(0)])
	ClarityKit.done(s)


## Two acts of two kinds in one district: a brawl, which burns out by 20 s and still counts.
static func _smite_ember(t) -> void:
	var s := _world(0, false)
	var d := _d(s)
	var first := _man(d, 0, 1)
	var second := _man(d, 0, 2)
	Tier2Kit.cast(s, "smite", first.ground_pos)
	Tier2Kit.walk(s, 2.0)
	t.check(is_equal_approx(d.ledger.grudge(0), 50.0) and not d.ledger.brawled(0), "Smite a warden: +50 (%s)" % [d.ledger.grudge(0)])
	_settle(s)
	Tier2Kit.cast(s, "ember", second.ground_pos)
	Tier2Kit.walk(s, 3.0)
	t.check(d.ledger.brawled(0) and d.stars_stopped() == 1 and d.hint_phase() == "one", "then Ember a watchman: the district brawls (%s, %s)" % [d.ledger.grudge(0), d.ledger.kinds(0)])
	t.check((s.banners as Array).has(FeudDirector.BRAWL_BANNER), "the brawl is bannered")
	var fighting := 0
	for v: Variant in d._men():
		fighting += 1 if _alive(v) and (v as Person).mind == Person.Mind.FIGHT else 0
	Tier2Kit.walk(s, FeudDirector.BRAWL_SECONDS)
	var still := 0
	for v: Variant in d._men():
		still += 1 if _alive(v) and (v as Person).mind == Person.Mind.FIGHT else 0
	t.check(fighting >= 1 and still == 0 and d.stars_stopped() == 1 and d.ledger.brawled(0), "it burns out by 20 s and still counts (%d fought, %d still)" % [fighting, still])
	ClarityKit.done(s)


static func _same_kind(t) -> void:
	var s := _world(0, false)
	var d := _d(s)
	Tier2Kit.cast(s, "smite", _man(d, 0, 1).ground_pos)
	_settle(s)
	Tier2Kit.cast(s, "smite", _man(d, 0, 2).ground_pos)
	Tier2Kit.walk(s, 2.0)
	t.check(is_equal_approx(d.ledger.grudge(0), 50.0) and not d.ledger.brawled(0) and (s.banners as Array).has(FeudDirector.TRICK_BANNER),
		"the same kind twice: 50, the director's banner THEY HAVE SEEN THAT TRICK (%s)" % [d.ledger.grudge(0)])
	ClarityKit.done(s)


## Review Focus 1: one event reaching two districts raises each once. Two patrols stand side by side and one Smite lands between a warden of
## each (0.5 from both): one event, two victims, two districts.
static func _two_beats(t) -> void:
	var s := _world(0, false)
	var d := _d(s)
	var a := _man(d, 0, 1)
	var col1 := d._column(1)
	var b := col1[1] as Person
	var at := a.ground_pos + Vector2(1.0, 0.0)
	Kit.arrive(b, at)
	Kit.arrive(col1[0] as Person, at + Vector2(0.0, -1.3))
	Kit.arrive(col1[2] as Person, at + Vector2(0.0, 1.3))
	Kit.arrive(col1[3] as Person, at + Vector2(0.0, 2.6))
	Tier2Kit.cast(s, "smite", (a.ground_pos + b.ground_pos) * 0.5)
	Tier2Kit.run(s, 2.0)
	t.check(not a.is_alive() and not b.is_alive() and is_equal_approx(d.ledger.grudge(0), 50.0) and is_equal_approx(d.ledger.grudge(1), 50.0)
		and d.ledger.kinds(0) == [&"sky"] and d.ledger.kinds(1) == [&"sky"], "a Tornado across two beats raises each district once (%s)" % [d.report().grudge])
	ClarityKit.done(s)


## Destruction: the Watch House struck while its patrol looks on and a warden stands nearest.
static func _post_fire(t) -> void:
	var s := _world(0, false)
	var d := _d(s)
	var house := d._post(Structure.Kind.BARRACKS)
	t.check(house != null, "the Watch House stands")
	if house == null:
		ClarityKit.done(s)
		return
	var at := house.center()
	var col := d._column(0)
	var put := [Vector2(-4.0, 3.0), Vector2(-1.6, 3.0), Vector2(-4.0, -1.0), Vector2(-1.6, -1.0)]  # watch 4 away, warden 1.6 away from the house's centre
	var order := [0, 3, 2, 1]
	for k in 4:
		var want: Vector2 = at + put[k]
		Kit.arrive(col[order[k]] as Person, want)
	var warden := col[1] as Person
	var watch := col[0] as Person
	warden.ground_pos = at + Vector2(0.0, 2.0)
	watch.ground_pos = at + Vector2(-3.0, 0.0)
	(col[2] as Person).ground_pos = at + Vector2(-3.0, 2.0)
	(col[3] as Person).ground_pos = at + Vector2(2.0, 3.0)
	var e := WitnessLog._event("ember", at, d.witness_log._time, [watch, col[2]] as Array[Person], [] as Array[Person])
	(e.structures as Array[Structure]).append(house)
	e["factions"] = {&"watch": watch, &"wardens": warden}
	d.witness_log._log(e, true)
	Tier2Kit.run(s, 0.1)
	t.check(is_equal_approx(d.ledger.grudge(0), 50.0) and d.ledger.kinds(0) == [&"fire"] and d.blamed_plate(warden) == "BLAMED",
		"Ember the Watch House seen by its patrol, a warden nearest: blamed, +50 (fire) (%s)" % [d.ledger.grudge(0)])
	ClarityKit.done(s)


## Task 2D: the Destruction route works in a real world with real casts. Only the barracks yard beat lies by the Watch House (the Temple has no
## patrol beat near it), so the yard patrol is walked to the house with a warden nearest it, and a real Hellspark (fire: the house burns) is cast on
## it: a post burning in front of its patrol is a blamed harm, +50 (fire). (A Smite alone only dents a standing house: no event; Ember needs the house
## to burn down first.)
static func _destruction(t) -> void:
	for key: String in ["hellspark"]:
		var s := _world(0, false)
		var d := _d(s)
		var yard := -1
		for i in d.patrols.size():
			if int((d.patrols[i] as Dictionary).beat) == 1:
				yard = i
		var house := d._post(Structure.Kind.BARRACKS)
		t.check(yard >= 0 and house != null, "the yard patrol and the Watch House are both in the world")
		if yard < 0 or house == null:
			ClarityKit.done(s)
			continue
		var at := house.center()
		var col := d._column(yard)
		var put := [Vector2(-3.0, 0.0), Vector2(0.0, 2.0), Vector2(-3.0, 2.0), Vector2(2.0, 3.0)]  # the warden (1) nearest the house
		for k in 4:
			Kit.arrive(col[k] as Person, at + (put[k] as Vector2))
		Tier2Kit.cast(s, key, at)
		Tier2Kit.walk(s, 4.0)
		var kind := &"fire" if key == "hellspark" else &"sky"
		t.check(is_equal_approx(d.ledger.grudge(yard), 50.0) and d.ledger.kinds(yard) == [kind],
			"a real %s on the Watch House seen by its patrol, a warden nearest: blamed, +50 (%s) (%s, %s)" % [key, kind, d.ledger.grudge(yard), d.ledger.kinds(yard)])
		ClarityKit.done(s)


## Shame (a watchman put to sleep in front of a warden) and attack (a warden whispered to fight a watchman): the other two acts.
static func _shame_and_attack(t) -> void:
	var s := _world(0, false)
	var d := _d(s)
	var sleeper := _man(d, 0, 0)
	Tier2Kit.cast(s, "slumber", sleeper.ground_pos)
	Tier2Kit.walk(s, 2.0)
	t.check(sleeper.mind == Person.Mind.ASLEEP and is_equal_approx(d.ledger.grudge(0), 50.0) and d.ledger.kinds(0) == [&"trance"],
		"a watchman put to sleep before a warden: shame, +50 (%s, %s)" % [d.ledger.grudge(0), d.ledger.kinds(0)])
	ClarityKit.done(s)
	s = _world(0, false)
	d = _d(s)
	var warden := _man(d, 0, 1)
	var target := _man(d, 0, 0)
	Tier2Kit.cast(s, "smite", _man(d, 0, 3).ground_pos)  # a blamed harm of another kind first
	Tier2Kit.walk(s, 2.0)
	var before := d.ledger.grudge(0)
	var rise := false
	var e := WitnessLog._event("whisper", warden.ground_pos, d.witness_log._time, [target] as Array[Person], [] as Array[Person])
	(e.subjects as Array[Person]).append(warden)
	d.witness_log._log(e)
	warden.whisper_fight(target, 8.0, Person.SOLDIER_BLOW)
	Tier2Kit.walk(s, 1.5)
	rise = d.ledger.grudge(0) > before or d.ledger.brawled(0)
	t.check(rise, "a warden whispered to fight a watchman: an attack (%s -> %s)" % [before, d.ledger.grudge(0)])
	ClarityKit.done(s)


## The town reacts: at 50 both captains walk to the district and calm it over 8 s; a killed captain is replaced once; then they go home.
static func _captains(t) -> void:
	var s := _world(0, true, true)
	var d := _d(s)
	d.ledger.offer(0, &"blamed", &"sky", 900)
	Tier2Kit.walk(s, 1.0)
	t.check(d._errand == 0 and (s.banners as Array).has(FeudDirector.CAPTAINS_BANNER), "at grudge 50 both captains walk out")
	var there := -1.0
	var gone := -1.0
	for k in 2400:
		Tier2Kit.walk(s, Tier2Kit.DT)
		var near := d._both_free() and d.captains[0].ground_pos.distance_to(d.heart(0)) <= FeudDirector.CALM_REACH \
			and d.captains[1].ground_pos.distance_to(d.heart(0)) <= FeudDirector.CALM_REACH
		if near and there < 0.0:
			there = float(k + 1) * Tier2Kit.DT
		if d.ledger.grudge(0) <= 0.0:
			gone = float(k + 1) * Tier2Kit.DT
			break
	t.check(there > 0.0 and gone > 0.0 and gone - there >= 7.0 and gone - there <= 9.5 and d.ledger.kinds(0).is_empty(),
		"they calm it to 0 over 8 s once there (arrived %.1f s, calm at %.1f s)" % [there, gone])
	Tier2Kit.walk(s, 80.0)
	t.check(d._errand == -1 and d.captains_at_hall(), "then both walk home to the Hall")
	var old := d.captains[0]
	(s.crowd as Crowd)._field.kill(old, &"doom")
	Tier2Kit.walk(s, 1.0)
	t.check(d.captain_coming(0) and not d.strip_rows().is_empty(), "a killed captain is replaced from the Hall (the strip counts it down)")
	Tier2Kit.walk(s, FeudDirector.REPLACE_SECONDS + 2.0)
	var fresh := d.captains[0]
	t.check(fresh != null and fresh != old and _alive(fresh) and not fresh.inside, "the new captain comes out of the Hall")
	(s.crowd as Crowd)._field.kill(fresh, &"doom")
	Tier2Kit.walk(s, FeudDirector.REPLACE_SECONDS + 4.0)
	t.check(d.captains[0] == null and not d.captain_coming(0), "a second loss is not replaced")
	ClarityKit.done(s)


static func _known(t) -> void:
	var s := _world(0, false)
	var d := _d(s)
	d.ledger.offer(0, &"blamed", &"sky", 900)
	d.ledger.offer(1, &"blamed", &"fire", 901)
	(s.crowd as Crowd).suspicion.became_known.emit("a test")
	t.check(is_equal_approx(d.ledger.grudge(0), 25.0) and is_equal_approx(d.ledger.grudge(1), 25.0) and (s.banners as Array).has(FeudDirector.HAND_BANNER),
		"the town knows: every grudge halves, banner THEY SEE THE GOD'S HAND")
	(s.crowd as Crowd).suspicion.became_known.emit("again")
	t.check(is_equal_approx(d.ledger.grudge(0), 25.0), "once only")
	ClarityKit.done(s)


static func _do_nothing(t) -> void:
	var s := _world(0, true, true)
	var r: Rules = s.rules
	Tier2Kit.walk(s, FeudDirector.CONCORD_AT - 1.0)
	t.check(not r.finished, "nothing ends before the Concord")
	Tier2Kit.walk(s, 2.0)
	t.check(r.finished and not r.won and r.over_reason == "concord", "doing nothing: lost at 270 s, reason concord (%s)" % r.over_reason)
	ClarityKit.done(s)


## A captain held away from the Hall: the Concord waits until both are back.
static func _held_away(t) -> void:
	var s := _world(0, false)
	var d := _d(s)
	var r: Rules = s.rules
	d.timeline._elapsed = FeudDirector.CONCORD_AT - 1.0
	var held := d.captains[0]
	Kit.arrive(held, d.hall_front + Vector2(0.0, 9.0))
	held.sleep(1000.0)
	Tier2Kit.walk(s, 5.0)
	t.check(not r.finished and not d.timeline.has_come("concord"), "a captain held away: the Concord waits")
	Tier2Kit.walk(s, 10.0)
	t.check(not r.finished and d.concord_left() <= 2.0, "and keeps waiting (%.1f)" % d.concord_left())
	held.stand_up()
	Kit.arrive(held, d._hall_stand(0))
	held.go_duty(d._hall_stand(0))
	Tier2Kit.walk(s, 3.0)
	t.check(r.finished and not r.won and r.over_reason == "concord", "both back: signed (%s)" % r.over_reason)
	ClarityKit.done(s)


## S3: the second brawl and the Concord in one step win.
static func _win_first(t) -> void:
	for second in [true, false]:
		var s := _world(0, false)
		var d := _d(s)
		var r: Rules = s.rules
		d._offer(0, &"blamed", &"sky", 900)
		d._offer(0, &"blamed", &"fire", 901)
		d.timeline._elapsed = FeudDirector.CONCORD_AT - 0.01
		if second:
			d._offer(1, &"blamed", &"sky", 902)
			d._offer(1, &"attack", &"madness", 903)
		(s.crowd as Crowd).advance(Tier2Kit.DT)
		r.advance(Tier2Kit.DT)
		if second:
			t.check(r.finished and r.won and r.over_reason == "feud" and d.timeline.has_come("concord"),
				"second brawl and the Concord in one step: won (%s, %s)" % [r.won, r.over_reason])
		else:
			t.check(r.finished and not r.won and r.over_reason == "concord", "the same step with one brawl: lost to the Concord (%s)" % r.over_reason)
		ClarityKit.done(s)


## A toll turns the watch Lantern as on any watch night; the director is untouched by it.
static func _toll(t) -> void:
	var s := _world(0, false)
	var d := _d(s)
	var lw := LanternWatch.new().setup(s.rules, s.crowd, s.town, null, LanternWatch.KIND_WATCH)
	(s.rules as Rules).lantern = lw
	lw.on_toll()
	t.check(lw.tolled and lw.stage == LanternWatch.Stage.STIRRING and d.patrols.size() == 3 and d.captains_at_hall(), "a toll turns the watch Lantern as on any watch night")
	ClarityKit.done(s)


## Each why-not fires for its case, one real cast each (judged at the cast, before its effect lands); every banner fits the hint plate.
static func _why_not(t) -> void:
	var s := _world(0, false)
	var d := _d(s)
	var warden := _man(d, 0, 1)
	Tier2Kit.cast(s, "doom", warden.ground_pos)
	t.check(d.why_not("doom", warden.ground_pos) == "", "a harm a patrol would blame on the other side: no banner")
	ClarityKit.done(s)
	s = _world(0, false)
	d = _d(s)
	for k in [0, 2]:
		Kit.arrive(_man(d, 0, k), Vector2(-12.0 + float(k), 8.0))
	warden = _man(d, 0, 1)
	Tier2Kit.cast(s, "doom", warden.ground_pos)
	t.check(d.why_not("doom", warden.ground_pos) == FeudDirector.NO_ONE_BANNER, "a harm with no other-side man nearest: NO ONE TO BLAME (%s)" % d.why_not("doom", warden.ground_pos))
	ClarityKit.done(s)
	s = _world(0, false)
	d = _d(s)
	Tier2Kit.cast(s, "smite", _man(d, 0, 1).ground_pos)
	Tier2Kit.walk(s, 2.0)
	_settle(s)
	var watch := _man(d, 0, 2)
	Tier2Kit.cast(s, "smite", watch.ground_pos)
	t.check(d.why_not("smite", watch.ground_pos) == FeudDirector.TRICK_BANNER, "a kind the district holds: THEY HAVE SEEN THAT TRICK (%s)" % d.why_not("smite", watch.ground_pos))
	t.check(d.why_not("smite", Vector2(-30.0, -30.0)) == "", "a cast that reaches no patrol says nothing")
	var fit := true
	for b in [FeudDirector.TRICK_BANNER, FeudDirector.NO_ONE_BANNER, FeudDirector.HAND_BANNER, FeudDirector.BRAWL_BANNER, FeudDirector.CAPTAINS_BANNER,
			FeudDirector.CALMED_BANNER, FeudDirector.CAPTAIN_BANNER, FeudDirector.CONCORD_BANNER, FeudDirector.WAITS_ROW]:
		fit = fit and UiTheme.wrap(b, Hud.HINT_W, UiTheme.TEXT_S).size() <= Hud.HINT_LINES
	t.check(fit, "every banner fits the hint plate")
	ClarityKit.done(s)
	# the Concord due with a captain gone for good: the strip says it waits
	s = _world(0, false)
	d = _d(s)
	d.captains[0] = null
	d.timeline._elapsed = FeudDirector.CONCORD_AT - 0.5
	Tier2Kit.run(s, 2.0)
	var waits := false
	for row in d.strip_rows():
		waits = waits or row.label == FeudDirector.WAITS_ROW
	t.check(waits and not (s.rules as Rules).finished, "the Concord due with a captain lost for good: the strip says it waits")
	var shown := false
	for th: Dictionary in (s.rules as Rules).threats():
		shown = shown or th.id == &"deadline_concord"
	t.check(not shown, "M1: while a captain is away no CONCORD SIGNED threat is shown (the WAITS row speaks instead)")
	ClarityKit.done(s)


static func _read_only(t) -> void:
	var s := _world(0, true)
	var d := _d(s)
	Tier2Kit.cast(s, "smite", _man(d, 0, 1).ground_pos)
	Tier2Kit.walk(s, 3.0)
	ClarityKit.assert_read_only(t, s, "the Feud")
	var before := ClarityKit.snapshot(s)
	d.tags()
	d.strip_rows()
	d.hint_phase()
	d.report()
	d.concord_left()
	for v: Variant in d._men():
		if is_instance_valid(v):
			d.blamed_plate(v as Person)
	t.check(before == ClarityKit.snapshot(s), "the director's reads change nothing")
	ClarityKit.done(s)
