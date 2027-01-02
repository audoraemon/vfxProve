class_name Mission
extends Node2D
## One mission of Kingdoms Amid Kataclysm: the battlefield, the town of Aldermere, its people, the rules, the
## aiming and the HUD. The player picks a power with 1-6, clicks or drags to cast it, pans with WASD or the
## middle button and zooms with the wheel. R starts a fresh mission. Milestone 4 puts the Title, Prepare,
## Pause and Results screens around this.

## The run is over, with everything the Results screen shows (Rules.result(); for a night, NightState.result()).
signal finished(result: Dictionary)
## An act of the night is over and another follows (v0.09): its Rules.result(). next_act() plays the next one.
signal act_over(result: Dictionary)
## Esc with nothing to cancel: whoever owns this mission decides what that means.
signal pause_pressed
## The effect shaders are compiled and the mission can start. start() before this would clear the effect
## layers under the prewarm while it is still using them.
signal prewarmed
## The clock starts (god P1, Ruling P9): once at the end of each intro, a mission's or an act's. Endless Night marks the god's night
## open on it, and a night left after this counts as lost.
signal clock_started
## Remembrance's DAY/NIGHT toggle was pressed (Skill Tree wheel, ruling R2): Game rebuilds the memory with the same power and level and the
## look flipped. `night` is the look asked for.
signal memory_night_toggled(night: bool)
## Remembrance's level was picked (Task 5 fix): Game keeps its own copy of the level in step.
signal memory_level_picked(level: int)
## The run is decided (god P2 fix wave, review M1): only when `report_on_decision`, at the start of the ending, with the very result
## `finished` carries after it, so Endless Night can bank the night before the 2-3 s ending a closed window would otherwise lose.
signal decided(result: Dictionary)

## The four powers a mission starts with until the Prepare screen exists (milestone 4). Override on the
## command line: -- --loadout=heaven,gravity,judgement,nova
const DEFAULT_LOADOUT := ["heaven", "tsunami", "cinder", "nova"]
const PEOPLE := Crowd.CITIZENS + Crowd.SOLDIERS
const PAN_SPEED := 320.0
## Pan limits (screen px): the map is 60 x 60 units since the town scale upgrade. The furthest zoom out: below 0.85
## the pixel art turns jagged and tangled (the user's Discord idea "Zoom cap", 2026-11-09; was 0.5 from the 2026-09-27 playtest).
const PAN_MIN := Vector2(-1700, -900)
const PAN_MAX := Vector2(1700, 1000)
## The map width PAN_MIN..PAN_MAX are set for (Aldermere's, TownLayout.MAP: tests/test_capital.gd); a wider city's
## limits grow in proportion (pan_limits()).
const PAN_MAP_WIDTH := 60.0
## The nearest the zoom-out limit goes (and the default): the player's own limit is zoom_min(), set in Options (0.35..0.85).
const ZOOM_MIN := 0.85
const ZOOM_MAX := 2.4
## A slot's hotkey: 1-6, for up to six slots (v0.08).
const SLOT_KEYS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6]
## A Might night's number keys: tiles 1..9 and 10 of the bar's page.
const BAR_KEYS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0]
## Hides the whole interface, to watch the town (v0.11.2, the user's ask): the HUD, its tags and the aim. The camera still moves,
## and no click casts while it is hidden; F1 again, or a slot key, TAB or H, brings it back.
const HIDE_UI_KEY := KEY_F1
## Grass, the same clear colour the debug scene uses.
const CLEAR := Color("6e8230")

## The mission opens with the camera sweeping in under its banner (Last Judgement: to the Citadel, MANIFEST), and
## the clock only starts when it arrives (spec §1). Where it sweeps from and to is the mission's (MissionDef).
const INTRO_SECONDS := 2.0
## How long each of a director's opening lines (a herald's proclamation) holds before the next, after the tour (the HUD's banner stays 2.2 s).
const SPEECH_GAP := 2.4
## The sweep starts as far out as the zoom goes.
const INTRO_FROM_ZOOM := 0.85  # not the player's limit: the sweep is tuned from here
## A board night that heard wishes ends its first intro with one last hold at the play spot (v0.11.1, spec §2), showing only
## the prayers plate.
const PRAYERS_SECONDS := 3.0
## How close the camera rests for play: at the zoom-out cap, as much town as stays clean (was 0.6 before the cap).
const PLAY_ZOOM := 0.85
## The zoom-out cap (2026-11-09) moved the camera's zooms, not the town's: who counts as off screen (Person's slower off-screen
## stepping, Battlefield.sim_zoom) follows the zooms before the cap -- the play zoom 0.6 and the intro's start 0.5 -- so every
## mission plays as it was tuned and gated. A wheel step scales it with the camera's.
const SIM_PLAY_ZOOM := 0.6
const SIM_INTRO_ZOOM := 0.5
## The tour's stops sit this far below the screen's centre (v0.10 M6, screen px at PLAY_ZOOM), so a stop and its labels
## stay clear of the banners' bar and Cael's plate above the middle.
const TOUR_RAISE := 50.0

## The ending plays out in slow motion before the results: the last blow lands, the dust settles, then the
## numbers (playtest note 5: three seconds between the mission's end and the results). Real seconds, and the
## time scale the world runs at meanwhile.
const ENDING_SECONDS := 3.0
const ENDING_TIME_SCALE := 0.3
## The ascent's slow motion (v0.11 M1, spec §6: about 2 s) in place of the ending's ENDING_SECONDS, and its banner.
const ASCEND_SECONDS := 2.0
## The most of the ending one frame may use up (a hitch counts as 1/20 s), and what is left over that still counts as
## done (float sums of 1/60 leave a femtosecond: 3 s must be 180 frames at 60 fps, not 181).
const ENDING_MAX_STEP := 1.0 / 20.0
const ENDING_EPSILON := 0.0001
const ASCEND_BANNER := "YOU ASCEND"
## A won rite's ending (god P3, MS §5, plan P3-18): the rite's light rises twice as wide as the ascent's, and the win plate
## shows for RITE_SECONDS real seconds in slow motion before the results (the bank happened at the decision: P2's review M1).
const RITE_RISE := 2.0
const RITE_SECONDS := 4.0

## The scripted run: [seconds, slot, ground (Vector2.INF: the active city's Citadel), drag direction or Vector2.ZERO].
## Spaced so each power has finished before the next is cast (Rules.busy_left()): Heaven 8.5 s, Cinderfall 12,
## Tsunami 9.5.
const TEST_CASTS := [
	[1.0, 0, Vector2(-9.0, -11.0), Vector2(0.2, 1.0)],
	[10.0, 2, Vector2(0.8, 2.2), Vector2.ZERO],
	[22.5, 1, Vector2(-12.0, 1.0), Vector2(1.0, 0.1)],
	[32.5, 3, Vector2.INF, Vector2.ZERO],
]
const TEST_SHOTS := [0.5, 2.0, 12.0, 24.0, 34.0, 44.0]
## How many banner frames the scripted run takes before it stops bothering.
const BANNER_SHOTS := 3
const TEST_END := 34.0
## The Warning's scripted run (v0.08, --mission=warning --mission-test) casts nothing and lets the bell ring: frames
## of the start, the falling star, the watchman's run under his marker, and -- the camera turned west, to
## WARNING_LOOK_AT, between WARNING_LOOK_AWAY's two times -- the edge arrow pointing back at the messenger.
const WARNING_SHOTS := [0.5, 2.5, 9.0, 15.0]
const WARNING_LOOK_AWAY := [14.0, 16.0]
const WARNING_LOOK_AT := Vector2(-12.0, 8.0)
const WARNING_TEST_END := 45.0

var _bf: Battlefield
## The zoom readout at the screen's right edge (shown after each wheel zoom; the Discord idea "Zoom cap").
var _zoom_readout: ZoomReadout
var _town: Town
## The bars and the camera at a great moment (GreatMoment), and the quiet view a night in a town ends on (Aftermath); null without.
var _moments: GreatMoment
var _aftermath: Aftermath
var _grid: WalkGrid
var _crowd: Crowd
var _rules: Rules
var _aim: Targeting
var _hud: Hud
## The loss warning (ThreatAlert): the big red card and the edge pulse when a thing that ends the night is near. One per act, as the HUD.
var _alert: ThreatAlert
## Covered-outline (TagOutlines): the tagged people's outlines over what stands in front of them.
var _outlines: TagOutlines
## Town Talk: what the town remembers of the night, the citizens' talk and its layer under the HUD. One of each for a
## battlefield (_talk_act()); all null on a night without talk.
var _talk_memory: TownMemory
var _talk: TownTalk
var _talk_layer: TalkLayer
## Mission Talk: the mission's and the wishes' people say their written scenes; made and dropped with Town Talk.
var _mission_talk: MissionTalk
var _grief: Grief
## Those at home who are at work in their yards, or null (HouseChores.on(), and only while anything moves).
var _chores: HouseChores
## What people do in the streets, or null (StreetLife.on(), and only while anything moves).
var _street: StreetLife
## The candles and flowers where people died; under the battlefield, not the mission.
var _grief_places: GriefPlaces
## Keeps people from being drawn on top of each other; null in a run nobody plays.
var _elbow_room: ElbowRoom
var _talk_seed := 0
## The god's last nights in this town (TownMemory.entry(), newest first) and the nights until its crusade comes (-1: none
## announced), for the talk. Game sets both before start(); only an Endless Night has any.
var past_nights: Array = []
var crusade_in := -1
## The centre the wheel zooms about (wheel_zoom()), and where that put the camera: a camera found elsewhere was moved by something else.
var _wheel_goal := Vector2.ZERO
var _wheel_at := Vector2.INF
## The pause menu is up (set_pause_hidden): a HUD built while it is (a mission paused as it opens) starts with its tags and Cael's plate hidden.
var _pause_hidden := false
## Remembrance's overlay while one is up.
var _memory: MemoryOverlay
## F4: the citizens' intents, the alarm stage and the gates (v0.04 debug).
var _overlay: BehaviourOverlay
## The difficulty (v0.05): Game sets it before start(); a standalone run reads --difficulty=<name>.
var difficulty := ResponseProfile.DEFAULT
## The mission to play (v0.08): Game sets it before start(); a standalone run reads --mission=<id>.
var mission_id := MissionBook.LAST_JUDGEMENT
## A night that starts with its town already warned (v0.10: the campaign's Feast after a rung Night 1). Game sets it
## before start(); a mission without acts ignores it.
var bell_rang := false
## A night on the tier board (v0.11 M1): Game sets it before start() for every mission played outside the campaign. The
## mission is then TierBook.board()'s version with `descend`'s upgrades, and its night has a Descent.
var board := false
## Plays the board family at this tier's version (Mission Cards §8; 0: its own tier). A scripted run sets it before start(); --at-tier=N is the
## command line's way (wanted_tier). Either one makes the night a board night.
var at_tier := 0
var descend: DescendState
## The seed the board night's wishes are drawn from (Descent.seed_for()): Game sets it, and an R restart keeps it.
var wish_seed := 0
## Civilization Traits on a board night (spec §4): "none" (today's night), "draw" (TraitBook.draw() with the night's seed, Game's),
## or comma-separated trait ids to force (a test's, behaviour_check's --traits=). Only a night with a Descent at Tier 3+ carries any.
var traits_mode := "none"
## Defs to carry instead of traits_mode's (a test's own counting trait): still only on a Tier 3+ board night.
var forced_trait_defs: Array[TraitDef] = []
## Trait id -> Array[WishDef] a test or audit forces as that trait's options, its first pick at index 0 (Descent.forced_trait_wishes).
var forced_trait_wishes := {}
## The night's wishes a test or `--wishes=` forces, on any tier (Descent.forced_mission_wishes): heard in place of the pick.
var forced_mission_wishes: Array[WishDef] = []
## An Endless night (World Map + Conquer Progress): Game sets these before start(). `god_night` is any Endless night; `conquest` an
## ordinary one (not a rite, not a Hunt), which carries `carried` believers marked with `believer_seed`. All off: today's night, untouched.
var god_night := false
var conquest := false
var carried := 0
var believer_seed := 0
## Each drafted power's ability level, 1-5 (god P1, spec §5.4): key -> level, absent = 1. Game sets it before start(); every act's
## Rules is given it, and an R restart or next_act() keeps it.
var levels := {}
## The bots' switch (Might gauge): above 0, every act's Rules gets MightPool.for_tier(might_tier), whatever the def says.
var might_tier := 0
## The harness's god type (behaviour_check --god): the night's wish draw uses it when the def carries none (Descent.god_override).
var wish_god := ""
## Remembrance (Skill Tree wheel, Task 4): the power key to try, set before add_child. When non-empty the mission is the free memory of the
## capital (MissionBook.remembrance()): loadout [key], Rules.free_play, no score, no results, `finished` never emitted, a MemoryOverlay on top.
var remembrance := ""
## Remembrance's look (set before start): NIGHT, with NightRules, when true; DAY otherwise.
var memory_night := false
## Endless Night's night (god P1, spec §9.1): when valid, `_mission_def()` returns what this gives (a GodNight.def_for()) and ignores
## `--mission`. Game sets it before start() for a night; unset everywhere else.
var night_def: Callable
## The town's look this run is given (Endless Night's roll, GodNight.look_for()): a Town.Look, or -1 for none -- then --look= or CURRENT, as
## ever. Only Game's Endless Night sets it; the board, the campaign, the sandbox, the tests and the tools never do.
var look_override := -1
## The hour of a DAY this run is given (GodNight.hour_for()): a TownHour, or -1 for none -- then --hour= or a noon.
var hour_override := -1
## The sky's (TownSky), as the hour's.
var sky_override := -1
## The season's (TownSeason), as the hour's.
var season_override := -1
## What a dawn's mist is drawn from (GodNight.mist_seed()); 0: the mission's own seed.
var mist_seed := 0
## True in Endless Night (god P1, Ruling P9): the R key does nothing, so a night cannot be restarted.
var restart_locked := false
## The believer view (B), kept across acts; off at every start().
var believer_view := false
## True in Endless Night (review M1): the last act's result is taken when the run is decided and `decided` carries it; `finished`
## then carries the same dictionary. Off everywhere else, so every other result is still taken after the ending.
var report_on_decision := false
## The loadout start() was last given (v0.11 M1): an R restart passes none and replays this one, not the mission's default
## (which on the board would hand out locked powers and drop what the player drafted).
var _drafted := PackedStringArray()
## The board night being played (v0.11 M1), or null off the board.
var _descent: Descent
## The night's carried believers (conquest nights only), or null.
var _believers: BelieverRoll
## The mission being played, and its director (null for a mission without scripted actors).
var _def: MissionDef
var _director: MissionDirector
## The music's heat now (Music.heat, cooled by Music.cool): what Music.set_intensity hears.
var _music_heat := 0.0
## A mission played in acts (v0.09): the night so far and the act being played; both null for a single mission.
var _night: NightState
## Keys cast in the acts already played this night (the current act's are still on its Rules).
var _cast_before := PackedStringArray()
var _act: ActDef
## The town's response managers whose banners are wired, by instance id: each is wired once (_wire_responses()).
var _wired := {}
## Banners raised while an act was being built, before its HUD was there to show them (v0.09: Act III's carry-overs --
## SOLDIERS RALLY, THE SOLDIERS TAKE THE GATES): shown once its intro has begun (_show_held_banners()).
var _held_banners: Array[String] = []
var _pressing := false
## The interface is hidden (HIDE_UI_KEY): kept across restarts and acts until shown again.
var ui_hidden := false
## A scripted run (--mission-test, --bench) has no mouse: the cursor sits whereever the desktop left it, which
## is off the map, so the aim preview follows the script instead of it.
var _scripted := false
## True when the mission runs on its own (play.bat before milestone 4, the scripted runs, the bench) and
## starts itself. Game sets it false before adding the node, then calls start() with the drafted loadout.
var autostart := true
## A scripted run's city in place of the mission's own (behaviour_check's capital_calm); empty: the mission's.
var city: StringName = &""
## A scripted run that tests the town itself, not a mission (behaviour_check's capital_calm and capital_evac), may put a mission in a
## town that does not host it; every other start in such a town is refused (hosting_error()).
var unhosted_ok := false
## Why the last start() was refused (hosting_error()), or "".
var refused := ""
## Whether a refused start of the mission's own (autostart) ends the process with exit code 1, as a scripted gate needs. behaviour_check
## turns it off: it starts its missions itself, after the one that _ready() starts, and judges each.
var exit_on_refusal := true
## True once _ready() has finished compiling the effect shaders.
var is_prewarmed := false
## Seconds of intro left; 0 once the mission is under way.
var _intro_left := 0.0
## Set by the bench views, which frame the map from further out than a player can go: the resume clamp leaves them alone.
var _bench_zoomed := false
## The last PRAYERS_SECONDS of `_intro_left` when the night's first intro ends on the prayers plate (v0.11.1), else 0.
var _prayers_hold := 0.0
## The intro's tour of a Night 2 mission's key places (v0.10 M6, spec §5), played in place of the sweep; null for a
## sweep, or once the camera has landed.
var _tour: IntroTour
## The director's opening lines (MissionDirector.opening_lines()), said on the banner once the tour is done while the clock still waits: the lines, the one
## to say next, and the seconds until it. Empty for every mission but the Crusade's.
var _speech: Array[String] = []
var _speech_i := 0
var _speech_t := 0.0
## Where the camera rests while an opening line is up (a glide to the speaker), Vector2.INF when it rests where the tour left it.
var _speech_focus := Vector2.INF
var _speech_cam := Vector2.INF
## True from the last blow to Results: the slow-motion ending is playing out (note 9).
var _ending := false
## Crusade War climax: real seconds this ending has played, and whether the player has asked for the results (director.ending_skip_after()).
var _ending_for := 0.0
var _ending_skip := false
## The scene a won rite ends in (MissionDirector.ending_scene()), while it plays.
var _ending_scene: Node
## The legend of marks (v0.11.1, spec §4) while it is open; null otherwise. The night waits while it is up.
var _legend: LegendPanel
## The Mission Info Panel (spec 4) while it is open; null otherwise. The night waits while it is up, as for the legend.
var _info: InfoPanel
## The panel was opened from the pause menu: the night is the pause's to let go of, not the panel's.
var _info_from_pause := false
## Seconds until the battle's layers are next fed how far the city has fallen.
var _music_in := 0.0
## What the tutorial's action cards compare against: the camera's ground point, its zoom and the Cube's free stones when the card showed (tip_shown()).
var _tip_cam := Vector2.ZERO
var _tip_zoom := 0.0
var _tip_stones := 0
## The slot of the last cast (the cooldown card points at it once the cast has let go of the aim), -1 before one.
var _tip_cast := -1
## Whether the guided sequence carries m_wishes: -1 undecided (decided once the intro is over), 0 left out (no wishes plate), 1 in.
var _tip_wishes := -1
## The first-time events' poller: built at the intro's end only while tips are on, on a god night that is not the Crusade War; null otherwise.
var _mission_tips: MissionTips = null


