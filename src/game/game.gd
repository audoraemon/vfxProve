class_name Game
extends Node
## The game: which screen is up, what the save file remembers, and the mission it runs. Screens are children
## it makes and frees one at a time; each tells it what the player pressed through a "<screen>:<action>"
## string, and FLOW says where that leads. Keeping the flow as data is what makes it provable without
## building a single screen.

## The last five are Endless Night's (god P1, spec §14): the slot select, the god select, the hub, the skill tree and the Faith screen.
enum Screen {TITLE, BOARD, PREPARE, MISSION, RESULTS, INTERLUDE, CAMPAIGN, ENDING, UPGRADES, SLOTS, GOD_SELECT, HUB, TREE, FAITH, WORLD}

## Where every button leads (spec §1; v0.08 puts the mission board between the Title and Prepare, and Results and
## Pause go back to it). Pause is not a screen of its own: it sits over the mission, which is why "pause:resume"
## leads back to MISSION -- on_action() resumes that mission rather than building a new one.
const FLOW := {
	"title:play": Screen.BOARD,
	"board:pick": Screen.PREPARE,
	"board:back": Screen.TITLE,
	"prepare:manifest": Screen.MISSION,
	"prepare:back": Screen.BOARD,
	"mission:over": Screen.RESULTS,
	"results:replay": Screen.MISSION,
	"results:change": Screen.PREPARE,
	"results:missions": Screen.BOARD,
	"pause:resume": Screen.MISSION,
	"pause:restart": Screen.MISSION,
	"pause:change": Screen.PREPARE,
	"pause:missions": Screen.BOARD,
	# Between the acts of a night (v0.09): the interlude over the frozen town, the re-draft, and BEGIN, which carries
	# on in the same Mission node rather than building a new one.
	"mission:act_over": Screen.INTERLUDE,
	"interlude:draft": Screen.PREPARE,
	"interlude:missions": Screen.BOARD,
	"prepare:begin": Screen.MISSION,
	# The Lantern campaign (v0.10): its night screen, the draft for tonight, the night's results leading on to the next
	# night or the ending, and Pause's way back to the night screen.
	"title:campaign": Screen.CAMPAIGN,
	# Endless Night from the title (god T1R, D7): the title's first row opens the slot select; its Back returns to the title.
	"title:endless": Screen.SLOTS,
	"campaign:draft": Screen.PREPARE,
	"campaign:title": Screen.TITLE,
	"prepare:campaign": Screen.CAMPAIGN,
	"results:next": Screen.CAMPAIGN,
	"results:ending": Screen.ENDING,
	"pause:campaign": Screen.CAMPAIGN,
	"ending:title": Screen.TITLE,
	# An ending not yet seen (v0.10 M5: the game quit on the last night's Results) opens from the title's Campaign.
	"title:ending": Screen.ENDING,
	# The Upgrades screen's way back. Nothing leads to it since the board became a test mode (god P1, ruling C3: no Upgrades button),
	# but the screen and its Back stay for a later change of mind.
	"upgrades:back": Screen.BOARD,
	# Endless Night (god P1, spec §14 P1, rulings C2, P14): from the board's DEV ENDLESS button to the slot select, the god select for a
	# new god, the hub, and from the hub to a night's Prepare, the Skill Tree, the Faith screen or the title. A night's Results go back
	# to the hub, to the tree or to Faith; Prepare's back, Pause's Abandon and the interlude's Missions go back to the hub too.
	"board:endless": Screen.SLOTS,
	"slots:continue": Screen.HUB,
	"slots:new": Screen.GOD_SELECT,
	"slots:back": Screen.BOARD,
	"slots:title": Screen.TITLE,
	"god:chosen": Screen.HUB,
	"god:back": Screen.SLOTS,
	"hub:descend": Screen.WORLD,
	"world:descend": Screen.PREPARE,
	"world:back": Screen.HUB,
	"hub:awaken": Screen.PREPARE,
	"hub:tree": Screen.TREE,
	"hub:faith": Screen.FAITH,
	"hub:title": Screen.TITLE,
	"tree:back": Screen.HUB,
	"faith:back": Screen.HUB,
	"prepare:hub": Screen.HUB,
	"results:continue": Screen.HUB,
	"results:tree": Screen.TREE,
	"results:faith": Screen.FAITH,
	"pause:abandon": Screen.HUB,
	"interlude:hub": Screen.HUB,
	# Remembrance (Skill Tree wheel, Task 5): the tree's REMEMBRANCE button opens the free memory of the Capital for the selected power;
	# its pause's Leave returns to the tree on the same Authority and power. Neither touches the god's file.
	"tree:remember": Screen.MISSION,
	"pause:leave_memory": Screen.TREE,
}

const MISSION_SCENE := "res://scenes/mission.tscn"
const SANDBOX_SCENE := "res://scenes/sandbox.tscn"
## The fade into a mission: out to black, the mission loads behind it, back in once its town is there.
const FADE_OUT := 0.25
const FADE_IN := 0.35
## The ways into a night that always take the short descend transition (descend_short()).
const SHORT_DESCENTS := ["pause:restart", "results:replay"]
## Where --flow-test keeps its save, so a scripted run never touches the player's best score.
const FLOW_TEST_SAVE := "user://test_flow.cfg"
## Where --flow-test keeps its volumes (v0.11.2): the player's own settings file is neither read nor written by a scripted run.
const FLOW_TEST_SETTINGS := "user://test_flow_settings.cfg"
## Where a --show photograph keeps its volumes: a photo run never rewrites the player's user://kak_settings.cfg.
const SHOW_SETTINGS := "user://test_show_settings.cfg"
## Where --show=<screen> writes its save (v0.10 M5 final review). A sample builds a state of its own -- --show=ending a
## campaign that has ended, --show=campaign-choice one on Night 2 -- and the first key pressed on it (Enter on the ending,
## MANIFEST after a card) writes the save, which would have replaced the player's real campaign with the sample. Under
## --show the screens still open on the player's own save, but write to this file instead; nothing ever reads it back.
const SHOW_SAVE := "user://test_show.cfg"
## Where --flow-test keeps its three god slots (god P1, Endless Night): `PATH_BASE`'s twin, so a scripted run never touches the player's gods.
## Its files are removed at the start and the end of the run.
const FLOW_TEST_GOD := "user://test_flow_god_"
## Where a --play run keeps its save and its gods (Tier 1 rework G7): never kak_save.cfg, never the player's god slots.
const PLAY_SAVE := "user://test_play.cfg"
const PLAY_GOD := "user://test_play_god_"
## A --play run's settings: the player's are copied here once at start, and every later write (Options) lands here, never in kak_settings.cfg.
const PLAY_SETTINGS := "user://test_play_settings.cfg"
## Where a --show photograph keeps its god slots: the player's `user://kak_god_<n>.cfg` is neither read nor written by a photograph.
const SHOW_GOD := "user://test_show_god_"
## A --tips-test run (the tutorial's play test, Tips.allowed): its own save, settings and god slots, removed at start, never the player's.
const TIPS_SAVE := "user://test_tips_play.cfg"
const TIPS_SETTINGS := "user://test_tips_play_settings.cfg"
const TIPS_GOD := "user://test_tips_play_god_"

## The --show names of the soldier duties' photographs (soldier duties Task 9): a board night with one duty staged through the crowd's own calls.
const DUTY_SHOWS := ["duty-guard", "duty-beat", "duty-corpse", "duty-cordon", "duty-sweep", "duty-gate", "duty-escort"]
## The new Tier 1 missions' photographs (v0.11 M2): each its board night as the tour lands, its tags and HUD in view.
const TIER1_SHOWS := ["warning", "tax_collector", "spoiled_harvest", "lost_lamb", "first_prayers"]
## The new Tier 2 missions' photographs (v0.11 M3): each its board night as the tour lands, its tags and HUD in view.
const TIER2_SHOWS := ["three_omens", "feud", "mask", "usurper", "trial"]
## The new Tier 3 missions' photographs (v0.11 M4): each its board night as the tour lands, its tags and HUD in view;
## heretic_hunt-sweep has its first standard raised at once, for the district outline's photograph (Decision 79).
const TIER3_SHOWS := ["crowns_bread", "prisoner", "heretic_hunt", "heretic_hunt-sweep"]
## The new Tier 4 missions' photographs (v0.11 M5): each its board night as the tour lands, its tags and HUD in view.
const TIER4_SHOWS := ["bishop", "armoury", "sermon", "relic_run"]
## The new Tier 5 missions' photographs (v0.11 M6): each its board night as the tour lands, its tags and HUD in view; lantern_eye-hunt has
## its first mirror up at once and a beam drawn to a cast; heart_of_faith-odran has the flame out and the litter on its road.
const TIER5_SHOWS := ["lantern_eye", "exodus", "heart_of_faith", "lantern_eye-hunt", "heart_of_faith-odran"]
## The Might gauge's photographs: a Tier 5 god mid-night in an Endless gauge night, one ability on cooldown and the gauge part spent. `bar-hidden`
## has the strip (the armed ability, the gauge, the hint), `bar-open` the ability bar open on the god's own type's page. Staged by `_stage_bar()`.
const BAR_SHOWS := ["bar-hidden", "bar-open"]
## The Cube's photographs (Cube Awaken Task 11): `cube-plan` the Plan with one gate raised and the routes drawn, `cube-fight` the Fight with a
## party at the ring and the Lantern stone lit. Staged by `_stage_cube()`.
const CUBE_SHOWS := ["cube-plan", "cube-fight"]
## The Lantern Hunts' photographs (god P5, Task 14, MS §1-§6): each Hunt as the god of its tier plays it (GodNight.def_for()). `-start` is the
## intro's end with the banners gone; the others are staged through the director's own paths by `_stage_hunt()`: `hide_faithful-trail` the search
## on the north-west household's trail, `silence_witness-relay` a witness killed in sight of his mate, `expel_inquisitor-captain` the captain out
## on his round, `break_hunt-taken` a bearer at a house's door, `face_halcyon-pyre` a believer bound to the stake. `prepare-hunt-1` .. `-5` are the
## Hunts' Prepare screens at the five tiers and `board-dev-hunts` the DEV tab's Hunt row; neither is a night.
const HUNT_SHOWS := ["hide_faithful-start", "hide_faithful-trail", "hide_faithful-broken", "hide_faithful-march", "silence_witness-start", "silence_witness-relay", "expel_inquisitor-start",
	"expel_inquisitor-captain", "break_hunt-start", "break_hunt-taken", "face_halcyon-start", "face_halcyon-pyre"]
const HUNT_PREPARE_SHOWS := ["prepare-hunt-1", "prepare-hunt-2", "prepare-hunt-3", "prepare-hunt-4", "prepare-hunt-5"]
## Grass: what shows between screens, the same clear colour the mission uses.
const CLEAR := Color("6e8230")
## What --show=results displays: a winning run with every line of the table in use.
const SAMPLE_RESULT := {
	"mission": "last_judgement", "won": true, "reason": "citadel", "score": 15350, "rank": "S", "best": true,
	"lines": [
		{"label": "The city has fallen", "value": "", "points": 5000},
		{"label": "Time left", "value": "3:20", "points": 5000},
		{"label": "Buildings destroyed", "value": "60", "points": 2400},
		{"label": "Citizens killed", "value": "110", "points": 1100},
		{"label": "Soldiers killed", "value": "50", "points": 1250},
		{"label": "Citizens escaped", "value": "0", "points": 0},
		{"label": "Chains", "value": "2", "points": 600},
	],
}
## What --show=results-warning displays (v0.08): The Warning won unseen, its messenger killed by Silent Doom.
const SAMPLE_WARNING_RESULT := {
	"mission": "warning", "won": true, "reason": "warning", "time": 21.4, "best": true,
	"goal": {"label": "Stop the warning", "done": true}, "bonuses": [{"label": "Unseen", "earned": true}],
	"solved_by": ["VEIL"], "relays": 0,
}
## What --show=results-night displays (v0.09): a night won by the Festival path, Act III lost on its clock.
const SAMPLE_NIGHT_RESULT := {
	"mission": "long_night", "won": false, "reason": "timeout", "score": 11650, "rank": "B", "best": true,
	"time": 421.0, "path": "festival",
	"acts": [
		{"act": "omen", "won": true, "reason": "warning", "bonuses": [{"label": "Unseen", "earned": true}], "time": 41.0},
		{"act": "festival", "won": true, "reason": "festival", "bonuses": [{"label": "Bell silent", "earned": false}],
			"time": 98.0},
		{"act": "judgement", "won": false, "reason": "timeout", "bonuses": [{"label": "Quiet succession", "earned": false}],
			"time": 180.0},
	],
	"lines": [
		{"label": "Buildings destroyed", "value": "38", "points": 1520},
		{"label": "Citizens killed", "value": "64", "points": 640},
		{"label": "Soldiers killed", "value": "21", "points": 525},
		{"label": "Citizens escaped", "value": "9", "points": 0},
		{"label": "Chains", "value": "1", "points": 300},
	],
	"bonuses": [], "goal": {"label": "The night is yours", "done": false},
}
## What --show=results-feast displays (v0.10 M5): the campaign's Feast won by breaking the festival, its bonus earned.
const SAMPLE_FEAST_RESULT := {
	"mission": "feast_festival", "won": true, "reason": "festival", "time": 96.0, "path": "",
	"acts": [{"act": "festival", "won": true, "reason": "festival", "bonuses": [{"label": "Before the bell", "earned": true}],
		"time": 96.0}],
	"goal": {"label": "The festival is broken", "done": true}, "bonuses": [{"label": "Before the bell", "earned": true}],
	"campaign": {"won": true, "dp_gain": 3, "dp": 13, "bites": 0, "ending": ""},
}

## What --show=results-descend displays (v0.11 M1): the board's Warning caught by dawn after its main objective -- a granted wish
## lost, one failed -- as a test-mode night (god P1): nothing banked, its fastest clear shown.
const SAMPLE_DESCEND_RESULT := {
	"mission": "warning", "won": true, "reason": "warning", "time": 214.0, "goal": {"label": "The warnings die", "done": true},
	"bonuses": [],
	"descend": {"tier": 1, "main": true, "main_time": 201.0, "main_reward": 10, "ascended": false, "caught": "dawn",
		"lost_text": "lost: dawn came", "earned": 10, "kept": 0,
		"wishes": [{"text": "Burn the moneylender's house", "reward": 10, "state": "granted", "lost": true},
			{"text": "Show me a sign", "reward": 5, "state": "failed", "lost": false}],
		"bank": {"test": true, "night": 1, "cleared": true, "first_clear": true, "bests": ["Fastest clear 3:21"]}},
}
## What --show=results-endless displays (god P1, spec §9.2): the Warning won with two wishes granted, 120 Divine Power and two levels
## gained (7 and 8), the bar left a fifth of the way to the next.
const SAMPLE_ENDLESS_RESULT := {
	"mission": "warning", "won": true, "reason": "warning", "time": 201.0, "goal": {"label": "The warnings die", "done": true},
	"bonuses": [], "best": false,
	"descend": {"tier": 1, "main": true, "main_time": 201.0, "main_reward": 10, "ascended": false, "caught": "", "lost_text": "",
		"earned": 30, "kept": 2,
		"wishes": [{"text": "Burn the moneylender's house", "reward": 10, "state": "granted", "lost": false},
			{"text": "Show me a sign", "reward": 10, "state": "granted", "lost": false}]},
	"god": {"divine_power": 120, "levels": [7, 8], "points": 2, "lost": 0, "capped": false, "level": 8, "bar": [20, 50], "believers": 30,
		"faith": 30, "faith_total": 210, "notice": 0, "notice_change": 0, "night": 7, "bests": ["Fastest clear 3:21"]},
}
## What --show=results-hunt-won displays (god P2, spec §10.3; god P5: the real Tier 1 Hunt): Hide the Faithful, won -- the main objective done, the
## Notice back to 0 (from 100) and the Hunt's Faith bonus paid. Shaped like GodNight.bank()'s result.
const SAMPLE_HUNT_WON := {
	"mission": "hide_faithful", "won": true, "reason": "faithful_out", "time": 188.0, "goal": {"label": "The faithful are hidden", "done": true},
	"bonuses": [], "best": false,
	"descend": {"tier": 1, "main": true, "main_time": 188.0, "main_reward": 10, "ascended": false, "caught": "", "lost_text": "",
		"earned": 10, "kept": 0, "wishes": []},
	"god": {"divine_power": 80, "levels": [8], "points": 1, "lost": 0, "capped": false, "level": 8, "bar": [15, 50], "believers": 10,
		"faith": 10, "faith_total": 240, "notice": 0, "notice_change": -100, "night": 7, "bests": [],
		"hunt": {"tier": 1, "id": "hide_faithful", "title": "Hide the Faithful", "won": true, "faith": 50, "sealed": "", "seal_nights": 0},
		"unsealed": "", "hunt_next": false},
}
## What --show=results-hunt-lost displays (god P2, spec §10.3): the same Hunt lost -- two believers taken -- the Notice set to 50 and the
## most-carried ability sealed for three nights.
const SAMPLE_HUNT_LOST := {
	"mission": "hide_faithful", "won": false, "reason": "faithful_lost", "time": 140.0, "goal": {"label": "The faithful are hidden", "done": false},
	"bonuses": [], "best": false,
	"descend": {"tier": 1, "main": false, "main_time": 0.0, "main_reward": 10, "ascended": false, "caught": "", "lost_text": "lost: two believers were taken",
		"earned": 0, "kept": 0, "wishes": []},
	"god": {"divine_power": 0, "levels": [], "points": 0, "lost": 0, "capped": false, "level": 7, "bar": [20, 50], "believers": 0,
		"faith": 0, "faith_total": 180, "notice": 50, "notice_change": -50, "night": 7, "bests": [],
		"hunt": {"tier": 1, "id": "hide_faithful", "title": "Hide the Faithful", "won": false, "faith": 0, "sealed": "smite", "seal_nights": 3},
		"unsealed": "", "hunt_next": false},
}

var screen := Screen.TITLE
var save: SaveFile
## Where the save file lives: the real one, FLOW_TEST_SAVE under --flow-test, or SHOW_SAVE under --show.
var save_path := SaveFile.PATH
## The volumes (v0.11.2): loaded and put on the buses at boot, edited by the Options panel (pause and title), saved apart from the progress.
var settings := Settings.new()
var settings_path := Settings.PATH
## The four powers the player drafted, kept so Replay can run them again.
var loadout := PackedStringArray()
## The mission to play (v0.08): Last Judgement until the board picks one.
var mission_id := MissionBook.LAST_JUDGEMENT
## The last mission's numbers, for the Results screen: Rules.result() -- won, reason, score, rank, lines, ... --
## and best.
var result := {}

## The running mission. It outlives the MISSION screen by one step: the Results screen is drawn over its
## frozen ruins, which is the payoff for the whole run.
var _mission: Mission
## Title, the board, Prepare or Results: whichever full screen is up.
var _screen_node: Node
## The pause menu, while it is up. It sits over the mission instead of replacing it.
var _pause: PauseMenu
## Black over everything between screens, so a fresh mission's bare battlefield is never shown (note 6).
var _fader: Fader
## The way into a night (descend transition): the vortex, the cloud sky while the town builds, the dive onto it. Every entry through
## _faded_into_mission() plays it, except headless (the suite, references and gates keep the Fader) unless a test forces it.
var _transition: DescendTransition
## The mission's UI nodes (under the world view's ui) hidden while the clouds and the dive are up, shown again at the landing.
var _descend_hud: Array = []
## How long the last mission's start() took (ms; the town's build, in the frame its shader prewarm ends), -1 before one ran.
var _start_ms := -1
## True while a MANIFEST/Replay/Restart fade is under way, so a second click cannot start a second one.
var _fading := false
## True once that fade has the new mission up, behind the black and then coming back in (v0.08.2): the player can
## already pause and Restart, or go to Prepare and MANIFEST again, and that request is kept for when the fade ends.
var _fading_in := false
## A MANIFEST/Replay/Restart pressed during a fade-in (v0.08.2), run when the fade ends. Any other screen change
## drops it: the player has gone somewhere else since.
var _mission_queued := false
## The route of that queued request ("pause:restart", "prepare:manifest", ...): it picks its transition (descend_short()).
var _queued_action := ""
## True from an act's end until the next act begins (v0.09): the interlude and the Prepare after it keep the mission.
var _between_acts := false
## Whether the FLOW step function now played reached its last line, which sets this (_flow_part()).
var _flow_ended := false
## The act the interlude's choice card picked ("" for the only one that follows).
var _next_path := ""
## The interlude, while it is up.
var _interlude: InterludeScreen
## True while the Lantern campaign is being played (v0.10), from its night screen until the title or the board: Prepare
## drafts within the campaign's slots and budget, a finished night is recorded on it, and Pause and Results lead back to
## its night screen.
var _in_campaign := false
## The ability levels the board's Prepare picker chose (god P1, spec §3, ruling P13): power key -> level 1-5, absent = 1. Set from
## Prepare's draft at MANIFEST and BEGIN, handed to the mission, and shown again by Prepare after Change powers; kept for Again
## and Restart, reset by a new board pick, and never saved.
var levels := {}
## --dev (capital plan, Task 15): the board shows its DEV tab, the dev-only missions (MissionBook.dev_missions()).
var dev := false
## Endless Night's god (god P1, spec §4): the slot being played, read or made from the slot select. null outside Endless Night.
var god: GodSlot = null:
	set(value):
		god = value
		Tips.set_god(god, Callable(self, "_write_god"))  # the open god keeps the tip cards it has seen (no-op without a Tips node)
## Which of the three slots (1-3) `god` is, and where the slots' files live: GodSlot.PATH_BASE, FLOW_TEST_GOD under --flow-test, SHOW_GOD under --show.
var god_slot := 0
## A --play run (Tier 1 rework G7): the board id it starts ("" outside it) and the god type whose two starters it plays.
var _play_id := ""
var _play_type := ""
var god_base := GodSlot.PATH_BASE
## True from the slot select to the hub and its nights (god P1); false at the title and the board, as `_in_campaign` is. Prepare, the
## pause menu, the interlude and Results read it: a night is the god's, banked to its file and never to the board's save (C7).
var _in_endless := false
## Where the slot select was opened from (god T1R, D7): the title's Endless Night row, or the board's DEV ENDLESS button. Back returns there,
## and only the board's door turns the tree's dev fill on.
var _endless_from := Screen.BOARD
## A line the next hub shows once (god P1, Ruling P9, P21): "Night 3 was abandoned: a lost night." after an Abandon or a slot found mid-night.
var _hub_line := ""
## The station page the god is returning from ("tree" or "faith"), for the Chamber's zoom back out; read once by the hub.
var _hub_from := ""
## God's Chamber step 8: the cover over a page as it fades in from (or out to) its station's colour (ChamberPageFade), the station whose
## zoom brought the page up ("" for none), and a page Back whose fade out has finished, now going on to the room.
var _page_fade: ChamberPageFade
var _page_station := ""
var _page_back_through := ""
## The town the next night is played in (the World Map's choice; Aldermere for a rite or the Hunt).
var night_town := "aldermere"
## The tier the next night is played at: the picked card's (Mission Cards §3); 0 for the mission's own tier (a rite, a fixture).
var night_tier := 0
## Remembrance (Skill Tree wheel, Task 5): the power key being remembered ("" outside it), its level, whether the memory is at night, and
## the tree's state (centred Authority, selection) to give back when Leave returns to it. Never saved.
var _remembering := ""
var _memory_level := 1
var _memory_night := false
var _tree_state := {}
## Whose tree state that is (slot, type, seed): a different god opens its own default.
var _tree_state_of := ""


## The slot select's Back (god T1R, D7): to the title when Endless Night was opened from the title's first row, to the board when from the
## board's DEV ENDLESS button. A static so a suite can prove it.
static func slots_back_action(from: int) -> String:
	return "slots:title" if from == Screen.TITLE else "slots:back"


## The screen an action leads to, or -1 when nothing offers it.
static func next_screen(action: String) -> int:
	return int(FLOW.get(action, -1))


## The file a run writes its save to: `current`, unless a --show sample is up (v0.10 M5 final review), which writes to
## SHOW_SAVE: a key pressed on a photographed screen must never reach the player's own save. Any --show value counts, so
## a sample added later is covered without anyone remembering to list it.
static func save_path_for(show: String, current: String) -> String:
	return SHOW_SAVE if show != "" else current


## The loadout Prepare opens with for a mission: the last one drafted for it, and for the night (v0.09) -- never
## played, or an old save with no section for it -- the night's default loadout. The other missions open empty.
static func starting_loadout(from: SaveFile, id: String) -> PackedStringArray:
	var kept := from.loadout_for(id)
	var def := MissionBook.get_mission(id)
	return def.default_loadout if kept.is_empty() and not def.acts.is_empty() else kept


## The powers the draft greys and refuses (v0.11 M1, spec §3.4): none, now that the board is a test mode with every power open
## (god P1, spec §3, ruling C3). The signature stays, and so does the unlock economy in DescendState, for a later change of mind.
static func locked_for(_from: SaveFile, _in_campaign: bool) -> PackedStringArray:
	return PackedStringArray()


## The powers a mission picked outside the campaign greys: none (god P1, ruling C3; it was none for a dev mission and the locks
## for any other).
static func board_locked_for(_from: SaveFile, _id: String) -> PackedStringArray:
	return PackedStringArray()


## The board's version of a mission for Prepare and the night (god P1, ruling C3): TierBook's slots and Might and no upgrades
## (`Mission.def_for(id, true, null)`). It takes no state, so a save's bought Might or slot changes nothing.
static func board_def(id: String) -> MissionDef:
	return Mission.def_for(id, true, null)


## Opens the god in `file` (god P1, spec §9.1, Ruling P9), as [the slot or null, the line the hub shows once]. A slot found with `in_night`
## set was left after its clock started -- the game was closed or crashed mid-night -- so it is forfeited at once (a lost night: counted,
## nothing earned), written, and the line is GodNight.forfeit()'s. A missing or damaged file gives [null, ""]. A static so a suite can prove it.
static func load_god(file: String) -> Array:
	var slot := GodSlot.read(file)
	if slot == null:
		return [null, ""]
	var line := ""
	if slot.in_night != "":
		line = String(GodNight.forfeit(slot).line)
		line = join_lines(line, write_god(slot, file))  # a forfeit now costs Notice: a disk error must not hide it (god P2, pre-flight G1)
	return [slot, line]


## What the hub says once when the god's file could not be written (god P2, Ruling P2-13): `%d` is the error code.
const WRITE_FAILED := "The god could not be saved (error %d): progress since the last save may be lost."
## The night's banner when the clock's start could not be written (review M4): a quit from here would escape the Notice unseen otherwise.
const CLOCK_SAVE_FAILED := "THE GOD COULD NOT BE SAVED"


## Writes `slot` to `file` (god P2, Ruling P2-13): "" when saved, else WRITE_FAILED's line. A forfeit costs Notice now, so a quit that
## escapes it through a disk error has to be seen. A static so a suite can prove it.
static func write_god(slot: GodSlot, file: String) -> String:
	var err := slot.write(file)
	return "" if err == OK else WRITE_FAILED % err


## `line` with `extra` added after it (god P2, Ruling P2-13, review I1): nothing when `extra` is empty, and nothing when `line` already says
## it, so a disk that fails every write shows its one sentence once on the hub, not once per write. A static so a suite can prove it.
static func join_lines(line: String, extra: String) -> String:
	if extra == "" or line.contains(extra):
		return line
	return extra if line == "" else line + " " + extra


## The levels a between-acts Prepare shows (god P1, final review M1): the board night's, chosen so far; none in the campaign, whose picker is
## off and whose `levels` may be a board night's left behind. A static so a suite can prove it.
static func between_acts_levels(campaign: bool, chosen: Dictionary) -> Dictionary:
	return {} if campaign else chosen


## What a finished Endless Night night does (god P1, Rulings P9, P10, C7): it is banked to the god (GodNight.bank(): Divine Power, Faith, bests,
## the carried abilities) and the result carries it for the results screen. The caller writes the god's file. Nothing of the board's save is
## touched -- no SaveFile is even passed in -- and no NEW BEST shows. A static so a suite can prove it.
static func bank_god_night(slot: GodSlot, id: String, kept: PackedStringArray, outcome: Dictionary) -> void:
	outcome["god"] = GodNight.bank(slot, id, kept, outcome)
	outcome["best"] = false


## The files a `--play=<id>` run uses (Tier 1 rework G7, P14): {"save", "god"}, or {} without --play. A static so a suite can prove a play run never reaches
## kak_save.cfg.
static func play_files(args: PackedStringArray) -> Dictionary:
	if Battlefield.arg_value(args, "--play") == "":
		return {}
	return {"save": PLAY_SAVE, "god": PLAY_GOD, "settings": PLAY_SETTINGS}


## Copies the player's settings once into PLAY_SETTINGS (the old copy removed first); OK, or the copy's error (pushed). A static so a suite can prove it.
static func seed_play_settings() -> Error:
	var to := ProjectSettings.globalize_path(PLAY_SETTINGS)
	DirAccess.remove_absolute(to)
	var err := DirAccess.copy_absolute(ProjectSettings.globalize_path(Settings.PATH), to)
	if err != OK and FileAccess.file_exists(Settings.PATH):  # no settings file yet is not an error
		push_error("KAK --play could not copy the settings to %s (error %d); using fresh ones there" % [PLAY_SETTINGS, err])
	return err


## Which test-file branch _ready() takes, in its order: "flow" (--flow-test), else "play" (--play), else "show" (--show), else "tips" (--tips-test: the
## tutorial's own play test, tips on), else "". A static so a suite can prove --play with --show or --mission stays on test files.
static func file_branch(args: PackedStringArray) -> String:
	if "--flow-test" in args:
		return "flow"
	if not play_files(args).is_empty():
		return "play"
	if Battlefield.arg_value(args, "--show") != "":
		return "show"
	if "--tips-test" in args:
		return "tips"
	return ""


## The mission id a `--play=<id> [--city=<city>]` starts: an Awaken rite id (RiteBook, Cube Awaken Task 11), a Tier 1 or Tier 2 board id (the Omen tab's five are MissionBook.TIER2_NEW), put in its city when given; "" for anything else.
static func play_id(id: String, city: String, hidden := false) -> String:
	if CrusadeBook.is_crusade(id):
		return id  # Halcyon's crusade at the War Field (Crusade War Task 13): the dev muster (Aldermere, 198 believers) or play_muster()'s, no board, no city
	if RiteBook.has(id):
		return id  # an Awaken rite (the Cube's Sapling) plays at once from its id; it is no board mission, so no city
	if not (hidden and (TierBook.RETIRED.has(id) or HuntBook.has(id))) and (id == "" or TierBook.tier_of(id) < 1 or TierBook.tier_of(id) > 2):
		return ""
	return MissionBook.city_id(id, StringName(city)) if city != "" else id


## The tier a --play night of `id` (one play_id() starts) is played at: its def's tier. The god's keys of that tier and below are drafted
## (GodTree.keys_for) and the Might gauge is that tier's, as the gates' bots play it (behaviour_check --god=<type>:<tier>, pre-flight S19).
static func play_tier(id: String) -> int:
	return MissionBook.get_mission(id).tier


## The tier of powers and gauge a --play night of `id` gives its god: the mission's (play_tier()), or with `--all-powers` the top one, so a play test has
## the god's whole path (ten abilities, at level 1) and the gauge to pay for it. Play tests only: the missions are balanced for their own tier.
static func play_power_tier(id: String, args: PackedStringArray) -> int:
	return GodTree.TIERS if "--all-powers" in args else play_tier(id)


## The Might tier a --play night plays (0 = leave the default): the mission's tier for a --play run, nothing in a campaign or Endless night.
static func play_might_tier(play_id: String, play_type: String, in_campaign: bool, in_endless: bool) -> int:
	if play_type == "" or in_campaign or in_endless:
		return 0
	return play_tier(play_id)


## The muster a `--play=crusade` night's flags ask for (play tests only), or null when none is given (the dev muster, CrusadeDirector.DEV_TOWN's, plays as it stands).
## `--crusade-level=N` musters Halcyon at that level (its tools); `--commander=<marshal|zealot|siege|hunter>` leads it, `--veterans=N --named=K` brings veterans (K of them
## named), as the bench's flags do; `--muster=capital` (Crusade War 4) is the Capital's battle with the bench's Capital host: all its people believe. A static so a suite can prove it.
static func play_muster(args: PackedStringArray) -> CrusadeMuster:
	var level := maxi(int(Battlefield.arg_value(args, "--crusade-level")), 1)
	var commander := WarCommander.valid(String(Battlefield.arg_value(args, "--commander")))
	var vets := maxi(int(Battlefield.arg_value(args, "--veterans")), 0)
	var capital := Battlefield.arg_value(args, "--muster") == "capital"
	if not capital and level <= 1 and vets <= 0 and commander == WarCommander.MARSHAL:
		return null
	var named: Array = []
	for i in mini(int(Battlefield.arg_value(args, "--named")), 5):
		named.append({"id": i, "kills": [2, 14, 5, 13, 4][i], "battles": [1, 3, 4, 1, 3][i]})
	var town := "capital" if capital else CrusadeDirector.DEV_TOWN
	return CrusadeMuster.make(town, Conquest.population(town) if capital else CrusadeDirector.DEV_BELIEVERS, vets, level, -1, named, commander)


## The god type a --play night draws its wishes for (ruling P7): the type played, nothing in a campaign or Endless night ("" = unknown, skips nothing).
static func play_wish_god(play_type: String, in_campaign: bool, in_endless: bool) -> String:
	return "" if in_campaign or in_endless else play_type


