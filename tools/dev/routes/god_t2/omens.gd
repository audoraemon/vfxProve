extends RefCounted
## The scripted player's per-type policies for The Three Omens (Tier 2 gate, spec 4.3 and 5.1): one act_<type>(bc, ctx) for each god type,
## playing only that type's Tier 1 + Tier 2 powers (GodTree.keys_for(type, 2)); behaviour_check --god=<type>:2 plays them through _scripted().
## `bc` is the behaviour_check script, ctx = {rules, slots, d (the OmensDirector), crowd, memo, mission}.
##
## Every policy plays the rule as a player reads it off the tags. A sign counts only where no free priest can explain it, so a crowd's
## priests (one, or two once the bell has tolled) are dealt with first -- "taken". A sign that takes the last of them is itself the crowd's
## sign (a death, a sleep, a lift, a lure: he cannot explain what was done to him); a taking of a kind another crowd holds only clears the
## way, and the crowd is then "shown" a kind nobody holds while its priest is down (before the replacement walks in from the Temple). A natural
## kind (SKY, EARTH, FIRE) counts only as the second of a pair: an opening sign of another kind within 30 s. A shown sign is aimed where at
## least five of the crowd will see it (crowd.witnesses_of(), the WitnessLog's own sight) and none of them is in its blow.
## KAK_OMENS_DEBUG=1 in the environment prints every sign the WitnessLog logs (its witnesses per crowd), every banner, and each crowd's
## priests in the report lines.

const GodT1 := preload("res://tools/dev/routes/god_t1.gd")

## The types whose policy is written.
const FILLED := ["ruin", "death", "veil", "passage", "decree", "dominion"]

## A natural sign closes a pair only within OmensLedger.PAIR_SECONDS of its opener: the closer is cast while the opener is younger than this
## (its own landing comes a moment after the cast).
const PAIR_ROOM := 24.0
## A shown sign wants this many of the crowd to see it (OmensLedger.NEED_WITNESSES and one to spare).
const SEE_MORE := 5
## How far out from the crowd's middle a loud blow shown to it is tried (its blow must not reach them; its REACH must).
const SHOW_RINGS := [0.0, 1.5, 2.5, 3.5, 4.5, 5.5]
## A blow's room: nobody of the crowd within its radius and this.
const BLOW_ROOM := 0.4


# --- shared reads ---

## The pool wishes this policy pursues itself (WishPursuit.step skips them).
const WISH_OWN: Array = []


static func _dir(ctx: Dictionary) -> OmensDirector:
	return ctx.d as OmensDirector


## The crowds not yet believing, in index order.
static func _open(d: OmensDirector) -> Array[int]:
	var out: Array[int] = []
	for i in d.crowds.size():
		if d.ledger.kind_of(i) == &"":
			out.append(i)
	return out


## Some crowd believes `kind` already.
static func _held(d: OmensDirector, kind: StringName) -> bool:
	for i in d.crowds.size():
		if d.ledger.kind_of(i) == kind:
			return true
	return false


## Crowd `i`'s priests standing their ground (alive, out of doors, awake, his own man, inside his circle: the director's _on_guard()).
static func _guards(d: OmensDirector, i: int) -> Array[Person]:
	var out: Array[Person] = []
	for v: Variant in d.priests[i]:
		if d.on_guard(v, i):
			out.append(v as Person)
	return out


## Crowd `i`'s living members out of doors within `r` of `at`.
static func _members_near(d: OmensDirector, i: int, at: Vector2, r: float) -> Array[Person]:
	var out: Array[Person] = []
	for v: Variant in d.crowds[i]:
		if MissionDirector._alive(v) and not (v as Person).inside and (v as Person).ground_pos.distance_to(at) <= r:
			out.append(v as Person)
	return out


## The middle of crowd `i`'s people standing within its circle (its spot when none stands there).
static func _middle(d: OmensDirector, i: int) -> Vector2:
	var near := _members_near(d, i, d.spots[i], OmensDirector.CIRCLE)
	if near.is_empty():
		return d.spots[i]
	var mid := Vector2.ZERO
	for p in near:
		mid += p.ground_pos
	return mid / float(near.size())


## How long Redefine may stand ready with no soldier near its priest before the policy names him anyway, seconds.
const WAIT_GUARD := 4.0


static func _ready(bc, ctx: Dictionary, key: String) -> bool:
	return bc._slot_ready(ctx.rules, ctx.slots, key)


static func _wait(bc, ctx: Dictionary, key: String) -> float:
	return float(bc._slot_wait(ctx.rules, ctx.slots, key))


