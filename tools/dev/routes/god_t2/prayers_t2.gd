extends RefCounted
## The scripted player's per-type policies for The First Prayers at Tier 2 (Mission Cards §6.5, §8): one act_<type>(bc, ctx) for each god type, playing only that
## type's Tier 1 + Tier 2 keys (GodTree.keys_for(type, 2)); behaviour_check launches `prayers_t2` as first_prayers at Tier 2 (`--at-tier=2`, GOD_T2.AT_TIERS).
## `bc` is the behaviour_check script, ctx = {rules, slots, d (the PrayersBoardDirector), crowd, memo, mission}. Reads only the director's public reads.
##
## The night at Tier 2: no shrine at 0:00 (the keeper, DO NOT KILL, walks from the old well to a hidden spot and raises it), the doubters in the market and the
## afraid kept by their brothers as at Tier 1 (routes/god_t1/prayers_board.gd, whose read-only pieces are reused), and a patrol of two walking the old well and the
## spots in place of the door's guards: one who sees the shrine in use tears it down. Every policy does the work a player would, in this order each look:
##   1. TURN a patrol guard about to see the shrine in use (patrol_eta within COVER_LEAD, or already looking): the type's removal if it is ready, else a wonder
##      or a lure by him;
##   2. FREE an afraid man whose brother sets off soon (the Tier 1 move: the brother scared, killed, sickened, lifted, choked or whispered off);
##   3. SIGN the doubters (a wonder in the market, near them, that touches none of the poor nor the keeper);
##   4. DRAW THE PATROL OFF for good while the keeper walks (Ruin smites, Death marks, Veil dooms, Passage lifts out, Decree ambers, Dominion confuses);
##   5. FREE an afraid man otherwise.
## No cast ever reaches the keeper, a doubter, an afraid man (Death's mark and Decree's air take a brother only when freeing his afraid).

const GodT1 := preload("res://tools/dev/routes/god_t1.gd")
const Board := preload("res://tools/dev/routes/god_t1/prayers_board.gd")
const Need := PrayersBoardDirector.Need

## The types whose policy is written.
const FILLED := ["ruin", "death", "veil", "passage", "decree", "dominion"]

## A patrol guard this many seconds from seeing the shrine in use is turned now.
const COVER_LEAD := 7.0
## A brother whose set-off is this near is dealt with before anything else but a cover.
const FREE_SOON := 18.0
## While a shrine is still to be raised, no loud cast lands this near the keeper.
const KEEPER_ROOM := 7.0
## Otherwise an afraid man is freed once nothing has been cast for this many seconds.
const LATE_FREE := 25.0
## A sign is placed this far inside SIGN_R.
const SIGN_MARGIN := 0.6
## A blow aimed at a patrol guard keeps this far (beyond its reach) from the poor, the keeper and the brothers.
const SPARE_GAP := 1.0
## Open ground for a sign: within these of the market's middle, nobody within OPEN_KEEP.
const OPEN_FROM := 2.0
const OPEN_TO := 9.0
const OPEN_KEEP := 1.6
## Skylift's reach at level 1, and how far beyond the walls it sets down.
const SKY_R := 2.5
const OUT_REACH := 25.0
## Breathing Is Prohibited laid as a wonder keeps this far from every living soul.
const LAW_KEEP := 3.0


# --- shared reads ---

## The A/B switch (Mission Cards R10, the proof the Tier 2 layer is load-bearing): KAK_PRAYERS_T2_AB=t1 in the environment plays the Tier 1 board policies
## (routes/god_t1/prayers_board.gd) unchanged on the Tier 2 night; =nopatrol plays these policies blind to the patrol (no cover, no drawing it off). Unset: as
## written. Never set by a gate or a reference row.
static func _ab() -> String:
	return OS.get_environment("KAK_PRAYERS_T2_AB")


static func _d(ctx: Dictionary) -> PrayersBoardDirector:
	return ctx.d as PrayersBoardDirector


static func _t(ctx: Dictionary) -> float:
	return (ctx.rules as Rules).elapsed()


static func _ready(bc, ctx: Dictionary, key: String) -> bool:
	return ctx.slots.has(key) and bc._slot_ready(ctx.rules, ctx.slots, key)


