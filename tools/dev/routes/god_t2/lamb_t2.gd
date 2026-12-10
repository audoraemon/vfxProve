extends RefCounted
## The scripted player's per-type policies for The Lost Lamb at Tier 2 (Mission Cards §6.4, §8): three faithful hide, two must get out, and from
## the searchers' hour the Temple's searchers go after them, each after his own. One act_<type>(bc, ctx) per god type, playing its Tier 1 + Tier 2
## keys (GodTree.keys_for(type, 2)); behaviour_check launches `lamb_t2` as lost_lamb at Tier 2 (`--at-tier=2`, GOD_T2.AT_TIERS).
##
## A player reads the board as at Tier 1 -- the investigator first, then the patrol on the Side road, the Side Gate's warden last, so the way opens
## when nothing else stands in it -- and works it for each faithful in turn: the Tier 1 board policy (routes/god_t1/lamb.gd) is played with the
## director looking at one faithful at a time (LambBoardDirector._look_at()), the held ones first (each seizer struck or turned so that one goes
## free), then each searcher as he comes (a kill, a lift out of the walls or a whisper away, never where it would take a faithful or startle one into
## a watched way), then the rest in order. The first cast of a look wins.

const L1 := preload("res://tools/dev/routes/god_t1/lamb.gd")

## The types whose policy is written.
const FILLED := ["ruin", "death", "veil", "passage", "decree", "dominion"]

## The memo keys the Tier 1 policy keeps a road under (dropped before each faithful's look: each walks his own).
const ROAD_KEYS := ["b_road", "b_road_at", "b_road_from", "road", "road_at", "road_from"]
## Decree: with the seal ready, the breath this close to ready is waited for, so the Side Gate's crowd is scattered before a patrol takes the seal.
const WARDEN_HOLD := 4.0
## Decree: the seal ready this close before the searchers' hour (on the strip) is kept for them -- they go straight for the faithful.
const SEARCH_HOLD := 3.0


# --- reading the night ---

static func _dir(ctx: Dictionary) -> LambBoardDirector:
	return ctx.d as LambBoardDirector


static func _ready(bc, ctx: Dictionary, key: String) -> bool:
	return bc._slot_ready(ctx.rules, ctx.slots, key)


static func _cast(ctx: Dictionary, key: String, at: Vector2, extra := {}) -> bool:
	var done := (ctx.rules as Rules).cast(int(ctx.slots[key]), at, extra) != null
	if done:
		ctx.memo["last_cast"] = (ctx.d as LambBoardDirector)._clock
	return done


## The faithful in play: held by a living seizer (`held` true) or free.
static func _in_play(d: LambBoardDirector, held: bool) -> Array[int]:
	var out: Array[int] = []
	for i in d.live():
		var c := d.charges[i]
		if (c.held and MissionDirector._alive(c.seizer)) == held:
			out.append(i)
	return out


## Plays the Tier 1 board policy of `type` with the director looking at each of `which` in turn (each his own road); the first cast is the look's.
static func _each(bc, ctx: Dictionary, which: Array[int], type: String) -> String:
	var d := _dir(ctx)
	for i in which:
		for k in ROAD_KEYS:
			(ctx.memo as Dictionary).erase(k)
		var was := d.look_at(i)
		var out := String((L1 as GDScript).call("_board_" + type, bc, ctx))
		d.look_at(was)
		if out != "":
			return "%s [faithful %d]" % [out, i]
	return ""


## The searchers worth working: alive, out of doors, on the errand and looking, not marching a faithful (that one is freed by the held pass).
static func _searchers(d: LambBoardDirector) -> Array[Person]:
	var out: Array[Person] = []
	for v: Variant in d.hunters:
		if MissionDirector._alive(v) and d.looking(v) and not d.is_seizer(v) and not d.is_leaving(v):
			out.append(v as Person)
	return out


