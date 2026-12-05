extends RefCounted
## Civilization Traits step 2, Task 3: Festival Night's three wishes -- Ruin the festival (CrowdScatterWish), Drive the festival master
## out (GoneWish) and Let the lovers meet (ReunionWish, guarded) -- on a bare Aldermere with a FestivalNightTrait set up on it.
## Every act is done from the first frame (spec rule 7).

const Kit := preload("res://tests/test_tier2_groundwork.gd")
const T2 := preload("res://tests/test_tier2_wishes.gd")
const TW := preload("res://tests/test_trait_wishes.gd")
const DT := 0.25
const WALK_DT := 1.0 / 30.0

static var _frame := 0


static func run(t) -> void:
	Person.view = Rect2()  # no camera: everyone is in view
	_scatter(t)
	_scatter_freed(t)
	_master(t)
	await _lovers(t)
	await _festival_night(t)
	Person.frame_no = -1


## A bare town with Festival Night set up on it: {"s": world, "tr": the trait}.
static func _town(seed_n := 5) -> Dictionary:
	City.use(&"aldermere")
	var s := Kit.world(MissionBook.bell_ringers(), MissionDirector.new())
	var tr := FestivalNightTrait.new()
	var r := RandomNumberGenerator.new()
	r.seed = seed_n
	tr.setup(s.crowd, s.town, s.d, r)
	return {"s": s, "tr": tr}


static func _def(id: String) -> WishDef:
	for d in WishBook.trait_pool("festival_night"):
		if d.id == id:
			return d
	return null


## The wish `id` heard on `w`'s town; null when the town gives it none.
static func _hear(w: Dictionary, id: String, seed_n := 3) -> Wish:
	var r := RandomNumberGenerator.new()
	r.seed = seed_n
	var wish := _def(id).instance()
	wish.from_trait = w.tr
	return wish if wish.choose(w.s.crowd, w.s.town, r, []) else null


static func _end(w: Dictionary, wish: Wish = null) -> void:
	if wish != null:
		wish.release()
	Kit.done(w.s)


static func _alive(p: Variant) -> bool:
	return MissionDirector._alive(p)


## One DT of the night: the crowd and the Rules once, then the wish's own people (and so the girl and the lover) walk in short frames,
## the wish stepped each; the wish is judged at the end.
static func _tick(w: Dictionary, wish: Wish) -> void:
	var rules: Rules = w.s.rules
	(w.s.crowd as Crowd).advance(DT)
	rules.advance(DT)
	for k in 8:
		_frame += 1
		Person.frame_no = _frame  # headless runs have no engine frames: count them, so no walker is skipped by the calm rate
		for p in wish.people():
			p.frame(WALK_DT)
		wish.step(rules, DT / 8.0)
	wish.check(rules)


## Runs `seconds` of the night; the status the wish ends on (it stops there when ended, unless told not to).
static func _run(w: Dictionary, wish: Wish, seconds: float, until_ended := true) -> Objective.Status:
	for i in roundi(seconds / DT):
		_tick(w, wish)
		if wish.status != Objective.Status.PENDING and until_ended:
			break
	return wish.status


static func _scatter(t) -> void:
	var w := _town()
	var wish := _hear(w, "festival_ruin") as CrowdScatterWish
	t.check(wish != null and not wish.goers.is_empty() and wish.goers.size() == w.tr.goers.size(), "Ruin the festival is heard on a festival town")
	if wish == null:
		_end(w)
		return
	var n := wish.goers.size()
	var need := wish.needed()
	t.check(CrowdScatterWish.SCATTER_SHARE == 0.7 and float(need) >= 0.7 * float(n) - 0.001 and float(need - 1) < 0.7 * float(n),
		"the share is 0.7 of the goers: %d of %d" % [need, n])
	var rules: Rules = w.s.rules
	t.check(wish.check(rules) == Objective.Status.PENDING and wish.scattered() == 0 and not wish.goers.has(wish.wisher)
		and not (City.current().landmark(&"market_square") as Rect2).has_point(wish.wisher.ground_pos),
		"open at 0:00 with none scattered; the wisher is no goer and stands outside the square")
	for i in need - 1:
		wish.goers[i].mind = Person.Mind.PANIC
	t.check(wish.scattered() == need - 1 and wish.check(rules) == Objective.Status.PENDING, "%d of %d panicking leaves it open (%d)" % [need - 1, n, wish.scattered()])
	# A goer who panics and then calms is still counted.
	wish.goers[0].mind = Person.Mind.CALM
	t.check(wish.scattered() == need - 1 and wish.check(rules) == Objective.Status.PENDING, "a goer who calmed again stays counted")
	wish.goers[need - 1].mind = Person.Mind.SHELTER
	t.check(wish.check(rules) == Objective.Status.DONE and wish.scattered() == need, "the %dth scattered grants it that frame" % need)
	_end(w, wish)
	# Nothing done for 300 s.
	var q := _town()
	var idle := _hear(q, "festival_ruin") as CrowdScatterWish
	var s := _run(q, idle, 300.0)
	t.check(s == Objective.Status.PENDING and idle.scattered() < idle.needed(), "nothing done for 300 s: still open (%d of %d)" % [idle.scattered(), idle.needed()])
	_end(q, idle)