static func _alive(v: Variant) -> bool:
	return MissionDirector._alive(v)


static func _cast(ctx: Dictionary, key: String, at: Vector2, words: String, extra := {}) -> String:
	return Board._cast(ctx, key, at, words, extra)


## The people no blow may take: the poor, the keeper, the brothers (a brother only by the move that frees his afraid).
static func _spare(d: PrayersBoardDirector) -> Array[Person]:
	var out: Array[Person] = []
	for p in d.grieving:
		if _alive(p) and not p.inside:
			out.append(p)
	for b in d.brothers:
		if _alive(b) and not b.inside:
			out.append(b)
	if _alive(d.keeper) and not d.keeper.inside:
		out.append(d.keeper)
	return out


## A cast of `key` at `at` reaches none of the spared, and none of them stands within `gap` of it; and while a shrine is still to be raised, a loud one lands
## no nearer the keeper than KEEPER_ROOM (a fright would stop his raising).
static func _clear_of(d: PrayersBoardDirector, key: String, at: Vector2, gap := 0.0) -> bool:
	for p in _spare(d):
		if d.reaches(key, at, p.ground_pos) or p.ground_pos.distance_to(at) <= gap:
			return false
	if d.raise_due() and _alive(d.keeper) and not PowerBook.is_quiet(key) and d.keeper.ground_pos.distance_to(at) <= KEEPER_ROOM:
		return false
	return true


## The patrol guards still walking the beat: alive, out of doors, inside the walls, not gone, not one who forgot the watch.
static func _patrol(d: PrayersBoardDirector) -> Array[Person]:
	var out: Array[Person] = []
	if _ab() == "nopatrol":
		return out
	for g in d.guards:
		if _alive(g) and not g.inside and not Walls.outside(g.ground_pos) and not d.is_leaving(g) and not d.dreamt(g):
			out.append(g)
	return out


## The patrol guard to turn now: the shrine is in use and he sees it, or will within COVER_LEAD seconds (the soonest); null for none.
static func _danger(d: PrayersBoardDirector) -> Person:
	if not d.in_use() or _ab() == "nopatrol":
		return null
	var best: Person = null
	var best_eta := COVER_LEAD
	for g in _patrol(d):
		var eta := 0.0 if d.seeing_for(g) > 0.0 else d.patrol_eta(g)
		if eta <= best_eta:
			best = g
			best_eta = eta
	return best


## The afraid to free otherwise, once the policy has cast nothing for LATE_FREE seconds: Board._to_free's choice, else any afraid man whose brother still keeps
## him (a second one free is a spare against a death or a tear-down; the brother would take him to the Temple). The work is spread over the night, so no
## stretch without a cast runs past the idle limit while the keeper walks and the poor pray. -1 for none.
static func _free_late(d: PrayersBoardDirector, ctx: Dictionary) -> int:
	if _t(ctx) - float(ctx.memo.get("plast", 0.0)) < LATE_FREE or _t(ctx) < float(ctx.memo.get("free_until", -1.0)):
		return -1
	var i := Board._to_free(d, ctx)
	if i >= 0:
		return i
	var kept := Board._kept(d, ctx)
	return kept[0] if not kept.is_empty() else -1


## The afraid to free first: one whose brother sets off within FREE_SOON (Board._to_free's choice), else -1.
static func _free_soon(d: PrayersBoardDirector, ctx: Dictionary) -> int:
	var i := Board._to_free(d, ctx)
	return i if i >= 0 and d.shepherd_left(i) <= FREE_SOON else -1


## The middle of the unsigned doubters (the market), INF for none.
static func _doubt_mid(d: PrayersBoardDirector) -> Vector2:
	var ds := Board._unsigned(d)
	if ds.is_empty():
		return Vector2.INF
	var mid := Vector2.ZERO
	for p in ds:
		mid += p.ground_pos
	return mid / float(ds.size())


