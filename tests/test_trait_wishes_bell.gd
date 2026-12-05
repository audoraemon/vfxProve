extends RefCounted
## Civilization Traits step 2, Task 8: Bell Under Repair's three wishes -- Bring down the scaffold (ScaffoldWish), Free the workers from the
## lord's labour (FrightWish, the trait's own workers) and Save the bell metal (BailiffWish with two carters and a gate) -- on a bare
## Aldermere with a BellRepairTrait set up on it, and Festival Night beside it on one night (no person in two wishes).

const Kit := preload("res://tests/test_tier2_groundwork.gd")
const TW := preload("res://tests/test_trait_wishes.gd")


static func run(t) -> void:
	Person.view = Rect2()  # no camera: everyone is in view
	_scaffold(t)
	_scaffold_raised(t)
	_scaffold_fire(t)
	_scaffold_unhit(t)
	_workers(t)
	_ordinary_bully(t)
	_carters(t)
	await _two_traits(t)
	Person.frame_no = -1


## A bare town with Bell Under Repair set up on it, its climb x3 as the night's profile makes it: {"s": world, "tr": the trait}.
static func _town(seed_n := 5) -> Dictionary:
	City.use(&"aldermere")
	var s := Kit.world(MissionBook.bell_ringers(), MissionDirector.new())
	var crowd: Crowd = s.crowd
	crowd.bell.climb *= BellRepairTrait.BELL_CLIMB
	crowd.profile.bell_climb *= BellRepairTrait.BELL_CLIMB
	var tr := BellRepairTrait.new()
	crowd.traits = [tr]
	var r := RandomNumberGenerator.new()
	r.seed = seed_n
	tr.setup(crowd, s.town, s.d, r)
	return {"s": s, "tr": tr}


static func _def(id: String) -> WishDef:
	for d in WishBook.trait_pool("bell_repair"):
		if d.id == id:
			return d
	return null


static func _hear(w: Dictionary, id: String, seed_n := 3) -> Wish:
	for k in 12:
		var r := RandomNumberGenerator.new()
		r.seed = seed_n + k
		var wish := _def(id).instance()
		wish.from_trait = w.tr
		if wish.choose(w.s.crowd, w.s.town, r, []):
			return wish
	return null


static func _end(w: Dictionary, wish: Wish = null) -> void:
	if wish != null:
		wish.release()
	w.tr.release()
	Kit.done(w.s)


static func _labels(tags: Array) -> Array:
	var out := []
	for tag in tags:
		out.append(tag.label)
	return out


