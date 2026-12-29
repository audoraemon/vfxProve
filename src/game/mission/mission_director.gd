class_name MissionDirector
extends RefCounted
## A mission's own actors and setup (v0.08): Rules steps it every frame of the mission, just before the objectives are
## checked, so it pauses and freezes with the mission. The Warning's runs the omen, the watchman and the relay
## (WarningDirector); Last Judgement's only points out the Citadel and the town's ways out (LastJudgementDirector).

var rules: Rules
var crowd: Crowd
var town: Town
## The battlefield's effect context, for the director's own effects (null in tests).
var ctx: FxContext
## The night this act belongs to (v0.09), or null for a single mission.
var night: NightState
## The act's timed events (v0.09), or null.
var timeline: EventTimeline
## Halcyon's Gaze (v0.10), for the campaign's Night 2 missions; null elsewhere.
var gaze: GazeMeter
## Halcyon's Faithful (v0.10), for the campaign's Night 2 missions: the people the director chose with _make_faithful().
var faithful: Array[Person] = []
## Reports of the god at work on their way to the Temple (v0.10: Mira's House, the Vigil Flame), and how many began.
var reports: Array[TempleReport] = []
var reports_started := 0
## How much slower the director's timeline runs (v0.11 M1, spec §7.2): MissionDef.stretch, set before setup(); 1 off the
## board.
var stretch := 1.0
## The god type of a night whose def names none (a --play night: the type picked on the command line); the crusade reads it for the god's colour.
var god_hint := ""
## People the night has set aside (v0.11 M1, spec §5): every wisher and wish target, and the runners of the stars already
## falling. A director that appoints someone mid-night skips them (StarfallDirector's later watchmen). Empty off the board.
var reserved: Array[Person] = []

## Buildings the night has set aside (v0.11 M2): every wish's target building (Wish.places()). A director choosing a building
## for its own use -- a granary, a debtor's house -- skips them (_house_near()). Empty off the board.
var reserved_places: Array[Structure] = []

## The town was evacuating at this director's last look (v0.11 M3 final review): see _evacuation_began().
var _saw_evacuation := false

## Minds a Faithful does not see from (v0.10): the god's own holds.
const BLIND := [Person.Mind.CONFUSED, Person.Mind.WHISPERED]

## The minds one of a director's own people is called back to his place from (v0.11 M4): back on his feet -- going about his day,
## recovering, looking on or regrouping. WarningDirector.RESUMABLE's four, named here so the base names no subclass.
const RECALL_MINDS := [Person.Mind.CALM, Person.Mind.RECOVER, Person.Mind.OBSERVE, Person.Mind.REGROUP]
## How many of the lay citizens nearest a post _lay_reaching() weighs (v0.11 M4, Market Panic's RELIEF_PICKS).
const REACH_PICKS := 12


func setup(r: Rules, c: Crowd, t: Town, x: FxContext, n: NightState = null) -> MissionDirector:
	rules = r
	crowd = c
	town = t
	ctx = x
	night = n
	if c != null:
		c.mission_holds.append(_holds_soldier)
		c.mission_points.append(route_points)
		c.mission_keeps.append(keeps_alive)
		c.mission_risen.append(spares_from_risen)
		c.mission_watch.append(watches)
		if is_instance_valid(c._env):
			c._env.structure_destroyed.connect(_on_held_fall)
	_begin()
	return self


## Virtual (Crusade War, CW-W8): whether a death of `kind` that a power (the god's own cast) would deal `p` is spared. Asked through Person.deathless by
## whoever the director registers it on. False by default.
func spares_from_god(_p: Person, _kind: StringName) -> bool:
	return false


## Virtual (Crusade War Task 8): a power is about to take effect (Rules.cast, after payment, before the effect is built): one number for the cast and every
## hit of it, so a director can count a cast once however many times it lands. Nothing by default.
func cast_begin(_key: String, _at: Vector2, _extra := {}) -> void:
	pass


## Virtual (Crusade War, CW20): whether Raise the Dead's risen pass `p` over when they pick prey (registered in Crowd.mission_risen,
## asked by the zombie's target pick). False by default: they hunt the nearest living, as in a town.
func spares_from_risen(_p: Person) -> bool:
	return false


## Virtual (Crusade War, CW13, CW21): why a cast of power `key` aimed at `at` is refused before anything is paid, as a reason code the HUD
## words through refused_words() ("" for none, the default): Sanctified Ground ("ground"), a ram too heavy to lift ("heavy"). Rules.cast() asks it.
func cast_refusal(_key: String, _at: Vector2, _extra := {}) -> String:
	return ""


## Virtual (Crusade War, CW21): a thing of this director's own that Ember can set alight within EmberFx.REACH of `at`, as the ground point it
## lands on (Vector2.INF for none, the default). Only reads. EmberFx asks it when no person is under the spark, before any building.
func ember_target(_at: Vector2) -> Vector2:
	return Vector2.INF


## Virtual (Crusade War 4): a wide wooden thing of this director's own that an Ember aimed AT it burns, whoever stands on it (the War Field's bridge deck), as the ground point it lands on
## (Vector2.INF for none, the default). Only reads. EmberFx asks it before it looks for a person; embered() answers the landing.
func ember_deck(_at: Vector2) -> Vector2:
	return Vector2.INF


## Virtual (Crusade War, CW21): Ember landed on this director's thing at `at` (ember_target()). True when it took.
func embered(_at: Vector2) -> bool:
	return false


## The Great Host's seams (Crusade War 4): a war director answers them; any other has no ranks, so nothing is there to wake, aim at or hurt.
func wake_rank(_sq: WarSquad, _i: int, _why: int) -> Person:
	return null


## A figure woken from the ranks (WarHost.wake) is dressed as a spawned one of his unit, and one who falls back in is struck from the director's books (they are keyed by the figure).
func dress_woken(_sq: WarSquad, _p: Person) -> void:
	pass


func forget_woken(_sq: WarSquad, _p: Person) -> void:
	pass


func rank_target(_side: int, _at: Vector2, _reach: float) -> Dictionary:
	return {}


func hurt_rank(_sq: WarSquad, _i: int, _amount: float, _kind: StringName) -> bool:
	return false


## Whether this director holds soldier `p` (registered in Crowd.mission_holds): reserved by it, or busy with its work. No guard job takes him.
func _holds_soldier(p: Person) -> bool:
	return reserved.has(p) or busy(p)


## Virtual (Mission Cards §6.4): whether this night can keep mission wish `def` true; false drops it as a failed bind() does (Descent._bind_mission).
## Every wish fits by default; the Lost Lamb's many faithful refuse the wishes worded for one acolyte.
func wish_fits(_def: WishDef) -> bool:
	return true


## Virtual: called once before the wishes are heard (Descent.reserve(), before wish_keepout()), with the night's crowd: a director whose places vary from
## night to night (NightVariety) draws them here, so the places the wishes keep off are the drawn ones. Its setup() still draws when this never ran.
func before_wishes(_c: Crowd) -> void:
	pass


## Virtual: the places the wishes may not pick a person from, each Vector3(x, y, radius) (the Warning's quiet posts). None by default.
func wish_keepout() -> Array[Vector3]:
	var out: Array[Vector3] = []
	return out


## Virtual: the mission's setup, once the town and its people exist.
func _begin() -> void:
	pass


## Virtual: one step of the mission.
func step(_delta: float) -> void:
	pass


## Mission Talk: puts the people the night is about, where they are and what is true of them into `_cast`. Read only.
func talk_cast(_cast: TalkCast) -> void:
	pass


## Mission Talk: the written scenes of this mission's people (rows as SceneText reads them); none by default.
func talk_rows() -> Array:
	return []


## `v` lives, is out of doors, has not left the town and is within the walls (`outside`: beyond them too): somebody who can be seen speaking.
func _talk_there(v: Variant, outside := false) -> bool:
	return _alive(v) and not (v as Person).inside and not is_leaving(v) and (outside or not Walls.outside((v as Person).ground_pos))


## Puts every one of `list` who is there into `role`.
func _talk_put(cast: TalkCast, role: StringName, list: Array, outside := false) -> void:
	for v: Variant in list:
		if _talk_there(v, outside):
			cast.put(role, v)


## What the HUD points out on the map (v0.10 M6, spec §2.2): MapTags, the most important first -- a label that would
## overlap one before it is left out. None by default. Only reads: it changes nothing and draws no random numbers.
func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	return out


