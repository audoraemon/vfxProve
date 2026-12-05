extends RefCounted
## Civilization Traits step 2, Task 1: the 18 trait wishes' defs, the draw order, the fallback and the late ordinary wish. Each trait
## wish's own act is a later task's; here the groundwork: the pool (WishBook.trait_pool()), the pick (trait_pick(), the card's and
## the night's), draw_trait() and take(), and Descent.hear() / hear_traits() / notes, with the ordinary draw left as it was.

const Kit := preload("res://tests/test_tier2_groundwork.gd")
const LOADOUT := ["heaven", "tsunami", "cinder", "nova"]
## WishBook.pool()'s ids, in its order, as they were before the trait wishes.
const TODAY := ["moneylender", "watchtower", "tax_collector", "informer", "child", "brother", "sign", "family", "bailiff", "neighbours",
	"bully", "pressed", "barn", "sergeant", "heretic", "family_out", "zealot", "priest"]
## The tier of each night the goldens were drawn on, and the ids today's draw (recorded before the draw became take()) heard for seeds
## 0-19: "a,b|c,d|...", one pair or triple per seed (ruling R8).
const NIGHTS := {"warning": 1, "bell_ringers": 2, "prisoner": 3, "sermon": 4, "long_night": 5}
const GOLDEN := {
	"warning": "family,sign|informer,brother|watchtower,informer|informer,family|watchtower,bailiff|neighbours,sign|informer,neighbours|family,sign|neighbours,moneylender|sign,family|family,brother|family,neighbours|brother,informer|informer,bailiff|tax_collector,informer|moneylender,bailiff|neighbours,brother|watchtower,sign|watchtower,bailiff|bailiff,sign",
	"bell_ringers": "moneylender,sign|bailiff,sign|watchtower,sign|neighbours,moneylender|family,bully|informer,family|watchtower,family|neighbours,sign|family,watchtower|watchtower,neighbours|watchtower,bully|sign,bailiff|child,bully|sign,family|moneylender,bailiff|bully,pressed|informer,bailiff|bailiff,watchtower|watchtower,informer|family,tax_collector",
	"prisoner": "sign,tax_collector,watchtower|sign,tax_collector,bailiff|pressed,moneylender,bully|sign,barn,informer|bailiff,informer,pressed|tax_collector,child,bailiff|family,watchtower,barn|informer,moneylender,pressed|neighbours,bailiff,bully|informer,watchtower,sergeant|sergeant,family,tax_collector|child,bailiff,tax_collector|bully,tax_collector,moneylender|brother,informer,family|neighbours,moneylender,informer|informer,bailiff,barn|neighbours,tax_collector,bailiff|sergeant,tax_collector,family|moneylender,tax_collector,pressed|neighbours,barn,informer",
	"sermon": "sergeant,child,family_out|sign,barn,child|sign,heretic,tax_collector|moneylender,family_out,sign|watchtower,moneylender,tax_collector|bully,family_out,pressed|child,pressed,barn|heretic,brother,neighbours|barn,family_out,watchtower|bully,informer,sergeant|moneylender,pressed,informer|neighbours,sergeant,moneylender|sergeant,pressed,sign|bully,neighbours,moneylender|child,heretic,tax_collector|bully,neighbours,sergeant|child,family,informer|bully,family,heretic|sign,sergeant,family_out|tax_collector,watchtower,bailiff",
	"long_night": "family,sergeant,pressed|heretic,family_out,barn|priest,family,family_out|watchtower,sign,family|heretic,moneylender,family|informer,moneylender,watchtower|moneylender,sergeant,tax_collector|priest,family,child|zealot,neighbours,bully|brother,family,tax_collector|barn,bailiff,informer|tax_collector,child,watchtower|neighbours,bailiff,child|bailiff,zealot,sergeant|tax_collector,family,brother|priest,bailiff,neighbours|priest,moneylender,sergeant|bully,moneylender,pressed|neighbours,heretic,bailiff|priest,sign,family"
}


## A wish whose town never gives it targets.
class NoTargets extends Wish:
	func choose(_crowd: Crowd, _town: Town, _rng: RandomNumberGenerator, _taken: Array) -> bool:
		return false


## A Curfew that says it is not in town (CurfewTrait.heard() is false).
class AbsentCurfew extends CurfewTrait:
	func heard() -> bool:
		return false


