class_name WishBook
extends RefCounted
## The wishes a board night may hear (v0.11 M1, spec §5): the pool, and the draw. The draw is seeded, so a restart hears the
## same. It is filtered: a wish whose tags clash with the mission's, or whose targets the town cannot give, is left out, and
## a mission with too few eligible wishes offers what it can, possibly none.


## XORed into the night's seed for a trait's wish draw (Descent.trait_seed()), so it is neither the wishes' RNG nor the traits' (TraitBook.SALT).
const TRAIT_SALT := 0x5A17


## The pool (spec §5.3): M1's eight in the spec's order, then v0.11 M2's two for Tier 1, v0.11 M3's two for Omen, v0.11 M4's two for Wrath and v0.11 M5's two for Reckoning (mission spec §6) and v0.11 M6's two for Ascendance (§5).
static func pool() -> Array[WishDef]:
	var out: Array[WishDef] = [
		WishDef.make("moneylender", "Burn the moneylender's house", &"malice", 10, RuinWish,
			{"role": "house", "label": "MONEYLENDER"}, PackedStringArray(["spares_houses"])).with_how("Destroy the MONEYLENDER house, by any means"),
		WishDef.make("watchtower", "Bring down the watchtower", &"malice", 15, RuinWish, {"role": "tower", "label": "WATCHTOWER"}).with_how("Destroy the WATCHTOWER, by any means"),
		WishDef.make("tax_collector", "Strike down the cruel tax collector", &"vengeance", 10, PunishWish,
			{"label": "TAX COLLECTOR", "unseen": false}, PackedStringArray(["hunts_tax_collector"])).with_how("Kill the TAX COLLECTOR"),
		WishDef.make("informer", "Kill the informer, and let no one see", &"vengeance", 15, PunishWish, {"label": "INFORMER", "unseen": true},
			PackedStringArray(["hunts_informer"])).with_how("Kill the INFORMER with no one left to see it"),
		WishDef.make("child", "Save my child", &"salvation", 15, RescueWish, {}, PackedStringArray(["unaware_town"])).with_how("Kill or turn the SOLDIER before he drags THE CHILD off"),
		WishDef.make("brother", "Get my brother out of the town", &"freedom", 10, MercyWish, {}, PackedStringArray(["shuts_gates"])).with_how("Lead, banish or scare the BROTHER out of the town"),
		WishDef.make("sign", "Show me a sign", &"devotion", 5, SignWish).with_how("Cast any power near the WISH, out of doors"),
		WishDef.make("family", "Show yourself to my family", &"devotion", 10, FamilyWish).with_how("Cast a power where each FAMILY member sees it"),
		WishDef.make("bailiff", "Keep the bailiff from my door", &"prosperity", 15, BailiffWish).with_how("Kill or turn the BAILIFF before he reaches the door"),
		WishDef.make("neighbours", "Let my neighbours believe", &"devotion", 10, NeighboursWish).with_how("Show each NEIGHBOUR a wonder without hurting him"),
		WishDef.make("bully", "Scare off the bully, but do not hurt him", &"freedom", 10, FrightWish, {}, PackedStringArray(["unaware_town"]), 2).with_how("Frighten the BULLY without hurting him"),
		WishDef.make("pressed", "Free my son from the press gang", &"freedom", 15, PressedWish, {},
			PackedStringArray(["unaware_town", "razes_barracks"]), 2).with_how("Kill or turn the PRESS-GANG before they take him"),
		WishDef.make("barn", "Burn the tithe barn", &"malice", 10, RuinWish, {"role": "barn", "label": "TITHE BARN"},
			PackedStringArray(["razes_bread"]), 3).with_how("Destroy the TITHE BARN, by any means"),
		WishDef.make("sergeant", "Strike down the cruel sergeant", &"vengeance", 15, PunishWish,
			{"label": "SERGEANT", "unseen": false, "soldier": true, "edge": true}, PackedStringArray(), 3).with_how("Kill the SERGEANT"),
		WishDef.make("heretic", "Save the heretic from the pyre", &"salvation", 15, PressedWish,
			{"goal": "temple", "son_label": "HERETIC", "guard_label": "TEMPLE GUARD"}, PackedStringArray(["burns_temple", "unaware_town"]), 4).with_how("Kill or turn the TEMPLE GUARD before the pyre"),
		WishDef.make("family_out", "Get my family out of the town", &"salvation", 15, MercyWish, {"count": 3}, PackedStringArray(["shuts_gates"]), 4).with_how("Lead, banish or scare each of the FAMILY out of the town"),
		WishDef.make("zealot", "Strike down the zealot, unseen", &"vengeance", 15, PunishWish,
			{"label": "ZEALOT", "unseen": true, "clergy": true, "edge": true}, PackedStringArray(), 5).with_how("Kill the ZEALOT with no one left to see it"),
		WishDef.make("priest", "Turn the doubting priest", &"devotion", 15, NeighboursWish,
			{"count": 1, "clergy": true, "label": "DOUBTING PRIEST", "edge": true, "route": 30.0}, PackedStringArray(), 5).with_how("Show the DOUBTING PRIEST a wonder without hurting him"),
	]
	for d in out:
		d.needs_caps(PackedStringArray(ORDINARY_REQUIRES.get(d.id, []))).homed(String(ORDINARY_HOMES[d.id]))
	return out


