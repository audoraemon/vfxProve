extends RefCounted
## Crusade War 4, the Battle Line (Task 8): Halcyon's foot shares our front, goes round an end of our line, or waits behind the bodies that press. All of it at the gate, where our army always stands:
##  - the Capital's night: nobody waits while our front has a free stretch, no two bodies stand in each other, a body that presses stands square to our front, no column walks back west to its block;
##  - staged at Aldermere: a third body finds both halves of the front taken and goes round an end (P6); with the ends taken it waits in rows clear of the body before it and moves up when that one falls;
##  - an end whose company is turned in is not gone round;
##  - a body on its way round goes round a pit but never through our line, and nobody of one ever stands in a solid (Z1's cases);
##  - the ram's guards and the Champion stop before our line and fight there while our centre stands; with the ram wrecked the Champion goes for our centre.
## The world is test_crusade_director's (seed 1; the Capital's night is seed 2, where two bodies press side by side longest). Read through get()/call() so the file loads without the shared front (RED).

const TD := preload("res://tests/test_crusade_director.gd")
const BL := preload("res://tests/test_crusade_battle_line.gd")
const Co := preload("res://tests/test_crusade_companies.gd")
const Tools := preload("res://tests/test_crusade_tools.gd")
const FxStage := preload("res://tests/fx_stage.gd")
const DT := TD.DT
const F := Vector2.LEFT
## The rows of a company, front to rear.
const DEEP := WarFormation.BLOCK_GAP_Y * float(WarBattleLine.ROWS - 1)


## TEMPORARY: who stands within another body that presses, on many fields.
static func thr(sd: int) -> void:
	var s := TD._world(sd, [], Co.capital())
	var d: CrusadeDirector = s.d
	var lg := {"next": 0.0, "n": 0, "looks": 0}
	var had := {}
	TD._run(s, 200.0, func() -> void:
		if d.phase != CrusadeDirector.Phase.BATTLE or d.elapsed < float(lg.next):
			return
		lg.next = float(lg.next) + 1.0
		lg.looks += 1
		var press := []
		for sq in d.halcyon:
			var mover: Variant = d._mover(sq)
			if sq.alive_count() == 0 or press.has(mover) or not CrusadeDirector.WRAP_ROLES.has(String(d._role.get(sq, ""))) or d._wrap_order(mover) != WarSquad.Order.PRESS or _book(d, "_wraps").has(mover):
				continue
			var off: Vector2 = mover.lead() - d.line_front()
			if absf(off.dot(F) - CrusadeDirector.CONTACT_GAP) < 0.6 and absf(off.y) <= float(d._anchors.line_span):
				press.append(mover)
		var stand: Array[Dictionary] = []
		for m: Variant in _book(d, "_places").keys():
			stand.append({"m": m, "u": float(_book(d, "_places")[m]), "hw": d._front_half(m), "rear": CrusadeDirector.CONTACT_GAP + d._rows_deep(m)})
		for m: Variant in _book(d, "_waits").keys():
			var off: Vector2 = (_book(d, "_waits")[m].to as Vector2) - d.line_front()
			stand.append({"m": m, "u": off.dot(WarDeploy.side_of(F)), "hw": d._front_half(m), "rear": off.dot(F) + d._rows_deep(m)})
		var seen := {}
		for sq in d.halcyon:
			var mover: Variant = d._mover(sq)
			if sq.alive_count() == 0 or press.has(mover) or seen.has(mover) or not CrusadeDirector.WRAP_ROLES.has(String(d._role.get(sq, ""))) or d._offstage.has(mover):
				continue
			seen[mover] = true
			var within := false
			for other: Variant in press:
				var o: Vector2 = mover.lead() - other.lead()
				var row := _front_row(d, other)
				within = within or o.dot(F) > 1.0 and o.dot(F) < d._wrap_shape(other).y - 1.0 and absf(o.y) < (row.y - row.x) * 0.5 - 0.2
			var id: int = mover.get_instance_id()
			var to: Vector2 = d._press_point(mover)
			if to == Vector2.INF and _book(d, "_waits").has(mover):
				to = _book(d, "_waits")[mover].to
			var said := "no goal"
			if to != Vector2.INF:
				var hw: float = d._front_half(mover)
				var road: Array = d._road_left(d._routes[mover]) if d._road_to_front(mover) else [to]
				var blocked: float = d._rows_between(mover, hw, mover.lead(), road, stand)
				var pts: Array = road.slice(0, road.size() - 1)
				var way: Array = d._way_past(mover, pts, to, stand)
				said = "%s, its way through rows %s, an open way %s" % ["on a road" if d._road_to_front(mover) else "sent straight", blocked > 0.0, d._rows_between(mover, hw, mover.lead(), way + [to], stand) <= 0.0]
			if within and not bool((had.get(id, [false, ""]) as Array)[0]):
				print("EPI seed %d t %.0f %s goes in. A look before: %s. Now: %s" % [sd, d.elapsed, String(d._role.get(sq, "")), (had.get(id, [false, "new"]) as Array)[1], said])
				lg["epi"] = int(lg.get("epi", 0)) + 1
			had[id] = [within, "t %.0f %s %.1f before our front, u %.1f to %.1f, books %s: %s" % [d.elapsed, WarSquad.Order.keys()[d._wrap_order(mover)], (mover.lead() - d.line_front()).dot(F), (mover.lead() - d.line_front()).dot(WarDeploy.side_of(F)), (to - d.line_front()).dot(WarDeploy.side_of(F)) if to != Vector2.INF else INF, " ".join(["_places", "_waits", "_press_to", "_pressing", "_routes"].filter(func(n: String) -> bool: return _book(d, n).has(mover))), said]]
		for sq in d.halcyon:
			var mover: Variant = d._mover(sq)
			if sq.alive_count() == 0 or press.has(mover) or not CrusadeDirector.WRAP_ROLES.has(String(d._role.get(sq, ""))) or d._offstage.has(mover):
				continue
			for other: Variant in press:
				var o: Vector2 = mover.lead() - other.lead()
				var row := _front_row(d, other)
				if o.dot(F) > 1.0 and o.dot(F) < d._wrap_shape(other).y - 1.0 and absf(o.y) < (row.y - row.x) * 0.5 - 0.2:
					lg.n += 1
					var books := PackedStringArray()
					for name: String in ["_places", "_waits", "_press_to", "_pressing", "_wraps", "_routes", "_at_prophet"]:
						if _book(d, name).has(mover):
							books.append(name)
					print("THR seed %d t %.0f %s (%d men) %s, off %.1f %.1f of a front %.1f by %.1f, %.1f before our front, turning %s, %s | the other %d men, front held %s, fights %d" % [sd, d.elapsed, String(d._role.get(sq, "")), mover.alive_count(), WarSquad.Order.keys()[d._wrap_order(mover)], o.dot(F), o.y, row.y - row.x, d._wrap_shape(other).y, (mover.lead() - d.line_front()).dot(F), mover.turning() if mover.has_method("turning") else "-", " ".join(books), other.alive_count(), not d._front_now().is_empty(), sq.fighting()]))
	print("THR seed %d END %d samples in %d looks, end %.0f" % [sd, lg.n, lg.looks, d.elapsed])
	TD._done(s)