## Open walkable ground round `centre` (OPEN_FROM to OPEN_TO out, every 15 degrees) where nobody stands within `keep`.
static func _open_ground(ctx: Dictionary, centre: Vector2, keep := OPEN_KEEP) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var grid: WalkGrid = (ctx.crowd as Crowd).walk_grid()
	var r := OPEN_FROM
	while r <= OPEN_TO:
		for a in 24:
			var v := centre + Vector2.RIGHT.rotated(TAU * float(a) / 24.0) * r
			if grid != null and not grid.walkable(v):
				continue
			var free := true
			for group: Array[Person] in [ctx.crowd.citizens, ctx.crowd.soldiers]:
				for o in group:
					if free and is_instance_valid(o) and o.is_alive() and not o.inside and o.ground_pos.distance_to(v) < keep:
						free = false
			if free:
				out.append(v)
		r += 0.5
	return out


## The houses round `centre` (within OPEN_TO + 2) a wonder may land on: not the shrine, not destroyed, not decor; burnable and not burning for fire.
static func _houses(ctx: Dictionary, centre: Vector2, burnable: bool) -> Array[Vector2]:
	var d := _d(ctx)
	var out: Array[Vector2] = []
	for s in d.buildings_near(centre, OPEN_TO + 2.0):
		if not is_instance_valid(s) or s.destroyed or s == d.house or s.role == &"decor" or s.kind == Structure.Kind.SHRINE:
			continue
		if burnable and (not FireManager.burns(s) or ctx.crowd.fires.is_burning(s)):
			continue
		out.append(s.center())
	return out


## The best of `spots` for a sign of `key`: the most unsigned doubters within SIGN_R - SIGN_MARGIN, none of the spared reached; INF for none that signs one.
static func _sign_at(d: PrayersBoardDirector, key: String, spots: Array[Vector2]) -> Vector2:
	var best := Vector2.INF
	var best_n := 0
	var ds := Board._unsigned(d)
	for v in spots:
		var n := 0
		for p in ds:
			if v.distance_to(p.ground_pos) <= PrayersBoardDirector.SIGN_R - SIGN_MARGIN:
				n += 1
		if n > best_n and _clear_of(d, key, v, 0.4):
			best = v
			best_n = n
	return best


## A sign of `key` for the doubters (houses for the house wonders, open ground for the rest); INF for none.
static func _sign_spot(ctx: Dictionary, key: String) -> Vector2:
	var d := _d(ctx)
	var mid := _doubt_mid(d)
	if mid == Vector2.INF:
		return Vector2.INF
	var spots: Array[Vector2] = []
	match key:
		"ember":
			spots = _houses(ctx, mid, true)
		"blight":
			spots = _houses(ctx, mid, false).filter(func(v: Vector2) -> bool: return BlightFx.refusal(ctx.rules, v) == "")
		"breath":
			spots = _open_ground(ctx, mid, LAW_KEEP).filter(func(v: Vector2) -> bool: return _off_ways(d, v, BreathFx.RADIUS + 1.0))
		"windfall":
			spots = _open_ground(ctx, mid).filter(func(v: Vector2) -> bool: return _clear_of(d, "windfall", v, 2.5))
		_:
			spots = _houses(ctx, mid, false)
			spots.append_array(_open_ground(ctx, mid))
	return _sign_at(d, key, spots)


## A wonder of `key` that a patrol guard `g` looks at (within LOOK_R - SIGN_MARGIN of him), touching none of the spared: open ground or a house near him; INF.
static func _look_spot(ctx: Dictionary, key: String, g: Person) -> Vector2:
	var d := _d(ctx)
	var spots: Array[Vector2] = []
	if key == "ember" or key == "blight":
		spots = _houses(ctx, g.ground_pos, key == "ember")
		if key == "blight":
			spots = spots.filter(func(v: Vector2) -> bool: return BlightFx.refusal(ctx.rules, v) == "")
	else:
		spots = _open_ground(ctx, g.ground_pos, LAW_KEEP if key == "breath" else OPEN_KEEP)
	var best := Vector2.INF
	for v in spots:
		if v.distance_to(g.ground_pos) > PrayersBoardDirector.LOOK_R - SIGN_MARGIN or not _clear_of(d, key, v, 0.4):
			continue
		if best == Vector2.INF or v.distance_to(g.ground_pos) < best.distance_to(g.ground_pos):
			best = v
	return best


