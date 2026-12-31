extends RefCounted
## Each chamber's look (higher Awakens §6, Task 8): The Sapling's is exactly as it was; the higher chambers have a sky, a light and a
## tree that climbs to their own stage, an arch at every door and a disc for every seat; every cue the Cube names is in the catalog.

const GRADE := {"lift": Vector3(0.0, 0.01, 0.04), "gain": Vector3(0.74, 0.74, 0.86), "warm": Vector3(1.05, 1.0, 0.95),
	"cool": Vector3(0.96, 0.99, 1.06), "calm": 0.0, "vignette": 0.55}


static func run(t) -> void:
	_sapling_same(t)
	_distinct(t)
	_tree(t)
	_arches(t)
	_seats(t)
	_torches(t)
	await t.process_frame  # the tree is live only after the first frame: before it no part becomes ready
	_gateways(t)
	_steady(t)
	_cues(t)


static func _sapling_same(t) -> void:
	var look := CubeArt.look_of(CubeChamber.new())
	t.check(look.void == CubeArt.VOID_BLUE and look.far == CubeArt.VOID_FAR and look.island == CubeArt.ISLAND_TINT \
			and look.mist == CubeArt.MIST and look.sky == Color(0.85, 0.85, 0.95) and look.light == CubeArt.FLAME and look.hum == 1.0,
		"The Sapling's look is today's: %s" % str(look))
	var city := CubeCity.new()
	t.check(city.look_grade() == GRADE and look.grade == GRADE, "The Sapling's grade is today's: %s" % str(city.look_grade()))
	var lights := city.look_lights()
	t.check(lights[0].color == CubeArt.FLAME and lights[lights.size() - 1].color == Color(1.0, 0.82, 0.48), "The Sapling's lamps and tree are today's")


static func _distinct(t) -> void:
	var voids := {}
	var lights := {}
	var last_hum := 2.0
	for id: String in CubeChamber.IDS:
		var look := CubeArt.look_of(CubeChamber.for_id(id))
		voids[look.void] = true
		lights[look.light] = true
		t.check(float(look.hum) < last_hum, "%s hums a step under the chamber before" % id)
		last_hum = look.hum
		t.check(CubeCity.new(id).look_grade().gain == look.grade.gain, "%s's city is graded by its look" % id)
	t.check(voids.size() == 4 and lights.size() == 4, "four skies and four lights")


static func _tree(t) -> void:
	for id: String in CubeChamber.IDS:
		var c := CubeChamber.for_id(id)
		var stage := CubeArt.stage_index(c)
		t.check(stage == CubeChamber.IDS.find(id), "%s's stage index" % id)
		if id == CubeChamber.T1:
			var same := true
			for p in 101:
				same = same and CubeArt.tree_piece(stage, p) == ("tree_1" if p >= 60 else "tree_0") \
					and is_equal_approx(CubeArt.tree_scale(stage, p), 0.8 + 0.2 * (p - 60.0) / 40.0 if p >= 60 else 0.75 + 0.25 * p / 60.0)
			t.check(same, "The Sapling's painting and scale at every percent are as they were")
			continue
		var seen: Array[String] = []
		var first: Array[float] = []
		var last := -1
		var back := false
		for k in 1001:
			var p := k * 0.1
			var piece := CubeArt.tree_piece(stage, p)
			var n := int(piece.trim_prefix("tree_"))
			back = back or n < last or n > last + 1
			last = n
			if not seen.has(piece):
				seen.append(piece)
				first.append(p)
			var sc := CubeArt.tree_scale(stage, p)
			back = back or sc < 0.75 - 0.0001 or sc > 1.0001
		t.check(not back, "%s's tree climbs one painting at a time, never back, at a sane size" % id)
		t.check(seen.size() == stage + 1 and seen[0] == "tree_0" and seen[stage] == "tree_%d" % stage, "%s: tree_0 to tree_%d, got %s" % [id, stage, str(seen)])
		for i in first.size():
			t.near(first[i], 100.0 * i / (stage + 1), 0.11, "%s: painting %d starts on an even share" % [id, i])
		# set_stage() bursts big when the painting changes, by this chamber's stage (not The Sapling's).
		var art := CubeArt.new().setup(CubeMaze.of(c))
		var change := 100.0 / (stage + 1)
		art.set_stage(change - 1.0)
		art.set_stage(change + 1.0)
		var bloom: CPUParticles2D = art._bursts.get(&"bloom")
		t.check(bloom != null and bloom.amount == 60, "%s: a new painting bursts big" % id)
		art.free()


