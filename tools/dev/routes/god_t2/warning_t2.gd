extends RefCounted
## The scripted player's per-type policies for The Warning at Tier 2 (Mission Cards §6.1, §8): one act_<type>(bc, ctx) for each god type, playing only that
## type's Tier 1 + Tier 2 keys (GodTree.keys_for(type, 2)); behaviour_check launches `warning_t2` as warning at Tier 2 (`--at-tier=2`, GOD_T2.AT_TIERS).
## Each watchman now stands with an escort (escorts_per_watchman 1) who sees any kill beside him and carries the warning on. The Tier 1 policies already
## work a watchman at his post and a runner. This file adds the new layer for the two types whose single blow misses the escort: at a post, Ruin's Smite falls
## between the watchman and his escort (both inside its kill radius, nobody else near to see), and Death marks the escort first, then the watchman a
## moment later, the escort already down. The others (a wide Doom, a lift, a wall, Discord on the pair) already take both.

const GodT1W := preload("res://tools/dev/routes/god_t1/warning.gd")

## The types whose policy is written.
const FILLED := ["ruin", "death", "veil", "passage", "decree", "dominion"]


## KAK_WARNING_T1_ONLY=1 in the environment plays the Tier 1 policies unchanged, ignoring the escorts (the R10 check: they must not win all six gods).
static func _t1_only() -> bool:
	return OS.get_environment("KAK_WARNING_T1_ONLY") == "1"


## The watchmen at their posts with an escort beside them, the soonest set-off first: [{"w": the warning, "eta": seconds to his set-off, "escorts": [live escorts]}].
static func _escorted(ctx: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row: Dictionary in GodT1W._posted(ctx):
		var w: WarningDirector = row.w
		var live: Array[Person] = []
		for e in w.escorts:
			if WarningDirector._alive(e) and not e.inside:
				live.append(e)
		if not live.is_empty():
			out.append({"w": w, "eta": float(row.eta), "escorts": live})
	return out


## Where one bolt takes the watchman and every escort beside him (all within Smite's kill radius), clear of the buildings' reach where it can: the point round
## the pair's middle with the widest wall gap; Vector2.INF when the bolt cannot take them all.
static func _pair_aim(crowd: Crowd, m: Person, escorts: Array[Person]) -> Vector2:
	var mid := m.ground_pos
	for e in escorts:
		mid += e.ground_pos
	mid /= float(escorts.size() + 1)
	var best := Vector2.INF
	var best_gap := -1.0
	var tries: Array[Vector2] = [mid]
	for rad: float in [0.1, 0.2, 0.3]:
		for k in 12:
			tries.append(mid + Vector2.from_angle(TAU * float(k) / 12.0) * rad)
	for v in tries:
		var fits := v.distance_to(m.ground_pos) <= SmiteFx.KILL_R - 0.1
		for e in escorts:
			fits = fits and v.distance_to(e.ground_pos) <= SmiteFx.KILL_R - 0.1
		if not fits:
			continue
		var gap := GodT1W._wall_gap(crowd, v)
		if gap > best_gap:
			best_gap = gap
			best = v
	return best


## Ruin: at a post, Smite between the watchman and his escort when nobody else is near to see; else the Tier 1 work (Ember, the runner's bolt).
static func act_ruin(bc, ctx: Dictionary) -> String:
	GodT1W._start(ctx, "ruin")
	if not _t1_only() and bc._slot_ready(ctx.rules, ctx.slots, "smite"):
		for row: Dictionary in _escorted(ctx):
			var w: WarningDirector = row.w
			var aim := _pair_aim(ctx.crowd, w.messenger, row.escorts)
			if aim == Vector2.INF:
				continue
			var others := 0
			for group: Array[Person] in [(ctx.crowd as Crowd).citizens, (ctx.crowd as Crowd).soldiers]:
				for p in group:
					if is_instance_valid(p) and p.is_alive() and not p.inside and p != w.messenger and not row.escorts.has(p) 							and p.ground_pos.distance_to(aim) <= GodT1W.UNSEEN + GodT1W.MOVE_ROOM:
						others += 1
			if others == 0:
				ctx.rules.cast(ctx.slots.smite, aim)
				return "smite between the watchman and his escort (%s, sets off in %.0f s)" % [w.post_name.to_lower(), float(row.eta)]
	return GodT1W.act_ruin(bc, ctx)


## Death: at a post, Death Mark on the escort first (he is down before his watchman's mark, a moment later, takes); then the Tier 1 work.
static func act_death(bc, ctx: Dictionary) -> String:
	GodT1W._start(ctx, "death")
	if not _t1_only() and bc._slot_ready(ctx.rules, ctx.slots, "deathmark"):
		for row: Dictionary in _escorted(ctx):
			if (row.w as WarningDirector).messenger.statuses.has(&"frail"):
				continue  # his mark is on: the next one
			if float(row.eta) >= DeathMarkFx.MARK_TIME * 2.0 + 2.5:
				for e: Person in row.escorts:
					if not e.statuses.has(&"frail"):
						ctx.rules.cast(ctx.slots.deathmark, e.ground_pos)
						return "deathmark the escort first (%s, sets off in %.0f s)" % [(row.w as WarningDirector).post_name.to_lower(), float(row.eta)]
			break  # his escort is marked (or there is no time): the Tier 1 work marks him
	return GodT1W.act_death(bc, ctx)


static func act_veil(bc, ctx: Dictionary) -> String:
	return GodT1W.act_veil(bc, ctx)


static func act_passage(bc, ctx: Dictionary) -> String:
	return GodT1W.act_passage(bc, ctx)


static func act_decree(bc, ctx: Dictionary) -> String:
	return GodT1W.act_decree(bc, ctx)


static func act_dominion(bc, ctx: Dictionary) -> String:
	return GodT1W.act_dominion(bc, ctx)


## The one-power bot's targets: none (god_gate.sh --one-power skips AT_TIERS scenarios).
static func one_power_targets(_bc, _ctx: Dictionary) -> Array[Dictionary]:
	return []


## The numbers the scenario's report lines print: the Tier 1 line, with the escorts still standing.
static func state(bc, ctx: Dictionary) -> String:
	var d := ctx.d as StarfallDirector
	if d == null:
		return ""
	var n := 0
	for w in d.stars:
		for e in w.escorts:
			n += 1 if WarningDirector._alive(e) else 0
	var casts := " casts=%d" % int(ctx.memo.casts) if ctx.has("memo") and ctx.memo.has("casts") else ""  # the one-power bot's successful casts
	return "%s escorts=%d%s" % [GodT1W.state(bc, ctx), n, casts]
