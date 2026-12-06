extends RefCounted
## Wish Rework WR-4 (spec §5, §6.2, §7.2): the Tier 1 mission-wish framework and its shared runners. Review focus 1: the two-phase hearing
## (choose() before the director's setup, bind() after it, a failed bind() falling back without taking a director's person). Review focus
## 5: no free wish at the draw and no keep pair. Every Tier 1 family is empty in the registry, so the tests register their own stub
## candidates (MissionWishes.register_for_test()) and clear them.

const DT := 0.05
const Wishes := preload("res://tests/test_wishes.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")


## A candidate for the tests: remembers when it chose and bound, and what the director looked like at bind().
class StubWish extends MissionWish:
	var chose_with_reserved := -1
	var bind_ok := true
	var saw_appointed := -1
	var bound_calls := 0

	func bind(director: MissionDirector, _taken: Array = []) -> bool:
		bound_calls += 1
		saw_appointed = director.appointed().size()
		return bind_ok


class FailingWish extends StubWish:
	func _init() -> void:
		bind_ok = false


## The town cannot give this one at choose().
class NoChooseWish extends StubWish:
	func choose(_crowd: Crowd, _town: Town, _rng: RandomNumberGenerator, _taken: Array) -> bool:
		return false


## A director for the tests: its setup() is simulated by `people`, and it offers the accessors the shared runners read.
class StubDirector extends MissionDirector:
	var people: Array[Person] = []
	var spot := Vector2.ZERO
	var pursuer := false
	var post := Vector2.ZERO

	func appointed() -> Array[Person]:
		return people

	func hunters() -> Array[Person]:
		return people

	func collectors() -> Array[Person]:
		return people

	func hide_spot() -> Vector2:
		return spot

	func pursuing() -> bool:
		return pursuer

	func stars_total() -> int:
		return 1

	func post_of(_i: int) -> Vector2:
		return post

	## The focus a wish reads (Shared Wish Pool): the hiding spot, as the Lamb's board does.
	func wish_focus() -> Array[Vector2]:
		return [spot]


static func run(t) -> void:
	_pick_stable(t)
	_pairs(t)
	_routes_filter(t)
	_bind_order(t)
	_bind_fallback(t)
	_fallback_compatible(t)
	_bind_no_replacement(t)
	_keep_alive_tribute(t)
	_tier1_no_ordinary(t)
	_nothing_free(t)
	_keep_place(t)
	_keep_quarter(t)
	_keep_alive(t)
	_at_win(t)
	_starters_hear_two(t)
	_card_matches_night(t)
	_defs_built_once(t)


## A stub def of `cat`, keep or not, a StubWish runner.
static func _def(id: String, cat: StringName, keep := false, runner: GDScript = StubWish) -> WishDef:
	var d := WishDef.make(id, "Stub " + id, cat, 10, runner)
	d.keep = keep
	return d


static func _stubs() -> Array[WishDef]:
	return [_def("a", &"malice"), _def("b", &"devotion", true), _def("c", &"reunion"), _def("d", &"vengeance"),
		_def("e", &"salvation", true), _def("f", &"freedom"), _def("g", &"prosperity", true)]


static func _ids(defs: Array) -> Array:
	var out := []
	for d in defs:
		out.append(d.id)
	return out


static func _wish_ids(d: Descent) -> Array:
	var out := []
	for w in d.wishes:
		out.append(w.def.id)
	return out


static func _pick_stable(t) -> void:
	MissionWishes.register_for_test("warning", _stubs())
	var seed_a := Descent.seed_for(3, "warning")
	var one := MissionWishes.pick("warning", seed_a, PackedStringArray())
	var two := MissionWishes.pick("warning", seed_a, PackedStringArray())
	t.check(one.size() == 2 and _ids(one) == _ids(two), "the same seed and powers give the same two (%s)" % [_ids(one)])
	var fresh := false
	for n in range(4, 24):
		fresh = fresh or _ids(MissionWishes.pick("warning", Descent.seed_for(n, "warning"), PackedStringArray())) != _ids(one)
	t.check(fresh, "another night's seed gives a fresh pick")
	var s := Wishes._world()
	var night := Descent.new().setup(s.def, seed_a)
	night.hear(s.crowd, s.town)
	t.check(_wish_ids(night) == _ids(one), "the card's call and the night's agree (%s vs %s)" % [_wish_ids(night), _ids(one)])
	night.release()
	Wishes._done(s)
	MissionWishes.clear_test()