## A blow (or a death) at `at` reaching `reach` takes no faithful and sends none running into a watched way: each free one stands beyond the blow
## (and, while no way is clear and he is not already running, beyond his bolt reach and the margin).
static func _quiet_all(d: LambBoardDirector, at: Vector2, reach: float) -> bool:
	var open := not d.clear_ways().is_empty()
	for i in d.live():
		var p := d.charges[i].man as Person
		var g := p.ground_pos.distance_to(at)
		if g <= reach + L1.BLOW_GAP:
			return false
		if not open and not bool(d.lamb_value(i, "bolting")) and not p.inside and g <= LostLambDirector.BOLT_REACH + reach + L1.B_BOLT_MARGIN:
			return false
	return true


## The searchers, the one nearest a free faithful first.
static func _by_threat(d: LambBoardDirector, men: Array[Person]) -> Array[Person]:
	var free := _in_play(d, false)
	var keyed := []
	for h in men:
		var best := INF
		for i in free:
			best = minf(best, (d.charges[i].man as Person).ground_pos.distance_to(h.ground_pos))
		keyed.append([best, h])
	keyed.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var out: Array[Person] = []
	for k: Array in keyed:
		out.append(k[1] as Person)
	return out


## One look of `type`: the held freed, then a searcher worked (_hunt()), then the Tier 1 board policy for each free one.
static func _play(bc, ctx: Dictionary, type: String) -> String:
	var d := _dir(ctx)
	if d == null or d.live().is_empty():
		return ""
	for i in _in_play(d, true):
		var freed := _free(bc, ctx, d, i, type)
		if freed != "":
			return "%s [faithful %d]" % [freed, i]
	var out := ""
	for h in _by_threat(d, _searchers(d)):
		out = _hunt(bc, ctx, d, h, type)
		if out != "":
			return out
	if type == "decree":
		var gate := _decree_gate(bc, ctx, d)
		if gate == "wait":
			return ""
		if gate != "":
			return gate
	return _each(bc, ctx, _in_play(d, false), type)


## Decree on a night of many (Mission Cards ruling R11 fix round): a player opens the Side Gate first. While no way is clear, the investigator is
## gone and a crowd stands about the warden (the Tier 1 policy's scatter case), the seal ready, the breath scatters that crowd on him as soon as it
## is ready -- "wait" while it is within WARDEN_HOLD s -- so no patrol near a faithful's road spends the seal and the breath first and leaves the
## gate shut. The Tier 1 policy (L1) is untouched: it seals the warden once the crowd has run. And the seal ready just before the searchers' hour
## waits for them ("wait"), as a player reading the strip would.
static func _decree_gate(bc, ctx: Dictionary, d: LambBoardDirector) -> String:
	if not _ready(bc, ctx, "noleave"):
		return ""
	if d.searchers and d.hunt_at > 0.0 and d.clock() < d.hunt_at and d.hunt_at - d.clock() <= SEARCH_HOLD:
		return "wait"
	if not d.clear_ways().is_empty():
		return ""
	if MissionDirector._alive(d.investigator) and not d.is_leaving(d.investigator):
		return ""
	var wardens: Array[Person] = []
	for v: Variant in (d.ways[L1.B_SIDE] as LambBoardDirector.Way).watchers:
		if MissionDirector._alive(v) and d.looking(v):
			wardens.append(v as Person)
	if wardens.is_empty():
		return ""
	var at := wardens[0].ground_pos
	if int(L1._pieces().amber_aim(ctx.crowd, at, wardens).doomed) <= L1.B_DOOMED_MOST or not _clear_of_all(d, at, BreathFx.RADIUS + L1.BOY_CLEAR):
		return ""
	if _ready(bc, ctx, "breath"):
		if _cast(ctx, "breath", at):
			ctx.memo["b_scatter"] = d.clock()
			return "breathing is prohibited at the gate: the crowd about the warden runs off, the seal kept for him"
		return ""
	var left := (ctx.rules as Rules).cooldown_left(int(ctx.slots["breath"])) if (ctx.slots as Dictionary).has("breath") else INF
	return "wait" if left <= WARDEN_HOLD else ""


