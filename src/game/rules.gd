class_name Rules
extends Node
const BPFrules := preload("res://src/core/bench_prof.gd")
const BPX97 := preload("res://src/core/bench_prof.gd")
## One mission's numbers (spec §4): the slots' cooldowns, the one-power-at-a-time lock, the clock, City Stability,
## chains, win and lose, score and rank. No Divine Power is spent in a mission (v0.08): the loadout's price was
## paid in the draft, and the Temple's fall is a Divine Surge that resets every cooldown, once. It learns what
## happened from the signals the world already emits and never reaches into the world itself, except to start a
## cast.

## A cast went out: the slot, its power key and where it landed.
signal cast_made(slot: int, key: String, at: Vector2)
## A live storm took a click as a called bolt (Wrath of the Sky, level 5): the slot, its power key and where.
signal recast_made(slot: int, key: String, at: Vector2)
## A cast could not go out: "cooldown", "busy", "empty", "over", "nobody" (v0.08: a Mind Whisper with no one to
## whisper to), "shaken" (v0.08.1: a Mind Whisper on someone still shaking the last one off, Person.SHAKE_OFF), or -- the order
## wheel -- "foe" (an attack order with no fair foe) or "building" (a burn order with no fair building); "missed" (a live
## power's follow-up order that found nothing at the click, Targeting).
signal cast_refused(slot: int, reason: String)
## The Temple fell and every cooldown was reset (v0.08's Divine Surge, once a mission).
signal surged
## A slot's cooldown ran out: it can be cast again. Not sent for the Divine Surge's reset, which is surged.
signal recharged(slot: int)
## One cast destroyed six buildings or killed twenty-five people.
signal chained(at: Vector2)
## Something worth a line across the middle of the screen.
signal banner(text: String)
## The same, with no sound of its own (the HUD pushes it as a quiet banner): the town growing uneasy.
signal quiet_banner(text: String)
## Cael speaks (v0.10 M5, spec §5.2): a line of his, shown under the banners (the HUD's subtitle).
signal subtitle(text: String)
## The mission ended. reason: "citadel" (won), "escapes" or "timeout".
signal over(won: bool, reason: String)
## A board night's main objective is done (v0.11 M1, spec §6): the night goes on -- the clock running, every way of losing
## still there -- until the god ascends or is caught.
signal main_won

## The manifestation's length in seconds (spec §1 had 4:00; six minutes since the town scale upgrade tripled the town).
const MISSION_SECONDS := 360.0
## One cast that destroys this many buildings, or kills this many people, is a chain.
const CHAIN_BUILDINGS := 6
const CHAIN_KILLS := 25

## The damage kinds each power deals, so a destroyed building or a kill can be credited to the cast that did
## it. Two kinds are shared (Dragonfire Parade and the Barrage both burn with &"cinder"; the Barrage and
## Judgement both drop &"stone"), which the tie rule in _credit() settles.
const POWER_KINDS := {
	"doom": [&"doom"],
	"pestilence": [&"plague"],
	"heaven": [&"lightning"],
	"tornado": [&"wind"],
	"dragon": [&"fire", &"cinder"],
	"tsunami": [&"water"],
	"gravity": [&"gravity"],
	"laser": [&"laser"],
	"orbital": [&"orbital"],
	"cinder": [&"cinder", &"stone"],
	"judgement": [&"stone"],
	"glacial": [&"ice"],
	"solaris": [&"solaris", &"pit"],
	"madness": [&"frenzy"],
	"smite": [&"lightning", &"smite"],
	"tempest": [&"lightning", &"tempest"],
	"scatter": [&"orbital", &"scatter"],
	"shatter": [&"pit", &"shatter"],
	"ember": [&"fire"],
	"deathmark": [&"deathmark"],
	"noleave": [],
	"skylift": [&"stone"],
	"windfall": [&"stone", &"fire"],
	"hellspark": [&"fire"],
	"pilgrim": [],
	"deep": [&"pit"],
	"houndgate": [&"frenzy"],
	"allroads": [&"gone"],  # The Last Mile (level 5): those it takes through the door of stars
	"yesterday": [],
	"foldward": [],
	"everydoor": [],
	"fargate": [&"gone"],
	"heavendoor": [&"stone", &"gone"],
	"deaddoors": [&"frenzy"],
	"raise": [&"frenzy"],
	"gravecall": [],
	"guise": [],
	"walker": [&"grave", &"borrowed"],
	"gatebelow": [&"pit", &"wither"],
	"pale": [&"pale"],
	"serpent": [&"shadow"],
	"gravetide": [&"frenzy"],
	"belllies": [],
	"breath": [&"choke"],
	# Erasing Distance: crushed in the fold (a whole body, not the town's collapse)
	"erase": [&"crushed"],
	# Eminent Domain throws and hurts, never kills
	"eminent": [],
	# Redefine: a man named CRIMINAL is beaten down by the guards it set on him (a fight's kill)
	"redefine": [&"frenzy"],
	# Bound in Law: one dead, the other dies by the bond
	"bound": [&"bound"],
	"disorder": [],
	"fenced": [],
	# The Closing Cage: cut down at the bars, crushed with a house, crushed at the end
	"cage": [&"crushed"],
	# The Sealed Verdict: everyone inside at the bell's stroke
	"sealed": [&"verdict"],
	"magnify": [&"magnify"],
	"unseen": [],
	# The Veil's (Veil authority powers spec §5): taken, no body (void, night, dreamt, shadow); Dreamless's found body (dreamless).
	# Blight sickens and Slumber and Cloak take nobody; Dread's level-5 edge pull takes with its own silent kind (edge).
	"blight": [],
	"slumber": [],
	"cloak": [],
	"dreamless": [&"dreamless", &"dreamt"],
	"dread": [&"edge"],
	"shadowplay": [&"shade"],
	"swallow": [&"void"],
	"evernight": [&"night"],
	"clearmind": [],
	"saint": [&"frenzy"],
	"sanctuary": [&"frenzy"],
	"anathema": [&"collapse", &"fire"],
	"curfew": [],
	"abolition": [],
	"voice": [&"frenzy"],
	"turncoat": [&"frenzy"],
	"hatred": [&"frenzy"],
	"verdict": [&"frenzy", &"mob"],
	"schism": [&"frenzy"],
	"nova": [&"nova"],
}
## The laws of a mission Abolition can void for a while (abolish()), and the Citadel's budget with its ward gone.
const LAW_CLOCK := &"clock"
const LAW_ESCAPE := &"escape"
const LAW_WARD := &"ward"
const LAWS := [LAW_CLOCK, LAW_ESCAPE, LAW_WARD]
const WARD_GONE := 1000.0
## The banner when a board night's main objective is done (v0.11 M1, spec §6).
const MAIN_BANNER := "THE NIGHT IS YOURS"
## The roles that count as a building for the tally, the chain and the score. Decor (trees, torch posts) does
## not, and the Citadel's nine parts are not nine buildings -- the Citadel is its own objective.
const BUILDING_ROLES := [&"house", &"wall", &"tower", &"gate", &"temple", &"barracks", &"market", &"farm", &"bridge",
	&"dock"]
