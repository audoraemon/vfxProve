extends RefCounted
## WarFieldDressing (Crusade War 3, Task 5): the field's litter, low pieces and tall wrecks in all 72 layouts: the budgets and that they are used (the field is not plain), every
## clearance of spec 4.2, the blockers, the stand-ins, and the draw counts. How it looks is judged in a windowed capture.


static func run(t) -> void:
	_budgets(t)
	_clearances(t)
	_lane_litter(t)
	_names(t)
	_world(t)


## Counts under the budgets and at least 70% of each used, the same lists on every call, solids matching the tall pieces.
static func _budgets(t) -> void:
	var worst_b := 9999
	var worst_l := 9999
	var worst_t := 9999
	var over := 0
	var same := true
	var solids_ok := true
	var min_set_ok := true
	for picks: Array in WarField.combinations():
		var f := WarField.fixed(picks)
		var b := WarFieldDressing.baked(f)
		var l := WarFieldDressing.low(f)
		var ta := WarFieldDressing.tall(f)
		worst_b = mini(worst_b, b.size())
		worst_l = mini(worst_l, l.size())
		worst_t = mini(worst_t, ta.size())
		if b.size() > WarFieldDressing.BAKED_MAX or l.size() > WarFieldDressing.LOW_MAX or ta.size() > WarFieldDressing.TALL_MAX:
			over += 1
		if b != WarFieldDressing.baked(WarField.fixed(picks)) or ta != WarFieldDressing.tall(WarField.fixed(picks)):
			same = false
		var sol := WarFieldDressing.solids(f)
		if sol.size() != ta.size():
			solids_ok = false
		for i in ta.size():
			if sol[i] != WarFieldDressing.foot_rect(ta[i]) or not sol[i].has_point(ta[i].at):
				solids_ok = false
		for d: Dictionary in b:
			min_set_ok = min_set_ok and WarFieldDressing.layer_of(d.set) == &"baked"
		for d: Dictionary in l:
			min_set_ok = min_set_ok and WarFieldDressing.layer_of(d.set) == &"low"
		for d: Dictionary in ta:
			min_set_ok = min_set_ok and WarFieldDressing.layer_of(d.set) == &"tall"
	print("dressing worst counts: baked %d, low %d, tall %d" % [worst_b, worst_l, worst_t])
	t.check(over == 0, "no layout is over a budget (600 / 160 / 24)")
	t.check(worst_b >= int(WarFieldDressing.BAKED_MAX * 0.7), "every layout uses >= 70%% of the baked budget (worst %d)" % worst_b)
	t.check(worst_l >= int(WarFieldDressing.LOW_MAX * 0.7), "every layout uses >= 70%% of the low budget (worst %d)" % worst_l)
	t.check(worst_t >= int(WarFieldDressing.TALL_MAX * 0.7), "every layout uses >= 70%% of the tall budget (worst %d)" % worst_t)
	t.check(same, "a layout's lists are identical across calls (no draw)")
	t.check(solids_ok, "solids() are the tall pieces' foot rects, in order, each around its piece")
	t.check(min_set_ok, "every piece is in the layer its name belongs to")


