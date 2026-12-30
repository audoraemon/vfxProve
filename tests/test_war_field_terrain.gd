extends RefCounted
## The War Field's textured ground (Crusade War 3, Task 4): the zone map's ids in all 72 layouts, the texture files and their fallbacks, the
## terrain's night tone, and the water overlay (two quads, one mesh). Drawing itself is looked at in a windowed capture (headless bakes nothing).

const DIR_NONE := "res://tests/_no_such_terrain_dir/"
const DIR_PARTIAL := "user://test_terrain_partial/"


static func run(t) -> void:
	WarFieldTerrain.reload()
	_files(t)
	_map(t)
	_lane_cache(t)
	_fallbacks(t)
	_tones(t)
	_water(t)
	_headless(t)
	WarFieldTerrain.use_folder(WarFieldTerrain.DIR)


static func _floor(picks: Array) -> WarFieldFloor:
	var f := WarField.fixed(picks)
	return WarFieldFloor.new().setup(f, WarFieldArt.fires(f))


static func _id(img: Image, g: Vector2) -> int:
	var a := WarFieldFloor.area()
	var i := clampi(floori((g.x - a.position.x) / WarFieldFloor.CELL), 0, img.get_width() - 1)
	var j := clampi(floori((g.y - a.position.y) / WarFieldFloor.CELL), 0, img.get_height() - 1)
	return roundi(img.get_pixel(i, j).r * 255.0)


## The committed files (placeholders or finished art): every terrain has one, each a power of two, and the atlas holds them all.
static func _files(t) -> void:
	t.check(WarFieldTerrain.ready(), "the terrain files load")
	t.check(WarFieldTerrain.finished().size() == WarFieldTerrain.NAMES.size(), "every terrain has a finished file (%d)" % WarFieldTerrain.finished().size())
	t.check(WarFieldTerrain.rejected.is_empty(), "no file is refused: %s" % str(WarFieldTerrain.rejected))
	var inside := true
	var pot := true
	var atlas := WarFieldTerrain.image()
	for id: int in WarFieldTerrain.NAMES:
		var r := WarFieldTerrain.rect(id)
		if r.position.x < 0 or r.position.y < 0 or r.end.x > atlas.get_width() or r.end.y > atlas.get_height():
			inside = false
		if not WarFieldTerrain._pot(int(r.size.x)) or not WarFieldTerrain._pot(int(r.size.y)) or r.size.x < 256 or r.size.y < 128:
			pot = false
	t.check(inside, "every swatch lies inside the atlas")
	t.check(pot, "every swatch is a power of two, at least 256 x 128")
	t.check(WarFieldTerrain.rect(WarFieldTerrain.T_COBBLE) == WarFieldTerrain.rect(WarFieldTerrain.T_MEADOW), "the cobbles share the meadow's rect (their paving is stroked)")
	t.check(WarFieldTerrain.texture() != null, "the atlas texture builds")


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


