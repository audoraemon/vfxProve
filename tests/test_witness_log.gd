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
	_factions(t)
	_subjects(t)
	_buildings(t)
	_causes(t)
	_hits(t)
	_later_subjects(t, 1.0)
	_later_subjects(t, 0.3)
	_cross_kind(t, "slumber", "wisp", {"mode": "enthrall"})
	_cross_kind(t, "slumber", "madness")
	_cross_kind(t, "slumber", "whisper")
	_cross_kind(t, "slumber", "discord")
	_cross_kind(t, "slumber", "oath")
	_cross_kind(t, "oath", "wisp", {"mode": "enthrall"})
	_effect_map(t)
	_two_dooms(t)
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


## Walkable ground with no one within 6 and no building within 2.5 of it (a stall's own place).
static func _open_ground(s: Dictionary) -> Vector2:
	var env: EnvironmentField = s.env
	var crowd: Crowd = s.crowd
	for ix in range(-20, 21):
		for iy in range(-20, 21):
			var at := Vector2(ix, iy) * 1.0
			if not crowd._grid.walkable(at):
				continue
			var open := true
			for k in 8:
				if env.blocked(at + Vector2.RIGHT.rotated(TAU * k / 8.0) * 2.5, 0.0) or env.blocked(at, 0.4):
					open = false
			for list: Array[Person] in [crowd.citizens, crowd.soldiers]:
				for p in list:
					if open and is_instance_valid(p) and not p.inside and p.ground_pos.distance_to(at) <= 6.0:
						open = false
			if open:
				return at
	return Vector2.INF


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


## A stall standing on clear ground at `at`.
static func _stall(s: Dictionary, at: Vector2) -> Structure:
	return (s.env as EnvironmentField).add_structure(Rect2(at - Vector2(0.45, 0.35), Vector2(0.9, 0.7)), 10.0, Structure.Kind.MARKET_STALL)


## Plan 2 groundwork: each faction's nearest living, out-of-doors member within the event's sight; the victim is neither.
static func _factions(t) -> void:
	var s := _world()
	var people := _citizens(s, 6)
	var v := people[0]
	var at := v.ground_pos
	Kit.arrive(v, at)
	var side_a: Array[Person] = [v, people[1], people[2]]
	var side_b: Array[Person] = [people[3], people[4]]
	var far: Array[Person] = [people[5]]
	Kit.arrive(people[1], at + Vector2(0.0, 3.0))
	Kit.arrive(people[2], at + Vector2(0.0, 2.2))
	Kit.arrive(people[3], at + Vector2(2.6, 0.0))
	Kit.arrive(people[4], at + Vector2(-2.2, 0.0))
	Kit.arrive(people[5], at + Vector2(0.0, -60.0))
	(s.log as WitnessLog).set_factions({&"a": side_a, &"b": side_b, &"c": far, &"d": [] as Array[Person]})
	Tier2Kit.cast(s, "smite", at)
	_run(s, 2.0)
	var sky := _of_kind((s.log as WitnessLog).events(), &"sky")
	if sky.size() == 1:
		var f: Dictionary = sky[0].factions
		t.check(not v.is_alive() and f.get(&"a") == people[2] and f.get(&"b") == people[4] and people[2].is_alive() and people[4].is_alive(),
			"factions: a Smite on a man of side A logs the nearest of side B and of side A; the victim is neither")
		t.check(f.has(&"c") and f[&"c"] == null and f.has(&"d") and f[&"d"] == null,
			"a faction with no member in the event's sight logs null")
	else:
		t.check(false, "factions: one sky event (%d)" % sky.size())
		t.check(false, "a faction with no member in sight logs null")
	_done(s)


## B2: the people a quiet cast took without killing are its subjects.
static func _subjects(t) -> void:
	var s := _world()
	var people := _citizens(s, 3)
	var at := people[0].ground_pos
	for i in people.size():
		Kit.arrive(people[i], at + Vector2(float(i), 0.0))
	Tier2Kit.cast(s, "slumber", at)
	_run(s, 1.0)
	var events := (s.log as WitnessLog).events()
	var asleep: Array[Person] = []
	for p in people:
		if p.mind == Person.Mind.ASLEEP:
			asleep.append(p)
	var ok: bool = events.size() == 1 and not asleep.is_empty() and events[0].kind == &"trance"
	if ok:
		for p in asleep:
			ok = ok and (events[0].subjects as Array).has(p) and (events[0].witnesses as Array).has(p)
	for p: Person in events[0].subjects if events.size() == 1 else []:
		ok = ok and p.mind == Person.Mind.ASLEEP
	t.check(ok,
		"a Slumber's sleepers are its subjects (and its witnesses, B2) (%d events, %d asleep)" % [events.size(), asleep.size()])
	_done(s)


