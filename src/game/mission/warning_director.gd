class_name WarningDirector
extends MissionDirector
## The Warning (v0.08, Tier 1): the god's first stirring. At OMEN_AT a star falls over the Main Gate; the watchman
## stares at it for STARE seconds, then runs (a DUTY, at the run) to the bellkeeper -- wherever the keeper is now,
## re-aimed every RETARGET -- to tell them. The keeper climbs and rings the bell, and the mission is lost. The player
## wins by killing whoever carries the warning (the messenger) with nobody living near enough to see it
## (Crowd.DOOM_WITNESS); dawn with the warning alive loses (v0.11 M1, spec §7.3: no waiting). A death that is seen
## passes the warning to the nearest witness, who runs on with it. If the keeper is dead, the messenger climbs the tower in their place.
## The bell holds for the relay (BellNetwork.hold_on_death) rather than falling silent when its keeper dies.
##
## A frightened, confused (Discord) or whispered messenger drops the errand and picks it up again once back on its
## feet (RESUMABLE); only the relay itself overrides a fright -- the witness "runs on".
##
## On a Herald night (v0.11.2, spec 4.6: rules.lantern of kind herald) the toll is not a loss: once the bell has tolled -- or been
## silenced -- the warning's errand is the Temple's door (heralding()), not the bell. Its carrier is the HERALD: the keeper who rang comes
## down the tower (HERALD_DESCEND) and, like every later carrier, walks slowed by HERALD_SLOW; killed unseen, the warning dies as ever, killed
## seen, the witness carries it on to the Temple. A Herald within TempleReport.REACH of the door has the Lantern HEAR (LanternWatch.hear()).

enum Phase { OMEN, STARE, RUN, DELIVERED, OVER }

## The names a town's overrides may set (Overrides): the post and the name of the gate the star falls over (a WarningDirector subclass lists its own in its own `*_TOWN_VARS`).
const WARNING_TOWN_VARS := ["post", "post_name"]

const OMEN_AT := 2.0
const STARE := 4.0
const RETARGET := 0.5
## The watchman's post: the Main Gate's inner side (TownLayout.MAIN_GATE's centre, 0.6 inside its north face),
## snapped to walkable ground in gate_spot.
const GATE_SPOT := Vector2(2.7, 14.5)
## How near the messenger must come to the keeper to tell them.
const DELIVER_REACH := 0.8
## A cast within this of the messenger or the keeper counts as delaying the warning, for "Solved by".
const DELAY_REACH := 3.0
## A goal is only re-aimed when the keeper has moved this far from it (a fresh path every half second for nothing
## costs a path-find).
const RETARGET_MOVE := 0.3
## Minds the messenger picks the errand up again from: back on its feet after a fright, Discord or Mind Whisper.
const RESUMABLE := [Person.Mind.CALM, Person.Mind.RECOVER, Person.Mind.OBSERVE, Person.Mind.REGROUP]
## Minds a relay leaves alone: the god's own hold on the witness wears off first.
const HELD := [Person.Mind.CONFUSED, Person.Mind.WHISPERED]
## The map tags' colours (board tags, spec §2): the warning's carrier gold, the bellkeeper steel blue, the tower and
## anyone near enough to see the carrier die red.
const MARK_MESSENGER := Color("d8b23a")
const MARK_KEEPER := Color("8fb8e8")
const MARK_WATCHED := Color("c8342a")
## W3 (god T1R fix round): how near his post a death outside the walls must fall for the staring watchman to go out to it (Death Mark's
## gawkers come from as far: DeathMarkFx.LOOK_R); how near a barred postern its watchman must stand to unbar it, and how far beyond it he
## steps out.
const GATE_SIGHT := 4.0
const KEY_REACH := 1.5
const KEY_STEP := 1.2
## K2 (the Warning rework, spec 3.1; first guess): how near the postern's centre a whispered watchman of that gate must stand for his key to take
## him out, when his whisper leads beyond the wall -- farther than KEY_REACH, so he is first walked to the postern's inner face.
const KEY_WALK := 4.0
## K2 (W-R15): how many times a failed fold (no open ground beyond the postern) is tried again before the whispered watchman is let go to his whisper's goal.
const KEY_RETRIES := 1
## Said when the watchman, confused at his post, decides he dreamt the star (`dreams_stop`).
## (the Warning rework, T2, W-R3) The share of a walker's pace kept on the farther, slower way to the Temple when the bell is broken (first guess; the
## gain test pins BROKEN_GAIN from every post, lower it in 0.05 steps if a post fails).
const BROKEN_PACE := 0.25
## Real seconds the broken way must cost over the intact bell, at every post (first guess; the test only).
const BROKEN_GAIN := 10.0
const BROKEN_BANNER := "THE BELL IS BROKEN"
const BELL_TOLLED := "THE BELL HAS TOLLED ALREADY"
const BELL_SOONER := "BROKEN BELL: HE RUNS SOONER"
const BELL_TIME := "BROKEN BELL: IT ONLY BUYS TIME"
## The keeper's walk from where the warning reaches him to the tower's foot, in the intact chain's estimate (spec 5, the gain test).
const FOOT_WALK := 2.0
const DREAMT_BANNER := "THE WATCHMAN THINKS HE DREAMT IT"

## (god T1R, spec 4.1; both default off, so the campaign's Warning, the Omen and The Bell-Ringers play as ever -- StarfallDirector sets them.)
## W1 Out of the walls: the carrier, in any phase, who stands outside Walls (however he got there) stops the warning for the night; he
## walks on off the map. W2 The keeper who heard ALL IS WELL: a carrier who reaches the keeper (or takes the rope) while the bell lies
## is not believed; the warning dies and he is sent home. (A Herald is not fooled: the Temple is not.)
var walls_stop := false
var lie_stops := false
## W3 The watchman keeps his gate (god T1R fix round, D26; default off, StarfallDirector sets it): while the star's watchman stares at it, a man
## killed just outside his gate (out of the walls, within GATE_SIGHT of his post) draws him out to the body; and the watchman of a barred
## postern holds its key: whatever takes him beyond it (a fright, that body) takes him out through it. Either way W1 then stops the warning.
var gate_keeps := false
## (The Warning rework, spec 3, 3.1, 7; every one defaults off, so the campaign's Warning, the Omen and The Bell-Ringers play as ever -- StarfallDirector
## sets them.) `holds_post`: the watchman stays at his post, phase OMEN then STARE, until set_off() starts the run. `quiet_omen`: _omen() plays no star and
## no banners (the director plays the one star). `dreams_stop`: a Discord on the watchman at his post is a stop ("dreamt"). `lead_key` (K2, needs
## gate_keeps): a whisper that leads the postern's watchman beyond the wall is let out through its key.
var holds_post := false
var quiet_omen := false
var dreams_stop := false
var lead_key := false
## The rework's why_not reach (the lead, the seal): only StarfallDirector sets it (`walls_stop` is set elsewhere, e.g. by Silence the Witness, which must read as ever).
var rework_reach := false
## (the Warning rework, T2, W-R3) A blighted or fallen bell tower breaks the bell at once: every warning's errand is the Temple's door at BROKEN_PACE.
var bell_breaks := false
## THE BELL IS BROKEN has been shown (one night, one banner: StarfallDirector sets it on all but one of its warnings).
var broken_said := false
## How the warning was stopped, once it is: "kill" (an unseen kill), "out" (W1) or "lie" (W2); "" while it lives.
var stopped_how := ""

