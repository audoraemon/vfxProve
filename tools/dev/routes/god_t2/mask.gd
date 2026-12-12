extends RefCounted
## The scripted player's per-type policies for The Mask (Tier 2 gate, spec 4.3 and 5.3): one act_<type>(bc, ctx) for each god type, playing only that
## type's Tier 1 + Tier 2 powers (GodTree.keys_for(type, 2)); behaviour_check --god=<type>:2 plays them through _scripted().
## `bc` is the behaviour_check script, ctx = {rules, slots, d (the MaskDirector), crowd, memo, mission}.
##
## Tier 2 review (Task B, R-T7): the groups walk between two stalls, so a policy tests a group only while it chats at a stop with time enough
## for the sign to land and be seen (a Death Mark's body needs MARK_TIME; never more than one chat, CHAT_SECONDS, of waiting), uses the stop's
## own keeper, far onlooker and stall, and never casts a kill or a lift whose reach holds a masked suspect (the director's innocent_risk, the
## same rule its why-not HE MAY BE INNOCENT reads): a wrong kill now costs the walk-out a minute and, seen, warns the Eyes. An unmasked Eye is
## stopped with an aim that takes him alone. R31 (kept): the policy never tests a group with one member out of doors (not needed before LEAVE_AT).
## Every policy plays the rule as a player reads it off the tags. The twelve are "?" until a test clears them. Each group is tested with a wonder sign
## (a body, a fire, a light, a lift: the plain folk and the timid one stare, the aloof one and the Eye pass it by) and then a fear sign of another
## kind (a loud power, madness, the underworld, plague or a wall: the plain folk and the aloof one run home, the timid one and the Eye run for the
## Temple), each seen by every member, so the one left uncleared after both is the Eye (the ledger's `unmasked`, the only thing the policy reads of
## who he is). A body is a keeper's (a stranger's death warns nobody). The unmasked Eye is then stopped where no other group can see it done (a stop seen by the other Eye's group warns him).
## Per type: Ruin embers the stop's stall, smites beside the group, smites the Eye; Death marks the keeper, calls wraiths past (or lays a plague
## on the far onlooker), marks the Eye; Veil dooms the keeper, blights the far onlooker, dooms the Eye; Passage lifts the far onlooker away
## (R20), drops a windfall of stone beside the group, lifts the Eye out of town (or crushes him alone under a windfall); Decree takes the
## keeper's breath (the smallest circle), walls the group in (R21), takes the Eye's breath; Dominion lights a wisp and blooms a madness beside the group, then walks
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
## A body test waits until every member stands this near the keeper (back at his stand, 0.95 out: not still walking back from a reaction).
const NEAR_BODY := 1.2
## A test whose aim was not found is looked for again after this long (seconds).
const RETRY := 0.75
## Dominion's lead: a guard not standing at a post counts as this much farther (he walks his beat away from the Eye).
const WANDER := 12.0
## A bolt beside a group lands this far past its kill reach from everyone: a stranger walking under it would leave a body, a WONDER of the
## SKY kind that uses the sky up for every group that sees it (then no bolt can frighten them, and the earth's Scatter is a lottery).
const SKY_ROOM := 1.0
## Gravecall's rising point is kept this clear of everyone (its wraiths kill no one: Rules.POWER_KINDS has none; they only frighten).
const GRAVE_ROOM := 1.0
## On the walk-out a group is tested while its living members walk within this of their middle.
const WALK_TOGETHER := 1.2
## A windfall's lane is kept this clear of everyone, all round.
const LANE_ROOM := 0.6


# --- shared reads ---

## The pool wishes this policy pursues itself (WishPursuit.step skips them).
const WISH_OWN: Array = []


static func _dir(ctx: Dictionary) -> MaskDirector:
	return ctx.d as MaskDirector


static func _ready(bc, ctx: Dictionary, key: String) -> bool:
	return bc._slot_ready(ctx.rules, ctx.slots, key)


## The powers each type stops an unmasked Eye with: while one stands unstopped, no test spends them (the stop comes first).
const STOP_KEYS := {"ruin": ["smite"], "death": ["deathmark"], "veil": ["doom"], "passage": ["skylift", "windfall"], "decree": ["bound", "breath"],
	"dominion": ["whisper"]}


