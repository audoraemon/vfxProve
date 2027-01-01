extends RefCounted
## What a block does not make anew is what it would have made (Crusade War 4, the Battle Line's Task 11): twins of one store go through the same battle, the one as it is, the other with everything it has kept
## taken away before every read. Same points to the last digit, same states, same box, same record of the layer; and a strip whose picture has changed is drawn again.

const Dir := preload("res://tests/test_crusade_director.gd")
const Comp := preload("res://tests/test_crusade_companies.gd")
const SQ := preload("res://tests/test_war_squad.gd")
const HZ := preload("res://tests/test_war_hazards.gd")
const March := preload("res://tests/test_war_march.gd")
const Rig := preload("res://tests/test_war_ranks_powers.gd")
const GlassTwins := preload("res://src/fx/control/glass_twins.gd")
const STEP := 1.0 / 60.0


static func run(t) -> void:
	_points(t)
	_records(t)
	_answers(t)
	_roads(t)
	_laid_anew(t)
	_columns(t)
	_bodies(t)
	_veil(t)
	_steps(t)
	_inputs(t)
	_edge(t)
	_faced(t)
	_faced_measured(t)
	_places_read(t)
	_glass_foe(t)
	_drawn(t)
	_drawn_column(t)
	_adopted(t)


static func _store(hz: WarHazards) -> WarRanks:
	var r := WarRanks.new()
	r.setup("H1", WarSquad.SIDE_HALCYON, "crusader_footman", 0, 60, 6, 2.0)
	var at: Array[Vector2] = []
	for j in 60:
		at.append(Vector2((float(j % 6) - 2.5) * 0.7, 1.0 + float(j / 6) * 0.8))
	r.set_locals(at, PackedFloat32Array())
	r.hazards = hz
	r.run_max = CrusadeDirector.RANK_RUN
	r.field_rect = WarField.MAP
	return r


## A pit opens under a standing block, a wave of fire goes by, men fall, step out and fall in again, the block marches, turns and is laid anew; its lead is set down elsewhere, and at last it goes on over the
## field's edge, faster than a man may run.
static func _points(t) -> void:
	var hz := WarHazards.new().setup(null, HZ.ShutGrid.new())
	var twins: Array[WarRanks] = [_store(hz), _store(hz)]
	var lead := Vector2(4.0, -3.0)
	var face := Vector2.RIGHT
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var bad := ""
	var kept := 0
	var went := 0
	var loose := 0
	var stepped := 0
	var all_near := 0
	for f in 1500:
		if f == 200:
			hz._known[1] = {"id": 1, "shape": &"circle", "at": Vector2(1.0, -3.5), "r": 1.1}
			hz.stamp += 1
		if f == 500:
			hz._known[2] = {"id": 2, "shape": &"circle", "at": Vector2(3.0, 9.0), "r": 0.9}
			hz.stamp += 1
		if f > 500 and f < 800 and f % 4 == 0:
			hz._known[2].at = Vector2(3.0, 9.0 - float(f - 500) * 0.06)
			hz.moved += 1
		if f == 900:
			hz._known.clear()
			hz.stamp += 1
		if (f > 300 and f < 360) or (f > 1000 and f < 1100):
			lead += face * 0.03
		if f == 420 or f == 1200:
			face = face.rotated(0.3)
		if f > 1210 and f < 1260:
			face = face.rotated(0.02)
		if f >= 1260 and f <= 1400:  # (nobody falls any more: it marches on whole, and wheels a little as it goes)
			lead += face * 0.02
			face = face.rotated(0.004)
		if f == 1150 or f == 1300:
			lead += Vector2(0.6, 1.0)
		if f > 1400:
			lead += Vector2(0.0, 0.3)
		var one := rng.randi() % 60
		var from := Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-3.0, 3.0))
		for r in twins:
			r.set_frame(lead, face)
			if f % 40 == 7 and f > 40 and f < 1260:
				if r.is_living(one):
					r.kill(one)
			elif f % 40 == 19 and f < 1260:
				if r.is_living(one):
					r.send_out(one)
			elif f % 40 == 33:
				for i in r.size():
					if r.state[i] == WarRanks.State.OUT:
						r.put_back(r.slot[i], r.pos[i] + from, 1.5, 0.0)
						break
			if f == 650 or f == 1240:
				r.walk_next = true
				r.set_locals(r._tpl.duplicate(), PackedFloat32Array())
			if r == twins[1]:
				r._placed_lead = Vector2.INF
				r._box_l_ok = false
			r.advance(STEP)
			if r == twins[1]:
				r._placed_lead = Vector2.INF
				r._placed_cur = PackedVector2Array()
				r._box_l_ok = false
			elif r._stale and r.cur == r._placed_cur:
				if lead == r._placed_lead and face == r._placed_facing:
					kept += 1
				elif r._frame_inside():
					went += 1
			r.refresh()
		var a := twins[0]
		var b := twins[1]
		loose += a.loose_count()
		var steps := 0
		for i in a.size():
			if a.loose[i] == 1 and (a.state[i] != WarRanks.State.STEPPING or a.cur[i] != a.local[i]):
				bad = "frame %d: man %d is on his own feet and in state %d, %s off his place" % [f, i, a.state[i], a.cur[i] - a.local[i]]
			steps += 1 if a.state[i] == WarRanks.State.STEPPING and a.loose[i] == 0 else 0
		stepped += steps
		if steps != a.on_steps():
			bad = "frame %d: %d on steps, %d counted" % [f, steps, a.on_steps()]
		var near := PackedVector2Array()
		for i in a.size():
			if a.near_place(i):
				near.append(a.pos[i])
		all_near += 1 if near.size() == a.size() else 0
		if a.near_points() != near:
			bad = "frame %d: the points of %d near their places, of %d" % [f, a.near_points().size(), near.size()]
		if bad != "":
			break
		if a.pos != b.pos or a.own != b.own or a.state != b.state or a.bounds() != b.bounds() or a.box_local() != b.box_local() or a.near_points() != b.near_points() \
				or a._hand != b._hand or a._shut != b._shut:
			bad = "frame %d: %d and %d loose" % [f, a.loose_count(), b.loose_count()]
			break
	t.check(bad == "", "a store that keeps the points of its standing men has the points of one that makes them all anew (%s)" % ("1500 frames" if bad == "" else bad))
	t.check(kept > 100 and loose > 1000, "and it did keep them, with men on their own feet (%d frames, %d men and frames)" % [kept, loose])
	t.check(stepped > 100, "with men carried by the frame as they step up (%d men and frames)" % stepped)
	t.check(all_near > 10, "a whole body in its places among them (%d frames)" % all_near)
	t.check(went > 60 and not twins[0]._frame_inside() and not WarField.MAP.grow(-1.0).has_point(lead), "nor did it ask after each man where the frame alone had gone on (%d frames), up to the field's edge" % went)


