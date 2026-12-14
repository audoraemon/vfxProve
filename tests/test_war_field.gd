extends RefCounted
## The War Field (Crusade War Task 3): the pocket city `crusade_field`, its layout data (every drawn combination fair), its 50/50 look,
## and a headless pocket world in both looks.


static func run(t) -> void:
	City.use(&"aldermere")
	_lists(t)
	_layouts(t)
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
		for p in f.archer_spots():
			if not (grid.walkable(p) and f.hill().has_point(p)):
				bad_spots += 1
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
	t.check(bad_spots == 0, "archer spots stand on the hill and the spear line on open ground (%d wrong)" % bad_spots)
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
	t.check(art.draw_layers() <= 12, "%s: the whole field is drawn in <= 12 layers (%d)" % [tag, art.draw_layers()])
	art.set_town("Aldermere")
	for blows in [8, 4, 0]:
		art.set_gate(blows)
	var grid := WalkGrid.new().setup(env, town)
	var feet_ok := true
	for g: Vector2 in WarFieldScenery.all_feet(city.field):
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
	for d: Dictionary in art.camp_items():
		tex_ok = tex_ok and WarFieldAtlas.has(d.set)
	for d: Dictionary in WarFieldScenery.back() + WarFieldScenery.front() + WarFieldScenery.wood() + WarFieldScenery.reeds(city.field):
		tex_ok = tex_ok and WarFieldAtlas.has(d.set)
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
	# The grade and the light the look gives the field.
	var lights := City.current().look_lights()
	var grade := City.current().look_grade()
	if look == Town.Look.NIGHT:
		t.check(lights.size() == 8 and not grade.is_empty(), "%s: moonlight, five camp fires (three Halcyon, two of ours) and three wall torches" % tag)
	else:
		t.check(lights.is_empty() and grade.is_empty(), "%s: the look's own clear grade, no light pools" % tag)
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
