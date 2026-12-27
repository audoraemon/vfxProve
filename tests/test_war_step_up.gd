extends RefCounted
## The Great Host steps up (Crusade War 4, Task A2): a rank takes the place of a fighter who fell, in stride and on the same clip cell; the rows behind close up walking; a file with no ranks borrows the nearest file's;
## a woken man's stats equal a spawned man's; shots and stones reach the ranks and a rank's death is a remain and a death of the war; a squad with ranks is never gone. Headless, on the dev muster's real battle.

const Dir := preload("res://tests/test_crusade_director.gd")
const Rig := preload("res://tests/test_war_squad.gd")
const Comp := preload("res://tests/test_crusade_companies.gd")


static func run(t) -> void:
	_step_up(t, false)
	_step_up(t, true)
	_step_up_wide(t, "dev", null, 1.0)
	_step_up_wide(t, "cap7", Comp.capital(), 1.0)
	_step_up_wide(t, "cap7 at rest", Comp.capital(), 6.0)
	_borrowed_file(t)
	_count_holds(t)
	_stats(t)
	_our_shot(t)
	_their_shot(t)
	_stone(t)
	_not_gone(t)
	_bench_heal(t)
	_turned_ranks(t)
	_column_bend(t)
	_no_wake_broken(t)
	_cast_through_director(t)
	_cast_cap_at_real_share(t)
	_freed_body(t)
	_released_when_freed(t)
	_released_beside_the_fallen(t)
	_released_out_of_order(t)
	_swing_carries(t)
	_swing_carries_to_a_rank(t)


## The first squad of `list` (a role of the director's) that has at least `need` ranks.
static func _ranked(d: CrusadeDirector, list: Array[WarSquad], role: String, need := 10) -> WarSquad:
	for sq in list:
		if String(d._role[sq]) == role and sq.ranks != null and sq.ranks.count_alive() >= need and sq.front_count() >= 4:
			return sq
	return null


## The pose a Person shows now as an atlas rect (what `_draw_sprite` would cut), without drawing.
static func _cell(p: Person) -> Rect2:
	var code := p._sprite_pose_code()
	return Person.sprite_src(p._design(), code >> 2 & 31, code & 3, code >> 7)


## A front fighter falls: the front of his file's ranks wakes at its own place on its own clip cell (LINE, then mid-wheel), the rows behind walk forward one gap over STEP_TIME and are drawn on the walk clip while they move.
static func _step_up(t, wheel: bool) -> void:
	var label := "mid-wheel" if wheel else "in line"
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var sq := _ranked(d, d.ours, "line")
	t.check(sq != null, "%s: our line has ranks to step up" % label)
	if sq == null:
		Dir._done(s)
		return
	var layer := sq.rank_layer
	var ranks := sq.ranks
	if wheel:
		sq.facing = sq.facing.rotated(0.55)
		layer.tick(0.016)
	var fallen: Person = sq.members()[0]
	var hole := int(sq._slot_of.get(fallen, 0))
	var i0 := ranks.step_up_for(sq._tmpl[hole].x)
	t.check(i0 >= 0, "%s: a rank stands behind the fallen man's file" % label)
	var f := ranks.file_of(i0)
	var at0 := sq.rank_world(i0)
	var place0: Vector2 = ranks.local[i0]
	var src0 := layer.src_of(i0)
	var behind: Array[int] = []
	var before := {}
	for j in ranks.size():
		if ranks.is_living(j) and j != i0 and ranks.file_of(j) == f and ranks.row_of(j) > ranks.row_of(i0):
			behind.append(j)
			before[j] = ranks.local[j]
	var n0 := sq.front_count()
	var r0 := ranks.count_alive()
	var p := sq.step_up(hole)
	t.check(p != null and sq.members().has(p), "%s: step_up wakes a Person into the squad" % label)
	if p == null:
		Dir._done(s)
		return
	t.check(p.ground_pos.distance_to(at0) < 0.01, "%s: he stands at the rank's exact place (%.4f off)" % [label, p.ground_pos.distance_to(at0)])
	t.check(_cell(p) == src0, "%s: he shows the very cell the rank showed (%s vs %s)" % [label, _cell(p), src0])
	t.check(sq.front_count() == n0 + 1 and ranks.count_alive() == r0 - 1 and not ranks.is_living(i0), "%s: one rank became one fighter (%d, %d)" % [label, sq.front_count(), ranks.count_alive()])
	t.check(sq.ranks.stepping() == behind.size() and (behind.is_empty() or ranks.state[behind[0]] == WarRanks.State.STEPPING), "%s: the %d rows behind are stepping" % [label, behind.size()])
	if behind.is_empty():
		Dir._done(s)
		return
	var j0: int = behind[0]
	t.check(layer.anim_of(j0) == WarRankLayer.ANIM_WALK, "%s: a stepping rank is drawn on the walk clip" % label)
	var seen := {}
	var drawn_moving := true
	var last_pos: Vector2 = sq.rank_world(j0)
	for k in 6:
		Dir._run(s, 0.1)
		layer.tick(0.0)
		seen[layer.src_of(j0)] = true
		drawn_moving = drawn_moving and (ranks.state[j0] != WarRanks.State.STEPPING or layer.anim_of(j0) == WarRankLayer.ANIM_WALK)
		last_pos = sq.rank_world(j0)
	t.check(seen.size() >= 3 and drawn_moving, "%s: the clip advances while the rank moves (%d cells in 0.6 s)" % [label, seen.size()])
	Dir._run(s, 0.5)
	t.check(ranks.stepping() == 0, "%s: the rows have all arrived after STEP_TIME" % label)
	var gap: float = (before[j0] as Vector2).distance_to(ranks.cur[j0])  # (in the squad's frame: it may still be wheeling)
	var want: float = (before[j0] as Vector2).distance_to(place0)
	t.check(want > 0.5 and absf(gap - want) < 0.05 and ranks.cur[j0].distance_to(place0) < 0.05, "%s: the first row behind closed up by one gap, no more and no less (%.2f of %.2f, %.2f off the place)" % [label, gap, want, ranks.cur[j0].distance_to(place0)])
	Dir._done(s)


