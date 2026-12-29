extends RefCounted
## The War Field (Crusade War Task 3): the pocket city `crusade_field`, its layout data (every drawn combination fair), its 50/50 look,
## and a headless pocket world in both looks.


static func run(t) -> void:
	City.use(&"aldermere")
	_lists(t)
	_layouts(t)
	_farm(t)
	_dressing(t)
	_scars_and_dawn(t)
	_draw_and_look(t)
	_world(t, Town.Look.NIGHT)
	_world(t, Town.Look.DAY)
	City.use(&"aldermere")
	t.check(City.current() is AldermereCity, "the War Field leaves Aldermere active")


static func _lists(t) -> void:
	t.check(City.IDS == [&"aldermere", &"capital"] and not (&"crusade_field" in City.ids()), "the War Field is no town: IDS and ids() unchanged")
	t.check(City.has(&"crusade_field") and &"crusade_field" in City.POCKETS, "City.has knows it")
	t.check(Conquest.towns() == PackedStringArray(["aldermere", "capital"]), "the World Map's towns are unchanged")
	var c := City.by_id(&"crusade_field")
	t.check(c is WarFieldCity and c.pocket() and c.id() == &"crusade_field", "by_id builds the War Field pocket")
	t.check(c.fixed_look() == -1, "no fixed look: the night rolls it")
	t.check(c.citizens() == 0 and c.soldiers() == 0 and not c.wishes() and c.districts().is_empty() and c.structures().is_empty() \
			and not c.town_ambience() and c.long_steps() and c.roads().is_empty(), "nobody, no districts or structures, no town sounds")
	t.check(c.map() == Rect2(-40, -24, 80, 48), "80 x 48")
	t.check(Mission.pick_look(c, Town.Look.DAY, PackedStringArray()) == Town.Look.DAY \
			and Mission.pick_look(c, Town.Look.NIGHT, PackedStringArray()) == Town.Look.NIGHT, "the night's roll (the override) sets the pocket's look")
	t.check(c.place(&"gate") == WarField.GATE_AT and c.place(&"ford") == c.field.ford().get_center() \
			and c.place(&"hill") == WarField.HILL.get_center() and c.place(&"camp") == WarField.CAMP.get_center() \
			and c.place(&"nope") == Vector2.INF, "named places")


