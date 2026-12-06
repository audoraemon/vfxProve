extends RefCounted
## The scripted player's per-type policies for Spoiled Harvest (god T1R, spec 6.7): one act_<type>(bc, ctx) for each god type, playing only that
## type's two Tier 1 powers (GodTree.keys_for(type, 1)); behaviour_check --god=<type>:1 plays them through _scripted(). `bc` is the
## behaviour_check script, ctx = {rules, slots, d (the director), crowd, memo, mission} as for tier1_b.gd. Each looks the way a player does:
## the granary whose turn it is, its watchmen, its carter -- and casts at most one power a look.
##
## The six routes: Ruin Smites the watchmen and Embers the granary (A's, with Smite); Death marks a watchman and raises his spirit by the carter
## as he carries a load, which he drops (H7); Veil dooms the watchmen and Blights the full granary (H3); Passage Skylifts
## the carter out beyond the wall (H1); Decree holds the carter in Leaving Is Prohibited's amber cell for his time (H6, the user's ruling
## 2026-11-13); Dominion whispers him out of the gate a step at a time (H1).

## God gate marker (Tier 1 rework G3): `const BOARD := true` makes god_gate.sh play this mission's board version, judged at wins 3/3. A branch flips it.
const BOARD := true

## The types whose policy is written.
const FILLED := ["ruin", "death", "veil", "passage", "decree", "dominion"]

## Ruin and Veil clear a granary's watchmen when its grain is due within this many seconds (A's HARVEST_PRE: sooner, the relief walks in
## before the fire has burned its 10 s; Veil's Blight needs them gone at the grain, 30 s of relief after the first).
const CLEAR_PRE := 20.0
## Death frightens a carter carrying a load (H7, the user's ruling 2026-11-14: he drops it and the grain spoils). A watchman is Death-marked
## when the carter's walk to the door, or the grain still to come, is DEATH_MARK_LEAD seconds or less: he falls by the door and his soul is
## still near (Remains.SOUL) when the carter takes the load, DEATH_SOUL_PAD to spare. The spirit rises from his body once the carter has taken
## his load and, where he will stand as it rises (RaiseTheDeadFx.T_RISE on), is within its fright less DEATH_FRIGHT_PAD.
const DEATH_SOUL_PAD := 4.0
const DEATH_MARK_LEAD := DeathMarkFx.MARK_TIME + Remains.SOUL - DEATH_SOUL_PAD
const DEATH_FRIGHT_PAD := 0.5
## Passage: how far from where the beam takes him a carter is set down, at the least and the most (the nearest ground out of the walls).
const EXIT_MIN := 1.0
const EXIT_MAX := 26.0
## Passage: how many seconds of a hauling carter's road ahead a Windfall of stone is laid across it (beyond its crush when it lands).
const WALL_LEAD := 4.0
## Dominion: how far ahead along his road a carter is whispered (Mind Whisper's REACH is 10).
const WHISPER_STEP := 9.0
## Decree: a walking carter's cell is centred this many seconds of his road past where he stands as it seals (he walks into its middle,
## not straight to its far edge), but never more than CELL_IN from that spot (he is sealed in at least RADIUS - CELL_IN inside the edge).
const CELL_AHEAD := 2.5
const CELL_IN := 2.0


# --- Reading the night ---------------------------------------------------------------------------------------------------

## The pool wishes this policy pursues itself (WishPursuit.step skips them).
const WISH_OWN: Array = ["crown_shall_starve", "farmers_prayer", "rival_miller", "bread_for_the_poor"]


## Whether the power `key` can be cast now.
static func _ready(bc, ctx: Dictionary, key: String) -> bool:
	return bc._slot_ready(ctx.rules, ctx.slots, key)


## Seconds until the power `key` is ready (its cooldown), INF when it is not in the kit.
static func _cd(ctx: Dictionary, key: String) -> float:
	return ctx.rules.cooldown_left(int(ctx.slots[key])) if ctx.slots.has(key) else INF


