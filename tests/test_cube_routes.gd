extends RefCounted
## The Cube's per-type routes (Cube Awaken Task 12; tools/dev/routes/cube_t1.gd): a policy lint. All six types have one; each casts only the two Tier 1 keys of
## its type (a source scan, as test_god_routes does); no filler cast remains; the Plan's gate set is a legal one; a Plan look raises the gates and presses Begin.
## The gate itself (the six types winning, the none runs losing) is tools/dev/cube_gate.sh, not a suite.

const CUBE_T1 := preload("res://tools/dev/routes/cube_t1.gd")
const CD := preload("res://tests/test_cube_director.gd")
const GodT1 := preload("res://tools/dev/routes/god_t1.gd")
const PATH := "res://tools/dev/routes/cube_t1.gd"


## What behaviour_check hands a policy: only `_slot_ready` is used in a Plan look.
class FakeBc:
	extends RefCounted

	func _slot_ready(rules: Rules, slots: Dictionary, key: String) -> bool:
		return slots.has(key) and rules.refusal(int(slots[key])) == ""

	func _slot_wait(rules: Rules, slots: Dictionary, key: String) -> float:
		return rules.cooldown_left(int(slots[key])) if slots.has(key) else INF


static func run(t) -> void:
	_filled(t)
	_keys(t)
	_gates(t)
	_plan(t)
	City.use(&"aldermere")


static func _filled(t) -> void:
	for type: String in GodTree.RING:
		t.check(type in CUBE_T1.FILLED, "%s has a Cube policy" % type)
	t.check(CUBE_T1.FILLED.size() == GodTree.RING.size(), "FILLED is exactly the six types (%d)" % CUBE_T1.FILLED.size())
	t.check(CUBE_T1.act("nobody", null, {}) == "", "an unknown type does nothing")


## Each act_<type> casts, and asks for, only keys of its type's Tier 1 pair; no filler cast (GodT1.FILL) is anywhere in the file.
static func _keys(t) -> void:
	var src := FileAccess.get_file_as_string(PATH).replace("\r", "")
	t.check(not src.contains('"' + GodT1.FILL), "no filler cast (\"%s\") in the Cube policies" % GodT1.FILL)
	t.check(not src.contains("GOD.FILL") and not src.contains("GOD.is_fill"), "no filler helper is used")
	var all_keys := {}
	for type: String in GodTree.RING:
		for k in GodTree.keys_for(type, 1):
			all_keys[String(k)] = type
	for type: String in GodTree.RING:
		var from := src.find("static func act_%s(" % type)
		t.check(from >= 0, "act_%s exists" % type)
		var to := src.find("\n# ---", from)
		var body := src.substr(from, to - from if to > from else src.length() - from)
		var own := GodTree.keys_for(type, 1)
		var used := PackedStringArray()
		for rx in ['_cast\\(ctx, "(\\w+)"', 'ready\\(bc, ctx, "(\\w+)"']:
			var re := RegEx.create_from_string(rx)
			for m in re.search_all(body):
				var key := m.get_string(1)
				if not used.has(key):
					used.append(key)
		var bad := PackedStringArray()
		for k in used:
			if not own.has(k):
				bad.append(k)
		t.check(bad.is_empty(), "act_%s uses only %s (uses %s; outside: %s)" % [type, ",".join(own), ",".join(used), ",".join(bad)])
		# Decree casts its keys through the shared amber helpers (cast_amber / amber_breath): its pair is the cell and the breath.
		t.check(not used.is_empty() or type == "decree", "act_%s casts something of its own" % type)
		for k in own:
			t.check(all_keys[String(k)] == type, "%s is a %s key" % [k, type])


## The Plan's set is a legal one: at most the chamber's stones, the clearing still reachable from both entrances and both Believer Gates, and the same twice.
static func _gates(t) -> void:
	var chamber := CubeChamber.for_id(CubeChamber.T1)
	var maze := CubeMaze.of(chamber)
	for type: String in GodTree.RING:
		var set := CUBE_T1.plan_gates(type)
		t.check(not set.is_empty() and set.size() <= chamber.stones and maze.reaches_with(set), "%s: plan_gates %s is a legal set" % [type, set])
		t.check(set == CUBE_T1.plan_gates(type) and CUBE_T1.plan_gates(type, 1) == CUBE_T1.plan_gates(type, 1), "%s: plan_gates is the same every time" % type)
	var longest := [0, 0]
	for set: Array in maze.legal_sets(chamber.stones):
		for k in 2:
			longest[k] = maxi(longest[k], int(maze.steps_with(set)[k]))
	for k in 2:
		t.check(maze.steps_with(CUBE_T1.plan_gates("ruin", k))[k] == longest[k], "the Plan's set for a wave from entrance %d gives the longest road of any legal set (%d cells)" % [k, longest[k]])


## A Plan look of each type raises the Plan's gates, presses Begin and sends the first party; the state line has its shape.
static func _plan(t) -> void:
	for type: String in GodTree.RING:
		var keys := GodTree.keys_for(type, 1)
		var s := CD._world(keys)
		var d: CubeDirector = s.d
		var rules: Rules = s.rules
		var slots := {}
		for i in keys.size():
			slots[String(keys[i])] = i
		var ctx := {"rules": rules, "slots": slots, "d": d, "crowd": s.crowd, "memo": {}, "mission": null}
		var did := CUBE_T1.act(type, FakeBc.new(), ctx)
		var raised: Array[int] = []
		for i in d.raised.size():
			if d.raised[i]:
				raised.append(i)
		t.check(did.begins_with("plan: begin") and d.phase == CubeDirector.Phase.FIGHT and d.party() != null, "%s: the Plan look begins the Fight (%s)" % [type, did])
		t.check(raised == CUBE_T1.plan_gates(type), "%s: the Plan's gates stand (%s)" % [type, raised])
		var line: String = CUBE_T1.state(null, ctx)
		var re := RegEx.create_from_string("^growth=\\d+ lit=(true|false) party=\\d+/\\d+ chanting=\\d+ reserve=\\d+ phase=\\w+$")
		t.check(re.search(line) != null, "%s: the state line has its shape (%s)" % [type, line])
		CD._done(s)
	var s2 := CD._world()
	var ctx2 := {"rules": s2.rules, "slots": {}, "d": s2.d, "crowd": s2.crowd, "memo": {}, "mission": null}
	t.check(CUBE_T1.act_none(null, ctx2) == "plan: begin" and (s2.d as CubeDirector).phase == CubeDirector.Phase.FIGHT, "none: Begin and nothing else")
	t.check(CUBE_T1.act_none(null, ctx2) == "", "none: nothing in the Fight")
	CD._done(s2)
