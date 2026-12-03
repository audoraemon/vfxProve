extends RefCounted
## Civilization Traits step 1, Task 2: the hooks through Descent, Mission, Crowd, Suspicion and FireManager. A counting trait
## stands in for the real ones. "No traits changes nothing" is proved by the refs rows digest | crowd_check | calm (recorded
## checksums), which this task's change must leave where they were.

const AT := Vector2(0.8, 2.0)
const LOADOUT := ["heaven", "tsunami", "cinder", "nova"]


## Counts every hook it is called through, and bends the profile's bell climb.
class Counter extends CivTrait:
	var applied := 0
	var set_up := 0
	var steps := 0
	var casts := 0
	var kills := 0
	var fires: Array[StringName] = []
	## What each sign that reached on_sign() added.
	var signs: Array[float] = []
	var scale := 1.0
	var g_text := "gain"
	var c_text := "cost"
	var mood := &""
	var fire := {"spread": 1.0, "grow": 1.0, "reach": 1.0, "patch": 1.0}

	func apply_profile(profile: ResponseProfile) -> void:
		applied += 1
		profile.bell_climb = 99.0

	func setup(_c: Crowd, _t: Town, _d: MissionDirector, _r: RandomNumberGenerator) -> void:
		set_up += 1

	func step(_rules: Rules, _delta: float) -> void:
		steps += 1

	func on_cast(_key: String, _at: Vector2) -> void:
		casts += 1

	func on_killed(_e: DummyEnemy, _kind: StringName) -> void:
		kills += 1

	func on_fire(event: StringName, _s: Structure) -> void:
		fires.append(event)

	func sign_scale(_w: Person, _p: Array[Vector2], _l: StringName, _h: bool) -> float:
		return scale

	func on_sign(_w: Person, _p: Array[Vector2], _l: StringName, _h: bool, added: float) -> void:
		signs.append(added)

	func fire_scale() -> Dictionary:
		return fire

	func music_mood() -> StringName:
		return mood

	func gain_text() -> String:
		return g_text

	func cost_text() -> String:
		return c_text


static func _def() -> TraitDef:
	return TraitDef.make("counter", "Counter", &"crowd", Counter, "", "")


static func run(t) -> void:
	await _hooks_called(t)
	await _long_night(t)
	await _off_tiers(t)
	_sign_scale(t)
	_sign_hook(t)
	_fire_hooks(t)
	await _mood(t)
	await _results(t)


## A board night of `id` in Aldermere, started as Game starts one; `mode` is traits_mode, `forced` the defs to carry.
static func _start(t, id: String, mode := "none", forced: Array[TraitDef] = [], god_night := false) -> Mission:
	City.use(&"aldermere")
	var m: Mission = load("res://scenes/mission.tscn").instantiate()
	m.autostart = false
	m.mission_id = id
	m.board = true
	m.wish_seed = Descent.seed_for(0, id)
	m.traits_mode = mode
	m.forced_trait_defs = forced
	m.god_night = god_night
	t.root.add_child(m)
	if not m.is_prewarmed:
		await m.prewarmed
	m.start(PackedStringArray(LOADOUT), 7)
	return m


static func _free(t, m: Mission) -> void:
	m.queue_free()
	await t.process_frame


static func _counter(m: Mission) -> Counter:
	if m._descent == null or m._descent.traits.is_empty():
		return null
	return m._descent.traits[0] as Counter


static func _hooks_called(t) -> void:
	var m := await _start(t, "prisoner", "none", [_def()])
	var c := _counter(m)
	t.check(c != null, "a Tier 3 board night carries the forced trait (tier %d)" % (m._descent.tier if m._descent != null else 0))
	if c == null:
		await _free(t, m)
		return
	t.check(m._crowd.traits == m._descent.traits, "the crowd holds the descent's traits")
	t.check(c.applied == 1, "apply_profile ran once (%d)" % c.applied)
	t.check(is_equal_approx(m._crowd.profile.bell_climb, 99.0), "the trait's profile change reached the crowd (%.1f)" % m._crowd.profile.bell_climb)
	t.check(m._crowd.bell == null or is_equal_approx(m._crowd.bell.climb, 99.0 * m._crowd.climb_scale), "and the bell reads it")
	t.check(c.set_up == 1, "setup ran once (%d)" % c.set_up)
	var before := c.steps
	var r: Rules = m._rules
	for i in 5:
		r.advance(0.05)
	t.check(c.steps == before + 5, "step ran every frame (%d -> %d)" % [before, c.steps])
	r.cast_made.emit(0, "smite", AT)
	r.cast_made.emit(1, "heaven", AT)
	t.check(c.casts == 2, "on_cast ran per cast (%d)" % c.casts)
	var e := DummyEnemy.new()
	m._bf.ctx.field.enemy_killed.emit(e, &"smite")
	m._bf.ctx.field.enemy_killed.emit(e, &"fire")
	t.check(c.kills == 2, "on_killed ran per death (%d)" % c.kills)
	e.free()
	t.check(c.set_up == 1, "setup stays once (%d)" % c.set_up)
	await _free(t, m)


