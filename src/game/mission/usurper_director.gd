class_name UsurperDirector
extends MissionDirector
## The Usurper (Tier 2, spec 5.4; plan 2 Task 4B with rulings U1, U2, R3, R7, R8): arrange who rules. Captain Vey walks the north beat with three
## of his men, Sergeant Brask drills six in the barracks yard, and Lieutenant Oren (gold, DO NOT KILL), third in line, walks a wall beat that
## never comes within OREN_APART of either. Take both rivals out of command and Oren takes it. UsurperLedger holds the accusation rules and
## WitnessLog says who saw what; this director is the world side: the people, the three ways a rival falls, the march and the Watch House.
##
## - Out of command, each counts once: DEATH or vanishing (the kind is the sign that took him, WitnessLog.cause_of, read at step time: R7;
##   the alibi is alibi_now() taken the moment he is found down); DISGRACE (he flees, sleeps, is held, is in a frenzy or the law names him a
##   criminal, seen by DISGRACE_SEEN of his own men; the kind is that of the sign); UNFIT (Blight made him ill: PLAGUE, he goes home to bed).
##   A fight a power sets (a turned soldier, Voice's JUDGE) is no taking: it is never read as one (R8).
## - Accused: Oren is seized by two wardens (the lay citizens nearest him, made watchmen) and marched to the cells (the barracks' door) in about
##   MARCH_SECONDS. The march is a countdown (strip, tags, the loss warning). It ends freed when no warden is left able (dead, scared, asleep,
##   held, burning): the act that took the last of them frees him through UsurperLedger.freed(kind) with that act's own sign kind (Ruling R3:
##   a same_hand accusation never clears for a kind that took a rival, nor for no kind). A freed Oren still accused is seized again by two
##   new wardens after RESEIZE_AFTER. Reaching the cells loses ("cells"); Oren dead or carried off loses ("oren").
## - Order: Vey out first, Brask commands and the yard's patrols double. Brask out first, Vey keeps to the Watch House with his men and shows
##   at its door every DOOR_EVERY seconds for DOOR_SHOW (Ruling U2): he is out of doors, and in reach, never more than DOOR_EVERY apart.
## - The council (Tier 2 review, spec 3.2-3.3): six councillors (two undecided won by a wonder, two guests won by a fright near their rival's
##   party, two outspoken won by breaking their arrest at ARREST_AT). From CALL_AT, or at once when both rivals are out with Oren free and
##   SUPPORT_NEED supporters won, Oren walks to the council (COUNCIL_WAIT while a rival commands, the Watch House door once both are out); the
##   vote is held VOTE_HOLD after he reaches the door and judged once at VOTE_AT ("council" lost when it fails). Fewer than SUPPORT_NEED free
##   councillors loses at once ("council"). The win is both rivals out AND the vote (UsurperLedger.won).
## - Sworn men (Tier 2 review, spec 3.1): SWORN keep near each rival. A rival who falls in a sworn man's sight is replaced: the nearest one who saw
##   it takes his duties and his tag, the other joins his men; the fall goes to no ledger (no accusation, no kind, no natural excuse). One
##   replacement per rival: the replacement's fall is judged by the full rules.
## Only tags(), strip_rows(), threats(), why_not() and the query helpers below are reads: they change nothing (ClarityKit.assert_read_only).

## The four vetted wall beats Oren walks, each its two ends (he goes back and forth), all on the north wall, where the town is quiet: behind the
## Temple and three stretches east of it (the walls elsewhere are crowded with the guard, whose sight would give him an alibi for nothing: the
## gate measured fewer than 4 people about him, most of the night, on each). Each has a straight walk between its ends (tests/test_usurper.gd
## checks it on the grid), and every point of each is OREN_APART or more from every point Vey and Brask can stand at (VEY_BEAT, his way to the
## Watch House's door, the door and the yard).
const OREN_BEATS := [
	[Vector2(-1.0, -14.0), Vector2(3.0, -14.0)],
	[Vector2(5.5, -14.0), Vector2(9.5, -14.0)],
	[Vector2(9.0, -13.0), Vector2(13.0, -13.0)],
	[Vector2(7.5, -14.0), Vector2(11.5, -14.0)],
]
## The vetted draws (NightVariety.pick(), a test walks every one with NightVariety.fixed()): each is an index of OREN_BEATS.
const LAYOUTS := [[0], [1], [2], [3]]
## Vey's north beat: two points on the long north-south street, east of the market.
const VEY_BEAT := [Vector2(9.5, -3.5), Vector2(9.5, 0.5)]
## Where the camera rests: the Watch House, its yard and Vey's beat in view; Oren's beat is pointed at from the edge.
const CAMERA_AT := Vector2(7.0, 2.0)

## Spec 5.4's numbers (plan 2's Global Constraints table).
const OREN_APART := 5.0
const VEY_MEN := 3
const BRASK_MEN := 6
## How many of his own men must see a rival disgraced, and how many people must see Oren elsewhere (and how far from the death he stands).
const DISGRACE_SEEN := 3
const ALIBI_SEEN := 4
const ALIBI_FAR := 6.0
## The march: about this long from the seizing to the cells; the pace it is walked at is chosen from the road, within these bounds.
const MARCH_SECONDS := 45.0
const MARCH_PACE_MIN := 0.2
## How near a warden must come to seize Oren, and to hand him over at the cells (Oren within CELLS_TAKE of the leader).
## (1.7: the people stop short of a goal they cannot quite reach, seen 1.5 from him; a reach of 1.2 once stalled the march until dawn.)
const SEIZE_REACH := 1.7
## A walker's goal is set again only when the one he has is this far off the one he should have (a goal set every look would leave him
## circling the centre of the cell he stands in: Person.set_goal() plans afresh from where he is).
const REPATH_REACH := 1.5
const TRAIL_REPATH := 0.5
## How many of the lay citizens nearest Oren are weighed for his wardens.
const WARDEN_PICKS := 12
## How far behind the leading warden the second warden and Oren walk: Oren 1.9 or more from either (a Silent Doom takes 0.8 about its aim, twice
## that in the dark), so a Doom on his wardens never takes him.
const WARDEN_TRAIL := 1.0
const OREN_TRAIL := 2.9
const CELLS_REACH := 1.2
const CELLS_TAKE := 3.8
## A freed Oren who is still accused is seized again after this long.
const RESEIZE_AFTER := 6.0
## Ruling U2: Vey shut in the Watch House shows at its door every DOOR_EVERY seconds, for DOOR_SHOW of them.
const DOOR_EVERY := 30.0
const DOOR_SHOW := 6.0
## How long a fall waits for the log to name its cause (a loud cast settles for 0.5 s, a death is logged at the log's next step).
const GRACE := 2.0
## How far back the sign of a frenzy is looked for (a maddened man breaks out some seconds after the cast: WitnessLog's S10).
const FRENZY_WINDOW := 20.0
## The user's ruling of 2026-12-04: a rival's fall caused by the town's panic counts as the kind of the cast that started it. Ruling R23 widens it: any fall no sign names (panic, a frenzy, any chain)
## is read as the newest sign logged within this many seconds before it (WitnessLog.events(), read at step time).
const PANIC_WINDOW := 60.0
## A sign logged this much after the fall was found still counts as at it (the log and the director look on different ticks).
const FALL_SLACK := 0.3
## Seconds between looks at the people; how near his stand one counts as standing there; how near a patrol point counts as reached.
const TICK := 0.25
const ARRIVE := 0.6
## His men stand this far from Vey (outside a Slumber's circle of 1.5, inside a night's sight of 2.25).
const MEN_OFF := 2.0
## The beat walkers' pace (a share of their own): they stroll, they do not run.
const BEAT_PACE := 0.4
## Vey lingers this long at each end of his beat.
const VEY_DWELL := 8.0
## A man of the Watch House is taken in when he comes this near its door.
const ENTER_REACH := 1.2

## Brask's drill, from the yard's centre: his first four men stand at the corners (1.9 from him: outside a Slumber's circle of 1.5, inside a night's
## sight of 2.25, so a power that takes him leaves them to see it); the last two walk the patrol's loop round him (0.95 or more from him); when Vey
## falls first two of the drill (PATROL_ADDED) walk it too.
const STANDS := [Vector2(-1.8, -0.65), Vector2(1.8, -0.65), Vector2(-1.8, 0.65), Vector2(1.8, 0.65)]
const LOOP := [Vector2(-2.0, -0.95), Vector2(2.0, -0.95), Vector2(2.0, 0.95), Vector2(-2.0, 0.95)]
const PATROL_AT_FIRST := [4, 5]
const PATROL_ADDED := [2, 3]

## Tier 2 review (spec 3.1; the user's pick Q3): two sworn men keep near each rival, SWORN_NEAR-SWORN_FAR from him (outside a night Doom's 1.6 about
## him, inside the night's quiet sight 2.25 of him) and SWORN_APART from each other (more than two night Doom radii: one Doom never takes both).
## Vey's stand in two of the gaps his men's ring leaves (his men at 90, 210 and 330 degrees, 2.0 out; a sworn man SWORN_R out at 30 or 270 degrees
## is SWORN_CLEAR or more from each of them; the 150-degree gap is a wall at both ends of his beat), at DOOR_SWORN at the Watch House's door (its
## 270 is the house). Brask's stand at the yard's west end and south of it (the Watch House fills the yard's north side and his drill its ends:
## no ring point keeps SWORN_CLEAR from it, so his keep SWORN_YARD_CLEAR -- Ruling V7.1).
const SWORN := 2
const SWORN_R := 2.1
const SWORN_NEAR := 1.7
const SWORN_FAR := 2.2
const SWORN_APART := 3.3
const SWORN_CLEAR := 1.7
const SWORN_YARD_CLEAR := 0.6
const DOOR_SWORN := [PI / 6.0, PI * 5.0 / 6.0]
## The vetted sides (NightVariety, drawn after LAYOUTS): "vey" the two gap angles round his stand, "brask" the two offsets from the yard's centre.
const SWORN_SIDES := [
	{"vey": [PI / 6.0, PI * 1.5], "brask": [Vector2(-2.15, 0.0), Vector2(0.9, 1.95)]},
	{"vey": [PI * 1.5, PI / 6.0], "brask": [Vector2(-2.15, 0.0), Vector2(0.6, 2.05)]},
	{"vey": [PI / 6.0, PI * 1.5], "brask": [Vector2(-2.15, 0.0), Vector2(1.15, 1.85)]},
]
const SWORN_BANNER := "HIS SWORN MAN TAKES HIS PLACE"
const SWORN_WHY := "HIS SWORN MEN WOULD SEE IT"
const IN_PLACE := {&"vey": "IN VEY'S PLACE", &"brask": "IN BRASK'S PLACE"}

