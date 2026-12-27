extends RefCounted
## The scripted policies of The Elder Tree (cube_t3, higher Awakens Task 17): `behaviour_check --scenario=cube_t3 --god=<type>:3` takes
## CubeKit.loadout()'s four keys at level 1 and the tier's gauge, and plays act(<type>) every LOOK_FRAMES. In each Plan the gates for the next
## wave's doors go up, the Believer Gate goes to the far side and Begin is pressed. In the Fight the Believer Gate is switched off a blocker,
## and the type works the men the screen tags: a hammering breaker, then the inquisitor nearest the stone. Every choice is a fixed rule on what
## the world shows: no random number. (No class_name: reached through cube_kit.gd.)
## Between their big casts veil, decree and dominion play the casts of the Young Tree's policies, borrowed from cube_t2.gd.

const CUBE_KIT := preload("res://tools/dev/routes/cube_kit.gd")
const CUBE_T1 := preload("res://tools/dev/routes/cube_t1.gd")
const GOD := preload("res://tools/dev/routes/god_t1.gd")
const CUBE_T2 := preload("res://tools/dev/routes/cube_t2.gd")

const FILLED := ["ruin", "passage", "veil", "decree", "death", "dominion"]


static func plan(_bc, ctx: Dictionary, _type: String) -> String:
	var d: CubeDirector = ctx.d
	var raised := PackedStringArray()
	var want := CUBE_KIT.plan_gates(d.chamber.id, d.next_entrances())
	for i in d.raised.size():
		if d.raised[i] and not want.has(i):
			d.toggle_gate(i)
	for i in want:
		if not d.raised[i] and d.toggle_gate(i) == "":
			raised.append(str(i + 1))
	var gate := CUBE_KIT.far_gate(d)
	if gate != d.believers.open_gate:
		d.set_open_gate(gate)
	d.begin()
	return "plan: begin%s" % ((" with gates up %s" % ",".join(raised)) if not raised.is_empty() else "")


static func _head(bc, ctx: Dictionary, type: String) -> Dictionary:
	var d: CubeDirector = ctx.d
	if d == null or d.phase == CubeDirector.Phase.WON or d.phase == CubeDirector.Phase.LOST:
		return {"done": true, "did": ""}
	if d.phase == CubeDirector.Phase.PLAN:
		return {"done": true, "did": plan(bc, ctx, type)}
	var sw := CUBE_KIT.gate_switch(ctx)
	if sw != "":
		return {"done": true, "did": sw}
	return {"done": false, "did": ""}


## Past this from his door his group has set off (an order to march wakes a sleeper laid on them before).
const SET_OFF := 3.0


## Soldiers within `r` of `p`.
static func elbow(d: CubeDirector, p: Person, r: float) -> int:
	var n := 0
	for o in soldiers(d):
		if o.ground_pos.distance_to(p.ground_pos) <= r:
			n += 1
	return n


## A click that reaches `p` and nobody else (Redefine names the three nearest within its pick), or INF.
static func alone(d: CubeDirector, p: Person) -> Vector2:
	var near := d.marchers()
	near.append_array(d.believers.all())
	for i in 8:
		var at := p.ground_pos + Vector2.RIGHT.rotated(TAU * i / 8.0) * (RedefineFx.PICK_R - 0.15)
		var other := false
		for o in near:
			if o != p and o.ground_pos.distance_to(at) <= RedefineFx.PICK_R + 0.05:
				other = true
				break
		if not other:
			return at
	return Vector2.INF


static func set_off(d: CubeDirector, p: Person) -> bool:
	for spawn in d.maze.entrance_spawns():
		if p.ground_pos.distance_to(spawn) <= SET_OFF:
			return false
	return true


## A soldier this near a man reaches him before his orders are said again.
const AT_ELBOW := 1.2
## A man this near a door by road walks out of it when he is frightened.
const NEAR_DOOR := 20.0


static func door_road(d: CubeDirector, p: Person) -> float:
	var out := d.nearest_entrance(p.ground_pos)
	return d._road(p.ground_pos, out) if out != Vector2.INF else INF