## Casts `key` at `at`: true when the Rules took it.
static func _cast(ctx: Dictionary, key: String, at: Vector2, extra := {}) -> bool:
	return WishPursuit.cast(ctx, ctx.rules, key, at, extra) != null


## Crowd `i`'s open pair: the opener the ledger holds for it, {} for none (or one too old to close now).
static func _opener(d: OmensDirector, i: int) -> Dictionary:
	var op: Dictionary = d.ledger.opener(i)
	if op.is_empty() or d.clock() - float(op.time) > PAIR_ROOM:
		return {}
	return op


## A sign of `kind` would make crowd `i` believe now, its priest away: unheld, and natural only with an opener of another kind open.
static func _would_believe(d: OmensDirector, i: int, kind: StringName) -> bool:
	if kind == &"" or _held(d, kind):
		return false
	if not SignKinds.natural(kind):
		return true
	var op := _opener(d, i)
	return not op.is_empty() and StringName(op.kind) != kind


## How many of crowd `i` would see a sign of `key` at `at` (the WitnessLog's sight: a quiet power's QUIET_SIGN_SIGHT, a loud one's REACH).
static func _seers(ctx: Dictionary, d: OmensDirector, i: int, key: String, at: Vector2) -> int:
	var sight := Suspicion.QUIET_SIGN_SIGHT if PowerBook.is_quiet(key) else float((PowerBook.REACH.get(key, PowerBook.REACH_DEFAULT) as Array)[0])
	var points: Array[Vector2] = [at]
	var n := 0
	for w in (ctx.crowd as Crowd).witnesses_of(points, sight):
		if (d.crowds[i] as Array).has(w):
			n += 1
	return n


## The living people out of doors (any) within `r` of `at`, `but` apart.
static func _anyone_near(crowd: Crowd, at: Vector2, r: float, but: Array = []) -> Array[Person]:
	var out: Array[Person] = []
	for group: Array[Person] in [crowd.citizens, crowd.soldiers]:
		for p in group:
			if is_instance_valid(p) and p.is_alive() and not p.inside and not but.has(p) and p.ground_pos.distance_to(at) <= r:
				out.append(p)
	return out


## An aim within `reach` of the middle of `who` whose circle of `radius` takes every one of `who` and nobody else; Vector2.INF for none.
static func _aim_only(crowd: Crowd, who: Array[Person], radius: float, reach: float) -> Vector2:
	if who.is_empty():
		return Vector2.INF
	var mid := Vector2.ZERO
	for p in who:
		mid += p.ground_pos
	mid /= float(who.size())
	var tries: Array[Vector2] = [mid]
	for rad: float in [reach * 0.35, reach * 0.7, reach]:
		for k in 16:
			tries.append(mid + Vector2.from_angle(TAU * float(k) / 16.0) * rad)
	for aim in tries:
		var all_in := true
		for p in who:
			all_in = all_in and aim.distance_to(p.ground_pos) <= radius - 0.05
		if all_in and _anyone_near(crowd, aim, radius + 0.02, who).is_empty():
			return aim
	return Vector2.INF


## Where a sign of `key` shown to crowd `i` lands: on open walkable ground round the crowd's middle (SHOW_RINGS out), at least `clear` from
## every one of its people (a blow's radius: 0 for a sign that harms nobody), seen by the most of them -- SEE_MORE at least; Vector2.INF for none.
static func _show_at(ctx: Dictionary, d: OmensDirector, i: int, key: String, clear := 0.0) -> Vector2:
	var grid: WalkGrid = (ctx.crowd as Crowd).walk_grid()
	var mid := _middle(d, i)
	var best := Vector2.INF
	var most := SEE_MORE - 1
	for rad: float in SHOW_RINGS:
		for k in (1 if rad == 0.0 else 16):
			var g := mid + Vector2.from_angle(TAU * float(k) / 16.0) * rad
			if grid != null and not grid.walkable(g):
				continue
			if clear > 0.0 and not _members_near(d, i, g, clear).is_empty():
				continue
			var n := _seers(ctx, d, i, key, g)
			if n > most:
				most = n
				best = g
	return best


