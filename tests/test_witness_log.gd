extends RefCounted
## WitnessLog (Tier 2 groundwork, pre-flight B1-B4): one event per sign, its witnesses by the sight of its class, the killed as its victims
## and never its witnesses, and the log changes nothing in the world.

const ClarityKit := preload("res://tests/clarity_kit.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
const Tier2Kit := preload("res://tests/tier2_kit.gd")


## Every event of every world, counted before the world is freed (its bodies go with it): [events, victims, victims among witnesses].
static var _tally := [0, 0, 0]


static func run(t) -> void:
	_tally = [0, 0, 0]
	_smite(t)
	_doom(t)
	_death_mark(t)
	_inside_blast(t)
	_quiet(t)
	t.check(_tally[0] > 0 and _tally[1] > 0 and _tally[2] == 0,
		"no victim is a witness (%d events, %d victims, %d both)" % _tally)
	_teardown(t)
	_read_only(t)


## A Warning world with a WitnessLog on it (s.log).
static func _world() -> Dictionary:
	var s := ClarityKit.world(MissionBook.warning())
	s["log"] = WitnessLog.new().setup(s.rules, s.crowd)
	return s


static func _done(s: Dictionary) -> void:
	for e in (s.log as WitnessLog).events():
		_tally[0] += 1
		for v: Person in e.victims:
			_tally[1] += 1
			if (e.witnesses as Array).has(v):
				_tally[2] += 1
	(s.log as WitnessLog).teardown()
	ClarityKit.done(s)


static func _run(s: Dictionary, seconds: float) -> void:
	Tier2Kit.run(s, seconds, (s.log as WitnessLog).step)


## The first `n` citizens out of doors and alive, in crowd order.
static func _citizens(s: Dictionary, n: int) -> Array[Person]:
	var out: Array[Person] = []
	for p in (s.crowd as Crowd).citizens:
		if is_instance_valid(p) and p.is_alive() and not p.inside:
			out.append(p)
			if out.size() == n:
				break
	return out


## Walkable ground with nobody but `but` within 3.5 of it (a lone victim and his chosen witnesses).
static func _clear_ground(s: Dictionary, but: Array[Person]) -> Vector2:
	var crowd: Crowd = s.crowd
	for ix in range(-12, 13):
		for iy in range(-12, 13):
			var at := Vector2(ix, iy) * 1.0
			if not crowd._grid.walkable(at) or not crowd._grid.walkable(at + Vector2(1.2, 0.0)) or not crowd._grid.walkable(at + Vector2(-1.7, 0.0)):
				continue
			var clear := true
			for list: Array[Person] in [crowd.citizens, crowd.soldiers]:
				for p in list:
					if clear and is_instance_valid(p) and not but.has(p) and not p.inside and p.ground_pos.distance_to(at) <= 3.5:
						clear = false
			if clear:
				return at
	return Vector2.ZERO


static func _of_kind(events: Array[Dictionary], kind: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in events:
		if e.kind == kind:
			out.append(e)
	return out


static func _smite(t) -> void:
	var s := _world()
	var people := _citizens(s, 4)
	var v := people[0]
	var at := v.ground_pos
	Kit.arrive(v, at)
	var near: Array[Person] = []
	for i in range(1, 4):
		Kit.arrive(people[i], at + Vector2.RIGHT.rotated(TAU * i / 3.0) * 2.0)
		near.append(people[i])
	Tier2Kit.cast(s, "smite", at)
	_run(s, 2.0)
	var events := (s.log as WitnessLog).events()
	var sky := _of_kind(events, &"sky")
	t.check(sky.size() == 1 and _of_kind(events, &"death").is_empty() and not v.is_alive() and sky[0].victims.has(v),
		"a Smite kill logs one SKY event, not a DEATH (%d events, %d sky)" % [events.size(), sky.size()])
	if sky.size() == 1:
		var saw := 0
		for p in near:
			if p.is_alive() and (sky[0].witnesses as Array).has(p):
				saw += 1
		t.check(saw == 3 and sky[0].key == "smite" and sky[0].has("factions"),
			"those 2.0 from the bolt saw it (%d of 3), keyed smite, factions reserved" % saw)
	_done(s)


static func _doom(t) -> void:
	var s := _world()
	var people := _citizens(s, 3)
	var v := people[0]
	Kit.arrive(v, _clear_ground(s, people))
	# The user's ruling of 2026-12-01 (Crowd._doom_witness()): the doom's own dusk does not shorten its deaths' witnesses -- by day one 1.2 off
	# sees it (inside 1.5, outside the dusk's 0.9); one 1.7 off does not.
	Kit.arrive(people[1], v.ground_pos + Vector2(1.2, 0.0))
	Kit.arrive(people[2], v.ground_pos + Vector2(-1.7, 0.0))
	Tier2Kit.cast(s, "doom", v.ground_pos)
	_run(s, 2.0)
	var events := (s.log as WitnessLog).events()
	t.check(events.size() == 1 and events[0].kind == &"death" and events[0].key == "doom" and events[0].victims.has(v),
		"a Silent Doom kill logs DEATH (%d events)" % events.size())
	var dusk := (s.crowd as Crowd).dusk
	t.check(events.size() == 1 and (events[0].victims as Array).size() == 1 and (events[0].witnesses as Array).has(people[1]) and not (events[0].witnesses as Array).has(people[2])
		and dusk != null and dusk.count() > 0 and dusk.passed_over == 0,
		"its own dusk is passed over: seen from 1.2 by day, not from 1.7, and the ledger's pass is put back")
	_done(s)


static func _death_mark(t) -> void:
	var s := _world()
	var v := _citizens(s, 1)[0]
	Kit.arrive(v, v.ground_pos)
	Tier2Kit.cast(s, "deathmark", v.ground_pos)
	_run(s, 6.0)
	var events := (s.log as WitnessLog).events()
	var deaths := _of_kind(events, &"death")
	t.check(events.size() == 1 and deaths.size() == 1 and float(deaths[0].time) >= DeathMarkFx.MARK_TIME - Tier2Kit.DT and deaths[0].victims.has(v),
		"a Death Mark death logs DEATH when the body falls (%d events, at %.2f s)" % [events.size(),
			float(deaths[0].time) if deaths.size() > 0 else -1.0])
	_done(s)


## Review Focus 2 (B1: the killed are no witnesses): five standing inside the bolt's kill radius see nothing of it.
static func _inside_blast(t) -> void:
	var s := _world()
	var five := _citizens(s, 5)
	var at := five[0].ground_pos
	for i in five.size():
		Kit.arrive(five[i], at + Vector2.RIGHT.rotated(TAU * i / 5.0) * (0.0 if i == 0 else 0.15))
	Tier2Kit.cast(s, "smite", at)
	_run(s, 2.0)
	var sky := _of_kind((s.log as WitnessLog).events(), &"sky")
	var saw := 0
	var dead := 0
	for p in five:
		if sky.size() == 1 and (sky[0].witnesses as Array).has(p):
			saw += 1
		if sky.size() == 1 and (sky[0].victims as Array).has(p):
			dead += 1
	t.check(sky.size() == 1 and saw == 0 and dead == 5,
		"a crowd wholly inside the blast has no witnesses there (%d saw, %d of 5 victims)" % [saw, dead])
	_done(s)


## B1/B2: a quiet cast logs at the cast, kills no one, and is seen to Suspicion.QUIET_SIGN_SIGHT.
static func _quiet(t) -> void:
	var s := _world()
	var people := _citizens(s, 3)
	var at := people[0].ground_pos + Vector2(0.5, 0.0)
	Kit.arrive(people[0], at + Vector2(3.0, 0.0))
	Kit.arrive(people[1], at + Vector2(0.0, Suspicion.QUIET_SIGN_SIGHT + 2.0))
	Tier2Kit.cast(s, "wisp", at)
	var events := (s.log as WitnessLog).events()
	var ok: bool = events.size() == 1 and events[0].kind == &"wonder" and (events[0].victims as Array).is_empty()
	t.check(ok and (events[0].witnesses as Array).has(people[0]) and not (events[0].witnesses as Array).has(people[1]),
		"a quiet cast logs at the cast: its lured subject 3.0 away saw it, one %.1f away did not (%d events)" % [Suspicion.QUIET_SIGN_SIGHT + 2.0, events.size()])
	_done(s)


## S22: after teardown() the log hears nothing more.
static func _teardown(t) -> void:
	var s := _world()
	var log_ := s.log as WitnessLog
	log_.teardown()
	var v := _citizens(s, 1)[0]
	Tier2Kit.cast(s, "doom", v.ground_pos)
	Tier2Kit.cast(s, "wisp", v.ground_pos + Vector2(3.0, 0.0))
	_run(s, 2.0)
	t.check(log_.events().is_empty(), "teardown() lets go of every signal (%d events)" % log_.events().size())
	ClarityKit.done(s)


## Global Constraints, Read-only: a world with the log and one without, the same casts, the same night.
static func _read_only(t) -> void:
	var snaps := []
	for with_log in [true, false]:
		var s := _world() if with_log else ClarityKit.world(MissionBook.warning())
		var tick: Callable = (s.log as WitnessLog).step if with_log else Callable()
		var people := _citizens(s, 2)
		Tier2Kit.cast(s, "smite", people[0].ground_pos)
		Tier2Kit.cast(s, "doom", people[1].ground_pos)
		Tier2Kit.run(s, 5.0, tick)
		snaps.append(ClarityKit.snapshot(s))
		if with_log:
			t.check(not (s.log as WitnessLog).events().is_empty(), "the logged world logged its casts")
			_done(s)
		else:
			ClarityKit.done(s)
	t.check(snaps[0] == snaps[1], "WitnessLog is read-only")