static func _long_night(t) -> void:
	var m := await _start(t, "long_night", "none", [_def()])
	var c := _counter(m)
	t.check(c != null, "The Long Night (Tier 5) carries the forced trait")
	if c == null:
		await _free(t, m)
		return
	t.check(c.set_up == 1 and c.applied == 1, "act 1: setup %d, apply_profile %d" % [c.set_up, c.applied])
	m._rules.advance(0.05)
	var n1 := c.steps
	m.next_act(PackedStringArray(LOADOUT))
	t.check(_counter(m) == c, "act 2 keeps the same trait")
	m._rules.advance(0.05)
	var n2 := c.steps
	if not m._act.is_last():
		m.next_act(PackedStringArray(LOADOUT))
	m._rules.advance(0.05)
	m._rules.advance(0.05)
	t.check(c.steps == n2 + 2 and n2 > n1 and n1 > 0, "step keeps counting through act 3 (%d, %d, %d)" % [n1, n2, c.steps])
	t.check(c.set_up == 1 and c.applied == 1, "setup and apply_profile ran once across all three acts (%d, %d)" % [c.set_up, c.applied])
	await _free(t, m)


static func _off_tiers(t) -> void:
	for id in ["warning", "broken_lanterns"]:
		var m := await _start(t, id, "draw")
		t.check(m._descent != null and m._descent.traits.is_empty() and m._crowd.traits.is_empty(),
			"%s (tier %d) gets no traits with traits_mode draw" % [id, m._descent.tier if m._descent != null else 0])
		await _free(t, m)
	var g := await _start(t, "prisoner", "draw", [], true)
	t.check(g._descent == null or g._descent.traits.is_empty(), "a God Night gets no traits with traits_mode draw")
	await _free(t, g)
	# A Lantern Hunt played as a board night (the DEV tab's Hunt row) keeps its Descent and tier, but no trait: its card shows none
	# (MissionBoard.trait_defs), and the game draws the same (ruling R19).
	var h := await _start(t, MissionBook.EXPEL_INQUISITOR, "draw")
	t.check(h._descent != null and h._descent.tier >= TraitBook.TIER and h._descent.traits.is_empty() and h._crowd.traits.is_empty(),
		"a Tier %d Hunt (%s) gets no traits with traits_mode draw (%d)" % [h._descent.tier if h._descent != null else 0, MissionBook.EXPEL_INQUISITOR,
		h._descent.traits.size() if h._descent != null else -1])
	await _free(t, h)
	var n := await _start(t, "prisoner", "none")
	t.check(n._descent != null and n._descent.traits.is_empty(), "traits_mode none: no traits on a Tier 3 night")
	await _free(t, n)
	var d := await _start(t, "prisoner", "draw")
	t.check(d._descent != null and d._descent.traits.size() == TraitBook.count(d._descent.tier),
		"draw on Tier 3 carries the tier's count (%d)" % d._descent.traits.size())
	await _free(t, d)
	var f := await _start(t, "prisoner", "curfew")
	t.check(f._descent != null and f._descent.traits.size() == 1 and f._descent.traits[0].def.id == "curfew", "an id forces that trait")
	await _free(t, f)


static func _world() -> Dictionary:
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


## One fire sign of `size` seen by a citizen in the open, through Crowd._sign() with a trait of `scale`; the town's value after.
static func _fire_sign(scale: float, size: float) -> float:
	var s := _world()
	var crowd: Crowd = s.crowd
	var c := Counter.new()
	c.scale = scale
	crowd.traits = [c]
	var w: Person = crowd.citizens[0]
	w.inside = false
	w.ground_pos = AT + Vector2(3.0, 0.0)
	crowd._sign([AT] as Array[Vector2], 6.0, &"fire", 0.0, size)
	var v := crowd.suspicion.value
	_done(s)
	return v


