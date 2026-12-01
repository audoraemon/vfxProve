class_name VigilFlameDirector
extends MissionDirector
## The Vigil Flame (v0.10 M4, the Theft path's Night 2): Halcyon's eternal flame holds part of the power he gave the
## town, and a god cannot hold it: a mortal hand must take it.
## - The Vigil: the flame-bearer walks the six wayside shrines' route (Broken Lanterns' points; no shrines stand here)
##   with two acolytes, round and round at a solemn pace. The flame passes to an acolyte if he falls; with all three
##   dead the lantern lies where the last one fell.
## - Wren: at 0:50 a street urchin comes to watch the silver lantern. Whispered within SWAP_REACH of it, he takes hold
##   and swaps the real flame for a false one in SWAP_SECONDS. A Faithful other than the bearer (the one robbed) within
##   Crowd.day_witness() of him as it is done, not held by the god, sees it (Silent Doom's witness rule) and runs to the
##   Temple to report it (TempleReport); a report reaching the Temple fills Halcyon's Gaze. Left WREN_OWN_AFTER seconds
##   without a whisper, Wren tries the swap himself.
## - 1:30: a suspicious priest sends the Vigil straight back to the Temple -- but only while the flame is still in its
##   lantern; swapped before then, the Vigil keeps circling. The bearer reaching the Temple with the real flame keeps it,
##   and the night is lost.
## - The flame home: Wren carries it to Mira's shrine at the west forest edge; there it relights with the god's own
##   flame and the night is won. Wren dead, or dawn first, loses it. A death someone sees adds to the Gaze, and the bell's
##   toll adds LanternWatch.GAZE_TOLL to it and turns the Lantern (v0.11.2; it used to fill it).
## - Phase 2: from the swap until the flame is home, Halcyon's Searchlight (Searchlight, drawn by SearchlightFx) sweeps
##   out from the Temple's spire, in and out of the town and past its walls (up to Searchlight.FAR + POOL_R, 28 units):
##   one beam, a second 30 s on, a Will-o'-Wisp a decoy, and in the clock's last 20 s a beam stopping to search
##   at the latest noise (any cast but a whisper, any death). A beam touching Wren adds TOUCH_GAZE (two fill the Gaze);
##   a Faithful it touches stops and prays.