## The granaries still to spoil, the soonest to fall first: those with their grain in, fewest loads first, then those waiting, soonest grain first.
static func _order(d: HarvestDirector, ctx: Dictionary) -> Array[Structure]:
	var spare := _spared(ctx)
	var out: Array[Structure] = []
	for s in d.targets:
		if spare.has(s):
			continue
		if not d.razed(s) and is_instance_valid(s) and d.has_grain(s):
			out.append(s)
	out.sort_custom(func(a: Structure, b: Structure) -> bool: return int(d.loads[a]) < int(d.loads[b]))
	var waiting: Array[Structure] = []
	for s in d.targets:
		if spare.has(s):
			continue
		if not d.razed(s) and is_instance_valid(s) and not d.has_grain(s):
			waiting.append(s)
	waiting.sort_custom(func(a: Structure, b: Structure) -> bool: return d.grain_left(a) < d.grain_left(b))
	out.append_array(waiting)
	return out


## The carter of `s`, alive and out of doors, or null (before he sets out, after he dies).
static func _carter(d: HarvestDirector, s: Structure) -> Person:
	for c: Variant in d.carters.get(s, []):
		if HarvestDirector._alive(c) and not (c as Person).inside:
			return c as Person
	return null


## The first granary still to spoil whose carter is out, with the carter.
static func _target(d: HarvestDirector, ctx: Dictionary) -> Dictionary:
	for s in _order(d, ctx):
		var c := _carter(d, s)
		if c != null:
			return {"s": s, "c": c}
	return {}


static func _name(d: HarvestDirector, s: Structure) -> String:
	return String(d.store_names[d.targets.find(s)])


## The carter is standing at his door, not walking anywhere.
static func _at_door(d: HarvestDirector, s: Structure, c: Person) -> bool:
	return c.ground_pos.distance_to(d.doors[s]) <= 1.0 and not d._hauling.has(c.get_instance_id())


## The shared policy pieces (god_t1.gd preloads this file, so it is loaded when wanted).
static func _god() -> GDScript:
	return load("res://tools/dev/routes/god_t1.gd")


## Ground beyond the wall where Skylift sets a carter taken at `from` down: the nearest walkable spot out of the walls, EXIT_MIN to EXIT_MAX
## away round the compass. Vector2.INF for none.
static func _exit_spot(ctx: Dictionary, from: Vector2) -> Vector2:
	var grid: WalkGrid = ctx.crowd._grid
	var r := EXIT_MIN
	while r <= EXIT_MAX:
		var best := Vector2.INF
		for i in 24:
			var g := from + Vector2.from_angle(TAU * float(i) / 24.0) * r
			if grid.walkable(g) and Walls.outside(g) and (best == Vector2.INF or g.distance_squared_to(from) < best.distance_squared_to(from)):
				best = g
		if best != Vector2.INF:
			return best
		r += 0.5
	return Vector2.INF


# --- Ruin: Smite, Ember --------------------------------------------------------------------------------------------------

