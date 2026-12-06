extends RefCounted
## Wish Rework WR-6 (spec §8.2, §9, §11.2): the King's Tribute's five candidate wishes, their runners (DebtorWish, CollectorWish, KeepAliveWish after the
## win) and the TributeDirector's read-only accessors. Every case plays a stepped Aldermere board night (the identity layout of test_tribute_rework: quota
## 50, each collector's round in the design's order) with the wishes forced, as the night hears them: choose() before the director's setup, bind() after.

const Wishes := preload("res://tests/test_wishes.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")
const Tribute := preload("res://tests/test_tribute_rework.gd")
const State := AssassinateDirector.State
const DT := 0.05

## The power keys a how-line must never name (rule R1).
const POWER_WORDS := ["doom", "blight", "smite", "ember", "skylift", "windfall", "whisper", "discord", "noleave", "deathmark"]


static func run(t) -> void:
	var views := [Person.view, Structure.view]
	Person.view = Rect2()  # (as test_tribute_rework: off screen a person steps only on his own frames)
	Structure.view = Rect2()
	_defs(t)
	_appointed(t)
	_accessors(t)
	_pick(t)
	_bind_stable(t)
	_poor_pick(t)
	_poor_shut(t)
	_poor_sealed(t)
	_poor_handed_over(t)
	_poor_burned(t)
	_poor_collected(t)
	_poor_blighted(t)
	_merchant_target(t)
	_merchant_others(t)
	_corrupt_sick(t)
	_corrupt_out(t)
	_corrupt_killed(t)
	_corrupt_treasury(t)
	_authority_empty(t)
	_authority_secured(t)
	_authority_removed(t)
	_bloodless_out_alive(t)
	_bloodless_killed(t)
	_nothing_free(t)
	_removed_not_chosen(t)
	_tags(t)
	_why_not(t)
	Person.view = views[0]
	Structure.view = views[1]


# ---------------------------------------------------------------- helpers

static func _def(id: String) -> WishDef:
	for d in MissionWishes.pool("tax_collector"):
		if d.id == id:
			return d
	return null


## A night of the King's Tribute with `ids` forced, as the game builds it: the Descent hears the wishes before the director's setup() and binds them
## after it (Mission._build_act()). `picks` is the night's variety (test_tribute_rework.IDENTITY by default).
static func _world(ids: Array, picks: Array = Tribute.IDENTITY, seed_n := 3) -> Dictionary:
	var d := TributeDirector.new()
	d.variety = NightVariety.fixed(picks, 0, "tax_collector")
	var def := TierBook.board("tax_collector")
	var night := Descent.new().setup(def, seed_n)
	var defs: Array[WishDef] = []
	for id: String in ids:
		defs.append(_def(id))
	night.forced_mission_wishes = defs
	var s := ClarityKit.world(def, d, func(dir: MissionDirector, rules: Rules) -> void: night.reserve(rules, dir))
	night.attach(s.rules, d)
	s["night"] = night
	return s


static func _done(s: Dictionary) -> void:
	(s.night as Descent).release()
	ClarityKit.done(s)


static func _wish(s: Dictionary, id: String) -> Wish:
	for w in (s.night as Descent).wishes:
		if w.def.id == id:
			return w
	return null


## The collector whose round ends at house `h`.
static func _owner(d: TributeDirector, h: Structure) -> AssassinateDirector.Quarry:
	for q in d.quarries:
		if q.stops.back() == h:
			return q
	return null


static func _ids(night: Descent) -> Array:
	var out := []
	for w in night.wishes:
		out.append(w.def.id)
	return out


## The god ascends: every held keep wish is granted (Descent.close()).
static func _ascend(s: Dictionary) -> void:
	(s.rules as Rules).ascended = true
	(s.night as Descent).close(s.rules)


static func _kill(s: Dictionary, q: AssassinateDirector.Quarry) -> void:
	Tribute._clear_round(s.crowd, q.target)
	Tribute._kill(s, q)


## `p` leaves the town as a man set off the map does (MissionDirector._step_leaving()): out of the field and the crowd, freed, no kill signal.
static func _leave(s: Dictionary, p: Person) -> void:
	var crowd: Crowd = s.crowd
	crowd._field.remove(p)
	crowd.citizens.erase(p)
	crowd.soldiers.erase(p)
	p.free()


## Collector `q` stands at the door of his last house and has begun to knock.
static func _at_last_door(s: Dictionary, q: AssassinateDirector.Quarry) -> void:
	q.leg = q.stops.size() - 1
	Tribute._clear_round(s.crowd, q.target)
	Tribute._knock_at(s, q)


# ---------------------------------------------------------------- the five defs

