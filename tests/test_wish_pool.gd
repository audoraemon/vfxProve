extends RefCounted
## Shared Wish Pool SP-1 (spec §3, §4, §5, §13): the merged data (41 wishes, 24 general and 17 mission-bound), the aliases, every row of the table,
## the caps a city and a mission give, and the caps' honesty against the live town. SP-3 adds the draw's own checks: mission-bound wishes stay home,
## compatible picks on every tier, the salts, the bind fallback and forced ids on any tier, and that Tier 1 hears the general wishes.

const WishBookT := preload("res://tests/test_wish_types.gd")
const Wishes := preload("res://tests/test_wishes.gd")
const MW := preload("res://tests/test_mission_wishes.gd")

## One literal table of the pool (spec §3.2): id -> [type, reward, runner, requires, clashes, min_tier, home].
static func _table() -> Dictionary:
	var none := []
	return {
		# the 18 ordinary wishes
		"moneylender": [&"malice", 10, RuinWish, ["house"], ["spares_houses"], 1, "spoiled_harvest"],
		"watchtower": [&"malice", 15, RuinWish, ["tower"], none, 1, "warning"],
		"tax_collector": [&"vengeance", 10, PunishWish, none, ["hunts_tax_collector"], 1, "lost_lamb"],
		"informer": [&"vengeance", 15, PunishWish, none, ["hunts_informer"], 1, "first_prayers"],
		"child": [&"salvation", 15, RescueWish, ["soldiers"], ["unaware_town"], 1, "feud"],
		"brother": [&"freedom", 10, MercyWish, ["gates"], ["shuts_gates"], 1, "tax_collector"],
		"sign": [&"devotion", 5, SignWish, none, none, 1, "first_prayers"],
		"family": [&"devotion", 10, FamilyWish, none, none, 1, "warning"],
		"bailiff": [&"prosperity", 15, BailiffWish, none, none, 1, "lost_lamb"],
		"neighbours": [&"devotion", 10, NeighboursWish, none, none, 1, "spoiled_harvest"],
		"bully": [&"freedom", 10, FrightWish, none, ["unaware_town"], 2, "mask"],
		"pressed": [&"freedom", 15, PressedWish, ["soldiers"], ["unaware_town", "razes_barracks"], 2, "usurper"],
		"barn": [&"malice", 10, RuinWish, ["barn"], ["razes_bread"], 3, "feud"],
		"sergeant": [&"vengeance", 15, PunishWish, ["soldiers"], none, 3, "three_omens"],
		"heretic": [&"salvation", 15, PressedWish, ["temple"], ["burns_temple", "unaware_town"], 4, "three_omens"],
		"family_out": [&"salvation", 15, MercyWish, ["gates"], ["shuts_gates"], 4, "trial"],
		"zealot": [&"vengeance", 15, PunishWish, ["clergy"], none, 5, "feud"],
		"priest": [&"devotion", 15, NeighboursWish, ["clergy"], none, 5, "mask"],
		# the Tier 1 candidates made general (6)
		"unheard_omen": [&"malice", 15, AtWinWish, ["bell"], ["wakes_town"], 1, "warning"],
		"sacred_mercy": [&"devotion", 10, KeepPlaceWish, ["temple"], ["burns_temple"], 1, "warning"],
		"peaceful_streets": [&"salvation", 10, KeepQuarterWish, none, none, 1, "warning"],
		"unseen_famine": [&"malice", 15, AtWinWish, none, ["wakes_town", "seen_goal"], 1, "spoiled_harvest"],
		"lamb_shelter": [&"prosperity", 10, KeepPlaceWish, ["house"], none, 1, "lost_lamb"],
		"lamb_merciful": [&"salvation", 10, KeepAliveWish, ["soldiers"], ["kills_soldiers"], 1, "lost_lamb"],
		# the mission-bound candidates (17)
		"fathers_return": [&"reunion", 15, WatchmanWish, ["watchmen"], none, 1, "warning"],
		"eyes_of_the_crown": [&"vengeance", 15, WatchmanWish, ["watchmen"], none, 1, "warning"],
		"poor_fortune": [&"prosperity", 10, DebtorWish, ["debtors"], none, 1, "tax_collector"],
		"corrupt_collector": [&"vengeance", 15, CollectorWish, ["collectors"], none, 1, "tax_collector"],
		"merchant_plea": [&"prosperity", 10, DebtorWish, ["debtors"], none, 1, "tax_collector"],
		"broken_authority": [&"malice", 15, CollectorWish, ["collectors"], none, 1, "tax_collector"],
		"bloodless_rebellion": [&"freedom", 15, KeepAliveWish, ["collectors"], none, 1, "tax_collector"],
		"rival_miller": [&"ambition", 15, RivalWish, ["rival_mill", "mills"], none, 1, "spoiled_harvest"],
		"farmers_prayer": [&"prosperity", 10, KeepPlaceWish, ["granaries"], none, 1, "spoiled_harvest"],
		"crown_shall_starve": [&"malice", 15, ReserveWish, ["reserve"], none, 1, "spoiled_harvest"],
		"lamb_friend": [&"freedom", 15, MercyWish, ["charge"], none, 1, "lost_lamb"],
		"lamb_fearless": [&"freedom", 15, AtWinWish, ["charge"], none, 1, "lost_lamb"],
		"answer_my_prayer": [&"salvation", 15, CandidateWish, ["candidates"], none, 1, "first_prayers"],
		"hidden_faith": [&"devotion", 10, HiddenFaithWish, ["shrine"], none, 1, "first_prayers"],
		"divine_proof": [&"ambition", 15, CandidateWish, ["candidates"], none, 1, "first_prayers"],
		"shared_devotion": [&"devotion", 15, CandidateWish, ["candidates"], none, 1, "first_prayers"],
		"abandoned_soul": [&"reunion", 15, CandidateWish, ["candidates"], none, 1, "first_prayers"],
	}


