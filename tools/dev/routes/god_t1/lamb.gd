extends RefCounted
## The scripted player's per-type policies for The Lost Lamb (god T1R, spec 9 and 7.3): one act_<type>(bc, ctx) for each god type, playing only that type's
## two Tier 1 powers (GodTree.keys_for(type, 1)); behaviour_check --god=<type>:1 plays them through _scripted(). `bc` is the behaviour_check
## script, ctx = {rules, slots, d (the director), crowd, memo, mission} as for tier1_b.gd.
##
## The shape of the night: he hides at the north-east fountain until the god leads him (a whisper, a Wisp), a startle near him, or 1:00 --
## then he runs for the west gate on his road (the grid's way to `exit_at`) at his slow pace, and everything that would see him (SIGHT
## 2.5) must be cleared from it or kept off it: two patrols, the watch at the gate (an inner and an outer post, each judged on sight
## before the way out) and, from 2:30, the searchers. A player works the soldiers ahead of him in the order he meets them.

## God gate marker (Tier 1 rework G3): `const BOARD := true` makes god_gate.sh play this mission's board version, judged at wins 3/3. A branch flips it.
const BOARD := true
## The idle allowance (seconds) a per-type pair may have, read by god_gate.sh off the board only (Lamb x Death, D46).
const IDLE_MAX := {"death": 60}

## The types whose policy is written.
const FILLED := ["ruin", "death", "veil", "passage", "decree", "dominion"]

## A patrol is worked when its beat passes this near his road (SIGHT 2.5 and a margin for its ring).
const BEAT_NEAR := 3.2
## A killing blow lands this far (plus its radius) from him at the least, or it takes him too.
const BLOW_GAP := 0.4
## His seizer is struck when he trails him by more than the blow's radius plus this.
const SEIZER_GAP := 0.4
## Death Mark: how far a citizen may be from him to be marked for the run (the mark dies 10 s on, slowed, within BOLT_REACH of him).
const MARK_NEAR := 2.0
## Death: his run is started once no more than RUN_PATROLS patrolmen live, or at RUN_AT; a zombie rises only this far from him or more
## (every body in the cast's ring).
const RUN_PATROLS := 2
const RUN_AT := 40.0
const ZOMBIE_CLEAR := RaiseTheDeadFx.SEEK



# --- Reading the night ---

## The pool wishes this policy pursues itself (WishPursuit.step skips them).
const WISH_OWN: Array = ["lamb_friend", "lamb_merciful", "lamb_shelter"]


## god_t1.gd, which preloads this file (so this file loads it when it needs it): its policy pieces.
static func _pieces() -> GDScript:
	return load("res://tools/dev/routes/god_t1.gd")


## The director when the night is on: he is alive and not out; null otherwise.
static func _lamb(ctx: Dictionary, bc = null) -> LostLambDirector:
	var d := ctx.d as LostLambDirector
	if d == null or not WarningDirector._alive(d.charge) or d.escaped or d.taken:
		return null
	# A seizure is reported where it falls, and by whom (the report lines come every ten seconds).
	var memo: Dictionary = ctx.memo
	if d.seizures != int(memo.get("seizures", 0)):
		memo.seizures = d.seizures
		if bc != null and WarningDirector._alive(d.seizer):
			print("BEHAVIOUR lamb seized by %s at (%.1f, %.1f), he at (%.1f, %.1f), clock %.1f" % [bc._lamb_who(d, d.seizer),
				(d.seizer as Person).ground_pos.x, (d.seizer as Person).ground_pos.y, d.charge.ground_pos.x, d.charge.ground_pos.y, d._clock])
	return d


## His road: the grid's way from where he stands to the way out, kept a second (he walks slowly).
static func _road(ctx: Dictionary, d: LostLambDirector) -> PackedVector2Array:
	var memo: Dictionary = ctx.memo
	var at: Vector2 = d.charge.ground_pos
	if memo.has("road") and d._clock - float(memo.road_at) < 1.0 and at.distance_to(memo.road_from) < 1.0:
		return memo.road
	var road := PackedVector2Array([at])
	road.append_array((ctx.crowd as Crowd)._grid.path(at, d.exit_at))
	memo.road = road
	memo.road_at = d._clock
	memo.road_from = at
	return road


## How near `p` lies to the road (x) and how far along it, from him, that nearest point is (y).
static func _probe(road: PackedVector2Array, p: Vector2) -> Vector2:
	if road.size() == 1:
		return Vector2(p.distance_to(road[0]), 0.0)
	var best := INF
	var along := 0.0
	var run := 0.0
	for i in range(1, road.size()):
		var a := road[i - 1]
		var b := road[i]
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		var g := p.distance_to(q)
		if g < best:
			best = g
			along = run + a.distance_to(q)
		run += a.distance_to(b)
	return Vector2(best, along)


## The living soldiers of an Array (the squads are untyped: any may be a freed body).
static func _living(squad: Array) -> Array[Person]:
	var out: Array[Person] = []
	for v: Variant in squad:
		if WarningDirector._alive(v) and not (v as Person).inside:
			out.append(v as Person)
	return out


## The soldiers worth working now, in the order he meets them: [{members, along, kind}]. A patrol is one whose beat meets his road; the
## watch's men and the searchers are each their own.
static func _squads(d: LostLambDirector, road: PackedVector2Array) -> Array:
	var out := []
	for k in d.patrols.size():
		var live := _living(d.patrols[k])
		if live.is_empty():
			continue
		var beat: PackedVector2Array = d.beats[k]
		var best := Vector2(INF, 0.0)
		var steps := int(beat[0].distance_to(beat[1]) / 0.5) + 1
		for i in steps + 1:
			var g := _probe(road, beat[0].lerp(beat[1], float(i) / float(steps)))
			if g.x < best.x:
				best = g
		if best.x <= BEAT_NEAR:
			out.append({"members": live, "along": best.y, "kind": "patrol"})
	for w in _living(d.watch):
		out.append({"members": [w] as Array[Person], "along": _probe(road, w.ground_pos).y, "kind": "watch"})
	for h in _living(d.hunters):
		out.append({"members": [h] as Array[Person], "along": _probe(road, h.ground_pos).y, "kind": "hunt"})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.along) < float(b.along))
	return out


## Where one blow of radius `r`, landing `delay` s after the cast, takes the squad: the middle of where its men will be when all of them
## fall within r of it, else the first of them alone. {"at", "n"}; Vector2.INF for no members.
static func _blow_at(squad: Dictionary, r: float, delay: float) -> Dictionary:
	var pts: Array[Vector2] = []
	var mid := Vector2.ZERO
	for m: Person in squad.members:
		pts.append(_pieces().road_ahead(m, delay))
		mid += pts.back()
	if pts.is_empty():
		return {"at": Vector2.INF, "n": 0}
	mid /= float(pts.size())
	var tight := true
	for p in pts:
		tight = tight and p.distance_to(mid) <= r - 0.1
	return {"at": mid if tight else pts[0], "n": pts.size() if tight else 1}


## The first squad (in the order he meets them) a blow of radius `r` (landing after `delay`) can take without taking him: {"at", "squad"}, or
## an empty dictionary.
static func _first_blow(d: LostLambDirector, ctx: Dictionary, r: float, delay: float) -> Dictionary:
	var lamb := d.charge
	for sq: Dictionary in _squads(d, _road(ctx, d)):
		var blow := _blow_at(sq, r, delay)
		var at: Vector2 = blow.at
		if at != Vector2.INF and lamb.ground_pos.distance_to(at) > r + BLOW_GAP:
			return {"at": at, "squad": sq}
	return {}


