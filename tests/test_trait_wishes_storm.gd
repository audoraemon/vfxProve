extends RefCounted
## Civilization Traits step 2, Task 6: Thunderstorm's three wishes -- Stop the bailiff seizing our goods (BailiffWish), Bring my husband
## home through the storm (ReunionWish, escort mode over a PressedWish stage) and Strike down the steward, unseen (PunishWish) -- on a
## bare Aldermere with a ThunderstormTrait set up on it, and on real Tier 3 nights that hear each of them.

const Kit := preload("res://tests/test_tier2_groundwork.gd")
const T2 := preload("res://tests/test_tier2_wishes.gd")
const TW := preload("res://tests/test_trait_wishes.gd")
const DT := 0.25
const WALK_DT := 1.0 / 30.0

static var _frame := 0


static func run(t) -> void:
	Person.view = Rect2()  # no camera: everyone is in view
	_storm_bailiff(t)
	_params(t)
	await _husband(t)
	_husband_ends(t)
	_steward(t)
	await _storm_night(t)
	Person.frame_no = -1


## A bare town with Thunderstorm set up on it: {"s": world, "tr": the trait}.
static func _town(seed_n := 5) -> Dictionary:
	City.use(&"aldermere")
	var s := Kit.world(MissionBook.bell_ringers(), MissionDirector.new())
	var tr := ThunderstormTrait.new()
	var r := RandomNumberGenerator.new()
	r.seed = seed_n
	tr.setup(s.crowd, s.town, s.d, r)
	return {"s": s, "tr": tr}


static func _def(id: String) -> WishDef:
	for d in WishBook.trait_pool("thunderstorm"):
		if d.id == id:
			return d
	return null


## The wish `id` heard on `w`'s town, from the first of the seeds from `seed_n` the town gives it; null when none does.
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


## One DT of the night: the crowd and the Rules once, then `walker` in short frames, the wish stepped each; judged at the end.
static func _tick(w: Dictionary, wish: Wish, walker: Person) -> void:
	var rules: Rules = w.s.rules
	(w.s.crowd as Crowd).advance(DT)
	rules.advance(DT)
	for k in 8:
		_frame += 1
		Person.frame_no = _frame  # headless runs have no engine frames: count them, so no walker is skipped by the calm rate
		if MissionDirector._alive(walker):
			walker.frame(WALK_DT)
		wish.step(rules, DT / 8.0)
	wish.check(rules)


static func _storm_bailiff(t) -> void:
	var w := _town()
	var wish := _hear(w, "storm_bailiff") as BailiffWish
	t.check(wish != null and wish.timed() and wish.waiting() and wish.def.category == &"prosperity" and wish.def.shadows == PackedStringArray(["bailiff"]),
		"Stop the bailiff seizing our goods is heard, waiting to be engaged")
	if wish == null:
		_end(w)
		return
	t.check(_labels(wish) == ["BAILIFF", "HOME", Wish.WISHER_LABEL], "tagged BAILIFF and HOME (%s)" % [_labels(wish)])
	t.check(wish.check(w.s.rules) == Objective.Status.PENDING and wish.engage() and wish.engaged, "open at 0:00; a click engages it")
	(w.s.crowd as Crowd)._field.kill(wish.bailiff, &"doom")
	t.check(wish.check(w.s.rules) == Objective.Status.DONE, "he is killed: granted")
	_end(w, wish)

	var door := _town()
	var a := _hear(door, "storm_bailiff") as BailiffWish
	a.engage()
	Kit.arrive(a.bailiff, a.home)
	t.check(a.check(door.s.rules) == Objective.Status.FAILED, "he reaches the door: failed")
	_end(door, a)


## The tags' words are the wish's params (the default BAILIFF and HOME are the ordinary wish's, exact).
static func _params(t) -> void:
	var w := _town()
	var def := WishDef.make("carters", "Save the metal", &"prosperity", 15, BailiffWish, {"label": "CARTER", "home_label": "GATE"})
	var wish := def.instance()
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var heard := wish.choose(w.s.crowd, w.s.town, r, [])
	t.check(heard and _labels(wish) == ["CARTER", "GATE", Wish.WISHER_LABEL], "params label and home_label name the tags (%s)" % [_labels(wish)])
	_end(w, wish)


