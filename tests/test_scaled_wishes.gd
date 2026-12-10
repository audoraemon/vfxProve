extends RefCounted
## Mission Cards ruling R11 (§6.6) on the Shared Wish Pool: a scaled (Tier 2) night of each of the five Tier 1 families hears exactly
## TierBook.wishes(2) from the one pool, all bound, no wisher shared or the director's. The Lost Lamb's director refuses its own five on a
## night of many faithful, before they are heard and again at the bind (a forced list), so its night hears none of them.

const Kit := preload("res://tests/test_tier2_groundwork.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")

## The seeds every family's night is heard with.
const SEEDS := [3, 7, 11]
static func run(t) -> void:
	_tier2_heard(t)
	_lamb_refuses_before_setup(t)
	_bind_time_fill(t)
	_tier2_no_traits(t)


# --- worlds -------------------------------------------------------------------------------------------------------------------------------

## The board's `id` at `tier`, its night heard and bound through the Descent as the Mission does it (reserve() before the director's setup(),
## attach() after), the varied directors pinned to their first layout: {night, d, rules, crowd, ...}. `forced` is the night's forced list (the
## dev `--wishes=`). Kept for the wisher checks: `pre`, the director's reserved before the wishes are heard; `heard`, the wishes before the bind;
## `bound_pre`, the director's reserved after its setup, before the bind (its own people, and the wishes' heard so far). `squeeze` > 0: before the
## bind the director holds every lay citizen but the first `squeeze` (Wish.lay()'s order), kept as `free`, so a bind-time wisher must be one of them.
static func _night(id: String, tier: int, seed_n: int, forced: Array[WishDef] = [], squeeze := 0) -> Dictionary:
	var board := TierBook.board(id, null, tier)
	var night := Descent.new().setup(board, seed_n)
	night.forced_mission_wishes = forced
	LambBoardDirector.variety = NightVariety.fixed([0, 0, 0, 0, 0])
	StarfallDirector.variety = NightVariety.fixed([0, 0, 0, 0, 0])
	var pre := []
	var s := ClarityKit.world(board, null, func(dir: MissionDirector, rules: Rules) -> void:
		pre.append_array(dir.reserved)
		night.reserve(rules, dir))
	LambBoardDirector.variety = null
	StarfallDirector.variety = null
	s["pre"] = pre
	s["heard"] = night.wishes.duplicate()
	if squeeze > 0:
		var lay := Wish.lay(s.crowd, [])
		for p in lay.slice(squeeze):
			if not (s.d as MissionDirector).reserved.has(p):
				(s.d as MissionDirector).reserved.append(p)
		s["free"] = lay.slice(0, squeeze)
	s["bound_pre"] = (s.d as MissionDirector).reserved.duplicate()
	night.attach(s.rules, s.d)
	s["night"] = night
	return s


## What breaks the wisher rule on the night `s` (ruling R11), "" for nothing: no person or building in two wishes; no wish's person one the
## director appointed; a non-mission wish's people none the director held before the wishes were heard, and one filled at bind time none it
## held before the bind (its own, and every wish heard before).
static func _wisher_fault(s: Dictionary) -> String:
	var night: Descent = s.night
	var d: MissionDirector = s.d
	var seen := {}
	var appointed := d.appointed()
	for w in night.wishes:
		var things: Array = []
		things.append_array(w.people())
		things.append_array(w.places())
		for x: Variant in things:
			if seen.has(x):
				return "%s shares a person or building with %s" % [w.def.id, seen[x]]
			seen[x] = w.def.id
		for p in w.people():
			if appointed.has(p):
				return "%s's person is one the director appointed" % w.def.id
			if w is MissionWish:
				continue
			if (s.pre as Array).has(p):
				return "general %s's person was the director's before the wishes" % w.def.id
			if not (s.heard as Array).has(w) and (s.bound_pre as Array).has(p):
				return "general %s, filled at bind time, took a person the director held before the bind" % w.def.id
	return ""


static func _done(s: Dictionary) -> void:
	(s.night as Descent).release()
	ClarityKit.done(s)


static func _ids(night: Descent) -> Array:
	var out := []
	for w in night.wishes:
		out.append(w.def.id)
	return out


# --- tests --------------------------------------------------------------------------------------------------------------------------------

## Tier 2 in Aldermere: exactly TierBook.wishes(2) from the shared pool, every mission wish bound, no wisher shared or the director's; the
## Lost Lamb's night hears none of its own five (its director refuses them on a night of many).
static func _tier2_heard(t) -> void:
	var want := TierBook.wishes(2)
	for id: String in MissionWishes.FAMILIES:
		for seed_n: int in SEEDS:
			var s := _night(id, 2, seed_n)
			var night: Descent = s.night
			var ids := _ids(night)
			t.check(night.wishes.size() == want, "tier 2 %s (seed %d) hears %d wishes (%s)" % [id, seed_n, want, ids])
			var bound := true
			for w in night.wishes:
				if w is MissionWish:
					bound = bound and (w as MissionWish).bound
			t.check(bound, "tier 2 %s (seed %d): every mission wish is bound" % [id, seed_n])
			var fault := _wisher_fault(s)
			t.check(fault == "", "tier 2 %s (seed %d): no wish shares a person or building, none is the director's (%s)" % [id, seed_n, fault])
			if id == "lost_lamb":
				t.check(night.wishes.all(func(w: Wish) -> bool: return w.def.mission_id != "lost_lamb"),
					"tier 2 Lost Lamb (seed %d): none of its own five is heard (%s)" % [seed_n, ids])
			_done(s)


