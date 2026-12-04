extends RefCounted
## The scripted player's per-type policies for The Mask (Tier 2 gate, spec 4.3 and 5.3): one act_<type>(bc, ctx) for each god type, playing only that
## type's Tier 1 + Tier 2 powers (GodTree.keys_for(type, 2)); behaviour_check --god=<type>:2 plays them through _scripted().
## `bc` is the behaviour_check script, ctx = {rules, slots, d (the MaskDirector), crowd, memo, mission}.
##
## Every policy plays the rule as a player reads it off the tags. The twelve are "?" until a test clears them. Each group is tested with a fear sign
## (a loud power, madness, the underworld or plague, seen by two of the group, harming none of them) and a wonder sign (a body, a fire, a wonder or
## fallen goods) of a DIFFERENT kind: the group's plain folk and the timid one stare at the wonder, the plain and the aloof one run home at the fear,
## so the one left uncleared after both is the Eye (the ledger's `unmasked`, the only thing the policy reads of who he is). A body is the group's
## bystander (R5/S20: a stranger's death warns nobody); a sign never harms a suspect (that warns both Eyes, S18). The unmasked Eye is then stopped
## where the other Eye's group cannot see it done (a stop seen by the other's group warns him). A policy never reads `d.eyes` or `d.is_eye`.
## KAK_MASK_DEBUG=1 in the environment prints every sign the WitnessLog logs (its witnesses per group), every banner and the ledger's state.

const GodT1 := preload("res://tools/dev/routes/god_t1.gd")

## The types whose policy is written.
const FILLED := ["ruin", "death", "veil", "passage", "decree", "dominion"]

## A test sign cast for a group is not cast again for this long (its event settles and the ledger hears of it), seconds.
const RETEST := 7.0
## Two of a group must see a sign (MaskLedger.MIN_SEEN).
const SEEN_MIN := 2
## How far out from a group's place a sign's aim is tried.
const RINGS := [1.8, 2.4, 3.0, 3.6, 4.2, 5.0]
## A blow's room: nobody within its radius and this.
const ROOM := 0.45
## A quiet sign is seen this far (Suspicion.QUIET_SIGN_SIGHT).
const QUIET_SIGHT := 5.0
## A body is seen this far (the death's own sight, see MaskDirector's geometry note).
const BODY_SIGHT := 1.5
## A test wants every living member of the group to see it (a suspect who missed one can never be proven, R12); after waiting this long for them
## to be in sight the policy settles for SEEN_MIN.
const RELAX := 20.0
## The fear and wonder kinds each type tests with (the group reacts once to each kind, so they differ).
const KINDS := {
	"ruin": [&"sky", &"fire"], "death": [&"underworld", &"death"], "veil": [&"plague", &"death"], "passage": [&"sky", &"vanishing"],
	"decree": [&"death", &"judgement"], "dominion": [&"madness", &"wonder"],
}


# --- shared reads ---

static func _dir(ctx: Dictionary) -> MaskDirector:
	return ctx.d as MaskDirector


static func _ready(bc, ctx: Dictionary, key: String) -> bool:
	return bc._slot_ready(ctx.rules, ctx.slots, key)


static func _wait(bc, ctx: Dictionary, key: String) -> float:
	return float(bc._slot_wait(ctx.rules, ctx.slots, key))


static func _cast(ctx: Dictionary, key: String, at: Vector2, extra := {}) -> bool:
	return (ctx.rules as Rules).cast(int(ctx.slots[key]), at, extra) != null


## The living members of group `g` out of doors.
static func _members(d: MaskDirector, g: int) -> Array[Person]:
	var out: Array[Person] = []
	for v: Variant in d.groups[g]:
		if MissionDirector._alive(v) and not (v as Person).inside:
			out.append(v as Person)
	return out


## The middle of group `g`: its place until the walk-out, then where its living members stand.
static func _middle(d: MaskDirector, g: int) -> Vector2:
	var ms := _members(d, g)
	if ms.is_empty() or not d.departed():
		return d.places[g]
	var mid := Vector2.ZERO
	for p in ms:
		mid += p.ground_pos
	return mid / float(ms.size())