func _ready() -> void:
	UiScale.install(get_tree())
	RenderingServer.set_default_clear_color(CLEAR)
	var args := OS.get_cmdline_user_args()
	var preview := DescendPreview.wanted(args)  # --transition-preview[=night|day] / --capture-descend: on the --show test files
	dev = "--dev" in args
	if "--capture" in args and Battlefield.arg_value(args, "--trial-layout") != "":
		TrialDirector.forced_layout = int(Battlefield.arg_value(args, "--trial-layout"))  # capture-only: the Trial's photographs on one layout
	GodChamber.transitions = not ("--flow-test" in args or "--capture" in args or DisplayServer.get_name() == "headless")
	ChamberLife.moving = GodChamber.transitions  # the room's life and sound (step 7) are off where its zoom is
	ChamberSound.enabled = GodChamber.transitions
	GodNight.draft = "--god-draft" in args  # the old Endless Night draft, hidden (Ruling R10)
	var branch := "show" if preview else file_branch(args)
	if branch == "flow":
		save_path = FLOW_TEST_SAVE
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
		settings_path = FLOW_TEST_SETTINGS
		DirAccess.remove_absolute(ProjectSettings.globalize_path(settings_path))
		god_base = FLOW_TEST_GOD
		_remove_gods()
	elif branch == "play":
		var play := play_files(args)  # --play=<board id>: a fresh test save, so nothing of the player's is read or written
		save_path = String(play.save)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
		god_base = String(play.god)
		_remove_gods()
		# The player's settings are read once into the play file; writes then go there, never to kak_settings.cfg.
		seed_play_settings()
		settings_path = PLAY_SETTINGS  # on a failed copy too: the player's file is still never written
	elif branch == "tips":
		save_path = TIPS_SAVE  # a fresh save, settings and gods of its own (F22): the player's files are neither read nor written
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
		settings_path = TIPS_SETTINGS
		DirAccess.remove_absolute(ProjectSettings.globalize_path(settings_path))
		god_base = TIPS_GOD
		_remove_gods()
	elif branch == "show":
		settings_path = SHOW_SETTINGS
		DirAccess.remove_absolute(ProjectSettings.globalize_path(settings_path))
		god_base = SHOW_GOD
		_remove_gods()
	if preview:
		save_path = SHOW_SAVE  # a fresh save of its own: the player's kak_save.cfg is not read
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	settings = Settings.new().load_from(settings_path)
	settings.apply()
	save = SaveFile.new().load_from(save_path)
	mission_id = save.last_mission
	loadout = starting_loadout(save, mission_id)
	# For the photographs (v0.08): --mission=<id> puts that mission on the board, Prepare or a paused run, with its
	# default loadout when nothing was drafted for it.
	var wanted := Battlefield.arg_value(args, "--mission")
	if wanted != "":
		# A composite id (v0.12, `tax_collector@capital`) is kept as given; get_mission() only validates it.
		mission_id = wanted if MissionBook.split_city(wanted)[1] != &"" else MissionBook.get_mission(wanted).id
		loadout = save.loadout_for(mission_id)
		if loadout.is_empty():
			loadout = MissionBook.get_mission(mission_id).default_loadout
	_fader = Fader.new()
	_fader.name = "Fader"
	add_child(_fader)
	_transition = DescendTransition.new()
	add_child(_transition)
	_make_tips(args)
	MissionPrewarm.disabled = "--no-mission-prewarm" in args  # to measure descend_build_ms without it
	if preview:
		add_child(DescendPreview.from_args(args, self))  # plays the transition into real nights (descend transition, Task 1)
		return
	var show := Battlefield.arg_value(args, "--show")
	var shots_done := false  # --shots photographed the --play night itself (_capture_shots)
	# The screen opens on the player's own save, read above; what it writes goes elsewhere (v0.10 M5 final review).
	save_path = save_path_for(show, save_path)
	match show:
		"board":
			# A fresh god's board (v0.11 M1): Whisper open, the rest locked, nothing cleared -- not the player's carried-over
			# save, which may have opened Omen. The player's own save is not written (SHOW_SAVE).
			save.descend = DescendState.new()
			go_to(Screen.BOARD)
		"prepare":
			go_to(Screen.PREPARE)
			var hover := Battlefield.arg_value(args, "--hover")
			if hover != "" and _screen_node is PrepareScreen:
				(_screen_node as PrepareScreen).preview(hover)
		"results":
			result = SAMPLE_RESULT.duplicate(true)
			go_to(Screen.RESULTS)
		"results-night":
			result = SAMPLE_NIGHT_RESULT.duplicate(true)
			go_to(Screen.RESULTS)
		"results-feast":
			result = SAMPLE_FEAST_RESULT.duplicate(true)
			go_to(Screen.RESULTS)
		"results-warning":
			result = SAMPLE_WARNING_RESULT.duplicate(true)
			go_to(Screen.RESULTS)
		"interlude":
			# The Warning's sample result as the night's first act, then the Long Night's two Act II cards (v0.09).
			result = SAMPLE_WARNING_RESULT.duplicate(true)
			result["mission"] = "omen"
			var ln := MissionBook.long_night()
			screen = Screen.INTERLUDE
			_show_interlude([ln.act("festival"), ln.act("procession")], NightState.new())
		"pause":
			go_to(Screen.MISSION)
			_open_pause()
		"duty-guard", "duty-beat", "duty-corpse", "duty-cordon", "duty-sweep", "duty-gate", "duty-escort":
			# A plain board night in Aldermere with one soldier duty staged by _stage_duty(); the show's own save (SHOW_SAVE).
			mission_id = MissionBook.WARNING
			loadout = MissionBook.warning().default_loadout
			go_to(Screen.MISSION)
		"play", "suspicion-uneasy", "suspicion-known", "suspicion-thought":  # a running night with its intro skipped, for a photograph (with --dev-zoom=Z the camera rests at Z)
			go_to(Screen.MISSION)
		"legend", "legend-2":  # the legend of marks open over a running night (page 1, or page 2 for legend-2): a photograph of its frame in any window
			go_to(Screen.MISSION)
		"options":  # v0.11.2: the title with the Options panel open
			go_to(Screen.TITLE)
			(_screen_node as TitleScreen)._open_options()
		"pause-options":
			go_to(Screen.MISSION)
			_open_pause()
			_pause._open_options()
		"campaign":
			if save.campaign == null:
				save.campaign = CampaignState.new()
			go_to(Screen.CAMPAIGN)
		"campaign-choice":
			# Night 2's three cards (v0.10), for the photograph; the player's save is not written (SHOW_SAVE).
			save.campaign = CampaignState.new()
			save.campaign.night = 1
			save.campaign.dp = 8
			go_to(Screen.CAMPAIGN)
		"ending":
			save.campaign = CampaignState.new()
			save.campaign.ending = CampaignDef.FALSE_LANTERN
			go_to(Screen.ENDING)
		"miras", "cael":
			# Mira's House as its intro lands (v0.10 M2), for the photograph of its HUD: the Gaze bar and the marks over the
			# grieving (unpaused: the pause menu would cover them). cael (v0.10 M5) is the same, with Venn's banner and
			# Cael's line under it.
			mission_id = MissionBook.MIRAS_HOUSE
			loadout = MissionBook.miras_house().default_loadout
			go_to(Screen.MISSION)
		"lanterns":
			# Broken Lanterns as its intro lands (v0.10 M3), for the photograph of the shrines, their marks, the Gaze bar and
			# the objectives (unpaused, as Mira's House's).
			mission_id = MissionBook.BROKEN_LANTERNS
			loadout = MissionBook.broken_lanterns().default_loadout
			go_to(Screen.MISSION)
		"flame", "flame-beams":
			# The Vigil Flame as its intro lands (v0.10 M4), for the photograph of the Vigil, its marks and the objectives;
			# flame-beams lights the Searchlight's two beams at once (VigilFlameDirector.bench_beams()) for the cones,
			# the pools of light and the dim (unpaused, as Mira's House's). Both wait two seconds, not one: the intro's
			# camera has landed and the director is ticking, so the marks sit on the Vigil.
			mission_id = MissionBook.VIGIL_FLAME
			loadout = MissionBook.vigil_flame().default_loadout
			go_to(Screen.MISSION)
		"tour":
			# Mira's House on its tour (v0.10 M6), for the photograph of a stop's caption among its tags.
			mission_id = MissionBook.MIRAS_HOUSE
			loadout = MissionBook.miras_house().default_loadout
			go_to(Screen.MISSION)
		"tiers":
			# The tier board near its top (v0.11 M1-M6): three of every tier cleared, for the photograph (SHOW_SAVE).
			# It opens on Whisper's tab, its five cards with the ticks and the best lines; --mission=vigil_flame opens Wrath's instead, --mission=procession Reckoning's, --mission=last_judgement Ascendance's.
			save.descend = DescendState.new()
			save.descend.cleared = PackedStringArray(["warning", "tax_collector", "first_prayers", "miras_house", "broken_lanterns", "bell_ringers",
				"vigil_flame", "festival", "crowns_bread", "procession", "bishop", "armoury", "last_judgement", "lantern_eye", "exodus"])
			save.descend.fastest = {"warning": 192.0}
			save.descend.most_wishes = {"warning": 2}
			save.descend.believers = 64
			save.descend.night = 5
			save.descend.refresh_open()
			if wanted == "":
				mission_id = MissionBook.WARNING
			go_to(Screen.BOARD)
		"upgrades":
			# The Upgrades with a purse (v0.11 M1), one +1 DP and one power bought, for the photograph (SHOW_SAVE).
			save.descend = DescendState.new()
			save.descend.believers = 165
			save.descend.dp_bought = 1
			go_to(Screen.UPGRADES)
			# One power bought on the screen itself (45 believers), so its cell reads "Unlocked" in the photograph.
			(_screen_node as UpgradesScreen).buy("pestilence")
		"results-descend":
			result = SAMPLE_DESCEND_RESULT.duplicate(true)
			go_to(Screen.RESULTS)
		"ascend":
			# The board's Warning with its main objective done (v0.11 M1), for the photograph of THE NIGHT IS YOURS, the ASCEND
			# plate, the wishes' rows and their tags.
			mission_id = MissionBook.WARNING
			loadout = MissionBook.warning().default_loadout
			go_to(Screen.MISSION)
		"warning", "tax_collector", "spoiled_harvest", "lost_lamb", "first_prayers", "bell_ringers", "market_panic", "informer", "three_omens", "feud", "mask", "usurper", "trial", "crowns_bread", "prisoner", "heretic_hunt", "bishop", "armoury", "sermon", "relic_run", "lantern_eye", "exodus", "heart_of_faith":
			# A new Tier 1-5 mission's board night (v0.11 M2-M6), for the photograph of its tags, its how-to-win line and its wishes.
			mission_id = show
			loadout = MissionBook.get_mission(show).default_loadout
			go_to(Screen.MISSION)
		"heretic_hunt-sweep":
			# The Heretic Hunt with its first standard up (v0.11 M4, Decision 79): the swept district's outline among the tags.
			mission_id = MissionBook.HERETIC_HUNT
			loadout = MissionBook.heretic_hunt().default_loadout
			go_to(Screen.MISSION)
		"lantern_eye-hunt", "heart_of_faith-odran":
			# The Lantern's Eye with its first mirror up and a beam drawn, The Heart of Faith with its litter walking (v0.11 M6).
			mission_id = show.get_slice("-", 0)
			loadout = MissionBook.get_mission(mission_id).default_loadout
			go_to(Screen.MISSION)
		"slots", "god-select", "hub", "hub-capped", "world", "tree", "faith", "faith-dial", "cards-fan", "cards-fan-raised", "cards-fan-flipped", "cards-fan-five", "cards-fan-hunt", "results-endless", "prepare-endless", "pause-endless", "remembrance":
			# Endless Night's screens (god P1), for the photographs: a fixture god on the dev fill, in the show's own slot files.
			_show_endless(show)
		"hub-hunt", "hub-sealed", "prepare-hunt", "prepare-sealed", "results-hunt-won", "results-hunt-lost", "pause-hunt":
			# The Lantern's states (god P2, Ruling P2-15, pre-flight G2): the same fixture god, the Hunt and the seal on show.
			_show_endless(show)
		"hub-awaken", "hub-unwritten", "hub-gifts", "prepare-rite", "prepare-gifts", "results-rite-won", "results-rite-lost", "pause-rite", "cube-plan", "cube-fight":
			# The Awaken rite's screens (god P3, Task 8): the hub's fifth button, the dim one, the gifts line, the rite's Prepare and results.
			_show_endless(show)
		"world-crusade", "world-crusade-warned", "prepare-crusade", "results-crusade-won", "results-crusade-lost", "hub-crusade", "crusade-ready", \
		"world-crusade-lv2", "world-crusade-lv6", "prepare-crusade-lv3", "results-crusade-won-marks", "results-crusade-lost-lv4", "hub-crusade-lv6", \
		"world-crusade-zealot", "prepare-crusade-hunter", "results-crusade-named", "prepare-crusade-named":
			# The crusade on the World Map, the hub, Prepare and results (Crusade War, Task 10): Aldermere at 90%, the crusade at its gates
			# (-warned: two nights out), on the fixture god in the show's own slot files.
			_show_endless(show)
		"bar-hidden", "bar-open":
			# The Might gauge's ability bar in a Tier 5 god's night, hidden (the strip) and open.
			_show_endless(show)
		"prepare-hunt-1", "prepare-hunt-2", "prepare-hunt-3", "prepare-hunt-4", "prepare-hunt-5", \
		"hide_faithful-start", "hide_faithful-trail", "hide_faithful-broken", "hide_faithful-march", "silence_witness-start", "silence_witness-relay", \
		"expel_inquisitor-start", "expel_inquisitor-captain", \
		"break_hunt-start", "break_hunt-taken", "face_halcyon-start", "face_halcyon-pyre":
			# The Lantern Hunts' Prepare screens and nights (god P5, Task 14): the fixture god at the Hunt's tier, on the dev fill.
			_show_endless(show)
		"board-dev-hunts":
			# The DEV tab with its second row, the Hunts' cards (god P5, Task 14): opens on the third, Expel the Inquisitor.
			dev = true
			mission_id = MissionBook.EXPEL_INQUISITOR
			go_to(Screen.BOARD)
		"tiers-all":
			# The board complete (v0.11 M6): every board mission cleared, the header's "All 25 cleared", for the photograph (SHOW_SAVE).
			save.descend = DescendState.new()
			save.descend.cleared = TierBook.all()
			save.descend.believers = 990
			save.descend.night = 41
			save.descend.refresh_open()
			mission_id = MissionBook.LAST_JUDGEMENT
			go_to(Screen.BOARD)
		_:
			if Battlefield.arg_value(args, "--play") != "":
				_play_begin(args)  # --play=<board id>: straight into that board night (Tier 1 rework G7)
			elif branch == "tips":
				go_to(Screen.SLOTS)  # --tips-test: the empty slot screen, where a new player's first card shows
			else:
				go_to(Screen.TITLE)
	if show in ["legend", "legend-2"] and is_instance_valid(_mission):
		await _until(func() -> bool: return _mission.started(), 10.0)
		_mission.skip_intro()
		await get_tree().create_timer(1.0).timeout
		_mission.open_legend()
		if show == "legend-2" and is_instance_valid(_mission._legend):
			_mission._legend.open_next()
	if show == "play" and is_instance_valid(_mission):
		await _until(func() -> bool: return _mission.started(), 10.0)
		_mission.skip_intro()
		_mission.apply_dev_zoom()
	if show in ["suspicion-uneasy", "suspicion-known", "suspicion-thought"] and is_instance_valid(_mission):
		# Town Suspicion's gauge (Task 6): two Smites seen by the town (uneasy), or an unnatural power seen (known). The signs are fed to the
		# crowd's Suspicion as its witnesses would; nothing is cast. Photograph it on the Warning: --mission=warning.
		await _until(func() -> bool: return _mission.started(), 60.0)
		_mission.skip_intro()
		for _frame in 1200:  # the opening banners cover the middle of the screen: wait them out, then stage
			if not is_instance_valid(_mission._hud) or _mission._hud.banners().is_empty():
				break
			await get_tree().process_frame
		var town_doubt := _mission._crowd.suspicion
		if show == "suspicion-thought":  # one witnessed Smite sign over the first citizen in the open and the middle of the view: his tag is up for the photograph
			for witness in _mission._crowd.citizens:
				if witness.is_alive() and not witness.inside and witness.tag_drawn() and _show_in_middle(witness):
					_mission._crowd._sign([witness.ground_pos + Vector2(2.0, 0.0)] as Array[Vector2], 8.0, &"lightning")
					_mission._crowd._thought_left = 30.0  # the photograph is taken seconds later: keep his tag up for it
					break
		elif show == "suspicion-known":
			town_doubt.sign(Suspicion.UNNATURAL)
		else:
			town_doubt.sign(&"lightning")
			town_doubt.sign(&"lightning")
		for _frame in 1200:  # and the banner the sign raised
			if not is_instance_valid(_mission._hud) or _mission._hud.banners().is_empty():
				break
			await get_tree().process_frame
	var real := Battlefield.arg_value(args, "--capture-descend-real")
	if real == "":
		real = Battlefield.arg_value(args, "--descend-real")
	if real != "" and show == "prepare-endless":
		await _descend_real(real, Battlefield.arg_value(args, "--capture-descend-real") != "")
		_remove_gods()
		await _quit_cleanly()
		return
	if "--capture" in args:
		# A second for anything behind the screen to settle, then one frame to disk. This is how each screen
		# task shows its work: SCENE=res://scenes/game.tscn bash tools/capture.sh --show=prepare --capture
		# A mission underneath (the pause photograph) only builds its town once its shader prewarm is done,
		# which takes longer than that second -- the first pause capture showed the menu over bare grass.
		if is_instance_valid(_mission) and not _mission.started():
			await _mission.prewarmed
		if (show in ["miras", "cael", "lanterns", "flame", "flame-beams"] or show in HUNT_SHOWS or show in TIER1_SHOWS or show in TIER2_SHOWS or show in TIER3_SHOWS or show in TIER4_SHOWS or show in TIER5_SHOWS or show in BAR_SHOWS) and is_instance_valid(_mission):
			# Their photographs are of play (v0.10 M6): the tour is skipped, as a player would.
			await _until(func() -> bool: return _mission.started(), 10.0)
			_mission.skip_intro()
			if show == "trial" and _mission.rules().director is TrialDirector and Battlefield.arg_value(args, "--trial-stage") != "":
				(_mission.rules().director as TrialDirector).dev_stage(Battlefield.arg_value(args, "--trial-stage"))
			if show == "heretic_hunt-sweep" and _mission.rules().director is HuntDirector:
				(_mission.rules().director as HuntDirector)._raise(0)
			if show == "lantern_eye-hunt" and _mission.rules().director is LanternEyeDirector:
				var eye := _mission.rules().director as LanternEyeDirector
				eye._raise(0)
				eye._on_cast(0, "smite", eye.outer_face(0))
			if show == "heart_of_faith-odran" and _mission.rules().director is HeartOfFaithDirector:
				var heart := _mission.rules().director as HeartOfFaithDirector
				heart._open(0)
				heart._raze(heart.targets[0])
				heart._open(1)
				heart._raze(heart.targets[1])
				heart._odran_comes()
		if (show in ["miras", "lanterns", "flame", "flame-beams"] or show in HUNT_SHOWS or show in TIER1_SHOWS or show in TIER2_SHOWS or show in TIER3_SHOWS or show in TIER4_SHOWS or show in TIER5_SHOWS or show in BAR_SHOWS) and is_instance_valid(_mission) \
				and is_instance_valid(_mission._hud):
			# The opening banners cover the middle of the screen for their first seconds (v0.10 M6): wait them out, so the
			# tags are photographed clear. (Bounded in frames, so a HUD that never empties still gets its photograph.)
			for _frame in 1200:
				if _mission._hud.banners().is_empty():
					break
				await get_tree().process_frame
		if show == "" and Battlefield.arg_value(args, "--play") != "" and is_instance_valid(_mission):
			# A --play night photographed (the Crusade War HUD review, 2026-12-15): the tour skipped, then --hud-wait=<seconds> of play before the shot
			# (the opening banners are waited out first when --hud-wait is 0), written as screen_<--capture-as>.png.
			await _until(func() -> bool: return _mission.started(), 20.0)
			_mission.skip_intro()
			if Battlefield.arg_value(args, "--shots") != "":
				shots_done = true
				await _capture_shots(Battlefield.arg_value(args, "--shots"))
			else:
				await _pass(float(Battlefield.arg_value(args, "--hud-wait")) if Battlefield.arg_value(args, "--hud-wait") != "" else 3.0)
			if "--bar-open" in args:
				_mission._hud.bar.open = true  # the photograph shows the god's whole ability bar (--all-powers)
		if show in HUNT_SHOWS and is_instance_valid(_mission):
			await _stage_hunt(show)
		if show in DUTY_SHOWS and is_instance_valid(_mission):
			await _stage_duty(show)
		if show in BAR_SHOWS and is_instance_valid(_mission):
			_stage_bar(show)
		if show in CUBE_SHOWS and is_instance_valid(_mission):
			await _stage_cube(show)
		if show == "ascend" and is_instance_valid(_mission):
			await _until(func() -> bool: return _mission.started(), 10.0)
			_mission.skip_intro()
			for w: WarningDirector in (_mission.rules().director as StarfallDirector).stars:
				w.warning_dead = true
			await _until(func() -> bool: return _mission.rules().main_done, 3.0)
		if show == "flame-beams" and is_instance_valid(_mission) and _mission.rules() != null \
				and _mission.rules().director is VigilFlameDirector:
			(_mission.rules().director as VigilFlameDirector).bench_beams()
		if show == "cael" and is_instance_valid(_mission) and is_instance_valid(_mission._hud):
			# Cael's line under its event's banner (v0.10 M5), for the photograph of the subtitle. The HUD shows one
			# banner at a time and the mission's own come first (its name, then its goal): wait them out, or the
			# event's would queue behind them and the line would be photographed under the wrong banner. (Bounded in
			# frames, so a HUD that never empties still gets its photograph.)
			for _frame in 1200:
				if _mission._hud.banners().is_empty():
					break
				await get_tree().process_frame
			_mission._hud.push_banner("THE INQUISITOR SEARCHES")
			_mission._hud.push_subtitle(CampaignText.cael_line(MissionBook.MIRAS_HOUSE, "venn"))
		if show == "tree" and _screen_node is SkillTreeScreen:
			# Photographs of the Skill Tree's states: --tree-centre=<column> --tree-select=<tier>:<i> --tree-buy (click the gold button).
			var tree := _screen_node as SkillTreeScreen
			var centre_arg := Battlefield.arg_value(args, "--tree-centre")
			if centre_arg != "":
				tree.centre(int(centre_arg))
			var pick := Battlefield.arg_value(args, "--tree-select")
			if pick != "":
				tree.select(tree.centred, int(pick.get_slice(":", 0)), int(pick.get_slice(":", 1)))
			if "--tree-buy" in args:
				tree.click(SkillTreeScreen.BUY_RECT.get_center())
		if is_instance_valid(_mission) and is_instance_valid(_mission._hud) and _mission.started():
			# Capture-only switches for the HUD's photographs (UI resolution Task 5): TAB open, a banner and Cael's line, a zoom readout, a cast for
			# the slot's cooldown, and the legend's pages. No effect on play.
			var hud := _mission._hud
			if "--hud-details" in args:
				hud.toggle_details()
			if Battlefield.arg_value(args, "--hud-banner") != "":
				hud.push_banner(Battlefield.arg_value(args, "--hud-banner"))
			if Battlefield.arg_value(args, "--hud-subtitle") != "":
				hud.push_subtitle(Battlefield.arg_value(args, "--hud-subtitle"))
			if "--hud-zoom" in args:
				_mission._zoom_readout.show_zoom(0.75)
			if Battlefield.arg_value(args, "--hud-threat") != "" and is_instance_valid(_mission._alert):
				# The loss warning's photographs: a made-up Herald 12 s out -- `card` photographs the slam, `edge` the pulse after it.
				_mission._alert.dev_threat = NightThreat.make(&"dev", "THE HERALD REACHES THE TEMPLE", "STOP HIM", 12.5)
			if Battlefield.arg_value(args, "--hud-cast") != "":
				_mission.rules().cast(int(Battlefield.arg_value(args, "--hud-cast")), Vector2.ZERO)
			if "--info" in args:
				_mission.open_info()  # the Mission Info Panel over the night (captures/info_<show>.png)
				if Battlefield.arg_value(args, "--info-page") == "2" and is_instance_valid(_mission._info):
					_mission._info.turn(1)  # cards 5-6
			if Battlefield.arg_value(args, "--hud-legend") != "":
				_mission.open_legend()
				if Battlefield.arg_value(args, "--hud-legend") == "2":
					_mission._legend.open_next()
		var wait := 1.0
		if Battlefield.arg_value(args, "--hud-threat") == "card":
			wait = 0.5
		elif Battlefield.arg_value(args, "--hud-threat") == "edge":
			wait = ThreatAlert.CARD_SECONDS + 1.0
		if show.begins_with("flame"):
			wait = 2.0
		elif show == "tour":
			# v0.11.1: the tour waits for the opening banners; then held at the second stop.
			for _frame in 1200:
				if not is_instance_valid(_mission) or _mission._hud.banners().is_empty():
					break
				await get_tree().process_frame
			wait = IntroTour.MOVE_SECONDS * 2.0 + IntroTour.HOLD_SECONDS + 0.4
		await get_tree().create_timer(wait).timeout
		if show == "tree" and _screen_node is SkillTreeScreen and Battlefield.arg_value(args, "--tree-hover") != "":
			(_screen_node as SkillTreeScreen).hover_for_photo(Battlefield.arg_value(args, "--tree-hover"))  # after the window's own mouse motion
			await get_tree().process_frame
		if show == "upgrades" and _screen_node is UpgradesScreen and Battlefield.arg_value(args, "--hover") != "":
			(_screen_node as UpgradesScreen).preview(Battlefield.arg_value(args, "--hover"))  # after the window's own mouse motion
			await get_tree().process_frame
		if show.begins_with("hub") and _screen_node is GodChamber and Battlefield.arg_value(args, "--chamber-hover") != "":
			(_screen_node as GodChamber).hold_hover(Battlefield.arg_value(args, "--chamber-hover"))
			await get_tree().process_frame
		var shot_as := Battlefield.arg_value(args, "--capture-as")
		if not shots_done:
			await _capture(("info_%s.png" if "--info" in args else "screen_%s.png") % (shot_as if shot_as != "" else (show if show != "" else "start")))
		if show.begins_with("hub") and _screen_node is GodChamber and Battlefield.arg_value(args, "--chamber-strip") != "":
			await _capture_chamber_strip(int(Battlefield.arg_value(args, "--chamber-strip")))
		if show.begins_with("hub") and _screen_node is GodChamber and Battlefield.arg_value(args, "--chamber-transitions") != "":
			await _capture_chamber_transitions(int(Battlefield.arg_value(args, "--chamber-transitions")))
		if god_base == SHOW_GOD:
			_remove_gods()
		await _quit_cleanly()
	elif "--flow-test" in args:
		await _flow_test()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
		_remove_gods()
		await _quit_cleanly()


## The tutorial's spotlight (null where Tips is not allowed): the guided night's offer is asked on it.
var _tip_overlay: TipOverlay = null
## The guided night's offer is up (Descend was pressed once; its answer opens the World Map).
var _offer_up := false

## The Chamber's offer of the guided first night (tutorial spec 7).
const GUIDED_ASK := "A guided first night?"
const GUIDED_TEXT := "One easy night on The Warning that shows you every part of the screen."
const GUIDED_YES := "Yes"
const GUIDED_NO := "Skip"


## The tutorial's two nodes, only where Tips.allowed (a window on the player's files or the tips test's own: never a scripted run). They are
## Game's children, never a Mission's, so they outlive every screen and night.
func _make_tips(args: PackedStringArray, headless := DisplayServer.get_name() == "headless") -> void:
	if not Tips.allowed(args, headless):
		return
	_add_tips()


## The overlay and the runner, as Game's children (FLOW's guided night builds them itself, tips being off in every other scripted run).
func _add_tips() -> void:
	var overlay := TipOverlay.new()
	overlay.name = "TipOverlay"
	_tip_overlay = overlay
	add_child(overlay)
	var tips := Tips.new()
	tips.name = "Tips"
	add_child(tips)
	tips.setup(settings, settings_path, overlay)
	Tips.global_block = _tips_blocked
	Tips.game_paused = func() -> bool: return is_instance_valid(_pause)
	Tips.set_god(god, Callable(self, "_write_god"))


## No card while the guided night's question is up, the pause menu is up, the fader is not clear, a page fades or the descend transition plays.
func _tips_blocked() -> bool:
	return (_offer_up and _tip_overlay != null and _tip_overlay.choice_up()) or is_instance_valid(_pause) or (is_instance_valid(_fader) and not _fader.is_clear()) \
		or (is_instance_valid(_page_fade) and _page_fade.busy()) or (is_instance_valid(_transition) and _transition.busy())


## Put up a screen, taking down whatever was there.
func go_to(to: int) -> void:
	_close_pause()
	_drop_page_fade()
	_page_station = ""
	if to != Screen.MISSION:
		_remembering = ""
	var from := screen
	screen = to
	# Leaving the campaign (v0.10 M5), whichever way -- its Title, or its ending: the board's own mission and loadout come
	# back, so Missions opens on the last board pick rather than the campaign's last night.
	# The same for Endless Night (god P1): its nights drew their own missions, and the god is put down.
	if (to == Screen.TITLE or to == Screen.BOARD) and (_in_campaign or _in_endless):
		mission_id = save.last_mission
		loadout = starting_loadout(save, mission_id)
	if to == Screen.TITLE or to == Screen.BOARD:
		_in_campaign = false
		_in_endless = false
		god = null
		_play_id = ""  # a --play run ends at the title or the board (G7)
		_play_type = ""
	elif to == Screen.CAMPAIGN:
		_in_campaign = true
	elif to in [Screen.SLOTS, Screen.GOD_SELECT, Screen.HUB, Screen.TREE, Screen.FAITH, Screen.WORLD]:
		_in_endless = true
		if to == Screen.SLOTS:
			god = null  # the slot select puts the god down; Continue or the god select picks one up
	# A hit dips Engine.time_scale and the battlefield's Impact restores it from its own _process. A mission
	# freed mid-dip never restores it, and the whole game would stay in slow motion from then on.
	Engine.time_scale = 1.0
	if is_instance_valid(_screen_node):
		_screen_node.queue_free()
		_screen_node = null
	# Between the acts of a night (v0.09) the interlude and its Prepare keep the mission too: BEGIN carries it on.
	var keep := to == Screen.RESULTS or to == Screen.INTERLUDE or (to == Screen.PREPARE and _between_acts)
	if to != Screen.INTERLUDE and to != Screen.PREPARE:
		_between_acts = false
	if not keep and is_instance_valid(_mission):
		_mission.queue_free()
		_mission = null
	match to:
		Screen.TITLE:
			var title := TitleScreen.new()
			title.name = "Title"
			add_child(title)
			title.setup(save.best_score, save.best_rank, settings, settings_path, _tips_reset())
			title.action.connect(_on_title_action)
			_screen_node = title
		Screen.BOARD:
			var board := MissionBoard.new()
			board.name = "Board"
			board.dev = dev
			board.god_type = ""  # the Board screen has no god (go_to() put it down above), and a night begun from it has none: card and night are both unknown (P7, SP-11)
			add_child(board)
			board.setup(save, mission_id)
			board.action.connect(_on_board_action.bind(board))
			_screen_node = board
		Screen.PREPARE:
			var prep := PrepareScreen.new()
			prep.name = "Prepare"
			add_child(prep)
			if _between_acts and is_instance_valid(_mission):
				# The re-draft for the next act (v0.09): the one the choice card picked, or the only one that follows.
				var next: Array = _mission.next_choices()
				var act: ActDef = next[0]
				for a: ActDef in next:
					if a.id == _next_path:
						act = a
				# The levels chosen so far show again, and can be changed, in a board night (god P1, pre-flight G1). An Endless Night
				# draft is the god's: its abilities at its levels, no picker.
				prep.level_picker = not _in_campaign and not _in_endless
				prep.levels = between_acts_levels(_in_campaign, levels)
				if _in_endless:
					prep.god = god
				prep.setup(act, loadout, save.difficulty, locked_for(save, _in_campaign))
				prep.confirm_label = "BEGIN"
			elif _in_endless and god != null:
				# Endless Night's night (god P1, spec §9.1): the drawn mission as this god plays it, drafting from what it has learned.
				prep.god = god
				prep.look = GodNight.look_for(god, mission_id)
				prep.setup(GodNight.def_for(god, mission_id, night_town, night_tier), loadout, save.difficulty)
			elif _in_campaign and save.campaign != null:
				prep.setup(save.campaign.mission(mission_id), loadout, save.difficulty)
			else:
				# The board is a test mode (god P1): TierBook's slots and Might with no upgrades, every power open, and the level
				# picker, which starts from the levels chosen before (Change powers, Again).
				prep.level_picker = true
				prep.levels = levels
				prep.setup(board_def(mission_id), loadout, save.difficulty, board_locked_for(save, mission_id))
			prep.action.connect(_on_prepare_action.bind(prep))
			_screen_node = prep
		Screen.MISSION:
			_never_green()
			_mission = _build_mission()
		Screen.RESULTS:
			if is_instance_valid(_mission):
				_mission.set_frozen(true)
			var res := ResultsScreen.new()
			res.name = "Results"
			add_child(res)
			res.setup(result)
			Music.sting(&"music_sting_win" if bool(result.get("won", false)) else &"music_sting_lose")
			res.action.connect(func(what: String) -> void: on_action(_results_action(what)))
			_screen_node = res
		Screen.INTERLUDE:
			# Like the results, over the frozen town (v0.09); the act's sting only when it has just ended, not on the
			# way back from Prepare.
			if is_instance_valid(_mission):
				_mission.set_frozen(true)
				_show_interlude(_mission.next_choices(), _mission.night())
			if from == Screen.MISSION:
				Music.sting(&"music_sting_win" if bool(result.get("won", false)) else &"music_sting_lose")
		Screen.CAMPAIGN:
			var night := CampaignScreen.new()
			night.name = "Campaign"
			add_child(night)
			night.setup(save.campaign, mission_id)
			night.action.connect(_on_campaign_action.bind(night))
			_screen_node = night
		Screen.ENDING:
			var end := EndingScreen.new()
			end.name = "Ending"
			add_child(end)
			end.setup(save.campaign.ending, save.campaign.ending_fragment(), EndingScreen.summary_text(save.campaign))
			end.action.connect(_on_ending_action)
			_screen_node = end
		Screen.UPGRADES:
			var up := UpgradesScreen.new()
			up.name = "Upgrades"
			add_child(up)
			up.setup(save.descend)
			up.action.connect(_on_upgrades_action)
			_screen_node = up
		Screen.SLOTS:
			var slots := SlotScreen.new()
			slots.name = "Slots"
			add_child(slots)
			slots.setup(god_base)
			slots.action.connect(_on_slots_action.bind(slots))
			_screen_node = slots
		Screen.GOD_SELECT:
			var pick := GodSelectScreen.new()
			pick.name = "GodSelect"
			add_child(pick)
			pick.setup()
			pick.action.connect(_on_god_select_action.bind(pick))
			_screen_node = pick
		Screen.HUB:
			var hub := GodChamber.new()
			hub.name = "Hub"
			add_child(hub)
			hub.setup(god, _hub_line, dev, _hub_from)
			_hub_line = ""  # shown once
			_hub_from = ""
			hub.action.connect(_on_hub_action)
			_screen_node = hub
		Screen.TREE:
			var tree := SkillTreeScreen.new()
			tree.name = "Tree"
			add_child(tree)
			tree.setup(god, _tree_state if _tree_state_of == _tree_owner() else {})  # kept for the session, for this god only
			tree.action.connect(_on_tree_action)
			_screen_node = tree
		Screen.FAITH:
			var faith := FaithScreen.new()
			faith.name = "Faith"
			add_child(faith)
			faith.setup(god)
			faith.action.connect(_on_faith_action)
			_screen_node = faith
		Screen.WORLD:
			var world := WorldMap.new()
			world.name = "World"
			add_child(world)
			world.setup(god, dev, settings != null and settings.short_transitions)
			world.action.connect(_on_world_action.bind(world))
			_screen_node = world
		_:
			push_warning("KAK screen %d has nothing to show yet" % to)
	match to:
		Screen.TITLE, Screen.BOARD, Screen.PREPARE, Screen.CAMPAIGN, Screen.ENDING, Screen.UPGRADES, Screen.SLOTS, \
				Screen.HUB, Screen.TREE, Screen.FAITH, Screen.WORLD:
			Music.play(&"theme")
		Screen.GOD_SELECT:
			Music.play(&"paths")  # its own piece; GodSelectScreen names the picked god's school (Music.set_path)
		Screen.RESULTS, Screen.INTERLUDE:
			Music.play(&"")  # the win or lose sting stands alone


## What a screen reports the player pressed.
func on_action(action: String) -> void:
	if action == "pause:resume":
		_close_pause()
		if is_instance_valid(_mission):
			_mission.set_frozen(false)
		return
	var to := next_screen(action)
	if to < 0:
		push_warning("KAK ignored an unknown action: " + action)
		return
	if to == Screen.MISSION:
		if action == "prepare:begin":
			_continue_night()
		else:
			_faded_into_mission(action)
		return
	if _page_fades_out(action):
		return  # the page fades out to its station's colour first; this runs again when it has
	_mission_queued = false
	_hub_from = "tree" if action == "tree:back" else ("faith" if action == "faith:back" else ("descend" if action == "world:back" else ""))
	if action == "prepare:hub" and _page_station == "awaken":
		_hub_from = "awaken"  # step 8: a Prepare the Rite Door opened goes back to the door
	go_to(to)
	var arrive := ChamberPageFade.arrival(action)
	if arrive != "":
		_page_fades_in(arrive)


## God's Chamber step 8: a page brought up by a station's zoom fades in from the colour the zoom ended in. A page with a method
## `chamber_arrival(frame: Dictionary) -> bool` (GodChamber.end_frame()) may play its own opening instead (the World Table's match cut,
## later) by returning true. Only with transitions on (ChamberPageFade.arrival()).
func _page_fades_in(key: String) -> void:
	_page_station = key
	if is_instance_valid(_screen_node) and _screen_node.has_method("chamber_arrival") and _screen_node.call("chamber_arrival", GodChamber.end_frame(key)):
		return
	_page_fade = ChamberPageFade.new()
	_page_fade.name = "PageFade"
	add_child(_page_fade)
	_page_fade.fade_in(key)


## A page's Back (step 8): the page fades out to its station's colour, then the action goes on (the room starts in that colour and pulls
## back). True when the fade was started, or one is already under way (a second Back is dropped). A page with a method
## `chamber_departure(frame: Dictionary, then: Callable) -> bool` may play its own leaving and call `then` itself.
func _page_fades_out(action: String) -> bool:
	if _page_back_through == action:
		_page_back_through = ""
		return false
	var key := ChamberPageFade.departure(action, _page_station)
	if key == "":
		return false
	if is_instance_valid(_page_fade) and _page_fade.phase == ChamberPageFade.Phase.OUT:
		return true
	var then := func() -> void:
		_page_back_through = action
		on_action(action)
	if is_instance_valid(_screen_node) and _screen_node.has_method("chamber_departure") and _screen_node.call("chamber_departure", GodChamber.end_frame(key), then):
		return true
	_drop_page_fade()
	_page_fade = ChamberPageFade.new()
	_page_fade.name = "PageFade"
	add_child(_page_fade)
	_page_fade.fade_out(key, then)
	return true


## Takes the page's cover down (a new screen is going up; the room's own cover takes over from a fade out).
func _drop_page_fade() -> void:
	if is_instance_valid(_page_fade):
		_page_fade.queue_free()
	_page_fade = null


## Into a mission behind the descend transition, or headless behind the fade. Not awaited by the caller: the button that asked for it
## has done its part. `action` is the route that asked (on_action's), which picks the full or the short transition (descend_short()).
func _faded_into_mission(action := "") -> void:
	if _fading:
		# During the fade out it is a second click on the same button: dropped. Once the mission is up it is a new
		# request from the mission now up (Restart) or from a Prepare reached through its pause menu (MANIFEST):
		# kept, and run once this fade has ended (v0.08.2; before, it was lost).
		if _fading_in:
			_mission_queued = true
			_queued_action = action
		return
	if is_instance_valid(_transition) and DescendTransition.active():
		await _descended_into_mission(action)
		return
	_fading = true
	await _fader.fade_out(FADE_OUT)
	Music.set_mood(&"")  # the last mission's chase or rite does not carry over
	Music.play(&"battle")  # rises behind the fade
	Music.sting(&"music_sting_start")  # the night begins
	go_to(Screen.MISSION)
	_fading_in = true
	if is_instance_valid(_mission) and not _mission.started():
		await _mission.prewarmed
	# Two frames for the town to be drawn once before it is shown.
	await get_tree().process_frame
	await get_tree().process_frame
	await _fader.fade_in(FADE_IN)
	_fading_in = false
	_fading = false
	if _mission_queued:
		_mission_queued = false
		_faded_into_mission(_queued_action)


## The descend transition's way into a night (spec "Game wiring"): the heavy art starts loading on other threads at once (MissionPrewarm),
## the vortex pulls the screen (in the god flow, the God's Chamber) up into the cloud sky, the music starts behind it, and the town is built
## under the clouds (descend_build_ms, one frozen cloud frame). The new mission is frozen at once and stays frozen through the shader
## prewarm and the whole dive -- its clock, crowd and intro never run under the clouds; a frozen subtree still draws, so the prewarm's quads
## compile as before -- and its UI is hidden. When it is prewarmed and drawn twice, the clouds may leave: the dive drives the frozen
## mission's camera (Mission.dive_camera()) from far above down to where its intro begins, and only when the dive has ended is the UI shown
## and the mission unfrozen, so the intro then plays exactly as it did behind the fade. A mission that never comes up (freed, refused)
## is not waited for past the transition's own fallback, so the clouds always lift and a later click works. Short transitions: no vortex
## and no dive, the clouds only while loading.
func _descended_into_mission(action := "") -> void:
	_fading = true
	var short := descend_short(action, settings)
	# Not awaited: the vortex's first frame (or, short, the clouds) is put on screen before anything stalls the main thread -- the
	# prewarm's first requests here, the build below (review M4).
	_transition.pull_up(descend_info(), short)
	await get_tree().process_frame
	MissionPrewarm.start()
	while _transition.phase() == DescendTransition.Phase.PULL:
		await get_tree().process_frame
	await get_tree().process_frame  # the clouds drawn at least once: the build's frozen frame is a cloud frame
	Music.set_mood(&"")  # the last mission's chase or rite does not carry over
	Music.play(&"battle")  # rises behind the clouds
	Music.sting(&"music_sting_start")  # the night begins
	var t0 := Time.get_ticks_msec()
	go_to(Screen.MISSION)
	print("descend_build_ms=%d%s" % [Time.get_ticks_msec() - t0, "" if MissionPrewarm.active() else " (no prewarm)"])
	_fading_in = true
	var m := _mission
	_descend_hold(m)
	var waited := 0
	var w0 := Time.get_ticks_msec()
	# Until it has started -- or is gone, or refused its start (it never will: the clouds lift at once, review M2), or the transition's own
	# 20 s fallback has lifted them.
	while is_instance_valid(m) and not m.started() and m.refused == "" and _transition.phase() != DescendTransition.Phase.IDLE:
		MissionPrewarm.collect()
		await get_tree().process_frame
		waited += 1
	if is_instance_valid(m) and m.started():
		print("descend_start_ms=%d (prewarm and start: %d frames, %d ms)" % [_start_ms, waited, Time.get_ticks_msec() - w0])
		_descend_hold(m)  # again: start() has made the crowd (its bed paused now) and the HUD (hidden now)
		if _transition.phase() == DescendTransition.Phase.SKY:
			# Far above, still under the clouds; two frames for the town to be drawn once before they may open. Not once the fallback's own
			# dive has begun (review M1): the cover is already tearing, and the landing below puts the camera where the intro begins.
			m.dive_camera(DescendTransition.DIVE_FROM_ZOOM)
			await get_tree().process_frame
			await get_tree().process_frame
	MissionPrewarm.release()  # the town has what it used (its art caches keep it)
	_transition.set_ready()
	# The driver holds the mission's id, not the mission: a lambda's captured node freed under it errors every frame (_until_restarted).
	var mid := m.get_instance_id() if is_instance_valid(m) else 0
	var driver := func(t: float) -> void:
		var dm := instance_from_id(mid) as Mission
		if dm != null:
			dm.dive_camera(DescendTransition.dive_zoom(t))
	await _transition.dive(driver if is_instance_valid(m) and m.started() else Callable(), short)
	if is_instance_valid(m) and m.started():
		m.dive_camera(DescendTransition.dive_zoom(1.0))  # the landing, whoever dived: the intro's start (the fallback's dive never drives)
	_descend_release(m)
	_fading_in = false
	_fading = false
	if _mission_queued:
		_mission_queued = false
		_faded_into_mission(_queued_action)