## Tier 2 review (spec 3.2-3.3): the council. COUNCILLORS (two of each kind); SUPPORT_NEED of them FOR OREN stand with him at the vote.
const COUNCILLORS := 6
const SUPPORT_NEED := 3
## The undecided's untagged stranger stands STRANGER_OFF from him (outside a night Doom's 1.6, inside the night's quiet sight 2.25).
const STRANGER_OFF := 2.0
## The guests: Vey's GUEST_OFF out from his stand at VEY_GUEST (west: clear of his men's ring and his sworn men), Brask's GUEST_OFF from the
## yard's centre at 120 degrees, past its south edge (BRASK_GUEST: 1.35 or more from every stand, loop point and sworn man's place; east and
## north are walls). One who runs in fear within GUEST_TURN of his rival's party turns FOR OREN when his fear ends.
const GUEST_OFF := 2.6
const VEY_GUEST := PI
const BRASK_GUEST := Vector2(-1.3, 2.25)
const GUEST_TURN := 4.0
## The arrests (mission seconds): an outspoken councillor seized at each and marched to the cells in about ARREST_SECONDS.
const ARREST_AT := [60.0, 120.0]
const ARREST_SECONDS := 45.0
## The council (mission seconds): called at CALL_AT (or early), the vote VOTE_HOLD after Oren reaches the door, judged once at VOTE_AT. Oren
## counts at the door within COUNCIL_R of the point COUNCIL_FRONT in front of it, his supporters within COUNCIL_NEAR of him (they stand
## COUNCIL_RING round his goal); they are paced to arrive within COUNCIL_WALK.
const CALL_AT := 210.0
const VOTE_AT := 240.0
const VOTE_HOLD := 10.0
const COUNCIL_R := 1.5
const COUNCIL_NEAR := 3.0
const COUNCIL_FRONT := 1.0
const COUNCIL_RING := 1.3
const COUNCIL_WALK := 25.0
## Where Oren waits while a rival commands (vetted: 6.8 from the yard, 9.0 from Vey's beat and his way to the door, 9.3 from the door, a road
## of 10.6 to it: 6.6 s at a walk). Every OREN_BEATS beat is on the north wall, whose only way down is the street that ends 2.4 from the north
## end of Vey's beat (no road keeps OREN_APART: tests/test_usurper.gd measures it). So from the wall Oren walks to COUNCIL_HOLD (6.0 from the
## beat) and crosses by CROSS_WAY only while Vey stands at its south end with dwell enough left that his beat cannot reach Oren on the crossing
## (_vey_clear()), or is shut in, out of command, or CROSS_SPARE past OREN_APART from the way -- Ruling V7.5.
const COUNCIL_WAIT := Vector2(3.5, 8.5)
const COUNCIL_HOLD := Vector2(9.25, -9.5)
const CROSS_WAY := [Vector2(9.25, -9.5), Vector2(9.25, -6.25), Vector2(7.75, -4.75), Vector2(4.75, -4.75), Vector2(2.75, -4.5)]
const CROSS_SPARE := 3.0
## A rival in command this much past OREN_APART from Oren on the crossing turns him (_watch_crossing(); Tier 2 review fix round 1), and the
## crossing is timed with it (_vey_clear()).
const CROSS_MARGIN := 0.5
## The crossing's timing (_vey_clear()): Oren is reckoned at this share of a run (the walk grid slows him in places), Vey at this much over his.
const CROSS_PACE := 0.85
const CROSS_HASTE := 1.1
## ...and kept this much past OREN_APART from where Vey stands or will have walked (he rests up to ARRIVE off the beat's end).
const CROSS_TIMING := 0.25
## The vetted market spots of the undecided (each [spot, the side his stranger stands]; any two are 3.6 or more apart, every stranger 5.0 or
## more from the other spots) and the outspoken's homes (by house doors, on the walk grid's town-wide network: a road of 23.7-28.9 to the
## cells, on every layout).
const MARKET_SPOTS := [[Vector2(-1.5, 0.5), Vector2.LEFT], [Vector2(0.5, 6.5), Vector2.LEFT], [Vector2(2.5, 3.5), Vector2.RIGHT]]
const HOMES := [Vector2(-3.25, -7.5), Vector2(-7.5, 0.75), Vector2(-3.25, 11.75)]
## The vetted plans (NightVariety, drawn after LAYOUTS and before SWORN_SIDES): two MARKET_SPOTS, two HOMES, and which home is arrested first.
const COUNCIL_PLANS := [
	{"market": [0, 1], "homes": [0, 1], "first": 0},
	{"market": [1, 2], "homes": [1, 2], "first": 1},
	{"market": [0, 2], "homes": [0, 2], "first": 0},
	{"market": [1, 2], "homes": [0, 2], "first": 1},
]
const FEAR_MINDS := [Person.Mind.PANIC, Person.Mind.FLEE]
## How long the councillors' frights are remembered (a loud sign is logged SETTLE after it lands, when it has frightened them).
const FRIGHT_KEEP := 3.0
const FOR_BANNER := "HE IS FOR OREN"
const JAILED_BANNER := "A COUNCILLOR IS TAKEN TO THE CELLS"
const CALL_BANNER := "THE COUNCIL MEETS - OREN WALKS TO THE WATCH HOUSE"
const VOTE_BANNER := "THE COUNCIL VOTES"
const NAMED_BANNER := "OREN IS NAMED CAPTAIN"
const TOO_FEW_COUNCIL := "TOO FEW COUNCILLORS - THE COUNCIL CANNOT SIT"
const FAILED_BANNER := "THE COUNCIL NAMES ANOTHER"
const ARREST_BANNER := "WATCHMEN SEIZE A COUNCILLOR"
const READY_BANNER := "BOTH RIVALS ARE OUT - THE COUNCIL DECIDES"
const MARK_COUNCIL := LegendPanel.NOT_YET

## Banners (plan 2's Task 4C words): an accusation's reasons, and the director's own after-the-fact outcomes.
const SAME_HAND_BANNER := "THE SAME HAND TWICE - THEY SUSPECT OREN"
const NO_ACCIDENT_BANNER := "NO ACCIDENT - THEY SUSPECT OREN"
const NO_ALIBI_BANNER := "NO ONE SAW OREN ELSEWHERE"
const TOO_FEW_BANNER := "TOO FEW OF HIS MEN SEE IT"
## Ruling R3: a cast on the wardens of a same_hand accusation, of a kind that took a rival, does not free Oren.
const STALE_BANNER := "THE SAME SIGN - A NEW SIGN FREES HIM"
const OUT_BANNER := "%s IS OUT OF COMMAND"
const BRASK_BANNER := "BRASK TAKES COMMAND - THE YARD PATROLS DOUBLE"
const VEY_BANNER := "VEY KEEPS TO THE WATCH HOUSE"
const FREED_BANNER := "OREN IS FREE"
const SEIZED_BANNER := "THE WARDENS TAKE OREN TO THE CELLS"
const MARK_OREN := LegendPanel.TARGET
const MARK_RIVAL := LegendPanel.DANGER
const MARK_PLACE := LegendPanel.PLACE
const NAMES := {&"vey": "VEY", &"brask": "BRASK"}

## Mission Talk: the moments and roles talk_cast() answers with (UsurperScenes' words use them).
const TALK_MOMENTS: Array[StringName] = [&"street", &"yard", &"wall", &"market", &"outspoken", &"arrest", &"jailed", &"friend",
	&"three_friends", &"vey_out", &"brask_out", &"one_out", &"both_out", &"shut", &"replaced", &"accused", &"wardens", &"march", &"council",
	&"gathered"]
const TALK_ROLES: Array[StringName] = [&"vey", &"veyman", &"sworn", &"brask", &"braskman", &"oren", &"councillor", &"stranger",
	&"outspoken", &"arrested", &"warden", &"prisoner", &"friend", &"veyinside", &"standin", &"witness", &"undecided", &"asker"]
## How near his wall beat Oren counts as on his wall (the talk's: not on a road to the council or back from a march).
const TALK_WALL := 1.2
## An undecided councillor and a stranger this near each other chat: his own stranger (STRANGER_OFF), never the other one's across the market.
const TALK_PAIR := 3.0

## The night's layout stream (S15): a test sets it in Kit.world()'s `before`; else NightVariety.of(crowd, USURPER) at setup.
var variety: NightVariety = null
## A tool's override (behaviour_check --layout=<i>): the LAYOUTS index to play whatever the seed draws; -1 = the draw stands.
static var forced_layout := -1
## Whether the mission always plays by day (MissionBook.day_only(), GodNight.look_for).
const DAY_ONLY := false

var layout := -1
## Oren's beat's ends, drawn.
var beat: Array[Vector2] = []
var vey: Person
var brask: Person
var oren: Person
## rival (&"vey" / &"brask") -> his men.
var men: Dictionary = {}
var ledger: UsurperLedger
## Who saw what (never `log`, which would shadow @GlobalScope.log(): S22).
var witness_log: WitnessLog
## The Watch House (the barracks structure), read once at setup: Vey's people shut in are held in it, and once it is down nobody is shut in
## again (t2review A fix round 1: never hidden in a ruin).
var watch_house: Structure
## Tier 2 review: rival -> his sworn men still sworn (emptied when one replaces him); the SWORN_SIDES entry drawn.
var sworn: Dictionary = {}
var sworn_side := -1

## Brask's yard (the Places' rect) and the Watch House's door, where the cells are.
var _yard := Rect2()
var _cells_at := Vector2.INF
var _clock := 0.0
var _tick_in := 0.0
var _heard := 0
## The falls found and not yet put to the ledger: rival -> {"how", "at", "alibi", "t", "who"}.
var _pending: Dictionary = {}
## The people's places: instance id -> the stand (Brask's drill).
var _stand_of := {}
var _loop_at := {}
var _patrollers: Array = PATROL_AT_FIRST.duplicate()
## Vey's beat: the end he walks to, and how long he has stood at it.
var _vey_to := 0
var _vey_dwell := 0.0
## Oren's beat: the end he walks to.
var _oren_to := 1
## The first fall's order has been acted on.
var _ordered := false
## Vey is shut in the Watch House: his people have been called to its door, which comes next, and when he next shows.
var _shut := false
var _shown := false
var _door_at := INF
var _hide_at := INF
## The march: &"" (none), &"seize" (the wardens are coming), &"march"; the wardens and how each one stands (an active one is able; a lost one is
## noted with the time and awaits its cause); the paces they walked at before it; the act that freed Oren (waiting for the cause) and when.
var _march: StringName = &""
var wardens: Array[Person] = []
var _lost_wardens: Array[Dictionary] = []
var _paces := {}
var _freed_at := -1.0
var _reseize_in := -1.0
var _lost := {}
## Where each rival stood at the last look he was alive (a rival found freed has no body to read).
var _last := {}
## A sworn man's own place by instance id: Vey's, his index k (an int: SWORN_SIDES' angle k round his stand, DOOR_SWORN[k] at the door); Brask's,
## the offset from the yard's centre (a Vector2). Kept by the one who joins the men when the other replaces the rival.
var _sworn_spot := {}
var _vey_angles: Array = []
## rival -> the sworn men who saw him at the last look he stood in command (alive, out of doors, not in the god's hand, within the walls): a death
## or a vanishing is seen by them (a sign that kills him in the same breath also frightens them: what they saw is read from before it).
var _sworn_saw := {}
## rival -> true once a sworn man has taken his place; rival -> the man who fell first.
var _replaced := {}
var _first := {}
## Tier 2 review (spec 3.2-3.3): the councillors and the undecided's strangers; the COUNCIL_PLANS entry drawn; the arrests in their order
## ({"who", "at", "state" (&"wait", &"seize", &"march", &"done"), "wardens", "paces"}).
var councillors: Array[Person] = []
var strangers: Array[Person] = []
var council_plan := -1
var arrests: Array[Dictionary] = []
## By instance id: a councillor's kind, his own spot (a stranger's too), the rival a guest watches; who is FOR OREN, jailed, frightened near
## his rival's party (a guest); the councillors' frights at each look ({"t", "ids"}); the log's events not yet read.
var _ckind := {}
var _cspot := {}
var _guest_of := {}
var _for := {}
var _jailed := {}
var _scared := {}
var _fright_log: Array[Dictionary] = []
var _cq: Array[Dictionary] = []
## The night's own clock (mission seconds); the council called, the vote due (-1: none), an early vote held, Oren seated.
var _night := 0.0
var _called := false
var _vote_due := -1.0
var _early_tried := false
var _seated := false
## The council's point (COUNCIL_FRONT in front of the Watch House's door); Oren's council walk still to go and the state it was made for; the
## paces the council walk changed (to put back) and each walker's goal it was paced for.
var _council_at := Vector2.INF
var _route: Array[Vector2] = []
var _route_for := ""
var _cpaces := {}
var _cgoal := {}
## The share of its level's circle a sized Decree circle is asked about with (why_not_sized(); 1.0 otherwise): read by _cast_grow().
var _why_area := 1.0
## Where Oren waits while the only road to his next point leaves the walls (a fire or a fall closing the streets); INF while he walks.
var _oren_hold := Vector2.INF
## Oren's last goal found to keep inside the walls (_keep_oren_inside(); INF: none yet).
var _oren_goal_ok := Vector2.INF
## Where Oren last stood alive, out of doors and within the walls: only the talk reads it.
var _talk_oren_at := Vector2.INF


static func make_def() -> MissionDef:
	var m := MissionBook._tier2(MissionBook.USURPER, "The Usurper", PackedStringArray(["Two rivals want the Citadel's command.",
		"Put Oren in command before dawn."]))
	m.slots = 4
	m.goal = "Take Vey and Brask out of command and bring Oren to the council with three supporters"
	m.goal_label = "Oren named Captain"
	m.lose = "Oren dies or reaches the cells, too few councillors are left, or the 4:00 vote does not name him"
	m.camera_at = CAMERA_AT
	m.intro_from = m.camera_at + Vector2(0.0, 6.0)
	m.default_loadout = PackedStringArray(["doom", "slumber", "wisp", "smite"])
	m.director = UsurperDirector
	m.lantern = LanternWatch.KIND_WATCH
	m.win_title = "THE KINGMAKER"
	m.lose_titles = {"oren": "OREN IS DEAD", "cells": "OREN IS TAKEN TO THE CELLS", "council": "THE COUNCIL NAMES ANOTHER"}
	m.make_objectives = func() -> Array[Objective]:
		var out: Array[Objective] = [StarsObjective.new("Oren named Captain", "usurper", "Rivals out, then the vote"),
			EventObjective.new("oren", "", "oren"), EventObjective.new("cells", "", "cells"), EventObjective.new("council", "", "council"),
			ClockObjective.new(false, "Dawn", "dawn")]
		return out
	return m


