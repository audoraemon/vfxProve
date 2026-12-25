class_name StarfallDirector
extends MissionDirector
## The Warning on the tier board (the Warning rework, spec 2): from 0:00 three watchmen stand at three posts, one star falls over the town (OMEN_AT), and
## each watchman sets off for the bellkeeper at his own time (STARS' first field), unless he has been stopped first. Each watchman is a WarningDirector
## of his own -- the post, the run, the relay, the unseen kill -- with the rework's flags on (holds_post, quiet_omen, dreams_stop, lead_key,
## bell_breaks, besides W1-W3): the stars' set-offs and the omen are in MISSION seconds (W-R13), so a toll brings the later ones sooner. The main
## objective (StarsObjective) is all three warnings stopped. v0.11.2: a Herald night -- the toll turns the Lantern, and the warning's carrier runs
## for the Temple (HeraldObjective loses the night only if one gets in); a blighted or fallen bell tower breaks the bell and buys time (W-R3).
## Each later runner starts nearer the bell (spec 8): the postern, the Main Gate, then the Side Gate.

## Each watchman: [seconds into the night he sets off (first guess), his post just inside his gate, the gate's name for the banner].
const STARS := [
	[20.0, Vector2(-5.75, 14.9), "THE POSTERN"],
	[40.0, Vector2(2.7, 14.5), "THE MAIN GATE"],
	[60.0, Vector2(14.5, 9.0), "THE SIDE GATE"],
]

## The quiet posts (spec 4, G3): the ring code lives in QuietRings; these are its numbers, kept here by their old names.
const QUIET_R := QuietRings.QUIET_R
const QUIET_MARGIN := QuietRings.QUIET_MARGIN

## Mission Talk: the moments talk_cast() reports and the roles it fills (&"witness" is not filled: a bystander is sought at the Temple's door).
const TALK_MOMENTS: Array[StringName] = [&"star", &"post", &"escorted", &"keeper", &"run", &"relay", &"told", &"tolled", &"herald",
	&"dreamt", &"one_stopped"]
const TALK_ROLES: Array[StringName] = [&"watchman", &"escort", &"keeper", &"runner", &"teller", &"herald", &"dreamer", &"witness"]

## Night-to-night variety in Aldermere (T1-R14, W-R17..W-R21), drawn once from NightVariety.of(crowd, "warning") in this order: the set-off schedule, the
## Main Gate's post, the Side Gate's post, where the bellkeeper starts. The postern's post never moves (its watchman holds the key: KEY_REACH of the postern).
## Every choice is vetted fair (tests/test_warning_variety.gd measures and prints it): the schedules keep the far-to-near order and the 20 s spacing; every
## post is walkable, inside the walls, its quiet ring clear of every other post's; with every keeper start, each run (post to keeper, the grid's road) stays
## within RUN_BAND of the default night's, and the broken bell still buys WarningDirector.BROKEN_GAIN from every post (so the Main Gate's post only moves
## east: west of the gate the Temple is too near); each keeper start is within KEEPER_NEAR of the tower's foot. A town whose overrides set its own star_falls
## (the Capital) draws nothing. Index 0 of each list is the default night.
const SCHEDULES := [[20.0, 40.0, 60.0], [16.0, 36.0, 56.0], [24.0, 44.0, 64.0]]
const MAIN_POSTS := [Vector2(2.7, 14.5), Vector2(4.0, 14.0), Vector2(5.0, 13.5)]
const SIDE_POSTS := [Vector2(14.5, 9.0), Vector2(14.0, 7.0), Vector2(14.0, 11.0)]
const KEEPER_STARTS := [Vector2(6.1, 1.3), Vector2(4.5, 1.0), Vector2(4.5, -1.0)]
const KEEPER_NAMES := ["the bell tower's foot", "the market lane", "the Temple side"]
## The vetting's bounds (the tests): each run within this share of the default night's, each keeper start this near the tower's foot.
const RUN_BAND := 0.15
const KEEPER_NEAR := 3.5
## A test sets the night's stream (NightVariety.fixed()); null draws from the crowd's night seed.
static var variety: NightVariety = null
## The Tier 2 gate (`--layout=<i>`, GOD_T2.force_layout): every draw of the night takes choice <i> of its list (0-2); -1 draws as usual.
static var forced_layout := -1