## Prints every sign and banner with KAK_OMENS_DEBUG set (once per run).
static func _debug(ctx: Dictionary) -> void:
	if ctx.memo.has("dbg") or OS.get_environment("KAK_OMENS_DEBUG") == "":
		return
	var d := _dir(ctx)
	if d.witness_log == null:
		return
	ctx.memo["dbg"] = true
	d.witness_log.event_logged.connect(func(e: Dictionary) -> void:
		var per := PackedStringArray()
		for i in d.crowds.size():
			var n := 0
			for w: Variant in e.witnesses:
				if (d.crowds[i] as Array).has(w):
					n += 1
			per.append(str(n))
		print("OMENSDBG t=%.1f sign kind=%s key=%s seen=%s victims=%d" % [d.clock(), e.kind, e.key, ",".join(per), (e.victims as Array).size()]))
	(ctx.rules as Rules).banner.connect(func(text: String) -> void: print("OMENSDBG t=%.1f banner %s" % [d.clock(), text]))


## One look's common start: the director, or null when there is nothing to do.
static func _begin(ctx: Dictionary) -> OmensDirector:
	var d := _dir(ctx)
	if d == null or d.ledger == null:
		return null
	_debug(ctx)
	return d


# --- Veil: Silent Doom, Blight, Slumber, Cloak ---

