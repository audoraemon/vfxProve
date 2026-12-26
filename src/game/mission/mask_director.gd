class_name MaskDirector
extends MissionDirector
## The Mask (Tier 2, spec 5.3; plan 2 Task 3B with rulings R4, R5, R9, R12 and pre-flight B1, S17-S20, F10; Tier 2 review Task B): find the
## hidden agent. Twelve suspects walk in four groups of three, each between two market stalls at one of four of the five PLACES
## (NightVariety draws the LAYOUT, the EYE_PLAN, the ROLE_PLAN and the LOOP_PLAN). Two of them are Eyes of the Inquisition; each group also
## holds one timid and one aloof innocent (R5). Each stop has its stall, its keeper (an untagged stranger in the middle of the group as it
## chats there, so a stranger's body is a fair wonder test, S20) and its far onlooker (R20).
## - The walk (spec 2.1, ruling R-T7): a group chats CHAT_SECONDS at a stop, then walks the leg to the other in LEG_SECONDS, all three paced to arrive
##   together, each to his own slot (the same slot rules for an Eye and an innocent). After a reaction the group regroups at its stop and walks
##   on when all are back, or BACK_MAX after the last reaction ended. MaskLedger holds the tells; WitnessLog says who saw which sign. This director is
## the world side: the suspects held in place, their reactions to a test as moves, the walk-out at LEAVE_AT, the warned escorted runs and the
## Temple door.
##
## - The tests (S19): an event that shows a body, a fire, a wonder or fallen goods (a Windfall in goods mode) is a WONDER test; else one of a
##   loud power, of madness, of the underworld or of plague (B1: Blight is Veil's only fear test) is a FEAR test. Each group is tested once per
##   sign kind (MaskLedger). A test the ledger takes moves each suspect who saw it: `home` runs from the sign, `temple` runs toward the Temple
##   for FEAR_RUN s and stops, `stare` steps up to the sign and watches, `pass` looks once and walks away. They all come back to their stand.
## - A wrong kill (Tier 2 review, the user's decisions 2026-12-07, spec 2.3): an innocent killed -- a suspect who is not an Eye dies, is taken
##   out of the walls or led out of a gate -- brings the walk-out LEAVE_STEP sooner (never sooner than LEAVE_WARN from now; SOONER_BANNER), and,
##   when a group with an Eye in it saw it (WARN_NEEDS_SIGHT, ruling R-T1), warns both Eyes (INNOCENT_BANNER). A wound, a burn, sickness or a
##   hold is no cost. A stranger's death warns no one.
## - An Eye stopped while the ledger has not unmasked him warns the other at once, seen or not (UNMASKED_BANNER, spec 2.4); an unmasked Eye
##   stopped in sight of the other Eye's group warns the other (SEEN_BANNER); unseen, nobody.
## - The ward (spec 2.5): a warned Eye is warded against the sign kind of every act that warned him (the innocent's killing kind, the kind that
##   stopped the other): an act of a warded kind does nothing to him -- a death is spared (one no cast claims too), a hold shaken off, a lift
##   set back where he stood (WARD_BANNER). Another kind takes him, through his escort (R4a).
## - A warned Eye runs at once (R4): by a route of at least MIN_RUN seconds through one of the places (the two routes at least APART apart,
##   the runners kept at least APART apart as they run), with two wardens at his heels closing to CLOSE. The escort shields him (R4a): a
##   single-target kill, or a hold of his alone (sleep, lure, whisper, confusion), fails while a warden is within SHIELD_R of him and not
##   held or down too; a strike that takes his wardens as well (a wide sleep, a Doom or a Smite on all of them, a lift) goes through.
## - At LEAVE_AT every suspect walks for the Temple (R4b), the innocents too, so leaving tells nothing; each arrives about WALK_SECONDS
##   later, an innocent going inside. An Eye who reaches the door files the report (the loss) unless a No Leaving seals it: then he waits.
## - The mask comes off (Tier 2 review: R19 and R25 removed): a suspect can be killed, lifted, held, burned and made ill like anyone. A cast
##   whose kill or lift would reach a masked suspect says MAY_BE_INNOCENT -- the same words for every suspect.
## - The tests also count No Leaving: being walled in is a FEAR test of its own kind (WALL, R21), and a Skylift is a WONDER (VANISHING, R20), seen
##   best on each stop's far onlooker, who stands out of a lift's reach of its members and in their sight. Breath's air is no test of its own:
##   its body is (R21; the body comes CHOKE s after the air lands, past the log's settling, so the air would use the DEATH kind up first).
## - Fleeing past the walls is no harm and no stop for a masked suspect (R22): every reaction's run is kept inside the walls (_kept_in()).
## - Stopped = dead, taken out of the walls, or led out of a gate. Win: both stopped (the first objective, so a win beats a loss in a step).
## Only tags(), strip_rows(), threats(), the hint reads and the query helpers are reads; they change nothing (ClarityKit.assert_read_only).

const DAY_ONLY := true

## A test sets it in Kit.world()'s `before`; -1 draws from NightVariety.
static var forced_layout := -1

## The five vetted places (R-T7; each the first stop of its walk, LOOP_STOPS): the east lane, the south-east plaza, the south-west lane, the
## market's south side, the north-east corner. (The lane behind the Temple has no room for a second stall.)
const PLACES: Array[Vector2] = [Vector2(13.0, 2.0), Vector2(12.0, 8.5), Vector2(-6.5, 9.0), Vector2(1.0, 10.5), Vector2(13.5, -11.0)]
## The points a warned Eye's run passes through (_plan_pair, _plan_route): the six places of the first design, open ground spread round the town
## (R-T7 kept them as the runs' waypoints when the groups' places became five).
const RUN_VIAS: Array[Vector2] = [Vector2(13.0, 2.0), Vector2(12.0, 8.0), Vector2(-6.0, 9.0), Vector2(1.0, 10.5), Vector2(1.25, -13.5),
	Vector2(13.5, -11.5)]
## The vetted draws of four PLACES (group i stands at the i-th).
const LAYOUTS := [[0, 1, 2, 3], [1, 2, 3, 4], [2, 3, 4, 0], [3, 4, 0, 1], [4, 0, 1, 2]]
## Which two of the four groups hide an Eye.
const EYE_PLANS := [[0, 1], [0, 2], [0, 3], [1, 2], [1, 3], [2, 3]]
## Who stands in which slot of a group: 0 the timid innocent, 1 the aloof innocent, 2 the third (an Eye in a group of the EYE_PLAN, else plain);
## group g turns the plan by g.
const ROLE_PLANS := [[0, 1, 2], [1, 2, 0], [2, 0, 1], [0, 2, 1], [2, 1, 0], [1, 0, 2]]
## Where the camera rests: among the places.
const CAMERA_AT := Vector2(4.0, 2.0)

## Tier 2 review (spec 2.1, ruling R-T7): each place is a walk between two stalls -- its vetted point (PLACES) and a second stop 3.0-4.5 away
## by a straight road -- each stop walkable with WALL_ROOM to spare, its three slots, keeper, stall and far onlooker on open ground, a road to
## the Temple door of 16-26 u, and every stop of a place at least 6.0 from every stop of every other (tests/test_mask.gd vets each). Three
## stalls do not fit the town (at most three such loops, the Mask needs four at once: R-T7).
const LOOP_STOPS: Array = [[Vector2(13.0, 2.0), Vector2(9.5, 2.5)], [Vector2(12.0, 8.5), Vector2(9.5, 10.5)],
	[Vector2(-6.5, 9.0), Vector2(-6.5, 12.0)], [Vector2(1.0, 10.5), Vector2(3.0, 13.0)], [Vector2(13.5, -11.0), Vector2(11.0, -13.0)]]
## Each stop's facing (radians): the way its arc opens and its far onlooker stands; its stall stands behind.
const LOOP_FACES: Array = [[3.6652, 1.8326], [1.8326, 4.4506], [2.3562, 2.3562], [1.5708, 2.618], [2.3562, 1.309]]