## The wish's voice (spec §13) after P2's pronoun check against each runner's wisher: id -> [text, how or ""] ("" keeps today's).
const VOICE := {
	"unheard_omen": ["Let the bell stay silent tonight", "Win the night before the bell tolls"],
	"sacred_mercy": ["Spare the temple where I was wed", "Keep the TEMPLE whole: no blow, fire or rot on it"],
	"peaceful_streets": ["Let our street sleep in peace", "Harm no house and kill no townsfolk in the QUIET STREETS"],
	"unseen_famine": ["Do it unseen, or they will punish us all", "Win the night before the town rises in alarm"],
	"lamb_shelter": ["Spare the widow's house, it is all she has", "Leave the WIDOW'S HOUSE whole: no blow, fire or rot on it"],
	"lamb_merciful": ["My son serves with the soldiers. Let no soldier die", "Kill no SOLDIER all night"],
	"bailiff": ["Keep the bailiff from my door", ""],
	"pressed": ["Free my son from the press gang", ""],
	"bully": ["Scare off the bully, but do not hurt him", ""],
	"informer": ["Kill the informer, and let no one see", ""],
	"poor_fortune": ["Spare our poor neighbour's coin, it is all he has", ""],
	"merchant_plea": ["Spare the merchant's goods, or his children starve", ""],
	"corrupt_collector": ["Drive the cruel collector from our street", ""],
	"broken_authority": ["Let not one coin of ours reach the Treasury", ""],
	"bloodless_rebellion": ["Keep our coin, but let no man die for it", ""],
	"crown_shall_starve": ["Let the crown go hungry, as we do", ""],
	"farmers_prayer": ["Spare the farmer's granary, it feeds his family", ""],
	"lamb_fearless": ["Let him leave without the hounds behind him", ""],
}

## The director accessors each mission cap's wishes read (spec §5.2), checked by name on a fresh director.
const CAP_ACCESSORS := {
	"watchmen": ["stars_total", "star_stopped", "watchman", "released", "post_of"],
	"collectors": ["collectors"],
	"debtors": ["houses", "due"],
	"granaries": ["granaries", "ruined"],
	"reserve": ["secured", "attainable"],
	"rival_mill": [],
	"charge": ["acolyte", "hide_spot", "pursuing", "seized"],
	"candidates": ["candidates"],
	"shrine": ["shrine", "report_started"],
}


static func run(t) -> void:
	_pool_shape(t)
	_routes_table(t)
	_aliases(t)
	_table_rows(t)
	_voice(t)
	_homes(t)
	_family_lists(t)
	_pool_for(t)
	_cap_words(t)
	_director_accessors(t)
	_eligible_and_pick(t)
	_town_caps_honest(t)
	_bell_cap(t)
	_caps_agree_card(t)
	_bound_stays_home(t)
	_compatible_every_tier(t)
	_salts(t)
	_bind_fallback_any_tier(t)
	_forced_any_tier(t)
	_tier1_hears_general(t)
	_clash_table(t)
	_hostable_missions_tagged(t)
	_hunt_tags(t)


## SP-8's proof (spec §8, Q6), the probe run with every god type tried, seeds 1-3: id -> [home, the types that granted it 3/3 in the probe and every confirm, K per type probe/c1/c2/c3/c4].
## WishPool.PROVEN must say the same, and the routes it makes must reach exactly those types.
const _ROUTES := {
	"barn": ["feud", "passage ruin", "dea0/3 dec0/3 dom0/3 pas15/15 rui5/6 vei0/3"],
	"child": ["feud", "decree dominion veil", "dea4/6 dec8/9 dom15/15 pas1/3 rui1/3 vei5/6"],
	"zealot": ["feud", "veil", "dea1/3 dec1/3 dom0/3 pas0/3 rui2/3 vei5/6"],
	"abandoned_soul": ["first_prayers", "death decree passage ruin veil", "dea15/15 dec15/15 dom9/12 pas15/15 rui5/6 vei5/6"],
	"answer_my_prayer": ["first_prayers", "death decree passage ruin", "dea15/15 dec15/15 dom9/12 pas5/6 rui11/12 vei3/6"],
	"divine_proof": ["first_prayers", "death decree ruin veil", "dea15/15 dec15/15 dom0/3 pas2/3 rui11/12 vei5/6"],
	"hidden_faith": ["first_prayers", "death passage ruin", "dea15/15 dec1/3 dom0/3 pas14/15 rui11/12 vei0/3"],
	"informer": ["first_prayers", "", "dea0/6 dec3/6 dom0/6 pas1/6 rui0/6 vei1/6"],
	"shared_devotion": ["first_prayers", "", "dea0/3 dec1/3 dom2/6 pas2/6 rui2/6 vei0/3"],
	"sign": ["first_prayers", "decree passage ruin veil", "dea1/3 dec15/15 dom9/12 pas5/6 rui5/6 vei5/6"],
	"bailiff": ["lost_lamb", "death dominion ruin veil", "dea15/15 dec7/9 dom15/15 pas2/3 rui15/15 vei15/15"],
	"lamb_fearless": ["lost_lamb", "death dominion passage ruin veil", "dea15/15 dec2/3 dom15/15 pas15/15 rui15/15 vei15/15"],
	"lamb_friend": ["lost_lamb", "death dominion passage ruin veil", "dea15/15 dec2/3 dom15/15 pas11/12 rui15/15 vei15/15"],
	"lamb_merciful": ["lost_lamb", "passage", "dea0/3 dec0/3 dom0/3 pas15/15 rui0/3 vei0/3"],
	"lamb_shelter": ["lost_lamb", "death decree dominion passage ruin veil", "dea15/15 dec8/9 dom15/15 pas15/15 rui15/15 vei15/15"],
	"tax_collector": ["lost_lamb", "death decree passage ruin veil", "dea15/15 dec15/15 dom0/3 pas15/15 rui15/15 vei15/15"],
	"bully": ["mask", "passage", "dea1/3 dec0/3 dom0/3 pas15/15 rui2/3 vei0/3"],
	"priest": ["mask", "dominion passage", "dea1/3 dec1/3 dom12/15 pas15/15 rui1/3 vei2/3"],
	"crown_shall_starve": ["spoiled_harvest", "death decree dominion veil", "dea15/15 dec15/15 dom15/15 pas6/9 rui2/3 vei15/15"],
	"farmers_prayer": ["spoiled_harvest", "death decree dominion passage ruin", "dea15/15 dec15/15 dom15/15 pas15/15 rui8/9 vei1/3"],
	"moneylender": ["spoiled_harvest", "passage ruin", "dea0/3 dec0/3 dom0/3 pas15/15 rui5/6 vei0/3"],
	"neighbours": ["spoiled_harvest", "decree dominion passage", "dea0/3 dec15/15 dom15/15 pas15/15 rui1/3 vei0/3"],
	"rival_miller": ["spoiled_harvest", "death decree passage veil", "dea15/15 dec15/15 dom4/6 pas15/15 rui9/12 vei15/15"],
	"unseen_famine": ["spoiled_harvest", "dominion veil", "dea2/3 dec3/6 dom15/15 pas3/6 rui0/3 vei15/15"],
	"bloodless_rebellion": ["tax_collector", "dominion passage ruin", "dea0/3 dec1/3 dom15/15 pas15/15 rui8/9 vei0/3"],
	"broken_authority": ["tax_collector", "death decree dominion passage veil", "dea15/15 dec15/15 dom15/15 pas15/15 rui6/9 vei15/15"],
	"brother": ["tax_collector", "dominion ruin", "dea0/3 dec0/3 dom15/15 pas1/3 rui15/15 vei0/3"],
	"corrupt_collector": ["tax_collector", "dominion passage veil", "dea0/3 dec0/3 dom15/15 pas15/15 rui0/3 vei15/15"],
	"merchant_plea": ["tax_collector", "death decree dominion passage veil", "dea15/15 dec15/15 dom15/15 pas10/12 rui2/3 vei15/15"],
	"poor_fortune": ["tax_collector", "death decree dominion passage ruin veil", "dea15/15 dec15/15 dom15/15 pas15/15 rui5/6 vei15/15"],
	"heretic": ["three_omens", "death dominion", "dea11/12 dec2/3 dom15/15 pas1/3 rui1/3 vei1/3"],
	"sergeant": ["three_omens", "death passage veil", "dea5/6 dec7/9 dom2/3 pas8/9 rui7/9 vei11/12"],
	"family_out": ["trial", "passage ruin", "dea1/3 dec0/3 dom9/12 pas8/9 rui15/15 vei0/3"],
	"pressed": ["usurper", "ruin", "dea2/3 dec1/3 dom3/6 pas1/3 rui15/15 vei2/3"],
	"eyes_of_the_crown": ["warning", "passage", "dea3/6 dec3/6 dom0/3 pas15/15 rui2/3 vei6/9"],
	"family": ["warning", "", "dea0/3 dec1/3 dom0/3 pas2/3 rui1/3 vei4/6"],
	"fathers_return": ["warning", "veil", "dea2/3 dec3/6 dom0/3 pas3/6 rui2/3 vei15/15"],
	"peaceful_streets": ["warning", "veil", "dea0/3 dec2/3 dom0/3 pas3/6 rui2/3 vei8/9"],
	"sacred_mercy": ["warning", "death veil", "dea15/15 dec4/6 dom0/3 pas3/6 rui2/3 vei15/15"],
	"unheard_omen": ["warning", "death veil", "dea8/9 dec3/6 dom0/3 pas2/3 rui0/3 vei8/9"],
	"watchtower": ["warning", "passage", "dea0/6 dec0/6 dom0/6 pas5/6 rui0/6 vei0/6"],
}


