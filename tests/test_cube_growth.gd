extends RefCounted
## The Cube's tree growth, believers and Believer Gate (Cube Awaken Task 6): the chant grows the Sapling (§5.3), a lit stone halts it, growth
## never goes down, the pace and the "not growing" lines, the ring of seats, replacements through the open gate (§6.1), the Plan holding them,
## the Believer Gate switch and its Might cost (§6.4, R15), fearless believers who still die, a hopeless rite that ends at once, and the HUD's
## lines drawn as rows.

const CD := preload("res://tests/test_cube_director.gd")
const DT := 0.1


static func run(t) -> void:
	_growth(t)
	_quarters(t)
	_hopeless(t)
	_replacement(t)
	_held(t)
	_cut_off(t)
	_freed(t)
	_switch(t)
	_fearless(t)
	_hud(t)
	City.use(&"aldermere")


static func _growth(t) -> void:
	var s := CD._world()
	var d: CubeDirector = s.d
	var rules: Rules = s.rules
	d.quiet = true
	t.check(d.hud_lines() == PackedStringArray(["DAWN 6:00", "SAPLING 0%", "GATE STONES 4/4", "BELIEVERS IN RESERVE 16"]), "HUD at the start: %s" % [d.hud_lines()])
	t.check(d.believers.chanting() == 8 and d.believers.seated().all(func(p: Person) -> bool: return p.is_alive()), "the ring starts full (§6.1)")
	var chanter: Person = d.believers.seated()[0]
	t.check(chanter.profile != null and chanter.profile.faith == CitizenProfile.Faith.BELIEVER and d.busy(chanter), "M8: a believer wears the BELIEVER profile and the director keeps him busy (town jobs skip him)")
	t.check((s.crowd as Crowd).citizens.has(chanter), "and he is in the crowd the believer view walks (Targeting.believers_in counts profile.faith)")
	_run(s, 10.0)
	t.check(d.growth.value == 0.0, "no growth in Plan")
	t.check(d.begin(), "Begin")
	var low := [0.0]
	var last := [0.0]
	_run(s, 240.0, func() -> void:
		low[0] = minf(low[0], d.growth.value - last[0])
		last[0] = d.growth.value)
	t.near(d.growth.value, 100.0, 0.5, "8 chanters ripen in about 4:00 (§5.3, first review)")
	t.check(rules.won and rules.result().reason == "ripened" and d.phase == CubeDirector.Phase.WON, "ripe is the win")
	t.check(low[0] >= 0.0, "growth never goes down")
	t.check(d.report() == {"rite": {"id": "cube_t1", "growth": 100, "stage": "Sapling", "parties": 0}}, "report() has the rite's shape (R4): %s" % [d.report()])
	CD._done(s)

	# Four chanters killed (their replacements held off; with the reserve spent the rite would be lost): half the ring, half the rate (R3).
	s = CD._world()
	d = s.d
	rules = s.rules
	d.quiet = true
	var gap := d.chamber.replace_gap  # the chamber is shared: put back below
	d.chamber.replace_gap = 9999.0
	d.begin()
	for i in 4:
		d.believers.seated()[0].die(&"smite")
	_run(s, 120.0)
	t.check(d.believers.chanting() == 4, "four chant")
	t.near(d.growth.value, 25.0, 0.5, "half the ring, half the rate")
	d._force_lit(true)
	var g := d.growth.value
	_run(s, 10.0)
	t.check(d.growth.value == g and d.not_growing() == "THE LANTERN STONE BURNS", "a lit stone halts it (§5.3)")
	t.check("THE TREE IS NOT GROWING - THE LANTERN STONE BURNS" in d.hud_lines(), "the warning line")
	d._force_lit(false)
	_run(s, 10.0)
	t.check(d.growth.value > g and d.not_growing() == "", "put out, it grows again")
	# Pace: two chanters, 200 s of dawn left (a full ring could still do it).
	for i in 2:
		d.believers.seated()[0].die(&"smite")
	_run(s, 0.2)
	rules.time_left = 200.0
	t.check(d.believers.chanting() == 2 and d.hopeless() == "" and not d.will_ripen() and "AT THIS PACE THE TREE WILL NOT RIPEN" in d.hud_lines(), "loss warned in advance")
	t.check(CubeGrowth.will_ripen(50.0, 1.0, 50.0) and not CubeGrowth.will_ripen(50.0, 1.0, 49.0), "the pace arithmetic")
	# And in Plan the pace line is not shown.
	d.phase = CubeDirector.Phase.PLAN
	t.check(not ("AT THIS PACE THE TREE WILL NOT RIPEN" in d.hud_lines()), "no pace line in Plan")
	d.phase = CubeDirector.Phase.FIGHT
	# grow(): the real path to a ripe tree.
	d.grow(100.0)
	_run(s, 0.2)
	t.check(rules.won and rules.result().reason == "ripened" and d.growth.value == 100.0, "grow() ripens the tree the way a step does")
	d.chamber.replace_gap = gap
	CD._done(s)


