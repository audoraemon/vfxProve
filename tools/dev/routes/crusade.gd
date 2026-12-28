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
	var did: bool = ctx.rules.cast(int(ctx.slots[key]), at, extra) != null
	if did and ctx.has("memo"):
		ctx.memo["cast_at"] = d.elapsed
	return did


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
## A Raise goes where the most of Halcyon's stand within this of the bodies.
const GRAVE_CROWD := 6.0
## With the Champion down and Halcyon's spirit at or under this, Death raises before anything else: the men who flee from the risen are what empties it (a fleeing man counts half a death while he runs).
const FINISH_BELOW := 25.0
const RAISE_BELOW := 55.0
## Passage stones the Champion before anything else once he has ridden this long (s after wave 3) and still stands.
const CHAMPION_STONE_AFTER := 30.0
const CHAMPION_STONE_ABOVE := 25.0  # and only while Halcyon is still strong: the last of his spirit is the host's to finish, not a stone that may miss
## Death: from LATE_RAISE_FROM s a line under LATE_RAISE_BELOW is raised for before anything else; the ram's crew is marked from RAM_MARK_FROM s once the gate has RAM_MARK_GATE blows left or fewer.
const LATE_RAISE_FROM := 100.0
const LATE_RAISE_BELOW := 75.0
const RAM_MARK_FROM := 170.0
const RAM_MARK_GATE := 8
## Passage: with this much of Halcyon's spirit left or less one windfall more ends him (one takes some 15): it is kept for wave 3, before which his spirit cannot break (his bar shows the lock).
const LAST_FALL := 10.0
## Death saves its Might while our line stands, but casts nothing for no longer than this (s; the gate allows 45): then it marks the foremost footman from what it has.
const DEATH_QUIET := 30.0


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


# --- the last wave (the climax, 2026-12-28) ------------------------------------------------------------------------------------

## A cast on the knights wants this many of them (figures and ranks) in its reach.
const KNIGHTS_WANT := 5


## The knights who live and have set out: figures only (none before the horn).
static func knight_list(d: CrusadeDirector) -> Array[Person]:
	var out: Array[Person] = []
	if not d.third_wave_out():
		return out
	for sq in d.knight_squads():
		for q in sq.members():
			if q.is_alive() and not q.parked and not q.inside:
				out.append(q)
	return out


## Whether `p` goes at a horse's pace: a stone that takes most of a second to fall misses him.
static func gallops(ctx: Dictionary, p: Person) -> bool:
	return p != null and lead(ctx, p, 1.0).distance_to(p.ground_pos) > 1.5


## Whether `key` waits for the knights: they ride, and a cast now would not be back when they strike.
static func waits_for_knights(ctx: Dictionary, key: String) -> bool:
	var d: CrusadeDirector = ctx.d
	var left := d.strike_in() if d.third_wave_out() else -1.0
	return left > 0.0 and ctx.slots.has(key) and left < (ctx.rules as Rules).cooldown_of(int(ctx.slots[key])) and knight_list(d).size() >= 3


## Cast `key` where the most knights stand within `r`, from `from` seconds before they strike on: `clear` as in press_spot, `lead_secs` ahead of where they ride. "" when fewer than KNIGHTS_WANT.
static func knight_work(bc, ctx: Dictionary, key: String, r: float, clear: float, from: float, lead_secs: float, extra := {}) -> String:
	var d: CrusadeDirector = ctx.d
	if not ready(bc, ctx, key) or (d.last_charge.state == WarLastCharge.State.RIDING and d.strike_in() > from):
		return ""
	var best := knight_spot(ctx, key, r, clear, lead_secs)
	if int(best.n) < KNIGHTS_WANT or not _cast(ctx, key, best.at, extra):
		return ""
	return "%s %d of the knights" % [key, int(best.n)]


static func knight_spot(ctx: Dictionary, key: String, r: float, clear: float, lead_secs: float) -> Dictionary:
	var d: CrusadeDirector = ctx.d
	var out: Vector2 = d.line_facing()
	var best := {"at": Vector2.INF, "n": 0, "who": []}
	var ks := knight_list(d)
	for c in ks:
		for back: float in [0.0, 1.0, 2.0]:
			var here := c.ground_pos + out * back
			var at := here + (lead(ctx, c, lead_secs) - c.ground_pos if lead_secs > 0.0 else Vector2.ZERO)
			var n := d.halcyon_near(here, r)
			if n > int(best.n) and not (clear > 0.0 and d.ours_near(at, clear)) and d.cast_refusal(key, at) == "":
				var who: Array[Person] = []
				for q in ks:
					if q.ground_pos.distance_to(here) <= r:
						who.append(q)
				best = {"at": at, "n": n, "who": who}
	return best


