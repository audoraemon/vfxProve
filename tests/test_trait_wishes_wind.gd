extends RefCounted
## Civilization Traits step 2, Task 7: Dry Wind's three wishes -- Let the wind take the lord's row (RowRuinWish), Save the man blamed
## for the fires (PressedWish) and Let me be the new fire warden (GoneWish, a soldier) -- on a bare Aldermere with a DryWindTrait set up
## on it, and on real Tier 3 nights that hear each of them (never failed with no cast).

const Kit := preload("res://tests/test_tier2_groundwork.gd")
const T2 := preload("res://tests/test_tier2_wishes.gd")
const TW := preload("res://tests/test_trait_wishes.gd")
const DT := 0.25


static func run(t) -> void:
	Person.view = Rect2()  # no camera: everyone is in view
	_row(t)
	_row_geometry(t)
	_blamed(t)
	_warden(t)
	await _wind_never_fails(t)
	Person.frame_no = -1


## A bare town with Dry Wind set up on it: {"s": world, "tr": the trait}.
static func _town(seed_n := 5) -> Dictionary:
	City.use(&"aldermere")
	var s := Kit.world(MissionBook.bell_ringers(), MissionDirector.new())
	var tr := DryWindTrait.new()
	var r := RandomNumberGenerator.new()
	r.seed = seed_n
	tr.setup(s.crowd, s.town, s.d, r)
	return {"s": s, "tr": tr}


static func _def(id: String) -> WishDef:
	for d in WishBook.trait_pool("dry_wind"):
		if d.id == id:
			return d
	return null


static func _hear(w: Dictionary, id: String, seed_n := 3) -> Wish:
	for k in 12:
		var r := RandomNumberGenerator.new()
		r.seed = seed_n + k
		var wish := _def(id).instance()
		wish.from_trait = w.tr
		if wish.choose(w.s.crowd, w.s.town, r, []):
			return wish
	return null


static func _end(w: Dictionary, wish: Wish = null) -> void:
	if wish != null:
		wish.release()
	w.tr.release()
	Kit.done(w.s)


static func _labels(wish: Wish) -> Array:
	var out := []
	for tag in wish.tags():
		out.append(tag.label)
	return out


static func _row(t) -> void:
	var w := _town()
	var found := RowRuinWish.rows(w.s.town, [])
	t.check(RowRuinWish.ROW_COUNT == 3 and found.size() >= 3, "Aldermere gives at least 3 rows of three houses (%d)" % found.size())
	var wish := _hear(w, "wind_row") as RowRuinWish
	t.check(wish != null and wish.row.size() == 3 and wish.def.category == &"malice" and wish.def.clashes == PackedStringArray(["spares_houses"]),
		"Let the wind take the lord's row is heard: three houses")
	if wish == null:
		_end(w)
		return
	for s in wish.row:
		t.check(RuinWish.fits(s, "house") and not s.destroyed, "each of the row is a standing house")
	t.check(wish.places() == wish.row and wish.people() == [wish.wisher], "places() is the row, people() the wisher")
	t.check(_labels(wish).count("LORD'S ROW") == 3 and wish.tags()[0].edge, "three LORD'S ROW tags, pointed at from the edge (%s)" % [_labels(wish)])
	var rules: Rules = w.s.rules
	t.check(wish.check(rules) == Objective.Status.PENDING, "open at 0:00")
	wish.row[0].destroyed = true
	t.check(_labels(wish).count("LORD'S ROW") == 2, "two tags when one has fallen")
	wish.row[1].destroyed = true
	t.check(wish.check(rules) == Objective.Status.PENDING and _labels(wish).count("LORD'S ROW") == 1, "two destroyed: still open, one tag")
	wish.row[2].destroyed = true
	t.check(wish.check(rules) == Objective.Status.DONE, "the third destroyed: granted")
	_end(w, wish)

	var idle := _town()
	var i := _hear(idle, "wind_row") as RowRuinWish
	Kit.run_for(idle.s, 300.0)
	t.check(i.check(idle.s.rules) == Objective.Status.PENDING, "untouched for 300 s: open, never failed")
	_end(idle, i)

	var dead := _town()
	var d := _hear(dead, "wind_row") as RowRuinWish
	(dead.s.crowd as Crowd)._field.kill(d.wisher, &"doom")
	t.check(d.check(dead.s.rules) == Objective.Status.FAILED, "only the wisher's death fails it")
	_end(dead, d)

	var taken := _town()
	var r := RandomNumberGenerator.new()
	var all := RowRuinWish.rows(taken.s.town, [])
	var held: Array = (all[0] as Array).duplicate()
	for row in RowRuinWish.rows(taken.s.town, held):
		for s in row:
			if held.has(s):
				t.check(false, "a taken house is in no row")
	var x := _def("wind_row").instance() as RowRuinWish
	x.from_trait = taken.tr
	var heard := x.choose(taken.s.crowd, taken.s.town, r, held)
	t.check(not heard or not (x.row.any(func(s: Structure) -> bool: return (all[0] as Array).has(s))), "a row never uses a taken house")
	_end(taken, x)


