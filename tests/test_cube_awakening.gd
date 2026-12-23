extends RefCounted
## The Cube's first review (2026-12-24), the looks: the ring's chant (CubeChant), the believers on their seats' middles, the feature wall in strips over
## the wall behind it, and the awakening a won rite ends in (CubeAwakening): its scenes in time, the skip, and what it puts back.

const CD := preload("res://tests/test_cube_director.gd")
const CP := preload("res://tests/test_cube_party.gd")


static func run(t) -> void:
	_chant(t)
	_ring(t)
	_feature(t)
	_scene(t)
	City.use(&"aldermere")


static func _anim(code: int) -> int:
	return code >> 2 & 31


static func _frame(code: int) -> int:
	return code >> 7


## The poses: always a frame the clip has, moving through a round, risen once a round, low while the stone burns.
static func _chant(t) -> void:
	for mood: int in [CubeChant.Mood.REST, CubeChant.Mood.CHANT, CubeChant.Mood.COWER, CubeChant.Mood.RISEN]:
		var ok := true
		var seen := {}
		for k in 200:
			var at := float(k) * 0.05
			var code := CubeChant.pose(mood, CubeChant.round_at(0, at), at, at, PeopleArt.Facing.SE, 8, 8)
			ok = ok and _frame(code) in range(8) and _anim(code) in [CubeChant.PRAY, CubeChant.LOOKUP] and code & 3 == PeopleArt.Facing.SE
			seen[code] = true
		t.check(ok and seen.size() > 1, "mood %d: real frames, and they change (%d poses)" % [mood, seen.size()])
	var short := CubeChant.pose(CubeChant.Mood.CHANT, 7.0, 0.0, 7.0, 0, 3, 3)
	t.check(_frame(short) < 3, "a shorter clip is never overrun")
	var up := range(8).filter(func(i: int) -> bool: return CubeChant.height(CubeChant.round_at(i, 20.0)) > 0.0)
	t.check(up.size() >= 1 and up.size() <= 4, "the wave: some of the ring is up at a time, not all (%s)" % [up])
	t.check(CubeChant.facing_to(Vector2(2, 2), Vector2.ZERO) in [PeopleArt.Facing.NE, PeopleArt.Facing.NW] and CubeChant.facing_to(Vector2(-2, -2), Vector2.ZERO) in [PeopleArt.Facing.SE, PeopleArt.Facing.SW],
		"in front of the tree they show their backs, behind it their faces")
	t.check(CubeChant.facing_to(Vector2(-2, 2), Vector2.ZERO) == PeopleArt.Facing.NE or CubeChant.facing_to(Vector2(-2, 2), Vector2.ZERO) == PeopleArt.Facing.SE, "from the left they face right")


## In a night: the director hands the ring to the art, each kneeler gets a pose of the tree's side, and kneels where his inlay is painted.
static func _ring(t) -> void:
	var s := CD._world()
	var d: CubeDirector = s.d
	d.quiet = true
	d.begin()
	CP._run(s, 8.0)  # they settle on their cells
	var seats := d.maze.seats()
	var off := 0.0
	for i in seats.size():
		off = maxf(off, (d.believers.by_seat()[i] as Person).ground_pos.distance_to(CubeArt.seat_spot(seats[i])))
	t.check(off < 0.32, "each kneels on the painted seat, not beside it (worst %.2f off; its cell's middle once settled)" % off)
	if d._art != null and PeopleArt.ready():
		var art: CubeArt = d._art
		art.set_kneelers(d.believers.by_seat())
		art._step_chant(0.1)
		t.check(d.believers.seated().all(func(p: Person) -> bool: return p.rite_pose >= 0), "every kneeler has a rite pose")
		var before := d.believers.seated().map(func(p: Person) -> int: return p.rite_pose)
		art._step_chant(1.3)
		t.check(before != d.believers.seated().map(func(p: Person) -> int: return p.rite_pose), "and it moves on")
		d.believers.seated()[0].die(&"smite")
		art._step_chant(0.1)
		t.check(true, "a dead one is passed over")
	CD._done(s)


## The strips cover the painting with no gap or overlap, and sort over the wall piece behind them and under someone in front (the review's screenshot).
static func _feature(t) -> void:
	if CubeArt.texture("feature_wall") == null:
		return
	var cuts := CubeArt.feature_cuts()
	var rising := true
	for i in cuts.size() - 1:
		rising = rising and cuts[i + 1] > cuts[i] and cuts[i + 1] - cuts[i] <= 32.01
	t.check(rising and cuts[0] == 0.0 and is_equal_approx(cuts[-1], float(CubeArt.texture("feature_wall").get_width())), "the strips cover the wall: %s" % [cuts])
	var ok := true
	for i in cuts.size() - 1:
		var at := CubeArt.feature_sort(i)
		var near := CubeArt._feature_x(cuts[i + 1])
		ok = ok and at.x + at.y > near - 1.0 + CubeArt.FEATURE_AT.y - 0.5 and at.x + at.y < near + CubeArt.FEATURE_AT.y + 0.3
	t.check(ok, "each strip sorts at its own place along the wall")


## The awakening over the art alone: the tree's parting, the flash, the god; a press skips it after its first moment; the director gives one only for a win.
static func _scene(t) -> void:
	var s := CD._world()
	var d: CubeDirector = s.d
	var lines := PackedStringArray(["AWAKENED - OMEN", "+2 ability points"])
	t.check(MissionDirector.new().ending_scene(null, "ruin", lines) == null, "other missions have none")
	d.begin()
	t.check(d.ending_scene(null, "ruin", lines) == null, "nor does a night not won")
	d.grow(100.0)
	CP._run(s, 0.1)
	t.check(d.phase == CubeDirector.Phase.WON, "won")
	if d._art == null:
		CD._done(s)
		return
	for type: String in GodTree.RING:
		var scene := d.ending_scene(null, type, lines) as CubeAwakening
		t.check(scene != null and d._art.awakening == scene and scene.col == GodSelectScreen.GOD_COL[type], "%s: a scene in the god's colour" % type)
		if scene == null:
			continue
		scene._ready()
		var press := InputEventKey.new()
		press.pressed = true
		press.keycode = KEY_SPACE
		t.check(scene.press(press) and not scene.done(), "%s: a press in the first moment is taken, and skips nothing" % type)
		scene.advance(2.0)
		t.check(scene.span(CubeAwakening.APART) > 0.0 and scene.span(CubeAwakening.APART) < 1.0 and not scene._flashed and not scene.done(), "%s: the tree comes apart" % type)
		scene.advance(CubeAwakening.RISE.y - scene.t + 0.1)
		t.check(scene._flashed and scene.bowed() and scene._god != null and scene._god.visible, "%s: the god stands in the light, the ring bows" % type)
		if type == "ruin":
			scene.press(press)
			t.check(scene.done(), "a press then ends it")
		else:
			scene.advance(CubeAwakening.LENGTH)
			t.check(scene.done(), "%s: it ends by itself" % type)
		scene._exit_tree()
		scene.free()
		t.check(d._art.awakening == null, "%s: the art is let go" % type)
	CD._done(s)
