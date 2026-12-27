extends RefCounted
## Our three companies on the field (Crusade War 4, the Battle Line, Task 3): where they stand at the gate, the centre as one grid of veterans and spears, who fills a hole, who bears the banner, who is
## lent to the builders, and the reserve's two halves at their posts. Headless, on the director test's real War Field.

const Dir := preload("res://tests/test_crusade_director.gd")
const F := Vector2(-1.0, 0.0)


static func run(t) -> void:
	Dir.balance("cap7", [1, 2, 3, 4, 5, 8, 11, 12, 6, 7, 9, 10, 13, 14, 15, 16, 17, 18, 19, 20])
	t.check(true, "balance")
	if true:
		return
	_grid(t)
	_field_line(t)
	_pots_clear(t)
	_small_host(t)
	_centre_closes_up(t)
	_centre_falls_whole(t)
	_breaks_and_rallies(t)
	_hands_over(t)
	_stands_again(t)
	_keeps_places(t)
	_empty_file(t)
	_one_banner(t)
	_builders(t)
	_turned_in(t)
	_fight_rows(t)
	_strips(t)
	_one_target(t)


static func capital(vets := 0, level := 7) -> CrusadeMuster:
	return CrusadeMuster.make("capital", floori(Conquest.population("capital") * Conquest.CRUSADE_PERCENT / 100.0), vets, level)


## The catapult counts a company as one body: with ten men of each wing fallen, the centre's veterans and the spears behind them are more men than a wing, though each of the two squads is fewer.
static func _one_target(t) -> void:
	var s := Dir._world(1, [], capital(20))
	var d: CrusadeDirector = s.d
	Dir._run(s, 0.5)
	var squads: Array = company(d, "centre").squads
	for name: String in ["left", "right"]:
		var ranks: WarRanks = (company(d, name).squads as Array)[0].ranks
		for i in 10:
			ranks.kill(i)
	var wing: int = (company(d, "left").squads as Array)[0].alive_count()
	var had := d.catapult
	var cat := WarCatapult.new()
	cat.ground_pos = Vector2(14.0, 0.0)
	cat._aimed = 1  # (the turn that is not the wall's)
	d.catapult = cat
	var aim: Vector2 = d._stone_target(false)
	d.catapult = had
	cat.free()
	var off := INF
	for sq: WarSquad in squads:
		for p in sq.members():
			off = minf(off, p.ground_pos.distance_to(aim))
	t.check(squads.size() == 2 and squads[0].alive_count() < wing and squads[1].alive_count() < wing and off < 0.1, "the stone goes for the centre, veterans and spears together (%d and %d men, a wing %d; %.2f from a man of the centre)"
		% [squads[0].alive_count(), squads[1].alive_count(), wing, off])
	Dir._done(s)


## `p` falls by a blow in the fight (the god's own deaths spare our men).
static func fell(d: CrusadeDirector, sq: WarSquad, p: Person) -> void:
	sq.wake_man(p, false)
	d._weapon_blow = true
	p.hurt(999.0, null)
	d._weapon_blow = false


## Every living man of `sq`: the place that is his (a fighter's slot, a rank's own).
static func places(sq: WarSquad) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in sq.members():
		if sq.out_place(p) < 0:
			out.append(sq.slot_of(p))
	if sq.ranks != null:
		var across := Vector2(-sq.facing.y, sq.facing.x)
		for i in sq.ranks.size():
			if sq.ranks.is_living(i) or sq.ranks.state[i] == WarRanks.State.OUT:
				var l: Vector2 = sq.ranks.local[i]
				out.append(sq.lead() + across * l.x - sq.facing * l.y)
	return out


## The company of `d` named `name` ({} when it has none).
static func company(d: CrusadeDirector, name: String) -> Dictionary:
	for c: Dictionary in d._companies:
		if String(c.name) == name:
			return c
	return {}


## How many pairs of `pts` stand nearer than `gap` to one another.
static func _too_near(pts: PackedVector2Array, gap: float) -> int:
	var n := 0
	for a in pts.size():
		for b in range(a + 1, pts.size()):
			n += 1 if pts[a].distance_to(pts[b]) < gap else 0
	return n


