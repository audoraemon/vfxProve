extends RefCounted
## The Broken Harvest rework, Tier 1 board (design Revision 1; rulings H-B1..H-B6): HarvestBoardDirector on HarvestBoard.apply. The board def, the 0:00
## state (a full ledger, staged sacks, carters at the doors), counters C1-C9 each with its exact loss and banner, restaging without a dip,
## the win latch, and that doing nothing loses. The single-star def and its HarvestDirector are checked unchanged. (The text, why-nots and
## hints are Task 2's.)

const DT := 0.05
const OUTSIDE := Vector2(18.5, 0.0)


static func run(t) -> void:
	_def(t)
	_start(t)
	_load_and_secure(t)
	_rot(t)
	_rot_load_taken(t)
	_fall(t)
	_burn(t)
	_burn_watched(t)
	_sacks_lifted(t)
	_sacks_crushed(t)
	_seal(t)
	_out(t)
	_fright(t)
	_sick(t)
	_kill(t)
	_confused(t)
	_no_dip(t)
	_win_latch(t)
	_nothing(t)
	_fed(t)
	_fall_frightened(t)
	_fall_hauling(t)
	_orphan_drop(t)
	_orphan_dead(t)
	_combos(t)
	_relief_loads(t)
	_sick_loaded(t)
	_real_lift(t)
	_pace(t)
	_gate_confused(t)
	_teardown(t)
	_left_banner(t)
	_orphan_banish(t)
	_sick_turned(t)
	_phases_and_tag(t)
	_capital(t)
	_text(t)
	_variety(t)
	_t2_knobs_exact_at_tier_1(t)
	_t2_four_granaries_two_districts(t)
	_t2_quota_scaled(t)
	_t2_crews(t)
	_t2_nothing(t)


## Today's layout (H-B14's first choice of each): the first granary rich, one carter a granary, the sacks before each door. The counters' checks
## run on it.
const PLAIN := [0, 0, 0, 0, 0]


## A board night's world: the board def, its director set up by hand, on the layout `picks` forces (NightVariety.fixed).
static func _world(picks: Array = PLAIN, at_tier := 0) -> Dictionary:
	Person.view = Rect2()  # everyone seen: a suite run before this one (a real Battlefield) leaves its camera's rect, and the off-screen LOD would stall the carters
	var def := TierBook.board("spoiled_harvest", null, at_tier)
	var env := EnvironmentField.new()
	var town := Town.new()
	town.build(env)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = TownLayout.MAP
	var world := Node2D.new()
	var crowd := Crowd.new().setup(field, env, town, grid, world, 5)
	crowd.profile = def.response_profile(ResponseProfile.DEFAULT)
	crowd.spawn()
	var rules := Rules.new().setup(def.default_loadout, null, env, field, crowd, town, def)
	rules.caster = func(_s: GDScript, _g: Vector2, _e: Dictionary) -> FxTimeline: return null
	var banners: Array[String] = []
	rules.banner.connect(func(text: String) -> void: banners.append(text))
	var director := def.make_director()
	(director as HarvestBoardDirector).variety = NightVariety.fixed(picks)
	director.setup(rules, crowd, town, null)
	rules.director = director
	return {"def": def, "env": env, "town": town, "field": field, "world": world, "crowd": crowd, "rules": rules, "d": director, "banners": banners,
		"grid": grid}


static func _done(s: Dictionary) -> void:
	var rules: Rules = s.rules
	rules.teardown()
	rules.free()
	(s.crowd as Crowd).clear()
	(s.field as EnemyField).clear()
	(s.field as EnemyField).free()
	(s.env as EnvironmentField).clear()
	(s.env as EnvironmentField).free()
	(s.town as Town).free()
	(s.crowd as Crowd).free()
	(s.world as Node).free()


## The night's seconds; `walk` lets the people walk too.
static func _run(s: Dictionary, seconds: float, walk := false) -> void:
	for i in roundi(seconds / DT):
		(s.crowd as Crowd).advance(DT)
		if walk:
			(s.crowd as Crowd).step_people(DT)
		(s.rules as Rules).advance(DT)


static func _arrive(p: Person, at: Vector2) -> void:
	p.ground_pos = at
	p._goal = Vector2.INF
	p._path = PackedVector2Array()


static func _kill_people(s: Dictionary, people: Array) -> void:
	for p in people:
		(s.crowd as Crowd)._field.kill(p, &"doom")


static func _banner(s: Dictionary, text: String) -> bool:
	return (s.banners as Array).has(text)


## The ledger's two sources of granary `i`, as a pair.
static func _units(d: HarvestBoardDirector, i: int) -> Array:
	return [d.ledger.units(d.store_key(i)), d.ledger.units(d.sacks_key(i))]


## The carter of granary `g` has taken his load and walks (the clock is run out in one go).
static func _load_now(s: Dictionary, g: Structure) -> void:
	var d: HarvestBoardDirector = s.d
	d._loading[g] = HarvestBoardDirector.LOAD_TIME - DT
	_run(s, DT * 3.0)


static func _def(t) -> void:
	var m := TierBook.board("spoiled_harvest")
	t.check(m.director == HarvestBoardDirector and is_equal_approx(m.stretch, 1.0), "the board def runs on HarvestBoardDirector, stretch 1")
	var os := m.make_objectives.call() as Array
	t.check(os.size() == 2 and os[0] is QuotaObjective and os[1] is ClockObjective and (os[0] as QuotaObjective).count_text == "Reserve",
		"its objectives: the Reserve quota row, then the dawn clock")
	var bonus := m.make_bonuses.call() as Array
	t.check(bonus.size() == 1 and bonus[0] is UnseenObjective, "the shared Unseen mark is the board's one bonus")
	t.check(m.goal.contains("Spoil") and m.goal.contains("60") and m.brief.size() == 2, "a goal and a two-line brief")
	var old := MissionBook.spoiled_harvest()
	var old_os := old.make_objectives.call() as Array
	t.check(old.director == HarvestDirector and old_os[0] is RazeObjective, "the single-star def is unchanged: HarvestDirector, RazeObjective")
	t.check(HarvestDirector.GRAIN_AT == [60.0, 120.0, 180.0] and HarvestDirector.LOADS == 5, "and so are the base's grain times and loads")
	t.check(HarvestBoardDirector.STOCK == [40, 30, 30] and HarvestBoardDirector.LOAD == [20, 15, 15] and HarvestBoardDirector.QUOTA == 60,
		"the board's stock, loads and quota")


