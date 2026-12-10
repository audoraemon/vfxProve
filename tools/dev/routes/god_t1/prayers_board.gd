extends RefCounted
## The scripted player's six policies for the board's First Prayers (Tier 1 rework, design first-prayers.md section 4; PrayersBoardDirector): one act_<type>(bc, ctx) for
## each god type, playing only that type's two Tier 1 powers (GodT1.loadout) at level 1; prayers.gd hands the board night here (`ctx.d is PrayersBoardDirector`).
## The night is four or five of the poor with needs (two or three doubters want a sign, two afraid are kept by a brother; the posts, the poor's quarter and the doubter count vary each night) and two guards at the well's door, so every policy does
## the same three jobs with its own powers, in the order a player would: a SIGN for the doubters that the guards also look at (a wonder near both), the brother of ONE
## afraid taken off him, and a COVER (the guards turned away, or gone) whenever a poor man waits at the door's edge or below. It reads only the director's own
## read-only API (state_of, guard_watching, door_seen, look_left, shepherd_left, guards, doubters, afraid, brothers) and never writes the director.
## Decree's route kills (T1-R11): it reads NoLeaveFx (bound, sealed) to follow its cell with the breath, and takes both guards. state() prints killed=guards/poor.
## A cast never lands on a doubter or on an afraid man (their own wishes), and every policy casts for real at least every 45 s while a need is open.

const GodT1 := preload("res://tools/dev/routes/god_t1.gd")

const Need := PrayersBoardDirector.Need

## A sign is placed this far inside SIGN_R and LOOK_R, so a doubter or a guard who steps still sees it.
const SIGN_MARGIN := 0.5
## How far off a wonder the poor must stand beyond its reach.
const CLEAR := 0.4
## A poor man freed this far ahead of the guards being turned: a walker needs this many seconds (at a walk, WALK_PACE) per unit of the door's distance.
const WALK_PACE := 1.4
## A bolt meant to frighten a brother, not kill him, falls this far from him on the side away from his afraid.
const SCARE_GAP := 1.5
## A cover cast is wanted this many seconds before a poor man arrives at the ring's edge.
const COVER_LEAD := 3.0
## A house burns this far from the shrine's own walls at least (a fire next to the shrine closes it).
const SHRINE_KEEP := 4.5
## A spot for a load or a bolt on open ground keeps this far from every living soul but the guards and the poor (and from them by CLEAR).
const OPEN_KEEP := 1.6
## Skylift's reach at level 1 (the beam takes whoever stands within it).
const SKY_R := 2.5
## Death Mark's limits (the Gaze bears a few seen deaths): marks in a night, seconds between the marks that are for a bystander, and how near a bystander stands.
const DEATH_MARKS := 5
const DEATH_SPACE := 10.0
const BYSTANDER_R := 3.5
## The Gaze a policy lets itself stand at before another seen death.
const BEAR_GAZE := 60.0
## Skylift sets down outside the walls this far from where it takes (it has no range).
const OUT_REACH := 25.0
## Breathing Is Prohibited laid as a wonder keeps this far from every living soul (its circle and a margin; a held crowd by Leaving Is Prohibited harms none).
const LAW_KEEP := 3.0
## A held circle (Leaving Is Prohibited) is laid this far from every living soul at least (it harms none).
const LAW_HELD_KEEP := 0.5
## Decree's amber on the two guards (Leaving Is Prohibited's cell, then Breathing Is Prohibited's air on the same place): its middle may lie this far off the guards' middle; every guard stands at
## least AMBER_INSIDE inside the air's edge. A poor man or brother is kept AMBER_POOR off the cell's edge, a bystander AMBER_ROOM off the air's (none is ever choked); at most AMBER_HELD
## bystanders are held (not choked) in the cell's margin.
const AMBER_SHIFT := 0.8
const AMBER_INSIDE := 0.5
const AMBER_POOR := 0.3
const AMBER_ROOM := 0.4
const AMBER_HELD := 2
## After this many seconds without a clear spot the amber accepts bystanders in the air (never a poor man or a brother): Decree is never kill-free while a guard stands.
const AMBER_PATIENCE := 6.0
## The whisper that sends a brother off takes him this far from his afraid (BROTHER_R is 6).
const BROTHER_AWAY := 8.0
## The spot a whispered doubter stands at: this far from the door, inside the ring.
const RING_SPOT := 2.2


# --- the pieces every type uses ---

## The pool wishes this policy pursues itself (WishPursuit.step skips them).
const WISH_OWN: Array = ["abandoned_soul", "answer_my_prayer", "divine_proof", "shared_devotion"]


static func _d(ctx: Dictionary) -> PrayersBoardDirector:
	return ctx.d as PrayersBoardDirector


static func _t(ctx: Dictionary) -> float:
	return (ctx.rules as Rules).elapsed()


static func _ready(bc, ctx: Dictionary, key: String) -> bool:
	return bc._slot_ready(ctx.rules, ctx.slots, key)


static func _alive(v: Variant) -> bool:
	return MissionDirector._alive(v)


