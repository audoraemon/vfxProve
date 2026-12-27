extends RefCounted
## WarBattalion (Crusade War 2 Task 2, CW2-1 to CW2-4): the groups the muster forms, the offsets of a block (abreast: widths plus one gap; in column: depths plus one gap), a
## three-squad block marching in tight ranks, wheeling into a line at a foe, losing a member (it routs, turns, is handed to a crew), closing up round the last one, the ford, the
## one banner, the waves a block sends, the teardown that breaks the squads' Callables, and a lone squad that is exactly what it was.
## Headless on the squad test's strip, and on the director test's War Field.

const Rig := preload("res://tests/test_war_squad.gd")
const Dir := preload("res://tests/test_crusade_director.gd")
const GH := preload("res://tests/test_crusade_great_host.gd")
const DT := 0.05


static func run(t) -> void:
	_plan(t)
	_offsets(t)
	_march(t)
	_bend(t)
	_coming_up(t)
	_wheel(t)
	_wheel_pace(t)
	_wheel_in_contact(t)
	_wheel_with_a_column(t)
	_falls_in(t)
	_stops_short(t)
	for how in ["order", "foe", "rout"]:
		_walk_back_cut_short(t, how)
	_leaving(t)
	_banner(t)
	_lone_squad(t)
	_director(t)
	_ford(t)
	_teardown(t)
	_forms_straight(t, false)
	_forms_straight(t, true)
	_foe_by_the_tail(t, 5.0)
	_foe_by_the_tail(t, 9.1)
	_column_round_a_corner(t)
	_forced_forming_deep(t)
	_column_turns_back(t)
	_ranks_at_the_edge(t)


static func _sizes(groups: Array[PackedInt32Array]) -> Array:
	var out := []
	for g in groups:
		out.append(g.size())
	return out


## The groups of the spec's section 3.2: footmen 3+3, crossbows 2, the pikes alone at Aldermere; 3+3+2, 2, 2 at the Capital; ours none (our line stands in companies).
static func _plan(t) -> void:
	var small := CrusadeMuster.make("aldermere", 198, 0)
	var theirs := small.squads(CrusadeMuster.CRUSADE_SIDE)
	var groups := WarBattalion.plan(theirs)
	t.check(_sizes(groups) == [3, 3, 2, 2, 2], "Aldermere's Halcyon (150 fighters): footmen 3+3+2, pikes 2, crossbows 2 (%s)" % str(_sizes(groups)))
	var units := []
	for g in groups:
		units.append("%s:%s" % [theirs[g[0]].unit, theirs[g[0]].role])
	t.check(units == ["H1:line", "H1:line", "H1:line", "H2:hold", "H3:shoot"], "the groups are the line footmen, the pikes and the crossbows (%s)" % str(units))
	t.check(WarBattalion.plan(small.squads(CrusadeMuster.OURS_SIDE)).is_empty(), "Aldermere's ours: no blocks, our spears and veterans stand in companies (BL-2)")
	var big := CrusadeMuster.make("capital", 1000, 0)
	var big_theirs := big.squads(CrusadeMuster.CRUSADE_SIDE)
	var big_groups := WarBattalion.plan(big_theirs)
	t.check(_sizes(big_groups) == [3, 3, 2, 2, 2], "the Capital's Halcyon: footmen 3+3+2, pikes 2, crossbows 2 (%s)" % str(_sizes(big_groups)))
	t.check(WarBattalion.plan(big.squads(CrusadeMuster.OURS_SIDE)).is_empty(), "the Capital's ours: no blocks either")
	var never := true
	for g in big_groups:
		for i in g:
			var role := String(big_theirs[i].role)
			never = never and role != "vanguard" and role != "flank" and role != "guard" and role != "crew" and role != "priest" and role != "bearer" and role != "champion"
		for k in range(1, g.size()):
			never = never and g[k] == g[k - 1] + 1
	t.check(never, "flagellants, knights, guard, crews, priests, bearers and the Champion are never grouped; a group is consecutive")
	var mixed: Array[Dictionary] = [{"unit": "H1", "role": "line", "count": 9}, {"unit": "H2", "role": "hold", "count": 9}, {"unit": "H1", "role": "line", "count": 9}]
	t.check(WarBattalion.plan(mixed).is_empty(), "squads of different units or roles do not group")
	var four: Array[Dictionary] = []
	for i in 4:
		four.append({"unit": "H1", "role": "line", "count": 8})
	t.check(_sizes(WarBattalion.plan(four)) == [3], "a fourth squad does not make a block of four (one stays plain)")


## Abreast the members differ by the member width plus one gap_x; in column by the depth plus one column gap_y.
static func _offsets(t) -> void:
	var units := PackedStringArray(["H1", "H1", "H1"])
	var ns := PackedInt32Array([9, 9, 9])
	var line := WarFormation.extent("H1", WarFormation.Shape.LINE, 9, true)
	var abreast := WarBattalion.offsets(units, ns, WarBattalion.ABREAST)
	t.near(abreast[1].x - abreast[0].x, line.x + WarFormation.BLOCK_GAP_X, 0.001, "abreast, the next block stands one width plus one block gap across (no seam: the gap of two files)")
	t.near(abreast[2].x - abreast[1].x, line.x + WarFormation.BLOCK_GAP_X, 0.001, "abreast, the third too")
	t.near(abreast[0].x + abreast[1].x + abreast[2].x, 0.0, 0.001, "abreast, the block is centred on its lead")
	t.check(abreast[0].y == 0.0 and abreast[2].y == 0.0, "abreast, all stand level with the lead")
	var col := WarFormation.extent("H1", WarFormation.Shape.COLUMN, 9, true)
	var column := WarBattalion.offsets(units, ns, WarBattalion.COLUMN)
	t.near(column[1].y - column[0].y, col.y + WarFormation.BLOCK_GAP_Y, 0.001, "in column, the next block stands one depth plus one rank gap back")
	t.near(column[2].y - column[1].y, col.y + WarFormation.BLOCK_GAP_Y, 0.001, "in column, the third too")
	t.check(column[0] == Vector2.ZERO and column[1].x == 0.0, "in column, the first is at the lead and all stand on one line")
	var mix := WarBattalion.offsets(PackedStringArray(["F1", "F1"]), PackedInt32Array([10, 8]), WarBattalion.ABREAST)
	var w0 := WarFormation.extent("F1", WarFormation.Shape.LINE, 10, true).x
	var w1 := WarFormation.extent("F1", WarFormation.Shape.LINE, 8, true).x
	t.near(mix[1].x - mix[0].x, (w0 + w1) * 0.5 + WarFormation.BLOCK_GAP_X, 0.001, "squads of unlike sizes are set by their own widths")
	t.check(WarBattalion.offsets(PackedStringArray(), PackedInt32Array(), WarBattalion.ABREAST).is_empty(), "no members, no offsets")
	var pts := WarBattalion.points(units, ns, WarBattalion.ABREAST, Vector2(10.0, 5.0), Vector2.LEFT)
	t.check(pts.size() == 3 and absf(pts[0].x - 10.0) < 0.001 and absf(pts[0].y - 5.0) > 0.0, "points turn the offsets to the facing (west: across is the y axis)")


## A block of three nine-man squads, as Halcyon's footmen: the squads' leads and the facing are the block's.
static func _block(s: Dictionary, side: int, at: Vector2, n := 9, count := 3, unit := "H1") -> WarBattalion:
	var members: Array[WarSquad] = []
	var units := PackedStringArray()
	var ns := PackedInt32Array()
	for i in count:
		units.append(unit)
		ns.append(n)
	var face := Vector2.RIGHT if side == WarSquad.SIDE_HALCYON else Vector2.LEFT
	var pts := WarBattalion.points(units, ns, WarBattalion.ABREAST, at, face)
	for i in count:
		var m: Dictionary = Rig._melee(unit, "crusader_footman" if unit == "H1" else "militia_spear", n)
		if unit == "F1":
			m.stats.reach = 0.9
		var sq: WarSquad = Rig._squad(s, side, [m], pts[i], i)
		members.append(sq)
	return WarBattalion.make(members)


static func _run(s: Dictionary, blocks: Array, seconds: float, each := Callable()) -> void:
	for i in roundi(seconds / DT):
		Person.frame_no += 1
		for b: WarBattalion in blocks:
			b.step(DT)
		for sq: WarSquad in s.squads:
			sq.step(DT)
		for p: Person in s.all:
			if is_instance_valid(p):
				p.frame(DT)
		if each.is_valid():
			each.call()


## The mean distance of every living figure of `b` from its slot.
static func _slot_error(b: WarBattalion) -> float:
	var sum := 0.0
	var n := 0
	for m in b.members():
		for p in m.members():
			var slot := m.slot_of(p)
			if slot != Vector2.INF:
				sum += p.ground_pos.distance_to(slot)
				n += 1
	return sum / float(maxi(n, 1))