## Whether the way into a night by `action` is the short transition (no vortex, no dive; the clouds only while loading, then a 0.2 s fade):
## Restart and Again always are (the user, 2026-12-05: the same night again needs no ceremony); MANIFEST/DESCEND and Remember play the full
## one unless the player's Short transitions option is on, which makes every entry short.
static func descend_short(action: String, s: Settings) -> bool:
	return (s != null and s.short_transitions) or action in SHORT_DESCENTS


## Under the clouds: `m` frozen (Mission.set_frozen: its subtree, its UI's subtree and the crowd's bed) and its UI hidden. Untyped, as is
## _descend_release(): the mission may have been freed under the clouds, and a freed node is refused by a typed parameter.
func _descend_hold(m) -> void:
	if not is_instance_valid(m):
		return
	(m as Mission).set_frozen(true)
	for n: Node in mission_ui_shown(m):
		n.set("visible", false)
		_descend_hud.append(n)


## The landing: the UI hidden by _descend_hold() shown again and the mission running.
func _descend_release(m) -> void:
	for n: Variant in _descend_hud:
		if is_instance_valid(n):
			(n as Node).set("visible", true)
	_descend_hud.clear()
	if is_instance_valid(m):
		(m as Mission).set_frozen(false)


## The visible UI nodes of `m` drawn over its world (the HUD's layer, the FPS meter, the zoom readout, overlays, the memory's banner):
## the CanvasLayers and CanvasItems under the world view's ui node, looking through plain Nodes that hold them (MemoryOverlay). Hidden
## by visibility, never by process mode: set_frozen() already disables that subtree, and the landing must not fight it. [] when not
## hosted (headless): the UI then lives under the battlefield with the world.
static func mission_ui_shown(m: Mission) -> Array:
	var out := []
	if not is_instance_valid(m) or m._bf == null or not is_instance_valid(m._bf):
		return out
	var ui := m._bf.ui_parent()
	if ui == m._bf:
		return out
	var todo: Array[Node] = [ui]
	while not todo.is_empty():
		for n: Node in todo.pop_back().get_children():
			if n is CanvasLayer or n is CanvasItem:
				if n.get("visible"):
					out.append(n)
			else:
				todo.append(n)
	return out


## The cloud screen's title and line for the night about to be built (DescendTransition.pull_up's info): the mission's name, its look
## (Endless Night's roll, a memory's DAY/NIGHT, else the --look the town will read), its tier, and in the god flow the god's name and the
## God's Chamber cut.
func descend_info() -> Dictionary:
	var look := int(Town.look_from_args(OS.get_cmdline_user_args()))
	var title := ""
	var tier := 0
	var god_name := ""
	if _remembering != "":
		title = "Remembrance · " + String(PowerBook.get_power(_remembering).get("name", _remembering))
		look = Town.Look.NIGHT if _memory_night else Town.Look.DAY
	else:
		var def: MissionDef
		if _in_endless and god != null:
			def = GodNight.def_for(god, mission_id, night_town, night_tier)
			look = GodNight.look_for(god, mission_id)
			god_name = god.name
		elif _in_campaign and save.campaign != null:
			def = save.campaign.mission(mission_id)
		else:
			def = board_def(mission_id)
		if def != null:
			title = def.name
			tier = def.tier
	var info := {"title": title, "line": DescendTransition.info_line(look, tier, god_name), "look": look, "chamber": _in_endless}
	if _in_endless and god != null and mission_id != "":
		info["card"] = {"id": mission_id, "tier": night_tier, "dark": HuntBook.has(mission_id) or CrusadeBook.is_crusade(mission_id),
			"god": god.type, "name": title, "type": _card_type(mission_id)}
		(info["card"] as Dictionary).merge(TarotCard.marks(god, mission_id, night_town))
	return info


## The card's type line, as WorldMap.card_text() words it (the vortex card's symbol comes from it).
func _card_type(id: String) -> String:
	if CrusadeBook.is_crusade(id):
		return "Crusade"
	if TutorialNight.is_id(id):
		return "Guided night"
	if HuntBook.has(id):
		return "Lantern Hunt"
	return TierBook.type_of(id)


## Never green (descend transition spec): the battlefield's bare clear colour (CLEAR, a grass green) is not what shows while a night is
## being built and prewarmed with no Fader over it (--play, Remembrance, the --show photographs, the tour): the night sky instead.
## Mission.start() puts its own clear colour back once the town is there to draw over it (no longer Mission._ready(): ~80 green frames).
func _never_green() -> void:
	RenderingServer.set_default_clear_color(DescendTransition.NIGHT_SKY)


## On into the next act of the night, behind the same fade as a fresh mission: the same Mission node continues.
## Prepare and the interlude ignore the player during the fade (v0.09 final review); should the night still be gone by
## its end, the fade only lifts over whatever is up -- before, the act was begun on a freed mission and the black stayed.
func _continue_night() -> void:
	if _fading or not is_instance_valid(_mission):
		return
	_fading = true
	await _fader.fade_out(FADE_OUT)
	if not _between_acts or not is_instance_valid(_mission):
		await _fade_back_in()
		return
	if is_instance_valid(_screen_node):
		_screen_node.queue_free()
		_screen_node = null
	_between_acts = false
	screen = Screen.MISSION
	_mission.next_act(loadout, _next_path)
	_mission.set_frozen(false)
	Music.set_mood(&"")  # the last mission's chase or rite does not carry over
	Music.play(&"battle")
	await get_tree().process_frame
	await get_tree().process_frame
	await _fade_back_in()


## The end of _continue_night()'s fade: like _faded_into_mission()'s, a Restart or MANIFEST pressed while it comes back
## in is kept and run once it has.
func _fade_back_in() -> void:
	_fading_in = true
	await _fader.fade_in(FADE_IN)
	_fading_in = false
	_fading = false
	if _mission_queued:
		_mission_queued = false
		_faded_into_mission(_queued_action)


## The interlude over whatever is behind it, with the acts that may follow and the night so far.
func _show_interlude(choices: Array, night: NightState) -> void:
	_interlude = InterludeScreen.new()
	_interlude.endless = _in_endless  # leaving between acts costs the night: the screen asks first (final review I2)
	if _in_endless and god != null:
		_interlude.notice = god.notice  # and says the Notice rise it will really cause (god P2 fix wave, M2)
	_interlude.name = "Interlude"
	add_child(_interlude)
	_interlude.setup(result, choices, night)
	if _next_path != "" and choices.size() > 1:
		_interlude.choose(_next_path)  # back from Prepare: the act chosen before stays chosen
	_interlude.action.connect(_on_interlude_action)
	_screen_node = _interlude


func _on_interlude_action(what: String) -> void:
	if _fading:
		return  # BEGIN is carrying the night on: the interlude is on its way out
	match what:
		"draft":
			_next_path = _interlude.chosen
			on_action("interlude:draft")
		"missions":
			if _in_endless:
				# Leaving a night between its acts is leaving it after its clock started: a lost night (god P1, Ruling P9).
				_abandon_night()
				on_action("interlude:hub")
			else:
				on_action("interlude:missions")


func _build_mission() -> Mission:
	if _remembering != "":
		return _build_memory()  # before any _in_endless branch: a memory is never the god's night
	var mission: Mission = load(MISSION_SCENE).instantiate()
	mission.autostart = false  # set before add_child(), so its _ready() does not start a mission of its own
	mission.difficulty = save.difficulty
	mission.mission_id = mission_id
	# Outside the campaign every mission is a board night (v0.11 M1): its tier's version, the god's upgrades, and wishes
	# drawn from the nights played -- the same again on a Restart, redrawn once a night is counted.
	mission.board = not _in_campaign
	mission.descend = null  # no upgrades on the board (god P1, ruling C3); the wishes' seed below still counts the nights
	mission.levels = {} if _in_campaign else levels.duplicate()
	mission.wish_seed = Descent.seed_for(save.descend.night, mission_id)
	mission.traits_mode = "draw"  # Tier 3+ board nights only (Mission._trait_defs()); a God Night below sets none, and a campaign night has no Descent
	mission.bell_rang = _in_campaign and save.campaign != null and save.campaign.bell_rang
	var play_tier_now := play_might_tier(_play_id, _play_type, _in_campaign, _in_endless)
	if play_tier_now > 0:
		mission.might_tier = play_power_tier(_play_id, OS.get_cmdline_user_args())  # a --play night plays one god's gauge of the mission's tier, as the gates' bots do (behaviour_check --god)
	mission.wish_god = play_wish_god(_play_type, _in_campaign, _in_endless)  # and draws the wishes that god type proved (P7), as --god does
	if _play_id != "" and CrusadeBook.is_crusade(_play_id):
		# A crusade play test (Crusade War 2 Task 12): its flags' muster (play_muster()). Without any of them the dev muster plays as before.
		var play_args := OS.get_cmdline_user_args()
		if play_muster(play_args) != null:
			mission.night_def = func() -> MissionDef:
				var d := MissionBook.crusade()
				d.muster = play_muster(play_args)
				return d
	if _in_endless and god != null:
		# Endless Night's night (god P1, spec §9.1): the god's version of the drawn mission, its learned levels, wishes seeded by the
		# god and its night (the same after a quit and a return), no restart, and the clock's start is written to the god's file (P9).
		mission.night_def = func() -> MissionDef: return GodNight.def_for(god, mission_id, night_town, night_tier)
		mission.levels = god.learned.duplicate()
		mission.wish_seed = GodNight.wish_seed(god, mission_id)
		mission.look_override = GodNight.look_for(god, mission_id)  # the night's roll: DAY or NIGHT (NightRules)
		mission.hour_override = GodNight.hour_for(god, mission_id)  # and a day's hour (TownHour)
		mission.sky_override = GodNight.sky_for(god, mission_id)  # and the weather (TownSky)
		mission.season_override = GodNight.season_for(god, mission_id)  # and the time of the year (TownSeason)
		mission.mist_seed = GodNight.mist_seed(god, mission_id)
		mission.god_night = true
		mission.traits_mode = "none"  # no Civilization Traits on a God Night
		mission.conquest = not GodNight.is_rite(mission_id) and not GodNight.is_hunt(mission_id) and not CrusadeBook.is_crusade(mission_id)
		mission.carried = Conquest.count_of(god, night_town)
		mission.believer_seed = GodNight.believer_seed(god, mission_id)
		town_talk_past(mission, god, night_town)
		mission.restart_locked = true
		mission.report_on_decision = true  # the night banks when it is decided, not after its ending (review M1)
		mission.clock_started.connect(_on_clock_started.bind(mission))
		mission.decided.connect(_on_night_decided)
	WorldView.add_hosted(self, mission)  # a fresh view per mission (not headless); it frees itself with the mission
	mission.finished.connect(_on_mission_finished)
	mission.act_over.connect(_on_act_over)
	mission.pause_pressed.connect(_open_pause)
	# Its _ready() is still compiling the effect shaders into the effect layers a frame or two after
	# add_child(), and start() clears those layers -- starting now freed the prewarm's nodes under it.
	var seed_value := TutorialNight.SEED if _in_endless and TutorialNight.is_id(mission_id) else Time.get_ticks_usec()  # the guided night's crowd is fixed (TUT-9)
	var begin := func() -> void:
		var t0 := Time.get_ticks_msec()
		mission.start(loadout, seed_value)
		_start_ms = Time.get_ticks_msec() - t0  # the town's build: the descend log's descend_start_ms
	if mission.is_prewarmed:
		begin.call()
	else:
		mission.prewarmed.connect(begin, CONNECT_ONE_SHOT)
	return mission


## Town Talk: hands `mission` what `town` remembers of the god, and the nights until its crusade once the town has been
## warned of it.
static func town_talk_past(mission: Mission, slot: GodSlot, town: String) -> void:
	mission.past_nights = slot.nights_in(town)
	mission.crusade_in = Conquest.nights_to_crusade(slot, town) if Conquest.crusade_state(slot, town) == "warned" else -1


## --play=<id> [--god=<type>] [--city=<id>] (Tier 1 rework G7, P14; Tier 2 plan 1, S19; Cube Awaken Task 11): the night of that Tier 1 board mission,
## new Tier 2 mission, Awaken rite id (RiteBook: cube_t1 to cube_t4) or the crusade (`crusade`) at once, on user://test_play.cfg (never kak_save.cfg). With --god the night opens with that god's keys of the mission's tier at level 1
## (play_tier()); without it the god select shows first and its pick starts the night. Any other id is refused with an error and the title opens.
## With --hidden also the missions off the World Map: the retired ones (TierBook.RETIRED) and the Hunts (play tests only).
func _play_begin(args: PackedStringArray) -> void:
	var city := Battlefield.arg_value(args, "--city")
	_play_id = play_id(Battlefield.arg_value(args, "--play"), city, "--hidden" in args)
	if _play_id == "":
		var rites := PackedStringArray()
		for r: Dictionary in RiteBook.RITES:
			rites.append(String(r.id))
		push_error("KAK --play=%s is not a Tier 1 board mission, a new Tier 2 mission or a rite (one of %s, %s)" % [Battlefield.arg_value(args, "--play"),
			", ".join(TierBook.missions(1) + TierBook.missions(2)), ", ".join(rites)])
		go_to(Screen.TITLE)
		return
	if city != "":
		dev = true  # Tier 1 in the Capital is dev-only
	var type := Battlefield.arg_value(args, "--god")
	if type == "":
		god_slot = 1
		go_to(Screen.GOD_SELECT)
		return
	if not type in GodTree.RING:
		push_error("KAK --god=%s is not a god type (one of %s)" % [type, ", ".join(GodTree.RING)])
		_play_id = ""
		go_to(Screen.TITLE)
		return
	_play_start(type)


## The Cube chamber a photograph shows: --cube-chamber=<id> (CubeChamber.IDS), The Sapling for none or an unknown one.
static func show_chamber(args: PackedStringArray) -> String:
	var id := Battlefield.arg_value(args, "--cube-chamber")
	return id if id in CubeChamber.IDS else CubeChamber.T1


## The play night itself: the god's real tree at level 1, its keys of the mission's tier and below only (a Tier 1 night: its two Tier 1
## starters; a Tier 2 night: its four Tier 1 + 2 powers, pre-flight S19), no Prepare.
func _play_start(type: String) -> void:
	_play_type = type
	mission_id = _play_id
	levels = {}
	loadout = GodTree.keys_for(type, play_power_tier(_play_id, OS.get_cmdline_user_args()))  # --all-powers: the whole path
	_in_endless = false
	_in_campaign = false
	god = null
	Music.play(&"battle")
	go_to(Screen.MISSION)


## Remembrance's mission (Skill Tree wheel, Task 5): the Capital, one power at one level, free. No night_def, no clock_started or decided
## connection, no finished or act_over: nothing of it reaches the god's file, the Notice, the seals or the night count.
func _build_memory() -> Mission:
	var mission: Mission = load(MISSION_SCENE).instantiate()
	mission.autostart = false
	mission.difficulty = save.difficulty
	mission.mission_id = MissionBook.REMEMBRANCE
	mission.board = false
	mission.remembrance = _remembering
	mission.memory_night = _memory_night
	mission.levels = {_remembering: _memory_level}
	mission.restart_locked = true
	WorldView.add_hosted(self, mission)  # a fresh view per mission (not headless); it frees itself with the mission
	mission.pause_pressed.connect(_open_pause)
	mission.memory_night_toggled.connect(_on_memory_night)
	mission.memory_level_picked.connect(func(level: int) -> void: _memory_level = level)
	var seed_value := Time.get_ticks_usec()
	var begin := func() -> void:
		var t0 := Time.get_ticks_msec()
		mission.start(PackedStringArray([_remembering]), seed_value)
		_start_ms = Time.get_ticks_msec() - t0
		mission.focus_slot(0)  # the overlay owns keys 1-5 (the level picker), so the one slot is focused for the player
	if mission.is_prewarmed:
		begin.call()
	else:
		mission.prewarmed.connect(begin, CONNECT_ONE_SHOT)
	return mission


## The memory's DAY/NIGHT toggle: the same power at the same level, rebuilt with the other look.
func _on_memory_night(night: bool) -> void:
	if _remembering == "" or not is_instance_valid(_mission):
		return
	_memory_level = clampi(int(_mission.levels.get(_remembering, _memory_level)), 1, PowerBook.MAX_LEVEL)
	_memory_night = night
	_close_pause()
	Engine.time_scale = 1.0  # a hit's dip is restored by the battlefield being freed here, which never happens (as go_to does)
	_mission.queue_free()
	_never_green()
	_mission = _build_mission()


func _on_mission_finished(outcome: Dictionary) -> void:
	_between_acts = false
	result = outcome
	if _in_endless and god != null:
		# Endless Night (god P1, Rulings P9, P10, C7): the night is banked to the god and only the god's file is written -- already
		# done when the night was decided (review M1), which put "god" in this same result.
		if not outcome.has("god"):
			bank_god_night(god, mission_id, GodNight.carried_keys(loadout, outcome), result)
			_write_god()
	else:
		bank_night(save, mission_id, loadout, result, _in_campaign)
		save.save_to(save_path)
	on_action("mission:over")


## An Endless night is decided (god P2 fix wave, review M1): it is banked and written now, so a window closed during the 2-3 s ending
## keeps the night as played instead of forfeiting it. `finished` brings the same result afterwards and does not bank it again.
func _on_night_decided(outcome: Dictionary) -> void:
	if not _in_endless or god == null:
		return
	bank_god_night(god, mission_id, GodNight.carried_keys(loadout, outcome), outcome)
	_write_god()


## What a finished night does to the save (not written to disk: the caller does that), a static so a suite can prove it (v0.12): a
## campaign night is the campaign's; a board night is banked; a dev night, a town's `<mission>@<city>` included, only records its own best
## under its own id and leaves the tier board's state (night, believers, cleared) alone.
static func bank_night(into: SaveFile, id: String, kept: PackedStringArray, outcome: Dictionary, in_campaign: bool) -> void:
	if in_campaign and into.campaign != null:
		# A campaign night is the campaign's (v0.10): The Warning and Last Judgement share their ids with the board, whose
		# best results and drafted loadouts it must not touch.
		outcome["campaign"] = into.campaign.record(id, outcome)
		outcome["best"] = false
	elif outcome.has("descend") and not MissionBook.is_dev(id):
		# A board night (v0.11 M1, spec §3.3, §6), a test mode since god P1 (spec §3, rulings C3, P11): the night counted (only to
		# seed the wishes), its mission cleared and its bests kept -- no believers banked, no tier opened (DescendState.bank_test()).
		# record() still runs so the title's best score and rank keep updating, but its NEW BEST is not shown: the board's results
		# have their own bests (controller ruling, Task 11).
		(outcome.descend as Dictionary)["bank"] = into.descend.bank_test(id, outcome.descend)
		into.record(id, outcome)
		outcome["best"] = false
		into.remember_loadout(id, kept)
	else:
		outcome["best"] = into.record(id, outcome)
		into.remember_loadout(id, kept)


## An act of the night is over (v0.09): its result for the interlude, and the loadout kept for the re-draft.
func _on_act_over(res: Dictionary) -> void:
	_between_acts = true
	_next_path = ""
	result = res
	if not _in_endless:  # Endless Night writes only the god's file (god P1, C7)
		save.remember_loadout(mission_id, loadout)
		save.save_to(save_path)
	on_action("mission:act_over")


## The board's pick becomes the mission to prepare, with the loadout last drafted for it; the save remembers it.
func _on_board_action(what: String, board: MissionBoard) -> void:
	if what == "endless":
		# The DEV door into Endless Night (god P1, Rulings P2, P14): the dev fill of the tree is on for the session.
		GodTree.dev_fill = true
		_endless_from = Screen.BOARD
	if what == "pick":
		mission_id = board.chosen
		levels = {}  # a new pick starts every power at level 1 (god P1, ruling P13)
		save.last_mission = mission_id
		loadout = starting_loadout(save, mission_id)
		save.save_to(save_path)
	on_action("board:" + what)


## The night screen's buttons (v0.10): on to Prepare for tonight's mission, with the loadout last drafted for it; a
## fresh campaign; or back to the title (go_to() puts the board's mission back).
func _on_campaign_action(what: String, night: CampaignScreen) -> void:
	match what:
		"draft":
			mission_id = night.chosen
			loadout = save.loadout_for(mission_id)
			if loadout.is_empty():
				loadout = MissionBook.get_mission(mission_id).default_loadout
			on_action("campaign:draft")
		"restart":
			save.campaign = CampaignState.new()
			save.save_to(save_path)
			go_to(Screen.CAMPAIGN)
		"title":
			on_action("campaign:title")


## A Results button's action (v0.10): a campaign night's Continue leads to the ending once the campaign has one.
func _results_action(what: String) -> String:
	if what == "next" and _in_campaign and save.campaign != null and save.campaign.ending != "":
		return "results:ending"
	return "results:" + what


## The ending's last page turned, or Esc (v0.10 M5): the ending has been seen, so Campaign next begins afresh.
func _on_ending_action(what: String) -> void:
	if save.campaign != null and not save.campaign.ending_seen:
		save.campaign.ending_seen = true
		save.save_to(save_path)
	on_action("ending:" + what)


## The Upgrades screen (v0.11 M1): each purchase is saved at once; Back is the tier board.
func _on_upgrades_action(what: String) -> void:
	if what == "bought":
		save.save_to(save_path)
	elif what == "back":
		on_action("upgrades:back")


## The slot select (god P1, spec §4): Continue opens the slot's god (a night left mid-way is forfeited at once: Ruling P9), New goes to the
## god select, which makes the god and writes its file -- over an old one, only once it is chosen -- and Back is the board.
func _on_slots_action(what: String, slots: SlotScreen) -> void:
	match what:
		"continue":
			god_slot = slots.chosen
			var opened := load_god(GodSlot.path(god_slot, god_base))
			if opened[0] == null:
				return
			god = opened[0]
			_hub_line = String(opened[1])
			on_action("slots:continue")
		"new":
			god_slot = slots.chosen
			on_action("slots:new")
		"back":
			on_action(slots_back_action(_endless_from))


## The god select (god P1, spec §4): the type chosen makes the god (the seed from the clock) and writes it; Back is the slot select.
func _on_god_select_action(what: String, pick: GodSelectScreen) -> void:
	match what:
		"chosen":
			if _play_id != "":
				_play_start(pick.chosen_type)  # a --play run with no --god: the pick starts the night, nothing is written
				return
			god = GodSlot.make(god_slot, pick.chosen_type, GodSlot.fresh_seed())
			_hub_line = ""
			_write_god()
			on_action("god:chosen")
		"back":
			if _play_id != "":
				go_to(Screen.TITLE)  # a --play run has no slot select to go back to
				return
			on_action("god:back")


## The mission id Awaken opens for `slot` (god P3, MS §1, Ruling P3-21): "" when it opens nothing -- the god is below its tier's cap, is at
## the highest level, has no rite written for its level, or has nothing to draft (as Descend) -- else the Hunt while the Notice is full
## (exactly Descend's draw: the Hunt cannot be skipped, P2-4; the rite waits for the next night), else the rite for its level. A static so
## a suite can prove it.
static func awaken_target(slot: GodSlot) -> String:
	if slot == null or GodNight.pool_for(slot).is_empty():
		return ""
	var state := GodNight.awaken_state(slot)
	if state == "":
		return ""
	if slot.hunt_due():
		return GodNight.draw(slot)
	return String(GodNight.rite_for(slot).get("id", ""))


## The hub (god P1, spec §9): Descend draws the night (the same until one counts) and opens its Prepare, blocked while the god has nothing
## to draft; Awaken (god P3) opens the rite's Prepare -- the Hunt's while it is due (`awaken_target()`); `awaken_dev` (dev, a level with no rite
## written) raises the tier and writes; the rest are FLOW's.
func _on_hub_action(what: String) -> void:
	match what:
		"descend":
			if _ask_guided_night():
				return
			on_action("hub:descend")  # the World Map; it draws the night and says why one cannot be had
		"awaken":
			var target := awaken_target(god)
			if target == "":
				return
			night_town = Conquest.HOME
			night_tier = 0
			mission_id = target
			loadout = GodNight.night_loadout(god)
			on_action("hub:awaken")
		"awaken_dev":
			god.awaken()
			_write_god()
			go_to(Screen.HUB)
		_:
			on_action("hub:" + what)


## The first Descend of a new god with tips on asks "A guided first night?" (TUT-6): true while the question is up (the Descend waits for the answer).
func _ask_guided_night() -> bool:
	if _offer_up:
		if is_instance_valid(_tip_overlay) and _tip_overlay.choice_up():
			return true
		# The question was taken down without an answer (a card replaced it): forget it and ask again.
		if is_instance_valid(_tip_overlay) and _tip_overlay.answered.is_connected(_on_guided_offer):
			_tip_overlay.answered.disconnect(_on_guided_offer)
		_offer_up = false
	if not Tips.on() or not is_instance_valid(_tip_overlay) or not TutorialNight.offer_due(god):
		return false
	_offer_up = true
	_tip_overlay.answered.connect(_on_guided_offer, CONNECT_ONE_SHOT)
	_tip_overlay.show_choice(GUIDED_ASK, GUIDED_TEXT, GUIDED_YES, GUIDED_NO)
	return true


## Yes takes the guided night, Skip (or Esc) never asks again; either way the god is written and the Descend goes on to the World Map.
func _on_guided_offer(yes: bool) -> void:
	_offer_up = false
	if god == null or screen != Screen.HUB:
		return
	_answer_guided(yes)
	on_action("hub:descend")


## The offer's answer written to the god.
func _answer_guided(yes: bool) -> void:
	if yes:
		TutorialNight.accept(god)
	else:
		TutorialNight.skip(god)
	_write_god()


## The Skill Tree: a point spent is written at once; Back is the hub.
func _on_tree_action(what: String) -> void:
	if _fading:
		return  # a fade into a Remembrance is in flight: Back or Raise now would clear it and start a real night under it
	if what == "learned":
		_write_god()
	elif what == "remember":
		var tree := _screen_node as SkillTreeScreen
		if tree == null or tree.selected_key() == "":
			return
		_keep_tree_state(tree)
		_remembering = tree.selected_key()
		_memory_level = tree.remember_level()
		_memory_night = false
		on_action("tree:remember")
	elif what == "back":
		var back_tree := _screen_node as SkillTreeScreen
		if back_tree != null:
			_keep_tree_state(back_tree)
		on_action("tree:back")


func _tree_owner() -> String:
	return "%d:%s:%d" % [god_slot, god.type, god.seed] if god != null else ""


func _keep_tree_state(tree: SkillTreeScreen) -> void:
	_tree_state = tree.state()
	_tree_state_of = _tree_owner()


## The World Map (World Map + Conquer Progress, Task 5): Descend draws the chosen town's night and opens its Prepare; Back returns to the Chamber.
## The town is taken only once a night was drawn there: a refused Descend leaves `last_town`, `night_town` and `mission_id` alone.
func _on_world_action(what: String, map: WorldMap) -> void:
	match what:
		"descend":
			if GodNight.pool_for(god).is_empty():
				return
			var card := map.picked
			if card == null or card.id == "":
				return
			god.last_town = map.selected
			night_town = map.selected
			mission_id = card.id
			night_tier = card.tier
			loadout = GodNight.night_loadout(god)
			on_action("world:descend")
		"back":
			on_action("world:back")


## The Faith screen: a purchase is written at once; Back is the hub.
func _on_faith_action(what: String) -> void:
	if what == "bought":
		_write_god()
	elif what == "back":
		on_action("faith:back")


## The pause menu over an Endless Night night (god P1, Ruling P9): Abandon forfeits a night whose clock has started, then goes to the hub.
func _on_pause_action(what: String) -> void:
	if what == "info":
		_open_info_from_pause()
		return
	if what == "abandon":
		_abandon_night()
	on_action("pause:" + what)


## The pause menu's "Mission info" row (Mission Info Panel): the panel opens over the paused night, the menu steps away, and Esc or I
## closes the panel and brings the menu back, the night still frozen. A night that cannot show it yet (the intro) just answers no.
func _open_info_from_pause() -> void:
	if not is_instance_valid(_mission) or not is_instance_valid(_pause):
		return
	var panel := _mission.open_info(true)
	if panel == null:
		UiSound.play(&"ui_back")
		return
	_pause.set_away(true)
	panel.closed.connect(_on_info_from_pause_closed, CONNECT_ONE_SHOT)


func _on_info_from_pause_closed() -> void:
	if is_instance_valid(_pause):
		_pause.set_away(false)


## Leaves the night in progress (god P1, Ruling P9, P21): one whose clock has started is a lost night -- counted, nothing earned, no results
## screen, the hub shows its line once; one that has not started costs nothing.
func _abandon_night() -> void:
	_hub_line = ""
	if god == null or god.in_night == "":
		return
	var here := is_instance_valid(_mission)
	_hub_line = String(GodNight.forfeit(god, _mission.carried_alive() if here else -1, _mission.town_night() if here else {}).line)
	_write_god()


## The night's clock has started (god P1, Ruling P9): from here leaving is a lost night, so the god's file says so now, once.
## A failed write shows on the night's banner at once too (review M4): the hub's line alone is never seen if the player then quits.
func _on_clock_started(mission: Mission) -> void:
	if god == null or not _in_endless or god.in_night == mission_id:
		return
	god.in_night = mission_id
	god.in_night_tier = night_tier
	if _write_god() != "" and is_instance_valid(mission):
		mission.announce(CLOCK_SAVE_FAILED)


## Writes the god in play to its slot's file: "" when saved, else the failure's line (also kept for the next hub).
func _write_god() -> String:
	if god == null or god_slot < 1:
		return ""
	var failed := write_god(god, GodSlot.path(god_slot, god_base))
	if failed != "":
		push_warning("KAK could not write the god in slot %d: %s" % [god_slot, failed])
		_hub_line = join_lines(_hub_line, failed)  # the next hub shows it once (god P2, Ruling P2-13)
	return failed


## Removes the three slot files under `god_base`: a --flow-test or --show run starts and ends without a god.
func _remove_gods() -> void:
	for n in range(1, GodSlot.COUNT + 1):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GodSlot.path(n, god_base)))


## The photographed god (god P1): a ruin god, level 7 (or `level`), tier 1 (or `tier`, god P3), three points, Smite at 3, Ember and Deathmark at 1,
## 180 Faith, on its sixth night.
func _show_god(level: int, tier := 1) -> GodSlot:
	# --god-type=<type> (photographs only): the fixture god of another Authority, so every tree can be shot centred.
	var type := Battlefield.arg_value(OS.get_cmdline_user_args(), "--god-type")
	var g := GodSlot.make(1, type if GodTree.RING.has(type) else "ruin", 77)
	g.level = level
	g.tier = tier
	g.points = int(Battlefield.arg_value(OS.get_cmdline_user_args(), "--tree-points")) if Battlefield.arg_value(OS.get_cmdline_user_args(), "--tree-points") != "" else 3
	g.learned = {} if "--tree-unlearn" in OS.get_cmdline_user_args() else {"smite": 3, "ember": 1, "deathmark": 1}
	g.faith = 180
	g.night = 6
	g.last_mission = MissionBook.WARNING
	g.loadout = PackedStringArray(["smite", "ember"])
	g.divine_power = g.need() if g.capped() else 20
	# --god-trophies=<n> (photographs only; Crusade War 2): n banners taken from Halcyon hang on every town's walls (the night's MissionDef.trophies).
	var banners := int(Battlefield.arg_value(OS.get_cmdline_user_args(), "--god-trophies")) if Battlefield.arg_value(OS.get_cmdline_user_args(), "--god-trophies") != "" else 0
	for town: String in Conquest.towns():
		g.trophies[town] = clampi(banners, 0, Conquest.TROPHY_CAP)
	return g


## Photographs of the God's Chamber's state objects (step 7; --show=hub* only): --god-tier=<1-5> (the candles), --god-faith=<n> (the
## brazier), --god-notice=<n> (the hourglass), --god-relics=<n> (the relic niche), --god-conquer=<town,town> (the cups: those towns' people all believe).
func _show_chamber_state(args: PackedStringArray) -> void:
	if Battlefield.arg_value(args, "--god-tier") != "":
		var capped := god.capped()
		god.tier = clampi(int(Battlefield.arg_value(args, "--god-tier")), 1, 5)
		god.level = god.cap() if capped else mini(god.level, god.cap())
	if Battlefield.arg_value(args, "--god-faith") != "":
		god.faith = int(Battlefield.arg_value(args, "--god-faith"))
	if Battlefield.arg_value(args, "--god-notice") != "":
		god.notice = clampi(int(Battlefield.arg_value(args, "--god-notice")), 0, GodSlot.NOTICE_MAX)
	# --god-relics=<n> (Crusade War 2): the first n Champions' relics rest on the niche's shelves.
	var relics := int(Battlefield.arg_value(args, "--god-relics")) if Battlefield.arg_value(args, "--god-relics") != "" else 0
	for k in mini(relics, CrusadeBook.CHAMPION_IDS.size()):
		god.relics.append(CrusadeBook.CHAMPION_IDS[k])
	for town in Battlefield.arg_value(args, "--god-conquer").split(",", false):
		god.believers[town] = Conquest.population(town)
		if not god.opened.has(town):
			god.opened.append(town)


## --chamber-strip=<n> (capture only, with --show=hub*): n frames of the room's idle life at CHAMBER_STRIP_FPS, the clock held and set
## frame by frame (screen_hub_strip_000.png ...), so the strip is the same on any machine.
const CHAMBER_STRIP_FPS := 15.0


func _capture_chamber_strip(frames: int) -> void:
	var hub := _screen_node as GodChamber
	ChamberLife.moving = true
	hub.life_hold = true
	for k in frames:
		hub.life_t = k / CHAMBER_STRIP_FPS
		hub._redraw()
		await _capture("screen_hub_strip_%03d.png" % k)
	ChamberLife.moving = false


## --chamber-transitions=<fps> (capture only, with --show=hub*): each station's whole round trip at that many frames a second, held pose by
## pose (screen_hub_rt_<station>_000.png ...): the room at rest, the anticipation and the zoom, the real page fading in from the station's
## colour, the page held CHAMBER_RT_HOLD s, fading out to it, and the room pulling back to rest (step 8).
const CHAMBER_RT_REST := 0.2
const CHAMBER_RT_HOLD := 0.5


func _capture_chamber_transitions(fps: int) -> void:
	var dt := 1.0 / float(maxi(fps, 1))
	for key: String in ChamberLayout.ORDER:
		var k := [0]
		var shot := func() -> void:
			await _capture("screen_hub_rt_%s_%03d.png" % [key, k[0]])
			k[0] += 1
		var hub := _screen_node as GodChamber
		for _i in _rt_times(CHAMBER_RT_REST, dt, false):
			await shot.call()
		for t in _rt_times(GodChamber.CUE_TIME + GodChamber.OUT_TIME, dt, true):
			hub.pose_transition(key, false, t)
			await shot.call()
		if not _rt_page(key):
			go_to(Screen.HUB)
			continue
		var cover := ChamberPageFade.new()
		add_child(cover)
		for t in _rt_times(ChamberPageFade.IN_TIME, dt, true):
			cover.pose(key, false, t)
			await shot.call()
		for _i in _rt_times(CHAMBER_RT_HOLD, dt, false):
			await shot.call()
		for t in _rt_times(ChamberPageFade.OUT_TIME, dt, true):
			cover.pose(key, true, t)
			await shot.call()
		_hub_from = ""
		go_to(Screen.HUB)
		cover.free()
		hub = _screen_node as GodChamber
		for t in _rt_times(GodChamber.BACK_TIME, dt, true):
			hub.pose_transition(key, true, t)
			await shot.call()
		go_to(Screen.HUB)
		for _i in _rt_times(CHAMBER_RT_REST, dt, false):
			await shot.call()


## The moments of a part `length` s long at `dt` apart: 0, dt, ... (and `length` itself when `last`).
static func _rt_times(length: float, dt: float, last: bool) -> Array:
	var out := []
	var t := 0.0
	while t < length - 1e-6:
		out.append(t)
		t += dt
	if last:
		out.append(length)
	return out


## Photographs only: the page `key`'s press brings up, as Game would put it up; false when there is none (a door with no rite).
func _rt_page(key: String) -> bool:
	match key:
		"tree": go_to(Screen.TREE)
		"faith": go_to(Screen.FAITH)
		"descend": go_to(Screen.WORLD)
		"awaken":
			var target := awaken_target(god)
			if target == "":
				return false
			night_town = Conquest.HOME
			night_tier = 0
			mission_id = target
			loadout = GodNight.night_loadout(god)
			go_to(Screen.PREPARE)
		_:
			return false
	return true


## The god of a Might gauge photograph: a ruin god of tier 5 on its tenth level that has learned all ten abilities of its own type and the first three
## of each neighbouring type, every one at level 2.
func _show_bar_god() -> GodSlot:
	var g := _show_god(10, 5)
	g.learned = {}
	for key in GodTree.keys_for(g.type, 5):
		g.learned[key] = 2
	for type in GodTree.neighbours(g.type):
		for key in GodTree.keys_for(type, 2).slice(0, 3):
			g.learned[key] = 2
	return g


