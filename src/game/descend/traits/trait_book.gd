class_name TraitBook
extends RefCounted
## The Civilization Traits a board night may carry (spec §5): the pool, and the draw. The draw is seeded and filtered, and
## runs on its own RNG so the wishes' draw never moves.

## Traits per tier, tiers counted from 1: none below Tier 3.
const COUNTS := [0, 0, 1, 2, 2]
## The first tier that carries traits (ruling R4: Descent.tier, not the card's).
const TIER := 3
const FAMILIES := [&"crowd", &"faith", &"weather", &"watch"]
## Pairs of trait ids a night never holds together.
const NEVER_TOGETHER := [["curfew", "religious_night"]]
## XORed into the night's seed, so the trait draw's RNG is not the wishes'.
const SALT := 0x7C1A


## The pool (spec §5), in the spec's order.
static func pool() -> Array[TraitDef]:
	var out: Array[TraitDef] = [
		TraitDef.make("festival_night", "Festival Night", &"crowd", FestivalNightTrait, "Outskirts empty, the square packed",
			"Hundreds of eyes in the square", PackedStringArray(["gathers_square"]), PackedStringArray(["market_square"])),
		TraitDef.make("curfew", "Curfew", &"crowd", CurfewTrait, "Streets empty, homes full", "Twice the patrols",
			PackedStringArray(["crowd_needed"])),
		TraitDef.make("religious_night", "Religious Night", &"faith", ReligiousNightTrait,
			"A sign before a preacher's crowd turns listeners", "Signs near a preacher count double",
			PackedStringArray(), PackedStringArray(["temple"])),
		TraitDef.make("thunderstorm", "Thunderstorm", &"weather", ThunderstormTrait,
			"Lightning and storms pass as weather; rain hides sounds", "Rain drowns fires"),
		TraitDef.make("dry_wind", "Dry Wind", &"weather", DryWindTrait, "Fires spread fast and far",
			"The brigade is ready; fire spreads where it likes"),
		TraitDef.make("bell_repair", "Bell Under Repair", &"watch", BellRepairTrait, "The bell takes three times as long",
			"Workers on the scaffold see the town", PackedStringArray(), PackedStringArray(["bell_tower"])),
	]
	return out


## How many traits a night of `tier` carries.
static func count(tier: int) -> int:
	return int(COUNTS[clampi(tier, 1, COUNTS.size()) - 1])


## The def with `id`, or null.
static func by_id(id: String) -> TraitDef:
	for d in pool():
		if d.id == id:
			return d
	return null


## The traits for a night (spec §5): count(tier) of them, tried in an order a `seed ^ SALT` RNG shuffles. A trait whose tags
## meet `tags` or whose `needs` `city` cannot give is left out; one of a family already taken, or with a NEVER_TOGETHER
## partner taken, is skipped.
static func draw(seed: int, tier: int, tags: PackedStringArray, city: CityDef) -> Array[TraitDef]:
	var order: Array[TraitDef] = []
	for d in pool():
		if _clashes(d, tags) or not _given(d, city):
			continue
		order.append(d)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed ^ SALT
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := order[i]
		order[i] = order[j]
		order[j] = swap
	var out: Array[TraitDef] = []
	var want := count(tier)
	for d in order:
		if out.size() >= want:
			break
		if _family_taken(d, out) or _partner_taken(d, out):
			continue
		out.append(d)
	return out


static func _clashes(d: TraitDef, tags: PackedStringArray) -> bool:
	for tag in d.tags:
		if tags.has(tag):
			return true
	return false


static func _given(d: TraitDef, city: CityDef) -> bool:
	for place in d.needs:
		if city == null or not city.landmark(StringName(place)).has_area():
			return false
	return true


static func _family_taken(d: TraitDef, taken: Array[TraitDef]) -> bool:
	for o in taken:
		if o.family == d.family:
			return true
	return false


static func _partner_taken(d: TraitDef, taken: Array[TraitDef]) -> bool:
	for pair in NEVER_TOGETHER:
		if not pair.has(d.id):
			continue
		for o in taken:
			if o.id != d.id and pair.has(o.id):
				return true
	return false