## Every quarter of the growth says so once, and in order (first review); the art has its salute.
static func _quarters(t) -> void:
	var s := CD._world()
	var d: CubeDirector = s.d
	var banners: Array[String] = s.banners
	d.quiet = true
	d.begin()
	var said := func() -> Array: return CubeDirector.QUARTER_BANNERS.filter(func(b: String) -> bool: return banners.has(b))
	d.grow(24.0)
	_run(s, 0.1)
	t.check(said.call().is_empty() and d.quarter == 0, "nothing is said before 25%")
	d.grow(2.0)
	_run(s, 0.1)
	t.check(said.call() == [CubeDirector.QUARTER_BANNERS[0]] and d.quarter == 1, "25% is announced")
	if d._art != null:
		t.check(d._art._salute > 0.0, "and the ring salutes it")
	d.grow(25.0)
	_run(s, 5.0)
	t.check(said.call().size() == 2 and banners.count(CubeDirector.QUARTER_BANNERS[1]) == 1, "50% once, however long it stands there")
	d.grow(25.0)
	_run(s, 0.1)
	t.check(said.call().size() == 3 and d.quarter == 3, "and 75%")
	CD._done(s)


## With the reserve spent the rite is lost the moment its believers cannot ripen the tree (second review): none left, or too few for the time left;
## while a believer is in reserve, or those left can still do it, it goes on.
static func _hopeless(t) -> void:
	var s := CD._world()
	var d: CubeDirector = s.d
	var rules: Rules = s.rules
	var banners: Array[String] = []
	rules.banner.connect(func(b: String) -> void: banners.append(b))
	d.quiet = true
	d.growth.add(99.0)  # one believer alone can still do the last of it
	d.believers.reserve = 1
	d.begin()
	for p in d.believers.seated():
		p.die(&"smite")
	_run(s, 0.2)
	t.check(d.not_growing() == "NO BELIEVER CHANTS" and "THE TREE IS NOT GROWING - NO BELIEVER CHANTS" in d.hud_lines(), "no believer chants: said so")
	t.check(not rules.finished and d.hopeless() == "" and not banners.has(CubeDirector.LAST_BANNER), "one still in reserve: the rite goes on")
	d.believers.reserve = 0
	_run(s, 0.2)
	t.check(rules.finished and not rules.won and rules.result().reason == CubeDirector.LOST_NONE and d.phase == CubeDirector.Phase.LOST, "none left: lost at once (%s)" % [rules.result().reason])
	CD._done(s)
	# Three left: enough for the last 5% in the time left, never for the whole tree.
	s = CD._world()
	d = s.d
	rules = s.rules
	banners = []
	rules.banner.connect(func(b: String) -> void: banners.append(b))
	d.quiet = true
	d.growth.add(95.0)
	d.believers.reserve = 0
	d.begin()
	var ring := d.believers.seated()
	for i in ring.size() - 3:
		ring[i].die(&"smite")
	_run(s, 0.5)
	t.check(not rules.finished and d.hopeless() == "" and banners.count(CubeDirector.LAST_BANNER) == 1, "three can still ripen the last of it: the rite goes on, the empty reserve is said once")
	rules.time_left = 5.0
	_run(s, 0.2)
	t.check(rules.finished and not rules.won and rules.result().reason == CubeDirector.LOST_FEW, "not by dawn: lost at once (%s)" % [rules.result().reason])
	var late := CD._world()
	late.d.quiet = true
	late.d.begin()
	late.rules.time_left = 230.0
	_run(late, 0.2)
	t.check(late.rules.finished and late.rules.result().reason == CubeDirector.LOST_LATE, "a full ring and a full reserve, but dawn too near for a new tree: lost at once")
	CD._done(late)
	t.check(ResultsScreen.title_for(false, CubeDirector.LOST_FEW, MissionBook.get_mission("cube_t1")) == "TOO FEW ARE LEFT TO CHANT", "the results say why")
	CD._done(s)