## No believer within `r` of the line from `a` to `b`.
static func line_clear(d: CubeDirector, a: Vector2, b: Vector2, r: float) -> bool:
	return not d.believers.all().any(func(p: Person) -> bool:
		return Geometry2D.get_closest_point_to_segment(p.ground_pos, a, b).distance_to(p.ground_pos) <= r)


## The fold that would take the most: of the lines of Erasing Distance's length along either of the maze's ways or between two inquisitors,
## over where each man will be as it folds, the one with the most inquisitors and then the most men, none within 2 of a believer. It takes
## an inquisitor and three men, or two inquisitors; {} else.
static func best_line(d: CubeDirector) -> Dictionary:
	var inqs := inquisitors(d)
	var men := d.marchers()
	var at := {}
	for p in men:
		at[p] = GOD.road_ahead(p, EraseFx.T_FOLD)
	var best := {}
	var score := 0
	for m in inqs:
		var mid: Vector2 = at[m]
		var ways: Array[Vector2] = [Vector2.RIGHT, Vector2.DOWN]
		for o in inqs:
			if o != m and mid.distance_to(at[o]) <= 8.0:
				ways.append((Vector2(at[o]) - mid).normalized())
		for way in ways:
			for shift: float in [0.0, -4.0, 4.0]:
				var c := mid + way * shift
				var a := c - way * 5.0
				var b := c + way * 5.0
				var under := func(p: Person) -> bool:
					return Geometry2D.get_closest_point_to_segment(at[p], a, b).distance_to(at[p]) <= 0.9
				var k := inqs.filter(under).size()
				var n := men.filter(under).size()
				if k * 10 + n > score and k >= 1 and (k >= 2 or n >= 3 or d._road(m.ground_pos, d.maze.stone_at()) <= 40.0) and line_clear(d, a, b, 1.6):
					score = k * 10 + n
					best = {"a": a, "b": b, "way": way, "inqs": k, "men": n, "first": m}
	return best


## The inquisitors in the maze, the one with the shortest road to the stone first.
static func inquisitors(d: CubeDirector) -> Array[Person]:
	var found: Array[Dictionary] = []
	for g in d.parties():
		if g.inquisitor_here():
			found.append({"p": g.inquisitor, "road": d._road(g.inquisitor.ground_pos, d.maze.stone_at()), "g": found.size()})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.road) < float(b.road) - 0.0001 or (absf(float(a.road) - float(b.road)) <= 0.0001 and int(a.g) < int(b.g)))
	var out: Array[Person] = []
	for f in found:
		out.append(f.p)
	return out


## The breaker while he hammers (the gate's tag counts down), else null.
static func hammering(d: CubeDirector) -> Person:
	var rule := d.rule(&"breaker") as CubeBreaker
	if rule == null or rule.breaks_in() < 0.0:
		return null
	return CUBE_KIT.breaker(d)


## The men to work, foremost first: a hammering breaker, then the inquisitors.
static func marks(d: CubeDirector) -> Array[Person]:
	var out: Array[Person] = []
	var b := hammering(d)
	if b != null:
		out.append(b)
	out.append_array(inquisitors(d))
	return out


## No believer, seated or walking, within `r` of `at`.
static func clear(d: CubeDirector, at: Vector2, r: float) -> bool:
	return not d.believers.all().any(func(b: Person) -> bool: return b.ground_pos.distance_to(at) <= r)


## Marchers within `r` of `at`.
static func crowd_at(d: CubeDirector, at: Vector2, r: float) -> int:
	return d.marchers().filter(func(p: Person) -> bool: return p.ground_pos.distance_to(at) <= r).size()


## Whether `p` was worked less than `seconds` ago (the cast is still on its way to him).
static func worked(ctx: Dictionary, p: Person, seconds: float) -> bool:
	var at: float = ctx.memo.get(p.get_instance_id(), INF)
	return at - float(ctx.rules.time_left) < seconds


static func note(ctx: Dictionary, p: Person) -> void:
	ctx.memo[p.get_instance_id()] = float(ctx.rules.time_left)


static func cast(bc, ctx: Dictionary, key: String, at: Vector2, extra := {}) -> bool:
	return bc._slot_ready(ctx.rules, ctx.slots, key) and ctx.rules.cast(int(ctx.slots[key]), at, extra) != null


