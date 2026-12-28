extends RefCounted
## The Cube's Plan and Fight (Cube Awaken Task 5): CubeDirector's phases, gate stones, live routes and Begin, the def, the objectives, the
## layer's keys, the HUD's words for a cast refused in Plan, and the grid stamps agreeing with the maze's own reachability.


static func run(t) -> void:
	var s := _world()
	var d: CubeDirector = s.d
	var rules: Rules = s.rules
	var banners: Array[String] = s.banners
	var def: MissionDef = s.def
	t.check(d.phase == CubeDirector.Phase.PLAN and d.holds_time() and not d.casts_open() and d.stones_free() == 4, "starts in Plan")
	t.check(banners.has(CubeDirector.PLAN_BANNER), "the Plan's banner is up")
	var before0 := _len(d.route(0))
	var before1 := _len(d.route(1))
	t.check(before0 > 0.0 and before1 > 0.0, "both entrances draw a route to the tree (%.1f, %.1f)" % [before0, before1])
	_agree(t, d, s.grid)
	# The first gate that lengthens a route.
	var lengthens := -1
	for i in d.maze.slots().size():
		if d.maze.legal_sets(3).has([i]):
			lengthens = i
			break
	t.check(lengthens >= 0, "a legal gate exists")
	t.check(d.toggle_gate(lengthens) == "" and d.raised[lengthens] and d.stones_free() == 3, "a gate rises, a stone is used")
	t.check(_len(d.route(0)) >= before0 and _len(d.route(1)) >= before1, "the drawn routes update live (never shorter)")
	t.check(d._art.get_node("gate%d" % lengthens).z_index == 0, "the art shows the gate up")
	t.check(d.toggle_gate(lengthens) == "" and not d.raised[lengthens] and d.stones_free() == 4, "lowering gives the stone back")
	t.near(_len(d.route(0)), before0, 0.001, "and the route is as it was")
	t.check(d._art.get_node("gate%d" % lengthens).z_index == CubeArt.FLAT_Z, "the art shows the gate down")
	# As many legal gates as there are stones, then one more.
	var full: Array = []
	for set: Array in d.maze.legal_sets(d.chamber.stones):
		if set.size() == d.chamber.stones:
			full = set
			break
	t.check(full.size() == 4, "a legal set of four exists")
	for i in full:
		d.toggle_gate(i)
	_restamp(t, d, s.grid, full)
	var spare := -1
	for i in d.raised.size():
		if not d.raised[i]:
			spare = i
	t.check(d.stones_free() == 0 and spare >= 0 and d.toggle_gate(spare) == CubeDirector.NO_STONES and banners[-1] == CubeDirector.NO_STONES, "no fifth stone, and the banner says so")
	for i in full:
		d.toggle_gate(i)
	# A refused set: all but its last gate up, the last would leave the tree unreachable.
	var bad: Array = []
	for mask in 1 << d.raised.size():
		var set: Array = []
		for i in d.raised.size():
			if mask & (1 << i):
				set.append(i)
		if set.size() >= 2 and set.size() <= d.chamber.stones and not d.maze.reaches_with(set) and d.maze.legal_sets(d.chamber.stones).has(set.slice(0, -1)):
			bad = set
			break
	t.check(bad.size() >= 2, "a set of gates that seals the tree exists")
	if bad.size() >= 2:
		var last: int = bad.pop_back()
		for i in bad:
			t.check(d.toggle_gate(i) == "", "gate %d of the sealing set is fine without the last" % i)
		t.check(d.toggle_gate(last) == CubeDirector.NO_ROUTE and not d.raised[last] and banners[-1] == CubeDirector.NO_ROUTE, "refused, banner")
		t.check(d.stones_free() == 4 - bad.size(), "a refused gate costs no stone")
		for i in bad:
			d.toggle_gate(i)
	t.check(d.stones_free() == 4 and d.toggle_gate(99) == "" and d.toggle_gate(-1) == "", "all stones back; an unknown slot does nothing")
	_agree(t, d, s.grid)
	# Tags: the tree, the stone, both entrances (the next one NEXT), the gates in Plan.
	var labels: Array[String] = []
	for tag in d.tags():
		labels.append(tag.label)
	t.check(labels.has("SAPLING") and not labels.any(func(l: String) -> bool: return l.begins_with("STOPS THE TREE")) and labels.has("NEXT") and labels.has("IN") and labels.has("1") and labels.has("7"), "tags: %s" % str(labels))
	var edges := 0
	for tag in d.tags():
		if tag.label in ["IN", "NEXT"] and tag.edge:
			edges += 1
	t.check(edges == 2, "both entrances wear an edge arrow")
	t.check(d.tour().size() >= 4 and d.hint_phase() == "plan", "a tour of the places, the Plan's hint phase")
	# The clock and the casts in Plan.
	var t0 := rules.time_left
	rules.advance(5.0)
	t.check(rules.time_left == t0, "the dawn clock is stopped in Plan")
	var refused: Array = []
	rules.cast_refused.connect(func(_slot: int, reason: String) -> void: refused.append(reason))
	var hud := Hud.new().setup(rules, s.crowd, s.town, null)
	rules.cast(0, Vector2.ZERO)
	t.check(refused == ["plan"] and d.refused_words(0, "plan") == CubeDirector.PLAN_REFUSED and hud.banners().has(CubeDirector.PLAN_REFUSED), "a cast in Plan is refused and the HUD says why")
	hud.free()
	# The layer's keys.
	_layer(t, s)
	_plate(t, s)
	# Begin.
	t.check(d.begin() and d.phase == CubeDirector.Phase.FIGHT and d.casts_open() and not d.holds_time() and not d.begin(), "Begin once")
	t.check(d.toggle_gate(0) == CubeDirector.PLAN_ONLY and not d.raised[0] and banners[-1] == CubeDirector.PLAN_ONLY, "gates move only in Plan (§7.1)")
	t.check(d.refused_words(0, "plan") == "" and d.hint_phase() in ["", "stop"], "no Plan words in the Fight")
	var labels2: Array[String] = []
	for tag in d.tags():
		labels2.append(tag.label)
	t.check(not labels2.has("1") and labels2.has("SAPLING"), "no gate numbers in the Fight")
	rules.advance(5.0)
	t.near(rules.time_left, t0 - 5.0, 0.01, "the clock runs in Fight")
	_def(t, def)
	_done(s)
	_bench(t)
	_gate_clicks(t)
	_book(t)
	City.use(&"aldermere")