## Every row's three: houses, neighbours within ROW_SPAN, centres aligned within ROW_ALIGN.
static func _row_geometry(t) -> void:
	var w := _town()
	var ok := true
	for row: Array in RowRuinWish.rows(w.s.town, []):
		var along := Vector2.RIGHT if absf(row[2].center().x - row[0].center().x) > absf(row[2].center().y - row[0].center().y) else Vector2.DOWN
		var across := Vector2(along.y, along.x)
		for k in 2:
			var a: Structure = row[k]
			var b: Structure = row[k + 1]
			var gap := (b.footprint.position - a.footprint.end).dot(along)
			var off := absf((b.center() - a.center()).dot(across))
			if not RuinWish.fits(a, "house") or gap < 0.0 or gap > RowRuinWish.ROW_SPAN or off > RowRuinWish.ROW_ALIGN:
				ok = false
	t.check(ok, "every row's neighbours are within ROW_SPAN and aligned within ROW_ALIGN")
	_end(w)


static func _blamed(t) -> void:
	var w := _town()
	var wish := _hear(w, "wind_blamed") as PressedWish
	t.check(wish != null and wish.timed() and wish.waiting() and wish.def.category == &"salvation" and wish.def.shadows == PackedStringArray(["pressed"]),
		"Save the man blamed for the fires is heard, waiting to be engaged")
	if wish == null:
		_end(w)
		return
	t.check(_labels(wish) == ["BLAMED MAN", "GUARD", "GUARD", Wish.WISHER_LABEL], "tagged BLAMED MAN and GUARD (%s)" % [_labels(wish)])
	t.check(wish.check(w.s.rules) == Objective.Status.PENDING and wish.engage() and wish.engaged, "open at 0:00; a click engages it")
	(w.s.crowd as Crowd)._field.kill(wish.soldier, &"doom")
	t.check(wish.check(w.s.rules) == Objective.Status.PENDING, "one guard killed: still open")
	(w.s.crowd as Crowd)._field.kill(wish.mate, &"doom")
	t.check(wish.check(w.s.rules) == Objective.Status.DONE, "both guards killed: granted")
	_end(w, wish)

	var door := _town()
	var a := _hear(door, "wind_blamed") as PressedWish
	a.engage()
	a.dragging = true
	Kit.arrive(a.child, PressedWish.barracks_door(door.s.crowd))
	t.check(a.check(door.s.rules) == Objective.Status.FAILED, "the door reached: failed")
	_end(door, a)

	var clock := _town()
	var b := _hear(clock, "wind_blamed") as PressedWish
	b.engage()
	b.step(clock.s.rules, RescueWish.SECONDS + DT)
	t.check(b.check(clock.s.rules) == Objective.Status.FAILED, "the clock out: failed")
	_end(clock, b)

	var dead := _town()
	var c := _hear(dead, "wind_blamed") as PressedWish
	c.engage()
	(dead.s.crowd as Crowd)._field.kill(c.child, &"doom")
	t.check(c.check(dead.s.rules) == Objective.Status.FAILED, "his death: failed")
	_end(dead, c)


static func _warden(t) -> void:
	var w := _town()
	var wish := _hear(w, "wind_warden") as GoneWish
	t.check(wish != null and wish.def.category == &"ambition" and wish.target != null
		and w.s.crowd.soldiers.has(wish.target), "Let me be the new fire warden is heard: a free soldier")
	if wish == null:
		_end(w)
		return
	var labels := _labels(wish)
	t.check(labels.has("FIRE WARDEN") and wish.tags()[0].edge and wish.check(w.s.rules) == Objective.Status.PENDING,
		"tagged FIRE WARDEN from the edge; open at 0:00 (%s)" % [labels])
	_end(w, wish)
	for how in ["killed", "panicked", "vanished"]:
		var x := _town()
		var g := _hear(x, "wind_warden", 4) as GoneWish
		if g == null:
			t.check(false, "the warden wish is heard (%s)" % how)
			_end(x)
			continue
		match how:
			"killed":
				(x.s.crowd as Crowd)._field.kill(g.target, &"doom")
			"panicked":
				g.target.mind = Person.Mind.PANIC
			"vanished":
				var crowd: Crowd = x.s.crowd
				crowd._field.remove(g.target)
				crowd.soldiers.erase(g.target)
				g.target.free()
		t.check(g.check(x.s.rules) == Objective.Status.DONE, "the warden %s: granted that frame" % how)
		_end(x, g)
	var idle := _town()
	var g2 := _hear(idle, "wind_warden", 6) as GoneWish
	Kit.run_for(idle.s, 300.0)
	t.check(g2.check(idle.s.rules) == Objective.Status.PENDING, "untouched for 300 s: open, never failed")
	_end(idle, g2)


## A real Tier 3 night (The Prisoner's) forced to hear each of the three, nothing cast for 120 s: the wish is heard and still open.
static func _wind_never_fails(t) -> void:
	for id in ["wind_row", "wind_blamed", "wind_warden"]:
		var forced := {"dry_wind": TW._options([TW._def(id)])}
		var m := await TW._start(t, "prisoner", TW._defs(["dry_wind"]), forced)
		var d: Descent = m._descent
		var mine := d.wishes.filter(func(x: Wish) -> bool: return x.def.id == id)
		t.check(mine.size() == 1 and d.wishes.size() == 3 and d.notes.is_empty(), "%s is heard: 3 wishes, notes empty (%s, %s)" % [id, TW._ids(d.wishes), d.notes])
		for i in roundi(120.0 / DT):
			m._rules.advance(DT)
			m._crowd.advance(DT)
		if mine.size() == 1:
			t.check(mine[0].status == Objective.Status.PENDING, "%s: 120 s with no cast, still open" % id)
		await TW._free(t, m)
