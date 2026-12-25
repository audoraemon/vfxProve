class_name TrialDirector
extends MissionDirector
## The Trial (Tier 2, spec 5.5; plan 2 Task 5B with pre-flight B3, S9, S21, S22, S25 and Rulings R7, R8, T1, T2): break the trial's conditions.
## Hesta, a believer, will be tried in the square at TRIAL_AT. The trial needs its people (the Accuser, who preaches from ACCUSER_AT, and
## the Magistrate, who walks from the Hall at MAGISTRATE_AT), a finished platform, a crowd of CROWD_NEED, and Hesta marched in from the
## Watch House. TrialLedger holds the rules (four categories, two durable breaks of two different sign kinds win); WitnessLog says what
## caused each break. This director is the world side: the people, the platform and its carpenters, the crowd, Hesta and her escort, the
## replacements, the one rebuild, the one regather, and the trial's 20 s.
##
## - A category is BROKEN while its condition does not hold now (a person away, asleep or gone; the platform down; fewer than CROWD_NEED in
##   the square; Hesta freed). It is DURABLE once the town's one answer is spent or too late (S21): a person is removed when dead, lifted
##   or out of the walls, and the one replacement (a deputy accuser from the Temple, a second magistrate from the Citadel) is also removed
##   or cannot arrive by TRIAL_AT; a hold (a sleep, a fright, a spell) breaks it only while it holds, and is durable only when `eta()` --
##   his walk back -- is past TRIAL_AT. The platform is rebuilt once; the crowd regathers once. Hesta is accused-broken when she is out of
##   a gate, on foot, lifted or led.
## - The kind of a break (Ruling T1): a person takes WitnessLog.cause_of(p), the platform structure_cause(platform) (Blight, which the
##   log cannot see on a stall, records PLAGUE itself, S9), the crowd the kind most of its scattered members were taken by, Hesta her own
##   cause or her escort's. Each kind is read GRACE seconds after the break, at step time (R7: never `e.subjects` in a handler).
## - B3: stars stay capped at 1 until the ledger says won(); every durable call is followed by a fresh read of won().
## - The trial: from TRIAL_AT, while every condition holds and no category is durably broken it runs TRIAL_RUN seconds and the verdict is
##   given ("verdict" on the timeline). A condition that fails inside the run stops it. One durable break and it never starts: dawn ends
##   the night. Hesta's death loses at once ("hesta", DO NOT KILL, T2). The town reacts: when it knows a god is here the wardens round
##   the square double.
## Only tags(), strip_rows(), the reads and the query helpers below are reads; they change nothing (ClarityKit.assert_read_only).

## Whether the mission always plays by day (MissionBook.day_only(), GodNight.look_for).
const DAY_ONLY := false

## The three platform places in the square's main lane (each clear of the stalls and the fountain), the three temple-front places the
## Accuser sets out from, and the vetted [platform, route] pairs a night is drawn from (a test walks every one with NightVariety.fixed()).
const PLATFORM_SPOTS: Array[Vector2] = [Vector2(2.2, -2.35), Vector2(2.2, 0.65), Vector2(2.2, 2.15)]
const ACCUSER_ROUTES: Array[Vector2] = [Vector2(0.8, -4.9), Vector2(1.9, -4.9), Vector2(-0.3, -4.9)]
const LAYOUTS := [[0, 0], [1, 1], [2, 2], [0, 1], [1, 2], [2, 0]]
## Where the camera rests: the square, a little north of its middle.
const CAMERA_AT := Vector2(1.6, 0.6)

## The schedule (spec 5.5, mission seconds) and the numbers (Global Constraints).
const ACCUSER_AT := 90.0
const CROWD_AT := 120.0
const PLATFORM_DONE := 150.0
const MAGISTRATE_AT := 165.0
const MARCH_AT := 180.0
const TRIAL_AT := 210.0
const TRIAL_RUN := 20.0
const CROWD_NEED := 15
const CROWD_SIZE := 20
## The town's one answer to each loss: how long after it a deputy accuser, a second magistrate and the rebuilt platform are ready.
const DEPUTY_COMES := 20.0
const SECOND_COMES := 30.0
const REBUILD_START := 5.0
const REBUILD_TOTAL := 40.0
## The work seconds of the rebuild once it is raised (R24).
const REBUILD_WORK := REBUILD_TOTAL - REBUILD_START
## How long the crowd waits scattered before it regathers (once), seconds after the scatter is judged.
const REGATHER_AFTER := 3.0
## Seconds a break waits before its kind is read (the log settles a loud sign, and names a quiet one's subjects, in that time).
const GRACE := 1.0
## A loss no sign explains yet (a man walking out of a gate on a whisper that has worn off, a crowd scattered by a fright the log has let go)
## waits this long, seconds, for a sign to name it before it is sealed unexplained: the town's answer is spent by an act, not by a gap.
const NAME_WAIT := 10.0
## A fright spreads from mind to mind after the sign that began it: a crowd member's cause is read this far back, seconds (the log's own window is 6).
const CROWD_CAUSE_WINDOW := 14.0
## Key pieces stand at least 3 Silent Doom radii apart (spec 3.2.3).
const MIN_APART := 2.4
## No crowd stand within this of Hesta's: a Doom on a crowd member (a night Doom reaches 1.6) must not take her.
const HESTA_CLEAR := 1.7
## How near its stand a person stands for the trial, how far a warden may be and still hold Hesta, and how near a deputy's post counts as arrived.
const PRESENT_R := 3.0
const ESCORT_R := 6.0
## The least gap between the Hall's footprint and the Watch House's (t2review A, spec §4): one blast never both breaks the Magistrate and kills Hesta.
const HALL_APART := 8.0
const ARRIVE_POST := 1.0
## The platform: a stall-sized structure the carpenters raise; its size and its height as an obstacle.
const PLATFORM_SIZE := Vector2(1.0, 0.7)
const PLATFORM_H := 10.0
const PLATFORM_ROLE := &"platform"
## The painted set it draws (t2review D): SpriteArt.name_for() reads the tag.
const PLATFORM_ART := &"gpt_trial_platform"
## The painted deck (t2review D, Rulings R-T2, R-T3): the Magistrate climbs the stair and presides from it, drawn DECK_H px up; a platform that
## falls under him by an act that does not reach him throws him down beside the stair, alive, dazed DAZE_SECONDS. He climbs at CLIMB_PACE u/s.
const DECK_H := 10.0
const DAZE_SECONDS := 4.0
const CLIMB_PACE := 1.6
## How far from the deck's centre a man still stands on it.
const DECK_R := 0.9
## How fast a person on duty walks (a go_duty() walk is PANIC_SPEED times his pace, about 0.8): the walks' estimates.
const DUTY_SPEED := 1.25
## Seconds between looks at the people.
const TICK := 0.5
## The wardens round the square (they double once the town knows), each a corner of the square's walk.
const WARDENS_ROUND := 4
## The doubled wardens stand this far from the rest at the least (they come when the town is alarmed, not as a laid-out piece).
const DOUBLE_APART := 1.4
## Where they may stand: the first free ones (MIN_APART from every other piece) are taken, the first four at setup, the next four when they double.
const SQUARE_POSTS: Array[Vector2] = [Vector2(-1.0, -2.4), Vector2(3.1, -3.0), Vector2(-1.0, 6.8), Vector2(3.1, 7.3), Vector2(-1.0, 2.3),
	Vector2(3.2, 2.3), Vector2(0.9, 4.1), Vector2(0.9, -2.4), Vector2(-1.0, 0.7), Vector2(3.2, 5.9), Vector2(4.2, 0.7), Vector2(-1.0, 4.1)]

## Mission Talk: what Hesta and the Magistrates wear, so the player can tell who speaks (only their look; their roles stay).
const HESTA_LOOK := "resident_b"
const MAGISTRATE_LOOK := "merchant_b"
## Mission Talk: the moments talk_cast() reports and the roles it fills (&"witness" is not filled: a bystander is sought near the cell).
const TALK_MOMENTS: Array[StringName] = [&"before", &"cell", &"building", &"preach", &"crowd", &"built", &"judge_walks", &"judge_up",
	&"marched", &"square", &"trial", &"stuck", &"free", &"out", &"accuser_dead", &"accuser_gone", &"deputy_here", &"second_here",
	&"thrown", &"fell", &"raised", &"wrecked", &"fell_twice", &"crowd_back", &"hesta_dead"]
const TALK_ROLES: Array[StringName] = [&"accuser", &"magistrate", &"hesta", &"guard", &"warden", &"carpenter", &"crowd", &"witness"]
## How many of the crowd in the square make it a crowd that talks.
const TALK_CROWD := 6

## What a person is, for the trial's conditions.
enum Who { GONE, HELD, AWAY, PRESENT }

const MARK_PEOPLE := LegendPanel.DANGER
const MARK_PLACE := LegendPanel.PLACE
const MARK_CROWD := LegendPanel.TARGET
const MARK_HESTA := LegendPanel.CHARGE
## The why-not banners (spec 5.5, plan 5C): said as a cast is made, predicted from the state now.
const SAME_BANNER := "THE SAME SIGN TWICE - BREAK IT ANOTHER WAY"
const COMES_BANNER := "ANOTHER COMES - STOP HIM TOO"
## The verbs that take a person out of the trial's hands (a kill is one).
const REMOVING := ["kill", "banish", "lure", "hold", "seal", "lead", "confuse"]
const BANNER_BEGIN := "THE TRIAL BEGINS - BREAK IT NOW"
const BANNER_STOPPED := "THE TRIAL STOPS"
const BANNER_HESTA := "HESTA IS DEAD"
const BANNER_DEPUTY := "A DEPUTY ACCUSER LEAVES THE TEMPLE"
const BANNER_SECOND := "A SECOND MAGISTRATE LEAVES THE CITADEL"
const BANNER_REBUILD := "THE CARPENTERS RAISE THE PLATFORM AGAIN"
const BANNER_GATHER := "THE CROWD GATHERS AGAIN"
const BANNER_WARDENS := "THE WARDENS DOUBLE ROUND THE SQUARE"

