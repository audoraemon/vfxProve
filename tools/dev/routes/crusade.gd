extends RefCounted
## The scripted policies of Halcyon's crusade (Crusade War Task 9, spec 0, 7.2, CW25): `behaviour_check --scenario=crusade --god=<type>:1` plays act_<type>
## through _scripted() every LOOK_FRAMES with the type's two Tier 1 keys. (No class_name: preloaded as CRUSADE_ROUTES by behaviour_check.gd and the tests.)

const GOD := preload("res://tools/dev/routes/god_t1.gd")

const FILLED := ["ruin", "passage", "veil", "decree", "death", "dominion"]

## Where a moving figure will stand: this many seconds along the way it has been walking (see `lead`).
const SMITE_LEAD := 0.4


# --- reads ------------------------------------------------------------------------------------------------------------------

static func ready(bc, ctx: Dictionary, key: String) -> bool:
	return bc._slot_ready(ctx.rules, ctx.slots, key)


static func _alive(p: Variant) -> bool:
	return is_instance_valid(p) and p is Person and (p as Person).is_alive()


static func _cast(ctx: Dictionary, key: String, at: Vector2, extra := {}) -> bool:
	var d: CrusadeDirector = ctx.d
	if d.cast_refusal(key, at) != "":
		return false
	return ctx.rules.cast(int(ctx.slots[key]), at, extra) != null


static func _words(p: Person) -> String:
	return "(%.1f, %.1f)" % [p.ground_pos.x, p.ground_pos.y]


## Where `p` will be `secs` from now at the velocity seen over the last look (kept in ctx.memo; a figure not seen before stands where he is).
static func lead(ctx: Dictionary, p: Person, secs: float) -> Vector2:
	var d: CrusadeDirector = ctx.d
	var seen: Dictionary = ctx.memo.get("seen", {})
	ctx.memo["seen"] = seen
	var id := p.get_instance_id()
	var out := p.ground_pos
	if seen.has(id):
		var before: Array = seen[id]
		var dt := d.elapsed - float(before[1])
		if dt > 0.05:
			var v := (p.ground_pos - (before[0] as Vector2)) / dt
			out = p.ground_pos + v * secs
	return out


## Remembers where every figure in `who` stands now, once a look, so `lead` can read a velocity.
static func note(ctx: Dictionary, who: Array) -> void:
	var d: CrusadeDirector = ctx.d
	var seen: Dictionary = ctx.memo.get("seen", {})
	ctx.memo["seen"] = seen
	var tick: float = ctx.memo.get("tick", -1.0)
	if d.elapsed - tick < 0.5:
		return
	ctx.memo["tick"] = d.elapsed
	for v: Variant in who:
		if _alive(v):
			seen[(v as Person).get_instance_id()] = [(v as Person).ground_pos, d.elapsed]


static func champion(d: CrusadeDirector) -> Person:
	return d.champion if _alive(d.champion) else null


## The living War Priest nearest the Champion, within 6 (his own: the one whose ring would lie over him), else null.
static func champion_priest(d: CrusadeDirector) -> Person:
	var c := champion(d)
	if c == null:
		return null
	var best: Person = null
	var best_d := 6.0
	for v: Variant in d.priests:
		if _alive(v) and (v as Person).ground_pos.distance_to(c.ground_pos) < best_d:
			best_d = (v as Person).ground_pos.distance_to(c.ground_pos)
			best = v
	return best


static func ram_alive(d: CrusadeDirector) -> bool:
	return is_instance_valid(d.ram) and not d.ram.wrecked()


## The ram's place `secs` on along the road it rolls (stopped, held or at the gate: where it stands).
static func ram_ahead(d: CrusadeDirector, secs: float) -> Vector2:
	var r := d.ram
	if r.at_gate():
		return r.ground_pos
	var pts := d.field.road()
	var s := r.road_progress() + secs * r.road_length() / WarRam.ARRIVE_SECONDS
	var acc := 0.0
	for i in range(1, pts.size()):
		var seg := pts[i - 1].distance_to(pts[i])
		if acc + seg >= s:
			return pts[i - 1].lerp(pts[i], (s - acc) / maxf(seg, 0.001))
		acc += seg
	return pts[pts.size() - 1]


## What the ram is doing: rolling (at least two crew beside it), or not.
static func ram_rolls(d: CrusadeDirector) -> bool:
	return ram_alive(d) and d.ram.crew_beside() >= WarRam.CREW_MIN and not d.ram.at_gate()


## The living figures of a list.
static func living(list: Array) -> Array[Person]:
	var out: Array[Person] = []
	for v: Variant in list:
		if _alive(v):
			out.append(v)
	return out


# --- Halcyon's tools: what the policies read and cast at (Crusade War 2 spec 6.5, CW-G1b: every cast is aimed at a live crusader, engine or pot) ---------------------