## A company's layer: men walk to their places one by one, some fall, a pit opens: the record of the men on their way alone is the whole record.
static func _records(t) -> void:
	var s := Dir._world(1, [], Comp.capital())
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	var sq: WarSquad = (Comp.company(d, "left").squads as Array)[0]
	var r := sq.ranks
	var twins: Array[WarRankLayer] = []
	for k in 2:
		var layer := WarRankLayer.new()
		layer.setup(sq, r, "militia_spear", Color.WHITE)
		twins.append(layer)
	var a := twins[0]
	var b := twins[1]
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var bad := ""
	var missed := ""
	var seen := {}
	var quick := 0
	var still := 0
	for f in 600:
		if f % 25 == 0 and f < 400:
			var i := rng.randi() % r.size()
			if r.is_living(i):
				r._untie(i, r.pos[i] + Vector2(rng.randf_range(-2.0, 2.0), rng.randf_range(-2.0, 2.0)))
				r._touch()
		if f == 130 or f == 260:
			r.kill(rng.randi() % r.size())
		if f >= 500 and f < 560:  # (the company goes on a little, whole)
			sq._lead += Vector2(0.013, 0.004)
		r.advance(STEP)
		quick += 1 if a._placed_as_recorded(sq.lead(), Vector2i(r.first_slot - r.seat0, r.files)) else 0
		a._rebuild()
		b._lead_rec = Vector2.INF
		b._rebuild()
		var same := a.position == b.position and a._order == b._order and a._box == b._box and a.strips().size() == b.strips().size()
		for i in a._order:
			same = same and a._rel[i] == b._rel[i] and a._gait[i] == b._gait[i] and a._faces[i] == b._faces[i]
		for k in a.strips().size():
			var x := a.strips()[k]
			var y := b.strips()[k]
			same = same and x.order == y.order and x.position == y.position and x.front == y.front
			var picture := [x.order.duplicate(), x.position]
			for i in x.order:
				picture.append([a._rel[i], a._gait[i], a._faces[i]])
			if seen.get(k, []) != picture and not x.stale:
				missed = "frame %d, strip %d" % [f, k]
			still += 0 if x.stale else 1
			seen[k] = picture
			x.stale = false
		if not same and bad == "":
			bad = "frame %d" % f
	t.check(bad == "" and quick > 300, "the record of the men on their way alone is the whole record (%s; %d of 600 frames)" % ["the same throughout" if bad == "" else bad, quick])
	t.check(missed == "" and still > 600, "a strip whose picture has changed is drawn again, the others are not (%s; %d strips left as they were)" % ["none missed" if missed == "" else missed, still])
	for layer in twins:
		layer.free()
	Dir._done(s)


## A battle's short answers are the long ones: whether anybody lives, how many rows a squad has, how a body measures on the line's axes, where an engine's way crosses a front; and outside the works' box no work
## touches anyone.
static func _answers(t) -> void:
	var s := Dir._world(1, [], Comp.capital())
	var d: CrusadeDirector = s.d
	var alive := ""
	var deep := ""
	var ways := ""
	var asked := 0
	for k in 40:
		Dir._run(s, 1.0)
		if k % 8 == 5:  # (some squads lose everybody, the ranks after the fighters or before them)
			var sq := d.halcyon[k % d.halcyon.size()]
			for p in sq.members():
				p.state = DummyEnemy.State.DEAD
			if sq.ranks != null and k % 16 == 5:
				for i in sq.ranks.size():
					if sq.ranks.is_living(i):
						sq.ranks.kill(i)
		var all: Array[WarSquad] = d.halcyon.duplicate()
		all.append_array(d.ours)
		for sq in all:
			if sq.any_alive() != (sq.alive_count() > 0):
				alive = "%s at %d s" % [sq.unit(), k]
			var rows := sq.rows_deep()
			sq._deep_for = []
			if sq.rows_deep() != rows:
				deep = "%s at %d s" % [sq.unit(), k]
			for eng: Variant in [d.ram, d.tower]:
				if d._rolls(eng):
					var on := d._way_samples(eng)
					for at: Vector2 in [sq.lead(), sq.lead() + Vector2(0.37, -1.91)]:
						var way := d._way_cuts(eng.ground_pos, on, at, sq.facing)
						asked += 0 if way.is_empty() else 1
						if way != _crossing(eng.ground_pos, on, at, sq.facing):
							ways = "%s at %d s" % [sq.unit(), k]
		for b in d.battalions:
			if b.any_alive() != (b.alive_count() > 0):
				alive = "a block at %d s" % k
	t.check(alive == "", "a squad or a block has somebody alive when its count is not 0 (%s)" % ("at every look" if alive == "" else alive))
	t.check(deep == "", "a squad's rows are the rows counted anew (%s)" % ("at every look" if deep == "" else deep))
	t.check(ways == "" and asked > 100, "an engine's way crosses a front where its samples do, one after another (%s, %d crossings)" % ["to the last digit" if ways == "" else ways, asked])
	Dir._done(s)
	var sizes := ""
	for unit: String in WarFormation.STYLES.keys() + ["?"]:
		for shape: int in [WarFormation.Shape.LINE, WarFormation.Shape.COLUMN, WarFormation.Shape.WEDGE]:
			for front in 34:
				for block: bool in [false, true]:
					for cols: int in [0, 2]:
						if WarFormation.extent(unit, shape, front, block, cols) != WarFormation._extent_of(unit, shape, front, block, cols):
							sizes = "the size of %d %s" % [front, unit]
						for extra: int in [1, 7, 24]:
							var laid := WarFormation.depth_slots(unit, shape, front, extra, block, cols)
							if WarFormation.depth_rows(unit, shape, front, extra, block, cols) != Vector2(laid[0].y, laid[extra - 1].y):
								sizes = "the rows of %d behind %d %s" % [extra, front, unit]
	t.check(sizes == "", "a formation's size and the depth of its ranks are those of its places (%s)" % ("of every kind" if sizes == "" else sizes))
	var w := SQ._world()
	var field := WarField.fixed([0, 0, 0, 0, 0])
	var works := WarWorks.new().setup(field, {"works": {"stakes": 1, "barricade": 1}})
	var man: Person = (w.crowd as Crowd).citizens[0]
	man.design_wanted = "holy_knight"
	var box := works.slows_in()
	var slowed := 0
	var outside := 0
	for x in int(WarField.MAP.size.x / 0.1):
		for y in int(WarField.MAP.size.y / 0.1):
			man.ground_pos = WarField.MAP.position + Vector2(x, y) * 0.1
			if works.pace_mult(man, true) != 1.0:
				slowed += 1
				outside += 0 if box.has_point(man.ground_pos) else 1
	t.check(slowed > 100 and outside == 0, "no work slows a man outside the works' box (%d places slow, %d of them outside)" % [slowed, outside])
	works.free()
	var none := WarWorks.new().setup(field, {"works": {}})
	t.check(not none.slows_in().has_area(), "and with no works there is no box")
	none.free()
	SQ._done(w)