static func _pairs(t) -> void:
	MissionWishes.register_for_test("warning", _stubs())
	var bad := 0
	var small := 0
	for n in 200:
		var p := MissionWishes.pick("warning", n * 7919 + 13, PackedStringArray())
		if p.size() < 2:
			small += 1
		elif p[0].category == p[1].category or (p[0].keep and p[1].keep):
			bad += 1
	t.check(bad == 0 and small == 0, "over 200 seeds no pair shares a type or is two keep wishes (bad %d, short %d)" % [bad, small])
	var a := _def("x", &"malice")
	var b := _def("y", &"devotion")
	b.shadows = PackedStringArray(["x"])
	t.check(not MissionWishes.compatible(a, b) and not MissionWishes.compatible(b, a) and MissionWishes.compatible(a, _def("z", &"reunion")),
		"a def that lists the other in `shadows` is not compatible, either way round")
	MissionWishes.clear_test()


static func _routes_filter(t) -> void:
	var blight := _def("blight_only", &"malice")
	blight.routes = [PackedStringArray(["blight"])]
	var any := _def("any", &"devotion")
	MissionWishes.register_for_test("warning", [blight, any])
	var never := true
	var always := true
	for n in 40:
		var low := MissionWishes.ranked("warning", n, PackedStringArray(["smite", "ember"]))
		never = never and not low.has(blight)
		always = always and MissionWishes.ranked("warning", n, PackedStringArray(["doom", "blight"])).has(blight) \
			and MissionWishes.ranked("warning", n, PackedStringArray()).has(blight)
	t.check(never and always, "a [blight] route is never picked without Blight, always eligible with it, and for empty powers")
	t.check(_ids(MissionWishes.pick("warning", 5, PackedStringArray(["smite", "ember"]))) == ["any"],
		"the pick for powers it cannot reach holds only what they can")
	MissionWishes.clear_test()


## WR-11: with each of the six starter loadouts (GodTree.keys_for(type, 1)), every Tier 1 family's real pool gives exactly two compatible
## wishes on nights 1-50 (the routes filter never leaves a night short of a pair).
static func _starters_hear_two(t) -> void:
	MissionWishes.clear_test()
	for fam: String in MissionWishes.FAMILIES:
		for type: String in ["ruin", "death", "veil", "passage", "decree", "dominion"]:
			var keys := GodTree.keys_for(type, 1)
			var short := 0
			var clash := 0
			for n in range(1, 51):
				var p := MissionWishes.pick(fam, Descent.seed_for(n, fam), keys)
				if p.size() != 2:
					short += 1
				elif not MissionWishes.compatible(p[0], p[1]):
					clash += 1
			t.check(not keys.is_empty() and short == 0 and clash == 0,
				"%s with %s's starters (%s): two compatible wishes on nights 1-50 (short %d, clash %d)" % [fam, type, ",".join(keys), short, clash])


## C17 M1: the board card knows every power the mission allows, the night only the loadout; with the pool shuffled whole before the filter, whenever
## the loadout reaches every wish the card picked, the night's pick is the card's (families x six starter loadouts x nights 1-50).
static func _card_matches_night(t) -> void:
	MissionWishes.clear_test()
	for fam: String in MissionWishes.FAMILIES:
		var gone := 0
		var checked := 0
		for type: String in ["ruin", "death", "veil", "passage", "decree", "dominion"]:
			var keys := GodTree.keys_for(type, 1)
			for n in range(1, 51):
				var seed := Descent.seed_for(n, fam)
				var card := MissionWishes.pick(fam, seed, PowerBook.keys())
				var night := _ids(MissionWishes.pick(fam, seed, keys))
				var reach := true
				for d in card:
					reach = reach and WishBook.routable(d, keys)
				if reach:  # the loadout reaches the card's wishes: the night hears them too
					checked += 1
					if _ids(card) != night:
						gone += 1
		t.check(checked > 0 and gone == 0, "%s: a card whose wishes the starters reach is the night's pick (%d of %d differ)" % [fam, gone, checked])