## Casts `key` at `at` (extra for the effect) and notes the second; the cast's words, or "" when the rules refused it.
static func _cast(ctx: Dictionary, key: String, at: Vector2, words: String, extra := {}) -> String:
	if WishPursuit.cast(ctx, ctx.rules, key, at, extra) == null:
		return ""
	ctx.memo["plast"] = _t(ctx)
	return words


# --- the wishes' steps (Wish Rework WR-9; only with ctx.wish_route, else every one of these is off and the policy is as it was) ---

## The wishes' steps, read at every look by wish_prepare() into ctx.memo["wish"]: the afraid man Answer My Prayer marks ("afraid"), the doubter The
## Abandoned Soul names ("doubter"), Divine Proof's pair ("proof"), Shared Devotion's five ("all_five"). Per run, never static.
static func _w(ctx: Dictionary) -> Dictionary:
	var memo = ctx.get("memo")
	if memo == null or not (memo as Dictionary).has("wish"):
		return {"afraid": null, "doubter": null, "proof": false, "all_five": false}
	return (memo as Dictionary)["wish"]


## Reads the night's open First Prayers wishes (ctx.mission.descent().wishes) when the run pursues them; clears them otherwise.
static func wish_prepare(ctx: Dictionary) -> void:
	var w := {"afraid": null, "doubter": null, "proof": false, "all_five": false}
	if ctx.get("memo") != null:
		ctx.memo["wish"] = w
	if not bool(ctx.get("wish_route", false)) or ctx.get("mission") == null or (ctx.mission as Mission).descent() == null:
		return
	for wi in (ctx.mission as Mission).descent().wishes:
		if wi.status != Objective.Status.PENDING or not wi is CandidateWish:
			continue
		match wi.def.id:
			"answer_my_prayer":
				w["afraid"] = (wi as CandidateWish).target
			"abandoned_soul":
				w["doubter"] = (wi as CandidateWish).target
			"divine_proof":
				w["proof"] = true
			"shared_devotion":
				w["all_five"] = true


## The afraid man a wish needs freed even though another is free already: the marked one, or (the five) any that is kept; -1 for none.
static func _wish_free(d: PrayersBoardDirector, ctx: Dictionary) -> int:
	var kept := _kept(d, ctx)
	if kept.is_empty():
		return -1
	var w := _w(ctx)
	if w.all_five or (w.afraid != null and d.afraid[kept[0]] == w.afraid):
		return kept[0]
	return -1


## The doubters still wanting a sign.
static func _unsigned(d: PrayersBoardDirector) -> Array[Person]:
	var out: Array[Person] = []
	for p in d.doubters:
		if _alive(p) and not p.inside and d.state_of(p) == Need.NEED:
			out.append(p)
	return out


## The afraid still kept by a brother who watches him, the nearest the door first (the shortest walk once he is free): their indices.
static func _kept(d: PrayersBoardDirector, ctx: Dictionary) -> Array[int]:
	var marked = _w(ctx).afraid
	var out: Array[int] = []
	for i in d.afraid.size():
		if _alive(d.afraid[i]) and d.state_of(d.afraid[i]) == Need.NEED and i < d.brothers.size() and _alive(d.brothers[i]) and d.brother_watching(i):
			out.append(i)
	out.sort_custom(func(a: int, b: int) -> bool:
		if marked != null and (d.afraid[a] == marked) != (d.afraid[b] == marked):
			return d.afraid[a] == marked  # (a wish) the marked man first
		return d.afraid[a].ground_pos.distance_to(d.door) < d.afraid[b].ground_pos.distance_to(d.door))
	return out


## The afraid to free: one already free, walking or praying counts (nobody more is freed); else the one nearest the door. -1 for none to free.
static func _to_free(d: PrayersBoardDirector, ctx: Dictionary = {}) -> int:
	if not ctx.is_empty() and _t(ctx) < float(ctx.memo.get("free_until", -1.0)):
		return -1  # a free just cast is still taking hold (a mark takes seconds)
	var wished := _wish_free(d, ctx)
	if wished >= 0:
		return wished
	for a in d.afraid:
		if _alive(a) and d.state_of(a) in [Need.READY, Need.WAITING, Need.PRAYING, Need.BELOW, Need.BELIEVER]:
			return -1
	var kept := _kept(d, ctx)
	return kept[0] if not kept.is_empty() else -1


## The cast just made frees an afraid man: nobody more is freed for `hold` seconds.
static func _freeing(ctx: Dictionary, hold: float) -> void:
	ctx.memo["free_until"] = _t(ctx) + hold


## Seconds until the poor man `p` (READY) stands at the ring's edge, at a walk.
static func _eta(d: PrayersBoardDirector, p: Person) -> float:
	return maxf(p.ground_pos.distance_to(d.door) - PrayersBoardDirector.WAIT_R, 0.0) / WALK_PACE


## The door needs its watch broken now: someone waits at the ring's edge or below, or a poor man is a few seconds from it, and a guard still sees the door.
static func _cover_wanted(d: PrayersBoardDirector) -> bool:
	if not d.door_seen():
		return false
	for p in d.candidates():
		if not _alive(p):
			continue
		match d.state_of(p):
			Need.WAITING, Need.BELOW:
				return true  # (a man below is inside: counted before the inside test)
			Need.READY:
				if not p.inside and _eta(d, p) <= COVER_LEAD:
					return true
	return false


