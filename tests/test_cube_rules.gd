extends RefCounted
## The higher Awakens' shared seam (Task 4): CubeRule's hooks on CubeDirector and CubeParty, marchers waiting behind a seal, a power's seal
## cut to the chamber's `seal_life`, and the words that change from chamber to chamber. The Sapling has none of it.

const Rig := preload("res://tests/cube_rig.gd")
const CP := preload("res://tests/test_cube_party.gd")
const FxStage := preload("res://tests/fx_stage.gd")
const BenchProf := preload("res://src/core/bench_prof.gd")


## A rule that writes down every call and does what it is told.
class Recorder extends CubeRule:
	var log: Array[String] = []
	## One {"id", "kind", "soldier", "role", "group"} a spawn.
	var spawns: Array[Dictionary] = []
	var steps := 0
	var held := 0
	var stop := ""
	var held_stone := -1

	func begin_wave() -> void:
		log.append("begin")

	func on_spawn(p: Person, kind: StringName, party: CubeParty) -> void:
		log.append("spawn")
		spawns.append({"id": p.get_instance_id(), "kind": kind, "soldier": p.soldier, "group": party.group,
			"role": party._role_of(p) if party.is_member(p) else -2})

	func step(_dt: float) -> void:
		steps += 1

	func order(p: Person, _party: CubeParty, _force: bool) -> bool:
		return p.get_instance_id() == held

	func end_wave() -> void:
		log.append("end")

	func stops_growth() -> String:
		return stop

	func tags() -> Array[MapTag]:
		var out: Array[MapTag] = [MapTag.place(Vector2(1, 2), Color.WHITE, "REC TAG")]
		return out

	func gate_note(i: int) -> String:
		return " REC" if i == 1 else ""

	func hud_lines() -> PackedStringArray:
		return PackedStringArray(["REC LINE 5%"])

	func strip_rows() -> Array[Dictionary]:
		var out: Array[Dictionary] = [{"in": 3.0, "label": "Rec row"}]
		return out

	func holds_stone(i: int) -> bool:
		return i == held_stone

	func wave_words() -> String:
		return "REC WORDS"

	func teardown() -> void:
		log.append("teardown")


static func run(t) -> void:
	_neutral(t)
	_factory(t)
	_seam(t)
	_seal_waits(t)
	_cut_off_leaves(t)
	_dead_ends(t)
	_seal_life(t)
	_words(t)
	_chant(t)
	City.use(&"aldermere")


static func _neutral(t) -> void:
	var s := Rig.world("cube_t1")
	var d: CubeDirector = s.d
	var banners: Array[String] = s.banners
	var plan := "PLAN - RAISE GATE STONES (1-7), THEN PRESS ENTER"
	t.check(d.rules_on.is_empty() and d.rule(&"bearer") == null, "The Sapling has no rule")
	t.check(d.plan_banner() == plan and banners.has(plan), "the Sapling's Plan banner is today's")
	var lines := d.hud_lines()
	t.check(lines.size() >= 5 and lines[0] == "DAWN 6:00" and lines[1] == "SAPLING 0%" and lines[2] == "GATE STONES 4/4"
		and lines[3] == "BELIEVERS IN RESERVE 16" and lines[4] == d.next_line(), "today's HUD lines: %s" % [lines])
	var labels := d.tags().map(func(g: MapTag) -> String: return g.label)
	t.check(labels.has("SAPLING") and ["1", "2", "3", "4", "5", "6", "7"].all(func(n: String) -> bool: return labels.has(n)), "today's tags: %s" % [labels])
	var tour := d.tour()
	t.check(tour.size() == 4 and tour[0][1] == "The Sapling. Your believers chant round it and it grows. Ripen it before dawn."
		and tour[2][1] == "Halcyon's parties walk in from both ends, one group behind another. Raise gate stones to lengthen their road.", "today's tour")
	t.check(d.strip_rows().is_empty() and d.not_growing() in [CubeDirector.WHY_NONE, ""], "nothing else stops it")
	t.check(d.seal_life(180.0) == 180.0, "and a seal keeps its own time")
	Rig.done(s)