static func run(t) -> void:
	_pool(t)
	_golden(t)
	_unchanged(t)
	_take(t)
	_pick(t)
	_fallback(t)
	_unheard(t)
	_fallback_night(t)
	_shadow(t)
	_stable(t)
	await _count(t)
	await _long_night(t)
	await _two_traits(t)
	_capital(t)


static func _ids(defs: Array) -> Array:
	var out := []
	for d in defs:
		out.append(d.id if d is WishDef else d.def.id)
	return out


static func _release(wishes: Array) -> void:
	for w in wishes:
		w.release()


static func _def(id: String) -> WishDef:
	for tr in TraitBook.pool():
		for d in WishBook.trait_pool(tr.id):
			if d.id == id:
				return d
	return null


static func _no(absent := "the test's man is not in town tonight") -> WishDef:
	var d := WishDef.make("no_targets", "Nobody", &"devotion", 5, NoTargets).for_trait("test_trait", absent)
	return d


static func _sign(id: String) -> WishDef:
	return WishDef.make(id, id, &"devotion", 5, SignWish).for_trait("test_trait", id)


static func _options(list: Array) -> Array[WishDef]:
	var out: Array[WishDef] = []
	out.assign(list)
	return out


static func _trait_def(id: String) -> TraitDef:
	return TraitBook.by_id(id)


## A Descent of `board` (a TierBook id) carrying the traits `ids` (real defs) on `seed`, with `forced` as trait id -> options.
static func _descent(board: String, seed: int, ids: Array, forced := {}) -> Descent:
	var d := Descent.new().setup(TierBook.board(board), seed)
	var defs: Array[TraitDef] = []
	for id in ids:
		defs.append(TraitBook.by_id(id))
	d.set_traits(defs)
	d.forced_trait_wishes = forced
	return d


static func _pool(t) -> void:
	var seen := {}
	var ids := []
	var cats := {}
	var by_trait := {}
	for tr in TraitBook.pool():
		var three := WishBook.trait_pool(tr.id)
		t.check(three.size() == 3, "%s has three wishes (%d)" % [tr.id, three.size()])
		var own := {}
		for d in three:
			t.check(not seen.has(d.id) and not TODAY.has(d.id), "%s is a new id" % d.id)
			seen[d.id] = true
			ids.append(d.id)
			own[d.category] = true
			cats[d.category] = int(cats.get(d.category, 0)) + 1
			t.check(d.trait_id == tr.id and d.min_tier == 3 and not ("needs" in d) and d.category in WishDef.CATEGORIES and d.runner != null
				and d.how != "" and d.absent != "" and d.text != "", "%s: trait, tier 3, no needs, a category, words" % d.id)
		t.check(own.size() == 3, "%s: three categories (%d)" % [tr.id, own.size()])
		by_trait[tr.id] = _ids(three)
	t.check(ids.size() == 18, "eighteen trait wishes (%d)" % ids.size())
	t.check(int(cats.get(&"malice", 0)) == 3 and int(cats.get(&"vengeance", 0)) == 3, "malice and vengeance three each (%s)" % [cats])
	for c in [&"salvation", &"prosperity", &"freedom", &"ambition", &"reunion", &"devotion"]:
		t.check(int(cats.get(c, 0)) == 2, "%s two (%s)" % [c, cats.get(c, 0)])
	t.check(WishBook.trait_pool("nothing").is_empty(), "an unknown trait has no wishes")
	t.check(by_trait["curfew"] == ["curfew_breaker", "curfew_window", "curfew_captain"], "the table's order (%s)" % [by_trait["curfew"]])
	var rewards := {"festival_ruin": 15, "festival_master": 10, "festival_lovers": 15, "curfew_breaker": 15, "curfew_window": 5,
		"curfew_captain": 15, "religious_listeners": 15, "religious_preacher": 10, "religious_accused": 15, "storm_bailiff": 15,
		"storm_husband": 15, "storm_steward": 15, "wind_row": 15, "wind_blamed": 15, "wind_warden": 10, "bell_scaffold": 15,
		"bell_workers": 10, "bell_metal": 15}
	for id in rewards:
		t.check(_def(id).reward == rewards[id], "%s pays %d" % [id, rewards[id]])
	t.check(_ids(WishBook.pool()) == TODAY, "the ordinary pool is today's eighteen, in order")
	t.check(_ids(WishBook.pool_for(5)) == TODAY and _ids(WishBook.pool_for(3)).size() == 14, "no trait wish in pool_for()")
	t.check(WishBook.TRAIT_SALT == 0x5A17 and Descent.trait_seed(7, "curfew") == (7 ^ 0x5A17 ^ hash("curfew")), "the trait seed")