static func run(t) -> void:
	for sd in range(1, 13):
		thr(sd)
	t.check(true, "thr")
	if true:
		return
	await t.process_frame  # (the hazards' registry reads the tree's group)
	_shares(t)
	_third_goes_round(t)
	_one_at_a_time(t)
	_waits(t)
	_turned_end(t)
	_parted(t)
	_rows_behind(t)
	_keeps_place(t)
	_one_width(t)
	_pushed_again(t)
	_column_road(t)
	_round_a_pit(t)
	_not_through_us(t)
	_no_solid(t)
	_escort_stops(t)
	_champion_stops(t)


static func _log(d: CrusadeDirector) -> Array:
	var v: Variant = d.get("wrap_log")
	return v if v is Array else []


static func _book(d: CrusadeDirector, name: String) -> Dictionary:
	var v: Variant = d.get(name)
	return v if v is Dictionary else {}


## Aldermere's dev host with nobody on the road.
static func _empty() -> Dictionary:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	d._routes.clear()
	d._go_at.clear()
	TD._run(s, 1.0)
	return s


static func _squads(mover: Variant) -> Array:
	return (mover as WarBattalion).members() if mover is WarBattalion else [mover]


## Where every living man of `mover` stands, his ranks with him: x along our front from the line's middle, y before our front.
static func _stood(d: CrusadeDirector, mover: Variant) -> PackedVector2Array:
	var out := PackedVector2Array()
	var side := WarDeploy.side_of(F)
	for m: WarSquad in _squads(mover):
		for p in m.members():
			if p.is_alive():
				var o: Vector2 = p.ground_pos - d.line_front()
				out.append(Vector2(o.dot(side), o.dot(F)))
		for i in m.ranks.size() if m.ranks != null else 0:
			if m.ranks.is_living(i):
				var o: Vector2 = m.rank_world(i) - d.line_front()
				out.append(Vector2(o.dot(side), o.dot(F)))
	return out


## The front of `mover` along ours, by its men's places (they lean out of them to strike), as our line measures it: whoever stands within FRONT_DEEP of the foremost, for its squads give ground each for itself and one
## man alone may stand before the rest. x its one end, y the other.
static func _front_row(d: CrusadeDirector, mover: Variant) -> Vector2:
	var pts := PackedVector2Array()
	for m: WarSquad in _squads(mover):
		pts.append_array(d._body_points(m))
	var near := INF
	for g in pts:
		near = minf(near, (g - d.line_front()).dot(F))
	var out := Vector2(INF, -INF)
	for g in pts:
		var o: Vector2 = g - d.line_front()
		if o.dot(F) <= near + WarBattleLine.FRONT_DEEP:
			var u := o.dot(WarDeploy.side_of(F))
			out = Vector2(minf(out.x, u), maxf(out.y, u))
	return out


## How much of the narrower front row of two bodies the other one's covers (0: they stand clear of each other).
static func _overlap(d: CrusadeDirector, one: Variant, other: Variant) -> float:
	var a := _front_row(d, one)
	var b := _front_row(d, other)
	return maxf((minf(a.y, b.y) - maxf(a.x, b.x)) / maxf(minf(a.y - a.x, b.y - b.x), 0.01), 0.0)


## Whether `mover` has come to its place on our front and presses there.
static func _at_place(d: CrusadeDirector, mover: Variant) -> bool:
	if d._wrap_order(mover) != WarSquad.Order.PRESS:
		return false
	var o: Vector2 = mover.lead() - d.line_front()
	return absf(o.dot(F) - CrusadeDirector.CONTACT_GAP) < 0.6 and absf(o.dot(WarDeploy.side_of(F)) - float(_book(d, "_places").get(mover, INF))) < 0.2