# --- the report line --------------------------------------------------------------------------------------------------------

## The numbers the report lines print.
static func state(_bc, ctx: Dictionary) -> String:
	var d: CrusadeDirector = ctx.d
	if d == null or d.field == null:
		return "phase=none"
	var ram_words := "ram=%d gate=%d" % [d.ram.blows_left(), d.ram.gate_left()] if is_instance_valid(d.ram) else "ram=gone gate=-"
	var lc := d.last_charge
	var climax := " call=%.1f out=%.1f open=%.1f how=%s wait=%.1f fell=%.1f" % [lc.called_at, lc.out_at, lc.open_at, lc.how if lc.how != "" else "-", d.morale.held, d.champion_fell_at] if lc != null else ""
	return "%s ours=%d theirs=%d figs=%d/%d priests=%d bearers=%d gap=%d champ=%s%s" % [ram_words, int(d.morale.ours),
		int(d.morale.theirs), d.living(d.ours), d.living(d.halcyon), living(d.priests).size(), living(d.bearers).size(),
		roundi(d.engage_gap()), "up" if champion(d) != null else ("none" if d.champion == null else "dead"), climax]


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
	return d.elapsed >= wave3_at(d) + 2.0 and champion(d) == null


## When wave 3 set out, or will at the latest (Halcyon's spirit can call it sooner: WarLastCharge).
static func wave3_at(d: CrusadeDirector) -> float:
	return d.last_charge.out_at if d.third_wave_out() else CrusadeDirector.KNIGHTS_AT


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


## champion_work before anything else once his fall alone breaks Halcyon: an engine answered then only gives our line longer to fall.
static func finish_work(bc, ctx: Dictionary, key: String, aim_lead: float) -> String:
	var d: CrusadeDirector = ctx.d
	return champion_work(bc, ctx, key, aim_lead) if d.morale.theirs <= WarMorale.CHAMPION_FELLED else ""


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
	var last := finish_work(bc, ctx, "smite", SMITE_LEAD)
	if last != "":
		return last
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
	var blades := melee_work(bc, ctx, "smite", MELEE_R, MELEE_KEEP)
	if blades != "":
		return blades
	return front_work(bc, ctx, "smite", SMITE_LEAD, true)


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


## Cast `key` on the foremost footman of Halcyon's (not a mark, not the Champion) every FRONT_EVERY seconds before wave 3: the route keeps working between the marks and the knights.
## `bank`: only from a full Might gauge. One footman is the poorest thing Might buys, and Ruin came to the Champion's hour with an empty gauge: no Ember was left when our line wavered.
static func front_work(bc, ctx: Dictionary, key: String, lead_secs: float, bank := false) -> String:
	var d: CrusadeDirector = ctx.d
	var gauge: MightPool = ctx.rules.might
	if bank and gauge != null and gauge.value < gauge.capacity - MightPool.EPSILON:
		return ""
	var memo_key := "front_" + key
	if (d.elapsed >= wave3_at(d) - 14.0 and not champion_down(d)) or d.elapsed - float(ctx.memo.get(memo_key, -99.0)) < FRONT_EVERY or not ready(bc, ctx, key):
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


## A bolt among the men at blows with our line strikes this wide, and leaves this much Might in the gauge (an Ember, and the first bolt at the Champion or his priest).
const MELEE_R := 0.6
const MELEE_KEEP := 2.0
## A crusader who fights within this of one of our men is at blows with our line (a crossbow shoots from farther off).
const MELEE_NEAR := 1.6


## Cast `key` where the most crusaders stand within `r` of a man who fights at our line or of a spot behind him (his body's rows stand closer than its front), while the gauge keeps `keep` after it: each who
## falls there is a blade the less at our men. "" with nobody at blows.
static func melee_work(bc, ctx: Dictionary, key: String, r: float, keep: float) -> String:
	var d: CrusadeDirector = ctx.d
	var gauge: MightPool = ctx.rules.might
	if not ready(bc, ctx, key) or (gauge != null and gauge.value < keep + 1.0 - MightPool.EPSILON):
		return ""
	var best: Person = null
	var aim := Vector2.INF
	var most := 0
	var out: Vector2 = d.line_facing()
	for c in crusaders(d):
		if c.mind != Person.Mind.FIGHT or not d.ours_near(c.ground_pos, MELEE_NEAR):
			continue
		for back: float in [0.0, 0.6, 1.2]:
			var at := c.ground_pos + out * back
			var n := d.halcyon_near(at, r)
			if n > most and d.cast_refusal(key, at) == "":
				most = n
				aim = at
				best = c
	if best != null and _cast(ctx, key, aim):
		return "%s %d at blows with our line at %s" % [key, most, _words(best)]
	return ""