func _ready() -> void:
	if WorldView.self_host(self):
		return  # the main scene hosts itself: this _ready runs again inside the world viewport (WorldView.self_host)
	_bf = Battlefield.new()
	_bf.name = "Battlefield"
	add_child(_bf)
	_bf.ctx.impact.dim_scale = 0.4
	_bf.ctx.field.bounds = City.current().map()
	_bf.sim_zoom = SIM_PLAY_ZOOM
	_zoom_readout = ZoomReadout.new()
	_bf.ui_parent().add_child(_zoom_readout)  # UI is drawn in the root, never in the world viewport
	get_viewport().size_changed.connect(_on_view_resized)  # a new window size: back onto the drawn ground
	# Connected here and not in _start(): the field outlives a restart, so connecting per mission would stack
	# up a handler for every mission the player has played.
	_bf.ctx.env.structure_destroyed.connect(_on_structure_destroyed)
	_bf.ctx.env.structure_blighted.connect(_on_structure_blighted)
	var args := OS.get_cmdline_user_args()
	var scripted := "--mission-test" in args or "--bench" in args
	_scripted = scripted
	var seed_arg := Battlefield.arg_value(args, "--seed")
	var seed_value := int(seed_arg) if seed_arg != "" else (7 if scripted else Time.get_ticks_usec())
	if autostart:
		start(_loadout(args), seed_value)
		if refused != "" and exit_on_refusal:
			# A scripted run has nothing to run: end it with a failure.
			await _bf.quit(1)
			return
	await FxParts.prewarm(_bf.ctx.distort)
	is_prewarmed = true
	prewarmed.emit()
	if "--mission-test" in args:
		_mission_test()
	elif "--bench" in args:
		# Both awaited: unawaited, quit()'s handful of frames beats bench()'s 9-second loop to
		# get_tree().quit() and the run ends before a bench[...] line is ever printed.
		var bench_act := Battlefield.arg_value(args, "--bench-act")
		var label := "mission"
		if _director is CubeDirector:
			(_director as CubeDirector).bench()
		if _director is CrusadeDirector:
			if not "--bench-live" in args:
				(_director as CrusadeDirector).bench()
			# (`--bench-live`, Crusade War 4: men die and the bars move as in a real night with no god, for the read of what a player gets; without it nobody falls, the peak)
			if "--bench-works" in args:
				(_director as CrusadeDirector).bench_works()  # the gate with every work laid (Crusade War 2 bench)
			# `--bench-after=SECONDS` (default 0): the battle runs this long before the frames are timed, so both waves are engaged and the Champion
			# (wave 3, 168 s) is on the field: the peak (Crusade War CW27; the bench keeps every figure alive).
			var crusade_after := Battlefield.arg_value(args, "--bench-after")
			if crusade_after != "":
				await get_tree().create_timer(float(crusade_after)).timeout
			var focus: Dictionary = (_director as CrusadeDirector).bench_focus()
			_bf.camera.position = Iso.ground_to_screen(focus.at).round()  # the camera on the fight, as a player plays it
			_bf.camera.reset_smoothing()
			label = "crusade-%s%dfigs" % ["live-" if "--bench-live" in args else "", int(focus.n)]
		if bench_act != "":
			await _bench_jump(bench_act, args)
			label = "night-" + bench_act
		elif "--bench-beams" in args:
			await _bench_beams(args)
			label = "flame-beams"
		if Battlefield.arg_value(args, "--bench-toll") != "":
			await _bench_toll(args)
			label += "-toll"
		if Battlefield.arg_value(args, "--bench-cast") != "":
			if await _bench_cast(args):
				# --bench-tally: the counts are printed; no frames are timed.
				await _quit()
				return
			label += "-cast-" + Battlefield.arg_value(args, "--bench-cast")
		label += await _bench_view(args)
		await _bf.bench(label)
		await _quit()


## `--bench-level=N` (1-5, default 1): the level `--bench-cast=KEY` casts at (the level-5 twists' frame budget).
static func bench_level_arg(args: PackedStringArray) -> int:
	var v := Battlefield.arg_value(args, "--bench-level")
	return clampi(int(v), 1, PowerBook.MAX_LEVEL) if v != "" else 1


## Bench aid (v0.09): `--mission=long_night --bench --bench-act=festival|procession|judgement` skips the acts before the
## one named, then lets it run `--bench-after=SECONDS` (default 50) before the frames are timed, so the Festival's crowd
## is packed round the bonfire (it packs at 45 s). A night-only hook: the bench of every other mission is untouched.
func _bench_jump(act_id: String, args: PackedStringArray) -> void:
	while _act != null and _act.id != act_id and not _act.is_last():
		await get_tree().process_frame
		next_act(PackedStringArray(), act_id)
	var after := Battlefield.arg_value(args, "--bench-after")
	var secs := float(after) if after != "" else 50.0
	await get_tree().create_timer(secs).timeout


## Bench aid (capital plan, Task 13; Review Focus 5): `--bench-zoom=Z` rests the camera at zoom Z where the mission
## framed it (ZOOM_MIN, 0.85, is as far out as a player can go); `--bench-zoomed-out` frames the whole map (City.map()) at
## whatever zoom fits it, every building and person in view -- the worst case for draw calls. A second is let pass first
## so what came into view has woken. Returns the label's suffix ("" for the mission's own view).
func _bench_view(args: PackedStringArray) -> String:
	var suffix := ""
	if "--bench-zoomed-out" in args:
		var m := City.current().map()
		var box := Rect2(Iso.ground_to_screen(m.position), Vector2.ZERO)
		for c in [m.position + Vector2(m.size.x, 0.0), m.position + Vector2(0.0, m.size.y), m.end]:
			box = box.expand(Iso.ground_to_screen(c))
		var seen := get_viewport().get_visible_rect().size
		_bf.camera.zoom_to(minf(seen.x / box.size.x, seen.y / box.size.y) / _bf.camera.view_fit)  # a render zoom: the whole map in the view
		_bf.camera.position = box.get_center().round()
		_bf.sim_zoom = 0.0  # the bench's views count what the camera shows
		_bench_zoomed = true
		suffix = "-whole"
	elif Battlefield.arg_value(args, "--bench-zoom") != "":
		_bf.camera.zoom_to(float(Battlefield.arg_value(args, "--bench-zoom")))
		_bf.sim_zoom = 0.0
		_bench_zoomed = true
		suffix = "-z" + Battlefield.arg_value(args, "--bench-zoom")
	else:
		return suffix
	await get_tree().create_timer(1.0).timeout
	return suffix


## Bench aid (v0.10 M4, spec §7): `--mission=vigil_flame --bench --bench-beams` lights Halcyon's Searchlight with both
## beams at once (VigilFlameDirector.bench_beams()), then lets it sweep `--bench-after=SECONDS` (default 5) so the dim,
## the cones and the pools are up before the frames are timed. The Vigil Flame only: every other bench is untouched.
func _bench_beams(args: PackedStringArray) -> void:
	var d := _director as VigilFlameDirector
	if d != null:
		d.bench_beams()
	var after := Battlefield.arg_value(args, "--bench-after")
	await get_tree().create_timer(float(after) if after != "" else 5.0).timeout


## Bench aid (v0.11.2, D33): `--bench-toll=SECONDS` lets the night run SECONDS, then rings the bell (the keeper is called and the bell
## tolls at once) and burns the Lantern, so the Temple's two pale beams and the Lantern-Bearer are up with whatever else the bench has lit
## (`--bench-beams` on The Vigil Flame: four beams in all), then `--bench-after` (default 5) seconds more before the frames are timed. With
## `--bench-beams` the beams' own `--bench-after` wait comes first, so the toll falls that much later than SECONDS counted from the start of the bench. A Lantern
## night only (the board versions of The Vigil Flame, The Relic Run, ...); without a Lantern it only waits.
func _bench_toll(args: PackedStringArray) -> void:
	await get_tree().create_timer(float(Battlefield.arg_value(args, "--bench-toll"))).timeout
	if _crowd != null and _crowd.bell != null:
		_crowd.bell.call_keeper()
		_crowd.bell._ring()
	if _rules != null and _rules.lantern != null:
		_rules.lantern.burn()
	var after := Battlefield.arg_value(args, "--bench-after")
	await get_tree().create_timer(float(after) if after != "" else 5.0).timeout


## Bench aid (Death review adjustments, Task 13): `--bench-cast=KEY` casts the loadout slot whose key is KEY at the middle of the
## market square, then lets it run `--bench-after=SECONDS` (default 4) before the frames are timed. `--bench-bodies=N` first kills the N
## citizens nearest the market as `deathmark` (whole bodies; nearest by distance, then instance id, so no luck) and waits a second.
## The cast has no drag (no extra): a drag-aimed power faces its own default, so Heaven's Door faces HeavensDoorFx.DEFAULT_DIR,
## ground (1, 0), screen down-right (R46), the same every run.
## `--bench-tally=SECONDS` (Death second review, R46; the bar against Heaven's Door): counts from the cast itself (not after
## `--bench-after`, which it replaces) for SECONDS, then prints `TALLY key=<key> seconds=<S> deaths=<D> citizens=<C>
## soldiers=<X> destroyed=<B>` -- the people killed since the cast (`killed_citizens` + `killed_soldiers`) and the buildings
## that fell (`structure_destroyed`) -- and returns true, so the bench quits without timing frames. Run it at
## `--fixed-fps 60`: counts, not times. Only under --bench: no effect on normal play or crowd_check.
func _bench_cast(args: PackedStringArray) -> bool:
	var at := Places.at(&"market_square")
	var bodies := Battlefield.arg_value(args, "--bench-bodies")
	if bodies != "" and _crowd != null:
		var people: Array = []
		for p in _crowd.citizens:
			if is_instance_valid(p) and p.is_alive():
				people.append(p)
		people.sort_custom(func(a: Person, b: Person) -> bool:
			var da := a.ground_pos.distance_squared_to(at)
			var db := b.ground_pos.distance_squared_to(at)
			return da < db if da != db else a.get_instance_id() < b.get_instance_id())
		for i in mini(int(bodies), people.size()):
			_bf.ctx.field.kill(people[i], &"deathmark", at)
		await get_tree().create_timer(1.0).timeout
	var key := Battlefield.arg_value(args, "--bench-cast")
	var tally := Battlefield.arg_value(args, "--bench-tally")
	# The tally's baselines are taken at the cast: the bodies above are not counted. An Array, as a lambda copies a plain local.
	var citizens0 := _crowd.killed_citizens if _crowd != null else 0
	var soldiers0 := _crowd.killed_soldiers if _crowd != null else 0
	var destroyed := [0]
	var count_fall := func(_s: Structure, _kind: StringName) -> void: destroyed[0] += 1
	if tally != "":
		_bf.ctx.env.structure_destroyed.connect(count_fall)
	var cast_out := false
	if _rules != null:
		# A comma list (`--bench-cast=evernight,unseen,dread`) casts each in turn at the same spot, 4 s apart (a stack's cost).
		var keys := key.split(",", false)
		for n in keys.size():
			key = keys[n]
			if n > 0:
				await get_tree().create_timer(4.0).timeout
			var bench_level := bench_level_arg(args)
			if bench_level > 1:
				_rules.levels = _rules.levels.duplicate()
				_rules.levels[key] = bench_level  # --bench-level=N: the cast power at level N (Death, Decree, ... tables)
			for i in _rules.loadout.size():
				if _rules.key(i) == key:
					var made := _rules.cast(i, at) != null
					if not made:
						push_warning("--bench-cast: %s was refused" % key)
					cast_out = made if n == 0 else cast_out and made
					break
	if tally != "":
		if not cast_out:
			push_warning("--bench-tally: %s was not cast (refused, or not in the loadout); the tally counts the town alone" % key)
		await get_tree().create_timer(float(tally)).timeout
		_bf.ctx.env.structure_destroyed.disconnect(count_fall)
		var c := (_crowd.killed_citizens - citizens0) if _crowd != null else 0
		var x := (_crowd.killed_soldiers - soldiers0) if _crowd != null else 0
		print("TALLY key=%s seconds=%s deaths=%d citizens=%d soldiers=%d destroyed=%d" % [key, tally, c + x, c, x, destroyed[0]])
		return true
	var after := Battlefield.arg_value(args, "--bench-after")
	await get_tree().create_timer(float(after) if after != "" else 4.0).timeout
	return false