static func _defs(t) -> void:
	var pool := MissionWishes.pool("tax_collector")
	t.check(pool.size() == 5 and not MissionWishes.pool("tax_collector").is_empty(), "the Tribute's five are written and switched on")
	var want := {"poor_fortune": [&"prosperity", true, 10], "corrupt_collector": [&"vengeance", false, 15], "merchant_plea": [&"prosperity", true, 10],
		"broken_authority": [&"malice", false, 15], "bloodless_rebellion": [&"freedom", true, 15]}
	for d in pool:
		var row: Array = want.get(d.id, [])
		t.check(not row.is_empty() and d.category == row[0] and d.keep == row[1] and d.reward == row[2] and not d.at_win and d.mission_id == "tax_collector"
			and d.title != "" and d.how != "", "%s: type %s, keep %s, reward %s, titled and how-lined" % [d.id, d.category, d.keep, d.reward])
		var words := (d.how + " " + d.text).to_lower()
		var clean := true
		for w: String in POWER_WORDS:
			clean = clean and not words.contains(w)
		t.check(clean, "%s: no power is named (R1)" % d.id)
	t.check(not MissionWishes.compatible(_def("poor_fortune"), _def("merchant_plea")) and not MissionWishes.compatible(_def("poor_fortune"), _def("bloodless_rebellion"))
		and not MissionWishes.compatible(_def("merchant_plea"), _def("bloodless_rebellion")), "the three keep wishes are never paired (R7)")
	t.check(_def("bloodless_rebellion").runner == KeepAliveWish and _def("bloodless_rebellion").params.get("after_win", false), "Bloodless Rebellion is a keep wish after the win")


# ---------------------------------------------------------------- the director's reads

static func _appointed(t) -> void:
	var s := ClarityKit.world(TierBook.board("tax_collector"), TributeDirector.new())
	var d: TributeDirector = s.d
	var people := d.appointed()
	var all := true
	for q in d.quarries:
		all = all and people.has(q.target)
	t.check(people.size() == 3 and all, "appointed() is non-empty and holds every collector (C14): %d" % people.size())
	ClarityKit.done(s)


static func _accessors(t) -> void:
	var s := Tribute._world()
	var d: TributeDirector = s.d
	var a := d.quarries[0]
	var b := d.quarries[1]
	var first := a.stops[0]
	t.check(d.due(first) and d.due(a.stops[2]) and not d.collected(first) and not d.harmed_lost(first), "at the start every house is due, none collected or harmed")
	Tribute._clear_round(s.crowd, a.target)
	Tribute._knock_at(s, a)
	t.check(d.due(first) and not d.collected(first), "knocking at a door, it is still due: the coin has not moved")
	Tribute._run(s, TributeDirector.COLLECT + 0.5, false)
	t.check(d.collected(first) and not d.due(first) and d.house_coin(first) == 0 and not d.harmed_lost(first), "the knock done: the coin is in his satchel (collected), the house no longer due")
	t.check(d.secured_by(a) == 0 and not d.removed_alive(a), "nothing is secured, nobody removed")
	# a house that burns before it is collected: its coin is lost to the harm
	var burnt := b.stops[1]
	s.crowd.fires.ignite(burnt, 0.5)
	Tribute._run(s, 0.3, false)
	t.check(d.harmed_lost(burnt) and not d.collected(burnt) and not d.due(burnt), "a burning house: its coin lost to the harm (harmed_lost), not collected")
	# a door shut by a confused knock is lost, but no harm
	var shut := a.stops[1]
	a.leg = 1
	Tribute._knock_at(s, a)
	ClarityKit.apply(s, "confuse", a.target)
	Tribute._run(s, DT * 3.0, false)
	t.check(d.house_coin(shut) == 0 and not d.harmed_lost(shut) and not d.collected(shut) and not d.due(shut), "a shut door: coin lost, not harmed, not collected, not due")
	# removed alive: out of the walls; removed dead: a kill
	var c := d.quarries[2]
	Tribute._clear_round(s.crowd, c.target)
	Kit.arrive(c.target, ClarityKit.outside_point(c.target.ground_pos))
	Tribute._run(s, 0.6, false)
	t.check(d.removed_alive(c) and d.removed(c), "out of the walls: removed alive")
	_kill(s, b)
	t.check(d.removed(b) and not d.removed_alive(b), "killed: removed, not alive")
	ClarityKit.done(s)
	# secured: a carrier reaching the Treasury with his round done
	s = Tribute._world()
	d = s.d
	a = d.quarries[0]
	Tribute._carrying(s, a, 3)
	Tribute._clear_round(s.crowd, a.target)
	Kit.arrive(a.target, d.safe_at)
	Tribute._run(s, AssassinateDirector.TICK + DT * 2.0, false)
	t.check(a.state == State.SAFE and d.secured_by(a) == 40, "secured_by: the coin he put in at the Treasury (%d)" % d.secured_by(a))
	ClarityKit.done(s)


