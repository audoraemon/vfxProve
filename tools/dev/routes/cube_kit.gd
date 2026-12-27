extends RefCounted
## What the bots, the probe and the gate share for any Cube chamber (higher Awakens Task 11): the Plan's gates, the Believer Gate, the rules' men
## (the lantern bearer, the stone-breaker, a death the Gaze would not see), a type's loadout, and the door to each chamber's own policy file
## (tools/dev/routes/<chamber id>.gd, with cube_t1.gd's act(type, bc, ctx), act_none(bc, ctx) and state(bc, ctx)). Every choice is a fixed rule on
## what the world shows: no random number. (No class_name: preloaded as CUBE_KIT by behaviour_check.gd and the tests.)

const CUBE_T1 := preload("res://tools/dev/routes/cube_t1.gd")

static var _gates := {}


## The gate slots to raise in the Plan before a wave by `entrances` (entrance indices): of the chamber's legal sets (at most its stones, every road
## still open) the one with the largest sum of road gains over those entrances, then the one whose shortest of those roads is longest, then (as
## cube_t1.gd) the longer of the other roads, then the lowest slots.
static func plan_gates(chamber_id: String, entrances: Array) -> Array[int]:
	var key := "%s %s" % [chamber_id, str(entrances)]
	if not _gates.has(key):
		var chamber := CubeChamber.for_id(chamber_id)
		var maze := CubeMaze.of(chamber)
		var best: Array = []
		var best_score: Array[float] = []
		for set: Array in maze.legal_sets(chamber.stones):
			var gains := maze.road_gains(set)
			var sum := 0.0
			var shortest := INF
			var others := INF
			for k in gains.size():
				if entrances.has(k):
					sum += gains[k]
					shortest = minf(shortest, gains[k])
				else:
					others = minf(others, gains[k])
			var score: Array[float] = [sum, shortest, others if others < INF else 0.0]
			if best_score.is_empty() or _beats(score, best_score):
				best = set
				best_score = score
		var picked: Array[int] = []
		for i in best:
			picked.append(int(i))
		_gates[key] = picked
	return (_gates[key] as Array[int]).duplicate()


## Whether `a` is larger than `b` at the first place they differ (equal scores keep the earlier set: the lower slots).
static func _beats(a: Array[float], b: Array[float]) -> bool:
	for i in a.size():
		if absf(a[i] - b[i]) > 0.0001:
			return a[i] > b[i]
	return false


## The Believer Gate whose road from the nearest of the coming wave's doors is longest (the one open now on a tie).
static func far_gate(d: CubeDirector) -> int:
	var spawns := d.maze.entrance_spawns()
	var gates := d.maze.believer_gates()
	var best := d.believers.open_gate
	var best_len := _gate_road(d, spawns, gates[best])
	for k in gates.size():
		var road := _gate_road(d, spawns, gates[k])
		if road > best_len + 0.0001:
			best_len = road
			best = k
	return best


static func _gate_road(d: CubeDirector, spawns: Array[Vector2], gate: Vector2) -> float:
	var out := INF
	for e: int in d.next_entrances():
		out = minf(out, d._road(spawns[e], gate))
	return out


## cube_t1.gd's: the open Believer Gate moved off a blocker when the god can pay. "" when nothing was done.
static func gate_switch(ctx: Dictionary) -> String:
	return CUBE_T1.gate_switch(ctx)


## The lantern bearer while he is alive and in the maze, else null (and in a chamber without him).
static func bearer(d: CubeDirector) -> Person:
	var rule := d.rule(&"bearer") as CubeBearer
	return rule.bearer() if rule != null else null


## Whoever a staged death may not take: the party's inquisitor, the lantern bearer and every stone-breaker.
static func rule_men(d: CubeDirector) -> Array[Person]:
	var out: Array[Person] = []
	if d.party() != null and is_instance_valid(d.party().inquisitor):
		out.append(d.party().inquisitor)
	if bearer(d) != null:
		out.append(bearer(d))
	var rule := d.rule(&"breaker") as CubeBreaker
	if rule != null:
		for id: int in rule._men:  # (a retreating one too, whom _man() no longer counts)
			var p: Person = instance_from_id(id) if is_instance_id_valid(id) else null
			if p != null and p.is_alive():
				out.append(p)
	return out