static func _factory(t) -> void:
	var s := Rig.world("cube_t4")
	var d: CubeDirector = s.d
	t.check(d.rules_on.size() == 3 and d.rules_on[0] is CubeBearer and d.rules_on[1] is CubeBreaker and d.rules_on[2] is CubeGaze, "one rule an id, in order")
	t.check(d.rule(&"bearer") == d.rules_on[0] and d.rule(&"breaker") == d.rules_on[1] and d.rule(&"gaze") == d.rules_on[2] and d.rule(&"x") == null, "found by id")
	t.check(d.rules_on.all(func(r: CubeRule) -> bool: return r._d == d), "each knows its night")
	var base := CubeRule.new().setup(d)
	t.check(base.stops_growth() == "" and base.tags().is_empty() and base.gate_note(0) == "" and base.hud_lines().is_empty()
		and base.strip_rows().is_empty() and not base.holds_stone(0) and base.wave_words() == "" and not base.order(null, null, false), "the base rule is neutral")
	Rig.done(s)


static func _seam(t) -> void:
	var s := Rig.world("cube_t2")
	var d: CubeDirector = s.d
	var banners: Array[String] = s.banners
	var rec := Recorder.new()
	rec.setup(d)
	d.rules_on.append(rec)
	Rig.wave(s, [{"entrance": 0, "soldiers": 3, "bearer": true, "breaker": false}, {"entrance": 2, "soldiers": 3, "after": 2.0, "bearer": false, "breaker": true},
		{"entrance": 1, "soldiers": 3, "after": 4.0, "bearer": true, "breaker": true}])
	t.check(d.tags().any(func(g: MapTag) -> bool: return g.label == "REC TAG"), "a rule's tags are shown")
	t.check(d.tags().any(func(g: MapTag) -> bool: return g.label == "2 REC"), "its note follows the slot's label")
	t.check(d.hud_lines().has("REC LINE 5%"), "its line is on the HUD")
	t.check(d.strip_rows().any(func(r: Dictionary) -> bool: return r.label == "Rec row"), "its row is on the strip")
	var free := d.stones_free()
	rec.held_stone = 0
	t.check(d.stones_free() == free - 1, "a held stone is not free")
	rec.held_stone = -1
	Rig.step(s, 1.0)
	t.check(rec.steps == 0 and rec.log.is_empty(), "no step and no wave in Plan")
	d.begin()
	t.check(rec.log.size() == 2 and rec.log[0] == "begin" and rec.log[1] == "spawn", "the wave begins before its first man: %s" % [rec.log])
	t.check(banners.has("REC WORDS") and banners.find("REC WORDS") > banners.find(CubeDirector.WAVE_BANNER % [1, 3, 9]), "its words follow the wave's banner")
	Rig.step(s, 7.0)
	t.check(rec.steps > 60, "stepped through the Fight (%d)" % rec.steps)
	t.check(rec.spawns.size() == 12, "on_spawn for every person (%d)" % rec.spawns.size())
	var want := [[&"bearer"], [&"breaker"], [&"bearer", &"breaker"]]
	for g in 3:
		var men := rec.spawns.filter(func(v: Dictionary) -> bool: return v.group == g and v.soldier)
		var ring := men.filter(func(v: Dictionary) -> bool: return v.role == CubeParty.Role.RING)
		var kinds := ring.map(func(v: Dictionary) -> StringName: return v.kind)
		kinds.resize(want[g].size())
		t.check(kinds == want[g], "group %d: the ring's first are %s (%s)" % [g, want[g], kinds])
		t.check(men.filter(func(v: Dictionary) -> bool: return v.kind != &"").size() == want[g].size(), "and no other soldier has a kind")
	t.check(rec.spawns.filter(func(v: Dictionary) -> bool: return not v.soldier).all(func(v: Dictionary) -> bool: return v.kind == &""), "the inquisitors have none")
	# The growth stops on a rule's word, the stone's first.
	rec.stop = "A RULE STOPS IT"
	var value := d.growth.value
	Rig.step(s, 3.0)
	t.check(d.believers.chanting() > 0 and d.growth.value == value and d.not_growing() == "A RULE STOPS IT", "a rule's word stops the tree")
	d._force_lit(true)
	t.check(d.not_growing() == CubeDirector.WHY_LIT, "the stone's reason comes first")
	d._force_lit(false)
	rec.stop = ""
	Rig.step(s, 1.0)
	t.check(d.growth.value > value, "and it grows again")
	# Kill the wave: end_wave once, and the words are not said twice.
	var dead := Rig.until(s, 60.0, func() -> bool:
		for p in d.marchers():
			p.die(&"smite")
		return d.phase == CubeDirector.Phase.PLAN)
	t.check(dead >= 0.0 and rec.log.count("begin") == 1 and rec.log.count("end") == 1, "one begin, one end (%s)" % [rec.log.filter(func(w: String) -> bool: return w != "spawn")])
	var steps := rec.steps
	Rig.step(s, 1.0)
	t.check(rec.steps == steps, "no step in the next Plan")
	d.begin()
	t.check(banners.count("REC WORDS") == 1 and rec.log.count("begin") == 2, "the words are said the first time only")
	# A soldier a rule orders is not the party's to move.
	Rig.done(s)
	t.check(rec.log.count("teardown") == 1, "teardown reaches the rule")
	var s2 := Rig.world("cube_t2")
	var d2: CubeDirector = s2.d
	d2.lone = true
	var rec2 := Recorder.new()
	rec2.setup(d2)
	d2.rules_on.append(rec2)
	Rig.wave(s2, [{"entrance": 0, "soldiers": 3, "bearer": true}])
	d2.begin()
	var party := d2.party()
	Rig.step(s2, 0.05)
	var at := {}
	for p in party.soldiers:
		at[p.get_instance_id()] = p.ground_pos
	rec2.held = party.soldiers[0].get_instance_id()
	# The orders given at the spawn keep him where he came in.
	Rig.step(s2, 3.0)
	for p in party.soldiers:
		if not at.has(p.get_instance_id()):
			at[p.get_instance_id()] = p.anchor
	t.check(party.soldiers[0].ground_pos.distance_to(at[rec2.held]) < 1.5, "the rule's man stays where he was put")
	t.check(party.soldiers[1].ground_pos.distance_to(at[party.soldiers[1].get_instance_id()]) > 1.5, "the others march")
	Rig.done(s2)