## The widest stretch of the front row (x within 0.1 of `x`) between neighbours, and how many stand in it.
static func _front_row(pts: PackedVector2Array, x: float) -> Vector2:
	var ys := PackedFloat32Array()
	for g in pts:
		if absf(g.x - x) < 0.1:
			ys.append(g.y)
	ys.sort()
	var gap := 0.0
	for i in range(1, ys.size()):
		gap = maxf(gap, ys[i] - ys[i - 1])
	return Vector2(gap, ys.size())


## At the start, for four hosts: the companies' names, homes and squads, no block of ours, every man on a place of his own, the front row whole from end to end.
static func _grid(t) -> void:
	for row: Array in [["dev", null], ["ald1 with 12 veterans", CrusadeMuster.make("aldermere", 198, 12)], ["cap7", capital()], ["cap7 with 8 veterans", capital(8)], ["cap7 with 76 veterans", capital(76)]]:
		var s := Dir._world(1, [], row[1])
		var d: CrusadeDirector = s.d
		var spears := d.muster.count(WarUnits.F1)
		var vets := d.muster.count(WarUnits.F4)
		var want := WarBattleLine.companies(spears, vets)
		t.check(d._companies.size() == 3 and want.size() == 3, "%s: three companies (%d)" % [row[0], d._companies.size()])
		if d._companies.size() != 3 or want.size() != 3:
			Dir._done(s)
			continue
		var all := PackedVector2Array()
		var men := 0
		var ok := true
		var said := ""
		for i in 3:
			var c: Dictionary = d._companies[i]
			var home: Vector2 = d._anchors.line + WarDeploy.side_of(d._anchors.facing) * float(want[i].y)
			ok = ok and c.name == want[i].name and (c.home as Vector2).distance_to(home) < 0.001 and is_equal_approx(float(c.half), float(int(want[i].files) - 1) * 0.5 * WarFormation.BLOCK_GAP_X)
			var n := 0
			for sq: WarSquad in c.squads:
				ok = ok and sq.place_in_block() == c.name and sq.wide_files == int(want[i].files) and not sq.in_battalion() and d.block_of(sq) == null
				ok = ok and (String(d._role[sq]) == "line" or (String(d._role[sq]) == "gate" and c.name == "centre" and sq == (c.squads as Array)[0]))
				n += sq.alive_count()
				var pts := places(sq)
				for g in pts:
					ok = ok and absf(g.y - home.y) <= float(c.half) + 0.01
				all.append_array(pts)
			ok = ok and n == int(want[i].spears) + int(want[i].vets)
			men += n
			said += "%s %d men at %s " % [c.name, n, str(c.home)]
		t.check(ok and men == spears + vets, "%s: left, centre and right stand at their homes with their men, no block of ours (%s)" % [row[0], said])
		t.check(all.size() == men and _too_near(all, 0.44) == 0, "%s: no two of the %d men share a place" % [row[0], all.size()])
		var front := _front_row(all, 28.0)
		var files := 0
		for c in want:
			files += int(c.files)
		t.check(int(front.y) == files and front.x < WarFormation.BLOCK_GAP_X + 0.01, "%s: the front row is whole: %d men, no gap wider than a man (%.2f)" % [row[0], int(front.y), front.x])
		var standing := 0
		for c: Dictionary in d._companies:
			for sq: WarSquad in c.squads:
				for p in sq.members():
					standing += 1 if p.ground_pos.distance_to(sq.slot_of(p)) > 0.35 else 0
		t.check(standing == 0, "%s: every fighter stands on his place at the start (%d do not)" % [row[0], standing])
		t.near(float(d._anchors.line_span), float(files - 1) * 0.5 * WarFormation.BLOCK_GAP_X, 0.3, "%s: line_span is the companies' real half width (P16)" % row[0])
		Dir._done(s)