## A tower is answered once its ETA is under this many seconds (or once docked); the catapult once it stands emplaced (spec 6.5's priority: an unbar running, a tower under 60 s, the
## emplaced catapult, riders tagged; then today's routes).
const TOWER_URGENT := 60.0
## An unlit oil pot is lit when this much stands in it (a footman 1, a War Priest 4, a Standard Bearer 8, an engine 6).
const POT_WANT := 4.0
## The foremost footman is struck once in this many seconds between the marks and the knights (the killing power recharges in 10 s; the other keeps its reserve for the Champion).
const FRONT_EVERY := 10.0
## Passage lifts a mark only when no more than this many of Halcyon's stand within the beam of him.
const LIFT_LONE := 2
## Decree holds the ram's crew from this many seconds in; before it the amber is spent on the host (the ram does not reach the gate before 200 s).
const RAM_HOLD_FROM := 130.0
## Death raises the dead of the field (before its marks on the foot) from this many seconds in, while our spirit is under RAISE_BELOW.
const RAISE_FROM := 6.0
const RAISE_BELOW := 55.0
## Passage stones the Champion before anything else once he has ridden this long (s after wave 3) and still stands.
const CHAMPION_STONE_AFTER := 30.0
const CHAMPION_STONE_ABOVE := 25.0  # and only while Halcyon is still strong: the last of his spirit is the host's to finish, not a stone that may miss
## Death: from LATE_RAISE_FROM s a line under LATE_RAISE_BELOW is raised for before anything else; the ram's crew is marked from RAM_MARK_FROM s once the gate has RAM_MARK_GATE blows left or fewer.
const LATE_RAISE_FROM := 100.0
const LATE_RAISE_BELOW := 60.0
const RAM_MARK_FROM := 170.0
const RAM_MARK_GATE := 8


static func _wv(v: Vector2) -> String:
	return "(%.1f, %.1f)" % [v.x, v.y]


## An engine of Halcyon's (the ram, the tower, the catapult) that stands: not freed, not wrecked.
static func tool_alive(e: Variant) -> bool:
	return is_instance_valid(e) and not e.wrecked()


## The tools that call for an answer now, the most urgent first: a docked tower (its unbar running or to come), a tower whose ETA is under TOWER_URGENT, the emplaced catapult.
static func urgent(d: CrusadeDirector) -> Array:
	var out := []
	if tool_alive(d.tower) and (d.tower.is_docked() or d.tower.eta() < TOWER_URGENT):
		out.append(d.tower)
	if tool_alive(d.catapult) and d.catapult.is_emplaced():
		out.append(d.catapult)
	return out


## The riders that live (none before they ride in).
static func rider_list(d: CrusadeDirector) -> Array[Person]:
	return living(d.riders.members()) if is_instance_valid(d.riders) else living([])


## Cast `key` at the first urgent engine it is not refused at; an engine rolls at a walk, so it is struck where it stands. "" when there is none or the key is not ready.
static func engine_work(bc, ctx: Dictionary, key: String, extra := {}) -> String:
	var d: CrusadeDirector = ctx.d
	if not ready(bc, ctx, key):
		return ""
	for e: Variant in urgent(d):
		var at: Vector2 = e.ground_pos
		if d.cast_refusal(key, at) == "" and _cast(ctx, key, at, extra):
			return "%s the %s at %s" % [key, "tower" if e == d.tower else "catapult", _wv(at)]
	return ""


## Cast `key` at a living crewman of the tower or the catapult (so the engine stands, spec 6.5) that `skip` does not name (already marked, lifted...).
static func crew_work(bc, ctx: Dictionary, key: String, skip := Callable(), extra := {}) -> String:
	var d: CrusadeDirector = ctx.d
	if not ready(bc, ctx, key):
		return ""
	for e: Variant in [d.tower, d.catapult]:
		if not tool_alive(e):
			continue
		for q in living(e.crew):
			if skip.is_valid() and bool(skip.call(q)):
				continue
			if d.cast_refusal(key, q.ground_pos) == "" and _cast(ctx, key, q.ground_pos, extra):
				return "%s a crewman of the %s at %s" % [key, "tower" if e == d.tower else "catapult", _words(q)]
	return ""


## Cast `key` at the riders' captain (the pennant; one whisper turns the riders) while he lives and `skip` does not name him.
static func captain_work(bc, ctx: Dictionary, key: String, lead_secs: float, skip := Callable(), extra := {}) -> String:
	var d: CrusadeDirector = ctx.d
	if not _alive(d.captain) or not ready(bc, ctx, key) or (skip.is_valid() and bool(skip.call(d.captain))):
		return ""
	if d.cast_refusal(key, d.captain.ground_pos) == "" and _cast(ctx, key, lead(ctx, d.captain, lead_secs), extra):
		return "%s the riders' captain at %s" % [key, _words(d.captain)]
	return ""


## Cast `key` at the nearest rider `skip` does not name (one at a time: a mark, a doom).
static func rider_single(bc, ctx: Dictionary, key: String, lead_secs: float, skip := Callable()) -> String:
	var d: CrusadeDirector = ctx.d
	if not ready(bc, ctx, key):
		return ""
	for q in rider_list(d):
		if skip.is_valid() and bool(skip.call(q)):
			continue
		if d.cast_refusal(key, q.ground_pos) == "" and _cast(ctx, key, lead(ctx, q, lead_secs)):
			return "%s a rider at %s" % [key, _words(q)]
	return ""