## Mira's shrine at the west forest edge, outside the west wall (ground units; moved to the nearest open ground), and how
## near Wren must bring the flame.
const MIRA_SHRINE := Vector2(-17.6, 5.0)
const SHRINE_REACH := 1.0
## The names a town's overrides may set (Overrides, v0.12): the town vars below, seeded from their consts; setup reads them and never assigns them.
## The Relic Run inherits both and reads neither.
const TOWN_VARS := ["route_spots", "mira_shrine"]
## How many Faithful there are besides the clergy (spec §4.1: about 20 devout citizens).
const FAITHFUL := 20
## The Vigil's solemn pace: the share of their own pace its three walk at. The bearer keeps BEARER_LEAD of his slowest
## acolyte's pace, so both keep beside him (each makes for his side again only every VigilRoute.TICK).
const VIGIL_PACE := 0.5
const BEARER_LEAD := 0.85
## 0:50 -- Wren comes to watch the lantern, keeping WATCH_DIST from it; left WREN_OWN_AFTER seconds without a whisper,
## he tries the swap himself. Both are mission seconds (v0.11.2: the Lantern's clock rate speeds them, a board stretch slows them; v0.11 M1:
## nothing of the player's can move until he comes, so no wait over 60 s).
const WREN_AT := 50.0
const WATCH_DIST := 3.0
const WREN_OWN_AFTER := 30.0
## The swap: begun within SWAP_REACH of the lantern (whispered there, or on his own try), it takes SWAP_SECONDS while
## Wren keeps within SWAP_HOLD of it on his duty; any farther, or Wren off his duty (frightened, held), breaks it.
const SWAP_REACH := 1.0
## A Wren drawn by a Wisp stands in its ring (up to WillOWisp.RING.y from the light, which may lie a step toward him from the lantern),
## so he takes hold when the lantern comes this near him (v0.11.1, spec §7.3: a lure is the god's hand as a whisper is).
const LURE_SWAP_REACH := 2.4
## While a drawn Wren closes on the lantern the swap holds for this much more (a held bearer still drifts).
const CLOSING_SLACK := 0.8
const SWAP_HOLD := 1.6
const SWAP_SECONDS := 3.0
## Wren with the flame walks carefully: the share of his own pace he keeps.
const WREN_PACE := 0.5
## 1:30 -- while the flame is still in its lantern, the route shortens, straight back to the Temple; the bearer within
## HOME_REACH of its door with the real flame keeps it. Swapped before then, the event is dropped.
const ROUTE_AT := 90.0
const HOME_REACH := 1.0
## Where the camera opens: by the Temple, where the Vigil sets out.
const CAMERA_AT := Vector2(1.5, -8.0)
## The marks: Wren, the real flame (in its lantern, or fallen), and Mira's shrine.
const MARK_WREN := Color("8fe0ff")
const MARK_FLAME := Color(0.95, 0.82, 0.42, 0.9)
const MARK_SHRINE := Color("ff9a3a")
## The red of the Temple's tag and of each witness's (v0.10 M6, spec §4.3).
const MARK_WATCHED := Color("c8342a")
## Seconds between the director's looks at Wren's errand.
const TICK := 0.5
## Minds Wren picks his errand up again from.
const RESUMABLE := [Person.Mind.CALM, Person.Mind.RECOVER, Person.Mind.OBSERVE, Person.Mind.REGROUP]
## A death someone sees adds this share of GazeMeter.SEEN_DEATH in this mission (FlameGaze): Task 7's lever, so the
## shared GazeMeter stays as Mira's House and Broken Lanterns have it.
const SEEN_DEATH_SCALE := 1.0
## Phase 2 (spec §4.1): a beam touching Wren adds TOUCH_GAZE, once each time he comes into the light (two fill the Gaze).
## A Faithful a beam touches stops and prays PRAY_SECONDS where he stands; on his duty within PRAY_REACH of that spot
## he prays, feeding the Gaze (GazeMeter.pray(), scaled by PRAYER_SCALE: Task 7's lever for this mission alone). The
## Vigil's walkers and report carriers never stop to pray.
const TOUCH_GAZE := GazeMeter.SEARCHLIGHT
const PRAY_SECONDS := 5.0
const PRAY_REACH := 0.6
const PRAYER_SCALE := 0.5
## Casts the light does not hear: a Mind Whisper speaks in the mind. (v0.11.1: nor a Wisp cast within WillOWisp.CHARGE_LURE_R of Wren, which draws him.)
const UNHEARD := ["whisper"]

## Where the Vigil's route runs (a town var; Broken Lanterns' shrine spots in Aldermere), and where Mira's shrine stands (a town var; MIRA_SHRINE).
var route_spots: Array = BrokenLanternsDirector.SHRINE_SPOTS
var mira_shrine: Vector2 = MIRA_SHRINE
var vigil: VigilRoute
var temple_door := Vector2.INF
## Mira's shrine, on open ground.
var shrine := Vector2.INF
var searchlight: Searchlight
var wren: Person
var appeared := false
## Wren has been whispered (he never tries on his own then), or is trying the swap himself.
var whispered := false
var attempting := false
## The swap under way, and its seconds left.
var swapping := false
var swap_left := 0.0
## A drawn Wren has begun the swap standing LURE_SWAP_REACH off and has yet to close to SWAP_HOLD (v0.11.1).
var _closing := false
## The real flame has left the lantern (Phase 2), and whether a Faithful saw it go.
var swapped := false
var swap_seen := false
## The flame is home at Mira's shrine (the win); the bearer kept it (a loss); nobody could be Wren (a loss).
var home := false
var kept := false
var no_wren := false
## The route has shortened: the Vigil is going home.
var homeward := false
## Where the real flame is while in its lantern: with its bearer, or where the last bearer fell.
var _lantern := Vector2.INF
var _appeared_at := 0.0
var _tick := 0.0
## Phase 2: how many times a beam has found Wren; the Faithful at prayer in the light -> [seconds left, where they
## kneel]; the bench's light, with no quarry (bench_beams()).
var touches := 0
var praying := {}
var benching := false
var _in_light := false
var _fx: SearchlightFx
## The Vigil's walkers' own paces, before VIGIL_PACE (v0.10 M5): one who saw the swap runs to the Temple at his own.
var _walk_pace := {}