var phase := Phase.OMEN
var watchman: Person
var messenger: Person
var warning_dead := false
var relays := 0
## The power credited with the messenger's death (a key; "" for none).
var killed_by := ""
## Authority -> true for every power cast near the warning while it lived.
var delayed_by := {}
var gate_spot := Vector2.INF
## Where the watchman keeps his post, snapped to walkable ground in gate_spot, and the gate's name for the star's banner
## (v0.11 M1: the board's three stars fall over three gates). Set before setup(); the Main Gate's by default.
## Both are town vars (v0.12 Task 24, WARNING_TOWN_VARS): the Capital's Omen posts its watchman at the west gate. `gate_spot` is not one: setup derives it (the snapped post), so an override of it would be replaced.
var post: Vector2 = GATE_SPOT
var post_name: String = "THE MAIN GATE"
## The star has fallen (it falls at OMEN_AT whatever the phase: a relay before it skips the stare, not the omen).
var omen_fallen := false
## Seconds (real) the keeper who rang still has to come down the bell tower before he walks as the Herald (v0.11.2).
var _descend := 0.0
## Whoever was slowed as the Herald, to be given back his pace (a Variant: he may be a body freed after his death fade).
var _slowed: Variant = null
var _clock := 0.0
var _retarget_in := 0.0
## Where the messenger fell, waiting to be judged once the cast's other victims have fallen too.
var _fell_at := Vector2.INF
## W3: where the body lies that the watchman goes out to (INF for none), and the barred postern whose key he holds (null for none).
var _drawn_to := Vector2.INF
var _key_gate: Structure = null
## K2: the whisper's goal the postern's watchman is being walked through the key for (INF for none): latched, as `_drawn_to` is, because walking him to
## the inner face replaces his goal.
var _led_to := Vector2.INF
## K2: how many folds through the postern found no ground (see KEY_RETRIES).
var _led_fails := 0
## The town's own bellkeeper, for the rope to go back to when a called bell is called off by the lie (D27; a Variant: he may be freed).
var _town_keeper: Variant = null

## Escorts (Mission Cards §6.1): soldiers who stand beside the watchman from 0:00 and run at his heels. `escort_count` of them are appointed by the
## board's director (appoint_escorts(), after the quiet rings are open); none at Tier 1. An escort is no carrier: he is only one more pair of eyes, so a kill
## he sees still relays through the seen-kill rule (_relay_witness). Let go when the watchman falls or the warning is over.
const MARK_ESCORT := Color("e0e0c8")
## An escort stands this far from the man he escorts, is closed up again when farther than ESCORT_FAR, and runs this much faster than a duty's pace.
const ESCORT_BESIDE := 0.9
const ESCORT_FAR := 1.6
const ESCORT_PACE := 1.6
## An escort takes the warning up only while he is within ESCORT_NEAR of his watchman and in none of these minds (confused, frightened, fighting, held).
const ESCORT_NEAR := 6.0
const ESCORT_SHAKEN := [Person.Mind.CONFUSED, Person.Mind.WHISPERED, Person.Mind.COMPELLED, Person.Mind.PANIC, Person.Mind.FLEE, Person.Mind.SHELTER,
	Person.Mind.FIGHT, Person.Mind.ASLEEP]
var escort_count := 0
var escorts: Array[Person] = []
## Each escort -> his own `post` before he was appointed (null for one raised for the night), given back when he is let go.
var _escort_was := {}
## The watchman's last place, to read which way he runs.
var _escort_last := Vector2.INF
## The escort has picked the warning up once (a limited replacement, Mission Cards R10 c): the watchman fell, was led out of the walls or dreamt it in his sight.
var escort_replaced := false
const ESCORT_TAKES_BANNER := "HIS ESCORT TAKES THE WARNING"
## Mission Talk only reads these two: this warning's carrier has reached the bellkeeper, and who reached him (a Variant: he may be freed).
var talk_told := false
var talk_teller: Variant = null


func _begin() -> void:
	var free := crowd._grid.nearest_walkable(post) if crowd._grid != null else post
	gate_spot = free if free != Vector2.INF else post
	if crowd.bell != null:
		crowd.bell.hold_on_death = true
		_town_keeper = crowd.bell.keeper
	if gate_keeps and town != null and is_instance_valid(town.postern) and town.postern.center().distance_to(gate_spot) <= KEY_REACH:
		_key_gate = town.postern
	watchman = _appoint_watchman()
	messenger = watchman
	crowd._field.enemy_killed.connect(_on_killed)
	rules.cast_made.connect(_on_cast)


## The citizen standing nearest the gate (not the bellkeeper, the clergy, the engineers or anyone reserved -- a wisher, a
## wish target, an earlier star's runner) keeps the gate tonight.
## Null in a town with nobody to spare.
func _appoint_watchman() -> Person:
	var keeper: Person = crowd.bell.keeper if crowd.bell != null else null
	var best: Person = null
	for p in crowd.citizens:
		if not _alive(p) or p.profile == null or p.inside or p == keeper or reserved.has(p):
			continue
		if CitizenProfile.is_clergy(p.profile.role) or p.profile.role in [CitizenProfile.Role.ENGINEER, CitizenProfile.Role.BELLKEEPER,
				CitizenProfile.Role.CHILD]:
			continue
		if best == null or p.ground_pos.distance_to(gate_spot) < best.ground_pos.distance_to(gate_spot):
			best = p
	if best == null:
		return null
	best.profile.role = CitizenProfile.Role.WATCHMAN
	best.profile.work = gate_spot
	# Placed at the gate before the first frame, with whatever walk the routine gave them dropped.
	best.ground_pos = gate_spot
	best.anchor = gate_spot
	best._goal = Vector2.INF
	best._path = PackedVector2Array()
	best._target = gate_spot
	best.last_place = RoutineManager.Place.WORK
	best.stay_left = NightRules.HOLD_STAY if holds_post else 60.0
	return best


func step(delta: float) -> void:
	if walls_stop:
		_step_leaving()  # (god T1R) a leaver is walked off the map even after the warning is over
	if not escorts.is_empty():
		_tend_escorts()
	if phase == Phase.OVER:
		return
	_clock += delta
	if dreams_stop and at_post() and watchman.mind == Person.Mind.CONFUSED:
		_dreamt()
		return
	if at_post():
		watchman.stay_left = NightRules.HOLD_STAY  # kept at his post (RoutineManager would walk him off at 0)
	# Judged once the crowd has judged its own doomed (Crowd._settle_doom()), so a cast's victims never witness each
	# other and a witness the doom frightened is already frightened when the relay overrides it.
	if _fell_at != Vector2.INF and crowd._doomed.is_empty():
		_judge()
		if phase == Phase.OVER:
			return
	if not omen_fallen and _clock >= OMEN_AT:
		_omen()
	if bell_breaks and not broken_said and herald_night() and bell_broken():
		broken_said = true
		rules.banner.emit(BROKEN_BANNER)
	if gate_keeps:
		_use_key()
	if walls_stop and _out_of_walls():
		return
	if phase == Phase.DELIVERED and _lie_stops_now() and _call_off():
		return
	var herald := heralding()
	if herald:
		_herald_tick(delta)
	match phase:
		Phase.STARE:
			if _clock >= OMEN_AT + STARE and not holds_post:
				_start_run()
		Phase.RUN:
			_tick_run(delta)
		Phase.DELIVERED:
			if herald:
				_tick_run(delta)  # the keeper who rang runs on as the Herald (v0.11.2)