## Group `g`'s bystander while he lives and stands out of doors, else null.
static func _by(d: MaskDirector, g: int) -> Person:
	if g >= d.bystanders.size() or not MissionDirector._alive(d.bystanders[g]) or (d.bystanders[g] as Person).inside:
		return null
	return d.bystanders[g] as Person


static func _anyone_near(crowd: Crowd, at: Vector2, r: float, but: Array = []) -> Array[Person]:
	var out: Array[Person] = []
	for group: Array[Person] in [crowd.citizens, crowd.soldiers]:
		for p in group:
			if is_instance_valid(p) and p.is_alive() and not p.inside and not but.has(p) and p.ground_pos.distance_to(at) <= r:
				out.append(p)
	return out


## The sight a sign of `key` has (a quiet power's QUIET_SIGHT, a loud one's REACH).
static func _sight(key: String) -> float:
	return QUIET_SIGHT if PowerBook.is_quiet(key) else float((PowerBook.REACH.get(key, PowerBook.REACH_DEFAULT) as Array)[0])


## How many of group `g` would see a sign of `key` at `at` (the WitnessLog's sight).
static func _seers(ctx: Dictionary, d: MaskDirector, g: int, key: String, at: Vector2, sight := -1.0) -> int:
	var points: Array[Vector2] = [at]
	var n := 0
	for w in (ctx.crowd as Crowd).witnesses_of(points, sight if sight > 0.0 else _sight(key)):
		if (d.groups[g] as Array).has(w):
			n += 1
	return n


## How many people of groups other than `g` (living, out of doors) would see a sign of `key` at `at`.
static func _seen_by_others(ctx: Dictionary, d: MaskDirector, g: int, key: String, at: Vector2, sight := -1.0) -> int:
	var n := 0
	for h in d.groups.size():
		if h != g:
			n += _seers(ctx, d, h, key, at, sight)
	return n


## Open walkable ground round group `g`'s middle (RINGS out) at least `clear` from every person, where the most of the group sees a sign of `key`
## (SEEN_MIN at least); Vector2.INF for none.
static func _show_at(ctx: Dictionary, d: MaskDirector, g: int, key: String, clear: float, need := SEEN_MIN, fear := false) -> Vector2:
	var crowd: Crowd = ctx.crowd
	var grid: WalkGrid = crowd.walk_grid()
	var mid := _middle(d, g)
	var best := Vector2.INF
	var most := need - 1
	var some := SEEN_MIN - 1
	for rad: float in RINGS:
		for k in 16:
			var at := mid + Vector2.from_angle(TAU * float(k) / 16.0) * rad
			if grid != null and not grid.walkable(at):
				continue
			if not _anyone_near(crowd, at, clear).is_empty() or (fear and not _flee_ok(ctx, d, g, at)):
				continue
			var n := _seers(ctx, d, g, key, at)
			if n > most:
				most = n
				best = at
			elif n > some:
				some = n
	if best == Vector2.INF and some >= SEEN_MIN:
		ctx.memo["short"] = true  # an aim some of the group sees, not all of them: wait for the rest
	return best


## Every living member of group `g` is back at his stand (a reaction to an earlier sign is over: he flees from where he stands, and sees the next).
static func _settled(d: MaskDirector, g: int) -> bool:
	for p in _members(d, g):
		var stand := d.stand_of(p)
		if stand != Vector2.INF and p.ground_pos.distance_to(stand) > 0.6:
			return false
	return true