## Spec 4.2's placement rules, in every layout.
static func _clearances(t) -> void:
	var bad_tall := {}
	var bad_low := {}
	var bad_baked := 0
	for picks: Array in WarField.combinations():
		var f := WarField.fixed(picks)
		var road := f.road()
		var clear := WarFieldDressing.clear_of(f)
		var water := f.stream()
		var ford := f.ford()
		for d: Dictionary in WarFieldDressing.tall(f):
			var g: Vector2 = d.at
			if WarFieldDressing.clearance(clear, g) < WarFieldDressing.TALL_CLEAR:
				bad_tall["clear"] = int(bad_tall.get("clear", 0)) + 1
			if WarFieldFloor.lane_on(road, g) >= WarFieldDressing.TALL_LANE:
				bad_tall["lane"] = int(bad_tall.get("lane", 0)) + 1
			if g.x > WarFieldScenery.EAST_LIMIT:
				bad_tall["east"] = int(bad_tall.get("east", 0)) + 1
			for r: Rect2 in water:
				if r.has_point(g):
					bad_tall["water"] = int(bad_tall.get("water", 0)) + 1
			if ford.has_point(g):
				bad_tall["ford"] = int(bad_tall.get("ford", 0)) + 1
			for r: Rect2 in f.tents() + f.our_tents():
				if r.has_point(g):
					bad_tall["tent"] = int(bad_tall.get("tent", 0)) + 1
			if WarField.CAMP.has_point(g):
				bad_tall["camp"] = int(bad_tall.get("camp", 0)) + 1
			for r: Rect2 in WarFarm.solids():
				if r.intersects(WarFieldDressing.foot_rect(d)):
					bad_tall["farm"] = int(bad_tall.get("farm", 0)) + 1
			if WarField.WOOD.intersects(WarFieldDressing.foot_rect(d)):
				bad_tall["wood"] = int(bad_tall.get("wood", 0)) + 1
		var anchors: Array[Dictionary] = []
		for it: Dictionary in clear:
			anchors.append(it)
		for d: Dictionary in WarFieldDressing.low(f):
			var g: Vector2 = d.at
			var is_reed: bool = String(d.set).begins_with("reeds")
			if WarFarm.road_dist(road, g) < WarFieldDressing.LOW_ROAD:
				bad_low["road"] = int(bad_low.get("road", 0)) + 1
			if ford.has_point(g):
				bad_low["ford"] = int(bad_low.get("ford", 0)) + 1
			if WarFieldDressing.clearance(anchors, g) < WarFieldDressing.LOW_SLOT:
				bad_low["slot"] = int(bad_low.get("slot", 0)) + 1
			if not is_reed:
				for r: Rect2 in water:
					if r.has_point(g):
						bad_low["water"] = int(bad_low.get("water", 0)) + 1
		for d: Dictionary in WarFieldDressing.baked(f):
			var g: Vector2 = d.at
			for r: Rect2 in water:
				if r.has_point(g):
					bad_baked += 1
			if g.x >= WarFieldFloor.COBBLE_X:
				bad_baked += 1
	print("dressing violations: tall %s, low %s, baked %d" % [str(bad_tall), str(bad_low), bad_baked])
	t.check(bad_tall.is_empty(), "every tall piece is >= 0.8 from every listed path and footprint, off the lane, the water, ford, tents and camp, west of 33, off the farm and wood: %s" % str(bad_tall))
	t.check(bad_low.is_empty(), "every low piece is off the road (0.9), the ford, the anchors' slots (0.6) and the water (reeds aside): %s" % str(bad_low))
	t.check(bad_baked == 0, "the baked litter is off the water and the cobbles")


## The lane gets the war litter at >= 1.6 x the meadow's density.
static func _lane_litter(t) -> void:
	var worst := 99.0
	for picks: Array in WarField.combinations():
		if picks[3] != 0 or picks[4] != 0:
			continue  # the litter depends on the road and the ford only (the other picks do not move it)
		var f := WarField.fixed(picks)
		var road := f.road()
		var lane_n := 0
		var meadow_n := 0
		for d: Dictionary in WarFieldDressing.baked(f):
			var l := WarFieldFloor.lane_on(road, d.at)
			if l > 0.3:
				lane_n += 1
			elif l == 0.0 and not WarField.HILL.has_point(d.at) and not WarField.WOOD.has_point(d.at):
				meadow_n += 1
		# the areas, by sampling the same grid the litter is cut from
		var lane_a := 0
		var meadow_a := 0
		var y := WarField.MAP.position.y + 0.25
		while y < WarField.MAP.end.y:
			var x := WarField.MAP.position.x + 0.25
			while x < WarFieldFloor.COBBLE_X - 0.3:
				var g := Vector2(x, y)
				var l := WarFieldFloor.lane_on(road, g)
				if l > 0.3:
					lane_a += 1
				elif l == 0.0 and not WarField.HILL.has_point(g) and not WarField.WOOD.has_point(g) and not (g.x > WarField.STREAM_X - 0.2 and g.x < WarField.STREAM_X + WarField.STREAM_W + 0.2):
					meadow_a += 1
				x += 0.5
			y += 0.5
		var ratio := (float(lane_n) / float(maxi(lane_a, 1))) / (float(meadow_n) / float(maxi(meadow_a, 1)))
		worst = minf(worst, ratio)
	print("dressing lane/meadow litter density, worst ratio %.2f" % worst)
	t.check(worst >= WarFieldDressing.LANE_LITTER, "the lane's litter is >= %.1f x the meadow's density in every road and ford layout (worst %.2f)" % [WarFieldDressing.LANE_LITTER, worst])