## A fresh mission: clear the world, build the town, spawn the people, hand out 100 DP and six minutes.
## `powers` is the drafted loadout in slot order; an empty array falls back to the command line's or the
## default four, so a standalone run still works -- or, once a loadout has been drafted, to that loadout (the R restart).
func start(powers: PackedStringArray, seed_value: int) -> void:
	# A night in a town that cannot host it is refused before anything is torn down (v0.12 C6): it would run on Aldermere's coordinates.
	refused = _refusal_of_start()
	if refused != "":
		push_error("Mission.start: refused: " + refused)
		print("BEHAVIOUR refused %s" % refused)
		return
	# The battlefield's clear colour (grass) once there is a town to draw over it, not from _ready(): a mission Game builds waits out its
	# shader prewarm (~80 frames) with no town, and on a path with no Fader over it the bare green showed all that time; Game leaves the
	# night sky up until here (descend transition, never green). A mission started from _ready() (autostart) sets it in the same frame.
	RenderingServer.set_default_clear_color(CLEAR)
	_drop_moments()
	_mission_tips = null
	_tip_wishes = -1
	Tips.screen_gone(self)  # a restart is a new night for the tips: the old one's card closes, the next intro's end opens it again
	_close_legend()
	_close_info()
	believer_view = false
	_talk_seed = seed_value
	if remembrance != "":
		powers = PackedStringArray([remembrance])  # Remembrance plays its one power, whatever Game or an R restart passes
	if powers.is_empty():
		powers = _drafted
	_drafted = powers
	# v0.11.1: a Control that holds keyboard focus (a menu button just clicked) takes Tab for focus-next before the HUD can see it.
	if is_inside_tree():
		get_tree().root.gui_release_focus()  # the menu buttons live in the root, not in the world viewport
	if _ending:
		# A start during the ending's slow motion (v0.09): that ending lets go once its wait is over (_play_ending()), so
		# the time scale it dipped is restored here.
		_ending = false
		_bf.ctx.impact.set_base_time_scale(1.0)
	if _director != null:
		_director._unhook_collapse()  # the base's own listener (t2review A): most directors' teardown() skips super
		_director.teardown()
		if is_instance_valid(_rules):
			_rules.director = null  # already let go: the old rules' teardown below must not do it twice
		if is_instance_valid(_crowd):
			_crowd.clear_mission_hooks()
	_director = null
	_drop_talk()  # before the people it holds are cleared
	if _descent != null:
		_descent.release()
		_descent = null
	if _believers != null:
		_believers.release()
		_believers = null
	_bf.reset(seed_value)
	for n: Node in [_town, _crowd, _rules, _aim, _hud, _alert, _overlay, _memory]:
		if is_instance_valid(n):
			if n is Town:
				(n as Town).teardown()
			elif n is Crowd:
				(n as Crowd).clear()
			elif n is Rules:
				# The old rules let the world go before the new ones take it: queue_free() is deferred, and a
				# frame with two Rules connected would count the next destroyed building twice.
				(n as Rules).teardown()
			# Parents may be mid-teardown here, so never free a tree-resident node immediately.
			if n.is_inside_tree():
				n.queue_free()
			else:
				n.free()
	var args := OS.get_cmdline_user_args()
	_def = _mission_def(args)
	# The mission's city is the active one before anything is built (the town, the walk grid and the crowd read it). A city
	# asked for (the `city` var or --city=) puts the mission in that town, with its overrides (v0.12); a fresh def each start.
	var town_id := city_for(_def, city, args, autostart)
	if town_id != _def.city:
		_def = MissionBook.in_city(_def, town_id)
	City.use(_def.city)
	if City.current() is WarFieldCity:
		# The War Field's layout is drawn every night (City.use returns early for the same id), before the town and its grid are built.
		draw_war_field(seed_value, _def)
	_bf.ctx.field.bounds = City.current().map()
	TownDecor.trophies = _def.trophies  # the banners taken from Halcyon hang on this town's walls (Crusade War 2); reset after the build
	_town = Town.new()
	_town.name = "Town"
	_town.look = pick_look(City.current(), look_override, OS.get_cmdline_user_args())
	if remembrance != "" and City.current().fixed_look() < 0:  # a pocket's fixed look wins
		_town.look = Town.Look.NIGHT if memory_night else Town.Look.DAY
	_town.hour = hour_override if hour_override >= 0 else TownHour.from_args(OS.get_cmdline_user_args())
	_town.sky = sky_override if sky_override >= 0 else TownSky.from_args(OS.get_cmdline_user_args())
	_town.season = season_override if season_override >= 0 else TownSeason.from_args(OS.get_cmdline_user_args())
	add_child(_town)
	_town.build(_bf.ctx.env, _bf.ground_plane, _bf.camera)
	Person.shaped = Person.shaped and not CrusadeBook.is_crusade(_def.id)
	TownDecor.trophies = 0
	_grid = WalkGrid.new().setup(_bf.ctx.env, _town)
	_crowd = Crowd.new()
	_crowd.name = "Crowd"
	add_child(_crowd)
	_crowd.setup(_bf.ctx.field, _bf.ctx.env, _town, _grid, _bf.ctx.world, seed_value)
	_bf.ctx.crowd = _crowd
	_crowd.sfx = _bf.ctx.sfx
	_town.sfx = _bf.ctx.sfx
	var on_board := _on_board(args)
	if autostart and wants_board(args):
		# A scripted run's --board (v0.11 M1): the night's seed is the first night's, as a fresh god's.
		wish_seed = Descent.seed_for(descend.night if descend != null else 0, _def.id)
	# A board night (v0.11 M1): its wishes, its Tier 5 Gaze and its ascent, handed to each act's Rules in _build_act().
	_descent = Descent.new().setup(_def, wish_seed) if has_descent(_def, on_board, god_night) else null
	if _descent != null:
		_descent.set_traits(_trait_defs())
		_descent.forced_trait_wishes = forced_trait_wishes
		_descent.god_override = wish_god
		_descent.forced_mission_wishes = forced_mission_wishes
	_night = NightState.new() if _def.has_acts() else null
	_cast_before = PackedStringArray()
	if _night != null:
		_night.bell_rang = bell_rang
	_act = _def.first_act() if _night != null else null
	if _act != null:
		_act.night = _night
	var play: MissionDef = _act if _act != null else _def
	var tier := difficulty
	if autostart and Battlefield.arg_value(args, "--difficulty") != "":
		tier = ResponseProfile.tier_named(Battlefield.arg_value(args, "--difficulty"))
	_crowd.profile = _act.town(_night) if _act != null else _def.response_profile(tier)
	var wanted := Battlefield.arg_value(args, "--people")
	# The city's own numbers (CityDef.citizens(), soldiers(); Aldermere's PEOPLE), --people=N scaling both.
	var town_people := City.current().citizens() + City.current().soldiers()
	var people := int(wanted) if wanted != "" else town_people
	var citizens := town_split(people, City.current().citizens(), City.current().soldiers())
	if _descent != null:
		_crowd.traits = _descent.traits
		for tr in _descent.traits:
			tr.apply_profile(_crowd.profile)  # before the crowd is built: a trait may bend the profile
	_crowd.climb_scale = RiteBook.climb_scale(_def.gifts)  # the Watchful Bell (god P3, MS §4); 1.0 for every def but a god's later night
	_bf.ctx.env.damage_scale = RiteBook.scale(_def.gifts, "damage")  # the higher Awakens' gifts (§5), 1.0 without them
	_crowd.spread_scale = RiteBook.scale(_def.gifts, "spread")
	_crowd.panic_scale = RiteBook.scale(_def.gifts, "panic")
	_crowd.spawn(citizens, people - citizens)

	_wired.clear()
	_build_act(powers if not powers.is_empty() else _loadout(OS.get_cmdline_user_args()))
	_apply_night_rules(seed_value)
	if conquest and _descent != null:
		_believers = BelieverRoll.new().setup(_crowd, String(_def.city), believer_seed)
		_believers.mark_carried(carried, _reserved())
		_believers.attach(_rules)
	_overlay = BehaviourOverlay.new().setup(_crowd, _bf)
	_overlay.name = "BehaviourOverlay"
	if "--behaviour" in OS.get_cmdline_user_args():
		BehaviourOverlay.shown = true
	_bf.ui_parent().add_child(_overlay)
	_begin_memory()
	_begin_intro(play)
	_prayers_hold = 0.0
	if _descent != null and not _scripted and not _descent.wishes.is_empty():
		# The town prays at the end of the night's first intro, alone on the screen (v0.11 M1, spec §5.1; v0.11.1, spec §2).
		_prayers_hold = PRAYERS_SECONDS
		_intro_left += PRAYERS_SECONDS
	_sync_intro_hud()
	_show_held_banners()


## How many of `people` are citizens when the town holds `citizens` and `soldiers`: their share, rounded, and none for a town with
## nobody in it (a pocket; no division by zero).
static func town_split(people: int, citizens: int, soldiers: int) -> int:
	return roundi(float(people) * float(citizens) / float(maxi(citizens + soldiers, 1)))


## The look a mission's town is built in: the city's fixed look (a pocket is always night) wins; else the override (>= 0), else the
## command line's --look=.
static func pick_look(city: CityDef, override: int, args: PackedStringArray) -> Town.Look:
	if city.fixed_look() >= 0:
		return city.fixed_look() as Town.Look
	return (override as Town.Look) if override >= 0 else Town.look_from_args(args)


## The night's trait defs (Civilization Traits §4) by `traits_mode`: none, the draw, or the ids forced. Never below Tier 3, and never on a
## Lantern Hunt (the DEV tab's Hunt row keeps a Descent), whose card shows none either (MissionBoard.trait_defs(), ruling R19).
func _trait_defs() -> Array[TraitDef]:
	var out: Array[TraitDef] = []
	if _descent == null or god_night or _descent.tier < TraitBook.TIER or HuntBook.has(_def.id) \
			or (traits_mode == "none" and forced_trait_defs.is_empty()):
		return out
	if not forced_trait_defs.is_empty():
		return forced_trait_defs
	if traits_mode == "draw":
		return TraitBook.draw(wish_seed, _descent.tier, _def.mission_tags, City.current())
	for id in traits_mode.split(","):
		var d := TraitBook.by_id(id.strip_edges())
		if d != null:
			out.append(d)
	return out


## Remembrance's overlay (start() ran): the level in force, the picker, the toggle. No overlay outside Remembrance.
func _begin_memory() -> void:
	_memory = null
	if remembrance == "":
		return
	var top := PowerBook.MAX_LEVEL if PowerBook.has_levels(remembrance) else 1
	levels = levels.duplicate()  # never write into the dictionary Game handed over (the god's own levels)
	var level := clampi(int(levels.get(remembrance, 1)), 1, top)
	levels[remembrance] = level
	_rules.levels = levels
	_memory = MemoryOverlay.new().setup(String(PowerBook.get_power(remembrance).get("name", remembrance)), top, level, memory_night)
	_memory.level_picked.connect(set_memory_level)
	_memory.night_toggled.connect(func(night: bool) -> void: memory_night_toggled.emit(night))
	(_bf.ui_parent() if _bf != null else self).add_child(_memory)  # a bare Mission (the Remembrance tests) has no field yet


## Remembrance's level picker (1-5; 1 only for a power without level tables): the level the power is cast at from now on.
func set_memory_level(level: int) -> void:
	if remembrance == "":
		return
	var top := PowerBook.MAX_LEVEL if PowerBook.has_levels(remembrance) else 1
	var picked := clampi(level, 1, top)
	levels[remembrance] = picked
	if is_instance_valid(_rules):
		_rules.levels[remembrance] = picked
	if is_instance_valid(_memory):
		_memory.set_level(picked)
	memory_level_picked.emit(picked)


## The look's rules (NightRules) once the director has appointed its people: nothing but at NIGHT. The wishes' people are kept out too.
## Then the night's traits settle the town (Civilization Traits §5.2: a Curfew takes its people from those NightRules left out).
func _apply_night_rules(seed_value: int) -> void:
	NightRules.apply(_crowd, _town.look, _reserved(), seed_value, _director)
	if TownHour.of(_town.look) == TownHour.DAWN:
		_crowd.mist = DawnMist.over(City.current().mist_quarters(), mist_seed if mist_seed != 0 else seed_value)
		_town.lay_mist(_crowd.mist)
	if _descent != null:
		_descent.settle(_reserved(), _director)


## The people no night rule and no believer mark may take: the director's reserved and every wish's people.
func _reserved() -> Array:
	var kept: Array = _director.reserved.duplicate() if _director != null else []
	if _descent != null:
		for w in _descent.wishes:
			kept.append_array(w.people())
	return kept


## The gauge and the seal of the act being played (Might gauge): the bots' tier pool, else the def's own when it is a gauge night. A
## remembrance never has one; with neither switch the Rules keep the pool null and the seal empty.
func _arm_might(play: MissionDef) -> void:
	if remembrance != "":
		return
	if might_tier > 0:
		_rules.might = MightPool.for_tier(might_tier)
	elif play.gauge():
		_rules.might = MightPool.make(play.might_capacity, play.might_refill)
	_rules.sealed = play.sealed


## The keys cast this night: the acts played so far and the one being played.
func cast_keys() -> PackedStringArray:
	var out := _cast_before.duplicate()
	if _rules != null:
		for key in _rules.cast_keys:
			if not out.has(key):
				out.append(key)
	return out


## Folds the finished act's cast keys into the night's, before its Rules are let go.
func _carry_cast() -> void:
	_cast_before = cast_keys()


## One act's Rules, director, aim and HUD (v0.09): start() builds the first, next_act() each one after. The order the
## nodes are made in is Last Judgement's and The Warning's since v0.08 -- their instance order feeds the staggers.
func _build_act(loadout: PackedStringArray) -> void:
	var play: MissionDef = _act if _act != null else _def
	_rules = Rules.new()
	_rules.name = "Rules"
	add_child(_rules)
	_rules.setup(loadout, _bf.ctx, _bf.ctx.env, _bf.ctx.field, _crowd, _town, play)
	_rules.levels = levels
	_rules.free_play = remembrance != ""
	_arm_might(play)
	_bf.ctx.rules = _rules
	_rules.over.connect(_on_over)
	_rules.main_won.connect(func() -> void: Music.sting(&"music_sting_objective"))
	_tip_cast = -1
	_rules.cast_made.connect(func(slot: int, _key: String, _at: Vector2) -> void: _tip_cast = slot)
	# Nothing shows a banner until the HUD below is made: the director's setup and the town's responses may raise some.
	var held: Array[String] = []
	var hold := func(text: String) -> void: held.append(text)
	_rules.banner.connect(hold)
	var made := play.make_director()
	if made != null:
		made.god_hint = wish_god  # a --play night's def names no god; its director may still need the type (the crusade's colour)
		if made is TutorialNightDirector:
			(made as TutorialNightDirector).guided = Tips.on()  # before the first step: the guided night waits for its card (TUT-8); no tips = a plain Warning
		if _descent != null:
			# Before the director's setup() gathers or appoints anyone: the wishes are heard and their people reserved first.
			_descent.reserve(_rules, made)
		_director = made.setup(_rules, _crowd, _town, _bf.ctx, _night)
		_rules.director = _director
	if play.lantern != "":
		# v0.11.2: the Lantern the bell's toll turns -- the act being played says whether (The Long Night's Act I does, its Acts II and III do not).
		_rules.lantern = LanternWatch.new().setup(_rules, _crowd, _town, _bf.ctx, play.lantern)
	if _descent != null:
		_descent.attach(_rules, _director)
	_wire_responses()
	_hear_moments()

	_aim = Targeting.new()
	_aim.name = "Targeting"
	_bf.ground_plane.add_child(_aim)
	_aim.setup(_rules, _crowd)
	if remembrance != "":
		# Targeting unfocuses a slot after its cast (connected first, so this runs after): the memory's one slot goes back in focus, as
		# keys 1-5 are the level picker's and a follow-up click ("click again") needs the slot focused.
		_rules.cast_made.connect(func(_s: int, _k: String, _at: Vector2) -> void: focus_slot(0))
	_aim.picked.connect(func(s: int) -> void:
		if s >= 0:
			UiSound.play(&"ui_focus"))

	_hud = Hud.new()
	_hud.name = "Hud"
	_hud.world_viewport = _bf.get_viewport()  # the HUD lives in the root; its tags are placed with the world camera's transform
	_bf.hud_layer.add_child(_hud)
	_hud.bar_type = play.god_type
	_hud.setup(_rules, _crowd, _town, _aim)
	_hud.set_pause_hidden(_pause_hidden)
	_hud.believer_view = believer_view
	_aim.believer_view = believer_view
	_alert = ThreatAlert.new()
	_alert.name = "ThreatAlert"
	_bf.ui_parent().add_child(_alert)
	var wv := WorldView.of(_bf)
	_alert.setup(_rules, wv.display if wv != null else null, alert_allowed)
	# Covered-outline: a tagged person behind a stall, a tree or a house is traced in the tag's colour over what hides them. One layer
	# per battlefield, over the world's grade; each act's HUD hands it its tags.
	if _outlines == null or not is_instance_valid(_outlines):
		_outlines = TagOutlines.new().setup(_hud, _bf)
		_bf.add_child(_outlines)
	else:
		_outlines.hud = _hud
	_rules.banner.disconnect(hold)
	_held_banners = held
	set_ui_hidden(ui_hidden)  # a new act or a restart keeps the interface as the player left it
	_talk_act()  # last: what it makes comes after every node whose instance order feeds a stagger
	if ElbowRoom.allowed(OS.get_cmdline_user_args()):
		if _elbow_room == null:
			_elbow_room = ElbowRoom.new()
			_elbow_room.name = "ElbowRoom"
			add_child(_elbow_room)
		_elbow_room.setup(_crowd, not City.current() is WarFieldCity)
		move_child(_elbow_room, -1)  # after the crowd: it looks when the people have moved


