extends RefCounted
## Civilization Traits step 1: Bell Under Repair, Dry Wind, Thunderstorm, Festival Night, Curfew and Religious Night (spec §5) on built
## towns, with the trait on and off.

const LOADOUT := ["heaven", "tsunami", "cinder", "nova"]
const AT := Vector2(0.8, 2.0)
## The longest a fire is given to catch a neighbour.
const CATCH_CAP := 120.0
## A frame of a preacher's walk: short enough that a step past a waypoint lands within DummyEnemy.ARRIVE of it (Aldermere's walkers have
## no long-step rule, so a quarter-second step rocks about a waypoint for ever).
const WALK_DT := 1.0 / 30.0


## A trait wish the town never gives: step 1's tests are about the traits' own work, so the trait's wish falls back and the night hears
## the ordinary wishes it always heard (the trait wishes' own tests are test_trait_wishes').
class NoWish extends Wish:
	func choose(_crowd: Crowd, _town: Town, _rng: RandomNumberGenerator, _taken: Array) -> bool:
		return false


static func run(t) -> void:
	await _bell(t)
	_bell_witness(t)
	_dry_wind(t)
	await _dry_wind_night(t)
	await _reserved(t)
	_storm(t)
	await _storm_night(t)
	_festival(t)
	await _festival_night(t)
	_curfew(t)
	await _curfew_day(t)
	await _curfew_night(t)
	await _curfew_endless(t)
	await _religious(t)
	_storm_preachers(t)


static func _def(id: String) -> Array[TraitDef]:
	var out: Array[TraitDef] = [TraitBook.by_id(id)]
	return out


## A board night of `id` in Aldermere carrying the forced trait defs: on `look` (-1, the town's own), an Endless night when `god`.
static func _start(t, id: String, defs: Array[TraitDef], look := -1, god := false) -> Mission:
	City.use(&"aldermere")
	var m: Mission = load("res://scenes/mission.tscn").instantiate()
	m.autostart = false
	m.mission_id = id
	m.board = true
	m.wish_seed = Descent.seed_for(0, id)
	m.traits_mode = "none"
	m.forced_trait_defs = defs
	for d in defs:
		var none: Array[WishDef] = [WishDef.make("no_wish", "", "sign", 0, NoWish).for_trait(d.id, &"devotion", "")]
		m.forced_trait_wishes[d.id] = none
	m.look_override = look
	m.god_night = god
	t.root.add_child(m)
	if not m.is_prewarmed:
		await m.prewarmed
	m.start(PackedStringArray(LOADOUT), 7)
	return m


static func _free(t, m: Mission) -> void:
	m.queue_free()
	await t.process_frame


## A bare Aldermere crowd with every person indoors, and `free` lay citizens out of doors.
static func _world(free := 0) -> Dictionary:
	City.use(&"aldermere")
	var env := EnvironmentField.new()
	var town := Town.new()
	town.build(env)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = TownLayout.MAP
	var world := Node2D.new()
	var crowd := Crowd.new().setup(field, env, town, grid, world, 5)
	crowd.spawn()
	for p in crowd.citizens + crowd.soldiers:
		p.inside = true
	var n := 0
	for p in crowd.citizens:
		if n >= free:
			break
		if p.profile != null and p.profile.role in [CitizenProfile.Role.RESIDENT, CitizenProfile.Role.MERCHANT, CitizenProfile.Role.CRAFT,
				CitizenProfile.Role.LABORER, CitizenProfile.Role.FARMER]:
			p.inside = false
			n += 1
	return {"env": env, "town": town, "grid": grid, "field": field, "world": world, "crowd": crowd}


static func _done(s: Dictionary) -> void:
	(s.crowd as Crowd).clear()
	(s.field as EnemyField).clear()
	(s.field as EnemyField).free()
	(s.env as EnvironmentField).clear()
	(s.env as EnvironmentField).free()
	(s.town as Town).free()
	(s.crowd as Crowd).free()
	(s.world as Node).free()


static func _bell(t) -> void:
	var tr := BellRepairTrait.new()
	var prepared := ResponseProfile.for_tier(ResponseProfile.Tier.PREPARED)
	tr.apply_profile(prepared)
	t.near(prepared.bell_climb, 24.0, 0.0001, "Bell Under Repair: a Prepared keeper climbs 24 s (8 x 3)")
	var god := ResponseProfile.for_tier(ResponseProfile.Tier.GOD_RESISTANT)
	tr.apply_profile(god)
	t.near(god.bell_climb, 15.0, 0.0001, "and a God-Resistant one 15 s (5 x 3)")
	t.check(tr.gain_text() == "0 bell climbs slowed" and tr.cost_text() == "0 signs seen from the scaffold", "the texts read their counters")

	var m := await _start(t, "prisoner", _def("bell_repair"))
	var c: BellRepairTrait = null
	if m._descent != null and not m._descent.traits.is_empty():
		c = m._descent.traits[0] as BellRepairTrait
	t.check(c != null, "a Tier 3 night carries Bell Under Repair")
	if c == null:
		await _free(t, m)
		return
	var base: float = m._def.response_profile(m._descent.tier).bell_climb
	var bell: BellNetwork = m._crowd.bell
	t.near(bell.climb, base * 3.0 * m._crowd.climb_scale, 0.0001, "in the night the bell's climb is x3 (%.1f from %.1f)" % [bell.climb, base])
	t.check(c._workers.size() == BellRepairTrait.WORKERS, "two workers stand at the tower (%d)" % c._workers.size())
	var clean := true
	for w: Person in c._workers:
		clean = clean and w.watch_far and is_equal_approx(w.watch_sight, BellRepairTrait.SCAFFOLD_SIGHT) \
			and w.profile != null and not CitizenProfile.is_clergy(w.profile.role) and w != bell.keeper
	t.check(clean, "each is a lay citizen, not the keeper, and a far watcher of 6.0")
	var labels := PackedStringArray()
	for tag in c.tags():
		labels.append(tag.label)
	t.check(labels.count("WORKER") == 2 and labels.count("SCAFFOLD") == 1, "the tower is tagged SCAFFOLD and both workers WORKER (%s)" % [labels])
	t.check(m._descent.tags().size() >= 3, "the Descent hands the trait's tags to the HUD")

	# A keeper's climb, driven through the whole world: the trait counts a climb that runs BELL_LATE past what it would have taken.
	var keeper := bell.keeper
	keeper.mind = Person.Mind.DUTY
	keeper.inside = false
	bell.state = BellNetwork.State.CLIMBING
	bell.progress = 0.0
	var elapsed := 0.0
	while bell.state == BellNetwork.State.CLIMBING and elapsed < 40.0:
		m._rules.advance(0.05)
		m._crowd.advance(0.05)
		elapsed += 0.05
	t.check(bell.state == BellNetwork.State.RUNG, "the keeper rang the bell (state %d after %.1f s)" % [bell.state, elapsed])
	t.near(elapsed, bell.climb, 0.2, "the climb took its x3 time (%.2f s of %.1f)" % [elapsed, bell.climb])
	var late := bell.climb >= base + BellRepairTrait.BELL_LATE - 0.001
	t.check(c.gain == (1 if late else 0), "a climb %.1f s past the base counts as slowed (gain %d)" % [bell.climb - base, c.gain])
	t.check(c.gain_text() == "%d bell climbs slowed" % c.gain, "the gain text")
	await _free(t, m)

	# Sign cost, a worker's death, and what is left of him.
	var s := _world(12)
	var crowd: Crowd = s.crowd
	var tr2 := BellRepairTrait.new()
	crowd.traits = [tr2]
	tr2.setup(crowd, s.town, null, RandomNumberGenerator.new())
	t.check(tr2._workers.size() == 2, "a bare town gives two workers too (%d)" % tr2._workers.size())
	if tr2._workers.size() == 2:
		var w1: Person = tr2._workers[0]
		var w2: Person = tr2._workers[1]
		var other: Person = null
		for p in crowd.citizens:
			if not p.inside and not tr2._workers.has(p):
				other = p
				break
		var pts: Array[Vector2] = [AT]
		t.near(tr2.sign_scale(w1, pts, &"fire", false), 1.0, 0.0, "a worker's sign changes nothing about its size")
		t.check(tr2.cost == 0, "and sign_scale() counts nothing (ruling R18) (%d)" % tr2.cost)
		tr2.on_sign(w1, pts, &"fire", false, 20.0)
		t.check(tr2.cost == 1, "a sign a worker saw that added suspicion counts one for the scaffold (%d)" % tr2.cost)
		tr2.on_sign(other, pts, &"fire", false, 20.0)
		t.check(tr2.cost == 1, "an ordinary witness does not count (%d)" % tr2.cost)
		var before := tr2.tags().size()
		tr2.on_killed(w1, &"smite")
		w1.die(&"smite")
		t.check(tr2.tags().size() == before - 1, "a killed worker loses his tag, with no error")
		tr2.on_sign(w1, pts, &"fire", false, 20.0)
		t.check(tr2.cost == 1, "a dead worker's witness check is skipped (%d)" % tr2.cost)
		w2.free()
		tr2._tend_in = 0.0
		tr2.step(null, 0.05)
		tr2.tags()
		t.check(tr2._workers.is_empty(), "a freed worker is dropped without an error")
	tr2.release()
	_done(s)