## A block marches: one column of its members one behind another, every figure on its slot within the CW-L10 bound, ranks and files straight, one lead.
static func _march(t) -> void:
	var s := Rig._world()
	var b := _block(s, WarSquad.SIDE_HALCYON, Vector2(-22.0, -20.0))
	t.check(b.members().size() == 3 and b.arrangement() == WarBattalion.ABREAST and b.members()[0].in_battalion(), "a block of three starts abreast, its members pinned")
	b.order(WarSquad.Order.MARCH, Vector2(4.0, -20.0))
	var errs := []
	var depth_ok := true
	_run(s, [b], 70.0, func() -> void:
		if Person.frame_no % 20 == 0 and b.lead().x > -16.0:
			errs.append(_slot_error(b)))
	t.check(b.arrangement() == WarBattalion.COLUMN, "marching with no foe near, the block is a column (one member behind another)")
	var sum := 0.0
	for e in errs:
		sum += float(e)
	var mean := sum / float(maxi(errs.size(), 1))
	t.check(errs.size() > 10 and mean <= 0.25 * WarFormation.BLOCK_GAP_X, "the mean slot error of all 27 figures on the march is under a quarter of a slot gap (mean %.3f over %d samples)" % [mean, errs.size()])
	var xs := []
	for m in b.members():
		xs.append(m.centre().x)
	t.check(float(xs[0]) > float(xs[1]) and float(xs[1]) > float(xs[2]), "the column's members stand one behind another (%.1f, %.1f, %.1f)" % [xs[0], xs[1], xs[2]])
	t.check(b.lead().distance_to(Vector2(4.0, -20.0)) < 2.0, "the block's lead reaches the goal (%.1f)" % b.lead().distance_to(Vector2(4.0, -20.0)))
	var alive := 0
	for m in b.members():
		alive += m.alive()
	t.check(alive == 27 and b.alive() == 27, "all 27 figures live on the march")
	var sq0 := b.members()[0]
	t.check(sq0.dust_tail == false and b.members()[2].dust_tail == true, "only the tail of a column kicks up dust")
	Rig._done(s)


## CW4 I2: a column halts at a point of its way and sets off square to it. Each member's facing comes off the trail where he stands, and no member's front swings round the bend faster
## than a man's step (WarBattalion.SWING_RUN at its farthest slot): taken off the trail over one unit, the corner swung the locked figures at twice the block's pace.
static func _bend(t) -> void:
	var s := Rig._world()
	var b := _block(s, WarSquad.SIDE_HALCYON, Vector2(-22.0, -20.0))
	b.order(WarSquad.Order.MARCH, Vector2(-10.0, -20.0))
	_run(s, [b], 40.0)
	t.check(b.arrangement() == WarBattalion.COLUMN and b.lead().distance_to(Vector2(-10.0, -20.0)) < 1.0, "the column stands at the corner (%.2f off)" % b.lead().distance_to(Vector2(-10.0, -20.0)))
	b.order(WarSquad.Order.MARCH, Vector2(-10.0, -2.0))
	var was := {}
	var worst := [0.0, ""]
	_run(s, [b], 45.0, func() -> void:
		if b.arrangement() != WarBattalion.COLUMN:
			was.clear()
			return
		for k in b.members().size():
			var m := b.members()[k]
			for p in m.members():
				var key := "%d:%d" % [k, p.get_instance_id()]
				var rel := m.slot_of(p) - m.lead()
				if was.has(key):
					var v := (was[key] as Vector2).distance_to(rel) / DT
					if v > float(worst[0]):
						worst[0] = v
						worst[1] = "member %d at %.1f s" % [k, float(Person.frame_no) * DT]
				was[key] = rel)
	var off := 0.0
	for m in b.members():
		off = maxf(off, absf(m.facing.angle_to(Vector2.DOWN)))
	t.check(off < 0.05, "every member came round the corner and faces the new way (%.3f rad off at most)" % off)
	t.check(float(worst[0]) <= WarBattalion.SWING_RUN + 0.01, "no member's front swung round the corner faster than a man's step (worst %.2f u/s, %s; at most %.2f)" % [worst[0], worst[1], WarBattalion.SWING_RUN])
	t.check(b.lead().distance_to(Vector2(-10.0, -2.0)) < 2.0, "and the column reaches its goal (%.1f)" % b.lead().distance_to(Vector2(-10.0, -2.0)))
	Rig._done(s)


## CW4 I2 fix 1: wide members (20 figures each) come up from the column into a line, and when the nearer is two units short of his place the block wheels three eighths of a turn (at
## TURN_RATE, as a block without ranks does). Each turns toward the block's way at SWING_RUN at his farthest slot; one who comes to his place still turning goes on until he faces as the
## block does, and only then takes its facing. No slot of theirs moves faster than SWING_RUN in any frame, through their arrival.
static func _coming_up(t) -> void:
	var s := Rig._world()
	var b := _block(s, WarSquad.SIDE_HALCYON, Vector2(-30.0, -20.0), 20)
	b.order(WarSquad.Order.MARCH, Vector2(-14.0, -20.0))
	_run(s, [b], 30.0)
	t.check(b.arrangement() == WarBattalion.COLUMN, "the block marched in column")
	b.order(WarSquad.Order.HOLD, b.lead())
	var to := b.facing.rotated(PI * 0.75)
	var wheel := [false]
	var was := {}
	var worst := [0.0, ""]
	var came := {}
	var off_at := {}
	var reach := [0.0]
	_run(s, [b], 25.0, func() -> void:
		wheel[0] = wheel[0] or b._back_of(b.members()[1]) <= 2.0
		if wheel[0]:
			b.facing = b.facing.rotated(clampf(b.facing.angle_to(to), -WarSquad.TURN_RATE * DT, WarSquad.TURN_RATE * DT))
		for k in range(1, b.members().size()):
			var m := b.members()[k]
			reach[0] = maxf(reach[0], m.front_reach())
			if not came.has(k) and b._back_of(m) <= 0.0:
				came[k] = float(Person.frame_no) * DT
				off_at[k] = snappedf(float(off_at.get(-k, 0.0)), 0.001)  # (how far from the block's way he faced the frame before he came)
			off_at[-k] = absf(m.facing.angle_to(b.facing))
			var form := "%d:%d" % [m._tmpl.size(), m._shape]  # (the same slots as the frame before: a new shape is no swing)
			var offs := PackedVector2Array()
			for i in m._tmpl.size():
				offs.append(m._offset(i))
			if was.has(k) and String(was[k][0]) == form:
				var prev: PackedVector2Array = was[k][1]
				for i in offs.size():
					var v := prev[i].distance_to(offs[i]) / DT
					if v > float(worst[0]):
						worst[0] = v
						worst[1] = "member %d at %.2f s" % [k, float(Person.frame_no) * DT]
			was[k] = [form, offs])
	t.check(b.arrangement() == WarBattalion.ABREAST and came.size() == b.members().size() - 1, "the block holds in a line, and both rear members came up into it (at %s s)" % str(came.values()))
	var face_off := 0.0
	var cleared := true
	for m in b.members():
		face_off = maxf(face_off, absf(m.facing.angle_to(b.facing)))
		cleared = cleared and (b._walk[m] as WarBattalion.Walk).face == Vector2.ZERO
	t.check(face_off < 0.001 and cleared, "every member faces as the block does, and takes its facing from it again (%.4f rad off at most)" % face_off)
	t.check(float(worst[0]) <= WarBattalion.SWING_RUN + 0.01, "no slot of a member coming up moved faster than SWING_RUN in any frame, through his arrival (worst %.2f u/s, %s; farthest slot %.2f; turning still on arrival %s rad)" % [worst[0], worst[1], reach[0], str([off_at.get(1, -1.0), off_at.get(2, -1.0)])])
	Rig._done(s)


## A foe near: the block wheels into one wide line facing it, its members abreast and level.
static func _wheel(t) -> void:
	var s := Rig._world()
	var b := _block(s, WarSquad.SIDE_HALCYON, Vector2(-26.0, -20.0))
	var foe := Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(8)], Vector2(-2.0, -20.0), 9)
	foe.order(WarSquad.Order.HOLD, Vector2(-2.0, -20.0))
	b.order(WarSquad.Order.MARCH, Vector2(-4.0, -20.0))
	var seen := {"column": false, "abreast": false}  # (a lambda takes its locals by value: a dictionary is shared)
	_run(s, [b], 40.0, func() -> void:
		seen.column = seen.column or b.arrangement() == WarBattalion.COLUMN
		seen.abreast = seen.abreast or (seen.column and b.arrangement() == WarBattalion.ABREAST))
	t.check(seen.column and seen.abreast, "the block marches as a column and forms a line when a foe is within the forming range")
	var ys := []
	for m in b.members():
		if m.alive() > 0:
			ys.append(m.lead().x)
	t.check(ys.size() >= 2 and absf(float(ys[0]) - float(ys[ys.size() - 1])) < 1.0, "formed, its members are level (leads at x %s)" % str(ys))
	Rig._done(s)


