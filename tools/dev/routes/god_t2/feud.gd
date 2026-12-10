extends RefCounted
## The scripted player's per-type policies for The Feud (Tier 2 gate, spec 4.3 and 5.2): one act_<type>(bc, ctx) for each god type, playing only
## that type's Tier 1 + Tier 2 powers (GodTree.keys_for(type, 2)); behaviour_check --god=<type>:2 plays them through _scripted().
## `bc` is the behaviour_check script, ctx = {rules, slots, d (the FeudDirector), crowd, memo, mission}. Reads only the director's public reads.
##
## Every policy plays the rule as a player reads it off the tags and the banners. A district brawls at two acts of two different sign kinds
## (FeudLedger), so each type has a few moves, each one a power and the way it is aimed:
##   - a blamed harm: a man of one side killed, burned or hurt, seen by his partner, with a man of the other side the nearest (the column's men
##     stand 1.3 apart, so a blast is aimed from outside the column at an end man: _alone);
##   - a shame: the patrol runs, is held or is put to sleep before the other side (a loud blast shown beside them, _show_spot; a light that holds
##     the pair);
##   - an open attack: a man set on the other side (Mind Whisper, Madness Bloom, the guard on a named man, the raised dead).
## Each look takes the begun district with the most grudge, else the farthest from the captains (they walk out from where they stand), and in it a ready
## move of a sign kind the district does not hold. A district is begun with the type's first move only when a second kind is ready (or about to
## be) for it, and its next act waits until the first has landed in the ledger (the log credits a man to the newest sign that saw him). With
## nothing to cast, a ready blow (or a Mind Whisper) goes on a captain: a captain lost twice is gone for good, so the rest can calm no more.
## KAK_FEUD_DEBUG=1 in the environment prints every sign the WitnessLog logs, every banner, each district's grudge as it changes and why a move
## found no man.

const GodT1 := preload("res://tools/dev/routes/god_t1.gd")

## The types whose policy is written.
const FILLED := ["ruin", "death", "veil", "passage", "decree", "dominion"]

## A district is begun only with a second kind ready within this, seconds; one begun waits for its next kind when it is ready within HOLD_WAIT.
const PAIR_SOON := 2.0
const HOLD_WAIT := 12.0
## A kind just cast in a district counts as held this long (the ledger reads an act some moments after its cast), seconds.
const SENT_HOLD := 10.0
const SENT_FLIGHT := 7.0
const TIGHT := 2.5
## A man a Hellspark missed (it burned him, the town did not blame) may be tried again after this many seconds.
const HIT_AGAIN := 20.0
## The barracks yard beat (FeudDirector.BEATS[1]): four men on a loop 2.5 by 4 round the Watch House, where a burning door burns the house too.
const YARD_BEAT := 1
## A move waits for the pair it is part of only so long: with no cast for this many seconds a ready blow goes on a captain, seconds.
const IDLE_DUTY := 20.0
## The hounds are opened on a district no kind has landed on only after this long since its first cast, seconds.
const HOUNDS_AFTER := 25.0
## The kinds that land late, and how long to wait for them, seconds.
const SLOW_FLIGHT := {&"madness": 7.0}
## A blast's room: nobody else within its radius and this.
const ROOM := 0.06
## How far ahead the column's men are looked for when a blast lasts (Hellspark's door), seconds.
const LOOK_SPARK := 6.0
## The blasts' radii at level 1 (PowerBook): Hellspark 1.5, Breathing Is Prohibited 2.5, Slumber 1.5.
const R_SPARK := 1.5
const R_SLUMBER := 1.5
## Mind Whisper sets a man on a foe within this (MindWhisperFx.ATTACK_R, less a little).
const FOE_REACH := 5.5
## The room a blast shown to a patrol keeps from every man: its radius (a Windfall's line is 3.6 long) and a margin.
const SHOW_CLEAR := {"windfall": 1.3, "breath": 2.65, "hellspark": 1.65, "smite": 1.0, "scatter": 3.0}
## How far from a dead man Raise the Dead looks for his body.
const BODY_REACH := 1.5


# --- shared reads ---

## The pool wishes this policy pursues itself (WishPursuit.step skips them).
const WISH_OWN: Array = []


static func _dir(ctx: Dictionary) -> FeudDirector:
	return ctx.d as FeudDirector


static func _ready(bc, ctx: Dictionary, key: String) -> bool:
	return bc._slot_ready(ctx.rules, ctx.slots, key)


