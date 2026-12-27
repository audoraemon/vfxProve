extends RefCounted
## The scripted policies of The Young Tree (higher Awakens Task 16): `behaviour_check --scenario=cube_t2 --god=<type>:2`, the type's four keys
## (CubeKit.loadout()). Each Plan raises CubeKit's gates for the coming wave, opens the far Believer Gate and presses Begin; in the Fight a type
## works the inquisitors and soldiers on screen with its own powers, never an area where a believer stands. No random number: every choice is a
## fixed rule on what the world shows. The shared code names no power; each type's keys stand in its own section (test_cube_higher_routes).

const CUBE_T1 := preload("res://tools/dev/routes/cube_t1.gd")
const CUBE_KIT := preload("res://tools/dev/routes/cube_kit.gd")
const GOD := preload("res://tools/dev/routes/god_t1.gd")

const FILLED := ["ruin", "passage", "veil", "decree", "death", "dominion"]


static func plan(_bc, ctx: Dictionary, _type: String) -> String:
	var d: CubeDirector = ctx.d
	var want := CUBE_KIT.plan_gates(d.chamber.id, d.next_entrances())
	var raised := PackedStringArray()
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


static func act(type: String, bc, ctx: Dictionary) -> String:
	if not FILLED.has(type):
		return ""
	var d: CubeDirector = ctx.d
	if d == null or d.phase == CubeDirector.Phase.WON or d.phase == CubeDirector.Phase.LOST:
		return ""
	if d.phase == CubeDirector.Phase.PLAN:
		return plan(bc, ctx, type)
	if d.believers.waiting() > 0 and d.why_waiting() != "":
		var sw := CUBE_KIT.gate_switch(ctx)
		if sw != "":
			return sw
	match type:
		"ruin":
			return act_ruin(bc, ctx)
		"passage":
			return act_passage(bc, ctx)
		"veil":
			return act_veil(bc, ctx)
		"decree":
			return act_decree(bc, ctx)
		"death":
			return act_death(bc, ctx)
		"dominion":
			return act_dominion(bc, ctx)
	return ""


static func act_none(bc, ctx: Dictionary) -> String:
	return CUBE_T1.act_none(bc, ctx)


static func state(bc, ctx: Dictionary) -> String:
	return CUBE_T1.state(bc, ctx)


# --- shared: what is on screen ----------------------------------------------------------------------------------------------------

## Every man of the wave, the one to stop first first: the inquisitors by their road to the stone, then the soldiers by how near the tree they are.
static func marks(d: CubeDirector) -> Array[Person]:
	var inqs: Array[Person] = []
	var rest: Array[Person] = []
	for g in d.parties():
		for p in g.members():
			if p == g.inquisitor:
				inqs.append(p)
			else:
				rest.append(p)
	var stone := d.snap(d.maze.stone_at())
	var tree := d.maze.tree_at()
	inqs.sort_custom(func(a: Person, b: Person) -> bool: return a.ground_pos.distance_to(stone) < b.ground_pos.distance_to(stone))
	rest.sort_custom(func(a: Person, b: Person) -> bool: return a.ground_pos.distance_to(tree) < b.ground_pos.distance_to(tree))
	inqs.append_array(rest)
	return inqs


## No believer within `r` of `at`.
static func clear(d: CubeDirector, at: Vector2, r: float) -> bool:
	return CUBE_T1._clear_of_believers(d, at, r)


## The man with the most of the wave within `r` of him (himself counted), at least `least`, with no believer within `safe`; else null.
static func knot(d: CubeDirector, r: float, least: int, safe: float) -> Person:
	var men := marks(d)
	var best: Person = null
	var best_n := least - 1
	for p in men:
		if not clear(d, p.ground_pos, safe):
			continue
		var n := 0
		for q in men:
			if p.ground_pos.distance_to(q.ground_pos) <= r:
				n += 1
		if n > best_n:
			best_n = n
			best = p
	return best


## Where `p` will be in `seconds` if he walks on.
static func lead(p: Person, seconds: float) -> Vector2:
	return GOD.road_ahead(p, seconds) if p.has_goal() else p.ground_pos


static func ready(bc, ctx: Dictionary, key: String) -> bool:
	return CUBE_T1.ready(bc, ctx, key)


static func cast(ctx: Dictionary, key: String, at: Vector2, extra := {}) -> bool:
	return CUBE_T1._cast(ctx, key, at, extra)


static func who(d: CubeDirector, p: Person) -> String:
	var what := "soldier"
	if d.parties().any(func(g: CubeParty) -> bool: return g.inquisitor == p):
		what = "inquisitor"
	elif CUBE_KIT.bearer(d) == p:
		what = "bearer"
	return "the %s at (%.1f, %.1f)" % [what, p.ground_pos.x, p.ground_pos.y]


