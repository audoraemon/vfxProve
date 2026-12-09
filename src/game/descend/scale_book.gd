class_name ScaleBook
extends RefCounted
## The tier profiles (Mission Cards §5): what a mission family adds when it is played above its own tier. Pure data plus lookups.
## A row is {"card_lines": [two lines], "towns": [..]?, "info": {}?, <knob>: value}; the knobs go to the family's board hook
## (TierBook.board() hands it profile(id, tier)), which installs a MissionDef.tune only when there are any. A Tier 1 row carries
## card lines only, so Tier 1 stays exact. One block per family, a stub `2: {}` per Tier 1 family for its own task to fill.
## An empty row counts as no row.
## `info` (Mission Info Panel, Mission Cards §6.6) is {"purpose": String, "cards": [{"title", "text", "spot"}, ...]}. Each key present
## replaces that section of MissionInfo.BOOK for this tier (a key left out keeps the book's); `cards` replaces the whole array, so give
## all 3-6 cards, verbs only, within MissionInfo's limits. Leave `info` out when the Tier 1 text still tells the truth.

const DEFAULT_TOWN := "aldermere"
## The keys that are display data, not knobs.
const DISPLAY_KEYS := ["card_lines", "towns", "info"]

const PROFILES := {
	"warning": {
		1: {"card_lines": ["Three unprotected watchmen", "Unaware town · dawn 5:00"]},
		2: {},  # Task 9 fills this
	},

	"tax_collector": {
		1: {"card_lines": ["Three collectors on their rounds", "Unaware town · dawn 5:00"]},
		2: {
			"teams": 4,
			"guards_per_collector": 1,
			"coin_total": 130,
			"quota": 80,
			"card_lines": ["Four collection teams, each guarded", "Organized town · dawn 5:30"],
			"info": {
				"purpose": "The crown sends four guarded collectors to the debtors' doors. Coin that reaches the Treasury is the crown's. Keep it under eighty of the 130 before dawn.",
				"cards": [
					{"title": "The collectors", "text": "Four walk their own rounds of three doors each, taking the coin and carrying the satchel to the Treasury.", "spot": "collector:0"},
					{"title": "The guards", "text": "A soldier walks with each collector and sees what happens to him. Draw him off before you strike.", "spot": "collector:3"},
					{"title": "A debtor's door", "text": "He stands there eight seconds. Confuse him then, or ruin the house, and its coin is lost.", "spot": "debtor"},
					{"title": "The Treasury", "text": "Coin that gets in is secured for good. Stop the satchel on the road, before this gate.", "spot": "treasury"},
					{"title": "The quota", "text": "The crown needs eighty of the 130 coin. When a collector falls, his doors pass to the nearest one still walking.", "spot": ""},
				],
			},
		},
	},

	"spoiled_harvest": {
		1: {"card_lines": ["Three granaries, the crown's carts", "Unaware town · dawn 5:00"]},
		2: {},  # Task 11 fills this
	},

	"lost_lamb": {
		1: {"card_lines": ["One acolyte hides from the Temple", "Unaware town · dawn 5:00"]},
		2: {},  # Task 12 fills this
	},

	"first_prayers": {
		1: {"card_lines": ["The poor wait to be answered", "Unaware town · dawn 5:00"]},
		2: {},  # Task 13 fills this
	},

	"three_omens": {
		2: {"card_lines": ["Three signs for three crowds", "Organized town · dawn 5:30"]},
	},

	"feud": {
		2: {"card_lines": ["Turn two districts on each other", "Organized town · dawn 5:30"]},
	},

	"mask": {
		2: {"card_lines": ["Two Eyes hide among twelve", "Organized town · dawn 5:30"]},
	},

	"usurper": {
		2: {"card_lines": ["Unseat two officers of the guard", "Organized town · dawn 5:30"]},
	},

	"trial": {
		2: {"card_lines": ["Break two conditions of the trial", "Organized town · dawn 5:30"]},
	},
}


## A test seam: id -> {tier -> row}, laid over PROFILES by profile(). Tests reset it to {}.
static var extra_rows := {}


## The row of `id` at `tier`: a copy, {} when there is none (an empty row counts as none).
static func profile(id: String, tier: int) -> Dictionary:
	var rows: Dictionary = PROFILES.get(id, {})
	var row: Dictionary = rows.get(tier, {})
	if extra_rows.has(id) and (extra_rows[id] as Dictionary).has(tier):
		row = extra_rows[id][tier]
	return row.duplicate(true)


## The row's two card lines; empty when there is no row.
static func card_lines(id: String, tier: int) -> PackedStringArray:
	var out := PackedStringArray()
	for line in profile(id, tier).get("card_lines", []):
		out.append(str(line))
	return out


## The highest tier of `id` with a row that serves `town`, never below its own board tier.
static func top_tier(id: String, town := DEFAULT_TOWN) -> int:
	var top := TierBook.board_tier(id)
	var rows: Dictionary = PROFILES.get(id, {})
	for tier: int in rows:
		var p := profile(id, tier)
		if p.is_empty() or tier <= top:
			continue
		if (p.get("towns", [DEFAULT_TOWN]) as Array).has(town):
			top = tier
	if force_supported >= 1 and town == DEFAULT_TOWN:  # the test seam: Aldermere serves every tier up to it
		top = maxi(top, force_supported)
	return top


## The tier a card plays at: the wanted one, held to what the family supports in `town`, never below its own.
static func play_tier(id: String, wanted: int, town := DEFAULT_TOWN) -> int:
	return maxi(mini(wanted, top_tier(id, town)), TierBook.board_tier(id))


## A test seam: 1 or more makes supported(f) mean `f <= force_supported`; -1 (the default) leaves the profile tables in charge.
static var force_supported := -1


## Whether a difficulty floor is playable: every family on tiers 1..floor-1 has a row at `floor`.
static func supported(floor: int) -> bool:
	if force_supported >= 1:
		return floor <= force_supported
	for tier in range(1, floor):
		for id in TierBook.missions(tier):
			if profile(id, floor).is_empty():
				return false
	return true


## The row without its display keys: what the hook tunes the director with.
static func knobs(p: Dictionary) -> Dictionary:
	var out := p.duplicate(true)
	for k in DISPLAY_KEYS:
		out.erase(k)
	return out


## Chains onto `m.tune` a pass that sets each knob on the director (a property of that name; a knob the director lacks is a push_error and is skipped).
## Does nothing for no knobs, so a Tier 1 mission is untouched.
static func install_knobs(m: MissionDef, p: Dictionary) -> void:
	var k := knobs(p)
	if k.is_empty():
		return
	var inner := m.tune
	m.tune = func(d: MissionDirector) -> void:
		if inner.is_valid():
			inner.call(d)
		for key: String in k:
			if not key in d:
				push_error("ScaleBook: %s has no knob '%s'" % [d.get_script().resource_path if d.get_script() != null else d, key])
				continue
			d.set(key, k[key])
