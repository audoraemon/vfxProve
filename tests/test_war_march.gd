extends RefCounted
## Marching and turning like men (design 2026-12-27). M1: a man of the ranks who walks more than 45 degrees off his body's front is drawn facing his own way, and faces front again once he stands; a small step
## keeps his face to the front; in a column each row faces the way the road runs where it stands. M2 to M4, M7, M8: a body abreast that must turn by TURN_WALK or more takes its new front at once and its men walk to
## their places, round the end man where it chooses its own ground, at the half step until nearly all are there. Headless on the squad test's strip, the whole body stepped by hand.

const Rig := preload("res://tests/test_war_squad.gd")
const Bat := preload("res://tests/test_war_battalion.gd")
const Powers := preload("res://tests/test_war_ranks_powers.gd")
const Wake := preload("res://tests/test_war_wake.gd")
const DT := 1.0 / 60.0
const FILES := 6
const AT := Vector2(-20.0, -20.0)


static func run(t) -> void:
	_walker_faces_his_way(t)
	_small_step_keeps_the_front(t)
	_walker_wakes_as_drawn(t)
	await _column_rows_face_the_road(t)
	_diagonal_road(t)
	_drawn_as_asked(t)
	_column_left_is_recorded(t)
	_ranks_face_as_the_fighters(t)
	_rows_turn_on_the_same_ground(t)
	_uneven_on_the_march(t)
	_dressed_when_formed(t)
	_halt_in_the_bend(t)
	_back_into_the_bend(t)
	_waits_and_paces(t)
	_turn_is_walked(t)
	_pivot_is_the_end_man(t)
	_line_company_keeps_its_place(t)
	_company_keeps_the_lines_step(t)
	_small_turn_eases(t)
	_half_step(t)
	_turned_again(t)
	_lane_while_turning(t)
	_marching_turn_with_a_man_out(t)
	_asked_often(t)
	_woken_on_the_way(t)
	_route_spent_by_a_fire(t)
	_measured_where_they_stand(t)
	_wide_block_and_a_flank_foe(t)
	_place_in_a_hole(t)
	_broken_while_turning(t)
	_released_while_turning(t)
	_turn_by_a_pit(t)
	_turn_at_the_edge(t)
	_foe_on_the_way(t)
	_no_turn_in_contact(t)
	_few_fight_and_it_turns(t)
	_contact_holds(t)
	_shoots_and_turns(t)
	_let_go_on_the_road(t)
	_let_go_with_men_out(t)
	_let_go_half_dead(t)
	_let_go_and_joined_again(t)
	_road_shorter_than_the_column(t)
	_alone_in_column(t)
	_forms_out_of_the_column(t)
	_new_front_on_the_way(t)
	_between_two_foes(t)
	_comes_and_fronts(t)
	_ranks_beyond_the_edge(t)
	_place_behind_the_front(t)
	_straight_way_shut(t)
	_stands_a_step(t)
	_foes_before_the_new_front(t)
	_met_among_many(t)
	_no_rings_while_turning(t)
	_steps_up_on_the_way(t)
	_falls_as_he_is_drawn(t)
	_charges_on_in_contact(t)


## A squad of nine with sixty ranks behind it, six across, at rest: [world, squad, layer].
static func _body() -> Array:
	var s := Rig._world()
	var sq: WarSquad = Rig._squad(s, WarSquad.SIDE_HALCYON, [Rig._melee("H1", "crusader_footman", 9)], AT)
	sq.rank_layout = _six_files
	var layer: WarRankLayer = Bat._ranked(sq, 60, FILES)
	sq.order(WarSquad.Order.HOLD, AT)
	Rig._run(s, 1.0)
	_tick(layer, 1.0)
	return [s, sq, layer]


static func _six_files(_sq: WarSquad, n: int) -> Dictionary:
	var offs: Array[Vector2] = []
	for j in n:
		offs.append(Vector2((float(j % FILES) - 2.5) * 0.5, 2.0 + float(j / FILES) * 0.5))
	return {"files": FILES, "offs": offs}


static func _tick(layer: WarRankLayer, seconds: float, each := Callable()) -> void:
	for k in roundi(seconds / DT):
		layer.tick(DT)
		if each.is_valid():
			each.call()


static func _end(a: Array) -> void:
	(a[2] as WarRankLayer).free()
	Rig._done(a[0])


## The body's places laid out anew three rows further back (every man walks there on his own feet).
static func _lay_back(ranks: WarRanks, rows: float) -> void:
	var offs: Array[Vector2] = []
	for k in ranks._tpl.size():
		offs.append(ranks._tpl[k] + Vector2(0.0, rows * ranks._row_depth()))
	var phases := PackedFloat32Array()
	phases.resize(offs.size())
	ranks.walk_next = true
	ranks.set_locals(offs, phases)


static func _walker_faces_his_way(t) -> void:
	var a := _body()
	var sq: WarSquad = a[1]
	var layer: WarRankLayer = a[2]
	var ranks := sq.ranks
	var i := 8
	var front := layer.face_index()
	t.check(layer.face_of(i) == front and not ranks.walks_his_way(i), "at rest he faces the body's front")
	_lay_back(ranks, 3.0)
	_tick(layer, 0.5)
	var way := WarRankLayer.facing_index(ranks.way_of[i])
	t.check(ranks.state[i] == WarRanks.State.STEPPING and way != front, "he walks back (%s, front %d, way %d)" % [ranks.way_of[i], front, way])
	t.check(ranks.walks_his_way(i) and layer.face_of(i) == way and ranks.facing_of(i) == ranks.way_of[i], "walking, he faces the way he walks (%d, way %d)" % [layer.face_of(i), way])
	_tick(layer, 4.0)
	t.check(ranks.state[i] == WarRanks.State.IN_RANK and not ranks.walks_his_way(i) and layer.face_of(i) == front and ranks.facing_of(i) == sq.facing, "in his place he faces front again")
	_end(a)


static func _small_step_keeps_the_front(t) -> void:
	var a := _body()
	var sq: WarSquad = a[1]
	var layer: WarRankLayer = a[2]
	var ranks := sq.ranks
	var front := layer.face_index()
	var d := ranks._row_depth()
	ranks.kill(2)
	ranks.settle_file(ranks.file_of(2))
	_tick(layer, 0.2)
	var i := 8
	t.check(ranks.state[i] == WarRanks.State.STEPPING and layer.face_of(i) == front, "closing up one row he keeps his face to the front")
	_tick(layer, 3.0)
	var j := 9
	ranks.place(j, ranks.local[j] + Vector2(0.0, 0.6 * d))
	_tick(layer, 0.2)
	t.check(ranks.state[j] == WarRanks.State.STEPPING and layer.face_of(j) == front and ranks.facing_of(j) == sq.facing, "giving ground less than a row he keeps it too")
	_tick(layer, 3.0)
	ranks.place(j, ranks.local[j] + Vector2(0.0, 3.0 * d))
	_tick(layer, 0.2)
	var back := WarRankLayer.facing_index(-sq.facing)
	t.check(back != front and ranks.walks_his_way(j) and layer.face_of(j) == back and ranks.way_of[j].dot(-sq.facing) > 0.99, "a step of three rows back turns him round (%s)" % ranks.way_of[j])
	_end(a)


## The man who wakes to a Person while he walks shows the cell he was drawn with.
static func _walker_wakes_as_drawn(t) -> void:
	var s := Powers.world()
	var sq := Powers.block(s, 20, 40)
	Powers.run_for(s, 1.0)
	var ranks := sq.ranks
	var i := 8
	ranks.place(i, ranks.local[i] + Vector2(0.0, 4.0 * ranks._row_depth()))
	Powers.run_for(s, 0.3)
	t.check(ranks.walks_his_way(i), "a rank walks back")
	var src := sq.rank_layer.src_of(i)
	var p := (s.d as Powers.RigDirector).war_host.wake(sq, i, WarSquad.Wake.POWER)
	t.check(p != null and Wake._cell(p) == src, "he wakes on the cell he was drawn with (%s, the rank's %s)" % [Wake._cell(p) if p != null else Rect2(), src])
	Powers.done(s)


## A solo column of sixty ranks from (-28,-20): [world, battalion, squad, layer], standing on the road after `first`.
static func _column(first: Vector2) -> Array:
	var s := Rig._world()
	var sq: WarSquad = Rig._squad(s, WarSquad.SIDE_HALCYON, [Rig._melee("H1", "crusader_footman", 9)], Vector2(-28.0, -20.0))
	sq.rank_layout = Bat._seven_files
	var layer: WarRankLayer = Bat._ranked(sq, 60, 7)
	var b := WarBattalion.make_solo(sq)
	b.order(WarSquad.Order.MARCH, first)
	Bat._run(s, [b], 16.0)
	return [s, b, sq, layer]


## What a record draws man `i` with.
static func _drawn(layer: WarRankLayer, i: int) -> int:
	var mark: int = layer._faces[i] if i < layer._faces.size() else 0
	return layer.face_index() if mark == 0 else mark - 1


## Near the border between two facings a row keeps the one it had: either of the two is right there.
static func _near_border(d: Vector2) -> bool:
	return absf(absf(d.x) - absf(d.y)) < sqrt(2.0) * sin(WarRankLayer.FACE_MARGIN) * d.length()


static func _column_rows_face_the_road(t) -> void:
	var a := _column(Vector2(-18.0, -20.0))
	var s: Dictionary = a[0]
	var b: WarBattalion = a[1]
	var sq: WarSquad = a[2]
	var layer: WarRankLayer = a[3]
	var ranks := sq.ranks
	b.order(WarSquad.Order.MARCH, Vector2(-18.0, -8.0))
	var st := {"bad": 0, "drawn": 0, "mixed": 0, "changes": {}, "last": {}, "asked": 0}
	for half in 40:
		Bat._run(s, [b], 0.5)
		layer.record_now()
		var seen := {}
		for i in ranks.size():
			if not ranks.is_living(i):
				continue
			var f := layer.face_of(i)
			st.asked += 1
			if ranks.walks_his_way(i):
				st.bad += 0 if f == WarRankLayer.facing_index(ranks.way_of[i]) else 1
			else:
				var d := layer.row_dir(i)
				seen[f] = true
				if ranks.loose[i] == 0 and not _near_border(d):
					st.bad += 0 if f == WarRankLayer.facing_index(d) else 1
				if st.last.has(i) and st.last[i] != f:
					st.changes[i] = int(st.changes.get(i, 0)) + 1
				st.last[i] = f
			st.drawn += 0 if _drawn(layer, i) == f else 1
		st.mixed += 1 if seen.size() > 1 else 0
	var most := 0
	for i: int in st.changes:
		most = maxi(most, st.changes[i])
	t.check(int(st.asked) > 1000 and int(st.bad) == 0, "round a corner every row faces the way the road runs where it stands (%d of %d wrong)" % [st.bad, st.asked])
	t.check(int(st.drawn) == 0, "and is drawn so (%d drawn otherwise)" % st.drawn)
	t.check(int(st.mixed) > 0, "rows before and after the corner differ while the column straddles it (%d half seconds)" % st.mixed)
	t.check(not st.changes.is_empty() and most <= 1, "each man turns once at the corner, no row flickers (%d turned, %d times at most)" % [st.changes.size(), most])
	# The drawing itself runs, with rows of two facings in it.
	t.root.add_child(layer)
	layer.record_now()
	await t.process_frame
	await t.process_frame
	t.root.remove_child(layer)
	layer.free()
	b.dissolve()
	Rig._done(s)


## A road along the very border between two facings: every row faces one way and keeps it.
static func _diagonal_road(t) -> void:
	var a := _column(Vector2(-8.0, 0.0))
	var s: Dictionary = a[0]
	var b: WarBattalion = a[1]
	var sq: WarSquad = a[2]
	var layer: WarRankLayer = a[3]
	var seen := {}
	var rows := 0
	for tenth in 40:
		Bat._run(s, [b], 0.1)
		if not layer.in_trail():
			continue
		for i in sq.ranks.size():
			if sq.ranks.is_living(i) and not sq.ranks.walks_his_way(i):
				seen[layer.face_of(i)] = true
				rows += 1
	t.check(rows > 0 and seen.size() == 1, "on a road along the diagonal no row flickers between two facings (%s over %d)" % [seen.keys(), rows])
	layer.free()
	b.dissolve()
	Rig._done(s)


static func _drawn_as_asked(t) -> void:
	var a := _body()
	var sq: WarSquad = a[1]
	var layer: WarRankLayer = a[2]
	var ranks := sq.ranks
	for i in [8, 20]:
		ranks.place(i, ranks.local[i] + Vector2(0.0, 3.0 * ranks._row_depth()))
	_tick(layer, 0.2)
	layer.record_now()
	var bad := 0
	for i in ranks.size():
		var row := layer.anim_of(i) * 4 + layer.face_of(i)
		bad += 0 if is_equal_approx(layer.src_of(i).position.y, float(layer._info[9][row]) * (layer._info[3] as Vector2).y) and _drawn(layer, i) == layer.face_of(i) else 1
	t.check(bad == 0 and layer.face_of(8) != layer.face_index(), "every man is drawn in the atlas row of the way he is asked to face (%d otherwise)" % bad)
	_end(a)


## A body that stops being a column with nobody moved is recorded anew: its men do not keep their rows' facings.
static func _column_left_is_recorded(t) -> void:
	var a := _column(Vector2(-18.0, -20.0))
	var layer: WarRankLayer = a[3]
	layer.record_now()
	var rows: Vector2i = layer._rows_rec
	t.check(layer.in_trail() and layer._placed_as_recorded(layer._lead_rec, rows), "a standing column is placed as recorded")
	layer._trail_mode = false
	t.check(not layer._placed_as_recorded(layer._lead_rec, rows), "and is not once it is a column no more")
	layer.free()
	(a[1] as WarBattalion).dissolve()
	Rig._done(a[0])


## A road a little to one side of the border between two facings: the ranks look the way the fighters in front of them do.
static func _ranks_face_as_the_fighters(t) -> void:
	for deg: float in [42.0, 48.0]:
		var a := _column(Vector2(-28.0, -20.0) + Vector2.from_angle(deg_to_rad(deg)) * 20.0)
		var sq: WarSquad = a[2]
		var layer: WarRankLayer = a[3]
		Bat._run(a[0], [a[1]], 12.0)  # (until the last row is past the bend the road starts with)
		layer.record_now()
		var theirs := WarRankLayer.facing_index(sq.way())
		var other := 0
		var asked := 0
		for i in sq.ranks.size():
			if sq.ranks.is_living(i) and not sq.ranks.walks_his_way(i):
				asked += 1
				other += 0 if layer.face_of(i) == theirs else 1
		t.check(layer.in_trail() and asked > 0 and other == 0, "on a road at %d degrees the ranks face as the fighters (%d of %d do not)" % [int(deg), other, asked])
		layer.free()
		(a[1] as WarBattalion).dissolve()
		Rig._done(a[0])


const CORNER := Vector2(-18.0, -20.0)
const NEXT := Vector2(-18.0, 0.0)


## A solo column of a hundred ranks, seven across, standing with its lead on the corner of its road: as _column.
static func _long_column() -> Array:
	var s := Rig._world()
	var sq: WarSquad = Rig._squad(s, WarSquad.SIDE_HALCYON, [Rig._melee("H1", "crusader_footman", 9)], Vector2(-28.0, -20.0))
	sq.rank_layout = Bat._seven_files
	var layer: WarRankLayer = Bat._ranked(sq, 100, 7)
	var b := WarBattalion.make_solo(sq)
	b.order(WarSquad.Order.MARCH, CORNER)
	_go_column([s, b, sq, layer], 24.0)
	return [s, b, sq, layer]


static func _end_column(a: Array) -> void:
	(a[3] as WarRankLayer).free()
	(a[1] as WarBattalion).dissolve()
	Rig._done(a[0])


static func _points(sq: WarSquad) -> PackedVector2Array:
	sq.rank_layer.sync_geometry()
	return sq.ranks.pos.duplicate()


## Rank `i`'s exact place in the column: on the trail, his file across it (a straight road).
static func _exact(sq: WarSquad, i: int) -> Vector2:
	var back := float(sq.column_back.call()) + sq.ranks.local[i].y
	var at: PackedVector2Array = sq.column_trail.call(PackedFloat32Array([maxf(back - 0.2, 0.0), back, back + 0.2]))
	var dir := (at[0] - at[2]).normalized()
	return at[1] + Vector2(-dir.y, dir.x) * sq.ranks.local[i].x