## Today's ordinary draw, recorded before WishBook.draw() became take(shuffled()) (ruling R8).
static func _golden(t) -> void:
	MissionWishes.register_for_test("warning", [])  # (WR-5) the Warning hears its own five: these checks pin the ten
	for id in NIGHTS:
		var def := TierBook.board(id)
		var s := Kit.world(def, MissionDirector.new())
		var rows: PackedStringArray = String(GOLDEN[id]).split("|")
		var same := 0
		for n in 20:
			var d := Descent.new().setup(def, Descent.seed_for(n, id))
			d.hear(s.crowd, s.town)
			var got := ",".join(PackedStringArray(_ids(d.wishes)))
			if got == rows[n]:
				same += 1
			else:
				printerr("golden %s seed %d: %s expected %s" % [id, n, got, rows[n]])
			_release(d.wishes)
		t.check(same == 20 and def.tier == int(NIGHTS[id]), "%s (tier %d): today's twenty nights are heard again (%d)" % [id, def.tier, same])
		Kit.done(s)
	MissionWishes.clear_test()


static func _unchanged(t) -> void:
	MissionWishes.register_for_test("warning", [])  # (WR-5) the Warning hears its own five: these checks pin the ten
	for tier in [1, 2, 3, 4, 5]:
		var id: String = ["warning", "bell_ringers", "prisoner", "sermon", "long_night"][tier - 1]
		var def := TierBook.board(id)
		var s := Kit.world(def, MissionDirector.new())
		var same := 0
		var count := 200 if tier == 5 else 40
		for n in count:
			var seed := n
			var d := Descent.new().setup(def, seed)
			d.hear(s.crowd, s.town)
			d.hear_traits(s.crowd, s.town)  # (no traits: nothing more is heard)
			var r := RandomNumberGenerator.new()
			r.seed = seed
			var b := WishBook.draw(WishBook.pool_for(tier), TierBook.wishes(tier), def.mission_tags, s.crowd, s.town, r)
			if _ids(d.wishes) == _ids(b) and d.notes.is_empty():
				same += 1
			_release(d.wishes)
			_release(b)
		t.check(same == count, "Tier %d: a night with no traits hears what the draw gives (%d of %d)" % [tier, same, count])
		Kit.done(s)
	MissionWishes.clear_test()


static func _take(t) -> void:
	var def := TierBook.board("sermon")
	var s := Kit.world(def, MissionDirector.new())
	var same := 0
	var left_ok := 0
	for n in 50:
		var a := RandomNumberGenerator.new()
		a.seed = n
		var b := RandomNumberGenerator.new()
		b.seed = n
		var pool := WishBook.pool_for(4)
		var x := WishBook.draw(pool, 3, def.mission_tags, s.crowd, s.town, a)
		var order := WishBook.shuffled(pool, b)
		var before := order.duplicate()
		var y := WishBook.take(order, 3, def.mission_tags, s.crowd, s.town, b)
		if _ids(x) == _ids(y):
			same += 1
		# What it tried is gone; what it left is in its order. A def not tried (a clash) stays where it was.
		var tried := true
		var rest := before.duplicate()
		for d in before:
			if order.has(d):
				continue
			rest.erase(d)
		tried = _ids(rest) == _ids(order)
		for w in y:
			tried = tried and not order.has(w.def)
		if tried and order.size() < before.size():
			left_ok += 1
		_release(x)
		_release(y)
	t.check(same == 50, "take(shuffled()) is draw() for seeds 0-49 (%d)" % same)
	t.check(left_ok == 50, "take() removes what it tried and keeps the rest in order (%d)" % left_ok)
	# A skipped id stays in the order.
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var order := WishBook.shuffled(WishBook.pool_for(4), r)
	var first: String = order[0].id
	var got := WishBook.take(order, 1, def.mission_tags, s.crowd, s.town, r, PackedStringArray(), [], PackedStringArray([first]))
	t.check(order.any(func(d: WishDef) -> bool: return d.id == first) and (got.is_empty() or got[0].def.id != first),
		"take() leaves a skipped id in the order and does not hear it")
	_release(got)
	Kit.done(s)


