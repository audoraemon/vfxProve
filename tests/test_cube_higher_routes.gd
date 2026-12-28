extends RefCounted
## The higher chambers' per-type routes (higher Awakens Tasks 16 to 18; tools/dev/routes/cube_t2.gd, cube_t3.gd, cube_t4.gd): a policy lint,
## test_cube_routes' shape. A chamber whose route file does not exist yet is passed over, and says so. The gate itself (the six types winning,
## the none runs losing) is tools/dev/cube_gate.sh, not a suite.
##
## A route file has `const FILLED`, `static func plan(bc, ctx, type)` and `static func act(type, bc, ctx)`. Each type's keys are named in that
## type's own section, from a line "# --- <type>" to the next line starting "# ---"; code outside the six sections names no power key.
## A section may hand over to the Sapling's `CUBE_T1.act_<type>`, which counts as naming that type's two Tier 1 keys.

const CubeKit := preload("res://tools/dev/routes/cube_kit.gd")
const CubeRig := preload("res://tests/cube_rig.gd")
const Sapling := preload("res://tests/test_cube_routes.gd")

const CHAMBERS := [CubeChamber.T2, CubeChamber.T3, CubeChamber.T4]
## god_t1.gd's helpers that cast a key without the caller naming it.
const HELPERS := {"lift_out(": ["skylift"], "cast_mirror(": ["mirror"], "cast_amber(": ["noleave"], "amber_breath(": ["breath"]}
## Looks a policy may take in the first Plan before it has to have pressed Begin.
const PLAN_LOOKS := 8


static func run(t) -> void:
	for id: String in CHAMBERS:
		_loadouts(t, id)
		var path := "res://tools/dev/routes/%s.gd" % id
		if not FileAccess.file_exists(path):
			print("test_cube_higher_routes: %s passed over, no %s yet" % [id, path])
			continue
		var script := CubeKit.policy(id)
		var ok := script != null and script.can_instantiate()
		t.check(ok, "%s: the route file loads" % id)
		if not ok:
			continue
		if not _shape(t, id, script):
			continue
		_keys(t, id, FileAccess.get_file_as_string(path).replace("\r", ""))
		_plan(t, id, script)
	City.use(&"aldermere")


## Each type's loadout is its whole tree up to the chamber's tier (what a god's night brings), so it holds a key of that tier.
static func _loadouts(t, id: String) -> void:
	var tier := CubeChamber.for_id(id).tier
	for type: String in GodTree.RING:
		var keys := CubeKit.loadout(id, type)
		t.check(keys == GodTree.keys_for(type, tier) and keys.size() == 2 * tier, "%s %s: the loadout is the whole tree to Tier %d (%s)" % [id, type, tier, ",".join(keys)])
		t.check(Array(keys).any(func(k: String) -> bool: return int(GodTree.spot_of(k).get("tier", 0)) == tier), "%s %s: the loadout holds a Tier %d key" % [id, type, tier])


static func _shape(t, id: String, script: GDScript) -> bool:
	var methods := script.get_script_method_list().map(func(m: Dictionary) -> String: return m.name)
	var ok := true
	for name in ["plan", "act"]:
		t.check(name in methods, "%s: the route has %s()" % [id, name])
		ok = ok and name in methods
	var filled: Array = script.get_script_constant_map().get("FILLED", [])
	for type: String in GodTree.RING:
		t.check(type in filled, "%s: %s has a policy" % [id, type])
	t.check(filled.size() == GodTree.RING.size(), "%s: FILLED is exactly the six types (%d)" % [id, filled.size()])
	if ok:
		t.check(String(script.call("act", "nobody", null, {})) == "", "%s: an unknown type does nothing" % id)
	return ok


## Each type's section names only keys of its loadout, at least one of them of the chamber's own tier; the code outside names none.
static func _keys(t, id: String, src: String) -> void:
	var tier := CubeChamber.for_id(id).tier
	var sections := {}
	var shared := ""
	var type := ""
	for line in src.split("\n"):
		if line.begins_with("# ---"):
			var word := line.trim_prefix("# ---").strip_edges().get_slice(" ", 0).to_lower()
			type = word if word in GodTree.RING else ""
		if line.strip_edges().begins_with("#"):
			continue
		if type == "":
			shared += line + "\n"
		else:
			sections[type] = String(sections.get(type, "")) + line + "\n"
	var stray := _named(shared)
	t.check(stray.is_empty(), "%s: no power key is named outside the types' sections (%s)" % [id, ",".join(stray)])
	t.check(not src.contains("GOD.FILL") and not src.contains("GOD.is_fill"), "%s: no filler cast" % id)
	for ty: String in GodTree.RING:
		t.check(sections.has(ty), "%s: %s has its own section (# --- %s)" % [id, ty, ty])
		var used := _named(String(sections.get(ty, "")))
		var own := CubeKit.loadout(id, ty)
		var bad := Array(used).filter(func(k: String) -> bool: return not own.has(k))
		t.check(bad.is_empty(), "%s %s: names only its loadout's keys (outside %s: %s)" % [id, ty, ",".join(own), ",".join(bad)])
		t.check(Array(used).any(func(k: String) -> bool: return own.has(k) and int(GodTree.spot_of(k).tier) == tier),
			"%s %s: uses a Tier %d key (names %s)" % [id, ty, tier, ",".join(used)])


## The power keys `code` names: a quoted key (not a &"name"), `slots.<key>`, a helper that casts one, or a handover to the Sapling's policy.
static func _named(code: String) -> PackedStringArray:
	var out := PackedStringArray()
	var all := PowerBook.keys()
	for rx in ['(?<!&)"(\\w+)(?::\\w+)?"', 'slots\\.(\\w+)']:
		for m in RegEx.create_from_string(rx).search_all(code):
			var key := m.get_string(1)
			if all.has(key) and not out.has(key):
				out.append(key)
	var implied: Array = []
	for helper: String in HELPERS:
		if code.contains(helper):
			implied.append_array(HELPERS[helper])
	for m in RegEx.create_from_string('CUBE_T1\\.act_(\\w+)\\(').search_all(code):
		implied.append_array(GodTree.keys_for(m.get_string(1), 1))
	for key: String in implied:
		if not out.has(key):
			out.append(key)
	return out


## The first Plan of each type: a legal set of gates and Begin.
static func _plan(t, id: String, script: GDScript) -> void:
	for type: String in GodTree.RING:
		var keys := CubeKit.loadout(id, type)
		var s := CubeRig.world(id, keys)
		var d: CubeDirector = s.d
		var slots := {}
		for i in keys.size():
			slots[String(keys[i])] = i
		var ctx := {"rules": s.rules, "slots": slots, "d": d, "crowd": s.crowd, "memo": {}, "mission": null}
		var did := PackedStringArray()
		for look in PLAN_LOOKS:
			if d.phase != CubeDirector.Phase.PLAN:
				break
			did.append(String(script.call("act", type, Sapling.FakeBc.new(), ctx)))
		t.check(d.phase == CubeDirector.Phase.FIGHT and d.party() != null, "%s %s: the Plan begins the Fight (%s)" % [id, type, "; ".join(did)])
		var raised: Array[int] = []
		for i in d.raised.size():
			if d.raised[i]:
				raised.append(i)
		t.check(raised.size() <= d.chamber.stones and d.maze.reaches_with(raised), "%s %s: the Plan's gates are a legal set (%s)" % [id, type, raised])
		CubeRig.done(s)