## Which of its two stops group 0 starts at; group g starts at the other one when g is odd (R-T7: a walk there and back has no way round).
const LOOP_PLANS := [0, 1]
## Spec 2.1's walk: seconds chatting at a stop, seconds a leg takes, seconds a group waits for its own after a reaction.
const CHAT_SECONDS := 15.0
const LEG_SECONDS := 5.0
const BACK_MAX := 8.0
## Group g's first chat is g x STAGGER shorter: the night finds the four groups at different points of their 20 s round, so some group is always
## early in a chat (spec 2.1's "every test can be cast from 0:00").
const STAGGER := 5.0
## A member this near his slot is back at it.
const AT_SLOT := 0.6
## The pace a suspect walks back to his slot at (and runs his reactions at): every suspect's, so no walk tells an Eye.
const SUSPECT_PACE := 1.0
## Each stop's stall: a MARKET_STALL STALL_SIZE big, STALL_BACK behind the stop's centre (away from its facing), STALL_H tall, its role.
const STALL_SIZE := Vector2(0.9, 0.7)
const STALL_BACK := 1.1
const STALL_H := 10.0
const STALL_ROLE := &"mask_stall"
## Spec 2.7: at the walk-out the groups arrive at the Temple door this many seconds apart (the farthest first), so no strike at the door takes
## both Eyes.
const ARRIVE_GAP := 6.0
## The walk-out plans each group's middle this much farther than APART from another's (its three walk up to 0.75 from their middle).
const WAY_ROOM := 1.2

const GROUPS := 4
## The ring of a stop: a group's three stand on an arc of it, ARC (50 deg) apart, 0.80 between neighbours, facing the stop's far onlooker. The
## stop's keeper stands in the middle of it: 0.95 from each of the three, past a Doom's reach (0.8) and inside a death's sight (1.5), so his
## body is seen by all three (S20).
const RING := 0.95
const ARC := 0.8726646
## Each PLACE's facing (its first stop's, LOOP_FACES): the way its arc opens and its far onlooker stands.
const FACES: Array[float] = [3.6652, 1.8326, 2.3562, 1.5708, 2.3562]
## R20: a stop's far onlooker stands FAR from it on its facing: 2.80 from the nearest member (out of a Skylift's 2.5) and 3.22 from the farthest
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

## Tier 2 review (spec 2.3-2.5): the walk-out comes LEAVE_STEP sooner for each innocent killed, never sooner than LEAVE_WARN from now; only an
## innocent's death seen by a group with an Eye in it warns the Eyes (ruling R-T1, the user's answer to open question 1).
const LEAVE_STEP := 60.0
const LEAVE_WARN := 10.0
const WARN_NEEDS_SIGHT := true

const INNOCENT_BANNER := "AN INNOCENT - THE EYES ARE RUNNING"
const SOONER_BANNER := "AN INNOCENT FALLS - THE WALK-OUT COMES SOONER"
const UNMASKED_BANNER := "AN EYE FALLS UNMASKED - THE OTHER RUNS"
## The pre-cast words for a kill or a lift that would reach a masked suspect (spec 2.3): the same for an Eye and an innocent.
const MAY_BE_INNOCENT := "HE MAY BE INNOCENT - THE EYES WOULD RUN"
## A runner's ward turned the act away, or would (spec 2.5).
const WARD_BANNER := "THEY KNOW THAT SIGN - USE ANOTHER"
const SEEN_BANNER := "SEEN - THE OTHER EYE RUNS"
const LEAVE_BANNER := "THEY WALK FOR THE TEMPLE - STOP THE EYES"
const REPORT_BANNER := "AN EYE REACHES THE TEMPLE"
## The why-not words (3C): a group in reach has reacted to this kind of sign already, or too few of it saw the cast. Neither names an Eye.
const HELD_BANNER := "THEY HAVE SEEN THAT - TRY ANOTHER SIGN"
const FEW_BANNER := "NOT ALL OF THEM SAW IT"
const SHIELD_BANNER := "HIS ESCORT TURNS IT AWAY - TAKE THEM TOO"
## The ward of a power with no sign kind of its own (SignKinds covers Tiers 1-2; Ruling V4.13): UNSEEN + its key, shown as UNSEEN_WORDS on the
## runner's tag (no power name).
const UNSEEN := "unseen:"
const UNSEEN_WORDS := "THE SAME POWER"
## The ward token of a compulsion (Wisp ENTHRALL, the Dominion's Tier 3-5 commands): no sign kind of its own, so it reads THE SAME POWER (V4.14).
const COMPELLED_WARD := &"unseen:compelled"

## Strikes that take one man: a mark takes the one it is laid on and nobody standing by him.
const SINGLE := ["deathmark"]
## Signs whose air is no test, only the body they leave (SignTests.BODY_ONLY).
const BODY_ONLY := SignTests.BODY_ONLY

## The tag colours: an unmasked or running Eye red, a suspect gold, a cleared one grey.
const MARK_EYE := LegendPanel.DANGER
const MARK_SUSPECT := LegendPanel.TARGET
const MARK_CLEARED := LegendPanel.NOT_YET

## Mission Talk: the moments and roles talk_cast() answers with (MaskScenes' words use them).
const TALK_MOMENTS: Array[StringName] = [&"chat", &"startled", &"tested", &"cleared", &"one_gone", &"walk", &"running"]
const TALK_ROLES: Array[StringName] = [&"suspect", &"honest", &"stranger", &"eye", &"warden", &"witness"]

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
## The LOOP_PLANS index drawn (after the three above, so their draws do not shift).
var loop_plan := -1
## Per group: its loop's three stops and facings (LOOP_STOPS / LOOP_FACES of its place), the stall, keeper and far onlooker of each stop
## (index = group, then stop; a keeper or onlooker may be a body), and each stop's three slots.
var loops: Array = []
var loop_faces: Array = []
var stalls: Array = []
var keepers: Array = []
var onlookers: Array = []
var _slots: Array = []
## Per group: the stop it is at or walking to, its phase (chat, walk, react, regroup) and when that ends.
var _stop: Array[int] = []
var _phase: Array[StringName] = []
var _until: Array[float] = []
## A suspect's slot in his group (0-2), the pace of his leg, and where each keeper and onlooker stands (instance id -> point).
var _slot_of := {}
var _leg_pace := {}
var _spot := {}
## The walk-out: each group's place in the arrival order (0 = first at the door), and the clock it starts walking at (group -> seconds).
var _rank: Array[int] = []
var _late := {}
## The walk-out: when each group is due at the door (group -> clock seconds).
var _due := {}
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
## Tier 2 review (spec 2.3-2.5). The innocents killed (instance id -> true, counted once) and those whose sight is still being asked of the log:
## {"p", "id", "signs", "at", "until"}.
var _innocents := {}
var _asking: Array[Dictionary] = []
## Each warned Eye's ward, by instance id: the sign kinds (StringName) of the acts that warned him.
var _wards := {}
## The sign kinds of the act that brought a suspect down (his death, a lift, a lead), by instance id; the suspects a lift set down past the walls
## (latched); the hold each was last under; the Eyes the ledger has unmasked (latched: a dead one is pruned from his group, and the ledger then
## no longer knows him).
var _fell_by := {}
var _lifted := {}
## Eyes shaken off a warded hold past the walls (V4.14), walked back: not stopped for standing out there until a new hold he is not warded
## against takes him. Erased once he is back inside.
var _led_back := {}
var _last_hold := {}
var _unmasked := {}
var _ward_said_at := -100.0
var _departed := false
var _filed := false
## The Eye who filed the report, noted for Mission Talk only.
var _talk_reporter: Variant = null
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
	var plan: int = variety.pick(LOOP_PLANS)
	loop_plan = LOOP_PLANS.find(plan)
	for g in picked.size():
		var k: int = picked[g]
		places.append(PLACES[k])
		faces.append(FACES[k])
		var stops: Array[Vector2] = []
		stops.assign(LOOP_STOPS[k])
		loops.append(stops)
		var fs: Array[float] = []
		fs.assign(LOOP_FACES[k])
		loop_faces.append(fs)
		_stop.append((int(plan) + g) % 2)
		_phase.append(&"chat")
		_until.append(CHAT_SECONDS - STAGGER * float(g))  # the night finds each group further into its chat (their rounds spread out)
		_rank.append(g)
	_raise_stalls()
	timeline = _new_timeline()
	timeline.add(LEAVE_AT, "leave", "The suspects walk out", _leave)
	# The report: filed when an Eye reaches the door (_file_report()); until then it is not on the strip (its guard) and never comes.
	timeline.add(1.0e9, "report", "An Eye reaches the Temple", Callable(), func() -> bool: return _filed)
	var taken: Array = []
	var roles := {}
	for g in GROUPS:
		var members: Array[Person] = []
		groups.append(members)
		var near := _lay_near(stop_point(g), 3, taken)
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
			_slot_of[p.get_instance_id()] = j
			members.append(p)
			roles[p.get_instance_id()] = role
			if role == MaskLedger.Role.EYE:
				eyes.append(p)
				_eye_ids[p.get_instance_id()] = true
		var ks: Array = []
		var os: Array = []
		for k in 2:
			ks.append(_stranger(keeper_at(g, k), taken))
			os.append(_stranger(onlooker_at(g, k), taken))
		keepers.append(ks)
		onlookers.append(os)
	ledger = MaskLedger.new().setup(groups, roles)
	for v: Variant in suspects:
		_last_pos[(v as Person).get_instance_id()] = (v as Person).ground_pos
	rules.banner.emit("TWO EYES HIDE AMONG TWELVE")


