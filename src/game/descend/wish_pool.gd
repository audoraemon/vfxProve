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

## The tier each home mission is played at (spec §8): Tier 1's five, Tier 2's five. The god keys a route set is made of are the type's
## keys at this tier (GodTree.keys_for).
const HOME_TIER := {
	"warning": 1, "tax_collector": 1, "spoiled_harvest": 1, "lost_lamb": 1, "first_prayers": 1,
	"three_omens": 2, "feud": 2, "mask": 2, "usurper": 2, "trial": 2,
}

## The proof (SP-8, runs on GitHub, seeds 1-3): the god types that granted each wish on its home mission on all three seeds, the type's own
## policy pursuing the wish, in the probe (every type tried, run 47763684613) AND each confirm after it (47775347867, 47785859504, 47791338204, 47797454244) (a type that granted 3/3 in the probe
## alone and dropped in the confirm is a pair that flips is timing-sensitive, ruling P6). Each line ends with the home and K/3 per type, probe/c1/c2/c3/c4, - = not claimed in that run (death decree
## dominion passage ruin veil). A type not listed here has no route to the wish (Q6); a wish no type proves is in UNPROVEN. The table is also test_wish_pool's
## _routes_table.
const PROVEN := {
	"barn": "passage",  # feud dea0/-/-/-/- dec0/-/-/-/- dom0/-/-/-/- pas3/3/3/3/3 rui3/2/-/-/- vei0/-/-/-/-
	"child": "dominion",  # feud dea3/1/-/-/- dec3/3/2/-/- dom3/3/3/3/3 pas1/-/-/-/- rui1/-/-/-/- vei3/2/-/-/-
	"zealot": "",  # feud dea1/-/-/-/- dec1/-/-/-/- dom0/-/-/-/- pas0/-/-/-/- rui2/-/-/-/- vei3/2/-/-/-
	"abandoned_soul": "death decree passage",  # first_prayers dea3/3/3/3/3 dec3/3/3/3/3 dom3/3/3/0/- pas3/3/3/3/3 rui3/2/-/-/- vei3/2/-/-/-
	"answer_my_prayer": "death decree",  # first_prayers dea3/3/3/3/3 dec3/3/3/3/3 dom3/3/3/0/- pas3/2/-/-/- rui3/3/3/2/- vei3/0/-/-/-
	"divine_proof": "death decree",  # first_prayers dea3/3/3/3/3 dec3/3/3/3/3 dom0/-/-/-/- pas2/-/-/-/- rui3/3/3/2/- vei3/2/-/-/-
	"hidden_faith": "death",  # first_prayers dea3/3/3/3/3 dec1/-/-/-/- dom0/-/-/-/- pas3/3/3/3/2 rui3/3/3/2/- vei0/-/-/-/-
	"informer": "",  # first_prayers dea0/0/-/-/- dec1/2/-/-/- dom0/0/-/-/- pas0/1/-/-/- rui0/0/-/-/- vei1/0/-/-/-
	"shared_devotion": "",  # first_prayers dea0/-/-/-/- dec1/-/-/-/- dom1/1/-/-/- pas1/1/-/-/- rui1/1/-/-/- vei0/-/-/-/-
	"sign": "decree",  # first_prayers dea1/-/-/-/- dec3/3/3/3/3 dom3/3/3/0/- pas3/2/-/-/- rui3/2/-/-/- vei3/2/-/-/-
	"bailiff": "death dominion ruin veil",  # lost_lamb dea3/3/3/3/3 dec3/3/1/-/- dom3/3/3/3/3 pas2/-/-/-/- rui3/3/3/3/3 vei3/3/3/3/3
	"lamb_fearless": "death dominion passage ruin veil",  # lost_lamb dea3/3/3/3/3 dec2/-/-/-/- dom3/3/3/3/3 pas3/3/3/3/3 rui3/3/3/3/3 vei3/3/3/3/3
	"lamb_friend": "death dominion ruin veil",  # lost_lamb dea3/3/3/3/3 dec2/-/-/-/- dom3/3/3/3/3 pas3/3/3/2/- rui3/3/3/3/3 vei3/3/3/3/3
	"lamb_merciful": "passage",  # lost_lamb dea0/-/-/-/- dec0/-/-/-/- dom0/-/-/-/- pas3/3/3/3/3 rui0/-/-/-/- vei0/-/-/-/-
	"lamb_shelter": "death dominion passage ruin veil",  # lost_lamb dea3/3/3/3/3 dec3/3/2/-/- dom3/3/3/3/3 pas3/3/3/3/3 rui3/3/3/3/3 vei3/3/3/3/3
	"tax_collector": "death decree passage ruin veil",  # lost_lamb dea3/3/3/3/3 dec3/3/3/3/3 dom0/-/-/-/- pas3/3/3/3/3 rui3/3/3/3/3 vei3/3/3/3/3
	"bully": "passage",  # mask dea1/-/-/-/- dec0/-/-/-/- dom0/-/-/-/- pas3/3/3/3/3 rui2/-/-/-/- vei0/-/-/-/-
	"priest": "passage",  # mask dea1/-/-/-/- dec1/-/-/-/- dom3/3/3/3/0 pas3/3/3/3/3 rui1/-/-/-/- vei2/-/-/-/-
	"crown_shall_starve": "death decree dominion veil",  # spoiled_harvest dea3/3/3/3/3 dec3/3/3/3/3 dom3/3/3/3/3 pas3/3/0/-/- rui2/-/-/-/- vei3/3/3/3/3
	"farmers_prayer": "death decree dominion passage",  # spoiled_harvest dea3/3/3/3/3 dec3/3/3/3/3 dom3/3/3/3/3 pas3/3/3/3/3 rui3/3/2/-/- vei1/-/-/-/-
	"moneylender": "passage",  # spoiled_harvest dea0/-/-/-/- dec0/-/-/-/- dom0/-/-/-/- pas3/3/3/3/3 rui3/2/-/-/- vei0/-/-/-/-
	"neighbours": "decree dominion passage",  # spoiled_harvest dea0/-/-/-/- dec3/3/3/3/3 dom3/3/3/3/3 pas3/3/3/3/3 rui1/-/-/-/- vei0/-/-/-/-
	"rival_miller": "death decree passage veil",  # spoiled_harvest dea3/3/3/3/3 dec3/3/3/3/3 dom3/1/-/-/- pas3/3/3/3/3 rui3/3/3/0/- vei3/3/3/3/3
	"unseen_famine": "dominion veil",  # spoiled_harvest dea2/-/-/-/- dec3/0/-/-/- dom3/3/3/3/3 pas3/0/-/-/- rui0/-/-/-/- vei3/3/3/3/3
	"bloodless_rebellion": "dominion passage",  # tax_collector dea0/-/-/-/- dec1/-/-/-/- dom3/3/3/3/3 pas3/3/3/3/3 rui3/3/2/-/- vei0/-/-/-/-
	"broken_authority": "death decree dominion passage veil",  # tax_collector dea3/3/3/3/3 dec3/3/3/3/3 dom3/3/3/3/3 pas3/3/3/3/3 rui3/3/0/-/- vei3/3/3/3/3
	"brother": "dominion ruin",  # tax_collector dea0/-/-/-/- dec0/-/-/-/- dom3/3/3/3/3 pas1/-/-/-/- rui3/3/3/3/3 vei0/-/-/-/-
	"corrupt_collector": "dominion passage veil",  # tax_collector dea0/-/-/-/- dec0/-/-/-/- dom3/3/3/3/3 pas3/3/3/3/3 rui0/-/-/-/- vei3/3/3/3/3
	"merchant_plea": "death decree dominion veil",  # tax_collector dea3/3/3/3/3 dec3/3/3/3/3 dom3/3/3/3/3 pas3/3/3/1/- rui2/-/-/-/- vei3/3/3/3/3
	"poor_fortune": "death decree dominion passage veil",  # tax_collector dea3/3/3/3/3 dec3/3/3/3/3 dom3/3/3/3/3 pas3/3/3/3/3 rui3/2/-/-/- vei3/3/3/3/3
	"heretic": "dominion",  # three_omens dea3/3/3/2/- dec2/-/-/-/- dom3/3/3/3/3 pas1/-/-/-/- rui1/-/-/-/- vei1/-/-/-/-
	"sergeant": "",  # three_omens dea3/2/-/-/- dec3/3/1/-/- dom2/-/-/-/- pas3/3/2/-/- rui3/3/1/-/- vei3/3/3/2/-
	"family_out": "ruin",  # trial dea1/-/-/-/- dec0/-/-/-/- dom3/3/3/0/- pas3/3/2/-/- rui3/3/3/3/3 vei0/-/-/-/-
	"pressed": "ruin",  # usurper dea2/-/-/-/- dec1/-/-/-/- dom3/0/-/-/- pas1/-/-/-/- rui3/3/3/3/3 vei2/-/-/-/-
	"eyes_of_the_crown": "passage",  # warning dea3/0/-/-/- dec3/0/-/-/- dom0/-/-/-/- pas3/3/3/3/3 rui2/-/-/-/- vei3/3/0/-/-
	"family": "",  # warning dea0/-/-/-/- dec1/-/-/-/- dom0/-/-/-/- pas2/-/-/-/- rui1/-/-/-/- vei3/1/-/-/-
	"fathers_return": "veil",  # warning dea2/-/-/-/- dec3/0/-/-/- dom0/-/-/-/- pas3/0/-/-/- rui2/-/-/-/- vei3/3/3/3/3
	"peaceful_streets": "",  # warning dea0/-/-/-/- dec2/-/-/-/- dom0/-/-/-/- pas3/0/-/-/- rui2/-/-/-/- vei3/3/2/-/-
	"sacred_mercy": "death veil",  # warning dea3/3/3/3/3 dec3/1/-/-/- dom0/-/-/-/- pas3/0/-/-/- rui2/-/-/-/- vei3/3/3/3/3
	"unheard_omen": "",  # warning dea3/3/2/-/- dec3/0/-/-/- dom0/-/-/-/- pas2/-/-/-/- rui0/-/-/-/- vei3/3/2/-/-
	"watchtower": "",  # warning dea0/0/-/-/- dec0/0/-/-/- dom0/0/-/-/- pas2/3/-/-/- rui0/0/-/-/- vei0/0/-/-/-
}

