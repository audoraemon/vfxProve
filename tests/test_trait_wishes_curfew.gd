extends RefCounted
## Civilization Traits step 2, Task 4: Curfew's three wishes -- Free the curfew-breaker (PressedWish), Show me a sign through my window
## (SignWish, at home) and Strike down the curfew captain (PunishWish, patrol) -- on a bare Aldermere with a CurfewTrait set up and
## settled on it, and on real Tier 3 nights that hear each of them beside the trait's 50% share and its doubled beats.

const Kit := preload("res://tests/test_tier2_groundwork.gd")
const T2 := preload("res://tests/test_tier2_wishes.gd")
const TW := preload("res://tests/test_trait_wishes.gd")
const DT := 0.25


static func run(t) -> void:
	_breaker(t)
	_window(t)
	_captain(t)
	_captain_alone(t)
	await _curfew_night(t)


## A bare town with Curfew set up on it: {"s": world, "tr": the trait}. The trait is settled by _settle() once a wish is heard.
static func _town(seed_n := 5) -> Dictionary:
	City.use(&"aldermere")
	var s := Kit.world(MissionBook.bell_ringers(), MissionDirector.new())
	var tr := CurfewTrait.new()
	var r := RandomNumberGenerator.new()
	r.seed = seed_n
	tr.setup(s.crowd, s.town, s.d, r)
	return {"s": s, "tr": tr}


static func _def(id: String) -> WishDef:
	for d in WishBook.trait_pool("curfew"):
		if d.id == id:
			return d
	return null


static func _hear(w: Dictionary, id: String, seed_n := 3) -> Wish:
	var r := RandomNumberGenerator.new()
	r.seed = seed_n
	var wish := _def(id).instance()
	wish.from_trait = w.tr
	return wish if wish.choose(w.s.crowd, w.s.town, r, []) else null


## The night is set: the wish's people and places reserved, the trait settled as Mission.start() settles it.
static func _settle(w: Dictionary, wish: Wish) -> void:
	var d: MissionDirector = w.s.d
	d.reserved_places.append_array(wish.places())
	var reserved: Array = []
	reserved.append_array(wish.people())
	(w.tr as CurfewTrait).settle(reserved, d)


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


static func _breaker(t) -> void:
	var w := _town()
	var wish := _hear(w, "curfew_breaker") as PressedWish
	t.check(wish != null and wish.timed() and wish.waiting(), "Free the curfew-breaker is heard on a Curfew town, waiting to be engaged")
	if wish == null:
		_end(w)
		return
	t.check(_labels(wish) == ["CURFEW-BREAKER", "PATROL", "PATROL", Wish.WISHER_LABEL] and wish.def.category == "freedom"
		and wish.def.shadows == PackedStringArray(["pressed"]), "tagged CURFEW-BREAKER and PATROL (%s)" % [_labels(wish)])
	t.check(wish.check(w.s.rules) == Objective.Status.PENDING and wish.engage() and wish.engaged, "open at 0:00; a click engages it")
	(w.s.crowd as Crowd)._field.kill(wish.soldier, &"doom")
	t.check(wish.check(w.s.rules) == Objective.Status.PENDING, "one man killed: still open")
	(w.s.crowd as Crowd)._field.kill(wish.mate, &"doom")
	t.check(wish.check(w.s.rules) == Objective.Status.DONE, "both men killed: granted")
	_end(w, wish)

	var door := _town()
	var a := _hear(door, "curfew_breaker") as PressedWish
	a.engage()
	a.dragging = true
	Kit.arrive(a.child, PressedWish.barracks_door(door.s.crowd))
	t.check(a.check(door.s.rules) == Objective.Status.FAILED, "the door reached: failed")
	_end(door, a)

	var clock := _town()
	var b := _hear(clock, "curfew_breaker") as PressedWish
	b.engage()
	b.step(clock.s.rules, RescueWish.SECONDS + DT)
	t.check(RescueWish.SECONDS == 45.0 and b.check(clock.s.rules) == Objective.Status.FAILED, "the 45 s clock out: failed")
	_end(clock, b)

	var dead := _town()
	var c := _hear(dead, "curfew_breaker") as PressedWish
	c.engage()
	(dead.s.crowd as Crowd)._field.kill(c.child, &"doom")
	t.check(c.check(dead.s.rules) == Objective.Status.FAILED, "the breaker killed: failed")
	_end(dead, c)