func _begin() -> void:
	gaze = FlameGaze.new()
	temple_door = _walkable(Vector2(Places.rect(&"temple").get_center().x, Places.rect(&"temple").end.y + 0.6))
	shrine = _walkable(mira_shrine)
	searchlight = Searchlight.new().setup(Places.at(&"temple"))
	_choose_faithful(FAITHFUL)
	_start_vigil()
	crowd._field.enemy_killed.connect(_on_killed)
	_listen()
	timeline = _new_timeline()
	timeline.fired.connect(func(_id: String, label: String) -> void: rules.banner.emit(label.to_upper()))
	timeline.add(WREN_AT / stretch, "wren", "A boy watches the lantern", _wren_comes)  # (mission seconds: a board stretches the timeline's)
	# Once the flame is gone, the suspicious priest has nothing to bring home (v0.10 M5).
	timeline.add(ROUTE_AT, "route", "The route shortens", _route_home, func() -> bool: return vigil != null and vigil.active and not swapped)
	_add_events()
	rules.banner.emit("STEAL HALCYON'S FLAME")


## The flame-bearer and his two acolytes are the clergy nearest the Temple's door (else any Faithful). They walk the six
## shrines' route round and round at VIGIL_PACE, the flame passing on if the bearer falls.
func _start_vigil() -> void:
	var walkers := _vigil_walkers(faithful.duplicate(), temple_door)
	if walkers.is_empty():
		return
	var route := PackedVector2Array()
	for spot: Vector2 in route_spots:
		route.append(_walkable(_walkable(spot) + BrokenLanternsDirector.RELIGHT_OFF))
	var acolytes: Array[Person] = []
	acolytes.assign(walkers.slice(1))
	vigil = VigilRoute.new().setup(route, walkers[0], acolytes)
	vigil.loop = true
	vigil.pass_flame = true
	vigil.busy = _carrying
	vigil.flame_passed.connect(_on_flame_passed)
	for p in vigil.walkers():
		_walk_pace[p] = p.pace
		p.pace *= VIGIL_PACE
	_pace_bearer()
	vigil.start()
	_lantern = vigil.bearer.ground_pos
	_sound(&"msn_chant", vigil.bearer.ground_pos)


## The bearer keeps BEARER_LEAD of his slowest living acolyte's pace; an acolyte taking the flame up keeps to the same rule
## for the one left, so the Vigil stays together to the end. One carrying a report to the Temple (the swap's seer, taking
## the flame up on the road) is off the Vigil, and runs at the pace he has (v0.10 M5).
func _pace_bearer() -> void:
	if _carrying(vigil.bearer):
		return
	for a in vigil.acolytes:
		if _alive(a):
			vigil.bearer.pace = minf(vigil.bearer.pace, a.pace * BEARER_LEAD)


func _on_flame_passed(_to: Person) -> void:
	_pace_bearer()
	if not swapped:
		rules.banner.emit("AN ACOLYTE TAKES UP THE FLAME")  # after the swap it is a false flame (v0.10 M5)


func step(delta: float) -> void:
	timeline.step(delta)
	gaze.judge_deaths(crowd)
	if vigil != null:
		vigil.step(delta)
		if vigil.active and _alive(vigil.bearer):
			_lantern = vigil.bearer.ground_pos
	_step_reports(delta)
	if not swapped:
		_home_check()
		_swap_step(delta)
	_wren_step(delta)
	_phase2_step(delta)


func _on_killed(e: DummyEnemy, _kind: StringName) -> void:
	gaze.note_death(e.ground_pos)
	for r in reports:
		r.on_killed(e)
	_noise(e.ground_pos)


## 0:50 -- the living lay citizen nearest the lantern who is not of the Faith becomes Wren and comes to watch it. With
## nobody left to be him, the night is lost.
func _wren_comes() -> void:
	var lay: Array[Person] = []
	var clergy: Array[Person] = []
	_sort_citizens(clergy, lay)
	for p in lay:
		if faithful.has(p) or _on_lanterns_errand(p):
			continue
		if wren == null or p.ground_pos.distance_to(_lantern) < wren.ground_pos.distance_to(_lantern):
			wren = p
	if wren == null:
		no_wren = true
		return
	appeared = true
	wren.answers_lure = true  # v0.11.1: a Wisp within WillOWisp.CHARGE_LURE_R of him draws him from his duty
	_appeared_at = timeline.elapsed()
	_tick = 0.0
	_say("wren")