## Whether this night has Town Talk: not in a memory, a pocket or a war, nor where TownTalk.allowed() says no (headless,
## benches and captures without --talk).
func _talk_allowed() -> bool:
	return TownTalk.allowed(OS.get_cmdline_user_args()) and remembrance == "" and not City.current().pocket() \
		and not City.current() is WarFieldCity and not CrusadeBook.is_crusade(_def.id)


## The past nights and the crusade the talk knows of, as [past, crusade_in]: Game's, or with --talk-past (a --play or a
## bench has no god to remember any) made-up ones and a crusade 2 nights off.
static func talk_past(args: PackedStringArray, past: Array, coming: int) -> Array:
	return [TownMemory.demo(), 2] if "--talk-past" in args else [past, coming]


## Town Talk for the act just built. The first makes the memory, the talk and the layer; a later act keeps them and hands
## them its own rules and HUD.
func _talk_act() -> void:
	if not _talk_allowed():
		return
	if _talk == null:
		var known := talk_past(OS.get_cmdline_user_args(), past_nights, crusade_in)
		_talk_memory = TownMemory.new().setup(String(MissionBook.split_city(_def.id)[0]), known[0],
			_town.look == Town.Look.NIGHT, known[1])
		_talk = TownTalk.new().setup(_crowd, _talk_memory, _talk_seed)
		_talk.name = "TownTalk"
		add_child(_talk)  # after the crowd: stepped when the people have moved (it steps the memory first)
		_talk_layer = TalkLayer.new()
		_talk_layer.name = "TalkLayer"
		_talk_layer.process_priority = 1  # after the camera has moved, or the marks trail a panning camera by a frame
		_talk_layer.folded = aim_focused
		_talk_layer.shown = _talk_shown
		_talk_layer.last_words = _talk_last_words
		_bf.hud_layer.add_child(_talk_layer)
		_mission_talk = MissionTalk.new().setup(_talk, _crowd, _talk_seed)
		_mission_talk.name = "MissionTalk"
		add_child(_mission_talk)  # after the town's talk, whose people it borrows
		_mission_talk.intro = in_intro
		_grief = Grief.new().setup(_talk, _crowd, _talk_memory, _mission_talk, _talk_seed)
		_grief.name = "Grief"
		add_child(_grief)  # after the crowd: a kneeling one is drawn on their spot when the people have stepped
		_grief_places = GriefPlaces.new().setup(_crowd, _bf.ctx.env, _town.look == Town.Look.NIGHT, _talk_seed)
		_bf.ctx.world.get_parent().add_child(_grief_places)
		_grief.died.connect(_grief_places.add)
		if HouseChores.on() and HouseLife.moving and _town.look != Town.Look.CURRENT:
			_chores = HouseChores.new().setup(_talk, _crowd, _mission_talk, _town, _bf.ctx.world, _talk_seed)
			_chores.name = "HouseChores"
			add_child(_chores)  # after the crowd, as Grief
		if StreetLife.on() and HouseLife.moving and _town.look != Town.Look.CURRENT:
			_street = StreetLife.new().setup(_talk, _crowd, _mission_talk, _town.look == Town.Look.NIGHT, _bf.ctx.world, _talk_seed, _town.goods)
			_street.name = "StreetLife"
			add_child(_street)
	_talk_memory.watch(_crowd, _bf.ctx.env, _bf.ctx.field)
	_talk.attach(_rules, _bf.ctx.env)
	_mission_talk.attach(_rules)
	_grief.attach(_bf.ctx.field)
	_grief.set_process(true)  # an act that ended has stopped it
	_grief_places.set_process(true)
	if _chores != null:
		_chores.set_process(true)
	if _street != null:
		_street.set_process(true)
	_talk_layer.setup(_talk, _hud, _bf.camera, _mission_talk, _grief)
	_talk_layer.visible = not _pause_hidden
	if _talk_layer.get_index() > _hud.get_index():
		_bf.hud_layer.move_child(_talk_layer, _hud.get_index())  # drawn under the HUD


func _talk_shown() -> bool:
	return not in_intro() and not _ending and not _pause_hidden and Settings.live_talk


## The night ends and its last line stands: the layer then shows that and nothing else, though _talk_shown() is false.
func _talk_last_words() -> bool:
	return _ending and _mission_talk != null and _mission_talk.loud != null and not _pause_hidden and Settings.live_talk


## Ends the talk and lets its parts go (a new night, or the mission leaving).
func _drop_talk() -> void:
	if is_instance_valid(_chores):
		_chores.leave_town()
	if is_instance_valid(_street):
		_street.leave_town()
	if is_instance_valid(_grief):
		_grief.leave_town()  # first: everybody stands, and it lets go of the town's talk
	if is_instance_valid(_grief_places):
		_grief_places.leave_town()
	if is_instance_valid(_mission_talk):
		_mission_talk.leave_town()  # before the town's talk: it gives that its people back
	if _talk_memory != null:
		_talk_memory.unwatch()
		_talk_memory = null
	if is_instance_valid(_talk):
		_talk.leave_town()
		_talk.attach(null, null)
	for n: Node in [_street, _chores, _grief_places, _grief, _mission_talk, _talk, _talk_layer]:
		if not is_instance_valid(n):
			continue
		if n.is_inside_tree():
			n.queue_free()
		else:
			n.free()
	_chores = null
	_street = null
	_grief = null
	_grief_places = null
	_mission_talk = null
	_talk = null
	_talk_layer = null


## This night as the town saw it, for the god's save (TownMemory.seen()); {} on a night without talk.
func town_night() -> Dictionary:
	return _talk_memory.seen() if _talk_memory != null else {}


## Hide or show the whole interface (HIDE_UI_KEY): the HUD layer -- the HUD, its tags, its plates -- and the aim on the ground. Hidden,
## a held press is called off and the focused power let go, so nothing is cast unseen. The pause menu is not on this layer.
func set_ui_hidden(on: bool) -> void:
	ui_hidden = on
	if _bf != null and _bf.hud_layer != null:
		_bf.hud_layer.visible = not on
	if is_instance_valid(_aim):
		if on:
			_pressing = false
			_aim.cancel()
			_aim.unfocus()
		_aim.visible = not on
		_aim.set_process_unhandled_input(not on)


## The loss warning may be seen now: the night under way (no intro, tour or ending), the interface shown (F1, the pause menu), not a memory.
func alert_allowed() -> bool:
	return started() and not in_intro() and not _ending and not ui_hidden and not _pause_hidden and remembrance == "" 		and _bf != null and _bf.hud_layer != null and _bf.hud_layer.visible


## Whether `event` is HIDE_UI_KEY pressed.
static func toggles_ui(event: InputEvent) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == HIDE_UI_KEY


## Shows `text` on the mission's banner, as the town's responses do (god P2 fix wave, review M4: a failed save at the clock's start).
func announce(text: String) -> void:
	if is_instance_valid(_rules):
		_rules.banner.emit(text)


## The banners held while the act was built, after its intro's own (the HUD queues them).
func _show_held_banners() -> void:
	var held := _held_banners
	_held_banners = []
	for text in held:
		_rules.banner.emit(text)


## The town's responses announce themselves on the banner. Each lambda reads `_rules` when it fires, so the act being
## played shows it; each manager is wired once (v0.09: an act after the first, or a raised town, calls this again).
func _wire_responses() -> void:
	if _wire_once(_crowd):
		_crowd.rallied.connect(func(): _rules.banner.emit(CitadelGuard.BANNER))
		_crowd.duty_event.connect(func(_k: int, text: String, _at: Vector2): _rules.banner.emit(text))
		_crowd.suspicion.uneasy.connect(func(): _rules.quiet_banner.emit("THE TOWN GROWS UNEASY"))
		_crowd.suspicion.became_known.connect(func(_why: String): _rules.banner.emit("THE TOWN KNOWS: A GOD IS HERE"))
	if _crowd.bell != null and _wire_once(_crowd.bell):
		_crowd.bell.climbing_started.connect(func():
			_rules.banner.emit(bell_hand(_crowd.bell) + " CLIMBS THE TOWER"))  # (after a takeover too)
		_crowd.bell.rung.connect(func():
			if _rules.lantern == null:  # a Lantern night's toll has its own banner (LanternWatch.TOLL_BANNER)
				_rules.banner.emit("THE BELL TOLLS - THE TOWN IS WARNED"))
		_crowd.bell.silenced.connect(func(_why: String): _rules.banner.emit("THE BELL IS SILENCED"))
		_crowd.bell.keeper_replaced.connect(func():
			_rules.banner.emit(bell_hand(_crowd.bell) + " TAKES THE BELL ROPE"))
	if _crowd.engineers != null and not _crowd.engineers.teams.is_empty() and _wire_once(_crowd.engineers):
		_crowd.engineers.turned_out.connect(func(): _rules.banner.emit("THE ENGINEERS TURN OUT"))
		_crowd.engineers.rebuilt.connect(func(s: Structure):
			var what := "THE DOCK" if s.role == &"dock" else ("THE BRIDGE" if s.kind == Structure.Kind.BRIDGE else
				("THE POSTERN" if s.art_tag == &"postern" else
				("THE MAIN GATE" if s.footprint == City.current().landmark(&"main_gate") else "THE SIDE GATE")))
			_rules.banner.emit(what + " IS REBUILT"))
	if _crowd.ferry != null and _crowd.ferry.state != RiverFerry.State.ENDED and _wire_once(_crowd.ferry):
		_crowd.ferry.opened.connect(func():
			_rules.banner.emit("BOATS TAKE PEOPLE FROM THE DOCK")
			_mission_sound(&"msn_boat", _crowd.ferry.board_at if _crowd.ferry != null else Vector2.INF))
		# Act III's last ferry announces itself (JudgementDirector's event), so it gets no second banner.
		_crowd.ferry.closed.connect(func(why: String):
			if why != "the last ferry":
				_rules.banner.emit("THE BOATS ARE STOPPED"))
	if _crowd.marshals != null and _wire_once(_crowd.marshals):
		_crowd.marshals.posted.connect(func(): _rules.banner.emit("THE SOLDIERS TAKE THE GATES"))
	if _crowd.rescue != null and _wire_once(_crowd.rescue):
		_crowd.rescue.first_rescue.connect(func(): _rules.banner.emit("SURVIVORS DUG FROM THE RUBBLE"))
	if _crowd.rite != null and _crowd.rite.state != BanishingRite.State.ENDED and _wire_once(_crowd.rite):
		var rite := _crowd.rite
		rite.gathering.connect(func(): _rules.banner.emit("THE CLERGY GATHER AT THE CATHEDRAL"))
		rite.started.connect(func():
			_rules.banner.emit("THE BANISHING RITE BEGINS")
			_mission_sound(&"msn_chant", _crowd.rite.centre if _crowd.rite != null else Vector2.INF))
		rite.broken.connect(func(_why: String):
			_rules.banner.emit("THE RITE IS BROKEN")
			_mission_sound(&"msn_scatter", _crowd.rite.centre if _crowd.rite != null else Vector2.INF))
		rite.ended.connect(func(_why: String): _rules.banner.emit("THE RITE IS ENDED"))
		rite.completed.connect(func():
			_rules.banner.emit("THE CLERGY BANISH YOU - %d s LOST" % roundi(_rules.banish()))
			_mission_sound(&"msn_doom", _crowd.rite.centre if _crowd.rite != null else Vector2.INF))


## The great moments' ears on this act's town.
func _hear_moments() -> void:
	if _scripted or remembrance != "" or _bf == null or _bf.ctx == null:
		return  # they slow the clock and move the camera: a scripted run has none
	if not is_instance_valid(_moments):
		_moments = GreatMoment.new().setup(self)
		add_child(_moments)
		_bf.ui_parent().add_child(_moments.bars)
	_moments.listen(_crowd, _bf.ctx.field, _bf.ctx.env)
	if _director is CrusadeDirector:
		_moments.listen_war(_director as CrusadeDirector)


func _drop_moments() -> void:
	for n: Variant in [_moments.bars if is_instance_valid(_moments) else null, _moments, _aftermath]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	_moments = null
	_aftermath = null


## Whether a great moment may begin: the night is under way, and the player is neither aiming nor reading.
func moment_allowed() -> bool:
	return started() and not _scripted and not _ending and not in_intro() and not ui_hidden and not _pause_hidden and not _pressing \
		and not info_open() and not legend_open() and Tips.current() == &"" and is_instance_valid(_aim) and _aim.slot < 0 and Battlefield.key_pan_dir() == Vector2.ZERO


func battlefield() -> Battlefield:
	return _bf


func moments() -> GreatMoment:
	return _moments


func crowd() -> Crowd:
	return _crowd


func town() -> Town:
	return _town


## `at` (screen px) kept where the camera may stand at its zoom of now.
func keep_view(at: Vector2) -> Vector2:
	return clamp_view(at, _bf.camera.zoom.x, get_viewport().get_visible_rect().size)


## A mission cue at a ground point through the battlefield's FX context; nothing with no context, an unknown cue or Vector2.INF.
func _mission_sound(cue: StringName, at: Vector2) -> void:
	if is_instance_valid(_bf) and _bf.ctx != null and Sfx.CATALOG.has(cue) and at != Vector2.INF:
		_bf.ctx.play(cue, at)


## True the first time a manager is asked about, and marks it wired.
func _wire_once(manager: Object) -> bool:
	var id := manager.get_instance_id()
	if _wired.has(id):
		return false
	_wired[id] = true
	return true


## The zoom play rests at: the mission's own (the Crusade War's closer one), else PLAY_ZOOM.
func _play_zoom(play: MissionDef = null) -> float:
	var def: MissionDef = play if play != null else (_act if _act != null else _def)
	return def.play_zoom if def != null and def.play_zoom > 0.0 else PLAY_ZOOM


## The camera, the intro sweep and its banner for the mission or act about to be played.
func _begin_intro(play: MissionDef) -> void:
	if _scripted or remembrance != "":
		# The scripted runs time their casts from the first frame and frame the town the way milestone 3 did,
		# so their captures and numbers stay comparable: no intro for them.
		_tour = null
		_intro_left = 0.0
		_bf.camera.zoom_to(_play_zoom(play))
		_bf.sim_zoom = SIM_PLAY_ZOOM
		var framed := Vector2(0, -2) if play.id == MissionBook.LAST_JUDGEMENT else play.camera()
		_bf.camera.position = Iso.ground_to_screen(framed).round()
		if is_instance_valid(_hud):
			_hud.play_began()  # v0.11.1: a scripted run starts at once, so its captures show the how-to-win line too
	else:
		_rules.set_process(false)  # the clock waits for the camera
		_bf.camera.zoom_to(INTRO_FROM_ZOOM)
		_bf.sim_zoom = SIM_INTRO_ZOOM
		_bf.camera.position = Iso.ground_to_screen(play.intro_from).round()
		var stops: Array = _director.tour() if _director != null else []
		var pace: Vector2 = _director.tour_pace() if _director != null else Vector2.ZERO
		_tour = IntroTour.new().setup(play.intro_from, raised(stops), play.camera(), pace) if not stops.is_empty() else null
		_intro_left = _tour.seconds() if _tour != null else INTRO_SECONDS
		_speech = _director.opening_lines() if _director != null and _tour != null else ([] as Array[String])
		_speech_i = 0
		_speech_t = 0.0
		_speech_focus = Vector2.INF
		_speech_cam = Vector2.INF
		_intro_left += float(_speech.size()) * SPEECH_GAP
		if play.intro_banner != "":
			_rules.banner.emit(play.intro_banner)


