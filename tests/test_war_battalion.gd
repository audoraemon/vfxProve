extends RefCounted
## WarBattalion (Crusade War 2 Task 2, CW2-1 to CW2-4): the groups the muster forms, the offsets of a block (abreast: widths plus one gap; in column: depths plus one gap), a
## three-squad block marching in tight ranks, wheeling into a line at a foe, losing a member (it routs, turns, is handed to a crew), closing up round the last one, the ford, the
## one banner, the waves a block sends, the teardown that breaks the squads' Callables, and a lone squad that is exactly what it was.
## Headless on the squad test's strip, and on the director test's War Field.

const Rig := preload("res://tests/test_war_squad.gd")
const Dir := preload("res://tests/test_crusade_director.gd")
const DT := 0.05


static func run(t) -> void:
	_plan(t)
	_offsets(t)
	_march(t)
	_wheel(t)
	_leaving(t)
	_banner(t)
	_lone_squad(t)
	_director(t)
	_ford(t)
	_teardown(t)


static func _sizes(groups: Array[PackedInt32Array]) -> Array:
	var out := []
	for g in groups:
		out.append(g.size())
	return out


## The groups of the spec's section 3.2: footmen 3+3, crossbows 2, the pikes alone at Aldermere; 3+3+2, 2, 2 at the Capital; ours the spears.
static func _plan(t) -> void:
	var small := CrusadeMuster.make("aldermere", 198, 0)
	var theirs := small.squads(CrusadeMuster.CRUSADE_SIDE)
	var groups := WarBattalion.plan(theirs)
	t.check(_sizes(groups) == [3, 3, 2], "Aldermere's Halcyon: footmen 3+3 and the crossbows 2, the pikes alone (%s)" % str(_sizes(groups)))
	var units := []
	for g in groups:
		units.append("%s:%s" % [theirs[g[0]].unit, theirs[g[0]].role])
	t.check(units == ["H1:line", "H1:line", "H3:shoot"], "the groups are the line footmen and the crossbows (%s)" % str(units))
	var mine := WarBattalion.plan(small.squads(CrusadeMuster.OURS_SIDE))
	t.check(_sizes(mine) == [2], "Aldermere's ours: the two spear squads are one shieldwall (%s)" % str(_sizes(mine)))
	var big := CrusadeMuster.make("capital", 1000, 0)
	var big_theirs := big.squads(CrusadeMuster.CRUSADE_SIDE)
	var big_groups := WarBattalion.plan(big_theirs)
	t.check(_sizes(big_groups) == [3, 3, 2, 2, 2], "the Capital's Halcyon: footmen 3+3+2, pikes 2, crossbows 2 (%s)" % str(_sizes(big_groups)))
	t.check(_sizes(WarBattalion.plan(big.squads(CrusadeMuster.OURS_SIDE))) == [3], "the Capital's ours: the three spear squads")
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
		four.append({"unit": "F1", "role": "line", "count": 8})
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
	for b in d.battalions:
		var first: WarSquad = b.members()[0]
		kinds.append("%s%d" % [d._role[first], b.members().size()])
	t.check(kinds == ["line3", "line3", "shoot2", "line2"], "Aldermere: two footman blocks, one of crossbows, and our spear block (%s)" % str(kinds))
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
		depth += WarFormation.extent("H1", WarFormation.Shape.COLUMN, m.started()).y + 1.0
	t.check(first_past > 0.0 and all_past > 0.0, "the block crosses the ford (first %.0f s, all %.0f s)" % [first_past, all_past])
	t.check(all_past - first_past <= depth / (speed * 0.6) * 1.1 + 5.0, "the whole column is past in about its own length of time (%.0f s for %.1f units)" % [all_past - first_past, depth])
	t.check(caught == 0, "no figure of the column is caught on the stream's banks (%d samples)" % caught)
	Dir._done(s)


## The teardown breaks the squads' Callables (no cycle keeps them alive), and a second teardown is harmless.
static func _teardown(t) -> void:
	var s := Dir._world(1, [1, 1, 0, 0, 0], CrusadeMuster.make("aldermere", 198, 0))
	var d: CrusadeDirector = s.d
	var squads: Array[WarSquad] = []
	for b in d.battalions:
		squads.append_array(b.members())
	var pinned := true
	for sq in squads:
		pinned = pinned and sq.in_battalion()
	t.check(squads.size() == 10 and pinned, "ten squads are pinned in four blocks")
	d.teardown()
	var free := true
	for sq in squads:
		free = free and not sq.in_battalion() and sq.face_with.is_null() and sq.shape_from.is_null()
	t.check(free and d.battalions.is_empty(), "teardown dissolves every block")
	d.teardown()
	Dir._done(s)
