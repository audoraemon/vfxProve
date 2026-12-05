extends RefCounted
## House Life Task 1 (docs/superpowers/plans/2026-12-01-kak-house-life.md; spec section 3): the HouseRegistry. Who lives where
## (Aldermere's dealt houses, the Capital's HOMES plots, farmers in no house), the inside count from each source, capacity, the
## state table (EMPTY, FEW, HALF, FULL, DEAD, FLED) and the lit count, a dwelling with nobody in it, the went_in / came_out signals,
## dead and fled families after their Person nodes are freed, and CURRENT (or HouseLife.on off) building no registry and setting
## no Structure field.


## A headless world in `look` for the active city: the town, its crowd spawned (in DAY / NIGHT the crowd's houses are attached).
static func _world(look: Town.Look) -> Dictionary:
	var env := EnvironmentField.new()
	var town := Town.new()
	town.look = look
	town.build(env)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = City.current().map()
	var world := Node2D.new()
	var crowd := Crowd.new().setup(field, env, town, grid, world, 5)
	crowd.spawn()
	return {"env": env, "town": town, "grid": grid, "field": field, "world": world, "crowd": crowd}


static func _done(w: Dictionary) -> void:
	(w.town as Town).teardown()
	(w.crowd as Crowd).clear()
	(w.field as EnemyField).clear()
	(w.field as EnemyField).free()
	(w.env as EnvironmentField).clear()
	(w.env as EnvironmentField).free()
	(w.town as Town).free()
	(w.crowd as Crowd).free()
	(w.world as Node).free()


static func run(t) -> void:
	var was_on := HouseLife.on
	HouseLife.on = true
	await _aldermere(t)
	_capital(t)
	_current(t)
	HouseLife.on = was_on