func _begin() -> void:
	witness_log = WitnessLog.new().setup(rules, crowd)
	witness_log.event_logged.connect(_on_event)
	witness_log.building_event_logged.connect(_on_event)
	_yard = Places.rect(&"barracks_yard")
	_cells_at = _walkable(Vector2(Places.rect(&"barracks").get_center().x, Places.rect(&"barracks").end.y + 0.5))
	watch_house = _building_at(Places.at(&"barracks"))
	if variety == null:
		variety = NightVariety.of(crowd, MissionBook.USURPER)
		if forced_layout >= 0:
			variety = NightVariety.fixed([forced_layout], crowd._seed if crowd != null else 0, MissionBook.USURPER)
	var picked: Array = variety.pick(LAYOUTS)
	layout = LAYOUTS.find(picked)
	for p: Vector2 in OREN_BEATS[int(picked[0])]:
		beat.append(p)
	var plan: Variant = variety.pick(COUNCIL_PLANS)
	council_plan = COUNCIL_PLANS.find(plan)
	var side: Variant = variety.pick(SWORN_SIDES)
	sworn_side = SWORN_SIDES.find(side)
	_council_at = _walkable(_cells_at + Vector2(0.0, COUNCIL_FRONT))
	timeline = _new_timeline()
	ledger = UsurperLedger.new()
	var taken: Array = []
	oren = _appoint(beat[0], taken)
	if oren != null:
		oren.madness_proof = true  # the council resists Madness (Ruling V7.23)
	vey = _appoint(VEY_BEAT[0], taken)
	var c := _yard.get_center()
	brask = _appoint(c, taken)
	men[&"vey"] = [] as Array[Person]
	men[&"brask"] = [] as Array[Person]
	for i in VEY_MEN:
		var spot := _ring_spot(VEY_BEAT[0], MEN_OFF, i, VEY_MEN, PI * 0.5)
		var p := _appoint(spot, taken)
		if p != null:
			(men[&"vey"] as Array).append(p)
	for i in BRASK_MEN:
		var patrols := PATROL_AT_FIRST.has(i)
		var spot := _walkable(c + (LOOP[(i - 4) * 2] as Vector2)) if patrols else _walkable(c + (STANDS[i] as Vector2))
		var p := _appoint(spot, taken)
		if p != null:
			(men[&"brask"] as Array).append(p)
			if patrols:
				_loop_at[p.get_instance_id()] = (i - 4) * 2
			else:
				_stand_of[p.get_instance_id()] = spot
	sworn[&"vey"] = [] as Array[Person]
	sworn[&"brask"] = [] as Array[Person]
	_vey_angles = (side as Dictionary).vey
	for k in SWORN:
		var p := _appoint(_vey_sworn_at(VEY_BEAT[0], k), taken)
		if p != null:
			(sworn[&"vey"] as Array).append(p)
			_sworn_spot[p.get_instance_id()] = k
		var off: Vector2 = (side as Dictionary).brask[k]
		var q := _appoint(_walkable(c + off), taken)
		if q != null:
			(sworn[&"brask"] as Array).append(q)
			_sworn_spot[q.get_instance_id()] = off
			_stand_of[q.get_instance_id()] = _walkable(c + off)
	_seat_council(plan as Dictionary, taken)
	rules.banner.emit("TWO RIVALS, ONE CITADEL")


## The lay citizen nearest `at`, none of `taken`, made a watchman and set down there; null for none.
func _appoint(at: Vector2, taken: Array) -> Person:
	var near := _lay_near(at, 1, taken)
	if near.is_empty():
		return null
	var p := near[0]
	taken.append(p)
	_watchman(p)
	var spot := _walkable(at)
	p.pace *= BEAT_PACE
	p.go_duty(spot)
	_set_down(p, spot)
	return p


## `p` in the watch cloak and lantern.
func _watchman(p: Person) -> void:
	if p.profile != null:
		p.profile.role = CitizenProfile.Role.WATCHMAN


## Vey's sworn man k's place round `stand` (DOOR_SWORN at the Watch House's door, else his drawn gap angle).
func _vey_sworn_at(stand: Vector2, k: int) -> Vector2:
	var a: float = DOOR_SWORN[k] if stand == _cells_at else float(_vey_angles[k])
	return _walkable(stand + Vector2.from_angle(a) * SWORN_R)


func _on_event(e: Dictionary) -> void:
	_heard += 1  # every look reads cause_of() itself (R7: never e.subjects here, they fill up to SUBJECT_WINDOW after the event)
	_cq.append(e)  # the councillors read who saw it at the next look (e.witnesses is fixed when it is logged)


## One step: the log's clock, then every TICK the people (held at their places out of the town's flight), the falls and their causes, the order,
## the march and the Watch House, then the timeline. The objectives judge after it (S3).
func step(delta: float) -> void:
	_clock += delta
	_night += mission_delta(delta)
	witness_log.step(delta)
	_tick_in -= delta
	if _tick_in <= 0.0:
		_tick_in = TICK
		_look(_evacuation_began())
	timeline.step(delta)


func _look(evacuating: bool) -> void:
	_hold_all(_everyone(), evacuating)
	_find_falls()
	_note_sworn()
	_settle_falls()
	_step_order()
	_keep_oren_inside()
	_step_oren_loss()
	_step_march()
	_step_house()
	_step_councillors()
	_step_arrests()
	_step_council()
	_step_walkers()
	if ledger.ready(_alive(oren)) and not _lost.has(&"won"):
		_lost[&"won"] = true
		rules.banner.emit(READY_BANNER)


# --- the falls ---

## A rival's body, or a freed one (a Variant: read it through MissionDirector._alive()).
func person_of(rival: StringName) -> Variant:
	return vey if rival == &"vey" else brask


## Each rival not yet out: found down (dead, freed, outside the walls), unfit (ill) or disgraced (the state, seen by his own men). A fall a sworn
## man saw is no fall: he takes the rival's place (_replace(); spec 3.1) and nothing reaches the ledger.
func _find_falls() -> void:
	for r: StringName in UsurperLedger.RIVALS:
		if ledger.out(r) or _pending.has(r):
			continue
		var v: Variant = person_of(r)
		if v == null:
			continue
		var f := {}
		if not is_instance_valid(v):
			f = {"how": &"vanish", "at": _last_at(r), "alibi": alibi_now(_last_at(r)), "t": _clock, "who": null}
		else:
			var p := v as Person
			if p.is_alive():
				_last[r] = p.ground_pos
			if not p.is_alive():
				f = {"how": &"death", "at": p.ground_pos, "alibi": alibi_now(p.ground_pos), "t": _clock, "who": p}
			elif not p.inside and (Walls.outside(p.ground_pos) or is_leaving(p)):
				f = {"how": &"vanish", "at": p.ground_pos, "alibi": alibi_now(p.ground_pos), "t": _clock, "who": p}
			elif p.ill_left() > 0.0 or p.home_sick:
				f = {"how": &"unfit", "at": p.ground_pos, "alibi": true, "t": _clock, "who": p, "kind": &"plague"}
			elif _disgraced_state(p) and _men_seeing(r) >= DISGRACE_SEEN:
				var kind := _cause_kind(p, true)
				if kind == &"":
					kind = _panic_kind(_clock)
				if kind != &"":
					f = {"how": &"disgrace", "at": p.ground_pos, "alibi": true, "t": _clock, "who": p, "kind": kind}
		if f.is_empty():
			continue
		var seers := _seers_of(r, f)
		if not seers.is_empty():
			_replace(r, seers, f.at)
		else:
			_pending[r] = f


## The sworn men who saw rival `r`'s fall `f`: a death or a vanishing, those who saw him at the last look he stood (_sworn_saw) and still live;
## a disgrace or an illness, those who see him now. Empty once he has been replaced (one replacement per rival).
func _seers_of(r: StringName, f: Dictionary) -> Array[Person]:
	var out: Array[Person] = []
	if _replaced.has(r):
		return out
	if f.how == &"death" or f.how == &"vanish":
		for s: Variant in _sworn_saw.get(r, []):
			if _alive(s) and (sworn[r] as Array).has(s):
				out.append(s as Person)
		return out
	return _sworn_seeing(r, f.at)


## Sworn man `s` sees `at` now: alive, out of doors, awake, not in the god's hand (lured, whispered, held), not frightened, fighting or in a frenzy,
## and within the quiet sign's sight of it, scaled by the light (Crowd.witnesses_of()'s rule, for one man; spec 3.1). A read.
func _sworn_sees(s: Variant, at: Vector2) -> bool:
	if not _alive(s) or not crowd.can_witness(s):
		return false
	var p := s as Person
	if p.mind in [Person.Mind.PANIC, Person.Mind.FLEE, Person.Mind.FIGHT] or p.statuses.has(MadnessManager.STATUS):
		return false
	var reach := Suspicion.QUIET_SIGN_SIGHT * crowd.sight_scale_at(p.ground_pos, at)
	return p.ground_pos.distance_to(at) <= crowd.sight(p, at, reach)


## Rival `r`'s sworn men who see `at` now. A read.
func _sworn_seeing(r: StringName, at: Vector2) -> Array[Person]:
	var out: Array[Person] = []
	for s: Variant in sworn.get(r, []):
		if _sworn_sees(s, at):
			out.append(s as Person)
	return out


## Each rival alive, out of doors and within the walls -- in command or in the god's hand (whispered, lured, confused: final review I2) -- the
## sworn men who see him now; a rival inside is seen by nobody.
func _note_sworn() -> void:
	for r: StringName in UsurperLedger.RIVALS:
		if ledger.out(r) or _pending.has(r) or _replaced.has(r):
			continue
		var v: Variant = person_of(r)
		if not _alive(v):
			continue
		var p := v as Person
		if p.inside:
			_sworn_saw[r] = [] as Array[Person]
			continue
		if Walls.outside(p.ground_pos) or is_leaving(p):
			continue
		_sworn_saw[r] = _sworn_seeing(r, p.ground_pos)


## A sworn man saw rival `r` fall: the nearest of `seers` to `at` takes his place (his duties, his men, his tag), the other joins his men, and
## the one who fell is let go (no ledger fall: spec 3.1).
func _replace(r: StringName, seers: Array[Person], at: Vector2) -> void:
	var best := seers[0]
	for s in seers:
		if s.ground_pos.distance_to(at) < best.ground_pos.distance_to(at):
			best = s
	var old: Variant = person_of(r)
	_first[r] = old
	_replaced[r] = true
	if r == &"vey":
		vey = best
	else:
		brask = best
	for s: Variant in sworn[r]:
		if s != best and _alive(s):
			(men[r] as Array).append(s)
	sworn[r] = [] as Array[Person]
	_sworn_saw.erase(r)
	_last[r] = best.ground_pos
	if _alive(old):
		crowd.off_duty(old as Person)
	rules.banner.emit(SWORN_BANNER)


func _last_at(r: StringName) -> Vector2:
	return _last.get(r, Vector2.INF)


## A rival in a state that shames him before his men: running in fear, asleep, in the god's hand, in a frenzy, or named a criminal by the law.
## (A fight a power sets is none of these: R8.)
static func _disgraced_state(p: Person) -> bool:
	return p.mind in [Person.Mind.FLEE, Person.Mind.PANIC, Person.Mind.ASLEEP] or p.held_by_god() \
		or p.statuses.has(MadnessManager.STATUS) or LawMark.wanted(p)


## How many of rival `r`'s own men see him now: awake, out of doors and within the quiet sign's sight (scaled by the light) of him.
func _men_seeing(r: StringName) -> int:
	var v: Variant = person_of(r)
	if not _alive(v):
		return 0
	return _men_seeing_at(r, (v as Person).ground_pos, v as Person)


func _men_seeing_at(r: StringName, at: Vector2, but: Person) -> int:
	var points: Array[Vector2] = [at]
	var exclude: Array[Person] = []
	if is_instance_valid(but):
		exclude.append(but)
	var n := 0
	for w in crowd.witnesses_of(points, Suspicion.QUIET_SIGN_SIGHT, exclude):
		if (men[r] as Array).has(w):
			n += 1
	return n


## The sign kind that took `p` out, from the log's newest event naming him (R7: read now, never from a handler); &"" when none.
func _cause_kind(p: Person, wide := false) -> StringName:
	if not is_instance_valid(p):
		return &""
	var window := FRENZY_WINDOW if wide and p.statuses.has(MadnessManager.STATUS) else WitnessLog.CAUSE_WINDOW
	return StringName(witness_log.cause_of(p, window).get("kind", &""))


## The kind of the newest sign logged at or before `fell_at` (the clock the fall was found) and within PANIC_WINDOW of it: the cast that started the
## town's panic. A sign cast after the fall never names it (the wait for the log lets later casts in). &"" when there is none. Only reads.
func _panic_kind(fell_at: float) -> StringName:
	var all := witness_log.events()
	for i in range(all.size() - 1, -1, -1):
		var e := all[i]
		var age := fell_at - float(e.time)
		if age >= -FALL_SLACK and age <= PANIC_WINDOW and StringName(e.kind) != &"":
			return StringName(e.kind)
	return &""


## Each fall found waits for the log to name its cause (up to GRACE), then goes to the ledger. A death no sign claims is the &"unknown" kind
## (a fire, a fall): he is out all the same, and two unknowns are one hand.
func _settle_falls() -> void:
	for r in _pending.keys():
		var f: Dictionary = _pending[r]
		var kind := StringName(f.get("kind", &""))
		var who: Variant = f.who
		if kind == &"" and is_instance_valid(who):
			kind = _cause_kind(who as Person)
		if kind == &"" and collapsed_in(who) != null:
			kind = StringName(witness_log.structure_cause(collapsed_in(who)).get("kind", &""))  # t2review A: the act that felled the Watch House on him
		if kind == &"" and _clock - float(f.t) < GRACE:
			continue
		if kind == &"":
			kind = _panic_kind(float(f.t))  # R23: a fall no sign names (panic, frenzy, any chain) takes the newest sign's kind within PANIC_WINDOW
		if kind == &"":
			kind = &"unknown"
		_pending.erase(r)
		_fall(r, f.how, kind, bool(f.alibi), who)


