class_name CrusadeBook
extends RefCounted
## The crusade's identity (Crusade War): the night id the draw and the bank route on, the War Field pocket's id and the Faith a
## held town pays. Static; the director and the night wiring read these.

const ID := "crusade"
const FIELD := &"crusade_field"
## The crusade night's clock before the Faith clock (spec §6.1).
const DAWN := 300.0
## Faith per tier of the town a crusade is broken at.
const CRUSADE_FAITH := 20


## Crusade War 2 (spec §6.1): the tools Halcyon brings, in the order a level adds them, and the pairs that follow (levels 5, 6, 7, then again).
const TOOLS := ["tower", "catapult", "riders"]
const PAIRS := [["tower", "catapult"], ["catapult", "riders"], ["tower", "riders"]]
## The six Champions' ids, in the order of WarScenes.CHAMPIONS; one relic each.
const CHAMPION_IDS := ["aurelian", "benedict", "cassian", "eudora", "florian", "gratia"]
## id -> {"name": the Champion's short name, "relic": the relic's name} (spec §10 A9).
const RELICS := {
	"aurelian": {"name": "Ser Aurelian", "relic": "sun-helm"},
	"benedict": {"name": "Ser Benedict", "relic": "hammer"},
	"cassian": {"name": "Ser Cassian", "relic": "gilded lance-head"},
	"eudora": {"name": "Dame Eudora", "relic": "white-road shield"},
	"florian": {"name": "Ser Florian", "relic": "noon gauntlet"},
	"gratia": {"name": "Dame Gratia", "relic": "mercy veil"},
}
## The positions and works a deploy may name (spec §4); the slot's saved `deploy_last` is checked against these.
const POSITIONS := ["gate", "ford", "hill"]
const WORKS_MOST := {"stakes": 1, "oil": 2, "barricade": 1}
## What each tool is, what it brings and the answer, in verbs only (spec §6.6; no power is named).
const TOOL_WORDS := {
	"tower": {"name": "a siege tower", "brings": "A siege tower", "answer": "Burn or break it before it reaches the wall"},
	"catapult": {"name": "a catapult", "brings": "A catapult", "answer": "Break it or its crew; watch for the shadow"},
	"riders": {"name": "riders", "brings": "Riders", "answer": "They ride in from the side edge at 2:00; stakes and the hill blunt them"},
}

## Crusade War 3 (CW3-26, spec §7.1): the parts of a named veteran's name, "<given> <epithet>"; fixed lists, 24 each (a name is derived, never stored).
const VET_GIVEN: Array[String] = [
	"Aldric", "Maud", "Joss", "Edda", "Osric", "Wilf", "Hild", "Corin", "Bertha", "Garrick", "Isolde", "Tobias",
	"Agnes", "Hugh", "Mabel", "Piers", "Alys", "Roland", "Gwen", "Leofric", "Thea", "Emmet", "Wynn", "Godric",
]
const VET_EPITHET: Array[String] = [
	"the Stubborn", "Ironhand", "Greyhand", "the Steady", "the Lame", "Longshanks", "the Grim", "Oakenshield", "the Careful", "Redbeard", "the Quiet", "the Broad",
	"the Patient", "Strongarm", "the Wary", "Hardknock", "the Lean", "Blackthorn", "the Bold", "Halfhand", "the Dry", "Stonebrow", "the Tall", "the Faithful",
]
## The rank titles, by pips (1-3).
const RANK_TITLES := ["Sworn", "Sergeant", "Captain"]
## Battles that make a veteran a Sergeant, and kills that make him a Captain.
const RANK_BATTLES := 3
const RANK_KILLS := 12


## Crusade War 3 (spec §8.2; CW3-32): the commanders' names, four to a temperament; the hash picks one.
const COMMANDER_NAMES := {
	"marshal": ["Lord Aldwin", "Lady Marguerite", "Lord Hartmann", "Lady Odile"],
	"zealot": ["Brother Osric", "Sister Verena", "Brother Anselm", "Brother Lucan"],
	"siege": ["Master Corvin", "Master Halric", "Mistress Ottilie", "Master Brannoch"],
	"hunter": ["Warden Ketil", "Warden Isaura", "Warden Rennick", "Warden Sabine"],
}
## The three temperaments a later crusade may be led by, in the fixed order the hash indexes (the one that led the last crusade is left out).
const TEMPERAMENTS := ["zealot", "siege", "hunter"]


static func is_crusade(id: String) -> bool:
	return id == ID


## The muster `town` fields now: its believers and its veterans on `slot`, led by the commander of this crusade.
static func muster_for(slot: GodSlot, town: String) -> CrusadeMuster:
	var m := CrusadeMuster.make(town, Conquest.count_of(slot, town), int(slot.veterans.get(town, 0)), level_of(slot, town), champion_for(slot),
		slot.named.get(town, []))
	var lead := commander_of(slot, town)
	m.commander = String(lead.id)
	m.commander_name = String(lead.name)
	m.named_names = names_of(slot.seed, town, m.named)  # (the names are never stored: the muster carries them to the battle and the screens)
	return m