## Virtual: the places the mission needs reachable (registered in Crowd.mission_points, so no street pile may seal them off): each
## tag's point, then the centre of every place it set aside.
func route_points() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for t in tags():
		out.append(t.at)
	for s in reserved_places:
		if is_instance_valid(s):
			out.append(s.footprint.get_center())
	return out


## Virtual (Shared Wish Pool spec 6.3): the points a wish that chooses its own house or quarter treats as "in the mission's way": the tags'
## points, then the centre of every place set aside. ONLY READS: no draw, no state, and the same list on every call.
func wish_focus() -> Array[Vector2]:
	return focus_clean(route_points())


## `points` without the ones another wish's place is centred on (reserved_places) and the ones standing on a building the night wants down: what every
## director's wish_focus() returns (its own overrides too), so a wish that keeps a house or a quarter whole never centres on what the night destroys
## or on what another wish took. Order kept; only reads.
func focus_clean(points: Array[Vector2]) -> Array[Vector2]:
	var skip: Array[Vector2] = []
	for s in reserved_places:
		if is_instance_valid(s):
			skip.append(s.footprint.get_center())
	var out: Array[Vector2] = []
	for p in points:
		if not skip.has(p) and not _on_target(p):
			out.append(p)
	return out


## Whether `p` is a point of a building the night wants down (wants_down(): the mission's own targets), so a wish that keeps a place whole
## never centres there. Only reads.
func _on_target(p: Vector2) -> bool:
	if town == null:
		return false
	for s: Structure in town._built:
		if is_instance_valid(s) and s.footprint.has_point(p) and wants_down(s):
			return true
	return false


## How far past a cast's reach a target may stand and still count as "reached" for a why-not banner (Mission clarity, spec 6.1).
const WHY_MARGIN := 1.0


## Virtual (Mission clarity, spec 6.1): the banner for a cast of `key` at `at` that reaches one of this director's targets in the
## current phase and will not count; "" when it counts, or reaches none of them. ONLY READS: no rng, no state, no signal, no timeline,
## no helper that refreshes a cache; it judges the state after the director's own cast handlers ran (the HUD asks after them).
## Rules for every override (pre-flight I6, M3):
##  - A cast is "" if ANY of MissionVerbs.verbs_of(key) could count in this phase (a key with several verbs is judged by all of them:
##    Smite kills within its KILL_R, so a bolt that kills a warden on guard never banners "stands fast"; see _may_kill()).
##  - A key with modes (The Bell Lies: Calm or Hold) is judged by the mode the cast took: _last_mode(); "" when unknown.
##  - "" when the director's own handler already bannered this cast (Informer's SEEN_BANNER, the Tax mob, Heretic's THEIR GUARD KEEPS IT).
##  - Gate on _cast_reaches() to the phase's targets first, so a cast far from every target says nothing.
func why_not(_key: String, _at: Vector2) -> String:
	return ""


## Virtual (Mission clarity, spec 6.1): every phase hint_phase() can return, "" for the mission's own. A subclass that adds phases
## returns its own and what its parent's hint_phase() it calls can return. The key-resolution test reads it (MissionSteps, MissionHints).
func hint_phases() -> PackedStringArray:
	return PackedStringArray([""])


## Whether a cast of `key` at `at` reaches a target standing at `g`: within the power's cast radius plus WHY_MARGIN (widened as the cast
## itself was: a Gathered Storm, _cast_grow()).
func _cast_reaches(key: String, at: Vector2, g: Vector2) -> bool:
	return at.distance_to(g) <= Crowd._cast_radius(key) * _cast_grow(key, at) + WHY_MARGIN


## Whether a cast of `key` at `at` kills what stands at `g` (pre-flight I6): a Kill power, and `g` within the kill radius of its level 1
## (the area's r, or its KILL_R stat) -- or, when the HUD asks about the cast just made, of the effect itself: its level's kill radius,
## times a Gathered Storm's growth (Smite level 5: a dragged bolt kills up to 2.5x as wide, and a kill it makes must never banner).
func _may_kill(key: String, at: Vector2, g: Vector2) -> bool:
	if not "kill" in MissionVerbs.verbs_of(key):
		return false
	var r := maxf(float(Targeting.area_at(key, 1).get("r", 0.0)), float(PowerBook.level_stat(key, 1, "KILL_R", 0.0)))
	var fx := _this_cast(key, at)
	if fx != null and "lv_kill_r" in fx:
		r = maxf(r, float(fx.get("lv_kill_r")))
	return at.distance_to(g) <= r * _cast_grow(key, at)


## The effect of the cast just made, if it is this one (`key` at `at`, the latest Rules cast); null for a cast only asked about. Only reads.
func _this_cast(key: String, at: Vector2) -> FxTimeline:
	if rules == null or rules._casts.is_empty():
		return null
	var last: Dictionary = rules._casts.back()
	if String(last.get("key", "")) != key or not (last.get("at", Vector2.INF) as Vector2).is_equal_approx(at):
		return null
	var fx: Variant = last.get("fx")
	return fx as FxTimeline if is_instance_valid(fx) else null


## How much wider than its level-1 area the cast just made struck (a Gathered Storm's `grow`); 1.0 for any other cast. Only reads.
func _cast_grow(key: String, at: Vector2) -> float:
	var fx := _this_cast(key, at)
	return maxf(1.0, float(fx.get("grow"))) if fx != null and "grow" in fx else 1.0


## The mode the latest cast took (The Bell Lies' "well" or "guard"), read from its effect; "" when there is none or it has no mode.
func _last_mode() -> String:
	var fx: Variant = rules.last_fx() if rules != null else null
	if fx == null or not "mode" in (fx as Object):
		return ""
	return String((fx as Object).get("mode"))


## The person a Mind Whisper just sent at `at` (pre-flight I7): the nearest WHISPERED within MindWhisperFx.PICK_R of it with the whole
## LINGER still to run. His goal (`_goal`) is where he was sent. Null for none. Only reads.
func _whispered_at(at: Vector2) -> Person:
	if crowd == null:
		return null
	var best: Person = null
	var best_d := MindWhisperFx.PICK_R
	for list: Array[Person] in [crowd.citizens, crowd.soldiers]:
		for p in list:
			if not is_instance_valid(p) or p.mind != Person.Mind.WHISPERED or p.whispered_left() < MindWhisperFx.LINGER - 0.01:
				continue
			var d := at.distance_to(p.ground_pos)
			if d <= best_d:
				best_d = d
				best = p
	return best


## Virtual (v0.10 M6, spec §3): the phase whose how-to-win line the HUD shows (MissionHints), "" for the mission's own.
func hint_phase() -> String:
	return ""


## Virtual (v0.11 M5, the final review): the HUD's words for a cast refused for `reason` from `slot`, in place of its own plain ones
## ("" keeps them): The Sermon's "THEY HEAR ONLY HIM". Rules.refused_who names the one a refused whisper was meant for.
func refused_words(_slot: int, _reason: String) -> String:
	return ""


## Virtual (Crusade War polish): the opening tour's pace as (move seconds, hold seconds) for a mission that wants a quicker pan; Vector2.ZERO keeps IntroTour's own.
func tour_pace() -> Vector2:
	return Vector2.ZERO


## Virtual (Crusade War polish): lines said on the banner after the tour while the clock still waits (a herald's proclamation); none by default. Mission calls
## opening_said(i) as line i goes up, for a sound or a cue.
func opening_lines() -> Array[String]:
	var out: Array[String] = []
	return out


func opening_said(_i: int) -> void:
	pass


## Virtual (Crusade War polish): the ground point the camera rests on while opening line `i` is up (Vector2.INF: where the tour left it).
func opening_focus(_i: int) -> Vector2:
	return Vector2.INF


## Virtual (Crusade War polish): any key press skips the opening (not only Space, Enter and a click).
func skip_on_any_key() -> bool:
	return false


## Virtual (Crusade War polish): real seconds the ending plays before the results, when longer than Mission.ENDING_SECONDS (0: the usual).
func ending_seconds() -> float:
	return 0.0


## Virtual (Crusade War climax): real seconds of slow motion before the ending runs at full speed; -1: the whole ending.
func ending_slow_seconds() -> float:
	return -1.0


## Virtual (Crusade War climax): real seconds after which any key or click ends the ending; -1: never.
func ending_skip_after() -> float:
	return -1.0