## The def's numbers, copy and objectives (§5.1 item 1, §5.2, R7, R8).
static func _def(t, def: MissionDef) -> void:
	t.check(def.clock == 360.0 and def.brief.size() == 3, "the def's clock and three rule lines (§5.1 item 1)")
	t.check(def.id == "cube_t1" and def.name == "The Sapling" and def.tier == 1 and def.city == &"cube_t1" and def.director == CubeDirector, "id, name, tier, city, director")
	t.check(def.goal == "Grow the Sapling before dawn" and def.lose == "Dawn comes, or too few believers are left." and def.intro_banner == "THE SAPLING", "R8's copy")
	t.check(def.lantern == "" and def.camera() == Vector2.ZERO, "no Lantern, the camera on the tree")
	t.check(def.default_loadout == GodTree.starting("ruin") + GodTree.starting("dominion"), "the default loadout")
	var objs := def.make_objectives.call() as Array
	t.check(objs.map(func(o: Objective) -> String: return o.reason) == ["ripened", "dawn"], "won by ripening, lost at dawn")
	t.check(objs[0] is CubeObjective and objs[1] is ClockObjective and (objs[1] as ClockObjective).label == "" and not (objs[1] as ClockObjective).succeeds, "the clock's label is empty (R7) and it only loses")
	t.check(MissionNeeds.of("cube_t1") == PackedStringArray(["temple"]), "its needs row is the base director's Temple (the scan counts it); its home city hosts it")


