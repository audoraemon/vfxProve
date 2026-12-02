extends RefCounted
## Civilization Traits step 1, Task 5: Bell Under Repair and Dry Wind (spec §5.5-§5.6) on built towns, with the trait on and off.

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


static func _def(id: String) -> Array[TraitDef]:
	var out: Array[TraitDef] = [TraitBook.by_id(id)]
	return out


## A board night of `id` in Aldermere carrying the forced trait defs.
static func _start(t, id: String, defs: Array[TraitDef]) -> Mission:
	City.use(&"aldermere")
	var m: Mission = load("res://scenes/mission.tscn").instantiate()
	m.autostart = false
	m.mission_id = id
	m.board = true
	m.wish_seed = Descent.seed_for(0, id)
	m.traits_mode = "none"
	m.forced_trait_defs = defs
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
static func _catch_times(most: int, with_trait: bool, lo: float, hi: float) -> Array[float]:
	var s := _world()
	var crowd: Crowd = s.crowd
	if with_trait:
		crowd.traits = [DryWindTrait.new()]
	var out: Array[float] = []
	var fm: FireManager = crowd.fires
	var i := 0
	for src in _sources(s, lo, hi, most):
		i += 1
		fm._rng.seed = i
		fm.ignite(src, 0.5)
		var elapsed := 0.0
		var caught := false
		while elapsed < CATCH_CAP and fm.fires.has(src):
			fm._burn(0.25)
			elapsed += 0.25
			if fm.fires.size() > 1:
				caught = true
				break
		out.append(elapsed if caught else CATCH_CAP)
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