## A cast on the bodies that press our line wants this many of them, and they stand this near to its middle.
const PRESS_WANT := 8
const PRESS_NEAR := 9.0


## Where the most of Halcyon's men, figures and ranks, stand within `r` before our line, none of ours within `clear` (0: ours do not matter) and a cast of `key` not refused: {"at", "n"}. `blows`: only
## at, or just behind, a man who fights.
static func press_spot(d: CrusadeDirector, key: String, r: float, clear: float, blows := false) -> Dictionary:
	var line := d.line_at()
	var out: Vector2 = d.line_facing()
	var best := {"at": Vector2.INF, "n": 0}
	for c in crusaders(d):
		if c.ground_pos.distance_to(line) > PRESS_NEAR or (blows and c.mind != Person.Mind.FIGHT):
			continue
		for back: float in ([0.0, 0.6, 1.2] if blows else [0.0, 1.5, 3.0]):  # (the men behind the front rows stand as ranks, not figures: look behind each figure too)
			var at := c.ground_pos + out * back
			var n := d.halcyon_near(at, r)
			if n > int(best.n) and not (clear > 0.0 and d.ours_near(at, clear)) and d.cast_refusal(key, at) == "":
				best = {"at": at, "n": n}
	return best


## Cast `key` on the densest knot of crusaders (at least `want` by weight, `r` wide) that stands near our line (a wave that has come to blows).
static func squad_work(bc, ctx: Dictionary, key: String, r: float, want: float) -> String:
	var d: CrusadeDirector = ctx.d
	if not ready(bc, ctx, key):
		return ""
	var best := densest(d, key, r)
	var line_x := d.line_at().x  # (Z1: our line where it stands, not a fixed x)
	if float(best.n) >= want and (best.at as Vector2).x > line_x - 16.0:
		if _cast(ctx, key, best.at):
			return "%s a knot of %d" % [key, int(best.n)]
	return ""


# --- ruin over a pit (Crusade War 4, Z1: the haz set, spec §6) -------------------------------------------------------------------
# Ruin with its keys up to Tier 3 (GodTree.keys_for("ruin", 3)) where the captains stand at Aldermere level 1: Light of Solaris opens a pit on the ford as the first block nears its
# lip, so the host halts there and must bridge it; Smite and Ember strike the knot at the lip and the bridge crew; Tornado takes a column on the road; then Ruin's own play.
# `act_solaris_once` is the control: one Solaris on the ford, then nothing. It must lose (the pit buys time; it does not win alone).

## A block of Halcyon's this near the pit's lip (its edge on Halcyon's bank) brings the Solaris down on the ford.
const HAZ_LIP_NEAR := 6.0
## Smite and Ember at the lip: a knot at least HAZ_KNOT_WANT strong within HAZ_KNOT_R, standing within HAZ_LIP_REACH of the lip.
const HAZ_KNOT_R := 2.5
const HAZ_KNOT_WANT := 4.0
const HAZ_LIP_REACH := 4.0
## Tornado on a column: a block marching in column with at least this many fighters.
const HAZ_COLUMN_WANT := 12


## The middle of the ford (where the pit is opened).
static func ford_mid(d: CrusadeDirector) -> Vector2:
	return d.field.ford().get_center()


## How far the nearest crusader on Halcyon's bank (west of the ford's middle) stands from the lip of a pit on the ford; INF with none there.
static func lip_gap(d: CrusadeDirector) -> float:
	var mid := ford_mid(d)
	var best := INF
	for q in crusaders(d):
		if q.ground_pos.x < mid.x:
			best = minf(best, q.ground_pos.distance_to(mid) - LightOfSolaris.RADIUS)
	return best


## Whether a pit stands on the ford now.
static func ford_pit(d: CrusadeDirector) -> bool:
	if d.hazards == null:
		return false
	var mid := ford_mid(d)
	for a: Dictionary in d.hazards.active():
		if StringName(a.get("kind", &"")) == &"pit" and (a.get("at", Vector2.INF) as Vector2).distance_to(mid) <= LightOfSolaris.RADIUS + 1.0:
			return true
	return false


## The control (the haz set's `--case=solaris_once`): one Solaris on the ford once the first block is within HAZ_LIP_NEAR of the lip, then nothing.
static func act_solaris_once(bc, ctx: Dictionary) -> String:
	var d := _live_run(ctx)
	if d == null or ctx.memo.has("solaris_once") or not ready(bc, ctx, "solaris") or lip_gap(d) > HAZ_LIP_NEAR:
		return ""
	if _cast(ctx, "solaris", ford_mid(d)):
		ctx.memo["solaris_once"] = d.elapsed
		return "solaris the ford once (%.1f from the lip)" % lip_gap(d)
	return ""