static func _husband(t) -> void:
	var w := _town()
	var wish := _hear(w, "storm_husband") as ReunionWish
	t.check(wish != null and wish.stage != null and wish.timed() and wish.waiting() and wish.def.category == &"reunion"
		and wish.def.shadows == PackedStringArray(["pressed"]), "Bring my husband home is heard, waiting to be engaged")
	if wish == null:
		_end(w)
		return
	var labels := _labels(wish)
	t.check(labels.has("HUSBAND") and labels.count("GUARD") == 2 and labels.has("HOME") and labels.has(Wish.WISHER_LABEL),
		"tagged HUSBAND, GUARD x2 and HOME (%s)" % [labels])
	t.check(wish.husband == wish.stage.child and wish.wisher == wish.stage.wisher and wish.husband.profile.family == wish.wisher.profile.family
		and wish.wisher != wish.husband, "the wisher is the wife, the husband of her household")
	var held := wish.people()
	t.check(held.has(wish.wisher) and held.has(wish.husband) and held.has(wish.stage.soldier) and held.has(wish.stage.mate),
		"people() holds the wife, the husband and both guards")
	t.check(wish.husband.ground_pos.distance_to(wish.home) > BailiffWish.HOME_REACH, "he is not at her door at the draw")
	var rules: Rules = w.s.rules
	t.check(wish.check(rules) == Objective.Status.PENDING and wish.engage() and wish.stage.engaged and not wish.engage(), "open at 0:00; engaged once")
	t.check(wish.hud_text(rules).contains(UiTheme.clock(RescueWish.SECONDS)), "the stage's clock is shown (%s)" % wish.hud_text(rules))
	var crowd: Crowd = w.s.crowd
	crowd._field.kill(wish.stage.soldier, &"doom")
	t.check(wish.check(rules) == Objective.Status.PENDING and wish.waiting() == false, "one guard killed: still open")
	crowd._field.kill(wish.stage.mate, &"doom")
	var s := wish.check(rules)
	t.check(s == Objective.Status.PENDING and wish._stage_done and not wish.timed() and not wish.hud_text(rules).contains(":"),
		"both guards killed: the stage is done, the wish open, no clock (%s)" % wish.hud_text(rules))
	t.check(_labels(wish).count("GUARD") == 0 and _labels(wish).has("HUSBAND"), "the guards' tags are gone, HUSBAND stays (%s)" % [_labels(wish)])
	var man: Person = wish.husband
	var end := Objective.Status.PENDING
	for i in roundi(60.0 / DT):
		_tick(w, wish, man)
		end = wish.status
		if end != Objective.Status.PENDING:
			break
	t.check(end == Objective.Status.DONE and man.ground_pos.distance_to(wish.home) <= BailiffWish.HOME_REACH,
		"he walks home and it is granted within 60 s (%.1f from the door)" % man.ground_pos.distance_to(wish.home))
	_end(w, wish)