## A fear sign at `at` sends the plain and aloof of group `g` running home, away from it (MaskDirector.HOME_AWAY): none may be sent out of the
## walls (a suspect who leaves the town counts as harmed, S18).
static func _flee_ok(ctx: Dictionary, d: MaskDirector, g: int, at: Vector2) -> bool:
	var grid: WalkGrid = (ctx.crowd as Crowd).walk_grid()
	for p in _members(d, g):
		var away := p.ground_pos - at
		away = away.normalized() if away.length() > 0.01 else Vector2.RIGHT
		var dest := p.ground_pos + away * MaskDirector.HOME_AWAY
		if grid != null:
			var snapped := grid.nearest_walkable(dest)  # the director sets him down on the nearest walkable ground
			dest = snapped if snapped != Vector2.INF else dest
		if Walls.outside(dest) or Walls.outside(p.ground_pos + away * (MaskDirector.HOME_AWAY + 0.5)):
			return false
	return true


## Where a Blight cast takes a building (not a person) that two of group `g` see: BlightFx.refusal() is "" there, nobody stands within 0.7 of the click,
## the most of the group sees it (SEEN_MIN at least), the nearest to the middle of equals; Vector2.INF for none.
static func _blight_at(ctx: Dictionary, d: MaskDirector, g: int, need := SEEN_MIN) -> Vector2:
	var crowd: Crowd = ctx.crowd
	var mid := _middle(d, g)
	var best := Vector2.INF
	var most := need - 1
	var some := SEEN_MIN - 1
	var best_d := INF
	for i in range(-12, 13):
		for j in range(-12, 13):
			var at := mid + Vector2(float(i), float(j)) * 0.5
			if BlightFx.refusal(ctx.rules, at) != "" or not _anyone_near(crowd, at, 0.7).is_empty() or not _flee_ok(ctx, d, g, at):
				continue
			var n := _seers(ctx, d, g, "blight", at)
			var dist := at.distance_to(mid)
			if n > most or (n == most and best != Vector2.INF and dist < best_d):
				most = n
				best = at
				best_d = dist
			elif n > some:
				some = n
	if best == Vector2.INF and some >= SEEN_MIN:
		ctx.memo["short"] = true
	return best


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


## Nobody but `eye` will stand within `r` of `aim` in `secs` seconds (each walks the road he is on, GodT1.road_ahead).
static func _clear_ahead(crowd: Crowd, eye: Person, aim: Vector2, r: float, secs: float) -> bool:
	for group: Array[Person] in [crowd.citizens, crowd.soldiers]:
		for p in group:
			if p != eye and is_instance_valid(p) and p.is_alive() and not p.inside and GodT1.road_ahead(p, secs).distance_to(aim) <= r:
				return false
	return true


## Ground out of the walls near `from` for a lift's or a whisper's setting down: outside_spot, else Vector2.INF.
static func _outside(bc, ctx: Dictionary, from: Vector2, reach: float) -> Vector2:
	return GodT1.outside_spot(bc, ctx, from, reach)


## A test of `kind` (`test`: "fear" or "wonder") for group `g` was cast lately, or the group has already seen the kind.
static func _tested(d: MaskDirector, ctx: Dictionary, g: int, test: String, kind: StringName) -> bool:
	if d.ledger.has_seen(g, kind):
		return true
	var at: float = float((ctx.memo.get("cast", {}) as Dictionary).get("%d%s" % [g, test], -100.0))
	return d.clock() - at < RETEST


static func _note(d: MaskDirector, ctx: Dictionary, g: int, test: String) -> void:
	if not ctx.memo.has("cast"):
		ctx.memo["cast"] = {}
	ctx.memo.cast["%d%s" % [g, test]] = d.clock()


## The living suspects the ledger has unmasked and nobody has stopped yet.
static func _unmasked(d: MaskDirector) -> Array[Person]:
	var out: Array[Person] = []
	for g in d.groups.size():
		for v: Variant in d.groups[g]:
			if MissionDirector._alive(v) and not (v as Person).inside and d.ledger.unmasked(v as Person) and not d.stopped(v as Person):
				out.append(v as Person)
	return out


static func _begin(ctx: Dictionary) -> MaskDirector:
	var d := _dir(ctx)
	if d == null or d.ledger == null:
		return null
	_debug(ctx)
	return d


