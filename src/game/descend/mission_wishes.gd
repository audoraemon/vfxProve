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
const ENABLED := {"warning": true, "tax_collector": false, "spoiled_harvest": false, "lost_lamb": false, "first_prayers": false}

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
			out.assign(_warning())
		"tax_collector":
			pass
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


# --- warning ---

## The Warning's five (spec §8.1), in the GDD's order. Each routes list is the proven starters of spec §8.1's Y and S cells (Veil, Ruin, Death,
## Passage, Decree, Dominion); empty is every starter pair.
static func _warning() -> Array[WishDef]:
	var out: Array[WishDef] = []
	out.append(_warning_def("unheard_omen", "Unheard Omen", "Let the omen go unheard", &"malice", 15, AtWinWish, {"rule": "no_toll"},
		"Stop every warning before the bell can toll"))
	var mercy := _warning_def("sacred_mercy", "Sacred Mercy", "Spare the Temple", &"devotion", 10, KeepPlaceWish,
		{"place": "temple", "label": "TEMPLE"}, "Keep the TEMPLE whole: no blow, fire or rot on it")
	mercy.keep = true
	out.append(mercy)
	var father := _warning_def("fathers_return", "A Father's Return", "Bring the watchman home", &"reunion", 15, WatchmanWish,
		{"mode": "home", "label": "FATHER"}, "Stop the FATHER's warning without killing him: he goes home")
	# Proven by tools/dev/wish_gate.sh (3/3): Veil and Decree and Death by the keeper route, Passage by the lift, Dominion by Discord. Ruin's keeper route won 2/3: not claimed.
	father.routes = [PackedStringArray(["doom"]), PackedStringArray(["blight"]), PackedStringArray(["deathmark"]), PackedStringArray(["raise"]),
		PackedStringArray(["skylift"]), PackedStringArray(["windfall"]), PackedStringArray(["noleave"]), PackedStringArray(["breath"]),
		PackedStringArray(["whisper"]), PackedStringArray(["discord"])]
	out.append(father)
	out.append(_warning_def("eyes_of_the_crown", "Eyes of the Crown", "Silence the Crown's eye", &"vengeance", 15, WatchmanWish,
		{"mode": "at_post", "label": "CROWN'S EYE"}, "Stop the CROWN'S EYE at his post, before he sets off"))
	var streets := _warning_def("peaceful_streets", "Peaceful Streets", "Keep the quiet streets in peace", &"salvation", 10, KeepQuarterWish,
		{"label": "QUIET STREETS"}, "Harm no house and kill no townsfolk in the QUIET STREETS")
	streets.keep = true
	out.append(streets)
	return out


## A Tier 1 candidate of `mission_id`'s own (no clashes: a family night's wishes are never drawn beside a tag).
static func _warning_def(id: String, title: String, text: String, category: StringName, reward: int, runner: GDScript, params: Dictionary,
		how: String) -> WishDef:
	var d := WishDef.make(id, text, category, reward, runner, params).with_how(how)
	d.title = title
	d.mission_id = "warning"
	if runner == AtWinWish:
		d.at_win = true
	return d