static func _routes_table(t) -> void:
	t.check(_ROUTES.size() == 41, "the routes table lists 41 wishes")
	var unproven := []
	for id: String in _ROUTES:
		var row: Array = _ROUTES[id]
		var proven := String(row[1]).split(" ", false)
		t.check(String(WishPool.PROVEN.get(id, "?")) == row[1], "%s: PROVEN says the table's types (%s)" % [id, row[1]])
		var d := WishPool.find(id)
		t.check(d != null and d.home == row[0], "%s: its home is %s" % [id, row[0]])
		if d == null:
			continue
		t.check(d.routes.is_empty() and Array(d.gods) == Array(proven), "%s: carries its proven types and no power-key routes (P7)" % id)
		if proven.is_empty():
			unproven.append(id)
			continue
		var tags := PackedStringArray()
		var caps := PackedStringArray(WishPool.TOWN_CAPS)
		caps.append_array(WishPool.MISSION_CAP_WORDS)
		for type: String in GodTree.RING:
			t.check(WishPool.eligible(d, 5, tags, PackedStringArray(), caps, PackedStringArray(), type) == proven.has(type),
				"%s: type %s %s" % [id, type, "may hear it" if proven.has(type) else "may not hear it"])
		t.check(WishPool.eligible(d, 5, tags, PackedStringArray(), caps, PackedStringArray(), ""), "%s: an unknown type skips nothing" % id)
	unproven.sort()
	var listed := WishPool.UNPROVEN.duplicate()
	listed.sort()
	t.check(unproven == listed, "UNPROVEN is exactly the wishes no type proves (%s)" % [unproven])
	for id: String in WishPool.UNPROVEN:
		var in_pool := false
		for d in WishPool.all():
			in_pool = in_pool or d.id == id
		t.check(not in_pool and WishPool.find(id) != null, "%s is left out of all() but find() still knows it" % id)


static func _pool_shape(t) -> void:
	var all := WishPool.all()
	var ids := {}
	var general := 0
	var types := {}
	for d in all:
		ids[d.id] = true
		general += 1 if d.general() else 0
		types[d.category] = true
	t.check(all.size() == 41 - WishPool.UNPROVEN.size() and all.size() == 38, "the pool holds 41 wishes less the 3 no god type proves (got %d)" % all.size())
	t.check(ids.size() == all.size(), "every id is unique")
	t.check(general == 22 and all.size() - general == 16, "22 general and 16 mission-bound once the unproven are out (got %d general)" % general)
	for c: StringName in WishDef.CATEGORIES:
		t.check(types.has(c), "type %s is in the pool" % c)
	t.check(WishPool.all()[0] == WishPool.all()[0] and WishPool.find("sign") == WishPool.find("sign"), "the pool is built once: defs are identical")
	var ordinary: Array[WishDef] = []
	for d in WishBook.pool():
		if not WishPool.UNPROVEN.has(d.id):
			ordinary.append(d)
	for i in ordinary.size():
		t.check(all[i].id == ordinary[i].id, "the pool starts with WishBook.pool()'s order (%s)" % ordinary[i].id)
	t.check(not ids.has("lamb_silent") and not ids.has("bread_for_the_poor"), "the two merged-away ids are not in the pool")
	for d in all:
		t.check(d.trait_id == "", "%s is no trait's wish" % d.id)


static func _aliases(t) -> void:
	t.check(WishPool.ALIASES == {"lamb_silent": "unheard_omen", "bread_for_the_poor": "lamb_shelter"}, "the two aliases")
	t.check(WishPool.find("lamb_silent") == WishPool.find("unheard_omen") and WishPool.find("unheard_omen") != null, "lamb_silent finds unheard_omen")
	t.check(WishPool.find("bread_for_the_poor") == WishPool.find("lamb_shelter") and WishPool.find("lamb_shelter") != null,
		"bread_for_the_poor finds lamb_shelter")
	t.check(WishPool.find("nope") == null, "an unknown id finds nothing")
	t.check(MissionWishes.find("lamb_silent") == WishPool.find("unheard_omen"), "MissionWishes.find() forwards to the pool")
	t.check(WishPool.POOL_SALT == 0x7A31, "the pool's salt is the old pick's (MissionWishes.MISSION_SALT is gone, SP-3)")


