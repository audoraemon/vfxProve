extends RefCounted
## The scripted player's per-type policies for The Tax Collector (god T1R, spec 5.3 and 9): one act_<type>(bc, ctx) for each god type, playing only
## that type's two Tier 1 powers (GodTree.keys_for(type, 1)); behaviour_check --god=<type>:1 plays them through _scripted(). `bc` is the
## behaviour_check script, ctx = {rules, slots, d (the director), crowd, memo, mission} as for tier1_b.gd. Each returns what it cast, or "".
##   ruin     Smite where the fall goes unseen (B's, led ahead), as a last chance, or once he has been in the street a few seconds (seen: the
##            bell tolls, the Lantern stirs, nothing is lost); Ember on the counting-house for the last one hiding.
##   death    Death Mark a collector with 11 s of street left (a marked man indoors at the fuse lives); Raise the Dead has no work here.
##   veil     Blight the Bell Tower first (a seen death then rings nothing), then Silent Doom on a collector in the street (A's, unseen first).
##   passage  Skylift takes a collector in the street (and whoever walks with him) and sets him down beyond the nearest wall; a Windfall of
##            stone by the counting-house's door smokes the next one out.
##   decree   Leaving Is Prohibited over a debtor's door as he comes out (or on him in the street), then Breathing Is Prohibited on him
##            once the cell holds him: he cannot run from it, and dies with his guards.
##   dominion Mind Whisper relayed: a hop of 9 toward the way off the map each time the last has been reached, until he is out of the walls.

## God gate marker (Tier 1 rework G3): `const BOARD := true` makes god_gate.sh play this mission's board version, judged at wins 3/3. A branch flips it.
const BOARD := true

## The types whose policy is written.
const FILLED := ["ruin", "death", "veil", "passage", "decree", "dominion"]

const GOD := preload("res://tools/dev/routes/god_t1.gd")
const B := preload("res://tools/dev/routes/tier1_b.gd")

## Ruin: the seconds a collector has been in the street this leg before a seen Smite is struck on him (tunable).
const RUIN_PATIENCE := 5.0
## Ruin: the seconds a visit has left when the bolt is cast at the door (SmiteFx.T_STRIKE 0.35 and a look's tenth over).
const RUIN_DOOR := 0.45
## Death: the street seconds a Death Mark needs (its MARK_TIME and a second over: 5.5 since the Death Mark adjustment), and the pace a marked
## man walks at (DeathMarkFx.SLOW).
const DEATH_STREET := DeathMarkFx.MARK_TIME + 1.0
## Seconds with no cast after which a cast at the counting-house's door smokes the next collector out (the A policy's TAX_SMOKE_AFTER).
const SMOKE_AFTER := 30.0
## Passage: how far beyond the wall's margin Skylift sets a collector down.
const LIFT_BEYOND := 1.0
## Decree: Leaving Is Prohibited is laid over a debtor's door LIP_LEAD seconds before he comes out (it seals NoLeaveFx.T_SEAL on, and he walks
## out into it).
const LIP_LEAD := 1.2
## Dominion: how far a hop of the whisper goes (REACH is 10).
const WHISPER_HOP := 9.0


# --- Shared pieces -----------------------------------------------------------------------------------------------------------

## The pool wishes this policy pursues itself (WishPursuit.step skips them).
const WISH_OWN: Array = ["bloodless_rebellion", "broken_authority", "corrupt_collector", "merchant_plea", "poor_fortune"]


## The collectors out in the open now: walking or fleeing, alive, not indoors.
static func _street(d: AssassinateDirector) -> Array[AssassinateDirector.Quarry]:
	var out: Array[AssassinateDirector.Quarry] = []
	for q in d.quarries:
		if q.dead or not q.state in [AssassinateDirector.State.WALKING, AssassinateDirector.State.FLEEING]:
			continue
		if MissionDirector._alive(q.target) and not (q.target as Person).inside:
			out.append(q)
	return out


## The second of the night (mission seconds); the director's clock.
static func _now(ctx: Dictionary) -> float:
	return float((ctx.d as AssassinateDirector)._clock)


## Notes a cast in the policy's memo and passes its words on.
static func _did(ctx: Dictionary, words: String) -> String:
	if words != "":
		ctx.memo["last"] = _now(ctx)
	return words


## Seconds since the policy's last cast.
static func _since(ctx: Dictionary) -> float:
	return _now(ctx) - float(ctx.memo.get("last", 0.0))


## Between collectors (one stopped, none out, the next waiting), with the policy's last cast SMOKE_AFTER ago: the spot by the counting-house's
## door a cast smokes the next one out at (AssassinateDirector._on_cast()); Vector2.INF when it is not time.
static func _smoke_spot(bc, ctx: Dictionary) -> Vector2:
	var d := ctx.d as AssassinateDirector
	if d.stopped() > 0 and not d._anyone_out() and d._next_waiting() != null and _since(ctx) >= SMOKE_AFTER:
		return bc._tax_smoke_spot(d, ctx.crowd)
	return Vector2.INF


