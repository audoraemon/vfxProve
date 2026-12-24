extends RefCounted
## Crusade War 4, Z1: the wrap (the user's choice for cause C, 2026-12-22). Halcyon's overhang walks round the ends of our line and attacks:
##  - a host wider than our line sends its overhang round both ends (at the hill); each wrapper stands past our end at its point, turned to our men there, and its men
##    reach our end's men, who fight back;
##  - the body that presses before our line holds the front (at the ford), and with our line wider than the host no body is called past an end;
##  - our line with its back to our wall (the gate stand) is never gone round, and nobody holds a front there (WRAP_WALL);
##  - a wrap with a pit on its way goes round it: nobody walks into the pit and the wrapper still comes to our flank;
##  - nobody of a wrapping body stands on a wall, a tent, the stream or another solid cell, at the hill and at the ford.
## The world is test_crusade_director's (seed 1, the dev muster), stood where each case says. Read through get()/call() so the file loads before the wrap exists (RED).

const TD := preload("res://tests/test_crusade_director.gd")
const FxStage := preload("res://tests/fx_stage.gd")
const DT := TD.DT


static func run(t) -> void:
	await t.process_frame  # (the hazards' registry reads the tree's group)
	_wraps_round(t)
	_front_held(t)
	_walled(t)
	_wrap_round_pit(t)
	_no_solid(t, "hill")
	_no_solid(t, "ford")


static func _log(d: CrusadeDirector) -> Array:
	var v: Variant = d.get("wrap_log")
	return v if v is Array else []


static func _wraps(d: CrusadeDirector) -> Dictionary:
	var v: Variant = d.get("_wraps")
	return v if v is Dictionary else {}


## Our men of the line and the veterans (the front our flank is).
static func _our_line(d: CrusadeDirector) -> Array[Person]:
	var out: Array[Person] = []
	for sq in d.ours:
		var r := String(d._role.get(sq, ""))
		if r == "line" or r == "gate":
			out.append_array(sq.members())
	return out


static func _men_of(mover: Variant) -> Array[Person]:
	var out: Array[Person] = []
	if mover is WarBattalion:
		for m in (mover as WarBattalion).members():
			out.append_array(m.members())
	elif mover is WarSquad:
		out.append_array((mover as WarSquad).members())
	return out


