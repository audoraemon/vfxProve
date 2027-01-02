extends RefCounted
## What the siege breaks and who lives behind the battle (docs/superpowers/specs/2027-01-02-kak-war-siege-life-look-design.md): WarSiegeMarks and WarFolk. None of it is read by a rule.

const CDT := preload("res://tests/test_crusade_director.gd")
const DT := 1.0 / 30.0


static func run(t) -> void:
	_sheet(t)
	_merlons(t)
	_wall(t)
	_among_the_men(t)
	_gate(t)
	_places(t)
	_rounds(t)
	_ducks(t)
	_gate_falls(t)
	_powers(t)
	_ends(t)
	_out_of_sight(t)
	_old(t)


static func _marks() -> WarSiegeMarks:
	var m := WarSiegeMarks.new().setup(null, null)
	m._cut(Image.load_from_file(ProjectSettings.globalize_path(WarSiegeMarks.SHEET)))
	return m


static func _folk(d: CrusadeDirector = null) -> WarFolk:
	return WarFolk.new().setup(d, false)


static func _run_on(f: WarFolk, seconds: float) -> void:
	for i in int(seconds / DT):
		f.step(DT)


# --- the wall

static func _sheet(t) -> void:
	var m := _marks()
	var n := 0
	for level in range(1, WarSiegeMarks.WORST + 1):
		for j in 6:
			for way: String in ["a", "b"]:
				var p: Dictionary = m._map.get("hurt%d_%d%s" % [level, j, way], {})
				if p.is_empty():
					continue
				n += 1
				var r := Rect2i(p.rect[0], p.rect[1], p.rect[2], p.rect[3])
				t.check(r.end.x <= WarSiegeMarks.HALF and r.end.y <= m._new.get_height() and m._mask.get_region(r).get_used_rect().size.x > 20, "merlon %d broken to %d (%s) is on the sheet" % [j, level, way])
	t.check(n == 24, "every merlon has its two broken looks, each in two ways (%d)" % n)
	for set: String in WarCurtain.RUNS:
		t.check(m._map[set].rect[2] == WarFieldAtlas.rect(set).size.x and m._map[set].foot[1] == WarFieldAtlas.anchor(set).y, "%s is the field's own" % set)
	m.free()


static func _merlons(t) -> void:
	for i in 60:
		var y := -15.0 + 0.5 * float(i) + 0.13
		var at := WarSiegeMarks.merlon(y)
		t.check(absf(at - y) <= WarSiegeMarks.MERLON * 0.5 + 0.001, "the merlon nearest to %.2f is at %.2f" % [y, at])
	# the maker counts a run's merlons from 1.25 north of its south end
	t.check(WarSiegeMarks.merlon_no(1.5 * 3.0 - 1.25) == 0 and WarSiegeMarks.merlon_no(1.5 * 3.0 - 1.75) == 1 and WarSiegeMarks.merlon_no(-1.5 - 3.75) == 5, "and which of its run's six it is")


## The whole run that stands at `at`.
static func _whole(m: WarSiegeMarks, at: Vector2) -> Image:
	for p: Array in WarCurtain.beside_gate() + WarCurtain.pieces():
		if p[1] == at and p[0] in WarCurtain.RUNS:
			var r: Array = m._map[p[0]].rect
			return m._new.get_region(Rect2i(r[0], r[1], r[2], r[3]))
	return null


## How many pixels of the wall are gone.
static func _gone(m: WarSiegeMarks) -> int:
	var n := 0
	for at: Vector2 in m._own:
		var was := _whole(m, at)
		var img: Image = m._own[at][0]
		for y in was.get_height():
			for x in was.get_width():
				n += int(img.get_pixel(x, y).a < 0.5 and was.get_pixel(x, y).a > 0.5)
	return n


