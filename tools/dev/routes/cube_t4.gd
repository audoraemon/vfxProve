extends RefCounted
## The scripted policies of the Cube's Tier 4 rite, The Ancient Tree (higher Awakens Task 18): `behaviour_check --scenario=cube_t4 --god=<type>:4`
## brings CUBE_KIT.loadout() (the type's whole tree, level 1) and plays act(type) every LOOK_FRAMES. In each Plan the gates for the coming wave's doors are
## raised, the open Believer Gate is set farthest from them and Begin is pressed. In the Fight:
##   ruin      Cinderfall, Tsunami, Dragonfire on the thickest knot with an inquisitor; Solaris across his road; Scatter.
##   death     The Gate Below, Pale Reign on a whole group; the Walking Corpse on the inquisitors, then the soldiers; Gravecall near the stone;
##             between them the Young Tree's casts.
##   veil      Shadow Play on the knot (the soldiers' shadows fade), Dreamless on the sleeping or unlit inquisitor, Dread on a far knot.
##   passage   Door to the Deep on his road, Hellmouth Spark under him, The Folded Ward round the knot, Mirrorfold back to his door.
##   decree    The breath after its amber; Fenced Rule (no arms) round the tree while believers chant; Bound in Law on two inquisitors;
##             Erasing Distance, Eminent Domain; between them the Young Tree's casts.
##   dominion  Sacred Sanctuary and Saint on those at the tree; between them the Young Tree's casts.
## Ruin and Death aim where no other marcher sees once the Gaze passes WATCHED. No random number: every choice reads what the screen shows.
## death's, decree's and dominion's cheap casts are cube_t2.gd's (with god_t1.gd's helpers): an edit there moves their rows.
## Death and decree never move the Believer Gate in the Fight: the switch's 6 Might is what their casts against the men at the tree need.
## _seen(at, r) asks only marchers farther than `r` (those in the blast are not witnesses); CubeKit.unseen(p) asks every marcher but `p`.
## (No class_name: loaded by cube_kit.gd.)

const GOD := preload("res://tools/dev/routes/god_t1.gd")
const KIT_PATH := "res://tools/dev/routes/cube_kit.gd"
## The Young Tree's policies: the cheap casts death, decree and dominion make between their big ones.
const T2_PATH := "res://tools/dev/routes/cube_t2.gd"

const FILLED := ["ruin", "passage", "veil", "decree", "death", "dominion"]

## Gaze from which a killing god looks for an unwitnessed death.
const WATCHED := 70.0
## A soldier this near the tree is at the chanters.
const AT_RING := 8.0
## The believer switch is made only with this much Might to spare beside its cost.
const SPARE := 2.0
## Seconds from the dragon's cast to its breath.
const DRAGON_LEAD := 4.0
## This near the stone or the tree by road, a marcher is about to do harm.
const NEAR_STONE := 16.0
const DIRS := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(0.7071, 0.7071), Vector2(-0.7071, 0.7071),
	Vector2(0.7071, -0.7071), Vector2(-0.7071, -0.7071)]


static func _kit() -> GDScript:
	return load(KIT_PATH) as GDScript


## `type`'s Tier 1 and 2 casts, in the Young Tree's order (ruling C21).
static func _cheap(type: String, bc, ctx: Dictionary) -> String:
	return String((load(T2_PATH) as GDScript).call("act_%s" % type, bc, ctx))


static func plan(_bc, ctx: Dictionary, _type: String) -> String:
	var d: CubeDirector = ctx.d
	var want: Array[int] = _kit().plan_gates(d.chamber.id, d.next_entrances())
	var raised := PackedStringArray()
	for i in d.raised.size():
		if d.raised[i] and not want.has(i):
			d.toggle_gate(i)
	for i in want:
		if not d.raised[i] and d.toggle_gate(i) == "":
			raised.append(str(i + 1))
	var gate: int = _kit().far_gate(d)
	if gate != d.believers.open_gate:
		d.set_open_gate(gate)
	d.begin()
	return "plan: begin%s" % ((" with gates up %s" % ",".join(raised)) if not raised.is_empty() else "")


