extends RefCounted
## Which ground lies where on the War Field: the zone map's ids in all 72 layouts, and the wear of the battle lane. Painting itself is looked at in
## photographs (a headless run paints nothing).


static func run(t) -> void:
	_map(t)
	_lane_cache(t)
	var fl := _floor([0, 0, 0, 0, 0])
	fl._ready()
	t.check(not fl.baked(), "a headless run paints nothing")
	fl.free()


static func _floor(picks: Array) -> WarFieldFloor:
	var f := WarField.fixed(picks)
	return WarFieldFloor.new().setup(f, WarFieldArt.fires(f))


static func _id(img: Image, g: Vector2) -> int:
	var a := WarFieldFloor.area()
	var i := clampi(floori((g.x - a.position.x) / WarFieldFloor.CELL), 0, img.get_width() - 1)
	var j := clampi(floori((g.y - a.position.y) / WarFieldFloor.CELL), 0, img.get_height() - 1)
	return roundi(img.get_pixel(i, j).r * 255.0)


## All 72 layouts: the map's size, its determinism and every terrain the plan names.
static func _map(t) -> void:
	var combos := WarField.combinations()
	var bad_size := 0
	var bad_water := 0
	var bad_ford := 0
	var bad_road := 0
	var bad_hill := 0
	var bad_wood := 0
	var bad_cobble := 0
	var bad_ids := 0
	var bad_still := 0
	var seen := {}
	var worst_ms := 0.0
	var first: Image
	for k in combos.size():
		var fl := _floor(combos[k])
		var t0 := Time.get_ticks_usec()
		var img := fl.zone_map()
		worst_ms = maxf(worst_ms, float(Time.get_ticks_usec() - t0) / 1000.0)
		if k == 0:
			first = img
		var a := WarFieldFloor.area()
		if img.get_width() != roundi(a.size.x / WarFieldFloor.CELL) or img.get_height() != roundi(a.size.y / WarFieldFloor.CELL) \
				or img.get_format() != Image.FORMAT_RGB8:
			bad_size += 1
			continue
		for r: Rect2 in fl.field.stream():
			for p in [r.get_center(), r.position + Vector2(0.4, 0.4), r.end - Vector2(0.4, 0.4)]:
				if _id(img, p) != WarFieldTerrain.T_WATER:
					bad_water += 1
		if _id(img, fl.field.ford().get_center()) != WarFieldTerrain.T_FORD:
			bad_ford += 1
		# Road cells: along the polyline away from the stream, the ford, the cobbles and the gate's front.
		var road := fl.field.road()
		for i in road.size() - 1:
			for s in [0.2, 0.5, 0.8]:
				var p := road[i].lerp(road[i + 1], s)
				if p.x < WarField.STREAM_X - 0.5 and p.x > -28.0 or p.x > WarField.STREAM_X + WarField.STREAM_W + 0.5 and p.x < WarFieldFloor.WALL_X - 1.0:
					if _id(img, p) != WarFieldTerrain.T_ROAD:
						bad_road += 1
		if _id(img, WarField.HILL.get_center()) != WarFieldTerrain.T_HILL:
			bad_hill += 1
		if _id(img, WarField.WOOD.get_center()) != WarFieldTerrain.T_FOREST:
			bad_wood += 1
		for p: Vector2 in [Vector2(37.0, 0.0), Vector2(46.0, 0.0), WarWallWalk.RESERVE, Vector2(40.0, 13.4), Vector2(44.6, -17.0)]:
			if _id(img, p) != WarTown.ground(p) or WarTown.ground(p) == 0:
				bad_cobble += 1
		# Every id in the map is one the swatch table names (or the cobbles).
		var data := img.get_data()
		for o in range(0, data.size(), 3):
			var id := data[o]
			seen[id] = true
			if id < 1 or id > WarFieldTerrain.T_COBBLE and (id < WarFieldTerrain.T_SQUARE or id > WarFieldTerrain.T_LAWN):
				bad_ids += 1
		if k % 24 == 0 and fl.zone_map().get_data() != data:
			bad_still += 1
	t.check(bad_size == 0, "the zone map is one RGB8 texel per cell over area() in all 72 layouts (%d off)" % bad_size)
	t.check(bad_water == 0, "every stream cell is T_WATER in all 72 layouts (%d off)" % bad_water)
	t.check(bad_ford == 0, "the ford is T_FORD (%d off)" % bad_ford)
	t.check(bad_road == 0, "road cells (0.85 from the polyline) are T_ROAD (%d off)" % bad_road)
	t.check(bad_hill == 0, "the hill is T_HILL (%d off)" % bad_hill)
	t.check(bad_wood == 0, "the wood is T_FOREST (%d off)" % bad_wood)
	t.check(bad_cobble == 0, "behind the wall lies the town's ground (%d off)" % bad_cobble)
	t.check(bad_ids == 0, "no id but the field's and the town's (%d)" % bad_ids)
	t.check(bad_still == 0, "a layout's zone map is the same on a second call (%d differ)" % bad_still)
	for id in [WarFieldTerrain.T_MEADOW, WarFieldTerrain.T_TRAMPLED, WarFieldTerrain.T_FOREST, WarFieldTerrain.T_BANK, WarFieldTerrain.T_WATER,
			WarFieldTerrain.T_FORD, WarFieldTerrain.T_ROAD, WarFieldTerrain.T_HILL, WarFieldTerrain.T_WHEAT, WarFieldTerrain.T_PLOW,
			WarFieldTerrain.T_STUBBLE, WarFieldTerrain.T_BURNT, WarFieldTerrain.T_CAMP, WarFieldTerrain.T_COBBLE, WarFieldTerrain.T_SQUARE, WarFieldTerrain.T_PLOT, WarFieldTerrain.T_LAWN]:
		t.check(seen.has(id), "terrain id %d appears somewhere in the 72 maps" % id)
	t.check(first != null and worst_ms < 2500.0, "the zone map is cheap enough (worst %.0f ms)" % worst_ms)
	print("zone_map worst %.0f ms over 72 layouts" % worst_ms)


## The per-column lane the map uses is lane() itself (the wear byte).
static func _lane_cache(t) -> void:
	var fl := _floor([1, 0, 0, 0, 0])
	var img := fl.zone_map()
	var a := WarFieldFloor.area()
	var off := 0
	var checked := 0
	for k in 1500:
		var i := (k * 37) % img.get_width()
		var j := (k * 91) % img.get_height()
		var c := a.position + Vector2((float(i) + 0.5) * WarFieldFloor.CELL, (float(j) + 0.5) * WarFieldFloor.CELL)
		# Only where the shader reads it: the meadow and the trodden earth (the stream, the road and the forest ring never use the wear).
		var ground := roundi(img.get_pixel(i, j).r * 255.0)
		if ground != WarFieldTerrain.T_MEADOW and ground != WarFieldTerrain.T_TRAMPLED:
			continue
		checked += 1
		var want := roundi(fl.lane(c) * 255.0)
		var got := roundi(img.get_pixel(i, j).g * 255.0)
		if absi(want - got) > 1:
			off += 1
	t.check(checked > 400 and off == 0, "the zone map's wear is lane() (%d of %d meadow cells differ)" % [off, checked])