static func _wait(bc, ctx: Dictionary, key: String) -> float:
	return float(bc._slot_wait(ctx.rules, ctx.slots, key))


static func _cast(ctx: Dictionary, key: String, at: Vector2, extra := {}) -> bool:
	var done := WishPursuit.cast(ctx, ctx.rules, key, at, extra) != null
	if done and ctx.d != null:
		ctx.memo["last_cast"] = (ctx.d as FeudDirector).clock()
	return done


static func _alive(v: Variant) -> bool:
	return MissionDirector._alive(v)


## Patrol `i`'s living men out of doors, head of the column first: watch, warden, watch, warden.
static func _men(d: FeudDirector, i: int) -> Array[Person]:
	var out: Array[Person] = []
	if i < 0:
		return out  # a captain's: no patrol
	var p: Dictionary = d.patrols[i]
	for k in 4:
		var list: Array = p.watch if k % 2 == 0 else p.wardens
		if (k >> 1) < list.size() and _alive(list[k >> 1]) and not (list[k >> 1] as Person).inside:
			out.append(list[k >> 1] as Person)
	return out


## The column place of man `m` of patrol `i` (0 watch, 1 warden, 2 watch, 3 warden), -1 for none.
static func _place(d: FeudDirector, i: int, m: Person) -> int:
	var p: Dictionary = d.patrols[i]
	var j: int = (p.watch as Array).find(m)
	if j >= 0:
		return 2 * j
	j = (p.wardens as Array).find(m)
	return 2 * j + 1 if j >= 0 else -1


## Whether district `i` has a grudge, or has had an act of a kind that still stands (its pair is begun).
static func _begun(d: FeudDirector, i: int, ctx := {}) -> bool:
	if d.ledger.grudge(i) > 0.0 or not d.ledger.kinds(i).is_empty():
		return true
	var row: Dictionary = (ctx.memo.get("sent", {}) as Dictionary).get(i, {}) if ctx.has("memo") else {}
	for kind: StringName in row:
		if d.clock() - float(row[kind]) < float(SLOW_FLIGHT.get(kind, SENT_HOLD)):
			return true  # an act cast there that the ledger has not read yet (a Death Mark takes 4.5 s to fall)
	return false


## How far the nearest captain, or the Hall's door they go home to, is from district `i`'s patrol: the captains walk out from where they are.
static func _from_hall(d: FeudDirector, i: int) -> float:
	var near := INF
	for c in d.captains:
		if c != null and _alive(c) and not c.inside:
			near = minf(near, d.heart(i).distance_to(c.ground_pos))
	return minf(near, d.heart(i).distance_to(d.hall_front))  # (they come home to it between errands)


## The unbrawled districts: those with grudge first (the most first), then the rest, the farthest from the captains first (they take longest
## to walk there).
static func _districts(d: FeudDirector, ctx: Dictionary, yard_last := false) -> Array[int]:
	var out: Array[int] = []
	for i in d.patrols.size():
		if not d.ledger.brawled(i) and not _men(d, i).is_empty():  # (a patrol with no man left can give no act)
			out.append(i)
	out.sort_custom(func(a: int, b: int) -> bool:
		var ba := _begun(d, a, ctx)
		var bb := _begun(d, b, ctx)
		if ba != bb:
			return ba
		if ba:
			var ga := d.ledger.grudge(a)
			var gb := d.ledger.grudge(b)
			return ga > gb or (ga == gb and a < b)
		if yard_last:
			var ya := int((d.patrols[a] as Dictionary).beat) == YARD_BEAT
			var yb := int((d.patrols[b] as Dictionary).beat) == YARD_BEAT
			if ya != yb:
				return yb
		var fa := _from_hall(d, a)
		var fb := _from_hall(d, b)
		return fa > fb or (fa == fb and a < b))
	return out


## The kind of `key` is held in district `i` (the ledger has it, or it was cast there a moment ago).
static func _held(d: FeudDirector, ctx: Dictionary, i: int, kind: StringName) -> bool:
	if d.ledger.kinds(i).has(kind):
		return true
	var sent: Dictionary = ctx.memo.get("sent", {})
	var row: Dictionary = sent.get(i, {})
	return row.has(kind) and d.clock() - float(row[kind]) < SENT_HOLD


static func _note_sent(d: FeudDirector, ctx: Dictionary, i: int, kind: StringName) -> void:
	if not ctx.memo.has("sent"):
		ctx.memo["sent"] = {}
		ctx.memo["began"] = {}
	if not (ctx.memo.began as Dictionary).has(i):
		ctx.memo.began[i] = d.clock()
	var sent: Dictionary = ctx.memo.sent
	if not sent.has(i):
		sent[i] = {}
	sent[i][kind] = d.clock()


