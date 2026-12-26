extends RefCounted
## WarFormation and the squads' ranks (Crusade War polish round, lane F): the slot grids by unit and shape, a column on the march, a line facing the foe
## as it nears, the front rank fighting while the ranks behind hold, the rear ranks stepping up after losses, a broken squad scattering, the walk
## cycle's stagger, the banner at the front and the dust behind. Headless, on the same free strip as test_war_squad.

const SQ := preload("res://tests/test_war_squad.gd")


static func run(t) -> void:
	_grids(t)
	_wide(t)
	_stagger(t)
	_column_and_line(t)
	_front_rank_fights(t)
	_dressing(t)
	_rout(t)
	_banner_and_dust(t)
	_marks_and_veterans(t)


## A company's grid: rows of `files` at a block's gaps, each filled from the middle outward; and two squads in one grid (the spears behind the veterans).
static func _wide(t) -> void:
	var s := WarFormation.wide_slots(39, 13)
	var rows := {}
	var wide := 0.0
	for v in s:
		var r := roundi(v.y / WarFormation.BLOCK_GAP_Y)
		rows[r] = int(rows.get(r, 0)) + 1
		wide = maxf(wide, absf(v.x))
	t.check(s.size() == 39 and rows == {0: 13, 1: 13, 2: 13}, "39 men in 13 files stand three rows of 13 (%s)" % str(rows))
	t.near(wide, 2.7, 0.001, "13 files are 2.7 to each side")
	t.check(s[0].is_zero_approx(), "the first place is the middle of the front row (%s)" % s[0])
	# nine fighters first, then thirty of the ranks: one grid
	var seen := {}
	var front := 0
	for v in s:
		seen[Vector2i((v * 100.0).round())] = true
		front += 1 if v.y < 0.01 else 0
	t.check(seen.size() == 39 and front == 13, "no two men share a place and the front row is whole (%d places, %d in front)" % [seen.size(), front])
	var middle := 0.0
	for k in 9:
		middle = maxf(middle, absf(s[k].x))
	t.check(middle < 2.0 and s[8].y == 0.0, "nine fighters stand in the middle of the front row (%.2f at most)" % middle)
	# eight veterans and the spears behind them in twelve files
	var vets := WarFormation.wide_slots(8, 12)
	var spears := WarFormation.wide_slots(28, 12, 8)
	var all := {}
	for v in vets:
		all[Vector2i((v * 100.0).round())] = true
	for v in spears:
		all[Vector2i((v * 100.0).round())] = true
	var first := 0
	for v in spears:
		first += 1 if v.y < 0.01 else 0
	t.check(all.size() == 36 and first == 4, "eight veterans and 28 spears fill one grid of 12 files: four spears stand at the ends of the veterans' row (%d places, %d)" % [all.size(), first])
	t.check(WarFormation.wide_slots(0, 5).is_empty() and WarFormation.wide_slots(2, 0).size() == 2, "nobody has no places, and no files count as one")


