extends RefCounted
## WarRiders (Crusade War 2 Task 4): the riders' entry edge and lane in all 72 layouts: the edge opposite the knights' flank, the lane clear of the wood, the hill, our tents, the farm's
## solids and the wall, walkable on the War Field's real grid, and the constants the spec names.


## A headless War Field pocket world (the grid the wall, tents and farm are blockers in), as test_war_field builds one.
static func pocket(picks := [0, 0, 0, 0, 0]) -> Dictionary:
	var city := WarFieldCity.new(WarField.fixed(picks))
	city.town_name = "Aldermere"
	City.register(&"crusade_field", city)
	City.use(&"crusade_field")
	var env := EnvironmentField.new()
	var world := Node2D.new()
	env.world_parent = world
	var ground := Node2D.new()
	var town := Town.new()
	town.look = Town.Look.NIGHT
	town.build(env, ground)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = City.current().map()
	var crowd := Crowd.new().setup(field, env, town, grid, world, 5)
	crowd.profile = ResponseProfile.for_tier(ResponseProfile.Tier.PREPARED)
	crowd.spawn(0, 0)
	Person.frame_no = 0
	var d := MissionDirector.new()
	d.crowd = crowd
	return {"city": city, "env": env, "town": town, "grid": grid, "world": world, "ground": ground, "field": field, "crowd": crowd, "d": d}


static func pocket_done(s: Dictionary) -> void:
	Person.frame_no = -1
	(s.crowd as Crowd).clear()
	(s.field as EnemyField).clear()
	(s.field as EnemyField).free()
	(s.town as Town).teardown()
	(s.env as EnvironmentField).clear()
	(s.env as EnvironmentField).free()
	(s.town as Town).free()
	(s.crowd as Crowd).free()
	(s.world as Node).free()
	(s.ground as Node).free()
	City.use(&"aldermere")


static func run(t) -> void:
	_numbers(t)
	_all_layouts(t)
	_real_grid(t)


static func _numbers(t) -> void:
	t.check(WarRiders.RIDERS_AT == 120.0 and WarRiders.TELEGRAPH == 8.0, "the riders come at 120 s, telegraphed 8 s ahead")
	t.check(WarRiders.banner_words(WarField.fixed([0, 0, 0, 0, 0])) == "RIDERS ON THE SOUTH EDGE" and WarRiders.banner_words(WarField.fixed([0, 0, 1, 0, 0])) == "RIDERS ON THE NORTH EDGE",
		"the banner names the edge opposite the knights' flank")


## The lane's points every half unit.
static func _samples(lane: PackedVector2Array) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in range(1, lane.size()):
		var n := int(lane[i - 1].distance_to(lane[i]) / 0.5)
		for k in n + 1:
			out.append(lane[i - 1].lerp(lane[i], float(k) / float(maxi(n, 1))))
	return out


static func _all_layouts(t) -> void:
	var bad := ""
	var opposite := true
	var count := 0
	for picks in WarField.combinations():
		count += 1
		var f := WarField.fixed(picks)
		var e := WarRiders.entry(f)
		var from: Vector2 = e.from
		var lane: PackedVector2Array = e.lane
		if e.edge != ("SOUTH" if f.flank_north() else "NORTH"):
			opposite = false
		if not WarField.MAP.has_point(from) or absf(from.y) < WarField.MAP.end.y - 1.0 or lane[0] != from:
			bad = "%s: the entry is not on the map's edge (%s)" % [str(picks), str(from)]
		var blockers := WarFieldCity.new(f).blockers()
		for p in _samples(lane):
			if bad != "":
				break
			if not WarField.MAP.has_point(p):
				bad = "%s: lane point %s leaves the map" % [str(picks), str(p)]
			elif WarField.HILL.has_point(p) or WarField.WOOD.has_point(p) or WarField.WALL.has_point(p):
				bad = "%s: lane point %s is on the hill, the wood or the wall" % [str(picks), str(p)]
			else:
				for r in blockers:
					if r.grow(0.5).has_point(p):
						bad = "%s: lane point %s is within 0.5 of the blocker %s" % [str(picks), str(p), str(r)]
						break
		# The lane ends away from the road (a squad that reaches it fights on the flank, not on the road's line).
		var road := f.road()
		var end: Vector2 = lane[lane.size() - 1]
		for i in range(1, road.size()):
			if Geometry2D.get_closest_point_to_segment(end, road[i - 1], road[i]).distance_to(end) < 2.0:
				bad = "%s: the lane ends on the road" % str(picks)
	t.check(count == 72 and opposite, "the entry is the edge opposite the knights' flank in all 72 layouts")
	t.check(bad == "", "the lane is on the map, off the hill, the wood, the wall and every blocker, and ends off the road in all 72 layouts (%s)" % bad)


static func _real_grid(t) -> void:
	for picks in [[0, 0, 0, 0, 0], [2, 1, 1, 2, 1]]:
		var s := pocket(picks)
		var grid: WalkGrid = s.grid
		var e := WarRiders.entry((s.city as WarFieldCity).field)
		var lane: PackedVector2Array = e.lane
		var open := true
		for p in _samples(lane):
			open = open and grid.walkable(p)
		t.check(open, "%s: every lane point is walkable ground on the real grid" % str(picks))
		t.check(not grid.path(lane[0], lane[lane.size() - 1]).is_empty(), "%s: the grid has a path from the edge to the lane's end" % str(picks))
		pocket_done(s)