## The workers see from 6.0: a death or a cast 5.5 away is theirs; an ordinary citizen at 5.5 sees nothing.
static func _bell_witness(t) -> void:
	var s := _world(12)
	var crowd: Crowd = s.crowd
	crowd.sight_scale = 1.0
	var tr := BellRepairTrait.new()
	crowd.traits = [tr]
	tr.setup(crowd, s.town, null, RandomNumberGenerator.new())
	if tr._workers.is_empty():
		t.check(false, "no worker to test sight with")
		_done(s)
		return
	var w: Person = tr._workers[0]
	var ordinary: Person = null
	for p in crowd.citizens:
		if not p.inside and not tr._workers.has(p):
			ordinary = p
			break
	for p in crowd.citizens + crowd.soldiers:
		if p != w and p != ordinary:
			p.inside = true
	w.ground_pos = Vector2(-20, -20)
	ordinary.ground_pos = Vector2(20, 20)
	var death := w.ground_pos + Vector2(5.5, 0.0)
	t.check(crowd.nearest_witness(death) == w, "a worker sees a death 5.5 away")
	t.check(crowd.nearest_witness(death + Vector2(1.0, 0.0)) == null, "but not one 6.5 away")
	var there := ordinary.ground_pos + Vector2(5.5, 0.0)
	t.check(crowd.nearest_witness(there) == null, "an ordinary citizen 5.5 away sees no death")
	var at_death: Array[Vector2] = [death]
	var at_there: Array[Vector2] = [there]
	t.check(crowd.sign_witness(at_death, Suspicion.QUIET_SIGN_SIGHT) == w, "a worker witnesses a quiet cast 5.5 away (its reach is 5.0)")
	t.check(crowd.sign_witness(at_there, Suspicion.QUIET_SIGN_SIGHT) == null, "an ordinary citizen 5.5 away does not")
	t.check(crowd.sign_witness(at_death, 5.0, 0.0, false) == null, "a worker's reach does not stretch what is only heard")
	var cost := tr.cost
	crowd._sign(at_death, Suspicion.QUIET_SIGN_SIGHT, &"fire")
	t.check(tr.cost == cost + 1, "a sign seen from the scaffold counts (%d)" % tr.cost)
	crowd.suspicion.know("a test")
	crowd._sign(at_death, Suspicion.QUIET_SIGN_SIGHT, &"fire")
	t.check(tr.cost == cost + 1, "one seen once the town already knows added nothing and counts nothing (ruling R18) (%d)" % tr.cost)
	tr.release()
	t.check(not w.watch_far and w.watch_sight == 0.0, "release gives the worker his ordinary sight back")
	_done(s)


## The burnable buildings whose nearest other burnable building stands `lo` to `hi` from their centre (as the fire measures reach), at most `most`.
static func _sources(s: Dictionary, lo: float, hi: float, most: int) -> Array[Structure]:
	var all: Array[Structure] = []
	for st in s.env.structures():
		if FireManager.burns(st):
			all.append(st)
	var out: Array[Structure] = []
	for a in all:
		var nearest := INF
		for b in all:
			if b != a:
				nearest = minf(nearest, b.distance_to(a.center()))
		if nearest >= lo and nearest <= hi:
			out.append(a)
			if out.size() >= most:
				break
	return out


## One fire on each of up to `most` source buildings of a town (each burns once, with its own seed): the seconds until it catches a
## neighbour, CATCH_CAP when it burns down first. Empty when no house has a nearest neighbour `lo` to `hi` away.
static func _catch_times(most: int, with_trait: bool, lo: float, hi: float, extra: CivTrait = null, cap := CATCH_CAP) -> Array[float]:
	var s := _world()
	var crowd: Crowd = s.crowd
	if with_trait:
		crowd.traits = [DryWindTrait.new()]
	elif extra != null:
		crowd.traits = [extra]
	var out: Array[float] = []
	var fm: FireManager = crowd.fires
	var i := 0
	for src in _sources(s, lo, hi, most):
		i += 1
		fm._rng.seed = i
		fm.ignite(src, 0.5)
		var elapsed := 0.0
		var caught := false
		while elapsed < cap and fm.fires.has(src):
			fm._burn(0.25)
			elapsed += 0.25
			if fm.fires.size() > 1:
				caught = true
				break
		out.append(elapsed if caught else cap)
		fm.fires.clear()
	_done(s)
	return out


static func _sum(xs: Array[float]) -> float:
	var total := 0.0
	for x in xs:
		total += x
	return total


static func _caught(xs: Array[float]) -> int:
	var n := 0
	for x in xs:
		n += 1 if x < CATCH_CAP else 0
	return n


static func _dry_wind(t) -> void:
	var tr := DryWindTrait.new()
	var fs := tr.fire_scale()
	t.check(fs == {"spread": 2.0, "grow": 1.0, "reach": 1.5, "patch": 2.0}, "Dry Wind's fire_scale is spread 2, grow 1, reach 1.5, patch 2 (%s)" % [fs])
	var org := ResponseProfile.for_tier(ResponseProfile.Tier.ORGANIZED)
	var crew := org.fire_crew
	tr.apply_profile(org)
	t.check(org.fire_from == AlarmManager.Stage.CONCERN and org.fire_crew == crew + 2, "the brigade turns out from Concern with 2 more (%d from %d)" % [org.fire_crew, crew])
	t.check(tr.gain_text() == "0 buildings caught on the wind" and tr.cost_text() == "0 fires put out by the brigade", "the texts read their counters")
	tr.on_fire(&"spread", null)
	tr.on_fire(&"doused", null)
	tr.on_fire(&"died_alone", null)
	t.check(tr.gain == 1 and tr.cost == 1, "spread gains, doused costs, died_alone counts nothing (%d, %d)" % [tr.gain, tr.cost])

	# A fixed fire catches its neighbour sooner with the wind: same town, same seeds.
	var plain := _catch_times(40, false, 0.0, 1.4)
	var windy := _catch_times(40, true, 0.0, 1.4)
	t.check(plain.size() == 40 and windy.size() == 40, "the town has a house with a neighbour in reach")
	t.check(_caught(windy) > _caught(plain) and _sum(windy) < _sum(plain),
		"with Dry Wind a fire catches its neighbour sooner and more often (%d catches, %.0f s against %d, %.0f s over %d fires)"
		% [_caught(windy), _sum(windy), _caught(plain), _sum(plain), plain.size()])
	# Reach: a neighbour between 1.5 and 2.25 is out of a plain fire's way, and the wind carries to it.
	var far_plain := _catch_times(40, false, 1.6, 2.2)
	var far_wind := _catch_times(40, true, 1.6, 2.2)
	t.check(not far_plain.is_empty() and _caught(far_plain) == 0 and _caught(far_wind) > 0,
		"a house 2 away is safe from a plain fire and caught on the wind (%d against %d of %d)" % [_caught(far_plain), _caught(far_wind), far_wind.size()])

	# The brigade turns out at Concern with the trait and not without it.
	var turned := _turnout(false)
	var turned_wind := _turnout(true)
	t.check(turned == 0 and turned_wind > 0, "at Concern the brigade comes only on the wind (%d without, %d with)" % [turned, turned_wind])


## Responders recruited to one fire at Concern.
static func _turnout(with_trait: bool) -> int:
	var s := _world(60)
	var crowd: Crowd = s.crowd
	crowd.profile = ResponseProfile.for_tier(ResponseProfile.Tier.ORGANIZED)
	if with_trait:
		var tr := DryWindTrait.new()
		crowd.traits = [tr]
		tr.apply_profile(crowd.profile)
	crowd.alarms.stage = AlarmManager.Stage.CONCERN
	var fm: FireManager = crowd.fires
	var n := 0
	var houses: Array[Structure] = []
	for st in s.env.structures():
		if FireManager.burns(st) and st.kind == Structure.Kind.HOUSE and fm.nearest_water(st.center()) != null:
			houses.append(st)
	if not houses.is_empty():
		fm.ignite(houses[0], 0.3)
		fm._recruit()
		n = fm.fires[houses[0]].responders.size()
	_done(s)
	return n


## Dry Wind never lights a building by itself.
static func _dry_wind_night(t) -> void:
	var m := await _start(t, "prisoner", _def("dry_wind"))
	var c: DryWindTrait = null
	if m._descent != null and not m._descent.traits.is_empty():
		c = m._descent.traits[0] as DryWindTrait
	t.check(c != null, "a Tier 3 night carries Dry Wind")
	if c != null:
		t.check(m._crowd.profile.fire_from == AlarmManager.Stage.CONCERN, "the night's brigade turns out from Concern")
		for i in 480:
			m._rules.advance(0.25)
			m._crowd.advance(0.25)
		var fm: FireManager = m._crowd.fires
		t.check(fm.fires.is_empty() and fm.patches.is_empty() and fm.doused_out == 0 and fm.burned_down == 0 and c.gain == 0 and c.cost == 0,
			"120 s with no cast lights nothing (%d fires, %d patches)" % [fm.fires.size(), fm.patches.size()])
	await _free(t, m)


## The workers are reserved in every act's director, so none picks one (ruling R13).
static func _reserved(t) -> void:
	for id in ["prisoner", "long_night"]:
		var m := await _start(t, id, _def("bell_repair"))
		var c: BellRepairTrait = null
		if m._descent != null and not m._descent.traits.is_empty():
			c = m._descent.traits[0] as BellRepairTrait
		if c == null:
			t.check(false, "%s carries Bell Under Repair" % id)
			await _free(t, m)
			continue
		var acts := 3 if id == "long_night" else 1
		for act in acts:
			if act > 0:
				m.next_act(PackedStringArray(LOADOUT))
			var d: MissionDirector = m._rules.director
			var held := d != null and c.people().size() == 2
			for w in c.people():
				held = held and d.reserved.has(w)
			t.check(held, "%s act %d: both workers are in the director's reserved list" % [id, act + 1])
			var picked := false
			var lay: Array[Person] = []
			var clergy: Array[Person] = []
			if d != null:
				d._sort_citizens(clergy, lay)
			for w in c.people():
				picked = picked or lay.has(w) or clergy.has(w)
			t.check(not picked, "%s act %d: a director's sort never offers a worker" % [id, act + 1])
		await _free(t, m)