## A power's wall across the only way in: the higher chambers' party waits for it, The Sapling's gives up.
static func _seal_waits(t) -> void:
	for id: String in ["cube_t2", "cube_t1"]:
		var s := Rig.world(id)
		var d: CubeDirector = s.d
		d.lone = true
		var grid: WalkGrid = s.grid
		d.begin()
		var party := d.party()
		Rig.step(s, 3.2)
		var at := d.maze.entrance_spawns()[0] + Vector2(7.0, 0.0)
		var cells := CP._seal(grid, Rect2(at - Vector2.ONE * 2.0, Vector2.ONE * 4.0), true)
		t.check(not cells.is_empty() and not grid.reaches(d.maze.entrance_spawns()[0], d.maze.tree_at()), "%s: the way in is sealed" % id)
		var n := party.members().size()
		Rig.step(s, ThornwallFx.THORN_TIME - 1.0)
		if id == "cube_t1":
			t.check(party.members().size() < n or party.soldiers.any(func(p: Person) -> bool: return party._role_of(p) == CubeParty.Role.RETREAT),
				"cube_t1: the Sapling's marchers still give up (%d of %d)" % [party.members().size(), n])
		else:
			t.check(party.members().size() == n and party.inquisitor_here() and party.soldiers.all(func(p: Person) -> bool: return party._role_of(p) != CubeParty.Role.RETREAT),
				"cube_t2: nobody has left or turned back at 24 s (%d of %d)" % [party.members().size(), n])
			Rig.step(s, 1.0)
			var still := CP._spots(party)
			CP._seal(grid, Rect2(), false, cells)
			Rig.step(s, 1.0)
			var free := CP._spots(party)
			var every := free.size() == still.size()
			for i in mini(free.size(), still.size()):
				every = every and (still[i] as Vector2).distance_to(free[i]) > 0.3
			t.check(every, "cube_t2: every member moves within 1 s of the opening")
		Rig.done(s)
	_shut_in_fright(t)