static func _sign_scale(t) -> void:
	var base := _fire_sign(1.0, 1.0)
	t.near(base, 20.0, 0.01, "a fire sign at size 1 adds 20 with no scaling (%.2f)" % base)
	t.near(_fire_sign(2.0, 1.0), base * 2.0, 0.01, "a trait x2 doubles it")
	var big := _fire_sign(1.0, 1.5)
	t.near(big, 30.0, 0.01, "size 1.5 adds 30 (%.2f)" % big)
	t.near(_fire_sign(2.0, 1.5), big * 2.0, 0.01, "x2 at size 1.5 adds twice 30: the scale applies after the clamp")
	t.near(_fire_sign(0.0, 1.0), 0.0, 0.01, "a trait x0 adds nothing")
	# No memory entry for a sign the trait let pass: the next one (scale back to 1) is the first of its look.
	var s := _world()
	var crowd: Crowd = s.crowd
	var c := Counter.new()
	crowd.traits = [c]
	var w: Person = crowd.citizens[0]
	w.inside = false
	w.ground_pos = AT + Vector2(3.0, 0.0)
	c.scale = 0.0
	var seen := []
	crowd.sign_seen.connect(func(_w: Person, _l: StringName, _b: StringName, _a: StringName) -> void: seen.append(1))
	crowd._sign([AT] as Array[Vector2], 6.0, &"fire", 0.0, 1.0)
	t.check(seen.is_empty(), "a sign x0 raises no sign_seen")
	c.scale = 1.0
	crowd._sign([AT] as Array[Vector2], 6.0, &"fire", 0.0, 1.0)
	t.near(crowd.suspicion.value, 20.0, 0.01, "the x0 sign left no memory: the next fire sign is the first (%.2f)" % crowd.suspicion.value)
	_done(s)
	var sus := Suspicion.new()
	t.near(sus.sign(&"fire", 3.0, 2.0), 60.0, 0.01, "Suspicion.sign: size 3 clamps to 1.5, then x2")


## Ruling R18: Crowd._sign() tells every trait's on_sign() what a sign really added, after the traits' product and Suspicion's own rules.
## A sign that added nothing reaches no other trait, so it counts for no gain and no cost; only a trait whose own 0 silenced a sign the town
## would have counted is told, with 0 added (ruling R18a: Thunderstorm's silenced sign is its gain). A town that already knows tells
## nobody. sign_scale() is only asked.
static func _sign_hook(t) -> void:
	var s := _world()
	var crowd: Crowd = s.crowd
	var a := Counter.new()
	var b := Counter.new()
	crowd.traits = [a, b]
	var w: Person = crowd.citizens[0]
	w.inside = false
	w.ground_pos = AT + Vector2(3.0, 0.0)
	b.scale = 2.0
	crowd._sign([AT] as Array[Vector2], 6.0, &"fire", 0.0, 1.0)
	t.check(a.signs.size() == 1 and b.signs.size() == 1 and is_equal_approx(a.signs[0], 40.0) and is_equal_approx(b.signs[0], 40.0),
		"a sign that added something reaches every trait once, with the rise after the product (20 x 2) (%s, %s)" % [a.signs, b.signs])
	a.scale = 0.0
	crowd._sign([AT] as Array[Vector2], 6.0, &"fire", 0.0, 1.0)
	t.check(a.signs.size() == 2 and a.signs[1] == 0.0 and b.signs.size() == 1,
		"a sign one trait scales to 0 reaches that trait alone, with nothing added (its own silence); the other hears nothing (%s, %s)" % [a.signs, b.signs])
	crowd.suspicion.know("a test")
	crowd._sign([AT] as Array[Vector2], 6.0, &"fire", 0.0, 1.0)
	t.check(a.signs.size() == 2 and b.signs.size() == 1, "once the town knows, a sign a trait scales to 0 silenced nothing: it reaches nobody (%s, %s)" % [a.signs, b.signs])
	a.scale = 1.0
	crowd._sign([AT] as Array[Vector2], 6.0, &"fire", 0.0, 1.0)
	crowd._sign([AT] as Array[Vector2], 6.0, Suspicion.UNNATURAL, 0.0, 1.0)
	t.check(a.signs.size() == 2 and b.signs.size() == 1, "a sign in a town that already knows reaches no trait (%s, %s)" % [a.signs, b.signs])
	_done(s)
	# Another trait's 0 counts for nobody else (ruling R18a): the storm only halved this seen lightning, so it gains nothing.
	var mixed := _world()
	var storm := ThunderstormTrait.new()
	var hush := Counter.new()
	hush.scale = 0.0
	(mixed.crowd as Crowd).traits = [storm, hush]
	var m: Person = (mixed.crowd as Crowd).citizens[0]
	m.inside = false
	m.ground_pos = AT + Vector2(3.0, 0.0)
	(mixed.crowd as Crowd)._sign([AT] as Array[Vector2], 6.0, &"lightning", 0.0, 1.0)
	t.check(storm.gain == 0 and hush.signs.size() == 1 and hush.signs[0] == 0.0 and (mixed.crowd as Crowd).suspicion.value == 0.0,
		"a lightning another trait silenced adds nothing and gains the storm nothing (gain %d, %s)" % [storm.gain, hush.signs])
	_done(mixed)
	var unnatural := _world()
	var c := Counter.new()
	(unnatural.crowd as Crowd).traits = [c]
	var u: Person = (unnatural.crowd as Crowd).citizens[0]
	u.inside = false
	u.ground_pos = AT + Vector2(3.0, 0.0)
	(unnatural.crowd as Crowd)._sign([AT] as Array[Vector2], 6.0, Suspicion.UNNATURAL, 0.0, 1.0)
	t.check(c.signs.size() == 1 and is_equal_approx(c.signs[0], Suspicion.KNOWN_AT), "a seen unnatural sign reaches the trait with the whole rise to 100 (%s)" % [c.signs])
	_done(unnatural)
	var base := CivTrait.new()
	base.on_sign(null, [] as Array[Vector2], &"fire", false, 20.0)
	t.check(base.gain == 0 and base.cost == 0, "the base trait's on_sign() counts nothing")


