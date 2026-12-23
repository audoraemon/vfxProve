extends RefCounted
## Every Tier 1 key of the six god types, checked in the Cube (Cube Awaken Task 9, spec §7.3 last paragraph). The probe is
## `behaviour_check --scenario=cube_t1 --case=probe --god=<type>:1`; its findings table is in docs/KAK_Cube_Awaken_Rulings.md. One case a key
## that misbehaved, asserting the Cube rule's outcome and, beside it, a control that the cast does misbehave without the rule (so no case passes
## vacuously): Skylift and Mind Whisper never leave a person closer to the tree by road, and always on ground; the law's edge never sets a
## person in a wall or the trunk. Real effects through Rules.cast on an FxStage stage context.

const CD := preload("res://tests/test_cube_director.gd")
const CP := preload("res://tests/test_cube_party.gd")
const CW := preload("res://tests/test_cube_powers.gd")


static func run(t) -> void:
	GodTree.dev_fill = true
	_all_keys(t)
	_skylift(t)
	_whisper(t)
	_law_edge(t)
	_blight(t)
	_held_soldiers(t)
	_windfall(t)
	_raise(t)
	_nudge(t)
	GodTree.dev_fill = false
	City.use(&"aldermere")


static func _all_keys(t) -> void:
	var n := 0
	var keys := PackedStringArray()
	for type: String in GodTree.RING:
		for key in GodTree.keys_for(type, 1):
			n += 1
			keys.append(key)
			t.check(not PowerBook.get_power(String(key)).is_empty(), "Tier 1 key %s (%s) is a PowerBook power" % [key, type])
	t.check(n == 12 and GodTree.RING.size() == 6, "the audit covers all six types' Tier 1 keys (%d: %s)" % [n, ",".join(keys)])


static func _slot(s: Dictionary, key: String) -> int:
	var rules: Rules = s.rules
	for i in rules.loadout.size():
		if rules.key(i) == key:
			return i
	return -1


## A world with `key` drafted and the party 14 road units into the maze, its inquisitor in a corridor, no longer frightened. With `rule_on` false the
## Cube's send rule is cleared (the control).
static func _world(key: String, rule_on: bool) -> Dictionary:
	var s := CW._world([key])
	var d: CubeDirector = s.d
	d.lone = true  # one party, not disturbed by the next
	d.begin()
	var party := d.party()
	CP._run(s, 3.0)
	var inq := party.inquisitor
	CP._until(s, 80.0, func() -> bool: return d._road(inq.ground_pos, d.maze.entrance_spawns()[0]) > 14.0)
	inq.fearless_left = 0.0
	if not rule_on:
		d.crowd.send_rule = Callable()
	s["inq"] = inq
	s["party"] = party
	return s


static func _tree() -> Vector2:
	return CubeMaze.of(CubeChamber.for_id(CubeChamber.T1)).tree_at()


## Skylift: the party's knot is lifted and set down by the tree. Without the rule they land closer to it; with it nobody does, and all stand on ground.
static func _skylift(t) -> void:
	var results := []
	for rule_on in [false, true]:
		var s := _world("skylift", rule_on)
		var d: CubeDirector = s.d
		var inq: Person = s.inq
		var members: Array[Person] = (s.party as CubeParty).members()
		var before := {}
		for p in members:
			before[p] = d._road(p.ground_pos, d.maze.tree_at())
		var spot := inq.ground_pos
		var fx: FxTimeline = (s.rules as Rules).cast(_slot(s, "skylift"), spot, {"to": _tree() + Vector2(2.6, 0.0)})
		t.check(fx != null, "Skylift casts in the Fight (rule %s)" % [rule_on])
		if fx != null:
			fx._process(fx.duration + 0.5)
		var closer := -INF
		var standing := true
		var taken := 0
		for p in members:
			if not is_instance_valid(p) or not p.is_alive():
				continue
			closer = maxf(closer, float(before[p]) - d._road(p.ground_pos, d.maze.tree_at()))
			standing = standing and d._grid.walkable(p.ground_pos)
			if p.ground_pos.distance_to(spot) > 3.0:
				taken += 1
		results.append({"closer": closer, "standing": standing, "taken": taken})
		CW._done(s)
	t.check(results[0].closer > 1.0, "control: without the rule Skylift sets someone down closer to the tree (%.1f)" % results[0].closer)
	t.check(results[1].closer <= 0.01 and results[1].standing, "Skylift never sets a marcher down closer to the tree by road, and on ground (%.2f)" % results[1].closer)