static func _scaffold(t) -> void:
	var w := _town()
	var tr: BellRepairTrait = w.tr
	var crowd: Crowd = w.s.crowd
	var wish := _hear(w, "bell_scaffold") as ScaffoldWish
	t.check(wish != null and wish.def.category == &"malice" and wish.def.reward == 15 and tr.tower() != null and wish.tower == tr.tower(),
		"Bring down the scaffold is heard: the bell tower is its building")
	if wish == null:
		_end(w)
		return
	var tower := tr.tower()
	t.check(wish.places() == [tower] and wish.people() == [wish.wisher], "places() is the tower, people() the wisher")
	t.check(_labels(wish.tags()) == ["SCAFFOLD", Wish.WISHER_LABEL] and wish.tags()[0].color == Wish.COLOR,
		"SCAFFOLD in wish blue (%s)" % [_labels(wish.tags())])
	t.check(not _labels(tr.tags()).has("SCAFFOLD") and _labels(tr.tags()).count("WORKER") == 2 and tr.hide_scaffold_tag,
		"the trait's own SCAFFOLD tag is hidden while the wish is open (%s)" % [_labels(tr.tags())])
	t.check(wish.check(w.s.rules) == Objective.Status.PENDING and not tr.scaffold_down, "open at 0:00; the scaffold stands")
	t.check(crowd.bell.climb > 20.0 and tr._workers.size() == 2, "the climb is x3 (%.1f) and two workers stand" % crowd.bell.climb)
	var spot: Vector2 = tr._stand[tr._workers[0].get_instance_id()]
	var on: Person = tr._workers[0]
	var off: Person = tr._workers[1]
	Kit.arrive(on, spot)
	Kit.arrive(off, tower.footprint.get_center() + Vector2(20.0, 20.0))
	tower.hp -= 1.0
	t.check(wish.check(w.s.rules) == Objective.Status.DONE, "one point of damage to the tower grants it")
	t.near(crowd.bell.climb, 8.0, 0.0001, "the climb is the town's own again: 8 s on Prepared")
	crowd.bell.restore(crowd.bell.keeper)
	t.near(crowd.bell.climb, 8.0, 0.0001, "and restore() keeps it 8 s (the profile's x3 went too)")
	t.check(tr.scaffold_down and tr.hide_scaffold_tag and not on.is_alive(), "the worker at his spot died in the fall")
	t.check(is_instance_valid(off) and off.is_alive() and not off.watch_far and off.watch_sight == 0.0,
		"the worker far from his spot lives, his far watch ended")
	t.check(not tower.destroyed and tower.hp > 0.0 and crowd.bell.state != BellNetwork.State.SILENCED, "the tower stands and the bell is not silenced")
	t.check(not _labels(tr.tags()).has("SCAFFOLD") and wish.tags().is_empty(), "no SCAFFOLD tag any more")
	_end(w, wish)

	# A wisher's death fails it, and the trait's own tag comes back.
	var d := _town()
	var f := _hear(d, "bell_scaffold") as ScaffoldWish
	(d.s.crowd as Crowd)._field.kill(f.wisher, &"doom")
	t.check(f.check(d.s.rules) == Objective.Status.FAILED and not d.tr.scaffold_down and not d.tr.hide_scaffold_tag
		and _labels(d.tr.tags()).has("SCAFFOLD"), "only the wisher's death fails it; the scaffold stands and its tag is back")
	_end(d, f)

	# A tower already hurt gives no wish: nothing granted for free.
	var h := _town()
	h.tr.tower().hp -= 1.0
	var x := _def("bell_scaffold").instance()
	x.from_trait = h.tr
	var r := RandomNumberGenerator.new()
	var taken := []
	t.check(not x.choose(h.s.crowd, h.s.town, r, taken) and taken.is_empty(), "a damaged tower: choose() false, nobody taken")
	_end(h)

	# A tower another wish holds gives none.
	var k := _town()
	var y := _def("bell_scaffold").instance()
	y.from_trait = k.tr
	t.check(not y.choose(k.s.crowd, k.s.town, r, [k.tr.tower()]), "a tower a wish already holds: choose() false")
	_end(k)


## A profile raised between acts (mission.gd's raise_profile) is unmultiplied: the drop must not divide it again.
static func _scaffold_raised(t) -> void:
	var w := _town()
	var crowd: Crowd = w.s.crowd
	var raised := ResponseProfile.for_tier(ResponseProfile.Tier.GOD_RESISTANT)
	var own: float = raised.bell_climb * crowd.climb_scale
	t.check(not crowd.raise_profile(raised).is_empty() or crowd.profile == raised, "the town's profile was raised")
	t.near(crowd.bell.climb, own, 0.0001, "after the raise the climb is the raised profile's own (%.2f)" % crowd.bell.climb)
	var wish := _hear(w, "bell_scaffold") as ScaffoldWish
	w.tr.tower().hp -= 1.0
	t.check(wish.check(w.s.rules) == Objective.Status.DONE, "the scaffold falls after the raise")
	t.near(crowd.bell.climb, own, 0.0001, "the climb is the base (%.2f), not a third of it" % own)
	crowd.bell.restore(crowd.bell.keeper)
	t.near(crowd.bell.climb, own, 0.0001, "and restore() keeps it")
	_end(w, wish)