## M5: every row turns on the same ground, the inner man short, the outer man late and level again after it; nobody runs or goes backwards.
static func _rows_turn_on_the_same_ground(t) -> void:
	var a := _long_column()
	var b: WarBattalion = a[1]
	var sq: WarSquad = a[2]
	var layer: WarRankLayer = a[3]
	var ranks := sq.ranks
	var row := 6
	var mid := row * 7 + 3
	var inner := row * 7 + 6  # (east then south: the side of +x in the frame is the inner one)
	var outer := row * 7
	var st := {"was": _points(sq), "lead": b.lead(), "near": {}, "fast": 0.0, "back": 0.0, "inner": 1.0, "straight": INF, "late": 0.0, "level": 0.0, "after": 0}
	var lag := func() -> float:
		var p: PackedVector2Array = st.was
		var line := (p[inner] - p[mid]).normalized()
		var fore := Vector2(-line.y, line.x)
		if fore.dot(layer.row_dir(mid)) < 0.0:
			fore = -fore
		return (p[mid] - p[outer]).dot(fore)
	st.straight = lag.call()
	b.order(WarSquad.Order.MARCH, NEXT)
	_go_column(a, 40.0, func() -> void:
		var now := _points(sq)
		var gone: float = b.lead().distance_to(st.lead)
		var was: PackedVector2Array = st.was
		if gone > 0.001:
			for i in now.size():
				if not ranks.is_living(i):
					continue
				var v := now[i] - was[i]
				st.fast = maxf(st.fast, v.length() / gone)
				var m := mini(i / 7 * 7 + 3, now.size() - 1)  # (the road, as the middle of his row walks it)
				# (until the lead is a trail point past the corner the trail cuts it, and the rows about the lead turn on their middles while these hardly move: 0.2 of the march back at the worst, for that half unit)
				if b.lead().distance_to(CORNER) > WarBattalion.TRAIL_STEP:
					st.back = minf(st.back, v.dot((now[m] - was[m]).normalized()) / gone)
				if i % 7 == 3:
					st.near[i] = minf(float(st.near.get(i, INF)), now[i].distance_to(CORNER))
			var turning := now[mid].distance_to(CORNER) < 1.0
			if turning:
				st.inner = minf(st.inner, (now[inner] - was[inner]).length() / gone)
		st.was = now
		st.lead = b.lead()
		var l: float = lag.call() - float(st.straight)
		if now[mid].distance_to(CORNER) < 3.0:
			st.late = maxf(st.late, l)
		if now[mid].y > CORNER.y + 4.0:
			st.level = maxf(st.level, absf(l))
			st.after = int(st.after) + 1)
	var far := 0.0
	for i: int in st.near:
		far = maxf(far, st.near[i])
	t.check(st.near.size() >= 14 and far <= 1.0, "the middle of every row turns at the corner (%d rows, %.2f off at most)" % [st.near.size(), far])
	t.check(float(st.inner) < 0.85, "turning, the inner man steps short (%.2f of the march)" % st.inner)
	t.check(float(st.late) > 0.2, "and the outer man falls behind the row's line (%.2f more than on the straight)" % st.late)
	t.check(int(st.after) > 0 and float(st.level) <= 0.12, "4 units after the corner the row is level again (%.2f)" % st.level)
	t.check(float(st.fast) <= 1.5, "nobody goes faster than 1.5 times the march at the bend (%.2f)" % st.fast)
	t.check(float(st.back) >= -0.001, "nobody goes backwards along the road (%.3f)" % st.back)
	_end_column(a)


## The column steps on for `seconds`, its layer ticked after every step (the director does it in the game).
static func _go_column(a: Array, seconds: float, each := Callable()) -> void:
	var layer: WarRankLayer = a[3]
	Bat._run(a[0], [a[1]], seconds, func() -> void:
		layer.tick(Bat.DT)
		if each.is_valid():
			each.call())


static func _uneven_on_the_march(t) -> void:
	var a := _long_column()
	var b: WarBattalion = a[1]
	var sq: WarSquad = a[2]
	var ranks := sq.ranks
	b.order(WarSquad.Order.MARCH, CORNER + Vector2(12.0, 0.0))
	_go_column(a, 2.0)
	var first := _points(sq)
	var off := PackedVector2Array()
	for i in ranks.size():
		off.append(first[i] - _exact(sq, i))
	_go_column(a, 1.0)
	var now := _points(sq)
	var most := 0.0
	var least := 0.0
	var moved := 0.0
	var near := INF
	for i in ranks.size():
		most = maxf(most, maxf(absf(off[i].x), absf(off[i].y)))
		least += off[i].length()
		moved = maxf(moved, (now[i] - _exact(sq, i)).distance_to(off[i]))
		for j in [i + 1, i + 7]:
			if j < ranks.size() and (j == i + 7 or i % 7 != 6):
				near = minf(near, now[i].distance_to(now[j]))
	t.check(most <= 0.6 * WarRankLayer.UNEVEN + 0.002 and least / ranks.size() > 0.02, "marching, men stand off their places by up to a sixth of the gap (%.3f at most, %.3f on the mean)" % [most, least / ranks.size()])
	t.check(moved < 0.002, "a man's difference is his own and stays (%.4f)" % moved)
	t.check(near >= 0.42, "no two neighbours nearer than 0.7 of the gap (%.3f)" % near)
	_end_column(a)


static func _dressed_when_formed(t) -> void:
	var a := _long_column()
	var b: WarBattalion = a[1]
	var sq: WarSquad = a[2]
	b.order(WarSquad.Order.MARCH, CORNER + Vector2(12.0, 0.0))
	_go_column(a, 2.0)
	b.wait = true
	_go_column(a, 2.0)
	var now := _points(sq)
	var most := 0.0
	for i in sq.ranks.size():
		most = maxf(most, now[i].distance_to(_exact(sq, i)))
	t.check(most <= 0.05, "halted for two seconds every man is dressed in his place (%.3f off at most)" % most)
	_end_column(a)


## Review Focus 5: a column stopped halfway round a bend.
static func _halt_in_the_bend(t) -> void:
	var a := _long_column()
	var b: WarBattalion = a[1]
	var sq: WarSquad = a[2]
	var layer: WarRankLayer = a[3]
	b.order(WarSquad.Order.MARCH, NEXT)
	for k in 1200:
		if b.lead().y > CORNER.y + 5.0:
			break
		_go_column(a, Bat.DT)
	b.wait = true
	_go_column(a, 1.0)
	var was := _points(sq)
	var faces := PackedInt32Array()
	for i in sq.ranks.size():
		faces.append(layer.face_of(i))
	_go_column(a, 4.0)
	var now := _points(sq)
	var moved := 0.0
	var turned := 0
	var walking := 0
	var seen := {}
	for i in sq.ranks.size():
		moved = maxf(moved, now[i].distance_to(was[i]))
		turned += 0 if layer.face_of(i) == faces[i] else 1
		walking += 0 if layer.anim_of(i) == WarRankLayer.ANIM_IDLE else 1
		seen[layer.face_of(i)] = true
	t.check(seen.size() > 1 and moved < 0.001 and turned == 0, "stopped halfway round no row moves or swings back (%.4f, %d turned)" % [moved, turned])
	t.check(walking == 0, "and nobody is drawn walking (%d are)" % walking)
	_end_column(a)


## The ranks of a column in a bend who are to walk from a point of the world to their places start at that point, not beside it.
static func _back_into_the_bend(t) -> void:
	var a := _long_column()
	var b: WarBattalion = a[1]
	var sq: WarSquad = a[2]
	b.order(WarSquad.Order.MARCH, NEXT)
	for k in 1200:
		if b.lead().y > CORNER.y + 5.0:
			break
		_go_column(a, Bat.DT)
	var from := _points(sq)
	for i in from.size():
		from[i] += Vector2(0.6, 0.45)
	sq.walk_from(from)
	sq.ranks.run_max = 0.0  # (where they are asked to stand, not how fast they may go there)
	sq.rank_layer.resync()
	var now := _points(sq)
	var most := 0.0
	for i in now.size():
		most = maxf(most, now[i].distance_to(from[i]))
	t.check(most < 0.1, "in a bend every man sets out from where he stands (%.3f beside it at most)" % most)
	_end_column(a)


# --- A turn is walked (M2 to M4, M7, M8) ----------------------------------------

## Open ground for the turning bodies, and where their lead stands.
const FIELD := Rect2(-38.0, -23.0, 60.0, 46.0)
const MID := Vector2(-8.0, -2.0)
## The pace of Halcyon's later waves (CrusadeDirector: 0.96 units a second on the march), the bodies that turn most.
const WAVE_PACE := 2.0


static func _open_world() -> Dictionary:
	var s := Rig._world()
	Bat._open(s, FIELD)
	return s


## What every man of a turning body is made to keep: ranks as the director makes them, the pace of a wave.
static func _made_ready(m: WarSquad, n: int, s: Dictionary) -> void:
	for p in m.members():
		p.pace = WAVE_PACE
		p.refresh_pace()
	if n > 0:
		Bat._give_ranks(s, m, n)
		m.ranks.run_max = CrusadeDirector.RANK_RUN


## A block of three squads of nine with `n` ranks behind each, standing at MID and facing east, pressing on nobody: [world, block].
static func _host(n := 50) -> Array:
	var s := _open_world()
	var b: WarBattalion = Bat._block(s, WarSquad.SIDE_HALCYON, MID)
	for m in b.members():
		_made_ready(m, n, s)
	b.order(WarSquad.Order.HOLD, MID)
	_go(s, [b], 1.0)
	return [s, b]


## A plain squad of nine with `n` ranks behind it at MID, facing east: [world, squad].
static func _lone(side: int, n := 40, unit := "H1") -> Array:
	var s := _open_world()
	var sq: WarSquad = Rig._squad(s, side, [Rig._melee(unit, "crusader_footman", 9)], MID)
	sq.facing = Vector2.RIGHT
	_made_ready(sq, n, s)
	sq.order(WarSquad.Order.HOLD, MID)
	_go(s, [], 1.0)
	return [s, sq]


## Whole bodies by hand, as the director's frame runs them: the blocks, the squads with their layers, the men.
static func _go(s: Dictionary, blocks: Array, seconds: float, each := Callable()) -> void:
	for k in maxi(roundi(seconds / DT), 1):
		Person.frame_no += 1
		for b: WarBattalion in blocks:
			b.step(DT)
		for sq: WarSquad in s.squads:
			sq.step(DT)
			if sq.rank_layer != null:
				sq.rank_layer.tick(DT)
		for p: Person in s.all:
			if is_instance_valid(p):
				p.frame(DT)
		if each.is_valid():
			each.call()


static func _over(s: Dictionary, blocks := []) -> void:
	for b: WarBattalion in blocks:
		b.dissolve()
	Rig._done(s)


## Every living man of `squads` by a name of his own: [where he stands, his place, the way he is drawn, how far his way may lie off it before he is drawn wrong].
static func _men(squads: Array) -> Dictionary:
	var out := {}
	for j in squads.size():
		var sq: WarSquad = squads[j]
		for p in sq.members():
			var drawn: Vector2 = WarRankLayer.FACING_WAY[p._sprite_pose_code() & 3]
			out["%d:p:%d" % [j, p.get_instance_id()]] = [p.ground_pos, sq.slot_of(p), drawn, 80.0, drawn]
		if sq.ranks == null:
			continue
		var at := sq.rank_points_now()
		for i in at.size():
			if sq.ranks.is_living(i):
				var l := sq.ranks.local[i]
				var drawn: Vector2 = WarRankLayer.FACING_WAY[sq.rank_layer.face_of(i)]
				out["%d:r:%d" % [j, i]] = [at[i], sq.lead() + WarSquad.in_world(l, sq.facing), sq.rank_layer.face_way(i), 35.0 if WarRankLayer.facing_index(sq.rank_layer.face_way(i)) == sq.rank_layer.face_of(i) else 80.0, drawn]
	return out


## The farthest a man stands from his place now, and how many are more than `slack` off it.
static func _off_place(squads: Array, slack := 0.5) -> Array:
	var worst := 0.0
	var n := 0
	var men := _men(squads)
	for k: String in men:
		if men[k][1] == Vector2.INF:
			continue
		var d := (men[k][0] as Vector2).distance_to(men[k][1])
		worst = maxf(worst, d)
		n += 1 if d > slack else 0
	return [worst, n, men.size()]


## Watches a body from frame to frame, into `log`: the fastest rank and fighter of any frame; and over every WATCH frames (a fighter whom his squad holds on his place goes to and fro in it from frame to frame) how many
## samples of men who walk, how many of them drawn another way than they walk (`off_`: more than 60 degrees off the middle of the facing they are drawn with) and how many backwards, and the fastest over such a stretch (`pace_`).
const WATCH := 6


static func _watch(log: Dictionary, squads: Array) -> void:
	var men := _men(squads)
	var was: Dictionary = log.get("men", {})
	for who: String in ["rank", "man"]:
		for key: String in [who, "walks_" + who, "wrong_" + who, "back_" + who, "off_" + who]:
			log[key] = log.get(key, 0.0 if key == who else 0)
		log["pace_" + who] = log.get("pace_" + who, 0.0)
	for k: String in men:
		if was.has(k):
			var who := "rank" if k.contains(":r:") else "man"
			log[who] = maxf(float(log[who]), (men[k][0] as Vector2).distance_to(was[k][0]) / DT)
	log.men = men
	log.frame = int(log.get("frame", -1)) + 1
	if int(log.frame) % WATCH != 0:
		return
	var then: Dictionary = log.get("then", {})
	for k: String in men:
		if not then.has(k):
			continue
		var d: Vector2 = (men[k][0] as Vector2) - then[k][0]
		var who := "rank" if k.contains(":r:") else "man"
		log["pace_" + who] = maxf(float(log["pace_" + who]), d.length() / (DT * WATCH))
		if d.length() / (DT * WATCH) < 0.25:
			continue
		var turn := absf(rad_to_deg((men[k][2] as Vector2).angle_to(d)))
		log["walks_" + who] += 1
		if absf(rad_to_deg((men[k][4] as Vector2).angle_to(d))) > 60.0:
			log["off_" + who] += 1
		if turn > float(men[k][3]):
			log["wrong_" + who] += 1
		if turn > 100.0:
			log["back_" + who] += 1
	log.then = men


static func _loose(squads: Array) -> int:
	var n := 0
	for sq: WarSquad in squads:
		n += (sq.ranks.loose_count() if sq.ranks != null else 0) + sq._turn_go.size()
	return n


## No two neighbours start together or go alike, nobody waits longer than half a second, and a man's wait and pace are his own: asked again they are the same.
static func _waits_and_paces(t) -> void:
	var lo := INF
	var hi := -INF
	var slow := INF
	var fast := -INF
	var alike := 0
	for i in 200:
		for d in [0.0, 3.0, 12.0, 40.0]:
			lo = minf(lo, WarRanks.wait_of(i, d))
			hi = maxf(hi, WarRanks.wait_of(i, d))
		slow = minf(slow, WarRanks.pace_of(i))
		fast = maxf(fast, WarRanks.pace_of(i))
		alike += 1 if absf(WarRanks.wait_of(i, 5.0) - WarRanks.wait_of(i + 1, 5.0)) < 0.01 or absf(WarRanks.pace_of(i) - WarRanks.pace_of(i + 1)) < 0.01 else 0
	t.check(lo >= 0.0 and hi <= 0.5 and hi > 0.4, "a man waits 0 to 0.5 s (%.2f to %.2f)" % [lo, hi])
	t.check(slow >= 0.9 and fast <= 1.1 and fast - slow > 0.15, "and goes at 0.9 to 1.1 of the pace (%.2f to %.2f)" % [slow, fast])
	t.check(alike == 0 and WarRanks.wait_of(7, 3.0) == WarRanks.wait_of(7, 3.0) and WarRanks.pace_of(7) == WarRanks.pace_of(7), "no two neighbours alike, each the same whenever he is asked (%d alike)" % alike)
	t.check(WarRanks.wait_of(7, 1.0) < WarRanks.wait_of(7, 9.0), "those near the pivot start first")