## Escorts at each watchman's side (Mission Cards §6.1): 0 at Tier 1, the profile's 1 at Tier 2 (ScaleBook, through MissionDef.tune). Each watchman has his
## own, standing beside him at his own gate from 0:00, so the escorts are spread over the three gates and one strike never clears them all.
var escorts_per_watchman := 0

## The mission second the one star falls over the town (first guess): each watchman looks up at it (STARE), then keeps his post.
const OMEN_AT := 1.0

## The town's posts and set-off times (v0.12, spec 1.5): seeded from the consts above, which are Aldermere's; a town's overrides replace them.
## (`stars` below is the list of warnings, so the schedule is `star_falls`.)
## The names a town's overrides may set (Overrides): the var above, which setup reads and never assigns.
const TOWN_VARS := ["star_falls"]
var star_falls: Array = STARS
## Aldermere's own schedule, kept to tell a town's own (its overrides replace star_falls) from the board's, which varies (_draw_layout()).
var _plain_falls: Array = STARS

## The night's drawn layout (indices into SCHEDULES, MAIN_POSTS, SIDE_POSTS, KEEPER_STARTS; [] where nothing was drawn, as in the Capital), where the
## bellkeeper starts (Vector2.INF: where the town left him) and its name.
var layout: Array = []
var keeper_start := Vector2.INF
var keeper_start_name := ""
## The layout has been drawn (once a night: before the wishes, else at setup); the bellkeeper this director holds at his start (a Variant: he may be freed).
var _drawn := false
var _keeper_held: Variant = null

## The three warnings, in the order they set off; each is set up on the first step (its `rules` is null until then).
var stars: Array[WarningDirector] = []
## Mission seconds into the night (v0.11.2: the schedule runs on the mission clock's rate; each warning's own run is real time).
var _clock := 0.0
## The one star has fallen (and each live watchman has looked up at it).
var _omen_done := false
## The warnings have been set up (the first step, after NightRules has made the town its own).
var _set_up := false
## The quiet rings round the three posts (G1), set up on the first step.
var _rings := QuietRings.new()
## The soldiers the rings hold (the rings' own record; the tests read it).
var _men: Dictionary:
	get:
		return _rings._men
var _folk: Dictionary:
	get:
		return _rings._folk
var _turned: Dictionary:
	get:
		return _rings._turned


func _begin() -> void:
	_draw_layout(crowd)
	for i in star_falls.size():
		var s: Array = star_falls[i]
		var w := WarningDirector.new()
		w.post = s[1]
		w.post_name = String(s[2])
		w.rework_reach = true  # (the Warning rework, W-R1) the new why_not reach, on the board only
		w.walls_stop = true  # (god T1R, spec 4.1) a carrier out of the walls, or one who reaches a keeper who heard ALL IS WELL, stops the warning
		w.lie_stops = true
		w.gate_keeps = true  # (god T1R fix round, D26) W3: a death just outside his gate draws the staring watchman out; the postern's has its key
		w.holds_post = true  # (the Warning rework, spec 3) he keeps his post until his set-off
		w.quiet_omen = true  # this director plays the one star
		w.dreams_stop = true  # a Discord on him at his post: he dreamt it
		w.lead_key = true  # K2: a whisper led through the postern's key
		w.bell_breaks = true  # W-R3: a blighted tower breaks the bell
		w.broken_said = i > 0  # (W-R16) THE BELL IS BROKEN shows once: only the first warning says it
		w.escort_count = escorts_per_watchman
		stars.append(w)


## Before the wishes are heard (Descent.reserve()): the night's layout, so wish_keepout() reads the drawn posts.
func before_wishes(c: Crowd) -> void:
	_draw_layout(c)