# ---------------------------------------------------------------- the pick

static func _pick(t) -> void:
	var by_type := {"veil": ["doom", "blight"], "ruin": ["smite", "ember"], "death": ["deathmark", "raise"], "passage": ["skylift", "windfall"],
		"decree": ["noleave", "breath"], "dominion": ["whisper", "discord"]}
	var short := 0
	var bad := 0
	for type: String in by_type:
		var powers := PackedStringArray(by_type[type])
		for n in 80:
			var two := Wishes.pick_family("tax_collector", n * 7919 + 5, powers)
			if two.size() < 2:
				short += 1
			elif not MissionWishes.compatible(two[0], two[1]):
				bad += 1
			for d in two:
				if not WishBook.routable(d, powers):
					bad += 1
	t.check(short == 0 and bad == 0, "every starter loadout hears two compatible wishes it can reach, over 80 seeds each (short %d, bad %d)" % [short, bad])
	# the routes the proof found
	var claims := {"poor_fortune": 6, "merchant_plea": 6, "broken_authority": 6}
	for id: String in claims:
		var n := 0
		for type: String in by_type:
			n += 1 if WishBook.routable(_def(id), PackedStringArray(by_type[type])) else 0
		t.check(n == claims[id], "%s is drawable on %d of the six starter pairs" % [id, claims[id]])
	for type: String in ["ruin", "death", "decree"]:
		t.check(not WishBook.routable(_def("corrupt_collector"), PackedStringArray(by_type[type])), "The Corrupt Collector is never drawn for %s (no alive removal)" % type)
	for type: String in ["veil", "passage", "dominion"]:
		t.check(WishBook.routable(_def("corrupt_collector"), PackedStringArray(by_type[type])), "The Corrupt Collector is drawable for %s" % type)
	for type: String in ["death", "decree"]:
		t.check(not WishBook.routable(_def("bloodless_rebellion"), PackedStringArray(by_type[type])), "Bloodless Rebellion is never drawn for %s (no proven kill-free route)" % type)
	for type: String in ["veil", "ruin", "passage", "dominion"]:
		t.check(WishBook.routable(_def("bloodless_rebellion"), PackedStringArray(by_type[type])), "Bloodless Rebellion is drawable for %s" % type)


## bind() picks the same target for the same seed.
static func _bind_stable(t) -> void:
	for id: String in ["poor_fortune", "merchant_plea", "corrupt_collector", "broken_authority"]:
		var seen := []
		for rep in 2:
			var s := _world([id], Tribute.IDENTITY, 9)
			var w := _wish(s, id)
			if w is DebtorWish:
				seen.append((w as DebtorWish).target.center())
			elif w is CollectorWish:
				seen.append((w as CollectorWish).quarry.index)
			_done(s)
		t.check(seen.size() == 2 and seen[0] == seen[1], "%s: the same seed binds the same target (%s)" % [id, seen])
	var targets := {}
	for n in range(1, 12):
		var s := _world(["poor_fortune"], Tribute.IDENTITY, n)
		var w := _wish(s, "poor_fortune") as DebtorWish
		if w != null:
			targets[w.target.center()] = true
		_done(s)
	t.check(targets.size() >= 2, "another night's seed can choose another collector's last door (%d distinct over 11 seeds)" % targets.size())


# ---------------------------------------------------------------- A Poor Man's Fortune

static func _poor_pick(t) -> void:
	var s := _world(["poor_fortune"])
	var d: TributeDirector = s.d
	var w := _wish(s, "poor_fortune") as DebtorWish
	t.check(w != null and w.bound and w.target != null, "heard and bound")
	if w == null:
		_done(s)
		return
	var q := _owner(d, w.target)
	t.check(q != null, "the POOR MAN's house is the last door of a collector's round")
	var firsts := true
	for o in d.quarries:
		firsts = firsts and o.stops[0] != w.target
	t.check(firsts, "and never the house a collector knocks at first (R5)")
	t.check(not w.held() and w.status == Objective.Status.PENDING and w.check(s.rules) == Objective.Status.PENDING, "at the draw it is open: a collector is due there")
	t.check(not (s.night as Descent).wishes[0].people().has(q.target) and not d.reserved.has(q.target), "it reserves none of the collectors")
	t.check(d.reserved_places.is_empty() and w.places().is_empty(), "and no building")
	_done(s)