## `key` is ready for a test: ready, and not kept for the stop of an unmasked Eye (memo "keep", set by _play).
static func _ready_test(bc, ctx: Dictionary, key: String) -> bool:
	if not _ready(bc, ctx, key) or (ctx.memo.get("keep", []) as Array).has(key):
		return false
	# A sign of a kind the group already reacted to tests nothing (M2): another kind, or wait.
	var d := _dir(ctx)
	var g := int(ctx.memo.get("test_group", -1))
	return g < 0 or d == null or not d.ledger.has_seen(g, SignKinds.of(key))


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


## The middle of group `g`: its stop while it chats there, else where its living members stand.
static func _middle(d: MaskDirector, g: int) -> Vector2:
	var ms := _members(d, g)
	if ms.is_empty() or d.chatting(g):
		return d.stop_point(g)
	var mid := Vector2.ZERO
	for p in ms:
		mid += p.ground_pos
	return mid / float(ms.size())


## The keeper of group `g`'s stop while he lives and stands out of doors, else null.
static func _by(d: MaskDirector, g: int) -> Person:
	var p := d.keeper_of(g, d.stop_of(g))
	if not MissionDirector._alive(p) or p.inside:
		return null
	return p


## Seconds a sign of `key` needs, from the cast, to be seen by a group still standing at its stop (a mark's MARK_TIME, a choking's CHOKE).
static func _lands_in(key: String) -> float:
	match key:
		"deathmark":
			return DeathMarkFx.MARK_TIME + 2.0
		"breath":
			return BreathFx.T_LAND + BreathFx.CHOKE + 2.0
		"skylift":
			return SkyliftFx.T_TAKE + 1.5
	return 3.0


## Group `g` stands chatting at its stop, every living member at his slot, with time enough left for a sign of `key` to be seen there; or,
## on the walk-out, its members walk together (within WALK_TOGETHER of their middle: one sign is seen by all).
static func _ready_group(d: MaskDirector, g: int, key: String) -> bool:
	if d.departed():
		var mid := _middle(d, g)
		for p in _members(d, g):
			if p.ground_pos.distance_to(mid) > WALK_TOGETHER:
				return false
		return true
	if not d.chatting(g) or d.chat_left(g) < _lands_in(key):
		return false
	for p in _members(d, g):
		if p.ground_pos.distance_to(d.stand_of(p)) > MaskDirector.AT_SLOT:
			return false
	return true


## A kill or a lift of `key` at `at` (a Decree circle's `area`, a Windfall's `dir`) that the director says may take a masked suspect (its
## innocent_risk, the why-not's HE MAY BE INNOCENT): never cast.
static func _risky(d: MaskDirector, key: String, at: Vector2, extra := {}) -> bool:
	return d.innocent_risk(key, at, float(extra.get("area", -1.0)), extra.get("dir", Vector2.ZERO), String(extra.get("mode", "")))


## `key` cast at `at` unless the director says it may take a masked suspect.
static func _cast_safe(ctx: Dictionary, d: MaskDirector, key: String, at: Vector2, extra := {}) -> bool:
	if _risky(d, key, at, extra):
		return false
	return _cast(ctx, key, at, extra)


## An aim of a kill of `key` (circle of `r`) that takes `who` (within `r` less `inner`) and no masked suspect, the fewest strangers of the rest;
## Vector2.INF for none. `who`'s own spot first, then rings out from him.
static func _aim_alone(d: MaskDirector, crowd: Crowd, key: String, who: Person, r: float, inner := 0.15, extra := {}, centre := Vector2.INF) -> Vector2:
	var best := Vector2.INF
	var fewest := INF
	var c := who.ground_pos if centre == Vector2.INF else centre
	var tries: Array[Vector2] = [c]
	for rad: float in [r * 0.25, r * 0.45, r * 0.65, maxf(r - inner, 0.0)]:
		for k in 16:
			tries.append(c + Vector2.from_angle(TAU * float(k) / 16.0) * rad)
	for aim in tries:
		if aim.distance_to(c) > r - inner or _risky(d, key, aim, extra):
			continue
		var n := 0
		for p in _anyone_near(crowd, aim, r + 0.05, [who]):
			n += 1
		if float(n) < fewest:
			fewest = float(n)
			best = aim
	return best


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


