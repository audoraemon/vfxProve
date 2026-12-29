extends RefCounted
## The seasons (TownSeason, docs/superpowers/specs/2026-12-30-seasons.md): a summer is the town as it was, an autumn and a winter change only
## what is seen, and the summer is back once the town is gone.


static func run(t) -> void:
	var look: int = TownLook.active
	var air: int = TownAir._on
	var enabled := TownSeason.enabled
	TownAir._on = 1
	TownSeason.enabled = true
	TownLook.active = Town.Look.DAY
	_picked(t)
	_pictures(t)
	_ground(t)
	for s: int in [TownSeason.AUTUMN, TownSeason.WINTER]:
		_in_town(t, s)
	TownSeason.enabled = false
	TownSeason.turn(TownSeason.WINTER)
	t.check(TownSeason.now == TownSeason.SUMMER, "--season=off: it is always summer")
	TownSeason.enabled = enabled
	TownSeason.turn(TownSeason.SUMMER)
	TownAir._on = air
	TownLook.active = look


static func _picked(t) -> void:
	t.check(TownSeason.from_args(["--season=winter"]) == TownSeason.WINTER and TownSeason.from_args(["--season=what"]) == TownSeason.SUMMER
		and TownSeason.from_args([]) == TownSeason.SUMMER, "--season= picks one")
	var got := []
	for night in 13:
		got.append(TownSeason.of_night(night))
	t.check(got == [0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 0], "the year turns with the nights %s" % [got])
	var slot := GodSlot.new()
	slot.night = 9
	t.check(GodNight.season_for(slot, "warning") == TownSeason.WINTER and GodNight.season_for(slot, TutorialNight.ID) == TownSeason.SUMMER,
		"a god's tenth night is a winter's, and the guided first night is always a summer's")


## Every broad-leaved tree and every plant has its pictures, of the size of the ones they stand in for.
static func _pictures(t) -> void:
	var trees := 0
	var wrong := []
	for s: int in [TownSeason.AUTUMN, TownSeason.WINTER]:
		TownSeason.turn(s)
		for n: String in SpriteArt.manifest():
			if not TownSeason.has_family(n):
				continue
			var plain := {}
			for file: String in ["intact.png", "damaged.png", "ruins.png", "idle.png"]:
				if not ResourceLoader.exists(SpriteArt.DIR + n + "/" + file):
					continue
				var worn := TownSeason.picture(n, file)
				plain[file] = worn
				if worn != null and worn.get_size() != (load(SpriteArt.DIR + n + "/" + file) as Texture2D).get_size():
					wrong.append(n + "/" + file)
			var some: int = plain.values().filter(func(x) -> bool: return x != null).size()
			if some != 0 and some != plain.size():
				wrong.append(n)
			trees += int(some > 0)
			var set_now := SpriteArt.sprite(n)
			t.check(set_now.name == n and (some == 0 or set_now.stills[&"intact"] == plain["intact.png"]), "%s wears its %s" % [n, TownSeason.NAMES[s]])
		for n: String in DecorSprites.manifest():
			var worn := TownSeason.picture(n, "intact.png")
			if worn != null and worn.get_size() != (load(DecorSprites.DIR + n + "/intact.png") as Texture2D).get_size():
				wrong.append(n)
			if worn == null and (n.begins_with("bush_") or n.begins_with("reeds_") or n.begins_with("flowers_") or n.begins_with("garden_") or n.begins_with("town_oak_")):
				wrong.append(n + " has none")
	t.check(wrong.is_empty() and trees >= 28, "every picture stands in for its own (%d sets) %s" % [trees, wrong])
	TownSeason.turn(TownSeason.AUTUMN)
	var two := {}
	for i in 60:
		two[TownSeason.dyed("tree_1", i * 31)] = true
	t.check(two.size() == 2 and SpriteArt.sprite("tree_1" + TownSeason.SECOND).name == "tree_1", "a kind of tree has two colours in autumn, and is still its kind")
	t.check(TownSeason.dyed("tree_2", 1) == "tree_2" and TownSeason.dyed("tree_2", 77) == "tree_2", "a fir stays green")
	TownSeason.turn(TownSeason.SUMMER)
	t.check(SpriteArt.sprite("tree_1").stills[&"intact"] == load(SpriteArt.DIR + "tree_1/intact.png") and TownSeason.dyed("tree_1", 77) == "tree_1",
		"and in summer everything is as it was")


static func _ground(t) -> void:
	TownSeason.turn(TownSeason.SUMMER)
	t.check(TownSeason.ground("grass_pal", TownFloor.GRASS) == TownFloor.GRASS, "the summer's ground is the town's own")
	for s: int in TownSeason.GROUND:
		TownSeason.turn(s)
		for e: Array in [["grass_pal", TownFloor.GRASS], ["woods_pal", TownFloor.FOREST], ["block_pal", TownFloor.BLOCK], ["flower_pal", TownFloor.FLOWERS]]:
			t.check(TownSeason.ground(e[0], e[1]).size() == e[1].size(), "%s has every step of %s" % [TownSeason.NAMES[s], e[0]])
	TownSeason.turn(TownSeason.SUMMER)


static func _in_town(t, s: int) -> void:
	var name: String = TownSeason.NAMES[s]
	var env := EnvironmentField.new()
	env.lights = LightField.new()
	env.world_parent = Node2D.new()
	var ground := Node2D.new()
	var town := Town.new()
	town.look = Town.Look.DAY
	town.season = s
	seed(5)
	var next := randi()
	seed(5)
	town.build(env, ground)
	t.check(TownSeason.now == s, "%s: the town stands in it" % name)
	var turned := 0
	for b in env.structures():
		if b.kind == Structure.Kind.TREE and b.sprite is Dictionary and not b.sprite.is_empty():
			turned += int((b.sprite.stills[&"intact"] as Texture2D).resource_path.contains("/seasons/"))
	t.check(turned >= 4, "%s: its trees show it (%d)" % [name, turned])
	var cut := FarFarms.pieces().filter(func(p: Dictionary) -> bool: return p.set == "cut" or p.set == "stook").size()
	var cows := 0
	var sheep := 0
	for h in town.herds._herds:
		for v in h.beasts:
			cows += int(v.cow)
			sheep += int(not v.cow)
	if s == TownSeason.WINTER:
		t.check(cut == 0 and town.far_farms.reapers.is_empty() and not FarFarms.pieces().is_empty(), "winter: the corn is in and nobody reaps")
		t.check(cows == 0 and sheep > 20, "winter: the cows are in the byre, the sheep out in their fleece (%d)" % sheep)
	else:
		t.check(cut > 5 and not town.far_farms.reapers.is_empty() and cows > 0 and sheep > 20, "autumn: the harvest goes on, and the herds are out")
	var air := town.air
	air._process(0.1)
	if s == TownSeason.WINTER:
		for i in 600:
			air.step(1.0)
		t.check(air.lies == 1.0 and air.rain == 0.0 and air.leaf_spots().is_empty(), "winter: the snow stays, no rain, and no leaf is left to fall")
	else:
		t.check(air.lies == 0.0 and air.leaf_spots().size() > 200, "autumn: leaves come down everywhere (%d)" % air.leaf_spots().size())
	town.teardown()
	town.free()
	t.check(TownSeason.now == TownSeason.SUMMER, "%s: and it is summer again once the town is gone" % name)
	env.clear()
	env.world_parent.free()
	env.lights.free()
	env.free()
	ground.free()
