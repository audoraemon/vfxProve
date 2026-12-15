class_name Conquest
extends RefCounted
## The conquer arithmetic (World Map + Conquer Progress, Task 1): believers per town on the god's save, the percent they make of a
## town's people, which towns are open, which are conquered, and what one night's roll banks. All static; town ids are Strings.

## The town every god starts in; always open.
const HOME := "aldermere"
## The percent of the opener at which the next town opens.
const UNLOCK_PERCENT := 60
## Faith one conquered town gives.
const CONQUER_FAITH := 5
## Believers a night fills when the god is caught (a main night, not ascended).
const FILL_CAUGHT := 3
## Believers a night fills when the god ascends clean.
const FILL_CLEAN := 6
## The town whose percent opens the next: opener -> opened.
const OPENS := {"aldermere": "capital"}
## Crusade War (spec §3.1, §4): the percent at which Halcyon marches, the nights of warning, the nights between crusades after a
## win, and the percent a lost town falls to.
const CRUSADE_PERCENT := 90
const WARN_NIGHTS := 2
const CRUSADE_EVERY := 5
const FALL_PERCENT := 50
## Crusade War 2: the believers one fallen militia figure costs on a won crusade, the banners the town's walls show, and the most banners kept.
const FALLEN_COST := 1
const TROPHY_SHOW := 6
const TROPHY_CAP := 99
## Display names.
const TOWN_NAMES := {"aldermere": "Aldermere", "capital": "The Capital"}


## The game's towns as Strings (City.IDS; test cities are not included).
static func towns() -> PackedStringArray:
	var out := PackedStringArray()
	for id: Variant in City.IDS:
		out.append(String(id))
	return out


static func is_town(town: String) -> bool:
	return towns().has(town)


static func town_name(town: String) -> String:
	return str(TOWN_NAMES.get(town, town))


## The people of `town`; 0 for an unknown one.
static func population(town: String) -> int:
	if not is_town(town):
		return 0
	return City.by_id(StringName(town)).citizens()


static func percent(believers: int, pop: int) -> int:
	if pop <= 0:
		return 0
	return int(floor(100.0 * clampi(believers, 0, pop) / pop))


static func count_of(slot: GodSlot, town: String) -> int:
	var v: Variant = slot.believers.get(town, 0)
	return clampi(int(v) if v is int or v is float else 0, 0, population(town))


static func percent_of(slot: GodSlot, town: String) -> int:
	return percent(count_of(slot, town), population(town))


static func is_open(slot: GodSlot, town: String) -> bool:
	return town == HOME or slot.opened.has(town)


## The town whose percent opens `town`, or "".
static func opener_of(town: String) -> String:
	for key: String in OPENS:
		if OPENS[key] == town:
			return key
	return ""


static func conquered(slot: GodSlot, town: String) -> bool:
	return population(town) > 0 and percent_of(slot, town) == 100


static func conquered_towns(slot: GodSlot) -> PackedStringArray:
	var out := PackedStringArray()
	for town in towns():
		if conquered(slot, town) and not besieged(slot, town):
			out.append(town)
	return out


## Faith the conquered towns give.
static func bonus(slot: GodSlot) -> int:
	return CONQUER_FAITH * conquered_towns(slot).size()


## Believers a night fills: 0 off the main night, FILL_CAUGHT when caught, FILL_CLEAN when ascended.
static func fill_target(main: bool, ascended: bool) -> int:
	if not main:
		return 0
	return FILL_CLEAN if ascended else FILL_CAUGHT


## Banks one night's roll (`BelieverRoll.report()`: {"town", "carried_alive", "named", "fill", "lost"}) onto `slot`: the town's
## count becomes the carried who lived plus, on a main night, the named and the fill; then every town whose opener is at or above
## UNLOCK_PERCENT opens (an open town is never closed). An unknown town returns {} and changes nothing.
static func bank(slot: GodSlot, roll: Dictionary, main: bool) -> Dictionary:
	var town := str(roll.get("town", ""))
	if not is_town(town):
		return {}
	var pop := population(town)
	var before := count_of(slot, town)
	var named := int(roll.get("named", 0))
	var fill := int(roll.get("fill", 0))
	var count := clampi(int(roll.get("carried_alive", 0)) + (named + fill if main else 0), 0, pop)
	slot.believers[town] = count
	var newly := PackedStringArray()
	for opener: String in OPENS:
		var target: String = OPENS[opener]
		if not slot.opened.has(target) and percent_of(slot, opener) >= UNLOCK_PERCENT:
			slot.opened.append(target)
			newly.append(target)
	return {
		"town": town, "before": before, "count": count, "percent": percent(count, pop),
		"named": named, "fill": fill, "converts": maxi(count - clampi(int(roll.get("carried_alive", 0)), 0, pop), 0) if main else 0,
		"lost": int(roll.get("lost", 0)), "opened": newly, "conquered": count >= pop and pop > 0,
	}