## 1:30 -- a suspicious priest sends the Vigil straight back to the Temple, but only while the flame is still in its
## lantern: the event's guard (see _begin()) lets it fire only with the Vigil still walking and the flame not yet swapped,
## and a swap before 1:30 drops it for good.
func _route_home() -> void:
	homeward = true
	vigil.shorten_to(temple_door)


## The route shortened, the bearer at the Temple's door with the real flame keeps it: the night is lost.
func _home_check() -> void:
	if not homeward or vigil == null or not _alive(vigil.bearer):
		return
	if vigil.bearer.ground_pos.distance_to(temple_door) <= HOME_REACH:
		if not kept:
			_sound(&"msn_door", temple_door)
		kept = true


## The swap: begun when Wren, whispered there or on his own try, comes within SWAP_REACH of the lantern. It runs while
## he keeps within SWAP_HOLD of it on his duty (keeping pace with the bearer), and is broken otherwise.
func _swap_step(delta: float) -> void:
	if not appeared or not _alive(wren) or wren.inside or _lantern == Vector2.INF:
		swapping = false
		return
	var gap := wren.ground_pos.distance_to(_lantern)
	if not swapping:
		# drawn to the lantern: staring within reach of it, and (while he walks to his place in the ring) the place is within reach of it
		var drawn := _lured() and gap <= LURE_SWAP_REACH and (not wren.has_goal() or wren.goal().distance_to(_lantern) <= LURE_SWAP_REACH)
		if (gap <= SWAP_REACH and (wren.mind == Person.Mind.WHISPERED or attempting)) or drawn:
			whispered = whispered or wren.mind == Person.Mind.WHISPERED or drawn
			swapping = true
			swap_left = SWAP_SECONDS
			_closing = drawn
			wren.go_duty(_lantern)
		return
	# (v0.11.1) a drawn Wren stood up to LURE_SWAP_REACH away: he closes to SWAP_HOLD first, and the seconds count from then.
	if _closing and gap <= SWAP_HOLD:
		_closing = false
	if gap > (LURE_SWAP_REACH + CLOSING_SLACK if _closing else SWAP_HOLD) or wren.mind != Person.Mind.DUTY:
		swapping = false
		_closing = false
		return
	if wren.anchor.distance_to(_lantern) > 0.3:
		wren.go_duty(_lantern)
	if _closing:
		return
	swap_left -= delta
	if swap_left <= 0.0:
		_swap()


## The real flame leaves the lantern: Wren has it, and a false one burns in its place. A Faithful who saw it (Silent
## Doom's witness rule, the bearer aside) runs to the Temple. Phase 2 begins either way.
func _swap() -> void:
	swapping = false
	swapped = true
	var seer := faithful_seeing(wren.ground_pos, Crowd.day_witness(), vigil.bearer if vigil != null else null, wren)
	if seer != null:
		swap_seen = true
		if _walk_pace.has(seer):
			seer.pace = float(_walk_pace[seer])  # off the Vigil, he runs at his own pace (v0.10 M5)
		_report(seer, temple_door)
	rules.banner.emit("THE FLAME IS TAKEN")
	_sound(&"msn_lock", wren.ground_pos)
	wren.pace *= WREN_PACE
	wren.go_duty(shrine)
	_tick = TICK
	_phase2_begin()


## Wren's errand, looked at every TICK: to watch the lantern, to try for it himself, or to carry the flame to Mira's
## shrine. A whisper is the god's: he is left to it, and picks his errand up again once back on his feet.
func _wren_step(delta: float) -> void:
	if not appeared or not _alive(wren) or home:
		return
	if wren.mind == Person.Mind.WHISPERED or _lured():
		whispered = true  # (v0.11.1: a lure is the god's hand like a whisper -- he is left to it and picks his errand up after)
	if swapped and not wren.inside and wren.ground_pos.distance_to(shrine) <= SHRINE_REACH:
		_flame_home()
		return
	if not swapped and not whispered and not attempting and (timeline.elapsed() - _appeared_at) * stretch >= WREN_OWN_AFTER:
		attempting = true
		_tick = 0.0
		rules.banner.emit("THE BOY TRIES FOR THE LANTERN")
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = TICK
	if swapping or wren.inside or _lured() or not (wren.mind == Person.Mind.DUTY or wren.mind in RESUMABLE):
		return
	var goal := _wren_goal()
	if wren.mind != Person.Mind.DUTY or wren.anchor.distance_to(goal) > 0.3:
		wren.go_duty(goal)