static func _pick(t) -> void:
	var same := true
	var seen := {}
	for n in 300:
		var a := WishBook.trait_pick("curfew", n, PackedStringArray())
		same = same and (n >= 50 or a == null or WishBook.trait_pick("curfew", n, PackedStringArray()).id == a.id)
		for tr in TraitBook.pool():
			seen[WishBook.trait_pick(tr.id, n, PackedStringArray()).id] = true
	t.check(same, "trait_pick() is equal on two calls")
	t.check(seen.size() == 18, "each of the 18 is picked at least once over 300 seeds (%d)" % seen.size())
	var tags := PackedStringArray(["burns_temple"])
	t.check(not _ids(WishBook.trait_options("religious_night", tags)).has("religious_accused")
		and WishBook.trait_options("religious_night", tags).size() == 2, "a tag leaves its clashing wish out")
	t.check(WishBook.trait_options("nothing", tags).is_empty() and WishBook.trait_pick("nothing", 1, tags) == null, "an unknown id: no options, no pick")
	t.check(WishBook.trait_pick("nothing", 1, tags) == null, "no pick for no options")


static func _fallback(t) -> void:
	var s := Kit.world(TierBook.board("prisoner"), MissionDirector.new())
	var tr := CivTrait.new()
	var no := _no()
	var a := _sign("a")
	var b := _sign("b")
	var r := RandomNumberGenerator.new()
	r.seed = 1
	var taken := []
	var w := WishBook.draw_trait(_options([no, a, b]), 0, tr, s.crowd, s.town, r, taken)
	t.check(w != null and w.def == a and w.from_trait == tr, "draw_trait() goes on to the next option that fits")
	t.check(w != null and taken == [w.wisher], "and takes only its wisher")
	var w2 := WishBook.draw_trait(_options([a, no, b]), 2, tr, s.crowd, s.town, r, [])
	t.check(w2 != null and w2.def == b, "first = 2 starts at the third option")
	var held := []
	var w3 := WishBook.draw_trait(_options([no, no, no]), 0, tr, s.crowd, s.town, r, held)
	t.check(w3 == null and held.is_empty(), "no option fits: null, nobody taken")
	var w4 := WishBook.draw_trait(_options([a]), 0, tr, s.crowd, s.town, r, [], PackedStringArray())
	t.check(w4 != null, "a def with no shadows is heard whatever is heard beside it")
	var shadowed := _sign("shadowed")
	shadowed.shadows = PackedStringArray(["bully"])
	var w5 := WishBook.draw_trait(_options([shadowed, b]), 0, tr, s.crowd, s.town, r, [], PackedStringArray(["bully"]))
	t.check(w5 != null and w5.def == b, "a wish whose ordinary twin is heard is passed over (R3)")
	for x in [w, w2, w4, w5]:
		if x != null:
			x.release()
	Kit.done(s)


static func _unheard(t) -> void:
	var def := TierBook.board("prisoner")
	var s := Kit.world(def, MissionDirector.new())
	var test_def := TraitDef.make("test_trait", "Test", &"crowd", CivTrait, "gain", "cost")
	var same := 0
	var kept := 0
	for n in 10:
		var seed := Descent.seed_for(n, "prisoner")
		var plain := Descent.new().setup(def, seed)
		plain.hear(s.crowd, s.town)
		var ids := _ids(plain.wishes)
		_release(plain.wishes)
		var d := Descent.new().setup(def, seed)
		d.set_traits([test_def] as Array[TraitDef])
		d.hear(s.crowd, s.town)
		d.hear_traits(s.crowd, s.town)
		if _ids(d.wishes) == ids and d.notes.is_empty():
			same += 1
		_release(d.wishes)
		# A trait that is not in town (Religious Night with no cleric): no wish of its, three ordinary, and the night says so (R11).
		var e := Descent.new().setup(def, seed)
		var absent := AbsentCurfew.new()
		absent.def = TraitBook.by_id("curfew")
		e.traits = [absent] as Array[CivTrait]
		e.hear(s.crowd, s.town)
		e.hear_traits(s.crowd, s.town)
		if e.wishes.size() == 3 and e.notes == PackedStringArray(["Curfew: another prayer is heard"]) \
				and e.wishes.all(func(w: Wish) -> bool: return w.def.trait_id == ""):
			kept += 1
		_release(e.wishes)
	t.check(same == 10, "a trait with no wishes: the night is the no-trait night's, the late draw continuing the order (%d)" % same)
	t.check(kept == 10, "a trait not in town: no wish, three ordinary, a note (%d)" % kept)
	Kit.done(s)