static func _aldermere(t) -> void:
	var w := _world(Town.Look.DAY)
	var crowd: Crowd = w.crowd
	var env: EnvironmentField = w.env
	var town: Town = w.town
	var reg := crowd.houses
	t.check(reg != null and town.house_life != null and town.house_life.registry == reg,
		"DAY: the town builds a HouseRegistry onto the crowd and a HouseLife node that holds it")
	if reg == null:
		_done(w)
		return
	t.check(town.look_nodes().has(town.house_life), "the HouseLife node is one of the look's nodes (teardown frees it)")

	# Residents: Crowd.spawn() deals each townsperson the house at its family index (every role-house structure, in field order).
	var homes: Array[Structure] = []
	for s in env.structures():
		if s.role == &"house":
			homes.append(s)
	var dealt := 0
	var wrong := 0
	var non_dwelling_housed := 0
	var farmers := 0
	var farmers_housed := 0
	for p in crowd.citizens:
		var fam := p.profile.family
		if p.profile.role == CitizenProfile.Role.FARMER:
			# Spawn() writes the dealt house's index over a farmer's farmhouse family, but he lives at his barn.
			farmers += 1
			if reg.house_of(p) != null:
				farmers_housed += 1
			continue
		if fam < 0 or fam >= homes.size():
			continue
		if reg.is_dwelling(homes[fam]):
			dealt += 1
			if reg.house_of(p) != homes[fam]:
				wrong += 1
		elif reg.house_of(p) != null:
			non_dwelling_housed += 1
	t.check(dealt > 100 and wrong == 0, "every citizen dealt a dwelling lives in it (%d dealt, %d elsewhere)" % [dealt, wrong])
	t.check(non_dwelling_housed == 0, "one dealt a tavern or the workshop has no dwelling (%d do)" % non_dwelling_housed)
	t.check(farmers > 0 and farmers_housed == 0, "farmers live at their barn, no dwelling (%d of %d housed)" % [farmers_housed, farmers])

	var dwellings := 0
	var shelters := 0
	var cap_ok := true
	var with_four: Structure = null
	for s in reg.houses():
		if reg.is_dwelling(s):
			dwellings += 1
			var n := reg.residents(s).size()
			if n > 0:
				cap_ok = cap_ok and reg.capacity(s) == n
			if n >= 1 and n <= 4 and not reg.is_shelter(s) and (with_four == null or n > reg.residents(with_four).size()):
				with_four = s
		if reg.is_shelter(s):
			shelters += 1
			if reg.residents(s).is_empty():
				cap_ok = cap_ok and reg.capacity(s) == ShelterManager.capacity(s)
		t.check(reg.is_dwelling(s) == RuinWish.fits(s, "house") and reg.is_shelter(s) == ShelterManager.is_shelter(s),
			"a house is a dwelling or a shelter by the plan's tests (%s)" % s.art_tag)
	t.check(dwellings > 20 and shelters >= 5, "Aldermere has its dwellings (%d) and shelters (%d)" % [dwellings, shelters])
	t.check(cap_ok, "a dwelling's capacity is its resident count; an unlived shelter's is ShelterManager.capacity()")

	# A dwelling nobody lives in: empty, capacity 1, never divided by zero.
	var lone := env.add_structure(Rect2(Vector2(2.0, 2.0), Vector2(1.2, 1.0)), 30.0, Structure.Kind.HOUSE, &"house")
	var reg2 := HouseRegistry.new().setup(env, crowd)
	t.check(reg2.is_dwelling(lone) and reg2.houses().has(lone) and reg2.residents(lone).is_empty(),
		"a dwelling built far from every home is a dwelling with no residents")
	t.check(reg2.capacity(lone) == 1 and reg2.inside(lone) == 0 and reg2.state(lone) == HouseRegistry.State.EMPTY
		and reg2.lit(lone, 4) == 0, "it has capacity 1, nobody inside, EMPTY and no window lit")
	t.check(reg2.door_point(lone).is_equal_approx(Vector2(lone.center().x, lone.footprint.end.y + HouseRegistry.FRONT)),
		"its door point is its front centre")
	reg2.release()
	env.remove(lone, false)

	# The state table on a family of four, by night_indoors.
	# The state table on a family of four: Aldermere deals about two to a house, so the fullest one is topped up to four by adopting
	# farmers (no house of their own) moved to its front, as a mission's newcomers are adopted.
	t.check(with_four != null, "a lived-in dwelling exists")
	if with_four != null:
		var dealt_n := reg.residents(with_four).size()
		var front := Vector2(with_four.center().x, with_four.footprint.end.y + HouseRegistry.FRONT)
		for p in crowd.citizens:
			if reg.residents(with_four).size() >= 4:
				break
			if reg.house_of(p) == null and p.profile.role == CitizenProfile.Role.FARMER:
				p.profile.home = front
				t.check(reg.adopt(p) == with_four, "a newcomer whose home is a dwelling's front is adopted into it")
		t.check(reg.residents(with_four).size() == 4 and reg.capacity(with_four) == 4,
			"the family is four (%d dealt), capacity 4" % dealt_n)
		var fam := reg.residents(with_four)
		t.check(reg.door_point(with_four) == fam[0].profile.home, "the door point is the residents' home")
		t.check(reg.inside(with_four) == 0 and reg.state(with_four) == HouseRegistry.State.EMPTY and reg.lit(with_four, 4) == 0,
			"nobody in: EMPTY, no window lit")
		var ins: Array = []
		var outs: Array = []
		reg.went_in.connect(func(s: Structure, p: Person) -> void: ins.append([s, p]))
		reg.came_out.connect(func(s: Structure, p: Person) -> void: outs.append([s, p]))
		fam[0].night_indoors = true
		reg.step(1.0)
		t.check(reg.inside(with_four) == 1 and reg.state(with_four) == HouseRegistry.State.FEW and reg.lit(with_four, 4) == 1,
			"1 of 4: FEW, 1 lit (inside %d, state %d)" % [reg.inside(with_four), reg.state(with_four)])
		t.check(ins.size() == 1 and ins[0][0] == with_four and ins[0][1] == fam[0], "going in emits went_in(house, person) once")
		fam[1].night_indoors = true
		t.check(reg.inside(with_four) == 2 and reg.state(with_four) == HouseRegistry.State.HALF and reg.lit(with_four, 4) == 2,
			"2 of 4: HALF, 2 lit")
		fam[2].home_sick = true
		fam[2].inside = true
		fam[3].rest_indoors = true
		t.check(reg.inside(with_four) == 4 and reg.state(with_four) == HouseRegistry.State.FULL and reg.lit(with_four, 3) == 3
			and reg.lit(with_four, 4) == 4, "4 of 4 (night, sick at home, resting): FULL, every slot lit")
		reg.step(0.1)
		t.check(ins.size() == 1, "nothing is emitted between the 4 Hz polls")
		reg.step(0.2)
		t.check(ins.size() == 4, "the next poll emits went_in for the three who went in since (%d)" % ins.size())
		fam[0].night_indoors = false
		fam[1].night_indoors = false
		fam[2].home_sick = false
		fam[2].inside = false
		fam[3].rest_indoors = false
		reg.step(1.0)
		t.check(outs.size() == 4 and reg.inside(with_four) == 0, "coming out emits came_out for each (%d)" % outs.size())

		# The whole family killed, then freed: DEAD, after the step that saw it and after their nodes are gone.
		for p in fam:
			(w.field as EnemyField).kill(p, &"test")
		reg.step(1.0)
		t.check(reg.state(with_four) == HouseRegistry.State.DEAD, "every resident killed: DEAD")
		for p in fam:
			crowd.citizens.erase(p)
			(w.field as EnemyField).remove(p)
			p.free()
		t.check(reg.state(with_four) == HouseRegistry.State.DEAD and reg.residents(with_four).is_empty()
			and reg.inside(with_four) == 0 and reg.capacity(with_four) == 4, "after their nodes are freed: still DEAD, no stale ref")
		reg.step(1.0)
		t.check(reg.state(with_four) == HouseRegistry.State.DEAD, "and after the next poll")

	# A family that fled: one killed, the rest escaped (the crowd frees them).
	var fled_house: Structure = null
	for s in reg.houses():
		if s != with_four and reg.is_dwelling(s) and not reg.is_shelter(s) and reg.residents(s).size() >= 3:
			fled_house = s
			break
	t.check(fled_house != null, "a second family of three or more exists")
	if fled_house != null:
		var fam2 := reg.residents(fled_house)
		var dead_one: Person = fam2[0]
		(w.field as EnemyField).kill(dead_one, &"test")
		reg.step(1.0)
		t.check(reg.state(fled_house) != HouseRegistry.State.DEAD and reg.state(fled_house) != HouseRegistry.State.FLED,
			"one dead of the family: neither DEAD nor FLED")
		var escaping := fam2.slice(1)
		for p in escaping:
			(w.field as EnemyField).remove(p)
			crowd.escape(p)
		t.check(reg.state(fled_house) == HouseRegistry.State.FLED, "every living resident escaped: FLED")
		await t.process_frame
		var gone := true
		for p in escaping:
			gone = gone and not is_instance_valid(p)
		t.check(gone and reg.state(fled_house) == HouseRegistry.State.FLED and reg.house_of(dead_one) == fled_house,
			"FLED still after the escaped are freed")
		reg.step(1.0)
		t.check(reg.state(fled_house) == HouseRegistry.State.FLED, "and after the next poll (the freed are not counted dead)")

	# A shelter's inside is its occupants.
	var temple: Structure = null
	for s in reg.houses():
		if s.role == &"temple":
			temple = s
	t.check(temple != null and reg.is_shelter(temple) and not reg.is_dwelling(temple), "the cathedral is a shelter, not a dwelling")
	if temple != null:
		var sent := 0
		for p in crowd.citizens:
			if sent >= 3:
				break
			if not is_instance_valid(p) or not p.is_alive() or p.inside or reg.house_of(p) == temple:
				continue
			if crowd.shelters.send_in(p, temple):
				p.ground_pos = p.shelter_door
				p._goal = Vector2.INF
				sent += 1
		crowd.shelters.step(1.0)
		t.check(crowd.shelters.occupants(temple) == 3 and reg.inside(temple) == crowd.shelters.occupants(temple),
			"after send_in, the cathedral's inside is its occupants (%d, %d)" % [reg.inside(temple), crowd.shelters.occupants(temple)])
		t.check(reg.capacity(temple) == ShelterManager.capacity(temple) and reg.state(temple) == HouseRegistry.State.FEW,
			"3 of the cathedral's 20: FEW")
		t.check(not reg.frightened(temple), "sent in calm: not frightened")
		t.check(reg.trapped(temple) == 0, "nobody trapped under a standing cathedral")

	# Torn down: the crowd keeps no registry, the registry no structure.
	town.teardown()
	t.check(crowd.houses == null and town.house_life == null and reg.houses().is_empty(),
		"teardown drops the registry from the crowd and empties it (no stale Structure refs)")
	_done(w)