## Crusade War. A town is ready for a crusade at CRUSADE_PERCENT or more.
static func crusade_ready(slot: GodSlot, town: String) -> bool:
	return is_town(town) and percent_of(slot, town) >= CRUSADE_PERCENT


## The god nights until `town`'s crusade arrives (0 or less once it is at the gates); -1 when none is planned.
static func nights_to_crusade(slot: GodSlot, town: String) -> int:
	if not slot.crusade_at.has(town):
		return -1
	return maxi(int(slot.crusade_at[town]) - slot.night, 0)


## True when a crusade is planned and no nights are left: the town's next night is the battle.
static func besieged(slot: GodSlot, town: String) -> bool:
	return slot.crusade_at.has(town) and nights_to_crusade(slot, town) <= 0


## "" (none planned), "held" (planned, more than WARN_NIGHTS away), "warned" (inside the warning), "besieged".
static func crusade_state(slot: GodSlot, town: String) -> String:
	if not slot.crusade_at.has(town):
		return ""
	var left := nights_to_crusade(slot, town)
	if left <= 0:
		return "besieged"
	return "warned" if left <= WARN_NIGHTS else "held"


## Looks at every town at the end of a banked or forfeited night (CW1, CW2): a ready town with none planned gets one WARN_NIGHTS
## away; a far-off one (more than WARN_NIGHTS) is called off if the town fell under CRUSADE_PERCENT; one inside the warning stays.
## Returns the towns newly planned.
static func plan_crusades(slot: GodSlot) -> PackedStringArray:
	var out := PackedStringArray()
	for town in towns():
		if slot.crusade_at.has(town):
			if nights_to_crusade(slot, town) > WARN_NIGHTS and not crusade_ready(slot, town):
				slot.crusade_at.erase(town)
		elif crusade_ready(slot, town):
			slot.crusade_at[town] = slot.night + WARN_NIGHTS
			out.append(town)
	return out


## A won crusade (CW6): the next arrives CRUSADE_EVERY nights from `slot.night` (call after the night counter moved on); the
## `survivors` of the militia are kept as veterans, at most a third of the host.
static func hold(slot: GodSlot, town: String, survivors: int) -> Dictionary:
	if not is_town(town):
		return {}
	var cap := CrusadeMuster.veteran_cap(town, count_of(slot, town))
	var kept := clampi(survivors, 0, cap)
	slot.crusade_at[town] = slot.night + CRUSADE_EVERY
	slot.veterans[town] = kept
	return {"town": town, "veterans": kept, "next_in": CRUSADE_EVERY, "next_at": int(slot.crusade_at[town])}


## A lost or abandoned crusade (CW7): believers fall to FALL_PERCENT of the town's people (never raised), veterans are lost and no
## crusade stays planned. Opened towns stay open.
static func fall(slot: GodSlot, town: String) -> Dictionary:
	if not is_town(town):
		return {}
	var pop := population(town)
	var before := count_of(slot, town)
	var count := mini(before, ceili(pop * FALL_PERCENT / 100.0))
	slot.believers[town] = count
	slot.veterans.erase(town)
	slot.crusade_at.erase(town)
	return {"town": town, "before": before, "count": count, "percent": percent(count, pop)}


## A won crusade's fallen (CW2-13): each of `fallen` militia figures costs FALLEN_COST believers, never taking the town below FALL_PERCENT of its
## people (a win never costs more than a loss would) and never raising it. Returns {"town", "lost", "percent_before", "percent"}; {} for an unknown town.
static func fallen_cost(slot: GodSlot, town: String, fallen: int) -> Dictionary:
	if not is_town(town):
		return {}
	var pop := population(town)
	var before := count_of(slot, town)
	var floor_count := mini(ceili(pop * FALL_PERCENT / 100.0), before)
	var count := clampi(before - maxi(fallen, 0) * FALLEN_COST, floor_count, before)
	slot.believers[town] = count
	return {"town": town, "lost": before - count, "percent_before": percent(before, pop), "percent": percent(count, pop)}


## A won crusade's banners (CW2-14): `n` more hang on `town`'s walls, up to TROPHY_CAP. Returns the number taken now (0 for an unknown town).
static func take_banners(slot: GodSlot, town: String, n: int) -> int:
	if not is_town(town):
		return 0
	var had := clampi(int(slot.trophies.get(town, 0)), 0, TROPHY_CAP)
	var now := clampi(had + maxi(n, 0), 0, TROPHY_CAP)
	slot.trophies[town] = now
	return now - had


## The felled Champion's relic (CW2-15): the id of `champion` (an index into CrusadeBook.CHAMPION_IDS) now in the Chamber, or "" if the index is out
## of range or the relic is already held.
static func bear_relic(slot: GodSlot, champion: int) -> String:
	if champion < 0 or champion >= CrusadeBook.CHAMPION_IDS.size():
		return ""
	var id: String = CrusadeBook.CHAMPION_IDS[champion]
	if slot.relics.has(id):
		return ""
	slot.relics.append(id)
	return id