## No file: CW2's fills; one good file and one bad: the stand-in for the rest; the floor follows ready().
static func _fallbacks(t) -> void:
	WarFieldTerrain.use_folder(DIR_NONE)
	t.check(not WarFieldTerrain.ready() and WarFieldTerrain.finished().is_empty(), "ready() is false with the files absent")
	var fl := _floor([0, 0, 0, 0, 0])
	t.check(fl.uses_fills(), "the floor then paints CW2's palette fills")
	t.check(WarFieldTerrain.texture() != null and WarFieldTerrain.rect(WarFieldTerrain.T_WATER).size == Vector2(256, 128), "every terrain still has a stand-in swatch (256 x 128)")
	var stand := WarFieldTerrain.image().get_region(Rect2i(WarFieldTerrain.rect(WarFieldTerrain.T_MEADOW)))
	var in_pal := true
	var pal: Array = TownFloor.GRASS
	for k in 200:
		var col := stand.get_pixel((k * 13) % 256, (k * 7) % 128)
		var hit := false
		for p: Color in pal:
			if col.is_equal_approx(p):
				hit = true
		if not hit:
			in_pal = false
	t.check(in_pal, "the meadow stand-in is the town's grass palette")
	# One finished meadow, a water file of the wrong size.
	DirAccess.make_dir_recursive_absolute(DIR_PARTIAL)
	var good := Image.create(256, 128, false, Image.FORMAT_RGBA8)
	good.fill(Color8(51, 153, 76))
	good.save_png(DIR_PARTIAL + "meadow.png")
	var bad := Image.create(100, 50, false, Image.FORMAT_RGBA8)
	bad.fill(Color(0.1, 0.1, 0.9))
	bad.save_png(DIR_PARTIAL + "water.png")
	WarFieldTerrain.use_folder(DIR_PARTIAL)
	t.check(WarFieldTerrain.ready() and WarFieldTerrain.finished() == [WarFieldTerrain.T_MEADOW], "one finished file: ready, only the meadow is finished")
	t.check(WarFieldTerrain.rejected.has(WarFieldTerrain.T_WATER), "a file that is not a power of two is refused")
	t.check(not _floor([0, 0, 0, 0, 0]).uses_fills(), "the floor paints textured with a single file")
	var meadow := WarFieldTerrain.image().get_pixelv(Vector2i(WarFieldTerrain.rect(WarFieldTerrain.T_MEADOW).position) + Vector2i(5, 5))
	t.check(meadow.is_equal_approx(Color8(51, 153, 76)), "the finished meadow file is what the atlas holds")
	t.check(WarFieldTerrain.rect(WarFieldTerrain.T_WATER).size == Vector2(256, 128), "the refused water has a stand-in")
	DirAccess.remove_absolute(DIR_PARTIAL + "meadow.png")
	DirAccess.remove_absolute(DIR_PARTIAL + "water.png")
	WarFieldTerrain.use_folder(WarFieldTerrain.DIR)


static func _tones(t) -> void:
	var ok := true
	for id: int in WarFieldTerrain.NAMES:
		var want := WarFieldFloor.CROP_NIGHT if id in [WarFieldTerrain.T_WHEAT, WarFieldTerrain.T_PLOW, WarFieldTerrain.T_STUBBLE, WarFieldTerrain.T_BURNT] else Color.WHITE
		if WarFieldTerrain.toned(id, true) != want or WarFieldTerrain.toned(id, false) != Color.WHITE:
			ok = false
	t.check(ok, "only the crops take CROP_NIGHT, and only at night")


## Two quads in one mesh, no node per piece, none touching the ford.
static func _water(t) -> void:
	var bad := 0
	for picks: Array in WarField.combinations():
		var f := WarField.fixed(picks)
		var w := WarFieldWater.new().setup(f)
		if w.quads() != 2 or w.get_child_count() != 0:
			bad += 1
		var ps := WarFieldWater.pieces(f)
		if ps.size() != 2 or ps[0].end.y > f.ford().position.y or ps[1].position.y < f.ford().end.y or ps[0].position.x < WarField.STREAM_X \
				or ps[0].end.x > WarField.STREAM_X + WarField.STREAM_W:
			bad += 1
		w.free()
	t.check(bad == 0, "the water is two quads in one mesh, off the ford, in all 72 layouts (%d off)" % bad)
	t.check(WarFieldWater.WATER_FLOW == 6.0, "WATER_FLOW is 6")


## Headless bakes nothing and draws nothing.
static func _headless(t) -> void:
	var fl := _floor([0, 0, 0, 0, 0])
	fl._ready()
	t.check(not fl.baked(), "a headless run bakes nothing")
	var f := WarField.fixed([0, 0, 0, 0, 0])
	var art := WarFieldArt.new().setup(f)
	var water := 0
	for c in art._ground.get_children():
		if c is WarFieldWater:
			water += 1
	t.check(water == 0, "a headless run adds no water overlay")
	art.free()
	fl.free()