static func _scatter_freed(t) -> void:
	var w := _town()
	var wish := _hear(w, "festival_ruin") as CrowdScatterWish
	if wish == null:
		t.check(false, "Ruin the festival is heard")
		_end(w)
		return
	var n := wish.goers.size()
	var need := wish.needed()
	var rules: Rules = w.s.rules
	for i in need - 1:
		T2._vanish(w.s, wish.goers[i])
	t.check(wish.scattered() == need - 1 and wish.check(rules) == Objective.Status.PENDING,
		"%d goers who left the town count as scattered, no error (%d)" % [need - 1, wish.scattered()])
	T2._vanish(w.s, wish.goers[need - 1])
	t.check(wish.scattered() == need and wish.check(rules) == Objective.Status.DONE, "one more leaves: granted")
	t.check(CrowdScatterWish.is_scattered(null) and CrowdScatterWish.is_scattered(wish.goers[0]) and not CrowdScatterWish.is_scattered(wish.wisher),
		"a freed body is scattered, a calm citizen is not (%d goers)" % n)
	_end(w, wish)
	var e := _town()
	e.tr.goers = []
	t.check(_hear(e, "festival_ruin") == null, "with no goers the wish is not heard")
	_end(e)


static func _master(t) -> void:
	var w := _town()
	var wish := _hear(w, "festival_master") as GoneWish
	t.check(wish != null and w.tr.goers.has(wish.target) and not w.tr.goers.has(wish.wisher) and wish.target != wish.wisher,
		"the master is a goer, the wisher is not")
	if wish != null:
		var labels := []
		for tag in wish.tags():
			labels.append(tag.label)
		t.check(labels.has("FESTIVAL MASTER") and wish.tags()[0].edge and wish.check(w.s.rules) == Objective.Status.PENDING,
			"tagged FESTIVAL MASTER from the edge; open at 0:00 (%s)" % [labels])
	_end(w, wish)
	for how in ["killed", "panicked", "vanished"]:
		var x := _town()
		var g := _hear(x, "festival_master", 4) as GoneWish
		if g == null:
			t.check(false, "the master wish is heard (%s)" % how)
			_end(x)
			continue
		match how:
			"killed":
				(x.s.crowd as Crowd)._field.kill(g.target, &"doom")
			"panicked":
				g.target.mind = Person.Mind.PANIC
			"vanished":
				T2._vanish(x.s, g.target)
		t.check(g.check(x.s.rules) == Objective.Status.DONE, "the master %s: granted that frame" % how)
		_end(x, g)
	var idle := _town()
	var g2 := _hear(idle, "festival_master", 6) as GoneWish
	var st := _run(idle, g2, 300.0)
	t.check(st == Objective.Status.PENDING, "untouched for 300 s: open, never failed")
	_end(idle, g2)
	var all := _town()
	for p in all.tr.goers:
		p.mind = Person.Mind.PANIC
	t.check(_hear(all, "festival_master") == null, "every goer already panicking: the wish is not heard")
	_end(all)


## The lovers on a fresh town; the girl, her father and the lover are the wish's.
static func _lovers_town(seed_n := 3) -> Dictionary:
	var w := _town()
	w["wish"] = _hear(w, "festival_lovers", seed_n) as ReunionWish
	return w