## A seated believer killed in the Fight: 10 s later (third review) a replacement appears at the open gate, walks to that seat and kneels; two deaths at
## once give arrivals 4.0 s apart.
static func _replacement(t) -> void:
	var s := CD._world()
	var d: CubeDirector = s.d
	d.quiet = true
	d.begin()
	var gate := d.maze.believer_gates()[d.believers.open_gate]
	var dead := d.believers.seated()[0]
	dead.die(&"smite")
	_run(s, 9.5)
	t.check(d.believers.waiting() == 1 and d.tags().any(func(g: MapTag) -> bool: return g.label == CubeDirector.TAG_COMING % [1, 1]), "the open gate counts down to him")
	t.check(d.believers.walkers().is_empty() and d.believers.reserve == 16 and d.believers.chanting() == 7, "no replacement before the gap")
	_run(s, 0.8)
	var w := d.believers.walkers()
	t.check(w.size() == 1 and d.believers.reserve == 15, "10 s later one arrives (reserve 15)")
	if w.size() == 1:
		t.check(w[0].ground_pos.distance_to(gate) < 3.0, "at the open Believer Gate (%.1f away)" % w[0].ground_pos.distance_to(gate))
	var walker: Person = w[0] if w.size() == 1 else null
	_run(s, 40.0)
	t.check(d.believers.chanting() == 8 and d.believers.walkers().is_empty() and walker != null and d.believers.seated().has(walker), "he walks to the empty seat and kneels")
	t.check(walker != null and walker.compel_pose == &"kneel" and walker.ground_pos.distance_to(d.maze.seats()[0]) < 0.6, "kneeling on that seat")
	# Six at once: four come out together, side by side, the other two 10 s after them.
	var seated := d.believers.seated()
	for i in 6:
		seated[i].die(&"smite")
	var arrivals: Array = []
	var left := d.believers.reserve
	var clock := 0.0
	for i in 440:
		_run(s, 0.05)
		clock += 0.05
		if d.believers.reserve < left:
			arrivals.append([snappedf(clock, 0.1), left - d.believers.reserve])
			left = d.believers.reserve
			if arrivals.size() == 1:
				var out := d.believers.walkers()
				var apart := true
				for a in out.size():
					for b in a:
						apart = apart and out[a].ground_pos.distance_to(out[b].ground_pos) > 0.3
				t.check(apart, "they step out side by side")
	t.check(arrivals.size() == 2 and arrivals[0][1] == 4 and arrivals[1][1] == 2 and absf(arrivals[0][0] - 10.0) < 0.2 and absf(arrivals[1][0] - arrivals[0][0] - 10.0) < 0.2,
		"six deaths: 4 come after 10 s, 2 after 10 more (%s)" % [arrivals])
	CD._done(s)
	# The reserve ends the replacements.
	s = CD._world()
	d = s.d
	d.quiet = true
	d.begin()
	d.believers.reserve = 1
	d.believers.seated()[0].die(&"smite")
	d.believers.seated()[1].die(&"smite")
	_run(s, 45.0)
	t.check(d.believers.reserve == 0 and d.believers.chanting() == 7, "an empty reserve: one replacement, one seat stays empty")
	CD._done(s)