static func _book(t) -> void:
	var rites := ["cube_t1", "cube_t2", "cube_t3", "cube_t4"]
	t.check(MissionBook.rite_missions().map(func(d: MissionDef) -> String: return d.id) == rites, "R1: the Cube's four chambers are the rite missions")
	t.check(MissionBook.dev_missions().all(func(d: MissionDef) -> bool: return not rites.has(d.id)), "and none is a dev mission")
	t.check(MissionBook.get_mission("cube_t1").id == "cube_t1", "get_mission finds it")


## CubeLayer: Plan's keys toggle gates and Begin and are handled; the Fight's and a covered Plan's are not.
static func _layer(t, s: Dictionary) -> void:
	var d: CubeDirector = s.d
	var layer := CubeLayer.new()
	layer.director = d
	var a := _key(KEY_1)
	t.check(layer.accepts_input() and layer.handle(a) and d.raised[0], "Plan: KEY_1 raises gate 1 (n -> slot n-1) and is handled")
	t.check(layer.handle(_key(KEY_1)) and not d.raised[0], "KEY_1 again lowers it")
	var four := layer.handle(_key(KEY_4))
	t.check(four and d.raised[3] == (d.stones_free() == 3) and (d.raised[3] or d.stones_free() == 4), "KEY_4 acts on slot 4 (up, or refused if it seals the tree) and is handled")
	if d.raised[3]:
		d.toggle_gate(3)
	t.check(layer.handle(_key(KEY_7)) and d.raised[6] and layer.handle(_key(KEY_7)) and not d.raised[6], "KEY_7 is the last slot's (first review)")
	t.check(not layer.handle(_key(KEY_8)) and not layer.handle(_key(KEY_A)), "other keys are not the layer's")
	var echo := _key(KEY_1)
	echo.echo = true
	t.check(not layer.handle(echo) and not d.raised[0], "an echo changes nothing")
	var rel := _key(KEY_1)
	rel.pressed = false
	t.check(not layer.handle(rel) and not d.raised[0], "a release changes nothing")
	# Covered: a flag the host sets, the intro, the interface hidden.
	var hold := [true]
	layer.blocked = func() -> bool: return hold[0]
	t.check(not layer.accepts_input() and not layer.handle(_key(KEY_1)) and not layer.handle(_key(KEY_ENTER)) and not d.raised[0] and d.phase == CubeDirector.Phase.PLAN,
		"covered (paused, the Info panel or the legend open): KEY_1 and Enter change nothing")
	hold[0] = false
	layer.blocked = Callable()
	var m := Mission.new()
	m._rules = s.rules
	m.add_child(layer)
	t.check(layer.accepts_input(), "under a started Mission with no intro: it takes input")
	m._intro_left = 3.0
	t.check(not layer.accepts_input() and not layer.handle(_key(KEY_1)) and not layer.handle(_key(KEY_ENTER)) and not d.raised[0] and d.phase == CubeDirector.Phase.PLAN, "in the intro: KEY_1 and Enter change nothing")
	m._intro_left = 0.0
	m.ui_hidden = true
	t.check(not layer.accepts_input() and not layer.handle(_key(KEY_1)) and not d.raised[0], "with the interface hidden: nothing")
	m.ui_hidden = false
	# A click on a slot toggles it, one anywhere else is not the layer's.
	var slot0: Rect2 = d.maze.slots()[0].rect
	var at := [slot0.get_center()]
	layer.mouse_ground = func() -> Vector2: return at[0]
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	t.check(layer.handle(click) and d.raised[0], "a click on slot 1 raises it")
	t.check(layer.handle(click) and not d.raised[0], "and again lowers it")
	at[0] = d.maze.tree_at()
	t.check(not layer.handle(click), "a click elsewhere is not the layer's")
	# A click with the mouse over a HUD control (the Begin plate, a panel) is the HUD's, not the world's (P4.2).
	at[0] = slot0.get_center()
	var over := [true]
	layer.over_hud = func() -> bool: return over[0]
	t.check(not layer.handle(click) and not d.raised[0], "a click over a HUD control toggles no gate")
	over[0] = false
	t.check(layer.handle(click) and d.raised[0] and layer.handle(click) and not d.raised[0], "and with the mouse over the floor it does")
	# The Believer Gate: G switches, a click on a gate opens it, not over the HUD (R5).
	var gates := d.maze.believer_gates()
	t.check(layer.handle(_key(KEY_G)) and d.believers.open_gate == 1 and layer.handle(_key(KEY_G)) and d.believers.open_gate == 0, "G cycles the open Believer Gate")
	at[0] = gates[1]
	over[0] = true
	t.check(not layer.handle(click) and d.believers.open_gate == 0, "a click on a Believer Gate under a HUD control does nothing")
	over[0] = false
	t.check(layer.handle(click) and d.believers.open_gate == 1, "a click on a Believer Gate opens it")
	d.set_open_gate(0)
	t.check(not layer.handle(_key(KEY_B)), "B is Mission's believer view, not the layer's")
	layer.over_hud = Callable()
	# Space and Enter begin (Enter first in a fresh Plan).
	t.check(layer.handle(_key(KEY_SPACE)) and d.phase == CubeDirector.Phase.FIGHT, "Space begins")
	t.check(not layer.accepts_input() and not layer.handle(_key(KEY_1)) and not layer.handle(_key(KEY_ENTER)), "in the Fight the layer takes no Plan key")
	t.check(layer.accepts_gate_input(), "but the Believer Gate's key is still open to it")
	# A second Plan for Enter.
	d.phase = CubeDirector.Phase.PLAN
	t.check(layer.handle(_key(KEY_ENTER)) and d.phase == CubeDirector.Phase.FIGHT, "Enter begins")
	d.phase = CubeDirector.Phase.PLAN  # put the Plan back for the caller's Begin check
	m._rules = null
	m.free()