static func _lovers(t) -> void:
	var w := _lovers_town()
	var l: ReunionWish = w.wish
	t.check(l != null, "the lovers are heard on a festival town")
	if l == null:
		_end(w)
		return
	var tr: FestivalNightTrait = w.tr
	var square: Rect2 = City.current().landmark(&"market_square")
	t.check(tr.goers.has(l.wisher) and tr.goers.has(l.father) and l.wisher != l.father and l.wisher.profile.family == l.father.profile.family
		and not tr.goers.has(l.lover) and not square.has_point(l.lover.ground_pos) and not square.has_point(l.meet_at)
		and l.meet_at.distance_to(square.get_center()) > 0.0 and l.lover.goal().distance_to(l.meet_at) < 1.5,
		"the girl and her father are goers of one household, the lover is not, waiting outside the square")
	var labels := []
	for tag in l.tags():
		labels.append(tag.label)
	t.check(labels == ["GIRL", "FATHER", "LOVER"], "tags GIRL, FATHER, LOVER (%s)" % [labels])
	var start_goal := l.wisher.goal()
	var goals_same := true  # her goal is her walk into the square, then none: never the lover
	var gap_before := l.wisher.ground_pos.distance_to(l.lover.ground_pos)
	var rules: Rules = w.s.rules
	for i in 120:
		_tick(w, l)
		var goal := l.wisher.goal()
		goals_same = goals_same and (not goal.is_finite() or goal.distance_to(start_goal) < 0.01) and goal.distance_to(l.lover.ground_pos) > 1.0
	t.check(l.status == Objective.Status.PENDING and goals_same, "her father present for 30 s: she is never sent toward the meeting spot")
	t.check(l.wisher.ground_pos.distance_to(l.lover.ground_pos) >= gap_before - square.size.length(),
		"her distance to the lover did not shrink beyond her walk into the square")
	_end(w, l)
	for how in ["killed", "panicked", "vanished"]:
		var x := _lovers_town()
		var g: ReunionWish = x.wish
		if g == null:
			t.check(false, "the lovers are heard (%s)" % how)
			_end(x)
			continue
		match how:
			"killed":
				(x.s.crowd as Crowd)._field.kill(g.father, &"doom")
			"panicked":
				g.father.mind = Person.Mind.PANIC
			"vanished":
				T2._vanish(x.s, g.father)
		var st := _run(x, g, 60.0)
		t.check(st == Objective.Status.DONE, "the father %s at 0:00: she reaches the lover within 60 s (%d)" % [how, st])
		_end(x, g)
	var girl := _lovers_town()
	(girl.s.crowd as Crowd)._field.kill(girl.wish.wisher, &"doom")
	t.check(girl.wish.check(girl.s.rules) == Objective.Status.FAILED, "the girl killed: failed")
	_end(girl, girl.wish)
	var lover := _lovers_town()
	(lover.s.crowd as Crowd)._field.kill(lover.wish.lover, &"doom")
	t.check(lover.wish.check(lover.s.rules) == Objective.Status.FAILED, "the lover killed: failed")
	_end(lover, lover.wish)
	var left := _lovers_town()
	T2._vanish(left.s, left.wish.lover)
	t.check(left.wish.check(left.s.rules) == Objective.Status.FAILED, "the lover gone from the town: failed, no error")
	_end(left, left.wish)
	var gone := _lovers_town()
	(gone.s.crowd as Crowd)._field.kill(gone.wish.father, &"doom")
	var escort := _def("festival_lovers")
	var other := WishDef.make(escort.id, escort.text, escort.kind, escort.reward, ReunionWish, {"mode": "unknown"}).for_trait("festival_night", &"reunion", "")
	var e := other.instance()
	e.from_trait = gone.tr
	var r := RandomNumberGenerator.new()
	t.check(not e.choose(gone.s.crowd, gone.s.town, r, []), "a mode that is neither guarded nor escort is never heard")
	var dead := _def("festival_lovers").instance()
	dead.from_trait = gone.tr
	t.check(not (dead.choose(gone.s.crowd, gone.s.town, r, []) and GoneWish.gone((dead as ReunionWish).father, true)),
		"a father already gone is never chosen")
	dead.release()
	_end(gone, gone.wish)


static func _festival_night(t) -> void:
	for id in ["festival_ruin", "festival_master", "festival_lovers"]:
		var forced := {"festival_night": TW._options([TW._def(id)])}
		var m := await TW._start(t, "relic_run", TW._defs(["festival_night"]), forced)
		var d: Descent = m._descent
		var mine := d.wishes.filter(func(x: Wish) -> bool: return x.def.id == id)
		t.check(mine.size() == 1 and d.notes.is_empty(), "%s is heard, notes empty (%s, %s)" % [id, TW._ids(d.wishes), d.notes])
		if not mine.is_empty():
			var kept := true
			var fest: FestivalNightTrait = null
			for tr in d.traits:
				if tr is FestivalNightTrait:
					fest = tr
			for p in mine[0].people():
				kept = kept and m._director.reserved.has(p)
			t.check(kept, "%s: its people are reserved on the director" % id)
			var shared := false
			for x: Wish in d.wishes:
				if x == mine[0]:
					continue
				for p in x.people():
					shared = shared or (fest != null and fest.goers.has(p))
			t.check(not shared, "%s: no goer is another wish's person" % id)
		await TW._free(t, m)