static func words(p: Person) -> String:
	return "(%.1f, %.1f)" % [p.ground_pos.x, p.ground_pos.y]


## Soldiers this near the tree hold the court: the chanters wait.
const COURT := 10.0


static func court(d: CubeDirector) -> Array[Person]:
	return soldiers(d).filter(func(p: Person) -> bool: return p.ground_pos.distance_to(d.maze.tree_at()) <= COURT)


## The soldiers still in the maze.
static func soldiers(d: CubeDirector) -> Array[Person]:
	return CUBE_T1.soldiers_of(d)


static func act(type: String, bc, ctx: Dictionary) -> String:
	match type:
		"ruin": return act_ruin(bc, ctx)
		"death": return act_death(bc, ctx)
		"veil": return act_veil(bc, ctx)
		"passage": return act_passage(bc, ctx)
		"decree": return act_decree(bc, ctx)
		"dominion": return act_dominion(bc, ctx)
	return ""


static func act_none(bc, ctx: Dictionary) -> String:
	return CUBE_T1.act_none(bc, ctx)


## The Sapling's line, then each inquisitor in the maze (road to the stone, mind, health) and the soldiers left.
static func state(bc, ctx: Dictionary) -> String:
	var out := CUBE_T1.state(bc, ctx)
	var d: CubeDirector = ctx.d
	if d == null:
		return out
	for p in inquisitors(d):
		out += " inq(road=%.0f mind=%s hp=%.0f)" % [d._road(p.ground_pos, d.maze.stone_at()), Person.Mind.keys()[p.mind], p.health]
	for p in inquisitors(d):
		out += " elbow=%d" % elbow(d, p, AT_ELBOW)
	var pool: MightPool = ctx.rules.might
	var might := 0
	while might < int(pool.capacity) and pool.can_pay(might + 1):
		might += 1
	for p in court(d):
		out += " held(%.0f %s%s)" % [p.ground_pos.distance_to(d.maze.tree_at()), Person.Mind.keys()[p.mind], " breaker" if p == CUBE_KIT.breaker(d) else ""]
	return out + " soldiers=%d court=%d might=%d waves=%d" % [soldiers(d).size(), court(d).size(), might, d.parties_sent]


# --- ruin -- the dragon, the pillar of sun, the funnel, the bursts; one of them on each group, away from the chanters -----------------

static func act_ruin(bc, ctx: Dictionary) -> String:
	var head := _head(bc, ctx, "ruin")
	if head.done:
		return head.did
	var d: CubeDirector = ctx.d
	for m in marks(d):
		if worked(ctx, m, 9.0):
			continue
		var soon := GOD.road_ahead(m, 1.2)
		if clear(d, soon, 5.0) and cast(bc, ctx, "dragon", soon):
			note(ctx, m)
			return "dragon at %s" % words(m)
		if clear(d, soon, 4.0) and cast(bc, ctx, "tornado", soon):
			note(ctx, m)
			return "tornado at %s" % words(m)
		if clear(d, soon, 4.0) and cast(bc, ctx, "solaris", soon):
			note(ctx, m)
			return "solaris at %s" % words(m)
		if clear(d, soon, 8.0) and cast(bc, ctx, "scatter", soon):
			note(ctx, m)
			return "scatter at %s" % words(m)
	return ""


# --- death -- the plague takes a party, wraiths haunt an inquisitor near a door out of the maze, a body gets up and kills --------

