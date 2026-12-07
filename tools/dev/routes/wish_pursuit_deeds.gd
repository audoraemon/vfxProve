extends RefCounted
## The scripted pursuit of the deed wishes (Shared Wish Pool SP-7b; spec §8): RuinWish, PunishWish, RescueWish, PressedWish, MercyWish,
## FrightWish and BailiffWish. WishPursuit.registry() merges steps() in; each step is Callable(bc, ctx, rules, slots, wish) -> String, the
## cast's words or "" for nothing cast. Every cast goes through WishPursuit.cast (the avoid list holds back harm to what other wishes keep).
## Per god type only that type's own keys are used (ctx.slots); a kind a type has no power for returns "" (the wish is not that type's).
## No class_name: preloaded by WishPursuit, as the policy files are.

const GOD := preload("res://tools/dev/routes/god_t1.gd")

## A cast that kills lands this far (tiles) from those it must spare (a rescued child), beyond its kill radius.
const SPARE_PAD := 0.4
## A scare falls this far from the one scared, on the side away from the gate he is to run to (Smite's kill radius is 0.6, its blow 0.7).
const SCARE_GAP := 1.6
## Seconds before a Death Mark is cast on a man it already holds (the fuse).
const MARK_HOLD := 20.0
## A whisper's step: the spot a turned soldier is sent to, this far from where he stands.
const WHISPER_STEP := 1.2
## How far past a brother an outside spot is looked for when a Skylift sets him out of the walls.
const LIFT_REACH := 8.0


## The steps, by the wish script they serve.
static func steps() -> Dictionary:
	return {
		RuinWish: ruin,
		PunishWish: punish,
		RescueWish: rescue,
		PressedWish: pressed,
		MercyWish: mercy,
		FrightWish: fright,
		BailiffWish: bailiff,
	}


# --- Small pieces -------------------------------------------------------------------------------------------------------------

## The god type whose policy plays: the one whose first key sits in the slots.
static func type_of(slots: Dictionary) -> String:
	for pair: Array in [["smite", "ruin"], ["deathmark", "death"], ["doom", "veil"], ["skylift", "passage"], ["noleave", "decree"], ["whisper", "dominion"]]:
		if slots.has(pair[0]):
			return String(pair[1])
	return ""


static func _ready(bc, ctx: Dictionary, key: String) -> bool:
	return bc._slot_ready(ctx.rules, ctx.slots, key)


static func _cast(ctx: Dictionary, key: String, at: Vector2, extra := {}) -> bool:
	return WishPursuit.cast(ctx, ctx.rules, key, at, extra) != null


## No one of `keep` (Person or freed) within `r` of `at`.
static func _clear(keep: Array, at: Vector2, r: float) -> bool:
	for v: Variant in keep:
		if MissionDirector._alive(v) and (v as Person).ground_pos.distance_to(at) <= r:
			return false
	return true


static func _alive(v: Variant) -> bool:
	return MissionDirector._alive(v)


## A walkable spot WHISPER_STEP from `who` (his own place when none).
static func _near_spot(ctx: Dictionary, who: Person) -> Vector2:
	var grid: WalkGrid = ctx.crowd._grid
	var at := who.ground_pos + Vector2(WHISPER_STEP, 0.0)
	var snap := grid.nearest_walkable(at) if grid != null else at
	return snap if snap != Vector2.INF else who.ground_pos


## The nearest gate out of the walls to `at`.
static func _gate_near(at: Vector2) -> Vector2:
	var best := Vector2.INF
	for g: Vector2 in MercyWish.exits():
		if best == Vector2.INF or g.distance_to(at) < best.distance_to(at):
			best = g
	return best


## Who stands in the way of a kill at `at` and must be spared: `keep`, within r. Unseen kills wait while a witness would see them.
static func _witnessed(ctx: Dictionary, at: Vector2, who: Person) -> bool:
	return (ctx.crowd as Crowd).nearest_witness(at, who) != null


# --- The killing --------------------------------------------------------------------------------------------------------------