## The figures of each member of the blocks that wheel, and the ranks behind each in the ranked one (five deep and more, as a line block of the host stands with its first column fallen in).
const WHEEL_FIGURES := 20
const WHEEL_RANKS := 45
## A4 fix 2: the column that falls in on the move behind the ranked block (CrusadeDirector.COLUMN_FILES files a member, as the director's), how far behind the block's rear its lead stands (the
## Siege-master's forced joins measured 19.0 units at dev level 5, 18.6 and 25.3 at the Capital level 7), and the margin on the block's own time with the column's men at their places.
const WHEEL_COLUMN := 45
const COLUMN_BEHIND := 25.0
const WHEEL_SLACK := 0.25
## A walked turn may take this many times as long as the wheel it replaces (M4).
const TURN_LONGER := 1.2
## The foe of a ranked block stands this far off its lead, seen but out of its fighters' reach; at FOE_NEAR its flank fights him, and a body one of whose men fights wheels as it always did (M8).
const FOE_CLEAR := 13.0
const FOE_NEAR := 8.0


## The slow wheel is for a body that carries ranks (Crusade War 4 A4 fix 1). A lone squad or a block of fighters alone, however deep it stands, turns a quarter turn at TURN_RATE as on f41d7881.
## A block with ranks five deep behind it takes its new front at once and its men walk to it (marching and turning like men, M2): the last of them is in his place no later than TURN_LONGER times the time its
## farthest rank took to wheel there at WHEEL_RUN, and no rank of it moves faster than a run in any frame.
static func _wheel_pace(t) -> void:
	var base := (PI / 2.0) / WarSquad.TURN_RATE
	var s := Rig._world()
	var sq := Rig._squad(s, WarSquad.SIDE_HALCYON, [Rig._melee("H1", "crusader_footman", 30)], Vector2(-10.0, -15.0), 0)
	sq.facing = Vector2.RIGHT
	sq.order(WarSquad.Order.HOLD, sq.lead())
	Rig._run(s, 1.0)
	var deep := sq.depth_now()
	sq.order(WarSquad.Order.MARCH, sq.lead() + Vector2(0.0, -9.0))
	var st := {"t": 0.0, "done": -1.0, "deepest": deep}
	Rig._run(s, 3.0, func() -> void:
		st.t += DT
		st.deepest = maxf(float(st.deepest), sq.depth_now())
		if float(st.done) < 0.0 and absf(sq.facing.angle_to(Vector2.UP)) < 0.001:
			st.done = st.t)
	t.check(float(st.deepest) > 1.5 and sq.ranks == null and float(st.done) > 0.0 and float(st.done) <= base + DT, "a lone squad of fighters up to %.1f deep with no ranks turns a quarter turn in %.2f s, as on f41d7881 (%.2f s at TURN_RATE)" % [st.deepest, st.done, base])
	Rig._done(s)
	for ranked in [false, true]:
		var w := _wheel_of(ranked)
		var what := ("with ranks %.1f deep" if ranked else "of fighters alone %.1f deep") % float(w.back)
		if not ranked:
			t.check(float(w.angle) > 1.4 and float(w.time) > 0.0 and float(w.time) <= float(w.angle) / WarSquad.TURN_RATE + DT, "a block %s wheels %.0f degrees to a foe on its flank in %.2f s, as on f41d7881" % [what, rad_to_deg(float(w.angle)), w.time])
			t.check(float(w.back) > WarSquad.WHEEL_RUN / WarSquad.TURN_RATE and absf(float(w.rate) - WarSquad.TURN_RATE) < 0.001, "and its facing turns at TURN_RATE (%.3f rad/s)" % float(w.rate))
			continue
		var most := float(w.angle) * float(w.reach) / WarSquad.WHEEL_RUN * TURN_LONGER + DT
		t.check(float(w.back) >= 4.5 and int(w.ranks) == 3 * WHEEL_RANKS, "the ranked block stands %.1f deep with %d ranks, its farthest %.1f from its lead" % [w.back, w.ranks, w.reach])
		t.check(float(w.angle) > 1.4 and float(w.first) > 1.2, "a block %s takes its new front, %.0f degrees round to a foe on its flank, in one step (%.0f in it)" % [what, rad_to_deg(float(w.angle)), rad_to_deg(float(w.first))])
		t.check(float(w.time) > 0.0 and float(w.time) <= most, "and its last man is in his place after %.2f s (at most %.2f)" % [w.time, most])
		t.check(float(w.fastest) <= GH.RUN, "no rank of it moves faster than a run in any frame of the wheel (fastest %.2f u/s, a run %.1f)" % [w.fastest, GH.RUN])


## M8: a block with ranks whose front fights does not send its men to a new front: it wheels, no faster than its farthest rank walks WHEEL_RUN (Crusade War 4 A4 fix 1).
static func _wheel_in_contact(t) -> void:
	var w := _wheel_of(true, 0, false, true)
	var most := float(w.angle) * float(w.reach) / WarSquad.WHEEL_RUN + DT
	t.check(int(w.least) * 5 >= 3 * WHEEL_FIGURES, "(foes along its whole front: at least %d of its %d fighters at blows in every step)" % [w.least, 3 * WHEEL_FIGURES])
	t.check(int(w.fights) > 0 and int(w.walked) == 0, "a ranked block in contact (%d fight as it begins) wheels, its men in their places all the way (%d steps of a walked turn)" % [w.fights, w.walked])
	t.check(float(w.angle) > 1.4 and float(w.time) > 0.0 and float(w.time) <= most, "it wheels %.0f degrees in %.2f s, its farthest rank at WHEEL_RUN (at most %.2f)" % [rad_to_deg(float(w.angle)), w.time, most])
	t.check(float(w.rate) <= WarSquad.wheel_rate(float(w.reach)) + 0.02 and float(w.fastest) <= GH.RUN, "and no rank of it moves faster than a run in any frame of the wheel (%.3f rad/s, fastest %.2f u/s, a run %.1f)" % [w.rate, w.fastest, GH.RUN])


## A column falls in on the move far behind a ranked block (A4 fix 2). Its men walk up from COLUMN_BEHIND and more behind the block's rear to their places: they follow the turn, they do not set
## it. The block's own men are in their places a quarter turn round in its normal ranked time (as those of the same block are with the column's men already at their places), no rank moves faster than a run
## in any frame (the men walking up included: the turn does not swing them round the block), the block does not wait for them, and every man of the column reaches his place.
static func _wheel_with_a_column(t) -> void:
	var calm := _wheel_of(true, WHEEL_COLUMN, true)
	var w := _wheel_of(true, WHEEL_COLUMN)
	t.check(float(w.behind) >= 20.0 and float(w.far) >= 20.0 and int(w.ranks) == 3 * WHEEL_RANKS + WHEEL_COLUMN, "a column of %d ranks falls in on the move with its lead %.1f behind the block's rear, its farthest man %.1f from his place (%d ranks in all)" % [WHEEL_COLUMN, w.behind, w.far, w.ranks])
	var most := float(w.angle) * float(w.reach) / WarSquad.WHEEL_RUN * TURN_LONGER + DT
	t.check(float(calm.angle) > 1.4 and float(calm.time) > 0.0, "with the column's men at their places the block turns %.0f degrees in %.2f s (its places' reach %.2f)" % [rad_to_deg(float(calm.angle)), calm.time, calm.reach])
	t.check(float(w.half) > 0.0 and float(w.half) <= float(w.time) + WHEEL_SLACK, "with them still walking up it takes its full step again when its own men are there (%.2f s)" % w.half)
	t.check(float(w.angle) > 1.4 and float(w.time) > 0.0 and float(w.time) <= float(calm.time) + WHEEL_SLACK and float(w.time) <= most, "and it turns %.0f degrees in %.2f s: its normal ranked time (%.2f s with them at their places, %.2f by its places' reach %.2f)" % [rad_to_deg(float(w.angle)), w.time, calm.time, most, w.reach])
	t.check(float(w.fastest) <= GH.RUN, "no rank of it moves faster than a run in any frame, the men walking up included (fastest %.2f u/s, a run %.1f)" % [w.fastest, GH.RUN])
	t.check(int(w.stepping) == 0, "every man of the column stands at his place %.0f s after the join (%d still walking, the farthest %.1f off)" % [w.until, w.stepping, w.left])