## Ruin over a pit: Solaris on the ford whenever it is ready, no pit stands there and a block nears the lip; Smite or Ember on the bridge crew while they work; Ember or Smite on a
## knot at the lip; Tornado on a column on the road; then Ruin's own play (act_ruin: the ram, the marks, the Champion, the knots, the front).
static func act_ruin_haz(bc, ctx: Dictionary) -> String:
	var d := _live_run(ctx)
	if d == null:
		return ""
	if ready(bc, ctx, "solaris") and not ford_pit(d) and lip_gap(d) <= HAZ_LIP_NEAR and _cast(ctx, "solaris", ford_mid(d)):
		return "solaris the ford (%.1f from the lip)" % lip_gap(d)
	var w := bridge_work(bc, ctx, "smite")
	if w == "":
		w = bridge_work(bc, ctx, "ember")
	if w == "":
		w = lip_work(bc, ctx, "ember")
	if w == "":
		w = lip_work(bc, ctx, "smite")
	if w == "":
		w = column_work(bc, ctx, "tornado")
	if w != "":
		return w
	return act_ruin(bc, ctx)


## Cast `key` at the bridge crew while they carry or lay (their densest man).
static func bridge_work(bc, ctx: Dictionary, key: String) -> String:
	var d: CrusadeDirector = ctx.d
	var br := d.live_bridge()
	if br == null or not ready(bc, ctx, key):
		return ""
	var crew := br.crew()
	if crew == null:
		return ""
	var best: Person = null
	var best_n := 0
	for q in crew.members():
		if d.cast_refusal(key, q.ground_pos) != "":
			continue
		var n := 0
		for o in crew.members():
			n += 1 if o.ground_pos.distance_to(q.ground_pos) <= HAZ_KNOT_R else 0
		if n > best_n:
			best_n = n
			best = q
	if best != null and _cast(ctx, key, lead(ctx, best, SMITE_LEAD)):
		return "%s the bridge crew (%d) at %s" % [key, best_n, _words(best)]
	return ""


## Cast `key` on the densest knot within HAZ_LIP_REACH of the ford's pit lip, while a pit stands there.
static func lip_work(bc, ctx: Dictionary, key: String) -> String:
	var d: CrusadeDirector = ctx.d
	if not ready(bc, ctx, key) or not ford_pit(d):
		return ""
	var mid := ford_mid(d)
	var far := func(q: Person) -> bool: return q.ground_pos.distance_to(mid) - LightOfSolaris.RADIUS > HAZ_LIP_REACH
	var knot := densest(d, key, HAZ_KNOT_R, far)
	var at: Vector2 = knot.at
	if float(knot.n) >= HAZ_KNOT_WANT and at.distance_to(mid) - LightOfSolaris.RADIUS <= HAZ_LIP_REACH and _cast(ctx, key, at):
		return "%s a knot of %d at the lip" % [key, int(knot.n)]
	return ""


## Cast `key` on the lead of a block of Halcyon's marching in column (HAZ_COLUMN_WANT fighters at least), a little ahead.
static func column_work(bc, ctx: Dictionary, key: String) -> String:
	var d: CrusadeDirector = ctx.d
	if not ready(bc, ctx, key):
		return ""
	for b: WarBattalion in d.battalions:
		if b.arrangement() != WarBattalion.COLUMN or b.alive() < HAZ_COLUMN_WANT:
			continue
		var at := b.lead() + b.facing * 1.0
		if d.cast_refusal(key, at) == "" and _cast(ctx, key, at):
			return "%s a column at %s" % [key, _wv(at)]
	return ""


# --- death ------------------------------------------------------------------------------------------------------------------

## So many marks Death spends on the engines' crews and no more: new men step up to an engine, and at level 6 six marks went to the catapult's before the last wave came, with none left for our line.
const CREW_MARKS := 99
static var TRY := _try()
static func _try() -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--try="):
			return int(a.trim_prefix("--try="))
	return 0



## Death's answers (spec 6.5): Mark the tower's and the catapult's crew until the engine stands, Mark the riders' captain and then the riders, light the oil pot under a crowd with a mark.
static func tools_death(bc, ctx: Dictionary) -> String:
	var unmarked := func(q: Person) -> bool: return DeathMarkFx.is_marked(q)
	var on_way := func(q: Person) -> bool: return DeathMarkFx.is_marked(q) or ((TRY & 1) != 0 and q.ground_pos.x < -10.0)
	var crews := int(ctx.memo.get("crew_marks", 0))
	var w := crew_work(bc, ctx, "deathmark", on_way) if crews < CREW_MARKS else ""
	if w != "":
		ctx.memo["crew_marks"] = crews + 1
	else:
		w = captain_work(bc, ctx, "deathmark", 0.0, unmarked)
	if w == "":
		w = rider_single(bc, ctx, "deathmark", 0.0, unmarked)
	if w == "":
		w = pot_work(bc, ctx, "deathmark")
	return w


