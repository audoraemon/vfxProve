extends RefCounted
## Crusade War side colours (Task 14, CW22, CW29-CW32): the palette-key shader's arithmetic on a fixture texture (WarPalette.remap is the
## GDScript twin of war_figure.gdshader; a headless run has no renderer, so the shader itself is looked at in a windowed capture), one
## shared material on every war figure and none on a town person, the god colour as its one uniform, the side marks (gold / the god's), a
## whisper's order, the figure rings, a ring's fixed screen size and the clash with gold. Headless, on a strip stamped into Aldermere's grid.

const DT := 0.05
const STRIP := Rect2(-28.0, -26.0, 56.0, 12.0)
const PIN := 4242
## The six gods' colours as the World Map has them (not copied: read from WorldMap.GOD_COL).
const GODS := WorldMap.GOD_COL


## A thing with a ground_pos, as the ram (a DummyEnemy) or a risen Visitor has.
class Thing:
	var ground_pos := Vector2.ZERO
	func is_alive() -> bool:
		return true


static func _melee(unit := "H1", design := "crusader_footman", n := 10, role := "") -> Dictionary:
	return {"unit": unit, "design": design, "n": n, "role": role,
		"stats": {"health": 2.0, "blow": 0.5, "reach": 0.0, "swing": 0.8, "pace": 1.0, "fearless": false, "aura": {}}}


static func _world() -> Dictionary:
	var env := EnvironmentField.new()
	var town := Town.new()
	town.build(env)
	var grid := WalkGrid.new().setup(env, town)
	grid.stamp(STRIP, false)
	var field := EnemyField.new()
	field.env = env
	field.bounds = TownLayout.MAP
	var world := Node2D.new()
	var crowd := Crowd.new().setup(field, env, town, grid, world, 5)
	crowd.profile = ResponseProfile.for_tier(ResponseProfile.Tier.PREPARED)
	crowd.spawn()
	var i := 0
	for p in crowd.citizens + crowd.soldiers:
		p.ground_pos = Vector2(26.0 - float(i % 20) * 0.3, 26.0 - float(i / 20) * 0.3)
		p.mind = Person.Mind.CALM
		p.hold_pace(PIN, 0.0)
		i += 1
	Person.frame_no = 0
	var d := MissionDirector.new()
	d.crowd = crowd
	return {"crowd": crowd, "world": world, "d": d}


static func _done(s: Dictionary) -> void:
	Person.frame_no = -1
	(s.crowd as Crowd).clear()
	(s.world as Node).free()


static func run(t) -> void:
	WarPalette.reset()
	_shader(t)
	_materials(t)
	_marks(t)
	_whisper_and_risen(t)
	_rings(t)
	_zoom(t)
	_clash(t)
	_budget(t)
	_between_two_looks(t)
	await _outside_the_picture(t)
	WarPalette.reset()