func _fall(r: StringName, how: StringName, kind: StringName, alibi: bool, who: Variant) -> void:
	var result := ledger.fall(r, how, kind, alibi)
	if result == &"already_out" or result == &"none":
		return
	rules.banner.emit(OUT_BANNER % NAMES[r])
	if how == &"unfit" and is_instance_valid(who) and (who as Person).is_alive():
		(who as Person).send_home_sick()
	if result == &"accused":
		rules.banner.emit(_reason_words(ledger.accused_why()))
		if _march == &"" and _reseize_in < 0.0:
			_begin_seize()


static func _reason_words(why: StringName) -> String:
	match why:
		&"same_hand":
			return SAME_HAND_BANNER
		&"no_accident":
			return NO_ACCIDENT_BANNER
	return NO_ALIBI_BANNER


## What the town does about the first fall (the order matters): Vey first, Brask commands and the yard's patrols double; Brask first, Vey keeps to
## the Watch House with his men.
func _step_order() -> void:
	if _ordered or ledger.first_out() == &"":
		return
	_ordered = true
	if ledger.first_out() == &"vey":
		_patrollers.append_array(PATROL_ADDED)
		rules.banner.emit(BRASK_BANNER)
	else:
		_shut = true
		_door_at = INF
		rules.banner.emit(VEY_BANNER)


# --- the alibi ---

## Whether a death at `at` has an alibi for Oren: ALIBI_SEEN or more people (not Oren) see him, to the quiet sign's sight, and he stands ALIBI_FAR or
## more from the death. A read.
func alibi_now(at: Vector2) -> bool:
	if not _alive(oren) or oren.inside or at == Vector2.INF or oren.ground_pos.distance_to(at) < ALIBI_FAR:
		return false
	var points: Array[Vector2] = [oren.ground_pos]
	var exclude: Array[Person] = [oren]
	return crowd.witnesses_of(points, Suspicion.QUIET_SIGN_SIGHT, exclude).size() >= ALIBI_SEEN


# --- Oren's loss ---

## How far in from where he stands, towards the market, Oren is turned when a run would take him past the walls (Ruling V7.30).
const OREN_TURN_IN := 2.5
## How long a flight for a gate turned back leaves Oren calm (Person.reassure()) before a fright may move him again (Ruling V7.30).
const OREN_CALM := 3.0


## Oren never leaves the town walls (Ruling V7.30, the user 2026-12-11): a fright may still set him running (PANIC) or make for a gate (FLEE),
## but a goal past the walls, or one whose road leaves them, is turned OREN_TURN_IN in towards the market -- the guard his council walk keeps
## (_road_inside()) -- and a flight for a gate is calmed (OREN_CALM). Usurper only; nobody else is held to it.
func _keep_oren_inside() -> void:
	if not _alive(oren) or oren.inside or Walls.outside(oren.ground_pos):
		return
	var g := oren.goal()
	if g == Vector2.INF or g == _oren_goal_ok:
		return
	if Walls.outside(g) or not _road_inside(oren.ground_pos, g):
		if oren.mind == Person.Mind.FLEE:
			# Making for a gate he would stand at it all night (a flight ends only past the walls): his fright is set down instead, and
			# the next one may set him running again.
			_oren_goal_ok = Vector2.INF
			oren.reassure(OREN_CALM)
			return
		var mid := _walkable(Places.rect(&"market_square").get_center())
		var to := _walkable(oren.ground_pos + (mid - oren.ground_pos).normalized() * OREN_TURN_IN)
		_oren_goal_ok = to
		oren.set_goal(to)
	else:
		_oren_goal_ok = g


func _step_oren_loss() -> void:
	if _alive(oren) and not oren.inside and not Walls.outside(oren.ground_pos):
		_talk_oren_at = oren.ground_pos
	if _lost.has(&"oren") or _lost.has(&"cells"):
		return
	if not _alive(oren) or is_leaving(oren) or (not oren.inside and Walls.outside(oren.ground_pos)):
		_lose(&"oren", "Oren is lost")


func _lose(id: StringName, label: String) -> void:
	_lost[id] = true
	timeline.add(timeline.elapsed(), String(id), label)


# --- the march ---

## The accusation stands: two wardens come for Oren.
func _begin_seize() -> void:
	if not _alive(oren) or _lost.has(&"oren"):
		return
	var picked: Array[Person] = []
	var roads := {}
	for p in _lay_near(oren.ground_pos, WARDEN_PICKS, _everyone()):
		if p.can_take_duty() and not p.held_by_god() and (crowd._grid == null or not crowd._grid.path(p.ground_pos, oren.ground_pos).is_empty()
				or p.ground_pos.distance_to(oren.ground_pos) < 3.0):
			picked.append(p)
			roads[p.get_instance_id()] = road_len(p.ground_pos, oren.ground_pos)
	# the two with the shortest road to him (the nearest as the crow flies may be shut off by a wall)
	picked.sort_custom(func(a: Person, b: Person) -> bool: return float(roads[a.get_instance_id()]) < float(roads[b.get_instance_id()]))
	picked = picked.slice(0, 2)
	if picked.is_empty():
		_reseize_in = RESEIZE_AFTER  # nobody near: try again
		return
	wardens.clear()
	_lost_wardens.clear()
	for p in picked:
		_watchman(p)
		wardens.append(p)
		p.go_duty(oren.ground_pos)
	_march = &"seize"
	rules.banner.emit(SEIZED_BANNER)


func _able(w: Variant) -> bool:
	if not _alive(w):
		return false
	var p := w as Person
	return not p.inside and p.mind == Person.Mind.DUTY and not p.burning() and not p.held_by_god()


func _active_wardens() -> Array[Person]:
	var out: Array[Person] = []
	for w: Variant in wardens:
		if _able(w):
			out.append(w as Person)
	return out


func _step_march() -> void:
	if _reseize_in >= 0.0:
		_reseize_in -= TICK
		if _reseize_in < 0.0 and ledger.accused() and _march == &"":
			_begin_seize()
		elif _reseize_in < 0.0:
			_reseize_in = -1.0
	if _march == &"":
		_settle_freed()
		return
	if not _alive(oren):
		return
	# a warden no longer able is lost for good (once): the act that took him is read from the log when Oren is free
	var kept: Array[Person] = []
	for w: Variant in wardens:
		if _able(w):
			kept.append(w as Person)
		else:
			_lost_wardens.append({"who": w, "t": _clock})
	if kept.size() != wardens.size():
		wardens = kept  # rebuilt, not erase()d: a freed warden would fail a typed array's validation and stay (final review M2)
	var active := _active_wardens()
	if active.is_empty():
		_freed_march()
		_settle_freed()
		return
	var lead := active[0]
	if _march == &"seize":
		var near := false
		for w in active:
			if w.anchor.distance_to(oren.ground_pos) > REPATH_REACH:
				w.go_duty(oren.ground_pos)
			near = near or w.ground_pos.distance_to(oren.ground_pos) <= SEIZE_REACH
		if near:
			_start_march(lead)
		return
	# marching: the leader to the cells, the rest and Oren trailing him
	if lead.mind == Person.Mind.DUTY and lead.anchor.distance_to(_cells_at) > ARRIVE:
		lead.go_duty(_cells_at)
	for w in active:
		if w != lead:
			_trail(w, lead.ground_pos, WARDEN_TRAIL)
	_trail(oren, lead.ground_pos, OREN_TRAIL)
	if lead.ground_pos.distance_to(_cells_at) <= CELLS_REACH and oren.ground_pos.distance_to(lead.ground_pos) <= CELLS_TAKE:
		_lose(&"cells", "Oren is taken to the cells")


## `p` keeps `reach` behind `lead_at`, on the bearing he stands at: the second warden at WARDEN_TRAIL and Oren at OREN_TRAIL from the leader, so
## Oren is 1.9 or more from the second warden whatever their bearings (a Silent Doom, 0.8 about its aim and 1.6 in the dark, on a warden never takes Oren).
func _trail(p: Person, lead_at: Vector2, reach: float) -> void:
	if p.inside or p.held_by_god() or not (p.mind == Person.Mind.DUTY or p.mind in RECALL_MINDS) or not p.can_take_duty():
		return
	var off := p.ground_pos - lead_at
	var goal := _walkable(lead_at + (off.normalized() if off.length() > 0.05 else Vector2.UP) * reach)
	if p.mind != Person.Mind.DUTY or p.anchor.distance_to(goal) > TRAIL_REPATH:
		p.go_duty(goal)


## The wardens have seized Oren: the road to the cells sets the pace, so the march takes about MARCH_SECONDS whatever the distance.
func _start_march(lead: Person) -> void:
	_march = &"march"
	var length := road_len(oren.ground_pos, _cells_at)
	var pace := clampf(length / (Person.PANIC_SPEED * MARCH_SECONDS), MARCH_PACE_MIN, 1.0)
	for p: Person in [oren] + wardens:
		if not _paces.has(p.get_instance_id()):
			_paces[p.get_instance_id()] = p.pace
		p.pace = pace
	oren.go_duty(lead.ground_pos)
	lead.go_duty(_cells_at)


## No warden is left able: Oren is free. The act that freed him is the cause of the last warden lost (read in _settle_freed()).
func _freed_march() -> void:
	_march = &""
	_restore_paces()
	for w: Variant in wardens:
		if _alive(w):
			crowd.off_duty(w as Person)
	wardens.clear()
	if _alive(oren):
		oren.go_duty(oren.ground_pos)
		_oren_to = _nearer_end()
	_freed_at = _clock


func _restore_paces() -> void:
	for id in _paces.keys():
		var p := instance_from_id(id) as Person
		if p != null:
			p.pace = float(_paces[id])
	_paces.clear()


## The freed Oren is judged once the log has named the cause of the last warden taken from him (R3: the act's own sign kind): the ledger clears
## him or, for a same_hand accusation freed by a kind that took a rival (or none), keeps the accusation, and two new wardens come.
func _settle_freed() -> void:
	if _freed_at < 0.0:
		return
	var kind := &""
	var last: Dictionary = _lost_wardens.back() if not _lost_wardens.is_empty() else {}
	if not last.is_empty() and is_instance_valid(last.who):
		kind = _cause_kind(last.who as Person)
	if kind == &"" and _clock - _freed_at < GRACE and not _lost_wardens.is_empty():
		return
	_freed_at = -1.0
	_lost_wardens.clear()
	if ledger.freed(kind):
		rules.banner.emit(FREED_BANNER)
	else:
		_reseize_in = RESEIZE_AFTER


func _nearer_end() -> int:
	return 0 if oren.ground_pos.distance_to(beat[0]) <= oren.ground_pos.distance_to(beat[1]) else 1


## Seconds until Oren reaches the cells at the pace he walks (mission seconds): the wardens' coming and the march's walk. INF while he is not
## marched. Only reads.
func march_left() -> float:
	if _march == &"" or not _alive(oren):
		return INF
	var lead: Person = null
	for w: Variant in wardens:
		if _able(w):
			lead = w as Person
			break
	if lead == null:
		return INF
	var rate := mission_delta(1.0)
	if _march == &"seize":
		return (walk_left(lead, oren.ground_pos) + MARCH_SECONDS) * rate
	var from_lead := walk_left(lead, _cells_at)
	var from_oren := walk_left(oren, _cells_at)
	return maxf(from_lead, from_oren) * rate


# --- the Watch House ---

## Brask out first: Vey and his people walk to the Watch House's door and go in; every DOOR_EVERY they come out for DOOR_SHOW and go in again.
func _step_house() -> void:
	if not _shut or ledger.out(&"vey"):
		return
	var all := _vey_people()
	if not _shown:
		for p in all:
			if p.inside:
				continue
			if p.can_take_duty() and not p.held_by_god():
				if p.ground_pos.distance_to(_cells_at) <= ENTER_REACH:
					if _house_stands():
						_take_inside(p, null, watch_house)  # held in the Watch House: its fall kills him (t2review A)
				elif p.mind != Person.Mind.DUTY or p.anchor.distance_to(_cells_at) > ARRIVE:
					p.go_duty(_cells_at)
		if _door_at == INF and _alive(vey) and vey.inside:
			_door_at = _clock + DOOR_EVERY - DOOR_SHOW
		if _door_at != INF and _clock >= _door_at:
			_show()
	elif _clock >= _hide_at:
		_hide()


func _show() -> void:
	_shown = true
	_hide_at = _clock + DOOR_SHOW
	var i := 0
	for p in _vey_people():
		var spot := _vey_place(p, _cells_at, i)
		if p.inside:
			_bring_out(p, spot)
			_keep_from_flight(p, true)
			p.go_duty(spot)
		if p != vey and not _sworn_spot.has(p.get_instance_id()):
			i += 1


## Where `p` of Vey's people stands about `stand`: Vey on it, a sworn man (or one who joined the men) at his gap angle, his `i`th man on the ring.
func _vey_place(p: Person, stand: Vector2, i: int) -> Vector2:
	if p == vey:
		return stand
	var id := p.get_instance_id()
	if _sworn_spot.has(id) and _sworn_spot[id] is int:
		return _vey_sworn_at(stand, int(_sworn_spot[id]))
	return _ring_spot(stand, MEN_OFF, i, VEY_MEN, PI * 0.5)


