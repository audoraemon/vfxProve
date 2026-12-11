extends RefCounted
## The Trial (Tier 2 plan 2, Task 5B; pre-flight B3, S9, S21, S22, S25, Rulings R7, R8, T1, T2): the def, the world (the Accuser and his wardens,
## the Magistrate in the Hall, the platform and its carpenters, the crowd, Hesta in the cell), the town's one answer to each break, the
## ledger's durable breaks, the trial's 20 s, Hesta's death, and the reads that only read.

const ClarityKit := preload("res://tests/clarity_kit.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
const Tier2Kit := preload("res://tests/tier2_kit.gd")

const Cat := TrialLedger.Cat


static func run(t) -> void:
	_def(t)
	_setup(t)
	_layouts(t)
	_doom_spread(t)
	_smite_platform(t)
	_doom_accuser(t)
	_deputy_late(t)
	_named_late(t)
	_crowd_named(t)
	_carpenters(t)
	_hold_is_not_durable(t)
	_lifted_far(t)
	_crowd_twice(t)
	_skylift_hesta(t)
	_trial_runs(t)
	_one_step(t)
	_same_kind(t)
	_hesta_dead(t)
	_do_nothing(t)
	_town_knows(t)
	_blight(t)
	_tags(t)
	_words(t)
	_why_not(t)
	_freed_bodies(t)
	_read_only(t)
	_hall_falls(t)
	_watch_house_falls(t)
	_hall_apart(t)
	_platform_art(t)
	_deck(t)
	Person.frame_no = -1


## A Trial world on layout `layout` (TrialDirector.LAYOUTS[layout], forced through NightVariety.fixed: S15).
static func _world(layout := 0) -> Dictionary:
	var v := NightVariety.fixed([layout])
	return ClarityKit.world(MissionBook.trial(), null, func(d: MissionDirector, _r: Rules) -> void: (d as TrialDirector).variety = v)


static func _d(s: Dictionary) -> TrialDirector:
	return s.d as TrialDirector


static func _alive(v: Variant) -> bool:
	return is_instance_valid(v) and (v as Person).is_alive()


## A sign the log "saw": an event of `kind` naming `victims`, `structures` and `subjects`, as the log's own events do (cause_of() finds it).
static func _cause(d: TrialDirector, kind: StringName, victims: Array = [], structures: Array = [], subjects: Array = []) -> void:
	var w := d.witness_log
	w._events.append({"id": 900 + w._events.size(), "kind": kind, "key": "x", "at": Vector2.ZERO, "time": w._time, "witnesses": [],
		"victims": victims, "factions": {}, "subjects": subjects, "structures": structures})


## `people` die of `kind`: killed, the log notes the unexplained deaths, then the sign that "caused" them is the newest event (cause_of() finds it).
static func _kill(s: Dictionary, people: Array, kind: StringName, key := &"fire") -> void:
	for p in people:
		(s.crowd as Crowd)._field.kill(p, key)
	Tier2Kit.run(s, 0.1)
	_cause(_d(s), kind, people)


## The clock jumps to `at` and the steps between run, so the schedule's callbacks fire.
static func _to(s: Dictionary, at: float, seconds := 0.2) -> void:
	_d(s).timeline._elapsed = at
	_d(s)._work = maxf(_d(s)._work, minf(at, _d(s)._work_need))  # the carpenters worked through the jump (R24)
	Tier2Kit.run(s, seconds)


## Everything in its place for the trial: the clock on 205.0, the crowd on its stands, the Accuser, the Magistrate and Hesta on theirs.
static func _ready(s: Dictionary) -> void:
	var d := _d(s)
	_to(s, 205.0)
	for g in d.gathering:
		Kit.arrive(g, d._stand_of(g))
		g.go_duty(d._stand_of(g))
	for slot in d._slots:
		var p := slot.holder as Person
		if p.inside:
			d._bring_out(p, slot.stand)
		Kit.arrive(p, slot.stand)
		p.go_duty(slot.stand)
	Kit.arrive(d.hesta, d.hesta_stand)
	d.hesta.go_duty(d.hesta_stand)
	for w in d.escorts:
		Kit.arrive(w, d.hesta_stand + Vector2(0.0, 0.5))
	Tier2Kit.run(s, 0.3)


static func _def(t) -> void:
	var m := MissionBook.trial()
	t.check(m.id == MissionBook.TRIAL and m.tier == 2 and m.slots == 4 and is_equal_approx(m.clock, 330.0) and m.lantern == LanternWatch.KIND_WATCH
		and m.director == TrialDirector and not TrialDirector.DAY_ONLY, "the def: Tier 2, four slots, 5:30, the watch Lantern, not day-only")
	t.check(m.win_title == "THE ADVOCATE" and m.lose_titles == {"verdict": "THE VERDICT IS GIVEN", "hesta": "HESTA IS DEAD"}, "the win and lose titles")
	var o := m.objectives()
	t.check(o.size() == 4 and o[0] is StarsObjective and o[1] is EventObjective and (o[1] as EventObjective).event_id == "verdict"
		and o[1].reason == "verdict" and o[2] is EventObjective and (o[2] as EventObjective).event_id == "hesta" and o[2].reason == "hesta"
		and o[3] is ClockObjective and o[3].reason == "dawn", "objectives in order: the conditions, the verdict, Hesta, dawn (S3)")
	var unseen := false
	for b in m.bonuses():
		unseen = unseen or b is UnseenObjective
	t.check(not unseen, "no Unseen mark")
	t.check(MissionNeeds.of("trial") == PackedStringArray(["temple", "market_square", "barracks", "citadel_gate"]) and Places.can_host("trial", City.by_id(&"aldermere")),
		"the needs row names what the director reads")
	var d := TrialDirector.new()
	t.check(d.stars_total() == 2 and d.stars_stopped() == 0 and d.trial_left() == TrialDirector.TRIAL_AT, "an unbuilt director: 0 of 2 stars, the trial 210 s off")


## The least distance between two actable pieces where they stand or are sent (a warden walking to his post counts at the post).
static func _nearest(d: TrialDirector) -> float:
	var setup: Array[Vector2] = [d.accuser.ground_pos, d.platform_at, d._carp_stands[0], d._carp_stands[1]]
	for w in d.escort_of_accuser:
		setup.append(w.anchor)
	for w in d.wardens:
		setup.append(w.anchor)
	# Spec 3.2.3 binds the whole trial: the stands every key piece takes later, with the platform and the carpenters (the Accuser's start is his stand).
	var trial: Array[Vector2] = [d.accuser_stand, d.magistrate_stand, d.hesta_stand, d.platform_at, d._carp_stands[0], d._carp_stands[1]]
	for w in d.wardens:
		trial.append(w.anchor)
	var near := 99.0
	for list in [setup, trial]:
		for i in list.size():
			for j in range(i + 1, list.size()):
				near = minf(near, list[i].distance_to(list[j]))
	return near


static func _setup(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var crowd: Crowd = s.crowd
	t.check(d.accuser != null and d.accuser.profile != null and CitizenProfile.is_clergy(d.accuser.profile.role) and not d.accuser.inside
		and d.accuser.ground_pos.distance_to(d.accuser_from) < 0.5 and d.accuser_from.distance_to(Places.at(&"temple")) < 8.0,
		"the Accuser, a cleric, stands in front of the Temple")
	t.check(d.escort_of_accuser.size() == 2 and not d.escort_of_accuser[0].inside and d.escort_of_accuser[0].soldier, "he has two wardens (%d)" % d.escort_of_accuser.size())
	t.check(d.magistrate != null and d.magistrate.inside and d.hall != null and d.hall_door != Vector2.INF, "the Magistrate is in the Hall, indoors")
	t.check(d.hesta != null and d.hesta.inside and d.escorts.size() == 2 and d.escorts[0].inside, "Hesta sits in the cell with her two wardens")
	t.check(d.carpenters.size() == 2 and is_instance_valid(d.platform) and not d.platform.destroyed and d.platform.role == TrialDirector.PLATFORM_ROLE
		and d.platform.kind == Structure.Kind.MARKET_STALL, "two carpenters and the platform")
	t.check(d.carpenters[0].ground_pos.distance_to(d.platform_at) < 5.2 and d.carpenters[1].ground_pos.distance_to(d.platform_at) < 5.2,
		"the carpenters work at the platform")
	t.check(d.wardens.size() == TrialDirector.WARDENS_ROUND, "%d wardens stand round the square" % TrialDirector.WARDENS_ROUND)
	var near := _nearest(d)
	t.check(near >= TrialDirector.MIN_APART - 0.05, "every actable piece is %.1f apart or more (nearest %.2f)" % [TrialDirector.MIN_APART, near])
	t.check(d.timeline.pending("trial") and d.timeline.pending("march") and d.timeline.pending("magistrate") and d.timeline.pending("crowd"), "the schedule is on the timeline")
	t.check(d.stars_stopped() == 0 and d.trial_left() == TrialDirector.TRIAL_AT and not d.trial_running() and d.eta(Cat.PLACE) == TrialDirector.PLATFORM_DONE,
		"nothing broken at the start")
	t.check(crowd != null and d.witness_log != null, "the WitnessLog is attached")
	ClarityKit.done(s)


static func _layouts(t) -> void:
	var bad := PackedStringArray()
	var count := 0
	for i in TrialDirector.LAYOUTS.size():
		var s := _world(i)
		var d := _d(s)
		var g: WalkGrid = (s.crowd as Crowd)._grid
		var ok := d.layout == i
		ok = ok and not g.path(d.accuser_from, d.accuser_stand).is_empty() and not g.path(d.lantern_door(), d.accuser_stand).is_empty()
		ok = ok and not g.path(d.hall_door, d.magistrate_stand).is_empty() and not g.path(d.cell_door, d.hesta_stand).is_empty()
		ok = ok and not g.path(Places.at(&"citadel_gate"), d.magistrate_stand).is_empty()
		ok = ok and g.walkable(d.accuser_stand) and g.walkable(d.magistrate_stand) and g.walkable(d.hesta_stand)
		ok = ok and d._stands.size() >= TrialDirector.CROWD_SIZE
		for st in d._stands.slice(0, TrialDirector.CROWD_SIZE):
			ok = ok and g.walkable(st)
		var apart := d.accuser_stand.distance_to(d.magistrate_stand) >= TrialDirector.MIN_APART - 0.05 and d.accuser_stand.distance_to(d.hesta_stand) >= TrialDirector.MIN_APART - 0.05
		apart = apart and _nearest(d) >= TrialDirector.MIN_APART - 0.05
		var posts := d.wardens.size() == TrialDirector.WARDENS_ROUND
		(s.crowd as Crowd).suspicion.known = true
		Tier2Kit.run(s, 0.5)
		var doubled := d.wardens.size() == TrialDirector.WARDENS_ROUND * 2
		var spread := true
		for a in d.wardens.size():
			for b in range(a + 1, d.wardens.size()):
				spread = spread and d.wardens[a].anchor.distance_to(d.wardens[b].anchor) >= TrialDirector.DOUBLE_APART - 0.05
		if not ok or not apart or not posts or not doubled or not spread:
			bad.append("%d%s%s%s%s%s" % [i, "" if ok else " way", "" if apart else " apart", "" if posts else " posts(%d)" % d.wardens.size(),
				"" if doubled else " doubled(%d)" % d.wardens.size(), "" if spread else " close"])
		count += 1
		ClarityKit.done(s)
	t.check(bad.is_empty() and count == TrialDirector.LAYOUTS.size(), "every LAYOUTS choice is fair (walk), pieces apart (%s)" % ", ".join(bad))


## Spec 3.2.3 for the whole trial: a night Doom (radius 1.6) on the Accuser or a carpenter, with Hesta marched in, leaves her alive; and the
## doing-nothing timing holds on every layout (static: each piece's arrival by its walk, the verdict at the last arrival or 210, plus 20 s).
static func _doom_spread(t) -> void:
	var s := _world(0)
	var d := _d(s)
	_ready(s)
	var keys: Array[Vector2] = [d.accuser_stand, d.carpenters[0].ground_pos, d.carpenters[1].ground_pos, d.magistrate_stand, d.platform_at]
	var least := 99.0
	for g in keys:
		least = minf(least, g.distance_to(d.hesta.ground_pos))
	t.check(least > 1.6 + 0.3, "Hesta stands %.2f from every key piece, past a night Doom's 1.6" % least)
	Tier2Kit.cast(s, "doom", d.accuser.ground_pos)
	Tier2Kit.cast(s, "doom", d.carpenters[0].ground_pos)
	Tier2Kit.cast(s, "doom", d.carpenters[1].ground_pos)
	Tier2Kit.run(s, 3.0)
	t.check(not _alive(d.accuser) and _alive(d.hesta) and not (s.rules as Rules).finished, "Doom on the Accuser and on each carpenter: Hesta lives")
	ClarityKit.done(s)
	var bad := PackedStringArray()
	for i in TrialDirector.LAYOUTS.size():
		s = _world(i)
		d = _d(s)
		var last := TrialDirector.TRIAL_AT
		last = maxf(last, TrialDirector.MAGISTRATE_AT + d.road_len(d.hall_door, d.magistrate_stand) / TrialDirector.DUTY_SPEED)
		last = maxf(last, TrialDirector.MARCH_AT + d.road_len(d.cell_door, d.hesta_stand) / TrialDirector.DUTY_SPEED)
		last = maxf(last, TrialDirector.CROWD_AT + d.road_len(d.platform_at, Places.at(&"fountain")) / TrialDirector.DUTY_SPEED + 40.0)
		var verdict := last + TrialDirector.TRIAL_RUN
		if verdict < 229.0 or verdict > 236.0:
			bad.append("%d:%.1f" % [i, verdict])
		ClarityKit.done(s)
	t.check(bad.is_empty(), "doing nothing reaches the verdict near 230 s on all six layouts (%s)" % ", ".join(bad))


## A Smite on the platform breaks it; the carpenters raise it again; a second Smite makes the place durable, by SKY.
static func _smite_platform(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var first := d.platform
	Tier2Kit.cast(s, "smite", first.center())
	Tier2Kit.run(s, 3.0)
	t.check(not d._standing_now() and d.broken(Cat.PLACE) and not d.ledger.durable(Cat.PLACE), "Smite the platform: broken, not durable (%s)" % [d.report()])
	Tier2Kit.run(s, TrialDirector.REBUILD_START + 1.0)
	t.check(d.platform != first and d._standing_now() and d.eta(Cat.PLACE) < TrialDirector.TRIAL_AT, "the carpenters raise it again (the rebuild starts)")
	t.check(d.strip_rows().any(func(r: Dictionary) -> bool: return r.label == "The platform is rebuilt"), "the strip counts the rebuild")
	Tier2Kit.cast(s, "smite", d.platform.center())
	Tier2Kit.run(s, 3.0)
	t.check(d.ledger.durable(Cat.PLACE) and d.ledger.kinds(Cat.PLACE) == [&"sky"] and d.stars_stopped() == 1 and not d.ledger.won(),
		"Smite it again: durable, by SKY, one star (%s)" % [d.report()])
	ClarityKit.done(s)
	# A break late in the night cannot be rebuilt in time: durable at once (the eta is past 210).
	s = _world(0)
	d = _d(s)
	d.timeline._elapsed = 190.0
	d._work = minf(190.0, d._work_need)
	d.platform.hp = 1.0
	_cause(d, &"fire", [], [d.platform])
	d.crowd._env.damage_radius(d.platform.center(), 0.5, 100.0, &"smite")
	Tier2Kit.run(s, 2.5)
	t.check(d.ledger.durable(Cat.PLACE) and d.eta(Cat.PLACE) == INF, "a platform down at 190 s: the rebuild is too late, durable at once (%s)" % [d.report()])
	ClarityKit.done(s)
	# No carpenter left to rebuild: durable at once.
	s = _world(1)
	d = _d(s)
	for c in d.carpenters:
		(s.crowd as Crowd)._field.kill(c, &"fire")
	Tier2Kit.run(s, 0.5)
	_cause(d, &"sky", [], [d.platform])
	d.platform.hp = 0.0
	d.crowd._env.damage_radius(d.platform.center(), 0.5, 100.0, &"smite")
	Tier2Kit.run(s, 7.0)
	t.check(d.ledger.durable(Cat.PLACE) and d.platform != null and not d._standing_now(), "no carpenter left: the platform is durable, never rebuilt (%s)" % [d.report()])
	ClarityKit.done(s)


## Doom the Accuser: his deputy walks from the Temple; Doom him too and the people are durably broken, by DEATH.
static func _doom_accuser(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var first := d.accuser
	Tier2Kit.cast(s, "doom", first.ground_pos)
	Tier2Kit.run(s, 3.0)
	var slot := d._slot(&"accuser")
	t.check(not _alive(first) and slot.repl != null and slot.holder == slot.repl and d._coming.has((slot.repl as Person).get_instance_id()),
		"Doom the Accuser: a deputy comes from the Temple")
	t.check(not d.ledger.durable(Cat.PEOPLE) and d.broken(Cat.PEOPLE) and d.eta(Cat.PEOPLE) <= float(slot.arrives) + 0.01 and d.eta(Cat.PEOPLE) < TrialDirector.TRIAL_AT,
		"one loss is not durable; the town's answer is due before 210 (eta %.1f)" % d.eta(Cat.PEOPLE))
	t.check(d.strip_rows().any(func(r: Dictionary) -> bool: return String(r.label).begins_with("A new accuser")), "the strip counts the deputy's walk")
	Tier2Kit.walk(s, 30.0)
	var dep := slot.repl as Person
	t.check(_alive(dep) and not dep.inside and dep.ground_pos.distance_to(slot.stand) <= TrialDirector.PRESENT_R, "the deputy stands at the preaching stand")
	Tier2Kit.cast(s, "doom", dep.ground_pos)
	Tier2Kit.run(s, 3.0)
	t.check(d.ledger.durable(Cat.PEOPLE) and d.ledger.kinds(Cat.PEOPLE) == [&"death"] and d.stars_stopped() == 1 and d.eta(Cat.PEOPLE) == INF
		and not d.ledger.won(), "Doom him: the people are durable, by DEATH (%s)" % [d.report()])
	ClarityKit.done(s)


## A deputy who cannot be at his post before 210: durable at once.
static func _deputy_late(t) -> void:
	var s := _world(0)
	var d := _d(s)
	d.timeline._elapsed = 205.0
	d._work = minf(205.0, d._work_need)
	Tier2Kit.run(s, 0.1)
	Kit.arrive(d.accuser, d.accuser_stand)
	_kill(s, [d.accuser], &"fire")
	Tier2Kit.run(s, 2.0)
	t.check(d.ledger.durable(Cat.PEOPLE) and d.ledger.kinds(Cat.PEOPLE) == [&"fire"] and d.eta(Cat.PEOPLE) > TrialDirector.TRIAL_AT,
		"a deputy who cannot arrive before 210: durable at once (%s)" % [d.report()])
	ClarityKit.done(s)
	# No one at all to send: the same (no replacement).
	s = _world(0)
	d = _d(s)
	_kill(s, [d.magistrate], &"death", &"doom")
	Tier2Kit.run(s, 2.0)
	var slot := d._slot(&"magistrate")
	t.check(slot.repl != null and not d.ledger.durable(Cat.PEOPLE) and d.eta(Cat.PEOPLE) < INF, "the Magistrate lost early: a second magistrate comes from the Citadel")
	ClarityKit.done(s)



## The gate's reads (holder_of, answered, platform_up) and the wait for a sign: a loss nothing names yet is not sealed unexplained until
## NAME_WAIT has passed, and a sign that names it inside the wait makes the category durable by that kind (Task 5D).
static func _named_late(t) -> void:
	var s := _world(0)
	var d := _d(s)
	t.check(d.holder_of(&"accuser") == d.accuser and d.holder_of(&"magistrate") == null and not d.answered(&"accuser") and d.platform_up(),
		"the reads: the Accuser holds his post, the Magistrate is indoors, no answer yet, the platform stands")
	d.timeline._elapsed = 205.0
	d._work = minf(205.0, d._work_need)
	Tier2Kit.run(s, 0.1)
	Kit.arrive(d.accuser, d.accuser_stand)
	var first := d.accuser
	(s.crowd as Crowd)._field.kill(first, &"walk")  # a death no sign names
	Tier2Kit.run(s, 3.0)
	var slot := d._slot(&"accuser")
	t.check(d.answered(&"accuser") and d.holder_of(&"accuser") == null and not bool(slot.sealed) and not d.ledger.durable(Cat.PEOPLE),
		"a loss nothing names is not sealed at once: the wait for a sign runs")
	_cause(d, &"sky", [first])
	Tier2Kit.run(s, 1.0)
	t.check(d.ledger.durable(Cat.PEOPLE) and d.ledger.kinds(Cat.PEOPLE) == [&"sky"], "a sign naming him inside the wait: durable by that kind (%s)" % [d.report()])
	ClarityKit.done(s)
	s = _world(0)
	d = _d(s)
	d.timeline._elapsed = 205.0
	d._work = minf(205.0, d._work_need)
	Tier2Kit.run(s, 0.1)
	Kit.arrive(d.accuser, d.accuser_stand)
	(s.crowd as Crowd)._field.kill(d.accuser, &"walk")
	Tier2Kit.run(s, TrialDirector.NAME_WAIT + 3.0)
	t.check(bool(d._slot(&"accuser").sealed) and not d.ledger.durable(Cat.PEOPLE), "no sign in the whole wait: sealed unexplained, nothing counts")
	ClarityKit.done(s)



## NAME_WAIT on the crowd path (5D review I2): a scatter no sign names waits up to NAME_WAIT for its name before the regather is set, and the
## regather is set at once when a sign names it inside the wait, or when the wait is over; scattered again with no name past 210 the crowd is
## sealed unexplained (nothing counts) and a sign inside the wait makes it durable.
static func _crowd_named(t) -> void:
	var s := _world(0)
	var d := _d(s)
	_to(s, 130.0)
	for g in d.gathering:
		Kit.arrive(g, d._stand_of(g))
	Tier2Kit.run(s, 0.5)
	var fall: Array[Person] = []
	for k in 8:
		fall.append(d.gathering[k])
	for p in fall:
		(s.crowd as Crowd)._field.kill(p, &"walk")  # no sign names them
	Tier2Kit.run(s, 4.0)
	t.check(d.broken(Cat.CROWD) and d._regather_due < 0.0 and not d._regathered and not d.ledger.durable(Cat.CROWD),
		"a scatter no sign names: the regather waits for a name")
	_cause(d, &"sky", fall)
	Tier2Kit.run(s, 1.0)
	t.check(d._regather_due >= 0.0 and d._crowd_kind_a == &"sky", "a sign naming it inside the wait: the regather is set, the first kind read (sky)")
	ClarityKit.done(s)
	s = _world(0)
	d = _d(s)
	_to(s, 130.0)
	for g in d.gathering:
		Kit.arrive(g, d._stand_of(g))
	Tier2Kit.run(s, 0.5)
	for k in 8:
		(s.crowd as Crowd)._field.kill(d.gathering[k], &"walk")
	Tier2Kit.run(s, TrialDirector.NAME_WAIT + 4.0)
	t.check(d._regather_due >= 0.0 or d._regathered, "no sign in the whole wait: the regather goes ahead, unexplained")
	ClarityKit.done(s)
	# Late: scattered at 205 with no name, a sign inside the wait makes the crowd durable by it.
	s = _world(0)
	d = _d(s)
	_to(s, 203.0)
	d._regathered = true
	var late: Array[Person] = d.gathering.slice(0, 9)
	for p in late:
		(s.crowd as Crowd)._field.kill(p, &"walk")
	Tier2Kit.run(s, 3.0)
	t.check(not d.ledger.durable(Cat.CROWD) and not d._crowd_sealed, "scattered late, no name yet: not sealed yet")
	_cause(d, &"fire", late)
	Tier2Kit.run(s, 1.5)
	t.check(d.ledger.durable(Cat.CROWD) and d.ledger.kinds(Cat.CROWD) == [&"fire"], "named inside the wait: durable by fire (%s)" % [d.report()])
	ClarityKit.done(s)


## R24: the carpenters gate the platform. Their work (the build, the one rebuild) advances only while one of them is at work; all stopped, it
## stands still and the sign that stopped them is read; a finish that can no longer come by 210 is durable by that kind; every one dead is durable
## at once.
static func _carpenters(t) -> void:
	var s := _world(0)
	var d := _d(s)
	Tier2Kit.run(s, 5.0)
	var w0 := d._work
	t.check(w0 > 3.0 and d._working() == 2 and d.eta(Cat.PLACE) > 140.0, "two carpenters at work: the build advances (%.1f s)" % w0)
	d.carpenters[0].sleep(60.0)
	Tier2Kit.run(s, 10.0)
	t.check(d._working() == 1 and d._work > w0 + 8.0, "one stopped, one working: the build goes on (%.1f s)" % d._work)
	d.carpenters[1].sleep(60.0)
	Tier2Kit.run(s, 2.0)
	var w1 := d._work
	_cause(d, &"trance", [], [], d.carpenters)
	Tier2Kit.run(s, 10.0)
	t.check(d._working() == 0 and absf(d._work - w1) < 0.6 and not d._finished(), "all stopped: no progress (%.1f then %.1f s)" % [w1, d._work])
	t.check(d._stall_read and d._stall_kind == &"trance", "the sign that stopped the last carpenter is read (%s)" % d._stall_kind)
	t.check(not d.ledger.durable(Cat.PLACE), "stopped early with time to spare: broken, not durable yet")
	d.timeline._elapsed = 100.0  # 100 + 140 s of work left > 210
	Tier2Kit.run(s, 1.0)
	t.check(d.ledger.durable(Cat.PLACE) and d.ledger.kinds(Cat.PLACE) == [&"trance"] and d.eta(Cat.PLACE) == INF,
		"the finish slips past 210: durable, by the kind that stopped them (%s)" % [d.report()])
	ClarityKit.done(s)
	# Every carpenter dead: durable at once, by the kind of the deaths.
	s = _world(0)
	d = _d(s)
	Tier2Kit.run(s, 3.0)
	_kill(s, d.carpenters.duplicate(), &"death", &"doom")
	Tier2Kit.run(s, 4.0)
	t.check(d.ledger.durable(Cat.PLACE) and d.ledger.kinds(Cat.PLACE) == [&"death"] and not d.ledger.won(), "both carpenters dead: the place is durable, by death (%s)" % [d.report()])
	ClarityKit.done(s)
	# A discord that ends is a delay, not a break: the carpenters go back and the build resumes.
	s = _world(0)
	d = _d(s)
	Tier2Kit.run(s, 3.0)
	for c in d.carpenters:
		c.sleep(6.0)
	Tier2Kit.run(s, 3.0)
	t.check(d._working() == 0, "asleep: not at work")
	for c in d.carpenters:
		c.wake()
	Tier2Kit.run(s, 12.0)
	t.check(d._working() == 2 and not d.ledger.durable(Cat.PLACE), "they wake and go back to work: a delay, not durable (%d working, %s, %s)" % [d._working(), d.carpenters[0].mind, d.ledger.durable(Cat.PLACE)])
	ClarityKit.done(s)


## A hold breaks a category only while it holds (the ledger never counts it); the walk back past 210 makes it durable (S21).
static func _hold_is_not_durable(t) -> void:
	var s := _world(0)
	var d := _d(s)
	d.timeline._elapsed = 100.0
	d._work = minf(100.0, d._work_need)
	Tier2Kit.run(s, 0.2)
	d.accuser.sleep(20.0)
	_cause(d, &"trance", [], [], [d.accuser])
	Tier2Kit.run(s, 3.0)
	t.check(d._who(d.accuser, d.accuser_stand) == TrialDirector.Who.HELD and d.broken(Cat.PEOPLE) and not d.ledger.durable(Cat.PEOPLE) and d.stars_stopped() == 0,
		"Slumber the Accuser: the people are broken while he sleeps, never durable (%s)" % [d.report()])
	t.check(d.ledger.broke(Cat.PEOPLE, &"trance", false) == &"broken" and not d.ledger.durable(Cat.PEOPLE), "a hold returns broken and never counts (the ledger)")
	ClarityKit.done(s)


## Lifted far from his stand late in the night: his walk back ends after 210, durable by the lift's kind.
static func _lifted_far(t) -> void:
	var s := _world(0)
	var d := _d(s)
	d.timeline._elapsed = 200.0
	d._work = minf(200.0, d._work_need)
	Tier2Kit.run(s, 0.2)
	var far := Vector2(-9.0, 12.0)
	Kit.arrive(d.accuser, far)
	_cause(d, &"vanishing", [], [], [d.accuser])
	Tier2Kit.run(s, 2.0)
	t.check(d.ledger.durable(Cat.PEOPLE) and d.ledger.kinds(Cat.PEOPLE) == [&"vanishing"], "lifted far at 200 s: his walk back is past 210, durable by VANISHING (%s)" % [d.report()])
	ClarityKit.done(s)
	s = _world(0)
	d = _d(s)
	d.timeline._elapsed = 60.0
	d._work = minf(60.0, d._work_need)
	Tier2Kit.run(s, 0.2)
	Kit.arrive(d.accuser, far)
	_cause(d, &"vanishing", [], [], [d.accuser])
	Tier2Kit.run(s, 2.0)
	t.check(not d.ledger.durable(Cat.PEOPLE) and d.broken(Cat.PEOPLE), "lifted far at 60 s: he walks back in time, only broken")
	ClarityKit.done(s)


## The crowd scattered, regathers once; scattered again it is durable (the kind most of the fled were taken by).
static func _crowd_twice(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var crowd: Crowd = s.crowd
	_to(s, 130.0)
	t.check(d.gathering.size() == TrialDirector.CROWD_SIZE, "at 120 s the crowd is called: %d (%d)" % [d.gathering.size(), TrialDirector.CROWD_SIZE])
	for g in d.gathering:
		Kit.arrive(g, d._stand_of(g))
	Tier2Kit.run(s, 0.5)
	t.check(d.in_square() >= TrialDirector.CROWD_NEED and d.holds(Cat.CROWD), "the crowd stands in the square (%d)" % d.in_square())
	var fall: Array[Person] = []
	for k in 8:
		fall.append(d.gathering[k])
	_kill(s, fall, &"sky")
	Tier2Kit.run(s, 2.0)
	t.check(d.broken(Cat.CROWD) and not d.ledger.durable(Cat.CROWD) and d._regather_due >= 0.0, "eight fall: the crowd is scattered, not durable; it will regather")
	Tier2Kit.run(s, TrialDirector.REGATHER_AFTER + 1.0)
	t.check(d._regathered and d._can_stand() >= TrialDirector.CROWD_NEED and not d.ledger.durable(Cat.CROWD), "it regathers once (%d)" % d._can_stand())
	for g in d.gathering:
		Kit.arrive(g, d._stand_of(g))
	var again: Array[Person] = []
	for k in 8:
		again.append(d.gathering[k])
	_kill(s, again, &"fire")
	Tier2Kit.run(s, 2.5)
	t.check(d.ledger.durable(Cat.CROWD) and d.ledger.kinds(Cat.CROWD).has(&"fire") and d.eta(Cat.CROWD) == INF,
		"the crowd scattered twice: durable (%s)" % [d.report()])
	ClarityKit.done(s)
	# Fewer than 15 can stand at 210: durable.
	s = _world(0)
	d = _d(s)
	_to(s, 205.0)
	d._regathered = true
	_kill(s, d.gathering.slice(0, 9), &"fire")
	Tier2Kit.run(s, 3.0)
	t.check(d.ledger.durable(Cat.CROWD), "fewer than 15 can stand at 210: durable")
	ClarityKit.done(s)


## Skylift Hesta out of a gate: the accused category, by VANISHING.
static func _skylift_hesta(t) -> void:
	var s := _world(0)
	var d := _d(s)
	_to(s, 181.0)
	t.check(d._march_started and not d.hesta.inside and not d.escorts[0].inside, "at 180 s Hesta is marched out of the cell with her wardens")
	Kit.arrive(d.hesta, d.hesta_stand)
	var out := ClarityKit.outside_point(d.hesta.ground_pos)
	Tier2Kit.cast(s, "skylift", d.hesta.ground_pos, {"to": out})
	Tier2Kit.run(s, 4.0)
	t.check(Walls.outside(d.hesta.ground_pos) or d.is_leaving(d.hesta) or d._hesta_out, "the beam sets Hesta down outside the walls")
	t.check(d.ledger.durable(Cat.ACCUSED) and d.ledger.kinds(Cat.ACCUSED) == [&"vanishing"] and d.stars_stopped() == 1 and not d.ledger.won(),
		"Skylift Hesta out of a gate: the accused category, VANISHING, one star (%s)" % [d.report()])
	ClarityKit.done(s)
	# Her wardens gone, she runs for a gate by herself.
	s = _world(0)
	d = _d(s)
	_to(s, 181.0)
	Kit.arrive(d.hesta, d.hesta_stand)
	for w in d.escorts:
		(s.crowd as Crowd)._field.kill(w, &"fire")
	Tier2Kit.run(s, 2.0)
	t.check(d._hesta_free and d.broken(Cat.ACCUSED), "her wardens down, Hesta is free and runs for a gate")
	ClarityKit.done(s)


## All the conditions at 210: the trial runs 20 s and the verdict is given; a durable break inside the run stops it.
static func _trial_runs(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var r: Rules = s.rules
	_ready(s)
	t.check(d.holds(Cat.PEOPLE) and d.holds(Cat.PLACE) and d.holds(Cat.CROWD) and d.holds(Cat.ACCUSED), "every condition holds (%s)" % [d.report()])
	Tier2Kit.run(s, 6.0)
	t.check(d.trial_running() and d.trial_left() < TrialDirector.TRIAL_RUN and d.trial_left() > 10.0 and not r.finished, "at 210 s the trial runs, %.1f s to the verdict" % d.trial_left())
	t.check(d.threats().any(func(th: Dictionary) -> bool: return th.get("id", &"") == &"verdict"), "the loss warning counts the verdict down")
	d._durable(Cat.PLACE, &"sky")
	Tier2Kit.run(s, 1.0)
	t.check(not d.trial_running() and d.trial_left() == TrialDirector.TRIAL_RUN, "a durable break at 215 stops it (Review Focus 4)")
	Tier2Kit.run(s, 30.0)
	t.check(not r.finished, "and it never starts again: nothing ends the night but dawn")
	ClarityKit.done(s)
	# A condition that fails inside the run (a hold) stops it; it starts again from nothing.
	s = _world(0)
	d = _d(s)
	r = s.rules
	_ready(s)
	Tier2Kit.run(s, 14.0)
	var was := d.trial_left()
	d.accuser.sleep(3.0)
	Tier2Kit.walk(s, 1.0)
	t.check(not d.trial_running() and not r.finished, "a hold on the Accuser inside the 20 s stops the run (was %.1f)" % was)
	for i in 40:
		Tier2Kit.walk(s, 0.5)
		if d.trial_running():
			break
	t.check(d.trial_running() and d.trial_left() > 18.0 and d.trial_left() > was + 4.0,
		"he wakes and the run begins again from nothing (%.1f, was %.1f)" % [d.trial_left(), was])
	Tier2Kit.run(s, 22.0)
	t.check(r.finished and not r.won and r.over_reason == "verdict", "left alone it ends in the verdict (%s)" % r.over_reason)
	ClarityKit.done(s)


## Two durable categories and the trial's end in one step: the objectives list the stars first, so it is a win.
static func _one_step(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var r: Rules = s.rules
	_ready(s)
	Tier2Kit.run(s, 15.0)
	t.check(d.trial_running() and not r.finished, "the run is under way")
	d._run = TrialDirector.TRIAL_RUN - 0.01
	d._durable(Cat.PLACE, &"sky")
	d._durable(Cat.CROWD, &"fire")
	Tier2Kit.run(s, 0.1)
	t.check(r.finished and r.won and r.over_reason == "trial", "second durable category and the verdict in one step: won (%s %s)" % [r.won, r.over_reason])
	ClarityKit.done(s)


## B3: two categories broken by one kind: one star, no win; a third of another kind wins.
static func _same_kind(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var r: Rules = s.rules
	d._durable(Cat.PLACE, &"sky")
	d._durable(Cat.CROWD, &"sky")
	Tier2Kit.run(s, 1.0)
	t.check(d._durable_count() == 2 and d.stars_stopped() == 1 and not d.ledger.won() and not r.finished, "two of one kind: stars 1/2, not won")
	d._durable(Cat.ACCUSED, &"fire")
	Tier2Kit.run(s, 0.2)
	t.check(d.ledger.won() and d.stars_stopped() == 2 and r.finished and r.won, "a third, of another kind, wins (B3: won() is re-read)")
	ClarityKit.done(s)


static func _hesta_dead(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var r: Rules = s.rules
	_to(s, 185.0)
	t.check(d.tags().any(func(m: MapTag) -> bool: return m.label == "HESTA - DO NOT KILL" and m.edge), "Hesta carries a DO NOT KILL tag, pointed at")
	(s.crowd as Crowd)._field.kill(d.hesta, &"fire")
	Tier2Kit.run(s, 1.0)
	t.check(r.finished and not r.won and r.over_reason == "hesta", "Hesta killed: lost, reason hesta (%s)" % r.over_reason)
	t.check(ResultsScreen.title_for(false, "hesta", MissionBook.trial()) == "HESTA IS DEAD" and ResultsScreen.title_for(true, "trial", MissionBook.trial()) == "THE ADVOCATE",
		"the results titles")
	ClarityKit.done(s)


## Nobody acts: the world runs, the trial gathers its conditions and the verdict is given at about 230 s.
static func _do_nothing(t) -> void:
	var s := _world(0)
	var r: Rules = s.rules
	var d := _d(s)
	Tier2Kit.walk(s, 205.0)
	t.check(not r.finished and d.holds(Cat.PEOPLE) == (d._slot(&"accuser").holder != null), "nothing ends before the trial")
	var seen := d.in_square()
	Tier2Kit.walk(s, 38.0)
	t.check(r.finished and not r.won and r.over_reason == "verdict", "doing nothing: lost by the verdict near 230 s (%s at %.1f, %d in the square at 205)" % [r.over_reason, d.clock(), seen])
	ClarityKit.done(s)


static func _town_knows(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var crowd: Crowd = s.crowd
	var before := d.wardens.size()
	crowd.suspicion.known = true
	Tier2Kit.run(s, 0.5)
	t.check(before == TrialDirector.WARDENS_ROUND and d.wardens.size() == before * 2, "the town knows: the wardens round the square double (%d -> %d)" % [before, d.wardens.size()])
	Tier2Kit.walk(s, 6.0)
	t.check(d.wardens.size() == before * 2, "they double once")
	t.check(d.hesta.inside and d.escorts[0].inside and d.escorts[1].inside and d.magistrate.inside,
		"the alarm leaves Hesta, her wardens and the Magistrate where they are, indoors, until their time")
	ClarityKit.done(s)


## S9: a stall is neither blightable nor windowed, so Blight reaches the platform through the director; it records PLAGUE itself.
static func _blight(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var at := d.platform.center() + Vector2(0.3, 0.0)
	t.check(d.blight_target(at) == d.platform.center(), "Blight finds the platform through the director")
	t.check(d.blighted(at) and not d._standing_now(), "Blight rots it")
	Tier2Kit.run(s, 2.0)
	t.check(d.broken(Cat.PLACE) and not d.ledger.durable(Cat.PLACE), "the rot breaks the place once")
	Tier2Kit.run(s, TrialDirector.REBUILD_START + 1.0)
	t.check(d._standing_now() and d.blight_target(d.platform.center()) != Vector2.INF, "the carpenters raise it again")
	d.blighted(d.platform.center())
	Tier2Kit.run(s, 2.0)
	t.check(d.ledger.durable(Cat.PLACE) and d.ledger.kinds(Cat.PLACE) == [&"plague"], "rotted twice: durable, PLAGUE (%s)" % [d.report()])
	ClarityKit.done(s)


## S25: edge arrows on the Accuser and the Magistrate (once out), the platform, Hesta; the countdowns; clear of the HUD stack.
static func _tags(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var cam := TrialDirector.CAMERA_AT
	t.check(Kit.edged(d, "ACCUSER") and Kit.edged(d, "PLATFORM"), "the Accuser and the platform are pointed at")
	var hall_tag := false
	for m in d.tags():
		hall_tag = hall_tag or (m.label.begins_with("HALL - MAGISTRATE WALKS IN") and m.edge)
	var cell_tag := false
	for m in d.tags():
		cell_tag = cell_tag or (m.label.begins_with("CELL - HESTA MARCHED IN") and m.edge and m.label.ends_with("DO NOT KILL"))
	t.check(hall_tag and cell_tag, "the Hall and the cell are marked with their countdowns")
	var trial_tag := false
	for m in d.tags():
		trial_tag = trial_tag or m.label.begins_with("TRIAL IN")
	t.check(trial_tag, "the trial's countdown shows before it runs")
	_to(s, 205.0)
	t.check(Kit.edged(d, "MAGISTRATE") and Kit.edged(d, "HESTA - DO NOT KILL"), "the Magistrate and Hesta are pointed at once they are out")
	var bad := PackedStringArray()
	for m in d.tags():
		if not m.edge and not Kit.clear_of_stack(m.at, cam, Kit.STACK):
			bad.append(m.label)
	t.check(bad.is_empty(), "the unarrowed marks stand clear of the HUD stack (%s)" % ", ".join(bad))
	_ready(s)
	Tier2Kit.run(s, 5.0)
	var verdict_tag := false
	for m in d.tags():
		verdict_tag = verdict_tag or m.label.begins_with("VERDICT IN")
	t.check(verdict_tag and d.strip_rows().any(func(r: Dictionary) -> bool: return r.label == "The verdict is given"), "the verdict's countdown shows on the map and the strip")
	_kill(s, [d.accuser], &"sky")
	Tier2Kit.run(s, 22.0)
	var dep := false
	for m in d.tags():
		dep = dep or (m.label == "DEPUTY ACCUSER" and m.edge)
	t.check(dep, "his deputy is pointed at too")
	ClarityKit.done(s)


## Freed-body rule: a body freed after its death fade is still listed; every read and step skips it (no runtime error), whoever he was.
## The Trial's steps and hint lines (verbs only, no power named, Hesta plainly DO NOT KILL, fitting the plate) and the two banners.
static func _words(t) -> void:
	var d := TrialDirector.new()
	var phases := d.hint_phases()
	var steps := MissionSteps.steps("trial")
	var long := PackedStringArray()
	for st: Dictionary in steps:
		if String(st.t).length() > MissionSteps.MAX_LABEL:
			long.append(String(st.t))
	t.check(phases == PackedStringArray(["", "one"]) and steps.size() == phases.size() and long.is_empty(), "a step for each phase, labels short (%s)" % ", ".join(long))
	var wide := PackedStringArray()
	var named := PackedStringArray()
	var texts: Array[String] = []
	for ph in phases:
		var line := MissionHints.line("trial", ph)
		texts.append(line)
		if line == "" or UiTheme.wrap(line, Hud.HINT_W, UiTheme.TEXT_S).size() > Hud.HINT_LINES:
			wide.append("'%s'" % ph)
		for pw: Dictionary in PowerBook.POWERS:
			if line.to_lower().contains(String(pw.name).to_lower()):
				named.append(String(pw.name))
	t.check(wide.is_empty() and named.is_empty() and MissionVerbs.named_in(texts[0]).size() >= 3, "the lines fit the plate, name verbs and no power (%s %s)" % [", ".join(wide), ", ".join(named)])
	t.check(texts[0].to_lower().contains("hesta") and texts[0].to_lower().contains("never kill"), "Hesta reads plainly: never kill her")
	var fat := PackedStringArray()
	for b: String in [TrialDirector.SAME_BANNER, TrialDirector.COMES_BANNER]:
		if UiTheme.wrap(b, Hud.HINT_W, UiTheme.TEXT_S).size() > Hud.HINT_LINES:
			fat.append(b)
	t.check(fat.is_empty() and TrialDirector.SAME_BANNER == "THE SAME SIGN TWICE - BREAK IT ANOTHER WAY" and TrialDirector.COMES_BANNER == "ANOTHER COMES - STOP HIM TOO",
		"the banners are the brief's and fit the plate (%s)" % ", ".join(fat))
	var s := _world(0)
	var w := _d(s)
	t.check(w.hint_phase() == "", "no category durable: the first phase")
	w._durable(Cat.PLACE, &"sky")
	t.check(w.hint_phase() == "one", "one durable: phase one")
	ClarityKit.done(s)


## Each why-not fires for its case and says nothing when the cast would count.
static func _why_not(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var acc := d.accuser.ground_pos
	t.check(d.why_not("doom", acc) == TrialDirector.COMES_BANNER, "a kill on a person whose replacement is unused: ANOTHER COMES (%s)" % d.why_not("doom", acc))
	t.check(d.why_not("doom", d.platform.center()) == "" or d.why_not("doom", Vector2(40.0, 40.0)) == "", "a cast far from every part says nothing")
	t.check(d.why_not("smite", d.platform.center()) == "", "a strike on the platform could count: nothing")
	_kill(s, [d.accuser], &"death", &"doom")
	Tier2Kit.run(s, 22.0)
	var dep := d._slot(&"accuser").repl as Person
	t.check(d.why_not("doom", dep.ground_pos) == "", "his deputy is the last answer: killing him counts, nothing said")
	ClarityKit.done(s)
	s = _world(0)
	d = _d(s)
	_to(s, 130.0)
	for g in d.gathering:
		Kit.arrive(g, d._stand_of(g))
	var at: Vector2 = d.gathering[0].ground_pos
	t.check(d.why_not("smite", at) == "", "nothing durable yet: nothing said")
	d._durable(Cat.PLACE, &"sky")
	t.check(d.why_not("smite", at) == TrialDirector.SAME_BANNER, "the only kind of the broken category, on another category: THE SAME SIGN TWICE (%s)" % d.why_not("smite", at))
	t.check(d.why_not("ember", at) == "" and d.why_not("scatter", at) == "", "another kind counts (a fire, an earthquake): nothing said")
	ClarityKit.assert_read_only(t, s, "The Trial's why_not")
	ClarityKit.done(s)


static func _freed_bodies(t) -> void:
	var s := _world(0)
	var d := _d(s)
	_ready(s)
	var gone: Array[Person] = [d.gathering[0], d.gathering[1], d.carpenters[0], d.escorts[0], d.escort_of_accuser[0], d.wardens[0]]
	for p in gone:
		Kit.free_body(s, p)
	Tier2Kit.walk(s, 3.0)
	d.tags()
	d.strip_rows()
	d.threats()
	d.report()
	d.holds(Cat.CROWD)
	d.eta(Cat.PLACE)
	t.check(d.in_square() == TrialDirector.CROWD_SIZE - 2 and d.stars_stopped() == 0, "freed bodies are skipped by every step and read (%d in the square)" % d.in_square())
	var slot := d._slot(&"accuser")
	var old := slot.orig as Person
	Kit.free_body(s, old)
	Tier2Kit.walk(s, 3.0)
	d.tags()
	t.check(slot.repl != null and int(slot.stage) == 1, "the Accuser's freed body is a loss: his deputy is called")
	Kit.free_body(s, d.hesta)
	Tier2Kit.walk(s, 2.0)
	d.tags()
	d.holds(Cat.ACCUSED)
	t.check((s.rules as Rules).finished and (s.rules as Rules).over_reason == "hesta", "Hesta's freed body is her death: lost (%s %s %s)" % [(s.rules as Rules).finished, (s.rules as Rules).over_reason, d._hesta_dead])
	ClarityKit.done(s)


static func _read_only(t) -> void:
	var s := _world(0)
	var d := _d(s)
	_ready(s)
	Tier2Kit.run(s, 3.0)
	ClarityKit.assert_read_only(t, s, "The Trial")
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
		d.trial_left()
		d.eta(Cat.PEOPLE)
		d.eta(Cat.PLACE)
		d.eta(Cat.CROWD)
		d.eta(Cat.ACCUSED)
		d.holds(Cat.PEOPLE)
		d.broken(Cat.CROWD)
		d.in_square()
		d.report()
		d.route_points()
	t.check(ClarityKit.snapshot(s) == before and d.witness_log.events().size() == log_before, "the director's reads change nothing")
	ClarityKit.done(s)


## The gap between two footprints (0 when they touch or overlap).
static func _gap(a: Rect2, b: Rect2) -> float:
	var dx := maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dy := maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return Vector2(dx, dy).length()


## The collapse rule (t2review A, spec §1.4): the Hall brought down on the Magistrate is a people break of the kind of the act that felled it.
static func _hall_falls(t) -> void:
	var s := _world(0)
	var d := _d(s)
	Tier2Kit.run(s, 0.5)
	var m := d.magistrate
	t.check(m.inside and d.held_in(m) == d.hall, "the Magistrate is held in the Hall")
	d.hall.destroy(d.hall.center(), &"smite")
	_cause(d, &"sky", [], [d.hall])
	Tier2Kit.run(s, TrialDirector.GRACE + 1.0)
	var slot := d._slot(&"magistrate")
	t.check(not _alive(m) and d.collapsed_in(m) == d.hall, "the Hall's fall kills the Magistrate")
	t.check(d.broken(Cat.PEOPLE) and slot.repl != null and bool(slot.kind_read) and StringName(slot.kind_a) == &"sky",
		"people broken, kind of the act that felled it (%s, %s)" % [slot.kind_a, d.report()])
	ClarityKit.done(s)


## The collapse rule (t2review A, spec §1.3-1.4): Hesta in her cell dies when the Watch House falls -- lost "hesta" -- and the house carried her
## DO NOT DESTROY tag, and a cast that would fell it says so; teardown leaves no listener behind.
static func _watch_house_falls(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var r: Rules = s.rules
	Tier2Kit.run(s, 0.5)
	var house := d._building_at(Places.at(&"barracks"))
	t.check(house != null and d.held_in(d.hesta) == house and d.escorts.all(func(e: Person) -> bool: return d.held_in(e) == house),
		"Hesta and her wardens are held in the Watch House")
	var tags := d.inside_tags()
	t.check(tags.size() == 1 and tags[0].label == "HESTA INSIDE - DO NOT DESTROY" and tags[0].at == house.center(),
		"the house carries Hesta's tag (%s)" % [tags.map(func(m: MapTag) -> String: return m.label)])
	t.check(d.why_not("smite", house.center()) == MissionDirector.COLLAPSE_BANNER, "a cast that would fell the Watch House says SOMEONE YOU NEED IS INSIDE")
	t.check(d.why_not("slumber", house.center()) == "", "a cast that fells nothing says nothing of her")
	house.destroy(house.center(), &"smite")
	Tier2Kit.run(s, 1.0)
	t.check(not _alive(d.hesta) and r.finished and not r.won and r.over_reason == "hesta",
		"the Watch House's fall kills Hesta: lost 'hesta' (%s)" % r.over_reason)
	t.check(d.inside_tags().is_empty(), "no tag on a fallen house")
	var env: EnvironmentField = s.env
	r.teardown()
	t.check(not env.structure_destroyed.is_connected(d._on_held_fall), "Rules.teardown(): no collapse listener left")
	ClarityKit.done(s)


## One blast never both breaks the Magistrate and kills Hesta (spec §4): the Hall stands >= 8 from the Watch House on every layout.
static func _hall_apart(t) -> void:
	var bad := PackedStringArray()
	for i in TrialDirector.LAYOUTS.size():
		var s := _world(i)
		var d := _d(s)
		var house := d._building_at(Places.at(&"barracks"))
		var gap := _gap(d.hall.footprint, house.footprint) if d.hall != null and house != null else -1.0
		if gap < 8.0:
			bad.append("%d: %.1f" % [i, gap])
		ClarityKit.done(s)
	t.check(bad.is_empty(), "the Hall stands >= 8 from the Watch House on every layout (%s)" % ", ".join(bad))


## The painted platform (t2review D): a MARKET_STALL of role platform tagged gpt_trial_platform, drawn from that set with its damaged and ruins
## stills; the gameplay of a stall is kept (Skylift takes it, fire and Blight reach it, health 25); it is no dwelling.
static func _platform_art(t) -> void:
	var s := _world(0)
	var d := _d(s)
	var p := d.platform
	t.check(p.kind == Structure.Kind.MARKET_STALL and p.role == &"platform" and p.art_tag == &"gpt_trial_platform"
		and p.footprint.size.is_equal_approx(Vector2(1.0, 0.7)) and is_equal_approx(p.height, TrialDirector.PLATFORM_H),
		"the platform is a MARKET_STALL of role platform with tag gpt_trial_platform, 1.0 x 0.7, height 10")
	t.check(is_equal_approx(p.max_hp, 25.0), "its health stays 25 (%s)" % p.max_hp)
	t.check(SpriteArt.name_for(p) == "gpt_trial_platform", "SpriteArt draws gpt_trial_platform for it (%s)" % SpriteArt.name_for(p))
	t.check(p.sprite.get("name", "") == "gpt_trial_platform" and p.sprite.stills.has(&"damaged") and p.sprite.stills.has(&"ruins"),
		"the set has its damaged and ruins stills")
	p.damage(p.max_hp * 0.4, p.center() + Vector2(-3, -3), &"blast")
	t.check(p.sprite_state() == &"damaged", "hit, it shows the damaged still (%s)" % p.sprite_state())
	p.destroy(p.center() + Vector2(-3, -3), &"blast")
	for i in 120:
		p._process(1.0 / 60.0)
	t.check(p.sprite_state() == &"ruins", "destroyed, the ruins (%s)" % p.sprite_state())
	t.check(SkyliftFx.TAKES.has(p.kind), "Skylift still takes it (a MARKET_STALL)")
	t.check(not HouseRegistry.dwelling(d.platform) and d._house_near(p.center()) != p, "it is no dwelling: HouseRegistry and _house_near skip it")
	ClarityKit.done(s)
	# Fire and Blight still reach it; Skylift taking it breaks the place.
	s = _world(1)
	d = _d(s)
	t.check(d.blight_target(d.platform.center()) == d.platform.center(), "Blight still reaches it")
	d.platform.ignite(Vector2.ZERO, 5.0)
	d.platform.damage(d.platform.max_hp, d.platform.center(), &"fire")
	Tier2Kit.run(s, 2.0)
	t.check(not d._standing_now() and d.broken(Cat.PLACE), "fire still brings it down")
	ClarityKit.done(s)
	s = _world(2)
	d = _d(s)
	(s.env as EnvironmentField).remove(d.platform, true, true)
	Tier2Kit.run(s, 2.0)
	t.check(d.platform.taken and d.broken(Cat.PLACE), "lifted away (taken), it breaks the place")
	ClarityKit.done(s)


## The Magistrate presides from the deck (Rulings R-T2, R-T3).
static func _deck(t) -> void:
	var s := _world(0)
	var d := _d(s)
	_to(s, 205.0)
	var m := d.magistrate
	var slot := d._slot(&"magistrate")
	if m.inside:
		d._bring_out(m, slot.stand)
	Kit.arrive(m, slot.stand)
	m.go_duty(slot.stand)
	Tier2Kit.run(s, 3.0)
	t.check(d.on_deck(m) and m.deck_of == d.platform and is_equal_approx(m.deck_h, TrialDirector.DECK_H)
		and m.ground_pos.distance_to(d.platform_at) < 0.05, "he climbs the stair and presides from the deck, drawn raised (%s, %s)" % [m.deck_h, m.ground_pos])
	t.check(d.holds(Cat.PEOPLE) or d._who(m, slot.stand) == TrialDirector.Who.PRESENT, "on the deck he is present")
	# Held from being called back; a quiet minute keeps him there.
	Tier2Kit.run(s, 3.0)
	t.check(d.on_deck(m) and m.ground_pos.distance_to(d.platform_at) < 0.05, "nothing calls him down")
	# Killed on the deck: as on the ground.
	(s.crowd as Crowd)._field.kill(m, &"fire")
	Tier2Kit.run(s, 0.5)
	t.check(not _alive(m) and not d.on_deck(m) and is_zero_approx(m.deck_h) and m.deck_of == null and m.ground_pos.distance_to(d.platform_at) > 0.5,
		"killed on the deck, he dies and is laid in front of the stair (%s)" % m.ground_pos)
	ClarityKit.done(s)
	# A platform that burns, rots or is lifted under him throws him down dazed, alive.
	for how in ["burn", "rot", "lift"]:
		s = _world(0)
		d = _d(s)
		_to(s, 165.5)
		for k in d.carpenters.size():
			Kit.arrive(d.carpenters[k], d._carp_stands[k])
		m = d.magistrate
		slot = d._slot(&"magistrate")
		if m.inside:
			d._bring_out(m, slot.stand)
		Kit.arrive(m, slot.stand)
		m.go_duty(slot.stand)
		Tier2Kit.run(s, 2.2)
		var first := d.platform
		match how:
			"burn":
				first.destroy(first.center() + Vector2(0.0, 2.0), &"fire")
			"rot":
				d.blighted(first.center())
			"lift":
				(s.env as EnvironmentField).remove(first, true, true)
		Tier2Kit.run(s, 0.3)
		t.check(_alive(m) and not d.on_deck(m) and is_zero_approx(m.deck_h) and m.deck_of == null
			and m.ground_pos.distance_to(d.magistrate_stand) < 0.5 and d.dazed(m),
			"a platform %s under him throws him down beside the stair, alive and dazed (%s)" % [how, m.ground_pos])
		Tier2Kit.run(s, TrialDirector.DAZE_SECONDS + 0.5)
		t.check(not d.dazed(m) and _alive(m), "%s: the daze lasts DAZE_SECONDS, then it is over" % how)
		Tier2Kit.run(s, TrialDirector.REBUILD_START + 3.0)
		d._work = d._work_need
		Tier2Kit.run(s, 3.0)
		t.check(d.platform != first and d.on_deck(m), "%s: the platform rebuilt, he climbs back up (%s)" % [how, d.report()])
		ClarityKit.done(s)
	# One strike that kills him on the deck and fells the platform does both, one kind, and is no win.
	s = _world(0)
	d = _d(s)
	_to(s, 205.0)
	m = d.magistrate
	slot = d._slot(&"magistrate")
	if m.inside:
		d._bring_out(m, slot.stand)
	Kit.arrive(m, slot.stand)
	m.go_duty(slot.stand)
	Tier2Kit.run(s, 3.0)
	t.check(d.on_deck(m), "the Magistrate stands on the deck")
	(s.crowd as Crowd)._field.kill(m, &"smite")
	d.platform.destroy(d.platform.center(), &"smite")
	Tier2Kit.run(s, 0.1)
	_cause(d, &"sky", [m], [d.platform])
	Tier2Kit.run(s, TrialDirector.GRACE + 3.0)
	t.check(not _alive(m) and not d._standing_now() and d.broken(Cat.PEOPLE) and d.broken(Cat.PLACE),
		"one strike killing him on the deck and felling the platform breaks people and place")
	t.check(not d.ledger.won(), "both of one kind: not won (%s)" % [d.report()])
	ClarityKit.done(s)
	# Late in the night nothing can be rebuilt or replaced: the same strike is durable on both, one kind -- and one act of another kind on any
	# condition then wins (R-T3: the reward for waiting; the gate's two categories of two different kinds).
	s = _world(0)
	d = _d(s)
	_to(s, 205.0)
	m = d.magistrate
	slot = d._slot(&"magistrate")
	if m.inside:
		d._bring_out(m, slot.stand)
	Kit.arrive(m, slot.stand)
	m.go_duty(slot.stand)
	Tier2Kit.run(s, 3.0)
	(s.crowd as Crowd)._field.kill(m, &"smite")
	d.platform.destroy(d.platform.center(), &"smite")
	Tier2Kit.run(s, 0.1)
	_cause(d, &"sky", [m], [d.platform])
	Tier2Kit.run(s, TrialDirector.GRACE + TrialDirector.NAME_WAIT + 2.0)
	t.check(d.ledger.durable(Cat.PEOPLE) and d.ledger.durable(Cat.PLACE) and not d.ledger.won() and d.stars_stopped() == 1,
		"late, the one strike is durable on both of one kind: one star, not won (%s)" % [d.report()])
	d.ledger.broke(Cat.CROWD, &"fire", true)
	t.check(d.ledger.won() and d.stars_stopped() == 2, "then an act of another kind on any condition wins (%s)" % [d.report()])
	ClarityKit.done(s)