## Each stop's stall (spec 2.1): a MARKET_STALL STALL_BACK behind its centre, the town's to tear down with its own buildings; then each stop's
## three slots (on walkable ground, once the stalls stand).
func _raise_stalls() -> void:
	for g in loops.size():
		var row: Array = []
		for k in 2:
			var at: Vector2 = (loops[g] as Array)[k] - Vector2.from_angle(float((loop_faces[g] as Array)[k])) * STALL_BACK
			var s: Structure = null
			if crowd != null and is_instance_valid(crowd._env):
				s = crowd._env.add_structure(Rect2(at - STALL_SIZE * 0.5, STALL_SIZE), STALL_H, Structure.Kind.MARKET_STALL, STALL_ROLE)
				if town != null:
					town._built.append(s)
			row.append(s)
		stalls.append(row)
	for g in loops.size():
		var slots_g: Array = []
		for k in 2:
			var three: Array[Vector2] = []
			for j in 3:
				three.append(_walkable((loops[g] as Array)[k] + Vector2.from_angle(float((loop_faces[g] as Array)[k]) + float(j - 1) * ARC) * RING))
			slots_g.append(three)
		_slots.append(slots_g)


## A stranger of the town set down at `at` and kept there (a keeper or an onlooker); null when the town has none left.
func _stranger(at: Vector2, taken: Array) -> Person:
	var near := _lay_near(at, 1, taken)
	if near.is_empty():
		return null
	var p := near[0]
	taken.append(p)
	_spot[p.get_instance_id()] = at
	_set_down_person(p, at)
	return p


## The stop group `g` is at, or walking to: an index into stops_of(g). A read.
func stop_of(g: int) -> int:
	return _stop[g] if g >= 0 and g < _stop.size() else 0