## How long a cast with no effect behind it (a test's stub, an effect that has already finished) can still be
## credited for what it started.
const CAST_GRACE := 4.0

## This many citizens reaching an exit loses the mission (spec §4.4: 76; 50 since v0.04, whose evacuation comes
## late -- after the bell and a regroup -- and then lets out about 0.65 a second across both gates).
const ESCAPE_LIMIT := 50

const SCORE_WIN := 5000
const SCORE_PER_SECOND := 25
const SCORE_PER_BUILDING := 40
const SCORE_PER_CITIZEN := 10
const SCORE_PER_SOLDIER := 25
const SCORE_PER_CHAIN := 300
## Score floors for each rank, best first; anything under the last one is a D. v0.08 lowered each by 200, the Divine
## Power term (floor(dp_left) x 10) a v0.07 run still held at its end.
const RANKS := [[19000, "S"], [14200, "A"], [9400, "B"], [4600, "C"]]

var time_left := MISSION_SECONDS
## How many mission seconds pass per real second (v0.11.2 spec §4.4): 1.0 until a Lantern turns (LanternWatch), then x1.5 or x2.0.
## The clock (time_left) and every EventTimeline run on it; cooldowns, a person's walk, elapsed() and the director's step(delta)
## stay real. Negative rates are clamped to 0.
var clock_rate := 1.0:
	set(value):
		clock_rate = maxf(value, 0.0)
## The drafted power keys, in slot order.
var loadout := PackedStringArray()
## Each drafted power's ability level, 1-5 (god P1, spec §5.4): key -> level, absent = 1. Mission sets it after setup(); cast()
## hands the level to the effect as extra["level"].
var levels := {}
## The mission is over: the clock ran out, the people got away, or the city fell.
var finished := false
## Remembrance (the Skill Tree's free memory): casts leave no cooldown, the clock never falls and nothing ends the run -- no clock,
## no escape, no fall. busy_left() still applies. False everywhere else.
var free_play := false
## The Might gauge (Endless Night): a pool that casts pay from, or null for no gauge (the board, the campaign, Remembrance).
var might: MightPool = null
## A PowerBook key that refuses "sealed" for the whole act, or "" for none.
var sealed := ""
## The keys cast at least once this act, in first-cast order, without repeats.
var cast_keys := PackedStringArray()
## Buildings destroyed this mission, by BUILDING_ROLES.
var buildings_down := 0
## How many casts chained.
var chains := 0
## The Divine Surge has happened: the Temple's fall resets the cooldowns only once a mission.
var surged_once := false

## The five-part city health. Measured at most once a frame, and only after something changed it.
var stability: Stability
var won := false
## Which ending: "citadel", "escapes", "timeout", or "" while the mission runs.
var over_reason := ""

var _stability_dirty := true

## The mission being played (v0.08), its objectives -- decided in list order, see Objective -- and its director.
var mission: MissionDef
var objectives: Array[Objective] = []
var bonuses: Array[Objective] = []
var director: MissionDirector
## v0.11.2 (spec 4): the Lantern the bell's toll turns on a Lantern night (Mission sets it when the mission's `lantern` is not ""), else null.
## It sets clock_rate every frame, so a Rules with a Lantern cannot have a forced rate (a test forces the stage instead: lantern.burn()).
var lantern: LanternWatch
## The board's night (v0.11 M1): its Tier 5 Gaze, its wishes, and whether this act holds the win (Descent.holds()); null off
## the board.
var descent: Descent
## The main objective is done (v0.11 M1, spec §6), and the seconds into the act it was.
var main_done := false
var main_time := 0.0
## The god ascended (spec §6); or, caught after the main objective, why the night ended ("dawn", "bell", "gaze", ...).
var ascended := false
var caught := ""
## Where the last cast landed (v0.11 M1: the ascent rises over it); Vector2.INF before any.
var last_cast := Vector2.INF
## Whom the last refused whisper was meant for, while cast_refused is heard (v0.11 M5, the final review: a director names why that one
## shakes it off -- MissionDirector.refused_words()); null when the refusal named no one. A Variant: read it only while the signal runs.
var refused_who: Variant = null
## The objective that did the main objective, while the night is held.
var _main: Objective

## How a cast reaches the world: func(script: GDScript, ground: Vector2, extra: Dictionary) -> FxTimeline.
## Set in setup() to go through FxTimeline.cast; tests replace it so they need no effects.
var caster := Callable()

