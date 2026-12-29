extends RefCounted
## The living river (RiverLife): boats that go up and down it in convoys, a fisher at anchor and families of ducks. Drawing only: nothing of it is
## a structure or a citizen.


static func run(t) -> void:
	var look: int = TownLook.active
	_art(t)
	for id: StringName in [&"aldermere", &"capital"]:
		City.use(id)
		TownLook.active = Town.Look.DAY
		_waters(t, id)
		_traffic(t, id)
	City.use(&"aldermere")
	_night(t)
	_danger(t)
	_bridge(t)
	RiverLife._read = true
	RiverLife._off = true
	t.check(not RiverLife.on(), "--river=off: the old river")
	RiverLife._off = false
	TownLook.active = Town.Look.CURRENT
	t.check(not RiverLife.on(), "nothing in CURRENT")
	TownLook.active = Town.Look.DAY
	_town(t)
	TownLook.active = look


static func _art(t) -> void:
	for kind: String in ["skiff", "fisher"] + RiverLife.LOADS:
		for way: String in ["down", "up"]:
			var a := RiverLife.art(kind + "_" + way)
			t.check(not a.is_empty() and a.tex.get_size() == a.size and a.front.get_size() == a.size and a.low.get_width() == int(a.size.x)
				and Rect2(Vector2.ZERO, a.size).has_point(a.anchor), "%s_%s has its hull, its near side and its waterline" % [kind, way])
	t.check(RiverLife.ducks_sheet().get_size() == RiverLife.DUCK * Vector2(RiverLife.Col.size(), 3), "a drake, a hen and a duckling have every move")
	for design in RiverLife.ROWERS:
		t.check(PeopleArt.has(design), "%s can row" % design)


static func _river() -> Array:
	var env := EnvironmentField.new()
	env.lights = LightField.new()
	for r: Rect2 in ([TownLayout.BRIDGE] if City.current().id() == &"aldermere" else []):
		var s := Structure.new()
		s.kind = Structure.Kind.BRIDGE
		s.role = &"bridge"
		s.footprint = r
		env._structures.append(s)
	return [RiverLife.new().setup(env), env]


static func _close(parts: Array) -> void:
	(parts[0] as Node).free()
	var env := parts[1] as EnvironmentField
	for s in env._structures:
		s.free()
	env._structures.clear()
	env.lights.free()
	env.free()


static func _waters(t, id: StringName) -> void:
	var w: Dictionary = RiverLife.WATERS[id]
	var parts := _river()
	var v: RiverLife = parts[0]
	var dry := 0
	var close := 0
	var x: float = w.x.x
	while x <= w.x.y:
		for dy: float in [-0.4, 0.0, 0.3]:
			dry += int(not TownFloor.wet(Vector2(x, v.lane_y(x) + dy)))
		for m in City.current().boats():
			close += int(Vector2(x, v.lane_y(x)).distance_to(m) < RiverLife.CLEAR - 0.05)
		x += 0.25
	t.check(dry == 0, "%s: the boats' lane is on the water all the way (%d dry)" % [id, dry])
	t.check(close == 0, "%s: and it goes round the boats that lie moored (%d too close)" % [id, close])
	_close(parts)
	var out := 0
	for r: Rect2 in w.ducks:
		for g: Vector2 in [r.position, r.end, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y)]:
			out += int(not TownFloor.wet(g))
	t.check(out == 0 and TownFloor.wet(w.fisher), "%s: the ducks and the fisher are on the water (%d dry)" % [id, out])


static func _traffic(t, id: StringName) -> void:
	var parts := _river()
	var v: RiverLife = parts[0]
	var first := v.boats.size()
	t.check(first >= 3 and v.ducks.size() >= 6, "%s: a convoy, a fisher and ducks from the first look on (%d boats, %d ducks)" % [id, first, v.ducks.size()])
	var seen := {}
	var off := 0
	var most := 0
	var strayed := 0
	var ways := {}
	for i in 9000:
		v.step(0.1)
		var under_way := 0
		for b in v.boats:
			seen[b.get_instance_id()] = true
			ways[b.way] = true
			under_way += int(b.way != 0)
			off += int(b.way != 0 and absf(b.at.y - v.lane_y(b.at.x)) > 0.001)
		most = maxi(most, under_way)
		for d in v.ducks:
			strayed += int(not d.area.grow(1.0).has_point(d.at))
	t.check(off == 0 and strayed == 0, "%s: the boats keep to their lane and the ducks to their water (%d, %d)" % [id, off, strayed])
	t.check(seen.size() > first + 4 and most <= 3 and ways.size() == 3, "%s: convoys come and go both ways, one at a time (%d boats, %d at most)" % [id, seen.size(), most])
	_close(parts)