## Every one of the 72 combinations: one walkable region, the road joins camp, ford and gate, the hill is reachable, the knight line
## runs on open ground, squads and the Champion start on open camp ground, and priests and bearers start more than 3.2 apart.
static func _layouts(t) -> void:
	var combos := WarField.combinations()
	t.check(combos.size() == 72, "3 roads x 2 fords x 2 flanks x 3 formations x 2 rears")
	var bad_region := 0
	var bad_road := 0
	var bad_hill := 0
	var bad_knight := 0
	var bad_starts := 0
	var bad_apart := 0
	var bad_spots := 0
	var roads := {}
	for picks: Array in combos:
		var f := WarField.fixed(picks)
		var city := WarFieldCity.new(f)
		City.register(&"crusade_field", city)
		City.use(&"crusade_field")
		var env := EnvironmentField.new()
		var town := Town.new()
		town.look = Town.Look.NIGHT
		town.build(env)
		var grid := WalkGrid.new().setup(env, town)
		if not grid.pockets.is_empty():
			bad_region += 1
		var road := f.road()
		roads[road] = true
		var joined := true
		for i in road.size():
			joined = joined and grid.walkable(road[i])
			if i > 0:
				joined = joined and grid.reaches(road[i - 1], road[i])
		if not (joined and grid.reaches(f.camp().get_center(), f.ford().get_center()) and grid.reaches(f.ford().get_center(), f.gate_front()) \
				and grid.walkable(f.gate_front()) and not grid.walkable(f.gate_at() + Vector2(0.6, 0.0))):
			bad_road += 1
		if not (grid.reaches(f.camp().get_center(), f.hill().get_center()) and grid.walkable(f.hill().get_center())):
			bad_hill += 1
		var kl := f.knight_line()
		var open := true
		for i in kl.size():
			open = open and grid.walkable(kl[i])
			if i > 0:
				open = open and grid.reaches(kl[i - 1], kl[i])
		if not open or not f.camp().has_point(kl[0]):
			bad_knight += 1
		var starts: Array[Vector2] = f.squad_starts()
		starts.append(f.champion_start())
		for p in starts:
			if not (grid.walkable(p) and f.camp().has_point(p)):
				bad_starts += 1
		var support: Array[Vector2] = f.priest_starts()
		support.append_array(f.bearer_starts())
		if f.priest_starts().size() != 4 or f.bearer_starts().size() != 3:
			bad_apart += 1
		for i in support.size():
			if not grid.walkable(support[i]):
				bad_starts += 1
			for j in range(i + 1, support.size()):
				if support[i].distance_to(support[j]) <= 3.2:
					bad_apart += 1
		for sp in f.host_line():
			if not grid.walkable(sp):
				bad_spots += 1
		town.teardown()
		env.clear()
		env.free()
		town.free()
		City.unregister(&"crusade_field")
	t.check(bad_region == 0, "one walkable region in every layout, nothing carved (%d wrong)" % bad_region)
	t.check(bad_road == 0, "the road joins camp, ford and gate; the wall is shut (%d wrong)" % bad_road)
	t.check(bad_hill == 0, "the hill is reachable (%d wrong)" % bad_hill)
	t.check(bad_knight == 0, "the knight line runs on open ground out of the camp (%d wrong)" % bad_knight)
	t.check(bad_starts == 0, "squads, the Champion, priests and bearers start on open ground (%d wrong)" % bad_starts)
	t.check(bad_apart == 0, "priests and bearers start more than 3.2 apart (%d wrong)" % bad_apart)
	t.check(bad_spots == 0, "the spear line stands on open ground (%d wrong)" % bad_spots)
	t.check(roads.size() == 6, "road x ford give six different roads (%d)" % roads.size())
	City.use(&"aldermere")


static func _draw_and_look(t) -> void:
	var seen_roads := {}
	var flanks := {}
	for s in [1, 2, 3]:
		var a := WarField.drawn(NightVariety.seeded(s, "crusade"))
		var b := WarField.drawn(NightVariety.seeded(s, "crusade"))
		t.check(a.picks() == b.picks(), "seed %d draws the same field twice" % s)
		seen_roads[a.picks()[0]] = true
		flanks[a.flank_name()] = true
	var distinct := {}
	for s in 60:
		distinct[WarField.drawn(NightVariety.seeded(s, "crusade")).picks()] = true
	t.check(distinct.size() >= 10, "seeds vary the field (%d layouts in 60 seeds)" % distinct.size())
	var viaCity := WarFieldCity.new()
	viaCity.draw(2)
	t.check(viaCity.field.picks() == WarField.drawn(NightVariety.seeded(2, "crusade")).picks(), "the city's draw(seed) is the variety stream of that seed")
	t.check(WarField.fixed([1, 1, 1, 2, 1]).picks() == [1, 1, 1, 2, 1] and WarField.fixed([9, -1]).picks() == [0, 0, 0, 0, 0], "fixed picks, bad ones 0")
	# The look: stable for one slot and night, 50/50 over 200 nights.
	t.check(WarField.look_roll(7, 3, "aldermere") == WarField.look_roll(7, 3, "aldermere"), "the crusade's look is stable for a slot and night")
	var day := 0
	for n in 200:
		if WarField.look_roll(11, n, "aldermere") == Town.Look.DAY:
			day += 1
	t.check(day >= 80 and day <= 120, "over 200 nights DAY lands 40-60%% (it is 50/50, not the town's 35%%): %d" % day)


