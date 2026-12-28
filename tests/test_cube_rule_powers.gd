extends RefCounted
## The Cube's rules for the higher powers (higher Awakens Task 15). _walls_stand: all 48 keys of Tiers 1 to 4, cast across a maze wall and across
## a raised gate in The Ancient Tree: every wall and gate cell stays solid, and 75 s on (every seal has fallen) each road between two doors is as it
## was. Beside it the rules the audits' files do not pin: Skylift's heap is a seal, lowering a gate opens no cell a power's structure stands on, and
## the bots' staged body is never a retreating breaker. The keys that misbehaved have their own cases, with controls, in test_cube_tier*_audit.

const RIG := preload("res://tests/cube_rig.gd")
const FxStage := preload("res://tests/fx_stage.gd")
const FreedLog := preload("res://tests/freed_log.gd")
const CUBE_KIT := preload("res://tools/dev/routes/cube_kit.gd")
const STEP := 0.1
## Past every seal (the chamber's seal_life and the time a cast takes to lay it).
const SETTLE := 75.0
## Keys laid on a body.
const BODY_KEYS := ["raise", "walker", "gravecall"]


static func run(t) -> void:
	GodTree.dev_fill = true
	_walls_stand(t)
	_nothing_to_mark(t)
	_heap_is_a_seal(t)
	_mound_is_no_seal(t)
	_gate_under_a_structure(t)
	_structure_ends_over_a_gate(t)
	_pit_closes_over_freed_rubble(t)
	_retreating_breaker(t)
	GodTree.dev_fill = false
	Person.frame_no = -1
	City.use(&"aldermere")


static func _keys() -> Array[String]:
	var out: Array[String] = []
	for type: String in GodTree.RING:
		for key in GodTree.keys_for(type, 4):
			out.append(String(key))
	return out


## The Ancient Tree with the west door's gates raised and one party (bearer, no breaker: nothing but the cast may open a gate) 3 s in.
static func _world(key: String) -> Dictionary:
	var s := RIG.world("cube_t4", PackedStringArray([key]))
	var d: CubeDirector = s.d
	var bf := FxStage.make(7)
	var ctx := bf.ctx
	ctx.env = s.env
	ctx.field = s.field
	ctx.crowd = s.crowd
	ctx.rules = s.rules
	ctx.field.bounds = City.current().map()
	(s.crowd as Crowd).night_mission = true
	s["bf"] = bf
	var rules: Rules = s.rules
	rules.free_play = true
	rules.caster = func(sc: GDScript, g: Vector2, e: Dictionary) -> FxTimeline:
		return FxTimeline.cast(sc, ctx, g, e)
	RIG.wave(s, [{"entrance": 0, "soldiers": 3, "bearer": true, "breaker": false}] as Array[Dictionary])
	d.lone = true
	for g: int in CUBE_KIT.plan_gates("cube_t4", [0]):
		d.toggle_gate(g)
	d.begin()
	RIG.step(s, 3.0)
	return s


static func _done(s: Dictionary) -> void:
	RIG.done(s)
	FxStage.drop(s.bf)


## Steps the night, the effect and whatever it leaves that runs on frames; `each` after each step.
static func _play(s: Dictionary, fx: FxTimeline, seconds: float, each := Callable()) -> void:
	var rules: Rules = s.rules
	var crowd: Crowd = s.crowd
	var bf: Battlefield = s.bf
	for i in int(roundf(seconds / STEP)):
		Person.frame_no += 1
		rules.time_left = (s.d as CubeDirector).chamber.dawn  # no dawn while the seals are watched
		rules.advance(STEP)
		crowd.step_people(STEP)
		if is_instance_valid(fx) and not fx.finished:
			fx._process(STEP)
		for layer: Node in [bf.ctx.ground, bf.ctx.world]:
			for n in layer.get_children():
				if n is SolarisPit and not n.is_queued_for_deletion():
					(n as SolarisPit).advance(STEP)
		if each.is_valid():
			each.call()


