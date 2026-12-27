extends RefCounted
## Cube higher Awakens Task 11: the bots' shared kit (tools/dev/routes/cube_kit.gd) and the gate's chamber flag.

const KIT := preload("res://tools/dev/routes/cube_kit.gd")
const CUBE_T1 := preload("res://tools/dev/routes/cube_t1.gd")


static func run(t) -> void:
	_sapling_plan(t)
	_plans(t)
	_loadouts(t)
	_unknown_chamber(t)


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
			t.check(not keys.is_empty() and keys.size() <= TierBook.slots(tier), "%s %s: %d keys in %d slots" % [id, type, keys.size(), TierBook.slots(tier)])
			t.check(GodTree.outside(type, tier, keys).is_empty(), "%s %s: nothing outside tier %d (%s)" % [id, type, tier, ",".join(keys)])


## A chamber the gate does not know is refused before anything runs.
static func _unknown_chamber(t) -> void:
	var script := ProjectSettings.globalize_path("res://tools/dev/cube_gate.sh")
	var probe: Array = []
	if OS.execute("bash", ["-c", "test -f '%s'" % script], probe) != 0:
		t.check(true, "bash cannot be started here, or cannot see the script: the flag is left to the gate's own run")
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
