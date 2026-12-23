class_name WishPursuit
extends RefCounted
## The shared-pool wish pursuit for the scripted god policies (Shared Wish Pool SP-7a; spec §8). Dispatcher only: the kinds' steps live in
## tools/dev/routes/wish_pursuit_deeds.gd / _signs.gd / _keep.gd (SP-7b/c/d), each registered below by one line.
## Everything here is off unless `ctx.wish_route` is set (behaviour_check --wish-route), so a policy without it casts exactly as before.

## Casts that destroy, burn, rot or kill: the ones allowed() holds back near what a wish keeps.
const HARM_KEYS := ["smite", "ember", "tornado", "hellspark", "hellfire", "doom", "blight", "breath", "deathmark", "pestilence", "raise", "madness",
	"houndgate", "discord", "scatter", "redefine"]
## Loud casts: a wish that wants the alarm kept low ("no_alarm") holds these back where someone would see them (seen()).
const LOUD_KEYS := ["smite", "ember", "tornado", "hellspark", "hellfire", "breath", "raise", "madness", "houndgate", "scatter", "discord"]
## How near (tiles) a harming cast may land to a structure or a person a wish keeps.
const KEEP_RADIUS := 3.0
const KEEP_PERSON_RADIUS := 2.0
## Who stands this near (tiles) where a loud cast lands is the one it strikes, not a witness to it (Smite's blow is 0.7).
const STRUCK_R := 1.0


## The kinds' steps: {the wish's script: Callable(bc, ctx, rules, slots, wish) -> String}. SP-7b (deeds) and SP-7c (signs) add one line each here.
static func registry() -> Dictionary:
	var r := {}
	# SP-7b: deeds   (RuinWish, PunishWish, RescueWish, PressedWish, MercyWish, FrightWish, BailiffWish)
	r.merge(preload("res://tools/dev/routes/wish_pursuit_deeds.gd").steps())
	# SP-7c: signs   (SignWish, FamilyWish, NeighboursWish)
	for k: Script in [SignWish, FamilyWish, NeighboursWish]:
		r[k] = WishPursuitSigns.step
	return r


## What the policy must not harm while the open wishes stand: {"structures": Array[Structure], "people": Array[Person], "no_alarm": bool,
## "no_toll": bool}. SP-7d adds one provider line in providers(); each fills the keys it knows into the dictionary it is given.
static func avoid(ctx: Dictionary) -> Dictionary:
	var out := {"structures": [], "people": [], "no_alarm": false, "no_toll": false}
	if not pursued(ctx):
		return out
	for p: Callable in providers():
		p.call(ctx, out)
	return out


## The avoid providers: Callable(ctx, out: Dictionary) -> void. SP-7d adds `wish_pursuit_keep.gd`'s here.
static func providers() -> Array[Callable]:
	var r: Array[Callable] = []
	# SP-7d: keep and at-win
	r.append(WishPursuitKeep.provide)
	return r


## The run pursues wishes (--wish-route) and has a night with a Descent.
static func pursued(ctx: Dictionary) -> bool:
	return bool(ctx.get("wish_route", false)) and ctx.get("mission") != null and (ctx.mission as Mission).descent() != null


## The night's open wishes the policy works on first. A run that names its wishes (`--wishes=`, Mission.forced_mission_wishes) works on those:
## a wish heard beside them (a trait's late wish) is not kept and is pursued only through extras_step(), on a look the mission left free
## (2026-12-23: pursued first, it cost Ruin Warning nights to the Lantern -- the Smite went to scaring the brother to the gate). A run that
## names none works on every open wish, as before.
static func open_wishes(ctx: Dictionary) -> Array[Wish]:
	var out: Array[Wish] = []
	if not pursued(ctx):
		return out
	for w in (ctx.mission as Mission).descent().wishes:
		if w.status == Objective.Status.PENDING:
			out.append(w)
	var named := named_ids(ctx)
	if named.is_empty():
		return out
	var aim: Array[Wish] = []
	for w in out:
		if w.def.id in named:
			aim.append(w)
	return aim