## The road `q` is on to where he is bound: the grid's path from him to his stop (or the Citadel), and its length in seconds at his pace.
static func _road(ctx: Dictionary, q: AssassinateDirector.Quarry) -> PackedVector2Array:
	var d := ctx.d as AssassinateDirector
	var goal: Vector2 = d._leg_goal(q) if q.state == AssassinateDirector.State.WALKING else d._hide_goal(q)
	return (ctx.crowd as Crowd)._grid.path(q.target.ground_pos, goal)


static func _road_seconds(q: AssassinateDirector.Quarry, road: PackedVector2Array, pace: float) -> float:
	var at: Vector2 = q.target.ground_pos
	var len_ := 0.0
	for step in road:
		len_ += at.distance_to(step)
		at = step
	return len_ / maxf(pace, 0.1)


# --- The board night (the King's Tribute) ---------------------------------------------------------------------------------------
## Three collectors set out at 0:00 and the god wins once fewer than the quota's coin can still be secured (QuotaObjective). A policy plays
## like a player: from 0:00, the collector who would secure soonest first, aimed where he will stand as the power lands, and a doorstep kill
## (the hush keeps it unseen) before one in the street unless the night has no time to wait. A board policy runs only for a TributeDirector;
## the single-star paths of every act_<type> are untouched.

## Seconds of slack kept between the last needed cast and the first collector's securing before a seen kill is taken.
const BOARD_MARGIN := 12.0
## Seconds a player waits on a clean kill since his last cast before he takes the soonest collector seen.
const BOARD_WAIT := 12.0
## Extra reach added to a witness's sight when a spot is judged unseen (people walk on while the power falls).
const BOARD_SIGHT := 0.6
## Decree: a cell is laid on a collector when the breath will be ready within this many seconds of its seal (the cell holds him 15).
const BOARD_CELL_EARLY := 8.0


## Collectors still on their round, the one who would secure soonest first.
static func _order(d: TributeDirector, ctx := {}) -> Array[AssassinateDirector.Quarry]:
	var out: Array[AssassinateDirector.Quarry] = d.collectors()
	out.sort_custom(func(a: AssassinateDirector.Quarry, b: AssassinateDirector.Quarry) -> bool: return d.secure_eta(a) < d.secure_eta(b))
	return _wish_order(d, ctx, out)


# --- Wish steps (Wish Rework WR-6) -------------------------------------------------------------------------------------------
## With ctx.wish_route set, the night's open Tribute wishes are pursued: the marked collector first (Broken Authority; The Corrupt Collector, who is
## removed ALIVE and so never killed), the collectors due at a kept house first (A Poor Man's Fortune, The Merchant's Plea: all of them are stopped, the
## play going on past the win until the house is held), and no collector killed at all for Bloodless Rebellion. With it off nothing here changes a cast.

## The night's open wishes of the Tribute's runners when the wishes are pursued; empty otherwise.
static func _open_wishes(ctx: Dictionary) -> Array[Wish]:
	var out: Array[Wish] = []
	if not bool(ctx.get("wish_route", false)) or ctx.get("mission") == null:
		return out
	var night: Descent = (ctx.mission as Mission).descent()
	if night == null:
		return out
	for w in night.wishes:
		if w.status == Objective.Status.PENDING and (w is CollectorWish or w is DebtorWish or w is KeepAliveWish):
			out.append(w)
	return out


## The open CollectorWish's collector in `mode` ("abandon" or "stopped") while he is on his round; null for none.
static func _marked(ctx: Dictionary, mode: String) -> AssassinateDirector.Quarry:
	for w in _open_wishes(ctx):
		var c := w as CollectorWish
		if c != null and String(c.def.params.get("mode", "")) == mode and c.quarry != null and (ctx.d as TributeDirector).on_round(c.quarry):
			return c.quarry
	return null


## The houses the open debtor wishes keep.
static func _kept_houses(ctx: Dictionary) -> Array[Structure]:
	var out: Array[Structure] = []
	for w in _open_wishes(ctx):
		var h := w as DebtorWish
		if h != null and h.target != null:
			out.append(h.target)
	return out


## Bloodless Rebellion is open: no collector may die.
static func _bloodless(ctx: Dictionary) -> bool:
	for w in _open_wishes(ctx):
		if w is KeepAliveWish:
			return true
	return false


