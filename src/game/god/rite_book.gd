class_name RiteBook
extends RefCounted
## The Awaken rites and the gifts they steal, as data rows (god P3, mission spec MS §1 "data rows in a new RiteBook", §4; plan Ruling P3-1).
## A rite is a mission the god plays once at its level cap to cross into the next tier; winning it raises the tier, gives AWAKEN_POINTS and
## steals one gift that works on every later Endless night. The rites of levels 10, 20, 30 and 40 are the Cube's four chambers. All statics; nothing is
## written here (GodNight banks the outcome, GodSlot holds the gifts).

## The first rite's mission id: the Cube's Tier 1 chamber (Cube Awaken §9; the town rite The First Taste retired).
const SAPLING := CubeChamber.T1
## The higher Awakens' mission ids (levels 20, 30 and 40): the Cube's higher chambers.
const YOUNG := CubeChamber.T2
const ELDER := CubeChamber.T3
const ANCIENT := CubeChamber.T4
## The first stolen gift: the Lantern's bell takes longer to climb (MS §4).
const WATCHFUL_BELL := "watchful_bell"
## What the Watchful Bell multiplies a bell's climb time by (MS §4, R12; *tunable*): 20% longer.
const WATCHFUL_CLIMB := 1.2
## The gifts of the higher Awakens (higher Awakens §5): their ids and what each multiplies by (*tunable*).
const WALLS_THAT_HOLD := "walls_that_hold"
const PLAGUES_STAY_AWAY := "plagues_stay_away"
const HALCYONS_VOICE := "halcyons_voice"
## Walls that Hold: buildings take this many times the damage.
const WALLS_DAMAGE := 1.2
## Plagues Stay Away: sickness, curses and madness spread this many times as often.
const PLAGUES_SPREAD := 1.25
## Halcyon's Voice: guards and clergy take fright from this many times as far, and freeze this many times shorter.
const HALCYON_PANIC := 1.2

## The rites, by the god level that opens them (a god at the cap of its tier plays the rite for that level). `stage` is what the tree grows
## into, `gift` the gift id won, `plate` the Prepare briefing and `lose_line` how it is lost.
const RITES := [
	{"level": 10, "id": SAPLING, "name": "The Sapling", "stage": "Sapling", "gift": WATCHFUL_BELL,
		"plate": "Plant the seed in the Cube. Grow a Sapling before dawn.", "lose_line": "Dawn comes, or too few believers are left."},
	{"level": 20, "id": YOUNG, "name": "The Young Tree", "stage": "Young Tree", "gift": WALLS_THAT_HOLD,
		"plate": "Plant a new seed in the Cube. Grow a Young Tree before dawn.", "lose_line": "Dawn comes, or too few believers are left."},
	{"level": 30, "id": ELDER, "name": "The Elder Tree", "stage": "Elder Tree", "gift": PLAGUES_STAY_AWAY,
		"plate": "Plant a new seed in the Cube. Grow an Elder Tree before dawn.", "lose_line": "Dawn comes, or too few believers are left."},
	{"level": 40, "id": ANCIENT, "name": "The Ancient Tree", "stage": "Ancient Tree", "gift": HALCYONS_VOICE,
		"plate": "Plant a new seed in the Cube. Grow an Ancient Tree before dawn.", "lose_line": "Dawn comes, or too few believers are left."},
]

## The gifts a rite steals: the name the hub and results show, the effect line, its short words for a crowded briefing, what the plate says was
## stolen and the numbers it carries.
const GIFTS := {
	WATCHFUL_BELL: {"name": "The Watchful Bell", "effect": "The bell takes 20% longer to ring", "short": "slower bell",
		"stolen": "a bell ringer takes 20% longer to start the toll", "climb": WATCHFUL_CLIMB},
	WALLS_THAT_HOLD: {"name": "Walls that Hold", "effect": "Buildings take 20% more damage", "short": "weaker walls",
		"stolen": "the town's walls crack 20% sooner", "damage": WALLS_DAMAGE},
	PLAGUES_STAY_AWAY: {"name": "Plagues Stay Away", "effect": "Sickness, curses and madness spread 25% faster", "short": "faster plagues",
		"stolen": "sickness, curses and madness spread 25% faster", "spread": PLAGUES_SPREAD},
	HALCYONS_VOICE: {"name": "Halcyon's Voice", "effect": "Guards and clergy panic 20% sooner", "short": "quicker panic",
		"stolen": "guards and clergy panic 20% sooner", "panic": HALCYON_PANIC},
}


## True when `id` is a rite's mission id.
static func has(id: String) -> bool:
	for r: Dictionary in RITES:
		if r.id == id:
			return true
	return false


## The row of rite `id` (a copy), or {} when there is none.
static func row(id: String) -> Dictionary:
	for r: Dictionary in RITES:
		if r.id == id:
			return r.duplicate()
	return {}


## The row of the rite a god at `level` plays, or {} when none is written for that level.
static func at_level(level: int) -> Dictionary:
	for r: Dictionary in RITES:
		if int(r.level) == level:
			return r.duplicate()
	return {}


## The rite's mission def (MissionBook.get_mission), or null for an id that is not a rite (no error: unlike TierBook.board, a non-rite is an
## ordinary question here).
static func def(id: String) -> MissionDef:
	if not has(id):
		return null
	return TierBook.checked(MissionBook.get_mission(id), id)


## The gift's name, "" for an unknown id.
static func gift_name(id: String) -> String:
	return String(GIFTS.get(id, {}).get("name", ""))


## The gift's short words ("slower bell"), "" for an unknown id.
static func gift_short(id: String) -> String:
	return String(GIFTS.get(id, {}).get("short", ""))


## The gift's effect line, "" for an unknown id.
static func gift_effect(id: String) -> String:
	return String(GIFTS.get(id, {}).get("effect", ""))


## The win plate's lines (MS §5): the tier crossed into, the points, and the gift stolen. Empty for a non-rite.
@warning_ignore("integer_division")
static func plate_lines(id: String) -> PackedStringArray:
	var r := row(id)
	if r.is_empty():
		return PackedStringArray()
	var next_tier: int = int(r.level) / GodSlot.LEVELS_PER_TIER + 1
	var gift: Dictionary = GIFTS.get(r.gift, {})
	return PackedStringArray(["AWAKENED - %s" % TierBook.tier_name(next_tier).to_upper(), "+%d ability points" % GodSlot.AWAKEN_POINTS,
		"Stolen: %s - %s" % [gift.get("name", ""), gift.get("stolen", "")]])


## The product of the known gifts' climb scales: what Crowd.climb_scale becomes on a night (MS §4). Exactly 1.0 for no gifts or unknown ids.
static func climb_scale(gifts: PackedStringArray) -> float:
	return scale(gifts, "climb")


## The product of the known gifts' `what` numbers ("climb", "damage", "spread", "panic"). Exactly 1.0 for no gifts, unknown ids
## or gifts that do not carry it.
static func scale(gifts: PackedStringArray, what: String) -> float:
	var out := 1.0
	for g in gifts:
		if GIFTS.has(g) and GIFTS[g].has(what):
			out *= float(GIFTS[g][what])
	return out
