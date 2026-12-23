extends RefCounted
## The scripted policies of the Cube's Tier 1 rite, the Sapling (Cube Awaken Task 12, spec §7.4, §12): `behaviour_check --scenario=cube_t1 --god=<type>:1`
## drafts the type's two Tier 1 keys and plays act_<type> through _scripted() every LOOK_FRAMES. In each Plan the gates of plan_gates() are raised, the open
## Believer Gate is set (free in Plan) and Begin is pressed; in the Fight the type works the party with its own two powers:
##   ruin     Smite the inquisitor in the maze, led ahead of his walk; Ember him when the bolt cools (he runs out burning); Ember a soldier at the ring.
##   death    Death Mark the inquisitor; Raise the fallen against the soldiers at the ring.
##   veil     Silent Doom the inquisitor; Blight him while the Doom cools (a sick man is out of the party).
##   passage  Windfall a line of stone across his road where he will be; Skylift him back down his road toward the entrance while the stone cools.
##   decree   Leaving Is Prohibited where the inquisitor will stand, then Breathing Is Prohibited inside it (the amber, GOD.cast_amber).
##   dominion Mind Whisper a soldier onto the inquisitor (the attack order); Whisper the inquisitor away from the stone; Discord the party's knot.
## Every type switches the open Believer Gate away from a blocker standing at it when it has the Might (the gate costs chamber.switch_cost). No luck: every
## choice here is a fixed rule on what the world shows. (No class_name: preloaded as CUBE_T1 by behaviour_check.gd and the tests.)

const GOD := preload("res://tools/dev/routes/god_t1.gd")

const FILLED := ["ruin", "passage", "veil", "decree", "death", "dominion"]

## The inquisitor is worked once he has walked this far from the entrance he came in by (the party sets off together; a man still in the lane is not "in the maze").
const IN_THE_MAZE := 3.0
## A soldier counts as at the ring when he is within this of the tree, as standing at the Believer Gate when within GATE_REACH of it.
const AT_RING := 6.0
const GATE_REACH := 4.0
## The inquisitor is whispered off the stone once he is within this of it.
const STONE_NEAR := 9.0
## A whispered soldier fights an inquisitor within this (MindWhisperFx.ATTACK_R).
const WHISPER_ATTACK := 5.5
## The soldier set on an inquisitor stands within this of him.
const WHISPER_CLOSE := 2.5
## Skylift is cast on an inquisitor once he is within this many units of the stone (road), so the lift is spent where it keeps him from lighting it.
const LIFT_NEAR := 30.0
## The Windfall's line lies across his road this far ahead of him (the stones fall WindfallFx.T_DROP after the cast).
const FALL_LEAD := 0.9
static var _gates := {}


## The gate slots raised in the Plan before a wave by `entrance` (0 west, 1 east): of the legal sets (at most `stones` slots, the tree still reachable)
## the one with the longest road from that entrance to the clearing, then the longer other road, then the lowest slots. Fixed by the layout, no luck; the
## same for every type. (First review: no set lengthens both roads, so the plan is made again for each wave.)
static func plan_gates(_type: String, entrance := 0) -> Array[int]:
	if not _gates.has(entrance):
		var chamber := CubeChamber.for_id(CubeChamber.T1)
		var maze := CubeMaze.of(chamber)
		var best: Array = []
		var best_road := -1
		var best_other := -1
		for set: Array in maze.legal_sets(chamber.stones):
			var steps := maze.steps_with(set)
			var road: int = steps[entrance]
			var other: int = steps[1 - entrance]
			if road > best_road or (road == best_road and other > best_other):
				best = set
				best_road = road
				best_other = other
		var picked: Array[int] = []
		for i in best:
			picked.append(int(i))
		_gates[entrance] = picked
	return (_gates[entrance] as Array[int]).duplicate()


# --- the night ------------------------------------------------------------------------------------------------------------------