## The night's layout (T1-R14): one stream, four draws in a fixed order, once a night; nothing where the town set its own stars.
func _draw_layout(c: Crowd) -> void:
	if _drawn:
		return
	_drawn = true
	if star_falls != _plain_falls:
		return  # (a town's own posts and times, as the Capital's)
	var v := _variety(c)
	var sch := int(v.pick([0, 1, 2]))
	var m := int(v.pick([0, 1, 2]))
	var sd := int(v.pick([0, 1, 2]))
	var k := int(v.pick([0, 1, 2]))
	layout = [sch, m, sd, k]
	var times: Array = SCHEDULES[sch]
	var plain := _plain_falls
	star_falls = [
		[times[0], plain[0][1], plain[0][2]],  # (the postern's post never moves)
		[times[1], MAIN_POSTS[m], plain[1][2]],
		[times[2], SIDE_POSTS[sd], plain[2][2]],
	]
	keeper_start = KEEPER_STARTS[k]
	keeper_start_name = KEEPER_NAMES[k]


## The night's variety stream: a test's `variety`, a dev run's `--warning-variety=a,b,c,d` (forced picks; default off, never on a player's command line),
## else the crowd's night seed.
func _variety(c: Crowd) -> NightVariety:
	if variety != null:
		return variety
	var seed_value: int = c._seed if c != null else 0
	if forced_layout >= 0:
		return NightVariety.fixed([forced_layout, forced_layout, forced_layout, forced_layout], seed_value, "warning")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--warning-variety="):
			var picks: Array = []
			for x in arg.trim_prefix("--warning-variety=").split(","):
				picks.append(int(x))
			return NightVariety.fixed(picks, seed_value, "warning")
	return NightVariety.of(c, "warning")


## The bellkeeper is put at the drawn start before the first frame's walk and held there (as a watchman at his post) until the bell sends him; the
## rope's foot stays the tower's. Nothing when nothing was drawn, or with no keeper standing out of doors.
func _place_keeper() -> void:
	var bell := crowd.bell
	if keeper_start == Vector2.INF or bell == null or not _alive(bell.keeper) or bell.keeper.inside:
		return
	var k: Person = bell.keeper
	var at := _walkable(keeper_start)
	k.ground_pos = at
	k.anchor = at
	k._goal = Vector2.INF
	k._path = PackedVector2Array()
	k._target = at
	k.last_place = RoutineManager.Place.WORK
	k.stay_left = NightRules.HOLD_STAY
	_keeper_held = k


## Sets the warnings up on the first step, in STARS order, each leaving the others' people alone; then the one omen at OMEN_AT and each set-off at its time
## (mission seconds), for each watchman still at his post.
func step(delta: float) -> void:
	_clock += mission_delta(delta)
	if not _set_up:
		_set_up = true
		_place_keeper()
		for w in stars:
			if not w.warning_dead:
				w.reserved = _reserved_for(w)
				w.setup(rules, crowd, town, ctx, night)
		_open_rings()
		_appoint_escorts()
	for w in stars:
		if w.rules != null:
			w.step(delta)
	if not _omen_done and _clock >= OMEN_AT:
		_omen()
	for i in stars.size():
		if stars[i].at_post() and _clock >= float(star_falls[i][0]):
			stars[i].set_off()
	_say_broken()
	_rings.step(delta)


## Each set-up warning appoints its escorts (Mission Cards §6.1), once the rings are open: no soldier a ring holds, none another warning has taken.
func _appoint_escorts() -> void:
	if escorts_per_watchman <= 0:
		return
	for w in stars:
		if w.rules == null or w.warning_dead:
			continue
		var taken: Array = _rings._men.keys()
		for o in stars:
			taken.append_array(o.escorts)
		w.appoint_escorts(taken)


## The places the wishes may not pick a person from (spec 4, I9): each post's ring, with its margin. Read before setup(), so the posts are the raw spots.
func wish_keepout() -> Array[Vector3]:
	var raw: Array[Vector2] = []
	for st: Array in star_falls:
		raw.append(st[1])
	return QuietRings.keepout_of(raw)


## `p` is one of the men this director holds for a post (the moved soldiers and the gate checkers): no town duty takes him (_holds_soldier).
func busy(p: Person) -> bool:
	return _rings.busy(p) or _is_escort(p)


## `p` is one of the watchmen's escorts (Mission Cards §6.1).
func _is_escort(p: Variant) -> bool:
	for w in stars:
		if w.is_escort(p):
			return true
	return false