## Death Marks a crewman of the catapult while it stands in place, works (two or more of its crew beside it) and archers stand on our wall, its stones' mark (Z1). "" else.
static func catapult_on_wall(bc, ctx: Dictionary) -> String:
	var d: CrusadeDirector = ctx.d
	if not ready(bc, ctx, "deathmark") or not tool_alive(d.catapult) or d.catapult.turned or not d.catapult.is_emplaced():
		return ""
	if d.catapult.crew_beside() < WarCatapult.CREW_MIN or d.archers_on_wall() <= 0:
		return ""
	for q in living(d.catapult.crew):
		if not DeathMarkFx.is_marked(q) and d.cast_refusal("deathmark", q.ground_pos) == "" and _cast(ctx, "deathmark", q.ground_pos):
			return "death mark a crewman of the catapult at %s" % _words(q)
	return ""


## The bodies (two or more in the ring) with the most knights within GRAVE_CROWD; Vector2.INF when none lies by three of them.
static func knight_grave(ctx: Dictionary) -> Vector2:
	var rem: Remains = ctx.crowd.remains
	var best := Vector2.INF
	var most := 0
	var ks := knight_list(ctx.d)
	if rem == null or ks.size() < 3:
		return best
	for r in rem.all():
		var crowd := 0
		for q in ks:
			if q.ground_pos.distance_to(r.pos) <= GRAVE_CROWD:
				crowd += 1
		if crowd < 3:
			continue
		var n := rem.ring(r.pos, RaiseTheDeadFx.RING_R, false, RaiseTheDeadFx.MOST).size()
		if n >= 2 and n * crowd > most:
			best = r.pos
			most = n * crowd
	return best