## A stop of an unmasked Eye at `at` warns no one: no other group sees it (a stop seen by the other Eye's group warns him) -- or the other Eye
## is already stopped (the stars on the strip say so), so there is no one left to warn.
static func _unseen(ctx: Dictionary, d: MaskDirector, g: int, key: String, at: Vector2, sight := -1.0) -> bool:
	return d.stars_stopped() >= 1 or _seen_by_others(ctx, d, g, key, at, sight) == 0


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
static func _show_at(ctx: Dictionary, d: MaskDirector, g: int, key: String, clear: float, need := SEEN_MIN, test := "") -> Vector2:
	var crowd: Crowd = ctx.crowd
	var grid: WalkGrid = crowd.walk_grid()
	var mid := _middle(d, g)
	var best := Vector2.INF
	var most := need - 1
	var some := SEEN_MIN - 1
	var extra := -1
	for rad: float in RINGS:
		for k in AIMS:
			var at := mid + Vector2.from_angle(TAU * float(k) / float(AIMS)) * rad
			if grid != null and not grid.walkable(at):
				continue
			if not _anyone_near(crowd, at, clear).is_empty() or _spoils(ctx, d, g, key, at):
				continue
			var n := _seers(ctx, d, g, key, at)
			var b := _also(ctx, d, g, key, at, test) if n >= need and test != "" else 0
			if n > most or (n == most and n >= need and b > extra):
				most = n
				best = at
				extra = b
			elif n > some:
				some = n
	if best == Vector2.INF and some >= SEEN_MIN:
		ctx.memo["short"] = true  # an aim some of the group sees, not all of them: wait for the rest
	return best


## How many groups but `g` would finish their tests with this sign too (Tier 2 review: the walking groups give fewer chances): each has had
## its other test (its reaction over), still wants `test` of this kind, stands ready, and every member of it sees a sign of `key` at `at`.
static func _also(ctx: Dictionary, d: MaskDirector, g: int, key: String, at: Vector2, test: String) -> int:
	var other := "wonder" if test == "fear" else "fear"
	var n := 0
	for h in d.groups.size():
		if h == g or not d.ledger.tested(h, StringName(other)) or _tested(d, ctx, h, test) or d.ledger.has_seen(h, SignKinds.of(key)):
			continue
		if d.clock() - float((ctx.memo.get("cast", {}) as Dictionary).get("%d%s" % [h, other], -100.0)) < MaskDirector.PASS_ALL + 3.0:
			continue
		var ms := _members(d, h)
		if ms.size() >= SEEN_MIN and _ready_group(d, h, key) and _seers(ctx, d, h, key, at) == ms.size():
			n += 1
	return n


