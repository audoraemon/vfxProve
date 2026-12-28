extends RefCounted
## The living air (docs/superpowers/specs/2026-12-28-living-air.md): clouds, smoke, leaves and now and then a light rain. DAY and NIGHT only,
## looks only. (What it looks like: tools/dev/real_light/shots.gd with --rain=on|quick|off and --hearths=1.)


static func run(t) -> void:
	var was: int = TownAir._on
	TownAir._on = 1
	_where(t)
	_weather(t)
	_smoke(t)
	_in_town(t)
	TownAir._on = was


static func _build(look: int) -> Array:
	var env := EnvironmentField.new()
	env.lights = LightField.new()
	var ground := Node2D.new()
	var town := Town.new()
	town.look = look
	town.build(env, ground)
	return [town, env, ground]


static func _free(parts: Array) -> void:
	var town: Town = parts[0]
	var env: EnvironmentField = parts[1]
	var lights := env.lights
	town.teardown()
	town.free()
	env.clear()
	env.free()
	(parts[2] as Node).free()
	lights.free()


static func _where(t) -> void:
	var look: int = TownLook.active
	TownLook.active = Town.Look.CURRENT
	t.check(not TownAir.on(), "CURRENT keeps its still air")
	TownLook.active = Town.Look.DAY
	t.check(TownAir.on(), "DAY has the living air")
	TownAir._on = 0
	t.check(not TownAir.on(), "--air=off has none")
	TownAir._on = 1
	TownLook.active = look


## Six hours of weather, stepped ten times a second.
static func _weather(t) -> void:
	seed(5)
	var next := randi()
	seed(5)
	var air := TownAir.new().setup(null, Town.Look.DAY)
	air._rng.seed = 11
	air._look_at = 1.0e9  # (no town to look at)
	var falls := 0
	var fell := 0.0
	var longest := 0.0
	var span := 0.0
	var inside := true
	var wet_first := true
	for i in 6 * 36000:
		var before := air.rain
		air.step(0.1)
		inside = inside and minf(air.rain, minf(air.wet, air.overcast)) >= 0.0 and maxf(air.rain, maxf(air.wet, air.overcast)) <= 1.0
		wet_first = wet_first and not (air.rain > 0.0 and air.overcast < 0.05)
		if air.rain > 0.0:
			falls += 1 if before <= 0.0 else 0
			fell += 0.1
			span += 0.1
			longest = maxf(longest, span)
		else:
			span = 0.0
	t.check(randi() == next, "the weather throws none of the game's dice")
	t.check(inside and wet_first, "rain, sky and wet stay between 0 and 1, and it never rains from a clear sky")
	t.check(falls > 15 and falls < 60, "it rains now and then: %d times in six hours" % falls)
	t.check(fell < 6 * 3600 * 0.2 and longest < TownAir.LASTS.y + TownAir.DULL + TownAir.GO, "and not for long (%d s in all, the longest %d s)" % [fell, longest])
	# It dries up.
	air.raining = false
	air.left = 1.0e6
	air.wet = 1.0
	for i in int((TownAir.GO + TownAir.DULL + TownAir.DRYING) * 10.0) + 20:
		air.step(0.1)
	t.check(air.rain == 0.0 and air.wet == 0.0 and air.overcast == 0.0, "after a rain the sky clears and the stones dry")
	air.rain = 0.5
	air._process(0.0)
	t.check(is_equal_approx(TownAir.falling, 0.5), "who listens hears how hard it rains")
	air._exit_tree()
	t.check(TownAir.falling == 0.0, "and nothing once the town is gone")
	# A town on fire is not rained on.
	air.raining = true
	air.left = 60.0
	air.overcast = 1.0
	air.rain = 1.0
	air._burns = true
	for i in 30:
		air.step(0.1)
	t.check(not air.raining and air.rain == 0.0, "a rain leaves at once when the town takes fire")
	air.left = 0.05
	air.step(0.1)
	t.check(not air.raining and air.left > 60.0, "and none begins while it burns")
	air.free()


static func _smoke(t) -> void:
	var p := ChimneySmoke.PLUME_OF
	t.check(p[0].x == 0.0 and p[1].x < p[2].x and p[2].x < p[3].x and p[1].y < p[2].y and p[2].y < p[3].y,
		"a plume tells the house's smoke level: none, thin, normal, thick")