## CrusadeDirector._way_cuts() written out: each sample laid into the body's frame by itself.
static func _crossing(eng_at: Vector2, on: PackedVector2Array, at: Vector2, face: Vector2) -> Dictionary:
	var cut := PackedFloat32Array([INF, INF])
	var was := Vector2.INF
	var across := Vector2(-face.y, face.x)
	for k in 2 * CrusadeDirector.WAY_BACK + 1:
		var g := on[k] - at
		var now := Vector2(g.dot(across), g.dot(face))
		for i in 2:
			var to := -CrusadeDirector.WAY_DEEP * float(i)
			if cut[i] == INF and was != Vector2.INF and (was.y > to) != (now.y > to):
				cut[i] = lerpf(was.x, now.x, (was.y - to) / (was.y - now.y))
		was = now
	if cut[0] == INF:
		return {}
	return {"x": cut[0], "lean": (cut[1] - cut[0]) / CrusadeDirector.WAY_DEEP if cut[1] != INF else 0.0, "ahead": (eng_at - at).dot(face)}


## A road measured once for everybody who stands on it is the road walked afresh by each: while the lead goes on between two of its points, drops one, turns a corner or stands, and when the road is laid anew.
static func _roads(t) -> void:
	var road := WarBattalion.Trail.new()
	var lead := Vector2(-3.0, 7.0)
	var way := Vector2(0.8, 0.6)
	road.lay(lead, way)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var bad := ""
	var kept := 0
	for f in 900:
		if f % 150 == 149:
			way = way.rotated(rng.randf_range(-2.0, 2.0))
		if f % 7 != 0:  # (now and then he stands)
			lead += way * rng.randf_range(0.0, 0.12)
		if f % 3 != 0 and f != 400 and f != 401:  # (he is asked for his road before it is told of him, and after)
			road.follow(lead)
		if f == 400:  # (laid anew where he stands, the way he came from another one)
			road.lay(lead, way)
		if f == 401:
			road.lay(lead, -way)
		var backs := PackedFloat32Array([rng.randf_range(0.0, 3.0), 0.0, rng.randf_range(0.0, 9.0), -1.0, rng.randf_range(0.0, 40.0), 1.0, rng.randf_range(55.0, 75.0), 1.0])
		if f % 5 != 0:  # (most frames nobody stands far behind)
			backs.resize(4)
		kept += 1 if road._measured == road._laid and road._line[0] == lead else 0
		var ones := PackedVector2Array()
		if f % 2 == 0:  # (one by one before all of them at once, and after: whichever comes first measures the road)
			for back in backs:
				ones.append(road.at(lead, back))
		var pts := road.points(lead, backs)
		if f % 2 == 1:
			for back in backs:
				ones.append(road.at(lead, back))
		for k in backs.size():
			var due := _walked(road, lead, backs[k])
			if pts[k] != due or ones[k] != due:
				bad = "frame %d, %.3f behind: %s and %s, due %s" % [f, backs[k], pts[k], ones[k], due]
	t.check(bad == "" and kept > 20, "a road measured once is the road walked afresh, to the last digit (%s; %d frames kept)" % ["900 frames" if bad == "" else bad, kept])


## The point of `road` `back` units behind `lead`, walked down from him.
static func _laid_anew(t) -> void:
	var bad := ""
	for first in 2:  # (asked for one point first, and for all of them)
		var road := WarBattalion.Trail.new()
		var lead := Vector2(3.0, 2.0)
		road.lay(lead, Vector2.RIGHT)
		road.points(lead, PackedFloat32Array([0.5, 4.0]))
		road.lay(lead, Vector2.DOWN)  # (another road that ends where the first one does)
		var one := road.at(lead, 3.0) if first == 0 else Vector2.INF
		var all := road.points(lead, PackedFloat32Array([3.0]))
		var due := _walked(road, lead, 3.0)
		if (first == 0 and one != due) or all[0] != due or due.distance_to(lead + Vector2.UP * 3.0) > 0.01:
			bad = "%s and %s, due %s" % [one, all[0], due]
	t.check(bad == "", "a road laid anew to the same place is measured anew (%s)" % ("both ways" if bad == "" else bad))


static func _walked(road: WarBattalion.Trail, lead: Vector2, back: float) -> Vector2:
	if back <= 0.0:
		return lead
	var prev := lead
	var left := back
	for i in WarBattalion.TRAIL_POINTS:
		var q := road.pts[posmod(road.head - i, WarBattalion.TRAIL_POINTS)]
		var seg := prev.distance_to(q)
		if seg >= left:
			return prev.lerp(q, left / seg) if seg > 0.0001 else q
		left -= seg
		prev = q
	return prev + road._past() * left


## A column on the road: it stands, goes round a corner and stands again, men fall and those behind them step up, some walk on their own feet. What its layer keeps of its rows and of its men's places in them
## is what they would be made anew.
static func _columns(t) -> void:
	var a := March._long_column()
	var b: WarBattalion = a[1]
	var sq: WarSquad = a[2]
	var log := _log()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	March._go_column(a, 1.0, func() -> void: _twin(log, sq, a[3], rng))
	b.order(WarSquad.Order.MARCH, March.CORNER + Vector2(0.0, 9.0))
	March._go_column(a, 9.0, func() -> void: _twin(log, sq, a[3], rng))
	b.order(WarSquad.Order.HOLD, sq.lead())
	March._go_column(a, 2.0, func() -> void: _twin(log, sq, a[3], rng))
	for back: float in [1.75, 0.5]:  # (another place in the block's column, with the same rows)
		b._off[sq] = Vector2(0.0, back)
		March._go_column(a, 0.5, func() -> void: _twin(log, sq, a[3], rng))
		t.check(absf(float(sq.column_back.call()) - back) < 0.001, "(the column went %.2f behind the block's lead)" % float(sq.column_back.call()))
	_told(t, log, "a column's")
	t.check((a[3] as WarRankLayer).in_trail() and int(log.faces) > 1, "(it was on the road throughout, its rows facing %d ways)" % log.faces)
	(log.other as WarRankLayer).free()
	March._end_column(a)