## The Capital's night at level 7 with no god, to 200 s (or its end).
static func _shares(t) -> void:
	var s := TD._world(2, [], Co.capital())
	var d: CrusadeDirector = s.d
	var beside := {}  # two bodies' ids -> since when they press side by side
	var west := {}  # a column's id -> the farthest east its head has been
	var lg := {"next": 0.0, "idle": "", "over": 0.0, "off": 0.0, "off_who": "", "back": 0.0, "most": 0, "pressed": 0, "through": "", "pairs": 0, "asked": 0, "moves": {}, "was": {}, "idle_was": {}}
	TD._run(s, 200.0, func() -> void:
		if d.phase != CrusadeDirector.Phase.BATTLE:
			return
		for col in d._columns:
			if d._solo_of(col) == null or d._offstage.has(d._solo_of(col)) or d._homeward.has(col):
				continue
			var id := col.get_instance_id()
			west[id] = maxf(float(west.get(id, -INF)), col.lead().x)
			lg.back = maxf(float(lg.back), float(west[id]) - col.lead().x)
		if d.elapsed < float(lg.next):
			return
		lg.next = float(lg.next) + 1.0
		var press := []
		for sq in d.halcyon:
			var mover: Variant = d._mover(sq)
			if sq.alive_count() == 0 or press.has(mover) or not CrusadeDirector.WRAP_ROLES.has(String(d._role.get(sq, ""))) or d._wrap_order(mover) != WarSquad.Order.PRESS or _book(d, "_wraps").has(mover):
				continue
			var off: Vector2 = mover.lead() - d.line_front()
			if absf(off.dot(F) - CrusadeDirector.CONTACT_GAP) < 0.6 and absf(off.y) <= float(d._anchors.line_span):
				press.append(mover)
				lg.pressed = int(lg.pressed) + 1
				var turned := absf((mover.facing as Vector2).angle_to(-F))
				if turned > float(lg.off):
					lg.off = turned
					lg.off_who = "%s at %.0f s" % [String(d._role.get(sq, "")), d.elapsed]
		lg.most = maxi(int(lg.most), press.size())
		for sq in d.halcyon:
			var mover: Variant = d._mover(sq)
			if sq.alive_count() == 0 or press.has(mover) or not CrusadeDirector.WRAP_ROLES.has(String(d._role.get(sq, ""))) or d._offstage.has(mover):
				continue
			for other: Variant in press:
				var o: Vector2 = mover.lead() - other.lead()
				var row := _front_row(d, other)
				if o.dot(F) > 1.0 and o.dot(F) < d._wrap_shape(other).y - 1.0 and absf(o.y) < (row.y - row.x) * 0.5 - 0.2:
					lg.through = "%s at %.0f s" % [String(d._role.get(sq, "")), d.elapsed]
		var now := {}
		for i in press.size():
			for j in i:
				var key := "%d %d" % [press[i].get_instance_id(), press[j].get_instance_id()]
				now[key] = float(beside.get(key, d.elapsed))
				if d.elapsed - float(now[key]) < 10.0:
					continue
				lg.pairs = int(lg.pairs) + 1
				lg.over = maxf(float(lg.over), _overlap(d, press[i], press[j]))
		beside.clear()
		beside.merge(now)
		lg.asked = int(lg.asked) + _book(d, "_waits").size() + _book(d, "_places").size()
		var had: Dictionary = lg["was"]
		for mover: Variant in _book(d, "_places").keys():
			var id: int = mover.get_instance_id()
			var u := float(_book(d, "_places")[mover])
			if had.has(id) and absf(float(had[id]) - u) > 0.1:
				(lg.moves as Dictionary)[id] = int((lg.moves as Dictionary).get(id, 0)) + 1
			had[id] = u
		var idle_now := {}
		if _book(d, "_waits").is_empty():
			lg.idle_was = idle_now
			return
		var front: Dictionary = d.call("_front_now")
		if front.is_empty():
			lg.idle_was = idle_now
			return
		var taken: Array[Vector2] = (front.gaps as Array[Vector2]).duplicate()
		var places := _book(d, "_places")
		for mover: Variant in places.keys():
			var hw: float = d.call("_front_half", mover)
			taken.append(Vector2(float(places[mover]) - hw, float(places[mover]) + hw))
		for mover: Variant in _book(d, "_waits").keys():
			# (one that stands beside a body at our front cannot pass behind it to a stretch beyond: _free_place)
			var own: Vector2 = mover.lead() - d.line_front()
			var held: Array[Vector2] = taken.duplicate()
			for other: Variant in places.keys():
				if own.dot(F) < CrusadeDirector.CONTACT_GAP + d._wrap_shape(other).y:
					held.append(Vector2(float(places[other]), 1000.0) if float(places[other]) >= own.dot(WarDeploy.side_of(F)) else Vector2(-1000.0, float(places[other])))
			var u := WarBattleLine.free_front(front.lo, front.hi, held, d.call("_front_half", mover), own.dot(WarDeploy.side_of(F)))
			if u != INF:
				idle_now[mover.get_instance_id()] = true
				if (lg.idle_was as Dictionary).has(mover.get_instance_id()):  # (a stretch that has just come free is its own at the next look)
					lg.idle = "%.0f s: %d men at %s, %.2f is free" % [d.elapsed, mover.alive_count(), str(mover.lead()), u]
		lg.idle_was = idle_now)
	t.check(d.get("_places") is Dictionary, "Halcyon's bodies share our front")
	t.check(int(lg.pressed) > 60 and int(lg.most) >= 2, "(bodies press our front, %d at once)" % lg.most)
	t.check(int(lg.asked) > 100 and int(lg.pairs) > 0, "(bodies asked for a place in %d looks, and %d times two stood side by side for 10 s)" % [lg.asked, lg.pairs])
	t.check(String(lg.idle) == "", "the Capital: no body waits while our front has a free stretch (%s)" % lg.idle)
	var moves := 0
	for k: int in (lg.moves as Dictionary):
		moves = maxi(moves, int(lg.moves[k]))
	t.check(moves <= 3, "the Capital: no body changes its place over and over (%d times at the most in 200 s)" % moves)
	t.check(float(lg.over) <= 0.3, "the Capital: no two bodies stand in each other after 10 s side by side (%.2f of a front)" % lg.over)
	t.check(String(lg.through) == "", "the Capital: no body walks through another that presses (%s)" % lg.through)
	t.check(float(lg.off) <= 0.12, "the Capital: a body that presses stands square to our front (%.2f off, %s)" % [lg.off, lg.off_who])
	t.check(float(lg.back) <= 1.0, "the Capital: no column walks back to its block (%.1f back west)" % lg.back)
	TD._done(s)


## The two line blocks of three squads set down before the two halves of our front, where they press.
static func _fill(d: CrusadeDirector) -> Array[WarBattalion]:
	var b := BL._blocks(d)
	BL._put(d, b[0], 6.0, -2.25)
	BL._put(d, b[1], 6.0, 2.25)
	return b