var _ctx: FxContext
var _env: EnvironmentField
var _field: EnemyField
var _crowd: Crowd
var _town: Town
## Seconds of cooldown left per slot.
var _cooldowns := PackedFloat32Array()
## The rate an authority's cooldown clocks run at (Veil: Evernight sets {"veil": 2.0} and erases it at dawn): authority -> rate, read by
## advance() for a cooldown already running and a new one alike. Never for a once-a-descent power (cooldown_of() >= ONCE_COOLDOWN).
var haste: Dictionary = {}
## A cooldown this long or longer is once a descent (The Swallowing Dark, Evernight): haste never touches it.
const ONCE_COOLDOWN := 999.0
## A caster's own pace (scripted play only; empty in the game): key -> the least seconds its slot rests after a cast, where that is
## longer than the power's cooldown. The scripted nights were recorded when Blight cooled for 36 s and keep that pace
## (tools/dev/behaviour_check.gd BOT_PACE): a player may always wait. Never for a once-a-descent power.
static var pace := {}
## The full cooldown of a slot whose last cast was in a mode with its own (cooldown_of() counts down from it): slot -> seconds.
var _mode_cooldown := {}
## The power now playing; no other can be cast until it finishes (busy_left()).
var _playing: FxTimeline
## One entry per cast that may still be credited: {"key", "fx", "at", "buildings", "kills", "chained", "until"}.
var _casts: Array[Dictionary] = []
## Seconds since the mission started, for the casts' grace window.
var _elapsed := 0.0
## The act's mission seconds: the sum of delta x clock_rate while the clock runs (mission_time()).
var _mission_elapsed := 0.0
## The crowd's counts when this act began (v0.09): an act counts from its own start; a single mission starts from 0.
var _escaped0 := 0
## The laws abolished for now (abolish()): law -> seconds left. And the Citadel's ward as it was, to put back.
var _abolished := {}
var _ward_budget := -1.0
var _citizens0 := 0
var _soldiers0 := 0


func setup(powers: PackedStringArray, ctx: FxContext, env: EnvironmentField, field: EnemyField, crowd: Crowd,
		town: Town, mission_def: MissionDef = null) -> Rules:
	loadout = powers
	mission = mission_def if mission_def != null else MissionBook.last_judgement()
	time_left = mission.clock
	objectives = mission.objectives()
	bonuses = mission.bonuses()
	_ctx = ctx
	_env = env
	_field = field
	_crowd = crowd
	_town = town
	# The ledger of bodies is always on (soldier duties: a beat pair finds bodies in every mission).
	if crowd.remains != null:
		crowd.remains.enabled = true
		crowd.remains.always = true
	# And the dusk ledger only when a Veil power is carried (the law of the Veil: the trigger is the power, not the god).
	if crowd.dusk != null:
		crowd.dusk.enabled = VeilRules.wants(loadout)
	_escaped0 = crowd.escaped_count
	_citizens0 = crowd.killed_citizens
	_soldiers0 = crowd.killed_soldiers
	_cooldowns.resize(loadout.size())
	_cooldowns.fill(0.0)
	caster = func(script: GDScript, ground: Vector2, extra: Dictionary) -> FxTimeline:
		return FxTimeline.cast(script, _ctx, ground, extra)
	stability = Stability.new().setup(_env)
	_env.structure_destroyed.connect(_on_structure_destroyed)
	_field.enemy_killed.connect(_on_killed)
	_crowd.escaped.connect(_on_escaped)
	if is_instance_valid(_town) and is_instance_valid(_town.citadel):
		_town.citadel.fallen.connect(_on_citadel_fallen)
		_town.citadel.health_changed.connect(_on_citadel_health)
	_env.structure_restored.connect(_on_structure_restored)
	stability.measure(_env, _crowd, _town.citadel)
	_stability_dirty = false
	for o in objectives + bonuses:
		o.begin(self)
	return self


func _process(delta: float) -> void:
	var t__ := BPX97.begin()
	_process__raw(delta)
	BPX97.add(&"p:rules", t__)


func _process__raw(delta: float) -> void:
	advance(delta)


## Drive the mission by hand (tests and scripted runs) or from _process.
func advance(delta: float) -> void:
	if finished:
		return
	if director != null and director.holds_time():
		# The Cube's plan holds the night (spec 5.1 item 5). FROZEN: time_left, _mission_elapsed, _elapsed, the cooldowns, Might,
		# _forget_old_casts, _step_abolished, the lantern's and descent's step, and the stability re-measure. STILL RUNS: director.step
		# (the Plan's own clock, growth and input live there) and _check_end (a win or loss judged in Plan still lands).
		director.step(delta)
		_check_end()
		return
	for i in _cooldowns.size():
		var was := _cooldowns[i]
		# Evernight (Veil): an authority's cooldown clocks may run faster (haste), never a once-a-descent one. No haste: as before.
		var step := delta
		if not haste.is_empty() and cooldown_of(i) < ONCE_COOLDOWN:
			step = delta * float(haste.get(PowerBook.authority_of(key(i)), 1.0))
		_cooldowns[i] = maxf(0.0, was - step)
		if was > 0.0 and _cooldowns[i] == 0.0:
			recharged.emit(i)
	if might != null:
		might.advance(delta)
	_elapsed += delta
	_forget_old_casts()
	_step_abolished(delta)
	if lantern != null:
		clock_rate = lantern.rate()  # v0.11.2: the Lantern's stage is the clock's rate
	if not is_abolished(LAW_CLOCK) and not free_play:
		time_left = maxf(0.0, time_left - delta * clock_rate)
		_mission_elapsed += delta * clock_rate
	if _stability_dirty:
		_stability_dirty = false
		stability.measure(_env, _crowd, _town.citadel)
		# Order breaks down in the town once stability has fallen this far (v0.04's last alarm stage).
		if stability.total() <= AlarmManager.COLLAPSE_STABILITY and is_instance_valid(_crowd):
			_crowd.order_collapses()
	if director != null:
		director.step(delta)
	if lantern != null:
		lantern.step(delta)  # v0.11.2: after the director, so a death or a cast it judged this frame is seen
	if descent != null:
		descent.step(self, delta)
	_check_end()


