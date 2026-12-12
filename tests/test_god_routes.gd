extends RefCounted
## God T1R Task 1 (spec 9, preflight 4, 8, 18): the per-type policy dispatch (tools/dev/routes/god_t1.gd), the Tier 1 draft a god type plays,
## Rules.last_fx(), and the policy pieces the mission tasks share.

const GodT1 := preload("res://tools/dev/routes/god_t1.gd")
const GodT2 := preload("res://tools/dev/routes/god_t2.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")

## The user's Tier 1 picks (D2).
const PAIRS := {"ruin": ["smite", "ember"], "death": ["deathmark", "raise"], "veil": ["doom", "blight"],
	"passage": ["skylift", "windfall"], "decree": ["noleave", "breath"], "dominion": ["whisper", "discord"]}


## What behaviour_check hands a policy: only `_slot_ready` is used by the shared pieces.
class FakeBc:
	extends RefCounted

	func _slot_ready(rules: Rules, slots: Dictionary, key: String) -> bool:
		return slots.has(key) and rules.refusal(int(slots[key])) == ""

	func _walk_len(crowd: Crowd, from: Vector2, to: Vector2) -> float:
		var path := crowd._grid.path(from, to)
		var n := 0.0
		var at := from
		for q in path:
			n += at.distance_to(q)
			at = q
		return n if not path.is_empty() else INF

	func _slot_wait(rules: Rules, slots: Dictionary, key: String) -> float:
		return rules.cooldown_left(int(slots[key])) if slots.has(key) else INF


static func run(t) -> void:
	_dispatch(t)
	_all_filled(t)
	_god_draft(t)
	_tier2_routes(t)
	_last_fx(t)
	_outside_spot(t)
	_road_ahead(t)
	_plague_aim(t)
	_casts(t)
	_warning_first_casts(t)
	_fill_idle(t)


static func _world(loadout: PackedStringArray) -> Dictionary:
	var def := TierBook.board("warning")
	var env := EnvironmentField.new()
	var town := Town.new()
	town.build(env)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = TownLayout.MAP
	var world := Node2D.new()
	var crowd := Crowd.new().setup(field, env, town, grid, world, 5)
	crowd.profile = ResponseProfile.unaware()
	crowd.spawn()
	var rules := Rules.new().setup(loadout, null, env, field, crowd, town, def)
	var calls: Array = []
	rules.caster = func(_s: GDScript, g: Vector2, e: Dictionary) -> FxTimeline:
		calls.append({"at": g, "extra": e})
		return null
	var slots := {}
	for i in loadout.size():
		slots[loadout[i]] = i
	return {"env": env, "town": town, "field": field, "world": world, "crowd": crowd, "rules": rules, "calls": calls, "slots": slots}


static func _done(s: Dictionary) -> void:
	var rules: Rules = s.rules
	rules.teardown()
	rules.free()
	(s.crowd as Crowd).clear()
	(s.field as EnemyField).clear()
	(s.field as EnemyField).free()
	(s.env as EnvironmentField).clear()
	(s.env as EnvironmentField).free()
	(s.town as Town).free()
	(s.crowd as Crowd).free()
	(s.world as Node).free()


## Every one of the 30 pairs has a policy. act() on an empty ctx is called only for a type its file has not filled yet (a stub); once a
## mission task fills a type, its policy reads the ctx and is not called empty (preflight 4).
static func _dispatch(t) -> void:
	t.check(GodT1.SCENARIOS == ["warning", "tax", "harvest", "lamb", "prayers"], "the five Tier 1 missions")
	var all_have := true
	var stubs_quiet := true
	for scenario: String in GodT1.SCENARIOS:
		var filled := GodT1.filled(scenario)
		for type: String in GodTree.RING:
			all_have = all_have and GodT1.has_policy(scenario, type)
			if not type in filled:
				stubs_quiet = stubs_quiet and GodT1.act(scenario, type, null, {}) == ""
	t.check(all_have, "all 30 pairs have a policy")
	t.check(stubs_quiet, "a stub casts nothing on an empty ctx")
	t.check(not GodT1.has_policy("miras", "ruin") and not GodT1.has_policy("tax", "nobody"), "an unknown scenario or type has none")
	t.check(GodT1.filled("nowhere").is_empty() and GodT1.state("nowhere", null, {}) == "", "an unknown scenario has nothing filled")