## A test sets it in Kit.world()'s `before`; -1 draws from NightVariety.
static var forced_layout := -1
var variety: NightVariety = null
var layout := -1

var accuser: Person
var magistrate: Person
var hesta: Person
var platform: Structure
var carpenters: Array[Person] = []
var gathering: Array[Person] = []
var wardens: Array[Person] = []
var escorts: Array[Person] = []
## The wardens that walk with the Accuser (they follow him once he sets out).
var escort_of_accuser: Array[Person] = []
var ledger: TrialLedger
## Who saw which sign (never `log`: it would shadow @GlobalScope.log()).
var witness_log: WitnessLog

## The night's places, from the layout drawn.
var platform_at := Vector2.ZERO
var accuser_from := Vector2.ZERO
var accuser_stand := Vector2.ZERO
var magistrate_stand := Vector2.ZERO
var hesta_stand := Vector2.ZERO
var hall: Structure
var hall_door := Vector2.INF
## The Watch House (the barracks structure): Hesta's cell is in it (t2review A: she dies if it falls on her).
var watch_house: Structure
var cell_door := Vector2.ZERO
var _stands: Array[Vector2] = []
var _carp_stands: Array[Vector2] = []

## The two people slots (accuser, magistrate): {"role", "orig", "holder" (whoever stands for it now), "repl", "stand", "stage" (0 the original,
## 1 lost and the town's answer called), "lost_at", "lost2_at", "arrives" (when the replacement is at his stand), "kind_a", "kind_read",
## "sealed" (durably broken, the ledger told), "away_since"}; "lost_alive" once the original was seen lost and living (Mission Talk).
var _slots: Array[Dictionary] = []
## The replacements on their way from a door, by instance id: {"slot": index, "out": the clock he walks out at, "walk": seconds, "door": point}.
var _coming := {}
var _accuser_left := false
var _magistrate_out := false
## The man presiding from the deck now (null: nobody), the man climbing to it, and until when each person thrown down is dazed, by instance id.
var deck_man: Person = null
var _climbing: Person = null
var _dazed_until := {}

## The platform (R24: the carpenters build it): the seconds of carpenter work banked and needed to finish the build now standing, the work seconds
## before the one rebuild is raised, how often it has been broken, when and the kind of the first break.
var _work := 0.0
var _work_need := PLATFORM_DONE
var _rebuild_left := 0.0
## What stopped the carpenters: they all stopped at _stall_at (-1 while one works), the kind read for it, and whether it is read yet.
var _stall_at := -1.0
var _stall_kind: StringName = &""
var _stall_read := true
var _plat_breaks := 0
var _plat_kind_a: StringName = &""
var _plat_broke_at := -1.0
var _plat_pending := -1.0
var _rebuild_due := -1.0
var _rot_kind: StringName = &""
var _plat_sealed := false
var _plat_was_standing := true

## The crowd: gathered at CROWD_AT, scattered (judged GRACE after the count fell), regathered once.
var _gathered := false
var _regathered := false
var _scatter_since := -1.0
var _crowd_kind_a: StringName = &""
var _crowd_sealed := false
var _regather_due := -1.0

## Hesta: in her cell, marched, freed (no escort left), or out.
var _hesta_set := false
var _march_started := false
var _hesta_free := false
var _hesta_free_at := -1.0
var _free_kind: StringName = &""
var _hesta_out := false
var _hesta_dead := false

## The trial's run so far (mission seconds), and whether it is running.
var _run := 0.0
var _running := false
var _wardens_doubled := false
var _tick_in := 0.0


## The def (Tier 2 frame, spec 1 results titles, the watch Lantern); BELL never loses.
static func make_def() -> MissionDef:
	var m := MissionBook._tier2(MissionBook.TRIAL, "The Trial", PackedStringArray(["A trial is set in the square tonight.",
		"Break its conditions before it runs."]))
	m.slots = 4
	m.goal = "Break two of the trial's conditions, each in a different way, before it passes its verdict"
	m.goal_label = "Conditions broken"
	m.lose = "The verdict is given, Hesta dies, or dawn comes"
	m.camera_at = CAMERA_AT
	m.intro_from = m.camera_at + Vector2(0.0, 6.0)
	m.default_loadout = PackedStringArray(["doom", "slumber", "wisp", "smite"])
	m.director = TrialDirector
	m.lantern = LanternWatch.KIND_WATCH
	m.win_title = "THE ADVOCATE"
	m.lose_titles = {"verdict": "THE VERDICT IS GIVEN", "hesta": "HESTA IS DEAD"}
	m.make_objectives = func() -> Array[Objective]:
		var out: Array[Objective] = [StarsObjective.new("Two conditions broken", "trial", "Conditions broken"),
			EventObjective.new("verdict", "", "verdict"), EventObjective.new("hesta", "", "hesta"), ClockObjective.new(false, "Dawn", "dawn")]
		return out
	return m


func _begin() -> void:
	witness_log = WitnessLog.new().setup(rules, crowd)
	witness_log.event_logged.connect(_on_heard)
	witness_log.building_event_logged.connect(_on_heard)
	ledger = TrialLedger.new()
	if variety == null:
		variety = NightVariety.of(crowd, MissionBook.TRIAL)
		if forced_layout >= 0:
			variety = NightVariety.fixed([forced_layout], crowd._seed if crowd != null else 0, MissionBook.TRIAL)
	var picked: Array = variety.pick(LAYOUTS)
	layout = LAYOUTS.find(picked)
	platform_at = PLATFORM_SPOTS[int(picked[0])]
	accuser_from = _walkable(ACCUSER_ROUTES[int(picked[1])])
	accuser_stand = _walkable(platform_at + Vector2(0.0, -2.4))
	magistrate_stand = _walkable(platform_at + Vector2(0.0, 2.4))
	hesta_stand = _walkable(platform_at + Vector2(-2.4, 0.0))
	_carp_stands = [_walkable(platform_at + Vector2(-4.9, 0.0)), _walkable(platform_at + Vector2(2.5, 0.0))]
	cell_door = _walkable(Places.at(&"barracks") + Vector2(0.0, Places.rect(&"barracks").size.y * 0.5 + 0.6))
	platform = _raise_platform()
	_lay_stands()
	timeline = _new_timeline()
	timeline.add(ACCUSER_AT, "preach", "The Accuser preaches")
	timeline.add(CROWD_AT, "crowd", "The crowd gathers", _gather)
	timeline.add(PLATFORM_DONE, "built", "The platform is finished")
	timeline.add(MAGISTRATE_AT, "magistrate", "The Magistrate walks to the square", _magistrate_walks)
	timeline.add(MARCH_AT, "march", "Hesta is marched to the square", _march)
	timeline.add(TRIAL_AT, "trial", "The trial begins", Callable(), func() -> bool: return not _blocked())
	var taken: Array = []
	_setup_accuser(taken)
	_setup_carpenters(taken)
	_setup_magistrate(taken)
	_setup_hesta(taken)
	_setup_wardens(taken)
	crowd.escaped.connect(_on_escaped)
	rules.banner.emit("A TRIAL IS SET")


## The platform structure at `platform_at`, a stall the carpenters raise: with a way past it for the Accuser, the Magistrate and Hesta.
func _raise_platform() -> Structure:
	var s := crowd._env.add_structure(Rect2(platform_at - PLATFORM_SIZE * 0.5, PLATFORM_SIZE), PLATFORM_H, Structure.Kind.MARKET_STALL,
		PLATFORM_ROLE, PLATFORM_ART)
	town._built.append(s)  # the town takes it away with its own buildings (Town.teardown())
	return s


## The crowd's stands: walkable ground in the square nearest the platform, MARGIN from it and from the key pieces' stands.
func _lay_stands() -> void:
	var sq := Places.rect(&"market_square")
	var apart: Array[Vector2] = [accuser_stand, magistrate_stand, hesta_stand, _carp_stands[0], _carp_stands[1]]
	var cands: Array[Vector2] = []
	var y := sq.position.y + 0.2
	while y < sq.end.y:
		var x := sq.position.x + 0.2
		while x < sq.end.x:
			var g := Vector2(x, y)
			x += 0.55
			if crowd._grid != null and not crowd._grid.walkable(g):
				continue
			if absf(g.x - platform_at.x) < PLATFORM_SIZE.x * 0.5 + 0.5 and absf(g.y - platform_at.y) < PLATFORM_SIZE.y * 0.5 + 0.5:
				continue
			var clear := g.distance_to(hesta_stand) >= HESTA_CLEAR
			for a in apart:
				clear = clear and g.distance_to(a) >= 0.8
			if clear:
				cands.append(g)
		y += 0.55
	cands.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(platform_at) < b.distance_squared_to(platform_at))
	_stands.assign(cands.slice(0, CROWD_SIZE + 6))


# --- the world's people ---

func _setup_accuser(taken: Array) -> void:
	accuser = _cleric_near(lantern_door(), taken)
	var slot := _new_slot(&"accuser", accuser, accuser_stand)
	_slots.append(slot)
	taken.append(accuser)
	_make_cleric(accuser)
	_place(accuser, accuser_from)
	_setup_accuser_wardens(taken)


## Two wardens walk with the Accuser: MIN_APART from him and from each other, a step to his either side.
func _setup_accuser_wardens(taken: Array) -> void:
	var offs: Array[Vector2] = [Vector2(-MIN_APART, 0.2), Vector2(MIN_APART, 0.2)]
	for k in 2:
		var at := _walkable(accuser_from + offs[k])
		var got := _free_soldiers(at, 1, taken)
		if got.is_empty():
			continue
		taken.append(got[0])
		escort_of_accuser.append(got[0])
		got[0].send_to_post(at)
		_set_down(got[0], at)