## Where a windfall of stone, laid across the line from group `g`'s middle, lands on nobody (its lane, LANE_ROOM wider all round, is empty: a stone
## that kills a stranger makes the sign a body, a wonder of the SKY kind, not the fear) and the most of the group sees it; Vector2.INF for none.
static func _lane_at(ctx: Dictionary, d: MaskDirector, g: int, need: int) -> Dictionary:
	var crowd: Crowd = ctx.crowd
	var grid: WalkGrid = crowd.walk_grid()
	var mid := _middle(d, g)
	var best := {}
	var most := need - 1
	var extra := -1
	for rad: float in RINGS:
		for k in 16:
			var at := mid + Vector2.from_angle(TAU * float(k) / 16.0) * rad
			if grid != null and not grid.walkable(at):
				continue
			if _spoils(ctx, d, g, "windfall", at):
				continue
			var n := _seers(ctx, d, g, "windfall", at)
			var b := _also(ctx, d, g, "windfall", at, "fear") if n >= need else 0
			if n < most or (n == most and (n < need or b <= extra)):
				continue
			# Across the line from the middle first, then along it and the two slants (Tier 2 review: a stop's ground is narrower than a place's).
			var radial := (at - mid).normalized()
			for along: Vector2 in [radial.orthogonal(), radial, radial.rotated(PI * 0.25), radial.rotated(-PI * 0.25)]:
				var across := along.orthogonal()
				var clear := true
				for p in _anyone_near(crowd, at, WindfallFx.LENGTH * 0.5 + LANE_ROOM):
					var rel := p.ground_pos - at
					if absf(rel.dot(along)) <= WindfallFx.LENGTH * 0.5 + LANE_ROOM and absf(rel.dot(across)) <= 0.3 + LANE_ROOM:
						clear = false
						break
				if clear:
					most = n
					extra = b
					best = {"at": at, "dir": along}
					break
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
				print("MASKDBG   suspect g%d at (%.1f, %.1f) hp=%.2f alive=%s burning=%s sick=%s/%.1f ill=%.1f outside=%s inside=%s reacted=%s mind=%d stand=%s" % [d.group_of(p), p.ground_pos.x,
					p.ground_pos.y, p.health, p.is_alive(), p.burning(), p.home_sick, p.sick_left, p.ill_left(), Walls.outside(p.ground_pos), p.inside,
					d.reacted_with(p), p.mind, d.stand_of(p)]))
	(ctx.rules as Rules).cast_made.connect(func(_slot: int, key: String, at: Vector2) -> void:
		print("MASKDBG t=%.1f cast %s at (%.1f, %.1f)" % [d.clock(), key, at.x, at.y])
		for v: Variant in d.suspects:
			if MissionDirector._alive(v) and (v as Person).ground_pos.distance_to(at) < 3.0:
				print("MASKDBG   near: g%d (%.2f, %.2f) d=%.2f masked=%s mind=%d" % [d.group_of(v as Person), (v as Person).ground_pos.x, (v as Person).ground_pos.y,
					(v as Person).ground_pos.distance_to(at), d.masked(v as Person), (v as Person).mind]))


## A debug line (KAK_MASK_DEBUG), at most one of a `tag` every 5 s.
static func _say(ctx: Dictionary, d: MaskDirector, tag: String, text: String, every := 5.0) -> void:
	if OS.get_environment("KAK_MASK_DEBUG") == "":
		return
	var last: Dictionary = ctx.memo.get_or_add("say", {})
	if d.clock() - float(last.get(tag, -100.0)) >= every:
		last[tag] = d.clock()
		print("MASKDBG t=%.1f %s: %s" % [d.clock(), tag, text])


# --- the engine ---

## One look of a type's policy: stop an unmasked Eye; else, for the first group still wanting one and chatting at its stop with time enough, its
## wonder test (the group at its slots sees the body or the light best), then its fear test once the wonder's reaction is over.
static func _play(bc, ctx: Dictionary, type: String) -> String:
	var d := _begin(ctx)
	if d == null:
		return ""
	var open := _unmasked(d)
	for eye in open:
		var did := _stop(bc, ctx, d, type, eye)
		if did != "":
			return did
	ctx.memo["keep"] = STOP_KEYS.get(type, []) if not open.is_empty() else []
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
			if not d.chatting(g) and not d.departed():
				continue  # the group walks: it is tested at its next stop (at most a leg and a chat away), or together on the walk-out
			var tag := "%d%s" % [g, test]
			var tried: Dictionary = ctx.memo.get_or_add("tried", {})
			if d.clock() - float(tried.get(tag, -100.0)) < RETRY:
				continue  # an aim that failed a moment ago: looked for again in a moment (the searches are costly)
			var need := clampi(_members(d, g).size(), SEEN_MIN, 3)
			ctx.memo["test_group"] = g
			# R27: a test some member missed counts for nothing, so the policy never settles for fewer than all of them
			ctx.memo["short"] = false
			var did := _fear(bc, ctx, d, type, g, need) if test == "fear" else _wonder(bc, ctx, d, type, g, need)
			if did != "":
				_note(d, ctx, g, test)
				return "%s (group %d, %s)" % [did, g, test]
			tried[tag] = d.clock()
	return ""