## Virtual (Crusade War climax): each frame of the ending, game seconds. Never called by a scripted run.
func ending_step(_delta: float) -> void:
	pass


## Virtual (the Cube, first review): the scene a won rite ends in, already playing, or null for the plain ending. Mission waits until its done() and
## hands it every press (its press()). `god_type` is the night's god, `lines` the win plate's.
func ending_scene(_bf: Battlefield, _god_type: String, _lines: PackedStringArray) -> Node:
	return null


## Virtual (Crusade War polish): the music's heat this situation asks for, 0..1; Mission takes the greater of it and the city's own.
func music_heat() -> float:
	return 0.0


## Virtual (Cube Awaken): true while the plan holds the night's time still (clock, cooldowns, Might and growth do not move; step() still runs).
func holds_time() -> bool:
	return false


## Virtual (Cube Awaken): false while no power may be cast (Rules.cast refuses with "plan"); refused_words() says why.
func casts_open() -> bool:
	return true


## Virtual (Cube Awaken): the id of the rite this night is, or "" (CubeDirector names its chamber).
func rite_id() -> String:
	return ""


## Virtual (Cube Awaken): the ground point the rite's light stands on, or Vector2.INF for none.
func rite_light() -> Vector2:
	return Vector2.INF


## Virtual (Cube Awaken): the length Thornwall grows at `at` along `dir` (a corridor may shorten it); `length` is the usual one.
func thorn_length(_at: Vector2, _dir: Vector2, length: float) -> float:
	return length


## Virtual (Cube higher Awakens): how long a power's seal across a road stands; `seconds` is the power's own time (the Cube may cut it).
func seal_life(seconds: float) -> float:
	return seconds


## Virtual (Cube higher Awakens): whether a power may clear a street through the town (WalkGrid.open_street(): Eminent Domain, Erasing Distance).
## False in the Cube, whose walls are plain blockers a street would cut through.
func opens_streets() -> bool:
	return true


## Virtual (v0.11 M4): the seconds a phase's line counts down, put in place of MissionHints.SECONDS (The Heretic Hunt's captain
## coming out); 0 by default, for the lines that count nothing.
func hint_seconds() -> float:
	return 0.0


## Virtual (task line): the seconds the HUD's task line counts down, as hint_seconds() does but also for the waits whose hint line has no `{n}`
## (a granary's grain, a target coming into use). Read only; 0 for none.
func step_seconds() -> float:
	return hint_seconds()


## Virtual (v0.10 M6, spec §5): the stops of the camera's tour before the clock starts, as [ground point, caption] pairs;
## none by default, and then the intro is the sweep. A stop with no one to show is left out.
func tour() -> Array:
	return []


## Virtual (Mission Info Panel): where an info card's picture looks, by the spot key its book entry names. The default knows only a point,
## "@x,y" (ground units); anything else is {}. Shape: {"at": Vector2, "people": Array[Person], "color": Color}. A spot answers only with what
## the map already shows; it never names a person the night has not revealed.
func info_spot(key: String) -> Dictionary:
	if key.begins_with("@"):
		var parts := key.substr(1).split(",")
		if parts.size() == 2 and parts[0].is_valid_float() and parts[1].is_valid_float():
			return {"at": Vector2(float(parts[0]), float(parts[1])), "people": [], "color": Color.WHITE}
	return {}


## Virtual (v0.11 M3 final review): how many of the night's warnings are stopped, and how many it has in all, for StarsObjective
## (the board Warning's stars, The Bell-Ringers' posts). None by default.
func stars_stopped() -> int:
	return 0


## Virtual (v0.11 M3 final review): see stars_stopped().
func stars_total() -> int:
	return 0


## Virtual (v0.11 M6, mission spec §6.5): the night's stages are done -- StagesObjective's win (The Heart of Faith: the flame out and its
## High Priest dead). False by default.
func stages_done() -> bool:
	return false


## Virtual (v0.11 M6): why the night is lost now, "" while it is not. RazeDirector, EscortDirector, HuntDirector, AssassinateDirector
## and their subclasses override it as before; named here so StagesObjective reads any director (plan decision 272).
func lost_reason() -> String:
	return ""


## Virtual (v0.11 M6): the HUD's line for the main objective in place of its own, "" for its own. Named here for StagesObjective, as
## lost_reason() is.
func hud_line() -> String:
	return ""


## Virtual (Cube Awaken R7): lines the HUD's objective panel shows after the objectives' rows, always (collapsed too). A line "NAME n%" is drawn
## as a bar. None by default, so no other mission's HUD changes.
func hud_rows() -> PackedStringArray:
	return PackedStringArray()


## Virtual (Crusade War): the tick or cross after a line of hud_rows() -- "ok" or "x" by line, as the objective panel's own rows carry one; a line
## absent from the answer has none. None by default.
func row_marks() -> Dictionary:
	return {}


## Virtual (Crusade War): the war bar the HUD draws at the top centre, as a dictionary (see CrusadeDirector.war_bar()); empty for every other mission,
## which then draws exactly what it always did.
func war_bar() -> Dictionary:
	return {}


## Virtual (god P3, MS §3.4, plan Task 3): rows the HUD's strip merges with the timeline's and the Lantern's, soonest first -- dictionaries of
## {"in": seconds still to come, "label": String} as LanternWatch.strip_rows() gives them (a row may carry its own "clock" text instead of a
## countdown). The rite directors count down a clergy march with one. None by default, so no other mission's strip changes.
func strip_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	return out


## Virtual (v0.11.1, spec §7.3): a thing of this director's own that Blight can ruin within BlightFx.REACH of `at` -- an unguarded
## standard, an unguarded mirror -- as the ground point Blight rots (Vector2.INF for none, the default). Only reads. BlightFx asks
## the director before it looks for a structure.
func blight_target(_at: Vector2) -> Vector2:
	return Vector2.INF


## Virtual (v0.11.1): whether Blight can ruin this director's thing at `at` (blight_target()) -- false for a guarded standard or
## mirror (spec §7.3, Decision 29: no route round the opposition). True by default.
func blight_takes(_at: Vector2) -> bool:
	return true


## Virtual (v0.11.1): Blight landed on this director's thing at `at` (blight_target()). True when it took. (Veil, spec 11.1: no alarm
## any more -- it added Crowd.BLIGHT_ALARM until the rework.) A guarded one (blight_takes() false) returns false -- only its banner
## (blight_words()) shows. Subclasses call `super(at)` and break their standard or cloud their mirror only if it returned true.
func blighted(at: Vector2) -> bool:
	return blight_takes(at)


## Virtual (Wish Rework, spec §5.2): the people this director appointed in its setup() (collectors, watchmen, the acolyte, candidates).
## A wish heard after the setup (a bind() fallback) never takes one for its wisher. Empty by default; a board director lists its own.
func appointed() -> Array[Person]:
	var out: Array[Person] = []
	return out


## Virtual (Veil, spec 5.2): `p` is a person this director is built around and the god must stop -- the tax collector, the warning's
## messenger, an inquisitor -- so Blight makes him ill for a while (Person.make_ill()) instead of sending him home. False by default.
func quarry(_p: Person) -> bool:
	return false


## Virtual (Veil, spec 5.9): `p` is a person this director must not lose -- the charge, the households, the believers -- so Evernight's
## automatic takes pass him over (Crowd.spared()). A separate question from quarry(). False by default.
func keeps_alive(_p: Person) -> bool:
	return false


## Virtual (Veil, the twists, VL3): `p` keeps watch for this director beside the soldiers -- its Faithful by default (registered in
## Crowd.mission_watch; Crowd.is_watch() asks).
func watches(p: Person) -> bool:
	return faithful.has(p)


## Virtual (v0.11.1): the banner for a Blight that landed on this director's thing at `at`, taken or not ("BLIGHT - THE STANDARD ROTS",
## "THEIR GUARD KEEPS IT"). "" says nothing; Mission.blight_banner() is for structures only and is not reached on this path.
func blight_words(_at: Vector2) -> String:
	return ""


## Virtual (v0.11.2, spec 4.2): the bell tolled and the Lantern turned (LanternWatch.on_toll(), after it has lit its beam and added a gaze
## night's GAZE_TOLL). A night's director that has something to do at the toll does it here (The Warning's messenger runs for the Temple).
## Nothing by default.
func on_toll() -> void:
	pass


