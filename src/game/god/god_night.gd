class_name GodNight
extends RefCounted
## One Endless Night night for a god (god P1, spec §9.1, §8, §7): which mission the night is (a seeded draw that never repeats the last
## one), the mission as this god plays it (its slots, Might, learned abilities, the gauge and Faith clock), what a finished night banks (Divine Power,
## Faith, the god's bests, the carried abilities) and what an abandoned one costs. God P2 (spec §10) adds the Lantern: every night moves
## the Notice, a full Notice makes the next night the Hunt, and a lost Hunt seals an ability. All statics; the god's save slot is the only thing
## written, and never the board's save (C7). Game owns the flow around these; Mission only gets the two hooks `night_def` and
## `restart_locked`.

## Divine Power a cleared main objective earns, times the night's mission tier (spec §8; *tunable*).
const MAIN_DP := 80
## Divine Power one banked wish earns, times the night's mission tier (spec §8; *tunable*).
const WISH_DP := 20
## The old Endless Night draft, kept but hidden (Ruling R10): false (the default) is the Might gauge night -- every learned ability comes
## along and a cast is paid from the gauge; true is the draft of before the gauge -- Prepare picks abilities inside a Might budget and a slot
## count, the night has no gauge or ability bar (the six slot cards), and the drafted loadout is what is carried and saved. Nothing in the
## game's menus turns it on; the command line flag `--god-draft` does for that run (Game reads it once at startup). The god's file is the
## same in both modes. Every mode test goes through the helpers below (pool_for, night_loadout, carried_keys) or reads this directly.
static var draft := false

## The pool of a god with nothing to draft (Ruling P8): no power is allowed. An empty pool would mean every power
## (MissionDef.powers()), which would hand an empty god the whole book.
const NO_POWERS := "none"
## The line for a night left once its clock had started (Ruling P9, spec §9.1; *my call*): `%d` is the night's number.
const ABANDONED := "Night %d was abandoned: a lost night."
## The Notice a lost night adds, in percent (god P2, spec §10.1, Ruling P2-1; a forfeit is a lost night).
const NOTICE_LOST := 25
## The Notice a won night adds when the god was caught after the main objective (Ruling P2-1, P2-2).
const NOTICE_CAUGHT := 10
## The Notice a clean win (the god ascended) adds: negative (Ruling P2-1, P2-2).
const NOTICE_CLEAN := -5
## The Notice a lost Awaken rite adds (spec §10.1, Ruling P2-1; used from god P3).
const NOTICE_LOST_RITE := 25
## The Notice after a won Hunt: set, not added (spec §10.3, Ruling P2-6).
const HUNT_WON_NOTICE := 0
## The Notice after a lost Hunt: set, not added (spec §10.3, Ruling P2-6).
const HUNT_LOST_NOTICE := 50
## Bonus Faith a won Hunt pays, times the god tier (spec §10.3, Ruling P2-6; *tunable*).
const HUNT_FAITH := 50
## The five Hunts, index = god tier - 1 (spec §10.2, Ruling P2-5; god P5, MS §1, Ruling P5-1): HuntBook's rows, aliased so the screens
## and FLOW that read `GodNight.HUNTS[0]` keep working. P2 played a stand-in board mission under each; P5 plays the real Hunt.
const HUNTS := HuntBook.HUNTS
## The line a forfeit that raised the Notice adds: `%d` is the change (Ruling P2-11; *my call*).
const NOTICE_UP := "Lantern Notice +%d%%."
## The line a seal that ran out adds: `%s` is the ability's name.
const UNSEALED := "%s is no longer sealed."
## The line for a rite left once its clock had started (god P3, MS §1): `%d` is the night's number.
const RITE_ABANDONED := "Night %d was abandoned: the rite is lost."
## The line for a crusade left once its clock had started: `%d` is the night's number.
const CRUSADE_ABANDONED := "Night %d was abandoned: the crusade holds the field, and %s falls to %d%%."
## The same when the town was already at or under the fall.
const CRUSADE_ABANDONED_STAYS := "Night %d was abandoned: the crusade holds the field, and %s stays at %d%%."
## The line for a Hunt left once its clock had started: `%d` is the night's number.
const HUNT_ABANDONED := "Night %d was abandoned: the Hunt is lost."
## What a lost Hunt's forfeit says it sealed: the ability's name, the nights.
const SEALS := "The Lantern seals %s for %s."
## What a lost Hunt's forfeit says when there was nothing to seal (Ruling P2-8).
const NOTHING_SEALED := "The Lantern found nothing to seal."
## The Notice after a Hunt's forfeit, shown: `%d` is the Notice.
const NOTICE_AT := "Lantern Notice %d%%."


## The chance a god's night plays by DAY (the user's ruling, 2026-12-04: "Night by default"): NIGHT the rest of the time, 65%. It was an
## even roll before.
const DAY_CHANCE := 0.35


## The look of mission `id` on this god's night (Endless Night's roll): DAY with DAY_CHANCE, else NIGHT, from a generator of its own seeded by
## the god, its night and the mission -- stable across a quit and a return, and it consumes no other stream. Every mission rolls, Hunts and
## rites too; MissionBook.DAY_ONLY is always DAY.
static func look_for(slot: GodSlot, id: String) -> Town.Look:
	if TutorialNight.is_id(id):  # the guided first night is always NIGHT (TUT-9)
		return Town.Look.NIGHT
	if CrusadeBook.is_crusade(id):  # Crusade War (CW17, Q6): 50/50 from its own stream, for the besieged town
		return WarField.look_roll(slot.seed, slot.night, slot.last_town)
	if MissionBook.day_only(id):
		return Town.Look.DAY
	if RiteBook.has(id):
		return Town.Look.NIGHT  # the Cube's pocket chamber is always night (Cube Awaken §4)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([slot.seed, slot.night, id, "look"])
	return Town.Look.DAY if rng.randf() < DAY_CHANCE else Town.Look.NIGHT