## Appoints this warning's escorts (Mission Cards §6.1): the `escort_count` free soldiers nearest the post, none of `taken`, each set down beside the
## watchman before the first frame; a town with too few raises soldiers at the post. Once, after setup; nothing without a watchman.
func appoint_escorts(taken: Array) -> void:
	if escort_count <= 0 or not escorts.is_empty() or not _alive(watchman):
		return
	var pool := _free_soldiers(watchman.ground_pos, escort_count, taken, false)
	for k in escort_count:
		var at := _beside(k)
		var e: Person
		if k < pool.size():
			e = pool[k]
			take_soldier(e)
			_escort_was[e] = e.post
		else:
			e = crowd.add_soldier(at)
			_escort_was[e] = null
		escorts.append(e)
		e.ground_pos = at
		e._path = PackedVector2Array()
		e._target = at
		e.post = at
		e.send_to_post(at)
		e.fearless_left = maxf(e.fearless_left, HarvestDirector.HOLD_POST)


## Where escort `k` stands beside his watchman: ESCORT_BESIDE away on walkable ground inside the walls with a clear line to him, round the compass from the
## inward side; the watchman's own spot when nothing fits. No RNG.
func _beside(k: int) -> Vector2:
	var grid := crowd._grid
	for a in 16:
		var v := gate_spot + Vector2.RIGHT.rotated(TAU * float(a + 4 * k) / 16.0) * ESCORT_BESIDE
		if grid != null and (not grid.walkable(v) or not grid.clear_line(gate_spot, v)):
			continue
		if Walls.outside(v) or not City.current().town().has_point(v):
			continue
		return v
	return gate_spot


## Every frame: the escorts stay at the watchman's side (a post's, or at his heels once he runs). An escort who became the carrier is no longer tended; the
## lot are let go once the watchman falls or the warning is over.
func _tend_escorts() -> void:
	if warning_dead or phase == Phase.OVER or not _alive(watchman) or messenger != watchman:
		_release_escorts()
		return
	var run := phase == Phase.RUN or phase == Phase.DELIVERED
	var heading := Vector2.ZERO
	if _escort_last != Vector2.INF and watchman.ground_pos.distance_to(_escort_last) > 0.001:
		heading = (watchman.ground_pos - _escort_last).normalized()
	_escort_last = watchman.ground_pos
	var k := 0
	for e in escorts:
		k += 1
		if not _alive(e) or e.inside:
			continue
		e.fearless_left = maxf(e.fearless_left, HarvestDirector.HOLD_POST)
		if e.held_by_god() or e.is_asleep() or e.is_down():
			continue
		var want := _beside(k - 1) if heading == Vector2.ZERO else _walkable(watchman.ground_pos - heading * ESCORT_BESIDE
				+ heading.orthogonal() * (ESCORT_BESIDE * (0.5 if k % 2 == 0 else -0.5)))
		var gap := e.ground_pos.distance_to(watchman.ground_pos)
		if gap <= ESCORT_FAR and (not run or e.mind == Person.Mind.DUTY):
			continue
		e.pace = ESCORT_PACE if run else 1.0
		if e.mind != Person.Mind.DUTY:
			e.go_duty(want)
		elif e.anchor.distance_to(want) > RETARGET_MOVE:
			e.anchor = want
			e.redirect(want)


## The escorts go back to their posts (the ones raised for the night stand where they are), and are nobody's any more.
func _release_escorts() -> void:
	for e in escorts:
		if not _alive(e) or e == messenger:
			continue  # (a witness who carries the warning on is the errand's now)
		e.pace = 1.0
		var was: Variant = _escort_was.get(e)
		if was != null:
			e.post = was
		if e.mind in [Person.Mind.POST, Person.Mind.HOLD, Person.Mind.DUTY, Person.Mind.CALM]:
			e.back_to_post()
	escorts.clear()
	_escort_was.clear()


## Limited replacement (Mission Cards R10 c, R12), once a night: the watchman is led or moved out of the walls (never dreamt: that stays a full stop) and an
## escort of his, near him, on his feet inside the walls and neither confused nor frightened, takes the warning up and runs with it. True when he did; the
## warning goes on, relays + 1.
func _escort_takes_over() -> bool:
	if escort_replaced or escorts.is_empty() or phase == Phase.OVER:
		return false
	for e in escorts:
		if _alive(e) and not e.inside and not Walls.outside(e.ground_pos) and not e.held_by_god() and not e.is_asleep() and not e.is_down() and e != messenger \
				and not e.mind in ESCORT_SHAKEN and e.ground_pos.distance_to(messenger.ground_pos) <= ESCORT_NEAR:
			escort_replaced = true
			messenger = e
			relays += 1
			killed_by = ""
			_descend = 0.0
			e.pace = 1.0
			rules.banner.emit(ESCORT_TAKES_BANNER)
			_sound(&"msn_bolt", e.ground_pos)
			phase = Phase.RUN
			_retarget_in = RETARGET
			_run(true)
			return true
	return false


## `p` is one of this warning's escorts, still tended.
func is_escort(p: Variant) -> bool:
	return is_instance_valid(p) and escorts.has(p)


## Each escort's tag: ESCORT, pointed at from the edge once his watchman runs. Only reads.
func escort_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if phase == Phase.OVER or warning_dead:
		return out
	for e in escorts:
		if _alive(e) and not e.inside:
			out.append(MapTag.person(e, MARK_ESCORT, "ESCORT", not at_post()))
	return out


## The stare is over: the watchman runs.
func _start_run() -> void:
	phase = Phase.RUN
	_retarget_in = RETARGET
	if _alive(messenger):
		_sound(&"msn_bolt", messenger.ground_pos)
	_run()


## The watchman, holding his post (`holds_post`), is sent: the run starts as the stare's end starts it. Nothing unless he holds his post and lives.
func set_off() -> void:
	if not at_post():
		return
	_led_to = Vector2.INF
	watchman.stay_left = 0.0  # his post is no longer held
	_start_run()


## The watchman still holds his post: `holds_post`, alive, not stopped, before his set-off (phase OMEN or STARE). Only reads.
func at_post() -> bool:
	return holds_post and not warning_dead and (phase == Phase.OMEN or phase == Phase.STARE) and _alive(watchman) and messenger == watchman


## Confused at his post: he decides he dreamt it (`dreams_stop`). The warning stops for good; his day resumes once the confusion wears off.
func _dreamt() -> void:
	var gone := watchman
	_end("dreamt")  # (Mission Cards R12: a watchman who dreamt it stays a full stop; his escort follows him home, no hand-off)
	gone.stay_left = 0.0
	crowd.off_duty(gone)  # (a confused man is not on duty: this is a no-op, his day resumes through Person._come_to())
	rules.banner.emit(DREAMT_BANNER)


func _tick_run(delta: float) -> void:
	_retarget_in -= delta
	if _retarget_in <= 0.0:
		_retarget_in = RETARGET
		_run()


func _omen() -> void:
	omen_fallen = true
	if phase == Phase.OMEN:
		phase = Phase.STARE
	if not quiet_omen:
		if ctx != null:
			FxTimeline.cast(FallingStarFx, ctx, gate_spot + Vector2(0.0, 0.8))
		rules.banner.emit("A STAR FALLS OVER %s" % post_name)
		rules.banner.emit("STOP THE WARNING")
	if phase == Phase.STARE and _alive(watchman) and _drawn_to == Vector2.INF:  # (not over the walk W3 gave him out to a body)
		watchman.observe(gate_spot + Vector2(0.0, 0.8), STARE)
		watchman.look_up = true  # the star is up in the sky (people art phase 2)