func _setup_carpenters(taken: Array) -> void:
	for k in 2:
		var picks := _lay_near(_carp_stands[k], 1, taken)
		if picks.is_empty():
			continue
		var p := picks[0]
		taken.append(p)
		carpenters.append(p)
		_place(p, _carp_stands[k])


## The Magistrate works indoors in the Hall (the house nearest the square, S21's place map, at least HALL_APART from the Watch House: t2review A)
## until he walks at MAGISTRATE_AT.
func _setup_magistrate(taken: Array) -> void:
	watch_house = _building_at(Places.at(&"barracks"))
	var by_watch: Array = []
	if watch_house != null:
		for s: Structure in town._built:
			if is_instance_valid(s) and _gap(s.footprint, watch_house.footprint) < HALL_APART:
				by_watch.append(s)
	hall = _house_near(Places.at(&"market_square"), by_watch)
	if hall != null:
		reserved_places.append(hall)
		hall_door = _open_door(hall, magistrate_stand)
	var from := hall.center() if hall != null else magistrate_stand
	magistrate = _citizen_near(from, CitizenProfile.Role.MAYOR, taken)
	if magistrate == null:
		magistrate = _citizen_near(from, CitizenProfile.Role.NOBLE, taken)
	if magistrate == null:
		var lay := _lay_near(from, 1, taken)
		magistrate = lay[0] if not lay.is_empty() else null
	if magistrate == null:
		return
	magistrate.design_wanted = MAGISTRATE_LOOK
	taken.append(magistrate)
	_slots.append(_new_slot(&"magistrate", magistrate, magistrate_stand))
	_place(magistrate, from)
	_take_inside(magistrate, hall)


## The gap between two footprints (0 when they touch or overlap).
static func _gap(a: Rect2, b: Rect2) -> float:
	var dx := maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dy := maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return Vector2(dx, dy).length()


## Hesta sits in the Watch House's cell (the barracks, hidden) with her two wardens beside her, until MARCH_AT: held in the Watch House, so
## its fall kills them (t2review A).
func _setup_hesta(taken: Array) -> void:
	var cell := Places.at(&"barracks")
	var picks := _lay_near(cell_door, 1, taken)
	if picks.is_empty():
		return
	hesta = picks[0]
	hesta.design_wanted = HESTA_LOOK
	_hesta_set = true
	taken.append(hesta)
	_place(hesta, cell_door)
	_take_inside(hesta, null, watch_house)
	hesta.ground_pos = cell
	for s in _free_soldiers(cell_door, 2, taken):
		taken.append(s)
		escorts.append(s)
		_place(s, cell_door)
		_take_inside(s, null, watch_house)
		s.ground_pos = cell


func _setup_wardens(taken: Array) -> void:
	for k in WARDENS_ROUND:
		_post_warden(taken)


## A warden takes the next free post of SQUARE_POSTS (MIN_APART from every piece placed): a free soldier of the town, else a new one (the
## town's wardens double, they do not run short).
func _post_warden(taken: Array, apart := MIN_APART) -> void:
	for cand in _post_candidates():
		var spot := _walkable(cand)
		if _post_taken(spot, apart) or spot.distance_to(cand) > 0.3:
			continue
		var got := _free_soldiers(spot, 1, taken)
		var w: Person = got[0] if not got.is_empty() else crowd.add_soldier(spot)
		taken.append(w)
		wardens.append(w)
		w.send_to_post(spot)
		return
	push_error("TrialDirector: no post %.1f clear of the key pieces for a warden (layout %d)" % [apart, layout])


## The posts to try, in order: SQUARE_POSTS, then every walkable point of the square on a 0.6 grid, the farthest from the platform first
## (the wardens round the square stand round it, not on it).
func _post_candidates() -> Array[Vector2]:
	var out: Array[Vector2] = []
	out.append_array(SQUARE_POSTS)
	var sq := Places.rect(&"market_square")
	var grid: Array[Vector2] = []
	var y := sq.position.y + 0.1
	while y < sq.end.y:
		var x := sq.position.x + 0.1
		while x < sq.end.x:
			var g := Vector2(x, y)
			if crowd._grid == null or crowd._grid.walkable(g):
				grid.append(g)
			x += 0.6
		y += 0.6
	grid.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(platform_at) > b.distance_squared_to(platform_at))
	out.append_array(grid)
	return out


## `spot` is within MIN_APART of a piece already placed (a warden's post, the carpenters, the Accuser and his wardens).
func _post_taken(spot: Vector2, apart: float) -> bool:
	for st: Vector2 in [accuser_stand, magistrate_stand, hesta_stand]:
		if st.distance_to(spot) < apart:
			return true
	for w in wardens:
		if is_instance_valid(w) and w.anchor.distance_to(spot) < apart:
			return true
	for p in carpenters:
		if is_instance_valid(p) and p.ground_pos.distance_to(spot) < apart:
			return true
	for w in escort_of_accuser:
		if is_instance_valid(w) and w.anchor.distance_to(spot) < apart:
			return true
	return is_instance_valid(accuser) and accuser.ground_pos.distance_to(spot) < apart or spot.distance_to(platform_at) < 1.0


func _new_slot(role: StringName, p: Person, stand: Vector2) -> Dictionary:
	return {"role": role, "orig": p, "holder": p, "repl": null, "called": false, "stand": stand, "stage": 0, "lost_at": -1.0, "lost2_at": -1.0, "arrives": INF,
		"kind_a": &"", "kind_read": false, "sealed": false, "away_since": -1.0}


## `p` is a cleric of the Temple (the Accuser and his deputy wear the robe).
func _make_cleric(p: Person) -> void:
	if p != null and p.profile != null and not CitizenProfile.is_clergy(p.profile.role):
		p.profile.role = CitizenProfile.Role.CLERGY


## A cleric out of doors nearest `at`, else the lay citizen nearest it.
func _cleric_near(at: Vector2, exclude: Array) -> Person:
	var p := _citizen_near(at, CitizenProfile.Role.CLERGY, exclude)
	if p == null:
		var lay := _lay_near(at, 1, exclude)
		p = lay[0] if not lay.is_empty() else null
	return p


## `p` stands at `at` now, on duty there, with no walk to make.
func _place(p: Person, at: Vector2) -> void:
	p.go_duty(at)
	_set_down(p, at)


# --- the steps ---

func _on_heard(_e: Dictionary) -> void:
	pass  # R7: the log's events are read at step time through cause_of() and structure_cause(), never from `e.subjects` here


## The mission clock in seconds (a read for the policies): the timeline's.
func clock() -> float:
	return timeline.elapsed() if timeline != null else 0.0


func step(delta: float) -> void:
	witness_log.step(delta)
	var md := mission_delta(delta)
	_tick_in -= delta
	if _tick_in <= 0.0:
		_tick_in = TICK
		_hold(_evacuation_began())
	_step_slots()
	_step_replacements()
	_step_deck(delta)
	_step_platform(md)
	_step_crowd()
	_step_hesta()
	_step_town()
	_step_trial(md)
	_step_leaving()
	timeline.step(delta)


## The schedule's callbacks.
func _gather() -> void:
	if _gathered:
		return
	_gathered = true
	_fill_crowd()


func _magistrate_walks() -> void:
	_magistrate_out = true
	var m := _slot(&"magistrate")
	if m.is_empty() or not _alive(m.holder):
		return
	var p := m.holder as Person
	if p.inside:
		_bring_out(p, hall_door if hall_door != Vector2.INF else magistrate_stand)
	p.go_duty(m.stand)


func _march() -> void:
	if _march_started or not _hesta_set:
		return
	_march_started = true
	if _alive(hesta):
		_bring_out(hesta, cell_door)
		hesta.go_duty(hesta_stand)
	for i in escorts.size():
		var s := escorts[i]
		if _alive(s):
			_bring_out(s, _walkable(cell_door + Vector2(float(i * 2 - 1) * 0.9, 0.5)))
			s.send_to_post(hesta.ground_pos if _alive(hesta) else s.ground_pos, false, true)


## Every TICK: the actors held at their places (fearless, out of the town's flight), one back on his feet walking back to his stand, the
## Accuser and his wardens set out, the escorts walking with Hesta.
func _hold(evacuating: bool) -> void:
	var c := clock()
	var leave_at := ACCUSER_AT - _walk_estimate(accuser_from, accuser_stand)
	if not _accuser_left and c >= leave_at:
		_accuser_left = true
	var slot_a := _slot(&"accuser")
	for slot in _slots:
		var p: Variant = slot.holder
		if not _alive(p) or (p as Person).inside:
			continue
		var who := p as Person
		_hold_all([who], evacuating)
		if not who.held_by_god():
			who.fearless_left = maxf(who.fearless_left, HarvestDirector.HOLD_POST)
		var to := _post_for(slot)
		if _coming.has(who.get_instance_id()):
			to = slot.stand
		if slot.role == &"magistrate" and (deck_man == who or _climbing == who or dazed(who)):
			continue  # on the deck, on the stair or seeing stars: nobody calls him back
		_back_to(who, to)
	if not slot_a.is_empty() and _alive(slot_a.holder):
		_walk_with(slot_a.holder as Person, evacuating)
	for k in carpenters.size():
		if _alive(carpenters[k]):
			_hold_all([carpenters[k]], evacuating)
			_back_to(carpenters[k], _carp_stands[k])
	if _march_started and not _hesta_out:
		_hold_all([hesta], evacuating)
		_hold_all(escorts, evacuating)
		_walk_escort()
		if _hesta_free and _alive(hesta):
			_back_to(hesta, _way_off())
		elif _alive(hesta):
			_back_to(hesta, hesta_stand)
	for g in gathering:
		if _alive(g) and not g.inside:
			_back_to(g, _stand_of(g))