## The suspicion one seen (or only heard) cast of `look` adds in a bare town, with `tr` forced on or not, in a town that already knows when
## `known`.
static func _rise(tr: CivTrait, look: StringName, heard: bool, known := false) -> float:
	var s := _world(12)
	var crowd: Crowd = s.crowd
	crowd.sight_scale = 1.0
	if tr != null:
		crowd.traits = [tr]
	var w: Person = null
	for p in crowd.citizens:
		if not p.inside and w == null:
			w = p
		else:
			p.inside = true
	for p in crowd.soldiers:
		p.inside = true
	w.ground_pos = Vector2(20, 20)
	var pts: Array[Vector2] = [w.ground_pos + Vector2(3.0, 0.0)]
	if known:
		crowd.suspicion.know("a test")
	var before := crowd.suspicion.value
	if heard:
		crowd._sign(pts, 0.5, look, 0.0, 1.0, 12.0)
	else:
		crowd._sign(pts, 8.0, look)
	var rise := crowd.suspicion.value - before
	_done(s)
	return rise


## Thunderstorm (spec §5.4): half the suspicion of a seen lightning or storm look, nothing for a heard one, fire that drowns.
static func _storm(t) -> void:
	var tr := ThunderstormTrait.new()
	var fs := tr.fire_scale()
	t.check(fs == {"spread": 0.25, "grow": 0.5, "reach": 1.0, "patch": 0.0}, "Thunderstorm's fire_scale is spread 0.25, grow 0.5, reach 1, patch 0 (%s)" % [fs])
	t.check(tr.gain_text() == "0 signs passed as weather" and tr.cost_text() == "0 fires drowned", "the texts read their counters")
	tr.on_fire(&"spread", null)
	tr.on_fire(&"doused", null)
	t.check(tr.cost == 0 and tr.gain == 0, "spread and doused count nothing (%d, %d)" % [tr.cost, tr.gain])
	for i in 3:
		t.check(tr.sign_scale(null, [] as Array[Vector2], &"lightning", false) == ThunderstormTrait.STORM_LOOK
			and tr.sign_scale(null, [] as Array[Vector2], &"fire", true) == 0.0, "sign_scale() halves a seen lightning and hushes a heard sign")
	t.check(tr.gain == 0, "and counts nothing however often it is asked (ruling R18) (%d)" % tr.gain)
	_drowned(t)

	var plain := _rise(null, &"lightning", false)
	var stormy_tr := ThunderstormTrait.new()
	var stormy := _rise(stormy_tr, &"lightning", false)
	t.check(plain > 0.0 and absf(stormy - plain * 0.5) < 0.0001 and stormy_tr.gain == 1,
		"a seen Smite (lightning) adds half with the storm (%.2f against %.2f, gain %d)" % [stormy, plain, stormy_tr.gain])
	var storm_look := _rise(ThunderstormTrait.new(), &"storm", false)
	t.check(absf(storm_look - _rise(null, &"storm", false) * 0.5) < 0.0001, "and a storm look too (%.2f)" % storm_look)
	var quake_tr := ThunderstormTrait.new()
	var quake := _rise(quake_tr, &"quake", false)
	t.check(quake > 0.0 and absf(quake - _rise(null, &"quake", false)) < 0.0001 and quake_tr.gain == 0, "a quake adds the same (%.2f, gain %d)" % [quake, quake_tr.gain])
	var noise_plain := _rise(null, Suspicion.UNNATURAL, true)
	var noise_tr := ThunderstormTrait.new()
	var noise := _rise(noise_tr, Suspicion.UNNATURAL, true)
	t.check(noise_plain > 0.0 and noise == 0.0 and noise_tr.gain == 1,
		"a heard-only unnatural noise adds nothing in the rain, and the storm gains the sign it silenced (ruling R18a) (%.2f against %.2f, gain %d)"
		% [noise, noise_plain, noise_tr.gain])
	var known_tr := ThunderstormTrait.new()
	var known := _rise(known_tr, &"lightning", false, true)
	t.check(known == 0.0 and known_tr.gain == 0, "a seen lightning once the town already knows adds nothing and gains nothing (%.2f, gain %d)" % [known, known_tr.gain])
	var hushed_known_tr := ThunderstormTrait.new()
	_rise(hushed_known_tr, Suspicion.UNNATURAL, true, true)
	t.check(hushed_known_tr.gain == 0, "a heard sign once the town already knows was silenced by nothing: no gain (%d)" % hushed_known_tr.gain)
	var heard_tr := ThunderstormTrait.new()
	var heard := _rise(heard_tr, &"lightning", true)
	t.check(heard == 0.0 and heard_tr.gain == 1, "a heard-only lightning adds nothing either, and is gained (%.2f, gain %d)" % [heard, heard_tr.gain])
	var blank_tr := ThunderstormTrait.new()
	_rise(blank_tr, Suspicion.NONE, true)
	t.check(blank_tr.gain == 0, "a heard cast with no look would have added nothing: no sign silenced, no gain (%d)" % blank_tr.gain)

	# A fixed fire (same source, same seed) that catches a neighbour within 60 s without the storm does not in the rain; over 30
	# fires the rain lets a quarter of them through at most.
	var dry := _catch_times(30, false, 0.0, 1.4, null, 60.0)
	var wet := _catch_times(30, false, 0.0, 1.4, ThunderstormTrait.new(), 60.0)
	var held := 0
	for i in mini(dry.size(), wet.size()):
		held += 1 if dry[i] < 60.0 and wet[i] >= 60.0 else 0
	t.check(held > 0 and _caught_in(wet, 60.0) * 4 <= _caught_in(dry, 60.0),
		"in the rain a fire that spreads without the storm within 60 s does not (%d held; %d of %d spread in rain, %d without)"
		% [held, _caught_in(wet, 60.0), wet.size(), _caught_in(dry, 60.0)])


static func _caught_in(xs: Array[float], cap: float) -> int:
	var n := 0
	for x in xs:
		n += 1 if x < cap else 0
	return n


## Thunderstorm's cost (spec §5.4, rulings R7 and R20) through a real FireManager: a fire put out before it spread drowned; one whose building
## burned to the ground did not (no fire goes out by itself, so without this every fire that ended unspread would count).
static func _drowned(t) -> void:
	var s := _world()
	var crowd: Crowd = s.crowd
	var tr := ThunderstormTrait.new()
	crowd.traits = [tr]
	var fm: FireManager = crowd.fires
	var houses: Array[Structure] = []
	for st in s.env.structures():
		if FireManager.burns(st) and st.kind == Structure.Kind.HOUSE:
			houses.append(st)
	t.check(houses.size() >= 2, "the town has houses to burn")
	if houses.size() >= 2:
		fm.ignite(houses[0], 0.5)
		for i in 4:
			fm.douse(houses[0])
		t.check(not fm.fires.has(houses[0]) and tr.cost == 1, "a fire doused before it caught a neighbour drowned (%d)" % tr.cost)
		fm.ignite(houses[1], 0.5)
		houses[1].destroy(houses[1].center(), &"fire")
		fm._burn(0.25)
		t.check(not fm.fires.has(houses[1]) and fm.burned_down == 1 and tr.cost == 1,
			"a building that burned to the ground drowned nothing (%d burned down, cost %d)" % [fm.burned_down, tr.cost])
	_done(s)


## A night under the storm: nobody shelters, the flash comes every 20 s and kills no one.
static func _storm_night(t) -> void:
	var m := await _start(t, "prisoner", _def("thunderstorm"))
	var c: ThunderstormTrait = null
	if m._descent != null and not m._descent.traits.is_empty():
		c = m._descent.traits[0] as ThunderstormTrait
	t.check(c != null, "a Tier 3 night carries Thunderstorm")
	if c != null:
		var alive := 0
		for p in m._crowd.citizens + m._crowd.soldiers:
			alive += 1 if p.is_alive() else 0
		var sign_before := m._crowd.suspicion.value
		for i in 168:
			m._rules.advance(0.25)
			m._crowd.advance(0.25)
		var after := 0
		for p in m._crowd.citizens + m._crowd.soldiers:
			after += 1 if p.is_alive() else 0
		t.check(c.flashes == 2, "42 s of the night brings two flashes (%d)" % c.flashes)
		t.check(m._crowd.shelters.total_inside() == 0, "the crowd does not shelter from the rain (%d)" % m._crowd.shelters.total_inside())
		t.check(after == alive and m._crowd.suspicion.value <= sign_before, "the flash kills no one and raises no suspicion (%d of %d alive, %.2f from %.2f)" % [after, alive, m._crowd.suspicion.value, sign_before])
	await _free(t, m)