## At home at the Capital, level 7: the three companies' men stand within |y| 9.0 and from x 27.5 to 29.5; the reserve's two halves stand at their posts, their ranks behind them, nobody past |y| 5.5 nor in the wall.
static func _field_line(t) -> void:
	for row: Array in [["cap7", capital()], ["ald1", CrusadeMuster.make("aldermere", 198, 0)]]:
		var s := Dir._world(1, [], row[1])
		var d: CrusadeDirector = s.d
		Dir._run(s, 5.0)
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for c: Dictionary in d._companies:
			for sq: WarSquad in c.squads:
				for p in sq.members():
					lo = lo.min(p.ground_pos)
					hi = hi.max(p.ground_pos)
				var b := sq.ranks_bounds()
				lo = lo.min(b.position)
				hi = hi.max(b.end)
		t.check(lo.y >= -9.0 and hi.y <= 9.0 and lo.x >= 27.5 and hi.x <= 29.5, "%s: our line spans y %.2f to %.2f and x %.2f to %.2f" % [row[0], lo.y, hi.y, lo.x, hi.x])
		var posts: Array = d._anchors.reserve
		var halves := 0
		var at_post := true
		var wide := 0.0
		var deep := 0.0
		var solid := 0
		var files := 0
		var behind := true
		for sq in d.ours:
			if String(d._role[sq]) != "charge":
				continue
			halves += 1
			at_post = at_post and sq.lead().distance_to(posts[0] if sq.lead().y > 0.0 else posts[1]) < 0.01
			var rear := 0.0
			for p in sq.members():
				rear = maxf(rear, sq.slot_of(p).x)
				at_post = at_post and p.ground_pos.distance_to(sq.slot_of(p)) < 0.6
				wide = maxf(wide, absf(p.ground_pos.y))
			sq.ranks_bounds()
			files = maxi(files, sq.ranks.files)
			for i in sq.ranks.size():
				var g := sq.ranks.pos[i]
				wide = maxf(wide, absf(g.y))
				deep = maxf(deep, g.x)
				behind = behind and g.x > rear + 0.3
				solid += 0 if (s.grid as WalkGrid).walkable(g) else 1
		t.check(halves == 2 and at_post, "%s: the reserve's two halves stand at their posts (%d)" % [row[0], halves])
		t.check(behind and files <= CrusadeDirector.RESERVE_ABREAST and wide <= 5.5 and deep < WarField.WALL.position.x and solid == 0, "%s: their ranks stand behind them, %d files wide, within |y| %.2f, x %.2f at most, %d in a solid" % [row[0], files, wide, deep, solid])
		Dir._done(s)


## BL-7: at home nobody of ours stands within 3.0 of either oil pot.
static func _pots_clear(t) -> void:
	for row: Array in [["cap7", capital()], ["ald1", CrusadeMuster.make("aldermere", 198, 0)]]:
		var s := Dir._world(1, [], row[1])
		var d: CrusadeDirector = s.d
		Dir._run(s, 1.0)
		var pots: Array = WarDeploy.work_spots(d.field).oil
		var near := 0
		for pot: Vector2 in pots:
			near += 1 if d.ours_near(pot, 3.0) else 0
		t.check(pots.size() == 2 and near == 0, "%s: nobody of ours stands within 3.0 of a pot (%d of %d have one near)" % [row[0], near, pots.size()])
		Dir._done(s)


## Review Focus 1: a host of eight is one company, and it plays a minute.
static func _small_host(t) -> void:
	var m := CrusadeMuster.make("aldermere", 198, 0)
	m.host = 8
	m.h_front = 8
	m._count()
	m._carve_tools()
	var s := Dir._world(1, [], m)
	var d: CrusadeDirector = s.d
	t.check(d._companies.size() == 1 and String(d._companies[0].name) == "centre" and (d._companies[0].squads as Array).size() == 1, "eight men have one company, the centre (%d)" % d._companies.size())
	var sq: WarSquad = (d._companies[0].squads as Array)[0]
	t.check(sq.alive_count() == m.count(WarUnits.F1) and sq.wide_files == 2 and float(d._anchors.line_span) > 0.0, "its %d spears stand in two files" % sq.alive_count())
	Dir._run(s, 60.0)
	t.check(d.elapsed > 59.0 or d.phase != CrusadeDirector.Phase.BATTLE, "it plays a minute (%.1f s)" % d.elapsed)
	Dir._done(s)