static func _window(t) -> void:
	var w := _town()
	var wish := _hear(w, "curfew_window") as SignWish
	t.check(wish != null and wish.home != null and wish.places() == [wish.home] and wish.home.kind == Structure.Kind.HOUSE
		and not wish.home.walkable and not wish.home.destroyed, "the sign is heard: the wisher's house is its place")
	if wish == null:
		_end(w)
		return
	var tr: CurfewTrait = w.tr
	t.check(tr.wish_keep.get(wish.wisher) == wish.home, "the trait is told to keep the wisher in it")
	t.check(_labels(wish).has("WINDOW"), "tagged WINDOW (%s)" % [_labels(wish)])
	_settle(w, wish)
	t.check(wish.wisher.curfewed and tr.home_of(wish.wisher) == wish.home, "after settle() the wisher is curfewed in that house")
	var fp := wish.home.footprint
	var near := Vector2(fp.end.x + 3.9, fp.get_center().y)
	var far := Vector2(fp.end.x + 4.5, fp.get_center().y)
	wish.on_cast("doom", far)
	t.check(wish.check(w.s.rules) == Objective.Status.PENDING, "a cast 4.5 from the house does not grant it")
	wish.on_cast("doom", near)
	t.check(wish.check(w.s.rules) == Objective.Status.DONE, "a cast 3.9 from the house grants it, the wisher indoors")
	_end(w, wish)

	var fall := _town()
	var f := _hear(fall, "curfew_window") as SignWish
	_settle(fall, f)
	var tr2: CurfewTrait = fall.tr
	f.home.damage(999.0, f.home.center(), &"stone")
	tr2.step(fall.s.rules, CurfewTrait.TEND + 0.01)
	t.check(f.home.destroyed and not f.wisher.is_alive() and f.check(fall.s.rules) == Objective.Status.FAILED,
		"the house brought down with him inside: he dies and it fails")
	t.check(f.places() == [f.home] and f._target_tags().is_empty(), "its place stays set aside; the window is no longer pointed at")
	_end(fall, f)

	var out := _town()
	var o := _hear(out, "curfew_window") as SignWish
	_settle(out, o)
	o.home.destroy(o.home.center(), &"fire")
	(out.tr as CurfewTrait).wish_keep.clear()
	o.wisher.end_curfew()
	o.wisher.ground_pos = Vector2(0.0, 0.0)
	o.on_cast("doom", Vector2(0.5, 0.0))
	t.check(o.check(out.s.rules) == Objective.Status.DONE, "the house down and him out alive: a cast near him grants it, as ever")
	_end(out, o)

	var idle := _town()
	var i := _hear(idle, "curfew_window") as SignWish
	_settle(idle, i)
	Kit.run_for(idle.s, 120.0)
	t.check(i.check(idle.s.rules) == Objective.Status.PENDING, "nothing cast for 120 s: open, never failed")
	_end(idle, i)


## The first street beat's walkers at the time: Person -> true for each on a beat.
static func _walking(crowd: Crowd) -> Array[Person]:
	var out: Array[Person] = []
	for e: Array in crowd._beats:
		out.append(e[0])
	return out


static func _captain(t) -> void:
	var w := _town()
	var wish := _hear(w, "curfew_captain") as PunishWish
	t.check(wish != null and wish.target != null and (w.tr as CurfewTrait).captain == wish.target, "the captain is heard and is the trait's captain")
	if wish == null:
		_end(w)
		return
	t.check(_labels(wish).has("CAPTAIN") and wish.def.category == "vengeance", "tagged CAPTAIN (%s)" % [_labels(wish)])
	var before := (_walking(w.s.crowd) as Array).size()
	_settle(w, wish)
	var cap: Person = wish.target
	t.check(cap.post_group == CurfewTrait.PATROL_GROUP and cap.on_beat() and (_walking(w.s.crowd) as Array).has(cap),
		"after settle() the captain walks a street beat (%d walkers before, %d after)" % [before, _walking(w.s.crowd).size()])
	t.check(not (w.tr as CurfewTrait).patrols.has(cap), "he is no spare yard soldier of the trait's")
	var mate := -2
	for e: Array in (w.s.crowd as Crowd)._beats:
		if e[0] == cap:
			mate = e[7]
	t.check(mate >= 0 or not (w.tr as CurfewTrait).captain_placed, "placed by the trait, he walks the first doubled pair with a partner")
	(w.s.crowd as Crowd)._field.kill(cap, &"smite")
	wish.step(w.s.rules, DT)
	t.check(wish.check(w.s.rules) == Objective.Status.DONE, "the captain killed: granted")
	_end(w, wish)

	var gone := _town()
	var g := _hear(gone, "curfew_captain") as PunishWish
	_settle(gone, g)
	T2._vanish(gone.s, g.target)
	t.check(g.check(gone.s.rules) == Objective.Status.FAILED, "the captain vanished from the town: failed, no error")
	_end(gone, g)


