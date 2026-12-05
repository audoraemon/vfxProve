extends RefCounted
## Civilization Traits step 2, Task 5: Religious Night's three wishes -- Let them hear my god (ListenersWish), Silence the false preacher
## (PunishWish, "preacher") and Save the accused from the mob (PressedWish, goal temple) -- and the first preacher's start at his first
## stop, on a bare Aldermere with a ReligiousNightTrait set up on it.

const Kit := preload("res://tests/test_tier2_groundwork.gd")
const T2 := preload("res://tests/test_tier2_wishes.gd")
const TW := preload("res://tests/test_trait_wishes.gd")
const DT := 0.25


static func run(t) -> void:
	_first_stop(t)
	_listeners(t)
	_listeners_fail(t)
	_false_preacher(t)
	_accused(t)
	_shadow_heretic(t)


## A bare town with Religious Night set up on it: {"s": world, "tr": the trait}.
static func _town(seed_n := 5) -> Dictionary:
	City.use(&"aldermere")
	var s := Kit.world(MissionBook.bell_ringers(), MissionDirector.new())
	var tr := TraitBook.by_id("religious_night").make_trait() as ReligiousNightTrait
	(s.crowd as Crowd).traits = [tr]
	var r := RandomNumberGenerator.new()
	r.seed = seed_n
	tr.setup(s.crowd, s.town, s.d, r)
	return {"s": s, "tr": tr}


static func _def(id: String) -> WishDef:
	for d in WishBook.trait_pool("religious_night"):
		if d.id == id:
			return d
	return null


static func _hear(w: Dictionary, id: String, seed_n := 3) -> Wish:
	var r := RandomNumberGenerator.new()
	r.seed = seed_n
	var wish := _def(id).instance()
	wish.from_trait = w.tr
	return wish if wish.choose(w.s.crowd, w.s.town, r, []) else null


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


## `n` lay citizens (none in `but`) stand calm, of no faith, round `stop`, 1.5 to 3 away; every other citizen or soldier within 7 of it
## (but a cleric) is sent far off, so the crowd is exactly these.
static func _gather(crowd: Crowd, stop: Vector2, n: int, but: Array) -> Array[Person]:
	var out: Array[Person] = []
	for p in Wish.lay(crowd, but):
		if out.size() >= n:
			break
		out.append(p)
	for p in crowd.citizens + crowd.soldiers:
		if is_instance_valid(p) and not out.has(p) and p.ground_pos.distance_to(stop) <= 7.0 				and not (p.profile != null and CitizenProfile.is_clergy(p.profile.role)):
			p.ground_pos = stop + Vector2(60.0, 60.0)
	for i in out.size():
		var p := out[i]
		p.mind = Person.Mind.CALM
		p.profile.faith = CitizenProfile.Faith.NONE
		p.ground_pos = stop + Vector2(1.5 + 0.3 * i, 0.5 * i - 1.0)
	return out


## The first preacher begins at his first stop, preaching; the others walk.
static func _first_stop(t) -> void:
	var w := _town()
	var tr: ReligiousNightTrait = w.tr
	var crowd: Crowd = w.s.crowd
	t.check(tr.preachers.size() == ReligiousNightTrait.PREACHERS, "three preachers are set up (%d)" % tr.preachers.size())
	if tr.preachers.size() < 3:
		_end(w)
		return
	var pr: ReligiousNightTrait.Preacher = tr.preachers[0]
	var p: Person = pr.man
	t.check(p.ground_pos.distance_to(pr.route.goal()) <= VigilRoute.ARRIVE and pr.left == ReligiousNightTrait.PREACH_STOP and p.mind == Person.Mind.DUTY
		and p.anchor == pr.route.goal(), "preacher 0 stands at his first stop with the stop before him (%.2f from it, %.1f s left)"
		% [p.ground_pos.distance_to(pr.route.goal()), pr.left])
	var walking := true
	for i in [1, 2]:
		var o: ReligiousNightTrait.Preacher = tr.preachers[i]
		walking = walking and o.left == 0.0 and o.route.active and o.route.leg == 0
	t.check(walking, "the other two are walking")
	var stop := pr.route.goal()
	var lay := _gather(crowd, stop, 4, [])
	tr.step(w.s.rules, DT)
	p.frame(DT)
	var heard := 0
	for l: ReligiousNightTrait.Listener in pr.listeners:
		heard += 1
	t.check(lay.size() == 4 and heard >= 4 and pr.left > 0.0 and pr.left < ReligiousNightTrait.PREACH_STOP,
		"calm citizens within PREACH_PULL listen by the first look (%d of %d), the stop running (%.2f s left)" % [heard, lay.size(), pr.left])
	_end(w)