static func _world(t, look: Town.Look) -> void:
	var tag := "NIGHT" if look == Town.Look.NIGHT else "DAY"
	var city := WarFieldCity.new(WarField.fixed([1, 0, 1, 1, 0]))
	city.town_name = "Aldermere"
	City.register(&"crusade_field", city)
	City.use(&"crusade_field")
	var env := EnvironmentField.new()
	var world := Node2D.new()
	env.world_parent = world
	var ground := Node2D.new()
	var town := Town.new()
	town.look = look
	town.build(env, ground)
	t.check(town.pocket_art is WarFieldArt and town.pocket_art.get_parent() == world, "%s: the field's art stands in the world" % tag)
	t.check(town.citadel == null and env.structures().is_empty(), "%s: no Citadel, no structure to break" % tag)
	var art: WarFieldArt = town.pocket_art
	t.check(art.draw_layers() <= 31 + WarFieldDressing.TALL_MAX + WarCountry.GROVE.size() + WarVillage.HOUSES.size(), "%s: the whole field is drawn in <= 31 nodes plus the dressing's tall pieces, the grove's trees and the village's houses, each a batch (%d)" % [tag, art.draw_layers()])
	t.check(art.fire != null and art.cheer != null and art.fire.counts().flames <= 40 and art.fire.counts().smokes <= 6, "%s: one fire node (<= 40 flames, <= 6 smoke columns) and one cheer node" % tag)
	art.set_town("Aldermere")
	for blows in [8, 4, 0]:
		art.set_gate(blows)
	var grid := WalkGrid.new().setup(env, town)
	var feet_ok := true
	var feet := WarFieldScenery.all_feet(city.field)
	for d: Dictionary in WarCountry.wood() + WarCountry.grove():
		feet.append(d.at)
	for g: Vector2 in feet:
		if WarField.MAP.has_point(g) and grid.walkable(g):
			feet_ok = false
			print("scenery on walkable ground: ", g)
	t.check(feet_ok, "%s: every standing tree, rock and reed is off the walkable ground (the art stands only on solids or past the edge)" % tag)
	var tents_ok := true
	for r: Rect2 in WarField.OUR_TENTS:
		if grid.walkable(r.get_center()):
			tents_ok = false
	t.check(tents_ok, "%s: our militia's tents are solid in the walk grid, like the art that stands on them" % tag)
	var camp_ok := true
	for d: Dictionary in art.camp_items():
		var g: Vector2 = d.at
		if d.set != "camp_fire" and d.set != "halcyon_standard" and d.set != "halcyon_rack" and grid.walkable(g):
			camp_ok = false
	t.check(camp_ok, "%s: every pavilion and tent stands on a blocker" % tag)
	var tex_ok := WarFieldAtlas.texture() != null
	for d: Dictionary in WarFieldArt.farm_items():
		tex_ok = tex_ok and WarFieldAtlas.has(d.set)
	for st: Dictionary in WarFarm.STEADS:
		tex_ok = tex_ok and WarFieldAtlas.has(WarFarm.stead_sprite(st))
	for n in ["haystack", "windmill", "dropped_banner_halcyon", "dropped_banner_ours", "debris_halcyon", "debris_ours"]:
		tex_ok = tex_ok and WarFieldAtlas.has(n)
	for d: Dictionary in art.camp_items():
		tex_ok = tex_ok and WarFieldAtlas.has(d.set)
	for d: Dictionary in WarFieldScenery.back() + WarFieldScenery.front() + WarFieldScenery.wood() + WarFieldScenery.reeds(city.field):
		tex_ok = tex_ok and WarFieldAtlas.can_draw(d.set)
	for n in ["citadel_wall", "citadel_tower", "citadel_gate", "citadel_gate_damaged", "citadel_gate_ruins"]:
		tex_ok = tex_ok and WarFieldAtlas.has(n)
	t.check(tex_ok, "%s: every sprite the field draws is in the one atlas" % tag)
	t.check(WarFieldArt.gate_sprite(8) == "citadel_gate" and WarFieldArt.gate_sprite(5) == "citadel_gate" and WarFieldArt.gate_sprite(4) == "citadel_gate_damaged" \
			and WarFieldArt.gate_sprite(1) == "citadel_gate_damaged" and WarFieldArt.gate_sprite(0) == "citadel_gate_ruins", "%s: the gate shows whole, scarred, then ruined as the blows land" % tag)
	var fl := WarFieldFloor.new().setup(city.field, WarFieldArt.fires(city.field))
	t.check(fl.lane(WarField.HILL.get_center()) == 0.0 and fl.lane(WarField.WOOD.get_center()) == 0.0, "%s: the battle lane's trampled earth stops at the hill and the wood" % tag)
	fl.free()
	var field := EnemyField.new()
	field.env = env
	field.bounds = City.current().map()
	var crowd := Crowd.new().setup(field, env, town, grid, world, 5)
	crowd.spawn(0, 0)
	t.check(crowd.citizens.is_empty() and crowd.soldiers.is_empty() and crowd.suspicion.off, "%s: no citizens, no soldiers, Suspicion off" % tag)
	# What the high land has to show the player's camera can come to, at the furthest it zooms out by default.
	var view := Vector2(640.0, 360.0)
	var seen := true
	var sights: Array[Vector2] = [Iso.ground_to_screen(WarCountry.MILL) - Vector2(0.0, WarHighLand.high(WarCountry.MILL) + 100.0)]
	for d: Dictionary in WarHighLand.falls():
		sights.append(Iso.ground_to_screen(Vector2(WarField.STREAM_X + 1.5, d.y)) - Vector2(0.0, d.top))
	for p in sights:
		var off := (Mission.clamp_view(p, Settings.ZOOM_OUT_DEFAULT, view) - p).abs() * Settings.ZOOM_OUT_DEFAULT
		seen = seen and off.x < view.x * 0.5 - 8.0 and off.y < view.y * 0.5 - 8.0
	t.check(seen, "%s: the camera reaches the windmill and all three falls" % tag)
	# The grade and the light the look gives the field.
	var lights := City.current().look_lights()
	var grade := City.current().look_grade()
	if look == Town.Look.NIGHT:
		t.check(lights.size() == 17 + WarStoneBridge.POSTS.size() + WarCurtain.flames().size() + WarTown.LIGHTS.size() and not grade.is_empty(),
			"%s: moonlight, five camp fires, ten torch posts, two burning farmsteads, the bridge's and the wall's fires and the town's windows (%d)" % [tag, lights.size()])
		_air(t, town, art)
	else:
		var thinner := grade.size() == 4
		for k: String in ["haze", "haze_start", "haze_end", "beam"]:
			thinner = thinner and grade.has(k)
		t.check(lights.is_empty() and thinner, "%s: the look's own clear grade with only its haze and sunbeams thinner, no light pools" % tag)
	var grade_nodes := 0
	for n in town._look_nodes:
		if n is TownGrade:
			grade_nodes += 1
	t.check(grade_nodes == 1, "%s: the town's grade applies" % tag)
	crowd.clear()
	town.teardown()
	world.free()
	ground.free()
	env.clear()
	env.free()
	town.free()
	City.unregister(&"crusade_field")
	City.use(&"aldermere")