## A confused knock at the POOR MAN's door: his door is shut, his coin lost to nobody: held.
static func _poor_shut(t) -> void:
	var s := _world(["poor_fortune"])
	var d: TributeDirector = s.d
	var w := _wish(s, "poor_fortune") as DebtorWish
	var q := _owner(d, w.target)
	_at_last_door(s, q)
	t.check(d.knocking(q) and d.due(w.target), "his collector knocks at the POOR MAN's door: still due, open")
	ClarityKit.apply(s, "confuse", q.target)
	Tribute._run(s, DT * 3.0, false)
	t.check(d.house_coin(w.target) == 0 and not d.due(w.target) and not d.collected(w.target) and not d.harmed_lost(w.target), "a confused knock: the door shuts, the coin is lost, not taken")
	t.check(w.held() and w.check(s.rules) == Objective.Status.PENDING, "the wish is held (a keep wish pays only at the ascent)")
	t.check((s.night as Descent).held_count() == 1, "the Descent counts it held")
	_ascend(s)
	t.check(w.status == Objective.Status.DONE and (s.night as Descent).ledger.has(w.source_id()) and (s.night as Descent).ledger[w.source_id()].state == "granted",
		"the ascent grants it")
	_done(s)


static func _poor_sealed(t) -> void:
	var s := _world(["poor_fortune"])
	var d: TributeDirector = s.d
	var w := _wish(s, "poor_fortune") as DebtorWish
	var q := _owner(d, w.target)
	q.leg = q.stops.size() - 1
	Tribute._clear_round(s.crowd, q.target)
	Tribute._seal(s, q.stop_doors[q.leg])
	Tribute._knock_at(s, q)
	t.check(d.house_coin(w.target) == 0 and not d.due(w.target) and w.held() and w.check(s.rules) == Objective.Status.PENDING,
		"a sealed door loses the house's coin and harms nothing: held")
	_done(s)


## His collector dies and the door passes to another: still open, not held; held once every collector is gone (the last falls and all coin is lost).
static func _poor_handed_over(t) -> void:
	var s := _world(["poor_fortune"])
	var d: TributeDirector = s.d
	var w := _wish(s, "poor_fortune") as DebtorWish
	var q := _owner(d, w.target)
	_kill(s, q)
	var taker: AssassinateDirector.Quarry = null
	for o in d.quarries:
		if o != q and o.stops.has(w.target):
			taker = o
	t.check(d.removed(q) and taker != null and d.due(w.target), "his collector falls: the door passes to another, still due")
	t.check(not w.held() and w.check(s.rules) == Objective.Status.PENDING, "so it is still open, not held, not failed")
	for o in d.quarries:
		if not d.removed(o):
			_kill(s, o)
			if d.removed(o) and d.collectors().size() == 1:
				break
	t.check(d.due(w.target) and not w.held(), "with one collector left it is still his")
	for o in d.collectors():
		_kill(s, o)
	t.check(d.collectors().is_empty() and not d.due(w.target), "the last falls: nobody is due")
	t.check(w.held() and w.check(s.rules) == Objective.Status.PENDING, "and the wish is held: the coin was lost with the last collector, the house is whole")
	_ascend(s)
	t.check(w.status == Objective.Status.DONE, "granted at the ascent")
	_done(s)


static func _poor_burned(t) -> void:
	var s := _world(["poor_fortune"])
	var d: TributeDirector = s.d
	var w := _wish(s, "poor_fortune") as DebtorWish
	s.crowd.fires.ignite(w.target, 0.5)
	Tribute._run(s, 0.3, false)
	t.check(d.harmed_lost(w.target) and w.check(s.rules) == Objective.Status.FAILED and not w.held(), "a fire on the POOR MAN's house fails the wish")
	t.check((s.banners as Array).has(Descent.FAILED_BANNER), "and it is bannered")
	_ascend(s)
	t.check(w.status == Objective.Status.FAILED, "an ascent does not restore it")
	_done(s)
	# a blow (hit points below full) harms it too, even though the director does not count it
	s = _world(["poor_fortune"])
	w = _wish(s, "poor_fortune") as DebtorWish
	w.target.hp -= 1.0
	t.check(w.check(s.rules) == Objective.Status.FAILED, "a blow on it fails the wish")
	_done(s)


static func _poor_collected(t) -> void:
	var s := _world(["poor_fortune"])
	var d: TributeDirector = s.d
	var w := _wish(s, "poor_fortune") as DebtorWish
	var q := _owner(d, w.target)
	_at_last_door(s, q)
	Tribute._run(s, TributeDirector.COLLECT + 0.5, false)
	t.check(d.collected(w.target) and w.check(s.rules) == Objective.Status.FAILED and not w.held(), "the coin in his satchel fails the wish")
	_done(s)


static func _poor_blighted(t) -> void:
	var s := _world(["poor_fortune"])
	var w := _wish(s, "poor_fortune") as DebtorWish
	s.env.structure_blighted.emit(w.target)
	t.check(w.check(s.rules) == Objective.Status.FAILED, "a blight on the house fails it (the signal is latched)")
	_done(s)


