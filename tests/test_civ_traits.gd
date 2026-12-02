extends RefCounted
## Civilization Traits step 1 (spec §5): the pool's counts per tier, one trait per family and never Curfew with Religious
## Night, the tag and landmark filters, a draw that repeats itself and differs between nights, a draw that leaves the
## wishes' alone, and the CivTrait base that changes nothing.

const MISSIONS := ["warning", "miras_house", "tax_collector", "informer", "crowns_bread", "bishop", "armoury", "exodus",
	"festival", "heart_of_faith"]


## A town with no landmarks at all, or only the named ones.
class StubCity extends CityDef:
	var marks := {}

	func landmark(name: StringName) -> Rect2:
		return marks.get(name, Rect2())


static func run(t) -> void:
	City.use(&"aldermere")
	_counts(t)
	_families(t)
	_filters(t)
	_stable(t)
	_wishes_unmoved(t)
	_base_noop(t)


static func _ids(defs: Array[TraitDef]) -> PackedStringArray:
	var out := PackedStringArray()
	for d in defs:
		out.append(d.id)
	return out


static func _counts(t) -> void:
	var want := [0, 0, 1, 2, 2]
	for tier in range(1, 6):
		t.check(TraitBook.count(tier) == want[tier - 1], "tier %d carries %d traits (%d)" % [tier, want[tier - 1], TraitBook.count(tier)])
	var city := City.by_id(&"aldermere")
	var tags := TierBook.mission_tags("bishop")
	var bad := 0
	for tier in range(1, 6):
		for s in 50:
			if TraitBook.draw(s, tier, tags, city).size() != want[tier - 1]:
				bad += 1
	t.check(bad == 0, "Aldermere draws exactly the tier's count for seeds 0-49 on the bishop (%d off)" % bad)
	t.check(TraitBook.pool().size() == 6 and TraitBook.by_id("dry_wind") != null and TraitBook.by_id("nope") == null,
		"the pool holds six, found by id")


static func _families(t) -> void:
	var city := City.by_id(&"aldermere")
	var doubled := 0
	var clash := 0
	for s in 200:
		var ids := _ids(TraitBook.draw(s, 5, PackedStringArray(), city))
		var fams := {}
		for id in ids:
			var f := TraitBook.by_id(id).family
			if fams.has(f):
				doubled += 1
			fams[f] = true
		if ids.has("curfew") and ids.has("religious_night"):
			clash += 1
	t.check(doubled == 0, "no draw holds two traits of one family (%d)" % doubled)
	t.check(clash == 0, "no draw holds Curfew with Religious Night (%d)" % clash)


static func _filters(t) -> void:
	var city := City.by_id(&"aldermere")
	var fest := 0
	var temple := 0
	var bare_bad := 0
	var no_temple := StubCity.new()
	no_temple.marks = {&"market_square": Rect2(0, 0, 10, 10), &"bell_tower": Rect2(0, 0, 10, 10)}
	var bare := StubCity.new()
	for s in 200:
		if TraitBook.draw(s, 3, PackedStringArray(["gathers_square"]), city).any(func(d: TraitDef) -> bool: return d.id == "festival_night"):
			fest += 1
		if TraitBook.draw(s, 5, PackedStringArray(), no_temple).any(func(d: TraitDef) -> bool: return d.id == "religious_night"):
			temple += 1
		for d in TraitBook.draw(s, 5, PackedStringArray(), bare):
			if not d.needs.is_empty():
				bare_bad += 1
	t.check(fest == 0, "a gathers_square mission never draws Festival Night (%d)" % fest)
	t.check(temple == 0, "a town without a temple never draws Religious Night (%d)" % temple)
	t.check(bare_bad == 0, "a town with no landmarks draws only traits that need none (%d)" % bare_bad)
	t.check(TraitBook.draw(1, 5, PackedStringArray(), null).size() <= 2, "a null city is not an error")
	# The festival board mission carries both clash tags.
	var tags := TierBook.mission_tags("festival")
	t.check(tags.has("gathers_square") and tags.has("crowd_needed"), "the festival mission declares gathers_square and crowd_needed")
	var cf := 0
	for s in 200:
		if TraitBook.draw(s, 5, tags, city).any(func(d: TraitDef) -> bool: return d.id == "curfew"):
			cf += 1
	t.check(cf == 0, "and so never draws Curfew (%d)" % cf)


static func _stable(t) -> void:
	var city := City.by_id(&"aldermere")
	var tags := TierBook.mission_tags("bishop")
	var diff := 0
	for s in 50:
		if _ids(TraitBook.draw(s, 4, tags, city)) != _ids(TraitBook.draw(s, 4, tags, city)):
			diff += 1
	t.check(diff == 0, "a seed draws the same traits in the same order twice (%d differ)" % diff)
	var varies := false
	for id in MISSIONS:
		if _ids(TraitBook.draw(Descent.seed_for(0, id), 4, tags, city)) != _ids(TraitBook.draw(Descent.seed_for(1, id), 4, tags, city)):
			varies = true
	t.check(varies, "a counted night redraws: nights 0 and 1 differ for at least one mission")


## The wishes a built Aldermere crowd hears are the same whether or not the trait draw ran first.
static func _wishes_unmoved(t) -> void:
	var def := TierBook.board("warning")
	var env := EnvironmentField.new()
	var town := Town.new()
	town.build(env)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = City.current().map()
	var node := Node2D.new()
	var crowd := Crowd.new().setup(field, env, town, grid, node, 5)
	crowd.profile = def.response_profile(ResponseProfile.DEFAULT)
	crowd.spawn()
	var city := City.current()
	var diff := 0
	var heard := 0
	for s in 20:
		var plain := Descent.new().setup(def, s)
		plain.hear(crowd, town)
		var before := _wish_ids(plain)
		TraitBook.draw(s, 4, def.mission_tags, city)
		var after := Descent.new().setup(def, s)
		after.hear(crowd, town)
		heard += before.size()
		if before != _wish_ids(after):
			diff += 1
	t.check(heard > 0 and diff == 0, "the wishes heard are the same with or without the trait draw first (%d heard, %d differ)" % [heard, diff])
	crowd.clear()
	field.clear()
	field.free()
	env.clear()
	env.free()
	town.free()
	crowd.free()
	node.free()


static func _wish_ids(d: Descent) -> PackedStringArray:
	var out := PackedStringArray()
	for w in d.wishes:
		out.append(w.def.id)
	return out


static func _base_noop(t) -> void:
	var base := CivTrait.new()
	t.check(base.sign_scale(null, [], &"fire", false) == 1.0, "the base trait scales a sign by 1.0")
	var f := base.fire_scale()
	t.check(f.size() == 4 and f.values().all(func(v) -> bool: return v == 1.0), "and every fire factor by 1.0")
	base.gain = 9
	t.check(base.bonus() == 5, "bonus() caps at BONUS_CAP")
	base.gain = 3
	t.check(base.bonus() == 3 and base.music_mood() == &"", "bonus() below the cap is the gain; no mood")
	var d := TraitBook.by_id("curfew")
	t.check(d.make_trait() is CurfewTrait and d.make_trait().def == d, "TraitDef.make_trait() makes its script, holding the def")