## In the Plan: the gates of the coming wave up and the others down, the open Believer Gate set away from the entrance the next party comes in by, and Begin.
## The words name what was done; Begin is the act every Plan ends with.
static func plan(_bc, ctx: Dictionary, type: String) -> String:
	var d: CubeDirector = ctx.d
	var raised := PackedStringArray()
	var want := plan_gates(type, d.next_entrance())
	for i in d.raised.size():
		if d.raised[i] and not want.has(i):
			d.toggle_gate(i)
	for i in want:
		if not d.raised[i] and d.toggle_gate(i) == "":
			raised.append(str(i + 1))
	var gate := _far_gate(d)
	if gate != d.believers.open_gate:
		d.set_open_gate(gate)
	d.begin()
	return "plan: begin%s" % ((" with gates up %s" % ",".join(raised)) if not raised.is_empty() else "")


## The Believer Gate whose road from the next party's entrance is longest (its blockers have the longest way to it).
static func _far_gate(d: CubeDirector) -> int:
	var from := d.maze.entrance_spawns()[d.next_entrance()]
	var best := d.believers.open_gate
	var best_len := -1.0
	for k in d.maze.believer_gates().size():
		var len := d._road(from, d.maze.believer_gates()[k])
		if len > best_len + 0.0001:
			best_len = len
			best = k
	return best


## The Fight's common first move: the Believer Gate moved off a blocker when the god can pay. "" when nothing was done.
static func gate_switch(ctx: Dictionary) -> String:
	var d: CubeDirector = ctx.d
	var party := d.party()
	var rules: Rules = ctx.rules
	if party == null or d.maze.believer_gates().size() < 2 or rules.might == null or not rules.might.can_pay(d.chamber.switch_cost):
		return ""
	var open := d.maze.believer_gates()[d.believers.open_gate]
	var blocked := false
	for s in soldiers_of(d):
		if s.ground_pos.distance_to(open) <= GATE_REACH:
			blocked = true
	if not blocked:
		return ""
	var other := 1 - d.believers.open_gate
	d.set_open_gate(other)
	return "switch the believer gate to %d" % (other + 1)


## The inquisitor to work now: of every group's, in the maze and walking (set off from his lane), the one with the shortest road to the stone; else null.
static func hunted(d: CubeDirector) -> Person:
	var best: Person = null
	var best_road := INF
	for g in d.parties():
		if not g.inquisitor_here():
			continue
		var inq := g.inquisitor
		if d.maze.entrance_spawns().any(func(spawn: Vector2) -> bool: return inq.ground_pos.distance_to(spawn) <= IN_THE_MAZE):
			continue
		var road := d._road(inq.ground_pos, d.maze.stone_at())
		if road >= 0.0 and road < best_road - 0.0001:
			best_road = road
			best = inq
	return best


## The soldiers still in the maze.
static func soldiers_of(d: CubeDirector) -> Array[Person]:
	var out: Array[Person] = []
	for g in d.parties():
		for p in g.members():
			if p != g.inquisitor:
				out.append(p)
	return out


## The party's soldiers on the ring round the tree and the nearest seated believer is at least `clear` from them.
static func ring_soldiers(d: CubeDirector) -> Array[Person]:
	var out: Array[Person] = []
	for s in soldiers_of(d):
		if s.ground_pos.distance_to(d.maze.tree_at()) <= AT_RING:
			out.append(s)
	return out


static func ready(bc, ctx: Dictionary, key: String) -> bool:
	return bc._slot_ready(ctx.rules, ctx.slots, key)


## The way he is walking (unit vector; to the right when he stands).
static func heading(p: Person) -> Vector2:
	var ahead := GOD.road_ahead(p, 1.0)
	var v := ahead - p.ground_pos
	return v.normalized() if v.length() > 0.05 else Vector2.RIGHT


static func _cast(ctx: Dictionary, key: String, at: Vector2, extra := {}) -> bool:
	return ctx.rules.cast(int(ctx.slots[key]), at, extra) != null


static func _words(p: Person) -> String:
	return "(%.1f, %.1f)" % [p.ground_pos.x, p.ground_pos.y]