## A's night with Smite for Doom: each granary's watchmen are smitten (one bolt each) when its grain is due within CLEAR_PRE, and the granary
## with its grain in and no watchman on guard is set alight. Smite is a loud power; the watchmen are 2.8 apart, so one bolt takes one.
static func act_ruin(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	var wished := _wish_first(bc, ctx, "ruin")
	if wished != "":
		return wished
	var d := ctx.d as HarvestDirector
	var rules: Rules = ctx.rules
	if d == null:
		return ""
	var order := _order(d, ctx)
	for s in order:
		if not d.has_grain(s):
			continue
		if d.guarding(s):
			if _ready(bc, ctx, "smite"):
				WishPursuit.cast(ctx, rules, "smite", d.guards(s)[0].ground_pos)
				return "smite a watchman of the %s granary" % _name(d, s)
		elif not d.burning(s) and _ready(bc, ctx, "ember"):
			WishPursuit.cast(ctx, rules, "ember", s.center())
			return "ember the %s granary" % _name(d, s)
	if not _ready(bc, ctx, "smite"):
		return ""
	for s in order:
		if not d.has_grain(s) and d.grain_left(s) <= CLEAR_PRE and d.guarding(s):
			WishPursuit.cast(ctx, rules, "smite", d.guards(s)[0].ground_pos)
			return "smite a watchman of the %s granary (grain in %.0f s)" % [_name(d, s), d.grain_left(s)]
	return ""


# --- Death: Death Mark, Raise the Dead ----------------------------------------------------------------------------------

## The carter is frightened while he carries a load (H7): a watchman of his granary is Death-marked as the carter comes for a load (he falls by
## the door before the carter takes it, his soul still near), and Raise the Dead's SPIRIT rises from his body as the carter walks off with it: within its fright
## he runs, drops the load, and the grain spoils. A body whose soul has gone before the carter came is followed by a mark on the next watchman.
## One granary at a time, the soonest to fall first.
static func act_death(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	var wished := _wish_first(bc, ctx, "death")
	if wished != "":
		return wished
	var d := ctx.d as HarvestDirector
	var rules: Rules = ctx.rules
	if d == null:
		return ""
	if d is HarvestBoardDirector:
		return _death_board(bc, ctx, d as HarvestBoardDirector)
	var tgt := _target(d, ctx)
	if tgt.is_empty():
		return ""
	var s: Structure = tgt.s
	var c: Person = tgt.c
	var crowd: Crowd = ctx.crowd
	var door: Vector2 = d.doors[s]
	if rules.live_fx("raise") != null:
		return ""  # a spirit is up: it frightens whoever it reaches
	# He carries a load, and where he will stand as the spirit rises lies within its fright of a body whose soul is still near: the spirit rises.
	if d._hauling.has(c.get_instance_id()) and _ready(bc, ctx, "raise") and crowd.remains != null:
		var at: Vector2 = _god().road_ahead(c, RaiseTheDeadFx.T_RISE)
		for r in crowd.remains.near(at, RaiseTheDeadFx.FRIGHT_R - DEATH_FRIGHT_PAD):
			if crowd.remains.has_soul(r):
				WishPursuit.cast(ctx, rules, "raise", r.pos, {"mode": "spirit"})
				return "raise a spirit by the %s granary's carter as he carries a load: he drops it" % _name(d, s)
	# He comes to the door for a load within DEATH_MARK_LEAD (his walk, or the grain still to come): the watchman nearest the door is marked, his
	# soul still near when the carter takes it; one mark at a time.
	if not d._hauling.has(c.get_instance_id()) and _ready(bc, ctx, "deathmark") and _marks_due(d, s) == 0:
		var walk := c.ground_pos.distance_to(door) / maxf(c.walk_speed, 0.1)
		if maxf(walk, d.grain_left(s)) <= DEATH_MARK_LEAD:
			var man: Person = null
			for w in d.watchmen(s):
				if man == null or w.ground_pos.distance_to(door) < man.ground_pos.distance_to(door):
					man = w
			if man != null:
				WishPursuit.cast(ctx, rules, "deathmark", man.ground_pos)
				return "death mark a watchman of the %s granary, as its carter comes for a load" % _name(d, s)
	return ""


## The board night's Death (H7 on a loaded carter, C7): a spirit is raised by a carter hauling a load whose road passes a body with its soul still
## near, and he drops it (the granary's grain is spoiled). Every carter is looked at, not the first: the one hauling, with a body by him, gets the spirit;
## otherwise the granary whose carter takes his load soonest (his walk to the door and the loading still to do) is marked on the watchman nearest
## the door, when no body of its own waits there already, so the body is down (MARK_TIME) and its soul near (Remains.SOUL) as the load is taken.
static func _death_board(bc, ctx: Dictionary, d: HarvestBoardDirector) -> String:
	var rules: Rules = ctx.rules
	var crowd: Crowd = ctx.crowd
	if rules.live_fx("raise") != null:
		return ""  # a spirit is up: it frightens whoever it reaches
	if _ready(bc, ctx, "raise") and crowd.remains != null:
		for s in _order(d, ctx):
			var c := _carter(d, s)
			if c == null or not d._hauling.has(c.get_instance_id()):
				continue
			var at: Vector2 = _god().road_ahead(c, RaiseTheDeadFx.T_RISE)
			for r in crowd.remains.near(at, RaiseTheDeadFx.FRIGHT_R - DEATH_FRIGHT_PAD):
				if crowd.remains.has_soul(r):
					WishPursuit.cast(ctx, rules, "raise", r.pos, {"mode": "spirit"})
					return "raise a spirit by the %s granary's carter as he carries a load: he drops it (raise cools %.0f s)" % [_name(d, s), _cd(ctx, "raise")]
	if not _ready(bc, ctx, "deathmark"):
		return ""
	# The spirit cools 25 s; Death Mark only 2: a carter on the road with a load is marked where he walks and falls on it (C9: his load is lost).
	for s in _order(d, ctx):
		var c := _carter(d, s)
		if c != null and d._hauling.has(c.get_instance_id()) and not c.statuses.has(&"frail") and d.ledger.carried_by(d.cart_key(d.targets.find(s))) > 0:
			WishPursuit.cast(ctx, rules, "deathmark", c.ground_pos)
			return "death mark the %s granary's carter on his road with his load (the load is lost when he falls)" % _name(d, s)
	var best: Structure = null
	var best_in := INF
	for s in _order(d, ctx):
		var c := _carter(d, s)
		if c == null or d._hauling.has(c.get_instance_id()) or _marks_due(d, s) > 0 or d.watchmen(s).is_empty():
			continue
		if crowd.remains != null:
			var waiting := false
			for r in crowd.remains.near(d.doors[s], RaiseTheDeadFx.FRIGHT_R - DEATH_FRIGHT_PAD):
				waiting = waiting or crowd.remains.has_soul(r)
			if waiting:
				continue
		var load_in := maxf(HarvestBoardDirector.LOAD_TIME - float(d._loading.get(s, 0.0)), 0.0)
		var take_in := c.ground_pos.distance_to(d.doors[s]) / maxf(c.walk_speed, 0.1) + load_in
		if take_in <= DEATH_MARK_LEAD and take_in < best_in and _cd(ctx, "raise") <= take_in + DeathMarkFx.MARK_TIME:
			best = s
			best_in = take_in
	if best == null:
		return ""
	var man: Person = null
	for w in d.watchmen(best):
		if man == null or w.ground_pos.distance_to(d.doors[best]) < man.ground_pos.distance_to(d.doors[best]):
			man = w
	WishPursuit.cast(ctx, rules, "deathmark", man.ground_pos)
	return "death mark a watchman of the %s granary, its carter takes his load in %.0f s (raise ready in %.0f s)" % [_name(d, best), best_in, _cd(ctx, "raise")]


## Watchmen of `s` who wear a mark now.
static func _marks_due(d: HarvestDirector, s: Structure) -> int:
	var n := 0
	for w in d.watchmen(s):
		n += 1 if w.statuses.has(&"frail") else 0
	return n


# --- Veil: Silent Doom, Blight -------------------------------------------------------------------------------------------

## H3: Silent Doom the watchmen when the grain is due within CLEAR_PRE (the first at once if Blight will be ready), Blight the granary once its
## grain is in and none of them is on guard.
static func act_veil(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	var wished := _wish_first(bc, ctx, "veil")
	if wished != "":
		return wished
	var d := ctx.d as HarvestDirector
	var rules: Rules = ctx.rules
	if d == null:
		return ""
	var order := _order(d, ctx)
	if d is HarvestBoardDirector and not _spared(ctx).is_empty() and _ready(bc, ctx, "blight"):  # (wish route) a granary is spared: Blight needs no clearing on the board (T1-R7), so rot every other one at once
		for s in order:
			if not (d as HarvestBoardDirector).ruined(s) and not d.razed(s):
				WishPursuit.cast(ctx, rules, "blight", s.center())
				return "blight the %s granary at once (a granary is spared)" % _name(d, s)
	for s in order:
		if d.has_grain(s) and not d.guarding(s) and _ready(bc, ctx, "blight"):
			WishPursuit.cast(ctx, rules, "blight", s.center())
			return "blight the %s granary" % _name(d, s)
	if not _ready(bc, ctx, "doom"):
		return ""
	for s in order:
		if d.guarding(s) and (d.has_grain(s) or d.grain_left(s) <= CLEAR_PRE) and _cd(ctx, "blight") <= d.grain_left(s) + 10.0:
			WishPursuit.cast(ctx, rules, "doom", d.guards(s)[0].ground_pos)
			return "doom a watchman of the %s granary (grain in %.0f s)" % [_name(d, s), d.grain_left(s)]
	return ""


# --- Passage: Skylift, Windfall -----------------------------------------------------------------------------------------

## H1: Skylift takes the carter of the first granary still to spoil where he will stand when the beam takes (SkyliftFx.T_TAKE on, along his road;
## where he stands at his door) and sets him down out of the walls: his granary is spoiled at once. While the beam cools longer than a carter
## hauling a load needs to reach the Citadel, a Windfall of stone across his road (WALL_LEAD s ahead) makes him go round.
static func act_passage(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	var wished := _wish_first(bc, ctx, "passage")
	if wished != "":
		return wished
	var d := ctx.d as HarvestDirector
	var rules: Rules = ctx.rules
	if d == null:
		return ""
	var tgt := _target(d, ctx)
	if tgt.is_empty():
		return ""
	var s: Structure = tgt.s
	var c: Person = tgt.c
	var walking := c.goal() != Vector2.INF and not _at_door(d, s, c)
	if _ready(bc, ctx, "skylift"):
		var from: Vector2 = _god().road_ahead(c, SkyliftFx.T_TAKE) if walking else c.ground_pos
		var to := _exit_spot(ctx, from)
		if to != Vector2.INF:
			WishPursuit.cast(ctx, rules, "skylift", from, {"to": to})
			return "skylift the %s granary's carter out of the walls, to (%.1f, %.1f)" % [_name(d, s), to.x, to.y]
		return ""
	if walking and d._hauling.has(c.get_instance_id()) and _ready(bc, ctx, "windfall"):
		var road: PackedVector2Array = ctx.crowd._grid.path(c.ground_pos, c.goal())
		var left: float = _length_from(c.ground_pos, road) / maxf(c.walk_speed, 0.1)
		if _cd(ctx, "skylift") + SkyliftFx.T_TAKE >= left and left > WALL_LEAD + 1.0:
			var ahead: Vector2 = _god().road_ahead(c, WALL_LEAD)
			var way: Vector2 = (ahead - c.ground_pos).normalized() if ahead.distance_to(c.ground_pos) > 0.1 else Vector2.RIGHT
			WishPursuit.cast(ctx, rules, "windfall", ahead, {"dir": way.orthogonal(), "mode": "stone"})
			return "windfall of stone across the %s granary's carter's road (the beam cools %.0f s, the Citadel %.0f s off)" % [_name(d, s),
				_cd(ctx, "skylift"), left]
	return ""


## The length of the walk `road` from `at`.
static func _length_from(at: Vector2, road: PackedVector2Array) -> float:
	var n := 0.0
	for step in road:
		n += at.distance_to(step)
		at = step
	return n


# --- Decree: Leaving Is Prohibited, Breathing Is Prohibited -------------------------------------------------------------

## H6 (the user's ruling 2026-11-13): a carter held by the law HarvestDirector.HELD_SPOIL seconds spoils his granary. Leaving Is Prohibited is laid
## on the carter of the first granary still to spoil the moment he is out and not already held: on him where he stands (waiting at his door), or,
## walking, a little way along his road (CELL_AHEAD, CELL_IN) so he is sealed in and walks into the cell's middle. The cell (15 s) outlasts his
## time; its cooldown (20 s) is back before the next carter is out. Breathing Is Prohibited is not needed: a dead carter spoils nothing (H5).
static func act_decree(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	var wished := _wish_first(bc, ctx, "decree")
	if wished != "":
		return wished
	var d := ctx.d as HarvestDirector
	var rules: Rules = ctx.rules
	if d == null:
		return ""
	var tgt := _target(d, ctx)
	if tgt.is_empty() or not _ready(bc, ctx, "noleave"):
		return ""
	var s: Structure = tgt.s
	var c: Person = tgt.c
	if (ctx.crowd as Crowd).in_law(c, LawZone.NO_LEAVING):
		return ""
	var sealed_at: Vector2 = _god().road_ahead(c, NoLeaveFx.T_SEAL)
	var ahead: Vector2 = _god().road_ahead(c, NoLeaveFx.T_SEAL + CELL_AHEAD)
	var at := sealed_at + (ahead - sealed_at).limit_length(CELL_IN)
	WishPursuit.cast(ctx, rules, "noleave", at)
	return "leaving is prohibited round the %s granary's carter (%s): held his time, his load spoils" % [_name(d, s),
		"at his door" if _at_door(d, s, c) else "on his road"]


# --- Dominion: Mind Whisper, Discord -------------------------------------------------------------------------------------

## H1: whisper the carter out of the nearest gate a step at a time (Mind Whisper's reach is 10, its cooldown 8; one still whispered hears the next),
## and Discord him when he is not under a whisper and Mind Whisper is cooling: a confused carter takes no load.
static func act_dominion(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	var wished := _wish_first(bc, ctx, "dominion")
	if wished != "":
		return wished
	var d := ctx.d as HarvestDirector
	var rules: Rules = ctx.rules
	if d == null:
		return ""
	var tgt := _target(d, ctx)
	if tgt.is_empty():
		return ""
	var s: Structure = tgt.s
	var c: Person = tgt.c
	if _ready(bc, ctx, "whisper") and not c.soldier and not c.shaken():
		var to := _whisper_to(ctx, c)
		if to != Vector2.INF:
			WishPursuit.cast(ctx, rules, "whisper", c.ground_pos, {"target": c, "to": to})
			return "whisper the %s granary's carter toward the gate" % _name(d, s)
	if _ready(bc, ctx, "discord") and c.mind != Person.Mind.WHISPERED and d.has_grain(s) and c.mind != Person.Mind.CONFUSED:
		WishPursuit.cast(ctx, rules, "discord", c.ground_pos)
		return "discord the %s granary's carter" % _name(d, s)
	return ""


## The farthest point along the shortest walk from `c` out of the walls that lies within WHISPER_STEP of him; Vector2.INF when no way out is found.
static func _whisper_to(ctx: Dictionary, c: Person) -> Vector2:
	var grid: WalkGrid = ctx.crowd._grid
	var best_path := PackedVector2Array()
	var best_len := INF
	for e: Vector2 in City.current().exits():
		var path := grid.path(c.ground_pos, e)
		if path.is_empty():
			continue
		var total := 0.0
		var from := c.ground_pos
		for pt in path:
			total += from.distance_to(pt)
			from = pt
		if total < best_len:
			best_len = total
			best_path = path
	if best_path.is_empty():
		return Vector2.INF
	var at := c.ground_pos
	var out := c.ground_pos
	for pt in best_path:
		var seg := at.distance_to(pt)
		var n := maxi(1, ceili(seg / 0.5))
		for k in range(1, n + 1):
			var g := at.lerp(pt, float(k) / float(n))
			if g.distance_to(c.ground_pos) > WHISPER_STEP:
				return out
			out = g
		at = pt
	return out


## The numbers a report line prints (the same as the route B's, tier1_b.gd).
static func state(bc, ctx: Dictionary) -> String:
	if ctx.d is HarvestBoardDirector:
		return _board_state(ctx.d as HarvestBoardDirector)
	return String(preload("res://tools/dev/routes/tier1_b.gd").state_harvest(bc, ctx))


## The board night's numbers a report line prints: each granary's state (x spoiled, * burning, r rotting), its store + sacks + the carter's load,
## and its watchmen on guard.
static func _board_state(d: HarvestBoardDirector) -> String:
	var parts := PackedStringArray()
	for i in d.targets.size():
		var s := d.targets[i]
		var mark := "x" if d.razed(s) else ("*" if d.burning(s) else ("r" if d.rot_left(s) < HarvestBoardDirector.ROT else ""))
		parts.append("%s%s:%d+%d+%d g%d" % [String(d.store_names[i]).substr(0, 2), mark, d.ledger.units(d.store_key(i)), d.ledger.units(d.sacks_key(i)),
			d.ledger.carried_by(d.cart_key(i)), d.guards(s).size()])
	return "%s secured=%d attainable=%d" % [" ".join(parts), d.ledger.secured, d.ledger.attainable()]


# --- Wishes (Wish Rework WR-7): only with ctx.wish_route; without it nothing here changes a cast ---------------------------------------------

## The granaries the god leaves alone this night (the farmer's granary; the granary the poor house stands by): _order() skips them.
static func _spared(ctx: Dictionary) -> Array:
	var memo = ctx.get("memo")
	return (memo as Dictionary).get("spare", []) if memo != null else []


## Sets ctx.memo.spare from the wishes heard and, once the main objective is won, pursues the miller. "" when there is nothing to do first.
static func _wish_first(bc, ctx: Dictionary, type: String) -> String:
	var spare: Array[Structure] = []
	if ctx.get("memo") != null:
		ctx.memo["spare"] = spare
	if not bool(ctx.get("wish_route", false)) or ctx.get("mission") == null:
		return ""
	var night: Descent = ctx.mission.descent()
	var d := ctx.d as HarvestBoardDirector
	if night == null or d == null:
		return ""
	var miller: RivalWish = null
	var starve := false
	for w in night.wishes:
		if w.status != Objective.Status.PENDING:
			continue
		match w.def.id:
			"farmers_prayer":
				spare.append((w as KeepPlaceWish).target)
			"bread_for_the_poor":
				var house := (w as KeepPlaceWish).target
				if not is_instance_valid(house) or house.destroyed:
					continue
				var best: Structure = null
				for g in d.targets:
					if best == null or g.center().distance_to(house.center()) < best.center().distance_to(house.center()):
						best = g
				spare.append(best)
			"crown_shall_starve":
				starve = true
			"rival_miller":
				miller = w as RivalWish
	if starve and type in ["veil", "dominion"]:
		var stopped := _starve(bc, ctx, type, d)
		if stopped != "":
			return stopped
	if miller != null and d.ledger.won():
		return _miller(bc, ctx, type, miller)
	return ""


## The rival mill or its miller, with this type's own two powers (the main objective is won and safe).
static func _miller(bc, ctx: Dictionary, type: String, w: RivalWish) -> String:
	var rules: Rules = ctx.rules
	var m := w.target
	var seen := HarvestDirector._alive(m) and not m.inside
	var mill := w.mill
	match type:
		"ruin":
			if seen and _ready(bc, ctx, "smite"):
				WishPursuit.cast(ctx, rules, "smite", m.ground_pos)
				return "smite the miller"
			if is_instance_valid(mill) and _ready(bc, ctx, "ember"):
				WishPursuit.cast(ctx, rules, "ember", mill.center())
				return "ember the rival mill"
		"death":
			if seen and _ready(bc, ctx, "deathmark"):
				WishPursuit.cast(ctx, rules, "deathmark", m.ground_pos)
				return "death mark the miller"
		"veil":
			if is_instance_valid(mill) and _ready(bc, ctx, "blight"):
				WishPursuit.cast(ctx, rules, "blight", mill.center())
				return "blight the rival mill"
			if seen and _ready(bc, ctx, "doom"):
				WishPursuit.cast(ctx, rules, "doom", m.ground_pos)
				return "doom the miller"
		"passage":
			if seen and _ready(bc, ctx, "skylift"):
				var from: Vector2 = _god().road_ahead(m, SkyliftFx.T_TAKE) if m.goal() != Vector2.INF else m.ground_pos
				var to := _exit_spot(ctx, from)
				if to != Vector2.INF:
					WishPursuit.cast(ctx, rules, "skylift", from, {"to": to})
					return "skylift the miller out of the walls"
		"decree":
			if seen and _ready(bc, ctx, "breath"):
				WishPursuit.cast(ctx, rules, "breath", m.ground_pos)
				return "breathing is prohibited round the miller: he runs"
		"dominion":
			if seen and _ready(bc, ctx, "whisper"):
				var to := _whisper_to(ctx, m)
				if to != Vector2.INF:
					WishPursuit.cast(ctx, rules, "whisper", m.ground_pos, {"target": m, "to": to})
					return "whisper the miller toward the gate"
			if seen and _ready(bc, ctx, "discord"):
				WishPursuit.cast(ctx, rules, "discord", m.ground_pos)
				return "discord the miller"
	return ""


## The carter with a load on the road nearest the Citadel (any granary's, a spoiled one's too: a load he took is his), or null.
static func _hauler(d: HarvestBoardDirector) -> Person:
	var best: Person = null
	for g in d.targets:
		for c: Variant in d.carters.get(g, []):
			if HarvestDirector._alive(c) and not (c as Person).inside and d._hauling.has((c as Person).get_instance_id()) \
					and (best == null or (c as Person).ground_pos.distance_to(d.citadel_door) < best.ground_pos.distance_to(d.citadel_door)):
				best = c as Person
	return best


## The Crown Shall Starve (no load may be secured): Veil's Silent Doom takes the carter nearest the Citadel with a load (his load is lost), and
## Mind Whisper walks him out of the gate (out of the walls the load is lost with him) -- before the cooldown goes to the granaries.
static func _starve(bc, ctx: Dictionary, type: String, d: HarvestBoardDirector) -> String:
	var h := _hauler(d)
	if h == null:
		return ""
	var rules: Rules = ctx.rules
	if type == "veil" and _ready(bc, ctx, "doom"):
		WishPursuit.cast(ctx, rules, "doom", h.ground_pos)
		return "doom the carter with a load on the road (nothing may be secured)"
	if type == "dominion" and _ready(bc, ctx, "whisper") and not h.soldier and not h.shaken():
		var to := _whisper_to(ctx, h)
		if to != Vector2.INF:
			WishPursuit.cast(ctx, rules, "whisper", h.ground_pos, {"target": h, "to": to})
			return "whisper the carter with a load toward the gate (nothing may be secured)"
	return ""