## A squad with its ranks in lines: it charges, turns and stands.
static func _bodies(t) -> void:
	var a := March._lone(WarSquad.SIDE_HALCYON)
	var sq: WarSquad = a[1]
	sq.ranks.run_max = 0.0  # (two layers ask for the points in one frame, and a man held to his pace is given no more time by the second)
	var log := _log()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var each := func() -> void: _twin(log, sq, sq.rank_layer, rng)
	sq.order(WarSquad.Order.CHARGE, March.MID + Vector2(9.0, 0.0))
	March._go(a[0], [], 5.0, each)
	sq.order(WarSquad.Order.CHARGE, March.MID + Vector2(9.0, 6.0))
	March._go(a[0], [], 5.0, each)
	_told(t, log, "a body's")
	t.check(int(log.steps) > 8 and int(log.whole) == 0, "nor is the whole record made where men only set off or came to their places (%d of %d frames)" % [log.whole, log.steps])
	(log.other as WarRankLayer).free()
	March._over(a[0])


## A body comes on over the edge of the map, goes back behind it and comes on again: at every frame those before the veil are drawn, each as far faded in as he is past it, and the others are not; and once they
## all are well past it, it is drawn again only where its picture has changed.
static func _veil(t) -> void:
	var a := March._lone(WarSquad.SIDE_HALCYON)
	var sq: WarSquad = a[1]
	var r := sq.ranks
	var edge := March.MID.x + 1.0
	r.veil_x = edge
	r._touch()
	var layer := sq.rank_layer
	layer.mark_dirty()
	var log := {"bad": "", "hidden": 0, "half": 0, "whole": 0, "again": 0, "f": 0, "last": 0.0}
	var each := func() -> void:
		log.f += 1
		layer._rebuild()
		var drawn := {}
		for i in layer._order:
			drawn[i] = true
		var fading := false
		log.last = INF
		for i in r.size():
			if not r.is_living(i):
				continue
			var past := r.pos[i].x - edge
			log.last = minf(log.last, past)
			var due := clampf(past / WarRankLayer.FADE_GROUND, 0.0, 1.0)
			log.hidden += 1 if past < 0.0 else 0
			log.half += 1 if due > 0.0 and due < 1.0 else 0
			fading = fading or due < 1.0
			if drawn.has(i) != (past >= 0.0) or (past >= 0.0 and layer._lit_faded(i).a != Color(1.0, 1.0, 1.0, due).a):
				log.bad = "frame %d: rank %d, %.3f past it, is drawn %s" % [log.f, i, past, str(layer._lit_faded(i).a) if drawn.has(i) else "not at all"]
		if layer._veiling != fading:
			log.bad = "frame %d: the layer takes them for %s" % [log.f, "fading in" if layer._veiling else "whole"]
		if not fading:
			log.whole += 1
			log.again += 1 if not layer._fade.is_empty() else 0
	for to: float in [17.0, -6.0, 17.0]:
		sq.order(WarSquad.Order.CHARGE, March.MID + Vector2(to, 0.0))
		March._go(a[0], [], 24.0, each)
	t.check(log.bad == "" and int(log.hidden) > 1000 and int(log.half) > 100, "whoever comes on over the map's edge is drawn as far as he is past it (%s; %d men and frames behind it, %d fading in)" % ["at every frame" if log.bad == "" else log.bad, log.hidden, log.half])
	t.check(int(log.whole) > 300 and int(log.again) == 0, "and a body well past it is drawn as one that never had a veil (%d frames, %d otherwise; the last man ends %.1f past it)" % [log.whole, log.again, log.last])
	March._over(a[0])


## A man of a body that stands sets off and is in his place again, on the pixel he stood on: only how he is drawn changes, both times, and he is drawn again.
static func _steps(t) -> void:
	var a := March._lone(WarSquad.SIDE_HALCYON)
	var sq: WarSquad = a[1]
	var r := sq.ranks
	var layer := sq.rank_layer
	sq.order(WarSquad.Order.HOLD, sq.lead())
	March._go(a[0], [], 3.0, func() -> void: pass)
	layer.mark_dirty()
	layer._lead_rec = Vector2.INF
	layer._rebuild()
	var bad := ""
	var n := 0
	for i in r.size():
		if r.state[i] != WarRanks.State.IN_RANK or r.loose[i] == 1:
			continue
		n += 1
		var stood := _picture(layer)
		layer._key_at.resize(r.size() + 1)
		r._untie(i, r.pos[i])
		r._touch()
		layer._stirred = false
		layer._rebuild()
		if _picture(layer) == stood or not layer._stirred or not layer._walkers.has(i):
			bad = "rank %d sets off" % i
		r._tie(i)
		r.state[i] = WarRanks.State.IN_RANK
		r._stepping -= 1
		r._touch()
		layer._stirred = false
		layer._rebuild()
		if _picture(layer) != stood or not layer._stirred or layer._walkers.has(i):
			bad = "rank %d is in his place" % i
		if layer._key_at.size() == r.size():
			bad = "rank %d: the whole record was made" % i
	t.check(n > 10 and bad == "", "a man who sets off, or has come to his place, is drawn anew and nobody else is looked up (%d men%s)" % [n, "" if bad == "" else ": " + bad])
	March._over(a[0])