## Prints every sign and banner with KAK_MASK_DEBUG set (once per run).
static func _debug(ctx: Dictionary) -> void:
	if ctx.memo.has("dbg") or OS.get_environment("KAK_MASK_DEBUG") == "":
		return
	var d := _dir(ctx)
	if d.witness_log == null:
		return
	ctx.memo["dbg"] = true
	d.witness_log.event_logged.connect(func(e: Dictionary) -> void:
		var per := PackedStringArray()
		for g in d.groups.size():
			var n := 0
			for w: Variant in e.witnesses:
				if (d.groups[g] as Array).has(w):
					n += 1
			per.append(str(n))
		print("MASKDBG t=%.1f sign kind=%s key=%s test=%s seen=%s victims=%d at=(%.1f,%.1f)" % [d.clock(), e.kind, e.key, d.test_of(e), ",".join(per), (e.victims as Array).size(), (e.at as Vector2).x, (e.at as Vector2).y]))
	(ctx.rules as Rules).banner.connect(func(text: String) -> void:
		print("MASKDBG t=%.1f banner %s" % [d.clock(), text])
		if text.begins_with("AN INNOCENT"):
			for v: Variant in d.suspects:
				if not is_instance_valid(v):
					print("MASKDBG   suspect freed")
					continue
				var p := v as Person
				print("MASKDBG   suspect g%d at (%.1f, %.1f) hp=%.2f alive=%s burning=%s sick=%s/%.1f ill=%.1f outside=%s inside=%s" % [d.group_of(p), p.ground_pos.x,
					p.ground_pos.y, p.health, p.is_alive(), p.burning(), p.home_sick, p.sick_left, p.ill_left(), Walls.outside(p.ground_pos), p.inside]))
	(ctx.rules as Rules).cast_made.connect(func(_slot: int, key: String, at: Vector2) -> void: print("MASKDBG t=%.1f cast %s at (%.1f, %.1f)" % [d.clock(), key, at.x, at.y]))


## A debug line (KAK_MASK_DEBUG), at most one of a `tag` every 5 s.
static func _say(ctx: Dictionary, d: MaskDirector, tag: String, text: String, every := 5.0) -> void:
	if OS.get_environment("KAK_MASK_DEBUG") == "":
		return
	var last: Dictionary = ctx.memo.get_or_add("say", {})
	if d.clock() - float(last.get(tag, -100.0)) >= every:
		last[tag] = d.clock()
		print("MASKDBG t=%.1f %s: %s" % [d.clock(), tag, text])


# --- the engine ---

## One look of a type's policy: stop an unmasked Eye; else test the first group and sign still wanting one.
static func _play(bc, ctx: Dictionary, type: String) -> String:
	var d := _begin(ctx)
	if d == null:
		return ""
	for eye in _unmasked(d):
		var did := _stop(bc, ctx, d, type, eye)
		if did != "":
			return did
	var kinds: Array = KINDS[type]
	# Passage's wonder is a lift of the bystander, possible only while the group runs from the fear sign: that comes first.
	var order: Array = ["fear", "wonder"] if type == "passage" else ["wonder", "fear"]
	for g in d.groups.size():
		for test: String in order:
			var kind: StringName = kinds[0] if test == "fear" else kinds[1]
			if _tested(d, ctx, g, test, kind):
				continue
			if test == "fear" and (not _settled(d, g) or d.clock() - float((ctx.memo.get("cast", {}) as Dictionary).get("%dwonder" % g, -100.0)) < MaskDirector.PASS_ALL + 3.0):
				continue  # the group's reaction to the body (the aloof one and the Eye walk off for PASS_ALL s) is over
			# The wonder comes first (the group flees a fear sign and would miss the body): the fear waits until the group has seen it or no body is left.
			if test == "fear" and type != "passage" and not d.ledger.has_seen(g, kinds[1]) and _by(d, g) != null:
				continue
			var tag := "%d%s" % [g, test]
			var blocked: Dictionary = ctx.memo.get_or_add("blocked", {})
			var need := clampi(_members(d, g).size(), SEEN_MIN, 3)
			if blocked.has(tag) and d.clock() - float(blocked[tag]) >= RELAX:
				need = SEEN_MIN
			ctx.memo["short"] = false
			var did := _fear(bc, ctx, d, type, g, need) if test == "fear" else _wonder(bc, ctx, d, type, g, need)
			if did != "":
				_note(d, ctx, g, test)
				return "%s (group %d, %s)" % [did, g, test]
			if bool(ctx.memo.get("short", false)) and not blocked.has(tag):
				blocked[tag] = d.clock()
	return ""


