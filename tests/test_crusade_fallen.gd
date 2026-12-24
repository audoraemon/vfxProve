extends RefCounted
## Crusade War 4, the final review's I-1: every man of Halcyon's who falls costs the spirit what a death costs, once, wherever he stood: in a column of ranks killed whole (it leaves the books at once),
## in one that falls in behind its block, in a squad that turns. And the squads' books hold nobody who is gone (a rank place, a role, a name).

const Dir := preload("res://tests/test_crusade_director.gd")
const GH := preload("res://tests/test_crusade_great_host.gd")


static func run(t) -> void:
	_column_by_one_cast(t)
	_column_falls_in(t)
	_squad_turns(t)
	_runners_die_as_they_turn(t)
	await _off_the_map(t)
	_lost_man_taken_in(t)
	_no_dead_in_the_books(t)


## A battle stepped until a column of ranks stands on the map whole; "col" is that column.
static func _with_column() -> Dictionary:
	var s := Dir._world(1)
	var d: CrusadeDirector = s.d
	for i in 1500:
		Dir._run(s, Dir.DT)
		for sq in d.halcyon:
			if String(d._role[sq]) == "column" and not sq.offstage and not sq.coming() and sq.alive_count() > 60:
				s["col"] = sq
				return s
	return s


## The largest squad of Halcyon's footmen on the map.
static func _foot(d: CrusadeDirector) -> WarSquad:
	var best: WarSquad = null
	for sq in d.halcyon:
		if String(d._role[sq]) == "line" and sq.ranks != null and not sq.offstage and (best == null or sq.alive_count() > best.alive_count()):
			best = sq
	return best


static func _all(d: CrusadeDirector) -> int:
	return d.living(d.halcyon) + GH._late_group(d) + d.fallen_theirs() + d.gone_home()


## One cast of the god's that fells `most` of `sq`'s men (all of them by default) in one stroke; how many fell.
static func _cast(s: Dictionary, sq: WarSquad, most := 9999) -> int:
	var d: CrusadeDirector = s.d
	var field: EnemyField = s.field
	d.cast_begin("ember", sq.lead())
	if sq.ranks != null and sq.ranks.count_alive() > 0:
		field.wake_rect(sq.ranks_bounds().grow(0.1))
	var n := 0
	for p in sq.members():
		if n < most and not p.parked and field.kill(p, &"fire", p.ground_pos):
			n += 1
	return n


## What `n` deaths by one cast cost Halcyon's spirit.
static func _price(d: CrusadeDirector, n: int) -> float:
	return minf(float(n) * d.morale.per_crusader, WarMorale.CAST_CAP)


## A column killed whole costs what its men cost anywhere: by one cast the cast's cap; and the last ten of a column what ten of a block cost.
static func _column_by_one_cast(t) -> void:
	var s := _with_column()
	var d: CrusadeDirector = s.d
	var col: WarSquad = s.get("col")
	var total := d.muster.total(CrusadeMuster.CRUSADE_SIDE)
	var was := d.morale.theirs
	var fell := d.fallen_theirs()
	var n := _cast(s, col)
	Dir._run(s, 1.0)
	t.check(n > 60 and not d.halcyon.has(col), "one cast fells a whole column (%d men) and it is no more" % n)
	t.near(was - d.morale.theirs, _price(d, n), 0.01, "and costs Halcyon the cast's cap, as the same men would anywhere")
	t.check(d.fallen_theirs() - fell == n and _all(d) == total, "they are all among the fallen (%d of %d; %d of the muster's %d)" % [d.fallen_theirs() - fell, n, _all(d), total])
	Dir._done(s)

	var cost := {}
	for kind: String in ["column", "line"]:
		s = _with_column()
		d = s.d
		var sq: WarSquad = s.get("col") if kind == "column" else _foot(d)
		var first := _cast(s, sq, sq.alive_count() - 10 if kind == "column" else 0)
		if kind == "column":
			Dir._run(s, 1.0)
		was = d.morale.theirs
		fell = d.fallen_theirs()
		var last := _cast(s, sq, 10)
		Dir._run(s, 1.0)
		cost[kind] = was - d.morale.theirs
		t.check(last == 10 and d.fallen_theirs() - fell == 10 and d.halcyon.has(sq) == (kind == "line"), "ten of a %s fall (%d, %d counted; %d before them)" % [kind, last, d.fallen_theirs() - fell, first])
		Dir._done(s)
	t.near(float(cost.column), float(cost.line), 0.01, "the last ten of a column cost what ten of a block cost")