func _hide() -> void:
	_shown = false
	_door_at = _clock + DOOR_EVERY - DOOR_SHOW
	_hide_at = INF
	if not _house_stands():
		_door_at = INF  # the Watch House is down: they stay at its door, out of doors, and no showing is due (t2review A fix round 1)
		return
	for p in _vey_people():
		if not p.inside and p.can_take_duty() and not p.held_by_god():
			p.ground_pos = _cells_at
			_take_inside(p, null, watch_house)


## The Watch House stands: Vey's people can be shut in it (t2review A fix round 1). A read.
func _house_stands() -> bool:
	return is_instance_valid(watch_house) and not watch_house.destroyed


## Vey, his men and his sworn men still standing.
func _vey_people() -> Array[Person]:
	var out: Array[Person] = []
	if _alive(vey):
		out.append(vey)
	for v: Variant in men.get(&"vey", []) + sworn.get(&"vey", []):
		if _alive(v):
			out.append(v as Person)
	return out


## Seconds until Vey next shows at the door (0 while he does), INF when he is not shut in. A read.
func door_left() -> float:
	if not _shut or not _alive(vey) or ledger.out(&"vey"):
		return INF
	if _shown:
		return 0.0
	return maxf(_door_at - _clock, 0.0) * mission_delta(1.0) if _door_at != INF else INF


## Vey is shut in the Watch House (he has not shown yet, or is out of doors at its door). A read.
func vey_shut() -> bool:
	return _shut


# --- the walkers ---

## Every one the director holds: the rivals, their men and sworn men, Oren and his wardens.
func _everyone() -> Array:
	var out: Array = [oren, vey, brask]
	out.append_array(men.get(&"vey", []))
	out.append_array(men.get(&"brask", []))
	out.append_array(sworn.get(&"vey", []))
	out.append_array(sworn.get(&"brask", []))
	out.append_array(wardens)
	for l in _lost_wardens:
		out.append(l.who)
	out.append_array(councillors)
	out.append_array(strangers)
	for a: Dictionary in arrests:
		out.append_array(a.wardens)
	return out


## Oren walks his beat; Vey and his men walk theirs; Brask's drill stands and his patrol walks the yard.
func _step_walkers() -> void:
	if _march == &"" and _alive(oren) and not oren.inside:
		if _called and not _seated:
			_walk_oren()
		else:
			if oren.ground_pos.distance_to(beat[_oren_to]) <= ARRIVE:
				_oren_to = 1 - _oren_to
			_back_to(oren, beat[_oren_to])
	elif _march != &"":
		_route_for = ""  # the council walk is made afresh from wherever the march leaves him
	_walk_council()
	if not _shut and _alive(vey) and not vey.inside:
		_step_vey_beat()
	_step_yard()


func _step_vey_beat() -> void:
	var to: Vector2 = VEY_BEAT[_vey_to]
	if vey.ground_pos.distance_to(to) <= ARRIVE:
		_vey_dwell += TICK
		if _vey_dwell >= VEY_DWELL:
			_vey_dwell = 0.0
			_vey_to = 1 - _vey_to
			to = VEY_BEAT[_vey_to]
	_back_to(vey, to)
	var i := 0
	for v: Variant in men[&"vey"]:
		if _alive(v):
			_back_to(v as Person, _vey_place(v as Person, to, i))
		if not (is_instance_valid(v) and _sworn_spot.has((v as Person).get_instance_id())):
			i += 1
	for v: Variant in sworn[&"vey"]:
		if _alive(v):
			_back_to(v as Person, _vey_place(v as Person, to, 0))


func _step_yard() -> void:
	if _alive(brask):
		_back_to(brask, _yard.get_center())
	var c := _yard.get_center()
	var i := 0
	for v: Variant in men[&"brask"]:
		if not _alive(v):
			i += 1
			continue
		var p := v as Person
		var id := p.get_instance_id()
		if _patrollers.has(i):
			var k: int = _loop_at.get(id, i % LOOP.size())
			if p.ground_pos.distance_to(c + (LOOP[k] as Vector2)) <= ARRIVE:
				k = (k + 1) % LOOP.size()
				_loop_at[id] = k
			_back_to(p, _walkable(c + (LOOP[k] as Vector2)))
		else:
			_back_to(p, _stand_of.get(id, c))
		i += 1
	for v: Variant in sworn[&"brask"]:
		if _alive(v):
			_back_to(v as Person, _stand_of.get((v as Person).get_instance_id(), c))


## `p` back on his feet -- not in the god's hand, not asleep or burning -- walks back on duty to `at` (a lured man is left to the light).
func _back_to(p: Person, at: Vector2) -> void:
	if p.inside or p.held_by_god() or not p.can_take_duty() or at == Vector2.INF:
		return
	if p.mind in RECALL_MINDS or (p.mind == Person.Mind.DUTY and p.anchor.distance_to(at) > 0.3):
		p.go_duty(at)


## How many of Brask's men walk the yard's patrol now (it doubles when Vey falls first). A read.
func patrol_count() -> int:
	return _patrollers.size()


func teardown() -> void:
	_restore_paces()
	for a: Dictionary in arrests:
		_end_arrest(a)
	for id in _cpaces.keys():
		var q := instance_from_id(id) as Person
		if q != null:
			q.pace = float(_cpaces[id])
	_cpaces.clear()
	if witness_log != null:
		if witness_log.event_logged.is_connected(_on_event):
			witness_log.event_logged.disconnect(_on_event)
		if witness_log.building_event_logged.is_connected(_on_event):
			witness_log.building_event_logged.disconnect(_on_event)
		witness_log.teardown()


# --- Mission Talk (read only; MissionTalk adds its own moments) ---

func talk_rows() -> Array:
	return UsurperScenes.ROWS


## Who is who and which of TALK_MOMENTS are true now.
func talk_cast(cast: TalkCast) -> void:
	if ledger == null:
		return
	_talk_rivals(cast)
	_talk_oren(cast)
	_talk_council(cast)
	_talk_wardens(cast)
	_talk_house(cast)
	# A lost night's witness: where Oren was last; for the council, the Watch House.
	var at := _cells_at if _lost.has(&"council") else _talk_oren_at
	if at != Vector2.INF:
		cast.near[&"witness"] = at


## Rival `r` himself (the first holder), in command and there.
func _talk_himself(r: StringName) -> bool:
	return not replaced(r) and not ledger.out(r) and not _pending.has(r) and _talk_there(person_of(r))


## The captain, the sergeant, their men, who is out of command and who holds a place that is not his.
func _talk_rivals(cast: TalkCast) -> void:
	if _talk_himself(&"vey"):
		cast.put(&"vey", vey)
		if not _shut:
			cast.now[&"street"] = true
	if _talk_himself(&"brask"):
		cast.put(&"brask", brask)
		cast.now[&"yard"] = true
	_talk_put(cast, &"veyman", men.get(&"vey", []))
	_talk_put(cast, &"sworn", sworn.get(&"vey", []))
	_talk_put(cast, &"braskman", men.get(&"brask", []))
	var out := 0
	for r: StringName in UsurperLedger.RIVALS:
		if ledger.out(r):
			out += 1
			cast.now[&"vey_out" if r == &"vey" else &"brask_out"] = true
		elif replaced(r) and not _pending.has(r) and _alive(person_of(r)):
			cast.now[&"replaced"] = true
			if _talk_there(person_of(r)):
				cast.put(&"standin", person_of(r))
		if _talk_there(person_of(r)) and r == &"vey":
			cast.places.append(vey.ground_pos)
	if out == 1:
		cast.now[&"one_out"] = true
	elif out == 2:
		cast.now[&"both_out"] = true
	cast.places.append(_yard.get_center())


## Oren, on his wall or accused.
func _talk_oren(cast: TalkCast) -> void:
	if ledger.accused() and _alive(oren):
		cast.now[&"accused"] = true
	if not _talk_there(oren):
		return
	cast.put(&"oren", oren)
	if not ledger.accused() and not _called and _talk_on_wall():
		cast.now[&"wall"] = true


func _talk_on_wall() -> bool:
	return oren.ground_pos.distance_to(Geometry2D.get_closest_point_to_segment(oren.ground_pos, beat[0], beat[1])) <= TALK_WALL


## The councillors (a taken one is marched or in the cells), the strangers, and the council.
func _talk_council(cast: TalkCast) -> void:
	for p in councillors:
		if not _alive(p):
			continue  # (a body may be freed: no id is read off it)
		var id := p.get_instance_id()
		if _jailed.has(id):
			if p.inside and _house_stands():
				cast.now[&"jailed"] = true
				cast.voices[&"prisoner"] = _cells_at
			continue
		if not _talk_there(p) or _arrest_of(p).get("state", &"") == &"march":
			continue
		if _ckind.get(id, &"") == &"outspoken":
			cast.put(&"outspoken", p)
			cast.now[&"outspoken"] = true
		if _for.has(id):
			cast.put(&"friend", p)
		else:
			cast.put(&"councillor", p)
			if not _seated:
				cast.now[&"market"] = true
	_talk_put(cast, &"stranger", strangers)
	for p in councillors:
		if _alive(p) and _ckind.get(p.get_instance_id(), &"") == &"undecided" and (cast.people.get(&"councillor", []) as Array).has(p):
			for q in strangers:
				if _alive(q) and q.ground_pos.distance_to(p.ground_pos) <= TALK_PAIR:
					cast.put(&"undecided", p)
					cast.put(&"asker", q)
	var friends := supporters().size()
	if friends >= 1:
		cast.now[&"friend"] = true
	if friends >= SUPPORT_NEED:
		cast.now[&"three_friends"] = true
	if _called and not _seated and not _over():
		cast.now[&"council"] = true
		if _at_council() and _talk_there(oren):
			cast.now[&"gathered"] = true


## The wardens who come for Oren or march him, and those who march a councillor off. When both are going on, the one nearest the eye is told:
## its wardens are the only ones, so its words are never another's. A night lost at the cells is told by Oren's.
func _talk_wardens(cast: TalkCast) -> void:
	var events: Array[Dictionary] = []  # {"at", "wardens", "who"}; `who` null is Oren's
	var mine := _talk_able(wardens)
	if _march != &"" and not mine.is_empty() and _talk_there(oren):
		events.append({"at": oren.ground_pos, "wardens": mine, "who": null})
	for a: Dictionary in arrests:
		if _lost.has(&"cells") or a.state != &"march" or not _talk_there(a.who):
			continue
		var theirs := _talk_able(a.wardens)
		if not theirs.is_empty():
			events.append({"at": (a.who as Person).ground_pos, "wardens": theirs, "who": a.who})
	if events.is_empty():
		return
	var best := events[0]
	for e in events:
		if cast.eye != Vector2.INF and (e.at as Vector2).distance_squared_to(cast.eye) < (best.at as Vector2).distance_squared_to(cast.eye):
			best = e
	_talk_put(cast, &"warden", best.wardens)
	if best.who != null:
		cast.put(&"arrested", best.who)
		cast.now[&"arrest"] = true
	elif _march == &"march":
		cast.now[&"march"] = true
	elif _talk_on_wall():
		cast.now[&"wardens"] = true


## Those of `list` who can take a man to the cells and are there.
func _talk_able(list: Array) -> Array:
	var out: Array = []
	for w: Variant in list:
		if _able(w) and _talk_there(w):
			out.append(w)
	return out


## Vey himself shut in the Watch House: gone in once (he shows at its door now and then); a voice behind it, and people who say he hides,
## only while he is inside.
func _talk_house(cast: TalkCast) -> void:
	if not _shut or replaced(&"vey") or ledger.out(&"vey") or not _alive(vey) or not _house_stands() or not (vey.inside or _shown):
		return
	cast.now[&"shut"] = true
	if not vey.inside:
		return
	cast.voices[&"veyinside"] = _cells_at
	# Who says of him that he hides: people at the Watch House's door, on the market or at the Temple, whichever the player is near.
	var temple := Places.rect(&"temple")
	var spots: Array[Vector2] = [_cells_at, _walkable(Places.rect(&"market_square").get_center()),
		_walkable(Vector2(temple.get_center().x, temple.end.y + 0.5))]
	var best := spots[0]
	for spot in spots:
		if cast.eye != Vector2.INF and spot.distance_squared_to(cast.eye) < best.distance_squared_to(cast.eye):
			best = spot
	cast.near[&"bystander"] = best


# --- the council (Tier 2 review, spec 3.2-3.3) ---

