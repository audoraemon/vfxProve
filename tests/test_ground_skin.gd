extends RefCounted
## The rich ground (GroundSkin) and its soft shadows: towns have it, the pockets do not; its map says which ground lies where; every road,
## trail, path and track is on its list, a trail that stops short of a road joins it; the strips cover the texture; the shadows know how
## high they come from; the trees' shadows follow the trees. (What it looks like needs a graphics card: tools/dev/real_light/shots.gd.)


static func run(t) -> void:
	_where(t)
	for id: StringName in [&"aldermere", &"capital"]:
		City.use(id)
		_ways(t, id)
		_woods(t, id)
	City.use(&"aldermere")
	_strips(t)
	_masks(t)
	_trees(t)
	_look(t)


static func _where(t) -> void:
	t.check(GroundSkin.on() and GroundSkin.here(), "the rich ground is on in Aldermere")
	City.use(&"cube_t1")
	t.check(GroundSkin.on() and not GroundSkin.here(), "the Cube paints its own ground")
	City.use(&"crusade_field")
	t.check(not GroundSkin.here(), "the battlefield paints its own ground")
	City.use(&"aldermere")
	GroundSkin.enabled = false
	t.check(not GroundSkin.on() and not GroundSkin.here(), "it can be switched off")
	GroundSkin.enabled = true


static func _ways(t, id: StringName) -> void:
	var ways := GroundSkin.way_list()
	var geo := TownFloor._geo()
	var kinds := {}
	var ok := true
	var late := true
	var tracks := false
	for w: Array in ways:
		kinds[w[3]] = int(kinds.get(w[3], 0)) + 1
		ok = ok and w.size() == 5 and (w[0] as Vector2).is_finite() and (w[1] as Vector2).is_finite() and float(w[2]) > 0.0 and float(w[4]) >= 0.0
		tracks = tracks or w[3] == GroundSkin.Way.TRACK
		late = late and (w[3] == GroundSkin.Way.TRACK) == tracks
	t.check(ok and ways.size() > 20, "%s: %d pieces of road, trail and path, each with its width" % [id, ways.size()])
	t.check(late and tracks == (not (geo.rosettes as Array).is_empty()), "%s: cart tracks where a gate's square has its stone circle, and they come last (the shaders count on it)" % id)
	t.check(kinds.has(GroundSkin.Way.TRAIL) and kinds.has(GroundSkin.Way.ROAD) and kinds.has(GroundSkin.Way.FOOT),
		"%s: it has trails, roads and foot paths (%s)" % [id, kinds])
	# Every end of a trail near another way is joined to it.
	var short := []
	for tr: Array in geo.trails:
		for end: Vector2 in [tr[0], tr[tr.size() - 1]]:
			var near := INF
			var touching := false
			for w: Array in ways:
				if w[3] in [GroundSkin.Way.TRACK, GroundSkin.Way.FOOT, GroundSkin.Way.GRAVEL] or (w[0] in tr and w[1] in tr):
					continue
				var d := Geometry2D.get_closest_point_to_segment(end, w[0], w[1]).distance_to(end)
				near = minf(near, d)
				touching = touching or d < 0.06
			if near < GroundSkin.JOIN_FAR and not touching:
				short.append(end)
	t.check(short.is_empty(), "%s: no trail stops just short of a road: %s" % [id, short])
	var far := 0
	for w: Array in ways:
		if w[3] == GroundSkin.Way.FOOT and (w[0] as Vector2).distance_to(w[1]) > GroundSkin.FOOT_FAR + 4.0:
			far += 1
	t.check(far == 0, "%s: a foot path runs from a house to the street beside it" % id)
	t.check(ways.size() < 400, "%s: few enough pieces for the shader to look through (%d)" % [id, ways.size()])


static func _woods(t, id: StringName) -> void:
	var woods := GroundSkin._woods_map()
	var img := (woods.tex as Texture2D).get_image()
	var area := TownFloor.drawn_area()
	var rect: Vector4 = woods.rect
	t.check(Vector2(rect.x, rect.y) == area.position and rect.z >= area.size.x and rect.w >= area.size.y, "%s: the woods' map covers the drawn ground" % id)
	var trees := 0
	var right := true
	var near := TownFloor._fill()
	for k in 200:
		var c := Vector2i((k * 7919) % img.get_width(), (k * 6151) % img.get_height())
		var g := area.position + (Vector2(c) + Vector2(0.5, 0.5)) * GroundSkin.WOODS_CELL
		var want: bool = TownFloor._forest(g) if near.has_point(g) else TownFloor.band_forest(g)
		right = right and (img.get_pixelv(c).r > 0.5) == want
		trees += 1 if want else 0
	t.check(right and trees > 10, "%s: the woods grow where the floor has them (%d of 200 spots)" % [id, trees])


static func _strips(t) -> void:
	for size: Vector2 in [Vector2(5376, 2688), Vector2(6656, 3328), Vector2(100, 50)]:
		var next := 0.0
		var ok := true
		var most := 0.0
		for r in GroundSkin.strips(size):
			ok = ok and r.position == Vector2(0.0, next) and r.size.x == size.x and r.size.y > 0.0
			next = r.end.y
			most = maxf(most, r.get_area())
		t.check(ok and next == size.y and most <= GroundSkin.STRIP_PIXELS + size.x, "the strips cover %s without a gap, none too large" % size)