## The grids: counts, uniqueness, front rank first, the depth by unit, the column's width, the wedge's rows.
static func _grids(t) -> void:
	var counts_ok := true
	var unique_ok := true
	var front_first := true
	for unit: String in WarFormation.STYLES.keys():
		for shape in [WarFormation.Shape.LINE, WarFormation.Shape.COLUMN, WarFormation.Shape.WEDGE]:
			for n in [1, 4, 9, 10, 12, 15]:
				var s := WarFormation.slots(unit, shape, n)
				counts_ok = counts_ok and s.size() == n
				var seen := {}
				var last_y := -1.0
				for v in s:
					unique_ok = unique_ok and not seen.has(Vector2i((v * 100.0).round()))
					seen[Vector2i((v * 100.0).round())] = true
					front_first = front_first and v.y >= last_y - 0.0001
					last_y = v.y
	t.check(counts_ok, "every style and shape gives exactly n slots")
	t.check(unique_ok, "no two slots of a grid are on the same spot")
	t.check(front_first, "slots run front rank first")
	t.check(WarFormation.ranks_of("H1", 12) == 3 and WarFormation.ranks_of("H2", 12) == 4, "footmen stand three ranks, pikes four: the pikes are deep")
	t.check(float(WarFormation.style("H3").gap_x) > float(WarFormation.style("H1").gap_x) * 1.3, "crossbows stand looser than footmen")
	t.check(WarFormation.ranks_of("F1", 10) == 2, "our spears are a two-rank shieldwall")
	var line := WarFormation.slots("H1", WarFormation.Shape.LINE, 12)
	var width := 0.0
	var depth := 0.0
	for v in line:
		width = maxf(width, absf(v.x))
		depth = maxf(depth, v.y)
	t.check(width * 2.0 > depth, "a line is wider than it is deep (%.2f across, %.2f deep)" % [width * 2.0, depth])
	var col := WarFormation.slots("H1", WarFormation.Shape.COLUMN, 12)
	var cw := 0.0
	var cd := 0.0
	for v in col:
		cw = maxf(cw, absf(v.x))
		cd = maxf(cd, v.y)
	t.check(cd > cw * 2.0 and cw * 2.0 < width * 2.0, "a column is deeper than it is wide and narrower than the line (%.2f across, %.2f deep)" % [cw * 2.0, cd])
	var wedge := WarFormation.slots("H4", WarFormation.Shape.WEDGE, 6)
	t.check(wedge.size() == 6 and is_equal_approx(wedge[0].x, 0.0) and wedge[0].y == 0.0 and wedge[1].y == wedge[2].y and wedge[1].y > 0.0
		and wedge[3].y > wedge[1].y and wedge[5].y == wedge[3].y, "the knights' wedge: one at the point, then two, then three")
	t.check(WarFormation.shape_for("H4", true) == WarFormation.Shape.WEDGE and WarFormation.shape_for("H1", true) == WarFormation.Shape.COLUMN
		and WarFormation.shape_for("H1", false) == WarFormation.Shape.LINE, "knights are a wedge in column or line; footmen a column or a line")
	var centre_out := WarFormation.slots("H1", WarFormation.Shape.LINE, 9)
	t.check(is_equal_approx(centre_out[0].x, 0.0), "a rank fills from its middle")
	t.check(WarFormation.rank_of("H1", WarFormation.Shape.LINE, 12, 0) == 0 and WarFormation.rank_of("H1", WarFormation.Shape.LINE, 12, 11) == 2, "rank_of: the front is 0, the last of twelve is in the third")


## The walk cycle: each rank steps a little after the one before, each file a little after its neighbour, and the figures are made with it.
static func _stagger(t) -> void:
	t.check(WarFormation.stagger("H1", WarFormation.Shape.LINE, 12, 4) > WarFormation.stagger("H1", WarFormation.Shape.LINE, 12, 0), "a rear rank's walk clock is ahead of the front's")
	var files := {}
	for k in 4:
		files[snappedf(WarFormation.stagger("H1", WarFormation.Shape.LINE, 12, k), 0.001)] = true
	t.check(files.size() == 4, "the four of a rank each have their own stagger")
	var s := SQ._world()
	var sq := SQ._squad(s, WarSquad.SIDE_HALCYON, [SQ._melee("H1", "crusader_footman", 12)], Vector2(-20.0, -20.0))
	var phases := {}
	for p in sq.members():
		phases[snappedf(p._anim, 0.001)] = true
	t.check(phases.size() >= 8, "the squad's figures start their walk at spread phases (%d distinct)" % phases.size())
	SQ._done(s)


## A squad marching in the open is a column keeping its slots; near a foe it wheels into a line facing him.
static func _column_and_line(t) -> void:
	var s := SQ._world()
	var sq := SQ._squad(s, WarSquad.SIDE_HALCYON, [SQ._melee("H1", "crusader_footman", 12)], Vector2(-24.0, -20.0))
	sq.order(WarSquad.Order.MARCH, Vector2(20.0, -20.0))
	SQ._run(s, 16.0)
	t.check(sq.shape() == WarFormation.Shape.COLUMN and not sq.formed(), "a squad on the march in the open is in column")
	var mean := 0.0
	var across := Vector2(-sq.facing.y, sq.facing.x)
	var lo := INF
	var hi := -INF
	for p in sq.members():
		mean += p.ground_pos.distance_to(sq.slot_of(p))
		lo = minf(lo, (p.ground_pos - sq.centre()).dot(across))
		hi = maxf(hi, (p.ground_pos - sq.centre()).dot(across))
	mean /= float(sq.alive())
	t.check(mean < 0.8, "the figures keep their slots while moving, no blob drift (mean %.2f off)" % mean)  # (CW3 Task 1: a figure catches up at 1.15x his lead, not at a sprint, so the ranks are a little looser than under CW2: 0.6 then)
	t.check(hi - lo < 3.6, "a column is narrow: %.1f across for twelve" % (hi - lo))
	# A foe squad ahead: the column forms a line facing it.
	var foe := SQ._squad(s, WarSquad.SIDE_OURS, [SQ._spear(10)], Vector2(sq.centre().x + 13.0, -20.0), 1)
	foe.order(WarSquad.Order.HOLD, foe.lead())
	SQ._run(s, 6.0)
	t.check(sq.formed() and sq.shape() == WarFormation.Shape.LINE, "a foe within %.0f units: the column forms a line" % WarSquad.FORM_RANGE)
	var to_foe := (foe.centre() - sq.centre()).normalized()
	t.check(sq.facing.dot(to_foe) > 0.9, "and it faces him (dot %.2f)" % sq.facing.dot(to_foe))
	var ranks := {}
	for p in sq.members():
		ranks[sq.rank_of(p)] = int(ranks.get(sq.rank_of(p), 0)) + 1
	t.check(ranks.size() == 3 and not ranks.has(-1), "the footmen of the line stand in three ranks (%s)" % [ranks])
	SQ._done(s)
	# A wedge unit is a wedge in both.
	var s2 := SQ._world()
	var kn := SQ._squad(s2, WarSquad.SIDE_HALCYON, [SQ._melee("H4", "holy_knight", 6)], Vector2(-26.0, -20.0))
	kn.order(WarSquad.Order.MARCH, Vector2(8.0, -20.0))
	SQ._run(s2, 3.0)
	t.check(kn.shape() == WarFormation.Shape.WEDGE, "the knights march as a wedge")
	SQ._done(s2)


