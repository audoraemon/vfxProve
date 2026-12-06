extends RefCounted
## Wish Rework WR-9 (spec §5, §8.5, §9): First Prayers' five Tier 1 wishes on the board night (PrayersBoardDirector): Answer My Prayer, The Hidden Faith,
## Divine Proof, Shared Devotion, The Abandoned Soul; the director's read-only accessors and its `signed` signal; CandidateWish's three modes. Real
## people in a stepped Aldermere board world (the variety fixed through NightVariety.fixed()); the wishes are bound after the director's setup() as in a night.

const Wishes := preload("res://tests/test_wishes.gd")
const T1 := preload("res://tests/test_first_prayers_rework.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")
const Need := PrayersBoardDirector.Need
const DT := 0.05
const IDS := ["answer_my_prayer", "hidden_faith", "divine_proof", "shared_devotion", "abandoned_soul"]
## [layout, quarter, doubters]: the guards either side of the door, the three quarters, two doubters then three.
const TWO := [0, 0, 0]
const THREE := [0, 0, 1]


static func run(t) -> void:
	_pool(t)
	_pairs(t)
	_appointed(t)
	_accessors(t)
	_signed_signal(t)
	_afraid_marked(t)
	_lost_doubter_pick(t)
	_nothing_free(t)
	_proof_group(t)
	_proof_impossible(t)
	_shared_two_doubters(t)
	_shared_count(t)
	_hidden_report(t)
	_hidden_ascent(t)
	_heard_in_a_night(t)
	_tags(t)
	_why_not(t)


# --- helpers ---

static func _def(id: String) -> WishDef:
	return MissionWishes.find(id)


## A new WishDef with `d`'s fields: same id, another object.
static func _copy(d: WishDef) -> WishDef:
	var c := WishDef.new()
	for p in d.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			c.set(p.name, d.get(p.name))
	return c


