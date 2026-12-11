extends RefCounted
## The Cube's maze rules for the §7.3 powers (Cube Awaken Task 8): a Thornwall's length is the corridor's (it closes the lane for its life and
## opens it again); Voice of God's flee follows the maze's road away from the tree; Will-o'-Wisp lures the inquisitor only; no power breaks a
## maze wall or a raised gate. Powers are cast through Rules.cast with the real effects (GodTree.dev_fill: Voice, Wisp and Thornwall are in no
## Tier 1 row, Task 9 checks those). The flee rule's body is Task 7's: the Voice case here is a regression check.

const CD := preload("res://tests/test_cube_director.gd")
const CP := preload("res://tests/test_cube_party.gd")
const FxStage := preload("res://tests/fx_stage.gd")
const LOADOUT := ["voice", "thorns", "wisp", "tornado", "cinder", "shatter"]


static func run(t) -> void:
	GodTree.dev_fill = true
	_thornwall(t)
	_voice(t)
	_wisp(t)
	_no_breaking(t)
	GodTree.dev_fill = false
	City.use(&"aldermere")


## The world of test_cube_director with the six powers drafted and a caster that plays the real effect.
static func _world(keys: Array = LOADOUT) -> Dictionary:
	var s := CD._world(PackedStringArray(keys))
	var rules: Rules = s.rules
	var bf := FxStage.make(7)  # the stage's overhead, lights, shake and impact; the Cube's own env, field, crowd and rules go in
	var ctx := bf.ctx
	ctx.env = s.env
	ctx.field = s.field
	ctx.crowd = s.crowd
	ctx.rules = rules
	s["ctx"] = ctx
	s["bf"] = bf
	rules.free_play = true  # no Might, no cooldown (Rules.cast leaves none)
	rules.caster = func(sc: GDScript, g: Vector2, e: Dictionary) -> FxTimeline:
		return FxTimeline.cast(sc, ctx, g, e)
	return s


static func _done(s: Dictionary) -> void:
	CD._done(s)
	FxStage.drop(s.bf)


static func _slot(key: String) -> int:
	return LOADOUT.find(key)


## True when no walkable cell lies across the corridor at `x` (sampled every quarter cell from wall to wall, y in [y0, y1]).
static func _closed_across(grid: WalkGrid, x: float, y0: float, y1: float) -> bool:
	var y := y0
	while y <= y1:
		if grid.walkable(Vector2(x, y)):
			return false
		y += WalkGrid.CELL * 0.25
	return true


static func _thornwall(t) -> void:
	var s := _world()
	var d: CubeDirector = s.d
	var grid: WalkGrid = s.grid
	var rules: Rules = s.rules
	d.begin()
	var spawn_w := d.maze.entrance_spawns()[0]
	var spawn_e := d.maze.entrance_spawns()[1]
	var tree := d.maze.tree_at()
	var at := spawn_w + Vector2(7.0, 0.0)
	var down := Vector2(0, 1)
	var len := d.thorn_length(at, down, ThornwallFx.THORN_LENGTH)
	t.check(len > ThornwallFx.THORN_LENGTH and len <= d.chamber.pitch + 0.001, "in a corridor Thornwall is longer than 3.0 and no longer than the pitch (%.2f)" % len)
	t.check(d.thorn_length(tree, down, 3.0) == 3.0 and d.thorn_length(at, Vector2(1, 0), 3.0) == 3.0 and d.thorn_length(Vector2(500, 500), down, 3.0) == 3.0,
		"in the court, along a corridor and off the map it is the usual 3.0")
	t.check(grid.reaches(spawn_w, tree) and grid.reaches(spawn_e, tree), "both entrances reach the tree before the cast")
	# Thornwall (R16: the grid is closed across the whole corridor, no gap)
	var fx: FxTimeline = rules.cast(_slot("thorns"), at, {"dir": down})
	t.check(fx != null, "Thornwall casts in the Fight")
	if fx == null:
		_done(s)
		return
	var wall_x := at.x
	t.check(_closed_across(grid, wall_x, at.y - len * 0.5 + 0.0, at.y + len * 0.5) and _closed_across(grid, wall_x - 0.2, at.y - 1.4, at.y + 1.4)
			and _closed_across(grid, wall_x + 0.2, at.y - 1.4, at.y + 1.4), "the grid is closed across the corridor, no gap, at length %.2f" % len)
	t.check(not grid.reaches(spawn_w, tree) and grid.reaches(spawn_e, tree), "a Thornwall closes one lane for its life (§7.3)")
	fx._process(ThornwallFx.THORN_TIME + 1.0)
	t.check(grid.reaches(spawn_w, tree), "and opens again")
	t.check(d.maze.reaches_with([]), "the maze itself is untouched")
	_done(s)