## In contact the front rank fights while the ranks behind hold their slots.
static func _front_rank_fights(t) -> void:
	var s := SQ._world()
	var a := SQ._squad(s, WarSquad.SIDE_HALCYON, [SQ._melee("H1", "crusader_footman", 12)], Vector2(-14.0, -20.0), 0)
	var b := SQ._squad(s, WarSquad.SIDE_OURS, [SQ._melee("F4", "shield_veteran", 12)], Vector2(-9.5, -20.0), 1)
	a.order(WarSquad.Order.HOLD, Vector2(-14.0, -20.0))
	b.order(WarSquad.Order.HOLD, Vector2(-9.5, -20.0))
	for p in a.members():
		p.health = 400.0  # nobody falls in this test: the ranks are the thing watched
	for p in b.members():
		p.health = 400.0
	var st := {"front_fought": 0, "rear_fought": 0, "samples": 0}
	var probe := func() -> void:
		st.samples += 1
		if st.samples < 80:
			return
		for p in a.members():
			var r := a.rank_of(p)
			if p.mind == Person.Mind.FIGHT:
				if r == 0:
					st.front_fought += 1
				elif r >= 2:
					st.rear_fought += 1
	SQ._run(s, 14.0, probe)
	t.check(st.front_fought > 0, "the front rank fights")
	t.check(st.rear_fought * 4 < st.front_fought + 1, "the third rank holds its slot unless a foe is at its blade (%d rear vs %d front samples)" % [st.rear_fought, st.front_fought])
	SQ._done(s)


## Slots dress after losses: the rear ranks step up and fill the front.
static func _dressing(t) -> void:
	var s := SQ._world()
	var sq := SQ._squad(s, WarSquad.SIDE_HALCYON, [SQ._melee("H1", "crusader_footman", 12)], Vector2(-14.0, -20.0))
	sq.order(WarSquad.Order.HOLD, Vector2(-14.0, -20.0))
	SQ._run(s, 2.0)
	var front: Array[Person] = []
	for p in sq.members():
		if sq.rank_of(p) == 0:
			front.append(p)
	t.check(front.size() == 4, "twelve footmen: four in the front rank (%d)" % front.size())
	for i in 3:
		front[i].die(&"test")
	SQ._run(s, 4.0)
	var again := 0
	var rear_left := 0
	for p in sq.members():
		if sq.rank_of(p) == 0:
			again += 1
		if sq.rank_of(p) == 2:
			rear_left += 1
	t.check(sq.alive() == 9 and again == 4, "three fall from the front rank and four stand there again (%d alive, %d in front)" % [sq.alive(), again])
	t.check(rear_left == 1 or rear_left == 0 and again == 4, "the hole is filled from the rear: the third rank thins (%d left)" % rear_left)
	var far := 0.0
	for p in sq.members():
		far = maxf(far, p.ground_pos.distance_to(sq.slot_of(p)))
	t.check(far < 1.5, "and everyone has stepped up into his slot (worst %.2f off)" % far)
	SQ._done(s)