# ---------------------------------------------------------------- The Merchant's Plea

## Spec §11.2 on Aldermere: no debtor house carries a shop tag, so the richest house is the merchant's; of the two with 15 coin, the one no collector knocks at first.
static func _merchant_target(t) -> void:
	var s := _world(["merchant_plea"])
	var d: TributeDirector = s.d
	var w := _wish(s, "merchant_plea") as DebtorWish
	var shops := 0
	for h in d.houses():
		shops += 1 if DebtorWish.SHOP_TAGS.has(h.art_tag) else 0
	t.check(shops == 0, "none of Aldermere's nine debtor houses has a shop art tag")
	var firsts := []
	for q in d.quarries:
		firsts.append(q.stops[0])
	t.check(w != null and w.target == d.quarries[0].stops[1] and d.house_coin(w.target) == 15 and not firsts.has(w.target),
		"the MERCHANT is the 15-coin house that is not a collector's first door (the first collector's second)")
	t.check(not w.held() and w.check(s.rules) == Objective.Status.PENDING, "open at the draw")
	# a shop tag first
	var shop: Structure = d.quarries[2].stops[1]
	shop.art_tag = &"shop"
	var other := (_def("merchant_plea").instance()) as DebtorWish
	other.heard_as(1, "tax_collector")
	other.choose(s.crowd, s.town, RandomNumberGenerator.new(), [])
	t.check(other.bind(d) and other.target == shop, "a house with a shop tag is the merchant's, whatever its coin")
	other.release()
	shop.art_tag = &""
	_done(s)
	# the other layouts: always a 15-coin house, never a first door
	var layouts := [[0, 1, 1, 1, 1, 1, 1], [2, 0, 1, 0, 1, 0, 1], [1, 0, 1, 0, 0, 0, 0]]
	for picks: Array in layouts:
		s = _world(["merchant_plea"], picks)
		d = s.d
		w = _wish(s, "merchant_plea") as DebtorWish
		var fs := []
		for q in d.quarries:
			fs.append(q.stops[0])
		t.check(w != null and d.house_coin(w.target) == 15, "layout %s: the merchant's is a 15-coin house" % [picks])
		t.check(w != null and not fs.has(w.target), "layout %s: and not a first door" % [picks])
		_done(s)


## Never the house the other debtor wish took.
static func _merchant_others(t) -> void:
	var s := _world(["poor_fortune"], [1, 0, 1, 0, 0, 0, 0])  # the first collector's round runs reversed: its last door is a 15-coin house
	var d: TributeDirector = s.d
	var poor := _wish(s, "poor_fortune") as DebtorWish
	var m := _def("merchant_plea").instance() as DebtorWish
	m.heard_as(1, "tax_collector")
	m.choose(s.crowd, s.town, RandomNumberGenerator.new(), [])
	poor.target = d.quarries[0].stops.back()  # force the clash: the poor man's house is the richest
	t.check(d.house_coin(poor.target) == 15 and m.bind(d) and m.target != poor.target and d.house_coin(m.target) == 15,
		"the merchant is never the poor man's house (another 15-coin house)")
	m.release()
	_done(s)


# ---------------------------------------------------------------- The Corrupt Collector

static func _corrupt_sick(t) -> void:
	var s := _world(["corrupt_collector"])
	var d: TributeDirector = s.d
	var w := _wish(s, "corrupt_collector") as CollectorWish
	var q := w.quarry
	t.check(q != null and w.check(s.rules) == Objective.Status.PENDING, "heard, bound to a collector, open")
	q.target.send_home_sick()
	Tribute._run(s, 0.6, false)
	t.check(d.removed_alive(q) and w.status == Objective.Status.DONE, "sent home sick: off his round alive, granted")
	t.check((s.banners as Array).has(Descent.GRANTED_BANNER) and w.wisher.profile.faith == CitizenProfile.Faith.BELIEVER, "banner, and the wisher believes")
	_done(s)


static func _corrupt_out(t) -> void:
	var s := _world(["corrupt_collector"])
	var w := _wish(s, "corrupt_collector") as CollectorWish
	var q := w.quarry
	Tribute._clear_round(s.crowd, q.target)
	Kit.arrive(q.target, ClarityKit.outside_point(q.target.ground_pos))
	Tribute._run(s, 0.6, false)
	t.check(q.state == State.OUT and w.status == Objective.Status.DONE, "out of the walls: granted")
	# he is then taken off the map: a granted wish stays granted
	_leave(s, q.target)
	Tribute._run(s, 0.3, false)
	t.check(w.status == Objective.Status.DONE, "and stays granted when his body is gone")
	_done(s)