## A column in a bend, and one thing about it changed at a time while nothing else is: each time its record is the one of a layer that keeps nothing. Then the thing is put back, and it is so again.
static func _inputs(t) -> void:
	var a := March._long_column()
	var b: WarBattalion = a[1]
	var sq: WarSquad = a[2]
	var layer: WarRankLayer = a[3]
	var r := sq.ranks
	b.order(WarSquad.Order.MARCH, March.CORNER + Vector2(0.0, 9.0))
	var bent := func() -> bool:  # (some of its rows face another way than the body)
		var other_way := 0
		for i in layer._order:
			other_way += 1 if layer._faces[i] != 0 else 0
		return other_way > 5 and other_way < layer._order.size() - 5
	for k in 80:
		March._go_column(a, 0.1)
		if bent.call():
			break
	r.run_max = 0.0  # (no time passes from here on, and a man held to his pace would stay where he is)
	t.check(bent.call() and layer.in_trail(), "(the column stands in a bend, its rows facing two ways)")
	var other := WarRankLayer.new()
	other.setup(sq, r, "crusader_footman", Color.WHITE)
	# One man of a row that faces as the body does and one of a row that does not; one of the first row and one of the last.
	var here := -1
	var there := -1
	for i in layer._order:
		if r.loose[i] == 0 and layer._gait[i] == 0:
			here = i if layer._faces[i] == 0 else here
			there = i if layer._faces[i] != 0 else there
	var by_slot := Array(layer._order)
	by_slot.sort_custom(func(i: int, j: int) -> bool: return r.slot[i] < r.slot[j])
	var first: int = by_slot[0]
	var last: int = by_slot[by_slot.size() - 1]
	var trail := sq.column_trail
	var ys := layer._row_ys.duplicate()
	var body := layer._face_idx
	var mark := layer._faces[there] - 1
	var dress := layer._dress
	var files := r.files
	var swap := func(arr: StringName, i: int, j: int) -> void:
		var list: Variant = r.get(arr)
		var v: Variant = list[i]
		list[i] = list[j]
		list[j] = v
		r.set(arr, list)
	var more := func() -> void:  # (a row between the first two, with nobody in it)
		r._tpl.append(Vector2(0.0, (ys[0] + ys[1]) * 0.5))
		r.layout += 1
	var fewer := func() -> void:
		r._tpl.pop_back()
		r.layout += 1
	var abreast := func(n: int) -> void:  # (never without new places: WarSquad.ranks_resync())
		r.files = n
		r.layout += 1
	var places := func() -> void:
		swap.call(&"local", here, there)
		swap.call(&"cur", here, there)
	var ways := {
		"how far its men have dressed": [func() -> void: layer._dress = 0.4 if dress > 0.7 else 1.0, func() -> void: layer._dress = dress],
		"its rows": [more, fewer],
		"how many stand abreast": [abreast.bind(2), abreast.bind(files)],
		"whose slot is whose": [func() -> void: swap.call(&"slot", first, last), func() -> void: swap.call(&"slot", first, last)],
		"whose place is whose": [places, places],
		"the way the body faces": [func() -> void: layer._face_idx = mark, func() -> void: layer._face_idx = body],
		"whether it is on the road": [func() -> void: sq.column_trail = Callable(), func() -> void: sq.column_trail = trail],
	}
	for what: String in ways:
		layer._rebuild()
		var was := [r.pos.duplicate(), _picture(layer), layer.position, layer._row_of.duplicate()]
		var bad := ""
		var told := false
		for change: Callable in ways[what]:
			change.call()
			r._touch()
			layer._rebuild()
			told = told or [r.pos.duplicate(), _picture(layer), layer.position, layer._row_of.duplicate()] != was
			if bad == "":
				bad = _otherwise(other, sq, layer)
		t.check(told and bad == "", "a column's record is made for %s (%s)" % [what, "it changed nothing" if not told else ("as made anew" if bad == "" else bad)])
	other.free()
	March._end_column(a)


## A store whose men get places farther out while it goes on along the field's edge: whoever would stand beyond it is held at it, in that very frame and in the next.
static func _edge(t) -> void:
	for at_once in 2:
		var twins: Array[WarRanks] = [_store(null), _store(null)]
		var lead := Vector2.ZERO
		var bad := ""
		var held := 0
		for r in twins:
			r.run_max = 0.0
			r.field_rect = Rect2(-40.0, -14.0, 80.0, 28.0)
		for f in 8:
			lead += Vector2(0.05, 0.0)
			for r in twins:
				if f != 4 or at_once == 1:
					r.set_frame(lead, Vector2.RIGHT)
				if f == 4:
					for i in r.size():
						r.cur[i] *= Vector2(12.0, 1.0)
						r.local[i] = r.cur[i]
					r._touch()
				if r == twins[1]:
					r._placed_lead = Vector2.INF
					r._placed_cur = PackedVector2Array()
					r._reach = -1.0
				r.refresh()
			if twins[0].pos != twins[1].pos and bad == "":
				bad = "frame %d" % f
			if f > 4:
				for p in twins[1].pos:
					held += 1 if p.y == -14.0 or p.y == 14.0 - 0.01 or absf(p.y - 13.99) < 0.0001 else 0
		t.check(bad == "" and held > 20, "men whose places move out over the field's edge are held at it (%s; %s; %d men and frames)" % ["as it goes on" if at_once == 1 else "and it goes on then", "the same throughout" if bad == "" else bad, held])


## A squad that has faced where it is to face is not turned again; told to face another way, or turned by somebody else, it is: at every frame it faces the way it would if it knew nothing of the last one.
static func _faced(t) -> void:
	var a := March._lone(WarSquad.SIDE_HALCYON)
	var sq: WarSquad = a[1]
	var bad := ""
	var spared := 0
	var turned := 0
	sq.order(WarSquad.Order.HOLD, sq.lead())
	for f in 2400:
		sq.face_to = Vector2.from_angle([0.0, 0.2, -0.1, 0.15][(f / 300) % 4])  # (each less than a turn that is walked)
		if f % 300 == 150:
			sq.facing = sq.facing.rotated(0.05)  # (turned by somebody else)
		var from := sq.facing
		spared += 1 if sq.face_to == sq._faced_for and from == sq._faced else 0
		sq._advance(STEP)
		var got := sq.facing
		sq.facing = from
		var known := [sq._faced_for, sq._faced]
		sq._turn(sq.face_to, STEP)
		if sq.facing != got and bad == "":
			bad = "frame %d: from %s to %s, due %s" % [f, from, got, sq.facing]
		sq.facing = got
		sq._faced_for = known[0]
		sq._faced = known[1]
		turned += 1 if got != from else 0
	t.check(bad == "" and spared > 600 and turned > 60, "a squad that faces its way to the last digit is not turned again, and any other is (%s; %d frames spared, %d turned)" % ["the same throughout" if bad == "" else bad, spared, turned])
	March._over(a[0])