## Group `g`'s walk: its two stops. A read.
func stops_of(g: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if g >= 0 and g < loops.size():
		out.assign(loops[g])
	return out


## Where group `g` stops now: the centre of the stop it is at or walking to.
func stop_point(g: int) -> Vector2:
	return (loops[g] as Array)[stop_of(g)]


## Whether group `g` stands chatting at its stop now (the gate's policies test a group then). A read.
func chatting(g: int) -> bool:
	return g >= 0 and g < _phase.size() and _phase[g] == &"chat" and not _departed


## Seconds group `g` still chats at its stop (0 when it is not chatting). A read.
func chat_left(g: int) -> float:
	return maxf(_until[g] - _clock, 0.0) if chatting(g) else 0.0


## The three slots of group `g` at stop `k` (its current one by default): on an arc of the ring round the stop, ARC apart, facing its onlooker.
func stands_of(g: int, k := -1) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if g < 0 or g >= _slots.size():
		return out
	out.assign((_slots[g] as Array)[stop_of(g) if k < 0 else k])
	return out


## Where stop `k` of group `g`'s keeper stands: the stop's centre (0.95 from each slot, S20).
func keeper_at(g: int, k: int) -> Vector2:
	return _walkable((loops[g] as Array)[k])


## Where stop `k` of group `g`'s far onlooker stands (R20): FAR out on the stop's facing.
func onlooker_at(g: int, k: int) -> Vector2:
	return _walkable((loops[g] as Array)[k] + Vector2.from_angle(float((loop_faces[g] as Array)[k])) * FAR)


## The stall, the keeper and the far onlooker of stop `k` of group `g` (null when there is none, or the keeper's body was freed). Reads.
func stall_of(g: int, k: int) -> Structure:
	var s: Variant = (stalls[g] as Array)[k] if g >= 0 and g < stalls.size() else null
	return s as Structure if is_instance_valid(s) else null


func keeper_of(g: int, k: int) -> Person:
	var v: Variant = (keepers[g] as Array)[k] if g >= 0 and g < keepers.size() else null
	return v as Person if is_instance_valid(v) else null


func onlooker_of(g: int, k: int) -> Person:
	var v: Variant = (onlookers[g] as Array)[k] if g >= 0 and g < onlookers.size() else null
	return v as Person if is_instance_valid(v) else null


## Every keeper and every far onlooker of the night (untyped: bodies may be freed).
func all_keepers() -> Array:
	var out: Array = []
	for row: Array in keepers:
		out.append_array(row)
	return out


func all_onlookers() -> Array:
	var out: Array = []
	for row: Array in onlookers:
		out.append_array(row)
	return out


## A suspect stays with his group when he is ill (Blight makes him ill, as a quarry, and does not send him home: spec 2.2).
func quarry(p: Person) -> bool:
	return is_instance_valid(p) and _person.has(p.get_instance_id())


## `p` is a suspect of group `g` at `stand`: set down there on duty, held, steady.
func _appoint(p: Person, g: int, stand: Vector2, role: int) -> void:
	var id := p.get_instance_id()
	_person[id] = p
	_role[id] = role
	_group[id] = g
	_stand[id] = stand
	p.pace = SUSPECT_PACE  # every suspect walks alike (spec 2.1: nothing in a walk tells an Eye)
	_pace0[id] = p.pace
	_hp0[id] = p.health
	suspects.append(p)
	_set_down_person(p, stand)
	p.deathless = Callable(self, "_shield")  # R19: the mask spares him until he is unmasked; R4a's escort after he runs
	p.deathless_all = true  # every death asks the hook, pit and gone too (final review I3, Ruling V4.13)


func _set_down_person(p: Person, at: Vector2) -> void:
	p.go_duty(at)
	_set_down(p, at)
	p.fearless_left = maxf(p.fearless_left, HarvestDirector.HOLD_POST)


func _on_event(e: Dictionary) -> void:
	_queue.append(e)


## One step: the log's clock, the signs offered to the ledger, harm and stops judged, the people looked at every TICK, the clock.
func step(delta: float) -> void:
	_clock += delta
	_watch_lifts()
	_latch_unmasked()
	witness_log.step(delta)
	var q := _queue
	_queue = []
	for e in q:
		_offer(e)
	_poll_innocents()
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

## Which test a sign is (S19, R20, R21): SignTests.test_of (Tier 2 review: shared with The Usurper's councillors). Reads only.
func test_of(e: Dictionary) -> StringName:
	return SignTests.test_of(e, rules)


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
				_react(p as Person, r.reactions[id], e.at, e.kind, String(e.get("key", "")))
	_latch_unmasked()


## A suspect's reaction to a test as a move (a run is a duty at his own pace; a stroll at STROLL of it). A stare at a lift (VANISHING) watches
## the sky where he stands: stepping up to it would walk him into the lift's circle before it takes (the mask is off, Tier 2 review); a stare at
## a power that kills stops at its danger radius and a step.
func _react(p: Person, r: StringName, at: Vector2, kind := &"", key := "") -> void:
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
			# A stare stops short of a power that still kills there (a hellmouth stays open, a fire burns): its danger radius and a step.
			var near := STARE_NEAR
			if not (Rules.POWER_KINDS.get(key, []) as Array).is_empty():
				near = maxf(near, Crowd._cast_radius(key) + 0.5)
			if p.ground_pos.distance_to(at) > near and kind != &"vanishing":
				to = at + away * near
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
## the town (each TURN_STEP either way, nearest first); else shortened until it ends inside; else `from`. Tier 2 review: a run never crosses
## airless ground (a Breath's NO BREATH law still laid) -- the mask is off, and three seconds in it kill.
func _kept_in(from: Vector2, to: Vector2) -> Vector2:
	var way := to - from
	var len := way.length()
	if len < 0.01 or _safe_run(from, way):
		return to
	var dir := way / len
	for k in range(1, 7):
		for side: float in [1.0, -1.0]:
			var turned := dir.rotated(side * TURN_STEP * float(k)) * len
			if _safe_run(from, turned):
				return from + turned
	for f: float in [0.75, 0.5, 0.25]:
		if _safe_run(from, way * f):
			return from + way * f
	return from


## The run `way` from `from` stays inside the walls (_in_walls) and off airless ground (unless he already stands on it).
func _safe_run(from: Vector2, way: Vector2) -> bool:
	return _in_walls(from, way) and (_airless(from) or not _crosses_airless(from, from + way))


## A suspect on airless ground walks out of it to the nearest edge, as anyone choking would (the director keeps him steady, so without this
## he would stand and choke): a Breath alone kills no suspect who can leave -- only one walled in by No Leaving too (spec 2.8, Decree: "No
## Leaving + Breath"). One off it never walks onto it. Every suspect alike. True while he walks out or waits (his look is spent on it).
func _out_of_air(p: Person) -> bool:
	if p.held_by_god() or p.is_asleep() or not p.can_take_duty():
		return false
	var z := crowd.law_at(p.ground_pos, LawZone.NO_BREATH) if crowd != null else null
	if z == null:
		# Off airless ground: a walk (a reaction's run, the way back to his slot) that would take him onto it stops short, until the air is back.
		if p.mind == Person.Mind.DUTY and p.anchor != Vector2.INF and _crosses_airless(p.ground_pos, p.anchor):
			if not p.anchor.is_equal_approx(p.ground_pos):
				p.go_duty(p.ground_pos)
			return true
		return false
	if crowd.law_at(p.ground_pos, LawZone.NO_LEAVING) != null:
		return false
	var away := p.ground_pos - z.a
	away = away.normalized() if away.length() > 0.01 else Vector2.RIGHT
	var to := _walkable(z.a + away * (z.radius + 0.6))
	if not (p.mind == Person.Mind.DUTY and p.anchor.distance_to(to) < 0.2):
		p.go_duty(to)
	return true


## Whether `at` lies inside a Breath's NO BREATH law still laid.
func _airless(at: Vector2) -> bool:
	return crowd != null and crowd.law_at(at, LawZone.NO_BREATH) != null


## Whether the straight way from `a` to `b` passes over airless ground (sampled every quarter of a unit).
func _crosses_airless(a: Vector2, b: Vector2) -> bool:
	var n := maxi(1, ceili(a.distance_to(b) / 0.25))
	for i in range(1, n + 1):
		if _airless(a.lerp(b, float(i) / float(n))):
			return true
	return false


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

## Every look: each suspect not an Eye newly killed (_killed()) is counted once: the walk-out comes sooner (_sooner()), and the log is asked who
## saw it; when a group with an Eye in it did (WARN_NEEDS_SIGHT, R-T1), both Eyes are warned and warded against the killing kind.
func _poll_innocents() -> void:
	for id: int in _person:  # by id: a killed Eye whose body is freed is still an Eye (eyes.has(freed) is an error and false)
		if _eye_ids.has(id) or _innocents.has(id):
			continue
		var v: Variant = _person[id]
		if not _killed(v, id):
			continue
		_innocents[id] = true
		_sooner()
		var at: Vector2 = _last_pos.get(id, Vector2.INF)
		_asking.append({"p": v, "id": id, "signs": _stop_signs(id), "at": at, "until": _clock + CAUSE_WAIT})
	if _asking.is_empty():
		return
	var keep: Array[Dictionary] = []
	for a: Dictionary in _asking:
		var e := _harm_event(a)
		if e.is_empty() and WARN_NEEDS_SIGHT and _clock < float(a.until):
			keep.append(a)
			continue
		var signs: Array[StringName] = []
		signs.assign(a.signs)
		var k: StringName = e.get("kind", &"")
		if k != &"" and not signs.has(k):
			signs.append(k)
		if not WARN_NEEDS_SIGHT or _seen_by_eye_group(e):
			_warn_all(INNOCENT_BANNER, signs)
	_asking = keep


## `v`, a suspect who is not an Eye, is killed (spec 2.3): dead (a collapse too), sent off the map, set down past the walls by a lift, or led
## past them by the god's hand. Fleeing past the walls by himself is not (R22: he is walked back). A wound, a burn, sickness or a hold is not.
func _killed(v: Variant, id: int) -> bool:
	if not _alive(v):
		return true
	var p := v as Person
	if p.inside:
		return false
	if is_leaving(p) or _lifted.has(id):
		return true
	if Walls.outside(p.ground_pos) and p.held_by_god():
		_fell_by[id] = [_hold_kind(p)] as Array[StringName]
		return true
	return false


## The event that killed, lifted or led the innocent of `a` ({"p", "id", "at"}): the newest of the log's last CAUSE_WINDOW seconds holding him
## as a victim or a subject; for a collapse, the building's; for a lift, the newest lift (VANISHING) laid over where he stood; else {}.
func _harm_event(a: Dictionary) -> Dictionary:
	if witness_log == null:
		return {}
	var v: Variant = a.p
	var s := collapsed_in(v)
	if s != null:
		return witness_log.structure_cause(s)
	var evs := witness_log.events()
	for i in range(evs.size() - 1, -1, -1):
		var e: Dictionary = evs[i]
		if witness_log._time - float(e.time) > WitnessLog.CAUSE_WINDOW:
			break
		for role: String in ["victims", "subjects"]:
			for w: Variant in e.get(role, []):
				if is_same(w, v):
					return e
		if _lifted.has(int(a.id)) and e.kind == &"vanishing" and a.at != Vector2.INF \
				and (e.at as Vector2).distance_to(a.at) <= SkyliftFx.RADIUS + ROAM:
			return e
	return {}


## Whether `e` was seen by a group with an Eye still in the night (any of its living members, the Eye too). {} is seen by nobody.
func _seen_by_eye_group(e: Dictionary) -> bool:
	if e.is_empty():
		return false
	for v: Variant in eyes:
		if not is_instance_valid(v) or _stopped.has((v as Object).get_instance_id()) or stopped(v as Person):
			continue
		var g := int(_group.get((v as Object).get_instance_id(), -1))
		if g < 0:
			continue
		for w: Variant in e.get("witnesses", []):
			if _alive(w) and (groups[g] as Array).has(w):
				return true
	return false


## Cost 2 (spec 2.3, the user's): the walk-out (the timeline's "leave") comes LEAVE_STEP sooner, never sooner than LEAVE_WARN from now. Nothing
## once the walk has begun.
func _sooner() -> void:
	if _departed or timeline == null:
		return
	var scale := timeline.stretch_factor()
	for e in timeline._events:
		if String(e.id) != "leave" or bool(e.done):
			continue
		var to := maxf(float(e.at) - LEAVE_STEP / scale, timeline.elapsed() + LEAVE_WARN / scale)
		if to < float(e.at):
			e.at = to
			e.shown = minf(float(e.shown), to)
			rules.banner.emit(SOONER_BANNER)
		return


## When the walk-out comes (mission seconds into the night), as things stand. A read.
func leave_at() -> float:
	if timeline != null:
		for e in timeline._events:
			if String(e.id) == "leave":
				return float(e.at) * timeline.stretch_factor()
	return LEAVE_AT


## How many innocents have been killed. A read.
func innocents_killed() -> int:
	return _innocents.size()


## The sign kinds `eye` is warded against (empty for an Eye not warned). A read.
func warded(eye: Person) -> Array[StringName]:
	var out: Array[StringName] = []
	if is_instance_valid(eye):
		out.assign(_wards.get(eye.get_instance_id(), []))
	return out


## `eye` is warded against `signs` too (each kind once).
func _add_ward(eye: Person, signs: Array[StringName]) -> void:
	var id := eye.get_instance_id()
	var have: Array = _wards.get_or_add(id, [] as Array[StringName])
	for k in signs:
		if k != &"" and not have.has(k):
			have.append(k)


func _warded_any(id: int, signs: Array[StringName]) -> bool:
	var have: Array = _wards.get(id, [])
	for k in signs:
		if have.has(k):
			return true
	return false


## The ward turned something away: the banner, at most once a second.
func _ward_said() -> void:
	if _clock - _ward_said_at >= 1.0:
		_ward_said_at = _clock
		rules.banner.emit(WARD_BANNER)


## The sign kinds of the act that brought suspect `id` down: what killed him (_shield() read it), the lift that set him past the walls
## (VANISHING), or the hold he was under when he was led out (_hold_kind()).
func _stop_signs(id: int) -> Array[StringName]:
	var out: Array[StringName] = []
	if _fell_by.has(id):
		out.assign(_fell_by[id])
	elif _lifted.has(id):
		out.append(&"vanishing")
	elif _last_hold.has(id):
		out.append(_last_hold[id])
	return out


## The sign kinds of a death of `kind` on `p`: the kind of the cast that struck him (_striking_cast), else of the newest cast the Rules credit
## with that death; a death no cast claims, every kind whose powers kill so -- and, then, the hold he died under (a whispered man walked onto a
## blade). A power with no sign kind of its own counts as its own kind (_ward_kind(), V4.13).
func _death_signs(p: Person, kind: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	var c := _striking_cast(p, kind)
	var key := String(c.get("key", "")) if not c.is_empty() else (rules.credited_key(kind) if rules != null else "")
	if key != "":
		out.append(_ward_kind(key))
		return out
	var unseen: Array[StringName] = []
	for pk: String in Rules.POWER_KINDS:
		if (Rules.POWER_KINDS[pk] as Array).has(kind):
			var k := SignKinds.of(pk)
			if k != &"" and not out.has(k):
				out.append(k)
			elif k == &"":
				unseen.append(_ward_kind(pk))
	if out.is_empty():
		out.append_array(unseen)  # a death kind no sign kind kills with (pit, gone): every power that kills so (V4.13)
	var h := _hold_kind(p)
	if h != &"" and not out.has(h):
		out.append(h)
	return out


## What a death by power `key` wards against: its sign kind, or for a power with none of its own (Tier 3+), the power itself (UNSEEN + key;
## Ruling V4.13): a power no mortal has a word for still stops only one Eye.
static func _ward_kind(key: String) -> StringName:
	var k := SignKinds.of(key)
	return k if k != &"" else StringName(UNSEEN + key)


## The sign kind of what the god holds `p` by now: asleep, whispered or confused (TRANCE; a madness's confusion MADNESS), lured (WONDER),
## compelled (COMPELLED_WARD, Ruling V4.14); &"".
static func _hold_kind(p: Person) -> StringName:
	if p.is_asleep():
		return &"trance"
	match p.mind:
		Person.Mind.WHISPERED:
			return &"trance"
		Person.Mind.CONFUSED:
			return &"madness" if p.statuses.has(MadnessManager.STATUS) else &"trance"
		Person.Mind.COMPELLED:
			return COMPELLED_WARD
	if p.lured():
		return &"wonder"
	return &""


## At the start of each step, before the people's last places are written: the hold each suspect is under; a jump past JUMP since the last step
## is a lift -- a warned Eye warded against VANISHING is set back where he stood, anyone else set down past the walls is latched as lifted out.
func _watch_lifts() -> void:
	for id: int in _person:
		var v: Variant = _person[id]
		if not _alive(v) or (v as Person).inside:
			continue
		var p := v as Person
		var h := _hold_kind(p)
		if h != &"":
			_last_hold[id] = h
		var last: Vector2 = _last_pos.get(id, p.ground_pos)
		if p.ground_pos.distance_to(last) <= JUMP:
			continue
		if _eye_ids.has(id) and _warded_any(id, [&"vanishing"] as Array[StringName]):
			_set_down(p, last)
			_ward_said()
		elif Walls.outside(p.ground_pos):
			_lifted[id] = true
			_fell_by[id] = [&"vanishing"] as Array[StringName]
			if _eye_ids.has(id) and not _unmasked.has(id) and not (ledger != null and ledger.unmasked(p)):
				_lift_breath(id)


## One lift never stops both Eyes (spec 2.9, final review I1, Ruling V4.12): Eye `id`, not unmasked, was just set down past the walls by a lift;
## every other Eye still in the night is warded against VANISHING now, before the rest of this look's lifts are read -- one in the same lift
## is then set back where he stood (_watch_lifts()), and runs when _poll_stopped() warns him.
func _lift_breath(id: int) -> void:
	for v: Variant in eyes:
		if not _alive(v):
			continue
		var oid := (v as Object).get_instance_id()
		if oid != id and not _stopped.has(oid) and not _lifted.has(oid):
			_add_ward(v as Person, [&"vanishing"] as Array[StringName])


## The Eyes the ledger has unmasked, latched while they live.
func _latch_unmasked() -> void:
	if ledger == null:
		return
	for v: Variant in eyes:
		if _alive(v) and ledger.unmasked(v as Person):
			_unmasked[(v as Object).get_instance_id()] = true


## `v`, an Eye, is out of the night: dead, freed, sent off the map, lifted past the walls, or (unmasked or running) past them at all. A masked
## one past the walls by his own flight fled there (R22): he is walked back, not stopped. One led past them under a hold he is warded against,
## or shaken off one and walking back (_lead_back(), Ruling V4.14), is not stopped either.
func _is_stopped(v: Variant) -> bool:
	if not _alive(v):
		return true
	var p := v as Person
	var id := p.get_instance_id()
	if is_leaving(p) or _lifted.has(id):
		return true
	if p.inside or not Walls.outside(p.ground_pos):
		return false
	var h := _hold_kind(p)
	if h != &"" and _warded_any(id, [h] as Array[StringName]):
		return false
	if _led_back.has(id) and not p.held_by_god():
		return false
	return not masked(p) or p.held_by_god()


## One power never leads both Eyes out (Ruling V4.14): an Eye past the walls under a hold he is warded against -- warded a moment ago, in this
## same look, when the other Eye was stopped -- shakes it off and is walked back inside (his run, or his stand), not stopped. Back inside, he is
## judged as anyone again.
func _lead_back(v: Variant) -> void:
	if not _alive(v):
		return
	var p := v as Person
	var id := p.get_instance_id()
	if p.inside or not Walls.outside(p.ground_pos):
		_led_back.erase(id)
		return
	var h := _hold_kind(p)
	if h != &"" and _warded_any(id, [h] as Array[StringName]):
		_shake_off(p)
		_led_back[id] = true
		_ward_said()


## Whether `p` is a suspect who still wears his mask -- alive, not unmasked by the ledger and not running (a running Eye is known). Every
## innocent is (none is ever unmasked). A read: the why-not's MAY_BE_INNOCENT asks it.
func masked(p: Person) -> bool:
	if not _alive(p) or not _person.has(p.get_instance_id()):
		return false
	var id := p.get_instance_id()
	return not _run.has(id) and not _stopped.has(id) and (ledger == null or ledger.masked(p))


## An Eye newly stopped: his escort let go. One the ledger had not unmasked warns the other at once, seen or not (spec 2.4), warded against
## the kind that stopped him; an unmasked one only when the other Eye's group saw it (the cause asked: the log hears a loud sign half a second
## late).
func _poll_stopped() -> void:
	for v: Variant in eyes:
		var id := (v as Object).get_instance_id() if is_instance_valid(v) else 0
		if id != 0 and not _stopped.has(id):
			_lead_back(v)
		if id != 0 and not _stopped.has(id) and _is_stopped(v):
			if is_instance_valid(v) and ledger != null and ledger.unmasked(v as Person):
				_unmasked[id] = true
			_stopped[id] = true
			_release(v)
			if is_instance_valid(v) and (v as Person).is_alive() and not is_leaving(v):
				send_off(v)
			if _unmasked.has(id):
				_pending.append({"eye": v, "id": id, "until": _clock + CAUSE_WAIT})
			else:
				_warn_others(v, _stop_signs(id), UNMASKED_BANNER)
	var keep: Array[Dictionary] = []
	for p: Dictionary in _pending:
		var eye: Variant = p.eye
		var e: Dictionary = witness_log.cause_of(eye as Person) if is_instance_valid(eye) else {}
		if not e.is_empty():
			var signs := _stop_signs(int(p.id))
			var k: StringName = e.get("kind", &"")
			if k != &"" and not signs.has(k):
				signs.append(k)
			_warn_if_seen(eye as Person, e, signs)
		elif _clock < float(p.until):
			keep.append(p)
	_pending = keep


## Every Eye but `eye` still in the night is warned and warded against `signs`; `banner` once when one of them starts to run.
func _warn_others(eye: Variant, signs: Array[StringName], banner: String) -> void:
	var fresh := false
	for v: Variant in eyes:
		if is_same(v, eye) or not is_instance_valid(v) or _stopped.has((v as Object).get_instance_id()) or stopped(v as Person):
			continue
		fresh = _warn_eye(v as Person, signs) or fresh
	if fresh:
		rules.banner.emit(banner)


func _warn_if_seen(eye: Person, e: Dictionary, signs: Array[StringName]) -> void:
	for v: Variant in eyes:
		if v == eye or not is_instance_valid(v) or _stopped.has((v as Object).get_instance_id()):
			continue
		var g := int(_group.get((v as Object).get_instance_id(), -1))
		if g < 0:
			continue
		for w: Variant in e.get("witnesses", []):
			if _alive(w) and (groups[g] as Array).has(w):
				if _warn_eye(v as Person, signs):
					rules.banner.emit(SEEN_BANNER)
				break


## Whether `eye` is stopped (dead, lifted out of the town, or led out of a gate): a read.
func stopped(eye: Person) -> bool:
	return not is_instance_valid(eye) or _stopped.has(eye.get_instance_id()) or _is_stopped(eye)


## Both Eyes not yet running run now (their two routes planned together), every Eye still in the night warded against `signs`; the banner once
## when someone began to run.
func _warn_all(banner: String, signs: Array[StringName] = []) -> void:
	var fresh: Array[Person] = []
	for v: Variant in eyes:
		if is_instance_valid(v) and not stopped(v as Person):
			_add_ward(v as Person, signs)
			if not _run.has((v as Object).get_instance_id()):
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

## `eye` is warded against `signs` and runs now, alone (false when he already did): a route planned for him by himself.
func _warn_eye(eye: Person, signs: Array[StringName] = []) -> bool:
	var id := eye.get_instance_id()
	if _stopped.has(id):
		return false
	_add_ward(eye, signs)
	if _run.has(id):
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
	var n := RUN_VIAS.size()
	for ka in n:
		var wa := _walkable(RUN_VIAS[ka])
		if wa.distance_to(a.ground_pos) < 6.0:
			continue
		var pa := _polyline(a.ground_pos, wa, door)
		var la := road_len(a.ground_pos, wa) + road_len(wa, door)
		if la < need:
			continue
		var sa := _positions(pa, speed, door)
		for kb in n:
			var wb := _walkable(RUN_VIAS[kb])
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
	for k in RUN_VIAS.size():
		var w := _walkable(RUN_VIAS[k])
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
	(v as Person).deathless_all = false
	if not _run.has(id):
		return
	for w: Variant in _run[id].wardens:
		if _alive(w):
			(w as Person).pace = 1.0
			(w as Person).send_to_post((w as Person).post if (w as Person).post != Vector2.INF else (w as Person).ground_pos)
	_run[id].wardens = []


## Asked by Person.die() before every suspect's death: true spares him (he falls and gets up). It reads the death's sign kinds (_death_signs)
## and keeps them when the death goes through (_fell_by: what stopped an Eye or killed an innocent). The ward (spec 2.5): a warned Eye is spared a death of a kind he is
## warded against, one no cast claims too; an Eye struck in the very breath the other fell masked is warded first (_same_breath). Then the
## warden shield (R4a): a running Eye is spared while a warden stands within SHIELD_R of him, awake and his own man; with none, nothing shields
## him. The death is judged by the cast that struck him (_striking_cast); a death no cast claims (fire, plague, a hound, an old cast) is no
## strike the shield was made for, so it goes through. A mark takes only its man, so it is turned away; any other strike is turned away only
## when it misses a guard (_in_reach: the same reach that chose it). Every suspect alike until he runs: nothing here reads a role.
func _shield(p: Person, kind: StringName) -> bool:
	var id := p.get_instance_id()
	if _stopped.has(id):
		return false
	var signs := _death_signs(p, kind)
	if _eye_ids.has(id):
		_same_breath(p)
		if _warded_any(id, signs):
			p.statuses.erase(&"frail")
			p.statuses.erase(&"slow")
			_ward_said()
			return true
	var spared := _escort_spares(p, kind)
	if spared:
		p.statuses.erase(&"frail")
		p.statuses.erase(&"slow")
		rules.banner.emit(SHIELD_BANNER)
	else:
		_fell_by[id] = signs  # only a death that goes through is kept: a spared one must not name the kind of a later stop
	return spared


## The warden shield (R4a) for a death of `kind` on `p`: true when his escort turns it away (see _shield()).
func _escort_spares(p: Person, kind: StringName) -> bool:
	if not _run.has(p.get_instance_id()):
		return false
	var guards := _guards(p)
	if guards.is_empty():
		return false
	var c := _striking_cast(p, kind)
	if c.is_empty():
		return false
	if SINGLE.has(String(c.key)):
		return true
	for g in guards:
		if not _in_reach(c, g.ground_pos):
			return true
	return false


## One strike never takes both Eyes (spec 2.9): `eye` dies in the same breath as the other, who fell masked and is not yet heard of by
## _poll_stopped(): he is warded against what felled the other first (his run starts at the next look).
func _same_breath(eye: Person) -> void:
	for v: Variant in eyes:
		if is_same(v, eye) or not is_instance_valid(v):
			continue
		var oid := (v as Object).get_instance_id()
		if not _stopped.has(oid) and not (v as Person).is_alive() and not _unmasked.has(oid) and not (ledger != null and ledger.unmasked(v as Person)):
			_add_ward(eye, _stop_signs(oid))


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
	var strangers := all_keepers() + all_onlookers()
	_hold_all(strangers, evacuating)
	for v: Variant in strangers:
		if _alive(v) and not (v as Person).inside:
			var b := v as Person
			b.fearless_left = maxf(b.fearless_left, HarvestDirector.HOLD_POST)
			_back_to(b, _spot.get(b.get_instance_id(), b.ground_pos))
	if not _departed:
		_step_groups()
	for v: Variant in suspects:
		if not _alive(v):
			continue
		var p := v as Person
		var id := p.get_instance_id()
		if p.inside or _is_stopped(p):
			continue
		p.fearless_left = maxf(p.fearless_left, HarvestDirector.HOLD_POST)
		if _out_of_air(p):
			continue
		var is_eye := eyes.has(p)
		if is_eye and _run.has(id):
			_shake(p)
			var h := _hold_kind(p)
			if h != &"" and _warded_any(id, [h] as Array[StringName]):
				_shake_off(p)  # the ward (spec 2.5): a hold of a kind he knows is shaken off, his escort or none
				_ward_said()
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


## Each group's loop (spec 2.1), once a look: a reaction holds the group (react); when the last one ends it regroups at its stop and walks on
## once all its living members are back at their slots or BACK_MAX has passed; a chat ends after CHAT_SECONDS and the leg begins; a leg ends
## when its LEG_SECONDS are up and all are at their slots (or a leg later).
func _step_groups() -> void:
	for g in groups.size():
		var ms := _outdoor(g)
		if ms.is_empty():
			continue
		var reacting := false
		for p in ms:
			reacting = reacting or _moves.has(p.get_instance_id())
		if reacting:
			_phase[g] = &"react"
			continue
		match _phase[g]:
			&"react":
				_phase[g] = &"regroup"
				_until[g] = _clock + BACK_MAX
			&"regroup":
				if (_clock >= _until[g] or _all_back(g, ms)) and not _leg_airless(g, ms):
					_start_leg(g, ms)
			&"chat":
				if _clock >= _until[g] and not _leg_airless(g, ms):
					_start_leg(g, ms)
			&"walk":
				if _clock >= _until[g] and (_all_back(g, ms) or _clock >= _until[g] + LEG_SECONDS):
					_phase[g] = &"chat"
					_until[g] = _clock + CHAT_SECONDS


## Whether a member of group `g` would walk over airless ground on the leg to the other stop (the group waits at its stop until the air
## comes back: a Breath's law lasts HOLD_TIME).
func _leg_airless(g: int, ms: Array[Person]) -> bool:
	var other := 1 - _stop[g]
	for p in ms:
		var to: Vector2 = ((_slots[g] as Array)[other] as Array)[int(_slot_of.get(p.get_instance_id(), 0))]
		if not _airless(p.ground_pos) and _crosses_airless(p.ground_pos, to):
			return true
	return false


## The living members of group `g` out of doors.
func _outdoor(g: int) -> Array[Person]:
	var out: Array[Person] = []
	for v: Variant in groups[g]:
		if _alive(v) and not (v as Person).inside:
			out.append(v as Person)
	return out


## Every one of `ms` who can walk stands at his slot of group `g`'s stop (the held, the asleep, the burning and the fleeing are not waited for).
func _all_back(g: int, ms: Array[Person]) -> bool:
	for p in ms:
		if p.held_by_god() or p.is_asleep() or not p.can_take_duty() or _run.has(p.get_instance_id()):
			continue
		if p.ground_pos.distance_to(_slot_point(g, p)) > AT_SLOT:
			return false
	return true


## Group `g` walks on to the next stop of its loop: each member to his own slot there, paced to arrive in LEG_SECONDS (all together).
func _start_leg(g: int, ms: Array[Person]) -> void:
	_stop[g] = 1 - _stop[g]
	_phase[g] = &"walk"
	_until[g] = _clock + LEG_SECONDS
	for p in ms:
		var id := p.get_instance_id()
		var to := _slot_point(g, p)
		_leg_pace[id] = clampf(road_len(p.ground_pos, to) / (LEG_SECONDS * Person.PANIC_SPEED), 0.1, 1.2)
		p.chat_at = Vector2.INF
		if _run.has(id) or p.held_by_god() or p.is_asleep() or not p.can_take_duty():
			continue
		p.pace = float(_leg_pace[id])
		p.go_duty(to)


## Where `p` of group `g` belongs now: his slot at the group's stop.
func _slot_point(g: int, p: Person) -> Vector2:
	return ((_slots[g] as Array)[stop_of(g)] as Array)[int(_slot_of.get(p.get_instance_id(), 0))]


## A suspect in his group: a reaction under way runs its course; on a leg he walks to his slot at the next stop at his leg's pace; else he
## walks back to his slot at the group's stop (at every suspect's pace) and talks there while the group chats.
func _at_stand(p: Person, id: int) -> void:
	var m: Variant = _moves.get(id)
	if m != null:
		if _clock >= float(m.t2):
			_moves.erase(id)
			p.pace = SUSPECT_PACE * BACK
		elif _clock >= float(m.t1):
			if not bool(m.stopped):
				m.stopped = true
				p.go_duty(p.ground_pos)
			return
		else:
			return
	var g := int(_group[id])
	var slot := _slot_point(g, p)
	_stand[id] = slot
	if _phase[g] == &"walk":
		# Paced to reach his slot when the leg ends (spec 2.1: the three arrive together): set again whenever his walk has drifted off it.
		var left := _until[g] - _clock
		if left > 0.4 and p.ground_pos.distance_to(slot) > 0.2:
			var want := clampf(road_len(p.ground_pos, slot) / (left * Person.PANIC_SPEED), 0.1, 1.2)
			if absf(want - float(_leg_pace.get(id, want))) > 0.05:
				_leg_pace[id] = want
				p.pace = want
				p.go_duty(slot)
		if p.mind in RECALL_MINDS or (p.mind == Person.Mind.DUTY and p.anchor.distance_to(slot) > 0.3):
			p.pace = float(_leg_pace.get(id, SUSPECT_PACE))
			p.go_duty(slot)
		p.chat_at = Vector2.INF
		return
	if p.ground_pos.distance_to(slot) > AT_SLOT and not (p.mind == Person.Mind.DUTY and p.anchor.distance_to(slot) <= 0.3):
		p.pace = SUSPECT_PACE * BACK
	_back_to(p, slot)
	var home := p.mind == Person.Mind.DUTY and p.ground_pos.distance_to(slot) <= AT_SLOT
	p.chat_at = stop_point(g) if home and _phase[g] == &"chat" else Vector2.INF
	if home:
		p.pace = SUSPECT_PACE


## At LEAVE_AT (R4b): every suspect walks for the door at the pace that brings him there in WALK_SECONDS.
func _leave() -> void:
	_departed = true
	var door := lantern_door()
	# Spec 2.7: the groups arrive ARRIVE_GAP apart, the farthest first (the nearer slow to keep the gap); every member of a group paced to arrive
	# with it. The order reads roads only, never a role.
	var order: Array = []
	for g in groups.size():
		var ms := _outdoor(g)
		var mid := stop_point(g)
		if not ms.is_empty():
			mid = Vector2.ZERO
			for p in ms:
				mid += p.ground_pos / float(ms.size())
		order.append([g, road_len(mid, door)])
	order.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) > float(b[1]) or (is_equal_approx(float(a[1]), float(b[1])) and int(a[0]) < int(b[0])))
	var tracks: Array = []
	for r in order.size():
		var g: int = order[r][0]
		_rank[g] = r
		var secs := WALK_SECONDS + ARRIVE_GAP * float(r)
		var ms := _outdoor(g)
		var mid := stop_point(g)
		if not ms.is_empty():
			mid = Vector2.ZERO
			for p in ms:
				mid += p.ground_pos / float(ms.size())
		# Spec 2.7: no two groups' ways within APART -- a group starts late (whole half seconds) until its way, as it will walk it, keeps
		# clear of every group due before it (outside the door's zone, where the arrival gap keeps them apart).
		var way := _positions(_polyline(mid, door, door), maxf(road_len(mid, door) / secs, 0.05), door)
		var late := 0
		while late < 120 and not _clear_late(way, late, tracks):
			late += 1
		var mine: Array[Vector2] = []
		for k in late:
			mine.append(mid)
		mine.append_array(way)
		tracks.append(mine)
		_late[g] = _clock + float(late) * 0.5
		_due[g] = _clock + secs + float(late) * 0.5
		for p in ms:
			var id := p.get_instance_id()
			_moves.erase(id)
			p.chat_at = Vector2.INF
			_paces[id] = clampf(maxf(road_len(p.ground_pos, door) - REPORT_R, 0.1) / (secs * Person.PANIC_SPEED), 0.1, 1.0)
	rules.banner.emit(LEAVE_BANNER)