## A block of three abreast facing north, WHEEL_FIGURES a member, with a foe on its right flank that it has seen, turns to face it: how far and how long (without ranks till it faces where it ends within a
## degree; with them till the last of its own men, not the column's, stands in his place), its depth, the reach of its ranks (the corner of the box they stand in, from the block's lead), how far round it is after one
## step (`first`), when it takes its full step again (`half`), the fastest turn of a frame and the fastest rank. With `column` ranks, a column of them falls
## in on the move COLUMN_BEHIND behind its rear just before the wheel (_fall_in); `placed` puts them at their places at once (the block's normal ranked time to measure against). `contact`: foes stand
## along the whole front of the ranked block and go round with it (_before_the_front), and it is sent round to its right; everything else is as it was when such a block always wheeled (Crusade War 4 A4), and it is timed as one without
## ranks is. How many fight as it begins (`fights`), the fewest at blows in any step (`least`), and the steps in which it walked a turn (`walked`).
static func _wheel_of(ranked: bool, column := 0, placed := false, contact := false) -> Dictionary:
	var s := Rig._world()
	if ranked and not contact:
		_open(s, Rect2(-30.0, -32.0, 50.0, 22.0))
	var at := Vector2(-10.0, -21.0)
	var members: Array[WarSquad] = []
	var pts := WarBattalion.points(PackedStringArray(["H1", "H1", "H1"]), PackedInt32Array([WHEEL_FIGURES, WHEEL_FIGURES, WHEEL_FIGURES]), WarBattalion.ABREAST, at, Vector2.UP)
	for i in 3:
		var m := Rig._squad(s, WarSquad.SIDE_HALCYON, [Rig._melee("H1", "crusader_footman", WHEEL_FIGURES)], pts[i], i)
		m.facing = Vector2.UP
		members.append(m)
	var b := WarBattalion.make(members)
	var n := 0
	if ranked:
		for m in b.members():
			_give_ranks(s, m, WHEEL_RANKS)
			n += m.ranks.count_alive()
			for p in m.members() if not contact else []:  # (at a wave's pace, as every block with ranks in the battle: its fighters close a gap no faster than their march allows)
				p.pace = 2.0
				p.refresh_pace()
	var foe := Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(8)], at + Vector2(FOE_CLEAR if ranked and not contact else FOE_NEAR, 0.0), 9)
	foe.order(WarSquad.Order.HOLD, foe.lead())
	var front: WarSquad = null
	if contact:
		front = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(24)], at + Vector2(0.0, -1.2), 8)
		front.passive = true
		front.stationed = true
		front.order(WarSquad.Order.HOLD, front.lead())
		_before_the_front(front, b)
		for m in b.members():
			for p in m.members():
				p.health = 1.0e6  # (nobody falls: a foe who is struck strikes back)
	b.order(WarSquad.Order.HOLD, b.lead())
	_run(s, [b], 2.0)  # (it stands and sees the foe: its members are formed, so the march below keeps it a line)
	var joined := {"behind": 0.0, "far": 0.0}
	if column > 0:
		joined = _fall_in(s, b, column)
		n = 0
		for m in b.members():
			if placed:
				m.ranks.advance(1000.0)  # (every step done: the men stand at their places)
			n += m.ranks.count_alive()
	var back := 0.0
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for m in b.members():
		back = maxf(back, b.offset_of(m).y + m.depth_now())
		if m.ranks != null:
			for i in m.ranks.size():
				lo = lo.min(b.offset_of(m) + m.ranks.local[i])
				hi = hi.max(b.offset_of(m) + m.ranks.local[i])
	var reach := Vector2(maxf(absf(lo.x), absf(hi.x)), maxf(absf(lo.y), absf(hi.y))).length() if ranked else 0.0
	var face0 := b.facing
	b.wait = true  # (it stands where it is and turns)
	b.order(WarSquad.Order.MARCH, b.lead() + Vector2(0.0, -20.0))
	for m in b.members() if contact else []:
		m.front_to = Vector2.RIGHT
	var w := {"least": 999, "t": 0.0, "t0": -1.0, "face": b.facing, "rate": 0.0, "fastest": 0.0, "was": [], "back": back, "reach": reach, "ranks": n, "angle": 0.0, "arr": true, "faces": [], "placed": -1.0, "half": -1.0, "first": 0.0, "fights": 0, "walked": 0,
		"behind": joined.behind, "far": joined.far, "stepping": 0, "left": 0.0, "until": 0.0}
	for m in b.members():
		(w.was as Array).append(m.rank_points_now())
	var tick := func() -> void:  # (the ranks' clock, as the director's frame runs it: the men walking up step on)
		if ranked and not contact:
			for m in b.members():
				m.rank_layer.tick(DT)
	_run(s, [b], 12.0, func() -> void:
		tick.call()
		w.t += DT
		w.arr = bool(w.arr) and b.arrangement() == WarBattalion.ABREAST
		var turn := absf((w.face as Vector2).angle_to(b.facing))
		w.face = b.facing
		(w.faces as Array).append(b.facing)
		if turn > 0.0001:
			if float(w.t0) < 0.0 and (not ranked or contact or turn >= WarSquad.TURN_WALK):  # (a hair's turn before it, as it dresses its front, is not the turn)
				w.t0 = float(w.t) - DT
				w.first = turn
				for m in b.members():
					w.fights += m.fighting()
			w.rate = maxf(float(w.rate), turn / DT)
		for k in b.members().size():
			var now := b.members()[k].rank_points_now()
			var was: PackedVector2Array = w.was[k]
			for i in mini(now.size(), was.size()):
				if b.members()[k].ranks.is_living(i):
					w.fastest = maxf(float(w.fastest), now[i].distance_to(was[i]) / DT)
			w.was[k] = now
		w.walked += 1 if b.turning() else 0
		if contact:
			var n_now := 0
			for m in b.members():
				n_now += m.at_blows()
			w.least = mini(int(w.least), n_now)
			_before_the_front(front, b)  # (they go round with the front: it is in contact to the end)
		if float(w.t0) >= 0.0 and float(w.placed) < 0.0 and ranked and _own_men_placed(b, column == 0 or placed):
			w.placed = w.t
		if float(w.t0) >= 0.0 and float(w.half) < 0.0 and not b.turning():
			w.half = w.t)
	w.angle = absf(face0.angle_to(b.facing))
	w.time = float(w.placed) - float(w.t0) if ranked and float(w.placed) > 0.0 else -1.0
	w.half = float(w.half) - float(w.t0) if float(w.half) > 0.0 else -1.0
	for k in (w.faces as Array).size() if not ranked or contact else 0:  # (till it faces its foe within a degree; the foe's men shift a little after)
		if float(w.t0) >= 0.0 and absf((w.faces[k] as Vector2).angle_to(b.facing)) < deg_to_rad(1.0):
			w.time = float(k + 1) * DT - float(w.t0)
			break
	if column > 0 and not placed:
		_run(s, [b], 30.0, tick)  # (the men walking up go on to their places)
		w.until = 42.0
		for m in b.members():
			w.stepping = int(w.stepping) + m.ranks.stepping()
			for i in m.ranks.size():
				if m.ranks.is_living(i):
					w.left = maxf(float(w.left), m.ranks.cur[i].distance_to(m.ranks.local[i]))
	print("  wheel (%s%s): back %.2f, reach %.2f, %d ranks, %.0f degrees in %.2f s, fastest turn %.3f rad/s, fastest rank %.2f u/s, a line all the way %s, column lead %.1f behind, farthest walk %.1f" % [
		"ranked" if ranked else "fighters", (", a column placed" if placed else ", a column far behind") if column > 0 else "", back, reach, n, rad_to_deg(float(w.angle)), w.time, w.rate,
		w.fastest, w.arr, w.behind, w.far])
	Rig._done(s)
	return w


## Sets the men of `foe` side by side 1.2 before the front of `b`, as it stands now. They do not fall.
static func _before_the_front(foe: WarSquad, b: WarBattalion) -> void:
	var men := foe.members()
	for k in men.size():
		men[k].health = 1.0e6
		men[k].ground_pos = b.lead() + b.facing * 1.2 + Vector2(-b.facing.y, b.facing.x) * (float(k) - float(men.size() - 1) * 0.5) * 0.42


## Open ground over `rect`, without a building: whoever walks to his place in a new front goes straight.
static func _open(s: Dictionary, rect: Rect2) -> void:
	(s.grid as WalkGrid).stamp(rect, false)
	var env: EnvironmentField = s.env
	for h: Structure in env.structures().duplicate():
		if rect.intersects(h.footprint):
			env.remove(h, false, false, false)
	env.reindex()


## Whether the block's own men stand in their places after a turn: its fighters, and its ranks (`all`: the ones a column brought as well, who come after them in the store).
static func _own_men_placed(b: WarBattalion, all: bool) -> bool:
	for m in b.members():
		if not m._turn_go.is_empty():
			return false
		for i in m.ranks.size() if all else WHEEL_RANKS:
			if m.ranks.is_living(i) and m.ranks.state[i] != WarRanks.State.IN_RANK:
				return false
	return true


