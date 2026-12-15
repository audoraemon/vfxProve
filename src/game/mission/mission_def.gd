class_name MissionDef
extends RefCounted
## One mission (v0.08): what the board and Prepare show, the loadout it allows, the town it is played in, how it is
## won and lost, and the director that runs its scripted actors. MissionBook makes them.

var id := ""
var name := ""
## The Awakening Tier, 1 (Whisper) to 5 (Ascendance).
var tier := 1
## Two short lines for the board.
var brief := PackedStringArray()
## The goal line, for the board and Prepare.
var goal := ""
## The goal in a few words, for the results (unscored missions).
var goal_label := ""
## How it is lost, for Prepare's briefing.
var lose := ""
## Loadout: how many slots, and how much Divine Power the picks may cost in all (0: no budget).
var slots := 4
var dp_capacity := 0
## The powers it allows; empty for every power.
var pool := PackedStringArray()
## Might gauge (a god's night): > 0 makes it a gauge night of this size; 0 is every other mission. An ActDef inherits it.
var might_capacity := 0
## Seconds a full refill of the gauge takes, in a gauge night.
var might_refill := 60.0
## The god's sealed key (the Lantern's seal), "" for none.
var sealed := ""
## The god's own type (the bar's middle page), "" outside a god's night.
var god_type := ""
var clock := 360.0
## Seconds a completed Banishing Rite takes off the clock (v0.09.1: The Long Night's acts take 20, every other mission
## BanishingRite.PENALTY).
var rite_penalty := BanishingRite.PENALTY
## The city it is played in (City.by_id()): Mission makes it the active city before building the town.
var city: StringName = &"aldermere"
## The town's readiness: "" for the difficulty chosen on Prepare, "unaware" for The Warning's (v0.08 M4), "night" for The
## Long Night's first town (v0.09; each ActDef then sets its own).
var profile := ""
## The intro's camera: from `intro_from` to `camera_at` (ground units); its banner. `camera_at` is Vector2.INF unless the
## mission sets it: read it through camera(), which answers the active city's Citadel (a var initialiser cannot ask the
## active city, and a def is built before the city is chosen -- v0.12, ruling R25).
var intro_from := Vector2(2.7, 12.0)
var camera_at := Vector2.INF
var intro_banner := "MANIFEST"
## The camera zoom play rests at (0: Mission.PLAY_ZOOM). The Crusade War rests closer, so its figures read bigger; the simulation's view is untouched.
var play_zoom := 0.0
## A score and a rank in the results (Last Judgement), rather than objectives ticked or crossed.
var scored := false
## For runs with no Prepare screen (scripted runs, a standalone mission).
var default_loadout := PackedStringArray()
## A MissionDirector script, or null.
var director: GDScript
## func() -> Array[Objective], each call a fresh set (objectives may keep state).
var make_objectives: Callable
var make_bonuses: Callable
## The board's town readiness for its tier (v0.11 M1, spec §4), as ResponseProfile.level(): the town is at least this ready,
## whatever the mission sets; -1 off the board.
var tier_floor := -1
## How much slower the director's timeline runs (v0.11 M1, spec §7.2): a board mission's tier clock over its own, so its
## windows still fall inside the night; 1 off the board.
var stretch := 1.0
## func(director: MissionDirector) -> void: a board version's tuning of its director before its setup (v0.11 M1: the
## Festival's raised need); unset elsewhere.
var tune: Callable
## The tags the mission declares for the wishes to filter on (v0.11 M1, spec §5.1): "unaware_town", "spares_houses".
var mission_tags := PackedStringArray()
## v0.11.2 (spec 4.1): which Lantern the bell's toll turns on this night -- "" none (the toll is only the town's alarm), "herald" (the
## bell's ringer runs for the Temple: Warning, Omen, Starfall, Bell-Ringers), "watch" (Tax Collector, Informer), "gaze" (the toll adds
## LanternWatch.GAZE_TOLL to the Gaze: Mira's House, the Vigil Flame, Broken Lanterns, the Relic Run, the Sermon). An ActDef inherits it.
var lantern := ""
## Crusade War: the two hosts of a crusade night (neutral null; only GodNight._crusade_def sets it).
var muster: CrusadeMuster = null
## Crusade War 2: the Halcyon banners hanging on the played town's walls (0 draws nothing; GodNight.def_for() sets it on a town night).
var trophies := 0
## Crusade War 2: the god's Faith for field works (-1: free, a run with no god slot), and the town's last deploy ({} = none): the Deploy panel's default.
var works_faith := -1
var deploy_last := {}
## The results' title for a won night and, by reason, for a lost one (ResultsScreen.title_for); "" and {} change nothing.
var win_title := ""
var lose_titles := {}
## The stolen gifts the god carries into this night (god P3, MS §4): RiteBook ids. Set only by GodNight.def_for() -- the board, the campaign
## and the references never set it, so it stays empty and moves nothing. An ActDef inherits it.
var gifts := PackedStringArray()