## Whether `way` (half-second positions), begun `late` half seconds late, keeps at least APART + WAY_ROOM from every one of `tracks` at the same moment.
static func _clear_late(way: Array[Vector2], late: int, tracks: Array) -> bool:
	for tr: Array in tracks:
		for k in mini(tr.size(), late + way.size()):
			var mine: Vector2 = way[0] if k < late else way[k - late]
			if mine.distance_squared_to(tr[k]) < (APART + WAY_ROOM) * (APART + WAY_ROOM):
				return false
	return true


func _walk_out(p: Person, door: Vector2) -> void:
	var id := p.get_instance_id()
	p.pace = float(_paces.get(id, _pace0.get(id, 1.0)))
	var g := int(_group.get(id, -1))
	if g >= 0 and _clock < float(_late.get(g, 0.0)):
		if not p.anchor.is_equal_approx(p.ground_pos):
			p.go_duty(p.ground_pos)  # his group starts late (spec 2.7: its way would come within APART of one due before it)
		return
	# Paced again whenever his walk drifts off the time his group is due (spec 2.7: the groups reach the door ARRIVE_GAP apart).
	var due := float(_due.get(g, -1.0)) - _clock
	if due > 0.5 and p.ground_pos.distance_to(door) > REPORT_R:
		var want := clampf(maxf(road_len(p.ground_pos, door) - REPORT_R, 0.1) / (due * Person.PANIC_SPEED), 0.1, 1.0)  # due at the report's reach
		if absf(want - float(_paces.get(id, want))) > 0.05:
			_paces[id] = want
			p.pace = want
			p.go_duty(door)
	if not (p.mind == Person.Mind.DUTY and p.anchor.is_equal_approx(door)):
		p.go_duty(door)
	if p.ground_pos.distance_to(door) <= REPORT_R and not eyes.has(p):
		_take_inside(p, null, temple)  # an innocent goes into the Temple: held in it, its fall kills him; a Temple already down takes nobody (t2review A)


