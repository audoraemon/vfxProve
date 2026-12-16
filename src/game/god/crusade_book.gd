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


static func is_crusade(id: String) -> bool:
	return id == ID


## The muster `town` fields now: its believers and its veterans on `slot`.
static func muster_for(slot: GodSlot, town: String) -> CrusadeMuster:
	return CrusadeMuster.make(town, Conquest.count_of(slot, town), int(slot.veterans.get(town, 0)), level_of(slot, town), champion_for(slot))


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
