extends RefCounted
## Cube higher Awakens Task 11: the bots' shared kit (tools/dev/routes/cube_kit.gd) and the gate's chamber flag.

const KIT := preload("res://tools/dev/routes/cube_kit.gd")
const CUBE_T1 := preload("res://tools/dev/routes/cube_t1.gd")
const RIG := preload("res://tests/cube_rig.gd")


static func run(t) -> void:
	_sapling_plan(t)
	_plans(t)
	_loadouts(t)
	_unknown_chamber(t)
	_refusals(t)
	_seal(t)
	_body(t)


## In The Sapling the kit plans as its own policy does, for either door.
static func _sapling_plan(t) -> void:
	for entrance: int in [0, 1]:
		var want := CUBE_T1.plan_gates("ruin", entrance)
		var got := KIT.plan_gates(CubeChamber.T1, [entrance])
		t.check(got == want, "cube_t1 door %d: the kit raises %s, cube_t1.gd %s" % [entrance, str(got), str(want)])


static func _plans(t) -> void:
	for id: String in [CubeChamber.T2, CubeChamber.T3, CubeChamber.T4]:
		var chamber := CubeChamber.for_id(id)
		var maze := CubeMaze.of(chamber)
		for n in chamber.parties.size():
			var entrances := []
			for g in chamber.groups_at(n):
				if not entrances.has(int(g.entrance)):
					entrances.append(int(g.entrance))
			var set := KIT.plan_gates(id, entrances)
			t.check(not set.is_empty() and set.size() <= chamber.stones and maze.reaches_with(set),
				"%s wave %d: %s is legal and within %d stones" % [id, n + 1, str(set), chamber.stones])
			var gain := 0.0
			var gains := maze.road_gains(set)
			for e: int in entrances:
				gain += gains[e]
			t.check(gain > float(entrances.size()) + 0.0001, "%s wave %d: its doors' roads are longer (%.2f over %d)" % [id, n + 1, gain, entrances.size()])


static func _loadouts(t) -> void:
	for id: String in CubeChamber.IDS:
		var tier := CubeChamber.for_id(id).tier
		for type: String in GodTree.RING:
			var keys := KIT.loadout(id, type)
			t.check(keys == GodTree.keys_for(type, tier) and keys.size() == 2 * tier, "%s %s: the whole tree to tier %d (%s)" % [id, type, tier, ",".join(keys)])
			t.check(GodTree.outside(type, tier, keys).is_empty(), "%s %s: nothing outside tier %d (%s)" % [id, type, tier, ",".join(keys)])


## What behaviour_check refuses a Cube run for.
static func _refusals(t) -> void:
	for id: String in [CubeChamber.T2, CubeChamber.T3, CubeChamber.T4]:
		var tier := CubeChamber.for_id(id).tier
		t.check(KIT.refusal(id, "ruin:%d" % tier) == "", "%s takes a tier %d god" % [id, tier])
		for god: String in ["ruin:%d" % (tier - 1), "ruin:%d" % (tier + 1), "ruin"]:
			t.check(KIT.refusal(id, god).contains("chamber_tier=%d" % tier), "%s refuses --god=%s" % [id, god])
	t.check(KIT.refusal(CubeChamber.T2, "ruin:2", "tornado,scatter") == "", "the type's own keys are probed")
	t.check(KIT.refusal(CubeChamber.T3, "passage:3", "deep:x,mirror") == "", "a mode after a key is no part of its name")
	for keys: String in ["tornadoo", "tornado,solaris", "eminent"]:
		t.check(KIT.refusal(CubeChamber.T2, "ruin:2", keys).contains("probe_keys=" + keys), "cube_t2 ruin:2 refuses --probe-keys=%s" % keys)
	t.check(KIT.refusal(CubeChamber.T1, "ruin:1", "tornado").contains("probe_keys"), "cube_t1 refuses a key above its tier")


## The probe's sealed= counter: a blocker across a door's lane shuts the road, and the stretch is counted until it is lifted.
static func _seal(t) -> void:
	var s := RIG.world(CubeChamber.T2)
	var d: CubeDirector = s.d
	var grid: WalkGrid = s.grid
	var stone := d.snap(d.maze.stone_at())
	var seal := {"run": 0.0, "longest": 0.0}
	t.check(not KIT.road_shut(d, grid, stone), "every door has its road to start with")
	var lane := d.maze.lanes()[0]  # the west door's: it runs along x to the maze's edge
	var bar := Rect2(lane.end.x - 3.0, lane.position.y - 1.0, 1.0, lane.size.y + 2.0)
	grid.stamp(bar, true)
	t.check(KIT.road_shut(d, grid, stone), "a blocker across the west lane shuts the road")
	for i in 3:
		KIT.seal_step(seal, KIT.road_shut(d, grid, stone), 0.5)
	grid.stamp(bar, false)
	KIT.seal_step(seal, KIT.road_shut(d, grid, stone), 0.5)
	t.check(is_equal_approx(float(seal.longest), 1.5) and float(seal.run) == 0.0, "1.5 s shut was counted, then open (%s)" % str(seal))
	RIG.done(s)


## A staged death never takes a rule's man, however near the spot he stands.
static func _body(t) -> void:
	var s := RIG.world(CubeChamber.T4)
	var d: CubeDirector = s.d
	d.lone = true
	var groups: Array[Dictionary] = [{"entrance": 0, "soldiers": 3, "bearer": true, "breaker": true}]
	RIG.wave(s, groups)
	d.begin()
	RIG.step(s, 2.0)
	var men := KIT.rule_men(d)
	t.check(men.size() == 3, "the inquisitor, the bearer and the breaker (%d)" % men.size())
	var spot := d.maze.tree_at()
	for p in men:
		p.ground_pos = spot
	var body := KIT.body_pick(d, spot)
	t.check(body != null and not men.has(body) and d.party().soldiers.has(body), "the body is a plain soldier, not a rule's man")
	for p in d.party().soldiers:
		if not men.has(p):
			s.field.kill(p, &"mob")
	body = KIT.body_pick(d, spot)
	t.check(body != null and d.believers.all().has(body), "with no plain soldier left it is a believer")
	RIG.done(s)


## A chamber the gate does not know is refused before anything runs.
static func _unknown_chamber(t) -> void:
	var script := ProjectSettings.globalize_path("res://tools/dev/cube_gate.sh")
	var probe: Array = []
	if OS.execute("bash", ["-c", "test -f '%s'" % script], probe) != 0:
		t.check(false, "bash cannot be started here, or cannot see %s: the --chamber flag is NOT checked" % script)
		return
	var out: Array = []
	var code := OS.execute("bash", [script, "--chamber=cube_t9", "--judge=nowhere"], out, true)
	var said := "".join(out)
	t.check(code == 2 and said.contains("cube_t9"), "cube_gate.sh --chamber=cube_t9 exits 2 and names it (exit %d: %s)" % [code, said.strip_edges()])
	# A chamber it knows is judged under its own name and tier (an empty folder: every type is missing).
	var dir := "user://test_cube_tools_judge"
	DirAccess.make_dir_recursive_absolute(dir)
	out = []
	code = OS.execute("bash", [script, "--chamber=cube_t3", "--judge=" + ProjectSettings.globalize_path(dir)], out, true)
	said = "".join(out)
	t.check(code == 1 and said.contains("cube_t3.ruin.txt") and said.contains("cube_gate tier=3 pass=0/6"),
		"cube_gate.sh --chamber=cube_t3 judges cube_t3 (exit %d: %s)" % [code, said.strip_edges()])
	DirAccess.remove_absolute(dir)