## A column of `n` ranks, CrusadeDirector.COLUMN_FILES files a member of `b`, its lead COLUMN_BEHIND behind the block's rear and facing as the block does, falls in on the move as the director's _join
## does it: each member takes the files nearest its own place across (take_in), and its men walk from where they stand. How far behind the rear its lead stood and the farthest walk of a man.
static func _fall_in(s: Dictionary, b: WarBattalion, n: int) -> Dictionary:
	var back := 0.0
	for m in b.members():
		back = maxf(back, b.offset_of(m).y + m.depth_now())
	var rear := b.lead() - b.facing * back
	var files := CrusadeDirector.COLUMN_FILES * b.members().size()
	var col := Rig._squad(s, WarSquad.SIDE_HALCYON, [Rig._melee("H1", "crusader_footman", 0)], rear - b.facing * COLUMN_BEHIND, 8)
	col.facing = b.facing
	col.rank_layout = func(_s: WarSquad, count: int) -> Dictionary: return CrusadeDirector._column_layout(files, count)
	_give_ranks(s, col, n)
	var squads: Array[WarSquad] = []
	squads.append_array(b.members())
	squads.sort_custom(func(x: WarSquad, y: WarSquad) -> bool: return b.offset_of(x).x < b.offset_of(y).x)
	var take := []
	for m in squads:
		take.append(PackedInt32Array())
	var cf := maxi(col.ranks.files, 1)
	for i in col.ranks.size():
		var k := mini(col.ranks.file_of(i) * squads.size() / cf, squads.size() - 1)
		var list: PackedInt32Array = take[k]
		list.append(i)
		take[k] = list
	for k in squads.size():
		squads[k].take_in(col, take[k])
	(s.squads as Array).erase(col)
	var far := 0.0
	for m in squads:
		for i in m.ranks.size():
			if m.ranks.is_living(i):
				far = maxf(far, m.ranks.cur[i].distance_to(m.ranks.local[i]))
	return {"behind": (col.lead() - rear).length(), "far": far}



## A block that changes how it stands never moves a member faster than a man walks (Crusade War 4): marching off, the rear members stand where they are, formed, until their place on the trail
## has come to them, and none is ever moved back; at a foe the rear members march up beside the first. A place that jumped left its figures behind it, and carried the ranks drawn on it along.
static func _falls_in(t) -> void:
	var s := Rig._world()
	var b := _block(s, WarSquad.SIDE_HALCYON, Vector2(-26.0, -20.0))
	for m in b.members():
		m._ranks_started = 24  # (as deep as a host's squad: the second member's place in the column is far behind the line the block stood in)
	var foe := Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(8)], Vector2(6.0, -20.0), 9)
	foe.order(WarSquad.Order.HOLD, Vector2(6.0, -20.0))
	b.order(WarSquad.Order.HOLD, Vector2(-26.0, -20.0))
	_run(s, [b], 4.0)
	b.order(WarSquad.Order.MARCH, Vector2(4.0, -20.0))
	var march := WarPace.march_speed(b.members()[0].slowest_pace(), 1.0)
	var was := {}
	for m in b.members():
		was[m] = m.lead()
	var st := {"step": 0.0, "back": 0.0, "err": 0.0, "column": false, "line": false, "waited": 0.0, "face": b.facing}
	_run(s, [b], 130.0, func() -> void:
		var first := b.members()[0]
		var last := b.members()[b.members().size() - 1]
		if b.arrangement() == WarBattalion.COLUMN:
			st.column = true
		elif st.column:
			st.line = true
		if st.column and not st.line and (last.lead() as Vector2).distance_to(was[last]) < 0.001 and (first.lead() as Vector2).distance_to(was[first]) > 0.01:
			st.waited += DT
		var wheel := absf((st.face as Vector2).angle_to(b.facing)) / DT  # (a formed line that wheels to its foe swings its wings: that is not a place that jumped)
		st.face = b.facing
		for m in b.members():
			var to := m.lead()
			st.step = maxf(st.step, to.distance_to(was[m]) / DT - wheel * b.offset_of(m).length())
			if not st.line:
				st.back = maxf(st.back, (was[m] as Vector2).x - to.x)
				st.err = maxf(st.err, _member_error(m))
			was[m] = to)
	t.check(st.column and st.line, "the block goes to a column on the march and to a line at the foe")
	t.check(st.step <= march * 1.5, "no member's place ever moves faster than a figure may to catch it (1.5 x the march; fastest %.2f u/s, the march is %.2f)" % [st.step, march])
	t.check(st.back <= 0.01, "no member's place is ever moved back on the march (%.2f)" % st.back)
	t.check(st.waited > 5.0, "the last member stands while the first marches off (%.1f s)" % st.waited)
	t.check(st.err < 1.0, "every member keeps its slots through it (worst mean slot error %.2f)" % st.err)
	Rig._done(s)


## The ranks behind the figures of a line squad of the great host at level 7.
const DEEP_RANKS := 89


## A march that ends with no foe on a way shorter than the column is deep: the rear members' places are behind them when the lead stands, and nothing pulls the column on. They walk back to them by
## themselves, one after another where one stands in another's way, and nobody waits there for a foe or a new order.
static func _stops_short(t) -> void:
	var s := Rig._world()
	var b := _block(s, WarSquad.SIDE_HALCYON, Vector2(8.0, -20.0))
	for m in b.members():
		_give_ranks(s, m, DEEP_RANKS)
	b.order(WarSquad.Order.HOLD, Vector2(8.0, -20.0))
	_run(s, [b], 4.0)
	var goal := Vector2(23.0, -20.0)
	b.order(WarSquad.Order.MARCH, goal)
	var march := WarPace.march_speed(b.members()[0].slowest_pace(), 1.0)
	var last := b.members()[b.members().size() - 1]
	var st := {"step": 0.0, "stood": -1.0, "home": -1.0, "t": 0.0, "near": INF, "about": 0.0, "was": {}}
	for m in b.members():
		st.was[m] = m.lead()
	_run(s, [b], 90.0, func() -> void:
		st.t += DT
		var home := true
		for m in b.members():
			st.step = maxf(st.step, m.lead().distance_to(st.was[m]) / DT)
			st.was[m] = m.lead()
			home = home and m.lead().distance_to(b.trail_point(b.offset_of(m).y)) < 0.01 and _member_error(m) < 0.3
		if b.lead().distance_to(goal) > 0.05:
			return
		if st.stood < 0.0:
			st.stood = st.t
		if last.way().dot(last.facing) < -0.9:
			st.about += DT
		if home and st.home < 0.0:
			st.home = st.t
		if roundi(st.t / DT) % 10 == 0:
			st.near = minf(st.near, _nearest_of_two(b)))
	var deep := b.offset_of(last).y
	t.check(b.arrangement() == WarBattalion.COLUMN and deep > 35.0, "a level-7 block stops after 15 units still in its column, the last member's place %.1f behind the lead" % deep)
	var most := (deep - 15.0) / march + 10.0
	t.check(st.home >= 0.0 and st.home - st.stood <= most, "with no foe near every member and his figures stand in their places %.1f s after the lead (at most %.1f; -1: never)" % [st.home - st.stood if st.home >= 0.0 else -1.0, most])
	t.check(st.about > 20.0 and last.way() == last.facing, "the last member turns about for the walk back (%.1f s) and faces the front again in his place" % st.about)
	t.check(st.step <= march * 1.5, "and no place jumped to get there (fastest %.2f u/s, the march is %.2f)" % [st.step, march])
	t.check(st.near > 0.3, "nobody walks through another member's men on the way (nearest two %.2f; side by side they march 0.4 apart)" % st.near)
	Rig._done(s)


## The rear member's walk back to his place is cut short half way: by a new march, by a foe in front (the block forms its line), by his own rout. Nobody's place jumps, and everyone still in the block
## ends in his place of what the block is now.
static func _walk_back_cut_short(t, how: String) -> void:
	var s := Rig._world()
	var b := _block(s, WarSquad.SIDE_HALCYON, Vector2(-6.0, -20.0))
	for m in b.members():
		_give_ranks(s, m, DEEP_RANKS)
	b.order(WarSquad.Order.HOLD, Vector2(-6.0, -20.0))
	_run(s, [b], 4.0)
	b.order(WarSquad.Order.MARCH, Vector2(9.0, -20.0))
	var march := WarPace.march_speed(b.members()[0].slowest_pace(), 1.0)
	var all: Array[WarSquad] = b.members().duplicate()
	var last := all[all.size() - 1]
	var st := {"about": 0.0, "step": 0.0, "was": {}, "face": b.facing}
	var guard := 0
	while st.about < 3.0 and guard < 60:
		guard += 1
		_run(s, [b], 1.0, func() -> void:
			if last.way().dot(last.facing) < -0.9:
				st.about += DT)
	t.check(st.about >= 3.0, "%s: the last member is on his walk back when it is cut short" % how)
	for m in all:
		st.was[m] = m.lead()
	var foes: Array[Person] = []
	match how:
		"order":
			b.order(WarSquad.Order.MARCH, Vector2(20.0, -20.0))
		"foe":
			var foe: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(8)], Vector2(24.0, -20.0), 1)
			foe.order(WarSquad.Order.HOLD, Vector2(24.0, -20.0))
			foes = foe.members()
		"rout":
			last._broken = true
	_run(s, [b], 100.0, func() -> void:
		for p in foes:
			p.health = 1000.0
		var wheel := absf((st.face as Vector2).angle_to(b.facing)) / DT  # (a formed line that wheels to its foe swings its wings: that is no place that jumped)
		st.face = b.facing
		for m in all:
			var off := b.offset_of(m).length() if m.in_battalion() else 0.0
			st.step = maxf(st.step, m.lead().distance_to(st.was[m]) / DT - wheel * off)
			st.was[m] = m.lead())
	t.check(st.step <= march * 1.5, "%s: no place jumps when the walk back is cut short (fastest %.2f u/s, the march is %.2f)" % [how, st.step, march])
	t.check(b.arrangement() == (WarBattalion.ABREAST if how == "foe" else WarBattalion.COLUMN), "%s: the block stands as it should then" % how)
	t.check(last.in_battalion() != (how == "rout"), "%s: the last member %s the block" % [how, "has left" if how == "rout" else "is still in"])
	var worst := 0.0
	for m in b.members():
		var place := b.trail_point(b.offset_of(m).y) if b.arrangement() == WarBattalion.COLUMN else b.lead() + Vector2(-b.facing.y, b.facing.x) * b.offset_of(m).x - b.facing * b.offset_of(m).y
		worst = maxf(worst, m.lead().distance_to(place))
	t.check(worst < 0.01 and b.members().size() == (2 if how == "rout" else 3), "%s: the %d members of the block stand in their places of it at the end (worst %.2f)" % [how, b.members().size(), worst])
	Rig._done(s)