## --show=<name> for Endless Night's screens (god P1): the fixture god on the dev fill, written to the show's own slot files. `hub-capped` is
## the same god at level 10 (the tier's cap); `pause-endless` has the night's clock started, so Abandon's confirm says the night is lost.
func _show_endless(show: String) -> void:
	GodTree.dev_fill = true
	dev = true
	_in_endless = true
	god_slot = 1
	var hunt_id := hunt_of_show(show)
	# The rite's screens show one chamber of the Cube (--cube-chamber) to a god at that chamber's cap.
	var chamber := CubeChamber.for_id(show_chamber(OS.get_cmdline_user_args()))
	match show:
		"bar-hidden", "bar-open":
			god = _show_bar_god()
		"hub-unwritten":
			god = _show_god(20, 2)  # capped at 20: every cap has its rite now, so the state is set by hand once the hub is up
		"hub-gifts", "prepare-gifts":
			god = _show_god(12, 2)  # past the Sapling, holding its gift
			god.gifts = PackedStringArray([RiteBook.WATCHFUL_BELL])
		_:
			var capped := show in ["hub-capped", "hub-awaken", "prepare-rite", "results-rite-won", "results-rite-lost", "pause-rite", "cube-plan", "cube-fight"]
			god = _show_god(chamber.level, chamber.tier) if capped else _show_god(7)
	if hunt_id != "":
		god = _show_god(10, int(HuntBook.row(hunt_id).tier))  # the god of the Hunt's tier (god P5)
		god.notice = GodSlot.NOTICE_MAX
		loadout = GodNight.night_loadout(god)
	if show.begins_with("hub"):
		_show_chamber_state(OS.get_cmdline_user_args())
	if show.contains("crusade"):  # Aldermere at 90% and the Capital's people ready too, both towns open, the crusade at Aldermere's gates
		god.believers = {"aldermere": 198, "capital": 385}
		god.opened = PackedStringArray(["aldermere", "capital"])
		god.crusade_at = {"aldermere": god.night + (2 if show == "world-crusade-warned" else 0), "capital": god.night + 3}
		god.last_town = "aldermere"
	if show.contains("-lv") or show.ends_with("-marks"):
		# Crusade War 2 (Task 8): Halcyon's level at Aldermere (`-lv<N>`: N-1 crusades fought), five veterans and four banners, for the screens' photographs.
		var at_level := int(show.get_slice("-lv", 1)) if show.contains("-lv") else 2
		god.crusades = {"aldermere": at_level - 1}
		god.veterans = {"aldermere": 5}
		god.trophies = {"aldermere": 4}
	if show.ends_with("-named"):
		# Crusade War 3 (Task 8): six veterans, five of them named (three ranks), for the Prepare and Results photographs.
		god.crusades = {"aldermere": 3}
		god.veterans = {"aldermere": 8}
		god.trophies = {"aldermere": 2}
		god.named = {"aldermere": [{"id": 0, "kills": 14, "battles": 3}, {"id": 1, "kills": 5, "battles": 1}, {"id": 2, "kills": 9, "battles": 4},
			{"id": 3, "kills": 3, "battles": 1}, {"id": 4, "kills": 13, "battles": 1}]}
		god.named_serial = {"aldermere": 5}
	if show.begins_with("world-crusade-") or show.begins_with("prepare-crusade-"):
		# Crusade War 3 (Task 7): `-zealot`, `-hunter`, `-siege` set the crusades fought at Aldermere to the first count whose commander is that temperament.
		var want := show.get_slice("-", show.get_slice_count("-") - 1)
		if WarCommander.IDS.has(want) and want != WarCommander.MARSHAL:
			for fought in range(1, 60):
				if CrusadeBook.commander_for(god.seed, "aldermere", fought) == want:
					god.crusades["aldermere"] = fought
					break
	if show == "crusade-ready":
		# A play test from the hub (2026-12-15): the --god-type god with only its own Tier 1 keys learned, so the crusade is played with
		# the god's own kit (the fixture's smite/ember/deathmark belong to Ruin and Death).
		god.learned = {}
		for key in GodTree.keys_for(god.type, 1):
			god.learned[key] = 1
	_write_god()
	match show:
		"slots":
			var other := GodSlot.make(2, "veil", 5)
			other.level = 3
			other.night = 1
			other.write(GodSlot.path(2, god_base))
			go_to(Screen.SLOTS)
		"god-select":
			go_to(Screen.GOD_SELECT)
		"hub", "hub-capped":
			_hub_line = GodNight.ABANDONED % god.night if show == "hub" else ""
			go_to(Screen.HUB)
		"world-crusade", "world-crusade-warned", "world-crusade-lv2", "world-crusade-lv6", "world-crusade-zealot":
			go_to(Screen.WORLD)
		"hub-crusade", "crusade-ready", "hub-crusade-lv6":
			go_to(Screen.HUB)
		"prepare-crusade", "prepare-crusade-lv3", "prepare-crusade-hunter", "prepare-crusade-named":
			mission_id = CrusadeBook.ID
			night_town = "aldermere"
			night_tier = god.tier
			loadout = GodNight.night_loadout(god)
			go_to(Screen.PREPARE)
		"results-crusade-won", "results-crusade-lost", "results-crusade-won-marks", "results-crusade-lost-lv4", "results-crusade-named":
			god.in_night = CrusadeBook.ID
			var won_show := show.begins_with("results-crusade-won") or show == "results-crusade-named"
			var show_muster := CrusadeBook.muster_for(god, "aldermere")
			var report := {"won": won_show, "survivors": 20, "reason": "cleared" if won_show else "gate",
				"captains": WarCaptains.choose(show_muster.commander, Array(show_muster.tools), show_muster.host, show_muster.crusade)}  # (as a played night's report says it)
			if show == "results-crusade-named":  # named 1 fell; 0, 2 and 4 killed on; two militia earned a name (kills 4 and 3); three more of the veterans' survivors had none
				report.merge({"fallen": 3, "kills": {"1:0": {"kills": 4, "named_id": 0, "unit": "F4", "alive": true, "slot": 0}, "1:1": {"kills": 2, "named_id": 1, "unit": "F4", "alive": false, "slot": 1},
					"1:2": {"kills": 3, "named_id": 2, "unit": "F4", "alive": true, "slot": 2}, "1:3": {"kills": 0, "named_id": 4, "unit": "F4", "alive": true, "slot": 3},
					"0:5": {"kills": 4, "named_id": -1, "unit": "F1", "alive": true, "slot": 5}, "0:6": {"kills": 3, "named_id": -1, "unit": "F1", "alive": true, "slot": 6}}, "named_fell": [1]})
			if show == "results-crusade-won-marks":  # twelve of ours fell, three banners and the first Champion taken: the new marks of a win
				report.merge({"fallen": 12, "banners": 3, "champion_felled": true, "champion": 0})
			var banked := GodNight.bank(god, CrusadeBook.ID, PackedStringArray(), {"crusade": report})
			result = {"mission": CrusadeBook.ID, "won": won_show, "reason": "cleared" if won_show else "gate", "time": 205.0,
				"goal": {"label": "The crusade is driven off", "done": won_show}, "bonuses": [], "best": false, "god": banked}
			go_to(Screen.RESULTS)
		"world":
			# The World Map on a fixture god with 132 of Aldermere's people (60%): the Capital is open (World Map + Conquer Progress, Task 5).
			god.believers["aldermere"] = 132
			if not god.opened.has("capital"):
				god.opened.append("capital")
			_write_god()
			go_to(Screen.WORLD)
		"tree":
			go_to(Screen.TREE)
		"remembrance":
			_remembering = "wisp"
			_memory_level = 3
			go_to(Screen.MISSION)
		"faith":
			go_to(Screen.FAITH)
		"faith-dial":
			# The Faith page with a Mission Difficulty step bought and Tier 2 supported: the floor dial on show (Mission Cards §4).
			god = _show_god(10, 2)
			god.bought["difficulty"] = 1
			god.faith = 400
			ScaleBook.force_supported = 2
			god.set_floor(2)
			_write_god()
			go_to(Screen.FAITH)
		"cards-fan", "cards-fan-raised", "cards-fan-flipped", "cards-fan-five", "cards-fan-hunt":
			# The card fan of a Tier 2 god in Aldermere (Mission Cards §3); -raised: floor 2 on a Tier 2 supported layout, so the tag shows.
			# -flipped: card 1 turned to its back; -five: a Tier 5 god's five cards; -hunt: a due Hunt, the one dark card.
			god = _show_god(10, 5 if show == "cards-fan-five" else 2)
			if show == "cards-fan-hunt":
				god.notice = GodSlot.NOTICE_MAX
			if show == "cards-fan-raised":
				god.bought["difficulty"] = 1
				ScaleBook.force_supported = 2
				god.set_floor(2)
			_write_god()
			go_to(Screen.WORLD)
			(_screen_node as WorldMap).open_fan()
			if show == "cards-fan-flipped":
				(_screen_node as WorldMap).flip(1)
				(_screen_node as WorldMap).skip_motion()
		"results-endless":
			result = SAMPLE_ENDLESS_RESULT.duplicate(true)
			go_to(Screen.RESULTS)
		"prepare-endless":
			mission_id = MissionBook.WARNING
			loadout = GodNight.night_loadout(god)
			go_to(Screen.PREPARE)
		"pause-endless":
			mission_id = MissionBook.WARNING
			loadout = GodNight.night_loadout(god)
			god.in_night = mission_id
			go_to(Screen.MISSION)
			_open_pause()
			if is_instance_valid(_pause):
				_pause._set_confirm(true)
		"hub-hunt":
			god.notice = GodSlot.NOTICE_MAX  # the Hunt is due: the meter full, the Hunt's line
			_write_god()
			go_to(Screen.HUB)
		"hub-sealed":
			# A lost Hunt's aftermath (god P2): the seal target sealed with two nights left, the Notice at 50, and the forfeit's own line.
			god.notice = GodSlot.NOTICE_MAX
			god.in_night = GodNight.HUNTS[0].id
			_write_god()
			god = GodSlot.read(GodSlot.path(god_slot, god_base))  # a copy, forfeited as a game closed mid-Hunt would be
			_hub_line = String(GodNight.forfeit(god).line)
			god.seal_nights = 2
			_write_god()
			go_to(Screen.HUB)
		"prepare-hunt":
			god.notice = GodSlot.NOTICE_MAX
			_write_god()
			mission_id = GodNight.draw(god)
			night_tier = 0
			loadout = GodNight.night_loadout(god)
			go_to(Screen.PREPARE)
		"prepare-sealed":
			god.seal(god.seal_target())
			god.seal_nights = 2
			god.notice = 50
			_write_god()
			mission_id = GodNight.draw(god)
			night_tier = 0
			loadout = GodNight.night_loadout(god)
			go_to(Screen.PREPARE)
		"results-hunt-won", "results-hunt-lost":
			result = (SAMPLE_HUNT_WON if show == "results-hunt-won" else SAMPLE_HUNT_LOST).duplicate(true)
			go_to(Screen.RESULTS)
		"pause-hunt":
			# The Hunt's pause menu with Abandon's confirm up: it names what the Lantern would seal (god P2, pre-flight G2).
			god.notice = GodSlot.NOTICE_MAX
			mission_id = GodNight.draw(god)
			night_tier = 0
			loadout = GodNight.night_loadout(god)
			god.in_night = mission_id
			go_to(Screen.MISSION)
			_open_pause()
			if is_instance_valid(_pause):
				_pause._set_confirm(true)
		"hub-awaken", "hub-unwritten", "hub-gifts":
			_hub_line = ""
			go_to(Screen.HUB)
			if show == "hub-unwritten" and _screen_node is GodChamber:
				(_screen_node as GodChamber).status.awaken = "unwritten"  # the chamber draws from its status every frame
		"prepare-rite":
			mission_id = chamber.id
			loadout = GodNight.night_loadout(god)
			go_to(Screen.PREPARE)
		"prepare-gifts":
			mission_id = GodNight.draw(god)
			night_tier = 0
			loadout = GodNight.night_loadout(god)
			go_to(Screen.PREPARE)
		"results-rite-won", "results-rite-lost":
			# The rite's results as banking makes them (god P3, P2's Task 4 M5): GodNight.bank() on the fixture god, from a result shaped
			# like the director's -- never a hand-written "god" entry.
			var won := show == "results-rite-won"
			result = {"mission": chamber.id, "won": won, "reason": "ripened" if won else "dawn", "time": 197.0 if won else chamber.dawn,
				"goal": {"label": "The %s ripens" % chamber.stage, "done": won}, "bonuses": [], "best": false,
				"rite": {"id": chamber.id, "growth": 100 if won else 63, "stage": chamber.stage, "parties": 3 if won else 4}}
			loadout = GodNight.night_loadout(god)
			god.in_night = chamber.id
			bank_god_night(god, chamber.id, loadout, result)
			go_to(Screen.RESULTS)
		"cube-plan", "cube-fight":
			mission_id = chamber.id
			loadout = GodNight.night_loadout(god)
			god.in_night = mission_id
			go_to(Screen.MISSION)
		"pause-rite":
			# The rite's pause menu with Abandon's confirm up: it says the rite is lost and what that costs (god P3, MS §1).
			mission_id = chamber.id
			loadout = GodNight.night_loadout(god)
			god.in_night = mission_id
			go_to(Screen.MISSION)
			_open_pause()
			if is_instance_valid(_pause):
				_pause._set_confirm(true)
		"prepare-hunt-1", "prepare-hunt-2", "prepare-hunt-3", "prepare-hunt-4", "prepare-hunt-5":
			mission_id = hunt_id
			loadout = GodNight.night_loadout(god)
			go_to(Screen.PREPARE)
		_:
			if hunt_id != "":
				mission_id = hunt_id
				go_to(Screen.MISSION)
			elif show in BAR_SHOWS:
				mission_id = MissionBook.WARNING
				loadout = GodNight.night_loadout(god)
				go_to(Screen.MISSION)


## The Hunt a --show name is about (god P5, Task 14): `prepare-hunt-<tier>` the Hunt of that tier, `<id>-<rule>` the Hunt `<id>`; "" for any other name.
static func hunt_of_show(show: String) -> String:
	if show in HUNT_PREPARE_SHOWS:
		return String(HuntBook.at_tier(int(show.get_slice("-", 2))).id)
	if show in HUNT_SHOWS:
		return show.get_slice("-", 0)
	return ""


## Stages a Might gauge photograph past its intro: the second own-type ability armed, the third on cooldown, the gauge at about half; `bar-open`
## shows the bar. The mission is up and started and the opening banners are waited out by the caller.
func _stage_bar(show: String) -> void:
	var rules := _mission.rules()
	var bar := _mission._hud.bar
	if rules == null or bar == null:
		return
	var slots: PackedInt32Array = bar.pages()[bar.page].slots
	rules._cooldowns[slots[2]] = rules.cooldown_of(slots[2]) * 0.6
	rules.might.value = rules.might.capacity * 0.45
	_mission._aim.pick(slots[1])
	bar.open = show == "bar-open"


## Stages a Cube photograph (Task 11): the intro skipped and the Plan up; one gate that lengthens a road raised through the director's own call.
## `cube-fight` then presses Begin and lets the party march until a soldier stands within the ring and the inquisitor has lit the stone (bounded;
## the stone is lit by the director's test hook if the walk is slow, so the photograph still shows what it is named for).
func _stage_cube(show: String) -> void:
	await _until(func() -> bool: return _mission.started(), 10.0)
	_mission.skip_intro()
	var d := _mission.rules().director as CubeDirector
	if d == null:
		return
	await _until(func() -> bool: return d.maze != null and not d.raised.is_empty(), 5.0)
	for i in d.maze.slots().size():
		if d.maze.legal_sets(3).has([i]):
			d.toggle_gate(i)
			break
	if show == "cube-plan":
		for _frame in 1200:
			if _mission._hud.banners().is_empty():
				break
			await get_tree().process_frame
		_cube_look()
		if OS.get_cmdline_user_args().has("--cube-end=breaker"):
			# The Plan's mark on the gate the next breaker will reach, the camera on it (--cube-look overrides).
			_raise_breakers_gate(d)
			_cube_look_at(_raised_gate_at(d))
		if OS.get_cmdline_user_args().has("--cube-toggle"):
			# Dev only (art round E's clip): the raised gate stone sinks, then rises again, on camera.
			for i in d.maze.slots().size():
				if d.raised[i] and d.maze.legal_sets(3).has([i]):
					await _pass(1.0)
					d.toggle_gate(i)
					await _pass(1.5)
					d.toggle_gate(i)
					await _pass(1.5)
					break
		return
	if OS.get_cmdline_user_args().has("--cube-end=breaker"):
		_raise_breakers_gate(d)
	d.begin()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--cube-end="):
			# Dev only (art round F): the rite's end, ripe (`won`) or unripe at dawn (`lost`), a moment after it comes.
			await _pass(3.0)
			if arg.ends_with("bearer") or arg.ends_with("breaker") or arg.ends_with("gaze"):
				await _stage_cube_rule(d, arg.get_slice("=", 1))
				return
			if arg.ends_with("awaken"):
				# Dev only (first review): the rite won for real, with the awakening scene that follows it.
				_cube_look()
				d.awaken_as = Battlefield.arg_value(OS.get_cmdline_user_args(), "--cube-god")
				d.grow(100.0)
				await _pass(_cube_hold(13.0))
				return
			if arg.ends_with("quarter"):
				# Dev only (first review): half the growth passed, its light over the court and the ring risen.
				_cube_look()
				d.grow(47.0)
				await _pass(_cube_hold(5.0))
				return
			if arg.ends_with("gate"):
				# Dev only (third review): six seats empty and a soldier at the open Believer Gate; he falls, and four believers come out together.
				_cube_look()
				var door: Vector2 = d.maze.believer_gates()[d.believers.open_gate]
				var guard: Person = d.party().soldiers[0]
				guard.ground_pos = d.snap(door)
				guard.send_to_post(d.snap(door), false, true)
				var ring := d.believers.seated()
				for i in 6:
					ring[i].die(&"smite")
				await _pass(11.5)
				if is_instance_valid(guard):
					guard.die(&"smite")
				await _pass(_cube_hold(12.0))
				return
			if arg.ends_with("stone"):
				# Dev only (second review): an inquisitor at the court's far corner walks to the Lantern stone and lights it.
				_cube_look()
				var who := d.party().inquisitor
				who.ground_pos = d.snap(Vector2(d.maze.court().position.x + 1.0, d.maze.court().position.y + 1.0))
				who.go_duty(d.snap(d.maze.stone_at()))
				await _pass(_cube_hold(13.0))
				return
			if arg.ends_with("silent"):
				# Dev only (second review): the reserve spent and the last believers dead: the rite is lost there and then.
				_cube_look()
				d.believers.reserve = 0
				await _pass(1.5)
				for p in d.believers.all():
					p.die(&"smite")
				await _pass(_cube_hold(6.0))
				return
			# The art's end only (the rite goes on), so the photograph is not covered by the results.
			if arg.ends_with("won"):
				d.grow(85.0)
			d._art.set_end(arg.ends_with("won"))
			_cube_look()
			var hold := 1.2
			for h in OS.get_cmdline_user_args():
				if h.begins_with("--cube-hold="):
					hold = float(h.trim_prefix("--cube-hold="))
			await _pass(hold)
			return
	if OS.get_cmdline_user_args().has("--cube-early"):
		# Dev only (art round E): a few seconds into the Fight, the believers chanting and the tree growing, the stone still cold.
		await _pass(6.0)
		_cube_look()
		var hold := 1.0
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--cube-hold="):
				hold = float(arg.trim_prefix("--cube-hold="))
		await _pass(hold)
		return
	await _until(func() -> bool: return d.party() != null and d.party().lit(), 120.0)
	if not d.lit():
		d._force_lit(true)
	for _frame in 1200:
		if _mission._hud.banners().is_empty():
			break
		await get_tree().process_frame
	_cube_look()
	var hold := 1.0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--cube-hold="):
			hold = float(arg.trim_prefix("--cube-hold="))  # dev only: a longer look for a clip
	await _pass(hold)


## Plan, for --cube-end=breaker: every gate lowered, then the gate the next wave's breaker will reach raised.
func _raise_breakers_gate(d: CubeDirector) -> void:
	var rule := d.rule(&"breaker") as CubeBreaker
	if rule == null:
		return
	for i in d.maze.slots().size():
		if d.raised[i]:
			d.toggle_gate(i)
	var up: Array = []
	up.resize(d.maze.slots().size())
	up.fill(true)
	for g in d.chamber.groups_at(d.parties_sent):
		if bool(g.breaker):
			var gate := int(CubeBreaker.first_gate(d.maze, d.maze.entrance_spawns()[int(g.entrance)], up).gate)
			if gate >= 0:
				d.toggle_gate(gate)
			return


## --cube-end=bearer|breaker|gaze: the rule's own moment, the camera on it (--cube-look overrides). `bearer`: his light on a man asleep beside
## him. `breaker`: a few blows into the gate (--cube-hold counts on from the first; 10 s breaks it). `gaze`: the seen death that fills it.
func _stage_cube_rule(d: CubeDirector, what: String) -> void:
	var at := d.maze.tree_at()
	match what:
		"bearer":
			var rule := d.rule(&"bearer") as CubeBearer
			if rule == null:
				return
			await _until(func() -> bool: return rule.bearer() != null, 60.0)
			await _pass(6.0)
			await _banners_out()
			var b := rule.bearer()
			if b == null:
				return
			for p in d.marchers():
				if p != b:
					p.ground_pos = d.snap(b.ground_pos + Vector2(2.0, -0.6))
					p.sleep(20.0)
					break
			at = b.ground_pos
		"breaker":
			var rule := d.rule(&"breaker") as CubeBreaker
			if rule == null:
				return
			await _until(func() -> bool: return rule.breaks_in() >= 0.0, 150.0)
			at = _raised_gate_at(d)
			await _banners_out()
		"gaze":
			var rule := d.rule(&"gaze") as CubeGaze
			if rule == null:
				return
			await _until(func() -> bool: return d.marchers().size() >= 4, 30.0)
			await _pass(3.0)
			await _banners_out()
			var men := d.marchers()
			if men.size() >= 2:
				# A witness at his side, so the death is seen for certain.
				men[1].ground_pos = d.snap(men[0].ground_pos + Vector2(1.0, 0.0))
				rule.value = CubeGaze.FULL - CubeGaze.SEEN
				d.crowd._field.kill(men[0], &"smite")
	_cube_look_at(at)
	await _pass(_cube_hold(1.0))


## Waits until the HUD's banners are gone, so a photograph is not covered (bounded in frames).
func _banners_out() -> void:
	for _frame in 1200:
		if _mission._hud.banners().is_empty():
			break
		await get_tree().process_frame


## _cube_look(), the camera on `at` when --cube-look names no point.
func _cube_look_at(at: Vector2) -> void:
	_cube_look()
	if Battlefield.arg_value(OS.get_cmdline_user_args(), "--cube-look") == "":
		_mission._bf.camera.position = Iso.ground_to_screen(at).round()


## The middle of the last raised gate, the tree with none up.
func _raised_gate_at(d: CubeDirector) -> Vector2:
	var at := d.maze.tree_at()
	for i in d.raised.size():
		if d.raised[i]:
			at = d.maze.slots()[i].at
	return at


## The seconds a Cube clip holds (dev only, --cube-hold=N), `usual` without the flag.
func _cube_hold(usual: float) -> float:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--cube-hold="):
			return float(arg.trim_prefix("--cube-hold="))
	return usual


## The Cube art round's look photographs (dev only): --dev-zoom=Z and --cube-look=x,y (a ground point) frame any part of the chamber.
func _cube_look() -> void:
	var args := OS.get_cmdline_user_args()
	_mission.apply_dev_zoom()
	var look := Battlefield.arg_value(args, "--cube-look")
	if look != "":
		var xy := look.split(",")
		_mission._bf.camera.position = Iso.ground_to_screen(Vector2(float(xy[0]), float(xy[1]))).round()


## The game's seconds pass (frames, so a fixed-fps capture counts game time) with the nodes alive.
## --shots=<name>:<battle second>:<view>,... (capture only, with --play=crusade): photographs the Crusade War night at each battle second, the camera on <view>
## ("fight": the middle of every living figure; "host": Halcyon's marchers; "ours": our host; or "<x>x<y>" ground units), as screen_<name>.png at the play zoom
## (--dev-zoom rests it elsewhere). The shots are in time order; a shot whose second has passed is taken at once.
func _capture_shots(spec: String) -> void:
	var dir := _mission.rules().director as CrusadeDirector if is_instance_valid(_mission) and _mission.rules() != null else null
	if dir == null:
		push_error("KAK --shots needs a --play=crusade night")
		return
	for entry in spec.split(","):
		var f := entry.split(":")
		if f.size() < 3:
			continue
		var at := float(f[1])
		await _until(func() -> bool: return dir.elapsed >= at or dir.phase != CrusadeDirector.Phase.BATTLE, at + 60.0)
		var ground := dir.focus_at(f[2])
		if ground != Vector2.INF:
			_mission.look_at_ground(ground)
		await _pass(0.3)
		await _capture("screen_%s.png" % f[0])