static func _table_rows(t) -> void:
	var table := _table()
	t.check(table.size() == 41, "the test's table lists 41 rows")
	for id: String in table:
		var row: Array = table[id]
		var d := WishPool.find(id)
		t.check(d != null, "%s is in the pool" % id)
		if d == null:
			continue
		t.check(d.category == row[0], "%s type %s" % [id, row[0]])
		t.check(d.reward == row[1], "%s reward %d" % [id, row[1]])
		t.check(d.runner == row[2], "%s runner" % id)
		t.check(Array(d.requires) == row[3], "%s requires %s (got %s)" % [id, row[3], Array(d.requires)])
		var want_clashes: Array = row[4]
		var got_clashes := Array(d.clashes)
		want_clashes.sort()
		got_clashes.sort()
		t.check(got_clashes == want_clashes, "%s clashes %s (got %s)" % [id, want_clashes, got_clashes])
		t.check(d.min_tier == row[5], "%s min_tier %d" % [id, row[5]])
		t.check(d.home == row[6], "%s home %s (got %s)" % [id, row[6], d.home])
		t.check(d.how != "", "%s has a how-line" % id)


## The wish's voice (spec §13): text and how-line of each wish the table names, and every pronoun checked against the runner's wisher (P2).
static func _voice(t) -> void:
	for id: String in VOICE:
		var d := WishPool.find(id)
		t.check(d != null and d.text == VOICE[id][0], "%s reads: %s" % [id, VOICE[id][0]])
		if VOICE[id][1] != "":
			t.check(d != null and d.how == VOICE[id][1], "%s how-line: %s" % [id, VOICE[id][1]])
	var shelter := WishPool.find("lamb_shelter")
	t.check(shelter.params == {"place": "house", "label": "WIDOW'S HOUSE"}, "lamb_shelter's params name the house")
	var merciful := WishPool.find("lamb_merciful")
	t.check(merciful.params.get("group") == "soldiers", "lamb_merciful's group is every soldier")
	t.check(merciful.shadows == PackedStringArray(["sergeant"]) and WishPool.find("sergeant").shadows.is_empty(), "lamb_merciful shadows sergeant")
	var captain := WishBook.trait_pool("curfew")[2]
	t.check(captain.id == "curfew_captain" and captain.shadows == PackedStringArray(["lamb_merciful"]), "the curfew captain lists lamb_merciful")
	var famine := WishPool.find("unseen_famine")
	t.check(famine.title == "The Unseen Hand" and famine.shadows == PackedStringArray(["crown_shall_starve"]), "unseen_famine: title and shadow kept")
	t.check(WishPool.find("crown_shall_starve").shadows == PackedStringArray(["unseen_famine"]), "crown_shall_starve shadows unseen_famine")
	for id: String in ["unheard_omen", "sacred_mercy", "peaceful_streets", "unseen_famine", "lamb_shelter", "lamb_merciful"]:
		t.check(WishPool.find(id).absent != "", "%s has its plate's fallback words" % id)
	t.check(WishPool.find("unheard_omen").absent == "the bell is not to be silenced tonight", "unheard_omen's absent line")
	t.check(WishPool.find("peaceful_streets").absent == "no quiet street lies in the night's way", "peaceful_streets' absent line")
	t.check(WishPool.find("unheard_omen").at_win and WishPool.find("unseen_famine").at_win, "the general at-win deeds are at-win")


static func _homes(t) -> void:
	var counts := {}
	for d in WishPool.all():
		var tier := TierBook.tier_of(d.home)
		t.check(tier == 1 or tier == 2, "%s's home %s is a board mission of tier 1 or 2 (tier %d)" % [d.id, d.home, tier])
		counts[d.home] = int(counts.get(d.home, 0)) + 1
	var want := {"warning": 6, "tax_collector": 6, "spoiled_harvest": 6, "lost_lamb": 6, "first_prayers": 5, "three_omens": 2, "feud": 3,
		"mask": 2, "usurper": 1, "trial": 1}
	t.check(counts == want, "home counts per spec §8 less the unproven (got %s)" % counts)


static func _family_lists(t) -> void:
	var want := {"warning": 5, "tax_collector": 5, "spoiled_harvest": 4, "lost_lamb": 4, "first_prayers": 5}
	for fam: String in want:
		t.check(MissionWishes.pool(fam).size() == want[fam], "%s keeps %d of its own wishes" % [fam, want[fam]])
		for d in MissionWishes.pool(fam):
			t.check(d.mission_id == fam and d.home == fam, "%s was written for and is proven on %s" % [d.id, fam])
	var lamb := []
	for d in MissionWishes.pool("lost_lamb"):
		lamb.append(d.id)
	t.check(lamb == ["lamb_friend", "lamb_shelter", "lamb_merciful", "lamb_fearless"], "the Lamb's four, in order (got %s)" % [lamb])
	var harvest := []
	for d in MissionWishes.pool("spoiled_harvest"):
		harvest.append(d.id)
	t.check(harvest == ["rival_miller", "farmers_prayer", "crown_shall_starve", "unseen_famine"], "the Harvest's four, in order (got %s)" % [harvest])


static func _pool_for(t) -> void:
	for tier in range(1, 6):
		t.check(WishBookT.TIER_IDS[tier] == _ids(WishBook.pool_for(tier, "warning")), "pool_for(%d, family) is the plain helper now" % tier)
		t.check(_ids(WishBook.pool_for(tier)) == _ids(WishBook.pool_for(tier, "lost_lamb")), "pool_for(%d) does not depend on the mission" % tier)


static func _ids(defs: Array[WishDef]) -> Array:
	var out := []
	for d in defs:
		out.append(d.id)
	return out


static func _cap_words(t) -> void:
	var union := {}
	for m: String in WishPool.MISSION_CAPS:
		t.check(TierBook.tier_of(m) == 1, "MISSION_CAPS key %s is a Tier 1 board mission" % m)
		for c: String in WishPool.MISSION_CAPS[m]:
			union[c] = true
	t.check(WishPool.MISSION_CAPS.size() == 5, "five missions declare caps")
	var words := {}
	for c: String in WishPool.MISSION_CAP_WORDS:
		words[c] = true
	t.check(words == union, "MISSION_CAP_WORDS is exactly the missions' caps")
	for d in WishPool.all():
		for c in d.requires:
			t.check(WishPool.TOWN_CAPS.has(c) or WishPool.MISSION_CAP_WORDS.has(c), "%s requires a known cap (%s)" % [d.id, c])
		var mission_bound := false
		for c in d.requires:
			mission_bound = mission_bound or WishPool.MISSION_CAP_WORDS.has(c)
		t.check(d.general() == not mission_bound, "%s general() reads its requires" % d.id)
	var plain := WishDef.make("x", "x", &"devotion", 5, SignWish).needs_caps(PackedStringArray(["temple"])).homed("warning")
	t.check(plain.general() and plain.home == "warning" and plain.requires == PackedStringArray(["temple"]), "the chainers set requires and home")
	var bound := WishDef.make("y", "y", &"devotion", 5, SignWish).needs_caps(PackedStringArray(["temple", "watchmen"]))
	t.check(not bound.general(), "a wish needing a mission cap is not general")