## Wren is the Vigil's own errand (v0.11.2): the Lantern-Bearer and his escorts are never picked from him.
func busy(p: Person) -> bool:
	return p == wren


## Nobody on the Lantern's errand is eligible for this night's own work (v0.11.2): not a relief warden, not new hands for the cart (the Bearer's
## file walks past the watch-houses), not Wren.
func _eligible(p: Variant) -> bool:
	return super(p) and not _on_lanterns_errand(p)


## `p` walks the Lantern's errand (the Bearer or an escort, LanternWatch.has_errand()): not Wren, and not at prayer.
func _on_lanterns_errand(p: Variant) -> bool:
	return rules != null and rules.lantern != null and rules.lantern.has_errand(p)


## Wren is staring at a Wisp's light (v0.11.1): the god's hand is on him, and the director leaves him to it.
func _lured() -> bool:
	return appeared and _alive(wren) and wren.mind == Person.Mind.OBSERVE and wren.held_by_god()


## Where Wren is making for: Mira's shrine with the flame; else the lantern on his own try; else a place WATCH_DIST from
## the lantern on his side of it.
func _wren_goal() -> Vector2:
	if swapped:
		return shrine
	if _lantern == Vector2.INF:
		return wren.ground_pos
	if attempting:
		return _lantern
	var away := wren.ground_pos - _lantern
	var dir := away.normalized() if away.length() > 0.01 else Vector2.DOWN
	return _walkable(_lantern + dir * WATCH_DIST)


## The flame reaches Mira's shrine: it relights with the god's own flame (the win), and the light dies.
func _flame_home() -> void:
	home = true
	rules.banner.emit("MIRA'S SHRINE BURNS AGAIN")
	_sound(&"msn_relight", shrine)
	_sound(&"msn_light_out", searchlight.spire)
	if wren.mind == Person.Mind.DUTY:
		wren.leave_shelter(false)
	_phase2_end()


## Where the real flame is: with Wren once swapped; else in its lantern (with its bearer, or where the last bearer
## fell); Vector2.INF when it is nowhere (Wren dead with it, or no Vigil at all).
func flame_at() -> Vector2:
	if swapped:
		return wren.ground_pos if _alive(wren) else Vector2.INF
	return _lantern


## Wren is gone: dead once he came, or nobody could be him.
func wren_lost() -> bool:
	return no_wren or (appeared and not _alive(wren))


## The tags (v0.10 M6, spec §4.3), the most important first:
## - Wren, from his coming until the flame is home;
## - the real flame while it is still in its lantern: on its living bearer wherever he walks now (the director does not
##   step during the intro, so `_lantern` would lag behind him), else where the last bearer fell;
## - Mira's shrine;
## - all of those pointed at from the edge;
## - the Temple while the Vigil takes the real flame home (going_home());
## - while Wren may yet be seen taking the flame, a red diamond on each Faithful near enough to see him (never the
##   bearer, who is robbed).
func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	var with_us := appeared and _alive(wren) and not wren.inside
	if with_us and not home:
		out.append(MapTag.person(wren, MARK_WREN, _wren_label(), true))
	if not swapped:
		var flame := vigil.bearer.ground_pos if vigil != null and vigil.active and _alive(vigil.bearer) else _lantern
		if flame != Vector2.INF:
			out.append(MapTag.person(flame, MARK_FLAME, "HALCYON'S FLAME", true))
	out.append(MapTag.place(shrine, MARK_SHRINE, "MIRA'S SHRINE"))
	if going_home():
		out.append(MapTag.place(temple_door, MARK_WATCHED, "TEMPLE"))
	if with_us and not swapped:
		for f in watchers(wren.ground_pos, Crowd.day_witness(), vigil.bearer if vigil != null else null, wren):
			out.append(MapTag.person(f, MARK_WATCHED))
	return out