## Where a Raise does the most: of the bodies with at least `want` in the ring round them and one of Halcyon's in it, the one with the most bodies times the most of his men within
## GRAVE_CROWD (the risen bite the nearest, and all about them flee); Vector2.INF when there is none.
static func grave(ctx: Dictionary, want := 1) -> Vector2:
	var rem: Remains = ctx.crowd.remains
	if rem == null:
		return Vector2.INF
	var foes := crusaders(ctx.d)
	var best := Vector2.INF
	var most := 0
	for r in rem.all():
		var n := rem.ring(r.pos, RaiseTheDeadFx.RING_R, false, RaiseTheDeadFx.MOST).size()
		if n < want:
			continue
		var close := false
		var crowd := 0
		for q in foes:
			var gap := q.ground_pos.distance_to(r.pos)
			close = close or gap <= RaiseTheDeadFx.RING_R
			if gap <= GRAVE_CROWD:
				crowd += 1
		if close and n * crowd > most:
			best = r.pos
			most = n * crowd
	return best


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
	if (TRY & 2) != 0 and champion_down(d) and ctx.rules.might != null and ctx.rules.might.value < 2.0 and ctx.slots.has("raise"):  # one Might is kept for the next raise
		ctx = ctx.duplicate()
		ctx.slots = (ctx.slots as Dictionary).duplicate()
		ctx.slots.erase("deathmark")
	if champion_down(d) and d.morale.theirs <= FINISH_BELOW and ready(bc, ctx, "raise"):
		var last := grave(ctx)
		if last != Vector2.INF and _cast(ctx, "raise", last):
			return "raise the fallen among Halcyon's host at (%.1f, %.1f)" % [last.x, last.y]
	if d.third_wave_out() and d.last_charge.state != WarLastCharge.State.RIDING and ready(bc, ctx, "raise"):  # the knights are at our line: the risen stand up under their hooves
		var hoof := knight_grave(ctx)
		if hoof != Vector2.INF and _cast(ctx, "raise", hoof):
			return "raise the fallen under the knights at (%.1f, %.1f)" % [hoof.x, hoof.y]
	if waits_for_knights(ctx, "raise"):
		ctx = ctx.duplicate()
		ctx.slots = (ctx.slots as Dictionary).duplicate()
		ctx.slots.erase("raise")
	if d.elapsed >= LATE_RAISE_FROM and d.morale.ours < LATE_RAISE_BELOW and ready(bc, ctx, "raise"):  # the line is giving way: the risen fight on our side before the engines' crews are marked
		var body_late := grave(ctx)
		if body_late != Vector2.INF and _cast(ctx, "raise", body_late):
			return "raise the fallen among Halcyon's host at (%.1f, %.1f)" % [body_late.x, body_late.y]
	var cw := catapult_on_wall(bc, ctx)  # (Z1: the catapult on our wall before the last wave's bearers and priests: at the siege of level 5 it threw every stone at the wall's archers from 160 s, half of them fell, and our line fell with Halcyon at 2 to 5)
	if cw != "":
		return cw
	if champion_down(d) and ready(bc, ctx, "deathmark"):  # (Z1: with the Champion down, a bearer or War Priest of the last wave before the engines' crews: his ring spares the host round him. At the siege of level 5 the marks went to the ram's crew while a priest stood, and our line fell with Halcyon at 2 to 5)
		var late: Array[Person] = []
		for p in marks(d):
			if not DeathMarkFx.is_marked(p):
				late.append(p)
		var lp := open_one(d, "deathmark", late)
		if lp != null and _cast(ctx, "deathmark", lp.ground_pos):
			return "death mark the %s at %s" % [_kind(d, lp), _words(lp)]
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
		var body0 := grave(ctx)
		if body0 != Vector2.INF and _cast(ctx, "raise", body0):
			return "raise the fallen among Halcyon's host at (%.1f, %.1f)" % [body0.x, body0.y]
	var gauge: MightPool = ctx.rules.might
	var quiet := d.elapsed - float(ctx.memo.get("cast_at", 0.0))
	if gauge != null and gauge.value < gauge.capacity - MightPool.EPSILON and quiet < DEATH_QUIET and not champion_down(d):  # (as Ruin, front_work: a lone footman, or a raise nobody needs yet, only from a full gauge. Death spent seven to nine Might on single men before the lines met, and had none when our line gave way)
		return ""
	if ready(bc, ctx, "deathmark") and d.elapsed - float(ctx.memo.get("foot_mark", -99.0)) >= 8.0 and d.elapsed < wave3_at(d) - 10.0:
		var front: Person = null  # the foremost footman: a mark that kills where he stands keeps the fighting going between the waves
		for q in crusaders(d):
			if not marks(d).has(q) and q != champion(d) and not DeathMarkFx.is_marked(q) and d.cast_refusal("deathmark", q.ground_pos) == "":
				if front == null or q.ground_pos.x > front.ground_pos.x:
					front = q
		if front != null and _cast(ctx, "deathmark", front.ground_pos):
			ctx.memo["foot_mark"] = d.elapsed
			return "death mark a footman at %s" % _words(front)
	if ready(bc, ctx, "raise"):
		var body := grave(ctx)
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
	var last := finish_work(bc, ctx, "doom", SilentDoom.T_STRIKE)
	if last != "":
		return last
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


## Skylift the densest knot of the bodies at our line, clear of our own men, back to their camp: they walk the whole field again. "" while nobody presses us.
static func press_lift(bc, ctx: Dictionary) -> String:
	if not ready(bc, ctx, "skylift"):
		return ""
	var spot := press_spot(ctx.d, "skylift", SkyliftFx.RADIUS, SkyliftFx.RADIUS + 0.2)
	if int(spot.n) < PRESS_WANT or not _cast(ctx, "skylift", spot.at, {"to": Vector2(-34.0, spot.at.y)}):
		return ""
	ctx.memo["lifted"] = "press"
	return "skylift %d of the men before our line back to their camp" % int(spot.n)


