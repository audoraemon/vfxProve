extends RefCounted
## The Great Host's rank store and layer (Crusade War 4, Task A1): the depth slots behind a front, the ranks' places in a line (four facings) and in a column on the road, the store's queries against brute force,
## the sprite rects a rank draws against a Person's own, and the layer's draw count and record rate. Headless; the sprite and layer checks draw in the tree for a few frames.

const Rig := preload("res://tests/test_war_squad.gd")
const Dir := preload("res://tests/test_crusade_director.gd")


static func run(t) -> void:
	_depth(t)
	_line_places(t)
	_queries(t)
	await _sprites(t)
	await _layer(t)
	_column(t)


## `depth_slots` continue the files of the front, behind it, with the front's gaps, and never stand on a front slot.
static func _depth(t) -> void:
	var ok_count := true
	var ok_files := true
	var ok_behind := true
	var ok_unique := true
	var ok_gap := true
	for unit: String in WarFormation.STYLES.keys():
		for shape in [WarFormation.Shape.LINE, WarFormation.Shape.COLUMN, WarFormation.Shape.WEDGE]:
			for block in [false, true]:
				for n in [0, 1, 5, 10, 11, 23]:
					var front := WarFormation.slots(unit, shape, n, block)
					var extra := 17
					var depth := WarFormation.depth_slots(unit, shape, n, extra, block)
					ok_count = ok_count and depth.size() == extra
					var files := WarFormation.depth_files(unit, shape, n, extra)
					var front_max := -1.0
					for v in front:
						front_max = maxf(front_max, v.y)
					var seen := {}
					for v in front:
						seen[Vector2i((v * 100.0).round())] = true
					var gy := float(WarFormation.BLOCK_GAP_Y if block else float(WarFormation.style(unit).gap_y) * (1.1 if shape == WarFormation.Shape.COLUMN else 1.0))
					for j in extra:
						var v := depth[j]
						ok_behind = ok_behind and v.y > front_max + 0.0001
						ok_unique = ok_unique and not seen.has(Vector2i((v * 100.0).round()))
						seen[Vector2i((v * 100.0).round())] = true
						if j >= files:
							ok_gap = ok_gap and is_equal_approx(v.y - depth[j - files].y, gy) and is_equal_approx(v.x, depth[j - files].x)  # the file continues straight back
						if n >= files and shape != WarFormation.Shape.WEDGE and j < files:
							ok_files = ok_files and is_equal_approx(v.x, front[j % files].x)  # file j % files is the file of front slot j % files
	t.check(ok_count, "depth_slots gives exactly `extra` slots for every style, shape and block")
	t.check(ok_files, "the first row of ranks stands in the files of the front's first rank (file j % files)")
	t.check(ok_behind, "every rank stands behind the front's last row")
	t.check(ok_unique, "no rank stands on a front slot or on another rank")
	t.check(ok_gap, "row after row the files go straight back by the front template's gap")
	var wedge := WarFormation.depth_slots("H4", WarFormation.Shape.WEDGE, 11, 12, false)
	var width := WarFormation.depth_files("H4", WarFormation.Shape.WEDGE, 11, 12)
	var last_row := PackedFloat32Array()
	for v in WarFormation.slots("H4", WarFormation.Shape.WEDGE, 11):
		if v.y > 0.0 and is_equal_approx(v.y, WarFormation.slots("H4", WarFormation.Shape.WEDGE, 11)[10].y):
			last_row.append(v.x)
	t.check(width == 5 and wedge.size() == 12 and is_equal_approx(wedge[0].y, 5.0 * float(WarFormation.style("H4").gap_y)), "the wedge's back rows are as wide as its last row (5 files; the first back row is row 5)")
	t.check(WarFormation.depth_slots("H1", WarFormation.Shape.LINE, 10, 0, false).is_empty(), "no extra, no slots")