## Walls of a power on both sides of the inquisitor and then a fright: no door answers, but the maze still has a road from where he stands, so
## he waits as the others behind a seal do, and marches on when the walls end. The Sapling's inquisitor is gone as before.
static func _shut_in_fright(t) -> void:
	for id: String in ["cube_t2", "cube_t1"]:
		var s := Rig.world(id)
		var d: CubeDirector = s.d
		d.lone = true
		var grid: WalkGrid = s.grid
		d.begin()
		var party := d.party()
		Rig.step(s, 3.2)
		var inq := party.inquisitor
		var at := d.maze.entrance_spawns()[0] + Vector2(7.0, 0.0)
		inq.ground_pos = at
		var cells := CP._seal(grid, Rect2(at + Vector2(-5.0, -2.0), Vector2.ONE * 4.0), true)
		cells.append_array(CP._seal(grid, Rect2(at + Vector2(1.0, -2.0), Vector2.ONE * 4.0), true))
		t.check(d.nearest_entrance(inq.ground_pos) == Vector2.INF, "%s: walls on both sides of him, no door answers" % id)
		inq.panic(inq.ground_pos + Vector2(0.3, 0.0), 1.0, &"", true, false)
		t.check(inq.mind == Person.Mind.PANIC, "%s: and he takes fright" % id)
		Rig.step(s, 0.2)
		if id == "cube_t1":
			t.check(not party.inquisitor_here(), "cube_t1: the Sapling's frightened inquisitor is gone")
		else:
			t.check(party.inquisitor_here(), "cube_t2: he is still there")
			Rig.step(s, 12.0)
			t.check(party.inquisitor_here() and inq.mind != Person.Mind.PANIC, "cube_t2: his fright has run out and he waits (mind %d)" % inq.mind)
			if party.inquisitor_here():
				CP._seal(grid, Rect2(), false, cells)
				var from := inq.ground_pos.distance_to(d.maze.stone_at())
				Rig.step(s, 4.0)
				t.check(inq.mind == Person.Mind.DUTY and inq.ground_pos.distance_to(d.maze.stone_at()) < from - 1.0,
					"cube_t2: the walls end and he marches on (mind %d, %.1f nearer)" % [inq.mind, from - inq.ground_pos.distance_to(d.maze.stone_at())])
		Rig.done(s)