## Nobody but `who` within `radius` of `aim` (anyone out of doors: the town's people, the soldiers), and none of patrol `i`'s other men
## within it `look` seconds on (the column keeps walking: a blast that stays would take them).
static func _clear(ctx: Dictionary, d: FeudDirector, i: int, who: Person, aim: Vector2, radius: float, look: float, civil := false) -> bool:
	var crowd: Crowd = ctx.crowd
	for group: Array[Person] in [crowd.citizens, crowd.soldiers]:
		for p in group:
			if p != who and is_instance_valid(p) and p.is_alive() and not p.inside and p.ground_pos.distance_to(aim) <= radius + ROOM:
				if civil and not d.busy(p):
					continue  # a big blast takes bystanders too: the town's people are no part of the act, only the patrols' men and the captains
				return false
	if look > 0.0:
		for q in _men(d, i):
			var k := _place(d, i, q)
			if q != who and k >= 0 and d.slot(i, k, FeudDirector.PATROL_SPEED * look).distance_to(aim) <= radius + ROOM:
				return false
	return true


## An aim whose blast of `radius` takes `who` and nobody else (Vector2.INF for none): on him, else round him (every 22.5 degrees at a third,
## two thirds and the whole of the way to the edge of his hold on the ground), on walkable ground.
static func _alone(ctx: Dictionary, d: FeudDirector, i: int, who: Person, radius: float, look := 0.0, civil := false) -> Vector2:
	var grid: WalkGrid = (ctx.crowd as Crowd).walk_grid()
	var tries: Array[Vector2] = [who.ground_pos]
	for frac: float in [0.35, 0.7, 1.0]:
		for k in 16:
			tries.append(who.ground_pos + Vector2.from_angle(TAU * float(k) / 16.0) * (radius - 0.1) * frac)
	for aim in tries:
		if aim.distance_to(who.ground_pos) > radius - 0.05:
			continue
		if grid != null and not grid.walkable(aim):
			continue
		if _clear(ctx, d, i, who, aim, radius, look, civil):
			return aim
	return Vector2.INF


## The man of the other side of `m` nearest to him, standing within `reach`; null for none.
static func _foe(d: FeudDirector, i: int, m: Person, reach: float) -> Person:
	var best: Person = null
	for q in _men(d, i):
		if d.side_of(q) != d.side_of(m) and q.ground_pos.distance_to(m.ground_pos) <= reach \
				and (best == null or q.ground_pos.distance_to(m.ground_pos) < best.ground_pos.distance_to(m.ground_pos)):
			best = q
	return best


## The way the street runs at man `m` of patrol `i` (his column's way on), a unit vector.
static func _along(d: FeudDirector, i: int, m: Person) -> Vector2:
	if i < 0:
		return Vector2.RIGHT
	var k := _place(d, i, m)
	var a := d.slot(i, k, -0.4)
	var b := d.slot(i, k, 0.4)
	return (b - a).normalized() if a.distance_to(b) > 0.01 else Vector2.RIGHT


# --- the moves: one power aimed at one man ---

## The cast `key` as a move on man `m` of district `i`: what it did ("" for none: not aimable now). `m` is the man the act is read off.
static func _move(bc, ctx: Dictionary, d: FeudDirector, i: int, key: String, m: Person) -> String:
	var crowd: Crowd = ctx.crowd
	var at := Vector2.INF
	var extra := {}
	if i < 0:
		return _on_captain(bc, ctx, d, key, m)
	match key:
		"smite":
			at = _alone(ctx, d, i, m, SmiteFx.KILL_R)
		"ember", "deathmark", "blight":
			at = m.ground_pos
		"doom":
			at = _alone(ctx, d, i, m, GodT1.doom_r(crowd, m.ground_pos))
		"hellspark":
			at = _alone(ctx, d, i, m, R_SPARK, LOOK_SPARK, true)
		"slumber":
			at = _alone(ctx, d, i, m, R_SLUMBER)
		"madness":
			at = _between(d, i, m)
		"redefine":
			at = m.ground_pos
			extra = {"mode": "criminal"}
		"wisp":
			at = _between(d, i, m)  # Enthrall: the light holds the pair of men and the others near them, a shame before the other side
			extra = {"mode": "enthrall"}
		"houndgate":
			at = d.heart(i)  # a gate opened among them: the hounds hunt the nearest, and that is the patrol (not the street's people)
		"whisper":
			var foe := _foe(d, i, m, FOE_REACH)
			if foe == null:
				return ""
			at = m.ground_pos
			extra = {"target": m, "order": "attack", "foe": foe}
	if at == Vector2.INF:
		_why(ctx, d, i, key, m, "no aim")
		return ""
	if i >= 0 and d.why_not(key, at) != "" and not key in ["whisper", "madness", "wisp", "houndgate"]:
		_why(ctx, d, i, key, m, d.why_not(key, at))
		return ""
	if not _cast(ctx, key, at, extra):
		return ""
	if i >= 0:
		_note_sent(d, ctx, i, SignKinds.of(key))
	if i < 0:
		return "%s on a captain" % key
	return "%s on %s (side %d place %d mind %s) of district %d" % [key, m.name, d.side_of(m), _place(d, i, m), Person.Mind.keys()[m.mind], i]