static func act_death(bc, ctx: Dictionary) -> String:
	var head := _head(bc, ctx, "death")
	if head.done:
		return head.did
	var d: CubeDirector = ctx.d
	var walking: Variant = ctx.rules.live_fx("walker")
	var free: bool = walking == null or not walking.can_follow_up()
	if not free and walking.order == "wait":
		for m in marks(d) + soldiers(d):
			if walking.would_attack(m) and ctx.rules.recast(int(ctx.slots.walker), m.ground_pos, {"order": "attack", "foe": m}):
				return "the walker attacks %s" % words(m)
		var from: Vector2 = walking.walker.ground_pos
		for m in inquisitors(d):
			var to := d.snap(from.move_toward(m.ground_pos, 10.0))
			if from.distance_to(m.ground_pos) > 4.0 and ctx.rules.recast(int(ctx.slots.walker), to, {"order": "walk", "to": to}):
				return "the walker goes to meet %s" % words(m)
	# Wraiths first for a man just come in (he is out of the door at once), the plague for one the wraiths cannot send out.
	var rules: Rules = ctx.rules
	for m in marks(d):
		if not worked(ctx, m, 20.0) and door_road(d, m) <= NEAR_DOOR and cast(bc, ctx, "gravecall", m.ground_pos, {"to": m.ground_pos}):
			note(ctx, m)
			return "gravecall on %s" % words(m)
	for m in marks(d):
		if not worked(ctx, m, 20.0) and clear(d, m.ground_pos, 2.5) and cast(bc, ctx, "pestilence", m.ground_pos):
			note(ctx, m)
			return "pestilence on %s" % words(m)
	if free and rules.might.can_pay(8):
		for m in marks(d):
			var body: Vector2 = GOD.body_near(ctx.crowd, m.ground_pos, 5.0)
			if body != Vector2.INF and cast(bc, ctx, "walker", body, {"to": body}):
				return "a body gets up near %s" % words(m)
	if inquisitors(d).is_empty():
		return ""
	for s in CUBE_T1.ring_soldiers(d):
		if rules.might.can_pay(8) and cast(bc, ctx, "guise", d.maze.tree_at()):
			return "guise the chanters (a soldier at %s)" % words(s)
	return ""


# --- veil -- a sleeper is taken at once; one in the bearer's light is put to sleep first --------------------------------------

static func act_veil(bc, ctx: Dictionary) -> String:
	var head := _head(bc, ctx, "veil")
	if head.done:
		return head.did
	var d: CubeDirector = ctx.d
	# Only inquisitors are worth a veil (a hammering breaker is one man); those still awake first.
	var inqs := inquisitors(d)
	var men: Array[Person] = []
	men.assign(inqs.filter(func(p: Person) -> bool: return not p.is_asleep()) + inqs.filter(func(p: Person) -> bool: return p.is_asleep()))
	if men.is_empty():
		return ""
	var bearer := CUBE_KIT.bearer(d)
	var rules: Rules = ctx.rules
	for m in men:
		if m.is_asleep() and cast(bc, ctx, "dreamless", m.ground_pos):
			note(ctx, m)
			return "dreamless takes the sleepers at %s" % words(m)
	# In the dark Dreamless takes a whole group from the man clicked; in the lantern's light it takes that man alone, so the click is on the
	# inquisitor either way. Only a group that has set off: an order to march wakes a sleeper.
	for m in men:
		if not worked(ctx, m, 8.0) and set_off(d, m) and cast(bc, ctx, "dreamless", m.ground_pos):
			note(ctx, m)
			return "dreamless on %s" % words(m)
	# Between Dreamlesses, the Young Tree's order: its killers, then a knot laid to sleep.
	return CUBE_T2.act_veil(bc, ctx)


# --- passage -- the furnace door on his road, the whirlpool on a party, hounds at the ring, the mirror back to a door -----------------

static func act_passage(bc, ctx: Dictionary) -> String:
	var head := _head(bc, ctx, "passage")
	if head.done:
		return head.did
	var d: CubeDirector = ctx.d
	for m in marks(d):
		if worked(ctx, m, 8.0):
			continue
		var soon := GOD.road_ahead(m, 2.0)
		if clear(d, soon, 5.5) and cast(bc, ctx, "deep", soon):
			note(ctx, m)
			return "the deep under %s" % words(m)
		if clear(d, soon, 3.0) and cast(bc, ctx, "hellspark", soon):
			note(ctx, m)
			return "hellmouth before %s" % words(m)
		if clear(d, soon, 9.0) and cast(bc, ctx, "houndgate", soon):
			note(ctx, m)
			return "hound gate by %s" % words(m)
	for m in marks(d):
		var out := d.nearest_entrance(m.ground_pos)
		if out != Vector2.INF and not worked(ctx, m, 8.0):
			var ahead := GOD.road_ahead(m, 1.5)
			var way := (ahead - m.ground_pos).normalized() if ahead.distance_to(m.ground_pos) > 0.05 else Vector2.RIGHT
			if cast(bc, ctx, "mirror", ahead - way.rotated(PI * 0.5) * 2.0, {"dir": way.rotated(PI * 0.5), "length": 4.0, "to": d.snap(out)}):
				note(ctx, m)
				return "mirror %s back to the door" % words(m)
	return ""