## The messenger's way: to the keeper while the keeper lives, else to the tower's foot to climb it; to the Temple's door once the bell
## has tolled on a Herald night (heralding()).
func _goal() -> Vector2:
	if heralding():
		return lantern_door()
	var bell := crowd.bell
	if bell != null and _alive(bell.keeper):
		return bell.keeper.ground_pos
	return bell.foot if bell != null else Vector2.INF


## Back on its feet (or, for a soldier, under any other order but the god's hold, v0.11.1): the errand can be given again.
func _resumable(p: Person) -> bool:
	if p.soldier and p.held_by_god():
		return false  # a soldier whispered, confused or staring at a lure (v0.11.1): the hold ends by itself
	return p.mind in RESUMABLE or (p.soldier and p.mind != Person.Mind.DUTY)


## Virtual (v0.11 M3): the messenger rings the bell himself -- he tells no keeper, and at the tower's foot takes the rope whether
## or not the keeper lives (The Bell-Ringers' RingerDirector). False: The Warning's way.
func _rings_himself() -> bool:
	return false


## One look at the messenger. On the errand: tell the keeper when near enough, take the rope at the tower's foot when
## the keeper is dead, else follow the keeper. Off it: pick it up again once back on its feet -- or, for a relay
## (`relay`), at once unless Discord or Mind Whisper holds the witness. v0.11 M3: one who rings it himself (_rings_himself()) is
## never told off to a keeper and takes the rope at the foot.
func _run(relay := false) -> void:
	if _drawn_to != Vector2.INF:
		if _alive(messenger) and messenger == watchman and messenger.mind == Person.Mind.DUTY and messenger.has_goal():
			return  # W3: on his way out to the body at his gate; the walls stop him there
		_drawn_to = Vector2.INF  # frightened off it, or there: the errand is the bell's again
	if heralding():
		_herald_run(relay)  # v0.11.2: the Temple's door, whatever the bell's rope or the keeper were
		return
	if not _alive(messenger) or _goal() == Vector2.INF:
		return
	var bell := crowd.bell
	var keeper_alive := bell != null and _alive(bell.keeper)
	var telling := keeper_alive and not _rings_himself()  # v0.11 M3: one who rings it himself tells no keeper
	var ready := _resumable(messenger) or (relay and not messenger.mind in HELD and not (messenger.soldier and messenger.held_by_god()))
	var acts := not messenger.veil_blind()  # (Veil C13) a shadow or a dreaded messenger tells no one and takes no rope; he walks on
	if telling and messenger == bell.keeper:
		# The keeper carries it (a relay to the keeper): they need no telling, only to be on their feet to go.
		if acts and (messenger.mind == Person.Mind.DUTY or ready):
			_deliver()
		return
	if messenger.mind == Person.Mind.DUTY and not relay:
		if acts and telling and messenger.ground_pos.distance_to(bell.keeper.ground_pos) <= DELIVER_REACH:
			_deliver()
		elif acts and not telling and bell != null and not messenger.has_goal() \
				and messenger.ground_pos.distance_to(bell.foot) <= BellNetwork.FOOT_REACH:
			_take_rope()
		elif messenger.anchor.distance_to(_goal()) > RETARGET_MOVE or not messenger.has_goal():
			messenger.go_duty(_goal())
	elif ready:
		messenger.go_duty(_goal())  # the errand (again)


## The bell has tolled, or been silenced, on a Herald night (v0.11.2, spec 4.6): this warning's errand is the Temple's door. Latched on the
## Lantern's side (`tolled` stays set when The Bell Lies unrings the bell; `bell_silenced` only when a called bell was silenced -- a town with no bell
## at all is "silenced" from the start and heralds nothing). False off a Herald night.
func heralding() -> bool:
	if rules == null or rules.lantern == null or rules.lantern.kind != LanternWatch.KIND_HERALD:
		return false
	return rules.lantern.tolled or rules.lantern.bell_silenced or bell_broken()


## The night has a Herald Lantern (the toll and the broken bell send a carrier to the Temple; heralding() reads it first).
func herald_night() -> bool:
	return rules != null and rules.lantern != null and rules.lantern.kind == LanternWatch.KIND_HERALD


## (the Warning rework, T2, W-R3) The bell is broken: the rule is on, the tower is blighted or fallen, and the bell has not tolled. Only reads.
func bell_broken() -> bool:
	if not bell_breaks or crowd == null or crowd.bell == null or rules == null or rules.lantern == null:
		return false
	if rules.lantern.tolled:
		return false
	var tower := crowd.bell.tower
	return not is_instance_valid(tower) or tower.blighted or tower.destroyed


## The share of his pace a Herald keeps: BROKEN_PACE on the broken bell's way, HERALD_SLOW otherwise (so with bell_breaks off, as ever).
func carrier_pace() -> float:
	return BROKEN_PACE if bell_broken() else LanternWatch.HERALD_SLOW


## The Herald runs: not yet stopped, not yet in (spec 4.6). A warning still staring at its star is not a Herald yet.
func herald_open() -> bool:
	return heralding() and not warning_dead and phase != Phase.OVER and (phase == Phase.RUN or phase == Phase.DELIVERED)


## Mission seconds until the Herald reaches the Temple (the remaining descent and walk, in real seconds, times the clock's rate); INF for none.
func herald_eta() -> float:
	if not herald_open() or not _alive(messenger):
		return INF
	return (_descend + TempleReport.walk_seconds(messenger, lantern_door(), carrier_pace())) * rules.clock_rate


## Loss warning: this warning's Herald while he runs for the Temple (HeraldObjective loses the night when he gets in), as herald_eta().
func threats() -> Array[Dictionary]:
	var out := super()
	var eta := herald_eta()
	if eta < INF:
		out.append(NightThreat.make(&"herald", "THE HERALD REACHES THE TEMPLE", "STOP HIM", eta, messenger.ground_pos))
	return out


## The toll fell (LanternWatch.on_toll()): the keeper who rang, if he carries this warning, comes down the tower before he runs; the others
## (a messenger still on his way, a watchman still staring) simply have the Temple for their errand from their next look.
func on_toll() -> void:
	if not heralding():
		return
	var bell := crowd.bell
	if phase == Phase.DELIVERED and bell != null and _alive(messenger) and messenger == bell.keeper:
		_descend = LanternWatch.HERALD_DESCEND
		_retarget_in = 0.0


## `p` is this warning's own Herald, so the Lantern makes no second one of him (LanternWatch._heralds_start()).
func claims_herald(p: Person) -> bool:
	return heralding() and not warning_dead and phase != Phase.OVER and p == messenger


## Each frame of a Herald: the keeper still on the tower stands (his descent counts down in real seconds), then walks; one within reach of the
## door has the Lantern hear.
func _herald_tick(delta: float) -> void:
	if (phase == Phase.RUN or phase == Phase.DELIVERED) and _fell_at == Vector2.INF and not is_instance_valid(messenger):
		warning_dead = true  # a Herald gone from the town alive, his body freed with no fall to judge: nothing is left to stop
		phase = Phase.OVER
		return
	if not _alive(messenger):
		return
	if _descend > 0.0:
		_descend = maxf(_descend - delta, 0.0)
		if _descend > 0.0:
			TempleReport.hold(messenger)
		else:
			_retarget_in = 0.0
		return
	if (phase == Phase.RUN or phase == Phase.DELIVERED) and messenger.ground_pos.distance_to(lantern_door()) <= TempleReport.REACH \
			and not messenger.veil_blind():  # (Veil C13: a shadow or a dreaded Herald has the Lantern hear nothing)
		var was_heard := rules.lantern.heard
		rules.lantern.hear()
		if not was_heard and rules.lantern.heard:
			_sound(&"msn_knock", lantern_door())