## A squad that is spared its turn still measures how far back its ranks stand in the very step in which they were laid out anew: measured later, at its next turn, the ranks have moved on, and it wheels at another pace.
## (2026-12-28: one battle of the records, with hazards laid, ended otherwise.)
static func _faced_measured(t) -> void:
	var a := March._lone(WarSquad.SIDE_HALCYON)
	var sq: WarSquad = a[1]
	sq.order(WarSquad.Order.HOLD, sq.lead())
	sq.face_to = Vector2.from_angle(0.2)
	for f in 300:
		sq._advance(STEP)
	var spared: bool = sq.face_to == sq._faced_for and sq.facing == sq._faced
	sq.ranks.layout += 1  # (laid out anew: a column taken in, a new shape)
	sq._advance(STEP)
	t.check(spared and sq.carries_ranks() and sq._box_layout == sq.ranks.layout, "a squad that need not turn measures its ranks when they are laid out anew (spared %s, measured for layout %d of %d)" % [spared, sq._box_layout, sq.ranks.layout])
	March._over(a[0])


## A host that holds every place it reads against the place the man's squad gives him.
class Asks extends WarHost:
	var read := 0
	var wrong := 0

	func _place_of(sq: WarSquad, p: Person) -> Vector2:
		read += 1 if _laid else 0
		var at := super(sq, p)
		if at != sq.slot_of(p):
			wrong += 1
		return at


## Of the men out of a squad's ranks the first has its points made, and the others' places are read from them; wherever the squad has gone since, and whichever squad was asked before, that is where their
## places are.
static func _places_read(t) -> void:
	var s := Rig.world(false)
	var d: Rig.RigDirector = s.d
	var host := Asks.new()
	host.setup(d, Rig.SEED)
	d.war_host = host
	var two: Array[WarSquad] = [Rig.block(s, 20, 40), Rig.block(s, 20, 40, WarSquad.SIDE_HALCYON, Rig.AT + Vector2(0.0, 9.0))]
	Rig.run_for(s, 1.0)
	for sq in two:
		for i: int in [3, 9, 17, 25]:
			host.wake(sq, i, WarSquad.Wake.POWER)
	Rig.run_for(s, 0.5)
	host.read = 0
	var nobody: Array[Person] = []
	for f in 60:
		for sq in two:
			sq._lead += Vector2(0.03, -0.02)
			host._sleep_quiet(sq, nobody, 0)
	t.check(host.read >= 60 * 2 * 2 and host.wrong == 0, "the places of the men out of the ranks are read from the points made for the first of them (%d read), and are theirs (%d are not)" % [host.read, host.wrong])
	Rig.done(s)


## A glass twin that a power has turned against the squad is a foe on his feet to it, also after a blow that lays people down: he is among the foes it sees, and somebody goes for him.
static func _glass_foe(t) -> void:
	var s := Rig.world()
	var d: Rig.RigDirector = s.d
	var field: EnemyField = s.field
	var sq := Rig.block(s, 20, 40)
	Rig.run_for(s, 0.5)
	for how: String in ["who stands", "knocked down", "laid down by force"]:
		var tw: Person = GlassTwins.Twin.new()
		tw.set_meta(&"glass_twin", true)
		tw.set_meta(&"decoy", true)
		tw.field = field
		tw.grid = s.grid
		tw.env = s.env
		tw.mind = Person.Mind.CALM
		tw.side = WarSquad.SIDE_OURS
		tw.ground_pos = sq.lead() + sq.facing * 1.2
		tw.anchor = tw.ground_pos
		tw._target = tw.ground_pos
		(s.node as Node).add_child(tw)
		field.add(tw)
		if how != "who stands":
			tw.knock_down(1.0, how == "laid down by force")
		var seen := sq._foes_within(tw.ground_pos, 1.0).has(tw)
		var listed := (d.war_host._standing()[0] as Array).has(tw)
		Rig.run_for(s, 1.0)
		var on_him := 0
		for p in sq.members():
			on_him += 1 if p.fight_target == tw else 0
		t.check(seen and listed and on_him > 0, "a glass twin %s is a foe to a squad (seen %s, in the host's list %s, %d men go for him)" % [how, seen, listed, on_him])
		field.remove(tw)
		tw.inside = true
		tw.state = DummyEnemy.State.DEAD
		Rig.run_for(s, 0.5)
	Rig.done(s)


## A layer whose _draw_rows() is the game's own, word for word (read from its file), but which notes every call in `calls` instead of making it: a call of the engine's own can be neither listened to nor, headless, looked at.
static func _telling() -> GDScript:
	var text := FileAccess.get_file_as_string("res://src/game/war/war_rank_layer.gd").replace("\r\n", "\n")
	var from := text.find("func _draw_rows(")
	var body := text.substr(from, text.find("\n\n\n", from) - from)
	var told := GDScript.new()
	told.source_code = "extends WarRankLayer\nvar calls := []\n\n\nfunc _told(tex: Texture2D, at: Rect2, src: Rect2, col: Color, _a: bool, _b: bool) -> void:\n\tcalls.append([tex, at, src, col])\n\n\n" \
			+ body.replace("ci.draw_texture_rect_region(", "_told(") + "\n"
	return told if from > 0 and body.count("ci.draw_texture_rect_region(") == body.count("ci.draw") and told.reload() == OK else null


## What a _telling() layer draws otherwise than each man's own answers say, as it stands now ("": nothing): for every man of its order his shadow, then his body, at his place, cut from src_of(), in light_of().
## `seen` counts the men by what they do, the body's clip and the light.
static func _misdrawn(layer: WarRankLayer, seen: Dictionary) -> String:
	var r := layer._ranks
	var calls: Array = layer.get(&"calls")
	calls.clear()
	layer._draw_rows(layer, layer._order, Vector2.ZERO)
	var n := layer._order.size()
	if n == 0 or calls.size() != 2 * n:
		return "%d calls for %d men" % [calls.size(), n]
	var cell: Vector2 = layer._info[3]
	var foot: Vector2 = layer._info[2]
	var k: float = layer._info[7]
	for j in n:
		var i := layer._order[j]
		var does := "stands"
		if r.loose[i] == 1:
			does = "goes" if r.on_way[i] == 1 else "waits"
		elif r.state[i] == WarRanks.State.STEPPING:
			does = "steps"
		if layer.face_of(i) != layer._face_idx:
			does += " turned"
		var light := layer.light_of(i)
		if i < layer._fade.size():
			light.a *= layer._fade[i]
		var clip := WarRankLayer.ANIM_WALK if does.begins_with("steps") and layer._anim == WarRankLayer.ANIM_IDLE else layer._anim
		var under: Array = Person.foot_shadow(PeopleArt.under(layer._info, clip * 4 + layer._face_idx, Rect2(-4, -1, 9, 2)), DummyEnemy.COL_SHADOW)
		if calls[j] != [layer._info[8][0], Rect2(layer._rel[i] + (under[0] as Rect2).position, (under[0] as Rect2).size), layer._info[8][1], (under[1] as Color) * light]:
			return "the shadow of man %d, who %s (clip %d): %s" % [i, does, layer._anim, calls[j]]
		if calls[n + j] != [layer._info[6], Rect2(layer._rel[i] - foot * k, cell * k), layer.src_of(i), light]:
			return "man %d, who %s (clip %d): %s, due %s in %s" % [i, does, layer._anim, calls[n + j], layer.src_of(i), light]
		var key := "%s, clip %d, %s" % [does, layer._anim, "plain" if layer._lit.is_empty() and layer._fade.is_empty() else "lit"]
		seen[key] = int(seen.get(key, 0)) + 1
	return ""


