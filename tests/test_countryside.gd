extends RefCounted
## The living countryside (docs/superpowers/specs/2026-12-29-living-countryside.md): herds that graze, rest and move on in the pastures and past
## the map's edge, their shepherd and dog, and the farms out there with their reapers. Drawing only: nothing of it is a structure or a citizen.


static func run(t) -> void:
	var look: int = TownLook.active
	_sheets(t)
	for id: StringName in [&"aldermere", &"capital"]:
		City.use(id)
		TownLook.active = Town.Look.DAY
		_land(t, id)
		_herds(t, id)
		_reapers(t, id)
	City.use(&"aldermere")
	_night(t)
	_danger(t)
	_off(t)
	_town(t)
	TownLook.active = look


static func _sheets(t) -> void:
	for n: String in FarmStock.SHEEP + FarmStock.COWS:
		var s := FarmStock.sheet(n)
		var ok := not s.is_empty() and (s.frames as Array).size() == FarmStock.Row.size()
		for row: int in FarmStock.Row.values():
			ok = ok and FarmStock.frames(n, row) >= 2 and FarmStock.frames(n, row) * int(s.cell) <= (s.tex as Texture2D).get_width()
		t.check(ok, "%s has every row of moves" % n)
	for f: String in ["field_cut", "stook_1", "stook_2", "stook_3", "haystack"]:
		t.check(ResourceLoader.exists(FarFarms.FARM + f + ".png"), "%s is painted" % f)