## Whether group `g` can still be shown `type`'s wonder: the stop's keeper it needs stands (Passage: the far onlooker); Ruin's fire and
## Dominion's light need none.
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
			if _ready_test(bc, ctx, "smite") and _ready_group(d, g, "smite"):
				var at := _show_at(ctx, d, g, "smite", SmiteFx.KILL_R + SKY_ROOM, need, "fear")
				if at != Vector2.INF and _cast_safe(ctx, d, "smite", at):
					return "smite beside the group"
		"veil":
			# Blight a stranger in the group's sight (the far onlooker falls ill: a sign of plague), else a house by the group.
			if _ready_test(bc, ctx, "blight") and _ready_group(d, g, "blight"):
				var far := _far(d, g)
				if far != null and _seers(ctx, d, g, "blight", far.ground_pos) >= need and BlightFx.refusal(ctx.rules, far.ground_pos) == "" \
						and _cast(ctx, "blight", far.ground_pos):
					return "blight the far onlooker"
				var at := _blight_at(ctx, d, g, need)
				if at != Vector2.INF and _cast(ctx, "blight", at):
					return "blight a house by the group"
		"decree":
			# R21: No Leaving over the group's stop walls all three in (a fear of its own kind, WALL).
			if _ready_test(bc, ctx, "noleave") and _ready_group(d, g, "noleave"):
				var at := _middle(d, g)
				if _near(d, g, at, NoLeaveFx.RADIUS - 0.3) >= need and _seers(ctx, d, g, "noleave", at) >= need and _cast(ctx, "noleave", at):
					return "no leaving over the group"
		"death":
			# The underworld (a fear of a kind other than the body's DEATH): a body near the group raised as a spirit (it only frightens), else
			# wraiths called past the group. (No plague: Pestilence spreads to the group and kills innocents.)
			if _ready_test(bc, ctx, "raise") and _ready_group(d, g, "raise") and (ctx.crowd as Crowd).remains != null:
				var rem: Remains = (ctx.crowd as Crowd).remains
				for rr: Remains.Remain in rem.near(_middle(d, g), 6.0):
					if not rem.has_soul(rr) or _spoils(ctx, d, g, "raise", rr.pos) or _seers(ctx, d, g, "raise", rr.pos) < need:
						continue
					if _cast_safe(ctx, d, "raise", rr.pos, {"mode": "spirit"}):
						return "raise a spirit beside the group"
			if _ready_test(bc, ctx, "gravecall") and _ready_group(d, g, "gravecall"):
				var at := _show_at(ctx, d, g, "gravecall", GRAVE_ROOM, need, "fear")
				if at != Vector2.INF:
					var away := at + (at - _middle(d, g)).normalized() * 3.0
					if _cast_safe(ctx, d, "gravecall", at, {"to": away}):
						return "gravecall beside the group"
		"passage":
			# A windfall of stone across the line from the group, landing on nobody.
			if _ready_test(bc, ctx, "windfall") and _ready_group(d, g, "windfall"):
				var lane := _lane_at(ctx, d, g, need)
				if not lane.is_empty() and _cast_safe(ctx, d, "windfall", lane.at, {"dir": lane.dir, "mode": "stone"}):
					return "windfall beside the group"
		"dominion":
			if _ready_test(bc, ctx, "madness") and _ready_group(d, g, "madness"):
				var at := _show_at(ctx, d, g, "madness", MadnessBloomFx.RADIUS + 0.1, need, "fear")
				if at != Vector2.INF and _cast_safe(ctx, d, "madness", at):
					return "madness beside the group"
	return ""