## A held faithful's seizer worked by `type`'s way, the blow landing clear of every faithful (the held one trails his seizer; the others may walk
## near): a kill or a death mark, a lift of the seizer out of the walls, the breath laid beyond him, a confusion. Then, if that cannot be done, the
## Tier 1 board policy's own answer, looked at from him.
static func _free(bc, ctx: Dictionary, d: LambBoardDirector, i: int, type: String) -> String:
	var s := d.charges[i].seizer as Person
	match type:
		"ruin":
			if _ready(bc, ctx, "smite"):
				var at: Vector2 = L1._pieces().road_ahead(s, SmiteFx.T_STRIKE)
				return "smite a seizer" if _clear_of_all(d, at, SmiteFx.KILL_R + L1.SEIZER_GAP) and _cast(ctx, "smite", at) else ""
			return ""
		"veil":
			if _ready(bc, ctx, "doom"):
				var at: Vector2 = L1._pieces().road_ahead(s, SilentDoom.T_STRIKE)
				return "doom a seizer" if _clear_of_all(d, at, SilentDoom.RADIUS + L1.SEIZER_GAP) and _cast(ctx, "doom", at) else ""
			return ""
		"passage":
			if _ready(bc, ctx, "skylift"):
				var at: Vector2 = L1._pieces().road_ahead(s, SkyliftFx.T_TAKE)
				var to := L1._b_outside(ctx, at, LambBoardDirector.POST_STAY + 1.5)
				if to != Vector2.INF and _clear_of_all(d, at, SkyliftFx.RADIUS + 0.4) and _cast(ctx, "skylift", at, {"to": to}):
					return "skylift a seizer out of the walls"
		"decree":
			if _ready(bc, ctx, "breath"):
				var was := d.look_at(i)
				var at := L1._breath_seizer(d)
				d.look_at(was)
				if at != Vector2.INF and _clear_of_all(d, at, BreathFx.RADIUS + L1.BOY_CLEAR) and _unstartled(d, at, BreathFx.RADIUS, i) 						and _cast(ctx, "breath", at):
					return "breathing is prohibited on a seizer, beyond every faithful"
			return ""
	return _each(bc, ctx, [i] as Array[int], type)


## No free faithful but `skip` would be startled by a loud power at `at` reaching `reach` (he would bolt past fear, maybe through it): each stands
## indoors, or beyond his bolt reach of its edge and the margin.
static func _unstartled(d: LambBoardDirector, at: Vector2, reach: float, skip: int) -> bool:
	for i in d.live():
		var p := d.charges[i].man as Person
		if i == skip or d.charges[i].held or p.inside:
			continue
		if p.ground_pos.distance_to(at) <= LostLambDirector.BOLT_REACH + reach + L1.B_BOLT_MARGIN:
			return false
	return true


## Every faithful in play stands farther than `gap` from `at`.
static func _clear_of_all(d: LambBoardDirector, at: Vector2, gap: float) -> bool:
	for i in d.live():
		if (d.charges[i].man as Person).ground_pos.distance_to(at) <= gap:
			return false
	return true


## A searcher worked by `type`'s way.
static func _hunt(bc, ctx: Dictionary, d: LambBoardDirector, h: Person, type: String) -> String:
	match type:
		"ruin":
			return _blow(bc, ctx, d, h, "smite", SmiteFx.KILL_R, SmiteFx.T_STRIKE)
		"veil":
			return _blow(bc, ctx, d, h, "doom", SilentDoom.RADIUS, SilentDoom.T_STRIKE)
		"death":
			return _hunt_death(bc, ctx, d, h)
		"passage":
			return _hunt_passage(bc, ctx, d, h)
		"decree":
			return _hunt_decree(bc, ctx, d, h)
		"dominion":
			return _hunt_dominion(bc, ctx, d, h)
	return ""


# --- the searchers, by type ---