func _pass(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Stages a soldier duty's photograph (soldier duties Task 9): the night is up and its intro skipped, and the duty is begun through the
## crowd's own calls; men are set down on the spots the duty sent them to, as its tests do, and the duty's own code draws the rest.
func _stage_duty(show: String) -> void:
	await _until(func() -> bool: return _mission.started(), 10.0)
	_mission.skip_intro()
	_mission.apply_dev_zoom()
	if not is_instance_valid(_mission._hud) or _mission._crowd == null:
		return
	for _frame in 1200:
		if _mission._hud.banners().is_empty():
			break
		await get_tree().process_frame
	var crowd: Crowd = _mission._crowd
	var field: EnemyField = _mission._bf.ctx.field
	var jobs := crowd.guard_jobs
	if jobs == null or crowd.guard == null or crowd.gate_check == null:
		return  # a pocket has no town duty to stage
	match show:
		"duty-guard":
			crowd.rally()
			await _pass(1.0)
			for p in crowd.soldiers:
				var slot: Vector2 = crowd.guard.slot_of(p)
				if slot != Vector2.INF:
					_put(p, slot)
			_look_at(City.current().citadel_origin())
			await _pass(1.5)
		"duty-beat":
			await _pass(30.0)
			var pair := _beat_pair(crowd)
			if pair.size() == 2:
				_look_at((pair[0].ground_pos + pair[1].ground_pos) * 0.5)
		"duty-corpse":
			await _pass(2.0)
			var pair := _beat_pair(crowd)
			if pair.size() < 2:
				return
			for p in pair:
				_put(p, p.post)
			var dir: Vector2 = pair[0].ground_pos - pair[1].ground_pos
			dir = dir.normalized() if dir.length() > 0.01 else Vector2.LEFT
			var at: Vector2 = _mission._grid.nearest_walkable(pair[0].ground_pos + dir * 3.0)
			for c in crowd.citizens:
				if is_instance_valid(c) and c.is_alive():
					c.ground_pos = at
					c.inside = false
					field.kill(c, &"mob")
					break
			var job := await _await_job(jobs, GuardJobs.Kind.CORPSE, 2)
			if job == null:
				return
			for p: Person in job.crew:
				_put(p, job.data.spot if p == job.data.inspector else p.anchor)
			for _frame in 600:
				if int(job.data.phase) == CorpseDuty.INSPECT_PHASE:
					break
				await get_tree().process_frame
			await _pass(0.3)
			_look_at(job.data.spot)
		"duty-cordon":
			await _pass(2.0)
			var yard: Vector2 = City.current().landmark(&"barracks_yard").get_center()
			var house: Structure = null
			for s in _mission._bf.ctx.env.structures():
				if s.role != &"house" or s.destroyed or not s.leaves_ruin() or not FireManager.burns(s) or crowd.piles.cells_for(s).is_empty():
					continue
				if house == null or s.center().distance_to(yard) < house.center().distance_to(yard):
					house = s
			if house == null:
				return
			crowd.fires.ignite(house, 0.5)
			crowd.fires.fires[house].intensity = 0.05
			crowd.fires.douse(house)
			var job := await _await_job(jobs, GuardJobs.Kind.CORDON, 2)
			if job == null:
				return
			for _frame in 300:
				for p: Person in job.crew:
					if job.data.at_end.has(p):
						_put(p, job.data.at_end[p])
				if bool(job.data.begun):
					break
				await get_tree().process_frame
			await _pass(0.5)
			_look_at(house.center())
		"duty-sweep":
			await _pass(2.0)
			var districts: Array = City.current().districts()
			var best := 0
			var best_n := -1
			for i in districts.size():
				var n := 0
				for s in _mission._bf.ctx.env.structures():
					if s.kind == Structure.Kind.HOUSE and not s.destroyed and (districts[i] as Rect2).has_point(s.center()):
						n += 1
				if n > best_n:
					best_n = n
					best = i
			var at: Vector2 = _mission._grid.nearest_walkable((districts[best] as Rect2).get_center())
			for c in crowd.citizens:
				if is_instance_valid(c) and c.is_alive():
					_put(c, at + Vector2(1.5, 0.0))
					c.inside = false
					c.mind = Person.Mind.CALM
					break
			var points: Array[Vector2] = [at]
			crowd.danger_landed.emit("show", points, 1.0)
			var job := await _await_job(jobs, GuardJobs.Kind.SWEEP, SweepDuty.CREW)
			if job == null:
				return
			for p: Person in job.crew:
				_put(p, job.data.at_spot[p])
			await _pass(0.5)
			var lead: Person = job.crew[0]
			_look_at(lead.ground_pos)
		"duty-gate":
			await _pass(2.0)
			crowd.alarms.stage = AlarmManager.Stage.LOCAL_EMERGENCY  # the gate check and its tag are live only from here
			var gate: Structure = null
			for g in crowd._town.gates:
				if is_instance_valid(g) and not g.destroyed and g.walkable:
					for p in crowd.gate_check.checkers(g):
						if p.corps == Person.Corps.NONE:
							gate = g
							break
				if gate != null:
					break
			if gate == null:
				return
			var out := Crowd.outward_of(gate)
			var mouth: Vector2 = gate.center() - out * (absf(gate.footprint.size.dot(out)) * 0.5 + Crowd.GATE_DOOR)
			var walkers: Array[Person] = []
			for c in crowd.citizens:
				if walkers.size() < 2 and is_instance_valid(c) and c.is_alive() and not c.night_indoors:
					walkers.append(c)
			for k in walkers.size():
				walkers[k].inside = false
				walkers[k].visible = true
				walkers[k].mind = Person.Mind.CALM
				_put(walkers[k], mouth - out * (1.0 + 0.4 * float(k)))
			await _pass(3.5)
			for p in crowd.gate_check.checkers(gate):
				if p.corps == Person.Corps.NONE and jobs.kind_of(p) == GuardJobs.Kind.GATE:
					_put(p, p.anchor)
			if not walkers.is_empty():
				_put(walkers[0], mouth - out * 0.8)
			_look_at(mouth)
			await _pass(0.3)
		"duty-escort":
			await _pass(2.0)
			crowd.alarms.stage = AlarmManager.Stage.CITY_EMERGENCY
			crowd._on_stage(AlarmManager.Stage.CITY_EMERGENCY, "show")
			var by := {}
			for p in crowd.citizens:
				if is_instance_valid(p) and p.profile != null and not p.night_indoors:
					var list: Array = by.get(p.profile.family, [])
					list.append(p)
					by[p.profile.family] = list
			var keys := by.keys()
			keys.sort()
			for fam in keys:
				var members: Array = by[fam]
				var home: Vector2 = (members[0] as Person).profile.home
				var shelter: Structure = crowd.shelters.nearest_with_room(home, ShelterEscort.SHELTER_REACH, members.size())
				var d: float = shelter.distance_to(home) if shelter != null else INF
				if shelter == null or d > 8.0 or d < 2.0:
					continue
				for p: Person in members:
					p.inside = false
					p.visible = true
					p.mind = Person.Mind.REGROUP
					_put(p, home)
					p.anchor = home
				var job := await _await_job(jobs, GuardJobs.Kind.SHELTER, 2)
				if job == null:
					continue
				for m: Variant in job.crew:
					if is_instance_valid(m):
						_put(m as Person, (m as Person).anchor)
				await _pass(0.5)
				_look_at(home)
				break


## The job of `kind` once it has `crew` men (a frame at a time, at most 20 s), or null.
func _await_job(jobs: GuardJobs, kind: int, crew: int) -> GuardJobs.Job:
	for _frame in 1200:
		for j in jobs.live(kind):
			if j.crew.size() >= crew:
				return j
		await get_tree().process_frame
	return null


## A pair of ordinary street-beat men (one beat, both corps NONE), or empty.
func _beat_pair(crowd: Crowd) -> Array[Person]:
	var by := {}
	for e in crowd._beats:
		if is_instance_valid(e[0]):
			var men: Array = by.get(e[3], [])
			men.append(e[0])
			by[e[3]] = men
	var out: Array[Person] = []
	for k in by:
		var men: Array = by[k]
		if men.size() == 2 and men.all(func(p: Person) -> bool: return p.corps == Person.Corps.NONE):
			out.assign(men)
			break
	return out


## Puts `p` down at `at` as his walk would have brought him (the tests' Kit.arrive()): standing there, no goal and no path left.
func _put(p: Person, at: Vector2) -> void:
	p.ground_pos = at
	p._goal = Vector2.INF
	p._path = PackedVector2Array()


## The camera rests on the ground point `at` (a staged Hunt photograph looks at what it stages).
func _look_at(at: Vector2) -> void:
	if is_instance_valid(_mission) and _mission._bf != null:
		_mission._bf.camera.position = Iso.ground_to_screen(at).round()


## Stages a Lantern Hunt photograph past its intro (god P5, Task 14): the director's own paths. The mission is up and
## started and its opening banners are gone (the caller waited them out); the `-start` shots need nothing more.
func _stage_hunt(show: String) -> void:
	await _until(func() -> bool: return _mission.started(), 10.0)
	if _mission.rules() == null or not is_instance_valid(_mission._hud):
		return
	var dir: Variant = _mission.rules().director
	match show:
		"hide_faithful-trail":
			# The search reaches the north-west household's house after the household is out: it takes up the trail (MS §2).
			var d := dir as HideFaithfulDirector
			d._come_out(0)
			await get_tree().create_timer(EscortDirector.TICK * 2.0).timeout
			d._search_at = 1
			var door: Vector2 = d._search[1].door
			for k in d.inquisitors.size():
				if d.inquisitors[k] is Person and is_instance_valid(d.inquisitors[k]):
					_put(d.inquisitors[k] as Person, door + Vector2(float(k), 0.0))
			var h: ExodusDirector.Household = d.households[0]
			for k in h.members.size():
				var c: EscortDirector.Charge = h.members[k]
				if is_instance_valid(c.man):
					_put(c.man as Person, door + Vector2(0.0, 12.0 + 0.5 * float(k)))
			_look_at(door)
			await get_tree().create_timer(EscortDirector.TICK * 3.0).timeout
		"hide_faithful-broken":
			# Every soldier of the watch struck down while the second household waits: the watch is broken and it sets out (Task 17, ruling P5-T17-R1).
			var d := dir as HideFaithfulDirector
			for v: Variant in d._soldiers():
				if v is Person and is_instance_valid(v):
					d.crowd._field.kill(v as Person, &"doom")
			_look_at((d.households[1] as ExodusDirector.Household).door)
			await get_tree().create_timer(EscortDirector.TICK * 3.0).timeout
		"hide_faithful-march":
			# A patrol soldier seizes the lamp of the first household: the march to the Temple counts down on his tag and the strip (Task 17, ruling
			# P5-T17-R2).
			var d := dir as HideFaithfulDirector
			d._come_out(0)
			await get_tree().create_timer(EscortDirector.TICK * 2.0).timeout
			var lead := d.lamp(0)
			var soldier: Variant = d.patrols[0][0] if not d.patrols.is_empty() else null
			if lead != null and soldier is Person and is_instance_valid(soldier):
				_put(soldier as Person, (lead.man as Person).ground_pos + Vector2(1.0, 0.0))
				(soldier as Person).send_to_post((soldier as Person).ground_pos)
				_look_at((lead.man as Person).ground_pos)
			await get_tree().create_timer(EscortDirector.TICK * 6.0).timeout
		"silence_witness-relay":
			# The first witness killed in sight of his mates: one of them runs on (MS §3).
			var d := dir as SilenceWitnessDirector
			d._send(0)
			await get_tree().create_timer(SilenceWitnessDirector.SW_OUT_PAUSE + WarningDirector.RETARGET + 1.0).timeout
			var r := d.ringers[0] as WitnessDirector
			if is_instance_valid(r.messenger):
				_look_at(r.messenger.ground_pos)
				d.crowd._field.kill(r.messenger, &"doom")
			await get_tree().create_timer(1.0).timeout
		"expel_inquisitor-captain":
			# The captain out on his round, set down at his first leg (MS §4).
			var d := dir as ExpelInquisitorDirector
			var q := d.captain()
			d._set_out(q)
			if is_instance_valid(q.target):
				_put(q.target, d.hide_door)
			_look_at(d.hide_door)
			await get_tree().create_timer(1.5).timeout
		"break_hunt-taken":
			# The first standard's bearer at his house's door: the house is taken (MS §5).
			var d := dir as BreakHuntDirector
			d._raise(0)
			await get_tree().create_timer(BreakHuntDirector.TICK * 2.0).timeout
			var b := d.bearer(0)
			if b != null:
				_put(b, (d.house_doors[d._dest[0]] as Vector2) + Vector2(0.0, 0.9))
				_look_at(d.house_doors[d._dest[0]])
			await get_tree().create_timer(BreakHuntDirector.TICK * 3.0).timeout
		"face_halcyon-pyre":
			# The first procession's believer bound to the stake (MS §6).
			var d := dir as FaceHalcyonDirector
			d._come_out(0)
			await get_tree().create_timer(FaceHalcyonDirector.FH_FORM + 1.0).timeout
			var pr: FaceHalcyonDirector.Procession = d.procs[0]
			var at := d.pyre_at + Vector2(0.0, 1.0)
			_put(pr.charge.man as Person, at)
			pr.trail = []
			for k in range(12, -1, -1):
				pr.trail.append(at + Vector2(-0.5 * float(k), 0.0))
			pr.places = d._file_places(pr, at)
			for k in pr.escorts.size():
				if MissionDirector._alive(pr.escorts[k]):
					_put(pr.escorts[k] as Person, pr.places[k])
			_look_at(at)
			await get_tree().create_timer(FaceHalcyonDirector.TICK * 3.0).timeout


func _on_prepare_action(what: String, prep: PrepareScreen) -> void:
	if _between_acts:
		# The re-draft between acts (v0.09): BEGIN carries the night on, Back returns to the interlude -- but not once
		# BEGIN's fade is under way: Back, then Missions from the interlude, would free the night it is carrying on.
		if _fading:
			return
		if what == "manifest":
			if _in_endless and not prep.read_only and prep.draft.picks.is_empty():
				prep.refuse(PrepareScreen.REFUSE_EMPTY)  # as the button does (pre-flight R2)
				return
			loadout = GodNight.night_loadout(god) if prep.read_only else prep.draft.picks  # a gauge night brings the whole tree
			if not _in_campaign and not _in_endless:
				levels = prep.draft.levels.duplicate()
				if is_instance_valid(_mission):
					_mission.levels = levels.duplicate()  # the next act's Rules read them (god P1, pre-flight G1)
			if not _in_endless:  # the god's draft is not the board's: only the god's file is written (pre-flight R1)
				save.remember_loadout(mission_id, loadout)
				save.save_to(save_path)
			on_action("prepare:begin")
		elif what == "back":
			go_to(Screen.INTERLUDE)
		return
	if what == "back" and _in_campaign:
		on_action("prepare:campaign")
		return
	if _in_endless:
		# Endless Night's Prepare (god P1): back to the hub is free (nothing started); a draft's MANIFEST needs a pick (pre-flight R2), a gauge
		# night's DESCEND none (the whole tree goes); it writes no save of the board's (R1): the god's file banks what was cast.
		if what == "back":
			on_action("prepare:hub")
		elif what == "manifest":
			if prep.draft.picks.is_empty() and not prep.read_only:
				prep.refuse(PrepareScreen.REFUSE_EMPTY)
				return
			loadout = GodNight.night_loadout(god) if prep.read_only else prep.draft.picks
			on_action("prepare:manifest")
		return
	if what == "manifest":
		loadout = prep.draft.picks
		levels = {} if _in_campaign else prep.draft.levels.duplicate()  # kept for Again and Restart, never saved (ruling P13)
		if not _in_campaign:
			save.remember_loadout(mission_id, loadout)
		save.difficulty = prep.difficulty
		save.save_to(save_path)
	on_action("prepare:" + what)


## A key press as the player would make it, for FLOW's real-input checks (v0.11.1).
func _flow_key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = true
	return e


## Options' "Show tips again" (F21): every card unseen, ever and for the god open when it is asked (Tips.show_again reads `god` then).
func _tips_reset() -> Callable:
	return func() -> void: Tips.show_again(god)


func _open_pause() -> void:
	if is_instance_valid(_pause) or not is_instance_valid(_mission):
		return
	_mission.set_frozen(true)
	_mission.set_pause_hidden(true)
	_pause = PauseMenu.new()
	_pause.name = "Pause"
	add_child(_pause)
	if _remembering != "":
		_pause.setup(false, settings, settings_path, false, false, true, _tips_reset())  # Resume and Leave only; nothing is at stake
		UiSound.play(&"ui_pause")
		Music.set_ducked(true)
		_pause.action.connect(_on_pause_action)
		return
	if _in_endless and god != null and god.in_night != "" and String(GodNight.hunt_for(god).get("id", "")) == mission_id:
		_pause.hunt_stake = GodNight.hunt_stake(god)  # the Hunt: Abandon says what the Lantern would seal (god P2, Ruling P2-11)
	if _in_endless and god != null:
		_pause.notice = god.notice  # the lost-night confirm states the rise it will really cause (god P2 fix wave, M2)
	# Endless Night's menu (god P1, Ruling P9): no Restart, no Change powers, and Abandon night, which says whether it costs the night.
	PauseMenu.wire_crusade(_pause, god, mission_id, _in_endless)  # the crusade: Abandon says what the town falls to (CW7)
	_pause.rite = _in_endless and god != null and GodNight.is_rite(mission_id)  # the lost-rite confirm (god P3, MS §1)
	_pause.setup(_in_campaign, settings, settings_path, _in_endless, _in_endless and god != null and god.in_night != "", false, _tips_reset())
	UiSound.play(&"ui_pause")
	Music.set_ducked(true)
	_pause.action.connect(_on_pause_action)


func _close_pause() -> void:
	if is_instance_valid(_pause):
		_pause.queue_free()
	if is_instance_valid(_mission):
		_mission.set_pause_hidden(false)
	_pause = null
	get_viewport().gui_release_focus()  # v0.11.1: a clicked menu button must not keep TAB
	Music.set_ducked(false)


func _on_title_action(what: String) -> void:
	match what:
		"sandbox":
			get_tree().change_scene_to_file(SANDBOX_SCENE)
		"quit":
			get_tree().quit()
		"endless":
			# The real door into Endless Night (god T1R, D7): the tree as the player earns it, no dev fill.
			GodTree.dev_fill = false
			_endless_from = Screen.TITLE
			on_action("title:endless")
		"campaign":
			# An ending not yet seen (v0.10 M5: the game quit on the last night's Results) is shown first.
			if save.campaign != null and save.campaign.ending != "" and not save.campaign.ending_seen:
				on_action("title:ending")
				return
			# A campaign that has reached its ending is over: Campaign begins a fresh one (review focus 3).
			if save.campaign == null or save.campaign.ending != "":
				save.campaign = CampaignState.new()
				save.save_to(save_path)
			on_action("title:campaign")
		_:
			on_action("title:" + what)


## True when `p`'s tag point lies in the middle of the HUD's view, clear of its corner plates (the Suspicion thought photograph).
func _show_in_middle(p: Person) -> bool:
	var at := Hud.tag_point(MapTag.person(p, Color.WHITE), _mission._hud._world_xf())
	var view: Vector2 = _mission._hud._view()
	return Rect2(view * Vector2(0.3, 0.4), view * Vector2(0.4, 0.3)).has_point(at)


## One frame of the root to res://captures/<file_name>: window-sized (the root draws at full resolution), the same shape as the
## battlefield's captures, so they sit next to each other.
func _capture(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var dir := ProjectSettings.globalize_path("res://captures")
	DirAccess.make_dir_recursive_absolute(dir)
	img.save_png(dir.path_join(file_name))
	print("captured ", dir.path_join(file_name), " root ", get_tree().root.size, " area ", UiScale.area(), " img ", img.get_size())


## Descend transition dev hook: `--show=prepare-endless --descend-real=<night|day>` plays the REAL way into a God Night -- the fixture god's
## Prepare (its night stepped until the roll gives that look), then DESCEND as the button sends it -- and quits a few seconds after the
## landing; the log has descend_build_ms (add --no-mission-prewarm to build without MissionPrewarm). `--capture-descend-real=<night|day>`
## does the same and writes the transition's frames (DescendTransition.capture_dir), a 480x270 copy of every frame (strip_*.png, to look for
## a flash between beats) and three full frames after the landing to res://captures/descend_real/<look>/. The --show test files only.
func _descend_real(which: String, capture: bool) -> void:
	var want := Town.Look.DAY if which == "day" else Town.Look.NIGHT
	for _n in 64:
		if GodNight.look_for(god, mission_id) == want:
			break
		god.night += 1
	_write_god()
	go_to(Screen.PREPARE)
	await get_tree().create_timer(1.0).timeout
	var dir := ProjectSettings.globalize_path("res://captures/descend_real/%s/" % which)
	var frames := [0]
	var strip := func() -> void:
		frames[0] += 1
		var img := get_viewport().get_texture().get_image()
		if img != null and not img.is_empty():
			img.resize(480, 270, Image.INTERPOLATE_BILINEAR)
			img.save_png(dir.path_join("strip_%04d.png" % frames[0]))
	if capture:
		DirAccess.make_dir_recursive_absolute(dir)
		var ignore := FileAccess.open(dir.path_join("../.gdignore"), FileAccess.WRITE)  # hundreds of frames: never imported
		if ignore != null:
			ignore.close()
		_transition.capture_dir = dir
		_transition.capture_prefix = which
		RenderingServer.frame_post_draw.connect(strip)
	var prep := _screen_node as PrepareScreen
	print("descend real: %s, %s (%s), night %d" % [which, mission_id, prep.mission.name if prep != null else "?", god.night])
	if prep != null:
		prep.action.emit("manifest")
	await _until(func() -> bool: return _fading, 3.0)
	await _until(func() -> bool: return not _fading, 40.0)
	print("descend real: landed, frozen=%s, ui shown=%d" % [is_instance_valid(_mission) and _mission.process_mode == Node.PROCESS_MODE_DISABLED,
		mission_ui_shown(_mission).size()])
	var waited := 0.0
	for at: float in [0.05, 1.0, 2.5]:
		await get_tree().create_timer(at - waited).timeout
		waited = at
		if capture:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(dir.path_join("%s_landed_%04d.png" % [which, roundi(at * 100.0)]))
	if capture:
		RenderingServer.frame_post_draw.disconnect(strip)
		_transition.capture_dir = ""
		print("descend real: frames in ", dir)


## Stop any interface sound still ringing (the win/lose stings run past 2 seconds) and let the audio thread
## actually release its playback before the process ends -- the same wait Battlefield.quit() gives the
## mission's own Sfx pool, so a scripted --capture or --flow-test run does not leak a live playback.
func _quit_cleanly() -> void:
	UiSound.stop_all()
	Music.stop_all()  # the battle stems loop forever and are not in either pool; stop them before the wait below
	for i in 3:
		await get_tree().process_frame
	OS.delay_msec(150)
	await get_tree().process_frame
	Sfx.clear_cache()
	get_tree().quit()


## Longest real time one frame counts towards an _until() wait (FLOW, 2026-11-29).
const FLOW_FRAME_CAP_MS := 250


## Wait until `cond` holds or `seconds` of real time pass; true when it held. A frame counts at most FLOW_FRAME_CAP_MS: on a
## machine short of memory one frame can freeze for 6-13 s (paging, measured 2026-11-29: the fade before The Warning took 12.7 s
## in one frame, the first effect shader 6.6 s). Counted in full, that one frame used up the 10 s wait for the mission, and every
## later step failed after it. A stall is time the game could not play, so it does not count against the wait.
func _until(cond: Callable, seconds: float) -> bool:
	var budget := int(seconds * 1000.0)
	var spent := 0
	var last := Time.get_ticks_msec()
	while not cond.call():
		if spent > budget:
			return false
		await get_tree().process_frame
		var now := Time.get_ticks_msec()
		var frame := now - last
		last = now
		spent += mini(frame, FLOW_FRAME_CAP_MS)
		if frame > FLOW_FRAME_CAP_MS:
			print("FLOW note: one frame stalled %d ms (machine short of memory?); not counted against the wait" % frame)
	return true


## Waits out the mission's intro (FLOW). Any intro -- a tour (v0.10 M6) or a sweep with the prayers' hold (v0.11.1) -- is skipped
## at once, as a player would.
func _past_intro() -> void:
	if is_instance_valid(_mission) and _mission.in_intro():
		_mission.skip_intro()
	await _until(func() -> bool: return not _mission.in_intro(), 5.0)


## The whole screen flow, driven without a mouse -- the part nobody could click through while it was being
## built. One FLOW line per step, then one FLOW result line:
##   /f/Godot/Godot_v4.7.2-stable_win64_console.exe --path . --scene res://scenes/game.tscn -- --flow-test
func _flow_test() -> void:
	var fails: Array[String] = []
	var count := [0]
	var step := func(ok: bool, what: String) -> void:
		count[0] += 1
		print("FLOW %s %s" % ["ok  " if ok else "FAIL", what])
		if not ok:
			fails.append(what)
	# Loaded here, not preloaded: only a scripted run from the project needs the tests' folder.
	var errors: Logger = load("res://tests/script_error_log.gd").new()
	OS.add_logger(errors)
	var four := PackedStringArray(["heaven", "tsunami", "cinder", "nova"])

	step.call(screen == Screen.TITLE and _screen_node is TitleScreen, "the game opens on the title")
	step.call((_screen_node as TitleScreen)._menu.items.size() == 5 and String((_screen_node as TitleScreen)._menu.items[2].action) == "options",
		"the title's third row is Options")
	step.call(Music.current() == &"theme", "the title plays the theme")
	# The title's first frames compile its shaders, which can take seconds; let them pass before anything is timed.
	await get_tree().process_frame
	await get_tree().process_frame
	await _flow_part(step, errors, _flow_title_endless)
	on_action("title:play")
	step.call(screen == Screen.BOARD and _screen_node is MissionBoard, "Play opens the mission board")
	step.call(Music.current() == &"theme", "the board plays the theme")
	await _flow_part(step, errors, _flow_board)
	await _flow_part(step, errors, _flow_ascend)
	await _flow_part(step, errors, _flow_results)
	await _flow_part(step, errors, _flow_tier1)
	await _flow_part(step, errors, _flow_tier2)
	await _flow_part(step, errors, _flow_info_pause)
	await _flow_part(step, errors, _flow_tier3)
	await _flow_part(step, errors, _flow_tier4)
	await _flow_part(step, errors, _flow_tier5)
	await _flow_part(step, errors, _flow_dev_town)
	await _flow_part(step, errors, _flow_endless)
	await _flow_part(step, errors, _flow_tutorial)
	await _flow_part(step, errors, _flow_world)
	await _flow_part(step, errors, _flow_lantern)
	await _flow_part(step, errors, _flow_rite)
	await _flow_part(step, errors, _flow_higher_rite)
	_veteran()
	(_screen_node as MissionBoard).choose(MissionBook.LAST_JUDGEMENT)
	step.call(screen == Screen.PREPARE and _screen_node is PrepareScreen
		and (_screen_node as PrepareScreen).mission.id == MissionBook.LAST_JUDGEMENT
		and mission_id == MissionBook.LAST_JUDGEMENT and save.last_mission == MissionBook.LAST_JUDGEMENT,
		"picking Last Judgement opens its draft, and the save remembers the pick")
	var prep: PrepareScreen = _screen_node
	prep.draft.preselect(four)
	_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return screen == Screen.MISSION and is_instance_valid(_mission) and _mission.started(), 5.0)
	step.call(screen == Screen.MISSION and is_instance_valid(_mission), "MANIFEST starts a mission")
	step.call(loadout == four and save.loadout_for(mission_id) == four, "the drafted four are the loadout, and are saved")

	# The intro holds the clock, then lets it run.
	if not _mission.started():
		await _mission.prewarmed
	await get_tree().process_frame
	step.call(_mission.in_intro(), "the mission opens with its intro")
	var clock0 := _mission.rules().time_left
	await get_tree().create_timer(Mission.INTRO_SECONDS * 0.5).timeout
	step.call(_mission.rules().time_left == clock0, "the clock waits during the intro (%.2f)" % _mission.rules().time_left)
	# v0.11.1: a night that heard wishes ends its sweep on the prayers' hold (Mission.PRAYERS_SECONDS), which waits for the opening
	# banners to go: so wait for the hold and then for the intro to land, not for a fixed time.
	var prayed := _mission.descent() != null and not _mission.descent().wishes.is_empty()
	if prayed:
		var prays := await _until(func() -> bool: return _mission._hud.praying, Mission.INTRO_SECONDS + 15.0)
		step.call(prays and _mission.rules().time_left == clock0 and _mission._hud.banners().is_empty(),
			"the sweep ends on the town's prayers, the clock still waiting")
	await _until(func() -> bool: return not _mission.in_intro(), Mission.PRAYERS_SECONDS + 5.0)
	await get_tree().create_timer(1.0).timeout
	var running := _mission.rules().time_left
	step.call(not _mission.in_intro() and running < clock0, "after the intro the clock runs (%.2f)" % running)
	step.call(_fader.is_clear(), "the fade has cleared once the mission is up")
	step.call(Music.current() == &"battle", "the mission plays the battle")

	# Pause freezes the mission; Resume gives the same one back.
	var first := _mission
	_open_pause()
	var paused_at := _mission.rules().time_left
	await get_tree().create_timer(1.0).timeout
	step.call(is_instance_valid(_pause) and _mission.rules().time_left == paused_at,
		"pause stops the clock (%.2f -> %.2f)" % [paused_at, _mission.rules().time_left])
	# v0.11.2: Options is the pause menu's second row; its panel opens over the menu, lifts the duck, and Esc closes the panel only.
	step.call(_pause._menu.items.size() == 6 and String(_pause._menu.items[1].action) == "options", "the pause menu's second row is Options")
	_pause._open_options()
	step.call(_pause.options_open() and (not Music.is_ducked() or DisplayServer.get_name() == "headless"),
		"Options opens over the pause menu and lifts the music's duck")
	Input.parse_input_event(_flow_key(KEY_ESCAPE))
	await get_tree().process_frame
	await get_tree().process_frame
	step.call(is_instance_valid(_pause) and not _pause.options_open() and _mission.rules().time_left == paused_at,
		"Esc closes the panel and does not resume")
	step.call(Music.is_ducked() or DisplayServer.get_name() == "headless", "and the pause duck is back")
	on_action("pause:resume")
	step.call(_mission == first and not is_instance_valid(_pause), "Resume gives back the same mission")
	await get_tree().create_timer(0.5).timeout
	step.call(_mission.rules().time_left < paused_at, "and its clock runs on (%.2f)" % _mission.rules().time_left)

	# The legend of marks (v0.11.1, spec §4): H opens it and the night waits; R does nothing under it; Esc closes it and does not
	# open the pause menu. Real key events, so the panel's own handling (and the mission's) is the path under test.
	var legend_rules := _mission.rules()
	Input.parse_input_event(_flow_key(KEY_H))
	await get_tree().process_frame
	await get_tree().process_frame
	var legend_at := _mission.rules().time_left
	step.call(_mission.legend_open() and _mission.process_mode == Node.PROCESS_MODE_DISABLED, "H opens the legend and the night waits")
	Input.parse_input_event(_flow_key(KEY_R))
	await get_tree().create_timer(1.0).timeout
	step.call(_mission.rules() == legend_rules and _mission.rules().time_left == legend_at,
		"R does nothing under the legend, and its clock waits (%.2f -> %.2f)" % [legend_at, _mission.rules().time_left])
	Input.parse_input_event(_flow_key(KEY_ESCAPE))
	await get_tree().process_frame
	await get_tree().process_frame
	step.call(not _mission.legend_open() and not is_instance_valid(_pause) and _mission.process_mode == Node.PROCESS_MODE_INHERIT,
		"Esc closes the legend and opens no pause menu")
	await get_tree().create_timer(0.5).timeout
	step.call(_mission.rules().time_left < legend_at, "and the night runs on (%.2f)" % _mission.rules().time_left)

	# The clock running out ends it on the Results screen, over the frozen mission.
	_mission.rules().time_left = 0.01
	var reached := await _until(func() -> bool: return screen == Screen.RESULTS, 5.0)
	step.call(reached, "the ending plays out before the results (slow motion, %.1f s)" % Mission.ENDING_SECONDS)
	step.call(screen == Screen.RESULTS and _screen_node is ResultsScreen, "the mission ends on the results")
	step.call(is_instance_valid(_mission) and _mission.process_mode == Node.PROCESS_MODE_DISABLED,
		"drawn over the frozen mission")
	step.call(String(result.get("reason", "")) == "timeout" and not bool(result.get("won", true)),
		"reported as a loss on the clock (%s)" % result.get("reason", "?"))

	# Replay is a fresh mission with the same four.
	on_action("results:replay")
	await _until(func() -> bool: return screen == Screen.MISSION and is_instance_valid(_mission) and _mission.started(), 5.0)
	step.call(screen == Screen.MISSION and is_instance_valid(_mission) and _mission != first, "Replay starts a fresh mission")
	step.call(loadout == four, "with the same four powers")

	# Pause, then Change powers: the draft, with the four preselected, and nothing left of the mission.
	if not _mission.started():
		await _mission.prewarmed
	_open_pause()
	on_action("pause:change")
	await get_tree().process_frame
	step.call(screen == Screen.PREPARE and _screen_node is PrepareScreen, "Change powers opens the draft")
	step.call(_screen_node is PrepareScreen and (_screen_node as PrepareScreen).draft.picks == four,
		"with the four preselected")
	step.call(not is_instance_valid(_pause) and not is_instance_valid(_mission), "and the pause menu and mission are gone")
	on_action("prepare:back")
	step.call(screen == Screen.BOARD and _screen_node is MissionBoard, "Back from the draft returns to the board")

	# Pause, then Missions: the board, with nothing left of the mission. The Replay's fade-in is still running this
	# soon after it (no player is this quick): the MANIFEST below is kept until it ends, then runs (v0.08.2; before,
	# it was dropped, and this test waited the fade out first).
	(_screen_node as MissionBoard).choose(MissionBook.LAST_JUDGEMENT)
	var during_fade := _fading_in
	_on_prepare_action("manifest", _screen_node as PrepareScreen)
	step.call(during_fade and _mission_queued and screen == Screen.PREPARE,
		"a MANIFEST during the Replay's fade-in is kept for when it ends (fading in: %s)" % during_fade)
	await _until(func() -> bool: return screen == Screen.MISSION and is_instance_valid(_mission) and _mission.started(), 5.0)
	step.call(screen == Screen.MISSION and is_instance_valid(_mission) and loadout == four, "the board, the draft and MANIFEST again")
	_open_pause()
	on_action("pause:missions")
	await get_tree().process_frame
	step.call(screen == Screen.BOARD and _screen_node is MissionBoard, "Missions from the pause menu opens the board")
	step.call(not is_instance_valid(_pause) and not is_instance_valid(_mission), "and the pause menu and mission are gone")

	# The board's Warning (v0.11 M1): three stars; all three stopped holds the night, and ascending ends it, won. Its default
	# loadout is manifested; the result is unscored (spec §7.3: the omen fading no longer wins), and Missions goes back to the board.
	var kit := MissionBook.warning().default_loadout
	(_screen_node as MissionBoard).choose(MissionBook.WARNING)
	step.call(screen == Screen.PREPARE and _screen_node is PrepareScreen
		and (_screen_node as PrepareScreen).mission.id == MissionBook.WARNING and mission_id == MissionBook.WARNING,
		"picking The Warning opens its draft")
	(_screen_node as PrepareScreen).draft.preselect(kit)
	_on_prepare_action("manifest", _screen_node as PrepareScreen)
	await _until(func() -> bool: return screen == Screen.MISSION and is_instance_valid(_mission) and _mission.started(), 5.0)
	step.call(screen == Screen.MISSION and is_instance_valid(_mission) and loadout == kit
		and _mission.rules().mission.id == MissionBook.WARNING,
		"MANIFEST starts The Warning with its default loadout (%s)" % ",".join(loadout))
	await _past_intro()
	for w: WarningDirector in (_mission.rules().director as StarfallDirector).stars:
		w.warning_dead = true
	await _until(func() -> bool: return _mission.rules().main_done, 3.0)
	_mission.ascend()
	var faded := await _until(func() -> bool: return screen == Screen.RESULTS, 6.0)
	step.call(faded and _screen_node is ResultsScreen and String(result.get("reason", "")) == "warning"
		and bool(result.get("won", false)) and not result.has("score") and result.has("descend"),
		"stopping the three warnings and ascending wins the board's Warning (%s)" % result.get("reason", "?"))
	on_action("results:missions")
	await get_tree().process_frame
	step.call(screen == Screen.BOARD and _screen_node is MissionBoard and not is_instance_valid(_mission),
		"Missions from the results returns to the board")

	# A restart during the ending's slow motion (v0.09): the old ending lets go without reporting, so the mission now
	# running is not cut short by the one before it, and time runs at normal speed again.
	(_screen_node as MissionBoard).choose(MissionBook.WARNING)
	_on_prepare_action("manifest", _screen_node as PrepareScreen)
	await _until(func() -> bool: return screen == Screen.MISSION and is_instance_valid(_mission) and _mission.started(), 5.0)
	await _past_intro()
	_mission.rules().time_left = 0.01
	var ending := await _until(func() -> bool: return _mission._ending, 3.0)
	var ended := _mission.rules()
	_mission.start(loadout, Time.get_ticks_usec())  # what the R key does
	var cut := await _until(func() -> bool: return screen != Screen.MISSION, Mission.ENDING_SECONDS + 3.0)
	step.call(ending and not cut and screen == Screen.MISSION and _mission.rules() != ended and not _mission._ending
		and Engine.time_scale == 1.0,
		"a restart during the ending is not ended by it (%s, time scale %.2f)" % [Screen.keys()[screen], Engine.time_scale])
	_open_pause()
	on_action("pause:missions")
	await get_tree().process_frame
	await _flow_part(step, errors, _flow_night)
	(_screen_node as MissionBoard).action.emit("back")
	step.call(screen == Screen.TITLE and _screen_node is TitleScreen, "Back from the board returns to the title")
	step.call(Engine.time_scale == 1.0, "and time runs at normal speed")

	await _flow_part(step, errors, _flow_campaign)
	await _flow_part(step, errors, _flow_tour)

	_flow_errors(step, errors, "the end of the run")
	OS.remove_logger(errors)
	print("FLOW result checks=%d failures=%d %s" % [count[0], fails.size(), ", ".join(fails)])


## Plays one step function of FLOW and fails it by name when it stops before its last line or hits a script error. A script error ends only
## the function it happens in: the run goes on, and that step's checks were lost without a word (The Bell-Ringers' step, off the board since
## the Tier 2 switch). No check when all is well, as in tests/run_part.gd.
func _flow_part(step: Callable, errors: Logger, part: Callable) -> void:
	_flow_errors(step, errors, "the steps before %s" % part.get_method())
	_flow_ended = false
	await part.call(step)
	_flow_errors(step, errors, part.get_method())
	if not _flow_ended:
		step.call(false, "%s plays to its last line (it stopped early: the checks after that are lost)" % part.get_method())


## Fails the run for the script errors logged since the last call, with the first one's text (FLOW).
func _flow_errors(step: Callable, errors: Logger, where: String) -> void:
	var seen: Array = errors.call("take")
	if int(seen[0]) > 0:
		step.call(false, "no script error in %s (%d, the first: %s)" % [where, seen[0], seen[1]])


## A mission is up and started, no fade running, and it is not `other`: a Restart has built the fresh one.
func _mission_up(other: Mission) -> bool:
	var up := screen == Screen.MISSION and is_instance_valid(_mission) and _mission != other
	return up and _mission.started() and not _fading


## Waits until a Restart has put a fresh mission up in place of `old`. The lambda holds `old`'s id, not `old`: freed by the
## Restart, a captured mission is handed to the lambda as null, with a "Lambda capture ... was freed" error every frame.
func _until_restarted(old: Mission, seconds: float) -> bool:
	var old_id := old.get_instance_id() if is_instance_valid(old) else 0
	return await _until(func() -> bool: return _mission_up(null) and _mission.get_instance_id() != old_id, seconds)


## v0.11 M1 (spec §3.1-§3.2), a test mode since god P1 (spec §3, ruling C3): on a fresh save the tier board opens on Whisper, its five
## cards (a fresh save opens on its last mission's tier, Ascendance), and every tier is open -- Omen, Wrath, Reckoning and Ascendance each show their five cards with no rule line, no padlock and
## no Upgrades button, under the test header. Ends on the board, Whisper open.
func _flow_board(step: Callable) -> void:
	var board := _screen_node as MissionBoard
	# A fresh save's last mission is Last Judgement (Ascendance): with every tier open the board opens on its tab, not on Whisper's.
	step.call(board != null and board.tier == TierBook.tier_of(mission_id) and board.lock_line() == ""
		and board.header_text() == MissionBoard.TEST_HEADER and save.descend.open_tier == 1,
		"a fresh board opens on the last mission's tier (%s, tab %d) under the test header, no rule line" % [mission_id, board.tier if board != null else 0])
	board.open_tab(1)
	step.call(board.tier == 1 and Array(board.missions()) == Array(TierBook.missions(1)) and board.missions().size() == 5,
		"Whisper holds The Warning and the four new missions")
	var open_ok := true
	for tier in range(2, TierBook.NAMES.size() + 1):
		board.open_tab(tier)
		open_ok = open_ok and board.tier == tier and Array(board.missions()) == Array(TierBook.missions(tier)) \
			and board.missions().size() == 5 and board.lock_line() == ""
	step.call(open_ok and board.hit(MissionBoard.UPGRADES_RECT.get_center()) != "upgrades",
		"every tab is open on a fresh save: Omen, Wrath, Reckoning and Ascendance show five cards and no rule; no Upgrades button")
	board._unhandled_input(_flow_key(KEY_U))
	step.call(screen == Screen.BOARD and _screen_node == board and board.chosen == "", "U does nothing on the board")
	board.open_tab(1)
	_flow_ended = true


## v0.11 M1 (spec §4, §5.1, §6): The Warning from the board's card.
## - Prepare has no difficulty picker, Tier 1's 3 slots and 6 Might, no locked power (god P1: every power is open) and the level
##   picker: a click on the first slot's badge makes it L2, and MANIFEST hands the level to the night.
## - The town prays during the intro.
## - F before the main objective does nothing (review focus 4).
## - Its three warnings stopped: THE NIGHT IS YOURS, the ASCEND plate up, the clock running on.
## - F ascends to the results. Ends on the results.
func _flow_ascend(step: Callable) -> void:
	(_screen_node as MissionBoard).choose(MissionBook.WARNING)
	var prep := _screen_node as PrepareScreen
	step.call(prep != null and prep.draft.slots == 3 and prep.draft.capacity == 6 and not prep.mission.chooses_difficulty()
		and prep.draft.locked.is_empty() and prep.level_picker,
		"its Prepare: Tier 1's 3 slots and 6 Might, no difficulty, no power locked, the level picker up")
	prep.draft.preselect(MissionBook.warning().default_loadout)
	# The level picker (god P1, ruling P13): a click on the first badge makes that power L2, and the budget counts it.
	var first := prep.draft.picks[0]
	var spent := prep.draft.spent()
	prep.click(PrepareScreen.level_rect(0, prep.draft.slots).get_center())
	step.call(prep.hit(PrepareScreen.level_rect(0, prep.draft.slots).get_center()) == "level:0" and prep.draft.level_of(first) == 2
		and prep.draft.levels == {first: 2} and prep.draft.spent() == spent + PowerBook.might(first, 2) - PowerBook.might(first, 1)
		and prep.budget_text() == "%d / 3 slots   %d / 6 Might" % [prep.draft.picks.size(), prep.draft.spent()],
		"a click on the first badge makes %s L2 and the budget counts it (%s)" % [first, prep.budget_text()])
	_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return _mission_up(null), 10.0)
	await get_tree().process_frame
	step.call(levels == {first: 2} and _mission.levels == {first: 2} and _mission.rules().level_of(0) == 2 and _mission.rules().level_of(1) == 1,
		"MANIFEST hands the level to the night: Game's levels, the mission's, slot 1's rules (L%d)" % _mission.rules().level_of(0))
	var heard := _mission.descent().wishes.size() if _mission.descent() != null else 0
	# v0.11.1: the prayers plate is the intro's last hold (one message at a time), not its first frame: the tour, then the town prays.
	step.call(heard > 0 and heard <= TierBook.wishes(1) and not _mission._hud.praying and _mission._hud.intro,
		"the intro opens on its tour, not the prayers: %d wishes heard" % heard)
	var prays := await _until(func() -> bool: return _mission._hud.praying, 40.0)
	step.call(prays and _mission.in_intro() and _mission._hud.caption() == "" and _mission._hud.stack_rect() == Rect2(),
		"the town prays last in the intro, alone: no caption, no stack")
	await _past_intro()
	await _flow_info(step)
	var f := InputEventKey.new()
	f.physical_keycode = KEY_F
	f.pressed = true
	Input.parse_input_event(f)
	await get_tree().process_frame
	await get_tree().process_frame
	step.call(not _mission.rules().finished and not _mission.rules().main_done and not _mission._hud.praying,
		"F before the main objective does nothing")
	for w: WarningDirector in (_mission.rules().director as StarfallDirector).stars:
		w.warning_dead = true
	await _until(func() -> bool: return _mission.rules().main_done, 3.0)
	await get_tree().process_frame
	var clock0 := _mission.rules().time_left
	step.call(_mission._hud.banners().has(Rules.MAIN_BANNER) and _mission._hud.ascend_shown() and not _mission.rules().finished,
		"the warnings stopped: THE NIGHT IS YOURS, the ASCEND plate up")
	await get_tree().create_timer(0.5).timeout
	step.call(_mission.rules().time_left < clock0 and not _mission.rules().finished,
		"and the clock runs on (%.2f)" % _mission.rules().time_left)
	Input.parse_input_event(f)
	var up := await _until(func() -> bool: return screen == Screen.RESULTS, 6.0)
	var d: Dictionary = result.get("descend", {})
	step.call(up and bool(d.get("ascended", false)) and bool(d.get("main", false)) and bool(result.get("won", false)),
		"F ascends: the results, won")
	_flow_ended = true


## Mission Info Panel (spec 4, 7): I opens the panel over the night now up, the clock does not move while it is open (30 frames), a card
## shows, and Esc closes it to play (no pause menu) and the clock runs again. Real key events.
func _flow_info(step: Callable) -> void:
	var rules := _mission.rules()
	Input.parse_input_event(_flow_key(KEY_I))
	await get_tree().process_frame
	await get_tree().process_frame
	var at := rules.time_left
	var panel: InfoPanel = _mission._info
	step.call(_mission.info_open() and panel != null and _mission.process_mode == Node.PROCESS_MODE_DISABLED,
		"I opens the mission info panel and the night waits")
	for i in 30:
		await get_tree().process_frame
	step.call(rules.time_left == at and panel != null and not panel.cards_shown().is_empty() and String(panel.data.get("name", "")) == rules.mission.name,
		"the clock holds for 30 frames with the panel open, and it shows %d card(s) of %s" % [panel.cards_shown().size() if panel != null else 0, rules.mission.name])
	Input.parse_input_event(_flow_key(KEY_ESCAPE))
	await get_tree().process_frame
	await get_tree().process_frame
	step.call(not _mission.info_open() and _mission.process_mode == Node.PROCESS_MODE_INHERIT and not is_instance_valid(_pause),
		"Esc closes the panel back to play, with no pause menu")
	await get_tree().create_timer(0.5).timeout
	step.call(rules.time_left < at, "and the clock runs on (%.2f -> %.2f)" % [at, rules.time_left])


## Mission Info Panel through the pause menu's row, on a Tier 2 night (The Mask): the row opens the panel over the pause, the clock holds,
## Esc brings the pause menu back with the night still frozen, Resume lets it go. Ends on the board.
func _flow_info_pause(step: Callable) -> void:
	(_screen_node as MissionBoard).choose(MissionBook.MASK)
	var prep := _screen_node as PrepareScreen
	if prep == null:
		step.call(false, "The Mask's Prepare opens from the board")
		return
	prep.draft.preselect(MissionBook.get_mission(MissionBook.MASK).default_loadout)
	_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return _mission_up(null), 10.0)
	await _past_intro()
	var rules := _mission.rules()
	_open_pause()
	step.call(is_instance_valid(_pause) and _pause.actions().has("info"), "the pause menu has a Mission info row")
	var at := rules.time_left
	_pause._on_gui_input(_flow_mouse(_pause._menu.rect_of("info").get_center()))
	await get_tree().process_frame
	await get_tree().process_frame
	step.call(_mission.info_open() and _mission._info.from_pause and _mission.process_mode == Node.PROCESS_MODE_DISABLED,
		"the row opens the panel over the pause menu")
	for i in 30:
		await get_tree().process_frame
	step.call(rules.time_left == at and String(_mission._info.data.get("name", "")) == rules.mission.name,
		"the clock holds for 30 frames, and the panel is up for %s (%d card(s) until its book entry lands)" % [rules.mission.name, _mission._info.cards_shown().size()])
	Input.parse_input_event(_flow_key(KEY_ESCAPE))
	await get_tree().process_frame
	await get_tree().process_frame
	step.call(not _mission.info_open() and is_instance_valid(_pause) and _mission.process_mode == Node.PROCESS_MODE_DISABLED and rules.time_left == at,
		"Esc closes the panel and the pause menu is back, the night still frozen")
	on_action("pause:resume")
	await get_tree().create_timer(0.5).timeout
	step.call(_mission.process_mode == Node.PROCESS_MODE_INHERIT and rules.time_left < at, "Resume lets the night go (%.2f -> %.2f)" % [at, rules.time_left])
	_open_pause()
	on_action("pause:missions")
	await _until(func() -> bool: return screen == Screen.BOARD, 5.0)
	_flow_ended = true


## v0.11 M1 (spec §3.3-§3.4, §6; review focus 3), a test mode since god P1 (spec §3, rulings P11, P13, pre-flight G1).
## - The ascended Warning's results are a test bank: Night 1, no believers, The Warning cleared, no tier opened, no Upgrades button; the
##   save holds the tick and the night.
## - Change powers shows Prepare on the levels chosen (the badge still reads L2); Back is the board, and a new pick starts at level 1
##   with The Warning's Prepare at TierBook.dp(1).
## - A restart banks nothing, hears the same wishes and keeps the levels.
## - A night caught by dawn after its main objective keeps the main win, its granted wish lost, and banks no believers.
## Ends on the board.
func _flow_results(step: Callable) -> void:
	var res := _screen_node as ResultsScreen
	var d: Dictionary = result.get("descend", {})
	var bank: Dictionary = d.get("bank", {})
	var earned := int(d.get("earned", 0))
	var menu: Array = []
	if res != null:
		for item: Dictionary in res._menu.items:
			menu.append(String(item.action))
	step.call(res != null and res.descend and bool(bank.get("test", false)) and save.descend.night == 1 and earned >= 10
		and save.descend.believers == 0 and save.descend.cleared.has(MissionBook.WARNING) and save.descend.open_tier == 1
		and int(bank.get("night", 0)) == 1 and not bank.has("believers") and menu == ["missions", "replay", "change"]
		and ResultsScreen.summary_lines(result)[0] == "Test mode: nothing banked",
		"the results are a test bank: Night 1, no believers (the %d earned are not banked), The Warning cleared, no tier opened, Board/Again/Change powers" % earned)
	var reread := SaveFile.new().load_from(save_path)
	step.call(reread.descend.night == 1 and reread.descend.believers == 0 and reread.descend.open_tier == 1
		and reread.descend.cleared.has(MissionBook.WARNING), "and the save holds the tick and the night, no believers")
	# Change powers (pre-flight G1): Prepare comes back on the levels chosen -- the badge still reads L2.
	var first := loadout[0]
	res.action.emit("change")
	var again := _screen_node as PrepareScreen
	step.call(screen == Screen.PREPARE and again != null and again.level_picker and again.draft.level_of(first) == 2
		and again.hit(PrepareScreen.level_rect(0, again.draft.slots).get_center()) == "level:0",
		"Change powers shows Prepare on the levels chosen: %s still L%d" % [first, again.draft.level_of(first) if again != null else 0])
	again.action.emit("back")
	var board := _screen_node as MissionBoard
	step.call(screen == Screen.BOARD and board != null and board.tier == 1, "Back is the tier board")
	board.choose(MissionBook.WARNING)
	var prep := _screen_node as PrepareScreen
	step.call(prep != null and prep.draft.capacity == TierBook.dp(1) and prep.draft.levels.is_empty() and levels.is_empty(),
		"a new pick: The Warning's Prepare has %d Might (no upgrades) and every power at level 1" % (prep.draft.capacity if prep != null else 0))
	# (drafted in a different order from the default, so the R restart below can tell the draft from it)
	var reversed := PackedStringArray()
	for key in MissionBook.warning().default_loadout:
		reversed.insert(0, key)
	prep.draft.preselect(reversed)
	prep.click(PrepareScreen.level_rect(0, prep.draft.slots).get_center())  # slot 1 to L2, kept by the restarts below
	_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return _mission_up(null), 10.0)
	await _past_intro()
	var heard := _wish_ids()
	var old := _mission
	_open_pause()
	on_action("pause:restart")
	await _until_restarted(old, 10.0)
	await _past_intro()
	step.call(save.descend.night == 1 and _wish_ids() == heard and _mission.rules().level_of(0) == 2,
		"a restart banks nothing, hears the same wishes (%s) and keeps the level" % ", ".join(heard))
	var r := InputEventKey.new()
	r.physical_keycode = KEY_R
	r.pressed = true
	var drafted := _mission.rules().loadout.duplicate()
	_mission._unhandled_input(r)
	await _past_intro()
	step.call(loadout != MissionBook.warning().default_loadout and Array(drafted) == Array(loadout)
		and Array(_mission.rules().loadout) == Array(loadout) and _wish_ids() == heard and save.descend.night == 1
		and _mission.rules().level_of(0) == 2,
		"R restarts the night with the drafted loadout (%s), its level and the same wishes, not the default" % ", ".join(_mission.rules().loadout))
	for w: WarningDirector in (_mission.rules().director as StarfallDirector).stars:
		w.warning_dead = true
	await _until(func() -> bool: return _mission.rules().main_done, 3.0)
	var wishes := _mission.descent().wishes
	if not wishes.is_empty():
		wishes[0].status = Objective.Status.DONE
	var total := save.descend.believers
	_mission.rules().time_left = 0.01
	var over := await _until(func() -> bool: return screen == Screen.RESULTS, 6.0)
	var caught: Dictionary = result.get("descend", {})
	var rows: Array = caught.get("wishes", [])
	step.call(String(caught.get("caught", "")) == "dawn" and bool(result.get("won", false)) and int(caught.get("earned", 0)) == 10
		and save.descend.believers == total and save.descend.night == 2 and bool((caught.get("bank", {}) as Dictionary).get("test", false))
		and (rows.is_empty() or bool((rows[0] as Dictionary).get("lost", false))),
		"caught by dawn after the main objective: Night 2, the 10 believers not banked, the granted wish lost")
	if over and _screen_node is ResultsScreen:  # (v0.11 M3 final review: no results, no cast on a freed or other screen)
		(_screen_node as ResultsScreen).action.emit("missions")
	step.call(screen == Screen.BOARD and _screen_node is MissionBoard, "Board from the results returns to the tier board")
	_flow_ended = true