static func _husband_ends(t) -> void:
	var w := _town()
	var a := _hear(w, "storm_husband") as ReunionWish
	a.engage()
	(w.s.crowd as Crowd)._field.kill(a.stage.soldier, &"doom")
	(w.s.crowd as Crowd)._field.kill(a.stage.mate, &"doom")
	a.check(w.s.rules)
	a.step(w.s.rules, DT)
	t.check(a._stage_done and a.husband.mind == Person.Mind.DUTY and a.husband.goal().distance_to(a.home) <= 1.0, "once freed he is sent home")
	(w.s.crowd as Crowd)._field.kill(a.husband, &"fire")
	t.check(a.check(w.s.rules) == Objective.Status.FAILED, "killed on the way: failed")
	_end(w, a)

	var turned := _town()
	var g := _hear(turned, "storm_husband") as ReunionWish
	g.engage()
	(turned.s.crowd as Crowd)._field.kill(g.stage.soldier, &"doom")
	(turned.s.crowd as Crowd)._field.kill(g.stage.mate, &"doom")
	g.check(turned.s.rules)
	g.husband.mind = Person.Mind.PANIC
	var before: Vector2 = g.husband.goal()
	g.step(turned.s.rules, DT)
	t.check(g.husband.mind == Person.Mind.PANIC and g.husband.goal() == before, "a husband the god has frightened is not sent")
	_end(turned, g)

	var door := _town()
	var b := _hear(door, "storm_husband") as ReunionWish
	b.engage()
	b.stage.dragging = true
	Kit.arrive(b.husband, PressedWish.barracks_door(door.s.crowd))
	t.check(b.check(door.s.rules) == Objective.Status.FAILED, "the barracks' door reached: failed")
	_end(door, b)

	var clock := _town()
	var c := _hear(clock, "storm_husband") as ReunionWish
	c.engage()
	c.step(clock.s.rules, RescueWish.SECONDS + DT)
	t.check(c.check(clock.s.rules) == Objective.Status.FAILED, "the clock out: failed")
	_end(clock, c)

	var dead := _town()
	var d := _hear(dead, "storm_husband") as ReunionWish
	d.engage()
	(dead.s.crowd as Crowd)._field.kill(d.wisher, &"doom")
	t.check(d.check(dead.s.rules) == Objective.Status.FAILED, "the wife's death: failed")
	_end(dead, d)

	# The guarded mode's release: the girl and the lover go back to their routines.
	var fest := FestivalNightTrait.new()
	var f := _town()
	var r := RandomNumberGenerator.new()
	r.seed = 5
	fest.setup(f.s.crowd, f.s.town, f.s.d, r)
	var lovers := WishBook.trait_pool("festival_night")[2].instance()
	lovers.from_trait = fest
	var heard: bool = lovers.choose(f.s.crowd, f.s.town, r, [])
	if heard:
		var lover: Person = (lovers as ReunionWish).lover
		var stay := lover.stay_left
		lovers.release()
		t.check(stay > 100.0 and lover.stay_left == 0.0, "release lets the lover go back to his routine (%.0f -> %.0f)" % [stay, lover.stay_left])
	else:
		t.check(false, "the festival's lovers are heard on this town")
	fest.release()
	_end(f)


static func _steward(t) -> void:
	var w := _town()
	var wish := _hear(w, "storm_steward") as PunishWish
	t.check(wish != null and wish.def.category == &"vengeance" and _labels(wish).has("STEWARD") and wish.check(w.s.rules) == Objective.Status.PENDING,
		"Strike down the steward is heard, open at 0:00, tagged STEWARD")
	if wish == null:
		_end(w)
		return
	var crowd: Crowd = w.s.crowd
	var z := wish.target
	for p in crowd.citizens + crowd.soldiers:
		if MissionDirector._alive(p) and p != z and p.ground_pos.distance_to(z.ground_pos) <= Crowd.DOOM_WITNESS + 0.2:
			Kit.arrive(p, p.ground_pos + Vector2(8.0, 8.0))
	crowd._field.kill(z, &"fire")
	wish.step(w.s.rules, DT)
	t.check(wish.check(w.s.rules) == Objective.Status.DONE, "an unseen kill: granted")
	_end(w, wish)

	var seen := _town()
	var s := _hear(seen, "storm_steward", 5) as PunishWish
	Kit.arrive(s.wisher, s.target.ground_pos + Vector2(1.0, 0.0))
	(seen.s.crowd as Crowd)._field.kill(s.target, &"fire")
	s.step(seen.s.rules, DT)
	t.check(s.check(seen.s.rules) == Objective.Status.FAILED, "a seen kill: failed")
	_end(seen, s)

	var gone := _town()
	var g := _hear(gone, "storm_steward", 9) as PunishWish
	T2._vanish(gone.s, g.target)
	t.check(g.check(gone.s.rules) == Objective.Status.FAILED, "vanished from the town: failed")
	_end(gone, g)


## A real Tier 3 night (the Bishop's) forced to hear each of the three: the wish is heard, three wishes, no note.
static func _storm_night(t) -> void:
	for id in ["storm_bailiff", "storm_husband", "storm_steward"]:
		var forced := {"thunderstorm": TW._options([TW._def(id)])}
		var m := await TW._start(t, "bishop", TW._defs(["thunderstorm"]), forced)
		var d: Descent = m._descent
		var mine := d.wishes.filter(func(x: Wish) -> bool: return x.def.id == id)
		t.check(mine.size() == 1 and d.wishes.size() == 3 and d.notes.is_empty(), "%s is heard: 3 wishes, notes empty (%s, %s)" % [id, TW._ids(d.wishes), d.notes])
		await TW._free(t, m)
