extends RefCounted
## The scripted player's per-type policies for The Mask (Tier 2 gate, spec 4.3 and 5.3): one act_<type>(bc, ctx) for each god type, playing only that
## type's Tier 1 + Tier 2 powers (GodTree.keys_for(type, 2)); behaviour_check --god=<type>:2 plays them through _scripted().
## `bc` is the behaviour_check script, ctx = {rules, slots, d (the MaskDirector), crowd, memo, mission}.
##
## Every policy plays the rule as a player reads it off the tags. The twelve are "?" until a test clears them. Each group is tested with a wonder sign
## (a body, a fire, a light, a lift: the plain folk and the timid one stare, the aloof one and the Eye pass it by) and then a fear sign of another
## kind (a loud power, madness, the underworld, plague or a wall: the plain folk and the aloof one run home, the timid one and the Eye run for the
## Temple), each seen by every member, so the one left uncleared after both is the Eye (the ledger's `unmasked`, the only thing the policy reads of
## who he is). A suspect not yet unmasked shrugs off every strike (R19), so no policy strikes before that; a body is a bystander's (a stranger's
## death warns nobody). The unmasked Eye is then stopped where no other group can see it done (a stop seen by the other Eye's group warns him).
## Per type: Ruin embers the bystander, smites beside the group, smites the Eye; Death marks the bystander, raises his body (or calls wraiths past,
## or lays a plague on the far bystander), marks the Eye; Veil dooms the bystander, blights the far one, dooms the Eye; Passage lifts the far
## bystander away (R20), drops a windfall of stone (or opens the hound gate) beside the group, lifts the Eye out of town; Decree takes the
## bystander's breath, walls the group in (R21), takes the Eye's breath; Dominion lights a wisp and blooms a madness beside the group, then walks
## the Eye to a guard and whispers him to strike the guard, who cuts him down. A policy never reads `d.eyes` or `d.is_eye`.
## KAK_MASK_DEBUG=1 in the environment prints every sign the WitnessLog logs (its witnesses per group), every banner and the ledger's state.

const GodT1 := preload("res://tools/dev/routes/god_t1.gd")

## The types whose policy is written.
const FILLED := ["ruin", "death", "veil", "passage", "decree", "dominion"]

## A test sign cast for a group is not cast again for this long (its event settles and the ledger hears of it), seconds.
const RETEST := 7.0
## The fewest of a group worth aiming a sign at (the ledger itself wants every living member outdoors, R27/R30).
const SEEN_MIN := 2
## How far out from a group's place a sign's aim is tried.
const RINGS := [1.6, 2.0, 2.4, 2.8, 3.2, 3.6, 4.2, 5.0]
## How many aims are tried on each ring.
const AIMS := 24
## A blow's room: nobody within its radius and this.
const ROOM := 0.45
## A quiet sign is seen this far (Suspicion.QUIET_SIGN_SIGHT).
const QUIET_SIGHT := 5.0
## A body is seen this far (the death's own sight, see MaskDirector's geometry note).
const BODY_SIGHT := 1.5
## A body test waits until every member stands this near the bystander (back at his stand, 0.95 out: not still walking back from a reaction).
const NEAR_BODY := 1.2
## A test whose aim was not found is looked for again after this long (seconds).
const RETRY := 0.75
## Dominion's lead: a guard not standing at a post counts as this much farther (he walks his beat away from the Eye).
const WANDER := 12.0
## A windfall's lane is kept this clear of everyone, all round.
const LANE_ROOM := 0.6


# --- shared reads ---

## The pool wishes this policy pursues itself (WishPursuit.step skips them).
const WISH_OWN: Array = []


static func _dir(ctx: Dictionary) -> MaskDirector:
	return ctx.d as MaskDirector


static func _ready(bc, ctx: Dictionary, key: String) -> bool:
	return bc._slot_ready(ctx.rules, ctx.slots, key)


static func _wait(bc, ctx: Dictionary, key: String) -> float:
	return float(bc._slot_wait(ctx.rules, ctx.slots, key))


static func _cast(ctx: Dictionary, key: String, at: Vector2, extra := {}) -> bool:
	return WishPursuit.cast(ctx, ctx.rules, key, at, extra) != null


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