## The common head of every Fight look: nothing in a won or lost night, the Plan's work in Plan, else the Believer Gate's switch, else "" for the type's own moves.
static func _head(bc, ctx: Dictionary, type: String) -> Dictionary:
	var d: CubeDirector = ctx.d
	if d == null or d.phase == CubeDirector.Phase.WON or d.phase == CubeDirector.Phase.LOST:
		return {"done": true, "did": ""}
	if d.phase == CubeDirector.Phase.PLAN:
		return {"done": true, "did": plan(bc, ctx, type)}
	var sw := gate_switch(ctx)
	if sw != "":
		return {"done": true, "did": sw}
	return {"done": false, "did": ""}


# --- ruin -----------------------------------------------------------------------------------------------------------------------

static func act_ruin(bc, ctx: Dictionary) -> String:
	var head := _head(bc, ctx, "ruin")
	if head.done:
		return head.did
	var d: CubeDirector = ctx.d
	var inq := hunted(d)
	if inq != null:
		if ready(bc, ctx, "smite") and _cast(ctx, "smite", GOD.road_ahead(inq, SmiteFx.T_STRIKE)):
			return "smite the inquisitor at %s" % _words(inq)
		if ready(bc, ctx, "ember") and _cast(ctx, "ember", inq.ground_pos):
			return "ember the inquisitor at %s" % _words(inq)
	if ready(bc, ctx, "ember"):
		for s in ring_soldiers(d):
			if _clear_of_believers(d, s.ground_pos, 1.6) and _cast(ctx, "ember", s.ground_pos):
				return "ember a soldier at the ring %s" % _words(s)
	return ""


## No seated or walking believer within `r` of `at`.
static func _clear_of_believers(d: CubeDirector, at: Vector2, r: float) -> bool:
	for b in d.believers.all():
		if b.ground_pos.distance_to(at) <= r:
			return false
	return true


# --- death ----------------------------------------------------------------------------------------------------------------------

static func act_death(bc, ctx: Dictionary) -> String:
	var head := _head(bc, ctx, "death")
	if head.done:
		return head.did
	var d: CubeDirector = ctx.d
	var inq := hunted(d)
	if inq != null and not DeathMarkFx.is_marked(inq) and ready(bc, ctx, "deathmark") and _cast(ctx, "deathmark", inq.ground_pos):
		return "death mark the inquisitor at %s" % _words(inq)
	if ready(bc, ctx, "raise"):
		for s in ring_soldiers(d):
			var body: Vector2 = GOD.body_near(ctx.crowd, s.ground_pos, 3.0)
			if body != Vector2.INF and _clear_of_believers(d, body, 1.2) and _cast(ctx, "raise", body):
				return "raise the fallen against a soldier at the ring"
	return ""


# --- veil -----------------------------------------------------------------------------------------------------------------------

static func act_veil(bc, ctx: Dictionary) -> String:
	var head := _head(bc, ctx, "veil")
	if head.done:
		return head.did
	var d: CubeDirector = ctx.d
	var inq := hunted(d)
	if inq == null:
		return ""
	if ready(bc, ctx, "doom") and _cast(ctx, "doom", GOD.road_ahead(inq, SilentDoom.T_STRIKE)):
		return "doom the inquisitor at %s" % _words(inq)
	if not inq.home_sick and ready(bc, ctx, "blight") and _cast(ctx, "blight", inq.ground_pos):
		return "blight the inquisitor at %s" % _words(inq)
	return ""


# --- passage --------------------------------------------------------------------------------------------------------------------