## A wide company (the Battle Line, P14): the front man of a file falls, in the middle of the row and at its end; the man behind him in that file is in his place within 2 s, and no other file moves.
static func _step_up_wide(t, label: String, muster: CrusadeMuster, after: float) -> void:
	var s := Dir._world(1, [], muster)
	var d: CrusadeDirector = s.d
	Dir._run(s, after)
	var sq: WarSquad = (Comp.company(d, "left").squads as Array)[0]
	var files := sq.wide_files
	for f in [0, 3, files - 1]:
		var before := Comp.places(sq)
		var x: float = sq.lead().y - WarFormation.wide_slots(files, files)[f].x  # (facing west, across is -y)
		var place := Vector2(sq.lead().x, x)
		var who := _at(sq, place)
		var next := _at(sq, place + Vector2(WarFormation.BLOCK_GAP_Y, 0.0))
		var last := place + Vector2(WarFormation.BLOCK_GAP_Y * 2.0, 0.0)
		t.check(who != "" and next != "", "%s: file %d has a man in front and one behind him (%s, %s)" % [label, f, who, next])
		d._weapon_blow = true
		_fell(d, sq, who)
		d._weapon_blow = false
		Dir._run(s, 2.0)
		var off := INF
		for p in sq.members():
			off = minf(off, p.ground_pos.distance_to(place))
		sq.ranks_bounds()
		for i in sq.ranks.size():
			if sq.ranks.is_living(i):
				off = minf(off, sq.ranks.pos[i].distance_to(place))
		t.check(off < 0.15, "%s: file %d: 2 s after the fall a man stands in his place (%.2f off)" % [label, f, off])
		t.check(_was(sq, next, place), "%s: file %d: it is the man who stood behind him (%s, now %s)" % [label, f, next, _at(sq, place)])
		var after_ := Comp.places(sq)
		var gone := 0
		for g in before:
			var kept := false
			for h in after_:
				kept = kept or g.distance_to(h) < 0.02
			gone += 0 if kept or g.distance_to(last) < 0.02 else 1
		t.check(after_.size() == before.size() - 1 and gone == 0, "%s: file %d: only the last place of the file is empty now (%d others)" % [label, f, gone])
	Dir._done(s)


## Whose place `at` is: "f<id>" a fighter, "r<i>" a rank, "" nobody's.
static func _at(sq: WarSquad, at: Vector2) -> String:
	for p in sq.members():
		if sq.out_place(p) < 0 and sq.slot_of(p).distance_to(at) < 0.05:
			return "f%d" % p.get_instance_id()
	for i in sq.ranks.size():
		if sq.ranks.is_living(i) and sq.rank_world(i).distance_to(at) < 0.05:
			return "r%d" % i
	return ""


static func _fell(d: CrusadeDirector, sq: WarSquad, who: String) -> void:
	if who.begins_with("r"):
		d.hurt_rank(sq, int(who.substr(1)), 999.0, &"frenzy")
		return
	var p := instance_from_id(int(who.substr(1))) as Person
	sq.wake_man(p, false)
	p.hurt(99.0, null)


## Whether the man who was `who` holds the place `at` now: the same fighter, the same rank, or that rank woken into a fighter (his row is gone).
static func _was(sq: WarSquad, who: String, at: Vector2) -> bool:
	var now := _at(sq, at)
	return now == who or (who.begins_with("r") and now.begins_with("f") and not sq.ranks.is_living(int(who.substr(1))))