## Wren's tag's words (final review M7): until the swap, with no whisper or lure on him, the seconds left before he tries for the lantern
## himself (WREN_OWN_AFTER), counted down like the strip; else his name.
func _wren_label() -> String:
	if swapped or whispered or attempting:
		return "WREN"
	return "WREN - TRIES THE LANTERN %s" % UiTheme.clock(maxf(WREN_OWN_AFTER - (timeline.elapsed() - _appeared_at) * stretch, 0.0))


## The Vigil is taking the real flame home (v0.10 M6): the route has shortened, the flame is still in its lantern, and a
## living bearer still carries it -- once the whole Vigil has fallen, nobody is going home.
func going_home() -> bool:
	return homeward and not swapped and vigil != null and vigil.active and _alive(vigil.bearer)


## Loss warning: the bearer taking the real flame home (FlameObjective: kept, the night is lost), `flame_home` at home_eta(); and the
## prayers under way filling a Gaze that loses the night (`prayer`, prayer_eta()). Only reads.
func threats() -> Array[Dictionary]:
	var out := super()
	if kept or wren_lost():
		return out
	var eta := home_eta()
	if eta < INF:
		out.append(NightThreat.make(&"flame_home", _home_title(), _home_act(), eta, vigil.bearer.ground_pos))
	var pray := prayer_eta()
	if pray < INF:
		out.append(NightThreat.make(&"prayer", "THEIR PRAYER FILLS HALCYON'S GAZE", "BREAK THEIR PRAYER", pray, _prayer_at()))
	return out


## Virtual: the loss warning's words for the flame (The Relic Run's relic) reaching where it is kept.
func _home_title() -> String:
	return "THE FLAME GOES HOME"


func _home_act() -> String:
	return "TAKE THE FLAME"


## Virtual: mission seconds until the bearer carries the real flame within HOME_REACH of the Temple's door (_home_check()): his walk there at
## the pace he goes now (by his detour, if he is turned aside); INF until the route has turned home, once swapped, while he carries a report
## (the walk waits for him) or is held off it. Only reads.
func home_eta() -> float:
	if not going_home() or not _walks_on():
		return INF
	return maxf(_route_left(temple_door) - HOME_REACH / maxf(vigil.bearer.walk_speed, 0.05), 0.0) * mission_delta(1.0)


## The Vigil's bearer walks his route now: on his duty, not held by what the route waits for (VigilRoute.busy).
func _walks_on() -> bool:
	var b := vigil.bearer
	return not b.inside and b.mind == Person.Mind.DUTY and not (vigil.busy.is_valid() and bool(vigil.busy.call(b)))


## Real seconds for the bearer to walk to his goal now (VigilRoute.goal()), then to `to` by the road; at his pace now.
func _route_left(to: Vector2) -> float:
	var b := vigil.bearer
	var at := vigil.goal()
	var t := walk_left(b, at)
	if at.distance_to(to) > 0.01:
		t += road_len(at, to) / maxf(b.walk_speed, 0.05)
	return t


## Mission seconds until the prayers under way fill the Gaze (GazeMeter.pray(): each kneeler adds PRAYER_PER_SECOND, PRAYER_CAP in all,
## times PRAYER_SCALE, for the PRAY_SECONDS each has left), on a night whose full Gaze loses it; INF when they end first. Prayers a beam has
## not begun yet are not counted. Only reads.
func prayer_eta() -> float:
	if not _gaze_loses():
		return INF
	var left: Array[float] = []
	for k: Variant in praying.keys():
		if not _alive(k):
			continue
		var p := k as Person
		if not p.inside and p.mind == Person.Mind.DUTY and p.ground_pos.distance_to(praying[k][1]) <= PRAY_REACH:
			left.append(maxf(float(praying[k][0]), 0.0))
	left.sort()
	var need := GazeMeter.FULL - gaze.value
	var t := 0.0
	for i in left.size():
		var rate := minf(float(left.size() - i) * GazeMeter.PRAYER_PER_SECOND, GazeMeter.PRAYER_CAP) * PRAYER_SCALE
		var gain := rate * (left[i] - t)
		if gain >= need:
			return (t + need / rate) * mission_delta(1.0)
		need -= gain
		t = left[i]
	return INF


## Where a prayer under way kneels (the warning's point).
func _prayer_at() -> Vector2:
	for k: Variant in praying.keys():
		return praying[k][1]
	return Vector2.INF


