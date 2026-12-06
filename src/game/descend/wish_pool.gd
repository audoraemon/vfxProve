class_name WishPool
extends RefCounted
## The one wish pool of every board night, Tier 1 to 5 (Shared Wish Pool spec §3, §4): the 18 ordinary wishes (WishBook.pool()) then each
## Tier 1 family's remaining candidates (MissionWishes.built()), 41 in all after the two merges. The draw: all() shuffled by its own RNG
## (night seed ^ POOL_SALT), then filtered by what the tier, the mission's tags, the loadout and the caps allow (ranked()); the night's
## picks go down that list, each compatible with the ones before (pick()).

## XORed into the night's wish seed for the ranking (like WishBook.TRAIT_SALT), so the ranking never moves another draw. The old
## MissionWishes.MISSION_SALT.
const POOL_SALT := 0x7A31

## Two wishes merged away (spec §3.1): the id still resolves, for `--wishes=` and old test call sites; a night never hears an alias.
const ALIASES := {"lamb_silent": "unheard_omen", "bread_for_the_poor": "lamb_shelter"}

## The caps a board mission's director gives (spec §5.2), keyed by the mission's base id (MissionBook.split_city()[0], so a Capital
## version gives the same). No other mission declares one: a mission-bound wish is heard only on its own mission.
const MISSION_CAPS := {
	"warning": ["watchmen"],
	"tax_collector": ["collectors", "debtors"],
	"spoiled_harvest": ["granaries", "reserve", "rival_mill"],
	"lost_lamb": ["charge"],
	"first_prayers": ["candidates", "shrine"],
}
## Every mission cap (MISSION_CAPS' values), so WishDef.general() can tell them from town caps.
const MISSION_CAP_WORDS := ["watchmen", "collectors", "debtors", "granaries", "reserve", "rival_mill", "charge", "candidates", "shrine"]
## The town caps (spec §5.1), read from the city and the mission def by caps().
const TOWN_CAPS := ["temple", "bell", "soldiers", "gates", "house", "tower", "barn", "mills", "clergy"]

## The role whose share of CitizenProfile.SHARES tells a city that deals by shares (Aldermere) has clergy.
const _CLERGY_ROLE := CitizenProfile.Role.CLERGY

## The pool, built once (the draw, the fallbacks and the Descent compare defs by identity, ruling C17).
static var _all: Array[WishDef] = []
## A test's own list for nights of a mission id (register_for_test()).
static var _test := {}


## Every wish of the pool: the 18 ordinary ones in WishBook.pool()'s order, then each family's, the two merged ids left out.
static func all() -> Array[WishDef]:
	if _all.is_empty():
		_all.append_array(WishBook.pool())
		for fam: String in MissionWishes.FAMILIES:
			_all.append_array(MissionWishes.built(fam))
	var out: Array[WishDef] = []
	out.assign(_all)
	return out


## The def with this id (an alias resolves to its survivor); a test's registered def too; null for none.
static func find(id: String) -> WishDef:
	var want := String(ALIASES.get(id, id))
	for d in all():
		if d.id == want:
			return d
	for fam: String in _test:
		for d: WishDef in _test[fam]:
			if d.id == want:
				return d
	return null


## The defs a night of `mission_id` draws from: a test's own list when one is registered (and not empty), else the pool.
static func for_mission(mission_id: String) -> Array[WishDef]:
	if _test.has(mission_id) and not (_test[mission_id] as Array).is_empty():
		var out: Array[WishDef] = []
		out.assign(_test[mission_id])
		return out
	return all()


## Tests only: `defs` are the draw's list for nights of `mission_id`; `[]` is no override.
static func register_for_test(mission_id: String, defs: Array) -> void:
	_test[mission_id] = defs


static func clear_test() -> void:
	_test.clear()


## Whether a test registered a list for `mission_id` (even an empty one: the old family lock's "none live").
static func test_registered(mission_id: String) -> bool:
	return _test.has(mission_id)


## The list a test registered for `mission_id`; empty for none.
static func test_defs(mission_id: String) -> Array:
	return _test.get(mission_id, [])


# --- caps ---

## The caps a night of `mission_id` has: the town's (from `city` and `def`, spec §5.1) then the mission's own (MISSION_CAPS). A cap no read
## can decide is left out of TOWN_CAPS: that wish's choose() decides late.
static func caps(mission_id: String, def: MissionDef, city: CityDef) -> PackedStringArray:
	var out := PackedStringArray()
	var st: Array[Dictionary] = city.structures() if city != null else []
	for c: String in TOWN_CAPS:
		if town_cap(c, def, city, st):
			out.append(c)
	for c: String in MISSION_CAPS.get(String(MissionBook.split_city(mission_id)[0]), []):
		out.append(c)
	return out


## One town cap: whether `city` (its structures `st`) and the mission `def` give it.
static func town_cap(cap: String, def: MissionDef, city: CityDef, st: Array[Dictionary]) -> bool:
	match cap:
		"temple":
			return _has_temple(st)
		"bell":
			return _has_bell(def)
		"soldiers":
			return _has_soldiers(city)
		"gates":
			return _has_gates(city)
		"house":
			return _has_house(st)
		"tower":
			return _has_tower(st)
		"barn":
			return _has_barn(st)
		"mills":
			return _has_mills(st)
		"clergy":
			return _has_clergy(city)
	return false