## The hour of a day of this god's (TownHour): a noon, an evening or a dawn, from a stream of its own. NIGHT has none, and a
## crusade's day is a noon.
static func hour_for(slot: GodSlot, id: String) -> int:
	if CrusadeBook.is_crusade(id) or look_for(slot, id) != Town.Look.DAY:
		return TownHour.NOON
	return TownHour.roll(slot, id)


## The sky over this god's town (TownSky), from a stream of its own. A crusade's is fair, and so is every pocket's (TownAir).
static func sky_for(slot: GodSlot, id: String) -> int:
	return TownSky.FAIR if CrusadeBook.is_crusade(id) else TownSky.roll(slot, id, hour_for(slot, id), season_for(slot, id))


## The time of the year this god's night falls in (TownSeason). A crusade's field knows only its summer, and so does the guided first night.
static func season_for(slot: GodSlot, id: String) -> int:
	return TownSeason.SUMMER if CrusadeBook.is_crusade(id) or TutorialNight.is_id(id) else TownSeason.of_night(slot.night)


## Where a dawn's thick mist lies in mission `id` (DawnMist): the same after a quit and a return.
static func mist_seed(slot: GodSlot, id: String) -> int:
	return hash([slot.seed, slot.night, id, "mist"])


## The seed of the night's wishes for mission `id` (Ruling P17): stable for the same slot, night and mission.
static func wish_seed(slot: GodSlot, id: String) -> int:
	if TutorialNight.is_id(id):  # the guided first night's wishes are the same for every god (TUT-9)
		return hash([TutorialNight.SEED, id])
	return hash([slot.seed, slot.night, id])


## What Awaken offers this god (god P3, MS §1, parent spec §9.3, Ruling P3-2): "" when it is not at its tier's cap or is at the highest level,
## "rite" when a rite is written for its level, "unwritten" when it is capped and none is (levels 20, 30, 40 in P3).
static func awaken_state(slot: GodSlot) -> String:
	if not slot.capped() or slot.level >= GodSlot.MAX_LEVEL:
		return ""
	return "rite" if not RiteBook.at_level(slot.level).is_empty() else "unwritten"


## The rite row this god plays at Awaken, or {} when awaken_state() is not "rite".
static func rite_for(slot: GodSlot) -> Dictionary:
	return RiteBook.at_level(slot.level) if awaken_state(slot) == "rite" else {}


## True when `id` is an Awaken rite's mission id (god P3, Ruling P3-4): checked before the Hunt wherever a night is banked or forfeited.
static func is_rite(id: String) -> bool:
	return RiteBook.has(id)


## True when `id` is a Lantern Hunt's mission id (god P5, MS §1): checked, like a rite, wherever a night is built.
static func is_hunt(id: String) -> bool:
	return HuntBook.has(id)


## The Lantern Hunt this god faces next, or {} when the Notice is below 100 (spec §10.2, Ruling P2-3): HuntBook's row for the god's tier
## plus `"tier"` (the god's, which is the row's own). Derived from the Notice, so quitting and coming back gives the same Hunt.
static func hunt_for(slot: GodSlot) -> Dictionary:
	if not slot.hunt_due():
		return {}
	var t := mini(slot.tier, TierBook.ENDLESS_TOP)  # the old Tier 3-5 Hunts are hidden with their tiers (TierBook.ENDLESS_TOP)
	var out := HuntBook.at_tier(t)
	out["tier"] = t
	return out


## The Hunt a night of `id` settles: hunt_for(), but the Hunt actually played when `id` is another Hunt -- a save from before the old
## Tier 3-5 Hunts were hidden (TierBook.ENDLESS_TOP) may be in the middle of one, and its result names what was played.
static func _played_hunt(slot: GodSlot, id: String) -> Dictionary:
	var hunt := hunt_for(slot)
	if hunt.is_empty() or not is_hunt(id) or id == String(hunt.id):
		return hunt
	return HuntBook.row(id)


## What the Hunt would seal, said before it is played (spec §10.3, Ruling P2-7; the pause menu and Prepare show it).
static func hunt_stake(slot: GodSlot) -> String:
	var target := slot.seal_target()
	if target == "":
		return "The Lantern has nothing to seal"
	return "The Lantern will seal %s for %s" % [PowerBook.get_power(target).name, GodSlot.nights_text(GodSlot.SEAL_NIGHTS)]


## The Notice a night moves it by, from a report's "descend" (spec §10.1, Ruling P2-1, P2-2): a night without the main objective is lost,
## a win the god ascended from is clean, any other win was caught after the main objective.
static func notice_delta(d: Dictionary) -> int:
	if not bool(d.get("main", false)):
		return NOTICE_LOST
	return NOTICE_CLEAN if bool(d.get("ascended", false)) else NOTICE_CAUGHT