## Abolish a law of the mission for `seconds` (Abolition). LAW_CLOCK: the clock does not run, and time stands still
## in the town (Crowd.freeze()). LAW_ESCAPE: whoever
## escapes meanwhile is not counted against the act's limit. LAW_WARD: the Citadel's ward -- the cap on what it can
## lose in a second -- is gone. The law comes back by itself when the time is up.
func abolish(law: StringName, seconds: float) -> void:
	if not law in LAWS or seconds <= 0.0:
		return
	_abolished[law] = maxf(float(_abolished.get(law, 0.0)), seconds)
	if law == LAW_CLOCK and is_instance_valid(_crowd):
		_crowd.freeze(seconds)  # with no clock, time itself stands still in the town
	if law == LAW_WARD and _ward_budget < 0.0 and is_instance_valid(_town) and is_instance_valid(_town.citadel):
		_ward_budget = _town.citadel.budget_per_second
		_town.citadel.budget_per_second = WARD_GONE


func is_abolished(law: StringName) -> bool:
	return _abolished.has(law)


func _step_abolished(delta: float) -> void:
	var t__ := BPFrules.begin()
	_step_abolished__rules(delta)
	BPFrules.add(&"f:rules._step_abolished", t__)
	BPFrules.count(&"nf:rules._step_abolished")


func _step_abolished__rules(delta: float) -> void:
	for law: StringName in _abolished.keys():
		_abolished[law] = float(_abolished[law]) - delta
		if float(_abolished[law]) > 0.0:
			continue
		_abolished.erase(law)
		if law == LAW_WARD and _ward_budget >= 0.0:
			if is_instance_valid(_town) and is_instance_valid(_town.citadel):
				_town.citadel.budget_per_second = _ward_budget
			_ward_budget = -1.0


## The manifestation is cut short by `seconds` (the clergy's Banishing Rite, v0.05). The clock never goes below
## zero; the next advance() ends a mission it ran out on.
func lose_time(seconds: float) -> void:
	time_left = maxf(0.0, time_left - seconds)


## The clergy's Banishing Rite is complete: the clock loses the mission's rite_penalty (v0.09.1: 20 s in The Long Night's
## acts, BanishingRite.PENALTY elsewhere). Returns the seconds lost, for the banner.
func banish() -> float:
	var seconds := mission.rite_penalty if mission != null else BanishingRite.PENALTY
	lose_time(seconds)
	return seconds


## The mission's crowd and town, for its objectives and its director (v0.08).
func crowd() -> Crowd:
	return _crowd


func town() -> Town:
	return _town


## Citizens who reached an exit, and the people killed, since this act began (v0.09).
func escaped_this_act() -> int:
	return _crowd.escaped_count - _escaped0


func citizens_killed_this_act() -> int:
	return _crowd.killed_citizens - _citizens0


func soldiers_killed_this_act() -> int:
	return _crowd.killed_soldiers - _soldiers0


## The power in a slot, or an empty dictionary for a slot nothing was drafted into.
func power(slot: int) -> Dictionary:
	if slot < 0 or slot >= loadout.size():
		return {}
	return PowerBook.get_power(loadout[slot])


func key(slot: int) -> String:
	var p := power(slot)
	return String(p.get("key", ""))


## The ability level of the power in a slot, 1-5 (levels; 1 when none was set, for an empty slot too).
func level_of(slot: int) -> int:
	return clampi(int(levels.get(key(slot), 1)), 1, PowerBook.MAX_LEVEL)


## The slot's full cooldown in seconds at its ability level (what cooldown_left() counts down from); 0.0 for an empty slot.
func cooldown_of(slot: int) -> float:
	var p := power(slot)
	if p.is_empty():
		return 0.0
	if _mode_cooldown.has(slot):
		return float(_mode_cooldown[slot])
	return paced(String(p.key), PowerBook.cooldown(String(p.key), level_of(slot)))


## `cooldown` for `key`, or the caster's own pace where that is longer (pace; the game sets none).
static func paced(key: String, cooldown: float) -> float:
	return cooldown if cooldown >= ONCE_COOLDOWN else maxf(cooldown, float(pace.get(key, 0.0)))


func cooldown_left(slot: int) -> float:
	if slot < 0 or slot >= _cooldowns.size():
		return 0.0
	return _cooldowns[slot]


## Why this slot cannot cast right now, or "" when it can. The cooldown is named first: it is the wait the
## player can do nothing about, and the HUD shows its seconds.
func refusal(slot: int) -> String:
	if finished:
		return "over"
	if power(slot).is_empty():
		return "empty"
	if sealed != "" and key(slot) == sealed:
		return "sealed"
	if director != null and not director.casts_open():
		return "plan"
	if cooldown_left(slot) > 0.0:
		return "cooldown"
	if might != null and not free_play and not might.can_pay(might_cost(slot)):
		return "might"
	if busy_left() > 0.0:
		return "busy"
	return ""


## What the slot's power costs in Might at its ability level; 0 for an empty slot.
func might_cost(slot: int) -> int:
	if power(slot).is_empty():
		return 0
	return PowerBook.might(key(slot), level_of(slot))


## Seconds until the power now playing has finished (0 when none is): one cataclysm at a time, so a player cannot
## stack every power at once -- the town reads each one, and the frame keeps up. A lingering effect sets
## FxTimeline.busy to lock only while it is cast.
func busy_left() -> float:
	if not is_instance_valid(_playing) or _playing.finished:
		return 0.0
	var lock := _playing.busy if _playing.busy >= 0.0 else _playing.duration
	return maxf(lock - _playing.t, 0.0)


## Refuse a cast for the slot before it reaches cast() (v0.08: Targeting, when a Mind Whisper's press finds nobody, or
## v0.08.1 someone shaken).
func refuse(slot: int, reason: String, who: Variant = null) -> void:
	refused_who = who
	cast_refused.emit(slot, reason)