## Mind Whisper's walk: told to the tree's ring or into a wall, the target is no nearer the tree by road than where he stands, and is ground.
static func _whisper(t) -> void:
	var maze := CubeMaze.of(CubeChamber.for_id(CubeChamber.T1))
	for rule_on in [false, true]:
		var s := _world("whisper", rule_on)
		var d: CubeDirector = s.d
		var inq: Person = s.inq
		var base := d._road(inq.ground_pos, d.maze.tree_at())
		var fx: FxTimeline = (s.rules as Rules).cast(_slot(s, "whisper"), inq.ground_pos, {"to": maze.tree_at() + Vector2(2.6, 0.0)})
		t.check(fx != null and inq.mind == Person.Mind.WHISPERED, "Mind Whisper takes the inquisitor (rule %s)" % [rule_on])
		var gain := base - d._road(inq.anchor, d.maze.tree_at())
		if rule_on:
			t.check(gain <= 0.01 and d._grid.walkable(inq.anchor), "a whisper to the tree sends him no nearer it by road, and to ground (%.1f)" % gain)
		else:
			t.check(gain > 1.0, "control: without the rule the whisper walks him toward the tree (%.1f)" % gain)
		CW._done(s)
	var s := _world("whisper", true)
	var d: CubeDirector = s.d
	var inq: Person = s.inq
	var wall := d.maze.walls()[5].get_center()
	var fx: FxTimeline = (s.rules as Rules).cast(_slot(s, "whisper"), inq.ground_pos, {"to": wall})
	t.check(fx != null and d._grid.walkable(inq.anchor), "a whisper into a wall is told to ground")
	CW._done(s)


## The law's edge (Leaving Is Prohibited): a man stepping out past the edge is set back onto it. Where that point is the tree's trunk or a wall, he is
## set on ground instead; without the rule the same cast sets him inside the trunk.
static func _law_edge(t) -> void:
	for rule_on in [false, true]:
		var s := _world("noleave", rule_on)
		var d: CubeDirector = s.d
		var crowd: Crowd = s.crowd
		var tree := d.maze.tree_at()
		var soldier: Person = (s.party as CubeParty).soldiers[0]
		var fx: FxTimeline = (s.rules as Rules).cast(_slot(s, "noleave"), tree + Vector2(2.5, 0.0))
		t.check(fx != null, "Leaving Is Prohibited casts in the Fight (rule %s)" % [rule_on])
		if fx != null:
			var inside_at := tree + Vector2(1.6, 1.6)
			soldier.ground_pos = inside_at
			fx._process(NoLeaveFx.T_SEAL + 0.1)
			fx._process(NoLeaveFx.JOIN_EVERY + 0.1)
			t.check(fx.bound.has(soldier), "he is inside the law (rule %s)" % [rule_on])
			soldier.ground_pos = tree + Vector2(-0.8, 0.0)  # out past the edge, the trunk between
			fx._process(0.1)
			crowd.step_people(0.05)
			var inside := not d._grid.walkable(soldier.ground_pos) and (d._grid.nearest_walkable(soldier.ground_pos, 2) == Vector2.INF or d._grid.nearest_walkable(soldier.ground_pos, 2).distance_to(soldier.ground_pos) > WalkGrid.CELL)
			if rule_on:
				t.check(not inside and d._grid.walkable(soldier.ground_pos), "set back on ground, not inside the trunk (%s)" % [soldier.ground_pos])
			else:
				t.check(inside or not d._grid.walkable(soldier.ground_pos), "control: without the rule the edge is the trunk (%s)" % [soldier.ground_pos])
			fx._process(fx.duration + 1.0)
		CW._done(s)


## Blight on a person sends him home sick (Person.send_home_sick) and, with no house in the Cube, in bed where he stands or on his way to the barracks yard.
## He is out of the party: a sick inquisitor is a gone one (his soldiers retreat, the party ends, the night returns to Plan), a sick soldier no longer
## holds the party open.
static func _blight(t) -> void:
	var s := _world("blight", true)
	var d: CubeDirector = s.d
	var party: CubeParty = s.party
	var inq: Person = s.inq
	var fx: FxTimeline = (s.rules as Rules).cast(_slot(s, "blight"), inq.ground_pos)
	t.check(fx != null, "Blight casts on the inquisitor in his corridor")
	if fx != null:
		fx._process(fx.duration + 0.5)
	t.check(inq.home_sick, "he falls ill and is sent home")
	var ended := CP._until(s, 200.0, func() -> bool: return party.ended())
	t.check(ended >= 0.0 and d.phase == CubeDirector.Phase.PLAN and not d.lit(), "a sick inquisitor is out of the party: it ends (%.0f s) and the night is back in Plan" % ended)
	CW._done(s)
	var s2 := _world("blight", true)
	var d2: CubeDirector = s2.d
	var party2: CubeParty = s2.party
	var man := party2.soldiers[0]
	var fx2: FxTimeline = (s2.rules as Rules).cast(_slot(s2, "blight"), man.ground_pos)
	t.check(fx2 != null, "Blight casts on a soldier")
	if fx2 != null:
		fx2._process(fx2.duration + 0.5)
	t.check(man.home_sick and not party2.members().has(man), "a sick soldier no longer counts as in the party")
	CW._done(s2)