## C17 M2 (identity half; test_wishes_prayers' two-doubter night proves the id compare): every family's defs are built once.
static func _defs_built_once(t) -> void:
	MissionWishes.clear_test()
	var a := MissionWishes.pool("first_prayers")
	var b := MissionWishes.pool("first_prayers")
	var same := true
	for i in a.size():
		same = same and a[i] == b[i]
	t.check(same and a.size() == 5, "every family's defs are built once: pool() hands back the same defs (identity)")


## choose() before the director's setup, bind() after it.
static func _bind_order(t) -> void:
	var s := Wishes._world()
	MissionWishes.register_for_test("warning", [_def("a", &"malice"), _def("c", &"reunion")])
	var rules: Rules = s.rules
	var dir := StubDirector.new()
	var night := Descent.new().setup(s.def, 11)
	night.reserve(rules, dir)  # the director's setup() has not run: nobody is appointed yet
	t.check(night.wishes.size() == 2 and night.wishes[0].wisher != null and dir.reserved.has(night.wishes[0].wisher)
		and dir.reserved.has(night.wishes[1].wisher), "choose() ran before the setup: both wishers are reserved on the director")
	t.check(night.wishes[0].bound_calls == 0 and not night.wishes[0].bound, "and nothing was bound yet")
	for p in Wish.lay(s.crowd, dir.reserved).slice(0, 3):
		dir.people.append(p)  # the director's setup() appoints three
	var before := dir.reserved.duplicate()
	night.attach(rules, dir)
	night.attach(rules, dir)
	t.check(night.wishes[0].bound_calls == 1 and night.wishes[0].saw_appointed == 3 and night.wishes[0].bound and night.wishes[1].bound,
		"bind() ran once, after the setup, and saw the director's appointed people")
	t.check(dir.reserved == before and dir.reserved_places.is_empty(), "bind() reserved nobody and no building")
	night.release()
	Wishes._done(s)
	MissionWishes.clear_test()


static func _bind_fallback(t) -> void:
	var s := Wishes._world()
	var absent := _def("a", &"malice", false, FailingWish)
	absent.absent = "the miller is not in town tonight"
	MissionWishes.register_for_test("warning", [absent, _def("b", &"devotion"), _def("c", &"reunion"), _def("d", &"vengeance")])
	var rules: Rules = s.rules
	var dir := StubDirector.new()
	var night := Descent.new().setup(s.def, 5)
	night.forced_mission_wishes = [absent, _def("b", &"devotion")]
	night.reserve(rules, dir)
	var first_wisher: Person = night.wishes[0].wisher
	for p in Wish.lay(s.crowd, dir.reserved).slice(0, 40):
		dir.people.append(p)
	night.attach(rules, dir)
	var ids := _wish_ids(night)
	t.check(ids.size() == 2 and ids[1] == "b" and ids[0] != "a" and ids[0] != "b", "the wish whose bind() failed is replaced by the next compatible one (%s)" % [ids])
	t.check(night.notes.has(Descent.FALLBACK_NOTE % "the miller is not in town tonight"), "the plate's note says so (%s)" % [night.notes])
	var repl: Wish = night.wishes[0]
	t.check(repl.wisher != null and not dir.people.has(repl.wisher) and repl.wisher != first_wisher and dir.reserved.has(repl.wisher),
		"the replacement's wisher is no director person, and is reserved")
	t.check(repl.source_id().ends_with(":" + repl.def.id), "and it has its own source id (%s)" % repl.source_id())
	night.release()
	Wishes._done(s)
	MissionWishes.clear_test()