## The densest knot of riders (`r` wide, at least `want` of them) as {"at", "n", "who"}; "n" 0 for none a cast of `key` is not refused at.
static func rider_knot(d: CrusadeDirector, key: String, r: float) -> Dictionary:
	var rs := rider_list(d)
	var best := {"at": Vector2.INF, "n": 0, "who": []}
	for c in rs:
		if d.cast_refusal(key, c.ground_pos) != "":
			continue
		var who: Array[Person] = []
		for q in rs:
			if q.ground_pos.distance_to(c.ground_pos) <= r:
				who.append(q)
		if who.size() > int(best.n):
			best = {"at": c.ground_pos, "n": who.size(), "who": who}
	return best


## Cast `key` on the densest knot of riders (at least `want`, `r` wide), a little ahead of where they ride.
static func rider_work(bc, ctx: Dictionary, key: String, r: float, want: int, lead_secs: float, extra := {}) -> String:
	var d: CrusadeDirector = ctx.d
	if not ready(bc, ctx, key):
		return ""
	var knot := rider_knot(d, key, r)
	if int(knot.n) >= want and _cast(ctx, key, lead(ctx, (knot.who as Array)[0], lead_secs), extra):
		return "%s a knot of %d riders" % [key, int(knot.n)]
	return ""


## What stands in an oil pot's burning reach (WarWorks.OIL_R): footmen 1, priests 4, bearers 8, an engine 6.
static func pot_weight(d: CrusadeDirector, at: Vector2) -> float:
	var w := 0.0
	for e: Variant in [d.ram, d.tower, d.catapult]:
		if tool_alive(e) and (e.ground_pos as Vector2).distance_to(at) <= WarWorks.OIL_R:
			w += 6.0
	for q in crusaders(d):
		if q.ground_pos.distance_to(at) <= WarWorks.OIL_R:
			w += 8.0 if d.bearers.has(q) else (4.0 if d.priests.has(q) else 1.0)
	return w


## Cast `key` at an unlit oil pot with POT_WANT of Halcyon's standing in its reach (any cast within WarWorks.OIL_LIGHT_R of a pot lights it). "" when none.
static func pot_work(bc, ctx: Dictionary, key: String) -> String:
	var d: CrusadeDirector = ctx.d
	if d.works == null or not ready(bc, ctx, key):
		return ""
	for at: Vector2 in d.works.unlit_spots():
		if pot_weight(d, at) >= POT_WANT and d.cast_refusal(key, at) == "" and _cast(ctx, key, at):
			return "%s the oil pot at %s" % [key, _wv(at)]
	return ""


# --- the report line --------------------------------------------------------------------------------------------------------

## The numbers the report lines print.
static func state(_bc, ctx: Dictionary) -> String:
	var d: CrusadeDirector = ctx.d
	if d == null or d.field == null:
		return "phase=none"
	var ram_words := "ram=%d gate=%d" % [d.ram.blows_left(), d.ram.gate_left()] if is_instance_valid(d.ram) else "ram=gone gate=-"
	return "%s ours=%d theirs=%d figs=%d/%d priests=%d bearers=%d gap=%d champ=%s" % [ram_words, int(d.morale.ours),
		int(d.morale.theirs), d.living(d.ours), d.living(d.halcyon), living(d.priests).size(), living(d.bearers).size(),
		roundi(d.engage_gap()), "up" if champion(d) != null else ("none" if d.champion == null else "dead")]


# --- ruin -------------------------------------------------------------------------------------------------------------------

## Halcyon's single figures that carry morale and can be struck one at a time: the Standard Bearers (12 each), then the War Priests (6 each); the Champion's own
## priest last (his ring is the Champion's only cover).
static func marks(d: CrusadeDirector) -> Array[Person]:
	var out: Array[Person] = living(d.bearers)
	var cp := champion_priest(d)
	for p in living(d.priests):
		if p != cp:
			out.append(p)
	if cp != null:
		out.append(cp)
	return out


## The first of `who` a cast of `key` may be aimed at now (not on Sanctified Ground), or null.
static func open_one(d: CrusadeDirector, key: String, who: Array[Person]) -> Person:
	for p in who:
		if d.cast_refusal(key, p.ground_pos) == "":
			return p
	return null


## Halcyon's living figures of every squad (the ram's crew, guard, priests, bearers and the Champion too).
static func crusaders(d: CrusadeDirector) -> Array[Person]:
	var out: Array[Person] = []
	for sq in d.halcyon:
		out.append_array(sq.members())
	return out


## Where the most crusaders stand within `r` of a figure of theirs, a cast of `key` there not refused: {"at", "n", "who"}; "n" 0 when no aim takes any. A Standard Bearer
## in reach counts 8 and a War Priest 4 (the morale they carry); `skip` names figures that are not wanted (the Champion's guard).
static func densest(d: CrusadeDirector, key: String, r: float, skip := Callable(), friend_clear := 0.0) -> Dictionary:
	var all := crusaders(d)
	var mine: Array[Person] = []
	if friend_clear > 0.0:
		for sq in d.ours:
			mine.append_array(sq.members())
	var best := {"at": Vector2.INF, "n": 0.0, "who": []}
	for c in all:
		if d.cast_refusal(key, c.ground_pos) != "":
			continue
		var friend := false
		for f in mine:  # a stone that lands on our own line kills our own: aim where none of ours stand within `friend_clear`
			if f.ground_pos.distance_to(c.ground_pos) <= friend_clear:
				friend = true
				break
		if friend:
			continue
		var score := 0.0
		var who: Array[Person] = []
		for q in all:
			if q.ground_pos.distance_to(c.ground_pos) <= r and not (skip.is_valid() and bool(skip.call(q))):
				score += 8.0 if d.bearers.has(q) else (4.0 if d.priests.has(q) else 1.0)
				who.append(q)
		if score > float(best.n) + 0.0001:
			best = {"at": c.ground_pos, "n": score, "who": who}
	return best


