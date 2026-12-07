extends RefCounted
## The scripted player's per-type policies for The Spoiled Harvest at Tier 2 (Mission Cards §8): a stub, so far casting nothing. The family's task writes
## one act_<type>(bc, ctx) for each god type (its Tier 1 + Tier 2 keys, GodTree.keys_for(type, 2)) and lists the types in FILLED.
## behaviour_check launches `harvest_t2` as spoiled_harvest at Tier 2 (`--at-tier=2`, GOD_T2.AT_TIERS).

## The types whose policy is written.
const FILLED := []


## The one-power bot's targets: none until the policy is written. (god_gate.sh --one-power skips AT_TIERS scenarios.)
static func one_power_targets(_bc, _ctx: Dictionary) -> Array[Dictionary]:
	return []


## The numbers the scenario's report lines print: none yet.
static func state(_bc, _ctx: Dictionary) -> String:
	return ""