static func _fear(bc, ctx: Dictionary, d: MaskDirector, type: String, g: int, need: int) -> String:
	var crowd: Crowd = ctx.crowd
	match type:
		"ruin":
			if _ready(bc, ctx, "smite"):
				var at := _show_at(ctx, d, g, "smite", SmiteFx.KILL_R + 0.5, need, true)
				if at != Vector2.INF and _cast(ctx, "smite", at):
					return "smite beside the group"
		"veil":
			if _ready(bc, ctx, "blight"):
				var at := _blight_at(ctx, d, g, need)
				if at != Vector2.INF and _cast(ctx, "blight", at):
					return "blight a house by the group"
		"decree":
			if _ready(bc, ctx, "breath"):
				var at := _show_at(ctx, d, g, "breath", BreathFx.RADIUS + 0.2, need, true)
				if at != Vector2.INF and _cast(ctx, "breath", at):
					return "breathing is prohibited beside the group"
		"death":
			if _ready(bc, ctx, "gravecall"):
				var at := _show_at(ctx, d, g, "gravecall", 2.0, need, true)
				if at != Vector2.INF:
					var far := at + (at - _middle(d, g)).normalized() * 3.0
					if _cast(ctx, "gravecall", at, {"to": far}):
						return "gravecall beside the group"
		"passage":
			if _ready(bc, ctx, "windfall") and _ready(bc, ctx, "skylift") and _by(d, g) != null:
				var at := _show_at(ctx, d, g, "windfall", WindfallFx.LENGTH * 0.5 + 1.0, need, true)
				if at != Vector2.INF:
					var dir := (at - _middle(d, g)).orthogonal().normalized()
					if _cast(ctx, "windfall", at, {"dir": dir, "mode": "stone"}):
						return "windfall beside the group"
		"dominion":
			if _ready(bc, ctx, "madness"):
				var at := _show_at(ctx, d, g, "madness", MadnessBloomFx.RADIUS + 0.35, need, true)
				if at != Vector2.INF and _cast(ctx, "madness", at):
					return "madness beside the group"
	return ""