static func _turn_is_walked(t) -> void:
	var smooth := Person.smooth
	Person.smooth = true  # (the way a fighter is drawn is the picture's: Person._walk_evenly)
	var a := _host()
	var s: Dictionary = a[0]
	var b: WarBattalion = a[1]
	var squads: Array = b.members()
	var foe: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(6)], MID + Vector2(0.0, 14.0), 9)
	foe.order(WarSquad.Order.HOLD, foe.lead())
	_go(s, [b], 0.5)
	var reach := 0.0
	for m in b.members():
		reach = maxf(reach, m.rank_reach(b.offset_of(m)))
	var face0 := b.facing
	var log := {}
	_watch(log, squads)
	var before: Dictionary = log.men
	b.order(WarSquad.Order.MARCH, MID + Vector2(0.0, 40.0))
	_go(s, [b], DT)
	var want := b._members[0].foe_dir()
	var turn := absf(face0.angle_to(b.facing))
	t.check(rad_to_deg(turn) > 75.0 and absf(b.facing.angle_to(want)) < 0.05 and b.turning(), "a block with 150 ranks takes its new front, %.0f degrees round, within one step" % rad_to_deg(turn))
	var men := _men(squads)
	var moved := 0.0
	for k: String in men:
		moved = maxf(moved, (men[k][0] as Vector2).distance_to(before[k][0]))
	t.check(moved < 0.06 and _loose(squads) > 120, "and nobody has moved yet (%.3f at most): %d men are to walk" % [moved, _loose(squads)])
	log.men = men
	var span := turn / WarSquad.wheel_rate(reach)
	var st := {"t": DT, "done": -1.0, "half": -1.0}
	while float(st.t) < span * 2.0 and (float(st.done) < 0.0 or float(st.half) < 0.0):
		_go(s, [b], DT)
		st.t += DT
		if float(st.half) < 0.0 and not b.turning():
			st.half = st.t
		if float(st.done) < 0.0:
			_watch(log, squads)
			if _loose(squads) == 0:
				st.done = st.t
	_go(s, [b], 0.5)
	var walks := maxi(int(log.walks_rank) + int(log.walks_man), 1)
	var wrong := int(log.wrong_rank) + int(log.wrong_man)
	var back := int(log.back_rank) + int(log.back_man)
	print("  turn: %.0f degrees, reach %.1f, %d samples (%d of fighters), %.2f s of %.2f before (%.2f times), 9 in 10 there after %.2f; fastest rank %.2f, fighter %.2f; wrong %.1f %% (fighters %.1f %%), backwards %.1f %% (%.1f %%)" % [rad_to_deg(turn), reach, walks, log.walks_man, st.done, span,
		float(st.done) / span, st.half, log.rank, log.man, 100.0 * wrong / walks, 100.0 * int(log.wrong_man) / maxi(int(log.walks_man), 1), 100.0 * back / walks, 100.0 * int(log.back_man) / maxi(int(log.walks_man), 1)])
	t.check(float(log.rank) <= CrusadeDirector.RANK_RUN + 0.01 and float(log.man) <= CrusadeDirector.RANK_RUN + 0.01, "nobody goes faster than a rank may run (a rank %.2f, a fighter %.2f u/s)" % [log.rank, log.man])
	t.check(walks > 5000 and wrong <= walks / 20, "a man who walks is drawn the way he walks (%d of %d otherwise)" % [wrong, walks])
	t.check(back <= walks / 20, "nobody walks backwards (%d of %d)" % [back, walks])
	t.check(float(st.done) > 0.0 and float(st.done) <= span * 1.2, "the last man is in his place after %.2f s, at most 1.2 times the wheel's %.2f" % [st.done, span])
	t.check(float(st.half) > 0.0 and float(st.half) <= float(st.done), "the half step ends when nine in ten are there (%.2f s)" % st.half)
	var off := _off_place(squads)
	t.check(int(off[1]) == 0, "everybody stands in his place (the worst %.2f off)" % off[0])
	Person.smooth = smooth
	_over(s, [b])


## The place of the end man of the front row on side `side_` of a body: the figure who holds it.
static func _end_man(squads: Array, facing: Vector2, side_: float) -> Array:
	var best := -INF
	var out := []
	for sq: WarSquad in squads:
		for p in sq.members():
			var at := sq.slot_of(p)
			var u := at.dot(Vector2(-facing.y, facing.x)) * side_ + at.dot(facing) * 100.0  # (the front row first)
			if u > best:
				best = u
				out = [sq, p, at]
	return out


static func _pivot_is_the_end_man(t) -> void:
	for side_: float in [1.0, -1.0]:
		var name := "right" if side_ > 0.0 else "left"
		for block in [true, false]:
			var a := _host() if block else _lone(WarSquad.SIDE_HALCYON)
			var s: Dictionary = a[0]
			var blocks := [a[1]] if block else []
			var squads: Array = (a[1] as WarBattalion).members() if block else [a[1]]
			var foe: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(6)], MID + Vector2(0.0, 14.0 * side_), 9)
			foe.order(WarSquad.Order.HOLD, foe.lead())
			_go(s, blocks, 0.5)
			var end := _end_man(squads, a[1].facing, side_)
			var face0: Vector2 = a[1].facing
			var lead0: Vector2 = a[1].lead()
			a[1].order(WarSquad.Order.MARCH, MID + Vector2(0.0, 40.0 * side_))
			_go(s, blocks, DT)
			var what := "%s turned to its %s" % ["a block" if block else "a plain squad", name]
			t.check(a[1].turning() and face0.angle_to(a[1].facing) * side_ > 1.0, "%s takes its new front" % what)
			var moved := (end[0] as WarSquad).slot_of(end[1]).distance_to(end[2])
			t.check(moved < 0.05 and lead0.distance_to(a[1].lead()) > 0.5, "%s: the end man on that side keeps his place (%.3f), the lead goes round him (%.2f)" % [what, moved, lead0.distance_to(a[1].lead())])
			_over(s, blocks)


## A company of ours has its place from the line: its lead stays where the line set it, and its men walk to their places wherever they lie. So does a body of Halcyon's with a place on our front.
static func _line_company_keeps_its_place(t) -> void:
	var a := _lone(WarSquad.SIDE_OURS, 40, "F1")
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	var lead0 := sq.lead()
	sq.hold_line = true
	sq.face_to = Vector2.UP
	_go(s, [], DT)
	t.check(sq.facing.is_equal_approx(Vector2.UP) and sq.turning() and sq.lead() == lead0, "a company told to face another way does so at once, its lead where it was")
	var st := {"moved": 0.0}
	_go(s, [], 14.0, func() -> void: st.moved = maxf(float(st.moved), sq.lead().distance_to(lead0)))
	t.check(float(st.moved) == 0.0 and not sq.turning() and _loose([sq]) == 0 and int(_off_place([sq])[1]) == 0, "its men have walked to their places round it (lead moved %.3f, the worst man %.2f off)" % [st.moved, _off_place([sq])[0]])
	_over(s)
	a = _host()
	s = a[0]
	var b: WarBattalion = a[1]
	b.order(WarSquad.Order.PRESS, MID)
	for m in b.members():
		m.front_to = Vector2.DOWN
	_go(s, [b], DT)
	t.check(b.facing.is_equal_approx(Vector2.DOWN) and b.turning() and b.lead().distance_to(MID) < 0.001, "a block with a place on our front turns where it stands")
	_over(s, [b])


## The line moves the places of its companies together (WarBattleLine): a company whose men walk to a new front meanwhile is not left behind by the others.
static func _company_keeps_the_lines_step(t) -> void:
	var went: Array[float] = []
	var turned := 0
	for turns in [false, true]:
		var a := _lone(WarSquad.SIDE_OURS, 40, "F1")
		var s: Dictionary = a[0]
		var sq: WarSquad = a[1]
		var st := {"at": sq.lead(), "turned": 0}
		var from := sq.lead()
		var step := WarBattleLine.WALK * sq.slowest_pace() * 0.9
		sq.face_to = sq.facing
		sq.order(WarSquad.Order.PRESS, func() -> Vector2: return st.at)
		_go(s, [], 0.5)
		if turns:
			sq.face_to = sq.facing.rotated(-PI / 2.0)
		_go(s, [], 3.0, func() -> void:
			st.at += Vector2.RIGHT * step * DT
			st.turned += 1 if sq.turning() else 0)
		went.append(from.distance_to(sq.lead()))
		turned = int(st.turned)
		_over(s)
	t.check(turned > 60 and went[0] > 1.5 and absf(went[0] - went[1]) <= 0.05, "a company whose men turn (%d frames) keeps the line's step (%.2f walked, %.2f by one that does not turn)" % [turned, went[1], went[0]])


static func _small_turn_eases(t) -> void:
	var a := _host()
	var s: Dictionary = a[0]
	var b: WarBattalion = a[1]
	b.order(WarSquad.Order.PRESS, MID)
	var to := b.facing.rotated(0.3)
	for m in b.members():
		m.front_to = to
	var st := {"off": 0.0, "turning": false, "steps": 0}
	_go(s, [b], 6.0, func() -> void:
		st.turning = bool(st.turning) or b.turning() or _loose(b.members()) > 0
		st.steps += 1 if absf(b.facing.angle_to(to)) > 0.001 else 0
		for m in b.members():
			var at := m.rank_points_now()
			for i in at.size():
				st.off = maxf(float(st.off), at[i].distance_to(m.lead() + WarSquad.in_world(m.ranks.local[i], m.facing))))
	t.check(int(st.steps) > 20 and absf(b.facing.angle_to(to)) < 0.001, "a turn of 0.3 radians is eased round over %d steps" % st.steps)
	t.check(not bool(st.turning) and float(st.off) < 0.01, "and nobody leaves his place in the frame (%.3f)" % st.off)
	_over(s, [b])


static func _half_step(t) -> void:
	for block in [true, false]:
		var a := _host() if block else _lone(WarSquad.SIDE_HALCYON)
		var s: Dictionary = a[0]
		var body: Variant = a[1]
		var blocks := [body] if block else []
		var squads: Array = body.members() if block else [body]
		body.order(WarSquad.Order.PRESS, MID + Vector2(18.0, 0.0))
		_go(s, blocks, 1.0)
		var march := WarPace.march_speed(WAVE_PACE, 1.0)
		var st := {"was": body.lead(), "full": 0.0, "half": 0.0, "n": 0, "after": 0.0, "share": 1.0}
		var pace := func() -> float:
			var v: float = (body.lead() as Vector2).distance_to(st.was) / DT
			st.was = body.lead()
			return v
		_go(s, blocks, 0.5, func() -> void: st.full = pace.call())
		t.check(absf(float(st.full) - march) < 0.01, "%s presses on at the march (%.2f)" % ["a block" if block else "a squad", st.full])
		for m: WarSquad in squads:
			m.front_to = Vector2.UP
		_go(s, blocks, DT)
		pace.call()
		var worst := 0.0
		for k in 1200:
			if not body.turning():
				break
			_go(s, blocks, DT)
			var v: float = pace.call()
			if body.turning():
				worst = maxf(worst, absf(v - march * WarSquad.HALF_STEP))
				st.n += 1
		t.check(int(st.n) > 60 and worst < 0.01, "while its men are on the way the lead goes at the half step (%d steps, %.3f off it at most)" % [st.n, worst])
		var n := Vector2i.ZERO
		for m: WarSquad in squads:
			n += m.turn_count()
		t.check(float(n.x) >= WarSquad.TURN_HOME * float(n.y), "until nine in ten are in their places (%d of %d)" % [n.x, n.y])
		_go(s, blocks, 0.2, func() -> void: st.after = pace.call())
		t.check(absf(float(st.after) - march) < 0.01, "then it takes the full step again (%.2f)" % st.after)
		_over(s, blocks)


## Runs until the turning body is done (or 40 s): the seconds it took.
static func _until_home(s: Dictionary, blocks: Array, squads: Array, log := {}) -> float:
	var secs := 0.0
	while secs < 40.0 and _loose(squads) > 0:
		_go(s, blocks, DT)
		if log.has("watch"):
			_watch(log, squads)
		secs += DT
	return secs


## Review Focus 1: turned a second time on the way, everybody goes on from where he is: nobody is set back, jumps, or stops for a new wait once he goes.
static func _turned_again(t) -> void:
	var a := _host()
	var s: Dictionary = a[0]
	var b: WarBattalion = a[1]
	var squads: Array = b.members()
	b.order(WarSquad.Order.PRESS, MID)
	for m in b.members():
		m.front_to = Vector2.DOWN
	_go(s, [b], 2.0)
	var log := {"watch": true}
	_watch(log, squads)
	t.check(b.turning(), "(the block is turning)")
	var goes := []
	for m in b.members():
		goes.append(m.ranks.on_way.duplicate())
		m.front_to = Vector2.LEFT
	_go(s, [b], DT)
	_watch(log, squads)
	t.check(b.facing.is_equal_approx(Vector2.LEFT), "turned again on the way it takes the newer front at once")
	var stopped := 0
	var asked := 0
	_go(s, [b], DT)
	_watch(log, squads)
	for k in squads.size():
		var r := (squads[k] as WarSquad).ranks
		for i in r.size():
			if goes[k][i] == 1 and r.loose[i] == 1:
				asked += 1
				stopped += 0 if r.on_way[i] == 1 else 1
	t.check(asked > 60 and stopped == 0, "whoever was walking walks on (%d of %d stopped)" % [stopped, asked])
	var secs := _until_home(s, [b], squads, log)
	_go(s, [b], DT)
	t.check(float(log.rank) <= CrusadeDirector.RANK_RUN + 0.01 and float(log.man) <= CrusadeDirector.RANK_RUN + 0.01, "nobody jumps (a rank %.2f, a fighter %.2f u/s at most)" % [log.rank, log.man])
	t.check(secs < 40.0 and not b.turning() and int(_off_place(squads)[1]) == 0, "and all are in their places after %.1f s (the worst %.2f off)" % [secs, _off_place(squads)[0]])
	_over(s, [b])


## A lane opens through the block for an engine while it turns: its men have other places now and are still on their way, and the block still waits for them at the half step.
static func _lane_while_turning(t) -> void:
	var a := _host()
	var s: Dictionary = a[0]
	var b: WarBattalion = a[1]
	var squads: Array = b.members()
	b.order(WarSquad.Order.PRESS, MID)
	for m in b.members():
		m.front_to = Vector2.DOWN
	_go(s, [b], 1.5)
	var log := {"watch": true}
	_watch(log, squads)
	var before := _loose(squads)
	var lanes: Array[Vector3] = [Vector3(0.0, 1.2, 0.0)]
	b.members()[1].open_lanes(lanes, b.members()[1].rows_deep())
	for i in 2:
		_go(s, [b], DT)
		_watch(log, squads)
	t.check(before > 100 and b.turning() and b.members()[1].turning() and b.members()[1].ranks.turning_count() > 30, "a lane opened while the block turns ends no man's turn (%d of the squad's ranks still on their way)" % b.members()[1].ranks.turning_count())
	var secs := _until_home(s, [b], squads, log)
	_go(s, [b], DT)
	t.check(float(log.rank) <= CrusadeDirector.RANK_RUN + 0.01, "nobody jumps (a rank %.2f u/s at most)" % log.rank)
	t.check(secs < 40.0 and not b.turning() and int(_off_place(squads)[1]) == 0, "and all are in their places after %.1f s (the worst %.2f off)" % [secs, _off_place(squads)[0]])
	_over(s, [b])