## One look at a Herald (v0.11.2): given the Temple's door at the Herald's pace (slowed), as `_run()` gives the bell's errand; nothing while
## he is still coming down the tower. A fright drops it and it is picked up again once back on his feet, as ever.
func _herald_run(relay: bool) -> void:
	if not _alive(messenger) or _descend > 0.0:
		return
	var door := lantern_door()
	_slowed = messenger
	var ready := _resumable(messenger) or (relay and not messenger.mind in HELD and not (messenger.soldier and messenger.held_by_god()))
	if messenger.mind == Person.Mind.DUTY and not relay:
		_herald_pace()
		if messenger.anchor.distance_to(door) > RETARGET_MOVE or not messenger.has_goal():
			messenger.go_duty(door)
	elif ready:
		_herald_pace()
		messenger.go_duty(door)
	elif is_equal_approx(float(messenger.statuses.get(&"slow", 1.0)), carrier_pace()):
		messenger.statuses.erase(&"slow")  # frightened: he flees at his own pace; the Herald's is written again when he is sent (v0.11.2 review)


## The Herald's pace, written just before he is given the Temple's door (go_duty() reads it): never on a frightened one.
func _herald_pace() -> void:
	if not is_equal_approx(float(messenger.statuses.get(&"slow", 1.0)), carrier_pace()):
		messenger.statuses[&"slow"] = carrier_pace()


## The label on the Herald's tag (spec 5.2): while he comes down the tower, then the walk, each in mission seconds.
func herald_label() -> String:
	var rate := rules.clock_rate if rules != null else 1.0
	if _descend > 0.0:
		return "HERALD - COMES DOWN IN %s" % UiTheme.clock(_descend * rate)
	if bell_broken():
		return "TO THE TEMPLE %s" % UiTheme.clock(TempleReport.walk_seconds(messenger, lantern_door(), carrier_pace()) * rate)
	return "HERALD - AT THE TEMPLE IN %s" % UiTheme.clock(TempleReport.walk_seconds(messenger, lantern_door(), carrier_pace()) * rate)


## The keeper is told: the bell is called, and the warning is the keeper's to carry now. (A bell already called -- by
## the town's own alarm -- carries on as it was; one silenced stays silent.)
func _deliver() -> void:
	talk_told = true
	if messenger != crowd.bell.keeper:
		talk_teller = messenger
	if _lie_stops_now():
		_stop_lie()
		return
	var bell := crowd.bell
	var was := messenger
	messenger = bell.keeper
	bell.call_keeper()  # only an idle bell is called: one already called retries on its own
	if was != messenger:
		crowd.off_duty(was)
	phase = Phase.DELIVERED


## The keeper is dead and the messenger stands at the tower's foot: they climb in the keeper's place, slower.
func _take_rope() -> void:
	var bell := crowd.bell
	if bell.state == BellNetwork.State.RUNG or bell.state == BellNetwork.State.SILENCED:
		return  # nothing left to ring
	if _lie_stops_now():
		_stop_lie()
		return
	bell.replace_keeper(messenger)
	phase = Phase.DELIVERED
	_sound(&"msn_rope", bell.foot)


## W1 (god T1R): the carrier stands out of doors outside the walls -- the warning stops for the night, he is sent on off the map (send_off()), and
## the star's chain goes on as after a kill. True when it did.
func _out_of_walls() -> bool:
	if not _alive(messenger) or messenger.inside or not Walls.outside(messenger.ground_pos):
		return false
	var gone := messenger
	var handed := gone == watchman and _escort_takes_over()
	if not handed:
		_end("out")
	_sound(&"msn_gate_out", gone.ground_pos)
	if gone == _slowed:
		gone.statuses.erase(&"slow")  # a Herald's pace is his errand's, and the errand is over
	send_off(gone)
	if not handed:  # (the escort's banner said what happened)
		rules.banner.emit("THE WARNING LEAVES TOWN")
	return true


## W2 (god T1R): the bell lies (ALL IS WELL) and this warning is one that would be believed.
func _lie_stops_now() -> bool:
	return lie_stops and crowd.is_bell_lying() and not heralding()


## D27 (god T1R fix round): the bell is called and the keeper carries the warning (DELIVERED) when the bell starts to lie -- he heard ALL IS
## WELL, so he calls the ringer back before the toll: the warning dies as W2's, the bell goes back to idle with the town's keeper on the rope.
## A bell that has tolled (RUNG) or been silenced stays as it is. True when it did.
func _call_off() -> bool:
	var bell := crowd.bell
	if bell == null or not (bell.state in [BellNetwork.State.CALLED, BellNetwork.State.CLIMBING, BellNetwork.State.WAITING]):
		return false
	_stop_lie("ALL IS WELL - THE KEEPER CALLS OFF THE BELL")
	bell.restore(_town_keeper)
	return true


## The keeper heard ALL IS WELL: the carrier is not believed, the bell is not called, and he goes home.
func _stop_lie(banner := "ALL IS WELL - THE KEEPER SENDS HIM HOME") -> void:
	var was := messenger
	_end("lie")
	if _alive(was):
		crowd.off_duty(was)
	rules.banner.emit(banner)


## The warning is over, stopped by `how` ("out" or "lie").
func _end(how: String) -> void:
	warning_dead = true
	stopped_how = how
	killed_by = ""
	phase = Phase.OVER


func _on_killed(e: DummyEnemy, kind: StringName) -> void:
	if e == messenger and phase != Phase.OVER and _fell_at == Vector2.INF:
		_fell_at = e.ground_pos
		killed_by = rules.credited_key(kind)
	elif gate_keeps and (phase == Phase.STARE or (holds_post and phase == Phase.OMEN)) and _fell_at == Vector2.INF and _alive(messenger) and messenger == watchman \
			and not messenger.inside and not City.current().town().has_point(e.ground_pos) and e.ground_pos.distance_to(gate_spot) <= GATE_SIGHT:
		_draw_out(e.ground_pos)


## W3 (god T1R fix round): a man falls just outside the gate (past the wall's ring) while its watchman stares at the star -- he goes out to him (at
## the run, on duty), to stand over him a step beyond the walls' margin, and the walls stop the warning there (W1). A fright on the way drops it and
## the bell's errand is his again (_run()).
func _draw_out(body: Vector2) -> void:
	var to := _beyond_walls(body)
	if crowd._grid != null:
		to = crowd._grid.nearest_walkable(to, 2)
	if to == Vector2.INF or not Walls.outside(to):
		return
	messenger.go_duty(to)
	if messenger.mind != Person.Mind.DUTY:
		return  # past going anywhere (in flight, fighting, held): he stays where the fright has him
	_drawn_to = to
	rules.banner.emit("THE WATCHMAN GOES OUT TO THE BODY")