static func _corrupt_killed(t) -> void:
	var s := _world(["corrupt_collector"])
	var w := _wish(s, "corrupt_collector") as CollectorWish
	_kill(s, w.quarry)
	t.check(w.status == Objective.Status.FAILED and (s.banners as Array).has(Descent.FAILED_BANNER), "killed: failed and bannered")
	_done(s)
	# one of the others dying does not touch it
	s = _world(["corrupt_collector"])
	w = _wish(s, "corrupt_collector") as CollectorWish
	for q in s.d.quarries:
		if q != w.quarry:
			_kill(s, q)
			break
	t.check(w.status == Objective.Status.PENDING, "another collector's death leaves it open")
	_done(s)


static func _corrupt_treasury(t) -> void:
	var s := _world(["corrupt_collector"])
	var d: TributeDirector = s.d
	var w := _wish(s, "corrupt_collector") as CollectorWish
	w.quarry.leg = w.quarry.stops.size()  # his round done
	Tribute._clear_round(s.crowd, w.quarry.target)
	Kit.arrive(w.quarry.target, d.safe_at)
	Tribute._run(s, AssassinateDirector.TICK + DT * 2.0, false)
	t.check(w.quarry.state == State.SAFE and w.status == Objective.Status.FAILED, "he reaches the Treasury: failed")
	_done(s)


# ---------------------------------------------------------------- Broken Authority

static func _authority_empty(t) -> void:
	var s := _world(["broken_authority"])
	var d: TributeDirector = s.d
	var w := _wish(s, "broken_authority") as CollectorWish
	t.check(w.check(s.rules) == Objective.Status.PENDING, "open at the draw")
	w.quarry.leg = w.quarry.stops.size()  # his round done, nothing in the satchel
	Tribute._clear_round(s.crowd, w.quarry.target)
	Kit.arrive(w.quarry.target, d.safe_at)
	Tribute._run(s, AssassinateDirector.TICK + DT * 2.0, false)
	t.check(w.quarry.state == State.SAFE and d.secured_by(w.quarry) == 0 and w.status == Objective.Status.DONE,
		"he reaches the Treasury empty-handed: granted")
	_done(s)


static func _authority_secured(t) -> void:
	var s := _world(["broken_authority"])
	var d: TributeDirector = s.d
	var w := _wish(s, "broken_authority") as CollectorWish
	Tribute._carrying(s, w.quarry, 1)
	w.quarry.leg = w.quarry.stops.size()  # his round done
	Tribute._clear_round(s.crowd, w.quarry.target)
	Kit.arrive(w.quarry.target, d.safe_at)
	Tribute._run(s, AssassinateDirector.TICK + DT * 2.0, false)
	t.check(d.secured_by(w.quarry) > 0 and w.status == Objective.Status.FAILED, "he secures coin at the Treasury: failed (%d)" % d.secured_by(w.quarry))
	_done(s)


static func _authority_removed(t) -> void:
	for how in ["kill", "out", "sick"]:
		var s := _world(["broken_authority"])
		var w := _wish(s, "broken_authority") as CollectorWish
		var q := w.quarry
		match how:
			"kill":
				_kill(s, q)
			"out":
				Tribute._clear_round(s.crowd, q.target)
				Kit.arrive(q.target, ClarityKit.outside_point(q.target.ground_pos))
			"sick":
				q.target.send_home_sick()
		Tribute._run(s, 0.6, false)
		t.check(w.status == Objective.Status.DONE, "broken authority: removed by %s, granted" % how)
		_done(s)
	# the others' removal does not grant it
	var s := _world(["broken_authority"])
	var w := _wish(s, "broken_authority") as CollectorWish
	for q in s.d.quarries:
		if q != w.quarry:
			_kill(s, q)
			break
	t.check(w.status == Objective.Status.PENDING, "another collector's removal leaves it open")
	_done(s)


# ---------------------------------------------------------------- Bloodless Rebellion

static func _bloodless_out_alive(t) -> void:
	var s := _world(["bloodless_rebellion"])
	var d: TributeDirector = s.d
	var w := _wish(s, "bloodless_rebellion") as KeepAliveWish
	t.check(w != null and w.group.size() == 3 and not w.held() and w.check(s.rules) == Objective.Status.PENDING, "three collectors kept; open before the win")
	# one is lifted out of the walls and then leaves the map: he counts alive
	var q := d.quarries[0]
	Tribute._clear_round(s.crowd, q.target)
	Kit.arrive(q.target, ClarityKit.outside_point(q.target.ground_pos))
	Tribute._run(s, 0.6, false)
	var out_body := q.target
	_leave(s, out_body)
	Tribute._run(s, 0.3, false)
	t.check(w.check(s.rules) == Objective.Status.PENDING and not w.held(), "a collector lifted out and gone from the map is alive: not failed")
	(s.rules as Rules).main_done = true  # the win, read live by the ascent
	t.check(w.held(), "held once the main objective is won, with all three alive (out of the walls counts alive)")
	_ascend(s)
	t.check(w.status == Objective.Status.DONE, "the ascent grants it")
	_done(s)