## The one-power bot's targets: none (god_gate.sh --one-power skips the AT_TIERS scenarios; the family's policies are the act_<type> below).
static func one_power_targets(_bc, _ctx: Dictionary) -> Array[Dictionary]:
	return []


## The numbers a report line prints.
static func state(bc, ctx: Dictionary) -> String:
	var d := _d(ctx)
	if d == null:
		return ""
	var patrol := PackedStringArray()
	for g in d.guards:
		patrol.append(("x" if not _alive(g) else ("z" if d.dreamt(g) else ("w" if d.guard_watching(g) else "-"))))
	return "%s shrine=%s torn=%d keeper=%s patrol=[%s] t2lost=%s" % [Board.state(bc, ctx), "up" if d.shrine_up() else "down", d.torn,
		"alive" if _alive(d.keeper) else "dead", ",".join(patrol), d.lost_reason()]


# --- Ruin: Smite, Ember (Tornado, Scatter kept in hand) ---

## A bolt on a patrol guard where no one spared stands near (he dies: the patrol is drawn off for good); an ember on a house in the market is the sign; a bolt behind
## a brother frightens him off his afraid. A bolt by a patrol guard about to see the shrine turns him when he cannot be struck.
static func act_ruin(bc, ctx: Dictionary) -> String:
	if _ab() == "t1":
		return Board.act_ruin(bc, ctx)
	var d := _d(ctx)
	var g := _danger(d)
	if g != null and _ready(bc, ctx, "smite"):
		var did := _ruin_strike(ctx, g)
		if did != "":
			return did
		var at := _look_spot(ctx, "smite", g)
		if at != Vector2.INF:
			return _cast(ctx, "smite", at, "smite by a patrol guard nearing the shrine: he looks away")
	if g != null and _ready(bc, ctx, "ember"):
		var at := _look_spot(ctx, "ember", g)
		if at != Vector2.INF:
			return _cast(ctx, "ember", at, "ember a house by a patrol guard nearing the shrine: he turns to the fire")
	var i := _free_soon(d, ctx)
	if i >= 0 and _ready(bc, ctx, "smite"):
		return _cast(ctx, "smite", Board._scare_spot(d, i), "smite beside the brother of afraid %d: he runs, the afraid is free" % i)
	if _ready(bc, ctx, "ember") and not Board._unsigned(d).is_empty():
		var at := _sign_spot(ctx, "ember")
		if at != Vector2.INF:
			return _cast(ctx, "ember", at, "ember a house in the market: a sign for the doubters")
	if _ready(bc, ctx, "smite"):
		for p in _patrol(d):
			var did := _ruin_strike(ctx, p)
			if did != "":
				return did
	i = _free_late(d, ctx)
	if i >= 0 and _ready(bc, ctx, "smite"):
		return _cast(ctx, "smite", Board._scare_spot(d, i), "smite beside the brother of afraid %d: he runs, the afraid is free" % i)
	if _ready(bc, ctx, "smite") and not Board._unsigned(d).is_empty():
		var at := _sign_spot(ctx, "smite")
		if at != Vector2.INF:
			return _cast(ctx, "smite", at, "smite in the market: a sign for the doubters")
	return ""


static func _ruin_strike(ctx: Dictionary, g: Person) -> String:
	var d := _d(ctx)
	var at := GodT1.road_ahead(g, SmiteFx.T_STRIKE)
	if not _clear_of(d, "smite", at, SmiteFx.KILL_R + SPARE_GAP):
		return ""
	return _cast(ctx, "smite", at, "smite a patrol guard (%.1f off the shrine's door): the patrol is one less" % at.distance_to(d.door))


# --- Death: Death Mark, Raise the Dead (Pestilence, Gravecall kept in hand) ---