## Virtual (v0.11 M5): the HUD's line for the main objective in place of FlameObjective's own ("" keeps its own): The Relic Run's
## "The relic: Pip at the lock".
func hud_line() -> String:
	return ""


## The hint's phase (v0.10 M6, spec §4.3): "carry" once the flame is swapped, else "homeward" while the Vigil goes home
## (going_home()), else "wren" once he has come; "" before.
func hint_phase() -> String:
	if swapped:
		return "carry"
	if going_home():
		return "homeward"
	return "wren" if appeared else ""


## Every phase hint_phase() can return (Mission clarity, spec 6.1).
func hint_phases() -> PackedStringArray:
	return PackedStringArray(["", "carry", "homeward", "wren"])


## Seconds to Wren's coming, in mission seconds (Mission clarity, spec 5.6): the "" step counts it down; 0 once he has come.
func hint_seconds() -> float:
	return timeline.seconds_to("wren") if timeline != null and not appeared else 0.0


const WHY_SEEN := "AN ACOLYTE (RED) WOULD SEE"
const WHY_ONLY_WREN := "ONLY WREN (BLUE) CAN TAKE IT"


## Mission clarity (spec 5.6): a Lead that takes someone but Wren to the lantern, or Wren to it while an unheld Faithful (the bearer aside) stands
## within sight of it. The destination is the whispered one's goal. Only reads.
func why_not(key: String, at: Vector2) -> String:
	if swapped or home or crowd == null or _lantern == Vector2.INF or not "lead" in MissionVerbs.verbs_of(key):
		return ""
	var w := _whispered_at(at)
	if w == null or (w.goal() if w.has_goal() else w.ground_pos).distance_to(_lantern) > SWAP_REACH + 0.5:  # (one already standing there has no goal)
		return ""
	if w != wren:
		return WHY_ONLY_WREN
	var seer := faithful_seeing(_lantern, Crowd.day_witness(), vigil.bearer if vigil != null else null, wren)
	return WHY_SEEN if seer != null else ""


## The tour (v0.10 M6, spec §5): the flame on its bearer, Mira's shrine, the Temple.
func tour() -> Array:
	var out := []
	if vigil != null and _alive(vigil.bearer):
		out.append([vigil.bearer.ground_pos, "Halcyon's flame, carried by the Vigil."])
	if shrine != Vector2.INF:
		out.append([shrine, "Mira's shrine. The flame must come here."])
	if temple_door != Vector2.INF:
		out.append([temple_door, "The Temple. The flame must not go home."])
	return out


func report() -> Dictionary:
	return {"swapped": swapped, "seen": swap_seen, "reports": reports_started, "home": home, "touches": touches}


func teardown() -> void:
	_unhook_kills(_on_killed)
	if is_instance_valid(rules) and rules.cast_made.is_connected(_on_cast):
		rules.cast_made.disconnect(_on_cast)
	_phase2_end()
	if is_instance_valid(_fx):
		_fx.end_now()
	_fx = null
	if ctx != null and ctx.impact != null:
		ctx.impact.dim(0.0, 4.0)
	vigil = null
	timeline = null


func _listen() -> void:
	rules.cast_made.connect(_on_cast)


## The strip's search: in the clock's last Searchlight.SEARCH_LAST seconds, while the light is awake (v0.11 M1: in the
## timeline's own seconds, which a board mission stretches).
func _add_events() -> void:
	timeline.add(maxf(rules.time_left - Searchlight.SEARCH_LAST, 0.0) / stretch, "search", "The light searches", Callable(),
		func() -> bool: return searchlight.on)


## The real flame leaves the lantern: the spire flares and the Searchlight wakes, one beam.
func _phase2_begin() -> void:
	searchlight.light()
	rules.banner.emit("THE SPIRE FLARES")
	_say("light")
	_show_light()


func _phase2_step(delta: float) -> void:
	if not searchlight.on:
		return
	var had := searchlight.beams()
	searchlight.step(delta, rules.time_left)
	if searchlight.beams() > had:
		rules.banner.emit("A SECOND BEAM")
	if benching:
		return
	_touch()
	_pray(delta)


## A noise at `at` (any cast but a whisper, any death): where a searching beam stops in the clock's last seconds.
func _noise(at: Vector2) -> void:
	searchlight.hear(at)