static func _night(t) -> void:
	TownLook.active = Town.Look.NIGHT
	var parts := _river()
	var v: RiverLife = parts[0]
	for i in 600:
		v.step(0.1)
	t.check(v.boats.is_empty(), "no boat is out by night")
	var awake := 0
	for d in v.ducks:
		awake += int(d.col != RiverLife.Col.SLEEP)
	t.check(awake == 0 and v.ducks.size() >= 6, "the ducks sleep")
	_close(parts)
	TownLook.active = Town.Look.DAY


static func _danger(t) -> void:
	var parts := _river()
	var v: RiverLife = parts[0]
	var hit: RiverLife.Boat = null
	for b in v.boats:
		if b.way != 0:
			hit = b
	hit.at = Vector2(-10.0, v._lane.y)
	var near := v._launch("skiff", 1, Vector2(-13.0, v._lane.y))
	v._on_danger("smite", [hit.at], 1.5)
	t.check(hit.sunk >= 0.0 and near.sunk < 0.0 and near.fear and near.way == -1, "a danger sinks the boat under it and turns the next one back")
	var many := v.boats.size()
	for i in int(RiverLife.SINKING * 10.0) + 2:
		v.step(0.1)
	t.check(v.boats.size() == many - 1, "the one that was hit is gone")
	var duck := v.ducks[0]
	v._on_danger("smite", [duck.at + Vector2(1, 0)], 0.5)
	v.step(0.1)
	t.check(duck.fear > 0.0 and duck.col in [RiverLife.Col.UP, RiverLife.Col.DOWN], "a duck flaps away from it")
	_close(parts)


static func _bridge(t) -> void:
	var parts := _river()
	var v: RiverLife = parts[0]
	var span: Vector2 = v._spans[0]
	for b in v.boats.duplicate():
		v._remove(b)
	var going := v._launch("skiff", 1, Vector2(span.x - 4.0, v._lane.y))
	var below := v._launch("skiff", 1, Vector2((span.x + span.y) * 0.5, v._lane.y))
	(v._bridges[0] as Structure).destroyed = true
	var crossed := false
	for i in 120:
		v.step(0.1)
		if is_instance_valid(going) and not going.is_queued_for_deletion():
			crossed = crossed or going.at.x > span.x
	t.check(not below in v.boats, "a bridge that falls takes the boat under it along")
	t.check(not crossed and going.way == -1, "and the next one turns back before it")
	(v._bridges[0] as Structure).destroyed = false
	for row: Array in [[(span.x + span.y) * 0.5, true], [span.y + 0.3, true], [span.y + 2.5, false], [span.x - 9.0, false]]:
		going.at.x = row[0]
		v._show(going)
		t.check((going.z_index < -1) == row[1], "a boat at x %.1f is %s the bridge" % [row[0], "beneath" if row[1] else "clear of"])
	(v._bridges[0] as Structure).destroyed = true
	for i in 3000:
		v.step(0.1)
	var more := v.boats.filter(func(b: RiverLife.Boat) -> bool: return b.way != 0)
	t.check(more.is_empty(), "no convoy comes while it lies in the river")
	_close(parts)


static func _town(t) -> void:
	var env := EnvironmentField.new()
	env.lights = LightField.new()
	env.world_parent = Node2D.new()
	var ground := Node2D.new()
	var town := Town.new()
	town.look = Town.Look.DAY
	town.build(env, ground)
	t.check(town.river_life != null and not town.river_life._spans.is_empty(), "a DAY town has its river traffic, and it knows the bridge")
	if town.water != null and town.river_life != null:
		t.check(town.river_life._images.size() == town.river_life.boats.size(), "every boat has its image in the water")
	town.teardown()
	t.check(town.river_life == null, "and none once it is taken down")
	town.free()
	env.clear()
	env.world_parent.free()
	env.lights.free()
	env.free()
	ground.free()