## The ability bar's open and page, as _restore_bar() takes them back; {} when the HUD has no bar (a night with no Might gauge).
func _bar_state() -> Dictionary:
	if _hud == null or _hud.bar == null:
		return {}
	return {"open": _hud.bar.open, "page": _hud.bar.page}


## Gives the new act's ability bar the open and page the last act's had (`state` from _bar_state()); {} changes nothing.
func _restore_bar(state: Dictionary) -> void:
	if state.is_empty() or _hud == null or _hud.bar == null:
		return
	_hud.bar.open = bool(state.open) and not _hud.bar.pages().is_empty()
	_hud.bar.page = clampi(int(state.page), 0, maxi(_hud.bar.pages().size() - 1, 0))


## The next act of the night (v0.09), in the same town: the old act's director hands over what it carries and lets go,
## the old Rules let go of the world, and the act chosen (`path` after a choice card, else the only one) begins with a
## fresh Rules, director, aim and HUD -- every cooldown ready -- after its own intro sweep.
func next_act(powers: PackedStringArray, path := "") -> void:
	if _night == null or _act == null or _act.is_last():
		return
	_close_legend()
	_close_info()
	if _talk != null:
		_grief.clear()
		_grief_places.clear()  # with the people of the act
		if _chores != null:
			_chores.clear()
		if _street != null:
			_street.clear()
		_mission_talk.attach(null)  # before the act's director and people go
		_talk.clear()
	var ids := _act.next
	var id := path if path != "" and ids.has(path) else String(ids[0])
	if ids.size() > 1:
		_night.path = id
	if _director != null:
		_director.carry(_night)
		_director._unhook_collapse()
		_director.teardown()
		_rules.director = null
		if is_instance_valid(_crowd):
			_crowd.clear_mission_hooks()
	_director = null
	if _descent != null:
		_descent.next_act(_rules)  # its seconds count toward the night's time
	_carry_cast()
	_rules.teardown()
	_rules.queue_free()
	# Every power still playing ends here, with the act that cast it: an Act I Heaven Splitter must not fall on the
	# Prince or the Mayor during Act II's intro (v0.09 final review).
	_bf.end_powers()
	_crowd.drop_held()  # v0.11.2: and so with the danger it held for its impact -- the crowd outlives the act
	_aim.queue_free()
	var bar_kept := _bar_state()
	_hud.queue_free()
	if is_instance_valid(_alert):
		_alert.queue_free()
	if is_inside_tree():
		get_tree().root.gui_release_focus()  # v0.11.1: as in start()
	_pressing = false  # a press held over the old aim is not the new one's to release
	_act = _def.act(id)
	_act.night = _night
	# The town rises to the act's (never lowers): what turned on is wired for its banners and announced.
	var raised := _crowd.raise_profile(_act.town(_night))
	_wire_responses()
	_hear_moments()
	Engine.time_scale = 1.0
	_bf.ctx.impact.set_base_time_scale(1.0)
	_ending = false
	_build_act(powers if not powers.is_empty() else _act.default_loadout)
	if _believers != null:
		_believers.attach(_rules)
	_restore_bar(bar_kept)
	_begin_intro(_act)
	_prayers_hold = 0.0
	_sync_intro_hud()
	if not raised.is_empty():
		# After the act's own banner (the HUD queues them).
		_rules.banner.emit("THE TOWN PREPARES: " + ", ".join(raised).to_upper())
	_show_held_banners()


## The acts that may follow the one being played (v0.09): two for the choice card, one, or none after the last act or
## for a single mission.
func next_choices() -> Array:
	if _night == null or _act == null or _act.is_last():
		return []
	var out := []
	for id in _act.next:
		var a := _def.act(id)
		a.night = _night  # the interlude's card line and objectives read the night so far
		out.append(a)
	return out


## The night being played (v0.09), or null for a single mission.
func night() -> NightState:
	return _night


## The act being played (v0.09), or null for a single mission.
func act() -> ActDef:
	return _act


## The board night being played (v0.11 M1), or null.
func descent() -> Descent:
	return _descent


## The night's carried believers (World Map + Conquer Progress), or null off conquest nights.
func believers() -> BelieverRoll:
	return _believers


## How many carried believers are still alive, or -1 with no roll.
func carried_alive() -> int:
	return _believers.carried_alive() if _believers != null else -1


## The god ascends (v0.11 M1, spec §6): once a board night's main objective is done, F (or the ASCEND plate) ends it, won.
## False when there is nothing to ascend from: off the board, before the main objective, in the intro or the ending.
func ascend() -> bool:
	if not started() or _ending or in_intro() or _descent == null or not _rules.main_done or _rules.finished:
		return false
	if is_instance_valid(_hud):
		var play: MissionDef = _act if _act != null else _def
		_hud.rise(_rules.last_cast if _rules.last_cast != Vector2.INF else play.camera())
	return _rules.ascend()


## The details key (v0.11.1 §1.3): TAB pressed -- not an echo, nor a release. In a mission nothing else uses it.
static func toggles_details(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo and event.physical_keycode == KEY_TAB 			and not (event.alt_pressed or event.ctrl_pressed or event.meta_pressed)
	return false


## The ascent's key (spec §6): F pressed -- not an echo, nor a release. Nothing else in a mission uses it.
static func ascends(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo and event.physical_keycode == KEY_F
	return false


## True while the sweep is still landing: the world does not yet respond to input or run its clock.
## The running mission's rules (its clock, DP, stability), for whoever drives it. Null until started().
func rules() -> Rules:
	return _rules


func in_intro() -> bool:
	return _intro_left > 0.0


## The intro is a tour of the mission's key places (v0.10 M6), not the sweep.
func touring() -> bool:
	return in_intro() and _tour != null


## Ends the intro at once (v0.10 M6): the sweep or the tour lands, and the clock starts.
func skip_intro() -> void:
	if in_intro():
		if not _speech.is_empty() and is_instance_valid(_hud):
			_hud.drop_banners()  # a skipped opening leaves none of its lines to appear over the play
		_land()


## A photograph aid: `--dev-zoom=Z` rests the camera at Z (0.35..1.6), as if the wheel had gone there, lowering the zoom-out limit to it.
func apply_dev_zoom() -> void:
	var dev_zoom := Battlefield.arg_value(OS.get_cmdline_user_args(), "--dev-zoom")
	if dev_zoom == "":
		return
	_bf.camera.zoom_to(clampf(float(dev_zoom), Settings.ZOOM_OUT_FAR, ZOOM_MAX))
	Settings.live_zoom_out = minf(Settings.live_zoom_out, _bf.camera.logical_zoom())
	_bf.sim_zoom = _bf.camera.logical_zoom() * SIM_PLAY_ZOOM / PLAY_ZOOM
	_pan(Vector2.ZERO)


## A photograph aid (Game --shots): the camera rests over the ground point `at`, kept on the drawn ground.
func look_at_ground(at: Vector2) -> void:
	_bf.camera.position = Iso.ground_to_screen(at).round()
	_pan(Vector2.ZERO)


## The intro is over (v0.10 M6): the camera rests on the mission's own spot, the tour's caption goes, and the clock starts.
func _land(keep_camera := false) -> void:
	var play: MissionDef = _act if _act != null else _def
	_intro_left = 0.0
	_prayers_hold = 0.0
	_tour = null
	_speech = []
	_speech_focus = Vector2.INF
	_speech_cam = Vector2.INF
	if not keep_camera:
		_bf.camera.position = Iso.ground_to_screen(play.camera()).round()
		_bf.camera.zoom_to(_play_zoom(play))
		_bf.sim_zoom = SIM_PLAY_ZOOM
		apply_dev_zoom()
	if is_instance_valid(_hud):
		_hud.set_caption("")
		_hud.praying = false
		_hud.intro = false
		_hud.play_began()  # v0.11.1: the how-to-win line flashes once now
	_rules.set_process(true)
	clock_started.emit()
	_tips_ready()


## How much of this frame's `delta` the intro takes (v0.11.1, spec §2: one message at a time). The opening's banners come first:
## the tour waits at its start until the HUD's queue is empty, and the prayers hold does not begin while one is up.
func _intro_step(delta: float) -> float:
	if not is_instance_valid(_hud) or not _hud.banner_up():
		return delta
	if _tour != null and _tour.at_start():
		return 0.0
	if _prayers_hold > 0.0:
		# Up to the hold's start, and no further; inside the hold nothing is spent while a banner hides the plate.
		return minf(delta, maxf(_intro_left - _prayers_hold, 0.0))
	return delta


## The tour is done: the director's opening lines go up one after another (a herald, then our Prophet), SPEECH_GAP apart, while the clock waits.
func _say_opening(dt: float) -> void:
	if _speech_i >= _speech.size():
		return
	_speech_t -= dt
	if _speech_t > 0.0:
		return
	_rules.banner.emit(_speech[_speech_i])
	if _director != null:
		_director.opening_said(_speech_i)
	if _director != null:
		_speech_focus = _director.opening_focus(_speech_i)
		if _speech_cam == Vector2.INF and _tour != null:
			_speech_cam = _tour.camera()
	_speech_i += 1
	_speech_t = SPEECH_GAP


## The HUD's view of the intro (v0.11.1): `intro` while it runs, and the prayers plate only in the last PRAYERS_SECONDS and with
## no banner up (one message at a time).
func _sync_intro_hud() -> void:
	if not is_instance_valid(_hud):
		return
	var running := _intro_left > 0.0
	_hud.intro = running
	_hud.praying = running and _prayers_hold > 0.0 and _intro_left <= _prayers_hold and not _hud.banner_up()


## A press that skips the tour (v0.10 M6, spec §5): Space, Enter or a left click, pressed -- not an echo, nor a release.
static func skips_tour(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo and event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]
	if event is InputEventMouseButton:
		return event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	return false


## The tour's stops with the camera looking TOUR_RAISE above each (v0.10 M6): each ground point moved up the screen by
## TOUR_RAISE at PLAY_ZOOM, its caption kept.
static func raised(stops: Array) -> Array:
	var out := []
	for s: Array in stops:
		var up := Iso.ground_to_screen(s[0] as Vector2) - Vector2(0.0, TOUR_RAISE / PLAY_ZOOM)
		out.append([Iso.screen_to_ground(up), s[1]])
	return out


## The mission to play: Game's choice, or for a standalone run the command line's --mission=<id> (v0.08); on the board, its
## tier's version (v0.11 M1).
func _mission_def(args: PackedStringArray) -> MissionDef:
	if remembrance != "":
		return MissionBook.remembrance()
	if night_def.is_valid():
		return night_def.call()
	var wanted_mission := Battlefield.arg_value(args, "--mission") if autostart else ""
	var chosen := def_for(wanted_mission if wanted_mission != "" else mission_id, _on_board(args), descend, maxi(at_tier, wanted_tier(args)))
	if "--bench" in args and chosen != null and chosen.director == CrusadeDirector:
		# The crusade's bench (Crusade War 2, spec 11): `--muster=capital` the Capital's host (Crusade War 4: all its believers, the worst case: ours 250), `--crusade-level=N` Halcyon's level there.
		var bench_level := maxi(int(Battlefield.arg_value(args, "--crusade-level")), 1)
		if Battlefield.arg_value(args, "--muster") == "capital":
			chosen.muster = CrusadeMuster.make("capital", Conquest.population("capital"), 0, bench_level)
		elif bench_level > 1:
			chosen.muster = CrusadeMuster.make(CrusadeDirector.DEV_TOWN, CrusadeDirector.DEV_BELIEVERS, 0, bench_level)
	return chosen


## The mission for `id` (v0.11 M1): on the board, its tier's version (TierBook.board(), with `state`'s upgrades); else
## MissionBook's -- the campaign's, a standalone run's, a scripted run's.
## `at_tier` (Mission Cards §8) plays a board family at that tier's version (0: its own tier).
static func def_for(id: String, on_board: bool, state: DescendState, at_tier := 0) -> MissionDef:
	var parts := MissionBook.split_city(id)
	if parts[1] != &"":
		return MissionBook.in_city(def_for(parts[0], on_board, state, at_tier), parts[1])
	if on_board and TierBook.board_tier(id) > 0:
		return TierBook.board(id, state, at_tier)
	return MissionBook.get_mission(id)


## Why this start would be refused (hosting_error() of the mission and town it is about to be played in), or "".
func _refusal_of_start() -> String:
	if unhosted_ok:
		return ""
	var args := OS.get_cmdline_user_args()
	var def := _mission_def(args)
	return hosting_error(def, city_for(def, city, args, autostart))


## Why `town_id` cannot host `def` (v0.12 C6), or "" when it can: the mission's home town always does; another needs the mission's
## overrides file and the places it needs (MissionBook.hostable()). `def` may already be put in the town (its id is the base id).
static func hosting_error(def: MissionDef, town_id: StringName) -> String:
	var home := MissionBook.get_mission(def.id)
	if town_id == (home.city if home.id == def.id else def.city):
		return ""
	if not City.has(town_id):
		return "%s: unknown town '%s'" % [def.id, town_id]
	if not MissionBook.hostable(def.id, City.by_id(town_id)):
		return "%s: '%s' does not host it (no overrides file named %s.gd in its missions folder, or places missing)" % [def.id, town_id, def.id]
	return ""


## The city a mission is played in (v0.12): a scripted run's `city_var`, else the command line's --city= (only when the mission
## starts on its own), else the def's own. Mission wraps the def in that town when it differs from the def's.
static func city_for(def: MissionDef, city_var: StringName, args: PackedStringArray, autostart_run: bool) -> StringName:
	if city_var != &"":
		return city_var
	var wanted := wanted_city(args, autostart_run)
	return wanted if wanted != &"" else def.city


## The command line's --city=<id> when the mission starts on its own (`Game` ignores it: the DEV tab is the game's door), else &"".
static func wanted_city(args: PackedStringArray, autostart_run: bool) -> StringName:
	return StringName(Battlefield.arg_value(args, "--city")) if autostart_run else &""


## Whether a night of `def` has a Descent (v0.12, D20): a board night in Aldermere only -- no wishes, believers, banking or tier
## progress in another town. A Lantern Hunt has one too (god P5, MS §1, R6, open issue 4: it hears the tier's wishes and banks believers, as
## the stand-ins did); a rite does not. `any_town` (a god's Endless night, World Map + Conquer Progress): a board night in another town
## has one too when that town hears wishes (CityDef.wishes()); the DEV tab's nights there still have none.
static func has_descent(def: MissionDef, on_board: bool, any_town := false) -> bool:
	if not on_board or not (TierBook.board_tier(def.id) > 0 or HuntBook.has(def.id)):
		return false
	if def.city == &"aldermere":
		return true
	return any_town and City.has(def.city) and City.by_id(def.city).wishes()


## This is a board night (v0.11 M1): Game said so, or a standalone run was given --board.
func _on_board(args: PackedStringArray) -> bool:
	return board or at_tier > 0 or (autostart and wants_board(args))


## The command line asks for the board's version of the mission (v0.11 M1): `--mission=<id> --board --mission-test` (or --bench)
## plays the tier's clock, readiness and budget, its wishes and its ascent, as Game does.
static func wants_board(args: PackedStringArray) -> bool:
	return "--board" in args or wanted_tier(args) > 0


## The command line asks for a board family at a tier (Mission Cards §8): `--at-tier=N`, 0 when absent. It implies --board.
static func wanted_tier(args: PackedStringArray) -> int:
	return int(Battlefield.arg_value(args, "--at-tier"))


## The drafted loadout: the command line's, or the mission's default. _ready() asks before start() has chosen the
## mission, so it is looked up here when there is none yet.
func _loadout(args: PackedStringArray) -> PackedStringArray:
	var wanted := Battlefield.arg_value(args, "--loadout")
	var def := _def if _def != null else _mission_def(args)
	var keys := PackedStringArray(def.default_loadout)
	if wanted != "":
		keys = PackedStringArray()
		for key in wanted.split(","):
			if PowerBook.get_power(key).is_empty():
				push_warning("Unknown power in --loadout: " + key)
			else:
				keys.append(key)
	return keys


func _on_structure_destroyed(s: Structure, _kind: StringName) -> void:
	if is_instance_valid(_town) and is_instance_valid(_rules) and s in _town.bridges:
		_rules.banner.emit("THE BRIDGE HAS FALLEN")


## Blight landed (v0.05): what it ruined, for the player -- the town itself is not told.
func _on_structure_blighted(s: Structure) -> void:
	if is_instance_valid(_rules):
		_rules.banner.emit(blight_banner(s))


## Who is on the bell rope, for its banners: the bellkeeper, a soldier who took it over (v0.07), or the watchman -- or
## a citizen the warning passed to -- climbing in a dead keeper's place (v0.08, The Warning).
static func bell_hand(bell: BellNetwork) -> String:
	if not is_instance_valid(bell.keeper):
		return "THE BELLKEEPER"
	var p := bell.keeper
	if p.soldier:
		return "A SOLDIER"
	if p.profile == null or p.profile.role == CitizenProfile.Role.BELLKEEPER:
		return "THE BELLKEEPER"
	return "THE WATCHMAN" if p.profile.role == CitizenProfile.Role.WATCHMAN else "A CITIZEN"


static func blight_banner(s: Structure) -> String:
	if s.art_tag == &"bell_tower":
		return "BLIGHT - THE BELL IS CRACKED"
	if s.role == &"temple":
		return "BLIGHT - THE CATHEDRAL IS DEFILED"
	if s.role == &"dock":
		return "BLIGHT - THE DOCK ROTS"
	if s.kind == Structure.Kind.GATE:
		var which := "THE POSTERN" if s.art_tag == &"postern" else (
			"THE MAIN GATE" if s.footprint == City.current().landmark(&"main_gate") else "THE SIDE GATE")
		return "BLIGHT - %s IS JAMMED" % which
	return "BLIGHT - THE %s IS POISONED" % ("WELL" if s.art_tag == &"well" else "FOUNTAIN")


func _on_over(won: bool, reason: String) -> void:
	if remembrance != "":
		return  # a memory is never won or lost, scored or reported
	if _descent != null:
		_descent.close(_rules)  # the night is over, ascended or caught: held keep wishes are granted on an ascent (spec §6.3)
	if _rite_won():
		_show_rite_win()
	else:
		_rules.banner.emit(ASCEND_BANNER if _rules.ascended else ResultsScreen.title_for(won, reason, _def))
	if _scripted:
		# The scripted runs have no Results screen to show, so they keep printing what they found.
		if _act != null:
			print("MISSION act=%s won=%s reason=%s time=%.1f" % [_act.id, won, reason, float(_rules.result().time)])
		if _rules.mission.scored:
			print("MISSION result won=%s reason=%s score=%d rank=%s" % [won, reason, _rules.score(), _rules.rank()])
			for line: Dictionary in _rules.stat_lines():
				print("  %-22s %8s %6d" % [line.label, line.value, line.points])
		else:
			var res := _rules.result()
			print("MISSION result won=%s reason=%s time=%.1f relays=%s" % [won, reason, float(res.time),
				res.get("relays", 0)])
	_play_ending(reason)


## A won rite (god P3, MS §5, plan P3-18): the rite's light rises twice as wide as the ascent's and the win plate replaces the
## stack, the strip and the slots; no banner (ResultsScreen.title_for() has no title for a rite). The bank happened at the decision.
func _show_rite_win() -> void:
	var rite := _rules.director if started() else null
	if rite != null and rite.rite_id() != "" and is_instance_valid(_hud):
		_hud.rise(rite.rite_light(), RITE_RISE)
		_hud.show_rite_plate(RiteBook.plate_lines(rite.rite_id()))


## The run was a rite, and it is won (god P3).
func _rite_won() -> bool:
	return started() and _rules.won and _rules.director != null and _rules.director.rite_id() != ""


## The night's god's type ("" without one).
func _mission_god() -> String:
	return tip_god_type()


## Whether the last blow and the quiet view are this end's: a town's, with no scene or length of its own (a rite, an ascent, the Crusade).
func _ends_quietly(ended: Rules) -> bool:
	return is_instance_valid(_moments) and GreatMoment.on() and not _rite_won() and not ended.ascended and not City.current().pocket() \
		and (ended.director == null or ended.director.ending_seconds() <= 0.0)


## A battle has an ending of its own (WarMoments, WarRout): it keeps its view, its pace and its sounds, in the bars; then comes the field an hour later (WarAftermath).
func _ends_on_field(ended: Rules) -> bool:
	return is_instance_valid(_moments) and GreatMoment.on() and ended.director is CrusadeDirector


## The quiet last view (Aftermath) of a night in a town. False when another night began meanwhile: this one has nothing left to say.
func _show_aftermath(ended: Rules) -> bool:
	var field := _ends_on_field(ended)
	if not field and not _ends_quietly(ended):
		if is_instance_valid(_moments):
			_moments.release()
		return true
	var blow := _moments.last_place()
	_moments.release(true)  # (the bars stay, and the HUD away: only the town is left to see)
	_aftermath = WarAftermath.new().setup_field(self, ended.director as CrusadeDirector, ended.won) if field else Aftermath.new().setup(self, ended.stability.total(), blow)
	var over: Node = _bf.ctx.env.fx_back
	over.add_child(_aftermath)
	if is_instance_valid(_aftermath.smokes):
		over.add_child(_aftermath.smokes)
	if is_instance_valid(_town.mood):
		_town.mood.end_with(_aftermath.grim)
	_bf.ctx.impact.set_base_time_scale(Aftermath.PACE, Impact.heard_at(Aftermath.PACE))
	while not _aftermath.over():
		await get_tree().process_frame
		if not is_inside_tree():
			return false
		if ended != _rules or not is_instance_valid(_aftermath):
			return false
		if can_process():
			_aftermath.step(minf(get_process_delta_time() / maxf(Engine.time_scale, 0.001), ENDING_MAX_STEP))
	_bf.ctx.impact.set_base_time_scale(1.0)
	_moments.release()
	return true


func _play_ending(reason: String) -> void:
	if _mission_talk != null:
		_talk_layer.look()  # the last line is judged on the screen of this moment
		_mission_talk.finish(reason, _rules.ascended)
	if _grief != null:
		_grief.clear()
		_grief.set_process(false)  # nobody kneels anew, and nobody cries, under the last line
		_grief_places.set_process(false)  # what lies there stays, and nothing more is laid
		if _chores != null:
			_chores.clear()
			_chores.set_process(false)
		if _street != null:
			_street.clear()
			_street.set_process(false)
	_ending = true
	_ending_for = 0.0
	_ending_skip = false
	set_ui_hidden(false)  # the ending's banner and the result are never hidden
	_aim.unfocus()
	if _ends_quietly(_rules):
		_moments.last_blow(_moments.last_place())
		_moments.say(ResultsScreen.title_for(_rules.won, reason, _def))
	elif _ends_on_field(_rules):
		_moments.last_blow(Vector2.INF, false)
		_moments.say(ResultsScreen.title_for(_rules.won, reason, _def))
	elif is_instance_valid(_moments):
		_moments.release()
	var ended := _rules
	var early := {}
	if report_on_decision and (_night == null or _act.is_last()):
		early = _final_result()
		decided.emit(early)
	if not _scripted or "--war-ending" in OS.get_cmdline_user_args():  # (the flag: a scripted windowed run films the ending)
		# The scripted runs keep milestone 3's timing: no slow motion for them.
		_bf.ctx.impact.set_base_time_scale(ENDING_TIME_SCALE, Impact.heard_at(ENDING_TIME_SCALE))
		var wait := ASCEND_SECONDS if _rules.ascended else (RITE_SECONDS if _rite_won() else maxf(ENDING_SECONDS, _rules.director.ending_seconds() if _rules.director != null else 0.0))
		# Frame time counted from the next frame, each frame's share capped: a SceneTreeTimer made during _process is charged
		# that whole frame's delta at once, so one long frame before the ending (a hitch on a loaded machine: 3 s and more)
		# used to swallow the slow motion and report within the same frame -- before a Restart could come, or a fade-in end.
		# Frames, not the wall clock: at --fixed-fps 60 it is 180 frames (ascent 120), as the timer was, so references stay
		# deterministic. The delta is scaled by Engine.time_scale (the ending's 0.3, a hit's dip): dividing gives the real step.
		if _rite_won() and _rules.director != null:
			_ending_scene = _rules.director.ending_scene(_bf, _mission_god(), RiteBook.plate_lines(_rules.director.rite_id()))
		if _ending_scene != null:
			wait = INF  # the scene says when it is over, or a press does
		var left := wait
		var slow: float = ended.director.ending_slow_seconds() if ended.director != null and wait != INF else -1.0
		if ended.director != null and wait != INF:
			ended.director.ending_step(0.0)  # before another frame: whoever must lay down his blade at the win does
		while left > ENDING_EPSILON and not _ending_skip:
			if wait == INF and (not is_instance_valid(_ending_scene) or bool(_ending_scene.call(&"done"))):
				break
			await get_tree().process_frame
			if not is_inside_tree():
				return  # taken down during its ending: nothing to report to
			if ended != _rules:
				break
			if not can_process():
				continue  # paused: the ending waits
			var real := minf(get_process_delta_time() / maxf(Engine.time_scale, 0.001), ENDING_MAX_STEP)
			left -= real
			_ending_for += real
			if ended.director != null:
				ended.director.ending_step(get_process_delta_time())
				if slow >= 0.0 and _ending_for >= slow:
					slow = -1.0
					_bf.ctx.impact.set_base_time_scale(1.0)
		if ended != _rules:
			# A start() or next_act() came during the slow motion (v0.09): it restored the time scale, and this ending
			# is no longer the one being played -- reporting it now would speak for the wrong mission or act.
			return
		_bf.ctx.impact.set_base_time_scale(1.0)
	if _mission_talk != null:
		_mission_talk.clear()  # the ending lets go, and the last line with it
	if early.is_empty() and (_night == null or _act.is_last()):
		early = _final_result()
	if not early.is_empty():
		if not await _show_aftermath(ended):
			return
		finished.emit(early)
		return
	if is_instance_valid(_moments):
		_moments.release()
	var res := _rules.result()
	_night.record(_act.id, res, _crowd)
	res["cast"] = cast_keys()
	act_over.emit(res)


## The run's last result, as `finished` carries it: the mission's, or the night's with this last act recorded; a board night's with its
## Descent's report.
func _final_result() -> Dictionary:
	var res := _rules.result()
	res["cast"] = cast_keys()
	if _night == null:
		return _with_descent(res)
	_night.record(_act.id, res, _crowd)
	var out := _night.result(res, _def.id, _def.scored)
	out["cast"] = cast_keys()
	return _with_descent(out)


## A board night's result (v0.11 M1) with its Descent's report merged in ("descend"); any other as it is.
func _with_descent(res: Dictionary) -> Dictionary:
	if _descent != null:
		_descent.close(_rules)  # idempotent: the same call as _on_over(), for a report built any other way
		res.merge(_descent.report(_rules))
		if _believers != null:
			res["conquest"] = _believers.report(_rules.main_done, _rules.ascended, _reserved())
	if _talk_memory != null:
		res["town_night"] = town_night()  # what the town will remember (GodNight.bank())
	return res


## Whether `event` ends the ending now (Crusade War climax): a key or a click, once the director lets it. The camera's own keys and the wheel do not.
func skips_ending(event: InputEvent) -> bool:
	var after: float = _rules.director.ending_skip_after() if _rules != null and _rules.director != null else -1.0
	if after < 0.0 or _ending_for < after or not event.is_pressed() or event.is_echo():
		return false
	if event is InputEventMouseButton:
		return event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]
	return event is InputEventKey and not event.physical_keycode in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT]


