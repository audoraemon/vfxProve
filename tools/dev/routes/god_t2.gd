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


## Keys that need a body on the ground (Rules.body_refusal: "no_dead"): a one-power bot of them has nothing to raise, so it is legitimately
## uncastable alone (Tier 2 gate, review I1). Its pair is lost with zero casts; every other key must show a successful cast in each play run.
const NEEDS_DEAD := ["raise", "gravecall"]
## How a one-power bot casts the rest (read off the god_t1 policies): the keys that take extras (extras_for), and the ones a plain click serves.
const EXTRAS_KEYS := ["skylift", "bound", "whisper", "windfall"]
const PLAIN_KEYS := ["smite", "ember", "tornado", "scatter", "houndgate", "hellspark", "doom", "blight", "slumber", "cloak", "noleave", "breath",
	"redefine", "deathmark", "pestilence", "discord", "madness", "wisp"]


## The extras (and the aim, as "at") `key` is cast with at `who` standing in crowd `i`, as the god_t1 policies cast it: a lift gets the ground past the
## wall (to), a whisper its target and the way out, a windfall its direction and "stone" mode, a binding the second person beside him. {} for
## a key a plain click serves; {"skip": true} when there is no fair way to cast it now.
static func extras_for(key: String, bc, ctx: Dictionary, d: OmensDirector, i: int, who: Person, at: Vector2) -> Dictionary:
	match key:
		"skylift":
			var to := GOD_T1.outside_spot(bc, ctx, at, 12.0)
			return {"skip": true} if to == Vector2.INF else {"extra": {"to": to}, "at": at}
		"whisper":
			var to := GOD_T1.outside_spot(bc, ctx, at, 12.0)
			if who == null or to == Vector2.INF:
				return {"skip": true}
			return {"extra": {"target": who, "to": to}, "at": who.ground_pos}
		"windfall":
			var way := (at - d.spots[i]).orthogonal()
			return {"extra": {"dir": way.normalized() if way.length() > 0.01 else Vector2.RIGHT, "mode": "stone"}, "at": at}
		"bound":
			var first: Person = who
			var near: Person = null
			var pool: Array = (d.crowds[i] as Array).duplicate()
			pool.append_array(d.priests[i])
			if first == null:
				for q: Variant in pool:
					if MissionDirector._alive(q) and (first == null or (q as Person).ground_pos.distance_to(at) < first.ground_pos.distance_to(at)):
						first = q
			if first == null:
				return {"skip": true}
			for q: Variant in pool:
				if q != first and MissionDirector._alive(q) and (near == null or (q as Person).ground_pos.distance_to(first.ground_pos) < near.ground_pos.distance_to(first.ground_pos)):
					near = q
			if near == null:
				return {"skip": true}
			return {"extra": {"to": near.ground_pos}, "at": first.ground_pos}
	return {}


## The generic one-power policy (preflight B6): the loadout is [key]; each look it casts `key` when ready at the next target in turn -- the
## priest of the first crowd that does not yet believe, then that crowd's middle, then the same for the next unbelieving crowd, round again --
## with the extras extras_for() gives it. Reads only `ctx.slots[key]`, so it can not trip on another key. Counts its successful casts in
## memo.casts (the report line prints them, so the gate can tell a bot that cast and lost from one that never cast). "" when it is not ready,
## nobody is left to aim at, or the cast was refused.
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
				targets.append({"at": (p as Person).ground_pos, "who": p, "i": i, "what": "the priest of crowd %d" % i})
		targets.append({"at": d.spots[i], "who": null, "i": i, "what": "the middle of crowd %d" % i})
	if targets.is_empty():
		return ""
	var memo: Dictionary = ctx.memo
	var n := int(memo.get("n", 0))
	# A target the extras cannot serve, or the Rules refuse, is passed over to the next in turn.
	for k in targets.size():
		var pick: Dictionary = targets[(n + k) % targets.size()]
		var at: Vector2 = pick.at
		var extra := {}
		if key in EXTRAS_KEYS:
			var e := extras_for(key, bc, ctx, d, int(pick.i), pick.who, at)
			if e.has("skip"):
				continue
			extra = e.extra
			at = e.at
		if rules.cast(ctx.slots[key], at, extra) == null:
			continue
		memo["n"] = n + k + 1
		memo["casts"] = int(memo.get("casts", 0)) + 1
		return "%s %s" % [key, pick.what]
	return ""