static func _rng(n: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = n
	return r


static func _world(picks: Array = TWO) -> Dictionary:
	return T1._world(picks)


## A wish of `id` heard in `s` (choose(), then bind() against the director); the wish, bound or not.
static func _wish(s: Dictionary, id: String, seed_n := 3) -> MissionWish:
	var w := _def(id).instance() as MissionWish
	w.choose(s.crowd, s.town, _rng(seed_n), [])
	w.bound = w.bind(s.d)
	return w


static func _kill(s: Dictionary, p: Person) -> void:
	(s.crowd as Crowd)._field.kill(p, &"fire")


static func _status(s: Dictionary, w: Wish) -> int:
	return w.check(s.rules)


## A spot both doubters see (within SIGN_R) that no ember reaches them from, for each key in turn; INF for none.
static func _both(s: Dictionary) -> Vector2:
	var d: PrayersBoardDirector = s.d
	for ring in range(2, 14):
		for a in 24:
			var at := d.door + Vector2.RIGHT.rotated(TAU * float(a) / 24.0) * float(ring) * 0.5
			var ok := true
			for p in d.doubters:
				ok = ok and p.ground_pos.distance_to(at) <= PrayersBoardDirector.SIGN_R - 0.3 and not d._cast_reaches("ember", at, p.ground_pos)
			if ok:
				return at
	return Vector2.INF


## A spot that doubter `i` sees and no other doubter does, outside any cast's reach of him; INF for none.
static func _only(s: Dictionary, i: int) -> Vector2:
	var d: PrayersBoardDirector = s.d
	var me := d.doubters[i]
	for r: float in [3.5, 4.0, 4.5, 5.0, 5.5]:
		for a in 24:
			var at := me.ground_pos + Vector2.RIGHT.rotated(TAU * float(a) / 24.0) * r
			var ok := not d._cast_reaches("ember", at, me.ground_pos)
			for k in d.doubters.size():
				if k != i:
					ok = ok and at.distance_to(d.doubters[k].ground_pos) > PrayersBoardDirector.SIGN_R + 0.3
			if ok:
				return at
	return Vector2.INF


# --- the pool ---

static func _pool(t) -> void:
	var pool := MissionWishes.pool("first_prayers")
	var ids := []
	for d in pool:
		ids.append(d.id)
	t.check(ids == IDS and not MissionWishes.pool("first_prayers").is_empty(), "First Prayers hears its five, in the GDD's order, and is switched on (%s)" % [ids])
	var cats := []
	var keeps := []
	for d in pool:
		cats.append(String(d.category))
		keeps.append(d.keep)
	t.check(cats == ["salvation", "devotion", "ambition", "devotion", "reunion"] and keeps == [false, true, false, false, false],
		"types and keep flags as spec §8.5 (%s)" % [cats])
	var titles := []
	var bad_how := 0
	for d in pool:
		titles.append(d.label())
		bad_how += 0 if d.how != "" and d.mission_id == "first_prayers" and d.reward in [10, 15] else 1
	t.check(titles == ["Answer My Prayer", "The Hidden Faith", "Divine Proof", "Shared Devotion", "The Abandoned Soul"] and bad_how == 0,
		"titles, how-lines and rewards are set (%s)" % [titles])
	t.check(_def("divine_proof").routes.size() > 0 and not WishBook.routable(_def("divine_proof"), PackedStringArray(GodTree.keys_for("dominion", 1))),
		"Divine Proof is never drawn on Dominion's starters (no wonder)")
	var gods := []
	for type: String in GodTree.RING:
		if WishBook.routable(_def("shared_devotion"), PackedStringArray(GodTree.keys_for(type, 1))):
			gods.append(type)
	t.check(gods == ["ruin", "passage", "dominion"], "Shared Devotion is drawable for the gods that proved it (%s)" % [gods])
	var others := true
	for id in ["answer_my_prayer", "hidden_faith", "abandoned_soul"]:
		others = others and _def(id).routes.is_empty()
	t.check(others, "the other three have no route filter")
	for type: String in GodTree.RING:
		if type != "dominion":
			t.check(WishBook.routable(_def("divine_proof"), PackedStringArray(GodTree.keys_for(type, 1))), "Divine Proof is drawable for %s" % type)


## Every god's starters always leave a compatible pair, and P2 and P4 (both Devotion) are never paired.
static func _pairs(t) -> void:
	var short := 0
	var devotion := 0
	for type: String in GodTree.RING:
		var powers := PackedStringArray(GodTree.keys_for(type, 1))
		for n in 60:
			var p := Wishes.pick_family("first_prayers", n * 7919 + 5, powers)
			short += 1 if p.size() < 2 else 0
			if p.size() == 2 and p[0].id in ["hidden_faith", "shared_devotion"] and p[1].id in ["hidden_faith", "shared_devotion"]:
				devotion += 1
	t.check(short == 0 and devotion == 0, "every starter loadout gets two, never Hidden Faith with Shared Devotion (short %d, paired %d)" % [short, devotion])


# --- the director ---

## C14: appointed() lists every person setup() appointed.
static func _appointed(t) -> void:
	for picks in [TWO, THREE]:
		var s := _world(picks)
		var d: PrayersBoardDirector = s.d
		var want := d.guards.size() + d.doubters.size() + d.afraid.size() + d.brothers.size()
		var got := d.appointed()
		var all := true
		for group: Array[Person] in [d.guards, d.doubters, d.afraid, d.brothers]:
			for p in group:
				all = all and got.has(p)
		t.check(not got.is_empty() and got.size() == want and all, "appointed() holds the guards, doubters, afraid and brothers (%d of %d)" % [got.size(), want])
		T1._done(s)


static func _accessors(t) -> void:
	var s := _world()
	var d: PrayersBoardDirector = s.d
	t.check(d.shrine() == d.house and d.shrine() != null, "shrine() is the well's house")
	t.check(not d.report_started() and not d.believed(d.afraid[0]) and not d.believed(null), "nothing is believed and no report has begun at 0:00")
	d.believers.append(d.afraid[0])
	t.check(d.believed(d.afraid[0]) and not d.believed(d.afraid[1]), "believed() reads the believers")
	d._report(d.guards[0], d.temple_door)
	t.check(d.report_started(), "a report run begun is read by report_started()")
	T1._done(s)


## signed: where a doubter is answered it names the people one landing answered; nobody moves because of it.
static func _signed_signal(t) -> void:
	var s := _world()
	var d: PrayersBoardDirector = s.d
	var heard := []
	d.signed.connect(func(people: Array, at: Vector2) -> void: heard.append([people.duplicate(), at]))
	var spot := _both(s)
	t.check(spot != Vector2.INF, "a spot both doubters see exists")
	var before := []
	for p in (s.crowd as Crowd).citizens:
		before.append(p.ground_pos)
	(s.rules as Rules).cast_made.emit(0, "ember", spot)
	t.check(heard.size() == 1 and heard[0][0].size() == 2 and heard[0][0].has(d.doubters[0]) and heard[0][0].has(d.doubters[1]) and heard[0][1] == spot,
		"one wonder that answers both doubters is reported once, with both (%d reports)" % heard.size())
	var after := []
	for p in (s.crowd as Crowd).citizens:
		after.append(p.ground_pos)
	t.check(before == after, "the report moved nobody")
	(s.rules as Rules).cast_made.emit(0, "ember", spot)
	t.check(heard.size() == 1, "a second wonder with nobody left to answer reports nothing")
	T1._done(s)


# --- Answer My Prayer and The Abandoned Soul (mode one) ---

## P1: the marked afraid man, drawn by the wish's own RNG: he grants it, the other does not; he dying or being taken fails it.
static func _afraid_marked(t) -> void:
	var s := _world()
	var d: PrayersBoardDirector = s.d
	var w := _wish(s, "answer_my_prayer", 3)
	var cw := w as CandidateWish
	t.check(w.bound and cw.target != null and d.afraid.has(cw.target), "the marked one is one of the two afraid")
	var again := _wish(s, "answer_my_prayer", 3) as CandidateWish
	t.check(again.target == cw.target, "the same seed marks the same man")
	var seen := {}
	for n in range(1, 30):
		seen[(_wish(s, "answer_my_prayer", n) as CandidateWish).target] = true
	t.check(seen.size() == 2, "over seeds both afraid are drawn at times (%d)" % seen.size())
	var other: Person = d.afraid[1] if cw.target == d.afraid[0] else d.afraid[0]
	t.check(_status(s, w) == Objective.Status.PENDING, "open at 0:00")
	d.believers.append(other)
	t.check(_status(s, w) == Objective.Status.PENDING, "the other afraid man coming up a Believer does not grant it")
	d.believers.append(cw.target)
	t.check(_status(s, w) == Objective.Status.DONE, "the marked one coming up a Believer grants it")
	T1._done(s)
	# he dies
	s = _world()
	d = s.d
	w = _wish(s, "answer_my_prayer", 3)
	cw = w as CandidateWish
	_kill(s, cw.target)
	t.check(_status(s, w) == Objective.Status.FAILED, "the marked man dying fails it")
	T1._done(s)
	# taken to the Temple
	s = _world()
	d = s.d
	w = _wish(s, "answer_my_prayer", 3)
	cw = w as CandidateWish
	d._taken_in(d.afraid.find(cw.target))
	t.check(_status(s, w) == Objective.Status.FAILED, "the marked man taken to the Temple fails it")
	T1._done(s)
	# the other man dying leaves it open
	s = _world()
	d = s.d
	w = _wish(s, "answer_my_prayer", 3)
	cw = w as CandidateWish
	_kill(s, d.afraid[1] if cw.target == d.afraid[0] else d.afraid[0])
	t.check(_status(s, w) == Objective.Status.PENDING, "the other afraid man dying leaves it open")
	T1._done(s)


## P5: the doubter farthest from the well's door, on each of the three quarters, with two doubters and with three.
static func _lost_doubter_pick(t) -> void:
	for picks in [[0, 0, 0], [0, 1, 0], [0, 2, 0], [0, 0, 1], [0, 1, 1], [0, 2, 1]]:
		var s := _world(picks)
		var d: PrayersBoardDirector = s.d
		var far := d.doubters[0]
		for p in d.doubters:
			if p.ground_pos.distance_to(d.door) > far.ground_pos.distance_to(d.door) + 0.0001:
				far = p
		var w := _wish(s, "abandoned_soul", 5) as CandidateWish
		t.check(w.bound and w.target == far, "%s (%d doubters): the lost doubter is the one farthest from the door" % [d.poor_quarter, d.doubters.size()])
		if picks == [0, 0, 0]:
			t.check(_status(s, w) == Objective.Status.PENDING, "open at 0:00")
			d.believers.append(far)
			t.check(_status(s, w) == Objective.Status.DONE, "the lost doubter coming up a Believer grants it")
		T1._done(s)
	var s2 := _world(THREE)
	var d2: PrayersBoardDirector = s2.d
	var w2 := _wish(s2, "abandoned_soul", 5) as CandidateWish
	for p in d2.doubters:
		if p != w2.target:
			d2.believers.append(p)
	t.check(_status(s2, w2) == Objective.Status.PENDING, "another doubter believing does not grant it")
	_kill(s2, w2.target)
	t.check(_status(s2, w2) == Objective.Status.FAILED, "the lost doubter dying fails it")
	T1._done(s2)


## R5: a candidate who can no longer pray is not chosen.
static func _nothing_free(t) -> void:
	var s := _world(THREE)
	var d: PrayersBoardDirector = s.d
	var far := (_wish(s, "abandoned_soul", 5) as CandidateWish).target
	_kill(s, far)
	var w := _wish(s, "abandoned_soul", 5) as CandidateWish
	t.check(w.bound and w.target != far and d.doubters.has(w.target), "a doubter already dead is not chosen: the next farthest is")
	for p in d.afraid:
		_kill(s, p)
	var none := _wish(s, "answer_my_prayer", 3)
	t.check(not none.bound, "with both afraid dead there is no one to mark: bind() fails")
	T1._done(s)


# --- Divine Proof (mode group) ---

## P3: one wonder that answers two doubters grants; two wonders that answer one each do not.
static func _proof_group(t) -> void:
	var s := _world()
	var d: PrayersBoardDirector = s.d
	var w := _wish(s, "divine_proof", 3)
	t.check(w.bound and _status(s, w) == Objective.Status.PENDING, "bound and open at 0:00")
	var spot := _both(s)
	(s.rules as Rules).cast_made.emit(0, "ember", spot)
	t.check(_status(s, w) == Objective.Status.DONE, "one cast answering both doubters grants it (%s)" % [T1._states(d)])
	w.release()
	T1._done(s)
	# three doubters: two casts answering one each do not
	s = _world(THREE)
	d = s.d
	w = _wish(s, "divine_proof", 3)
	var a := _only(s, 0)
	var b := _only(s, 1)
	t.check(a != Vector2.INF and b != Vector2.INF, "a spot only the first doubter sees, and one only the second")
	(s.rules as Rules).cast_made.emit(0, "ember", a)
	t.check(d.state_of(d.doubters[0]) != Need.NEED and d.state_of(d.doubters[1]) == Need.NEED, "the first cast answered one doubter alone")
	t.check(_status(s, w) == Objective.Status.PENDING, "one answered apart leaves two who can still see one at once")
	(s.rules as Rules).cast_made.emit(0, "ember", b)
	t.check(_status(s, w) != Objective.Status.DONE, "two casts answering one each do not grant it")
	t.check(_status(s, w) == Objective.Status.FAILED, "and only one doubter is left to see one: it is failed")
	w.release()
	T1._done(s)
	# a cast answering two of three grants
	s = _world(THREE)
	d = s.d
	w = _wish(s, "divine_proof", 3)
	var pair := (d.doubters[0].ground_pos + d.doubters[1].ground_pos) * 0.5
	var spot3 := Vector2.INF
	for r: float in [3.0, 3.5, 4.0, 4.5, 5.0]:
		for k in 24:
			var at := pair + Vector2.RIGHT.rotated(TAU * float(k) / 24.0) * r
			var ok := true
			for q in [d.doubters[0], d.doubters[1]]:
				ok = ok and at.distance_to(q.ground_pos) <= PrayersBoardDirector.SIGN_R - 0.3 and not d._cast_reaches("ember", at, q.ground_pos)
			if ok and spot3 == Vector2.INF:
				spot3 = at
	if spot3 != Vector2.INF:
		(s.rules as Rules).cast_made.emit(0, "ember", spot3)
		t.check(_status(s, w) == Objective.Status.DONE, "one wonder answering two of three doubters grants it")
	else:
		t.check(false, "a spot answering two of the three exists")
	w.release()
	T1._done(s)


## P3: fewer than two unsigned doubters left (a death) fails it.
static func _proof_impossible(t) -> void:
	var s := _world()
	var d: PrayersBoardDirector = s.d
	var w := _wish(s, "divine_proof", 3)
	_kill(s, d.doubters[0])
	t.check(_status(s, w) == Objective.Status.FAILED, "a doubter dead on a two-doubter night: it cannot be done, failed (%s)" % [T1._states(d)])
	w.release()
	T1._done(s)
	s = _world(THREE)
	d = s.d
	w = _wish(s, "divine_proof", 3)
	d._lost[d.doubters[0]] = true  # (a body is a wonder at its place: this one is gone without one)
	t.check(_status(s, w) == Objective.Status.PENDING, "one gone of three leaves two who can still see one")
	d._lost[d.doubters[1]] = true
	t.check(_status(s, w) == Objective.Status.FAILED, "two gone of three fails it")
	w.release()
	T1._done(s)
	# a death is a wonder: one that answers two doubters at once grants it
	s = _world(THREE)
	d = s.d
	w = _wish(s, "divine_proof", 3)
	var victim: Person = null
	for p in (s.crowd as Crowd).citizens:
		if not d.candidates().has(p) and not d.guards.has(p) and not d.brothers.has(p) and p != w.wisher and MissionDirector._alive(p) 				and p.ground_pos.distance_to(d.doubters[0].ground_pos) < 4.0 and p.ground_pos.distance_to(d.doubters[1].ground_pos) < 4.0:
			victim = p
			break
	if victim != null:
		_kill(s, victim)
		t.check(_status(s, w) == Objective.Status.DONE, "a death seen by two doubters at once is one wonder for both: granted")
	else:
		t.check(false, "a bystander stands within 4 of both doubters")
	w.release()
	T1._done(s)
	# the answered are not counted: both signed apart by walking to the door's ring
	s = _world()
	d = s.d
	w = _wish(s, "divine_proof", 3)
	d._ready_set[d.doubters[1]] = true
	t.check(_status(s, w) == Objective.Status.FAILED, "a doubter already answered (not by this wonder) leaves one: failed")
	w.release()
	T1._done(s)


# --- Shared Devotion (mode count) ---

## P4: heard only on a night with five candidates; on a two-doubter night bind() fails and the next candidate is heard in its place.
static func _shared_two_doubters(t) -> void:
	var s := _world(TWO)
	var w := _wish(s, "shared_devotion", 3)
	t.check(not w.bound, "a two-doubter night has four candidates: bind() fails")
	T1._done(s)
	# through the Descent: the fallback, with its note
	var night := Descent.new().setup(TierBook.board("first_prayers"), 4)
	# a copy, not the cached def: the fallback list must drop it by id (C17 M2); an identity compare would miss it
	night.forced_mission_wishes = [_copy(_def("shared_devotion")), _def("answer_my_prayer")]
	s = ClarityKit.world(TierBook.board("first_prayers"), null, func(d: MissionDirector, r: Rules) -> void:
		(d as PrayersBoardDirector).variety = NightVariety.fixed(TWO)
		night.reserve(r, d))
	night.attach(s.rules, s.d)
	var ids := []
	for x in night.wishes:
		ids.append(x.def.id)
	t.check(not ids.has("shared_devotion") and ids.has("answer_my_prayer") and ids.size() == 2, "the night hears another prayer in its place (%s)" % [ids])
	var gone := Descent.FALLBACK_NOTE % _def("shared_devotion").absent
	var told := 0
	for note in night.notes:
		told += 1 if note == gone else 0
	t.check(told == 1, "C17: the wish whose bind() failed is dropped once and never retried as its own fallback (%d notes: %s)" % [told, night.notes])
	var rest := []
	for d in night._rest:
		rest.append(d.id)
	t.check(not rest.has("shared_devotion"), "C17: it is not left among the fallbacks (%s)" % [rest])
	t.check(night.notes.has(Descent.FALLBACK_NOTE % _def("shared_devotion").absent), "and the plate says so (%s)" % [night.notes])
	var bad := false
	for x in night.wishes:
		bad = bad or ((x is MissionWish) and not (x as MissionWish).bound) or (s.d as PrayersBoardDirector).appointed().has(x.wisher)
	t.check(not bad, "every wish is bound and no wisher is one of the director's people")
	night.release()
	T1._done(s)
	# the same night with three doubters hears it
	night = Descent.new().setup(TierBook.board("first_prayers"), 4)
	night.forced_mission_wishes = [_def("shared_devotion"), _def("answer_my_prayer")]
	s = ClarityKit.world(TierBook.board("first_prayers"), null, func(d: MissionDirector, r: Rules) -> void:
		(d as PrayersBoardDirector).variety = NightVariety.fixed(THREE)
		night.reserve(r, d))
	night.attach(s.rules, s.d)
	ids = []
	for x in night.wishes:
		ids.append(x.def.id)
	t.check(ids == ["shared_devotion", "answer_my_prayer"] and night.notes.is_empty(), "a three-doubter night hears it (%s)" % [ids])
	night.release()
	T1._done(s)


static func _shared_count(t) -> void:
	var s := _world(THREE)
	var d: PrayersBoardDirector = s.d
	var w := _wish(s, "shared_devotion", 3)
	t.check(w.bound and d.candidates().size() == 5, "five candidates on a three-doubter night: bound")
	for i in 4:
		d.believers.append(d.candidates()[i])
	t.check(_status(s, w) == Objective.Status.PENDING, "four Believers are not five")
	d.believers.append(d.candidates()[4])
	t.check(_status(s, w) == Objective.Status.DONE, "five Believers grant it")
	T1._done(s)
	s = _world(THREE)
	d = s.d
	w = _wish(s, "shared_devotion", 3)
	_kill(s, d.afraid[0])
	t.check(_status(s, w) == Objective.Status.FAILED, "one of the five who can no longer pray fails it")
	T1._done(s)
	s = _world(THREE)
	d = s.d
	w = _wish(s, "shared_devotion", 3)
	d._taken_in(0)
	t.check(_status(s, w) == Objective.Status.FAILED, "one taken to the Temple fails it too")
	T1._done(s)


# --- The Hidden Faith (KeepPlaceWish, shrine) ---

## P2: a report run that starts fails it; the shrine harmed fails it; whole and unseen, it is held.
static func _hidden_report(t) -> void:
	var s := _world()
	var d: PrayersBoardDirector = s.d
	var w := _wish(s, "hidden_faith", 3)
	t.check(w.bound and w.held() and (w as KeepPlaceWish).target == d.house, "bound to the well's shrine and held at 0:00")
	t.check(_status(s, w) == Objective.Status.PENDING and w.held(), "open and held while nobody is reported")
	d._report(d.guards[0], d.temple_door)
	t.check(_status(s, w) == Objective.Status.FAILED and not w.held(), "a report run starting fails it (reports_started %d)" % d.reports_started)
	w.release()
	T1._done(s)
	s = _world()
	d = s.d
	w = _wish(s, "hidden_faith", 3)
	d.house.hp = maxi(d.house.hp - 1, 0)
	t.check(_status(s, w) == Objective.Status.FAILED, "the shrine harmed fails it")
	w.release()
	T1._done(s)


## P2 is granted by the ascent when it is held.
static func _hidden_ascent(t) -> void:
	var night := Descent.new().setup(TierBook.board("first_prayers"), 4)
	night.forced_mission_wishes = [_def("hidden_faith"), _def("answer_my_prayer")]
	var s := ClarityKit.world(TierBook.board("first_prayers"), null, func(d: MissionDirector, r: Rules) -> void:
		(d as PrayersBoardDirector).variety = NightVariety.fixed(TWO)
		night.reserve(r, d))
	night.attach(s.rules, s.d)
	var rules: Rules = s.rules
	rules.main_done = true
	rules.ascended = true
	night.close(rules)
	var hidden := night.wishes[0] if night.wishes[0].def.id == "hidden_faith" else night.wishes[1]
	t.check(hidden.status == Objective.Status.DONE and String(night.ledger[hidden.source_id()].state) == "granted", "held at the ascent: granted, in the ledger")
	night.release()
	T1._done(s)


# --- hearing ---

## A night hears two of the five, bound after the setup; the wishers are lay people the director has not taken.
static func _heard_in_a_night(t) -> void:
	var bad := 0
	var heard := {}
	for n in range(1, 13):
		var night := Descent.new().setup(TierBook.board("first_prayers"), Descent.seed_for(n, "first_prayers"))
		var s := ClarityKit.world(TierBook.board("first_prayers"), null, func(d: MissionDirector, r: Rules) -> void:
			(d as PrayersBoardDirector).variety = NightVariety.fixed(THREE if n % 2 == 0 else TWO)
			night.reserve(r, d))
		night.attach(s.rules, s.d)
		var dir := s.d as PrayersBoardDirector
		if night.wishes.size() != 2:
			bad += 1
		for w in night.wishes:
			heard[w.def.id] = true
			if (w is MissionWish and not (w as MissionWish).bound) or dir.appointed().has(w.wisher) or w.wisher == null:
				bad += 1
		night.release()
		T1._done(s)
	t.check(bad == 0 and heard.size() >= 3, "12 nights hear two bound wishes each, wishers none of the director's (bad %d, %d kinds heard)" % [bad, heard.size()])


## Tags: the marked man, the lost doubter, the doubters and the poor, in Wish blue, edge-arrowed where they walk.
static func _tags(t) -> void:
	var s := _world(THREE)
	var d: PrayersBoardDirector = s.d
	var one := _wish(s, "answer_my_prayer", 3) as CandidateWish
	var tags := one.tags()
	var mark: MapTag = null
	for m in tags:
		if m.label == "MARKED AFRAID":
			mark = m
	t.check(mark != null and mark.who == one.target and mark.edge and mark.color == Wish.COLOR, "the marked man is tagged MARKED AFRAID, pointed at from the edge")
	var lost := _wish(s, "abandoned_soul", 5)
	var found := false
	for m in lost.tags():
		found = found or (m.label == "LOST DOUBTER" and m.who == (lost as CandidateWish).target and m.edge)
	t.check(found, "the lost doubter is tagged LOST DOUBTER")
	var proof := _wish(s, "divine_proof", 3)
	var n := 0
	for m in proof.tags():
		n += 1 if m.label == "DOUBTER" and m.edge else 0
	t.check(n == 3, "each doubter who still wants a sign is tagged DOUBTER (%d)" % n)
	d.believers.append(one.target)
	var gone := true
	for m in one.tags():
		gone = gone and m.label != "MARKED AFRAID"
	t.check(gone, "the mark goes once he believes")
	var shared := _wish(s, "shared_devotion", 3)
	var m5 := 0
	for m in shared.tags():
		m5 += 1 if m.label == "TO PRAY" else 0
	t.check(m5 == 4, "the poor who have still to pray are tagged TO PRAY (%d)" % m5)
	var shrine := _wish(s, "hidden_faith", 3)
	var sm := shrine.tags()
	t.check(sm.size() >= 1 and sm[0].label == "SHRINE", "the shrine is tagged SHRINE")
	T1._done(s)


## C15: one plain reason line per fail or unanswered case.
static func _why_not(t) -> void:
	var s := _world(THREE)
	var d: PrayersBoardDirector = s.d
	var p1 := _wish(s, "answer_my_prayer", 3)
	t.check(p1.why_not() == "The frightened man never came up to pray", "P1 unanswered: %s" % p1.why_not())
	d._taken_in(d.afraid.find((p1 as CandidateWish).target))
	_status(s, p1)
	t.check(p1.why_not() == "The frightened man was taken to the Temple", "P1 taken: %s" % p1.why_not())
	var p1b := _wish(s, "answer_my_prayer", 4)
	_kill(s, (p1b as CandidateWish).target)
	_status(s, p1b)
	t.check(p1b.why_not() == "The frightened man died", "P1 died: %s" % p1b.why_not())
	var p5 := _wish(s, "abandoned_soul", 5)
	t.check(p5.why_not() == "The lost doubter never came up to pray", "P5 unanswered: %s" % p5.why_not())
	_kill(s, (p5 as CandidateWish).target)
	_status(s, p5)
	t.check(p5.why_not() == "The lost doubter died", "P5 died: %s" % p5.why_not())
	T1._done(s)
	s = _world(THREE)
	d = s.d
	var p3 := _wish(s, "divine_proof", 3)
	t.check(p3.why_not() == "No wonder was seen by two doubters at once", "P3 unanswered: %s" % p3.why_not())
	d._lost[d.doubters[1]] = true
	d._lost[d.doubters[2]] = true
	_status(s, p3)
	t.check(p3.why_not() == "Too few doubters were left to see one wonder together", "P3 failed: %s" % p3.why_not())
	p3.release()
	var p4 := _wish(s, "shared_devotion", 3)
	t.check(p4.why_not() == "Fewer than five of the poor could still pray", "P4 failed: %s" % p4.why_not())
	T1._done(s)
	s = _world(THREE)
	d = s.d
	var p4b := _wish(s, "shared_devotion", 3)
	t.check(p4b.why_not() == "Not five of the poor came up to pray", "P4 unanswered: %s" % p4b.why_not())
	var p2 := _wish(s, "hidden_faith", 3)
	t.check(p2.why_not() == "The night ended before the shrine was safe", "P2 unanswered: %s" % p2.why_not())
	d._report(d.guards[0], d.temple_door)
	_status(s, p2)
	t.check(p2.why_not() == "A Faithful saw someone go down the well", "P2 report: %s" % p2.why_not())
	var p2b := _wish(s, "hidden_faith", 4)
	p2b._harmed = true
	d.reports_started = 0
	t.check(p2b.why_not() == "The shrine was harmed", "P2 harmed: %s" % p2b.why_not())
	p2.release()
	p2b.release()
	var gone := _wish(s, "shared_devotion", 3)
	_kill(s, gone.wisher)
	_status(s, gone)
	t.check(gone.why_not() == "The one who prayed for it died", "a dead wisher: %s" % gone.why_not())
	T1._done(s)