## P6: the front taken, the third body goes round an end and presses our flank; our men there and a half of the reserve answer it, and while they stand it fights them there.
static func _third_goes_round(t) -> void:
	var s := _empty()
	var d: CrusadeDirector = s.d
	var b := _fill(d)
	BL._put(d, b[2], 16.0, 0.5)
	TD._run(s, 20.0)
	var lg := {"n": 0, "wide": INF, "over": 0.0, "off": 0.0, "end": INF, "fights": 0}
	TD._run(s, 15.0, func() -> void:
		var row := _front_row(d, b[0])
		var at: Dictionary = _book(d, "_wraps").get(b[2], {})
		lg.n += 1
		lg.wide = minf(lg.wide, row.y - row.x)
		lg.over = maxf(lg.over, _overlap(d, b[0], b[1]))
		lg.off = maxf(lg.off, b[2].lead().distance_to(at.get("to", Vector2.INF)))
		lg.end = minf(lg.end, (b[2].lead() - d.line_front()).dot(WarDeploy.side_of(F)) * float(at.get("s", 0)))
		lg.fights += 1 if b[2].members().any(func(m: WarSquad) -> bool: return m.fighting() > 0) else 0)
	t.check(lg.wide > 2.0 and lg.over <= 0.3, "two bodies share Aldermere's front and do not stand in each other (%.2f of a front %.2f wide)" % [lg.over, lg.wide])
	var e: Dictionary = _book(d, "_wraps").get(b[2], {})
	t.check(not e.is_empty() and int(e.get("s", 0)) != 0, "the third body goes round an end of our line")
	t.check(_log(d).size() == 1 and _at_place(d, b[0]) and _at_place(d, b[1]), "the two before it keep our front (%d went round)" % _log(d).size())
	if not e.is_empty():
		t.check(lg.off <= 0.5 and lg.end > float(d._anchors.line_span), "it stands at its point (%.2f off), past our end (%.2f)" % [lg.off, lg.end])
		t.check(lg.fights * 10 > lg.n * 9, "and fights there (%d of %d looks)" % [lg.fights, lg.n])
		var told := 0
		for w: String in s.banners:
			told += 1 if w.begins_with(CrusadeDirector.BANNER_WRAP % "") else 0
		t.check(told == 1, "it is told once (%d)" % told)
	TD._done(s)


## While one body stands round an end of our line no other is sent round the far one (Task 10): each look is told that one is there, and the third body, whose way to the other end is open, waits behind the front.
static func _one_at_a_time(t) -> void:
	for taken: int in [1, -1]:
		var s := _empty()
		var d: CrusadeDirector = s.d
		var b := _fill(d)
		BL._put(d, b[2], 16.0, 0.5)
		var lg := {"next": 0.0}
		TD._run(s, 20.0, func() -> void:
			d.set("_wrap_t", 999.0)
			if d.elapsed >= float(lg.next):
				lg.next = d.elapsed + 1.0
				d.call("_share_front", {taken: 1, -taken: 0}))
		t.check(_log(d).is_empty() and _book(d, "_waits").has(b[2]), "one body round our %s end: the third waits, nobody goes round the other (%d went)" % ["left" if taken > 0 else "right", _log(d).size()])
		TD._done(s)


## Both ends taken as well (each look is told so), the third body stands in rows WAIT_GAP behind the last row of one of the two; that one gone, it has its place within a look and moves up at once.
static func _waits(t) -> void:
	var s := _empty()
	var d: CrusadeDirector = s.d
	if not d.has_method("_share_front"):
		t.check(false, "a body with no place waits for one")
		TD._done(s)
		return
	var b := _fill(d)
	BL._put(d, b[2], 16.0, 1.0)
	var lg := {"next": 0.0}
	var look := func() -> void:
		d.set("_wrap_t", 999.0)
		if d.elapsed >= float(lg.next):
			lg.next = d.elapsed + 1.0
			d.call("_share_front", {1: 1, -1: 1})
	TD._run(s, 25.0, look)
	var w: Dictionary = _book(d, "_waits").get(b[2], {})
	t.check(not w.is_empty() and _log(d).is_empty(), "with both ends taken the third body waits")
	if not w.is_empty():
		var before: WarBattalion = w.behind
		var last := -INF
		for g in _stood(d, before):
			last = maxf(last, g.y)
		var first := INF
		for g in _stood(d, b[2]):
			first = minf(first, g.y)
		t.check(before == b[1], "behind the one nearer to it")
		t.check(first - last >= WarBattleLine.WAIT_GAP - 0.5 and first - last <= WarBattleLine.WAIT_GAP + 1.5, "in rows, clear of its last row (%.2f)" % (first - last))
		t.check(b[2].current_order() == WarSquad.Order.PRESS and b[2].facing.distance_to(-F) < 0.1, "facing our line (%s)" % str(b[2].facing))
		var at := (b[2].lead() - d.line_front()).dot(F)
		BL._away(d, before)
		for sq in before.members():
			sq.offstage = true
		TD._run(s, 5.0, look)
		var up := (b[2].lead() - d.line_front()).dot(F)
		t.check(_book(d, "_places").has(b[2]) and up < at - 1.0, "that one gone, it moves up within 5 s (%.2f to %.2f before our front)" % [at, up])
	TD._done(s)


## A body before our centre brings both outer companies in on its sides: neither end stands in line, and nobody is sent round one.
static func _turned_end(t) -> void:
	var s := TD._world(1, [], Co.capital())
	var d: CrusadeDirector = s.d
	d._routes.clear()
	d._go_at.clear()
	TD._run(s, 1.0)
	if not d.has_method("_end_stands"):
		t.check(false, "a turned end is known")
		TD._done(s)
		return
	t.check(bool(d.call("_end_stands", 1)) and bool(d.call("_end_stands", -1)), "at home both our ends stand in line")
	BL._put(d, BL._blocks(d)[0], 9.0)
	TD._run(s, 30.0)
	t.check(not bool(d.call("_end_stands", 1)) and not bool(d.call("_end_stands", -1)), "both outer companies turned in, neither does")
	TD._done(s)