## The six councillors (COUNCIL_PLANS' draw): two undecided at their market spots, each with a stranger STRANGER_OFF from him; Vey's guest
## GUEST_OFF out from his stand, Brask's at the yard's east edge; two outspoken at their homes' doors, arrested at ARREST_AT in the plan's order.
func _seat_council(plan: Dictionary, taken: Array) -> void:
	for i: int in plan.market:
		var row: Array = MARKET_SPOTS[i]
		var at: Vector2 = row[0]
		_seat_councillor(at, &"undecided", taken)
		var q := _seat_one(at + (row[1] as Vector2) * STRANGER_OFF, taken)
		if q != null:
			strangers.append(q)
	var g := _seat_councillor(VEY_BEAT[0] + Vector2.from_angle(VEY_GUEST) * GUEST_OFF, &"guest", taken)
	if g != null:
		_guest_of[g.get_instance_id()] = &"vey"
	g = _seat_councillor(_yard.get_center() + BRASK_GUEST, &"guest", taken)
	if g != null:
		_guest_of[g.get_instance_id()] = &"brask"
	var homes: Array = plan.homes
	var outspoken: Array[Person] = []
	for i in homes.size():
		var o := _seat_councillor(HOMES[int(homes[i])], &"outspoken", taken)
		if o != null:
			outspoken.append(o)
	var first: int = plan.first
	for k in ARREST_AT.size():
		var who: Variant = outspoken[(first + k) % outspoken.size()] if not outspoken.is_empty() else null
		arrests.append({"who": who, "at": float(ARREST_AT[k]), "state": &"wait", "wardens": [] as Array[Person], "paces": {}})


## The lay citizen nearest `at`, none of `taken`, set down there on duty (his own pace kept); null for none.
func _seat_one(at: Vector2, taken: Array) -> Person:
	var near := _lay_near(at, 1, taken)
	if near.is_empty():
		return null
	var p := near[0]
	taken.append(p)
	var spot := _walkable(at)
	p.go_duty(spot)
	_set_down(p, spot)
	_cspot[p.get_instance_id()] = spot
	return p


func _seat_councillor(at: Vector2, kind: StringName, taken: Array) -> Person:
	var p := _seat_one(at, taken)
	if p != null:
		councillors.append(p)
		p.madness_proof = true  # the council resists Madness (Ruling V7.23)
		_ckind[p.get_instance_id()] = kind
	return p


## A councillor's own place now: Vey's guest GUEST_OFF out from Vey's stand (the Watch House's door while Vey keeps to it), the rest where they
## were seated. A read.
func _place_of(p: Person) -> Vector2:
	var id := p.get_instance_id()
	if _guest_of.get(id, &"") == &"vey" and not ledger.out(&"vey"):
		var stand: Vector2 = _cells_at if _shut else VEY_BEAT[_vey_to]
		return _walkable(stand + Vector2.from_angle(VEY_GUEST) * GUEST_OFF)
	return _cspot.get(id, p.ground_pos)


## Each look: the councillors' frights (kept FRIGHT_KEEP s), the signs they saw (a WONDER seen by an undecided, or a guest whose rival is out, who
## was not frightened when it came: FOR OREN), a guest frightened within GUEST_TURN of his rival's party (his rival in command) turning FOR OREN
## when his fear ends, and too few free councillors losing the night.
func _step_councillors() -> void:
	var ids := {}
	for p in councillors:
		if _alive(p) and p.mind in FEAR_MINDS:
			ids[p.get_instance_id()] = true
	_fright_log.append({"t": witness_log._time, "ids": ids})
	while _fright_log.size() > 1 and witness_log._time - float(_fright_log[0].t) > FRIGHT_KEEP:
		_fright_log.pop_front()
	var q := _cq
	_cq = []
	for e in q:
		if SignTests.test_of(e, rules) != &"wonder":
			continue
		var at: Vector2 = e.get("at", Vector2.INF)
		var seen: Array = e.get("witnesses", [])
		for p in councillors:
			if _alive(p) and _wins_by_wonder(p) and (seen.has(p) or _sees_sign(p, at)) \
					and not _frightened_at(p, float(e.get("time", witness_log._time))):
				_win(p)
	for p in councillors:
		if not _alive(p):
			continue  # (a body may be freed: no id is read off it)
		var id := p.get_instance_id()
		if _for.has(id) or _jailed.has(id) or _ckind.get(id) != &"guest":
			continue
		var r: StringName = _guest_of.get(id, &"")
		if p.mind in FEAR_MINDS:
			if not ledger.out(r) and _near_party(r, p.ground_pos):
				_scared[id] = true
		elif _scared.has(id):
			_win(p)
	if not _seated and not _over() and free_councillors() < SUPPORT_NEED:
		rules.banner.emit(TOO_FEW_COUNCIL)
		_lose(&"council", "Too few councillors")


## `p` sees a sign at `at`: the quiet sign's sight (spec 3.3: the night's 2.25), as a sworn man sees -- a death's own witness reach (2.0 x the
## sight, 0.9 at night) would leave the stranger's death unseen by the undecided 2.0 from him (Ruling V7.6). A read.
func _sees_sign(p: Person, at: Vector2) -> bool:
	if at == Vector2.INF or not crowd.can_witness(p):
		return false
	return p.ground_pos.distance_to(at) <= crowd.sight(p, at, Suspicion.QUIET_SIGN_SIGHT * crowd.sight_scale_at(p.ground_pos, at))


## `p` is won by a wonder: an undecided, or a guest whose rival is out of command; free and not yet won. A read.
func _wins_by_wonder(p: Person) -> bool:
	var id := p.get_instance_id()
	if _for.has(id) or _jailed.has(id):
		return false
	var kind: StringName = _ckind.get(id, &"")
	return kind == &"undecided" or (kind == &"guest" and ledger.out(_guest_of.get(id, &"")))


## `p` would be won by a wonder now (_wins_by_wonder()). A read (the gate policy's).
func wins_by_wonder(p: Person) -> bool:
	return _alive(p) and _wins_by_wonder(p)


## `p` would see a quiet sign at `at` now (_sees_sign()). A read (the gate policy's).
func sees_sign(p: Person, at: Vector2) -> bool:
	return _alive(p) and _sees_sign(p, at)


## Whether councillor `p` was frightened (PANIC, FLEE) at the last look at or before `t` -- before the sign came (a loud wonder frightens him
## as it lands; he saw it all the same). A read.
func _frightened_at(p: Person, t: float) -> bool:
	for i in range(_fright_log.size() - 1, -1, -1):
		var rec: Dictionary = _fright_log[i]
		if float(rec.t) <= t + 0.01:
			return (rec.ids as Dictionary).has(p.get_instance_id())
	return false


func _win(p: Person) -> void:
	_for[p.get_instance_id()] = true
	_scared.erase(p.get_instance_id())
	rules.banner.emit(FOR_BANNER)


## `at` lies within GUEST_TURN of rival `r`'s holder, his men or his sworn men. A read.
func _near_party(r: StringName, at: Vector2) -> bool:
	var all: Array = [person_of(r)] + (men.get(r, []) as Array) + (sworn.get(r, []) as Array)
	for v: Variant in all:
		if _alive(v) and not (v as Person).inside and (v as Person).ground_pos.distance_to(at) <= GUEST_TURN:
			return true
	return false


## The night is lost already (Oren dead, at the cells, or the council). A read.
func _over() -> bool:
	return _lost.has(&"oren") or _lost.has(&"cells") or _lost.has(&"council")


## The councillors and strangers keep to their places (one frightened walks back when his fright ends); once the council is called the
## supporters walk to stand round Oren's goal, paced to arrive within COUNCIL_WALK. The jailed and the arrested are left to it.
func _walk_council() -> void:
	var goal := _council_goal()
	var n := 0
	for p in councillors:
		n += 1
		if not _alive(p):
			continue  # (a body may be freed: no id is read off it)
		var id := p.get_instance_id()
		if p.inside or _jailed.has(id) or not _arrest_of(p).is_empty():
			continue
		if _called and not _seated and _for.has(id):
			var spot := _ring_spot(goal, COUNCIL_RING, n - 1, COUNCILLORS, PI * 0.5)
			if _cgoal.get(id, Vector2.INF) != spot:
				_cgoal[id] = spot
				_pace_to(p, spot)
			_back_to(p, spot)
		else:
			_back_to(p, _place_of(p))
	for p in strangers:
		if _alive(p):
			_back_to(p, _cspot.get(p.get_instance_id(), p.ground_pos))


## `p` paced to walk to `to` within COUNCIL_WALK (no faster than a run, no slower than a march); his own pace is put back at teardown.
func _pace_to(p: Person, to: Vector2) -> void:
	var id := p.get_instance_id()
	if not _cpaces.has(id):
		_cpaces[id] = p.pace
	p.pace = clampf(road_len(p.ground_pos, to) / (Person.PANIC_SPEED * COUNCIL_WALK), MARCH_PACE_MIN, 1.0)


# --- the arrests ---

## Each arrest in turn: at its time two new watchmen (the lay citizens nearest him) seize the outspoken councillor and march him to the cells
## in about ARREST_SECONDS (Oren's march's ways). No warden left able with him alive: he is FOR OREN. Reaching the cells: jailed, held in the
## Watch House, out of the vote.
func _step_arrests() -> void:
	if _over() or _seated:
		return
	for a: Dictionary in arrests:
		match a.state:
			&"wait":
				if _night >= float(a.at):
					_begin_arrest(a)
			&"seize", &"march":
				_step_arrest(a)


func _begin_arrest(a: Dictionary) -> void:
	var who: Variant = a.who
	if not _alive(who) or (who as Person).inside or _jailed.has((who as Person).get_instance_id()) or _for.has((who as Person).get_instance_id()):
		a.state = &"done"
		return
	var p := who as Person
	var picked: Array[Person] = []
	var roads := {}
	for c in _lay_near(p.ground_pos, WARDEN_PICKS, _everyone()):
		if c.can_take_duty() and not c.held_by_god() and (crowd._grid == null or not crowd._grid.path(c.ground_pos, p.ground_pos).is_empty()
				or c.ground_pos.distance_to(p.ground_pos) < 3.0):
			picked.append(c)
			roads[c.get_instance_id()] = road_len(c.ground_pos, p.ground_pos)
	picked.sort_custom(func(x: Person, y: Person) -> bool: return float(roads[x.get_instance_id()]) < float(roads[y.get_instance_id()]))
	picked = picked.slice(0, 2)
	if picked.is_empty():
		a.at = _night + RESEIZE_AFTER  # nobody near: try again
		return
	var ws: Array[Person] = []
	for c in picked:
		_watchman(c)
		ws.append(c)
		c.go_duty(p.ground_pos)
	a.wardens = ws
	a.state = &"seize"
	rules.banner.emit(ARREST_BANNER)


func _step_arrest(a: Dictionary) -> void:
	var who: Variant = a.who
	if not _alive(who):
		_end_arrest(a)
		return
	var p := who as Person
	var ws: Array[Person] = []
	for w: Variant in a.wardens:
		if _able(w):
			ws.append(w as Person)
	if ws.is_empty():
		_end_arrest(a)
		_win(p)  # the march broken with him alive (spec 3.3)
		return
	var lead := ws[0]
	if a.state == &"seize":
		var near := false
		for w in ws:
			if w.anchor.distance_to(p.ground_pos) > REPATH_REACH:
				w.go_duty(p.ground_pos)
			near = near or w.ground_pos.distance_to(p.ground_pos) <= SEIZE_REACH
		if near:
			a.state = &"march"
			var pace := clampf(road_len(p.ground_pos, _cells_at) / (Person.PANIC_SPEED * ARREST_SECONDS), MARCH_PACE_MIN, 1.0)
			for q: Person in [p] + ws:
				if not (a.paces as Dictionary).has(q.get_instance_id()):
					a.paces[q.get_instance_id()] = q.pace
				q.pace = pace
			lead.go_duty(_cells_at)
		return
	if lead.mind == Person.Mind.DUTY and lead.anchor.distance_to(_cells_at) > ARRIVE:
		lead.go_duty(_cells_at)
	for w in ws:
		if w != lead:
			_trail(w, lead.ground_pos, WARDEN_TRAIL)
	_trail(p, lead.ground_pos, OREN_TRAIL)
	if lead.ground_pos.distance_to(_cells_at) <= CELLS_REACH and p.ground_pos.distance_to(lead.ground_pos) <= CELLS_TAKE:
		_end_arrest(a)
		_jailed[p.get_instance_id()] = true
		if _house_stands():
			p.ground_pos = _cells_at
			_take_inside(p, null, watch_house)  # held in the Watch House: its fall kills him (t2review A)
		rules.banner.emit(JAILED_BANNER)


## The arrest is over: every pace walked back, the wardens stand down.
func _end_arrest(a: Dictionary) -> void:
	if a.state != &"wait":
		a.state = &"done"
	for id in (a.paces as Dictionary).keys():
		var q := instance_from_id(id) as Person
		if q != null:
			q.pace = float(a.paces[id])
	(a.paces as Dictionary).clear()
	for w: Variant in a.wardens:
		if _alive(w):
			crowd.off_duty(w as Person)
	a.wardens = [] as Array[Person]


## Mission seconds until arrest `a` begins (`wait`) or reaches the cells (seizing, marching); INF when it is over or its man is gone. A read.
func arrest_left(a: Dictionary) -> float:
	if not _alive(a.who):
		return INF
	match a.state:
		&"wait":
			return maxf(float(a.at) - _night, 0.0)
		&"seize", &"march":
			var lead: Person = null
			for w: Variant in a.wardens:
				if _able(w):
					lead = w as Person
					break
			if lead == null:
				return INF
			var rate := mission_delta(1.0)
			var p := a.who as Person
			if a.state == &"seize":
				return (walk_left(lead, p.ground_pos) + road_len(p.ground_pos, _cells_at) / (Person.PANIC_SPEED * maxf(p.pace, 0.01))) * rate
			return maxf(walk_left(lead, _cells_at), walk_left(p, _cells_at)) * rate
	return INF