static func act_passage(bc, ctx: Dictionary) -> String:
	var head := _head(bc, ctx, "passage")
	if head.done:
		return head.did
	var d: CubeDirector = ctx.d
	# The inquisitor first; with him gone (or lifted out of sight) the soldiers still in the maze, who walk out the long way: a player ends the party
	# sooner by working them than by watching them go.
	var inq := hunted(d)
	if inq == null and d.parties().any(func(g: CubeParty) -> bool: return g.inquisitor_here()):
		return ""  # the party is still setting off from its lane
	# A soldier on the ring is lifted off it first (he kills chanters there; the stones would fall on them too); then the inquisitor, then the rest.
	var ring := ring_soldiers(d)
	if not ring.is_empty() and ready(bc, ctx, "skylift"):
		var out_r := d.nearest_entrance(ring[0].ground_pos)
		if out_r != Vector2.INF:
			var did_r := String(GOD.lift_out(bc, ctx, ring[0], func(_from: Vector2) -> Vector2: return d.snap(out_r), false))
			if did_r != "":
				return "skylift a soldier off the ring %s" % did_r
	var marks: Array[Person] = []
	if inq != null:
		marks.append(inq)
	for s in soldiers_of(d):
		if not ring.has(s):
			marks.append(s)
	if marks.is_empty():
		return ""
	if ready(bc, ctx, "windfall"):
		for m in marks:
			var at := GOD.road_ahead(m, WindfallFx.T_DROP + FALL_LEAD - 0.5)
			var across := heading(m).rotated(PI * 0.5)
			if _cast(ctx, "windfall", at, {"dir": across, "mode": "stone"}):
				return "windfall across the %s's road at %s" % ["inquisitor" if m == inq else "soldier", _words(m)]
	if ready(bc, ctx, "skylift"):
		for m in marks:
			var out := d.nearest_entrance(m.ground_pos)
			if out == Vector2.INF:
				continue
			var did := String(GOD.lift_out(bc, ctx, m, func(_from: Vector2) -> Vector2: return d.snap(out)))
			if did != "":
				return "skylift the %s toward the entrance %s" % ["inquisitor" if m == inq else "soldier", did]
	return ""


# --- decree ---------------------------------------------------------------------------------------------------------------------

static func act_decree(bc, ctx: Dictionary) -> String:
	var head := _head(bc, ctx, "decree")
	if head.done:
		return head.did
	var d: CubeDirector = ctx.d
	var breath := String(GOD.amber_breath(bc, ctx))
	if breath != "":
		return breath
	if GOD.amber_pending(ctx):
		return ""
	var inq := hunted(d)
	if inq == null:
		return ""
	var who: Array = [inq]
	for s in soldiers_of(d):
		if s.ground_pos.distance_to(inq.ground_pos) <= 1.5 and who.size() < 3:
			who.append(s)
	var aim: Dictionary = GOD.amber_aim(ctx.crowd, GOD.road_ahead(inq, NoLeaveFx.T_SEAL), who)
	if GOD.cast_amber(bc, ctx, aim.at, who):
		return "leaving is prohibited where the inquisitor will stand %s" % _words(inq)
	return ""


# --- dominion -------------------------------------------------------------------------------------------------------------------

static func act_dominion(bc, ctx: Dictionary) -> String:
	var head := _head(bc, ctx, "dominion")
	if head.done:
		return head.did
	var d: CubeDirector = ctx.d
	var inq := hunted(d)
	var soldiers := soldiers_of(d)
	if ready(bc, ctx, "whisper"):
		# 1. The inquisitor beside the stone is whispered off it (a whispered man lights nothing).
		if inq != null and not inq.shaken() and inq.mind != Person.Mind.WHISPERED and inq.ground_pos.distance_to(d.maze.stone_at()) <= STONE_NEAR:
			var out := d.nearest_entrance(inq.ground_pos)
			if out != Vector2.INF and _cast(ctx, "whisper", inq.ground_pos, {"target": inq, "to": MindWhisperFx.clamp_to(ctx.crowd._grid, inq.ground_pos, out)}):
				return "whisper the inquisitor off the stone at %s" % _words(inq)
		# 2. A soldier set on the inquisitor (the attack order): a cleric dies of the soldier's blows, and the party is broken with him.
		#    The nearest one: they all walk at one pace, so a man several steps behind never catches him.
		if inq != null:
			var hand := _nearest_free(soldiers, inq.ground_pos)
			if hand != null and hand.ground_pos.distance_to(inq.ground_pos) <= WHISPER_CLOSE \
					and _cast(ctx, "whisper", hand.ground_pos, {"target": hand, "order": "attack", "foe": inq}):
				return "whisper a soldier onto the inquisitor at %s" % _words(inq)
		# 3. At the ring, a soldier set on another soldier (one fewer to kill chanters while it lasts).
		var pair := _pair(ring_soldiers(d), d)
		if not pair.is_empty() and _cast(ctx, "whisper", (pair[0] as Person).ground_pos, {"target": pair[0], "order": "attack", "foe": pair[1]}):
			return "whisper a soldier onto another at the ring %s" % _words(pair[0])
		# 4. The inquisitor walked off his road.
		if inq != null and _free(inq):
			var out2 := d.nearest_entrance(inq.ground_pos)
			if out2 != Vector2.INF and _cast(ctx, "whisper", inq.ground_pos, {"target": inq, "to": MindWhisperFx.clamp_to(ctx.crowd._grid, inq.ground_pos, out2)}):
				return "whisper the inquisitor back toward the entrance at %s" % _words(inq)
	if ready(bc, ctx, "discord"):
		var knot := _knot(d)
		if knot != Vector2.INF and _cast(ctx, "discord", knot):
			return "discord the party at (%.1f, %.1f)" % [knot.x, knot.y]
	return ""


