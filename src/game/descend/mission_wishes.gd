class_name MissionWishes
extends RefCounted
## The Tier 1 families' own wishes (Wish Rework spec §5): each of the five Tier 1 missions has five candidates, and a night of the family
## hears two of them and nothing from WishBook.pool(). Each mission's task fills its own branch of pool() and switches it on in ENABLED;
## until then no family night hears anything different (ruling C3, C8).

## XORed into the night's seed for the Tier 1 pick (WishPool.POOL_SALT is the same value; SP-3 retires this pick).
const MISSION_SALT := 0x7A31
## The Tier 1 families: mission ids.
const FAMILIES := ["warning", "tax_collector", "spoiled_harvest", "lost_lamb", "first_prayers"]
## Each family's live (hear on a Tier 1 night): switched on by the mission's own task, never before. Gone with the family lock (SP-3).
const ENABLED := {"warning": true, "tax_collector": true, "spoiled_harvest": true, "lost_lamb": true, "first_prayers": true}

## Each family's defs, built on first use (the defs are read-only: a test that edits one duplicates it first).
static var _built := {}


## `mission_id`'s own defs, in the GDD's order (the family's remaining ones after the two merges: warning 5, tax 5, harvest 4, lamb 4,
## prayers 5); a test's own list when one is registered (WishPool.register_for_test()).
static func pool(mission_id: String) -> Array[WishDef]:
	var out: Array[WishDef] = []
	if WishPool.test_registered(mission_id):
		out.assign(WishPool.test_defs(mission_id))
		return out
	out.assign(built(mission_id))
	return out


## `mission_id`'s own defs as built, whatever a test registered (WishPool.all() reads these, once).
static func built(mission_id: String) -> Array[WishDef]:
	var out: Array[WishDef] = []
	if _built.has(mission_id):
		out.assign(_built[mission_id])  # built once: the pick, the fallbacks and the Descent compare defs by identity (ruling C17)
		return out
	match mission_id:
		"warning":
			out.assign(_warning())
		"tax_collector":
			out.append_array(_tribute())
		"spoiled_harvest":
			out.assign(_harvest())
		"lost_lamb":
			out = _lamb()
		"first_prayers":
			out.assign(_prayers())
	if not out.is_empty():
		for d in out:
			d.home = mission_id
		_built[mission_id] = out.duplicate()
	return out


# --- first_prayers ---