## Festival Night (spec §5.1): the counts. A death outside the square that no one saw gains, a sign seen from the square costs.
static func _festival(t) -> void:
	var tr := FestivalNightTrait.new()
	t.check(tr.music_mood() == &"festival" and tr.people().is_empty(), "Festival Night sets the festival mood and reserves nobody")
	t.check(tr.gain_text() == "0 deaths unseen in the empty streets" and tr.cost_text() == "0 signs seen in the square", "the texts read their counters")
	var s := _world(0)
	var crowd: Crowd = s.crowd
	var square := City.current().landmark(&"market_square")
	tr._crowd = crowd
	tr._square = square
	var far := square.position - Vector2(30.0, 30.0)
	var dead: Person = crowd.citizens[0]
	dead.ground_pos = far
	tr.on_killed(dead, &"cast")
	tr.step(null, 0.1)
	t.check(tr.gain == 1, "a death in an empty outskirt that no one sees gains 1 (%d)" % tr.gain)
	dead.ground_pos = square.get_center()
	tr.on_killed(dead, &"cast")
	tr.step(null, 0.1)
	t.check(tr.gain == 1, "a death inside the square gains nothing (%d)" % tr.gain)
	var eye: Person = crowd.citizens[1]
	eye.inside = false
	eye.ground_pos = far + Vector2(1.0, 0.0)
	dead.ground_pos = far
	tr.on_killed(dead, &"cast")
	tr.step(null, 0.1)
	t.check(tr.gain == 1, "a death someone sees gains nothing (%d)" % tr.gain)
	var pts: Array[Vector2] = [square.get_center()]
	eye.ground_pos = square.get_center()
	var scale := tr.sign_scale(eye, pts, &"lightning", false)
	t.check(scale == 1.0 and tr.cost == 0, "a sign seen from the square scales nothing, and sign_scale() counts nothing (ruling R18) (%.1f, %d)" % [scale, tr.cost])
	tr.on_sign(eye, pts, &"lightning", false, 20.0)
	t.check(tr.cost == 1, "a sign seen from the square that added suspicion costs 1 (%d)" % tr.cost)
	eye.ground_pos = far
	tr.on_sign(eye, pts, &"lightning", false, 20.0)
	t.check(tr.cost == 1, "a sign seen from the outskirts costs nothing (%d)" % tr.cost)
	_done(s)


## A night of Festival Night: 0.6 of the eligible go to the square and are there after 30 s; no one a director holds is taken.
static func _festival_night(t) -> void:
	var m := await _start(t, "prisoner", _def("festival_night"))
	var c: FestivalNightTrait = null
	if m._descent != null and not m._descent.traits.is_empty():
		c = m._descent.traits[0] as FestivalNightTrait
	t.check(c != null, "a Tier 3 night carries Festival Night")
	if c != null:
		var d: MissionDirector = m._rules.director
		t.check(not c.goers.is_empty(), "citizens are sent to the square (%d)" % c.goers.size())
		var held := false
		for p in c.goers:
			held = held or (d != null and d.reserved.has(p))
		t.check(not held and c.people().is_empty(), "no one a director holds is sent, and the trait reserves nobody")
		# Real frames (the crowd's own ticker walks the people through the square's gate), sped up and put back.
		var was := Engine.time_scale
		Engine.time_scale = 3.0
		var at := m._crowd.clock()
		var frames := 0
		while m._crowd.clock() - at < 30.0 and frames < 3000:
			await t.process_frame
			frames += 1
		Engine.time_scale = was
		var in_square := 0
		var alive := 0
		for p: Person in c.goers.filter(func(g) -> bool: return is_instance_valid(g) and g.is_alive()):
			alive += 1
			in_square += 1 if c._square.has_point(p.ground_pos) else 0
		t.check(alive > 0 and float(in_square) >= 0.55 * float(alive),
			"after 30 s at least 0.55 of the goers stand in the square (%d of %d)" % [in_square, alive])
	await _free(t, m)


## The first trait a Mission's night carries, or null.
static func _trait_of(m: Mission) -> CivTrait:
	return m._descent.traits[0] if m._descent != null and not m._descent.traits.is_empty() else null


## The eligible citizens (NightRules.eligible()) left out of doors in `m`.
static func _eligible_left(m: Mission) -> int:
	var n := 0
	var kept := m._reserved()
	for p in m._crowd.citizens:
		n += 1 if NightRules.eligible(p, kept, m._director) else 0
	return n


## Curfew (spec §5.2): the counts on a bare town. A death no one saw gains; a sign a patrol soldier witnessed costs.
static func _curfew(t) -> void:
	var tr := CurfewTrait.new()
	t.check(CurfewTrait.CURFEW_INDOORS == 0.5 and CurfewTrait.CURFEW_PATROL == 2.0, "Curfew keeps 0.5 at home and doubles the patrols")
	t.check(tr.people().is_empty() and tr.gain_text() == "0 deaths unseen" and tr.cost_text() == "0 signs seen by the patrols",
		"Curfew reserves nobody and its texts read their counters")
	var s := _world(0)
	var crowd: Crowd = s.crowd
	tr._crowd = crowd
	var far := Vector2(20.0, 20.0)
	var dead: Person = crowd.citizens[0]
	dead.ground_pos = far
	tr.on_killed(dead, &"collapse")
	tr.step(null, 0.25)
	t.check(tr.gain == 1, "a death no one sees gains 1 (%d)" % tr.gain)
	var eye: Person = crowd.citizens[1]
	eye.inside = false
	eye.ground_pos = far + Vector2(1.0, 0.0)
	tr.on_killed(dead, &"collapse")
	tr.step(null, 0.25)
	t.check(tr.gain == 1, "a death someone sees gains nothing (%d)" % tr.gain)
	var patrol: Person = null
	var yard: Person = null
	for p in crowd.soldiers:
		if p.post_group == CurfewTrait.PATROL_GROUP and patrol == null:
			patrol = p
		elif p.post_group == CurfewTrait.YARD_GROUP and yard == null:
			yard = p
	var pts: Array[Vector2] = [far]
	var scale := tr.sign_scale(patrol, pts, &"lightning", false)
	t.check(scale == 1.0 and tr.cost == 0, "a patrol soldier's sign scales nothing, and sign_scale() counts nothing (ruling R18) (%.1f, %d)" % [scale, tr.cost])
	tr.on_sign(patrol, pts, &"lightning", false, 20.0)
	t.check(tr.cost == 1, "a sign a patrol soldier witnessed that added suspicion costs 1 (%d)" % tr.cost)
	tr.on_sign(yard, pts, &"lightning", false, 20.0)
	tr.on_sign(eye, pts, &"lightning", false, 20.0)
	t.check(tr.cost == 1, "one a yard soldier or a citizen witnessed costs nothing (%d)" % tr.cost)
	_done(s)