## No pair of spare soldiers (R16): the captain walks the beat with the fewest walkers alone.
static func _captain_alone(t) -> void:
	var w := _town()
	var wish := _hear(w, "curfew_captain") as PunishWish
	if wish == null:
		t.check(false, "the captain is heard")
		_end(w)
		return
	var tr: CurfewTrait = w.tr
	# Every other yard soldier is held by something: reserved, so none is spare.
	var reserved: Array = []
	reserved.append_array(wish.people())
	for s in (w.s.crowd as Crowd).soldiers:
		reserved.append(s)
	reserved.erase(wish.target)
	var walkers := _walking(w.s.crowd).size()
	tr.settle(reserved, w.s.d)
	var cap: Person = wish.target
	t.check(tr.patrols.is_empty() and cap.on_beat() and cap.post_group == CurfewTrait.PATROL_GROUP,
		"with no spare pair he walks a street beat alone (%d walkers, %d patrols)" % [walkers, tr.patrols.size()])
	_end(w, wish)


## Real Tier 3 nights: each wish forced as the trait's only option, heard, no note, three wishes; and Curfew's own counts stand beside it.
static func _curfew_night(t) -> void:
	for id in ["curfew_breaker", "curfew_window", "curfew_captain"]:
		var forced := {"curfew": TW._options([TW._def(id)])}
		var m := await TW._start(t, "prisoner", TW._defs(["curfew"]), forced)
		var d: Descent = m._descent
		var mine := d.wishes.filter(func(x: Wish) -> bool: return x.def.id == id)
		t.check(mine.size() == 1 and d.wishes.size() == 3 and d.notes.is_empty(), "%s is heard: 3 wishes, notes empty (%s, %s)" % [id, TW._ids(d.wishes), d.notes])
		var c: CurfewTrait = null
		for tr in d.traits:
			if tr is CurfewTrait:
				c = tr
		if mine.is_empty() or c == null:
			await TW._free(t, m)
			continue
		var wish: Wish = mine[0]
		var crowd: Crowd = m._crowd
		var reserved: Array = m._reserved()
		var held := c.held()
		var left := 0
		for p in crowd.citizens:
			if NightRules.eligible(p, reserved, m._director):
				left += 1
		var share := float(held.size() - (1 if id == "curfew_window" else 0)) / maxf(float(held.size() - (1 if id == "curfew_window" else 0) + left), 1.0)
		t.check(not held.is_empty() and absf(share - CurfewTrait.CURFEW_INDOORS) <= 0.02,
			"%s: the 50%% share holds (%.3f; %d kept, %d eligible left)" % [id, share, held.size(), left])
		var own := 0
		var walking := 0
		for e: Array in crowd._beats:
			var b: Person = e[0]
			if b.on_beat():
				walking += 1
				own += 0 if (c.patrols.has(b) or (b == c.captain and c.captain_placed)) else 1
		var captain_in := c.captain != null and c.captain.on_beat()
		if id == "curfew_captain":
			t.check(captain_in and c.captain.post_group == CurfewTrait.PATROL_GROUP and m._director.reserved.has(c.captain),
				"%s: the captain walks a street beat and stays reserved" % id)
		t.check(own > 0 and walking == roundi(own * CurfewTrait.CURFEW_PATROL), "%s: the beats are walked by %d, twice their own %d" % [id, walking, own])
		if id == "curfew_window":
			var win: SignWish = wish as SignWish
			t.check(win.wisher.curfewed and c.home_of(win.wisher) == win.home and m._director.reserved_places.has(win.home),
				"the wisher is kept in the house the director holds")
		await TW._free(t, m)