## A squad with half its figures running breaks formation and scatters; it forms again, under its old order, when they rally.
static func _rout(t) -> void:
	var s := SQ._world()
	var sq := SQ._squad(s, WarSquad.SIDE_OURS, [SQ._spear(10)], Vector2(15.0, -20.0))
	sq.order(WarSquad.Order.HOLD, Vector2(15.0, -20.0))
	sq.rout_to = Vector2(25.0, -20.0)
	SQ._run(s, 1.0)
	var members := sq.members()
	for i in 6:
		members[i].panic(members[i].ground_pos + Vector2(-1.0, 1.0), 6.0, &"test")
	SQ._run(s, 1.0)
	t.check(sq.broken() and sq.current_order == WarSquad.Order.ROUT, "six of ten running: the squad breaks")
	SQ._run(s, 6.0)
	var spread := 0.0
	var gone := 0
	for p in sq.members():
		spread = maxf(spread, p.ground_pos.distance_to(sq.centre()))
		if p.ground_pos.x > 19.0:
			gone += 1
	t.check(gone >= 6, "the broken run for home (%d of %d past x 19)" % [gone, sq.alive()])
	t.check(spread > 2.5, "and scatter, not in ranks (spread %.1f)" % spread)
	t.check(sq.banner_carrier() == null and sq.dust_point() == Vector2.INF, "a broken squad carries no banner and kicks up no column's dust")
	sq.order(WarSquad.Order.MARCH, Vector2(5.0, -20.0))
	t.check(sq.current_order == WarSquad.Order.ROUT, "an order given to a broken squad waits for its rally")
	SQ._done(s)


## The banner leads the column, and the dust follows it.
static func _banner_and_dust(t) -> void:
	var s := SQ._world()
	var sq := SQ._squad(s, WarSquad.SIDE_HALCYON, [SQ._melee("H1", "crusader_footman", 10)], Vector2(-26.0, -20.0))
	sq.order(WarSquad.Order.HOLD, Vector2(-26.0, -20.0))
	t.check(sq.dust_point() == Vector2.INF, "a squad standing leaves no dust")
	sq.order(WarSquad.Order.MARCH, Vector2(10.0, -20.0))
	SQ._run(s, 8.0)
	var carrier := sq.banner_carrier()
	t.check(carrier != null and sq.rank_of(carrier) == 0, "the banner is carried in the front rank")
	var lead_proj := (carrier.ground_pos - sq.centre()).dot(sq.facing)
	var others := 0
	for p in sq.members():
		if (p.ground_pos - sq.centre()).dot(sq.facing) > lead_proj + 1.6:
			others += 1
	t.check(others == 0, "and no figure is ahead of it")
	var dust := sq.dust_point()
	t.check(dust != Vector2.INF and (dust - sq.lead()).dot(sq.facing) < -1.0, "the dust rises behind the last rank")
	var small := SQ._squad(s, WarSquad.SIDE_HALCYON, [SQ._melee("H1", "crusader_footman", 3)], Vector2(-26.0, -16.0), 1)
	t.check(small.banner_carrier() == null, "a squad of three carries no banner")
	# The layer: a ring buffer, capped, one draw a frame, nothing for a squad not marching.
	var d := CrusadeDirector.new()
	d.halcyon = [sq]
	var layer := WarDust.new().setup(d, false)
	for i in 200:
		layer.step(0.05)
	t.check(layer.live() > 0 and layer.live() <= WarDust.CAP, "the dust layer leaves a trail and is capped at %d (%d live)" % [WarDust.CAP, layer.live()])
	for i in 400:
		layer.add(Vector2(float(i) * 0.1, 0.0))
	t.check(layer.live() <= WarDust.CAP, "a flood of puffs never passes the cap (%d)" % layer.live())
	layer.step(WarDust.LIFE + 0.1)
	sq.order(WarSquad.Order.HOLD, sq.lead())
	layer.step(WarDust.LIFE + 0.1)
	t.check(layer.live() == 0, "the puffs fade out within %.1f s once the column halts" % WarDust.LIFE)
	layer.free()
	SQ._done(s)


## Our veterans stand before the spear line (the muster's veterans), and the militia are two ranks.
static func _marks_and_veterans(t) -> void:
	var m := CrusadeMuster.make("aldermere", 198, 12)
	var found := false
	for e in m.squads(CrusadeMuster.OURS_SIDE):
		if String(e.role) == "gate" and int(e.count) == 12:
			found = true
	t.check(found, "the muster has a veteran squad of twelve to put at the front")
	var stand := WarDeploy.anchors(WarField.fixed([0, 0, 0, 0, 0]))
	t.check(stand.veterans == stand.line, "the veterans' row is the front row (%s on %s)" % [str(stand.veterans), str(stand.line)])
