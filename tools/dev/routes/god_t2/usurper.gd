extends RefCounted
## The scripted player's per-type policies for The Usurper (Tier 2 gate, spec 4.3): a stub until its task writes them. Each act_<type>(bc, ctx) casts
## nothing and returns ""; FILLED lists the types written; state() is the numbers the report lines print; one_power_targets() is where the
## one-power bot (god_t2.act_only) aims, as [{at, who, what, pool, dir[, mode]}].

## The types whose policy is written.
const FILLED := []


static func act_ruin(_bc, _ctx: Dictionary) -> String:
	return ""


static func act_death(_bc, _ctx: Dictionary) -> String:
	return ""


static func act_veil(_bc, _ctx: Dictionary) -> String:
	return ""


static func act_passage(_bc, _ctx: Dictionary) -> String:
	return ""


static func act_decree(_bc, _ctx: Dictionary) -> String:
	return ""


static func act_dominion(_bc, _ctx: Dictionary) -> String:
	return ""


static func state(_bc, _ctx: Dictionary) -> String:
	return ""


static func one_power_targets(_bc, _ctx: Dictionary) -> Array[Dictionary]:
	return []