static func _wall(t) -> void:
	var m := _marks()
	var heard: Array = []
	m.struck.connect(func(what: StringName, at: Vector2) -> void: heard.append([what, at]))
	var to := Vector2(WarWallWalk.FRONT_X, 7.0)
	m.stone_fell(to)
	t.check(m.notches.size() == 1 and m.notches[0].level == 1 and absf(float(m.notches[0].y) - (7.0 - WarSiegeMarks.WALK_SHIFT)) <= 0.25, "a stone on the walk knocks a merlon off, where it fell (%s)" % [m.notches])
	t.check(heard == [[&"wall", to]] and m.stones.is_empty(), "the town hears it, and no stone lies there")
	var mid := Iso.ground_to_screen(Vector2(WarCurtain.FACE, m.notches[0].y))
	var ok := not m._own.is_empty()
	for at: Vector2 in m._own:
		ok = ok and absf(at.x + 48.0 - mid.x) < 48.0 + 120.0
		var was := _whole(m, at)
		var img: Image = m._own[at][0]
		for y in was.get_height():
			for x in was.get_width():
				if img.get_pixel(x, y) != was.get_pixel(x, y) and absf(at.x - 1.0 + float(x) - mid.x) > 130.0:
					ok = false
	t.check(ok, "only the stretch it fell on looks different (%d runs)" % m._own.size())
	var one := _gone(m)
	var runs := m._own.size()
	m.stone_fell(to + Vector2(0.0, 0.5))
	t.check(m.notches.size() == 1 and m.notches[0].level == WarSiegeMarks.WORST, "a second one near it takes the parapet down")
	t.check(_gone(m) > one and m._own.size() >= runs, "more of the wall is gone (%d pixels, then %d)" % [one, _gone(m)])
	var two := _gone(m)
	m.stone_fell(to)
	t.check(m.notches[0].level == WarSiegeMarks.WORST and m.notches.size() == 1, "nothing heals")
	m.stone_fell(Vector2(WarWallWalk.FRONT_X, 10.0))
	t.check(m.notches.size() == 2 and m.notches[1].level == 1 and _gone(m) > two, "one farther off is a place of its own")
	m.bridge_fell(WarTower.TOWER_DOCK)
	t.check(m.notches.size() == 3 and m.notches[2].level == WarSiegeMarks.WORST and absf(float(m.notches[2].y) - WarTower.TOWER_DOCK.y) < 1.0, "the tower's bridge crushes what it falls on")
	t.check(not m._fall.things.is_empty(), "blocks fall")
	for i in 400:
		m._fall.step(DT)
	t.check(m._fall.things.is_empty(), "and are gone after a while")
	m.stone_fell(Vector2(WarWallWalk.FRONT_X, -11.2))
	var lie: Array[Vector2] = []
	for f: Dictionary in m._fall.things:
		if f.kind == WarSiegeMarks.Fall.Kind.BLOCK:
			lie.append(Iso.screen_to_ground(f.to))
	t.check(lie.size() >= 7 and not lie.any(func(at: Vector2) -> bool: return WarCurtain.on_stairs(at) or at.x < WarCurtain.FACE or at.x > WarCurtain.FACE + 1.06), "blocks by the stairs lie before them, and short of the houses")
	m.free()


static func _among_the_men(t) -> void:
	var m := _marks()
	m.stone_fell(Vector2(20.0, 3.0))
	t.check(m.stones.size() == 1 and m.notches.is_empty() and m._own.is_empty(), "a stone among the men lies there")
	var was := WarLand.here
	WarLand.here = WarField.new()
	var wet := Vector2(WarField.STREAM_X - 3.0, 15.0)
	while not WarLand.wet(wet) and wet.x < 0.0:
		wet.x += 0.25
	m.stone_fell(wet)
	t.check(WarLand.wet(wet) and m.stones.size() == 1, "one in the river is gone")
	WarLand.here = was
	for i in 40:
		m.stone_fell(Vector2(10.0 + 0.3 * float(i), -3.0))
	t.check(m.stones.size() == WarSiegeMarks.STONES, "never more than %d" % WarSiegeMarks.STONES)
	m.free()


static func _gate(t) -> void:
	var m := _marks()
	var heard: Array = []
	m.struck.connect(func(what: StringName, _at: Vector2) -> void: heard.append(what))
	t.check(m._bars != null and m._bars.kinds.all(func(k: StringName) -> bool: return k == &"bar"), "a barricade stands inside the gate")
	m.gate_blow(6)
	t.check(m._jolt > 0.0 and heard.is_empty() and m._bars.kinds[0] == &"bar", "a blow jolts it")
	m.gate_blow(3)
	t.check(m._bars.kinds[0] == &"bar_hurt", "the later ones break it up")
	for i in 20:
		m._process(DT)
	t.check(m._bars.position == Vector2.ZERO, "and it stands still again")
	m.gate_blow(0)
	m.gate_blow(0)
	t.check(heard == [&"gate"] and m._bars.kinds[1] == &"" and m._bars.kinds[0] == &"bar_down", "the gate that breaks throws it aside, and is told once (%s)" % [heard])
	m.free()