## A Curfew night by day (spec §5.2): half the eligible kept at home, hidden, out of the field and out of a Smite's reach, no witness; the
## patrols doubled from the yard's spare soldiers; a house on fire sends its people out, a fallen one kills them by how it fell, and the
## evacuation calls the rest out.
static func _curfew_day(t) -> void:
	var m := await _start(t, "prisoner", _def("curfew"), Town.Look.DAY)
	var c := _trait_of(m) as CurfewTrait
	t.check(c != null, "a Tier 3 night carries Curfew")
	if c == null:
		await _free(t, m)
		return
	var crowd := m._crowd
	var reserved := m._reserved()
	var held := c.held()
	var left := _eligible_left(m)
	var share := float(held.size()) / maxf(float(held.size() + left), 1.0)
	t.check(not held.is_empty() and absf(share - CurfewTrait.CURFEW_INDOORS) <= 0.02,
		"by day %.3f of the eligible are kept at home (%d of %d)" % [share, held.size(), held.size() + left])
	var hidden := not held.is_empty()
	for p in held:
		hidden = hidden and p.curfewed and p.inside and p.night_indoors and not p.visible and not crowd._field.alive().has(p) \
			and not p.soldier and not reserved.has(p) and p.ground_pos == p.profile.home and p.mind == Person.Mind.CALM
	t.check(hidden, "each is a hidden lay citizen out of the field at his house's point, and none a director or a wish holds")

	# Twice the patrols: the yard's spare soldiers walk the street beats beside the beat's own.
	var own := 0
	var walking := 0
	for e: Array in crowd._beats:
		var b: Person = e[0]
		if b.on_beat():
			walking += 1
			own += 0 if c.patrols.has(b) else 1
	var fair := not c.patrols.is_empty()
	for p: Person in c.patrols:
		fair = fair and p.post_group == CurfewTrait.PATROL_GROUP and p.on_beat() and not reserved.has(p) and not crowd.held_by_mission(p)
	t.check(own > 0 and walking == roundi(own * CurfewTrait.CURFEW_PATROL) and fair,
		"the beats are walked by %d, twice their own %d, the rest yard soldiers no one holds" % [walking, own])
	# Corpse duty takes each pair of a doubled beat as its own (review fix): every beat the trait joined has two pairs there, the trait's
	# pair free to take a body, and the beat's own pair too wherever its men are ordinary guards.
	var duty: CorpseDuty = crowd.guard_jobs.duties[GuardJobs.Kind.CORPSE]
	var groups := duty.beat_pairs()
	var doubled := {}
	for p: Person in c.patrols:
		doubled[p.beat_index] = true
	var both := not doubled.is_empty()
	var both_free := 0
	for k: int in doubled:
		var on_k := groups.filter(func(men: Array) -> bool: return (men[0] as Person).beat_index == k)
		both = both and on_k.size() == 2
		var free := 0
		for men: Array in on_k:
			var ordinary := men.size() == 2 and (men[0] as Person).corps == Person.Corps.NONE and (men[1] as Person).corps == Person.Corps.NONE
			var taken := ordinary and crowd.guard_jobs.is_free(men[0]) and crowd.guard_jobs.is_free(men[1])
			both = both and (taken or not ordinary)
			free += 1 if taken else 0
		both = both and free >= 1
		both_free += 1 if free == 2 else 0
	t.check(both and both_free > 0, "every doubled beat (%d) gives corpse duty two pairs, each free to take a body (both on %d)"
		% [doubled.size(), both_free])
	if held.is_empty():
		await _free(t, m)
		return

	# Witnesses nothing, and a Smite on his doorstep does not touch him (the street man beside him dies).
	var w: Person = held[0]
	var at := w.ground_pos
	var pts: Array[Vector2] = [at]
	t.check(crowd.nearest_witness(at) != w and crowd.sign_witness(pts, 8.0) != w and crowd.power_witness(pts, 0.0) != w,
		"a curfewed person witnesses nothing, even at his own door")
	var q: Person = null
	for p in crowd.citizens:
		if p.is_alive() and not p.inside and not reserved.has(p) and p.mind == Person.Mind.CALM:
			q = p
			break
	q.ground_pos = at
	q._goal = Vector2.INF
	q._path = PackedVector2Array()
	var smite: SmiteFx = FxTimeline.cast(load("res://src/fx/ruin/smite.gd"), m._bf.ctx, at)
	for k in 12:
		smite._process(0.05)
	t.check(not q.is_alive() and w.is_alive() and w.curfewed and w.inside,
		"a Smite at his door strikes the man in the street (dead %s) and not him (alive %s)" % [not q.is_alive(), w.is_alive()])
	if is_instance_valid(smite):
		smite.queue_free()

	# Houses with people in them, none his.
	var homes: Array[Structure] = []
	for s: Structure in c.kept.keys():
		if s != c.home_of(w) and not (c.kept[s] as Array).is_empty() and homes.size() < 4:
			homes.append(s)
	if homes.size() < 4:
		t.check(false, "four houses with people kept in them (%d)" % homes.size())
		await _free(t, m)
		return
	# A house on fire: its people run out of the door, frightened, ordinary citizens; the other houses keep theirs.
	var burning: Array = (c.kept[homes[0]] as Array).duplicate()
	crowd.fires.ignite(homes[0], 0.5)
	m._rules.advance(0.25)
	var ran := not burning.is_empty()
	for p: Person in burning:
		ran = ran and p.is_alive() and not p.curfewed and not p.inside and not p.night_indoors and p.visible \
			and crowd._field.alive().has(p) and p.mind in [Person.Mind.PANIC, Person.Mind.SHELTER, Person.Mind.FLEE]
	t.check(ran and not c.kept.has(homes[0]) and w.curfewed, "a house on fire sends its %d out running; the others stay in" % burning.size())

	# A fallen house kills those inside, each death of the fall's kind: a collapse, burned down (fire), a quake (pit).
	var kinds := {}
	var note := func(e: DummyEnemy, kind: StringName) -> void: kinds[e.get_instance_id()] = kind
	crowd._field.enemy_killed.connect(note)
	var cases := [[homes[1], &"stone", 999.0, &"collapse"], [homes[2], &"fire", 999.0, &"fire"],
		[homes[3], &"shatter", EarthshatterFx.WALL_DAMAGE, &"pit"]]
	for case: Array in cases:
		var s: Structure = case[0]
		var inside: Array = (c.kept[s] as Array).duplicate()
		s.damage(float(case[2]), s.center(), case[1])
		m._rules.advance(0.25)
		var died := s.destroyed and not inside.is_empty()
		for p: Person in inside:
			died = died and not p.is_alive() and kinds.get(p.get_instance_id(), &"") == case[3] and p.ground_pos == p.profile.home
		t.check(died and not c.kept.has(s), "a house brought down by %s kills its %d inside, each a death of %s" % [case[1], inside.size(), case[3]])
	crowd._field.enemy_killed.disconnect(note)

	# The evacuation calls the rest out, to the gates.
	var rest := c.held()
	crowd.alarms.stage = AlarmManager.Stage.EVACUATION
	crowd._on_stage(AlarmManager.Stage.EVACUATION, "test")
	m._rules.advance(0.25)
	var out := not rest.is_empty()
	for p: Person in rest:
		out = out and p.is_alive() and not p.curfewed and not p.inside and p.visible and crowd._field.alive().has(p) and p.mind == Person.Mind.FLEE
	t.check(out and c.held().is_empty(), "the evacuation brings the %d still at home out, fleeing" % rest.size())
	await _free(t, m)


## On a NIGHT look the curfew comes on top of NightRules (spec §5.2): NightRules' 40% are the same people as on the night without the
## trait, and the curfew takes half of the eligible left.
static func _curfew_night(t) -> void:
	var plain := await _start(t, "prisoner", [] as Array[TraitDef], Town.Look.NIGHT)
	var before := {}
	for i in plain._crowd.citizens.size():
		if plain._crowd.citizens[i].night_indoors:
			before[i] = true
	await _free(t, plain)
	var m := await _start(t, "prisoner", _def("curfew"), Town.Look.NIGHT)
	var c := _trait_of(m) as CurfewTrait
	t.check(c != null, "a NIGHT Tier 3 night carries Curfew")
	if c != null:
		var same := not before.is_empty()
		var by_night := 0
		var curfewed := 0
		for i in m._crowd.citizens.size():
			var p: Person = m._crowd.citizens[i]
			if p.curfewed:
				curfewed += 1
				same = same and not before.has(i)
			elif p.night_indoors:
				by_night += 1
				same = same and before.has(i)
		t.check(same and by_night == before.size(), "NightRules keeps the same %d indoors as without the trait (%d)" % [before.size(), by_night])
		var left := _eligible_left(m)
		var share := float(curfewed) / maxf(float(curfewed + left), 1.0)
		t.check(curfewed > 0 and absf(share - CurfewTrait.CURFEW_INDOORS) <= 0.02,
			"and the curfew keeps %.3f of the rest at home (%d of %d)" % [share, curfewed, curfewed + left])
	await _free(t, m)


## A digest of the town's people in `m`: each one's indoors, hidden and curfew state, where he stands, his mind and his post.
static func _people_digest(m: Mission) -> String:
	var rows := PackedStringArray()
	for p in m._crowd.citizens + m._crowd.soldiers:
		rows.append("%d%d%d%d/%.4f,%.4f/%d/%d/%d/%d" % [int(p.inside), int(p.night_indoors), int(p.visible), int(p.curfewed), p.ground_pos.x,
			p.ground_pos.y, int(p.mind), int(p.is_alive()), p.post_group, p.beat_index])
	rows.append("beats %d" % m._crowd._beats.size())
	return str(hash("\n".join(rows)))


## An Endless night (a God Night) never carries a trait: forced or not, NightRules' night plays the same, digest for digest.
static func _curfew_endless(t) -> void:
	var digests: Array[String] = []
	for defs: Array[TraitDef] in [[] as Array[TraitDef], _def("curfew")]:
		var m := await _start(t, "prisoner", defs, Town.Look.NIGHT, true)
		t.check(m._descent == null or m._descent.traits.is_empty(), "an Endless night carries no trait (%d forced)" % defs.size())
		var d := _people_digest(m)
		Person.frame_base = Engine.get_process_frames()  # each run steps its people from the same frame count
		for i in 40:
			m._rules.advance(0.25)
			m._crowd.advance(0.25)
			m._crowd.step_people(0.25)
		digests.append(d + "/" + _people_digest(m))
		await _free(t, m)
	t.check(digests.size() == 2 and digests[0] == digests[1], "an Endless NIGHT night is the same with Curfew forced as without (%s)" % [digests])


## Religious Night (spec §5.3): the preachers, their stops and listeners, the turn, the ear, the rite, a preacher's death, the four
## Aldermere nights of clergy (ruling R3) and the plate when none could be found.
static func _religious(t) -> void:
	_religious_town(t)
	_religious_walk(t)
	_religious_turn(t)
	_religious_held(t)
	_religious_ear(t)
	_religious_rite(t)
	_religious_killed(t)
	await _religious_missions(t)
	await _religious_plate(t)


## A bare Aldermere (_world()) with up to `clergy` of its clergy out of doors besides the `free` lay citizens.
static func _church(free := 0, clergy := 99) -> Dictionary:
	var s := _world(free)
	var n := 0
	for p in (s.crowd as Crowd).citizens:
		if n < clergy and p.profile != null and CitizenProfile.is_clergy(p.profile.role):
			p.inside = false
			n += 1
	return s


## A Religious Night set up on the bare town `s`, with no director.
static func _sermons(s: Dictionary) -> ReligiousNightTrait:
	var tr := TraitBook.by_id("religious_night").make_trait() as ReligiousNightTrait
	(s.crowd as Crowd).traits = [tr]
	tr.setup(s.crowd, s.town, null, RandomNumberGenerator.new())
	return tr