static func _scaffold_fire(t) -> void:
	var w := _town()
	var crowd: Crowd = w.s.crowd
	var wish := _hear(w, "bell_scaffold") as ScaffoldWish
	var tower := (w.tr as BellRepairTrait).tower()
	t.check(wish.check(w.s.rules) == Objective.Status.PENDING, "open before the fire")
	crowd.fires.ignite(tower, 0.5)
	if not crowd.fires.is_burning(tower):
		crowd.fires.fires[tower] = {"intensity": 0.5, "renew_in": 0.0, "responders": [], "caught": 0}
	t.check(tower.hp == tower.max_hp and wish.check(w.s.rules) == Objective.Status.DONE and w.tr.scaffold_down,
		"a fire on the tower grants it too")
	_end(w, wish)

	var g := _town()
	var z := _hear(g, "bell_scaffold") as ScaffoldWish
	var st: Structure = g.tr.tower()
	st.destroyed = true
	t.check(z.check(g.s.rules) == Objective.Status.DONE and g.tr.scaffold_down, "a tower down grants it")
	_end(g, z)

	var b := _town()
	var burning: Structure = b.tr.tower()
	(b.s.crowd as Crowd).fires.fires[burning] = {"intensity": 0.5, "renew_in": 0.0, "responders": [], "caught": 0}
	var x := _def("bell_scaffold").instance()
	x.from_trait = b.tr
	var r := RandomNumberGenerator.new()
	t.check(not x.choose(b.s.crowd, b.s.town, r, []), "a tower already burning: choose() false")
	_end(b)


## Step 1 untouched: no wish, no fall.
static func _scaffold_unhit(t) -> void:
	var w := _town()
	var tr: BellRepairTrait = w.tr
	tr.tower().hp -= 5.0
	Kit.run_for(w.s, 10.0)
	t.check(not tr.scaffold_down and (w.s.crowd as Crowd).bell.climb > 20.0 and tr._workers.size() == 2 and _labels(tr.tags()).has("SCAFFOLD"),
		"without a ScaffoldWish a hit tower brings nothing down: the climb stays x3, both workers live, the tag shows")
	_end(w)