## A killing blow of radius `r` landing `delay` on, where the searcher will stand.
static func _blow(bc, ctx: Dictionary, d: LambBoardDirector, h: Person, key: String, r: float, delay: float) -> String:
	if not _ready(bc, ctx, key):
		return ""
	var at: Vector2 = L1._pieces().road_ahead(h, delay)
	if not _quiet_all(d, at, r):
		return ""
	return "%s a searcher" % key if _cast(ctx, key, at) else ""


static func _hunt_death(bc, ctx: Dictionary, d: LambBoardDirector, h: Person) -> String:
	if not _ready(bc, ctx, "deathmark") or h.statuses.has(&"frail") or not _quiet_all(d, h.ground_pos, 0.0):
		return ""
	return "death mark a searcher" if _cast(ctx, "deathmark", h.ground_pos) else ""


## Passage: the searcher lifted out of the walls (sent off the map), the beam clear of every faithful.
static func _hunt_passage(bc, ctx: Dictionary, d: LambBoardDirector, h: Person) -> String:
	if not _ready(bc, ctx, "skylift"):
		return ""
	var at: Vector2 = L1._pieces().road_ahead(h, SkyliftFx.T_TAKE)
	for i in d.live():
		if (d.charges[i].man as Person).ground_pos.distance_to(at) <= SkyliftFx.RADIUS + 0.4:
			return ""
	var to := L1._b_outside(ctx, at, LambBoardDirector.POST_STAY + 1.5)
	if to == Vector2.INF:
		return ""
	return "skylift a searcher out of the walls" if _cast(ctx, "skylift", at, {"to": to}) else ""


## Decree: the searcher walled in amber with the breath after it (cast_amber) when both are ready; else the amber alone, so he is held at the Temple
## while the breath cools, and the breath on him once it is ready while the cell still holds him. Each cell and breath clear of every faithful (and
## the breath of startling one into it).
static func _hunt_decree(bc, ctx: Dictionary, d: LambBoardDirector, h: Person) -> String:
	var memo: Dictionary = ctx.memo
	var hold: Dictionary = memo.get("s_hold", {})
	if not hold.is_empty() and d.clock() > float(hold.until):
		memo.erase("s_hold")
		hold = {}
	# A cell already holds him: the breath on him when it is ready and safe.
	if not hold.is_empty() and h.ground_pos.distance_to(hold.at) <= NoLeaveFx.RADIUS - 0.2 and d.clock() >= float(hold.sealed):
		if _ready(bc, ctx, "breath") and _clear_of_all(d, h.ground_pos, BreathFx.RADIUS + L1.BOY_CLEAR) and _unstartled(d, h.ground_pos, BreathFx.RADIUS, -1):
			if _cast(ctx, "breath", h.ground_pos):
				memo.erase("s_hold")
				return "breathing is prohibited on a searcher held in the amber"
		return ""
	var at: Vector2 = L1._pieces().road_ahead(h, NoLeaveFx.T_SEAL)
	if not _clear_of_all(d, at, NoLeaveFx.RADIUS + L1.LIP_MARGIN):
		return ""
	if _quiet_all(d, at, BreathFx.RADIUS) and L1._pieces().cast_amber(bc, ctx, at, [h]):
		memo.last_cast = d.clock()
		return "leaving is prohibited on a searcher: the breath follows"
	if _ready(bc, ctx, "noleave") and _cast(ctx, "noleave", at):
		memo["s_hold"] = {"at": at, "sealed": d.clock() + NoLeaveFx.T_SEAL, "until": d.clock() + NoLeaveFx.T_SEAL + NoLeaveFx.HOLD_TIME}
		return "leaving is prohibited on a searcher: held until the breath is ready"
	return ""