static func _fallback_night(t) -> void:
	var def := TierBook.board("prisoner")
	var s := Kit.world(def, MissionDirector.new())
	var words := "the test's man is not in town tonight"
	var d := _descent("prisoner", Descent.seed_for(0, "prisoner"), ["curfew"], {"curfew": _options([_no(words), _def("curfew_captain")])})
	d.hear(s.crowd, s.town)
	d.hear_traits(s.crowd, s.town)
	var heard := d.wishes.filter(func(w: Wish) -> bool: return w.def.id == "curfew_captain")
	t.check(heard.size() == 1 and d.wishes.size() == 3 and d.notes == PackedStringArray([words + ": another prayer is heard"]),
		"the first pick fails: the captain is heard and the night says why (%s, %s)" % [_ids(d.wishes), d.notes])
	t.check(d.wishes.size() == 3 and d.wishes[2].def.id == "curfew_captain", "the trait's wish sits after the ordinary ones")
	_release(d.wishes)
	var e := _descent("prisoner", Descent.seed_for(0, "prisoner"), ["curfew"], {"curfew": _options([_no(words), _no(words)])})
	e.hear(s.crowd, s.town)
	e.hear_traits(s.crowd, s.town)
	t.check(e.wishes.size() == 3 and e.notes.size() == 1 and e.wishes.all(func(w: Wish) -> bool: return w.def.trait_id == ""),
		"no option fits: three ordinary wishes, one note (%s)" % [_ids(e.wishes)])
	_release(e.wishes)
	Kit.done(s)


static func _shadow(t) -> void:
	var def := TierBook.board("sermon")
	var s := Kit.world(def, MissionDirector.new())
	var pressed := 0
	var trait_heard := 0
	var plain_pressed := 0
	for n in 50:
		var d := _descent("sermon", n, ["curfew"], {"curfew": _options([_def("curfew_breaker")])})
		d.hear(s.crowd, s.town)
		d.hear_traits(s.crowd, s.town)
		for w in d.wishes:
			if w.def.id == "pressed":
				pressed += 1
			if w.def.id == "curfew_breaker":
				trait_heard += 1
		_release(d.wishes)
		var p := Descent.new().setup(def, n)
		p.hear(s.crowd, s.town)
		if _ids(p.wishes).has("pressed"):
			plain_pressed += 1
		_release(p.wishes)
	t.check(pressed == 0, "'Free the curfew-breaker' is never heard beside 'Free the pressed man' (%d)" % pressed)
	t.check(plain_pressed > 0, "the same seeds with no trait hear 'pressed' (%d)" % plain_pressed)
	t.check(trait_heard > 0, "and the breaker is heard in some of them (%d)" % trait_heard)
	Kit.done(s)


static func _index(crowd: Crowd, p: Person) -> int:
	var all := crowd.citizens + crowd.soldiers
	return all.find(p)


static func _stable(t) -> void:
	var differs := false
	for id in ["prisoner", "bishop", "exodus"]:
		var def := TierBook.board(id)
		var s := Kit.world(def, MissionDirector.new())
		var firsts := {}
		for n in 5:
			var seed := Descent.seed_for(n, id)
			var runs := []
			for k in 2:
				var d := _descent(id, seed, ["curfew"])
				d.hear(s.crowd, s.town)
				d.hear_traits(s.crowd, s.town)
				var row := []
				for w in d.wishes:
					row.append([w.def.id, w.people().map(func(p: Person) -> int: return _index(s.crowd, p))])
				runs.append(row)
				if k == 0:
					firsts[d.first_picks()[0].id] = true
				_release(d.wishes)
			t.check(runs[0] == runs[1], "%s night %d: a restart hears the same wishes and people (%s)" % [id, n, runs[0]])
		if firsts.size() > 1:
			differs = true
	t.check(differs, "the trait's first pick changes from night to night")


static func _start(t, id: String, defs: Array[TraitDef], forced := {}) -> Mission:
	City.use(&"aldermere")
	var m: Mission = load("res://scenes/mission.tscn").instantiate()
	m.autostart = false
	m.mission_id = id
	m.board = true
	m.wish_seed = Descent.seed_for(0, id)
	m.traits_mode = "none"
	m.forced_trait_defs = defs
	m.forced_trait_wishes = forced
	t.root.add_child(m)
	if not m.is_prewarmed:
		await m.prewarmed
	m.start(PackedStringArray(LOADOUT), 7)
	return m