static func _listeners(t) -> void:
	var w := _town()
	var tr: ReligiousNightTrait = w.tr
	var crowd: Crowd = w.s.crowd
	crowd.sight_scale = 1.0
	var wish := _hear(w, "religious_listeners") as ListenersWish
	t.check(wish != null and wish.def.category == &"devotion" and ListenersWish.LISTENERS == ReligiousNightTrait.PREACH_TURN and ListenersWish.LISTENERS == 3,
		"Let them hear my god is heard on a preaching town")
	if wish == null:
		_end(w)
		return
	t.check(wish.check(w.s.rules) == Objective.Status.PENDING and _labels(wish).has("LISTENERS"), "open at 0:00, tagged LISTENERS (%s)" % [_labels(wish)])
	t.check(not tr.claimed().has(wish.wisher), "its wisher is none of the preachers")
	var stop: Vector2 = (tr.preachers[0] as ReligiousNightTrait.Preacher).route.goal()
	var five := _gather(crowd, stop, 5, [wish.wisher])
	tr.step(w.s.rules, DT)
	t.check(five.size() == 5 and (tr.preachers[0] as ReligiousNightTrait.Preacher).listeners.size() == 5, "five calm citizens listen")
	t.check(wish.check(w.s.rules) == Objective.Status.PENDING, "listening alone grants nothing")
	tr.on_cast("heaven", stop + Vector2(1.0, 1.0))
	t.check(tr.most_turned == 3 and wish.check(w.s.rules) == Objective.Status.DONE, "a cast in sight turns three and grants it the same frame (%d)" % tr.most_turned)
	_end(w, wish)

	var few := _town()
	var ft: ReligiousNightTrait = few.tr
	(few.s.crowd as Crowd).sight_scale = 1.0
	var f := _hear(few, "religious_listeners") as ListenersWish
	var stop2: Vector2 = (ft.preachers[0] as ReligiousNightTrait.Preacher).route.goal()
	var two := _gather(few.s.crowd, stop2, 2, [f.wisher])
	ft.step(few.s.rules, DT)
	ft.on_cast("heaven", stop2 + Vector2(1.0, 1.0))
	t.check(two.size() == 2 and ft.most_turned == 2 and f.check(few.s.rules) == Objective.Status.PENDING,
		"a stop with only two listeners turned leaves it open (%d)" % ft.most_turned)
	_end(few, f)


static func _listeners_fail(t) -> void:
	var w := _town()
	var tr: ReligiousNightTrait = w.tr
	var crowd: Crowd = w.s.crowd
	var wish := _hear(w, "religious_listeners") as ListenersWish
	for p in tr.people():
		crowd._field.kill(p, &"smite")
		tr.on_killed(p, &"smite")
	tr.step(w.s.rules, DT)
	t.check(not tr.preaching() and wish.check(w.s.rules) == Objective.Status.FAILED and wish._target_tags().is_empty(),
		"every preacher killed: failed, no error")
	_end(w, wish)

	var freed := _town()
	var ft: ReligiousNightTrait = freed.tr
	var fw := _hear(freed, "religious_listeners") as ListenersWish
	for p in ft.people():
		T2._vanish(freed.s, p)
	ft.step(freed.s.rules, DT)
	t.check(not ft.preaching() and fw.check(freed.s.rules) == Objective.Status.FAILED, "every preacher's body freed: failed, no error")
	_end(freed, fw)

	var rite := _town()
	var rt: ReligiousNightTrait = rite.tr
	var crowd2: Crowd = rite.s.crowd
	crowd2.profile = ResponseProfile.for_tier(ResponseProfile.Tier.PREPARED)
	crowd2.rite = BanishingRite.new().setup(crowd2, rite.s.env, crowd2._grid)
	var rw := _hear(rite, "religious_listeners") as ListenersWish
	for p in crowd2.citizens:
		if CitizenProfile.is_clergy(p.profile.role) and not rt.people().has(p):
			p.inside = true
	crowd2.rite.begin()
	rt.step(rite.s.rules, DT)
	t.check(crowd2.rite.circle.size() >= 3 and not rt.preaching() and rw.check(rite.s.rules) == Objective.Status.FAILED,
		"every preacher called by the rite: failed (%d called)" % crowd2.rite.circle.size())
	_end(rite, rw)

	# A town with no preacher gives no listeners' wish.
	var none := _town()
	var nt: ReligiousNightTrait = none.tr
	nt.release()
	var late := _hear(none, "religious_listeners")
	t.check(late == null, "with no preacher on his route the wish is not heard")
	_end(none)