static func _fire_hooks(t) -> void:
	var s := _world()
	var crowd: Crowd = s.crowd
	var c := Counter.new()
	crowd.traits = [c]
	var fm: FireManager = crowd.fires
	t.near(fm.trait_scale("spread"), 1.0, 0.0001, "trait_scale is 1 for a neutral trait")
	c.fire = {"spread": 2.0, "grow": 3.0, "reach": 1.0, "patch": 1.0}
	var c2 := Counter.new()
	c2.fire = {"spread": 1.5, "grow": 1.0, "reach": 1.0, "patch": 1.0}
	crowd.traits = [c, c2]
	t.near(fm.trait_scale("spread"), 3.0, 0.0001, "trait_scale is the product of the traits' factors")
	t.near(fm.trait_scale("grow"), 3.0, 0.0001, "and per key")
	crowd.traits = [c]
	c.fire = {"spread": 1.0, "grow": 1.0, "reach": 1.0, "patch": 1.0}
	var houses: Array[Structure] = []
	for st in s.env.structures():
		if FireManager.burns(st) and st.kind == Structure.Kind.HOUSE:
			houses.append(st)
	t.check(houses.size() >= 2, "the town has houses to burn")
	if houses.size() >= 2:
		fm.ignite(houses[0], 0.5)
		for i in 4:
			fm.douse(houses[0])
		t.check(c.fires == [&"doused", &"died_alone"], "a doused fire that caught nothing: doused, died_alone (%s)" % str(c.fires))
		c.fires.clear()
		fm.ignite(houses[1], 0.5)
		fm._put_out(houses[1], false)
		t.check(c.fires == [&"died_alone"], "a building falling alone: died_alone (%s)" % str(c.fires))
		# A neighbour catching: a huge spread and reach make the roll sure, so the first fire catches one building.
		c.fires.clear()
		c.fire = {"spread": 1000.0, "grow": 1.0, "reach": 50.0, "patch": 1.0}
		fm.ignite(houses[0], 1.0)
		fm._burn(0.25)
		t.check(c.fires == [&"spread"] and fm.fires.size() == 2 and int(fm.fires[houses[0]].caught) == 1,
			"a neighbour caught: spread told once, the source counts one (%s, %d fires)" % [str(c.fires), fm.fires.size()])
		var caught: Structure = null
		for st: Structure in fm.fires.keys():
			if st != houses[0]:
				caught = st
		fm._put_out(houses[0], true)
		t.check(c.fires == [&"spread", &"doused"], "the source doused after catching one: doused, not died_alone (%s)" % str(c.fires))
		if caught != null:
			fm._put_out(caught, true)
	_done(s)