## The commander of the crusade at `town` that is `n` crusades after the first (`n` = the crusades fought there before this one): the Marshal for the first
## (CW3-32), then one of the three temperaments other than the last crusade's, indexed by hash([seed, town, n, "commander"]). Walked up from 0, so no key is
## saved and a town never has the same commander twice in a row.
static func commander_for(p_seed: int, town: String, n: int) -> String:
	var last := WarCommander.MARSHAL
	for k in range(1, maxi(n, 0) + 1):
		var pool: Array = []
		for id: String in TEMPERAMENTS:
			if id != last:
				pool.append(id)
		last = String(pool[posmod(hash([p_seed, town, k, "commander"]), pool.size())])
	return last


## The commander's name for the crusade `n` after the first at `town`: one of his temperament's four, by a hash of its own.
static func commander_name(p_seed: int, town: String, n: int) -> String:
	var id := commander_for(p_seed, town, n)
	var names: Array = COMMANDER_NAMES[id]
	return String(names[posmod(hash([p_seed, town, maxi(n, 0), "commander_name"]), names.size())])


## The commander of the next crusade at `town` on `slot`: {"id", "name"}. No slot (a dev run) is the Marshal, unnamed.
static func commander_of(slot: GodSlot, town: String) -> Dictionary:
	if slot == null:
		return {"id": WarCommander.MARSHAL, "name": ""}
	var n := maxi(int(slot.crusades.get(town, 0)), 0)
	return {"id": commander_for(slot.seed, town, n), "name": commander_name(slot.seed, town, n)}


## Halcyon's level at `town` (CW2-17): one plus the crusades fought there, won, lost or abandoned.
static func level_of(slot: GodSlot, town: String) -> int:
	return 1 + maxi(int(slot.crusades.get(town, 0)), 0)


## The tools a level asks for, before the muster says which it can man: none at 1, the tower, the catapult, the riders, then the pairs in turn.
static func tools_for(level: int) -> PackedStringArray:
	var out := PackedStringArray()
	if level < 2:
		return out
	if level <= TOOLS.size() + 1:
		out.append(TOOLS[level - 2])
		return out
	for tool: String in PAIRS[(level - TOOLS.size() - 2) % PAIRS.size()]:
		out.append(tool)
	return out


## One tool's words: {"name", "brings", "answer"} (spec §6.6, verbs only); {} for an unknown tool.
static func tool_words(tool: String) -> Dictionary:
	return (TOOL_WORDS[tool] as Dictionary).duplicate() if TOOL_WORDS.has(tool) else {}


## The Champion of the next crusade (CW2-15): the index in CHAMPION_IDS of the first one this god has not felled; -1 once all six are.
static func champion_for(slot: GodSlot) -> int:
	for i in CHAMPION_IDS.size():
		if not slot.relics.has(CHAMPION_IDS[i]):
			return i
	return -1


## A named veteran's name (CW3-26): "<given> <epithet>" from `hash([seed, town, id, "vet"])`, stepping the given name on while the whole name is one
## of `living_names` (the names of the town's other living named veterans). Deterministic; nothing is stored. If every given name is taken, the
## epithet steps too.
static func veteran_name(seed: int, town: String, id: int, living_names := PackedStringArray()) -> String:
	var h := hash([seed, town, id, "vet"])
	var g := posmod(h, VET_GIVEN.size())
	var e := posmod(h >> 8, VET_EPITHET.size())
	for _i in VET_EPITHET.size():
		for _j in VET_GIVEN.size():
			var n := "%s %s" % [VET_GIVEN[g], VET_EPITHET[e]]
			if not living_names.has(n):
				return n
			g = (g + 1) % VET_GIVEN.size()
		e = (e + 1) % VET_EPITHET.size()
	return "%s %s" % [VET_GIVEN[g], VET_EPITHET[e]]


## The name of the veteran with `id` as every id issued below it (alive, fallen or released) holds it: a name steps past all of them, so it is the same
## in every battle, on the Deploy screen and in the Results, whoever else has fallen since. Ids are serials from 0 (a town's `named_serial`).
static func name_of_id(seed: int, town: String, id: int) -> String:
	var given := PackedStringArray()
	for i in maxi(id, 0) + 1:
		given.append(veteran_name(seed, town, i, given))
	return given[maxi(id, 0)]


## The names of `list` (a town's named veterans: {"id", "kills", "battles"}), in list order. Each steps past every id issued below it, so
## two named veterans of a town never share a name and a name is his for good (CW3 fix wave).
static func names_of(seed: int, town: String, list: Array) -> PackedStringArray:
	var top := 0
	for v: Dictionary in list:
		top = maxi(top, int(v.get("id", 0)))
	var given := PackedStringArray()
	for i in top + 1:
		given.append(veteran_name(seed, town, i, given))
	var out := PackedStringArray()
	for v: Dictionary in list:
		out.append(given[maxi(int(v.get("id", 0)), 0)])
	return out


## A veteran's rank in pips (1-3): one, plus one at RANK_BATTLES battles, plus one at RANK_KILLS kills.
static func rank_of(v: Dictionary) -> int:
	return 1 + (1 if int(v.get("battles", 0)) >= RANK_BATTLES else 0) + (1 if int(v.get("kills", 0)) >= RANK_KILLS else 0)


## "Sworn", "Sergeant" or "Captain" for a rank in pips (clamped to 1-3).
static func rank_title(rank: int) -> String:
	return RANK_TITLES[clampi(rank, 1, RANK_TITLES.size()) - 1]
