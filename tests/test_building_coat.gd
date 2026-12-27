extends RefCounted
## Each house its own (BuildingCoat): DAY and NIGHT only, by where it stands and nothing else, next-door houses differ, the town's walls
## and towers wear their stone, and a building with no coat draws as before. (What it looks like: tools/dev/real_light/shots.gd.)


static func run(t) -> void:
	var look: int = TownLook.active
	TownLook.active = Town.Look.CURRENT
	t.check(BuildingCoat.of("cottage_red", Vector2(3, 4)).is_empty(), "CURRENT has no coats")
	TownLook.active = Town.Look.DAY
	_houses(t)
	_stone(t)
	_stalls(t)
	_views(t)
	TownLook.active = look


static func _houses(t) -> void:
	var a := BuildingCoat.of("cottage_red", Vector2(3.4, 4.2))
	t.check(a.coat == BuildingCoat.HOUSE and a == BuildingCoat.of("cottage_red", Vector2(3.4, 4.2)), "a house keeps its coat")
	var same := 0
	for x in range(-20, 20):
		for y in range(-20, 20):
			var c := BuildingCoat.of("cottage_red", Vector2(x, y) + Vector2(0.5, 0.5))
			for step: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, -1), Vector2(2, 0), Vector2(0, 2)]:
				var d := BuildingCoat.of("cottage_red", Vector2(x, y) + Vector2(0.5, 0.5) + step)
				same += 1 if c.roof_red == d.roof_red or c.roof_blue == d.roof_blue else 0
	t.check(same == 0, "no house has the roof of one within two steps (%d do)" % same)
	for n: String in BuildingCoat.HOUSES:
		t.check(SpriteArt.manifest().has(n) and TownRelief.face_of(n) != null, "%s has its picture and the map of its surfaces" % n)
	for n: String in ["cathedral", "citadel_keep", "citadel_wall", "tavern", "oak_1", ""]:
		t.check(BuildingCoat.of(n, Vector2.ZERO).is_empty(), "'%s' wears none" % n)


static func _stone(t) -> void:
	for row: Array in [["town_wall", "town_wall"], ["town_gate", "town_gate"], ["town_tower", "town_tower"], ["town_tower_e_hi", "town_tower"],
			["town_tower_corner", "town_tower_corner"], ["town_tower_corner_e_s", "town_tower_corner"]]:
		var c := BuildingCoat.of(row[0], Vector2(2, 2))
		t.check(c.get("coat", 0) == BuildingCoat.STONE and c.stone_rows == BuildingCoat.STONES[row[1]], "%s wears %s's stone" % row)


static func _stalls(t) -> void:
	var linens := {}
	for i in 12:
		var c := BuildingCoat.of("stall_%d" % (i + 1), Vector2(i * 1.7, 3.0))
		t.check(c.get("coat", 0) == BuildingCoat.STALL and c == BuildingCoat.of("stall_%d" % (i + 1), Vector2(i * 1.7, 3.0)), "stall %d keeps its own cloth" % (i + 1))
		linens[c.linen] = true
	t.check(linens.size() >= 3, "the stalls' linen is not all one bolt (%d)" % linens.size())


static func _views(t) -> void:
	var s := Structure.new().setup(Rect2(3, 4, 0.95, 0.75), 17.0, Structure.Kind.HOUSE, 7, &"house")
	var state := s.rng.state
	s.refresh_sprite()
	t.check(s.rng.state == state, "choosing a coat throws no dice")
	t.check((s.sprite.get("coat", {}) as Dictionary) == BuildingCoat.of(s.sprite.name, s.footprint.end), "a house's picture brings its coat")
	s.free()