## The collectors the god must not kill: all of them for Bloodless Rebellion, the CORRUPT COLLECTOR for his wish.
static func _spared(ctx: Dictionary) -> Array[AssassinateDirector.Quarry]:
	var out: Array[AssassinateDirector.Quarry] = []
	if _bloodless(ctx):
		out.assign((ctx.d as TributeDirector).collectors())
	else:
		var m := _marked(ctx, "abandon")
		if m != null:
			out.append(m)
	return out


## `order` with the wishes' collectors first: the marked one, then those due at a kept house (the one nearest it in his round first).
static func _wish_order(d: TributeDirector, ctx: Dictionary, order: Array[AssassinateDirector.Quarry]) -> Array[AssassinateDirector.Quarry]:
	if ctx.is_empty() or not bool(ctx.get("wish_route", false)):
		return order
	var houses := _kept_houses(ctx)
	var marked := _marked(ctx, "abandon")
	if marked == null:
		marked = _marked(ctx, "stopped")
	if marked == null and houses.is_empty():
		return order
	var rank := func(q: AssassinateDirector.Quarry) -> int:
		if q == marked:
			return 0
		var best := 99
		for h in houses:
			var at := q.stops.find(h, q.leg)
			if at >= 0:
				best = mini(best, at - q.leg + 1)
		return best if best < 99 else 100
	var out: Array[AssassinateDirector.Quarry] = order.duplicate()
	out.sort_custom(func(a: AssassinateDirector.Quarry, b: AssassinateDirector.Quarry) -> bool:
		var ra := int(rank.call(a))
		var rb := int(rank.call(b))
		return ra < rb if ra != rb else d.secure_eta(a) < d.secure_eta(b))
	return out


## Blight on the first collector who must be taken off his round alive (the CORRUPT COLLECTOR; every collector for Bloodless Rebellion), out in the
## open, aimed at his feet: he falls ill and is sent home (TR-5). "" when none is to be sickened or Blight is not ready.
static func _sicken(bc, ctx: Dictionary) -> String:
	var rules: Rules = ctx.rules
	var d := ctx.d as TributeDirector
	if not bc._slot_ready(rules, ctx.slots, "blight"):
		return ""
	var pool: Array[AssassinateDirector.Quarry] = []
	if _bloodless(ctx):
		pool = _order(d, ctx)
	else:
		var m := _marked(ctx, "abandon")
		if m != null:
			pool.append(m)
	for q in pool:
		var p: Person = q.target
		if p.inside or p.home_sick:
			continue
		WishPursuit.cast(ctx, rules, "blight", p.ground_pos)
		return _did(ctx, "blight %s: he falls ill and goes home" % q.label)
	return ""


## Where `q` will stand `secs` from now along the road he is on at his pace now (a man who knocks stays at his door).
static func _stand(d: TributeDirector, q: AssassinateDirector.Quarry, secs: float, pace := 1.0) -> Vector2:
	var p: Person = q.target
	if d.knocking(q) and d.knock_left(q) > secs:
		return p.ground_pos
	return GOD.road_ahead(p, secs * pace)


## A power falling at `spot` (the ones within `radius` of it fall too) would be seen by nobody out of doors: no one else stands or will stand
## within his sight of it (a soldier or watchman sees further).
static func _unseen_at(crowd: Crowd, who: Person, spot: Vector2, radius: float) -> bool:
	for group: Array[Person] in [crowd.citizens, crowd.soldiers]:
		for o in group:
			if not is_instance_valid(o) or o == who or not o.is_alive() or o.inside:
				continue
			var gap := o.ground_pos.distance_to(spot)
			if gap <= radius:
				continue
			if gap <= crowd.witness_reach(o, true) + BOARD_SIGHT:
				return false
	return true


## Seconds the night can wait for a clean kill: the first securing less the casts still to come at `cd` apart, the power's own `lead` and the margin.
static func _slack(d: TributeDirector, order: Array[AssassinateDirector.Quarry], lead: float, cd: float) -> float:
	if order.is_empty():
		return 0.0
	var soon := INF
	for q in order:
		soon = minf(soon, d.secure_eta(q))
	return soon - lead - float(order.size() - 1) * cd - BOARD_MARGIN


## One killing power (Silent Doom, Smite, Death Mark) on the collectors: the first of them (soonest to secure) whose kill would be unseen -- a
## doorstep first -- or, when the night has no time to wait, the soonest. `fall` is where the kill lands from `lead` seconds on (a mark's
## death: a marked man walks at DeathMarkFx.SLOW). The cast it made, as {"q", "at"}; empty for none.
static func _pick_kill(bc, ctx: Dictionary, key: String, lead: float, cd: float, radius: float, pace := 1.0) -> Dictionary:
	var rules: Rules = ctx.rules
	var d := ctx.d as TributeDirector
	if not bc._slot_ready(rules, ctx.slots, key):
		return {}
	var order := _order(d, ctx)
	var slack := _slack(d, order, lead, cd)
	var first := {}
	var spared := _spared(ctx)
	for q in order:
		if spared.has(q):
			continue  # a wish: this collector leaves his round alive
		var p: Person = q.target
		var fall := _stand(d, q, lead, pace)
		var cast_at := fall if pace >= 1.0 else p.ground_pos
		if d.knocking(q) and d.knock_left(q) <= lead * pace:
			continue  # he walks on before it lands
		if key == "deathmark" and (DeathMarkFx.is_marked(p) or DeathMarkFx.target_at(ctx.crowd._field, cast_at) != p):
			continue  # marked already, or someone nearer the click would take the mark
		var row := {"q": q, "at": cast_at}
		if first.is_empty():
			first = row
		if _unseen_at(ctx.crowd, p, fall, radius):
			return row
	return first if slack <= 0.0 or _since(ctx) >= BOARD_WAIT else {}


