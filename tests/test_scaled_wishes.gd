extends RefCounted
## Mission Cards ruling R11 (§6.6): a family's night hears its own wishes at every tier. A scaled (Tier 2) night of each of the five Tier 1
## families hears exactly TierBook.wishes(2), all bound; the Lost Lamb's director refuses its own five on a night of many faithful, so its
## night hears the general pool's (WishBook.pool_for(tier)). Tier 1 nights hear exactly what they heard before (the byte-identical guard),
## and the Hunt's and the native Tier 2+ missions' nights are untouched.

const Kit := preload("res://tests/test_tier2_groundwork.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")

## The seeds every family's night is heard with.
const SEEDS := [3, 7, 11]
## Each family's Tier 1 wish ids per seed (SEEDS' order), as the night heard them before R11 (captured at a6845f73). Never re-recorded.
const T1 := {
	"warning": [["fathers_return", "eyes_of_the_crown"], ["eyes_of_the_crown", "sacred_mercy"], ["peaceful_streets", "fathers_return"]],
	"tax_collector": [["merchant_plea", "broken_authority"], ["broken_authority", "corrupt_collector"], ["bloodless_rebellion", "broken_authority"]],
	"spoiled_harvest": [["farmers_prayer", "rival_miller"], ["crown_shall_starve", "rival_miller"], ["farmers_prayer", "rival_miller"]],
	"lost_lamb": [["lamb_shelter", "lamb_silent"], ["lamb_merciful", "lamb_silent"], ["lamb_fearless", "lamb_shelter"]],
	"first_prayers": [["hidden_faith", "answer_my_prayer"], ["hidden_faith", "abandoned_soul"], ["abandoned_soul", "answer_my_prayer"]],
}


static func run(t) -> void:
	_tier1_same(t)
	_tier2_heard(t)
	_lamb_refuses_before_setup(t)
	_others_untouched(t)
	_preview_tier1_only(t)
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
## director appointed; a general wish's people none the director held before the wishes were heard, and one filled at bind time none it held
## before the bind (its own, and every wish heard before).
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

## Tier 1 (the byte-identical guard): every family's night hears the same ids in the same order as before R11, for each seed.
static func _tier1_same(t) -> void:
	for id: String in MissionWishes.FAMILIES:
		var got := []
		for seed_n: int in SEEDS:
			var s := _night(id, 1, seed_n)
			got.append(_ids(s.night))
			_done(s)
		t.check(got == T1[id], "tier 1 %s hears what it heard before R11 (%s, was %s)" % [id, got, T1[id]])


## Tier 2 in Aldermere: exactly TierBook.wishes(2), every mission wish bound. The Lost Lamb's are all the general pool's (its director refuses
## its own five on a night of many); the other four's are their own family's, but for one the town could not give (the plate says so).
static func _tier2_heard(t) -> void:
	var want := TierBook.wishes(2)
	for id: String in MissionWishes.FAMILIES:
		for seed_n: int in SEEDS:
			var s := _night(id, 2, seed_n)
			var night: Descent = s.night
			var ids := _ids(night)
			t.check(night.wishes.size() == want, "tier 2 %s (seed %d) hears %d wishes (%s)" % [id, seed_n, want, ids])
			var bound := true
			var own := 0
			var general := 0
			for w in night.wishes:
				if w is MissionWish:
					bound = bound and (w as MissionWish).bound
				if w.def.mission_id == id:
					own += 1
				elif w.def.mission_id == "" and WishBook.pool_for(2).any(func(d: WishDef) -> bool: return d.id == w.def.id):
					general += 1
			t.check(bound, "tier 2 %s (seed %d): every mission wish is bound" % [id, seed_n])
			var fault := _wisher_fault(s)
			t.check(fault == "", "tier 2 %s (seed %d): no wish shares a person or building, none is the director's (%s)" % [id, seed_n, fault])
			if id == "lost_lamb":
				t.check(general == night.wishes.size() and night.notes.is_empty(),
					"tier 2 Lost Lamb (seed %d): every wish is the general pool's, no plate note (%s, notes %s)" % [seed_n, ids, night.notes])
			else:
				t.check(own + general == night.wishes.size() and (general == 0 or not night.notes.is_empty()),
					"tier 2 %s (seed %d): its own family's wishes, a general one only where the plate says so (%s, notes %s)" % [id, seed_n, ids, night.notes])
				t.check(own >= 1, "tier 2 %s (seed %d) hears its own family (%s)" % [id, seed_n, ids])
			_done(s)