## Buildings: a Smite's stall joins the SKY event; a blighted stall is one PLAGUE event; a lifted one is one VANISHING event.
static func _buildings(t) -> void:
	var s := _world()
	var at := _open_ground(s)
	var stall := _stall(s, at)
	Tier2Kit.cast(s, "smite", stall.center())
	_run(s, 2.0)
	var events := (s.log as WitnessLog).events()
	var sky := _of_kind(events, &"sky")
	t.check(stall.destroyed and events.size() == 1 and sky.size() == 1 and (sky[0].structures as Array).has(stall),
		"a stall destroyed by a Smite joins the SKY event's structures: one event (%d events, destroyed %s)" % [events.size(), str(stall.destroyed)])
	t.check(not sky.is_empty() and (s.log as WitnessLog).structure_cause(stall) == sky[0],
		"structure_cause names the event that took the stall")
	_done(s)
	s = _world()
	at = _open_ground(s)
	stall = _stall(s, at)
	var heard := [0, 0]
	(s.log as WitnessLog).event_logged.connect(func(_e: Dictionary) -> void: heard[0] += 1)
	(s.log as WitnessLog).building_event_logged.connect(func(_e: Dictionary) -> void: heard[1] += 1)
	(s.env as EnvironmentField).blight(stall)
	_run(s, 0.5)
	events = (s.log as WitnessLog).events()
	t.check(heard == [0, 1], "a building-born event is announced on building_event_logged, never on event_logged (The Three Omens' ledger)")
	t.check(events.size() == 1 and events[0].kind == &"plague" and events[0].key == "blight" and (events[0].structures as Array) == [stall],
		"a blighted stall logs one PLAGUE event holding the stall (%d events)" % events.size())
	_done(s)
	s = _world()
	at = _open_ground(s)
	stall = _stall(s, at)
	# The stall is freed once lifted: ask the log at the moment it is taken away.
	var took := [{}]
	(s.env as EnvironmentField).structure_removed.connect(func(x: Structure) -> void:
		if x == stall:
			took[0] = (s.log as WitnessLog).structure_cause(stall))
	Tier2Kit.cast(s, "skylift", at, {"to": at + Vector2(0.0, 6.0)})
	_run(s, 4.0)
	events = (s.log as WitnessLog).events()
	var gone := _of_kind(events, &"vanishing")
	t.check(events.size() == 1 and gone.size() == 1 and gone[0].key == "skylift" and not (took[0] as Dictionary).is_empty() and took[0].id == gone[0].id,
		"a lifted stall logs one VANISHING event holding it (%d events)" % events.size())
	_done(s)


## S8 (I4): a struck building that survives joins the event; a late hit on another is an event of its own, announced on
## building_event_logged only; repeated hits add nothing.
static func _hits(t) -> void:
	var s := _world()
	var at := _open_ground(s)
	var env: EnvironmentField = s.env
	var post := env.add_structure(Rect2(at - Vector2(1.0, 0.75), Vector2(2.0, 1.5)), 10.0, Structure.Kind.BARRACKS)
	var other := env.add_structure(Rect2(at + Vector2(0.0, 12.0) - Vector2(1.0, 0.75), Vector2(2.0, 1.5)), 10.0, Structure.Kind.BARRACKS)
	var heard := [0, 0]
	var log_ := s.log as WitnessLog
	log_.event_logged.connect(func(_e: Dictionary) -> void: heard[0] += 1)
	log_.building_event_logged.connect(func(_e: Dictionary) -> void: heard[1] += 1)
	Tier2Kit.cast(s, "smite", post.center())
	_run(s, 1.5)
	var events := log_.events()
	t.check(not post.destroyed and events.size() == 1 and events[0].kind == &"sky" and (events[0].structures as Array).has(post),
		"a struck barracks that survives joins the Smite's event (%d events, destroyed %s)" % [events.size(), str(post.destroyed)])
	for i in 6:
		other.damage(1.0, other.center(), &"lightning")
		post.damage(1.0, post.center(), &"lightning")
		_run(s, 0.1)
	_run(s, 1.0)
	events = log_.events()
	var own: Dictionary = log_.structure_cause(other)
	t.check(events.size() == 2 and not own.is_empty() and own.id != events[0].id and own.kind == &"sky" and heard == [1, 1]
		and (events[0].structures as Array).size() == (log_.structure_cause(post).structures as Array).size(),
		"a late hit on another post is one standalone event on building_event_logged; repeated hits add none (%d events, heard %s)" % [events.size(), str(heard)])
	_done(s)


