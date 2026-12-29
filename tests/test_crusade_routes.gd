extends RefCounted
## The Crusade's per-type routes (Crusade War Task 9; tools/dev/routes/crusade.gd): a policy lint. All six types have one; each casts only the two Tier 1 keys of its
## type (a source scan, as test_cube_routes does); no filler cast: every cast is aimed at something it can change (CW-G1b); none casts nothing; a policy reads only what the world shows (no director internals);
## on a real battle each type casts something of its own in the first seconds, and nothing outside its pair. The gate itself (the six types winning, the none runs losing,
## the median) is tools/dev/crusade_gate.sh, not a suite.

const ROUTES := preload("res://tools/dev/routes/crusade.gd")
const TD := preload("res://tests/test_crusade_director.gd")
const GodT1 := preload("res://tools/dev/routes/god_t1.gd")
const TOOLS := preload("res://tests/test_crusade_tools.gd")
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
	_deploys(t)
	_keys(t)
	_ruin_banks(t)
	_death_graves(t)
	_death_banks(t)
	_last_fall(t)
	_reads(t)
	_none(t)
	_battle(t)
	_answers(t)
	_gate_fixes(t)
	_haz(t)
	City.use(&"aldermere")


static func _filled(t) -> void:
	for type: String in GodTree.RING:
		t.check(type in ROUTES.FILLED, "%s has a Crusade policy" % type)
	t.check(ROUTES.FILLED.size() == GodTree.RING.size(), "FILLED is exactly the six types (%d)" % ROUTES.FILLED.size())
	t.check(ROUTES.act("nobody", null, {}) == "", "an unknown type does nothing")


## Crusade War 4 (D1): the scripted deploys are gone (the captains choose); the routes keep their pots.
static func _deploys(t) -> void:
	var methods := []
	var sc: Script = ROUTES
	for m: Dictionary in sc.get_script_method_list():
		methods.append(String(m.name))
	t.check(not methods.has("deploy_for") and not sc.get_script_constant_map().has("DEPLOYS"), "no deploy_for and no DEPLOYS table")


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
				'cast_refusal\\("(\\w+)"', 'engine_work\\(bc, ctx, "(\\w+)"', 'crew_work\\(bc, ctx, "(\\w+)"', 'captain_work\\(bc, ctx, "(\\w+)"', 'rider_single\\(bc, ctx, "(\\w+)"',
				'rider_work\\(bc, ctx, "(\\w+)"', 'pot_work\\(bc, ctx, "(\\w+)"']:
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
	var re := RegEx.create_from_string("^ram=(\\d+ gate=\\d+|gone gate=-) ours=\\d+ theirs=\\d+ figs=\\d+/\\d+ priests=\\d+ bearers=\\d+ gap=\\d+ champ=(up|dead|none) call=-?[\\d.]+ out=-?[\\d.]+ open=-?[\\d.]+ how=\\S+ wait=[\\d.]+ fell=-?[\\d.]+$")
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