static func _free(t, m: Mission) -> void:
	m.queue_free()
	await t.process_frame


static func _defs(ids: Array) -> Array[TraitDef]:
	var out: Array[TraitDef] = []
	for id in ids:
		out.append(TraitBook.by_id(id))
	return out


static func _count(t) -> void:
	var m := await _start(t, "prisoner", _defs(["curfew"]), {"curfew": _options([_def("curfew_captain")])})
	var d: Descent = m._descent
	t.check(d.wishes.size() == 3 and d.wishes[2].def.trait_id == "curfew" and d.notes.is_empty(),
		"Tier 3: three wishes, the last the trait's (%s, %s)" % [_ids(d.wishes), d.notes])
	var kept := true
	for w in d.wishes:
		for p in w.people():
			kept = kept and m._director.reserved.has(p)
	t.check(kept, "every wish's people are reserved on the director")
	await _free(t, m)
	var b := await _start(t, "bishop", _defs(["curfew", "thunderstorm"]),
		{"curfew": _options([_def("curfew_captain")]), "thunderstorm": _options([_def("storm_steward")])})
	var e: Descent = b._descent
	t.check(e.wishes.size() == 3 and e.wishes[1].def.trait_id == "curfew" and e.wishes[2].def.trait_id == "thunderstorm" and e.notes.is_empty(),
		"Tier 4: three wishes, the last two the traits', in trait order (%s, %s)" % [_ids(e.wishes), e.notes])
	var also := true
	for w in e.wishes:
		for p in w.people():
			also = also and b._director.reserved.has(p)
	t.check(also, "Tier 4: every wish's people are reserved")
	await _free(t, b)


static func _long_night(t) -> void:
	var m := await _start(t, "long_night", _defs(["thunderstorm"]), {"thunderstorm": _options([_def("storm_steward")])})
	var d: Descent = m._descent
	var before: Array = d.wishes.duplicate()
	var steward := d.wishes.filter(func(w: Wish) -> bool: return w.def.id == "storm_steward")
	t.check(steward.size() == 1 and d.wishes.size() == 3, "The Long Night hears the steward (%s)" % [_ids(d.wishes)])
	m._rules.advance(0.05)
	m.next_act(PackedStringArray(LOADOUT))
	t.check(d.wishes == before, "act 2 keeps the same wishes")
	var kept := not steward.is_empty()
	for w in steward:
		for p in w.people():
			kept = kept and m._director.reserved.has(p)
	t.check(kept, "the steward is reserved on the new act's director")
	await _free(t, m)


## Festival Night then Bell Under Repair on one night (ruling R6): a goer is reserved the moment Festival has set up, so no goer is a worker.
static func _two_traits(t) -> void:
	var m := await _start(t, "bishop", _defs(["festival_night", "bell_repair"]))
	var goers: Array = []
	var workers: Array = []
	for tr in m._descent.traits:
		if tr is FestivalNightTrait:
			goers = tr.goers
		elif tr is BellRepairTrait:
			workers = tr._workers
	t.check(not goers.is_empty() and not workers.is_empty(), "the festival has %d goers and the bell %d workers" % [goers.size(), workers.size()])
	var shared := workers.filter(func(p: Person) -> bool: return goers.has(p))
	t.check(shared.is_empty(), "no festival goer is a bell worker (%d)" % shared.size())
	await _free(t, m)


## The Capital has no trait night today (ruling R2): a board night outside Aldermere has a Descent only on a God Night, and a God Night
## carries no traits (Mission.has_descent(), Mission._trait_defs()), so no trait wish is heard there. Pinned so a later change that gives
## the Capital a Descent on an ordinary board night reaches the audit (tools/dev/trait_wish_audit.gd).
static func _capital(t) -> void:
	for tier in [3, 4, 5]:
		for id in TierBook.missions(tier):
			var def := MissionBook.in_city(TierBook.board(id), &"capital")
			t.check(def.city == &"capital", "%s is played in the Capital" % id)
			t.check(not Mission.has_descent(def, true), "%s: the Capital's ordinary board night has no Descent, so no trait wish" % id)
			t.check(Mission.has_descent(def, true, true) == City.by_id(&"capital").wishes(),
				"%s: only a God Night there has one, and only when the Capital hears wishes" % id)
