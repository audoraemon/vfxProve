extends RefCounted
## The scripted player's per-type policies for The Broken Harvest at Tier 2 (Mission Cards §8): one act_<type>(bc, ctx) for each god type.
## behaviour_check launches `harvest_t2` as spoiled_harvest at Tier 2 (`--at-tier=2`, GOD_T2.AT_TIERS): four granaries (the fourth a dwelling by the
## north wall), five carters, a quota of 80. The Tier 1 policy works the granaries one by one off the director's `targets`, so it plays the
## fourth like the others; each type here is that route, kept as its own entry so a Tier 2 move can be added to it without touching Tier 1.

const GodH := preload("res://tools/dev/routes/god_t1/harvest.gd")

## The types whose policy is written.
const FILLED := ["ruin", "death", "veil", "passage", "decree", "dominion"]


static func act_ruin(bc, ctx: Dictionary) -> String:
	return GodH.act_ruin(bc, ctx)


static func act_death(bc, ctx: Dictionary) -> String:
	return GodH.act_death(bc, ctx)


## Veil: the quota is 80 of 140, so Blight must take the biggest stores first (a spoiled 40 and 30 together cost the crown 70); it lands on a
## granary guarded or not (T1-R7), so no watchman is cleared first.
static func act_veil(bc, ctx: Dictionary) -> String:
	var d := ctx.d as HarvestBoardDirector
	if d == null or not GodH._ready(bc, ctx, "blight"):
		return GodH.act_veil(bc, ctx) if d == null else ""
	var best: Structure = null
	var best_units := -1
	for i in d.targets.size():
		var s := d.targets[i]
		if d.razed(s) or d.ruined(s) or not is_instance_valid(s):
			continue
		var units := d.ledger.units(d.store_key(i)) + d.ledger.units(d.sacks_key(i))
		if units > best_units:
			best_units = units
			best = s
	if best == null:
		return ""
	ctx.rules.cast(int(ctx.slots.blight), best.center())
	return "blight the %s granary (%d grain)" % [d.store_names[d.targets.find(best)], best_units]


static func act_passage(bc, ctx: Dictionary) -> String:
	return GodH.act_passage(bc, ctx)


static func act_decree(bc, ctx: Dictionary) -> String:
	return GodH.act_decree(bc, ctx)


static func act_dominion(bc, ctx: Dictionary) -> String:
	return GodH.act_dominion(bc, ctx)


## The one-power bot's targets: none (god_gate.sh --one-power skips AT_TIERS scenarios).
static func one_power_targets(_bc, _ctx: Dictionary) -> Array[Dictionary]:
	return []


## The numbers the scenario's report lines print: each granary's stores and the reserve.
static func state(bc, ctx: Dictionary) -> String:
	return GodH.state(bc, ctx)