## Windfall stone on the ram (a blow a cast), then on the densest crusaders; Skylift the Standard Bearers and War Priests who stand nearly alone (LIFT_LONE), down among
## our spears.
static func act_passage(bc, ctx: Dictionary) -> String:
	var d := _live_run(ctx)
	if d == null:
		return ""
	if d.morale.theirs <= LAST_FALL and ctx.slots.has("windfall"):
		var end := densest(d, "windfall", 2.4, Callable(), 2.2) if ready(bc, ctx, "windfall") else {}  # the last of his spirit: on the thickest of his host, before any engine (what the lock holds back is owed)
		if float(end.get("n", 0.0)) >= 1.0 and _cast(ctx, "windfall", end.at, {"dir": Vector2(0, 1), "mode": "oil"}):
			return "windfall on %d, the last of Halcyon's spirit" % int(end.n)
	if d.elapsed >= wave3_at(d) + CHAMPION_STONE_AFTER and ready(bc, ctx, "windfall") and not gallops(ctx, champion(d)):  # the Champion first: one stone is 40 of Halcyon's spirit, his priest or not (seed 3 hill vs the Siege-master lost at dawn with him alive)
		var cp0 := champion(d)
		if cp0 != null and champion_rides(d) and d.morale.theirs > CHAMPION_STONE_ABOVE and d.cast_refusal("windfall", cp0.ground_pos) == "" \
				and _cast(ctx, "windfall", lead(ctx, cp0, WindfallFx.T_DROP), {"dir": Vector2(0, 1), "mode": "stone"}):
			return "windfall on the champion"
	var kn := "" if d.morale.locked() and d.morale.owed >= d.morale.theirs_floor else knight_work(bc, ctx, "skylift", SkyliftFx.RADIUS, SkyliftFx.RADIUS + 0.2, 4.0, SkyliftFx.T_TAKE, {"to": Vector2(-34.0, 0.0)})
	if kn != "":
		return kn
	if waits_for_knights(ctx, "skylift"):
		ctx = ctx.duplicate()
		ctx.slots = (ctx.slots as Dictionary).duplicate()
		ctx.slots.erase("skylift")
	if String(ctx.memo.get("lifted", "")) == "tool":  # (a crew walks back for as long as a beam takes to come again: after a beam on an engine's crew the next is our line's)
		var pressed := press_lift(bc, ctx)
		if pressed != "":
			return pressed
	var tw := tools_passage(bc, ctx)
	if tw != "":
		if tw.begins_with("skylift"):
			ctx.memo["lifted"] = "tool"
		return tw
	var again := press_lift(bc, ctx)  # (no engine to answer: our line's again)
	if again != "":
		return again
	if ready(bc, ctx, "windfall"):
		if ram_alive(d):
			var at := ram_ahead(d, WindfallFx.T_DROP)
			if _cast(ctx, "windfall", at, {"dir": Vector2(0, 1), "mode": "stone"}):
				return "windfall across the ram's road"
		var c := champion(d)
		if c != null and champion_rides(d) and not gallops(ctx, c) and champion_priest(d) == null and d.cast_refusal("windfall", c.ground_pos) == "" \
				and _cast(ctx, "windfall", lead(ctx, c, WindfallFx.T_DROP), {"dir": Vector2(0, 1), "mode": "stone"}):
			return "windfall on the champion"
		var best := densest(d, "windfall", 2.4, Callable(), 2.2)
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

## A crowd of Halcyon's this large (figures and ranks) in the breath's reach is worth the cell before any engine's crew: 40 to 110 of them held cost him 15 to 25 of his spirit.
const CROWD_WANT := 40


## The thickest of Halcyon's host anywhere on the field where the cell can be laid: {at, n}.
static func crowd_spot(d: CrusadeDirector, key: String, r: float) -> Dictionary:
	var best := {"at": Vector2.INF, "n": 0}
	for c in crusaders(d):
		var n := d.halcyon_near(c.ground_pos, r)
		if n > int(best.n) and d.cast_refusal(key, c.ground_pos) == "":
			best = {"at": c.ground_pos, "n": n}
	return best


## Lay the cell on the densest knot of the men who press our line. "" while nobody presses it.
static func press_amber(bc, ctx: Dictionary) -> String:
	var d: CrusadeDirector = ctx.d
	var spot := press_spot(d, "noleave", BreathFx.RADIUS, 0.0)
	if int(spot.n) < PRESS_WANT:
		return ""
	var there: Array[Person] = []
	for p in crusaders(d):
		if p.ground_pos.distance_to(spot.at) <= BreathFx.RADIUS:
			there.append(p)
	if there.is_empty() or not GOD.cast_amber(bc, ctx, spot.at, there):
		return ""
	ctx.memo["ambered"] = "press"
	return "leaving is prohibited on %d of the men before our line" % int(spot.n)