## Virtual (v0.11.2, spec 4.6): `p` is one of this director's own heralds -- a warning's messenger who runs for the Temple after the toll --
## so the Lantern does not make a second Herald of him when he is the keeper who rang. False by default.
func claims_herald(_p: Person) -> bool:
	return false


## Virtual (v0.11.2, spec 4.5): `p` is one of this director's own actors on an errand the Lantern-Bearer must not take him from (Mira's
## Venn, the Sermon's preacher, a warden, a contact). A report's carrier and a Herald are found by the Lantern itself. False by default.
func busy(_p: Person) -> bool:
	return false


## Virtual (Decree, spec 5.4): `p` is held by this director's seizure now -- seized and held or marched by a guard. Bound in Law
## asks it to hold his partner where he stands. False by default.
func is_seized(_p: Variant) -> bool:
	return false


## Virtual (Death second review, R45): `s` is a building of this night whose fall the director reads as a loss, a lost star or a
## failed objective, so a power's side effects spare it (MissionKeeps.spared()). False by default.
func needs_standing(_s: Structure) -> bool:
	return false


## Virtual (R45 as amended): `s` is a building this night's goal wants destroyed (Raze's targets, the granaries, the shrines), so
## MissionKeeps.spared() never spares it, however hallowed or filtered. False by default.
func wants_down(_s: Structure) -> bool:
	return false


## The walkable point at the Temple's door, 0.6 south of its south face (v0.11.2): where a Herald runs to and the Lantern-Bearer sets out
## from. Named for the Lantern because several directors keep a `temple_door` variable of their own (Mira's, the Vigil Flame, Broken
## Lanterns, Exodus), which a method of that name would clash with; it is the same point.
func lantern_door() -> Vector2:
	return lantern_door_in(crowd)


## lantern_door() for a town with no director (LanternWatch on a night whose mission has none).
static func lantern_door_in(c: Crowd) -> Vector2:
	var g := Vector2(Places.rect(&"temple").get_center().x, Places.rect(&"temple").end.y + 0.6)
	var w := c._grid.nearest_walkable(g) if c != null and c._grid != null else g
	return w if w != Vector2.INF else g


## Virtual (v0.11.2, spec 4.6): one of this director's warnings runs for the Temple as a Herald and has been neither stopped nor got in
## (WarningDirector.herald_open(); Starfall's and The Bell-Ringers' ask each of theirs). LanternWatch.herald_running() reads it, so a
## night's main objective is not DONE while one runs. False by default.
func herald_open() -> bool:
	return false


## Virtual (v0.11.2, spec 4.5): the soonest of this director's Heralds reaches the Temple in this many MISSION seconds (the remaining real
## walk times the clock's rate), INF for none. The strip's `The Herald reaches the Temple` row reads it.
func herald_eta() -> float:
	return INF


## The loss warning (Discord idea "More Effect on Losing situation"): the nearest thing that ends this night if nobody interferes, a
## NightThreat dictionary, {} for none. Only reads. Rules.threat() adds what is not the director's (the Lantern's own Heralds, a deadline).
func threat() -> Dictionary:
	return NightThreat.soonest(threats())


## Virtual: the timeline event `id` is put back while something is away (the Feud's Concord waits for its captains); Rules then shows no
## deadline warning for it (the strip row says so instead). Only reads.
func deadline_held(_id: String) -> bool:
	return false


## Virtual: every night-ending threat running now (NightThreat dictionaries, any order). An override appends its own to `super()`, which
## gives the ones every director shares: a Faithful's report running for the Temple, and the bell's climb, where either fills a Gaze that
## loses the night. Only reads.
func threats() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not _gaze_loses():
		return out
	var rate := mission_delta(1.0)
	for r in reports:
		if r.is_open() and _alive(r.carrier):
			var eta := (r.descend_left() + TempleReport.walk_seconds(r.carrier, r.door, r.slow)) * rate
			out.append(NightThreat.make(StringName("report_%d" % r.get_instance_id()), "A FAITHFUL REACHES THE TEMPLE", "STOP HIM", eta,
				(r.carrier as Person).ground_pos))
	var bell := crowd.bell if crowd != null else null
	var gain := toll_gaze()
	if bell != null and gain > 0.0 and gaze.value + gain >= GazeMeter.FULL and _alive(bell.keeper) and not _bell_mute(bell):
		var left := INF
		if bell.state == BellNetwork.State.CLIMBING:
			left = maxf(bell.climb - bell.progress, 0.0)
		elif bell.state == BellNetwork.State.CALLED and bell.keeper.mind == Person.Mind.DUTY:
			left = TempleReport.walk_seconds(bell.keeper, bell.foot) + bell.climb
		if left < INF:
			out.append(NightThreat.make(&"bell", "THE BELL TOLLS - HALCYON LOOKS", "STOP THE BELLKEEPER", left * rate, bell.foot))
	return out


## Real seconds `p` still needs to reach `to` at the speed he moves now (his mind, a power's hold on his pace, a slow status, the ground
## under him: his walk_speed), along the rest of his path (TempleReport.walk_seconds()). The loss warning's walks. Only reads.
static func walk_left(p: Person, to: Vector2) -> float:
	if not is_instance_valid(p):
		return INF
	return TempleReport.walk_seconds(p, to, p.walk_speed / maxf(Person.PANIC_SPEED * p.pace, 0.0001))


## The loss warning's road lengths (road_len()), each [grid version, length] by its two ends.
var _warn_roads := {}


## The length of the grid's road from `a` to `b` (straight where there is none), kept while the grid stands as it was (WalkGrid.version):
## the loss warning's legs not yet begun. Changes nothing in the night.
func road_len(a: Vector2, b: Vector2) -> float:
	var grid: WalkGrid = crowd._grid if crowd != null else null
	if grid == null:
		return a.distance_to(b)
	var key := Vector4(a.x, a.y, b.x, b.y)
	var kept: Variant = _warn_roads.get(key)
	if kept != null and int(kept[0]) == grid.version:
		return float(kept[1])
	var total := 0.0
	var at := a
	for pt in grid.path(a, b):
		total += at.distance_to(pt)
		at = pt
	total += at.distance_to(b)
	_warn_roads[key] = [grid.version, total]
	return total


## Virtual: what the bell's next toll adds to this night's Gaze (threats()): LanternWatch.GAZE_TOLL on a gaze Lantern's night before its
## first toll (a later toll adds nothing, a blind Lantern turns no more), 0 elsewhere. Mira's House fills it where there is no Lantern.
func toll_gaze() -> float:
	var lw := rules.lantern if is_instance_valid(rules) else null
	if lw == null or lw.kind != LanternWatch.KIND_GAZE or lw.tolled or lw.stage == LanternWatch.Stage.BLIND:
		return 0.0
	return LanternWatch.GAZE_TOLL


## This night has a Gaze, not yet full, that loses it when full (a GazeObjective among its objectives).
func _gaze_loses() -> bool:
	if gaze == null or gaze.is_full() or not is_instance_valid(rules):
		return false
	for o in rules.objectives:
		if o is GazeObjective:
			return true
	return false


## The bell would make no sound at the top of its climb (BellNetwork._ring()): a hushed town or place, or a bell that lies.
func _bell_mute(bell: BellNetwork) -> bool:
	if crowd == null:
		return false
	if crowd.is_hushed() or crowd.is_bell_lying():
		return true
	return is_instance_valid(bell.tower) and crowd.is_hushed_at(bell.tower.center())


## What the director adds to the results (The Warning's "solved_by").
func report() -> Dictionary:
	return {}


## Virtual (music by situation): the mood the music takes now -- &"chase" while a pursuit is on, &"festival" or &"rite" for a
## mission's own calm piece, &"" for the town's own (Music.set_mood). Only reads: it changes nothing and draws no random numbers.
func music_mood() -> StringName:
	return &""


## Virtual: what this act hands the next one, written into the night before the director is let go (v0.09).
func carry(_n: NightState) -> void:
	pass


## Virtual: let go of the world's signals.
func teardown() -> void:
	pass


## Cael speaks (v0.10 M5, spec §5.2): his line for `event` in this mission (CampaignText.CAEL_LINES), shown under the
## banners; nothing when he has none for it.
func _say(event: String) -> void:
	if rules == null or rules.mission == null:
		return
	var text := CampaignText.cael_line(rules.mission.id, event)
	if text != "":
		rules.subtitle.emit(text)