## `at`, moved straight out past the walls' margin (Walls.MARGIN) where it lies within it: a step beyond the wall's ring for a body just past it.
static func _beyond_walls(at: Vector2) -> Vector2:
	var ring := City.current().town().grow(Walls.MARGIN + KEY_STEP * 0.25)
	var out := at
	if at.y >= ring.position.y and at.y <= ring.end.y and at.x >= ring.position.x and at.x <= ring.end.x:
		var to_edge := [at.x - ring.position.x, ring.end.x - at.x, at.y - ring.position.y, ring.end.y - at.y]
		var k := to_edge.find(to_edge.min())
		out = [Vector2(ring.position.x, at.y), Vector2(ring.end.x, at.y), Vector2(at.x, ring.position.y), Vector2(at.x, ring.end.y)][k]
	return out


## W3: the watchman of a barred postern holds its key -- standing at it with his way beyond the wall, given by a fright (his flight) or by W3 (the
## body he goes out to), he unbars it and steps out through it (set down just beyond; it is barred behind him). Only the gate's own watchman, while he carries the
## warning; anyone else goes round as ever.
func _use_key() -> void:
	if key_door() == Vector2.INF or messenger.inside or Walls.outside(messenger.ground_pos):
		return
	var at := _key_gate.center()
	var out_dir := (at - gate_spot).normalized() if at.distance_to(gate_spot) > 0.01 else Vector2.DOWN
	if lead_key and _use_key_led(at, out_dir):
		return
	if not omen_fallen:
		return
	var bound := messenger.goal()
	if messenger.ground_pos.distance_to(at) > KEY_REACH or bound == Vector2.INF or City.current().town().has_point(bound):
		return
	# Only a way W3 or a fright gave him (D29, D30): the body he goes out to, or his flight from a danger near him (PANIC). The town's
	# evacuation (Crowd._evacuate(): FLEE for a gate) does not turn it, nor does any other walk beyond the wall: he goes round as ever.
	var frightened := messenger.mind == Person.Mind.PANIC
	if not frightened and not (_drawn_to != Vector2.INF and bound.distance_to(_drawn_to) <= RETARGET_MOVE):
		return
	if messenger.fold(at + out_dir * KEY_STEP):
		_sound(&"msn_unbar", at)
		rules.banner.emit("THE WATCHMAN UNBARS %s" % post_name)


## K2 (the Warning rework, spec 3.1): the postern's watchman, WHISPERED to ground beyond the wall, within KEY_WALK of the postern, is walked to its inner
## face (once: set_goal() keeps the whisper) and set down beyond it as W3's key does. It needs no star fallen. True when K2 holds him this frame (so the
## W3 rules leave him alone); the walk is latched in `_led_to`, as the whisper's goal is replaced by the walk to the face.
func _use_key_led(at: Vector2, out_dir: Vector2) -> bool:
	if messenger.mind != Person.Mind.WHISPERED:
		_led_to = Vector2.INF
		_led_fails = 0
		return false
	if _led_to == Vector2.INF:
		if _led_fails > KEY_RETRIES:
			return false  # (W-R15) the postern found no ground twice: he goes on to his whisper's goal as it was, not held at the wall
		var bound := messenger.goal()
		if bound == Vector2.INF or City.current().town().has_point(bound) or messenger.ground_pos.distance_to(at) > KEY_WALK:
			return false
		_led_to = bound
		if messenger.ground_pos.distance_to(at) > KEY_REACH:
			messenger.set_goal(gate_spot)  # to the inner face first (the post is just inside it)
	if messenger.ground_pos.distance_to(at) > KEY_REACH:
		if not messenger.has_goal():
			messenger.set_goal(gate_spot)
		return true
	var to := _led_to
	_led_to = Vector2.INF
	if messenger.fold(at + out_dir * KEY_STEP):
		_sound(&"msn_unbar", at)
		rules.banner.emit("THE WATCHMAN UNBARS %s" % post_name)
	else:
		_led_fails += 1
	messenger.set_goal(to)  # on to where the whisper led him (kept, too, when the fold found no ground)
	return true


## W3: the barred postern whose key the carrier holds -- its centre -- while he is this gate's own watchman, alive; Vector2.INF otherwise. Only reads
## (the Tier 1 policies aim a fright through it).
func key_door() -> Vector2:
	if not gate_keeps or not is_instance_valid(_key_gate) or _key_gate.walkable or _key_gate.destroyed:
		return Vector2.INF
	if not _alive(messenger) or messenger != watchman:
		return Vector2.INF
	return _key_gate.center()


## Judged after the death, once a cast's other victims are dead too (as Crowd._settle_doom()): nobody living near, and
## the warning dies; else the nearest witness carries it on -- to the keeper, or up the tower if the keeper is dead. v0.11 M3: the
## witness is _relay_witness()'s.
func _judge() -> void:
	var at := _fell_at
	_fell_at = Vector2.INF
	var witness := _relay_witness(at)
	if witness == null:
		warning_dead = true
		stopped_how = "kill"
		phase = Phase.OVER
		return
	relays += 1
	messenger = witness
	killed_by = ""
	_descend = 0.0  # a relay is on his feet already (v0.11.2)
	if walls_stop and _out_of_walls():
		return  # (god T1R) the witness stands outside the walls: the warning goes no further
	rules.banner.emit("THE WARNING PASSES ON")
	_sound(&"msn_bolt", witness.ground_pos)
	phase = Phase.RUN
	_retarget_in = RETARGET
	_run(true)


## Virtual (v0.11 M3): who carries the warning on from a death seen at `at` -- the nearest witness (Crowd.nearest_witness()'s search, passing
## over the Lantern's errand: v0.11.2, C15); null for none, and the warning dies. The Bell-Ringers' RingerDirector passes over the people the
## other warnings own as well.
func _relay_witness(at: Vector2) -> Person:
	var best: Person = null
	var best_d := INF
	for group: Array[Person] in [crowd.citizens, crowd.soldiers]:
		for p in group:
			if not is_instance_valid(p) or not p.is_alive() or p.inside or on_lantern_errand(p) or p.is_child():
				continue  # (a child, Children, carries no warning)
			var d := p.ground_pos.distance_to(at)
			if d <= best_d and d <= crowd.witness_reach(p, true) * crowd.mist_share(p.ground_pos, at):
				best = p
				best_d = d
	return best


func _on_cast(_slot: int, key: String, at: Vector2) -> void:
	if warning_dead or phase == Phase.OVER:
		return
	var near := _alive(messenger) and messenger.ground_pos.distance_to(at) <= DELAY_REACH
	var bell := crowd.bell
	near = near or (bell != null and _alive(bell.keeper) and bell.keeper.ground_pos.distance_to(at) <= DELAY_REACH)
	if near:
		delayed_by[PowerBook.authority_of(key)] = true


## Alive, and not freed: a fallen citizen frees itself when its fade ends, and the directors still hold it.
static func _alive(p: Variant) -> bool:
	return is_instance_valid(p) and (p as Person).is_alive()


## Mission Talk: the toll and the Heralds, for any director whose night has warnings (`warnings`, those set up): the moments `tolled` and `herald`
## and the role `herald`, the warnings' own carriers and the Lantern's. Only reads.
static func talk_toll(d: MissionDirector, cast: TalkCast, warnings: Array) -> void:
	var lantern := d.rules.lantern
	if lantern != null and lantern.tolled:
		cast.now[&"tolled"] = true
	for w: WarningDirector in warnings:
		if w.rules != null and w.herald_open():
			cast.now[&"herald"] = true
			if d._talk_there(w.messenger):
				cast.put(&"herald", w.messenger)
	if lantern == null:
		return
	for h in lantern.heralds:
		if h.is_open():
			cast.now[&"herald"] = true
		if (h.is_open() or h.delivered) and d._talk_there(h.carrier):
			cast.put(&"herald", h.carrier)