## `eye` is at the door: the report is filed unless a No Leaving seals it (then he waits there, a stall and not a stop, F10).
func _arrive(eye: Person, door: Vector2) -> void:
	if crowd.law_at(door, LawZone.NO_LEAVING) != null:
		return
	if not _filed:
		_talk_reporter = eye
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
		if is_instance_valid(v):
			(v as Person).deathless_all = false
	if witness_log != null:
		if witness_log.event_logged.is_connected(_on_event):
			witness_log.event_logged.disconnect(_on_event)
		if witness_log.building_event_logged.is_connected(_on_event):
			witness_log.building_event_logged.disconnect(_on_event)
		witness_log.teardown()


# --- Mission Talk (read only; MissionTalk adds its own moments) ---

func talk_rows() -> Array:
	return MaskScenes.ROWS


## Who is who and which of TALK_MOMENTS are true now. No word may tell a spy from an honest man: no role, plan or reaction is read here, only
## what everybody sees (who chats, who is cleared, unmasked or gone, which Eye runs). A scene's suspects are of one chatting group, the one
## nearest the eye; on the walk-out, of them all. Nothing here hushes on danger (no `places`).
func talk_cast(cast: TalkCast) -> void:
	if ledger == null:
		return
	cast.near[&"witness"] = lantern_door()
	var open: Array = []  # suspects who are neither cleared, unmasked nor running
	var there := {}  # group -> true while a suspect of it is there
	var gone := false
	for v: Variant in suspects:
		if not _talk_there(v):
			gone = true
			continue
		var p := v as Person
		there[group_of(p)] = true
		if _filed and is_same(p, _talk_reporter):
			cast.put(&"eye", p)
		elif warned_eye(p):
			cast.now[&"running"] = true
			if not _filed:  # the report is the one Eye's who reached the door
				cast.put(&"eye", p)
			_talk_put(cast, &"warden", escort_of(p))
		elif ledger.cleared(p):
			cast.now[&"cleared"] = true
			cast.put(&"honest", p)
		elif masked(p):
			open.append(p)
	var reacting: Array[int] = []
	var talking: Array[int] = []
	if departed():
		for p: Person in open:
			cast.put(&"suspect", p)
		if not open.is_empty():
			cast.now[&"walk"] = true
	else:
		if gone:
			cast.now[&"one_gone"] = true
		for g: int in there:
			if _phase[g] == &"react":
				reacting.append(g)
			elif chatting(g):
				talking.append(g)
		# A reaction goes first: while one group reacts there is no `chat`, so no stranger beside it speaks of talkers.
		if not reacting.is_empty():
			cast.now[&"startled"] = true
		elif not talking.is_empty():
			cast.now[&"chat"] = true
		_talk_group(cast, open)
	# Strangers: the keepers and onlookers of the reacting groups; else of the stop where a group chats; else of both stops of all.
	for g in groups.size():
		var stops: Array = [0, 1]
		if not reacting.is_empty():
			stops = [0, 1] if reacting.has(g) else []
		elif not talking.is_empty():
			stops = [stop_of(g)] if talking.has(g) else []
		for k: int in stops:
			_talk_put(cast, &"stranger", [keeper_of(g, k), onlooker_of(g, k)])