## The posts held now, by index: the watchman is at his post (not set off, not stopped). Only reads.
func posts_held() -> Array[int]:
	var out: Array[int] = []
	for i in stars.size():
		if stars[i].rules != null and stars[i].at_post():
			out.append(i)
	return out


## Spec 4 (G3), once, in the first step right after the three appointments (NightRules has run): the rings take their men (QuietRings.setup).
func _open_rings() -> void:
	var raw: Array[Vector2] = []
	for st: Array in star_falls:
		raw.append(st[1])
	_rings.held_by = posts_held
	_rings.is_mine = _is_watchman
	_rings.watcher_at = func(k: int) -> Vector2: return stars[k].watchman.ground_pos
	_rings.gate_checkers = true
	_rings.setup(self, raw)


## Whether `p` is one of the three watchmen, a messenger of a warning or a leaver (never moved or turned away).
func _is_watchman(p: Person) -> bool:
	for w in stars:
		if p == w.watchman or p == w.messenger or w.leaving.has(p) or w.is_escort(p):
			return true
	return false


## The one star over the Main Gate's post (the middle post), the banners, and each live watchman's look-up (his own `_omen()`, quiet).
func _omen() -> void:
	_omen_done = true
	var at := _walkable(star_falls[mini(1, star_falls.size() - 1)][1])
	if ctx != null:
		FxTimeline.cast(FallingStarFx, ctx, at + Vector2(0.0, 0.8))
	rules.banner.emit("A STAR FALLS OVER THE TOWN")
	rules.banner.emit(_stop_banner())
	for w in stars:
		if w.rules != null and not w.warning_dead and not w.omen_fallen:
			w._omen()


## The omen's second banner: what the player must do (one warning for each watchman). Virtual (the guided night has one).
func _stop_banner() -> String:
	return "STOP THE WARNINGS"


## THE BELL IS BROKEN, once (W-R16): the first warning says it in its own step; if it has been stopped by then (it never steps again), the director does.
func _say_broken() -> void:
	var w := stars[0]
	if w.rules != null and w.warning_dead and not w.broken_said and w.herald_night() and w.bell_broken():
		w.broken_said = true
		rules.banner.emit(WarningDirector.BROKEN_BANNER)


## Mission seconds until star `i`'s watchman sets off (never below 0): INF once he has set off or been stopped. Before the warnings are set up it is the
## schedule's. Only reads.
func sets_off_in(i: int) -> float:
	var w := stars[i]
	if w.warning_dead:
		return INF
	if w.rules != null and not w.at_post():
		return INF
	return maxf(0.0, float(star_falls[i][0]) - _clock)


## The seconds the task line counts: the soonest set-off still to come, else 0.
func step_seconds() -> float:
	var best := INF
	for i in stars.size():
		best = minf(best, sets_off_in(i))
	return best if best < INF else 0.0


## Who a star about to be set up must leave alone (v0.11 M1): this director's reserved people -- the wishers and wish
## targets -- and the watchman and messenger of every star already set up and still alive, so one kill never ends two.
func _reserved_for(next: WarningDirector) -> Array[Person]:
	var out: Array[Person] = reserved.duplicate()
	for w in stars:
		if w.rules != null:
			for p: Variant in w.leaving:  # (god T1R) a stopped carrier walking off the map is nobody's watchman
				if is_instance_valid(p) and not out.has(p):
					out.append(p as Person)
		if w == next or w.rules == null or w.warning_dead:
			continue
		# Variants: a runner killed on an earlier star may be freed by now (_alive() rules the same way).
		for p: Variant in [w.watchman, w.messenger]:
			if is_instance_valid(p) and not out.has(p):
				out.append(p as Person)
	return out


## How many warnings have been stopped (killed unseen with their messenger).
func stopped() -> int:
	var n := 0
	for w in stars:
		n += 1 if w.warning_dead else 0
	return n


## StarsObjective's count (v0.11 M3 final review): the warnings stopped, of the night's stars.
func stars_stopped() -> int:
	return stopped()


## StarsObjective's count (v0.11 M3 final review): one warning for each star.
func stars_total() -> int:
	return stars.size()