## M1: a replacement for the first pick is checked against the second, and a fallback never forms a keep or same-type pair.
static func _fallback_compatible(t) -> void:
	var s := Wishes._world()
	var b := _def("b", &"devotion", true)
	MissionWishes.register_for_test("warning", [_def("a", &"malice", false, NoChooseWish), b, _def("r1", &"prosperity", true),
		_def("r2", &"reunion"), _def("r3", &"devotion")])
	var bad := 0
	for n in 12:
		var night := Descent.new().setup(s.def, n * 31 + 1)
		night.forced_mission_wishes = [MissionWishes.pool("warning")[0], b]
		night.hear(s.crowd, s.town)
		var ids := _wish_ids(night)
		if ids != ["r2", "b"]:
			bad += 1
		night.release()
	t.check(bad == 0, "the first pick's replacement is checked against the second: never a keep pair or the same type (bad %d of 12)" % bad)
	MissionWishes.clear_test()
	Wishes._done(s)


## L7: a bind() that fails with nothing left to replace it drops the wish; a replacement whose own bind() fails is passed over.
static func _bind_no_replacement(t) -> void:
	var s := Wishes._world()
	var rules: Rules = s.rules
	var bad := _def("a", &"malice", false, FailingWish)
	var ok := _def("b", &"devotion")
	for case in ["none_left", "replacement_fails", "second_replacement_holds"]:
		var pool: Array[WishDef] = [bad, ok]
		match case:
			"replacement_fails":
				pool.append(_def("c", &"reunion", false, FailingWish))
			"second_replacement_holds":
				pool.append(_def("c", &"reunion", false, FailingWish))
				pool.append(_def("d", &"freedom"))
		MissionWishes.register_for_test("warning", pool)
		var dir := StubDirector.new()
		var night := Descent.new().setup(s.def, 5)
		night.forced_mission_wishes = [bad, ok]
		night.reserve(rules, dir)
		night.attach(rules, dir)
		var ids := _wish_ids(night)
		var want := ["d", "b"] if case == "second_replacement_holds" else ["b"]
		t.check(ids == want and night.notes.size() >= 1, "bind: %s -> %s (notes %s)" % [case, ids, night.notes])
		for w in night.wishes:
			t.check((w as MissionWish).bound, "bind: %s: every heard wish is bound (%s)" % [case, w.def.id])
		night.release()
		MissionWishes.clear_test()
	Wishes._done(s)


## M2: the real TributeDirector's collectors() are Quarries; the keep wish reads their people.
static func _keep_alive_tribute(t) -> void:
	var s := ClarityKit.world(TierBook.board("tax_collector"), TributeDirector.new())
	var d: TributeDirector = s.d
	var w := _bound(s, "alive", KeepAliveWish, {"group": "collectors"}, d, true)
	var want: Array[Person] = []
	for q in d.collectors():
		want.append(q.target)
	t.check(not want.is_empty() and w != null and w.group.size() == want.size() and w.group == want,
		"keep_alive binds the real TributeDirector's collectors (their Quarry targets, %d)" % want.size())
	if w != null:
		w.step(s.rules, DT)
		t.check(w.held() == true and w.check(s.rules) == Objective.Status.PENDING, "and holds while they live")
		s.crowd._field.enemy_killed.emit(want[0], &"doom")
		t.check(w.check(s.rules) == Objective.Status.FAILED, "a collector's death fails it")
		w.release()
	ClarityKit.done(s)


