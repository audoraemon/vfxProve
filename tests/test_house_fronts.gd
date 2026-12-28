extends RefCounted
## The Capital's rows of houses (HouseFronts; docs/superpowers/specs/2026-12-29-capital-house-rows.md): every painted house has other fronts that stand on the
## same plot, no two houses side by side wear the same one, and nothing but the picture changes.

const HOUSES := {"gpt_patrician": 4, "gpt_shophouse": 3, "gpt_rowhouses": 3, "gpt_tenement": 2}


static func run(t) -> void:
	_sets(t)
	var look: int = TownLook.active
	City.use(&"capital")
	TownLook.active = Town.Look.DAY
	_rows(t)
	_rules(t)
	TownLook.active = Town.Look.CURRENT
	t.check(HouseFronts.of("gpt_patrician", Rect2(0, 0, 0.8, 1.0)) == "gpt_patrician", "the CURRENT look has the plain houses")
	TownLook.active = look
	City.use(&"aldermere")


## Every front has the house's footprint and corner, its pictures, its lit windows and its light map, all of one size.
static func _sets(t) -> void:
	var man := SpriteArt.manifest()
	for house: String in HOUSES:
		var there := SpriteArt.variants(house)
		t.check(there.size() == int(HOUSES[house]) - 1, "%s has %d other fronts (%d)" % [house, int(HOUSES[house]) - 1, there.size()])
		for n: int in there:
			var name := "%s_%d" % [house, n]
			var m: Dictionary = man[name]
			var own: Dictionary = man[house]
			var rise := float(m.height) - float(own.height)
			var face := TownRelief.face_of(name)
			var sp := SpriteArt.sprite(name)
			t.check(HouseFronts.house_of(name) == house and m.footprint == own.footprint and m.seed == own.seed, "%s stands on its house's plot" % name)
			t.check(int(m.anchor[0]) == int(own.anchor[0]) and int(m.size[1]) - int(m.anchor[1]) == int(own.size[1]) - int(own.anchor[1]),
				"%s stands with its front corner where the house's is" % name)
			t.check(int(m.anchor[1]) - int(m.chimney[1]) == int(own.anchor[1]) - int(own.chimney[1]) + int(rise), "%s smokes from its own chimney" % name)
			t.check(not sp.is_empty() and sp.glow_mask != null and face != null, "%s has its pictures, its windows and its light map" % name)
			if sp.is_empty() or face == null:
				continue
			var ok: bool = Vector2(face.get_size()) == sp.size and sp.glow_mask.get_size() == sp.size
			for st: StringName in sp.stills:
				ok = ok and sp.stills[st].get_size() == sp.size
			t.check(ok, "%s is of one size in every picture" % name)
	t.check(HouseFronts.house_of("stall_2") == "stall_2" and HouseFronts.house_of("gpt_well_shrine") == "gpt_well_shrine", "another set is its own house")


## No two houses side by side alike, and every front is worn somewhere.
static func _rows(t) -> void:
	var worn := {}
	var placed := {}
	var pairs := 0
	var alike: Array = []
	for d in City.current().structures():
		var house := String(d.tag)
		if d.role != CapitalPlots.ROLE or not HOUSES.has(house):
			continue
		var n := HouseFronts.of(house, d.rect)
		t.check(HouseFronts.house_of(n) == house, "a plot of %s wears one of its fronts (%s)" % [house, n])
		worn[n] = int(worn.get(n, 0)) + 1
		var row: Array = placed.get_or_add(house, [])
		for o: Array in row:
			if (o[0] as Rect2).grow(0.7).intersects(d.rect):
				pairs += 1
				if o[1] == n:
					alike.append([n, d.rect.get_center()])
		row.append([d.rect, n])
	print("  fronts worn in the Capital: %s; %d pairs side by side" % [worn, pairs])
	t.check(pairs > 10 and alike.is_empty(), "no two houses side by side are alike (%d pairs, alike: %s)" % [pairs, alike])
	for house: String in HOUSES:
		var kinds := 0
		for n: String in worn:
			kinds += 1 if HouseFronts.house_of(n) == house else 0
		t.check(kinds == int(HOUSES[house]), "every front of %s is worn somewhere (%d of %d)" % [house, kinds, HOUSES[house]])


## A taller front is a picture: the building keeps its health, height and doors.
static func _rules(t) -> void:
	var tall: Dictionary = {}
	for d in City.current().structures():
		if d.role == CapitalPlots.ROLE and d.tag == &"gpt_patrician" and HouseFronts.of("gpt_patrician", d.rect) == "gpt_patrician_2":
			tall = d
			break
	t.check(not tall.is_empty() and is_equal_approx(float(tall.height), 41.0) and BuildingTypes.info(&"gpt_patrician").hp == 70.0,
		"a taller front changes neither the height nor the health in the rules")
