class_name TierBook
extends RefCounted
## The god's five Awakening Tiers on the board (v0.11 M1, spec §3-§4): each tier's name and missions, and what it sets --
## the town's readiness, the base slots and Divine Power, the clock, the wishes heard and the believers' multiplier -- and
## the unlocking rule's count. First guesses, tuned per milestone. board() builds a board mission from a ★ mission.

## The tiers' names, Tier 1 first (2-4 are placeholders the user may rename).
const NAMES := ["Whisper", "Omen", "Wrath", "Reckoning", "Ascendance"]
## The board's missions on each tier, by id: spec §8's ★ missions, and from v0.11 M2 the tiers' own (MissionBook.tier_missions()):
## Whisper's from M2, Omen's from M3, Wrath's from M4, Reckoning's -- The Procession and M5's four -- from M5, and Ascendance's three, after the two ★ missions, from M6.
const MISSIONS := [["warning", "tax_collector", "spoiled_harvest", "lost_lamb", "first_prayers"],
	["three_omens", "feud", "mask", "usurper", "trial"],
	["vigil_flame", "festival", "crowns_bread", "prisoner", "heretic_hunt"], ["procession", "bishop", "armoury", "sermon", "relic_run"],
	["last_judgement", "long_night", "lantern_eye", "exodus", "heart_of_faith"]]
## The five old Omen missions, off the board since the Tier 2 board switch (Tier 2 plan 2, 6A) but kept buildable: the tools, the campaign and a
## save that still names them (clears, bests, last night, a night in progress) keep working. Id -> the tier they were built on.
const RETIRED := {"miras_house": 2, "broken_lanterns": 2, "bell_ringers": 2, "market_panic": 2, "informer": 2}
## The town's readiness on each tier, as ResponseProfile.level(): Unaware, Organized, Prepared, God-Resistant twice.
const READINESS := [1, 2, 3, 4, 4]
## The base slots and Divine Power on each tier; the upgrades add to them.
## Tier 2 gives 4 (the user, 2026-12-03, S23): the five new missions' defs and the god gate play four.
const SLOTS := [3, 4, 4, 5, 6]
## The slots a retired mission keeps at its own tier, so no retired row (references, routes) moves with Tier 2's fourth slot.
const RETIRED_SLOTS := 3
## The highest tier whose missions and Hunt Endless Night deals (#ideas "Hide old Tier3 - Tier5 Missions", the user 2026-12-11): the old
## Tier 3-5 missions are hidden from a god's nights while the missions are reworked. A god above it keeps one card per tier, the extra
## cards dealt from Tiers 1..ENDLESS_TOP at their hardest version (MissionCards), and faces this tier's Hunt (GodNight.hunt_for). The
## board, the campaign, the DEV board and --play still show and build every tier. Raise it as reworked tiers come back.
const ENDLESS_TOP := 2
const DP := [6, 8, 10, 13, 16]
## The clock (dawn) on each tier, in seconds.
const CLOCKS := [300.0, 330.0, 360.0, 390.0, 420.0]
## The wishes heard at each tier's descent, and the believers' multiplier.
const WISHES := [2, 2, 3, 3, 3]
const MULTIPLIERS := [1.0, 1.5, 2.0, 2.5, 3.0]
## Cleared missions of a tier that open the next (spec §3.2), fewer while a tier has fewer missions (before M6). Whisper has five
## from v0.11 M2, so it takes the full three. Omen has five from v0.11 M3, so Wrath takes the full three too. Wrath has five from
## v0.11 M4, so Reckoning takes the full three too. Reckoning has five from v0.11 M5, so Ascendance takes the full three too. Ascendance has five from v0.11 M6; it is the last tier and opens nothing.
const NEED := 3
## The most slots a loadout can have: the HUD's row and the keys 1-6.
const MAX_SLOTS := 6
## The tier from which every mission keeps Halcyon's Gaze (spec §4), and the share of GazeMeter.SEEN_DEATH a seen death adds
## there: Broken Lanterns' share, a first guess for nights that kill hundreds.
const GAZE_TIER := 5
const GAZE_SHARE := 0.05
## Each board mission's type on its card (spec §3.1, §8).
const TYPES := {"warning": "Intercept", "miras_house": "Cult", "broken_lanterns": "Anchors", "vigil_flame": "Cult",
	"festival": "Break", "procession": "Kill", "last_judgement": "Destroy", "long_night": "Three acts",
	"tax_collector": "Kill", "spoiled_harvest": "Destroy", "lost_lamb": "Protect", "first_prayers": "Cult",
	"bell_ringers": "Intercept", "market_panic": "Break", "informer": "Kill", "crowns_bread": "Destroy", "prisoner": "Protect",
	"heretic_hunt": "Protect", "bishop": "Kill", "armoury": "Destroy", "sermon": "Cult", "relic_run": "Cult",
	"lantern_eye": "Anchors", "exodus": "Protect", "heart_of_faith": "Kill", "three_omens": "Omens",
	"feud": "Feud", "mask": "Mask", "usurper": "Usurper", "trial": "Trial"}
