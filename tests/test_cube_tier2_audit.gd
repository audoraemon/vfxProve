extends RefCounted
## Every Tier 2 key of the six god types, checked in The Young Tree (higher Awakens Task 12). The probe is
## `behaviour_check --scenario=cube_t2 --case=probe --god=<type>:2`; the findings table is in the task's report. One case a key that misbehaved,
## asserting the Cube rule's outcome beside a control without it; one real cast of every key, asserting the maze's walls and the raised gates stay
## solid, nobody is left in a wall and both doors still have a road to the stone; and the bearer's light on Slumber. Real effects through
## Rules.cast on an FxStage stage context.

const RIG := preload("res://tests/cube_rig.gd")
const FxStage := preload("res://tests/fx_stage.gd")
const CUBE_KIT := preload("res://tools/dev/routes/cube_kit.gd")
const KEYS := ["tornado", "scatter", "pestilence", "gravecall", "slumber", "cloak", "houndgate", "hellspark", "redefine", "bound", "madness", "wisp"]
const DT := 1.0 / 30.0
## Longer than any of these powers holds or stands, short of Hound Gate's hunt.
const WATCH := 40.0


static func run(t) -> void:
	GodTree.dev_fill = true
	_all_keys(t)
	_every_cast(t)
	_tornado_through_walls(t)
	_slumber_light(t)
	GodTree.dev_fill = false
	Person.frame_no = -1
	City.use(&"aldermere")


static func _all_keys(t) -> void:
	var keys := PackedStringArray()
	for type: String in GodTree.RING:
		for key in GodTree.keys_for(type, 2):
			if not GodTree.keys_for(type, 1).has(key):
				keys.append(key)
	var mine := PackedStringArray(KEYS)
	keys.sort()
	mine.sort()
	t.check(keys == mine, "the audit covers GodTree's twelve Tier 2 keys (%s)" % ",".join(keys))


## One group by the west door with the bearer, gates raised in the Plan, and the party 16 s into the maze. people.frame() throttles the unhurried by
## the engine's frame number, which stands still here, so Person.frame_no is counted by _step.
static func _world() -> Dictionary:
	var s := RIG.world("cube_t2", PackedStringArray(KEYS))
	var bf := FxStage.make(7)
	var ctx := bf.ctx
	ctx.env = s.env
	ctx.field = s.field
	ctx.crowd = s.crowd
	ctx.rules = s.rules
	s["ctx"] = ctx
	s["bf"] = bf
	var rules: Rules = s.rules
	rules.free_play = true
	rules.caster = func(sc: GDScript, g: Vector2, e: Dictionary) -> FxTimeline:
		return FxTimeline.cast(sc, ctx, g, e)
	var d: CubeDirector = s.d
	RIG.wave(s, [{"entrance": 0, "soldiers": 3, "bearer": true, "breaker": false}] as Array[Dictionary])
	d.lone = true
	var gates := CUBE_KIT.plan_gates("cube_t2", [0])
	for g: int in gates:
		d.toggle_gate(g)
	s["gates"] = gates
	Person.frame_no = 0
	d.begin()
	_step(s, null, 16.0)
	return s


static func _done(s: Dictionary) -> void:
	RIG.done(s)
	FxStage.drop(s.bf)


static func _step(s: Dictionary, fx: FxTimeline, seconds: float) -> void:
	for i in int(roundf(seconds / DT)):
		Person.frame_no += 1
		(s.rules as Rules).advance(DT)
		(s.crowd as Crowd).advance(DT)
		(s.crowd as Crowd).step_people(DT)
		if is_instance_valid(fx) and not fx.finished:
			fx._process(DT)


## Cells under `rects` that are solid.
static func _solid(grid: WalkGrid, rects: Array[Rect2]) -> int:
	var n := 0
	for r in rects:
		var y: float = r.position.y
		while y <= r.end.y:
			var x: float = r.position.x
			while x <= r.end.x:
				if not grid.walkable(Vector2(x, y)):
					n += 1
				x += WalkGrid.CELL
			y += WalkGrid.CELL
	return n


## In Tornado Tempest's funnel, spiralling up it until it flings him dead: in the air, over no ground.
static func _captive(fx: Variant, p: Person) -> bool:
	return is_instance_valid(fx) and fx.get(&"_captured") != null and (fx.get(&"_captured") as Array).any(func(c: Dictionary) -> bool: return c.e == p)


## No walkable cell within a cell's width of `at` (the probe's "inside a wall").
static func _inside(grid: WalkGrid, at: Vector2) -> bool:
	if grid.walkable(at):
		return false
	var near := grid.nearest_walkable(at, 2)
	return near == Vector2.INF or near.distance_to(at) > WalkGrid.CELL


static func _extra(d: CubeDirector, key: String, at: Vector2) -> Dictionary:
	match key:
		"gravecall":
			return {"to": d.maze.tree_at() + Vector2(2.6, 0.0)}
		"bound":
			return {"to": at + Vector2(0.0, 0.3)}
		"wisp":
			return {"mode": "enthrall"}
	return {}