## A mission's moment heard where it happens (mission sound pass): `cue` at `at` through the FX context's player. Nothing
## without a context (the tests' directors), for a cue the catalog lacks, or with no place (Vector2.INF).
func _sound(cue: StringName, at: Vector2) -> void:
	if ctx != null and Sfx.CATALOG.has(cue) and at != Vector2.INF:
		ctx.play(cue, at)


## A point of walkable ground at or near `g` (`g` itself when the town has no walk grid, or none is free).
func _walkable(g: Vector2) -> Vector2:
	var w := crowd._grid.nearest_walkable(g) if crowd._grid != null else g
	return w if w != Vector2.INF else g


## A fresh timeline for the director's events (v0.11 M1): stretched by `stretch`, so a board mission's windows fall inside
## its longer night. Off the board it is EventTimeline.new()'s own.
func _new_timeline() -> EventTimeline:
	var tl := EventTimeline.new().stretched(stretch)
	tl.clock = rules  # v0.11.2: the timeline runs on the mission clock's rate (null rules: rate 1)
	return tl


## `delta` real seconds as mission seconds (v0.11.2): what a Lantern night's director adds to a schedule clock of its own.
func mission_delta(delta: float) -> float:
	return delta * rules.clock_rate if is_instance_valid(rules) else delta


## `p` may be gathered or appointed by this director (v0.11 M2): standing (_alive()), out of doors and not reserved. A Variant,
## as `p` may be a body already freed after its death fade.
func _eligible(p: Variant) -> bool:
	return _alive(p) and not (p as Person).inside and not reserved.has(p)


## The `count` free soldiers nearest `at`, nearest first (v0.11 M2): eligible, of no corps, none of `exclude`; fewer when the
## town has fewer. Before the call-up each one returned is taken off any guard job (the director wins); after it, the pool is
## only the men the guard answered with, standing at a post or holding (never on the Citadel job). A caller that asks for more
## men than it keeps passes `take` false and calls take_soldier() on the ones it keeps: only a man a director takes loses his duty.
func _free_soldiers(at: Vector2, count: int, exclude: Array = [], take := true) -> Array[Person]:
	var pool: Array[Person] = []
	var called := crowd.called_up()
	for s in crowd.soldiers:
		if _eligible(s) and s.corps == Person.Corps.NONE and not exclude.has(s):
			if called and not (crowd.guard != null and crowd.guard.answered(s) and s.mind in [Person.Mind.POST, Person.Mind.HOLD] \
					and crowd.guard_jobs != null and crowd.guard_jobs.kind_of(s) != GuardJobs.Kind.CITADEL):
				continue
			pool.append(s)
	pool.sort_custom(func(a: Person, b: Person) -> bool:
		return a.ground_pos.distance_squared_to(at) < b.ground_pos.distance_squared_to(at))
	var out: Array[Person] = []
	out.assign(pool.slice(0, count))
	if take:
		for p in out:
			take_soldier(p)
	return out


## A director takes soldier `p` (v0.11 M2): before the call-up his guard job goes through GuardJobs.pull() (his duty lets go of
## him; the director wins); after it nothing is pulled (the pool is only the men the guard answered with).
func take_soldier(p: Person) -> void:
	if not crowd.called_up():
		crowd.guard_jobs.pull(p)


## The `count` lay citizens nearest `at`, nearest first (v0.11 M2): eligible, of no faith, of no role in Wish.NOT_LAY (the
## town's responders and the directors' own people), none of `exclude`.
func _lay_near(at: Vector2, count: int, exclude: Array = []) -> Array[Person]:
	var pool: Array[Person] = []
	for p in crowd.citizens:
		if _eligible(p) and p.profile != null and p.profile.faith == CitizenProfile.Faith.NONE and not p.profile.role in Wish.NOT_LAY \
				and not exclude.has(p):
			pool.append(p)
	pool.sort_custom(func(a: Person, b: Person) -> bool:
		return a.ground_pos.distance_squared_to(at) < b.ground_pos.distance_squared_to(at))
	var out: Array[Person] = []
	out.assign(pool.slice(0, count))
	return out


## The eligible citizen of `role` nearest `at`, none of `exclude` (v0.11 M2: the tax collector, a resident; the acolyte, a
## cleric); null for none.
func _citizen_near(at: Vector2, role: CitizenProfile.Role, exclude: Array = []) -> Person:
	var best: Person = null
	for p in crowd.citizens:
		if _eligible(p) and p.profile != null and p.profile.role == role and not exclude.has(p) \
				and (best == null or p.ground_pos.distance_squared_to(at) < best.ground_pos.distance_squared_to(at)):
			best = p
	return best


## The standing dwelling nearest `at` (v0.11 M2: RuinWish.fits(s, "house")), not reserved and none of `exclude`; null for none.
func _house_near(at: Vector2, exclude: Array = []) -> Structure:
	var best: Structure = null
	for s: Structure in town._built:
		if not is_instance_valid(s) or s.destroyed or not RuinWish.fits(s, "house") or reserved_places.has(s) or exclude.has(s):
			continue
		if best == null or s.center().distance_squared_to(at) < best.center().distance_squared_to(at):
			best = s
	return best


## A building's front (v0.11 M2): free ground just off its +y face, where Mira's door is.
func _front_of(s: Structure) -> Vector2:
	return _walkable(s.center() + Vector2(0.0, s.footprint.size.y * 0.5 + 0.5))


## A door of `s` someone at `from` can walk to (v0.11 M2; moved up from AssassinateDirector in v0.11 M3 for The Bell-Ringers' posts):
## its front (_front_of()), else its back, else a side -- the first with a route from `from`; Vector2.INF for none (a house
## walled in by its neighbours, whose front is a closed yard).
func _open_door(s: Structure, from: Vector2) -> Vector2:
	var half := s.footprint.size * 0.5 + Vector2(0.5, 0.5)
	for off: Vector2 in [Vector2(0.0, half.y), Vector2(0.0, -half.y), Vector2(half.x, 0.0), Vector2(-half.x, 0.0)]:
		var door := _walkable(s.center() + off)
		if crowd._grid == null or not crowd._grid.path(from, door).is_empty():
			return door
	return Vector2.INF


## `p` goes indoors at `s` (v0.11 M2, as Mira's readers do): hidden, out of the field and untouchable until brought out. With
## `s` null (a Citadel's gate), where `p` stands. Tier 2 review (Task A, spec §1): he is held in `within` -- `s` when not given; a caller
## that hides him at a point but means a building passes it (Hesta's cell in the Watch House) -- and dies when that building falls
## (_on_held_fall()). Held in nothing (a rider, a Citadel's gate: both null), no fall ever reaches him. A building already down holds nobody
## (t2review A fix round 1): sent into a ruin, he is not taken in -- he stays out of doors, seen and reachable (never hidden for good).
func _take_inside(p: Person, s: Structure, within: Structure = null) -> void:
	var w := within if within != null else s
	if w != null and (not is_instance_valid(w) or w.destroyed):
		return
	p.inside = true
	p.visible = false
	if s != null:
		p.ground_pos = s.center()
	crowd._field.remove(p)
	if w != null:
		_held_inside[p.get_instance_id()] = {"p": p, "s": w}
	else:
		_held_inside.erase(p.get_instance_id())


## `p` comes out at `at` (v0.11 M2), back in the field, held in nothing. A body a fall already brought out (collapsed_in()) stays where
## it lies: brought out again it would join the field twice.
func _bring_out(p: Person, at: Vector2) -> void:
	var id := p.get_instance_id()
	_held_inside.erase(id)
	if not p.inside and _collapsed.has(id):
		return
	p.inside = false
	p.visible = true
	p.ground_pos = at
	crowd._field.add(p)


# --- the collapse rule (Tier 2 review, Task A, spec §1) ---

## Who the director holds inside a building: instance id -> {"p": the Person, "s": the Structure}. _take_inside() adds, _bring_out() and a
## fall take away.
var _held_inside := {}
## Who died in a building's fall while held: instance id -> {"p": the Person (a Variant: the body may be freed), "s": the Structure}.
var _collapsed := {}