## The open wishes heard beside the named ones (empty when the run names none: open_wishes() has them all then).
static func extras(ctx: Dictionary) -> Array[Wish]:
	var out: Array[Wish] = []
	var named := named_ids(ctx)
	if not pursued(ctx) or named.is_empty():
		return out
	for w in (ctx.mission as Mission).descent().wishes:
		if w.status == Objective.Status.PENDING and not w.def.id in named:
			out.append(w)
	return out


## The ids of the wishes the run forces (`--wishes=`), empty when the night drew its own.
static func named_ids(ctx: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if ctx.get("mission") == null:
		return out
	for d: WishDef in (ctx.mission as Mission).forced_mission_wishes:
		out.append(d.id)
	return out


## One look for the extras (behaviour_check._scripted(), when the policy's own look cast nothing or only a filler): the first extra wish whose
## kind has a registered step and whose step cast something; its words, or "". The mission comes first, so an extra waits for a free look.
static func extras_step(bc, ctx: Dictionary) -> String:
	return _first_step(bc, ctx, ctx.rules, ctx.slots, extras(ctx), [])


## One look: the first open wish (not in `own`, the ids the policy handles itself) whose kind has a registered step and whose step cast something.
## Returns that cast's words, "" when nothing was cast (or the run does not pursue wishes).
static func step(bc, ctx: Dictionary, rules: Rules, slots: Dictionary, own: Array = []) -> String:
	if not pursued(ctx):
		return ""
	return _first_step(bc, ctx, rules, slots, open_wishes(ctx), own)


static func _first_step(bc, ctx: Dictionary, rules: Rules, slots: Dictionary, wishes: Array[Wish], own: Array) -> String:
	if wishes.is_empty():
		return ""
	var reg := registry()
	if reg.is_empty():
		return ""
	for w in wishes:
		if w.def.id in own:
			continue
		var script: Script = w.get_script()
		if not reg.has(script):
			continue
		var did: String = String((reg[script] as Callable).call(bc, ctx, rules, slots, w))
		if did != "":
			return did
	return ""


## May a cast of `key` land at `at` (on `target`, a Person or null) without harming what the open wishes keep? A loud cast breaks a quiet wish
## ("no_alarm") only where someone would see it: unseen, it raises no alarm (2026-12-23: held back everywhere, Ruin -- Smite and Ember, both
## loud -- could cast nothing on a Warning night forced to Unheard Omen, the watchman set off, and the bell it should keep silent rang).
static func allowed(ctx: Dictionary, key: String, at: Vector2, target = null) -> bool:
	if not pursued(ctx) or not key in HARM_KEYS:
		return true
	var keep := avoid(ctx)
	if bool(keep.get("no_alarm", false)) and key in LOUD_KEYS and seen(ctx, at, target):
		return false
	for s: Structure in keep.structures:
		if is_instance_valid(s) and not s.destroyed and s.distance_to(at) <= KEEP_RADIUS:
			return false
	for p: Person in keep.people:
		if p == target or (is_instance_valid(p) and p.ground_pos.distance_to(at) <= KEEP_PERSON_RADIUS):
			return false
	return true


## Someone would see a cast land at `at` (Crowd.nearest_witness): `target` and whoever stands within STRUCK_R of `at` (the one struck)
## are no witness. No crowd: seen, so a quiet wish holds the cast back.
static func seen(ctx: Dictionary, at: Vector2, target = null) -> bool:
	var crowd = ctx.get("crowd")
	if crowd == null or not is_instance_valid(crowd):
		return true
	var c := crowd as Crowd
	var skip := {}
	for group: Array[Person] in [c.citizens, c.soldiers]:
		for p in group:
			if is_instance_valid(p) and p.ground_pos.distance_to(at) <= STRUCK_R:
				skip[p.get_instance_id()] = true
	return c.nearest_witness(at, target as Person if target is Person else null, skip) != null


## The policies' cast: rules.cast of the slot `key`, refused (null) when a wish keeps what it would harm. Off (no --wish-route) it is rules.cast.
static func cast(ctx: Dictionary, rules: Rules, key: String, at: Vector2, extra := {}):
	if not allowed(ctx, key, at, extra.get("target")):
		return null
	return rules.cast(int(ctx.slots[key]), at, extra)