## A sign of `key` at `at` would be seen by some but not all of another group that has not seen its kind: it would use that group's kind up with
## a member blind to it (R12: he could then never be proven).
static func _spoils(ctx: Dictionary, d: MaskDirector, g: int, key: String, at: Vector2) -> bool:
	for h in d.groups.size():
		if h == g:
			continue
		var n := _seers(ctx, d, h, key, at)
		if n >= SEEN_MIN and n < _members(d, h).size() and not d.ledger.has_seen(h, SignKinds.of(key)):
			return true
	return false


## Open walkable ground round group `g`'s middle (RINGS out) at least `clear` from every person, where the most of the group sees a sign of `key`
## (SEEN_MIN at least); Vector2.INF for none.
static func _show_at(ctx: Dictionary, d: MaskDirector, g: int, key: String, clear: float, need := SEEN_MIN) -> Vector2:
	var crowd: Crowd = ctx.crowd
	var grid: WalkGrid = crowd.walk_grid()
	var mid := _middle(d, g)
	var best := Vector2.INF
	var most := need - 1
	var some := SEEN_MIN - 1
	for rad: float in RINGS:
		for k in AIMS:
			var at := mid + Vector2.from_angle(TAU * float(k) / float(AIMS)) * rad
			if grid != null and not grid.walkable(at):
				continue
			if not _anyone_near(crowd, at, clear).is_empty() or _spoils(ctx, d, g, key, at):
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


## Where a windfall of stone, laid across the line from group `g`'s middle, lands on nobody (its lane, LANE_ROOM wider all round, is empty: a stone
## that kills a stranger makes the sign a body, a wonder of the SKY kind, not the fear) and the most of the group sees it; Vector2.INF for none.
static func _lane_at(ctx: Dictionary, d: MaskDirector, g: int, need: int) -> Vector2:
	var crowd: Crowd = ctx.crowd
	var grid: WalkGrid = crowd.walk_grid()
	var mid := _middle(d, g)
	var best := Vector2.INF
	var most := need - 1
	for rad: float in RINGS:
		for k in 16:
			var at := mid + Vector2.from_angle(TAU * float(k) / 16.0) * rad
			if grid != null and not grid.walkable(at):
				continue
			var along := (at - mid).orthogonal().normalized()
			var across := along.orthogonal()
			var clear := true
			for p in _anyone_near(crowd, at, WindfallFx.LENGTH * 0.5 + LANE_ROOM):
				var rel := p.ground_pos - at
				if absf(rel.dot(along)) <= WindfallFx.LENGTH * 0.5 + LANE_ROOM and absf(rel.dot(across)) <= 0.3 + LANE_ROOM:
					clear = false
					break
			if not clear or _spoils(ctx, d, g, "windfall", at):
				continue
			var n := _seers(ctx, d, g, "windfall", at)
			if n > most:
				most = n
				best = at
	return best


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
			if BlightFx.refusal(ctx.rules, at) != "" or not _anyone_near(crowd, at, 0.7).is_empty():
				continue  # (a house is what a Blight takes)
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


## An aim within `r` of `who` whose circle of `r` takes him and the fewest strangers (suspects shrug a death off, R19): `who`'s own spot first.
static func _aim_fewest(d: MaskDirector, crowd: Crowd, who: Person, r: float) -> Vector2:
	var best := who.ground_pos
	var fewest := INF
	var tries: Array[Vector2] = [who.ground_pos]
	for rad: float in [r * 0.35, r * 0.7]:
		for k in 12:
			tries.append(who.ground_pos + Vector2.from_angle(TAU * float(k) / 12.0) * rad)
	for aim in tries:
		var n := 0
		for p in _anyone_near(crowd, aim, r + 0.05, [who]):
			if d.group_of(p) < 0:
				n += 1
		if float(n) < fewest:
			fewest = float(n)
			best = aim
	return best


## Ground out of the walls near `from` for a lift's or a whisper's setting down: outside_spot, else Vector2.INF.
static func _outside(bc, ctx: Dictionary, from: Vector2, reach: float) -> Vector2:
	return GodT1.outside_spot(bc, ctx, from, reach)


