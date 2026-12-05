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
const ENABLED := {"warning": false, "tax_collector": false, "spoiled_harvest": false, "lost_lamb": false, "first_prayers": true}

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
			pass
		"lost_lamb":
			pass
		"first_prayers":
			out.assign(_prayers())
	return out


# --- first_prayers ---

## First Prayers' five (spec §8.5), in the GDD's order. P1 and P5 are always on offer; P3 needs a wonder (PrayersBoardDirector.WONDERS), so
## Dominion's starters (whisper, discord) cannot show one; P4 is drawn only on a night with five candidates (bind() fails on a smaller one).
static func _prayers() -> Array[WishDef]:
	var p3 := WishDef.make("divine_proof", "Show us one wonder together", &"ambition", 15, CandidateWish, {"mode": "group", "label": "DOUBTER"}) \
		.with_how("Show one wonder to two DOUBTERS at once")
	p3.routes = _wonder_routes()
	var out: Array[WishDef] = [
		WishDef.make("answer_my_prayer", "Let the frightened man pray", &"salvation", 15, CandidateWish,
			{"mode": "one", "who": "afraid", "label": "MARKED AFRAID"}).with_how("Free the marked AFRAID man so he can pray"),
		WishDef.make("hidden_faith", "Keep our old shrine hidden", &"devotion", 10, HiddenFaithWish, {"place": "shrine", "label": "SHRINE"}) \
			.with_how("Let no Faithful see anyone go down, and leave the SHRINE whole"),
		p3,
		WishDef.make("shared_devotion", "Let the poor pray together", &"devotion", 15, CandidateWish,
			{"mode": "count", "count": 5, "label": "TO PRAY"}).with_how("Bring five of the poor to pray"),
		WishDef.make("abandoned_soul", "Bring the lost doubter to pray", &"reunion", 15, CandidateWish,
			{"mode": "one", "who": "lost", "label": "LOST DOUBTER"}).with_how("Bring the LOST DOUBTER to pray"),
	]
	out[1].keep = true
	# P4's proven gods (the wish gate, seeds with three doubters): Ruin, Passage and Dominion win it 3/3; Death, Decree and Veil do not.
	var p4_routes: Array[PackedStringArray] = []
	for key: String in ["smite", "ember", "skylift", "windfall", "whisper", "discord"]:
		p4_routes.append(PackedStringArray([key]))
	out[3].routes = p4_routes
	var titles := ["Answer My Prayer", "The Hidden Faith", "Divine Proof", "Shared Devotion", "The Abandoned Soul"]
	for i in out.size():
		out[i].title = titles[i]
		out[i].mission_id = "first_prayers"
	out[3].absent = "five of the poor are not in need tonight"  # P4 is heard only on a night with five candidates
	return out


## Every power that makes a wonder in First Prayers (PrayersBoardDirector.WONDERS): one set each, so a night with none of them (Dominion) never draws P3.
static func _wonder_routes() -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	for key: String in PrayersBoardDirector.WONDERS:
		out.append(PackedStringArray([key]))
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