static func _workers(t) -> void:
	var w := _town()
	var tr: BellRepairTrait = w.tr
	var wish := _hear(w, "bell_workers") as FrightWish
	t.check(wish != null and wish.targets.size() == 2 and wish.target == wish.targets[0] and wish.def.category == &"freedom"
		and wish.targets.all(func(p: Person) -> bool: return tr.people().has(p)), "Free the workers is heard: both workers are its targets")
	if wish == null:
		_end(w)
		return
	t.check(not wish.targets.has(wish.wisher) and wish.people().size() == 3, "the wisher is no worker; people() holds all three")
	t.check(_labels(wish.tags()) == [Wish.WISHER_LABEL] and _labels(tr.tags()).count("WORKER") == 2,
		"the wish draws no person tag of its own: the trait's WORKER tags show (%s)" % [_labels(wish.tags())])
	var rules: Rules = w.s.rules
	t.check(wish.check(rules) == Objective.Status.PENDING, "open at 0:00")
	var a: Person = wish.targets[0]
	var b: Person = wish.targets[1]
	a.panic(a.ground_pos + Vector2(1.0, 0.0), 1.0)
	t.check(wish.check(rules) == Objective.Status.PENDING, "one panicked: still open")
	a.mind = Person.Mind.CALM
	b.panic(b.ground_pos + Vector2(1.0, 0.0), 1.0)
	t.check(wish.check(rules) == Objective.Status.DONE, "the first calmed, the second panicked: the first stays latched, granted")
	_end(w, wish)

	var both := _town()
	var x := _hear(both, "bell_workers") as FrightWish
	for p: Person in x.targets:
		p.panic(p.ground_pos + Vector2(1.0, 0.0), 1.0)
	t.check(x.check(both.s.rules) == Objective.Status.DONE, "both panicked unhurt: granted")
	_end(both, x)

	var hurt := _town()
	var y := _hear(hurt, "bell_workers") as FrightWish
	y.targets[0].hurt(0.25, null)
	t.check(y.targets[0].is_alive() and y.targets[0].health < Person.HEALTH_CITIZEN and y.check(hurt.s.rules) == Objective.Status.FAILED,
		"one struck: failed")
	_end(hurt, y)

	var dead := _town()
	var z := _hear(dead, "bell_workers") as FrightWish
	(dead.s.crowd as Crowd)._field.kill(z.targets[1], &"doom")
	var open_tags := _labels(z.tags())
	t.check(z.check(dead.s.rules) == Objective.Status.FAILED, "one killed: failed")
	t.check(_labels(dead.tr.tags()).count("WORKER") == 1 and open_tags == [Wish.WISHER_LABEL], "the dead man's WORKER tag goes (%s, %s)" % [_labels(dead.tr.tags()), open_tags])
	_end(dead, z)

	var gone := _town()
	var q := _hear(gone, "bell_workers") as FrightWish
	var left: Person = q.targets[0]
	(gone.s.crowd as Crowd)._field.kill(left, &"doom")
	left.free()
	t.check(q.check(gone.s.rules) == Objective.Status.FAILED and q.people().size() == 2, "freed before he was frightened: failed, no error")
	_end(gone, q)

	# A worker frightened (latched) who then leaves the town is freed, as the wish asks: only a hurt or dead one fails it (spec 5.6).
	var out := _town()
	var o := _hear(out, "bell_workers") as FrightWish
	var first: Person = o.targets[0]
	first.panic(first.ground_pos + Vector2(1.0, 0.0), 1.0)
	t.check(o.check(out.s.rules) == Objective.Status.PENDING, "one frightened, one not: open")
	first.free()
	t.check(o.check(out.s.rules) == Objective.Status.PENDING, "the frightened worker left the town (body freed): still open, not failed")
	var second: Person = o.targets[1]
	second.panic(second.ground_pos + Vector2(1.0, 0.0), 1.0)
	t.check(o.check(out.s.rules) == Objective.Status.DONE, "then the other frightened: granted")
	_end(out, o)

	var one := _town()
	var tr1: BellRepairTrait = one.tr
	(one.s.crowd as Crowd)._field.kill(tr1._workers[0], &"doom")
	tr1.on_killed(null, &"")
	var n := _def("bell_workers").instance()
	n.from_trait = tr1
	var taken := []
	var r := RandomNumberGenerator.new()
	t.check(tr1.people().size() == 1 and not n.choose(one.s.crowd, one.s.town, r, taken) and taken.is_empty(),
		"a trait with one worker: choose() false, nobody taken")
	_end(one)

	var panicked := _town()
	var pw: Person = panicked.tr._workers[0]
	pw.panic(pw.ground_pos + Vector2(1.0, 0.0), 1.0)
	var m := _def("bell_workers").instance()
	m.from_trait = panicked.tr
	t.check(not m.choose(panicked.s.crowd, panicked.s.town, r, []), "a worker already panicked at the draw: nothing granted for free")
	_end(panicked)


## The ordinary bully wish is as before: one target, BULLY, granted by a fright, failed by a blow.
static func _ordinary_bully(t) -> void:
	var s := Kit.world(MissionBook.bell_ringers(), MissionDirector.new())
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var d: WishDef
	for q in WishBook.pool():
		if q.id == "bully":
			d = q
	var wish := d.instance() as FrightWish
	t.check(wish.choose(s.crowd, s.town, r, []) and wish.targets == [wish.target] and wish.people().size() == 2
		and _labels(wish.tags()) == [FrightWish.LABEL, Wish.WISHER_LABEL], "the ordinary bully: one target, tagged BULLY")
	wish.target.panic(wish.target.ground_pos + Vector2(1.0, 0.0), 1.0)
	t.check(wish.check(s.rules) == Objective.Status.DONE, "frightened: granted")
	wish.release()
	var w2 := d.instance() as FrightWish
	r.seed = 4
	w2.choose(s.crowd, s.town, r, [])
	w2.target.hurt(0.3, null)
	t.check(w2.check(s.rules) == Objective.Status.FAILED, "hurt: failed")
	w2.release()
	Kit.done(s)