static func _tier1_no_ordinary(t) -> void:
	var s := Wishes._world()
	var real_id: String = s.def.id
	s.def.id = "tier1_hunt"  # a Tier 1 night of no family (the Hunt's: WR-Q1): it keeps the ten whichever family is switched on
	var old := Descent.new().setup(s.def, 21)
	old.hear(s.crowd, s.town)
	var expected := WishBook.take(WishBook.shuffled(WishBook.pool_for(1), _seeded(21)), TierBook.wishes(1), s.def.mission_tags,
		s.crowd, s.town, _seeded(21), PackedStringArray())
	var pins1 := {1: ["bailiff", "neighbours"], 2: ["family", "brother"], 3: ["family", "watchtower"]}  # Warning (Tier 1), recorded before WR-4
	for n in [1, 2, 3]:
		var one := Descent.new().setup(s.def, n)
		one.hear(s.crowd, s.town)
		t.check(_wish_ids(one) == pins1[n], "a Tier 1 night of no family hears the ten as it did, seed %d (%s)" % [n, _wish_ids(one)])
		one.release()
	t.check(_wish_ids(old) == Wishes._ids(expected) and not old.wishes.is_empty(),
		"a Tier 1 night of no family hears exactly the ten it always did (%s)" % [_wish_ids(old)])
	t.check(WishBook.pool_for(1, "tier1_hunt").size() == WishBook.pool_for(1).size() and not MissionWishes.has("tier1_hunt"),
		"a Tier 1 night of no family hears the ten")
	s.def.id = real_id
	old.release()
	MissionWishes.register_for_test("warning", _stubs())
	var mine := Descent.new().setup(s.def, 21)
	mine.hear(s.crowd, s.town)
	var pool_ids := []
	for d in WishBook.pool():
		pool_ids.append(d.id)
	var none := true
	for id in _wish_ids(mine):
		none = none and not pool_ids.has(id)
	t.check(none and _wish_ids(mine).size() == 2 and WishBook.pool_for(1, "warning").size() == WishBook.pool_for(1, "other").size(),
		"a family night hears nothing from pool() (Shared Wish Pool SP-1: pool_for() is a plain helper now, no family lock inside it; SP-3 moves the night off it) (%s)" % [_wish_ids(mine)])
	mine.release()
	var pinned := {1: ["bully", "brother"], 2: ["sign", "neighbours"], 3: ["child", "brother"]}  # Bell-Ringers (Tier 2), recorded before WR-4
	for n in [1, 2, 3]:
		var d2 := Descent.new().setup(TierBook.board("bell_ringers"), n)
		d2.hear(s.crowd, s.town)
		var want := WishBook.take(WishBook.shuffled(WishBook.pool_for(d2.tier), _seeded(n)), TierBook.wishes(d2.tier),
			d2.def.mission_tags, s.crowd, s.town, _seeded(n), PackedStringArray())
		t.check(d2.tier >= 2 and _wish_ids(d2) == Wishes._ids(want) and _wish_ids(d2) == pinned[n], "a Tier %d night hears what it did, seed %d (%s)" % [d2.tier, n, _wish_ids(d2)])
		d2.release()
	MissionWishes.clear_test()
	Wishes._done(s)