## Where a slot's holder stands now: the Accuser at the Temple front until he sets out, then the preach stand.
func _post_for(slot: Dictionary) -> Vector2:
	if slot.role == &"accuser" and not _accuser_left and slot.holder == slot.orig:
		return accuser_from
	if slot.role == &"magistrate" and not _magistrate_out and slot.holder == slot.orig:
		return hall_door if hall_door != Vector2.INF else slot.stand
	return slot.stand


## His wardens fall in behind the Accuser, a step to either side (MIN_APART at setup, close on the walk).
func _walk_with(a: Person, _evacuating: bool) -> void:
	for k in escort_of_accuser.size():
		var w := escort_of_accuser[k]
		if not _alive(w) or w.held_by_god() or not w.can_take_duty():
			continue
		var side := -1.0 if k == 0 else 1.0
		var to := _walkable(a.ground_pos + Vector2(side * 1.3, 0.2)) if _accuser_left else _walkable(accuser_from + Vector2(side * MIN_APART, 0.2))
		if w.ground_pos.distance_to(to) > 0.6:
			w.send_to_post(to, false, true)  # hurried: he is on duty, and a man on duty runs


func _walk_escort() -> void:
	if not _alive(hesta):
		return
	for k in escorts.size():
		var s := escorts[k]
		if not _alive(s) or s.held_by_god() or s.mind == Person.Mind.ASLEEP:
			continue
		var to := _walkable(hesta.ground_pos + Vector2(float(k * 2 - 1) * 0.9, 0.4))
		if s.ground_pos.distance_to(to) > 0.6:
			s.send_to_post(to, false, true)  # hurried: the escort keeps up with her


## `p` back on his feet walks back on duty to `at` (a man held by the god is left to the hold).
func _back_to(p: Person, at: Vector2) -> void:
	if p.held_by_god() or not p.can_take_duty() or at == Vector2.INF:
		return
	if p.mind in RECALL_MINDS or (p.mind == Person.Mind.DUTY and p.anchor.distance_to(at) > 0.3):
		p.go_duty(at)


## An estimate of the walk from `a` to `b` at the people's own pace (the Accuser's start time is set from it).
func _walk_estimate(a: Vector2, b: Vector2) -> float:
	return road_len(a, b) / DUTY_SPEED


func _slot(role: StringName) -> Dictionary:
	for s in _slots:
		if s.role == role:
			return s
	return {}


## What `p` is for the trial, standing for `stand`.
func _who(v: Variant, stand: Vector2) -> Who:
	if not _alive(v) or is_leaving(v):
		return Who.GONE
	var p := v as Person
	if not p.inside and Walls.outside(p.ground_pos):
		return Who.GONE
	if p.inside:
		return Who.AWAY
	# R8: a fight a power sets (a Verdict's judges, Hatred) is no taking: he keeps his own will in it, so FIGHT is not a hold.
	if p.held_by_god() or p.mind in [Person.Mind.ASLEEP, Person.Mind.PANIC, Person.Mind.FLEE] or p.home_sick or p.burning() or p.is_dreaded():
		return Who.HELD
	if p == deck_man:
		return Who.PRESENT  # presiding: his stand is the deck
	if p.ground_pos.distance_to(stand) > PRESENT_R:
		return Who.AWAY
	return Who.PRESENT


# --- the deck (t2review D) ---

## `p` was thrown down from the deck and is dazed still.
func dazed(p: Variant) -> bool:
	return _alive(p) and float(_dazed_until.get((p as Person).get_instance_id(), -1.0)) > clock()


## `p` presides from the deck now.
func on_deck(p: Variant) -> bool:
	return p != null and p == deck_man and _alive(p)


## Every frame: the man on the deck stays, and comes down (thrown, dazed) when the platform is gone under him; the Magistrate at his stand
## once the platform is finished climbs up to preside.
func _step_deck(delta: float) -> void:
	if deck_man != null:
		var p := deck_man
		if not _alive(p) or p.inside or is_leaving(p):
			_off_deck(p, true)
		elif p.ground_pos.distance_to(platform_at) > DECK_R:
			_off_deck(p, false)  # lifted, knocked or called away: he is no longer up there
		elif not _standing_now():
			_throw_down(p)
	var m := _slot(&"magistrate")
	if m.is_empty() or not _alive(m.holder):
		_climbing = null
		return
	var who := m.holder as Person
	if _climbing != null and _climbing != who:
		_off_deck(_climbing, false)
	if deck_man != null or who.inside or not _magistrate_out and who == m.orig:
		return
	var ready := _finished() and not dazed(who) and not who.held_by_god() and who.state != Person.State.DEAD and not who.burning() \
		and who.mind not in [Person.Mind.ASLEEP, Person.Mind.PANIC, Person.Mind.FLEE] and not is_leaving(who)
	if _climbing == null:
		if ready and not _coming.has(who.get_instance_id()) and who.ground_pos.distance_to(m.stand) <= ARRIVE_POST:
			_climbing = who
		else:
			return
	if not ready:
		_off_deck(who, false)
		return
	var to := who.ground_pos.move_toward(platform_at, CLIMB_PACE * delta)
	var full := magistrate_stand.distance_to(platform_at)
	var left := to.distance_to(platform_at)
	who.deck_of = platform
	who.deck_h = DECK_H * clampf(1.0 - (left - 0.4) / maxf(full - 0.4, 0.1), 0.0, 1.0)
	_set_down(who, to)
	who._sync_position()
	if left <= 0.01:
		_climbing = null
		deck_man = who


## `p` is no longer on the deck (dead or gone from it): his drawing is level again; the dead are laid in front of the stair.
func _off_deck(p: Person, laid: bool) -> void:
	if p == deck_man:
		deck_man = null
	if p == _climbing:
		_climbing = null
	if not is_instance_valid(p):
		return
	p.deck_h = 0.0
	p.deck_of = null
	p._sort_feet = Vector2.INF
	if laid and not p.inside and p.ground_pos.distance_to(platform_at) <= DECK_R:
		p.ground_pos = platform_at + Vector2(0.15, PLATFORM_SIZE.y * 0.5 + 0.4)
		p._sync_position()


## The platform falls under the man presiding (burned, rotted, lifted, broken, by an act that did not reach him): down beside the stair,
## alive, dazed DAZE_SECONDS, then he walks back (and climbs again once it is rebuilt). NOT a death and no hold.
func _throw_down(p: Person) -> void:
	_off_deck(p, false)
	p.ground_pos = magistrate_stand
	_set_down(p, magistrate_stand)
	p._sync_position()
	p.knock_down(DAZE_SECONDS, true)
	p.stun(DAZE_SECONDS)
	_dazed_until[p.get_instance_id()] = clock() + DAZE_SECONDS


## Capture-only (--show=trial --trial-stage=<deck|damaged|ruins|rebuilt>): the clock far enough on that the platform stands finished, and the
## platform shown in `what`. "deck": the Magistrate presiding; "damaged": cracked, he beside it; "ruins": down, he dazed beside the stair;
## "rebuilt": raised again over the rubble.
func dev_stage(what: String) -> void:
	timeline._elapsed = maxf(timeline._elapsed, 170.0)
	_work = _work_need
	_magistrate_out = true
	var m := _slot(&"magistrate")
	if m.is_empty() or not _alive(m.holder):
		return
	var p := m.holder as Person
	if p.inside:
		_bring_out(p, magistrate_stand)
	_set_down(p, magistrate_stand)
	match what:
		"deck":
			_set_down(p, platform_at)
			p.deck_of = platform
			p.deck_h = DECK_H
			deck_man = p
		"damaged":
			platform.damage(platform.max_hp * 0.4, platform.center() + Vector2(-3.0, -3.0), &"blast")
		"ruins":
			platform.destroy(platform.center() + Vector2(-3.0, -3.0), &"blast")
			_dazed_until[p.get_instance_id()] = clock() + DAZE_SECONDS
		"rebuilt":
			platform.destroy(platform.center() + Vector2(-3.0, -3.0), &"blast")
			platform = _raise_platform()
			_set_down(p, platform_at)
			p.deck_of = platform
			p.deck_h = DECK_H
			deck_man = p
	p._sync_position()


# --- the people category ---

## Each slot: its original lost for good (dead, lifted out of the walls, or out of a gate) calls the one replacement; the replacement lost
## too, or one who cannot arrive by TRIAL_AT, seals the category durably (S21). A holder held or away is durable only when his walk back
## is past TRIAL_AT (his hold alone breaks it while it lasts). The kinds are read GRACE after each loss, at step time (R7).
func _step_slots() -> void:
	var c := clock()
	for slot in _slots:
		# Mission Talk: a man lifted out alive and later gone from the map is freed, as a dead one is; noted while he can still be told apart.
		if _alive(slot.orig) and _who(slot.orig, slot.stand) == Who.GONE:
			slot["lost_alive"] = true
		if bool(slot.sealed):
			continue
		if int(slot.stage) == 0:
			var st := _who(slot.orig, slot.stand)
			if st == Who.GONE:
				slot.stage = 1
				slot.lost_at = c
				_call_replacement(slot)
			else:
				_check_away(slot, st, &"")
		if int(slot.stage) == 1 and not bool(slot.sealed):
			if not bool(slot.kind_read) and c >= float(slot.lost_at) + GRACE:
				var named := _kind_of(slot.orig)
				if named != &"" or c >= float(slot.lost_at) + GRACE + NAME_WAIT:
					slot.kind_read = true
					slot.kind_a = named
					if not bool(slot.called) or float(slot.arrives) > TRIAL_AT:
						_seal(slot, slot.kind_a, &"")
						continue
			var st2 := _who(slot.repl, slot.stand) if bool(slot.called) else Who.GONE
			if st2 == Who.GONE and bool(slot.called):
				if float(slot.lost2_at) < 0.0:
					slot.lost2_at = c
				if c >= float(slot.lost2_at) + GRACE:
					var named2 := _kind_of(slot.repl)
					if named2 != &"" or c >= float(slot.lost2_at) + GRACE + NAME_WAIT:
						if not bool(slot.kind_read):
							slot.kind_read = true
							slot.kind_a = _kind_of(slot.orig)
						_seal(slot, named2, slot.kind_a)
			elif bool(slot.called):
				_check_away(slot, st2, slot.kind_a)