static func _arches(t) -> void:
	for id: String in CubeChamber.IDS:
		var maze := CubeMaze.of(CubeChamber.for_id(id))
		var art := CubeArt.new().setup(maze)
		var doors := maze.entrance_spawns().size()
		var arches := 0
		for child in art.get_children():
			if child is CubeArt.Part and (child as CubeArt.Part).kind == &"arch":
				arches += 1
		t.check(arches == doors and doors == maze.chamber.entrances.size(), "%s: an arch an entrance (%d of %d)" % [id, arches, doors])
		var half := art.maze_half()
		var spawns := maze.entrance_spawns()
		for k in doors:
			var side := maze.entrance_side(k)
			var place := art.arch_placement(k)
			var g: Vector2 = place.g
			var face := (-half if side == &"west" or side == &"north" else half) + 0.5
			if side == &"west" or side == &"east":
				t.check(not place.built and is_equal_approx(g.x, face) and absf(g.y - spawns[k].y) < 1.5,
					"%s %s: the painting, foot on the outer wall line (%s)" % [id, side, str(g)])
				continue
			# C11: never a flipped painting. These are put together from the wall pieces, lit from the upper left as every wall is.
			t.check(place.built and is_equal_approx(g.y, face) and is_equal_approx(g.x, spawns[k].x), "%s %s: a built door on the wall line (%s)" % [id, side, str(g)])
			var jambs := art.door_jambs(g)
			t.check(jambs.size() == 2 and jambs[0].end.x < spawns[k].x and jambs[1].position.x > spawns[k].x \
					and is_equal_approx(jambs[0].end.y, face) and is_equal_approx(jambs[1].end.y, face), "%s %s: a jamb either side of the way in" % [id, side])
			# C12c: the jambs stand clear of the whole way in (the gap in the outer wall), so no marcher walks through one.
			var clear := (maze.chamber.pitch - maze.chamber.wall) * 0.5
			t.check(jambs[0].end.x <= spawns[k].x - clear + 0.001 and jambs[1].position.x >= spawns[k].x + clear - 0.001,
				"%s %s: the opening is the corridor's (%s)" % [id, side, str(jambs)])
		art.free()


static func _seats(t) -> void:
	for id: String in CubeChamber.IDS:
		var maze := CubeMaze.of(CubeChamber.for_id(id))
		var discs := CubeArt.seat_discs(maze)
		var apart := {}
		for d: Vector2 in discs:
			apart[d] = true
		t.check(discs.size() == maze.chamber.seats and apart.size() == discs.size(), "%s: %d seat discs" % [id, maze.chamber.seats])


## A file of four in the higher chambers shares one pool of torchlight; the Sapling's men have a full one each, as before.
static func _torches(t) -> void:
	for id: String in CubeChamber.IDS:
		var art := CubeArt.new().setup(CubeMaze.of(CubeChamber.for_id(id)))
		art.set_torches(PackedVector2Array([Vector2.ZERO, Vector2(0.8, 0.0), Vector2(1.6, 0.0), Vector2(2.4, 0.0)]))
		var sum := 0.0
		for share in art.torch_shares():
			sum += share
		var want := 4.0 if id == CubeChamber.T1 else 1.0
		t.check(is_equal_approx(sum, want), "%s: four walking together give %.2f pools of light" % [id, sum])
		art.set_torches(PackedVector2Array([Vector2.ZERO, Vector2(20.0, 0.0)]))
		t.check(art.torch_shares() == PackedFloat32Array([1.0, 1.0]), "%s: two apart keep a full pool each" % id)
		art.free()