## The wishes no god type granted on all three seeds: left out of all() (a wish nobody can grant is a hidden loss, R4) until a type proves one.
## find() and every() still know them, so --wishes= and the gate (wish_claims.gd) can try them again.
const UNPROVEN := ["zealot", "informer", "shared_devotion", "sergeant", "family", "peaceful_streets", "unheard_omen", "watchtower"]

## The pool, built once (the draw, the fallbacks and the Descent compare defs by identity, ruling C17).
static var _all: Array[WishDef] = []
## The unproven wishes (UNPROVEN), kept out of _all.
static var _unproven: Array[WishDef] = []
## A test's own list for nights of a mission id (register_for_test()).
static var _test := {}


## Every wish a night can draw: the 18 ordinary ones in WishBook.pool()'s order, then each family's, the two merged ids and the UNPROVEN left out.
static func all() -> Array[WishDef]:
	_build()
	var out: Array[WishDef] = []
	out.assign(_all)
	return out


## all() and the UNPROVEN wishes: the gate's list (it tries them again), and what find() searches.
static func every() -> Array[WishDef]:
	_build()
	var out: Array[WishDef] = []
	out.assign(_all)
	out.append_array(_unproven)
	return out


static func _build() -> void:
	if not _all.is_empty():
		return
	var made: Array[WishDef] = []
	made.append_array(WishBook.pool())
	for fam: String in MissionWishes.FAMILIES:
		made.append_array(MissionWishes.built(fam))
	for d in made:
		_apply_routes(d)
		if UNPROVEN.has(d.id):
			_unproven.append(d)
		else:
			_all.append(d)