## How many of the guards look at a wonder at `v`, and how many of the unsigned doubters see it untouched by a cast of `key`; -1 for a spot that touches a poor man
## or a brother. Higher is better: both doubters count most.
static func _spot_score(ctx: Dictionary, d: PrayersBoardDirector, key: String, v: Vector2) -> float:
	var score := 0.0
	for p in d.grieving:
		if _alive(p) and not p.inside and d.reaches(key, v, p.ground_pos):
			return -1.0
	for b in d.brothers:
		if _alive(b) and d.reaches(key, v, b.ground_pos) and key in ["smite", "windfall", "breath"]:
			return -1.0
	var w := _w(ctx)
	var seen := 0
	for p in _unsigned(d):
		if v.distance_to(p.ground_pos) <= PrayersBoardDirector.SIGN_R - SIGN_MARGIN:
			score += 10.0 + (4.0 if p == w.doubter else 0.0)
			seen += 1
	if w.proof and seen < mini(2, _unsigned(d).size()):
		return -1.0  # (Divine Proof) never a wonder for one doubter alone
	for g in d.guards:
		if _alive(g) and v.distance_to(g.ground_pos) <= PrayersBoardDirector.LOOK_R - SIGN_MARGIN:
			score += 6.0
	return score - 0.01 * v.distance_to(d.door)


## The best of `spots` for a wonder of `key` (see _spot_score); INF when none turns both guards or none helps at all. `need_guards` demands both guards.
static func _best_spot(ctx: Dictionary, d: PrayersBoardDirector, key: String, spots: Array[Vector2], need_guards: bool) -> Vector2:
	var best := Vector2.INF
	var best_score := 0.0
	var alive_guards := 0
	for g in d.guards:
		alive_guards += 1 if _alive(g) else 0
	for v in spots:
		var s := _spot_score(ctx, d, key, v)
		if s < 0.0:
			continue
		if need_guards:
			var looking := 0
			for g in d.guards:
				looking += 1 if _alive(g) and v.distance_to(g.ground_pos) <= PrayersBoardDirector.LOOK_R - SIGN_MARGIN else 0
			if looking < alive_guards:
				continue
		if s > best_score:
			best = v
			best_score = s
	return best


## The buildings near the door a wonder may be cast on (not the shrine, not destroyed, `burnable` ones for fire): their centres, with the structure.
static func _houses(ctx: Dictionary, burnable: bool) -> Array[Structure]:
	var d := _d(ctx)
	var out: Array[Structure] = []
	for s in (ctx.crowd._env as EnvironmentField).near(d.door, PrayersBoardDirector.LOOK_R + PrayersBoardDirector.SIGN_R):
		if not is_instance_valid(s) or s.destroyed or s == d.house or s.role == &"decor":
			continue
		if burnable and (not FireManager.burns(s) or ctx.crowd.fires.is_burning(s)):
			continue
		if d.house != null and s.center().distance_to(d.house.center()) < SHRINE_KEEP and burnable:
			continue
		if burnable and s.center().distance_to(d.door) < 4.0:
			continue
		out.append(s)
	return out