static func _bloodless_killed(t) -> void:
	var s := _world(["bloodless_rebellion"])
	var d: TributeDirector = s.d
	var w := _wish(s, "bloodless_rebellion") as KeepAliveWish
	_kill(s, d.quarries[1])
	t.check(w.status == Objective.Status.FAILED, "a collector's death fails it, before any win")
	(s.rules as Rules).main_done = true
	_ascend(s)
	t.check(w.status == Objective.Status.FAILED and not w.held(), "and nothing restores it")
	_done(s)
	# won with one collector dead: never held
	s = _world(["bloodless_rebellion"])
	w = _wish(s, "bloodless_rebellion") as KeepAliveWish
	_kill(s, s.d.quarries[0])
	(s.rules as Rules).main_done = true
	t.check(not w.held(), "won with a collector dead: not held")
	_done(s)


# ---------------------------------------------------------------- R5, tags

## No wish is done or failed at the draw, and none is held that should be open.
static func _nothing_free(t) -> void:
	for id: String in ["poor_fortune", "corrupt_collector", "merchant_plea", "broken_authority", "bloodless_rebellion"]:
		var s := _world([id])
		var w := _wish(s, id)
		Tribute._run(s, 1.0, false)
		t.check(w != null and w.status == Objective.Status.PENDING and not w.held(), "%s is open at the draw, not free and not held" % id)
		_done(s)


## A collector already removed is not chosen; with every collector gone the town cannot give the wish.
static func _removed_not_chosen(t) -> void:
	var s := Tribute._world()
	var d: TributeDirector = s.d
	var keep := d.quarries[1]
	for q in d.quarries:
		if q != keep:
			_kill(s, q)
	t.check(d.collectors().size() == 1 and d.collectors()[0] == keep, "two collectors are gone")
	for id: String in ["corrupt_collector", "broken_authority"]:
		var w := _def(id).instance() as CollectorWish
		w.heard_as(1, "tax_collector")
		w.choose(s.crowd, s.town, RandomNumberGenerator.new(), [])
		t.check(w.bind(d) and w.quarry == keep, "%s: only the collector still on his round can be marked" % id)
		w.release()
	var poor := _def("poor_fortune").instance() as DebtorWish
	poor.heard_as(1, "tax_collector")
	poor.choose(s.crowd, s.town, RandomNumberGenerator.new(), [])
	t.check(poor.bind(d) and poor.target == keep.stops.back(), "poor_fortune: the last door of a collector still on his round")
	poor.release()
	_kill(s, keep)
	for id: String in ["corrupt_collector", "broken_authority", "poor_fortune", "merchant_plea"]:
		var w := _def(id).instance() as MissionWish
		w.heard_as(1, "tax_collector")
		w.choose(s.crowd, s.town, RandomNumberGenerator.new(), [])
		t.check(not w.bind(d), "%s: nobody left on a round, the town cannot give it (bind fails)" % id)
		w.release()
	ClarityKit.done(s)


static func _tags(t) -> void:
	var s := _world(["poor_fortune", "corrupt_collector"])
	var poor := _wish(s, "poor_fortune") as DebtorWish
	var corrupt := _wish(s, "corrupt_collector") as CollectorWish
	t.check(poor != null and corrupt != null, "a keep and a deed are heard together (%s)" % [_ids(s.night)])
	var tags := (s.night as Descent).tags()
	var house_tag: MapTag = null
	var man_tag: MapTag = null
	for m in tags:
		if m.label == "POOR MAN":
			house_tag = m
		elif m.label == "CORRUPT COLLECTOR":
			man_tag = m
	t.check(house_tag != null and house_tag.edge and house_tag.color == Wish.COLOR and house_tag.at.distance_to(poor.target.center()) < 0.01,
		"the POOR MAN's house is tagged in Wish blue with an edge arrow")
	t.check(man_tag != null and man_tag.edge and man_tag.color == Wish.COLOR and man_tag.who == corrupt.quarry.target, "the CORRUPT COLLECTOR is tagged and pointed at from the edge")
	_done(s)
	s = _world(["broken_authority"])
	var auth := _wish(s, "broken_authority") as CollectorWish
	var found := false
	for m in (s.night as Descent).tags():
		found = found or (m.label == "MARKED COLLECTOR" and m.who == auth.quarry.target and m.edge)
	t.check(found, "the marked COLLECTOR carries his tag")
	_done(s)
	s = _world(["bloodless_rebellion"])
	var n := 0
	for m in (s.night as Descent).tags():
		n += 1 if m.label == "COLLECTOR" and m.edge else 0
	t.check(n == 3, "all three COLLECTORS are tagged (%d)" % n)
	_done(s)
	# a corrupt and a marked collector are never the same man
	var distinct := 0
	for seed_n in range(1, 13):
		s = _world(["corrupt_collector", "broken_authority"], Tribute.IDENTITY, seed_n)
		var a := _wish(s, "corrupt_collector") as CollectorWish
		var b := _wish(s, "broken_authority") as CollectorWish
		if a != null and b != null and a.quarry != b.quarry:
			distinct += 1
		_done(s)
	t.check(distinct == 12, "the CORRUPT COLLECTOR and the marked COLLECTOR are never the same man (%d of 12)" % distinct)