## NIGHT's air on the built field: clouds in the grade, the light map's light off the water, the bridge's fires in the river; a fire that goes out
## takes its light along, and the river's fires fade with the dawn.
static func _air(t, town: Town, art: WarFieldArt) -> void:
	var pools: TownPools
	var grade: ShaderMaterial
	for n in town.look_nodes():
		if n is TownPools:
			pools = n
		elif n is TownGrade:
			grade = (n as TownGrade).mat
	var river := WarRiver.new()
	var water := ShaderMaterial.new()
	water.shader = preload("res://src/game/war/war_river.gdshader")
	river.material = water
	var air := WarAir.new().setup(art.field, town, river, art.bridge, "Aldermere")
	t.check(float(grade.get_shader_parameter("cloud")) == TownAir.CLOUD_NIGHT and pools._wet != null and int(water.get_shader_parameter("lamp_count")) == WarStoneBridge.POSTS.size(),
		"NIGHT: clouds drift over the field, the light map leaves the river dark and the bridge's fires show in it")
	var light := func(g: Vector2) -> float:
		pools._refresh(true)
		for p in pools._pools:
			if (p.g as Vector2).distance_to(g) < 0.01:
				return pools.pool_alpha(p.i)
		return -1.0
	var posts: Array[Vector2] = []
	for i in WarStoneBridge.POSTS.size():
		posts.append(WarStoneBridge.post_ground(art.field, i))
	var lit: float = light.call(posts[2])
	art.bridge.lit[2] = false
	art.bridge.fires_changed.emit()
	art.fire.set_posts(art.bridge.lit)
	var flames: int = art.fire.counts().flames
	t.check(lit > 0.5 and light.call(posts[2]) == 0.0 and light.call(posts[3]) > 0.5 and (water.get_shader_parameter("lamps") as PackedVector4Array)[2].w == 0.0,
		"NIGHT: a fire whose post went down gives no light, the others do")
	art.bridge.lit[2] = true
	art.bridge.fires_changed.emit()
	art.fire.set_posts(art.bridge.lit)
	t.check(light.call(posts[2]) == lit and art.fire.counts().flames == flames + 1, "NIGHT: it burns again when the ground closes")
	var bracket := WarCurtain.flame_ground(WarCurtain.flames()[-1])
	var beacon := WarCurtain.flame_ground(WarCurtain.flames()[0])
	air.set_gate(0)
	t.check(light.call(bracket) == 0.0 and light.call(beacon) > 0.5, "NIGHT: the gate's own light goes with it, the towers' stays")
	var gain: Variant = grade.get_shader_parameter("light_gain")
	grade.set_shader_parameter("light_gain", float(gain) * 0.5)
	air._process(0.1)
	t.check(is_equal_approx(float(water.get_shader_parameter("lamp_light")), 0.5), "NIGHT: the fires in the river fade as the light map does")
	grade.set_shader_parameter("light_gain", gain)
	air.free()
	t.check(light.call(bracket) > 0.5, "NIGHT: nothing stays dark once the field is gone")
	river.free()


