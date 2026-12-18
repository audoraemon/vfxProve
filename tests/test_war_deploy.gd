extends RefCounted
## WarDeploy (Crusade War 2 Task 3): the positions' anchors in all 72 layouts (every anchor and every figure slot of our blocks off the water, the
## wood, the tents, the wall and the farm), the GATE invariant (today's numbers to the last bit), the works' spots, the prices and the clamp, and
## the panel's words (verbs only).

const CLEAR := 0.2
const BEND_CLEAR := 0.6


static func run(t) -> void:
	_gate_numbers(t)
	_valid_price(t)
	_words(t)
	_layouts(t)


## The musters whose blocks stand on the field: small, Aldermere's, the Capital's, and the biggest.
static func _musters() -> Array:
	return [CrusadeMuster.make("aldermere", 40, 0), CrusadeMuster.make("aldermere", 198, 0), CrusadeMuster.make("capital", 250, 10),
		CrusadeMuster.make("capital", 250, 16)]


## Where each of our squads' figures stand at `at`: Array of Vector2 (the LINE slots at the squad's anchor, facing the line's way).
static func _figures(m: CrusadeMuster, a: Dictionary) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var entries := m.squads(CrusadeMuster.OURS_SIDE)
	var totals := {}
	for e in entries:
		totals[e.role] = int(totals.get(e.role, 0)) + 1
	var ks := {}
	var f: Vector2 = a.facing
	var across := Vector2(-f.y, f.x)
	for e in entries:
		var role := String(e.role)
		var k := int(ks.get(role, 0))
		ks[role] = k + 1
		var at: Vector2
		match role:
			"line": at = WarDeploy.place(a, "line", k, int(totals[role]))
			"shoot": at = WarDeploy.place(a, "archers", k, int(totals[role]))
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
			"gate": at = a.veterans
			_: at = a.prophet
		var n := int(e.count)
		for s in WarFormation.slots(String(e.unit), WarFormation.Shape.LINE, n):
			out.append(at + across * s.x - f * s.y)
	return out


static func _gate_numbers(t) -> void:
	var f := WarField.fixed([0, 0, 0, 0, 0])
	var a := WarDeploy.anchors(f, "gate")
	var ok: bool = a.line == Vector2(31.0, 0.0) and a.facing == Vector2(-1.0, 0.0) and a.veterans == Vector2(31.0 - WarDeploy.VET_FRONT, 0.0) \
		and a.prophet == Vector2(34.0, 0.0) and a.line_span == 9.0
	for total in range(1, 5):
		for k in total:
			ok = ok and WarDeploy.place(a, "line", k, total) == Vector2(31.0, lerpf(-9.0, 9.0, (float(k) + 0.5) / float(total))) \
				and WarDeploy.place(a, "archers", k, total) == Vector2(31.0 + 1.5, lerpf(-8.0, 8.0, (float(k) + 0.5) / float(total))) \
				and WarDeploy.place(a, "brawlers", k, total) == Vector2(31.0 + 2.5, lerpf(-7.0, 7.0, (float(k) + 0.5) / float(total)))
	t.check(ok, "GATE's anchors are today's numbers exactly (LINE_X 31, +1.5, +2.5, +3; the veterans a rank gap before the line, CW3-9)")
	var h: bool = true
	for lane in 6:
		h = h and WarDeploy.host_target(f, "gate", lane) == Vector2(31.0 - 3.5, lerpf(-9.0, 9.0, (float(lane) + 0.5) / 6.0))
	t.check(h, "GATE's host marches to today's lane points (front less 3.5)")
	t.check(WarDeploy.perks("gate").is_empty() and WarDeploy.perks("nowhere").is_empty(), "the gate has no perk")
	t.check(not WarDeploy.perks("ford").is_empty() and not WarDeploy.perks("hill").is_empty(), "the ford and the hill have perks")


static func _valid_price(t) -> void:
	t.check(WarDeploy.AT == ["gate", "ford", "hill"] and WarDeploy.DEFAULT == {"at": "gate", "works": {}}, "AT and DEFAULT")
	t.check(WarDeploy.valid({}) == WarDeploy.DEFAULT, "an empty dictionary is the default")
	var v := WarDeploy.valid({"at": "moon", "works": {"stakes": 5, "oil": 9, "barricade": -1, "moat": 3}, "junk": 1})
	t.check(v == {"at": "gate", "works": {"stakes": 1, "oil": 2}}, "unknown position gate, counts clamped to most, unknown keys dropped (%s)" % str(v))
	t.check(WarDeploy.valid({"at": "hill", "works": "x"}) == {"at": "hill", "works": {}}, "a non-dictionary works is none")
	t.check(WarDeploy.valid({"at": "ford", "works": {"stakes": "a", "oil": 1.0}}) == {"at": "ford", "works": {"oil": 1}}, "a non-number count is zero")
	t.check(WarDeploy.price(WarDeploy.DEFAULT) == 0, "no works cost nothing")
	t.check(WarDeploy.price({"at": "ford", "works": {"stakes": 1, "oil": 2, "barricade": 1}}) == 10 + 16 + 20, "all four works cost 46")
	t.check(WarDeploy.price({"at": "gate", "works": {"oil": 7}}) == 16, "the price is of the clamped deploy")