## A man in a pocket of the grid waits while the maze itself has a road from where he stands, and leaves once its gate cells have cut that
## road: only the maze's own walls and gates send a man home.
static func _cut_off_leaves(t) -> void:
	var s := Rig.world("cube_t2")
	var d: CubeDirector = s.d
	var grid: WalkGrid = s.grid
	d.lone = true
	d.begin()
	var party := d.party()
	Rig.step(s, 3.2)
	# A set of gates the maze cannot reach the court through, from an entrance or a Believer Gate (the layout refuses such a set).
	var spots: Array[Vector2] = d.maze.believer_gates().duplicate()
	for c in d.maze.entrance_cells():
		spots.append(d.maze._cell_centre(c))  # (not the spawn itself: a man there is out)
	var cut: Array[int] = []
	var at := Vector2.INF
	for mask in 1 << d.maze.slots().size():
		var set: Array[bool] = []
		for i in d.maze.slots().size():
			set.append(mask & (1 << i) != 0)
		var raised := range(set.size()).filter(func(i: int) -> bool: return set[i])
		for g in spots:
			if not d.maze.road_to_court(g, raised):
				at = g
				cut.assign(raised)
				break
		if at != Vector2.INF:
			break
	t.check(at != Vector2.INF and d.maze.road_to_court(at, []), "some gates cut a spot off the court (%s)" % [cut])
	if at == Vector2.INF:
		Rig.done(s)
		return
	grid.stamp(Rect2(at - Vector2.ONE * 3.0, Vector2.ONE * 6.0), true)
	grid.stamp(Rect2(at - Vector2.ONE * 0.6, Vector2.ONE * 1.2), false)
	var victim: Person = party.soldiers[2]
	victim.ground_pos = at
	Rig.step(s, 12.0)
	t.check(party.members().has(victim) and d.nearest_entrance(at) == Vector2.INF, "walled in by a power's cells alone, he waits")
	for i in cut:
		d.raised[i] = true
		d._stamp(i, true)
	grid.stamp(Rect2(at - Vector2.ONE * 0.6, Vector2.ONE * 1.2), false)
	victim.ground_pos = at
	var gone := Rig.until(s, 12.0, func() -> bool: return not party.members().has(victim))
	t.check(gone >= 0.0 and gone <= 9.0, "cut off by gate cells too, he leaves within 9 s (%.1f)" % gone)
	for p in party.members():
		p.die(&"smite")
	t.check(Rig.until(s, 5.0, func() -> bool: return d.phase == CubeDirector.Phase.PLAN) >= 0.0, "and the wave ends")
	Rig.done(s)


static func _seal_life(t) -> void:
	var s := Rig.world("cube_t2", PackedStringArray(["windfall"]))
	var d: CubeDirector = s.d
	var grid: WalkGrid = s.grid
	t.check(d.seal_life(180.0) == 60.0 and d.seal_life(25.0) == 25.0, "a seal stands 60 s at most in the Young Tree")
	var bf := FxStage.make(7)
	var ctx := bf.ctx
	ctx.env = s.env
	ctx.field = s.field
	ctx.crowd = s.crowd
	ctx.rules = s.rules
	d.begin()
	var at := d.maze.entrance_spawns()[0] + Vector2(7.0, 0.0)
	var fx: WindfallFx = FxTimeline.cast(load("res://src/fx/control/windfall.gd"), ctx, at, {"dir": Vector2(0, 1)})
	fx._process(WindfallFx.T_DROP + 0.1)
	t.check(fx.standing() and not fx.piles.is_empty() and not grid.walkable(fx.piles[0].center()), "Windfall's heap bars the corridor")
	var piles := fx.piles.duplicate()
	var env: EnvironmentField = s.env
	fx._process(58.0)
	t.check(piles.any(func(p: Variant) -> bool: return is_instance_valid(p) and env.structures().has(p)), "it still lies at 59 s")
	fx._process(2.1)
	t.check(not fx.standing() and not piles.any(func(p: Variant) -> bool: return is_instance_valid(p) and env.structures().has(p)), "and is gone at 61 s")
	fx.free()
	Rig.done(s)
	FxStage.drop(bf)


static func _words(t) -> void:
	var s := Rig.world("cube_t3")
	var d: CubeDirector = s.d
	var rules: Rules = s.rules
	var banners: Array[String] = s.banners
	t.check(d.plan_banner() == "PLAN - RAISE GATE STONES (1-9), THEN PRESS ENTER" and banners.has(d.plan_banner()), "the Elder Tree's Plan names keys 1-9")
	t.check(d.next_line() == "NEXT: 4 GROUPS, 12 SOLDIERS FROM THE WEST AND NORTH", d.next_line())
	t.check(d.tags().any(func(g: MapTag) -> bool: return g.label == "ELDER TREE"), "the tree's tag")
	t.check((d.tour()[0][1] as String).begins_with("The Elder Tree."), "the tour names it")
	t.check((d.tour()[2][1] as String).begins_with("Halcyon's parties walk in from three sides"), "and its three doors")
	var goal := CubeObjective.new()
	goal.check(rules)
	t.check(goal.label == "Grow the Elder Tree", "the objective: %s" % goal.label)
	var layer := CubeLayer.new()
	layer.director = d
	var on: Array[bool] = []
	for key: int in [KEY_8, KEY_9]:
		var e := InputEventKey.new()
		e.physical_keycode = key
		e.pressed = true
		var i := 7 if key == KEY_8 else 8
		var legal := d.maze.reaches_with([i])
		t.check(layer.handle(e) and legal and d.raised[i], "key %d raises slot %d" % [i + 1, i])
		t.check(layer.handle(e) and not d.raised[i], "and lowers it")
	layer.free()
	Rig.done(s)