## Dominion: the searcher whispered off to a spot far from every faithful; with the whisper cooling, a confusion on him (blind while it lasts) where
## it reaches no faithful.
static func _hunt_dominion(bc, ctx: Dictionary, d: LambBoardDirector, h: Person) -> String:
	if h.shaken() or h.held_by_god() or h.mind == Person.Mind.WHISPERED:
		return ""
	if _ready(bc, ctx, "whisper"):
		var spot := _far_spot(d, h.ground_pos, MindWhisperFx.REACH - 0.5)
		if spot != Vector2.INF and _cast(ctx, "whisper", h.ground_pos, {"target": h, "to": spot}):
			return "whisper a searcher to (%.1f, %.1f)" % [spot.x, spot.y]
	if _ready(bc, ctx, "discord") and _clear_of_all(d, h.ground_pos, DiscordFx.DISCORD_R + 0.5) and _cast(ctx, "discord", h.ground_pos):
		return "discord a searcher"
	return ""


## A walkable spot within `reach` of `from` as far from the nearest faithful in play as any of a ring of candidates.
static func _far_spot(d: LambBoardDirector, from: Vector2, reach: float) -> Vector2:
	var best := Vector2.INF
	var far := -1.0
	for rad: float in [reach, reach * 0.7]:
		for k in 16:
			var g := d.walkable(from + Vector2.from_angle(TAU * float(k) / 16.0) * rad)
			if g.distance_to(from) > reach + 0.5:
				continue
			var near := INF
			for i in d.live():
				near = minf(near, (d.charges[i].man as Person).ground_pos.distance_to(g))
			if near > far:
				far = near
				best = g
	return best


# --- the six types ---

static func act_ruin(bc, ctx: Dictionary) -> String:
	return _play(bc, ctx, "ruin")


static func act_veil(bc, ctx: Dictionary) -> String:
	return _play(bc, ctx, "veil")


static func act_death(bc, ctx: Dictionary) -> String:
	return _play(bc, ctx, "death")


static func act_passage(bc, ctx: Dictionary) -> String:
	return _play(bc, ctx, "passage")


static func act_decree(bc, ctx: Dictionary) -> String:
	var d := _dir(ctx)
	if d == null:
		return ""
	var follow: String = L1._pieces().amber_breath(bc, ctx)
	if follow != "":
		ctx.memo.last_cast = d.clock()
		return follow
	if L1._pieces().amber_pending(ctx):
		return ""
	return _play(bc, ctx, "decree")


static func act_dominion(bc, ctx: Dictionary) -> String:
	return _play(bc, ctx, "dominion")


## The one-power bot's targets: none (god_gate.sh --one-power skips AT_TIERS scenarios).
static func one_power_targets(_bc, _ctx: Dictionary) -> Array[Dictionary]:
	return []


## The numbers a report line prints: each faithful (where, his state, held), how many out and lost, the investigator and the searchers.
static func state(_bc, ctx: Dictionary) -> String:
	var d := _dir(ctx)
	if d == null or d.charges.is_empty():
		return ""
	var each := ""
	for i in d.charges.size():
		var c := d.charges[i]
		if c.escaped:
			each += " f%d=out" % i
		elif c.taken:
			each += " f%d=taken" % i
		elif not MissionDirector._alive(c.man):
			each += " f%d=dead" % i
		else:
			var p := c.man as Person
			each += " f%d=(%.0f,%.0f)st%d%s" % [i, p.ground_pos.x, p.ground_pos.y, int(d.lamb_value(i, "state")), "H" if c.held else ""]
	var inv := ""
	if MissionDirector._alive(d.investigator):
		var ip := (d.investigator as Person).ground_pos
		inv = " inv=(%.0f,%.0f)q%d" % [ip.x, ip.y, d.quarry_index()]
	var hs := ""
	for v: Variant in d.hunters:
		if MissionDirector._alive(v):
			hs += " s(%.0f,%.0f)" % [(v as Person).ground_pos.x, (v as Person).ground_pos.y]
	return "out=%d lost=%d clear=%s seizures=%d%s%s%s" % [d.out_count(), d.lost_count(), str(d.clear_ways()), d.seizures, each, inv, hs]