## A rank's world point in a standing line is the lead plus the depth slot rotated to the facing, for four facings.
static func _line_places(t) -> void:
	var s := Rig._world()
	var at := Vector2(-20.0, -20.0)
	var sq := Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(10)], at)
	var r := WarRanks.new()
	r.setup("F1", WarSquad.SIDE_OURS, "militia_spear", sq.started(), 14, 1, 2.0)
	var layer := WarRankLayer.new()
	layer.setup(sq, r, "militia_spear", Color.WHITE)
	sq.attach_ranks(r, layer)
	var depth := WarFormation.depth_slots("F1", WarFormation.Shape.LINE, 10, 14, false)
	var worst := 0.0
	for face in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		sq.snap(at, face)
		var across := Vector2(-face.y, face.x)
		for i in 14:
			worst = maxf(worst, sq.rank_world(i).distance_to(at + across * depth[i].x - face * depth[i].y))
	t.check(worst < 0.001, "in a line the ranks stand where the depth slots say, for four facings (worst %.4f)" % worst)
	t.check(r.files == WarFormation.depth_files("F1", WarFormation.Shape.LINE, 10, 14) and r.row_of(0) == 0 and r.file_of(r.files) == 0 and r.row_of(r.files) == 1, "a rank's file and row follow its slot")
	t.check(sq.alive_count() == 24 and sq.front_count() == 10 and sq.ranks.count_alive() == 14, "alive_count is the fighters and the ranks (%d)" % sq.alive_count())
	t.check(sq.ranks_bounds().size.x > 0.5 and sq.ranks_bounds().size.y > 0.5, "the ranks' bounds hold them")
	layer.free()
	Rig._done(s)


## The store's queries against brute force over 500 positions from a fixed seed.
static func _queries(t) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	var r := WarRanks.new()
	r.setup("H1", WarSquad.SIDE_HALCYON, "crusader_footman", 0, 500, 5, 2.0)
	var offs: Array[Vector2] = []
	for i in 500:
		offs.append(Vector2(rng.randf_range(-20.0, 20.0), rng.randf_range(0.0, 30.0)))
	r.set_locals(offs, PackedFloat32Array())
	var lead := Vector2(3.0, -4.0)
	var face := Vector2(0.6, 0.8)
	r.set_frame(lead, face)
	for i in range(0, 500, 7):
		r.kill(i)
	var across := Vector2(-face.y, face.x)
	var pts := PackedVector2Array()
	for i in 500:
		pts.append(lead + across * offs[i].x - face * offs[i].y)
	t.check(r.count_alive() == 500 - 72, "the living count follows the dead (%d)" % r.count_alive())
	var rect_ok := true
	var radius_ok := true
	var near_ok := true
	for k in 12:
		var rect := Rect2(Vector2(rng.randf_range(-30.0, 20.0), rng.randf_range(-40.0, 10.0)), Vector2(rng.randf_range(2.0, 25.0), rng.randf_range(2.0, 25.0)))
		var want := PackedInt32Array()
		for i in 500:
			if i % 7 != 0 and rect.has_point(pts[i]):
				want.append(i)
		rect_ok = rect_ok and r.in_rect(rect) == want
		var c := Vector2(rng.randf_range(-30.0, 30.0), rng.randf_range(-40.0, 20.0))
		var rad := rng.randf_range(0.5, 12.0)
		var want_r := PackedInt32Array()
		var best := -1
		var best_d := INF
		for i in 500:
			if i % 7 == 0:
				continue
			var d := pts[i].distance_to(c)
			if d <= rad:
				want_r.append(i)
			if d <= 6.0 and d < best_d:
				best_d = d
				best = i
		radius_ok = radius_ok and r.in_radius(c, rad) == want_r
		near_ok = near_ok and r.nearest(c, 6.0) == best
	t.check(rect_ok, "in_rect equals brute force")
	t.check(radius_ok, "in_radius equals brute force")
	t.check(near_ok, "nearest equals brute force (the lower index on a tie)")
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i in 500:
		if i % 7 != 0:
			lo = Vector2(minf(lo.x, pts[i].x), minf(lo.y, pts[i].y))
			hi = Vector2(maxf(hi.x, pts[i].x), maxf(hi.y, pts[i].y))
	var b := r.bounds()
	t.check(b.position.distance_to(lo) < 0.001 and (b.position + b.size).distance_to(hi) < 0.001, "bounds is the AABB of the living")
	r.set_frame(lead + Vector2(5.0, 0.0), face)
	t.check(r.bounds().position.distance_to(lo + Vector2(5.0, 0.0)) < 0.001, "bounds follows the lead without a recompute of the locals")
	t.check(r.front_of_file(0) >= 0 and r.row_of(r.front_of_file(0)) == r.row_of(r.front_of_file(0)) and r.file_of(r.front_of_file(3)) == 3, "front_of_file finds a living rank of the file")
	var empty := WarRanks.new()
	empty.setup("H1", 1, "crusader_footman", 0, 0, 3, 2.0)
	t.check(empty.in_radius(Vector2.ZERO, 5.0).is_empty() and empty.nearest(Vector2.ZERO, 5.0) == -1 and empty.bounds().size == Vector2.ZERO and empty.front_of_file(0) == -1, "an empty store answers nothing")