## Death Mark each patrol guard (marked where no one spared stands near him), the brother of an afraid man (the body frees him), and a bystander among the doubters
## (his death is the sign); a mark on a bystander by a patrol guard about to see the shrine turns him (a death is a wonder).
static func act_death(bc, ctx: Dictionary) -> String:
	if _ab() == "t1":
		return Board.act_death(bc, ctx)
	var d := _d(ctx)
	var mark := _ready(bc, ctx, "deathmark")
	var g := _danger(d)
	if g != null and mark:
		var did := _death_mark(ctx, g, "a patrol guard nearing the shrine")
		if did != "":
			return did
	if g != null and _ready(bc, ctx, "raise") and (ctx.rules as Rules).live_fx("raise") == null:
		var body: Vector2 = GodT1.body_near(ctx.crowd, g.ground_pos, PrayersBoardDirector.LOOK_R - 1.0, true)
		if body != Vector2.INF and _clear_of(d, "raise", body, RaiseTheDeadFx.FRIGHT_R + 0.4):
			return _cast(ctx, "raise", body, "raise a spirit at a body by a patrol guard: he runs from it", {"mode": "spirit"})
	if not mark:
		return ""
	var i := _free_soon(d, ctx)
	if i >= 0:
		Board._freeing(ctx, DeathMarkFx.MARK_TIME + 2.0)
		return _cast(ctx, "deathmark", d.brothers[i].ground_pos, "death mark the brother of afraid %d: he dies, the afraid is free" % i)
	for p in _patrol(d):
		if int(ctx.memo.get("marked_%d" % p.get_instance_id(), 0)) > 0 and _t(ctx) - float(ctx.memo.get("marked_at_%d" % p.get_instance_id(), -99.0)) < DeathMarkFx.MARK_TIME + 3.0:
			continue  # marked already: the mark takes him in a few seconds
		var did := _death_mark(ctx, p, "a patrol guard")
		if did != "":
			return did
	if not Board._unsigned(d).is_empty() and _t(ctx) - float(ctx.memo.get("sign_at", -99.0)) >= DeathMarkFx.MARK_TIME + 3.0:
		var who := _bystander(ctx)
		if who != null:
			ctx.memo["sign_at"] = _t(ctx)
			return _cast(ctx, "deathmark", who.ground_pos, "death mark a bystander among the doubters: his death is the sign")
	i = _free_late(d, ctx)
	if i >= 0:
		Board._freeing(ctx, DeathMarkFx.MARK_TIME + 2.0)
		return _cast(ctx, "deathmark", d.brothers[i].ground_pos, "death mark the brother of afraid %d: he dies, the afraid is free" % i)
	return ""


## A mark on `p` where nobody spared stands within SPARE_GAP + 0.5 (the click takes the one nearest it).
static func _death_mark(ctx: Dictionary, p: Person, what: String) -> String:
	var d := _d(ctx)
	for q in _spare(d):
		if q.ground_pos.distance_to(p.ground_pos) <= SPARE_GAP + 0.5:
			return ""
	ctx.memo["marked_%d" % p.get_instance_id()] = 1
	ctx.memo["marked_at_%d" % p.get_instance_id()] = _t(ctx)
	return _cast(ctx, "deathmark", p.ground_pos, "death mark %s (%.1f off the shrine's door): he dies" % [what, p.ground_pos.distance_to(d.door)])


## A bystander among the unsigned doubters (within BYSTANDER_R of the most of them), none of the night's own and nobody spared within 1.2; null for none.
static func _bystander(ctx: Dictionary) -> Person:
	var d := _d(ctx)
	var ds := Board._unsigned(d)
	var spare := _spare(d)
	var best: Person = null
	var best_n := 0
	for p in (ctx.crowd as Crowd).citizens:
		if not is_instance_valid(p) or not p.is_alive() or p.inside or d.guards.has(p) or spare.has(p) or p.statuses.has(&"frail"):
			continue
		var near := false
		for q in spare:
			near = near or q.ground_pos.distance_to(p.ground_pos) < 1.2
		if near:
			continue
		var n := 0
		for w in ds:
			n += 1 if w.ground_pos.distance_to(p.ground_pos) <= Board.BYSTANDER_R else 0
		if n > best_n:
			best = p
			best_n = n
	return best


# --- Veil: Silent Doom, Blight (Slumber, Cloak of Night kept in hand) ---