## The caps each ordinary wish needs (Shared Wish Pool spec §3.2, §5.1): town caps only, so all 18 are general. A wish not listed needs none.
const ORDINARY_REQUIRES := {
	"moneylender": ["house"], "watchtower": ["tower"], "child": ["soldiers"], "brother": ["gates"], "pressed": ["soldiers"],
	"barn": ["barn"], "sergeant": ["soldiers"], "heretic": ["temple"], "family_out": ["gates"], "zealot": ["clergy"], "priest": ["clergy"],
}
## The mission each ordinary wish is proven on (spec §3.2, §8): a Tier 1 mission, or a Tier 2 one for the wishes Tier 1 cannot hear (Q1).
const ORDINARY_HOMES := {
	"moneylender": "spoiled_harvest", "watchtower": "warning", "tax_collector": "lost_lamb", "informer": "first_prayers", "child": "feud",
	"brother": "tax_collector", "sign": "first_prayers", "family": "warning", "bailiff": "lost_lamb", "neighbours": "spoiled_harvest",
	"bully": "mask", "pressed": "usurper", "barn": "feud", "sergeant": "three_omens", "heretic": "three_omens", "family_out": "trial",
	"zealot": "feud", "priest": "mask",
}


## The wishes a night of `tier` may hear (v0.11 M3, controller ruling 3): the pool's, in its order, but those whose min_tier is
## higher. Left out before the draw shuffles, so a Tier 1 night shuffles exactly M2's ten and hears what it always heard.
static func pool_for(tier: int, mission_id := "") -> Array[WishDef]:
	var out: Array[WishDef] = []
	for d in pool():
		if d.min_tier <= tier:
			out.append(d)
	return out


## Up to `count` wishes for a night (spec §5.1), tried in an order `rng` shuffles. A wish whose clashes meet `tags` is
## skipped, as is one whose choose() finds no targets in the town, and one whose routes `powers` cannot reach
## (WishDef.routes). An empty `powers` is "not known" and skips nothing. No two share a person or a building.
static func draw(defs: Array[WishDef], count: int, tags: PackedStringArray, crowd: Crowd, town: Town,
		rng: RandomNumberGenerator, powers := PackedStringArray()) -> Array[Wish]:
	return take(shuffled(defs, rng), count, tags, crowd, town, rng, powers)


## `defs` in the order `rng` shuffles them (draw()'s own shuffle).
static func shuffled(defs: Array[WishDef], rng: RandomNumberGenerator) -> Array[WishDef]:
	var order: Array[WishDef] = defs.duplicate()
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := order[i]
		order[i] = order[j]
		order[j] = swap
	return order


## Up to `count` wishes from the front of `order` (Trait Wishes): each def it tries -- one that clashes with `tags`, has no route
## inside `powers` or is in `skip` is not tried -- leaves `order`, so a later take() on the same order goes on where this one stopped
## (the night's late ordinary wish). A def not tried stays in `order`, in its place (ruling R13): a trait night that skipped a wish
## beside its trait's wish may hear it late, once the trait's wish is known. `taken` holds the people and buildings already set aside;
## each wish heard adds its own.
static func take(order: Array[WishDef], count: int, tags: PackedStringArray, crowd: Crowd, town: Town, rng: RandomNumberGenerator,
		powers := PackedStringArray(), taken := [], skip := PackedStringArray()) -> Array[Wish]:
	var out: Array[Wish] = []
	var i := 0
	while i < order.size() and out.size() < count:
		var d := order[i]
		if clashes(d, tags) or not routable(d, powers) or skip.has(d.id):
			i += 1
			continue
		order.remove_at(i)
		var w := d.instance()
		if w.choose(crowd, town, rng, taken):
			out.append(w)
	return out