## I3: those a quiet cast already took are no later cast's subjects.
static func _later_subjects(t, gap: float) -> void:
	var s := _world()
	var people := _citizens(s, 3)
	var at := people[0].ground_pos
	Kit.arrive(people[0], at)
	Kit.arrive(people[1], at + Vector2(0.8, 0.0))  # inside the Slumber's circle
	Kit.arrive(people[2], at + Vector2(2.2, 0.0))  # a bystander of the Slumber, in the Wisp's light
	var log_ := s.log as WitnessLog
	_run(s, 0.2)
	Tier2Kit.cast(s, "slumber", at)
	_run(s, gap)
	Tier2Kit.cast(s, "wisp", at + Vector2(3.4, 0.0))
	_run(s, 1.5)
	var sleepers: Array[Person] = []
	for p in people:
		if p.mind == Person.Mind.ASLEEP:
			sleepers.append(p)
	var events := log_.events()
	var wisp: Dictionary = events[events.size() - 1] if events.size() >= 2 else {}
	var clean: bool = not wisp.is_empty() and wisp.key == "wisp"
	for p in sleepers:
		clean = clean and not (wisp.subjects as Array).has(p) and log_.cause_of(p).kind == &"trance"
	t.check(not sleepers.is_empty() and clean,
		"a quiet cast %.1f s after a Slumber does not take its sleepers as subjects (%d asleep)" % [gap, sleepers.size()])
	t.check(not wisp.is_empty() and not people[2].mind == Person.Mind.ASLEEP and (wisp.subjects as Array).has(people[2]) and log_.cause_of(people[2]).kind == &"wonder",
		"a Slumber's bystander lured by a Wisp %.1f s later is the Wisp's subject (mind %d)" % [gap, people[2].mind])
	_done(s)


## Fix round 4: a quiet cast of another kind (`key`, with `extra`) 0.3 s after a `first` one claims the bystander of `first` it takes; a Wisp's
## ENTHRALL hold is the Wisp's own (its look), and no two powers' compulsions keep each other's witnesses.
static func _cross_kind(t, first: String, key: String, extra := {}) -> void:
	var s := _world()
	var people := _citizens(s, 3)
	var at := people[0].ground_pos
	Kit.arrive(people[0], at)
	Kit.arrive(people[1], at + Vector2(0.8, 0.0))  # inside a Slumber's circle, bound by an Oath
	Kit.arrive(people[2], at + Vector2(2.2, 0.0))  # outside both: a bystander, in sight
	var b := people[2]
	var log_ := s.log as WitnessLog
	_run(s, 0.2)
	Tier2Kit.cast(s, first, at)
	var events := log_.events()
	var before: Dictionary = events[0] if events.size() == 1 else {}
	_run(s, 0.3)
	var x: Dictionary = extra.duplicate()
	if key == "whisper":
		x["target"] = b
	Tier2Kit.cast(s, key, b.ground_pos + (Vector2(1.2, 0.0) if key == "wisp" else Vector2.ZERO), x)
	_run(s, 1.5)
	events = log_.events()
	var later: Dictionary = events[events.size() - 1] if events.size() >= 2 else {}
	var shows := WitnessLog._effects(b)
	var own := false
	for k in WitnessLog._own_effects(key):
		own = own or shows.has(k)
	t.check(not before.is_empty() and (before.witnesses as Array).has(b) and not (before.subjects as Array).has(b) and not later.is_empty()
			and later.key == key and own and (later.subjects as Array).has(b) and log_.cause_of(b).get("key", "") == key,
		"%s: its bystander taken by %s%s 0.3 s later is that cast's subject (shows %s; cause %s)"
			% [first, key, " " + String(extra.get("mode", "")) if extra.has("mode") else "", shows, log_.cause_of(b).get("key", "-")])
	_done(s)


## Every quiet key that reaches the log has its own effects listed (a new quiet power must be given its own, or [] for none), every effect
## listed is one the log can read, and every compulsion's look belongs to one power only.
static func _effect_map(t) -> void:
	var missing: Array[String] = []
	for key in PowerBook.keys():
		if PowerBook.is_quiet(key) and not WitnessLog.KILL_QUIET.has(key) and not WitnessLog.EFFECT_OF.has(key):
			missing.append(key)
	t.check(missing.is_empty(), "every quiet key the log hears has an EFFECT_OF entry ([] for none) (missing %s)" % [missing])
	var known := WitnessLog.effects()
	var unknown: Array[String] = []
	for key: String in WitnessLog.EFFECT_OF:
		if not PowerBook.is_quiet(key) or WitnessLog.KILL_QUIET.has(key):
			unknown.append(key)
		for k: StringName in WitnessLog.EFFECT_OF[key]:
			if not known.has(k) or (String(k).begins_with("compelled:") and String(k) != "compelled:" + key):
				unknown.append("%s:%s" % [key, k])
	var looks := WitnessLog.compel_looks()
	for a: Array in looks:
		if not (WitnessLog.EFFECT_OF.get(a[0], []) as Array).has(StringName("compelled:" + String(a[0]))):
			unknown.append("look of %s" % a[0])
		for b: Array in looks:
			if a[0] != b[0] and a[1] == b[1] and a[2] == b[2] and (a[3] == null or b[3] == null or a[3] == b[3]):
				unknown.append("%s/%s share a look" % [a[0], b[0]])
	t.check(unknown.is_empty() and looks.size() >= 15, "every listed effect is read by the log, and no compulsion's look is two powers' (%s)" % [unknown])