## Review Focus 2: the body loses half its men on the way, or a member breaks: the living end in their places, nobody is on his way for ever, and the half step ends.
static func _broken_while_turning(t) -> void:
	var a := _host()
	var s: Dictionary = a[0]
	var b: WarBattalion = a[1]
	b.order(WarSquad.Order.PRESS, MID)
	for m in b.members():
		m.front_to = Vector2.UP
	_go(s, [b], 1.5)
	var fell := 0
	for m in b.members():
		for i in m.ranks.size():
			if i % 2 == 0 and m.ranks.hurt(i, 99.0):
				fell += 1
				m.ranks.settle_file(m.ranks.file_of(i))
	t.check(b.turning() and fell == 75, "(half the ranks fall while the block turns: %d)" % fell)
	var squads: Array = b.members()
	var secs := _until_home(s, [b], squads)
	_go(s, [b], 4.0)
	t.check(secs < 20.0 and not b.turning() and int(_off_place(squads)[1]) == 0 and _still(squads) == 0, "the living are in their places after %.1f s, the block at its full step (the worst %.2f off)" % [secs, _off_place(squads)[0]])
	# a member breaks and runs
	for m in b.members():
		m.front_to = Vector2.LEFT
	_go(s, [b], 1.0)
	var runs: WarSquad = b.members()[1]
	t.check(b.turning(), "(it turns again)")
	for p in runs.members():
		p.panic(p.ground_pos + Vector2(1.0, 1.0), 6.0, &"test")
	_go(s, [b], 1.0)
	t.check(runs.broken() and not runs.turning() and runs._turn_go.is_empty(), "a member that breaks is turning no more")
	squads = b.members()
	secs = _until_home(s, [b], squads)
	_go(s, [b], 4.0)
	t.check(squads.size() == 2 and secs < 20.0 and not b.turning() and int(_off_place(squads)[1]) == 0, "the others end in their places (%.1f s, the worst %.2f off)" % [secs, _off_place(squads)[0]])
	_over(s, [b])


## How many ranks are between places now.
static func _still(squads: Array) -> int:
	var n := 0
	for sq: WarSquad in squads:
		n += sq.ranks.stepping()
	return n


static func _released_while_turning(t) -> void:
	var a := _host()
	var s: Dictionary = a[0]
	var b: WarBattalion = a[1]
	b.order(WarSquad.Order.PRESS, MID)
	for m in b.members():
		m.front_to = Vector2.DOWN
	_go(s, [b], 1.5)
	var gone: WarSquad = b.members()[0]
	var squads: Array = b.members().duplicate()
	var log := {"watch": true}
	_watch(log, squads)
	t.check(b.turning() and gone.turning(), "(the block is turning)")
	b.release(gone)
	_go(s, [b], DT)
	_watch(log, squads)
	var far := int(_off_place(squads, 0.8)[1])
	var secs := 0.0
	while secs < 40.0 and int(_off_place(squads, 0.8)[1]) > 0:  # (where the men stand, not what the store calls them: let go, the ranks are no men of a turn any more)
		_go(s, [b], DT)
		_watch(log, squads)
		secs += DT
	t.check(far > 40, "(%d men are still off their places as it is let go)" % far)
	_go(s, [b], 10.0, func() -> void: _watch(log, squads))
	t.check(float(log.rank) <= CrusadeDirector.RANK_RUN + 0.01, "a member let go while the block turns: none of its ranks jumps (%.2f u/s at most)" % log.rank)
	t.check(secs < 20.0 and not b.turning() and not gone.turning() and _still(squads) == 0 and int(_off_place(squads, 0.8)[1]) == 0, "it and the others end in their places (%.1f s, the worst %.2f off)" % [secs, _off_place(squads)[0]])
	_over(s, [b])


## A hole of the war's hazards for a test: a pit of radius `r` at `at`, there from the start.
class Hole extends Node:
	var at := Vector2.ZERO
	var r := 1.0
	var kind := &"pit"

	func hazard_area() -> Dictionary:
		return {"id": get_instance_id(), "kind": kind, "shape": &"circle", "at": at, "r": r}


## A hole (or a fire) of radius `r` at `at`, known to the block's squads and their ranks as the director's hazards are.
static func _open_hole(s: Dictionary, b: WarBattalion, at: Vector2, r: float, kind := &"pit") -> Hole:
	var hole := Hole.new()
	hole.at = at
	hole.r = r
	hole.kind = kind
	(Engine.get_main_loop() as SceneTree).root.add_child(hole)
	hole.add_to_group(WarHazards.GROUP)
	var hz := WarHazards.new().setup(s.d, s.grid)
	hz.poll()
	for m in b.members():
		m.hazard_check = func(from: Vector2, to: Vector2) -> Dictionary: return hz.blocks(from, to, 0.0, true)
		m.hazards_live = true
		m.ranks.hazards = hz
	return hole


## A block presses on at 1.2 units a second and turns, with or without a man of its ranks out of them (his squad asks for the ranks' points a second time in every frame then): the seconds until everybody is in his
## place, and the fastest rank.
static func _marching_turn(out: bool) -> Vector2:
	var a := _host()
	var s: Dictionary = a[0]
	var b: WarBattalion = a[1]
	var squads: Array = b.members()
	for m in b.members():
		for p in m.members():
			p.pace = 2.5
			p.refresh_pace()
	if out:
		for m in b.members():
			var at := m.rank_world(4)
			m.ranks.send_out(4)
			var p := m.make_figure(at)
			p.pace = 2.5
			p.refresh_pace()
			m.adopt_out(p, 4, 0.0, WarSquad.Wake.POWER)
			(s.all as Array).append(p)
	b.order(WarSquad.Order.PRESS, MID + Vector2(0.0, 19.0))
	for m in b.members():
		m.front_to = Vector2.DOWN
	_go(s, [b], DT)
	var log := {"watch": true}
	_watch(log, squads)
	var secs := _until_home(s, [b], squads, log)
	secs = secs if int(_off_place(squads)[1]) == 0 and b.lead().distance_to(MID + Vector2(0.0, 19.0)) > 1.0 else INF
	_over(s, [b])
	return Vector2(secs, float(log.rank))


## Review of Task 2, 2: a man out of the ranks costs the others nothing of their march: they come to their places as soon as without him.
static func _marching_turn_with_a_man_out(t) -> void:
	var whole := _marching_turn(false)
	var one_out := _marching_turn(true)
	t.check(whole.x < 20.0 and one_out.x < whole.x + 0.5, "on the march everybody is in his place after %.2f s with a man of each squad out, %.2f s with none" % [one_out.x, whole.x])
	t.check(maxf(whole.y, one_out.y) <= CrusadeDirector.RANK_RUN + 0.01, "and no rank went faster than a run (%.2f)" % maxf(whole.y, one_out.y))


## Where the ranks of a marching, turning block stand after 1, 2, 3 and 4 s, their points asked for `times` in every frame.
static func _points_after(times: int) -> Array:
	var a := _host()
	var s: Dictionary = a[0]
	var b: WarBattalion = a[1]
	b.order(WarSquad.Order.PRESS, MID + Vector2(0.0, 19.0))
	for m in b.members():
		m.front_to = Vector2.DOWN
	var out := []
	for second in 4:
		for k in roundi(1.0 / DT):
			Person.frame_no += 1
			b.step(DT)
			for sq: WarSquad in s.squads:
				sq.step(DT)
				for n in times - 1:
					sq.ranks_stand()
				sq.rank_layer.tick(DT)
			for p: Person in s.all:
				if is_instance_valid(p):
					p.frame(DT)
		for m in b.members():
			out.append(m.rank_points_now())
	_over(s, [b])
	return out


## A man goes where he goes however often he is asked for.
static func _asked_often(t) -> void:
	var once := _points_after(1)
	var thrice := _points_after(3)
	var worst := 0.0
	var n := 0
	for k in once.size():
		for i in (once[k] as PackedVector2Array).size():
			worst = maxf(worst, once[k][i].distance_to(thrice[k][i]))
			n += 1
	t.check(n == 600 and worst < 0.01, "asked for once or three times a frame, the ranks of a marching turn stand in the same places (%.3f apart at most over %d)" % [worst, n])


## Review of Task 2, 1: a rank who walks to his place in a new front meets a foe and is woken. He fights him where he met him, however far his place is, and goes on when the foe is gone.
static func _woken_on_the_way(t) -> void:
	var s := Powers.world()
	var sq := Powers.block(s, 20, 60)
	Powers.run_for(s, 1.0)
	sq.face_to = sq.facing.rotated(PI / 2.0)
	Powers.run_for(s, 1.5)
	var ranks := sq.ranks
	var i := -1
	var far := 0.0
	for k in ranks.size():
		var d := ranks.pos[k].distance_to(sq.lead() + WarSquad.in_world(ranks.local[k], sq.facing))
		if ranks.is_living(k) and ranks.on_way[k] == 1 and d > far:
			far = d
			i = k
	t.check(sq.turning() and far > 4.0, "(a rank of a turning squad has %.1f to go)" % far)
	if i < 0:
		Powers.done(s)
		return
	var foe := Powers.block(s, 1, 0, WarSquad.SIDE_OURS, ranks.pos[i] + Vector2(0.7, 0.0), WarUnits.F1)
	foe.passive = true
	var him := foe.members()[0]
	him.health = 5000.0
	var p := (s.d as Powers.RigDirector).war_host.wake(sq, i, WarSquad.Wake.CONTACT)
	var met := p.ground_pos
	var st := {"fights": 0, "n": 0, "far": 0.0}
	Powers.run_for(s, 6.0, func() -> void:
		st.n += 1
		st.fights += 1 if p.mind == Person.Mind.FIGHT else 0
		st.far = maxf(float(st.far), p.ground_pos.distance_to(met)))
	t.check(int(st.fights) > int(st.n) * 3 / 4 and float(st.far) <= WarSquad.LEASH_FIGHT + 0.2, "woken by a foe on his way he fights him there (%d of %d steps, never more than %.2f from where they met)" % [st.fights, st.n, st.far])
	him.die(&"test")
	Powers.run_for(s, 14.0)
	var off := _off_place([sq], 1.0)
	t.check(not sq.turning() and _loose([sq]) == 0 and int(off[1]) == 0, "the foe gone, he and the others come to their places (%d on their way, the worst %.2f off)" % [_loose([sq]), off[0]])
	Powers.done(s)


## Review of Task 2, 6: a fighter whose route to his new place is spent short of it (the place has moved on, or he has fought) does not walk on straight through a fire.
static func _route_spent_by_a_fire(t) -> void:
	var a := _host()
	var s: Dictionary = a[0]
	var b: WarBattalion = a[1]
	b.order(WarSquad.Order.PRESS, MID)
	for m in b.members():
		m.front_to = Vector2.UP
	_go(s, [b], 0.7)
	var walker: Person = null
	var sq: WarSquad = null
	var far := 0.0
	for m in b.members():
		for p in m.members():
			var d := p.ground_pos.distance_to(m.slot_of(p))
			if d > far:
				far = d
				walker = p
				sq = m
	var from := walker.ground_pos
	var fire := _open_hole(s, b, from.lerp(sq.slot_of(walker), 0.5), 0.8, &"fire")
	walker._path = PackedVector2Array()
	walker._goal = Vector2.INF
	var st := {"near": INF}
	_go(s, [b], 14.0, func() -> void: st.near = minf(float(st.near), walker.ground_pos.distance_to(fire.at)))
	t.check(b.lead().distance_to(MID) < 0.01 and far > 2.0, "(a fighter has %.1f to go, a fire half way)" % far)
	t.check(float(st.near) > fire.r * 0.8, "he goes round the fire, as near as his route's cells of half a unit take him (%.2f from its middle at the nearest, it is %.1f wide)" % [st.near, fire.r])
	t.check(walker.ground_pos.distance_to(sq.slot_of(walker)) < 0.5, "and comes to his place (%.2f off)" % walker.ground_pos.distance_to(sq.slot_of(walker)))
	fire.free()
	_over(s, [b])


## Review of Task 2, 4: what the line is told of a body (CrusadeDirector._body_points) has every man of it all through the turn, whoever is on his way where he is.
static func _measured_where_they_stand(t) -> void:
	var a := _host()
	var s: Dictionary = a[0]
	var b: WarBattalion = a[1]
	b.order(WarSquad.Order.PRESS, MID)
	for m in b.members():
		m.hold_line = true
		m.front_to = Vector2.DOWN
	var st := {"least": 99, "off": 0.0, "n": 0}
	_go(s, [b], 8.0, func() -> void:
		for m in b.members():
			var pts := m.placed_men(CrusadeDirector.BODY_PLACE)
			st.least = mini(int(st.least), pts.size())
			st.n += m._turn_go.size()
			for p in m.members():
				if m._turn_go.has(p.get_instance_id()):
					var near := INF
					for at in pts:
						near = minf(near, at.distance_to(p.ground_pos))
					st.off = maxf(float(st.off), near))
	t.check(int(st.n) > 1000 and int(st.least) == 9 and float(st.off) < 0.01, "a turning squad is measured with all its fighters (%d of 9 at the least), those on their way where they stand (%.2f off)" % [st.least, st.off])
	_over(s, [b])


## Review of Task 2, 5: a wide block with a foe on its flank, nearer than twice its half width. Turned round its end man its lead would leave the foe off its new front, and it would turn again and again.
static func _wide_block_and_a_flank_foe(t) -> void:
	for side_: float in [1.0, -1.0]:
		var s := _open_world()
		var b: WarBattalion = Bat._block(s, WarSquad.SIDE_HALCYON, MID, 27, 5)
		for m in b.members():
			_made_ready(m, 18, s)
			m.passive = true  # (its flank man would fight him, and a body in contact wheels: here it only sees him)
		b.order(WarSquad.Order.HOLD, MID)
		var foe: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(1)], MID + Vector2(0.0, 13.0 * side_), 9)
		foe.passive = true
		foe.members()[0].health = 1.0e6
		foe.order(WarSquad.Order.HOLD, foe.lead())
		_go(s, [b], 1.0)
		var wide := _wing(b)
		b.order(WarSquad.Order.MARCH, MID + Vector2(0.0, 60.0 * side_))
		b.wait = true
		var st := {"was": b.facing, "turns": 0, "lead": b.lead(), "went": 0.0}
		_go(s, [b], 40.0, func() -> void:
			st.turns += 1 if absf((st.was as Vector2).angle_to(b.facing)) >= WarSquad.TURN_WALK else 0
			st.was = b.facing
			st.went = maxf(float(st.went), b.lead().distance_to(st.lead)))
		var off := absf(b.facing.angle_to(b.lead().direction_to(foe.members()[0].ground_pos)))
		t.check(wide >= 8.0 and wide <= 12.5 and int(st.turns) >= 1 and int(st.turns) <= 2, "a block %.1f to a side with a foe 13 off its flank turns to him and is done (%d turns in 40 s, its lead moved %.1f)" % [wide, st.turns, st.went])
		t.check(not b.turning() and off < WarSquad.TURN_WALK, "and faces him (%.2f radians off)" % off)
		_over(s, [b])


## Review of Task 2, 7: a man whose place in the new front lies in a hole is a man of the turn as the others are: he makes haste, the body waits for him, and when he stands as near as he can get it waits no more.
static func _place_in_a_hole(t) -> void:
	var a := _host()
	var s: Dictionary = a[0]
	var b: WarBattalion = a[1]
	var m: WarSquad = b.members()[0]
	var at := Vector2.ZERO  # the place, facing south, of the rank who ends farthest east: open ground before the block now
	for sq in b.members():
		for i in sq.ranks.size():
			var to := MID + WarSquad.in_world(b.offset_of(sq) + sq.ranks.local[i], Vector2.DOWN)
			if at == Vector2.ZERO or to.x - to.y * 0.5 > at.x - at.y * 0.5:
				at = to
				m = sq
	var hole := _open_hole(s, b, at, 0.8)
	b.order(WarSquad.Order.PRESS, MID)
	for sq in b.members():
		sq.front_to = Vector2.DOWN
	_go(s, [b], DT)
	var held := []
	var waits := 0
	for sq in b.members():
		for i in sq.ranks.size():
			if (sq.lead() + WarSquad.in_world(sq.ranks.local[i], sq.facing)).distance_to(hole.at) < hole.r:
				held.append([sq, i])
				waits += 1 if sq.ranks._turns[i] == 1 and sq.ranks._needs[i] > 0.0 else 0
	t.check(b.turning() and held.size() >= 2 and waits == held.size(), "men whose new places lie in a hole are waited for as the others are (%d of %d)" % [waits, held.size()])
	var span := m._turn_span
	var secs := DT
	while secs < 40.0 and b.turning():
		_go(s, [b], DT)
		secs += DT
	_go(s, [b], maxf(span * 1.2 - secs, 0.0) + 2.0)
	var left := 0
	var near := INF
	for sq in b.members():
		left += sq.ranks.turning_count()
	for row: Array in held:
		near = minf(near, (row[0] as WarSquad).ranks.pos[row[1]].distance_to(hole.at))
	t.check(secs <= span + 1.0 and left == 0, "the half step ends in time (%.1f s of %.1f), and nobody is waited for who stands at the hole's edge (%d)" % [secs, span, left])
	t.check(near > hole.r, "none of them walks into it (%.2f from its middle)" % near)
	hole.free()
	_over(s, [b])