## Discord confuses and Mind Whisper walks a soldier off for a while; neither takes him out of the party for good: when it wears off he is back at his
## work (not confused, not whispered, still counted, and walking to his place or standing at it).
static func _held_soldiers(t) -> void:
	for key in ["discord", "whisper"]:
		var s := _world(key, true)
		var d: CubeDirector = s.d
		var party: CubeParty = s.party
		var man := party.soldiers[0]
		var extra := {"to": man.ground_pos + Vector2(-3.0, 0.0)} if key == "whisper" else {}
		var fx: FxTimeline = (s.rules as Rules).cast(_slot(s, key), man.ground_pos, extra)
		t.check(fx != null, "%s casts on a soldier in his corridor" % key)
		if fx != null:
			fx._process(0.5)
		var held := man.mind == Person.Mind.CONFUSED or man.mind == Person.Mind.WHISPERED
		t.check(held, "%s holds him (%s)" % [key, Person.Mind.keys()[man.mind]])
		CP._run(s, 45.0)
		var back := is_instance_valid(man) and man.is_alive() and man.mind != Person.Mind.CONFUSED and man.mind != Person.Mind.WHISPERED and party.members().has(man)
		t.check(back, "%s wears off and the soldier is back in the party (%s)" % [key, Person.Mind.keys()[man.mind] if is_instance_valid(man) else "freed"])
		CW._done(s)


## Windfall: a line of heaps across a corridor bars it for its life like a Thornwall (§7.3), and when it goes the lane is open and every wall cell is as it was.
static func _windfall(t) -> void:
	var s := _world("windfall", true)
	var d: CubeDirector = s.d
	var grid: WalkGrid = s.grid
	var inq: Person = s.inq
	var walls := d.maze.walls()
	var none: Rect2 = walls[0]
	var before := CW._solid_count(grid, walls, none)
	var at := inq.ground_pos
	var fx: FxTimeline = (s.rules as Rules).cast(_slot(s, "windfall"), at, {"dir": Vector2(0, 1), "mode": "stone"})
	t.check(fx != null, "Windfall casts in the Fight")
	if fx != null:
		fx._process(WindfallFx.T_DROP + 0.5)
		t.check(CW._solid_count(grid, walls, none) >= before, "the heaps close ground and open no wall cell (%d -> %d)" % [before, CW._solid_count(grid, walls, none)])
		fx.end_now()
		fx._process(1.0)
		t.check(CW._solid_count(grid, walls, none) == before, "when the line is gone every wall cell is as it was (%d)" % CW._solid_count(grid, walls, none))
		t.check(grid.reaches(d.maze.entrance_spawns()[0], d.maze.tree_at()) and grid.reaches(d.maze.entrance_spawns()[1], d.maze.tree_at()),
			"and both entrances reach the tree again")
	CW._done(s)


## Raise the Dead in a Fight: a fallen soldier rises as a zombie that hunts the party's own men; the inquisitor dies, the soldiers retreat out of the
## entrance (freed by the party) and the zombies keep hunting through it. No script error (the runner counts one as a failure), and the party ends.
static func _raise(t) -> void:
	for at_ring in [false, true]:
		var s := _world("raise", true)
		var d: CubeDirector = s.d
		var party: CubeParty = s.party
		var field: EnemyField = s.field
		var rules: Rules = s.rules
		var body := party.soldiers[0]
		var spot := body.ground_pos
		if at_ring:
			for p in party.members():
				p.ground_pos = d.snap(d.maze.tree_at() + Vector2(2.4, 1.0))
		spot = body.ground_pos
		field.kill(body, &"mob")
		var fx: FxTimeline = rules.cast(_slot(s, "raise"), spot)
		t.check(fx != null, "Raise the Dead casts on a fallen soldier (ring %s)" % [at_ring])
		if fx != null:
			fx._process(RaiseTheDeadFx.T_RISE + 0.5)
		field.kill(party.inquisitor, &"mob")
		var ended := CP._until(s, 200.0, func() -> bool:
			if fx != null:
				fx._process(CP.DT)
			return party.ended())
		t.check(ended >= 0.0, "the party ends with zombies about (%.0f s)" % ended)
		CP._run(s, 20.0, func() -> void:
			if fx != null:
				fx._process(CP.DT))
		if fx != null:
			fx._process(fx.duration + 1.0)
		CW._done(s)


## The law's set-back moves a man at most LawZone.CARRIED: the send rule treats that as a nudge (ground only), so a set-back toward the tree never throws him
## out of the law; a real move toward the tree (3 units) is the flee rule's point.
static func _nudge(t) -> void:
	var s := _world("noleave", true)
	var d: CubeDirector = s.d
	var inq: Person = s.inq
	var path := d._grid.path(inq.ground_pos, d.maze.tree_at())
	var near := CubeDirector._along(path, 1.0)
	var far := CubeDirector._along(path, 3.0)
	t.check(d._send_rule(inq, near).distance_to(near) < 0.001, "a set-back of about 1.0 toward the tree stays where the law put it")
	t.check(d._send_rule(inq, far).distance_to(far) > 1.0, "a send of 3.0 toward the tree does not")
	CW._done(s)
