extends RefCounted
## Crusade War 2, Task 9 (spec section 5, CW2-14): the captured Halcyon banners hang on the town's walls. With no trophies the decor
## is today's (count and order); with some, exactly min(n, TROPHY_SHOW) banner pieces come last, on wall spots beside the gates, and no
## generator is touched (the pieces are added after every other, so no seed moves).


static func run(t) -> void:
	for town: StringName in [&"aldermere", &"capital"]:
		City.use(town)
		_town(t, town)
	City.use(&"aldermere")
	_art(t)


static func _banners(spots: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d in spots:
		if d.kind == Decor.Kind.BANNER:
			out.append(d)
	return out


static func _town(t, town: StringName) -> void:
	var was := TownDecor.trophies
	TownDecor.trophies = 0
	var base := TownDecor.spots()
	t.check(_banners(base).is_empty(), "%s: no trophies, no banner in the decor" % town)
	t.check(str(base) == str(TownDecor.spots()), "%s: no trophies, the decor is the same every time" % town)
	var spots := City.current().trophy_spots()
	t.check(spots.size() >= Conquest.TROPHY_SHOW, "%s names at least %d wall spots (%d)" % [town, Conquest.TROPHY_SHOW, spots.size()])
	for n in [1, 3, 6, 9, 99]:
		TownDecor.trophies = n
		var got := TownDecor.spots()
		var want := mini(n, Conquest.TROPHY_SHOW)
		var b := _banners(got)
		t.check(got.size() == base.size() + want and b.size() == want, "%s: %d trophies add %d banners (%d more pieces)" % [town, n, want, got.size() - base.size()])
		var same := true
		for i in base.size():
			same = same and str(got[i]) == str(base[i])
		t.check(same, "%s: %d trophies leave every other piece as it was, in order" % [town, n])
		var last := true
		for i in want:
			last = last and got[got.size() - want + i].kind == Decor.Kind.BANNER
		t.check(last, "%s: %d trophies, the banners come last" % [town, n])
	TownDecor.trophies = 0
	t.check(TownDecor.trophies == 0 and _banners(TownDecor.spots()).is_empty(), "%s: reset to none" % town)
	# A spy: the banners draw nothing from the generator's seeds beyond SEED + index (the pieces before them keep their seeds).
	TownDecor.trophies = 6
	var six := TownDecor.spots()
	var seeds_ok := true
	for i in base.size():
		seeds_ok = seeds_ok and six[i].seed == base[i].seed
	t.check(seeds_ok, "%s: no earlier piece's seed moves for the banners" % town)
	# On the walls: each spot hugs a wall piece's outer face and stands inside no building.
	var walls: Array[Rect2] = []
	var solids: Array[Rect2] = []
	for s: Dictionary in City.current().structures():
		solids.append(s.rect)
		if s.get("role", &"") == &"wall":
			walls.append(s.rect)
	var on_wall := true
	var in_building := false
	var distinct := {}
	for p in spots:
		var hugs := false
		for w in walls:
			hugs = hugs or w.grow(0.2).has_point(p)
		on_wall = on_wall and hugs
		for r in solids:
			in_building = in_building or r.has_point(p)
		distinct[p] = true
	t.check(on_wall, "%s: every banner spot lies on a wall's face" % town)
	t.check(not in_building, "%s: no banner spot lies inside a wall, tower or gate" % town)
	t.check(distinct.size() == spots.size(), "%s: the banner spots are all different" % town)
	# Each banner is a live piece (never baked into the floor, where the wall would draw over it) and has a cloth (0-2).
	var live := true
	var cloth := true
	for d in _banners(six):
		live = live and not d.bake
		cloth = cloth and int(d.size.x) in [0, 1, 2]
	t.check(live, "%s: banners are live pieces" % town)
	t.check(cloth, "%s: each banner names its cloth (whole, torn or scorched)" % town)
	TownDecor.trophies = was


static func _art(t) -> void:
	for n in ["banner_1", "banner_2", "banner_3"]:
		var s := DecorSprites.decor_set(n)
		t.check(not s.is_empty() and s.size == Vector2(16, 32), "decor set %s is the 16 x 32 cloth" % n)
	t.check(DecorSprites.name_for(Decor.Kind.BANNER, 1, Vector2(1, 0), Vector2.ZERO, true) == "banner_2", "a banner's size.x picks its cloth")
