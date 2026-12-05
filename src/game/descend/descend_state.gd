class_name DescendState
extends RefCounted
## Where the god stands on the tier board (v0.11 M1, spec §3): the nights played, the believers banked, the highest tier
## open, the missions cleared, the upgrades bought and the powers unlocked, and each mission's bests. It is the save's
## [descend] section; [campaign] is the Lantern campaign's and never touched here.

const SECTION := "descend"
## The upgrades (spec §3.4, first guesses): the n-th +1 DP costs DP_STEP x n believers, DP_LIMIT at most; the one +1 slot
## costs SLOT_PRICE; unlocking a power costs UNLOCK_PER_DP x its DP. A power costing STARTING_DP or less starts unlocked.
const DP_STEP := 25
const DP_LIMIT := 6
const SLOT_PRICE := 150
const SLOT_LIMIT := 1
const UNLOCK_PER_DP := 15
const STARTING_DP := 2
## The v0.10 board missions whose wins carry over to their ★ missions as cleared (spec §3.5).
const CARRIED := ["warning", "long_night", "last_judgement"]
## How many banked wish source ids the save remembers.
const BANKED_LIMIT := 64

## Board nights played to their end, won or lost (spec §3.3).
var night := 0
var believers := 0
## The highest tier open (spec §3.2); a tier never closes again.
var open_tier := 1
## Missions whose main objective was done in some night, ascended or caught after it.
var cleared := PackedStringArray()
var dp_bought := 0
var slot_bought := 0
## Powers bought on the Upgrades screen; the starting ones are never listed.
var unlocked := PackedStringArray()
## Per mission (spec §3.5): seconds from the night's start to its main objective at its fastest clear, and the most wishes
## granted and banked in one night.
var fastest := {}
var most_wishes := {}
## The last BANKED_LIMIT wish source ids banked (Wish Rework spec §6.3): a source id already here banks nothing again, so a replayed
## seed (a retry from the results, a re-entry) pays each wish once.
var banked_wishes := PackedStringArray()


## The power starts unlocked: it costs STARTING_DP or less (24 of today's 68).
static func starting(key: String) -> bool:
	var p := PowerBook.get_power(key)
	return not p.is_empty() and int(p.dp) <= STARTING_DP


func is_unlocked(key: String) -> bool:
	return starting(key) or unlocked.has(key)


## Every power still locked, in PowerBook's order: greyed in the board's draft (spec §3.4).
func locked() -> PackedStringArray:
	var out := PackedStringArray()
	for key in PowerBook.keys():
		if not is_unlocked(key):
			out.append(key)
	return out


## The next +1 DP's price: DP_STEP x n for the n-th.
func dp_price() -> int:
	return DP_STEP * (dp_bought + 1)


static func unlock_price(key: String) -> int:
	return UNLOCK_PER_DP * int(PowerBook.get_power(key).get("dp", 0))


## What `what` costs: "dp", "slot", or a power key.
func price(what: String) -> int:
	match what:
		"dp":
			return dp_price()
		"slot":
			return SLOT_PRICE
	return unlock_price(what)


## Why `what` cannot be bought, or "" when it can: "limit" (none left to buy), "unknown" (no such power), "owned" (a power
## already unlocked), "believers" (too few).
func refusal(what: String) -> String:
	if what == "dp":
		if dp_bought >= DP_LIMIT:
			return "limit"
	elif what == "slot":
		if slot_bought >= SLOT_LIMIT:
			return "limit"
	elif PowerBook.get_power(what).is_empty():
		return "unknown"
	elif is_unlocked(what):
		return "owned"
	if believers < price(what):
		return "believers"
	return ""


## Buys `what`, spending its price; false, and nothing spent, when refusal() says why not.
func buy(what: String) -> bool:
	if refusal(what) != "":
		return false
	believers -= price(what)
	match what:
		"dp":
			dp_bought += 1
		"slot":
			slot_bought += 1
		_:
			unlocked.append(what)
	return true


## How many of `tier`'s missions are cleared.
func cleared_in(tier: int) -> int:
	var n := 0
	for id in TierBook.missions(tier):
		n += 1 if cleared.has(id) else 0
	return n


func is_open(tier: int) -> bool:
	return tier >= 1 and tier <= open_tier


## Opens every tier the rule now opens (spec §3.2: Tier T+1 once TierBook.need(T) of Tier T's missions are cleared), never
## closing one. Returns the highest tier newly opened, or 0.
func refresh_open() -> int:
	var was := open_tier
	while open_tier < TierBook.NAMES.size() and cleared_in(open_tier) >= TierBook.need(open_tier):
		open_tier += 1
	return open_tier if open_tier > was else 0