static func _seeded(n: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = n
	return r


## R5: a night never hears a wish already done at the draw. Every shared runner starts open.
static func _nothing_free(t) -> void:
	var s := Wishes._world()
	var dir := StubDirector.new()
	dir.spot = Vector2.ZERO
	var kinds := {}
	kinds["keep_place"] = _bound(s, "keep_place", KeepPlaceWish, {"place": "temple"}, dir)
	kinds["keep_quarter"] = _bound(s, "keep_quarter", KeepQuarterWish, {"at": Vector2(3, 3)}, dir)
	kinds["keep_alive"] = _bound(s, "keep_alive", KeepAliveWish, {"group": "hunters", "after_win": true}, dir, true)
	kinds["at_win"] = _bound(s, "at_win", AtWinWish, {"rule": "no_toll"}, dir)
	var rules: Rules = s.rules
	for k: String in kinds:
		var w: Wish = kinds[k]
		if w == null:
			t.check(false, "%s could not be heard" % k)
			continue
		w.step(rules, DT)
		t.check(w.check(rules) == Objective.Status.PENDING, "%s is open at the draw, not free" % k)
		w.release()
	Wishes._done(s)


## A wish of `runner` with `params`, chosen and bound on `dir` in the world; null when either fails.
static func _bound(s: Dictionary, id: String, runner: GDScript, params: Dictionary, dir: MissionDirector, keep := false, seed_n := 4) -> MissionWish:
	var d := WishDef.make(id, id, &"salvation", 10, runner, params)
	d.keep = keep
	var w := d.instance() as MissionWish
	w.heard_as(7, "warning")
	if not w.choose(s.crowd, s.town, _seeded(seed_n), []):
		return null
	if dir is StubDirector and (dir as StubDirector).people.is_empty():
		for p in Wish.lay(s.crowd, [w.wisher]).slice(0, 2):
			(dir as StubDirector).people.append(p)
	if not w.bind(dir):
		return null
	return w


static func _keep_place(t) -> void:
	var s := Wishes._world()
	var rules: Rules = s.rules
	var dir := StubDirector.new()
	var temple := _bound(s, "temple", KeepPlaceWish, {"place": "temple"}, dir, true)
	t.check(temple != null and temple.target != null and temple.target.role == &"temple" and temple.held(),
		"bind() resolves the temple; held while it stands whole")
	temple.step(rules, DT)
	t.check(temple.check(rules) == Objective.Status.PENDING and temple.held(), "safe: still open and held")
	temple.target.hp -= 1.0
	t.check(temple.check(rules) == Objective.Status.FAILED and not temple.held(), "a blow on it fails the wish")
	temple.release()
	# a house: fire, blight, a fall
	var houses := _houses(s)
	for i in 3:
		var how: String = ["fire", "blight", "fall"][i]
		var house: Structure = houses[i * 7]
		var d := StubDirector.new()
		d.spot = house.center()
		var w := _bound(s, "shelter", KeepPlaceWish, {"place": "shelter"}, d, true)
		t.check(w != null and w.target != null and w.target.center().distance_to(house.center()) < 0.01 and w.held(), "%s: the shelter is the nearest house" % how)
		match how:
			"fire":
				s.crowd.fires.ignite(w.target, 0.5)
			"blight":
				s.env.structure_blighted.emit(w.target)
			"fall":
				w.target.destroyed = true
		t.check(w.check(rules) == Objective.Status.FAILED and not w.held(), "%s fails a keep wish on a house" % how)
		w.release()
	# an unreachable place is not given
	var none := _bound(s, "granary", KeepPlaceWish, {"place": "granary"}, StubDirector.new(), true)
	t.check(none == null, "a place the director cannot give is a failed bind (granary: no granaries())")
	Wishes._done(s)


static func _houses(s: Dictionary) -> Array[Structure]:
	var out: Array[Structure] = []
	for st: Structure in s.town._built:
		if RuinWish.fits(st, "house"):
			out.append(st)
	return out


static func _house(s: Dictionary) -> Structure:
	return _houses(s)[0]


static func _keep_quarter(t) -> void:
	var s := Wishes._world()
	var rules: Rules = s.rules
	var crowd: Crowd = s.crowd
	var at := Vector2(20.0, 20.0)
	for who in ["lay", "outside", "soldier", "building", "safe"]:
		var dir := StubDirector.new()
		var w := _bound(s, "quiet", KeepQuarterWish, {"at": at}, dir, true)
		var lay: Person = null
		for p in Wish.lay(crowd, [w.wisher]):
			lay = p
			break
		match who:
			"lay":
				lay.ground_pos = at + Vector2(1, 0)
				crowd._field.enemy_killed.emit(lay, &"smite")
			"outside":
				lay.ground_pos = at + Vector2(KeepQuarterWish.QUARTER_R + 3.0, 0)
				crowd._field.enemy_killed.emit(lay, &"smite")
			"soldier":
				var sol: Person = crowd.soldiers[0]
				sol.ground_pos = at
				crowd._field.enemy_killed.emit(sol, &"smite")
			"building":
				var house := _house(s)
				w.centre = house.center()
				house.hp -= 5.0
				w.step(rules, 1.0)
				house.hp = house.max_hp
		var failed := w.check(rules) == Objective.Status.FAILED
		t.check(failed == (who in ["lay", "building"]) and w.held() == not failed,
			"quarter: %s -> %s" % [who, "failed" if failed else "held"])
		w.release()
	Wishes._done(s)


static func _keep_alive(t) -> void:
	var s := Wishes._world()
	var rules: Rules = s.rules
	var crowd: Crowd = s.crowd
	for how in ["safe", "death", "outside", "freed", "after_win"]:
		var dir := StubDirector.new()
		var group: Array[Person] = []
		for p in Wish.lay(crowd, []).slice(0, 3):
			group.append(p)
		dir.people = group
		var w := _bound(s, "alive", KeepAliveWish, {"group": "hunters", "after_win": how == "after_win"}, dir, true)
		w.step(rules, DT)
		match how:
			"death":
				crowd._field.enemy_killed.emit(group[1], &"smite")
			"outside":
				group[0].ground_pos = Vector2(500.0, 500.0)
			"freed":
				var gone := Node.new()
				w._ids.append(gone.get_instance_id())
				gone.free()
		w.step(rules, DT)
		var failed := w.check(rules) == Objective.Status.FAILED
		var want_held: bool = how in ["safe", "outside", "freed"]
		t.check(failed == (how == "death") and w.held() == want_held, "alive: %s -> %s, held %s" % [how, "failed" if failed else "open", w.held()])
		if how == "after_win":
			rules.main_done = true
			w.step(rules, DT)
			t.check(w.held() and w.check(rules) == Objective.Status.PENDING, "alive after the win: open before, held after the main objective")
			rules.main_done = false
		w.release()
	Wishes._done(s)


static func _at_win(t) -> void:
	var s := Wishes._world()
	var rules: Rules = s.rules
	var crowd: Crowd = s.crowd
	# no_toll: a night without a Lantern never tolls
	var w := _bound(s, "nt", AtWinWish, {"rule": "no_toll"}, StubDirector.new())
	w.step(rules, DT)
	t.check(w.check(rules) == Objective.Status.PENDING, "at-win: open until the win")
	rules.main_won.emit()
	t.check(w.check(rules) == Objective.Status.DONE, "no_toll: granted at main_won with no toll (a null lantern never tolls)")
	w.release()
	# a toll before the win fails at once
	rules.lantern = LanternWatch.new()
	var f := _bound(s, "nt2", AtWinWish, {"rule": "no_toll"}, StubDirector.new())
	f.step(rules, DT)
	t.check(f.check(rules) == Objective.Status.PENDING, "no toll yet: open")
	rules.lantern.tolled = true
	f.step(rules, DT)
	t.check(f.check(rules) == Objective.Status.FAILED, "no_toll: failed the moment the bell tolls, before the win")
	f.release()
	rules.lantern = null
	# unseen: the alarm only rises
	var u := _bound(s, "un", AtWinWish, {"rule": "unseen"}, StubDirector.new())
	u.step(rules, DT)
	crowd.alarms.stage = AlarmManager.Stage.LOCAL_EMERGENCY
	u.step(rules, DT)
	t.check(u.check(rules) == Objective.Status.FAILED, "unseen: failed when the alarm reaches Local Emergency")
	u.release()
	var kept := _bound(s, "un2", AtWinWish, {"rule": "unseen"}, StubDirector.new())
	crowd.alarms.stage = AlarmManager.Stage.NORMAL
	kept.step(rules, DT)
	rules.main_won.emit()
	t.check(kept.check(rules) == Objective.Status.DONE, "unseen: granted at the win with the mark kept")
	kept.release()
	# no_pursuer: judged at the win alone
	for pursued in [true, false]:
		var dir := StubDirector.new()
		var p := _bound(s, "np", AtWinWish, {"rule": "no_pursuer"}, dir)
		rules.director = dir
		dir.pursuer = pursued
		p.step(rules, DT)
		dir.pursuer = true
		p.step(rules, DT)
		t.check(p.check(rules) == Objective.Status.PENDING, "no_pursuer: a pursuit before the win breaks nothing")
		dir.pursuer = pursued
		rules.main_won.emit()
		t.check(p.check(rules) == (Objective.Status.FAILED if pursued else Objective.Status.DONE),
			"no_pursuer: %s at the win -> %s" % ["pursued" if pursued else "free", "failed" if pursued else "granted"])
		p.release()
	Wishes._done(s)