## The Plan's work, or (where `switch`) the Believer Gate moved when believers wait behind a guard and the Might is there; {"done", "did"}.
static func _head(bc, ctx: Dictionary, type: String, switch := true) -> Dictionary:
	var d: CubeDirector = ctx.d
	if d == null or d.phase == CubeDirector.Phase.WON or d.phase == CubeDirector.Phase.LOST:
		return {"done": true, "did": ""}
	if d.phase == CubeDirector.Phase.PLAN:
		return {"done": true, "did": plan(bc, ctx, type)}
	var rules: Rules = ctx.rules
	if switch and d.believers.waiting() > 0 and rules.might != null and rules.might.can_pay(d.chamber.switch_cost + SPARE):
		var sw: String = _kit().gate_switch(ctx)
		if sw != "":
			return {"done": true, "did": sw}
	return {"done": false, "did": ""}


static func ready(bc, ctx: Dictionary, key: String) -> bool:
	return bc._slot_ready(ctx.rules, ctx.slots, key)


static func _cast(ctx: Dictionary, key: String, at: Vector2, extra := {}) -> bool:
	return ctx.rules.cast(int(ctx.slots[key]), at, extra) != null


static func _words(at: Vector2) -> String:
	return "(%.1f, %.1f)" % [at.x, at.y]


## The inquisitors on their feet, the one nearest the stone by road first.
static func inquisitors(d: CubeDirector) -> Array[Person]:
	var rows: Array[Dictionary] = []
	for g in d.parties():
		if g.inquisitor_here():
			var road := d._road(g.inquisitor.ground_pos, d.maze.stone_at())
			rows.append({"p": g.inquisitor, "road": road if road >= 0.0 else 100000.0})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.road) < float(b.road) - 0.0001)
	var out: Array[Person] = []
	for r in rows:
		out.append(r.p)
	return out


## What a marcher is worth to a cast: the inquisitor most, then a hammering breaker, a soldier at the chanters and (`lamp`) the bearer.
static func worth(d: CubeDirector, p: Person, lamp: float) -> float:
	for g in d.parties():
		if g.inquisitor == p:
			return 5.0
	if p == _kit().bearer(d):
		return 1.0 + lamp
	var breaker := d.rule(&"breaker") as CubeBreaker
	if breaker != null and breaker.breaks_in() >= 0.0 and p == _kit().breaker(d):
		return 4.0
	return 2.0 if p.ground_pos.distance_to(d.maze.tree_at()) <= AT_RING else 1.0


## Seconds of the Fight so far (dawn's clock stands still in a Plan).
static func _now(ctx: Dictionary) -> float:
	return -(ctx.rules as Rules).time_left


## Marks the marchers a slow cast is about to take, so no second big cast is spent on them for `seconds`.
static func _doom(ctx: Dictionary, at: Vector2, r: float, seconds: float) -> void:
	var d: CubeDirector = ctx.d
	var doomed: Dictionary = ctx.memo.get("doomed", {})
	for p in d.marchers():
		if p.ground_pos.distance_to(at) <= r:
			doomed[p.get_instance_id()] = _now(ctx) + seconds
	ctx.memo["doomed"] = doomed


## The ids still under a cast marked by _doom().
static func _spent(ctx: Dictionary) -> Dictionary:
	var out := {}
	var doomed: Dictionary = ctx.memo.get("doomed", {})
	for id: int in doomed:
		if float(doomed[id]) > _now(ctx):
			out[id] = true
	return out


