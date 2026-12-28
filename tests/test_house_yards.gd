extends RefCounted
## The fenced plots beside the houses (HouseYards; docs/superpowers/specs/2026-12-29-lived-in-homes.md): five kinds of yard on the garden's own plot, neighbours
## unlike, hens that move, and the plots themselves where they were.


static func run(t) -> void:
	var look: int = TownLook.active
	_sets(t)
	for city: StringName in [&"aldermere", &"capital"]:
		City.use(city)
		TownLook.active = Town.Look.CURRENT
		var plots := City.current().gardens()
		var at := plots[0]
		t.check(DecorSprites.name_for(Decor.Kind.GARDEN, 1, at.size, at.position, true).count("_") == 1, "%s: the CURRENT look has its flower gardens" % city)
		TownLook.active = Town.Look.DAY
		_plots(t, city, plots)
	t.check(HouseYards.of("garden_1", Vector2.INF) == "garden_1" and HouseYards.kind_at(Vector2(9999, 9999)) == HouseYards.FLOWERS, "no plot, no yard")
	TownLook.active = look
	City.use(&"aldermere")


static func _sets(t) -> void:
	var man := DecorSprites.manifest()
	for g in range(1, 5):
		for k in range(2, 6):
			var n := "garden_%d_%d" % [g, k]
			var m: Dictionary = man.get(n, {})
			t.check(not m.is_empty() and m.footprint == man["garden_%d" % g].footprint, "%s lies on its garden's plot" % n)
			var s := DecorSprites.decor_set(n)
			t.check(s.get("tex") != null and (int(s.get("frames", 1)) > 1) == (k == HouseYards.HENS), "%s has its picture, and only hens move" % n)


static func _plots(t, city: StringName, plots: Array[Rect2]) -> void:
	var count := {}
	var alike := 0
	for i in plots.size():
		var k := HouseYards.kind_at(plots[i].position)
		count[k] = int(count.get(k, 0)) + 1
		var n := DecorSprites.name_for(Decor.Kind.GARDEN, 1, plots[i].size, plots[i].position, true)
		t.check(n.begins_with("garden_") and (n.count("_") == 1 if k == HouseYards.FLOWERS else n.ends_with("_%d" % k) and n.count("_") == 2), "%s: the plot at %s draws its yard (%s)" % [city, plots[i].position, n])
		t.check(DecorSprites.animated(Decor.Kind.GARDEN, 1, plots[i].size, plots[i].position, true) == (k == HouseYards.HENS), "%s: hens are drawn live, the rest may lie in the floor" % city)
		for j in i:
			if plots[i].get_center().distance_to(plots[j].get_center()) < 1.6 and k == HouseYards.kind_at(plots[j].position):
				alike += 1
	print("  %s: %d plots, yards by kind %s, alike and near %d" % [city, plots.size(), count, alike])
	t.check(count.size() == 5 or plots.size() < 5, "%s has every kind of yard (%s)" % [city, count])
	t.check(alike == 0, "%s: no two yards near each other are alike (%d)" % [city, alike])