## Silent Doom on each patrol guard where nobody else stands in its reach (unseen, the patrol is drawn off for good); Blight on a house in the market is the
## sign, on a brother sends him home ill (his afraid is free), on a house by a patrol guard about to see the shrine turns him.
static func act_veil(bc, ctx: Dictionary) -> String:
	if _ab() == "t1":
		return Board.act_veil(bc, ctx)
	var d := _d(ctx)
	var g := _danger(d)
	if g != null and _ready(bc, ctx, "doom"):
		var did := _doom(ctx, g)
		if did != "":
			return did
	if g != null and _ready(bc, ctx, "slumber") and _clear_of(d, "slumber", g.ground_pos, 0.4):
		return _cast(ctx, "slumber", g.ground_pos, "slumber on a patrol guard nearing the shrine: he sleeps")
	if g != null and _ready(bc, ctx, "blight"):
		var at := _look_spot(ctx, "blight", g)
		if at != Vector2.INF:
			return _cast(ctx, "blight", at, "blight a house by a patrol guard nearing the shrine: he looks")
	var i := _free_soon(d, ctx)
	if i >= 0 and _ready(bc, ctx, "blight"):
		return _cast(ctx, "blight", d.brothers[i].ground_pos, "blight the brother of afraid %d: he goes home sick, the afraid is free" % i)
	if _ready(bc, ctx, "blight") and not Board._unsigned(d).is_empty():
		var at := _sign_spot(ctx, "blight")
		if at != Vector2.INF:
			return _cast(ctx, "blight", at, "blight a house in the market: a sign for the doubters")
	if _ready(bc, ctx, "doom"):
		for p in _patrol(d):
			var did := _doom(ctx, p)
			if did != "":
				return did
	i = _free_late(d, ctx)
	if i >= 0 and _ready(bc, ctx, "blight"):
		return _cast(ctx, "blight", d.brothers[i].ground_pos, "blight the brother of afraid %d: he goes home sick, the afraid is free" % i)
	return ""


## Silent Doom on `g` where nobody else stands within its reach and a margin.
static func _doom(ctx: Dictionary, g: Person) -> String:
	var d := _d(ctx)
	var r := GodT1.doom_r(ctx.crowd, g.ground_pos)
	for group: Array[Person] in [ctx.crowd.citizens, ctx.crowd.soldiers]:
		for p in group:
			if is_instance_valid(p) and p != g and p.is_alive() and not p.inside and p.ground_pos.distance_to(g.ground_pos) <= r + 0.5:
				return ""
	return _cast(ctx, "doom", g.ground_pos, "silent doom on a patrol guard (%.1f off the shrine's door): unseen, the patrol is one less" % g.ground_pos.distance_to(d.door))


# --- Passage: Skylift, Windfall (Hound Gate, Hellmouth Spark kept in hand) ---

## Skylift each patrol guard out of the walls (nobody spared in the beam), the brother of an afraid man too; Windfall of goods in the market is the sign, and by a
## patrol guard about to see the shrine turns him (he goes to the heap).
static func act_passage(bc, ctx: Dictionary) -> String:
	if _ab() == "t1":
		return Board.act_passage(bc, ctx)
	var d := _d(ctx)
	var g := _danger(d)
	if g != null and _ready(bc, ctx, "skylift"):
		var did := _lift(bc, ctx, g, "a patrol guard nearing the shrine")
		if did != "":
			return did
	if g != null and _ready(bc, ctx, "windfall"):
		var at := _look_spot(ctx, "windfall", g)
		if at != Vector2.INF:
			return _cast(ctx, "windfall", at, "windfall of goods by a patrol guard nearing the shrine: he goes to the heap", {"dir": (at - g.ground_pos).orthogonal().normalized(), "mode": "goods"})
	var i := _free_soon(d, ctx)
	if i >= 0 and _ready(bc, ctx, "skylift"):
		Board._freeing(ctx, 5.0)
		var did := _lift(bc, ctx, d.brothers[i], "the brother of afraid %d" % i, true)
		if did != "":
			return did
	if _ready(bc, ctx, "windfall") and not Board._unsigned(d).is_empty():
		var at := _sign_spot(ctx, "windfall")
		if at != Vector2.INF:
			var dir := (at - _doubt_mid(d)).orthogonal().normalized()
			return _cast(ctx, "windfall", at, "windfall of goods in the market: a sign for the doubters", {"dir": dir if dir.length() > 0.1 else Vector2.RIGHT, "mode": "goods"})
	if _ready(bc, ctx, "skylift"):
		for p in _patrol(d):
			var did := _lift(bc, ctx, p, "a patrol guard")
			if did != "":
				return did
	i = _free_late(d, ctx)
	if i >= 0 and _ready(bc, ctx, "skylift"):
		Board._freeing(ctx, 5.0)
		var did := _lift(bc, ctx, d.brothers[i], "the brother of afraid %d" % i, true)
		if did != "":
			return did
	return ""