## Review Focus 3: a hole on the way of the turn. Nobody walks into it, the lead is not set into it, and whoever goes round it comes to his place.
static func _turn_by_a_pit(t) -> void:
	for on_lead in [false, true]:
		var a := _host()
		var s: Dictionary = a[0]
		var b: WarBattalion = a[1]
		var squads: Array = b.members()
		var foe: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(6)], MID + Vector2(0.0, 14.0), 9)
		foe.order(WarSquad.Order.HOLD, foe.lead())
		_go(s, [b], 0.5)
		var hole := Hole.new()
		hole.at = b.lead() + (Vector2(_wing(b), _wing(b)) if on_lead else Vector2(_wing(b), 0.0))  # (where the lead goes when it turns south round its right end man; else the middle of the left wing's way)
		(Engine.get_main_loop() as SceneTree).root.add_child(hole)
		hole.add_to_group(WarHazards.GROUP)
		var hz := WarHazards.new().setup(s.d, s.grid)
		hz.poll()
		for m in b.members():
			m.hazard_check = func(from: Vector2, to: Vector2) -> Dictionary: return hz.blocks(from, to, 0.0, true)
			m.hazards_live = true
			m.ranks.hazards = hz
		var men := _men(squads)
		var inside := {}  # (who stands in it as it opens falls, as ever: here he is left out)
		for k: String in men:
			if (men[k][0] as Vector2).distance_to(hole.at) < hole.r + 0.35:
				inside[k] = true
		b.order(WarSquad.Order.MARCH, MID + Vector2(0.0, 40.0))
		b.wait = true
		_go(s, [b], DT)
		var st := {"in": 0, "near": INF}
		t.check(b.turning() and b.lead().distance_to(hole.at) > hole.r, "the block turns beside a hole, its lead not in it (%.2f from its middle)" % b.lead().distance_to(hole.at))
		if on_lead:
			t.check(b.lead().distance_to(MID) < 0.2, "the lead would have gone into the hole: it turns on its middle instead (%.2f)" % b.lead().distance_to(MID))
		_go(s, [b], 25.0, func() -> void:
			var now := _men(squads)
			for k: String in now:
				var d := (now[k][0] as Vector2).distance_to(hole.at)
				if not inside.has(k):
					st.near = minf(float(st.near), d)
					st["in"] += 1 if d < hole.r else 0)
		t.check(int(st["in"]) == 0, "nobody walks into it (the nearest %.2f from its middle, it is %.1f wide)" % [st.near, hole.r])
		var off := 0
		men = _men(squads)
		for k: String in men:
			if (men[k][1] as Vector2).distance_to(hole.at) > hole.r + 2.0 and not inside.has(k):
				off += 1 if (men[k][0] as Vector2).distance_to(men[k][1]) > 0.6 else 0
		t.check(off == 0 and not b.turning(), "whoever has a place clear of it stands there (%d do not)" % off)
		hole.free()
		_over(s, [b])


## Half the width of the block's front.
static func _wing(b: WarBattalion) -> float:
	var w := 0.0
	for m in b.members():
		w = maxf(w, (m.front_end(1.0) + b.offset_of(m)).x)
	return w


## Beside the field's edge the lead is not set off the field.
static func _turn_at_the_edge(t) -> void:
	var s := _open_world()
	var at := Vector2(-8.0, -21.0)
	var sq: WarSquad = Rig._squad(s, WarSquad.SIDE_HALCYON, [Rig._melee("H1", "crusader_footman", 24)], at)
	_made_ready(sq, 40, s)
	sq.ranks.field_rect = WarField.MAP
	sq.order(WarSquad.Order.HOLD, at)
	var foe: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(6)], at + Vector2(0.0, 13.0), 9)
	foe.order(WarSquad.Order.HOLD, foe.lead())
	_go(s, [], 1.0)
	sq.facing = Vector2.LEFT  # (its right is the edge's side)
	sq.snap(at, Vector2.LEFT)
	sq.order(WarSquad.Order.MARCH, at + Vector2(-40.0, 0.0))
	var st := {"off": 0, "turned": false}
	_go(s, [], 12.0, func() -> void:
		st.turned = bool(st.turned) or sq.turning()
		st.off += 0 if WarField.MAP.has_point(sq.lead()) else 1
		for p in sq.rank_points_now():
			st.off += 0 if WarField.MAP.grow(0.01).has_point(p) else 1)
	t.check(bool(st.turned) and int(st.off) == 0, "a squad beside the field's edge turns, and neither its lead nor a man of it goes off the field (%d times)" % st.off)
	_over(s)


## Review Focus 4 (M8): a foe on the way is fought at once, wherever the man's place is; then he walks on to it.
static func _foe_on_the_way(t) -> void:
	var a := _host()
	var s: Dictionary = a[0]
	var b: WarBattalion = a[1]
	var squads: Array = b.members()
	for m in b.members():
		m.hold_line = true
	b.order(WarSquad.Order.PRESS, MID)
	for m in b.members():
		m.front_to = Vector2.UP
	_go(s, [b], DT)
	t.check(b.turning(), "(the block is turning)")
	var walker: Person = null  # the fighter with the longest way
	var sq: WarSquad = null
	var far := 0.0
	for m in b.members():
		for p in m.members():
			var d := p.ground_pos.distance_to(m.slot_of(p))
			if d > far:
				far = d
				walker = p
				sq = m
	var mid := walker.ground_pos.lerp(sq.slot_of(walker), 0.5)
	var foe: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(1)], mid, 9)
	var him := foe.members()[0]
	him.ground_pos = mid
	him.health = 50.0
	foe.passive = true
	foe.order(WarSquad.Order.HOLD, mid)
	var st := {"met": INF, "fought": -1.0, "t": 0.0, "off": 0.0}
	_go(s, [b], 14.0, func() -> void:
		st.t += DT
		if not is_instance_valid(walker) or not walker.is_alive():
			return
		if walker.ground_pos.distance_to(him.ground_pos) <= walker.fight_reach + 0.6 and float(st.met) == INF:
			st.met = st.t
		if walker.mind == Person.Mind.FIGHT and float(st.fought) < 0.0:
			st.fought = st.t
			st.off = walker.ground_pos.distance_to(sq.slot_of(walker)))
	t.check(float(st.fought) >= 0.0 and float(st.fought) <= float(st.met) + 2.0 * WarSquad.LOOK, "a man on his way fights the foe he meets (met at %.2f s, fights at %.2f, %.1f from his place)" % [st.met, st.fought, st.off])
	him.die(&"test")
	_go(s, [b], 12.0)
	t.check(not b.turning() and _loose(squads) == 0 and int(_off_place(squads, 1.0)[1]) == 0, "the foe gone, everybody comes to his place (the worst %.2f off)" % _off_place(squads)[0])
	_over(s, [b])


## A row of `n` foes of `side`, who strike nobody and do not fall, 1.2 before the lead of a body at `lead` facing `face`, side by side: they fight whoever comes to them. `foe`: the same foes again, set before the body as it stands now.
static func _foes_before(s: Dictionary, n: int, lead: Vector2, face: Vector2, foe: WarSquad = null) -> WarSquad:
	if foe == null:
		foe = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(n)], lead + face * 1.2, 9)
		foe.passive = true
		foe.stationed = true
		foe.order(WarSquad.Order.HOLD, foe.lead())
	var men := foe.members()
	for k in men.size():
		men[k].health = 1.0e6
		men[k].ground_pos = lead + face * 1.2 + Vector2(-face.y, face.x) * (float(k) - float(men.size() - 1) * 0.5) * 0.45
	return foe


## Nobody of `squads` falls: a foe who is struck strikes back, whoever leads him.
static func _none_fall(squads: Array) -> void:
	for m: WarSquad in squads:
		for p in m.members():
			p.health = 1.0e6


static func _blows(squads: Array) -> Vector2i:
	var n := Vector2i.ZERO
	for m: WarSquad in squads:
		n += Vector2i(m.at_blows(), m.living())
	return n


## M8: a body with foes along its whole front is in contact, though only its front row reaches them, a third of its fighters: told another front it wheels as ever, and its men keep their places in every step of it. (The foes go round
## with its front, so that it is in contact to the end.)
static func _no_turn_in_contact(t) -> void:
	for block in [true, false]:
		var a := _host() if block else _lone(WarSquad.SIDE_HALCYON)
		var s: Dictionary = a[0]
		var body: Variant = a[1]
		var blocks := [body] if block else []
		var squads: Array = body.members() if block else [body]
		var what := "a block" if block else "a squad"
		_none_fall(squads)
		body.order(WarSquad.Order.PRESS, MID)
		var foe := _foes_before(s, 9 if block else 3, MID, body.facing)
		_go(s, blocks, 1.5)
		var n := _blows(squads)
		var reach := 0.0
		for m: WarSquad in squads:
			reach = maxf(reach, m.rank_reach(body.offset_of(m) if block else Vector2.ZERO))
		var rate := WarSquad.wheel_rate(reach)
		var to: Vector2 = body.facing.rotated(PI / 2.0)
		for m: WarSquad in squads:
			m.front_to = to
		var most := PI / 2.0 / rate + DT
		var st := {"face": body.facing, "fastest": 0.0, "walked": 0, "loose": 0, "least": 99, "t": 0.0, "there": INF}
		_go(s, blocks, most + 1.0, func() -> void:
			st.t += DT
			st.fastest = maxf(float(st.fastest), absf((st.face as Vector2).angle_to(body.facing)))
			st.face = body.facing
			st.walked += 1 if body.turning() else 0
			st.loose = maxi(int(st.loose), _loose(squads))
			st.least = mini(int(st.least), _blows(squads).x)
			if absf(body.facing.angle_to(to)) < deg_to_rad(1.0):
				st.there = minf(float(st.there), float(st.t))
			_foes_before(s, 0, body.lead(), body.facing, foe))
		print("  contact (%s): %d of %d fighters at blows (never fewer than %d), round in %.2f s (at most %.2f), %.4f radians in a step at most (%.4f)" % [what, n.x, n.y, st.least, st.there, most, st.fastest, rate * DT])
		t.check(n.x >= 2 and n.x * 5 >= n.y and n.x * 2 < n.y, "(%s has %d of its %d fighters at blows with foes along its whole front)" % [what, n.x, n.y])
		t.check(int(st.walked) == 0 and int(st.loose) == 0, "%s in contact wheels as ever: in no step of it do its men walk to a new front (%d steps, %d men)" % [what, st.walked, st.loose])
		t.check(float(st.fastest) > 0.0 and float(st.fastest) <= rate * DT + 0.001 and float(st.there) <= most, "%s is round in %.2f s (at most %.2f), never faster than its farthest man may go (%.4f radians in a step)" % [what, st.there, most, st.fastest])
		_over(s, blocks)


## Task 2b, C (M8): a body one or two of whose fighters are at blows walks its turn: who fights fights on where he is, and comes after.
static func _few_fight_and_it_turns(t) -> void:
	for block in [true, false]:
		for many: int in [1, 2]:
			var s := _open_world()
			var body: Variant
			if block:
				body = Bat._block(s, WarSquad.SIDE_HALCYON, MID, 14)
			else:
				body = Rig._squad(s, WarSquad.SIDE_HALCYON, [Rig._melee("H1", "crusader_footman", 20)], MID)
				body.facing = Vector2.RIGHT
			var blocks := [body] if block else []
			var squads: Array = body.members() if block else [body]
			for m: WarSquad in squads:
				_made_ready(m, 24 if block else 50, s)
			_none_fall(squads)
			body.order(WarSquad.Order.HOLD, MID)
			_go(s, blocks, 1.0)
			body.order(WarSquad.Order.PRESS, MID)
			for m: WarSquad in squads:
				m.front_to = Vector2.RIGHT
			var men := []
			for m: WarSquad in squads:
				for p in m.members():
					men.append([p.ground_pos.distance_to(MID + Vector2(1.2, 0.0)), men.size(), m, p])
			men.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
			for k in range(many, men.size()):
				(men[k][2] as WarSquad)._blow[men[k][3]] = 0.0  # (the others see no foe)
			var foe := _foes_before(s, many, MID, Vector2.RIGHT)
			_go(s, blocks, 1.5)
			var n := _blows(squads)
			var face0: Vector2 = body.facing
			for m: WarSquad in squads:
				m.front_to = face0.rotated(PI / 2.0)
			_go(s, blocks, DT)
			var turn := absf(face0.angle_to(body.facing))
			t.check(n.x == many and body.turning() and absf(turn - PI / 2.0) < 0.01, "%s, %d of whose %d fighters are at blows, walks its turn (%.2f radians at once)" % ["a block" if block else "a squad", n.x, n.y, turn])
			var st := {"n": 0, "fights": 0, "far": 0.0}
			var stood := []
			for k in many:
				stood.append((men[k][3] as Person).ground_pos)
			_go(s, blocks, 4.0, func() -> void:
				for k in many:
					var one: Person = men[k][3]
					st.n += 1
					st.fights += 1 if one.mind == Person.Mind.FIGHT else 0
					st.far = maxf(float(st.far), one.ground_pos.distance_to(stood[k])))
			t.check(int(st.fights) > int(st.n) * 9 / 10 and float(st.far) < 1.5, "who fights fights on where he stands (%d of %d steps, %.2f away at most)" % [st.fights, st.n, st.far])
			for q in foe.members():
				q.die(&"test")
			_go(s, blocks, 14.0)
			t.check(not body.turning() and _loose(squads) == 0 and int(_off_place(squads, 1.0)[1]) == 0, "the foe gone, he comes to his place, as the others have (the worst %.2f off)" % _off_place(squads)[0])
			_over(s, blocks)


## M8: contact does not flicker. It begins with a fifth of the fighters at blows, and ends when fewer have been for a whole second: a squad whose men are at blows by turns wheels all the while.
static func _contact_holds(t) -> void:
	t.check(not WarSquad.in_contact(0, 0) and not WarSquad.in_contact(0, 9) and not WarSquad.in_contact(1, 9) and WarSquad.in_contact(2, 9) and WarSquad.in_contact(1, 5) and not WarSquad.in_contact(3, 20) and WarSquad.in_contact(4, 20) and WarSquad.in_contact(7, 35), "a fifth of its fighters at blows are contact")
	var c := WarSquad.Contact.new()
	var seen := []
	for k in 200:  # (ten seconds: 4 of 20 and 1 of 20 by turns, 0.9 s of each)
		c.note(4 if (k / 18) % 2 == 0 else 1, 20, 0.05)
		if not seen.has(c.on):
			seen.append(c.on)
	t.check(seen == [true], "with a fifth of them at blows by turns, never a second without, it is in contact all the while")
	c.note(4, 20, 0.05)
	var off := 0
	while c.on and off < 100:
		c.note(3, 20, 0.05)
		off += 1
	t.check(off == 20, "and no more when fewer have been for a second (%.2f s)" % (off * 0.05))
	var a := _lone(WarSquad.SIDE_HALCYON)
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	_none_fall([sq])
	sq.order(WarSquad.Order.PRESS, MID)
	var foe := _foes_before(s, 3, MID, sq.facing)
	_go(s, [], 1.5)
	var st := {"n": 0, "walked": 0, "none": 0}
	var face := sq.facing
	_go(s, [], 10.0, func() -> void:
		var away := (int(st.n) / 30) % 2 == 1  # (the foes are there for half a second and gone for half a second)
		if int(st.n) % 30 == 0:
			sq.front_to = face.rotated(PI / 2.0 if away else 0.0)
		st.n += 1
		_foes_before(s, 0, sq.lead() + (sq.facing * 9.0 if away else Vector2.ZERO), sq.facing, foe)
		st.none += 1 if sq.at_blows() == 0 else 0
		st.walked += 1 if sq.turning() else 0)
	t.check(int(st.none) > 60 and int(st.walked) == 0, "a squad whose foes come and go wheels all the while (%d of %d steps with nobody at blows, %d of a walked turn)" % [st.none, st.n, st.walked])
	_over(s)