## A death in Plan spawns nobody until Begin; walkers stand still while the Plan holds the night.
static func _held(t) -> void:
	var s := CD._world()
	var d: CubeDirector = s.d
	d.quiet = true
	d.believers.seated()[0].die(&"smite")
	_run(s, 10.0)
	t.check(d.believers.walkers().is_empty() and d.believers.reserve == 16, "a death in Plan spawns nobody")
	d.begin()
	_run(s, 10.3)
	var w := d.believers.walkers()
	t.check(w.size() == 1, "after Begin the replacement comes")
	if w.size() == 1:
		d.phase = CubeDirector.Phase.PLAN
		_run(s, 0.3)
		var at := w[0].ground_pos
		_run(s, 3.0)
		t.check(w[0].ground_pos.distance_to(at) < 0.01, "a walker stands still in Plan")
		d.phase = CubeDirector.Phase.FIGHT
		_run(s, 40.0)
		t.check(d.believers.chanting() == 8, "and goes on when the Fight does")
	CD._done(s)


## Seals the court (four strips just outside it) so no gate has a road to a seat.
static func _seal(d: CubeDirector) -> void:
	var c := d.maze.court().grow(0.6)
	var w := 1.0
	for r in [Rect2(c.position.x - w, c.position.y - w, c.size.x + 2.0 * w, w), Rect2(c.position.x - w, c.end.y, c.size.x + 2.0 * w, w),
			Rect2(c.position.x - w, c.position.y, w, c.size.y), Rect2(c.end.x, c.position.y, w, c.size.y)]:
		d._grid.stamp(r, true)


## No road to the seat: nobody is sent and the reserve is kept; a walker whose road is cut leaves after stuck_seconds and is refunded (§6.1).
static func _cut_off(t) -> void:
	var s := CD._world()
	var d: CubeDirector = s.d
	d.quiet = true
	d.begin()
	var seats := d.maze.seats()
	var reach: bool = d._grid.reaches(d.maze.believer_gates()[0], seats[0])
	t.check(reach, "the gates have a road to the seats before the cut")
	_seal(d)
	t.check(not d._grid.reaches(d.maze.believer_gates()[0], seats[0]) and not d._grid.reaches(d.maze.believer_gates()[1], seats[0]), "the forced cut: no gate reaches a seat")
	d.believers.seated()[0].die(&"smite")
	_run(s, 14.0)
	t.check(d.believers.walkers().is_empty() and d.believers.reserve == 16 and d.believers.chanting() == 7, "cut off: no spawn, the reserve is unchanged")
	CD._done(s)
	s = CD._world()
	d = s.d
	d.quiet = true
	d.begin()
	d.believers.seated()[0].die(&"smite")
	_run(s, 10.3)
	var w := d.believers.walkers()
	t.check(w.size() == 1 and d.believers.reserve == 15, "a walker is on his way")
	var walker: Person = w[0] if w.size() == 1 else null
	_seal(d)
	_run(s, 7.0)
	t.check(d.believers.walkers().size() == 1 and d.believers.reserve == 15, "his road cut, he waits (not yet stuck_seconds)")
	_run(s, 2.0)
	t.check(d.believers.walkers().is_empty() and d.believers.reserve == 16 and walker != null and not walker.is_alive(), "after 8 s he leaves, his seat is free and the reserve refunded")
	t.check(d.believers.chanting() == 7, "the ring is a believer short, nothing else changed")
	CD._done(s)


## Director and believers hold no cycle: dropped, the director frees.
static func _freed(t) -> void:
	var s := CD._world()
	var ref: WeakRef = weakref(s.d)
	CD._done(s)
	s.clear()
	t.check(ref.get_ref() == null, "the director frees once the world lets go (no RefCounted cycle)")


