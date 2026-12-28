extends RefCounted
## The thick mist of a dawn (DawnMist): two quarters, drawn by the night's own seed; whoever stands in it or looks into it sees less far, whoever
## listens hears as well; no other hour has any, and without one every sight is what it was. (What it looks like: tools/dev/real_light/shots.gd
## --hour=dawn.)

const Host := preload("res://tests/test_mission_tip_host.gd")
const LOADOUT := ["heaven", "tsunami", "cinder", "nova"]


static func run(t) -> void:
	_places(t)
	_seeds(t)
	_sight(t)
	_drawn(t)
	await _missions(t)


static func _places(t) -> void:
	for id: StringName in [&"aldermere", &"capital"]:
		City.use(id)
		var quarters := City.current().mist_quarters()
		var ok := true
		var spots := {}
		for n in 60:
			var m := DawnMist.over(quarters, n)
			var again := DawnMist.over(quarters, n)
			ok = ok and m.rects.size() == DawnMist.DISTRICTS and m.rects == again.rects and m.rects[0] != m.rects[1]
			for r in m.rects:
				ok = ok and quarters.any(func(q: Rect2) -> bool: return q.grow(DawnMist.SPREAD) == r)
				spots[r] = true
			ok = ok and m.rects[0].get_center().distance_to(m.rects[1].get_center()) >= DawnMist.APART * 0.8
		t.check(ok, "%s: two quarters apart from each other, the same for the same seed" % id)
		t.check(spots.size() >= 4, "%s: other dawns lie on other quarters (%d of %d)" % [id, spots.size(), quarters.size()])
		var share := 0.0
		for n in 60:
			for r in DawnMist.over(quarters, n).rects:
				share += r.get_area() / City.current().town().get_area() / 60.0
		t.check(share <= 0.6, "%s: most of the town stays clear (%.2f in mist)" % [id, share])
	City.use(&"aldermere")
	t.check(DawnMist.over([], 7) == null, "a place with no quarters has no mist")


static func _seeds(t) -> void:
	var s := GodSlot.make(1, "ruin", 11)
	var a := GodNight.mist_seed(s, "warning")
	t.check(a == GodNight.mist_seed(s, "warning") and a != GodNight.mist_seed(s, "festival"), "a mission's mist has a seed of its own")
	s.night += 1
	t.check(a != GodNight.mist_seed(s, "warning"), "and another the next night")


## Sight in the shared places: a pair of points in the clear, one in the mist, both.
static func _sight(t) -> void:
	var s := Host.world(t, Vector2(640.0, 360.0))
	var c: Crowd = s.crowd
	var man: Person = c.soldiers[0]
	for p: Person in c.citizens + c.soldiers:
		p.ground_pos = Vector2(-60.0, -60.0)  # (nobody near the two spots but him)
	c.sight_scale = NightRules.DAY_SIGHT
	var m := DawnMist.new()
	m.rects.append(Rect2(0.0, 0.0, 8.0, 8.0))
	var inside := Vector2(4.0, 4.0)
	var out_a := Vector2(-6.0, 4.0)
	var out_b := Vector2(-9.0, 4.0)
	man.ground_pos = out_a - Vector2(c.witness_reach(man) * 0.8, 0.0)
	var before := [c.sight_scale_at(out_a, inside), c.witness_reach(man, false, out_a), c.nearest_witness(out_a) == man]
	t.check(before == [NightRules.DAY_SIGHT, c.witness_reach(man), true], "no mist: the sight of before (%s)" % [before])
	c.mist = m
	t.check(m.covers(inside) and not m.covers(out_a) and not m.covers(Vector2.INF), "it covers its quarter and nothing else")
	t.check(c.sight_scale_at(out_a, out_b) == NightRules.DAY_SIGHT and c.mist_share(out_a, out_b) == 1.0, "a line in the clear is untouched")
	var hazy := NightRules.DAY_SIGHT * DawnMist.SIGHT
	t.check(is_equal_approx(c.sight_scale_at(inside, out_a), hazy) and is_equal_approx(c.sight_scale_at(out_a, inside), hazy)
		and is_equal_approx(c.sight_scale_at(inside, inside), hazy), "in it, into it and across it one sees %.2f as far, once" % hazy)
	t.check(is_equal_approx(c.mist_share(out_a, inside), DawnMist.SIGHT) and is_equal_approx(c.mist_share(out_a, inside, true) * c.sight_scale, hazy),
		"the reaches with no scale of their own lose the same share")
	c.sight_scale = 0.3  # (an Evernight sees less than the mist leaves)
	t.check(c.sight_scale_at(out_a, inside) == 0.3 and c.mist_share(out_a, inside, true) == 1.0, "a darker night keeps its own sight")
	c.sight_scale = NightRules.DAY_SIGHT
	# A death, a cast's witness, a mission's guard: each at a distance between the two reaches.
	var reach := c.witness_reach(man)
	var at := Vector2(1.0, 4.0)
	man.ground_pos = at - Vector2(reach * 0.8, 0.0)
	c.mist = null
	var clear := [c.nearest_witness(at) == man, c.sign_witness([at], Crowd.DOOM_WITNESS) == man, (s.d as MissionDirector)._sees(man, at, reach, null)]
	c.mist = m
	var misty := [c.nearest_witness(at) == man, c.sign_witness([at], Crowd.DOOM_WITNESS) == man, (s.d as MissionDirector)._sees(man, at, reach, null)]
	t.check(clear == [true, true, true] and misty == [false, false, false], "a death, a cast and a guard's sight at %.1f: seen in the clear, lost in the mist (%s, %s)" \
		% [reach * 0.8, clear, misty])
	t.check(c.sign_witness([at], reach, 0.0, false) == man, "a noise is heard as far as ever")
	var d: MissionDirector = s.d
	d._by_ear = true
	t.check(d._sees(man, at, reach, null), "and so is a shout")
	d._by_ear = false
	man.ground_pos = at - Vector2(reach * 0.5, 0.0)
	t.check(c.nearest_witness(at) == man and d._sees(man, at, reach, null), "near by he sees it still")
	c.clear()
	t.check(c.mist == null, "it goes with the crowd")
	Host.done(t, s)