## Of the chatting groups with one of `open`, the one nearest the eye (the first when nobody knows where that is) gives the suspects.
func _talk_group(cast: TalkCast, open: Array) -> void:
	var best := -1
	for p: Person in open:
		var g := group_of(p)
		if chatting(g) and (best < 0 or cast.eye != Vector2.INF
				and stop_point(g).distance_squared_to(cast.eye) < stop_point(best).distance_squared_to(cast.eye)):
			best = g
	if best < 0:
		return
	for p: Person in open:
		if group_of(p) == best:
			cast.put(&"suspect", p)
	if ledger.tested(best, &"fear") or ledger.tested(best, &"wonder"):
		cast.now[&"tested"] = true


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
	if ledger == null:
		return ""
	if innocent_risk(key, at):
		return MAY_BE_INNOCENT
	var kind := SignKinds.of(key)
	if kind == &"":
		return ""
	for v: Variant in eyes:
		if is_instance_valid(v) and warned_eye(v as Person) and _warded_any((v as Object).get_instance_id(), [kind] as Array[StringName]) 				and _cast_reaches(key, at, (v as Person).ground_pos):
			return WARD_BANNER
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


## Whether a cast of `key` at `at` would kill or lift a masked suspect (spec 2.3; the why-not's MAY_BE_INNOCENT, and the gate's policies ask it
## first): a power that kills (Rules.POWER_KINDS) whose reach (_harm_reach) holds one -- an Eye or an innocent alike, so the answer names no one.
## `area` (a Decree circle's share, Targeting.AREA_KEYS) and `dir` (a Windfall's line) as the cast will be made; else read off the cast just
## made, else whole; `mode` a Raise's (its spirits kill no one). Only reads.
func innocent_risk(key: String, at: Vector2, area := -1.0, dir := Vector2.ZERO, mode := "") -> bool:
	if (Rules.POWER_KINDS.get(key, []) as Array).is_empty():
		return false
	if key == "raise" and (mode == "spirit" or (mode == "" and _last_mode() == "spirit" and _this_cast(key, at) != null)):
		return false  # Raise the Dead's spirits only frighten (RaiseTheDeadFx SPIRIT): no one dies of them
	var marked: Person = _mark_pick(key, at) if SINGLE.has(key) else null
	for v: Variant in suspects:
		if not _alive(v) or (v as Person).inside or not masked(v as Person):
			continue
		var p := v as Person
		if SINGLE.has(key):
			if p == marked:
				return true
		elif _harm_reach(key, at, p.ground_pos, area, dir):
			return true
	return false