## The key ramp goes to the god colour's three values in order; white-and-gold is unchanged pixel for pixel; alpha is untouched.
static func _shader(t) -> void:
	var god := Color("e8602a")
	var ramp: Array[Color] = [Color8(60, 255, 60), Color8(40, 200, 40), Color8(25, 140, 25)]
	var fixture := Image.create(4, 1, false, Image.FORMAT_RGBA8)
	for i in 3:
		fixture.set_pixel(i, 0, ramp[i])
	fixture.set_pixel(3, 0, Color(Color8(60, 255, 60), 0.5))
	var out: Array[Color] = []
	for i in 4:
		out.append(WarPalette.remap(fixture.get_pixel(i, 0), god))
	t.check(WarPalette.KEY.is_equal_approx(Color8(60, 255, 60)), "the key is #3cff3c")
	t.near(out[0].r, god.r, 0.01, "the key's light shade is the god colour itself (r)")
	t.near(out[0].g, god.g, 0.01, "the key's light shade is the god colour itself (g)")
	t.check(out[0].v > out[1].v and out[1].v > out[2].v, "the three key shades map to three values of the god colour in order (%.2f %.2f %.2f)" % [out[0].v, out[1].v, out[2].v])
	t.near(out[1].v / out[0].v, ramp[1].v / ramp[0].v, 0.01, "the middle shade keeps the key's own light and shade")
	t.near(out[2].v / out[0].v, ramp[2].v / ramp[0].v, 0.01, "the dark shade keeps the key's own light and shade")
	t.near(out[2].h, god.h, 0.01, "the dark shade keeps the god's hue")
	t.near(out[3].a, fixture.get_pixel(3, 0).a, 0.005, "the alpha of a key pixel is untouched")
	# White and gold (Halcyon), a brown, a skin: unchanged.
	var kept: Array[Color] = [Color.WHITE, Color("e8c040"), Color("c89828"), Color("7a4a28"), Color("d8a878"), Color("b8b8c0"), Color(0, 0, 0, 0)]
	var same := true
	for c in kept:
		same = same and WarPalette.remap(c, god) == c
	t.check(same, "a white-and-gold fixture (and browns, skin, steel, clear) is unchanged pixel for pixel")
	# A muted green of the old art (s 0.35) is not a key pixel; a pale green neither.
	t.check(not WarPalette.is_key(Color("6a8a5a")) and not WarPalette.is_key(Color("a8e8a8")), "a muted or pale green is not the key")
	# The shader file: loads and takes the same uniforms as the material sets.
	var sh: Shader = load(WarPalette.SHADER_PATH)
	var names := []
	for u in sh.get_shader_uniform_list():
		names.append(str(u.name))
	t.check(sh != null and names.has("god_colour") and names.has("key_hue") and names.has("hue_window") and names.has("sat_min"),
		"war_figure.gdshader loads with its god_colour, key_hue, hue_window and sat_min uniforms")


static func _squad(s: Dictionary, side: int, members: Array, at: Vector2, marks: WarMarks = null, index := 0) -> WarSquad:
	return WarSquad.make(s.d, side, {"members": members}, at, index, marks)


## Every war figure holds the one material; a town person holds none; set_god_colour changes the one uniform.
static func _materials(t) -> void:
	var s := _world()
	var m := WarPalette.material()
	t.check(m == WarPalette.material(), "the material is one per run, cached")
	var ours := _squad(s, WarSquad.SIDE_OURS, [_melee("F1", "militia_spear", 10)], Vector2(-20.0, -20.0))
	var theirs := _squad(s, WarSquad.SIDE_HALCYON, [_melee("H1", "crusader_footman", 10)], Vector2(-10.0, -20.0))
	var all_shared := true
	var n := 0
	for sq in [ours, theirs]:
		for p in (sq as WarSquad).members():
			n += 1
			all_shared = all_shared and p.material == m
	t.check(n == 20 and all_shared, "all 20 figures of two 10-figure squads hold the same material instance")
	var nearest := true
	for sq in [ours, theirs]:
		for p in (sq as WarSquad).members():
			nearest = nearest and p.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST
	t.check(nearest, "every war figure samples with nearest filtering (no green fringe at the key edge)")
	var town_none := true
	for p in (s.crowd as Crowd).citizens:
		town_none = town_none and p.material == null
	for p in (s.crowd as Crowd).soldiers:
		if p.side == 0 and p.design_wanted == "":
			town_none = town_none and p.material == null
	t.check(town_none, "town Persons hold no material")
	WarPalette.set_god_colour(Color("4a90e8"))
	t.check((m.get_shader_parameter("god_colour") as Color).is_equal_approx(Color("4a90e8")), "set_god_colour sets the material's one uniform")
	WarPalette.set_god_colour(Color("e8602a"))
	t.check((m.get_shader_parameter("god_colour") as Color).is_equal_approx(Color("e8602a")) and m == WarPalette.material(), "it changes again on the same material")
	_done(s)