## Every man of a block is drawn from the cell src_of() gives him, in his own light: whether he stands, steps, goes or waits on his own feet, to the body's front or turned from it, while the body stands, walks or
## runs, in the world's own light, by a fire and coming on from beyond the edge. One such man alone in the block, and all of them together.
static func _drawn(t) -> void:
	var a := March._lone(WarSquad.SIDE_HALCYON)
	var sq: WarSquad = a[1]
	var hz := WarHazards.new().setup(null, HZ.ShutGrid.new())
	var told := _telling()
	t.check(told != null, "the layer's own drawing can be listened to")
	if told == null:
		March._over(a[0])
		return
	var kinds := ["steps", "steps turned", "goes", "goes turned", "waits", "waits turned"]
	var clips := [WarRankLayer.ANIM_IDLE, WarRankLayer.ANIM_WALK, WarRankLayer.ANIM_RUN]
	var bad := ""
	var seen := {}
	for only in kinds.size() + 2:  # (nobody, each kind alone, all of them)
		for clip: int in clips:
			var r := _store(hz)
			r.set_frame(sq.lead(), sq.facing)
			r.refresh()
			var layer: WarRankLayer = told.new()
			layer.setup(sq, r, "crusader_footman", Color.WHITE)
			layer._anim = clip
			layer._face_idx = WarRankLayer.facing_index(sq.way())
			for i in r.size():
				r.phase[i] = fposmod(float(i) * 0.377, 1.0)
			for k in kinds.size():
				if only != k + 1 and only != kinds.size() + 1:
					continue
				var i := 8 + 7 * k
				var turned := String(kinds[k]).ends_with("turned")
				if k < 2:
					r.cur[i] = r.local[i] + (Vector2(1.5, 0.0) if turned else Vector2(0.0, 0.8))
					r._begin_step(i)
				else:
					r._untie(i, r.pos[i] + Vector2(0.3, 0.2))
					r.on_way[i] = 1 if k < 4 else 0
					r.way_of[i] = -sq.facing if turned else sq.facing
			r._touch()
			layer._rebuild()
			for look in 3:  # (plain, by a fire, and with the fade of men who come on)
				if look > 0:
					layer._lit.resize(r.size())
				if look > 1:
					layer._fade.resize(r.size())
				for i in r.size():
					if look > 0:
						layer._lit[i] = Color(1.0 + 0.01 * i, 1.0, 1.0 - 0.01 * i)
					if look > 1:
						layer._fade[i] = float(i % 5) / 4.0
				for clock: float in [0.0, 0.31, 0.77, 1.9, 12.45]:
					layer._clock = clock
					if bad == "":
						bad = _misdrawn(layer, seen)
				for joined: int in [0, 12]:  # (every third man covers himself from arrows; then twelve have joined the block since)
					layer._covers = PackedFloat32Array()
					layer._covers.resize(r.size() - joined)
					for i in range(0, layer._covers.size(), 3):
						layer._covers[i] = INF
					if bad == "":
						bad = _misdrawn(layer, seen)
				layer._covers = PackedFloat32Array()
			layer.free()
	var missing: Array[String] = []
	for kind: String in ["stands"] + kinds:
		for clip: int in clips:
			for light: String in ["plain", "lit"]:
				if not seen.has("%s, clip %d, %s" % [kind, clip, light]):
					missing.append("%s, clip %d, %s" % [kind, clip, light])
	t.check(bad == "" and missing.is_empty(), "every man of a block is drawn from his own cell in his own light (%s; never seen: %s)" % ["the same throughout" if bad == "" else bad, missing])
	March._over(a[0])


## The same of a column that goes round a corner, whose rows face their own ways, with men who fall, step up and walk on their own feet.
static func _drawn_column(t) -> void:
	var a := March._long_column()
	var sq: WarSquad = a[2]
	var layer: WarRankLayer = a[3]
	var told := _telling()
	if told == null:
		March._end_column(a)
		return
	var mine: WarRankLayer = told.new()
	mine.setup(sq, sq.ranks, "crusader_footman", Color.WHITE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var seen := {}
	var log := {"f": 0, "bad": ""}
	(a[1] as WarBattalion).order(WarSquad.Order.MARCH, March.CORNER + Vector2(0.0, 9.0))
	March._go_column(a, 9.0, func() -> void:
		var r := sq.ranks
		log.f += 1
		if log.f % 60 == 30:
			var i := rng.randi() % r.size()
			var f := r.file_of(i)
			r.kill(i)
			r.settle_file(f)
		if log.f % 60 == 0:
			var i := rng.randi() % r.size()
			if r.is_living(i):
				r._untie(i, r.pos[i] + Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)))
				r._touch()
		for k: StringName in [&"_dress", &"_face_idx", &"_anim", &"_clock"]:
			mine.set(k, layer.get(k))
		mine._rebuild()
		if log.bad == "":
			log.bad = _misdrawn(mine, seen)
			if log.bad != "":
				log.bad = "frame %d: %s" % [log.f, log.bad])
	var walks := "clip %d, plain" % WarRankLayer.ANIM_WALK
	t.check(log.bad == "" and int(seen.get("stands turned, " + walks, 0)) > 100 and seen.has("steps turned, " + walks) and seen.has("goes turned, " + walks), "every man of a column is drawn from his own cell (%s; %d frames, %s)" \
			% ["the same throughout" if log.bad == "" else log.bad, log.f, seen])
	mine.free()
	March._end_column(a)