## The one a mark of `key` laid at `at` would take: the cast just made's own (its effect's `marked`), else the living person out of doors nearest
## the click within DeathMarkFx.PICK_R. Only reads.
func _mark_pick(key: String, at: Vector2) -> Person:
	var fx := _this_cast(key, at)
	if fx != null and "marked" in fx and is_instance_valid(fx.get("marked")):
		return fx.get("marked") as Person
	var best: Person = null
	var best_d := DeathMarkFx.PICK_R
	for list: Array[Person] in [crowd.citizens, crowd.soldiers]:
		for q in list:
			if is_instance_valid(q) and q.is_alive() and not q.inside and q.ground_pos.distance_to(at) <= best_d:
				best_d = q.ground_pos.distance_to(at)
				best = q
	return best


## Whether a kill of `key` at `at` reaches `g`: a lane (Windfall) by its segments' crush (KILL_R) along `dir`; a circle by its area's r, its
## roam (hounds, the risen) and its KILL_R stat, a Decree circle sized by `area`, grown as the cast just made was (_cast_grow). Only reads.
func _harm_reach(key: String, at: Vector2, g: Vector2, area := -1.0, dir := Vector2.ZERO) -> bool:
	var fx := _this_cast(key, at)
	var shape: Dictionary = Targeting.area_at(key, 1)
	if key == "windfall":
		var way := dir
		if way.length() < 0.01 and fx != null and "_dir" in fx:
			way = fx.get("_dir")
		if way.length() < 0.01:
			return at.distance_to(g) <= WindfallFx.LENGTH * 0.5 + WindfallFx.KILL_R
		way = way.normalized()
		for i in WindfallFx.SEGMENTS:
			var mid := at + way * (float(i) - float(WindfallFx.SEGMENTS - 1) * 0.5) * WindfallFx.SEG
			if mid.distance_to(g) <= WindfallFx.KILL_R:
				return true
		return false
	var r := maxf(float(shape.get("r", 0.0)), float(PowerBook.level_stat(key, 1, "KILL_R", 0.0)))
	r = maxf(r, float(shape.get("roam", 0.0)))
	if VeilRules.SIZES.has(key) and crowd != null:
		r = maxf(r, VeilRules.size(key, "RADIUS", crowd.in_dark(at)))  # a Veil power reaches twice as far in the dark (a Doom's own dusk too)
	if r <= 0.0:
		r = Crowd._cast_radius(key)
	if Targeting.AREA_KEYS.has(key):
		if area > 0.0:
			r = float(shape.get("r", r)) * area
		elif fx != null and "lv_radius" in fx:
			r = float(fx.get("lv_radius"))
	elif fx != null:
		if "lv_kill_r" in fx:
			r = maxf(r, float(fx.get("lv_kill_r")))
		if "lv_radius" in fx:
			r = maxf(r, float(fx.get("lv_radius")))
	return at.distance_to(g) <= r * _cast_grow(key, at)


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
			out.append(MapTag.person(p, MARK_EYE, _running_label(p), true))
		elif ledger != null and ledger.unmasked(p):
			out.append(MapTag.person(p, MARK_EYE, "AN EYE", true))
		elif ledger != null and ledger.cleared(p):
			out.append(MapTag.person(p, MARK_CLEARED, "CLEARED", false))
		else:
			out.append(MapTag.person(p, MARK_SUSPECT, "?", _departed))  # on the walk every suspect not cleared is pointed at from the edge
	if not _departed and timeline != null:
		# Spec 2.3: the walk-out is a countdown on the Temple (it comes sooner with each innocent killed).
		var left := ceili(timeline.seconds_to("leave") * (rules.clock_rate if is_instance_valid(rules) else 1.0))
		var at := temple.center() if is_instance_valid(temple) else lantern_door()
		var rise := temple.height if is_instance_valid(temple) else 0.0
		out.append(MapTag.place(at, MARK_SUSPECT, "WALK-OUT IN %d:%02d" % [left / 60, left % 60], rise, false))
	return out


## A running Eye's tag: "EYE - RUNNING", or the kinds he is warded against in the words of the sign ("WARDED: DEATH, SKY", spec 2.5).
func _running_label(p: Person) -> String:
	var ward := warded(p)
	if ward.is_empty():
		return "EYE - RUNNING"
	var words := PackedStringArray()
	for k in ward:
		var w := UNSEEN_WORDS if String(k).begins_with(UNSEEN) else String(k).to_upper().replace("_", " ")
		if not words.has(w):
			words.append(w)
	return "EYE - WARDED: " + ", ".join(words)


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
	if suspects.has(p) or all_keepers().has(p) or all_onlookers().has(p):
		return true
	for r: Dictionary in _run.values():
		if (r.wardens as Array).has(p):
			return true
	return false


func report() -> Dictionary:
	return {"layout": layout, "eye_plan": eye_plan, "role_plan": role_plan, "loop_plan": loop_plan, "warned": _run.size(),
		"stopped": _stopped.size(), "departed": _departed, "reported": _filed, "killed": innocents_killed(), "leave_at": leave_at()}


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
