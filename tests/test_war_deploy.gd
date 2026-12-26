extends RefCounted
## WarDeploy (Crusade War 2 Task 3; The Battle Line Task 2): our one stand before the gate in all 72 layouts (every anchor and every figure slot of our blocks off the water, the
## wood, the tents, the wall and the farm), the gate's numbers, the works' spots and the clamp.

const CLEAR := 0.2
const BEND_CLEAR := 0.6


static func run(t) -> void:
	_gate_numbers(t)
	_valid(t)
	_layouts(t)


## The musters whose blocks stand on the field: small, Aldermere's, the Capital's, and the biggest.
static func _musters() -> Array:
	return [CrusadeMuster.make("aldermere", 40, 0), CrusadeMuster.make("aldermere", 198, 0), CrusadeMuster.make("capital", 250, 10),
		CrusadeMuster.make("capital", 250, 16)]


## Where each of our squads' men stand: Array of Vector2 (the companies' whole grids at their homes, the others' LINE slots at their anchors, facing the line's way).
static func _figures(m: CrusadeMuster, a: Dictionary) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var entries := m.squads(CrusadeMuster.OURS_SIDE)
	var f: Vector2 = a.facing
	var across := Vector2(-f.y, f.x)
	for c in m.line_companies():
		var home: Vector2 = a.line + WarDeploy.side_of(f) * float(c.y)
		for s in WarFormation.wide_slots(int(c.spears) + int(c.vets), int(c.files)):
			out.append(home + across * s.x - f * s.y)
	for e in entries:
		var role := String(e.role)
		var at: Vector2
		match role:
			"line", "gate": continue  # (above: the companies)
			"shoot": continue  # CW3-16: the archers stand on the wall walk, not on a row of the position
			"charge":
				# CW3-10: the flank guard, two halves behind the line's two ends
				var n_all := int(e.count)
				var halves: Array[int] = []
				halves.append(n_all - n_all / 2 if n_all >= 4 else n_all)
				if n_all >= 4:
					halves.append(n_all / 2)
				var end := 0
				for half in halves:
					for s in WarFormation.slots(String(e.unit), WarFormation.Shape.LINE, half):
						out.append(WarDeploy.flank_post(a, end, 0) + across * s.x - f * s.y)
					end += 1
				continue
			_: at = a.prophet
		var n := int(e.count)
		for s in WarFormation.slots(String(e.unit), WarFormation.Shape.LINE, n):
			out.append(at + across * s.x - f * s.y)
	return out


static func _gate_numbers(t) -> void:
	var f := WarField.fixed([0, 0, 0, 0, 0])
	var a := WarDeploy.anchors(f)
	var ok: bool = a.line == Vector2(28.0, 0.0) and a.facing == Vector2(-1.0, 0.0) and a.veterans == a.line and a.prophet == Vector2(31.0, 0.0) and a.line_span == 9.0
	ok = ok and a.reserve == [Vector2(31.0, 3.5), Vector2(31.0, -3.5)]
	t.check(ok, "the gate's anchors: the line at (28, 0) facing the camp, the veterans' row the front row, the reserve's posts left then right, the Prophet behind")
	var keys: Array = a.keys()
	keys.sort()
	t.check(keys == ["archers", "archers_span", "facing", "line", "line_span", "prophet", "reserve", "veterans"], "no position key and no brawlers' row (%s)" % str(keys))
	t.check(WarDeploy.flank_post(a, 0) == Vector2(31.0, -3.5) and WarDeploy.flank_post(a, 1) == Vector2(31.0, 3.5) and WarDeploy.flank_post(a, 1, 1).x > 31.0, "the flank guard's halves stand at the reserve's posts")
	t.check(a.archers == Vector2(WarWallWalk.FRONT_X, 0.0) and is_equal_approx(float(a.archers_span), WarWallWalk.Y_LAST), "the archers' anchor is the wall walk's middle (CW3-16)")
	var h: bool = true
	for lane in 6:
		h = h and WarDeploy.host_target(f, lane) == Vector2(28.0 - 3.5, lerpf(-9.0, 9.0, (float(lane) + 0.5) / 6.0))
	t.check(h, "Halcyon's host marches to the front less 3.5")
	var w := WarDeploy.work_spots(f)
	var st: PackedVector2Array = w.stakes
	t.check(is_equal_approx(st[0].x, 23.0) and is_equal_approx(st[1].x, 23.0), "the stakes stand at x 23.0 (%s)" % str(st))
	t.check(is_equal_approx((w.oil[0] as Vector2).x, 20.5) and w.oil[1] == WarDeploy.DOCK_POT, "the road's oil at x 20.5, the other pot at the dock (%s)" % str(w.oil))
	var bar: PackedVector2Array = w.barricade
	t.check(is_equal_approx((bar[0].x + bar[1].x) * 0.5, 14.0), "the barricade where it was (%s)" % str(bar))
	var gp := WarDeploy.perks()
	t.check(gp.size() == 2 and gp.wall_reach == 5.0 and gp.wall_cover == WarDeploy.WALL_COVER, "the wall's two perks only (reach 5.0, cover 0.6)")
	t.check(WarDeploy.FLANK_SHOT == [Vector2(31.5, -12.8), Vector2(31.5, 12.8)], "the crossbows' flank stands")