## Shared Wish Pool SP-4 (spec §7): wakes_town, seen_goal and kills_soldiers come from the probe audit and, where it had fewer than three
## won rows, from the goal (docs/KAK_Wish_Rework_Rulings.md §9, SP-4).
## The tags a mission declares for the wishes to filter on (spec §5.1): a wish listing one of them is never drawn there.
## unaware_town is not declared: board() derives it from the town's readiness (v0.11 M2). The Civilization Traits filter on them
## too (TraitDef.tags): the Festival's director gathers the square itself (gathers_square, no Festival Night) and its objective
## needs the crowd (crowd_needed, no Curfew); The Long Night's Act II may be that Festival, and its traits are drawn before the act
## is chosen, so it declares both (the traits' mission audit, docs/KAK_Civilization_Traits_Rulings.md). No wish clashes with them.
## SP-11: the retired Tier 2 missions a Capital god night can host (GodNight.retired_hosted) hear the pool too: broken_lanterns (audit 3/3), bell_ringers and
## market_panic (probe, seeds 1-3: bell_ringers soldiers dead 5/5/8, toll 0/0/0 and the alarm at Local Emergency on one run only; market_panic toll 3/3, alarm
## 3/3, soldiers dead 1/6/9). miras_house and informer keep the tags they had (docs/KAK_Wish_Rework_Rulings.md, SP-11).
const MISSION_TAGS := {"broken_lanterns": ["wakes_town", "kills_soldiers"], "bell_ringers": ["kills_soldiers"], "market_panic": ["wakes_town", "kills_soldiers"],
	"miras_house": ["spares_houses"], "tax_collector": ["hunts_tax_collector"], "informer": ["hunts_informer"],
	"crowns_bread": ["razes_bread", "wakes_town", "kills_soldiers"], "bishop": ["burns_temple", "wakes_town", "kills_soldiers"],
	"armoury": ["razes_barracks"], "exodus": ["shuts_gates"],
	"heart_of_faith": ["burns_temple", "wakes_town", "kills_soldiers"], "festival": ["gathers_square", "crowd_needed", "wakes_town"],
	"long_night": ["gathers_square", "crowd_needed", "wakes_town", "kills_soldiers"],
	"three_omens": ["crowd_needed", "seen_goal"], "feud": ["seen_goal"], "trial": ["gathers_square", "crowd_needed"],
	"prisoner": ["wakes_town", "kills_soldiers"], "heretic_hunt": ["kills_soldiers"],
	"last_judgement": ["wakes_town", "kills_soldiers"]}
## The tag every board mission in an Unaware town carries (v0.11 M2), and that readiness on ResponseProfile.level()'s scale.
const UNAWARE_TAG := "unaware_town"
const UNAWARE_LEVEL := 1
## The board's Festival (spec §7.2): the need rises to FESTIVAL_NEED, more come (FESTIVAL_CROWD) so it can be met, and the
## guard closes the square at FESTIVAL_CLOSE, before dawn.
const FESTIVAL_NEED := 80
const FESTIVAL_CROWD := 120
const FESTIVAL_CLOSE := 270.0