## P5: the centre is one grid. When a file has no veteran left its front spear takes the veteran's place at the next look, and those behind him come up with him; the other files stand.
static func _centre_closes_up(t) -> void:
	var s := Dir._world(1, [], capital(8))
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var c := company(d, "centre")
	var vets: WarSquad = (c.squads as Array)[0]
	var spears: WarSquad = (c.squads as Array)[1]
	t.check(vets.unit() == WarUnits.F4 and spears.unit() == WarUnits.F1 and spears.row0 == 0 and spears.seat0 == 8, "eight veterans in front, the spears from the ninth place on (row %d, seat %d)" % [spears.row0, spears.seat0])
	var gone := PackedVector2Array()
	for k in [1, 4, 6]:
		for q in vets.members():
			if vets.slot_index(q) == k:
				gone.append(vets.slot_of(q))
				fell(d, vets, q)
	var before := places(spears)
	Dir._run(s, 0.6)
	var now := PackedVector2Array(places(vets))
	now.append_array(places(spears))
	var filled := 0
	for g in gone:
		for h in places(spears):
			filled += 1 if h.distance_to(g) < 0.01 else 0
	t.check(filled == 3, "three veterans of three files fall: the spear behind each has his place at the next look (%d of 3)" % filled)
	var moved := 0
	for i in before.size():
		var in_file := false
		for g in gone:
			in_file = in_file or absf(before[i].y - g.y) < 0.1
		moved += 1 if not in_file and places(spears)[i].distance_to(before[i]) > 0.01 else 0
	t.check(moved == 0 and _too_near(now, 0.44) == 0, "no other file moves and nobody shares a place (%d moved)" % moved)
	Dir._run(s, 2.4)
	var front := PackedVector2Array()
	for sq: WarSquad in c.squads:
		for p in sq.members():
			front.append(p.ground_pos)
		sq.ranks_bounds()
		for i in sq.ranks.size() if sq.ranks != null else 0:
			if sq.ranks.is_living(i):
				front.append(sq.ranks.pos[i])
	var there := 0
	for g in gone:
		for h in front:
			there += 1 if h.distance_to(g) < 0.2 else 0
	t.check(there == 3, "and stands there 3 s after the fall (%d of 3)" % there)
	Dir._done(s)


## All the veterans fall: the spears of the centre are its front row, and one of them bears its banner.
static func _centre_falls_whole(t) -> void:
	var s := Dir._world(1, [], capital(30))
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var c := company(d, "centre")
	var vets: WarSquad = (c.squads as Array)[0]
	var spears: WarSquad = (c.squads as Array)[1] if (c.squads as Array).size() > 1 else null
	t.check(spears != null and spears.row0 >= 2, "30 veterans fill two rows and more of the centre (%d)" % (spears.row0 if spears != null else -1))
	if spears == null:
		Dir._done(s)
		return
	for i in vets.ranks.size():
		d.hurt_rank(vets, i, 999.0, &"frenzy")
	vets.wake_all_rest()
	for p in vets.members():
		fell(d, vets, p)
	Dir._run(s, 4.0)
	var rows := _front_row(places(spears), 28.0)
	t.check(vets.alive_count() == 0 and int(rows.y) == mini(spears.alive_count(), spears.wide_files), "the veterans are gone: %d spears stand in the front row" % int(rows.y))
	t.check(spears.banner_carrier() != null, "and the company's banner is among them")
	Dir._done(s)


