class_name MaskDirector
extends MissionDirector
## The Mask (Tier 2, spec 5.3; plan 2 Task 3B with rulings R4, R5, R9, R12 and pre-flight B1, S17-S20, F10): find the hidden agent. Twelve
## suspects stand in four groups of three at four of the six PLACES (NightVariety draws the LAYOUT, the EYE_PLAN and the ROLE_PLAN). Two of
## them are Eyes of the Inquisition; each group also holds one timid and one aloof innocent (R5), and an untagged bystander stands by each
## group so a stranger's body is a fair wonder test (S20). MaskLedger holds the tells; WitnessLog says who saw which sign. This director is
## the world side: the suspects held in place, their reactions to a test as moves, the walk-out at LEAVE_AT, the warned escorted runs and the
## Temple door.
##
## - The tests (S19): an event that shows a body, a fire, a wonder or fallen goods (a Windfall in goods mode) is a WONDER test; else one of a
##   loud power, of madness, of the underworld or of plague (B1: Blight is Veil's only fear test) is a FEAR test. Each group is tested once per
##   sign kind (MaskLedger). A test the ledger takes moves each suspect who saw it: `home` runs from the sign, `temple` runs toward the Temple
##   for FEAR_RUN s and stops, `stare` steps up to the sign and watches, `pass` looks once and walks away. They all come back to their stand.
## - Harm (S18): a suspect who is not an Eye dies, is wounded, burns, is made ill or is lifted out of his place. That warns both Eyes (the
##   banner INNOCENT_BANNER). A lure, a sleep, a whisper, a fright or a test's reaction is not harm. A stranger's harm warns no one. An Eye
##   stopped in sight of the other Eye's group warns the other (SEEN_BANNER); unseen, nobody.
## - A warned Eye runs at once (R4): by a route of at least MIN_RUN seconds through one of the places (the two routes at least APART apart,
##   the runners kept at least APART apart as they run), with two wardens at his heels closing to CLOSE. The escort shields him (R4a): a
##   single-target kill, or a hold of his alone (sleep, lure, whisper, confusion), fails while a warden is within SHIELD_R of him and not
##   held or down too; a strike that takes his wardens as well (a wide sleep, a Doom or a Smite on all of them, a lift) goes through.
## - At LEAVE_AT every suspect walks for the Temple (R4b), the innocents too, so leaving tells nothing; each arrives about WALK_SECONDS
##   later, an innocent going inside. An Eye who reaches the door files the report (the loss) unless a No Leaving seals it: then he waits.
## - The mask (R19, the user 2026-12-04): a suspect the ledger has not unmasked, and who is not running, shrugs off whatever the god does to him,
##   as if a warden stood beside him -- every suspect alike, so it tells nothing. A death is spared (_shield), a WIDE one and one no cast
##   claims (fire, plague, a hound) too: the decision on area deaths, so that a wide strike over a group never stops its Eye by a guess and
##   guessing never pays. A hold is shaken off, a lift sets him back where he stood, a burning is put out (_shrug); Blight and Slumber pass him
##   over (keeps_alive). So harm (S18) can only come to an innocent by a death no shield could spare. Only an unmasked Eye can be killed or held.
## - The tests also count No Leaving: being walled in is a FEAR test of its own kind (WALL, R21), and a Skylift is a WONDER (VANISHING, R20), seen
##   best on each group's far bystander, who stands out of a lift's reach of its members and in their sight. Breath's air is no test of its own:
##   its body is (R21; the body comes CHOKE s after the air lands, past the log's settling, so the air would use the DEATH kind up first).
## - Fleeing past the walls is no harm and no stop for a masked suspect (R22): every reaction's run is kept inside the walls (_kept_in()).
## - Stopped = dead, taken out of the walls, or led out of a gate. Win: both stopped (the first objective, so a win beats a loss in a step).
## Only tags(), strip_rows(), threats(), the hint reads and the query helpers are reads; they change nothing (ClarityKit.assert_read_only).

const DAY_ONLY := true

## A test sets it in Kit.world()'s `before`; -1 draws from NightVariety.
static var forced_layout := -1

## The six vetted places (open ground; the three of a group on a ring of RING, the bystander outward between two of them, walkable and
## with a road to the Temple's door of 16 to 26 u, tests/test_mask.gd checks each): the east lane, the south-east plaza, the south-west
## lane, the market's south side, the lane behind the Temple, the north-east corner.
const PLACES: Array[Vector2] = [Vector2(13.0, 2.0), Vector2(12.0, 8.0), Vector2(-6.0, 9.0), Vector2(1.0, 10.5), Vector2(1.25, -13.5),
	Vector2(13.5, -11.5)]
## The vetted draws of four PLACES (group i stands at the i-th).
const LAYOUTS := [[0, 1, 2, 3], [1, 2, 3, 4], [2, 3, 4, 5], [3, 4, 5, 0], [4, 5, 0, 1], [5, 0, 1, 2]]
## Which two of the four groups hide an Eye.
const EYE_PLANS := [[0, 1], [0, 2], [0, 3], [1, 2], [1, 3], [2, 3]]
## Who stands in which slot of a group: 0 the timid innocent, 1 the aloof innocent, 2 the third (an Eye in a group of the EYE_PLAN, else plain);
## group g turns the plan by g.
const ROLE_PLANS := [[0, 1, 2], [1, 2, 0], [2, 0, 1], [0, 2, 1], [2, 1, 0], [1, 0, 2]]
## Where the camera rests: among the places.
const CAMERA_AT := Vector2(4.0, 2.0)

const GROUPS := 4
## The ring of a group: its three stand on an arc of it, ARC (50 deg) apart, 0.80 between neighbours, facing the far bystander (R19: a strike
## that takes two of them is shrugged off by both). The bystander stands in the middle of it: 0.95 from each of the three, past a Doom's reach
## (0.8) and inside a death's sight (1.5), so his body is seen by all three (S20).
const RING := 0.95
const ARC := 0.8726646
## Each PLACE's facing (radians): the way its arc opens and its far bystander stands, vetted open ground inside the walls.
const FACES: Array[float] = [PI, PI * 11.0 / 12.0, PI, PI * 1.5, PI * 5.0 / 6.0, PI * 5.0 / 6.0]
## R20: the far bystander stands FAR from the place on its facing: 2.80 from the nearest member (out of a Skylift's 2.5) and 3.22 from the farthest
## (inside the day's quiet-sign sight, 3.75, with room for the half step a member strays as he talks), so a lift on him takes nobody of the group
## and all three see it.
const FAR := 3.75

## Spec 5.3's numbers.
const LEAVE_AT := 180.0
const WALK_SECONDS := 40.0
const FEAR_RUN := 4.0
const MIN_RUN := 35.0
const RUN_PACE := 0.625
const ESCORT := 2
## The soldiers nearest the Eye a pair is chosen from (the two with the shortest road to him).
const ESCORT_PICKS := 8
const CLOSE := 0.4
## The wardens run faster than the Eye (a duty's pace times this) so they catch him up from wherever they stood.
const ESCORT_PACE := 1.5
const APART := 2.4
const SHIELD_R := 1.0
## How far a struck Eye may stand past a cast's reach and still be its man: the step he takes between the cast and his death.
const ROAM := 0.2
## Seconds between looks at the people, how near the door an Eye must come to report, how near a waypoint counts as reached.
const TICK := 0.25
const REPORT_R := 1.0
const WAYPOINT_R := 1.2
## How long after an Eye is stopped the log is asked who saw it (a loud sign settles for 0.5 s).
const CAUSE_WAIT := 1.2
## A suspect set down farther than this between two looks was lifted.
const JUMP := 3.0