## What a power needs of the ground it is cast on: its mode's "needs", else the row's, else "". "body" is a remain within
## Remains.PICK_R (the row's "pick_r" where it has one); "soul" one whose soul is still near. A hidden remain counts only
## for a row with "reaches_hidden" (Walking Corpse, which walks it back out).
static func needs_of(key: String, mode: String) -> String:
	var row := PowerBook.get_power(key)
	for m: Dictionary in row.get("modes", []):
		if String(m.get("key", "")) == mode and m.has("needs"):
			return String(m.needs)
	return String(row.get("needs", ""))


## "no_dead" or "soul_gone" when the ground lacks the body the power needs, else "". Costs nothing: no cooldown is spent.
func body_refusal(key: String, mode: String, ground: Vector2) -> String:
	var row := PowerBook.get_power(key)
	return body_check(needs_of(key, mode), ground, bool(row.get("reaches_hidden", false)), float(row.get("pick_r", Remains.PICK_R)))


func body_check(needs: String, ground: Vector2, hidden_too := false, r := Remains.PICK_R) -> String:
	if needs == "" or _crowd == null or _crowd.remains == null:
		return ""
	var rem := _crowd.remains
	if needs == "body":
		return "" if rem.pick(ground, false, hidden_too, r) != null else "no_dead"
	if needs == "soul":
		if rem.pick(ground, true, false, r) != null:
			return ""
		return "soul_gone" if rem.pick(ground, false, false, r) != null else "no_dead"
	return ""


## Why a Veil cast of `key` at `ground` must be refused, else "" (ruling C2): Blight with neither a building nor a person in reach
## ("no_blight", BlightFx.refusal()), Dread of the Dark with no dark ground in reach ("no_dark", DreadOfTheDarkFx.refusal()). cast() asks it
## before any cooldown starts, so a refused cast spends none. The seam a test overrides to drive a refusal (ruling C17).
func veil_refusal(key: String, ground: Vector2, extra: Dictionary) -> String:
	if key == "blight":
		return BlightFx.refusal(self, ground)
	if key == "dread":
		return DreadOfTheDarkFx.refusal(_crowd, ground, bool(extra.get("dark", _crowd != null and _crowd.in_dark(ground))),
				int(extra.get("level", 1)))
	return ""


## Start the slot's cooldown and put its effect in the world. Returns the running effect, or
## null when the cast was refused (and when a test's caster hands nothing back).
func cast(slot: int, ground: Vector2, extra := {}) -> FxTimeline:
	var reason := refusal(slot)
	refused_who = null
	if reason != "":
		cast_refused.emit(slot, reason)
		return null
	var p := power(slot)
	var no_body := body_refusal(String(p.key), String(extra.get("mode", "")), ground)
	if no_body != "":
		cast_refused.emit(slot, no_body)
		return null
	if String(p.key) == "whisper":
		# Mind Whisper (v0.08) with no one to whisper to, or (v0.08.1) to someone still shaking the last one off, or an order with no
		# fair target: refused, and no cooldown starts.
		var not_heard := whisper_refusal(ground, extra)
		if not_heard != "":
			cast_refused.emit(slot, not_heard)
			return null
	if String(p.key) == "deathmark":
		# Death Mark on one already marked (the user's ruling, 2026-11-29): refused as Mind Whisper's recast is -- no Might, no cooldown, and
		# no one else marked. refused_who names him.
		var why_mark := DeathMarkFx.refusal(_field, ground)
		if why_mark != "":
			refused_who = DeathMarkFx.target_at(_field, ground)
			cast_refused.emit(slot, why_mark)
			return null
	if String(p.key) == "bound":
		# Bound in Law: a person at each click, within its REACH of each other -- else refused, and no cooldown starts.
		var why := BoundFx.refusal(_field, ground, extra.get("to", Vector2.INF),
				float(PowerBook.level_stat("bound", level_of(slot), "REACH", BoundFx.REACH)))
		if why != "":
			cast_refused.emit(slot, why)
			return null
	# The effect is told its level (god P1): on a copy, so the caller's dictionary is never changed. Ruin's ten read it.
	var told := extra.duplicate()
	if not told.has("level"):
		told["level"] = level_of(slot)
	# The law of the Veil: a Veil cast is told once, now, whether the ground under the click is dark -- its full size -- or lit (a key
	# already given wins: tests).
	if not told.has("dark") and _crowd != null and PowerBook.authority_of(String(p.key)) == "veil":
		told["dark"] = _crowd.in_dark(ground)
	# Whether a Veil cast is refused is judged on what the effect will be told: its dark ground and its level (Dread's light reach).
	var veil_why := veil_refusal(String(p.key), ground, told)
	if veil_why != "":
		cast_refused.emit(slot, veil_why)  # refused: no cooldown starts
		return null
	# A mission's own ground a power may not be aimed at (the War Field's Sanctified Ground, a ram too heavy to lift): refused before payment.
	var ground_why := director.cast_refusal(String(p.key), ground, told) if director != null else ""
	if ground_why != "":
		cast_refused.emit(slot, ground_why)
		return null
	if might != null and not free_play:
		might.pay(PowerBook.might(String(p.key), int(told.level)))  # the level the cooldown below uses, as the cast is told it
	if not cast_keys.has(String(p.key)):
		cast_keys.append(String(p.key))
	# The cooldown is the level's (a caller-set level counts); a row without a table keeps its own.
	_cooldowns[slot] = paced(String(p.key), PowerBook.cooldown(String(p.key), int(told.level)))
	# A mode that carries its own cooldown (Will-o'-Wisp's ENTHRALL) waits that instead; no mode, or one without, changes nothing.
	var own := PowerBook.mode_cooldown(String(p.key), String(told.get("mode", ""))) if told.has("mode") else -1.0
	if own >= 0.0:
		_cooldowns[slot] = own
		_mode_cooldown[slot] = own
	else:
		_mode_cooldown.erase(slot)
	if free_play:
		_cooldowns[slot] = 0.0
		_mode_cooldown.erase(slot)
	# The power's last cast still running, if it gives way to a new one (give_way(): Walking Corpse's walker lies down, R26).
	var before: FxTimeline = live_fx(String(p.key))
	if director != null:
		director.cast_begin(String(p.key), ground, told)
	var fx: FxTimeline = caster.call(load(String(p.path)) as GDScript, ground, told)
	if before != null and before != fx and is_instance_valid(before) and before.has_method("give_way"):
		before.give_way()
	_playing = fx
	_casts.append({"key": String(p.key), "fx": fx, "at": ground, "buildings": 0, "kills": 0, "chained": false,
		"until": _elapsed + CAST_GRACE})
	last_cast = ground
	cast_made.emit(slot, String(p.key), ground)
	return fx