## Each type answers the tools its level brings (spec 6.5): on the pocket War Field of the level, staged where the tool calls for an answer (the tower 20 units from its dock, the catapult
## emplaced, the riders ridden in; the standard bearers gone so the policy has nothing else to do), the type's policy looked at once with a caster that makes nothing says the words of its
## answer. [type, level, stage, a word of the answer].
static func _answers(t) -> void:
	var cases := [["ruin", 2, "tower", "the tower"], ["veil", 2, "tower", "the tower"], ["passage", 2, "tower", "the tower"], ["death", 2, "tower", "crewman of the tower"],
		["dominion", 2, "tower", "crewman at"], ["ruin", 3, "catapult", "the catapult"], ["veil", 3, "catapult", "the catapult"], ["passage", 3, "catapult", "the catapult"],
		["death", 3, "catapult", "crewman of the catapult"], ["dominion", 3, "catapult", "crewman at"], ["veil", 4, "riders", "rider"], ["death", 4, "riders", "rider"],
		["dominion", 4, "riders", "riders' captain"], ["ruin", 4, "riders", "riders"], ["passage", 4, "riders", "riders"]]
	for c: Array in cases:
		var type: String = c[0]
		var keys := GodTree.keys_for(type, 1)
		var s := TOOLS._world(int(c[1]))
		var d: CrusadeDirector = s.d
		var rules: Rules = s.rules
		rules.free_play = true
		rules.loadout = PackedStringArray(keys)
		rules.caster = func(_sc: GDScript, _g: Vector2, _e: Dictionary) -> FxTimeline: return FxTimeline.new()
		var slots := {}
		for i in keys.size():
			slots[String(keys[i])] = i
		var ctx := {"rules": rules, "slots": slots, "d": d, "crowd": s.crowd, "memo": {}, "mission": null}
		match String(c[2]):
			"tower":
				TOOLS._go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
				TOOLS._roll_tower(d, 20.0)
				TOOLS._go(s, 0.5)  # a step, so the tower's pace (WarPace, CW3 Task 1) is set and its ETA is real
			"catapult":
				TOOLS._go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
				var cat := d.catapult
				cat._s = cat._road_end_s - 0.05
				cat.ground_pos = cat._point_on(cat._road, cat._s)
				for p in cat.crew:
					p.ground_pos = cat.ground_pos
					p._sync_position()
				TOOLS._go(s, 1.0)
			"riders":
				TOOLS._go(s, WarRiders.RIDERS_AT + 3.0)
		d.bearers.clear()
		d.priests.clear()
		d.sanctum._priests.clear()  # (the priests' rings hold a cast at the wall off; none stands in this staging)
		d.sanctum._rings.clear()
		TOOLS._wreck_ram(d)
		d.morale.ours = WarMorale.START  # (nor does our line give way: Death raises for that before it answers a tool)
		var one: String = ROUTES.act(type, FakeBc.new(), ctx)
		t.check(one.contains(String(c[3])), "%s at level %d, the %s staged: answers with \"%s\" (did: %s)" % [type, int(c[1]), c[2], c[3], one])
		TOOLS._done(s)


## Crusade War 3 Task 11 (the gate's policy fixes): a ctx for one key of a type in a level-1 world.
static func _ctx_for(s: Dictionary, type: String, only: Array) -> Dictionary:
	var keys := GodTree.keys_for(type, 1)
	var rules: Rules = s.rules
	rules.free_play = true
	rules.loadout = PackedStringArray(keys)
	rules.caster = func(_sc: GDScript, _g: Vector2, _e: Dictionary) -> FxTimeline: return FxTimeline.new()
	var slots := {}
	for i in keys.size():
		if String(keys[i]) in only:
			slots[String(keys[i])] = i
	return {"rules": rules, "slots": slots, "d": s.d, "crowd": s.crowd, "memo": {}, "mission": null}


static func _gate_fixes(t) -> void:
	# Passage lifts only a mark with at most LIFT_LONE of Halcyon's within the beam: a crowd is not set down in our spears (seed 3 at the ford, seeds 2 and 3 on the hill)
	var s := TOOLS._world(1)
	var d: CrusadeDirector = s.d
	TOOLS._go(s, 0.5)
	var lone := false
	var crowded := false
	for m in ROUTES.marks(d):
		if ROUTES.neighbours(d, m) <= ROUTES.LIFT_LONE:
			lone = true
		else:
			crowded = true
	var one: String = ROUTES.act("passage", FakeBc.new(), _ctx_for(s, "passage", ["skylift"]))
	t.check(one.begins_with("skylift the") == lone, "passage lifts a mark exactly when one stands with at most %d about him (lone %s, crowded %s, did: %s)" % [ROUTES.LIFT_LONE, lone, crowded, one])
	t.check(ROUTES.neighbours(d, d.bearers[0]) >= 0 and ROUTES.LIFT_LONE >= 1, "neighbours counts figures within the beam")
	TOOLS._done(s)
	# the champion is down only after wave 3 came and he is gone
	var c := TOOLS._world(1)
	t.check(not ROUTES.champion_down(c.d), "before wave 3 the Champion is not 'down'")
	TOOLS._go(c, CrusadeDirector.CHAMPION_AT + 3.0)
	var alive_champ: bool = ROUTES.champion(c.d) != null
	t.check(ROUTES.champion_down(c.d) == (not alive_champ), "after wave 3 the Champion is down exactly when he stands no more")
	TOOLS._done(c)
	# Death fells the Champion before it marks any crew, and marks the ram's crew once he is down
	var w := TOOLS._world(1)
	TOOLS._go(w, CrusadeDirector.CHAMPION_AT + 6.0)
	w.d.bearers.clear()
	w.d.priests.clear()
	w.d.sanctum._priests.clear()
	w.d.sanctum._rings.clear()
	var dm: String = ROUTES.act("death", FakeBc.new(), _ctx_for(w, "death", ["deathmark"]))
	t.check(ROUTES.champion(w.d) == null or dm.contains("champion"), "death marks the Champion first when he rides (did: %s)" % dm)
	TOOLS._done(w)