## The house of the collector who would secure soonest, one he has not reached (not the one he knocks at), still holding coin and whole: where a spare
## that spoils a house (Blight, Ember) is aimed; Vector2.INF for none. `door`: the house's door instead of its middle.
static func _spare_house(d: TributeDirector, ctx: Dictionary) -> Vector2:
	var crowd: Crowd = ctx.crowd
	for q in _order(d, ctx):
		var first := q.leg + (1 if d.knocking(q) else 0)
		for i in range(first, q.stops.size()):
			var h: Structure = q.stops[i]
			if is_instance_valid(h) and d.house_coin(h) > 0 and not h.destroyed and not h.blighted and not crowd.fires.is_burning(h) \
					and not _kept_houses(ctx).has(h):  # (a wish keeps this house whole)
				return h.center()
	return Vector2.INF


static func _board_ruin(bc, ctx: Dictionary) -> String:
	var rules: Rules = ctx.rules
	var row := _pick_kill(bc, ctx, "smite", SmiteFx.T_STRIKE, 10.0, 0.6)
	if not row.is_empty():
		var q: AssassinateDirector.Quarry = row.q
		WishPursuit.cast(ctx, rules, "smite", row.at)
		return _did(ctx, "smite %s (%.0f s to secure)" % [q.label, (ctx.d as TributeDirector).secure_eta(q)])
	if bc._slot_ready(rules, ctx.slots, "ember"):
		var house := _spare_house(ctx.d, ctx)
		if house != Vector2.INF:
			WishPursuit.cast(ctx, rules, "ember", house)
			return _did(ctx, "ember a house ahead of the collector who secures soonest")
	return ""


static func _board_death(bc, ctx: Dictionary) -> String:
	var rules: Rules = ctx.rules
	var row := _pick_kill(bc, ctx, "deathmark", DeathMarkFx.MARK_TIME, 2.0, 0.0, DeathMarkFx.SLOW)
	if not row.is_empty():
		var q: AssassinateDirector.Quarry = row.q
		WishPursuit.cast(ctx, rules, "deathmark", row.at)
		return _did(ctx, "death mark %s (%.0f s to secure)" % [q.label, (ctx.d as TributeDirector).secure_eta(q)])
	return ""


static func _board_veil(bc, ctx: Dictionary) -> String:
	var rules: Rules = ctx.rules
	var sick := _sicken(bc, ctx)
	if sick != "":
		return sick
	var row := _pick_kill(bc, ctx, "doom", SilentDoom.T_STRIKE, 10.0, SilentDoom.RADIUS)
	if not row.is_empty():
		var q: AssassinateDirector.Quarry = row.q
		WishPursuit.cast(ctx, rules, "doom", row.at)
		return _did(ctx, "doom %s (%.0f s to secure)" % [q.label, (ctx.d as TributeDirector).secure_eta(q)])
	if bc._slot_ready(rules, ctx.slots, "blight"):
		var house := _spare_house(ctx.d, ctx)
		if house != Vector2.INF:
			WishPursuit.cast(ctx, rules, "blight", house)
			return _did(ctx, "blight a house ahead of the collector who secures soonest")
	return ""