## `n` ranks behind the figures of `m`, as the director gives a host's squad.
static func _give_ranks(s: Dictionary, m: WarSquad, n: int) -> void:
	var r := WarRanks.new()
	r.setup(m.unit(), WarSquad.SIDE_HALCYON, WarUnits.design(m.unit()), m.started(), n, 1, 2.0)
	var layer := WarRankLayer.new()
	layer.setup(m, r, WarUnits.design(m.unit()), Color.WHITE)
	(s.world as Node).add_child(layer)
	m.attach_ranks(r, layer)
	m.reslot()


## How near the men (figures and ranks) of two different members of `b` stand.
static func _nearest_of_two(b: WarBattalion) -> float:
	var all: Array[PackedVector2Array] = []
	for m in b.members():
		var at := PackedVector2Array()
		for p in m.members():
			at.append(p.ground_pos)
		for i in m.ranks.size():
			at.append(m.rank_world(i))
		all.append(at)
	var best := INF
	for i in all.size():
		for j in range(i + 1, all.size()):
			for p in all[i]:
				for q in all[j]:
					best = minf(best, p.distance_squared_to(q))
	return sqrt(best)


## The mean distance of a member's living figures from their slots.
static func _member_error(m: WarSquad) -> float:
	var sum := 0.0
	var n := 0
	for p in m.members():
		var slot := m.slot_of(p)
		if slot != Vector2.INF:
			sum += p.ground_pos.distance_to(slot)
			n += 1
	return sum / float(maxi(n, 1))


## A member that routs, turns or is handed to a crew leaves; the rest close up centred; the last one alone is a plain squad that keeps the order.
static func _leaving(t) -> void:
	var s := Rig._world()
	var b := _block(s, WarSquad.SIDE_HALCYON, Vector2(-10.0, -20.0))
	b.order(WarSquad.Order.HOLD, Vector2(-10.0, -20.0))
	_run(s, [b], 10.0)
	var m: Array[WarSquad] = b.members().duplicate()
	var gap_before: float = b.offset_of(m[1]).x - b.offset_of(m[0]).x
	m[1]._broken = true  # a member routs (CW-L5)
	_run(s, [b], 0.2)
	t.check(not m[1].in_battalion() and b.members().size() == 2 and b.take_left().size() == 1, "a routed member leaves its block and is reported once")
	t.near(b.offset_of(m[0]).x + b.offset_of(m[2]).x, 0.0, 0.001, "the others close up, centred on the lead")
	t.near(b.offset_of(m[2]).x - b.offset_of(m[0]).x, gap_before, 0.001, "and they stand one width plus one gap apart now")
	t.check(b.take_left().is_empty(), "the list of those who left is cleared by the reading")
	b.release(m[2])  # handed to a crew, or turned: the same way out
	t.check(not m[0].in_battalion() and not m[2].in_battalion() and b.members().size() == 1, "the last member alone is a plain squad")
	t.check(b.alive() == m[0].alive() and b.lead().distance_to(m[0].lead()) < 0.001, "the block speaks for its last member as for a squad")
	b.order(WarSquad.Order.HOLD, Vector2(-8.0, -20.0))
	t.check(m[0].current_order == WarSquad.Order.HOLD and m[0].target == Vector2(-8.0, -20.0), "an order to the block reaches the squad that is left")
	b.release(m[0])
	t.check(b.take_left().size() == 1 and m[0].anchor.is_null(), "releasing a plain squad again does nothing")
	Rig._done(s)


## One banner for the block (the middle member's first slot abreast, the first member's in column); the members carry none.
static func _banner(t) -> void:
	var s := Rig._world()
	var b := _block(s, WarSquad.SIDE_HALCYON, Vector2(-10.0, -20.0))
	var carrier := b.banner_carrier()
	t.check(carrier != null and b.members()[1].members().has(carrier), "abreast, the banner stands on the middle member's first slot")
	var none := true
	for m in b.members():
		none = none and m.banner_carrier() == null
	t.check(none, "the members of a block draw no banner of their own")
	b.order(WarSquad.Order.MARCH, Vector2(10.0, -20.0))
	_run(s, [b], 6.0)
	var lead_carrier := b.banner_carrier()
	t.check(b.arrangement() == WarBattalion.COLUMN and lead_carrier != null and b.members()[0].members().has(lead_carrier), "in column, the banner leads the column")
	var released: WarSquad = b.members()[2]
	b.release(released)
	t.check(released.banner_carrier() != null, "a squad that left its block carries its own banner again")
	Rig._done(s)


## The digest of a lone squad's march-and-hold over 30 s (positions rounded to 1/100) over the lone squad and its foe only; `with_block` also stands a battalion elsewhere on the strip
## and steps it every frame, so its hooks run in the same tree while the lone squad is held by none.
static func lone_digest(with_block := false) -> int:
	var s := Rig._world()
	var sq: WarSquad = Rig._squad(s, WarSquad.SIDE_HALCYON, [Rig._melee("H1", "crusader_footman", 10)], Vector2(-24.0, -20.0))
	var foe: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(8)], Vector2(-2.0, -20.0), 1)
	foe.order(WarSquad.Order.HOLD, Vector2(-2.0, -20.0))
	sq.order(WarSquad.Order.MARCH, Vector2(-6.0, -20.0))
	var block: WarBattalion = null
	if with_block:
		block = _block(s, WarSquad.SIDE_HALCYON, Vector2(26.0, -22.0), 9, 2, "H1")
		block.order(WarSquad.Order.HOLD, Vector2(26.0, -22.0))
	var blocks: Array = [block] if block != null else []
	_run(s, blocks, 30.0)
	var h := 17
	var seen: Array[Person] = []
	seen.append_array(sq.members())
	seen.append_array(foe.members())
	for p: Person in seen:
		h = (h * 31 + roundi(p.ground_pos.x * 100.0)) % 1000003
		h = (h * 31 + roundi(p.ground_pos.y * 100.0)) % 1000003
	Rig._done(s)
	return h


## A squad no battalion holds is untouched by one: the same march and hold, with and without a block stepping on the strip.
static func _lone_squad(t) -> void:
	var plain := lone_digest()
	var with_hooks := lone_digest(true)
	t.check(plain == lone_digest(), "the lone squad's run is deterministic (%d)" % plain)
	t.check(with_hooks == plain, "a lone squad marches and fights the same with a battalion stepping beside it as without one (%d against %d)" % [with_hooks, plain])


