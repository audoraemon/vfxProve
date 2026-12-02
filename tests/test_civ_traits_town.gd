extends RefCounted
## Civilization Traits step 1: Bell Under Repair, Dry Wind, Thunderstorm, Festival Night and Curfew (spec §5) on built towns, with the
## trait on and off.

const LOADOUT := ["heaven", "tsunami", "cinder", "nova"]
const AT := Vector2(0.8, 2.0)
## The longest a fire is given to catch a neighbour.
const CATCH_CAP := 120.0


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
		t.check(tr2.cost == 1, "and counts one for the scaffold (%d)" % tr2.cost)
		tr2.sign_scale(other, pts, &"fire", false)
		t.check(tr2.cost == 1, "an ordinary witness does not count (%d)" % tr2.cost)
		var before := tr2.tags().size()
		tr2.on_killed(w1, &"smite")
		w1.die(&"smite")
		t.check(tr2.tags().size() == before - 1, "a killed worker loses his tag, with no error")
		tr2.sign_scale(w1, pts, &"fire", false)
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


## The suspicion one seen (or only heard) cast of `look` adds in a bare town, with `tr` forced on or not.
static func _rise(tr: CivTrait, look: StringName, heard: bool) -> float:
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
	tr.on_fire(&"died_alone", null)
	t.check(tr.cost == 1, "died_alone counts a drowned fire (%d)" % tr.cost)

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
	t.check(noise_plain > 0.0 and noise == 0.0 and noise_tr.gain == 1, "a heard-only unnatural noise adds nothing in the rain (%.2f against %.2f)" % [noise, noise_plain])
	var heard := _rise(ThunderstormTrait.new(), &"lightning", true)
	t.check(heard == 0.0, "a heard-only lightning adds nothing either (%.2f)" % heard)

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
	t.check(scale == 1.0 and tr.cost == 1, "a sign seen from the square costs 1 and scales nothing (%.1f, %d)" % [scale, tr.cost])
	eye.ground_pos = far
	tr.sign_scale(eye, pts, &"lightning", false)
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
	t.check(scale == 1.0 and tr.cost == 1, "a sign a patrol soldier witnessed costs 1 and scales nothing (%.1f, %d)" % [scale, tr.cost])
	tr.sign_scale(yard, pts, &"lightning", false)
	tr.sign_scale(eye, pts, &"lightning", false)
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

