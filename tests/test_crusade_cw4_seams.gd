extends RefCounted
## Crusade War 4 (I1): the seams between the lanes, tested where two of them meet.
##  - A block that narrows for a bridge (narrow(2)) and widens again (narrow(0)): its ranks walk to their new places as men do, none faster over the ground than his squad's `go_pace` (a fighter who
##    closes a gap in his squad: 1.65 x the march, STEP_PACE at the least; the block's members walk to their own new places meanwhile, and a rank closes on a place that moves), standing in a line and
##    marching in a column round the road's bend alike; the count holds, every rank is in his place again within SETTLE seconds, and a rank woken on his way stands exactly where he was drawn.
##  - With the Capital's host at level 7 and a Solaris pit on the ford: the halt at the lip, the bridge crew out of a ranked block, the crossing, men woken by the lip and on the deck, the wreck under a
##    ranked block (seams 1-5); the engines' crews (6); the works' look sees ranks (7); builders out of F1's ranks (8); the oil under a ranked block (9); and seams 1, 3 and 4 again for a crack across the
##    whole bank (a bridge) and for fire across the ford (the block waits for it to go out).
##  - Left over from the lanes: a builder's pull moves his feet too, his lag is capped and starts again with a new route, he is pulled straight only over open ground, a pit on his way is
##    walked round; a man on a lip walks out round a wall, the field's edge or a second pit, and men on a wrecked deck's ends are walked off; a pot an arrow lit is capped as one cast.

const TD := preload("res://tests/test_crusade_director.gd")
const HM := preload("res://tests/test_war_hazard_march.gd")
const TB := preload("res://tests/test_war_bridge.gd")
const WB := preload("res://tests/test_war_works_build.gd")
const FxStage := preload("res://tests/fx_stage.gd")
const DT := TD.DT
const CAP_LEVEL := 7
## How far apart the two blocks start on the road (units).
const BLOCK_GAP := 14.0
## The longest a crossing scene runs (s).
const CROSS_LIMIT := 400.0
## Seconds the bridge crew's squad has to stand whole again from its ranks.
const REFILL := 6.0
## Seconds after the bridge stands (or the fire is out) by which every man of the blocks must be over (about twice the slowest measured: two Capital blocks over a pit, 79 s).
const OVER_IN := 160.0
## No squad still short of the far side stands still longer than this (s): it bounds the wait for the bridge too (the build, 44 s at the Capital's level 7).
const STALL_MAX := 60.0
## No squad still short of the far side stands still longer than this once the bridge stands (s): measured 0.3 s (two Capital blocks at level 7 over a pit, every squad keeps
## moving onto and over the deck); a squad that waits a moment for the one ahead to step off stays well under it, one stuck on the way does not.
const STALL_DECK := 5.0
## A man woken beside a hole is a rank again within this (s).
const BACK_IN := 30.0
## The seconds a block's ranks have to be in their new places after it narrows or widens (the farthest goes a few rows at STEP_PACE).
const SETTLE := 12.0
## Rounding of the points, and the last few hundredths a man is set onto his place with when he is in it (WarRanks.IN_PLACE).
const EPS := WarRanks.IN_PLACE + 0.02


static func run(t) -> void:
	await t.process_frame  # the hazards registry reads the tree's group
	_narrow_in_line(t)
	_narrow_in_column(t)
	_pit_cross(t)
	_pit_wreck(t)
	_engine_crews(t)
	_works_see_ranks(t)
	_builders_from_ranks(t)
	_oil_on_ranks(t)
	_crack_cross(t)
	_fire_cross(t)
	_pull_strides(t)
	_lag_most(t)
	_pull_no_route(t)
	_pit_on_builder(t)
	_walk_out_shut(t)
	_deck_ends_wreck(t)
	_arrow_oil_capped(t)
	_hold_again(t)
	_dead_on_lip(t)
	_lend_refused(t)
	_hole_moves(t)


## The ranked squads of block `b`.
static func _ranked(b: WarBattalion) -> Array[WarSquad]:
	var out: Array[WarSquad] = []
	for sq in b.members():
		if sq.ranks != null and sq.ranks.count_alive() > 0:
			out.append(sq)
	return out


## Every living rank on his own feet now (walking to his place), and his drawn point, by squad: [[squad, {i: point}]]. Those in their places move with their squad as A2/A3 made them (in a
## column on the road a rank deep in it steps up to 1.7 x the lead's step at a bend, a narrowing or not), so the walk is watched, not them.
static func _points(sqs: Array[WarSquad]) -> Array:
	var out := []
	for sq in sqs:
		var row := {}
		sq.ranks_bounds()
		for i in sq.ranks.size():
			if sq.ranks.is_living(i) and sq.ranks.loose[i] == 1:
				row[i] = sq.ranks.pos[i]
		out.append([sq, row])
	return out


## The same for every living rank, walking or in his place.
static func _all_points(sq: WarSquad) -> Dictionary:
	var row := {}
	sq.ranks_bounds()
	for i in sq.ranks.size():
		if sq.ranks.is_living(i):
			row[i] = sq.ranks.pos[i]
	return row


static func _alive(sqs: Array[WarSquad]) -> int:
	var n := 0
	for sq in sqs:
		n += sq.ranks.count_alive() + sq.ranks.count_out()
	return n


static func _loose(sqs: Array[WarSquad]) -> int:
	var n := 0
	for sq in sqs:
		n += sq.ranks.loose_count()
	return n


## Runs until every rank is in his place again (`seconds` at the most), and gives the largest step of any rank in one frame beyond his squad's `go_pace`, and the seconds until none is loose:
## {over, settled (-1: never), worst, pace: the fastest go_pace seen}. It stops there: what the block does next (it forms its line at the end of its road, a new shape that sets the ranks) is no part of the walk.
static func _watch(s: Dictionary, sqs: Array[WarSquad], seconds: float) -> Dictionary:
	var out := {"over": 0.0, "worst": 0.0, "settled": -1.0, "t": 0.0, "pace": 0.0}
	var last := [_points(sqs)]
	while float(out.settled) < 0.0 and float(out.t) < seconds - 0.001:
		TD._run(s, DT)
		out.t = float(out.t) + DT
		var now := _points(sqs)
		for k in now.size():
			var sq: WarSquad = now[k][0]
			var bound := maxf(sq.ranks.go_pace, WarRanks.STEP_PACE) * DT + EPS
			out.pace = maxf(float(out.pace), sq.ranks.go_pace)
			var was: Dictionary = (last[0] as Array)[k][1]
			var all := _all_points(sq)
			for i: int in was:  # (each who walked last frame: his step since, the one onto his place too)
				if all.has(i):
					var step := (all[i] as Vector2).distance_to(was[i])
					out.worst = maxf(float(out.worst), step)
					out.over = maxf(float(out.over), step - bound)
		if _loose(sqs) == 0:
			out.settled = float(out.t)
		last[0] = now
	return out