## The arrest under way of `p` (seized or marched); {} for none. A read.
func _arrest_of(p: Person) -> Dictionary:
	for a: Dictionary in arrests:
		if a.who == p and (a.state == &"seize" or a.state == &"march"):
			return a
	return {}


# --- the vote ---

## The council: called at CALL_AT, or at once when both rivals are out with Oren free and SUPPORT_NEED supporters (the early call). The vote is
## held VOTE_HOLD after Oren reaches the door (one early vote: a failed one waits) and judged once at VOTE_AT, where a failed vote loses.
func _step_council() -> void:
	if _seated or _over():
		return
	if not _called and (_night >= CALL_AT or (ledger.ready(_alive(oren)) and supporters().size() >= SUPPORT_NEED)):
		_called = true
		rules.banner.emit(CALL_BANNER)
	if not _called:
		return
	# The early vote is held VOTE_HOLD after the council first gathers (Oren at its place, three supporters about him; Ruling V7.9).
	if _vote_due < 0.0 and vote_passes():
		_vote_due = _night + VOTE_HOLD
	if _night >= VOTE_AT:
		rules.banner.emit(VOTE_BANNER)
		if vote_passes():
			_seat()
		else:
			rules.banner.emit(FAILED_BANNER)
			_lose(&"council", "The council names another")
		return
	if _vote_due >= 0.0 and not _early_tried and _night >= _vote_due:
		_early_tried = true
		rules.banner.emit(VOTE_BANNER)
		if vote_passes():
			_seat()


func _seat() -> void:
	_seated = true
	rules.banner.emit(NAMED_BANNER)
	for id in _cpaces.keys():
		var q := instance_from_id(id) as Person
		if q != null:
			q.pace = float(_cpaces[id])
	_cpaces.clear()


## Oren stands at the council's door, both rivals out, free (_at_council()). A read (the gate policy's).
func oren_at_council() -> bool:
	return _at_council()


## Where Oren and his supporters go for the council: the council's point once both rivals are out, else COUNCIL_WAIT. A read.
func _council_goal() -> Vector2:
	if ledger != null and ledger.out(&"vey") and ledger.out(&"brask"):
		return _council_at
	return _walkable(COUNCIL_WAIT)


## Oren's council walk: to the council's point once both rivals are out; else to COUNCIL_WAIT -- from the north wall by COUNCIL_HOLD and the
## crossing (CROSS_WAY) while Vey keeps his beat in command. Made afresh whenever that state changes; Oren walks it at a run.
func _walk_oren() -> void:
	var key := "%s|%s|%s" % [ledger.out(&"vey"), ledger.out(&"brask"), _shut]
	if key != _route_for:
		_route_for = key
		_route = _council_route()
		var id := oren.get_instance_id()
		if not _cpaces.has(id):
			_cpaces[id] = oren.pace
		oren.pace = 1.0
	while _route.size() > 1 and oren.ground_pos.distance_to(_route[0]) <= ARRIVE:
		if _route[0] == _walkable(COUNCIL_HOLD) and not _cross_clear():
			break
		_route.pop_front()
	_watch_crossing()
	# He never takes a road out of the town (a fire or a fall may close the streets, and the walk grid then goes round outside the walls,
	# which loses him): he waits where he is until a road inside opens.
	if _road_inside(oren.ground_pos, _route[0]):
		_oren_hold = Vector2.INF
		_back_to(oren, _route[0])
	else:
		if _oren_hold == Vector2.INF:
			_oren_hold = oren.ground_pos
		_back_to(oren, _oren_hold)


## Oren on the crossing (past COUNCIL_HOLD, the crossing still ahead) is watched every look (Ruling V7.5, fix rounds 1-2): a rival in command
## within OREN_APART + CROSS_MARGIN of him -- Vey included, unless his beat cannot reach Oren on the rest of the crossing (_vey_clear()) --
## turns him back to COUNCIL_HOLD or keeps him on, whichever road stays farther from that rival (for Vey on his beat, from the beat itself:
## he walks it); back at the hold he waits for _cross_clear().
func _watch_crossing() -> void:
	var hold := _walkable(COUNCIL_HOLD)
	if _route.size() < 2 or _route[0] == hold or not _walkable(CROSS_WAY[CROSS_WAY.size() - 1]) in _route:
		return
	var next := _cross_next()
	var near: Person = null
	for r: StringName in UsurperLedger.RIVALS:
		var v: Variant = person_of(r)
		if ledger.out(r) or not _alive(v) or (v as Person).inside:
			continue
		if r == &"vey" and _vey_clear(v as Person, oren.ground_pos, next):
			continue
		if (v as Person).ground_pos.distance_to(oren.ground_pos) < OREN_APART + CROSS_MARGIN:
			near = v as Person
	if near == null:
		return
	var on: Array[Vector2] = [oren.ground_pos]
	for k in range(next, CROSS_WAY.size()):
		on.append(_walkable(CROSS_WAY[k]))
	var back: Array[Vector2] = [oren.ground_pos]
	for k in range(next - 1, -1, -1):
		back.append(_walkable(CROSS_WAY[k]))
	if _reach_gap(near, back) > _reach_gap(near, on):
		var route: Array[Vector2] = [hold]
		for g: Vector2 in CROSS_WAY.slice(1):
			route.append(_walkable(g))
		route.append(_route[_route.size() - 1])
		_route = route


## The index in CROSS_WAY of the point Oren walks to next on the crossing (1 when he is not on it).
func _cross_next() -> int:
	for k in range(1, CROSS_WAY.size()):
		if _route[0] == _walkable(CROSS_WAY[k]):
			return k
	return 1


## The least distance from road `pts` (a polyline) to where `h` stands -- and, for Vey keeping his beat on duty, to the whole beat (he walks it).
func _reach_gap(h: Person, pts: Array[Vector2]) -> float:
	var on_beat := h == vey and not _shut and h.mind == Person.Mind.DUTY \
		and h.ground_pos.distance_to(Geometry2D.get_closest_point_to_segment(h.ground_pos, VEY_BEAT[0], VEY_BEAT[1])) <= ARRIVE + 0.5
	var least := INF
	for k in range(pts.size() - 1):
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[k + 1]
		least = minf(least, h.ground_pos.distance_to(Geometry2D.get_closest_point_to_segment(h.ground_pos, a, b)))
		if on_beat:
			least = minf(least, _seg_gap(a, b, VEY_BEAT[0], VEY_BEAT[1]))
	return least