## Q6: the routes a proof gives one wish: each old single-key or other set that lies inside one proven type's keys at the home tier stays (it
## claims no more than the type proved), and every proven type no kept set reaches gets one set of its keys at the home tier. A wish all six
## types prove, with no routes of its own, keeps none (any loadout reaches it). A wish with no proof is left as it was.
static func _apply_routes(d: WishDef) -> void:
	if not PROVEN.has(d.id) or not HOME_TIER.has(d.home):
		return
	var types: PackedStringArray = String(PROVEN[d.id]).split(" ", false)
	if types.is_empty():
		return
	if types.size() == GodTree.RING.size() and d.routes.is_empty():
		return
	var tier: int = HOME_TIER[d.home]
	var out: Array[PackedStringArray] = []
	var covered := {}
	for r in d.routes:
		for type in types:
			var keys := GodTree.keys_for(type, tier)
			var inside := not r.is_empty()
			for k in r:
				inside = inside and keys.has(k)
			if inside:
				out.append(r)
				covered[type] = true
				break
	for type in types:
		if not covered.has(type):
			out.append(GodTree.keys_for(type, tier))
	d.routes = out


## The def with this id (an alias resolves to its survivor); a test's registered def too; null for none.
static func find(id: String) -> WishDef:
	var want := String(ALIASES.get(id, id))
	for d in every():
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