## v0.11 M2: a new Tier 1 mission from the board -- The Tax Collector. Its Prepare has Tier 1's Might; its
## night is the board's version with its director up (three collectors, each with his guards), and no wish's person is a
## collector or a guard (the wishes are reserved first); Pause > Missions abandons it without counting the night. Ends on the
## board.
func _flow_tier1(step: Callable) -> void:
	var nights := save.descend.night
	(_screen_node as MissionBoard).choose(MissionBook.TAX_COLLECTOR)
	var prep := _screen_node as PrepareScreen
	var dp := prep.draft.capacity if prep != null else 0
	prep.draft.preselect(MissionBook.tax_collector().default_loadout)
	_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return _mission_up(null), 10.0)
	await _past_intro()
	var d := _mission.rules().director as TaxCollectorDirector
	var clash := false
	var targets := 0
	var guards := 0
	if d != null and _mission.descent() != null:
		for q in d.quarries:
			targets += int(q.target != null)
			guards += q.guards.size()
		for w in _mission.descent().wishes:
			for p in w.people():
				for q in d.quarries:
					clash = clash or p == q.target or q.guards.has(p)
	var up := d != null and targets == TaxCollectorDirector.ROUNDS.size() and (guards > 0 or d is TributeDirector) and not clash \
		and dp == TierBook.dp(1) and _mission.rules().mission.tier == 1
	_open_pause()
	on_action("pause:missions")
	await _until(func() -> bool: return screen == Screen.BOARD, 5.0)
	step.call(up and screen == Screen.BOARD and save.descend.night == nights,
		"The Tax Collector from the board: its three collectors up (the reworked board walks them without guards, T1 rework), no wish's person a collector or a guard; abandoned, uncounted")
	_flow_ended = true


## A Tier 2 mission from the board -- The Three Omens (Omen is open: the board is a test mode). It took The Bell-Ringers' place (v0.11 M3),
## which the Tier 2 switch took off the board. Its Prepare has Tier 2's Might; its night is the board's version, three crowds each with a
## priest; each crowd given a sign of its own through the director's ledger (four of its people saw it, no priest free), F ascends to the
## results: won, The Three Omens cleared, a test bank (its fastest clear shown, nothing banked, Omen still not opened). A mission that is
## not on the board fails here by name. Ends on the board.
func _flow_tier2(step: Callable) -> void:
	(_screen_node as MissionBoard).choose(MissionBook.THREE_OMENS)
	var prep := _screen_node as PrepareScreen
	if prep == null:
		step.call(false, "The Three Omens opens its Prepare from the board (Omen's cards: %s)" % ", ".join(TierBook.missions(2)))
		return
	var dp := prep.draft.capacity
	prep.draft.preselect(MissionBook.three_omens().default_loadout)
	_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return _mission_up(null), 10.0)
	await _past_intro()
	var d := _mission.rules().director as OmensDirector
	var up := d != null and d.crowds.size() == 3 and d.priests.size() == 3 and dp == TierBook.dp(2) and _mission.rules().mission.tier == 2
	if d != null:
		var kinds: Array[StringName] = [&"death", &"madness", &"wonder"]  # none is natural: one sign is enough for each crowd
		var no_priest: Array[bool] = [false, false, false]
		for i in d.crowds.size():
			up = up and not (d.priests[i] as Array).is_empty()
			var saw: Array = (d.crowds[i] as Array).slice(0, OmensLedger.NEED_WITNESSES)
			d.ledger.offer({"kind": kinds[i], "time": 0.0, "witnesses": saw}, no_priest)
	await _until(func() -> bool: return _mission.rules().main_done, 3.0)
	await get_tree().process_frame
	var f := InputEventKey.new()
	f.physical_keycode = KEY_F
	f.pressed = true
	Input.parse_input_event(f)
	var shown := await _until(func() -> bool: return screen == Screen.RESULTS, 6.0)
	var desc: Dictionary = result.get("descend", {})
	var bank: Dictionary = desc.get("bank", {})
	step.call(up and shown and bool(result.get("won", false)) and bool(desc.get("ascended", false))
		and save.descend.cleared.has(MissionBook.THREE_OMENS) and _test_bank(bank),
		"The Three Omens from the board: Tier 2's budget, three crowds each with a priest; shown three signs and ascended, a test bank: %s" % _bests_text(bank))
	if shown and _screen_node is ResultsScreen:  # (v0.11 M3 final review: no results, no cast on a freed or other screen)
		(_screen_node as ResultsScreen).action.emit("missions")
		await _until(func() -> bool: return screen == Screen.BOARD, 5.0)
	_flow_ended = true


## v0.11 M4: a Tier 3 mission from the board -- The Heretic Hunt (Wrath is open: the board is a test mode). Its Prepare has Tier 3's
## Might; its night is the board's version, three sweeps, a captain and a cellar; broken by its public state (every standard broken,
## the captain fallen), F ascends to the results: won, The Heretic Hunt cleared, a test bank. Ends on the board.
func _flow_tier3(step: Callable) -> void:
	(_screen_node as MissionBoard).choose(MissionBook.HERETIC_HUNT)
	var prep := _screen_node as PrepareScreen
	var dp := prep.draft.capacity if prep != null else 0
	prep.draft.preselect(MissionBook.heretic_hunt().default_loadout)
	_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return _mission_up(null), 10.0)
	await _past_intro()
	var d := _mission.rules().director as HereticHuntDirector
	var up := d != null and d.steps.size() == 3 and d.cellar != null and dp == TierBook.dp(3) and _mission.rules().mission.tier == 3
	if d != null:
		for st in d.steps:
			st.raised = true
			st.broken = true
		d.head_fell = true
	await _until(func() -> bool: return _mission.rules().main_done, 3.0)
	await get_tree().process_frame
	var f := InputEventKey.new()
	f.physical_keycode = KEY_F
	f.pressed = true
	Input.parse_input_event(f)
	var shown := await _until(func() -> bool: return screen == Screen.RESULTS, 6.0)
	var desc: Dictionary = result.get("descend", {})
	var bank: Dictionary = desc.get("bank", {})
	step.call(up and shown and bool(result.get("won", false)) and bool(desc.get("ascended", false))
		and save.descend.cleared.has(MissionBook.HERETIC_HUNT) and _test_bank(bank),
		"The Heretic Hunt from the board: Tier 3's budget, three sweeps and a cellar; broken and ascended, a test bank: %s" % _bests_text(bank))
	if shown and _screen_node is ResultsScreen:
		(_screen_node as ResultsScreen).action.emit("missions")
		await _until(func() -> bool: return screen == Screen.BOARD, 5.0)
	_flow_ended = true


## v0.11 M5: a Tier 4 mission from the board -- The Armoury (Reckoning is open: the board is a test mode). Its Prepare has Tier 4's
## Might; its night is the board's version, three targets; razed by its public state (each target razed, ArmouryDirector._raze()), F
## ascends to the results: won, The Armoury cleared, a test bank. Ends on the board.
func _flow_tier4(step: Callable) -> void:
	(_screen_node as MissionBoard).choose(MissionBook.ARMOURY)
	var prep := _screen_node as PrepareScreen
	var dp := prep.draft.capacity if prep != null else 0
	prep.draft.preselect(MissionBook.armoury().default_loadout)
	_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return _mission_up(null), 10.0)
	await _past_intro()
	var d := _mission.rules().director as ArmouryDirector
	var up := d != null and d.targets.size() == 3 and dp == TierBook.dp(4) and _mission.rules().mission.tier == 4
	if d != null:
		for s in d.targets:
			d._raze(s)
	await _until(func() -> bool: return _mission.rules().main_done, 3.0)
	await get_tree().process_frame
	var f := InputEventKey.new()
	f.physical_keycode = KEY_F
	f.pressed = true
	Input.parse_input_event(f)
	var shown := await _until(func() -> bool: return screen == Screen.RESULTS, 6.0)
	var desc: Dictionary = result.get("descend", {})
	var bank: Dictionary = desc.get("bank", {})
	step.call(up and shown and bool(result.get("won", false)) and bool(desc.get("ascended", false))
		and save.descend.cleared.has(MissionBook.ARMOURY) and _test_bank(bank),
		"The Armoury from the board: Tier 4's budget, three targets; razed and ascended, a test bank: %s" % _bests_text(bank))
	if shown and _screen_node is ResultsScreen:
		(_screen_node as ResultsScreen).action.emit("missions")
		await _until(func() -> bool: return screen == Screen.BOARD, 5.0)
	_flow_ended = true


## v0.11 M6: a Tier 5 mission from the board -- The Lantern's Eye (Ascendance is open: the board is a test mode). Its Prepare has Tier
## 5's Might; its night is the board's version, three mirror towers; each mirror given up by its public state (LanternEyeDirector._raise(),
## then _gone()), F ascends to the results: won, The Lantern's Eye cleared, a test bank. Ends on the board.
func _flow_tier5(step: Callable) -> void:
	(_screen_node as MissionBoard).choose(MissionBook.LANTERN_EYE)
	var prep := _screen_node as PrepareScreen
	var dp := prep.draft.capacity if prep != null else 0
	prep.draft.preselect(MissionBook.lantern_eye().default_loadout)
	_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return _mission_up(null), 10.0)
	await _past_intro()
	var d := _mission.rules().director as LanternEyeDirector
	var up := d != null and d.towers.size() == 3 and dp == TierBook.dp(5) and _mission.rules().mission.tier == 5
	if d != null:
		for i in d.steps.size():
			d._raise(i)
			d._gone(i)
	await _until(func() -> bool: return _mission.rules().main_done, 3.0)
	await get_tree().process_frame
	var f := InputEventKey.new()
	f.physical_keycode = KEY_F
	f.pressed = true
	Input.parse_input_event(f)
	var shown := await _until(func() -> bool: return screen == Screen.RESULTS, 6.0)
	var desc: Dictionary = result.get("descend", {})
	var bank: Dictionary = desc.get("bank", {})
	step.call(up and shown and bool(result.get("won", false)) and bool(desc.get("ascended", false))
		and save.descend.cleared.has(MissionBook.LANTERN_EYE) and _test_bank(bank),
		"The Lantern's Eye from the board: Tier 5's budget, three towers; its mirrors gone and ascended, a test bank: %s" % _bests_text(bank))
	if shown and _screen_node is ResultsScreen:
		(_screen_node as ResultsScreen).action.emit("missions")
		await _until(func() -> bool: return screen == Screen.BOARD, 5.0)
	_flow_ended = true


## v0.12 (spec 1.7, D22): with `dev` set, the board's DEV tab picks the Capital Sandbox and the night starts in the Capital; Missions
## goes back to the board and a Tier 1 board pick starts in Aldermere, exactly as it was built (no Capital left behind in the active
## city). A town night banks nothing. `dev` is restored and the board rebuilt without the tab. Ends on the board.
func _flow_dev_town(step: Callable) -> void:
	var was := dev
	var nights := save.descend.night
	var believers := save.descend.believers
	var cleared := save.descend.cleared.size()
	dev = true
	go_to(Screen.BOARD)
	var board := _screen_node as MissionBoard
	board.open_tab(MissionBoard.DEV_TIER)
	board.choose(MissionBook.CAPITAL_SANDBOX)
	var prep := _screen_node as PrepareScreen
	var picked := prep != null and mission_id == MissionBook.CAPITAL_SANDBOX
	if prep != null:
		prep.draft.preselect(MissionBook.capital_sandbox().default_loadout)
		_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return _mission_up(null), 15.0)
	await _past_intro()
	step.call(picked and screen == Screen.MISSION and City.current().id() == &"capital",
		"--dev: the board's DEV tab picks the Capital Sandbox and the night starts in the Capital (%s)" % City.current().id())
	_open_pause()
	on_action("pause:missions")
	await _until(func() -> bool: return screen == Screen.BOARD, 5.0)
	# v0.12 M2: the DEV tab lists the sandbox and the five Capital Tier 1 nights; a Tax Collector night there starts in the Capital
	# with the weigh-house as the counting-house, and Missions goes back to the DEV tab.
	var dev_board := _screen_node as MissionBoard
	var capital_ids := [MissionBook.CAPITAL_SANDBOX, "warning@capital", "tax_collector@capital", "spoiled_harvest@capital",
		"lost_lamb@capital", "first_prayers@capital"]
	step.call(dev_board != null and dev_board.tier == MissionBoard.DEV_TIER
		and Array(dev_board.missions()).slice(0, capital_ids.size()) == capital_ids,
		"the DEV tab lists the sandbox and the five Capital Tier 1 nights in tier order (%s)" % [dev_board.missions() if dev_board != null else []])
	dev_board.choose("tax_collector@capital")
	prep = _screen_node as PrepareScreen
	if prep != null:
		prep.draft.preselect(MissionBook.tax_collector().default_loadout)
		_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return _mission_up(null), 15.0)
	await _past_intro()
	var counting_tag := &""
	if is_instance_valid(_mission) and _mission.rules() != null and _mission.rules().director is TaxCollectorDirector:
		counting_tag = (_mission.rules().director as TaxCollectorDirector).counting_tag
	step.call(screen == Screen.MISSION and mission_id == "tax_collector@capital" and City.current().id() == &"capital"
		and counting_tag == &"gpt_weighhouse",
		"picking tax_collector@capital starts it in the Capital with the weigh-house as the counting-house (%s, %s)" % [City.current().id(), counting_tag])
	_open_pause()
	on_action("pause:missions")
	await _until(func() -> bool: return screen == Screen.BOARD, 5.0)
	step.call(_screen_node is MissionBoard and (_screen_node as MissionBoard).tier == MissionBoard.DEV_TIER,
		"Missions after it returns to the DEV tab")
	(_screen_node as MissionBoard).choose(MissionBook.TAX_COLLECTOR)
	prep = _screen_node as PrepareScreen
	if prep != null:
		prep.draft.preselect(MissionBook.tax_collector().default_loadout)
		_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return _mission_up(null), 15.0)
	await _past_intro()
	step.call(screen == Screen.MISSION and City.current().id() == &"aldermere"
		and City.current().structures() == AldermereCity.new().structures() and _mission.rules().mission.city == &"aldermere",
		"and a Tier 1 board pick after it starts in Aldermere, built as ever (%s)" % City.current().id())
	_open_pause()
	on_action("pause:missions")
	await _until(func() -> bool: return screen == Screen.BOARD, 5.0)
	step.call(save.descend.night == nights and save.descend.believers == believers and save.descend.cleared.size() == cleared,
		"neither night, abandoned, counted for anything")
	dev = was
	go_to(Screen.BOARD)
	step.call(screen == Screen.BOARD and not (_screen_node as MissionBoard).dev, "the board is rebuilt without the DEV tab")
	_flow_ended = true


## A left click at a screen point as the mouse would send it to a control's gui_input (FLOW, god P1).
func _flow_mouse(at: Vector2) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.position = at
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	return e


## FLOW (World Map + Conquer Progress, Task 5): a click on the Chamber's table, then Descend on the map it opens. Returns the map, or null when
## the table did not open one (the screen is whatever it is then, for the caller's own check).
func _flow_descend(hub: GodChamber) -> WorldMap:
	hub.click(hub.menu_rect("descend").get_center())
	var map := _screen_node as WorldMap
	if map == null:
		return null
	_flow_pick_card(map)
	return map


## FLOW (Mission Cards §3): Descend on the map opens the card fan, then card `i` is picked (-1 = the last, the god-tier card, which is what
## GodNight.draw gives) through pick_card (the key path has a test of its own): the night goes on to Prepare.
func _flow_pick_card(map: WorldMap, i := -1) -> void:
	if not map.fan_open:
		map.press_descend()
	if not map.fan_open:
		return  # refused: a line says why
	map.focus = clampi(i if i >= 0 else map.cards.size() - 1, 0, map.cards.size() - 1)
	map.pick_card(map.focus)


## FLOW (World Map + Conquer Progress, Task 5): the World Map by its real routes, on slot 1's god (in memory only: nothing here is written, so
## the Lantern's walk finds the god as _flow_endless() left it).
## 1. Continue on slot 1 and the table: the map, on Aldermere; the Capital is locked and says what opens it; Esc is the hub again.
## 2. With 132 of Aldermere's people (the god's file untouched) the Capital shows open and hosts a night: a click on it selects it and Enter opens
##    its Prepare (night_town "capital"); Prepare's back is the hub.
## 3. Enter on Aldermere opens Prepare; Prepare's back is the hub. Ends on the board with `dev` restored.
func _flow_world(step: Callable) -> void:
	var was := dev
	var out := func() -> void:
		dev = was
		GodTree.dev_fill = false
		go_to(Screen.BOARD)
	dev = true
	go_to(Screen.BOARD)
	var board := _screen_node as MissionBoard
	board.click(MissionBoard.ENDLESS_RECT.get_center())
	var slots := _screen_node as SlotScreen
	if slots == null or slots.slot_line(0) == "Empty":
		step.call(false, "the World Map walk finds slot 1 holding the endless walk's god")
		out.call()
		return
	slots.click(slots.button_rect(0, "continue").get_center())
	var hub := _screen_node as GodChamber
	if hub == null or god == null:
		step.call(false, "Continue on slot 1 opens the hub for the World Map walk")
		out.call()
		return
	var held_believers := god.believers.duplicate()
	var held_opened := god.opened.duplicate()
	god.believers = {}
	god.opened = PackedStringArray([Conquest.HOME])
	hub.click(hub.menu_rect("descend").get_center())
	var map := _screen_node as WorldMap
	step.call(screen == Screen.WORLD and map != null and map.selected == "aldermere", "the hub's table opens the World Map on Aldermere")
	if map == null:
		out.call()
		return
	step.call(map.spot_state("capital") == "locked" and map.info_lines("capital")[1] == "Conquer 60% of Aldermere",
		"the Capital is locked and says what opens it (%s)" % [map.info_lines("capital")])
	map._unhandled_input(_flow_key(KEY_ESCAPE))
	hub = _screen_node as GodChamber
	step.call(screen == Screen.HUB and hub != null, "Esc on the map returns to the hub")
	if hub == null:
		out.call()
		return
	god.believers["aldermere"] = 132
	god.opened.append("capital")
	hub.click(hub.menu_rect("descend").get_center())
	map = _screen_node as WorldMap
	if map == null:
		step.call(false, "the table opens the map with the Capital open")
		out.call()
		return
	map.click(WorldLayout.spot("capital").place)
	_flow_pick_card(map)
	var cap_prep := _screen_node as PrepareScreen
	step.call(screen == Screen.PREPARE and cap_prep != null and night_town == "capital" and god.last_town == "capital"
		and mission_id == GodNight.draw(god, "capital") and mission_id != "",
		"the open Capital hosts a night: a click selects it, Enter opens its Prepare (%s in %s)" % [mission_id, night_town])
	if cap_prep == null:
		out.call()
		return
	_on_prepare_action("back", cap_prep)
	hub = _screen_node as GodChamber
	if hub == null:
		step.call(false, "the Capital's Prepare backs out to the hub")
		out.call()
		return
	hub.click(hub.menu_rect("descend").get_center())
	map = _screen_node as WorldMap
	if map == null:
		step.call(false, "the table opens the map again")
		out.call()
		return
	map.click(WorldLayout.spot("aldermere").place)
	_flow_pick_card(map)
	var prep := _screen_node as PrepareScreen
	step.call(screen == Screen.PREPARE and prep != null and mission_id == GodNight.draw(god) and night_town == "aldermere",
		"Enter on Aldermere opens Prepare with the night drawn (%s)" % mission_id)
	if prep == null:
		out.call()
		return
	_on_prepare_action("back", prep)
	step.call(screen == Screen.HUB and _screen_node is GodChamber, "Prepare's back returns to the hub")
	god.believers = held_believers
	god.opened = held_opened
	god.last_town = Conquest.HOME
	out.call()
	_flow_ended = true


## Endless Night through the real screens (god P1, spec §9.1, §14 P1's "playable at its end"; rulings C2, C7, C9, P9, pre-flight B3, R1, R2).
## 1. With --dev the board's ENDLESS opens the slot select: three empty slots. New -> the god select -> Ruin -> the hub (Night 1, the dev
##    fill's two starting abilities at level 1, the slot file written). The Skill Tree refuses a point the god has not got.
## 2. Descend (a fixture seed that draws The Warning): Prepare is the god's read-only briefing (one ruin tab, "Might 6  ·  full refill in 60 s",
##    nothing locked); DESCEND picks nothing and the night is played with the god's whole tree, `in_night` is written once the clock starts, and
##    R does not restart it.
## 3. The warnings stopped, F ascends: banked to the god (Divine Power, a level, a point, Faith 1:1, Night 1), the file agrees, and the results offer
##    Continue / Skill Tree / Faith. The tree raises Smite; Faith buys +1 Might (7).
## 4. No escape by quitting (spec §9.1): Abandon after the clock is a lost night (Night 2, the lost-night line, nothing earned); Abandon during
##    the intro is free; closing the game mid-night (the board with no forfeit) is forfeited on Continue (Night 3).
## 5. The title is unchanged, and the board's save -- its descend, its campaign, its bytes -- is what it was (C7). Ends on the board with `dev` restored.
func _flow_endless(step: Callable) -> void:
	var was := dev
	var camp := save.campaign
	var camp_night := camp.night if camp != null else -1
	var nights := save.descend.night
	var believers := save.descend.believers
	var cleared := save.descend.cleared.duplicate()
	var disk := FileAccess.get_file_as_bytes(save_path)
	var out := func() -> void:
		dev = was
		GodTree.dev_fill = false
		go_to(Screen.BOARD)
	var god_file := func() -> GodSlot: return GodSlot.read(GodSlot.path(god_slot, god_base))
	dev = true
	go_to(Screen.BOARD)
	var board := _screen_node as MissionBoard
	board.click(MissionBoard.ENDLESS_RECT.get_center())
	var slots := _screen_node as SlotScreen
	step.call(screen == Screen.SLOTS and slots != null and GodTree.dev_fill and slots.slot_line(0) == "Empty"
		and slots.slot_line(1) == "Empty" and slots.slot_line(2) == "Empty",
		"--dev: the board's ENDLESS opens the slot select, three slots Empty (%s)" % [slots.slot_line(0) if slots != null else "-"])
	if slots == null:
		out.call()
		return
	slots.click(SlotScreen.BACK_RECT.get_center())
	step.call(screen == Screen.BOARD and _screen_node is MissionBoard, "Back from the slots opened by the board's ENDLESS returns to the board")
	board = _screen_node as MissionBoard
	if board == null:  # Back landed elsewhere: the step above failed; stop here rather than die on a null
		out.call()
		return
	board.click(MissionBoard.ENDLESS_RECT.get_center())
	slots = _screen_node as SlotScreen
	if slots == null:
		out.call()
		return

	# The god.
	slots.click(slots.button_rect(0, "new").get_center())
	var pick := _screen_node as GodSelectScreen
	step.call(screen == Screen.GOD_SELECT and pick != null and god_slot == 1, "New on slot 1 opens the god select")
	if pick == null:
		out.call()
		return
	pick.click(GodSelectScreen.ring_rect(0).get_center())
	pick.click(GodSelectScreen.CHOOSE_RECT.get_center())
	var hub := _screen_node as GodChamber
	var saved: GodSlot = god_file.call()
	step.call(screen == Screen.HUB and hub != null and god != null and god.type == "ruin" and saved != null and saved.type == "ruin"
		and god.level == 1 and god.tier == 1 and god.learned == {"smite": 1, "ember": 1} and hub.lines()[6] == "Night 1"
		and FileAccess.file_exists(GodSlot.path(1, god_base)),
		"choosing Ruin makes the god (level 1, tier 1, Smite and Ember at 1), writes slot 1 and opens the hub at Night 1 (%s)" % [god.learned if god != null else {}])
	if hub == null or god == null:
		out.call()
		return

	# The Skill Tree refuses a point the god has not got.
	hub.click(hub.menu_rect("tree").get_center())
	var tree := _screen_node as SkillTreeScreen
	if tree == null:
		step.call(false, "the hub's Skill Tree opens the tree")
		out.call()
		return
	var why := tree.learn_at(1, 1, 0)
	step.call(screen == Screen.TREE and tree.columns()[1] == "ruin" and tree.key_at(1, 1, 0) == "smite" and why == "points"
		and god.level_of("smite") == 1 and god.points == 0,
		"the Skill Tree refuses a point the god has not got (%s, %d points)" % [why, god.points])
	tree.click(SkillTreeScreen.BACK_RECT.get_center())
	hub = _screen_node as GodChamber
	step.call(screen == Screen.HUB and hub != null, "Back from the tree is the hub")
	if hub == null:
		out.call()
		return

	# Night 1: The Warning, by a fixture seed.
	var s := 1
	while s < 1000:
		god.seed = s
		if GodNight.draw(god) == MissionBook.WARNING:
			break
		s += 1
	_write_god()
	_flow_descend(hub)
	var prep := _screen_node as PrepareScreen
	step.call(screen == Screen.PREPARE and prep != null and mission_id == MissionBook.WARNING and prep.god == god
		and prep.tabs() == PackedStringArray(["ruin"]) and prep.read_only and prep.confirm_label == "DESCEND"
		and prep.gauge_text() == "Might 6  ·  full refill in 60 s" and prep.draft.locked.is_empty(),
		"Descend draws The Warning (seed %d) and opens the god's briefing: one Ruin tab, \"%s\", DESCEND, nothing locked" % [s, prep.gauge_text() if prep != null else ""])
	if prep == null:
		out.call()
		return
	prep.click(PrepareScreen.cell_rect(0, prep.shown().size()).get_center())  # a card cannot be picked: nothing is drafted
	step.call(prep.draft.picks.is_empty() and prep.refused_reason == "", "a click on a card picks nothing and refuses nothing")
	_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return _mission_up(null), 15.0)
	if not is_instance_valid(_mission) or _mission.rules() == null:
		step.call(false, "MANIFEST starts the night")
		out.call()
		return
	var pool := _mission.rules().mission.pool
	var kit := _mission.rules().loadout
	step.call(screen == Screen.MISSION and pool == god.in_tree() and kit == GodNight.night_loadout(god) and not kit.is_empty() and god.in_night == "",
		"DESCEND starts the night on the god's pool with its whole tree as the kit (%s), the clock not started so nothing in the file yet" % ", ".join(kit))
	await _past_intro()
	await _until(func() -> bool: return god.in_night != "", 3.0)
	var rules_before := _mission.rules()
	_mission._unhandled_input(_flow_key(KEY_R))
	await get_tree().process_frame
	saved = god_file.call()
	step.call(god.in_night == MissionBook.WARNING and saved != null and saved.in_night == MissionBook.WARNING and _mission.rules() == rules_before,
		"past the intro the clock has started and the file says so; R leaves the same night (restart locked)")

	# The night won and banked.
	for w: WarningDirector in (_mission.rules().director as StarfallDirector).stars:
		w.warning_dead = true
	await _until(func() -> bool: return _mission.rules().main_done, 3.0)
	await get_tree().process_frame
	var f := _flow_key(KEY_F)
	Input.parse_input_event(f)
	var up := await _until(func() -> bool: return screen == Screen.RESULTS, 6.0)
	var d: Dictionary = result.get("descend", {})
	var banked: Dictionary = result.get("god", {})
	var kept := int(d.get("kept", 0))
	saved = god_file.call()
	var res := _screen_node as ResultsScreen
	var menu: Array = []
	if res != null:
		for item: Dictionary in res._menu.items:
			menu.append(String(item.action))
	step.call(up and res != null and res.endless and int(banked.get("divine_power", -1)) == 80 + 20 * kept and god.level >= 2 and god.points >= 1
		and god.faith == int(d.get("earned", -1)) + int((banked.get("conquest", {}) as Dictionary).get("fill", 0)) and god.night == 1 and god.in_night == "" and saved != null and saved.night == 1
		and saved.level == god.level and saved.points == god.points and saved.faith == god.faith and saved.divine_power == god.divine_power
		and saved.in_night == "" and saved.last_mission == MissionBook.WARNING and menu == ["continue", "tree", "faith"],
		"F ascends: banked to the god -- %d Divine Power (80 + 20 x %d wishes), level %d, %d points, Faith %d = the %s believers + %d fill, Night 1 -- the file agrees; Continue / Skill Tree / Faith"
		% [int(banked.get("divine_power", -1)), kept, god.level, god.points, god.faith, d.get("earned", "?"), int((banked.get("conquest", {}) as Dictionary).get("fill", 0))])
	var cast: PackedStringArray = PackedStringArray(result.get("cast", PackedStringArray()))
	var carried_ok := god.carried.size() == cast.size()
	for key in cast:
		carried_ok = carried_ok and int(god.carried.get(key, 0)) == 1
	step.call(carried_ok, "the night banked what was cast (%s) and nothing else: carried %s" % [", ".join(cast), god.carried])
	if not up or res == null:
		out.call()
		return

	# The tree and Faith, from the results.
	res.action.emit("tree")
	tree = _screen_node as SkillTreeScreen
	if tree == null:
		step.call(false, "the results' Skill Tree opens the tree")
		out.call()
		return
	var points := god.points
	why = tree.learn_at(1, 1, 0)
	saved = god_file.call()
	step.call(screen == Screen.TREE and why == "" and god.level_of("smite") == 2 and god.points == points - 1 and saved != null
		and saved.level_of("smite") == 2 and saved.points == points - 1,
		"Skill Tree from the results: Smite to level 2 costs a point (%d -> %d), written at once" % [points, god.points])
	tree.click(SkillTreeScreen.BACK_RECT.get_center())
	hub = _screen_node as GodChamber
	if hub == null:
		step.call(false, "Back from the tree is the hub")
		out.call()
		return
	hub.click(hub.menu_rect("faith").get_center())
	var faith := _screen_node as FaithScreen
	if faith == null:
		step.call(false, "the hub's Faith opens the Faith screen")
		out.call()
		return
	god.faith += 25  # a fixture: enough for the first +1 Might whatever the night earned
	var bought := faith.buy("might")
	saved = god_file.call()
	step.call(screen == Screen.FAITH and bought and god.max_might() == 7 and saved != null and saved.max_might() == 7 and saved.faith == god.faith,
		"Faith: +1 Might is bought (Might %d), the file agrees" % god.max_might())
	faith.click(FaithScreen.BACK_RECT.get_center())
	hub = _screen_node as GodChamber
	step.call(screen == Screen.HUB and hub != null, "Back from Faith is the hub")
	if hub == null:
		out.call()
		return

	# The second night, abandoned after the clock has started -- a lost night.
	var level := god.level
	var dp := god.divine_power
	var faith_held := god.faith
	_flow_descend(hub)
	prep = _screen_node as PrepareScreen
	step.call(screen == Screen.PREPARE and prep != null and mission_id != MissionBook.WARNING and prep.gauge_text() == "Might 7  ·  full refill in 60 s",
		"Descend draws another night than The Warning (%s) and the briefing says Might 7" % mission_id)
	if prep == null:
		out.call()
		return
	var second := mission_id
	_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return _mission_up(null), 15.0)
	await _past_intro()
	await _until(func() -> bool: return god.in_night != "", 3.0)
	_open_pause()
	var rows: Array = []
	if is_instance_valid(_pause):
		for item: Dictionary in _pause._menu.items:
			rows.append(String(item.action))
	var ask := ""
	if is_instance_valid(_pause):
		_pause._on_gui_input(_flow_mouse(_pause._menu.rect_of("abandon").get_center()))
		ask = _pause.confirm_line()
	step.call(god.in_night == second and rows == ["resume", "options", "info", "abandon"] and ask == PauseMenu.lost_line(god.notice),
		"Pause in a night: Resume, Options, Mission info, Abandon night (no Restart, no Change powers); after the clock its confirm says the night is lost")
	if is_instance_valid(_pause):
		_pause._on_gui_input(_flow_mouse(_pause._menu.rect_of("abandon").get_center()))
	await _until(func() -> bool: return screen == Screen.HUB, 5.0)
	hub = _screen_node as GodChamber
	saved = god_file.call()
	step.call(screen == Screen.HUB and hub != null and god.night == 2 and god.level == level and god.divine_power == dp and god.faith == faith_held
		and god.in_night == "" and saved != null and saved.night == 2 and saved.in_night == "" and hub.line == "Night 2 was abandoned: a lost night. Lantern Notice +25%.",
		"Abandon after the clock: Night 2 is a lost night -- counted, no Divine Power, no Faith -- and the hub says so")
	if hub == null:
		out.call()
		return

	# The next night, abandoned during its intro -- free.
	_flow_descend(hub)
	prep = _screen_node as PrepareScreen
	if prep == null:
		step.call(false, "Descend opens Prepare again")
		out.call()
		return
	_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return _mission_up(null), 15.0)
	var intro := is_instance_valid(_mission) and _mission.in_intro()
	_open_pause()
	ask = ""
	if is_instance_valid(_pause):
		_pause._on_gui_input(_flow_mouse(_pause._menu.rect_of("abandon").get_center()))
		ask = _pause.confirm_line()
	step.call(intro and god.in_night == "" and ask == PauseMenu.CONFIRM_FREE,
		"Pause during the intro: the clock has not started, so the confirm says leaving is free")
	if is_instance_valid(_pause):
		_pause._on_gui_input(_flow_mouse(_pause._menu.rect_of("abandon").get_center()))
	await _until(func() -> bool: return screen == Screen.HUB, 5.0)
	hub = _screen_node as GodChamber
	saved = god_file.call()
	step.call(screen == Screen.HUB and hub != null and god.night == 2 and hub.line == "" and saved != null and saved.night == 2
		and saved.in_night == "" and god.level == level and god.faith == faith_held,
		"Abandon during the intro costs nothing: still Night 2, no line")
	if hub == null:
		out.call()
		return

	# The same night again, the game closed once its clock has run.
	_flow_descend(hub)
	prep = _screen_node as PrepareScreen
	if prep == null:
		step.call(false, "Descend opens Prepare once more")
		out.call()
		return
	_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return _mission_up(null), 15.0)
	await _past_intro()
	await _until(func() -> bool: return god.in_night != "", 3.0)
	saved = god_file.call()
	var open_night := god.in_night
	step.call(open_night != "" and saved != null and saved.in_night == open_night, "past the intro the file says the night is open (%s)" % open_night)
	go_to(Screen.BOARD)  # as a quit would leave it: nothing forfeits on the way out
	board = _screen_node as MissionBoard
	board.click(MissionBoard.ENDLESS_RECT.get_center())
	slots = _screen_node as SlotScreen
	if slots == null:
		step.call(false, "the board's ENDLESS opens the slot select again")
		out.call()
		return
	step.call(slots.slot_line(0) != "Empty", "the slot still holds the god (%s)" % slots.slot_line(0))
	slots.click(slots.button_rect(0, "continue").get_center())
	hub = _screen_node as GodChamber
	saved = god_file.call()
	step.call(screen == Screen.HUB and hub != null and god != null and god.night == 3 and god.in_night == "" and god.level == level
		and god.faith == faith_held and hub.line == "Night 3 was abandoned: a lost night. Lantern Notice +25%." and saved != null and saved.night == 3
		and saved.in_night == "",
		"Continue on a slot left mid-night forfeits it: Night 3 is a lost night, nothing earned, the hub says so")
	if hub == null:
		out.call()
		return

	# The title is unchanged and the board's save is what it was (C7).
	hub.click(hub.menu_rect("title").get_center())
	var title := _screen_node as TitleScreen
	var rows_title: Array = []
	if title != null:
		for item: Dictionary in title._menu.items:
			rows_title.append(String(item.action))
	step.call(screen == Screen.TITLE and title != null and rows_title == ["endless", "play", "options", "sandbox", "quit"] and god == null,
		"the hub's Title is the title, its rows as the title has them (%s)" % ", ".join(PackedStringArray(rows_title)))
	var camp_same := save.campaign == camp and (camp == null or save.campaign.night == camp_night)
	step.call(save.descend.night == nights and save.descend.believers == believers and save.descend.cleared == cleared and camp_same
		and FileAccess.get_file_as_bytes(save_path) == disk,
		"Endless Night left the board's save alone: night %d, believers %d, %d cleared, the campaign, and the file's bytes" % [
			save.descend.night, save.descend.believers, save.descend.cleared.size()])
	out.call()
	step.call(screen == Screen.BOARD and _screen_node is MissionBoard and not (_screen_node as MissionBoard).dev and not GodTree.dev_fill,
		"the board is rebuilt without the DEV tab, the dev fill off")
	_flow_ended = true