static func _marks(t) -> void:
	var s := _world()
	WarPalette.set_god_colour(Color("e8602a"))
	var marks := WarMarks.new()
	marks.zoom = 1.0
	var ours := _squad(s, WarSquad.SIDE_OURS, [_melee("F1", "militia_spear", 6)], Vector2(-20.0, -20.0), marks)
	var theirs := _squad(s, WarSquad.SIDE_HALCYON, [_melee("H1", "crusader_footman", 6)], Vector2(-8.0, -20.0), marks, 1)
	marks._collect()
	t.check(marks.pennant_count() == 2, "each squad has one pennant")
	var gold := 0
	var god := 0
	for i in marks.pennant_count():
		var c := marks.pennant_colour(i)
		gold += 1 if c.is_equal_approx(WarPalette.HALCYON_GOLD) else 0
		god += 1 if c.is_equal_approx(Color("e8602a")) else 0
	t.check(gold == 1 and god == 1, "the squad marks are gold for Halcyon and the god colour for ours")
	t.check(WarPalette.side_colour(WarSquad.SIDE_HALCYON).is_equal_approx(WarPalette.HALCYON_GOLD) and WarPalette.side_colour(WarSquad.SIDE_OURS).is_equal_approx(Color("e8602a")),
		"side_colour answers the same")
	marks.remove(ours)
	marks._collect()
	t.check(marks.pennant_count() == 1, "remove() takes a squad off the layer")
	marks.free()
	_done(s)


## A whispered crusader's mark is ours during the order and gold after it; a risen dead's mark is ours.
static func _whisper_and_risen(t) -> void:
	var s := _world()
	var marks := WarMarks.new()
	marks.zoom = 1.0
	var sq := _squad(s, WarSquad.SIDE_HALCYON, [_melee("H1", "crusader_footman", 6)], Vector2(-20.0, -20.0), marks)
	var p: Person = sq.members()[0]
	marks.add_figure(p, func() -> int: return WarMarks.allegiance(p))
	var idx := func() -> int:
		marks._collect()
		for i in marks.ring_count():
			if marks.ring_at(i).is_equal_approx(p.ground_pos) and marks.ring_px(i) == WarMarks.RING_PX_FIGURE:
				return i
		return -1
	t.check(WarMarks.allegiance(p) == WarSquad.SIDE_HALCYON and marks.ring_colour(idx.call()).is_equal_approx(WarPalette.HALCYON_GOLD), "before the whisper his mark is gold")
	var took := p.whisper(p.ground_pos, 5.0)
	t.check(took and WarMarks.allegiance(p) == WarSquad.SIDE_OURS, "during the whisper's order his mark is ours")
	t.check(marks.ring_colour(idx.call()).is_equal_approx(WarPalette.side_colour(WarSquad.SIDE_OURS)), "the ring drawn is the god's colour")
	p.end_whisper()
	t.check(WarMarks.allegiance(p) == WarSquad.SIDE_HALCYON and marks.ring_colour(idx.call()).is_equal_approx(WarPalette.HALCYON_GOLD), "after it ends the gold mark is back")
	# The risen: a figure of no side flagged ours.
	var dead := Thing.new()
	dead.ground_pos = Vector2(-4.0, -18.0)
	marks.add_figure(dead, func() -> int: return WarSquad.SIDE_OURS)
	marks._collect()
	var found := false
	for i in marks.ring_count():
		if marks.ring_at(i).is_equal_approx(dead.ground_pos):
			found = marks.ring_colour(i).is_equal_approx(WarPalette.side_colour(WarSquad.SIDE_OURS))
	t.check(found, "a risen dead's mark is ours")
	# A turned crusader by the director's override.
	var q: Person = sq.members()[1]
	q.war_side_mark = WarSquad.SIDE_OURS
	t.check(WarMarks.allegiance(q) == WarSquad.SIDE_OURS, "a director's war_side_mark overrides the side")
	marks.free()
	_done(s)


