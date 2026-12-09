extends RefCounted
## The scripted player's per-type policies for The King's Tribute at Tier 2 (Mission Cards §6.2, §8): four collection teams, each with one guard, 130 coin, the crown
## needs 80. One act_<type>(bc, ctx) for each god type (its Tier 1 + Tier 2 keys, GodTree.keys_for(type, 2)); behaviour_check launches `tax_t2` as tax_collector at Tier 2
## (`--at-tier=2`, GOD_T2.AT_TIERS). The Tier 1 board policies (god_t1/tax.gd) already play a TributeDirector from its public reads (collectors(), secure_eta, houses_left,
## knocking ...), so every type starts from them: a collector's guard sees a killing power fall, and a seen death only tolls the bell and stirs the Lantern (nothing is
## lost: the bell never loses), so the policy kills the collector who would secure soonest, unseen when the night can wait for it and seen when it cannot. A guard who sees his collector fall takes up the satchel once (Mission Cards R10 c): the deputy is one more collector in collectors(), so the same policies strike him next.

## The types whose policy is written.
const FILLED := ["ruin", "death", "veil", "passage", "decree", "dominion"]

const T1 := preload("res://tools/dev/routes/god_t1/tax.gd")


static func act_ruin(bc, ctx: Dictionary) -> String:
	return T1.act_ruin(bc, ctx)


static func act_death(bc, ctx: Dictionary) -> String:
	return T1.act_death(bc, ctx)


static func act_veil(bc, ctx: Dictionary) -> String:
	return T1.act_veil(bc, ctx)


static func act_passage(bc, ctx: Dictionary) -> String:
	return T1.act_passage(bc, ctx)


static func act_decree(bc, ctx: Dictionary) -> String:
	return T1.act_decree(bc, ctx)


static func act_dominion(bc, ctx: Dictionary) -> String:
	return T1.act_dominion(bc, ctx)


## The one-power bot's targets: none (god_gate.sh --one-power skips AT_TIERS scenarios).
static func one_power_targets(_bc, _ctx: Dictionary) -> Array[Dictionary]:
	return []


## The numbers the scenario's report lines print: the Tier 1 policy's.
static func state(bc, ctx: Dictionary) -> String:
	return String(T1.state(bc, ctx))