## The farms lie past the map's edge, inside the drawn ground, dry, off the roads and off each other.
static func _land(t, id: StringName) -> void:
	var list := FarFarms.pieces()
	var map := City.current().map()
	var outer := TownFloor.drawn_area()
	var inside := 0
	var wet := 0
	var road := 0
	var over := 0
	var bad := ""
	for i in list.size():
		var r: Rect2 = list[i].rect
		if map.intersects(r) or not outer.encloses(r):
			inside += 1
			bad += " %s%s" % [list[i].set, r]
		for g: Vector2 in [r.position, r.end, r.get_center(), Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
			if TownFloor.wet(g):
				wet += 1
				bad += " wet %s%s" % [list[i].set, r]
			for line: Array in TownFloor.border_roads():
				if TownFloor._near_polyline(g, line[0], float(line[1])):
					road += 1
					bad += " road %s%s" % [list[i].set, r]
		for j in range(i + 1, list.size()):
			if list[i].set != "stook" and list[j].set != "stook" and r.grow(-0.02).intersects(list[j].rect):
				over += 1
				bad += " %s over %s" % [list[i].set, list[j].set]
		for f: Dictionary in FarFarms.flocks():
			if (f.area as Rect2).intersects(r):
				over += 1
				bad += " %s in a flock" % list[i].set
	t.check(list.size() > 40, "%s: %d pieces of farm past the map's edge" % [id, list.size()])
	t.check(inside == 0 and wet == 0 and road == 0 and over == 0, "%s: all on their own dry ground there (%s)" % [id, bad.left(300)])
	for f: Dictionary in FarFarms.flocks():
		var a: Rect2 = f.area
		var dry := outer.encloses(a) and not map.intersects(a)
		for g: Vector2 in [a.position, a.end, a.get_center(), Vector2(a.position.x, a.end.y), Vector2(a.end.x, a.position.y)]:
			dry = dry and not TownFloor.wet(g)
		t.check(dry, "%s: the flock at %s has dry ground past the edge" % [id, a])
	var trees := 0
	for d in TownDecor.border_trees():
		trees += int(FarFarms.clears(d.at))
	t.check(trees == 0, "%s: the woods leave the farms room" % id)
	t.check(City.current().structures().size() == _structures(id), "%s: no structure is added for them" % id)


static func _structures(id: StringName) -> int:
	Herds._off = true
	City.use(id)
	var n := City.current().structures().size()
	Herds._off = false
	return n


## Two minutes of grazing: they stay on their ground, keep their distance, walk, rest and look up.
static func _herds(t, id: StringName) -> void:
	var h := Herds.new().setup()
	t.check(h.count() >= 20, "%s: %d animals at grass" % [id, h.count()])
	var seen := {}
	var out := 0
	var near := 0
	var looks := 0
	var start := {}
	for herd in h._herds:
		for v in herd.beasts:
			start[v] = v.at
	for i in 1200:
		h.step(0.1)
		if i % 20 != 0:
			continue
		for herd in h._herds:
			for v in herd.beasts:
				seen[v.state] = int(seen.get(v.state, 0)) + 1
				out += int(not herd.area.grow(0.01).has_point(v.at))
				for o in herd.beasts:
					if o != v:
						looks += 1
						near += int(v.at.distance_to(o.at) < float(Herds.ROOM[v.cow]) * 0.45)
	t.check(out == 0, "%s: none leaves its ground (%d)" % [id, out])
	t.check(near * 200 < looks, "%s: they do not stand in each other (%d of %d pairs)" % [id, near, looks])
	for s: int in [Herds.GRAZING, Herds.WALKING, Herds.LOOKING, Herds.LYING]:
		t.check(int(seen.get(s, 0)) > 0, "%s: some are seen in state %d" % [id, s])
	t.check(not seen.has(Herds.BOLTING) and not seen.has(Herds.DEAD), "%s: nothing frightens them unasked" % id)
	var moved := 0
	for v: Herds.Beast in start:
		moved += int(v.at.distance_to(start[v]) > 1.0)
	t.check(moved * 2 > start.size(), "%s: the herds have moved on (%d of %d)" % [id, moved, start.size()])
	var keepers := 0
	for herd in h._herds:
		if herd.keeper != null:
			keepers += 1
			t.check(herd.area.grow(0.01).has_point(herd.keeper.at), "%s: the shepherd is with the flock" % id)
	t.check(keepers == FarFarms.flocks().size(), "%s: a shepherd for each flock out there" % id)
	h.free()


static func _farms() -> Array:
	var env := EnvironmentField.new()
	env.lights = LightField.new()
	return [FarFarms.new().setup(null, env), env]


static func _close(parts: Array) -> void:
	var f: FarFarms = parts[0]
	var env: EnvironmentField = parts[1]
	f.flat.free()
	if f.smoke != null:
		f.smoke.free()
	f.free()
	env.lights.free()
	env.free()


static func _reapers(t, id: StringName) -> void:
	var parts := _farms()
	var f: FarFarms = parts[0]
	t.check(f.reapers.size() == FarFarms.REAPERS.size(), "%s: %d cut the corn" % [id, f.reapers.size()])
	var out := 0
	var went := 0.0
	for i in 1500:
		for p in f.reapers:
			var was := p.at
			p.step(0.1)
			went += was.distance_to(p.at)
			out += int(not p.field.has_point(p.at))
	t.check(out == 0 and went > 10.0, "%s: they work along the edge of the corn and stay in the field (%.0f units, %d out)" % [id, went, out])
	var p0 := f.reapers[0]
	f._on_danger("smite", [p0.at], 2.0)
	t.check(p0.state == FarFarms.Reaper.FALLEN and f.reapers[2].state in [FarFarms.Reaper.FLEEING, FarFarms.Reaper.FALLEN], "%s: one struck falls, the others run" % id)
	for i in 200:
		for p in f.reapers:
			p.step(0.1)
	var gone := true
	for p in f.reapers:
		gone = gone and (p.state == FarFarms.Reaper.FALLEN or p.state == FarFarms.Reaper.AWAY)
	t.check(gone, "%s: they are behind their door" % id)
	_close(parts)


static func _night(t) -> void:
	TownLook.active = Town.Look.NIGHT
	var h := Herds.new().setup()
	var lying := 0
	var asleep := 0
	for herd in h._herds:
		t.check(herd.keeper == null and herd.dog == null, "no shepherd is out by night")
		for v in herd.beasts:
			lying += int(v.state == Herds.LYING)
			asleep += int(v.asleep and v.dreams)
	t.check(lying * 10 >= h.count() * 6, "most lie by night (%d of %d)" % [lying, h.count()])
	t.check(asleep > 2, "some of them dream (%d)" % asleep)
	h.free()
	var parts := _farms()
	t.check((parts[0] as FarFarms).reapers.is_empty(), "nobody reaps by night")
	var far := parts[0] as FarFarms
	(parts[1] as EnvironmentField).lights.ambient = 0.5
	far._lit()
	var bright := not far._homes.is_empty()
	for v in far._homes:
		var over := v.get_parent()
		while over is CanvasItem and over != far:
			bright = bright and (over as CanvasItem).modulate.get_luminance() > 0.6
			over = over.get_parent()
		bright = bright and is_equal_approx(v._mat.get_shader_parameter("ambient"), 0.5)
	t.check(bright, "a dark world darkens the far homes through their own shader, which spares the lamps")
	t.check(FarFarms.lights().size() >= 3, "windows are lit in some of the farms")
	var awake := FarFarms.pieces().filter(func(p: Dictionary) -> bool: return p.get("awake", false))
	t.check(awake.size() == FarFarms.lights().size() and awake.all(func(p: Dictionary) -> bool: return SpriteArt.slot_count(p.art) > 0),
		"a farm with light on the grass has windows that can be lit")
	_close(parts)
	TownLook.active = Town.Look.DAY


static func _danger(t) -> void:
	var h := Herds.new().setup()
	var herd: Herds.Herd = h._herds[0]
	var hit: Herds.Beast = herd.beasts[0]
	h._on_danger("smite", [hit.at], 1.5)
	var dead := 0
	var bolting := 0
	for v in herd.beasts:
		dead += int(v.state == Herds.DEAD)
		bolting += int(v.state == Herds.BOLTING)
	t.check(hit.state == Herds.DEAD and dead < herd.beasts.size() and bolting > 0, "a danger kills under it and scares the rest (%d dead, %d running)" % [dead, bolting])
	var at := hit.at
	for i in 100:
		h.step(0.1)
	var still := 0
	for v in herd.beasts:
		still += int(v.state == Herds.BOLTING)
	t.check(hit.at == at and hit.state == Herds.DEAD and still == 0, "the dead lie where they fell, the living calm down")
	h.free()
	_dog(t)


## The dog flees with the shepherd, comes back with them, and stays by one who has fallen.
static func _dog(t) -> void:
	for falls: bool in [false, true]:
		var h := Herds.new().setup()
		var herd: Herds.Herd = null
		for one in h._herds:
			if one.dog != null and one.keeper != null and one.keeper.home != Vector2.INF:
				herd = one
		t.check(herd != null, "a flock has a shepherd with a home and a dog")
		if herd == null:
			h.free()
			return
		var k := herd.keeper
		var d := herd.dog
		h._on_danger("smite", [k.at if falls else k.at + Vector2(0.0, 2.0)], 1.0 if falls else 0.5)
		t.check(k.state == (Herds.FALLEN if falls else Herds.FLEEING), "the shepherd %s" % ("falls" if falls else "flees"))
		var most := 0.0
		for i in 60:
			h.step(0.1)
			most = maxf(most, d.at.distance_to(k.at))
		if falls:
			t.check(d.state == Herds.WAITING and d.visible and d.at.distance_to(k.at) < 1.2, "the dog stays beside the shepherd who fell")
		else:
			t.check(most < 3.0, "the dog runs with the shepherd (%.1f away at most)" % most)
			for i in 200:
				h.step(0.1)
			t.check(k.state == Herds.AWAY and not k.visible and not d.visible, "both are indoors")
			for i in 900:
				h.step(0.1)
			t.check(k.visible and d.visible and d.at.distance_to(k.at) < herd.wide * 3.0 + 3.0 and herd.area.grow(0.6).has_point(d.at), "and both come out again")
		h.free()


## Off, and in the CURRENT look, the pastures and the woods are as they were; no list of pieces, so no seed, changes either way.
static func _off(t) -> void:
	var n := TownDecor.spots().size()
	var trees := TownDecor.border_trees().size()
	Herds._off = true
	t.check(not Herds.on() and not FarFarms.on() and FarFarms.pieces().is_empty() and FarFarms.tracks().is_empty(), "--country=off: no farms")
	t.check(TownDecor.spots().size() == n and TownDecor.border_trees().size() > trees, "the list of the town's pieces is the same, the woods are whole again")
	Herds._off = false
	TownLook.active = Town.Look.CURRENT
	t.check(not Herds.on() and not FarFarms.on(), "nothing in CURRENT")
	TownLook.active = Town.Look.DAY


static func _town(t) -> void:
	var env := EnvironmentField.new()
	env.lights = LightField.new()
	env.world_parent = Node2D.new()
	var ground := Node2D.new()
	var town := Town.new()
	town.look = Town.Look.DAY
	town.build(env, ground)
	t.check(town.far_farms != null and town.herds != null and town.herds.count() > 20, "a DAY town has its farms and herds")
	var sheep := 0
	for d in town.standing():
		sheep += int(d.kind in [Decor.Kind.SHEEP, Decor.Kind.COW])
	t.check(sheep == 0, "the old pasture animals are gone from it (%d)" % sheep)
	t.check(town.far_farms.flat.get_index() < town.forest.get_index(), "the far fields lie under the woods")
	town.teardown()
	t.check(town.far_farms == null and town.herds == null, "and none once it is taken down")
	town.free()
	env.clear()
	env.world_parent.free()
	env.lights.free()
	env.free()
	ground.free()