## The director: Aldermere's wave 0 is two blocks, the crossbows one, the spears one; the road, the start and the stagger belong to a block.
static func _director(t) -> void:
	var s := Dir._world(1, [1, 1, 0, 0, 0], CrusadeMuster.make("aldermere", 198, 0))
	var d: CrusadeDirector = s.d
	var kinds := []
	var solos := []
	for b in d.battalions:
		var first: WarSquad = b.members()[0]
		(solos if b.solo else kinds).append("%s%d" % [d._role[first], b.members().size()])
	t.check(kinds == ["line3", "line3", "line2", "hold2", "shoot2"], "Aldermere: three footman blocks, one of pikes, one of crossbows, and none of ours (%s)" % str(kinds))
	t.check(solos == ["vanguard1", "flank1", "column1", "column1", "column1"], "CW4 A4: the later waves' plain squads and the columns of ranks come on as columns of one squad (%s)" % str(solos))
	var foot: WarBattalion = d.battalions[0]
	t.check(d._routes.has(foot) and not d._routes.has(foot.members()[0]) and not d._routes.has(foot.members()[1]), "a block has one road, under the block")
	t.check(d.block_of(foot.members()[1]) == foot and d.block_of(d.ours[d.ours.size() - 1]) == null, "block_of names the block of a member, null for a plain squad")
	var plain := 0
	for sq in d.halcyon:
		if d.block_of(sq) == null and d._role[sq] == "line":
			plain += 1
	t.check(plain == 0, "every line footman squad is in a block")
	t.check(foot.members()[0].lead().distance_to(foot.members()[1].lead()) < 6.0, "the members stand together in the camp (%.1f apart)" % foot.members()[0].lead().distance_to(foot.members()[1].lead()))
	_run_dir(s, 1.0)
	t.check(d._routes[foot].live and d._go_at.has(d.battalions[1]) and absf(float(d._go_at[d.battalions[1]]) - CrusadeDirector.BATTALION_STAGGER - d.elapsed) < 1.5,
		"the first block set out and the second leaves BATTALION_STAGGER after it")
	# A member turned by Dominion leaves its block and the others close up.
	var victim: WarSquad = foot.members()[1]
	var n_before := d.battalions[0].members().size()
	d._turn(victim)
	t.check(d.block_of(victim) == null and foot.members().size() == n_before - 1 and d.ours.has(victim), "a squad turned to our side leaves its block")
	t.check(not d._routes.has(victim), "and walks no road of Halcyon's")
	# A routed member keeps the road its block walked.
	var other: WarSquad = foot.members()[0]
	other._broken = true
	_run_dir(s, 0.5)
	t.check(not other.in_battalion() and d._routes.has(other), "a routed member keeps a road of its own, from where it stands")
	Dir._done(s)
	# A footman squad that gives figures to the ram's crew leaves its block.
	var s2 := Dir._world(1, [1, 1, 0, 0, 0], CrusadeMuster.make("aldermere", 198, 0))
	var d2: CrusadeDirector = s2.d
	var crew_block: WarBattalion = d2.battalions[0]
	d2.ram.ground_pos = crew_block.members()[1].centre()
	var got := d2._new_crew()
	var donor: WarSquad = null
	for sq in d2.halcyon:
		if String(d2._role[sq]) == "line" and sq.started() > sq.alive():
			donor = sq
	t.check(got.size() > 0 and donor != null and d2.block_of(donor) == null, "the squad that gave the ram its crew left its block (%d figures)" % got.size())
	Dir._done(s2)


static func _run_dir(s: Dictionary, seconds: float, each := Callable()) -> void:
	Dir._run(s, seconds, each)


## The first block crosses the ford: no figure stands in the stream outside the ford, and the whole column is past x -6 about one column's length after its first figure.
static func _ford(t) -> void:
	var s := Dir._world(2, [1, 1, 0, 0, 0], CrusadeMuster.make("aldermere", 198, 0))
	var d: CrusadeDirector = s.d
	var b: WarBattalion = d.battalions[0]
	var ford := d.field.ford()
	var st := {"first": -1.0, "all": -1.0, "caught": 0}
	_run_dir(s, 150.0, func() -> void:
		var past := 0
		var total := 0
		for m in b.members():
			for p in m.members():
				total += 1
				var x := p.ground_pos.x
				if x > -6.0:
					past += 1
				if x > WarField.STREAM_X + 0.2 and x < WarField.STREAM_X + WarField.STREAM_W - 0.2 and (p.ground_pos.y < ford.position.y - 0.3 or p.ground_pos.y > ford.end.y + 0.3):
					st.caught += 1
		if past > 0 and st.first < 0.0:
			st.first = d.elapsed
		if total > 0 and past == total and st.all < 0.0:
			st.all = d.elapsed)
	var first_past: float = st.first
	var all_past: float = st.all
	var caught: int = st.caught
	var speed := DummyEnemy.WALK_SPEED * 1.0 * CrusadeDirector.WAVE_PACE * 1.25 * WarSquad.MARCH_STEP
	var depth: float = 0.0
	for m in b.members():
		depth += WarFormation.extent_ranked("H1", WarFormation.Shape.COLUMN, m.started(), m.started_ranks(), true).y + 1.0  # (the ranks stand between one squad's fighters and the next squad's)
	t.check(first_past > 0.0 and all_past > 0.0, "the block crosses the ford (first %.0f s, all %.0f s)" % [first_past, all_past])
	t.check(all_past - first_past <= depth / (speed * 0.6) * 1.1 + 5.0, "the whole column is past in about its own length of time (%.0f s for %.1f units)" % [all_past - first_past, depth])
	t.check(caught == 0, "no figure of the column is caught on the stream's banks (%d samples)" % caught)
	Dir._done(s)


## The teardown breaks the squads' Callables (no cycle keeps them alive), and a second teardown is harmless.
static func _teardown(t) -> void:
	var s := Dir._world(1, [1, 1, 0, 0, 0], CrusadeMuster.make("aldermere", 198, 0))
	var d: CrusadeDirector = s.d
	var squads: Array[WarSquad] = []
	var grouped := 0
	for b in d.battalions:
		squads.append_array(b.members())
		grouped += 0 if b.solo else b.members().size()
	var pinned := true
	for sq in squads:
		pinned = pinned and sq.in_battalion()
	t.check(grouped == 12 and pinned, "twelve squads are pinned in five blocks (and the columns of one squad in theirs)")
	d.teardown()
	var free := true
	for sq in squads:
		free = free and not sq.in_battalion() and sq.face_with.is_null() and sq.shape_from.is_null()
	t.check(free and d.battalions.is_empty(), "teardown dissolves every block")
	d.teardown()
	Dir._done(s)


## `sq` with `n` ranks of its own behind its figures.
static func _ranked(sq: WarSquad, n: int, files: int) -> WarRankLayer:
	var r := WarRanks.new()
	r.setup(sq.unit(), sq.side, "crusader_footman", sq.started(), n, files, 2.0)
	var layer := WarRankLayer.new()
	layer.setup(sq, r, "crusader_footman", Color.WHITE)
	sq.attach_ranks(r, layer)
	return layer


## The fastest any rank of `squads` has gone since the last look, into `log.most` (units a second).
static func _paced(squads: Array, log: Dictionary) -> void:
	for sq: WarSquad in squads:
		var id := sq.get_instance_id()
		var before: PackedVector2Array = log.get(id, PackedVector2Array())
		var now := PackedVector2Array()
		for i in sq.ranks.size():
			now.append(sq.rank_world(i))
			if i < before.size():
				log.most = maxf(float(log.most), now[i].distance_to(before[i]) / DT)
		log[id] = now


## Battle Line Task 2b: a block in column meets FORM_RANGE while its trail is still bent round a corner. It marches on until it lies on one straight stretch and only then forms its line, unless a foe
## stands within FORM_NOW of one of its men (`close`): then it forms at once. Either way no rank goes faster than a run to his place.
static func _forms_straight(t, close: bool) -> void:
	var s := Rig._world()
	var b := _block(s, WarSquad.SIDE_HALCYON, Vector2(-28.0, -20.0))
	var layers: Array[WarRankLayer] = []
	for m in b.members():
		layers.append(_ranked(m, 30, 3))
	var squads := b.members().duplicate()
	b.order(WarSquad.Order.MARCH, Vector2(-6.0, -20.0))
	_run(s, [b], 45.0)
	b.order(WarSquad.Order.MARCH, Vector2(-6.0, 20.0))
	_run(s, [b], 1.5)
	var bent := b.arrangement() == WarBattalion.COLUMN and b.straight_back() < b._length
	var foe: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(3)], b.lead() + (Vector2(0.0, 6.0) if close else Vector2(12.0, 0.0)), 9)
	foe.order(WarSquad.Order.HOLD, foe.lead())
	var log := {"most": 0.0}
	var st := {"formed": -1.0, "straight": 0.0}
	_run(s, [b], 1.5 if close else 60.0, func() -> void:
		_paced(squads, log)
		if not close:
			foe.snap(b.lead() + Vector2(12.0, 0.0), Vector2.LEFT)  # (it keeps abreast of the front: always within FORM_RANGE, never within FORM_NOW)
		if st.formed < 0.0 and b.arrangement() == WarBattalion.ABREAST:
			st.formed = float(Person.frame_no) * DT
			st.straight = b.straight_back())
	t.check(bent and b._length > 8.0, "the deep column is bent round the corner when the foe comes near (%s, %.1f long)" % [str(bent), b._length])
	if close:
		t.check(st.formed >= 0.0 and float(st.straight) < b._length, "a foe within %.0f: it forms at once, bent as it is (%.1f straight)" % [WarBattalion.FORM_NOW, float(st.straight)])
	else:
		t.check(st.formed >= 0.0 and float(st.straight) >= b._length - 0.1, "a foe within FORM_RANGE only: it forms once it lies on one straight stretch (%.1f straight, %.1f long)" % [float(st.straight), b._length])
	t.check(float(log.most) <= 3.8, "and no rank goes faster than a run to his place (%s, fastest %.2f)" % ["foe close" if close else "foe far", float(log.most)])
	for l in layers:
		l.free()
	b.dissolve()
	Rig._done(s)