## A captain's harm or hold (the duty): the blow aimed on him (a blast may take others by him: the captains stand together at the Hall),
## or Mind Whisper sending him walking away from the district he goes to calm.
static func _on_captain(bc, ctx: Dictionary, d: FeudDirector, key: String, c: Person) -> String:
	var at := c.ground_pos
	var extra := {}
	match key:
		"windfall":
			extra = {"dir": Vector2.DOWN, "mode": "stone"}
		"whisper":
			var to := _walk_away(ctx, d, at)
			if to == Vector2.INF:
				return ""
			extra = {"target": c, "to": to}
		"redefine", "wisp", "madness", "slumber", "blight":
			return ""  # nothing a captain's walk is stopped by
	if not _cast(ctx, key, at, extra):
		return ""
	return "%s on a captain" % key


## Walkable ground well away from the Hall, within Mind Whisper's reach of `from` (the farthest of a ring round him): where a captain is sent walking.
static func _walk_away(ctx: Dictionary, d: FeudDirector, from: Vector2) -> Vector2:
	var grid: WalkGrid = (ctx.crowd as Crowd).walk_grid()
	var best := Vector2.INF
	var far := -1.0
	for rad: float in [4.0, 6.0, 8.0]:
		for k in 16:
			var g := from + Vector2.from_angle(TAU * float(k) / 16.0) * rad
			if grid != null and not grid.walkable(g):
				continue
			if g.distance_to(d.hall_front) > far:
				far = g.distance_to(d.hall_front)
				best = g
	return best


## A loud blast shown to district `i`'s patrol (a Windfall's load falling in the street beside them, the air gone out of a circle, a door to the
## furnace): they run, in front of the other side, and the sign's kind is a shame. "" when no spot serves or the cast is refused.
static func _show_move(ctx: Dictionary, d: FeudDirector, i: int, key: String) -> String:
	var at := _show_spot(ctx, d, i, key)
	if at == Vector2.INF:
		if OS.get_environment("KAK_FEUD_DEBUG") != "" and d.clock() - float(ctx.memo.get("why_at", -9.0)) >= 5.0:
			ctx.memo["why_at"] = d.clock()
			print("FEUDDBG t=%.1f no spot to show %s to district %d" % [d.clock(), key, i])
		return ""
	var extra := {}
	if key == "windfall":
		# the load's line runs across the way to the patrol, so it falls beside them, not on them
		var toward := (d.heart(i) - at).normalized()
		extra = {"dir": toward.orthogonal(), "mode": "stone"}
	if not _cast(ctx, key, at, extra):
		return ""
	_note_sent(d, ctx, i, SignKinds.of(key))
	return "%s shown to district %d" % [key, i]


## A loud blast shown to a patrol: a blow's room from every patrol man and captain, on walkable ground round the patrol's heart, seen by the most of the
## patrol's men (at least three): the men run (a shame: Person flee, in front of the other side). Vector2.INF for none.
static func _show_spot(ctx: Dictionary, d: FeudDirector, i: int, key: String) -> Vector2:
	var grid: WalkGrid = (ctx.crowd as Crowd).walk_grid()
	var clear: float = float(SHOW_CLEAR.get(key, 2.0))
	var reach: float = float((PowerBook.REACH.get(key, PowerBook.REACH_DEFAULT) as Array)[0])
	var mid := d.heart(i)
	var mine := _men(d, i)
	var others: Array[Person] = []
	for j in d.patrols.size():
		others.append_array(_men(d, j))
	for c in d.captains:
		if c != null and _alive(c):
			others.append(c)
	var best := Vector2.INF
	var most := 1
	for rad: float in [1.6, 2.0, 3.0, 4.0, 5.0, 6.0]:
		for k in 24:
			var g := mid + Vector2.from_angle(TAU * float(k) / 24.0) * rad
			if grid != null and not grid.walkable(g):
				continue
			var ok := true
			for q in others:
				if q.ground_pos.distance_to(g) <= clear:
					ok = false
					break
			if not ok:
				continue
			var n := 0
			for q in mine:
				n += 1 if q.ground_pos.distance_to(g) <= reach else 0
			if n > most:
				most = n
				best = g
	return best