## First Prayers' five (spec §8.5), in the GDD's order. P1 and P5 are always on offer; P3 needs a wonder (PrayersBoardDirector.WONDERS), so
## Dominion's starters (whisper, discord) cannot show one; P4 is drawn only on a night with five candidates (bind() fails on a smaller one).
static func _prayers() -> Array[WishDef]:
	var p3 := WishDef.make("divine_proof", "Show us one wonder together", &"ambition", 15, CandidateWish, {"mode": "group", "label": "DOUBTER"}) \
		.with_how("Show one wonder to two DOUBTERS at once").needs_caps(PackedStringArray(["candidates"]))
	p3.routes = _wonder_routes()
	var out: Array[WishDef] = [
		WishDef.make("answer_my_prayer", "Let the frightened man pray", &"salvation", 15, CandidateWish,
			{"mode": "one", "who": "afraid", "label": "MARKED AFRAID"}).with_how("Free the marked AFRAID man so he can pray").needs_caps(PackedStringArray(["candidates"])),
		WishDef.make("hidden_faith", "Keep our old shrine hidden", &"devotion", 10, HiddenFaithWish, {"place": "shrine", "label": "SHRINE"}) \
			.with_how("Let no Faithful see anyone go down, and leave the SHRINE whole").needs_caps(PackedStringArray(["shrine"])),
		p3,
		WishDef.make("shared_devotion", "Let the poor pray together", &"devotion", 15, CandidateWish,
			{"mode": "count", "count": 5, "label": "TO PRAY"}).with_how("Bring five of the poor to pray").needs_caps(PackedStringArray(["candidates"])),
		WishDef.make("abandoned_soul", "Bring the lost doubter to pray", &"reunion", 15, CandidateWish,
			{"mode": "one", "who": "lost", "label": "LOST DOUBTER"}).with_how("Bring the LOST DOUBTER to pray").needs_caps(PackedStringArray(["candidates"])),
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
	if WishPool.test_registered(mission_id):
		return not WishPool.test_defs(mission_id).is_empty()
	return bool(ENABLED.get(mission_id, false)) and not pool(mission_id).is_empty()


## A def of any family by id (the --wishes= flag); null for none.
static func find(id: String) -> WishDef:
	return WishPool.find(id)


## Tests only: `defs` are `mission_id`'s candidates and the family is live (WishPool keeps the list).
static func register_for_test(mission_id: String, defs: Array) -> void:
	WishPool.register_for_test(mission_id, defs)


static func clear_test() -> void:
	WishPool.clear_test()


## Every candidate the night's `powers` can reach (WishBook.routable(); empty powers keep all), in the pick's order: the family's whole pool is
## shuffled by the pick's RNG first, then the unreachable ones leave it, so the board card (which knows the starters) and the night agree
## whenever the loadout reaches the card's wishes (ruling C17). The pick and the fallbacks go down this list.
static func ranked(mission_id: String, seed: int, powers := PackedStringArray()) -> Array[WishDef]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed ^ MISSION_SALT
	var out: Array[WishDef] = []
	for d in WishBook.shuffled(pool(mission_id), rng):
		if WishBook.routable(d, powers):
			out.append(d)
	return out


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
	return WishPool.compatible(a, b)


# --- tax_collector ---

## The King's Tribute's five (spec §8.2, WR-6), in the GDD's order. `routes` are the starter sets a proof found for each (docs/KAK_Wish_Rework_Rulings.md).
static func _tribute() -> Array[WishDef]:
	var out: Array[WishDef] = []
	var poor := WishDef.make("poor_fortune", "Spare the poor man's coin", &"prosperity", 10, DebtorWish, {"pick": "poor", "label": "POOR MAN", "who": "poor man's", "thing": "house"}) \
		.with_how("Keep the collectors from the POOR MAN's door, and leave his house whole")
	poor.title = "A Poor Man's Fortune"
	poor.text = "Spare the poor man's coin, it is all he has"  # the wisher is a neighbour, not the debtor (spec §13, P2)
	poor.requires = PackedStringArray(["debtors"])
	poor.keep = true
	out.append(_of(poor))
	var corrupt := WishDef.make("corrupt_collector", "Drive the corrupt collector off his round", &"vengeance", 15, CollectorWish,
		{"mode": "abandon", "label": "CORRUPT COLLECTOR", "name": "corrupt collector"}) \
		.with_how("Drive the CORRUPT COLLECTOR off his round alive: banish, lead or sicken him")
	corrupt.title = "The Corrupt Collector"
	corrupt.text = "Drive the cruel collector from our street"
	corrupt.requires = PackedStringArray(["collectors"])
	corrupt.routes = [PackedStringArray(["blight"]), PackedStringArray(["skylift"]), PackedStringArray(["whisper"])]
	out.append(_of(corrupt))
	var merchant := WishDef.make("merchant_plea", "Spare the merchant's goods", &"prosperity", 10, DebtorWish, {"pick": "merchant", "label": "MERCHANT", "who": "merchant's", "thing": "shop"}) \
		.with_how("Keep the collectors from the MERCHANT's door, and leave his shop whole")
	merchant.title = "The Merchant's Plea"
	merchant.text = "Spare the merchant's goods, or his children starve"  # the wisher is a neighbour, not the merchant (spec §13, P2)
	merchant.requires = PackedStringArray(["debtors"])
	merchant.keep = true
	out.append(_of(merchant))
	var authority := WishDef.make("broken_authority", "Send the marked collector back empty-handed", &"malice", 15, CollectorWish,
		{"mode": "stopped", "label": "MARKED COLLECTOR", "name": "marked collector"}) \
		.with_how("Stop the marked COLLECTOR before he brings coin to the Treasury")
	authority.title = "Broken Authority"
	authority.text = "Let not one coin of ours reach the Treasury"
	authority.requires = PackedStringArray(["collectors"])
	out.append(_of(authority))
	var bloodless := WishDef.make("bloodless_rebellion", "Deny the tribute without a collector's death", &"freedom", 15, KeepAliveWish,
		{"group": "collectors", "after_win": true, "label": "COLLECTOR",
		"why_dead": "A collector died", "why_open": "The tribute was not denied with all three collectors alive"}) \
		.with_how("Deny the tribute with all three COLLECTORS alive")
	bloodless.title = "Bloodless Rebellion"
	bloodless.text = "Keep our coin, but let no man die for it"
	bloodless.requires = PackedStringArray(["collectors"])
	bloodless.keep = true
	bloodless.routes = [PackedStringArray(["skylift"]), PackedStringArray(["whisper"]), PackedStringArray(["blight"]), PackedStringArray(["ember"])]
	out.append(_of(bloodless))
	return out


## `d` as one of this family's: its mission id set.
static func _of(d: WishDef) -> WishDef:
	d.mission_id = "tax_collector"
	return d

# --- lost_lamb (WR-8; spec §8.4) --------------------------------------------------------------------------------------------------------------

## The Lost Lamb's five, in the GDD's order. `routes` are the powers with a proven route (spec §7.3; the table is in docs/KAK_Wish_Rework_Rulings.md).
static func _lamb() -> Array[WishDef]:
	var l1 := WishDef.make("lamb_friend", "Get his friend out of the town with him", &"freedom", 15, MercyWish, {"mode": "follow", "label": "FRIEND"}) \
		.with_how("His FRIEND follows him: get them both out alive")
	l1.title = "No One Left Behind"
	l1.absent = "no friend can stand beside him"
	l1.requires = PackedStringArray(["charge"])
	# The wisher is a neighbour of the widow, not her: "her house" (spec §13, P2). A Silent Departure merged into unheard_omen, bread_for_the_poor
	# into this one (spec §3.1); both ids live on as WishPool.ALIASES.
	var l3 := WishDef.make("lamb_shelter", "Spare the widow's house, it is all she has", &"prosperity", 10, KeepPlaceWish,
		{"place": "house", "label": "WIDOW'S HOUSE"}) \
		.with_how("Leave the WIDOW'S HOUSE whole: no blow, fire or rot on it")
	l3.title = "Shelter of the Forgotten"
	l3.keep = true
	l3.absent = "no house stands in the night's way"
	l3.requires = PackedStringArray(["house"])
	var l4 := WishDef.make("lamb_merciful", "My son serves with the soldiers. Let no soldier die", &"salvation", 10, KeepAliveWish,
		{"group": "soldiers", "label": "SOLDIER", "why_dead": "A soldier died"}) \
		.with_how("Kill no SOLDIER all night")
	l4.title = "The Merciful God"
	l4.keep = true
	l4.routes = _lamb_routes([["skylift"], ["whisper"], ["blight"]])
	l4.absent = "no soldier walks the town tonight"
	l4.requires = PackedStringArray(["soldiers"])
	l4.clashes = PackedStringArray(["kills_soldiers"])
	l4.shadows = PackedStringArray(["sergeant"])
	var l5 := WishDef.make("lamb_fearless", "Let him leave without the hounds behind him", &"freedom", 15, AtWinWish, {"rule": "no_pursuer"}) \
		.with_how("Have no one hunting him when he leaves")
	l5.title = "Freedom from Fear"
	l5.at_win = true
	l5.absent = "he is hunted by no one tonight"
	l5.requires = PackedStringArray(["charge"])
	var out: Array[WishDef] = [l1, l3, l4, l5]
	for d in out:
		d.mission_id = "lost_lamb"
	return out


## Route sets as typed arrays of key sets: [["skylift"], ["whisper"]] -> two sets of one key each.
static func _lamb_routes(sets: Array) -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	for s: Array in sets:
		out.append(PackedStringArray(s))
	return out


# --- spoiled_harvest ---------------------------------------------------------------------------------------------------------------------

static var _harvest_defs: Array[WishDef] = []

## The Broken Harvest's five (spec §8.3), in the GDD's order. `routes` empty until the proof (docs/KAK_Wish_Rework_Rulings.md) narrows them.
static func _harvest() -> Array[WishDef]:
	if not _harvest_defs.is_empty():
		return _harvest_defs  # built once: the pick, the fallbacks and the Descent compare defs by identity
	var miller := WishDef.make("rival_miller", "Be rid of the rival miller", &"ambition", 15, RivalWish,
		{"from": "miller", "label": "MILLER", "edge": true, "mill_label": "RIVAL MILL"}).with_how("Strike, burn or rot the RIVAL MILL, or be rid of its MILLER")
	miller.title = "The Rival Miller"
	miller.absent = "no rival mill or miller in town"
	miller.requires = PackedStringArray(["rival_mill", "mills"])
	var farmer := WishDef.make("farmers_prayer", "Let the farmer's granary stand", &"prosperity", 10, KeepPlaceWish,
		{"place": "granary", "label": "FARMER'S GRANARY"}).with_how("Spoil the crown's grain, but leave the FARMER'S GRANARY standing, unburned and unrotted")
	farmer.keep = true
	farmer.title = "The Farmer's Prayer"
	farmer.absent = "the farmer's granary is not there to keep"
	farmer.text = "Spare the farmer's granary, it feeds his family"  # the wisher is a neighbour, not the farmer (spec §13, P2)
	farmer.requires = PackedStringArray(["granaries"])
	var starve := WishDef.make("crown_shall_starve", "Let no load reach the Citadel", &"malice", 15, ReserveWish)\
		.with_how("Let no load reach the Citadel all night")
	starve.keep = true
	starve.title = "The Crown Shall Starve"
	starve.absent = "the crown's reserve is not there to starve"
	starve.shadows = PackedStringArray(["unseen_famine"])
	starve.text = "Let the crown go hungry, as we do"
	starve.requires = PackedStringArray(["reserve"])
	var famine := WishDef.make("unseen_famine", "Do it unseen, or they will punish us all", &"malice", 15, AtWinWish, {"rule": "unseen"})\
		.with_how("Win the night before the town rises in alarm")
	famine.at_win = true
	# Ruin's Smite is loud: the alarm reaches Local Emergency before the win (0/3, WR-7 gate); the other five prove 3/3
	famine.routes = [PackedStringArray(["doom", "blight"]), PackedStringArray(["skylift", "windfall"]), PackedStringArray(["noleave", "breath"]),
		PackedStringArray(["deathmark", "raise"]), PackedStringArray(["whisper", "discord"])]
	famine.title = "The Unseen Hand"
	famine.absent = "the night cannot be won unseen"
	famine.clashes = PackedStringArray(["wakes_town", "seen_goal"])
	famine.shadows = PackedStringArray(["crown_shall_starve"])
	_harvest_defs = [miller, farmer, starve, famine]
	var out := _harvest_defs
	for d in out:
		d.mission_id = "spoiled_harvest"
	return out

# --- warning ---

## The Warning's five (spec §8.1), in the GDD's order. Each routes list is the proven starters of spec §8.1's Y and S cells (Veil, Ruin, Death,
## Passage, Decree, Dominion); empty is every starter pair.
static func _warning() -> Array[WishDef]:
	var out: Array[WishDef] = []
	# The wish's voice (spec §13): the need of whoever prays, never a win condition; the how-line carries the condition.
	var omen := _warning_def("unheard_omen", "Unheard Omen", "Let the bell stay silent tonight", &"malice", 15, AtWinWish, {"rule": "no_toll"},
		"Win the night before the bell tolls")
	omen.requires = PackedStringArray(["bell"])
	omen.clashes = PackedStringArray(["wakes_town"])
	omen.absent = "the bell is not to be silenced tonight"
	out.append(omen)
	var mercy := _warning_def("sacred_mercy", "Sacred Mercy", "Spare the temple where I was wed", &"devotion", 10, KeepPlaceWish,
		{"place": "temple", "label": "TEMPLE"}, "Keep the TEMPLE whole: no blow, fire or rot on it")
	mercy.keep = true
	mercy.requires = PackedStringArray(["temple"])
	mercy.clashes = PackedStringArray(["burns_temple"])
	mercy.absent = "the town's temple is not there to keep"
	out.append(mercy)
	var father := _warning_def("fathers_return", "A Father's Return", "Bring the watchman home", &"reunion", 15, WatchmanWish,
		{"mode": "home", "label": "FATHER"}, "Stop the FATHER's warning without killing him: he goes home")
	# Proven by tools/dev/wish_gate.sh (3/3): Veil and Decree and Death by the keeper route, Passage by the lift, Dominion by Discord. Ruin's keeper route won 2/3: not claimed.
	father.requires = PackedStringArray(["watchmen"])
	father.routes = [PackedStringArray(["doom"]), PackedStringArray(["blight"]), PackedStringArray(["deathmark"]), PackedStringArray(["raise"]),
		PackedStringArray(["skylift"]), PackedStringArray(["windfall"]), PackedStringArray(["noleave"]), PackedStringArray(["breath"]),
		PackedStringArray(["whisper"]), PackedStringArray(["discord"])]
	out.append(father)
	var eyes := _warning_def("eyes_of_the_crown", "Eyes of the Crown", "Silence the Crown's eye", &"vengeance", 15, WatchmanWish,
		{"mode": "at_post", "label": "CROWN'S EYE"}, "Stop the CROWN'S EYE at his post, before he sets off")
	eyes.requires = PackedStringArray(["watchmen"])
	out.append(eyes)
	var streets := _warning_def("peaceful_streets", "Peaceful Streets", "Let our street sleep in peace", &"salvation", 10, KeepQuarterWish,
		{"label": "QUIET STREETS"}, "Harm no house and kill no townsfolk in the QUIET STREETS")
	streets.keep = true
	streets.absent = "no quiet street lies in the night's way"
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