## Each built gateway is two parts in one light: neither breathes on its own, once in the tree (where Godot turns _process on by itself).
static func _gateways(t) -> void:
	for id: String in CubeChamber.IDS:
		var art := CubeArt.new().setup(CubeMaze.of(CubeChamber.for_id(id)))
		(Engine.get_main_loop() as SceneTree).root.add_child(art)
		t.check(art.is_inside_tree() and art.is_node_ready(), "(%s's art is ready in the tree)" % id)
		var parts := {}
		for child in art.get_children():
			var p := child as CubeArt.Part
			if p != null and (p.kind == &"door_near" or (p.kind == &"arch" and art.arch_placement(p.index).built)):
				t.check(not p.is_processing(), "%s door %d: its %s part does not process in the tree" % [id, p.index, p.kind])
				var k := p.index
				if not parts.has(k):
					parts[k] = []
				parts[k].append(p)
		for k: int in parts:
			var tints: Array = parts[k].map(func(p: CubeArt.Part) -> Color: return p.self_modulate)
			t.check(tints.size() == 2 and tints.all(func(c: Color) -> bool: return c == Color.WHITE), "%s door %d: its %d parts in one light" % [id, k, tints.size()])
		art.get_parent().remove_child(art)
		art.free()


## What moves once in the tree: the braziers' light breathes, the gates, the seats and the tree redraw. Every other part stands still in the
## walls' own light, and says so after it is ready, not only before.
static func _steady(t) -> void:
	for id: String in CubeChamber.IDS:
		var art := CubeArt.new().setup(CubeMaze.of(CubeChamber.for_id(id)))
		(Engine.get_main_loop() as SceneTree).root.add_child(art)
		t.check(art.is_inside_tree() and art.is_node_ready(), "(%s's art is ready in the tree)" % id)
		var seen := {}
		for child in art.get_children():
			var p := child as CubeArt.Part
			if p == null:
				continue
			seen[p.kind] = true
			var redraws := p.kind in [&"gate", &"seats", &"tree"]
			t.check(p.pulse == redraws and p.is_processing() == (redraws or p.kind == &"brazier"), "%s: %s processes: %s" % [id, p.name, p.is_processing()])
			if p.is_processing():
				p._process(0.016)
			if p.kind != &"brazier":
				t.check(p.self_modulate == Color.WHITE, "%s: %s's light is %s" % [id, p.name, p.self_modulate])
		t.check(seen.has_all([&"arch", &"believer", &"stone", &"statue", &"brazier", &"gate", &"seats", &"tree"]), "%s: every kind was looked at: %s" % [id, str(seen.keys())])
		art.get_parent().remove_child(art)
		art.free()


static func _cues(t) -> void:
	var dir := "res://src/game/cube/"
	var call := RegEx.create_from_string("(?:_play|_cue|\\.play|\\.cue)\\(\\s*&\"(\\w+)\"")
	var named := RegEx.create_from_string("&\"(\\w+)\"")
	var seen := {}
	for file in DirAccess.get_files_at(dir):
		if not file.ends_with(".gd"):
			continue
		var text := FileAccess.get_file_as_string(dir + file)
		for m in call.search_all(text):
			seen[m.get_string(1)] = file
		if file == "cube_sound.gd":
			for line in text.split("\n"):
				if line.begins_with("const "):
					for m in named.search_all(line):
						seen[m.get_string(1)] = file
	t.check(seen.size() >= 16, "the scan finds the Cube's cues (%d)" % seen.size())
	for cue: String in seen:
		t.check(Sfx.CATALOG.has(StringName(cue)), "%s names a cue in the catalog: %s" % [seen[cue], cue])