static func _every_cast(t) -> void:
	for key: String in KEYS:
		var s := _world()
		var d: CubeDirector = s.d
		var grid: WalkGrid = s.grid
		var walls := d.maze.walls()
		var raised: Array[Rect2] = []
		for g: int in s.gates:
			raised.append(d.maze.slots()[g].rect)
		var walls0 := _solid(grid, walls)
		var gates0 := _solid(grid, raised)
		var at: Vector2 = d.party().inquisitor.ground_pos
		var fx: FxTimeline = (s.rules as Rules).cast(KEYS.find(key), at, _extra(d, key, at))
		t.check(fx != null, "%s casts on the party in its corridor" % key)
		var walled := 0
		var worst_walls := walls0
		var worst_gates := gates0
		for i in int(WATCH):
			_step(s, fx, 1.0)
			worst_walls = mini(worst_walls, _solid(grid, walls))
			worst_gates = mini(worst_gates, _solid(grid, raised))
			for p in d.marchers():
				walled += int(_inside(grid, p.ground_pos) and not _captive(fx, p))
			for p in d.believers.all():
				walled += int(_inside(grid, p.ground_pos) and not _captive(fx, p))
		t.check(worst_walls >= walls0 and worst_gates >= gates0 and gates0 > 0, "%s opens no wall cell and no raised gate (%d->%d, %d->%d)" % [key, walls0, worst_walls, gates0, worst_gates])
		t.check(walled == 0, "%s leaves nobody inside a wall (%d)" % [key, walled])
		t.check(not CUBE_KIT.road_shut(d, grid, d.snap(d.maze.stone_at())), "%s leaves a road from every door to the stone" % key)
		_done(s)


## Tornado Tempest's pull (EnemyField.pull -> Person.pull_step) stops at the maze's walls: a man it has hold of when it dies out is still on his
## side of the wall. Control, without the send rule: he is set down beyond it, far nearer the tree by road than any march could bring him.
static func _tornado_through_walls(t) -> void:
	for rule_on in [true, false]:
		var s := _world()
		var d: CubeDirector = s.d
		var grid: WalkGrid = s.grid
		var tree := d.maze.tree_at()
		var man: Person = d.party().soldiers[1]
		var from := Vector2.INF
		var to := Vector2.INF
		for w: Rect2 in d.maze.walls():
			var across := Vector2(1, 0) if w.size.x < w.size.y else Vector2(0, 1)
			for side: float in [1.0, -1.0]:
				var a: Vector2 = w.get_center() + across * side * 1.5
				var b: Vector2 = w.get_center() - across * side * 1.5
				if from == Vector2.INF and grid.walkable(a) and grid.walkable(b) and d._road(b, tree) >= 0.0 and d._road(a, tree) < 80.0 and d._road(a, tree) - d._road(b, tree) > 12.0:
					from = a
					to = b
		t.check(from != Vector2.INF, "there is a wall with one side much nearer the tree by road")
		for p in d.marchers():
			p.ground_pos = d.snap(d.maze.entrance_spawns()[0])
		var fx: FxTimeline = (s.rules as Rules).cast(KEYS.find("tornado"), d.snap(d.maze.entrance_spawns()[1]), {})
		t.check(fx != null, "Tornado Tempest casts (rule %s)" % [rule_on])
		if not rule_on:
			d.crowd.send_rule = Callable()
		if fx != null:
			var end: float = fx.lv_t_end
			_step(s, fx, end - 1.0)
			var road := d._road(from, tree)
			man.ground_pos = from
			fx._center = to
			fx._target = null
			while fx._pulling:
				_step(s, fx, DT)
			var alive := is_instance_valid(man) and man.is_alive()
			var gain: float = road - d._road(man.ground_pos, tree) if alive else -1.0
			if rule_on:
				t.check(alive and grid.clear_line(from, man.ground_pos) and grid.walkable(man.ground_pos) and gain < 8.0,
					"the tornado's pull stops at the wall: he stays on his side, on ground (gains %.1f)" % gain)
			else:
				t.check(alive and not grid.clear_line(from, man.ground_pos) and gain > 8.0,
					"control: without the rule it drags him through the wall and leaves him there (gains %.1f)" % gain)
		_done(s)


## The bearer's light on Slumber: he frees himself after 3 s and wakes the sleepers within it after 2 more; without him they sleep on.
static func _slumber_light(t) -> void:
	for lit in [true, false]:
		var s := _world()
		var d: CubeDirector = s.d
		var bearer := CUBE_KIT.bearer(d)
		var inq := d.party().inquisitor
		if not lit:
			(s.field as EnemyField).kill(bearer, &"mob")
		var fx: FxTimeline = (s.rules as Rules).cast(KEYS.find("slumber"), inq.ground_pos, {})
		_step(s, fx, 2.0)
		t.check(fx != null and inq.is_asleep(), "Slumber puts the inquisitor to sleep (bearer %s)" % lit)
		_step(s, fx, 7.0)
		t.check(inq.is_asleep() != lit, "nine seconds on he is %s" % ("awake in the light" if lit else "asleep still, with the bearer dead"))
		_done(s)