## A holder who is not at his stand or not free: durable once his walk back ends after TRIAL_AT, read for his kind GRACE after it began.
func _check_away(slot: Dictionary, st: Who, prior: StringName) -> void:
	if st == Who.PRESENT:
		slot.away_since = -1.0
		return
	var holder: Variant = slot.orig if int(slot.stage) == 0 else slot.repl
	if not _alive(holder) or (holder as Person).inside:
		return
	var p := holder as Person
	var c := clock()
	if float(slot.away_since) < 0.0:
		slot.away_since = c
	if c < float(slot.away_since) + GRACE:
		return
	if c + walk_left(p, slot.stand) > TRIAL_AT:
		var kind := _kind_of(p)
		if kind != &"":  # nothing the god did put him there: he is only walking (S21: a break is an act)
			_seal(slot, kind, prior)


## Seals a slot: the category is durably broken by `kind` (and by `also`, the first loss's kind, when both held).
func _seal(slot: Dictionary, kind: StringName, also: StringName) -> void:
	slot.sealed = true
	_durable(TrialLedger.Cat.PEOPLE, kind, also)


## The ledger told of a durable break: the kind of the act, and the earlier act's kind when the town's answer was spent too.
func _durable(cat: TrialLedger.Cat, kind: StringName, also: StringName = &"") -> void:
	ledger.broke(cat, kind, true)
	if also != &"" and also != kind:
		ledger.broke(cat, also, true)


## The cause WitnessLog names for `v` (a person or a structure), read now (R7); &"" when nothing it logged explains him. One a fall killed while held
## (t2review A: the Magistrate in the Hall) whose death no sign names: the act that felled the building (collapsed_in() reads a freed body too).
func _kind_of(v: Variant, window := WitnessLog.CAUSE_WINDOW) -> StringName:
	var fell := collapsed_in(v)
	var e := {}
	if is_instance_valid(v):
		if v is Structure:
			e = witness_log.structure_cause(v as Structure)
		elif v is Person:
			e = witness_log.cause_of(v as Person, window)
	var kind: StringName = e.get("kind", &"")
	if kind == &"" and fell != null:
		kind = witness_log.structure_cause(fell).get("kind", &"")
	return kind


## The replacement for `slot` (once): a cleric of the Temple (a deputy accuser), a noble or lay citizen from the Citadel (a second
## magistrate). He waits inside, walks out of the door in time to be at his stand about `comes` after the loss.
func _call_replacement(slot: Dictionary) -> void:
	var is_acc: bool = slot.role == &"accuser"
	var door := lantern_door() if is_acc else _walkable(Places.at(&"citadel_gate"))
	var taken := _busy()
	var p: Person = _cleric_near(door, taken) if is_acc else _citizen_near(door, CitizenProfile.Role.NOBLE, taken)
	if p == null and not is_acc:
		var lay := _lay_near(door, 1, taken)
		p = lay[0] if not lay.is_empty() else null
	if p == null:
		return
	if is_acc:
		_make_cleric(p)
	else:
		p.design_wanted = MAGISTRATE_LOOK
	var comes := DEPUTY_COMES if is_acc else SECOND_COMES
	var walk := road_len(door, slot.stand) / DUTY_SPEED
	slot.repl = p
	slot.called = true
	slot.holder = p
	slot.arrives = clock() + maxf(comes, walk)
	_set_down(p, door)
	_ride_in(p)
	_coming[p.get_instance_id()] = {"slot": slot.role, "out": clock() + maxf(0.0, comes - walk), "walk": walk, "door": door}
	rules.banner.emit(BANNER_DEPUTY if is_acc else BANNER_SECOND)


## The replacements walk out of their door in time and are at their stand (no longer coming).
func _step_replacements() -> void:
	for id in _coming.keys():
		var obj := instance_from_id(id)
		if obj == null or not _alive(obj):
			_coming.erase(id)
			continue
		var p := obj as Person
		var c: Dictionary = _coming[id]
		var slot := _slot(c.slot)
		if p.inside and clock() >= float(c.out):
			_bring_out(p, c.door)
			p.go_duty(slot.stand)
		if not p.inside and p.ground_pos.distance_to(slot.stand) <= ARRIVE_POST:
			_coming.erase(id)


# --- the place category ---

func _standing() -> bool:
	return is_instance_valid(platform) and not platform.destroyed and not platform.taken and not platform.blighted and _rot_kind == &""


## Blight takes the platform (S9): a stall is neither blightable nor windowed, so the log never sees it. The director's own target.
func blight_target(at: Vector2) -> Vector2:
	if _standing() and platform.distance_to(at) <= BlightFx.REACH:
		return platform.center()
	return Vector2.INF


func blighted(at: Vector2) -> bool:
	if not super(at):
		return false
	if not _standing():
		return false
	_rot_kind = &"plague"
	town._built.erase(platform)
	crowd._env.remove(platform, false)
	return true


func blight_words(at: Vector2) -> String:
	return "BLIGHT - THE PLATFORM ROTS" if blight_target(at) != Vector2.INF or _rot_kind != &"" and not _standing() else ""


## The platform stands or falls: its first fall starts the rebuild (the carpenters' one), a second one is durable; the kind is read GRACE
## after each fall.
func _step_platform(md: float) -> void:
	var c := clock()
	var standing := _standing_now()
	_step_work(md)
	if _plat_was_standing and not standing:
		_plat_was_standing = false
		_plat_breaks += 1
		_plat_pending = c
		if _plat_breaks == 1:
			_plat_broke_at = c
			if _carpenter_able():
				_rebuild_due = c + REBUILD_START
				_rebuild_left = REBUILD_START
	if _plat_pending >= 0.0 and c >= _plat_pending + GRACE:
		_plat_pending = -1.0
		var kind := _rot_kind if _rot_kind != &"" else _kind_of(platform)
		_rot_kind = &""
		if _plat_breaks == 1:
			_plat_kind_a = kind
			if _rebuild_due < 0.0 or _rebuild_too_late(c):
				_plat_sealed = true
				_durable(TrialLedger.Cat.PLACE, kind)
		elif not _plat_sealed:
			_plat_sealed = true
			_durable(TrialLedger.Cat.PLACE, kind, _plat_kind_a)
	if _rebuild_due >= 0.0 and not _plat_sealed and _plat_pending < 0.0:
		if _carpenter_lost():
			_rebuild_due = -1.0
			_plat_sealed = true
			_durable(TrialLedger.Cat.PLACE, _plat_kind_a if _plat_kind_a != &"" else _kind_of(platform), _stall_kind)
		elif _working() > 0:
			_rebuild_left -= md
			if _rebuild_left <= 0.0:
				_rebuild_due = -1.0
				platform = _raise_platform()
				_work = 0.0
				_work_need = REBUILD_WORK
				_plat_was_standing = true
				rules.banner.emit(BANNER_REBUILD)
		if _rebuild_due >= 0.0 and not _plat_sealed and _rebuild_too_late(c) and _stall_read and _stall_kind != &"":
			_plat_sealed = true
			_durable(TrialLedger.Cat.PLACE, _stall_kind, _plat_kind_a)


func _standing_now() -> bool:
	return is_instance_valid(platform) and not platform.destroyed and not platform.taken and not platform.blighted and _rot_kind == &""


## A carpenter lives, free to work (the rebuild is theirs).
func _carpenter_able() -> bool:
	for p in carpenters:
		if _alive(p) and not Walls.outside(p.ground_pos) and not is_leaving(p) and not p.held_by_god() and p.mind != Person.Mind.ASLEEP:
			return true
	return false


## No carpenter is left to work the platform: every one dead, lifted or out of the walls (a hold or a sleep ends; this does not).
func _carpenter_lost() -> bool:
	for p in carpenters:
		if _alive(p) and not Walls.outside(p.ground_pos) and not is_leaving(p):
			return false
	return true


## Carpenter `i` is at work: alive, in the square at his own place, in his right mind and his own man (R24: discorded, maddened, held, whispered,
## frightened, asleep, burning, ill, walled out of the walls or dead, he is not).
func _works(i: int) -> bool:
	var p := carpenters[i]
	if not _alive(p) or p.inside or is_leaving(p) or Walls.outside(p.ground_pos):
		return false
	if p.held_by_god() or p.home_sick or p.burning() or p.is_dreaded() or p.statuses.has(MadnessManager.STATUS):
		return false
	if p.mind in [Person.Mind.PANIC, Person.Mind.FLEE, Person.Mind.ASLEEP, Person.Mind.FIGHT]:
		return false
	return p.ground_pos.distance_to(_carp_stands[i]) <= PRESENT_R


## How many carpenters are at work now.
func _working() -> int:
	var n := 0
	for i in mini(carpenters.size(), _carp_stands.size()):
		if _works(i):
			n += 1
	return n


## The platform now standing is whole (its build is done: the carpenters' work banked reached what it needs).
func _finished() -> bool:
	return _standing_now() and _work >= _work_need


## The clock the carpenters would finish the platform at, working from now without a break: INF when no carpenter can.
func _plat_finish_at() -> float:
	if not _carpenter_able():
		return INF
	var left := maxf(_work_need - _work, 0.0) if _standing_now() else maxf(_rebuild_left, 0.0) + REBUILD_WORK
	return clock() + left