## The Believer Gate switch: free in Plan, 3 Might in the Fight, refused without enough Might and (R15) without a gauge.
static func _switch(t) -> void:
	var s := CD._world()
	var d: CubeDirector = s.d
	var rules: Rules = s.rules
	d.quiet = true
	rules.might = MightPool.make(6)  # a level-10 Tier 1 god holds 6
	t.check(d.believers.open_gate == 0 and d.set_open_gate(1) == "" and d.believers.open_gate == 1 and rules.might.value == 6.0, "in Plan the switch is free")
	if d._art != null:
		t.check(d._art.get_node("believer1").on and not d._art.get_node("believer0").on, "the art shows the open gate")
	d.begin()
	t.check(d.set_open_gate(0) == "" and d.believers.open_gate == 0 and rules.might.value == 3.0, "a god at 6 Might switches in the Fight and is left with 3")
	rules.might.value = 2.0
	t.check(d.set_open_gate(1) == CubeDirector.NO_MIGHT and d.believers.open_gate == 0 and rules.might.value == 2.0, "with 2 Might: NO_MIGHT, nothing changes")
	t.check((s.banners as Array[String])[-1] == CubeDirector.NO_MIGHT, "and a banner says so")
	t.check(d.set_open_gate(0) == "" and rules.might.value == 2.0, "the open gate again is free")
	rules.might = null
	t.check(d.set_open_gate(1) == CubeDirector.GATE_DRAFT and d.believers.open_gate == 0, "no gauge (draft mode): refused in the Fight (R15)")
	d.phase = CubeDirector.Phase.PLAN
	t.check(d.set_open_gate(1) == "" and d.believers.open_gate == 1, "and free in Plan")
	# The replacement uses the open gate.
	d.phase = CubeDirector.Phase.FIGHT
	d.believers.seated()[0].die(&"smite")
	_run(s, 10.3)
	var w := d.believers.walkers()
	t.check(w.size() == 1 and w[0].ground_pos.distance_to(d.maze.believer_gates()[1]) < 3.0, "the walker came in at the gate that was open")
	CD._done(s)


## Believers came to chant: a cast's fright does not move them; the god's own damage still kills them.
static func _fearless(t) -> void:
	var s := CD._world()
	var d: CubeDirector = s.d
	d.quiet = true
	d.begin()
	var p := d.believers.seated()[0]
	_run(s, 1.0)  # he settles on his seat's cell
	var at := p.ground_pos
	p.panic(at + Vector2(0.6, 0.0), 6.0, &"smite")
	_run(s, 3.0)
	t.check(p.is_alive() and p.ground_pos.distance_to(at) < 0.05 and d.believers.seated().has(p), "a seated believer stays seated through a panic")
	t.check(d.busy(p) and not d.busy(null), "the director holds them (no errand takes them)")
	p.die(&"smite")
	_run(s, 0.2)
	t.check(not p.is_alive() and d.believers.chanting() == 7, "a damage power still kills him")
	CD._done(s)


## The director's lines reach the HUD as rows (R7): always shown (collapsed too), the growth as a bar; every other director adds none.
static func _hud(t) -> void:
	var s := CD._world()
	var d: CubeDirector = s.d
	var rules: Rules = s.rules
	t.check(MissionDirector.new().hud_rows().is_empty(), "the hook is neutral: no rows by default")
	var hud := Hud.new().setup(rules, s.crowd, s.town, null)
	var rows := hud.objective_rows()
	var texts: Array = rows.map(func(r: Array) -> String: return r[0])
	t.check(texts.has("DAWN 6:00") and texts.has("SAPLING 0%") and texts.has("GATE STONES 4/4") and texts.has("BELIEVERS IN RESERVE 16"), "the HUD's rows carry the lines: %s" % [texts])
	t.check(rows[0][0] == CubeDirector.PLANNING, "the objective's row comes first")
	hud.details = false
	t.check(hud.rows_shown().size() == 6, "collapsed, the lines still show (%d rows)" % hud.rows_shown().size())
	t.near(Hud.bar_fraction("SAPLING 12%"), 0.12, 0.0001, "the growth line is a bar")
	t.check(Hud.bar_fraction("DAWN 6:00") == -1.0 and Hud.bar_fraction("Destroy the Royal Citadel - 60% left") == -1.0 and Hud.bar_fraction("BELIEVERS IN RESERVE 12") == -1.0, "other lines are no bars")
	hud.free()
	CD._done(s)


## Advances `seconds` of the night: the rules (the director steps in them) and every person, DT at a time. `each` runs after every step.
static func _run(s: Dictionary, seconds: float, each := Callable()) -> void:
	var rules: Rules = s.rules
	var crowd: Crowd = s.crowd
	var n := int(roundf(seconds / DT)) if seconds >= 1.0 else int(roundf(seconds / 0.05))
	var dt := seconds / float(n) if n > 0 else DT
	for i in n:
		if rules.finished:
			return
		rules.advance(dt)
		crowd.step_people(dt)
		if each.is_valid():
			each.call()