## The why-not of a cast that would bring down a building holding someone whose death loses (collapse_why(); verbs only).
const COLLAPSE_BANNER := "SOMEONE YOU NEED IS INSIDE"
## The verbs whose casts bring buildings down (a blow, a fire), and the powers that hurt, burn or fell a building though no verb of theirs says it
## (fix round 1: every power whose effect script calls a structure's damage, destroy or ignite, or the field's damage_radius/damage_lane --
## test_director_helpers._fells scans PowerBook's scripts and fails on any power missing here, so every new loss is warned).
const FELL_VERBS := ["strike", "burn"]
const FELL_KEYS := ["erase", "eminent", "cage", "whisper", "skylift", "windfall", "hellspark", "pilgrim", "deep", "mirror", "magnify", "verdict",
	"heavendoor", "deaddoors", "gravetide"]


## Whether a cast of `key` can hurt, burn or bring down a building (FELL_VERBS, FELL_KEYS). A read.
static func fells(key: String) -> bool:
	if FELL_KEYS.has(key):
		return true
	for v: String in MissionVerbs.verbs_of(key):
		if FELL_VERBS.has(v):
			return true
	return false


## A building the director held people in has fallen (EnvironmentField.structure_destroyed): every living one held in it is brought out at
## its door and dies of the collapse -- all of them (no TRAPPED_SHARE roll, no rescue: no luck), and no mask or guise spares him.
func _on_held_fall(s: Structure, _kind: StringName) -> void:
	if _held_inside.is_empty():
		return
	for id: int in _held_inside.keys():
		var e: Dictionary = _held_inside[id]
		if e.s != s:
			continue
		_held_inside.erase(id)
		if not _alive(e.p) or not (e.p as Person).inside:
			continue
		var p := e.p as Person
		var door := _open_door(s, s.center()) if is_instance_valid(crowd) else Vector2.INF
		_bring_out(p, door if door != Vector2.INF else s.center())
		_collapsed[id] = {"p": p, "s": s}
		p.deathless = Callable()  # no luck: the mask or a guise never spares a man under his own roof
		crowd._field.kill(p, &"collapse", s.center())


## Disconnects _on_held_fall(): Rules.teardown() and both of Mission's teardowns call it before teardown(), which most directors override
## without super.
func _unhook_collapse() -> void:
	if is_instance_valid(crowd) and is_instance_valid(crowd._env) and crowd._env.structure_destroyed.is_connected(_on_held_fall):
		crowd._env.structure_destroyed.disconnect(_on_held_fall)


## The building `p` is held in now; null when he is held in none (out of doors, a rider, dead). A read.
func held_in(p: Person) -> Structure:
	if not _alive(p) or not p.inside:
		return null
	var e: Dictionary = _held_inside.get(p.get_instance_id(), {})
	return e.s as Structure if not e.is_empty() and is_instance_valid(e.s) else null


## The building whose fall killed `v` while he was held in it; null for none. `v` may be a body already freed after its death fade. A read.
func collapsed_in(v: Variant) -> Structure:
	if typeof(v) != TYPE_OBJECT or _collapsed.is_empty():
		return null
	if is_instance_valid(v):
		var e: Dictionary = _collapsed.get((v as Object).get_instance_id(), {})
		return e.s as Structure if not e.is_empty() and is_instance_valid(e.s) else null
	for e: Dictionary in _collapsed.values():
		if is_same(e.p, v):
			return e.s as Structure if is_instance_valid(e.s) else null
	return null


## Virtual (spec §1.3): whether `p`'s death loses the night -- a building holding him is tagged DO NOT DESTROY, and a cast that would bring it
## down says COLLAPSE_BANNER. False by default.
func loses_on_death(_p: Person) -> bool:
	return false


## Virtual: the name a building holding `p` is tagged with ("HESTA"); SOMEONE by default.
func inside_name(_p: Person) -> String:
	return "SOMEONE"


## Every standing building holding a living person whose death loses, once each, in the order they were taken in. A read.
func _losing_buildings() -> Array[Structure]:
	var out: Array[Structure] = []
	for id: int in _held_inside:
		var e: Dictionary = _held_inside[id]
		if not _alive(e.p) or not (e.p as Person).inside or not is_instance_valid(e.s) or (e.s as Structure).destroyed:
			continue
		if not out.has(e.s) and loses_on_death(e.p as Person):
			out.append(e.s as Structure)
	return out


## The red place tag "<NAME> INSIDE - DO NOT DESTROY" on each building holding a person whose death loses (spec §1.3); the HUD adds them
## after tags(). Only reads.
func inside_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	for s in _losing_buildings():
		var who := ""
		for id: int in _held_inside:
			var e: Dictionary = _held_inside[id]
			if e.s == s and _alive(e.p) and loses_on_death(e.p as Person):
				who = inside_name(e.p as Person)
				break
		out.append(MapTag.place(s.center(), LegendPanel.DANGER, "%s INSIDE - DO NOT DESTROY" % who, s.height, true))
	return out


## COLLAPSE_BANNER for a cast of `key` at `at` that strikes, burns or fells buildings and reaches one holding a person whose death loses;
## "" otherwise. Directors with such a person call it from why_not(). Only reads.
func collapse_why(key: String, at: Vector2) -> String:
	if not fells(key):
		return ""
	var buildings := _losing_buildings()
	if buildings.is_empty():
		return ""
	var reach := Crowd._cast_radius(key) * _cast_grow(key, at) + WHY_MARGIN
	for s in buildings:
		if s.distance_to(at) <= reach:
			return COLLAPSE_BANNER
	return ""


## The standing building (not walkable ground) whose footprint holds `at`; null for none (fix round 1: exact, no nearest neighbour). The Watch
## House is _building_at(Places.at(&"barracks")), the Temple _building_at(Places.at(&"temple")); a director reads them once, at its setup.
func _building_at(at: Vector2) -> Structure:
	for s: Structure in crowd._env.near(at, 1.0):
		if is_instance_valid(s) and not s.destroyed and not s.walkable and s.footprint.has_point(at):
			return s
	return null


## `p` set down at `at` before the first frame, with whatever walk its routine gave it dropped, and kept there (v0.11 M2, the
## Procession's way with its Prince).
func _set_down(p: Person, at: Vector2) -> void:
	p.ground_pos = at
	p.anchor = at
	p._goal = Vector2.INF
	p._path = PackedVector2Array()
	p._target = at
	p.last_place = RoutineManager.Place.LEISURE
	p.stay_left = 1000.0


## The `i`th of `n` places on a ring of `radius` round `center`, on walkable ground; `turn` offsets the ring (v0.11 M2, the
## Procession's ring).
func _ring_spot(center: Vector2, radius: float, i: int, n: int, turn := 0.0) -> Vector2:
	return _walkable(center + Vector2.from_angle(turn + TAU * float(i) / float(maxi(n, 1))) * radius)


## `v` goes back to `at` on duty (v0.11 M4, M3's duty-recall idiom, "abstract at a fifth"): when he stands out of doors back on his
## feet (RECALL_MINDS), or on duty somewhere else. One frightened, held by the god, fighting or indoors is left be. First he is kept
## from the town's flight, by the one shared rule (_keep_from_flight(): `evacuating`, true at the director's first look after the
## evacuation began -- _evacuation_began() -- calls back one it sent running; a whisper it found him under ends with him on his
## feet), so a held man is never lost to the evacuation. A Variant: he may be a body freed after its death fade. Spoiled Harvest,
## Market Panic and The Informer keep their own copies (Decision 89).
func _recall_to(v: Variant, at: Vector2, evacuating := false) -> void:
	if not _alive(v):
		return
	var p := v as Person
	if p.inside:
		return
	_keep_from_flight(p, evacuating)
	if p.soldier and p.held_by_god():
		return  # a soldier lured, whispered or confused (v0.11.1) is not taken back: the hold ends and he goes to his place himself
	if p.mind in RECALL_MINDS or (p.mind == Person.Mind.DUTY and p.anchor.distance_to(at) > 0.3):
		p.go_duty(at)


## The lay citizen nearest `at` with a way on foot to it (v0.11 M4: a relief, by Market Panic's rule -- one shut in a yard behind
## the houses would stand there for good), of the REACH_PICKS nearest, none of `exclude`; null for none.
func _lay_reaching(at: Vector2, exclude: Array = []) -> Person:
	for p in _lay_near(at, REACH_PICKS, exclude):
		if crowd._grid == null or not crowd._grid.path(p.ground_pos, at).is_empty():
			return p
	return null


