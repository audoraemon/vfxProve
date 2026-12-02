extends RefCounted
## The scripted player's per-type policies for The Three Omens (Tier 2 gate, spec 4.3 and 5.1): one act_<type>(bc, ctx) for each god type,
## playing only that type's Tier 1 + Tier 2 powers (GodTree.keys_for(type, 2)); behaviour_check --god=<type>:2 plays them through _scripted().
## `bc` is the behaviour_check script, ctx = {rules, slots, d (the OmensDirector), crowd, memo, mission}. Shells: each casts nothing until
## Task 8 writes it.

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


## The numbers the report lines print: the kind each crowd believes ("-" for none yet), the layout drawn and the sermon's seconds left.
static func state(_bc, ctx: Dictionary) -> String:
	var d := ctx.d as OmensDirector
	if d == null:
		return ""
	var r := d.report()
	var kinds := PackedStringArray()
	for k in r.believe:
		kinds.append(String(k) if String(k) != "" else "-")
	var casts := " casts=%d" % int(ctx.memo.casts) if ctx.has("memo") and ctx.memo.has("casts") else ""  # the one-power bot's successful casts
	return "believe=%s layout=%d sermon=%.0f%s" % [",".join(kinds), int(r.layout), d.sermon_left(), casts]