# --- decree -- the line folds a party into its middle; the inquisitor is named a criminal, or bound to a soldier -----------------

static func act_decree(bc, ctx: Dictionary) -> String:
	var head := _head(bc, ctx, "decree")
	if head.done:
		return head.did
	var d: CubeDirector = ctx.d
	var rules: Rules = ctx.rules
	# Soldiers in the court stop the chant: they are cleared first.
	var held := court(d)
	if not held.is_empty() and d.believers.chanting() == 0:
		for m in held:
			if worked(ctx, m, 8.0):
				continue
			if cast(bc, ctx, "disorder", m.ground_pos):
				note(ctx, m)
				return "disorder in the court at %s" % words(m)
			var at := alone(d, m)
			if at != Vector2.INF and elbow(d, m, 3.5) >= 2 and cast(bc, ctx, "redefine", at, {"mode": "criminal"}):
				note(ctx, m)
				return "redefine %s in the court a criminal" % words(m)
	if held.size() >= 2 and d.believers.chanting() == 0 and rules.cooldown_left(int(ctx.slots.erase)) <= 0.0:
		var a: Vector2 = held[0].ground_pos
		var way := (held[1].ground_pos - a).normalized() if held[1].ground_pos.distance_to(a) > 0.1 else Vector2.RIGHT
		if line_clear(d, a - way * 2.0, a + way * 8.0, 1.6) and cast(bc, ctx, "erase", a - way * 2.0, {"dir": way, "to": a + way * 8.0}):
			return "erase the court at %s" % words(held[0])
	if rules.cooldown_left(int(ctx.slots.erase)) <= 0.0 and rules.might.can_pay(4):
		var line := best_line(d)
		# Two inquisitors within the law's reach and only one under the line: bind them first, and the fold takes both.
		if not line.is_empty() and int(line.inqs) == 1 and rules.might.can_pay(7):
			var one: Person = line.first
			for o in inquisitors(d):
				if o != one and o.ground_pos.distance_to(one.ground_pos) <= 9.0 and cast(bc, ctx, "bound", one.ground_pos, {"to": o.ground_pos}):
					return "bind %s to %s" % [words(one), words(o)]
		if not line.is_empty() and cast(bc, ctx, "erase", line.a, {"dir": line.way, "to": line.b}):
			note(ctx, line.first)
			return "erase across %s (%d inquisitors, %d men)" % [words(line.first), int(line.inqs), int(line.men)]
	# Between folds, the Young Tree's order.
	var cheap := CUBE_T2.act_decree(bc, ctx)
	if cheap != "":
		return cheap
	var men := inquisitors(d)
	if rules.might.can_pay(7) and not men.is_empty() and men[0].ground_pos.distance_to(d.maze.stone_at()) <= 6.0 and cast(bc, ctx, "disorder", men[0].ground_pos):
		return "disorder at %s" % words(men[0])
	return ""


# --- dominion -- the wave's last inquisitor first; the court's soldiers set to guard one of their own or on each other ----------
# Soldiers stay in the court until the wave's last inquisitor is dead, so nothing holds him while they stand there.