## Every mission's policy file has written all six types (god T1R Task 7): FILLED names them, so no pair is a stub at the 30-pair gate.
static func _all_filled(t) -> void:
	for scenario: String in GodT1.SCENARIOS:
		var filled := GodT1.filled(scenario)
		for type: String in GodTree.RING:
			t.check(type in filled, "%s: the %s policy is filled (FILLED holds %s)" % [scenario, type, Array(filled)])


## The draft behaviour_check plays under --god=<type>:1 with no --route: the real tree's Tier 1 pair (D2), dev fill off.
static func _god_draft(t) -> void:
	t.check(not GodTree.dev_fill, "the dev fill is off for the draft")
	var ok := true
	for type: String in GodTree.RING:
		ok = ok and Array(GodT1.loadout(type)) == PAIRS[type]
	t.check(ok, "every god type drafts its own two Tier 1 keys")
	t.check(GodT1.loadout("decree") == PackedStringArray(["noleave", "breath"]), "decree: noleave, breath")


## The Tier 2 gate's index (god_t2.gd; preflight S18): every god type has a policy for each Tier 2 scenario, drafts exactly its Tier 1 + Tier 2 keys
## (behaviour_check's `--god=<type>:2`: GodTree.outside() refuses nothing), and a stub casts nothing on an empty ctx. Only keys of the type's own
## Tier 1-2 set can be played: the one-power bot's loadout is [key] for key in that set (24 pairs).
static func _tier2_routes(t) -> void:
	var new_five := GodT2.SCENARIOS.filter(func(x): return not GodT2.AT_TIERS.has(x))
	t.check(new_five == ["omens", "feud", "mask", "usurper", "trial"], "the Tier 2 missions with a policy")
	_scenario_files(t)
	var drafts := true
	var stubs := true
	var all_have := true
	var pairs := 0
	for scenario: String in GodT2.SCENARIOS:
		var filled := GodT2.filled(scenario)
		for type: String in GodTree.RING:
			if scenario == "omens":
				all_have = all_have and GodT2.has_policy("omens", type)
			if not type in filled:
				stubs = stubs and GodT2.act(scenario, type, null, {}) == ""
	for type: String in GodTree.RING:
		var keys := GodT2.loadout(type)
		drafts = drafts and keys == GodTree.keys_for(type, 2) and GodTree.outside(type, 2, keys).is_empty()
		pairs += keys.size()
	t.check(all_have, "all six types have an omens policy")
	t.check(drafts, "every god type drafts its Tier 1 + Tier 2 keys, none outside the type")
	t.check(pairs == 24, "24 one-power pairs (%d)" % pairs)
	t.check(stubs, "a stub casts nothing on an empty ctx")
	t.check(not GodT2.has_policy("tax", "ruin") and not GodT2.has_policy("omens", "nobody"), "an unknown scenario or type has none")
	t.check(GodT2.filled("nowhere").is_empty() and GodT2.state("nowhere", null, {}) == "", "an unknown scenario has nothing filled")
	var covered := true
	for type: String in GodTree.RING:
		for key in GodT2.loadout(type):
			covered = covered and (key in GodT2.NEEDS_DEAD or key in GodT2.EXTRAS_KEYS or key in GodT2.PLAIN_KEYS)
	t.check(covered, "every Tier 1-2 key is NEEDS_DEAD, has an extras entry, or needs none")
	t.check(GodT2.NEEDS_DEAD == ["raise"], "raise is the uncastable-alone key (S5: Gravecall needs no body)")
	t.check("gravecall" in GodT2.EXTRAS_KEYS, "Gravecall takes extras (its second click)")
	t.check(GodT2.act_only("omens", "smite", null, {"rules": null, "d": null, "slots": {}}) == "", "the one-power bot needs a director")
	_extras(t)
	_omens_targets(t)
	_mask_targets(t)
	_usurper_targets(t)
	_public_reads(t)


## T8 M3: a policy reads the director, ledger and crowd through their public API only.
static func _public_reads(t) -> void:
	var re := RegEx.new()
	re.compile("\\b(d|ledger|crowd)\\._[a-z]|\\._grid\\b")
	var bad := 0
	for scenario: String in GodT2.FILES:
		var f := FileAccess.open((GodT2.FILES[scenario] as GDScript).resource_path, FileAccess.READ)
		for line in f.get_as_text().split("\n"):
			if re.search(line) != null:
				bad += 1
	t.check(bad == 0, "no god_t2 policy reads a private member of the director, ledger or crowd")