## The body for a power that needs one: the plain soldier nearest `spot`, else the believer nearest it, never one of rule_men(). Else null.
static func body_pick(d: CubeDirector, spot: Vector2) -> Person:
	var barred := rule_men(d)
	var soldiers: Array[Person] = []
	if d.party() != null:
		soldiers.assign(d.party().soldiers)
	for pool: Array[Person] in [soldiers, d.believers.all()]:
		var best: Person = null
		for p in pool:
			if p.is_alive() and not barred.has(p) and (best == null or p.ground_pos.distance_to(spot) < best.ground_pos.distance_to(spot)):
				best = p
		if best != null:
			return best
	return null


## The stone-breaker to work now: one who is hammering, else the first alive and in the maze; else null.
static func breaker(d: CubeDirector) -> Person:
	var rule := d.rule(&"breaker") as CubeBreaker
	if rule == null:
		return null
	var out: Person = null
	for id: int in rule._men:
		var p := rule._man(id)
		if p == null:
			continue
		if int(rule._men[id].gate) >= 0:
			return p
		if out == null:
			out = p
	return out


## Whether `p`'s death where he stands now would not fill the Gaze: no other marcher sees it (always so in a chamber without the Gaze).
static func unseen(d: CubeDirector, p: Person) -> bool:
	var gaze := d.rule(&"gaze") as CubeGaze
	if gaze == null:
		return true
	return not d.marchers().any(func(w: Person) -> bool: return w != p and gaze._sees(d, w, p.ground_pos))


## The keys a bot of `type` brings to the chamber: the type's whole tree up to the chamber's tier, as a god brings every learned key to a night
## (GodNight.night_loadout(); a god of level 20, 30 or 40 has points for all of them). The gauge limits the night, not a number of slots.
static func loadout(chamber_id: String, type: String) -> PackedStringArray:
	return GodTree.keys_for(type, CubeChamber.for_id(chamber_id).tier)


## Why behaviour_check will not play `chamber_id` with --god=`god` (and, for the probe, --probe-keys=`probe_keys`), else "". A higher chamber takes
## its own tier's god alone; a probe key must be one of that type's up to the chamber's tier (with no god, one of the rite's default loadout).
static func refusal(chamber_id: String, god: String, probe_keys := "") -> String:
	var tier := CubeChamber.for_id(chamber_id).tier
	var parts := god.split(":")
	if chamber_id != CubeChamber.T1 and god != "" and (parts.size() != 2 or int(parts[1]) != tier):
		return "god=%s chamber_tier=%d" % [god, tier]
	if probe_keys == "":
		return ""
	var allowed := GodTree.keys_for(parts[0], tier) if parts[0] in GodTree.RING else MissionBook.cube_rite(chamber_id).default_loadout
	for named in probe_keys.split(",", false):
		if not allowed.has(named.get_slice(":", 0)):
			return "probe_keys=%s (%s is not one of %s)" % [probe_keys, named.get_slice(":", 0), ",".join(allowed)]
	return ""


## Whether some door has no road to `stone` (on the open ground nearest each spawn). A hold laid on people stamps no cell and shuts nothing here.
static func road_shut(d: CubeDirector, grid: WalkGrid, stone: Vector2) -> bool:
	return d.maze.entrance_spawns().any(func(spawn: Vector2) -> bool: return not grid.reaches(d.snap(spawn), stone))


## Adds `dt` to `seal`'s running stretch of shut road ({"run", "longest"}); an open road ends the stretch.
static func seal_step(seal: Dictionary, shut: bool, dt: float) -> void:
	seal.run = float(seal.run) + dt if shut else 0.0
	seal.longest = maxf(float(seal.longest), float(seal.run))


## The chamber's own policy file, or null while there is none.
static func policy(chamber_id: String) -> GDScript:
	var path := "res://tools/dev/routes/%s.gd" % chamber_id
	return load(path) as GDScript if ResourceLoader.exists(path) else null


## One look of the chamber's policy of `type`: what it did, or "".
static func act(chamber_id: String, type: String, bc, ctx: Dictionary) -> String:
	var p := policy(chamber_id)
	return String(p.call("act", type, bc, ctx)) if p != null else ""


## The no-op player: the chamber's own, else cube_t1.gd's (Begin in every Plan, and nothing else).
static func act_none(bc, ctx: Dictionary) -> String:
	var d: CubeDirector = ctx.d
	var p := policy(d.chamber.id) if d != null else null
	return String(p.call("act_none", bc, ctx)) if p != null else CUBE_T1.act_none(bc, ctx)


## The bot's report line: the chamber's own, else cube_t1.gd's.
static func state(bc, ctx: Dictionary) -> String:
	var d: CubeDirector = ctx.d
	var p := policy(d.chamber.id) if d != null else null
	return String(p.call("state", bc, ctx)) if p != null else CUBE_T1.state(bc, ctx)