static func _wonder(bc, ctx: Dictionary, d: MaskDirector, type: String, g: int, need: int) -> String:
	var crowd: Crowd = ctx.crowd
	var by := _by(d, g)
	var near := _near(d, g, by.ground_pos, NEAR_BODY) if by != null else 0
	if by != null and near >= SEEN_MIN and near < need:
		ctx.memo["short"] = true
	var k := d.stop_of(g)
	var face := float((d.loop_faces[g] as Array)[k])
	match type:
		"veil":
			# The Doom takes the stop's keeper alone (aimed off the group).
			if by != null and near >= need and _ready_test(bc, ctx, "doom") and _ready_group(d, g, "doom"):
				var at := _aim_alone(d, crowd, "doom", by, VeilRules.size("doom", "RADIUS", false))  # the day's reach (sure to take him); the dark's in the risk
				if at != Vector2.INF and _cast(ctx, "doom", at):
					return "doom the keeper"
		"death":
			if by != null and near >= need and _ready_test(bc, ctx, "deathmark") and _ready_group(d, g, "deathmark") \
					and _cast_safe(ctx, d, "deathmark", by.ground_pos):
				return "deathmark the keeper"
		"ruin":
			# The stall set alight, the spark laid on its far side (no one in its reach): the fire is the wonder.
			if _ready_test(bc, ctx, "ember") and _ready_group(d, g, "ember"):
				var stall := d.stall_of(g, k)
				if stall != null and not stall.destroyed:
					for back: float in [0.35, 0.2, 0.5, 0.0]:
						var at := stall.center() - Vector2.from_angle(face) * back
						if _seers(ctx, d, g, "ember", at) >= need and not _risky(d, "ember", at) and _cast(ctx, "ember", at):
							return "ember the stall"
				var at2 := _show_at(ctx, d, g, "ember", EmberFx.REACH + 0.3, need, "wonder")
				if at2 != Vector2.INF and _cast_safe(ctx, d, "ember", at2):
					return "ember beside the group"
		"passage":
			# R20: the far onlooker is lifted away, out of the lift's reach of every member and in their sight.
			var far := _far(d, g)
			if far != null and _ready_test(bc, ctx, "skylift") and _ready_group(d, g, "skylift") and _near(d, g, far.ground_pos, SkyliftFx.RADIUS + 0.1) == 0 \
					and _seers(ctx, d, g, "skylift", far.ground_pos) >= need and not _spoils(ctx, d, g, "skylift", far.ground_pos):
				var to := _outside(bc, ctx, far.ground_pos, 14.0)
				if to != Vector2.INF and _cast_safe(ctx, d, "skylift", far.ground_pos, {"to": to}):
					return "skylift the far onlooker away"
		"decree":
			# R21: the smallest circle of Breath laid over the keeper and away from the group: his body is the wonder.
			if by != null and near >= need and _ready_test(bc, ctx, "breath") and _ready_group(d, g, "breath"):
				var extra := {"area": Targeting.AREA_MIN}
				var r := BreathFx.RADIUS * Targeting.AREA_MIN
				for back: float in [0.8, 0.7, 0.9, 0.6]:
					var at := by.ground_pos - Vector2.from_angle(face) * back
					if at.distance_to(by.ground_pos) <= r - 0.3 and not _risky(d, "breath", at, extra) and _cast(ctx, "breath", at, extra):
						return "breathing is prohibited on the keeper"
		"dominion":
			if _ready_test(bc, ctx, "wisp") and _ready_group(d, g, "wisp"):
				var at := _show_at(ctx, d, g, "wisp", 1.0, need, "wonder")
				if at != Vector2.INF and _cast(ctx, "wisp", at):
					return "wisp beside the group"
	return ""