## The Lost Lamb's director is tuned before the wishes are heard (MissionDef.make_director()): on a night of many faithful it refuses its own
## five already, so they are never heard; at Tier 1 every one fits, before and after its setup.
static func _lamb_refuses_before_setup(t) -> void:
	var lamb := MissionWishes.pool("lost_lamb")
	var d2 := TierBook.board("lost_lamb", null, 2).make_director() as LambBoardDirector
	t.check(d2 != null and lamb.all(func(w: WishDef) -> bool: return not d2.wish_fits(w)), "tier 2: the tuned Lamb director refuses its five before setup")
	t.check(d2.wish_fits(MissionWishes.pool("warning")[0]) and WishPool.all().all(func(w: WishDef) -> bool: return w.mission_id == "lost_lamb" or d2.wish_fits(w)), "and fits every other wish")
	var d1 := TierBook.board("lost_lamb", null, 1).make_director() as LambBoardDirector
	t.check(d1 != null and lamb.all(func(w: WishDef) -> bool: return d1.wish_fits(w)), "tier 1: every Lost Lamb wish fits before setup")


## The bind-time refusal: a forced Lost Lamb list on a Tier 2 night (the dev `--wishes=`) is heard as forced -- a forced list is the developer's,
## not filtered -- and the director refuses both at the bind. Each slot is refilled from the rest of the ranked pool (which never holds a
## Lamb def), its wisher no one the director held before the bind nor appointed, nothing shared, and the plate says so for each (FALLBACK_NOTE).
static func _bind_time_fill(t) -> void:
	var forced: Array[WishDef] = [MissionWishes.find("lamb_fearless"), MissionWishes.find("lamb_shelter")]
	var tail := Descent.FALLBACK_NOTE.substr(2)
	for seed_n: int in SEEDS:
		var s := _night("lost_lamb", 2, seed_n, forced)
		var night: Descent = s.night
		var heard := []
		for w: Wish in s.heard:
			heard.append(w.def.id)
		t.check(heard == ["lamb_fearless", "lamb_shelter"], "forced tier 2 Lamb (seed %d): the forced pair is heard before the bind (%s)" % [seed_n, heard])
		var ids := _ids(night)
		var general := night.wishes.filter(func(w: Wish) -> bool: return w.def.mission_id != "lost_lamb" and not (s.heard as Array).has(w))
		t.check(night.wishes.size() == TierBook.wishes(2) and general.size() == night.wishes.size(),
			"forced tier 2 Lamb (seed %d): both slots refilled at bind time from the pool, no Lamb def (%s)" % [seed_n, ids])
		t.check(night.notes.size() == 2 and Array(night.notes).all(func(n: String) -> bool: return n.ends_with(tail)),
			"forced tier 2 Lamb (seed %d): the plate says so for each (%s)" % [seed_n, night.notes])
		var fault := _wisher_fault(s)
		t.check(fault == "", "forced tier 2 Lamb (seed %d): the filled wishers are no one the director held or appointed, nothing shared (%s)" % [seed_n, fault])
		var ok := true
		for w: Wish in general:
			for p in w.people():
				ok = ok and not (s.bound_pre as Array).has(p) and not (s.d as MissionDirector).appointed().has(p)
		t.check(ok, "forced tier 2 Lamb (seed %d): no general wisher is in the director's reserved before the bind or its appointed" % seed_n)
		_done(s)
		# The director holding all but twelve lay citizens before the bind: each filled wisher is one of the twelve.
		var q := _night("lost_lamb", 2, seed_n, forced, 12)
		var filled := (q.night as Descent).wishes.filter(func(w: Wish) -> bool: return not (q.heard as Array).has(w))
		var in_free := filled.size() == TierBook.wishes(2)
		for w: Wish in filled:
			in_free = in_free and (q.free as Array).has(w.wisher)
		t.check(in_free and _wisher_fault(q) == "",
			"forced tier 2 Lamb (seed %d), the director holding all but 12 lay citizens: each bind-time wisher is one of the 12 (%s)" % [seed_n, _ids(q.night)])
		_done(q)


## A Tier 2 night carries no Civilization Trait (TraitBook.TIER is 3), so a family's `want` there is TierBook.wishes(2) whole and no trait's late
## wish can push the night past it.
static func _tier2_no_traits(t) -> void:
	var night := Descent.new().setup(TierBook.board("warning", null, 2), 7)
	night.set_traits(TraitBook.pool())
	t.check(TraitBook.TIER > 2 and night.traits.is_empty(), "a Tier 2 family night takes no trait, whatever is asked")