## Leaving Is Prohibited and then Breathing Is Prohibited in its amber: the ram's crew first (a ram without crew cannot roll), then each War Priest (Z1), then the densest knot.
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
	var thick := crowd_spot(d, "noleave", BreathFx.RADIUS)
	var ends := d.last_charge.open_at >= 0.0 and int(thick.n) >= CROWD_WANT  # (once his spirit can fall to nothing a great crowd ends him sooner than a few knights)
	if not ends and d.third_wave_out() and not (d.last_charge.state == WarLastCharge.State.RIDING and d.strike_in() > 0.5):
		var ks := knight_spot(ctx, "noleave", BreathFx.RADIUS, 0.0, 0.0)
		if int(ks.n) >= KNIGHTS_WANT and GOD.cast_amber(bc, ctx, ks.at, ks.who):
			ctx.memo["ambered"] = "knights"
			return "leaving is prohibited on %d of the knights" % int(ks.n)
	if waits_for_knights(ctx, "noleave"):
		return ""
	if int(thick.n) >= CROWD_WANT:
		var held: Array[Person] = []
		for p in crusaders(d):
			if p.ground_pos.distance_to(thick.at) <= BreathFx.RADIUS:
				held.append(p)
		if not held.is_empty() and GOD.cast_amber(bc, ctx, thick.at, held):
			ctx.memo["ambered"] = "crowd"
			return "leaving is prohibited on a crowd of %d" % int(thick.n)
	if String(ctx.memo.get("ambered", "")) == "tool":  # (laid on three engines' crews and the riders one after another, our line fell behind them: after a cell on one of those the next is our line's)
		var pressed := press_amber(bc, ctx)
		if pressed != "":
			return pressed
	for e: Variant in [d.tower, d.catapult, d.ram]:  # a held crew cannot roll or load (the tower first once it calls for an answer, then the catapult, the ram)
		if not tool_alive(e) or e.crew_beside() < 1 or (e == d.ram and d.elapsed < RAM_HOLD_FROM):
			continue
		var near: Array[Person] = []
		for p in crusaders(d):
			if p.ground_pos.distance_to(e.ground_pos) <= NoLeaveFx.RADIUS - 0.5:
				near.append(p)
		if not near.is_empty() and GOD.cast_amber(bc, ctx, e.ground_pos, near):
			ctx.memo["ambered"] = "tool"
			return "leaving is prohibited round %s's crew" % ("the ram" if e == d.ram else ("the tower" if e == d.tower else "the catapult"))
	var knot := rider_knot(d, "noleave", NoLeaveFx.RADIUS - 0.6)
	if int(knot.n) >= 3 and GOD.cast_amber(bc, ctx, knot.at, knot.who):
		ctx.memo["ambered"] = "tool"
		return "leaving is prohibited on a knot of %d riders" % int(knot.n)
	var pot := pot_work(bc, ctx, "noleave")
	if pot != "":
		return pot
	var again := press_amber(bc, ctx)  # (no engine to hold: our line's again)
	if again != "":
		return again
	for pr in living(d.priests):  # (Z1: a War Priest's ring spares the host round him from the breath, never the priest: held and choked he falls, and his ring lifts)
		if d.cast_refusal("noleave", pr.ground_pos) == "" and GOD.cast_amber(bc, ctx, pr.ground_pos, [pr]):
			return "leaving is prohibited on the priest at %s" % _words(pr)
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
		if _alive(cap) and not ctx.memo.has("captain_turned") and d.cast_refusal("whisper", cap.ground_pos) == "" and not cap.shaken() and _cast(ctx, "whisper", lead(ctx, cap, 0.2), {"target": cap, "to": cap.ground_pos}):
			ctx.memo["captain_turned"] = true  # (once: he and his riders are ours then)
			return "whisper the riders' captain at %s: the riders turn" % _words(cap)
		var spare: bool = d.elapsed < 60.0 or ctx.rules.might == null or ctx.rules.might.value >= 3.0  # (from the first blows on two Might are kept for the next Discord: whispers to crews left it none, and our line fell with Halcyon's spirit at 1)
		for e: Variant in ([d.tower, d.catapult, d.ram] if spare else []):  # CW-W9b: one crewman turns the whole crew; the engine stands until a fresh crew walks up (the catapult then throws at Halcyon)
			if not tool_alive(e):
				continue
			for q in living(e.crew):
				if d.cast_refusal("whisper", q.ground_pos) == "" and not q.shaken() and _cast(ctx, "whisper", q.ground_pos, {"target": q, "to": q.ground_pos}):
					return "whisper a crewman at %s: the crew lays down the engine" % _words(q)
		for m: Person in (living(d.priests) if spare else []):
			var hand := _whisper_hand(d, m)
			if hand != null and d.cast_refusal("whisper", hand.ground_pos) == "" and _cast(ctx, "whisper", hand.ground_pos, {"target": hand, "order": "attack", "foe": m}):
				return "whisper a footman onto the priest at %s" % _words(m)
	var kd := knight_work(bc, ctx, "discord", DiscordFx.DISCORD_R, 0.0, 0.5, 0.0)
	if kd != "":
		return kd
	if ready(bc, ctx, "discord") and not waits_for_knights(ctx, "discord"):
		var spot := press_spot(d, "discord", DiscordFx.DISCORD_R, DiscordFx.DISCORD_R + 0.2, true)  # (who forgets the fight before our line strikes nobody: before a column on the road)
		if int(spot.n) >= PRESS_WANT and _cast(ctx, "discord", spot.at):
			return "discord %d of the men before our line" % int(spot.n)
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
			return act_ruin_haz(bc, ctx) if (ctx.get("slots", {}) as Dictionary).has("solaris") else act_ruin(bc, ctx)  # (Z1: Ruin with Tier 3 keys is the haz set)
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