## The farmland (polish lane B): every standing piece is a blocker off every route, in every one of the 72 layouts; the fields keep off the camps and the stream.
static func _farm(t) -> void:
	var solids := WarFarm.solids()
	t.check(solids.size() == WarFarm.STEADS.size() + WarFarm.HAYSTACKS.size() + WarFarm.HEDGES.size() + WarFarm.WALLS.size(), "one blocker for every steading, haystack, hedge and wall")
	var inside := true
	for r: Rect2 in solids:
		inside = inside and WarField.MAP.encloses(r)
	t.check(inside, "every farm blocker lies inside the map")
	var bad_route := 0
	var bad_open := 0
	for picks: Array in WarField.combinations():
		var f := WarField.fixed(picks)
		var routes: Array[Vector2] = []
		for p: Vector2 in f.road():
			routes.append(p)
		for i in range(1, f.road().size()):
			for k in 8:
				routes.append(f.road()[i - 1].lerp(f.road()[i], float(k) / 8.0))
		for p: Vector2 in f.knight_line():
			routes.append(p)
		for p: Vector2 in f.squad_starts() + f.priest_starts() + f.bearer_starts():
			routes.append(p)
		routes.append(f.champion_start())
		routes.append(f.gate_front())
		routes.append(f.ford().get_center())
		for y in range(-9, 10):  # our spear line
			routes.append(Vector2(WarDeploy.GATE_LINE_X, float(y)))
		for r: Rect2 in solids:
			for p: Vector2 in routes:
				if r.grow(0.8).has_point(p):
					bad_route += 1
		for h: Dictionary in WarFarm.HEDGES + WarFarm.WALLS:  # a hedge never closes the line between the camp and the gate
			if (WarFarm._run_rect(h.from, h.to, 0.6) as Rect2).grow(1.0).has_point(f.ford().get_center()):
				bad_open += 1
	t.check(bad_route == 0, "no farm blocker within 0.8 of a road, the knight line, a squad start, the ford, the gate or our spear line (%d)" % bad_route)
	t.check(bad_open == 0, "no hedge or wall stands at the ford")
	var off := true
	for fld: Dictionary in WarFarm.FIELDS:
		var r: Rect2 = fld.rect
		off = off and WarField.MAP.encloses(r) and not r.intersects(WarField.CAMP) and not r.intersects(Rect2(WarField.STREAM_X, -24.0, WarField.STREAM_W, 48.0)) \
			and not r.intersects(WarField.WOOD) and not r.intersects(WarField.WALL)
		for tent: Rect2 in WarField.OUR_TENTS + WarField.TENTS:
			off = off and not r.intersects(tent)
	t.check(off, "every field lies on open meadow: off the camp, the stream, the wood, the wall and the tents")
	t.check(WarFarm.WINDMILL.y < WarField.MAP.position.y, "the windmill stands past the map's north edge, where nobody walks")
	var trees_near := 0
	for d: Dictionary in WarFieldScenery.back():
		if d.set != "windmill" and (d.at as Vector2).distance_to(WarFarm.WINDMILL) <= WarFarm.WINDMILL_CLEAR:
			trees_near += 1
	t.check(trees_near == 0, "the trees at the windmill's foot are cleared")
	t.check(WarFarm.burning().size() == 2 and WarFarm.stead_sprite(WarFarm.STEADS[1]) == "barn_damaged" and WarFarm.stead_sprite(WarFarm.STEADS[0]) == "gpt_farmhouse", "two steadings burn and wear their damaged sprite")
	t.check(not WarFarm.field_at(Vector2(-20.0, -18.0)).is_empty() and WarFarm.field_at(Vector2(0.0, 0.0)).is_empty(), "the field lookup: wheat north-west, nothing on the lane")