## A locked tier's rule (spec §3.1): "Clear 3 Omen missions" -- how many of the tier before it.
static func lock_text(tier: int) -> String:
	var n := TierBook.need(tier - 1)
	return "Clear %d %s mission%s" % [n, TierBook.tier_name(tier - 1), "" if n == 1 else "s"]


## The results' tier line (spec §6): "Omen 1 / 2 cleared: one more opens Wrath", "...: Wrath is open". v0.11 M6 (Decision 251): the last
## tier counts all its missions, "Ascendance 2 / 5 cleared", and with every board mission cleared "...: every tier is cleared".
func progress_line(tier: int) -> String:
	var n := cleared_in(tier)
	if tier >= TierBook.NAMES.size():
		var last := "%s %d / %d cleared" % [TierBook.tier_name(tier), n, TierBook.missions(tier).size()]
		return last + (": every tier is cleared" if all_cleared() else "")
	var need := TierBook.need(tier)
	var head := "%s %d / %d cleared" % [TierBook.tier_name(tier), mini(n, need), need]
	var next := TierBook.tier_name(tier + 1)
	if is_open(tier + 1):
		return "%s: %s is open" % [head, next]
	var left := need - n
	return "%s: %s" % [head, ("one more opens " + next) if left == 1 else ("%d more open %s" % [left, next])]


## Every board mission is cleared (v0.11 M6, mission spec §4, Decision 252): the board complete.
func all_cleared() -> bool:
	for id in TierBook.all():
		if not cleared.has(id):
			return false
	return true


## Banks a finished board night for the mission `id` (spec §3.3, §6) and returns what changed, for the results. `outcome` is
## Descent.report()'s "descend": `main` (its main objective done), `main_time` (seconds from the night's start to it),
## `earned` (the believers it banks; Descent has already counted a loss or a caught night out) and `kept` (wishes granted and
## banked). Every night counts, won or lost.
func bank(id: String, outcome: Dictionary) -> Dictionary:
	night += 1
	var shown := outcome
	outcome = fresh_outcome(banked_wishes, outcome)
	show_paid(shown, outcome)
	var earned := maxi(int(outcome.get("earned", 0)), 0)
	believers += earned
	var kept := _keep_bests(id, outcome)
	remember_sources(banked_wishes, outcome)
	var opened := refresh_open()
	return {"believers": earned, "total": believers, "night": night, "cleared": kept.main, "first_clear": kept.first, "opened": opened,
		"progress": progress_line(maxi(TierBook.board_tier(id), 1)), "bests": kept.bests}


## `outcome` (Descent.report()'s "descend") without the wishes whose source ids are already in `banked`: their believers come off
## `earned`, they leave `kept`, and a warning says so. An outcome with no "sources" is returned as it is. A copy.
static func fresh_outcome(banked: PackedStringArray, outcome: Dictionary) -> Dictionary:
	var out := outcome.duplicate()
	var sources: Array = outcome.get("sources", [])
	var repeats := 0
	var paid := 0
	for src: Dictionary in sources:
		if banked.has(String(src.get("id", ""))):
			repeats += 1
			paid += int(src.get("reward", 0))
	if repeats > 0:
		push_warning("wish source ids banked again, paying nothing: %d" % repeats)
		out["earned"] = maxi(int(outcome.get("earned", 0)) - paid, 0)
		out["kept"] = maxi(int(outcome.get("kept", 0)) - repeats, 0)
	return out


## Writes what was actually paid (`paid`'s earned and kept, as fresh_outcome() filtered them) into the outcome the results show.
static func show_paid(shown: Variant, paid: Dictionary) -> void:
	if shown is Dictionary and paid.has("earned"):
		shown["earned"] = paid["earned"]
		shown["kept"] = paid.get("kept", 0)


## Remembers the source ids of `outcome`'s kept wishes in `into`, the last BANKED_LIMIT.
static func remember_sources(into: PackedStringArray, outcome: Dictionary) -> void:
	for src: Dictionary in outcome.get("sources", []):
		var sid := String(src.get("id", ""))
		if sid != "" and not into.has(sid):
			into.append(sid)
	while into.size() > BANKED_LIMIT:
		into.remove_at(0)


## Banks a finished board night in the test mode (god P1, spec §3, ruling P11): the night is counted -- only to seed the
## board's wishes, never shown -- and the mission's cleared tick and bests are kept as bank() keeps them, but **no believers are
## banked and no tier opens** (`open_tier` is untouched). `outcome` is as bank()'s. Returns `{"test": true, "night", "cleared",
## "first_clear", "bests"}` for the results.
func bank_test(id: String, outcome: Dictionary) -> Dictionary:
	night += 1
	var kept := _keep_bests(id, outcome)
	return {"test": true, "night": night, "cleared": kept.main, "first_clear": kept.first, "bests": kept.bests}