static func _mood(t) -> void:
	var m := await _start(t, "prisoner", "none", [_def()])
	var c := _counter(m)
	if c == null:
		await _free(t, m)
		return
	c.mood = &"storm"
	var director_mood: StringName = m._rules.director.music_mood() if m._rules.director != null else &""
	t.check(m._mood() == (director_mood if director_mood != &"" else &"storm"),
		"the mood is the director's when it names one, else the trait's (%s)" % str(m._mood()))
	await _free(t, m)


## Task 3: the results lines and the believer bonus, banked like a granted wish's believers.
static func _results(t) -> void:
	var other := TraitDef.make("other", "Other", &"crowd", Counter, "", "")
	var m := await _start(t, "prisoner", "none", [_def(), other])
	var a := m._descent.traits[0] as Counter
	var b := m._descent.traits[1] as Counter
	a.gain = 3
	a.cost = 1
	b.gain = 7
	b.cost = 0
	b.c_text = "no cost"
	var d: Descent = m._descent
	var r: Rules = m._rules
	r.main_done = true
	r.ascended = false
	var base := d.earned(r)
	r.ascended = true
	var tier_bonus := d.reward(3) + d.reward(5)
	t.check(d.earned(r) == base + tier_bonus, "ascended: earned grows by the traits' bonuses (3 + 5, capped) at the multiplier (%d -> %d, +%d)" % [base, d.earned(r), tier_bonus])
	var rows: Array = d.report(r)["descend"]["traits"]
	t.check(rows.size() == 2 and rows[0].name == "Counter" and rows[1].name == "Other", "the report lists both in draw order (%s)" % [rows])
	# Ruling R17: the row's bonus is what the night banks, the gain (capped) at the tier's multiplier, as earned() adds it.
	t.check(d.reward(3) != 3 and d.reward(5) != 5, "the tier's multiplier moves a bonus (3 -> %d, 5 -> %d)" % [d.reward(3), d.reward(5)])
	t.check(rows[0].bonus == d.reward(3) and rows[1].bonus == d.reward(5) and rows[0].gain == "gain" and rows[0].cost == "cost",
		"bonuses 3 and 5 (cap) at the multiplier, %d and %d, the texts carried (%s)" % [d.reward(3), d.reward(5), rows])
	t.check(int(rows[0].bonus) + int(rows[1].bonus) == tier_bonus, "the rows' bonuses add up to what earned() banks for them (%d)" % tier_bonus)
	r.ascended = false
	r.over_reason = "dawn"
	t.check(d.earned(r) == base and d.lost_text(r) != "", "not ascended: the bonus is lost like a wish's believers (%d, '%s')" % [d.earned(r), d.lost_text(r)])
	t.check(not is_equal_approx(TierBook.multiplier(3), 1.0), "the tier's multiplier is not 1.0, so a bonus rounds to something else (%s)" % TierBook.multiplier(3))
	var res := {"descend": {"ascended": true, "traits": rows, "earned": 1, "bank": {"believers": 1, "total": 1, "night": 1}}}
	var lines := ResultsScreen.trait_lines(res)
	var want := ["Counter: gain · cost (+%d believers)" % d.reward(3), "Other: gain · no cost (+%d believers)" % d.reward(5)]
	t.check(Array(lines) == want, "the lines show the believers banked (%s)" % [lines])
	t.check(Array(ResultsScreen.trait_lines({"descend": {"ascended": true, "traits": [{"name": "X", "gain": "g", "cost": "c", "bonus": 0}]}})) == ["X: g · c"], "no '(+N believers)' at bonus 0")
	t.check(Array(ResultsScreen.trait_lines({"descend": {"ascended": false, "traits": rows}})) == ["Counter: gain · cost", "Other: gain · no cost"],
		"a night not ascended: name, gain and cost, no '(+N believers)' (that bonus is lost)")
	t.check(ResultsScreen.trait_lines({"descend": {}}).is_empty(), "no traits, no lines")
	t.check(Array(ResultsScreen.summary_lines(res)).slice(0, 3) == ["Believers +1, 1 now"] + want,
		"summary lines carry the trait lines right under the believers line (%s)" % [ResultsScreen.summary_lines(res)])
	await _free(t, m)