## The light put out (the flame home, or the director let go): the beams die, the Faithful at prayer get up, and the
## drawing fades the dim away (SearchlightFx).
func _phase2_end() -> void:
	searchlight.put_out()
	for k: Variant in praying.keys():
		if _alive(k) and (k as Person).mind == Person.Mind.DUTY:
			(k as Person).leave_shelter(false)
	praying.clear()
	_in_light = false


## A cast the light hears (Rules.cast_made): a noise, unless UNHEARD; a Will-o'-Wisp a decoy too.
func _on_cast(_slot: int, key: String, at: Vector2) -> void:
	if key in UNHEARD:
		return
	if key == "wisp" and appeared and _alive(wren) and wren.ground_pos.distance_to(at) <= WillOWisp.CHARGE_LURE_R:
		return  # (v0.11.1) a Wisp that draws Wren is the god's hand on the boy, not a noise: it calls no beam onto him
	_noise(at)
	if key == "wisp":
		searchlight.lure(at)


## The Searchlight drawn, when the director has the battlefield's effects (never in tests).
func _show_light() -> void:
	if ctx != null and ctx.overhead != null and not is_instance_valid(_fx):
		_fx = FxTimeline.cast(SearchlightFx, ctx, searchlight.spire, {"light": searchlight}) as SearchlightFx


## A beam coming onto Wren adds TOUCH_GAZE, once each time he comes into the light.
func _touch() -> void:
	var lit := _alive(wren) and not wren.inside and searchlight.touches(wren.ground_pos)
	if lit and not _in_light:
		touches += 1
		gaze.add(TOUCH_GAZE)
		rules.banner.emit("THE LIGHT FINDS THE BOY")
		_sound(&"msn_eye_sees", wren.ground_pos)
	_in_light = lit


## The Faithful a beam touches stop and pray where they stand for PRAY_SECONDS; at prayer they feed the Gaze. The Vigil's
## walkers, report carriers and anyone held, frightened or busy elsewhere do not stop.
func _pray(delta: float) -> void:
	var walking: Array[Person] = vigil.walkers() if vigil != null else ([] as Array[Person])
	for f in faithful:
		if praying.has(f) or not _alive(f) or f.inside or f.mind in BLIND or walking.has(f) or _carrying(f) or _on_lanterns_errand(f):
			continue
		if not (f.mind in RESUMABLE or f.mind == Person.Mind.DUTY):
			continue
		if searchlight.touches(f.ground_pos):
			praying[f] = [PRAY_SECONDS, f.ground_pos]
			f.go_duty(f.ground_pos)
	for k: Variant in praying.keys():
		var e: Array = praying[k]
		e[0] = float(e[0]) - delta
		if _alive(k) and float(e[0]) > 0.0:
			continue
		praying.erase(k)
		if _alive(k) and (k as Person).mind == Person.Mind.DUTY:
			(k as Person).leave_shelter(false)
	gaze.pray(praying_count(), delta * PRAYER_SCALE)


## The Faithful at prayer now: alive and out, on their duty within PRAY_REACH of where they knelt.
func praying_count() -> int:
	var n := 0
	for k: Variant in praying.keys():
		if not _alive(k):
			continue
		var p := k as Person
		var spot: Vector2 = praying[k][1]
		if not p.inside and p.mind == Person.Mind.DUTY and p.ground_pos.distance_to(spot) <= PRAY_REACH:
			n += 1
	return n


## The bench and the photograph (v0.10 M4, spec §7): the Searchlight lit at once with both beams, sweeping with no
## quarry. Nothing it touches counts and no Faithful prays, so the night runs on.
func bench_beams() -> void:
	benching = true
	searchlight.light(Searchlight.SECOND_AFTER)
	_show_light()


## The Vigil Flame's Gaze: a seen death adds SEEN_DEATH_SCALE of GazeMeter.SEEN_DEATH; all else is GazeMeter's.
class FlameGaze extends GazeMeter:
	func seen_death() -> void:
		add(GazeMeter.SEEN_DEATH * SEEN_DEATH_SCALE)


## Veil (spec 5.9): Wren -- Evernight's automatic takes pass him over (MissionDirector.keeps_alive(), Crowd.spared()).
func keeps_alive(p: Person) -> bool:
	return p != null and p == wren


## Music by situation: the vigil's chant.
func music_mood() -> StringName:
	return &"rite"