# --- Wish Rework (spec 9): read-only accessors for the Warning's wishes. None of them changes anything. ---

## Star `i`'s watchman, null before the warnings are set up (the first step), for none, or once his body is freed.
func watchman(i: int) -> Person:
	if i < 0 or i >= stars.size():
		return null
	return stars[i].watchman if is_instance_valid(stars[i].watchman) else null


## Star `i` has been set up (the first step has run), so its watchman is appointed, or the town had nobody for him.
func star_ready(i: int) -> bool:
	return i >= 0 and i < stars.size() and stars[i].rules != null


## Star `i`'s watchman still holds his post: not yet set off, not stopped (WarningDirector.at_post()).
func at_post(i: int) -> bool:
	return i >= 0 and i < stars.size() and stars[i].at_post()


## Star `i`'s warning is stopped (killed unseen with its messenger, dreamt, out of the walls or called off by the lie).
func star_stopped(i: int) -> bool:
	return i >= 0 and i < stars.size() and stars[i].rules != null and stars[i].warning_dead


## Star `i`'s warning has set off and still lives: it runs, a relay carries it or the keeper has it.
func star_running(i: int) -> bool:
	if i < 0 or i >= stars.size():
		return false
	var w := stars[i]
	return w.rules != null and not w.warning_dead and (w.phase == WarningDirector.Phase.RUN or w.phase == WarningDirector.Phase.DELIVERED)


## `p` carries a warning that lives now: a watchman at his post counts (his warning is his until he sets off or it is stopped), a runner, a relay's
## witness, the keeper who has it.
func carrying(p: Variant) -> bool:
	if not is_instance_valid(p):
		return false
	for w in stars:
		if w.rules != null and not w.warning_dead and w.phase != WarningDirector.Phase.OVER and w.messenger == p:
			return true
	return false


## `p` is alive and carries nothing: no longer held at a post, no warning in his hands (stopped, dreamt, handed on).
func released(p: Variant) -> bool:
	return WarningDirector._alive(p) and not carrying(p)


## The wishes' focus (Shared Wish Pool): every star's post, in star order.
func wish_focus() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in star_falls.size():
		out.append(post_of(i))
	return focus_clean(out)


## Where star `i`'s watchman keeps his post (walkable ground); Vector2.INF for no such star.
func post_of(i: int) -> Vector2:
	if i < 0 or i >= star_falls.size():
		return Vector2.INF
	return _walkable(star_falls[i][1])


## Everyone this director appointed: each warning's watchman and messenger, and the bellkeeper it holds at his start (Wish Rework C14). Empty
## until the first step appoints the watchmen; the wishes' fallback never takes one of them as a wisher.
func appointed() -> Array[Person]:
	var out: Array[Person] = []
	for w in stars:
		for p: Variant in [w.watchman, w.messenger]:
			if is_instance_valid(p) and not out.has(p):
				out.append(p as Person)
	for w in stars:
		for e in w.escorts:
			if is_instance_valid(e) and not out.has(e):
				out.append(e)
	if is_instance_valid(_keeper_held) and not out.has(_keeper_held):
		out.append(_keeper_held as Person)
	return out


## The warning that has set off and lives, the latest of them first (a watchman still at his post is not running); null for none.
func running() -> WarningDirector:
	for i in range(stars.size() - 1, -1, -1):
		var w := stars[i]
		if w.rules != null and not w.warning_dead and w.phase != WarningDirector.Phase.OVER and not w.at_post():
			return w
	return null