static func _carters(t) -> void:
	var w := _town()
	var wish := _hear(w, "bell_metal") as BailiffWish
	t.check(wish != null and wish.timed() and wish.waiting() and wish.def.category == &"prosperity" and wish.crew.size() == 2 and wish.bailiff == wish.crew[0],
		"Save the bell metal is heard: two carters, waiting to be engaged")
	if wish == null:
		_end(w)
		return
	var tr: BellRepairTrait = w.tr
	t.check(_labels(wish.tags()) == ["CARTER", "CARTER", "GATE", Wish.WISHER_LABEL], "tagged CARTER, CARTER and GATE (%s)" % [_labels(wish.tags())])
	var lay := true
	for c in wish.crew:
		lay = lay and not tr.people().has(c) and not c.soldier and c.profile.faith == CitizenProfile.Faith.NONE and c != wish.wisher
		lay = lay and BailiffWish.route_length((w.s.crowd as Crowd)._grid, wish.home, c.ground_pos) <= BailiffWish.MAX_ROUTE
		lay = lay and c.ground_pos.distance_to(wish.home) >= BailiffWish.MIN_WALK
	t.check(lay and wish.crew[0] != wish.crew[1], "the carters are lay citizens, no worker, each a route of at most MAX_ROUTE from the gate")
	var gates := City.current().gate_exits()
	var near := INF
	var tower := City.current().landmark(&"bell_tower").get_center()
	for g in gates:
		near = minf(near, g.distance_to(tower))
	t.check(wish.home.distance_to(tower) <= near + 3.0, "the gate is the one nearest the bell tower (%.1f of %.1f)" % [wish.home.distance_to(tower), near])
	t.check(wish.people().size() == 3 and wish.hud_text(w.s.rules).begins_with("Save the bell metal before they reach the gate"), "hud text: %s" % wish.hud_text(w.s.rules))
	t.check(wish.check(w.s.rules) == Objective.Status.PENDING, "open, waiting, at 0:00")
	t.check(wish.engage() and wish.engaged and wish.crew.all(func(p: Person) -> bool: return p.mind == Person.Mind.DUTY), "a click engages it: both carters set out")
	for c in wish.crew:
		(w.s.crowd as Crowd)._field.kill(c, &"doom")
	t.check(wish.check(w.s.rules) == Objective.Status.DONE, "engaged, both killed: granted")
	_end(w, wish)

	# A carter frightened from beyond ENGAGE_REACH (the wish not engaged) who flees and leaves the town is turned, not a loss.
	var flee := _town()
	var fl := _hear(flee, "bell_metal") as BailiffWish
	var gone_carter: Person = fl.crew[0]
	gone_carter.free()
	t.check(fl.check(flee.s.rules) != Objective.Status.FAILED and fl.engaged, "a carter left the town before engagement: not failed, engaged (%s)" % [fl.status])
	t.check(fl.crew[1].mind == Person.Mind.DUTY, "the other carter is sent on")
	(flee.s.crowd as Crowd)._field.kill(fl.crew[1], &"doom")
	t.check(fl.check(flee.s.rules) == Objective.Status.DONE, "the other one killed: granted")
	_end(flee, fl)

	var idle := _town()
	var a := _hear(idle, "bell_metal") as BailiffWish
	a.engage()
	t.check(a.check(idle.s.rules) == Objective.Status.PENDING, "engaged: open")
	a.step(idle.s.rules, BailiffWish.SECONDS)
	t.check(a.check(idle.s.rules) == Objective.Status.DONE, "SECONDS run out with neither at the gate: granted")
	_end(idle, a)

	var late := _town()
	var b := _hear(late, "bell_metal") as BailiffWish
	b.engage()
	Kit.arrive(b.crew[1], b.home)
	t.check(b.check(late.s.rules) == Objective.Status.FAILED, "one reaches the gate: failed")
	_end(late, b)

	var cast := _town()
	var c := _hear(cast, "bell_metal") as BailiffWish
	c.on_cast("nova", c.crew[1].ground_pos + Vector2(1.0, 0.0))
	t.check(c.engaged, "a cast within ENGAGE_REACH of a carter engages it")
	_end(cast, c)
	var gate := _town()
	var e := _hear(gate, "bell_metal") as BailiffWish
	e.on_cast("nova", e.home + Vector2(0.5, 0.0))
	t.check(e.engaged, "a cast within ENGAGE_REACH of the gate engages it")
	_end(gate, e)

	var turned := _town()
	var f := _hear(turned, "bell_metal") as BailiffWish
	f.engage()
	f.crew[0].mind = Person.Mind.PANIC
	t.check(f.check(turned.s.rules) == Objective.Status.PENDING, "one turned, one still walking: open")
	(turned.s.crowd as Crowd)._field.kill(f.crew[1], &"doom")
	t.check(f.check(turned.s.rules) == Objective.Status.DONE, "one turned and one dead: granted")
	_end(turned, f)

	var unheard := _town()
	var u := _def("bell_metal").instance()
	u.from_trait = unheard.tr
	var r := RandomNumberGenerator.new()
	for p: Person in (unheard.s.crowd as Crowd).citizens:
		p.inside = true
	t.check(not u.choose(unheard.s.crowd, unheard.s.town, r, []), "no lay citizen out of doors: choose() false")
	_end(unheard)