## Three of the town's clergy preach, each alone on a loop of every plaza from a plaza of his own, tagged PREACHER; fewer free, fewer; none
## free, the trait is not heard.
static func _religious_town(t) -> void:
	t.check(ReligiousNightTrait.PREACHERS == 3 and ReligiousNightTrait.PREACH_STOP == 20.0 and ReligiousNightTrait.PREACH_PULL == 4.0
		and ReligiousNightTrait.PREACH_TURN == 3 and ReligiousNightTrait.PREACH_EAR == 3.0, "Religious Night's numbers are the spec's")
	var s := _church()
	var tr := _sermons(s)
	t.check(tr.gain_text() == "0 listeners turned" and tr.cost_text() == "0 signs heard by preachers" and tr.plate_note() == "",
		"the texts read their counters, and the plate needs no note")
	t.check(tr.stops.size() >= 3, "the preachers loop through the town's plazas (%d stops)" % tr.stops.size())
	var men := tr.people()
	var fair := men.size() == ReligiousNightTrait.PREACHERS
	var firsts := {}
	for pr: ReligiousNightTrait.Preacher in tr.preachers:
		var p: Person = pr.man
		fair = fair and CitizenProfile.is_clergy(p.profile.role) and p.mind == Person.Mind.DUTY and pr.route.active and pr.route.loop \
			and pr.route.acolytes.is_empty() and pr.route.route.size() == tr.stops.size() and p.anchor == pr.route.goal()
		firsts[pr.route.route[0]] = true
	t.check(fair, "three clergy walk a loop of every plaza, alone, on duty to the first (%d)" % men.size())
	t.check(firsts.size() == men.size(), "each starts from a plaza of his own (%d)" % firsts.size())
	var labels := PackedStringArray()
	for tag in tr.tags():
		labels.append(tag.label)
	t.check(labels.size() == 3 and labels.count("PREACHER") == 3, "each is tagged PREACHER (%s)" % [labels])
	# The first preacher starts the night preaching at his first stop, so the mood plays whenever he is in view.
	var was_view := Person.view
	Person.view = Rect2(Vector2(100000.0, 100000.0), Vector2(10.0, 10.0))
	t.check(tr.music_mood() == &"", "no mood while no preacher preaching is in view")
	Person.view = Rect2()
	t.check(tr.music_mood() == ReligiousNightTrait.MOOD, "and the rite's mood plays from 0:00, the first preacher preaching in view")
	Person.view = was_view
	tr.release()
	_done(s)
	var two := _church(0, 2)
	var tr2 := _sermons(two)
	t.check(tr2.people().size() == 2 and tr2.plate_note() == "", "with two clergy free, two preach (%d)" % tr2.people().size())
	tr2.release()
	_done(two)
	var none := _church(1, 0)
	var tr3 := _sermons(none)
	t.check(tr3.people().is_empty() and tr3.tags().is_empty() and tr3.plate_note() == "no preacher could be found",
		"with none free nobody preaches and the plate says so (%s)" % tr3.plate_note())
	var out: Person = null
	for p in (none.crowd as Crowd).citizens:
		if not p.inside:
			out = p
	var pts: Array[Vector2] = [out.ground_pos]
	tr3.on_cast("heaven", out.ground_pos)
	t.check(tr3.sign_scale(out, pts, &"fire", false) == 1.0 and tr3.cost == 0 and tr3.gain == 0 and tr3.music_mood() == &"",
		"and the trait is not heard: no sign doubled, no one turned, no mood")
	tr3.release()
	_done(none)


## One frame of a bare town's Religious Night at WALK_DT: the trait, then each preacher's own frame (his walking).
static func _walk_frame(tr: ReligiousNightTrait) -> void:
	tr.step(null, WALK_DT)
	for pr: ReligiousNightTrait.Preacher in tr.preachers:
		if is_instance_valid(pr.man):
			(pr.man as Person).frame(WALK_DT)


## The preachers walk to their plazas (their own walking, frame by frame) and each preaches PREACH_STOP there, standing, in the rite's mood
## while he is in view; then he walks on to the next plaza.
static func _religious_walk(t) -> void:
	var s := _church()
	var tr := _sermons(s)
	var was_view := Person.view
	Person.view = Rect2()  # no camera: everyone is in view
	var begun := {}
	var at_stop := true
	var mood := false
	var elapsed := 0.0
	while elapsed < 120.0 and begun.size() < tr.preachers.size():
		_walk_frame(tr)
		elapsed += WALK_DT
		for i in tr.preachers.size():
			var pr: ReligiousNightTrait.Preacher = tr.preachers[i]
			if pr.left > 0.0 and not begun.has(i):
				begun[i] = true
				at_stop = at_stop and (pr.man as Person).ground_pos.distance_to(pr.route.goal()) <= VigilRoute.ARRIVE
				mood = mood or tr.music_mood() == ReligiousNightTrait.MOOD
	t.check(begun.size() == tr.preachers.size() and at_stop, "each preacher walks to his plaza and preaches there (%d of %d within %.0f s)"
		% [begun.size(), tr.preachers.size(), elapsed])
	t.check(mood and ReligiousNightTrait.MOOD == &"rite", "the rite's mood plays while one preaches in view")
	Person.view = Rect2(Vector2(100000.0, 100000.0), Vector2(10.0, 10.0))
	t.check(tr.music_mood() == &"", "and not while none preaching is in view")
	Person.view = Rect2()
	# One stop from its start: PREACH_STOP seconds, standing on duty; then on to the next plaza.
	var pr0: ReligiousNightTrait.Preacher = tr.preachers[0]
	var p0: Person = pr0.man
	var guard := 0
	while pr0.left > 0.0 and guard < 1200:
		_walk_frame(tr)
		guard += 1
	guard = 0
	while pr0.left <= 0.0 and guard < 3600:
		_walk_frame(tr)
		guard += 1
	var stop := pr0.route.goal()
	var steady := true
	var seconds := 0.0
	while pr0.left > 0.0 and seconds < 30.0:
		_walk_frame(tr)
		seconds += WALK_DT
		steady = steady and p0.mind == Person.Mind.DUTY and p0.ground_pos.distance_to(stop) <= VigilRoute.ARRIVE
	t.near(seconds, ReligiousNightTrait.PREACH_STOP, 0.1, "a stop lasts PREACH_STOP (%.2f s)" % seconds)
	t.check(steady, "he stands at his plaza the whole stop")
	t.check(pr0.route.goal() != stop and p0.anchor == pr0.route.goal(), "then he walks on to the next plaza")
	for i in 180:
		_walk_frame(tr)
	t.check(p0.ground_pos.distance_to(stop) > VigilRoute.ARRIVE, "and leaves the last one behind (%.1f away)" % p0.ground_pos.distance_to(stop))
	Person.view = was_view
	tr.release()
	_done(s)


## A power cast in sight of a preaching crowd turns PREACH_TURN of its listeners into Believers, once a stop (spec §5.3).
static func _religious_turn(t) -> void:
	var s := _church(8)
	var crowd: Crowd = s.crowd
	crowd.sight_scale = 1.0
	var tr := _sermons(s)
	var pr: ReligiousNightTrait.Preacher = tr.preachers[0]
	var p: Person = pr.man
	var stop := pr.route.goal()
	var lay: Array[Person] = []
	for c in crowd.citizens:
		if not c.inside and not CitizenProfile.is_clergy(c.profile.role):
			lay.append(c)
	# Five calm citizens within PREACH_PULL of his plaza, one just beyond it, the others far off.
	var offs: Array[Vector2] = [Vector2(1.5, 0.0), Vector2(0.0, 2.5), Vector2(-3.0, 0.0), Vector2(0.0, -3.5), Vector2(2.5, 2.5), Vector2(4.5, 0.0)]
	for i in lay.size():
		var c := lay[i]
		c.mind = Person.Mind.CALM
		c.profile.faith = CitizenProfile.Faith.NONE
		c.ground_pos = stop + (offs[i] if i < offs.size() else Vector2(30.0 + i, 30.0))
	# (Task 10 audit) A calm citizen a director holds in place -- the Festival's goers, the Procession's Prince and attendants, a stay of
	# 1000 s, over ReligiousNightTrait.HELD_STAY (_religious_held lets the routine count it down first) -- stands within reach too: he
	# is the director's, never a listener.
	lay[6].ground_pos = stop + Vector2(-1.5, -1.5)
	lay[6].stay_left = 1000.0
	var held_at := lay[6].anchor
	var day := [lay[0].anchor, lay[0].last_place, lay[0].stay_left]
	tr.on_cast("heaven", stop)
	t.check(pr.left == ReligiousNightTrait.PREACH_STOP and pr.listeners.is_empty() and tr.gain == 0,
		"a cast before anyone has gathered round him (he starts the night preaching at his first stop) turns no one")
	p.ground_pos = stop
	tr.step(null, 0.05)
	t.check(pr.left > 0.0, "a preacher at his plaza preaches (%.1f s left)" % pr.left)
	var heard: Array[Person] = []
	for l: ReligiousNightTrait.Listener in pr.listeners:
		heard.append(l.man)
	t.check(lay.size() == 8 and heard.size() == 5 and not heard.has(lay[5]) and not heard.has(lay[6]),
		"the five calm citizens within 4.0 stop and listen; the one 4.5 away and the one a director holds in place do not (%d)" % heard.size())
	t.check(lay[6].anchor == held_at and is_equal_approx(lay[6].stay_left, 1000.0), "and his hold is left as it was")
	var gathered := not heard.is_empty()
	for c in heard:
		gathered = gathered and c.mind == Person.Mind.CALM and c.last_place == RoutineManager.Place.LEISURE \
			and c.anchor.distance_to(stop) <= ReligiousNightTrait.LISTEN_FAR + 0.5
	t.check(gathered, "each stays calm and stands near him to listen")
	tr.on_cast("heaven", stop + Vector2(40.0, 0.0))
	t.check(tr.gain == 0, "a cast out of the crowd's sight turns no one (%d)" % tr.gain)
	tr.on_cast("heaven", stop + Vector2(1.0, 1.0))
	t.check(tr.gain == 3 and _believers(heard) == 3,
		"a cast before the five turns exactly three (gain %d, %d believe)" % [tr.gain, _believers(heard)])
	tr.on_cast("heaven", stop + Vector2(1.0, 1.0))
	t.check(tr.gain == 3 and _believers(heard) == 3, "a second cast at the same stop turns none (gain %d)" % tr.gain)
	t.check(tr.gain_text() == "3 listeners turned" and tr.bonus() == 3, "the gain text, and the bonus it pays")
	# The stop ends: the listeners go back to their day, the preacher on to the next plaza.
	var guard := 0
	while pr.left > 0.0 and guard < 500:
		tr.step(null, 0.05)
		guard += 1
	t.check(pr.left <= 0.0 and pr.listeners.is_empty() and lay[0].anchor == day[0] and lay[0].last_place == day[1]
		and is_equal_approx(lay[0].stay_left, day[2]), "after the stop his listeners take their day up where they left it")
	t.check(pr.route.goal() != stop and p.anchor == pr.route.goal(), "and he walks on")
	tr.release()
	_done(s)