## Solid cell centres under `rects`.
static func _solid_cells(grid: WalkGrid, rects: Array[Rect2]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for r in rects:
		var y := r.position.y + WalkGrid.CELL * 0.5
		while y < r.end.y:
			var x := r.position.x + WalkGrid.CELL * 0.5
			while x < r.end.x:
				if not grid.walkable(Vector2(x, y)):
					out.append(Vector2(x, y))
				x += WalkGrid.CELL
			y += WalkGrid.CELL
	return out


## The cell centres inside `rect`.
static func _cell_centres(rect: Rect2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var y := ceilf((rect.position.y - WalkGrid.CELL * 0.5) / WalkGrid.CELL) * WalkGrid.CELL + WalkGrid.CELL * 0.5
	while y < rect.end.y:
		var x := ceilf((rect.position.x - WalkGrid.CELL * 0.5) / WalkGrid.CELL) * WalkGrid.CELL + WalkGrid.CELL * 0.5
		while x < rect.end.x:
			out.append(Vector2(x, y))
			x += WalkGrid.CELL
		y += WalkGrid.CELL
	return out


## Each pair of doors' road, as its waypoints.
static func _roads(s: Dictionary) -> Array:
	var d: CubeDirector = s.d
	var spawns := d.maze.entrance_spawns()
	var out := []
	for a in spawns.size():
		for b in range(a + 1, spawns.size()):
			out.append((s.grid as WalkGrid).path(spawns[a], spawns[b]))
	return out


## The second click, drag or lane across the obstacle, as the probe gives them.
static func _extra(key: String, from: Vector2, to: Vector2) -> Dictionary:
	var dir := (to - from).normalized()
	var out := {}
	match key:
		"windfall":
			out = {"dir": Vector2(-dir.y, dir.x)}
		"mirror":
			out = {"dir": dir, "length": 4.0, "to": to}
		"erase", "eminent", "tsunami", "skylift", "whisper", "walker", "gravecall", "sanctuary", "bound":
			out = {"dir": dir, "to": to}
	var modes: Array = PowerBook.get_power(key).get("modes", [])
	if not modes.is_empty():
		out["mode"] = String(modes[0].key)
	return out


## One cast of `key` at one side of the obstacle `rect` toward the other, with the party standing round it. "" when all held.
static func _across(key: String, gate: bool, cast: Array) -> String:
	var s := _world(key)
	var d: CubeDirector = s.d
	var grid: WalkGrid = s.grid
	var raised: int = d.raised.find(true)
	var rect: Rect2 = d.maze.slots()[raised].rect
	if not gate:
		for w: Rect2 in d.maze.walls():
			if w.get_center().length() < rect.get_center().length() or rect == d.maze.slots()[raised].rect:
				var side := Vector2(1.5, 0) if w.size.x < w.size.y else Vector2(0, 1.5)
				if grid.walkable(w.get_center() - side) and grid.walkable(w.get_center() + side):
					rect = w
	var across := Vector2(1, 0) if rect.size.x < rect.size.y else Vector2(0, 1)
	var from := grid.nearest_walkable(rect.get_center() - across * 1.5)
	var to := grid.nearest_walkable(rect.get_center() + across * 1.5)
	var rects: Array[Rect2] = d.maze.walls().duplicate()
	for g in d.raised.size():
		if d.raised[g]:
			rects.append(d.maze.slots()[g].rect)
	var cells := _solid_cells(grid, rects)
	var roads := _roads(s)
	var send := (s.crowd as Crowd).send_rule
	(s.crowd as Crowd).send_rule = Callable()  # staging, as the probe gathers a party round a spot
	var i := 0
	for p: Person in d.party().members():
		p.fold(grid.nearest_walkable(from + Vector2.from_angle(TAU * float(i) / 4.0) * 0.5, 4))
		i += 1
	(s.crowd as Crowd).send_rule = send
	if BODY_KEYS.has(key):
		var body := CUBE_KIT.body_pick(d, from)
		body.ground_pos = from
		(s.field as EnemyField).kill(body, &"mob")
		_play(s, null, STEP)
	var extra := _extra(key, from, to)
	var at := from
	if key == "bound":  # laid on two people
		var men := d.party().members()
		at = men[0].ground_pos
		extra["to"] = men[1].ground_pos
	var fx: FxTimeline = (s.rules as Rules).cast(0, at, extra)
	if fx != null:
		cast.append(key)
	var open := [0]
	_play(s, fx, SETTLE, func() -> void:
		var n := 0
		for c in cells:
			n += int(grid.walkable(c))
		open[0] = maxi(open[0], n))
	var words := ""
	if open[0] > 0:
		words += "%s opens %d cells; " % [key, open[0]]
	if _roads(s) != roads:
		words += "%s leaves a road between doors changed %d s on; " % [key, int(SETTLE)]
	_done(s)
	return words


static func _walls_stand(t) -> void:
	var keys := _keys()
	t.check(keys.size() == 48, "the six types' Tiers 1 to 4 give 48 keys (%d)" % keys.size())
	for gate in [false, true]:
		var cast := []
		var words := ""
		for key in keys:
			words += _across(key, gate, cast)
		t.check(words == "", "cast across a %s: %s" % ["raised gate" if gate else "wall", words])
		var refused := keys.filter(func(k: String) -> bool: return not cast.has(k))
		# Anathema marks buildings and the Cube has none, so it is refused before anything is paid (_nothing_to_mark).
		t.check(refused == ["anathema"], "all keys but Anathema cast there (refused: %s)" % ",".join(refused))


## Anathema has no building to mark in the Cube: refused before anything is paid and said so, in either of its modes. Control: another key casts
## at the same spot.
static func _nothing_to_mark(t) -> void:
	for mode: String in ["cursed", "hallowed"]:
		var s := _world("anathema")
		var d: CubeDirector = s.d
		var rules: Rules = s.rules
		rules.free_play = false
		rules.might = MightPool.make(13)
		var hud := Hud.new().setup(rules, s.crowd, s.town, null)
		var reasons: Array[String] = []
		rules.cast_refused.connect(func(_slot: int, why: String) -> void: reasons.append(why))
		var at := d.party().members()[0].ground_pos
		var might := rules.might.value
		var crowd: Crowd = s.crowd
		var people := [crowd.citizens.size(), crowd.soldiers.size()]
		var fx: FxTimeline = rules.cast(0, at, {"mode": mode})
		t.check(fx == null and reasons == ["ground"], "Anathema (%s) is refused (%s)" % [mode, reasons])
		t.check(rules.might.value == might and rules.cooldown_left(0) == 0.0 and [crowd.citizens.size(), crowd.soldiers.size()] == people,
			"nothing paid: Might %d, cooldown %.0f, the crowd as it was" % [int(rules.might.value), rules.cooldown_left(0)])
		t.check(hud.banners().has(CubeDirector.NO_BUILDING), "and the banner says why: %s" % [hud.banners()])
		hud.free()
		_done(s)
		var other := _world("cinder")
		var od: CubeDirector = other.d
		var orules: Rules = other.rules
		orules.free_play = false
		orules.might = MightPool.make(13)
		var before := orules.might.value
		var ofx: FxTimeline = orules.cast(0, od.party().members()[0].ground_pos)
		t.check(ofx != null and orules.might.value < before and orules.cooldown_left(0) > 0.0, "control: another key casts there and is paid for")
		_done(other)


## Skylift's heap bars a road like any seal: in the higher chambers it goes after seal_life. Control: with no seal_life it lies 120 s.
static func _heap_is_a_seal(t) -> void:
	for rule_on in [true, false]:
		var s := _world("skylift")
		var d: CubeDirector = s.d
		var life := d.chamber.seal_life
		if not rule_on:
			d.chamber.seal_life = 0.0
		var from := d.snap(d.maze.entrance_spawns()[0])
		var to := d.snap(d.maze.entrance_spawns()[1])
		(s.env as EnvironmentField).add_structure(Rect2(from - Vector2(0.3, 0.3), Vector2(0.6, 0.6)), 8.0, Structure.Kind.CRATES, &"")
		var fx := (s.rules as Rules).cast(0, from, {"to": to}) as SkyliftFx
		t.check(fx != null, "Skylift casts on the crates (rule %s)" % [rule_on])
		if fx != null:
			_play(s, fx, fx.lv_t_take + 1.0)
			t.check(fx.heap != null, "the crates come down as a heap")
			_play(s, fx, 61.0)
			if rule_on:
				t.check(fx.heap == null, "62 s after the cast the heap is gone")
			else:
				t.check(fx.heap != null, "control: with no seal_life it still lies there")
		d.chamber.seal_life = life
		_done(s)


## Erasing Distance's mound is law rubble, which nothing in the Cube clears: where seals are cut short it lays none. Control, with no seal_life:
## the mound lies across the lane it pressed to, still there 75 s on.
static func _mound_is_no_seal(t) -> void:
	for rule_on in [true, false]:
		var s := _world("erase")
		var d: CubeDirector = s.d
		var life := d.chamber.seal_life
		if not rule_on:
			d.chamber.seal_life = 0.0
		var path := (s.grid as WalkGrid).path(d.maze.entrance_spawns()[1], d.maze.tree_at())
		var from: Vector2 = CubeDirector._along(path, 6.0)
		var to: Vector2 = CubeDirector._along(path, 9.0)
		var roads := _roads(s)
		var fx := (s.rules as Rules).cast(0, from, {"dir": (to - from).normalized(), "to": to}) as EraseFx
		t.check(fx != null, "Erasing Distance casts along the east road (rule %s)" % [rule_on])
		if fx != null:
			_play(s, fx, SETTLE)
			var standing := fx.heaps.filter(func(h: Variant) -> bool: return is_instance_valid(h) and (s.env as EnvironmentField).structures().has(h)).size()
			if rule_on:
				t.check(standing == 0 and _roads(s) == roads, "no mound is left, and the roads are as they were")
			else:
				t.check(standing > 0 and _roads(s) != roads, "control: without the rule the mound still lies there and changes a road (%d heaps)" % standing)
		d.chamber.seal_life = life
		_done(s)


## Lowering a gate opens its corridor's cells, but none a power's structure stands on. Control: the bare stamp opens them.
static func _gate_under_a_structure(t) -> void:
	var s := _world("thornwall")
	var d: CubeDirector = s.d
	var grid: WalkGrid = s.grid
	var g: int = d.raised.find(true)
	var at: Vector2 = d.maze.slots()[g].at
	var thorns := (s.env as EnvironmentField).add_structure(Rect2(at - Vector2(0.4, 0.4), Vector2(0.8, 0.8)), 8.0, Structure.Kind.TREE, &"thorns", &"thorns")
	var under := _cell_centres(WalkGrid.solid_rect(thorns.footprint).intersection(d._gate_cells(g)))
	d.raised[g] = false
	d._stamp(g, false)
	t.check(not under.is_empty() and under.all(func(c: Vector2) -> bool: return not grid.walkable(c)),
		"a lowered gate leaves the cells under a power's thorns shut (%d)" % under.size())
	grid.stamp(d._gate_cells(g), false)
	t.check(under.all(func(c: Vector2) -> bool: return grid.walkable(c)), "control: the bare stamp opens them")
	_done(s)


## A structure that ends over a raised gate (withered and removed, or brought down) leaves every gate cell and the walls beside it shut, and the
## gate still opens fully when lowered afterwards.
static func _structure_ends_over_a_gate(t) -> void:
	for way: String in ["removed", "destroyed"]:
		var s := _world("thornwall")
		var d: CubeDirector = s.d
		var grid: WalkGrid = s.grid
		var env: EnvironmentField = s.env
		var g: int = d.raised.find(true)
		var at: Vector2 = d.maze.slots()[g].at
		var gate := _cell_centres(d._gate_cells(g))
		var walls: Array[Rect2] = d.maze.walls()
		d.raised[g] = false
		d._stamp(g, false)
		var lowered := gate.filter(func(c: Vector2) -> bool: return grid.walkable(c))
		d.raised[g] = true
		d._stamp(g, true)
		var wall_cells := _solid_cells(grid, walls)
		var removed := way == "removed"
		var st := env.add_structure(Rect2(at - Vector2(0.4, 0.4), Vector2(0.8, 0.8)), 8.0,
			Structure.Kind.TREE if removed else Structure.Kind.CRATES, &"thorns" if removed else &"", &"thorns" if removed else &"")
		if removed:
			env.remove(st)
		else:
			st.damage(99999.0, at, &"fire")
			t.check(st.destroyed and not st.leaves_ruin(), "the crates are brought down and leave no ruin")
		var open := gate.filter(func(c: Vector2) -> bool: return grid.walkable(c)).size()
		t.check(open == 0, "a structure %s over a raised gate leaves it solid (%d of %d cells open)" % [way, open, gate.size()])
		t.check(_solid_cells(grid, walls).size() == wall_cells.size(), "and the walls beside it stay shut (%s)" % way)
		d.raised[g] = false
		d._stamp(g, false)
		var after := gate.filter(func(c: Vector2) -> bool: return grid.walkable(c))
		t.check(not lowered.is_empty() and after == lowered, "lowered afterwards it opens fully (%s: %d of %d)" % [way, after.size(), lowered.size()])
		_done(s)


## The pit's closing after rubble it hid has been freed: no error, the pit goes, and what still stands is shown again.
static func _pit_closes_over_freed_rubble(t) -> void:
	var s := _world("solaris")
	var env: EnvironmentField = s.env
	var at: Vector2 = (s.d as CubeDirector).maze.entrance_spawns()[0]
	var made: Array[Structure] = []
	for k in 2:
		var st := env.add_structure(Rect2(at + Vector2(0.3 * k - 0.3, -0.2), Vector2(0.3, 0.3)), 8.0, Structure.Kind.CRATES, &"")
		st.damage(99999.0, at, &"fire")
		made.append(st)
	var holder := Node.new()
	var pit := SolarisPit.new().setup(s.field, at, 1.0, 1.0)
	holder.add_child(pit)
	pit.life = 1.0
	pit.hide_rubble(env)
	t.check(not made[0].visible and not made[1].visible, "the pit hides the rubble over it")
	env.remove(made[0])
	if is_instance_valid(made[0]):
		made[0].free()
	var log := FreedLog.new()
	OS.add_logger(log)
	pit.advance(1.0 + SolarisPit.CLOSE + 0.1)
	OS.remove_logger(log)
	t.check(log.n == 0 and pit.is_queued_for_deletion(), "it closes over freed rubble without an error (%d: %s)" % [log.n, log.first])
	t.check(made[1].visible, "and the rubble still there is shown again")
	holder.free()
	_done(s)


## The bots' staged body is never a breaker, a retreating one neither (CubeBreaker._man() no longer counts him).
static func _retreating_breaker(t) -> void:
	var s := RIG.world("cube_t4", PackedStringArray(["smite"]))
	var d: CubeDirector = s.d
	RIG.wave(s, [{"entrance": 0, "soldiers": 3, "bearer": false, "breaker": true}] as Array[Dictionary])
	d.lone = true
	d.begin()
	RIG.step(s, 3.0)
	var rule := d.rule(&"breaker") as CubeBreaker
	var man := CUBE_KIT.breaker(d)
	t.check(man != null, "the wave has a breaker")
	if man != null:
		(d.party()._job[man.get_instance_id()] as Dictionary).role = CubeParty.Role.RETREAT
		t.check(rule._man(man.get_instance_id()) == null, "walking out, he is no breaker to the rule")
		t.check(CUBE_KIT.rule_men(d).has(man), "and still no body for a staged death")
		t.check(CUBE_KIT.body_pick(d, man.ground_pos) != man, "the pick on his own spot passes him over")
	RIG.done(s)