## A Mission stand-in that answers what the layer asks of the real one: a focused power and the drawn HUD's points.
class StubMission extends Mission:
	var focus := false
	var hud := false

	func aim_focused() -> bool:
		return focus

	func hud_owns(_p: Vector2) -> bool:
		return hud


## Final review I1: in the Fight a click near a Believer Gate is the layer's only with no power focused, off the HUD, and on the closed gate.
## Anything else reaches the Mission (a cast on the blocker, a slot pick) untaken.
static func _gate_clicks(t) -> void:
	var s := _world()
	var d: CubeDirector = s.d
	d.begin()
	var layer := CubeLayer.new()
	layer.director = d
	var m := StubMission.new()
	m._rules = s.rules
	m.add_child(layer)
	var gates := d.maze.believer_gates()
	var at := [gates[0]]
	layer.mouse_ground = func() -> Vector2: return at[0]
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	t.check(d.phase == CubeDirector.Phase.FIGHT and layer.accepts_gate_input() and d.believers.open_gate == 0, "gate clicks: in the Fight, gate 0 open")
	m.focus = true
	at[0] = gates[1]
	t.check(not layer.handle(click) and d.believers.open_gate == 0, "a focused power's click near the closed gate is not taken (it casts)")
	m.focus = false
	at[0] = gates[0]
	t.check(not layer.handle(click) and d.believers.open_gate == 0, "a click on the gate that is already open is not taken")
	at[0] = gates[1]
	m.hud = true
	t.check(not layer.handle(click) and d.believers.open_gate == 0, "a click on the HUD over a gate is not taken")
	m.hud = false
	t.check(layer.handle(click), "a bare click on the closed gate is still the layer's (it switches, or says why not)")
	m._rules = null
	m.free()
	_done(s)