static func _centres(houses: Array[Structure]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for s in houses:
		out.append(s.center())
	return out


## Open walkable ground round the door (every 15 degrees, at 2.5 to 6 out in half units) where nobody stands within `keep` (the poor and the guards included).
static func _open_ground(ctx: Dictionary, keep := OPEN_KEEP) -> Array[Vector2]:
	var d := _d(ctx)
	var out: Array[Vector2] = []
	var grid: WalkGrid = ctx.crowd._grid
	for step in 8:
		var r := 2.5 + 0.5 * float(step)
		for a in 24:
			var v := d.door + Vector2.RIGHT.rotated(TAU * float(a) / 24.0) * r
			if grid != null and not grid.walkable(v):
				continue
			var free := true
			for group: Array[Person] in [ctx.crowd.citizens, ctx.crowd.soldiers]:
				for o in group:
					if is_instance_valid(o) and o.is_alive() and not o.inside and o.ground_pos.distance_to(v) < keep:
						free = false
			if free:
				out.append(v)
	return out


## The building a quiet wonder of `key` (blight, ember) is cast on, for the sign and the guards' look: its centre, or INF.
static func _house_wonder(ctx: Dictionary, key: String, need_guards: bool) -> Vector2:
	var d := _d(ctx)
	var spots := _centres(_houses(ctx, key == "ember"))
	if key == "blight":  # Blight is refused where it would rot nothing (no building with a use, no person in reach)
		spots = spots.filter(func(v: Vector2) -> bool: return BlightFx.refusal(ctx.rules, v) == "")
	var best := _best_spot(ctx, d, key, spots, need_guards)
	if best == Vector2.INF and need_guards:
		best = _best_spot(ctx, d, key, spots, false)
	return best


## Where a bolt for the guards' look and the doubters' sign falls: a house (it hurts one) or open ground near the door; INF for none.
static func _bolt_wonder(ctx: Dictionary, need_guards: bool) -> Vector2:
	var d := _d(ctx)
	var spots := _centres(_houses(ctx, false))
	spots.append_array(_open_ground(ctx))
	var best := _best_spot(ctx, d, "smite", spots, need_guards)
	if best == Vector2.INF and need_guards:
		best = _best_spot(ctx, d, "smite", spots, false)
	return best


## The spot a bolt frightens the brother of afraid `i` from, without killing him and well off his afraid: SCARE_GAP behind him from his afraid.
static func _scare_spot(d: PrayersBoardDirector, i: int) -> Vector2:
	var b := d.brothers[i]
	var away := (b.ground_pos - d.afraid[i].ground_pos).normalized()
	return b.ground_pos + away * SCARE_GAP


## The person to take for a death in the sight of the doubters and the guards: alive, out of doors, none of the night's own, standing within BYSTANDER_R of the unsigned doubters
## and the guards (his body lies where he slows to a stop, so near them); the one who stands among most of them, then nearest the door. Null for none.
static func _bystander(ctx: Dictionary) -> Person:
	var d := _d(ctx)
	var best: Person = null
	var best_score := 0.0
	var unsigned := _unsigned(d)
	var guards: Array[Person] = []
	for g in d.guards:
		if _alive(g):
			guards.append(g)
	for group: Array[Person] in [ctx.crowd.citizens, ctx.crowd.soldiers]:
		for p in group:
			if not is_instance_valid(p) or not p.is_alive() or p.inside or d.guards.has(p) or d.brothers.has(p) or d.grieving.has(p) or p.statuses.has(&"frail"):
				continue
			var near_poor := false
			for q in d.grieving:
				near_poor = near_poor or (_alive(q) and not q.inside and q.ground_pos.distance_to(p.ground_pos) < 1.2)
			if near_poor:
				continue
			# an unsigned doubter who sees the death counts far above a guard (a death no doubter sees is only a look)
			var score := 0.0
			for w in unsigned:
				score += 10.0 if w.ground_pos.distance_to(p.ground_pos) <= BYSTANDER_R else 0.0
			for w in guards:
				score += 1.0 if w.ground_pos.distance_to(p.ground_pos) <= BYSTANDER_R else 0.0
			if score > best_score or (score == best_score and best != null and score > 0.0 and p.ground_pos.distance_to(d.door) < best.ground_pos.distance_to(d.door)):
				best = p
				best_score = score
	return best


## A whisper's end spot for a person: `reach` from `p` toward `toward`, on walkable ground; INF for none.
static func _spot_toward(ctx: Dictionary, p: Person, toward: Vector2, reach: float) -> Vector2:
	var d := _d(ctx)
	var base := (toward - p.ground_pos).normalized()
	for k in 7:
		var turn := (float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0)) * TAU / 12.0
		var v := d.walkable(p.ground_pos + base.rotated(turn) * reach)
		if v != Vector2.INF and v.distance_to(p.ground_pos) > reach * 0.5:
			return v
	return Vector2.INF


## The numbers a report line prints.
static func state(_bc, ctx: Dictionary) -> String:
	var d := _d(ctx)
	if d == null:
		return ""
	var poor := PackedStringArray()
	for p in d.candidates():
		poor.append("%s:%s" % ["D" if d.doubters.has(p) else "A", PrayersBoardDirector.Need.keys()[d.state_of(p)].substr(0, 4)])
	var guards := PackedStringArray()
	for g in d.guards:
		guards.append("%s%s" % ["w" if d.guard_watching(g) else "-", "%.0f" % d.look_left(g) if d.look_left(g) > 0.0 else ""] if _alive(g) else "x")
	var killed_g := 0
	for g in d.guards:
		killed_g += 0 if _alive(g) else 1
	var killed_p := 0
	for p in d.grieving + d.brothers:
		killed_p += 0 if _alive(p) else 1
	return "killed=%d/%d layout=[%s|%s|%d doubters] poor=[%s] guards=[%s] door=%s believers=%d gaze=%d reports=%d" % [killed_g, killed_p, d.post_layout, d.poor_quarter, d.doubter_count, ",".join(poor),
		",".join(guards), "seen" if d.door_seen() else "clear", d.believers.size(), roundi(d.gaze.value), d.reports_started]


# --- Ruin: Ember and Smite ---