## A trait's three wishes (Trait Wishes spec §3), in the table's order; none for an id that is no trait's. Their runners are the
## kinds' own where one exists, and the trait wishes' (CrowdScatterWish, GoneWish, ...) where not.
static func trait_pool(trait_id: String) -> Array[WishDef]:
	var out: Array[WishDef] = []
	match trait_id:
		"festival_night":
			out = [
				WishDef.make("festival_ruin", "Ruin the festival", &"malice", 15, CrowdScatterWish, {"label": "FESTIVAL"})
					.with_how("Scatter the FESTIVAL: drive its crowd out of the square")
					.for_trait(trait_id, "the festival is not held tonight").own_people(),
				WishDef.make("festival_master", "Drive the festival master out", &"ambition", 10, GoneWish,
					{"label": "FESTIVAL MASTER", "from": "goers", "edge": true})
					.with_how("Drive the FESTIVAL MASTER out of the town")
					.for_trait(trait_id, "the festival master is not in town tonight").own_people(),
				WishDef.make("festival_lovers", "Let the lovers meet", &"reunion", 15, ReunionWish, {"mode": "guarded"})
					.with_how("Bring the two LOVERS together while her father is away")
					.for_trait(trait_id, "the festival's lovers are not in town tonight").own_people(),
			]
		"curfew":
			out = [
				WishDef.make("curfew_breaker", "Free the curfew-breaker", &"freedom", 15, PressedWish,
					{"son_label": "CURFEW-BREAKER", "guard_label": "PATROL"}, PackedStringArray(["unaware_town", "razes_barracks"]))
					.with_how("Kill or turn the PATROL before they take the CURFEW-BREAKER")
					.for_trait(trait_id, "no one breaks the curfew tonight", PackedStringArray(["pressed"])),
				WishDef.make("curfew_window", "Show me a sign through my window", &"devotion", 5, SignWish, {"at_home": true})
					.with_how("Cast any power where the WISH can see it from her window")
					.for_trait(trait_id, "no one waits at a window tonight"),
				WishDef.make("curfew_captain", "Strike down the curfew captain", &"vengeance", 15, PunishWish,
					{"label": "CAPTAIN", "unseen": false, "soldier": true, "patrol": true, "edge": true})
					.with_how("Kill the CAPTAIN of the patrol")
					.for_trait(trait_id, "the curfew captain is not in town tonight", PackedStringArray(["lamb_merciful"])),
			]
		"religious_night":
			out = [
				WishDef.make("religious_listeners", "Let them hear my god", &"devotion", 15, ListenersWish)
					.with_how("Cast a power where the LISTENERS gather round the preacher")
					.for_trait(trait_id, "no one gathers to listen tonight").own_people(),
				WishDef.make("religious_preacher", "Silence the false preacher", &"vengeance", 10, PunishWish,
					{"label": "FALSE PREACHER", "unseen": false, "preacher": true, "edge": true})
					.with_how("Kill the FALSE PREACHER")
					.for_trait(trait_id, "the false preacher is not in town tonight").own_people(),
				WishDef.make("religious_accused", "Save the accused from the mob", &"salvation", 15, PressedWish,
					{"goal": "temple", "son_label": "ACCUSED", "guard_label": "TEMPLE GUARD"}, PackedStringArray(["burns_temple", "unaware_town"]))
					.with_how("Kill or turn the TEMPLE GUARD before they take the ACCUSED")
					.for_trait(trait_id, "no one stands accused tonight", PackedStringArray(["heretic"])),
			]
		"thunderstorm":
			out = [
				WishDef.make("storm_bailiff", "Stop the bailiff seizing our goods", &"prosperity", 15, BailiffWish)
					.with_how("Kill or turn the BAILIFF before he reaches the door")
					.for_trait(trait_id, "the bailiff is not in town tonight", PackedStringArray(["bailiff"])),
				WishDef.make("storm_husband", "Bring my husband home through the storm", &"reunion", 15, ReunionWish,
					{"mode": "escort", "son_label": "HUSBAND", "guard_label": "GUARD"}, PackedStringArray(["unaware_town", "razes_barracks"]))
					.with_how("Kill or turn the GUARD before they march the HUSBAND away")
					.for_trait(trait_id, "the husband is not in town tonight", PackedStringArray(["pressed"])),
				WishDef.make("storm_steward", "Strike down the steward, unseen", &"vengeance", 15, PunishWish,
					{"label": "STEWARD", "unseen": true, "edge": true})
					.with_how("Kill the STEWARD with no one left to see it")
					.for_trait(trait_id, "the steward is not in town tonight"),
			]
		"dry_wind":
			out = [
				WishDef.make("wind_row", "Let the wind take the lord's row", &"malice", 15, RowRuinWish, {"label": "LORD'S ROW"},
					PackedStringArray(["spares_houses"]))
					.with_how("Burn down the LORD'S ROW, by any means")
					.for_trait(trait_id, "the lord's row is not in town tonight"),
				WishDef.make("wind_blamed", "Save the man blamed for the fires", &"salvation", 15, PressedWish,
					{"son_label": "BLAMED MAN", "guard_label": "GUARD"}, PackedStringArray(["unaware_town", "razes_barracks"]))
					.with_how("Kill or turn the GUARD before they take the BLAMED MAN")
					.for_trait(trait_id, "no one is blamed for the fires tonight", PackedStringArray(["pressed"])),
				WishDef.make("wind_warden", "Let me be the new fire warden", &"ambition", 10, GoneWish,
					{"label": "FIRE WARDEN", "from": "soldier", "edge": true})
					.with_how("Drive the FIRE WARDEN out of the town")
					.for_trait(trait_id, "the fire warden is not in town tonight"),
			]
		"bell_repair":
			out = [
				WishDef.make("bell_scaffold", "Bring down the scaffold", &"malice", 15, ScaffoldWish, {"label": "SCAFFOLD"})
					.with_how("Destroy the SCAFFOLD, by any means")
					.for_trait(trait_id, "there is no scaffold tonight"),
				WishDef.make("bell_workers", "Free the workers from the lord's labour", &"freedom", 10, FrightWish,
					{"count": 2, "label": "WORKER", "workers": true})
					.with_how("Frighten each WORKER off the scaffold, unhurt")
					.for_trait(trait_id, "the workers are not in town tonight").own_people(),
				WishDef.make("bell_metal", "Save the bell metal", &"prosperity", 15, BailiffWish,
					{"walkers": 2, "goal": "gate", "label": "CARTER", "home_label": "GATE"}, PackedStringArray(["shuts_gates"]))
					.with_how("Kill or turn the CARTERS before they reach the GATE")
					.for_trait(trait_id, "the carters are not in town tonight"),
			]
	return out


