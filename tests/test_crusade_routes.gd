extends RefCounted
## The Crusade's per-type routes (Crusade War Task 9; tools/dev/routes/crusade.gd): a policy lint. All six types have one; each casts only the two Tier 1 keys of its
## type (a source scan, as test_cube_routes does); no filler cast: every cast is aimed at something it can change (CW-G1b); none casts nothing; a policy reads only what the world shows (no director internals);
## on a real battle each type casts something of its own in the first seconds, and nothing outside its pair. The gate itself (the six types winning, the none runs losing,
## the median) is tools/dev/crusade_gate.sh, not a suite.

const ROUTES := preload("res://tools/dev/routes/crusade.gd")
const TD := preload("res://tests/test_crusade_director.gd")
const GodT1 := preload("res://tools/dev/routes/god_t1.gd")
const PATH := "res://tools/dev/routes/crusade.gd"


## What behaviour_check hands a policy: the slot test.
class FakeBc:
	extends RefCounted

	func _slot_ready(rules: Rules, slots: Dictionary, key: String) -> bool:
		return slots.has(key) and rules.refusal(int(slots[key])) == ""

	func _slot_wait(rules: Rules, slots: Dictionary, key: String) -> float:
		return rules.cooldown_left(int(slots[key])) if slots.has(key) else INF


static func run(t) -> void:
	_filled(t)
	_keys(t)
	_reads(t)
	_none(t)
	_battle(t)
	City.use(&"aldermere")


static func _filled(t) -> void:
	for type: String in GodTree.RING:
		t.check(type in ROUTES.FILLED, "%s has a Crusade policy" % type)
	t.check(ROUTES.FILLED.size() == GodTree.RING.size(), "FILLED is exactly the six types (%d)" % ROUTES.FILLED.size())
	t.check(ROUTES.act("nobody", null, {}) == "", "an unknown type does nothing")


## The source of one policy: from its `static func act_<type>(` to the next section rule or function that is not its own.
static func _body(src: String, type: String) -> String:
	var from := src.find("static func act_%s(" % type)
	if from < 0:
		return ""
	var to := src.find("\n# ---", from)
	return src.substr(from, to - from if to > from else src.length() - from)


## Each act_<type> casts, and asks for, only keys of its type's Tier 1 pair; no filler cast (GodT1.FILL) is anywhere in the file.
static func _keys(t) -> void:
	var src := FileAccess.get_file_as_string(PATH).replace("\r", "")
	t.check(not src.contains('"' + GodT1.FILL), "no filler cast (\"%s\") in the Crusade policies" % GodT1.FILL)
	t.check(not src.contains("GOD.FILL") and not src.contains("GOD.is_fill"), "no filler helper is used")
	for type: String in GodTree.RING:
		var body := _body(src, type)
		t.check(body != "", "act_%s exists" % type)
		var own := GodTree.keys_for(type, 1)
		var used := PackedStringArray()
		for rx in ['_cast\\(ctx, "(\\w+)"', 'ready\\(bc, ctx, "(\\w+)"', 'champion_work\\(bc, ctx, "(\\w+)"', 'squad_work\\(bc, ctx, "(\\w+)"', 'front_work\\(bc, ctx, "(\\w+)"', 'open_one\\(d, "(\\w+)"', 'densest\\(d, "(\\w+)"',
				'cast_refusal\\("(\\w+)"']:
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
		# Decree casts its pair through the shared amber helpers (cast_amber / amber_breath): its pair is the cell and the breath.
		t.check(not used.is_empty() or type == "decree", "act_%s casts something of its own" % type)
		for k in own:
			t.check(GodTree.keys_for(type, 1).has(k), "%s is a %s key" % [k, type])