## A tier's entry in `table`, tiers counted from 1 (outside 1-5, the nearest tier's).
static func _at(table: Array, tier: int) -> Variant:
	return table[clampi(tier, 1, table.size()) - 1]


static func tier_name(tier: int) -> String:
	return String(_at(NAMES, tier))


static func missions(tier: int) -> PackedStringArray:
	return PackedStringArray(_at(MISSIONS, tier))


static func readiness(tier: int) -> int:
	return int(_at(READINESS, tier))


static func slots(tier: int) -> int:
	return int(_at(SLOTS, tier))


static func dp(tier: int) -> int:
	return int(_at(DP, tier))


static func clock(tier: int) -> float:
	return float(_at(CLOCKS, tier))


static func wishes(tier: int) -> int:
	return int(_at(WISHES, tier))


static func multiplier(tier: int) -> float:
	return float(_at(MULTIPLIERS, tier))


## Cleared missions of `tier` that open the next: NEED, or all of them while the tier has fewer (spec §3.2). Every tier has five from v0.11 M6.
static func need(tier: int) -> int:
	return mini(NEED, missions(tier).size())


## The tier the board mission `id` is on, or 0 when it is not on the board.
static func tier_of(id: String) -> int:
	for tier in range(1, NAMES.size() + 1):
		if missions(tier).has(id):
			return tier
	return 0


static func has(id: String) -> bool:
	return tier_of(id) > 0


## The tier a board version of `id` is built on: the live board's, else a retired mission's, else 0 (Tier 2 plan 2, 6A).
static func board_tier(id: String) -> int:
	var live := tier_of(id)
	return live if live > 0 else int(RETIRED.get(id, 0))


## Whether `id` is a mission a save may still name: on the live board or retired (Tier 2 plan 2, 6A).
static func known(id: String) -> bool:
	return has(id) or RETIRED.has(id)


## Every board mission, tier by tier.
static func all() -> PackedStringArray:
	var out := PackedStringArray()
	for tier in range(1, NAMES.size() + 1):
		out.append_array(missions(tier))
	return out


static func type_of(id: String) -> String:
	if TutorialNight.is_id(id):
		id = MissionBook.WARNING  # the guided night is The Warning's family (F26)
	return String(TYPES.get(id, ""))


static func mission_tags(id: String) -> PackedStringArray:
	return PackedStringArray(MISSION_TAGS.get(id, []))


## Believers paid on `tier` for `base` (spec §4): times the tier's multiplier, rounded.
static func believers(base: int, tier: int) -> int:
	return roundi(float(base) * multiplier(tier))