static func act_dominion(bc, ctx: Dictionary) -> String:
	var head := _head(bc, ctx, "dominion")
	if head.done:
		return head.did
	var d: CubeDirector = ctx.d
	var inqs := inquisitors(d)
	if inqs.size() == 1:
		var last := dom_kill(bc, ctx, inqs[0], 1)
		if last != "":
			return last
	for enough: int in [3, 2]:
		for m in inqs:
			if set_off(d, m) and elbow(d, m, AT_ELBOW) >= enough and cast(bc, ctx, "saint", m.ground_pos, {"mode": "sinner"}):
				note(ctx, m)
				return "name %s the sinner" % words(m)
	var held := court(d)
	if not held.is_empty():
		var did := dom_court(bc, ctx, held)
		if did != "":
			return did
	for m in inqs:
		var did := dom_kill(bc, ctx, m, 2)
		if did != "":
			return did
	var stone := d.maze.stone_at()
	for m in inqs:
		if m.ground_pos.distance_to(stone) > CUBE_T1.STONE_NEAR or not CUBE_T1._free(m):
			continue
		var out := d.nearest_entrance(m.ground_pos)
		if out != Vector2.INF and cast(bc, ctx, "whisper", m.ground_pos, {"target": m, "to": MindWhisperFx.clamp_to(ctx.crowd._grid, m.ground_pos, out)}):
			return "whisper %s away" % words(m)
		if held.is_empty() and clear(d, m.ground_pos, 5.0) and cast(bc, ctx, "wisp", m.ground_pos, {"mode": "enthrall"}):
			return "enthrall round the inquisitor at %s" % words(m)
	return ""


## A death for an inquisitor: the soldier beside him whispered onto him, the madness on him, the naming with `elbows` soldiers to strike.
static func dom_kill(bc, ctx: Dictionary, m: Person, elbows: int) -> String:
	var d: CubeDirector = ctx.d
	if worked(ctx, m, 8.0):
		return ""
	var reach: float = CUBE_T1.WHISPER_ATTACK if elbows == 1 else CUBE_T1.WHISPER_CLOSE
	var men := soldiers(d)
	var hand := CUBE_T1._nearest_free(men, m.ground_pos)
	if hand != null and hand.ground_pos.distance_to(m.ground_pos) <= reach and cast(bc, ctx, "whisper", hand.ground_pos, {"target": hand, "order": "attack", "foe": m}):
		note(ctx, m)
		return "whisper a soldier onto the inquisitor at %s" % words(m)
	if clear(d, m.ground_pos, 3.0) and cast(bc, ctx, "madness", m.ground_pos):
		note(ctx, m)
		return "madness on the inquisitor at %s" % words(m)
	if elbows == 1 and set_off(d, m) and elbow(d, m, AT_ELBOW) >= 1 and cast(bc, ctx, "saint", m.ground_pos, {"mode": "sinner"}):
		note(ctx, m)
		return "name %s the sinner" % words(m)
	return ""


## The court: a saint among two or more so they guard him instead of killing chanters; one set on another; the light, discord or the madness on
## them where no believer is near.
static func dom_court(bc, ctx: Dictionary, held: Array[Person]) -> String:
	var d: CubeDirector = ctx.d
	var best: Person = null
	var most := 0
	for c in held:
		if c.held_by_god() or c.mind == Person.Mind.COMPELLED:
			continue
		var n := 0
		for q in held:
			if q.ground_pos.distance_to(c.ground_pos) <= WillOWisp.ENTHRALL_R:
				n += 1
		if n > most:
			most = n
			best = c
	if best == null:
		return ""
	if most >= 2 and cast(bc, ctx, "saint", best.ground_pos, {"mode": "saint"}):
		return "saint: %d guard one of their own at %s" % [most, words(best)]
	var pair := CUBE_T1._pair(CUBE_T1.ring_soldiers(d), d)
	if not pair.is_empty() and cast(bc, ctx, "whisper", (pair[0] as Person).ground_pos, {"target": pair[0], "order": "attack", "foe": pair[1]}):
		return "whisper a soldier onto another in the court at %s" % words(pair[1])
	if most >= 2 and clear(d, best.ground_pos, 4.5) and cast(bc, ctx, "wisp", best.ground_pos, {"mode": "enthrall"}):
		return "enthrall the court at %s" % words(best)
	if clear(d, best.ground_pos, 2.0) and cast(bc, ctx, "discord", best.ground_pos):
		return "discord in the court at %s" % words(best)
	if clear(d, best.ground_pos, 3.0) and cast(bc, ctx, "madness", best.ground_pos):
		return "madness in the court at %s" % words(best)
	return ""