## The dev host with our captains on the hill: by 90 s a line block has gone round our west end (our line 2.7 either side of its centre) and fights there; by 175 s the
## overhang has gone round the east end too.
static func _wraps_round(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	d.stand_at("hill")
	TD._run(s, 90.0)
	var side := WarDeploy.side_of(d._anchors.facing)
	var o: Vector2 = d._anchors.line
	var ours := _our_line(d)
	var hi := -INF
	for p in ours:
		hi = maxf(hi, absf((p.ground_pos - o).dot(side)))
	var w := _wraps(d)
	var seen := 0
	for mover: Variant in w.keys():
		var e: Dictionary = w[mover]
		if int(e.s) == 0 or d.elapsed - float(e.at) < 15.0:
			continue
		seen += 1
		var sv := side * float(e.s)
		var lead: Vector2 = mover.lead()
		var face: Vector2 = (mover as WarBattalion).facing if mover is WarBattalion else (mover as WarSquad).facing
		t.check(lead.distance_to(e.to) <= 1.5, "end %d: the wrapper stands at its point (%.2f off)" % [int(e.s), lead.distance_to(e.to)])
		t.check((lead - o).dot(sv) > hi, "end %d: its lead is past our end (%.2f > %.2f)" % [int(e.s), (lead - o).dot(sv), hi])
		var faced := 0
		for sq in d.ours:
			for p in sq.members():
				var to_p := p.ground_pos - lead
				if to_p.length() <= 4.0 and face.dot(to_p.normalized()) >= 0.5:
					faced += 1
		t.check(faced >= 1, "end %d: it faces our men there (%d within 4 before it, facing %s)" % [int(e.s), faced, str(face)])
		var reach := 0
		var answer := 0
		var men := _men_of(mover)
		for q in men:
			for p in ours:
				if q.ground_pos.distance_to(p.ground_pos) <= 1.6:
					reach += 1
					break
		for p in ours:
			if p.mind == Person.Mind.FIGHT and p.fight_target != null and is_instance_valid(p.fight_target) and men.has(p.fight_target):
				answer += 1
		t.check(reach >= 4, "end %d: %d of its men are at our end's men (at least 4)" % [int(e.s), reach])
		t.check(answer >= 1, "end %d: %d of our men fight it back" % [int(e.s), answer])
	t.check(seen >= 1, "a wrapper presses our flank at 90 s (%d)" % seen)
	TD._run(s, 85.0)
	var ends := {}
	for e: Dictionary in _log(d):
		ends[int(e.s)] = true
	t.check(ends.has(1) and ends.has(-1), "the overhang went round both ends of our line by 175 s (%s)" % str(_log(d)))
	TD._done(s)


## The dev host with our captains at the ford, to 120 s: the first body to press before our line holds the front there and is never sent round; and with our line's box
## grown past the whole host, no pressing body would be sent round.
static func _front_held(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	d.stand_at("ford")
	TD._run(s, 120.0)
	var held: Variant = null
	var w := _wraps(d)
	for mover: Variant in w.keys():
		if is_instance_valid(mover) and int(w[mover].s) == 0 and bool(w[mover].get("held", false)):
			held = mover
	t.check(held != null, "a body holds the front before our line at 120 s (%s)" % str(w.values()))
	var box: Dictionary = d.call("_our_line_box") if d.has_method("_our_line_box") else {}
	t.check(not box.is_empty(), "our line's box is read")
	if not box.is_empty():
		var wide := box.duplicate()
		wide.lo = float(box.lo) - 30.0
		wide.hi = float(box.hi) + 30.0
		var pressing := 0
		var sent := 0
		for sq in d.halcyon:
			var mover: Variant = d._mover(sq)
			if mover is WarBattalion and (mover as WarBattalion).members()[0] != sq:
				continue
			if not ["line", "hold", "vanguard"].has(String(d._role.get(sq, ""))) or sq.alive_count() == 0:
				continue
			pressing += 1
			if int(d.call("_wrap_side", mover, wide)) != 0:
				sent += 1
		t.check(pressing >= 3 and sent == 0, "with our line wider than the host none of %d bodies is past an end (%d)" % [pressing, sent])
	if held != null:  # (told to stand, it holds the front no more: the place is free for the next)
		TD._run(s, 3.0, func() -> void:
			if held.current_order() != WarSquad.Order.HOLD if held is WarBattalion else held.current_order != WarSquad.Order.HOLD:
				held.order(WarSquad.Order.HOLD, held.lead()))
		w = _wraps(d)
		var next := 0
		for mover: Variant in w.keys():
			next += 1 if is_instance_valid(mover) and int(w[mover].s) == 0 and not is_same(mover, held) else 0
		t.check(not w.has(held) and next == 1, "the holder told to stand leaves the front to another body (%d there now; %s)" % [next, str(w.values())])
	TD._done(s)


## Our captains at the gate (the test world's stand): our line's back is 3.5 from the wall, so to 200 s nobody goes round it and nobody holds a front there; at the ford and on
## the hill the line is not walled.
static func _walled(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	var box: Dictionary = d.call("_our_line_box") if d.has_method("_our_line_box") else {}
	t.check(d.has_method("_wrap_walled") and not box.is_empty() and bool(d.call("_wrap_walled", box)), "at the gate our line stands with its back to the wall")
	TD._run(s, 200.0)
	t.check(_log(d).is_empty() and _wraps(d).is_empty(), "at the gate nobody went round our line nor held its front by 200 s (%s; %d entries)" % [str(_log(d)), _wraps(d).size()])
	TD._done(s)
	for at in ["ford", "hill"]:
		var s2 := TD._world(1)
		var d2: CrusadeDirector = s2.d
		d2.stand_at(at)
		var box2: Dictionary = d2.call("_our_line_box") if d2.has_method("_our_line_box") else {}
		t.check(not box2.is_empty() and d2.has_method("_wrap_walled") and not bool(d2.call("_wrap_walled", box2)), "at the %s our line is not walled" % at)
		TD._done(s2)


## A pit on a wrapper's way, our captains on the hill: a line block pressing past our west end (wraps held back till then) is set down 12 out past that end and a pit
## opens across the straight way from there to our flank (5 or more from where it will stand). It goes round the pit, nobody of Halcyon's walks in, and it still comes to our flank.
static func _wrap_round_pit(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	d.stand_at("hill")
	var f: Vector2 = d._anchors.facing
	var side := WarDeploy.side_of(f)
	var o: Vector2 = d._anchors.line
	var sv := -side  # (the west end, s -1)
	var b: WarBattalion = null
	for i in roundi(110.0 / DT):
		d.set("_wrap_t", 999.0)  # (no wrap yet)
		TD._run(s, DT)
		if d.elapsed < 50.0:
			continue
		for bb: WarBattalion in d.battalions:
			if bb.alive_count() > 0 and String(d._role.get(bb.members()[0], "")) == "line" and bb.current_order() == WarSquad.Order.PRESS and (bb.lead() - o).dot(sv) > 4.0:
				b = bb
		if b != null:
			break
	t.check(b != null, "a line block presses past our west end")
	if b == null:
		TD._done(s)
		return
	var start := o + sv * 12.0 + f * 1.0
	b.place_at(start, -sv)
	var hi := 2.7
	if d.has_method("_our_line_box"):
		var box: Dictionary = d.call("_our_line_box")
		hi = -float(box.lo)
	var berth := o + sv * (hi + 0.9 + 1.5)
	var bf := FxStage.make(41)
	bf.ctx.field = s.field
	var r := 0.9
	var everyone: Array[Person] = []
	for sq in d.halcyon + d.ours:
		everyone.append_array(sq.members())
	var pit_at := Vector2.INF
	for k in 5:  # (the middle of the way, or a little either side where nobody stands)
		var c := start.lerp(berth, 0.5 + 0.06 * float(k) * (1.0 if k % 2 == 0 else -1.0))
		var free := true
		for p in everyone:
			if p.ground_pos.distance_to(c) <= r + 0.6:
				free = false
				break
		if free:
			pit_at = c
			break
	t.check(pit_at != Vector2.INF, "a free spot for the pit on the way (%s to %s)" % [str(start), str(berth)])
	if pit_at == Vector2.INF:
		FxStage.drop(bf)
		TD._done(s)
		return
	var pit := SolarisPit.new().setup(s.field, pit_at, r, 1.0)
	bf.ctx.world.add_child(pit)
	pit.armed = true
	d.set("_wrap_t", 0.0)
	var into := 0
	var way: Array = []
	var went := false
	for i in roundi(45.0 / DT):
		TD._run(s, DT)
		if not went and _wraps(d).has(b):
			went = true
			way = ((d._routes[b] as Dictionary).pts as Array).duplicate() if d._routes.has(b) else []
			way.push_front(b.lead())
		for sq in d.halcyon:
			for p in sq.members():
				if p.ground_pos.distance_to(pit_at) < r - 0.05:
					into += 1
	t.check(went, "the block went round our west end with the pit on its way")
	if went:
		var e: Dictionary = _wraps(d).get(b, {})
		var at: Vector2 = e.get("to", Vector2.INF)
		var crosses := 0
		for k in range(1, way.size() + 1):
			var q: Vector2 = at if k == way.size() else way[k]
			if Geometry2D.get_closest_point_to_segment(pit_at, way[k - 1], q).distance_to(pit_at) < r:
				crosses += 1
		t.check(way.size() >= 2 and crosses == 0, "its way round does not cross the pit (%s to %s, pit %s)" % [str(way), str(at), str(pit_at)])
		t.check(at.distance_to(pit_at) > r + 0.5, "its place at our flank is off the pit (%.2f)" % at.distance_to(pit_at))
		t.check(b.alive_count() > 0 and b.lead().distance_to(at) <= 1.5, "and it came to our flank (%.2f off)" % b.lead().distance_to(at))
	t.check(into == 0, "nobody of Halcyon's walked into the pit (%d frames)" % into)
	pit.free()
	FxStage.drop(bf)
	TD._done(s)


## A whole dev battle at `at` (to 230 s): every second, no fighter of a wrapping body stands in a solid of the walk grid (a wall, a tent, the stream, a pit: more than a body's
## width from open ground; the grid grows each solid by a body's width, so a man at the bank's edge reads solid), none in the town wall or our tents at all, and no rank of one
## in the wall or our tents.
static func _no_solid(t, at: String) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	if at != String(d._anchors.at):
		d.stand_at(at)
	var grid: WalkGrid = (s.crowd as Crowd)._grid
	var bad_fig := 0
	var bad_rank := 0
	var looked := 0
	var solids: Array[Rect2] = [WarField.WALL]
	solids.append_array(WarField.OUR_TENTS)
	var next := 1.0
	for i in roundi(230.0 / DT):
		if (s.rules as Rules).finished or d.phase != CrusadeDirector.Phase.BATTLE:
			break
		TD._run(s, DT)
		if d.elapsed < next:
			continue
		next += 1.0
		for mover: Variant in _wraps(d).keys():
			if not is_instance_valid(mover) or int(_wraps(d)[mover].s) == 0:
				continue
			for p in _men_of(mover):
				looked += 1
				if not p.parked and _deep_in_solid(grid, p.ground_pos):
					bad_fig += 1
				for rc in solids:
					if rc.has_point(p.ground_pos):
						bad_fig += 1
			var squads: Array = (mover as WarBattalion).members() if mover is WarBattalion else [mover]
			for m: WarSquad in squads:
				if m.ranks == null:
					continue
				for q in m.rank_points_now():
					for rc in solids:
						if rc.has_point(q):
							bad_rank += 1
	t.check(looked > 0, "%s: wrapping men were looked at (%d)" % [at, looked])
	t.check(bad_fig == 0, "%s: no fighter of a wrapping body stood in a solid (%d of %d)" % [at, bad_fig, looked])
	t.check(bad_rank == 0, "%s: no rank of one stood in the wall or our tents (%d)" % [at, bad_rank])
	TD._done(s)


## Whether `g` lies in a solid more than a body's width deep: not walkable there nor at any of eight points 0.75 round it.
static func _deep_in_solid(grid: WalkGrid, g: Vector2) -> bool:
	if grid.walkable(g):
		return false
	for k in 8:
		if grid.walkable(g + Vector2.RIGHT.rotated(TAU * float(k) / 8.0) * 0.75):
			return false
	return true