# ---------------------------------------------------------------- C15: why_not()

static func _why_not(t) -> void:
	# A Poor Man's Fortune: opened, harmed, unanswered; held says nothing
	var s := _world(["poor_fortune"])
	var d: TributeDirector = s.d
	var w := _wish(s, "poor_fortune") as DebtorWish
	t.check(w.why_not() == "A collector was still due at the poor man's door", "poor: unanswered -> %s" % w.why_not())
	_at_last_door(s, _owner(d, w.target))
	Tribute._run(s, TributeDirector.COLLECT + 0.5, false)
	w.check(s.rules)
	t.check(w.why_not() == "The poor man's door was opened to the collector", "poor: opened -> %s" % w.why_not())
	_done(s)
	s = _world(["poor_fortune"])
	w = _wish(s, "poor_fortune") as DebtorWish
	w.target.hp -= 1.0
	w.check(s.rules)
	t.check(w.why_not() == "The poor man's house was harmed", "poor: harmed -> %s" % w.why_not())
	_done(s)
	s = _world(["poor_fortune"])
	w = _wish(s, "poor_fortune") as DebtorWish
	_at_last_door(s, _owner(s.d, w.target))
	ClarityKit.apply(s, "confuse", _owner(s.d, w.target).target)
	Tribute._run(s, DT * 3.0, false)
	t.check(w.held() and w.why_not() == "", "poor: held says nothing")
	_done(s)
	s = _world(["merchant_plea"])
	w = _wish(s, "merchant_plea") as DebtorWish
	w.target.hp -= 1.0
	w.check(s.rules)
	t.check(w.why_not() == "The merchant's shop was harmed", "merchant: harmed -> %s" % w.why_not())
	_done(s)
	# the collector wishes
	s = _world(["corrupt_collector"])
	var c := _wish(s, "corrupt_collector") as CollectorWish
	t.check(c.why_not() == "The corrupt collector was still on his round", "corrupt: unanswered -> %s" % c.why_not())
	_kill(s, c.quarry)
	t.check(c.why_not() == "The corrupt collector died", "corrupt: killed -> %s" % c.why_not())
	_done(s)
	s = _world(["corrupt_collector"])
	c = _wish(s, "corrupt_collector") as CollectorWish
	c.quarry.leg = c.quarry.stops.size()
	Tribute._clear_round(s.crowd, c.quarry.target)
	Kit.arrive(c.quarry.target, s.d.safe_at)
	Tribute._run(s, AssassinateDirector.TICK + DT * 2.0, false)
	t.check(c.why_not() == "The corrupt collector reached the Treasury", "corrupt: Treasury -> %s" % c.why_not())
	_done(s)
	s = _world(["broken_authority"])
	c = _wish(s, "broken_authority") as CollectorWish
	t.check(c.why_not() == "The marked collector was still on his round", "authority: unanswered -> %s" % c.why_not())
	Tribute._carrying(s, c.quarry, 1)
	c.quarry.leg = c.quarry.stops.size()
	Tribute._clear_round(s.crowd, c.quarry.target)
	Kit.arrive(c.quarry.target, s.d.safe_at)
	Tribute._run(s, AssassinateDirector.TICK + DT * 2.0, false)
	t.check(c.why_not() == "The marked collector brought coin to the Treasury", "authority: coin secured -> %s" % c.why_not())
	_done(s)
	s = _world(["corrupt_collector"])
	c = _wish(s, "corrupt_collector") as CollectorWish
	c.quarry.target.send_home_sick()
	Tribute._run(s, 0.6, false)
	t.check(c.why_not() == "", "a granted wish says nothing")
	_done(s)
	# Bloodless Rebellion
	s = _world(["bloodless_rebellion"])
	var b := _wish(s, "bloodless_rebellion") as KeepAliveWish
	t.check(b.why_not() == "The tribute was not denied with all three collectors alive", "bloodless: unanswered -> %s" % b.why_not())
	_kill(s, s.d.quarries[0])
	t.check(b.why_not() == "A collector died", "bloodless: death -> %s" % b.why_not())
	_done(s)
