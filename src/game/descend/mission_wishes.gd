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
const ENABLED := {"warning": false, "tax_collector": true, "spoiled_harvest": false, "lost_lamb": false, "first_prayers": false}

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
			out.append_array(_tribute())
		"spoiled_harvest":
			pass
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


# --- tax_collector ---

## The King's Tribute's five (spec §8.2, WR-6), in the GDD's order. `routes` are the starter sets a proof found for each (docs/KAK_Wish_Rework_Rulings.md).
static func _tribute() -> Array[WishDef]:
	var out: Array[WishDef] = []
	var poor := WishDef.make("poor_fortune", "Spare the poor man's coin", &"prosperity", 10, DebtorWish, {"pick": "poor", "label": "POOR MAN", "who": "poor man's", "thing": "house"}) 		.with_how("Keep the collectors from the POOR MAN's door, and leave his house whole")
	poor.title = "A Poor Man's Fortune"
	poor.keep = true
	out.append(_of(poor))
	var corrupt := WishDef.make("corrupt_collector", "Drive the corrupt collector off his round", &"vengeance", 15, CollectorWish,
		{"mode": "abandon", "label": "CORRUPT COLLECTOR", "name": "corrupt collector"}) 		.with_how("Drive the CORRUPT COLLECTOR off his round alive: banish, lead or sicken him")
	corrupt.title = "The Corrupt Collector"
	corrupt.routes = [PackedStringArray(["blight"]), PackedStringArray(["skylift"]), PackedStringArray(["whisper"])]
	out.append(_of(corrupt))
	var merchant := WishDef.make("merchant_plea", "Spare the merchant's goods", &"prosperity", 10, DebtorWish, {"pick": "merchant", "label": "MERCHANT", "who": "merchant's", "thing": "shop"}) 		.with_how("Keep the collectors from the MERCHANT's door, and leave his shop whole")
	merchant.title = "The Merchant's Plea"
	merchant.keep = true
	out.append(_of(merchant))
	var authority := WishDef.make("broken_authority", "Send the marked collector back empty-handed", &"malice", 15, CollectorWish,
		{"mode": "stopped", "label": "MARKED COLLECTOR", "name": "marked collector"}) 		.with_how("Stop the marked COLLECTOR before he brings coin to the Treasury")
	authority.title = "Broken Authority"
	out.append(_of(authority))
	var bloodless := WishDef.make("bloodless_rebellion", "Deny the tribute without a collector's death", &"freedom", 15, KeepAliveWish,
		{"group": "collectors", "after_win": true, "label": "COLLECTOR",
		"why_dead": "A collector died", "why_open": "The tribute was not denied with all three collectors alive"}) 		.with_how("Deny the tribute with all three COLLECTORS alive")
	bloodless.title = "Bloodless Rebellion"
	bloodless.keep = true
	bloodless.routes = [PackedStringArray(["skylift"]), PackedStringArray(["whisper"]), PackedStringArray(["blight"]), PackedStringArray(["ember"])]
	out.append(_of(bloodless))
	return out


## `d` as one of this family's: its mission id set.
static func _of(d: WishDef) -> WishDef:
	d.mission_id = "tax_collector"
	return d