## The middle between `m` and the man of the other side nearest him (on him when there is none): a madness or a light there takes both.
static func _between(d: FeudDirector, i: int, m: Person) -> Vector2:
	var foe := _foe(d, i, m, 3.0)
	return m.ground_pos if foe == null else (m.ground_pos + foe.ground_pos) * 0.5


## Raise the Dead on the body of a patrol man of district `i` (an attack by that side's dead: an underworld sign near their bodies).
static func _raise(bc, ctx: Dictionary, d: FeudDirector, i: int) -> String:
	var crowd: Crowd = ctx.crowd
	var p: Dictionary = d.patrols[i]
	for list: Array in [p.wardens, p.watch]:
		for v: Variant in list:
			if is_instance_valid(v) and not (v as Person).is_alive():
				var body := GodT1.body_near(crowd, (v as Person).ground_pos, BODY_REACH)
				if body != Vector2.INF and _cast(ctx, "raise", body):
					_note_sent(d, ctx, i, &"underworld")
					return "raise the dead of district %d" % i
	return ""


## The move `key` in district `i`: the men of the column in turn (the end men first: a harm to one leaves the others a nearer man of the other
## side than their partner), the first it serves.
static func _try(bc, ctx: Dictionary, d: FeudDirector, i: int, key: String) -> String:
	if key == "raise":
		return _raise(bc, ctx, d, i)
	var men := _men(d, i)
	men.sort_custom(func(a: Person, b: Person) -> bool:
		var ea := _place(d, i, a) % 3 == 0
		var eb := _place(d, i, b) % 3 == 0
		return ea and not eb)
	var hit: Dictionary = ctx.memo.get("hit", {})
	if key in ["windfall", "breath", "scatter"]:
		return _show_move(ctx, d, i, key)
	for m in men:
		if (hit.has(m.get_instance_id()) and not (key == "hellspark" and d.clock() - float(hit[m.get_instance_id()]) > HIT_AGAIN)) or m.burning() or m.home_sick or m.mind == Person.Mind.ASLEEP:
			continue  # a man already worked on is spent: another act on him is the same event
		var did := _move(bc, ctx, d, i, key, m)
		if did != "":
			if not ctx.memo.has("hit"):
				ctx.memo["hit"] = {}
			ctx.memo.hit[m.get_instance_id()] = d.clock()
			return did
	if key == "hellspark" or key == "smite":
		return _show_move(ctx, d, i, key)  # no man to strike that the town would blame: the blow falls beside them, and they run
	return ""


## The moves of `keys` this type has, the quiet ones first (a loud one sends the survivors running, and the second act of a district then
## finds no one standing by to see it).
static func _ordered(ctx: Dictionary, keys: Array, last := [], as_given := false) -> Array:
	var out: Array = []
	if as_given:
		for key: String in keys:
			if ctx.slots.has(key):
				out.append(key)
		return out
	for loud in [false, true]:
		for key: String in keys:
			if ctx.slots.has(key) and PowerBook.is_quiet(key) != loud and not key in last:
				out.append(key)
	for key: String in keys:
		if ctx.slots.has(key) and key in last:
			out.append(key)
	return out


## How many different sign kinds of `keys` district `i` could still be given within `soon` seconds (ready, or ready by then).
static func _kinds_soon(bc, ctx: Dictionary, d: FeudDirector, i: int, keys: Array, soon: float, last := []) -> int:
	var seen: Array[StringName] = []
	for key: String in keys:
		var kind := SignKinds.of(key)
		if not key in last and not seen.has(kind) and not _held(d, ctx, i, kind) and _wait(bc, ctx, key) <= soon:
			seen.append(kind)
	return seen.size()


## The captain a harm move takes: a living captain of the slot the policy works at (the first it took: lost twice, a slot is gone for good,
## and the captains can calm no more), standing out of doors; null for none. A replacement leaves the Hall some seconds after the first falls.
static func _captain(ctx: Dictionary, d: FeudDirector) -> Person:
	var slot: int = int(ctx.memo.get("duty_slot", -1))
	for k in d.captains.size():
		var c := d.captains[k]
		if (slot < 0 or slot == k) and c != null and _alive(c) and not c.inside and not c.held_by_god():
			return c
	return null