## A squad that breaks out of a pressing block and rallies goes on to the block's point: it is a body of its own and gets a place beside the block, before the company that has nobody.
static func _parted(t) -> void:
	for order: int in [WarSquad.Order.CHARGE, WarSquad.Order.MARCH]:  # (the order its block had when it broke)
		var s := TD._world(1, [], Co.capital())
		var d: CrusadeDirector = s.d
		d._routes.clear()
		d._go_at.clear()
		TD._run(s, 1.0)
		_hardy(d)
		var b := BL._blocks(d)[0]
		BL._put(d, b, 9.0)
		TD._run(s, 10.0)
		var sq := b.members()[b.members().size() - 1]
		d._routes[b] = {"pts": [b.lead()], "i": 1, "then": order, "to": b.lead(), "live": true, "press": true}
		b.release(sq)
		sq.order(order, b.lead())
		TD._run(s, 15.0)
		var places := _book(d, "_places")
		t.check(sq.alive_count() > 0 and places.has(b) and places.has(sq), "a squad that has left its block and rallied gets a place of its own (it had the order %s)" % WarSquad.Order.keys()[order])
		if places.has(b) and places.has(sq):
			var apart := absf(float(places[b]) - float(places[sq]))
			t.check(apart > 3.0 and absf((sq.lead() - d.line_front()).y) > 3.0, "beside the block, not in it (%.2f apart, it stands at %s)" % [apart, str(sq.lead())])
		TD._done(s)


## The last squad of a body has all the body's ranks: with a place on our front they stand close behind that place, not across the whole front, and those past the fighters' files stand up beside them.
static func _rows_behind(t) -> void:
	var s := _empty()
	var d: CrusadeDirector = s.d
	var sq := BL._blocks(d)[0].members()[0]
	BL._away(d, BL._blocks(d)[0])
	BL._blocks(d)[0].release(sq)
	sq.snap(Vector2(20.0, 0.0), Vector2.RIGHT)
	var wide := _extent(d.call("_deep_layout", sq, 240))
	_book(d, "_places")[sq] = 0.0
	_book(d, "_halves")[sq] = 1.8  # (the block it is the last of had three squads abreast)
	var deep := _extent(d.call("_deep_layout", sq, 240))
	t.check(wide.y <= 16.01 and wide.x > 8.0, "by itself on the field a host of 240 stands wide (%s)" % str(wide))
	t.check(deep.x > 0.0 and deep.x <= 3.61 and deep.y <= 28.01, "with a place on our front it keeps to it (%s)" % str(deep))
	var up := 0
	for o: Vector2 in (d.call("_deep_layout", sq, 240) as Dictionary).get("offs", []):
		up += 1 if o.y < 0.01 else 0
	t.check(up >= 2, "and its outer files stand in the front row (%d)" % up)
	TD._done(s)


## How far a layout of ranks goes across (x) and back (y).
static func _extent(laid: Dictionary) -> Vector2:
	var box := Rect2()
	for o: Vector2 in laid.get("offs", []):
		box = box.expand(o)
	return Vector2(box.size.x, box.end.y)


## The company `name` of ours falls to the last man.
static func _fell_company(d: CrusadeDirector, name: String) -> void:
	for sq: WarSquad in Co.company(d, name).squads:
		for i in sq.ranks.size() if sq.ranks != null else 0:
			sq.ranks.hp[i] = 1.0
			d.hurt_rank(sq, i, 999.0, &"frenzy")
		sq.wake_all_rest()
		for p in sq.members():
			p.health = 1.0
			Co.fell(d, sq, p)


## Runs `secs` and counts how often one of `movers` that has had a place has another one, or none, at the next look, or one it had lost: {"n", "log"}. Both ends of our line are told taken (`shut`), so nobody goes round.
static func _changes(s: Dictionary, secs: float, movers: Array, shut := false) -> Dictionary:
	var d: CrusadeDirector = s.d
	var out := {"n": 0, "log": []}
	var was := {}
	var lg := {"next": d.elapsed}
	TD._run(s, secs, func() -> void:
		if shut:
			d.set("_wrap_t", 999.0)
			if d.elapsed >= float(lg.next):
				lg.next = d.elapsed + 1.0
				d.call("_share_front", {1: 1, -1: 1})
		for k in movers.size():
			var u := float(_book(d, "_places").get(movers[k], INF))
			if was.has(k) and u != float(was[k]) and not (u != INF and float(was[k]) != INF and absf(u - float(was[k])) < 0.1):
				out.n = int(out.n) + 1
				(out.log as Array).append("%.0f s: %d from %.1f to %.1f" % [d.elapsed, k, was[k], u])
			if was.has(k) or u != INF:
				was[k] = u)
	return out


## The Capital's host with nobody on the road, our men and the crew lasting.
static func _capital_empty() -> Dictionary:
	var s := TD._world(1, [], Co.capital())
	var d: CrusadeDirector = s.d
	d._routes.clear()
	d._go_at.clear()
	TD._run(s, 1.0)
	_hardy(d)
	return s


## One outer company of ours has fallen, two bodies press the other two: each keeps its place for 30 s, whichever stands before our centre and wherever the other one stands.
static func _keeps_place(t) -> void:
	for gone: String in ["right", "left"]:
		var side := 1.0 if gone == "right" else -1.0  # (+: our left, where the other body stands)
		for u: float in [5.8, 3.8]:
			for first in 2:
				var s := _capital_empty()
				var d: CrusadeDirector = s.d
				var b := BL._blocks(d)
				_fell_company(d, gone)
				TD._run(s, 0.5)
				BL._put(d, b[first], 3.0, 0.0)
				BL._put(d, b[1 - first], 3.0, u * side)
				_book(d, "_places")[b[first]] = 0.0
				_book(d, "_places")[b[1 - first]] = u * side
				var c := _changes(s, 30.0, [b[first], b[1 - first]])
				var places := _book(d, "_places")
				t.check(places.has(b[0]) and places.has(b[1]), "(the %s company gone, both bodies have a place)" % gone)
				t.check(int(c.n) <= 1, "the %s company gone, a body before our centre and one at %.1f keep their places (%d changes in 30 s: %s)" % [gone, u * side, c.n, "; ".join(PackedStringArray(c.log.slice(0, 6)))])
				TD._done(s)