## Men felled just before their column falls in are told as it does, and no man is told twice.
static func _column_falls_in(t) -> void:
	var s := _with_column()
	var d: CrusadeDirector = s.d
	var col: WarSquad = s.get("col")
	var total := d.muster.total(CrusadeMuster.CRUSADE_SIDE)
	var was := d.morale.theirs
	var fell := d.fallen_theirs()
	var n := _cast(s, col, 20)
	d._join(col, d._column_for[col])
	t.near(was - d.morale.theirs, _price(d, n), 0.01, "%d men felled as their column falls in cost their deaths" % n)
	Dir._run(s, 1.0)
	t.near(was - d.morale.theirs, _price(d, n), 0.01, "once")
	t.check(n == 20 and d.fallen_theirs() - fell == n and _all(d) == total, "and stand among the fallen (%d of %d; %d of the muster's %d)" % [d.fallen_theirs() - fell, n, _all(d), total])
	Dir._done(s)


## Men felled just before their squad turns fell for Halcyon; only the living turn.
static func _squad_turns(t) -> void:
	var s := _with_column()
	var d: CrusadeDirector = s.d
	var sq := _foot(d)
	var total := d.muster.total(CrusadeMuster.CRUSADE_SIDE)
	var was := d.morale.theirs
	var n := _cast(s, sq, 7)
	var left := sq.alive_count()
	d._turn(sq)
	t.near(was - d.morale.theirs, _price(d, n) + 0.5 * d.morale.per_crusader * float(left), 0.01, "%d felled as their squad turns cost their deaths, the %d who turn half of one each" % [n, left])
	Dir._run(s, 1.0)
	t.check(n == 7 and _all(d) == total, "and nobody is missing from Halcyon's count (%d of %d)" % [_all(d), total])
	Dir._done(s)


## Men who ran, and paid their half of a death for it, are felled just before their squad turns: their deaths cost what any man's does, not half of one more.
static func _runners_die_as_they_turn(t) -> void:
	var s := _with_column()
	var d: CrusadeDirector = s.d
	var sq := _foot(d)
	var was := d.morale.theirs
	for p: Person in sq.members().slice(0, 5):
		p.panic(p.ground_pos + Vector2(1.0, 0.0), 6.0, &"test")
	Dir._run(s, 0.6)
	var half := d.morale.per_crusader * 0.5
	var run := sq.members().filter(func(p: Person) -> bool: return WarSquad.flees(p))
	t.check(run.size() >= 1 and int(d._fled.get(sq, 0)) == run.size(), "(men of a squad run, those no banner holds: %d, %d counted)" % [run.size(), int(d._fled.get(sq, 0))])
	t.near(was - d.morale.theirs, half * float(run.size()), 0.01, "each costs half a death")
	d.cast_begin("ember", sq.lead())
	for p: Person in run:
		(s.field as EnemyField).kill(p, &"fire", p.ground_pos)
	var left := sq.alive_count()
	d._turn(sq)
	t.near(was - d.morale.theirs, _price(d, run.size()) + half * float(left), 0.01, "felled as their squad turns they cost their deaths, the %d who turn half of one each" % left)
	Dir._done(s)