## The Champion, each priest, the bearer, the Prophet, the ram and a straggler have figure rings.
static func _rings(t) -> void:
	var s := _world()
	var marks := WarMarks.new()
	marks.zoom = 1.0
	var sq := _squad(s, WarSquad.SIDE_HALCYON, [_melee("H1", "crusader_footman", 6), _melee("H6", "war_priest", 2, "priest"),
		_melee("H7", "standard_bearer", 1, "bearer"), _melee("H9", "champion", 1, "champion")], Vector2(-20.0, -20.0), marks)
	var pro := _squad(s, WarSquad.SIDE_OURS, [_melee("F1", "militia_spear", 4), _melee("F5", "prophet", 1, "prophet")], Vector2(-4.0, -20.0), marks, 1)
	var ram := Thing.new()
	ram.ground_pos = Vector2(10.0, -20.0)
	marks.add_figure(ram, func() -> int: return WarSquad.SIDE_HALCYON)
	marks._collect()
	# 2 squad rings + 2 priests + bearer + champion + prophet + ram = 8 rings.
	var small := 0
	for i in marks.ring_count():
		small += 1 if marks.ring_px(i) == WarMarks.RING_PX_FIGURE else 0
	t.check(marks.ring_count() == 8 and small == 6, "two squad rings and six figure rings: priests x2, bearer, Champion, Prophet, ram (%d, %d)" % [marks.ring_count(), small])
	var has := func(pos: Vector2) -> bool:
		for i in marks.ring_count():
			if marks.ring_at(i).is_equal_approx(pos) and marks.ring_px(i) == WarMarks.RING_PX_FIGURE:
				return true
		return false
	t.check(has.call(sq.champion.ground_pos) and has.call(sq.bearer.ground_pos) and has.call(sq.priest.ground_pos) and has.call(pro.prophet.ground_pos) and has.call(ram.ground_pos),
		"the rings sit on those figures")
	# A straggler: one footman 7 units off his squad's lead gets a ring of his own; at 3 units he does not.
	var f: Person = null
	for p in sq.members():
		if sq.role_of(p) == "":
			f = p
			break
	f.ground_pos = sq.lead() + Vector2(0.0, 3.0)
	marks._collect()
	var near_n := marks.ring_count()
	f.ground_pos = sq.lead() + Vector2(7.0, 0.0)
	marks._collect()
	t.check(marks.ring_count() == near_n + 1 and has.call(f.ground_pos), "a straggler 7 units from his squad has a ring of his own (3 units: none)")
	marks.free()
	_done(s)


## The ring's on-screen size, from the radius _draw uses (draw_radius), is the same at the closest and the farthest zoom (+-1 px).
static func _zoom(t) -> void:
	var s := _world()
	WarPalette.set_god_colour(Color("4a90e8"))
	var marks := WarMarks.new()
	_squad(s, WarSquad.SIDE_OURS, [_melee("F1", "militia_spear", 3), _melee("F5", "prophet", 1, "prophet")], Vector2(-20.0, -20.0), marks)
	var sizes: Array[float] = []
	var worlds: Array[float] = []
	for z in [0.5, 1.0, 2.0, 3.0]:
		marks.zoom = z
		marks._collect()
		for i in marks.ring_count():
			sizes.append(marks.draw_radius(i) * z - marks.ring_px(i))
		worlds.append(marks.draw_radius(0))
	var worst := 0.0
	for d in sizes:
		worst = maxf(worst, absf(d))
	t.check(sizes.size() == 8 and worst <= 1.0, "every ring is drawn at its fixed screen size at zoom 0.5 to 3 (worst %.3f px off)" % worst)
	t.check(worlds[0] > worlds[3] * 5.0, "the world radius itself shrinks as the camera closes in (%.1f at 0.5, %.1f at 3)" % [worlds[0], worlds[3]])
	marks.free()
	_done(s)


