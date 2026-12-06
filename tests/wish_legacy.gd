extends RefCounted
## The four defs the Shared Wish Pool changed under the family suites (SP-1), as they stood: runner tests that drive a run through the Lamb's
## shelter, the soldiers who hunt him, the bell's silent departure and the Harvest's poor house keep testing those runner modes. The
## runner modes stay (SP-2 keeps `shelter` and `poor_house` as aliases of `house`); the real defs' new data is checked in test_wish_pool.gd.
##   const Legacy := preload("res://tests/wish_legacy.gd")

static var _cache := {}


## The old def of `id`; any other id is the pool's.
static func find(id: String) -> WishDef:
	if _cache.has(id):
		return _cache[id]
	var d: WishDef = null
	match id:
		"lamb_silent":
			d = WishDef.make("lamb_silent", "Get him out before the bell tolls", &"devotion", 15, AtWinWish, {"rule": "no_toll"}) \
				.with_how("Get him out before the bell tolls")
			d.title = "A Silent Departure"
			d.at_win = true
			d.routes = _routes([["skylift"], ["whisper"], ["deathmark"], ["doom"]])
			d.absent = "the bell is not to be silenced tonight"
			d.mission_id = "lost_lamb"
		"lamb_shelter":
			d = _copy(WishPool.find("lamb_shelter"))
			d.text = "Keep the house that shelters him whole"
			d.params = {"place": "shelter", "label": "SHELTER"}
			d.how = "Leave his SHELTER whole: no blow, fire or rot on it"
			d.absent = "no house stands near his hiding place"
		"lamb_merciful":
			d = _copy(WishPool.find("lamb_merciful"))
			d.text = "Let no soldier die hunting him"
			d.params = {"group": "pursuers", "label": "HUNTER", "why_dead": "A soldier hunting him died"}
			d.how = "Get him out with no soldier killed"
			d.absent = "no soldier hunts him tonight"
		"bread_for_the_poor":
			d = WishDef.make("bread_for_the_poor", "Keep the poor house by the granary whole", &"salvation", 10, KeepPlaceWish,
				{"place": "poor_house", "label": "POOR HOUSE"}).with_how("Spoil the grain, but leave the POOR HOUSE by the granary whole")
			d.keep = true
			d.title = "Bread for the Poor"
			d.absent = "no poor house stands by a granary"
			d.mission_id = "spoiled_harvest"
		_:
			return WishPool.find(id)
	_cache[id] = d
	return d


static func _routes(sets: Array) -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	for s: Array in sets:
		out.append(PackedStringArray(s))
	return out


## A def with the same data as `d` (a test changes only the copy).
static func _copy(d: WishDef) -> WishDef:
	var c := WishDef.make(d.id, d.text, d.category, d.reward, d.runner, d.params.duplicate(), d.clashes.duplicate(), d.min_tier).with_how(d.how)
	c.routes = d.routes.duplicate()
	c.keep = d.keep
	c.at_win = d.at_win
	c.title = d.title
	c.mission_id = d.mission_id
	c.home = d.home
	c.requires = d.requires.duplicate()
	c.shadows = d.shadows.duplicate()
	c.absent = d.absent
	return c