## Crusade War 4 (Z1, the haz set): `act_ruin_haz` casts only Ruin's keys up to Tier 3 and at least Solaris, Smite, Ember and Tornado (a source scan of its section); on a real
## battle with those keys every cast is aimed at something it changes (a crusader, the ram, or the ford a block is nearing: CW-G1b by effect); `act_solaris_once` casts exactly
## once, Solaris, on the ford, and nothing else.
static func _haz(t) -> void:
	var src := FileAccess.get_file_as_string(PATH).replace("\r", "")
	var from := src.find("# --- ruin over a pit")
	var to := src.find("\n# ---", from + 10)
	var body := src.substr(from, to - from) if from >= 0 and to > from else ""
	t.check(body.contains("static func act_ruin_haz(") and body.contains("static func act_solaris_once("), "the haz section has act_ruin_haz and act_solaris_once")
	var own := GodTree.keys_for("ruin", 3)
	var used := PackedStringArray()
	var re := RegEx.create_from_string('(?:_cast\\(ctx, |ready\\(bc, ctx, |_work\\(bc, ctx, |densest\\(d, )"(\\w+)"')
	for m in re.search_all(body):
		if not used.has(m.get_string(1)):
			used.append(m.get_string(1))
	var bad := PackedStringArray()
	for k in used:
		if not own.has(k):
			bad.append(k)
	t.check(bad.is_empty() and used.has("solaris") and used.has("tornado") and used.has("smite") and used.has("ember"),
		"the haz policies use Ruin's keys up to Tier 3: solaris, smite, ember, tornado (uses %s; outside: %s)" % [",".join(used), ",".join(bad)])
	for which in ["haz", "once"]:
		var s := TD._world(1)
		var d: CrusadeDirector = s.d
		var rules: Rules = s.rules
		rules.free_play = true
		rules.loadout = PackedStringArray(own)
		var cool := PackedFloat32Array()
		cool.resize(own.size())
		cool.fill(0.0)
		rules._cooldowns = cool  # (the world's Rules sized its cooldowns for the mission's own loadout)
		var made: Array[FxTimeline] = []
		rules.caster = func(_sc: GDScript, _g: Vector2, _e: Dictionary) -> FxTimeline:  # a finished stand-in: one cataclysm at a time would hold every later cast
			var fx := FxTimeline.new()
			fx.finished = true
			made.append(fx)
			return fx
		var slots := {}
		for i in own.size():
			slots[String(own[i])] = i
		var casts: Array[String] = []
		var aimless := PackedStringArray()
		var on_ford := [0]  # (an Array: a lambda holds a copy of an int)
		rules.cast_made.connect(func(_slot: int, key: String, at: Vector2) -> void:
			casts.append(key)
			var hit := is_instance_valid(d.ram) and d.ram.ground_pos.distance_to(at) <= 4.0
			for sq in d.halcyon:
				for p in sq.members():
					hit = hit or p.ground_pos.distance_to(at) <= 3.0
			if key == "solaris" and at.distance_to(ROUTES.ford_mid(d)) <= 0.5:
				on_ford[0] += 1
				hit = hit or ROUTES.lip_gap(d) <= ROUTES.HAZ_LIP_NEAR
			if not hit:
				aimless.append("%s at %s" % [key, str(at)]))
		var ctx := {"rules": rules, "slots": slots, "d": d, "crowd": s.crowd, "memo": {}, "mission": null}
		for i in 1200:
			TD._run(s, 0.1)
			if which == "haz":
				ROUTES.act("ruin", FakeBc.new(), ctx)
			else:
				ROUTES.act_solaris_once(FakeBc.new(), ctx)
		if which == "haz":
			var kinds := PackedStringArray()
			for k in casts:
				if not kinds.has(k):
					kinds.append(k)
			t.check(kinds.has("solaris") and int(on_ford[0]) >= 1, "haz: Ruin with Tier 3 keys plays act_ruin_haz: Solaris on the ford (%d), keys cast %s" % [int(on_ford[0]), ",".join(kinds)])
			t.check(aimless.is_empty(), "haz: every cast is aimed at a crusader, the ram or the ford a block nears (%d casts; aimless: %s)" % [casts.size(), ",".join(aimless)])
		else:
			t.check(casts.size() == 1 and casts[0] == "solaris" and int(on_ford[0]) == 1, "solaris_once: exactly one cast in 120 s, Solaris on the ford (%s)" % ",".join(casts))
			t.check(aimless.is_empty(), "solaris_once: cast as a block nears the lip (%s)" % ",".join(aimless))
		TD._done(s)
		for fx in made:
			fx.free()