## The unmasked Eye stopped alone (an aim that takes no masked suspect) where no other group can see it done (a stop seen by the other Eye's
## group warns him).
static func _stop(bc, ctx: Dictionary, d: MaskDirector, type: String, eye: Person) -> String:
	var crowd: Crowd = ctx.crowd
	var g := d.group_of(eye)
	var at := eye.ground_pos
	match type:
		"veil":
			if _ready(bc, ctx, "doom") and _unseen(ctx, d, g, "doom", at, BODY_SIGHT + 0.3):
				var aim := _aim_alone(d, crowd, "doom", eye, VeilRules.size("doom", "RADIUS", false), 0.25)
				if aim != Vector2.INF and _cast(ctx, "doom", aim):
					return "doom the unmasked Eye"
		"death":
			if _ready(bc, ctx, "deathmark") and _unseen(ctx, d, g, "deathmark", at, BODY_SIGHT + 0.6) and _cast_safe(ctx, d, "deathmark", at):
				return "deathmark the unmasked Eye"
		"ruin":
			# The bolt lands SmiteFx.T_STRIKE after the cast: aimed where he will stand, off his neighbours.
			if _ready(bc, ctx, "smite"):
				var ahead := GodT1.road_ahead(eye, SmiteFx.T_STRIKE + 0.1)
				var aim := _aim_alone(d, crowd, "smite", eye, SmiteFx.KILL_R, 0.2, {}, ahead)
				if aim != Vector2.INF and _unseen(ctx, d, g, "smite", aim) and _cast(ctx, "smite", aim):
					return "smite the unmasked Eye"
		"decree":
			# Bound in Law: the Eye bound to a stranger out of doors (a keeper or an onlooker within the bond's reach), then that stranger's
			# breath taken (the smallest circle, his alone): the Eye dies by the bond, wherever he walks. (A suspect walks out of a Breath unless
			# walled in -- the director's _out_of_air -- so a Breath on the Eye himself needs a wall round his whole group: V6.5.)
			var bonds: Dictionary = ctx.memo.get_or_add("bond", {})
			var mate: Variant = bonds.get(eye.get_instance_id())
			var live := MissionDirector._alive(mate) and not (mate as Person).inside and (ctx.rules as Rules).live_fx("bound") != null
			if live and _ready(bc, ctx, "breath") and _unseen(ctx, d, g, "breath", at):
				var extra := {"area": Targeting.AREA_MIN}
				var aim := _aim_alone(d, crowd, "breath", mate as Person, BreathFx.RADIUS * Targeting.AREA_MIN, 0.3, {"area": Targeting.AREA_MIN + 0.08})
				if aim != Vector2.INF and _cast(ctx, "breath", aim, extra):
					return "breathing is prohibited on the stranger bound to the unmasked Eye"
			if not live and _ready(bc, ctx, "bound") and _ready(bc, ctx, "breath"):
				var best: Person = null
				for v: Variant in d.all_keepers() + d.all_onlookers():
					if not MissionDirector._alive(v) or (v as Person).inside:
						continue
					var q := v as Person
					if q.ground_pos.distance_to(at) > BoundFx.REACH - 1.0 or _aim_alone(d, crowd, "breath", q, BreathFx.RADIUS * Targeting.AREA_MIN, 0.3, {"area": Targeting.AREA_MIN + 0.08}) == Vector2.INF:
						continue
					if best == null or q.ground_pos.distance_to(at) < best.ground_pos.distance_to(at):
						best = q
				if best != null and _cast(ctx, "bound", at, {"to": best.ground_pos}):
					bonds[eye.get_instance_id()] = best
					return "bind the unmasked Eye to a stranger"
		"passage":
			if _unseen(ctx, d, g, "skylift", at) and _ready(bc, ctx, "skylift"):
				var to := _outside(bc, ctx, at, 14.0)
				# The last Eye (the other is stopped): the lift wins the night at once, so those lifted with him cost nothing that matters
				# (a win is judged before a loss); the first is lifted only alone.
				if to != Vector2.INF and (d.stars_stopped() >= 1 or not _risky(d, "skylift", at)) and _cast(ctx, "skylift", at, {"to": to}):
					return "skylift the unmasked Eye out of town"
			# Else a windfall of stone whose line crushes him alone (his neighbours stand off the line).
			if _ready(bc, ctx, "windfall") and _unseen(ctx, d, g, "windfall", at):
				var lane := _lane_through(d, crowd, eye, GodT1.road_ahead(eye, WindfallFx.T_DROP + 0.1))
				if not lane.is_empty() and _cast(ctx, "windfall", lane.at, {"dir": lane.dir, "mode": "stone"}):
					return "windfall on the unmasked Eye"
		"dominion":
			return _lead(bc, ctx, d, eye)
	return ""


## Whether a suspect but `eye`, alive and out of doors, stands within `r` of a segment's middle of a Windfall line at `at` along `dir` (a margin
## past the crush for a step he takes before it lands).
static func _near_line(d: MaskDirector, eye: Person, at: Vector2, dir: Vector2, r: float) -> bool:
	for v: Variant in d.suspects:
		if v == eye or not MissionDirector._alive(v) or (v as Person).inside:
			continue
		for i in WindfallFx.SEGMENTS:
			var mid := at + dir * (float(i) - float(WindfallFx.SEGMENTS - 1) * 0.5) * WindfallFx.SEG
			if mid.distance_to((v as Person).ground_pos) <= r:
				return true
	return false