## The next night's mission (spec §9.1): the Hunt when the Notice is full (it cannot be skipped: no bag, no no-repeat; Ruling P2-4), else the
## god-tier card (Mission Cards ruling R5: MissionCards.pick() at the god's tier, the last card of MissionCards.cards()): a seeded pick among
## the bag's unplayed missions the town hosts (the user, 2026-12-04: "experience all missions first"), never the last one played, the one
## before a Hunt passed over too while another is left. Seeded by the god's seed, the tier and the night count, so the same save gives the
## same night and a new night draws anew; bank() and forfeit() take the mission out of the bag. With nothing hostable left in the bag: any
## hosted live mission of the tier but the last, then the tier's retired ones. The Hunt is Aldermere's alone: while it is due another town
## draws "" (no night waits there). "" too when the town hosts none of the tier's missions.
static func draw(slot: GodSlot, town := "aldermere") -> String:
	if hunt_for(slot).is_empty() and Conquest.besieged(slot, town):  # Crusade War (CW3, CW5): a due Hunt comes first
		return CrusadeBook.ID
	return draw_hosted(slot, func(id: String) -> bool: return can_host(town, id))


## draw() with the town's test as a Callable (`hosts(id) -> bool`), so a suite can prove a town that hosts only some of a tier.
static func draw_hosted(slot: GodSlot, hosts: Callable) -> String:
	var hunt := hunt_for(slot)
	if not hunt.is_empty():
		return String(hunt.id) if hosts.call(String(hunt.id)) else ""
	return MissionCards.pick(slot, slot.tier, hosts)  # the god-tier card (MissionCards.cards() ends on it)


## The retired missions built on `tier` (TierBook.RETIRED) that `hosts` accepts, other than those in `skip` unless nothing else is left. The
## Capital hosts the old Omen five but not yet the new five (their directors read Aldermere's spots, Tier 2 plan 2 CI fix), so a Tier 2 night
## there draws from these: the Capital keeps its Tier 2 nights until the new five have their Capital layouts. Aldermere hosts every live
## mission, so it never reaches this.
static func retired_hosted(tier: int, hosts: Callable, skip: Array = []) -> PackedStringArray:
	var all := PackedStringArray()
	var fresh := PackedStringArray()
	for id: String in TierBook.RETIRED:
		if TierBook.board_tier(id) == tier and hosts.call(id):
			all.append(id)
			if not skip.has(id):
				fresh.append(id)
	return fresh if not fresh.is_empty() else all


## Whether `town` hosts mission `id` as a god's night: Aldermere hosts every tier mission and its Hunts (no Places call); another town
## hosts what MissionBook.hostable() says, and never a Hunt or a rite (Plan note 9).
static func can_host(town: String, id: String) -> bool:
	if town == Conquest.HOME:
		return true
	if is_hunt(id) or is_rite(id) or not Conquest.is_town(town):
		return false
	return MissionBook.hostable(id, City.by_id(StringName(town)))


## The mission `id` as `slot`'s god plays it (spec §9.1): the board's version at the god's tier with the god's slots, Might and
## learned abilities, and the Faith clock added to the night's clock after the board stretched its events (Ruling P7: the events keep
## the tier's times and only dawn comes later). A night with acts has the clock added to each act. Null for an id not on the board.
## A Lantern Hunt (god P5, MS §1, Ruling P5-2) is built from HuntBook at any Notice -- a stale `in_night` or a test asks for it by id -- on
## its own tier's frame (the Hunt's tier, not the god's: a Hunt is played at its own tier), then dressed with its title and banner.
static func def_for(slot: GodSlot, id: String, town := "aldermere", at_tier := 0) -> MissionDef:
	if TutorialNight.is_id(id):  # the guided first night (TUT-7): The Warning as this god plays it, re-dressed for one watchman
		var warning := def_for(slot, MissionBook.WARNING, town, at_tier)
		return TutorialNight.dress(warning, slot) if warning != null else null
	if CrusadeBook.is_crusade(id):  # before the move into `town` below: the crusade's city is the War Field pocket
		return _crusade_def(slot, town)
	if is_rite(id):
		return _rite_def(slot, id)
	var is_hunt := HuntBook.has(id)
	var def := HuntBook.def(id) if is_hunt else TierBook.board(id, null, at_tier)
	if def == null:
		return null
	var pool := pool_for(slot)
	if pool.is_empty():
		pool = PackedStringArray([NO_POWERS])
	var extra := slot.extra_clock()
	_apply_god(def, slot, pool)
	if def.has_acts():
		for a: ActDef in def.acts:
			_apply_god(a, slot, pool)
			a.clock += extra
	else:
		def.clock += extra  # a Hunt's frame clock is its tier's (MissionBook._tier1.._tier5), so this is the tier's clock plus the Faith clock
	if is_hunt:
		_dress_hunt(def, HuntBook.row(id))
	_carry_gifts(def, slot)
	if StringName(town) != def.city and City.has(StringName(town)):  # played in another town: its overrides (rites ignore the town)
		def = MissionBook.in_city(def, StringName(town))
	def.trophies = clampi(int(slot.trophies.get(town, 0)), 0, Conquest.TROPHY_CAP)  # Crusade War 2: the banners on this town's walls
	return def


## The rite `id` as this god plays it (god P3, MS §1, Ruling P3-3): the rite's frame at the god's tier with its slots, Might, learned
## abilities and its chamber's clock plus the Faith clock. Its town is the chamber's own.
static func _rite_def(slot: GodSlot, id: String) -> MissionDef:
	var def := RiteBook.def(id)
	if def == null:
		return null
	var pool := pool_for(slot)
	if pool.is_empty():
		pool = PackedStringArray([NO_POWERS])
	def.tier = slot.tier
	_apply_god(def, slot, pool)
	def.clock = CubeChamber.for_id(id).dawn + slot.extra_clock()
	def.intro_banner = "%s - DAWN IN %s" % [def.name.to_upper(), UiTheme.clock(def.clock)]
	_carry_gifts(def, slot)
	return def