## Ember on a house by the well is the sign and the cover (the fire keeps the guards turned while it burns); Smite beside a brother frightens him off his afraid (no kill), and
## cools in time to be a second sign or cover. A fire is lit again whenever a poor man waits and the last one is out.
static func act_ruin(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	var d := _d(ctx)
	wish_prepare(ctx)
	if _ready(bc, ctx, "ember") and (not _unsigned(d).is_empty() or _cover_wanted(d)):
		var at := _house_wonder(ctx, "ember", true)
		if at != Vector2.INF:
			return _cast(ctx, "ember", at, "ember a house by the well (%.1f off the door): a sign, and the guards turn to the fire" % at.distance_to(d.door))
	var i := _to_free(d, ctx)
	if i >= 0 and _ready(bc, ctx, "smite"):
		return _cast(ctx, "smite", _scare_spot(d, i), "smite beside the brother of afraid %d: he runs, the afraid is free" % i)
	if _ready(bc, ctx, "smite") and (not _unsigned(d).is_empty() or _cover_wanted(d)):
		var at := _bolt_wonder(ctx, true)
		if at != Vector2.INF:
			return _cast(ctx, "smite", at, "smite by the well (%.1f off the door): a wonder the guards turn to" % at.distance_to(d.door))
	return ""


# --- Veil: Blight (and Silent Doom, kept in hand) ---

## Blight a house by the well: a sign for both doubters, and both guards look; Blight the brother (ill, he goes home, the afraid is free); again on a house each time a poor man
## waits or comes up.
static func act_veil(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	var d := _d(ctx)
	wish_prepare(ctx)
	if not _ready(bc, ctx, "blight"):
		return ""
	if not _unsigned(d).is_empty():
		var at := _house_wonder(ctx, "blight", true)
		if at != Vector2.INF:
			return _cast(ctx, "blight", at, "blight a house by the well (%.1f off the door): a sign, and the guards look" % at.distance_to(d.door))
	var i := _to_free(d, ctx)
	if i >= 0:
		return _cast(ctx, "blight", d.brothers[i].ground_pos, "blight the brother of afraid %d: he goes home sick, the afraid is free" % i)
	if _cover_wanted(d):
		var at := _house_wonder(ctx, "blight", true)
		if at != Vector2.INF:
			return _cast(ctx, "blight", at, "blight a house by the well (%.1f off the door): the guards look away" % at.distance_to(d.door))
	return ""


# --- Death: Death Mark and Raise the Dead ---

## Death Mark the brother (the body frees the afraid); Death Mark a bystander who stands among the doubters and the guards (his death is the sign and the look: a seen death
## costs the Gaze, so at most DEATH_MARKS in a night and DEATH_SPACE seconds apart); a spirit raised at a body by the guards frightens them off the watch.
static func act_death(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	var d := _d(ctx)
	wish_prepare(ctx)
	var mark := _ready(bc, ctx, "deathmark")
	var i := _to_free(d, ctx)
	if mark and i >= 0:
		ctx.memo["marks"] = int(ctx.memo.get("marks", 0)) + 1
		_freeing(ctx, DeathMarkFx.MARK_TIME + 2.0)
		return _cast(ctx, "deathmark", d.brothers[i].ground_pos, "death mark the brother of afraid %d: he dies, the afraid is free" % i)
	var sign := not _unsigned(d).is_empty()
	var cover := _cover_wanted(d)
	if not (sign or cover or _walk_watched(d)):
		return ""
	if cover and _ready(bc, ctx, "raise") and (ctx.rules as Rules).live_fx("raise") == null:
		var body: Vector2 = GodT1.body_near(ctx.crowd, d.door, PrayersBoardDirector.LOOK_R - 1.0, true)
		for q in d.candidates():  # a spirit frightens everyone within its reach: never a poor man
			if body != Vector2.INF and _alive(q) and not q.inside and q.ground_pos.distance_to(body) <= RaiseTheDeadFx.FRIGHT_R + CLEAR:
				body = Vector2.INF
		if body != Vector2.INF:
			return _cast(ctx, "raise", body, "raise a spirit at a body by the well: the guards run from it", {"mode": "spirit"})
	var spaced := _t(ctx) - float(ctx.memo.get("mark_at", -99.0)) >= DEATH_SPACE
	if mark and spaced and int(ctx.memo.get("marks", 0)) < DEATH_MARKS and d.gaze.value + GazeMeter.SEEN_DEATH * 2.0 <= BEAR_GAZE:
		var who := _bystander(ctx)
		if who != null:
			ctx.memo["marks"] = int(ctx.memo.get("marks", 0)) + 1
			ctx.memo["mark_at"] = _t(ctx)
			return _cast(ctx, "deathmark", who.ground_pos, "death mark a bystander among the doubters and the guards (%.1f off the door): his death is the sign and the look" % who.ground_pos.distance_to(d.door))
	return ""


## A poor man is on his way (READY, out of doors) and a guard sees the door: a death by the guards now turns them before he gets there (a mark takes seconds).
static func _walk_watched(d: PrayersBoardDirector) -> bool:
	if not d.door_seen():
		return false
	for p in d.candidates():
		if _alive(p) and not p.inside and d.state_of(p) == Need.READY:
			return true
	return false


# --- Passage: Windfall and Skylift ---

## Windfall of goods by the well (a sign, and the guards go to the heap); Skylift a brother out of the walls (the afraid is free); Skylift both guards out of the walls (they stand 2.8
## apart: one beam at the door's middle takes both).
static func act_passage(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	var d := _d(ctx)
	wish_prepare(ctx)
	if _ready(bc, ctx, "skylift") and _guards_left(d) > 0:
		var mid := Vector2.ZERO
		var n := 0
		for g in d.guards:
			if _alive(g) and not g.inside and not Walls.outside(g.ground_pos):
				mid += g.ground_pos
				n += 1
		if n > 0:
			mid /= float(n)
			var to := GodT1.outside_spot(bc, ctx, mid, OUT_REACH)
			if to != Vector2.INF and not _spare_near(d, mid, SKY_R):
				return _cast(ctx, "skylift", mid, "skylift the guards out of the walls (%d of them)" % n, {"to": to})
	if _ready(bc, ctx, "windfall") and (not _unsigned(d).is_empty() or (_cover_wanted(d) and _guards_left(d) > 0)):
		var at := _heap_spot(ctx)
		if at != Vector2.INF:
			var dir := (d.door - at).normalized().orthogonal()
			return _cast(ctx, "windfall", at, "windfall of goods by the well (%.1f off the door): a sign, and the guards go to the heap" % at.distance_to(d.door), {"dir": dir, "mode": "goods"})
	var i := _to_free(d, ctx)
	if i >= 0 and _ready(bc, ctx, "skylift"):
		_freeing(ctx, 5.0)
		var did := GodT1.lift_out(bc, ctx, d.brothers[i], func(from: Vector2) -> Vector2: return GodT1.outside_spot(bc, ctx, from, OUT_REACH))
		if did != "":
			ctx.memo["plast"] = _t(ctx)
			return "skylift the brother of afraid %d out of the walls %s" % [i, did]
	return ""


## The guards still on the map inside the walls.
static func _guards_left(d: PrayersBoardDirector) -> int:
	var n := 0
	for g in d.guards:
		n += 1 if _alive(g) and not g.inside and not Walls.outside(g.ground_pos) and not d.is_leaving(g) else 0
	return n


## A poor man or a brother stands within `reach` of `at` (a beam that takes him is no help).
static func _spare_near(d: PrayersBoardDirector, at: Vector2, reach: float) -> bool:
	for p in d.grieving:
		if _alive(p) and not p.inside and p.ground_pos.distance_to(at) <= reach + 0.3:
			return true
	for b in d.brothers:
		if _alive(b) and b.ground_pos.distance_to(at) <= reach + 0.3:
			return true
	return false


## A place for the load of goods: open ground within the doubters' and the guards' sight, its way (3.6 long, across the door's line) clear of the poor.
static func _heap_spot(ctx: Dictionary) -> Vector2:
	var d := _d(ctx)
	var spots := _open_ground(ctx)
	var keep: Array[Vector2] = []
	for v in spots:
		var ok := true
		for p in d.grieving:
			ok = ok and (not _alive(p) or p.inside or v.distance_to(p.ground_pos) >= 3.0)
		for g in d.guards:
			ok = ok and (not _alive(g) or v.distance_to(g.ground_pos) >= 2.4)
		if ok:
			keep.append(v)
	var best := _best_spot(ctx, d, "windfall", keep, true)
	if best == Vector2.INF:
		best = _best_spot(ctx, d, "windfall", keep, false)
	return best


# --- Decree: Leaving and Breathing Is Prohibited ---

## The spots a law of `key` may be laid on: Breathing Is Prohibited (it can kill) only where nobody stands within LAW_KEEP; Leaving Is Prohibited (a circle that holds, harms none) within a
## step of anyone but the poor (the street round the door is full), widened with the middle of the guards and each guard's own ground so some spot always reaches both.
static func _law_spots(ctx: Dictionary, key: String) -> Array[Vector2]:
	if key == "breath":
		return _open_ground(ctx, LAW_KEEP)
	var d := _d(ctx)
	var out := _open_ground(ctx, LAW_HELD_KEEP)
	var grid: WalkGrid = ctx.crowd._grid
	var mid := Vector2.ZERO
	var n := 0
	for g in d.guards:
		if _alive(g):
			mid += g.ground_pos
			n += 1
			if grid == null or grid.walkable(g.ground_pos):
				out.append(g.ground_pos)
	if n > 0:
		mid /= float(n)
		if grid == null or grid.walkable(mid):
			out.append(mid)
	return out


## Decree's route needs a death (T1-R11, P-T6-D). Leaving Is Prohibited laid over both guards where they stand, then Breathing Is Prohibited on the same place: held where they cannot run, they
## choke in CHOKE seconds and both die. The deaths are the sign (each doubter within SIGN_R of the bodies is answered) and the look, and the door is unseen for good, so the doubters (who wait
## outside the air until it lifts) go in, pray, and come up unseen. The amber is laid only where no poor man, brother or bystander stands in it (_amber_spot): the door's quiet ring has cleared the
## street there by the first seconds. The afraid are freed only while the doubters and the afraid already free cannot make three: Breathing Is Prohibited laid beside a brother, away from his
## afraid, frightens him off (he runs from the air, alive). A doubter the deaths did not reach is answered by a law on empty ground.
static func act_decree(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	var d := _d(ctx)
	wish_prepare(ctx)
	var follow := _amber_follow(bc, ctx)
	if follow != "" or ctx.memo.has("amber1"):
		return follow
	var posted := _posted_guards(d)
	if not posted.is_empty():
		if not ctx.memo.has("amber_wait"):
			ctx.memo["amber_wait"] = _t(ctx)
		var spot := _amber_spot(ctx, posted, _t(ctx) - float(ctx.memo.amber_wait) >= AMBER_PATIENCE)
		if spot == Vector2.INF or not _ready(bc, ctx, "noleave") or float(bc._slot_wait(ctx.rules, ctx.slots, "breath")) > NoLeaveFx.T_SEAL:
			return ""
		var fx := (ctx.rules as Rules).cast(int(ctx.slots.noleave), spot) as NoLeaveFx
		if fx == null:
			return ""
		ctx.memo["amber1"] = {"fx": fx, "who": posted.duplicate(), "at": spot}
		ctx.memo["plast"] = _t(ctx)
		return "leaving is prohibited over the %d guards at the door (%.1f off its middle): the breath follows" % [posted.size(), spot.distance_to(d.door)]
	var sign := not _unsigned(d).is_empty()
	var i := _to_free_more(d, ctx)
	if i >= 0 and _ready(bc, ctx, "breath"):
		var b := d.brothers[i]
		var away := (b.ground_pos - d.afraid[i].ground_pos).normalized()
		_freeing(ctx, 4.0)
		var spot := b.ground_pos + away * 0.8
		if _w(ctx).afraid != null or _w(ctx).all_five:
			var aside := _breath_aside(d, i)  # (a wish) the freed man must not walk through the air to the door
			if aside != Vector2.INF:
				spot = aside
		return _cast(ctx, "breath", spot, "breathing is prohibited on the brother of afraid %d, away from his afraid: he runs from the air" % i)
	if not sign:
		return ""
	for key: String in ["noleave", "breath"]:
		if not _ready(bc, ctx, key) or (key == "breath" and i >= 0):
			continue
		var at := _best_spot(ctx, d, key, _law_spots(ctx, key), false)
		if at != Vector2.INF:
			var words := "leaving is prohibited on empty ground (%.1f off the door): a sign for the doubter the deaths did not reach" if key == "noleave" else "breathing is prohibited on empty ground (%.1f off the door): a sign for the doubter the deaths did not reach"
			return _cast(ctx, key, at, words % at.distance_to(d.door))
	return ""


## The breath that follows the cell laid over the guards (ctx.memo.amber1): once it has sealed and holds one of them, Breathing Is Prohibited on its place. What was cast ("" for nothing); the cell is
## forgotten once the breath is cast, or when it has lifted or holds none AMBER_JOIN after its seal.
static func _amber_follow(bc, ctx: Dictionary) -> String:
	var amber: Dictionary = ctx.memo.get("amber1", {})
	if amber.is_empty():
		return ""
	var fx: NoLeaveFx = null
	if is_instance_valid(amber.fx):
		fx = amber.fx as NoLeaveFx
	if fx == null or fx.finished or (fx.t >= NoLeaveFx.T_SEAL and not fx.sealed):
		ctx.memo.erase("amber1")
		return ""
	if not fx.sealed:
		return ""
	var held := 0
	for g: Variant in amber.who:
		held += 1 if _alive(g) and fx.bound.has(g) else 0
	if held == 0:
		if fx.t - NoLeaveFx.T_SEAL < GodT1.AMBER_JOIN:
			return ""
		ctx.memo.erase("amber1")
		return ""
	if not _ready(bc, ctx, "breath"):
		return ""
	var at: Vector2 = amber.at
	ctx.memo.erase("amber1")
	return _cast(ctx, "breath", at, "breathing is prohibited in the amber, on %d guards held there" % held)


## The guards still at the door: alive, out of doors, inside the walls.
static func _posted_guards(d: PrayersBoardDirector) -> Array[Person]:
	var out: Array[Person] = []
	for g in d.guards:
		if _alive(g) and not g.inside and not Walls.outside(g.ground_pos) and not d.is_leaving(g):
			out.append(g)
	return out


## A spot for the air that frightens the brother of afraid `i` (the brother stands within 2.3 of it, inside the air) with the afraid and his way to the door as far outside it as it allows (the way may only graze it); INF for none.
static func _breath_aside(d: PrayersBoardDirector, i: int) -> Vector2:
	var b := d.brothers[i].ground_pos
	var a := d.afraid[i].ground_pos
	var best := Vector2.INF
	var best_gap := -INF
	for k in 24:
		var c := b + Vector2.from_angle(TAU * float(k) / 24.0) * 2.3
		var way := c.distance_to(Geometry2D.get_closest_point_to_segment(c, a, d.door))
		var gap := minf(way - BreathFx.RADIUS, c.distance_to(a) - (BreathFx.RADIUS + 0.6))
		if gap > best_gap and gap > -0.6:
			best = c
			best_gap = gap
	return best


## The afraid to free for Decree: while the doubters not lost and the afraid already free (walking, praying, up) cannot make three, the afraid kept nearest the door; -1 for none, or while a free
## just cast is still taking hold.
static func _to_free_more(d: PrayersBoardDirector, ctx: Dictionary) -> int:
	if _t(ctx) < float(ctx.memo.get("free_until", -1.0)):
		return -1
	var wished := _wish_free(d, ctx)
	if wished >= 0:
		return wished
	var able := 0
	for p in d.doubters:
		able += 0 if d.state_of(p) == Need.LOST else 1
	for a in d.afraid:
		able += 1 if _alive(a) and d.state_of(a) in [Need.READY, Need.WAITING, Need.PRAYING, Need.BELOW, Need.BELIEVER] else 0
	if able >= d.need:
		return -1
	var kept := _kept(d, ctx)
	return kept[0] if not kept.is_empty() else -1


## Where the amber is laid over `who` (the guards): their middle or a step off it (AMBER_SHIFT), where every guard stands well inside the air and the cell, no poor man or brother stands in
## either, no bystander is in the air and at most AMBER_HELD are held in the cell's margin. Fewest held, then nearest their middle; INF for none. Only reads.
static func _amber_spot(ctx: Dictionary, who: Array[Person], loose := false) -> Vector2:
	var d := _d(ctx)
	var crowd: Crowd = ctx.crowd
	var mid := Vector2.ZERO
	for g in who:
		mid += g.ground_pos
	mid /= float(who.size())
	var best := Vector2.INF
	var best_key := Vector2(INF, INF)
	var tries: Array[Vector2] = [mid]
	for r: float in [AMBER_SHIFT * 0.5, AMBER_SHIFT]:
		for k in 12:
			tries.append(mid + Vector2.from_angle(TAU * float(k) / 12.0) * r)
	for c in tries:
		var ok := true
		for g in who:
			ok = ok and g.ground_pos.distance_to(c) <= BreathFx.RADIUS - AMBER_INSIDE
		if not ok:
			continue
		var held := 0
		for group: Array[Person] in [crowd.citizens, crowd.soldiers]:
			for o in group:
				if not is_instance_valid(o) or not o.is_alive() or o.inside or who.has(o):
					continue
				var mine := d.grieving.has(o) or d.brothers.has(o) or d.guards.has(o)
				var gap := o.ground_pos.distance_to(c)
				if gap <= NoLeaveFx.RADIUS + (AMBER_POOR if mine else AMBER_ROOM):
					held += 1
					ok = ok and not mine
				if gap <= BreathFx.RADIUS + (AMBER_POOR if mine else AMBER_ROOM) and (mine or not loose):
					ok = false
		var key := Vector2(float(held), c.distance_to(mid))
		if ok and (held <= AMBER_HELD or loose) and (key.x < best_key.x or (key.x == best_key.x and key.y < best_key.y)):
			best = c
			best_key = key
	return best


# --- Dominion: Discord and Mind Whisper ---

## A walkable spot inside the door's ring (RING_R) for doubter `p`: on his side of the door first, then turned either way, nearer the door in steps; INF for none.
static func _ring_spot(d: PrayersBoardDirector, p: Person) -> Vector2:
	var base := (p.ground_pos - d.door).normalized()
	for r in [RING_SPOT, 1.9, 2.5]:
		for k in 9:
			var turn := (float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0)) * TAU / 16.0
			var v := d.walkable(d.door + base.rotated(turn) * r)
			if v != Vector2.INF and v.distance_to(d.door) <= PrayersBoardDirector.RING_R - 0.1:
				return v
	return Vector2.INF


## Discord a guard at his post (confused there he forgets the watch for the night); Mind Whisper a doubter into the door's ring (a sign by hand), a brother away from his afraid
## (he is free); Discord the second guard, and the door stands clear.
static func act_dominion(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	var d := _d(ctx)
	wish_prepare(ctx)
	if _ready(bc, ctx, "discord"):
		for g in d.guards:
			if _alive(g) and not d.dreamt(g) and not g.inside and not Walls.outside(g.ground_pos) and g.ground_pos.distance_to(d.post_of(g)) <= PrayersBoardDirector.POST_R:
				if not _spare_near(d, g.ground_pos, 1.2 + 0.4):
					return _cast(ctx, "discord", g.ground_pos, "discord a guard at his post: he forgets the watch")
	if _ready(bc, ctx, "whisper"):
		# the brothers first, while a guard still watches (each whispered off, his afraid walks to the door's edge and waits); a doubter only while no guard sees the door
		for i in _kept(d, ctx):
			var b := d.brothers[i]
			var to := _spot_toward(ctx, b, b.ground_pos + (b.ground_pos - d.afraid[i].ground_pos), BROTHER_AWAY)
			if to != Vector2.INF and not b.shaken() and not b.held_by_god():
				return _cast(ctx, "whisper", b.ground_pos, "whisper the brother of afraid %d away from him" % i, {"target": b, "to": to})
		if not d.door_seen():
			for p in _unsigned(d):
				if p.mind != Person.Mind.WHISPERED and not p.held_by_god():
					var at := _ring_spot(d, p)
					if at != Vector2.INF:
						return _cast(ctx, "whisper", p.ground_pos, "whisper a doubter into the door's ring (%.1f off the door)" % at.distance_to(d.door), {"target": p, "to": at})
	return ""