## M8: who shoots is not in contact: a squad that shoots at a foe six off walks its turn.
static func _shoots_and_turns(t) -> void:
	var s := _open_world()
	var sq: WarSquad = Rig._squad(s, WarSquad.SIDE_HALCYON, [Rig._archer(20)], MID)
	sq.facing = Vector2.RIGHT
	_made_ready(sq, 50, s)
	sq.order(WarSquad.Order.PRESS, MID)
	var foe: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(1)], MID + Vector2(6.0, 0.0), 9)
	foe.passive = true
	foe.stationed = true
	foe.members()[0].health = 1.0e6
	foe.order(WarSquad.Order.HOLD, foe.lead())
	_go(s, [], 1.5)
	var n := sq.fighting()
	sq.front_to = sq.facing.rotated(PI / 2.0)
	var to := sq.front_to
	_go(s, [], DT)
	t.check(n * 5 >= sq.living() and sq.turning() and sq.facing.is_equal_approx(to), "a squad of %d fighters, %d of whom shoot at a foe six off, walks its turn" % [sq.living(), n])
	_over(s)


# --- No body turns as a plate (Task 2b) -----------------------------------------

## A block of three on the road in column, `n` ranks behind each squad, every man in his place, its lead at `at` facing `face`, on the march to `to`: [world, block].
static func _on_the_road(at: Vector2, face: Vector2, to: Vector2, n := 40) -> Array:
	var s := _open_world()
	var b: WarBattalion = Bat._block(s, WarSquad.SIDE_HALCYON, MID)
	for m in b.members():
		_made_ready(m, n, s)
	b.column_at(at, face)
	b.order(WarSquad.Order.MARCH, to)
	_go(s, [b], 0.5)
	for m in b.members():
		m.snap(m.lead(), m.facing)
	_go(s, [b], 0.5)
	return [s, b]


## A column of three round a corner, its first member let go in the bend and sent on: [world, block, squad, what is seen of the hand-over]. `before` is told of the squad just before it leaves.
static func _let_go(before := Callable()) -> Array:
	var corner := Vector2(6.0, -16.0)
	var a := _on_the_road(corner - Vector2(3.0, 0.0), Vector2.RIGHT, corner)
	var s: Dictionary = a[0]
	var b: WarBattalion = a[1]
	var sq: WarSquad = b.members()[0]
	while b.lead().distance_to(corner) > 0.06:
		_go(s, [b], DT)
	b.order(WarSquad.Order.MARCH, corner + Vector2(0.0, 30.0))
	while b.lead().y < corner.y + 3.0:
		_go(s, [b], DT)
	if before.is_valid():
		before.call(s, b, sq)
	var was := _men([sq])
	var march := sq.march_speed()
	b.release(sq)
	b.take_left()
	sq.order(WarSquad.Order.MARCH, corner + Vector2(0.0, 30.0))
	return [s, b, sq, {"corner": corner, "march": march, "ranks": sq.ranks.count_alive(), "jump": _jump(was, [sq])}]


## The farthest anybody has moved since `was` (_men); `ranks`: of the ranks alone.
static func _jump(was: Dictionary, squads: Array, ranks := false) -> float:
	var worst := 0.0
	var men := _men(squads)
	for k: String in men:
		if was.has(k) and (not ranks or k.contains(":r:")):
			worst = maxf(worst, (men[k][0] as Vector2).distance_to(was[k][0]))
	return worst


## The squad let go marches on for 16 s: the ranks who had yet to turn do so where the column turned, nobody goes faster than `most` times the march, and each goes the way he faces. At least `yet` of them have yet to turn.
static func _goes_on(t, a: Array, blocks: Array, what: String, most := 1.5, yet := 8) -> void:
	var sq: WarSquad = a[2]
	var seen: Dictionary = a[3]
	var corner: Vector2 = seen.corner
	var at := sq.rank_points_now()
	var log := {}
	_watch(log, [sq])
	var before_corner := {}
	for i in at.size():
		if sq.ranks.is_living(i) and at[i].y < corner.y + 1.0 and at[i].x < corner.x - 1.5:
			before_corner[i] = INF
	_go(a[0], blocks, 16.0, func() -> void:
		_watch(log, [sq])
		var now := sq.ranks.pos
		for i: int in before_corner:
			before_corner[i] = minf(float(before_corner[i]), now[i].distance_to(corner)))
	var far := 0.0
	for i: int in before_corner:
		far = maxf(far, before_corner[i])
	print("  let go (%s): %d ranks yet to turn, %.2f off the corner at most; fastest %.2f (%.2f over a stretch; march %.2f), wrong %d of %d, backwards %d; its worst man %.2f off his place" % [what, before_corner.size(), far, log.rank, log.pace_rank, seen.march, log.wrong_rank, log.walks_rank, log.back_rank, _off_place([sq])[0]])
	t.check(before_corner.size() >= yet and far <= 1.6, "%s: those of its ranks who had yet to turn (%d) turn where the column turned (%.2f off the corner at most)" % [what, before_corner.size(), far])
	t.check(float(log.rank) <= float(seen.march) * most + 0.01, "%s: nobody goes faster than %.1f times the march (%.2f of %.2f)" % [what, most, log.rank, seen.march])
	t.check(int(log.walks_rank) > 125 * yet and int(log.wrong_rank) <= int(log.walks_rank) / 20, "%s: each goes the way he faces (%d of %d otherwise)" % [what, log.wrong_rank, log.walks_rank])


## A (M5): a member let go from a column in a bend marches on along the road it was on: its rows turn on the ground where the column turned, and nobody jumps at the hand-over.
static func _let_go_on_the_road(t) -> void:
	var a := _let_go()
	t.check((a[2] as WarSquad).shape() == WarFormation.Shape.COLUMN and int(a[3].ranks) == 40 and float(a[3].jump) <= 0.05, "let go in the bend nobody of it jumps (%.3f)" % a[3].jump)
	_goes_on(t, a, [a[1]], "whole")
	_over(a[0], [a[1]])


## The review of Task 2b, 9: the hand-over with two men out of the ranks. They stand in their files as before, and march on in them.
static func _let_go_with_men_out(t) -> void:
	var out := []
	var a := _let_go(func(s: Dictionary, _b: WarBattalion, sq: WarSquad) -> void:
		for i: int in [4, 25]:
			var at := sq.rank_world(i)
			sq.ranks.send_out(i)
			var p := sq.make_figure(at)
			p.pace = WAVE_PACE
			p.refresh_pace()
			sq.adopt_out(p, i, 0.0, WarSquad.Wake.POWER)
			(s.all as Array).append(p)
			out.append(p))
	t.check(out.size() == 2 and float(a[3].jump) <= 0.05, "let go with two men out of the ranks nobody of it jumps, the two neither (%.3f)" % a[3].jump)
	_goes_on(t, a, [a[1]], "two men out")
	var sq: WarSquad = a[2]
	var far := 0.0
	for p: Person in out:
		var slot := sq.slot_of(p) if is_instance_valid(p) and p.is_alive() else Vector2.INF
		far = maxf(far, p.ground_pos.distance_to(slot) if slot != Vector2.INF else (0.0 if sq.out_place(p) < 0 else INF))
	t.check(far <= 1.0, "and the two are in their files 16 s later (%.2f off at most; a man of a squad by itself goes a little behind his place on the march)" % far)
	_over(a[0], [a[1]])


## 9: the hand-over of a squad half of whose ranks have fallen. Its files close up along the road.
static func _let_go_half_dead(t) -> void:
	var a := _let_go(func(_s: Dictionary, _b: WarBattalion, sq: WarSquad) -> void:
		for i in range(0, sq.ranks.size(), 2):
			sq.ranks.kill(i))
	t.check(int(a[3].ranks) == 20 and float(a[3].jump) <= 0.05, "let go with half of its ranks fallen nobody of it jumps (%.3f)" % a[3].jump)
	_goes_on(t, a, [a[1]], "half dead", CrusadeDirector.RANK_RUN / float(a[3].march), 4)
	t.check(int(_off_place([a[2]], 1.0)[1]) == 0, "and everybody has closed up 16 s later (the worst %.2f off)" % _off_place([a[2]])[0])
	_over(a[0], [a[1]])


## 9: a squad on a road of its own becomes a column of a block again, in the bend: the block goes on along that road. Let go once more it still is on it. (The few fighters before its ranks are set on their places when a block is
## made, as they always were.)
static func _let_go_and_joined_again(t) -> void:
	var a := _let_go()
	var s: Dictionary = a[0]
	var sq: WarSquad = a[2]
	_go(s, [a[1]], 2.0)
	var was := _men([sq])
	var solo := WarBattalion.make_solo(sq)
	solo.order(WarSquad.Order.MARCH, (a[3].corner as Vector2) + Vector2(0.0, 30.0))
	var jump := _jump(was, [sq], true)
	_go(s, [a[1], solo], DT)
	jump = maxf(jump, _jump(was, [sq], true))
	t.check(sq.in_battalion() and sq.own_road() == null and jump <= 0.05, "a squad on its own road that becomes a block's column in the bend: none of its ranks jumps (%.3f; its fighters %.3f)" % [jump, _jump(was, [sq])])
	_go(s, [a[1], solo], 1.0)
	was = _men([sq])
	solo.release(sq)
	solo.take_left()
	sq.order(WarSquad.Order.MARCH, (a[3].corner as Vector2) + Vector2(0.0, 30.0))
	t.check(sq.own_road() != null and _jump(was, [sq]) <= 0.05, "nor when it is let go once more (%.3f)" % _jump(was, [sq]))
	_goes_on(t, a, [a[1]], "joined and let go")
	_over(s, [a[1]])


## 9: a road that is shorter than the column on it goes on straight past its oldest point, the block's as well as the part of it that a member takes along: the two are the same ground, and nobody stands on another's place.
static func _road_shorter_than_the_column(t) -> void:
	var road := WarBattalion.Trail.new()
	var lead := Vector2.ZERO
	road.lay(lead, Vector2.RIGHT)
	for k in 400:  # (20 units east, 20 south, 20 east: the oldest point lies 4 units west of where it began)
		lead += (Vector2.RIGHT if k < 134 or k >= 267 else Vector2.DOWN) * 0.15
		road.follow(lead)
	var worst := 0.0
	var least := INF
	for back: float in [0.0, 3.0, 25.0, 60.0, 70.0]:
		var own := road.from(lead, back, Vector2.ZERO)
		var from := road.at(lead, back)
		var backs := PackedFloat32Array()
		var on := PackedFloat32Array()
		for r in 60:
			backs.append(0.6 * float(r + 1))
			on.append(back + 0.6 * float(r + 1))
		var his := own.points(from, backs)
		var theirs := road.points(lead, on)
		for r in 60:
			worst = maxf(worst, his[r].distance_to(theirs[r]))
			if r > 0:
				least = minf(least, theirs[r].distance_to(theirs[r - 1]))
	t.check(worst <= 0.1, "the road a member takes along is the ground the block's column would have gone over, past its oldest point too (%.3f apart at most)" % worst)
	t.check(least >= 0.4, "and no two rows stand on one place there (%.2f between two rows at least)" % least)


## A (M5): a plain squad with ranks that marches in column goes round a corner row by row, whoever made it a column: it holds, marches off, and turns.
static func _alone_in_column(t) -> void:
	var a := _lone(WarSquad.SIDE_HALCYON, 60)
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	var corner := MID + Vector2(14.0, 0.0)
	sq.order(WarSquad.Order.MARCH, corner)
	_go(s, [], 1.0)
	for k in 3000:
		if sq.lead().distance_to(corner) <= 0.06:
			break
		_go(s, [], DT)
		sq.rank_points_now()  # (where they stand is made when somebody asks, as somebody does at every look of a battle)
	var log := {}
	_watch(log, [sq])
	sq.order(WarSquad.Order.MARCH, corner + Vector2(0.0, 24.0))
	var march := sq.march_speed()
	_go(s, [], 16.0, func() -> void: _watch(log, [sq]))
	print("  alone: fastest %.2f (march %.2f), wrong %d of %d, backwards %d" % [log.rank, march, log.wrong_rank, log.walks_rank, log.back_rank])
	t.check(sq.shape() == WarFormation.Shape.COLUMN and sq.lead().y > corner.y + 8.0 and absf(sq.facing.angle_to(Vector2.DOWN)) < 0.05, "a squad alone in column marches round a corner")
	t.check(float(log.rank) <= march * 1.5 + 0.01, "none of its ranks goes faster than 1.5 times the march (%.2f of %.2f)" % [log.rank, march])
	t.check(int(log.walks_rank) > 1000 and int(log.wrong_rank) <= int(log.walks_rank) / 20, "and each goes the way he faces (%d of %d otherwise)" % [log.wrong_rank, log.walks_rank])
	_over(s)


## B: a block that comes in at 45 degrees forms its line out of the column. Every man walks from his place in the column to his place in the line facing his way, and nobody runs.
static func _forms_out_of_the_column(t) -> void:
	var road := Vector2(1.0, 1.0).normalized()
	var to := Vector2(4.0, 2.0)
	var a := _on_the_road(to - road * 6.0, road, to)
	var s: Dictionary = a[0]
	var b: WarBattalion = a[1]
	var squads: Array = b.members()
	for m in b.members():
		m.front_to = Vector2.RIGHT
	var foe: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(6)], to + Vector2(12.0, 0.0), 9)
	foe.passive = true
	foe.order(WarSquad.Order.HOLD, foe.lead())
	while b.arrangement() == WarBattalion.COLUMN and b.lead().distance_to(to) > 0.06:
		_go(s, [b], DT)
	var log := {}
	_watch(log, squads)
	var secs := 0.0
	b.order(WarSquad.Order.PRESS, to)
	var up_at := -1.0
	var turned_at := -1.0
	var towed := 0
	for m in b.members():
		m._turn_span = 5.0  # (as a turn before this one may have left it)
	while secs < 60.0 and (secs < 1.0 or not b._all_up() or int(_off_place(squads, 0.5)[1]) > 0):  # (a squad still coming up has its men in their places too: they go with him)
		_go(s, [b], DT)
		_watch(log, squads)
		secs += DT
		for m in b.members():
			for p in m.members():
				var go: Variant = m._turn_go.get(p.get_instance_id())
				var d := p.ground_pos.distance_to(m.slot_of(p)) if go != null else 0.0
				towed += 1 if secs < 1.0 and d >= WarSquad.TURN_NEAR and d < WarSquad.LOCK_REACH and m._turn_left <= m._turn_span + WarSquad.TURN_WAIT else 0
		if up_at < 0.0 and b._all_up():
			up_at = secs
		if turned_at < 0.0 and b.facing.is_equal_approx(Vector2.RIGHT):
			turned_at = secs
	print("  forms: %.1f s (its last squad up after %.1f, its front taken after %.1f), fastest rank %.2f (%.2f in a frame), more than 60 degrees off the facing drawn %d of %d (%.1f %%), backwards %d" % [secs, up_at, turned_at, log.pace_rank, log.rank, log.off_rank, log.walks_rank, 100.0 * int(log.off_rank) / maxi(int(log.walks_rank), 1), log.back_rank])
	t.check(b.arrangement() == WarBattalion.ABREAST and b.facing.is_equal_approx(Vector2.RIGHT) and secs < 60.0, "a block that comes in at 45 degrees forms its line to the front, everybody in his place after %.1f s (the worst %.2f off)" % [secs, _off_place(squads)[0]])
	t.check(int(log.walks_rank) > 1000 and int(log.off_rank) <= int(log.walks_rank) / 20, "each man goes the way he faces, within 60 degrees (%d of %d otherwise)" % [log.off_rank, log.walks_rank])
	t.check(float(log.pace_rank) <= WarRanks.TURN_RUN + 0.01, "and nobody goes faster than the men of a turn may (%.2f)" % log.pace_rank)
	t.check(towed == 0, "its fighters set out for their places by themselves: none is taken along in the first second (%d steps of one)" % towed)
	_over(s, [b])