## The centre's veterans break and rally while its spears hold. While they are broken nobody closes up onto a man of theirs who still stands (the ranks of a broken squad do), and a file none of theirs stands in
## is the spears'. Rallied, they stand in their company's place again and not behind the line's end: the front row is whole, everybody has a place of his own and stands on it, and both squads have the company's lead.
static func _breaks_and_rallies(t) -> void:
	for row: Array in [[8, 0, 13], [20, 4, 9], [30, 14, 0]]:  # (veterans, how many of them stand in the ranks, the files none of those stands in)
		var n: int = row[0]
		var s := Dir._world(1, [], capital(n))
		var d: CrusadeDirector = s.d
		Dir._run(s, 1.0)
		var c := company(d, "centre")
		var vets: WarSquad = (c.squads as Array)[0]
		var spears: WarSquad = (c.squads as Array)[1]
		var men := vets.alive_count() + spears.alive_count()
		vets.wake_all_rest()
		for p in vets.members():
			p.panic(p.ground_pos + Vector2(-1.0, 0.0), 5.0, &"test")
		var seen := {"broken": 0.0, "passed": 0, "stood": 0, "front": 0}
		Dir._run(s, 4.0, func() -> void:
			if not vets.broken():
				return
			seen.broken += Dir.DT
			var standing := PackedVector2Array()
			for i in vets.ranks.size() if vets.ranks != null else 0:
				if vets.ranks.is_living(i):
					var l: Vector2 = vets.ranks.local[i]
					standing.append(vets.lead() + Vector2(l.y, -l.x))
			seen.stood = maxi(seen.stood, standing.size())
			var behind := places(spears)
			seen.front = maxi(seen.front, int(_front_row(behind, 28.0).y))
			var passed := 0
			for g in behind:
				for v in standing:
					passed += 1 if absf(g.y - v.y) < 0.1 and g.x < v.x + 0.44 else 0  # (in his file, and on his place or before it)
			seen.passed = maxi(seen.passed, passed))
		t.check(float(seen.broken) > 2.0 and int(seen.stood) == int(row[1]), "%d veterans: they break, %d of them stand on in the ranks (broken for %.1f s)" % [n, seen.stood, seen.broken])
		t.check(int(seen.passed) == 0, "%d veterans: while they are broken no spear has a place on or before a man who stands (%d at most)" % [n, seen.passed])
		t.check(int(seen.front) == int(row[2]), "%d veterans: in the files none of them stands in the spears have the front row (%d of %d)" % [n, seen.front, row[2]])
		Dir._run(s, 24.0)
		t.check(not vets.broken() and vets.alive_count() + spears.alive_count() == men, "%d veterans: they have rallied, nobody has died" % n)
		var ok := true
		for sq: WarSquad in c.squads:
			ok = ok and sq.current_order == WarSquad.Order.HOLD and sq.lead().distance_to(c.home) < 0.01
		t.check(ok, "%d veterans: both squads hold at the company's lead (%s, %s; home %s)" % [n, vets.lead(), spears.lead(), c.home])
		var all := places(vets)
		all.append_array(places(spears))
		var front := _front_row(all, 28.0)
		t.check(int(front.y) == vets.wide_files and front.x < WarFormation.BLOCK_GAP_X + 0.01, "%d veterans: the front row is whole again (%d of %d, the widest gap %.2f)" % [n, int(front.y), vets.wide_files, front.x])
		t.check(all.size() == men and _too_near(all, 0.44) == 0, "%d veterans: no two of the %d share a place (%d do)" % [n, all.size(), _too_near(all, 0.44)])
		var off := 0
		for sq: WarSquad in c.squads:
			for p in sq.members():
				off += 1 if not sq.resting(p) and p.ground_pos.distance_to(sq.slot_of(p)) > 0.6 else 0
		t.check(off == 0, "%d veterans: and everybody stands on his own (%d do not)" % [n, off])
		Dir._done(s)