static func _words(t) -> void:
	var clean := true
	var filled := true
	for at: String in WarDeploy.AT:
		var w := WarDeploy.words(at)
		for key in ["name", "gives", "costs"]:
			filled = filled and String(w.get(key, "")) != ""
			clean = clean and MissionVerbs.named_in(String(w.get(key, ""))).is_empty()
	for k: String in WarDeploy.WORKS:
		var w := WarDeploy.work_words(k)
		filled = filled and String(w.get("name", "")) != "" and String(w.get("gives", "")) != ""
		clean = clean and MissionVerbs.named_in(String(w.get("gives", ""))).is_empty()
	t.check(filled, "every position and work has words")
	t.check(clean, "the words name no power")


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
	var bad_ford := 0
	var bad_hill := 0
	var bad_face := 0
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
		for at: String in WarDeploy.AT:
			var a := WarDeploy.anchors(field, at)
			for key in ["line", "archers", "brawlers", "prophet", "veterans"]:
				if not _off(a[key], blockers, CLEAR) or field.ford().grow(CLEAR).has_point(a[key]):
					bad_anchor += 1
					first = first if first != "" else "anchor %s %s at %s picks %s" % [at, key, str(a[key]), str(picks)]
			for end in 2:
				for depth in 1:  # (a muster's brawlers are one squad at most: two halves, one at each end)
					var fp := WarDeploy.flank_post(a, end, depth)
					if not _off(fp, blockers, CLEAR) or field.ford().grow(CLEAR).has_point(fp) or not WarField.MAP.has_point(fp):
						bad_anchor += 1
						first = first if first != "" else "flank post %s end %d depth %d at %s picks %s" % [at, end, depth, str(fp), str(picks)]
			if at == "ford" and not (is_equal_approx(a.line.y, field.ford_y()) and a.facing == Vector2(-1.0, 0.0) \
					and is_equal_approx(a.line.x, WarField.STREAM_X + WarField.STREAM_W + WarDeploy.FORD_LINE)):
				bad_face += 1
			if at == "hill" and not WarField.HILL.has_point(a.archers):
				bad_hill += 1
			for m: CrusadeMuster in musters:
				for p in _figures(m, a):
					if not _off(p, blockers, CLEAR) or field.ford().grow(CLEAR).has_point(p) or not WarField.MAP.has_point(p):
						bad_slot += 1
						first = first if first != "" else "slot %s %s picks %s" % [at, str(p), str(picks)]
					for b in bends:
						if p.distance_to(b) < BEND_CLEAR:
							bad_bend += 1
			# the archers' figures on the hill stand inside it
			if at == "hill":
				var m2: CrusadeMuster = musters[2]
				var entries := m2.squads(CrusadeMuster.OURS_SIDE)
				var shoots := 0
				for e in entries:
					shoots += 1 if e.role == "shoot" else 0
				var k := 0
				for e in entries:
					if e.role != "shoot":
						continue
					var at_p := WarDeploy.place(a, "archers", k, shoots)
					k += 1
					for s in WarFormation.slots(String(e.unit), WarFormation.Shape.LINE, int(e.count)):
						var f: Vector2 = a.facing
						if not WarField.HILL.has_point(at_p + Vector2(-f.y, f.x) * s.x - f * s.y):
							bad_hill += 1
			var w := WarDeploy.work_spots(field, at)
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
					first = first if first != "" else "oil %s %s picks %s" % [at, str(p), str(picks)]
	t.check(n_layouts == 72, "72 layouts walked (%d)" % n_layouts)
	t.check(bad_anchor == 0, "every anchor off the water, wood, tents, wall and farm in all 72 x 3 (%d bad; %s)" % [bad_anchor, first])
	t.check(bad_slot == 0, "every figure slot of our blocks off the blockers and the ford, on the map (%d bad; %s)" % [bad_slot, first])
	t.check(bad_bend == 0, "no figure slot on a road bend (%d)" % bad_bend)
	t.check(bad_face == 0, "the ford's line faces west at ford_y on the east bank (%d)" % bad_face)
	t.check(bad_hill == 0, "the hill's archers (anchor and every figure) stand inside HILL (%d)" % bad_hill)
	t.check(bad_stakes == 0, "stakes lie before the line, on the map, off the blockers and the ford (%d)" % bad_stakes)
	t.check(bad_barricade == 0, "every barricade crosses the road, 5 long, off the blockers (%d)" % bad_barricade)
	t.check(bad_oil == 0, "two oil spots on an engine road or the dock, off the blockers (%d; %s)" % [bad_oil, first])
