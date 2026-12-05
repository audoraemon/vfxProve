extends RefCounted
## Wish Rework WR-1 (spec §3): every wish carries one of the eight types in WishDef.category, the old `kind` string is gone, and
## the pool keeps its order and its tier lists (nothing a night hears moved).

const ORDINARY := {
	"moneylender": &"malice", "watchtower": &"malice", "tax_collector": &"vengeance", "informer": &"vengeance",
	"child": &"salvation", "brother": &"freedom", "sign": &"devotion", "family": &"devotion", "bailiff": &"prosperity",
	"neighbours": &"devotion", "bully": &"freedom", "pressed": &"freedom", "barn": &"malice", "sergeant": &"vengeance",
	"heretic": &"salvation", "family_out": &"salvation", "zealot": &"vengeance", "priest": &"devotion",
}

const TRAITS := {
	"festival_night": {"festival_ruin": &"malice", "festival_master": &"ambition", "festival_lovers": &"reunion"},
	"curfew": {"curfew_breaker": &"freedom", "curfew_window": &"devotion", "curfew_captain": &"vengeance"},
	"religious_night": {"religious_listeners": &"devotion", "religious_preacher": &"vengeance", "religious_accused": &"salvation"},
	"thunderstorm": {"storm_bailiff": &"prosperity", "storm_husband": &"reunion", "storm_steward": &"vengeance"},
	"dry_wind": {"wind_row": &"malice", "wind_blamed": &"salvation", "wind_warden": &"ambition"},
	"bell_repair": {"bell_scaffold": &"malice", "bell_workers": &"freedom", "bell_metal": &"prosperity"},
}

## pool() as it stood before WR-1.
const POOL_IDS := ["moneylender", "watchtower", "tax_collector", "informer", "child", "brother", "sign", "family", "bailiff",
	"neighbours", "bully", "pressed", "barn", "sergeant", "heretic", "family_out", "zealot", "priest"]
## pool_for(t) as it stood before WR-1, t = 1..5.
const TIER_IDS := {
	1: ["moneylender", "watchtower", "tax_collector", "informer", "child", "brother", "sign", "family", "bailiff", "neighbours"],
	2: ["moneylender", "watchtower", "tax_collector", "informer", "child", "brother", "sign", "family", "bailiff", "neighbours",
		"bully", "pressed"],
	3: ["moneylender", "watchtower", "tax_collector", "informer", "child", "brother", "sign", "family", "bailiff", "neighbours",
		"bully", "pressed", "barn", "sergeant"],
	4: ["moneylender", "watchtower", "tax_collector", "informer", "child", "brother", "sign", "family", "bailiff", "neighbours",
		"bully", "pressed", "barn", "sergeant", "heretic", "family_out"],
	5: POOL_IDS,
}


static func run(t) -> void:
	_every_def_typed(t)
	_pool_order(t)
	_type_names(t)


static func _ids(defs: Array[WishDef]) -> Array:
	var out := []
	for d in defs:
		out.append(d.id)
	return out


static func _every_def_typed(t) -> void:
	var seen := 0
	for d in WishBook.pool():
		seen += 1
		t.check(d.category in WishDef.CATEGORIES and ORDINARY.has(d.id) and d.category == ORDINARY[d.id],
			"%s is %s (spec §3.2)" % [d.id, ORDINARY.get(d.id, "?")])
	t.check(seen == 18 and ORDINARY.size() == 18, "eighteen ordinary wishes")
	var traits := 0
	for tid: String in TRAITS:
		var want: Dictionary = TRAITS[tid]
		var defs := WishBook.trait_pool(tid)
		t.check(defs.size() == 3, "%s has three wishes" % tid)
		for d in defs:
			traits += 1
			t.check(d.category in WishDef.CATEGORIES and want.get(d.id) == d.category, "%s is %s (spec §3.3)" % [d.id, want.get(d.id, "?")])
	t.check(traits == 18, "eighteen trait wishes")


static func _pool_order(t) -> void:
	t.check(_ids(WishBook.pool()) == POOL_IDS, "pool() keeps its order and its 18 wishes")
	for tier in range(1, 6):
		t.check(_ids(WishBook.pool_for(tier)) == TIER_IDS[tier], "pool_for(%d) is today's list" % tier)


static func _type_names(t) -> void:
	var names := {&"salvation": "Salvation", &"vengeance": "Vengeance", &"prosperity": "Prosperity", &"freedom": "Freedom",
		&"ambition": "Ambition", &"reunion": "Reunion", &"devotion": "Devotion", &"malice": "Malice"}
	t.check(WishDef.CATEGORIES.size() == 8, "eight types")
	for c: StringName in names:
		var d := WishDef.make("x", "x", c, 5, SignWish)
		t.check(d.type_name() == names[c], "%s reads %s" % [c, names[c]])