static func _capital(t) -> void:
	City.use(&"capital")
	var w := _world(Town.Look.DAY)
	var crowd: Crowd = w.crowd
	var env: EnvironmentField = w.env
	var reg := crowd.houses
	t.check(reg != null, "the Capital in DAY has a registry")
	if reg != null:
		var plots := 0
		var plots_in := 0
		for s in env.structures():
			if s.role == CapitalPlots.ROLE and s.art_tag in CapitalPlots.HOMES:
				plots += 1
				if reg.is_dwelling(s) and reg.houses().has(s):
					plots_in += 1
		t.check(plots > 0 and plots_in == plots, "every HOMES plot is a dwelling (%d of %d)" % [plots_in, plots])
		var anchors: Array = City.current().anchors().get("home", [])
		var homed := 0
		var plot_anchors := 0
		var plot_homed := 0
		for g: Vector2 in anchors:
			var s := reg.dwelling_at(g)
			if s != null:
				homed += 1
		for s in env.structures():
			if s.role == CapitalPlots.ROLE and s.art_tag in CapitalPlots.HOMES:
				var front := Vector2(s.center().x, s.footprint.end.y + HouseRegistry.FRONT)
				if anchors.has(front):
					plot_anchors += 1
					if reg.dwelling_at(front) == s:
						plot_homed += 1
		t.check(anchors.size() > 0 and homed == anchors.size(), "every home anchor has a dwelling (%d of %d)" % [homed, anchors.size()])
		t.check(plot_anchors > 0 and plot_homed == plot_anchors,
			"every HOMES plot's home anchor finds that plot (%d of %d)" % [plot_homed, plot_anchors])
		var housed := 0
		for p in crowd.citizens:
			if reg.house_of(p) != null:
				housed += 1
		t.check(housed > crowd.citizens.size() / 2, "most Capital citizens live in a dwelling (%d of %d)" % [housed, crowd.citizens.size()])
	_done(w)
	City.use(&"aldermere")