## D: while its men are on their way a body takes another new front only when that lies 45 degrees off or more; a smaller change waits until they are in their places.
static func _new_front_on_the_way(t) -> void:
	for block in [true, false]:
		var a := _host() if block else _lone(WarSquad.SIDE_HALCYON)
		var s: Dictionary = a[0]
		var body: Variant = a[1]
		var blocks := [body] if block else []
		var squads: Array = body.members() if block else [body]
		var what := "a block" if block else "a squad"
		body.order(WarSquad.Order.PRESS, MID)
		for m: WarSquad in squads:
			m.front_to = Vector2.DOWN
		_go(s, blocks, 1.0)
		t.check(body.turning() and body.facing.is_equal_approx(Vector2.DOWN), "(%s is turning)" % what)
		var near := Vector2.DOWN.rotated(deg_to_rad(35.0))
		for m: WarSquad in squads:
			m.front_to = near
		var st := {"n": 0}
		var there := 0.0
		for k in 2400:
			if not body.facing.is_equal_approx(Vector2.DOWN):
				break
			var n := Vector2i.ZERO
			for m: WarSquad in squads:
				n += m.turn_count()
			there = float(n.x) / maxf(float(n.y), 1.0)
			_go(s, blocks, DT)
			st.n += 1
		t.check(int(st.n) > 60 and there >= WarSquad.TURN_HOME - 0.05, "%s keeps to the front its men walk to while another is 35 degrees off it (%d steps, %.2f of them there at the end)" % [what, st.n, there])
		t.check(body.turning() and body.facing.is_equal_approx(near), "%s takes that one when they are there" % what)
		for m: WarSquad in squads:
			m.front_to = near.rotated(deg_to_rad(50.0))
		_go(s, blocks, 2.0 * DT)
		t.check(body.facing.is_equal_approx(near.rotated(deg_to_rad(50.0))), "and one 50 degrees off at once")
		_over(s, blocks)


## The review of Task 2b, 2: two foes a quarter turn apart, by turns a little nearer, for 20 s. A body that stands at its place and is not in contact goes back to the front it left only when that has been wanted for TURN_BACK
## seconds without a break. By turns every second it does not turn to and fro; every five it does, so much later. A block, a squad with ranks, and one whose ranks have all fallen (it wheels, as such a body always did). It took
## 20 new fronts in 20 s. A block still takes half as many: when its squads look at different moments, some see the one and some the other, and it turns to the middle, which is no front it has left.
static func _between_two_foes(t) -> void:
	for what: String in ["a block", "a squad", "a squad without ranks"]:
		for every: float in [1.0, 5.0]:
			var a := _host() if what == "a block" else _lone(WarSquad.SIDE_HALCYON)
			var s: Dictionary = a[0]
			var body: Variant = a[1]
			var blocks := [body] if what == "a block" else []
			var squads: Array = body.members() if what == "a block" else [body]
			if what == "a squad without ranks":
				for i in (body as WarSquad).ranks.size():
					(body as WarSquad).ranks.kill(i)
			var foes: Array[Person] = []
			for k in 2:
				var foe: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(1)], MID + Vector2(11.0, 0.0), 8 + k)
				foe.passive = true
				foe.stationed = true
				foe.order(WarSquad.Order.HOLD, foe.lead())
				foes.append(foe.members()[0])
			var ways := [Vector2.RIGHT.rotated(PI / 4.0), Vector2.RIGHT.rotated(-PI / 4.0)]
			var st := {"t": 0.0, "fights": 0, "fronts": [], "from": body.facing, "face": body.facing, "at": [], "on": -1, "late": INF}
			body.order(WarSquad.Order.PRESS, MID)
			var near := func() -> void:
				var k := int(float(st.t) / every) % 2
				for j in 2:
					foes[j].ground_pos = MID + ways[j] * (8.5 if j == k else 11.0)
			near.call()
			_go(s, blocks, 20.0, func() -> void:
				st.t += DT
				near.call()
				st.fights += _blows(squads).x
				if absf((st.from as Vector2).angle_to(body.facing)) >= WarSquad.TURN_WALK and (st.face as Vector2).is_equal_approx(body.facing):  # (it faces another way than it last stood, and stands so)
					st.from = body.facing
					(st.fronts as Array).append(snappedf(float(st.t), 0.01))
				st.face = body.facing
				for j in 2:
					if int(st.on) != j and absf(body.facing.angle_to(ways[j])) < deg_to_rad(20.0):
						st.on = j
						(st.at as Array).append(snappedf(float(st.t), 0.01))
						if (st.at as Array).size() > 2:  # (from the third on he goes back to one he has left)
							st.late = minf(float(st.late), fmod(float(st.t), every)))
			var n: int = (st.fronts as Array).size()
			print("  between two foes (%s, by turns every %.0f s): new fronts at %s; to the one and the other at %s" % [what, every, st.fronts, st.at])
			t.check(int(st.fights) == 0 and (st.at as Array).size() >= 2, "(%s turns to the one and to the other)" % what)
			if every <= 1.0:
				var most := 10 if what == "a block" else 3
				t.check(n <= most, "%s between two foes who are the nearer by turns every second does not turn to and fro (%d new fronts in 20 s, at most %d)" % [what, n, most])
			else:
				t.check((st.at as Array).size() >= 3 and float(st.late) >= WarSquad.TURN_BACK - 0.01, "%s goes back to the first when he has been the nearer for %.1f s, not sooner (%.2f s; %d new fronts in 20 s)" % [what, WarSquad.TURN_BACK, st.late, n])
			_over(s, blocks)


## The same, the other way round: a body that comes to its place takes the front it is given there at once, though that is the one it left to march there. A squad of the line by its place in it, a block of Halcyon's by the
## place on our front it is given.
static func _comes_and_fronts(t) -> void:
	for what: String in ["a block", "a squad"]:
		var a := _host() if what == "a block" else _lone(WarSquad.SIDE_OURS)
		var s: Dictionary = a[0]
		var body: Variant = a[1]
		var blocks := [body] if what == "a block" else []
		var squads: Array = body.members() if what == "a block" else [body]
		var post := MID + Vector2(0.0, 5.0)
		body.order(WarSquad.Order.CHARGE, post)
		var st := {"way": 0.0, "at": -1.0, "t": 0.0}
		_go(s, blocks, 20.0, func() -> void:
			st.t += DT
			st.way = maxf(float(st.way), absf(body.facing.angle_to(Vector2.RIGHT)))
			if float(st.at) < 0.0 and (body.lead() as Vector2).distance_to(post) <= 0.1:
				st.at = st.t
				for m: WarSquad in squads:
					if what == "a block":
						m.front_to = Vector2.RIGHT
					else:
						m.face_to = Vector2.RIGHT
				body.order(WarSquad.Order.PRESS, post)
			elif float(st.at) >= 0.0 and not st.has("fronts") and absf(body.facing.angle_to(Vector2.RIGHT)) < 0.05:
				st.fronts = float(st.t) - float(st.at))
		t.check(float(st.at) > 0.0 and float(st.way) > deg_to_rad(80.0), "(%s marches to its place with its face the way it goes, %.0f degrees off)" % [what, rad_to_deg(st.way)])
		t.check(float(st.get("fronts", INF)) <= WarSquad.LOOK + 0.05, "%s that comes to its place takes its front there at once (after %.2f s)" % [what, st.get("fronts", INF)])
		_over(s, blocks)


## C: a squad whose fighters are all on the map walks its turn, though the last of its ranks are still beyond the edge. It does not wait for them at the half step: it has its hour on the road.
static func _ranks_beyond_the_edge(t) -> void:
	var a := _lone(WarSquad.SIDE_HALCYON)
	var s: Dictionary = a[0]
	var sq: WarSquad = a[1]
	sq.order(WarSquad.Order.PRESS, MID)
	_go(s, [], 0.5)
	var xs := []
	for at in sq.rank_points_now():
		xs.append(at.x)
	xs.sort()
	sq.ranks.veil_x = float(xs[xs.size() / 3])
	sq.ranks._bounds_stale = true
	_go(s, [], 0.5)
	t.check(sq.coming() and not sq.figures_coming(), "(some of its ranks are still beyond the edge)")
	sq.front_to = Vector2.DOWN
	_go(s, [], DT)
	t.check(not sq.turning() and sq.facing.is_equal_approx(Vector2.DOWN) and sq.ranks.loose_count() > 30, "a squad whose fighters are on the map walks its turn, and does not wait at the half step (%d ranks on their own feet)" % sq.ranks.loose_count())
	_over(s)


## E (M1, M3): a body whose place lies behind its front turns about and walks there, and faces front again when it stands. A step back it takes with its face to the front.
static func _place_behind_the_front(t) -> void:
	for block in [true, false]:
		var a := _host() if block else _lone(WarSquad.SIDE_HALCYON)
		var s: Dictionary = a[0]
		var body: Variant = a[1]
		var blocks := [body] if block else []
		var squads: Array = body.members() if block else [body]
		var what := "a block" if block else "a squad"
		var front := WarRankLayer.facing_index(body.facing)
		for m: WarSquad in squads:
			m.front_to = body.facing
		body.order(WarSquad.Order.PRESS, MID + Vector2(-4.0, 0.0))
		var log := {}
		_watch(log, squads)
		_go(s, blocks, 8.0, func() -> void: _watch(log, squads))
		t.check(body.lead().distance_to(MID + Vector2(-4.0, 0.0)) < 0.01 and int(log.walks_rank) > 500 and int(log.wrong_rank) <= int(log.walks_rank) / 20, "%s whose place is 4 units behind it turns about and walks there (%d of %d otherwise)" % [what, log.wrong_rank, log.walks_rank])
		var faces := true
		for m: WarSquad in squads:
			faces = faces and m.rank_layer.face_index() == front and m.facing.is_equal_approx(Vector2.RIGHT)
		t.check(faces, "%s: in its place it faces front" % what)
		body.order(WarSquad.Order.PRESS, MID + Vector2(-4.25, 0.0))
		var kept := [true]
		_go(s, blocks, 1.0, func() -> void:
			for m: WarSquad in squads:
				kept[0] = bool(kept[0]) and m.rank_layer.face_index() == front)
		t.check(kept[0] and body.lead().distance_to(MID + Vector2(-4.25, 0.0)) < 0.01, "%s: a step back it takes with its face to the front" % what)
		_over(s, blocks)


# --- The review of Task 2, once more --------------------------------------------

## (1) A fighter of a turn goes straight to his place. When a look finds that way shut by a fire he stands until his route begins: he takes no step more toward it.
static func _straight_way_shut(t) -> void:
	var a := _host()
	var s: Dictionary = a[0]
	var b: WarBattalion = a[1]
	b.order(WarSquad.Order.PRESS, MID)
	for m in b.members():
		m.front_to = Vector2.UP
	_go(s, [b], 1.0)
	var walker: Person = null
	var sq: WarSquad = null
	var far := 0.0
	for m in b.members():
		for p in m.members():
			var go: Variant = m._turn_go.get(p.get_instance_id())
			var d := p.ground_pos.distance_to(m.slot_of(p))
			if go != null and float(go.x) == WarSquad.GOES_STRAIGHT and d > far:
				far = d
				walker = p
				sq = m
	t.check(walker != null and far > 1.5, "(a fighter goes straight to his place, %.1f to go)" % far)
	if walker != null:
		var from := walker.ground_pos
		var fire := _open_hole(s, b, from.lerp(sq.slot_of(walker), 0.6), 0.5, &"fire")
		sq._look()  # (the look alone: his route has yet to be started)
		t.check(walker._path.is_empty() and sq.sends_waiting() > 0, "(his straight way is shut, and his route waits)")
		var near := walker.ground_pos.distance_to(fire.at)
		var least := near
		for k in 12:
			Person.frame_no += 1
			walker.frame(DT)
			least = minf(least, walker.ground_pos.distance_to(fire.at))
		t.check(least >= near - 0.02, "until it begins he goes no nearer to the fire (%.3f, %.3f before)" % [least, near])
		fire.free()
	_over(s, [b])


## (2) With a hole somewhere near the body a man of a turn who stands for a single step, his place coming toward him as fast as he goes, stays a man of the turn. One whose place lies in the hole is waited for no more when
## he should be there and goes to and fro at its edge.
static func _stands_a_step(t) -> void:
	var a := _host()
	var s: Dictionary = a[0]
	var b: WarBattalion = a[1]
	b.order(WarSquad.Order.PRESS, MID)
	for m in b.members():
		m.front_to = Vector2.DOWN
	_go(s, [b], 1.0)
	var r: WarRanks = b.members()[0].ranks
	var i := -1
	for k in r.size():
		if r._turns[k] == 1 and r.on_way[k] == 1 and (i < 0 or r.own[k].distance_to(r._was[k]) > r.own[i].distance_to(r._was[i])):
			i = k
	var place := r._was[i]
	var hole := _open_hole(s, b, place + Vector2(14.0, 0.0), 0.8)
	var near := r.hazards.near_box(Rect2(hole.at, Vector2.ZERO), 1.0)
	var pace := maxf(WarRanks.STEP_PACE * WarRanks.pace_of(i), r._needs[i])
	var at := r.own[i]
	r._was[i] = place + at.direction_to(place) * pace * DT
	r._step_loose(i, place, DT, near)
	t.check(near.size() == 1 and r.own[i].distance_to(at) < 0.001 and r.on_way[i] == 0, "(his place comes toward him as fast as he goes: he stands for the step, %.4f gone)" % r.own[i].distance_to(at))
	t.check(r._turns[i] == 1, "and is still a man of the turn")
	hole.at = place
	r.hazards.poll()
	near = r.hazards.near_box(Rect2(place, Vector2.ZERO), 1.0)
	r.own[i] = r.hazards.clear_of(place, r._margin(i), near)
	r._start[i] = r._now - r.turn_time - 0.1
	r._step_loose(i, place, DT, near)
	t.check(r._turns[i] == 0 and r.own[i].distance_to(place) < 2.5, "one whose place lies in a hole is waited for no more once he should be there (%.2f from its middle)" % r.own[i].distance_to(place))
	hole.free()
	_over(s, [b])


# --- The final review of the walked turn ----------------------------------------

## The final review, 1: a shield line turns a quarter round with foes before its new front, every man striking as ever. A man on his way picks his foe from where he stands, where his leash holds him. Picked round his place, a foe he
## could not reach yet ended his fight at every look and sent him back toward where he came onto the field. And struck on his way he strikes back.
static func _foes_before_the_new_front(t) -> void:
	var a := _host()
	var s: Dictionary = a[0]
	var b: WarBattalion = a[1]
	var squads: Array = b.members()
	_none_fall(squads)
	for m in b.members():
		m.hold_line = true
		for p in m.members():
			p.post = p.ground_pos - b.facing * 12.0  # (where he came onto the field: there a fight that ends sends him)
	b.order(WarSquad.Order.PRESS, MID)
	for m in b.members():
		m.front_to = Vector2.UP
	_go(s, [b], DT)
	var foe := _foes_before(s, 9, MID, Vector2.UP)
	for q in foe.members():
		q.hold_pace(Rig.PIN, 0.0)
	var walker: Person = null  # the man of the front row who is farthest from them all
	var sq: WarSquad = null
	var far := 0.0
	for m in b.members():
		for p in m.members():
			var near := _nearest_of(foe, p.ground_pos)
			if m.fight_row(p) == 0 and near > far:
				far = near
				walker = p
				sq = m
	var slot := sq.slot_of(walker)
	t.check(b.turning() and far > WarSquad.LEASH_FIGHT + walker.fight_reach + Person.LEASH_SLACK and _nearest_of(foe, slot) < WarSquad.LEASH_FIGHT + walker.fight_reach,
		"(the block is turning: a man of its front row has %.1f to go, a foe %.1f from his place, and none within %.1f of him)" % [walker.ground_pos.distance_to(slot), _nearest_of(foe, slot), far])
	var striker: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(1)], walker.ground_pos, 8)
	striker.passive = true
	striker.stationed = true
	var him := striker.members()[0]
	him.ground_pos = walker.ground_pos + slot.direction_to(walker.ground_pos) * 0.5
	him.health = 1.0e6
	him.fight(walker, 30.0, 0.5, Person.FightRule.TARGET_ONLY, 6.0)
	var spots := {}  # (the foes stand where they stand, however they are pushed: one who is driven back draws the man who fights him along)
	for q in foe.members():
		spots[q] = q.ground_pos
	spots[him] = him.ground_pos
	var place := {}  # (his place as the front was taken: it bends back in the press, which is not his doing)
	var least := {}
	var st := {"back": 0.0, "t": 0.0, "struck": INF, "answers": INF, "ends": 0}
	var fought := {}
	_go(s, [b], 8.0, func() -> void:
		st.t += DT
		for q: Person in spots:
			q.ground_pos = spots[q]
		for m in b.members():
			for p in m.members():
				var at := m.slot_of(p)
				if at == Vector2.INF:
					continue
				var id := p.get_instance_id()
				if not place.has(id):
					place[id] = at
				var d := p.ground_pos.distance_to(place[id])
				least[id] = minf(float(least.get(id, INF)), d)
				st.back = maxf(float(st.back), d - float(least[id]))
				var fights := p.mind == Person.Mind.FIGHT
				st.ends += 1 if bool(fought.get(id, false)) and not fights else 0
				fought[id] = fights
		if float(st.struck) == INF and walker.struck_by != null and walker.struck_by.get_ref() == him:
			st.struck = st.t
		if float(st.answers) == INF and him.struck_by != null and him.struck_by.get_ref() == walker:
			st.answers = st.t)
	print("  foes before the new front: farthest from his place again %.2f; struck after %.2f s, strikes back after %.2f; %d fights ended" % [st.back, st.struck, st.answers, st.ends])
	t.check(float(st.back) <= WarSquad.LEASH_FIGHT + 0.3, "nobody goes away from his place in the new front, but as far as his leash lets him go after a foe (%.2f at most)" % st.back)
	t.check(float(st.struck) < 2.0 and float(st.answers) <= float(st.struck) + 2.0, "a man who is struck on his way strikes back (struck after %.2f s, he strikes after %.2f)" % [st.struck, st.answers])
	him.die(&"test")
	for q in foe.members():
		q.die(&"test")
	_go(s, [b], 16.0)
	t.check(not b.turning() and _loose(squads) == 0 and int(_off_place(squads, 1.0)[1]) == 0, "the foes gone, everybody comes to his place (the worst %.2f off)" % _off_place(squads)[0])
	_over(s, [b])