## Group `g` has had its `test` ("fear" or "wonder"), or one was cast for it lately (its event settles and the ledger hears of it).
static func _tested(d: MaskDirector, ctx: Dictionary, g: int, test: String) -> bool:
	if d.ledger.tested(g, StringName(test)):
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

## One look of a type's policy: stop an unmasked Eye; else, for the first group still wanting one, its wonder test (the group at its stands sees the
## body or the light best), then its fear test once the wonder's reaction is over (the stare and the pass walk them off for PASS_ALL s).
static func _play(bc, ctx: Dictionary, type: String) -> String:
	var d := _begin(ctx)
	if d == null:
		return ""
	for eye in _unmasked(d):
		var did := _stop(bc, ctx, d, type, eye)
		if did != "":
			return did
	for g in d.groups.size():
		if _members(d, g).size() < SEEN_MIN:
			continue
		# The wonder first (the group runs from a fear sign and would miss the body) -- but Veil's fear first: a Doom lays its dusk over the group,
		# and in it they could no longer see a quiet sign three paces off.
		var order: Array = ["fear", "wonder"] if type == "veil" else ["wonder", "fear"]
		for test: String in order:
			if _tested(d, ctx, g, test):
				continue
			if test != order[0] and not d.ledger.tested(g, StringName(order[0])) and (order[0] == "fear" or _wonder_possible(d, type, g)):
				continue
			if test != order[0] and d.clock() - float((ctx.memo.get("cast", {}) as Dictionary).get("%d%s" % [g, order[0]], -100.0)) < MaskDirector.PASS_ALL + 3.0:
				continue  # the first test's reaction is over
			var tag := "%d%s" % [g, test]
			var tried: Dictionary = ctx.memo.get_or_add("tried", {})
			if d.clock() - float(tried.get(tag, -100.0)) < RETRY:
				continue  # an aim that failed a moment ago: looked for again in a moment (the searches are costly)
			var need := clampi(_members(d, g).size(), SEEN_MIN, 3)
			# R27: a test some member missed counts for nothing, so the policy never settles for fewer than all of them
			ctx.memo["short"] = false
			var did := _fear(bc, ctx, d, type, g, need) if test == "fear" else _wonder(bc, ctx, d, type, g, need)
			if did != "":
				_note(d, ctx, g, test)
				return "%s (group %d, %s)" % [did, g, test]
			tried[tag] = d.clock()
	return ""


## Whether group `g` can still be shown `type`'s wonder: the bystander it needs stands (Passage: the far one); Ruin's fire and Dominion's light need none.
static func _wonder_possible(d: MaskDirector, type: String, g: int) -> bool:
	match type:
		"passage":
			return _far(d, g) != null
		"ruin", "dominion":
			return true
	return _by(d, g) != null


## How many of group `g` stand within `r` of `at`.
static func _near(d: MaskDirector, g: int, at: Vector2, r: float) -> int:
	var n := 0
	for p in _members(d, g):
		if p.ground_pos.distance_to(at) <= r:
			n += 1
	return n