static func _is_house_node(n: Node) -> bool:
	return n is HouseLife or n is HouseDayLife or n is HouseDogs or n is HouseHover or n is HouseSounds


static func _current(t) -> void:
	var w := _world(Town.Look.CURRENT)
	var crowd: Crowd = w.crowd
	var untouched := true
	for s in (w.env as EnvironmentField).structures():
		untouched = untouched and s.house_lit == -1 and s.house_slots == 0 and s.house_shadow == -1.0 and s.house_door == 0 \
			and not s.house_day and s.house_fear == 0.0 and s.house_boost == 0.0 and not s.house_fast
	t.check(crowd.houses == null and (w.town as Town).house_life == null, "CURRENT: no registry, no HouseLife")
	t.check(untouched, "CURRENT: every Structure keeps its house_* defaults (house_lit -1)")
	t.check(not (w.town as Town).look_nodes().any(_is_house_node), "CURRENT: none of the house nodes")
	var smoke := (w.town as Town).smoke
	var a_house: Structure = null
	for s in (w.env as EnvironmentField).structures():
		if s.role == &"house":
			a_house = s
			break
	t.check(smoke.levels.is_empty() and smoke.level_of(a_house) == -1, "CURRENT: the smoke has no level map (today's plume)")
	_done(w)

	HouseLife.on = false
	var off := _world(Town.Look.NIGHT)
	t.check((off.crowd as Crowd).houses == null and (off.town as Town).house_life == null, "HouseLife.on off: NIGHT builds no registry")
	_done(off)
	HouseLife.on = true
	var night := _world(Town.Look.NIGHT)
	var nodes := (night.town as Town).look_nodes()
	t.check((night.crowd as Crowd).houses != null and nodes.any(func(n: Node) -> bool: return n is HouseDayLife)
		and nodes.any(func(n: Node) -> bool: return n is HouseDogs) and nodes.any(func(n: Node) -> bool: return n is HouseHover)
		and nodes.any(func(n: Node) -> bool: return n is HouseSounds), "NIGHT: the registry and every house node")
	_done(night)