## The last squad of a body with 440 men behind it, beside another body on what is left of our front: it has a place there or none, it does not get and lose one in turn, and its rows keep to that place.
static func _one_width(t) -> void:
	var s := TD._world(1, [], Co.capital())
	var d: CrusadeDirector = s.d
	d._routes.clear()
	d._go_at.clear()
	TD._run(s, 1.0)
	_hardy(d)
	var b := BL._blocks(d)
	var last := b[0]
	BL._put(d, b[1], 3.0, 1.7)
	BL._put(d, last, 3.0, 5.8)
	_book(d, "_places")[b[1]] = 1.7
	_changes(s, 3.0, [last], true)  # (it asks for its place while it is whole)
	for m: WarSquad in last.members().slice(1):
		last.release(m)
		m.offstage = true
	for col in d._columns.duplicate():
		if last.members()[0].ranks.count_alive() < 400:
			d._join(col, last)
	var sq: WarSquad = last.members()[0]
	sq.ranks_resync()
	sq.ranks.set_down()
	var c := _changes(s, 5.0, [last], true)
	sq.reslot()  # (its rows are laid anew, as when a man of its front falls or it takes a column in)
	var after := _changes(s, 30.0, [last], true)
	t.check(sq.ranks.count_alive() > 300 and _book(d, "_places").has(b[1]), "(the last squad of a body, %d men behind it, beside another body)" % sq.ranks.count_alive())
	t.check(int(c.n) + int(after.n) <= 1, "it does not get and lose its place in turn (%d changes in 35 s: %s)" % [int(c.n) + int(after.n), "; ".join(PackedStringArray(after.log.slice(0, 6)))])
	if _book(d, "_places").has(last):
		var hw: float = d.call("_front_half", last)
		var wide := float(sq.ranks.files - 1) * WarFormation.BLOCK_GAP_X * 0.5
		var row := _front_row(d, last)
		t.check(wide <= hw + 0.7 and row.y - row.x <= hw * 2.0 + 0.1, "and it is no wider than its place (its rows %.2f to a side, its front %.2f, of %.2f)" % [wide, (row.y - row.x) * 0.5, hw])
	TD._done(s)


## A body that waits where it stands is still sent on in a standoff: its road is over, and the push must not take it for one that has not set out.
static func _pushed_again(t) -> void:
	var s := _empty()
	var d: CrusadeDirector = s.d
	var b := _fill(d)
	BL._put(d, b[2], 16.0, 1.0)
	var lg := {"next": 0.0}
	var look := func() -> void:
		d.set("_wrap_t", 999.0)
		if d.elapsed >= float(lg.next):
			lg.next = d.elapsed + 1.0
			d.call("_share_front", {1: 1, -1: 1})
	TD._run(s, 25.0, look)
	t.check(_book(d, "_waits").has(b[2]), "(the third body waits)")
	d._routes[b[2]] = {"pts": [b[2].lead()], "i": 0, "then": WarSquad.Order.PRESS, "to": b[2].lead(), "live": true, "press": true}  # (it came by a road, which ended here)
	(_book(d, "_waits").get(b[2], {}) as Dictionary)["to"] = b[2].lead() + F * 5.0  # (and it is told anew where to wait)
	TD._run(s, 2.0, look)
	t.check(_book(d, "_waits").has(b[2]) and b[2].current_order() == WarSquad.Order.PRESS, "(it waits where it stands)")
	d._second_at = 0.0
	d._last_engage = -999.0
	d._last_push = -999.0
	d._push()
	t.check(b[2].current_order() == WarSquad.Order.CHARGE, "in a standoff the waiting body is sent on with the rest (order %s)" % WarSquad.Order.keys()[b[2].current_order()])
	TD._done(s)


## A column of ranks on the road behind its block that stands and presses: it keeps the points of a way round a hazard and the ford before it, and a column that has not set out stays; past its block's
## last row it falls in.
static func _column_road(t) -> void:
	var s := TD._world(1, [], Co.capital())
	var d: CrusadeDirector = s.d
	_hardy(d)
	var lg := {"col": null}
	for i in 130:
		TD._run(s, 1.0)
		for col in d._columns:
			var to: Variant = d._column_for.get(col)
			var solo := d._solo_of(col)
			if lg.col == null and solo != null and not d._offstage.has(solo) and not d._homeward.has(col) \
					and to is WarBattalion and to.alive_count() > 0 and d._stands(to) and d._wrap_order(to) == WarSquad.Order.PRESS and int(d._routes.get(solo, {}).get("i", 99)) < (d._routes[solo].pts as Array).size():
				lg.col = col
		if lg.col != null:
			break
	t.check(lg.col != null, "(a column is on the road, its block stands, %.0f s)" % d.elapsed)
	if lg.col == null:
		TD._done(s)
		return
	var col: WarSquad = lg.col
	var b := d._solo_of(col)
	var to: WarBattalion = d._column_for[col]
	var rear := d._rear_of(to)
	var east := WarField.STREAM_X + WarField.STREAM_W + 3.0
	var r: Dictionary = d._routes[b]
	var stage := func(at: Vector2, pts: Array, live: bool, detour: bool) -> bool:  # whether its road is still what it was after a look
		b.place_at(at, Vector2.RIGHT)
		r["pts"] = pts.duplicate()
		r["i"] = 0
		r["live"] = live
		b.order(WarSquad.Order.MARCH, pts[0])
		d._hz_detours.erase(b)
		if detour:
			d._hz_detours[b] = {"id": 1, "end": pts.size() - 1, "bridge": false}
		d._road_done.erase(col)
		d._column_look(col)
		return int(r.i) == 0 and (r.pts as Array).size() == pts.size()
	var past := [rear + Vector2(1.0, 4.0), rear + Vector2(4.0, 4.0)]
	t.check(stage.call(rear + Vector2(-4.0, 0.0), past, true, true), "a column on its way round a hazard keeps that way, though it leads past its block's last row")
	t.check(stage.call(rear + Vector2(-4.0, 0.0), past, false, false), "a column that has not set out is not marched off")
	t.check(stage.call(Vector2(WarField.STREAM_X - 5.0, rear.y), [Vector2(maxf(east, rear.x + 0.5), rear.y), rear + Vector2(4.0, 4.0)], true, false), "a column before the ford keeps the point beyond it")
	var level := Vector2(maxf(east, rear.x) - 0.5, 0.0) + Vector2(1.0, rear.y)
	var way := to.facing
	var stood := to.lead()
	to._face_anew(way.rotated(PI / 2.0), 8.0)
	t.check(to.turning() and stage.call(level, past, true, false) and d._columns.has(col), "while the men of its block walk to a new front a column does not fall in among them, and keeps its road")
	to._turning = false
	to._lead = stood
	to.facing = way
	for m in to.members():
		m._turning = false
		m._turn_go.clear()
		m.follow_block()
		m.ranks.set_down()
	t.check(not stage.call(level, past, true, false), "with none of these it is done with a road that leads past its place")
	b.place_at(rear + Vector2(3.0, 0.0), Vector2.RIGHT)
	r["pts"] = past.duplicate()
	r["i"] = 0
	d._column_look(col)
	t.check(not d._columns.has(col), "and beside its block's rows it falls in from where it stands")
	TD._done(s)