static func _believers(people: Array[Person]) -> int:
	var n := 0
	for p in people:
		n += 1 if p.profile.faith == CitizenProfile.Faith.BELIEVER else 0
	return n


## The suspicion one seen sign adds when its witness stands `dist` from a preacher, with Religious Night on or off: [rise, the trait's cost].
static func _ear_rise(dist: float, on: bool) -> Array:
	var s := _church(1)
	var crowd: Crowd = s.crowd
	crowd.sight_scale = 1.0
	var tr := _sermons(s)
	if not on:
		crowd.traits = []
	var preacher: Person = tr.preachers[0].man
	var w: Person = null
	for p in crowd.citizens:
		if not p.inside and not CitizenProfile.is_clergy(p.profile.role):
			w = p
	for p in crowd.citizens:
		if p != preacher and p != w:
			p.inside = true
	preacher.ground_pos = Vector2(20.0, 20.0)
	w.ground_pos = preacher.ground_pos + Vector2(dist, 0.0)
	var pts: Array[Vector2] = [w.ground_pos + Vector2(2.0, 0.0)]
	var before := crowd.suspicion.value
	crowd._sign(pts, 8.0, &"fire")
	var out := [crowd.suspicion.value - before, tr.cost]
	tr.release()
	_done(s)
	return out


## One sign of `look` (seen, or only heard) whose witness stands 2.5 from a preacher, through Crowd._sign() with Religious Night and the
## Thunderstorm each on or off, in a town that already knows when `known`: [the rise, the storm's gain, Religious Night's cost, Religious
## Night's gain].
static func _pair_sign(look: StringName, heard: bool, preachers: bool, storm: bool, known := false) -> Array:
	var s := _church(1)
	var crowd: Crowd = s.crowd
	crowd.sight_scale = 1.0
	var rn := _sermons(s)
	var rain := ThunderstormTrait.new()
	var on: Array[CivTrait] = []
	if preachers:
		on.append(rn)
	if storm:
		on.append(rain)
	crowd.traits = on
	var preacher: Person = rn.preachers[0].man
	var w: Person = null
	for p in crowd.citizens:
		if not p.inside and not CitizenProfile.is_clergy(p.profile.role):
			w = p
	for p in crowd.citizens:
		if p != preacher and p != w:
			p.inside = true
	preacher.ground_pos = Vector2(20.0, 20.0)
	w.ground_pos = preacher.ground_pos + Vector2(2.5, 0.0)
	var pts: Array[Vector2] = [w.ground_pos + Vector2(2.0, 0.0)]
	if known:
		crowd.suspicion.know("a test")
	var before := crowd.suspicion.value
	if heard:
		crowd._sign(pts, 0.5, look, 0.0, 1.0, 12.0)
	else:
		crowd._sign(pts, 8.0, look)
	var out := [crowd.suspicion.value - before, rain.gain, rn.cost, rn.gain]
	rn.release()
	_done(s)
	return out


## Thunderstorm and Religious Night drawn together (a Tier 4-5 pair) through Crowd._sign()'s one counting hook (rulings R18, R18a, R20).
## A sign the rain silenced added nothing: it is the storm's gain, and counts for neither Religious Night's gain nor its cost. A sign the
## preacher's ear doubled counts once, for Religious Night alone; a lightning the rain halved and the ear doubled counts once for each; a
## town that already knows counts for neither, heard or seen; and a seen unnatural sign, which takes no trait's scale, is no doubled sign.
static func _storm_preachers(t) -> void:
	var fire := float(_pair_sign(&"fire", false, false, false)[0])
	var lightning := float(_pair_sign(&"lightning", false, false, false)[0])
	t.check(fire > 0.0 and lightning > 0.0, "with no trait a seen fire and a seen lightning add (%.2f, %.2f)" % [fire, lightning])
	var preached := _pair_sign(&"fire", true, true, false)
	t.check(float(preached[0]) > 0.0 and int(preached[2]) == 1, "without the rain a heard sign by a preacher adds and costs Religious Night 1 (%s)" % [preached])
	var hushed := _pair_sign(&"fire", true, true, true)
	t.check(float(hushed[0]) == 0.0 and int(hushed[1]) == 1 and int(hushed[2]) == 0 and int(hushed[3]) == 0,
		"in the rain the same heard sign adds nothing: the storm gains it, Religious Night neither gains nor pays for it (rise, storm gain, cost, gain: %s)"
		% [hushed])
	var hushed_known := _pair_sign(&"fire", true, true, true, true)
	t.check(float(hushed_known[0]) == 0.0 and int(hushed_known[1]) == 0 and int(hushed_known[2]) == 0 and int(hushed_known[3]) == 0,
		"once the town knows, a heard sign in the rain counts for neither (%s)" % [hushed_known])
	var doubled := _pair_sign(&"fire", false, true, true)
	t.check(absf(float(doubled[0]) - fire * 2.0) < 0.0001 and int(doubled[1]) == 0 and int(doubled[2]) == 1,
		"a seen fire by a preacher in the rain adds twice (%.2f against %.2f) and counts once, for Religious Night only (%s)" % [doubled[0], fire, doubled])
	var both := _pair_sign(&"lightning", false, true, true)
	t.check(absf(float(both[0]) - lightning) < 0.0001 and int(both[1]) == 1 and int(both[2]) == 1,
		"a seen lightning there, halved and doubled, adds the plain rise (%.2f against %.2f) and counts once for each (%s)" % [both[0], lightning, both])
	var known := _pair_sign(&"lightning", false, true, true, true)
	t.check(float(known[0]) == 0.0 and int(known[1]) == 0 and int(known[2]) == 0, "once the town knows it counts for neither (%s)" % [known])
	var unnatural := _pair_sign(Suspicion.UNNATURAL, false, true, true)
	t.check(float(unnatural[0]) > 0.0 and int(unnatural[1]) == 0 and int(unnatural[2]) == 0,
		"a seen unnatural sign makes the town know, but no trait scaled it: it counts for neither (%s)" % [unnatural])


## A director's hold outlasts the routine (Task 10, fix round 1). A calm citizen held in place -- the 1000 s stay FestivalDirector.send_to
## and ProcessionDirector._place give the Festival's goers and the Procession's Prince -- is no listener even after 30 s of the routine
## counting it down, past NightRules' 999 s marker; a calm citizen on an ordinary stay beside him is. The hold stays over HELD_STAY for
## longer than any Tier 3-5 board night lasts.
static func _religious_held(t) -> void:
	const HOLD := 1000.0
	var s := _church(8)
	var crowd: Crowd = s.crowd
	var tr := _sermons(s)
	var pr: ReligiousNightTrait.Preacher = tr.preachers[0]
	var stop := pr.route.goal()
	var lay: Array[Person] = []
	for c in crowd.citizens:
		if not c.inside and not CitizenProfile.is_clergy(c.profile.role):
			lay.append(c)
	# Two calm citizens arrived near his plaza (no goal), the held one as a director leaves him; the rest far off.
	for i in lay.size():
		var c := lay[i]
		c.mind = Person.Mind.CALM
		c.profile.faith = CitizenProfile.Faith.NONE
		c.ground_pos = stop + (Vector2(1.5, 0.0) if i == 0 else (Vector2(-1.5, 0.0) if i == 1 else Vector2(30.0 + i, 30.0)))
		c.anchor = c.ground_pos
		c._goal = Vector2.INF
		c._path = PackedVector2Array()
	lay[0].stay_left = HOLD
	lay[1].stay_left = 45.0
	for i in 30:
		crowd.routine.step(1.0)
	var held_at := lay[0].anchor
	var held_stay := lay[0].stay_left
	t.check(lay.size() == 8 and held_stay < NightRules.HOLD_STAY and held_stay > ReligiousNightTrait.HELD_STAY and lay[1].stay_left > 0.0
		and not lay[0].has_goal() and not lay[1].has_goal(),
		"30 s of the routine count both stays down and send neither on (held %.0f, past the 999 s marker; ordinary %.0f)" % [held_stay,
			lay[1].stay_left])
	(pr.man as Person).ground_pos = stop
	tr.step(null, 0.05)
	var heard: Array[Person] = []
	for l: ReligiousNightTrait.Listener in pr.listeners:
		heard.append(l.man)
	t.check(pr.left > 0.0 and heard.has(lay[1]) and not heard.has(lay[0]),
		"the preacher's stop takes the one on an ordinary stay and never the one a director holds (%d listen)" % heard.size())
	t.check(lay[0].anchor == held_at and is_equal_approx(lay[0].stay_left, held_stay), "and the hold is left as it was")
	var longest := 0.0
	for id in TierBook.all():
		if TierBook.tier_of(id) < TraitBook.TIER:
			continue
		var def := TierBook.board(id)
		var night := def.clock
		if def.has_acts():
			night = 0.0
			for a: ActDef in def.acts:
				night += a.clock
		longest = maxf(longest, night)
	t.check(longest > 0.0 and longest < HOLD - ReligiousNightTrait.HELD_STAY,
		"a hold stays over HELD_STAY for %.0f s, longer than the longest Tier 3-5 board night (%.0f s, every act counted)" % [
			HOLD - ReligiousNightTrait.HELD_STAY, longest])
	tr.release()
	_done(s)