static func _fear(bc, ctx: Dictionary, d: MaskDirector, type: String, g: int, need: int) -> String:
	match type:
		"ruin":
			if _ready(bc, ctx, "smite"):
				var at := _show_at(ctx, d, g, "smite", SmiteFx.KILL_R + 0.5, need)
				if at != Vector2.INF and _cast(ctx, "smite", at):
					return "smite beside the group"
		"veil":
			# Blight a stranger in the group's sight (the far bystander falls ill: a sign of plague), else a house by the group.
			if _ready(bc, ctx, "blight"):
				var far := _far(d, g)
				if far != null and _seers(ctx, d, g, "blight", far.ground_pos) >= need and BlightFx.refusal(ctx.rules, far.ground_pos) == "" \
						and _cast(ctx, "blight", far.ground_pos):
					return "blight the far bystander"
				var at := _blight_at(ctx, d, g, need)
				if at != Vector2.INF and _cast(ctx, "blight", at):
					return "blight a house by the group"
		"decree":
			# R21: No Leaving over the group's place walls all three in (a fear of its own kind, WALL).
			if _ready(bc, ctx, "noleave"):
				var at := _middle(d, g)
				if _near(d, g, at, NoLeaveFx.RADIUS - 0.3) >= need and _seers(ctx, d, g, "noleave", at) >= need and _cast(ctx, "noleave", at):
					return "no leaving over the group"
		"death":
			# The underworld: raise the bystander's body where the group sees it; else wraiths called past the group; else a plague laid on the far
			# bystander (each a fear of a kind other than the body's DEATH).
			var body := _body_of(ctx, d, g)
			if body != Vector2.INF and _ready(bc, ctx, "raise") and _seers(ctx, d, g, "raise", body) >= need and _cast(ctx, "raise", body):
				return "raise the bystander's body"
			if _ready(bc, ctx, "gravecall"):
				var at := _show_at(ctx, d, g, "gravecall", 2.0, need)
				if at != Vector2.INF:
					var away := at + (at - _middle(d, g)).normalized() * 3.0
					if _cast(ctx, "gravecall", at, {"to": away}):
						return "gravecall beside the group"
			var far := _far(d, g)
			if far != null and _ready(bc, ctx, "pestilence") and _seers(ctx, d, g, "pestilence", far.ground_pos) >= need \
					and _cast(ctx, "pestilence", far.ground_pos):
				return "pestilence on the far bystander"
		"passage":
			# A windfall of stone across the line from the group (no Hound Gate: its hounds kill strangers in sight, a body first, which uses the
			# UNDERWORLD kind up as a wonder, and their killing raises the town's lantern).
			if _ready(bc, ctx, "windfall"):
				var at := _lane_at(ctx, d, g, need)
				if at != Vector2.INF:
					var dir := (at - _middle(d, g)).orthogonal().normalized()
					if _cast(ctx, "windfall", at, {"dir": dir, "mode": "stone"}):
						return "windfall beside the group"
		"dominion":
			if _ready(bc, ctx, "madness"):
				var at := _show_at(ctx, d, g, "madness", MadnessBloomFx.RADIUS + 0.1, need)
				if at != Vector2.INF and _cast(ctx, "madness", at):
					return "madness beside the group"
	return ""


static func _wonder(bc, ctx: Dictionary, d: MaskDirector, type: String, g: int, need: int) -> String:
	var crowd: Crowd = ctx.crowd
	var by := _by(d, g)
	var near := _near(d, g, by.ground_pos, NEAR_BODY) if by != null else 0
	if by != null and near >= SEEN_MIN and near < need:
		ctx.memo["short"] = true
	match type:
		"veil":
			# The Doom takes the bystander, aimed to take the fewest strangers with him (a crowd's deaths ring the town's bell); the group shrugs it
			# off (R19).
			if by != null and near >= need and _ready(bc, ctx, "doom"):
				var r := GodT1.doom_r(crowd, by.ground_pos)
				if _cast(ctx, "doom", _aim_fewest(d, crowd, by, r)):
					return "doom the bystander"
		"death":
			if by != null and near >= need and _ready(bc, ctx, "deathmark") and _cast(ctx, "deathmark", by.ground_pos):
				return "deathmark the bystander"
		"ruin":
			if _ready(bc, ctx, "ember"):
				if by != null and _seers(ctx, d, g, "ember", by.ground_pos) >= need and _cast(ctx, "ember", by.ground_pos):
					return "ember the bystander"
				if by == null:
					var at := _show_at(ctx, d, g, "ember", 1.2, need)
					if at != Vector2.INF and _cast(ctx, "ember", at):
						return "ember beside the group"
		"passage":
			# R20: the far bystander is lifted away, out of the lift's reach of every member and in their sight.
			var far := _far(d, g)
			if far != null and _ready(bc, ctx, "skylift") and _near(d, g, far.ground_pos, SkyliftFx.RADIUS + 0.1) == 0 \
					and _seers(ctx, d, g, "skylift", far.ground_pos) >= need and not _spoils(ctx, d, g, "skylift", far.ground_pos):
				var to := _outside(bc, ctx, far.ground_pos, 14.0)
				if to != Vector2.INF and _cast(ctx, "skylift", far.ground_pos, {"to": to}):
					return "skylift the far bystander away"
		"decree":
			# R21: Breath on the bystander; the group shrugs the air off (R19) and sees his body.
			if by != null and near >= need and _ready(bc, ctx, "breath") and _cast(ctx, "breath", by.ground_pos):
				return "breathing is prohibited on the bystander"
		"dominion":
			if _ready(bc, ctx, "wisp"):
				var at := _show_at(ctx, d, g, "wisp", 1.0, need)
				if at != Vector2.INF and _cast(ctx, "wisp", at):
					return "wisp beside the group"
	return ""