## Every design of the roster, idle and walking, four facings: the rects a rank draws are the Person's.
static func _sprites(t) -> void:
	var designs := {}
	for u: String in WarUnits.TABLE:
		designs[WarUnits.design(u)] = true
	var p := Person.new()
	p.soldier = true
	t.root.add_child(p)
	p.set_process(false)  # (a figure that steps himself would move the pose between the draw and the read)
	p.mind = Person.Mind.HOLD
	p.pace = 0.0
	var seen := {}
	var checked := 0
	var bad := PackedStringArray()
	for design: String in designs:
		p.design_wanted = design
		for walking in [false, true]:
			for face in 4:
				p.walk_anim_until = 1.0e9 if walking else 0.0  # (the walk clip shown, not a step taken: his own stride would be reset)
				p._facing = 1 if face == PeopleArt.Facing.SE or face == PeopleArt.Facing.NE else -1
				p._back = face == PeopleArt.Facing.NE or face == PeopleArt.Facing.NW
				p._anim = 0.37 * float(face + 1)
				p.queue_redraw()
				await t.process_frame
				var pose := p._sprite_pose()
				var anim := PeopleArt.ANIMS.find(pose[0])
				var src := Person.sprite_src(PeopleArt.design_named(design, true), anim, int(pose[1]), int(pose[2]))
				var dst := Person.sprite_dst(PeopleArt.design_named(design, true), Vector2.ZERO)
				checked += 1
				seen["%d.%d" % [anim, int(pose[1])]] = true
				if p.drawn_src != src or p.drawn_dst != dst:
					bad.append("%s walk=%s face=%d: pose %s anim %d, person %s %s, rank %s %s" % [design, str(walking), face, str(pose), anim, str(p.drawn_src), str(p.drawn_dst), str(src), str(dst)])
	p.free()
	t.check(designs.size() == 14, "the roster wears 14 distinct designs (%d)" % designs.size())
	t.check(seen.size() == 8, "the pose set saw idle and walk in all four facings (%s)" % str(seen.keys()))
	t.check(bad.is_empty() and checked == 14 * 8, "sprite_src and sprite_dst equal a Person's drawn_src and drawn_dst for every design, walk and idle, four facings (%d checked, %d bad: %s)" % [checked, bad.size(), "; ".join(bad.slice(0, 2))])