## A foe beside the tail of a bent column, far from its head: within FORM_NOW of a man there it forms at once; further than that from every man it marches on in column.
static func _foe_by_the_tail(t, off: float) -> void:
	var s := Rig._world()
	var b := _block(s, WarSquad.SIDE_HALCYON, Vector2(-28.0, -20.0))
	var layers: Array[WarRankLayer] = []
	for m in b.members():
		layers.append(_ranked(m, 75 if m == b.members()[2] else 30, 3))  # (the last member is deep: its tail is far from its own figures)
	b.order(WarSquad.Order.MARCH, Vector2(-6.0, -20.0))
	_run(s, [b], 45.0)
	b.order(WarSquad.Order.MARCH, Vector2(-6.0, 20.0))
	_run(s, [b], 1.5)
	var men := PackedVector2Array()
	for m in b.members():
		for p in m.members():
			men.append(p.ground_pos)
		for i in m.ranks.size():
			men.append(m.rank_world(i))
	var tail := Vector2.INF
	for g in men:
		if g.x < tail.x:
			tail = g
	var side := -INF  # the men's side nearest the foe, along the tail
	for g in men:
		if g.x < tail.x + 10.0:
			side = maxf(side, g.y)
	var at := Vector2(b.members()[2].centre().x - 12.0, side + off)  # (within FORM_RANGE of the last member's middle, past the circle its figures cover)
	var foe: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(1)], at, 9)
	foe.order(WarSquad.Order.HOLD, at)
	foe.snap(at, Vector2.UP)
	var man: Person = foe.members()[0]
	var near := INF
	for g in men:
		near = minf(near, g.distance_to(man.ground_pos))
	var head := man.ground_pos.distance_to(b.lead())
	var bent := b.arrangement() == WarBattalion.COLUMN and b.straight_back() < b._length
	var seen := INF  # from the nearest member's middle: past what its figures alone cover
	for m in b.members():
		seen = minf(seen, m.centre().distance_to(man.ground_pos) - m._spread())
	t.check(seen > WarBattalion.FORM_NOW, "it stands beyond FORM_NOW of the figures' own circle of every member (%.1f past it)" % seen)
	_run(s, [b], 1.0, func() -> void: foe.snap(at, Vector2.UP))
	var close := off < WarBattalion.FORM_NOW
	t.check(bent and head > 12.0 and (near <= WarBattalion.FORM_NOW) == close, "a foe beside the tail of a bent column, %.1f from its head, %.1f from its nearest man" % [head, near])
	if close:
		t.check(b.arrangement() == WarBattalion.ABREAST, "the column forms at once for a foe beside its tail")
	else:
		t.check(b.arrangement() == WarBattalion.COLUMN and b.members().any(func(m: WarSquad) -> bool: return m.formed()), "a foe %.1f from every man does not make it form, though it is within FORM_RANGE" % near)
	for l in layers:
		l.free()
	b.dissolve()
	Rig._done(s)


## Battle Line Task 2b, fix round 2: a deep column bent half way round a corner is made to form by a foe within FORM_NOW, then loses its middle member: the others close up. Held to a run as in a battle.
static func _forced_forming_deep(t) -> void:
	var s := Rig._world()
	var b := _block(s, WarSquad.SIDE_HALCYON, Vector2(-28.0, -20.0))
	var layers: Array[WarRankLayer] = []
	for m in b.members():
		layers.append(_ranked(m, 30, 3))
		m.ranks.run_max = CrusadeDirector.RANK_RUN
	var squads := b.members().duplicate()
	var tick := func() -> void:
		for l in layers:
			l.tick(DT)
	b.order(WarSquad.Order.MARCH, Vector2(-6.0, -20.0))
	_run(s, [b], 45.0, tick)
	b.order(WarSquad.Order.MARCH, Vector2(-6.0, 20.0))
	_run(s, [b], 14.0, tick)
	var bent := b.arrangement() == WarBattalion.COLUMN and b.straight_back() < b._length
	var foe: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(3)], b.lead() + Vector2(0.0, 6.0), 9)
	foe.order(WarSquad.Order.HOLD, foe.lead())
	var log := {"most": 0.0}
	var st := {"formed": false}
	var watch := func() -> void:
		tick.call()
		_paced(squads, log)
		st.formed = st.formed or b.arrangement() == WarBattalion.ABREAST
	_run(s, [b], 6.0, watch)
	t.check(bent and st.formed, "a deep column half round the corner is made to form by a foe")
	t.check(float(log.most) <= 3.8, "and no rank goes faster than a run to his place (%.2f)" % float(log.most))
	log.most = 0.0
	b.release(squads[1])
	_run(s, [b], 6.0, watch)
	t.check(float(log.most) <= 3.8, "a member gone, the others close up no faster than a run (%.2f)" % float(log.most))
	for l in layers:
		l.free()
	b.dissolve()
	Rig._done(s)


## Battle Line Task 2b, fix round 2: a column of ranks on the march is sent back to a point it has passed (its block's rear lies behind its head): the lead walks back over its own trail, which folds
## under the rows. No rank goes faster than a run for it.
static func _column_turns_back(t) -> void:
	var s := Rig._world()
	var sq: WarSquad = Rig._squad(s, WarSquad.SIDE_HALCYON, [Rig._melee("H1", "crusader_footman", 9)], Vector2(-28.0, -20.0))
	sq.rank_layout = _seven_files
	var layer := _ranked(sq, 140, 7)
	sq.ranks.run_max = CrusadeDirector.RANK_RUN
	var b := WarBattalion.make_solo(sq)
	for p in sq.members():
		p.pace = p.pace * CrusadeDirector.WAVE_PACE * 1.25
	var tick := func() -> void: layer.tick(DT)
	b.order(WarSquad.Order.MARCH, Vector2(-8.0, -20.0))
	_run(s, [b], 24.0, tick)
	b.order(WarSquad.Order.MARCH, Vector2(-13.0, -20.3))
	var log := {"most": 0.0}
	var lead := b.lead()
	_run(s, [b], 8.0, func() -> void:
		tick.call()
		_paced([sq], log))
	t.check(b.lead().x < lead.x - 3.0, "the column's lead walks back over its own trail (%.1f back)" % (lead.x - b.lead().x))
	t.check(float(log.most) <= 3.8, "and no rank goes faster than a run for it (%.2f)" % float(log.most))
	layer.free()
	b.dissolve()
	Rig._done(s)


## The ranks of a body of the later waves on the road: seven files, 0.6 apart.
static func _seven_files(_sq: WarSquad, n: int) -> Dictionary:
	var offs: Array[Vector2] = []
	for j in n:
		offs.append(Vector2(float(j % 7 - 3) * 0.6, 3.0 + float(j / 7) * 0.6))
	return {"files": 7, "offs": offs}


## A deep column of seven files rounds a sharp corner: the outer file does not go faster than a run.
static func _column_round_a_corner(t) -> void:
	var s := Rig._world()
	var sq: WarSquad = Rig._squad(s, WarSquad.SIDE_HALCYON, [Rig._melee("H1", "crusader_footman", 9)], Vector2(-28.0, -20.0))
	sq.rank_layout = _seven_files
	var layer := _ranked(sq, 140, 7)
	var b := WarBattalion.make_solo(sq)
	for p in sq.members():
		p.pace = p.pace * CrusadeDirector.WAVE_PACE * 1.25  # (a column of the waves on the road: its lead goes as fast as theirs does)
	b.order(WarSquad.Order.MARCH, Vector2(-14.0, -20.0))
	_run(s, [b], 24.0)
	b.order(WarSquad.Order.MARCH, Vector2(-9.0, -6.0))
	var log := {"most": 0.0}
	_run(s, [b], 24.0, func() -> void: _paced([sq], log))
	t.check(float(log.most) <= 3.8, "round a sharp corner no rank of a wide column goes faster than a run (fastest %.2f)" % float(log.most))
	layer.free()
	b.dissolve()
	Rig._done(s)


## A deep line turned along the field's edge keeps its ranks on the field.
static func _ranks_at_the_edge(t) -> void:
	var s := Rig._world()
	var at := Vector2(10.0, WarField.MAP.end.y - 8.0)
	var sq: WarSquad = Rig._squad(s, WarSquad.SIDE_HALCYON, [Rig._melee("H1", "crusader_footman", 9)], at)
	var layer := _ranked(sq, 36, 3)
	sq.ranks.field_rect = WarField.MAP
	sq.snap(at, Vector2.UP)
	var out := 0
	var behind := 0.0
	for i in sq.ranks.size():
		var g := sq.rank_world(i)
		out += 0 if WarField.MAP.has_point(g) else 1
		behind = maxf(behind, g.y - at.y)
	t.check(behind > 7.0 and out == 0, "ranks that would stand past the edge stand at it (%d out, the back %.1f behind)" % [out, behind])
	layer.free()
	Rig._done(s)
