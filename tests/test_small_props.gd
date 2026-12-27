extends RefCounted
## The town's small things in its sprites' style (SmallProps, 2026-12-28): every drawing's rows are equally long and closed by its dark
## edge, the lanterns fit their atlas entries, a stone's layers lie inside each other, and the props have several pictures each.


static func run(t) -> void:
	_drawings(t)
	_lanterns(t)
	_stones(t)
	_pictures(t)


static func _drawings(t) -> void:
	for d: Array in [SmallProps.LAMP, SmallProps.LANTERN, SmallProps.SHIRT, SmallProps.HOSE, SmallProps.SHEET]:
		var wide := (d[0] as String).length()
		t.check(d.all(func(r: String) -> bool: return r.length() == wide), "every row of a drawing is %d letters long" % wide)
	for d: Array in SmallProps.WASHING:
		t.check((d[0] as String).length() <= SmallProps.WASH_CELL and d.size() <= SmallProps.WASH_CELL, "a piece of washing fits its cell")
	var img := SmallProps.washing().get_image()
	t.check(img.get_pixel(3, 3).a == 1.0 and img.get_pixel(0, 0).a == 0.0, "the washing is cut out: cloth inside, clear round it")


static func _lanterns(t) -> void:
	for prop: int in TownLookDecor.SPRITES:
		var sp: Dictionary = TownLookDecor.SPRITES[prop]
		var rows: Array = SmallProps.LAMP if prop == TownLookDecor.Prop.LAMP else SmallProps.LANTERN
		t.check(Vector2i((rows[0] as String).length(), rows.size()) == sp.size, "the drawing is the size its atlas entry says")
		t.check(Rect2(Vector2.ZERO, sp.size).encloses(sp.glass) and Rect2(Vector2.ZERO, sp.size).has_point(sp.anchor), "its glass and foot lie in it")
		var g := Rect2i(sp.glass)
		t.check((rows[g.position.y + 1] as String)[g.position.x + 1] == "H", "its pane is where the lit glass is drawn")
	var lamp: Vector2 = (TownLookDecor.SPRITES[TownLookDecor.Prop.LAMP].glass as Rect2).size
	var lantern: Vector2 = (TownLookDecor.SPRITES[TownLookDecor.Prop.LANTERN].glass as Rect2).size
	t.check(lamp == Vector2(3, 4) and lantern == Vector2(3, 3), "the lit glass keeps its size: the night's light is as it was")


static func _stones(t) -> void:
	var p := PackedVector2Array([Vector2(0, -4), Vector2(4, -1), Vector2(3, 3), Vector2(-3, 3), Vector2(-4, -1)])
	var c := Color(0.5, 0.48, 0.45)
	var l := SmallProps.stone_layers(p, c)
	t.check(l.size() == 3, "a stone is its edge, its body and its lit top")
	t.check((l[0][1] as Color).get_luminance() < (l[1][1] as Color).get_luminance()
		and (l[1][1] as Color).get_luminance() < (l[2][1] as Color).get_luminance(), "each lighter than the one behind it")
	for i in 2:
		t.check((l[i + 1][0] as PackedVector2Array).size() == p.size() and Array(l[i + 1][0]).all(func(v: Vector2) -> bool:
			return Geometry2D.is_point_in_polygon(v, l[i][0])), "and inside it all round, so its dark edge closes")


static func _pictures(t) -> void:
	for row: Array in [["barrel", 5], ["crates", 5], ["bush", 5], ["reeds", 6]]:
		var v := DecorSprites.variants(row[0])
		t.check(v.size() >= int(row[1]), "%s has at least %d pictures (%d)" % [row[0], row[1], v.size()])
		for n: int in v:
			t.check(not DecorSprites.decor_set("%s_%d" % [row[0], n]).is_empty(), "%s_%d has its picture" % [row[0], n])
	var k := Decor.Kind.SCARECROW
	t.check(DecorSprites.name_for(k, 3, Vector2(1.0, 0.0)) == "dummy" and DecorSprites.name_for(k, 3, Vector2.ZERO) == "scarecrow",
		"the barracks' yard has practice dummies, the fields scarecrows")
	var yard := CapitalCity.new().court_decor().filter(func(d: Dictionary) -> bool: return d.kind == k)
	t.check(yard.size() == CapitalCity.DRILL_DUMMIES.size() and yard.all(func(d: Dictionary) -> bool:
		return DecorSprites.name_for(k, 3, d.size) == "dummy"), "every one in the drill yard is a dummy")