## Kill `who` with the type's power, sparing `keep`; `unseen` casts only where nobody would see him fall. The cast's words, "" for none
## (not ready, no power, someone to spare in reach, a witness).
static func kill(bc, ctx: Dictionary, who: Person, keep: Array, unseen := false) -> String:
	if not _alive(who) or who.inside:
		return ""
	var rules: Rules = ctx.rules
	var slots: Dictionary = ctx.slots
	var now: float = rules.time_left
	match type_of(slots):
		"ruin":
			var at := GOD.road_ahead(who, SmiteFx.T_STRIKE)
			if _ready(bc, ctx, "smite") and _clear(keep, at, SmiteFx.HIT_R + SPARE_PAD) and not (unseen and _witnessed(ctx, at, who)):
				if _cast(ctx, "smite", at):
					return "smite %s" % _who(who)
		"death":
			var marked: float = float(ctx.memo.get("wp_mark_%d" % who.get_instance_id(), INF))
			if _ready(bc, ctx, "deathmark") and (marked == INF or marked - now >= MARK_HOLD) and not (unseen and _witnessed(ctx, who.ground_pos, who)):
				if _cast(ctx, "deathmark", who.ground_pos):
					ctx.memo["wp_mark_%d" % who.get_instance_id()] = now
					return "death mark %s" % _who(who)
		"veil":
			var at := GOD.road_ahead(who, SilentDoom.T_STRIKE)
			if _ready(bc, ctx, "doom") and _clear(keep, at, GOD.doom_r(ctx.crowd, at) + SPARE_PAD) and not (unseen and _witnessed(ctx, at, who)):
				if _cast(ctx, "doom", at):
					return "doom %s" % _who(who)
		"passage":
			var at := GOD.road_ahead(who, WindfallFx.T_DROP)
			if _ready(bc, ctx, "windfall") and _clear(keep, at, WindfallFx.LENGTH * 0.5 + SPARE_PAD) and not (unseen and _witnessed(ctx, at, who)):
				var way := (GOD.road_ahead(who, WindfallFx.T_DROP + 0.5) - who.ground_pos)
				way = way.normalized() if way.length() > 0.01 else Vector2.RIGHT
				if _cast(ctx, "windfall", at, {"dir": way.orthogonal(), "mode": "stone"}):
					return "windfall on %s" % _who(who)
		"decree":
			if GOD.amber_pending(ctx):
				return GOD.amber_breath(bc, ctx)
			if _clear(keep, who.ground_pos, NoLeaveFx.RADIUS + SPARE_PAD) and not (unseen and _witnessed(ctx, who.ground_pos, who)):
				if GOD.cast_amber(bc, ctx, who.ground_pos, [who]):
					return "a cell round %s, then the breath" % _who(who)
		"dominion":
			# Madness (Tier 2) sets him raving; Discord alone takes no life.
			if slots.has("madness") and _ready(bc, ctx, "madness") and _clear(keep, who.ground_pos, 2.0) \
					and not (unseen and _witnessed(ctx, who.ground_pos, who)):
				if _cast(ctx, "madness", who.ground_pos):
					return "madness on %s" % _who(who)
	return ""


## Turn `who` (a soldier) with the type's power if it has a turning one -- Dominion's Discord (confused) or Whisper -- else kill him.
static func turn_or_kill(bc, ctx: Dictionary, who: Person, keep: Array) -> String:
	if not _alive(who) or who.inside:
		return ""
	if type_of(ctx.slots) == "dominion":
		if RescueWish.turned_man(who):
			return ""
		if _ready(bc, ctx, "discord") and _cast(ctx, "discord", who.ground_pos):
			return "discord %s" % _who(who)
		if _ready(bc, ctx, "whisper") and _cast(ctx, "whisper", who.ground_pos, {"target": who, "to": _near_spot(ctx, who)}):
			return "whisper %s" % _who(who)
		return ""
	return kill(bc, ctx, who, keep)


static func _who(p: Person) -> String:
	return "(%.1f, %.1f)" % [p.ground_pos.x, p.ground_pos.y]


# --- The wishes ---------------------------------------------------------------------------------------------------------------

## Destroy the marked building: Ruin burns it (Ember) or brings a Tier 2 blow down on it; Passage drops a load (Windfall: oil on what burns,
## stone on the rest) or a Hellspark; the other types have nothing that brings a building down.
static func ruin(bc, ctx: Dictionary, _rules: Rules, slots: Dictionary, w: RuinWish) -> String:
	var s := w.target
	if not is_instance_valid(s) or s.destroyed:
		return ""
	var at := s.center()
	var burning: bool = ctx.crowd.fires.is_burning(s)
	match type_of(slots):
		"ruin":
			if burning:
				return ""  # it burns down by itself
			if FireManager.burns(s) and _ready(bc, ctx, "ember") and _cast(ctx, "ember", at):
				return "ember the %s" % w.def.params.get("label", "building")
			for key: String in ["tornado", "scatter", "smite"]:
				if _ready(bc, ctx, key) and _cast(ctx, key, at):
					return "%s on the %s" % [key, w.def.params.get("label", "building")]
		"passage":
			if burning:
				return ""
			if _ready(bc, ctx, "windfall") and _cast(ctx, "windfall", at, {"dir": Vector2.RIGHT, "mode": "oil" if FireManager.burns(s) else "stone"}):
				return "windfall on the %s" % w.def.params.get("label", "building")
			if _ready(bc, ctx, "hellspark") and _cast(ctx, "hellspark", at):
				return "hellspark on the %s" % w.def.params.get("label", "building")
	return ""


## Kill the marked citizen; an "unseen" wish waits until no one would see him fall.
static func punish(bc, ctx: Dictionary, _rules: Rules, _slots: Dictionary, w: PunishWish) -> String:
	return kill(bc, ctx, w.target, [w.wisher], bool(w.def.params.get("unseen", false)))