## Whether the slot's power is running and would take a click as its own -- a live power's follow-up (Called Bolts, Procession,
## Second Word, Turn the Tide): the same test as recast(), without acting. What the preview asks to draw its edge as ready, and what
## turns the HUD card gold. The effect says so with can_follow_up().
func can_recast(slot: int) -> bool:
	if finished or busy_left() > 0.0:
		return false
	var fx: Variant = live_fx(key(slot)) if slot >= 0 else null
	return fx != null and fx.has_method("can_follow_up") and fx.can_follow_up()


## The click at `at` belongs to the running power in the slot (a live power's follow-up: Called Bolts, Procession, Second Word, Turn
## the Tide): `extra` (the mode the player has picked) goes to the effect's follow_up(at, extra), true if it took it, and recast_made
## is sent. False when no such power runs, or it cannot take one now (the run is over, or another power holds the busy lock, as cast()
## refuses them); the caller then casts as usual. Touches no cooldown and has no rng, so a scripted route may call it.
func recast(slot: int, at: Vector2, extra := {}) -> bool:
	if finished or busy_left() > 0.0:
		return false
	var fx: Variant = live_fx(key(slot)) if slot >= 0 else null
	if fx == null or not fx.has_method("follow_up"):
		return false
	# A follow-up through Mind Whisper's wheel that orders a person (no power does since Raise the Dead lost its possession, R3; the
	# hooks stay) is read as a whisper's cast is: someone who cannot hear it, or an order with no fair target, never reaches the effect.
	# One whose wheel turns on a subject of its own (follow_up_subject(), review R15: Walking Corpse's walker) orders no person: the
	# effect judges its orders itself.
	if fx.has_method("follow_up_wheel") and fx.follow_up_wheel() and not fx.has_method("follow_up_subject") \
			and whisper_refusal(at, extra) != "":
		return false
	if not fx.follow_up(at, extra):
		return false
	recast_made.emit(slot, key(slot), at)
	return true


## Why Mind Whisper's orders (its own cast, or a live effect's follow-up through its wheel) cannot be laid at `ground` with `extra`, or ""
## when they can: "nobody" (the extra's "target" cannot hear -- dead, indoors, a mind that resists -- and no one who can is under the
## press), "shaken" (v0.08.1: still shaking the last whisper off; refused_who names them), "foe" or "building" (the order wheel's attack
## or burn with no fair target). Changes nothing else.
func whisper_refusal(ground: Vector2, extra: Dictionary) -> String:
	var given: Variant = extra.get("target")
	var heard := is_instance_valid(given) and given is Person and (given as Person).is_alive() \
		and not (given as Person).inside and not (given as Person).resists_mind()
	var who: Person = (given as Person) if heard else MindWhisperFx.pick(_field, ground)
	if who == null:
		return "nobody"
	if who.shaken():
		refused_who = who
		return "shaken"
	if extra.has("order"):
		# The order wheel (god/whisper-wheel): an attack with no fair foe, or a burn with no fair building, is refused too.
		var order := String(extra.get("order"))
		if order == "attack" and not MindWhisperFx.foe_ok(who, extra.get("foe")):
			return "foe"
		if order == "burn" and not MindWhisperFx.building_ok(who, extra.get("building")):
			return "building"
	return ""


## The area the slot's live follow-up wants drawn as its preview (a Targeting.AREAS-shaped Dictionary), or {} for the power's own:
## the effect's follow_up_area(), when the slot can take a follow-up now.
func follow_up_area(slot: int) -> Dictionary:
	if not can_recast(slot):
		return {}
	var fx: Variant = live_fx(key(slot))
	if fx == null or not fx.has_method("follow_up_area"):
		return {}
	return fx.follow_up_area()


## The latest still-running effect cast for `key` (a valid one that has not finished), or null: what a twist that reaches into
## its live power reads (a follow-up). Only reads.
func live_fx(key: String) -> FxTimeline:
	for i in range(_casts.size() - 1, -1, -1):
		var c: Dictionary = _casts[i]
		if String(c.key) != key:
			continue
		var ref: Variant = c.fx
		if is_instance_valid(ref) and not (ref as FxTimeline).finished:
			return ref as FxTimeline
	return null


## The instance ids of the effects of this night's casts that still run, the oldest first. Only reads.
func running_fx() -> PackedInt64Array:
	var out := PackedInt64Array()
	for c in _casts:
		var ref: Variant = c.fx
		if is_instance_valid(ref) and not (ref as FxTimeline).finished:
			out.append((ref as FxTimeline).get_instance_id())
	return out


## The effect of the latest cast (god T1R): what a director reads of the power just cast (the mode of The Bell Lies, the people Leaving
## Is Prohibited bound). Null before any cast, or when the effect has been freed since. Only reads.
func last_fx() -> FxTimeline:
	if _casts.is_empty():
		return null
	var fx: Variant = _casts.back().fx
	return fx as FxTimeline if is_instance_valid(fx) else null


## The power key credited with this damage kind: among the casts still running, the one whose power deals it,
## latest first (spec §4.1). "" when nothing running claims it -- a building that falls to a stray fire after
## its cast is gone still counts, it just has nobody to chain for.
func credited_key(kind: StringName) -> String:
	var c := _credit(kind)
	return String(c.get("key", "")) if not c.is_empty() else ""