## A block standing in a line narrows to two files, then widens again: each rank walks, at STEP_PACE at the most.
static func _narrow_in_line(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	TD._run(s, 1.0)
	var b: WarBattalion = d.battalions[0]
	d._routes.erase(b)
	b.place_at(Vector2(-20.0, 8.0), Vector2.RIGHT)
	b.order(WarSquad.Order.HOLD, b.lead())
	TD._run(s, 2.0)
	var sqs := _ranked(b)
	var n0 := _alive(sqs)
	t.check(sqs.size() >= 1 and n0 > 0 and _loose(sqs) == 0, "(a standing block with %d ranks, all in their places)" % n0)
	b.narrow(2)
	var on := _loose(sqs)
	var w1 := _watch(s, sqs, SETTLE)
	t.check(on > 0 and float(w1.over) <= 0.0, "narrowed to two files: %d ranks walk to their new places, none faster than a fighter closing a gap (largest step %.3f a frame, go_pace %.2f)" % [on, float(w1.worst), float(w1.pace)])
	t.check(_alive(sqs) == n0 and float(w1.settled) >= 0.0, "the count holds (%d of %d) and every rank is in his place within %.0f s (%.1f s)" % [_alive(sqs), n0, SETTLE, float(w1.settled)])
	b.narrow(0)
	var on2 := _loose(sqs)
	var woke := _wake_one_loose(d, sqs)
	var w2 := _watch(s, sqs, SETTLE)
	t.check(on2 > 0 and float(w2.over) <= 0.0, "widened again: %d walk back, none too fast (largest step %.3f)" % [on2, float(w2.worst)])
	t.check(_alive(sqs) == n0 and float(w2.settled) >= 0.0, "the count holds (%d of %d) and all are in their places again (%.1f s)" % [_alive(sqs), n0, float(w2.settled)])
	t.check(bool(woke.ok), "a rank woken on his way stands where he was drawn (%s)" % str(woke))
	TD._done(s)


## A rank of `sqs` on his own feet wakes (a power's): the Person stands on the rank's drawn point. {ok, at, drawn}.
static func _wake_one_loose(d: CrusadeDirector, sqs: Array[WarSquad]) -> Dictionary:
	for sq in sqs:
		for i in sq.ranks.size():
			if sq.ranks.is_living(i) and sq.ranks.loose[i] == 1:
				var drawn := sq.rank_world(i)
				var p := d.war_host.wake(sq, i, WarSquad.Wake.POWER)
				if p == null:
					return {"ok": false, "why": "no wake"}
				return {"ok": p.ground_pos.distance_to(drawn) < 0.001, "at": p.ground_pos, "drawn": drawn}
	return {"ok": false, "why": "nobody loose"}


## A block marching in a column round the road's bend narrows to two files before it and widens after it: each rank keeps up with the column and closes on his new place at STEP_PACE at the most.
static func _narrow_in_column(t) -> void:
	var s := HM._stage(HM.ON_LEG)
	var d: CrusadeDirector = s.d
	var b: WarBattalion = s.b
	var r: Dictionary = d._routes[b]
	var bend: Vector2 = r.pts[2]
	TD._run(s, 1.0)
	var sqs := _ranked(b)
	var n0 := _alive(sqs)
	t.check(b.arrangement() == WarBattalion.COLUMN and n0 > 0 and b.lead().distance_to(bend) > 2.0 and int(r.i) == 2, "(a column marching to the bend, %d ranks, lead %.1f from it)" % [n0, b.lead().distance_to(bend)])
	b.narrow(2)
	var on := _loose(sqs)
	var w1 := _watch(s, sqs, SETTLE)
	t.check(on > 0 and float(w1.over) <= 0.0, "narrowed in the march: %d ranks close on their new places, none faster than a fighter closing a gap (largest step %.3f, go_pace %.2f)" % [on, float(w1.worst), float(w1.pace)])
	t.check(_alive(sqs) == n0 and float(w1.settled) >= 0.0, "the count holds (%d of %d) and every rank is in his place within %.0f s (%.1f s)" % [_alive(sqs), n0, SETTLE, float(w1.settled)])
	b.narrow(0)
	var on2 := _loose(sqs)
	var w2 := _watch(s, sqs, SETTLE)
	t.check(on2 > 0 and float(w2.over) <= 0.0 and _alive(sqs) == n0 and float(w2.settled) >= 0.0, "widened again on the march: %d walk, none too fast (largest step %.3f), the count holds, all in place (%.1f s)" % [on2, float(w2.worst), float(w2.settled)])
	t.check(int(r.i) > 2, "(and the column came round the bend meanwhile: route point %d)" % int(r.i))
	HM._drop(s, [])


# --- B: the seams between the lanes, with the Capital's host at level 7 ------------------------------------------------------------------------------

static func _capital() -> CrusadeMuster:
	return CrusadeMuster.make("capital", Conquest.population("capital"), 0, CAP_LEVEL)


## A crusade world with a staged effects field sharing its soldiers.
static func _staged(muster: CrusadeMuster) -> Dictionary:
	var s := TD._world(1, [], muster)
	TD._run(s, 1.0)
	var bf := FxStage.make(41)
	bf.ctx.field = s.field  # the effects hurt the war's own soldiers
	s["bf"] = bf
	return s


## Crusade War 4 (A4) keeps CAMP_RANKS rows of a block's ranks in the camp and brings the rest on later, a column of ranks for each block from beyond the west edge that falls in behind it. The seams
## that want the host's whole ranks (a crowd of them crossing the pit, a line squad that gives a crew from its ranks, ranks far from any figure) take the host as it stands once its columns have fallen
## in: each column falls in now by the director's own _join, and its men are set down in their places (placed, never walked), as the deploy places a body.
static func _fallen_in(d: CrusadeDirector) -> void:
	for col in d._columns.duplicate():
		var to: Variant = d._column_for.get(col)
		if to == null or not is_instance_valid(to) or to.alive_count() == 0:
			continue
		d._join(col, to)
		var squads: Array[WarSquad] = []
		if to is WarBattalion:
			squads.append_array((to as WarBattalion).members())
		else:
			squads.append(to as WarSquad)
		for sq in squads:
			if sq.ranks != null:
				sq.ranks_resync()
				sq.ranks.set_down()


## The first `n` of Halcyon's blocks that have ranks, with their columns fallen in (_fallen_in), set on the road before the ford one behind the other (14 apart) and marching through it; their squads
## as they stand now.
static func _march_blocks(s: Dictionary, n: int, x0 := -22.0) -> void:
	var d: CrusadeDirector = s.d
	_fallen_in(d)
	var fy := (d.field as WarField).ford_y()
	var blocks: Array[WarBattalion] = []
	var sqs: Array[WarSquad] = []
	for b in d.battalions:
		if blocks.size() < n and d._routes.has(b) and not b.members().is_empty() and b.members()[0].side == WarSquad.SIDE_HALCYON and not _ranked(b).is_empty():
			blocks.append(b)
	var x := x0
	for b in blocks:
		b.place_at(Vector2(x, fy), Vector2.RIGHT)
		var r: Dictionary = d._routes[b]
		r.i = 1
		r.live = true
		b.order(WarSquad.Order.MARCH, r.pts[1])
		sqs.append_array(b.members())
		x -= BLOCK_GAP
	TD._run(s, 0.3)
	s["fy"] = fy
	s["blocks"] = blocks
	s["sqs"] = sqs


## The Capital lv7, two ranked blocks marching to the ford, and a Solaris pit of radius 4 on the ford: no way round it, the bridge is the way.
static func _cap_pit() -> Dictionary:
	var s := _staged(_capital())
	_march_blocks(s, 2)
	var pit := HM._pit(s, Vector2(-10.5, float(s.fy)), 4.0)
	s["pit"] = pit
	s["rim"] = 4.0 * WarHazards.DRAWN_PIT
	_tally(s)
	return s


## Every death by a hole (`kind` pit or crack), whoever and however.
static func _tally(s: Dictionary) -> void:
	var tally := {"n": 0}
	(s.d as CrusadeDirector).crowd._field.enemy_killed.connect(func(_e: DummyEnemy, kind: StringName) -> void:
		if kind == &"pit" or kind == &"crack":
			tally.n = int(tally.n) + 1)
	s["tally"] = tally


## Living ranks of Halcyon's squads for whom `inside(point) -> bool` holds.
static func _ranks_where(d: CrusadeDirector, inside: Callable) -> int:
	var n := 0
	for sq in d.halcyon:
		if sq.ranks == null or sq.ranks.count_alive() == 0:
			continue
		sq.ranks_bounds()
		for i in sq.ranks.size():
			if sq.ranks.is_living(i) and bool(inside.call(sq.ranks.pos[i])):
				n += 1
	return n


## Living figures of the war for whom `inside(point) -> bool` holds.
static func _figures_where(d: CrusadeDirector, inside: Callable) -> int:
	var n := 0
	for p: Person in d.crowd.soldiers:
		if is_instance_valid(p) and p.is_alive() and bool(inside.call(p.ground_pos)):
			n += 1
	return n


## Over the pit as drawn and not on the deck as drawn: [figures, ranks].
static func _in_pit(s: Dictionary) -> Array:
	var pit: SolarisPit = s.pit
	var rim: float = s.rim
	var br := TB._bridge(s)
	var inside := func(g: Vector2) -> bool: return g.distance_to(pit.center) <= rim and not TB._on_deck(br, g)
	return [_figures_where(s.d, inside), _ranks_where(s.d, inside)]


## Whether every man of `sq` (its figures and its living ranks) stands east of `x`.
static func _all_east(sq: WarSquad, x: float) -> bool:
	for p in sq.members():
		if p.ground_pos.x <= x:
			return false
	if sq.ranks != null:
		sq.ranks_bounds()
		for i in sq.ranks.size():
			if sq.ranks.is_living(i) and sq.ranks.pos[i].x <= x:
				return false
	return true


## A rank of `sqs` (living, in his place) nearest to `at` whose drawn point `fits(point) -> bool`: [squad, i] or [].
static func _rank_near(sqs: Array[WarSquad], at: Vector2, fits: Callable) -> Array:
	var best := []
	var best_d := INF
	for sq in sqs:
		if sq.ranks == null:
			continue
		sq.ranks_bounds()
		for i in sq.ranks.size():
			if sq.ranks.is_living(i) and sq.ranks.loose[i] == 0 and bool(fits.call(sq.ranks.pos[i])):
				var dd := sq.ranks.pos[i].distance_to(at)
				if dd < best_d:
					best_d = dd
					best = [sq, i]
	return best


## `p` of our host dies: his god-proofing (a death spared to a god's fire) is put aside for it.
static func _fell(s: Dictionary, p: Person) -> void:
	p.deathless = Callable()
	p.deathless_all = false
	TD._kill(s, p)


## A man woken (a power's) out of rank `i` of `sq` now, watched: {p, sq, i, at, fell, back (seconds until he is a rank again, -1: not yet), t}.
static func _woken(d: CrusadeDirector, pick: Array) -> Dictionary:
	if pick.is_empty():
		return {}
	var sq: WarSquad = pick[0]
	var i: int = pick[1]
	var at := sq.ranks.pos[i]
	var p := d.war_host.wake(sq, i, WarSquad.Wake.POWER)
	return {"p": p, "id": p.get_instance_id() if p != null else 0, "sq": sq, "i": i, "at": at, "fell": false, "back": -1.0, "t": 0.0}


## One frame of a watched woken man: he must not die, and when his squad holds him no more he is a rank again.
static func _watch_woken(w: Dictionary) -> void:
	if w.is_empty() or float(w.back) >= 0.0:
		return
	w.t = float(w.t) + DT
	var sq: WarSquad = w.sq
	if not sq.out_rows().has(int(w.id)):
		w.back = w.t
		w.fell = not sq.ranks.is_living(int(w.i))
		return
	var p: Variant = w.p
	if not is_instance_valid(p) or not (p as Person).is_alive():
		w.fell = true
		w.back = w.t


## Seams 1-4 with a pit: the ranked blocks halt at the lip and nobody, figure or rank, stands inside the drawn rim the whole time; the bridge crew comes out of a ranked block whose front fills again
## from its ranks; when the bridge stands both blocks cross on the deck, nobody over the open pit, nobody waiting for ever, the last man over in bounded time; a man woken beside the lip and one woken on the
## deck walk back without falling and are ranks again soon.
static func _pit_cross(t) -> void:
	var s := _cap_pit()
	var d: CrusadeDirector = s.d
	var pit: SolarisPit = s.pit
	var blocks: Array[WarBattalion] = s.blocks
	var sqs: Array[WarSquad] = s.sqs
	var n_ranks := 0
	for sq in sqs:
		n_ranks += sq.ranks.count_alive() if sq.ranks != null else 0
	t.check(blocks.size() == 2 and n_ranks > 200, "(two blocks of the Capital's host at level 7 march to the ford: %d squads, %d ranks)" % [sqs.size(), n_ranks])
	var of := {}  # a figure's instance id -> the squad he stood in at the start
	for sq in sqs:
		for p in sq.members():
			of[p.get_instance_id()] = sq
	var east := pit.center.x + float(s.rim)
	var lg := {"t": 0.0, "halt": -1.0, "worst": [0, 0], "worst_t": -1.0, "crew_at": -1.0, "donor": null, "front0": 0, "ranks0": 0, "refill": -1.0, "stand": -1.0, "over": -1.0,
		"last": {}, "still": {}, "stall_max": 0.0, "still2": {}, "stall2": 0.0, "lip": {}, "deck": {}}
	while float(lg.t) < CROSS_LIMIT and float(lg.over) < 0.0:
		TD._run(s, DT)
		pit.advance(DT)
		lg.t = float(lg.t) + DT
		var now := _in_pit(s)
		if int(now[0]) + int(now[1]) > int(lg.worst[0]) + int(lg.worst[1]):
			lg.worst = now
			lg.worst_t = lg.t
		if blocks[0].halted and float(lg.halt) < 0.0:
			lg.halt = lg.t
		var br := TB._bridge(s)
		if float(lg.halt) >= 0.0 and (lg.lip as Dictionary).is_empty() and float(lg.t) > float(lg.halt) + 2.0:
			lg.lip = _woken(d, _rank_near(blocks[0].members(), pit.center, func(g: Vector2) -> bool: return g.distance_to(pit.center) <= float(s.rim) + 2.0))
		_watch_woken(lg.lip)
		if br != null and br.crew() != null and float(lg.crew_at) < 0.0:
			lg.crew_at = lg.t
			for p in br.crew().members():
				if of.has(p.get_instance_id()):
					lg.donor = of[p.get_instance_id()]
			if lg.donor != null:
				var donor: WarSquad = lg.donor
				lg.front0 = donor.front_count() + br.crew().alive()
				lg.ranks0 = donor.ranks.count_alive() if donor.ranks != null else 0
		if lg.donor != null and float(lg.refill) < 0.0:
			var donor: WarSquad = lg.donor
			if donor.front_count() >= int(lg.front0) and donor.ranks != null and donor.ranks.count_alive() < int(lg.ranks0):
				lg.refill = lg.t - float(lg.crew_at)
		if br != null and br.stage() == WarBridge.Stage.STANDING and float(lg.stand) < 0.0:
			lg.stand = lg.t
		if float(lg.stand) >= 0.0 and (lg.deck as Dictionary).is_empty():
			lg.deck = _woken(d, _rank_near(sqs, pit.center, func(g: Vector2) -> bool: return TB._on_deck(br, g) and g.distance_to(pit.center) <= float(s.rim) - 1.0))
		_watch_woken(lg.deck)
		var all_over := true
		for sq in sqs:
			if sq.alive_count() == 0:
				continue
			var id := sq.get_instance_id()
			var lead := sq.lead()
			var stood_still := (lg.last as Dictionary).has(id) and lead.distance_to(lg.last[id]) < 0.02
			lg.still[id] = float(lg.still.get(id, 0.0)) + DT if stood_still else 0.0
			lg.still2[id] = float(lg.still2.get(id, 0.0)) + DT if stood_still and float(lg.stand) >= 0.0 else 0.0  # (from the moment the bridge stands)
			lg.last[id] = lead
			if not _all_east(sq, east):
				all_over = false
				lg.stall_max = maxf(float(lg.stall_max), float(lg.still[id]))
				lg.stall2 = maxf(float(lg.stall2), float(lg.still2[id]))
		if all_over:
			lg.over = lg.t
	var more := 0.0
	while more < BACK_IN and ((not (lg.lip as Dictionary).is_empty() and float((lg.lip as Dictionary).back) < 0.0) or (not (lg.deck as Dictionary).is_empty() and float((lg.deck as Dictionary).back) < 0.0)):
		TD._run(s, DT)
		pit.advance(DT)
		more += DT
		_watch_woken(lg.lip)
		_watch_woken(lg.deck)
	var lip: Dictionary = lg.lip
	var deck: Dictionary = lg.deck
	t.check(float(lg.halt) >= 0.0 and int(lg.worst[0]) == 0 and int(lg.worst[1]) == 0 and int(s.tally.n) == 0,
		"pit: the first block halts at the lip (%.1f s) and nobody, figure or rank, stands inside the drawn rim the whole time (at worst %d figures and %d ranks, %.1f s), none fell (%d)" % [float(lg.halt), int(lg.worst[0]), int(lg.worst[1]), float(lg.worst_t), int(s.tally.n)])
	t.check(lg.donor != null and (lg.donor as WarSquad).ranks != null and float(lg.refill) >= 0.0 and float(lg.refill) <= REFILL,
		"the bridge crew came out of a ranked squad of the blocks, whose front was whole again from its ranks %.1f s later (at most %.0f)" % [float(lg.refill), REFILL])
	t.check(float(lg.stand) > 0.0 and float(lg.over) > 0.0 and float(lg.over) - float(lg.stand) <= OVER_IN and float(lg.stall_max) < STALL_MAX,
		"the bridge stood at %.1f s; every man of both blocks, figures and ranks, was over at %.1f s (%.1f s after, at most %.0f); nobody stood still longer than %.1f s (at most %.0f)" % [float(lg.stand), float(lg.over), float(lg.over) - float(lg.stand), OVER_IN, float(lg.stall_max), STALL_MAX])
	t.check(float(lg.stand) > 0.0 and float(lg.stall2) < STALL_DECK,
		"once the bridge stood, no squad short of the far side stood still longer than %.1f s (at most %.0f)" % [float(lg.stall2), STALL_DECK])
	t.check(not lip.is_empty() and not bool(lip.fell) and float(lip.back) >= 0.0 and float(lip.back) <= BACK_IN,
		"a man woken out of the ranks %.1f from the hole's middle (the rim is %.1f) did not fall and was a rank again after %.1f s (at most %.0f)" % [(lip.at as Vector2).distance_to(pit.center) if not lip.is_empty() else -1.0, float(s.rim), float(lip.get("back", -1.0)), BACK_IN])
	t.check(not deck.is_empty() and not bool(deck.fell) and float(deck.back) >= 0.0 and float(deck.back) <= BACK_IN,
		"a man woken out of the ranks on the deck over the hole did not fall and was a rank again after %.1f s (at most %.0f)" % [float(deck.get("back", -1.0)), BACK_IN])
	HM._drop(s, [pit])


## Seam 5: the bridge is wrecked under a ranked block: the men on the deck over the hole fall (B3's rule: all on it, none spared; who stands within the last 0.7 of it at the lips walks off), the
## rest halt again at the lip, nobody stands over the hole a second later, and a new crew comes for a new bridge.
static func _pit_wreck(t) -> void:
	var s := _cap_pit()
	var d: CrusadeDirector = s.d
	var pit: SolarisPit = s.pit
	var sqs: Array[WarSquad] = s.sqs
	var stood := TB._until(s, WarBridge.Stage.STANDING, 200.0)
	var br := TB._bridge(s)
	var fall_r := pit.radius * SolarisPit.FALL_SHARE
	var over_hole := func(g: Vector2) -> bool: return br != null and TB._on_deck(br, g) and g.distance_to(pit.center) <= fall_r
	var on := 0
	var waited := 0.0
	while stood and on < 6 and waited < 60.0:
		TB._go(s, DT)
		waited += DT
		on = _ranks_where(d, over_hole)
	t.check(stood and on >= 6, "(a standing bridge with %d ranks on its deck over the hole)" % on)
	if not stood or br == null:
		HM._drop(s, [pit])
		return
	var figs_on := _figures_where(d, over_hole)
	var dead0 := int(s.tally.n)
	var calls := d.bridge_calls.size()
	d.crowd._field.kill(br, &"fire", br.ground_pos)
	TB._go(s, 0.2)
	var fell := int(s.tally.n) - dead0
	var left_on := _ranks_where(d, over_hole) + _figures_where(d, over_hole)
	TB._go(s, 1.0)
	var inside := _in_pit(s)
	t.check(br.stage() == WarBridge.Stage.WRECKED and fell >= on + figs_on and left_on == 0, "wrecked under the block: the %d ranks and %d figures on the deck over the hole fell (%d by the hole), none is left there" % [on, figs_on, fell])
	t.check(int(inside[0]) == 0 and int(inside[1]) == 0, "a second later nobody, figure or rank, stands inside the drawn rim (%d figures, %d ranks)" % [int(inside[0]), int(inside[1])])
	var halted := false
	var worst := 0
	var crewed := false
	var lg := {"t": 0.0}
	while float(lg.t) < 60.0 and not crewed:
		TB._go(s, DT)
		lg.t = float(lg.t) + DT
		var now := _in_pit(s)
		worst = maxi(worst, int(now[0]) + int(now[1]))
		for b: WarBattalion in s.blocks:
			halted = halted or b.halted
		var nb := TB._bridge(s)
		crewed = nb != null and nb != br and nb.crew() != null and nb.crew().alive() > 0
	t.check(halted and worst == 0, "the others halt at the lip again, nobody over the hole meanwhile (at worst %d)" % worst)
	t.check(d.bridge_calls.size() > calls and crewed, "and a new crew comes for a new bridge (%.1f s after the wreck)" % float(lg.t))
	HM._drop(s, [pit])


## Seam 6: the engines' crews are fighters, never ranks: the ram's crew from the start, the tools' (the Capital's level 7 brings a tower, no catapult) when they come out with the second wave. The ram's crew all killed, after
## NEW_CREW_SECONDS a fresh crew comes from the nearest squad of the line: figures, none of them a man out of the ranks still owed a place, and that squad's front is whole again from its ranks.
static func _engine_crews(t) -> void:
	var s := TD._world(1, [], _capital())
	var d: CrusadeDirector = s.d
	TD._run(s, 1.0)
	_fallen_in(d)  # (the line squads with their whole ranks, as the crew's squad had them before A4 brought them in columns)
	var waited := 0.0
	while d.tower == null and d.catapult == null and waited < 120.0:
		TD._run(s, 1.0)
		waited += 1.0
	var ok := true
	var men := 0
	var n := 0
	for c: WarSquad in [d._crew_squad, d._tower_crew, d._cat_crew]:
		if c != null:
			ok = ok and c.ranks == null and c.alive() > 0 and c.out_rows().is_empty()
			men += c.alive()
			n += 1
	t.check(ok and n >= 2 and d._crew_squad != null, "the engines' crews (%d: the ram's and the tools') are figures with no ranks (%d men)" % [n, men])
	var line := {}  # every squad of the line, its front and its ranks as they stood before the fresh crew came
	var of := {}  # a figure's instance id -> the line squad he stood in then (the line fights by now: men step up out of the ranks all the while)
	for sq in d.halcyon:  # (nobody of Halcyon's falls to a blade from here: whoever leaves the ranks has stepped up)
		for p in sq.members():
			p.health = 1.0e6
		for i in sq.ranks.size() if sq.ranks != null else 0:
			sq.ranks.hp[i] = 1.0e6
	var note := func() -> void:
		if not d._crew_squad.members().is_empty():
			return
		for sq in d.halcyon:
			if String(d._role.get(sq, "")) == "line" and sq.ranks != null:
				line[sq.get_instance_id()] = [sq, sq.front_count(), sq.ranks.count_alive() + sq.ranks.count_out(), sq.alive_count()]
				for p in sq.members():
					of[p.get_instance_id()] = sq.get_instance_id()
	for p in d._crew_squad.members():
		TD._kill(s, p)
	var old := 0
	for p in d._crew_squad.members():
		old += 1 if p.is_alive() else 0
	TD._run(s, WarRam.NEW_CREW_SECONDS + 6.0, note)
	var crew := d._crew_squad
	var fresh := crew.members()
	var owed := 0
	for sq in d.halcyon:
		for p in fresh:
			if sq.out_place(p) >= 0:
				owed += 1
	var whole := false
	var told := "nobody gave them"
	var gave: Array = line[of[fresh[0].get_instance_id()]] if not fresh.is_empty() and of.has(fresh[0].get_instance_id()) else []
	if not gave.is_empty():
		var donor: WarSquad = gave[0]
		var from_ranks := int(gave[2]) - donor.ranks.count_alive() - donor.ranks.count_out()
		told = "its front %d of %d, %d out of its ranks, %d men of %d" % [donor.front_count(), gave[1], from_ranks, donor.alive_count(), gave[3]]
		# (the crew's men left it and nobody else did; as many came up out of its ranks into the places)
		whole = donor.front_count() >= int(gave[1]) and donor.alive_count() == int(gave[3]) - fresh.size() and from_ranks >= fresh.size()
	t.check(old == 0 and fresh.size() > 0 and crew.ranks == null and owed == 0, "the ram's crew killed, a fresh crew of %d figures came, none of them owed a place in any ranks" % fresh.size())
	t.check(whole, "and the line squad that gave them stood whole again from its ranks (%s)" % told)
	TD._done(s)


## Seam 7: the works' arrival check sees ranks: a rank standing at a work's spot with no figure of Halcyon's within ARRIVE_STOP freezes it, and the look wakes nobody. The rank is one on the map (a body
## still beyond the west edge has its ranks behind the veil), of a block with its column fallen in (_fallen_in: CAMP_RANKS rows stand within ARRIVE_STOP of their own figures).
static func _works_see_ranks(t) -> void:
	var s := WB._rig(["stakes"], 2)
	var d: CrusadeDirector = s.d
	var site: WarWorksSite = s.site
	_fallen_in(d)
	var spot := Vector2.INF
	var sq_at: WarSquad = null
	for sq in d.halcyon:
		if spot != Vector2.INF or sq.offstage or sq.ranks == null or sq.ranks.count_alive() == 0 or sq.lead_speed_now() > 0.0:
			continue
		sq.ranks_bounds()
		for i in sq.ranks.size():
			if sq.ranks.shown(i):
				var g := sq.ranks.pos[i]
				var near := false
				for p: Person in d.crowd.soldiers:
					near = near or (p.side == WarSquad.SIDE_HALCYON and p.ground_pos.distance_to(g) <= WarWorksSite.ARRIVE_STOP + 0.5)
				if not near:
					spot = g
					sq_at = sq
					break
	t.check(spot != Vector2.INF, "(a rank on the map, of a standing squad, with no figure of Halcyon's within %.1f)" % WarWorksSite.ARRIVE_STOP)
	if spot == Vector2.INF:
		TD._done(s)
		return
	var made := d.war_host.made_new
	var out0 := sq_at.ranks.count_out()
	var n := d.halcyon_near(spot, WarWorksSite.ARRIVE_STOP)
	t.check(n >= 1 and sq_at.ranks.count_out() == out0 and d.war_host.made_new == made, "halcyon_near counts the ranks there (%d) and wakes none" % n)
	var w: Dictionary = site._works[0]
	w.spot = spot  # (the work stands where the ranks are)
	TD._run(s, WarWorksSite.LOOK + 2.0 * DT)
	t.check(bool(w.frozen) and sq_at.ranks.count_out() == out0, "and the work freezes there, half-built, nobody woken")
	TD._done(s)


## Seam 8: the line cannot spare the builders (every squad of it is down to 3): they come out of F1's ranks, woken for the work (Wake.WORK, never CONTACT), counted as fighters while out; done,
## each walks back to his own place in the ranks and falls in. One killed at the work is counted once (the builders' squad's) and his place is given up, nobody keeps it.
static func _builders_from_ranks(t) -> void:
	var s := WB._rig(["stakes"], 0)
	var d: CrusadeDirector = s.d
	var line: Array[WarSquad] = []
	for sq in d.ours:
		if String(d._role.get(sq, "")) == "line" and sq.ranks != null and sq.ranks.count_alive() > 0:
			line.append(sq)
			for p in sq.members().duplicate():
				if sq.alive() > 3:
					_fell(s, p)
	var steady0 := d.war_host.fighters_steady()
	var rows := d.builders_enlist(2)
	var from_ranks := rows.size() == 2
	for row in rows:
		var p: Person = row.p
		var sq: WarSquad = row.sq
		var lent: Dictionary = d._builder_rank.get(p.get_instance_id(), {})
		from_ranks = from_ranks and not lent.is_empty() and sq.ranks.state[int(lent.i)] == WarRanks.State.OUT and d._builders_sq.members().has(p) and not sq.members().has(p) and sq.out_place(p) < 0
		from_ranks = from_ranks and d._builders_sq._roll.has(p.get_instance_id()) and not sq._roll.has(p.get_instance_id())
	t.check(line.size() >= 1 and from_ranks, "every squad of the line down to 3: two builders come out of F1's ranks, their places kept, on the builders' roll alone (%d)" % rows.size())
	t.check(d.war_host.fighters_steady() == steady0 + rows.size(), "out for the work they count as fighters (steady %d, was %d)" % [d.war_host.fighters_steady(), steady0])
	if rows.size() < 2:
		TD._done(s)
		return
	var home: Dictionary = rows[0]
	var gone: Dictionary = rows[1]
	var lent_gone: Dictionary = d._builder_rank[(gone.p as Person).get_instance_id()]
	for row in rows:
		d.builder_go(row.p, (row.post as Vector2) + Vector2(0.0, 3.0))
	TD._run(s, 3.0)
	var gid := (gone.p as Person).get_instance_id()
	_fell(s, gone.p)
	TD._run(s, 0.5)
	var gsq: WarSquad = gone.sq
	t.check(gsq.ranks.state[int(lent_gone.i)] == WarRanks.State.GONE and not d._builder_rank.has(gid) and not gsq._roll.has(gid), "one killed at the work: his place is given up and he is no squad's but the builders' to count")
	var hp: Person = home.p
	var hsq: WarSquad = home.sq
	var hi := int((d._builder_rank[hp.get_instance_id()] as Dictionary).i)
	d.builder_return(hp, hsq, home.post)
	var row_back: Dictionary = hsq.out_rows().get(hp.get_instance_id(), {})
	t.check(not row_back.is_empty() and int(row_back.why) == WarSquad.Wake.WORK and hsq._roll.has(hp.get_instance_id()) and not d._builders_sq._roll.has(hp.get_instance_id()),
		"the other, done, is his squad's man out of the ranks again (why WORK), on its roll")
	var back := -1.0
	var waited := 0.0
	while back < 0.0 and waited < BACK_IN:
		TD._run(s, DT)
		waited += DT
		if not hsq.out_rows().has(hp.get_instance_id()):
			back = waited
	t.check(back >= 0.0 and hsq.ranks.is_living(hi) and hsq.ranks.count_out() == 0, "he walks back to his own place and falls in (%.1f s): it is a living rank again, nobody of the squad is out" % back)
	TD._done(s)


## Seam 9: a fire arrow lights the oil under a ranked block: the ranks in the burning patch burn as the figures in it do (all dead in BURN_KILL), and those outside it are left as they were.
static func _oil_on_ranks(t) -> void:
	var s := WB._rig(["oil"], 0)
	var d: CrusadeDirector = s.d
	d._site_end()
	d._site = null
	d.works.lay("oil", 0, 1.0)
	var pot: Vector2 = d.works.unlit_spots()[0]
	var b: WarBattalion = null
	for bb in d.battalions:
		if b == null and not bb.members().is_empty() and bb.members()[0].side == WarSquad.SIDE_HALCYON and not _ranked(bb).is_empty():
			b = bb
	var face := Vector2.LEFT
	d._routes.clear()  # (it holds there: no road takes it on)
	d._go_at.clear()
	b.place_at(pot + face * 1.5, face)  # (the block's fighters just past the pot, its ranks over it and behind it)
	b.order(WarSquad.Order.HOLD, pot + face * 1.5)
	TD._run(s, 0.3)
	var inside := func(g: Vector2) -> bool: return g.distance_to(pot) <= WarWorks.OIL_R - 0.2
	var outside := func(g: Vector2) -> bool: return g.distance_to(pot) > WarWorks.OIL_R + 1.5
	var r_in := _ranks_where(d, inside)
	var f_in := _figures_where(d, inside)
	var r_out := _ranks_where(d, outside)
	d.fire_arrow_lands(pot)
	TD._run(s, GroundFire.BURN_KILL + 1.0)
	var r_left := _ranks_where(d, inside)
	var f_left := 0
	for p: Person in d.crowd.soldiers:
		if is_instance_valid(p) and p.is_alive() and p.side == WarSquad.SIDE_HALCYON and bool(inside.call(p.ground_pos)) and not p.inside:
			f_left += 1
	t.check(r_in >= 3 and f_in >= 1 and not d.works.lit().is_empty(), "(the pot lit under the block: %d ranks and %d figures in the patch)" % [r_in, f_in])
	t.check(r_left == 0 and f_left == 0, "the ranks in the burning patch burn as the figures do: none left standing in it (%d ranks, %d figures)" % [r_left, f_left])
	t.check(_ranks_where(d, outside) >= r_out - 2, "and the ranks away from it stand as they were (%d of %d)" % [_ranks_where(d, outside), r_out])
	TD._done(s)


## Seams 1, 3 and 4 with a crack across the whole bank (a bridge, as for a pit) and with fire across the ford (no bridge: the block waits until it is out).
static func _crack_cross(t) -> void:
	var s := HM._stage()
	var d: CrusadeDirector = s.d
	var b: WarBattalion = s.b
	var sqs: Array[WarSquad] = []
	sqs.assign(s.sqs)
	_tally(s)
	var fis := HM._crack(s, Vector2(0.0, -23.5), Vector2(0.0, 23.5))
	var half := fis.half * WarHazards.DRAWN_CRACK
	var br_of := func() -> WarBridge: return d._bridge_of(fis._hazard_id)
	var in_crack := func(g: Vector2) -> bool: return absf(g.x) <= half and not TB._on_deck(br_of.call(), g)
	var lg := {"t": 0.0, "worst": [0, 0], "stand": -1.0, "over": -1.0, "lip": {}, "halt": -1.0}
	while float(lg.t) < CROSS_LIMIT and float(lg.over) < 0.0:
		TD._run(s, DT)
		lg.t = float(lg.t) + DT
		var now := [_figures_where(d, in_crack), _ranks_where(d, in_crack)]
		if int(now[0]) + int(now[1]) > int(lg.worst[0]) + int(lg.worst[1]):
			lg.worst = now
		if b.halted and float(lg.halt) < 0.0:
			lg.halt = lg.t
		if float(lg.halt) >= 0.0 and (lg.lip as Dictionary).is_empty() and float(lg.t) > float(lg.halt) + 2.0:
			lg.lip = _woken(d, _rank_near(sqs, Vector2(0.0, b.lead().y), func(g: Vector2) -> bool: return absf(g.x) <= half + 2.0))
		_watch_woken(lg.lip)
		var br: WarBridge = br_of.call()
		if br != null and br.stage() == WarBridge.Stage.STANDING and float(lg.stand) < 0.0:
			lg.stand = lg.t
		var all_over := true
		for sq in sqs:
			all_over = all_over and (sq.alive_count() == 0 or _all_east(sq, half))
		if all_over:
			lg.over = lg.t
	var more := 0.0
	while not (lg.lip as Dictionary).is_empty() and float((lg.lip as Dictionary).back) < 0.0 and more < BACK_IN:  # (the block may be over before he is back)
		TD._run(s, DT)
		more += DT
		_watch_woken(lg.lip)
	var lip: Dictionary = lg.lip
	t.check(float(lg.halt) >= 0.0 and int(lg.worst[0]) == 0 and int(lg.worst[1]) == 0 and int(s.tally.n) == 0, "crack: the block halts and nobody, figure or rank, stands in the drawn crack the whole time (at worst %d and %d), none fell" % [int(lg.worst[0]), int(lg.worst[1])])
	t.check(float(lg.stand) > 0.0 and float(lg.over) > 0.0 and float(lg.over) - float(lg.stand) <= OVER_IN, "every man of the block was over %.1f s after the bridge stood (at most %.0f)" % [float(lg.over) - float(lg.stand), OVER_IN])
	t.check(not lip.is_empty() and not bool(lip.fell) and float(lip.back) >= 0.0 and float(lip.back) <= BACK_IN, "a man woken out of the ranks beside the crack did not fall and was a rank again after %.1f s" % float(lip.get("back", -1.0)))
	HM._drop(s, [fis])


static func _fire_cross(t) -> void:
	var s := HM._stage(Vector2(-18.0, 8.0))
	var d: CrusadeDirector = s.d
	var b: WarBattalion = s.b
	var sqs: Array[WarSquad] = []
	sqs.assign(s.sqs)
	var r: Dictionary = d._routes[b]
	r.i = 0
	b.order(WarSquad.Order.MARCH, r.pts[0])
	var fy := (d.field as WarField).ford_y()
	var fire := HM._fire(s, Vector2(-10.5, fy), 3.0, 0.4)
	var c := fire.patch.at
	var burning := func(g: Vector2) -> bool: return not fire.patch.out and g.distance_to(c) <= 3.0
	var lg := {"t": 0.0, "worst": [0, 0], "out": -1.0, "over": -1.0, "near": {}, "wait": -1.0}
	while float(lg.t) < CROSS_LIMIT and float(lg.over) < 0.0:
		TD._run(s, DT)
		fire.advance(DT)
		lg.t = float(lg.t) + DT
		var now := [_figures_where(d, burning), _ranks_where(d, burning)]
		if int(now[0]) + int(now[1]) > int(lg.worst[0]) + int(lg.worst[1]):
			lg.worst = now
		if b.halted and float(lg.wait) < 0.0:
			lg.wait = lg.t
		if float(lg.wait) >= 0.0 and (lg.near as Dictionary).is_empty() and float(lg.t) > float(lg.wait) + 2.0 and not fire.patch.out:
			lg.near = _woken(d, _rank_near(sqs, c, func(g: Vector2) -> bool: return g.distance_to(c) <= 3.0 + 6.0))  # (the rank nearest the fire: the block waits HALT_GAP short of it and its ranks stand behind the lead)
		_watch_woken(lg.near)
		if fire.patch.out and float(lg.out) < 0.0:
			lg.out = lg.t
		var all_over := float(lg.out) >= 0.0
		for sq in sqs:
			all_over = all_over and (sq.alive_count() == 0 or _all_east(sq, c.x + 3.0))
		if all_over:
			lg.over = lg.t
	var more := 0.0
	while not (lg.near as Dictionary).is_empty() and float((lg.near as Dictionary).back) < 0.0 and more < BACK_IN:  # (the block may be over before he is back)
		TD._run(s, DT)
		more += DT
		_watch_woken(lg.near)
	var near: Dictionary = lg.near
	t.check(float(lg.wait) >= 0.0 and int(lg.worst[0]) == 0 and int(lg.worst[1]) == 0, "fire across the ford: the block waits and nobody, figure or rank, stands in it while it burns (at worst %d and %d)" % [int(lg.worst[0]), int(lg.worst[1])])
	t.check(float(lg.out) > 0.0 and float(lg.over) > 0.0 and float(lg.over) - float(lg.out) <= OVER_IN, "once it is out every man of the block is over %.1f s later (at most %.0f)" % [float(lg.over) - float(lg.out), OVER_IN])
	t.check(not near.is_empty() and not bool(near.fell) and float(near.back) >= 0.0 and float(near.back) <= BACK_IN, "a man woken out of the ranks beside the fire walked back without stepping in and was a rank again after %.1f s" % float(near.get("back", -1.0)))
	HM._drop(s, [fire])


# --- C: left over from the lanes ---

## D3 (1): a pull moves the feet with the body. A builder at a long step (0.1 s: the floor acts there), frame by frame while he walks: the ground he covers is never more than his walk cycle
## walks at his own pace (the cycle's advance x his pace; 5 % for a shove of the crowd), and the floor did pull him.
static func _pull_strides(t) -> void:
	var s := WB._rig(["barricade"], 1)
	var site: WarWorksSite = s.site
	var lg := {"worst": 0.0, "frames": 0, "id": 0, "anim": 0.0, "at": Vector2.INF}
	WB._run_dt(s, 14.0, 0.1, func() -> void:
		var bs: Array = site._builders
		if bs.is_empty():
			return
		var b: Dictionary = bs[0]
		var p: Person = b.p
		if int(lg.id) != p.get_instance_id():
			lg.id = p.get_instance_id()
			lg.anim = p._anim
			lg.at = p.ground_pos
			return
		var moved := p.ground_pos.distance_to(lg.at)
		var walked := (p._anim - float(lg.anim)) * p.walk_speed
		if String(b.state) in ["store", "carry", "home"] and moved > 0.001:
			lg.frames = int(lg.frames) + 1
			lg.worst = maxf(float(lg.worst), moved / maxf(walked, 0.0001))
		lg.anim = p._anim
		lg.at = p.ground_pos)
	t.check(site.pulls > 0 and int(lg.frames) > 20 and float(lg.worst) <= 1.05, "a pulled builder's legs walk the ground his body covers: at most %.2f x what his stride walks (%d walking frames, %d pulls)" % [float(lg.worst), int(lg.frames), site.pulls])
	TD._done(s)


## D3 (2): the lag is capped and starts again with a new route. A builder who had fallen far behind (5 units, as if a crowd had held him) is owed LAG_MOST at the most a frame later; one whose
## route is made anew owes nothing, and is not pulled that frame.
static func _lag_most(t) -> void:
	var s := WB._rig(["barricade"], 1)
	var site: WarWorksSite = s.site
	WB._run_dt(s, 1.5, 0.1)
	var b: Dictionary = site._builders[0]
	var p: Person = b.p
	b.lag = 5.0
	WB._run_dt(s, 0.1, 0.1)
	var capped := float(b.lag)
	t.check(capped <= WarWorksSite.LAG_MOST + 0.0001, "a builder 5 units behind is owed %.2f a frame later (at most %.1f)" % [capped, WarWorksSite.LAG_MOST])
	b.lag = 0.4
	var pulls0 := site.pulls
	p.set_goal(p._goal)  # (his route made anew from where he stands: Person does it now and then by itself)
	WB._run_dt(s, 0.1, 0.1)
	t.check(float(b.lag) == 0.0 and site.pulls == pulls0, "his route made anew: he owes nothing (%.2f) and is not pulled that frame" % float(b.lag))
	TD._done(s)


## D3 (3): with no route (his goal straight ahead) a builder behind the floor is pulled straight at it, never through a wall: with a solid cell set between him and it he is not pulled.
static func _pull_no_route(t) -> void:
	var s := WB._rig(["barricade"], 1)
	var site: WarWorksSite = s.site
	var d: CrusadeDirector = s.d
	WB._run_dt(s, 1.5, 0.1)
	var b: Dictionary = site._builders[0]
	var p: Person = b.p
	var grid: WalkGrid = d.crowd._grid
	var go: Vector2 = b.go
	var aim := p.ground_pos + (go - p.ground_pos).limit_length(2.0)
	b.go = aim
	p._path = PackedVector2Array()
	p._target = aim
	b.path = p._path
	b.rprev = site._route_left(p, aim)
	b.lag = 0.4
	var pulls0 := site.pulls
	var at0 := p.ground_pos
	site._pull(b, 0.1)
	var straight := site.pulls == pulls0 + 1 and (p.ground_pos - at0).normalized().dot((aim - at0).normalized()) > 0.999 and grid.walkable(p.ground_pos)
	var cell := grid.world_to_id(p.ground_pos.lerp(aim, 0.5))
	grid.grid.set_point_solid(cell, true)
	b.rprev = site._route_left(p, aim)
	b.lag = 0.4
	var at1 := p.ground_pos
	site._pull(b, 0.1)
	grid.grid.set_point_solid(cell, false)
	t.check(straight and p.ground_pos == at1 and site.pulls == pulls0 + 1, "no route: pulled straight at his goal over open ground (%s), and not at all with a wall between (%s)" % [straight, p.ground_pos == at1])
	b.go = go
	TD._done(s)


## D3 (3): a pit opens on a builder's way: his route is made anew round it, he never sets a foot inside its drawn rim (pulled or walking), and he lives; he gets to his work or gives it up
## within WALK_LIMIT, never stuck.
static func _pit_on_builder(t) -> void:
	var s := WB._rig(["barricade"], 1)
	var bf := FxStage.make(41)
	bf.ctx.field = s.field
	s["bf"] = bf
	var site: WarWorksSite = s.site
	var waited := 0.0
	while waited < 15.0 and not (String((site._builders[0] as Dictionary).state) == "carry" and (site._builders[0].p as Person).ground_pos.distance_to(site._builders[0].go) > 10.0):
		WB._run_dt(s, 0.1, 0.1)
		waited += 0.1
	var b: Dictionary = site._builders[0]
	var p: Person = b.p
	var go: Vector2 = b.go
	var at := p.ground_pos.lerp(go, 0.5)  # (on his way with his load, half way to his work)
	var pit := HM._pit(s, at, 2.5)
	var rim := 2.5 * WarHazards.DRAWN_PIT
	var lg := {"inside": 0, "t": 0.0, "end": -1.0, "state": ""}
	WB._run_dt(s, WarWorksSite.WALK_LIMIT + 2.0, 0.1, func() -> void:
		pit.advance(0.1)
		lg.t = float(lg.t) + 0.1
		if is_instance_valid(p) and p.ground_pos.distance_to(pit.center) < rim:
			lg.inside = int(lg.inside) + 1
		if float(lg.end) < 0.0 and String(b.state) in ["work", "lost", "home"]:
			lg.end = float(lg.t)
			lg.state = String(b.state))
	t.check(waited < 15.0 and int(lg.inside) == 0 and is_instance_valid(p) and p.is_alive() and float(lg.end) >= 0.0, "a pit opens on a builder's way: never inside its drawn rim (%d frames), alive, at his work or given up after %.1f s (%s)" % [int(lg.inside), float(lg.end), String(lg.state)])
	HM._drop(s, [pit])


## B3: a man resting on a pit's lip walks out to firm ground, and where the straight way out is shut he goes round: by a wall set down there, by the field's edge, by a second pit beside
## the first. At no frame does he stand on a solid cell or off the field, none falls, none moves faster than KEEP_PACE, and each is past every drawn edge within a few seconds.
static func _walk_out_shut(t) -> void:
	for case: String in ["wall", "edge", "second pit"]:
		var s := HM._stage()
		var d: CrusadeDirector = s.d
		var grid: WalkGrid = d.crowd._grid
		var b: WarBattalion = s.b
		b.order(WarSquad.Order.HOLD, b.lead())
		var r := 4.0
		var c := Vector2(15.0, -4.0)  # (open ground east of the river, away from the block)
		var u := Vector2.DOWN
		if case == "edge":
			var top := grid.id_to_world(grid.grid.region.position).y - WalkGrid.CELL * 0.5
			c = Vector2(0.0, top + 4.2)  # (by the field's north edge: the man on its lip stands on the field, the straight way out of it runs off it)
			u = Vector2.UP
		var nodes := []
		var pit := HM._pit(s, c, r)
		nodes.append(pit)
		var walls: Array[Vector2i] = []
		if case == "wall":
			for x in range(-6, 7):
				for y in range(0, 5):
					var cell := grid.world_to_id(c + u * (r * WarHazards.DRAWN_PIT + 0.2 + 0.25 * float(y)) + Vector2.RIGHT * 0.25 * float(x))
					if not walls.has(cell):
						walls.append(cell)
						grid.grid.set_point_solid(cell, true)
		if case == "second pit":
			nodes.append(HM._pit(s, c + u * (r * WarHazards.DRAWN_PIT * 2.0 + 0.1), r))
		TD._run(s, 0.3)
		var p: Person = (s.figs as Array)[0]
		p.ground_pos = c + u * (r * 0.95)
		p._sync_position()
		var lg := {"bad": 0, "fast": 0.0, "out": -1.0, "t": 0.0, "at": p.ground_pos}
		for k in 60:
			TD._run(s, DT)
			for n: Variant in nodes:
				(n as SolarisPit).advance(DT)
			lg.t = float(lg.t) + DT
			if not is_instance_valid(p) or not p.is_alive():
				lg.bad = int(lg.bad) + 1000
				break
			if not grid.open_ground(p.ground_pos):
				lg.bad = int(lg.bad) + 1
			lg.fast = maxf(float(lg.fast), p.ground_pos.distance_to(lg.at) / DT)
			lg.at = p.ground_pos
			if float(lg.out) < 0.0 and d.hazards._lip_goal(p.ground_pos).is_empty():
				lg.out = float(lg.t)
				break
		var past := true
		for n: Variant in nodes:
			past = past and is_instance_valid(p) and p.ground_pos.distance_to((n as SolarisPit).center) >= r * WarHazards.DRAWN_PIT + WarHazards.KEEP_PAST - 0.01
		t.check(int(lg.bad) == 0 and past and float(lg.out) >= 0.0 and float(lg.out) <= 4.0 and float(lg.fast) <= WarHazards.KEEP_PACE + 0.01,
			"%s: a man on the lip walks out round it, never on a solid cell or off the field, alive, past every drawn edge after %.1f s, at most %.2f a second" % [case, float(lg.out), float(lg.fast)])
		for cell in walls:
			grid.grid.set_point_solid(cell, false)
		HM._drop(s, nodes)


## B3: men on the deck's ends, between the pit's fall line and its drawn rim (and just past the rim), when the bridge is wrecked: none falls, each is walked off past the drawn rim within 2 s.
static func _deck_ends_wreck(t) -> void:
	var s := TB._scene()
	var d: CrusadeDirector = s.d
	var pit: SolarisPit = s.pit
	if not TB._until(s, WarBridge.Stage.STANDING, 120.0):
		t.check(false, "(a standing bridge)")
		HM._drop(s, [pit])
		return
	var br := TB._bridge(s)
	TB._go(s, 40.0)  # (the block is across)
	var r := pit.radius
	var placed: Array[Person] = []
	var spots: Array[Vector2] = []
	for end: Vector2 in [br.lip, br.far]:
		var out := (end - pit.center).normalized()
		for at: float in [0.93, 1.0, 1.08]:
			spots.append(pit.center + out * r * at)
	for p: Person in d.crowd.soldiers:
		if is_instance_valid(p) and p.is_alive() and placed.size() < spots.size() and p.side == WarSquad.SIDE_HALCYON:
			p.ground_pos = spots[placed.size()]
			p._sync_position()
			placed.append(p)
	d.crowd._field.kill(br, &"fire", br.ground_pos)
	var lg := {"out": -1.0, "t": 0.0}
	for k in 30:
		TB._go(s, DT)
		lg.t = float(lg.t) + DT
		var all_out := true
		for p in placed:
			all_out = all_out and is_instance_valid(p) and p.is_alive() and p.ground_pos.distance_to(pit.center) >= r * WarHazards.DRAWN_PIT + WarHazards.KEEP_PAST - 0.01
		if all_out:
			lg.out = float(lg.t)
			break
	var alive := 0
	for p in placed:
		alive += 1 if is_instance_valid(p) and p.is_alive() else 0
	t.check(placed.size() == 6 and alive == 6 and float(lg.out) >= 0.0, "the bridge wrecked under six men on its ends (0.93, 1.0 and 1.08 of the radius, both ends): none fell (%d alive), all walked off past the drawn rim after %.1f s" % [alive, float(lg.out)])
	HM._drop(s, [pit])


## C3: an oil pot lit by a fire arrow under a ranked block. Its burn is booked as one cast and capped (CAST_CAP), as a pot a god's cast lit is: the captains' works run without the god, and
## a pot that broke the host by itself would let a battle be won by doing nothing (spec 5.4). Every death of it is booked to the volley's serial, and the serial's toll stops at CAST_CAP.
static func _arrow_oil_capped(t) -> void:
	var s := WB._rig(["oil"], 0)
	var d: CrusadeDirector = s.d
	d._site_end()
	d._site = null
	d.works.lay("oil", 0, 1.0)
	var pot: Vector2 = d.works.unlit_spots()[0]
	var b: WarBattalion = null
	for bb in d.battalions:
		if b == null and not bb.members().is_empty() and bb.members()[0].side == WarSquad.SIDE_HALCYON and not _ranked(bb).is_empty():
			b = bb
	b.place_at(pot + Vector2.LEFT * 1.5, Vector2.LEFT)
	b.order(WarSquad.Order.HOLD, pot + Vector2.LEFT * 1.5)
	TD._run(s, 0.3)
	var halcyon0 := 0
	for sq in d.halcyon:
		halcyon0 += sq.alive_count()
	d.fire_arrow_lands(pot)
	var serial: int = d._volley_no
	TD._run(s, GroundFire.BURN_KILL + 1.0)
	var halcyon1 := 0
	for sq in d.halcyon:
		halcyon1 += sq.alive_count()
	var dead := halcyon0 - halcyon1
	var taken := float(d.morale._cast_taken.get(serial, 0.0))
	var would := float(dead) * d.morale.per_crusader
	t.check(serial > 0 and dead > 0 and is_equal_approx(taken, minf(would, WarMorale.CAST_CAP)), "a pot lit by an arrow under a ranked block kills %d of the host: every death is booked to the volley's serial %d (%.1f of the spirit), none uncapped" % [dead, serial, taken])
	var theirs := d.morale.theirs
	for k in ceili(WarMorale.CAST_CAP / d.morale.per_crusader) + 5:
		d.morale.crusader_died(serial)  # (more of its dead, as a bigger block would give)
	t.check(is_equal_approx(float(d.morale._cast_taken[serial]), WarMorale.CAST_CAP) and theirs - d.morale.theirs <= WarMorale.CAST_CAP - taken + 0.0001, "and that serial's toll stops at CAST_CAP (%.1f), as a god's cast's does" % float(d.morale._cast_taken[serial]))
	TD._done(s)


# --- Fix round 1 (I1 review minors 1, 3, 4, 6) ----------------------------------

## A holding squad given its HOLD again at its own lead (the director does so at its looks) keeps its ranks tied where they stand; set down elsewhere, they walk after it.
static func _hold_again(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	TD._run(s, 1.0)
	var b: WarBattalion = d.battalions[0]
	d._routes.erase(b)
	b.place_at(Vector2(-20.0, 8.0), Vector2.RIGHT)
	b.order(WarSquad.Order.HOLD, b.lead())
	TD._run(s, 2.0)
	var sqs := _ranked(b)
	if sqs.is_empty():
		t.check(false, "(a block with a ranked squad)")
		TD._done(s)
		return
	var sq: WarSquad = sqs[0]
	b.release(sq)
	sq.order(WarSquad.Order.HOLD, sq.lead())
	var waited := 0.0
	while sq.ranks.loose_count() > 0 and waited < SETTLE:
		TD._run(s, DT)
		waited += DT
	var n := sq.ranks.count_alive()
	var most := 0
	for k in 5:
		sq.order(WarSquad.Order.HOLD, sq.lead())
		most = maxi(most, sq.ranks.loose_count())
		TD._run(s, DT)
	t.check(n > 0 and waited < SETTLE and most == 0, "a plain squad with %d ranks given its HOLD again at its own lead, five times: none lets go (at most %d on his own feet)" % [n, most])
	sq.order(WarSquad.Order.HOLD, sq.lead() + Vector2(0.0, 3.0))
	var went := sq.ranks.loose_count()
	t.check(went > 0, "set down 3 units away, its ranks walk after it (%d on their own feet)" % went)
	TD._done(s)


## A man the lip walk holds who dies there leaves its list and keeps no hold on his pace.
static func _dead_on_lip(t) -> void:
	var s := HM._stage()
	var d: CrusadeDirector = s.d
	var b: WarBattalion = s.b
	b.order(WarSquad.Order.HOLD, b.lead())
	var c := Vector2(15.0, -4.0)  # (open ground east of the river, away from the block)
	var r := 4.0
	var pit := HM._pit(s, c, r)
	TD._run(s, 0.3)
	var p: Person = (s.figs as Array)[0]
	var pid := p.get_instance_id()
	p.ground_pos = c + Vector2.DOWN * (r * 0.95)
	p._sync_position()
	var hz := d.hazards.get_instance_id()
	var listed := false
	for k in 5:
		TD._run(s, DT)
		pit.advance(DT)
		if d.hazards._lip.has(pid):
			listed = true
			break
	var held := p.pace_holds.has(hz)
	_fell(s, p)
	TD._run(s, 0.3)
	var valid := is_instance_valid(p)
	t.check(listed and held and valid and not p.is_alive() and not d.hazards._lip.has(pid) and not p.pace_holds.has(hz),
		"a man held on the lip (listed %s, held %s) who dies there leaves the list and keeps no hold on his pace (holds %s)" % [listed, held, str(p.pace_holds) if valid else "freed"])
	HM._drop(s, [pit])


## A man woken out of the ranks to build whom his squad cannot lend (it will not hand him on, or he is asked for by a place other than his own) is a rank again at once, nobody's builder.
static func _lend_refused(t) -> void:
	var s := WB._rig(["stakes"], 0)
	var d: CrusadeDirector = s.d
	var sq: WarSquad = null
	for q in d.ours:
		if sq == null and String(d._role.get(q, "")) == "line" and q.unit() == WarUnits.F1 and q.ranks != null and q.ranks.count_alive() > 2:
			sq = q
	if sq == null:
		t.check(false, "(a ranked F1 squad of the line)")
		TD._done(s)
		return
	for case: String in ["refused", "another place"]:
		var i := -1
		var other := -1
		for j in sq.ranks.size():
			if sq.ranks.is_living(j) and sq.ranks.loose[j] == 0 and sq.ranks.state[j] == WarRanks.State.IN_RANK:
				if i < 0:
					i = j
				elif other < 0:
					other = j
		var alive0 := sq.ranks.count_alive()
		var out0 := sq.ranks.count_out()
		var p := d.wake_rank(sq, i, WarSquad.Wake.WORK)
		var pid := p.get_instance_id() if p != null else 0
		var asked := i
		if case == "refused":
			sq._role[p] = "crew"  # (a man with a part of his own is not handed on: WarSquad.hand_figure)
		else:
			asked = other
		var lent := d._lend_builder(sq, p, asked)
		t.check(p != null and not lent and sq.ranks.is_living(i) and sq.ranks.count_alive() == alive0 and sq.ranks.count_out() == out0 and not sq.out_rows().has(pid)
			and not d._builders_sq.members().has(p) and not d._builders_sq._roll.has(pid) and not sq._roll.has(pid),
			"%s: the man woken to build is not lent and is a rank again at once (%d living, was %d; %d out, was %d)" % [case, sq.ranks.count_alive(), alive0, sq.ranks.count_out(), out0])
	TD._done(s)


## A hole that moves or grows lets whoever had found no way round it either side look again; the others keep the side they go round by.
static func _hole_moves(t) -> void:
	var s := HM._stage()
	var d: CrusadeDirector = s.d
	var pit := HM._pit(s, Vector2(15.0, -4.0), 3.0)  # (away from the block)
	TD._run(s, 0.3)
	var sq: WarSquad = null
	for q: WarSquad in s.sqs:
		if sq == null and q.ranks != null and q.ranks.count_alive() >= 4:
			sq = q
	if sq == null:
		t.check(false, "(a ranked squad in the block)")
		HM._drop(s, [pit])
		return
	var idx: Array[int] = []
	for i in sq.ranks.size():
		if idx.size() < 4 and sq.ranks.is_living(i) and sq.ranks.loose[i] == 0:
			idx.append(i)
	var hands := [2, -2, 1, WarHazards.BY_BRIDGE]
	for k in 4:
		sq.ranks._hand[idx[k]] = hands[k]
	var moved0 := d.hazards.moved
	var stamp0 := d.hazards.stamp
	TD._run(s, 0.3)
	var kept := []
	for k in 4:
		kept.append(sq.ranks._hand[idx[k]])
	pit.center += Vector2(1.5, 0.0)
	TD._run(s, 0.3)
	var after := []
	for k in 4:
		after.append(sq.ranks._hand[idx[k]])
	t.check(kept == hands, "a hole that stands still leaves every rank's side as it was (%s)" % str(kept))
	t.check(d.hazards.moved > moved0 and d.hazards.stamp == stamp0 and after == [0, 0, 1, WarHazards.BY_BRIDGE],
		"moved 1.5: the two who had found no way either side look again, the others keep their side (%s; moved %d -> %d, stamp %d -> %d)" % [str(after), moved0, d.hazards.moved, stamp0, d.hazards.stamp])
	HM._drop(s, [pit])