## The carpenters' work (R24): the build and the one rebuild advance only while at least one carpenter is at work. All stopped: the sign that
## stopped the last of them is read (GRACE on, with the wait for a name); a finish that can no longer come by TRIAL_AT is durable, by that kind.
func _step_work(md: float) -> void:
	var c := clock()
	var working := _working()
	if working > 0:
		if _stall_at >= 0.0 and not _stall_read:
			var k := _carpenters_kind()
			if k != &"":
				_stall_kind = k
			_stall_read = true
		_stall_at = -1.0
		if _standing_now() and _work < _work_need:
			_work += md
	else:
		if _stall_at < 0.0:
			_stall_at = c
			_stall_read = false
		if not _stall_read and c >= _stall_at + GRACE:
			var k2 := _carpenters_kind()
			if k2 != &"" or c >= _stall_at + GRACE + NAME_WAIT:
				_stall_kind = k2 if k2 != &"" else _stall_kind
				_stall_read = true
	if _plat_sealed or _finished() or not _standing_now() or ledger == null:
		return
	if _stall_read and _stall_kind != &"" and (c + maxf(_work_need - _work, 0.0) > TRIAL_AT or _carpenter_lost()):
		_plat_sealed = true
		_durable(TrialLedger.Cat.PLACE, _stall_kind, _plat_kind_a)


## The sign kind that stopped the carpenters: the newest cause among those not at work (else any).
func _carpenters_kind() -> StringName:
	for pass_i in 2:
		for i in mini(carpenters.size(), _carp_stands.size()):
			if pass_i == 0 and _works(i):
				continue
			var k := _kind_of(carpenters[i])
			if k != &"":
				return k
	return &""


# --- the crowd category ---

## The crowd gathers: the lay citizens nearest the square take its stands and walk there.
func _fill_crowd() -> void:
	var held := {}
	for g in gathering:
		held[_stand_index(g)] = true
	var free_stands: Array[int] = []
	for k in mini(_stands.size(), CROWD_SIZE + 4):
		if not held.has(k):
			free_stands.append(k)
	var want := CROWD_SIZE - _can_stand()
	var came := 0
	for p in _lay_near(platform_at, 60, _busy()):
		if came >= want or free_stands.is_empty():
			break
		var k: int = free_stands.pop_front()
		if crowd._grid != null and crowd._grid.path(p.ground_pos, _stands[k]).is_empty():
			free_stands.push_front(k)
			continue
		_stand_by[p.get_instance_id()] = k
		gathering.append(p)
		p.go_duty(_stands[k])
		came += 1


var _stand_by := {}


func _stand_index(p: Person) -> int:
	return int(_stand_by.get(p.get_instance_id(), -1)) if is_instance_valid(p) else -1


func _stand_of(p: Person) -> Vector2:
	var k := _stand_index(p)
	return _stands[k] if k >= 0 and k < _stands.size() else Vector2.INF


## `p` is in the square.
func _in_square(p: Person) -> bool:
	return Places.rect(&"market_square").grow(0.5).has_point(p.ground_pos)


## How many of the crowd can stand in the square now: alive, out of doors, not running for the gates, in the square or walking to it.
func _can_stand() -> int:
	var n := 0
	for g in gathering:
		if not _alive(g) or is_leaving(g) or (g as Person).inside or Walls.outside(g.ground_pos):
			continue
		if g.mind == Person.Mind.FLEE:
			continue
		if _in_square(g) or g.mind == Person.Mind.DUTY:
			n += 1
	return n


## How many of the crowd stand in the square now (the trial's count).
func in_square() -> int:
	var n := 0
	for g in gathering:
		if _alive(g) and not (g as Person).inside and _in_square(g) and g.mind != Person.Mind.FLEE:
			n += 1
	return n


## The crowd scatters (fewer than CROWD_NEED can stand), is judged GRACE later, regathers once; scattered again, or too few at TRIAL_AT, it
## is durable.
func _step_crowd() -> void:
	if not _gathered or _crowd_sealed:
		return
	var c := clock()
	if _regather_due >= 0.0 and c >= _regather_due:
		_regather_due = -1.0
		_regathered = true
		_prune_crowd()
		_fill_crowd()
		rules.banner.emit(BANNER_GATHER)
	if _regather_due >= 0.0:
		return
	var few := _can_stand() < CROWD_NEED
	if not few:
		_scatter_since = -1.0
		if c >= TRIAL_AT:
			pass
		return
	if _scatter_since < 0.0:
		_scatter_since = c
	if c < _scatter_since + GRACE:
		return
	var kind := _crowd_kind()
	if kind == &"" and c < _scatter_since + GRACE + NAME_WAIT:
		return  # no sign names the fright yet: read again next step
	if _regathered or c >= TRIAL_AT - REGATHER_AFTER:
		_crowd_sealed = true
		_durable(TrialLedger.Cat.CROWD, kind, _crowd_kind_a)
		return
	_crowd_kind_a = kind
	_scatter_since = -1.0
	_regather_due = c + REGATHER_AFTER


## The crowd's dead and fled dropped from the list before it fills again.
func _prune_crowd() -> void:
	for k in range(gathering.size() - 1, -1, -1):
		var g := gathering[k]
		if not _alive(g) or is_leaving(g) or g.mind == Person.Mind.FLEE or Walls.outside(g.ground_pos):
			gathering.remove_at(k)


## The kind most of the crowd's scattered members were taken by (the first of equals): fled, dead, or gone from the square.
func _crowd_kind() -> StringName:
	var tally := {}
	var order: Array[StringName] = []
	for g in gathering:
		if is_instance_valid(g) and _alive(g) and not (g as Person).inside and (_in_square(g) or g.mind == Person.Mind.DUTY) and g.mind != Person.Mind.FLEE:
			continue
		var k := _kind_of(g, CROWD_CAUSE_WINDOW)
		if k == &"":
			continue
		if not tally.has(k):
			tally[k] = 0
			order.append(k)
		tally[k] = int(tally[k]) + 1
	var best: StringName = &""
	for k in order:
		if best == &"" or int(tally[k]) > int(tally[best]):
			best = k
	return best


# --- Hesta ---

## Hesta marches with her wardens. With no warden left to hold her she runs for a gate; out of a gate -- on foot, lifted or led -- the accused
## category is durably broken, by her own cause or her escort's. Her death loses (T2).
func _step_hesta() -> void:
	if not _hesta_set or _hesta_out or _hesta_dead:
		return
	var c := clock()
	if not _alive(hesta):  # in the march or in her cell (t2review A: the Watch House fell on her)
		_hesta_dead = true
		timeline.add(timeline.elapsed(), "hesta", "Hesta is dead")
		rules.banner.emit(BANNER_HESTA)
		return
	if not _march_started:
		return
	if not hesta.inside and Walls.outside(hesta.ground_pos):
		_hesta_out = true
		var kind := _kind_of(hesta)
		_durable(TrialLedger.Cat.ACCUSED, kind if kind != &"" else _free_kind)
		send_off(hesta)
		return
	if not _hesta_free and not _escort_holds():
		_hesta_free = true
		_hesta_free_at = c
	if _hesta_free and _free_kind == &"" and c >= _hesta_free_at + GRACE:
		for s in escorts:
			var k := _kind_of(s)
			if k != &"":
				_free_kind = k
				break
		if _free_kind == &"":
			_free_kind = _kind_of(hesta)


## One of her wardens holds her: alive, awake, his own man, near her.
func _escort_holds() -> bool:
	for s in escorts:
		if _alive(s) and not s.inside and not s.held_by_god() and s.mind != Person.Mind.ASLEEP and s.ground_pos.distance_to(hesta.ground_pos) <= ESCORT_R:
			return true
	return false


## Hesta's way off the map: the nearest exit.
func _way_off() -> Vector2:
	var w := Walls.way_off(hesta.ground_pos)
	return w if w != Vector2.INF else hesta.ground_pos


# --- the town ---

## Once the town knows a god is here, the wardens round the square double (spec 5.5).
func _step_town() -> void:
	if _wardens_doubled or crowd == null or not crowd.suspicion.known:
		return
	_wardens_doubled = true
	var taken := _busy()
	for k in WARDENS_ROUND:
		_post_warden(taken, DOUBLE_APART)
	rules.banner.emit(BANNER_WARDENS)


# --- the trial ---

## Whether a category's condition holds now (a read): the people at their stands, the platform up and finished, the crowd of CROWD_NEED in
## the square, Hesta marched in and held.
func holds(cat: TrialLedger.Cat) -> bool:
	match cat:
		TrialLedger.Cat.PEOPLE:
			for slot in _slots:
				if _who(slot.holder, slot.stand) != Who.PRESENT:
					return false
			return not _slots.is_empty()
		TrialLedger.Cat.PLACE:
			return _finished()
		TrialLedger.Cat.CROWD:
			return in_square() >= CROWD_NEED
		TrialLedger.Cat.ACCUSED:
			return _hesta_set and _march_started and not _hesta_free and not _hesta_out and _alive(hesta) and not hesta.inside \
				and hesta.ground_pos.distance_to(hesta_stand) <= PRESENT_R
	return false


## Whether a category is broken now, whatever its durability.
func broken(cat: TrialLedger.Cat) -> bool:
	return not holds(cat)


## Any category durably broken: the trial never starts.
func _blocked() -> bool:
	return ledger != null and _durable_count() > 0


func _durable_count() -> int:
	var n := 0
	for c in TrialLedger.Cat.values():
		if ledger.durable(c):
			n += 1
	return n


## From TRIAL_AT the trial runs TRIAL_RUN seconds while every condition holds and nothing is durably broken; a condition that fails inside
## the run stops it (it starts again from nothing when they all hold). The verdict is the timeline's "verdict". The kinds are read in this
## same step, before the timeline, so a win and the verdict in one step is a win (the objectives list the stars first).
func _step_trial(md: float) -> void:
	if clock() < TRIAL_AT:
		return
	var all_hold := true
	for c in TrialLedger.Cat.values():
		all_hold = all_hold and holds(c)
	if all_hold and not _blocked():
		if not _running:
			_running = true
			_run = 0.0
			rules.banner.emit(BANNER_BEGIN)
		_run += md
		if _run >= TRIAL_RUN and not timeline.has_come("verdict"):
			timeline.add(timeline.elapsed(), "verdict", "The verdict is given")
	elif _running:
		_running = false
		_run = 0.0
		rules.banner.emit(BANNER_STOPPED)