## Mission Talk: where a scene of bystanders alone is sought -- by one of `runners`, else where the player looks, else at the foot of `bell`.
static func talk_bystanders(cast: TalkCast, runners: StringName, bell: BellNetwork) -> void:
	if cast.people.has(runners):
		cast.near[&"bystander"] = (cast.people[runners][0] as Person).ground_pos
	elif cast.eye != Vector2.INF:
		cast.near[&"bystander"] = cast.eye
	elif bell != null:
		cast.near[&"bystander"] = bell.foot


## The barred postern whose key the watchman holds is kept standing (R45): the frightened watchman unbars it (key_door()).
func needs_standing(s: Structure) -> bool:
	return s != null and s == _key_gate


## The map tags (board tags, spec §2), most important first:
## - whoever carries the warning, pointed at from the edge: WATCHMAN before he runs, BELLKEEPER once the keeper has it,
##   else MESSENGER (in place of v0.08's marker);
## - the bellkeeper while someone else carries it, pointed at while the messenger runs to him;
## - the bell tower, while it stands;
## - from the run on, a red diamond on each person near enough to see the carrier die (Crowd.nearest_witness()'s rule).
func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if phase == Phase.OVER or warning_dead or not _alive(messenger):
		return out
	var bell := crowd.bell
	var keeper: Person = bell.keeper if bell != null and _alive(bell.keeper) else null
	var herald := herald_open()
	out.append_array(carrier_tags())
	if keeper != null and keeper != messenger and not keeper.inside and not herald:
		out.append(MapTag.person(keeper, MARK_KEEPER, _keeper_label(), phase == Phase.RUN))
	if bell != null and is_instance_valid(bell.tower) and not bell.tower.destroyed and not herald:
		out.append(MapTag.place(bell.tower.center(), MARK_WATCHED, "BELL TOWER", bell.tower.height, false))
	out.append_array(witness_tags())
	return out


## The carrier's own tag (the Warning rework, I7: StarfallDirector draws the keeper, the tower and the Temple once for its three warnings): whoever carries
## the warning, pointed at from the edge, as tags() draws him. Empty when the warning is over or he is gone. Only reads.
func carrier_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if phase == Phase.OVER or warning_dead or not _alive(messenger):
		return out
	var bell := crowd.bell
	var keeper: Person = bell.keeper if bell != null and _alive(bell.keeper) else null
	var label := "MESSENGER"
	if messenger == keeper:
		label = _keeper_label()
	elif phase == Phase.OMEN or phase == Phase.STARE:
		label = "WATCHMAN"
	if herald_open():
		label = herald_label()  # v0.11.2: the bell has tolled: the keeper and the tower are no longer the errand
	out.append(MapTag.person(messenger, MARK_MESSENGER, label, true))
	return out


## From the run on, a red diamond on each person near enough to see the carrier die (none at a post: nobody runs yet). Only reads.
func witness_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if phase == Phase.OVER or warning_dead or not _alive(messenger):
		return out
	if phase == Phase.RUN or phase == Phase.DELIVERED:
		for p in witnesses():
			if not is_escort(p):  # (an escort wears his own tag)
				out.append(MapTag.person(p, MARK_WATCHED))
	return out


## The keeper's tag: while the bell lies and this warning would not be believed, it counts the lie down in mission seconds (god T1R, spec 4.3).
func _keeper_label() -> String:
	if lie_stops and crowd.is_bell_lying():
		return "BELLKEEPER - ALL IS WELL %s" % UiTheme.clock(crowd.lie_left() * (rules.clock_rate if rules != null else 1.0))
	return "BELLKEEPER"


## Everyone who would see the messenger die where they stand: living, out of doors, within Crowd.DOOM_WITNESS (the rule
## Crowd.nearest_witness() judges by). Only reads.
func witnesses() -> Array[Person]:
	var out: Array[Person] = []
	if not _alive(messenger):
		return out
	for group: Array[Person] in [crowd.citizens, crowd.soldiers]:
		for p in group:
			if is_instance_valid(p) and p != messenger and p.is_alive() and not p.inside and not on_lantern_errand(p) and not LawMark.unseen_by_all(p) \
					and p.ground_pos.distance_to(messenger.ground_pos) <= crowd.witness_reach(p, true) * crowd.mist_share(p.ground_pos, messenger.ground_pos):
				out.append(p)
	return out


## The hint's phase (board tags, spec §3): "bell" once the warning has reached the bell, "relay" while a witness carries
## it on, else "".
func hint_phase() -> String:
	if herald_open():
		return "herald"  # v0.11.2 (the Lantern's own line takes the plate by precedence; this one only names the phase)
	if phase == Phase.DELIVERED:
		return "bell"
	return "relay" if phase == Phase.RUN and relays > 0 else ""


## Every phase hint_phase() can return (Mission clarity, spec 6.1).
func hint_phases() -> PackedStringArray:
	return PackedStringArray(["", "herald", "bell", "relay"])


## What a cast does to the carrier (Mission clarity, spec 5.1; pre-flight I6): NONE when it does nothing to him (it does not reach him, or
## is no verb that moves him), MAYBE when it reaches him and could stop the warning (a kill in reach of him, a banish where the walls stop it,
## a calm), NOT when it reaches him and will not: a fright, Discord, a whisper or a lure only stops him until he is on his feet. Only reads.
enum Reach { NONE, MAYBE, NOT }
const STOPS_BANNER := "HE STOPS, BUT KEEPS THE WARNING"


func _carrier_reach(key: String, at: Vector2) -> Reach:
	# A kill that has just taken the carrier is the cast that counted: where he fell (waiting to be judged, or stopped by it).
	var fell := _fell_at
	if fell == Vector2.INF and stopped_how == "kill" and is_instance_valid(messenger):
		fell = messenger.ground_pos
	if fell != Vector2.INF and "kill" in MissionVerbs.verbs_of(key) and _may_kill(key, at, fell):
		return Reach.MAYBE
	if warning_dead or phase == Phase.OVER or not _alive(messenger) or messenger.inside:
		return Reach.NONE
	if not _cast_reaches(key, at, messenger.ground_pos):
		return Reach.NONE
	var verbs := MissionVerbs.verbs_of(key)
	if ("kill" in verbs and _may_kill(key, at, messenger.ground_pos)) or "calm" in verbs or ("banish" in verbs and walls_stop):
		return Reach.MAYBE
	var reworked := rework_reach  # the rework's rules: off, this reads as it always did (spec G9, W-R1)
	if dreams_stop and at_post() and "confuse" in verbs:
		return Reach.MAYBE  # he dreams it
	if reworked and "seal" in verbs:
		return Reach.NONE if at_post() else Reach.NOT  # a man at his post is no runner: only a runner, a relay or the keeper is held
	for v: String in ["scare", "confuse", "lead", "lure"]:
		# An ordinary loud cast does not frighten a soldier (pre-flight B1); every other hold takes him.
		if v in verbs and not (v == "scare" and messenger.soldier):
			# The watchman of a barred postern holds its key: a fright takes him out through it and the walls stop the warning (W3).
			if v == "scare" and key_door() != Vector2.INF:
				return Reach.MAYBE
			if v == "lead" and reworked:
				return _lead_reach(at)
			return Reach.NOT
	return Reach.NONE