## The unmasked Eye stopped where no other group can see it done (a stop seen by the other Eye's group warns him).
static func _stop(bc, ctx: Dictionary, d: MaskDirector, type: String, eye: Person) -> String:
	var crowd: Crowd = ctx.crowd
	var g := d.group_of(eye)
	var at := eye.ground_pos
	match type:
		"veil":
			if _ready(bc, ctx, "doom") and _seen_by_others(ctx, d, g, "doom", at, BODY_SIGHT + 0.3) == 0:
				if _cast(ctx, "doom", GodT1.road_ahead(eye, 0.2)):
					return "doom the unmasked Eye"
		"death":
			if _ready(bc, ctx, "deathmark") and _seen_by_others(ctx, d, g, "deathmark", at, BODY_SIGHT + 0.6) == 0 and _cast(ctx, "deathmark", at):
				return "deathmark the unmasked Eye"
		"ruin":
			# The bolt lands SmiteFx.T_STRIKE after the cast: aimed where he will stand.
			var aim := GodT1.road_ahead(eye, SmiteFx.T_STRIKE + 0.1)
			if _ready(bc, ctx, "smite") and _seen_by_others(ctx, d, g, "smite", aim) == 0 and _cast(ctx, "smite", aim):
				return "smite the unmasked Eye"
		"decree":
			if _ready(bc, ctx, "breath") and _seen_by_others(ctx, d, g, "breath", at) == 0 and _cast(ctx, "breath", at):
				return "breathing is prohibited on the unmasked Eye"
		"passage":
			if _ready(bc, ctx, "skylift") and _seen_by_others(ctx, d, g, "skylift", at) == 0:
				var to := _outside(bc, ctx, at, 14.0)
				if to != Vector2.INF and _cast(ctx, "skylift", at, {"to": to}):
					return "skylift the unmasked Eye out of town"
		"dominion":
			return _lead(bc, ctx, d, eye)
	return ""


## Dominion has no kill. The unmasked Eye is whispered to strike a guard within the order's reach (the guard cuts him down); else, with the walls
## within a whisper's walk, walked out of the town (stopped); else walked toward one guard (the nearest by road who keeps a post, kept from look
## to look) a whisper's walk at a time, until one is near. Every fight and walk is out of the other groups' sight.
static func _lead(bc, ctx: Dictionary, d: MaskDirector, eye: Person) -> String:
	if not _ready(bc, ctx, "whisper") or eye.shaken():
		return ""  # shaking the last whisper off (Person.SHAKE_OFF)
	var crowd: Crowd = ctx.crowd
	var g := d.group_of(eye)
	# A guard already within the order's reach (and out of the other groups' sight): strike him now, even over a walk.
	var near: Person = null
	for sol in crowd.soldiers:
		if is_instance_valid(sol) and sol.is_alive() and not sol.inside and not d.busy(sol) and not sol.held_by_god() 				and sol.ground_pos.distance_to(eye.ground_pos) <= MindWhisperFx.ATTACK_R - 1.0 and MindWhisperFx.foe_ok(eye, sol) 				and _seen_by_others(ctx, d, g, "whisper", sol.ground_pos, BODY_SIGHT + 1.5) == 0:
			if near == null or sol.ground_pos.distance_to(eye.ground_pos) < near.ground_pos.distance_to(eye.ground_pos):
				near = sol
	if near != null:
		if _cast(ctx, "whisper", eye.ground_pos, {"target": eye, "order": "attack", "foe": near}):
			return "whisper the unmasked Eye onto a guard"
		return ""
	if eye.mind == Person.Mind.WHISPERED:
		return ""  # on his way: the order comes when a guard is near
	# The walls within one whisper's walk: led out of the town he is stopped (an unmasked Eye; R22 spares only the masked).
	var out := _outside(bc, ctx, eye.ground_pos, MindWhisperFx.REACH - 1.0)
	if out != Vector2.INF and d.road_len(eye.ground_pos, out) <= MindWhisperFx.REACH - 0.5 and _seen_by_others(ctx, d, g, "whisper", out) == 0:
		if _cast(ctx, "whisper", eye.ground_pos, {"target": eye, "to": out}):
			return "whisper the unmasked Eye out of the town"
	# Else toward one guard (kept while he lives: a new pick every look sends the Eye back and forth), the nearest by road, one who keeps a post
	# first (one on his beat walks off), up to a whisper's walk at a time.
	var picks: Dictionary = ctx.memo.get_or_add("guard", {})
	var guard: Variant = picks.get(eye.get_instance_id())
	if not (MissionDirector._alive(guard) and not (guard as Person).inside and not d.busy(guard as Person)):
		guard = null
		var best := INF
		for sol in crowd.soldiers:
			if not is_instance_valid(sol) or not sol.is_alive() or sol.inside or d.busy(sol) or sol.held_by_god():
				continue
			if _seen_by_others(ctx, d, g, "whisper", sol.ground_pos, BODY_SIGHT + 1.5) > 0:
				continue
			var road := d.road_len(eye.ground_pos, sol.ground_pos)
			if sol.post == Vector2.INF or sol.ground_pos.distance_to(sol.post) > 1.0:
				road += WANDER
			if road < best:
				best = road
				guard = sol
		picks[eye.get_instance_id()] = guard
	_say(ctx, d, "lead", "guard=%s eye=%s" % [guard, eye.ground_pos])
	if guard == null:
		return ""
	var gp := (guard as Person).ground_pos
	var to := _along(crowd, eye.ground_pos, gp, maxf(0.5, minf(MindWhisperFx.REACH - 1.0, eye.ground_pos.distance_to(gp) - 1.5)))
	if _cast(ctx, "whisper", eye.ground_pos, {"target": eye, "to": to}):
		return "whisper the unmasked Eye toward a guard"
	return ""