## Gold-like colours, Decree's pale gold and Ruin's orange clash; a far god does not. The plan carries Halcyon's sun-cross always, and
## the outline (and our diamond) only under a clashing god.
static func _clash(t) -> void:
	t.check(WarPalette.clashes(Color("e8c040")) and WarPalette.clashes(Color("d8b030")) and WarPalette.clashes(Color("f0d060")), "gold-like colours clash with Halcyon's gold")
	t.check(WarPalette.clashes(GODS["decree"]), "Decree's pale gold clashes")
	t.check(WarPalette.clashes(GODS["ruin"]), "Ruin's orange (29 degrees from gold) clashes")
	for g in ["passage", "veil", "death", "dominion"]:
		t.check(not WarPalette.clashes(GODS[g]), "%s's colour does not clash" % g)
	for g in ["decree", "ruin", "passage", "death"]:
		var s := _world()
		WarPalette.set_god_colour(GODS[g])
		var marks := WarMarks.new()
		marks.zoom = 1.0
		_squad(s, WarSquad.SIDE_OURS, [_melee("F1", "militia_spear", 4)], Vector2(-20.0, -20.0), marks)
		_squad(s, WarSquad.SIDE_HALCYON, [_melee("H1", "crusader_footman", 4)], Vector2(-8.0, -20.0), marks, 1)
		marks._collect()
		var clash := WarPalette.clashes(GODS[g])
		var halcyon_cross := 0
		var ours_outline := 0
		var halcyon_outline := 0
		var ours_diamond := 0
		for i in marks.pennant_count():
			var gold := marks.pennant_colour(i).is_equal_approx(WarPalette.HALCYON_GOLD)
			if gold:
				halcyon_cross += 1 if marks.pennant_glyph(i) == WarMarks.Glyph.SUN_CROSS else 0
				halcyon_outline += 1 if marks.pennant_outlined(i) else 0
			else:
				ours_outline += 1 if marks.pennant_outlined(i) else 0
				ours_diamond += 1 if marks.pennant_glyph(i) == WarMarks.Glyph.DIAMOND else 0
		var ring_out := 0
		for i in marks.ring_count():
			ring_out += 1 if marks.ring_outlined(i) else 0
		t.check(halcyon_cross == 1 and halcyon_outline == 0, "%s: Halcyon's pennant always carries the sun-cross and never an outline" % g)
		t.check((ours_outline == 1) == clash and (ours_diamond == 1) == clash and (ring_out == 1) == clash, "%s: our outline and diamond are in the plan only when the colour clashes (%s)" % [g, str(clash)])
		marks.free()
		_done(s)
	WarPalette.set_god_colour(Color("e8602a"))


## 30 squads and 20 figure rings are one plan in one node: the same counts every time, no child node per mark.
static func _budget(t) -> void:
	var s := _world()
	var marks := WarMarks.new()
	marks.zoom = 1.0
	for i in 30:
		_squad(s, WarSquad.SIDE_HALCYON if i % 2 == 0 else WarSquad.SIDE_OURS, [_melee("H1", "crusader_footman", 1)], Vector2(-26.0 + float(i) * 1.6, -22.0 + float(i % 3) * 3.0), marks, i)
	var things: Array[Thing] = []
	for i in 20:
		var th := Thing.new()
		th.ground_pos = Vector2(-20.0 + float(i), -16.0)
		things.append(th)
		marks.add_figure(th, func() -> int: return WarSquad.SIDE_OURS)
	marks._collect()
	var first := marks.ring_count()
	marks._collect()
	t.check(first == 50 and marks.ring_count() == 50 and marks.pennant_count() == 30, "30 squads and 20 figure rings: 50 rings, 30 pennants, the same every frame (%d, %d)" % [first, marks.pennant_count()])
	t.check(marks.get_child_count() == 0, "the marks layer makes no per-mark node")
	marks.free()
	_done(s)