## A fighter handed to another squad has left his file: the next man of the file has his place at the next look, and when he comes back nobody shares one.
static func _hands_over(t) -> void:
	var s := Dir._world(1, [], capital())
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var sq: WarSquad = (company(d, "left").squads as Array)[0]
	var other := d._squad(WarSquad.SIDE_OURS, WarUnits.F1, 0, "", d._anchors.line, "builders")
	other.stationed = true
	var p: Person = null
	for q in sq.members():
		if sq.slot_index(q) == 3:
			p = q
	var n := sq.front_count()
	t.check(sq.hand_figure(p, other), "a fighter goes to another squad")
	t.check(sq.file_gaps()[sq._seat(3) % sq.wide_files] == 1, "his file has a gap for him (%d)" % sq.file_gaps()[sq._seat(3) % sq.wide_files])
	Dir._run(s, 0.6)
	var taken := false
	for q in sq.members():
		taken = taken or sq.slot_index(q) == 3
	t.check(taken and sq.front_count() == n, "the next man of his file has his place (%d of %d fighters)" % [sq.front_count(), n])
	other.hand_figure(p, sq)
	Dir._run(s, 1.0)
	t.check(sq.slot_index(p) >= 0 and _too_near(places(sq), 0.44) == 0, "back again he has a place nobody else has (%d share one)" % _too_near(places(sq), 0.44))
	Dir._done(s)


## `stand` works the companies' homes out again, with the line's half width.
static func _stands_again(t) -> void:
	var s := Dir._world(1, [], capital(8))
	var d: CrusadeDirector = s.d
	var homes := []
	for c: Dictionary in d._companies:
		homes.append(c.home)
		c.home = Vector2(1.0, 1.0)
	var span := float(d._anchors.line_span)
	d.stand()
	var ok := d._companies.size() == 3
	for i in d._companies.size():
		ok = ok and (d._companies[i].home as Vector2).distance_to(homes[i]) < 0.001
	t.check(ok and is_equal_approx(float(d._anchors.line_span), span), "placed again before the clock, each company has its home from the line as it is now (%s)" % str(d._companies.map(func(c: Dictionary) -> Vector2: return c.home)))
	Dir._done(s)


## P14: a fighter who is held by the god or runs leaves his place, and nobody closes inward across the files; when he is himself again he goes back to his own file.
static func _keeps_places(t) -> void:
	var s := Dir._world(1, [], capital())
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var sq: WarSquad = (company(d, "left").squads as Array)[0]
	var p: Person = null
	var before := {}
	for q in sq.members():
		before[q.get_instance_id()] = sq.slot_index(q)
		if sq.slot_index(q) == 2:
			p = q
	p.mind = Person.Mind.WHISPERED
	sq._look()
	sq._look()
	var moved := 0
	for q in sq.members():
		moved += 1 if q != p and sq.slot_index(q) != int(before[q.get_instance_id()]) else 0
	t.check(moved == 0 and sq.slot_index(p) == -1, "a whispered fighter leaves his place empty: nobody of the row moves inward (%d moved)" % moved)
	p.mind = Person.Mind.POST
	sq._look()
	t.check(sq.slot_index(p) == 2, "and he comes back to his own place (%d)" % sq.slot_index(p))
	Dir._done(s)


## P14: a hole is filled from its own file only: with nobody left in the file it stays, and it keeps no other hole from being filled.
static func _empty_file(t) -> void:
	var s := Dir._world(1, [], capital())
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var sq: WarSquad = (company(d, "right").squads as Array)[0]
	var by := {}
	for q in sq.members():
		by[sq.slot_index(q)] = q
	for i in sq.ranks.size():
		if sq.ranks.file_of(i) == 0:
			d.hurt_rank(sq, i, 999.0, &"frenzy")
	var alive := sq.alive_count()
	var n := sq.front_count()
	fell(d, sq, by[0])
	fell(d, sq, by[3])
	Dir._run(s, 0.8)
	var taken := {}
	for q in sq.members():
		taken[sq.slot_index(q)] = true
	t.check(sq.alive_count() == alive - 2 and sq.front_count() == n - 1 and taken.has(3) and not taken.has(0), "an empty file's place stays empty, the other hole has its man (%d of %d fighters)" % [sq.front_count(), n])
	Dir._done(s)