## `trait_id`'s wishes the mission's `tags` leave in (Trait Wishes): its pool but the wishes whose clashes meet them.
static func trait_options(trait_id: String, tags: PackedStringArray) -> Array[WishDef]:
	var out: Array[WishDef] = []
	for d in trait_pool(trait_id):
		if not clashes(d, tags):
			out.append(d)
	return out


## Where in `n` options the night's pick falls: the first draw of the trait's seeded RNG (Descent.trait_seed()), so the card and the night
## agree.
static func pick_index(rng: RandomNumberGenerator, n: int) -> int:
	return rng.randi_range(0, n - 1)


## The wish the trait's night is heard to want first, or null when the tags leave none. Equal for equal arguments.
static func trait_pick(trait_id: String, seed: int, tags: PackedStringArray) -> WishDef:
	var options := trait_options(trait_id, tags)
	if options.is_empty():
		return null
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	return options[pick_index(rng, options.size())]


## One wish for `from`'s night, tried from `options[first]` and on round the list: the first whose choose() finds its targets, set
## up with `from_trait`. The wish's own people stay out of the town's other wishes (ruling R5): only a def that names its trait's
## people (WishDef.targets_trait) may reach them; any other is given `taken` with them added. A wish whose `shadows` meet `heard`, the
## ordinary wishes already heard, is passed over (ruling R3). `taken` grows only by the wish heard (ruling R20); null when none fits.
static func draw_trait(options: Array[WishDef], first: int, from: CivTrait, crowd: Crowd, town: Town, rng: RandomNumberGenerator,
		taken: Array, heard := PackedStringArray()) -> Wish:
	var n := options.size()
	for k in n:
		var d := options[(first + k) % n]
		if _shadowed(d, heard):
			continue
		var held := taken.duplicate()
		if not d.targets_trait and from != null:
			held.append_array(from.claimed())
		var base := held.size()
		var w := d.instance()
		w.from_trait = from
		if w.choose(crowd, town, rng, held):
			taken.append_array(held.slice(base))
			return w
	return null


## `d` lists an ordinary wish that is heard.
static func _shadowed(d: WishDef, heard: PackedStringArray) -> bool:
	for id in d.shadows:
		if heard.has(id):
			return true
	return false


## The night's loadout `powers` can reach `d`: it names no routes, or `powers` is empty (not known), or one of its route sets lies inside
## `powers`.
static func routable(d: WishDef, powers: PackedStringArray) -> bool:
	if d.routes.is_empty() or powers.is_empty():
		return true
	for r in d.routes:
		var all := true
		for key in r:
			all = all and powers.has(key)
		if all:
			return true
	return false


## The wish lists a tag the mission declares.
static func clashes(d: WishDef, tags: PackedStringArray) -> bool:
	for tag in d.clashes:
		if tags.has(tag):
			return true
	return false