# --- the people

static func _places(t) -> void:
	var f := _folk()
	var town := f.people.filter(func(o: WarFolk.One) -> bool: return o.place == &"town").size()
	t.check(town >= 30 and f.people.size() - town >= 26, "%d in the town, %d in the camp" % [town, f.people.size() - town])
	var coats := f.things.filter(func(x: WarFolk.Thing) -> bool: return x.horse != "").size()
	t.check(coats == 10, "ten horses (%d)" % coats)
	for o in f.people:
		t.check(PeopleArt.has(o.design) and not (o as Node) is DummyEnemy, "%s is drawn, and is no person of the crowd's" % o.design)
		var at := Vector2(o.at.x, o.at.y)
		if o.way.is_empty():
			t.check(not WarLand.walked(Rect2(at - Vector2(0.15, 0.15), Vector2(0.3, 0.3))), "%s at %s stands where nobody of the army walks" % [o.design, at])
		if o.place != &"town":
			t.check(not o.design.begins_with("crusader") and o.at.z == 0.0, "%s carries no weapon" % o.design)
			for p in o.way:
				t.check(not WarLand.walked(Rect2(p.x - 0.1, p.y - 0.1, 0.2, 0.2)), "nor does his way cross theirs (%s)" % p)
		else:
			t.check(at.x > WarCurtain.FACE or o.at.z > 0.0, "%s is inside the wall" % o.design)
	for x in f.things:
		var g := Iso.screen_to_ground(x.position)
		t.check(not WarLand.walked(Rect2(g - Vector2(0.1, 0.1), Vector2(0.2, 0.2))), "%s%s at %s is in nobody's way" % [x.kind, x.horse, g])
		t.check(x.horse != "" or x.kind.begins_with("cart:") or WarFolk._map.has(x.kind) or WarFieldAtlas.has(x.kind), "%s has a picture" % x.kind)
	f.free()


static func _off_way(o: WarFolk.One) -> float:
	var best := INF
	for i in o.way.size():
		var a := o.way[i]
		var b := o.way[(i + 1) % o.way.size()]
		best = minf(best, Geometry3D.get_closest_point_to_segment(o.at, a, b).distance_to(o.at))
	return best


static func _rounds(t) -> void:
	var f := _folk()
	var been := {}
	var full := {}
	for i in int(70.0 / DT):
		f.step(DT)
		for o in f.people:
			if not o.way.is_empty():
				(been.get_or_add(o.n, {}) as Dictionary)[o.leg] = true
				(full.get_or_add(o.n, {}) as Dictionary)[o.loaded()] = true
	var high := 0
	for o in f.people:
		if o.way.is_empty():
			t.check(Vector2(o.at.x, o.at.y) == Vector2(o.post.x, o.post.y), "%s stays where he works" % o.design)
			continue
		t.check((been[o.n] as Dictionary).size() == o.way.size() and _off_way(o) < 0.05, "%s goes all his way round and keeps to it (%.3f off)" % [o.design, _off_way(o)])
		t.check((full[o.n] as Dictionary).size() == 2, "%s goes out loaded and comes back with empty hands" % o.design)
		for p in o.way:
			high += int(p.z > 0.0)
	t.check(high > 0, "some of them go up to the archers")
	f.free()


static func _ducks(t) -> void:
	var f := _folk()
	_run_on(f, 2.0)
	var at := Vector2(WarWallWalk.BACK_X, 7.0)
	var near := f.people.filter(func(o: WarFolk.One) -> bool: return o.place == &"town" and o.does == WarFolk.Does.JOB and Vector2(o.at.x, o.at.y).distance_to(at) < WarFolk.NEAR)
	f.heard(&"wall", at)
	t.check(near.size() > 2 and near.all(func(o: WarFolk.One) -> bool: return o.does == WarFolk.Does.DUCK), "%d near the stone duck" % near.size())
	t.check(f.people.filter(func(o: WarFolk.One) -> bool: return o.does == WarFolk.Does.DUCK).size() == near.size(), "and nobody else")
	_run_on(f, 12.0)
	t.check(near.all(func(o: WarFolk.One) -> bool: return o.does == WarFolk.Does.JOB), "then they go on with their work")
	_run_on(f, 40.0)
	t.check(near.all(func(o: WarFolk.One) -> bool: return Vector2(o.at.x, o.at.y) == Vector2(o.post.x, o.post.y) if o.way.is_empty() else _off_way(o) < 0.05), "each in his own place again")
	f.free()