## `--bench`: Begin at once, a new party the moment one ends, the growth held at 0, so the night never ends.
static func _bench(t) -> void:
	var s := _world()
	var d: CubeDirector = s.d
	d.bench()
	t.check(d.phase == CubeDirector.Phase.FIGHT and d.parties_sent == 1 and d.party() != null, "bench: Begin at once, the first party sent")
	d.growth.add(40.0)
	d.step(1.0)
	t.near(d.growth.value, 0.0, 0.0001, "bench: the growth is held at 0")
	d._party = null  # the party is gone: the next comes at once
	d.step(0.1)
	t.check(d.phase == CubeDirector.Phase.FIGHT and d.parties_sent == 2 and d.party() != null, "bench: the parties keep coming (%d sent)" % d.parties_sent)
	d.rules.time_left = 0.0
	d.step(0.1)
	t.check(d.phase == CubeDirector.Phase.FIGHT, "bench: dawn does not end the run")
	_done(s)


## The Begin plate goes through the keys' gate: hidden and dead in the intro, live after it, freed with the layer (P4.1, P4.3).
static func _plate(t, s: Dictionary) -> void:
	var d: CubeDirector = s.d
	var ui := Node.new()
	var layer := CubeLayer.new()
	layer.director = d
	var m := Mission.new()
	m._rules = s.rules
	m._intro_left = 3.0
	m.add_child(layer)
	layer.attach_button(ui)
	var btn: CubeLayer.BeginButton = ui.get_child(0)
	t.check(not btn.visible, "the Begin plate is hidden in the intro")
	btn.pressed.emit()
	t.check(d.phase == CubeDirector.Phase.PLAN, "a press on the plate in the intro does not begin")
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	btn._on_input(click)
	t.check(d.phase == CubeDirector.Phase.PLAN, "nor does a click on it")
	m._intro_left = 0.0
	layer._process(0.0)
	t.check(btn.visible, "the plate shows once the intro ends")
	m.ui_hidden = true
	layer._process(0.0)
	t.check(not btn.visible, "and hides with the interface")
	m.ui_hidden = false
	layer._process(0.0)
	# The Info panel freezes the mission as it opens, so the layer gets no frame of its own: the plate has to see it by itself.
	t.check(btn.process_mode == Node.PROCESS_MODE_ALWAYS, "the plate keeps its frames while the night is frozen")
	m._info = InfoPanel.new()
	btn._process(0.0)
	t.check(m.info_open() and not btn.visible, "the plate hides under the Info panel")
	btn._on_input(click)
	t.check(d.phase == CubeDirector.Phase.PLAN, "and a click there does not begin")
	m._info.free()
	m._info = null
	btn._process(0.0)
	t.check(btn.visible, "it is back when the panel closes")
	btn._on_input(click)
	t.check(d.phase == CubeDirector.Phase.FIGHT, "a click on the live plate begins")
	d.phase = CubeDirector.Phase.PLAN
	layer.release()
	t.check(not is_instance_valid(btn), "the layer lets go of its button, in the tree or not")
	ui.free()
	m.free()


## Every stone up, the second one lowered: its own cells open, every other gate and every wall still shut (the restamp branch of _stamp()).
static func _restamp(t, d: CubeDirector, grid: WalkGrid, three: Array) -> void:
	var mid: int = three[1]
	t.check(d.toggle_gate(mid) == "" and not d.raised[mid], "one of the raised gates comes down")
	var others_shut := true
	for k in d.raised.size():
		if d.raised[k]:
			others_shut = others_shut and not grid.walkable((d.maze.slots()[k].rect as Rect2).get_center())
	t.check(others_shut and d.raised[three[0]] and d.raised[three[2]], "the other gates' cells stay shut")
	t.check(grid.walkable((d.maze.slots()[mid].rect as Rect2).get_center()), "the lowered gate's own cells are open")
	var walls_open := 0
	for w: Rect2 in d.maze.walls():
		if grid.walkable(w.get_center()):
			walls_open += 1
	t.check(walls_open == 0, "and no wall cell opened (%d open)" % walls_open)
	t.check(d.toggle_gate(mid) == "" and d.raised[mid], "it goes back up")