## The tags (spec 6.1), most important first: each live watchman's own -- "WATCHMAN - SETS OFF IN m:ss" until he sets off, then his carrier tag -- the
## bellkeeper and the bell tower once (not per warning), the Temple's door unless the Lantern draws its own, then the witnesses.
func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	var live: Array[WarningDirector] = []
	var herald := false
	var broken := false
	var running_to_keeper := false
	var keeper_carries := false
	for i in range(stars.size() - 1, -1, -1):
		var w := stars[i]
		if w.rules == null or w.warning_dead or w.phase == WarningDirector.Phase.OVER or not WarningDirector._alive(w.messenger):
			continue
		live.append(w)
		herald = herald or w.herald_open()
		broken = broken or w.bell_broken()
		running_to_keeper = running_to_keeper or w.phase == WarningDirector.Phase.RUN
		if w.crowd.bell != null and w.messenger == w.crowd.bell.keeper:
			keeper_carries = true
		if w.at_post():
			out.append(MapTag.person(w.messenger, WarningDirector.MARK_MESSENGER, "WATCHMAN - SETS OFF IN %s" % UiTheme.clock(sets_off_in(stars.find(w))), true))
		else:
			out.append_array(w.carrier_tags())
	var bell := crowd.bell
	if bell != null and not herald and not broken:
		var keeper: Person = bell.keeper if WarningDirector._alive(bell.keeper) else null
		if keeper != null and not keeper_carries and not keeper.inside and not live.is_empty():
			out.append(MapTag.person(keeper, WarningDirector.MARK_KEEPER, live[0]._keeper_label(), running_to_keeper))
		if is_instance_valid(bell.tower) and not bell.tower.destroyed and not live.is_empty():
			out.append(MapTag.place(bell.tower.center(), WarningDirector.MARK_WATCHED, "BELL TOWER", bell.tower.height, false))
	if rules.lantern == null or not rules.lantern.herald_running():
		out.append(MapTag.place(lantern_door(), LanternWatch.MARK_TEMPLE, "TEMPLE", 0.0, false))
	for w in live:
		out.append_array(w.witness_tags())
	for w in stars:
		if w.rules != null:
			out.append_array(w.escort_tags())
	return out


## The hint's phase (spec 6.2), the most urgent live warning first; never "": herald (a Herald runs), bell (the keeper carries it), relay (a witness does),
## running (a watchman has set off), broken (the bell is broken and only watchmen at their posts remain), else posts.
func hint_phase() -> String:
	var order := ["herald", "bell", "relay"]
	for ph: String in order:
		for w in stars:
			if w.rules != null and not w.warning_dead and w.hint_phase() == ph:
				return ph
	var posts := true
	var broken := false
	for w in stars:
		if w.rules == null or w.warning_dead or w.phase == WarningDirector.Phase.OVER:
			continue
		broken = broken or w.bell_broken()
		if not w.at_post():
			return "running"
	return "broken" if broken else "posts"


## Every phase hint_phase() can return (spec 6.2).
func hint_phases() -> PackedStringArray:
	return PackedStringArray(["herald", "bell", "relay", "running", "broken", "posts"])


## Mission clarity (spec 5.1, review focus 3): the banner of the first warning a cast reaches and will not stop -- unless the cast could stop
## any warning it reaches (the watchmen stand close: a kill that stops one is "" though it lands near another's carrier). A warning
## a kill has just stopped counts too: its carrier's body is where the kill fell. Then (W-R3, I6) Blight on the bell tower says what it does:
## TOLLED first, SOONER if any live warning would be sooner by the broken bell, else TIME. Only reads.
func why_not(key: String, at: Vector2) -> String:
	var text := ""
	for w in stars:
		if w.rules == null:
			continue
		var reach := w._carrier_reach(key, at)
		if reach == WarningDirector.Reach.MAYBE:
			return ""
		if reach == WarningDirector.Reach.NOT and text == "":
			text = WarningDirector.STOPS_BANNER
	var bell := _bell_why(key, at)
	if bell != "":
		return bell
	for w in stars:  # a spark that only lights a watchman: he runs burning (no cast that could stop a warning got here)
		if w.rules != null and w.carrier_burn_why(key, at) != "":
			return BURN_BANNER
	return text


## The honest banner for Blight on the tower, over every warning (each answers for its own carrier): TOLLED, else SOONER if any says so, else TIME; "" for none.
func _bell_why(key: String, at: Vector2) -> String:
	var text := ""
	for w in stars:
		if w.rules == null:
			continue
		var said := w.bell_why(key, at)
		if said == WarningDirector.BELL_TOLLED:
			return said
		if said == WarningDirector.BELL_SOONER or text == "":
			text = said
	return text