## The crusade at `town` as this god plays it (Crusade War, CW17-CW19): the frame on the War Field pocket with the town's muster, the god's
## slots, Might and learned abilities, no Lantern, dawn at CrusadeBook.DAWN plus the Faith clock, and the goal naming the town.
static func _crusade_def(slot: GodSlot, town: String) -> MissionDef:
	var def := MissionBook.crusade()
	var pool := pool_for(slot)
	if pool.is_empty():
		pool = PackedStringArray([NO_POWERS])
	def.tier = slot.tier
	_apply_god(def, slot, pool)
	def.clock = CrusadeBook.DAWN + slot.extra_clock()
	def.city = CrusadeBook.FIELD
	def.lantern = ""
	def.muster = CrusadeBook.muster_for(slot, town)
	def.trophies = clampi(int(slot.trophies.get(town, 0)), 0, Conquest.TROPHY_CAP)
	def.goal = "Drive the crusade from %s before dawn" % Conquest.town_name(town)
	_carry_gifts(def, slot)
	return def


## The god's stolen gifts on a def and on each of its acts (god P3, MS §4): copies, so a def never edits the slot's list.
static func _carry_gifts(def: MissionDef, slot: GodSlot) -> void:
	def.gifts = slot.gifts.duplicate()
	for a: ActDef in def.acts:
		a.gifts = slot.gifts.duplicate()


## The Hunt's own title and banner on its def; its brief, goal and lose are the frame's own (god P5, MS §2-§6).
static func _dress_hunt(def: MissionDef, hunt: Dictionary) -> void:
	def.name = String(hunt.title)
	def.intro_banner = String(hunt.title).to_upper()


## The keys a god's night allows: every learned key in the tree, the sealed one too (the bar shows it locked); in the draft mode only the
## draftable ones.
static func pool_for(slot: GodSlot) -> PackedStringArray:
	return slot.draftable() if draft else slot.in_tree()


## What Game starts a god's night with: every learned key in the tree, sealed ones included (the gauge, not a draft, limits the night); in the
## draft mode the loadout last drafted and saved on the slot.
static func night_loadout(slot: GodSlot) -> PackedStringArray:
	return slot.loadout.duplicate() if draft else slot.in_tree()


## The keys a finished night counts as carried (bank()'s third argument): the drafted loadout in the draft mode, else what the night cast.
static func carried_keys(drafted: PackedStringArray, outcome: Dictionary) -> PackedStringArray:
	return drafted if draft else PackedStringArray(outcome.get("cast", PackedStringArray()))


## Counts each of `keys` carried once more, and in the draft mode remembers them as the god's loadout.
static func _carry(slot: GodSlot, keys: PackedStringArray) -> void:
	for key in keys:
		slot.carried[key] = int(slot.carried.get(key, 0)) + 1
	if draft:
		slot.loadout = keys.duplicate()


## The god's numbers on one def (the mission or an act). The pool is every learned key, the sealed one too (the bar shows it locked);
## `slots` and `dp_capacity` are kept for the read-only briefing.
static func _apply_god(def: MissionDef, slot: GodSlot, pool: PackedStringArray) -> void:
	def.slots = slot.slots()
	def.dp_capacity = slot.max_might()
	def.pool = pool.duplicate()
	if draft:
		return  # no gauge, no seal, no type: Rules has no Might and the HUD draws the slot cards
	def.might_capacity = slot.max_might()
	def.might_refill = slot.refill_seconds()
	def.sealed = slot.sealed
	def.god_type = slot.type


## The seed of the night's carried believers for mission `id` (World Map + Conquer Progress): its own, so no other stream is touched.
static func believer_seed(slot: GodSlot, id: String) -> int:
	if TutorialNight.is_id(id):
		return hash([TutorialNight.SEED, id, BelieverRoll.SEED_TAG])
	return hash([slot.seed, slot.night, id, BelieverRoll.SEED_TAG])


## Divine Power a night earns (spec §8, Ruling P22): from a report's "descend", the main objective's `MAIN_DP x tier` and `WISH_DP x
## tier` per banked wish (`kept`). A night with no main objective earns none; one caught after it has kept no wishes, so the main's only.
static func divine_power(d: Dictionary) -> int:
	if not bool(d.get("main", false)):
		return 0
	var tier := maxi(int(d.get("tier", 1)), 1)
	return MAIN_DP * tier + WISH_DP * tier * maxi(int(d.get("kept", 0)), 0)