## Wave 3 has come and the Champion is dead: the killing power is free again for the footmen who are left (the fight is not over till their spirit is empty).
static func champion_down(d: CrusadeDirector) -> bool:
	return d.elapsed >= CrusadeDirector.CHAMPION_AT + 2.0 and champion(d) == null


## The Champion is on the field (he arrives with wave 3, CW-P17): he is a target of the route.
static func champion_rides(d: CrusadeDirector) -> bool:
	return champion(d) != null


## Smite-like cast at the Champion once he rides: his priest first (his ring is his cover), then himself; `key` is the killing power. "" when there is nothing to do.
static func champion_work(bc, ctx: Dictionary, key: String, aim_lead: float) -> String:
	var d: CrusadeDirector = ctx.d
	var c := champion(d)
	if c == null or not champion_rides(d) or not ready(bc, ctx, key):
		return ""
	var cp := champion_priest(d)
	if cp != null and d.cast_refusal(key, c.ground_pos) != "":
		if _cast(ctx, key, lead(ctx, cp, aim_lead)):
			return "%s the champion's priest at %s" % [key, _words(cp)]
		return ""
	if _cast(ctx, key, lead(ctx, c, aim_lead)):
		return "%s the champion at %s" % [key, _words(c)]
	return ""


static func _kind(d: CrusadeDirector, p: Person) -> String:
	return "bearer" if d.bearers.has(p) else "priest"


static func _live_run(ctx: Dictionary) -> CrusadeDirector:
	var d: CrusadeDirector = ctx.d
	if d == null or d.phase != CrusadeDirector.Phase.BATTLE:
		return null
	note(ctx, [d.champion, d.captain] + d.priests + d.bearers + rider_list(d))
	return d


# --- ruin -------------------------------------------------------------------------------------------------------------------

## Break the ram (Ember, Smite, Smite), then Smite the bearers and the priests as they stand alone behind their squads, then the Champion (his priest first).
static func act_ruin(bc, ctx: Dictionary) -> String:
	var d := _live_run(ctx)
	if d == null:
		return ""
	var tw := tools_ruin(bc, ctx)
	if tw != "":
		return tw
	if ram_alive(d):
		if ready(bc, ctx, "ember") and _cast(ctx, "ember", ram_ahead(d, 1.0)):
			return "ember the ram"
		if ready(bc, ctx, "smite") and _cast(ctx, "smite", ram_ahead(d, SMITE_LEAD)):
			return "smite the ram"
		return ""
	if ready(bc, ctx, "smite"):
		var p := open_one(d, "smite", marks(d))
		if p != null and _cast(ctx, "smite", lead(ctx, p, SMITE_LEAD)):
			return "smite the %s at %s" % [_kind(d, p), _words(p)]
	var w := champion_work(bc, ctx, "smite", SMITE_LEAD)
	if w != "":
		return w
	var knot := squad_work(bc, ctx, "ember", 2.5, 3.0) if ready(bc, ctx, "ember") else ""
	if knot != "":
		return knot
	return front_work(bc, ctx, "smite", SMITE_LEAD)


## Ruin's answers (spec 6.5): Ember then Smite the tower (fire counts two) or the catapult once they call for it, light the oil pots under a crowd, Ember the riders' knot, Smite it once bunched.
static func tools_ruin(bc, ctx: Dictionary) -> String:
	var w := engine_work(bc, ctx, "ember")
	if w == "":
		w = engine_work(bc, ctx, "smite")
	if w == "":
		w = pot_work(bc, ctx, "ember")
	if w == "":
		w = pot_work(bc, ctx, "smite")
	if w == "":
		w = rider_work(bc, ctx, "ember", 2.5, 3, 1.0)
	if w == "":
		w = rider_work(bc, ctx, "smite", 2.0, 2, SMITE_LEAD)
	return w


## Cast `key` on the foremost footman of Halcyon's (not a mark, not the Champion) every 20 s before wave 3: the route keeps working between the marks and the knights.
static func front_work(bc, ctx: Dictionary, key: String, lead_secs: float) -> String:
	var d: CrusadeDirector = ctx.d
	var memo_key := "front_" + key
	if (d.elapsed >= CrusadeDirector.KNIGHTS_AT - 14.0 and not champion_down(d)) or d.elapsed - float(ctx.memo.get(memo_key, -99.0)) < FRONT_EVERY or not ready(bc, ctx, key):
		return ""
	var front: Person = null
	var mk := marks(d)
	for q in crusaders(d):
		if not mk.has(q) and q != champion(d) and d.cast_refusal(key, q.ground_pos) == "" and (front == null or q.ground_pos.x > front.ground_pos.x):
			front = q
	if front != null and _cast(ctx, key, lead(ctx, front, lead_secs)):
		ctx.memo[memo_key] = d.elapsed
		return "%s the foremost footman at %s" % [key, _words(front)]
	return ""