## Every Tier 2 scenario has the file the generic bot reads.
static func _scenario_files(t) -> void:
	var ok := true
	var ids := true
	var shape := true
	var tier1 := TierBook.missions(1)
	for scenario: String in GodT2.SCENARIOS:
		ok = ok and GodT2.FILES.has(scenario)
		if GodT2.AT_TIERS.has(scenario):
			# A Tier 1 family played at a tier (Mission Cards §8): its policy file is the family task's. Once it is filled in all six types
			# the stricter check applies.
			ids = ids and GodT2.MISSION_IDS.has(scenario) and String(GodT2.MISSION_IDS[scenario]) in tier1
			if GodT2.filled(scenario).size() == GodTree.RING.size():
				for type: String in GodTree.RING:
					ok = ok and GodT2.has_policy(scenario, type)
		else:
			ids = ids and GodT2.MISSION_IDS.has(scenario) and String(GodT2.MISSION_IDS[scenario]) in MissionBook.TIER2_NEW
			for type: String in GodTree.RING:
				ok = ok and GodT2.has_policy(scenario, type)
		var names := PackedStringArray()
		for m: Dictionary in (GodT2.FILES[scenario] as GDScript).get_script_method_list():
			names.append(m.name)
		shape = shape and "state" in names and "one_power_targets" in names
	t.check(ok, "every god_t2 scenario has a FILES entry and act_<type> for all six types")
	t.check(ids, "every god_t2 scenario has a MISSION_IDS id in TIER2_NEW (a Tier 1 family for the *_t2 scenarios)")
	t.check(shape, "every god_t2 scenario has state and one_power_targets")
	t.check(GodT2.MISSION_IDS["omens"] == MissionBook.THREE_OMENS, "omens plays The Three Omens")
	GodT2.force_layout("feud", 1)
	var forced := FeudDirector.forced_layout == 1
	GodT2.force_layout("feud", -1)
	t.check(forced and FeudDirector.forced_layout == -1, "force_layout sets the scenario's director's forced_layout")
	# Holds before and after a mission task fills its file: a stub (FILLED empty) is allowed; a filled scenario aims somewhere and its state
	# prints casts= (R10), read off a real world with a cast on the books.
	var filled_ok := true
	for scenario: String in GodT2.SCENARIOS:
		if GodT2.filled(scenario).is_empty() or GodT2.AT_TIERS.has(scenario):
			continue  # (a Tier 1 family at its tier has no one-power bot: god_gate.sh skips it)
		var defs := {"omens": MissionBook.three_omens, "feud": MissionBook.feud, "mask": MissionBook.mask, "usurper": MissionBook.usurper, "trial": MissionBook.trial}
		var w := ClarityKit.world((defs[scenario] as Callable).call())
		var ctx := {"d": w.d, "crowd": w.crowd, "rules": w.rules, "slots": {}, "memo": {"casts": 1}}
		var aims: Array = (GodT2.FILES[scenario] as GDScript).call("one_power_targets", null, ctx)
		filled_ok = filled_ok and not aims.is_empty() and GodT2.state(scenario, null, ctx).contains("casts=")
		ClarityKit.done(w)
	t.check(filled_ok, "every filled scenario has one_power_targets and a state() with casts= (R10)")
	# S4: the shell's parse of SCENARIOS (wrapped lines too) must find them all.
	var src := FileAccess.get_file_as_string("res://tools/dev/routes/god_t2.gd").replace("\r", "").replace("\n", " ")
	var rx := RegEx.create_from_string(r"const SCENARIOS := \[([^\]]*)\]")
	var m := rx.search(src)
	t.check(m != null and m.get_string(1).count('"') == GodT2.SCENARIOS.size() * 2 and GodT2.SCENARIOS.size() >= 5, "the SCENARIOS line parses to every scenario")
	var gg := FileAccess.get_file_as_string("res://tools/dev/god_gate.sh")
	t.check(gg.contains("god_t2.gd") and gg.contains("--layout=$LAYOUT") and gg.contains("--look=night") and gg.contains("TIER=2;;") and gg.contains("const SCENARIOS :="), "god_gate reads the Tier 2 scenarios (implying --tier=2, S4) and passes --layout and --look=night")
	var gate := FileAccess.get_file_as_string("res://tools/dev/gate.sh")
	t.check(gate.contains("--look=night)"), "gate.sh passes --look=night through")


