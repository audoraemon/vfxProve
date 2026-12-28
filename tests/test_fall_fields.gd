extends RefCounted
## The river's source, the fields and the meadow (docs/superpowers/specs/2026-12-28-fall-fields-market.md): DAY and NIGHT only, looks only.
## (What they look like: tools/dev/real_light/shots.gd, views fall, farm and north.)


static func run(t) -> void:
	var look: int = TownLook.active
	TownLook.active = Town.Look.CURRENT
	t.check(not TownFall.on() and not MeadowDetail.on(), "CURRENT keeps the old waterfall and a bare meadow")
	var old := GroundSkin.way_list().size()
	TownLook.active = Town.Look.DAY
	t.check(TownFall.on() and MeadowDetail.on(), "DAY has the new ones")
	_fall(t)
	_paths(t, old)
	_meadow(t)
	_town(t)
	TownLook.active = look


static func _fall(t) -> void:
	var b := City.current().landmark(&"river_west")
	t.check(b.has_area(), "the town has a river that begins at a cliff")
	var f := TownFall.new().setup(false)
	t.check(f.get_child_count() == 2, "the cliff and the fall are two draws")
	var foot := Iso.ground_to_screen(Vector2(b.position.x + b.size.x * TownFall.AT, b.position.y))
	var water: Polygon2D = f.get_child(1)
	t.check(Geometry2D.is_point_in_polygon(foot, water.polygon), "the water falls into the river it feeds")
	t.check(water.material.get_shader_parameter("night") == 0.0, "by day it is not dimmed")
	f.free()
	var pieces: Array[Dictionary] = [{"at": b.position + Vector2(1.0, -0.7)}, {"at": b.position + Vector2(1.0, -5.0)},
		{"at": b.position + Vector2(1.0, 6.0)}, {"at": b.position + Vector2(-9.0, -1.0)}]
	var was := pieces.duplicate(true)
	TownFall.stand_back(pieces)
	t.check(pieces.size() == 4 and pieces[1] == was[1] and pieces[2] == was[2], "only what grows on the rock face moves")
	var clear := true
	for d in pieces:
		clear = clear and not TownFall.on_face(d.at)
	t.check(clear and pieces[0].at.x == was[0].at.x, "and it steps straight back from the edge")


static func _paths(t, old: int) -> void:
	var ways := GroundSkin.way_list()
	t.check(ways.size() > old and ways.size() < 400, "the fields have paths to their gates (%d pieces, %d before)" % [ways.size(), old])
	var fields := City.current().fields()
	var reached := 0
	for f: Rect2 in fields:
		var gate := Vector2(f.position.x + f.size.x * GroundSkin.FIELD_GATE, f.end.y)
		for w: Array in ways:
			if Geometry2D.get_closest_point_to_segment(gate, w[0], w[1]).distance_to(gate) < float(w[2]) + 0.4:
				reached += 1
				break
	t.check(reached >= fields.size() - 1, "a way leads to the gate of %d of %d fields" % [reached, fields.size()])
	var crossed := 0
	for w: Array in ways:
		if w[3] != GroundSkin.Way.FOOT:
			continue
		for f: Rect2 in fields:
			crossed += 1 if f.grow(-0.3).has_point((w[0] as Vector2).lerp(w[1], 0.5)) else 0
	t.check(crossed == 0, "no path runs through a crop (%d do)" % crossed)


static func _meadow(t) -> void:
	seed(5)
	var next := randi()
	seed(5)
	var a := MeadowDetail.spots()
	t.check(randi() == next, "laying the meadow throws no dice")
	t.check(a.size() > 60 and a.size() < 900, "the meadow has its flowers, hay and molehills (%d)" % a.size())
	var ways := GroundSkin.way_list()
	var kinds := {}
	var bad := 0
	for s in a:
		kinds[int(s.cell)] = true
		bad += 0 if MeadowDetail.is_open(s.at, ways, 0.1) else 1
	t.check(bad == 0, "all of it on open meadow, off roads, fields, water and houses (%d are not)" % bad)
	var cells := MeadowDetail.SHEET.get_width() / int(MeadowDetail.CELL.x)
	t.check(int(MeadowDetail.FLOWERS[0]) + int(MeadowDetail.FLOWERS[1]) == cells and kinds.keys().max() < cells, "the sheet holds every kind (%d)" % cells)


static func _town(t) -> void:
	# The wheat still sways: four frames of the field's own size.
	for n: String in ["field_0", "field_0_2"]:
		var still: Vector2i = Vector2i(SpriteArt.manifest()[n].size[0], SpriteArt.manifest()[n].size[1])
		var idle: Texture2D = load("res://assets/pixellab/buildings/%s/idle.png" % n)
		t.check(Vector2i(idle.get_size()) == Vector2i(still.x * 4, still.y), "%s has its four frames" % n)