static func _nearest_of(sq: WarSquad, at: Vector2) -> float:
	var near := INF
	for q in sq.members():
		near = minf(near, q.ground_pos.distance_to(at))
	return near


## The final review, 1: whom a man on his way sees beside him is the same however many foes are about (WarSquad._see_near leaves out the far ones before any man asks).
static func _met_among_many(t) -> void:
	for many: int in [0, 12]:
		var s := _open_world()
		var sq: WarSquad = Rig._squad(s, WarSquad.SIDE_HALCYON, [Rig._melee("H1", "crusader_footman", 27)], MID)
		sq.facing = Vector2.RIGHT
		_made_ready(sq, 40, s)
		_none_fall([sq])
		sq.hold_line = true
		sq.order(WarSquad.Order.HOLD, MID)
		_go(s, [], 1.0)
		sq.order(WarSquad.Order.PRESS, MID)
		sq.front_to = Vector2.UP
		_go(s, [], DT)
		var walker: Person = null  # the end man of the front row
		for p in sq.members():
			if sq.fight_row(p) == 0 and (walker == null or p.ground_pos.y > walker.ground_pos.y):
				walker = p
		var out := sq.slot_of(walker).direction_to(walker.ground_pos)
		var one: WarSquad = Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(1)], MID, 8)
		var squads: Array[WarSquad] = [one]
		if many > 0:
			squads.append(Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(many)], MID + Vector2(14.0, 0.0), 9))
		for f in squads:
			f.passive = true
			f.stationed = true
		var him := one.members()[0]
		him.ground_pos = walker.ground_pos + out * 1.7
		sq._look()
		t.check(sq.turning() and walker.mind == Person.Mind.FIGHT and walker.fight_target == him, "a man on his way, %.1f from his place, goes for a foe 1.7 from him, %d more on the field" % [walker.ground_pos.distance_to(sq.slot_of(walker)), many])
		_over(s)


## The final review, 2: the men of a wide block that turns round its end man are on their way, and none has strayed: nobody wears a straggler's ring for it, nor does a man of the ranks whom a power woke far from his place.
static func _no_rings_while_turning(t) -> void:
	var s := _open_world()
	var b: WarBattalion = Bat._block(s, WarSquad.SIDE_HALCYON, MID, 27, 3)
	var marks := WarMarks.new()
	for m in b.members():
		_made_ready(m, 18, s)
		marks.add_squad(m)
	b.order(WarSquad.Order.HOLD, MID)
	_go(s, [b], 1.0)
	marks._collect()
	var before := marks.ring_count()
	var lead0 := b.lead()
	b.order(WarSquad.Order.CHARGE, MID + Vector2(0.0, 40.0))
	_go(s, [b], DT)
	var went := lead0.distance_to(b.lead())
	t.check(b.turning() and absf(b.facing.angle_to(Vector2.DOWN)) < 0.01 and went > WarSquad.STRAGGLE, "(a block %.1f to a side turns a quarter round its end man: its lead is %.1f away at once)" % [_wing(b), went])
	var most := 0
	var strays := 0
	var far := 0.0
	var secs := 0.0
	while secs < 25.0 and _loose(b.members()) > 0:
		marks._collect()
		most = maxi(most, marks.ring_count())
		for m in b.members():
			for p in m.members():
				far = maxf(far, p.ground_pos.distance_to(m.lead()))
				strays += 1 if m.straggler(p) else 0
		_go(s, [b], DT)
		secs += DT
	print("  rings: %d before, %d at most in %.1f s of the turn, a man %.1f from his squad's lead at most" % [before, most, secs, far])
	t.check(far > WarSquad.STRAGGLE and most == before and strays == 0, "nobody wears a ring for it, up to %.1f from his squad's lead (%d rings before, %d at most; %d times a straggler)" % [far, before, most, strays])
	marks.free()
	_over(s, [b])
	var w := Powers.world()
	var sq := Powers.block(w, 20, 120)
	Powers.run_for(w, 1.0)
	marks = WarMarks.new()
	marks.add_squad(sq)
	marks._collect()
	before = marks.ring_count()
	sq.face_to = sq.facing.rotated(PI / 2.0)
	Powers.run_for(w, 0.6)
	var last := -1
	far = 0.0
	for k in sq.ranks.size():
		var d := sq.rank_world(k).distance_to(sq.lead() + WarSquad.in_world(sq.ranks.local[k], sq.facing))
		if sq.ranks.is_living(k) and sq.ranks._turns[k] == 1 and d > far:
			far = d
			last = k
	var p := (w.d as Powers.RigDirector).war_host.wake(sq, last, WarSquad.Wake.POWER)
	marks._collect()
	t.check(sq.turning() and p != null and far > WarSquad.STRAGGLE and marks.ring_count() == before and not sq.straggler(p), "nor does a rank who is woken %.1f from his place on his way there (%d rings, %d before)" % [far, marks.ring_count(), before])
	marks.free()
	Powers.done(w)


## The final review, 3: a rank who takes a fallen fighter's place while the squad turns stays a man of the turn: the squad waits for him, his leash is where he stands, and he answers a foe he meets on his way.
static func _steps_up_on_the_way(t) -> void:
	var s := Powers.world()
	var sq := Powers.block(s, 20, 60)
	Powers.run_for(s, 1.0)
	sq.face_to = sq.facing.rotated(PI / 2.0)
	Powers.run_for(s, 0.6)
	var r := sq.ranks
	var victim: Person = null  # the fighter whose place falls to the rank with the longest way
	var far := 0.0
	var was := {}
	for p in sq.members():
		was[p.get_instance_id()] = true
		if not sq._slot_of.has(p):
			continue
		var i := r.step_up_for(sq._tmpl[int(sq._slot_of[p])].x)
		var d := sq.rank_world(i).distance_to(sq.lead() + WarSquad.in_world(r.local[i], sq.facing)) if i >= 0 and r._turns[i] == 1 else 0.0
		if d > far:
			far = d
			victim = p
	t.check(sq.turning() and far > 2.5, "(a squad is turning, the front man of a file of its ranks has %.1f to go)" % far)
	if victim == null:
		Powers.done(s)
		return
	victim.die(&"test")
	var up: Person = null
	for k in 20:
		Powers.step(s)
		for p in sq.members():
			if not was.has(p.get_instance_id()) and sq.out_place(p) < 0:
				up = p
		if up != null:
			break
	t.check(up != null, "(the fighter before him falls: he steps up)")
	if up == null:
		Powers.done(s)
		return
	var left := up.ground_pos.distance_to(sq.slot_of(up))
	var n := sq.turn_count()
	var held: float = up.ground_pos.distance_to(up.leash.at) if not up.leash.is_empty() else INF
	t.check(left > 1.5 and sq._turn_go.has(up.get_instance_id()) and n.y - n.x > r.turning_count(), "he is a man of the turn, %.1f from his place (%d of %d not on their way, %d ranks on theirs)" % [left, n.x, n.y, r.turning_count()])
	t.check(held < 0.3, "and his leash is where he stands (%.2f from him)" % held)
	var foe := Powers.block(s, 1, 0, WarSquad.SIDE_OURS, up.ground_pos, WarUnits.F1)
	foe.passive = true
	var him := foe.members()[0]
	him.ground_pos = up.ground_pos + up.ground_pos.direction_to(sq.slot_of(up)) * 0.7
	him.health = 5000.0
	var met := up.ground_pos
	var st := {"fights": 0, "n": 0, "far": 0.0}
	Powers.run_for(s, 5.0, func() -> void:
		st.n += 1
		st.fights += 1 if up.mind == Person.Mind.FIGHT else 0
		st.far = maxf(float(st.far), up.ground_pos.distance_to(met)))
	t.check(int(st.fights) > int(st.n) * 3 / 4 and float(st.far) <= WarSquad.LEASH_FIGHT + 0.6, "he fights the foe he meets where he meets him (%d of %d steps, never more than %.2f away)" % [st.fights, st.n, st.far])
	him.die(&"test")
	Powers.run_for(s, 14.0)
	var off := _off_place([sq], 1.0)
	t.check(not sq.turning() and _loose([sq]) == 0 and int(off[1]) == 0, "the foe gone, he and the others come to their places (%d on their way, the worst %.2f off)" % [_loose([sq]), off[0]])
	Powers.done(s)


## The final review, 4: a rank who is killed on his way to a new front, or in a column on a bend of its road, lies the way he was drawn, not the way his squad faces.
static func _falls_as_he_is_drawn(t) -> void:
	for column in [false, true]:
		var a := _column(Vector2(-18.0, -20.0)) if column else _host()
		var s: Dictionary = a[0]
		var b: WarBattalion = a[1]
		var sq: WarSquad = b.members()[0]
		if column:
			b.order(WarSquad.Order.MARCH, Vector2(-18.0, -8.0))
			Bat._run(s, [b], 5.0)
		else:
			b.order(WarSquad.Order.PRESS, MID)
			for m in b.members():
				m.front_to = Vector2.LEFT
			_go(s, [b], 1.0)
		var d := CrusadeDirector.new()
		d.crowd = s.crowd
		d.phase = CrusadeDirector.Phase.WON  # (nobody counts the fallen here)
		var rem: Remains = (s.crowd as Crowd).remains
		rem.enabled = true
		var n := 0
		var own := 0
		var wrong := 0
		for i in range(0, sq.ranks.size(), 3):
			if not sq.ranks.is_living(i):
				continue
			sq.rank_world(i)  # (where they all are now, as the blow will ask)
			var drawn := sq.rank_layer.face_of(i)
			d.hurt_rank(sq, i, 99.0, &"frenzy")
			n += 1
			own += 0 if drawn == WarRankLayer.facing_index(sq.facing) else 1
			wrong += 0 if rem._list.size() > 0 and rem._list[rem._list.size() - 1].facing == drawn else 1
		t.check(n > 12 and own > 4 and rem._list.size() == n and wrong == 0, "a rank who falls %s lies as he was drawn (%d of %d otherwise, %d of them drawn another way than the squad faces)" % ["in a column on a bend" if column else "on his way to a new front", wrong, n, own])
		if column:
			(a[3] as WarRankLayer).free()
			b.dissolve()
			Rig._done(s)
		else:
			_over(s, [b])


## MA-14: a body that charges is a fight. Once it is in contact on its way to a new front its fighters are led by their places again and go on with it past the foes they met; one that presses turns on, and who has met a foe fights
## him where he stands.
static func _charges_on_in_contact(t) -> void:
	for block: bool in [true, false]:
		for charges: bool in [true, false]:
			var a := _host() if block else _lone(WarSquad.SIDE_HALCYON)
			var s: Dictionary = a[0]
			var body: Variant = a[1]
			var blocks := [body] if block else []
			var squads: Array = body.members() if block else [body]
			var what := ("a block" if block else "a squad") + (" that charges" if charges else " that presses")
			_none_fall(squads)
			body.order(WarSquad.Order.CHARGE if charges else WarSquad.Order.PRESS, MID + Vector2.DOWN * 14.0)
			for m: WarSquad in squads:
				m.hold_line = true  # (its men are on a leash, as those of every shield line are)
				m.front_to = Vector2.DOWN
			_go(s, blocks, DT)
			var began: bool = body.turning() and not body.clash.on
			var foe := _foes_before(s, 14 if block else 6, MID, Vector2.RIGHT)  # (beside the men where they stand, before the front they leave)
			var spots := {}
			for q in foe.members():
				q.hold_pace(Rig.PIN, 0.0)
				spots[q] = q.ground_pos
			var st := {"t": 0.0, "met": INF, "at": Vector2.INF, "turns": 0, "on_way": 0, "n": 0}
			var start := {}
			for m: WarSquad in squads:
				for p in m.members():
					start[p] = p.ground_pos
			_go(s, blocks, 10.0, func() -> void:
				st.t += DT
				for q: Person in spots:
					q.ground_pos = spots[q]
				if roundi(float(st.t) / DT) % 60 == 0:
					var f := 0
					var off := 0.0
					var way := 0.0
					var least := INF
					var k := 0
					for m: WarSquad in squads:
						for p in m.members():
							f += 1 if p.mind == Person.Mind.FIGHT else 0
							off += p.ground_pos.distance_to(m.slot_of(p))
							way += (p.ground_pos - (start[p] as Vector2)).y
							least = minf(least, p.ground_pos.distance_to(start[p]))
							k += 1
					print("CHG %s %.0f s: fight %d, off %.2f in the mean, %.2f on in the mean, the least %.2f from where he stood, lead %.2f on, turning %s" % [what, st.t, f, off / k, way / k, least, (body.lead() - MID).y, body.turning()])
				if float(st.met) == INF and body.clash.on:
					st.met = st.t
					st.at = body.lead()
				elif float(st.met) < INF and float(st.t) < float(st.met) + 1.0:
					st.n += 1
					st.turns += 1 if body.turning() else 0
					for m: WarSquad in squads:
						st.on_way += m._turn_go.size())
			var left := 0  # fighters whom the body has left behind
			var men := 0
			for m: WarSquad in squads:
				for p in m.members():
					men += 1
					left += 1 if p.ground_pos.distance_to(m.slot_of(p)) > WarSquad.LEASH_FIGHT + p.fight_reach + 0.3 else 0
			print("  contact on the way (%s): met after %.2f s, %d of %d steps of the next second turning, %.1f men on their way in a step; 6 s: the lead %.1f on, %d of %d fighters left behind (the worst %.2f off)" % [what, st.met, st.turns, st.n, float(st.on_way) / maxi(int(st.n), 1), body.lead().distance_to(st.at), left, men, _off_place(squads)[0]])
			t.check(began and float(st.met) < 3.0, "(%s is on its way to a new front, and in contact after %.2f s)" % [what, st.met])
			if charges:
				t.check(int(st.turns) == 0 and int(st.on_way) == 0, "in contact %s is on its way no more: its fighters are led by their places (%d steps, %d men)" % [what, st.turns, st.on_way])
				t.check(left == 0, "and they go on with it (%d of %d left behind)" % [left, men])
			else:
				t.check(int(st.turns) == int(st.n) and int(st.on_way) > 0, "in contact %s goes on with its turn (%d of %d steps, %d men)" % [what, st.turns, st.n, st.on_way])
			_over(s, blocks)