## One look of the captains' duty: a ready harm move (`kills`) on a captain. "" for none.
static func _duty(bc, ctx: Dictionary, d: FeudDirector, kills: Array) -> String:
	var c := _captain(ctx, d)
	if c == null:
		return ""
	for key: String in _ordered(ctx, kills):
		if not _ready(bc, ctx, key):
			continue
		var did := _move(bc, ctx, d, -1, key, c)
		if did != "":
			if int(ctx.memo.get("duty_slot", -1)) < 0:
				ctx.memo["duty_slot"] = d.captains.find(c)
			return did
	return ""


## An act was cast in district `i` within SENT_FLIGHT seconds that the ledger has not read yet (a Death Mark falls 4.5 s on).
static func _in_flight(d: FeudDirector, ctx: Dictionary, i: int) -> bool:
	var row: Dictionary = (ctx.memo.get("sent", {}) as Dictionary).get(i, {})
	for kind: StringName in row:
		if d.clock() - float(row[kind]) < SENT_FLIGHT and not d.ledger.kinds(i).has(kind):
			return true
	return false


## A cast in district `i` within TIGHT seconds has not been read by the ledger yet: another cast now would blur which sign each man's flight or fall
## belongs to (the log credits a man to the newest event that saw him), so the pair is cast one after the other, not together.
static func _tight(d: FeudDirector, ctx: Dictionary, i: int) -> bool:
	var row: Dictionary = (ctx.memo.get("sent", {}) as Dictionary).get(i, {})
	for kind: StringName in row:
		if d.clock() - float(row[kind]) < TIGHT and not d.ledger.kinds(i).has(kind):
			return true
	return false


## A slow kind cast in district `i` has not landed yet (Madness Bloom grows before it breaks into frenzy): the district's next act waits for it, so the
## captains, who walk out at the first act that lands, have no time to calm it before the pair is done.
static func _slow_in_flight(d: FeudDirector, ctx: Dictionary, i: int) -> bool:
	var row: Dictionary = (ctx.memo.get("sent", {}) as Dictionary).get(i, {})
	for kind: StringName in row:
		if SLOW_FLIGHT.has(kind) and d.clock() - float(row[kind]) < float(SLOW_FLIGHT[kind]) and not d.ledger.kinds(i).has(kind):
			return true
	return false


## How many kinds cast in district `i` within SENT_FLIGHT seconds the ledger has not read yet.
static func _flying(d: FeudDirector, ctx: Dictionary, i: int) -> int:
	var row: Dictionary = (ctx.memo.get("sent", {}) as Dictionary).get(i, {})
	var n := 0
	for kind: StringName in row:
		if d.clock() - float(row[kind]) < SENT_FLIGHT and not d.ledger.kinds(i).has(kind):
			n += 1
	return n


## A kind district `i` lacks has a move cooling that will be ready within HOLD_WAIT (a move that is ready and found no man is no wait).
static func _cooling_soon(bc, ctx: Dictionary, d: FeudDirector, i: int, keys: Array) -> bool:
	for key: String in keys:
		var w := _wait(bc, ctx, key)
		if w > 0.0 and w <= HOLD_WAIT and not _held(d, ctx, i, SignKinds.of(key)):
			return true
	return false