## A sign whose witness stands within PREACH_EAR of a preacher counts twice (spec §5.3); one beyond it counts once.
static func _religious_ear(t) -> void:
	var base: float = _ear_rise(2.5, false)[0]
	var near := _ear_rise(2.5, true)
	var far := _ear_rise(3.5, true)
	t.check(base > 0.0 and absf(float(near[0]) - base * 2.0) < 0.0001 and int(near[1]) == 1,
		"a sign seen 2.5 from a preacher adds twice the base (%.2f against %.2f), cost %d" % [near[0], base, near[1]])
	t.check(absf(float(far[0]) - base) < 0.0001 and int(far[1]) == 0, "one seen 3.5 away adds the base (%.2f), cost %d" % [far[0], far[1]])


## The Banishing Rite calls a preacher like any cleric (spec §5.3): he answers, his route ends, and he goes to the ring.
static func _religious_rite(t) -> void:
	var s := _church()
	var crowd: Crowd = s.crowd
	crowd.profile = ResponseProfile.for_tier(ResponseProfile.Tier.PREPARED)
	crowd.rite = BanishingRite.new().setup(crowd, s.env, s.grid)
	var tr := _sermons(s)
	t.check(crowd.rite.state == BanishingRite.State.IDLE, "a Prepared town holds a rite")
	var men := tr.people()
	for p in crowd.citizens:
		if CitizenProfile.is_clergy(p.profile.role) and not men.has(p):
			p.inside = true  # the other clergy are indoors: only the preachers can answer
	var pr: ReligiousNightTrait.Preacher = tr.preachers[0]
	var p: Person = pr.man
	var frightened: Person = tr.preachers[2].man
	frightened.mind = Person.Mind.PANIC
	t.check(crowd.answers_rite(p) and not crowd.answers_rite(frightened), "a preacher on his route answers the rite; a frightened one does not")
	frightened.go_duty(tr.preachers[2].route.goal())
	crowd.rite.begin()
	var place := Vector2.INF
	for e: Array in crowd.rite.circle:
		if e[0] == p:
			place = e[1]
	t.check(place != Vector2.INF and p.mind == Person.Mind.DUTY and p.anchor == place and crowd.rite.circle.size() == men.size(),
		"the rite calls him to the ring, as it calls every preacher (%d called)" % crowd.rite.circle.size())
	tr.step(null, 0.25)
	t.check(not pr.route.active and not tr.people().has(p) and p.anchor == place and tr.tags().is_empty(),
		"his route ends, his tag goes, and his duty is the rite's")
	var elapsed := 0.0
	while elapsed < 60.0 and p.ground_pos.distance_to(place) > BanishingRite.RING_REACH:
		tr.step(null, WALK_DT)
		crowd.rite.step(WALK_DT)
		p.frame(WALK_DT)
		elapsed += WALK_DT
	t.check(p.ground_pos.distance_to(place) <= BanishingRite.RING_REACH and p.mind == Person.Mind.DUTY and p.anchor == place,
		"he goes to his place in the ring (%.1f s)" % elapsed)
	tr.release()
	_done(s)


## A preacher killed mid-sermon (spec §5.3, ruling R2): his listeners go back to their day, the other two preach on, and nothing reads his
## body once it is freed.
static func _religious_killed(t) -> void:
	var s := _church(3)
	var crowd: Crowd = s.crowd
	var tr := _sermons(s)
	var pr: ReligiousNightTrait.Preacher = tr.preachers[0]
	var p: Person = pr.man
	var stop := pr.route.goal()
	var lay: Array[Person] = []
	for c in crowd.citizens:
		if not c.inside and not CitizenProfile.is_clergy(c.profile.role):
			c.mind = Person.Mind.CALM
			c.ground_pos = stop + Vector2(1.0 + 0.5 * lay.size(), 0.5)
			lay.append(c)
	var day: Array[Vector2] = []
	for c in lay:
		day.append(c.anchor)
	p.ground_pos = stop
	tr.step(null, 0.05)
	t.check(pr.left > 0.0 and pr.listeners.size() == 3, "he preaches to three (%d)" % pr.listeners.size())
	crowd._field.kill(p, &"smite")
	tr.on_killed(p, &"smite")
	tr.step(null, 0.05)
	var others := tr.people()
	var labels := PackedStringArray()
	for tag in tr.tags():
		labels.append(tag.label)
	t.check(others.size() == 2 and not others.has(p) and labels.count("PREACHER") == 2, "the trait runs on with two preachers (%d)" % others.size())
	var back := true
	for i in lay.size():
		back = back and lay[i].anchor == day[i] and lay[i].mind == Person.Mind.CALM
	t.check(back and pr.listeners.is_empty(), "his listeners go back to their day")
	var pts: Array[Vector2] = [stop]
	p.free()
	for i in 20:
		tr.step(null, 0.25)
	tr.on_cast("heaven", stop)
	tr.on_killed(lay[0], &"smite")
	var scale := tr.sign_scale(lay[1], pts, &"fire", false)
	t.check(tr.people().size() == 2 and tr.tags().size() == 2 and tr.gain == 0 and scale == 1.0 and tr.music_mood() == &"",
		"with his body freed the trait reads on, with no error")
	tr.release()
	_done(s)


## Religious Night on Aldermere's Tier 3-4 nights of clergy (spec §5.3, ruling R3): three free clergy preach on each, none a wish's or the
## director's own; every act's director holds them (R13), is never offered one and keeps its own clergy. On The Sermon a preacher killed
## in the night leaves the trait running with two.
static func _religious_missions(t) -> void:
	for id in ["bishop", "sermon", "vigil_flame", "heretic_hunt"]:
		var m := await _start(t, id, _def("religious_night"))
		var c := _trait_of(m) as ReligiousNightTrait
		if c == null:
			t.check(false, "%s carries Religious Night" % id)
			await _free(t, m)
			continue
		var d: MissionDirector = m._rules.director
		var men := c.people()
		var wished: Array = []
		for w in m._descent.wishes:
			wished.append_array(w.people())
		var fair := d != null and men.size() == ReligiousNightTrait.PREACHERS
		for p in men:
			fair = fair and CitizenProfile.is_clergy(p.profile.role) and p.mind == Person.Mind.DUTY and not wished.has(p) \
				and d.reserved.has(p) and not d.busy(p)
		t.check(fair, "%s: %d preachers, clergy on their loops, none a wish's, each in the director's reserved list" % [id, men.size()])
		var lay: Array[Person] = []
		var clergy: Array[Person] = []
		d._sort_citizens(clergy, lay)
		var offered := false
		for p in men:
			offered = offered or clergy.has(p) or lay.has(p)
		var own: Array = []
		if d is SermonDirector:
			own.append((d as SermonDirector).preacher)
			own.append_array((d as SermonDirector).acolytes)
		elif d is VigilFlameDirector and (d as VigilFlameDirector).vigil != null:
			own.append_array((d as VigilFlameDirector).vigil.walkers())
		var apart := true
		for p: Variant in own:
			apart = apart and p != null and not men.has(p)
		t.check(not offered and apart, "%s: the director is never offered a preacher and keeps its own clergy (%d)" % [id, own.size()])
		if id == "sermon" and not men.is_empty():
			var p: Person = men[0]
			m._crowd._field.kill(p, &"smite")
			for i in 8:
				m._rules.advance(0.25)
				m._crowd.advance(0.25)
			t.check(c.people().size() == 2 and not c.people().has(p), "%s: a preacher killed in the night leaves two preaching" % id)
		await _free(t, m)


## With no cleric free the trait is not heard, and the night's plate says so (spec §5.3): the line is the brief's, word for word.
static func _religious_plate(t) -> void:
	var m := await _start(t, "prisoner", _def("religious_night"))
	var c := _trait_of(m) as ReligiousNightTrait
	t.check(c != null and m._hud.traits_plate_lines() == PackedStringArray(["Religious Night: %s / %s" % [c.def.gain, c.def.cost]]),
		"with preachers the plate reads the trait's gain and cost")
	if c != null:
		c.release()
		for p in m._crowd.citizens:
			if p.profile != null and CitizenProfile.is_clergy(p.profile.role):
				p.inside = true
		var none := TraitBook.by_id("religious_night").make_trait() as ReligiousNightTrait
		none.setup(m._crowd, m._town, m._rules.director, RandomNumberGenerator.new())
		m._descent.traits[0] = none
		t.check(none.people().is_empty() and m._hud.traits_plate_lines() == PackedStringArray(["Religious Night: no preacher could be found"]),
			"with none the plate says: %s" % [m._hud.traits_plate_lines()])
		var rows: Array = m._hud._trait_rows(Hud.TRAITS_WRAP)
		t.check(rows.size() == 2 and String(rows[1][0]) == "no preacher could be found", "the plate's rows: the name, then the note")
	await _free(t, m)