## Men who flee off the map with Halcyon's spirit low are lost to it once: neither before their squads look nor after is any of them missing or counted twice.
static func _off_the_map(t) -> void:
	var s := _with_column()
	var d: CrusadeDirector = s.d
	var total := d.muster.total(CrusadeMuster.CRUSADE_SIDE)
	var sq := _foot(d)
	var fell := d.fallen_theirs()
	var run := sq.members().slice(0, 4)
	for p: Person in run:
		p.mind = Person.Mind.PANIC
		p.ground_pos = Vector2(d.field.west_edge() + 1.0, p.ground_pos.y)
	run.clear()
	d.morale.theirs = CrusadeDirector.LEAVE_MORALE - 5.0
	d._leave_field()
	await t.process_frame  # (their bodies go with the frame)
	t.check(_all(d) == total, "four men gone off the map: nobody is missing or counted twice (%d of %d)" % [_all(d), total])
	Dir._run(s, 0.5)
	t.check(d.fallen_theirs() - fell == 4 and _all(d) == total, "nor once their squad has looked (%d lost; %d of %d)" % [d.fallen_theirs() - fell, _all(d), total])
	Dir._done(s)


## A man out of a column's ranks whose body is gone before the column falls in: the place kept for him closes, and his fall is told once.
static func _lost_man_taken_in(t) -> void:
	var s := _with_column()
	var d: CrusadeDirector = s.d
	var col: WarSquad = s.get("col")
	var to: Variant = d._column_for[col]
	var blk: WarSquad = (to as WarBattalion).members()[0] if to is WarBattalion else to
	var total := d.muster.total(CrusadeMuster.CRUSADE_SIDE)
	var p: Person = d.war_host.wake(col, 3, WarSquad.Wake.POWER)
	(s.field as EnemyField).remove(p)
	(s.crowd as Crowd).soldiers.erase(p)
	d._fig.erase(p)
	p.free()
	var outs := blk.ranks.count_out()
	var list := PackedInt32Array()
	for i in col.ranks.size():
		if col.ranks.is_living(i) or col.ranks.state[i] == WarRanks.State.OUT:
			list.append(i)
	blk.take_in(col, list)
	t.check(blk.ranks.count_out() == outs, "no place is kept for a man who is gone (%d kept, %d before)" % [blk.ranks.count_out(), outs])
	d._drop_column(col)
	Dir._run(s, 1.0)
	t.check(_all(d) == total, "and his fall is told once (%d of %d)" % [_all(d), total])
	Dir._done(s)


## After a cast has felled men (their bodies kept or freed), no squad's book of roles, units and names holds anybody but its men.
static func _no_dead_in_the_books(t) -> void:
	var s := _with_column()
	var d: CrusadeDirector = s.d
	var sq := _foot(d)
	var n := _cast(s, sq, 5)
	var ours: WarSquad = null
	for q in d.ours:
		if String(d._role[q]) == "line":
			ours = q
	ours.wake_all_rest()  # (a man at rest is not on the field)
	var named := ours.members()[0]
	ours.name_figure(named, 7)
	named.blow_side = WarSquad.SIDE_HALCYON  # (a crusader's blade)
	(s.field as EnemyField).kill(named, &"frenzy", Vector2.INF)
	var gone := ours.members()[0]
	ours.name_figure(gone, 8)
	(s.field as EnemyField).remove(gone)
	(s.crowd as Crowd).soldiers.erase(gone)
	d._fig.erase(gone)
	gone.free()
	Dir._run(s, 1.0)
	for q: WarSquad in [sq, ours]:
		var men := q.members().size()
		t.check(q._role.size() == men and q._unit.size() == men, "a squad's books of roles and units hold its %d men and nobody else (%d, %d; %d felled)" % [men, q._role.size(), q._unit.size(), n])
	t.check(ours.named.is_empty() and d._named_fell.has(7) and d._named_fell.has(8), "the names of the fallen leave the book, and both falls were told (%d left, %s)" % [ours.named.size(), str(d._named_fell)])
	Dir._done(s)
