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
## Crusade War 4 (the Great Host, spec 5.1): this many fallen militia figures cost the town one believer on a won crusade (a host of 250 is a fifth of a town; its dead cost a fifth as much each as they did).
## The banners the town's walls show, and the most banners kept.
const FALLEN_PER_BELIEVER := 5
const TROPHY_SHOW := 6
const TROPHY_CAP := 99
## The crusades fought at one town are counted this far (the commander walk reads the count, so it must not stop at the banners' 99).
const CRUSADES_CAP := 999
## Crusade War 3 (CW3-26, CW3-28): the most named veterans a town keeps, the number a won crusade fills to when the town keeps that many
## veterans, and the kills that earn a free name. The units whose survivors may be named (the militia: spearmen, archers, veterans).
const NAMED_MAX := 5
const NAMED_MIN := 3
const NAME_KILLS := 3
const NAMEABLE := ["F1", "F2", "F4"]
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


## A won crusade's fallen (CW2-13, CW4 5.1): every FALLEN_PER_BELIEVER of `fallen` militia figures (rounded up) costs one believer, never taking the town below FALL_PERCENT of its
## people (a win never costs more than a loss would) and never raising it. Returns {"town", "lost", "percent_before", "percent"}; {} for an unknown town.
static func fallen_cost(slot: GodSlot, town: String, fallen: int) -> Dictionary:
	if not is_town(town):
		return {}
	var pop := population(town)
	var before := count_of(slot, town)
	var floor_count := mini(ceili(pop * FALL_PERCENT / 100.0), before)
	var count := clampi(before - ceili(maxf(float(fallen), 0.0) / float(FALLEN_PER_BELIEVER)), floor_count, before)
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


## Named veterans after a crusade (CW3-26 to CW3-30; spec §7.2). `fought` is the outcome's "crusade" dict: "won" (bool), "kills"
## {figure key -> {"kills": int, "named_id": int (-1 for an unnamed figure), "unit": String, "alive": bool (default true), "slot": int (tie order)}}
## and "named_fell" (ids). Call after `fallen_cost` and `hold`, so `slot.veterans[town]` is the veterans kept. Pure: no node, no RNG.
## A won crusade: the named who fell are gone for good ("fell"); the living gain a battle and this battle's kills and may rise in rank
## ("promoted"); free places (NAMED_MAX, and never more than the veterans kept) go to surviving militia (NAMEABLE units) with NAME_KILLS kills, most
## kills first, then the lower slot, then the key; if that leaves fewer than NAMED_MIN and the town keeps at least NAMED_MIN veterans, the next best
## survivors by kills fill to NAMED_MIN ("new"). Named beyond the veterans kept are released ("released", fewest kills first). A lost or abandoned
## crusade ("won" false) loses every named veteran ("lost") and clears the list. Every entry is {"id", "name", "kills", "battles", "rank"};
## "living" is the list after. An unknown town returns {} and changes nothing.
static func name_veterans(slot: GodSlot, town: String, fought: Dictionary) -> Dictionary:
	if not is_town(town):
		return {}
	var list: Array = []
	for v: Dictionary in slot.named.get(town, []):
		list.append(v.duplicate())
	var names := CrusadeBook.names_of(slot.seed, town, list)
	var out := {"fell": [], "new": [], "promoted": [], "living": [], "lost": [], "released": []}
	if not bool(fought.get("won", false)):
		for i in list.size():
			out.lost.append(_named_row(list[i], names[i]))
		slot.named.erase(town)
		return out
	var kills: Dictionary = fought.get("kills", {}) if fought.get("kills", {}) is Dictionary else {}
	var gone := {}
	for id: Variant in fought.get("named_fell", []):
		if id is int or id is float:
			gone[int(id)] = true
	var gained := {}  # named id -> kills this battle
	for key: Variant in kills:
		var k: Variant = kills[key]
		if k is Dictionary and (k.get("named_id", -1) is int or k.get("named_id", -1) is float) and int(k.get("named_id", -1)) >= 0:
			var nid := int(k.get("named_id", -1))
			gained[nid] = int(gained.get(nid, 0)) + clampi(int(k.get("kills", 0)), 0, 999)
	var keep: Array = []
	for i in list.size():
		var v: Dictionary = list[i]
		var total := clampi(int(v.kills) + int(gained.get(int(v.id), 0)), 0, 999)
		if gone.has(int(v.id)):
			v.kills = total
			out.fell.append(_named_row(v, names[i], int(gained.get(int(v.id), 0))))
			continue
		var before := CrusadeBook.rank_of(v)
		v.kills = total
		v.battles = mini(int(v.battles) + 1, 99)
		keep.append(v)
		if CrusadeBook.rank_of(v) > before:
			out.promoted.append(_named_row(v, names[i], int(gained.get(int(v.id), 0))))
	var room := mini(NAMED_MAX, int(slot.veterans.get(town, 0)))
	if keep.size() > room:
		keep.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.kills) > int(b.kills) or (int(a.kills) == int(b.kills) and int(a.id) < int(b.id)))
		for v: Dictionary in keep.slice(room):
			out.released.append(_named_row(v, CrusadeBook.name_of_id(slot.seed, town, int(v.id)), int(gained.get(int(v.id), 0))))
		keep = keep.slice(0, room)
		keep.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.id) < int(b.id))
	var pool: Array = []
	for key: Variant in kills:
		var k: Variant = kills[key]
		if not (k is Dictionary) or int(k.get("named_id", -1)) >= 0 or not bool(k.get("alive", true)) or not NAMEABLE.has(str(k.get("unit", ""))):
			continue
		pool.append({"key": str(key), "kills": clampi(int(k.get("kills", 0)), 0, 999), "slot": int(k.get("slot", 0))})
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.kills != b.kills:
			return a.kills > b.kills
		return a.slot < b.slot if a.slot != b.slot else a.key < b.key)
	var free := room - keep.size()
	var earned := 0
	while earned < pool.size() and earned < free and int(pool[earned].kills) >= NAME_KILLS:
		earned += 1
	var take := earned
	if keep.size() + earned < NAMED_MIN and room >= NAMED_MIN:
		take = mini(mini(NAMED_MIN - keep.size(), free), pool.size())
	var serial := int(slot.named_serial.get(town, 0))
	for v: Dictionary in keep:
		serial = maxi(serial, int(v.id) + 1)
	var fresh: Array = []
	for i in take:
		fresh.append({"id": serial, "kills": int(pool[i].kills), "battles": 1})
		serial += 1
	keep.append_array(fresh)
	var final_names := CrusadeBook.names_of(slot.seed, town, keep)
	for i in keep.size():
		var row := _named_row(keep[i], final_names[i], int(gained.get(int(keep[i].id), 0)) if i < keep.size() - fresh.size() else int(keep[i].kills))
		out.living.append(row)
		if i >= keep.size() - fresh.size():
			out.new.append(row)
	for p: Dictionary in out.promoted:
		for row: Dictionary in out.living:
			if int(row.id) == int(p.id):
				p.name = row.name
	if keep.is_empty():
		slot.named.erase(town)
	else:
		slot.named[town] = keep
	slot.named_serial[town] = serial
	return out


static func _named_row(v: Dictionary, name: String, battle := 0) -> Dictionary:
	return {"id": int(v.id), "name": name, "kills": int(v.kills), "battles": int(v.battles), "rank": CrusadeBook.rank_of(v), "battle": battle}