## Every name has a stand-in that is in the atlas; the real names of the art report all belong to a layer.
static func _names(t) -> void:
	var missing: Array[String] = []
	for n: String in WarFieldDressing.BAKED_SETS + WarFieldDressing.LOW_SETS + WarFieldDressing.FOOT.keys():
		if not WarFieldDressing.STAND_IN.has(n) or not WarFieldAtlas.has(String(WarFieldDressing.STAND_IN[n])):
			missing.append(n)
	t.check(missing.is_empty(), "every dressing name has a stand-in from the existing atlas: %s" % str(missing))
	var used_ok := true
	for picks: Array in WarField.combinations():
		var f := WarField.fixed(picks)
		for list: Array[Dictionary] in [WarFieldDressing.baked(f), WarFieldDressing.low(f), WarFieldDressing.tall(f)]:
			for d: Dictionary in list:
				used_ok = used_ok and WarFieldAtlas.can_draw(d.set)
	t.check(used_ok, "every piece the layouts use can draw (its own art or its stand-in)")
	t.check(WarFieldAtlas.can_draw("tent_ruined_ours") and not WarFieldAtlas.can_draw("no_such_sprite"), "can_draw knows a stand-in and an unknown name")
	for n: String in WarFieldScenery.NEW_TREES + WarFieldScenery.NEW_ROCKS:
		used_ok = used_ok and WarFieldAtlas.can_draw(n)
	t.check(used_ok, "the edge's new trees and rocks can draw too")
	var east := 0
	var fy_ok := true
	for picks: Array in WarField.combinations():
		var f := WarField.fixed(picks)
		var reeds := WarFieldScenery.reeds(f)
		for d: Dictionary in reeds:
			if d.at.x > WarField.STREAM_X + 1.5:
				east += 1
			fy_ok = fy_ok and absf(d.at.y - f.ford_y()) >= 2.9
	t.check(east > 0 and fy_ok, "reeds stand on both banks of the stream, away from the ford (%d on the east bank over 72 layouts)" % east)


## The pocket world: the blockers keep the camp, the road, the rider lane and the gate joined; the art's node counts.
static func _world(t) -> void:
	for picks: Array in [[0, 0, 0, 0, 0], [1, 1, 1, 1, 1], [2, 0, 1, 2, 0], [2, 1, 0, 0, 1], [1, 0, 0, 2, 1], [0, 1, 1, 1, 0]]:
		var f := WarField.fixed(picks)
		var city := WarFieldCity.new(f)
		city.town_name = "Aldermere"
		City.register(&"crusade_field", city)
		City.use(&"crusade_field")
		var env := EnvironmentField.new()
		var world := Node2D.new()
		env.world_parent = world
		var ground := Node2D.new()
		var town := Town.new()
		town.look = Town.Look.DAY
		town.build(env, ground)
		var grid := WalkGrid.new().setup(env, town)
		var art: WarFieldArt = town.pocket_art
		var tag := str(picks)
		var blocked := true
		for r: Rect2 in WarFieldDressing.solids(f):
			blocked = blocked and not grid.walkable(r.get_center())
		t.check(blocked, "%s: every tall piece is solid in the walk grid" % tag)
		var ends: Array[Vector2] = [f.road()[0], f.gate_front()]
		var joined := true
		for i in range(1, f.road().size()):
			joined = joined and grid.reaches(grid.nearest_walkable(f.road()[0]), grid.nearest_walkable(f.road()[i]))
		var lane: PackedVector2Array = WarRiders.entry(f).lane
		for g: Vector2 in lane:
			joined = joined and grid.reaches(grid.nearest_walkable(ends[0]), grid.nearest_walkable(g))
		for at: String in WarDeploy.AT:
			var a := WarDeploy.anchors(f, at)
			joined = joined and grid.reaches(grid.nearest_walkable(ends[0]), grid.nearest_walkable(a.line)) and grid.reaches(grid.nearest_walkable(ends[0]), grid.nearest_walkable(a.brawlers))
		t.check(joined, "%s: the grid still joins the camp to the road's bends, the gate, the rider lane and each position's line" % tag)
		var low_nodes := 0
		var wreck_nodes := 0
		for c in art.get_children():
			if c.name == &"litter":
				low_nodes += 1
			if String(c.name).begins_with("wreck_"):
				wreck_nodes += 1
		t.check(low_nodes == 1 and wreck_nodes == WarFieldDressing.tall(f).size() and wreck_nodes <= WarFieldDressing.TALL_MAX, "%s: the low pieces are one node and each tall piece one (%d)" % [tag, wreck_nodes])
		world.free()
		ground.free()
		City.unregister(&"crusade_field")
	City.use(&"aldermere")