## A block that has taken in the men of a column knows the pace of each of them: when it walks a turn next, each goes at his own and comes to his place.
static func _adopted(t) -> void:
	var hz := WarHazards.new().setup(null, HZ.ShutGrid.new())
	var r := _store(hz)
	var other := _store(hz)
	var lead := Vector2(4.0, -3.0)
	r.set_frame(lead, Vector2.RIGHT)
	other.set_frame(lead - Vector2(10.0, 0.0), Vector2.RIGHT)
	r.refresh()
	other.refresh()
	var list := PackedInt32Array()
	var places := PackedInt32Array()
	var at := PackedVector2Array()
	var offs: Array[Vector2] = r._tpl.duplicate()
	for j in 12:
		list.append(j)
		places.append(60 + j)
		at.append(other.pos[j])
		offs.append(Vector2((float(j % 6) - 2.5) * 0.7, 9.0 + float(j / 6) * 0.8))
	var made := r.adopt_rows(other, list, places, at, lead, Vector2.RIGHT)
	r.set_locals(offs, PackedFloat32Array())
	r.refresh()
	var was := r.pos.duplicate()
	r.run_max = 0.0  # (as WarSquad._ranks_turn does)
	r.go_pace = 3.0
	r.turn_time = 0.0  # (every man at his own pace)
	r.set_frame(lead, Vector2.DOWN)
	r.turn_from(was, lead)
	var most := {}
	for f in 1200:
		var before := r.pos.duplicate()
		r.advance(STEP)
		r.refresh()
		for i in made:
			if r.loose[i] == 1:  # (the last bit onto his place is no step)
				most[i] = maxf(float(most.get(i, 0.0)), before[i].distance_to(r.pos[i]) / STEP)
	var wrong := ""
	for i in made:
		var due := WarRanks.STEP_PACE * WarRanks.pace_of(i)
		var place := lead + Vector2(-1.0, 0.0) * r.local[i].x - Vector2.DOWN * r.local[i].y
		if absf(float(most.get(i, 0.0)) - due) > 0.01 or r.pos[i].distance_to(place) > 0.05:
			wrong = "man %d went at %.3f, due %.3f, and stands %.2f off his place" % [i, most.get(i, 0.0), due, r.pos[i].distance_to(place)]
	t.check(made.size() == 12 and wrong == "", "men taken in from a column walk the block's next turn each at his own pace (%s)" % ("all 12" if wrong == "" else wrong))


static func _log() -> Dictionary:
	return {"f": 0, "bad": "", "missed": "", "kept": 0, "steps": 0, "whole": 0, "faces": 0, "other": null, "last": []}


## One frame of `sq` whose ranks `layer` draws: its record as it makes it, and that of another layer from which everything it keeps is taken before.
static func _twin(log: Dictionary, sq: WarSquad, layer: WarRankLayer, rng: RandomNumberGenerator) -> void:
	var r := sq.ranks
	if log.other == null:
		log.other = WarRankLayer.new()
		(log.other as WarRankLayer).setup(sq, r, "crusader_footman", Color.WHITE)
	var b: WarRankLayer = log.other
	log.f += 1
	if log.f % 90 == 45:
		var i := rng.randi() % r.size()
		var f := r.file_of(i)
		r.kill(i)
		r.settle_file(f)
	if log.f % 200 == 150:
		var i := rng.randi() % r.size()
		if r.is_living(i):
			r._untie(i, r.pos[i] + Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)))
			r._touch()
	var was := _picture(layer)
	layer._stirred = false
	var same := layer._same_men(Vector2i(r.first_slot - r.seat0, r.files))
	log.kept += 1 if same else 0
	layer._rebuild()
	if log.last.size() == 4 and log.last[0] != r.state and log.last[1] == r.slot and log.last[2] == r.local and log.last[3] == r.layout and _others(log.last[0]) == _others(r.state):
		log.steps += 1
		log.whole += 1 if layer._key_at.size() == r.size() else 0
	log.last = [r.state.duplicate(), r.slot.duplicate(), r.local.duplicate(), r.layout]
	layer._key_at.resize(r.size() + 1)  # (a whole record cuts it to the men there are: longer in the next frame, none has been made since, neither by the squad's own turn nor here)
	var now := _picture(layer)
	if now != was and not layer._stirred and log.missed == "":
		log.missed = "frame %d" % log.f
	if log.bad == "":
		log.bad = _otherwise(b, sq, layer)
		if log.bad != "":
			log.bad = "frame %d: %s" % [log.f, log.bad]
	var ways := {}
	for f in layer._row_faces:
		ways[f] = true
	log.faces = maxi(int(log.faces), ways.size())


## What is otherwise in the record `layer` has made than in that of `b`, from which everything it keeps is taken before ("": nothing).
static func _otherwise(b: WarRankLayer, sq: WarSquad, layer: WarRankLayer) -> String:
	var at := sq.ranks.pos.duplicate()
	for k: StringName in [&"_dress", &"_face_idx", &"_anim", &"_trail_mode"]:
		b.set(k, layer.get(k))
	b._lead_rec = Vector2.INF
	b._sync_changes = -1
	b._rows_layout = -1
	b._row_local = PackedVector2Array()
	b._stood_off = Vector2.INF
	b._asked_base = INF
	b._rebuild()
	if sq.ranks.pos != at:
		return "the men stand elsewhere"
	return "the men are recorded otherwise" if _picture(b) != _picture(layer) or b.position != layer.position or b._box != layer._box or b._walkers != layer._walkers else ""


## The states of a store with nobody told apart by whether he is in his place or on his way to it.
static func _others(state: PackedByteArray) -> PackedByteArray:
	var out := state.duplicate()
	for i in out.size():
		out[i] = 0 if out[i] == WarRanks.State.STEPPING else out[i]
	return out


## Everything a draw takes from a record.
static func _picture(layer: WarRankLayer) -> Array:
	var out := [layer._order.duplicate(), layer._face_idx]
	for i in layer._order:
		out.append([layer._rel[i], layer._gait[i], layer._faces[i]])
	return out


static func _told(t, log: Dictionary, whose: String) -> void:
	t.check(log.bad == "" and int(log.kept) > int(log.f) / 3, "%s record of the same men on other ground is the whole record (%s; %d of %d frames)" % [whose, "the same throughout" if log.bad == "" else log.bad, log.kept, log.f])
	t.check(log.missed == "", "and where it is another picture it is drawn again (%s)" % ("none missed" if log.missed == "" else log.missed))