## cause_of(): a victim first, then a subject, then a witness, inside the window.
static func _causes(t) -> void:
	var s := _world()
	var people := _citizens(s, 3)
	var at := people[0].ground_pos
	Kit.arrive(people[0], at)
	Kit.arrive(people[1], at + Vector2(1.0, 0.0))
	Tier2Kit.cast(s, "slumber", at)
	_run(s, 1.0)
	var sleeper: Person = people[0] if people[0].mind == Person.Mind.ASLEEP else people[1]
	var log_ := s.log as WitnessLog
	var c := log_.cause_of(sleeper)
	var ok_sleeper: bool = not c.is_empty() and c.kind == &"trance"
	var far_at := at + Vector2(20.0, 0.0)
	Kit.arrive(people[2], far_at + Vector2(3.0, 0.0))
	Tier2Kit.cast(s, "scatter", far_at)
	_run(s, 1.5)
	var seen := log_.cause_of(people[2])
	t.check(ok_sleeper and not seen.is_empty() and seen.kind == &"earth",
		"cause_of: the sleeper -> trance; a man who saw a Scatter 3 u off -> earth (%s, %s)" % [str(c.get("kind", "")), str(seen.get("kind", ""))])
	_run(s, 8.0)
	t.check(log_.cause_of(people[2]).is_empty() and log_.cause_of(people[2], 20.0).kind == &"earth",
		"nothing within 6 s -> {} (a wider window still finds it)")
	_done(s)


## T5 M1: of two Dooms 3 u apart, a death beside the first is judged over the first doom's own patch, not the newest cast's.
static func _two_dooms(t) -> void:
	var s := _world()
	var people := _citizens(s, 4)
	var v1: Person = people[0]
	var at := _open_ground(s)
	# The doom's dusk patch is 3.0 across its radius: the first man falls inside the first patch only (3.5 from the second doom's point).
	var fall := at + Vector2(-0.5, 0.0)
	Kit.arrive(v1, fall)
	Kit.arrive(people[1], fall + Vector2(-1.2, 0.0))  # inside the first patch, past its kill circle
	Kit.arrive(people[2], at + Vector2(3.0, 0.0))
	Kit.arrive(people[3], fall + Vector2(0.0, 40.0))
	Tier2Kit.cast(s, "doom", at)
	Tier2Kit.cast(s, "doom", at + Vector2(3.0, 0.0))
	_run(s, 3.0)
	var first: Dictionary = {}
	for e in (s.log as WitnessLog).events():
		if (e.victims as Array).has(v1):
			first = e
	t.check(not first.is_empty() and (first.witnesses as Array).has(people[1]) and not (first.witnesses as Array).has(people[3]),
		"two Dooms 3 u apart: a death beside the first is judged over the first doom's own patch (credit_near, T5 M1)")
	t.check(not first.is_empty() and (s.rules as Rules).credit_near(&"doom", fall, Crowd._cast_radius("doom") + 0.1).get("at", Vector2.INF) == at,
		"credit_near names the cast whose point is near, else the newest")
	_done(s)


## Global Constraints, Read-only: a world with the log and one without, the same casts, the same night.
static func _read_only(t) -> void:
	var snaps := []
	for with_log in [true, false]:
		var s := _world() if with_log else ClarityKit.world(MissionBook.warning())
		var tick: Callable = (s.log as WitnessLog).step if with_log else Callable()
		var people := _citizens(s, 2)
		if with_log:
			(s.log as WitnessLog).set_factions({&"a": [people[0]] as Array[Person], &"b": [people[1]] as Array[Person]})
		var stall := _stall(s, Vector2(6.0, 6.0))
		Tier2Kit.cast(s, "smite", people[0].ground_pos)
		Tier2Kit.cast(s, "doom", people[1].ground_pos)
		Tier2Kit.cast(s, "smite", stall.center())
		Tier2Kit.run(s, 5.0, tick)
		snaps.append(ClarityKit.snapshot(s))
		if with_log:
			t.check(not (s.log as WitnessLog).events().is_empty(), "the logged world logged its casts")
			_done(s)
		else:
			ClarityKit.done(s)
	t.check(snaps[0] == snaps[1], "WitnessLog is read-only")