# --- ruin -----------------------------------------------------------------------------------------------------------------------
## The vortex on a knot far from the believers, a bolt on the inquisitor, a spark on whoever is next, the bursts on a knot when the rest cools.
static func act_ruin(bc, ctx: Dictionary) -> String:
	var d: CubeDirector = ctx.d
	if ready(bc, ctx, "tornado"):
		var k := knot(d, 3.0, 3, 12.0)
		if k != null and cast(ctx, "tornado", k.ground_pos):
			return "tornado on %s" % who(d, k)
	var men := marks(d)
	if ready(bc, ctx, "smite"):
		for p in men:
			var at := lead(p, SmiteFx.T_STRIKE)
			if clear(d, at, 1.2) and cast(ctx, "smite", at):
				return "smite %s" % who(d, p)
	if ready(bc, ctx, "ember"):
		for p in men:
			if clear(d, p.ground_pos, 2.0) and cast(ctx, "ember", p.ground_pos):
				return "ember %s" % who(d, p)
	if ready(bc, ctx, "scatter"):
		var k2 := knot(d, 3.0, 2, 6.0)
		if k2 != null and cast(ctx, "scatter", k2.ground_pos):
			return "scatter on %s" % who(d, k2)
	return ""


# --- passage --------------------------------------------------------------------------------------------------------------------
## Hounds on a knot far from the believers, the furnace door and the falling stone on the next man, and the lift to send him back.
static func act_passage(bc, ctx: Dictionary) -> String:
	var d: CubeDirector = ctx.d
	if ready(bc, ctx, "houndgate"):
		var k := knot(d, 3.0, 3, 14.0)
		if k != null and cast(ctx, "houndgate", k.ground_pos):
			return "hound gate by %s" % who(d, k)
	var men := marks(d)
	if ready(bc, ctx, "hellspark"):
		for p in men:
			var at := lead(p, 1.0)
			if clear(d, at, 2.2) and cast(ctx, "hellspark", at):
				return "hellmouth spark before %s" % who(d, p)
	if ready(bc, ctx, "windfall"):
		for p in men:
			var at2 := lead(p, WindfallFx.T_DROP)
			var across := CUBE_T1.heading(p).rotated(PI * 0.5)
			if clear(d, at2, 2.5) and cast(ctx, "windfall", at2, {"dir": across, "mode": "stone"}):
				return "windfall on %s" % who(d, p)
	if ready(bc, ctx, "skylift"):
		for p in men:
			if p.ground_pos.distance_to(d.maze.tree_at()) > 14.0:
				continue
			var out := d.nearest_entrance(p.ground_pos)
			if out == Vector2.INF:
				continue
			var did := String(GOD.lift_out(bc, ctx, p, func(_from: Vector2) -> Vector2: return d.snap(out)))
			if did != "":
				return "skylift %s %s" % [who(d, p), did]
	return ""


# --- veil -----------------------------------------------------------------------------------------------------------------------
## Doom the inquisitor, else the bearer (his light wakes sleepers), else the next man; blight another while the Doom cools; lay a knot to sleep.
## (The cloak does nothing for the chanters and is not cast.)
static func act_veil(bc, ctx: Dictionary) -> String:
	var d: CubeDirector = ctx.d
	var men := marks(d)
	var b := CUBE_KIT.bearer(d)
	if b != null:
		var inqs := d.parties().filter(func(g: CubeParty) -> bool: return g.inquisitor_here()).size()
		men.erase(b)
		men.insert(mini(inqs, men.size()), b)
	if ready(bc, ctx, "doom"):
		for p in men:
			var at := lead(p, SilentDoom.T_STRIKE)
			if clear(d, at, 1.8) and cast(ctx, "doom", at):
				return "doom %s" % who(d, p)
	if ready(bc, ctx, "slumber"):
		var k := knot(d, 1.5, 2, 3.8)
		if k != null and (b == null or k.ground_pos.distance_to(b.ground_pos) > CubeBearer.RADIUS) and cast(ctx, "slumber", k.ground_pos):
			return "slumber on %s" % who(d, k)
	if ready(bc, ctx, "blight"):
		for p in men:
			if not p.home_sick and clear(d, p.ground_pos, 2.2) and cast(ctx, "blight", p.ground_pos):
				return "blight %s" % who(d, p)
	return ""


# --- decree ---------------------------------------------------------------------------------------------------------------------
## The amber and the airless circle on the next man and those beside him; a soldier by the tree (where the air may not be taken) is named a
## criminal for the others to hunt, or bound to a man far off and dies with him.
static func act_decree(bc, ctx: Dictionary) -> String:
	var d: CubeDirector = ctx.d
	var breath := String(GOD.amber_breath(bc, ctx))
	if breath != "":
		return breath
	var men := marks(d)
	var near_tree: Array = CUBE_T1.soldiers_of(d).filter(func(s: Person) -> bool: return s.ground_pos.distance_to(d.maze.tree_at()) <= 9.0)
	if ready(bc, ctx, "redefine"):
		for p: Person in near_tree:
			if clear(d, p.ground_pos, 2.5) and cast(ctx, "redefine", p.ground_pos, {"mode": "criminal"}):
				return "redefine criminal, %s" % who(d, p)
	if GOD.amber_pending(ctx):
		return ""
	if ready(bc, ctx, "bound"):
		for first: Person in near_tree:
			for q in men:
				if q != first and q.ground_pos.distance_to(first.ground_pos) <= 9.5 and clear(d, q.ground_pos, 3.0) \
						and cast(ctx, "bound", first.ground_pos, {"to": q.ground_pos}):
					return "bind %s to another" % who(d, first)
	for p in men:
		var near: Array = [p]
		for q in men:
			if q != p and q.ground_pos.distance_to(p.ground_pos) <= 1.5 and near.size() < 3:
				near.append(q)
		var aim: Dictionary = GOD.amber_aim(ctx.crowd, lead(p, NoLeaveFx.T_SEAL), near)
		if clear(d, aim.at, BreathFx.RADIUS + 0.3) and GOD.cast_amber(bc, ctx, aim.at, near):
			return "leaving is prohibited round %s" % who(d, p)
	return ""