## Ruin strikes a lone footman only from a full Might gauge (CW4 Z3): what it does not spend there is what it has when the Champion rides and our line wavers.
static func _ruin_banks(t) -> void:
	var s := TD._world(1)
	var rules: Rules = s.rules
	var d: CrusadeDirector = s.d
	TD._run(s, 30.0)
	rules.might = MightPool.make(6)
	rules.loadout = PackedStringArray(GodTree.keys_for("ruin", 1))
	var cool := PackedFloat32Array([0.0, 0.0])
	rules._cooldowns = cool
	var made: Array[FxTimeline] = []
	rules.caster = func(_sc: GDScript, _g: Vector2, _e: Dictionary) -> FxTimeline:
		var fx := FxTimeline.new()
		fx.finished = true
		made.append(fx)
		return fx
	var ctx := {"rules": rules, "slots": {String(rules.loadout[0]): 0, String(rules.loadout[1]): 1}, "d": d, "crowd": s.crowd, "memo": {}, "mission": null}
	rules.might.value = rules.might.capacity - 1.0
	t.check(ROUTES.front_work(FakeBc.new(), ctx, "smite", 0.0, true) == "", "Ruin keeps its Might while the gauge is not full")
	rules.might.value = rules.might.capacity
	t.check(ROUTES.front_work(FakeBc.new(), ctx, "smite", 0.0, true) != "", "Ruin strikes the foremost footman from a full gauge, which would gain nothing")
	TD._done(s)
	for fx in made:
		fx.free()