## A standing temple (PressedWish.temple_door, KeepPlaceWish "temple": a structure of role temple).
static func _has_temple(st: Array[Dictionary]) -> bool:
	for d in st:
		if d.role == &"temple":
			return true
	return false


## The night has a bell: the mission's town profile rings one (ResponseProfile.bell; Unprepared has none).
static func _has_bell(def: MissionDef) -> bool:
	if def == null:
		return ResponseProfile.for_tier(ResponseProfile.DEFAULT).bell
	return def.response_profile(ResponseProfile.DEFAULT).bell


## The city spawns soldiers (Crowd.soldiers: RescueWish, PunishWish, KeepAliveWish).
static func _has_soldiers(city: CityDef) -> bool:
	return city != null and city.soldiers() > 0


## The city has gates out of its walls (MercyWish.exits(), BailiffWish).
static func _has_gates(city: CityDef) -> bool:
	return city != null and not city.gate_exits().is_empty()


## A dwelling RuinWish.fits(s, "house") takes: a HOUSE-kind house of no art tag, or a townhouse.
static func _has_house(st: Array[Dictionary]) -> bool:
	for d in st:
		if d.role == &"house" and d.kind == Structure.Kind.HOUSE and d.tag in [&"", &"townhouse"]:
			return true
	return false


## A wall tower RuinWish.fits(s, "tower") takes: role tower, not the bell tower.
static func _has_tower(st: Array[Dictionary]) -> bool:
	for d in st:
		if d.role == &"tower" and d.tag != &"bell_tower":
			return true
	return false


## A tithe barn RuinWish.fits(s, "barn") takes: a farm HOUSE of no art tag.
static func _has_barn(st: Array[Dictionary]) -> bool:
	for d in st:
		if d.role == &"farm" and d.kind == Structure.Kind.HOUSE and d.tag == &"":
			return true
	return false


## One of the mills RivalWish draws (RivalWish.MILLS art tags).
static func _has_mills(st: Array[Dictionary]) -> bool:
	for d in st:
		if d.tag in RivalWish.MILLS:
			return true
	return false


## The city deals clergy: by its spawn_roles() (a job whose role is a cleric, with people in it), or, when it deals by shares
## (spawn_roles() empty: Aldermere), by CitizenProfile.SHARES.
static func _has_clergy(city: CityDef) -> bool:
	if city == null:
		return false
	var roles := city.spawn_roles()
	if roles.is_empty():
		for share: Array in CitizenProfile.SHARES:
			if share[0] == _CLERGY_ROLE and roundi(float(share[1]) * city.citizens()) > 0:
				return true
		return false
	for district: StringName in roles:
		for job: StringName in roles[district]:
			if int(roles[district][job]) > 0 and CitizenProfile.JOBS.has(job) and CitizenProfile.is_clergy(CitizenProfile.JOBS[job][0]):
				return true
	return false


# --- the draw ---

## `d` may be heard on this night: its min_tier is reached, no tag of the mission clashes, the loadout `powers` reaches it, the night has
## every cap it requires, it is not in `skip` (the shadows of the trait's first picks), and it is no trait's wish.
static func eligible(d: WishDef, tier: int, tags: PackedStringArray, powers: PackedStringArray, caps: PackedStringArray,
		skip: PackedStringArray) -> bool:
	if d.trait_id != "" or d.min_tier > tier or skip.has(d.id) or WishBook.clashes(d, tags) or not WishBook.routable(d, powers):
		return false
	for c in d.requires:
		if not caps.has(c):
			return false
	return true


## The eligible wishes in the night's order: the whole list shuffled by the pool's RNG first, then filtered, so the card (the allowed powers)
## and the night (the loadout) agree whenever the loadout reaches the card's wishes (ruling C17). `mission_id` names a test's own list (for_mission).
static func ranked(seed: int, tier: int, tags: PackedStringArray, powers: PackedStringArray, caps: PackedStringArray,
		skip: PackedStringArray, mission_id := "") -> Array[WishDef]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed ^ POOL_SALT
	var out: Array[WishDef] = []
	for d in WishBook.shuffled(for_mission(mission_id), rng):
		if eligible(d, tier, tags, powers, caps, skip):
			out.append(d)
	return out


## The first `count` of `order` that fit together: the first, then each next one compatible with every one already picked.
static func pick(order: Array[WishDef], count: int) -> Array[WishDef]:
	var out: Array[WishDef] = []
	for d in order:
		if out.size() >= count:
			break
		var fits := true
		for p in out:
			fits = fits and compatible(p, d)
		if fits:
			out.append(d)
	return out


## Another type, not both keep wishes, neither listing the other among its `shadows` (Wish Rework R7).
static func compatible(a: WishDef, b: WishDef) -> bool:
	if a.category == b.category or (a.keep and b.keep):
		return false
	return not a.shadows.has(b.id) and not b.shadows.has(a.id)