static func _drawn(t) -> void:
	for id: StringName in [&"aldermere", &"capital"]:
		City.use(id)
		var env := EnvironmentField.new()
		env.lights = LightField.new()
		var ground := Node2D.new()
		var town := Town.new()
		town.look = Town.Look.DAY
		town.hour = TownHour.DAWN
		town.build(env, ground)
		var before := town.look_nodes().size()
		town.lay_mist(null)
		t.check(town.look_nodes().size() == before, "%s: no mist, nothing drawn" % id)
		var m := DawnMist.over(City.current().mist_quarters(), 3)
		town.lay_mist(m)
		var banks := town.look_nodes().filter(func(n: Node) -> bool:
			return n is Polygon2D and n.material is ShaderMaterial and (n.material as ShaderMaterial).shader == preload("res://src/game/town/mist_bank.gdshader"))
		var thin := true
		var held := true
		for b: Polygon2D in banks:
			thin = thin and ((b.material as ShaderMaterial).get_shader_parameter("mist_col") as Color).a <= 0.55
			var foot := Iso.screen_to_ground(b.position)
			held = held and m.covers(foot)
		t.check(banks.size() >= 8 and banks.size() <= 80 and thin and held, "%s: low thin banks stand on its ground (%d)" % [id, banks.size()])
		town.teardown()
		var lights := env.lights
		town.free()
		env.clear()
		env.free()
		ground.free()
		lights.free()
	City.use(&"aldermere")


## A Mission lays it on a dawn and at no other hour.
static func _missions(t) -> void:
	for row: Array in [[Town.Look.DAY, TownHour.DAWN, true], [Town.Look.DAY, TownHour.NOON, false], [Town.Look.DAY, TownHour.EVENING, false],
			[Town.Look.NIGHT, TownHour.DAWN, false]]:
		City.use(&"aldermere")
		var m: Mission = load("res://scenes/mission.tscn").instantiate()
		m.autostart = false
		m.look_override = row[0]
		m.hour_override = row[1]
		m.mist_seed = 5
		t.root.add_child(m)
		if not m.is_prewarmed:
			await m.prewarmed
		m.start(PackedStringArray(LOADOUT), 7)
		var mist := m._crowd.mist
		t.check((mist != null) == bool(row[2]), "look %d, hour %d: %s" % [row[0], row[1], "mist" if row[2] else "no mist"])
		if mist != null:
			t.check(mist.rects == DawnMist.over(City.current().mist_quarters(), 5).rects, "laid by the mission's mist seed")
			var cards: Array = MissionInfo.panel_for(m._rules)["cards"]
			t.check(String(cards[-1]["title"]) == "The mist" and String(cards[-1]["text"]).length() <= MissionInfo.TEXT_MAX, "and the info panel tells of it")
		m.queue_free()
		await t.process_frame