func _unhandled_input(event: InputEvent) -> void:
	if not started():
		return
	if _ending:
		if is_instance_valid(_ending_scene) and bool(_ending_scene.call(&"press", event)):
			get_viewport().set_input_as_handled()
		elif is_instance_valid(_aftermath):
			if (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed() and not event.is_echo():
				_aftermath.skip()
				if is_inside_tree():
					get_viewport().set_input_as_handled()
		elif skips_ending(event):
			_ending_skip = true
			if is_inside_tree():
				get_viewport().set_input_as_handled()
		return  # the mission is over; nothing to aim or pause
	if is_instance_valid(_moments) and _moments.running() and event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventMouseButton):
		_moments.cut()  # a key still does its work; a click only ends the moment, since what it was aimed at has moved
		if event is InputEventMouseButton:
			if is_inside_tree():
				get_viewport().set_input_as_handled()
			return
	if toggles_ui(event):
		if is_inside_tree():
			get_viewport().set_input_as_handled()
		set_ui_hidden(not ui_hidden)
		return
	if ui_hidden:
		# Watching the town: no click casts or lets go; a slot key, TAB, H or I brings the interface back and then does its own work.
		if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			return
		if event is InputEventKey and event.pressed and not event.echo \
				and (event.physical_keycode in SLOT_KEYS or event.physical_keycode in [KEY_TAB, KEY_H, KEY_I] \
				or wakes_bar(event)):
			set_ui_hidden(false)
	if toggles_info(event):
		# I opens the mission's info panel, or closes it; it closes the legend first if that is up. Handled here, so the panel it opens
		# cannot take the same press and close at once.
		if in_intro():
			return  # the intro tour shows the places already
		var ivp := get_viewport()
		if ivp != null:
			ivp.set_input_as_handled()
		if info_open():
			_info.close()
		else:
			open_info()
		return
	if toggles_legend(event):
		# H opens the legend (over the intro's tour too), or turns its page. Handled here, so the panel it opens cannot take the
		# same press and turn to page 2 at once.
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()
		if legend_open():
			_legend.open_next()
		else:
			open_legend()
		return
	if legend_open() or info_open():
		return  # R, F, the slots and every cast wait for the legend or the info panel to close
	if toggles_believers(event) and started() and not _ending:
		var bvp := get_viewport()
		if bvp != null:
			bvp.set_input_as_handled()
		set_believer_view(not believer_view)
		return
	if in_intro() and not (event is InputEventKey and event.physical_keycode == KEY_ESCAPE):
		if skips_tour(event) or (_director != null and _director.skip_on_any_key() and event is InputEventKey and event.pressed and not event.echo):  # a sweep and the prayers' hold skip as a tour does (v0.11.1, spec §2)
			if is_inside_tree():
				get_viewport().set_input_as_handled()
			skip_intro()
		return
	if _hud.bar != null and bar_input(event):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var i := SLOT_KEYS.find(event.physical_keycode)
		if i >= 0 and i < _rules.loadout.size():
			_pick(i)
		elif event.physical_keycode == KEY_R:
			if not restart_locked:  # Endless Night: no restart (god P1, Ruling P9)
				start(PackedStringArray(), Time.get_ticks_usec())
		elif ascends(event):
			ascend()
		elif toggles_details(event):
			get_viewport().set_input_as_handled()
			_hud.toggle_details()
		elif event.physical_keycode == KEY_ESCAPE:
			# Esc first calls off a held press, then unfocuses the power. With nothing focused it is the
			# pause menu's -- or, for a mission running on its own with no Game around it, still the way out.
			if _aim.cancel():
				UiSound.play(&"ui_back")  # a held press was called off
			elif _aim.slot >= 0 and remembrance == "":  # the memory's one slot stays focused: Esc opens its pause at once
				_aim.unfocus()
				UiSound.play(&"ui_back")
			elif autostart:
				_quit()
			else:
				# Handled here, so the same Esc cannot reach the pause menu it is about to open and close it again.
				get_viewport().set_input_as_handled()
				pause_pressed.emit()
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		_pan(-event.relative / _bf.camera.zoom.x)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		# While a Decree circle is aimed the wheel sizes it (Targeting.wheel_area()), and the camera stays.
		if _aim.wheel_area(event.button_index == MOUSE_BUTTON_WHEEL_UP):
			return
		wheel_zoom(event.button_index == MOUSE_BUTTON_WHEEL_UP)
		if is_instance_valid(_zoom_readout):
			_zoom_readout.show_zoom(_bf.camera.logical_zoom())
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		# Right-click first calls off a held press (note 10), and otherwise lets go of the focused power (note 7).
		# Only a focused power can hold a press, so there was something to let go of exactly when one was focused.
		var focused := _aim.slot >= 0
		if _aim.alt_click():
			# A power whose second place has a shape (Sacred Sanctuary): the right button steps it.
			UiSound.play(&"ui_mode")
			return
		if not _aim.cancel():
			_aim.unfocus()
		if focused:
			UiSound.play(&"ui_back")
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			# The ASCEND plate (v0.11 M1, spec §6) and a waiting wish's tag (§5.2) answer a click before anything is cast.
			if _hud.ascend_shown() and _hud.ascend_rect().has_point(event.position):
				ascend()
				return
			if _hud.info_button_rect().has_point(event.position):
				if info_open():  # (opening plays its own click, and only when it opens)
					_info.close()
				else:
					open_info()
				return
			var wish := _hud.wish_at(event.position)
			if wish >= 0 and _descent != null and _descent.engage(wish):
				UiSound.play(&"ui_click")
				return
			# A click on a HUD slot focuses that power instead of casting into the town under it.
			var on_slot := _hud.slot_at(event.position)
			if on_slot >= 0 and on_slot < _rules.loadout.size():
				_pick(on_slot)
				return
			_pressing = true
			_aim.press(_bf.mouse_ground())
		elif _pressing:
			_pressing = false
			_aim.release(_bf.mouse_ground())