## The Lost Lamb's director is tuned before the wishes are heard (MissionDef.make_director()): on a night of many faithful it refuses its own
## five already, so they are never heard; at Tier 1 every one fits, before and after its setup.
static func _lamb_refuses_before_setup(t) -> void:
	var lamb := MissionWishes.pool("lost_lamb")
	var d2 := TierBook.board("lost_lamb", null, 2).make_director() as LambBoardDirector
	t.check(d2 != null and lamb.all(func(w: WishDef) -> bool: return not d2.wish_fits(w)), "tier 2: the tuned Lamb director refuses its five before setup")
	t.check(d2.wish_fits(MissionWishes.pool("warning")[0]) and d2.wish_fits(WishBook.pool_for(2)[0]), "and fits every other wish")
	var d1 := TierBook.board("lost_lamb", null, 1).make_director() as LambBoardDirector
	t.check(d1 != null and lamb.all(func(w: WishDef) -> bool: return d1.wish_fits(w)), "tier 1: every Lost Lamb wish fits before setup")


## The Hunt's and the native Tier 2+ missions' nights are not family nights: they hear the pool as ever, and a forced list is a Tier 1 night's
## only.
static func _others_untouched(t) -> void:
	var native := true
	for tier in range(2, TierBook.NAMES.size() + 1):
		for id: String in TierBook.missions(tier):
			var def := TierBook.board(id)
			if def == null:
				continue
			var night := Descent.new().setup(def, 7)
			night.forced_mission_wishes = [MissionWishes.pool("warning")[0]]
			native = native and not night._mission_night()
	t.check(native, "no native Tier 2+ night is a family night, forced list or not")
	var hunt_ok := true
	for id: String in HuntBook.ids():
		var def := HuntBook.def(id)
		if def == null:
			continue
		var night := Descent.new().setup(def, 7)
		hunt_ok = hunt_ok and not night._mission_night()
	t.check(hunt_ok, "no Hunt night is a family night")
	t.check(WishBook.pool_for(2, "warning").is_empty() and WishBook.pool_for(2).size() == WishBook.pool_for(2, "tier1_hunt").size(),
		"pool_for keeps its rule for every other caller")


## The board's wish preview is Tier 1's only: a scaled card (the card fan) shows none, so it never promises a wish the night refuses.
static func _preview_tier1_only(t) -> void:
	City.use(&"aldermere")
	var save := SaveFile.new()
	var board := MissionBoard.new().setup(save, "lost_lamb")
	board.open_tab(2)
	var none := true
	for id: String in MissionWishes.FAMILIES:
		none = none and board.mission_wish_defs(id).is_empty()
	t.check(none, "off the Tier 1 tab no family card previews a wish")
	board.free()


## The bind-time fill (Descent._general_wish()): a forced Lost Lamb list on a Tier 2 night (the dev `--wishes=`) is heard as forced -- a forced list
## is the developer's, not filtered -- and the director refuses both at the bind. Its family has nothing left (every Lamb def is refused), so each
## slot is filled from the general pool. The night still holds TierBook.wishes(2), each a general wish, its wisher no one the director held
## before the bind nor appointed, nothing shared, and the plate says so for each (FALLBACK_NOTE).
static func _bind_time_fill(t) -> void:
	var forced: Array[WishDef] = [MissionWishes.find("lamb_silent"), MissionWishes.find("lamb_fearless")]
	var tail := Descent.FALLBACK_NOTE.substr(2)
	for seed_n: int in SEEDS:
		var s := _night("lost_lamb", 2, seed_n, forced)
		var night: Descent = s.night
		var heard := []
		for w: Wish in s.heard:
			heard.append(w.def.id)
		t.check(heard == ["lamb_silent", "lamb_fearless"], "forced tier 2 Lamb (seed %d): the forced pair is heard before the bind (%s)" % [seed_n, heard])
		var ids := _ids(night)
		var general := night.wishes.filter(func(w: Wish) -> bool: return not (w is MissionWish) and w.def.mission_id == "" and not (s.heard as Array).has(w))
		t.check(night.wishes.size() == TierBook.wishes(2) and general.size() == night.wishes.size(),
			"forced tier 2 Lamb (seed %d): both slots filled at bind time from the general pool (%s)" % [seed_n, ids])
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