static func _wonder(bc, ctx: Dictionary, d: MaskDirector, type: String, g: int, need: int) -> String:
	var crowd: Crowd = ctx.crowd
	var by := _by(d, g)
	var near := 0
	if by != null:
		for p in _members(d, g):
			if p.ground_pos.distance_to(by.ground_pos) <= BODY_SIGHT - 0.05:
				near += 1
	if by != null and near >= SEEN_MIN and near < need:
		ctx.memo["short"] = true
	match type:
		"veil":
			if by != null and near >= need and _ready(bc, ctx, "doom"):
				var r := GodT1.doom_r(crowd, by.ground_pos)
				var aim := _aim_only(crowd, [by] as Array[Person], r, r - 0.1)
				if aim != Vector2.INF and _cast(ctx, "doom", aim):
					return "doom the bystander"
		"death":
			if by != null and near >= need and _ready(bc, ctx, "deathmark") and _cast(ctx, "deathmark", by.ground_pos):
				return "deathmark the bystander"
		"ruin":
			if by != null and near >= need and _ready(bc, ctx, "ember") and _cast(ctx, "ember", by.ground_pos):
				return "ember the bystander"
		"passage":
			# The group has run from the fear sign: with every living member 2.7 to 3.6 from him (outside the lift's 2.5, inside the sight of a quiet
			# sign), the bystander is lifted away, a body for them to see.
			if by != null and _ready(bc, ctx, "skylift") and d.ledger.has_seen(g, &"sky"):
				var ms := _members(d, g)
				var ring := ms.size() >= need
				for p in ms:
					var gap := p.ground_pos.distance_to(by.ground_pos)
					ring = ring and gap >= 2.7 and gap <= 3.6
				var to := _outside(bc, ctx, by.ground_pos, 14.0)
				var aim := _aim_only(crowd, [by] as Array[Person], SkyliftFx.RADIUS, 0.3)
				if ring and to != Vector2.INF and aim != Vector2.INF and _cast(ctx, "skylift", aim, {"to": to}):
					return "skylift the bystander away"
		"decree":
			if by != null and near >= need and _ready(bc, ctx, "redefine") and _cast(ctx, "redefine", by.ground_pos, {"mode": "criminal"}):
				return "redefine the bystander a criminal"
		"dominion":
			if _ready(bc, ctx, "wisp"):
				var at := _show_at(ctx, d, g, "wisp", 1.0, need)
				if at != Vector2.INF and _cast(ctx, "wisp", at):
					return "wisp beside the group"
	return ""


## The unmasked Eye stopped: unseen by the other groups, never in a blast that takes a suspect beside him.
static func _stop(bc, ctx: Dictionary, d: MaskDirector, type: String, eye: Person) -> String:
	var crowd: Crowd = ctx.crowd
	var g := d.group_of(eye)
	var at := eye.ground_pos
	match type:
		"veil":
			if _ready(bc, ctx, "doom"):
				var r := GodT1.doom_r(crowd, at)
				var aim := _aim_only(crowd, [eye] as Array[Person], r, r - 0.1)
				if aim != Vector2.INF and _seen_by_others(ctx, d, g, "doom", at, BODY_SIGHT) == 0 and _cast(ctx, "doom", aim):
					return "doom the unmasked Eye"
		"death":
			if _ready(bc, ctx, "deathmark") and _seen_by_others(ctx, d, g, "deathmark", at, BODY_SIGHT) == 0 and _cast(ctx, "deathmark", at):
				return "deathmark the unmasked Eye"
		"ruin":
			# The bolt lands SmiteFx.T_STRIKE after the cast: aimed where he will stand, and only when nobody else will stand within its blow then.
			var aim := GodT1.road_ahead(eye, SmiteFx.T_STRIKE + 0.1)
			var alone := _clear_ahead(crowd, eye, aim, SmiteFx.KILL_R + 0.45, SmiteFx.T_STRIKE + 0.1)
			_say(ctx, d, "stop", "ruin ready=%s others=%d alone=%s eye=%s" % [_ready(bc, ctx, "smite"), _seen_by_others(ctx, d, g, "smite", at), alone, at])
			if _ready(bc, ctx, "smite") and alone and _seen_by_others(ctx, d, g, "smite", at) == 0 and _cast(ctx, "smite", aim):
				return "smite the unmasked Eye"
		"decree":
			if _ready(bc, ctx, "breath") and _seen_by_others(ctx, d, g, "breath", at) == 0:
				var aim := _aim_only(crowd, [eye] as Array[Person], BreathFx.RADIUS, 0.4)
				if aim != Vector2.INF and _cast(ctx, "breath", aim):
					return "breathing is prohibited on the unmasked Eye"
		"passage":
			if _ready(bc, ctx, "skylift") and _seen_by_others(ctx, d, g, "skylift", at) == 0:
				var to := _outside(bc, ctx, at, 14.0)
				var aim := _aim_only(crowd, [eye] as Array[Person], SkyliftFx.RADIUS, SkyliftFx.RADIUS - 0.15)
				if to != Vector2.INF and aim != Vector2.INF and _cast(ctx, "skylift", aim, {"to": to}):
					return "skylift the unmasked Eye out of town"
		"dominion":
			# Dominion has no kill: the Eye is set on a soldier near him (Mind Whisper's attack order); the garrison cuts down who strikes it.
			if _ready(bc, ctx, "whisper") and _seen_by_others(ctx, d, g, "whisper", at) == 0:
				var foe: Person = null
				for sol in crowd.soldiers:
					if is_instance_valid(sol) and sol.is_alive() and not sol.inside and MindWhisperFx.foe_ok(eye, sol) and sol.ground_pos.distance_to(at) <= MindWhisperFx.ATTACK_R - 0.3:
						if foe == null or sol.ground_pos.distance_to(at) < foe.ground_pos.distance_to(at):
							foe = sol
				_say(ctx, d, "stop", "dominion foe=%s eye=%s pace=%.2f" % [foe, at, eye.pace])
				if foe != null and _cast(ctx, "whisper", at, {"target": eye, "order": "attack", "foe": foe}):
					return "whisper the unmasked Eye onto a soldier"
	return ""