## A Windfall line that crushes `eye` (a segment's middle at him) and no masked suspect, the fewest others near: {"at", "dir"}, or {}.
static func _lane_through(d: MaskDirector, crowd: Crowd, eye: Person, ahead: Vector2) -> Dictionary:
	var best := {}
	var fewest := INF
	for k in 16:
		var dir := Vector2.from_angle(TAU * float(k) / 16.0)
		for i in WindfallFx.SEGMENTS:
			var off := (float(i) - float(WindfallFx.SEGMENTS - 1) * 0.5) * WindfallFx.SEG
			var at := ahead - dir * off
			if d.innocent_risk("windfall", at, -1.0, dir) or _near_line(d, eye, at, dir, WindfallFx.KILL_R + 0.15):
				continue
			var n := _anyone_near(crowd, at, WindfallFx.LENGTH * 0.5 + 0.5, [eye]).size()
			if float(n) < fewest:
				fewest = float(n)
				best = {"at": at, "dir": dir}
	return best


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
		if is_instance_valid(sol) and sol.is_alive() and not sol.inside and not d.busy(sol) and not sol.held_by_god() 				and sol.ground_pos.distance_to(eye.ground_pos) <= MindWhisperFx.ATTACK_R - 1.0 and MindWhisperFx.foe_ok(eye, sol) 				and _unseen(ctx, d, g, "whisper", sol.ground_pos, BODY_SIGHT + 1.5):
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
	if out != Vector2.INF and d.road_len(eye.ground_pos, out) <= MindWhisperFx.REACH - 0.5 and _unseen(ctx, d, g, "whisper", out):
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
			if not _unseen(ctx, d, g, "whisper", sol.ground_pos, BODY_SIGHT + 1.5):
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


## The far onlooker of group `g`'s stop (R20) while he lives and stands out of doors, else null.
static func _far(d: MaskDirector, g: int) -> Person:
	var p := d.onlooker_of(g, d.stop_of(g))
	if not MissionDirector._alive(p) or p.inside:
		return null
	return p


## Where the keeper of group `g`'s stop lies dead (Vector2.INF while he lives or when his body is gone).
static func _body_of(ctx: Dictionary, d: MaskDirector, g: int) -> Vector2:
	var v: Variant = d.keeper_of(g, d.stop_of(g))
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


## The one-power bot's targets (god_t2.act_only): each group not yet tested, its stop's keeper (the middle of the group as it chats, a sign's
## best aim), then its stop's far onlooker (R20); then its uncleared suspects (also the walking ones after the walk-out: R4c, every suspect not
## cleared is a candidate); then the Eyes running, tagged and arrowed. `pool` is the group's people (Bound's second person); `dir` is the way a
## Windfall runs (across the line from the middle).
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
			out.append({"at": by.ground_pos, "who": by, "pool": pool, "dir": Vector2.RIGHT, "what": "the keeper of group %d" % g})
	# R20: each untested group's far onlooker (the lift's wonder spot, out of its reach of the group).
	for g in d.groups.size():
		var far := _far(d, g)
		if far != null and not d.departed() and d.ledger.candidates(g).size() == (d.groups[g] as Array).size():
			out.append({"at": far.ground_pos, "who": far, "pool": [far], "dir": Vector2.RIGHT, "what": "the far onlooker of group %d" % g})
	for g in d.groups.size():
		var pool: Array = (d.groups[g] as Array).duplicate()
		for p: Person in d.ledger.candidates(g):
			if MissionDirector._alive(p) and not p.inside:
				out.append({"at": p.ground_pos, "who": p, "pool": pool, "dir": (p.ground_pos - d.stop_point(g)).orthogonal(), "what": "a suspect of group %d" % g})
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
	return "stopped=%d warned=%s candidates=%s layout=%d report=%.0f killed=%d%s" % [d.stars_stopped(), str(d.warned()), ",".join(left), d.layout,
		d.report_left(), d.innocents_killed(), casts]