## extras_for: Gravecall's second click, Windfall's mode and direction, Bound's partner from the target's pool.
static func _extras(t) -> void:
	var s := _world(PackedStringArray(["gravecall", "windfall", "bound"]))
	var ctx := {"crowd": s.crowd}
	var at := Vector2(0.0, 0.0)
	var g := GodT2.extras_for("gravecall", null, ctx, {"at": at, "who": null, "what": "x", "pool": [], "dir": Vector2.ZERO})
	t.check(g.has("extra") and g.extra.to == at and g.at != at, "Gravecall rises off the target and is sent to it (S5)")
	var w := GodT2.extras_for("windfall", null, ctx, {"at": at, "who": null, "what": "x", "pool": [], "dir": Vector2(0, 1), "mode": "goods"})
	t.check(w.extra.mode == "goods" and w.extra.dir == Vector2(0, 1), "Windfall casts the target's mode and direction (S6)")
	var w2 := GodT2.extras_for("windfall", null, ctx, {"at": at, "who": null, "what": "x", "pool": [], "dir": Vector2.ZERO})
	t.check(w2.extra.mode == "stone", "Windfall defaults to stone")
	_done(s)


## Rules.last_fx(): null before a cast, then the effect the cast returned; null again once that effect is freed.
static func _last_fx(t) -> void:
	var s := _world(PackedStringArray(["smite", "ember"]))
	var rules: Rules = s.rules
	var made: Array[FxTimeline] = []
	rules.caster = func(_s: GDScript, _g: Vector2, _e: Dictionary) -> FxTimeline:
		var fx := FxTimeline.new()
		made.append(fx)
		return fx
	t.check(rules.last_fx() == null, "before any cast there is no last effect")
	var fx := rules.cast(0, Vector2(1, 1))
	t.check(fx != null and rules.last_fx() == fx and made.size() == 1, "after a cast, the effect the cast returned")
	made[0].free()
	t.check(rules.last_fx() == null, "freed since, it is null")
	_done(s)


static func _outside_spot(t) -> void:
	var s := _world(PackedStringArray(["whisper", "discord"]))
	var ctx := {"crowd": s.crowd}
	var near_gate := GodT1.outside_spot(null, ctx, Vector2(2.7, 15.0), 3.0)
	t.check(near_gate != Vector2.INF and Walls.outside(near_gate) and near_gate.distance_to(Vector2(2.7, 15.0)) <= 3.0
		and (s.crowd as Crowd)._grid.walkable(near_gate), "from the Main Gate, walkable ground out of the walls within reach")
	t.check(GodT1.outside_spot(null, ctx, Vector2(0, 0), 3.0) == Vector2.INF, "from the market there is none within 3")
	_done(s)


static func _road_ahead(t) -> void:
	var s := _world(PackedStringArray(["whisper", "discord"]))
	var grid: WalkGrid = (s.crowd as Crowd)._grid
	var p: Person = (s.crowd as Crowd).citizens[0]
	p.inside = false
	p.ground_pos = grid.nearest_walkable(Vector2(0, 10))  # the open paving south of the market
	p.go_duty(p.ground_pos)
	t.check(GodT1.road_ahead(p, 3.0) == p.ground_pos, "with nowhere to go he is where he stands")
	var from := p.ground_pos
	p.set_goal(grid.nearest_walkable(Vector2(0, -2)))
	var ahead := GodT1.road_ahead(p, 2.0)
	var reach := p.walk_speed * 2.0
	t.check(ahead.distance_to(from) > 0.1 and ahead.distance_to(from) <= reach + 0.01,
		"on his road he is up to walk_speed x seconds on (%.2f of %.2f)" % [ahead.distance_to(from), reach])
	t.check(GodT1.road_ahead(p, 0.0) == from, "no seconds, no distance")
	_done(s)


