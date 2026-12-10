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
		2: {
			"escorts_per_watchman": 1,
			"card_lines": ["Each watchman runs with an escort", "Organized town · dawn 5:30"],
			"info": {
				"purpose": "A star falls, and three watchmen mean to wake the bell, each with an escort at his side. A warning that reaches the Temple loses the night.",
				"cards": [
					{"title": "The watchmen", "text": "Each waits at a gate post, then runs for the bellkeeper at his own time. Stop him first.", "spot": "watchman"},
					{"title": "The escorts", "text": "A soldier stands by each watchman. If he sees the kill, he carries it on; if his man is led out, he picks it up once.", "spot": "escort"},
					{"title": "The bellkeeper", "text": "A warning that reaches him rings the bell, and then he runs for the Temple himself.", "spot": "keeper"},
					{"title": "The bell tower", "text": "Break the bell and the runners walk instead. That only buys time; it never wins the night.", "spot": "tower"},
					{"title": "The Temple", "text": "A warning that reaches its door loses the night. Stop the runner before it.", "spot": "temple"},
					{"title": "The clock", "text": "The watchmen set off about twenty seconds apart, the first 0:20 into the night. Dawn with a warning alive loses.", "spot": ""},
				],
			},
		},
	},

	"tax_collector": {
		1: {"card_lines": ["Three collectors on their rounds", "Unaware town · dawn 5:00"]},
		2: {
			"teams": 4,
			"guards_per_collector": 1,
			"coin_total": 130,
			"quota": 65,
			"card_lines": ["Four collection teams, each guarded", "Organized town · dawn 5:30"],
			"info": {
				"purpose": "The crown sends four guarded collectors to the debtors' doors. Coin that reaches the Treasury is the crown's. Keep it to about sixty of the 130 before dawn.",
				"cards": [
					{"title": "The collectors", "text": "Four walk their own rounds of three doors each, taking the coin and carrying the satchel to the Treasury.", "spot": "collector:0"},
					{"title": "The guards", "text": "A soldier walks with each. If he sees his collector fall, he takes up the satchel and walks on, once.", "spot": "collector:3"},
					{"title": "A debtor's door", "text": "He stands there eight seconds. Confuse him then, or ruin the house, and its coin is lost.", "spot": "debtor"},
					{"title": "The Treasury", "text": "Coin that gets in is secured for good. Stop the satchel on the road, before this gate.", "spot": "treasury"},
					{"title": "The quota", "text": "The crown needs about sixty of the 130 coin, so most of the four rounds must be stopped.", "spot": ""},
				],
			},
		},
	},

	"spoiled_harvest": {
		1: {"card_lines": ["Three granaries, the crown's carts", "Unaware town · dawn 5:00"]},
		2: {
			"card_lines": ["Two farm districts, more carters", "Organized town · dawn 5:30"],
			## A fourth granary, a dwelling by the north wall: two granaries stand by the north fields (north-east, north-west), two by the south and east fields
			## (south-west, south-east). Its own stock, so the two biggest stores spoiled (40 + 35) leave 60 of the 135: two are not enough, a third or one more lost load wins.
			"store_spots": [Vector2(-9.0, 12.0), Vector2(12.0, 12.0), Vector2(12.0, -12.0), Vector2(-9.0, -12.0)],
			"store_names": ["south-west", "south-east", "north-east", "north-west"],
			"stock_table": [40, 30, 30, 35],
			"load_table": [20, 15, 15, 8],
			## Five carters: a granary has a second one by the door.
			"crew_choices": [[2, 1, 1, 1], [1, 2, 1, 1], [1, 1, 2, 1], [1, 1, 1, 2]],
			"quota": 60,
			"info": {
				"purpose": "Carts empty the crown's four granaries toward the Citadel, and the crown needs sixty of its 135. Spoil it, or stop the carts, before enough arrives.",
				"cards": [
					{"title": "The granaries", "text": "Burn it, rot it or bring it down and its store is lost. Its watchmen beat out fires, never rot.", "spot": "granary:0"},
					{"title": "Two districts", "text": "Two granaries stand by the north fields, two by the south and east fields. Spoil one side and the other still hauls.", "spot": "granary:3"},
					{"title": "The staged load", "text": "The next load waits in sacks at the door. Lift or crush it and only that load is lost.", "spot": "sacks:1"},
					{"title": "The carters", "text": "A carter loads ten seconds, then hauls to the Citadel. Stop him and that load is lost.", "spot": "carter:2"},
					{"title": "The reserve", "text": "Each load that reaches the Citadel counts for the crown. Dawn ends the night too.", "spot": ""},
				],
			},
		},
	},

	"lost_lamb": {
		1: {"card_lines": ["One acolyte hides from the Temple", "Unaware town · dawn 5:00"]},
		2: {"faithful_count": 3, "need": 2, "searchers": true, "hunt_at": 60.0, "hunt_size": 2,
			"card_lines": ["Three faithful, organized searches", "Organized town · dawn 5:30"],
			"info": {"purpose": "Three faithful hide in the town, afraid of the Temple, and its men search for them. Get two of them out through a clear gate before dawn.",
				"cards": [
					{"title": "The faithful", "text": "Each hides at his own spot and sets out for a gate that is clear. Two must get out: a second one lost loses the night.", "spot": "acolyte"},
					{"title": "The Side Gate", "text": "One warden watches it, and a patrol crosses it. Clear it of watchers and they walk out.", "spot": "way:0"},
					{"title": "The West Gate", "text": "Two posts and two patrols watch it. They leave only by a clear way: clear it, or lead them out through it.", "spot": "way:1"},
					{"title": "The investigator", "text": "He leaves the Temple at once, searches doorways, then walks after the nearest of them. Stop or delay him.", "spot": "investigator"},
					{"title": "The searchers", "text": "At 1:00 the Temple sends two searchers, each after one of the faithful. They find one behind a door.", "spot": "searcher"},
					{"title": "The patrols", "text": "A patrolman who sees one of them seizes him and marches him back to the Temple.", "spot": "patrol"},
				]}},
	},

	"first_prayers": {
		1: {"card_lines": ["The poor wait to be answered", "Unaware town · dawn 5:00"]},
		# Mission Cards §6.5: no shrine at 0:00 -- a keeper (DO NOT KILL) raises one at a drawn hidden spot, a patrol of two in place of the door's guards
		# tears down a shrine it sees in use, and the keeper raises it once more (PrayersBoardDirector's Tier 2 knobs; `need` stays 3, the spots are drawn).
		2: {"shrine_raised_at_start": false, "shrine_patrol": 2, "rebuilds": 1,
			"card_lines": ["No shrine yet: raise one in secret", "Organized town · dawn 5:30"],
			"info": {
				"purpose": "The poor have no shrine yet. A keeper sets out to build one in secret. Three of the poor must pray there, kept from the patrol's eyes, and come up believing.",
				"cards": [
					{"title": "The keeper", "text": "He walks to a hidden spot and builds the shrine there. Keep him alive until it stands: the night needs it.", "spot": "keeper"},
					{"title": "The secret shrine", "text": "The poor go down only once it stands and no patrol is close. Each prayer takes twenty seconds below.", "spot": "shrine"},
					{"title": "The patrol", "text": "Two Faithful walk between the hidden spots. One who sees the shrine in use pulls it down. A wonder turns him.", "spot": "patrol"},
					{"title": "One more chance", "text": "Pulled down once, the keeper builds it again at the next spot. Pulled down twice, or no keeper, loses.", "spot": ""},
					{"title": "Those who want a sign", "text": "A doubter walks to the shrine once a wonder lands near him, if it does not touch him.", "spot": "doubter"},
					{"title": "The afraid", "text": "A frightened man will not pray while his brother watches. At 1:00 and 1:30 a brother leads his to the Temple.", "spot": "afraid"},
				],
			},
		},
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