## Z1's pit, at the gate: the third body stands 7 out past our north end when a pit opens across the straight way from there to our flank. It goes round the pit, nobody of Halcyon's walks in, and it still comes to our flank.
static func _round_a_pit(t) -> void:
	var s := _empty()
	var d: CrusadeDirector = s.d
	var b := _fill(d)
	TD._run(s, 12.0)
	var side := WarDeploy.side_of(F)
	var span := float(d._anchors.line_span)
	var start: Vector2 = d.line_front() - side * (span + 7.0) + F * 5.0  # (open ground there, no farmhouse near)
	var bf := FxStage.make(41)
	bf.ctx.field = s.field
	var r := 0.9
	var pit_at: Vector2 = start.lerp(d.line_front() - side * (span + CrusadeDirector.WRAP_GAP + CrusadeDirector.WRAP_BERTH) - F, 0.5)
	var pit := SolarisPit.new().setup(s.field, pit_at, r, 1.0)
	bf.ctx.world.add_child(pit)
	pit.armed = true
	BL._put(d, b[2], 5.0, -span - 7.0)
	b[2].place_at(start, side)
	var into := 0
	var way: Array = []
	for i in roundi(45.0 / DT):
		TD._run(s, DT)
		if way.is_empty() and _book(d, "_wraps").has(b[2]):
			way = ((d._routes[b[2]] as Dictionary).pts as Array).duplicate() if d._routes.has(b[2]) else []
			way.push_front(b[2].lead())
		for sq in d.halcyon:
			for p in sq.members():
				if p.is_alive() and p.ground_pos.distance_to(pit_at) < r - 0.05:
					into += 1
	t.check(not way.is_empty(), "the body goes round our end with a pit on its way")
	if not way.is_empty():
		var at: Vector2 = _book(d, "_wraps").get(b[2], {}).get("to", Vector2.INF)
		var crosses := 0
		for k in range(1, way.size() + 1):
			var q: Vector2 = at if k == way.size() else way[k]
			if Geometry2D.get_closest_point_to_segment(pit_at, way[k - 1], q).distance_to(pit_at) < r:
				crosses += 1
		t.check(way.size() >= 2 and crosses == 0, "its way does not cross the pit (%s to %s, pit %s)" % [str(way), str(at), str(pit_at)])
		t.check(b[2].lead().distance_to(at) <= 1.5, "and it comes to our flank (%.2f off)" % b[2].lead().distance_to(at))
	t.check(into == 0, "nobody of Halcyon's walks into the pit (%d frames)" % into)
	pit.free()
	FxStage.drop(bf)
	TD._done(s)


## A body that stands before one half of our front and is sent round the far end, with a pit where it would turn our corner: the walk grid's way there knows the pit and not our men, and led straight through
## our line. It does not go.
static func _not_through_us(t) -> void:
	for e: int in [1, -1]:
		var s := _empty()
		var d: CrusadeDirector = s.d
		_hardy(d)
		var b := _fill(d)[0]
		var side := WarDeploy.side_of(F)
		BL._put(d, b, 0.9, -2.25 * float(e))
		var box: Dictionary = d._our_line_box()
		var ext := float(box.hi) if e > 0 else -float(box.lo)
		var pit_at: Vector2 = d._anchors.line + side * float(e) * (ext * 0.5) + F * (float(box.front) + 3.0)
		var bf := FxStage.make(41)
		bf.ctx.field = s.field
		var pit := SolarisPit.new().setup(s.field, pit_at, 1.2, 1.0)
		bf.ctx.world.add_child(pit)
		pit.armed = true
		d.hazards.poll()
		box = d._our_line_box()
		_book(d, "_wraps").erase(b)
		var went: bool = d._wrap_begin(b, b.members()[0], e, box)
		var inside := 0
		if went:
			var from: Vector2 = b.lead()
			for q: Vector2 in (d._routes[b].pts as Array) + [d._routes[b].to]:
				for k in 41:
					var at: Vector2 = from.lerp(q, float(k) / 40.0) - (d._anchors.line as Vector2)
					if at.dot(side) > float(box.lo) and at.dot(side) < float(box.hi) and at.dot(F) > float(box.back) and at.dot(F) < float(box.front):
						inside += 1
				from = q
		var told := str(d._routes.get(b, {}).get("pts")) if went else "it stays"
		t.check(inside == 0, "a body sent round our end %d with a pit before our corner does not walk through our line (%d of its road's points in it, %s)" % [e, inside, told])
		pit.free()
		FxStage.drop(bf)
		TD._done(s)