## Festival Night and Bell Under Repair on one Tier 5 night, each pair of first picks on seeds 1-2: no person in two wishes' people(), no
## Festival wish takes a worker, no Bell wish takes a goer, three wishes (ruling R6).
static func _two_traits(t) -> void:
	var bell_ids := ["bell_scaffold", "bell_workers", "bell_metal"]
	var fest_ids := ["festival_ruin", "festival_master", "festival_lovers"]
	var pairs := 0
	var clean := true
	var sized := true
	var heard := true
	for seed_n in [1, 2]:
		for f in fest_ids:
			for b in bell_ids:
				City.use(&"aldermere")
				var m: Mission = load("res://scenes/mission.tscn").instantiate()
				m.autostart = false
				m.mission_id = "heart_of_faith"
				m.board = true
				m.wish_seed = Descent.seed_for(seed_n, "heart_of_faith")
				m.traits_mode = "none"
				m.forced_trait_defs = TW._defs(["festival_night", "bell_repair"])
				m.forced_trait_wishes = {"festival_night": TW._options([TW._def(f)]), "bell_repair": TW._options([TW._def(b)])}
				t.root.add_child(m)
				if not m.is_prewarmed:
					await m.prewarmed
				m.start(PackedStringArray(TW.LOADOUT), 7)
				var d: Descent = m._descent
				var goers: Array = []
				var workers: Array = []
				for tr in d.traits:
					if tr is FestivalNightTrait:
						goers = tr.goers
					elif tr is BellRepairTrait:
						workers = tr._workers
				sized = sized and d.wishes.size() == 3
				var seen := {}
				for wish in d.wishes:
					var ours: bool = wish.def.id == f or wish.def.id == b
					heard = heard and (not ours or wish.def.id in [f, b])
					for p in wish.people():
						if seen.has(p):
							clean = false
							print("shared person: %s and %s (%s, %s, seed %d)" % [seen[p], wish.def.id, f, b, seed_n])
						seen[p] = wish.def.id
						if wish.def.trait_id == "festival_night" and workers.has(p) or wish.def.trait_id == "bell_repair" and goers.has(p):
							clean = false
							print("%s takes the other trait's person (%s, %s, seed %d)" % [wish.def.id, f, b, seed_n])
				var ids := d.wishes.map(func(w: Wish) -> String: return w.def.id)
				if ids.has(f) and ids.has(b):
					pairs += 1
				m.queue_free()
				await t.process_frame
	t.check(sized, "every night hears three wishes")
	t.check(clean, "no person is in two wishes' people(), no Festival wish takes a worker, no Bell wish takes a goer")
	t.check(pairs == 18 and heard, "all 18 pairs (9 on each of 2 seeds) heard both trait wishes (%d)" % pairs)
