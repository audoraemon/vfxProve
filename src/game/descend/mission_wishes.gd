class_name MissionWishes
extends RefCounted
## The Tier 1 families' own wishes (Wish Rework spec §5): each of the five Tier 1 missions has five candidates, and a night of the family
## hears two of them and nothing from WishBook.pool(). Each mission's task fills its own branch of pool() and switches it on in ENABLED;
## until then no family night hears anything different (ruling C3, C8).

## XORed into the night's seed for the pick (like WishBook.TRAIT_SALT), so the pick never moves another draw.
const MISSION_SALT := 0x7A31
## The Tier 1 families: mission ids.
const FAMILIES := ["warning", "tax_collector", "spoiled_harvest", "lost_lamb", "first_prayers"]
## Each family's five are live (hear on a Tier 1 night): switched on by the mission's own task, never before.
const ENABLED := {"warning": false, "tax_collector": false, "spoiled_harvest": true, "lost_lamb": false, "first_prayers": false}

## A test's own candidates, mission id -> Array[WishDef] (register_for_test()); a mission in it is live whatever ENABLED says.
static var _test := {}


## `mission_id`'s candidates, in the GDD's order; empty until its task writes them.
static func pool(mission_id: String) -> Array[WishDef]:
	var out: Array[WishDef] = []
	if _test.has(mission_id):
		out.assign(_test[mission_id])
		return out
	match mission_id:
		"warning":
			pass
		"tax_collector":
			pass
		"spoiled_harvest":
			out.assign(_harvest())
		"lost_lamb":
			pass
		"first_prayers":
			pass
	return out


## A Tier 1 night of this mission hears its own wishes, and none from the pool.
static func has(mission_id: String) -> bool:
	if _test.has(mission_id):
		return not (_test[mission_id] as Array).is_empty()
	return bool(ENABLED.get(mission_id, false)) and not pool(mission_id).is_empty()


## A def of any family by id (the --wishes= flag); null for none.
static func find(id: String) -> WishDef:
	for fam: String in FAMILIES:
		for d in pool(fam):
			if d.id == id:
				return d
	for fam: String in _test:
		for d: WishDef in _test[fam]:
			if d.id == id:
				return d
	return null


## Tests only: `defs` are `mission_id`'s candidates and the family is live.
static func register_for_test(mission_id: String, defs: Array) -> void:
	_test[mission_id] = defs


static func clear_test() -> void:
	_test.clear()


## Every candidate the night's `powers` can reach (WishBook.routable(); empty powers keep all), shuffled by the pick's RNG: the order the pick
## and the fallbacks go down.
static func ranked(mission_id: String, seed: int, powers := PackedStringArray()) -> Array[WishDef]:
	var keep: Array[WishDef] = []
	for d in pool(mission_id):
		if WishBook.routable(d, powers):
			keep.append(d)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed ^ MISSION_SALT
	return WishBook.shuffled(keep, rng)


## The two wishes a night hears (spec §5.3), defs only, so the board card shows the same: the first of the ranked list, then the first after
## it that is compatible with it. Fewer when none is.
static func pick(mission_id: String, seed: int, powers := PackedStringArray()) -> Array[WishDef]:
	var order := ranked(mission_id, seed, powers)
	var out: Array[WishDef] = []
	if order.is_empty():
		return out
	out.append(order[0])
	for i in range(1, order.size()):
		if compatible(order[0], order[i]):
			out.append(order[i])
			break
	return out


## Another type, not both keep wishes, neither listing the other among its `shadows`.
static func compatible(a: WishDef, b: WishDef) -> bool:
	if a.category == b.category or (a.keep and b.keep):
		return false
	return not a.shadows.has(b.id) and not b.shadows.has(a.id)


# --- spoiled_harvest ---------------------------------------------------------------------------------------------------------------------

static var _harvest_defs: Array[WishDef] = []

## The Broken Harvest's five (spec §8.3), in the GDD's order. `routes` empty until the proof (docs/KAK_Wish_Rework_Rulings.md) narrows them.
static func _harvest() -> Array[WishDef]:
	if not _harvest_defs.is_empty():
		return _harvest_defs  # built once: the pick, the fallbacks and the Descent compare defs by identity
	var bread := WishDef.make("bread_for_the_poor", "Keep the poor house by the granary whole", &"salvation", 10, KeepPlaceWish,
		{"place": "poor_house", "label": "POOR HOUSE"}).with_how("Spoil the grain, but leave the POOR HOUSE by the granary whole")
	bread.keep = true
	bread.title = "Bread for the Poor"
	bread.absent = "no poor house stands by a granary"
	var miller := WishDef.make("rival_miller", "Be rid of the rival miller", &"ambition", 15, RivalWish,
		{"from": "miller", "label": "MILLER", "edge": true, "mill_label": "RIVAL MILL"}).with_how("Strike, burn or rot the RIVAL MILL, or be rid of its MILLER")
	miller.title = "The Rival Miller"
	miller.absent = "no rival mill or miller in town"
	var farmer := WishDef.make("farmers_prayer", "Let the farmer's granary stand", &"prosperity", 10, KeepPlaceWish,
		{"place": "granary", "label": "FARMER'S GRANARY"}).with_how("Spoil the crown's grain, but leave the FARMER'S GRANARY standing, unburned and unrotted")
	farmer.keep = true
	farmer.title = "The Farmer's Prayer"
	farmer.absent = "the farmer's granary is not there to keep"
	var starve := WishDef.make("crown_shall_starve", "Let no load reach the Citadel", &"malice", 15, ReserveWish)\
		.with_how("Let no load reach the Citadel all night")
	starve.keep = true
	starve.title = "The Crown Shall Starve"
	starve.absent = "the crown's reserve is not there to starve"
	starve.shadows = PackedStringArray(["unseen_famine"])
	var famine := WishDef.make("unseen_famine", "Starve the crown unseen", &"malice", 15, AtWinWish, {"rule": "unseen"})\
		.with_how("Spoil the reserve before the town rises in alarm")
	famine.at_win = true
	# Ruin's Smite is loud: the alarm reaches Local Emergency before the win (0/3, WR-7 gate); the other five prove 3/3
	famine.routes = [PackedStringArray(["doom", "blight"]), PackedStringArray(["skylift", "windfall"]), PackedStringArray(["noleave", "breath"]),
		PackedStringArray(["deathmark", "raise"]), PackedStringArray(["whisper", "discord"])]
	famine.title = "An Unseen Famine"
	famine.shadows = PackedStringArray(["crown_shall_starve"])
	_harvest_defs = [bread, miller, farmer, starve, famine]
	var out := _harvest_defs
	for d in out:
		d.mission_id = "spoiled_harvest"
	return out
