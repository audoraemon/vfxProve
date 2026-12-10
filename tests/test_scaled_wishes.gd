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


# --- worlds -------------------------------------------------------------------------------------------------------------------------------

## The board's `id` at `tier`, its night heard and bound through the Descent as the Mission does it (reserve() before the director's setup(),
## attach() after), the varied directors pinned to their first layout: {night, d, rules, crowd, ...}.
static func _night(id: String, tier: int, seed_n: int) -> Dictionary:
	var board := TierBook.board(id, null, tier)
	var night := Descent.new().setup(board, seed_n)
	LambBoardDirector.variety = NightVariety.fixed([0, 0, 0, 0, 0])
	StarfallDirector.variety = NightVariety.fixed([0, 0, 0, 0, 0])
	var s := ClarityKit.world(board, null, func(dir: MissionDirector, rules: Rules) -> void: night.reserve(rules, dir))
	LambBoardDirector.variety = null
	StarfallDirector.variety = null
	night.attach(s.rules, s.d)
	s["night"] = night
	return s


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