## Cast `key` on the densest knot of crusaders (at least `want` by weight, `r` wide) that stands near our line (a wave that has come to blows).
static func squad_work(bc, ctx: Dictionary, key: String, r: float, want: float) -> String:
	var d: CrusadeDirector = ctx.d
	if not ready(bc, ctx, key):
		return ""
	var best := densest(d, key, r)
	if float(best.n) >= want and (best.at as Vector2).x > CrusadeDirector.LINE_X - 16.0:
		if _cast(ctx, key, best.at):
			return "%s a knot of %d" % [key, int(best.n)]
	return ""


# --- death ------------------------------------------------------------------------------------------------------------------

## Death's answers (spec 6.5): Mark the tower's and the catapult's crew until the engine stands, Mark the riders' captain and then the riders, light the oil pot under a crowd with a mark.
static func tools_death(bc, ctx: Dictionary) -> String:
	var unmarked := func(q: Person) -> bool: return DeathMarkFx.is_marked(q)
	var w := crew_work(bc, ctx, "deathmark", unmarked)
	if w == "":
		w = captain_work(bc, ctx, "deathmark", 0.0, unmarked)
	if w == "":
		w = rider_single(bc, ctx, "deathmark", 0.0, unmarked)
	if w == "":
		w = pot_work(bc, ctx, "deathmark")
	return w


## Death Mark the bearers and priests (a mark kills where it stands), the Champion when he rides (one blow kills him), Raise the fallen where Halcyon stands.
static func act_death(bc, ctx: Dictionary) -> String:
	var d := _live_run(ctx)
	if d == null:
		return ""
	if ready(bc, ctx, "deathmark"):  # the Champion first (one mark fells him: 40 of Halcyon's spirit), before the tools' crews
		var c := champion(d)
		if c != null and champion_rides(d) and d.cast_refusal("deathmark", c.ground_pos) == "" and not DeathMarkFx.is_marked(c):
			if _cast(ctx, "deathmark", c.ground_pos):
				return "death mark the champion at %s" % _words(c)
	if d.elapsed >= LATE_RAISE_FROM and d.morale.ours < LATE_RAISE_BELOW and ready(bc, ctx, "raise"):  # the line is giving way: the risen fight on our side before the engines' crews are marked
		for q in crusaders(d):
			var body_late: Vector2 = GOD.body_near(ctx.crowd, q.ground_pos, 3.0)
			if body_late != Vector2.INF and _cast(ctx, "raise", body_late):
				return "raise the fallen among Halcyon's host at (%.1f, %.1f)" % [body_late.x, body_late.y]
	if d.elapsed >= RAM_MARK_FROM and ready(bc, ctx, "deathmark") and ram_alive(d) and d.ram.gate_left() <= RAM_MARK_GATE and d.ram.crew_beside() >= WarRam.CREW_MIN:  # the ram's crew: a ram with fewer than two crew does not roll
		for q in living(d.ram.crew):
			if not DeathMarkFx.is_marked(q) and d.cast_refusal("deathmark", q.ground_pos) == "" and _cast(ctx, "deathmark", q.ground_pos):
				return "death mark a crewman of the ram at %s" % _words(q)
	var tw := tools_death(bc, ctx)
	if tw != "":
		return tw
	if ready(bc, ctx, "deathmark"):
		var fresh: Array[Person] = []
		for p in marks(d):
			if not DeathMarkFx.is_marked(p):
				fresh.append(p)
		var p := open_one(d, "deathmark", fresh)
		if p != null and _cast(ctx, "deathmark", p.ground_pos):
			return "death mark the %s at %s" % [_kind(d, p), _words(p)]
		var cp := champion_priest(d)
		if cp != null and not DeathMarkFx.is_marked(cp) and _cast(ctx, "deathmark", cp.ground_pos):
			return "death mark the champion's priest at %s" % _words(cp)
	if d.morale.ours < RAISE_BELOW and d.elapsed >= RAISE_FROM and ready(bc, ctx, "raise"):  # while our line is giving way a risen footman fights on our side, and his kills are the line's (a mark's are worth half)
		for q in crusaders(d):
			var body0: Vector2 = GOD.body_near(ctx.crowd, q.ground_pos, 3.0)
			if body0 != Vector2.INF and _cast(ctx, "raise", body0):
				return "raise the fallen among Halcyon's host at (%.1f, %.1f)" % [body0.x, body0.y]
	if ready(bc, ctx, "deathmark") and d.elapsed - float(ctx.memo.get("foot_mark", -99.0)) >= 8.0 and d.elapsed < CrusadeDirector.CHAMPION_AT - 10.0:
		var front: Person = null  # the foremost footman: a mark that kills where he stands keeps the fighting going between the waves
		for q in crusaders(d):
			if not marks(d).has(q) and q != champion(d) and not DeathMarkFx.is_marked(q) and d.cast_refusal("deathmark", q.ground_pos) == "":
				if front == null or q.ground_pos.x > front.ground_pos.x:
					front = q
		if front != null and _cast(ctx, "deathmark", front.ground_pos):
			ctx.memo["foot_mark"] = d.elapsed
			return "death mark a footman at %s" % _words(front)
	if ready(bc, ctx, "raise"):
		for q in crusaders(d):
			var body: Vector2 = GOD.body_near(ctx.crowd, q.ground_pos, 3.0)
			if body != Vector2.INF and _cast(ctx, "raise", body):
				return "raise the fallen among Halcyon's host at (%.1f, %.1f)" % [body.x, body.y]
	if champion_down(d) and ready(bc, ctx, "deathmark"):  # nothing else to do: the gauge is not kept for later, a footman falls where he stands
		var any: Person = null
		for q in crusaders(d):
			if not DeathMarkFx.is_marked(q) and d.cast_refusal("deathmark", q.ground_pos) == "":
				if any == null or q.ground_pos.x > any.ground_pos.x:
					any = q
		if any != null and _cast(ctx, "deathmark", any.ground_pos):
			return "death mark a footman at %s" % _words(any)
	return ""