## Death's Raise goes where the most bodies lie in one ring among Halcyon's, and only for `want` of them or more (CW4 Z3): it raised the first body it saw, and mostly marked one footman instead.
static func _death_graves(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	TD._run(s, 30.0)
	var rem: Remains = (s.crowd as Crowd).remains
	rem.enabled = true
	rem._list.clear()
	var foes: Array[Person] = ROUTES.crusaders(d)
	var one: Person = foes[0]
	var far: Person = null
	for q in foes:
		if far == null or q.ground_pos.distance_to(one.ground_pos) > far.ground_pos.distance_to(one.ground_pos):
			far = q
	var ctx := {"d": d, "crowd": s.crowd}
	t.check(ROUTES.grave(ctx) == Vector2.INF, "no body, no grave")
	rem.add_value(one.ground_pos, "", 0, true, Remains.BODY_KINDS[0])
	for k in 5:
		rem.add_value(far.ground_pos + Vector2(0.2 * k, 0.0), "", 0, true, Remains.BODY_KINDS[0])
	for k in 8:  # a heap where none of Halcyon's stands
		rem.add_value(Vector2(200.0, 200.0), "", 0, true, Remains.BODY_KINDS[0])
	t.check(far.ground_pos.distance_to(one.ground_pos) > 8.0 and ROUTES.grave(ctx).distance_to(far.ground_pos) <= 1.0, "the grave is the fullest ring among Halcyon's (%s)" % str(ROUTES.grave(ctx)))
	t.check(ROUTES.grave(ctx, 6) == Vector2.INF and ROUTES.grave(ctx, 5) != Vector2.INF, "five bodies are no grave for one who wants six")
	TD._done(s)


## The two keys of `type` in a real gauge, every cast made and over at once: {ctx, made}.
static func _paying(s: Dictionary, type: String) -> Dictionary:
	var rules: Rules = s.rules
	rules.might = MightPool.make(6)
	rules.loadout = PackedStringArray(GodTree.keys_for(type, 1))
	rules._cooldowns = PackedFloat32Array([0.0, 0.0])
	var made: Array[FxTimeline] = []
	rules.caster = func(_sc: GDScript, _g: Vector2, _e: Dictionary) -> FxTimeline:
		var fx := FxTimeline.new()
		fx.finished = true
		made.append(fx)
		return fx
	return {"ctx": {"rules": rules, "slots": {String(rules.loadout[0]): 0, String(rules.loadout[1]): 1}, "d": s.d, "crowd": s.crowd, "memo": {}, "mission": null}, "made": made}


## Death, as Ruin does, spends on a lone footman, or on a raise nobody needs yet, only from a full gauge: it came to the hour our line gave way with nothing in it (Crusade War 4, Task 13).
static func _death_banks(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	TD._run(s, 30.0)
	d.bearers.clear()
	d.priests.clear()
	d.sanctum._priests.clear()
	d.sanctum._rings.clear()
	TOOLS._wreck_ram(d)
	var rem: Remains = (s.crowd as Crowd).remains
	rem.enabled = true
	rem._list.clear()
	rem.add_value(ROUTES.crusaders(d)[0].ground_pos, "", 0, true, Remains.BODY_KINDS[0])
	var pay := _paying(s, "death")
	var ctx: Dictionary = pay.ctx
	var rules: Rules = ctx.rules
	rules.might.value = rules.might.capacity - 1.0
	ctx.memo["cast_at"] = d.elapsed
	var did: String = ROUTES.act("death", FakeBc.new(), ctx)
	t.check(did == "" and (pay.made as Array).is_empty(), "Death keeps its Might while the gauge is not full and our line stands (did: %s)" % did)
	ctx.memo["cast_at"] = d.elapsed - ROUTES.DEATH_QUIET
	did = ROUTES.act("death", FakeBc.new(), ctx)
	t.check(did.begins_with("death mark a footman") and is_equal_approx(float(ctx.memo.cast_at), d.elapsed), "but it does not sit silent for longer than %.0f s (did: %s)" % [ROUTES.DEATH_QUIET, did])
	rules._cooldowns = PackedFloat32Array([0.0, 0.0])
	rules.might.value = rules.might.capacity - 1.0
	d.elapsed = ROUTES.LATE_RAISE_FROM + 1.0
	d.morale.ours = ROUTES.LATE_RAISE_BELOW - 1.0
	did = ROUTES.act("death", FakeBc.new(), ctx)
	t.check(did.begins_with("raise the fallen"), "and raises with it once our line gives way (did: %s)" % did)
	rules._cooldowns = PackedFloat32Array([0.0, 0.0])
	rules.might.value = rules.might.capacity
	ctx.memo.erase("foot_mark")
	d.elapsed = 40.0
	d.morale.ours = WarMorale.START
	did = ROUTES.act("death", FakeBc.new(), ctx)
	t.check(did.begins_with("death mark a footman"), "from a full gauge, which would gain nothing, it marks the foremost footman (did: %s)" % did)
	TD._done(s)
	for fx in pay.made:
		fx.free()


## Passage keeps no windfall for the last wave: what the lock on Halcyon's spirit holds back is owed and falls then (the climax, 2026-12-28). His last spirit is his host's, not an engine's (Crusade War 4, Task 13).
static func _last_fall(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	TD._run(s, 30.0)
	var pay := _paying(s, "passage")
	var ctx: Dictionary = pay.ctx
	ctx.slots.erase("skylift")
	d.elapsed = CrusadeDirector.KNIGHTS_AT - 40.0
	d.morale.theirs = 1.0
	t.check(ROUTES.act("passage", FakeBc.new(), ctx).contains("windfall"), "with the last wave far off Passage casts it")
	(ctx.rules as Rules)._cooldowns = PackedFloat32Array([0.0, 0.0])
	d.elapsed = CrusadeDirector.KNIGHTS_AT - 5.0
	t.check(ROUTES.act("passage", FakeBc.new(), ctx).contains("windfall"), "and right before the last wave too")
	(ctx.rules as Rules)._cooldowns = PackedFloat32Array([0.0, 0.0])
	d.morale.theirs = ROUTES.LAST_FALL + 1.0
	d.ram.ground_pos.x = 0.0
	t.check(ROUTES.act("passage", FakeBc.new(), ctx).contains("windfall"), "and while he has more spirit than one takes")
	(ctx.rules as Rules)._cooldowns = PackedFloat32Array([0.0, 0.0])
	d.morale.theirs = 1.0
	d.morale.theirs_floor = 0.0
	var did: String = ROUTES.act("passage", FakeBc.new(), ctx)
	t.check(did.contains("the last of Halcyon's spirit"), "and with his spirit unlocked it goes to his host before an engine (did: %s)" % did)
	TD._done(s)
	for fx in pay.made:
		fx.free()