## The least distance between segments a-b and c-d.
static func _seg_gap(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> float:
	if Geometry2D.segment_intersects_segment(a, b, c, d) != null:
		return 0.0
	return minf(minf(a.distance_to(Geometry2D.get_closest_point_to_segment(a, c, d)), b.distance_to(Geometry2D.get_closest_point_to_segment(b, c, d))),
		minf(c.distance_to(Geometry2D.get_closest_point_to_segment(c, a, b)), d.distance_to(Geometry2D.get_closest_point_to_segment(d, a, b))))


## Vey `h`, on duty at the south end of his beat, cannot come within OREN_APART of Oren on the rest of the crossing from `at`
## (next CROSS_WAY point `next`) -- CROSS_TIMING past it: Oren walked on at CROSS_PACE of a run, Vey setting off north from where he stands
## when his dwell ends, at CROSS_HASTE of a run.
## What the crossing is timed by (Ruling V7.5): _cross_clear() asks it from COUNCIL_HOLD, the watch from where Oren is. A read.
func _vey_clear(h: Person, at: Vector2, next: int) -> bool:
	if not _vey_at_south(h):
		return false
	var wait := maxf(VEY_DWELL - _vey_dwell, 0.0)
	var mine := Person.PANIC_SPEED * CROSS_PACE
	var his := Person.PANIC_SPEED * maxf(h.pace, 1.0) * CROSS_HASTE
	var t := 0.0
	var p := at
	for k in range(next, CROSS_WAY.size()):
		var g := _walkable(CROSS_WAY[k])
		var steps := maxi(ceili(p.distance_to(g) / 0.25), 1)
		for n in steps + 1:
			var q := p.lerp(g, float(n) / float(steps))
			var tq := t + p.distance_to(q) / mine
			var went := maxf(tq - wait, 0.0) * his
			var v := h.ground_pos.move_toward(VEY_BEAT[0], went)
			if q.distance_to(v) < OREN_APART + CROSS_TIMING:
				return false
		t += p.distance_to(g) / mine
		p = g
	return true


## The walk grid's road from `a` to `b` stays inside the walls (or there is no grid). A read.
func _road_inside(a: Vector2, b: Vector2) -> bool:
	if crowd == null or crowd._grid == null:
		return true
	for pt in crowd._grid.path(a, b):
		if Walls.outside(pt):
			return false
	return true


func _council_route() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var goal := _council_goal()
	if goal == _council_at or ledger.out(&"vey") or _shut or not _on_wall(oren.ground_pos):
		out.append(goal)
		return out
	for g: Vector2 in CROSS_WAY:
		out.append(_walkable(g))
	out.append(goal)
	return out


## `g` lies on the north wall or the street down from it, north of the crossing (where every OREN_BEATS beat is). A read.
static func _on_wall(g: Vector2) -> bool:
	return g.y <= -12.5 or (g.y <= -6.0 and g.x >= 8.5 and g.x <= 10.5)


## Oren may cross now: every rival in command is out of doors CROSS_SPARE past OREN_APART from the crossing, or shut in -- or is Vey at the south
## end of his beat with dwell enough left that he cannot reach Oren on the crossing (_vey_clear() from COUNCIL_HOLD). A read.
func _cross_clear() -> bool:
	for r: StringName in UsurperLedger.RIVALS:
		if ledger.out(r):
			continue
		var v: Variant = person_of(r)
		if not _alive(v) or (v as Person).inside:
			continue
		var h := v as Person
		if r == &"vey" and _vey_clear(h, _walkable(COUNCIL_HOLD), 1):
			continue
		for i in range(CROSS_WAY.size() - 1):
			var a: Vector2 = CROSS_WAY[i]
			var b: Vector2 = CROSS_WAY[i + 1]
			if h.ground_pos.distance_to(Geometry2D.get_closest_point_to_segment(h.ground_pos, a, b)) < OREN_APART + CROSS_SPARE:
				return false
	return true


## Vey `h` stands on duty at the south end of his beat (not shut in). A read.
func _vey_at_south(h: Person) -> bool:
	return not _shut and h.mind == Person.Mind.DUTY and _vey_to == 1 and h.ground_pos.distance_to(VEY_BEAT[1]) <= ARRIVE


## Oren stands at the council's point, free (not marched), out of doors, both rivals out. A read.
func _at_council() -> bool:
	return _alive(oren) and not oren.inside and _march == &"" and ledger.out(&"vey") and ledger.out(&"brask") \
		and oren.ground_pos.distance_to(_council_at) <= COUNCIL_R


## The vote would pass now: both rivals out with Oren free (not accused, not marched) at the door and SUPPORT_NEED supporters within COUNCIL_NEAR
## of him. A read.
func vote_passes() -> bool:
	if ledger == null or not ledger.ready(_alive(oren)) or not _at_council():
		return false
	var n := 0
	for p in supporters():
		if not p.inside and p.ground_pos.distance_to(oren.ground_pos) <= COUNCIL_NEAR:
			n += 1
	return n >= SUPPORT_NEED


## Whether a cast of `key` at `at` reaches the ground `pos` (the why-not's own test). A read (the gate policy's).
func reaches(key: String, at: Vector2, pos: Vector2) -> bool:
	return _cast_reaches(key, at, pos)


## Whether a cast of `key` at `at` kills whoever stands at `pos` (the why-not's own test). A read (the gate policy's).
func kills(key: String, at: Vector2, pos: Vector2) -> bool:
	return _may_kill(key, at, pos)


## The councillors FOR OREN, alive and free. A read.
func supporters() -> Array[Person]:
	var out: Array[Person] = []
	for p in councillors:
		if _alive(p) and _for.has(p.get_instance_id()) and not _jailed.has(p.get_instance_id()):
			out.append(p)
	return out


## The councillors alive and not jailed. A read.
func free_councillors() -> int:
	var n := 0
	for p in councillors:
		if _alive(p) and not _jailed.has(p.get_instance_id()):
			n += 1
	return n


## `p`'s kind of councillor (&"undecided", &"guest", &"outspoken"), &"" for none. A read.
func kind_of_councillor(p: Person) -> StringName:
	return _ckind.get(p.get_instance_id(), &"") if is_instance_valid(p) else &""


func jailed(p: Person) -> bool:
	return is_instance_valid(p) and _jailed.has(p.get_instance_id())


func council_called() -> bool:
	return _called


## Mission seconds gone this night (the vote's clock). A read.
func night_seconds() -> float:
	return _night


## Mission seconds until the vote: the early vote's when one is due, else VOTE_AT; INF once Oren is seated or the night is lost. A read.
func vote_left() -> float:
	if _seated or _over():
		return INF
	var due := VOTE_AT
	if _vote_due >= 0.0 and not _early_tried:
		due = minf(_vote_due, VOTE_AT)
	return maxf(due - _night, 0.0)


func seated() -> bool:
	return _seated

# --- reads (they change nothing) ---

## The rivals out of command with Oren free, and the vote (the objective's count; both out while he is accused counts one, so the win waits for
## his freeing; the third star is the council's vote: below the total until it passes, spec 3.2).
func stars_stopped() -> int:
	if ledger == null:
		return 0
	var n := 0
	for r: StringName in UsurperLedger.RIVALS:
		if ledger.out(r):
			n += 1
	if n == 2 and not ledger.ready(_alive(oren)):
		return 1
	if ledger.won(_alive(oren), _seated):
		n += 1
	return n


## Who holds rival `r`'s command now: the rival, or the sworn man who took his place (a Variant: a body may be freed). A read.
func holder_of(rival: StringName) -> Variant:
	return person_of(rival)


## A sworn man has taken rival `r`'s place. A read.
func replaced(rival: StringName) -> bool:
	return _replaced.has(rival)


func stars_total() -> int:
	return 3


func keeps_alive(p: Person) -> bool:
	return p == oren


func quarry(p: Person) -> bool:
	return p == vey or p == brask


func busy(p: Person) -> bool:
	return _everyone().has(p)


## The loss warning (every instant loss is a countdown): Oren on his way to the cells.
func threats() -> Array[Dictionary]:
	var out := super()
	var left := march_left()
	if left < INF and not _lost.has(&"cells"):
		out.append(NightThreat.make(&"cells", "OREN IS TAKEN TO THE CELLS", "FREE HIM", left, oren.ground_pos))
	if ledger == null or _seated or _over():
		return out
	# The loss counts to VOTE_AT alone: an early vote that fails loses nothing (it waits), so it is never the loss's time (fix round 1).
	if not vote_passes():
		out.append(NightThreat.make(&"council", FAILED_BANNER, "WIN THE COUNCIL", maxf(VOTE_AT - _night, 0.0), _council_at))
	if free_councillors() <= SUPPORT_NEED:
		for a: Dictionary in arrests:
			var due := arrest_left(a)
			if due < INF and (a.state == &"seize" or a.state == &"march"):
				out.append(NightThreat.make(&"arrest", "TOO FEW COUNCILLORS", "FREE HIM", due, (a.who as Person).ground_pos))
	return out


## The strip: the march's countdown, and Vey's next showing.
func strip_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var left := march_left()
	if left < INF:
		out.append({"in": left, "label": "Oren reaches the cells"})
	var door := door_left()
	if door < INF and door > 0.0 and _alive(vey):
		out.append({"in": door, "label": "Vey shows at the Watch House door"})
	if ledger == null or _seated or _over():
		return out
	for a: Dictionary in arrests:
		var due := arrest_left(a)
		if due == INF:
			continue
		out.append({"in": due, "label": "A councillor is seized" if a.state == &"wait" else "A councillor reaches the cells"})
	var vote := vote_left()
	if vote < INF:
		out.append({"in": vote, "label": "The council votes"})
	out.append({"in": INF, "clock": LanternWatch.NO_CLOCK, "label": "Councillors %d free - %d needed" % [free_councillors(), SUPPORT_NEED]})
	return out


## The map's marks: Oren gold and pointed at (DO NOT KILL; counting down while he is marched), each rival still in command red and pointed at,
## each warden red, the cells (orange) while he is marched, and the Watch House's door while Vey is shut in.
func tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if ledger == null:
		return out
	var left := march_left()
	if _alive(oren):
		var label := "OREN - DO NOT KILL"
		if left < INF:
			label = "OREN - THE CELLS IN %s - DO NOT KILL" % UiTheme.clock(left)
		out.append(MapTag.person(oren, MARK_OREN, label, true))
	for r: StringName in UsurperLedger.RIVALS:
		var v: Variant = person_of(r)
		if ledger.out(r) or not _alive(v) or (v as Person).inside:
			continue
		var words: String = IN_PLACE[r] if _replaced.has(r) else ("CAPTAIN VEY" if r == &"vey" else "SERGEANT BRASK")
		out.append(MapTag.person(v as Person, MARK_RIVAL, words, true))
		for s: Variant in sworn.get(r, []):
			if _alive(s) and not (s as Person).inside:
				out.append(MapTag.person(s as Person, MARK_RIVAL, "SWORN MAN", false))
	for w: Variant in wardens:
		if _able(w):
			out.append(MapTag.person(w as Person, MARK_RIVAL, "WARDEN", true))
	if left < INF:
		out.append(MapTag.place(_cells_at, MARK_PLACE, "CELLS %s" % UiTheme.clock(left), 0.0, false))
	var door := door_left()
	if door < INF and _alive(vey) and not ledger.out(&"vey"):
		var words := "VEY AT THE DOOR" if door <= 0.0 else "VEY SHOWS AT THE DOOR %s" % UiTheme.clock(door)
		out.append(MapTag.place(_cells_at, MARK_PLACE, words, 0.0, door > 0.0))
	out.append_array(_council_tags())
	return out


## The council's marks: each free councillor grey (COUNCILLOR) or gold (FOR OREN), one under arrest counting down to the cells, all red with
## DO NOT KILL once only SUPPORT_NEED are free; the arrest's wardens red; the council's place once it is called, counting down to the vote.
func _council_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if _seated or _over():
		return out
	var last := free_councillors() <= SUPPORT_NEED
	for p in councillors:
		if not _alive(p):
			continue  # (a body may be freed: no id is read off it)
		var id := p.get_instance_id()
		if p.inside or _jailed.has(id):
			continue
		var words := "FOR OREN" if _for.has(id) else "COUNCILLOR"
		var color: Color = MARK_OREN if _for.has(id) else MARK_COUNCIL
		var a := _arrest_of(p)
		if not a.is_empty():
			words = "TO THE CELLS %s" % UiTheme.clock(arrest_left(a))
		if last:
			words += " - DO NOT KILL"
			color = MARK_RIVAL
		out.append(MapTag.person(p, color, words, not a.is_empty()))
	for a: Dictionary in arrests:
		if a.state == &"seize" or a.state == &"march":
			for w: Variant in a.wardens:
				if _able(w):
					out.append(MapTag.person(w as Person, MARK_RIVAL, "WARDEN", false))
	var vote := vote_left()
	if vote < INF:
		out.append(MapTag.place(_council_at, MARK_PLACE, "THE COUNCIL %s" % UiTheme.clock(vote), 0.0, false))  # from 0:00: the failed vote is a loss (t2review E)
	return out


## The why-not banner for a cast made now (spec 5.4), judged from its key, its point and the state of the rivals alone: it runs before the log
## has heard of the sign, so it predicts. For each rival in command the cast reaches: a kill is asked of the ledger with the alibi now
## (UsurperLedger.peek: the same hand twice, no accident, no one saw Oren elsewhere); any other sign that could shame him, from the ledger with
## the men seeing him now (the same hand twice; too few of his men see it). "" when the cast could count for any rival, or reaches none.
## Only reads.
func why_not(key: String, at: Vector2) -> String:
	var kind := SignKinds.of(key)
	if kind == &"" or ledger == null:
		return ""
	var killing := "kill" in MissionVerbs.verbs_of(key)
	if ledger.accused() and ledger.accused_why() == &"same_hand" and (kind == ledger.kind_of(&"vey") or kind == ledger.kind_of(&"brask")):
		for w: Variant in wardens:
			if _able(w) and _cast_reaches(key, at, (w as Person).ground_pos):
				return STALE_BANNER
	var text := ""
	for r: StringName in UsurperLedger.RIVALS:
		var v: Variant = person_of(r)
		if ledger.out(r) or not _alive(v) or (v as Person).inside:
			continue
		var p := v as Person
		var g := p.ground_pos
		var said := ""
		if killing and _may_kill(key, at, g):
			var why := ledger.peek(r, &"death", kind, alibi_now(g))
			if _sworn_would_see(r, key, at, g, true):
				said = SWORN_WHY
			else:
				said = _reason_words(why) if why != &"" else ""
		elif _cast_reaches(key, at, g):
			var why := ledger.peek(r, &"disgrace", kind, true)
			var men_see := _men_seeing_at(r, g, p) >= DISGRACE_SEEN
			if (men_see or kind == &"plague") and _sworn_would_see(r, key, at, g, false):
				said = SWORN_WHY
			elif why != &"":
				said = _reason_words(why)
			elif not men_see:
				said = TOO_FEW_BANNER
		else:
			continue
		if said == "":
			return ""
		if text == "":
			text = said
	return text


## why_not() for a circle Decree sizes (Targeting.AREA_KEYS: Breath, No Leaving...) cast at `area` of its level's radius
## (Targeting.AREA_MIN..1.0), as the policy casts it with {"area": area}; any other key as why_not(). Only reads.
func why_not_sized(key: String, at: Vector2, area: float) -> String:
	_why_area = clampf(area, Targeting.AREA_MIN, 1.0) if key in Targeting.AREA_KEYS else 1.0
	var said := why_not(key, at)
	_why_area = 1.0
	return said


## A cast's growth (a Gathered Storm's), times the size a sized circle is asked about with (why_not_sized()).
func _cast_grow(key: String, at: Vector2) -> float:
	return super(key, at) * _why_area


## A sworn man of rival `r` sees him at `g` now and the cast at `at` would not take him too (kill him, or reach him: its own circle, without the
## why-not's margin, which is there to speak for a rival at its edge, not to spare the one who would see it). A read.
func _sworn_would_see(r: StringName, key: String, at: Vector2, g: Vector2, killing: bool) -> bool:
	for s in _sworn_seeing(r, g):
		var took := _may_kill(key, at, s.ground_pos) if killing else at.distance_to(s.ground_pos) <= Crowd._cast_radius(key) * _cast_grow(key, at)
		if not took:
			return true
	return false


## "accused" while Oren stands accused; with both rivals out "council" (too few supporters yet) or "vote" (Oren to the council); "one" with one
## out; "sworn" while no rival is out and a sworn man of one still stands; else "" (UsurperText has a step and a line for each).
func hint_phase() -> String:
	if ledger == null:
		return ""
	if ledger.accused():
		return "accused"
	if ledger.ready(_alive(oren)):
		return "vote" if supporters().size() >= SUPPORT_NEED else "council"
	if ledger.out(&"vey") != ledger.out(&"brask"):
		return "one"
	for r: StringName in UsurperLedger.RIVALS:
		for v: Variant in sworn.get(r, []):
			if _alive(v):
				return "sworn"
	return ""


func hint_phases() -> PackedStringArray:
	return PackedStringArray(["", "sworn", "one", "accused", "council", "vote"])


func report() -> Dictionary:
	return {"out": [ledger.out(&"vey"), ledger.out(&"brask")] if ledger != null else [], "accused": ledger != null and ledger.accused(),
		"layout": layout, "supporters": supporters().size(), "free": free_councillors(), "seated": _seated}


## Where an info card's picture looks (Mission Info Panel): "oren" (gold), "vey" and "brask" (red, while in command and out of doors), "cells"
## (while Oren is marched), "sworn" (the pair a tag marks, Vey's first), "council" (the councillors a tag marks), "watch_house" (the council's door, marked from
## 0:00 to the vote). Only what the tags mark, under the tags' own conditions.
func info_spot(key: String) -> Dictionary:
	if ledger == null:
		return super(key)
	match key:
		"oren":
			if _alive(oren):
				return {"at": oren.ground_pos, "people": [oren], "color": MARK_OREN}
			return {}
		"vey", "brask":
			var r: StringName = &"vey" if key == "vey" else &"brask"
			var v: Variant = person_of(r)
			if ledger.out(r) or not _alive(v) or (v as Person).inside:
				return {}
			return {"at": (v as Person).ground_pos, "people": [v], "color": MARK_RIVAL}
		"cells":
			if march_left() < INF:
				return {"at": _cells_at, "people": [], "color": MARK_PLACE}
			return {}
		"sworn":
			# The pair of one rival still in command (Vey's first): a picture of both rivals' men would be the whole town.
			var men: Array = []
			var at := Vector2.INF
			for r: StringName in UsurperLedger.RIVALS:
				var v: Variant = person_of(r)
				if ledger.out(r) or not _alive(v) or (v as Person).inside:
					continue
				for s: Variant in sworn.get(r, []):
					if _alive(s) and not (s as Person).inside:
						men.append(s)
						if at == Vector2.INF:
							at = (s as Person).ground_pos
				if not men.is_empty():
					break
			if men.is_empty():
				return {}
			return {"at": at, "people": men, "color": MARK_RIVAL}
		"council":
			# The councillors a tag marks, in the first one's colour (the tags' own: grey, gold, or red at the last three).
			var free: Array = []
			var color := MARK_COUNCIL
			var at2 := Vector2.INF
			for tg: MapTag in _council_tags():
				if tg.who != null and councillors.has(tg.who):
					free.append(tg.who)
					if at2 == Vector2.INF:
						at2 = tg.who.ground_pos
						color = tg.color
			if free.is_empty():
				return {}
			return {"at": at2, "people": free, "color": color}
		"watch_house":
			if not _seated and not _over() and vote_left() < INF:
				return {"at": _council_at, "people": [], "color": MARK_PLACE}
			return {}
	return super(key)