## The reactions' numbers: how far `home` and `pass` go from the sign, how near `stare` steps up to it, and each one's seconds: moving, then
## in all (it then walks back to its stand).
const HOME_AWAY := 4.0
const HOME_RUN := 3.0
const HOME_ALL := 8.0
const STARE_NEAR := 1.0
const STARE_RUN := 2.0
const STARE_ALL := 6.0
const PASS_AWAY := 3.0
const PASS_RUN := 5.0
const PASS_ALL := 8.0
const FEAR_ALL := 8.0
const STROLL := 0.4
const BACK := 0.6
## R22: a reaction's run ends this far inside the walls at least; one that would not is turned toward the town TURN_STEP (radians) at a time.
const WALL_ROOM := 1.0
const TURN_STEP := 0.5236

const INNOCENT_BANNER := "AN INNOCENT - THE EYES ARE RUNNING"
const SEEN_BANNER := "SEEN - THE OTHER EYE RUNS"
const LEAVE_BANNER := "THEY WALK FOR THE TEMPLE - STOP THE EYES"
const REPORT_BANNER := "AN EYE REACHES THE TEMPLE"
## The why-not words (3C): a group in reach has reacted to this kind of sign already, or too few of it saw the cast. Neither names an Eye.
const HELD_BANNER := "THEY HAVE SEEN THAT - TRY ANOTHER SIGN"
const FEW_BANNER := "NOT ALL OF THEM SAW IT"
const SHIELD_BANNER := "HIS ESCORT TURNS IT AWAY - TAKE THEM TOO"
## R19: a strike aimed at a masked suspect alone (he shrugs it off).
const MASK_BANNER := "HE SHRUGS IT OFF - UNMASK HIM FIRST"

## Strikes that take one man: a mark takes the one it is laid on and nobody standing by him.
const SINGLE := ["deathmark"]
## Signs whose air is no test, only the body they leave (R21: Breath's choking kills CHOKE s after it lands).
const BODY_ONLY := ["breath"]

## The tag colours: an unmasked or running Eye red, a suspect gold, a cleared one grey.
const MARK_EYE := LegendPanel.DANGER
const MARK_SUSPECT := LegendPanel.TARGET
const MARK_CLEARED := LegendPanel.NOT_YET

## The night's layout stream (S15): a test sets it in Kit.world()'s `before`; else NightVariety.of(crowd, MASK) at setup.
var variety: NightVariety = null
## The LAYOUTS, EYE_PLANS and ROLE_PLANS indices drawn.
var layout := -1
var eye_plan := -1
var role_plan := -1
## The places of the four groups (group i stands at places[i]).
var places: Array[Vector2] = []
## Each group's three suspects (index = group; mutated in place only -- the ledger holds these arrays by reference: the dead are dropped).
var groups: Array = []
## Every suspect of the night (never dropped, a body may be freed: read each through MissionDirector._alive()), and the two Eyes.
var suspects: Array = []
var eyes: Array[Person] = []
## The untagged bystander of each group (a stranger: a body of his is a wonder test and warns no one).
var bystanders: Array = []
## R20: the far bystander of each group (index = group): a stranger out of a lift's reach of the group and in its sight.
var far_bystanders: Array = []
## Each group's facing (FACES of its place).
var faces: Array[float] = []
var ledger: MaskLedger
## Who saw which sign (S22: never `log`, which would shadow @GlobalScope.log()).
var witness_log: WitnessLog
## The Temple (its structure), read once at setup: an innocent at the walk-out is held in it (t2review A).
var temple: Structure

## A suspect's instance id -> his Person, his role, his group, his stand, his own pace and the health he began with.
var _person := {}
## The Eyes' instance ids (a read that outlives a freed body).
var _eye_ids := {}
var _role := {}
var _group := {}
var _stand := {}
var _pace0 := {}
var _hp0 := {}
var _last_pos := {}
## Instance id -> the reaction moving him now ({"r", "t1", "t2", "stopped"}), and the last one he made.
var _moves := {}
var _last := {}
## The warned Eyes' runs, by instance id: {"pts": waypoints ending at the door, "i": the leg, "secs": each leg's seconds, "wardens": the escort,
## "wait": held back to keep the runners apart, "last": where he stood a look ago}.
var _run := {}
## The Eyes already stopped (latched), and those stopped a moment ago whose cause the log may not have heard yet: {"eye", "until"}.
var _stopped := {}
var _pending: Array[Dictionary] = []
var _harm_seen := false
var _departed := false
var _filed := false
var _paces := {}
## Events heard from the WitnessLog and not yet offered.
var _queue: Array[Dictionary] = []
var _clock := 0.0
var _tick_in := 0.0


static func make_def() -> MissionDef:
	var m := MissionBook._tier2(MissionBook.MASK, "The Mask", PackedStringArray(["Two Eyes hide among twelve people.",
		"Stop them before they reach the Temple."]))
	m.slots = 4
	m.goal = "Find the two Eyes of the Inquisition among twelve suspects and stop them before they reach the Temple"
	m.goal_label = "Two Eyes stopped"
	m.lose = "An Eye reaches the Temple, or dawn comes"
	m.camera_at = CAMERA_AT
	m.intro_from = m.camera_at + Vector2(0.0, 6.0)
	m.default_loadout = PackedStringArray(["doom", "slumber", "wisp", "smite"])
	m.director = MaskDirector
	m.lantern = LanternWatch.KIND_WATCH
	m.win_title = "THE SEER"
	m.lose_titles = {"report": "THE EYES REACH THE TEMPLE"}
	m.make_objectives = func() -> Array[Objective]:
		var out: Array[Objective] = [StarsObjective.new("Two Eyes stopped", "mask", "Eyes stopped"),
			EventObjective.new("report", "", "report"), ClockObjective.new(false, "Dawn", "dawn")]
		return out
	return m