static func _plague_aim(t) -> void:
	var s := _world(PackedStringArray(["pestilence", "deathmark"]))
	var crowd: Crowd = s.crowd
	var a: Person = crowd.citizens[0]
	var b: Person = crowd.citizens[1]
	var c: Person = crowd.citizens[2]
	for e in crowd._field.alive():
		if e != a and e != b and e != c:
			e.ground_pos = Vector2(-200, -200)
	a.ground_pos = Vector2(0, 0)
	b.ground_pos = Vector2(0.5, 0)
	c.ground_pos = Vector2(5, 0)
	var aim := GodT1.plague_aim(crowd, Vector2(0.2, 0))
	var taken := PestilenceFx.victims_at(crowd._field, aim)
	t.check(aim != Vector2.INF and a in taken and b in taken, "the aim takes the two together")
	t.check(GodT1.plague_aim(crowd, Vector2(0.2, 0), [a, b]) == Vector2.INF, "avoiding both, no aim by them takes anyone")
	var apart := GodT1.plague_aim(crowd, Vector2(4.5, 0), [a, b])
	t.check(apart != Vector2.INF and PestilenceFx.victims_at(crowd._field, apart) == [c], "and the one apart is taken alone")
	t.check(GodT1.plague_aim(crowd, Vector2(60, 60)) == Vector2.INF, "where nobody stands, no aim")
	_done(s)


static func _casts(t) -> void:
	var s := _world(PackedStringArray(["mirror", "noleave", "breath"]))
	var rules: Rules = s.rules
	var ctx := {"rules": rules, "slots": s.slots, "memo": {}}
	var bc := FakeBc.new()
	var calls: Array = s.calls
	t.check(GodT1.cast_mirror(bc, ctx, Vector2(1, 17), Vector2(1, 22)), "the mirror is cast when ready")
	t.check(calls.size() == 1 and calls[0].at == Vector2(1, 17) and calls[0].extra.to == Vector2(1, 22), "in at the first spot, out at the second")
	t.check(not GodT1.cast_mirror(bc, ctx, Vector2(1, 17), Vector2(1, 22)) and calls.size() == 1, "and not again while it cools")
	# Decree's cell and breath (the combo): the cell first, the breath on him once it has sealed and holds him.
	var cells: Array[NoLeaveFx] = []
	rules.caster = func(sc: GDScript, g: Vector2, e: Dictionary) -> FxTimeline:
		calls.append({"at": g, "extra": e})
		if sc != NoLeaveFx:
			return null
		var fx := NoLeaveFx.new()
		fx.origin = g
		cells.append(fx)
		return fx
	var p: Person = (s.crowd as Crowd).citizens[0]
	p.inside = false
	t.check(GodT1.amber_breath(bc, ctx) == "" and not GodT1.amber_pending(ctx), "no cell, no breath")
	t.check(GodT1.cast_amber(bc, ctx, p.ground_pos, [p]) and calls.size() == 2 and calls[1].at == p.ground_pos and GodT1.amber_pending(ctx),
		"the cell is laid on him when the breath will follow it")
	t.check(GodT1.amber_breath(bc, ctx) == "" and calls.size() == 2 and GodT1.amber_pending(ctx), "no breath before it seals")
	var cell := cells[0]
	cell.busy = NoLeaveFx.T_SEAL  # as its _build() sets it: the caster is busy only while it seals
	cell.t = NoLeaveFx.T_SEAL
	cell.sealed = true
	cell.bound[p] = 0.0
	var did := GodT1.amber_breath(bc, ctx)
	t.check(did != "" and calls.size() == 3 and (calls[2].at as Vector2).distance_to(p.ground_pos) < 0.05 and not GodT1.amber_pending(ctx),
		"sealed and holding him: the breath on him (%s)" % did)
	t.check(not GodT1.cast_amber(bc, ctx, p.ground_pos, [p]) and calls.size() == 3, "and no cell again while the two cool")
	cell.free()
	_done(s)


## The Warning rework (T7, spec 12): in the board's world, each type's policy at 0:01 casts at a watchman standing at his post, and only with its own two powers.
static func _warning_first_casts(t) -> void:
	for type: String in GodTree.RING:
		var s := _board_world(GodT1.loadout(type), 3)
		var d: StarfallDirector = s.d
		var rules: Rules = s.rules
		for k in 24:
			_board_step(s)
		t.check(d.posts_held().size() == 3 and d._clock >= 1.0, "%s: at 0:01 the three watchmen hold their posts" % type)
		var calls: Array = s.calls
		var did := GodT1.act("warning", type, FakeBc.new(), {"rules": rules, "slots": s.slots, "d": d, "crowd": s.crowd, "memo": {}, "mission": null})
		t.check(did != "" and not GodT1.is_fill(did) and calls.size() >= 1, "%s: the policy's first look casts (%s)" % [type, did])
		var aimed := false
		for c: Dictionary in calls:
			for i in d.stars.size():
				var m: Person = d.stars[i].watchman
				var target: Variant = (c.extra as Dictionary).get("target", null)
				aimed = aimed or (c.at as Vector2).distance_to(m.ground_pos) <= 1.0 or target == m
		t.check(aimed, "%s: the cast is aimed at a watchman at his post" % type)
		_board_done(s)