## Whether his seizer trails far enough ahead of him for a blow of radius `r` to take only the seizer.
static func _seizer_clear(d: LostLambDirector, r: float) -> bool:
	return d.held and WarningDirector._alive(d.seizer) \
		and d.charge.ground_pos.distance_to((d.seizer as Person).ground_pos) > r + SEIZER_GAP


## The negative case of the gate (D22): `--startle-only` (gate.sh --extra) plays Ruin's Ember or Veil's Blight at 0:00 and then casts nothing; the
## night must be lost, so that a short night is won by the play and not by the bolt alone.
static func _startle_only() -> bool:
	return "--startle-only" in OS.get_cmdline_user_args()


## The middle of where these soldiers stand.
static func _mid(members: Array) -> Vector2:
	var mid := Vector2.ZERO
	for m: Person in members:
		mid += m.ground_pos
	return mid / float(maxi(members.size(), 1))


static func _ready(bc, ctx: Dictionary, key: String) -> bool:
	return bc._slot_ready(ctx.rules, ctx.slots, key)


static func _cast(ctx: Dictionary, key: String, at: Vector2, extra := {}) -> void:
	WishPursuit.cast(ctx, ctx.rules, key, at, extra)
	ctx.memo.last_cast = (ctx.d as LostLambDirector)._clock


## A burnable building within `reach` of `from` (the nearest), or null: Ember's house for the run.
static func _house_near(ctx: Dictionary, from: Vector2, reach: float) -> Structure:
	var best: Structure = null
	for s in (ctx.crowd as Crowd)._env.structures():
		if not is_instance_valid(s) or s.destroyed or not FireManager.burns(s) or s.role == &"temple":
			continue
		var g: float = s.distance_to(from)
		if g <= reach and (best == null or g < best.distance_to(from)):
			best = s
	return best


# --- Ruin: Smite, Ember ---