static func act_veil(bc, ctx: Dictionary) -> String:
	return _play(bc, ctx, "veil")


static func act_death(bc, ctx: Dictionary) -> String:
	return _play(bc, ctx, "death")


static func act_ruin(bc, ctx: Dictionary) -> String:
	return _play(bc, ctx, "ruin")


static func act_passage(bc, ctx: Dictionary) -> String:
	return _play(bc, ctx, "passage")


static func act_decree(bc, ctx: Dictionary) -> String:
	return _play(bc, ctx, "decree")


static func act_dominion(bc, ctx: Dictionary) -> String:
	return _play(bc, ctx, "dominion")


## The one-power bot's targets (god_t2.act_only): each group not yet tested, its middle (the bystander's spot, a sign's best aim); then its uncleared
## suspects (also the walking ones after the walk-out: R4c, every suspect not cleared is a candidate); then the Eyes running, tagged and arrowed.
## `pool` is the group's people (Bound's second person); `dir` is the way a Windfall runs (across the line from the middle).
static func one_power_targets(_bc, ctx: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var d := ctx.d as MaskDirector
	if d == null or d.ledger == null:
		return out
	for g in d.groups.size():
		var pool: Array = (d.groups[g] as Array).duplicate()
		var by := _by(d, g)
		if by != null:
			pool.append(by)
		if not d.departed() and d.ledger.candidates(g).size() == (d.groups[g] as Array).size() and by != null:
			out.append({"at": by.ground_pos, "who": by, "pool": pool, "dir": Vector2.RIGHT, "what": "the middle of group %d" % g})
	for g in d.groups.size():
		var pool: Array = (d.groups[g] as Array).duplicate()
		for p: Person in d.ledger.candidates(g):
			if MissionDirector._alive(p) and not p.inside:
				out.append({"at": p.ground_pos, "who": p, "pool": pool, "dir": (p.ground_pos - d.places[g]).orthogonal(), "what": "a suspect of group %d" % g})
	for v: Variant in d.eyes:
		if is_instance_valid(v) and d.warned_eye(v as Person):
			var p := v as Person
			out.append({"at": p.ground_pos, "who": p, "pool": [p], "dir": Vector2.RIGHT, "what": "a running Eye"})
	return out


## The numbers the report lines print: how many Eyes stand stopped, whether any is warned, the groups' candidates left, the clock to the report.
static func state(_bc, ctx: Dictionary) -> String:
	var d := ctx.d as MaskDirector
	if d == null or d.ledger == null:
		return ""
	var left := PackedStringArray()
	for g in d.groups.size():
		left.append(str(d.ledger.candidates(g).size()))
	var casts := " casts=%d" % int(ctx.memo.casts) if ctx.has("memo") and ctx.memo.has("casts") else ""  # the one-power bot's successful casts
	return "stopped=%d warned=%s candidates=%s layout=%d report=%.0f%s" % [d.stars_stopped(), str(d.warned()), ",".join(left), d.layout, d.report_left(), casts]