## Every declared mission cap's accessors exist on that mission's director (a fresh instance, never set up).
static func _director_accessors(t) -> void:
	for m: String in WishPool.MISSION_CAPS:
		var def := TierBook.board(m)
		t.check(def != null and def.director != null, "%s has a board director" % m)
		if def == null or def.director == null:
			continue
		var dir: MissionDirector = def.director.new()
		for cap: String in WishPool.MISSION_CAPS[m]:
			t.check(CAP_ACCESSORS.has(cap), "%s's cap %s is in the accessor table" % [m, cap])
			for method: String in CAP_ACCESSORS.get(cap, []):
				t.check(dir.has_method(method), "%s's director has %s() for the cap %s" % [m, method, cap])


static func _eligible_and_pick(t) -> void:
	var tags := PackedStringArray()
	var powers := PackedStringArray()
	var temple := WishPool.find("sacred_mercy")
	var caps := PackedStringArray(["temple", "bell"])
	t.check(WishPool.eligible(temple, 1, tags, powers, caps, PackedStringArray()), "a wish with its caps, tier and tags is eligible")
	t.check(not WishPool.eligible(temple, 1, tags, powers, PackedStringArray(["bell"]), PackedStringArray()), "a missing cap makes a wish ineligible")
	t.check(not WishPool.eligible(temple, 1, PackedStringArray(["burns_temple"]), powers, caps, PackedStringArray()), "a clash makes it ineligible")
	t.check(not WishPool.eligible(temple, 1, tags, powers, caps, PackedStringArray(["sacred_mercy"])), "a skipped id is ineligible")
	t.check(not WishPool.eligible(WishPool.find("zealot"), 4, tags, powers, PackedStringArray(["clergy"]), PackedStringArray()), "min_tier holds a wish back")
	t.check(WishPool.eligible(WishPool.find("zealot"), 5, tags, powers, PackedStringArray(["clergy"]), PackedStringArray()), "min_tier lets it in at its tier")
	var trait_wish := WishBook.trait_pool("curfew")[0]
	t.check(not WishPool.eligible(trait_wish, 5, tags, powers, caps, PackedStringArray()), "a trait's wish is never in the pool's draw")
	var full := PackedStringArray()
	full.append_array(WishPool.TOWN_CAPS)
	full.append_array(WishPool.MISSION_CAP_WORDS)
	var a := WishPool.ranked(7, 5, tags, powers, full, PackedStringArray())
	var b := WishPool.ranked(7, 5, tags, powers, full, PackedStringArray())
	t.check(_ids(a) == _ids(b) and a.size() == 38, "ranked() is equal for equal arguments and keeps all 38 with every cap at tier 5")
	t.check(_ids(a) != _ids(WishPool.ranked(8, 5, tags, powers, full, PackedStringArray())), "another seed ranks another way")
	var low := WishPool.ranked(7, 1, tags, powers, full, PackedStringArray())
	t.check(low.size() == 38 - 8, "tier 1 leaves the 8 wishes of min_tier 2-5 out (got %d)" % low.size())
	var home_less := WishPool.ranked(7, 5, tags, powers, WishPool.caps("warning", TierBook.board("warning"), City.current()), PackedStringArray())
	for d in home_less:
		t.check(not (d.id in ["poor_fortune", "rival_miller", "lamb_friend", "answer_my_prayer"]), "a Warning night never ranks %s" % d.id)
	var picks := WishPool.pick(a, 3)
	t.check(picks.size() == 3, "pick() fills three")
	for i in picks.size():
		for j in range(i + 1, picks.size()):
			t.check(WishPool.compatible(picks[i], picks[j]), "picks %s and %s are compatible" % [picks[i].id, picks[j].id])
	t.check(WishPool.pick(a, 0).is_empty() and WishPool.pick([] as Array[WishDef], 2).is_empty(), "pick() of nothing is nothing")
	t.check(not WishPool.compatible(WishPool.find("sign"), WishPool.find("neighbours")), "two of a type are not compatible")
	t.check(not WishPool.compatible(WishPool.find("sacred_mercy"), WishPool.find("lamb_shelter")), "two keep wishes are not compatible")
	t.check(WishPool.find("sergeant").category != WishPool.find("lamb_merciful").category and not WishPool.find("sergeant").keep,
		"sergeant and lamb_merciful differ in type and in keeping: only the shadow parts them")
	t.check(not WishPool.compatible(WishPool.find("lamb_merciful"), WishPool.find("sergeant")), "a shadow pair is not compatible")
	t.check(MissionWishes.compatible(WishPool.find("sign"), WishPool.find("bailiff")) == WishPool.compatible(WishPool.find("sign"), WishPool.find("bailiff")),
		"MissionWishes.compatible() forwards")
	# A test's own list replaces the pool for its mission id and `[]` is no override.
	var stub := WishDef.make("stub", "stub", &"devotion", 5, SignWish)
	WishPool.register_for_test("warning", [stub])
	t.check(WishPool.for_mission("warning") == [stub] and WishPool.for_mission("feud").size() == 38, "register_for_test() sets one mission's list")
	WishPool.register_for_test("warning", [])
	t.check(WishPool.for_mission("warning").size() == 38 and WishPool.test_registered("warning"), "an empty list is no override")
	WishPool.clear_test()
	t.check(WishPool.for_mission("warning").size() == 38 and not WishPool.test_registered("warning"), "clear_test() puts the pool back")