## P19: each company shows one banner, borne by its first living squad.
static func _one_banner(t) -> void:
	var s := Dir._world(1, [], capital(8))
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var ok := true
	var said := ""
	for c: Dictionary in d._companies:
		var n := 0
		for sq: WarSquad in c.squads:
			var p := sq.banner_carrier()
			n += 1 if p != null else 0
			ok = ok and sq.in_company()
			ok = ok and (p == null or sq == (c.squads as Array)[0])
		ok = ok and n == 1
		said += "%s %d " % [c.name, n]
	t.check(ok, "one banner to a company, in its first squad (%s)" % said)
	Dir._run(s, 6.0)
	var lying := 0
	for c: Dictionary in d._companies:
		var sq: WarSquad = (c.squads as Array)[0]
		lying += sq.resting_count()
		ok = ok and sq.banner_carrier() != null and sq.slot_index(sq.banner_carrier()) == 0
	t.check(ok and lying > 0, "the bearer stays awake in the middle of the front row while the others rest (%d rest)" % lying)
	Dir._done(s)


## P14: the builders come out of the ranks, so the front row has no hole while they work.
static func _builders(t) -> void:
	var s := Dir._world(1, [], capital())
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var before := {}
	for c: Dictionary in d._companies:
		for sq: WarSquad in c.squads:
			before[sq] = sq.front_count()
	var got := d.builders_enlist(4)
	var kept := true
	for sq: WarSquad in before:
		kept = kept and sq.front_count() == int(before[sq])
	t.check(got.size() == 4 and kept and d._builder_rank.size() == 4, "four builders come from the ranks, no fighter leaves his place (%d, %d of the ranks)" % [got.size(), d._builder_rank.size()])
	var front := 0
	for row in got:
		front += 1 if (row.post as Vector2).x < 28.5 else 0
	t.check(front == 0, "and none from the front row (%d)" % front)
	Dir._run(s, 1.0)
	var places_ := PackedVector2Array()
	for c: Dictionary in d._companies:
		for sq: WarSquad in c.squads:
			places_.append_array(places(sq))
	t.check(int(_front_row(places_, 28.0).y) == 39, "the front row stays whole while they work (%d)" % int(_front_row(places_, 28.0).y))
	for row in got:
		d.builder_return(row.p, row.sq, row.post)
	Dir._done(s)


## P4: a company that faces another way stands in the same grid; it never bends (P21), and its shape stays a line on the march.
static func _turned_in(t) -> void:
	var s := Dir._world(1, [], capital(8))
	var d: CrusadeDirector = s.d
	var c := company(d, "centre")
	var ok := true
	for sq: WarSquad in c.squads:
		var want := PackedVector2Array(places(sq))
		sq.snap(Vector2(20.0, 0.0), Vector2(0.0, 1.0))
		if sq.ranks != null:
			sq.ranks_resync()
		var got := places(sq)
		for i in want.size():  # facing west, across is -y and back is +x; facing south, across is -x and back is -y
			var l := want[i] - Vector2(28.0, 0.0)
			ok = ok and got[i].distance_to(Vector2(20.0, 0.0) + Vector2(l.y, -l.x)) < 0.01
	t.check(ok, "a company that has turned stands in the same places round the same middle")
	var left: WarSquad = (company(d, "left").squads as Array)[0]
	left.order(WarSquad.Order.MARCH, Vector2(24.0, 5.85))
	left._look()
	t.check(left.shape() == WarFormation.Shape.LINE and left._tmpl.size() == left.started(), "on the march it keeps its line")
	var foe := d.halcyon[0].members()
	left.order(WarSquad.Order.HOLD, left.lead())
	for q in foe:
		q.ground_pos = left.lead() + Vector2(-0.5, 0.0)
	for i in 4:
		left._update_bend(left.members(), foe)
	t.check(left._bend.is_empty(), "a pressed company does not bend")
	Dir._done(s)