## A mission played in acts (v0.09, The Long Night): its ActDefs, the first one first. Empty for a single act.
var acts: Array = []


## Where the intro's camera comes to rest and play begins: `camera_at`, else the active city's Citadel (Aldermere's
## TownLayout.CITADEL_ORIGIN exactly). An ActDef inherits it.
func camera() -> Vector2:
	return camera_at if camera_at != Vector2.INF else City.current().citadel_origin()


## What a town must have for this mission (MissionNeeds, Places.has()).
func needs() -> PackedStringArray:
	return MissionNeeds.of(id)


## True for a god's gauge night: Mission gives its Rules a Might pool.
func gauge() -> bool:
	return might_capacity > 0


func has_acts() -> bool:
	return not acts.is_empty()


func first_act() -> ActDef:
	return acts[0] if has_acts() else null


func act(id: String) -> ActDef:
	for a in acts:
		if (a as ActDef).id == id:
			return a
	return null


## The primary objectives, fresh, in the order they decide the mission.
func objectives() -> Array[Objective]:
	var out: Array[Objective] = []
	if make_objectives.is_valid():
		out.assign(make_objectives.call())
	return out


## The bonus objectives, fresh; they only report in the results.
func bonuses() -> Array[Objective]:
	var out: Array[Objective] = []
	if make_bonuses.is_valid():
		out.assign(make_bonuses.call())
	return out


## The power keys it allows, in PowerBook's order when it allows every one.
func powers() -> PackedStringArray:
	return pool if not pool.is_empty() else PowerBook.keys()


func allows(key: String) -> bool:
	return powers().has(key)


## Prepare's difficulty picker applies: the mission does not set the town's readiness itself, nor does its board tier
## (v0.11 M1, spec §4: board missions drop the picker).
func chooses_difficulty() -> bool:
	return profile == "" and tier_floor < 0


## The town's response for this mission: the difficulty chosen on Prepare, unless the mission sets its own. A night
## (v0.10) answers with its first act's town, which reads the night it is given: the campaign's Feast after a rung bell.
## On the board (v0.11 M1) the tier's readiness is a floor: raised to, never lowered.
func response_profile(chosen: ResponseProfile.Tier) -> ResponseProfile:
	var own: ResponseProfile
	if profile == "night" and has_acts():
		own = first_act().response_profile(chosen)
	elif profile == "unaware" or profile == "night":
		own = ResponseProfile.unaware()
	elif tier_floor >= 0:
		own = ResponseProfile.for_level(tier_floor)
	else:
		own = ResponseProfile.for_tier(chosen)
	return own.at_least(tier_floor)


## The mission's director, made and tuned but not yet set up (v0.11 M1): its timeline's stretch, and any tuning a board
## version asks for, are in place before its _begin() runs. Null for a mission without one.
func make_director() -> MissionDirector:
	if director == null:
		return null
	var d := director.new() as MissionDirector
	d.stretch = stretch
	if tune.is_valid():
		tune.call(d)
	return d