## The town caps the city claims are ones the live Town and Crowd give (spec §5.1), for both cities, built once each.
static func _town_caps_honest(t) -> void:
	for city_id: StringName in [&"aldermere", &"capital"]:
		City.use(city_id)
		var city := City.current()
		var env := EnvironmentField.new()
		var town := Town.new()
		town.build(env)
		var grid := WalkGrid.new().setup(env, town)
		var field := EnemyField.new()
		field.env = env
		field.bounds = city.map()
		var world := Node2D.new()
		var crowd := Crowd.new().setup(field, env, town, grid, world, 5)
		crowd.profile = ResponseProfile.for_tier(ResponseProfile.DEFAULT)
		crowd.spawn()
		var caps := WishPool.caps("warning", TierBook.board("warning"), city)
		var tag := String(city_id)
		for cap: String in WishPool.TOWN_CAPS:
			var given := false
			match cap:
				"temple":
					given = _live(town, func(s: Structure) -> bool: return s.role == &"temple")
				"house":
					given = _live(town, func(s: Structure) -> bool: return RuinWish.fits(s, "house"))
				"tower":
					given = _live(town, func(s: Structure) -> bool: return RuinWish.fits(s, "tower"))
				"barn":
					given = _live(town, func(s: Structure) -> bool: return RuinWish.fits(s, "barn"))
				"mills":
					given = _live(town, func(s: Structure) -> bool: return s.art_tag in RivalWish.MILLS)
				"gates":
					given = not town.gates.is_empty() and not city.gate_exits().is_empty()
				"soldiers":
					given = not PunishWish.soldiers(crowd, []).is_empty()
				"clergy":
					given = not PunishWish.clergy(crowd, []).is_empty()
				"bell":
					given = crowd.profile.bell
			if caps.has(cap):
				t.check(given, "%s claims %s and the live town gives it" % [tag, cap])
		t.check(caps.has("temple") and caps.has("house") and caps.has("soldiers") and caps.has("gates"), "%s gives the temple, houses, soldiers and gates" % tag)
		for fam: String in WishPool.MISSION_CAPS:
			var fam_caps := WishPool.caps(fam, TierBook.board(fam), city)
			for c: String in WishPool.MISSION_CAPS[fam]:
				t.check(fam_caps.has(c), "%s gives its mission cap %s" % [fam, c])
			t.check(WishPool.caps(fam + MissionBook.CITY_SEP + "capital", TierBook.board(fam), city) == fam_caps,
				"a Capital version of %s gives the same caps" % fam)
		var other := WishPool.caps("feud", TierBook.board("feud"), city)
		for c: String in WishPool.MISSION_CAP_WORDS:
			t.check(not other.has(c), "a mission that declares none gives no mission cap (%s)" % c)
		_release(env, town, field, world, crowd)
	City.use(&"aldermere")


static func _live(town: Town, pred: Callable) -> bool:
	for s: Structure in town._built:
		if is_instance_valid(s) and not s.destroyed and pred.call(s):
			return true
	return false


static func _release(env: EnvironmentField, town: Town, field: EnemyField, world: Node2D, crowd: Crowd) -> void:
	crowd.clear()
	field.clear()
	field.free()
	env.clear()
	env.free()
	town.free()
	crowd.free()
	world.free()


## The bell cap reads the mission's town profile: every Tier 1 board night rings a bell, a Prepare-screen Unprepared town does not.
static func _bell_cap(t) -> void:
	for m: String in WishPool.MISSION_CAPS:
		var def := TierBook.board(m)
		t.check(WishPool.caps(m, def, City.current()).has("bell") == def.response_profile(ResponseProfile.DEFAULT).bell, "%s: the bell cap is the profile's" % m)
	t.check(WishPool._has_bell(null), "no def reads the default town: it has a bell")


# --- SP-3: the one draw path ---------------------------------------------------------------------------------------------------------------

## Every live board mission of the five tiers: [tier, id].
static func _board() -> Array:
	var out := []
	for tier in range(1, 6):
		for id: String in TierBook.missions(tier):
			out.append([tier, id])
	return out


## Spec §6.1 step 1: the Descent reads caps from City.current(), the card from City.by_id(def.city): the same city on every board mission, so the same caps.
static func _caps_agree_card(t) -> void:
	var same := 0
	var all := _board()
	for row: Array in all:
		var def := TierBook.board(row[1])
		var night := WishPool.caps(row[1], def, City.current())
		var card := WishPool.caps(row[1], def, City.by_id(def.city))
		if City.current().id() == City.by_id(def.city).id() and night == card:
			same += 1
	t.check(all.size() == 25 and same == 25, "the night's caps (City.current()) are the card's caps (def.city) on all 25 board missions (%d)" % same)
	# SP-11 finding 7: the same with another city active (Mission._ready() does City.use(def.city)) -- the Capital, and a bare town with no soldiers and no
	# gates, whose caps differ from Aldermere's -- so the two reads really compare; the control reads the night from the wrong city and must disagree.
	City.register(_BareCity.ID, _BareCity.new())
	var differs := 0
	var stale := 0
	var same_in := {&"capital": 0, _BareCity.ID: 0}
	for city: StringName in same_in:
		for row: Array in all:
			var def := MissionBook.in_city(TierBook.board(row[1]), city, City.by_id(city))
			City.use(def.city)
			var night := WishPool.caps(row[1], def, City.current())
			var card := WishPool.caps(row[1], def, City.by_id(def.city))
			if City.current().id() == city and night == card:
				same_in[city] += 1
			if city == _BareCity.ID:
				if night != WishPool.caps(row[1], def, City.by_id(&"aldermere")):
					differs += 1
				City.use(&"aldermere")
				if WishPool.caps(row[1], def, City.current()) != card:
					stale += 1
	City.use(&"aldermere")
	City.unregister(_BareCity.ID)
	t.check(all.size() == 25 and same_in[&"capital"] == 25 and same_in[_BareCity.ID] == 25, "with another city active the night's caps are the card's caps on all 25 missions (%s)" % [same_in])
	t.check(differs > 0 and stale > 0, "the control can fail: the bare town's caps differ from Aldermere's on %d missions, a night read from the wrong city on %d" % [differs, stale])


## A town with no soldiers and no gates (SP-11 finding 7): its caps differ from Aldermere's.
class _BareCity:
	extends AldermereCity
	const ID := &"sp11_bare"

	func id() -> StringName:
		return ID

	func soldiers() -> int:
		return 0

	func gate_exits() -> Array[Vector2]:
		return []


## Spec §5.2 / review focus 2: a mission-bound wish is never ranked, so never heard, on another mission: every board mission x seeds 1-20.
static func _bound_stays_home(t) -> void:
	var stray := 0
	var seen_bound_home := 0
	var runs := 0
	for row: Array in _board():
		var id: String = row[1]
		var def := TierBook.board(id)
		var caps := WishPool.caps(id, def, City.current())
		for n in range(1, 21):
			runs += 1
			for d in WishPool.ranked(Descent.seed_for(n, id), row[0], def.mission_tags, PackedStringArray(), caps, PackedStringArray()):
				if d.general():
					continue
				if d.home == id:
					seen_bound_home += 1
				else:
					stray += 1
	t.check(runs == 500 and stray == 0, "no mission-bound wish is ranked on another mission: 25 missions x 20 seeds (%d strays)" % stray)
	t.check(seen_bound_home > 0, "a mission-bound wish is still ranked on its own mission (%d)" % seen_bound_home)