## A standing block's layer: records at most once in four frames, draws one command for every living rank, white.
static func _layer(t) -> void:
	var s := Rig._world()
	var at := Vector2(-20.0, -20.0)
	var sq := Rig._squad(s, WarSquad.SIDE_OURS, [Rig._spear(10)], at)
	var r := WarRanks.new()
	r.setup("F1", WarSquad.SIDE_OURS, "militia_spear", sq.started(), 30, 1, 2.0)
	var layer := WarRankLayer.new()
	layer.setup(sq, r, "militia_spear", Color(0.9, 0.8, 0.3))
	(s.world as Node2D).add_child(layer)
	t.root.add_child(s.world)
	sq.attach_ranks(r, layer)
	sq.order(WarSquad.Order.HOLD, at)
	var frames := 120
	var prev_records := layer.records
	var prev_tick := -100
	var min_gap := 1 << 30
	for f in frames:
		layer.tick(1.0 / 60.0)
		await t.process_frame
		if layer.records != prev_records:
			min_gap = mini(min_gap, layer.last_record_tick - prev_tick)
			prev_tick = layer.last_record_tick
			prev_records = layer.records
	t.check(layer.records >= 2, "a standing block's layer records (%d records in %d frames)" % [layer.records, frames])
	t.check(min_gap >= 4, "a standing layer records at most once every four frames (the closest two records are %d frames apart)" % min_gap)
	t.check(layer.drawn_last == r.count_alive() and layer.drawn_last == 30, "it draws exactly one command for every living rank (%d)" % layer.drawn_last)
	t.check(layer.tint == Color(0.9, 0.8, 0.3) and layer.material == WarPalette.material(), "the layer keeps the squad tint it was given and draws under the shared palette material")
	r.kill(3)
	r.kill(17)
	layer.mark_dirty()
	for f in 8:
		layer.tick(1.0 / 60.0)
		await t.process_frame
	t.check(layer.drawn_last == 28, "after two ranks fall it draws 28 (%d)" % layer.drawn_last)
	t.root.remove_child(s.world)
	layer.free()
	Rig._done(s)


## A block marching down the road: every rank row's centre is on the block's trail and the rows keep their gap.
static func _column(t) -> void:
	var s := Dir._world(1, [0, 0, 0, 0, 0])
	var d: CrusadeDirector = s.d
	Dir._run(s, 20.0)
	var rows_checked := 0
	var off_trail := 0.0
	var gap_err := 0.0
	var blocks_in_column := 0
	var fallen_in := 0
	for b in d.battalions:
		if b.members().is_empty() or b.arrangement() != WarBattalion.COLUMN:
			continue
		blocks_in_column += 1
		for m in b.members():
			if m.ranks == null or m.ranks.size() == 0:
				continue
			var side := b._side_of(m)  # (a member still falling in goes beside the trail and eases onto it: his ranks with him, all by the same)
			fallen_in += 1 if side == Vector2.ZERO else 0
			var rows := {}
			for i in m.ranks.size():
				var key := roundi(m.ranks.local[i].y * 1000.0)
				if not rows.has(key):
					rows[key] = []
				(rows[key] as Array).append(i)
			var keys := rows.keys()
			keys.sort()
			var last_centre := Vector2.INF
			var last_y := 0.0
			for key: int in keys:
				var sum := Vector2.ZERO
				for i: int in rows[key]:
					sum += m.rank_world(i)
				var centre := sum / float((rows[key] as Array).size())
				off_trail = maxf(off_trail, _trail_distance(b, centre - side))
				var y := float(key) / 1000.0
				if last_centre != Vector2.INF:
					gap_err = maxf(gap_err, absf(centre.distance_to(last_centre) - (y - last_y)))
				last_centre = centre
				last_y = y
				rows_checked += 1
	t.check(blocks_in_column > 0 and rows_checked > 20, "after 20 s on the road the blocks march in column with ranks (%d blocks, %d rows)" % [blocks_in_column, rows_checked])
	t.check(off_trail < 0.3, "every rank row's centre is within 0.3 of the trail (worst %.3f)" % off_trail)
	t.check(fallen_in > 0, "some of the members have fallen in on the trail itself (%d)" % fallen_in)
	t.check(gap_err < 0.1, "the rows keep their gap within 0.1 (worst %.3f)" % gap_err)
	Dir._done(s)


## How far `at` is from the block's trail polyline (lead, then the trail back).
static func _trail_distance(b: WarBattalion, at: Vector2) -> float:
	var best := INF
	var prev := b.lead()
	for i in WarBattalion.TRAIL_POINTS:
		var q: Vector2 = b._trail[posmod(b._trail_head - i, WarBattalion.TRAIL_POINTS)]
		var seg := q - prev
		var len2 := seg.length_squared()
		var k := clampf((at - prev).dot(seg) / len2, 0.0, 1.0) if len2 > 0.000001 else 0.0
		best = minf(best, at.distance_to(prev + seg * k))
		prev = q
	return best