## Ember a house beside him starts his run at once; Smite takes each patrol pair at its middle (both within 0.6), each watchman and each
## searcher in the order he meets them, and his seizer. Loud: the kills raise the town's alarm, and the rally takes the rest.
static func act_ruin(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	if ctx.d is LambBoardDirector:
		return _board_ruin(bc, ctx)
	var d := _lamb(ctx, bc)
	if d == null or d.charge.inside:
		return ""
	var lamb := d.charge
	if d.held and WarningDirector._alive(d.seizer):
		if _startle_only():
			return ""
		if _ready(bc, ctx, "smite") and _seizer_clear(d, SmiteFx.KILL_R):
			var s := d.seizer as Person
			_cast(ctx, "smite", _pieces().road_ahead(s, SmiteFx.T_STRIKE))
			return "smite his seizer"
		return ""
	if not d.bolting and not d.led and _ready(bc, ctx, "ember"):
		var house := _house_near(ctx, lamb.ground_pos, LostLambDirector.BOLT_REACH - 1.0)
		if house != null:
			_cast(ctx, "ember", house.center())
			return "ember a house beside him"
	if _ready(bc, ctx, "smite") and not _startle_only():
		var blow := _first_blow(d, ctx, SmiteFx.KILL_R, SmiteFx.T_STRIKE)
		if not blow.is_empty():
			_cast(ctx, "smite", blow.at)
			return "smite %s (%d)" % [blow.squad.kind, (blow.squad.members as Array).size()]
	return ""


# --- Veil: Silent Doom, Blight ---

## Blight his fountain starts his run at once; Silent Doom takes each patrol pair at its middle, each watchman and each searcher in the order he
## meets them, and his seizer once he trails it clear of the Doom.
static func act_veil(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	if ctx.d is LambBoardDirector:
		return _board_veil(bc, ctx)
	var d := _lamb(ctx, bc)
	if d == null or d.charge.inside:
		return ""
	if d.held and WarningDirector._alive(d.seizer):
		if _startle_only():
			return ""
		if _ready(bc, ctx, "doom") and _seizer_clear(d, SilentDoom.RADIUS):
			_cast(ctx, "doom", _pieces().road_ahead(d.seizer as Person, SilentDoom.T_STRIKE))
			return "doom his seizer"
		return ""
	if not d.bolting and not d.led and d.fountain != null and _ready(bc, ctx, "blight") and not d.fountain.blighted:
		_cast(ctx, "blight", d.fountain.center())
		return "blight his fountain"
	if _ready(bc, ctx, "doom") and not _startle_only():
		var blow := _first_blow(d, ctx, SilentDoom.RADIUS, SilentDoom.T_STRIKE)
		if not blow.is_empty():
			_cast(ctx, "doom", blow.at)
			return "doom %s (%d)" % [blow.squad.kind, (blow.squad.members as Array).size()]
	return ""


# --- Death: Death Mark, Raise the Dead ---

## The citizen nearest him within MARK_NEAR (a lay one, out of doors, not marked): Death Mark's victim whose death starts his run.
static func _citizen_beside(d: LostLambDirector, crowd: Crowd) -> Person:
	var best: Person = null
	for p in crowd.citizens:
		if not WarningDirector._alive(p) or p == d.charge or p.inside or p.statuses.has(&"frail") or d.reserved.has(p):
			continue
		var g := p.ground_pos.distance_to(d.charge.ground_pos)
		if g <= MARK_NEAR and (best == null or g < best.ground_pos.distance_to(d.charge.ground_pos)):
			best = p
	return best


## Death works the soldiers ahead of him in the order he meets them. Death Mark takes one man at a time (he dies 10 s on): a patrol's man, a
## watchman, a searcher, his seizer. Raise the Dead's ZOMBIE gets up from a soldier's body where he fell, among his own, when he is beyond its
## sight (ZOMBIE_CLEAR): it hunts the nearest, the soldiers at their posts are drawn to it, and whoever it kills gets up too. His run is started
## by a citizen marked beside him once the patrols are thinned (RUN_PATROLS), or at RUN_AT.
static func act_death(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	if ctx.d is LambBoardDirector:
		return _board_death(bc, ctx)
	var d := _lamb(ctx, bc)
	if d == null or d.charge.inside:
		return ""
	var lamb := d.charge
	var crowd: Crowd = ctx.crowd
	if d.held and WarningDirector._alive(d.seizer):
		if _ready(bc, ctx, "deathmark") and not (d.seizer as Person).statuses.has(&"frail"):
			_cast(ctx, "deathmark", (d.seizer as Person).ground_pos)
			return "death mark his seizer"
		return ""
	if _ready(bc, ctx, "raise"):
		var body := _zombie_body(d, crowd)
		if body != Vector2.INF:
			_cast(ctx, "raise", body, {"mode": "zombie"})
			return "raise a zombie among the soldiers (%.1f, %.1f)" % [body.x, body.y]
	var squads := _squads(d, _road(ctx, d))
	if not d.bolting and not d.led and _ready(bc, ctx, "deathmark") and (_patrolmen(d) <= RUN_PATROLS or d._clock >= RUN_AT):
		var one := _citizen_beside(d, crowd)
		if one != null:
			_cast(ctx, "deathmark", one.ground_pos)
			return "death mark a citizen beside him"
	if _ready(bc, ctx, "deathmark"):
		for sq: Dictionary in squads:
			var mark: Person = null
			for m: Person in sq.members:
				if m.ground_pos.distance_to(lamb.ground_pos) >= 2.0 and not m.statuses.has(&"frail"):
					mark = m
					break
			if mark != null:
				_cast(ctx, "deathmark", mark.ground_pos)
				return "death mark a %s" % sq.kind
	return ""


## The living patrolmen.
static func _patrolmen(d: LostLambDirector) -> int:
	var n := 0
	for k in d.patrols.size():
		n += _living(d.patrols[k]).size()
	return n


## A soldier's body a zombie may rise from: with a living soldier nearer it than any citizen (its first prey is one of them), and every body
## the click would raise (the ring, R28: all within RING_R of it, MOST at the most) beyond ZOMBIE_CLEAR of him. Its place, or Vector2.INF.
static func _zombie_body(d: LostLambDirector, crowd: Crowd) -> Vector2:
	if crowd.remains == null:
		return Vector2.INF
	for r in crowd.remains.all():
		if not r.soldier or not _ring_clear(d, crowd, r.pos):
			continue
		var near := DominionParts.near(crowd._field, r.pos, RaiseTheDeadFx.SEEK, 1)
		if not near.is_empty() and near[0].soldier:
			return r.pos
	return Vector2.INF


## True when every body a ZOMBIE cast at `at` would raise lies beyond ZOMBIE_CLEAR of him.
static func _ring_clear(d: LostLambDirector, crowd: Crowd, at: Vector2) -> bool:
	for b in crowd.remains.ring(at, RaiseTheDeadFx.RING_R, false, RaiseTheDeadFx.MOST):
		if b.pos.distance_to(d.charge.ground_pos) < ZOMBIE_CLEAR:
			return false
	return true


# --- Dominion: Mind Whisper, Discord ---

## Dominion: Discord a patrol that would see him on the road (a quarter-minute blind), Mind Whisper each watchman off his post in the half minute
## before he comes to the gate (blind while he walks to his spot and lingers, and a long walk back). He is never led: he bolts at 1:00. Before it,
## a Discord on patrol 1 is the work there is.
static func act_dominion(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	if ctx.d is LambBoardDirector:
		return _board_dominion(bc, ctx)
	var d := _lamb(ctx, bc)
	if d == null or d.charge.inside:
		return ""
	var lamb := d.charge
	var memo: Dictionary = ctx.memo
	var road := _road(ctx, d)
	var speed := maxf(lamb.walk_speed, 0.3)
	if d.held and WarningDirector._alive(d.seizer):
		if _ready(bc, ctx, "discord"):
			_cast(ctx, "discord", (d.seizer as Person).ground_pos)
			return "discord his seizer"
		return ""
	var remaining := _length(road)
	# The watch: each man whispered off to the spot farthest from his road, when the rest of it takes him less than WATCH_LEAD seconds.
	if d.bolting and _ready(bc, ctx, "whisper") and remaining / speed <= WATCH_LEAD:
		for w in _living(d.watch):
			if w.mind == Person.Mind.WHISPERED or w.shaken() or w.held_by_god():
				continue
			var spot := _spot_off_road(d, road, w.ground_pos)
			_cast(ctx, "whisper", w.ground_pos, {"target": w, "to": spot})
			return "whisper a watchman to (%.1f, %.1f)" % [spot.x, spot.y]
	# A patrol that would see him: Discord on its middle.
	if _ready(bc, ctx, "discord") and (d.bolting or d._clock >= DISCORD_FILL_AT):
		for sq: Dictionary in _squads(d, road):
			if sq.kind != "patrol":
				continue
			var mid := _mid(sq.members)
			var tight := true
			for m: Person in sq.members:
				tight = tight and m.ground_pos.distance_to(mid) <= DiscordFx.DISCORD_R - 0.2
			var near := _probe(road, mid)
			var meets := near.x <= DISCORD_NEAR and near.y / speed <= DISCORD_LEAD
			if tight and (meets or not d.bolting):
				_cast(ctx, "discord", mid)
				return "discord a patrol"
	# Between the strokes: a patrol's man whispered off his beat, so the stretch is not idle (and the patrol thinner).
	if _ready(bc, ctx, "whisper") and d._clock - float(memo.get("last_cast", 0.0)) >= WHISPER_FILL_GAP and remaining / speed > WATCH_LEAD:
		for sq: Dictionary in _squads(d, road):
			if sq.kind != "patrol":
				continue
			for m: Person in sq.members:
				if not m.shaken() and not m.held_by_god():
					var spot := _spot_off_road(d, road, m.ground_pos)
					_cast(ctx, "whisper", m.ground_pos, {"target": m, "to": spot})
					return "whisper a patrolman off his beat to (%.1f, %.1f)" % [spot.x, spot.y]
	return ""


## A walkable spot within Mind Whisper's reach of `from`, as far from his road as any of a few candidates (east, west and north of the gate).
static func _spot_off_road(d: LostLambDirector, road: PackedVector2Array, from: Vector2) -> Vector2:
	var best := d.guardhouse
	var far := -1.0
	for c in [d.guardhouse, d.gate_at + Vector2(-4.0, -3.0), d.gate_at + Vector2(-2.0, -7.0)]:
		var g := d._walkable(c)
		if from.distance_to(g) > MindWhisperFx.REACH - 0.5:
			g = d._walkable(from + (g - from).normalized() * (MindWhisperFx.REACH - 0.5))
		var off := _probe(road, g).x
		if off > far:
			far = off
			best = g
	return best


## Dominion: the watch is whispered off when the rest of his road takes him less than this (seconds); a patrol is Discorded when it comes within
## DISCORD_NEAR of his road and he reaches that place within DISCORD_LEAD s; before he bolts, a Discord on patrol 1 from DISCORD_FILL_AT.
const WATCH_LEAD := 24.0
const DISCORD_NEAR := 3.5
const DISCORD_LEAD := 9.0
const DISCORD_FILL_AT := 30.0
## Seconds without a cast after which Dominion whispers a patrolman off his beat.
const WHISPER_FILL_GAP := 28.0


# --- Passage: Skylift, Windfall ---

## The first `length` units of the road (at least its first point, so a probe has a segment to measure).
static func _prefix(road: PackedVector2Array, length: float) -> PackedVector2Array:
	var out := PackedVector2Array([road[0]])
	var run := 0.0
	for i in range(1, road.size()):
		var seg := road[i - 1].distance_to(road[i])
		if run + seg >= length:
			out.append(road[i - 1].move_toward(road[i], length - run))
			return out
		out.append(road[i])
		run += seg
	return out


static func _length(road: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, road.size()):
		total += road[i - 1].distance_to(road[i])
	return total


## Where Passage's beam sets the soldiers off the way out down: Aldermere's north-west corner (FLING_TO, which has no way back to the streets);
## another town's, the corner of its old town farthest from the gate.
static func _far_corner(d: LostLambDirector) -> Vector2:
	if City.current().id() == &"aldermere":
		return d._walkable(FLING_TO)
	var town := City.current().town().grow(-1.0)
	var best := town.position
	for c in [town.position, Vector2(town.end.x, town.position.y), town.end, Vector2(town.position.x, town.end.y)]:
		if c.distance_to(d.gate_at) > best.distance_to(d.gate_at):
			best = c
	return d._walkable(best)


## Passage: Skylift clears the way out, then lifts him through it. Each soldier who would see him at the way out (watching, within SIGHT + LIFT_MARGIN
## of it: the watch's two posts both lie within one beam of their middle) is taken by the beam and set down in the far corner (Aldermere's has no
## way back to the streets, D25); with the way out clear, the beam takes him where he stands and sets him down on it, and he is out. Seized, his
## seizer is crushed by a Windfall of stone laid across the seizer's way, clear of him: he is free again, and the beam takes him on.
static func act_passage(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	if ctx.d is LambBoardDirector:
		return _board_passage(bc, ctx)
	var d := _lamb(ctx, bc)
	if d == null or d.charge.inside:
		return ""
	var lamb := d.charge
	if d.held and WarningDirector._alive(d.seizer):
		var s := d.seizer as Person
		if _ready(bc, ctx, "windfall"):
			# Where the seizer and he will stand when it lands: the line across the seizer's way there, none of its heaps within reach of the boy.
			var at: Vector2 = _pieces().road_ahead(s, WindfallFx.T_DROP)
			var his: Vector2 = _pieces().road_ahead(lamb, WindfallFx.T_DROP)
			var way := (at - his).normalized() if at.distance_to(his) > 0.05 else Vector2.RIGHT
			var clear := true
			for r in WindfallFx.rects(at, way.orthogonal()):
				clear = clear and r.get_center().distance_to(his) > WindfallFx.HIT_R + CRUSH_ROOM
			if clear:
				_cast(ctx, "windfall", at, {"dir": way.orthogonal(), "mode": "stone"})
				return "windfall on his seizer at (%.1f, %.1f)" % [at.x, at.y]
		return ""
	if not _ready(bc, ctx, "skylift"):
		return ""
	var eyes := _eyes_on_exit(d)
	if not eyes.is_empty():
		var at := _lift_aim(eyes)
		_cast(ctx, "skylift", at, {"to": _far_corner(d)})
		return "skylift %d soldier(s) off the way out at (%.1f, %.1f) to the far corner" % [SkyliftFx.lifted_at(ctx.crowd._field, at).size(), at.x, at.y]
	var from: Vector2 = _pieces().road_ahead(lamb, SkyliftFx.T_TAKE) if lamb.has_goal() else lamb.ground_pos
	_cast(ctx, "skylift", from, {"to": d.exit_at})
	return "skylift him from (%.1f, %.1f) onto the way out" % [from.x, from.y]


## The soldiers watching for him who stand within SIGHT + LIFT_MARGIN of the way out (they would see him set down there), the nearest it first.
static func _eyes_on_exit(d: LostLambDirector) -> Array[Person]:
	var out: Array[Person] = []
	for v: Variant in d._watchers():
		if d._watching(v) and (v as Person).ground_pos.distance_to(d.exit_at) <= EscortDirector.SIGHT + LIFT_MARGIN:
			out.append(v as Person)
	out.sort_custom(func(a: Person, b: Person) -> bool: return a.ground_pos.distance_to(d.exit_at) < b.ground_pos.distance_to(d.exit_at))
	return out


## Where one beam takes the most of `eyes` (where each will stand when it takes): their middle when all lie within its radius of it (less a margin
## for their shifting on post), else the nearest the way out alone.
static func _lift_aim(eyes: Array[Person]) -> Vector2:
	var pts: Array[Vector2] = []
	var mid := Vector2.ZERO
	for e in eyes:
		pts.append(_pieces().road_ahead(e, SkyliftFx.T_TAKE))
		mid += pts.back()
	mid /= float(pts.size())
	for p in pts:
		if p.distance_to(mid) > SkyliftFx.RADIUS - 0.4:
			return pts[0]
	return mid


## Passage: a soldier this much beyond SIGHT of the way out is lifted off it too (he shifts about his post); a seizer is crushed only when every
## heap of the line lands at least this much beyond its blow's reach of the boy, else the policy waits a look.
const LIFT_MARGIN := 0.5
const CRUSH_ROOM := 0.1
## Where the beam sets the soldiers lifted off the way out down: Aldermere's north-west pocket.
const FLING_TO := Vector2(-12.0, -12.0)


# --- Decree: Leaving Is Prohibited, Breathing Is Prohibited ---

## Decree: the soldiers who would see him, in the order he meets them (a patrol pair together, the watch's two men together), are walled in amber
## where they will stand as it seals and the breath follows (_pieces().cast_amber(), amber_breath()): held, they cannot run from the airless circle,
## and die three seconds on. Only where neither the cell nor the breath can reach the ground he walks while they last (he bolts past fear, so a
## breath on his road would choke him). Seized, his seizer is put to flight by the breath alone, laid beyond him from the boy so it takes the
## seizer and leaves the boy out of it (_breath_seizer()): a soldier choking is off his errand, and lets him go. First, the breath on empty
## ground beside him (_startle_at()) starts his run at once, as Ruin's Ember does: a loud power's danger near him.
static func act_decree(bc, ctx: Dictionary) -> String:
	var wish_cast := WishPursuit.step(bc, ctx, ctx.rules, ctx.slots, WISH_OWN)  # (shared pool) off without --wish-route
	if wish_cast != "":
		return wish_cast
	if ctx.d is LambBoardDirector:
		return _board_decree(bc, ctx)
	var d := _lamb(ctx, bc)
	if d == null or d.charge.inside:
		return ""
	var follow: String = _pieces().amber_breath(bc, ctx)
	if follow != "":
		ctx.memo.last_cast = d._clock
		return follow
	if _pieces().amber_pending(ctx):
		return ""
	var lamb := d.charge
	if d.held and WarningDirector._alive(d.seizer):
		if _ready(bc, ctx, "breath"):
			var at := _breath_seizer(d)
			if at != Vector2.INF:
				_cast(ctx, "breath", at)
				return "breathing is prohibited on his seizer, beyond him: he chokes and lets go"
		return ""
	if not d.bolting and not d.led and _ready(bc, ctx, "breath"):
		var near := _startle_at(ctx, d)
		if near != Vector2.INF:
			_cast(ctx, "breath", near)
			return "breathing is prohibited on empty ground beside him (%.1f off): he bolts" % near.distance_to(lamb.ground_pos)
	var road := _road(ctx, d)
	var speed := maxf(lamb.walk_speed, 0.3)
	# The ground he walks while the law and the air last (he may bolt at any moment: a death near him starts him).
	var walk := _prefix(road, (NoLeaveFx.T_SEAL + NoLeaveFx.HOLD_TIME) * speed)
	var squads := _squads(d, road)
	var watch := _living(d.watch)
	if watch.size() > 1:
		squads = squads.filter(func(sq: Dictionary) -> bool: return sq.kind != "watch")
		squads.append({"members": watch, "along": _probe(road, _mid(watch)).y, "kind": "watch"})
		squads.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.along) < float(b.along))
	for sq: Dictionary in squads:
		var pts: Array[Vector2] = []
		var mid := Vector2.ZERO
		for m: Person in sq.members:
			pts.append(_pieces().road_ahead(m, NoLeaveFx.T_SEAL))
			mid += pts.back()
		mid /= float(pts.size())
		var tight := true
		for g in pts:
			tight = tight and g.distance_to(mid) <= NoLeaveFx.RADIUS - LIP_IN
		if not tight or _probe(walk, mid).x < NoLeaveFx.RADIUS + LIP_MARGIN:
			continue
		if _pieces().cast_amber(bc, ctx, mid, sq.members):
			ctx.memo.last_cast = d._clock
			return "leaving is prohibited on the %s (%d): the breath follows" % [sq.kind, (sq.members as Array).size()]
	return ""


## Where the breath startles him into his run (a loud power's danger within BOLT_REACH of him) and takes the fewest (none if it can): ground
## STARTLE_AT from him round the compass, walkable, its circle STARTLE_CLEAR off the ground he walks while it lasts (he would choke).
## Vector2.INF for none.
static func _startle_at(ctx: Dictionary, d: LostLambDirector) -> Vector2:
	var crowd: Crowd = ctx.crowd
	var best := Vector2.INF
	var fewest := 1 << 20
	# The ground he walks once he bolts, while the air is out (he runs past fear: into it, he would choke).
	var walk := _prefix(_road(ctx, d), (BreathFx.T_LAND + BreathFx.HOLD_TIME + 1.0) * maxf(d.charge.walk_speed, STARTLE_PACE))
	for far: float in STARTLE_AT:
		for k in 16:
			var g := d.charge.ground_pos + Vector2.from_angle(TAU * float(k) / 16.0) * far
			if not crowd._grid.walkable(g) or _probe(walk, g).x < BreathFx.RADIUS + STARTLE_CLEAR:
				continue
			var n := 0
			for e in crowd._field.in_radius(g, BreathFx.RADIUS + 0.5):
				var p := e as Person
				if p != null and p.is_alive() and not p.inside:
					n += 1
			if n < fewest:
				best = g
				fewest = n
	return best


## The breath that starts his run lands this far from him (BOLT_REACH is 6), its edge at least STARTLE_CLEAR off him.
const STARTLE_AT := [4.5, 5.0, 4.0]
const STARTLE_CLEAR := 1.2
## The least pace his walk is reckoned at for that (his bolt is a walk: CHARGE_PACE of a citizen's).
const STARTLE_PACE := 0.6


## Where the breath takes his seizer and not him: on the line from the boy through the seizer (where each will stand as it lands), as far
## beyond the seizer as keeps him LIP_IN inside its edge, when the boy then stands BOY_CLEAR beyond it; Vector2.INF when he trails too close.
static func _breath_seizer(d: LostLambDirector) -> Vector2:
	var s: Vector2 = _pieces().road_ahead(d.seizer as Person, BreathFx.T_LAND)
	var boy: Vector2 = _pieces().road_ahead(d.charge, BreathFx.T_LAND)
	var away := s - boy
	if away.length() < 0.05:
		return Vector2.INF
	var at := s + away.normalized() * (BreathFx.RADIUS - LIP_IN)
	return at if boy.distance_to(at) >= BreathFx.RADIUS + BOY_CLEAR else Vector2.INF


## A cell is laid only where its circle keeps LIP_MARGIN off the ground he walks while it and the breath last (it would hold him, and the air
## would choke him), and on soldiers who all stand LIP_IN inside its edge. The breath on his seizer leaves him BOY_CLEAR beyond its edge.
const LIP_MARGIN := 1.5
const LIP_IN := 0.4
const BOY_CLEAR := 0.3


## The numbers a report line prints: where he is, who holds him, where the soldiers of each patrol and the watch stand.
static func state(bc, ctx: Dictionary) -> String:
	if ctx.d is LambBoardDirector:
		return _board_state(ctx)
	var d := ctx.d as LostLambDirector
	if d == null or not WarningDirector._alive(d.charge):
		return ""
	var gap := d.charge.ground_pos.distance_to(d.gate_at)
	var who := ""
	if d.held and WarningDirector._alive(d.seizer):
		who = " seizer=%s" % bc._lamb_who(d, d.seizer)
	var seen := ""
	for k in d.patrols.size():
		for p in _living(d.patrols[k]):
			seen += " p%d(%.0f,%.0f)" % [k + 1, p.ground_pos.x, p.ground_pos.y]
	for p in _living(d.watch):
		seen += " w(%.0f,%.0f)" % [p.ground_pos.x, p.ground_pos.y]
	return "he=(%.1f,%.1f) held=%s%s seizures=%d gate=%.1f watch_away=%s bolting=%s led=%s%s" % [d.charge.ground_pos.x, d.charge.ground_pos.y,
		d.held, who, d.seizures, gap, d.watch_away, d.bolting, d.led, seen]


# --- The board (Tier 1 rework L3): two ways out, an acolyte who guides himself, the Church investigator ---
##
## The acolyte sets out by himself the moment a way is CLEAR, so the god's work is to open the Side Gate LAST: the investigator (who finds him at the
## fountain, or seizes him on the road if he is afoot) first, then the east patrol where its beat meets his road, then the Side Gate's warden. A
## death or a loud blow within BOLT_REACH of him sends him running (seen, to the nearer way) while no way is clear, so those are made farther off.

## The Side Gate's index in LambBoardDirector.ways.
const B_SIDE := 0
## A kill or a loud blow is made this much farther than BOLT_REACH (plus its own reach) from him while he would bolt into a watched way.
const B_BOLT_MARGIN := 0.8
## Once a way is clear, a patrol is worked when its meeting with his road lies within this many units of road of him.
const B_LEAD := 8.0
## Decree: a cell and breath dooming more than this many bystanders is waited out.
const B_DOOMED_MOST := 1
const B_DOOMED_LATE := 3
const B_WAIT_CROWD := 8.0
## Decree: after the breath scatters a crowd about the warden, the seal waits this long for him rather than going to a patrol.
const B_SCATTER_WAIT := 3.0
## Decree: the seal waits for the warden this long at most before it goes to a patrol.
const B_WARDEN_WAIT := 20.0
## Decree: a patrol whose beat meets his road within this many units of road of him is taken before the warden while no way is clear, if it may be.
const B_NEAR_ALONG := 10.0
## A patrol is worked when its beat passes this near his road (his halt looks SIGHT + 1 = 3.5 ahead, and a patrol walks a ring about its beat).
const B_BEAT_NEAR := 4.6
## Dominion: the investigator is whispered off when he is within this of the acolyte (or the acolyte is afoot and he is within B_INV_AFOOT).
const B_INV_NEAR := 14.0
const B_INV_AFOOT := 22.0
## Whisper: a spot to send a man to lies at least this far from the acolyte, and as far as it may from his road.
const B_SPOT_FAR := 11.0


## The director when the night is on (alive, not out), as _lamb() reads it.
static func _bd(bc, ctx: Dictionary) -> LambBoardDirector:
	var d := _lamb(ctx, bc)
	return d as LambBoardDirector


## His road to the Side Gate's way out (kept a second).
static func _b_road(ctx: Dictionary, d: LambBoardDirector) -> PackedVector2Array:
	var memo: Dictionary = ctx.memo
	var at: Vector2 = d.charge.ground_pos
	if memo.has("b_road") and d._clock - float(memo.b_road_at) < 1.0 and at.distance_to(memo.b_road_from) < 1.0:
		return memo.b_road
	var road := PackedVector2Array([at])
	road.append_array((ctx.crowd as Crowd)._grid.path(at, d.ways[B_SIDE].out))
	memo.b_road = road
	memo.b_road_at = d._clock
	memo.b_road_from = at
	return road


## How far along his road (units from him) it first comes within B_BEAT_NEAR of a patrol's beat; INF when it never does.
static func _b_meets(road: PackedVector2Array, beat: PackedVector2Array) -> float:
	var run := 0.0
	for i in range(1, road.size()):
		var a := road[i - 1]
		var b := road[i]
		var seg := a.distance_to(b)
		var steps := int(seg / 0.5) + 1
		for j in steps + 1:
			var pt := a.lerp(b, float(j) / float(steps))
			if pt.distance_to(Geometry2D.get_closest_point_to_segment(pt, beat[0], beat[1])) <= B_BEAT_NEAR:
				return run + a.distance_to(pt)
		run += seg
	return INF if road.size() > 1 else (0.0 if _probe(road, Geometry2D.get_closest_point_to_segment(road[0], beat[0], beat[1])).x <= B_BEAT_NEAR else INF)


## The threats in the order a player works them: the investigator, the Side Gate's warden (the way opens, he sets out), then each patrol whose beat
## meets the Side road (in the order he meets them) -- once a way is clear, a patrol only when he is within `lead` units of road of where it meets
## it, as a player meets it. [{members, along, kind}].
static func _b_order(d: LambBoardDirector, road: PackedVector2Array, lead := B_LEAD) -> Array:
	var out := []
	if WarningDirector._alive(d.investigator) and not d.is_leaving(d.investigator):
		var one: Array[Person] = [d.investigator as Person]
		out.append({"members": one, "along": -1.0, "kind": "investigator"})
	var wardens: Array[Person] = []
	for v: Variant in (d.ways[B_SIDE] as LambBoardDirector.Way).watchers:
		if WarningDirector._alive(v) and d._looking(v):
			wardens.append(v as Person)
	if not wardens.is_empty():
		out.append({"members": wardens, "along": INF, "kind": "warden"})
	var patrols := []
	var open := d.way_clear(B_SIDE)
	for k in d.patrols.size():
		var live := _living(d.patrols[k])
		if live.is_empty():
			continue
		var beat: PackedVector2Array = d.beats[k]
		var meets := _b_meets(road, beat)
		if meets < INF and (not open or meets <= lead):
			patrols.append({"members": live, "along": meets, "kind": "patrol"})
	patrols.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.along) < float(b.along))
	out.append_array(patrols)
	return out


## A death or a loud blow at `at` (reaching `reach` about it) would not send him running into a watched way: a way is clear, he runs already, or it
## falls beyond BOLT_REACH and the margin.
static func _b_quiet(d: LambBoardDirector, at: Vector2, reach := 0.0) -> bool:
	return d.bolting or not d.clear_ways().is_empty() \
		or d.charge.ground_pos.distance_to(at) > LostLambDirector.BOLT_REACH + reach + B_BOLT_MARGIN


## The first threat (in order) a blow of radius `r`, landing `delay` s on, takes without taking him or sending him running: {"at", "squad"}, or {}.
static func _b_blow(d: LambBoardDirector, ctx: Dictionary, r: float, delay: float) -> Dictionary:
	for sq: Dictionary in _b_order(d, _b_road(ctx, d)):
		var at: Vector2 = _blow_at(sq, r, delay).at
		if at == Vector2.INF or d.charge.ground_pos.distance_to(at) <= r + BLOW_GAP or _spare(ctx, at, r):
			continue
		if sq.kind != "investigator" and not _b_quiet(d, at, r):
			continue
		return {"at": at, "squad": sq}
	return {}


## The first man (in order) who is not marked and may be marked without his death sending him running.
static func _b_mark(d: LambBoardDirector, ctx: Dictionary) -> Person:
	for sq: Dictionary in _b_order(d, _b_road(ctx, d)):
		for m: Person in sq.members:
			if m.statuses.has(&"frail") or m.ground_pos.distance_to(d.charge.ground_pos) < 2.0:
				continue
			if sq.kind == "investigator" or _b_quiet(d, m.ground_pos):
				return m
	return null


## A walkable spot within `reach` of `from`, at least B_SPOT_FAR from the acolyte, as far from his Side road as any of a ring of candidates.
static func _b_spot(d: LambBoardDirector, road: PackedVector2Array, from: Vector2, reach: float) -> Vector2:
	var best := Vector2.INF
	var far := -1.0
	for rad: float in [reach, reach * 0.7, reach * 0.45]:
		for k in 16:
			var g := d._walkable(from + Vector2.from_angle(TAU * float(k) / 16.0) * rad)
			if g.distance_to(from) > reach + 0.5 or g.distance_to(d.charge.ground_pos) < B_SPOT_FAR:
				continue
			var off := _probe(road, g).x
			if off > far:
				far = off
				best = g
	return best


## Walkable ground out of the walls at least `gap` from `from` (the nearest such): where a banished soldier is set down so that he is sent off the map
## (P4) and not left standing at his post, within POST_STAY of it. Vector2.INF for none.
static func _b_outside(ctx: Dictionary, from: Vector2, gap: float) -> Vector2:
	var grid: WalkGrid = ctx.crowd._grid
	var dist := gap
	while dist <= 40.0:
		var best := Vector2.INF
		for i in 24:
			var g := from + Vector2.from_angle(TAU * float(i) / 24.0) * dist
			if Walls.outside(g) and (grid == null or grid.walkable(g)):
				if best == Vector2.INF or g.distance_squared_to(from) < best.distance_squared_to(from):
					best = g
		if best != Vector2.INF:
			return best
		dist += 0.5
	return Vector2.INF


# --- Ruin ---

## Smite, in order: the investigator, the east patrol, the warden (opening the way last). Loud, so each blow falls beyond his bolt reach.
static func _board_ruin(bc, ctx: Dictionary) -> String:
	var d := _bd(bc, ctx)
	if d == null:
		return ""
	if d.held and WarningDirector._alive(d.seizer):
		if _ready(bc, ctx, "smite") and _seizer_clear(d, SmiteFx.KILL_R):
			_cast(ctx, "smite", _pieces().road_ahead(d.seizer as Person, SmiteFx.T_STRIKE))
			return "smite his seizer"
		return ""
	if _ready(bc, ctx, "smite"):
		var blow := _b_blow(d, ctx, SmiteFx.KILL_R, SmiteFx.T_STRIKE)
		if not blow.is_empty():
			_cast(ctx, "smite", blow.at)
			return "smite %s (%d)" % [blow.squad.kind, (blow.squad.members as Array).size()]
	return ""


# --- Veil ---

## Silent Doom, in order: the investigator, the east patrol; Blight (else Doom) on the warden, who falls ill and goes home.
static func _board_veil(bc, ctx: Dictionary) -> String:
	var d := _bd(bc, ctx)
	if d == null:
		return ""
	if d.held and WarningDirector._alive(d.seizer):
		if _ready(bc, ctx, "doom") and _seizer_clear(d, SilentDoom.RADIUS):
			_cast(ctx, "doom", _pieces().road_ahead(d.seizer as Person, SilentDoom.T_STRIKE))
			return "doom his seizer"
		return ""
	if _merciful(ctx):
		return _veil_merciful(bc, ctx, d)
	var order := _b_order(d, _b_road(ctx, d))
	if _ready(bc, ctx, "blight"):
		for sq: Dictionary in order:
			if sq.kind == "warden" and not _spare(ctx, ((sq.members as Array)[0] as Person).ground_pos, 0.5):
				_cast(ctx, "blight", ((sq.members as Array)[0] as Person).ground_pos)
				return "blight the warden"
			if sq.kind == "investigator":
				break
	if _ready(bc, ctx, "doom"):
		var blow := _b_blow(d, ctx, SilentDoom.RADIUS, SilentDoom.T_STRIKE)
		if not blow.is_empty():
			_cast(ctx, "doom", blow.at)
			return "doom %s (%d)" % [blow.squad.kind, (blow.squad.members as Array).size()]
	return ""


# --- Death ---

## Death Mark (2 s cooldown, 4.5 s to death, no leap at level 1): one man at a time in order -- the investigator at once (frail and slow, he cannot
## catch him, and dies where he stands), each patrolman, the warden last, once the rest are dead.
static func _board_death(bc, ctx: Dictionary) -> String:
	var d := _bd(bc, ctx)
	if d == null:
		return ""
	if d.held and WarningDirector._alive(d.seizer):
		if _ready(bc, ctx, "deathmark") and not (d.seizer as Person).statuses.has(&"frail"):
			_cast(ctx, "deathmark", (d.seizer as Person).ground_pos)
			return "death mark his seizer"
		return ""
	if _ready(bc, ctx, "deathmark"):
		var m := _b_mark(d, ctx)
		if m != null:
			_cast(ctx, "deathmark", m.ground_pos)
			return "death mark %s at (%.1f, %.1f)" % ["the investigator" if m == d.investigator else "a soldier", m.ground_pos.x, m.ground_pos.y]
	return ""


# --- Passage ---

## Skylift, in order: the investigator out of the walls (gone for good, P4), the warden out of the walls (the way is clear and he sets out), then
## the acolyte himself to the Side Gate's way out (a set-down on a clear way counts out at once). A seizer is crushed by a Windfall as before.
static func _board_passage(bc, ctx: Dictionary) -> String:
	var d := _bd(bc, ctx)
	if d == null:
		return ""
	var lamb := d.charge
	if d.held and WarningDirector._alive(d.seizer):
		var s := d.seizer as Person
		if _merciful(ctx):  # no soldier dies: the seizer is lifted out of the walls, and the acolyte with him if he is near
			if _ready(bc, ctx, "skylift"):
				var sat: Vector2 = _pieces().road_ahead(s, SkyliftFx.T_TAKE)
				var sto := _b_outside(ctx, sat, LambBoardDirector.POST_STAY + 1.5)
				if sto != Vector2.INF:
					_cast(ctx, "skylift", sat, {"to": sto})
					return "skylift his seizer out of the walls"
			return ""
		if _ready(bc, ctx, "windfall"):
			var at: Vector2 = _pieces().road_ahead(s, WindfallFx.T_DROP)
			var his: Vector2 = _pieces().road_ahead(lamb, WindfallFx.T_DROP)
			var way := (at - his).normalized() if at.distance_to(his) > 0.05 else Vector2.RIGHT
			var clear := true
			for r in WindfallFx.rects(at, way.orthogonal()):
				clear = clear and r.get_center().distance_to(his) > WindfallFx.HIT_R + CRUSH_ROOM
			if clear:
				_cast(ctx, "windfall", at, {"dir": way.orthogonal(), "mode": "stone"})
				return "windfall on his seizer at (%.1f, %.1f)" % [at.x, at.y]
		return ""
	if not _ready(bc, ctx, "skylift"):
		return ""
	var road := _b_road(ctx, d)
	var inv: Variant = d.investigator
	var aim_man: Person = null
	if WarningDirector._alive(inv) and not d.is_leaving(inv):
		aim_man = inv as Person
	else:
		for sq: Dictionary in _b_order(d, road):
			if sq.kind == "warden":
				aim_man = (sq.members as Array)[0]
	if aim_man != null:
		var at: Vector2 = _pieces().road_ahead(aim_man, SkyliftFx.T_TAKE)
		var to := _b_outside(ctx, at, LambBoardDirector.POST_STAY + 1.5)
		if to == Vector2.INF:
			return ""
		_cast(ctx, "skylift", at, {"to": to})
		return "skylift %s out of the walls to (%.1f, %.1f)" % ["the investigator" if aim_man == inv else "the warden", to.x, to.y]
	if d.way_clear(B_SIDE) and not lamb.inside:
		var from: Vector2 = _pieces().road_ahead(lamb, SkyliftFx.T_TAKE) if lamb.has_goal() else lamb.ground_pos
		var friend := _friend(ctx)
		if friend != null and friend.ground_pos.distance_to(from) > SkyliftFx.RADIUS - 0.4:
			return ""  # the friend is lifted with him: wait until he is within the lift
		_cast(ctx, "skylift", from, {"to": d.ways[B_SIDE].out})
		return "skylift him from (%.1f, %.1f) to the Side Gate's way out" % [from.x, from.y]
	return ""


# --- Decree ---

## Leaving Is Prohibited with Breathing Is Prohibited in its amber, on each threat in order (the investigator, the east patrol pair together, the warden);
## the cell lies off the ground he walks while it lasts, and its breath's circle beyond his bolt reach while a watched way would take him. Seized, the
## breath on his seizer, laid beyond him.
static func _board_decree(bc, ctx: Dictionary) -> String:
	var d := _bd(bc, ctx)
	if d == null:
		return ""
	var follow: String = _pieces().amber_breath(bc, ctx)
	if follow != "":
		ctx.memo.last_cast = d._clock
		return follow
	if _pieces().amber_pending(ctx):
		return ""
	var lamb := d.charge
	if d.held and WarningDirector._alive(d.seizer):
		if _ready(bc, ctx, "breath"):
			var at := _breath_seizer(d)
			if at != Vector2.INF:
				_cast(ctx, "breath", at)
				return "breathing is prohibited on his seizer, beyond him: he chokes and lets go"
		return ""
	var road := _b_road(ctx, d)
	var speed := maxf(lamb.walk_speed, 0.3)
	var walk := _prefix(road, (NoLeaveFx.T_SEAL + NoLeaveFx.HOLD_TIME) * speed)
	# The warden is worked before any patrol while no way is clear (the way opens first, so the patrols fall while he walks): a skip on him waits,
	# up to B_WARDEN_WAIT s, then the patrols are taken after all.
	# (the wait is counted from when the seal is ready for him)
	var sealable := _ready(bc, ctx, "noleave")
	var warden_first := d.clear_ways().is_empty() and d._clock - float(ctx.memo.get("b_warden_from", d._clock)) < B_WARDEN_WAIT
	# (a patrol walking beside the start of his road is taken before the warden when it may be: a 15 s cell cannot be laid beside him once he walks)
	var order := _b_order(d, road)
	if d.clear_ways().is_empty():
		var near := []
		var rest := []
		for sq: Dictionary in order:
			if sq.kind == "patrol" and float(sq.along) <= B_NEAR_ALONG:
				near.append(sq)
			else:
				rest.append(sq)
		if not near.is_empty() and not rest.is_empty() and rest[0].kind == "investigator":
			order = [rest[0]] + near + rest.slice(1)
		else:
			order = near + rest
	for sq: Dictionary in order:
		if sq.kind == "warden" and sealable and not ctx.memo.has("b_warden_from"):
			ctx.memo.b_warden_from = d._clock
		var blocks: bool = sq.kind == "investigator" or (sq.kind == "warden" and warden_first)
		var pts: Array[Vector2] = []
		var mid := Vector2.ZERO
		for m: Person in sq.members:
			pts.append(_pieces().road_ahead(m, NoLeaveFx.T_SEAL))
			mid += pts.back()
		mid /= float(pts.size())
		var tight := true
		for g in pts:
			tight = tight and g.distance_to(mid) <= NoLeaveFx.RADIUS - LIP_IN
		if not tight or _probe(walk, mid).x < NoLeaveFx.RADIUS + LIP_MARGIN:
			if blocks:
				return ""  # he is worked first: no soldier is skipped past him
			continue
		if sq.kind != "investigator" and not _b_quiet(d, mid, NoLeaveFx.RADIUS):
			if blocks:
				return ""
			continue
		# The cell where it dooms the fewest bystanders (as the Warning's and the Tribute's policies); a crowd at the gate is waited out.
		var aim: Dictionary = _pieces().amber_aim(ctx.crowd, mid, sq.members)
		# (a crowd that does not pass in B_WAIT_CROWD s is taken at the larger count: the night has a clock)
		var waited: float = d._clock - float(ctx.memo.get("b_wait", d._clock))
		if not ctx.memo.has("b_wait"):
			ctx.memo.b_wait = d._clock
		if int(aim.doomed) > B_DOOMED_MOST + (B_DOOMED_LATE if waited >= B_WAIT_CROWD else 0):
			if sq.kind == "investigator":
				return ""
			if sq.kind == "warden" and blocks:
				# A crowd at the gate is scattered by the breath alone (each runs out of it well inside CHOKE), and the seal waits for him: the way
				# opens before the patrols, so they are worked while he walks.
				if d._clock - float(ctx.memo.get("b_scatter", -INF)) < B_SCATTER_WAIT:
					return ""
				if sealable and _ready(bc, ctx, "breath"):
					_cast(ctx, "breath", (sq.members[0] as Person).ground_pos)
					ctx.memo.b_scatter = d._clock
					ctx.memo.last_cast = d._clock
					return "breathing is prohibited at the gate: the crowd about the warden runs off"
				return ""
			continue
		var all_in := true
		for g in pts:
			all_in = all_in and g.distance_to(aim.at) <= NoLeaveFx.RADIUS - LIP_IN
		if not all_in or _probe(walk, aim.at).x < NoLeaveFx.RADIUS + LIP_MARGIN:
			if blocks:
				return ""
			continue
		mid = aim.at
		if _pieces().cast_amber(bc, ctx, mid, sq.members):
			ctx.memo.erase("b_wait")
			ctx.memo.last_cast = d._clock
			return "leaving is prohibited on the %s (%d): the breath follows" % [sq.kind, (sq.members as Array).size()]
	return ""


# --- Dominion ---

## Mind Whisper sends the investigator (and each patrolman on his road) off to a far spot, blind while he walks and lingers; Discord on the warden at
## his post makes him forget the watch for the night, once the rest are off his road.
static func _board_dominion(bc, ctx: Dictionary) -> String:
	var d := _bd(bc, ctx)
	if d == null:
		return ""
	var lamb := d.charge
	if d.held and WarningDirector._alive(d.seizer):
		if _ready(bc, ctx, "discord"):
			_cast(ctx, "discord", (d.seizer as Person).ground_pos)
			return "discord his seizer"
		return ""
	var road := _b_road(ctx, d)
	var order := _b_order(d, road)
	if _ready(bc, ctx, "whisper"):
		for sq: Dictionary in order:
			if sq.kind == "warden":
				continue
			for m: Person in sq.members:
				if m.shaken() or m.held_by_god() or m.mind == Person.Mind.WHISPERED:
					continue
				var near := m.ground_pos.distance_to(lamb.ground_pos)
				if sq.kind == "investigator" and not (near <= B_INV_NEAR or (d.state != LambBoardDirector.State.HIDING and near <= B_INV_AFOOT)):
					continue
				var spot := _b_spot(d, road, m.ground_pos, MindWhisperFx.REACH - 0.5)
				if spot == Vector2.INF:
					continue
				_cast(ctx, "whisper", m.ground_pos, {"target": m, "to": spot})
				return "whisper %s to (%.1f, %.1f)" % ["the investigator" if sq.kind == "investigator" else "a patrolman", spot.x, spot.y]
	if _ready(bc, ctx, "discord"):
		var open := true
		for sq: Dictionary in order:
			if sq.kind == "warden":
				continue
			for m: Person in sq.members:
				open = open and (m.held_by_god() or m.mind == Person.Mind.WHISPERED)
		if open:
			for v: Variant in (d.ways[B_SIDE] as LambBoardDirector.Way).watchers:
				if WarningDirector._alive(v) and d._looking(v):
					_cast(ctx, "discord", (v as Person).ground_pos)
					return "discord the warden at his post"
	return ""


## The numbers a report line prints on the board: him, his state and way, who is clear, the investigator and the east patrol.
static func _board_state(ctx: Dictionary) -> String:
	var d := ctx.d as LambBoardDirector
	if d == null or not WarningDirector._alive(d.charge):
		return ""
	var inv := ""
	if WarningDirector._alive(d.investigator):
		var ip := (d.investigator as Person).ground_pos
		inv = " inv=(%.0f,%.0f) find=%.0f catch=%.0f" % [ip.x, ip.y, d.find_eta(), minf(d.catch_eta(), 999.0)]
	var seen := ""
	for k in d.patrols.size():
		for p in _living(d.patrols[k]):
			seen += " p%d(%.0f,%.0f)%s%s" % [k + 1, p.ground_pos.x, p.ground_pos.y, "f" if p.statuses.has(&"frail") else "", "i" if p.inside else ""]
	return "he=(%.1f,%.1f) st=%d target=%d clear=%s held=%s seizures=%d%s%s" % [d.charge.ground_pos.x, d.charge.ground_pos.y, int(d.state),
		d.target, str(d.clear_ways()), d.held, d.seizures, inv, seen]


# --- The Tier 1 wishes (Wish Rework WR-8): steps taken only when ctx.wish_route is set and the wish is heard; off, every policy above is as ever ---

## The open wish `id` this night heard, when the scripted player pursues wishes; null otherwise.
static func _heard(ctx: Dictionary, id: String) -> Wish:
	if not bool(ctx.get("wish_route", false)) or ctx.get("mission") == null or ctx.mission.descent() == null:
		return null
	for w in ctx.mission.descent().wishes:
		if w.def.id == id and w.status == Objective.Status.PENDING:
			return w
	return null


## No One Left Behind: the friend, while he lives and is not yet out; null for none.
static func _friend(ctx: Dictionary) -> Person:
	var w := _heard(ctx, "lamb_friend") as MercyWish
	return w.target if w != null and MissionDirector._alive(w.target) else null


## Shelter of the Forgotten: the shelter, while it stands; null for none.
static func _shelter(ctx: Dictionary) -> Structure:
	var w := _heard(ctx, "lamb_shelter") as KeepPlaceWish
	return w.target if w != null and is_instance_valid(w.target) and not w.target.destroyed else null


## The Merciful God is heard: no soldier is to die.
static func _merciful(ctx: Dictionary) -> bool:
	return _heard(ctx, "lamb_merciful") != null


## A blow of reach `r` at `at` would take the friend or touch the shelter: it is not cast.
static func _spare(ctx: Dictionary, at: Vector2, r: float) -> bool:
	var f := _friend(ctx)
	if f != null and f.ground_pos.distance_to(at) <= r + BLOW_GAP:
		return true
	var s := _shelter(ctx)
	return s != null and s.distance_to(at) <= r + BLOW_GAP


## The Merciful God, Veil: Blight, never Doom -- each threat in order (the investigator, the east patrol, the warden) falls ill and goes home; a seizer too.
static func _veil_merciful(bc, ctx: Dictionary, d: LambBoardDirector) -> String:
	if not _ready(bc, ctx, "blight"):
		return ""
	var sick: Dictionary = ctx.memo.get("sick", {})
	ctx.memo.sick = sick
	var who: Array[Person] = []
	if d.held and WarningDirector._alive(d.seizer):
		who.append(d.seizer as Person)
	else:
		for sq: Dictionary in _b_order(d, _b_road(ctx, d)):
			who.append_array(sq.members)
	for m in who:
		if sick.has(m.get_instance_id()) or m.home_sick or _spare(ctx, m.ground_pos, 0.5):
			continue
		sick[m.get_instance_id()] = true
		_cast(ctx, "blight", m.ground_pos)
		return "blight %s (kill-free)" % ("the investigator" if m == d.investigator else "a soldier")
	return ""