## The scars, the dawn and the believers on the wall.
static func _dressing(t) -> void:
	var worst_gap := 99
	var bad_near := 0
	var bad_place := 0
	var tall_max := 0
	for picks: Array in WarField.combinations():
		var f := WarField.fixed(picks)
		var road := f.road()
		var items := WarFarm.dressing(f)
		var tall := 0
		for d: Dictionary in items:
			var g: Vector2 = d.at
			if d.tall:
				tall += 1
			if WarFarm.road_dist(road, g) < WarFarm.MIN_ROAD - 0.001:
				bad_near += 1
			if d.set != "gpt_watchtower_ruins" and not WarFarm.ok(f, road, g):
				bad_place += 1
			if not WarFieldAtlas.has(d.set):
				bad_place += 1
		tall_max = maxi(tall_max, tall)
		# along the road, in every 10-unit window, at least 5 pieces of dressing within 14 of the road
		var x := -24.0
		while x < 14.0:
			var n := 0
			for d: Dictionary in items:
				if d.at.x >= x and d.at.x < x + 10.0 and d.set not in WarFarm.FLOWERS:
					n += 1
			worst_gap = mini(worst_gap, n)
			x += 5.0
	t.check(bad_near == 0 and bad_place == 0, "the road's dressing in all 72 layouts: none within %.1f of the road, none in the stream, wood, hill, camps or on a blocker, every sprite in the atlas (%d, %d)" % [WarFarm.MIN_ROAD, bad_near, bad_place])
	t.check(worst_gap >= 6, "every 10-unit window along the road holds at least 6 pieces besides flowers (worst %d)" % worst_gap)
	t.check(tall_max <= 14, "at most 14 tall pieces take a node of their own (%d)" % tall_max)
	var f0 := WarField.fixed([0, 0, 0, 0, 0])
	t.check(not WarFarm.strip_at(f0.road(), Vector2(-20.0, WarFarm.road_y(f0.road(), -20.0) - 6.0)).is_empty(), "a crop strip lies beside the road")
	t.check(WarFarm.strip_at(f0.road(), Vector2(-20.0, WarFarm.road_y(f0.road(), -20.0))).is_empty(), "never on the road itself")