## Review focus: the picks are compatible with each other on every tier (Wish Rework R7, now everywhere), and a night hears the tier's whole count.
static func _compatible_every_tier(t) -> void:
	var s := Wishes._world()
	var short := 0
	var bad := 0
	var nights := 0
	for tier in range(1, 6):
		var id: String = TierBook.missions(tier)[0]
		var def := TierBook.board(id)
		for n in range(1, 21):
			nights += 1
			var night := Descent.new().setup(def, Descent.seed_for(n, id))
			night.hear(s.crowd, s.town)
			if night.wishes.size() != TierBook.wishes(tier):
				short += 1
			for i in night.wishes.size():
				for j in range(i + 1, night.wishes.size()):
					if not WishPool.compatible(night.wishes[i].def, night.wishes[j].def):
						bad += 1
			night.release()
	t.check(nights == 100 and short == 0 and bad == 0, "every tier hears its count, every pair compatible: Tier 1-5 x seeds 1-20 (short %d, bad %d)" % [short, bad])
	var ranked_bad := 0
	for row: Array in _board():
		var def := TierBook.board(row[1])
		var caps := WishPool.caps(row[1], def, City.current())
		for n in range(1, 21):
			var picks := WishPool.pick(WishPool.ranked(Descent.seed_for(n, row[1]), row[0], def.mission_tags, PackedStringArray(), caps, PackedStringArray()), TierBook.wishes(row[0]))
			ranked_bad += 0 if picks.size() == TierBook.wishes(row[0]) else 1
	t.check(ranked_bad == 0, "the ranking alone fills every board mission's count: 25 missions x 20 seeds (%d short)" % ranked_bad)
	Wishes._done(s)


## Review focus 3 (spec §6.2): the pool draw uses its own salt; traits drawn, trait wishes picked and the crowd's draws are what they are without it.
static func _salts(t) -> void:
	t.check(WishPool.POOL_SALT == 0x7A31 and WishPool.POOL_SALT != WishBook.TRAIT_SALT and WishPool.POOL_SALT != TraitBook.SALT,
		"the pool's salt is its own (not the trait wish salt, not the trait salt)")
	var s := Wishes._world()
	var id := "vigil_flame"  # Tier 3: a trait's night
	var def := TierBook.board(id)
	var seed := Descent.seed_for(2, id)
	var tr_before := TraitBook.draw(seed, def.tier, def.mission_tags, City.current())
	var picks_before := []
	for tr in tr_before:
		var w := WishBook.trait_pick(tr.id, Descent.trait_seed(seed, tr.id), def.mission_tags)
		picks_before.append(w.id if w != null else "")
	var crowd_state: int = (s.crowd as Crowd)._rng.state
	var night := Descent.new().setup(def, seed)
	night.set_traits(tr_before)
	night.hear(s.crowd, s.town)
	var tr_after := TraitBook.draw(seed, def.tier, def.mission_tags, City.current())
	var picks_after := []
	for tr in tr_after:
		var w := WishBook.trait_pick(tr.id, Descent.trait_seed(seed, tr.id), def.mission_tags)
		picks_after.append(w.id if w != null else "")
	var ids_before := []
	for tr in tr_before:
		ids_before.append(tr.id)
	var ids_after := []
	for tr in tr_after:
		ids_after.append(tr.id)
	t.check(ids_before == ids_after and picks_before == picks_after and not ids_before.is_empty(),
		"the traits drawn and their first wishes are the same before and after the pool draw (%s -> %s)" % [picks_before, picks_after])
	t.check((s.crowd as Crowd)._rng.state == crowd_state, "the crowd's RNG is untouched by the pool draw")
	night.release()
	# The ranking does not depend on the night's trait slot: only on its seed (and the filters).
	var a := WishPool.ranked(seed, def.tier, def.mission_tags, PackedStringArray(), WishPool.caps(id, def, City.current()), PackedStringArray())
	var b := WishPool.ranked(seed, def.tier, def.mission_tags, PackedStringArray(), WishPool.caps(id, def, City.current()), PackedStringArray())
	t.check(_ids(a) == _ids(b) and not a.is_empty(), "the same seed ranks the same order")
	Wishes._done(s)


## Spec §6.1 step 6-7: a pick the town cannot give, and one whose bind() fails, fall back to the next compatible wish on every tier, the plate saying so.
static func _bind_fallback_any_tier(t) -> void:
	var s := Wishes._world()
	for tier in range(2, 6):
		var id: String = TierBook.missions(tier)[0]
		var def := TierBook.board(id)
		var absent := MW._def("a", &"malice", false, MW.FailingWish)
		absent.absent = "the miller is not in town tonight"
		var gone := MW._def("g", &"salvation", false, MW.NoChooseWish)
		gone.absent = "nobody is in need tonight"
		WishPool.register_for_test(id, [gone, absent, MW._def("b", &"devotion"), MW._def("c", &"reunion"), MW._def("d", &"vengeance")])
		var dir := MW.StubDirector.new()
		var night := Descent.new().setup(def, 5)
		night.forced_mission_wishes = [gone, absent]
		night.reserve(s.rules, dir)
		t.check(night.notes.has(Descent.FALLBACK_NOTE % "nobody is in need tonight"), "Tier %d: a pick the town cannot give is replaced and the plate says so (%s)" % [tier, night.notes])
		for p in Wish.lay(s.crowd, dir.reserved).slice(0, 40):
			dir.people.append(p)
		night.attach(s.rules, dir)
		var ids := MW._wish_ids(night)
		t.check(night.wishes.size() == TierBook.wishes(tier) and not ids.has("a") and not ids.has("g") and night.notes.has(Descent.FALLBACK_NOTE % "the miller is not in town tonight"),
			"Tier %d: a wish whose bind() failed is replaced by the next compatible one (%s)" % [tier, ids])
		for w in night.wishes:
			t.check((w as MissionWish).bound, "Tier %d: every heard wish is bound (%s)" % [tier, w.def.id])
		night.release()
		WishPool.clear_test()
	Wishes._done(s)


## Spec §6.1 step 9: `--wishes=` replaces the picks on any tier, ignoring every filter; an alias resolves; an unknown id finds nothing.
static func _forced_any_tier(t) -> void:
	var s := Wishes._world()
	t.check(WishPool.find("no_such_wish") == null and WishPool.find("lamb_silent") == WishPool.find("unheard_omen"), "an unknown id finds nothing; an alias resolves")
	for tier in range(1, 6):
		var id: String = TierBook.missions(tier)[0]
		var night := Descent.new().setup(TierBook.board(id), 9)
		night.forced_mission_wishes = [WishPool.find("sign"), WishPool.find("lamb_silent")]
		night.hear(s.crowd, s.town)
		t.check(MW._wish_ids(night) == ["sign", "unheard_omen"], "Tier %d: the forced list is heard, the alias resolved (%s)" % [tier, MW._wish_ids(night)])
		night.release()
	Wishes._done(s)