static func _start(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var l := d.ledger
	t.check(d.targets.size() == 3 and d.timeline == null, "three granaries, no grain timeline")
	t.check(l.quota == 60 and l.attainable() == 100 and l.secured == 0 and l.carried() == 0 and l.sources().size() == 6,
		"the ledger: quota 60, 100 attainable, six sources (store and sacks for each granary)")
	t.check(_units(d, 0) == [20, 20] and _units(d, 1) == [15, 15] and _units(d, 2) == [15, 15], "the stores and the staged sacks at 0:00")
	t.check(l.at(d.sacks_key(0)) == Vector2.INF and l.at(d.store_key(0)).is_finite(), "sacks have no ledger point, the store has")
	var ok := true
	for i in 3:
		var g := d.targets[i]
		var c := d.carter_of(g)
		ok = ok and d.has_grain(g) and d._spoilable(g) and d.sacks_stand(g) and c != null and c.ground_pos.distance_to(d.doors[g]) < 1.0
		ok = ok and d.guards(g).size() == 2 and d.doors[g] != Vector2.INF
	t.check(ok, "each granary is full and spoilable, its sacks stand at the door, its carter and two watchmen are there")
	t.check(d.lost_reason() == "" and d.emptied == null and d.hint_phase() == "stores" and d.hint_phases().size() == 4, "no emptied loss; the phase is stores")
	t.check((d.report() as Dictionary).get("secured") == 0 and (d.report() as Dictionary).get("attainable") == 100, "the report: spoiled, secured, attainable")
	var rings := 0
	var pips := 0
	for tag in d.tags():
		if tag.ring >= 0.0:
			rings += 1
			t.check(is_equal_approx(tag.ring, 1.0), "a full granary's ring is full")
		if tag.label.begins_with("SACKS"):
			pips += 1
	t.check(rings == 3 and pips == 3, "three granary rings and three sack tags")
	var qo := ((s.def as MissionDef).make_objectives.call() as Array)[0] as QuotaObjective
	t.check(qo.hud_text(s.rules) == "Reserve 0/60 (100 left)", "the HUD row at 0:00 (%s)" % qo.hud_text(s.rules))
	# Fire on a full granary counts from 0:00: the watchmen gone, it burns toward its spoiling at once.
	_kill_people(s, d.watchmen(d.targets[0]))
	(s.crowd as Crowd).fires.ignite(d.targets[0], 0.5)
	_run(s, 2.0)
	t.check(d.burned(d.targets[0]) > 1.0, "fire counts from 0:00 (%.1f s)" % d.burned(d.targets[0]))
	_done(s)


## The carter loads LOAD_TIME at the door, hauls to the gate, secures; the next load is staged the moment he took the first.
static func _load_and_secure(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	_run(s, HarvestBoardDirector.LOAD_TIME - 1.0)
	t.check(_units(d, 0) == [20, 20] and not d.hauling_for(g), "9 s in: still loading, nothing taken")
	_run(s, 1.5)
	t.check(d.hauling_for(g) and d.ledger.carried_by(d.cart_key(0)) == 20 and d.ledger.attainable() == 100, "10 s: he has the 20, attainable unchanged")
	t.check(_units(d, 0) == [0, 20] and d.sacks_stand(g), "the next load is staged at once: the store moved to the sacks, a new stack stands")
	var c := d.carter_of(g)
	_arrive(c, d.citadel_door)
	_run(s, 1.0)
	t.check(d.ledger.secured == 20 and d.ledger.carried_by(d.cart_key(0)) == 0 and d.ledger.attainable() == 100 and not d.hauling_for(g), "at the gate his load is secured")
	var qo := ((s.def as MissionDef).make_objectives.call() as Array)[0] as QuotaObjective
	t.check(qo.hud_text(s.rules).begins_with("Reserve 20/60"), "the row follows (%s)" % qo.hud_text(s.rules))
	_done(s)


## C1: Blight rots a granary, guarded or not; ROT seconds later its store and sacks are gone; the watch cannot stop it.
static func _rot(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	var aim: Vector2 = g.center()
	t.check(d.guarding(g) and d.blight_takes(aim) and d.blight_target(aim) == g.center(), "a guarded granary is a mark and Blight takes (T1-R7)")
	t.check(d.blighted(aim) and d.blight_words(aim) == "BLIGHT - THE GRAIN ROTS", "Blight lands, the words say so")
	t.check(not d.blight_takes(aim) and not d.blighted(aim), "a second Blight on the rotting granary does not take")
	_run(s, 4.0)
	var half := 1.0
	for tag in d.tags():
		if tag.label.begins_with("GRANARY - ROTS") and tag.at == g.center():
			half = tag.ring
	t.check(not d.razed(g) and half < 0.6 and half > 0.3 and d.ledger.units(d.store_key(0)) == 20, "halfway, the bar has drained to about half and nothing is lost yet (%.2f)" % half)
	_run(s, 4.5)
	t.check(d.razed(g) and d.spoiled_by.get(g) == "blight" and _units(d, 0) == [0, 0] and d.ledger.attainable() == 60, "after 8 s: store and sacks lost, 40 gone")
	t.check(_banner(s, "THE GRAIN ROTS") and not d.sacks_stand(g), "the banner; the stack leaves the town")
	t.check(_units(d, 1) == [15, 15] and not d.razed(d.targets[1]), "the others stand")
	_done(s)


## H-B3: a load the carter takes while the grain rots is his.
static func _rot_load_taken(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	d._loading[g] = HarvestBoardDirector.LOAD_TIME - 1.0
	d.blighted(g.center())
	_run(s, 1.5)
	t.check(d.hauling_for(g) and _units(d, 0) == [0, 20], "he takes the load and the next is staged, while it rots")
	_run(s, 7.0)
	t.check(d.razed(g) and _units(d, 0) == [0, 0] and d.ledger.carried_by(d.cart_key(0)) == 20 and d.ledger.attainable() == 80,
		"the rot takes the store and the staged sacks; his 20 on the road are his")
	var c := d.carter_of(g)
	_arrive(c, d.citadel_door)
	_run(s, 1.0)
	t.check(d.ledger.secured == 20 and d.carters[g].is_empty(), "he delivers it and goes home")
	_done(s)


## C2: the granary falls; the store is lost, the staged sacks stay, and the carter may still take them.
static func _fall(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	g.destroy(g.center(), &"smite")
	_run(s, DT * 3.0)
	t.check(d.razed(g) and d.spoiled_by.get(g) == "fall" and _units(d, 0) == [0, 20] and d.ledger.attainable() == 80 and _banner(s, "THE GRANARY FALLS"),
		"it falls: the store's 20 are lost, the sacks' 20 stand, the banner")
	t.check(d.sacks_stand(g) and d.carter_of(g) != null, "the staged stack stands and his carter is not sent home")
	_run(s, 25.0, true)  # (the fall frightens him; he calms and walks back to his errand)
	_load_now(s, g)
	t.check(d.hauling_for(g) and _units(d, 0) == [0, 0] and d.ledger.carried_by(d.cart_key(0)) == 20, "he still takes the last load, and no new one is staged")
	_arrive(d.carter_of(g), d.citadel_door)
	_run(s, 1.0)
	t.check(d.ledger.secured == 20 and d.carters[g].is_empty(), "and delivers it, then goes home")
	_done(s)


## C3: burned 10 s in all with no watchman by: store and sacks are lost.
static func _burn(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	_kill_people(s, d.watchmen(g))
	(s.crowd as Crowd).fires.ignite(g, 0.5)
	_run(s, 9.0)
	t.check(not d.razed(g) and d.hint_phase() == "alight" and d.step_seconds() > 0.0, "burning, not yet spoiled (phase alight)")
	_run(s, 2.0)
	t.check(d.razed(g) and d.spoiled_by.get(g) == "fire" and _units(d, 0) == [0, 0] and d.ledger.attainable() == 60 and _banner(s, "THE GRANARY BURNS"),
		"10 s alight: store and sacks lost, the banner")
	_done(s)


## The watchmen beat out a fire, as ever: nothing is lost.
static func _burn_watched(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	(s.crowd as Crowd).fires.ignite(g, 0.5)
	_run(s, 2.0)
	t.check(d.hint_phase() == "watched", "a fire under a watchman's eye is phase watched")
	_run(s, 3.0)
	t.check(not d.razed(g) and not (s.crowd as Crowd).fires.is_burning(g) and d.ledger.attainable() == 100 and d.burned(g) == 0.0,
		"the watchmen beat it out after SMOTHER_AFTER: nothing lost, the burn forgotten")
	_done(s)


## C4: a piece of the staged stack lifted away (Skylift's take): that load only is lost; the next is staged at once.
static func _sacks_lifted(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	var piece: Decor = d._staged[g][0]
	(s.env as EnvironmentField).remove_decor(piece)
	_run(s, DT * 3.0)
	t.check(_banner(s, "THE SACKS ARE GONE") and d.ledger.attainable() == 80 and _units(d, 0) == [0, 20] and d.sacks_stand(g) and not d.razed(g),
		"one piece lifted: that load's 20 are lost, the banner, the next 20 staged from the store, the granary goes on")
	var again: Decor = d._staged[g][1]
	(s.env as EnvironmentField).remove_decor(again)
	_run(s, DT * 3.0)
	t.check(d.ledger.attainable() == 60 and _units(d, 0) == [0, 0] and not d.sacks_stand(g) and not d.razed(g),
		"the second load lifted too: nothing left to stage, the granary still stands")
	_done(s)


## C4: a stack crushed (a Windfall lands on it: its pieces go down).
static func _sacks_crushed(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[1]
	(s.env as EnvironmentField).damage_radius(d.sacks_at(g), 1.5, 40.0, &"stone")
	_run(s, DT * 3.0)
	t.check(_banner(s, "THE SACKS ARE GONE") and d.ledger.attainable() == 85 and _units(d, 1) == [0, 15] and not d.razed(g),
		"a stone on the stack: its 15 are lost, the next 15 staged")
	_done(s)


static func _law(s: Dictionary, at: Vector2) -> LawZone:
	var z := LawZone.circle(at, 3.0, [LawZone.NO_LEAVING], 30.0)
	(s.crowd as Crowd).add_law(z)
	return z


## C5: a carter held 6 s in a NO LEAVING law, loading or hauling: the granary's grain is lost.
static func _seal(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	var c := d.carter_of(g)
	_law(s, c.ground_pos)
	_run(s, 5.5)
	t.check(not d.razed(g), "held 5.5 s: not yet")
	_run(s, 1.0)
	t.check(d.razed(g) and d.spoiled_by.get(g) == "held" and _units(d, 0) == [0, 0] and d.ledger.attainable() == 60 and _banner(s, "THE LAW SEALS THE GRANARY"),
		"held 6 s at the door: store and sacks lost, the banner")
	_done(s)
	# With a load on the road: it is lost with the rest.
	s = _world()
	d = s.d
	g = d.targets[0]
	_load_now(s, g)
	t.check(d.hauling_for(g), "(he has the load)")
	_law(s, d.carter_of(g).ground_pos)
	_run(s, 6.5)
	t.check(d.razed(g) and d.ledger.carried_by(d.cart_key(0)) == 0 and d.ledger.attainable() == 60 and d.ledger.units(d.store_key(0)) == 0,
		"held on the road: the load goes with the granary's grain (60 left)")
	_done(s)


## C6: a carter out of the walls: the granary's grain is lost.
static func _out(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[1]
	_arrive(d.carter_of(g), OUTSIDE)
	_run(s, 1.5)
	t.check(d.razed(g) and d.spoiled_by.get(g) == "out" and _units(d, 1) == [0, 0] and d.ledger.attainable() == 70 and _banner(s, "THE CARTER LEAVES TOWN - THE GRAIN ROTS"),
		"out of the walls: store and sacks lost (30), today's banner")
	_done(s)


## C7: frightened with a load: the granary's grain, load included, is lost.
static func _fright(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	_load_now(s, g)
	var c := d.carter_of(g)
	t.check(d.hauling_for(g), "(he has the load)")
	c.mind = Person.Mind.PANIC
	_run(s, DT * 2.0)
	t.check(d.razed(g) and d.spoiled_by.get(g) == "dropped" and d.ledger.carried_by(d.cart_key(0)) == 0 and d.ledger.attainable() == 60 and _banner(s, HarvestDirector.DROP_BANNER),
		"frightened with a load: it is dropped, the whole granary's 40 lost, today's banner")
	_done(s)
	# Frightened with no load only loses time.
	s = _world()
	d = s.d
	g = d.targets[0]
	d.carter_of(g).mind = Person.Mind.PANIC
	_run(s, DT * 4.0)
	t.check(not d.razed(g) and d.ledger.attainable() == 100, "frightened with no load: nothing is lost")
	_done(s)


## C8: a sick carter, or one sent home sick (Blight's ill), with no watchman on guard.
static func _sick(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	_kill_people(s, d.watchmen(g))
	_run(s, 1.0)
	d.carter_of(g).infect(PlagueManager.PLAGUE_LIFE)
	_run(s, 1.5)
	t.check(d.razed(g) and d.spoiled_by.get(g) == "plague" and d.ledger.attainable() == 60, "sick with no watchman on guard: the granary's grain is lost")
	_done(s)
	s = _world()
	d = s.d
	g = d.targets[0]
	_kill_people(s, d.watchmen(g))
	_run(s, 1.0)
	d.carter_of(g).home_sick = true
	_run(s, 1.5)
	t.check(d.razed(g) and d.spoiled_by.get(g) == "plague" and d.ledger.attainable() == 60, "sent home sick (Blight's ill), unwatched: the same")
	_done(s)
	s = _world()
	d = s.d
	g = d.targets[0]
	d.carter_of(g).infect(PlagueManager.PLAGUE_LIFE)
	_run(s, 1.5)
	t.check(not d.razed(g) and _banner(s, "THE WATCH TURNS THE SICK CART AWAY"), "with a watchman on guard, the watch turns the sick cart away")
	_done(s)


## C9: the carter dies with a load: his load only; a new carter sets out RELIEF_AFTER later.
static func _kill(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	_load_now(s, g)
	var dead := d.carter_of(g)
	_kill_people(s, [dead])
	_run(s, DT * 3.0)
	t.check(not d.razed(g) and d.ledger.carried_by(d.cart_key(0)) == 0 and d.ledger.attainable() == 80 and _units(d, 0) == [0, 20] and _banner(s, "THE LOAD IS LOST"),
		"a kill on the road: his 20 are lost, the granary's store and staged load are kept, the banner")
	_run(s, HarvestBoardDirector.RELIEF_AFTER - 1.0)
	t.check(d.carter_of(g) == null, "no new carter before RELIEF_AFTER")
	_run(s, 2.5)
	var next := d.carter_of(g)
	t.check(next != null and next != dead and _banner(s, "A NEW CARTER SETS OUT"), "30 s after, a new carter sets out")
	_done(s)
	# A kill while he loads loses no grain at all.
	s = _world()
	d = s.d
	g = d.targets[0]
	_kill_people(s, [d.carter_of(g)])
	_run(s, DT * 3.0)
	t.check(d.ledger.attainable() == 100 and _units(d, 0) == [20, 20], "killed at the door, loading: nothing is lost, only time")
	_done(s)


## A carter confused or whispered at the door only loses time: the clock waits, and runs on when he is calm again.
static func _confused(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	var c := d.carter_of(g)
	for i in roundi(6.0 / DT):
		c.mind = Person.Mind.CONFUSED
		(s.crowd as Crowd).advance(DT)
		(s.rules as Rules).advance(DT)
	_run(s, 3.0)
	t.check(not d.hauling_for(g) and d.ledger.attainable() == 100 and not d.razed(g), "confused for 6 s: no load, nothing lost")
	c.mind = Person.Mind.CALM
	_run(s, 11.0)
	t.check(d.hauling_for(g), "calm again, he finishes the loading (the clock kept its progress)")
	_done(s)


## Restaging never lets attainable dip: 100 the whole way through a quiet minute.
static func _no_dip(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var low := 1000
	for i in roundi(60.0 / DT):
		(s.crowd as Crowd).advance(DT)
		(s.crowd as Crowd).step_people(DT)
		(s.rules as Rules).advance(DT)
		low = mini(low, d.ledger.attainable())
	t.check(low == 100 and d.ledger.carried() + d.ledger.left() + d.ledger.secured == 100, "a quiet minute: attainable never dips below 100 (low %d)" % low)
	_done(s)


## The win latches the moment attainable < 60 and a later fill cannot undo it.
static func _win_latch(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var rules: Rules = s.rules
	d._spoil(d.targets[0], "blight")
	t.check(d.ledger.attainable() == 60 and not d.ledger.won(), "40 gone: 60 are still attainable, not yet won")
	d._spoil(d.targets[1], "blight")
	t.check(d.ledger.attainable() == 30 and d.ledger.won(), "70 gone: won")
	_run(s, DT * 2.0)
	t.check(rules.finished and rules.won and rules.over_reason == "spoiled", "the night is won (reason spoiled)")
	d.ledger.fill(d.sacks_key(2), 5)
	t.check(d.ledger.won(), "the win stays latched")
	_done(s)


## Doing nothing loses 3/3: 60 secured. A hauling carter keeps HAUL_PACE of his pace (H-B8), so it is at about 2:00-2:20.
static func _nothing(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var rules: Rules = s.rules
	var at := -1.0
	for i in roundi(220.0 / DT):
		(s.crowd as Crowd).advance(DT)
		(s.crowd as Crowd).step_people(DT)
		rules.advance(DT)
		if rules.finished:
			at = float(i) * DT
			break
	t.check(rules.finished and not rules.won and d.ledger.secured >= 60 and at > 115.0 and at < 150.0,
		"doing nothing: the reserve is secured at %.0f s (secured %d), the night is lost" % [at, d.ledger.secured])
	_done(s)


## H1 / H-B9: a lost reserve ends "fed" (THE CROWN IS FED), a win "spoiled".
static func _fed(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var rules: Rules = s.rules
	d.ledger.carry(d.store_key(0), "x", 20)
	d.ledger.carry(d.sacks_key(0), "x", 20)
	d.ledger.carry(d.store_key(1), "x", 15)
	d.ledger.carry(d.sacks_key(1), "x", 15)
	d.ledger.secure("x")
	_run(s, DT * 2.0)
	t.check(rules.finished and not rules.won and rules.over_reason == "fed" and ResultsScreen.title_for(false, rules.over_reason) == "THE CROWN IS FED",
		"a lost reserve ends fed (%s)" % rules.over_reason)
	_done(s)
	s = _world()
	d = s.d
	d._spoil(d.targets[0], "blight")
	d._spoil(d.targets[1], "blight")
	_run(s, DT * 2.0)
	t.check(s.rules.won and s.rules.over_reason == "spoiled", "a win keeps spoiled")
	_done(s)


## M1: the fall frightens the carter (left PANIC, not forced to duty): once calm he takes the staged sacks, delivers, goes home.
static func _fall_frightened(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	var c := d.carter_of(g)
	g.destroy(g.center(), &"smite")
	c.mind = Person.Mind.PANIC
	_run(s, 40.0, true)
	t.check(d.razed(g) and d.carter_of(g) != null and (d.hauling_for(g) or d.ledger.secured >= 20),
		"a fallen granary's frightened carter goes back for the staged sacks (hauling %s, secured %d)" % [d.hauling_for(g), d.ledger.secured])
	_run(s, 70.0, true)
	t.check(d.ledger.secured >= 20 and _units(d, 0) == [0, 0] and d.carters[g].is_empty(), "he delivers them and goes home")
	_done(s)


## M1: the granary falls while the carter hauls: he goes on, secures, and (the staged sacks standing) comes back for them.
static func _fall_hauling(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	_load_now(s, g)
	g.destroy(g.center(), &"smite")
	d.carter_of(g).mind = Person.Mind.DUTY
	_run(s, DT * 3.0)
	t.check(d.razed(g) and d.hauling_for(g) and d.ledger.carried_by(d.cart_key(0)) == 20, "he still carries the 20 he had taken")
	_arrive(d.carter_of(g), d.citadel_door)
	_run(s, 1.0)
	t.check(d.ledger.secured == 20 and d.carter_of(g) != null, "he secures it and is not sent home: the staged sacks stand")
	_run(s, 120.0, true)
	t.check(_units(d, 0) == [0, 0] and not d.hauling_for(g) and d.carters[g].is_empty(), "he walks back, takes the last 20, delivers them and goes home")
	_done(s)


## L2: a spoiled granary's carter on the road loses the load he still holds to a fright, or to 6 s in a NO LEAVING law.
static func _orphan_drop(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	_load_now(s, g)
	d._spoil(g, "blight")
	_run(s, DT)
	t.check(d.hauling_for(g) and d.ledger.attainable() == 80, "(rotted after he took the load: 20 on the road are his)")
	var c := d.carter_of(g)
	c.mind = Person.Mind.PANIC
	_run(s, DT * 2.0)
	t.check(not d.hauling_for(g) and d.ledger.attainable() == 60 and _banner(s, HarvestDirector.DROP_BANNER), "frightened with it, he drops it: lost")
	_done(s)
	s = _world()
	d = s.d
	g = d.targets[0]
	_load_now(s, g)
	d._spoil(g, "fire")
	_law(s, d.carter_of(g).ground_pos)
	_run(s, 5.5)
	t.check(d.hauling_for(g), "held 5.5 s: still his")
	_run(s, 1.0)
	t.check(not d.hauling_for(g) and d.ledger.attainable() == 60 and _banner(s, "THE LAW SEALS THE GRANARY"), "held 6 s: the load is lost")
	_done(s)


## M1: an orphan carter who dies: a relief comes for staged sacks still standing; with a load only, it is lost and the granary closes.
static func _orphan_dead(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	g.destroy(g.center(), &"smite")
	_run(s, DT * 3.0)
	var dead := d.carter_of(g)
	_kill_people(s, [dead])
	_run(s, DT * 3.0)
	t.check(d.carter_of(g) == null and d.sacks_stand(g), "the fallen granary's carter is killed; the sacks stand")
	_run(s, HarvestBoardDirector.RELIEF_AFTER + 2.0)
	var next := d.carter_of(g)
	t.check(next != null and next != dead, "a relief carter is sent for them")
	_done(s)
	s = _world()
	d = s.d
	g = d.targets[0]
	_load_now(s, g)
	d._spoil(g, "blight")
	_kill_people(s, [d.carter_of(g)])
	_run(s, DT * 3.0)
	t.check(d.ledger.attainable() == 60 and not d._orphan.has(g) and d.carters[g].is_empty() and _banner(s, "THE LOAD IS LOST"),
		"rot, then the carter killed with his load: that 20 lost, nothing staged, the granary is closed")
	_done(s)


## The combinations: a kill and a fright in one frame, a rot and a fire on one granary, a spill on a fallen granary's sacks.
static func _combos(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	_load_now(s, g)
	var c := d.carter_of(g)
	c.mind = Person.Mind.PANIC
	_kill_people(s, [c])
	_run(s, DT * 3.0)
	var n := 0
	for b: String in s.banners:
		if b == "THE LOAD IS LOST" or b == HarvestDirector.DROP_BANNER:
			n += 1
	t.check(n == 1 and d.ledger.carried_by(d.cart_key(0)) == 0, "kill and fright in one frame: one loss, one banner (%d, attainable %d)" % [n, d.ledger.attainable()])
	_done(s)
	s = _world()
	d = s.d
	g = d.targets[0]
	_kill_people(s, d.watchmen(g))
	(s.crowd as Crowd).fires.ignite(g, 0.5)
	d.blighted(g.center())
	_run(s, 11.0)
	var gone := 0
	for b: String in s.banners:
		if b == "THE GRAIN ROTS" or b == "THE GRANARY BURNS":
			gone += 1
	t.check(d.razed(g) and gone == 1 and d.ledger.attainable() == 60 and _units(d, 0) == [0, 0], "rot and fire on one granary: the first wins, one banner, 40 lost once (%d)" % gone)
	_done(s)
	s = _world()
	d = s.d
	g = d.targets[0]
	g.destroy(g.center(), &"smite")
	_run(s, DT * 3.0)
	(s.env as EnvironmentField).remove_decor(d._staged[g][0])
	_run(s, DT * 3.0)
	t.check(d.ledger.attainable() == 60 and _units(d, 0) == [0, 0] and not d.sacks_stand(g) and d.carters[g].is_empty(),
		"the fallen granary's sacks lifted: spilled, nothing restaged, the carter goes home")
	_done(s)
	s = _world()
	d = s.d
	g = d.targets[0]
	d._loading[g] = HarvestBoardDirector.LOAD_TIME - DT * 0.5
	var low := 1000
	for i in 6:
		(s.crowd as Crowd).advance(DT)
		(s.rules as Rules).advance(DT)
		low = mini(low, d.ledger.attainable())
	t.check(d.hauling_for(g) and low == 100, "the step the sacks are taken and the next staged: attainable stays 100")
	_done(s)


## A relief carter loads and secures like the first.
static func _relief_loads(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	_kill_people(s, [d.carter_of(g)])
	_run(s, HarvestBoardDirector.RELIEF_AFTER + 1.0)
	var c := d.carter_of(g)
	t.check(c != null, "(a relief is out)")
	_arrive(c, d.doors[g])
	_run(s, 11.0)
	t.check(d.hauling_for(g), "the relief carter takes the load at the door")
	_arrive(c, d.citadel_door)
	_run(s, 1.0)
	t.check(d.ledger.secured == 20, "and secures it")
	_done(s)


## C8 with a load on the road: Blight's ill, the granary's grain and the load are lost.
static func _sick_loaded(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	_load_now(s, g)
	d.carter_of(g).home_sick = true
	_run(s, DT * 3.0)
	t.check(d.razed(g) and d.ledger.carried_by(d.cart_key(0)) == 0 and d.ledger.attainable() == 60, "sent home sick with a load: the granary's grain and the load are lost")
	_done(s)


## A real lift: what Skylift's take would carry at the door includes the staged stack, and taking it is the C4 loss.
static func _real_lift(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[2]
	var env: EnvironmentField = s.env
	var things := SkyliftFx.goods_at(env, d.sacks_at(g), SkyliftFx.RADIUS)
	var all := true
	for p in d._staged[g]:
		all = all and things.has(p)
	t.check(all, "Skylift's goods at the door include every piece of the stack")
	for thing in things:
		if thing is Decor:
			env.remove_decor(thing)
	_run(s, DT * 3.0)
	t.check(_banner(s, "THE SACKS ARE GONE") and d.ledger.attainable() == 85 and not d.razed(g), "the lift takes the staged 15: lost, the next staged")
	_done(s)


## H-B8: a hauling carter keeps HAUL_PACE of his pace, and has it back unloaded.
static func _pace(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	var c := d.carter_of(g)
	t.check(is_equal_approx(HarvestBoardDirector.HAUL_PACE, 0.4), "HAUL_PACE is 0.4")
	t.check(c.pace_hold() == 1.0, "empty-handed: his own pace")
	_load_now(s, g)
	c = d.carter_of(g)
	t.check(is_equal_approx(c.pace_hold(), HarvestBoardDirector.HAUL_PACE) and is_equal_approx(c.walk_speed, c._mind_speed()), "hauling: HAUL_PACE of his pace is held (%.2f)" % c.walk_speed)
	_arrive(c, d.citadel_door)
	_run(s, 1.0)
	t.check(c.pace_holds.is_empty() and is_equal_approx(c.walk_speed, c._mind_speed()), "unloaded at the gate: his own pace again")
	_done(s)


## Ruling: a confused carter at the gate does not hand the load in until he is himself again.
static func _gate_confused(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	_load_now(s, g)
	var c := d.carter_of(g)
	_arrive(c, d.citadel_door)
	for i in roundi(2.0 / DT):
		c.mind = Person.Mind.CONFUSED
		(s.crowd as Crowd).advance(DT)
		(s.rules as Rules).advance(DT)
	t.check(d.hauling_for(g) and d.ledger.secured == 0, "confused at the gate: the load is not handed in")
	c.mind = Person.Mind.DUTY
	_run(s, 1.0)
	t.check(d.ledger.secured == 20, "himself again, he hands it in")
	_done(s)


## The board's text (Task 2): steps and lines under the "spoiled_harvest.<phase>" keys, three playstyles each, read on the board only; the single-star
## night keeps its own.
static func _text(t) -> void:
	var board := TierBook.board("spoiled_harvest")
	var single := MissionBook.spoiled_harvest()
	var list := MissionSteps.night_steps(board)
	t.check(list == MissionSteps.board_steps("spoiled_harvest") and list.size() == 4 and MissionSteps.night_steps(single) == MissionSteps.STEPS["spoiled_harvest"],
		"the board reads its four steps, the single-star night its own")
	var d := board.make_director()
	var ok := true
	var long := PackedStringArray()
	for ph in d.hint_phases():
		var line := MissionHints.line("spoiled_harvest", ph, true)
		ok = ok and MissionHints.has_line("spoiled_harvest", ph) and MissionPlaystyles.in_text(line).size() >= MissionPlaystyles.MIN_STYLES and MissionHints.line("spoiled_harvest", ph) == line
		var i := MissionSteps.index_for(list, ph)
		ok = ok and i >= 0
		if i >= 0 and String(list[i]["t"]).length() > MissionSteps.MAX_LABEL:
			long.append(String(list[i]["t"]))
	t.check(ok and long.is_empty(), "each board phase has its own line (three playstyles) and a step of at most %d characters (%s)" % [MissionSteps.MAX_LABEL, ", ".join(long)])
	t.check(MissionHints.line("spoiled_harvest", "burning") == MissionHints.LINES["spoiled_harvest.burning"] and MissionHints.line("spoiled_harvest") == MissionHints.LINES["spoiled_harvest"],
		"the single-star lines are as they were")
	var s := _world()
	var dd: HarvestBoardDirector = s.d
	var g := dd.targets[0]
	t.check(dd.why_not("ember", g.center()) == "THEIR WATCH BEATS IT OUT" and dd.hint_seconds() == 0.0, "a burn on a guarded granary: their watch beats it out")
	var a := dd.ledger.attainable()
	dd.why_not("doom", dd.carter_of(g).ground_pos)
	dd.why_not("skylift", dd.sacks_at(g))
	t.check(dd.ledger.attainable() == a and dd.ledger.secured == 0, "why_not only reads")
	_run(s, 1.0)
	t.check(MissionSteps.line(s.rules) != "" and MissionSteps.line(s.rules).begins_with("Spoil the crown's grain (gold)"), "the task line reads the board's step (%s)" % MissionSteps.line(s.rules))
	_done(s)


## M6: a night's end gives a hauling carter his own pace and the town its sacks back.
static func _teardown(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var env: EnvironmentField = s.env
	var before := env.decor().size()
	var g := d.targets[0]
	_load_now(s, g)
	var c := d.carter_of(g)
	t.check(c.pace_holds.size() == 1 and env.decor().size() == before, "(a carter hauls; the stacks stand)")
	d.teardown()
	t.check(c.pace_holds.is_empty(), "teardown: his pace is his own again")
	t.check(env.decor().size() <= before - 6, "teardown: the staged sacks are out of the town (%d of %d left)" % [env.decor().size(), before])
	_done(s)


## M2: a carter taken off the map by any way is bannered, and spoils his granary.
static func _left_banner(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[1]
	d.left_the_map.emit(d.carter_of(g))
	t.check(d.razed(g) and d.spoiled_by.get(g) == "out" and _banner(s, "THE CARTER LEAVES TOWN - THE GRAIN ROTS") and d.ledger.attainable() == 70,
		"taken off the map by another way: bannered, his granary's 30 lost")
	_done(s)


## M1: an orphan carter banished out of the walls loses his load, bannered, and is sent off.
static func _orphan_banish(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	_load_now(s, g)
	d._spoil(g, "blight")
	var c := d.carter_of(g)
	_arrive(c, OUTSIDE)
	_run(s, DT * 3.0)
	t.check(not d.hauling_for(g) and d.ledger.attainable() == 60 and _banner(s, "THE CARTER LEAVES TOWN - THE GRAIN ROTS") and d.is_leaving(c),
		"an orphan banished out of the walls: his load is lost, bannered, he is sent off")
	_done(s)
	s = _world()
	d = s.d
	g = d.targets[0]
	_load_now(s, g)
	d._spoil(g, "fire")
	d.carter_of(g).infect(PlagueManager.PLAGUE_LIFE)
	_run(s, DT * 3.0)
	t.check(not d.hauling_for(g) and d.ledger.attainable() == 60, "an orphan sick on the road loses his load")
	_done(s)


## M3 (H-B11): a sick carter turned away by the watch goes home, his load lost like a kill, a relief later.
static func _sick_turned(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	_load_now(s, g)
	var c := d.carter_of(g)
	c.infect(PlagueManager.PLAGUE_LIFE)
	_run(s, 1.5)
	t.check(not d.razed(g) and _banner(s, "THE WATCH TURNS THE SICK CART AWAY") and _banner(s, "THE LOAD IS LOST") and not d.hauling_for(g)
		and d.ledger.attainable() == 80 and d.carter_of(g) == null and c.pace_holds.is_empty(), "turned away on the road: the 20 are lost, he is gone, his pace is free")
	_run(s, HarvestBoardDirector.RELIEF_AFTER + 2.0)
	t.check(d.carter_of(g) != null and d.carter_of(g) != c, "a relief carter comes")
	_done(s)


## M4 / M5 (H-B10, H-B12): the hint says stores on a quiet road and carrying only when it decides the night; the loading carter's tag counts down.
static func _phases_and_tag(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	_run(s, 5.0)
	var label := ""
	for tag in d.tags():
		if tag.label.begins_with("LOADING"):
			label = tag.label
	t.check(label == "LOADING 5" or label == "LOADING 6", "5 s in, the carters' tags count down (%s)" % label)
	_run(s, 6.0)
	t.check(d.ledger.carried() > 0 and d.hint_phase() == "stores", "loads on the road that cannot reach the quota: still stores")
	d.ledger.secured = 45
	t.check(d.hint_phase() == "carrying", "secured + carried at the quota: carrying")
	d.ledger.secured = 0
	_done(s)


## M7: the Capital's board night sets up (three granaries, sacks, carters), steps, and a quiet night is lost "fed"; Aldermere is active again after.
static func _capital(t) -> void:
	City.use(&"capital")
	var def := MissionBook.in_city(TierBook.board("spoiled_harvest"), &"capital")
	var s := _capital_world(def)
	var d: HarvestBoardDirector = s.d
	var ok := d.targets.size() == 3
	for i in d.targets.size():
		ok = ok and d.sacks_stand(d.targets[i]) and d.carter_of(d.targets[i]) != null
	t.check(ok and d.ledger.attainable() == 100, "the Capital's board night: three granaries, their sacks and carters")
	_run(s, 2.0)
	t.check(d.ledger.attainable() == 100, "and it steps")
	var rules: Rules = s.rules
	for i in roundi(200.0 / DT):
		(s.crowd as Crowd).advance(DT)
		(s.crowd as Crowd).step_people(DT)
		rules.advance(DT)
		if rules.finished:
			break
	t.check(rules.finished and not rules.won and rules.over_reason == "fed", "a quiet Capital night is lost fed (%s)" % rules.over_reason)
	_done(s)
	City.use(&"aldermere")
	t.check(City.current().id() == &"aldermere", "Aldermere is active again")


static func _capital_world(def: MissionDef) -> Dictionary:
	var env := EnvironmentField.new()
	var town := Town.new()
	town.build(env)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = City.current().map()
	var world := Node2D.new()
	var crowd := Crowd.new().setup(field, env, town, grid, world, 5)
	crowd.profile = def.response_profile(ResponseProfile.DEFAULT)
	crowd.spawn()
	var rules := Rules.new().setup(def.default_loadout, null, env, field, crowd, town, def)
	rules.caster = func(_s: GDScript, _g: Vector2, _e: Dictionary) -> FxTimeline: return null
	var banners: Array[String] = []
	rules.banner.connect(func(text: String) -> void: banners.append(text))
	var director := def.make_director()
	(director as HarvestBoardDirector).variety = NightVariety.fixed(PLAIN)
	director.setup(rules, crowd, town, null)
	rules.director = director
	return {"def": def, "env": env, "town": town, "field": field, "world": world, "crowd": crowd, "rules": rules, "d": director, "banners": banners}


## T1-R14 / H-B14, night-to-night variety: every drawn choice is fair. Each rich granary, each crew and each sack spot is walked with
## NightVariety.fixed(): the grain adds up to 100 and the rich store holds 40; every carter stands at his door and every staged piece by it, off
## its step; the three routes are open from 0:00 (spoil the stores, take a load off the road, crush the sacks) and doing nothing still
## loses in 2:00-2:20. A spare carter takes over at once. Seeds reach every choice, the gate's seeds 1-3 give three layouts, a seed one layout.
static func _variety(t) -> void:
	for r in HarvestBoardDirector.RICH_CHOICES.size():
		for k in HarvestBoardDirector.CREW_CHOICES.size():
			_variety_layout(t, [r, k, r, (r + 1) % 3, (r + 2) % 3])
	for spot in HarvestBoardDirector.SACK_SPOTS.size():
		_variety_layout(t, [0, 0, spot, spot, spot])
	for r in HarvestBoardDirector.RICH_CHOICES.size():
		_variety_nothing(t, [r, 0, r, r, r])
	_variety_nothing(t, [0, 3, 1, 2, 0])
	_variety_spare(t)
	_variety_draws(t)


## One layout: its numbers, people and pieces, then one route of each family from 0:00 (each on its own fresh night).
static func _variety_layout(t, picks: Array) -> void:
	var s := _world(picks)
	var d: HarvestBoardDirector = s.d
	var rich: int = HarvestBoardDirector.RICH_CHOICES[picks[0]]
	var crew: Array = HarvestBoardDirector.CREW_CHOICES[picks[1]]
	var sum := 0
	var ok := true
	var men := 0
	for i in 3:
		var g := d.targets[i]
		sum += d.stock_of(i)
		ok = ok and d.stock_of(i) == (40 if i == rich else 30) and d.load_of(i) == (20 if i == rich else 15)
		ok = ok and _units(d, i) == [d.stock_of(i) - d.load_of(i), d.load_of(i)] and d.sacks_stand(g)
		ok = ok and (d.carters[g] as Array).size() == int(crew[i])
		for c: Variant in d.carters[g]:
			ok = ok and c != null and (c as Person).ground_pos.distance_to(d.doors[g]) < 1.0
			men += 1
		for piece: Variant in d._staged[g]:
			var at: Vector2 = (piece as Decor).at
			ok = ok and at.distance_to(d.doors[g]) < 1.5 and at.distance_to(d.doors[g]) > 0.4  # (by the door, off its step: the doing-nothing runs prove the carters still reach it)
		ok = ok and d.sacks_at(g).distance_to(d.doors[g]) < 1.5
	t.check(ok and sum == 100 and d.ledger.attainable() == 100 and men >= 3 and men <= 4,
		"layout %s: 100 grain, the rich store 40, %d carters at their doors, the sacks on open ground by each" % [picks, men])
	var tour := d.tour()
	t.check(tour.size() == 4 and str(tour[0][1]).contains(d.sack_spot_name(d.targets[0])), "layout %s: the tour names the drawn spot (%s)" % [picks, tour[0][1]])
	_done(s)
	# The stores: the rich granary and one other spoiled from 0:00 win the night.
	s = _world(picks)
	d = s.d
	d._spoil(d.targets[rich], "blight")
	d._spoil(d.targets[(rich + 1) % 3], "blight")
	_run(s, DT * 2.0)
	t.check((s.rules as Rules).won, "layout %s: spoiling two granaries (the rich one among them) wins" % [picks])
	_done(s)
	# The road: a load killed on the road is lost from the reserve at once.
	s = _world(picks)
	d = s.d
	var g := d.targets[rich]
	_load_now(s, g)
	var before := d.ledger.attainable()
	_kill_people(s, [d.carter_of(g)])
	_run(s, DT * 3.0)
	t.check(d.ledger.attainable() == before - d.load_of(rich) and _banner(s, "THE LOAD IS LOST"),
		"layout %s: a load killed on the road is lost (%d -> %d)" % [picks, before, d.ledger.attainable()])
	_done(s)
	# The sacks: a staged stack knocked down loses that load at once.
	s = _world(picks)
	d = s.d
	var j := (rich + 2) % 3
	g = d.targets[j]
	for piece: Variant in d._staged[g]:
		(piece as Decor).down = true
	_run(s, DT * 3.0)
	t.check(d.ledger.attainable() == 100 - d.load_of(j) and _banner(s, "THE SACKS ARE GONE"), "layout %s: knocked-down sacks lose their load" % [picks])
	_done(s)


## Doing nothing still loses, at 2:00-2:20 (H-B13), on this layout.
static func _variety_nothing(t, picks: Array) -> void:
	var s := _world(picks)
	var d: HarvestBoardDirector = s.d
	var rules: Rules = s.rules
	var at := -1.0
	for i in roundi(220.0 / DT):
		(s.crowd as Crowd).advance(DT)
		(s.crowd as Crowd).step_people(DT)
		rules.advance(DT)
		if rules.finished:
			at = float(i) * DT
			break
	t.check(rules.finished and not rules.won and d.ledger.secured >= 60 and at > 115.0 and at < 150.0,
		"layout %s: doing nothing loses at %.0f s (secured %d)" % [picks, at, d.ledger.secured])
	_done(s)


## A granary with two carters: the second waits by the door; when the first falls with his load the second is its carter at once, and once calm
## (the death frightens him) he loads; no relief is sent.
static func _variety_spare(t) -> void:
	var s := _world([0, 1, 0, 0, 0])
	var d: HarvestBoardDirector = s.d
	var g := d.targets[0]
	var crew: Array = (d.carters[g] as Array).duplicate()
	t.check(crew.size() == 2, "the first granary has two carters")
	var first := d.carter_of(g)
	_load_now(s, g)
	_run(s, 4.0, true)
	var spare: Person = crew[1] if crew[0] == first else crew[0]
	t.check(d.hauling_for(g) and spare.ground_pos.distance_to(d.doors[g]) < 1.5 and spare.mind == Person.Mind.DUTY,
		"the first hauls, the second waits by the door")
	_kill_people(s, [first])
	_run(s, DT * 3.0)
	t.check(d.carter_of(g) == spare and not d.hauling_for(g) and _banner(s, "THE LOAD IS LOST"), "the first falls with his load: the second is the carter at once")
	_run(s, 40.0, true)  # (the death by him frightens him; once calm he walks back to the door)
	t.check((d._haul_by.get(g) == spare or d.ledger.secured >= 20) and not _banner(s, "A NEW CARTER SETS OUT"),
		"once calm he takes the next load, with no relief to wait for (hauling %s, secured %d)" % [d.hauling_for(g), d.ledger.secured])
	_done(s)


## The draws: twenty seeds reach every choice; the gate's seeds 1-3 give three different layouts; one seed gives one layout.
static func _variety_draws(t) -> void:
	var rich := {}
	var crews := {}
	var spots := {}
	var gate := {}
	for seed_value in range(1, 21):
		var a := _draw(seed_value)
		t.check(a == _draw(seed_value), "seed %d draws the same layout twice" % seed_value)
		rich[a[0]] = true
		crews[str(a[1])] = true
		for i in 3:
			spots[a[2 + i]] = true
		if seed_value <= 3:
			gate[str(a)] = true
	t.check(rich.size() == 3 and crews.size() == 4 and spots.size() == 3,
		"twenty seeds reach every rich granary, crew and spot (%d, %d, %d)" % [rich.size(), crews.size(), spots.size()])
	t.check(gate.size() == 3, "the gate's seeds 1-3 give three layouts")


static func _draw(seed_value: int) -> Array:
	var v := NightVariety.seeded(seed_value, "spoiled_harvest")
	var a := [v.pick(HarvestBoardDirector.RICH_CHOICES), v.pick(HarvestBoardDirector.CREW_CHOICES)]
	for i in 3:
		a.append((v.pick(HarvestBoardDirector.SACK_SPOTS) as Dictionary)["name"])
	return a



# --- Tier 2 (Mission Cards §6.3): four granaries over two farm districts, more carters, a larger quota ---

## A Tier 2 board night's world, on the layout `picks` forces.
static func _world2(picks: Array = [0, 0, 0, 0, 0, 0]) -> Dictionary:
	return _world(picks, 2)


## At Tier 1 every tuned number is today's: the goal text, the ledger, the granaries, the crews and the farm spots.
static func _t2_knobs_exact_at_tier_1(t) -> void:
	var s := _world()
	var d: HarvestBoardDirector = s.d
	var def: MissionDef = s.def
	t.check(d.quota == 60 and d.ledger.quota == 60 and d.crew_choices == HarvestBoardDirector.CREW_CHOICES,
		"Tier 1: the quota 60 and today's crews")
	t.check(d.store_spots == HarvestDirector.STORE_SPOTS and d.store_names == HarvestDirector.STORE_NAMES and d.targets.size() == 3,
		"Tier 1: three granaries on today's spots")
	t.check(def.goal == "Spoil the crown's grain before 60 of it reaches the Citadel" and def.lose == "60 of the grain reaches the Citadel, or dawn comes",
		"Tier 1: the goal and lose text are today's")
	t.check(def.brief[0] == "Three granaries hold the crown's grain." and str(d.tour()[3][1]).contains("60 of it"), "Tier 1: the brief and the tour say three and 60")
	_done(s)


static func _t2_four_granaries_two_districts(t) -> void:
	var s := _world2()
	var d: HarvestBoardDirector = s.d
	t.check(d.targets.size() == 4 and d.granaries().size() == 4 and d.store_names.size() == 4, "Tier 2: four granaries")
	var ok := true
	for i in 4:
		var g := d.targets[i]
		ok = ok and is_instance_valid(g) and d.doors[g].is_finite() and d.sacks_stand(g) and d.carter_of(g) != null and d.guards(g).size() == 2
	t.check(ok, "Tier 2: each granary is full, its sacks, carter and two watchmen at the door")
	t.check(RuinWish.fits(d.targets[3], "house"), "Tier 2: the fourth is a dwelling (%s)" % d.targets[3].center())
	# Two districts, each tied to the fields it serves: the north granaries (2, 3) have the north fields nearest, the south ones (0, 1) the south and east fields.
	var north := true
	var south := true
	for i in 4:
		var c := d.targets[i].center()
		var best := Rect2()
		for f: Rect2 in TownLayout.FIELDS:
			if best.size == Vector2.ZERO or f.get_center().distance_to(c) < best.get_center().distance_to(c):
				best = f
		if i >= 2:
			north = north and best.get_center().y < -20.0
		else:
			south = south and best.get_center().y > 10.0
	t.check(north and south, "Tier 2: granaries 2-3 are nearest the north fields, 0-1 the south and east fields")
	var apart := true
	for a in [0, 1]:
		for b in [2, 3]:
			apart = apart and d.targets[a].center().distance_to(d.targets[b].center()) >= 12.0
	t.check(apart, "Tier 2: each district's two granaries lie 12 tiles or more from the other's two")
	var seen := {}
	for g in d.targets:
		seen[g] = true
	t.check(seen.size() == 4, "Tier 2: four different buildings")
	t.check(d.tour().size() == 5 and str(d.tour()[3][1]).contains("north-west"), "Tier 2: the tour walks the four granaries and the Citadel")
	_done(s)


static func _t2_quota_scaled(t) -> void:
	var s := _world2()
	var d: HarvestBoardDirector = s.d
	var def: MissionDef = s.def
	var stocks := []
	for i in 4:
		stocks.append(d.stock_of(i))
	var stock := 0
	for v: int in stocks:
		stock += v
	var sorted := stocks.duplicate()
	sorted.sort()
	t.check(d.quota == 60 and d.ledger.quota == 60 and stock == 135 and d.ledger.attainable() == 135 and sorted == [30, 30, 35, 40],
		"Tier 2: the quota 60 of a stock of %d, four different-sized stores %s" % [stock, stocks])
	t.check(def.goal.contains("60") and def.lose.contains("60") and def.brief[0].begins_with("Four") and str(d.tour()[4][1]).contains("60 of it"),
		"Tier 2: the goal, the lose text, the brief and the tour say four and 60")
	# The two biggest stores spoiled are not enough (40 + 35 leaves 60 attainable): a third granary, or one more lost load, wins.
	var order := [0, 1, 2, 3]
	order.sort_custom(func(a: int, b: int) -> bool: return stocks[a] > stocks[b])
	d._spoil(d.targets[order[0]], "blight")
	d._spoil(d.targets[order[1]], "blight")
	_run(s, DT * 2.0)
	t.check(not (s.rules as Rules).won and d.ledger.attainable() == 60, "Tier 2: the two biggest granaries spoiled do not win the night (attainable %d)" % d.ledger.attainable())
	d._spoil(d.targets[order[2]], "blight")
	_run(s, DT * 2.0)
	t.check((s.rules as Rules).won, "Tier 2: a third granary spoiled wins the night")
	_done(s)
	# The other route: the two biggest spoiled, then one more lost load (a granary's staged sacks knocked down) takes attainable under the quota.
	s = _world2()
	d = s.d
	d._spoil(d.targets[order[0]], "blight")
	d._spoil(d.targets[order[1]], "blight")
	_run(s, DT * 2.0)
	var before := d.ledger.attainable()
	t.check(before == 60 and not (s.rules as Rules).won, "Tier 2: the two biggest alone do not win (attainable %d)" % before)
	for piece: Variant in d._staged[d.targets[order[3]]]:
		(piece as Decor).down = true
	_run(s, DT * 3.0)
	t.check(d.ledger.attainable() < 60 and (s.rules as Rules).won, "Tier 2: the two biggest plus one lost load (attainable %d) win the night" % d.ledger.attainable())
	_done(s)


static func _t2_crews(t) -> void:
	var d0 := HarvestBoardDirector.new()
	t.check(d0.crew_choices == HarvestBoardDirector.CREW_CHOICES, "a fresh director draws today's crews")
	for k in 4:
		var s := _world2([0, k, 0, 0, 0, 0])
		var d: HarvestBoardDirector = s.d
		var men := 0
		for g in d.targets:
			men += (d.carters[g] as Array).size()
		t.check(d.targets.size() == 4 and men == 5, "Tier 2 crew set %d: five carters over four granaries (%d)" % [k, men])
		_done(s)


## Doing nothing still loses at Tier 2, well inside dawn and the idle bar.
static func _t2_nothing(t) -> void:
	var s := _world2()
	var d: HarvestBoardDirector = s.d
	var rules: Rules = s.rules
	var at := -1.0
	for i in roundi(300.0 / DT):
		(s.crowd as Crowd).advance(DT)
		(s.crowd as Crowd).step_people(DT)
		rules.advance(DT)
		if rules.finished:
			at = float(i) * DT
			break
	t.check(rules.finished and not rules.won and d.ledger.secured >= 60 and at > 40.0 and at < 220.0,
		"Tier 2: doing nothing loses at %.0f s (secured %d)" % [at, d.ledger.secured])
	_done(s)