## Mission seconds until the trial begins (to TRIAL_AT), then the seconds the run has left; TRIAL_RUN while it waits for its conditions.
func trial_left() -> float:
	if clock() < TRIAL_AT:
		return TRIAL_AT - clock()
	return maxf(TRIAL_RUN - _run, 0.0) if _running else TRIAL_RUN


func trial_running() -> bool:
	return _running


## When the town's answer would restore category `cat` (mission seconds on the clock), INF if never; the clock now when it is whole.
func eta(cat: int) -> float:
	var c := clock()
	match cat:
		TrialLedger.Cat.PEOPLE:
			var worst := c
			for slot in _slots:
				if bool(slot.sealed):
					return INF
				if float(slot.lost_at) >= 0.0:
					if not bool(slot.called):
						return INF
					worst = maxf(worst, float(slot.arrives))
				elif _who(slot.holder, slot.stand) != Who.PRESENT and _alive(slot.holder):
					worst = maxf(worst, c + walk_left(slot.holder, slot.stand))
			return worst
		TrialLedger.Cat.PLACE:
			if _finished():
				return c
			if _plat_sealed or _plat_breaks >= 2 or not _plat_was_standing and _rebuild_due < 0.0:
				return INF
			return _plat_finish_at()
		TrialLedger.Cat.CROWD:
			if _crowd_sealed:
				return INF
			if _regather_due >= 0.0:
				return _regather_due + 15.0
			return c if holds(cat) or not _gathered else (c + 15.0 if not _regathered else INF)
		TrialLedger.Cat.ACCUSED:
			return INF if _hesta_out or _hesta_free else c
	return INF


# --- the stars (B3) ---

## Durable categories, capped at 1 until the ledger says two of them hold different kinds; re-read from the ledger every time.
func stars_stopped() -> int:
	if ledger == null:
		return 0
	if ledger.won():
		return 2
	return mini(_durable_count(), 1)


func stars_total() -> int:
	return 2


func lost_reason() -> String:
	return ""


## The person now standing in `role`'s post (&"accuser" or &"magistrate"): the original, or the replacement once he is out of doors; null while
## nobody is out (the post empty, its man dead or lifted, the replacement still inside). A read for the gate's policies.
func holder_of(role: StringName) -> Person:
	var s := _slot(role)
	if s.is_empty() or not _alive(s.holder) or (s.holder as Person).inside:
		return null
	return s.holder as Person


## The town has called the one replacement for `role` (a read for the gate's policies).
func answered(role: StringName) -> bool:
	var s := _slot(role)
	return not s.is_empty() and bool(s.called)


## The platform stands now: not fallen, taken or rotted (the carpenters' rebuild counts once it is raised).
func platform_up() -> bool:
	return _standing_now()


## The director's actors: its people, carpenters, crowd, wardens and Hesta with her escort.
func busy(p: Person) -> bool:
	return _busy().has(p)


func _busy() -> Array:
	var out: Array = []
	for slot in _slots:
		out.append(slot.holder)
		out.append(slot.orig)
	out.append_array(carpenters)
	out.append_array(gathering)
	out.append_array(wardens)
	out.append_array(escorts)
	out.append_array(escort_of_accuser)
	if _hesta_set:
		out.append(hesta)
	return out


## A person this night is built around: Blight makes him ill rather than sending him home.
func quarry(p: Person) -> bool:
	for slot in _slots:
		if slot.holder == p:
			return true
	return false


## Hesta must not be lost to Evernight's automatic takes (DO NOT KILL).
func keeps_alive(p: Person) -> bool:
	return _hesta_set and p == hesta


## Hesta's death loses (T2): the Watch House holding her is tagged HESTA INSIDE - DO NOT DESTROY (t2review A).
func loses_on_death(p: Person) -> bool:
	return _hesta_set and p == hesta


func inside_name(_p: Person) -> String:
	return "HESTA"


## Mission Talk (M-R25): an original who leaves the town alive by a gate or a boat (Crowd.escape()) is lost alive, though
## no step saw him outside the walls.
func _on_escaped(p: Person) -> void:
	for slot in _slots:
		if is_instance_valid(slot.orig) and slot.orig == p:
			slot["lost_alive"] = true


func teardown() -> void:
	if is_instance_valid(crowd) and crowd.escaped.is_connected(_on_escaped):
		crowd.escaped.disconnect(_on_escaped)
	if witness_log != null:
		for sig: Signal in [witness_log.event_logged, witness_log.building_event_logged]:
			if sig.is_connected(_on_heard):
				sig.disconnect(_on_heard)
		witness_log.teardown()


# --- reads (they change nothing) ---

## Mission Talk: the words of The Trial's people.
func talk_rows() -> Array:
	return TrialScenes.ROWS


## Mission Talk: who is who tonight and which of TALK_MOMENTS are true now. Read only; MissionTalk adds its own moments.
func talk_cast(cast: TalkCast) -> void:
	_talk_platform(cast)
	_talk_accuser(cast)
	_talk_magistrate(cast)
	_talk_hesta(cast)
	_talk_crowd(cast)
	if clock() >= TRIAL_AT and _blocked() and not ledger.won():
		cast.now[&"stuck"] = true
	if _running:
		cast.now[&"trial"] = true
		cast.left = trial_left() / maxf(rules.clock_rate, 0.01)


## `v` lives, is out of doors and has not left the town: somebody who can be seen speaking.
func _talk_there(v: Variant) -> bool:
	return _alive(v) and not (v as Person).inside and not is_leaving(v) and not Walls.outside((v as Person).ground_pos)


## Puts every one of `list` who is there into `role`.
func _talk_put(cast: TalkCast, role: StringName, list: Array) -> void:
	for v: Variant in list:
		if _talk_there(v):
			cast.put(role, v)


func _talk_accuser(cast: TalkCast) -> void:
	_talk_put(cast, &"warden", escort_of_accuser)
	var slot := _slot(&"accuser")
	if slot.is_empty():
		return
	_talk_put(cast, &"accuser", [slot.holder])
	var first: Variant = slot.orig
	if bool(slot.get("lost_alive", false)) or _alive(first) and _who(first, slot.stand) == Who.GONE:
		cast.now[&"accuser_gone"] = true
	elif not _alive(first):
		cast.now[&"accuser_dead"] = true
	if clock() < ACCUSER_AT:
		if not _accuser_left and _who(first, accuser_from) == Who.PRESENT and _talk_warden_near(first as Person):
			cast.now[&"before"] = true
	elif _who(slot.holder, slot.stand) == Who.PRESENT:
		cast.now[&"preach"] = true
	if bool(slot.called) and _who(slot.repl, slot.stand) == Who.PRESENT:
		cast.now[&"deputy_here"] = true


## One of the Accuser's wardens stands near `a`.
func _talk_warden_near(a: Person) -> bool:
	for w: Variant in escort_of_accuser:
		if _talk_there(w) and (w as Person).ground_pos.distance_to(a.ground_pos) <= ESCORT_R:
			return true
	return false


func _talk_magistrate(cast: TalkCast) -> void:
	var slot := _slot(&"magistrate")
	if slot.is_empty():
		return
	var v: Variant = slot.holder
	if bool(slot.called) and _who(slot.repl, slot.stand) == Who.PRESENT:
		cast.now[&"second_here"] = true
	if dazed(v):
		cast.now[&"thrown"] = true
	if not _talk_there(v):
		return
	cast.put(&"magistrate", v)
	var p := v as Person
	if p == deck_man:
		cast.now[&"judge_up"] = true
	elif p.ground_pos.distance_to(slot.stand) > PRESENT_R:
		cast.now[&"judge_walks"] = true


func _talk_hesta(cast: TalkCast) -> void:
	_talk_put(cast, &"guard", escorts)
	if not _hesta_set:
		return
	cast.near[&"witness"] = cell_door
	if _hesta_out:
		cast.now[&"out"] = true
	if _hesta_dead or not _hesta_out and not _alive(hesta):  # once out she leaves the map, and that is no death
		cast.now[&"hesta_dead"] = true
		return
	if not _alive(hesta):
		return
	if not hesta.inside:
		cast.put(&"hesta", hesta)  # also outside the walls: her word as she gets away
	if not _march_started:
		if hesta.inside:
			cast.now[&"cell"] = true
			cast.voices[&"hesta"] = cell_door
	elif not _hesta_out and not hesta.inside:
		if _hesta_free:
			cast.now[&"free"] = true
		elif hesta.ground_pos.distance_to(hesta_stand) > PRESENT_R:
			cast.now[&"marched"] = true
		elif not _running:
			cast.now[&"square"] = true


func _talk_crowd(cast: TalkCast) -> void:
	var here := 0
	for v: Variant in gathering:
		if _talk_there(v) and _in_square(v) and (v as Person).mind != Person.Mind.FLEE:
			cast.put(&"crowd", v)
			here += 1
	if _gathered:
		cast.places.append(platform_at)  # M-R27: a near blow is felt where the crowd stands
	if _gathered and here >= TALK_CROWD:
		cast.now[&"crowd"] = true
		if _regathered:
			cast.now[&"crowd_back"] = true


## The carpenters and their platform. A fall counts once the director has noted it (_plat_was_standing), so the second one is never
## read as the first.
func _talk_platform(cast: TalkCast) -> void:
	_talk_put(cast, &"carpenter", carpenters)
	if _standing_now():
		if _plat_breaks > 0:
			cast.now[&"raised"] = true
		elif _finished():
			cast.now[&"built"] = true
		elif _working() > 0:
			cast.now[&"building"] = true
	elif not _plat_was_standing:
		if _plat_breaks > 1:
			cast.now[&"fell_twice"] = true
		elif _talk_rebuilds():
			cast.now[&"fell"] = true
		else:
			cast.now[&"wrecked"] = true