## The part of banking both modes share (spec §3.5): the mission cleared when its main objective was done, its fastest clear and
## its most wishes granted kept when beaten. Returns `{"main", "first", "bests"}`.
func _keep_bests(id: String, outcome: Dictionary) -> Dictionary:
	var main := bool(outcome.get("main", false))
	var first := main and not cleared.has(id)
	if first:
		cleared.append(id)
	var bests := PackedStringArray()
	var time := float(outcome.get("main_time", 0.0))
	if main and time > 0.0 and (not fastest.has(id) or time < float(fastest[id])):
		fastest[id] = time
		bests.append("Fastest clear %s" % UiTheme.clock(time))
	var kept := int(outcome.get("kept", 0))
	if kept > int(most_wishes.get(id, 0)):
		most_wishes[id] = kept
		bests.append("Most wishes granted: %d" % kept)
	return {"main": main, "first": first, "bests": bests}


func write(cfg: ConfigFile) -> void:
	cfg.set_value(SECTION, "night", night)
	cfg.set_value(SECTION, "believers", believers)
	cfg.set_value(SECTION, "open_tier", open_tier)
	cfg.set_value(SECTION, "cleared", cleared)
	cfg.set_value(SECTION, "dp_bought", dp_bought)
	cfg.set_value(SECTION, "slot_bought", slot_bought)
	cfg.set_value(SECTION, "unlocked", unlocked)
	cfg.set_value(SECTION, "fastest", fastest)
	cfg.set_value(SECTION, "most_wishes", most_wishes)
	cfg.set_value(SECTION, "banked_wishes", banked_wishes)


## The board as the file holds it (spec §3.5); a fresh board when the file has no [descend] section. A hand-edited value out
## of range is pulled back into it, and an unknown mission or power is dropped.
static func read(cfg: ConfigFile) -> DescendState:
	var s := DescendState.new()
	if not cfg.has_section(SECTION):
		return s
	s.night = maxi(int(cfg.get_value(SECTION, "night", 0)), 0)
	s.believers = maxi(int(cfg.get_value(SECTION, "believers", 0)), 0)
	s.open_tier = clampi(int(cfg.get_value(SECTION, "open_tier", 1)), 1, TierBook.NAMES.size())
	for id in _strings(cfg.get_value(SECTION, "cleared", PackedStringArray())):
		if TierBook.known(id) and not s.cleared.has(id):
			s.cleared.append(id)
	s.dp_bought = clampi(int(cfg.get_value(SECTION, "dp_bought", 0)), 0, DP_LIMIT)
	s.slot_bought = clampi(int(cfg.get_value(SECTION, "slot_bought", 0)), 0, SLOT_LIMIT)
	for key in _strings(cfg.get_value(SECTION, "unlocked", PackedStringArray())):
		if not PowerBook.get_power(key).is_empty() and not starting(key) and not s.unlocked.has(key):
			s.unlocked.append(key)
	var times = cfg.get_value(SECTION, "fastest", {})
	if times is Dictionary:
		for id in times:
			if TierBook.known(String(id)) and (times[id] is float or times[id] is int) and float(times[id]) > 0.0:
				s.fastest[String(id)] = float(times[id])
	var counts = cfg.get_value(SECTION, "most_wishes", {})
	if counts is Dictionary:
		for id in counts:
			if TierBook.known(String(id)) and counts[id] is int:
				s.most_wishes[String(id)] = maxi(int(counts[id]), 0)
	s.banked_wishes = _strings(cfg.get_value(SECTION, "banked_wishes", PackedStringArray()))
	while s.banked_wishes.size() > BANKED_LIMIT:
		s.banked_wishes.remove_at(0)
	s.refresh_open()
	return s


## A list read from the file, as strings; anything else reads as none.
static func _strings(v: Variant) -> PackedStringArray:
	return PackedStringArray(v) if v is PackedStringArray or v is Array else PackedStringArray()


## A v0.10 save, with no [descend] section (spec §3.5): its board wins of The Warning, The Long Night and Last Judgement
## carry over to their ★ missions as cleared, and the tiers open by the rule. v0.10 kept no times, so no fastest clear comes.
func carry_over(save: SaveFile) -> void:
	for id: String in CARRIED:
		if bool(save.best(id).get("won", false)) and not cleared.has(id):
			cleared.append(id)
	refresh_open()