## Passage: Skylift sets a collector down beyond the walls (he is out of the night), and a Windfall of stone crushes one where he stands at a door
## or walks (the line laid along his road, so a step either way still falls on him). The soonest to secure first; one is not taken twice.
static func _board_passage(bc, ctx: Dictionary) -> String:
	var rules: Rules = ctx.rules
	var d := ctx.d as TributeDirector
	var taken: Dictionary = ctx.memo.get("taken", {})
	ctx.memo["taken"] = taken
	var now := _now(ctx)
	var order: Array[AssassinateDirector.Quarry] = []
	for q in _order(d, ctx):
		if now - float(taken.get(q.index, -99.0)) > 4.0:
			order.append(q)
	if bc._slot_ready(rules, ctx.slots, "skylift"):
		for q in order:
			if d.knocking(q) and d.knock_left(q) < SkyliftFx.T_TAKE + 0.2:
				continue
			var did := GOD.lift_out(bc, ctx, q.target, func(from: Vector2) -> Vector2: return _exit_spot(ctx, from))
			if did != "":
				taken[q.index] = now
				return _did(ctx, "skylift %s out of the walls %s" % [q.label, did])
	if bc._slot_ready(rules, ctx.slots, "windfall"):
		var spared := _spared(ctx)
		for q in order:
			if spared.has(q) or (d.knocking(q) and d.knock_left(q) < WindfallFx.T_DROP + 0.2):
				continue
			var p: Person = q.target
			var at := _stand(d, q, WindfallFx.T_DROP)
			var dir := (at - p.ground_pos).normalized()
			if dir == Vector2.ZERO:
				dir = Vector2.RIGHT
			WishPursuit.cast(ctx, rules, "windfall", at, {"dir": dir, "mode": "stone"})
			taken[q.index] = now
			return _did(ctx, "windfall of stone on %s at (%.1f, %.1f)" % [q.label, at.x, at.y])
	return ""


## Bloodless Rebellion with Decree: Leaving Is Prohibited laid over the next door of the collector who comes to it soonest, so that it is sealed as he arrives
## (the house is lost, he walks on): coin is denied with nobody harmed. One door at a time, as the power comes ready.
static func _seal_ahead(bc, ctx: Dictionary) -> String:
	var rules: Rules = ctx.rules
	var d := ctx.d as TributeDirector
	if not bc._slot_ready(rules, ctx.slots, "noleave"):
		return ""
	for q in _order(d, ctx):
		if d.knocking(q) or q.leg >= q.stops.size() or d.house_coin(q.stops[q.leg]) <= 0 or d.door_sealed(q.stop_doors[q.leg]):
			continue
		var eta := d.next_eta(q)
		if eta <= NoLeaveFx.T_SEAL + LIP_LEAD and eta > 0.3:
			WishPursuit.cast(ctx, rules, "noleave", q.stop_doors[q.leg])
			return _did(ctx, "leaving is prohibited over %s's next door as he comes to it: the house is lost" % q.label)
	return ""


## Decree: Leaving Is Prohibited on a collector (a man at a door stands still; a door inside the cell is sealed, so its house is lost) and, once it
## holds him, Breathing Is Prohibited (GOD.amber_breath). The cell is laid when the breath will be ready before the cell lifts.
static func _board_decree(bc, ctx: Dictionary) -> String:
	var rules: Rules = ctx.rules
	var d := ctx.d as TributeDirector
	if _bloodless(ctx):
		return _seal_ahead(bc, ctx)  # a wish: no breath, no death -- the doors are sealed instead
	var follow: String = GOD.amber_breath(bc, ctx)
	if follow != "":
		return _did(ctx, follow)
	if GOD.amber_pending(ctx) or not bc._slot_ready(rules, ctx.slots, "noleave"):
		return ""
	if float(bc._slot_wait(rules, ctx.slots, "breath")) > BOARD_CELL_EARLY:
		return ""
	var spared := _spared(ctx)
	for q in _order(d, ctx):
		var p: Person = q.target
		if spared.has(q) or (d.knocking(q) and d.knock_left(q) < 0.1):
			continue
		var aim: Dictionary = GOD.amber_aim(ctx.crowd, _stand(d, q, NoLeaveFx.T_SEAL), [p])
		var fx := WishPursuit.cast(ctx, rules, "noleave", aim.at) as NoLeaveFx
		if fx != null:
			ctx.memo["amber"] = {"fx": fx, "who": [p]}
			return _did(ctx, "leaving is prohibited round %s (%d others held): the breath follows" % [q.label, int(aim.others)])
	return ""


## Dominion: Mind Whisper in hops toward the way off the map (the walking collector who would secure soonest first), and Discord on a collector at a
## door, so the debtor shuts it.
static func _board_dominion(bc, ctx: Dictionary) -> String:
	var rules: Rules = ctx.rules
	var d := ctx.d as TributeDirector
	var crowd: Crowd = ctx.crowd
	if bc._slot_ready(rules, ctx.slots, "whisper"):
		for q in _order(d, ctx):
			var p: Person = q.target
			if d.knocking(q) or p.inside or p.shaken() or (p.mind == Person.Mind.WHISPERED and p.has_goal()):
				continue
			var way := Walls.way_off(p.ground_pos)
			if way == Vector2.INF:
				continue
			var hop := Vector2.INF
			for step in crowd._grid.path(p.ground_pos, way):
				if step.distance_to(p.ground_pos) <= WHISPER_HOP:
					hop = step
				else:
					break
			if hop == Vector2.INF or hop.distance_to(p.ground_pos) < 1.0:
				continue
			WishPursuit.cast(ctx, rules, "whisper", p.ground_pos, {"target": p, "to": hop})
			return _did(ctx, "whisper %s %.1f toward the way off, to (%.1f, %.1f)" % [q.label, hop.distance_to(p.ground_pos), hop.x, hop.y])
	if bc._slot_ready(rules, ctx.slots, "discord"):
		var kept := _kept_houses(ctx)
		for q in _order(d, ctx):
			if not kept.is_empty() and not kept.has(q.stops[q.leg] if q.leg < q.stops.size() else null):
				continue  # a wish: the confusion is for the kept door alone
			if d.knocking(q) and d.knock_left(q) > 1.0 and d.house_coin(q.stops[q.leg]) > 0:
				WishPursuit.cast(ctx, rules, "discord", q.target.ground_pos)
				return _did(ctx, "discord on %s at his door: the debtor shuts it" % q.label)
	return ""