static func _in_town(t) -> void:
	TownAir._on = 0
	var still := _build(Town.Look.DAY)
	var plain: Array = (still[1] as EnvironmentField).structures().map(func(s: Structure): return [s.kind, s.footprint, s.hp])
	t.check((still[0] as Town).air == null and not (still[0] as Town).smoke.plumes, "--air=off: no air, and the chimneys smoke as before")
	_free(still)
	TownAir._on = 1
	for look: int in [Town.Look.DAY, Town.Look.NIGHT]:
		var parts := _build(look)
		var town: Town = parts[0]
		var air := town.air
		var name := "DAY" if look == Town.Look.DAY else "NIGHT"
		t.check(air != null and town.look_nodes().has(air) and air.grade != null, "%s: the town has its air" % name)
		t.check((parts[1] as EnvironmentField).structures().map(func(s: Structure): return [s.kind, s.footprint, s.hp]) == plain,
			"%s: and not a building is different for it" % name)
		var mat := air.grade.mat
		t.check(float(mat.get_shader_parameter("cloud")) > 0.0, "%s: clouds cast their shadows" % name)
		# The wet lies on the floor, under everything else on the ground, and only when it is wet.
		var ground: Node2D = parts[2]
		air._send()
		t.check(not air.ground_wet.visible, "%s: dry stones cost nothing" % name)
		t.check(air.ground_wet.get_index() == town.floor_node.get_index() + 1 and (town.water == null or town.water.get_index() > air.ground_wet.get_index()),
			"%s: the wet lies on the floor, under the river and the plants" % name)
		air.wet = 1.0
		air.rain = 1.0
		air.overcast = 1.0
		air._send()
		t.check(air.ground_wet.visible and float(mat.get_shader_parameter("rain")) == 1.0 and float(mat.get_shader_parameter("overcast")) == 1.0,
			"%s: rain reaches the ground and the sky" % name)
		t.check(air.shadows.all(func(g: CanvasGroup): return g.modulate.a < 0.5) and air.beams.all(func(b: Polygon2D): return b.self_modulate.a == 0.0),
			"%s: under a closed sky the cast shadows fade and no sunbeam falls" % name)
		air.wet = 0.0
		air.rain = 0.0
		air.overcast = 0.0
		air._send()
		t.check(not air.ground_wet.visible and air.shadows.all(func(g: CanvasGroup): return g.modulate.a == 1.0)
			and air.beams.all(func(b: Polygon2D): return b.self_modulate.a == 1.0), "%s: and everything is as it was" % name)
		if look == Town.Look.DAY:
			_paving(t)
			_leaves(t, town, air)
			_plumes(t, town)
		_free(parts)
		t.check(town == null or not is_instance_valid(air), "%s: the town takes its air with it" % name)


static func _paving(t) -> void:
	var area := TownFloor.drawn_area()
	var img := TownAir.paving(area)
	var at := func(g: Vector2) -> float: return img.get_pixelv(Vector2i((g - area.position) * TownAir.MASK)).r
	var plazas: Array = TownFloor._geo().plazas
	t.check(at.call((plazas[0] as Rect2).get_center()) > 0.95, "puddles gather on the square")
	t.check(at.call(City.current().fields()[0].get_center()) < 0.05, "and none in a field")


static func _leaves(t, town: Town, air: TownAir) -> void:
	var a := air.leaf_spots()
	t.check(a.size() > 100 and a.size() < TownAir.LEAVES_MAX, "leaves come off the trees (%d)" % a.size())
	t.check(a.all(func(d: Dictionary): return d.fall > 5.0 and d.fall <= 96.0 and d.phase >= 0.0 and d.phase < 1.0 and d.hue < 1.0),
		"every leaf has a way to fall")
	t.check(str(a) == str(air.leaf_spots()), "the same ones each time")
	air._drop_fallen()
	var fell := 0
	for s in town._built:
		if s.kind == Structure.Kind.TREE and fell < 5:
			s.damage(1.0e6, s.center(), &"impact")
			fell += 1
	air._drop_fallen()
	t.check(air.leaves[0].from.size() < a.size(), "a tree that came down sheds no more (%d, %d before)" % [air.leaves[0].from.size(), a.size()])


static func _plumes(t, town: Town) -> void:
	var smoke := town.smoke
	t.check(smoke.plumes and smoke._shown.size() == smoke._houses.size(), "every chimney has its plume")
	var h: Structure = smoke._houses[0]
	smoke.levels[h] = 3
	for i in 60:
		smoke._step_plumes()
	t.check(smoke._shown[0] == ChimneySmoke.PLUME_OF[3], "a full house smokes thickly")
	smoke.levels[h] = 1
	smoke._step_plumes()
	t.check(smoke._shown[0].x < 1.0 and smoke._shown[0].x > ChimneySmoke.PLUME_OF[1].x, "a hearth dies down slowly")
	for i in 60:
		smoke._step_plumes()
	t.check(smoke._shown[0] == ChimneySmoke.PLUME_OF[1], "to a thin smoke")
	smoke.levels[h] = 0
	for i in 60:
		smoke._step_plumes()
	t.check(smoke._shown[0].x == 0.0, "and an empty house has none")
	smoke.levels[h] = 3
	for i in 60:
		smoke._step_plumes()
	h.damage(1.0e6, h.center(), &"impact")
	smoke._step_plumes()
	t.check(smoke._shown[0] == Vector2.ZERO, "a house that fell stops smoking at once")