## The newest cast credited with `kind` whose point lies within `reach` of `at`; failing that, what _credit(kind) gives (Tier 2 plan 2, T5 M1:
## a death beside the first of two Dooms is judged over that doom's own patch). Only reads.
func credit_near(kind: StringName, at: Vector2, reach: float) -> Dictionary:
	for i in range(_casts.size() - 1, -1, -1):
		var c: Dictionary = _casts[i]
		if (POWER_KINDS.get(c.key, []) as Array).has(kind) and (c.at as Vector2).distance_to(at) <= reach:
			return c
	return _credit(kind)


func _credit(kind: StringName) -> Dictionary:
	for i in range(_casts.size() - 1, -1, -1):
		var c: Dictionary = _casts[i]
		var kinds: Array = POWER_KINDS.get(c.key, [])
		if kinds.has(kind):
			return c
	return {}


## Drop casts whose effect has finished and whose grace has run out, so a four-minute mission does not credit
## a kill to a volcano that went cold three minutes ago.
func _forget_old_casts() -> void:
	var t__ := BPFrules.begin()
	_forget_old_casts__rules()
	BPFrules.add(&"f:rules._forget_old_casts", t__)
	BPFrules.count(&"nf:rules._forget_old_casts")


func _forget_old_casts__rules() -> void:
	var keep: Array[Dictionary] = []
	for c in _casts:
		# Read untyped first: an effect can be freed without finishing (its layer cleared), and assigning a freed
		# object to a typed variable raises and aborts this loop -- after which old casts were never forgotten.
		var ref: Variant = c.fx
		var running: bool = is_instance_valid(ref) and not (ref as FxTimeline).finished
		if running or _elapsed < float(c.until):
			keep.append(c)
	_casts = keep


func _on_structure_destroyed(s: Structure, kind: StringName) -> void:
	_stability_dirty = true
	if not BUILDING_ROLES.has(s.role):
		return
	buildings_down += 1
	if s.role == &"temple" and not surged_once:
		# The Divine Surge (v0.08): the Temple's fall resets every cooldown, once.
		surged_once = true
		_cooldowns.fill(0.0)
		if might != null:
			might.refill()
		surged.emit()
		banner.emit("DIVINE SURGE")
	var c := _credit(kind)
	if c.is_empty():
		return
	c.buildings = int(c.buildings) + 1
	_check_chain(c)


## A gate or the bridge rebuilt (v0.05's engineers): the town's infrastructure is back.
func _on_structure_restored(_s: Structure) -> void:
	_stability_dirty = true


func _on_killed(_e: DummyEnemy, kind: StringName) -> void:
	_stability_dirty = true
	var c := _credit(kind)
	if c.is_empty():
		return
	c.kills = int(c.kills) + 1
	_check_chain(c)


func _on_citadel_fallen() -> void:
	banner.emit("THE CITADEL FALLS")


func _check_chain(c: Dictionary) -> void:
	if bool(c.chained) or (int(c.buildings) < CHAIN_BUILDINGS and int(c.kills) < CHAIN_KILLS):
		return
	c.chained = true
	chains += 1
	chained.emit(c.at)
	banner.emit("CHAIN!")


func _on_escaped(_p: Person) -> void:
	if is_abolished(LAW_ESCAPE):
		_escaped0 += 1  # not counted against the act
	_stability_dirty = true


func _on_citadel_health(_fraction: float) -> void:
	_stability_dirty = true


## The mission's primary objectives decide it, in their order (v0.08): the first DONE wins, the first FAILED loses.
## Last Judgement lists the Citadel first, so a city that falls on the last tick of the clock still counts. On the tier
## board (v0.11 M1, spec §6) the first DONE holds the night instead (_hold()), and from then on _check_caught() decides.
func _check_end() -> void:
	var t__ := BPFrules.begin()
	_check_end__rules()
	BPFrules.add(&"f:rules._check_end", t__)
	BPFrules.count(&"nf:rules._check_end")


func _check_end__rules() -> void:
	if finished or free_play:
		return
	if main_done:
		_check_caught()
		return
	for o in objectives:
		match o.check(self):
			Objective.Status.DONE:
				if descent != null and descent.holds(mission):
					_hold(o)
					return
				_finish(true, o.reason)
				return
			Objective.Status.FAILED:
				_finish(false, o.reason)
				return


## A board night's main objective is done (v0.11 M1, spec §6): its banner, and the night held open for the wishes.
func _hold(o: Objective) -> void:
	main_done = true
	main_time = _elapsed
	_main = o
	banner.emit(MAIN_BANNER)
	main_won.emit()


## After the main objective (spec §6): dawn, or any primary objective failing but the main one and a deadline on it, ends
## the night, the main win standing.
func _check_caught() -> void:
	if time_left <= 0.0:
		_catch("dawn")
		return
	for o in objectives:
		if o == _main or o.deadline:
			continue
		if o.check(self) == Objective.Status.FAILED:
			_catch(o.reason)
			return


func _catch(why: String) -> void:
	caught = why
	_finish(true, _main.reason)


## The god ascends (v0.11 M1, spec §6): a held night ends at once, won. False when there is nothing to ascend from.
func ascend() -> bool:
	if finished or not main_done:
		return false
	ascended = true
	_finish(true, _main.reason)
	return true


## Seconds since the act started (v0.11 M1: a board night's time to its main objective).
func elapsed() -> float:
	return _elapsed


## The act's mission seconds (v0.11.2): real time x clock_rate, summed while the clock runs -- not while Abolition stops it.
## (An EventTimeline keeps stepping through Abolition, as it always has, so a Lantern's own clocks use this and the strip's
## timeline may differ from it by the abolished seconds.)
func mission_time() -> float:
	return _mission_elapsed


## The loss warning (Discord idea "More Effect on Losing situation"): the soonest thing that ends the night if nobody interferes -- the
## director's threats(), the Lantern's own Heralds and a deadline on the main objective (an EventObjective's event: the market closing, the
## knights coming) -- as a NightThreat dictionary; {} for none, once the act is over, and in free play. Dawn is not one: the clock already
## pulses red in its last half minute, and on most nights it is the win. Only reads.
func threat() -> Dictionary:
	return NightThreat.soonest(threats())