const BELIEVER_KEY := KEY_B


## Whether `event` is B pressed: the believer view's key.
static func toggles_believers(event: InputEvent) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == BELIEVER_KEY \
			and not event.alt_pressed and not event.ctrl_pressed and not event.meta_pressed


## Turns the believer view on or off: gold marks over believers and a count in the aim.
func set_believer_view(on: bool) -> void:
	believer_view = on
	if is_instance_valid(_hud):
		_hud.believer_view = on
		_hud.queue_redraw()
	if is_instance_valid(_aim):
		_aim.believer_view = on
		_aim.queue_redraw()


## Whether `event` is a Ctrl key pressed alone: it shows or hides the ability bar of a Might night.
static func toggles_bar(event: InputEvent) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_CTRL \
		and not (event.alt_pressed or event.meta_pressed or event.shift_pressed)


## Whether `event` is a key of the ability bar (a number key, Ctrl, Z or X) on a night that has one.
func wakes_bar(event: InputEvent) -> bool:
	if _hud == null or _hud.bar == null or not event is InputEventKey:
		return false
	return event.physical_keycode in BAR_KEYS or event.physical_keycode in [KEY_Z, KEY_X] or toggles_bar(event)


## A Might night's bar takes its keys and clicks before the slot row's: 1..9 and 0 arm a tile of the page shown (a key past the page's
## last arms nothing), Ctrl shows or hides the bar, Z and X turn the page, a click on the strip opens the bar and a click on a tab turns
## to it, any other click inside the open bar is swallowed. True when the event was the bar's. A click on a tile is left to the slot branch (HUD.slot_at answers for the bar).
func bar_input(event: InputEvent) -> bool:
	var bar := _hud.bar
	if event is InputEventKey and event.pressed and not event.echo:
		var digit := BAR_KEYS.find(event.physical_keycode)
		if digit >= 0:
			var slot := bar.slot_for_digit(digit)
			if slot >= 0 and slot < _rules.loadout.size():
				_pick(slot)
			return true
		if toggles_bar(event):
			bar.toggle()
			UiSound.play(&"ui_click")
			return true
		if event.physical_keycode in [KEY_Z, KEY_X]:
			bar.turn(-1 if event.physical_keycode == KEY_Z else 1)
			UiSound.play(&"ui_mode")
			return true
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var hit := _hud.bar_hit(event.position)
		if hit == "strip":
			bar.toggle()
			UiSound.play(&"ui_click")
			return true
		if hit.begins_with("tab:"):
			bar.turn(int(hit.substr(4)) - bar.page)
			UiSound.play(&"ui_mode")
			return true
		if hit == "" and bar.open and not bar.pages().is_empty() and _hud.slots_rect().has_point(event.position):
			return true  # the open bar's gauge, tabs line or name line: the click is the bar's, never a cast into the town under it
	return false


## Whether `event` is H pressed: the legend's key (spec §4, Decision 1).
static func toggles_legend(event: InputEvent) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_H


## Whether the legend of marks is up.
func legend_open() -> bool:
	return is_instance_valid(_legend) and _legend.page > 0


## Open the legend on page 1 and let the night wait (v0.11.1 spec §4): frozen as the pause menu freezes it, a held press called
## off so its release after the panel cannot cast. Nothing in the ending, nor before the mission has started.
func open_legend() -> void:
	if not started() or _ending or legend_open():
		return
	if info_open():
		_info.close()  # the legend and the info panel never stand together
	_pressing = false
	_aim.cancel()
	_legend = LegendPanel.new().setup(_hud.legend_tags(), _rules.loadout)
	_legend.name = "Legend"
	_bf.hud_layer.add_child(_legend)
	_legend.closed.connect(_on_legend_closed)
	_legend.info_asked.connect(open_info)
	_legend.open_next()
	set_frozen(true)


func _on_legend_closed() -> void:
	if not _tip_explain_up():
		set_frozen(false)  # an explain card still up keeps the night frozen (its close lets go: tip_freeze())
	if is_instance_valid(_legend):
		_legend.queue_free()
	_legend = null


## A new mission or act starts with the legend shut (and the night let go).
func _close_legend() -> void:
	if is_instance_valid(_legend):
		_legend.close()
	_legend = null


## Whether `event` is I pressed: the mission info panel's key (H stays the legend's).
static func toggles_info(event: InputEvent) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_I \
		and not event.alt_pressed and not event.ctrl_pressed and not event.meta_pressed


## Whether the mission info panel is up.
func info_open() -> bool:
	return is_instance_valid(_info) and _info.is_open()


## Open the info panel and let the night wait (Mission Info Panel): frozen as the legend freezes it, a held press called off. `from_pause`:
## the pause menu froze the night and takes it back on close. Nothing before the mission has started, during the intro or in the ending.
## Returns the panel, null when it did not open.
func open_info(from_pause := false) -> InfoPanel:
	if not started() or _ending or in_intro():
		return null
	if info_open():
		return _info
	if legend_open():
		_legend.close()  # the legend and the info panel never stand together
	_pressing = false
	_aim.cancel()
	_info_from_pause = from_pause
	_info = InfoPanel.new().setup(MissionInfo.panel_for(_rules), _rules, from_pause)
	_info.name = "InfoPanel"
	_info.hud = _hud
	_info.world = _bf.get_viewport()
	_info.look = _town.look if _town != null else -1
	_bf.hud_layer.add_child(_info)
	_info.closed.connect(_on_info_closed)
	_info.legend_asked.connect(open_legend)
	_info.replay_asked.connect(_on_replay_asked)
	UiSound.play(&"ui_click")
	set_frozen(true)
	return _info


## Mission Info's "Replay tips": the panel closes (the night goes on as it does after I) and this night's cards queue again.
func _on_replay_asked() -> void:
	if is_instance_valid(_info):
		_info.close()
	Tips.replay(&"cube" if _director is CubeDirector else &"mission")


func _on_info_closed() -> void:
	if not _info_from_pause and not _tip_explain_up():
		set_frozen(false)
	if is_instance_valid(_info):
		_info.queue_free()
	_info = null


## A new mission or act starts with the info panel shut (and the night let go).
func _close_info() -> void:
	if is_instance_valid(_info):
		_info.close()
	_info = null


## Focus a slot by its key or its card. The focused one's own again lets it go (Targeting.pick), and that is the
## player letting go, so it sounds as Esc and a right-click do. A cast lets go too, but quietly: the power is heard.
## Focus slot `i` and keep it so (unlike the slot key, which lets go of a slot already focused). Remembrance's one slot lives on it.
func focus_slot(i: int) -> void:
	if is_instance_valid(_aim) and _aim.slot != i:
		_aim.pick(i)


func _pick(i: int) -> void:
	if i == _aim.slot:
		UiSound.play(&"ui_back")
	_aim.pick(i)


## The music's mood: the director's when it names one, else the first trait's that does.
func _mood() -> StringName:
	var mood: StringName = _rules.director.music_mood() if _rules.director != null else &""
	if mood == &"" and _descent != null:
		for tr in _descent.traits:
			mood = tr.music_mood()
			if mood != &"":
				break
	return mood


func _process(delta: float) -> void:
	if not started():
		return
	if not _ending:
		_music_in -= delta
		if _music_in <= 0.0:
			_music_in = 0.5
			# Music by situation: the city's fall, the alarm and the panic heat the music; the director names its mood.
			var stage: int = _crowd.alarms.stage if _crowd != null else 0
			var panic := _crowd.panic_level() if _crowd != null else 0.0
			_music_heat = Music.cool(_music_heat, Music.heat(1.0 - _rules.stability.total(), stage, panic), 0.5)
			if _rules.director != null:
				_music_heat = maxf(_music_heat, _rules.director.music_heat())  # the director's own tier (the Crusade's waves)
			Music.set_intensity(_music_heat)
			Music.set_mood(_mood())
	_sync_intro_hud()
	# A limit raised in the pause Options: a camera further out than it now allows steps back in on resume.
	if _intro_left <= 0.0 and not _ending and _bf.camera.logical_zoom() < zoom_min() - 0.0005 and not _bench_zoomed:
		_bf.camera.zoom_to(zoom_min())
		_bf.sim_zoom = _bf.camera.logical_zoom() * SIM_PLAY_ZOOM / PLAY_ZOOM
		_pan(Vector2.ZERO)
	if _intro_left > 0.0:
		var step := _intro_step(delta)
		_intro_left = maxf(0.0, _intro_left - step)
		if _tour != null:
			_tour.step(step)
			_bf.camera.position = Iso.ground_to_screen(_tour.camera()).round()
			_bf.camera.zoom_to(lerpf(INTRO_FROM_ZOOM, _play_zoom(), _tour.zoom_k()))
			_bf.sim_zoom = lerpf(SIM_INTRO_ZOOM, SIM_PLAY_ZOOM, _tour.zoom_k())
			# One thing at a time (v0.11.1): a banner up means no caption (it is the HUD's one message).
			_hud.set_caption("" if _hud.banner_up() else _tour.caption())
			if _tour.done():
				_say_opening(step)
				if _speech_focus != Vector2.INF and _speech_cam != Vector2.INF:
					_speech_cam = _speech_cam.lerp(_speech_focus, 1.0 - exp(-step * 3.0))  # the camera glides to whoever speaks
					_bf.camera.position = Iso.ground_to_screen(_speech_cam).round()
		else:
			var k := clampf(1.0 - maxf(_intro_left - _prayers_hold, 0.0) / INTRO_SECONDS, 0.0, 1.0)
			var smooth := k * k * (3.0 - 2.0 * k)  # not "ease": that is a global function, and shadowing it warns
			var play: MissionDef = _act if _act != null else _def
			_bf.camera.position = Iso.ground_to_screen(play.intro_from.lerp(play.camera(), smooth)).round()
			_bf.camera.zoom_to(lerpf(INTRO_FROM_ZOOM, _play_zoom(), smooth))
			_bf.sim_zoom = lerpf(SIM_INTRO_ZOOM, SIM_PLAY_ZOOM, smooth)
		if _intro_left <= 0.0:
			_land()
		return  # the camera is the intro's until it lands: no panning, no aiming
	var pan := Battlefield.key_pan_dir()
	if pan != Vector2.ZERO and not (_ending and _ends_quietly(_rules)):  # (that view is the ending's)
		# Pan in real time regardless of hit-stop, faster when zoomed out.
		var real_delta := delta / maxf(Engine.time_scale, 0.001)
		_pan(pan.normalized() * PAN_SPEED * real_delta / _bf.camera.zoom.x)
	if not _scripted:
		_aim.hover(_bf.mouse_ground())
	var held := _director as TutorialNightDirector
	if held != null and held.guided and not held.night_released and Tips.seen(TipBook.RELEASE_ON):
		held.release()  # the stop's card was already seen: nothing is left to show that would end the hold (never held for good)
	if _mission_tips != null:
		if Tips.on():
			_mission_tips.step()  # (each event reaches Tips.event() on its own edge)
		else:
			_mission_tips = null  # tips turned off: the poller goes
			tips_off()  # (Tips told the host already; a settings change that did not reaches it here)


func _on_view_resized() -> void:
	if _bf != null and _intro_left <= 0.0:
		_pan(Vector2.ZERO)


## The furthest zoom out the player allows (Options, Settings.zoom_out), read live; Settings.ZOOM_OUT_DEFAULT (0.5) by default and in headless runs.
static func zoom_min() -> float:
	return clampf(Settings.live_zoom_out, Settings.ZOOM_OUT_FAR, ZOOM_MIN)


func _pan(by: Vector2) -> void:
	_bf.camera.position = clamp_view(_bf.camera.position + by, _bf.camera.zoom.x, get_viewport().get_visible_rect().size)


## One wheel step in (`zoom_in`) or out, about the screen's centre (2026-11-17): the camera is the centre and zooms about it, and the
## centre the player chose is kept (`_wheel_goal`). Zoomed out at an edge the view would reach past the drawn ground, so clamp_view()
## steps the camera onto it; zooming back in it returns toward the kept centre, so a step out and a step in end where they began.
## Any other move of the camera (a pan, the landing, a resize) makes where it then is the kept centre.
func wheel_zoom(zoom_in: bool) -> void:
	if _bf.camera.position != _wheel_at:
		_wheel_goal = _bf.camera.position
	var z := _bf.camera.logical_zoom() * (1.1 if zoom_in else 1.0 / 1.1)
	_bf.camera.zoom_to(clampf(z, zoom_min(), ZOOM_MAX))
	_bf.sim_zoom = _bf.camera.logical_zoom() * SIM_PLAY_ZOOM / PLAY_ZOOM
	_bf.camera.position = clamp_view(_wheel_goal, _bf.camera.zoom.x, get_viewport().get_visible_rect().size)
	_wheel_at = _bf.camera.position


## The descend transition's dive (DescendTransition.dive(), driven by Game): the camera at logical `zoom`, over the point the intro sweep starts
## from (the night's intro_from), kept on the drawn ground by clamp_view(). Render-only: it moves and zooms the camera and nothing else; the
## simulation's view stays the intro's (sim_zoom is not touched), and the mission is frozen while it runs. At INTRO_FROM_ZOOM and above it
## puts the camera exactly where _begin_intro() did (eased onto it over the last 0.1 of zoom), so the intro plays on unchanged. Nothing before start().
func dive_camera(zoom: float) -> void:
	if not started() or _bf == null or not is_instance_valid(_bf):
		return
	var play: MissionDef = _act if _act != null else _def
	var at := Iso.ground_to_screen(play.intro_from).round()
	_bf.camera.zoom_to(zoom)
	var kept := clamp_view(at, _bf.camera.zoom.x, get_viewport().get_visible_rect().size)
	# Over the last tenth of zoom before the intro's own, the kept spot eases onto the intro's (no jump where the intro takes over).
	_bf.camera.position = kept.lerp(at, clampf(inverse_lerp(INTRO_FROM_ZOOM - 0.1, INTRO_FROM_ZOOM, zoom), 0.0, 1.0)).round()


## Where the camera may rest at `zoom` with a view `view` px across (polish 3): inside pan_limits(), and close enough to
## the middle that the view stays on the drawn ground (TownFloor.keep_in_view(): the map and its border band), so the
## clear colour never shows at any zoom a player has.
static func clamp_view(pos: Vector2, zoom: float, view: Vector2) -> Vector2:
	var limits := pan_limits()
	return TownFloor.keep_in_view(pos.clamp(limits.position, limits.end), zoom, view)


## Where the camera may pan (screen px): PAN_MIN to PAN_MAX for Aldermere's 60-unit map, grown in proportion for a larger
## city (the capital's 80: Task 15), so its far districts can be reached.
static func pan_limits() -> Rect2:
	var k := City.current().map().size.x / PAN_MAP_WIDTH
	return Rect2(PAN_MIN * k, (PAN_MAX - PAN_MIN) * k)