## A file with no ranks left takes the nearest file's front rank.
static func _borrowed_file(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var sq := _ranked(d, d.ours, "line")
	if sq == null or sq.ranks.files < 3:
		t.check(false, "borrowed file: a squad with at least 3 files of ranks")
		Dir._done(s)
		return
	var ranks := sq.ranks
	var f := 0
	var x: float = ranks.file_x(f)
	for j in ranks.size():
		if ranks.file_of(j) == f:
			ranks.kill(j)
	var want := -1
	var want_dx := INF
	for g in range(1, ranks.files):
		var dx := absf(ranks.file_x(g) - x)
		if ranks.front_of_file(g) >= 0 and dx < want_dx - 0.0001:
			want_dx = dx
			want = g
	var i := ranks.step_up_for(x)
	t.check(i >= 0 and ranks.file_of(i) == want and i == ranks.front_of_file(want), "a file with no ranks takes the nearest file's front rank (file %d, wanted %d)" % [ranks.file_of(i) if i >= 0 else -1, want])
	Dir._done(s)


## The fighter count of a squad stays what it was while ranks remain: every fighter who falls is replaced by the next look.
static func _count_holds(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var sq := _ranked(d, d.ours, "line", 8)
	if sq == null:
		t.check(false, "count: a squad with ranks")
		Dir._done(s)
		return
	var n0 := sq.front_count()
	var r0 := sq.ranks.count_alive()
	var members := sq.members()
	d._weapon_blow = true  # (a crusader's blow: our host is spared the god's own kills only)
	for k in 5:
		members[k].hurt(99.0, null)
	d._weapon_blow = false
	t.check(sq.front_count() == n0 - 5, "five fighters fell (%d of %d, ranks %d)" % [sq.front_count(), n0, r0])
	Dir._run(s, 0.6)
	t.check(sq.front_count() == n0 and sq.ranks.count_alive() == r0 - 5, "five ranks stepped up: the squad still fields %d fighters (%d), %d ranks left (%d)" % [n0, sq.front_count(), r0 - 5, sq.ranks.count_alive()])
	t.check(sq.alive_count() == n0 + r0 - 5, "the squad counts fighters and ranks (%d)" % sq.alive_count())
	Dir._done(s)


## A woken figure's stats equal a spawned figure's of the unit, for Halcyon's footman and crossbow and our spear.
static func _stats(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	for pair: Array in [[d.halcyon, "line"], [d.halcyon, "shoot"], [d.ours, "line"]]:
		var sq := _ranked(d, pair[0], pair[1], 3)
		if sq == null:
			t.check(false, "stats: a %s squad with ranks" % pair[1])
			continue
		var spawned: Person = sq.members()[0]
		var p := sq.step_up(int(sq._slot_of.get(spawned, 0)))
		t.check(p != null and _sum(sq, p) == _sum(sq, spawned), "a woken %s of side %d has a spawned man's stats (%s vs %s)" % [pair[1], sq.side, _sum(sq, p) if p != null else "none", _sum(sq, spawned)])
	Dir._done(s)


static func _sum(sq: WarSquad, p: Person) -> String:
	return "%.3f %.3f %.3f %.3f %d %d %d %s %.3f %.3f %s %d %d" % [p.health, p.fight_reach, p.fight_swing, p.pace, int(p.deathless.is_valid()), int(p.shot_layer != null),
		p.side, p.design_wanted, sq.blow_of(p), float(sq._sight.get(p, 0.0)), str(p.shot_kind), int(p.deathless_all), int(sq.role_of(p) == "")]


static func _remains(d: CrusadeDirector, s: Dictionary) -> Remains:
	var rem: Remains = d.crowd.remains
	if rem == null:
		rem = Remains.new().setup(s.field)
		d.crowd.remains = rem
	rem.enabled = true
	return rem


## One of our archers with no fighter in reach shoots the nearest rank of Halcyon's: the rank's health falls; its death leaves a remain and costs Halcyon one crusader's share.
static func _our_shot(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var rem := _remains(d, s)
	var host := _ranked(d, d.halcyon, "line", 6)
	var wall: WarSquad = d.wall_archers[0] if not d.wall_archers.is_empty() else null
	if host == null or wall == null:
		t.check(false, "our shot: a Halcyon squad with ranks and a wall squad")
		Dir._done(s)
		return
	var a: Person = wall.members()[0]
	var i := host.ranks.front_of_file(0)
	a.ground_pos = host.rank_world(i) + Vector2(2.0, 0.0)
	var blow := wall.blow_of(a)
	wall._aim_at_ranks(a, blow)
	t.check(wall._rank_aim.has(a.get_instance_id()), "our archer with no fighter in reach aims at a rank")
	var aim: Dictionary = wall._rank_aim.get(a.get_instance_id(), {})
	if aim.is_empty():
		Dir._done(s)
		return
	var tsq: WarSquad = aim.sq
	var ti := int(aim.i)
	var hp0 := blow * 20.0  # (more than one shot takes)
	tsq.ranks.hp[ti] = hp0
	wall._rank_shots(10.0)
	t.check(tsq.ranks.hp[ti] < hp0 and tsq.ranks.is_living(ti), "the shot hurts the rank (%.2f -> %.2f)" % [hp0, tsq.ranks.hp[ti]])
	tsq.ranks.hp[ti] = 0.001
	wall._rank_aim[a.get_instance_id()]["in"] = 0.0
	var theirs := d.morale.theirs
	var n := rem.all().size()
	var died_before := tsq.ranks.died
	wall._rank_shots(10.0)
	t.check(not tsq.ranks.is_living(ti) and tsq.ranks.died == died_before + 1, "a spent rank dies of the next shot")
	t.check(rem.all().size() == n + 1, "its death leaves a remain")
	t.near(d.morale.theirs, theirs - d.morale.per_crusader, 0.0001, "and costs Halcyon one crusader's share")
	Dir._done(s)


## Halcyon's crossbow with no fighter in reach shoots one of our ranks: the death is a militia death and a fallen believer.
static func _their_shot(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	_remains(d, s)
	var mine := _ranked(d, d.ours, "line", 6)
	var cs := _ranked(d, d.halcyon, "shoot", 1)
	if mine == null or cs == null:
		t.check(false, "their shot: our squad with ranks and a crossbow squad")
		Dir._done(s)
		return
	var c: Person = cs.members()[0]
	var i := mine.ranks.front_of_file(0)
	c.ground_pos = mine.rank_world(i) + Vector2(2.0, 0.0)
	cs._aim_at_ranks(c, cs.blow_of(c))
	var aim: Dictionary = cs._rank_aim.get(c.get_instance_id(), {})
	t.check(not aim.is_empty() and aim.sq.side == WarSquad.SIDE_OURS, "a crossbow with no fighter in reach aims at one of our ranks")
	if aim.is_empty():
		Dir._done(s)
		return
	var tsq: WarSquad = aim.sq
	var ti := int(aim.i)
	tsq.ranks.hp[ti] = 0.001
	var ours := d.morale.ours
	var lost := d._fallen_ours
	cs._rank_shots(10.0)
	t.check(not tsq.ranks.is_living(ti) and d._fallen_ours == lost + 1, "a rank of ours falls: a believer's loss on a win (%d)" % d._fallen_ours)
	t.near(d.morale.ours, ours - d.morale.per_militia, 0.0001, "and costs our host one militia share")
	Dir._done(s)


## A stone among ranks hurts those within its radius, and only those.
static func _stone(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	_remains(d, s)
	var sq := _ranked(d, d.ours, "line", 10)
	if sq == null:
		t.check(false, "stone: a squad with ranks")
		Dir._done(s)
		return
	var at := sq.rank_world(sq.ranks.front_of_file(0))
	var inside := sq.ranks_in_radius(at, 1.6)
	var all_hp := {}
	for j in sq.ranks.size():
		all_hp[j] = sq.ranks.hp[j]
	d._stone_hurts(at, 1.6, 0.5)
	var hurt_in := true
	for j in inside:
		hurt_in = hurt_in and (sq.ranks.hp[j] < float(all_hp[j]) or not sq.ranks.is_living(j))
	var hurt_out := false
	for j in sq.ranks.size():
		if not inside.has(j) and sq.ranks.hp[j] < float(all_hp[j]):
			hurt_out = true
	t.check(inside.size() >= 2 and hurt_in and not hurt_out, "a stone hurts the %d ranks within r and no others" % inside.size())
	Dir._done(s)


## Fighters all dead, ranks standing: the squad is not gone, the block keeps it, and the next look puts fighters back.
static func _not_gone(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var sq := _ranked(d, d.halcyon, "line", 8)
	if sq == null:
		t.check(false, "not gone: a Halcyon squad with ranks")
		Dir._done(s)
		return
	var block := d.block_of(sq)
	for p in sq.members():
		p.hurt(99.0, null)
	t.check(sq.living() == 0 and sq.alive_count() > 0, "every fighter fell, the ranks stand (%d)" % sq.alive_count())
	t.check(d.living([sq] as Array[WarSquad]) == sq.alive_count(), "the war's count includes the ranks")
	if block != null:
		block.step(0.1)
		t.check(block.has(sq) and block.alive_count() > 0, "the block does not release a squad that has ranks")
	Dir._run(s, 0.6)
	t.check(sq.front_count() > 0, "the next look raises fighters from the ranks (%d)" % sq.front_count())
	Dir._done(s)


## The bench heals ranks too.
static func _bench_heal(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var sq := _ranked(d, d.ours, "line", 6)
	if sq == null:
		t.check(false, "bench: a squad with ranks")
		Dir._done(s)
		return
	var i := sq.ranks.front_of_file(0)
	sq.ranks.hurt(i, 0.3)
	t.check(sq.ranks.hp[i] < sq.ranks.hp_full, "a rank was hurt")
	d._bench_step(0.1)
	t.check(is_equal_approx(sq.ranks.hp[i], sq.ranks.hp_full), "the bench heals it")
	Dir._done(s)


## A squad that turns takes its ranks with it: they are of our side and count as fled for Halcyon's morale.
static func _turned_ranks(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var sq := _ranked(d, d.halcyon, "line", 6)
	if sq == null:
		t.check(false, "turn: a squad with ranks")
		Dir._done(s)
		return
	var theirs := d.morale.theirs
	var n := sq.alive_count()
	d._turn(sq)
	t.check(sq.ranks.side == WarSquad.SIDE_OURS and d.ours.has(sq), "the ranks are ours")
	t.near(d.morale.theirs, theirs - 0.5 * d.morale.per_crusader * float(n), 0.001, "the whole squad, ranks too, counts as fled (%d)" % n)
	Dir._done(s)


## A rank wakes inside a column on a bend (the one path where the rank's place is on the trail, not lead plus facing): the woken man stands exactly where the rank was drawn, on the very cell.
static func _column_bend(t) -> void:
	var s := Dir._world(1, [], CrusadeMuster.make("aldermere", 198, 0, 7))
	var d: CrusadeDirector = s.d
	var sq: WarSquad = null
	var secs := 0.0
	while sq == null and secs < 80.0:
		Dir._run(s, 2.0)
		secs += 2.0
		for b in d.battalions:
			if b.members().is_empty() or b.arrangement() != WarBattalion.COLUMN:
				continue
			for m in b.members():
				# a member whose front rank stands past the trail's straight stretch: the trail has bent under his ranks
				if m.ranks != null and m.ranks.count_alive() >= 4 and m.front_count() >= 2 and m.rank_layer != null and m.rank_layer.in_trail() and b.straight_back() < b._back_of(m) and sq == null:
					sq = m
	t.check(sq != null, "a column on a bend with ranks is found within 80 s (%.0f s)" % secs)
	if sq == null:
		Dir._done(s)
		return
	var layer := sq.rank_layer
	layer.tick(0.016)
	var fallen: Person = sq.members()[0]
	var hole := int(sq._slot_of.get(fallen, 0))
	var i0 := sq.ranks.step_up_for(sq._tmpl[hole].x)
	t.check(i0 >= 0, "column on a bend: a rank stands behind the fallen man's file")
	var at0 := sq.rank_world(i0)
	var src0 := layer.src_of(i0)
	var p := sq.step_up(hole)
	t.check(p != null and sq.members().has(p), "column on a bend: step_up wakes a Person")
	if p != null:
		t.check(p.ground_pos.distance_to(at0) < 0.01, "column on a bend: he stands at the rank's drawn place on the trail (%.4f off)" % p.ground_pos.distance_to(at0))
		t.check(_cell(p) == src0, "column on a bend: he shows the very cell the rank showed (%s vs %s)" % [_cell(p), src0])
	Dir._done(s)


## Z1 review: the cap at the host's own share (no point a death set by hand). Once enough of Halcyon's fighters stand on the field for one cast to be worth more than
## CAST_CAP (CAST_CAP / per_crusader of them and one more), a cast felling that many takes exactly CAST_CAP.
static func _cast_cap_at_real_share(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	var field: EnemyField = s.field
	var need := ceili(WarMorale.CAST_CAP / d.morale.per_crusader) + 1
	var victims: Array[Person] = []
	for k in 24:  # (up to 120 s: the later waves come onto the field)
		Dir._run(s, 5.0)
		victims.clear()
		for sq in d.halcyon:
			if ["line", "hold", "shoot", "vanguard", "flank"].has(String(d._role[sq])) and not sq.offstage:
				for p in sq.members():
					if not p.parked and p.is_alive():
						victims.append(p)
		if victims.size() >= need:
			break
	t.check(victims.size() >= need, "the host's own share: %d of Halcyon's fighters on the field for a cast worth more than CAST_CAP (%d, per_crusader %.3f)" % [victims.size(), need, d.morale.per_crusader])
	if victims.size() < need:
		Dir._done(s)
		return
	for sq in d.halcyon:
		d._book_fallen(sq)  # (those a blade has felled since the last look are told now, not in the cast's 0.6 s)
	var start := d.morale.theirs
	var told := d._theirs_fallen
	var fl := {}
	for sq in d.halcyon:
		fl[sq.get_instance_id()] = sq._fled
	d.cast_begin("smite", victims[0].ground_pos)
	for k in need:
		field.kill(victims[k], &"smite")
	var felled := 0  # (the sanctum's ward may spare one of them)
	for k in need:
		felled += 0 if is_instance_valid(victims[k]) and victims[k].is_alive() else 1
	Dir._run(s, 0.6)
	var blades := d._theirs_fallen - told - felled  # (two rows fight, so a blade may fell a man in the same 0.6 s: counted apart, each at his own share, uncapped)
	for sq in d.halcyon:
		if int(fl[sq.get_instance_id()]) != sq._fled:
			print("DBG fled %s %d -> %d" % [str(d._role[sq]), fl[sq.get_instance_id()], sq._fled])
	print("DBG cast at %.1f, victims %d, theirs %.3f -> %.3f, blades %d" % [d.elapsed, victims.size(), start, d.morale.theirs, blades])
	var want := WarMorale.CAST_CAP + float(blades) * d.morale.per_crusader
	t.check(float(felled) * d.morale.per_crusader > WarMorale.CAST_CAP and blades >= 0 and absf(start - d.morale.theirs - want) < 0.01, "at the host's own share one cast felling %d takes exactly CAST_CAP, and each of the %d a blade felled his own share (%.3f, %.3f expected)" % [felled, blades, start - d.morale.theirs, want])
	Dir._done(s)


## One cast's deaths through the real director path (_on_killed books the cast, _look takes the fallen into morale): exactly CAST_CAP, a second cast takes its own CAST_CAP, and a blade's death after the cast is never capped.
static func _cast_through_director(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	var field: EnemyField = s.field
	Dir._run(s, 1.0)
	var victims: Array[Person] = []
	for sq in d.halcyon:
		if ["line", "hold", "shoot", "vanguard", "flank"].has(String(d._role[sq])) and not sq.offstage:  # (CW4 A4: the later waves wait beyond the map's edge, where no cast reaches)
			for p in sq.members():
				if not p.parked:
					victims.append(p)
	var cap := WarMorale.CAST_CAP
	d.morale.per_crusader = 1.0  # (Z1: CAST_CAP is 25, more than the 68 fighters on the field at 1 s are worth in two casts at the host's own share; a point a death keeps the cases)
	var each := clampi((victims.size() - 1) / 2, ceili(cap / d.morale.per_crusader) + 1, 45)  # (CW4 A4 fix 1: 45 a cast as on f41d7881 where the field holds them; at 1 s it holds only wave 1's fighters, the later waves wait beyond the edge, and never fewer than one man more than the cap's worth)
	t.check(victims.size() >= 2 * each + 1, "a cast has fighters to fell (%d, two casts of %d and a blade's)" % [victims.size(), each])
	if victims.size() < 2 * each + 1:
		Dir._done(s)
		return
	var start := d.morale.theirs
	d.cast_begin("smite", victims[0].ground_pos)
	for k in each:
		field.kill(victims[k], &"smite")
	Dir._run(s, 0.6)
	t.check(is_equal_approx(start - d.morale.theirs, cap), "one cast felling %d takes exactly CAST_CAP (%.3f of %.1f)" % [each, start - d.morale.theirs, cap])
	d.cast_begin("smite", victims[each].ground_pos)
	for k in range(each, 2 * each):
		field.kill(victims[k], &"smite")
	Dir._run(s, 0.6)
	t.check(is_equal_approx(start - d.morale.theirs, 2.0 * cap), "a second cast takes its own CAST_CAP (%.3f)" % (start - d.morale.theirs))
	var before := d.morale.theirs
	d._weapon_blow = true
	var blade: Person = null
	for p in victims.slice(2 * each):
		if is_instance_valid(p) and p.is_alive():
			blade = p
			break
	if blade != null:
		field.kill(blade, &"frenzy")
	d._weapon_blow = false
	Dir._run(s, 0.6)
	t.check(blade != null and is_equal_approx(before - d.morale.theirs, d.morale.per_crusader), "a blade's death after the cast is never capped (%.3f, one death %.3f)" % [before - d.morale.theirs, d.morale.per_crusader])
	Dir._done(s)


## A fighter whose body is taken off the field before his squad looks round (a power or a crack swallows him) is a fallen man like any other: a rank fills his place, nobody finds the place still held, and his death
## counts under the cast that killed him.
static func _freed_body(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var sq := _ranked(d, d.ours, "line", 8)
	if sq == null:
		t.check(false, "freed body: a squad with ranks")
		Dir._done(s)
		return
	var n0 := sq.front_count()
	var r0 := sq.ranks.count_alive()
	var slots0: Array = sq._slot_of.values()
	slots0.sort()
	d._weapon_blow = true
	for p: Person in sq.members().slice(0, 3):
		p.hurt(99.0, null)
		_take_off(d, p)
	d._weapon_blow = false
	sq._look()
	t.check(sq.front_count() == n0 and sq.ranks.count_alive() == r0 - 3, "three fighters whose bodies are gone at once are replaced from the ranks (%d of %d fighters, %d ranks left of %d)" % [sq.front_count(), n0, sq.ranks.count_alive(), r0])
	var stale := 0
	for pv: Variant in sq._slot_of.keys():
		stale += 0 if is_instance_valid(pv) else 1
	Dir._run(s, 0.6)
	var slots1: Array = sq._slot_of.values()
	slots1.sort()
	t.check(stale == 0 and slots1 == slots0, "and hold every place of the squad again (%d places still held by men who are gone)" % stale)
	var victims: Array[Person] = []
	for h in d.halcyon:
		if ["line", "hold", "shoot", "vanguard", "flank"].has(String(d._role[h])):
			for p in h.members():
				if victims.size() < 45:
					victims.append(p)
	d.morale.per_crusader = 1.0  # (Z1: 45 deaths at the host's own share are less than CAST_CAP 25; a point a death keeps the case)
	var start := d.morale.theirs
	d.cast_begin("smite", victims[0].ground_pos)
	for p in victims:
		(s.field as EnemyField).kill(p, &"smite")
		_take_off(d, p)
	Dir._run(s, 0.6)
	t.check(victims.size() == 45 and is_equal_approx(start - d.morale.theirs, WarMorale.CAST_CAP), "one cast felling 45 whose bodies are gone at once takes CAST_CAP too (%.3f of %.1f)" % [start - d.morale.theirs, WarMorale.CAST_CAP])
	t.check(d._death_cast.is_empty(), "and leaves nothing in the cast's book (%d)" % d._death_cast.size())
	Dir._done(s)


## A figure released (handed over, climbed down into the town) after he was freed already is no death of the squad: the next look that reaps books only the one who fell.
static func _released_when_freed(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var sq := _ranked(d, d.ours, "line", 8)
	if sq == null:
		t.check(false, "released when freed: a squad with ranks")
		Dir._done(s)
		return
	sq._look()
	sq.take_fallen()
	var men := sq.members()
	var gone: Array = [men[0], men[1]]  # (untyped: the second is a freed man when it is handed over)
	var fell: Person = men[2]
	_take_off(d, men[1])
	sq.release_figures(gone)
	t.check(sq._roll.size() == men.size() - 2, "the roll holds the figures that are left, the freed one is off it (%d of %d)" % [sq._roll.size(), men.size() - 2])
	_take_off(d, fell)
	sq._look()
	t.check(sq.take_fallen().size() == 1, "the next look books the man who fell and not the one who was released")
	Dir._done(s)


## One man is released and another falls between two looks, both freed already: the fall is booked, once, as the man who fell.
static func _released_beside_the_fallen(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var sq := _ranked(d, d.ours, "line", 8)
	if sq == null:
		t.check(false, "released beside the fallen: a squad with ranks")
		Dir._done(s)
		return
	sq._look()
	sq.take_fallen()
	var men := sq.members()
	var fell := men[1].get_instance_id()
	var let_go := men[2].get_instance_id()
	sq._roll[fell]["role"] = "banner"
	var gone: Array = [men[2]]  # (untyped: he is a freed man when he is handed over)
	_take_off(d, men[1])
	_take_off(d, men[2])
	sq.release_figures(gone)
	t.check(sq._roll.has(fell) and not sq._roll.has(let_go) and sq._members.size() == men.size() - 1, "the man released is off the roll, the man who fell is on it")
	sq._look()
	var booked := sq.take_fallen()
	t.check(booked.size() == 1 and int(booked[0].id) == fell and str(booked[0].role) == "banner", "the next look books the man who fell, by his own role (%s)" % [booked])
	# Handing men to another squad with a fallen man's place still empty loses no fall either.
	men = sq.members()
	fell = men[1].get_instance_id()
	_take_off(d, men[1])
	var other := _ranked(d, d.halcyon, "line", 8)
	var sent := sq.hand_to(other, 2)
	sq._look()
	booked = sq.take_fallen()
	t.check(sent.size() == 2 and booked.size() == 1 and int(booked[0].id) == fell, "and so when others are handed over before that look (%d sent, %s)" % [sent.size(), booked])
	Dir._done(s)


## The roll and the members out of step with each other (another order, a man missing from the roll): the one who is released leaves the roll, alive or freed, and nobody else does.
static func _released_out_of_order(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var sq := _ranked(d, d.ours, "line", 8)
	if sq == null:
		t.check(false, "released out of order: a squad with ranks")
		Dir._done(s)
		return
	sq._look()
	sq.take_fallen()
	var men := sq.members()
	var first := men[0].get_instance_id()
	var row: Dictionary = sq._roll[first]
	sq._roll.erase(first)
	sq._roll[first] = row  # (the first man is the last of the roll now: every other id has moved up one)
	var living := men[2].get_instance_id()
	sq.release_figures([men[2]])
	t.check(not sq._roll.has(living) and sq._roll.size() == men.size() - 1 and sq._members.size() == men.size() - 1, "the man released is off the roll whatever its order (%d on it, %d members)" % [sq._roll.size(), sq._members.size()])
	var freed := men[4].get_instance_id()
	var gone: Array = [men[4]]  # (untyped: he is a freed man when he is handed over)
	_take_off(d, men[4])
	sq.release_figures(gone)
	t.check(not sq._roll.has(freed) and sq._roll.size() == men.size() - 2, "and so is one who was freed first (%d on it)" % sq._roll.size())
	sq._look()
	t.check(sq.take_fallen().is_empty(), "nobody is booked as fallen for it")
	men = sq.members()
	sq._roll.erase(men[1].get_instance_id())  # (a man the roll never had)
	var last := men[men.size() - 1]
	sq.release_figures([last])
	t.check(not sq._members.has(last) and not sq._roll.has(last.get_instance_id()) and sq._roll.size() == men.size() - 2, "with a man missing from it the last of the members still finds his own row (%d on it)" % sq._roll.size())
	Dir._done(s)


## The body of `p` leaves the field and is freed.
static func _take_off(d: CrusadeDirector, p: Person) -> void:
	d.crowd._field.remove(p)
	d.crowd.soldiers.erase(p)
	d.crowd.citizens.erase(p)
	p.free()


## A squad that has broken (or runs) wakes no one: its holes are dropped and its ranks stay ranks.
static func _no_wake_broken(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var sq := _ranked(d, d.ours, "line", 8)
	if sq == null:
		t.check(false, "broken: a squad with ranks")
		Dir._done(s)
		return
	var r0 := sq.ranks.count_alive()
	sq._broken = true
	d._weapon_blow = true
	sq.members()[0].hurt(99.0, null)
	d._weapon_blow = false
	sq._look()
	sq._fill_holes()
	t.check(sq.ranks.count_alive() == r0 and sq._holes.is_empty(), "a broken squad wakes no rank and keeps no hole (%d of %d ranks)" % [sq.ranks.count_alive(), r0])
	sq._broken = false
	Dir._done(s)


## A figure of a squad strikes once a swing, whatever foe each look finds nearest to him: an order to another foe is no free blow (a crowd that jostles changed the nearest at almost every look, and thirty archers struck like two hundred).
static func _swing_carries(t) -> void:
	var s := Rig._world()
	var mine: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(1)], Vector2(0.0, -20.0))
	var them: WarSquad = Rig._squad(s, WarSquad.SIDE_HALCYON, [Rig._melee("H1", "crusader_footman", 2)], Vector2(4.0, -20.0), 1)
	var me: Person = mine.members()[0]
	me.ground_pos = Vector2(0.0, -20.0)
	me._sync_position()
	var foes := them.members()
	var side := -1.0
	for q in foes:
		q.health = 500.0
		q.hold_pace(Rig.PIN, 0.0)
		q.ground_pos = Vector2(0.5, -20.0 + 0.2 * side)
		q._sync_position()
		side = 1.0
	var blow := 0.5
	var secs := 12.0
	var hp0 := foes[0].health + foes[1].health
	var steps := roundi(secs / Rig.DT)
	var look := roundi(WarSquad.LOOK / Rig.DT)
	for i in steps:
		if i % look == 0:
			me.fight(foes[(i / look) % 2], 30.0, blow, Person.FightRule.TARGET_ONLY, 8.0)
		Person.frame_no += 1
		me.frame(Rig.DT)
	var blows := (hp0 - foes[0].health - foes[1].health) / blow
	var most := secs / me.fight_swing + 1.0
	t.check(blows <= most + 0.01, "a figure sent from one foe to the other at every look strikes no oftener than his swing (%.0f blows in %.0f s, at most %.1f)" % [blows, secs, most])
	t.check(blows >= most * 0.5, "and he does strike (%.0f blows)" % blows)
	Rig._done(s)


## An archer who has just loosed at a fighter waits out his swing before he looses at a rank.
static func _swing_carries_to_a_rank(t) -> void:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var host := _ranked(d, d.halcyon, "line", 6)
	var wall: WarSquad = d.wall_archers[0] if not d.wall_archers.is_empty() else null
	if host == null or wall == null:
		t.check(false, "the swing before a rank: a Halcyon squad with ranks and a wall squad")
		Dir._done(s)
		return
	var a: Person = wall.members()[0]
	a.ground_pos = host.rank_world(host.ranks.front_of_file(0)) + Vector2(2.0, 0.0)
	a.shoot_at_point(a.ground_pos + Vector2(-1.0, 0.0))
	wall._aim_at_ranks(a, wall.blow_of(a))
	var wait := float((wall._rank_aim.get(a.get_instance_id(), {}) as Dictionary).get("in", -1.0))
	t.near(wait, a.fight_swing, 0.001, "an archer who has just loosed waits his swing before he looses at a rank (%.2f s)" % wait)
	Dir._done(s)