## Banks a finished night (spec §7, §8, §9.1, §10; Ruling P16, P2-1 to P2-10): a seal ticks, the night counts, `id` is the last mission
## and leaves the god's bag (GodSlot.bag_mark(); the user, 2026-12-04), Faith comes 1:1 from the believers banked, Divine Power from
## divine_power(), the mission's bests are kept (not a Hunt's), each ability cast that night is carried once more, and then the Notice
## moves -- or, for the Hunt (the Notice was 100 at the start), is set: a win sets 0 and pays HUNT_FAITH x tier, a loss seals the
## most-carried ability chosen BEFORE this draft was counted and sets 50.
## `outcome` is a result with Descent.report()'s "descend". Returns what the results show: {"divine_power", "levels", "points", "lost",
## "capped", "level", "bar": [divine_power, need], "believers", "faith", "faith_total", "notice", "notice_change", "night", "bests",
## "hunt" ({} or {"tier", "id", "title", "won", "faith", "sealed", "seal_nights"}), "unsealed" (a key whose seal ended, or ""),
## "hunt_next"}. A rite (RiteBook.has(id)) goes to _bank_rite() instead, before the Hunt, and its result adds a "rite" key.
## The town remembers the night (Town Talk), with `outcome.town_night` as what it saw.
static func bank(slot: GodSlot, id: String, cast: PackedStringArray, outcome: Dictionary) -> Dictionary:
	if CrusadeBook.is_crusade(id):
		var town := slot.last_town
		var crusade := _bank_crusade(slot, town, cast, outcome)
		_remember(slot, town, id, bool(crusade.crusade.won), outcome.get("town_night", {}))
		TutorialNight.resolve(slot)
		return crusade
	var town_played := slot.last_town
	var result := _bank_night(slot, id, cast, outcome)
	if not is_rite(id):
		var descend: Dictionary = outcome.get("descend", {})
		_remember(slot, town_played, id, bool(descend.get("main", false)), outcome.get("town_night", {}))
	TutorialNight.resolve(slot)  # any banked night ends the offer (TUT-6)
	result["crusades_planned"] = Conquest.plan_crusades(slot)
	return result


## The town keeps a finished or abandoned night (Town Talk): `seen` as TownMemory.seen() gives it, {} when nobody watched.
## A night with no mission is not remembered.
static func _remember(slot: GodSlot, town: String, mission: String, won: bool, seen: Variant) -> void:
	if mission != "":
		slot.remember_night(town, TownMemory.entry(mission, won, seen if seen is Dictionary else {}))


## bank() for every night but the crusade's (the rite, the Hunt and the ordinary night).
static func _bank_night(slot: GodSlot, id: String, cast: PackedStringArray, outcome: Dictionary) -> Dictionary:
	if is_rite(id):
		return _bank_rite(slot, id, cast, outcome)
	var d: Dictionary = DescendState.fresh_outcome(slot.banked_wishes, outcome.get("descend", {}))  # a wish banks once (spec §6.3)
	DescendState.remember_sources(slot.banked_wishes, d)
	DescendState.show_paid(outcome.get("descend", {}), d)
	var hunt := _played_hunt(slot, id)
	var target := slot.seal_target() if not hunt.is_empty() else ""
	var notice_before := slot.notice
	var unsealed := slot.tick_seal()
	slot.night += 1
	slot.before_hunt = "" if hunt.is_empty() else slot.last_mission  # review M3
	if not TutorialNight.is_id(id):  # the guided night counts as a Tier 1 night but leaves the rotation alone
		slot.last_mission = id
		slot.bag_mark(id)  # the mission rotation (the user, 2026-12-04): a Hunt leaves the bag alone
	slot.in_night = ""
	slot.in_night_tier = 0
	var earned := maxi(int(d.get("earned", 0)), 0)
	var faith := earned * GodSlot.FAITH_PER_BELIEVER
	var dp := divine_power(d)
	var gained := slot.gain_dp(dp)
	var bests := PackedStringArray()
	if hunt.is_empty() and not TutorialNight.is_id(id):  # a Hunt keeps no best (Ruling P2-10); nor does the guided night
		bests = _keep_bests(slot, id, d)
	_carry(slot, cast)
	var hunt_result := {}
	var conquest := {}
	var conquer_faith := 0
	if hunt.is_empty():
		slot.add_notice(notice_delta(d))
		var roll: Variant = outcome.get("conquest", {})
		if roll is Dictionary and not (roll as Dictionary).is_empty():
			conquest = Conquest.bank(slot, roll, bool(d.get("main", false)))
			if bool(d.get("main", false)):  # the fill pays for the converts actually banked beyond the named (the count clamps to the town)
				var banked := int(conquest.get("count", 0)) - clampi(int(roll.get("carried_alive", 0)), 0, Conquest.population(str(roll.get("town", "")))) 					- int(conquest.get("named", 0))
				faith += clampi(banked, 0, int(conquest.get("fill", 0))) * GodSlot.FAITH_PER_BELIEVER
			conquer_faith = Conquest.bonus(slot)  # every conquered town pays, every ordinary night
			faith += conquer_faith
	slot.faith += faith
	if not hunt.is_empty():
		var won := bool(d.get("main", false))
		var bonus := 0
		if won:
			slot.notice = HUNT_WON_NOTICE
			bonus = HUNT_FAITH * slot.tier
			slot.faith += bonus
		else:
			slot.seal(target)
			slot.notice = HUNT_LOST_NOTICE
			if target != "":
				unsealed = ""  # the new seal replaces the one that just ran out (Ruling P2-9)
		hunt_result = _hunt_result(hunt, won, bonus, target)
		conquer_faith = Conquest.bonus(slot)  # every conquered town pays on a Hunt too (a rite or a forfeit pays none)
		slot.faith += conquer_faith
	return {"divine_power": dp, "levels": gained.levels, "points": gained.points, "lost": gained.lost, "capped": gained.capped,
		"level": slot.level, "bar": [slot.divine_power, slot.need()], "believers": earned, "faith": faith, "faith_total": slot.faith,
		"notice": slot.notice, "notice_change": slot.notice - notice_before, "night": slot.night, "bests": bests,
		"hunt": hunt_result, "unsealed": unsealed, "hunt_next": hunt.is_empty() and slot.hunt_due(), "conquest": conquest,
		"conquer_faith": conquer_faith}