# --- veil -------------------------------------------------------------------------------------------------------------------

## Veil's answers (spec 6.5): Blight then Silent Doom the tower or the catapult (a blow each), Silent Doom the riders' captain and the riders, the oil pot under a crowd.
static func tools_veil(bc, ctx: Dictionary) -> String:
	var w := engine_work(bc, ctx, "blight")
	if w == "":
		w = engine_work(bc, ctx, "doom")
	if w == "":
		w = captain_work(bc, ctx, "doom", SilentDoom.T_STRIKE)
	if w == "":
		w = rider_single(bc, ctx, "doom", SilentDoom.T_STRIKE)
	if w == "":
		w = pot_work(bc, ctx, "doom")
	return w


## Silent Doom each Standard Bearer and War Priest in turn, Blight the ram between, then the Champion when he rides.
static func act_veil(bc, ctx: Dictionary) -> String:
	var d := _live_run(ctx)
	if d == null:
		return ""
	var tw := tools_veil(bc, ctx)
	if tw != "":
		return tw
	if ready(bc, ctx, "doom"):
		var c := champion(d)
		var did := champion_work(bc, ctx, "doom", SilentDoom.T_STRIKE) if c != null and marks(d).size() <= 1 else ""
		if did != "":
			return did
		var p := open_one(d, "doom", marks(d))
		if p != null and _cast(ctx, "doom", lead(ctx, p, SilentDoom.T_STRIKE)):
			return "doom the %s at %s" % [_kind(d, p), _words(p)]
	if ram_alive(d) and ready(bc, ctx, "blight") and _cast(ctx, "blight", ram_ahead(d, 0.3)):
		return "blight the ram"
	return front_work(bc, ctx, "doom", SilentDoom.T_STRIKE)


# --- passage ----------------------------------------------------------------------------------------------------------------

## Our spear line's front: where a lifted squad is set down among our blades.
static func line_drop(d: CrusadeDirector) -> Vector2:
	var front := Vector2.INF
	var n := 0
	var sum := 0.0
	for sq in d.ours:
		for p in sq.members():
			if p == d.prophet:
				continue
			if front == Vector2.INF or p.ground_pos.x < front.x:
				front = p.ground_pos
	for sq in d.ours:
		for p in sq.members():
			if p != d.prophet and absf(p.ground_pos.x - front.x) < 3.0:
				sum += p.ground_pos.y
				n += 1
	return Vector2(front.x - 0.5, sum / float(maxi(n, 1))) if front != Vector2.INF else Vector2.INF


## Passage's answers (spec 6.5): Windfall oil on the tower or the catapult (a burning line: fire counts two on the tower), Skylift a catapult's or a tower's crew back to their camp (the
## engine stands till they walk back), Skylift the riders' knot back to their edge, the oil pot under a crowd. (Skylift is refused on the tower and the load beside it: "too heavy".)
static func tools_passage(bc, ctx: Dictionary) -> String:
	var d: CrusadeDirector = ctx.d
	var w := engine_work(bc, ctx, "windfall", {"dir": Vector2(0, 1), "mode": "oil"})
	if w == "":
		var lifted := func(q: Person) -> bool: return q.ground_pos.x < -30.0
		w = crew_work(bc, ctx, "skylift", lifted, {"to": Vector2(-34.0, 0.0)})
	if w == "":
		w = rider_work(bc, ctx, "skylift", SkyliftFx.RADIUS - 0.4, 3, SkyliftFx.T_TAKE, {"to": WarRiders.entry(d.field).from})
	if w == "":
		w = pot_work(bc, ctx, "windfall")
	return w


## The figures of Halcyon's (not the mark himself) within a beam of `q`.
static func neighbours(d: CrusadeDirector, q: Person) -> int:
	var n := 0
	for o in crusaders(d):
		if o != q and o.ground_pos.distance_to(q.ground_pos) <= SkyliftFx.RADIUS:
			n += 1
	return n