static func _valid(t) -> void:
	t.check(WarDeploy.DEFAULT == {"works": {}}, "DEFAULT")
	t.check(WarDeploy.valid({}) == WarDeploy.DEFAULT, "an empty dictionary is the default")
	var v := WarDeploy.valid({"at": "hill", "works": {"stakes": 5, "oil": 9, "barricade": -1, "moat": 3}, "junk": 1})
	t.check(v == {"works": {"stakes": 1, "oil": 2}}, "an old position is dropped, counts clamped to most, unknown keys dropped (%s)" % str(v))
	t.check(WarDeploy.valid({"works": "x"}) == {"works": {}}, "a non-dictionary works is none")
	t.check(WarDeploy.valid({"works": {"stakes": "a", "oil": 1.0}}) == {"works": {"oil": 1}}, "a non-number count is zero")


static func _off(p: Vector2, blockers: Array[Rect2], clear: float) -> bool:
	for r in blockers:
		if r.grow(clear).has_point(p):
			return false
	return true


static func _layouts(t) -> void:
	var musters := _musters()
	var bad_anchor := 0
	var bad_slot := 0
	var bad_bend := 0
	var bad_stakes := 0
	var bad_barricade := 0
	var bad_oil := 0
	var first := ""
	var n_layouts := 0
	for picks in WarField.combinations():
		n_layouts += 1
		var field := WarField.fixed(picks)
		var blockers := WarFieldCity.new(field).blockers()
		var bends: Array[Vector2] = []
		for p: Vector2 in WarField.ROADS[picks[0]]:
			bends.append(p)
		var road := field.road()
		var a := WarDeploy.anchors(field)
		for point: Vector2 in [a.line, a.prophet, a.veterans, a.reserve[0], a.reserve[1]]:
			if not _off(point, blockers, CLEAR) or field.ford().grow(CLEAR).has_point(point):
				bad_anchor += 1
				first = first if first != "" else "anchor %s picks %s" % [str(point), str(picks)]
		for m: CrusadeMuster in musters:
			for p in _figures(m, a):
				if not _off(p, blockers, CLEAR) or field.ford().grow(CLEAR).has_point(p) or not WarField.MAP.has_point(p):
					bad_slot += 1
					first = first if first != "" else "slot %s picks %s" % [str(p), str(picks)]
				for b in bends:
					if p.distance_to(b) < BEND_CLEAR:
						bad_bend += 1
		var w := WarDeploy.work_spots(field)
		var st: PackedVector2Array = w.stakes
		var centre := (st[0] + st[1]) * 0.5
		if not ((centre - a.line).dot(a.facing) > 0.0 and (st[0] - a.line).dot(a.facing) > 0.0 and (st[1] - a.line).dot(a.facing) > 0.0):
			bad_stakes += 1
		for end in st:
			if not WarField.MAP.has_point(end) or not _off(end, blockers, 0.0) or field.ford().has_point(end):
				bad_stakes += 1
		var bc: PackedVector2Array = w.barricade
		var crosses := false
		for i in range(1, road.size()):
			if Geometry2D.segment_intersects_segment(bc[0], bc[1], road[i - 1], road[i]) != null:
				crosses = true
		if not crosses or bc[0].distance_to(bc[1]) < WarDeploy.BARRICADE_LEN - 0.01 or not _off(bc[0], blockers, 0.0) or not _off(bc[1], blockers, 0.0):
			bad_barricade += 1
		var oil: Array = w.oil
		if oil.size() != 2:
			bad_oil += 1
		for p: Vector2 in oil:
			var best := p.distance_to(WarDeploy.DOCK_POT)
			for i in range(1, road.size()):
				best = minf(best, Geometry2D.get_closest_point_to_segment(p, road[i - 1], road[i]).distance_to(p))
			if best > 0.05 or not _off(p, blockers, 0.0):
				bad_oil += 1
				first = first if first != "" else "oil %s picks %s" % [str(p), str(picks)]
	t.check(n_layouts == 72, "72 layouts walked (%d)" % n_layouts)
	t.check(bad_anchor == 0, "every anchor off the water, wood, tents, wall and farm in all 72 (%d bad; %s)" % [bad_anchor, first])
	t.check(bad_slot == 0, "every figure slot of our squads off the blockers and the ford, on the map (%d bad; %s)" % [bad_slot, first])
	t.check(bad_bend == 0, "no figure slot on a road bend (%d)" % bad_bend)
	t.check(bad_stakes == 0, "stakes lie before the line, on the map, off the blockers and the ford (%d)" % bad_stakes)
	t.check(bad_barricade == 0, "every barricade crosses the road, 5 long, off the blockers (%d)" % bad_barricade)
	t.check(bad_oil == 0, "two oil spots on an engine road or the dock, off the blockers (%d; %s)" % [bad_oil, first])