## FLOW (tutorial spec 9): the guided first night, walked as a player meets it, on slot 3's new Death god (slot 3 and the test files only; the
## god file is removed at the end). Tips are off in every other FLOW step, so this one makes its own Tips node and overlay (Game's children,
## freed at the end) on the FLOW settings with tips on.
## 1. The Chamber's cards in order; Descend asks "A guided first night?" and Yes deals the one guided card; the map's and Prepare's cards.
## 2. The night: the cards of TipBook.GUIDED in order (explain cards through Tips.next(), action cards met by the camera, the bar, the picked
##    Death Mark and the cast); the watchman holds his post until m_cast (set-off INF before, ~40 s after); the night is won within 30 s of the cast.
## 3. A real click on an explain card's Next goes through the tree (Input.parse_input_event): the card closes and nothing is cast on that frame.
## 4. Results: rs_gain and rs_wishes; Continue opens the Chamber; the god file reads done, night 1, no last_mission, the bag as it was.
func _flow_tutorial(step: Callable) -> void:
	var had_tips := settings.tips
	var had_seen := settings.tips_seen.duplicate()
	var out := func() -> void:
		if is_instance_valid(_tip_overlay):
			_tip_overlay.hide_card()
		var node := get_node_or_null("Tips")
		if node != null:
			remove_child(node)
			node.free()
		if is_instance_valid(_tip_overlay):
			remove_child(_tip_overlay)
			_tip_overlay.free()
		_tip_overlay = null
		_offer_up = false
		Tips.reset()
		settings.tips = had_tips
		settings.tips_seen = had_seen
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GodSlot.path(3, god_base)))
		god = null
		go_to(Screen.BOARD)
	var god_file := func() -> GodSlot: return GodSlot.read(GodSlot.path(3, god_base))
	# The cards of the screen that is up, each closed through Tips.next(), until none shows for `idle` seconds (the first may take `first`).
	var walk := func(first: float, idle: float) -> Array:
		var shown := []
		var wait := first
		while await _until(func() -> bool: return Tips.current() != &"", wait):
			var id := Tips.current()
			if shown.has(id) or TipBook.card(id).kind != &"explain":
				break
			shown.append(id)
			Tips.next()
			await get_tree().process_frame
			wait = idle
		return shown

	settings.tips = true
	settings.tips_seen = PackedStringArray()
	_add_tips()
	step.call(Tips.on() and is_instance_valid(_tip_overlay), "the guided night's FLOW makes its own tips on the FLOW settings")
	god_slot = 3
	god = GodSlot.make(3, "death", 1)
	_write_god()
	var bags_before: Dictionary = god.bags.duplicate(true)
	go_to(Screen.HUB)
	var hub := _screen_node as GodChamber
	if hub == null:
		step.call(false, "a new Death god opens the hub")
		out.call()
		return
	var h0 := Tips.history().size()
	var chamber: Array = await walk.call(10.0, 2.0)
	step.call(chamber == [&"ch_room", &"ch_bar", &"ch_table"], "tutorial: the Chamber's cards in order (%s)" % [chamber])

	# The offer, then the one guided card.
	hub.click(hub.menu_rect("descend").get_center())
	step.call(screen == Screen.HUB and _offer_up and _tip_overlay.choice_up() and god.tutorial_night == TutorialNight.PENDING,
		"tutorial: Descend asks \"A guided first night?\" and the map waits for the answer")
	_tip_overlay.handle(_flow_key(KEY_ENTER))  # Yes
	var map := _screen_node as WorldMap
	step.call(screen == Screen.WORLD and map != null and god.tutorial_night == TutorialNight.GUIDED and not _offer_up
		and god_file.call().tutorial_night == TutorialNight.GUIDED,
		"tutorial: Yes sets the guided state, writes it and opens the map")
	if map == null:
		out.call()
		return
	map.press_descend()
	var world: Array = await walk.call(10.0, 2.0)
	# The wishes card waits for the first flip (Tarot cards): turn the guided card over, as a player does, then back.
	map.flip(0)
	world.append_array(await walk.call(5.0, 2.0))
	map.flip(0)
	step.call(map.fan_open and map.cards.size() == 1 and map.cards[0].id == TutorialNight.ID,
		"tutorial: Yes deals the one guided card (%d card, %s)" % [map.cards.size(), map.cards[0].id if not map.cards.is_empty() else "-"])
	step.call(world == [&"wm_card", &"wm_wishes"], "tutorial: the map's cards in order (%s)" % [world])
	_flow_pick_card(map, 0)
	var prep := _screen_node as PrepareScreen
	if prep == null:
		step.call(false, "the guided card opens Prepare")
		out.call()
		return
	var prepare: Array = await walk.call(10.0, 2.0)
	var in_order := true
	for i in range(1, prepare.size()):
		in_order = in_order and int(TipBook.card(prepare[i]).order) > int(TipBook.card(prepare[i - 1]).order)
	step.call(prepare.has(&"pr_brief") and prepare.has(&"pr_go") and in_order and mission_id == TutorialNight.ID,
		"tutorial: Prepare's cards in TipBook order (%s)" % [prepare])
	var h1 := Tips.history().size()
	step.call(Tips.history().slice(h0) == chamber + world + prepare, "tutorial: Tips.history() holds exactly those cards")

	# The night.
	_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return _mission_up(null), 15.0)
	if not is_instance_valid(_mission) or _mission.rules() == null:
		step.call(false, "MANIFEST starts the guided night")
		out.call()
		return
	var sd := _mission.rules().director as TutorialNightDirector
	step.call(sd != null and sd.guided and not sd.night_released and god.in_night == "", "tutorial: the guided director holds the night, the clock not started")
	await _past_intro()
	var next_id := func(want: StringName, secs: float) -> bool:
		return await _until(func() -> bool: return Tips.current() == want, secs)
	var explain := func(want: StringName) -> bool:
		var up: bool = await next_id.call(want, 20.0)
		if up:
			Tips.next()
			await get_tree().process_frame
		return up
	var ok := true
	for id: StringName in [&"m_goal", &"m_task", &"m_clock"]:
		ok = ok and await explain.call(id)
	step.call(ok and sd.sets_off_in(0) == INF, "tutorial: goal, task and clock cards show in order; the watchman has no set-off yet")
	var wishes := _mission.tip_sequence().has(&"m_wishes")
	if wishes:
		ok = ok and await explain.call(&"m_wishes")
	ok = ok and await explain.call(&"m_keys")
	# m_tags: the camera moves CAM_PAN + 1 ground units.
	var up_tags: bool = await next_id.call(&"m_tags", 20.0)
	if up_tags:
		var cam := _mission._bf.camera
		var here := Iso.screen_to_ground(cam.position)
		for dir: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			_mission._pan(Iso.ground_to_screen(here + dir * (Mission.CAM_PAN + 1.0)) - cam.position)
			if _mission.tip_done(&"camera_moved"):
				break
			_mission._pan(Iso.ground_to_screen(here) - cam.position)
	var moved: bool = up_tags and await _until(func() -> bool: return Tips.current() == &"m_camera", 5.0)
	step.call(moved, "tutorial: the camera card waits for the camera to move %.0f units, then the zoom card follows" % (Mission.CAM_PAN + 1.0))
	# m_camera: a zoom step, the watchman on screen.
	if moved:
		var z0: float = _mission._bf.camera.logical_zoom()
		_mission.wheel_zoom(true)
		if absf(_mission._bf.camera.logical_zoom() - z0) < 0.001:
			_mission.wheel_zoom(false)
		var man := sd.watchman(0)
		if is_instance_valid(man):
			_mission._pan(Iso.ground_to_screen(man.ground_pos) - _mission._bf.camera.position)
	var bar_up: bool = moved and await next_id.call(&"m_bar", 5.0)
	step.call(bar_up, "tutorial: a zoom step with the watchman on screen closes the zoom card; the powers card follows")
	if bar_up:
		_mission._hud.bar.toggle()
	var arm_up: bool = bar_up and await next_id.call(&"m_arm", 5.0)
	var slot: int = _mission._slot_of("deathmark")
	step.call(arm_up and slot >= 0, "tutorial: opening the bar shows the Ready-a-power card on the Death Mark tile (slot %d)" % slot)
	step.call(sd.sets_off_in(0) == INF and not sd.night_released, "tutorial: the watchman holds his post until m_cast (sets_off_in(0) is INF)")
	if arm_up and slot >= 0:
		_mission._pick(slot)
	var cast_up: bool = arm_up and await next_id.call(&"m_cast", 5.0)
	var off := sd.sets_off_in(0)
	step.call(cast_up and sd.night_released and off > 35.0 and off <= 40.5, "tutorial: m_cast releases the night; his set-off is ~40 s (%.1f)" % off)
	if not cast_up:
		out.call()
		return
	var rules := _mission.rules()
	var man := sd.watchman(0)
	var cast_count := rules.cast_keys.size()
	if is_instance_valid(man):
		rules.cast(slot, man.ground_pos)
	step.call(rules.cast_keys.size() == cast_count + 1 and rules.cast_keys[cast_count] == "deathmark", "tutorial: Death Mark is cast on the watchman's ground")
	var won := await _until(func() -> bool: return rules.main_done, 30.0)
	step.call(won and rules.main_time > 0.0, "tutorial: the watchman dies and the night is won within 30 s of the cast")
	var asc: bool = await next_id.call(&"m_ascend", 10.0)
	step.call(asc and _mission._hud.ascend_shown(), "tutorial: m_ascend shows with the Ascend plate")
	var slice: Array = Tips.history().slice(h1)
	var m_at := slice.find(&"m_ascend")
	var want: Array = []
	for id: StringName in TipBook.GUIDED:
		if id != &"m_wishes" or wishes:
			want.append(id)
	step.call(m_at >= 0 and slice.slice(0, m_at + 1) == want, "tutorial: the night's cards are TipBook.GUIDED in order (%s)" % [slice])

	# A real click on Next, through the tree: it closes the card and casts nothing on that frame.
	var raise_slot: int = _mission._slot_of("raise")
	if raise_slot >= 0:
		_mission._pick(raise_slot)
	var casts := rules.cast_keys.size()
	var picked: int = _mission._picked_slot()
	# A press during the card's opening only finishes it (a player mashing a key must not close a card unread): click once it has landed, as a reader does.
	await _until(func() -> bool: return not _tip_overlay.animating(), 3.0)
	# A parsed event is in window pixels (the engine takes the stretch and the canvas transform off it again): the button's centre goes through both.
	var next_at: Vector2 = get_viewport().get_final_transform() * (_tip_overlay.surface().get_global_transform_with_canvas() * _tip_overlay._buttons()[0].get_center())
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = next_at
	press.global_position = next_at
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	# The engine buffers a parsed event and dispatches it with the next frame's input: the press and its frame are checked together.
	Input.parse_input_event(press)
	await get_tree().process_frame
	await get_tree().process_frame
	var closed := Tips.current() != &"m_ascend"
	var cast_now := rules.cast_keys.size() != casts
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	release.button_mask = 0
	Input.parse_input_event(release)
	await get_tree().process_frame
	await get_tree().process_frame
	step.call(closed and not cast_now and rules.cast_keys.size() == casts and raise_slot >= 0 and picked == raise_slot
		and _mission._picked_slot() == picked,
		"tutorial: a real left click on Got it (Input.parse_input_event) closes the card and casts nothing (casts %d -> %d, armed slot kept; closed %s, raise %d, armed %d -> %d, at %s)" % [
			casts, rules.cast_keys.size(), closed, raise_slot, picked, _mission._picked_slot(), next_at])
	if not closed and Tips.current() == &"m_ascend":  # the click missed the button: the Enter press is the other real input (it closes an explain card)
		var enter := _flow_key(KEY_ENTER)
		Input.parse_input_event(enter)
		await get_tree().process_frame
		await get_tree().process_frame
		var enter_up := enter.duplicate() as InputEventKey
		enter_up.pressed = false
		Input.parse_input_event(enter_up)
		await get_tree().process_frame
		step.call(Tips.current() != &"m_ascend" and rules.cast_keys.size() == casts,
			"tutorial: a real Enter press (Input.parse_input_event) closes the card and casts nothing")
	# Whatever the first cast queued (the cooldown card) is read, so F is not swallowed.
	await walk.call(1.0, 1.0)

	# Results.
	Input.parse_input_event(_flow_key(KEY_F))
	var on_results := await _until(func() -> bool: return screen == Screen.RESULTS, 8.0)
	var res := _screen_node as ResultsScreen
	step.call(on_results and res != null and res.endless, "tutorial: F ascends to the results")
	if res == null:
		out.call()
		return
	var results: Array = await walk.call(10.0, 2.0)
	step.call(results == [&"rs_gain", &"rs_wishes"] or results == [&"rs_gain"],
		"tutorial: Results show rs_gain then rs_wishes (%s; a night with no wishes shows no wish rows)" % [results])
	res.action.emit("continue")
	await get_tree().process_frame
	var saved: GodSlot = god_file.call()
	step.call(screen == Screen.HUB and _screen_node is GodChamber, "tutorial: Continue opens the Chamber")
	step.call(saved != null and saved.tutorial_night == TutorialNight.DONE and saved.night == 1 and saved.last_mission == ""
		and saved.bags == bags_before and god.tutorial_night == TutorialNight.DONE,
		"tutorial: the god file reads tutorial_night done, night 1, no last_mission, the bag as it was")
	out.call()
	step.call(Tips.live() == null and screen == Screen.BOARD and not FileAccess.file_exists(GodSlot.path(3, god_base)),
		"tutorial: the tips are freed and slot 3's file is removed")
	_flow_ended = true


## FLOW (god T1R, D7): the title's first row, Endless Night, with the real tree (no dev fill). The slots are three Empty; New, then the
## god select, Ruin; the hub at Night 1; Descend draws The Warning and its Prepare offers exactly Smite and Ember; back to the hub; Title.
## Starts and ends on the title with no god files left (the board's walk after it starts from three Empty slots).
func _flow_title_endless(step: Callable) -> void:
	var title := _screen_node as TitleScreen
	var first := String(title._menu.items[0].action) if title != null and not title._menu.items.is_empty() else ""
	var label := String(title._menu.items[0].label) if title != null and not title._menu.items.is_empty() else ""
	step.call(first == "endless" and label == "Endless Night", "the title's first row is Endless Night (%s, %s)" % [first, label])
	var out := func() -> void:
		GodTree.dev_fill = false
		_remove_gods()
		go_to(Screen.TITLE)
	if title == null:
		return
	title.action.emit("endless")
	var slots := _screen_node as SlotScreen
	step.call(screen == Screen.SLOTS and slots != null and not GodTree.dev_fill and slots.slot_line(0) == "Empty"
		and slots.slot_line(1) == "Empty" and slots.slot_line(2) == "Empty",
		"Endless Night opens the slot select, three slots Empty, the dev fill off (%s)" % [slots.slot_line(0) if slots != null else "-"])
	if slots == null:
		out.call()
		return
	slots.click(SlotScreen.BACK_RECT.get_center())
	step.call(screen == Screen.TITLE and _screen_node is TitleScreen, "Back from the slots returns to the title it came from")
	title = _screen_node as TitleScreen
	if title == null:  # Back landed elsewhere: the step above failed; stop here rather than die on a null
		out.call()
		return
	title.action.emit("endless")
	slots = _screen_node as SlotScreen
	if slots == null:
		out.call()
		return
	slots.click(slots.button_rect(0, "new").get_center())
	var pick := _screen_node as GodSelectScreen
	step.call(screen == Screen.GOD_SELECT and pick != null and god_slot == 1, "New opens the god select")
	if pick == null:
		out.call()
		return
	pick.click(GodSelectScreen.ring_rect(0).get_center())
	pick.click(GodSelectScreen.CHOOSE_RECT.get_center())
	var hub := _screen_node as GodChamber
	step.call(screen == Screen.HUB and hub != null and god != null and god.type == "ruin" and hub.lines()[6] == "Night 1",
		"choosing Ruin opens the hub at Night 1")
	if hub == null:
		out.call()
		return
	_flow_descend(hub)
	var prep := _screen_node as PrepareScreen
	var offered := PackedStringArray()
	if prep != null:
		for i in prep.tabs().size():
			offered.append_array(prep.authority_keys(i))
	offered.sort()
	step.call(screen == Screen.PREPARE and prep != null and offered == PackedStringArray(["ember", "smite"]) and not GodTree.dev_fill,
		"Descend's Prepare offers exactly Smite and Ember (%s)" % ", ".join(offered))
	if prep == null:
		out.call()
		return
	_on_prepare_action("back", prep)
	hub = _screen_node as GodChamber
	step.call(screen == Screen.HUB and hub != null, "Back from Prepare is the hub")
	if hub == null:
		out.call()
		return
	hub.click(hub.menu_rect("title").get_center())
	step.call(screen == Screen.TITLE and _screen_node is TitleScreen and god == null, "the hub's Title is the title")
	out.call()
	_flow_ended = true


## The Lantern through the real screens (god P2, spec §10, §14 P2; rulings P2-14, C6, C7, pre-flight B3, R1, R3, G3). Starts where
## `_flow_endless()` stopped: slot 1's god after Night 3, Notice 50%.
## 1. The board's ENDLESS (the board is rebuilt with `dev`, as `_flow_endless()` does), Continue on slot 1: the hub, Notice 50%, no Hunt line.
## 2. A fixture: Notice 75%, the first starting key carried 4 nights and the second 1 (so the Lantern's target is clear), a seed whose night
##    is neither the last night nor the Hunt (god P5: the Hunt is the real `hide_faithful`; the stand-in clauses of P2 are gone).
## 3. Descend, play into the night, Abandon: a lost night, Notice 100%, the hub says the Hunt is next, the file agrees; dev A is refused.
## 4. Descend: the real Tier 1 Hunt (`hide_faithful`, "Hide the Faithful", THE LANTERN HUNT, the stake in IF LOST); in the night: the Hunt's def
##    (Tier 1, the watch Lantern) and its director (a HideFaithfulDirector); the pause confirm names the stake, and Stay / Resume return to it.
## 5. The Hunt lost through the real ending (`force_end(false, "dawn")`; wins are the references'): results show the Dawn's title, the Notice
##    change and the seal; the god and its file (`last_mission == "hide_faithful"` in both, R4): the key sealed 3 nights, Notice 50%,
##    out of the loadout. Continue: the hub's seal line. Descend: another night, the sealed card refuses a pick and says why.
## 6. The title, and the board's save is what it was (C7). Ends on the board with `dev` restored.
func _flow_lantern(step: Callable) -> void:
	var was := dev
	var disk := FileAccess.get_file_as_bytes(save_path)
	var out := func() -> void:
		dev = was
		GodTree.dev_fill = false
		go_to(Screen.BOARD)
	var god_file := func() -> GodSlot: return GodSlot.read(GodSlot.path(god_slot, god_base))
	var hunt0: Dictionary = GodNight.HUNTS[0]
	dev = true
	go_to(Screen.BOARD)
	var board := _screen_node as MissionBoard
	board.click(MissionBoard.ENDLESS_RECT.get_center())
	var slots := _screen_node as SlotScreen
	if slots == null or slots.slot_line(0) == "Empty":
		step.call(false, "the Lantern walk finds slot 1 holding the endless walk's god (%s)" % [slots.slot_line(0) if slots != null else "no slot select"])
		out.call()
		return
	slots.click(slots.button_rect(0, "continue").get_center())
	var hub := _screen_node as GodChamber
	step.call(screen == Screen.HUB and hub != null and god != null and god.notice == 50 and hub.lines()[5] == "Lantern Notice 50%" and hub.status.hunt_line() == ""
		and hub.status.notice_fill() == 0.5,
		"Continue on slot 1: the hub at Lantern Notice 50%%, no Hunt line (%s)" % [god.notice if god != null else -1])
	if hub == null or god == null:
		out.call()
		return

	# The fixture: Notice 75%, a clear target, a seed that draws neither the last night nor the Hunt (R1, R3).
	if god.in_tree().size() < 2:  # a tree whose Tier 1 holds fewer than two keys of this type: learn one more (pre-flight R3)
		for key in GodTree.keys_for(god.type, 2):
			if not god.learned.has(key):
				god.learned[key] = 1
				break
	var keys := god.in_tree()
	if keys.size() < 2:
		step.call(false, "the god has two abilities in the tree for the Lantern walk (%s)" % [keys])
		out.call()
		return
	var pair := PackedStringArray([keys[0], keys[1]])
	god.notice = 75
	god.carried = {pair[0]: 4, pair[1]: 1}
	var target := god.seal_target()
	var night_now := god.night
	var last_now := god.last_mission
	var picked := ""
	var seed_used := 0
	for s in range(1, 1000):
		god.seed = s
		var d := GodNight.draw(god)
		var def := GodNight.def_for(god, d)
		if d == god.last_mission or d == String(hunt0.id) or def == null or def.has_acts():
			continue
		picked = d
		seed_used = s
		break
	if picked == "":
		step.call(false, "a seed draws a single-act night that is neither the last night nor the Hunt")
		out.call()
		return
	god.seed = seed_used
	_write_god()
	go_to(Screen.HUB)
	hub = _screen_node as GodChamber

	# Night 4 abandoned after the clock: a lost night, the Notice to 100%.
	var level := god.level
	_flow_descend(hub)
	var prep := _screen_node as PrepareScreen
	step.call(screen == Screen.PREPARE and prep != null and mission_id == picked and prep.header_text() == "PREPARE THE MANIFESTATION"
		and target == pair[0],
		"Descend at Notice 75%% draws %s (seed %d), an ordinary night; the Lantern's target is %s" % [mission_id, seed_used, target])
	if prep == null:
		out.call()
		return
	_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return _mission_up(null), 15.0)
	await _past_intro()
	await _until(func() -> bool: return god.in_night != "", 3.0)
	_open_pause()
	var ask := ""
	if is_instance_valid(_pause):
		_pause._on_gui_input(_flow_mouse(_pause._menu.rect_of("abandon").get_center()))
		ask = _pause.confirm_line()
	step.call(god.in_night == picked and ask == PauseMenu.lost_line(75) and ask.contains("Lantern Notice +25%") and ask.contains("the Lantern Hunts next"),
		"Pause in an ordinary night at Notice 75%%: the confirm says it costs Lantern Notice +25%% and that the Lantern Hunts next (%s)" % ask)
	if is_instance_valid(_pause):
		_pause._on_gui_input(_flow_mouse(_pause._menu.rect_of("abandon").get_center()))
	await _until(func() -> bool: return screen == Screen.HUB, 5.0)
	hub = _screen_node as GodChamber
	var saved: GodSlot = god_file.call()
	step.call(screen == Screen.HUB and hub != null and god.night == night_now + 1 and god.notice == 100 and god.in_night == "" and hub.status.hunt_line() != ""
		and hub.lines()[5] == "Lantern Notice 100%" and hub.status.notice_fill() == 1.0
		and hub.line == "Night %d was abandoned: a lost night. Lantern Notice +25%%." % god.night
		and saved != null and saved.notice == 100 and saved.night == god.night and saved.in_night == "",
		"Abandon after the clock: a lost night, Lantern Notice 100%%, the hub says the Hunt is next, the file agrees (%s)" % [hub.status.hunt_line() if hub != null else ""])
	if hub == null:
		out.call()
		return
	hub._unhandled_input(_flow_key(KEY_A))
	step.call(god.tier == 1 and hub.line == GodChamber.AWAKEN_HUNT, "dev A while the Hunt is due is refused (tier %d, \"%s\")" % [god.tier, hub.line])

	# The Hunt: the real Tier 1 Hunt, its name, its stake.
	var hunt_night := god.night
	var faith_before := god.faith
	var dp_before := god.divine_power
	var name_target: String = PowerBook.get_power(target).name
	_flow_descend(hub)
	prep = _screen_node as PrepareScreen
	var if_lost := ""
	if prep != null:
		for row: Array in prep.brief_rows():
			if String(row[0]) == "IF LOST":
				if_lost = String(row[1])
	step.call(screen == Screen.PREPARE and prep != null and mission_id == String(hunt0.id) and prep.header_text() == "THE LANTERN HUNT"
		and if_lost.begins_with(GodNight.hunt_stake(god)) and if_lost.contains(name_target),
		"Descend at Notice 100%% is the Hunt (%s): the header says so and IF LOST names %s (\"%s\")" % [mission_id, name_target, if_lost])
	if prep == null:
		out.call()
		return
	_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return _mission_up(null), 15.0)
	await _past_intro()
	await _until(func() -> bool: return god.in_night != "", 3.0)
	if not is_instance_valid(_mission) or _mission.rules() == null:
		step.call(false, "MANIFEST starts the Hunt")
		out.call()
		return
	var def_now := _mission.rules().mission
	var hunt_director: Variant = _mission.rules().director
	step.call(god.in_night == "hide_faithful" and mission_id == "hide_faithful" and def_now.name == "Hide the Faithful" and def_now.tier == 1
		and def_now.lantern == LanternWatch.KIND_WATCH and hunt_director is HideFaithfulDirector,
		"the Hunt is the real Hide the Faithful (%s, Tier %d, the %s lantern, a %s)" % [def_now.name, def_now.tier, def_now.lantern,
		hunt_director.get_script().get_global_name() if hunt_director != null else "no director"])
	_open_pause()
	ask = ""
	if is_instance_valid(_pause):
		_pause._on_gui_input(_flow_mouse(_pause._menu.rect_of("abandon").get_center()))
		ask = _pause.confirm_line()
		_pause._on_gui_input(_flow_mouse(_pause._menu.rect_of("stay").get_center()))
		_pause._on_gui_input(_flow_mouse(_pause._menu.rect_of("resume").get_center()))
	await get_tree().process_frame
	step.call(ask == PauseMenu.CONFIRM_HUNT % GodNight.hunt_stake(god) and not is_instance_valid(_pause) and god.in_night == String(hunt0.id),
		"Pause in the Hunt: Abandon's confirm names the stake (\"%s\"); Stay and Resume return to the night" % ask)

	# The Hunt lost: the seal.
	_mission.rules().force_end(false, "dawn")
	var decided_file: GodSlot = god_file.call()
	step.call(screen != Screen.RESULTS and god.in_night == "" and god.night == hunt_night + 1 and decided_file != null
		and decided_file.in_night == "" and decided_file.night == hunt_night + 1 and decided_file.sealed == target
		and god.last_mission == "hide_faithful" and decided_file.last_mission == "hide_faithful",
		"the Hunt is banked and written the moment it is decided, during its ending (review M1: a window closed now keeps the night)")
	var up := await _until(func() -> bool: return screen == Screen.RESULTS, 8.0)
	var banked: Dictionary = result.get("god", {})
	var hunt: Dictionary = banked.get("hunt", {})
	var lines := ResultsScreen.god_lines(result)
	var change_at := lines.find("Lantern Notice 50%  (-50%)")
	var seal_at := lines.find("The Lantern seals %s for 3 nights" % name_target)
	saved = god_file.call()
	step.call(up and not hunt.is_empty() and not bool(hunt.get("won", true)) and String(hunt.get("sealed", "")) == target and change_at >= 0 and seal_at > change_at
		and ResultsScreen.hunt_called(result) != "" and String(hunt.get("id", "")) == "hide_faithful"
		and ResultsScreen.title_for(false, String(result.get("reason", ""))) == "DAWN COMES",
		"the lost Hunt's results: the Dawn's title (%s), the Notice change, then \"The Lantern seals %s for 3 nights\", and the Hunt named (%s)"
		% [ResultsScreen.title_for(false, String(result.get("reason", ""))), name_target, ", ".join(lines)])
	step.call(god.before_hunt == picked and saved != null and saved.before_hunt == picked,
		"the night before the Hunt is remembered, in the file too (review M3: %s)" % god.before_hunt)
	step.call(god.sealed == target and god.seal_nights == 3 and god.notice == 50 and god.night == hunt_night + 1 and god.last_mission == String(hunt0.id)
		and not god.loadout.has(target) and god.faith == faith_before and god.divine_power == dp_before and god.level == level
		and saved != null and saved.sealed == target and saved.seal_nights == 3 and saved.notice == 50 and saved.night == god.night
		and saved.in_night == "" and not saved.loadout.has(target),
		"the god and its file: %s sealed 3 nights, Notice 50%%, Night %d, out of the loadout, Faith %d and Divine Power %d as before the Hunt"
		% [god.sealed, god.night, god.faith, god.divine_power])
	var res := _screen_node as ResultsScreen
	if not up or res == null:
		out.call()
		return
	res.action.emit("continue")
	hub = _screen_node as GodChamber
	step.call(screen == Screen.HUB and hub != null and hub.status.seal_line() == GodChamber.SEALED % [name_target, "3 nights"] and hub.status.hunt_line() == "",
		"Continue: the hub says \"%s\" and the Hunt is no longer next" % [hub.status.seal_line() if hub != null else ""])
	if hub == null:
		out.call()
		return

	# The next night: the sealed card cannot be picked.
	_flow_descend(hub)
	prep = _screen_node as PrepareScreen
	if prep == null:
		step.call(false, "Descend opens Prepare after the Hunt")
		out.call()
		return
	step.call(mission_id != picked and mission_id != String(hunt0.id),
		"the night after the Hunt is neither the Hunt nor the night before it (review M3: %s)" % mission_id)
	var at_tab := -1
	var at_card := -1
	for i in prep.tabs().size():
		var found := prep.authority_keys(i).find(target)
		if found >= 0:
			at_tab = i
			at_card = found
	if at_tab >= 0:
		prep.set_tab(at_tab)
		prep.click(PrepareScreen.cell_rect(at_card, prep.shown().size()).get_center())
	step.call(mission_id != String(hunt0.id) and at_tab >= 0 and prep.card_cost_text(target) == "Sealed: 3 nights" and not prep.draft.picks.has(target)
		and prep.refused_reason == "" and prep.read_only,
		"Descend after the Hunt is another night (%s); the sealed card says \"%s\" and a click on it does nothing (\"%s\")"
		% [mission_id, prep.card_cost_text(target), prep.refused_reason])
	_on_prepare_action("back", prep)
	hub = _screen_node as GodChamber
	step.call(screen == Screen.HUB and hub != null and god.night == hunt_night + 1 and god.sealed == target,
		"Back from Prepare is the hub, nothing counted (Night %d)" % [god.night + 1])
	if hub == null:
		out.call()
		return

	# The title is unchanged and the board's save is what it was (C7).
	hub.click(hub.menu_rect("title").get_center())
	step.call(screen == Screen.TITLE and god == null and FileAccess.get_file_as_bytes(save_path) == disk,
		"the Lantern left the board's save alone: the file's bytes are what they were")
	out.call()
	step.call(screen == Screen.BOARD and _screen_node is MissionBoard and not (_screen_node as MissionBoard).dev and not GodTree.dev_fill,
		"the board is rebuilt without the DEV tab, the dev fill off")
	_flow_ended = true


## The Awaken rite through the real screens (god P3, MS §1, §2, §5, §9.1; plan P3-21, P3-22; pre-flight G5). Starts where `_flow_lantern()`
## stopped (the board; slot 1 holds the Lantern walk's god) and ends on the board with `dev` restored.
## 1. The board's ENDLESS, a fixture written over slot 1 (tier 1, level 10, the bar full, Notice 50, no seal, no gift), Continue: the hub shows
##    Awaken and no gifts line.
## 2. The Hunt first: Notice 100% (fixture), Awaken opens the Hunt's Prepare ("THE LANTERN HUNT"); Back is free; Notice back to 50.
## 3. Awaken: "THE AWAKENING RITE", its five rows (RITE, WIN, LOSE, IF WON, IF LOST), IF LOST exact. MANIFEST, past the intro: `in_night` is the Cube
##    (cube_t1), the director a CubeDirector in its Plan, the clock held (time_left unchanged over a second). Real input: gate key 1 raises a gate, Enter
##    begins, and the party is in within 3 s. The pause confirm says the rite is lost and what it costs (+25%); Stay and Resume return to the night.
## 4. Win through the director's own growth path (`grow(100)`). Banked at the decision: Tier 2, +2 points, the cap 20, the gift, Notice 50, Night +1,
##    `last_mission` as before, Faith and Divine Power as before. The results: the rite's lines.
## 5. Continue: the hub has no Awaken and shows the gift. Descend: a Tier 2 night, Prepare's GIFTS row, the def's gifts. Back is free.
## 6. The god back at tier 1 capped (fixture). Awaken, MANIFEST, past the intro, lost the real way (`force_end(false, "dawn")`): Notice 75, Night +1,
##    still capped, no gift; the results say so; Continue offers Awaken again.
## 7. The title, and the board's save is what it was (C7).
func _flow_rite(step: Callable) -> void:
	var was := dev
	var disk := FileAccess.get_file_as_bytes(save_path)
	var out := func() -> void:
		dev = was
		GodTree.dev_fill = false
		go_to(Screen.BOARD)
	var god_file := func() -> GodSlot: return GodSlot.read(GodSlot.path(god_slot, god_base))
	var hunt0: Dictionary = GodNight.HUNTS[0]
	dev = true
	go_to(Screen.BOARD)
	(_screen_node as MissionBoard).click(MissionBoard.ENDLESS_RECT.get_center())
	var slots := _screen_node as SlotScreen
	if slots == null or slots.slot_line(0) == "Empty":
		step.call(false, "the rite walk finds slot 1 holding the Lantern walk's god (%s)" % [slots.slot_line(0) if slots != null else "no slot select"])
		out.call()
		return

	# 1. The fixture: a Tier 1 god at its cap with a full bar, Notice 50, nothing sealed, no gift.
	var fx: GodSlot = god_file.call()
	if fx == null or fx.in_tree().size() < 2:
		step.call(false, "slot 1 holds a god with two abilities in the tree for the rite walk (%s)" % [fx.in_tree() if fx != null else "no file"])
		out.call()
		return
	var pair := PackedStringArray([fx.in_tree()[0], fx.in_tree()[1]])
	fx.tier = 1
	fx.level = fx.cap()
	fx.divine_power = fx.need()
	fx.notice = 50
	fx.sealed = ""
	fx.seal_nights = 0
	fx.in_night = ""
	fx.before_hunt = ""
	fx.gifts = PackedStringArray()
	fx.loadout = pair.duplicate()
	fx.write(GodSlot.path(god_slot, god_base))
	slots.click(slots.button_rect(0, "continue").get_center())
	var hub := _screen_node as GodChamber
	step.call(screen == Screen.HUB and hub != null and god != null and god.tier == 1 and god.level == 10 and god.capped() and god.divine_power == god.need()
		and hub.lines()[2] == "AWAKEN TO GROW" and god.notice == 50 and god.seal_nights == 0 and god.gifts.is_empty(),
		"Continue on the fixture: Tier 1, level 10, the bar full, Notice 50%%, nothing sealed (%s)" % [hub.lines() if hub != null else []])
	step.call(hub != null and hub.status.awaken_shown() and not hub.status.awaken_dim() and hub.status.gifts_line() == "" and hub.hint_text().contains("A: Awaken"),
		"the hub shows Awaken (not dim), no gifts line, and the A hint")
	if hub == null or god == null:
		out.call()
		return
	var night0 := god.night
	var last0 := god.last_mission
	var faith0 := god.faith
	var dp0 := god.divine_power
	var points0 := god.points

	# 2. The Hunt first.
	god.notice = 100
	_write_god()
	go_to(Screen.HUB)
	hub = _screen_node as GodChamber
	hub.click(hub.menu_rect("awaken").get_center())
	var prep := _screen_node as PrepareScreen
	step.call(screen == Screen.PREPARE and prep != null and mission_id == String(hunt0.id) and prep.header_text() == "THE LANTERN HUNT" and god.night == night0,
		"Awaken at Notice 100%% opens the Hunt, not the rite (%s, \"%s\")" % [mission_id, prep.header_text() if prep != null else ""])
	if prep == null:
		out.call()
		return
	_on_prepare_action("back", prep)
	hub = _screen_node as GodChamber
	step.call(screen == Screen.HUB and hub != null and god.night == night0 and god.in_night == "", "Back from the Hunt's Prepare is the hub, free")
	god.notice = 50
	_write_god()
	go_to(Screen.HUB)
	hub = _screen_node as GodChamber

	# 3. The rite: Prepare, the night, real input, the pause.
	if not await _flow_enter_rite(step, hub):
		out.call()
		return
	var d := _mission.rules().director as CubeDirector
	var rules := _mission.rules()
	var def_now := rules.mission
	step.call(god.in_night == RiteBook.SAPLING and def_now.tier == 1 and d != null and d.rite_id() == RiteBook.SAPLING and d.phase == CubeDirector.Phase.PLAN
		and d.layer != null,
		"MANIFEST: the rite's night is the god's (in_night %s, Tier %d, a CubeDirector, in its Plan)" % [god.in_night, def_now.tier])
	if d == null or d.layer == null:
		out.call()
		return
	var left0 := rules.time_left
	await _pass(1.0)
	step.call(d.phase == CubeDirector.Phase.PLAN and is_equal_approx(rules.time_left, left0) and not _mission.in_intro(),
		"the Plan holds the night: the clock does not move over a second (%.2f -> %.2f)" % [left0, rules.time_left])
	var gate0: bool = d.raised[0]
	d.layer.handle(_flow_key(KEY_1))
	step.call(d.raised[0] != gate0, "gate key 1 turns a gate stone in the Plan (%s -> %s)" % [gate0, d.raised[0]])
	_open_pause()
	var ask := ""
	if is_instance_valid(_pause):
		_pause._on_gui_input(_flow_mouse(_pause._menu.rect_of("abandon").get_center()))
		ask = _pause.confirm_line()
		_pause._on_gui_input(_flow_mouse(_pause._menu.rect_of("stay").get_center()))
		_pause._on_gui_input(_flow_mouse(_pause._menu.rect_of("resume").get_center()))
	await get_tree().process_frame
	step.call(ask == PauseMenu.rite_line(50) and ask.contains("Lantern Notice +25%") and not is_instance_valid(_pause) and god.in_night == RiteBook.SAPLING,
		"Pause in the rite: Abandon's confirm says it is lost and costs Notice +25%% (\"%s\"); Stay and Resume return to the night" % ask)
	var planning := d.phase == CubeDirector.Phase.PLAN
	d.layer.handle(_flow_key(KEY_ENTER))
	var first := int(d.chamber.party_at(0).soldiers) + 1
	var came := await _until(func() -> bool: return d.phase == CubeDirector.Phase.FIGHT and d.party() != null and d.party().left() >= first, 3.0)
	await _pass(0.5)
	step.call(planning and came and d.parties_sent == 1 and d.phase == CubeDirector.Phase.FIGHT and rules.time_left < left0,
		"Enter begins the Fight: from the Plan, the first party (%d men) is in within 3 s and the clock runs (%.2f -> %.2f)" % [first, left0, rules.time_left])

	# 4. Won the real way: the tree's growth through the director's own path.
	d.grow(100.0)
	var decided := await _until(func() -> bool: return god.in_night == "", 6.0)
	var won_file: GodSlot = god_file.call()
	step.call(decided and god.tier == 2 and god.points == points0 + 2 and god.cap() == 20 and not god.capped()
		and god.gifts == PackedStringArray([RiteBook.WATCHFUL_BELL]) and god.notice == 50 and god.night == night0 + 1 and god.last_mission == last0
		and god.faith == faith0 and god.divine_power == dp0,
		"the ripened tree banked at the decision: Tier 2, +2 points, the cap 20, the gift, Notice 50, Night %d, last mission and Faith and Divine Power as before (tier %d, %s)"
		% [night0 + 1, god.tier, god.gifts])
	step.call(won_file != null and won_file.tier == 2 and won_file.gifts == god.gifts and won_file.points == god.points and won_file.in_night == ""
		and won_file.notice == 50 and won_file.night == night0 + 1,
		"and the god's file agrees the moment it is decided (a window closed during the ending keeps the rite)")
	var up := await _until(func() -> bool: return screen == Screen.RESULTS, 24.0)
	var banked: Dictionary = result.get("god", {})
	var rite: Dictionary = banked.get("rite", {})
	var lines := ResultsScreen.god_lines(result)
	var stolen_at := -1
	for i in lines.size():
		if lines[i].begins_with("Stolen: The Watchful Bell"):
			stolen_at = i
	step.call(up and bool(rite.get("won", false)) and String(rite.get("gift", "")) == RiteBook.WATCHFUL_BELL and lines.has("Tier 2: Omen")
		and lines.has("+2 ability points") and stolen_at > lines.find("Tier 2: Omen") and ResultsScreen.rite_called(result) != ""
		and String(result.get("reason", "")) == "ripened" and bool(result.get("goal", {}).get("done", false)),
		"the won rite's results: the goal done, the Tier and the Stolen lines, the rite named (%s)" % [", ".join(lines)])
	var res := _screen_node as ResultsScreen
	if not up or res == null:
		out.call()
		return

	# 5. The hub after: no Awaken, the gift; a Tier 2 night carries it.
	res.action.emit("continue")
	hub = _screen_node as GodChamber
	step.call(screen == Screen.HUB and hub != null and not hub.status.awaken_shown() and hub.status.gifts_line() == GodChamber.GIFTS_LINE % RiteBook.gift_name(RiteBook.WATCHFUL_BELL),
		"Continue: the hub has no Awaken and says \"%s\"" % [hub.status.gifts_line() if hub != null else ""])
	if hub == null:
		out.call()
		return
	_flow_descend(hub)
	prep = _screen_node as PrepareScreen
	var gifts_row := ""
	if prep != null:
		for row: Array in prep.brief_rows():
			if String(row[0]) == "GIFTS":
				gifts_row = String(row[1])
	var next_def := GodNight.def_for(god, mission_id, night_town, night_tier) if prep != null else null
	step.call(screen == Screen.PREPARE and prep != null and next_def != null and next_def.tier == 2 and not prep.is_rite()
		and gifts_row == RiteBook.gift_effect(RiteBook.WATCHFUL_BELL) and next_def.gifts == PackedStringArray([RiteBook.WATCHFUL_BELL]),
		"Descend is a Tier 2 night (%s): Prepare's GIFTS row says \"%s\" and the night's def carries the gift" % [mission_id, gifts_row])
	if prep == null:
		out.call()
		return
	_on_prepare_action("back", prep)
	hub = _screen_node as GodChamber
	step.call(screen == Screen.HUB and hub != null and god.night == night0 + 1, "Back from Prepare is the hub, nothing counted")

	# 6. Lost the real way: the god put back at the cap with no gift.
	god.tier = 1
	god.level = god.cap()
	god.divine_power = god.need()
	god.points = points0
	god.gifts = PackedStringArray()
	god.notice = 50
	_write_god()
	go_to(Screen.HUB)
	hub = _screen_node as GodChamber
	step.call(hub != null and hub.status.awaken_shown() and god.capped() and god.gifts.is_empty(), "the fixture again: Tier 1 at the cap, Awaken offered")
	if hub == null or not await _flow_enter_rite(step, hub):
		out.call()
		return
	var lost_night := god.night
	_mission.rules().force_end(false, "dawn")
	var lost_file: GodSlot = god_file.call()
	step.call(god.in_night == "" and god.tier == 1 and god.capped() and god.notice == 75 and god.night == lost_night + 1 and god.gifts.is_empty()
		and god.points == points0 and god.last_mission == last0 and lost_file != null and lost_file.notice == 75 and lost_file.night == lost_night + 1
		and lost_file.tier == 1 and lost_file.in_night == "",
		"the lost rite is banked at the decision: Tier 1 and capped, no gift, Notice 75, Night %d, the file agrees (Notice %d)" % [lost_night + 1, god.notice])
	up = await _until(func() -> bool: return screen == Screen.RESULTS, 8.0)
	banked = result.get("god", {})
	rite = banked.get("rite", {})
	lines = ResultsScreen.god_lines(result)
	step.call(up and not rite.is_empty() and not bool(rite.get("won", true)) and lines.has("The god is still capped. Awaken again when ready.")
		and lines.has("Lantern Notice 75%  (+25%)") and ResultsScreen.rite_called(result) != "" and not bool(result.get("goal", {}).get("done", true)),
		"the lost rite's results: the goal missed, the god still capped, Notice +25%% (%s)" % [", ".join(lines)])
	res = _screen_node as ResultsScreen
	if not up or res == null:
		out.call()
		return
	res.action.emit("continue")
	hub = _screen_node as GodChamber
	step.call(screen == Screen.HUB and hub != null and hub.status.awaken_shown() and god.notice == 75,
		"Continue: Awaken is offered again at Notice 75%")
	if hub == null:
		out.call()
		return

	# 7. The title is unchanged and the board's save is what it was (C7).
	hub.click(hub.menu_rect("title").get_center())
	step.call(screen == Screen.TITLE and god == null and FileAccess.get_file_as_bytes(save_path) == disk,
		"the rite left the board's save alone: the file's bytes are what they were")
	out.call()
	step.call(screen == Screen.BOARD and _screen_node is MissionBoard and not (_screen_node as MissionBoard).dev and not GodTree.dev_fill,
		"the board is rebuilt without the DEV tab, the dev fill off")
	_flow_ended = true


