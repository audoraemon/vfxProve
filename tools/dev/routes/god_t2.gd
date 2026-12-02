extends RefCounted
## The per-type scripted policies for the Tier 2 missions (Tier 2 gate, spec 4.3): behaviour_check --god=<type>:2 on a scenario named in
## SCENARIOS drafts the type's own Tier 1 + Tier 2 powers (GodTree.keys_for(type, 2)) and plays act_<type> of that scenario's file through
## _scripted(). Each god_t2/<scenario>.gd holds one policy per god type (a stub casting nothing until its task writes it), FILLED (the types
## it has written) and state(). The shared policy pieces stay in god_t1.gd (GOD_T1; preflight S18). `--only-power=<key>` plays act_only()
## instead: the one-power bot, loadout [key]. (No class_name: preloaded as GOD_T2 by behaviour_check.gd and as GodT2 by the tests.)

const GOD_T1 := preload("res://tools/dev/routes/god_t1.gd")

const SCENARIOS := ["omens"]
const FILES := {
	"omens": preload("res://tools/dev/routes/god_t2/omens.gd"),
}


## The scenario has a policy file with an act_<type> for the god type.
static func has_policy(scenario: String, type: String) -> bool:
	if not FILES.has(scenario):
		return false
	for m: Dictionary in (FILES[scenario] as GDScript).get_script_method_list():
		if m.name == "act_" + type:
			return true
	return false


## The types whose policy the scenario's file has written (its FILLED).
static func filled(scenario: String) -> PackedStringArray:
	if not FILES.has(scenario):
		return PackedStringArray()
	return PackedStringArray((FILES[scenario] as GDScript).get_script_constant_map().get("FILLED", []))


## One look of the policy of `type` for `scenario`: what it cast, or "".
static func act(scenario: String, type: String, bc, ctx: Dictionary) -> String:
	if not has_policy(scenario, type):
		return ""
	return String((FILES[scenario] as GDScript).call("act_" + type, bc, ctx))


## The numbers the scenario's report lines print.
static func state(scenario: String, bc, ctx: Dictionary) -> String:
	if not FILES.has(scenario):
		return ""
	return String((FILES[scenario] as GDScript).call("state", bc, ctx))


## The loadout a god type plays at Tier 2: its Tier 1 and Tier 2 keys in the real tree.
static func loadout(type: String) -> PackedStringArray:
	return GodTree.keys_for(type, 2)


## The generic one-power policy (preflight B6): the loadout is [key]; each look it casts `key` when ready at the next target in turn -- the
## priest of the first crowd that does not yet believe, then that crowd's middle, then the same for the next unbelieving crowd, round again.
## Aims come from GodT1's helpers (outside_spot for a lift's landing). Reads only `ctx.slots[key]`, so it can not trip on another key.
## "" when it is not ready, nobody is left to aim at, or the cast was refused.
static func act_only(key: String, bc, ctx: Dictionary) -> String:
	var rules: Rules = ctx.rules
	var d := ctx.d as OmensDirector
	if d == null or d.ledger == null or not bc._slot_ready(rules, ctx.slots, key):
		return ""
	var targets: Array[Dictionary] = []
	for i in d.crowds.size():
		if d.ledger.kind_of(i) != &"":
			continue
		for p: Variant in d.priests[i]:
			if MissionDirector._alive(p) and not (p as Person).inside:
				targets.append({"at": (p as Person).ground_pos, "what": "the priest of crowd %d" % i})
		targets.append({"at": d.spots[i], "what": "the middle of crowd %d" % i})
	if targets.is_empty():
		return ""
	var memo: Dictionary = ctx.memo
	var n := int(memo.get("n", 0))
	var pick: Dictionary = targets[n % targets.size()]
	var at: Vector2 = pick.at
	var extra := {}
	if key == "skylift":
		var to := GOD_T1.outside_spot(bc, ctx, at, 12.0)
		if to == Vector2.INF:
			return ""
		extra = {"to": to}
	if rules.cast(ctx.slots[key], at, extra) == null:
		return ""
	memo["n"] = n + 1
	return "%s %s" % [key, pick.what]