## Each marcher not in `spent` as {"p", "at" (where he will be in `lead` s), "w", "inq"}.
static func _rows(d: CubeDirector, lead: float, lamp: float, spent := {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var inqs := inquisitors(d)
	for p in d.marchers():
		if spent.has(p.get_instance_id()):
			continue
		var at: Vector2 = GOD.road_ahead(p, lead) if p.has_goal() else p.ground_pos
		out.append({"p": p, "at": at, "w": worth(d, p, lamp), "inq": inqs.has(p)})
	return out


static func _gaze(d: CubeDirector) -> float:
	var g := d.rule(&"gaze") as CubeGaze
	return g.value if g != null else 0.0


## Whether a marcher farther than `r` from `at` would see a death there.
static func _seen(d: CubeDirector, at: Vector2, r: float) -> bool:
	var g := d.rule(&"gaze") as CubeGaze
	if g == null:
		return false
	return d.marchers().any(func(w: Person) -> bool: return w.ground_pos.distance_to(at) > r and g._sees(d, w, at))


static func _believers_in(d: CubeDirector, at: Vector2, r: float) -> int:
	var n := 0
	for b in d.believers.all():
		if b.ground_pos.distance_to(at) <= r:
			n += 1
	return n


## The best circle of radius `r` over the marchers where they will be: {"at", "score", "inq", "n"}; a believer within `keep` costs 4.
static func knot(d: CubeDirector, r: float, lead: float, keep: float, lamp := 0.0, unseen := false, spent := {}) -> Dictionary:
	var rows := _rows(d, lead, lamp, spent)
	var best := {}
	var hidden := {}
	for c in rows:
		var at: Vector2 = c.at
		var score := -4.0 * _believers_in(d, at, keep)
		var inq := false
		var n := 0
		for row in rows:
			if (row.at as Vector2).distance_to(at) <= r:
				score += float(row.w)
				inq = inq or bool(row.inq)
				n += 1
		var found := {"at": at, "score": score, "inq": inq, "n": n}
		if best.is_empty() or score > float(best.score) + 0.0001:
			best = found
		if unseen and _gaze(d) >= WATCHED and not _seen(d, at, r) and (hidden.is_empty() or score > float(hidden.score) + 0.0001):
			hidden = found
	return hidden if not hidden.is_empty() and float(hidden.score) > 0.0 else best


## The best strip `length` by `half` each side from a marcher along one of eight ways: {"at", "to", "dir", "score", "inq", "n"}.
static func strip(d: CubeDirector, length: float, half: float, lead: float, keep: float, spent := {}) -> Dictionary:
	var rows := _rows(d, lead, 0.0, spent)
	var best := {}
	for c in rows:
		for dir: Vector2 in DIRS:
			var from: Vector2 = (c.at as Vector2) - dir * minf(0.5, length * 0.1)
			var score := 0.0
			var inq := false
			var n := 0
			for row in rows:
				var off: Vector2 = (row.at as Vector2) - from
				var along := off.dot(dir)
				if along >= 0.0 and along <= length and absf(off.cross(dir)) <= half:
					score += float(row.w)
					inq = inq or bool(row.inq)
					n += 1
			for b in d.believers.all():
				var off2: Vector2 = b.ground_pos - from
				var along2 := off2.dot(dir)
				if along2 >= -keep and along2 <= length + keep and absf(off2.cross(dir)) <= half + keep:
					score -= 4.0
			if best.is_empty() or score > float(best.score) + 0.0001:
				best = {"at": from, "to": from + dir * length, "dir": dir, "score": score, "inq": inq, "n": n}
	return best


## Worth a big cast: an inquisitor in it, or three men.
static func _good(k: Dictionary) -> bool:
	return not k.is_empty() and float(k.score) > 0.0 and (bool(k.inq) or int(k.n) >= 3)


## Whether the knot or strip is the sight a big cast waits for: a whole group standing together, or (with no group still to come and few left) an inquisitor.
static func _whole(d: CubeDirector, k: Dictionary) -> bool:
	return _good(k) and (int(k.n) >= 4 or (bool(k.inq) and d.next_group_in() < 0.0))


static func state(_bc, ctx: Dictionary) -> String:
	var d: CubeDirector = ctx.d
	if d == null or d.growth == null:
		return "growth=0 lit=false marchers=0 inquisitors=0 chanting=0 reserve=0 gaze=0 might=0 wave=0 phase=none"
	var rules: Rules = ctx.rules
	return "growth=%d lit=%s marchers=%d inquisitors=%d chanting=%d reserve=%d gaze=%d might=%d wave=%d phase=%s" % [int(d.growth.value),
		str(d.lit()).to_lower(), d.marchers().size(), inquisitors(d).size(), d.believers.chanting(), d.believers.reserve, int(_gaze(d)),
		rules.might.whole() if rules.might != null else 0, d.parties_sent, CubeDirector.Phase.keys()[d.phase].to_lower()]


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


# --- ruin -----------------------------------------------------------------------------------------------------------------------

static func act_ruin(bc, ctx: Dictionary) -> String:
	var head := _head(bc, ctx, "ruin")
	if head.done:
		return head.did
	var d: CubeDirector = ctx.d
	var inqs := inquisitors(d)
	if inqs.is_empty() and d.marchers().size() < 3:
		return ""
	if ready(bc, ctx, "cinder"):
		var c := knot(d, 4.0, 2.5, 6.0, 0.0, true, _spent(ctx))
		if _good(c) and _cast(ctx, "cinder", c.at):
			_doom(ctx, c.at, 5.8, 8.0)
			return "cinderfall on %d at %s" % [c.n, _words(c.at)]
	if ready(bc, ctx, "tsunami"):
		var s := strip(d, 6.5, 4.0, 2.5, 0.5, _spent(ctx))
		if _good(s) and _cast(ctx, "tsunami", s.at, {"dir": s.dir, "to": s.to}):
			_doom(ctx, (s.at as Vector2) + (s.dir as Vector2) * 3.0, 4.0, 6.0)
			return "tsunami over %d from %s" % [s.n, _words(s.at)]
	if ready(bc, ctx, "dragon"):
		# The dragon breathes toward +x: it rises five units behind the knot.
		var k := knot(d, 2.0, DRAGON_LEAD, 0.0, 0.0, true, _spent(ctx))
		if _good(k):
			var at: Vector2 = (k.at as Vector2) - Vector2(5.0, 0.0)
			if _believers_in(d, k.at, 5.0) == 0 and _cast(ctx, "dragon", at):
				return "dragonfire over %d at %s" % [k.n, _words(k.at)]
	if ready(bc, ctx, "solaris") and not inqs.is_empty():
		var at: Vector2 = GOD.road_ahead(inqs[0], 3.0)
		if _believers_in(d, at, 5.0) == 0 and _cast(ctx, "solaris", at):
			return "solaris across the inquisitor's road at %s" % _words(at)
	if ready(bc, ctx, "scatter"):
		var k2 := knot(d, 3.0, 2.0, 7.0, 0.0, true)
		if _good(k2) and _cast(ctx, "scatter", k2.at):
			return "scatter over %d at %s" % [k2.n, _words(k2.at)]
	return ""


# --- death ----------------------------------------------------------------------------------------------------------------------

static func act_death(bc, ctx: Dictionary) -> String:
	var head := _head(bc, ctx, "death", false)
	if head.done:
		return head.did
	var d: CubeDirector = ctx.d
	var inqs := inquisitors(d)
	var order := _walk_the_dead(ctx)
	if order != "":
		return order
	if inqs.is_empty() and d.marchers().size() < 3:
		return _cheap("death", bc, ctx)
	var keep := 6.5 if d.believers.chanting() > 0 else 0.0
	if ready(bc, ctx, "gatebelow"):
		var k := knot(d, 5.0, 1.0, keep, 0.0, true, _spent(ctx))
		if _whole(d, k) and _cast(ctx, "gatebelow", k.at):
			_doom(ctx, k.at, 6.0, 12.0)
			return "the gate below under %d at %s" % [k.n, _words(k.at)]
	if ready(bc, ctx, "pale"):
		var k2 := knot(d, 8.0, 1.0, keep + 4.0 if keep > 0.0 else 0.0, 0.0, true, _spent(ctx))
		if _whole(d, k2) and int(k2.n) >= 4 and _cast(ctx, "pale", k2.at):
			_doom(ctx, k2.at, 10.0, 16.0)
			return "pale reign over %d at %s" % [k2.n, _words(k2.at)]
	if ready(bc, ctx, "walker"):
		for p in _prey(d):
			var body: Vector2 = GOD.body_near(ctx.crowd, p.ground_pos, 9.0)
			if body != Vector2.INF and not _spent(ctx).has(p.get_instance_id()) and _cast(ctx, "walker", body, {"to": p.ground_pos}):
				return "the walking corpse rises at %s" % _words(body)
	if ready(bc, ctx, "gravecall"):
		var lamp: Person = _kit().bearer(d)
		for p in inqs:
			var lit := lamp != null and p.ground_pos.distance_to(lamp.ground_pos) <= CubeBearer.RADIUS
			if d._road(p.ground_pos, d.maze.stone_at()) <= NEAR_STONE and not lit and not _spent(ctx).has(p.get_instance_id()) \
					and p.mind != Person.Mind.PANIC and p.mind != Person.Mind.FLEE:
				var at: Vector2 = GOD.road_ahead(p, 1.0)
				if _believers_in(d, at, 4.0) == 0 and _cast(ctx, "gravecall", at, {"to": at}):
					return "gravecall on the inquisitor at %s" % _words(at)
	return _cheap("death", bc, ctx)


## Whom a quiet killer goes for: an inquisitor at the stone, then (while any chant) the soldiers at the tree, then the other inquisitors.
static func _prey(d: CubeDirector) -> Array[Person]:
	var tree := d.maze.tree_at()
	var inqs := inquisitors(d)
	var out: Array[Person] = []
	for p in inqs:
		if d._road(p.ground_pos, d.maze.stone_at()) <= NEAR_STONE * 0.5:
			out.append(p)
	if d.believers.chanting() > 0:
		for p in d.marchers():
			if not inqs.has(p) and p.ground_pos.distance_to(tree) <= AT_RING:
				out.append(p)
	for p in inqs:
		if not out.has(p):
			out.append(p)
	return out


## The walking corpse, standing with nothing to do: sent to kill the first of its prey in reach, else walked toward the first.
static func _walk_the_dead(ctx: Dictionary) -> String:
	var d: CubeDirector = ctx.d
	var rules: Rules = ctx.rules
	var slot := int(ctx.slots.get("walker", -1))
	if slot < 0 or not rules.can_recast(slot):
		return ""
	var fx := rules.live_fx("walker") as WalkingCorpseFx
	if fx == null or fx.order == "attack" or fx.t < WalkingCorpseFx.T_RISE:
		return ""
	var from := fx.walker.ground_pos
	var prey := _prey(d)
	for p in prey:
		if from.distance_to(p.ground_pos) <= WalkingCorpseFx.ATTACK_R and rules.recast(slot, from, {"order": "attack", "foe": p}):
			return "the corpse goes for the man at %s" % _words(p.ground_pos)
	if prey.is_empty():
		return ""
	var toward := d.snap(from.move_toward(prey[0].ground_pos, WalkingCorpseFx.ORDER_REACH - 1.0))
	if fx.order == "wait" and toward.distance_to(from) > 2.0 and rules.recast(slot, from, {"order": "walk", "to": toward}):
		return "the corpse walks on to %s" % _words(toward)
	return ""


# --- veil -----------------------------------------------------------------------------------------------------------------------

static func act_veil(bc, ctx: Dictionary) -> String:
	var head := _head(bc, ctx, "veil")
	if head.done:
		return head.did
	var d: CubeDirector = ctx.d
	var inqs := inquisitors(d)
	if inqs.is_empty() and d.marchers().size() < 3:
		return ""
	if ready(bc, ctx, "dreamless"):
		for p in inqs:
			if (p.is_asleep() or p.is_shadow()) and _cast(ctx, "dreamless", p.ground_pos):
				return "dreamless takes the sleeping inquisitor at %s" % _words(p.ground_pos)
	if ready(bc, ctx, "shadowplay"):
		var k := knot(d, 5.0, 1.0, 7.0, 3.0)
		if _good(k) and int(k.n) >= 3 and _cast(ctx, "shadowplay", k.at):
			return "shadow play over %d at %s" % [k.n, _words(k.at)]
	if ready(bc, ctx, "dreamless"):
		var lamp: Person = _kit().bearer(d)
		for p in inqs:
			var lit := lamp != null and p.ground_pos.distance_to(lamp.ground_pos) <= CubeBearer.RADIUS + 1.0
			if not lit and _believers_in(d, p.ground_pos, 3.0) == 0 and _cast(ctx, "dreamless", p.ground_pos):
				return "dreamless on the unlit inquisitor at %s" % _words(p.ground_pos)
	if ready(bc, ctx, "dread"):
		var k2 := knot(d, 6.0, 1.0, 13.0)
		if _good(k2) and bool(k2.inq) and _cast(ctx, "dread", k2.at):
			return "dread on %d at %s" % [k2.n, _words(k2.at)]
	return ""


# --- passage --------------------------------------------------------------------------------------------------------------------

static func act_passage(bc, ctx: Dictionary) -> String:
	var head := _head(bc, ctx, "passage")
	if head.done:
		return head.did
	var d: CubeDirector = ctx.d
	var inqs := inquisitors(d)
	if inqs.is_empty() and d.marchers().size() < 3:
		return ""
	if ready(bc, ctx, "deep"):
		var k := knot(d, 2.5, 2.0, 5.0)
		if _good(k) and _cast(ctx, "deep", k.at):
			return "door to the deep under %d at %s" % [k.n, _words(k.at)]
	if ready(bc, ctx, "hellspark"):
		var k2 := knot(d, 1.5, 0.8, 3.0)
		if _good(k2) and _cast(ctx, "hellspark", k2.at):
			return "hellmouth spark under %d at %s" % [k2.n, _words(k2.at)]
	if ready(bc, ctx, "foldward"):
		var k3 := knot(d, 3.0, 1.0, 4.0)
		if _good(k3) and bool(k3.inq) and _cast(ctx, "foldward", k3.at, {"mode": "out"}):
			return "fold the ward round %d at %s" % [k3.n, _words(k3.at)]
	if ready(bc, ctx, "mirror") and not inqs.is_empty():
		var p: Person = inqs[0]
		var out := d.nearest_entrance(p.ground_pos)
		if out != Vector2.INF:
			var at: Vector2 = GOD.road_ahead(p, 2.0)
			var way: Vector2 = GOD.road_ahead(p, 3.0) - p.ground_pos
			var across := Vector2(0, 1) if absf(way.x) >= absf(way.y) else Vector2(1, 0)
			if _cast(ctx, "mirror", at - across * 2.0, {"dir": across, "length": 4.0, "to": d.snap(out)}):
				return "mirrorfold the inquisitor back to his door from %s" % _words(at)
	return ""


# --- decree ---------------------------------------------------------------------------------------------------------------------

static func act_decree(bc, ctx: Dictionary) -> String:
	var head := _head(bc, ctx, "decree", false)
	if head.done:
		return head.did
	var d: CubeDirector = ctx.d
	var breath := String(GOD.amber_breath(bc, ctx))
	if breath != "":
		return breath
	# A cell laid and not yet breathed out: nothing else is cast over it.
	if GOD.amber_pending(ctx):
		return ""
	var inqs := inquisitors(d)
	if ready(bc, ctx, "fenced") and d.believers.chanting() > 0:
		var tree := d.maze.tree_at()
		var at_ring := d.marchers().filter(func(p: Person) -> bool: return p.ground_pos.distance_to(tree) <= AT_RING).size()
		if at_ring >= 3 and _cast(ctx, "fenced", tree, {"mode": "run_arms"}):
			return "fenced rule, no arms, round the tree (%d soldiers)" % at_ring
	if inqs.is_empty():
		return _cheap("decree", bc, ctx)
	# Two inquisitors within the law's reach: bound, one stroke takes both.
	if ready(bc, ctx, "bound") and ready(bc, ctx, "erase") and inqs.size() >= 2:
		for i in inqs.size():
			for j in range(i + 1, inqs.size()):
				var apart := inqs[i].ground_pos.distance_to(inqs[j].ground_pos)
				if apart > 0.35 and apart <= BoundFx.REACH - 0.5 and _cast(ctx, "bound", inqs[i].ground_pos, {"to": inqs[j].ground_pos}):
					return "bound in law: two inquisitors %s %s" % [_words(inqs[i].ground_pos), _words(inqs[j].ground_pos)]
	if ready(bc, ctx, "erase"):
		var s := strip(d, 8.0, 1.0, 1.5, 2.0, _spent(ctx))
		if _whole(d, s) and _cast(ctx, "erase", s.at, {"dir": s.dir, "to": s.to}):
			_doom(ctx, (s.at as Vector2) + (s.dir as Vector2), 3.0, 5.0)
			return "erase the distance over %d from %s" % [s.n, _words(s.at)]
	if ready(bc, ctx, "eminent"):
		var s2 := strip(d, 10.0, 1.0, 1.0, 1.0, _spent(ctx))
		if _whole(d, s2) and _cast(ctx, "eminent", s2.at, {"dir": s2.dir, "to": s2.to}):
			return "eminent domain over %d from %s" % [s2.n, _words(s2.at)]
	return _cheap("decree", bc, ctx)


# --- dominion -------------------------------------------------------------------------------------------------------------------

## The wall and the saint on a knot at the tree; else the Young Tree's casts (the madness, the light, the whisper, discord).
static func act_dominion(bc, ctx: Dictionary) -> String:
	var head := _head(bc, ctx, "dominion")
	if head.done:
		return head.did
	var d: CubeDirector = ctx.d
	var tree := d.maze.tree_at()
	var loose := d.marchers().filter(func(p: Person) -> bool:
		return not p.held_by_god() and p.mind != Person.Mind.COMPELLED and p.ground_pos.distance_to(tree) <= AT_RING)
	if loose.is_empty():
		return _cheap("dominion", bc, ctx)
	var best: Person = loose[0]
	var most := 0
	for c: Person in loose:
		var n := 0
		for q: Person in loose:
			if q.ground_pos.distance_to(c.ground_pos) <= WillOWisp.ENTHRALL_R:
				n += 1
		if n > most:
			most = n
			best = c
	var at: Vector2 = best.ground_pos
	if ready(bc, ctx, "sanctuary") and most >= 2:
		var far := at
		for spawn: Vector2 in d.maze.entrance_spawns():
			if at.distance_to(spawn) > at.distance_to(far):
				far = spawn
		if _cast(ctx, "sanctuary", at, {"to": d.snap(far), "mode": "circle"}):
			return "sanctuary walls %d away from %s" % [loose.size(), _words(at)]
	if ready(bc, ctx, "saint") and most >= 2 and _cast(ctx, "saint", at, {"mode": "saint"}):
		return "saint: %d guard one of their own at %s" % [most, _words(at)]
	return _cheap("dominion", bc, ctx)


## The no-op player: Begin in every Plan, and nothing else.
static func act_none(bc, ctx: Dictionary) -> String:
	return String((_kit().CUBE_T1 as GDScript).call("act_none", bc, ctx))