## Windfall stone on the ram (a blow a cast), then on the densest crusaders; Skylift the Standard Bearers and War Priests who stand nearly alone (LIFT_LONE), down among
## our spears.
static func act_passage(bc, ctx: Dictionary) -> String:
	var d := _live_run(ctx)
	if d == null:
		return ""
	if d.elapsed >= CrusadeDirector.CHAMPION_AT + CHAMPION_STONE_AFTER and ready(bc, ctx, "windfall"):  # the Champion first: one stone is 40 of Halcyon's spirit, his priest or not (seed 3 hill vs the Siege-master lost at dawn with him alive)
		var cp0 := champion(d)
		if cp0 != null and champion_rides(d) and d.morale.theirs > CHAMPION_STONE_ABOVE and d.cast_refusal("windfall", cp0.ground_pos) == "" \
				and _cast(ctx, "windfall", lead(ctx, cp0, WindfallFx.T_DROP), {"dir": Vector2(0, 1), "mode": "stone"}):
			return "windfall on the champion"
	var tw := tools_passage(bc, ctx)
	if tw != "":
		return tw
	if ready(bc, ctx, "windfall"):
		if ram_alive(d):
			var at := ram_ahead(d, WindfallFx.T_DROP)
			if _cast(ctx, "windfall", at, {"dir": Vector2(0, 1), "mode": "stone"}):
				return "windfall across the ram's road"
		var c := champion(d)
		if c != null and champion_rides(d) and champion_priest(d) == null and d.cast_refusal("windfall", c.ground_pos) == "" \
				and _cast(ctx, "windfall", lead(ctx, c, WindfallFx.T_DROP), {"dir": Vector2(0, 1), "mode": "stone"}):
			return "windfall on the champion"
		var best := densest(d, "windfall", 2.4, Callable(), 2.2)
		if d.elapsed >= CrusadeDirector.KNIGHTS_AT - 20.0 and d.elapsed < CrusadeDirector.KNIGHTS_AT + 12.0:
			best = {"n": 0.0, "at": Vector2.INF}  # the stone waits for wave 3: it is ready as the knights ride in
		if float(best.n) >= 2.0 and _cast(ctx, "windfall", best.at, {"dir": Vector2(0, 1), "mode": "oil"}):
			return "windfall on %d of Halcyon's host" % int(best.n)
	if ready(bc, ctx, "skylift"):
		var drop := line_drop(d)
		var p: Person = null
		for q in marks(d):  # a mark with a crowd about him is not lifted: the beam takes them all and sets the crowd down in our spears (CW3 trace: ford seed 3, hill seeds 2-3)
			if d.cast_refusal("skylift", q.ground_pos) == "" and neighbours(d, q) <= LIFT_LONE:
				p = q
				break
		if p != null and drop != Vector2.INF and _cast(ctx, "skylift", lead(ctx, p, SkyliftFx.T_TAKE), {"to": drop}):
			return "skylift the %s at %s into our spears" % [_kind(d, p), _words(p)]
		if p == null and drop != Vector2.INF and d.elapsed >= 100.0:  # no mark left to lift: the densest knot of them, all within the beam set down in our spears
			var knot := densest(d, "skylift", SkyliftFx.RADIUS - 0.4)
			if float(knot.n) >= 4.0 and not (knot.who as Array).has(champion(d)) and _cast(ctx, "skylift", lead(ctx, (knot.who as Array)[0], SkyliftFx.T_TAKE), {"to": Vector2(-34.0, knot.at.y)}):
				return "skylift %d of Halcyon's host back to their camp" % int(knot.n)
	return ""


# --- decree -----------------------------------------------------------------------------------------------------------------

## Leaving Is Prohibited and then Breathing Is Prohibited in its amber: the ram's crew first (a ram without crew cannot roll), then the squad with a bearer or a priest in it.
static func act_decree(bc, ctx: Dictionary) -> String:
	var d := _live_run(ctx)
	if d == null:
		return ""
	var breath := String(GOD.amber_breath(bc, ctx))
	if breath != "":
		return breath
	if GOD.amber_pending(ctx):
		return ""
	if not ready(bc, ctx, "noleave"):
		return ""
	for e: Variant in [d.tower, d.catapult, d.ram]:  # a held crew cannot roll or load (the tower first once it calls for an answer, then the catapult, the ram)
		if not tool_alive(e) or e.crew_beside() < 1 or (e == d.ram and d.elapsed < RAM_HOLD_FROM):
			continue
		var near: Array[Person] = []
		for p in crusaders(d):
			if p.ground_pos.distance_to(e.ground_pos) <= NoLeaveFx.RADIUS - 0.5:
				near.append(p)
		if not near.is_empty() and GOD.cast_amber(bc, ctx, e.ground_pos, near):
			return "leaving is prohibited round %s's crew" % ("the ram" if e == d.ram else ("the tower" if e == d.tower else "the catapult"))
	var knot := rider_knot(d, "noleave", NoLeaveFx.RADIUS - 0.6)
	if int(knot.n) >= 3 and GOD.cast_amber(bc, ctx, knot.at, knot.who):
		return "leaving is prohibited on a knot of %d riders" % int(knot.n)
	var pot := pot_work(bc, ctx, "noleave")
	if pot != "":
		return pot
	var best := densest(d, "noleave", NoLeaveFx.RADIUS - 0.6)
	if float(best.n) >= 3.0 and GOD.cast_amber(bc, ctx, best.at, best.who):
		return "leaving is prohibited on %d of Halcyon's host" % int(best.n)
	return ""


# --- dominion ---------------------------------------------------------------------------------------------------------------