## Skylift `who` out of the walls when nobody else spared stands in the beam (`own`: he is a brother, himself spared).
static func _lift(bc, ctx: Dictionary, who: Person, what: String, own := false) -> String:
	var d := _d(ctx)
	var from := GodT1.road_ahead(who, SkyliftFx.T_TAKE) if who.has_goal() else who.ground_pos
	for q in _spare(d):
		if (not own or q != who) and q.ground_pos.distance_to(from) <= SKY_R + 0.4:
			return ""
	var did := GodT1.lift_out(bc, ctx, who, func(f: Vector2) -> Vector2: return GodT1.outside_spot(bc, ctx, f, OUT_REACH))
	if did == "":
		return ""
	ctx.memo["plast"] = _t(ctx)
	return "skylift %s out of the walls %s" % [what, did]


# --- Decree: Leaving and Breathing Is Prohibited (Redefine, Bound in Law kept in hand) ---

## The amber (Leaving Is Prohibited where a patrol guard will stand as it seals, then Breathing Is Prohibited on him held there) on each patrol guard where nobody
## spared would be held; Breathing Is Prohibited beside a brother frightens him off his afraid; a law on empty ground in the market is the sign, and by a patrol guard
## about to see the shrine turns him.
static func act_decree(bc, ctx: Dictionary) -> String:
	if _ab() == "t1":
		return Board.act_decree(bc, ctx)
	var d := _d(ctx)
	var follow := GodT1.amber_breath(bc, ctx)
	if follow != "":
		ctx.memo["plast"] = _t(ctx)
		return follow
	if GodT1.amber_pending(ctx):
		return ""
	var g := _danger(d)
	if g != null:
		var did := _amber(bc, ctx, g)
		if did != "":
			return did
		for key: String in ["noleave", "breath"]:
			if _ready(bc, ctx, key):
				var at := _look_spot(ctx, key, g)
				if at != Vector2.INF:
					return _cast(ctx, key, at, "a law by a patrol guard nearing the shrine: he looks")
	var i := _free_soon(d, ctx)
	if i >= 0 and _ready(bc, ctx, "breath"):
		return _decree_free(ctx, i)
	for p in _patrol(d):
		var did := _amber(bc, ctx, p)
		if did != "":
			return did
	if not Board._unsigned(d).is_empty():
		for key: String in ["noleave", "breath"]:
			if _ready(bc, ctx, key):
				var at := _sign_spot(ctx, key)
				if at != Vector2.INF:
					return _cast(ctx, key, at, "a law on empty ground in the market: a sign for the doubters")
	i = _free_late(d, ctx)
	if i >= 0 and _ready(bc, ctx, "breath"):
		return _decree_free(ctx, i)
	return ""


static func _decree_free(ctx: Dictionary, i: int) -> String:
	var d := _d(ctx)
	var b := d.brothers[i]
	var away := (b.ground_pos - d.afraid[i].ground_pos).normalized()
	Board._freeing(ctx, 4.0)
	return _cast(ctx, "breath", b.ground_pos + away * 0.8, "breathing is prohibited on the brother of afraid %d, away from his afraid: he runs from the air" % i)