static func _masks(t) -> void:
	# A wall 60 px high over a one-cell foot: its shadow comes from the ground at the foot and from the wall's top at the far end.
	var img := Image.create(80, 90, false, Image.FORMAT_RGBA8)
	var anchor := Vector2(40, 80)
	img.fill_rect(Rect2i(8, 4, 64, 60), Color.WHITE)
	var m := TownShadows.bake_mask(img, anchor, Vector2.ONE, Vector2.ZERO, false, TownShadows.SUN)
	var foot := m.get_pixelv(Vector2i(anchor) + Vector2i(TownShadows.MASK_PAD, TownShadows.MASK_PAD - 8))
	var used := m.get_used_rect()
	var most := 0.0
	var solid := true
	for y in range(used.position.y, used.end.y):
		for x in range(used.position.x, used.end.x):
			var c := m.get_pixel(x, y)
			solid = solid and (c.a == 0.0 or c.a == 1.0)
			most = maxf(most, c.r if c.a > 0.5 else 0.0)
	t.check(solid and foot.a == 1.0 and foot.r < 0.1, "a shadow's foot comes from the ground (%.2f)" % foot.r)
	t.check(most > 0.3 and most <= 76.0 / TownShadows.SOFT_HIGH + 0.02, "its far end comes from the wall's top (%.2f)" % most)
	GroundSkin.enabled = false
	var plain := TownShadows.bake_mask(img, anchor, Vector2.ONE, Vector2.ZERO, false, TownShadows.SUN)
	GroundSkin.enabled = true
	var same := plain.get_size() == m.get_size()
	var white := true
	for y in plain.get_height():
		for x in plain.get_width():
			same = same and plain.get_pixel(x, y).a == m.get_pixel(x, y).a
			white = white and plain.get_pixel(x, y).r == 1.0
	t.check(same and white, "switched off, the same shadow is white all over")


static func _trees(t) -> void:
	var env := EnvironmentField.new()
	env.lights = LightField.new()
	var ground := Node2D.new()
	var town := Town.new()
	town.look = Town.Look.DAY
	town.build(env, ground)
	var shadows: TownShadows = null
	for n in ground.get_children():
		if n is TownShadows:
			shadows = n
	t.check(shadows != null and shadows.tree_shade != null and shadows.town_tree_shade != null, "a DAY town has leafy tree shadows")
	if shadows != null and shadows.tree_shade != null:
		shadows.rebuild()
		t.check(shadows.tree_shade.trees.size() == shadows.tree_count and shadows.tree_count > 100, "every tree of the woods casts one (%d)" % shadows.tree_count)
		var standing: Array[Structure] = []
		for s in env.structures():
			if s.kind == Structure.Kind.TREE and s.sprite is Dictionary and not (s.sprite as Dictionary).is_empty():
				standing.append(s)
		t.check(standing.size() > 3 and shadows.town_tree_shade.trees.size() == standing.size(), "and every tree in the town (%d)" % standing.size())
		t.check(shadows.group.is_ancestor_of(shadows.town_tree_shade) and shadows.tree_group.is_ancestor_of(shadows.tree_shade),
			"the town's trees share the buildings' shadow, the woods' have their own")
		var at := Iso.ground_to_screen(standing[0].footprint.get_center())
		var before := _width_at(shadows, at)
		standing[0].destroy(standing[0].center(), &"smite")
		shadows.rebuild()
		t.check(before > 0.0 and _width_at(shadows, at) < before * 0.6, "a felled tree's shadow shrinks (%.0f to %.0f px)" % [before, _width_at(shadows, at)])
	var lights := env.lights
	town.teardown()
	town.free()
	env.clear()
	env.free()
	ground.free()
	lights.free()


static func _width_at(shadows: TownShadows, at: Vector2) -> float:
	for tr: Array in shadows.town_tree_shade.trees:
		if tr[0] == at:
			return tr[1]
	return -1.0


static func _look(t) -> void:
	TownLook.sun_enabled = false  # (the sun's shade has a blue of its own: test_sun_and_shade)
	var rich := TownLook.shadow_colour(Town.Look.DAY)
	GroundSkin.enabled = false
	var plain := TownLook.shadow_colour(Town.Look.DAY)
	GroundSkin.enabled = true
	TownLook.sun_enabled = true
	t.check(rich.b > rich.r and rich.b - rich.r < plain.b - plain.r, "the shadow on stone is still cool, and less violet")
	var shared := FileAccess.get_file_as_string("res://src/game/town/ground_noise.gdshaderinc")
	var ids := {"MEADOW": GroundSkin.Id.MEADOW, "COBBLE": GroundSkin.Id.COBBLE, "FLAG": GroundSkin.Id.FLAG, "BLOCK": GroundSkin.Id.BLOCK,
		"YARD": GroundSkin.Id.YARD, "FIELD": GroundSkin.Id.FIELD, "SAND": GroundSkin.Id.SAND, "LAWN": GroundSkin.Id.LAWN, "MUD": GroundSkin.Id.MUD,
		"STREET": GroundSkin.Id.STREET}
	var differ := []
	for n: String in ids:
		if not shared.contains("const int ID_%s = %d;" % [n, ids[n]]):
			differ.append(n)
	t.check(ids.size() == GroundSkin.Id.size() and differ.is_empty(), "the shaders and the map number the kinds of ground alike: %s" % [differ])