# --- death ----------------------------------------------------------------------------------------------------------------------
## The plague on a knot far from the believers, the mark on the next man, the fallen raised against those still near, the wraiths on the rest.
static func act_death(bc, ctx: Dictionary) -> String:
	var d: CubeDirector = ctx.d
	if ready(bc, ctx, "pestilence"):
		var k := knot(d, 1.2, 2, 8.0)
		if k != null and cast(ctx, "pestilence", k.ground_pos):
			return "pestilence on %s" % who(d, k)
	var men := marks(d)
	if ready(bc, ctx, "deathmark"):
		for p in men:
			if not DeathMarkFx.is_marked(p) and clear(d, p.ground_pos, 4.0) and cast(ctx, "deathmark", p.ground_pos):
				return "death mark %s" % who(d, p)
	if ready(bc, ctx, "raise"):
		for p in men:
			var body: Vector2 = GOD.body_near(ctx.crowd, p.ground_pos, 4.0)
			if body != Vector2.INF and clear(d, body, 6.0) and cast(ctx, "raise", body, {"mode": "zombie"}):
				return "raise the fallen near %s" % who(d, p)
	if ready(bc, ctx, "gravecall"):
		for p in men:
			var mark := d.snap(p.ground_pos + Vector2(-3.0, 0.0))
			if clear(d, p.ground_pos, 5.0) and cast(ctx, "gravecall", mark, {"to": p.ground_pos}):
				return "gravecall on %s" % who(d, p)
	return ""


# --- dominion -------------------------------------------------------------------------------------------------------------------
## The madness on a knot and the light holding one with an inquisitor in it, far from the believers; a soldier whispered onto the inquisitor (or
## the bearer), the inquisitor near the stone whispered off it, soldiers by the tree set on each other, and a knot that forgets its task. The
## small powers wait while the madness can be had and the Might is wanted for it.
static func act_dominion(bc, ctx: Dictionary) -> String:
	var d: CubeDirector = ctx.d
	if ready(bc, ctx, "madness"):
		var k := knot(d, 1.5, 3, 8.0)
		if k != null and cast(ctx, "madness", k.ground_pos):
			return "madness on %s" % who(d, k)
	if ready(bc, ctx, "wisp"):
		var k2 := knot(d, 4.0, 4, 8.0)
		if k2 != null and cast(ctx, "wisp", k2.ground_pos, {"mode": "enthrall"}):
			return "enthrall round %s" % who(d, k2)
	var stone := d.maze.stone_at()
	var tree := d.maze.tree_at()
	var soldiers := CUBE_T1.soldiers_of(d)
	var foes: Array[Person] = []
	for g in d.parties():
		if g.inquisitor_here():
			foes.append(g.inquisitor)
	if ready(bc, ctx, "whisper"):
		for foe in foes:
			var hand := CUBE_T1._nearest_free(soldiers.filter(func(s: Person) -> bool: return s != foe), foe.ground_pos)
			if hand != null and hand.ground_pos.distance_to(foe.ground_pos) <= CUBE_T1.WHISPER_CLOSE \
					and cast(ctx, "whisper", hand.ground_pos, {"target": hand, "order": "attack", "foe": foe}):
				return "whisper a soldier onto %s" % who(d, foe)
		var pair := CUBE_T1._pair(CUBE_T1.ring_soldiers(d), d)
		if not pair.is_empty() and cast(ctx, "whisper", (pair[0] as Person).ground_pos, {"target": pair[0], "order": "attack", "foe": pair[1]}):
			return "whisper a soldier onto another at the ring, %s" % who(d, pair[1])
		for foe in foes:
			var out := d.nearest_entrance(foe.ground_pos)
			if out != Vector2.INF and CUBE_T1._free(foe) and foe.ground_pos.distance_to(stone) <= CUBE_T1.STONE_NEAR \
					and cast(ctx, "whisper", foe.ground_pos, {"target": foe, "to": MindWhisperFx.clamp_to(ctx.crowd._grid, foe.ground_pos, out)}):
				return "whisper %s away" % who(d, foe)
	if ready(bc, ctx, "discord"):
		var k3 := knot(d, 1.2, 2, 3.0)
		if k3 != null and k3.ground_pos.distance_to(tree) <= 14.0 and cast(ctx, "discord", k3.ground_pos):
			return "discord on %s" % who(d, k3)
	return ""