## Decision 2 (§1): Tier 1 hears the general wishes and the old ordinary ones too: on each family some seed among 1-20 hears one of each.
static func _tier1_hears_general(t) -> void:
	var ordinary := _ids(WishBook.pool())
	var general_ids := ["unheard_omen", "sacred_mercy", "peaceful_streets", "unseen_famine", "lamb_shelter", "lamb_merciful"]
	for fam: String in MissionWishes.FAMILIES:
		var def := TierBook.board(fam)
		var caps := WishPool.caps(fam, def, City.current())
		var heard_general := false
		var heard_ordinary := false
		for n in range(1, 21):
			for d in WishPool.pick(WishPool.ranked(Descent.seed_for(n, fam), 1, def.mission_tags, PackedStringArray(), caps, PackedStringArray()), TierBook.wishes(1)):
				heard_general = heard_general or general_ids.has(d.id)
				heard_ordinary = heard_ordinary or ordinary.has(d.id)
		t.check(heard_general and heard_ordinary, "%s: seeds 1-20 hear a general wish and an old ordinary one (general %s, ordinary %s)" % [fam, heard_general, heard_ordinary])


## SP-4 (spec §7, rulings §9): the clash tags each board mission declares (from the probe audit, else its goal) -- the new words only; the older
## tags are checked by the suites that own them. The unaware_town tag is derived, never declared.
const NEW_TAGS := ["wakes_town", "seen_goal", "kills_soldiers"]
const CLASH_TABLE := {
	"crowns_bread": ["wakes_town", "kills_soldiers"], "prisoner": ["wakes_town", "kills_soldiers"], "bishop": ["wakes_town", "kills_soldiers"],
	"heart_of_faith": ["wakes_town", "kills_soldiers"], "festival": ["wakes_town"], "heretic_hunt": ["kills_soldiers"],
	"last_judgement": ["wakes_town", "kills_soldiers"], "long_night": ["wakes_town", "kills_soldiers"],
	"three_omens": ["seen_goal"], "feud": ["seen_goal"]}


static func _clash_table(t) -> void:
	for tier in range(1, 6):
		for id in TierBook.missions(tier):
			var got := []
			for tag in TierBook.mission_tags(id):
				if tag in NEW_TAGS:
					got.append(tag)
			var want: Array = CLASH_TABLE.get(id, [])
			got.sort()
			want = want.duplicate()
			want.sort()
			t.check(got == want, "%s declares the new tags %s (got %s)" % [id, want, got])
			# no general wish is eligible on a mission that carries its clash (every board mission, at its own tier and its card's tags)
			var def := TierBook.board(id)
			for d in WishPool.all():
				if d.general() and WishBook.clashes(d, def.mission_tags):
					t.check(not WishPool.eligible(d, tier, def.mission_tags, PackedStringArray(), PackedStringArray(d.requires), PackedStringArray()),
						"%s is never eligible on %s" % [d.id, id])
	var mercy := WishPool.find("sacred_mercy")
	var merciful := WishPool.find("lamb_merciful")
	var omen := WishPool.find("unheard_omen")
	var famine := WishPool.find("unseen_famine")
	t.check(Array(mercy.clashes) == ["burns_temple"], "sacred_mercy clashes burns_temple")
	t.check(Array(merciful.clashes) == ["kills_soldiers"], "lamb_merciful clashes kills_soldiers")
	t.check(Array(omen.clashes) == ["wakes_town"], "unheard_omen clashes wakes_town")
	t.check(famine.clashes.has("wakes_town") and famine.clashes.has("seen_goal"), "unseen_famine clashes wakes_town and seen_goal")
	t.check(WishBook.clashes(mercy, TierBook.mission_tags("bishop")) and WishBook.clashes(famine, TierBook.mission_tags("feud")),
		"the tags reach the wishes: bishop burns the temple, the feud is meant to be seen")
	for d in TraitBook.pool():
		for tag in d.tags:
			t.check(not (tag in NEW_TAGS), "trait %s does not use the new tag %s" % [d.id, tag])


## SP-11 finding 2: a retired Tier 2 mission a Capital night can host (GodNight.retired_hosted) hears the pool, so each is tagged by its audit or
## its goal, or named here with the reason it takes none (docs/KAK_Wish_Rework_Rulings.md, SP-11).
const RETIRED_NO_TAGS := {
	"miras_house": "declares spares_houses; the audit's toll 3/6 and no soldier or alarm row gave it nothing more",
	"informer": "declares hunts_informer; its goal is a Kill the pool's punish wish can share",
}


static func _hostable_missions_tagged(t) -> void:
	var bad := []
	for id: String in TierBook.RETIRED:
		var tagged := TierBook.MISSION_TAGS.has(id) and not (TierBook.MISSION_TAGS[id] as Array).is_empty()
		if not tagged and not RETIRED_NO_TAGS.has(id):
			bad.append(id)
	t.check(bad.is_empty(), "every retired mission a god night can host is tagged or reasoned (%s unaccounted)" % [bad])
	t.check(Array(TierBook.mission_tags("broken_lanterns")) == ["wakes_town", "kills_soldiers"] and Array(TierBook.mission_tags("bell_ringers")) == ["kills_soldiers"]
		and Array(TierBook.mission_tags("market_panic")) == ["wakes_town", "kills_soldiers"], "broken_lanterns, bell_ringers and market_panic carry their audited tags")
	var hosted := []
	for tier in range(1, 6):
		hosted.append_array(GodNight.retired_hosted(tier, func(_id: String) -> bool: return true))
	var reasoned := true
	for id: String in hosted:
		reasoned = reasoned and (TierBook.MISSION_TAGS.has(id) or RETIRED_NO_TAGS.has(id))
	t.check(hosted.size() == TierBook.RETIRED.size() and reasoned, "every mission retired_hosted() can draw is in MISSION_TAGS or reasoned (%s)" % [hosted])


## SP-11 finding 6: every Lantern Hunt hears the pool, so each declares the tags the probe found (HuntBook.TAGS), and no wish that clashes with them is eligible there.
static func _hunt_tags(t) -> void:
	var bad := 0
	for id in HuntBook.ids():
		var def := HuntBook.def(id)
		var want: Array = HuntBook.TAGS.get(id, [])
		for tag: String in want:
			if not def.mission_tags.has(tag):
				bad += 1
		for d in WishPool.all():
			if WishBook.clashes(d, def.mission_tags) and WishPool.eligible(d, def.tier, def.mission_tags, PackedStringArray(), PackedStringArray(d.requires), PackedStringArray()):
				bad += 1
	t.check(HuntBook.ids().size() == 5 and bad == 0 and "kills_soldiers" in HuntBook.def(MissionBook.EXPEL_INQUISITOR).mission_tags
			and "wakes_town" in HuntBook.def(MissionBook.BREAK_HUNT).mission_tags, "every Hunt carries its probed clash tags (%d bad)" % bad)