## One look of the type's moves (`keys`): the districts with the most grudge first, in each a ready move whose kind the district does not hold.
## A district that has no grudge is begun only when a second kind will be ready for it within PAIR_SOON seconds (the captains walk out at
## the first act and calm it); a district with grudge waits for its next kind when one is near (HOLD_WAIT) rather than begin another.
static func _play(bc, ctx: Dictionary, moves: Array, kills := [], last := [], duty_first := false, as_given := false, yard_last := false) -> String:
	var d := _dir(ctx)
	if d == null or d.ledger == null:
		return ""
	_debug(ctx, d)
	var keys := _ordered(ctx, moves, last, as_given)
	if OS.get_environment("KAK_FEUD_DEBUG") != "" and d.clock() - float(ctx.memo.get("st_at", -99.0)) >= 10.0 and d.clock() > 60.0:
		ctx.memo["st_at"] = d.clock()
		var st := PackedStringArray()
		for k: String in keys:
			st.append("%s:%s" % [k, (ctx.rules as Rules).refusal(int(ctx.slots[k]))])
		var ds := PackedStringArray()
		for i in d.patrols.size():
			ds.append("d%d men=%d begun=%s kinds=%s" % [i, _men(d, i).size(), _begun(d, i, ctx), d.ledger.kinds(i)])
		print("FEUDDBG t=%.1f state %s | %s" % [d.clock(), ",".join(st), " ; ".join(ds)])
	if duty_first and not kills.is_empty():
		var first := _duty(bc, ctx, d, kills)
		if first != "":
			return first
	var waiting := false
	for i in _districts(d, ctx, yard_last):
		var begun := _begun(d, i, ctx)
		if not begun and (waiting or _kinds_soon(bc, ctx, d, i, keys, PAIR_SOON, last) < 2):
			continue
		# A district is begun with the first move of the type's order (the slow or the loud one: what follows it must not blur it), and only then.
		var first := ""
		if not begun:
			for key: String in keys:
				if not key in last and _wait(bc, ctx, key) <= PAIR_SOON:
					first = key  # (a move still cooling for long is passed over: the district is begun with the next)
					break
			if first == "" or not _ready(bc, ctx, first):
				continue
		for key: String in keys:
			if first != "" and key != first:
				continue
			if not _ready(bc, ctx, key) or _held(d, ctx, i, SignKinds.of(key)):
				continue
			if key in last and d.ledger.kinds(i).size() < 2:
				continue  # a last resort: only for a district whose first two kinds are stuck
			if key == "houndgate" and d.ledger.kinds(i).is_empty() and d.clock() - float(ctx.memo.get("began", {}).get(i, d.clock())) < HOUNDS_AFTER:
				continue  # the hounds leave no man of the patrol: only once the first kind has landed on them (or it has failed for long)
			if _slow_in_flight(d, ctx, i) or _tight(d, ctx, i):
				continue
			if _in_flight(d, ctx, i) and d.ledger.kinds(i).size() + _flying(d, ctx, i) >= 2:
				continue  # its pair is cast: no third kind while the second lands
			var did := _try(bc, ctx, d, i, key)
			if did != "":
				return did
		if begun and (_cooling_soon(bc, ctx, d, i, keys) or _in_flight(d, ctx, i) or _slow_in_flight(d, ctx, i)):
			waiting = true  # its next kind is cooling and near: no other district is begun meanwhile
	# With nothing to cast (or a pair waiting on a long cooldown while no cast has been made for IDLE_DUTY seconds) a ready blow goes on a captain.
	if not kills.is_empty() and (not waiting or d.clock() - float(ctx.memo.get("last_cast", 0.0)) > IDLE_DUTY):
		return _duty(bc, ctx, d, kills)
	return ""


# --- the six types ---