## The tour (spec 6.3): each post, the bellkeeper, then the Temple's door.
func tour() -> Array:
	var out := []
	for s: Array in star_falls:
		out.append([_walkable(s[1]), "%s's watchman. He sets off for the bellkeeper at %s." % [String(s[2]).capitalize(), UiTheme.clock(float(s[0]))]])
	var bell := crowd.bell
	if bell != null and _alive(bell.keeper):
		# (W-R22) a drawn start is named, and the camera rests where he will stand (the tour may run before the first step places him)
		var at := bell.keeper.ground_pos if keeper_start == Vector2.INF else _walkable(keeper_start)
		var where := "" if keeper_start_name == "" else ", at %s" % keeper_start_name
		out.append([at, "The bellkeeper%s. Warned, he rings the bell: the Lantern turns, and he runs for the Temple." % where])
	out.append([lantern_door(), "The Temple. A warning that reaches it loses the night."])
	return out


## The toll fell (v0.11.2, spec 4.6): every warning that is up hears of it (a Herald's errand is the Temple); a star yet to fall finds the
## Lantern already tolled when its watchman runs.
func on_toll() -> void:
	for w in stars:
		if w.rules != null:
			w.on_toll()


## `p` is the Herald of one of the warnings that are up (v0.11.2).
func claims_herald(p: Person) -> bool:
	for w in stars:
		if w.rules != null and w.claims_herald(p):
			return true
	return false


## One of the warnings runs for the Temple as a Herald (v0.11.2).
func herald_open() -> bool:
	for w in stars:
		if w.rules != null and w.herald_open():
			return true
	return false


## Loss warning: each of the stars' own threats (a Herald, a witness's word), its id numbered by the star it is, so a second one running is a
## new warning; then the base's.
func threats() -> Array[Dictionary]:
	var out := super()
	for i in stars.size():
		if stars[i].rules != null:
			out.append_array(NightThreat.suffixed(stars[i].threats(), str(i)))
	return out


## The soonest of the Heralds' arrivals, in mission seconds (v0.11.2).
func herald_eta() -> float:
	var best := INF
	for w in stars:
		if w.rules != null:
			best = minf(best, w.herald_eta())
	return best


## The results' report (v0.11 M1): the warnings stopped, the relays all three made, and how they were stopped (out, lie, dreamt).
func report() -> Dictionary:
	var relays := 0
	var out := 0
	var lies := 0
	var dreamt := 0
	for w in stars:
		relays += w.relays
		out += 1 if w.stopped_how == "out" else 0
		lies += 1 if w.stopped_how == "lie" else 0
		dreamt += 1 if w.stopped_how == "dreamt" else 0
	return {"stopped": stopped(), "relays": relays, "out": out, "lies": lies, "dreamt": dreamt}


func teardown() -> void:
	if _alive(_keeper_held):
		(_keeper_held as Person).stay_left = 0.0  # (no 999 s stay left behind)
	_keeper_held = null
	_rings.teardown()
	if crowd != null:
		crowd.wish_keepout = [] as Array[Vector3]
	for w in stars:
		if w.rules != null:
			w.teardown()


func talk_rows() -> Array:
	return WarningScenes.ROWS


## Mission Talk: who is who tonight and which of TALK_MOMENTS are true now. Read only; MissionTalk adds its own moments.
func talk_cast(cast: TalkCast) -> void:
	cast.near[&"witness"] = lantern_door()
	if not _set_up:
		return
	if _omen_done:
		cast.now[&"star"] = true
	for i in posts_held():
		var w := stars[i]
		cast.places.append(w.gate_spot)
		if _omen_done and _talk_there(w.watchman):
			cast.put(&"watchman", w.watchman)
			_talk_put(cast, &"escort", w.escorts)
	if cast.people.has(&"watchman"):
		cast.now[&"post"] = true
	if cast.people.has(&"escort"):
		cast.now[&"escorted"] = true
	_talk_stopped(cast)
	_talk_bell(cast)
	_talk_runners(cast)
	WarningDirector.talk_toll(self, cast, stars)
	WarningDirector.talk_bystanders(cast, &"runner", crowd.bell)