## A Voice of God flee on the inquisitor in his corridor: the target is on the road, never closer to the tree by road, walkable.
static func _voice(t) -> void:
	var s := _world()
	var d: CubeDirector = s.d
	var rules: Rules = s.rules
	d.begin()
	var party := d.party()
	CP._run(s, 3.0)
	var inq := party.inquisitor
	CP._until(s, 80.0, func() -> bool: return d._road(inq.ground_pos, d.maze.entrance_spawns()[0]) > 25.0)
	inq.fearless_left = 0.0
	var p0 := inq.ground_pos
	var base := d._road(p0, d.maze.tree_at())
	var fx: FxTimeline = rules.cast(_slot("voice"), p0 - Vector2(1.0, 0.0), {"mode": "flee"})
	t.check(fx != null, "Voice of God casts in the Fight")
	if fx != null:
		fx._process(VoiceOfGodFx.T_SPEAK + 2.5)
		var target := inq.goal()
		t.check(inq.mind == Person.Mind.COMPELLED and target != Vector2.INF, "the Voice compels him (%s)" % [inq.mind])
		t.check(d._grid.walkable(target) and d._road(target, d.maze.tree_at()) >= base - 0.01, "flee follows the maze away from the tree (%.1f -> %.1f)" % [base, d._road(target, d.maze.tree_at())])
	_done(s)


## Will-o'-Wisp in front of the party: the inquisitor answers, the soldiers do not.
static func _wisp(t) -> void:
	var s := _world()
	var d: CubeDirector = s.d
	var rules: Rules = s.rules
	d.begin()
	var party := d.party()
	CP._run(s, 3.0)
	var inq := party.inquisitor
	var soldiers := party.soldiers
	var at := inq.ground_pos + Vector2(2.0, 0.0)
	if not d._grid.walkable(at):
		at = d.snap(at)
	var drawn := WillOWisp.drawn(s.field, at)
	t.check(drawn.has(inq) and soldiers.all(func(p: Person) -> bool: return not drawn.has(p)), "the Wisp would draw the inquisitor and no soldier")
	var fx: FxTimeline = rules.cast(_slot("wisp"), at)
	t.check(fx != null, "Will-o'-Wisp casts in the Fight")
	if fx != null:
		CP._run(s, 2.0, func() -> void: fx._process(0.05))
		t.check(inq.lured() and soldiers.all(func(p: Person) -> bool: return not p.lured()), "the inquisitor answers lures, soldiers do not")
	_done(s)


## Tornado, Cinderfall and Earthshatter cast on a wall and on a raised gate break neither; no structure appears.
static func _no_breaking(t) -> void:
	var s := _world()
	var d: CubeDirector = s.d
	var rules: Rules = s.rules
	var grid: WalkGrid = s.grid
	var env: EnvironmentField = s.env
	# Plan: raise gate 3 (the route slot is never refused), then Begin.
	var gate := 3
	t.check(d.toggle_gate(gate) == "" and d.raised[gate], "a gate is raised in Plan")
	d.begin()
	var walls := d.maze.walls()
	var rect := d.maze.slots()[gate].rect as Rect2
	var closed_gate_at := rect.get_center()
	var before := _solid_count(grid, walls, rect)
	var structs := env.structures().size()
	var casts := {}
	for key in ["tornado", "cinder", "shatter"]:
		casts[key] = 0
		for g: Vector2 in [walls[5].get_center(), closed_gate_at, walls[walls.size() / 2].get_center()]:
			var fx: FxTimeline = rules.cast(_slot(key), g)
			if fx != null:
				casts[key] += 1
				CP._run(s, 1.0, func() -> void: fx._process(0.1))
				fx._process(fx.duration + 1.0)  # finished: its busy lock is gone and the free-play cast left no cooldown
	t.check(casts.values().all(func(n: int) -> bool: return n >= 1), "every power was cast at least once, so the no-break checks are not vacuous (%s)" % [casts])
	t.check(_solid_count(grid, walls, rect) == before and _solid_count(grid, walls, rect) > 0, "no wall or gate cell opened (%d solid)" % before)
	t.check(not grid.walkable(closed_gate_at) and env.structures().size() == structs, "the raised gate stands and no structure came or went")
	t.check(d.maze.reaches_with(d._raised_set()), "the maze is as planned")
	_done(s)


## How many cells under the walls and the gate rect are solid.
static func _solid_count(grid: WalkGrid, walls: Array[Rect2], gate: Rect2) -> int:
	var n := 0
	for r in walls + [gate]:
		var y: float = r.position.y
		while y <= r.end.y:
			var x: float = r.position.x
			while x <= r.end.x:
				if not grid.walkable(Vector2(x, y)):
					n += 1
				x += WalkGrid.CELL
			y += WalkGrid.CELL
	return n