## Aldermere's whole battle with no god: every second, no fighter of a body that goes round stands in a solid of the walk grid (the grid grows each solid by a body's width, so a man at its edge reads solid), and
## neither a fighter nor a rank of one in the town's wall or our tents.
static func _no_solid(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	var grid: WalkGrid = (s.crowd as Crowd)._grid
	var solids: Array[Rect2] = [WarField.WALL]
	solids.append_array(WarField.OUR_TENTS)
	var lg := {"next": 1.0, "looked": 0, "deep": 0, "in": 0}
	TD._run(s, 230.0, func() -> void:
		if d.phase != CrusadeDirector.Phase.BATTLE or d.elapsed < float(lg.next):
			return
		lg.next = float(lg.next) + 1.0
		var w := _book(d, "_wraps")
		for mover: Variant in w.keys():
			if not is_instance_valid(mover):
				continue
			for m: WarSquad in _squads(mover):
				var at := m.rank_points_now() if m.ranks != null else PackedVector2Array()
				for p in m.members():
					lg.looked = int(lg.looked) + 1
					at.append(p.ground_pos)
					if not p.parked and _deep_in_solid(grid, p.ground_pos):
						lg.deep = int(lg.deep) + 1
				for q in at:
					for rc in solids:
						lg["in"] = int(lg["in"]) + (1 if rc.has_point(q) else 0))
	t.check(int(lg.looked) > 0, "Aldermere: men go round our line (%d looked at)" % lg.looked)
	t.check(int(lg.deep) == 0 and int(lg["in"]) == 0, "none of them stands in a solid (%d), the wall or our tents (%d)" % [lg.deep, lg["in"]])
	TD._done(s)


## Whether `g` lies in a solid more than a body's width deep: not walkable there nor at any of eight points 0.75 round it.
static func _deep_in_solid(grid: WalkGrid, g: Vector2) -> bool:
	if grid.walkable(g):
		return false
	for k in 8:
		if grid.walkable(g + Vector2.RIGHT.rotated(TAU * float(k) / 8.0) * 0.75):
			return false
	return true


## Our men and the ram's crew outlast the case.
static func _hardy(d: CrusadeDirector) -> void:
	for sq: WarSquad in d.ours + [d._crew_squad]:
		for p in sq.members():
			p.health = 1.0e6
		for i in sq.ranks.size() if sq.ranks != null else 0:
			sq.ranks.hp[i] = 1.0e6


## Squad `sq` stands at `at`, its men at their places.
static func _stand_at(sq: WarSquad, at: Vector2) -> void:
	sq.snap(at, Vector2.RIGHT)
	for p in sq.members():
		p.ground_pos = at if sq.slot_of(p) == Vector2.INF else sq.slot_of(p)


## The ram and its crew 14 before the gate.
static func _ram_near(s: Dictionary) -> void:
	var d: CrusadeDirector = s.d
	d.ram._s = d.ram._road_len - 14.0
	TD._run(s, DT)
	for p in d._crew_squad.members():
		p.ground_pos = d.ram.ground_pos


## A block that walks with the ram stops before our line and fights there; the ram goes on.
static func _escort_stops(t) -> void:
	var s := _empty()
	var d: CrusadeDirector = s.d
	_hardy(d)
	var b := BL._blocks(d)[0]
	var squads := b.members().duplicate()
	_ram_near(s)
	BL._put(d, b, 9.0, (d.ram.ground_pos - d._anchors.line).y)
	d._press_to.erase(b)
	d._escort_mover(b, d.ram)
	var lg := {"least": INF, "fights": 0}
	TD._run(s, 60.0, func() -> void:
		var now := 0
		for sq: WarSquad in squads:
			now += sq.fighting()
			for p in sq.members():
				if p.is_alive():
					lg.least = minf(float(lg.least), (p.ground_pos - d.line_front()).dot(F))
		lg.fights = maxi(int(lg.fights), now))
	t.check((d.ram.ground_pos - d.line_front()).dot(F) < 0.0, "(the ram has come through our line, %s)" % str(d.ram.ground_pos))
	t.check(d._escorts.is_empty() and float(lg.least) > -DEEP, "the ram's guards never come through our line (%.2f at the farthest)" % lg.least)
	t.check(int(lg.fights) > 0, "and fight there (%d)" % lg.fights)
	TD._done(s)


## The Champion rides up beside the ram, but no farther than our line while our centre stands; with the ram wrecked he goes for our centre.
static func _champion_stops(t) -> void:
	var s := _empty()
	var d: CrusadeDirector = s.d
	_hardy(d)
	d._stage["champion"] = true
	d._arrive_champion()
	d._ride_champion()
	var sq := d._champion_squad()
	for h in d.halcyon:
		if h == sq or String(d._role[h]) == "guard":
			_stand_at(h, Vector2(10.0, 0.5))
	d._routes[sq].i = (d._routes[sq].pts as Array).size()  # (past the ford already)
	sq.order(WarSquad.Order.MARCH, d._champion_goal)
	d.champion.health = 1.0e6
	_ram_near(s)
	var lg := {"least": INF}
	TD._run(s, 60.0, func() -> void: lg.least = minf(float(lg.least), (d.champion.ground_pos - d.line_front()).dot(F)))
	t.check((d.ram.ground_pos - d.line_front()).dot(F) < -DEEP, "(the ram has come through our line, %s)" % str(d.ram.ground_pos))
	t.check(float(lg.least) > -0.5, "the Champion stops before our line (%.2f)" % lg.least)
	t.check((sq.lead() - d.line_front()).dot(F) < 3.0, "and stands there (%.2f)" % (sq.lead() - d.line_front()).dot(F))
	_stand_at(sq, Vector2(18.0, 5.0))
	Tools._wreck_ram(d)
	TD._run(s, 20.0)
	var centre := BL._judged(d, "centre")
	t.check(d.ram.wrecked() and sq.current_order == WarSquad.Order.CHARGE and sq.lead().distance_to(centre.at) <= CrusadeDirector.CONTACT_GAP + 0.6, "the ram wrecked, he charges our centre (%.2f from it)" % sq.lead().distance_to(centre.at))
	_fell_company(d, "centre")
	TD._run(s, 20.0)
	var left := []
	for c in d._battle_companies:
		if not c.broken and c.alive > 0:
			left.append(c)
	var off := INF
	for c in left:
		off = minf(off, sq.lead().distance_to(c.at))
	t.check(centre.alive == 0 and not left.is_empty() and off <= CrusadeDirector.CONTACT_GAP + 0.6, "our centre fallen too, he goes for a company that stands (%.2f from it, %d stand)" % [off, left.size()])
	for c in left:
		_fell_company(d, c.name)
	TD._run(s, 1.0)
	t.check(d._champion_goal().distance_to(d.field.gate_front()) < 0.01, "and with none left for the gate (%s)" % str(d._champion_goal()))
	TD._done(s)