## A level-20 god through The Young Tree (higher Awakens §8), after `_flow_rite()` and on the same slot 1: it starts and ends on the board with
## `dev` restored. A fixture (tier 2, level 20, the bar full, Notice 0, the Watchful Bell): the hub offers Awaken; Prepare names the rite and its
## gift; the Cube's second chamber (three entrances, eight gate slots) opens in its Plan; `grow(100)` wins Tier 3 and Walls that Hold; the hub then
## shows two gifts and no Awaken, and the next night's def carries both.
func _flow_higher_rite(step: Callable) -> void:
	var was := dev
	var disk := FileAccess.get_file_as_bytes(save_path)
	var out := func() -> void:
		dev = was
		GodTree.dev_fill = false
		go_to(Screen.BOARD)
	var god_file := func() -> GodSlot: return GodSlot.read(GodSlot.path(god_slot, god_base))
	var both := PackedStringArray([RiteBook.WATCHFUL_BELL, RiteBook.WALLS_THAT_HOLD])
	dev = true
	go_to(Screen.BOARD)
	(_screen_node as MissionBoard).click(MissionBoard.ENDLESS_RECT.get_center())
	var slots := _screen_node as SlotScreen
	var fx: GodSlot = god_file.call() if slots != null else null
	if fx == null or fx.in_tree().size() < 2:
		step.call(false, "slot 1 holds a god with two abilities in the tree for the higher rite's walk (%s)" % [fx.in_tree() if fx != null else "no file"])
		out.call()
		return
	var pair := PackedStringArray([fx.in_tree()[0], fx.in_tree()[1]])
	fx.tier = 2
	fx.level = fx.cap()
	fx.divine_power = fx.need()
	fx.notice = 0
	fx.sealed = ""
	fx.seal_nights = 0
	fx.in_night = ""
	fx.before_hunt = ""
	fx.gifts = PackedStringArray([RiteBook.WATCHFUL_BELL])
	fx.loadout = pair.duplicate()
	fx.write(GodSlot.path(god_slot, god_base))
	slots.click(slots.button_rect(0, "continue").get_center())
	var hub := _screen_node as GodChamber
	step.call(screen == Screen.HUB and hub != null and god != null and god.tier == 2 and god.level == 20 and god.capped() and god.notice == 0
		and hub.status.awaken_shown() and not hub.status.awaken_dim()
		and hub.status.gifts_line() == GodChamber.GIFTS_LINE % RiteBook.gift_name(RiteBook.WATCHFUL_BELL),
		"Continue on the level-20 fixture: Tier 2, the bar full, Notice 0, the Watchful Bell, and the hub offers Awaken (%s)" % [hub.lines() if hub != null else []])
	if hub == null or god == null:
		out.call()
		return
	var night0 := god.night
	var points0 := god.points
	if not await _flow_enter_rite(step, hub, RiteBook.YOUNG):
		out.call()
		return
	var d := _mission.rules().director as CubeDirector
	var rules := _mission.rules()
	var def_now := rules.mission
	step.call(god.in_night == RiteBook.YOUNG and def_now.tier == 2 and d != null and d.rite_id() == RiteBook.YOUNG and d.phase == CubeDirector.Phase.PLAN
		and d.layer != null and d.maze.entrance_spawns().size() == 3 and d.maze.slots().size() == 8,
		"MANIFEST: The Young Tree (in_night %s, Tier %d) opens in its Plan with three entrances and eight gate slots" % [god.in_night, def_now.tier])
	if d == null or d.layer == null:
		out.call()
		return
	var left0 := rules.time_left
	await _pass(1.0)
	step.call(d.phase == CubeDirector.Phase.PLAN and is_equal_approx(rules.time_left, left0),
		"its Plan holds the clock over a second (%.2f -> %.2f)" % [left0, rules.time_left])
	var free := d.stones_free()
	var fits := d.maze.reaches_with([7] as Array[int])
	d.layer.handle(_flow_key(KEY_8))
	var refused := _mission._hud.banners().has(CubeDirector.NO_ROUTE)
	step.call(d.raised[7] and d.stones_free() == free - 1 if fits else not d.raised[7] and d.stones_free() == free and refused,
		"gate key 8 raises the eighth slot, or is refused in words (raised %s, refused %s)" % [d.raised[7], refused])
	var planning := d.phase == CubeDirector.Phase.PLAN
	d.layer.handle(_flow_key(KEY_ENTER))
	var first := int(d.chamber.party_at(0).soldiers) + 1
	var came := await _until(func() -> bool: return d.phase == CubeDirector.Phase.FIGHT and d.party() != null and d.party().left() >= first, 3.0)
	await _pass(0.5)
	step.call(planning and came and d.parties_sent == 1 and d.phase == CubeDirector.Phase.FIGHT and rules.time_left < left0,
		"Enter begins The Young Tree's Fight: from the Plan, the first party (%d men) is in within 3 s and the clock runs (%.2f -> %.2f)" % [first, left0, rules.time_left])

	d.grow(100.0)
	var decided := await _until(func() -> bool: return god.in_night == "", 6.0)
	var won_file: GodSlot = god_file.call()
	step.call(decided and god.tier == 3 and god.points == points0 + 2 and god.cap() == 30 and not god.capped() and god.gifts == both
		and god.notice == 0 and god.night == night0 + 1 and won_file != null and won_file.tier == 3 and won_file.gifts == both and won_file.in_night == "",
		"the Young Tree banked and written at the decision: Tier 3, +2 points, the cap 30, both gifts (tier %d, %s)" % [god.tier, god.gifts])
	var up := await _until(func() -> bool: return screen == Screen.RESULTS, 24.0)
	var banked: Dictionary = result.get("god", {})
	var rite: Dictionary = banked.get("rite", {})
	var lines := ResultsScreen.god_lines(result)
	var stolen := false
	for line in lines:
		stolen = stolen or line.begins_with("Stolen: " + RiteBook.gift_name(RiteBook.WALLS_THAT_HOLD))
	step.call(up and bool(rite.get("won", false)) and String(rite.get("gift", "")) == RiteBook.WALLS_THAT_HOLD and lines.has("Tier 3: Wrath") and stolen
		and String(result.get("reason", "")) == "ripened",
		"its results say \"Tier 3: Wrath\" and Walls that Hold (%s)" % [", ".join(lines)])
	var res := _screen_node as ResultsScreen
	if not up or res == null:
		out.call()
		return
	res.action.emit("continue")
	hub = _screen_node as GodChamber
	var shown := hub.status.gifts_line() if hub != null else ""
	step.call(screen == Screen.HUB and hub != null and not hub.status.awaken_shown()
		and shown == GodChamber.GIFTS_LINE % ", ".join(PackedStringArray([RiteBook.gift_name(both[0]), RiteBook.gift_name(both[1])])),
		"Continue: the hub has no Awaken and shows two gifts (\"%s\")" % shown)
	if hub == null:
		out.call()
		return
	_flow_descend(hub)
	var prep := _screen_node as PrepareScreen
	var next_def := GodNight.def_for(god, mission_id, night_town, night_tier) if prep != null else null
	step.call(screen == Screen.PREPARE and next_def != null and not prep.is_rite() and next_def.gifts == both,
		"the next night's def carries both gifts (%s)" % [next_def.gifts if next_def != null else PackedStringArray()])
	if prep == null:
		out.call()
		return
	_on_prepare_action("back", prep)
	hub = _screen_node as GodChamber
	if hub == null:
		step.call(false, "Back from Prepare is the hub after the higher rite")
		out.call()
		return
	hub.click(hub.menu_rect("title").get_center())
	step.call(screen == Screen.TITLE and god == null and FileAccess.get_file_as_bytes(save_path) == disk,
		"the higher rite left the board's save alone: the file's bytes are what they were")
	out.call()
	step.call(screen == Screen.BOARD and _screen_node is MissionBoard and not (_screen_node as MissionBoard).dev and not GodTree.dev_fill,
		"the board is rebuilt after the higher rite without the DEV tab, the dev fill off")
	_flow_ended = true


## Awaken from the hub, Prepare's rite page, MANIFEST and into the night past its intro (FLOW, god P3): the rite's header and rows are checked,
## nothing is drafted (the rite takes the whole tree). `id` is the rite the god's level opens, The Sapling's by default; a higher rite's page must
## also name it, the tier it opens and its gift. False (and a failed step) when the screens do not come up.
func _flow_enter_rite(step: Callable, hub: GodChamber, id := RiteBook.SAPLING) -> bool:
	hub.click(hub.menu_rect("awaken").get_center())
	var prep := _screen_node as PrepareScreen
	var labels := PackedStringArray()
	var if_lost := ""
	var rite_named := ""
	var if_won := ""
	if prep != null:
		for row: Array in prep.brief_rows():
			labels.append(String(row[0]))
			if String(row[0]) == "IF LOST":
				if_lost = String(row[1])
			elif String(row[0]) == "RITE":
				rite_named = String(row[1])
			elif String(row[0]) == "IF WON":
				if_won = String(row[1])
	step.call(screen == Screen.PREPARE and prep != null and mission_id == id and prep.header_text() == PrepareScreen.RITE_HEADER
		and labels == PackedStringArray(["RITE", "WIN", "LOSE", "IF WON", "IF LOST"]) and if_lost == "Lantern Notice +25%; the god stays capped",
		"Awaken opens THE AWAKENING RITE (%s): its five rows and IF LOST \"%s\"" % [", ".join(labels), if_lost])
	if prep == null or mission_id != id:
		return false
	if id != RiteBook.SAPLING:
		var row := RiteBook.row(id)
		var next_tier := god.tier + 1
		step.call(rite_named == String(row.name) and if_won.contains("Tier %d: %s" % [next_tier, TierBook.tier_name(next_tier)])
			and if_won.contains(RiteBook.gift_name(String(row.gift))),
			"Prepare names %s and its gift (\"%s\")" % [rite_named, if_won])
	_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return _mission_up(null), 15.0)
	await _past_intro()
	await _until(func() -> bool: return god.in_night != "", 3.0)
	return is_instance_valid(_mission) and _mission.rules() != null


## FLOW (god P1, ruling P11): a board night's bank is a test bank -- flagged, no believers, no progress line, its first clear's fastest
## time among the bests -- and no tier has opened by it.
func _test_bank(bank: Dictionary) -> bool:
	return bool(bank.get("test", false)) and not bank.has("believers") and not bank.has("progress") and save.descend.open_tier == 1 \
		and save.descend.believers == 0 and _bests_text(bank).contains("Fastest clear")


## The bests a test bank reports, comma-joined (FLOW).
func _bests_text(bank: Dictionary) -> String:
	return ", ".join(PackedStringArray(bank.get("bests", PackedStringArray())))


## The night's wishes by id, in the order heard (FLOW, v0.11 M1).
func _wish_ids() -> PackedStringArray:
	var out := PackedStringArray()
	if is_instance_valid(_mission) and _mission.descent() != null:
		for w in _mission.descent().wishes:
			out.append(w.def.id)
	return out


## The steps from before the tier board (FLOW, v0.11 M1) play Last Judgement, The Long Night and their drafts with no upgrades bought,
## so the tiers' own budgets are checked. Every tier and power is open on the board whatever the save says (god P1, ruling C3), so the
## veteran's open tiers and unlocked powers are no longer set here.
func _veteran() -> void:
	save.descend.dp_bought = 0
	save.descend.slot_bought = 0


## The Long Night through the screens (v0.09), from the board: Act I won on its clock, the choice card, the re-draft,
## Act II (one building counted once), Act III ended on its clock for the night's results; then a restart in Act I and
## the way out through Pause. Ends on the board.
func _flow_night(step: Callable) -> void:
	var kit := MissionBook.long_night().default_loadout
	(_screen_node as MissionBoard).choose(MissionBook.LONG_NIGHT)
	var prep: PrepareScreen = _screen_node as PrepareScreen
	step.call(screen == Screen.PREPARE and prep != null and prep.mission.id == MissionBook.LONG_NIGHT
		and prep.draft.slots == 6 and prep.draft.capacity == 16 and mission_id == MissionBook.LONG_NIGHT,
		"picking The Long Night opens its draft on Tier 5's 6 slots and 16 DP (v0.11 M1)")
	step.call(prep.draft.picks == kit, "its first Prepare opens on the night's default loadout (%s)" % ",".join(prep.draft.picks))
	prep.draft.preselect(kit)
	_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return screen == Screen.MISSION and is_instance_valid(_mission) and _mission.started(), 5.0)
	await _past_intro()
	step.call(screen == Screen.MISSION and is_instance_valid(_mission) and loadout == kit
		and _mission.act() != null and _mission.act().id == "omen" and _mission.night() != null,
		"MANIFEST starts the night in Act I, The Omen (%s)" % ",".join(loadout))

	# Act I wins by stopping the warning (v0.11 M1: its clock no longer wins), and the interlude after it is for that act.
	(_mission.rules().director as WarningDirector).warning_dead = true
	var inter := await _until(func() -> bool: return screen == Screen.INTERLUDE and not _fading, 6.0)
	var card: InterludeScreen = _screen_node as InterludeScreen
	step.call(inter and card != null and card.choices.size() == 2 and bool(result.get("won", false))
		and is_instance_valid(_mission) and _mission.process_mode == Node.PROCESS_MODE_DISABLED,
		"Act I ending opens the interlude with two choices, over the frozen town")
	step.call(InterludeScreen.act_name(String(result.get("mission", ""))) == "Act I: The Omen"
		and card != null and card.act_name(String(result.get("mission", ""))) == "Act I: The Omen",
		"the interlude is for the act just played (%s)" % InterludeScreen.act_name(String(result.get("mission", ""))))
	var night: NightState = _mission.night()
	var same_night := true
	for a: ActDef in _mission.next_choices():
		same_night = same_night and a.night == night
	step.call(same_night and night.results.size() == 1, "each act that may follow reads the night being played")

	# The choice card: the Festival, then the re-draft with BEGIN, the same mission kept.
	var first := _mission
	card.choose("festival")
	card.action.emit("draft")
	await get_tree().process_frame
	prep = _screen_node as PrepareScreen
	step.call(screen == Screen.PREPARE and prep != null and prep.confirm_label == "BEGIN" and is_instance_valid(first)
		and _mission == first and prep.mission.id == "festival" and prep.draft.slots == 6 and prep.draft.capacity == 16,
		"Choose powers shows the Festival's draft with BEGIN and the tier's 6 slots and 16 DP, the mission still alive")
	prep.draft.preselect(kit)
	_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return screen == Screen.MISSION and not _fading and _mission.act().id == "festival", 5.0)
	await _past_intro()
	step.call(screen == Screen.MISSION and _mission == first and _mission.act().id == "festival"
		and _mission.night().path == "festival", "BEGIN plays Act II, the Festival (path %s)" % _mission.night().path)

	# One destroyed building counts once: only the act's own Rules is listening.
	var houses: Array[Structure] = []
	for s: Structure in _mission._town._built:
		if s.kind == Structure.Kind.HOUSE and s.role == &"house":
			houses.append(s)
	var listening := 0
	for c: Dictionary in _mission._bf.ctx.env.structure_destroyed.get_connections():
		if (c.callable as Callable).get_object() is Rules:
			listening += 1
	var down0: int = _mission.rules().buildings_down
	if not houses.is_empty():
		_mission.rules()._on_structure_destroyed(houses[0], &"stone")
	step.call(not houses.is_empty() and listening == 1 and _mission.rules().buildings_down == down0 + 1 and down0 == 0,
		"one building down counts once: %d Rules listening, buildings_down %d" % [listening, _mission.rules().buildings_down])

	# Act II ends on its clock: the last choice is a single line, and Prepare for Act III.
	_mission.rules().time_left = 0.01
	inter = await _until(func() -> bool: return screen == Screen.INTERLUDE and not _fading, 6.0)
	card = _screen_node as InterludeScreen
	step.call(inter and card != null and card.choices.size() == 1 and _mission.night().results.size() == 2
		and InterludeScreen.act_name(String(result.get("mission", ""))) == "Act II: The Festival",
		"Act II ending opens the interlude with one choice (%s)" % InterludeScreen.act_name(String(result.get("mission", ""))))
	card.action.emit("draft")
	await get_tree().process_frame
	prep = _screen_node as PrepareScreen
	step.call(screen == Screen.PREPARE and prep != null and prep.confirm_label == "BEGIN" and _mission == first
		and prep.draft.slots == 6 and prep.draft.capacity == 16, "Choose powers shows Act III's draft with BEGIN, the tier's 6 slots and 16 DP")
	prep.draft.preselect(kit)
	_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return screen == Screen.MISSION and not _fading and _mission.act().id == "judgement", 5.0)
	# The festival held: Act III's director posts the marshals while the act is built, before its HUD exists -- the
	# banner is held and shown after the intro's (v0.09 final review; before, it was lost).
	var shown: PackedStringArray = _mission._hud.banners() if is_instance_valid(_mission._hud) else PackedStringArray()
	step.call(shown.has("THE SOLDIERS TAKE THE GATES"), "the held festival's carry-over banner shows (%s)" % ", ".join(shown))
	await _past_intro()
	step.call(screen == Screen.MISSION and _mission.act().id == "judgement", "BEGIN plays Act III, Judgement")

	# Act III ends on its clock: the night's results.
	_mission.rules().time_left = 0.01
	var over := await _until(func() -> bool: return screen == Screen.RESULTS, 6.0)
	var acts: Array = result.get("acts", [])
	step.call(over and _screen_node is ResultsScreen and acts.size() == 3 and String(result.get("path", "")) == "festival"
		and result.has("rank") and String(result.get("reason", "")) == "timeout" and not bool(result.get("won", true)),
		"Act III ending reports the night: %d acts, path %s, rank %s, %s" % [acts.size(), result.get("path", "?"),
		result.get("rank", "?"), result.get("reason", "?")])
	on_action("results:missions")
	await get_tree().process_frame
	step.call(screen == Screen.BOARD and not is_instance_valid(_mission), "Missions from the night's results returns to the board")

	# A restart in Act I is a fresh night, and so is one in Act II; Pause then Missions leaves it.
	(_screen_node as MissionBoard).choose(MissionBook.LONG_NIGHT)
	_on_prepare_action("manifest", _screen_node as PrepareScreen)
	await _until(func() -> bool: return _mission_up(null), 5.0)
	await _past_intro()
	var old := _mission
	_open_pause()
	on_action("pause:restart")
	await _until_restarted(old, 5.0)
	await _past_intro()
	step.call(_mission != old and _mission.act() != null and _mission.act().id == "omen" and _mission.night().results.is_empty(),
		"Restart in Act I is a fresh night, Act I again (%s)" % _mission.act().id)
	_mission.rules().time_left = 0.01
	await _until(func() -> bool: return screen == Screen.INTERLUDE and not _fading, 6.0)
	card = _screen_node as InterludeScreen
	card.choose("procession")
	card.action.emit("draft")
	await get_tree().process_frame
	_on_prepare_action("manifest", _screen_node as PrepareScreen)
	await _until(func() -> bool: return screen == Screen.MISSION and not _fading and _mission.act().id == "procession", 5.0)
	step.call(_mission.act().id == "procession" and _mission.night().path == "procession" and _mission.night().results.size() == 1,
		"a night through the Procession (path %s)" % _mission.night().path)
	old = _mission
	_open_pause()
	on_action("pause:restart")
	await _until_restarted(old, 5.0)
	await _past_intro()
	var live := 0
	for c: Dictionary in _mission._bf.ctx.env.structure_destroyed.get_connections():
		if (c.callable as Callable).get_object() is Rules:
			live += 1
	step.call(_mission != old and _mission.act().id == "omen" and _mission.night().results.is_empty()
		and _mission.night().path == "" and live == 1 and _mission.rules().buildings_down == 0,
		"Restart in Act II is a fresh night from Act I, one Rules listening (%s)" % _mission.act().id)

	# Review focus 2: Esc on the interlude leaves the night for the board.
	_mission.rules().time_left = 0.01
	await _until(func() -> bool: return screen == Screen.INTERLUDE and not _fading, 6.0)
	(_screen_node as InterludeScreen).action.emit("missions")
	await get_tree().process_frame
	step.call(screen == Screen.BOARD and _screen_node is MissionBoard and not is_instance_valid(_mission) and not _between_acts,
		"Esc on the interlude returns to the board, the night gone")

	# BEGIN, then Esc on Prepare and Esc on the interlude before its fade is out (v0.09 final review): both are ignored,
	# and the night carries on into Act II. Before, they freed the mission under the fade, which stayed black for good.
	(_screen_node as MissionBoard).choose(MissionBook.LONG_NIGHT)
	_on_prepare_action("manifest", _screen_node as PrepareScreen)
	await _until(func() -> bool: return _mission_up(null), 5.0)
	await _past_intro()
	await _night_to_redraft("festival")
	_on_prepare_action("manifest", _screen_node as PrepareScreen)
	_on_prepare_action("back", _screen_node as PrepareScreen)
	if _screen_node is InterludeScreen:
		(_screen_node as InterludeScreen).action.emit("missions")
	var in_act2 := func() -> bool:
		return screen == Screen.MISSION and not _fading and is_instance_valid(_mission) and _mission.act().id == "festival"
	var carried: bool = await _until(in_act2, 5.0)
	step.call(carried and _fader.is_clear() and is_instance_valid(_mission) and _mission.act().id == "festival",
		"Esc during BEGIN's fade is ignored: Act II begins and the fade clears (%s)" % Screen.keys()[screen])

	# Review focus 2: Pause, then Change powers mid-night, in Act II: the night's own draft, nothing left of it.
	await _past_intro()
	_open_pause()
	on_action("pause:change")
	await get_tree().process_frame
	var draft := _screen_node as PrepareScreen
	step.call(screen == Screen.PREPARE and draft != null and draft.mission.id == MissionBook.LONG_NIGHT
		and draft.confirm_label != "BEGIN" and not is_instance_valid(_mission) and not _between_acts,
		"Change powers in Act II opens the night's draft, the mission gone")

	# The night gone some other way while BEGIN's fade is out: the fade lifts over what is up, and MANIFEST works again.
	_on_prepare_action("manifest", draft)
	await _until(func() -> bool: return _mission_up(null), 5.0)
	await _past_intro()
	await _night_to_redraft("procession")
	_on_prepare_action("manifest", _screen_node as PrepareScreen)
	go_to(Screen.BOARD)
	var lifted := await _until(func() -> bool: return not _fading, 3.0)
	step.call(lifted and screen == Screen.BOARD and _fader.is_clear() and not is_instance_valid(_mission),
		"a night gone during BEGIN's fade leaves the fade clear over the board")
	(_screen_node as MissionBoard).choose(MissionBook.LONG_NIGHT)
	_on_prepare_action("manifest", _screen_node as PrepareScreen)
	# A fresh mission's shader prewarm took over 5 s on some runs this late in the test: the new waits allow 10.
	var again := await _until(func() -> bool: return _mission_up(null), 10.0)
	step.call(again and _mission.act().id == "omen", "and MANIFEST starts the night again (up: %s, %s, fading %s, act %s)" % [again,
		Screen.keys()[screen], _fading, _mission.act().id if is_instance_valid(_mission) and _mission.act() != null else "-"])
	await _past_intro()

	# Pause, then Restart while BEGIN's fade comes back in (v0.09 final review): kept, and run once the fade is over -- a
	# fresh night from Act I, as from _faded_into_mission()'s fade-in.
	await _night_to_redraft("festival")
	_on_prepare_action("manifest", _screen_node as PrepareScreen)
	var fading_in := await _until(func() -> bool: return _fading_in, 3.0)
	var carrying := _mission
	_open_pause()
	on_action("pause:restart")
	step.call(fading_in and _mission_queued and _mission == carrying,
		"a Restart during BEGIN's fade-in is kept for when it ends (fading in: %s)" % fading_in)
	var carried_id := carrying.get_instance_id()  # the lambda keeps the id: the night it carried is freed by the Restart
	var restarted := await _until(func() -> bool: return _mission_up(null) and _mission.get_instance_id() != carried_id, 10.0)
	step.call(restarted and _mission.act().id == "omen" and _mission.night().results.is_empty(),
		"and then restarts the night from Act I (up: %s, %s, fading %s, act %s)" % [restarted, Screen.keys()[screen], _fading,
		_mission.act().id if is_instance_valid(_mission) and _mission.act() != null else "-"])
	await _past_intro()
	_open_pause()
	on_action("pause:missions")
	await get_tree().process_frame
	step.call(screen == Screen.BOARD and _screen_node is MissionBoard and not is_instance_valid(_mission)
		and not is_instance_valid(_pause), "Missions from the pause menu leaves the night for the board")
	_flow_ended = true


## From Act I up and running: end it on its clock, choose `path` on the card and open the re-draft with BEGIN.
func _night_to_redraft(path: String) -> void:
	_mission.rules().time_left = 0.01
	await _until(func() -> bool: return screen == Screen.INTERLUDE and not _fading, 6.0)
	var card := _screen_node as InterludeScreen
	card.choose(path)
	card.action.emit("draft")
	await get_tree().process_frame


## The Lantern campaign through the screens (v0.10), from the title: Night 1 won by stopping the warning, Night 2's three cards
## and the Vigil Flame won with its flame home, Night 3's Festival lost on its clock (a bite, and the Theft ending),
## then the ending's two pages; a fresh campaign after it; nights left unfinished (review focus 2); the board after the
## campaign (review focus 5). Starts and ends on the title.
func _flow_campaign(step: Callable) -> void:
	var quiet := PackedStringArray(["whisper", "doom", "discord"])
	var board_kit := save.loadout_for(MissionBook.WARNING)
	(_screen_node as TitleScreen).action.emit("campaign")
	var night := _screen_node as CampaignScreen
	step.call(screen == Screen.CAMPAIGN and night != null and save.campaign != null and save.campaign.night == 0
		and night.chosen == MissionBook.WARNING, "Campaign opens Night 1 of a fresh campaign, The Warning chosen")
	night.click(night.button_rect("draft").get_center())
	var prep := _screen_node as PrepareScreen
	step.call(screen == Screen.PREPARE and prep != null and prep.mission.id == MissionBook.WARNING
		and prep.draft.slots == 3 and prep.draft.capacity == 6, "its draft has the campaign's 3 slots and 6 DP")

	# Review focus 2: Back from the draft records nothing.
	_on_prepare_action("back", prep)
	step.call(screen == Screen.CAMPAIGN and save.campaign.night == 0 and save.campaign.dp == 6,
		"Back from a campaign draft returns to the night, nothing recorded")
	(_screen_node as CampaignScreen).click((_screen_node as CampaignScreen).button_rect("draft").get_center())
	prep = _screen_node as PrepareScreen
	prep.draft.preselect(PackedStringArray(["whisper", "wisp"]))
	_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return _mission_up(null), 10.0)
	await _past_intro()

	# Review focus 2: Restart and Pause, Campaign record nothing either.
	var old := _mission
	_open_pause()
	on_action("pause:restart")
	await _until_restarted(old, 10.0)
	step.call(save.campaign.night == 0 and save.campaign.bites == 0, "Restart in a campaign night records nothing")
	await _past_intro()
	_open_pause()
	on_action("pause:campaign")
	await get_tree().process_frame
	step.call(screen == Screen.CAMPAIGN and not is_instance_valid(_mission) and save.campaign.night == 0
		and save.campaign.bites == 0, "Pause, Campaign leaves the night unplayed: no bite, the same night")

	# Night 1 won by stopping the warning (v0.11 M1, spec §7.3: dawn no longer wins it).
	night = _screen_node as CampaignScreen
	night.click(night.button_rect("draft").get_center())
	(_screen_node as PrepareScreen).draft.preselect(PackedStringArray(["whisper", "wisp"]))
	_on_prepare_action("manifest", _screen_node as PrepareScreen)
	await _until(func() -> bool: return _mission_up(null), 10.0)
	await _past_intro()
	(_mission.rules().director as WarningDirector).warning_dead = true
	await _until(func() -> bool: return screen == Screen.RESULTS, 6.0)
	var res := _screen_node as ResultsScreen
	# A quiet omen earns The Warning's Unseen bonus: +1 DP on top of the win's 2.
	var unseen := CampaignState._bonus_earned(result)
	var dp1 := CampaignDef.START_DP + CampaignDef.WIN_DP + (CampaignDef.BONUS_DP if unseen else 0)
	step.call(res != null and res.campaign and save.campaign.night == 1 and save.campaign.dp == dp1,
		"Night 1 won: the results offer Continue, and the god has %d DP (%d, Unseen %s)" % [dp1, save.campaign.dp, unseen])
	var reread := SaveFile.new().load_from(save_path)
	step.call(reread.campaign != null and reread.campaign.night == 1 and reread.campaign.dp == dp1, "and the save holds it")
	step.call(save.loadout_for(MissionBook.WARNING) == board_kit and not bool(result.get("best", false)),
		"a campaign night leaves the board's Warning alone: its loadout %s, no NEW BEST" % [save.loadout_for(MissionBook.WARNING)])

	# Night 2: three cards, the Vigil Flame won by bringing its flame home.
	res.action.emit("next")
	night = _screen_node as CampaignScreen
	step.call(screen == Screen.CAMPAIGN and night != null and night.options.size() == 3 and night.chosen == "",
		"Continue opens Night 2's three cards, none chosen")
	night.choose(MissionBook.VIGIL_FLAME)
	night.click(night.button_rect("draft").get_center())
	# v0.10 M5: Back from the draft keeps tonight's card chosen.
	_on_prepare_action("back", _screen_node as PrepareScreen)
	night = _screen_node as CampaignScreen
	step.call(screen == Screen.CAMPAIGN and night != null and night.chosen == MissionBook.VIGIL_FLAME,
		"Back from the draft keeps the Vigil Flame chosen (%s)" % (night.chosen if night != null else "-"))
	night.click(night.button_rect("draft").get_center())
	prep = _screen_node as PrepareScreen
	step.call(prep != null and prep.mission.id == MissionBook.VIGIL_FLAME and prep.draft.capacity == dp1
		and prep.draft.pool.has("heaven"), "the Vigil Flame's draft: the god's %d DP, every power" % dp1)
	prep.draft.preselect(quiet)
	_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return _mission_up(null), 10.0)
	await _past_intro()
	(_mission.rules().director as VigilFlameDirector).home = true
	await _until(func() -> bool: return screen == Screen.RESULTS, 6.0)
	# The flame home with no beam ever on Wren (the light never wakes here) earns Unseen hands: +1 DP on top of the win's 2,
	# expected outright, so a bonus that went missing would fail this step rather than be read back from the result.
	var dp2 := dp1 + CampaignDef.WIN_DP + CampaignDef.BONUS_DP
	step.call(save.campaign.night == 2 and save.campaign.path() == CampaignDef.THEFT and save.campaign.dp == dp2
		and String(result.get("reason", "")) == "flame", "the flame home: Night 3 next, on the Theft path, %d DP" % dp2)

	# Night 3: the Festival alone, in an unwarned town, lost on its clock.
	(_screen_node as ResultsScreen).action.emit("next")
	night = _screen_node as CampaignScreen
	step.call(night != null and night.options.size() == 2, "Night 3 offers the Festival and the Procession")
	night.choose(MissionBook.FEAST_FESTIVAL)
	night.click(night.button_rect("draft").get_center())
	prep = _screen_node as PrepareScreen
	step.call(prep != null and prep.draft.slots == 4 and prep.draft.capacity == dp2, "with 4 slots and %d DP" % dp2)
	prep.draft.preselect(quiet)
	_on_prepare_action("manifest", prep)
	await _until(func() -> bool: return _mission_up(null), 10.0)
	await _past_intro()
	step.call(_mission.act() != null and _mission.act().id == "festival" and _mission.act().is_last()
		and not _mission.night().bell_rang, "the Festival plays as a night of one act, its town unwarned")
	_mission.rules().time_left = 0.01
	await _until(func() -> bool: return screen == Screen.RESULTS, 6.0)
	step.call(save.campaign.bites == 1 and save.campaign.dp == dp2 - CampaignDef.BITE_DP and save.campaign.ending == CampaignDef.FALSE_LANTERN,
		"the square closed: a bite, and the Theft path's ending (%s)" % save.campaign.ending)

	# The ending's two pages, then the title.
	(_screen_node as ResultsScreen).action.emit("next")
	var end := _screen_node as EndingScreen
	step.call(screen == Screen.ENDING and end != null and end.pages.size() == 2,
		"Continue opens the ending: The Vision, then The False Lantern")
	end.turn()
	end.turn()
	step.call(screen == Screen.TITLE and _screen_node is TitleScreen and not _in_campaign,
		"turning its last page returns to the title, the campaign left")
	step.call(mission_id == save.last_mission and loadout == starting_loadout(save, mission_id) and save.campaign.ending_seen,
		"leaving by the ending puts the board's own mission back (%s), the ending seen" % mission_id)

	# v0.10 M5: an ending never seen (the game quit on the last Results) opens from Campaign before a fresh one.
	save.campaign.ending_seen = false
	(_screen_node as TitleScreen).action.emit("campaign")
	var owed := _screen_node as EndingScreen
	step.call(screen == Screen.ENDING and owed != null and owed.pages.size() == 2 and owed.summary != "",
		"an ending left unseen opens from Campaign, with its closing line")
	owed.action.emit("title")
	step.call(screen == Screen.TITLE and save.campaign.ending_seen and save.campaign.ending == CampaignDef.FALSE_LANTERN,
		"and once seen it is done")

	# Review focus 3: after an ending, Campaign begins a fresh one.
	(_screen_node as TitleScreen).action.emit("campaign")
	step.call(screen == Screen.CAMPAIGN and save.campaign.night == 0 and save.campaign.ending == ""
		and save.campaign.dp == CampaignDef.START_DP, "after an ending, Campaign begins a fresh one")

	# Review focus 5: the board after the campaign drafts within its own mission's numbers.
	(_screen_node as CampaignScreen).action.emit("title")
	(_screen_node as TitleScreen).action.emit("play")
	(_screen_node as MissionBoard).choose(MissionBook.LAST_JUDGEMENT)
	prep = _screen_node as PrepareScreen
	step.call(prep != null and prep.draft.slots == 6 and prep.draft.capacity == 16 and not _in_campaign,
		"the board after the campaign: Last Judgement at Tier 5, 6 slots and 16 DP")
	on_action("prepare:back")
	(_screen_node as MissionBoard).action.emit("back")
	step.call(screen == Screen.TITLE, "and back to the title")
	_flow_ended = true


## v0.10 M6 (spec §5; review focus 4 and 5): Mira's House opens on its tour -- the clock waiting, a caption up -- and a
## Space press lands it at once: the caption gone, nothing cast, the clock running. A restart tours again from the top.
func _flow_tour(step: Callable) -> void:
	_in_campaign = false
	mission_id = MissionBook.MIRAS_HOUSE
	loadout = MissionBook.miras_house().default_loadout
	go_to(Screen.MISSION)
	# Straight from the title, with no fade to hide it: the shader prewarm (81 frames) and the build take about 5 s alone, so
	# 10 s had no margin for one slow frame. A night that never comes up fails here, not as a SCRIPT ERROR on a Nil rules().
	var up := await _until(func() -> bool: return _mission_up(null), 20.0)
	await get_tree().process_frame
	if not up or not _mission.started():
		step.call(false, "Mira's House opens on its tour (not up after 20 s)")
		return
	var clock0 := _mission.rules().time_left
	step.call(_mission.touring() and _mission._hud.caption() == "", "Mira's House opens on its tour, the banner alone first (no caption)")
	# v0.11.1: the tour waits for the opening banners, then each stop's caption shows while the camera holds there.
	var held := await _until(func() -> bool: return _mission._hud.caption() != "", 20.0)
	step.call(held and _mission.touring() and _mission._hud.banners().is_empty(), "then its first stop holds, a caption up")
	var space := InputEventKey.new()
	space.physical_keycode = KEY_SPACE
	space.pressed = true
	Input.parse_input_event(space)
	await get_tree().process_frame
	await get_tree().process_frame
	var cooling := false
	for i in _mission.rules().loadout.size():
		cooling = cooling or _mission.rules().cooldown_left(i) > 0.0
	step.call(not _mission.in_intro() and _mission._hud.caption() == "" and not cooling,
		"Space lands it: no caption, nothing cast")
	await get_tree().create_timer(0.5).timeout
	step.call(_mission.rules().time_left < clock0, "and the clock runs (%.2f)" % _mission.rules().time_left)
	var old := _mission
	_open_pause()
	on_action("pause:restart")
	await _until_restarted(old, 10.0)
	await get_tree().process_frame
	step.call(_mission.touring() and _mission._hud.caption() == "", "a restart tours again from the top")
	held = await _until(func() -> bool: return _mission._hud.caption() != "", 20.0)
	step.call(held, "and holds at its first stop under a caption")
	_mission.skip_intro()
	step.call(not _mission.in_intro() and _mission._hud.caption() == "", "and lands at once when skipped")
	_open_pause()
	on_action("pause:missions")
	await get_tree().process_frame
	_flow_ended = true