static func _scars_and_dawn(t) -> void:
	var f := WarField.fixed([0, 0, 0, 0, 0])
	var sc := WarScars.new().setup(f, null, null)
	t.check(sc.counts().bodies == 0 and sc.counts().scorch == 0 and sc.crows() == 0, "the scars start clean")
	sc.cast("ember", Vector2(0.0, 0.0))
	sc.cast("smite", Vector2(3.0, 1.0))
	sc.cast("tornado", Vector2(4.0, 3.0))
	sc.cast("shatter", Vector2(-3.0, 1.0))
	sc.cast("blight", Vector2(5.0, -2.0))
	sc.cast("whisper", Vector2(6.0, 6.0))
	sc.cast("ember", Vector2(500.0, 0.0))
	var c := sc.counts()
	t.check(c.scorch == 2 and c.craters == 2 and c.blight == 1, "fire and lightning scorch, smite and shatter crater, blight stains; a whisper or an off-map cast marks nothing (%s)" % str(c))
	for i in 200:
		sc.cast("smite", Vector2(float(i % 20) - 10.0, float(i % 7) - 3.0))
		sc.lay_body(Vector2(-36.0 + float(i % 19) * 4.0, -22.0 + float(i / 19) * 4.0), "militia_spear", i % 4)
	c = sc.counts()
	t.check(c.scorch <= WarScars.CAP_SCORCH and c.craters <= WarScars.CAP_CRATERS and c.bodies == WarScars.CAP_BODIES, "every decal list is capped, the oldest lapsing first (%s)" % str(c))
	var packed := WarScars.new().setup(f, null, null)
	for i in 12:
		packed.lay_body(Vector2(float(i) * 0.05, 0.0), "militia_spear", 0)
	t.check(packed.counts().bodies == WarScars.CROWD_MAX, "bodies are not piled: at most %d within %.1f of each other (%d)" % [WarScars.CROWD_MAX, WarScars.CROWD_REACH, packed.counts().bodies])
	packed.free()
	sc._end_field()
	t.check(sc.has_ended() and sc.crows() == WarScars.CROWS, "at the end the crows come: %d" % sc.crows())
	sc.free()
	var ch := WarCheer.new().setup()
	t.check(ch.count() == WarFarm.WALL_CHEER_Y.size() and not ch.is_cheering_hard(), "the wall's believers stand ready")
	ch.burst()
	t.check(ch.is_cheering_hard(), "a cast makes the wall roar")
	ch.free()
	# The dawn: with no grade (headless, no town) it is inert; its values brighten through the night and the day.
	var dn := WarDawn.new().setup(null, true)
	dn.set_progress(0.5)
	t.check(dn.grade == null and dn.progress() == 0.0, "the dawn with no grade is inert")
	var town_env := EnvironmentField.new()
	City.register(&"crusade_field", WarFieldCity.new(f))
	City.use(&"crusade_field")
	for night in [true, false]:
		var town := Town.new()
		town.look = Town.Look.NIGHT if night else Town.Look.DAY
		TownLook.active = town.look
		town.build(town_env)
		var d2 := WarDawn.new().setup(town, night)
		var tag := "NIGHT" if night else "DAY"
		if d2.grade == null:
			t.check(true, "%s: no grade node in this run" % tag)
		else:
			var a := d2.values_at(0.0)
			var b := d2.values_at(1.0)
			var m := d2.values_at(0.5)
			t.check(not a.is_empty() and a.has("gain") and b.has("gain"), "%s: the dawn moves the grade's gain" % tag)
			var lum := func(v: Vector3) -> float: return v.x * 0.3 + v.y * 0.5 + v.z * 0.2
			if night:
				t.check(lum.call(b.gain) > lum.call(m.gain) and lum.call(m.gain) > lum.call(a.gain), "NIGHT: the light only comes up (start %.2f, middle %.2f, end %.2f)" % [lum.call(a.gain), lum.call(m.gain), lum.call(b.gain)])
				t.check((b.warm as Vector3).x > (a.warm as Vector3).x, "NIGHT: the dawn is warmer than the moon")
			else:
				t.check(lum.call(a.gain) < lum.call(m.gain) + 0.001 and (b.warm as Vector3).x > (m.warm as Vector3).x, "DAY: it begins hazier, clears, and ends warmer (golden)")
			d2.set_progress(0.6)
			t.check(absf(d2.progress() - 0.6) < 0.001, "%s: the dawn takes a progress" % tag)
		town.teardown()
		town.free()
	TownLook.active = Town.Look.CURRENT
	town_env.clear()
	town_env.free()
	City.unregister(&"crusade_field")
	City.use(&"aldermere")