# --- Ruin ----------------------------------------------------------------------------------------------------------------------

## B's Smite without the Wisp: a bolt aimed where he will be, when nobody would see him fall, as a last chance, or once he has been in the
## street RUIN_PATIENCE seconds; Ember on the counting-house for the last one hiding; a Smite at the door smokes the next one out.
static func act_ruin(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	if ctx.d is TributeDirector:
		return _board_ruin(bc, ctx)
	var rules: Rules = ctx.rules
	var slots: Dictionary = ctx.slots
	var d := ctx.d as AssassinateDirector
	var crowd: Crowd = ctx.crowd
	if d == null:
		return ""
	var smite_ready: bool = bc._slot_ready(rules, slots, "smite")
	var alive := 0
	var hiding := 0
	for q in d.quarries:
		if q.dead or q.state in [AssassinateDirector.State.OUT, AssassinateDirector.State.SAFE] or not MissionDirector._alive(q.target):
			continue
		if q.state != AssassinateDirector.State.WAITING and not ctx.memo.has("out_%d" % q.index):
			ctx.memo["out_%d" % q.index] = rules.time_left  # when he first went out into the street
		alive += 1
		hiding += 1 if q.state == AssassinateDirector.State.HIDING else 0
	# A visit runs out: the bolt cast RUIN_DOOR seconds before he comes out lands at his door as he does, where he cannot have walked from.
	for q in d.quarries:
		if q.state == AssassinateDirector.State.VISITING and q.indoors_left <= RUIN_DOOR and q.indoors_left > 0.0 and smite_ready \
				and MissionDirector._alive(q.target):
			WishPursuit.cast(ctx, rules, "smite", d._door_in(q))
			return _did(ctx, "smite %s at the door as he comes out" % q.label)
	var street := _street(d)
	for q in d.quarries:
		if not street.has(q):
			ctx.memo.erase("street_%d" % q.index)
	for q in street:
		var p: Person = q.target
		# Where he is when the bolt lands: along the road he is on (the danger lands with the bolt, so he has not turned yet).
		var fall: Vector2 = GOD.road_ahead(p, SmiteFx.T_STRIKE)
		var out_for := float(ctx.memo.get("out_%d" % q.index, rules.time_left)) - rules.time_left
		if not ctx.memo.has("street_%d" % q.index):
			ctx.memo["street_%d" % q.index] = _now(ctx)  # when he came out into the street this leg
		var street_for := _now(ctx) - float(ctx.memo["street_%d" % q.index])
		var clean: bool = B._tax_smite_unseen(crowd, p, fall)
		if smite_ready and (clean or B._tax_last_chance(d, crowd, q, alive, out_for) or street_for >= RUIN_PATIENCE):
			WishPursuit.cast(ctx, rules, "smite", fall)
			return _did(ctx, "smite %s%s" % [q.label, "" if clean else ", seen"])
	var house := d.hideout
	if alive == 1 and hiding == 1 and bc._slot_ready(rules, slots, "ember") and smite_ready and is_instance_valid(house) \
			and not house.destroyed and not crowd.fires.is_burning(house):
		WishPursuit.cast(ctx, rules, "ember", house.center())
		return _did(ctx, "ember the counting-house, to bring out the last one hiding")
	var smoke := _smoke_spot(bc, ctx)
	if smoke != Vector2.INF and smite_ready:
		WishPursuit.cast(ctx, rules, "smite", smoke)
		return _did(ctx, "smite the door, smoking out the next collector")
	return ""


# --- Death ---------------------------------------------------------------------------------------------------------------------

## Death Mark on a collector with DEATH_STREET seconds of street left at the pace a marked man walks (DeathMarkFx.SLOW of his own); a man
## already marked is left to his fuse. A Death Mark at the door smokes the next one out. Raise the Dead has no work on this night: each
## collector's round leaves him time for the mark.
static func act_death(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	if ctx.d is TributeDirector:
		return _board_death(bc, ctx)
	var rules: Rules = ctx.rules
	var slots: Dictionary = ctx.slots
	var d := ctx.d as AssassinateDirector
	if d == null:
		return ""
	var mark_ready: bool = bc._slot_ready(rules, slots, "deathmark")
	for q in _street(d):
		var p: Person = q.target
		if p.statuses.has(&"frail"):
			continue  # his fuse is lit
		var road := _road(ctx, q)
		var left := _road_seconds(q, road, p.walk_speed * DeathMarkFx.SLOW)
		if mark_ready and left >= DEATH_STREET:
			WishPursuit.cast(ctx, rules, "deathmark", p.ground_pos)
			return _did(ctx, "death mark %s (%.0f s of street)" % [q.label, left])
	var smoke := _smoke_spot(bc, ctx)
	if smoke != Vector2.INF and mark_ready:
		WishPursuit.cast(ctx, rules, "deathmark", smoke)
		return _did(ctx, "death mark at the door (nobody), smoking out the next collector")
	return ""


# --- Veil ----------------------------------------------------------------------------------------------------------------------

## Blight the Bell Tower first: a cracked bell is never rung, so a seen death rings nothing. Then Silent Doom on a collector in the street
## where nobody would see (A's check), or on any once the bell is cracked; Doom at the door smokes the next one out.
static func act_veil(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	if ctx.d is TributeDirector:
		return _board_veil(bc, ctx)
	var rules: Rules = ctx.rules
	var slots: Dictionary = ctx.slots
	var d := ctx.d as AssassinateDirector
	var crowd: Crowd = ctx.crowd
	if d == null:
		return ""
	var tower: Structure = crowd.bell.tower if crowd.bell != null else null
	var cracked := tower == null or not is_instance_valid(tower) or tower.blighted or tower.destroyed
	if not cracked and bc._slot_ready(rules, slots, "blight") and _now(ctx) >= 10.0:
		WishPursuit.cast(ctx, rules, "blight", tower.center())
		return _did(ctx, "blight the Bell Tower, so a seen death rings nothing")
	var doom_ready: bool = bc._slot_ready(rules, slots, "doom")
	if not doom_ready:
		return ""
	for q in _street(d):
		if cracked or bc._tax_unseen(q.target, crowd):
			WishPursuit.cast(ctx, rules, "doom", q.target.ground_pos)
			return _did(ctx, "doom %s%s" % [q.label, "" if bc._tax_unseen(q.target, crowd) else ", seen"])
	var smoke := _smoke_spot(bc, ctx)
	if smoke != Vector2.INF:
		WishPursuit.cast(ctx, rules, "doom", smoke)
		return _did(ctx, "doom at the door, smoking out the next collector")
	return ""


# --- Passage -------------------------------------------------------------------------------------------------------------------

## Where Skylift sets a collector taken at `from` down: the walkable ground nearest to it that lies LIFT_BEYOND past the wall's margin;
## Vector2.INF when there is none within 30.
static func _exit_spot(ctx: Dictionary, from: Vector2) -> Vector2:
	var grid: WalkGrid = ctx.crowd._grid
	var town := City.current().town().grow(Walls.MARGIN + LIFT_BEYOND)
	var best := Vector2.INF
	var dist := 1.0
	while dist <= 30.0 and best == Vector2.INF:
		for i in 36:
			var g := from + Vector2.from_angle(TAU * float(i) / 36.0) * dist
			if not town.has_point(g) and grid.walkable(g):
				if best == Vector2.INF or g.distance_squared_to(from) < best.distance_squared_to(from):
					best = g
		dist += 1.0
	return best


## Skylift on the first collector in the street, where he will stand when the beam takes (SkyliftFx.T_TAKE on, along his road), set down
## beyond the nearest wall: out of the walls, he is stopped. Between collectors, with nothing cast for SMOKE_AFTER seconds, a Windfall of stone
## by the counting-house's door smokes the next one out.
static func act_passage(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	if ctx.d is TributeDirector:
		return _board_passage(bc, ctx)
	var rules: Rules = ctx.rules
	var slots: Dictionary = ctx.slots
	var d := ctx.d as AssassinateDirector
	if d == null:
		return ""
	var street := _street(d)
	if street.is_empty():
		# The line lies along the way out from the door, not across it.
		var smoke := _smoke_spot(bc, ctx)
		if smoke != Vector2.INF and bc._slot_ready(rules, slots, "windfall"):
			WishPursuit.cast(ctx, rules, "windfall", smoke, {"dir": (smoke - d.hide_door).normalized(), "mode": "stone"})
			return _did(ctx, "windfall by the door, smoking out the next collector")
		return ""
	if not bc._slot_ready(rules, slots, "skylift"):
		return ""
	for q in street:
		var p: Person = q.target
		var from: Vector2 = GOD.road_ahead(p, SkyliftFx.T_TAKE)
		var to := _exit_spot(ctx, from)
		if to != Vector2.INF:
			WishPursuit.cast(ctx, rules, "skylift", from, {"to": to})
			return _did(ctx, "skylift %s out of the walls, from (%.1f, %.1f) to (%.1f, %.1f)" % [q.label, from.x, from.y, to.x, to.y])
	return ""


# --- Decree --------------------------------------------------------------------------------------------------------------------

## The cell and the breath (GOD.cast_amber(), GOD.amber_breath()) on a collector: Leaving Is Prohibited laid over a debtor's door LIP_LEAD seconds
## before he comes out, so he steps out into it, or on a collector in the street where he will stand as it seals (on the spot that holds the
## fewest others with him: GOD.amber_aim()); once it holds him, Breathing Is Prohibited on him. Held, he cannot run from the airless circle,
## and he dies three seconds on with the guards at his side (seen: the bell tolls, the Lantern stirs, nothing is lost). Between collectors,
## with nothing cast for SMOKE_AFTER seconds, the cell laid at the counting-house's door smokes the next one out into it.
static func act_decree(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	if ctx.d is TributeDirector:
		return _board_decree(bc, ctx)
	var d := ctx.d as TaxCollectorDirector
	if d == null:
		return ""
	var follow: String = GOD.amber_breath(bc, ctx)
	if follow != "":
		return _did(ctx, follow)
	if GOD.amber_pending(ctx):
		return ""
	for q in d.quarries:
		if q.dead or not MissionDirector._alive(q.target):
			continue
		var p := q.target as Person
		if q.state == AssassinateDirector.State.VISITING and q.indoors_left <= LIP_LEAD and q.indoors_left > 0.0:
			var door := d._door_in(q)
			if GOD.cast_amber(bc, ctx, door, [p]):
				return _did(ctx, "leaving is prohibited over %s's door as he comes out: the breath follows" % q.label)
	for q in _street(d):
		var p := q.target as Person
		var aim: Dictionary = GOD.amber_aim(ctx.crowd, GOD.road_ahead(p, NoLeaveFx.T_SEAL), [p])
		if GOD.cast_amber(bc, ctx, aim.at, [p]):
			return _did(ctx, "leaving is prohibited round %s in the street (%d others held): the breath follows" % [q.label, int(aim.others)])
	var smoke := _smoke_spot(bc, ctx)
	var next := d._next_waiting()
	if smoke != Vector2.INF and next != null and MissionDirector._alive(next.target) and GOD.cast_amber(bc, ctx, d.hide_door, [next.target]):
		return _did(ctx, "leaving is prohibited at the counting-house's door, smoking %s out into it" % next.label)
	return ""


# --- Dominion ------------------------------------------------------------------------------------------------------------------

## Mind Whisper in hops of WHISPER_HOP toward the way off the map, along the road the grid gives him: the farthest point of it within the hop
## of where he stands. A new hop when he has reached the last (or was not whispered yet), always before the linger runs out, so he is never
## free to be whispered again (Person.SHAKE_OFF) and never turns back. A collector in the open whose whisper is ready is relayed on.
static func act_dominion(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	if ctx.d is TributeDirector:
		return _board_dominion(bc, ctx)
	var rules: Rules = ctx.rules
	var slots: Dictionary = ctx.slots
	var d := ctx.d as AssassinateDirector
	var crowd: Crowd = ctx.crowd
	if d == null or not bc._slot_ready(rules, slots, "whisper"):
		return ""
	for q in _street(d):
		var p: Person = q.target
		if p.shaken() or (p.mind == Person.Mind.WHISPERED and p.has_goal()):
			continue  # on his way to the last hop, or shaking a whisper off
		var way := Walls.way_off(p.ground_pos)
		if way == Vector2.INF:
			continue
		var hop := Vector2.INF
		for step in crowd._grid.path(p.ground_pos, way):
			if step.distance_to(p.ground_pos) <= WHISPER_HOP:
				hop = step
			else:
				break
		if hop == Vector2.INF or hop.distance_to(p.ground_pos) < 1.0:
			continue
		WishPursuit.cast(ctx, rules, "whisper", p.ground_pos, {"target": p, "to": hop})
		return _did(ctx, "whisper %s %.1f toward the way off, to (%.1f, %.1f)" % [q.label, hop.distance_to(p.ground_pos), hop.x, hop.y])
	return ""


## The numbers a report line prints (the same as the route B's, tier1_b.gd), and what was stopped out of the walls.
static func state(bc, ctx: Dictionary) -> String:
	var d := ctx.d as AssassinateDirector
	var more := " out=%d" % d.out_count() if d != null else ""
	return String(B.state_tax(bc, ctx)) + more