## The warnings stopped: a watchman who dreamt his, and the others still at their posts.
func _talk_stopped(cast: TalkCast) -> void:
	for w in stars:
		if not w.warning_dead:
			continue
		if cast.people.has(&"watchman"):
			cast.now[&"one_stopped"] = true
		if w.stopped_how == "dreamt" and _talk_there(w.watchman):
			cast.put(&"dreamer", w.watchman)
			cast.now[&"dreamt"] = true


## The town's own bellkeeper until the toll, and whoever told him. After the win a keeper who was told has no words: the one said then is
## that nobody came.
func _talk_bell(cast: TalkCast) -> void:
	if crowd.bell != null:
		cast.places.append(crowd.bell.foot)
	var told := false
	for w in stars:
		told = told or w.talk_told
		if w.phase == WarningDirector.Phase.DELIVERED and not w.heralding():
			cast.now[&"told"] = true
			if _talk_there(w.talk_teller):
				cast.put(&"teller", w.talk_teller)
	var keeper: Variant = stars[0]._town_keeper
	if (rules.lantern != null and rules.lantern.tolled) or not _talk_there(keeper):
		return
	if not (told and rules.main_done):
		cast.put(&"keeper", keeper)
	if not told:
		cast.now[&"keeper"] = true


## Whoever runs for the bell: not the keeper, not a Herald. Beside one who took the warning up from a man seen to fall, only such are
## runners, so no first watchman's words are said of a relay, or a relay's of him. An escort who took over from a man led away is neither.
func _talk_runners(cast: TalkCast) -> void:
	var first: Array = []
	var passed: Array = []
	var keeper: Variant = stars[0]._town_keeper
	for w in stars:
		if w.rules == null or w.phase != WarningDirector.Phase.RUN or w.herald_open() or w._drawn_to != Vector2.INF \
				or not _talk_there(w.messenger) or w.messenger == keeper:
			continue
		if w.relays == 0:
			first.append(w.messenger)
		elif w.relays > int(w.escort_replaced):
			passed.append(w.messenger)
	if not passed.is_empty():
		cast.now[&"relay"] = true
	elif not first.is_empty():
		cast.now[&"run"] = true
	for p: Person in (first if passed.is_empty() else passed):
		cast.put(&"runner", p)


## Where an info card's picture looks (Mission Info Panel): "watchman" (the first live warning's carrier, gold), "keeper" (blue), "tower" (red),
## "temple" (the Temple's mark). Only what the tags mark, under the tags' own conditions.
func info_spot(key: String) -> Dictionary:
	var live: Array[WarningDirector] = []
	var herald := false
	var broken := false
	var keeper_carries := false
	for w in stars:
		if w.rules == null or w.warning_dead or w.phase == WarningDirector.Phase.OVER or not WarningDirector._alive(w.messenger):
			continue
		live.append(w)
		herald = herald or w.herald_open()
		broken = broken or w.bell_broken()
		if w.crowd.bell != null and w.messenger == w.crowd.bell.keeper:
			keeper_carries = true
	var bell := crowd.bell
	match key:
		"watchman":
			if not live.is_empty():
				var p: Person = live[0].messenger
				return {"at": p.ground_pos, "people": [p], "color": WarningDirector.MARK_MESSENGER}
		"keeper":
			if bell != null and not herald and not broken and not live.is_empty() and not keeper_carries and WarningDirector._alive(bell.keeper) and not bell.keeper.inside:
				return {"at": bell.keeper.ground_pos, "people": [bell.keeper], "color": WarningDirector.MARK_KEEPER}
		"escort":
			for w in live:
				for e in w.escorts:
					if WarningDirector._alive(e) and not e.inside:
						return {"at": e.ground_pos, "people": [e], "color": WarningDirector.MARK_ESCORT}
		"tower":
			if bell != null and not herald and not broken and not live.is_empty() and is_instance_valid(bell.tower) and not bell.tower.destroyed:
				return {"at": bell.tower.center(), "people": [], "color": WarningDirector.MARK_WATCHED}
		"temple":
			if rules.lantern == null or not rules.lantern.herald_running():
				return {"at": lantern_door(), "people": [], "color": LanternWatch.MARK_TEMPLE}
		_:
			return super(key)
	return {}