## A board mission (v0.11 M1, spec §4, §7.2): the ★ mission `id` at its tier.
## - The tier's clock (The Long Night keeps its acts').
## - Its readiness as a floor.
## - The base slots and DP plus `state`'s upgrades (MAX_SLOTS at most).
## - Its event times stretched to the longer clock.
## - No bonuses: the wishes take their place (the Tier 1 missions get the shared Unseen back through with_unseen(), W-R6 and G7).
## - Its mission tags, and at GAZE_TIER the Gaze objective.
## Null for an id neither on the board nor retired (board_tier()). MissionBook's own missions are fresh copies each call, so nothing here reaches them.
## `at_tier` (god P2, spec §10.2, Ruling P2-5): a board mission played at the god's tier (P2's Lantern stand-ins; the Hunts replaced them in P5, so no god code passes it now) -- 1-5 builds it at that tier's
## readiness, budget, clock, stretch, unaware tag and Gaze; anything else (the default 0) is the mission's own tier, exactly as before.
static func board(id: String, state: DescendState = null, at_tier := 0) -> MissionDef:
	var tier := board_tier(id)
	if tier == 0:
		return null
	if at_tier >= 1 and at_tier <= NAMES.size():
		tier = at_tier
	var m: MissionDef = checked(_from_act(id) if id == "festival" or id == "procession" else MissionBook.get_mission(id), id)
	if m == null:
		return null
	var own_clock := m.clock
	var p := ScaleBook.profile(id, tier)
	m.tier = tier
	m.tier_floor = readiness(tier)
	m.make_bonuses = Callable()
	m.mission_tags = mission_tags(id)
	# (v0.11 M2) Every Unaware board mission carries unaware_town, so the wishes that cannot sit in a sleeping town stay out.
	if m.response_profile(ResponseProfile.DEFAULT).level() <= UNAWARE_LEVEL and not m.mission_tags.has(UNAWARE_TAG):
		m.mission_tags.append(UNAWARE_TAG)
	_budget(m, tier, state, RETIRED_SLOTS if tier_of(id) == 0 and RETIRED.has(id) and tier == board_tier(id) else 0)
	if not m.has_acts():
		m.clock = clock(tier)
		m.stretch = m.clock / own_clock
	match id:
		"warning":
			_warning(m, p)
		# The four reworked Tier 1 missions (Tier 1 rework, G3): each branch fills only its own <m>_board.gd (a no-op until then).
		"tax_collector":
			TributeBoard.apply(m, p)
		"spoiled_harvest":
			HarvestBoard.apply(m, p)
		"lost_lamb":
			LambBoard.apply(m, p)
		"first_prayers":
			PrayersBoard.apply(m, p)
		"festival":
			_festival(m)
		"procession":
			m.tune = func(d: MissionDirector) -> void:
				var pd := d as ProcessionDirector
				if pd != null:
					pd.emerge_after = ProcessionDirector.EMERGE_AT / maxf(pd.stretch, 0.001)  # real seconds (R8: the wait is at most 40 s)
		"last_judgement":
			m.goal = "Destroy the Citadel and break the city before dawn"
	if tier >= GAZE_TIER:
		_gaze(m)
	return m


## `m` when it really is the mission `id` (v0.11 M1), else an error and null: MissionBook.get_mission() falls back to Last
## Judgement for an id it does not know, which would put a board id on the wrong mission without a word.
static func checked(m: MissionDef, id: String) -> MissionDef:
	if m != null and m.id == id:
		return m
	push_error("TierBook: no mission built for the board id '%s' (got '%s')" % [id, m.id if m != null else "null"])
	return null


## The tier's slots and DP plus the upgrades bought, for the mission and each of its acts, which take its tier and floor.
static func _budget(m: MissionDef, tier: int, state: DescendState, base_slots := 0) -> void:
	m.slots = mini((base_slots if base_slots > 0 else slots(tier)) + (state.slot_bought if state != null else 0), MAX_SLOTS)
	m.dp_capacity = dp(tier) + (state.dp_bought if state != null else 0)
	for a: ActDef in m.acts:
		a.tier = tier
		a.tier_floor = m.tier_floor
		a.slots = m.slots
		a.dp_capacity = m.dp_capacity


## The Festival or the Procession as a mission of its own (spec §8 rows 12 and 16): The Long Night's act -- its director,
## objectives and windows -- on a night of its own, in a town the floor raises. Its id is the act's.
static func _from_act(id: String) -> MissionDef:
	var a := MissionBook.long_night().act(id)
	var m := MissionDef.new()
	m.id = id
	m.name = a.name.trim_prefix("Act II: ")
	m.brief = a.brief
	m.goal = a.goal
	m.goal_label = a.goal_label
	m.lose = a.lose
	m.clock = a.clock
	m.profile = "unaware"
	m.pool = a.pool
	m.default_loadout = a.default_loadout
	m.intro_from = a.intro_from
	m.camera_at = a.camera_at
	m.intro_banner = m.name.to_upper()
	m.director = a.director
	m.make_objectives = a.make_objectives
	m.lantern = a.lantern  # v0.11.2
	return m