## The amber on `g`: the cell where he will stand as it seals, holding nobody spared (and choking none of them).
static func _amber(bc, ctx: Dictionary, g: Person) -> String:
	var d := _d(ctx)
	var at := GodT1.road_ahead(g, NoLeaveFx.T_SEAL)
	var aim := GodT1.amber_aim(ctx.crowd, at, [g], 0.8)
	var c: Vector2 = aim.at
	for q in _spare(d):
		if q.ground_pos.distance_to(c) <= NoLeaveFx.RADIUS + BreathFx.RADIUS + 0.6:
			return ""  # (the breath may land anywhere in the cell: none of the spared within its reach of the cell's edge)
	if int(aim.doomed) > 1 or not _off_ways(d, c, BreathFx.RADIUS + 1.5):
		return ""
	if not GodT1.cast_amber(bc, ctx, c, [g]):
		return ""
	ctx.memo["plast"] = _t(ctx)
	return "leaving is prohibited where a patrol guard will stand (%.1f off the shrine's door): the breath follows" % c.distance_to(d.door)


## No poor man's straight way to the shrine's door passes within `r` of `at` (the air lingers there: one walking through it chokes).
static func _off_ways(d: PrayersBoardDirector, at: Vector2, r: float) -> bool:
	for p in d.grieving:
		if _alive(p) and not p.inside and Geometry2D.get_closest_point_to_segment(at, p.ground_pos, d.door).distance_to(at) <= r:
			return false
	return true


# --- Dominion: Mind Whisper, Discord (Madness Bloom, Will-o'-Wisp kept in hand) ---

## Discord each patrol guard (confused on his beat he forgets the watch for the night); Mind Whisper a brother away from his afraid; a doubter is whispered toward the
## shrine's door (into its ring he is answered by hand); a light by a patrol guard about to see the shrine draws him off it.
static func act_dominion(bc, ctx: Dictionary) -> String:
	if _ab() == "t1":
		return Board.act_dominion(bc, ctx)
	var d := _d(ctx)
	var g := _danger(d)
	if g != null and _ready(bc, ctx, "discord") and _clear_of(d, "discord", g.ground_pos, DiscordFx.DISCORD_R + 0.4):
		return _cast(ctx, "discord", g.ground_pos, "discord a patrol guard nearing the shrine: he forgets the watch")
	if g != null and _ready(bc, ctx, "wisp"):
		var at := g.ground_pos + (g.ground_pos - d.door).normalized() * 2.0
		if _clear_of(d, "wisp", at, WillOWisp.LURE_REACH + 1.0):
			return _cast(ctx, "wisp", at, "a light by a patrol guard nearing the shrine: he goes to look")
	if _ready(bc, ctx, "discord"):
		for p in _patrol(d):
			if _clear_of(d, "discord", p.ground_pos, DiscordFx.DISCORD_R + 0.4):
				return _cast(ctx, "discord", p.ground_pos, "discord a patrol guard on his beat: he forgets the watch for the night")
	if _ready(bc, ctx, "whisper"):
		for i in Board._kept(d, ctx):
			var b := d.brothers[i]
			var to := Board._spot_toward(ctx, b, b.ground_pos + (b.ground_pos - d.afraid[i].ground_pos), Board.BROTHER_AWAY)
			if to != Vector2.INF and not b.shaken() and not b.held_by_god():
				var did := _cast(ctx, "whisper", b.ground_pos, "whisper the brother of afraid %d away from him" % i, {"target": b, "to": to})
				if did != "":
					return did
		for p in Board._unsigned(d):
			if p.mind == Person.Mind.WHISPERED or p.held_by_god():
				continue
			var to := _toward_door(ctx, p)
			if to != Vector2.INF:
				var did := _cast(ctx, "whisper", p.ground_pos, "whisper a doubter toward the shrine's door (%.1f off it)" % to.distance_to(d.door), {"target": p, "to": to})
				if did != "":
					return did  # (one the whisper refuses -- the same man again within its 20 s -- is passed over for the next)
	return ""


## Where a whisper sends doubter `p` toward the shrine's door: inside its ring when the door lies within the whisper's reach, else as far along the way as it goes.
static func _toward_door(ctx: Dictionary, p: Person) -> Vector2:
	var d := _d(ctx)
	var gap := p.ground_pos.distance_to(d.door)
	if gap <= MindWhisperFx.REACH - 0.5 + Board.RING_SPOT:
		return Board._ring_spot(d, p)
	return Board._spot_toward(ctx, p, d.door, MindWhisperFx.REACH - 1.0)