## A Lantern Knight added at `at` (v0.11 M5, the final review: hoisted from The Bishop and Broken Lanterns for M6): a soldier of corps
## KNIGHT with three times a soldier's health, on walkable ground at or near `at`, and at his post there unless `post` is false (Broken
## Lanterns sends its Knights to their shrines itself).
func _knight(at: Vector2, post := true) -> Person:
	var k := crowd.add_soldier(_walkable(at))
	k.corps = Person.Corps.KNIGHT
	k.health = Person.HEALTH_KNIGHT
	if post:
		k.send_to_post(k.ground_pos)
	return k


## `p` rides hidden (v0.11 M5, The Relic Run's ride named for M6 by the final review): put on duty where he stands first -- a man
## taken out of the field must not be left to his own mind -- then indoors at no building, carried by _ride_step() each frame. The
## caller's _hold_all() keeps covering him while he rides.
func _ride_in(p: Person) -> void:
	p.go_duty(p.ground_pos)
	_take_inside(p, null)


## The hidden rider `p` is carried to `at` (v0.11 M5): called each frame he rides.
func _ride_step(p: Person, at: Vector2) -> void:
	p.ground_pos = at


## The hidden rider `p` slips out at `at` (v0.11 M5): back in the field and kept from the town's flight, as an evacuation may have
## begun while he rode; the caller then gives him his duty.
func _ride_out(p: Person, at: Vector2) -> void:
	_bring_out(p, at)
	_keep_from_flight(p, true)


## Whether `p` still stands in the world: neither freed nor dead.
static func _alive(p: Variant) -> bool:
	return is_instance_valid(p) and (p as Person).is_alive()


## Sorts the living citizens a Night 2 director may cast, into `clergy` and `lay`, in the crowd's order. Left out are the
## bell's keeper, anyone inside, anyone reserved (v0.11 M1: a wisher or a wish target), and (from `lay`) the engineers and the
## bellkeeper.
func _sort_citizens(clergy: Array[Person], lay: Array[Person]) -> void:
	var keeper: Person = crowd.bell.keeper if crowd.bell != null else null
	for p in crowd.citizens:
		if not _alive(p) or p.profile == null or p.inside or p == keeper or reserved.has(p):
			continue
		if CitizenProfile.is_clergy(p.profile.role):
			clergy.append(p)
		elif not p.profile.role in [CitizenProfile.Role.ENGINEER, CitizenProfile.Role.BELLKEEPER, CitizenProfile.Role.CHILD]:
			lay.append(p)  # (a child, Children, is never cast)


## Makes `p` one of Halcyon's Faithful.
func _make_faithful(p: Person) -> void:
	p.profile.faith = CitizenProfile.Faith.FAITHFUL
	faithful.append(p)


## Makes `count` of `pool` Faithful, spread evenly through it by stride (the middle of each stretch, from the front).
func _spread_faithful(pool: Array[Person], count: int) -> void:
	if pool.is_empty() or count <= 0:
		return
	var stride := maxi(1, pool.size() / count)
	var i := stride / 2
	var added := 0
	while i < pool.size() and added < count:
		_make_faithful(pool[i])
		added += 1
		i += stride


## Makes every cleric, and `count` of the other lay citizens spread through the rest, Halcyon's Faithful (v0.10: Broken
## Lanterns, the Vigil Flame).
func _choose_faithful(count: int) -> void:
	var lay: Array[Person] = []
	var clergy: Array[Person] = []
	_sort_citizens(clergy, lay)
	for p in clergy:
		_make_faithful(p)
	_spread_faithful(lay, count)


## The Vigil's walkers (v0.10): sorts `pool` in place, the clergy first and each nearest the Temple's door `door` first,
## and returns the first three: the flame-bearer, then his two acolytes (fewer if the pool is short, none if empty).
func _vigil_walkers(pool: Array[Person], door: Vector2) -> Array[Person]:
	pool.sort_custom(func(a: Person, b: Person) -> bool:
		var ca := CitizenProfile.is_clergy(a.profile.role)
		var cb := CitizenProfile.is_clergy(b.profile.role)
		if ca != cb:
			return ca
		return a.ground_pos.distance_to(door) < b.ground_pos.distance_to(door))
	var out: Array[Person] = []
	out.assign(pool.slice(0, 3))
	return out


## Lets go of `handler` as the field's enemy_killed listener, if it is still one (for teardown()).
func _unhook_kills(handler: Callable) -> void:
	if is_instance_valid(crowd) and crowd._field != null and crowd._field.enemy_killed.is_connected(handler):
		crowd._field.enemy_killed.disconnect(handler)


## The nearest Faithful within `reach` of `at` who is out in the open, alive, not held by the god and not `exclude`
## (v0.10: who sees what the god does); else null. `seen`, when what is seen is a person: one passing as the walking dead (Corpse
## Guise) is seen by no one (_unseen()).
func faithful_seeing(at: Vector2, reach: float, exclude: Variant = null, seen: Variant = null) -> Person:
	var best: Person = null
	if _unseen(seen):
		return best
	for f in faithful:
		if _sees(f, at, reach, exclude) and (best == null or f.ground_pos.distance_to(at) < best.ground_pos.distance_to(at)):
			best = f
	return best


## Every Faithful who would see `at` from within `reach`, as faithful_seeing() judges, but `exclude`, in the order of
## `faithful` (v0.10 M6: the watchers the HUD marks red). `seen` as faithful_seeing()'s.
func watchers(at: Vector2, reach: float, exclude: Variant = null, seen: Variant = null) -> Array[Person]:
	var out: Array[Person] = []
	if _unseen(seen):
		return out
	for f in faithful:
		if _sees(f, at, reach, exclude):
			out.append(f)
	return out


## Set round a faithful_seeing() that asks who hears: no mist dulls an ear (_sees()).
var _by_ear := false


## `f` would see `at`: alive, out in the open, not held by the god, not `exclude`, within `reach` (v0.10 M6), and someone by law (a
## NOBODY's witness is heeded by no one, LawMark). `f` and `exclude` are Variants because either may be a body already freed after its
## death fade, and a freed person passed on as a Person aborts the call. Under Decree's NO SIGHT (LawZone) no farther than its cap,
## where he or `at` stands (Crowd.sight()), and in a dawn's mist less far (Crowd.mist_share()).
func _sees(f: Variant, at: Vector2, reach: float, exclude: Variant) -> bool:
	return _alive(f) and not f.inside and not (f.mind in BLIND) and f != exclude and not _blind_veil(f) \
		and f.ground_pos.distance_to(at) <= (reach if crowd == null else crowd.sight(f, at, reach * (1.0 if _by_ear else crowd.mist_share(f.ground_pos, at)))) and not LawMark.unseen_by_all(f)


## The seen side of _sees() (BLIND is the watcher's): `seen` is a living person hidden from the watch (Person.hidden_from_watch(): passing
## as the walking dead, Corpse Guise, Death III, or cloaked, Cloak of Night), whom no Faithful, watchman or inquisitor sees. A Variant: null when what is seen is a place, and a body may be freed already.
static func _unseen(seen: Variant) -> bool:
	return seen != null and _alive(seen) and (seen as Person).hidden_from_watch()


## The watcher's side of the Veil (Shadow Play, Dread of the Dark): a shadow sees and reports nothing; the dreaded can neither. `f` is a
## living person (the caller checked _alive()).
static func _blind_veil(f: Variant) -> bool:
	return (f as Person).veil_blind()


## `seer` runs to the Temple's door `door` to report what they saw, unless already carrying a report.
func _report(seer: Person, door: Vector2) -> void:
	if _carrying(seer) or on_lantern_errand(seer):
		return  # (v0.11.2: nor one carrying the Lantern's flame, or escorting it)
	if seer.veil_blind():
		return  # (Veil, C13) a shadow or a dreaded seer carries nothing to the Temple
	var report := TempleReport.new(seer, door)
	report.skip = _report_skip
	reports.append(report)
	reports_started += 1
	rules.banner.emit("A FAITHFUL RUNS TO THE TEMPLE")
	_sound(&"msn_bolt", seer.ground_pos)


## Each report runs on; one delivered fills the Gaze. Reports delivered or ended are let go.
func _step_reports(delta: float) -> void:
	for r in reports:
		r.step(delta, crowd)
		if r.delivered:
			gaze.fill()
			_sound(&"msn_knock", r.door)
	reports.assign(reports.filter(func(r: TempleReport) -> bool: return r.is_open()))