## Can hear a whisper now: not shaking the last one off and not whispered.
static func _free(p: Person) -> bool:
	return is_instance_valid(p) and p.is_alive() and not p.shaken() and p.mind != Person.Mind.WHISPERED


## The one of `men` who can hear a whisper and stands nearest `at`, or null.
static func _nearest_free(men: Array[Person], at: Vector2) -> Person:
	var best: Person = null
	for s in men:
		if _free(s) and (best == null or s.ground_pos.distance_to(at) < best.ground_pos.distance_to(at) - 0.0001):
			best = s
	return best


## Two soldiers within a whisper's attack reach of each other, the pair nearest the tree first ([attacker, foe]); [] for none.
static func _pair(soldiers: Array[Person], d: CubeDirector) -> Array:
	var best := []
	var best_d := INF
	for a in soldiers:
		if not _free(a):
			continue
		for b in soldiers:
			if b == a or not b.is_alive() or b.mind == Person.Mind.WHISPERED or a.ground_pos.distance_to(b.ground_pos) > WHISPER_ATTACK:
				continue
			var dist := a.ground_pos.distance_to(d.maze.tree_at())
			if dist < best_d - 0.0001:
				best_d = dist
				best = [a, b]
	return best


## The party's densest knot of three or more within a discord's reach, else Vector2.INF.
static func _knot(d: CubeDirector) -> Vector2:
	var men := d.marchers()
	var best := Vector2.INF
	var best_n := 2
	for p in men:
		var n := 0
		for q in men:
			if p.ground_pos.distance_to(q.ground_pos) <= DiscordFx.DISCORD_R:
				n += 1
		if n > best_n:
			best_n = n
			best = p.ground_pos
	return best


# --- the report line ------------------------------------------------------------------------------------------------------------

## `growth=%d lit=%s party=%d/%d chanting=%d reserve=%d phase=%s`: the tree's percent, whether the stone burns, the party's members left / its size, the chanters
## seated, the reserve and the director's phase.
static func state(_bc, ctx: Dictionary) -> String:
	var d: CubeDirector = ctx.d
	if d == null or d.growth == null:
		return "growth=0 lit=false party=0/0 chanting=0 reserve=0 phase=none"
	var party := d.party()
	var left := d.marchers().size()
	var size := 0
	if party != null:
		for g in d.chamber.groups_at(maxi(d.parties_sent - 1, 0)):
			size += 1 + int(g.soldiers)
	return "growth=%d lit=%s party=%d/%d chanting=%d reserve=%d phase=%s" % [int(d.growth.value), str(d.lit()).to_lower(), left, size,
		d.believers.chanting(), d.believers.reserve, CubeDirector.Phase.keys()[d.phase].to_lower()]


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


## The no-op player: presses Begin in every Plan, and nothing else (a player who does nothing but start).
static func act_none(_bc, ctx: Dictionary) -> String:
	var d: CubeDirector = ctx.d
	if d != null and d.phase == CubeDirector.Phase.PLAN:
		d.begin()
		return "plan: begin"
	return ""