## Silent Doom on a priest is the sign that takes him: a man falls dead, no hand on him (DEATH; he cannot explain his own death). Slumber on the
## priests lays them and their crowd asleep together (TRANCE: the sleepers are its witnesses). A third crowd's priest is Doomed although DEATH
## is held (no sign for that crowd, but no priest either), and Blight on one of its people while he lies dead shows it rot (PLAGUE). Cloak shows
## nothing and is never cast.
static func act_veil(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	var d := _begin(ctx)
	if d == null:
		return ""
	var crowd: Crowd = ctx.crowd
	var open := _open(d)
	# Shown: Blight on one of a crowd whose priests are down.
	if _ready(bc, ctx, "blight"):
		for i in open:
			if not _guards(d, i).is_empty() or not _would_believe(d, i, &"plague"):
				continue
			var at := _show_at(ctx, d, i, "blight")
			var m := _nearest_member(d, i, at)
			if m != null and _seers(ctx, d, i, "blight", m.ground_pos) >= SEE_MORE and _cast(ctx, "blight", m.ground_pos):
				return "blight one of crowd %d, its priest down" % i
	# Taken by the sign: the last priest Doomed (DEATH), or every priest slept with his crowd (TRANCE).
	if _ready(bc, ctx, "doom"):
		for i in open:
			var g := _guards(d, i)
			if g.size() == 1 and _would_believe(d, i, &"death"):
				var aim := _doom_aim(crowd, g)
				if aim != Vector2.INF and _cast(ctx, "doom", aim):
					return "doom the priest of crowd %d (the sign)" % i
	if _ready(bc, ctx, "slumber"):
		for i in open:
			var g := _guards(d, i)
			if not g.is_empty() and _would_believe(d, i, &"trance"):
				var aim := _aim_all(g)
				if _cast(ctx, "slumber", aim):
					return "slumber the priest%s of crowd %d and his crowd" % ["s" if g.size() > 1 else "", i]
	# Cleared: a priest Doomed for a crowd still to be shown PLAGUE, the Blight ready by the time he falls (two priests: one Doomed after the other).
	if _ready(bc, ctx, "doom") and _wait(bc, ctx, "blight") <= 6.0 and not _held(d, &"plague"):
		for i in open:
			var g := _guards(d, i)
			if g.is_empty() or (g.size() == 1 and _would_believe(d, i, &"death")):
				continue
			var aim := _doom_aim(crowd, g)
			if aim == Vector2.INF:
				aim = _doom_aim(crowd, [g[0]] as Array[Person])
			if aim != Vector2.INF and _cast(ctx, "doom", aim):
				return "doom a priest of crowd %d (clears the way for the rot)" % i
	return ""


## A Silent Doom's aim taking all of `who` and nobody else, Vector2.INF for none (its radius where it lands: dark ground is larger).
static func _doom_aim(crowd: Crowd, who: Array[Person]) -> Vector2:
	var r := GodT1.doom_r(crowd, who[0].ground_pos)
	return _aim_only(crowd, who, r, r - 0.1)


static func _aim_all(who: Array[Person]) -> Vector2:
	var mid := Vector2.ZERO
	for p in who:
		mid += p.ground_pos
	return mid / float(who.size())


## The member of crowd `i` nearest `at`, standing in the circle; null for none.
static func _nearest_member(d: OmensDirector, i: int, at: Vector2) -> Person:
	if at == Vector2.INF:
		return null
	var best: Person = null
	for p in _members_near(d, i, d.spots[i], OmensDirector.CIRCLE):
		if best == null or p.ground_pos.distance_to(at) < best.ground_pos.distance_to(at):
			best = p
	return best


# --- Death: Death Mark, Raise the Dead, Pestilence, Gravecall ---

## Death Mark on a priest: he dies where he stands 4.5 s on (DEATH: he cannot explain his own death). The other priests are marked too (their
## crowds see a death of a held kind, nothing more), and while each lies dead his crowd is shown the rest: Raise the Dead on his body
## (UNDERWORLD), Gravecall there when the Raise is cooling, and Pestilence among his people (PLAGUE).
static func act_death(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	var d := _begin(ctx)
	if d == null:
		return ""
	var crowd: Crowd = ctx.crowd
	var open := _open(d)
	for i in open:
		if not _guards(d, i).is_empty():
			continue
		if _would_believe(d, i, &"underworld"):
			var body := GodT1.body_near(crowd, _middle(d, i), 3.5)
			if body != Vector2.INF and _seers(ctx, d, i, "raise", body) >= SEE_MORE:
				if _ready(bc, ctx, "raise") and _cast(ctx, "raise", body):
					return "raise the dead among crowd %d, its priest dead" % i
				if _ready(bc, ctx, "gravecall") and _cast(ctx, "gravecall", body, {"to": _middle(d, i)}):
					return "gravecall among crowd %d, its priest dead" % i
		if _would_believe(d, i, &"plague") and _ready(bc, ctx, "pestilence"):
			var aim := GodT1.plague_aim(crowd, _middle(d, i))
			if aim != Vector2.INF and _seers(ctx, d, i, "pestilence", aim) >= SEE_MORE and _cast(ctx, "pestilence", aim):
				return "pestilence in crowd %d, its priest dead" % i
	if _ready(bc, ctx, "deathmark"):
		for i in open:
			for p in _guards(d, i):
				if p.statuses.has(&"frail"):
					continue  # marked already: he falls in a moment
				if _cast(ctx, "deathmark", p.ground_pos):
					return "deathmark the priest of crowd %d" % i
	return ""


# --- Ruin: Smite, Ember, Tornado, Scatter ---

## All three of Ruin's kinds are natural: every crowd needs a pair. A bolt on the priests is the opening sign that also takes them (SKY), or
## Ember on a priest (FIRE: a burning man explains nothing); the closing sign of another kind comes while they are down and the crowd is back
## at its stands -- Scatter beside the crowd (EARTH), Ember on one of them (FIRE), a bolt or the Tornado beside it (SKY) -- and the crowd
## takes the closer's kind.
static func act_ruin(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	var d := _begin(ctx)
	if d == null:
		return ""
	var crowd: Crowd = ctx.crowd
	var open := _open(d)
	# Closed: a crowd with an open pair and no priest on guard.
	for i in open:
		var op := _opener(d, i)
		if op.is_empty() or not _guards(d, i).is_empty():
			continue
		for key: String in ["scatter", "ember", "smite", "tornado"]:
			var kind := SignKinds.of(key)
			if not _would_believe(d, i, kind) or not _ready(bc, ctx, key):
				continue
			var at := _ruin_aim(ctx, d, i, key)
			if at != Vector2.INF and _cast(ctx, key, at):
				return "%s for crowd %d (closes its pair: %s)" % [key, i, kind]
	# Opened: a crowd whose priests are on guard, the opener taking them, of a kind a closer ready soon can follow.
	for i in open:
		var g := _guards(d, i)
		if g.is_empty() or not _opener(d, i).is_empty():
			continue
		for open_key: String in ["smite", "ember"]:
			if not _ready(bc, ctx, open_key) or not _ruin_can_close(bc, ctx, d, SignKinds.of(open_key)):
				continue
			var aim := Vector2.INF
			if open_key == "smite":
				aim = _aim_only(crowd, g, SmiteFx.KILL_R, SmiteFx.KILL_R - 0.1)
			elif g.size() == 1:
				aim = g[0].ground_pos
			if aim != Vector2.INF and _cast(ctx, open_key, aim):
				return "%s the priest%s of crowd %d (opens a pair: %s)" % [open_key, "s" if g.size() > 1 else "", i, SignKinds.of(open_key)]
	return ""


## A closer of a kind other than `opened` that no crowd holds will be ready while the pair is open.
static func _ruin_can_close(bc, ctx: Dictionary, d: OmensDirector, opened: StringName) -> bool:
	for key: String in ["scatter", "ember", "smite", "tornado"]:
		var kind := SignKinds.of(key)
		if kind != opened and not _held(d, kind) and _wait(bc, ctx, key) <= PAIR_ROOM - 10.0:
			return true
	return false


## Where Ruin's closer `key` is shown to crowd `i`: a bolt or a tornado beside it (out of their blow), the Scatter's circle beyond them (its
## bursts' kill radius from the nearest of them), Ember on one of them.
static func _ruin_aim(ctx: Dictionary, d: OmensDirector, i: int, key: String) -> Vector2:
	match key:
		"smite":
			return _show_at(ctx, d, i, key, SmiteFx.KILL_R + BLOW_ROOM)
		"tornado":
			return _show_at(ctx, d, i, key, 3.5)
		"scatter":
			return _show_at(ctx, d, i, key, 3.0)  # its bursts fall anywhere in 6.5: a few may take some of them, the rest see it
		"ember":
			var m := _nearest_member(d, i, _middle(d, i))
			return m.ground_pos if m != null and _seers(ctx, d, i, key, m.ground_pos) >= SEE_MORE else Vector2.INF
	return Vector2.INF


# --- Passage: Skylift, Windfall, Houndgate, Hellspark ---

## Skylift on the priests takes them (and the people round them) up and away out of the walls (VANISHING: what they saw taken). A Windfall's
## line laid through the priests (between the talking groups) crushes them (SKY, an opening sign that takes them), and Hellspark beside the
## crowd closes the pair (FIRE). The Hound Gate waits until FIRE is held or only one crowd is left, its priests down (UNDERWORLD): its hounds hunt the town.
static func act_passage(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	var d := _begin(ctx)
	if d == null:
		return ""
	var crowd: Crowd = ctx.crowd
	var open := _open(d)
	for i in open:
		if not _guards(d, i).is_empty():
			continue
		if _would_believe(d, i, &"fire") and _ready(bc, ctx, "hellspark"):
			var at := _show_at(ctx, d, i, "hellspark", 1.6)
			if at != Vector2.INF and _cast(ctx, "hellspark", at):
				return "hellspark beside crowd %d (closes its pair)" % i
		if _would_believe(d, i, &"underworld") and (open.size() == 1 or _held(d, &"fire")) and _ready(bc, ctx, "houndgate"):
			var at := _show_at(ctx, d, i, "houndgate", 2.5)
			if at != Vector2.INF and _cast(ctx, "houndgate", at):
				return "hound gate beside crowd %d, its priest gone" % i
	if _ready(bc, ctx, "skylift"):
		for i in open:
			var g := _guards(d, i)
			if g.is_empty() or not _would_believe(d, i, &"vanishing"):
				continue
			var at := _aim_all(g)
			var to := GodT1.outside_spot(bc, ctx, at, 14.0)
			if to == Vector2.INF:
				to = _away(ctx, d, i, at)
			if _cast(ctx, "skylift", at, {"to": to}):
				return "skylift the priest%s of crowd %d away" % ["s" if g.size() > 1 else "", i]
	if _ready(bc, ctx, "windfall"):
		for i in open:
			var g := _guards(d, i)
			if g.is_empty() or not _opener(d, i).is_empty():
				continue
			if _would_believe(d, i, &"vanishing") and _wait(bc, ctx, "skylift") < 8.0:
				continue  # the lift is the better sign: it takes them and counts
			var line := _windfall_line(d, i, g)
			if line.is_empty():
				continue
			if _cast(ctx, "windfall", line.at, {"dir": line.dir, "mode": "stone"}):
				return "windfall on the priest%s of crowd %d (opens a pair: sky)" % ["s" if g.size() > 1 else "", i]
	# Cleared: VANISHING held, a priest no Windfall line can take (he stands among them, or the line is cooling) is lifted away from the side
	# away from his crowd, as few of them with him as can be (a sign of a held kind: it opens a pair for Hellspark, or clears the way).
	if _ready(bc, ctx, "skylift"):
		for i in open:
			var g := _guards(d, i)
			if g.is_empty() or _would_believe(d, i, &"vanishing") or not _opener(d, i).is_empty():
				continue
			if _ready(bc, ctx, "windfall") and not _windfall_line(d, i, g).is_empty():
				continue
			var at := _lift_aim(d, i, g)
			if at == Vector2.INF:
				continue
			var to := GodT1.outside_spot(bc, ctx, at, 14.0)
			if to == Vector2.INF:
				to = _away(ctx, d, i, at)
			if _cast(ctx, "skylift", at, {"to": to}):
				return "skylift the priest%s of crowd %d away (clears the way)" % ["s" if g.size() > 1 else "", i]
	return ""


## A Skylift's aim that takes every one of `g` and the fewest of crowd `i`'s people, out on the side away from the crowd; Vector2.INF for none.
static func _lift_aim(d: OmensDirector, i: int, g: Array[Person]) -> Vector2:
	var mid := _aim_all(g)
	var best := Vector2.INF
	var fewest := 1 << 20
	for rad: float in [0.0, 0.8, 1.6, 2.3]:
		for k in (1 if rad == 0.0 else 16):
			var at := mid + Vector2.from_angle(TAU * float(k) / 16.0) * rad
			var all_in := true
			for p in g:
				all_in = all_in and at.distance_to(p.ground_pos) <= SkyliftFx.RADIUS - 0.1
			if not all_in:
				continue
			var n := _members_near(d, i, at, SkyliftFx.RADIUS + 0.1).size()
			if n < fewest:
				fewest = n
				best = at
	return best


## A Windfall line through every one of `g` that crushes none of crowd `i`'s people: {"at", "dir"} or {} (along the axis through the priests,
## else east-west or north-south through him: the talking groups stand on the diagonals).
static func _windfall_line(d: OmensDirector, i: int, g: Array[Person]) -> Dictionary:
	var at := _aim_all(g)
	var dirs: Array[Vector2] = []
	if g.size() > 1 and g[0].ground_pos.distance_to(g[1].ground_pos) > 0.05:
		dirs.append((g[1].ground_pos - g[0].ground_pos).normalized())
	dirs.append_array([Vector2.RIGHT, Vector2.DOWN, Vector2.from_angle(PI / 8.0), Vector2.from_angle(-PI / 8.0)])
	for dir in dirs:
		var ok := true
		for p in g:
			ok = ok and _off_line(p.ground_pos, at, dir) <= WindfallFx.KILL_R - 0.1
		for m in _members_near(d, i, at, WindfallFx.LENGTH):
			ok = ok and _off_line(m.ground_pos, at, dir) > WindfallFx.KILL_R + 0.08
		if ok:
			return {"at": at, "dir": dir}
	return {}


## How far `p` stands from the line through `at` along `dir`, within its half-length (beyond the ends: INF).
static func _off_line(p: Vector2, at: Vector2, dir: Vector2) -> float:
	var v := p - at
	var along := v.dot(dir)
	if absf(along) > WindfallFx.LENGTH * 0.5 + WindfallFx.KILL_R:
		return INF
	return absf(v.dot(dir.orthogonal()))


## Walkable ground well out of crowd `i`'s circle, away from every crowd, for a lift's setting down when no ground past the walls is near.
static func _away(ctx: Dictionary, d: OmensDirector, i: int, from: Vector2) -> Vector2:
	var grid: WalkGrid = (ctx.crowd as Crowd).walk_grid()
	var best := Vector2.INF
	var best_far := -1.0
	for rad: float in [OmensDirector.CIRCLE + 3.0, OmensDirector.CIRCLE + 5.0]:
		for k in 16:
			var g := from + Vector2.from_angle(TAU * float(k) / 16.0) * rad
			if grid != null and not grid.walkable(g):
				continue
			var far := INF
			for s in d.spots:
				far = minf(far, g.distance_to(s))
			if far > best_far:
				best_far = far
				best = g
	return best if best != Vector2.INF else from + Vector2(OmensDirector.CIRCLE + 3.0, 0.0)


# --- Decree: Leaving Is Prohibited, Breathing Is Prohibited, Redefine, Bound in Law ---

## A priest named CRIMINAL by Redefine is hunted down by the guard in front of his crowd (JUDGEMENT: the law turned on him, and he explains
## nothing). Bound in Law ties a priest's fate to a lone man; Leaving Is Prohibited and Breathing Is Prohibited on that man kill him, and the priest
## falls with him in front of his crowd (ONE FATE). A crowd whose priest is down is walled in where it stands (WALL), or shown the air go deadly
## beside it, out of its reach (DEATH).
static func act_decree(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	var d := _begin(ctx)
	if d == null:
		return ""
	var crowd: Crowd = ctx.crowd
	var follow := GodT1.amber_breath(bc, ctx)
	if follow != "" or GodT1.amber_pending(ctx):
		return follow
	# A bond under way: the bondsman walled in and choked once Might allows (the priest falls with him). While it waits for Might the policy
	# works the other crowds, keeping that Might back (T8 M2: a pending bond once idled it 52 s).
	var bond: Dictionary = ctx.memo.get("bond", {})
	var pending := false
	if not bond.is_empty():
		var x: Person = bond.x if is_instance_valid(bond.x) else null
		if x == null or not x.is_alive() or d.clock() - float(bond.at) > BoundFx.SPAN - 2.0:
			ctx.memo.erase("bond")
		elif GodT1.cast_amber(bc, ctx, x.ground_pos, [x]):
			return "leaving is prohibited round the priest's bondsman: the breath follows"
		else:
			pending = true
	var open := _open(d)
	# Shown: a crowd with no priest on guard.
	for i in open:
		if not _guards(d, i).is_empty():
			continue
		if _would_believe(d, i, &"wall") and _ready(bc, ctx, "noleave") and _spare(ctx, "noleave", pending):
			var at := _show_at(ctx, d, i, "noleave")
			if at != Vector2.INF and _cast(ctx, "noleave", at):
				return "leaving is prohibited round crowd %d, its priest gone" % i
		if _would_believe(d, i, &"death") and _ready(bc, ctx, "breath") and _spare(ctx, "breath", pending):
			var at := _show_at(ctx, d, i, "breath", BreathFx.RADIUS + BLOW_ROOM)
			if at != Vector2.INF and _cast(ctx, "breath", at):
				return "breathing is prohibited beside crowd %d, its priest gone" % i
		if _would_believe(d, i, &"judgement") and _ready(bc, ctx, "redefine") and _spare(ctx, "redefine", pending):
			var m := _nearest_member(d, i, _middle(d, i))
			if m != null and _soldier_near(crowd, m.ground_pos) and _cast(ctx, "redefine", m.ground_pos, {"mode": "criminal"}):
				return "redefine one of crowd %d a criminal, its priest gone" % i
	# Taken: a priest named a criminal where a guard will see to him (JUDGEMENT, or a clearing once it is held).
	if not _ready(bc, ctx, "redefine"):
		ctx.memo.erase("rd_wait")
	if _ready(bc, ctx, "redefine") and _spare(ctx, "redefine", pending):
		for i in open:
			var g := _guards(d, i)
			if g.is_empty():
				continue
			# A named man stays wanted for 25 s and every guard who comes within reach goes for him (LawMark._hunt), so with no soldier
			# near, the policy still names the priest once Redefine has been ready for WAIT_GUARD s (T8 M2: layout 2 idled 52 s for one).
			if not _soldier_near(crowd, g[0].ground_pos):
				if not ctx.memo.has("rd_wait"):
					ctx.memo["rd_wait"] = d.clock()
				if d.clock() - float(ctx.memo.rd_wait) < WAIT_GUARD:
					continue
			if _would_believe(d, i, &"judgement") or g.size() == 1:
				if _cast(ctx, "redefine", g[0].ground_pos, {"mode": "criminal"}):
					ctx.memo.erase("rd_wait")
					return "redefine the priest of crowd %d a criminal" % i
	# Taken: a priest bound to a lone man, who is then walled in and choked (ONE FATE, or a clearing once it is held).
	if not pending and _ready(bc, ctx, "bound") and _might(ctx) >= float(PowerBook.might("bound") + PowerBook.might("noleave") + PowerBook.might("breath")):
		for i in open:
			var g := _guards(d, i)
			if g.size() != 1:
				continue
			var x := _lone_man(crowd, d, g[0], BoundFx.REACH - 0.5)
			if x != null and _cast(ctx, "bound", g[0].ground_pos, {"to": x.ground_pos}):
				ctx.memo["bond"] = {"x": x, "at": d.clock(), "crowd": i}
				return "bound the priest of crowd %d to a lone man" % i
	return ""


## Casting `key` leaves the pending bond's Might (Leaving Is Prohibited and Breathing Is Prohibited on its man) in the pool; always true with no bond.
static func _spare(ctx: Dictionary, key: String, pending: bool) -> bool:
	return not pending or _might(ctx) - float(PowerBook.might(key)) >= float(PowerBook.might("noleave") + PowerBook.might("breath"))


static func _might(ctx: Dictionary) -> float:
	var pool: MightPool = (ctx.rules as Rules).might
	return pool.value if pool != null else 99.0


## A soldier out of doors within Redefine's guard reach (8) of `at`: a CRIMINAL named there is gone for.
static func _soldier_near(crowd: Crowd, at: Vector2) -> bool:
	for s in crowd.soldiers:
		if is_instance_valid(s) and s.is_alive() and not s.inside and s.ground_pos.distance_to(at) <= 7.5:
			return true
	return false


## A living townsman out of doors within `reach` of `p`, of no crowd and no priest, whose walling-in and breath take nobody else (GodT1.amber_aim)
## and are out of every open crowd's sight; null for none. The nearest such.
static func _lone_man(crowd: Crowd, d: OmensDirector, p: Person, reach: float) -> Person:
	var best: Person = null
	for q in _anyone_near(crowd, p.ground_pos, reach, [p]):
		if d.busy(q) or q.inside or crowd.soldiers.has(q):
			continue
		var aim: Dictionary = GodT1.amber_aim(crowd, q.ground_pos, [q], 0.0)
		if int(aim.others) > 0:
			continue
		if best == null or q.ground_pos.distance_to(p.ground_pos) < best.ground_pos.distance_to(p.ground_pos):
			best = q
	return best


# --- Dominion: Mind Whisper, Discord, Madness, Will-o'-Wisp ---

## A Will-o'-Wisp beside a crowd draws its people and its priests to stare at the light (WONDER: a lured priest explains nothing). A whisper
## sends a priest off on an errand in front of his crowd (TRANCE); once TRANCE is held, the whisper only clears the way, and Madness among his
## people follows (MADNESS). Discord holds a priest who has shaken a whisper off.
static func act_dominion(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	var d := _begin(ctx)
	if d == null:
		return ""
	var open := _open(d)
	for i in open:
		if not _guards(d, i).is_empty() or not _would_believe(d, i, &"madness") or not _ready(bc, ctx, "madness"):
			continue
		var at := _show_at(ctx, d, i, "madness")
		if at != Vector2.INF and _cast(ctx, "madness", at):
			return "madness in crowd %d, its priest away" % i
	if _ready(bc, ctx, "wisp"):
		for i in open:
			if not _guards(d, i).is_empty() and _would_believe(d, i, &"wonder"):
				var at := _show_at(ctx, d, i, "wisp")
				if at != Vector2.INF and _cast(ctx, "wisp", at):
					return "will-o'-wisp among crowd %d" % i
	if _ready(bc, ctx, "whisper"):
		for i in open:
			var g := _guards(d, i)
			if g.is_empty() or g[0].shaken():
				continue
			if not _would_believe(d, i, &"trance") and _wait(bc, ctx, "madness") > 6.0 and g.size() == 1:
				continue  # a clearing whisper waits for the Madness to follow it
			var to := GodT1.outside_spot(bc, ctx, g[0].ground_pos, MindWhisperFx.REACH - 0.5)
			if to == Vector2.INF:
				to = _away(ctx, d, i, g[0].ground_pos)
			if _cast(ctx, "whisper", g[0].ground_pos, {"target": g[0], "to": to}):
				return "whisper the priest of crowd %d away" % i
	if _ready(bc, ctx, "discord") and _wait(bc, ctx, "madness") <= 6.0:
		for i in open:
			var g := _guards(d, i)
			if g.size() == 1 and g[0].shaken() and _cast(ctx, "discord", g[0].ground_pos):
				return "discord the priest of crowd %d" % i
	return ""


## The one-power bot's targets (god_t2.act_only): for each crowd not yet believing, its priests out of doors, then its middle. `pool` is the
## crowd and its priests (Bound's second person); `dir` is the way a Windfall runs, across the line from the crowd's middle (none for the middle itself: the bot's default way).
static func one_power_targets(_bc, ctx: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var d := ctx.d as OmensDirector
	if d == null or d.ledger == null:
		return out
	for i in d.crowds.size():
		if d.ledger.kind_of(i) != &"":
			continue
		var pool: Array = (d.crowds[i] as Array).duplicate()
		pool.append_array(d.priests[i])
		for p: Variant in d.priests[i]:
			if MissionDirector._alive(p) and not (p as Person).inside:
				var at := (p as Person).ground_pos
				out.append({"at": at, "who": p, "pool": pool, "dir": (at - d.spots[i]).orthogonal(), "what": "the priest of crowd %d" % i})
		out.append({"at": d.spots[i], "who": null, "pool": pool, "dir": Vector2.ZERO, "what": "the middle of crowd %d" % i})
	return out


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
	var dbg := ""
	if OS.get_environment("KAK_OMENS_DEBUG") != "" and d.ledger != null:
		var rows := PackedStringArray()
		for i in d.crowds.size():
			var pr := PackedStringArray()
			for v: Variant in d.priests[i]:
				if not MissionDirector._alive(v):
					pr.append("dead")
				else:
					var p := v as Person
					pr.append("%s%s%s@%.1f" % [Person.Mind.keys()[p.mind], "/in" if p.inside else "", "/coming" if d.is_coming(p) else "",
						p.ground_pos.distance_to(d.spots[i])])
			rows.append("c%d[g=%d near=%d pr=%s]" % [i, _guards(d, i).size(), d.near_count(i), "+".join(pr)])
		dbg = " DBG " + " ".join(rows)
	return "believe=%s layout=%d sermon=%.0f%s%s" % [",".join(kinds), int(r.layout), d.sermon_left(), casts, dbg]