## A policy reads what the world shows: the director's public reads, the tags' targets, the ram and the Champion's own methods; never a private member of the director,
## the ram or a squad (`_role`, `_fig`, `_stage`, `_routes`...). The crowd's walk grid comes through its public accessor.
static func _reads(t) -> void:
	var src := FileAccess.get_file_as_string(PATH).replace("\r", "")
	var re := RegEx.create_from_string("\\b(?:d|ram|champion|sq|r|ctx\\.d|ctx\\.crowd|c|p|q)\\._[a-z]\\w*")
	var hits := PackedStringArray()
	for m in re.search_all(src):
		hits.append(m.get_string())
	t.check(hits.is_empty(), "the policies touch no private member (%s)" % ",".join(hits))
	t.check(not src.contains("get_node") and not src.contains("get_tree"), "no scene-tree reach-in")


## The no-op player casts nothing, at any look, and the state line has its shape.
static func _none(t) -> void:
	var s := TD._world(1)
	var rules: Rules = s.rules
	var casts: Array[String] = []
	rules.cast_made.connect(func(_slot: int, key: String, _at: Vector2) -> void: casts.append(key))
	var ctx := {"rules": rules, "slots": {}, "d": s.d, "crowd": s.crowd, "memo": {}, "mission": null}
	for i in 30:
		TD._run(s, 1.0)
		if i % 10 == 0:
			t.check(ROUTES.act_none(null, ctx) == "", "none: nothing at %d s" % i)
	t.check(casts.is_empty(), "none: no cast in 30 s")
	var line: String = ROUTES.state(null, ctx)
	var re := RegEx.create_from_string("^ram=(\\d+ gate=\\d+|gone gate=-) ours=\\d+ theirs=\\d+ figs=\\d+/\\d+ priests=\\d+ bearers=\\d+ gap=\\d+ champ=(up|dead|none)$")
	t.check(re.search(line) != null, "the state line has its shape (%s)" % line)
	TD._done(s)


## On a real battle each type's policy, looked at every 0.1 s for 12 s with the type's own keys, casts at least once and only its own two keys.
static func _battle(t) -> void:
	for type: String in GodTree.RING:
		var keys := GodTree.keys_for(type, 1)
		var s := TD._world(1)
		var d: CrusadeDirector = s.d
		var rules: Rules = s.rules
		rules.free_play = true
		rules.loadout = PackedStringArray(keys)
		rules.caster = func(_sc: GDScript, _g: Vector2, _e: Dictionary) -> FxTimeline: return FxTimeline.new()
		var slots := {}
		for i in keys.size():
			slots[String(keys[i])] = i
		var casts: Array[String] = []
		var aimless := PackedStringArray()
		rules.cast_made.connect(func(_slot: int, key: String, at: Vector2) -> void:
			casts.append(key)
			var hit := is_instance_valid(d.ram) and d.ram.ground_pos.distance_to(at) <= 4.0
			for sq in d.halcyon:
				for p in sq.members():
					hit = hit or p.ground_pos.distance_to(at) <= 3.0
			if not hit:
				aimless.append("%s at %s" % [key, str(at)]))
		var ctx := {"rules": rules, "slots": slots, "d": d, "crowd": s.crowd, "memo": {}, "mission": null}
		var did := PackedStringArray()
		for i in 120:
			TD._run(s, 0.1)
			var one: String = ROUTES.act(type, FakeBc.new(), ctx)
			if one != "":
				did.append(one)
		var outside := PackedStringArray()
		for k in casts:
			if not keys.has(k) and not outside.has(k):
				outside.append(k)
		t.check(not casts.is_empty(), "%s: the policy casts within 12 s (%s)" % [type, ",".join(did.slice(0, 2))])
		t.check(outside.is_empty(), "%s: only its own pair is cast (outside: %s)" % [type, ",".join(outside)])
		t.check(aimless.is_empty(), "%s: every cast is aimed at a crusader or the ram, so each can change something (%d casts; aimless: %s)" % [type, casts.size(), ",".join(aimless)])
		TD._done(s)