static func _gate_falls(t) -> void:
	var f := _folk()
	_run_on(f, 9.0)
	f.heard(&"gate", Vector2(WarCurtain.FACE, 0.0))
	_run_on(f, 16.0)
	for o in f.people:
		if o.place == &"town":
			t.check(o.does == WarFolk.Does.GONE and not o.visible and o.at.z == 0.0, "the gate is broken: %s has fled (%s at %s)" % [o.design, o.does, o.at])
		else:
			t.check(o.does == WarFolk.Does.JOB or o.does == WarFolk.Does.DOWN, "the camp goes on with its work")
	f.ended(true)
	_run_on(f, 12.0)
	var back := f.people.filter(func(o: WarFolk.One) -> bool: return o.place == &"town" and o.does == WarFolk.Does.CHEER)
	t.check(back.size() == f.people.filter(func(o: WarFolk.One) -> bool: return o.place == &"town" and not o.hurt).size() and back.all(func(o: WarFolk.One) -> bool: return WarFolk.SQUARE.grow(0.1).has_point(Vector2(o.at.x, o.at.y))), "the battle is won: %d come back to the gate and cheer" % back.size())
	t.check(f.people.all(func(o: WarFolk.One) -> bool: return o.place == &"town" or o.does in [WarFolk.Does.GONE, WarFolk.Does.DOWN]), "and the camp is empty")
	f.free()


static func _powers(t) -> void:
	var f := _folk()
	var cook: WarFolk.One = f.people.filter(func(o: WarFolk.One) -> bool: return o.design == "innkeeper")[0]
	var at := Vector2(cook.at.x, cook.at.y)
	f.power("whisper", at + Vector2(6.0, 0.0))
	t.check(f.people.all(func(o: WarFolk.One) -> bool: return o.does in [WarFolk.Does.JOB, WarFolk.Does.DOWN]), "a whisper far off frightens nobody")
	f.power("smite", at)
	t.check(cook.does == WarFolk.Does.DOWN, "who stands in a power falls")
	var fled := f.people.filter(func(o: WarFolk.One) -> bool: return o.does == WarFolk.Does.FLEE)
	t.check(fled.size() > 5 and fled.all(func(o: WarFolk.One) -> bool: return o.place == &"south"), "the others there run (%d)" % fled.size())
	f.power("smite", Vector2(42.0, 9.0))
	t.check(f.people.all(func(o: WarFolk.One) -> bool: return o.place != &"town" or o.does != WarFolk.Does.DOWN or o.hurt), "nobody of the town falls by his own god")
	_run_on(f, 8.0)
	t.check(cook.does == WarFolk.Does.DOWN and cook.visible and fled.all(func(o: WarFolk.One) -> bool: return o.does == WarFolk.Does.GONE), "he lies there, they are gone")
	f.free()


static func _ends(t) -> void:
	var f := _folk()
	_run_on(f, 1.0)
	f.ended(false)
	_run_on(f, 16.0)
	t.check(f.people.all(func(o: WarFolk.One) -> bool: return o.does == WarFolk.Does.GONE if o.place == &"town" else o.does in [WarFolk.Does.CHEER, WarFolk.Does.DOWN]), "the battle is lost: the town has fled, the camp cheers")
	f.free()
	# a battle tells them so
	var s: Dictionary = CDT._world(1)
	var d: CrusadeDirector = s.d
	d.folk = _folk(d)
	d._end(CrusadeDirector.Phase.WON, "broken")
	t.check(d.folk.people.any(func(o: WarFolk.One) -> bool: return o.does == WarFolk.Does.CHEER), "the director tells them of its end")
	d.folk.free()
	d.folk = null
	CDT._done(s)


static func _out_of_sight(t) -> void:
	var f := _folk()
	_run_on(f, 1.0)
	var o: WarFolk.One = f.people[0]
	var was := o.at
	(f._places[&"town"] as Dictionary).owed = 0.0
	f._step(o, 0.4, false)
	t.check(o.at != was, "out of the picture one's clock goes on")
	f.free()


static func _old(t) -> void:
	var was := WarFolk.on
	WarFolk.on = false
	t.check(WarFolk.fires().is_empty(), "--siege=old: none of their fires burns")
	WarFolk.on = true
	t.check(WarFolk.fires().size() == WarFolk.FIRES.size(), "else all of them")
	WarFolk.on = was