func _begin() -> void:
	temple = _building_at(Places.at(&"temple"))
	witness_log = WitnessLog.new().setup(rules, crowd)
	witness_log.event_logged.connect(_on_event)
	witness_log.building_event_logged.connect(_on_event)
	if variety == null:
		variety = NightVariety.of(crowd, MissionBook.MASK)
		if forced_layout >= 0:
			variety = NightVariety.fixed([forced_layout], crowd._seed if crowd != null else 0, MissionBook.MASK)
	var picked: Array = variety.pick(LAYOUTS)
	layout = LAYOUTS.find(picked)
	var eye_groups: Array = variety.pick(EYE_PLANS)
	eye_plan = EYE_PLANS.find(eye_groups)
	var roles_in: Array = variety.pick(ROLE_PLANS)
	role_plan = ROLE_PLANS.find(roles_in)
	for k: int in picked:
		places.append(PLACES[k])
		faces.append(FACES[k])
	timeline = _new_timeline()
	timeline.add(LEAVE_AT, "leave", "The suspects walk out", _leave)
	# The report: filed when an Eye reaches the door (_file_report()); until then it is not on the strip (its guard) and never comes.
	timeline.add(1.0e9, "report", "An Eye reaches the Temple", Callable(), func() -> bool: return _filed)
	var taken: Array = []
	var roles := {}
	for g in GROUPS:
		var members: Array[Person] = []
		groups.append(members)
		var near := _lay_near(places[g], 3, taken)
		var stands := stands_of(g)
		for j in 3:
			if j >= near.size():
				break
			var p: Person = near[j]
			taken.append(p)
			var slot := int(roles_in[(j + g) % 3])
			var role := MaskLedger.Role.TIMID
			if slot == 1:
				role = MaskLedger.Role.ALOOF
			elif slot == 2:
				role = MaskLedger.Role.EYE if eye_groups.has(g) else MaskLedger.Role.PLAIN
			_appoint(p, g, stands[j], role)
			members.append(p)
			roles[p.get_instance_id()] = role
			if role == MaskLedger.Role.EYE:
				eyes.append(p)
				_eye_ids[p.get_instance_id()] = true
		var by := _lay_near(places[g], 1, taken)
		if not by.is_empty():
			taken.append(by[0])
			bystanders.append(by[0])
			_set_down_person(by[0], bystander_at(g))
		var far := _lay_near(far_bystander_at(g), 1, taken)
		if not far.is_empty():
			taken.append(far[0])
			far_bystanders.append(far[0])
			_set_down_person(far[0], far_bystander_at(g))
	ledger = MaskLedger.new().setup(groups, roles)
	for v: Variant in suspects:
		_last_pos[(v as Person).get_instance_id()] = (v as Person).ground_pos
	rules.banner.emit("TWO EYES HIDE AMONG TWELVE")