## Banks a finished crusade (Crusade War, CW6-CW8): a seal ticks, the night counts, the abilities cast are carried; `last_mission`, the bags
## and the Notice are left alone. Won (`outcome.crusade.won`): Faith CRUSADE_FAITH x tier, Divine Power MAIN_DP x tier, the town held with the
## next crusade CRUSADE_EVERY nights out and the survivors kept as veterans. Lost: the town falls to FALL_PERCENT, no Faith, no Divine Power.
## The conquered towns' bonus pays either way (a besieged town no longer counts). bank()'s keys plus "crusade" ({"town", "won", "faith",
## "veterans", "percent_before", "percent", "next_in" (-1: none planned)}) and "crusades_planned".
static func _bank_crusade(slot: GodSlot, town: String, cast: PackedStringArray, outcome: Dictionary) -> Dictionary:
	var fought: Variant = outcome.get("crusade", {})
	var won := bool((fought as Dictionary).get("won", false)) if fought is Dictionary else false
	var survivors := int((fought as Dictionary).get("survivors", 0)) if fought is Dictionary else 0
	var report: Dictionary = fought if fought is Dictionary else {}
	var fallen := maxi(int(report.get("fallen", 0)), 0)
	var banners_won := maxi(int(report.get("banners", 0)), 0)
	var champion_felled := bool(report.get("champion_felled", false))
	var champion := int(report.get("champion", -1))
	var tier := maxi(slot.tier, 1)
	var notice_before := slot.notice
	var before := Conquest.percent_of(slot, town)
	var sieged := Conquest.besieged(slot, town)  # a hand-edited save cannot move a town that is not besieged
	won = won and sieged
	var unsealed := slot.tick_seal()
	slot.night += 1
	slot.in_night = ""
	slot.in_night_tier = 0
	_carry(slot, cast)
	var held := {}
	var cost := {}
	var banners := 0
	var relic := ""
	slot.crusades[town] = mini(int(slot.crusades.get(town, 0)) + 1, Conquest.CRUSADES_CAP)  # every crusade fought counts (CW2-17), won or lost
	var gained := {"levels": PackedInt32Array(), "points": 0, "lost": 0, "capped": slot.capped()}
	var faith := 0
	var dp := 0
	var named := {}
	if won:
		cost = Conquest.fallen_cost(slot, town, fallen)  # first: the veterans' cap reads the believers that are left
		held = Conquest.hold(slot, town, survivors)
		var fought_won := report.duplicate()
		fought_won["won"] = true
		named = Conquest.name_veterans(slot, town, fought_won)  # after the veterans are kept (CW3-28)
		banners = Conquest.take_banners(slot, town, banners_won)
		if champion_felled:
			relic = Conquest.bear_relic(slot, champion)
		faith = CrusadeBook.CRUSADE_FAITH * tier
		dp = MAIN_DP * tier
		gained = slot.gain_dp(dp)
	elif sieged:
		Conquest.fall(slot, town)
		named = Conquest.name_veterans(slot, town, {"won": false})  # every named veteran is lost with the veterans (CW3-29)
	var conquer_faith := Conquest.bonus(slot)
	slot.faith += faith + conquer_faith
	var planned := Conquest.plan_crusades(slot)
	var crusade := {"town": town, "won": won, "faith": faith, "veterans": int(held.get("veterans", 0)), "percent_before": before,
		"percent": Conquest.percent_of(slot, town), "next_in": Conquest.nights_to_crusade(slot, town)}
	if report.get("captains") is Dictionary:
		crusade["captains"] = (report.captains as Dictionary).duplicate(true)  # (Crusade War 4: Results says what the captains chose)
	_mark_results(crusade, slot, town, fallen, int(cost.get("lost", 0)), banners, relic)
	_mark_named(crusade, named)
	return {"divine_power": dp, "levels": gained.levels, "points": gained.points, "lost": gained.lost, "capped": gained.capped,
		"level": slot.level, "bar": [slot.divine_power, slot.need()], "believers": 0, "faith": faith + conquer_faith, "faith_total": slot.faith,
		"notice": slot.notice, "notice_change": slot.notice - notice_before, "night": slot.night, "bests": PackedStringArray(),
		"hunt": {}, "unsealed": unsealed, "hunt_next": slot.hunt_due(), "conquest": {}, "conquer_faith": conquer_faith,
		"crusade": crusade, "crusades_planned": planned}


## The marks of a crusade on the result's "crusade" dict (Crusade War 2, spec §5): the fallen and what they cost, banners, the relic,
## and what Halcyon brings at the town next (level and the tools its muster can man).
static func _mark_results(crusade: Dictionary, slot: GodSlot, town: String, fallen: int, lost: int, banners: int, relic: String) -> void:
	crusade["fallen"] = fallen
	crusade["believers_lost"] = lost
	crusade["banners"] = banners
	crusade["trophies"] = int(slot.trophies.get(town, 0))
	crusade["relic"] = relic
	crusade["level_next"] = CrusadeBook.level_of(slot, town)
	crusade["tools_next"] = CrusadeBook.muster_for(slot, town).tools


## The named veterans' marks on the result's "crusade" dict (Crusade War 3, CW3-29, spec §7.4): `named_fell`, `named_new`, `named_promoted`, `named_lost`
## `named_living` and `named_released` (named beyond the veterans the town kept: no longer named), each a list of {"id", "name", "kills", "battles", "rank"} (`res` is Conquest.name_veterans()'s answer, {} when nothing changed).
static func _mark_named(crusade: Dictionary, res: Dictionary) -> void:
	crusade["named_fell"] = res.get("fell", [])
	crusade["named_new"] = res.get("new", [])
	crusade["named_promoted"] = res.get("promoted", [])
	crusade["named_lost"] = res.get("lost", [])
	crusade["named_living"] = res.get("living", [])
	crusade["named_released"] = res.get("released", [])