## The board Warning's world (as tests/test_warning_quiet.gd builds it), casting through a recorder.
static func _board_world(loadout: PackedStringArray, seed_value: int) -> Dictionary:
	var def := TierBook.board("warning")
	var env := EnvironmentField.new()
	var town := Town.new()
	town.build(env)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = TownLayout.MAP
	var node := Node2D.new()
	var crowd := Crowd.new().setup(field, env, town, grid, node, seed_value)
	crowd.profile = def.response_profile(ResponseProfile.DEFAULT)
	crowd.spawn()
	var rules := Rules.new().setup(loadout, null, env, field, crowd, town, def)
	var calls: Array = []
	var cells: Array[FxTimeline] = []
	rules.caster = func(sc: GDScript, g: Vector2, e: Dictionary) -> FxTimeline:
		calls.append({"at": g, "extra": e})
		if sc == NoLeaveFx:
			var fx := NoLeaveFx.new()
			fx.origin = g
			cells.append(fx)
			return fx
		return null
	var director := def.make_director()
	var descent := Descent.new().setup(def, Descent.seed_for(seed_value, "warning"))
	descent.reserve(rules, director)
	director.setup(rules, crowd, town, null)
	rules.director = director
	var kept: Array = director.reserved.duplicate()
	NightRules.apply(crowd, Town.Look.DAY, kept, seed_value, director)
	var slots := {}
	for i in loadout.size():
		slots[loadout[i]] = i
	return {"env": env, "town": town, "field": field, "world": node, "crowd": crowd, "rules": rules, "d": director, "descent": descent, "calls": calls, "cells": cells, "slots": slots}


static func _board_step(s: Dictionary) -> void:
	Person.frame_no += 1
	(s.crowd as Crowd).advance(0.05)
	(s.crowd as Crowd).step_people(0.05)
	(s.rules as Rules).advance(0.05)


static func _board_done(s: Dictionary) -> void:
	for fx: FxTimeline in s.cells:
		if is_instance_valid(fx):
			fx.free()
	preload("res://tests/clarity_kit.gd").done(s)


## D38 (final review I1): the gate's idle is the real wait. A filler cast ("fill: ..."), made only so the scripted player is not idle, is printed
## but does not end an idle stretch; any other cast does. And no Tier 1 policy keeps a filler: each was deleted or replaced with a real play.
static func _fill_idle(t) -> void:
	var acts := {"last": 0.0, "longest": 0.0}
	GodT1.note_cast(acts, 30.0, "smite a runner")
	t.check(is_equal_approx(float(acts.longest), 30.0) and is_equal_approx(float(acts.last), 30.0), "a cast at 30 s ends the first stretch (30 s)")
	GodT1.note_cast(acts, 60.0, GodT1.FILL + "mirror over an empty door")
	GodT1.note_cast(acts, 85.0, "")
	t.check(is_equal_approx(float(acts.last), 30.0) and is_equal_approx(float(acts.longest), 30.0),
		"a filler at 60 s and no cast at 85 s leave the stretch running")
	GodT1.note_cast(acts, 100.0, "thornwall by the well")
	t.check(is_equal_approx(float(acts.longest), 70.0),
		"the next real cast at 100 s ends a 70 s stretch, the filler not counted (%.0f)" % float(acts.longest))
	t.check(GodT1.is_fill("fill: x") and not GodT1.is_fill("mirror a Faithful off"), "the mark is the words' prefix")
	var left := PackedStringArray()
	for path: String in ["res://tools/dev/routes/god_t1/warning.gd", "res://tools/dev/routes/god_t1/tax.gd", "res://tools/dev/routes/god_t1/harvest.gd",
			"res://tools/dev/routes/god_t1/lamb.gd", "res://tools/dev/routes/god_t1/prayers.gd", "res://tools/dev/routes/tier1_b.gd"]:
		var src := FileAccess.get_file_as_string(path)
		if src.contains('"' + GodT1.FILL) or src.contains("FILL +"):
			left.append(path.get_file())
	t.check(left.is_empty(), "no Tier 1 policy casts a filler (%s)" % ", ".join(left))