## The three stand points of group `g`: on an arc of the ring round its place, ARC apart, facing its far bystander; walkable.
func stands_of(g: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for j in 3:
		out.append(_walkable(places[g] + Vector2.from_angle(faces[g] + float(j - 1) * ARC) * RING))
	return out


## Where group `g`'s bystander stands: in the middle of its ring.
func bystander_at(g: int) -> Vector2:
	return _walkable(places[g])


## Where group `g`'s far bystander stands (R20): FAR out on its facing.
func far_bystander_at(g: int) -> Vector2:
	return _walkable(places[g] + Vector2.from_angle(faces[g]) * FAR)


## `p` is a suspect of group `g` at `stand`: set down there on duty, held, steady.
func _appoint(p: Person, g: int, stand: Vector2, role: int) -> void:
	var id := p.get_instance_id()
	_person[id] = p
	_role[id] = role
	_group[id] = g
	_stand[id] = stand
	_pace0[id] = p.pace
	_hp0[id] = p.health
	suspects.append(p)
	_set_down_person(p, stand)
	p.deathless = Callable(self, "_shield")  # R19: the mask spares him until he is unmasked; R4a's escort after he runs


func _set_down_person(p: Person, at: Vector2) -> void:
	p.go_duty(at)
	_set_down(p, at)
	p.fearless_left = maxf(p.fearless_left, HarvestDirector.HOLD_POST)


func _on_event(e: Dictionary) -> void:
	_queue.append(e)


## One step: the log's clock, the signs offered to the ledger, harm and stops judged, the people looked at every TICK, the clock.
func step(delta: float) -> void:
	_clock += delta
	_shrug()
	witness_log.step(delta)
	var q := _queue
	_queue = []
	for e in q:
		_offer(e)
	_poll_harm()
	_poll_stopped()
	_tick_in -= delta
	if _tick_in <= 0.0:
		_tick_in = TICK
		_tick()
	_step_leaving()
	timeline.step(delta)
	for v: Variant in suspects:
		if _alive(v):
			_last_pos[(v as Person).get_instance_id()] = (v as Person).ground_pos


# --- the signs ---

## Which test a sign is (S19), "" for none: a body, a fire, a wonder, a lift (R20) or fallen goods is a wonder; else a loud power, madness, the
## underworld, plague (B1) or a wall (No Leaving, R21) is a fear -- but Breath's air alone is none (BODY_ONLY, R21: its body is the test). Reads
## the event and the Rules' casts only.
func test_of(e: Dictionary) -> StringName:
	var kind: StringName = e.get("kind", &"")
	if kind == &"":
		return &""
	var body := false
	for v: Variant in e.get("victims", []):
		body = body or is_instance_valid(v)
	if body or kind == &"fire" or kind == &"wonder" or kind == &"vanishing" or _goods(e):
		return &"wonder"
	var key := String(e.get("key", ""))
	if BODY_ONLY.has(key):
		return &""
	if kind in [&"madness", &"underworld", &"plague", &"wall"] or (key != "" and not PowerBook.is_quiet(key)):
		return &"fear"
	return &""


## A Windfall in goods mode (its crates fall): read from the newest Windfall cast's effect.
func _goods(e: Dictionary) -> bool:
	if String(e.get("key", "")) != "windfall" or rules == null:
		return false
	for i in range(rules._casts.size() - 1, -1, -1):
		var c: Dictionary = rules._casts[i]
		if String(c.get("key", "")) != "windfall":
			continue
		var fx: Variant = c.get("fx")
		return is_instance_valid(fx) and "cargo" in (fx as Object) and String((fx as Object).get("cargo")) == "goods"
	return false


## A sign: tested once per group by the ledger; what it takes moves the suspects who saw it.
func _offer(e: Dictionary) -> void:
	var test := test_of(e)
	if test == &"":
		return
	var seen: Array[Person] = []
	# A wall tests those it walls in (R21): the witnesses inside its circle.
	var walled := Crowd._cast_radius(String(e.get("key", ""))) if e.kind == &"wall" else INF
	for v: Variant in e.get("witnesses", []):
		if _alive(v) and (v as Person).ground_pos.distance_to(e.at) <= walled:
			seen.append(v as Person)
	for g in groups.size():
		_prune(g)
		var r := ledger.test(g, test, e.kind, seen)
		if r.result != &"tested":
			continue
		for id: int in r.reactions:
			var p: Variant = _person.get(id)
			if _alive(p):
				_react(p as Person, r.reactions[id], e.at)


## A suspect's reaction to a test as a move (a run is a duty at his own pace; a stroll at STROLL of it).
func _react(p: Person, r: StringName, at: Vector2) -> void:
	var id := p.get_instance_id()
	_last[id] = r
	if _run.has(id) or _departed or p.inside:
		return
	var away := p.ground_pos - at
	away = away.normalized() if away.length() > 0.01 else Vector2.RIGHT
	var run_s := 0.0
	var all_s := 0.0
	var to := p.ground_pos
	var pace := float(_pace0.get(id, 1.0))
	match r:
		&"home":
			to = p.ground_pos + away * HOME_AWAY
			run_s = HOME_RUN
			all_s = HOME_ALL
		&"temple":
			to = p.ground_pos + (lantern_door() - p.ground_pos).normalized() * (Person.PANIC_SPEED * pace * FEAR_RUN)
			run_s = FEAR_RUN
			all_s = FEAR_ALL
		&"stare":
			pace *= STROLL
			if p.ground_pos.distance_to(at) > STARE_NEAR:
				to = at + away * STARE_NEAR
			run_s = STARE_RUN
			all_s = STARE_ALL
		&"pass":
			pace *= STROLL
			to = p.ground_pos + away * PASS_AWAY
			run_s = PASS_RUN
			all_s = PASS_ALL
		_:
			return
	_moves[id] = {"r": r, "t1": _clock + run_s, "t2": _clock + all_s, "stopped": false}
	if p.held_by_god() or p.is_asleep():
		return  # the god has him; he goes back to his stand when he is free
	p.pace = pace
	p.go_duty(_walkable(_kept_in(p.ground_pos, to)))


## R22: a run from `from` to `to` kept inside the walls: as it is when it ends inside (WALL_ROOM to spare); else the same length turned toward
## the town (each TURN_STEP either way, nearest first); else shortened until it ends inside; else `from`.
func _kept_in(from: Vector2, to: Vector2) -> Vector2:
	var way := to - from
	var len := way.length()
	if len < 0.01 or _in_walls(from, way):
		return to
	var dir := way / len
	for k in range(1, 7):
		for side: float in [1.0, -1.0]:
			var turned := dir.rotated(side * TURN_STEP * float(k)) * len
			if _in_walls(from, turned):
				return from + turned
	for f: float in [0.75, 0.5, 0.25]:
		if _in_walls(from, way * f):
			return from + way * f
	return from


## The run `way` from `from` stays inside the walls, WALL_ROOM past its end too.
static func _in_walls(from: Vector2, way: Vector2) -> bool:
	var n := way.normalized() if way.length() > 0.01 else Vector2.ZERO
	for f: float in [0.5, 1.0]:
		if Walls.outside(from + way * f):
			return false
	return not Walls.outside(from + way + n * WALL_ROOM)


## The reaction `p` made last (&"" for none yet): home, temple, stare or pass. A read for the tests and the policies.
func reacted_with(p: Person) -> StringName:
	return _last.get(p.get_instance_id(), &"")


## Group `g` loses its dead (in place: the ledger holds the array).
func _prune(g: int) -> void:
	var members: Array = groups[g]
	for k in range(members.size() - 1, -1, -1):
		if not _alive(members[k]):
			members.remove_at(k)


# --- harm and stops ---

## A suspect who is not an Eye comes to harm (S18): dead, wounded, burning, ill or lifted out of his place. Warns both Eyes once.
func _poll_harm() -> void:
	if _harm_seen:
		return
	for id: int in _person:  # by id: a killed Eye whose body is freed is still an Eye (eyes.has(freed) is an error and false)
		if _eye_ids.has(id):
			continue
		if _harmed(_person[id]):
			_harm_seen = true
			_warn_all(INNOCENT_BANNER)
			return


## Harm (S18) to `v`: dead, wounded, burning, ill or lifted out of his place -- but a masked suspect (every innocent: none is ever unmasked) shrugs all
## of it off but a death no shield could spare (R19), and fleeing past the walls is no harm (R22).
func _harmed(v: Variant) -> bool:
	if not _alive(v):
		return true
	var p := v as Person
	if p.inside or masked(p):
		return false
	var id := p.get_instance_id()
	if p.health < float(_hp0.get(id, 1.0)) - 0.001 or p.burning() or p.home_sick or p.sick_left > 0.0 or p.ill_left() > 0.0:
		return true
	return p.ground_pos.distance_to(_last_pos.get(id, p.ground_pos)) > JUMP


## `v`, an Eye, is out of the night: dead, freed, taken out of the walls or sent off the map. A masked one past the walls fled there (R22): he is
## walked back, not stopped.
func _is_stopped(v: Variant) -> bool:
	if not _alive(v):
		return true
	var p := v as Person
	return is_leaving(p) or (not p.inside and not masked(p) and Walls.outside(p.ground_pos))


## R19: whether `p` is a suspect who still wears his mask -- alive, not unmasked by the ledger and not running (a running Eye has his escort, R4a).
## Every innocent is (none is ever unmasked). A read.
func masked(p: Person) -> bool:
	if not _alive(p) or not _person.has(p.get_instance_id()):
		return false
	var id := p.get_instance_id()
	return not _run.has(id) and not _stopped.has(id) and (ledger == null or ledger.masked(p))


## Blight and Slumber pass a masked suspect over (Crowd.spared()), as his mask would turn them away.
func keeps_alive(p: Person) -> bool:
	return masked(p)


## R19, at the start of every step: each masked suspect shrugs off what the god has done to him since the last -- a hold is shaken off, a lift
## (a jump past JUMP) sets him back where he stood, a burning is put out, a wound closes, and a fright the god laid on him (a burning's run) ends.
## His death is spared in _shield(). Every suspect alike, so it tells nothing.
func _shrug() -> void:
	for id: int in _person:
		var v: Variant = _person[id]
		if not _alive(v) or (v as Person).inside or not masked(v as Person):
			continue
		var p := v as Person
		_shake_off(p)
		var last: Vector2 = _last_pos.get(id, p.ground_pos)
		if p.ground_pos.distance_to(last) > JUMP:
			_set_down(p, last)
		if p.burning():
			p.statuses.erase(Burning.STATUS)
		p.statuses.erase(&"frail")
		if p.health < float(_hp0.get(id, p.health)):
			p.health = float(_hp0.get(id, p.health))
		if p.mind == Person.Mind.PANIC or p.mind == Person.Mind.FLEE:
			p.go_duty(p.ground_pos)  # the next look walks him back to his place
			p.fearless_left = maxf(p.fearless_left, HarvestDirector.HOLD_POST)


## An Eye newly stopped: his escort let go, the cause asked (the log hears a loud sign half a second late); one stopped in sight of the other
## Eye's group warns the other.
func _poll_stopped() -> void:
	for v: Variant in eyes:
		var id := (v as Object).get_instance_id() if is_instance_valid(v) else 0
		if id != 0 and not _stopped.has(id) and _is_stopped(v):
			_stopped[id] = true
			_release(v)
			if is_instance_valid(v) and (v as Person).is_alive() and not is_leaving(v):
				send_off(v)
			_pending.append({"eye": v, "until": _clock + CAUSE_WAIT})
	var keep: Array[Dictionary] = []
	for p: Dictionary in _pending:
		var eye: Variant = p.eye
		var e: Dictionary = witness_log.cause_of(eye as Person) if is_instance_valid(eye) else {}
		if not e.is_empty():
			_warn_if_seen(eye as Person, e)
		elif _clock < float(p.until):
			keep.append(p)
	_pending = keep


func _warn_if_seen(eye: Person, e: Dictionary) -> void:
	for v: Variant in eyes:
		if v == eye or not is_instance_valid(v) or _stopped.has((v as Object).get_instance_id()):
			continue
		var g := int(_group.get((v as Object).get_instance_id(), -1))
		if g < 0:
			continue
		for w: Variant in e.get("witnesses", []):
			if _alive(w) and (groups[g] as Array).has(w):
				if _warn_eye(v as Person):
					rules.banner.emit(SEEN_BANNER)
				break


## Whether `eye` is stopped (dead, lifted out of the town, or led out of a gate): a read.
func stopped(eye: Person) -> bool:
	return not is_instance_valid(eye) or _stopped.has(eye.get_instance_id()) or _is_stopped(eye)


## Both Eyes not yet running run now (their two routes planned together); the banner once when someone did.
func _warn_all(banner: String) -> void:
	var fresh: Array[Person] = []
	for v: Variant in eyes:
		if is_instance_valid(v) and not stopped(v as Person) and not _run.has((v as Object).get_instance_id()):
			fresh.append(v as Person)
	if fresh.is_empty():
		return
	if fresh.size() == 2:
		var plan := _plan_pair(fresh[0], fresh[1])
		_start(fresh[0], plan.a)
		_start(fresh[1], plan.b)
	else:
		_warn_eye(fresh[0])
	rules.banner.emit(banner)


# --- the runs ---

## `eye` runs now, alone (false when he already did): a route planned for him by himself.
func _warn_eye(eye: Person) -> bool:
	var id := eye.get_instance_id()
	if _run.has(id) or _stopped.has(id):
		return false
	var other_wp := Vector2.INF
	for r: Dictionary in _run.values():
		other_wp = (r.pts as Array)[0]
	_start(eye, _plan_route(eye, other_wp))
	return true


## `eye` begins his run along `plan`: two wardens from the nearest free soldiers (new ones at the Temple door when the town has none), the
## escort's shield, and the first leg.
func _start(eye: Person, plan: Dictionary) -> void:
	var id := eye.get_instance_id()
	var wardens: Array[Person] = []
	var busy_now: Array = suspects.duplicate()
	for r: Dictionary in _run.values():
		busy_now.append_array(r.wardens)
	var pool := _free_soldiers(eye.ground_pos, ESCORT_PICKS, busy_now, false)
	var by_road := {}
	for w in pool:
		by_road[w] = road_len(w.ground_pos, eye.ground_pos)
	pool.sort_custom(func(a: Person, b: Person) -> bool: return float(by_road[a]) < float(by_road[b]))
	for w in pool.slice(0, ESCORT):
		take_soldier(w)
		wardens.append(w)
	while wardens.size() < ESCORT:
		var w := crowd.add_soldier(_walkable(lantern_door()))
		w.send_to_post(w.ground_pos)
		wardens.append(w)
	for w in wardens:
		w.fearless_left = maxf(w.fearless_left, HarvestDirector.HOLD_POST)
		w.pace = ESCORT_PACE
	_run[id] = {"pts": plan.pts, "i": 0, "secs": plan.secs, "wardens": wardens, "wait": false, "last": eye.ground_pos}
	eye.deathless = Callable(self, "_shield")
	_moves.erase(id)
	eye.chat_at = Vector2.INF
	eye.pace = RUN_PACE
	eye.go_duty(plan.pts[0])


## The polyline of a run from `from` through `via` to the door.
func _polyline(from: Vector2, via: Vector2, door: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array([from])
	if crowd._grid != null:
		out.append_array(crowd._grid.path(from, via))
		out.append(via)
		out.append_array(crowd._grid.path(via, door))
	else:
		out.append(via)
	out.append(door)
	return out


## Where a runner is each half second of his run along `poly` at `speed` (u/s), the last END_ZONE round the door left out (the runners meet there; the
## stagger of their arrival and the hold-back keep them apart).
static func _positions(poly: PackedVector2Array, speed: float, door: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var step := speed * 0.5
	var seg := 1
	var cur := poly[0]
	var travelled := 0.0
	var total := 0.0
	for i in range(1, poly.size()):
		total += poly[i - 1].distance_to(poly[i])
	while travelled <= total and seg < poly.size():
		if cur.distance_to(door) > 4.0:
			out.append(cur)
		else:
			break
		# advance `step` along the polyline
		var to_go := step
		while to_go > 0.0 and seg < poly.size():
			var d := cur.distance_to(poly[seg])
			if d <= to_go:
				to_go -= d
				cur = poly[seg]
				seg += 1
			else:
				cur = cur.move_toward(poly[seg], to_go)
				to_go = 0.0
		travelled += step
	return out


## The two runs never nearer than APART at the same moment (before the door's zone).
static func _clear_of(pa: Array[Vector2], pb: Array[Vector2]) -> bool:
	for k in mini(pa.size(), pb.size()):
		if pa[k].distance_squared_to(pb[k]) < APART * APART:
			return false
	return true


## The two Eyes' routes planned together: for each, one place to run through (first found, in a fixed order), the run at least MIN_RUN seconds at
## the run's pace, the two places at least APART apart, and the two roads never nearer than APART (but at the door). {"a": plan, "b": plan}; the
## first pair whose lengths fit when none is clear of the other.
func _plan_pair(a: Person, b: Person) -> Dictionary:
	var door := lantern_door()
	var speed := Person.PANIC_SPEED * RUN_PACE
	var need := MIN_RUN * speed + 1.0
	var fallback := {}
	var n := PLACES.size()
	for ka in n:
		var wa := _walkable(PLACES[ka])
		if wa.distance_to(a.ground_pos) < 6.0:
			continue
		var pa := _polyline(a.ground_pos, wa, door)
		var la := road_len(a.ground_pos, wa) + road_len(wa, door)
		if la < need:
			continue
		var sa := _positions(pa, speed, door)
		for kb in n:
			var wb := _walkable(PLACES[kb])
			if kb == ka or wb.distance_to(b.ground_pos) < 6.0 or wb.distance_to(wa) < APART:
				continue
			var lb := road_len(b.ground_pos, wb) + road_len(wb, door)
			if lb < need:
				continue
			var plan := {"a": {"pts": [wa, door], "secs": [road_len(a.ground_pos, wa) / speed, road_len(wa, door) / speed]},
				"b": {"pts": [wb, door], "secs": [road_len(b.ground_pos, wb) / speed, road_len(wb, door) / speed]}}
			if fallback.is_empty():
				fallback = plan
			if _clear_of(sa, _positions(_polyline(b.ground_pos, wb, door), speed, door)):
				return plan
	if not fallback.is_empty():
		return fallback
	var one := _plan_route(a, Vector2.INF)
	return {"a": one, "b": _plan_route(b, (one.pts as Array)[0])}


## A route for `eye` alone from where he stands: through one place and on to the door, at least MIN_RUN seconds at the run's pace, its waypoint at
## least APART from `other_wp`. {"pts": [...], "secs": [leg seconds]}.
func _plan_route(eye: Person, other_wp: Vector2) -> Dictionary:
	var door := lantern_door()
	var speed := Person.PANIC_SPEED * RUN_PACE
	var from := eye.ground_pos
	var best := {}
	var best_len := -1.0
	for k in PLACES.size():
		var w := _walkable(PLACES[k])
		if w.distance_to(from) < 6.0 or (other_wp != Vector2.INF and w.distance_to(other_wp) < APART):
			continue
		var a := road_len(from, w)
		var b := road_len(w, door)
		if a + b > best_len:
			best_len = a + b
			best = {"pts": [w, door], "secs": [a / speed, b / speed]}
		if a + b >= MIN_RUN * speed + 1.0:
			return {"pts": [w, door], "secs": [a / speed, b / speed]}
	return best if not best.is_empty() else {"pts": [door], "secs": [road_len(from, door) / speed]}


## Seconds `eye` still needs along his route (the leg he is on as he walks it, then the rest as planned).
func _left_secs(eye: Person) -> float:
	var run: Dictionary = _run[eye.get_instance_id()]
	var i := int(run.i)
	var left := walk_left(eye, (run.pts as Array)[i])
	for k in range(i + 1, (run.secs as Array).size()):
		left += float(run.secs[k])
	return left


## Every tick for a warned Eye: drive him along his route, bring the wardens to his heels, keep the runners apart.
func _drive_run(eye: Person) -> void:
	var id := eye.get_instance_id()
	var run: Dictionary = _run[id]
	var pts: Array = run.pts
	var i := int(run.i)
	if i < pts.size() - 1 and eye.ground_pos.distance_to(pts[i]) <= WAYPOINT_R:
		i += 1
		run.i = i
	var target: Vector2 = pts[i]
	var other := _other_runner(eye)
	if other != null:
		var d := eye.ground_pos.distance_to(other.ground_pos)
		if d < APART and _behind(eye, other):
			run.wait = true
		elif d >= APART + 0.4 or not _behind(eye, other):
			run.wait = false
	if run.wait:
		if not eye.anchor.is_equal_approx(eye.ground_pos):
			eye.go_duty(eye.ground_pos)
	elif not (eye.mind == Person.Mind.DUTY and eye.anchor.is_equal_approx(target)):
		eye.pace = RUN_PACE
		eye.go_duty(target)
	var heading := eye.ground_pos - (run.last as Vector2)
	run.last = eye.ground_pos
	heading = heading.normalized() if heading.length() > 0.001 else (target - eye.ground_pos).normalized()
	var k := 0
	for w: Variant in run.wardens:
		k += 1
		if not _alive(w) or (w as Person).inside:
			continue
		var ward := w as Person
		ward.fearless_left = maxf(ward.fearless_left, HarvestDirector.HOLD_POST)
		if ward.held_by_god() or ward.is_asleep() or ward.is_down():
			continue
		var want := _walkable(eye.ground_pos - heading * CLOSE + heading.orthogonal() * (CLOSE * (1.0 if k % 2 == 0 else -1.0)) * 0.5)
		if ward.mind != Person.Mind.DUTY:
			ward.go_duty(want)
		elif ward.ground_pos.distance_to(eye.ground_pos) > CLOSE + 0.1:
			ward.anchor = want
			ward.redirect(want)


## The other Eye while he runs and is not stopped, else null.
func _other_runner(eye: Person) -> Person:
	for v: Variant in eyes:
		if v != eye and _alive(v) and _run.has((v as Object).get_instance_id()) and not stopped(v as Person):
			return v as Person
	return null


## `eye` has farther to go than `other` (he waits to keep the runners apart; the one nearer the report goes on).
func _behind(eye: Person, other: Person) -> bool:
	var a := _left_secs(eye)
	var b := _left_secs(other)
	return a > b or (is_equal_approx(a, b) and eye.get_instance_id() > other.get_instance_id())


## The wardens of a stopped Eye go back to their posts.
func _release(v: Variant) -> void:
	if not is_instance_valid(v):
		return
	var id := (v as Object).get_instance_id()
	(v as Person).deathless = Callable()
	if not _run.has(id):
		return
	for w: Variant in _run[id].wardens:
		if _alive(w):
			(w as Person).pace = 1.0
			(w as Person).send_to_post((w as Person).post if (w as Person).post != Vector2.INF else (w as Person).ground_pos)
	_run[id].wardens = []


## The warden shield (R4a), asked by Person.die() before an Eye's death: true spares him (he falls and gets up). A warden is on guard when he
## stands within SHIELD_R of him, awake and his own man; with none, nothing shields him. The death is judged by the cast that struck him
## (_striking_cast); a death no cast claims (fire, plague, a hound, an old cast) is no strike the shield was made for, so it goes through.
## A mark takes only its man, so it is turned away; any other strike is turned away only when it misses a guard (_in_reach: the same reach
## that chose it).
func _shield(p: Person, kind: StringName) -> bool:
	var id := p.get_instance_id()
	if masked(p):
		# R19: the mask spares every death, wide or single, claimed by a cast or not; a strike that was his alone says why.
		p.statuses.erase(&"frail")
		p.statuses.erase(&"slow")
		var c := _striking_cast(p, kind)
		if not c.is_empty() and (SINGLE.has(String(c.key)) or _strike_reach(c) < SHIELD_R):
			rules.banner.emit(MASK_BANNER)
		return true
	if not _run.has(id) or _stopped.has(id):
		return false
	var guards := _guards(p)
	if guards.is_empty():
		return false
	var c := _striking_cast(p, kind)
	if c.is_empty():
		return false
	var spared := SINGLE.has(String(c.key))
	if not spared:
		for g in guards:
			if not _in_reach(c, g.ground_pos):
				spared = true
				break
	if spared:
		p.statuses.erase(&"frail")
		p.statuses.erase(&"slow")
		rules.banner.emit(SHIELD_BANNER)
	return spared


## The Rules cast that struck `p` with `kind`, {} for none: among every cast of that kind still on the Rules' books, newest first, the
## first that takes him -- a mark (SINGLE) the man its effect marked, wherever he walked to (by reach only once its effect is gone); any other
## cast when his death point lies within _in_reach() of it, ROAM wider. Rules credits a death by kind alone (credited_key, credit_near) and
## keeps no reach, so the casts are read off rules._casts.
func _striking_cast(p: Person, kind: StringName) -> Dictionary:
	if rules == null:
		return {}
	for i in range(rules._casts.size() - 1, -1, -1):
		var c: Dictionary = rules._casts[i]
		if not (Rules.POWER_KINDS.get(String(c.get("key", "")), []) as Array).has(kind):
			continue
		var fx: Variant = c.get("fx")
		if SINGLE.has(String(c.key)) and is_instance_valid(fx) and "marked" in fx:
			if fx.get("marked") == p:
				return c
		elif _in_reach(c, p.ground_pos, ROAM):
			return c
	return {}


## Whether the Rules cast `c` reaches what stands at `g`: within _strike_reach(c) of its point, `slack` wider. The shield asks both its
## questions with it -- whether this cast struck the Eye, whether it takes a guard -- so they never judge a cast by different reaches.
func _in_reach(c: Dictionary, g: Vector2, slack := 0.0) -> bool:
	var at: Vector2 = c.get("at", Vector2.INF)
	return at != Vector2.INF and at.distance_to(g) <= _strike_reach(c) + slack


## How far round its point the Rules cast `c` takes people: its danger radius (Crowd._cast_radius) and, for a Kill power, at least its kill
## reach as _may_kill() reckons it -- the larger of its level-1 area's r and KILL_R, its effect's own level kill radius (lv_kill_r), times a
## Gathered Storm's growth -- read off this cast's own effect, so an older cast keeps its level and growth.
func _strike_reach(c: Dictionary) -> float:
	var key := String(c.get("key", ""))
	var r := Crowd._cast_radius(key)
	if not "kill" in MissionVerbs.verbs_of(key):
		return r
	var kill := maxf(float(Targeting.area_at(key, 1).get("r", 0.0)), float(PowerBook.level_stat(key, 1, "KILL_R", 0.0)))
	var fx: Variant = c.get("fx")
	if is_instance_valid(fx):
		if "lv_kill_r" in fx:
			kill = maxf(kill, float(fx.get("lv_kill_r")))
		if "grow" in fx:
			kill *= maxf(1.0, float(fx.get("grow")))
	return maxf(r, kill)


## The wardens of `eye` on guard: alive, out of doors, within SHIELD_R of him, awake, his own man and on their feet.
func _guards(eye: Person) -> Array[Person]:
	var out: Array[Person] = []
	var run: Variant = _run.get(eye.get_instance_id())
	if run == null:
		return out
	for w: Variant in (run as Dictionary).wardens:
		if _alive(w) and _on_guard(w as Person, eye):
			out.append(w as Person)
	return out


func _on_guard(w: Person, eye: Person) -> bool:
	return not w.inside and not w.held_by_god() and not w.is_asleep() and not w.is_down() and w.ground_pos.distance_to(eye.ground_pos) <= SHIELD_R


## A hold on a warned Eye alone does not last (R4a, M3): while a warden is on guard, anything the god holds him by -- sleep, a lure, a
## whisper, confusion, a compulsion -- is shaken off, and he is sent on at the next look.
func _shake(eye: Person) -> void:
	if not _guards(eye).is_empty():
		_shake_off(eye)


## Whatever the god holds `p` by -- sleep, a lure, a whisper, confusion, a compulsion -- is shaken off now (the escort's, R4a, and the mask's, R19).
static func _shake_off(p: Person) -> void:
	if p.is_asleep():
		p.wake()
	elif p.mind == Person.Mind.WHISPERED:
		p.end_whisper()
	elif p.mind == Person.Mind.COMPELLED:
		p.release_compulsion()
	elif p.mind == Person.Mind.CONFUSED:
		p._come_to()
	elif p.lured():
		p._lured = false
		p.mind = Person.Mind.CALM


# --- every look ---

func _tick() -> void:
	var evacuating := _evacuation_began()
	var door := lantern_door()
	_hold_all(suspects, evacuating)
	_hold_all(bystanders, evacuating)
	_hold_all(far_bystanders, evacuating)
	for v: Variant in bystanders + far_bystanders:
		if _alive(v) and not (v as Person).inside:
			var b := v as Person
			b.fearless_left = maxf(b.fearless_left, HarvestDirector.HOLD_POST)
			_back_to(b, b.anchor if b.anchor != Vector2.INF else b.ground_pos)
	for v: Variant in suspects:
		if not _alive(v):
			continue
		var p := v as Person
		var id := p.get_instance_id()
		if p.inside or _is_stopped(p):
			continue
		p.fearless_left = maxf(p.fearless_left, HarvestDirector.HOLD_POST)
		var is_eye := eyes.has(p)
		if is_eye and _run.has(id):
			_shake(p)
		if p.held_by_god() or p.is_asleep():
			continue
		if _run.has(id):
			_drive_run(p)
		elif _departed:
			_walk_out(p, door)
		else:
			_at_stand(p, id)
		if is_eye and p.ground_pos.distance_to(door) <= REPORT_R:
			_arrive(p, door)


## A suspect at his stand: a reaction under way runs its course, else he stands (and talks) where he belongs.
func _at_stand(p: Person, id: int) -> void:
	var m: Variant = _moves.get(id)
	if m != null:
		if _clock >= float(m.t2):
			_moves.erase(id)
			p.pace = float(_pace0.get(id, 1.0)) * BACK
		elif _clock >= float(m.t1):
			if not bool(m.stopped):
				m.stopped = true
				p.go_duty(p.ground_pos)
			return
		else:
			return
	var stand: Vector2 = _stand[id]
	_back_to(p, stand)
	var centre := places[int(_group[id])]
	var home := p.mind == Person.Mind.DUTY and p.ground_pos.distance_to(stand) <= 0.6
	p.chat_at = centre if home else Vector2.INF
	if home:
		p.pace = float(_pace0.get(id, 1.0))  # back at his place: his own pace again


## At LEAVE_AT (R4b): every suspect walks for the door at the pace that brings him there in WALK_SECONDS.
func _leave() -> void:
	_departed = true
	var door := lantern_door()
	for v: Variant in suspects:
		if not _alive(v):
			continue
		var p := v as Person
		var id := p.get_instance_id()
		_moves.erase(id)
		p.chat_at = Vector2.INF
		_paces[id] = clampf(road_len(p.ground_pos, door) / (WALK_SECONDS * Person.PANIC_SPEED), 0.15, 1.0)
	rules.banner.emit(LEAVE_BANNER)


func _walk_out(p: Person, door: Vector2) -> void:
	var id := p.get_instance_id()
	p.pace = float(_paces.get(id, _pace0.get(id, 1.0)))
	if not (p.mind == Person.Mind.DUTY and p.anchor.is_equal_approx(door)):
		p.go_duty(door)
	if p.ground_pos.distance_to(door) <= REPORT_R and not eyes.has(p):
		_take_inside(p, null, temple)  # an innocent goes into the Temple: held in it, its fall kills him; a Temple already down takes nobody (t2review A)


## `eye` is at the door: the report is filed unless a No Leaving seals it (then he waits there, a stall and not a stop, F10).
func _arrive(eye: Person, door: Vector2) -> void:
	if crowd.law_at(door, LawZone.NO_LEAVING) != null:
		return
	_file_report()


func _file_report() -> void:
	if _filed:
		return
	_filed = true
	for e in timeline._events:
		if String(e.id) == "report":
			e.at = 0.0
			e.shown = 0.0
	rules.banner.emit(REPORT_BANNER)


## `p` back on his feet and not at `at`: walks there on duty (a held or frightened one is left alone).
func _back_to(p: Person, at: Vector2) -> void:
	if p.held_by_god() or not p.can_take_duty() or at == Vector2.INF:
		return
	if p.mind in RECALL_MINDS or (p.mind == Person.Mind.DUTY and p.anchor.distance_to(at) > 0.3):
		p.go_duty(at)


func teardown() -> void:
	for v: Variant in suspects:
		if is_instance_valid(v) and (v as Person).deathless == Callable(self, "_shield"):
			(v as Person).deathless = Callable()
	if witness_log != null:
		if witness_log.event_logged.is_connected(_on_event):
			witness_log.event_logged.disconnect(_on_event)
		if witness_log.building_event_logged.is_connected(_on_event):
			witness_log.building_event_logged.disconnect(_on_event)
		witness_log.teardown()


# --- reads (they change nothing) ---

## Seconds (mission seconds) until the first Eye not yet stopped reaches the Temple door, as things stand: before the walk-out, to the walk-out
## and a walk; after it, along his own way at his own pace. INF with both stopped.
func report_left() -> float:
	var best := INF
	var door := lantern_door()
	for v: Variant in eyes:
		if not is_instance_valid(v) or stopped(v as Person):
			continue
		var eye := v as Person
		var id := eye.get_instance_id()
		var left := INF
		if _run.has(id):
			var run: Dictionary = _run[id]
			var pts: Array = run.pts
			var i := int(run.i)
			left = walk_left(eye, pts[i])
			for k in range(i + 1, (run.secs as Array).size()):
				left += float(run.secs[k])
		elif _departed:
			left = walk_left(eye, door)
		else:
			left = (timeline.seconds_to("leave") if timeline != null else 0.0) + WALK_SECONDS
		best = minf(best, left)
	return best


## Whether any Eye is warned and running.
func warned() -> bool:
	return not _run.is_empty()


## Whether `eye` runs (is warned and not stopped).
func warned_eye(eye: Person) -> bool:
	return is_instance_valid(eye) and _run.has(eye.get_instance_id()) and not stopped(eye)


## The living wardens of `eye`'s escort (empty for an Eye not warned).
func escort_of(eye: Person) -> Array[Person]:
	var out: Array[Person] = []
	var run: Variant = _run.get(eye.get_instance_id()) if is_instance_valid(eye) else null
	if run == null:
		return out
	for w: Variant in (run as Dictionary).wardens:
		if _alive(w):
			out.append(w as Person)
	return out


## The leg the run is on and the route's waypoints (a read for the tests and the policies); [] for an Eye not warned.
func route_of(eye: Person) -> Array:
	var run: Variant = _run.get(eye.get_instance_id()) if is_instance_valid(eye) else null
	return (run as Dictionary).pts.duplicate() if run != null else []


## Seconds the route of a warned Eye took to plan: the sum of its legs' seconds at the run's pace.
func route_seconds(eye: Person) -> float:
	var run: Variant = _run.get(eye.get_instance_id()) if is_instance_valid(eye) else null
	var total := 0.0
	if run != null:
		for s: float in (run as Dictionary).secs:
			total += s
	return total


## The mission clock in seconds (a read for the policies).
func clock() -> float:
	return _clock


## The suspects have started their walk to the Temple.
func departed() -> bool:
	return _departed


## The stand of a suspect, or Vector2.INF.
func stand_of(p: Person) -> Vector2:
	return _stand.get(p.get_instance_id(), Vector2.INF)


## The group of a suspect, -1 for none.
func group_of(p: Person) -> int:
	return int(_group.get(p.get_instance_id(), -1))


## Whether `p` is one of the Eyes.
func is_eye(p: Person) -> bool:
	return eyes.has(p)


func stars_stopped() -> int:
	var n := 0
	for v: Variant in eyes:
		if not is_instance_valid(v) or stopped(v as Person):
			n += 1
	return n


func stars_total() -> int:
	return 2


## The why-not banner (Mission clarity, spec 6.1; plan 3C): a cast of `key` at `at`, judged from its key, its point and the state of the groups
## alone (it runs before the log and the ledger hear of the sign, so it predicts). For each group that could see it: "NOT ALL OF THEM SAW IT" with fewer
## than all of its living people in sight (R27; it names no one); "THEY HAVE SEEN THAT" when the ledger already holds this kind for it; "" when the cast could count for
## any group, or reaches none. A sign that is the death itself (a kill) and a quiet sign that is neither fear nor wonder say nothing. It reads
## positions and the ledger's kinds only, never a role, and never predicts harm to a suspect: it cannot name an Eye. Only reads.
func why_not(key: String, at: Vector2) -> String:
	var kind := SignKinds.of(key)
	if kind == &"" or ledger == null:
		return ""
	var sight := OmensDirector._sign_sight(key)
	if sight < 0.0 or BODY_ONLY.has(key):
		return ""  # the sign is a body: who sees it is known only when he falls
	var quiet := PowerBook.is_quiet(key)
	var test := kind in [&"fire", &"wonder", &"vanishing", &"madness", &"underworld", &"plague", &"wall"] or key == "windfall" or not quiet
	if not test:
		return ""
	var text := ""
	for g in groups.size():
		var saw := 0
		var living := 0
		for v: Variant in groups[g]:
			if _alive(v) and not (v as Person).inside:  # R30: inside is left out like a dead one
				living += 1
			if _alive(v) and not (v as Person).inside \
					and (v as Person).ground_pos.distance_to(at) <= sight * crowd.sight_scale_at((v as Person).ground_pos, at):
				saw += 1
		if saw == 0:
			continue
		var said := ""
		if saw < living:
			said = FEW_BANNER
		elif ledger.has_seen(g, kind):
			said = HELD_BANNER
		if said == "":
			return ""
		if text == "":
			text = said
	return text


## "" before the walk-out, "walk" once the suspects are on the road (MaskText has their lines).
func hint_phase() -> String:
	return "walk" if _departed else ""


func hint_phases() -> PackedStringArray:
	return PackedStringArray(["", "walk"])


## The map's marks: every suspect "?" until he is cleared (grey); the one the ledger has unmasked, and each Eye running, red and pointed at from
## the screen's edge. An Eye and a plain suspect show alike until one of them is unmasked or warned.
func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	for v: Variant in suspects:
		if not _alive(v) or (v as Person).inside:
			continue
		var p := v as Person
		if _run.has(p.get_instance_id()):
			out.append(MapTag.person(p, MARK_EYE, "EYE - RUNNING", true))
		elif ledger != null and ledger.unmasked(p):
			out.append(MapTag.person(p, MARK_EYE, "AN EYE", true))
		elif ledger != null and ledger.cleared(p):
			out.append(MapTag.person(p, MARK_CLEARED, "CLEARED", false))
		else:
			out.append(MapTag.person(p, MARK_SUSPECT, "?", _departed))  # on the walk every suspect not cleared is pointed at from the edge
	return out


## The strip: when the first Eye reaches the Temple (mission seconds).
func strip_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var left := report_left()
	if left < INF:
		out.append({"in": left * (rules.clock_rate if is_instance_valid(rules) else 1.0), "label": "An Eye reaches the Temple"})
	return out


## The loss warning: once the walk has begun or an Eye runs, the soonest report (no place named: it would name the Eye).
func threats() -> Array[Dictionary]:
	var out := super()
	if _departed or not _run.is_empty():
		var left := report_left()
		if left < INF:
			out.append(NightThreat.make(&"report", "AN EYE REACHES THE TEMPLE", "STOP THE EYES", left * (rules.clock_rate if is_instance_valid(rules) else 1.0)))
	return out


## The director's actors: every suspect, every bystander and the wardens of the runs.
func busy(p: Person) -> bool:
	if suspects.has(p) or bystanders.has(p) or far_bystanders.has(p):
		return true
	for r: Dictionary in _run.values():
		if (r.wardens as Array).has(p):
			return true
	return false


func report() -> Dictionary:
	return {"layout": layout, "eye_plan": eye_plan, "role_plan": role_plan, "warned": _run.size(), "stopped": _stopped.size(),
		"departed": _departed, "reported": _filed}


## Where an info card's picture looks (Mission Info Panel): "group:<i>" (group i's suspects out of doors, each in his tag's colour: the colour of the
## first one's rings the picture), "eye" (an Eye the map already shows: running or unmasked). Only what the tags mark; suspects stay "?".
func info_spot(key: String) -> Dictionary:
	var part := key.get_slice(":", 0)
	var pool: Array = []
	if part == "group":
		var i := int(key.get_slice(":", 1)) if key.contains(":") else -1
		if i < 0 or i >= groups.size():
			return {}
		pool = groups[i]
	elif key == "eye":
		pool = suspects
	else:
		return super(key)
	var people: Array = []
	var at := Vector2.INF
	var colour := MARK_SUSPECT
	for v: Variant in pool:
		if not _alive(v) or (v as Person).inside:
			continue
		var p := v as Person
		var c := _mark_of(p)
		if key == "eye" and c != MARK_EYE:
			continue
		people.append(p)
		if at == Vector2.INF:
			at = p.ground_pos
			colour = c
		if key == "eye":
			break
	if people.is_empty():
		return {}
	return {"at": at, "people": people, "color": colour}


## The colour a suspect's tag wears now (tags()).
func _mark_of(p: Person) -> Color:
	if _run.has(p.get_instance_id()) or (ledger != null and ledger.unmasked(p)):
		return MARK_EYE
	if ledger != null and ledger.cleared(p):
		return MARK_CLEARED
	return MARK_SUSPECT