## The point `most` along the town's road from `from` toward `to` (to itself when nearer).
static func _along(crowd: Crowd, from: Vector2, to: Vector2, most: float) -> Vector2:
	var path := crowd.walk_grid().path(from, to) if crowd.walk_grid() != null else PackedVector2Array()
	var at := from
	var left := most
	for step: Vector2 in path:
		var seg := at.distance_to(step)
		if seg >= left:
			return at.move_toward(step, left)
		left -= seg
		at = step
	return to if from.distance_to(to) <= most else at


## Group `g`'s far bystander (R20) while he lives and stands out of doors, else null.
static func _far(d: MaskDirector, g: int) -> Person:
	if g >= d.far_bystanders.size() or not MissionDirector._alive(d.far_bystanders[g]) or (d.far_bystanders[g] as Person).inside:
		return null
	return d.far_bystanders[g] as Person


## Where group `g`'s bystander lies dead (Vector2.INF while he lives or when his body is gone).
static func _body_of(ctx: Dictionary, d: MaskDirector, g: int) -> Vector2:
	if g >= d.bystanders.size():
		return Vector2.INF
	var v: Variant = d.bystanders[g]
	if not is_instance_valid(v) or (v as Person).is_alive() or not (v as Person).visible:
		return Vector2.INF
	return (v as Person).ground_pos


static func act_veil(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	return _play(bc, ctx, "veil")


static func act_death(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	return _play(bc, ctx, "death")


static func act_ruin(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	return _play(bc, ctx, "ruin")


static func act_passage(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	return _play(bc, ctx, "passage")


static func act_decree(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	return _play(bc, ctx, "decree")


static func act_dominion(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	return _play(bc, ctx, "dominion")


## The one-power bot's targets (god_t2.act_only): each group not yet tested, its middle (the bystander's spot, a sign's best aim), then its far
## bystander (R20); then its uncleared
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
	# R20: each untested group's far bystander (the lift's wonder spot, out of its reach of the group).
	for g in d.groups.size():
		var far := _far(d, g)
		if far != null and not d.departed() and d.ledger.candidates(g).size() == (d.groups[g] as Array).size():
			out.append({"at": far.ground_pos, "who": far, "pool": [far], "dir": Vector2.RIGHT, "what": "the far bystander of group %d" % g})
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