## Banks a finished Awaken rite (god P3, MS §1 R2-R4, Ruling P3-4, P3-5): a seal ticks, the night counts, and nothing else of an ordinary
## night is earned -- no Divine Power, Faith, believers or best, and `last_mission` and `before_hunt` stay (so the next draw is as if the
## rite had not been played). The abilities cast are carried. Won (`outcome.won`): the tier rises, AWAKEN_POINTS come, the gift is
## stolen (once) and the Notice stays; lost: the Notice rises by NOTICE_LOST_RITE and the god stays capped. Returns bank()'s keys plus
## "rite" ({"id", "name", "won", "tier" (after), "points", "gift" (id stolen now, or ""), "growth" (`outcome.rite.growth`, a percent), "stage"}).
static func _bank_rite(slot: GodSlot, id: String, cast: PackedStringArray, outcome: Dictionary) -> Dictionary:
	var row := RiteBook.row(id)
	var won := bool(outcome.get("won", false))
	var notice_before := slot.notice
	var unsealed := slot.tick_seal()
	slot.night += 1
	slot.in_night = ""
	slot.in_night_tier = 0
	_carry(slot, cast)
	var stolen := ""
	if won:
		slot.awaken()
		if slot.steal(String(row.gift)):
			stolen = String(row.gift)
	else:
		slot.add_notice(NOTICE_LOST_RITE)
	var made: Dictionary = outcome.get("rite", {})
	var result := {"id": id, "name": row.name, "won": won, "tier": slot.tier, "points": GodSlot.AWAKEN_POINTS if won else 0, "gift": stolen,
		"growth": int(made.get("growth", 0)), "stage": String(row.stage)}
	return {"divine_power": 0, "levels": PackedInt32Array(), "points": result.points, "lost": 0, "capped": slot.capped(), "level": slot.level,
		"bar": [slot.divine_power, slot.need()], "believers": 0, "faith": 0, "faith_total": slot.faith, "notice": slot.notice,
		"notice_change": slot.notice - notice_before, "night": slot.night, "bests": PackedStringArray(), "hunt": {}, "unsealed": unsealed,
		"hunt_next": slot.hunt_due(), "rite": result}


## The "hunt" entry of bank()'s and forfeit()'s result: the Hunt as played, how it ended, and what it sealed (spec §10.3).
static func _hunt_result(hunt: Dictionary, won: bool, bonus: int, target: String) -> Dictionary:
	return {"tier": hunt.tier, "id": hunt.id, "title": hunt.title, "won": won, "faith": bonus,
		"sealed": "" if won else target, "seal_nights": GodSlot.SEAL_NIGHTS if (target != "" and not won) else 0}


## The mission's bests (as DescendState writes them, for this god): cleared on a main objective done, the fastest clear and the
## most wishes banked kept when beaten. Returns the text of each new best.
static func _keep_bests(slot: GodSlot, id: String, d: Dictionary) -> PackedStringArray:
	var best: Dictionary = slot.bests.get(id, {"cleared": false, "fastest": 0.0, "most_wishes": 0}).duplicate()
	var texts := PackedStringArray()
	var main := bool(d.get("main", false))
	var time := float(d.get("main_time", 0.0))
	if main:
		best["cleared"] = true
	if main and time > 0.0 and (float(best.fastest) <= 0.0 or time < float(best.fastest)):
		best["fastest"] = time
		texts.append("Fastest clear %s" % UiTheme.clock(time))
	var kept := int(d.get("kept", 0))
	if kept > int(best.most_wishes):
		best["most_wishes"] = kept
		texts.append("Most wishes granted: %d" % kept)
	slot.bests[id] = best
	return texts


## A night left once its clock had started is a lost one (spec §9.1, §10, Ruling P9, P2-1): it counts, the mission is the last played,
## nothing is earned, a seal ticks, and the Notice goes up by NOTICE_LOST -- or, if the Hunt was due, the Hunt is lost: the most-carried
## ability is sealed and the Notice is set to 50 (Ruling P2-6). Returns {"night": the new count, "line": the line the hub shows,
## "notice", "notice_change", "hunt" (as bank()'s, never won), "unsealed", "hunt_next"}. A rite left in the night goes to
## _forfeit_rite() instead, before the Hunt, and its result adds a "rite" key. `alive` (World Map + Conquer Progress): the believers still
## alive in the town when an ordinary night was left (Mission.carried_alive()); they become the town's count, and -1 keeps the saved one.
## The result's "conquest" is {"town", "count", "percent"} for an ordinary night, {} for the Hunt. The town remembers a
## lost night (Town Talk), with `seen` as what it saw until then; a rite is not remembered.
static func forfeit(slot: GodSlot, alive := -1, seen := {}) -> Dictionary:
	var id := slot.in_night  # read before the night is closed
	var town := slot.last_town
	if CrusadeBook.is_crusade(id):
		var crusade := _forfeit_crusade(slot)
		_remember(slot, town, id, false, seen)
		TutorialNight.resolve(slot)
		return crusade
	var result := _forfeit_night(slot, alive)
	if not is_rite(id):
		_remember(slot, town, id, false, seen)
	TutorialNight.resolve(slot)
	result["crusades_planned"] = Conquest.plan_crusades(slot)
	return result