static func _chant(t) -> void:
	t.near(CubeChant.round_at(0, 20.0, 12) - CubeChant.round_at(1, 20.0, 12), 8.0 / 12.0, 0.0001, "12 seats: neighbours bow 8/12 s apart")
	t.near(CubeChant.round_at(0, 20.0) - CubeChant.round_at(1, 20.0), 1.0, 0.0001, "8 seats: 1 s, as today")


## A wave behind a seal looks for its road once: the grid remembers the part it could not get out of until the grid changes, so the men's
## repeated asks cost no search. It changes nothing anyone does: the same night with the memory off puts every man on the same spot, on every
## step, through the seal and after it.
static func _dead_ends(t) -> void:
	var with_memory := _sealed_night(true)
	var without := _sealed_night(false)
	t.check(int(with_memory.cut) == 24, "the whole wave is sealed off the tree (%d of 24)" % with_memory.cut)
	# (the few left with the memory are roads that exist: a replacement believer walking in)
	t.check(int(with_memory.searches) <= 48 and int(without.searches) > 400,
		"6 s sealed: %d searches with the memory, %d without" % [with_memory.searches, without.searches])
	t.check(with_memory.spots == without.spots, "every man walks, stops and starts on the same step either way")
	t.check(with_memory.moved == 24, "once the seal ends every man walks (%d of 24)" % with_memory.moved)


## cube_t4's largest wave, sealed off the tree from 4 s to 12 s, then let go for 3 s.
static func _sealed_night(memory: bool) -> Dictionary:
	var s := Rig.world("cube_t4")
	var d: CubeDirector = s.d
	var grid: WalkGrid = s.grid
	if not memory:
		grid.remember_dead_ends = false
	d.bench()
	var spots := []
	var note := func() -> void: spots.append(d.marchers().map(func(p: Person) -> Vector2: return p.ground_pos))
	Rig.step(s, 4.0, note)
	var tree := d.maze.tree_at()
	var half := d.maze.court().size.x / 2.0
	var cells: Array = []
	for side: Rect2 in [Rect2(-half - 1.5, -half - 1.5, 2.0 * half + 3.0, 1.5), Rect2(-half - 1.5, half, 2.0 * half + 3.0, 1.5),
			Rect2(-half - 1.5, -half, 1.5, 2.0 * half), Rect2(half, -half, 1.5, 2.0 * half)]:
		cells.append_array(CP._seal(grid, Rect2(tree + side.position, side.size), true))
	var cut := d.marchers().filter(func(p: Person) -> bool: return not grid.reaches(p.ground_pos, tree)).size()
	Rig.step(s, 2.0, note)
	BenchProf.reset()
	BenchProf.on = true
	Rig.step(s, 6.0, note)
	BenchProf.on = false
	var searches := int(BenchProf._count.get(&"path_calls", 0))
	BenchProf.reset()
	var held: Array = d.marchers().map(func(p: Person) -> Vector2: return p.ground_pos)
	CP._seal(grid, Rect2(), false, cells)
	Rig.step(s, 3.0, note)
	var free := d.marchers()
	var moved := 0
	for i in mini(free.size(), held.size()):
		if free[i].ground_pos.distance_to(held[i]) > 0.3:
			moved += 1
	Rig.done(s)
	return {"cut": cut, "searches": searches, "spots": spots, "moved": moved}