## Who carries a mark is asked now and then (WarMarks.LOOK_EVERY); between, the marks go with the squad and with the man.
static func _between_two_looks(t) -> void:
	var s := _world()
	var marks := WarMarks.new()
	marks.zoom = 1.0
	var sq := _squad(s, WarSquad.SIDE_HALCYON, [_melee("H1", "crusader_footman", 6)], Vector2(-20.0, -20.0), marks)
	var away: Person = sq.roster()[2]
	away.ground_pos += Vector2(WarSquad.STRAGGLE + 3.0, 0.0)
	marks._collect()
	var rings := marks.ring_count()
	var middle := marks._ring_pos[0]
	away.ground_pos += Vector2(1.0, 0.0)
	var right := true
	for i in WarMarks.LOOK_EVERY - 1:
		marks._collect(false)
		right = right and marks.ring_count() == rings and marks.pennant_count() == 1 and marks._ring_pos[rings - 1] == away.foot_px()
	t.check(rings == 2 and right and marks._ring_pos[0].distance_to(middle) < 16.0, "the squad and the one who strayed are marked at every picture (%d rings)" % rings)
	away.ground_pos = sq.roster()[1].ground_pos
	for i in WarMarks.LOOK_EVERY:
		marks._collect(false)
	t.check(marks.ring_count() == 1, "he has come back: his ring is gone after the next look")
	# A squad of ranks alone is asked every time: to ask it lays its ranks on their places, and the battle plays by them (57 of the 258 battles went another way while it was asked now and then).
	var r := WarRanks.new()
	r.setup("H1", WarSquad.SIDE_HALCYON, "crusader_footman", 2, 10, 5, 2.0)
	sq.ranks = r
	var men := sq.roster().duplicate()
	sq.roster().clear()
	var laid := 0
	for i in WarMarks.LOOK_EVERY * 2:
		sq._lead += Vector2(0.5, 0.0)
		marks._collect(false)
		laid += int(r._lead == sq._lead)
	t.check(laid == WarMarks.LOOK_EVERY * 2, "ranks without a fighter are laid on their places at every picture (%d of %d)" % [laid, WarMarks.LOOK_EVERY * 2])
	sq.roster().assign(men)
	sq.ranks = null
	marks.free()
	_done(s)


## The marks and the banners record every mark, those far outside the main picture too (the Battle Line, Task 14): the Mission Info Panel's pictures (InfoShot) and the descent's dive look at the same record with
## another camera while the mission is frozen, so what was left out would be missing there. The picture here is a small one, far from both squads.
static func _outside_the_picture(t) -> void:
	await t.process_frame  # (the suites start before the root is in the tree)
	var s := _world()
	WarPalette.set_god_colour(Color("e8602a"))
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 240)
	vp.canvas_transform = Transform2D(0.0, Vector2(100000.0, 100000.0))
	t.root.add_child(vp)
	var marks := WarMarks.new()
	var ours := _squad(s, WarSquad.SIDE_OURS, [_melee("F1", "militia_spear", 6)], Vector2(-20.0, -20.0), marks)
	var theirs := _squad(s, WarSquad.SIDE_HALCYON, [_melee("H1", "crusader_footman", 6)], Vector2(-8.0, -20.0), marks, 1)
	vp.add_child(marks)
	marks._draw()
	var picture := (marks.get_canvas_transform().affine_inverse() * marks.get_viewport_rect()).grow(1000.0)
	var out := true
	var rings := marks.ring_count()
	for i in marks.ring_count():
		out = out and not picture.has_point(marks._ring_pos[i])
		rings += 2 if marks.ring_outlined(i) else 0  # (its dark edge is two rings more)
	t.check(out and marks.ring_count() >= 2 and marks.pennant_count() == 2, "both squads and all their marks lie far outside the picture (%d rings, %d pennants)" % [marks.ring_count(), marks.pennant_count()])
	var recorded := 0
	for band: MultiMesh in marks._bands:
		recorded += band.visible_instance_count if band != null else 0
	t.check(recorded == rings, "every ring is recorded all the same (%d of %d)" % [recorded, rings])
	t.check(marks._pen_tris.size() == 2 * WarMarks.PEN_TRIS.size(), "and every pennant (%d of %d corners)" % [marks._pen_tris.size(), 2 * WarMarks.PEN_TRIS.size()])
	var d := CrusadeDirector.new()
	d.ours.append(ours)
	d.halcyon.append(theirs)
	var banners := WarBanners.new().setup(d)
	vp.add_child(banners)
	banners._draw()
	t.check(banners.drawn == 2 and banners._at.size() == 2 * WarBanners.CORNERS, "and both banners (%d carried, %d of %d corners)" % [banners.drawn, banners._at.size(), 2 * WarBanners.CORNERS])
	vp.free()
	_done(s)