## Every night-ending threat running now (threat()'s candidates, any order); none once the act is over, and in free play. Only reads.
func threats() -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	if finished or free_play:
		return all
	if is_instance_valid(director):
		all.append_array(director.threats())
	if lantern != null:
		all.append_array(lantern.threats())
	if not main_done:
		all.append_array(_deadline_threats())
	return all


## The main objective's deadlines still to come (EventObjective): what comes, and what to have done first.
func _deadline_threats() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var tl := director.timeline if is_instance_valid(director) else null
	if tl == null:
		return out
	for o in objectives:
		if o is EventObjective and tl.pending((o as EventObjective).event_id) and o.label != "":
			var id := (o as EventObjective).event_id
			if director.deadline_held(id):
				continue
			out.append(NightThreat.make(StringName("deadline_" + id), o.label.to_upper(), _first_task(), tl.seconds_to(id)))
	return out


## "TURN THE CROWD FIRST": the night's first objective that is a task of the player's (not the Gaze, a Herald, the clock or a deadline).
func _first_task() -> String:
	for o in objectives:
		if o is GazeObjective or o is HeraldObjective or o is ClockObjective or o is EventObjective or o.label == "":
			continue
		return "%s FIRST" % o.label.to_upper()
	return "ACT NOW"


## End the act now, as a tool or a test asks (v0.09); an act already over stays as it ended.
func force_end(win: bool, reason: String) -> void:
	if not finished:
		_finish(win, reason)


func _finish(win: bool, reason: String) -> void:
	finished = true
	won = win
	over_reason = reason
	over.emit(won, reason)


## The mission's points (spec §4.4). The victory bonus and the seconds left are a winner's only:
## a mission lost to the escape would otherwise pay the player for losing it quickly.
func score() -> int:
	var total := buildings_down * SCORE_PER_BUILDING + citizens_killed_this_act() * SCORE_PER_CITIZEN \
		+ soldiers_killed_this_act() * SCORE_PER_SOLDIER + chains * SCORE_PER_CHAIN
	if won:
		total += SCORE_WIN + int(roundf(time_left)) * SCORE_PER_SECOND
	return total


func rank() -> String:
	var s := score()
	for r: Array in RANKS:
		if s >= int(r[0]):
			return String(r[1])
	return "D"


## The results table: one line per scoring rule, with what it was worth. Milestone 4's Results screen draws
## these; Task 7 prints them at the end of a scripted run.
func stat_lines() -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	if won:
		lines.append({"label": "The city has fallen", "value": "", "points": SCORE_WIN})
		lines.append({"label": "Time left", "value": UiTheme.clock(time_left), "points": int(roundf(time_left)) * SCORE_PER_SECOND})
	lines.append({"label": "Buildings destroyed", "value": "%d" % buildings_down, "points": buildings_down * SCORE_PER_BUILDING})
	lines.append({"label": "Citizens killed", "value": "%d" % citizens_killed_this_act(), "points": citizens_killed_this_act() * SCORE_PER_CITIZEN})
	lines.append({"label": "Soldiers killed", "value": "%d" % soldiers_killed_this_act(), "points": soldiers_killed_this_act() * SCORE_PER_SOLDIER})
	lines.append({"label": "Citizens escaped", "value": "%d" % escaped_this_act(), "points": 0})
	lines.append({"label": "Chains", "value": "%d" % chains, "points": chains * SCORE_PER_CHAIN})
	return lines


## Everything the Results screen and the save need (v0.08): the mission, the ending, the time it took, the goal and
## each bonus as earned or not, a scored mission's score, rank and table, and the director's own report.
func result() -> Dictionary:
	var out := {"mission": mission.id, "won": won, "reason": over_reason, "time": _elapsed,
		"goal": {"label": mission.goal_label, "done": won}, "bonuses": []}
	for b in bonuses:
		out.bonuses.append({"label": b.label, "earned": won and b.check(self) != Objective.Status.FAILED})
	if mission.scored:
		out["score"] = score()
		out["rank"] = rank()
		out["lines"] = stat_lines()
	out["cast"] = cast_keys.duplicate()
	out["tolled"] = lantern != null and lantern.tolled  # v0.11.2: the campaign reads Night 1's bell from this, not from the loss
	if director != null:
		out.merge(director.report())
	return out


## Let the world go. A mission that is finished stops counting, and a restart never has two Rules adding up the
## same destroyed building -- freeing a node disconnects it eventually, but queue_free() is deferred and the
## overlap is a whole frame wide.
func teardown() -> void:
	if lantern != null:
		lantern.teardown()
		lantern = null
	if director != null:
		director._unhook_collapse()  # the base's own listener (t2review A): most directors' teardown() skips super
		director.teardown()
		director = null
		if is_instance_valid(_crowd):
			_crowd.clear_mission_hooks()
	if is_instance_valid(_env) and _env.structure_destroyed.is_connected(_on_structure_destroyed):
		_env.structure_destroyed.disconnect(_on_structure_destroyed)
	if is_instance_valid(_env) and _env.structure_restored.is_connected(_on_structure_restored):
		_env.structure_restored.disconnect(_on_structure_restored)
	if is_instance_valid(_field) and _field.enemy_killed.is_connected(_on_killed):
		_field.enemy_killed.disconnect(_on_killed)
	if is_instance_valid(_crowd) and _crowd.escaped.is_connected(_on_escaped):
		_crowd.escaped.disconnect(_on_escaped)
	if is_instance_valid(_town) and is_instance_valid(_town.citadel):
		if _town.citadel.fallen.is_connected(_on_citadel_fallen):
			_town.citadel.fallen.disconnect(_on_citadel_fallen)
		if _town.citadel.health_changed.is_connected(_on_citadel_health):
			_town.citadel.health_changed.disconnect(_on_citadel_health)