## Save my child: kill or turn the soldier, the child spared.
static func rescue(bc, ctx: Dictionary, _rules: Rules, _slots: Dictionary, w: RescueWish) -> String:
	return turn_or_kill(bc, ctx, w.soldier, [w.child, w.wisher])


## Free the pressed man: both men, the first standing one first.
static func pressed(bc, ctx: Dictionary, _rules: Rules, _slots: Dictionary, w: PressedWish) -> String:
	for man: Variant in [w.soldier, w.mate]:
		if _alive(man) and not (w.engaged and RescueWish.turned_man(man as Person)):
			var did := turn_or_kill(bc, ctx, man as Person, [w.child, w.wisher])
			if did != "":
				return did
	return ""


## Keep the bailiff from the door: kill or turn him (each of the crew).
static func bailiff(bc, ctx: Dictionary, _rules: Rules, _slots: Dictionary, w: BailiffWish) -> String:
	for man: Variant in w.crew:
		if _alive(man):
			var did := turn_or_kill(bc, ctx, man as Person, [w.wisher])
			if did != "":
				return did
	return ""


## Lead out: Dominion whispers each to the gate nearest him; Passage lifts him over the wall; Ruin scares him from behind so he runs for the gate.
static func mercy(bc, ctx: Dictionary, _rules: Rules, slots: Dictionary, w: MercyWish) -> String:
	var who: Array = w.family if w.count() > 1 else [w.target]
	for v: Variant in who:
		if not _alive(v) or (v as Person).inside:
			continue
		var p := v as Person
		if Walls.outside(p.ground_pos):
			continue
		match type_of(slots):
			"dominion":
				if p.mind == Person.Mind.WHISPERED or p.held_by_god() or not _ready(bc, ctx, "whisper"):
					continue
				var gate := _gate_near(p.ground_pos)
				if gate != Vector2.INF and _cast(ctx, "whisper", p.ground_pos, {"target": p, "to": gate}):
					return "whisper a wisher's kin to the gate at (%.1f, %.1f)" % [gate.x, gate.y]
			"passage":
				var did := GOD.lift_out(bc, ctx, p, func(from: Vector2) -> Vector2: return GOD.outside_spot(bc, ctx, from, LIFT_REACH))
				if did != "":
					return "skylift " + did
			"ruin":
				if p.mind in [Person.Mind.PANIC, Person.Mind.FLEE] or not _ready(bc, ctx, "smite"):
					continue
				var gate := _gate_near(p.ground_pos)
				var away := (p.ground_pos - gate).normalized() if gate != Vector2.INF else Vector2.RIGHT
				var at := _walkable(ctx, p.ground_pos + away * SCARE_GAP)
				if at != Vector2.INF and _cast(ctx, "smite", at):
					return "smite behind a wisher's kin, to run him to the gate"
	return ""


## Frighten without harm: a blow aimed beside him, outside its reach (Ruin's Smite, Passage's Windfall laid off his way).
static func fright(bc, ctx: Dictionary, _rules: Rules, slots: Dictionary, w: FrightWish) -> String:
	for v: Variant in w.targets:
		if not _alive(v) or (v as Person).inside:
			continue
		var p := v as Person
		if p.mind in FestivalDirector.BROKE_MINDS or w._latched.has(p.get_instance_id()) or p.health < Person.HEALTH_CITIZEN:
			continue
		match type_of(slots):
			"ruin":
				if _ready(bc, ctx, "smite"):
					var at := _beside(ctx, p, SCARE_GAP, [])
					if at != Vector2.INF and _cast(ctx, "smite", at):
						return "smite beside a bully, unhurt"
			"passage":
				if _ready(bc, ctx, "windfall"):
					var at := _beside(ctx, p, WindfallFx.LENGTH * 0.5 + 1.8, [])
					if at != Vector2.INF:
						var way := (at - p.ground_pos).normalized()
						if _cast(ctx, "windfall", at, {"dir": way, "mode": "stone"}):
							return "windfall laid off a bully's way"
	return ""


## A walkable spot SCARE-away from `p` in one of eight directions, `skip` (people) clear of it; INF for none.
static func _beside(ctx: Dictionary, p: Person, gap: float, skip: Array) -> Vector2:
	for i in 8:
		var at := _walkable(ctx, p.ground_pos + Vector2.from_angle(TAU * float(i) / 8.0) * gap)
		if at != Vector2.INF and at.distance_to(p.ground_pos) >= gap - 0.3 and _clear(skip, at, 1.0):
			return at
	return Vector2.INF


## `at` if it is walkable ground (no grid: any), else INF.
static func _walkable(ctx: Dictionary, at: Vector2) -> Vector2:
	var grid: WalkGrid = ctx.crowd._grid
	if grid == null or grid.walkable(at):
		return at
	return Vector2.INF