## The platform fallen once will be built up again: the rebuild runs, and a fall not yet judged (GRACE) is not too late for it.
func _talk_rebuilds() -> bool:
	if _plat_sealed or _rebuild_due < 0.0:
		return false
	return _plat_pending < 0.0 or not _rebuild_too_late(clock())


## From the clock `c`, what is left of the wait and the work of the rebuild ends after TRIAL_AT.
func _rebuild_too_late(c: float) -> bool:
	return c + _rebuild_left + REBUILD_WORK > TRIAL_AT


## "" with one durable part: the first phase; "one" once exactly one part is durably broken (a second of another kind is the win).
func hint_phase() -> String:
	return "one" if ledger != null and _durable_count() == 1 else ""


func hint_phases() -> PackedStringArray:
	return PackedStringArray(["", "one"])


## The why-not banner for a cast of `key` at `at` (S9: from the state now, only reads). THE SAME SIGN TWICE: one part is already durably broken
## and the cast's kind is the only kind it holds, and the cast reaches a part that is not broken for good -- the second break would be the same
## sign. ANOTHER COMES: the cast reaches only people whose one replacement is unused, and takes them out (it breaks nothing for good). "" when
## the cast reaches nothing, or any part it reaches could count.
func why_not(key: String, at: Vector2) -> String:
	if ledger == null:
		return ""
	var fells := collapse_why(key, at)  # t2review A: a cast that would bring the Watch House down on Hesta
	if fells != "":
		return fells
	var kind := SignKinds.of(key)
	var verbs := MissionVerbs.verbs_of(key)
	var removes := false
	for v: String in REMOVING:
		removes = removes or v in verbs
	var counts := false  # a part it reaches that the cast could break for good
	var other := false  # a part (of a category not broken for good) it reaches at all
	var unused := false  # a person it reaches whose replacement is unused
	for slot in _slots:
		var p: Variant = slot.holder
		if not _alive(p) or (p as Person).inside or not _cast_reaches(key, at, (p as Person).ground_pos):
			continue
		if ledger.durable(TrialLedger.Cat.PEOPLE):
			continue
		other = true
		if int(slot.stage) == 0 and not bool(slot.sealed):
			unused = unused or removes
		elif removes:
			counts = true
	if _standing_now() and not ledger.durable(TrialLedger.Cat.PLACE) and _cast_reaches(key, at, platform.center()):
		other = true
		counts = counts or "strike" in verbs or "burn" in verbs or "rot" in verbs or "banish" in verbs
	if _gathered and not ledger.durable(TrialLedger.Cat.CROWD):
		for g in gathering:
			if _alive(g) and _cast_reaches(key, at, g.ground_pos):
				other = true
				counts = counts or "scare" in verbs or "kill" in verbs or "burn" in verbs or "strike" in verbs
				break
	if _hesta_set and _march_started and _alive(hesta) and not ledger.durable(TrialLedger.Cat.ACCUSED) and _cast_reaches(key, at, hesta.ground_pos):
		other = true
		counts = counts or "banish" in verbs or "lead" in verbs or "lure" in verbs
	if not other or kind == &"":
		return ""
	if _durable_count() == 1 and not ledger.won():
		for c in TrialLedger.Cat.values():
			if ledger.durable(c):
				var held := ledger.kinds(c)
				if held == [kind]:
					return SAME_BANNER
	if unused and not counts:
		return COMES_BANNER
	return ""


## The loss warning: the verdict running, and Hesta's march before it.
func threats() -> Array[Dictionary]:
	var out := super()
	if _running:
		out.append(NightThreat.make(&"verdict", "THE VERDICT IS GIVEN", "BREAK THE TRIAL", maxf(TRIAL_RUN - _run, 0.0), platform_at))
	return out


## The map's marks (S25): every person who can be removed -- the Accuser, his deputy, the Magistrate, the second magistrate -- red and
## pointed at from the edge; Hesta blue, DO NOT KILL, from MARCH_AT; the platform orange; the crowd gold with its count; the trial's
## countdown at the platform. Before MARCH_AT the Watch House carries Hesta's tag, before MAGISTRATE_AT the Hall the Magistrate's.
func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if ledger == null:
		return out
	var c := clock()
	var names := {&"accuser": "ACCUSER", &"magistrate": "MAGISTRATE"}
	for slot in _slots:
		var p: Variant = slot.holder
		if _alive(p) and not (p as Person).inside:
			var label: String = names[slot.role]
			if slot.holder != slot.orig:
				label = "DEPUTY ACCUSER" if slot.role == &"accuser" else "SECOND MAGISTRATE"
			out.append(MapTag.person(p as Person, MARK_PEOPLE, label, true))
	for id in _coming:
		var obj := instance_from_id(id)
		if obj != null and _alive(obj) and (obj as Person).inside:
			var info: Dictionary = _coming[id]
			out.append(MapTag.place(info.door, MARK_PEOPLE, "%s COMES IN %s" % ["DEPUTY ACCUSER" if info.slot == &"accuser" else "SECOND MAGISTRATE",
				UiTheme.clock(maxf(float(info.out) - c, 0.0))], 0.0, true))
	if hall != null and not _magistrate_out and is_instance_valid(hall) and _alive(magistrate) and (magistrate as Person).inside:
		out.append(MapTag.place(hall.center(), MARK_PEOPLE, "HALL - MAGISTRATE WALKS IN %s" % UiTheme.clock(maxf(MAGISTRATE_AT - c, 0.0)), 0.0, true))
	if _hesta_set and not _hesta_dead and not _hesta_out:
		if _march_started and _alive(hesta) and not hesta.inside:
			out.append(MapTag.person(hesta, MARK_HESTA, "HESTA - DO NOT KILL", true))
		elif not _march_started:
			out.append(MapTag.place(cell_door, MARK_HESTA, "CELL - HESTA MARCHED IN %s - DO NOT KILL" % UiTheme.clock(maxf(MARCH_AT - c, 0.0)), 0.0, true))
	if is_instance_valid(platform) and _standing_now():
		out.append(MapTag.place(platform.center(), MARK_PLACE, "PLATFORM", platform.height, true))
	var count := in_square() if _gathered else 0
	if _gathered and not ledger.durable(TrialLedger.Cat.CROWD):
		out.append(MapTag.place(platform_at + Vector2(0.0, -2.3), MARK_CROWD, "CROWD %d / %d" % [count, CROWD_NEED], 0.0, false))
	if _running:
		out.append(MapTag.place(platform_at, MARK_PLACE, "VERDICT IN %s" % UiTheme.clock(maxf(TRIAL_RUN - _run, 0.0)), 0.0, false))
	elif c < TRIAL_AT and not _blocked():
		out.append(MapTag.place(platform_at + Vector2(0.0, 2.6), MARK_PLACE, "TRIAL IN %s" % UiTheme.clock(TRIAL_AT - c), 0.0, false))
	return out


## The strip: the trial's run while it runs, each replacement on his way, the rebuilt platform; the schedule's own events come from the
## timeline.
func strip_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if ledger == null:
		return out
	var rate := rules.clock_rate if is_instance_valid(rules) else 1.0
	if _running:
		out.append({"in": maxf(TRIAL_RUN - _run, 0.0), "label": "The verdict is given"})
	for id in _coming:
		var obj := instance_from_id(id)
		if obj == null or not _alive(obj):
			continue
		var p := obj as Person
		var c: Dictionary = _coming[id]
		var left := (maxf(0.0, float(c.out) - clock()) + float(c.walk)) if p.inside else walk_left(p, _slot(c.slot).stand)
		out.append({"in": left * rate, "label": "A new accuser reaches the square" if c.slot == &"accuser" else "A second magistrate reaches the square"})
	if _rebuild_due >= 0.0 or (_plat_breaks == 1 and not _plat_sealed and _standing_now() and not _finished()):
		out.append({"in": maxf(_plat_finish_at() - clock(), 0.0), "label": "The platform is rebuilt"})
	return out


## A copy of the ledger's read for the gate and the tests.
func report() -> Dictionary:
	var kinds := {}
	if ledger != null:
		for c in TrialLedger.Cat.values():
			kinds[c] = ledger.kinds(c)
	return {"layout": layout, "durable": _durable_count(), "won": ledger.won() if ledger != null else false, "kinds": kinds, "running": _running,
		"run": _run, "in_square": in_square() if _gathered else 0}


## Where an info card's picture looks (Mission Info Panel): "accuser", "magistrate" (the one who stands for the slot now, red; the Hall while the
## Magistrate is in it), "hesta" (her cell, then her), "platform", "crowd" (once it has gathered). Only what the tags mark, under their conditions.
func info_spot(key: String) -> Dictionary:
	if ledger == null:
		return super(key)
	match key:
		"accuser", "magistrate":
			var role: StringName = &"accuser" if key == "accuser" else &"magistrate"
			for slot in _slots:
				if slot.role != role:
					continue
				var p: Variant = slot.holder
				if _alive(p) and not (p as Person).inside:
					return {"at": (p as Person).ground_pos, "people": [p], "color": MARK_PEOPLE}
			if role == &"magistrate" and hall != null and not _magistrate_out and is_instance_valid(hall) and _alive(magistrate) and (magistrate as Person).inside:
				return {"at": hall.center(), "people": [], "color": MARK_PEOPLE}
			return {}
		"hesta":
			if _hesta_set and not _hesta_dead and not _hesta_out:
				if _march_started and _alive(hesta) and not hesta.inside:
					return {"at": hesta.ground_pos, "people": [hesta], "color": MARK_HESTA}
				if not _march_started:
					return {"at": cell_door, "people": [], "color": MARK_HESTA}
			return {}
		"platform":
			if is_instance_valid(platform) and _standing_now():
				return {"at": platform.center(), "people": [], "color": MARK_PLACE}
			return {}
		"crowd":
			if _gathered and not ledger.durable(TrialLedger.Cat.CROWD):
				return {"at": platform_at + Vector2(0.0, -2.3), "people": [], "color": MARK_CROWD}
			return {}
	return super(key)