## Ruin: Smite a man of one side (SKY: a bolt from the sky, a blamed harm), Ember another (FIRE: a blamed harm). Both are the other side's work
## as the town sees it: the nearest of the other side stood by. Scatter shown beside the patrol (EARTH, a shame) is the way out of a district
## whose two kinds the captains have half calmed.
static func act_ruin(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	return _play(bc, ctx, ["smite", "ember", "scatter"], [], ["scatter"])


## Death: Death Mark a man (DEATH: he falls with no hand on him, blamed), then Raise the Dead on his body (UNDERWORLD: his side's dead
## fall on the living: an open attack), or Pestilence on another (PLAGUE: he falls ill, blamed). Death Mark is also the captains' duty
## (a captain lost twice is gone for good, and the rest can calm no more).
static func act_death(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	return _play(bc, ctx, ["deathmark", "raise"], ["deathmark"], [], true)


## Veil: Doom (DEATH, a blamed harm), then Blight on a man (PLAGUE: he falls ill and goes home: a blamed harm) or Slumber him (TRANCE: he
## sleeps before the other side, a shame).
static func act_veil(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	return _play(bc, ctx, ["doom", "blight", "slumber"], ["doom"])


## Passage: Hellspark under a man (FIRE, a blamed harm), then a Windfall laid across another (SKY, a blamed harm) or Skylift (VANISHING).
static func act_passage(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	return _play(bc, ctx, ["hellspark", "windfall", "houndgate"], ["windfall", "hellspark"], ["houndgate"], false, true, true)


## Decree: Breath on a man (DEATH, a blamed harm), then Redefine another a criminal (JUDGEMENT: the guard sets on him).
static func act_decree(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	return _play(bc, ctx, ["breath", "redefine"], ["breath"], [], false, true)


## Dominion: Whisper a man to attack the other side (TRANCE, an open attack), then Madness among them (MADNESS).
static func act_dominion(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	return _play(bc, ctx, ["madness", "whisper", "wisp"], ["whisper"], [], false, true)


## The one-power bot's targets (god_t2.act_only): for each district that has not brawled, its patrol's wardens, then its watchmen, then the patrol's
## middle; then the captains. `pool` is the patrol (Bound's second person); `dir` is the way a Windfall runs, across the street at the man.
static func one_power_targets(_bc, ctx: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var d := ctx.d as FeudDirector
	if d == null or d.ledger == null:
		return out
	for i in d.patrols.size():
		if d.ledger.brawled(i):
			continue
		var men := _men(d, i)
		var pool: Array = men.duplicate()
		for side in [FeudDirector.WARDENS, FeudDirector.WATCH]:
			for m in men:
				if d.side_of(m) == side:
					out.append({"at": m.ground_pos, "who": m, "pool": pool, "dir": _along(d, i, m).orthogonal(),
						"what": "a %s of district %d" % ["warden" if side == FeudDirector.WARDENS else "watchman", i]})
		out.append({"at": d.heart(i), "who": null, "pool": pool, "dir": Vector2.ZERO, "what": "the middle of district %d" % i})
	for k in d.captains.size():
		var c := d.captains[k]
		if c != null and _alive(c) and not c.inside:
			out.append({"at": c.ground_pos, "who": c, "pool": [c], "dir": Vector2.ZERO, "what": "a captain"})
	return out


## The numbers the report lines print: each district's grudge, the brawls, the Concord's seconds left, the captains that stand, and the casts.
static func state(_bc, ctx: Dictionary) -> String:
	var d := ctx.d as FeudDirector
	if d == null or d.ledger == null:
		return ""
	var r := d.report()
	var g := PackedStringArray()
	for v in r.grudge:
		g.append("%d" % roundi(v))
	var cap := 0
	for c in d.captains:
		if c != null and _alive(c):
			cap += 1
	var casts := " casts=%d" % int(ctx.memo.casts) if ctx.has("memo") and ctx.memo.has("casts") else ""  # the one-power bot's successful casts
	return "grudge=%s brawls=%d layout=%d concord=%.0f captains=%d%s" % [",".join(g), int(r.brawls), int(r.layout), d.concord_left(), cap, casts]


## With KAK_FEUD_DEBUG: why a move was not made on a man (every 5 s at most).
static func _why(ctx: Dictionary, d: FeudDirector, i: int, key: String, m: Person, why: String) -> void:
	if OS.get_environment("KAK_FEUD_DEBUG") == "" or d.clock() - float(ctx.memo.get("why_at", -9.0)) < 5.0:
		return
	ctx.memo["why_at"] = d.clock()
	print("FEUDDBG t=%.1f no %s on side %d place %d of district %d: %s (mind %s)" % [d.clock(), key, d.side_of(m), _place(d, i, m), i, why, Person.Mind.keys()[m.mind]])


## Prints every sign and banner with KAK_FEUD_DEBUG set (once per run), and each district's grudge as it changes.
static func _debug(ctx: Dictionary, d: FeudDirector) -> void:
	if OS.get_environment("KAK_FEUD_DEBUG") == "":
		return
	if not ctx.memo.has("dbg"):
		ctx.memo["dbg"] = true
		ctx.memo["grudge"] = []
		d.witness_log.event_logged.connect(func(e: Dictionary) -> void:
			var vs := PackedStringArray()
			for v: Variant in e.victims:
				vs.append("%s(d%d s%d)" % [(v as Object).name if is_instance_valid(v) else "?", d.district_of(v as Person), d.side_of(v as Person)])
			print("FEUDDBG t=%.1f sign kind=%s key=%s witnesses=%d victims=%s" % [d.clock(), e.kind, e.key, (e.witnesses as Array).size(), ",".join(vs)]))
		(ctx.rules as Rules).banner.connect(func(text: String) -> void: print("FEUDDBG t=%.1f banner %s" % [d.clock(), text]))
	var now: Array = []
	for i in d.patrols.size():
		now.append("%d%s" % [roundi(d.ledger.grudge(i) / 10.0) * 10, "B" if d.ledger.brawled(i) else ""] + "/" + ",".join(PackedStringArray(d.ledger.kinds(i))))
	if now != ctx.memo.grudge:
		ctx.memo["grudge"] = now
		print("FEUDDBG t=%.1f grudge %s" % [d.clock(), " ".join(PackedStringArray(now))])