static func _key(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code as Key
	e.pressed = true
	return e


static func _len(path: PackedVector2Array) -> float:
	var n := 0.0
	for i in path.size() - 1:
		n += path[i].distance_to(path[i + 1])
	return n


## The grid's stamps agree with the maze: for every set of up to 4 slots, raised through the director's own stamping, the tree is reachable from
## both entrances on the walk grid exactly when CubeMaze.reaches_with() says so; lowered again, the grid is as it began.
static func _agree(t, d: CubeDirector, grid: WalkGrid) -> void:
	var spawns := d.maze.entrance_spawns()
	var tree := d.maze.tree_at()
	var wrong := 0
	var checked := 0
	var after_ok := true
	for mask in 1 << d.maze.slots().size():
		var set: Array[int] = []
		for i in d.maze.slots().size():
			if mask & (1 << i):
				set.append(i)
		if set.size() > d.chamber.stones:
			continue
		for i in set:
			d._stamp(i, true)
		var want := d.maze.reaches_with(set)
		var got := grid.reaches(spawns[0], tree) and grid.reaches(spawns[1], tree)
		for g in d.maze.believer_gates():
			got = got and grid.reaches(g, tree)
		checked += 1
		if want != got:
			wrong += 1
		for i in set:
			d._stamp(i, false)
		after_ok = after_ok and grid.reaches(spawns[0], tree) and grid.reaches(spawns[1], tree)
	t.check(checked > 8 and wrong == 0, "maze.reaches_with == grid.reaches from both entrances for every set of <= 4 gates (%d sets, %d wrong)" % [checked, wrong])
	t.check(after_ok, "lowering every gate leaves the grid open from both entrances")
	var open := 0
	var shut := 0
	for w: Rect2 in d.maze.walls():
		if grid.walkable(w.get_center()):
			shut += 1
		else:
			open += 1
	t.check(shut == 0, "no wall cell was opened by lowering a gate (%d walls open)" % shut)


## `keys`: the loadout the rules are made with (the def's own when empty).
static func _world(keys := PackedStringArray()) -> Dictionary:
	City.use(&"cube_t1")
	var env := EnvironmentField.new()
	var world := Node2D.new()
	env.world_parent = world
	var ground := Node2D.new()
	var town := Town.new()
	town.look = Town.Look.NIGHT
	town.build(env, ground)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = City.current().map()
	var crowd := Crowd.new().setup(field, env, town, grid, world, 5)
	crowd.spawn(0, 0)
	var def := MissionBook.cube_t1()
	var rules := Rules.new().setup(keys if not keys.is_empty() else def.default_loadout, null, env, field, crowd, town, def)
	rules.caster = func(_sc: GDScript, _g: Vector2, _e: Dictionary) -> FxTimeline: return null
	var banners: Array[String] = []
	rules.banner.connect(func(text: String) -> void: banners.append(text))
	var d := def.make_director() as CubeDirector
	d.setup(rules, crowd, town, null)
	rules.director = d
	return {"env": env, "town": town, "grid": grid, "world": world, "ground": ground, "field": field, "crowd": crowd, "rules": rules,
		"d": d, "def": def, "banners": banners}


static func _done(s: Dictionary) -> void:
	(s.d as CubeDirector).teardown()
	(s.rules as Rules).teardown()
	(s.rules as Rules).free()
	(s.crowd as Crowd).clear()
	(s.field as EnemyField).clear()
	(s.field as EnemyField).free()
	(s.town as Town).teardown()
	(s.env as EnvironmentField).clear()
	(s.env as EnvironmentField).free()
	(s.town as Town).free()
	(s.crowd as Crowd).free()
	(s.world as Node).free()
	(s.ground as Node).free()