## omens' one_power_targets: each unbelieving crowd's priests (out of doors), then its middle -- today's order, with today's dir and pool.
static func _omens_targets(t) -> void:
	var s := ClarityKit.world(MissionBook.three_omens())
	var d := s.d as OmensDirector
	var ctx := {"d": d, "crowd": s.crowd, "rules": s.rules, "slots": {}}
	var got: Array[Dictionary] = (GodT2.FILES["omens"] as GDScript).call("one_power_targets", null, ctx)
	var want: Array[Dictionary] = []
	for i in d.crowds.size():
		var pool: Array = (d.crowds[i] as Array).duplicate()
		pool.append_array(d.priests[i])
		for p: Variant in d.priests[i]:
			if MissionDirector._alive(p) and not (p as Person).inside:
				want.append({"at": (p as Person).ground_pos, "who": p, "pool": pool, "dir": ((p as Person).ground_pos - d.spots[i]).orthogonal()})
		want.append({"at": d.spots[i], "who": null, "pool": pool, "dir": Vector2.ZERO})
	var ok := got.size() == want.size() and got.size() > d.crowds.size()
	for k in mini(got.size(), want.size()):
		ok = ok and got[k].at == want[k].at and got[k].who == want[k].who and got[k].pool == want[k].pool and got[k].dir == want[k].dir
	t.check(ok, "omens' one_power_targets lists each unbelieving crowd's priests, then its middle")
	ClarityKit.done(s)


## The Mask's one-power targets: each untested group's stop keeper, then every suspect not yet cleared; nothing that reads who an Eye is.
static func _mask_targets(t) -> void:
	var worlds: Array[Array] = []
	for plan in [0, 3]:
		var v := NightVariety.fixed([0, 0, plan, 0])
		var s := ClarityKit.world(MissionBook.mask(), null, func(d: MissionDirector, _r: Rules) -> void: (d as MaskDirector).variety = v)
		var d := s.d as MaskDirector
		var ctx := {"d": d, "crowd": s.crowd, "rules": s.rules, "slots": {}}
		var got: Array[Dictionary] = (GodT2.FILES["mask"] as GDScript).call("one_power_targets", null, ctx)
		var ats: Array = []
		for g in got:
			ats.append(g.at)
		worlds.append(ats)
		var ok := got.size() == 4 + 4 + 12
		for k in mini(4, got.size()):
			ok = ok and got[k].who == d.keeper_of(k, d.stop_of(k)) and got[k].at == d.keeper_of(k, d.stop_of(k)).ground_pos
		for k in range(4, mini(8, got.size())):
			ok = ok and got[k].who == d.onlooker_of(k - 4, d.stop_of(k - 4))
		t.check(ok, "mask's one_power_targets lists each group's stop keeper, then its far onlooker (R20), then the 12 suspects")
		ClarityKit.done(s)
	t.check(worlds[0] == worlds[1], "mask's one_power_targets does not depend on who the Eyes are")


## Task 4D: the one-power bot aims at the rivals first, then their men, then the ground by Oren, and never at Oren himself.
static func _usurper_targets(t) -> void:
	var s := ClarityKit.world(MissionBook.usurper())
	var d := s.d as UsurperDirector
	var ctx := {"d": d, "crowd": s.crowd, "rules": s.rules, "slots": {}, "memo": {"casts": 2}}
	var got: Array[Dictionary] = (GodT2.FILES["usurper"] as GDScript).call("one_power_targets", null, ctx)
	var ok: bool = got.size() >= 4 and got[0].who == d.vey and got[1].who == d.brask
	var clear := true
	var near := false
	for row in got:
		var at: Vector2 = row.at
		clear = clear and row.who != d.oren and at.distance_to(d.oren.ground_pos) > 1.0
		near = near or (row.who == null and at.distance_to(d.oren.ground_pos) <= 6.0)
	t.check(ok, "usurper's one_power_targets lists Vey, Brask, then their men")
	t.check(clear and near, "usurper's one_power_targets never aims at Oren and offers the ground beside him (an alibi)")
	t.check(GodT2.state("usurper", null, ctx).contains("casts=2"), "usurper's state prints the casts (R10)")
	t.check(GodT2.filled("usurper").size() == 6, "all six god types have a Usurper policy")
	ClarityKit.done(s)