static func _false_preacher(t) -> void:
	var w := _town()
	var tr: ReligiousNightTrait = w.tr
	var wish := _hear(w, "religious_preacher") as PunishWish
	t.check(wish != null and tr.people().has(wish.target) and wish.def.category == &"vengeance", "the false preacher is one of the trait's preachers")
	if wish == null:
		_end(w)
		return
	t.check(_labels(wish).has("FALSE PREACHER") and not wish.people().has(null), "tagged FALSE PREACHER (%s)" % [_labels(wish)])
	t.check(not wish.wisher in tr.claimed(), "the wisher is no preacher")
	t.check(wish.check(w.s.rules) == Objective.Status.PENDING, "open at 0:00")
	var target: Person = wish.target
	(w.s.crowd as Crowd)._field.kill(target, &"smite")
	tr.on_killed(target, &"smite")
	wish.step(w.s.rules, DT)
	tr.step(w.s.rules, DT)
	t.check(wish.check(w.s.rules) == Objective.Status.DONE and tr.preaching() and tr.people().size() == 2,
		"he is killed: granted, and the trait keeps running with the others (%d)" % tr.people().size())
	_end(w, wish)

	var gone := _town()
	var g := _hear(gone, "religious_preacher") as PunishWish
	T2._vanish(gone.s, g.target)
	gone.tr.step(gone.s.rules, DT)
	t.check(g.check(gone.s.rules) == Objective.Status.FAILED, "vanished from the town: failed, no error")
	_end(gone, g)


static func _accused(t) -> void:
	var w := _town()
	var wish := _hear(w, "religious_accused") as PressedWish
	t.check(wish != null and wish.timed() and wish.waiting() and wish.def.category == &"salvation", "Save the accused is heard, waiting to be engaged")
	if wish == null:
		_end(w)
		return
	var labels := _labels(wish)
	t.check(labels.has("ACCUSED") and labels.count("TEMPLE GUARD") == 2, "tagged ACCUSED and TEMPLE GUARD (%s)" % [labels])
	t.check(not (w.tr as ReligiousNightTrait).claimed().has(wish.child), "the accused is none of the preachers")
	wish.engage()
	(w.s.crowd as Crowd)._field.kill(wish.soldier, &"doom")
	t.check(wish.check(w.s.rules) == Objective.Status.PENDING, "one guard killed: still open")
	(w.s.crowd as Crowd)._field.kill(wish.mate, &"doom")
	t.check(wish.check(w.s.rules) == Objective.Status.DONE, "both guards killed: granted")
	_end(w, wish)

	var door := _town()
	var a := _hear(door, "religious_accused") as PressedWish
	a.engage()
	a.dragging = true
	Kit.arrive(a.child, PressedWish.temple_door(door.s.crowd, door.s.town))
	t.check(a.check(door.s.rules) == Objective.Status.FAILED, "the Temple's door reached: failed")
	_end(door, a)

	var clock := _town()
	var b := _hear(clock, "religious_accused") as PressedWish
	b.engage()
	b.step(clock.s.rules, RescueWish.SECONDS + DT)
	t.check(b.check(clock.s.rules) == Objective.Status.FAILED, "the clock out: failed")
	_end(clock, b)

	var dead := _town()
	var c := _hear(dead, "religious_accused") as PressedWish
	c.engage()
	(dead.s.crowd as Crowd)._field.kill(c.wisher, &"doom")
	t.check(c.check(dead.s.rules) == Objective.Status.FAILED, "her death: failed")
	_end(dead, c)


## Beside the trait's "Save the accused" the ordinary "heretic" is never heard (R3, spec §4.4).
static func _shadow_heretic(t) -> void:
	var def := TierBook.board("sermon")
	var s := Kit.world(def, MissionDirector.new())
	var heretic := 0
	var accused := 0
	var plain := 0
	for n in 50:
		var d := TW._descent("sermon", n, ["religious_night"], {"religious_night": TW._options([_def("religious_accused")])})
		d.hear(s.crowd, s.town)
		d.hear_traits(s.crowd, s.town)
		for x in d.wishes:
			if x.def.id == "heretic":
				heretic += 1
			if x.def.id == "religious_accused":
				accused += 1
		TW._release(d.wishes)
		var p := Descent.new().setup(def, n)
		p.hear(s.crowd, s.town)
		if TW._ids(p.wishes).has("heretic"):
			plain += 1
		TW._release(p.wishes)
	t.check(heretic == 0, "'Save the accused' is never heard beside 'Save the heretic from the pyre' (%d)" % heretic)
	t.check(plain > 0, "the same seeds with no trait hear 'heretic' (%d)" % plain)
	t.check(accused > 0, "and the accused is heard in some of them (%d)" % accused)
	Kit.done(s)