## forfeit() for every night but the crusade's.
static func _forfeit_night(slot: GodSlot, alive: int) -> Dictionary:
	if is_rite(slot.in_night):
		return _forfeit_rite(slot)
	var hunt := _played_hunt(slot, slot.in_night)
	var target := slot.seal_target() if not hunt.is_empty() else ""
	var notice_before := slot.notice
	var unsealed := slot.tick_seal()
	slot.night += 1
	slot.before_hunt = "" if hunt.is_empty() else slot.last_mission  # review M3
	if slot.in_night != "" and not TutorialNight.is_id(slot.in_night):
		slot.last_mission = slot.in_night
		slot.bag_mark(slot.in_night)  # a lost night was still played (the user, 2026-12-04); a Hunt leaves the bag alone
	slot.in_night = ""
	slot.in_night_tier = 0
	var hunt_result := {}
	var conquest := {}
	var line := ""
	if hunt.is_empty():
		var town := slot.last_town
		if alive >= 0:
			slot.believers[town] = clampi(alive, 0, Conquest.population(town))
		conquest = {"town": town, "count": Conquest.count_of(slot, town), "percent": Conquest.percent_of(slot, town)}
		var change := slot.add_notice(NOTICE_LOST)
		line = ABANDONED % slot.night
		if change > 0:
			line += " " + NOTICE_UP % change
		if unsealed != "":
			line += " " + UNSEALED % PowerBook.get_power(unsealed).name
	else:
		slot.seal(target)
		slot.notice = HUNT_LOST_NOTICE
		if target != "":
			unsealed = ""  # the new seal replaces the one that just ran out (Ruling P2-9)
		hunt_result = _hunt_result(hunt, false, 0, target)
		var seals := NOTHING_SEALED
		if target != "":
			seals = SEALS % [PowerBook.get_power(target).name, GodSlot.nights_text(GodSlot.SEAL_NIGHTS)]
		line = HUNT_ABANDONED % slot.night + " " + seals + " " + NOTICE_AT % slot.notice
	return {"night": slot.night, "line": line, "notice": slot.notice, "notice_change": slot.notice - notice_before,
		"hunt": hunt_result, "unsealed": unsealed, "hunt_next": hunt.is_empty() and slot.hunt_due(), "conquest": conquest}


## A crusade left once its clock had started is a lost one (CW7): a seal ticks, the night counts, the town falls to FALL_PERCENT (never
## raised), its veterans are lost and `in_night` is cleared, so a second leave finds no open night. The Notice does not move. Returns
## forfeit()'s keys plus "crusade" (as bank()'s, never won) and "crusades_planned".
static func _forfeit_crusade(slot: GodSlot) -> Dictionary:
	var town := slot.last_town
	var notice_before := slot.notice
	var before := Conquest.percent_of(slot, town)
	var sieged := Conquest.besieged(slot, town)  # a hand-edited save cannot drop a town that is not besieged
	var muster := CrusadeBook.muster_for(slot, town)  # (read before the town falls: the host the captains chose for)
	var unsealed := slot.tick_seal()
	slot.night += 1
	slot.in_night = ""
	slot.in_night_tier = 0
	var named := {}
	if sieged:
		Conquest.fall(slot, town)
		named = Conquest.name_veterans(slot, town, {"won": false})
	slot.crusades[town] = mini(int(slot.crusades.get(town, 0)) + 1, Conquest.CRUSADES_CAP)  # an abandoned crusade counts too (CW2-17)
	slot.faith += Conquest.bonus(slot)
	var planned := Conquest.plan_crusades(slot)
	var after := Conquest.percent_of(slot, town)
	var line := (CRUSADE_ABANDONED if after < before else CRUSADE_ABANDONED_STAYS) % [slot.night, Conquest.town_name(town), after]
	if unsealed != "":
		line += " " + UNSEALED % PowerBook.get_power(unsealed).name
	var crusade := {"town": town, "won": false, "faith": 0, "veterans": 0, "percent_before": before, "percent": Conquest.percent_of(slot, town),
		"next_in": Conquest.nights_to_crusade(slot, town), "captains": WarCaptains.choose(muster.commander, Array(muster.tools), muster.host, muster.crusade)}
	_mark_results(crusade, slot, town, 0, 0, 0, "")
	_mark_named(crusade, named)
	return {"night": slot.night, "line": line, "notice": slot.notice, "notice_change": slot.notice - notice_before, "hunt": {},
		"unsealed": unsealed, "hunt_next": slot.hunt_due(), "conquest": {}, "crusades_planned": planned, "crusade": crusade}


## An Awaken rite left once its clock had started is a lost one (god P3, MS §1 "a closed game is a lost rite", Ruling P3-4): a seal ticks,
## the night counts, `last_mission` stays, and the Notice rises by NOTICE_LOST_RITE. Returns forfeit()'s keys plus "rite" (bank()'s, never won).
static func _forfeit_rite(slot: GodSlot) -> Dictionary:
	var id := slot.in_night
	var row := RiteBook.row(id)
	var notice_before := slot.notice
	var unsealed := slot.tick_seal()
	slot.night += 1
	slot.in_night = ""
	slot.in_night_tier = 0
	var change := slot.add_notice(NOTICE_LOST_RITE)
	var line := RITE_ABANDONED % slot.night
	if change > 0:
		line += " " + NOTICE_UP % change
	if unsealed != "":
		line += " " + UNSEALED % PowerBook.get_power(unsealed).name
	return {"night": slot.night, "line": line, "notice": slot.notice, "notice_change": slot.notice - notice_before, "hunt": {},
		"unsealed": unsealed, "hunt_next": slot.hunt_due(),
		"rite": {"id": id, "name": row.name, "won": false, "tier": slot.tier, "points": 0, "gift": "", "growth": 0, "stage": String(row.stage)}}