## The board's Festival (spec §7.2): its windows stretched to the 4:30 close, the need and the crowd raised before the
## director gathers it, and the close a deadline -- dawn is the tier's.
static func _festival(m: MissionDef) -> void:
	m.stretch = FESTIVAL_CLOSE / FestivalDirector.CLOSE_AT
	m.goal = "Break the festival before the guard closes the square at %s" % UiTheme.clock(FESTIVAL_CLOSE)
	m.tune = func(d: MissionDirector) -> void:
		var f := d as FestivalDirector
		if f != null:
			f.need = FESTIVAL_NEED
			f.crowd_size = FESTIVAL_CROWD
	m.make_objectives = func() -> Array[Objective]:
		var out: Array[Objective] = [FestivalObjective.new(), EventObjective.new("close", "Square closes", "closed")]
		return out


## The board's Warning (spec §7.2, reworked): one star, three watchmen (StarfallDirector), all three to stop. No stretch: the set-offs
## keep the spec's own times. v0.11.2: no mission narrows the draft, so the pool line v0.11.1 added (Death Mark) is gone.
static func _warning(m: MissionDef, p: Dictionary) -> void:
	m.director = StarfallDirector
	m.lantern = LanternWatch.KIND_HERALD  # v0.11.2 (as MissionBook.warning())
	m.stretch = 1.0
	m.brief = PackedStringArray(["One star falls over the town.", "Three watchmen will run to wake the bell."])
	m.goal = "Stop all three warnings before one reaches the Temple"
	m.goal_label = "The warnings die"
	m.lose = "A warning reaches the Temple, or dawn comes with a warning alive"
	m.make_objectives = func() -> Array[Objective]:
		var out: Array[Objective] = [StarsObjective.new(), HeraldObjective.new(), ClockObjective.new(false, "Dawn", "dawn")]
		return out
	# (the Warning rework, W-R6) Unseen stays a bonus here: board() clears every board mission's bonuses; the shared reward (G7) puts it back.
	with_unseen(m)
	ScaleBook.install_knobs(m, p)


## The shared Unseen reward (Tier 1 rework G7, P13): `m` keeps its own bonuses and gains one UnseenObjective after them, once however often this
## is called. board() clears every board mission's bonuses, so the Warning's _warning() and each Tier 1 mission's <m>_board.gd call this.
static func with_unseen(m: MissionDef) -> void:
	var inner := m.make_bonuses
	m.make_bonuses = func() -> Array[Objective]:
		var out: Array[Objective] = []
		if inner.is_valid():
			out.assign(inner.call())
		for o in out:
			if o is UnseenObjective:
				return out
		out.append(UnseenObjective.new())
		return out


## Halcyon's Gaze in a Tier 5 mission (spec §4): a GazeObjective after its own objectives -- in the mission, in each act and in each act's
## objectives made for the night -- unless they list one already (v0.11 M6, Decision 211: _with_gaze(), _with_gaze_for_night()). It waits
## while the director has no Gaze; the night's Descent gives one to a director that keeps none, and leaves a director's own (Decision 208).
static func _gaze(m: MissionDef) -> void:
	m.make_objectives = _with_gaze(m.make_objectives)
	for a: ActDef in m.acts:
		a.make_objectives = _with_gaze(a.make_objectives)
		if a.make_act_objectives.is_valid():
			a.make_act_objectives = _with_gaze_for_night(a.make_act_objectives)


## `make`'s objectives with a GazeObjective after them, unless they have one already (v0.11 M6, Decision 211: each new Tier 5 mission
## lists its own; Last Judgement and The Long Night list none, so theirs are as before).
static func _with_gaze(make: Callable) -> Callable:
	return func() -> Array[Objective]:
		var out: Array[Objective] = []
		if make.is_valid():
			out.assign(make.call())
		if not _has_gaze(out):
			out.append(GazeObjective.new())
		return out


## As _with_gaze(), for an act's objectives made for the night (v0.11 M6).
static func _with_gaze_for_night(make: Callable) -> Callable:
	return func(n: NightState) -> Array[Objective]:
		var out: Array[Objective] = []
		out.assign(make.call(n))
		if not _has_gaze(out):
			out.append(GazeObjective.new())
		return out


## `list` already holds a GazeObjective (v0.11 M6).
static func _has_gaze(list: Array[Objective]) -> bool:
	for o in list:
		if o is GazeObjective:
			return true
	return false