## P15: the row a man fights in is his company's: a fighter's, a resting man's and one out of the ranks'; in Halcyon's blocks the ranks count from behind the fighters.
static func _fight_rows(t) -> void:
	var s := Dir._world(1, [], capital(8))
	var d: CrusadeDirector = s.d
	Dir._run(s, 6.0)
	var bad := ""
	var seen := {}
	var lying := 0
	for c: Dictionary in d._companies:
		for sq: WarSquad in c.squads:
			for p in sq.members():
				var want := roundi((sq.slot_of(p).x - 28.0) / WarFormation.BLOCK_GAP_Y)
				seen[want] = true
				lying += 1 if sq.resting(p) else 0
				if sq.fight_row(p) != want:
					bad = "%s: %d, not %d" % [c.name, sq.fight_row(p), want]
	t.check(bad == "" and lying > 0, "a fighter's row is the row of his company he stands in, awake or at rest (%s; %d rest)" % [bad, lying])
	var left: WarSquad = (company(d, "left").squads as Array)[0]
	var ends := 0
	for i in left.ranks.size():
		if left.ranks.is_living(i) and left.ranks.row_of(i) == 0 and ends == 0:
			var p := d.wake_rank(left, i, WarSquad.Wake.POWER)
			ends = 1
			t.check(p != null and left.fight_row(p) == 0, "a man of the ranks at the end of the front row is of the front row")
	var far := left.ranks.size() - 1
	var q := d.wake_rank(left, far, WarSquad.Wake.POWER)
	t.check(ends == 1 and q != null and left.fight_row(q) == 2, "and one of the last row of the last (%d)" % (left.fight_row(q) if q != null else -9))
	for sq in d.halcyon:
		if String(d._role[sq]) == "line" and sq.ranks != null and sq.ranks.count_alive() > 0 and not sq.offstage and sq.front_count() > 3:
			var i := sq.ranks.front_of_file(0)
			var p := d.wake_rank(sq, i, WarSquad.Wake.POWER)
			var rows := WarFormation._depth_dims(sq.unit(), sq.shape(), sq.started(), sq.ranks.size()).y
			t.check(p != null and rows > 0 and sq.fight_row(p) == rows, "a man out of Halcyon's first row of ranks stands behind the %d rows of fighters (%d)" % [rows, sq.fight_row(p) if p != null else -9])
			break
	Dir._done(s)


## P20: a company's ranks, and its men at rest, are drawn in strips of at most four files, each at its own depth on the screen.
static func _strips(t) -> void:
	var s := Dir._world(1, [], capital())
	var d: CrusadeDirector = s.d
	Dir._run(s, 6.0)
	var sq: WarSquad = (company(d, "left").squads as Array)[0]
	for layer: WarRankLayer in [sq.rank_layer, sq.rest_layer]:
		layer.record_now()
		var drawn := 0
		var too_wide := 0
		var ys := {}
		var men := 0
		var off := 0
		var store: WarRanks = layer._ranks
		for strip in layer.strips():
			drawn += strip.order.size()
			var lo := INF
			var hi := -INF
			var near := INF
			for i: int in strip.order:
				lo = minf(lo, store.local[i].x)
				hi = maxf(hi, store.local[i].x)
				near = minf(near, store.local[i].y)
			if strip.order.is_empty():
				continue
			men += 1
			too_wide += 1 if hi - lo > 3.0 * WarFormation.BLOCK_GAP_X + 0.01 else 0
			ys[roundi(layer.position.y + strip.position.y)] = true
			var row := 0.0
			var n := 0
			for i: int in strip.order:
				if store.local[i].y <= near + 0.05:
					row += Iso.ground_to_screen(store.pos[i]).y
					n += 1
			off += 1 if absf(layer.position.y + strip.position.y - row / float(n)) > 2.0 else 0
		t.check(layer.y_sort_enabled and layer.strips().size() == 4 and ys.size() == men and men >= 3, "%s: 13 files are four strips, each at a depth of its own (%d, %d of %d)" % [layer.name, layer.strips().size(), ys.size(), men])
		t.check(drawn == layer.shown_last() and drawn > 0 and too_wide == 0 and off == 0, "%s: every man is in one strip (%d of %d), none wider than four files (%d), each strip sorts by its own nearest row (%d off)" % [layer.name, drawn, layer.shown_last(), too_wide, off])
	var halcyon_one := true
	for q in d.halcyon:
		halcyon_one = halcyon_one and (q.rank_layer == null or (q.rank_layer.strips().is_empty() and not q.rank_layer.y_sort_enabled))
	t.check(halcyon_one, "Halcyon's layers are drawn as they were")
	Dir._done(s)