## `p` walks the Lantern's errand (the Bearer or an escort): no relay of any director's hands its own errand to him (v0.11.2, ruling C15).
## `p` is a Variant: a body may already be freed.
func on_lantern_errand(p: Variant) -> bool:
	return rules != null and rules.lantern != null and rules.lantern.has_errand(p)


## What a plain report's relay passes over (TempleReport.skip): the Lantern's errand (C15). Directors with their own list add this to it.
func _report_skip(p: Person) -> bool:
	return on_lantern_errand(p)


## `p` is carrying a report to the Temple.
func _carrying(p: Person) -> bool:
	for r in reports:
		if r.carrier == p:
			return true
	return false


## True once, at the director's first look after the town began to evacuate (v0.11 M3 final review): a director keeping its own
## people at their places calls back then the ones the evacuation sent running (_keep_from_flight()).
func _evacuation_began() -> bool:
	if _saw_evacuation or crowd == null or not crowd._fled_all:
		return false
	_saw_evacuation = true
	return true


## `p`, one of the director's own people kept at his place for the night, is kept out of the town's flight (v0.11 M3 final review):
## a whisper the evacuation found him under (Person.whisper_resume_flee()) ends with him back on his feet, not running for the
## gates; and, at the first look after the evacuation began (`evacuating`), one it sent running -- he was going about his day,
## recovering or looking on, and Person.go_duty() refuses a fleeing man -- stops, back on his feet, for the caller to put on duty
## again, as Mind Whisper takes a fleeing man (Person.whisper()). A god's own flight (Rewrite Priority's "escape") later is let be.
static func _keep_from_flight(p: Person, evacuating: bool) -> void:
	if p.mind == Person.Mind.WHISPERED:
		p._whisper_fled = false
	elif evacuating and p.mind == Person.Mind.FLEE:
		p.release_from_queue()
		p.passing_gate = null
		p.mind = Person.Mind.CALM


## The one rule for a Tier 3 director's held people (v0.11 M4, the final review's ruling; The Crown's Bread, The Prisoner and the
## Hunt type use it): each living one of `people`, indoors or out, is kept out of the town's flight (_keep_from_flight(), `evacuating`
## at the first look after the evacuation began), and the flight a false calm owes him is let go (Person._reassured_fled: a hold past
## fear puts off an evacuation's flee() until it wears off, when he would run for the gates after that one look had passed). The
## caller then puts each on duty again by its own rules -- one away from his post when the evacuation begins is recalled at once.
## Untyped: any may be a body freed after its death fade. M2's and M3's directors keep their own ways (their references are exact).
static func _hold_all(people: Array, evacuating: bool) -> void:
	for v: Variant in people:
		if _alive(v):
			_keep_from_flight(v as Person, evacuating)
			(v as Person)._reassured_fled = false


## Those this director has sent off the map (god T1R, spec 2.1): a warning's carrier, a collector or a carter who left the walls. Untyped,
## as the bodies are freed. The director that calls send_off() calls _step_leaving() in its own step() (a warning does it on itself,
## before its OVER return, so a leaver is still taken off after the warning is over).
var leaving: Array = []
## Where each one leaving is going, by instance id: his way off the map (Walls.way_off()), kept so a fright does not change it.
var _leave_to := {}
## How near his way off a leaver must come to be taken off the map.
const LEAVE_REACH := 1.2
## One sent off has just been taken off the map (god T1R, Task 1 review): emitted with the body before it is freed, so a director can
## start its next item's clock (spec Problem 4's fallback) or count a carter's load lost. Connect to it; do not edit _step_leaving().
signal left_the_map(person: Person)


## `p` has left the walls: off his duty, he walks on to the nearest way off the map and is not called back. Once only. A Variant: he may
## be a body already freed.
func send_off(p: Variant) -> void:
	if not _alive(p) or is_leaving(p):
		return
	var person := p as Person
	var way := Walls.way_off(person.ground_pos)
	if way == Vector2.INF:
		return  # a town with no way off the map: nowhere to send him
	if person.mind == Person.Mind.DUTY:
		crowd.off_duty(person)
	person.go_duty(way)
	leaving.append(person)
	_leave_to[person.get_instance_id()] = way


## Each one leaving walks on; one who comes within LEAVE_REACH of his way off is taken off the map -- out of the field and the crowd,
## freed, and not counted as an escape (he is stopped, not a citizen who got away). The dead and the freed are let go. One knocked off
## his walk (a fright) is sent again once he is on his feet.
func _step_leaving() -> void:
	if leaving.is_empty():
		return
	var keep: Array = []
	var ways := {}
	for v: Variant in leaving:
		if not _alive(v):
			continue
		var p := v as Person
		var way: Vector2 = _leave_to.get(p.get_instance_id(), Vector2.INF)
		if way != Vector2.INF and p.ground_pos.distance_to(way) <= LEAVE_REACH:
			left_the_map.emit(p)
			crowd._field.remove(p)
			crowd.citizens.erase(p)
			crowd.soldiers.erase(p)
			p.queue_free()
			continue
		if way != Vector2.INF and p.mind in RECALL_MINDS:
			p.go_duty(way)
		keep.append(p)
		ways[p.get_instance_id()] = way
	leaving = keep
	_leave_to = ways


## `p` has been sent off the map and not yet taken off it.
func is_leaving(p: Variant) -> bool:
	return is_instance_valid(p) and leaving.has(p)


# --- groundwork helpers (Tier 1 rework; opt-in, a director that never calls them is unchanged) ---

## What a spark on a person says (see burn_why): Ember sets him alight, so he runs burning, and whoever sees him die carries the word.
const BURN_BANNER := "HE RUNS BURNING: WHOEVER SEES HIM DIE CARRIES IT"
## The banner when a watcher confused at his post forgets his task for the night: "THE <WHO> THINKS HE DREAMT IT" (the Warning's own text is DREAMT % "WATCHMAN").
const DREAMT := "THE %s THINKS HE DREAMT IT"
## One of the people given to send_off_watchers() has been sent off (fired at send_off(), when he was found outside the walls; use left_the_map for his leaving the map).
signal watcher_gone(person: Person)
## The watchers send_off_watchers() has already tried, by instance id: one attempt each, so a town with no way off (Walls.way_off() == INF) is not retried every frame.
var _watcher_tried := {}


## `p` is confused (Discord) and stands within `r` of `at`: the rule "confused at his post, he forgets his task for the night" reads it (T1-R2). Only reads.
func confused_at(p: Variant, at: Vector2, r: float) -> bool:
	return _alive(p) and (p as Person).mind == Person.Mind.CONFUSED and (p as Person).ground_pos.distance_to(at) <= r


## Every frame: anyone of `people` who stands outside the walls is sent off the map for the night (send_off(), tried once per watcher) and reported once through watcher_gone. A watcher
## set down or led out of the walls is no watcher any more. The caller keeps calling _step_leaving() in its own step(), as for any leaver.
func send_off_watchers(people: Array) -> void:
	for v: Variant in people:
		if not _alive(v) or is_leaving(v) or (v as Person).inside or not Walls.outside((v as Person).ground_pos):
			continue
		var id := (v as Person).get_instance_id()
		if _watcher_tried.has(id):
			continue
		_watcher_tried[id] = true
		var before := leaving.size()
		send_off(v)
		if leaving.size() > before:
			watcher_gone.emit(v as Person)


## What a spark does to `people`, honestly: Ember sets a man alight (he runs burning, and whoever sees him die carries the word), so a kill in reach of him is a
## possible kill and says nothing, while a spark that only lights him says BURN_BANNER. "" for a key without the burn verb, when it reaches none of `people`
## (the living, outdoors, not guised), or when `stops` (Callable() -> bool: the cast could stop him anyway) is valid and true. Only reads, no RNG.
func burn_why(key: String, at: Vector2, people: Array, stops := Callable()) -> String:
	if not "burn" in MissionVerbs.verbs_of(key):
		return ""
	var reached := false
	for v: Variant in people:
		if not _alive(v) or (v as Person).inside or (v as Person).guised():
			continue
		reached = reached or _cast_reaches(key, at, (v as Person).ground_pos)
	if not reached:
		return ""
	return "" if stops.is_valid() and bool(stops.call()) else BURN_BANNER