## A whisper's reach on the carrier (the Warning rework, spec 7): judged by the man it took (`_whispered_at()`). MAYBE when it is the carrier and his goal
## lies outside the walls (W1), or when it is the postern's watchman led through his key (K2); NOT when it is the carrier and his goal lies inside;
## NONE when it took another. Only reads.
func _lead_reach(at: Vector2) -> Reach:
	var led := _whispered_at(at)
	if led == null or led != messenger:
		return Reach.NONE
	var goal := led.goal()
	if goal == Vector2.INF:
		return Reach.NONE
	if walls_stop and Walls.outside(goal):
		return Reach.MAYBE
	if lead_key and key_door() != Vector2.INF and not City.current().town().has_point(goal) \
			and led.ground_pos.distance_to(key_door()) <= KEY_WALK:
		return Reach.MAYBE
	return Reach.NOT


## Mission clarity (spec 5.1): a fright, Discord, a whisper or a lure on the carrier stops him only until he is back on his feet.
func why_not(key: String, at: Vector2) -> String:
	var bell := bell_why(key, at)
	if bell != "":
		return bell
	var burn := carrier_burn_why(key, at)
	if burn != "":
		return burn
	return STOPS_BANNER if _carrier_reach(key, at) == Reach.NOT else ""


## (final review) What a spark on the carrier does (MissionDirector.burn_why): "" with the rework's reach off, the warning over, or a cast that could stop him
## anyway (a kill in reach of him). Only reads, no RNG.
func carrier_burn_why(key: String, at: Vector2) -> String:
	if not rework_reach or warning_dead or phase == Phase.OVER:
		return ""
	return burn_why(key, at, [messenger], func() -> bool: return _carrier_reach(key, at) == Reach.MAYBE)


## (the Warning rework, T2, W-R3) What Blight on the bell tower does, honestly: TOLLED when the bell has tolled, SOONER when this warning's live carrier would reach
## the Temple sooner by the broken bell than by the intact one, else TIME. "" for any other key, any other structure, or with bell_breaks off. Only reads, no RNG.
## Each warning answers for its own carrier (StarfallDirector gathers them).
func bell_why(key: String, at: Vector2) -> String:
	if not bell_breaks or crowd == null or crowd.bell == null or not is_instance_valid(crowd.bell.tower):
		return ""
	if not "rot" in MissionVerbs.verbs_of(key) or BlightFx.target(crowd._env, at) != crowd.bell.tower:
		return ""
	if rules != null and rules.lantern != null and rules.lantern.tolled:
		return BELL_TOLLED
	return BELL_SOONER if _broken_sooner() else BELL_TIME


## This warning's live carrier would be at the Temple's door sooner by the broken bell than by the intact one. Only reads.
func _broken_sooner() -> bool:
	if warning_dead or phase == Phase.OVER or not _alive(messenger):
		return false
	var bell := crowd.bell
	var from := messenger.ground_pos
	var is_keeper := _alive(bell.keeper) and messenger == bell.keeper
	return _eta_broken(from, messenger.pace) < _eta_intact(from, messenger.pace, is_keeper)


## Real seconds from `from` to the Temple's door by the intact bell (spec 5): the run to the keeper, FOOT_WALK to the tower's foot, the climb, the
## descent, and the walk from the foot to the door at HERALD_SLOW. A keeper (`is_keeper`) needs no run, and one already climbing owes only what is left
## of it. Over the grid's own road, uncached (why_not may not refresh a cache). Only reads.
func _eta_intact(from: Vector2, pace := 1.0, is_keeper := false) -> float:
	var bell := crowd.bell
	var speed := maxf(Person.PANIC_SPEED * pace, 0.05)
	var total := 0.0
	if not is_keeper:
		var keeper_at: Vector2 = bell.keeper.ground_pos if _alive(bell.keeper) else bell.foot
		total += _road(from, keeper_at) / speed + FOOT_WALK
	elif bell.state != BellNetwork.State.CLIMBING:
		total += _road(from, bell.foot) / speed
	total += maxf(bell.climb - (bell.progress if bell.state == BellNetwork.State.CLIMBING else 0.0), 0.0)
	total += LanternWatch.HERALD_DESCEND
	total += _road(bell.foot, lantern_door()) / maxf(Person.PANIC_SPEED * pace * LanternWatch.HERALD_SLOW, 0.05)
	return total


## Real seconds from `from` to the Temple's door by the broken bell: the road at BROKEN_PACE, no climb and no descent. Only reads.
func _eta_broken(from: Vector2, pace := 1.0) -> float:
	return _road(from, lantern_door()) / maxf(Person.PANIC_SPEED * pace * BROKEN_PACE, 0.05)


## The length of the grid's road from `a` to `b`, straight where there is none; recomputed each time (MissionDirector.road_len() fills a cache). Only reads.
func _road(a: Vector2, b: Vector2) -> float:
	var grid: WalkGrid = crowd._grid if crowd != null else null
	if grid == null:
		return a.distance_to(b)
	var total := 0.0
	var at := a
	for pt in grid.path(a, b):
		total += at.distance_to(pt)
		at = pt
	return total + at.distance_to(b)


## The tour (board tags, spec §4): the watchman at the gate, then the bellkeeper.
func tour() -> Array:
	var out := []
	if _alive(watchman):
		out.append([watchman.ground_pos, "The watchman. When the star falls, he runs to warn the town."])
	var bell := crowd.bell
	if bell != null and _alive(bell.keeper):
		out.append([bell.keeper.ground_pos, "The bellkeeper. Warned, he rings the bell: the Lantern turns, and he runs for the Temple."])
	return out


## "Solved by": a kill's Authority (v0.08; shown, not saved). v0.11 M1: the omen no longer fades into a win (spec §7.3: dawn
## with the warning alive loses), so the Authorities that only delayed a warning still alive are reported for the record
## alone -- a lost night shows NOBODY (ResultsScreen.solved_text()).
func report() -> Dictionary:
	var by := PackedStringArray()
	if warning_dead and killed_by != "":
		by.append(PowerBook.authority_title(PowerBook.authority_of(killed_by)))
	elif not warning_dead:
		for a in PowerBook.AUTHORITIES:
			if delayed_by.has(a):
				by.append(PowerBook.authority_title(a))
	return {"solved_by": by, "relays": relays, "stopped_how": stopped_how}


func teardown() -> void:
	_release_escorts()
	if at_post():
		watchman.stay_left = 0.0  # a night that ends with the post held lets him go (no 999 s stay left behind)
	if is_instance_valid(crowd) and crowd._field != null and crowd._field.enemy_killed.is_connected(_on_killed):
		crowd._field.enemy_killed.disconnect(_on_killed)
	if is_instance_valid(rules) and rules.cast_made.is_connected(_on_cast):
		rules.cast_made.disconnect(_on_cast)
	# The bell waits for a relay only while the warning lives (v0.09: a crowd outlives an act).
	if is_instance_valid(crowd) and crowd.bell != null:
		crowd.bell.hold_on_death = false
	# A Herald is given back his pace and his day (v0.11.2).
	if is_instance_valid(_slowed):
		(_slowed as Person).statuses.erase(&"slow")
		if is_instance_valid(crowd) and (_slowed as Person).mind == Person.Mind.DUTY:
			crowd.off_duty(_slowed as Person)
	_slowed = null


## Veil (spec 5.2): the watchman who saw the omen and the messenger who carries it -- Blight makes him ill for a while, not sent home (MissionDirector.quarry()).
func quarry(p: Person) -> bool:
	return p != null and (p == watchman or p == messenger)


## Music by situation: the chase while the messenger runs.
func music_mood() -> StringName:
	return &"chase" if phase == Phase.RUN else &""