## A fixed mission: four casts on a timetable, screenshots at the interesting moments, and one result line. The
## Warning's (v0.08) casts nothing: see WARNING_SHOTS.
func _mission_test() -> void:
	var judgement := _def.id == MissionBook.LAST_JUDGEMENT
	var prefix := "mission" if judgement else _def.id
	if judgement:
		# Aim the Nova at the Citadel and cast nothing: the first screenshot is the aim preview on a whole town.
		_aim.pick(3)
		_aim.hover(City.current().citadel_origin())
	var casts := TEST_CASTS.duplicate() if judgement else []
	var shots := TEST_SHOTS.duplicate() if judgement else WARNING_SHOTS.duplicate()
	var looks := [] if judgement else WARNING_LOOK_AWAY.duplicate()
	var framed := _bf.camera.position
	var end := TEST_END if judgement else WARNING_TEST_END
	# Banners are the one thing a fixed timetable cannot catch: they fire when the town happens to break. The
	# run takes its own shot a moment after each of the first few, so the layout is actually seen.
	var banner_shots: Array[String] = []
	_rules.banner.connect(func(text: String) -> void:
		if banner_shots.size() < BANNER_SHOTS:
			banner_shots.append(text)
	)
	var banners_taken := 0
	var t := 0.0
	while t < end:
		await get_tree().process_frame
		t += get_process_delta_time()
		if not looks.is_empty() and t >= float(looks[0]):
			looks.pop_front()
			_bf.camera.position = framed if looks.is_empty() else Iso.ground_to_screen(WARNING_LOOK_AT).round()
		while not casts.is_empty() and t >= float(casts[0][0]):
			var c: Array = casts.pop_front()
			var slot := int(c[1])
			var extra := {}
			if (c[3] as Vector2) != Vector2.ZERO:
				extra["dir"] = (c[3] as Vector2).normalized()
			# Aim first, so the captured frames show the preview and the picked slot the way a player would see
			# them. Nothing moves the mouse in a scripted run, and the cursor's own ground position is off-map.
			_aim.pick(slot)
			var ground: Vector2 = City.current().citadel_origin() if c[2] == Vector2.INF else c[2]
			_aim.hover(ground)
			_rules.cast(slot, ground, extra)
		while not shots.is_empty() and t >= float(shots[0]):
			var at: float = shots.pop_front()
			await _bf.save_capture("%s_%04d.png" % [prefix, roundi(at * 100.0)])
		while banners_taken < banner_shots.size():
			banners_taken += 1
			await _bf.save_capture("%s_banner_%d.png" % [prefix, banners_taken])
			print("banner ", banners_taken, ": ", banner_shots[banners_taken - 1])
	print("MISSION test buildings=%d citizens=%d escaped=%d alarm=%d stability=%d%% citadel=%d%%" % [
		_rules.buildings_down, _crowd.alive_citizens(), _crowd.escaped_count, roundi(_crowd.alarm),
		roundi(_rules.stability.total() * 100.0), roundi((_town.citadel.fraction() if is_instance_valid(_town.citadel) else 0.0) * 100.0)])
	await _quit()


## The camera's canvas transform of this mission's world (ground-side screen points to world-viewport px, which are root px when hosted).
func world_xf() -> Transform2D:
	return WorldView.world_xf(_bf.get_viewport())


## Whether start() has run. Between add_child() and the end of the shader prewarm there is a battlefield but
## no town, rules or aim yet, and nothing in the mission may touch them.
func started() -> bool:
	return is_instance_valid(_rules)


## Whether a power is focused (the aim holds a slot): the next world click is its cast, never a layer's own (the Cube's Believer Gate).
func aim_focused() -> bool:
	return is_instance_valid(_aim) and _aim.slot >= 0


## Whether the drawn HUD owns the screen point `p`: a power slot, the open bar, a wish tag, the slot row's strip or the Info button. The HUD
## is mouse-transparent, so the viewport's hovered control never sees these; a world layer asks here before it takes a click.
func hud_owns(p: Vector2) -> bool:
	if not is_instance_valid(_hud):
		return false
	return _hud.slot_at(p) >= 0 or _hud.bar_hit(p) != "" or _hud.wish_at(p) >= 0 or _hud.slots_rect().has_point(p) or _hud.info_button_rect().has_point(p)


## Battlefield.quit() stops its own Sfx pool and waits out the audio thread before it exits; the crowd's panic
## bed is not in that pool, so it is silenced first, or a bed still playing at that moment leaks its playback.
func _quit() -> void:
	if is_instance_valid(_crowd):
		_crowd.stop_bed()
	await _bf.quit()


## The pause menu is up (Game): the HUD hides the map's tags and Cael's plate, so none of their words shows beside the menu's buttons.
func set_pause_hidden(on: bool) -> void:
	_pause_hidden = on
	if is_instance_valid(_hud):
		_hud.set_pause_hidden(on)
	if is_instance_valid(_talk_layer):
		_talk_layer.visible = not on  # its own switch: a frozen layer would leave its last picture standing


## Stop the world without stopping the menu over it. The whole mission lives under this node, so pausing the
## subtree freezes the town, the crowd, the effects and the clock together.
func set_frozen(frozen: bool) -> void:
	process_mode = Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT
	# Hosted, the HUD, the zoom readout, the overlays and the FPS meter live in the view's ui and not under this node: they freeze with it
	# (the legend is PROCESS_MODE_ALWAYS and the pause menu is Game's, so both keep running).
	if _bf != null and is_instance_valid(_bf) and _bf.ui_parent() != _bf:
		_bf.ui_parent().process_mode = Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT
	if frozen and _bf != null and is_instance_valid(_bf):
		_redraw_ui(_bf.ui_parent() if _bf.ui_parent() != _bf else _bf.hud_layer)  # unhosted, the HUD's layer is all of the ui there is
	if is_instance_valid(_crowd):
		_crowd.pause_bed(frozen)


## A frozen HUD redraws only from its own process, which the freeze stops: a card that opens in the frame the intro lands (or between two chained
## cards) would freeze the intro's last picture. queue_redraw works on a disabled node, so every CanvasItem the freeze disables draws the current state once.
static func _redraw_ui(node: Node) -> void:
	if node == null:
		return
	var item := node as CanvasItem
	if item != null:
		item.queue_redraw()
	for child in node.get_children():
		_redraw_ui(child)


## The War Field's night: the layout drawn from the night's seed and the besieged town's name set, on the city the mission just made current
## (City.use returns early for the same id, so a second crusade night would otherwise replay the first's field). A no-op on any other city.
static func draw_war_field(seed_value: int, def: MissionDef) -> void:
	var fc := City.current() as WarFieldCity
	if fc == null:
		return
	fc.draw(seed_value)
	var town_id: String = def.muster.town if def != null and def.muster != null and def.muster.town != "" else CrusadeDirector.DEV_TOWN
	fc.town_name = Conquest.town_name(town_id)


## Leaving the night by quitting to the menu frees the mission without a new start: the battle's god colour goes with it.
func _exit_tree() -> void:
	Tips.screen_gone(self)
	_drop_talk()
	if _director is CrusadeDirector:
		WarPalette.reset()


# --- The tutorial's host contract (Tips, spec §5, §6): what a card points at, when an action card's condition is met, what holds a card back. ---

## How far the camera must move (ground units) before a "move the camera" card counts it.
const CAM_PAN := 3.0
## Half the side (ground units) of the square round the out-of-walls spot Passage's m_cast card points at.
const OUT_HALF := Vector2(2.0, 2.0)


## Whether this night gets tutorial cards: a god's Endless night, never the Crusade War (F19; the DEV board, the Sandbox and the test Board
## are no god night and so get none).
static func tips_wanted(is_god_night: bool, id: String) -> bool:
	return is_god_night and not CrusadeBook.is_crusade(id)


## The intro is over: the night is a host for its screen's cards (the Cube's own while its rite runs) and the first ones are raised.
func _tips_ready() -> void:
	if not tips_wanted(god_night, mission_id):
		return
	if not Tips.on():
		tips_off()  # tips went off during the intro, before this host was told: a guided night is released (Review Focus 3)
	Tips.screen_ready(self, &"cube" if _director is CubeDirector else &"mission")
	Tips.event(&"intro_done")
	if _mission_tips == null and Tips.on():
		_mission_tips = MissionTips.new().setup(self)


func tip_canvas() -> CanvasItem:
	return _hud if is_instance_valid(_hud) else null


## The card up is an explain card: it holds the night frozen until it closes.
func _tip_explain_up() -> bool:
	var id := Tips.current()
	return id != &"" and TipBook.card(id).get("kind", &"") == &"explain"


## The slot holding power `key` in this night's loadout, -1 for none.
func _slot_of(key: String) -> int:
	if not started():
		return -1
	for i in _rules.loadout.size():
		if _rules.key(i) == key:
			return i
	return -1


## The slot the HUD shows picked: the aim's, -1 for none.
func _picked_slot() -> int:
	return _aim.slot if is_instance_valid(_aim) else -1


## The god's own watchman as the card means him: star 0's while he holds his post, else the live carrier of the warning on its way. A Variant: either
## may be freed or null between frames (Rect2() from Hud.mark_rect()).
func _tip_watchman() -> Variant:
	if not (_director is StarfallDirector):
		return null
	var sd := _director as StarfallDirector
	if sd.at_post(0):
		return sd.watchman(0)
	var running := sd.running()
	return running.messenger if running != null else null


## The rect a card's target names, in the HUD's canvas (tip_canvas()); Rect2() = not on screen now. Each target is spelled out (F11).
func tip_rect(target: StringName) -> Rect2:
	if not is_instance_valid(_hud) or not started():
		return Rect2()
	var view := _hud.view_size()
	var bar := _hud.bar
	var want := String(target)
	match target:
		&"objectives":
			return _hud.objective_rect()
		&"task":
			return _hud.task_rect()
		&"clock":
			return _hud.clock_rect(view.x)
		&"suspicion":
			return _hud.suspicion_plate()
		&"traits":
			return _hud.traits_plate_rect()
		&"banner":
			return _hud.banner_rect(view.x)
		&"wishes", &"struck_wish":
			return _hud.wishes_rect()
		&"ascend":
			return _hud.ascend_rect() if _hud.ascend_shown() else Rect2()
		&"rule_plate":
			return _hud.status_rect()
		&"bar":
			return bar.rect(view) if bar != null else _hud.slots_rect()
		&"first_tile":
			if bar == null:
				return _hud.slot_rect(0)
			return bar.tile_rect(0, view) if bar.open else bar.rect(view)
		&"cast_tile":
			var slot := _picked_slot() if _picked_slot() >= 0 else _tip_cast
			if slot < 0:
				return Rect2()
			return bar.armed_rect(slot, view) if bar != null else _hud.slot_rect(slot)
		&"gaze":
			return _hud.gaze_rect()
		&"nearest_tag":
			return _hud.nearest_tag_rect()
		&"keeper":
			return _hud.mark_rect(_crowd.bell.keeper if is_instance_valid(_crowd) and _crowd.bell != null else null)
		&"watchman":
			return _hud.mark_rect(_tip_watchman())
		&"watchman_out":  # Passage's: the watchman and the ground outside his gate (the card says: click him, then ground outside the walls)
			var mark := _hud.mark_rect(_tip_watchman())
			var td := _director as TutorialNightDirector
			if td == null:
				return mark
			var spot := td.out_spot()
			if spot == Vector2.INF:
				return mark
			var out := _hud.world_rect(Rect2(spot - OUT_HALF, OUT_HALF * 2.0))
			if not mark.has_area():
				return out
			return mark.merge(out) if out.has_area() else mark
		&"maze", &"gate_spot", &"tree":
			return _tip_cube_rect(target)
	if want.begins_with("tile:"):
		var slot := _slot_of(want.substr(5))
		if slot < 0:
			return Rect2()
		if bar == null:
			return _hud.slot_rect(slot)
		return bar.tile_rect(bar.digit_of(slot), view) if bar.open and bar.page_of(slot) == bar.page else bar.rect(view)
	return Rect2()


## The Cube's targets: the maze's ground, the first gate stone still free, the sacred tree's court.
func _tip_cube_rect(target: StringName) -> Rect2:
	var d := _director as CubeDirector
	if d == null or d.maze == null:
		return Rect2()
	match target:
		&"maze":
			var half := d.chamber.cells * d.chamber.pitch * 0.5
			return _hud.world_rect(Rect2(Vector2(-half, -half), Vector2(half, half) * 2.0))
		&"gate_spot":
			for i in d.raised.size():
				if not d.raised[i]:
					return _hud.world_rect((d.maze.slots()[i].rect as Rect2).grow(1.0))
			return Rect2()
		&"tree":
			return _hud.world_rect(Rect2(d.maze.tree_at() - Vector2(2.0, 2.0), Vector2(4.0, 4.0)))
	return Rect2()


## What the card showed against: the camera, the zoom, the free stones.
func tip_shown(id: StringName) -> void:
	if id == TipBook.RELEASE_ON and _director is TutorialNightDirector:
		(_director as TutorialNightDirector).release()  # the card that teaches the stop is up: the guided night's hold ends (TUT-8)
	if _bf != null and is_instance_valid(_bf) and _bf.camera != null:
		_tip_cam = Iso.screen_to_ground(_bf.camera.position)
		_tip_zoom = _bf.camera.logical_zoom()
	var d := _director as CubeDirector
	_tip_stones = d.stones_free() if d != null and d.chamber != null else 0


## The guided first night's cards, in order (TipBook.GUIDED), empty on any other night. m_wishes goes when the night shows no wishes plate (decided
## once, as the intro ends, so the order never changes under a card).
func tip_sequence() -> Array[StringName]:
	var out: Array[StringName] = []
	var d := _director as TutorialNightDirector
	if d == null or not d.guided:
		return out
	if _tip_wishes < 0 and started() and not in_intro() and is_instance_valid(_hud):
		_tip_wishes = 1 if _hud.wishes_rect().has_area() else 0
	for id: StringName in TipBook.GUIDED:
		if id == &"m_wishes" and _tip_wishes == 0:
			continue
		out.append(id)
	return out


## Tips went off (Esc then Yes, or Options): a guided night is released at once and plays as a normal one-watchman Warning (Review Focus 3).
## The freeze of an explain card was undone by Tips (tip_freeze) before this is called.
func tips_off() -> void:
	var d := _director as TutorialNightDirector
	if d != null:
		d.guided = false
		d.release()


## Whether an action card's condition is met.
func tip_done(cond: StringName) -> bool:
	if not started():
		return false
	var want := String(cond)
	match cond:
		&"camera_moved":
			return _bf != null and _bf.camera != null and Iso.screen_to_ground(_bf.camera.position).distance_to(_tip_cam) >= CAM_PAN
		&"watchman_seen":
			if _bf == null or _bf.camera == null or absf(_bf.camera.logical_zoom() - _tip_zoom) < 0.001:
				return false
			var seen := _hud.mark_rect(_tip_watchman()) if _director is StarfallDirector else _hud.nearest_tag_rect()
			return seen.has_area()  # both rects are cut to the view: an area is on screen
		&"bar_open":
			return _hud.bar == null or _hud.bar.open  # a night with no gauge has no bar to open
		&"armed":
			return _picked_slot() >= 0
		&"main_done":
			return _rules.main_done
		&"gate_set":
			var d := _director as CubeDirector
			return d != null and d.chamber != null and d.stones_free() < _tip_stones
	if want.begins_with("armed:"):
		var slot := _slot_of(want.substr(6))
		return slot >= 0 and _picked_slot() == slot
	return false


## What holds a card back: the loss warning, the intro, Mission Info, the legend, the ending, a banner (and a hidden interface).
func tips_blocked() -> bool:
	if not started():
		return true
	if is_instance_valid(_alert) and _alert.card_shown():
		return true
	return in_intro() or info_open() or legend_open() or _ending or ui_hidden \
		or (is_instance_valid(_hud) and _hud.banner_up())


## Seconds left on the night's clock; INF with no clock (a free-play night) or before the rules exist.
func tip_clock() -> float:
	if not started() or _rules.free_play:
		return INF
	return _rules.time_left


## The god's type on a god night, "" off one.
func tip_god_type() -> String:
	if not god_night:
		return ""
	var play: MissionDef = _act if _act != null else _def
	return play.god_type if play != null else ""


## An explain card holds the night still while it is up; its close lets go -- but never past the pause menu, Mission Info or the legend (the
## _on_info_closed rule).
func tip_freeze(on: bool, paused: bool) -> void:
	if on:
		set_frozen(true)
	elif not paused and not info_open() and not legend_open():
		set_frozen(false)
