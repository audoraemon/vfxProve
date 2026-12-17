class_name WarUnits
extends RefCounted
## The Crusade War roster as data (spec §5.2, §5.3, §10): ids, stats and the design each unit wears (its own art in the people atlas or
## the war atlas since Task 12; no stand-ins). Pure and static; no node, no RNG.

## Halcyon's crusade.
const H1 := "H1" ## Crusader Footman
const H2 := "H2" ## Pikeman
const H3 := "H3" ## Crossbowman
const H4 := "H4" ## Holy Knight (mounted)
const H5 := "H5" ## Flagellant Zealot
const H6 := "H6" ## War Priest
const H7 := "H7" ## Standard Bearer
const H8 := "H8" ## Ram crew (the ram itself is not a figure)
const H9 := "H9" ## Crusade Champion
const H10 := "H10" ## Halcyon Rider (Crusade War 2: the riders' flank; carved out of the footmen)
## Our Faithful Host.
const F1 := "F1" ## Militia Spearman
const F2 := "F2" ## Militia Archer
const F3 := "F3" ## Zealot Brawler
const F4 := "F4" ## Shieldwall Veteran
const F5 := "F5" ## Prophet

const HALCYON: Array[String] = [H1, H2, H3, H4, H5, H6, H7, H8, H9, H10]
const OURS: Array[String] = [F1, F2, F3, F4, F5]

## Mounted knights' health (Person.HEALTH_KNIGHT, three soldiers).
const HEALTH_KNIGHT := 6.0
## A reach of 0 means "the town's melee reach" (Person.FIGHT_REACH); a longer one is a per-person reach.
const MELEE := 0.0

## unit -> {design, health, blow, reach, swing, pace, fearless, aura {} or {"r", "mult"}}.
const TABLE := {
	"H1": {"design": "crusader_footman", "health": 2.0, "blow": 0.5, "reach": MELEE, "swing": 0.8, "pace": 1.0, "fearless": false, "aura": {}},
	"H2": {"design": "pikeman", "health": 2.0, "blow": 0.5, "reach": 0.9, "swing": 1.0, "pace": 0.8, "fearless": false, "aura": {}},
	"H3": {"design": "crossbowman", "health": 1.0, "blow": 0.35, "reach": 7.0, "swing": 2.0, "pace": 1.0, "fearless": false, "aura": {}},
	"H4": {"design": "holy_knight", "health": 6.0, "blow": 1.0, "reach": MELEE, "swing": 0.8, "pace": 1.6, "fearless": false, "aura": {}},
	"H5": {"design": "flagellant", "health": 1.0, "blow": 0.5, "reach": MELEE, "swing": 0.6, "pace": 1.0, "fearless": true, "aura": {}},
	"H6": {"design": "war_priest", "health": 1.0, "blow": 0.0, "reach": MELEE, "swing": 1.0, "pace": 1.0, "fearless": false, "aura": {}},
	"H7": {"design": "standard_bearer", "health": 2.0, "blow": 0.0, "reach": MELEE, "swing": 1.0, "pace": 1.0, "fearless": false, "aura": {"r": 6.0, "mult": 1.25}},
	"H8": {"design": "crusader_footman", "health": 2.0, "blow": 0.5, "reach": MELEE, "swing": 0.8, "pace": 1.0, "fearless": false, "aura": {}},
	# H10 is the Halcyon Rider (spec §10 A3; its captain, "halcyon_rider_captain", is the same unit with the taller pennant, for the director to give to one rider).
	"H10": {"design": "halcyon_rider", "health": 4.0, "blow": 0.8, "reach": MELEE, "swing": 0.8, "pace": 1.8, "fearless": false, "aura": {}},
	"H9": {"design": "champion", "health": 8.0, "blow": 1.2, "reach": MELEE, "swing": 0.8, "pace": 1.0, "fearless": false, "aura": {}},
	"F1": {"design": "militia_spear", "health": 2.0, "blow": 0.5, "reach": 0.9, "swing": 0.8, "pace": 1.0, "fearless": false, "aura": {}},
	"F2": {"design": "militia_archer", "health": 1.0, "blow": 0.35, "reach": 7.0, "swing": 2.0, "pace": 1.0, "fearless": false, "aura": {}},
	"F3": {"design": "zealot_brawler", "health": 1.5, "blow": 0.6, "reach": MELEE, "swing": 0.8, "pace": 1.4, "fearless": false, "aura": {}},
	"F4": {"design": "shield_veteran", "health": 3.0, "blow": 0.6, "reach": MELEE, "swing": 0.8, "pace": 1.0, "fearless": false, "aura": {}},
	"F5": {"design": "prophet", "health": 2.0, "blow": 0.0, "reach": MELEE, "swing": 1.0, "pace": 1.0, "fearless": false, "aura": {"r": 6.0, "mult": 1.2}},
}


static func known(unit: String) -> bool:
	return TABLE.has(unit)


## The unit's stats (a copy); {} for an unknown unit.
static func stats(unit: String) -> Dictionary:
	if not TABLE.has(unit):
		return {}
	var row: Dictionary = TABLE[unit]
	var out := row.duplicate(true)
	out.erase("design")
	return out


## The roster's design name ("" for an unknown unit).
static func design(unit: String) -> String:
	return str(TABLE[unit]["design"]) if TABLE.has(unit) else ""


static func is_halcyon(unit: String) -> bool:
	return HALCYON.has(unit)