## CW-W9: Mind Whisper each Standard Bearer in turn (he and the squad he leads come over to our side), the wave-1 bearer first and the wave-2 bearer when his squad
## is on the field; then a footman at a War Priest; Discord the densest knot, wave 3 as it arrives.
static func act_dominion(bc, ctx: Dictionary) -> String:
	var d := _live_run(ctx)
	if d == null:
		return ""
	if ready(bc, ctx, "whisper"):
		for b in living(d.bearers):  # a bearer turns when his squad is on the field (wave 1 at 0:00, wave 2 as it leaves camp)
			if not d.bearer_marching(b):
				continue
			if d.cast_refusal("whisper", b.ground_pos) == "" and not b.shaken() and _cast(ctx, "whisper", b.ground_pos, {"target": b, "to": b.ground_pos}):
				return "whisper the bearer at %s: his squad turns" % _words(b)
		var cap := d.captain
		if _alive(cap) and d.cast_refusal("whisper", cap.ground_pos) == "" and not cap.shaken() and _cast(ctx, "whisper", lead(ctx, cap, 0.2), {"target": cap, "to": cap.ground_pos}):
			return "whisper the riders' captain at %s: the riders turn" % _words(cap)
		for e: Variant in [d.tower, d.catapult, d.ram]:  # CW-W9b: one crewman turns the whole crew; the engine stands until a fresh crew walks up (the catapult then throws at Halcyon)
			if not tool_alive(e):
				continue
			for q in living(e.crew):
				if d.cast_refusal("whisper", q.ground_pos) == "" and not q.shaken() and _cast(ctx, "whisper", q.ground_pos, {"target": q, "to": q.ground_pos}):
					return "whisper a crewman at %s: the crew lays down the engine" % _words(q)
		for m in living(d.priests):
			var hand := _whisper_hand(d, m)
			if hand != null and d.cast_refusal("whisper", hand.ground_pos) == "" and _cast(ctx, "whisper", hand.ground_pos, {"target": hand, "order": "attack", "foe": m}):
				return "whisper a footman onto the priest at %s" % _words(m)
	if ready(bc, ctx, "discord"):
		var best := densest(d, "discord", DiscordFx.DISCORD_R)
		if float(best.n) >= 3.0 and ((best.at as Vector2).x > -8.0 or d.elapsed >= 60.0) and _cast(ctx, "discord", best.at):  # a wave as it arrives, not in its camp
			return "discord %d of Halcyon's host" % int(best.n)
	return ""


## A crusader footman who can hear a whisper, within the whisper's reach of `m` and no figure with a role: the nearest to him.
static func _whisper_hand(d: CrusadeDirector, m: Person) -> Person:
	var best: Person = null
	var best_d := MindWhisperFx.ATTACK_R - 0.3
	for sq in d.halcyon:
		for q in sq.members():
			if q == m or not sq.role_of(q) == "" or q.shaken() or q.mind == Person.Mind.WHISPERED or q.held_by_god():
				continue
			var dist := q.ground_pos.distance_to(m.ground_pos)
			if dist < best_d and d.cast_refusal("whisper", q.ground_pos) == "":
				best_d = dist
				best = q
	return best


## One look of the policy of `type`: what it did, or "".
static func act(type: String, bc, ctx: Dictionary) -> String:
	match type:
		"ruin":
			return act_ruin(bc, ctx)
		"death":
			return act_death(bc, ctx)
		"veil":
			return act_veil(bc, ctx)
		"passage":
			return act_passage(bc, ctx)
		"decree":
			return act_decree(bc, ctx)
		"dominion":
			return act_dominion(bc, ctx)
	return ""


## The no-op player: casts nothing.
static func act_none(_bc, _ctx: Dictionary) -> String:
	return ""

# --- the scripted deploys (Crusade War 2 spec 7.1, CW2-22) ------------------------------------------------------------------

## The table (tune per gate): each god's level-1 deploy (a position and its works), and what each tool in the level adds (works only; a cell left empty adds nothing).
const DEPLOYS := {
	"ruin": {"at": "ford", "works": {"oil": 2}, "tower": {}, "catapult": {}, "riders": {"stakes": 1}},
	"death": {"at": "hill", "works": {"stakes": 1, "barricade": 1}, "tower": {"oil": 1}, "catapult": {}, "riders": {}},
	"veil": {"at": "hill", "works": {"barricade": 1}, "tower": {"oil": 2}, "catapult": {}, "riders": {}},
	"passage": {"at": "ford", "works": {"barricade": 1}, "tower": {}, "catapult": {}, "riders": {"stakes": 1}},
	"decree": {"at": "gate", "works": {"barricade": 1}, "tower": {}, "catapult": {}, "riders": {"stakes": 1}},
	"dominion": {"at": "gate", "works": {"stakes": 1}, "tower": {"oil": 1}, "catapult": {}, "riders": {}},
}


## The deploy of `type` at Halcyon's `level`: {"at", "works"}, always `WarDeploy.valid`; an unknown type stands at the default (no luck: a fixed table).
static func deploy_for(type: String, level: int) -> Dictionary:
	if not DEPLOYS.has(type):
		return WarDeploy.valid(WarDeploy.DEFAULT)
	var row: Dictionary = DEPLOYS[type]
	var works: Dictionary = (row.works as Dictionary).duplicate()
	for tool in CrusadeBook.tools_for(level):
		for k: String in (row[tool] as Dictionary):
			works[k] = int(works.get(k, 0)) + int((row[tool] as Dictionary)[k])
	return WarDeploy.valid({"at": row.at, "works": works})

