class_name WarSquad
extends RefCounted
## One squad of the War Field (Crusade War spec 5.2-5.4, 11, CW12, CW24, CW28): director-owned Persons on one `side`, no town duties
## (post_group -1, no corps), an order, and formation slots round a lead point. It looks at its orders every LOOK seconds, staggered by
## its index, never per frame; each figure goes for the nearest foe of the other side within its sight, else takes its slot. No RNG.
##
## `spec` (the director fills it from WarUnits): {"tint": Color (optional), "members": [{"unit": "H1", "design": "crusader_footman",
## "n": 10, "role": ""|"bearer"|"priest"|"prophet"|"champion", "stats": WarUnits.stats(unit)}, ...]} -- stats keys health, blow,
## reach (0: melee), swing, pace, fearless, aura {} or {"r", "mult"}. The members stand rank by rank in the order given.

## PRESS (Crusade War 3, CW3-8): hold the lead where it is told (as HOLD does), formed as a line facing the foe, the front rank fighting from its slots: Halcyon's foot at contact with our line.
enum Order { MARCH, HOLD, CHARGE, SHOOT, GUARD, CREW, ROUT, PRESS }
## Why a rank wakes into a fighter (Crusade War 4): to take the place of a man who fell, because a power reached it, because a foe is at its blade, or for a work of the captains' (I1: a builder
## the line could not spare: he keeps his place in the ranks and falls back into it when the work is done).
enum Wake { STEP_UP, POWER, CONTACT, WORK }

## The two sides' numbers on Person.side.
const SIDE_OURS := 1
const SIDE_HALCYON := 2
const LOOK := 0.25
## How far a figure sees a foe, by order (a ranged figure sees its reach and a little over).
const SIGHT_MARCH := 6.0
const SIGHT_HOLD := 5.0
## A standing melee figure goes out at a shooter this near (a line shot at from beyond its blades answers, never stands and dies).
const SIGHT_SHOOTER := 9.0
const SIGHT_CHARGE := 60.0
const SIGHT_GUARD := 5.0
const SIGHT_CREW := 4.0
const FIGHT_SECONDS := 30.0
## A figure further from its squad's lead than this is a straggler (the figure mark, spec 10.1).
const STRAGGLE := 6.0
const AURA_R := 6.0
## A column forms a line facing the enemy when a foe is within FORM_RANGE of its middle, and goes back to column when none is within FORM_LEAVE.
const FORM_RANGE := 16.0
const FORM_LEAVE := 21.0
## How fast a formation wheels to a new facing (radians a second).
const TURN_RATE := 1.6
## Crusade War 4 (A4, fix 1): a squad or block that carries ranks wheels no faster than its farthest rank walks WHEEL_RUN units a second. It wheels only in contact, for a turn of less than TURN_WALK, and where its men
## cannot walk to a new front (turn_stops); every other turn is walked (_face_anew), and the time this wheel would take is the measure of that one (TURN_SPAN). In a wheel the ranks are drawn at their places in the squad's
## frame, not walked there, so at TURN_RATE it swung the rows five to eight deep behind a block of the Great Host (and the wings of a wide one) across the field at eight to twelve units a second: a
## jump every frame. This holds for either side: our line and charge squads carry ranks in a big muster (the dev muster and the Capital's), and so does our gate squad where the muster has one. A
## squad without ranks (our archers and the Prophet, a squad whose ranks are spent) turns at TURN_RATE as it always did: its figures walk to their slots. The rate is a look, not a balance number.
## Ruling (A4 fix 2): only ranks at or near their places set the reach (WarRanks.near_place: in rank, or stepping within WarRanks.NEAR_ROWS rows of the place). Men still walking up from behind
## (a column that fell in on the move, its lead 19 to 25 units behind the rear in the commanders' battles) follow the wheel, they do not set it: the turn does not swing them (WarRanks.set_frame).
const WHEEL_RUN := 1.8
## A company of our line wheels while it walks to its place (face_to): its outermost man goes no faster round its lead than this, so that he walks and does not run.
const FACED_WHEEL := 0.5
## Marching and turning like men (M2 to M4): a body that stands abreast and must face TURN_WALK (20 degrees) or more off its front takes the new front at once, and its men walk to their places in it, each from where he
## stands (_face_anew). Less is eased round as ever: that reads as dressing. While its men are on the way its lead goes at HALF_STEP of its pace, until TURN_HOME of its living are in their places.
const TURN_WALK := 0.35
const HALF_STEP := 0.5
const TURN_HOME := 0.9
## The last man of a walked turn shall be in his place in TURN_SPAN times the time the body took to wheel there: the men with the long way go that much faster. (Meanwhile the body marches at the half step, which it did not
## do as it wheeled: a longer turn makes the host late.)
const TURN_SPAN := 0.9
## A fighter this near his place at the end of a turn's walk is drawn onto it at his own pace, and one this near it is there.
const TURN_NEAR := 0.2
const TURN_THERE := 0.03
## A turn's walk is late half a second after its last man should have been in his place. It is over, wherever he is, TURN_WAIT seconds and once more the time it should have taken after that.
const TURN_WAIT := 3.0
## M8: a body in contact turns as it always did; else its men walk their turn, and who fights fights on and comes after. It is in contact when this share of its living fighters or more are at blows (its ranks do not count, and
## who shoots is not at blows), and until fewer than that have been for CONTACT_HOLD seconds on end.
const CONTACT_SHARE := 0.2
const CONTACT_HOLD := 1.0
## A man whose blows reach further than this shoots.
const SHOOTS_FROM := 3.0
## While its men are on their way to a new front a body takes another only when that lies this far (45 degrees) off the one they go to; less waits until they are there.
const TURN_AGAIN := PI / 4.0
## A body that stands at its place, not in contact, goes back to the front it left in its last turn (less than TURN_WALK off it) only when that has been wanted for so many seconds without a break. Between two foes, by turns a
## little nearer, it turned to and fro for as long as they stood there. Whoever comes to his place takes his front at once: the front of a march is none he left, nor is any when his lead has gone further than STANDS since.
const TURN_BACK := 3.0
const STANDS := 0.5
## A body whose place goes another way than it faces, by more than WarRanks.OWN_WAY, turns about for it when it has ABOUT_FAR to go, or has gone ABOUT_AFTER so already: a shorter step it gives with its face to the
## front (M1). It faces front again when it has stood for ABOUT_STOOD seconds.
const ABOUT_FAR := 0.6
const ABOUT_AFTER := 0.3
const ABOUT_STOOD := 0.25
## Whether a body is in contact (CONTACT_SHARE, CONTACT_HOLD): a squad's own, or a block's over all its members. It is told in every frame how many of how many fighters are at blows.
class Contact:
	var on := false
	var _fewer := 0.0  # for how long now fewer have been

	func note(fights: int, fighters: int, delta: float) -> void:
		if WarSquad.in_contact(fights, fighters):
			on = true
			_fewer = 0.0
		elif on:
			_fewer += delta
			on = _fewer < CONTACT_HOLD - 0.0001

## The front a body left in its last turn (TURN_BACK), a squad's or a block's.
class LastFront:
	var was := Vector2.ZERO  # (ZERO: none that counts)
	var _wanted := 0.0  # for how long now it has been wanted again
	var _wheels := false  # a wheel of TURN_WALK or more goes on
	var _gone := 0.0  # how far its lead has gone since
	var _of_march := false  # the front it has is the way it marched

	## Told in every frame how far its lead has gone, and whether it faces the way it goes, before keeps().
	func goes(far: float, way: bool) -> void:
		_gone += far
		_of_march = _of_march or way
		if way or _gone > STANDS:
			was = Vector2.ZERO

	## Told in every frame what the body is to face (ZERO: nothing), before it turns: whether it keeps the front it has for now.
	func keeps(want: Vector2, delta: float) -> bool:
		if want == Vector2.ZERO:
			_wheels = false
		if want == Vector2.ZERO or was == Vector2.ZERO or absf(was.angle_to(want)) >= TURN_WALK:
			_wanted = 0.0
			return false
		_wanted += delta
		return _wanted < TURN_BACK

	## It faces `to` from now on, no longer `from`.
	func left(from: Vector2) -> void:
		was = Vector2.ZERO if _of_march else from
		_wanted = 0.0
		_wheels = false
		_gone = 0.0
		_of_march = false

	## Its front is eased round, `diff` still to go: a wheel begins where that is TURN_WALK or more, and ends where it is there.
	func eases(from: Vector2, diff: float) -> void:
		if not _wheels and absf(diff) >= TURN_WALK:
			left(from)
			_wheels = true
		elif absf(diff) < 0.02:
			_wheels = false

	## A column goes the way of its road.
	func forget() -> void:
		was = Vector2.ZERO
		_wanted = 0.0
		_wheels = false
		_of_march = true

## See _turn_go.
const GOES_STRAIGHT := -2.0
## A figure further than this from its slot hurries (runs) to it; a squad whose figures are further than HOLD_BACK_AT from their slots on average
## sets its lead's pace down to HOLD_BACK so the figures catch up (no blob drift).
const CATCH_UP := 0.8
const HOLD_BACK_AT := 0.5
const HOLD_BACK := 0.6
## A squad marching in step goes at this share of the pace its figures could each make: a column keeps its ranks, and a wave that arrives together hits harder than a straggling one.
const MARCH_STEP := 0.8
## The figures walk a little faster than the lead (they stop at their slots), so they close up on it without the lead waiting.
const FIGURE_STEP := 1.0
## How far ahead of its slot a marching figure aims (it stops within Person.GOAL_REACH of its post).
const MARCH_LEAD := 0.85
## A squad with this share of its living fled (panicked) breaks formation and scatters; it forms again when fewer than RALLY_SHARE are still fleeing.
const BREAK_SHARE := 0.5
const RALLY_SHARE := 0.2
const BREAK_MIN := 4
## A squad this size or more carries a banner at its front.
const BANNER_MIN := 5
## A block's figure this near its slot is held to it (_lock).
const LOCK_REACH := 1.0
## Crusade War 3 (spec 3.2, 3.3; CW3-4 to CW3-6) and the Battle Line (Task 4): how far a man of a shield line's two front rows goes from his slot after a foe (both sides), a loose mob's leash, the lean of
## the rows behind, who strike back only at their own blade, and how a pressed file bends back: BEND_PRESS foes within reach make it step back BEND_STEP a look, at most BEND_MAX, and ease forward the same way when the pressure goes.
const LEASH_FIGHT := 1.5
## A man of our companies this much farther from his slot than his leash picks no foe before his place: he walks there, and strikes only at who is on him.
const ASTRAY := 0.5
## The rows of a shield line that fight, woken ranks among them (fight_row below this).
const FIGHT_ROWS := 2
const LEASH_LOOSE := 1.2
const REAR_LEAN := 0.25
## How long after a blow a rank behind the front remembers who struck him (CW3 fix wave).
const THREAT_MEMORY := 2.0
## A slot lock that moves a figure farther than this in one step set him down (Person.warps); a smaller pull is no jump.
const LOCK_JUMP := 0.3
## The same order given again with its point nearer than this to the lead is no new order: the ranks stay where they stand (I1: the director gives a holding squad its HOLD again at
## its own lead, and each time every rank let go and was tied again).
const SAME_SPOT := 0.05
## A squad told which way to face (face_to) slows down this near its place, which moves on once a look: so it walks after it evenly and does not stop and start at every look.
const FACED_EASE := 0.2
## Paths started per frame by one squad (a look queues every figure's route; step() starts this many a frame, so a block's figures do not all path in one frame).
const SENDS_PER_STEP := 4
const BEND_PRESS := 2
const BEND_STEP := 0.2  # (the lock carries the figure with his slot: 0.2 a look is 0.8 units a second, a man's step; 0.3 was faster than his block may go)
const BEND_MAX := 1.2

var side := SIDE_HALCYON
var index := 0
var current_order := Order.HOLD
var target: Variant = Vector2.INF
## Which way the squad faces while it stands (a march faces its target).
var facing := Vector2.RIGHT
## Crusade War 4 (the Battle Line): the way the squad is told to face. Set: it turns there while it holds or presses, and not to its nearest foe, and its lead presses at a walk
## (WarBattleLine.WALK), so it keeps up with its company's place. Vector2.ZERO (the default) is every squad as it was.
var face_to := Vector2.ZERO
## Crusade War 4 (the Battle Line, Task 8): the way our front lies for a foot body of Halcyon's that has a place there. Set: in line it faces that way on the march and while it presses, and does not turn to its nearest
## foe. Its ranks stand far behind its lead, and one man of ours at its flank swung them round through the body beside it. Vector2.ZERO: it turns to its foes. A block reads its first member's.
var front_to := Vector2.ZERO
## The front the squad turns to now (ZERO: it stands as it is); a block's member reads the block's (WarBattalion.want_front). For the traces (tools/dev/march_trace.gd).
var want_front := Vector2.ZERO
var bearer: Person
var priest: Person
var prophet: Person
var champion: Person
## A battalion pins its member squads to one block (Crusade War 2, CW2-2): `anchor` () -> Vector2 is where this squad's lead stands, `face_with` () -> Vector2
## its facing, `shape_from` () -> WarFormation.Shape the shape it takes. All empty (the default) is a plain squad, byte for byte what it was. The squad holds no
## reference to the battalion but these Callables (WarBattalion.release clears them).
var anchor := Callable()
var face_with := Callable()
var shape_from := Callable()
## Whether this squad's march kicks up a trail (a battalion's column does it at its tail only).
var dust_tail := true
## A Callable(p: Person) -> float some other holder's aura answers (the Prophet's, over every squad of ours); empty: none.
var extra_aura := Callable()
## A share of the blow a figure keeps (Callable(Person) -> float, at most 1.0): the wade and the climb of a position (Crusade War 2). Empty: none, nothing changes.
var blow_cut := Callable()
## A squad whose figures only work (a ram's crew): they never pick a foe, so nothing draws them off their charge.
var passive := false
## Crusade War 2: a squad whose figures are set down where they stand (the siege tower's load on the wall walk): its look only reaps the fallen and counts the fled; it never dresses
## ranks, picks a foe or sends a figure anywhere. False (the default) is every squad as it was.
var stationed := false
## Crusade War 4 (C2): Callable(k: int, n: int) -> Vector2, where the `k`th of `n` active crew stand as an offset from their engine (the director gives each engine's crew its own:
## the ram's pushers at its sides, the tower's behind it). Empty: the ring of CW1. `crew_slots` is what the last step gave each figure, by instance id (never by the figure: a freed key can stay): Vector2i(k, n).
var crew_stand := Callable()
var crew_slots := {}
## Crusade War 3: a set-down squad (as `stationed`: no dress, no path, no slot sends, pace held at nothing) whose figures DO pick foes within their own sight from where they stand and
## shoot (ranged) or strike (WarWallWalk.DECK_REACH) without moving: the archers on the wall walk. False (the default) is every squad as it was.
var perched := false
## Crusade War 3 (CW3-3 to CW3-6): a squad that holds a shield line. Its front FIGHT_ROWS rows fight from their slots within LEASH_FIGHT, every row further back waits (leaning no more than REAR_LEAN at a
## foe on its own blade) and steps up where a man falls (file by file), and a pressed file bends. Nobody chases. False (the default) is every squad as it was.
var hold_line := false
## Crusade War 3 (CW3-8): a loose mob (the flagellants) charges as one and fights at contact, tethered to its slots by LEASH_LOOSE. False (the default) is every squad as it was.
var loose := false
## How far a loose figure may go from his slot (LEASH_LOOSE; our brawlers, the reserve, as far as the director says).
var loose_leash := LEASH_LOOSE
## Where this squad stands in its block, for the line-break banner ("left", "centre" or "right"; the block sets it when it forms, and it stays after the squad leaves).
var block_place := "centre"
## The share of its unit's blow this squad strikes with before any aura (1.0 = a full blow; the director's knob for the militia).
var blow_base := 1.0
## A Callable(foe: Person) -> int ranking the foes a figure may pick: a lower rank is taken first, however far (the militia leave the ram's crew for last, the
## veterans take them first); empty: the nearest foe, as before.
var prefer := Callable()
## A rank at or above this is never chosen (the foe is skipped altogether, not merely taken last).
const SKIP_RANK := 99
## At most this many places are filled by a squad at one look (a mass death waits its turn: the wakes do not all land in one frame).
const HOLES_PER_LOOK := 12
## The squad's lead moves faster than this: its shooters do not shoot ranks (the layer's MOVE_EPS).
const MOVE_EPS := 0.05

## Crusade War 4 (lane B2): Callable(from: Vector2, to: Vector2) -> Dictionary, set by the director for every squad (both sides). Invalid: CW3, no hazard is ever looked at.
## Each LOOK a squad on the march (a block: the block's first member, for the block) asks it for the lead's next HALT_LOOK of travel. A hit ({id, kind, enter, s}) holds
## the lead HALT_GAP short of the hazard's edge (and the front figure's reach behind that) and calls the director's on_lip(sq, hit) once.
var hazard_check := Callable()
## Holding at a hazard's edge (the lead goes no further than `_halt_at`); it clears by itself the look the way is clear again.
var halted := false
## Crusade War 4 (B3): at most this many files across while it crosses a bridge (0: its own shape). The figures walk to the new slots; nobody is set down.
var max_files := 0
## The director clears it when no hazard lies on the field (the looks and the lock then do nothing); standalone it stays true.
var hazards_live := true
var _halt_id := -1
var _halt_at := Vector2.INF
var _halt_told := false
var _hz_in := 0.0
## How far past the lead a figure's front may stand (a rank or two), for the look-ahead and the halt.
const FRONT_ALLOW := 4.0

## Crusade War 4 (the Great Host): the squad's ranks, figures that are not fighters yet (a WarRanks store; null: none, the squad is what CW3 made), and the node that draws them in one batch. A block in column
## on the road hands its members `column_trail` (WarBattalion.trail_points), `column_back` (how far behind the block's lead this member's front rank stands) and `column_straight`
## (how far the trail runs straight): the ranks follow the road's trail behind the figures, `column_side` off it while the member is still falling in. All empty: a plain squad, the ranks are rigid behind it.
var ranks: WarRanks = null
var rank_layer: WarRankLayer = null
var column_trail := Callable()
var column_back := Callable()
var column_side := Callable()
var column_straight := Callable()
## Crusade War 4 (A4): the squad waits beyond the map's west edge for its time: its figures parked (Crowd.park), its ranks behind their veil. It does not step, look or show, nothing finds it, and every count
## has it. Coming on, each figure stands up at his slot as it crosses WarField.EDGE_X (`_parked` are still beyond it), fading in over FADE_IN seconds.
var offstage := false
var _parked := 0
var _fading := {}
const FADE_IN := 0.5
## Whether any of it is still beyond the edge (figures parked, ranks veiled) as of the last look: a block it is in stays a column until it is all on the map.
var _coming := false
## Crusade War 4 (A4): where the ranks stand when the formation's own depth will not do (a column of ranks nine wide, our spears before the wall, the brawlers beside their posts, the wall's reserve):
## a Callable(squad, n) -> {"files": int, "offs": Array[Vector2]} (x across, y back, one per place), or {} for the formation's own. Read at each ranks_resync().
var rank_layout := Callable()
## The pace a squad of ranks alone marches at (it has no figure to take the slowest pace from).
var rank_pace := 1.0
## Whether the block it stands in is a column of it alone on the road (WarBattalion.make_solo): it keeps its own mark.
var solo_block := false

## Crusade War 4 (the Battle Line, BL-2): a company of our line is one grid of `wide_files` files at a block's gaps (WarFormation.wide_slots), and this squad stands in it (0: it is no company's, and
## everything below is as it was). Its fighters hold the places from row `row0`, place `seat0` on (the centre's spears stand behind its veterans in the same grid), its ranks the places after theirs. Every
## squad of a company has the same lead, the middle of the company's front row, so they wheel and walk as one. The grid is the same whatever the order; it never folds into a column and it never bends (P21).
var wide_files := 0
var row0 := 0
var seat0 := 0
## The lane the squad's men leave open for an engine (Task 9): x its middle across the frame at the front, y its half width (0: none). open_lanes() opens and shuts it.
var lane: Vector2:
	get:
		return Vector2(_lanes[0].x, _lanes[0].y) if not _lanes.is_empty() else Vector2.ZERO
## Each lane open now (two engines may go through one company): Vector4(x, half width, how far the engine's road bears across for each unit back, the x its men were parted at when it opened). The men in one
## stand `_lane_rows` rows back.
var _lanes: Array[Vector4] = []
## The end of the squad's front that is given up to an engine (cede_end): "s" (1 the end to its right, -1 to its left), "wide" (how far across the men who stood there go, past the other end) and "rows" (for each row, how far
## from the middle toward that end a man may stand). {}: none.
var _ceded := {}
var _lane_rows := 0
## rows_deep() as last reckoned, and what it was reckoned from.
var _deep := 0
var _deep_for := []
## A lane that has moved less than this is the same lane.
const LANE_SAME := 0.2
## For so long after a lane has opened, moved or shut the slot lock draws nobody faster than a rank walks: the men walk aside and back, none is set on his place.
const LANE_WALK := 8.0
var _lane_walk := 0.0
## The close gaps of a block without a block.
var tight := false
## Per file of the grid: how many rows its men have moved up, because as many before them (the centre's veterans) have fallen (P5, close_up).
var _up := PackedInt32Array()
## A company's files keep their own men (P14): each fighter's instance id -> the file his place is in. It is his while he lives, held or in flight; when he has fallen or gone to another squad the next man of the file has it.
var _own_file := {}

var _ranks_started := 0
## The places of fighters who fell or left and that the ranks fill at the next look; the figures woken since the start; the squad's unit as a figure's spec and its tabard colour (a woken figure is made as a spawned one).
var _holes: Array[int] = []
var _woken := 0
## The men of the ranks who are Persons for a while (a power reached them, a foe came to a blade): instance id -> {"p", "i": the rank place kept for him, "why": Wake,
## "quiet": seconds of calm}. They fight and die as the squad's own, but hold no slot of the front: each stands in his own rank place and falls back into it (`release_to_rank`).
var _out := {}
## The tally number each rank was given the first time it woke: a man who has slept and wakes again counts his kills on.
var _rank_k := {}
var _fig_spec := {}
var _tint := Color(0, 0, 0, 0)
## Shooters with no fighter in reach and the rank each is shooting: his instance id -> {p, sq, i, in} (`in`: seconds to his next shot; never keyed by the figure, who may be freed).
var _rank_aim := {}
## Crusade War 4 (A6): the front at rest. A front man of a ranked foot squad (`rests`: the director sets it) who holds his place with no foe near rests after REST_QUIET seconds: his Person is parked
## and a row of the squad's rest store (`rest`, drawn by `rest_layer` as the ranks are) stands at his slot. He is the squad's man still and his slot is his; he wakes where his row stands, on its walk
## frame, when a foe comes within his wake reach (_foe_near), a power reaches for his ground (WarHost.RestBlock), or something takes hold of him. Who never rests: a man of a role or a name, the banner's
## man, a man out of the ranks (he falls back into them: WarHost), and every man of a squad that does not rest (crews, riders, knights, the Champion's, the Prophet's, the reserve).
## Ruling (A6): REST_QUIET is twelve looks: a foe who comes and goes at the edge of a man's reach within it never makes him rest between (test_war_rest: the woken rest 3.05 s after the foe went).
const REST_QUIET := 3.0
## Ruling (A6): a foe is seen WAKE_PAD before the reach that matters to the man (his shot, or how far from his slot his look takes a foe: _reaches): at a gallop (about 1.4 a second) a foe covers it in a
## second, four looks, so the man is up and has looked once himself before the foe is where his look would take him; and a man awake rests only when every foe is REST_MORE beyond that (REST_MORE_W for
## one who waits behind a shield line's fighting rows, whose reach is his blade's: CONTACT_WAKE_R), so no man wakes and rests at one edge.
## Ruling (A6 fix 1): the fighting rows of a tethered body (a shield line, a loose mob on its leash) take a foe only within their leash and reach of their slots (_nearest's `lim`), so they wake for a foe at
## that tether (at least CONTACT_WAKE_R) and WAKE_PAD, no longer at their sight: an H1's front two rows at 3.45, at rest again past 4.45. An untethered man (our brawlers, whose leash is past their
## sight) still wakes at his sight and WAKE_PAD, a shooter by his shot.
const WAKE_PAD := 1.5
const REST_MORE := 1.0
const REST_MORE_W := 0.5
## How far round a squad's men out of the ranks the host looks for a foe (WarHost.look): past the farthest reach any of them is kept awake at (a holding man's sight of a foe's shooter, SIGHT_SHOOTER, and
## the pads). The squad's own rest look asks no farther than its men's reaches (_reaches).
const REST_SCAN := 14.0
## At most this many of a squad rest, and wake for a foe, at one look (the rest of them at the next: no frame pays for a whole block; a power wakes all it reaches at once).
## Ruling (A6 fix 1): WAKES_PER_LOOK 6, the nearest danger first; a man with a foe within CONTACT_WAKE_R wakes whatever the count (_rest_look).
const RESTS_PER_LOOK := 8
const WAKES_PER_LOOK := 6
## Rows of the rest store beyond the front's slots (a step-up may make the front one or two more for a while).
const REST_SPARE := 4
## Ruling (A6): a man at rest whose place moves more than REST_SHIFT at one look (the dress gave him another slot, the shape was laid anew) wakes and walks there as any man does; a row steps a shorter
## way (a file's bend) over WarRanks.STEP_TIME, at most 0.14 a second over its frame's own pace, inside what a man dressing on the march may do (test_war_speed_audit: 1.2 x the march).
const REST_SHIFT := 0.1
## Ruling (A6): no man rests within HAZARD_BERTH of a hazard (a pit, a ford's ditch, a fire: WarHazards), so the front is on its own feet to go round it: twice what the lip probe sees ahead at the
## fastest foot's march (1.4 x HALT_LOOK 2.0 + HALT_GAP 1.0 = 3.8).
const HAZARD_BERTH := 7.6
var rests := false
var host: WarHost = null
## Callable() -> bool, set by a battalion on its members: whether this member's front man carries the block's banner (WarBattalion.banner_carrier).
var bears_banner := Callable()
var rest: WarRanks = null
var rest_layer: WarRankLayer = null
var _rest_at := {}  # a resting man's instance id -> his rest row
var _rest_man := {}  # rest row -> the Person (never looped as a key: the rows are ints)
var _rest_id := {}  # rest row -> his instance id (A6 fix 1: a man freed at rest is struck from _rest_at by it, I3)
var _calm := {}  # instance id -> the look clock when he was last not quiet (a man awake who may rest)
var _no_foes: Array[Person] = []
## The foes of the look that runs now, where each stands and `prefer`'s answer for him (RANK_UNASKED until a man asks): _see().
const RANK_UNASKED := -1000000
var _look_foes: Array[Person] = []
var _look_at := PackedVector2Array()
var _look_rank := PackedInt32Array()
var _look_near: Variant = null  # the places in those lists of the foes a man on a leash may take (_see_near); null: not asked
# (A6 fix 1: the rest look's reads, reused from look to look: the foe near the men asked, each [point, kind] as two packed arrays (kind bit 1 a shooter, bit 2 up on the wall's deck), the points of
# the foe's ranks, each man's reaches and his nearest danger)
var _body_at := PackedVector2Array()
var _body_kind := PackedByteArray()
var _foe_ranks := PackedVector2Array()
var _reach_of := PackedVector3Array()
var _gap := PackedFloat32Array()
var _rest_synced := {"lead": Vector2.INF, "facing": Vector2.ZERO, "n": -1, "stepped": 0}  # (the frame the resting were last set on their rows: _rest_step)
var _d: MissionDirector
var _members: Array[Person] = []
var _blow := {}
var _role := {}
var _parts := false  # (whether anybody was ever given a part of his own: a bearer, a priest, the Prophet)
var _unit := {}
var _sight := {}
var _auras: Array = []
var _lead := Vector2.ZERO
## The way the figures are lined up front to back when the whole squad takes new slots (a change of shape).
var _dir_for_sort := Vector2.ZERO
var _look_in := 0.0
var _look_clock := 0.0
var _scratch: Array[Person] = []  # _threats' answer (one array, cleared each call: read it before the next call)
var _send_to: Array = []  # [[Person, Vector2, hurried]] routes waiting to start (_queue_send)
var _send_at := {}  # Person -> its row in _send_to
var _fled := 0
## The formation: the squad's unit (its slot style), the shape now, the slots of that shape for the template size, and the slot index each figure holds.
var _unit0 := ""


## Whether `p` runs for his life (a fright, a flight, Discord's confusion): the squad does not steer him and counts him fled.
static func flees(p: Person) -> bool:
	return p.mind == Person.Mind.PANIC or p.mind == Person.Mind.FLEE or p.mind == Person.Mind.CONFUSED


## Whether `p` is down or in the god's hand (a whisper's order is the god's: the squad does not take him back).
static func held(p: Person) -> bool:
	if p.mind == Person.Mind.POST:  # (every hold of the god's or of a whisper's is another mind than his post's)
		return p.is_down()
	return p.is_down() or p.held_by_god() or p.whisper_held()


## Whether the squad (and a crew director) may put `p` somewhere: alive, on his feet, his own man. Not down, held by the god, whispered, compelled, confused, frozen, panicking, fleeing,
## knocked back or pulled. One test for the squad's steering and the engine crews' glide, so they cannot disagree.
static func steerable(p: Person) -> bool:
	return p.is_alive() and not flees(p) and not held(p) and not p.is_frozen() and p.state != DummyEnemy.State.KNOCKBACK and p.state != DummyEnemy.State.PULLED


## The unit code the squad was made from (its slot style): "H1".."H5", "F1".."F4".
func unit() -> String:
	return _unit0


var _shape := WarFormation.Shape.LINE
var _tmpl := PackedVector2Array()
var _tmpl_n := 0
## The file and the rank of every slot of the template (made when first asked for, after the template changes) and how far each file is bent back now (CW3-6).
var _files := PackedInt32Array()
var _ranks := PackedInt32Array()
var _indexed := false
## _rank_of_slot()'s table and what it was made for.
var _rk := PackedInt32Array()
var _rk_shape := -1
var _rk_n := -1
var _rk_block := false
var _rk_unit := ""
var _bend := {}
## Where the lead stood when the files bent or eased last.
var _bend_lead := Vector2.INF
var _slot_of := {}
## Whether a foe is near enough that the squad stands as a line (with a margin back to column), and the way to the nearest foe (ZERO: none seen).
var _formed := false
var _foe_dir := Vector2.ZERO
var _foe_at := Vector2.INF  # where that foe stood at the look (INF for none)
## The turn that is being walked (turn_walk): whether the squad still waits for its last men, the seconds after which it waits no more, those in which the last man should be there, and the fighters on their way: instance id -> Vector2(the look clock at which he
## starts, -1 once he goes, GOES_STRAIGHT while he goes with no route, the way having been open at the last look; his pace).
var _turning := false
var _turn_left := 0.0
var _turn_span := 0.0
var _turn_go := {}
## The lead's pace share while figures straggle behind their slots.
var _pace_scale := 1.0
## Where its living ranks stood at its last look, in its frame (x across, y back; rank_box_now): its wheel's pace (rank_reach, wheel_rate).
var _rank_box := Rect2()
var _box_n := -1
var _box_layout := -1
## Crusade War 3 (CW3-1, CW3-2): how fast the lead moved last frame (a guard's or crew's lead is its thing, so it is measured), and, for a battalion's member, the block's march
## speed (-1: not set, the squad's own). The figures' speed caps are made from them at each look.
var _lead_speed := 0.0
var _block_march := -1.0
var _way := Vector2.ZERO
## The way its place goes when it has turned about for it (goes(), ABOUT_FAR); how far it has gone off its front so, and how long it has stood since. The ranks are drawn by it: no rule asks for it.
var _about := Vector2.ZERO
var _about_went := 0.0
var _about_stood := 0.0
## Whether the squad itself is in contact, and how many of its living fighters (y) were at blows (x) at its last look.
var clash := Contact.new()
var blows := Vector2i.ZERO
var last_front := LastFront.new()
## The road of its own it marches on in column, with ranks behind it and no block round it (WarBattalion.Trail): each row turns where the squad's lead turned (M5). null: it is on none. `_road_lead` is where the lead stood
## when the road was last followed: set down elsewhere, the squad's road starts anew.
var _road: WarBattalion.Trail = null
## It came to that road out of a block's column: it keeps the block's close gaps as long as it goes in column (nobody moves at the hand-over), and stands at its own when it forms.
var _road_close := false
var _road_lead := Vector2.INF
## A broken squad (its fled over BREAK_SHARE) runs for `rout_to` (INF: away from its facing) until it rallies; the order it had waits here.
var rout_to := Vector2.INF
var _broken := false
var _saved_order := Order.HOLD
var _saved_target: Variant = Vector2.INF
var _fallen: Array[Dictionary] = []
var _started := 0
## The rng that seeds each figure's own (the director's; null: the crowd's own stream).
var _seeds: RandomNumberGenerator
var _reach0 := {}
## Crusade War 3 (CW3-27, Task 8): a named veteran of ours (Person -> his id in the town's list), and the kills the figures have made. A figure keeps the number of the template slot he was made in
## (`_k_of`), the key his kills are tallied under, so a figure that has fallen still has his count. `_on` is what the last look saw: foe instance id -> {"foe", "k"} (the lowest slot of the figures that
## were on him); at the next look a foe that is dead is credited to that figure. `kill_ledger` (shared by the director over all our squads) keeps a foe from being credited twice.
var named := {}
var kill_ledger := {}
var _k_of := {}
var _fig_at := {}  # slot -> the figure made in it: what tally() walks (never _k_of, see there)
var _name_at := {}  # slot -> the named veteran's id
## Each living fighter's instance id -> {"unit", "role", "k"}: what is known of one whose body is freed before the next look (nothing can be asked of him, nor of a dictionary by him).
var _roll := {}
var _kills := {}
## How many figures the squad has dressed, and the look of the last (WarRanks.look_for).
var _dressed := 0
var _last_look := -1
var _on := {}


## A squad of `spec` at `at` for `side`, in the order `index` (it looks at its orders every LOOK seconds, offset by its index); `marks`, when
## given, has the squad registered (the side ring and pennant, spec 10.1).
static func make(d: MissionDirector, side_: int, spec: Dictionary, at: Vector2, index_: int, marks: WarMarks = null, seeds: RandomNumberGenerator = null) -> WarSquad:
	var s := WarSquad.new()
	s._d = d
	s._seeds = seeds
	s.side = side_
	s.index = index_
	s.facing = Vector2.RIGHT if side_ == SIDE_HALCYON else Vector2.LEFT
	s._lead = at
	s._look_in = fposmod(float(index_) * 0.07, LOOK)
	var tint: Color = spec.get("tint", Color(0, 0, 0, 0))
	s._tint = tint
	if not spec.members.is_empty():
		s._fig_spec = (spec.members[0] as Dictionary).duplicate()
		s._fig_spec["role"] = ""
	var total := 0
	for m in spec.members:
		total += int(m.n)
	s._unit0 = str(spec.members[0].unit) if not spec.members.is_empty() else ""
	s._shape = WarFormation.shape_for(s._unit0, false)
	var wide: Dictionary = spec.get("wide", {})
	if not wide.is_empty():
		s.wide_files = maxi(int(wide.files), 1)
		s.row0 = int(wide.get("row0", 0))
		s.seat0 = int(wide.get("seat0", 0))
		s.tight = true
	s._tmpl_n = total
	s._tmpl = s._layout(total)
	var k := 0
	for m in spec.members:
		for i in int(m.n):
			var p := s._spawn(m, tint, at + s._offset(k))
			if p != null:
				p.set_walk_phase(WarFormation.stagger(s._unit0, s._shape, total, k) if s.wide_files == 0 else s._stagger(s._tmpl[k]))  # a ripple down the ranks, not one stride
				s._hold(p, k)
				s._enter(p, k)
				s._members.append(p)
			k += 1
	s._started = s._members.size()
	if marks != null:
		marks.add_squad(s)
	return s


func _spawn(m: Dictionary, tint: Color, at: Vector2) -> Person:
	var crowd := _d.crowd
	var spot := at
	if crowd._grid != null:
		var w := crowd._grid.nearest_walkable(at)
		if w != Vector2.INF:
			spot = w
	var p := crowd.add_soldier(spot, _seeds)
	_outfit(p, m, tint)
	return p


## `p` is made a figure of `m` (a member row of the squad's spec): its stats, its looks, its role.
func _outfit(p: Person, m: Dictionary, tint: Color) -> void:
	var st: Dictionary = m.stats
	p.post_group = -1
	p.corps = Person.Corps.NONE
	p.side = side
	p.design_wanted = str(m.design)
	_last_look = WarRanks.look_for(index + 500, _dressed, _last_look)
	_dressed += 1
	p.cover_until = -1.0
	looks_new = true
	p.war_look = _last_look  # (one who wakes out of the ranks has his own: WarHost.wake)
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # no green fringe at the key's edge
	p.material = WarPalette.material()  # the one shared palette-key material (CW22): never one per figure
	p.tabard_tint = tint
	p.health = float(st.health)
	var reach := float(st.reach)
	p.fight_reach = reach if reach > 0.0 else Person.FIGHT_REACH
	p.fight_swing = float(st.swing)
	p.swing_carries = true  # (a look that finds him a nearer foe gives him no free blow)
	p.pace = float(st.pace)
	p.walk_speed = p._mind_speed()
	if bool(st.fearless):
		p.fearless_left = 1.0e9
	_blow[p] = float(st.blow)
	_role[p] = str(m.get("role", ""))
	_parts = _parts or _role[p] != ""
	_unit[p] = str(m.unit)
	_sight[p] = maxf(p.fight_reach + 2.0, SIGHT_MARCH) if p.fight_reach > 1.0 else SIGHT_MARCH
	match str(m.get("role", "")):
		"bearer":
			bearer = p
		"priest":
			priest = p
		"prophet":
			prophet = p
		"champion":
			champion = p
	var aura: Dictionary = st.get("aura", {})
	if not aura.is_empty():
		_auras.append([p, float(aura.r), float(aura.mult)])


## Set the squad's order: a point (Vector2), a thing with a ground_pos (a Person, the ram), or a Callable returning a point. A hold or a
## shoot stands at once where it is told; a march, a charge, a guard and a crew move the lead point on in step(). A broken squad keeps its flight
## and takes the order once it rallies.
func order(o: Order, at: Variant = Vector2.INF) -> void:
	if _broken and o != Order.ROUT:
		_saved_order = o
		_saved_target = at
		return
	if ride > 0.0 and o != Order.MARCH:
		_ride_ends()
	var was := current_order
	current_order = o
	target = at
	if o != Order.HOLD and o != Order.PRESS:
		face_to = Vector2.ZERO  # (sent on another errand it goes as any squad does; the director sets it again once it holds or presses in the line)
	if anchor.is_valid():
		follow_block()  # (CW4 A4: a block's member keeps his place in it; set on the block's point, his ranks stood there for a frame and sprang back)
	elif o == Order.HOLD or o == Order.SHOOT:
		var to := _point()
		var lead_to := to if to != Vector2.INF else centre()
		if not (o == was and lead_to.distance_squared_to(_lead) <= SAME_SPOT * SAME_SPOT):
			ranks_stand()
			ranks_let_go()  # (the lead is set down where he is told: the ranks walk after him; the same order again at the lead is no new order, I1)
		_lead = lead_to
		_road_anew()
	_look_in = 0.0  # (a press walks its lead the last of the way to its point in _advance: set down there, the squad's ranks sprang forward)


## When the squad looks next: on its own beat, one of the LOOK-long cycle's slots (CW4 A1). A look every LOOK from the last one let a loading hitch or a stage that ordered
## every squad at once put all 22 squads on the same frame for good (20-35 ms of foe scans in one frame, a 1% low of 28 ms): the beat spreads them over the cycle again.
func _next_look() -> float:
	var slot := fposmod(float(index) * 0.0173, LOOK)
	var next := (floorf((_look_clock - slot) / LOOK) + 1.0) * LOOK + slot
	return maxf(next - _look_clock, LOOK * 0.5)


## The next look comes in `seconds` (a battalion staggers its members' looks over a few frames after a block-wide order, so their figures do not all path in one frame).
func delay_look(seconds: float) -> void:
	_look_in = maxf(seconds, 0.0)


## Where the order points now (INF for none): a point as it is, a thing's ground_pos, a Callable's answer.
func _point() -> Vector2:
	if target is Vector2:
		return target
	if target is Callable:
		var c: Callable = target
		return c.call() if c.is_valid() else Vector2.INF
	if typeof(target) == TYPE_OBJECT and is_instance_valid(target) and "ground_pos" in target:  # (a wrecked ram is freed: `is` on a freed instance is an error)
		return target.ground_pos
	return Vector2.INF


func step(delta: float) -> void:
	if offstage:
		return
	clash.note(blows.x, blows.y, delta)
	_advance(delta)
	_turn_step(delta)
	if hazard_check.is_valid() and not anchor.is_valid():
		_hz_in -= delta
		if _hz_in <= 0.0:
			_hz_in = LOOK
			_hazard_look()
	if _parked > 0 or not _fading.is_empty():
		_come_on(delta)
	if ride > 0.0:
		_ride_wide = move_toward(_ride_wide, RIDE_CLOSE if max_files > 0 else 1.0, delta / RIDE_EASE_TIME)
	if _elbows_on():
		_elbows_step(delta)
	if anchor.is_valid() or hold_line or riding() or (_elbows_on() and not elbows.on):  # (CW3-3: a shield line keeps its figures on their slots as a block does, so a blow's shove is made good at once)
		_lock(delta)
	_look_clock += delta
	if not _rank_aim.is_empty():
		_rank_shots(delta)
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = _next_look()
		_look()
		blows = Vector2i(at_blows(), living())
	_drain_sends()
	_rest_step(delta)  # (after the look: who rested or woke at it is drawn so this frame)


## The lead point moves: along a march or a charge at the squad's slowest pace, to a guarded or crewed thing at once, else it stays. The formation turns
## to face the foe once it stands as a line, else the way it marches (_turn: walked or wheeled).
func _advance(delta: float) -> void:
	if anchor.is_valid():  # a battalion's member: its lead and facing are the block's
		_road = null
		_road_close = false
		follow_block()
		return
	if _shape == WarFormation.Shape.COLUMN or _road != null or _road_close or ride > 0.0:
		_keep_road()
	var from := _lead
	var to := _point()
	if halted and _halt_at != Vector2.INF and (current_order == Order.MARCH or current_order == Order.CHARGE):
		to = _halt_at  # (CW4 B2: held at a hazard's edge)
	var want := Vector2.ZERO
	var moved := 0.0
	match current_order:
		Order.MARCH, Order.CHARGE:
			if to != Vector2.INF and _lead.distance_to(to) > 0.05:
				var v := (to - _lead)
				want = v.normalized()
				var speed := ride if riding() else WarPace.lead_speed(_slowest(), _pace_scale, current_order, _rides(), v.length())
				moved = minf(speed * _step_share() * delta, v.length())
				if _elbows_on(true):
					moved = minf(moved, _elbow_left)
					_elbow_left -= moved
				_lead += want * moved
			_lead_speed = moved / delta if delta > 0.0 else 0.0
		Order.GUARD, Order.CREW:
			if to != Vector2.INF:
				moved = _lead.distance_to(to)
				_lead = to
			if delta > 0.0:
				var pace := moved / delta
				if current_order == Order.GUARD:
					pace = minf(pace, WarPace.gallop_speed(_slowest(), 1.0))  # (no led thing goes faster: more is a place that jerked, behind a host that turned, and nobody runs after that)
				_lead_speed = lerpf(_lead_speed, pace, minf(1.0, 6.0 * delta))  # (the thing's own step, a little smoothed: it moves in its own frames)
		Order.PRESS:
			if to != Vector2.INF and _lead != to:
				var left := _lead.distance_to(to)
				var pace := WarPace.march_speed(_slowest(), 1.0) if face_to == Vector2.ZERO else WarBattleLine.WALK * _slowest() * clampf(left / FACED_EASE, 0.35, 1.0)
				moved = minf(pace * (_step_share() if face_to == Vector2.ZERO else 1.0) * delta, left)  # (a company of our line follows its place, which the line moves for all of them together: it keeps the line's step while its men turn)
				_lead = _lead.move_toward(to, moved)
			_lead_speed = moved / delta if delta > 0.0 else 0.0
		_:
			_lead_speed = 0.0
	if _road != null:
		_follow_road(delta)
		return
	goes(_lead - from, _lead.distance_to(to) if to != Vector2.INF else 0.0, delta)
	var way := want
	if face_to != Vector2.ZERO and (current_order == Order.HOLD or current_order == Order.PRESS):
		want = face_to
	elif _shape != WarFormation.Shape.COLUMN and (_foe_dir != Vector2.ZERO or front_to != Vector2.ZERO) and (current_order == Order.MARCH or current_order == Order.CHARGE or current_order == Order.PRESS):
		want = _foe_dir if front_to == Vector2.ZERO else front_to
	if _elbows_on(true):
		want = -elbows.out
	want_front = want
	last_front.goes(moved, want != Vector2.ZERO and want == way)
	if _shape == WarFormation.Shape.COLUMN:
		last_front.forget()
	var keeps := last_front.keeps(want, delta) and _rests_between_turns()
	if want != Vector2.ZERO and not keeps and not (want == _faced_for and facing == _faced and (ranks == null or (ranks.size() == _box_n and ranks.layout == _box_layout))):
		_turn(want, delta)  # (also when its ranks have been laid out anew: rank_reach measures them at that step, not at the next turn)


# --- A road of its own (M5) ----------------------------------------------------

## A plain squad with ranks that marches in column goes along a road of its own, as a block in column does: laid straight behind it when it falls into column or is set down somewhere, or taken over from the block that let it
## go (take_road). Its ranks were a stiff grid behind the lead, which swung round with it at every bend. So does a mounted body on its ride, in its wedge.
func _keep_road() -> void:
	if (_shape != WarFormation.Shape.COLUMN and not riding()) or ranks == null:
		_road_close = false
		if _road != null:
			_road = null
			column_trail = Callable()
			column_back = Callable()
			column_straight = Callable()
	elif _road == null or _lead != _road_lead:
		var laid := WarBattalion.Trail.new()
		laid.lay(_lead, facing)
		take_road(laid)


## The lead has been set down: the road behind it starts anew there.
func _road_anew() -> void:
	if _road != null and _lead != _road_lead:
		_road.lay(_lead, facing)
		_road_lead = _lead


## The squad's lead stands on `road` from now on, at its near end, and its ranks follow it along that. `close`: it was on it in a block's column (_road_close).
func take_road(road: WarBattalion.Trail, close := false) -> void:
	_road = road
	_road_close = _road_close or close
	_road_lead = _lead
	column_trail = _road_points
	column_back = _road_back
	column_straight = _road.straight


## The road of its own it marches on now (null: it is on none).
func own_road() -> WarBattalion.Trail:
	return _road


func _road_points(backs: PackedFloat32Array) -> PackedVector2Array:
	return _road.points(_lead, backs) if _road != null else PackedVector2Array()


func _road_back() -> float:
	return 0.0


## The lead has gone on: the road goes with it, and the front swings to the way it runs there as a block's member's does in column (WarBattalion.SWING_RUN).
func _follow_road(delta: float) -> void:
	_road.follow(_lead)
	_road_lead = _lead
	_about = Vector2.ZERO
	last_front.forget()
	var d := _lead - _road.at(_lead, 0.5)
	want_front = d.normalized() if d.length_squared() > 0.0001 else facing
	var most := WarBattalion.SWING_RUN / maxf(front_reach(), 0.01) * delta
	facing = facing.rotated(clampf(facing.angle_to(want_front), -most, most))


# --- The ride of the last charge ------------------------------------------------

## Over 0 the squad rides (ride_on): on the march its lead goes at this speed, its fighters keep their places in the wedge as a block's do (_lock) and leave them for no foe, and the men drawn as ranks follow the
## road behind them. Any other order ends the ride.
var ride := 0.0
## Where the ride's road is narrow, from this x to that (the ford; ZERO: nowhere): there its places stand at RIDE_CLOSE of their width, drawn together and let out again over RIDE_EASE units. So they do on a bridge
## (max_files).
var ride_ford := Vector2.ZERO
const RIDE_CLOSE := 0.4
const RIDE_EASE := 3.0
const RIDE_EASE_TIME := 1.0
var _ride_wide := 1.0


## Room for horses (WarElbows; null: every squad but the knights of the last charge): on its charge the body keeps its wedge until it is at the foes; then each fighter has a place of his own before them or behind those who fight.
var elbows: WarElbows = null
var _elbow_left := INF  # how far its lead still goes, the foes being so near
const ELBOW_PULL := 2.4
const ELBOW_STAND := 0.3


## Whether it charges with room for its horses, and whether it fights so now.
func _elbows_on(fights := false) -> bool:
	return elbows != null and current_order == Order.CHARGE and not _broken and (elbows.on or not fights)


## One look of theirs: whether they are at the foes, and who stands where. `men` are its fighters who are not out of the ranks.
func _elbows_look(men: Array[Person], foes: Array[Person]) -> void:
	_elbow_left = INF
	var near := INF
	var lead_near := INF
	for q in foes:
		lead_near = minf(lead_near, q.ground_pos.distance_squared_to(_lead))
		for p in men:
			near = minf(near, q.ground_pos.distance_squared_to(p.ground_pos))
	var to := _point()
	var there := to != Vector2.INF and _lead.distance_to(to) <= 1.0  # (at the place they were sent to they seek who is left)
	if foes.is_empty() or men.is_empty() or (near > pow(WarElbows.LEAVE if elbows.on else WarElbows.ENGAGE, 2.0) and not there):
		if elbows.on:
			elbows.clear()
		return
	_elbow_left = maxf(sqrt(lead_near) - 1.0, 0.0)
	var ids := PackedInt64Array()
	var at := PackedVector2Array()
	for p in men:
		ids.append(p.get_instance_id())
		at.append(p.ground_pos)
	var foe_ids := PackedInt64Array()
	var foes_at := PackedVector2Array()
	var weights := PackedInt32Array()
	for q in foes:
		var weight := int(prefer.call(q)) if prefer.is_valid() else 0
		if weight >= SKIP_RANK:
			continue
		foe_ids.append(q.get_instance_id())
		foes_at.append(q.ground_pos)
		weights.append(weight)
	if foe_ids.is_empty():
		elbows.clear()
		return
	elbows.look(ids, at, foe_ids, foes_at, weights, elbows.out if elbows.on else -facing)  # (they strike the way they came, and their ranks stand as they came up)


## `p` goes to his place among them, or fights on it. False: he has none (they are not at the foes yet).
func _elbow_send(p: Person, blow: float, foes: Array[Person], others: Array[Person], gallop: float) -> bool:
	var id := p.get_instance_id()
	if not elbows.at.has(id):
		return false
	var spot: Vector2 = elbows.at[id]
	var foe := instance_from_id(int(elbows.foe[id])) as Person if elbows.foe.has(id) else null
	if foe == null or p.ground_pos.distance_to(foe.ground_pos) > BLOCKS:
		var barring := _in_the_way(p, others)
		if barring == null and foe == null:
			barring = _in_the_way(p, foes)
			if barring != null and p.ground_pos.distance_to(barring.ground_pos) > p.fight_reach + 0.1:
				barring = null  # (he waits for room)
		foe = barring if barring != null else foe
	_cap(p, WarPace.dress_cap(gallop))
	if foe != null and blow > 0.0 and (p.ground_pos.distance_to(spot) <= ELBOW_STAND or p.ground_pos.distance_to(foe.ground_pos) <= p.fight_reach):
		_note_on(p, foe)
		p.leash = {"at": spot, "r": ELBOW_STAND}
		if p.mind != Person.Mind.FIGHT or p.fight_target != foe:
			p.fight(foe, FIGHT_SECONDS, blow, Person.FightRule.TARGET_ONLY, SIGHT_MARCH)
		return true
	_unleash(p)
	if p.mind == Person.Mind.FIGHT:
		p.stop_fighting()
	var face := (foe.ground_pos - spot).normalized() if foe != null else -elbows.out
	if _straight_there(p, spot):
		p.post_straight(spot, face, p.ground_pos.distance_to(spot) > ELBOW_STAND)
	else:
		_queue_send(p, spot, true)
	return true


## Each step: who fights is drawn onto his place, and two who have come nearer than WarElbows.KEEP are drawn apart: one who is on his way goes round one who fights.
func _elbows_step(delta: float) -> void:
	var men: Array[Person] = []
	var at := PackedVector2Array()
	var stands := PackedByteArray()
	for p in _members:
		if not is_instance_valid(p) or p.state == DummyEnemy.State.DEAD or p.parked or p.held_by_god():
			continue
		men.append(p)
		var goal: Vector2 = elbows.at.get(p.get_instance_id(), p.ground_pos) if elbows.on else p.ground_pos
		var there := p.mind == Person.Mind.FIGHT or p.ground_pos.distance_to(goal) <= ELBOW_STAND
		stands.append(int(there or p.is_down()))
		at.append(p.ground_pos.move_toward(goal, ELBOW_PULL * delta) if there else p.ground_pos)
	for pass_ in 2:
		for i in men.size():
			for j in range(i + 1, men.size()):
				var off := at[j] - at[i]
				var d2 := off.length_squared()
				if d2 >= WarElbows.KEEP * WarElbows.KEEP:
					continue
				var d := sqrt(d2)
				var way := off / d if d > 0.01 else Vector2.from_angle(float(i) * 2.399963)
				var push := way * (WarElbows.KEEP - d)
				if stands[i] == stands[j]:
					at[i] -= push * 0.5
					at[j] += push * 0.5
				elif stands[i] == 1:
					at[j] += push + _round(way, men[j]) * push.length()
				else:
					at[i] += _round(way, men[i]) * push.length() - push
	for i in men.size():
		var p := men[i]
		var to := at[i] - p.ground_pos
		if to.length_squared() < 0.0004 or p._down_pending or p._down_left > 0.0 or p._getup_left > 0.0:
			continue
		var np := p.ground_pos + to.limit_length((ELBOW_PULL if stands[i] == 1 else ELBOW_PULL * 2.0) * delta)
		if not _straight_there(p, np):
			continue
		p.be_carried(np)
		p._sync_position()


## To which side of `way` (from one who stands to `p`, or back) `p` goes round him: the side his place is on.
func _round(way: Vector2, p: Person) -> Vector2:
	var side := Vector2(-way.y, way.x)
	return side * signf(side.dot(p.anchor - p.ground_pos))


## Whom the squad goes for (Callable(Person) -> bool; not set: every foe it sees). Any other foe it leaves alone, but for one who stands within BLOCKS of a man of it: that man strikes him. A squad that rides
## (riding()) goes for nobody: who stands so near before a rider, or has just struck him, is struck as he passes, and he rides on.
var goes_for := Callable()
const BLOCKS := 1.5


## The foes among `foes` whom the squad does not go for; `foes` keeps the others.
func _leave_alone(foes: Array[Person]) -> Array[Person]:
	var out: Array[Person] = []
	if not goes_for.is_valid():
		return out
	var kept := 0
	for q in foes:
		if goes_for.call(q):
			foes[kept] = q
			kept += 1
		else:
			out.append(q)
	foes.resize(kept)
	return out


## The nearest of `foes` who stands within BLOCKS of `p` (null: nobody); of a rider's (`rides`) only one before him, no more than half as far to the side, or the one who struck him last.
func _in_the_way(p: Person, foes: Array[Person], rides := false) -> Person:
	var best: Person = null
	var best_d := BLOCKS * BLOCKS
	var hitter: Object = p.struck_by.get_ref() if rides and p.struck_by != null and _d.crowd.clock() - p.struck_at <= THREAT_MEMORY else null
	for q in foes:
		var off := q.ground_pos - p.ground_pos
		var d := off.length_squared()
		if d > best_d or not q.is_alive() or (rides and q != hitter and (off.dot(facing) < 0.0 or absf(off.cross(facing)) > BLOCKS * 0.5)):
			continue
		best = q
		best_d = d
	return best


## The squad rides from now on at `speed` whenever it marches; `ford`: where its road is narrow (ride_ford).
func ride_on(speed: float, ford := Vector2.ZERO) -> void:
	ride = speed
	ride_ford = ford
	_ride_wide = 1.0


## Its ride is over for good, and it goes for every foe again (it came over to the other side).
func stop_riding() -> void:
	goes_for = Callable()
	elbows = null
	if ride > 0.0:
		_ride_ends()


## Whether it rides along its road now.
func riding() -> bool:
	return ride > 0.0 and current_order == Order.MARCH


## How wide its places stand at ground x `x` on the ride, as a share of their width.
func ride_width(x: float) -> float:
	if ride_ford == Vector2.ZERO:
		return _ride_wide
	return minf(_ride_wide, lerpf(RIDE_CLOSE, 1.0, clampf(maxf(ride_ford.x - x, x - ride_ford.y) / RIDE_EASE, 0.0, 1.0)))


## The ride is over: the ranks go from where they are on the road to their places behind the front.
func _ride_ends() -> void:
	var was := rank_points_now()
	ride = 0.0
	if ranks == null:
		return
	_keep_road()
	ranks_resync()
	if _shape == WarFormation.Shape.COLUMN:
		walk_from(was)
	else:
		_ranks_turn(was, _lead, 0.0, true)


## The squad's place has moved by `step_` in this frame and has `left` to go (a block's member is told by the block): one that goes another way than the squad faces, and not for a few steps only, has its men turn about and walk
## there (M3). A body in contact keeps its face to the foe.
func goes(step_: Vector2, left: float, delta: float) -> void:
	var far := step_.length()
	if far <= 0.05 * delta:
		_about_stood += delta
		if _about_stood >= ABOUT_STOOD:
			_about = Vector2.ZERO
			_about_went = 0.0
		return
	_about_stood = 0.0
	if absf(facing.angle_to(step_)) <= WarRanks.OWN_WAY or ranks == null or _shape == WarFormation.Shape.COLUMN or clash.on:
		_about = Vector2.ZERO
		_about_went = 0.0
		return
	_about_went += far
	if _about != Vector2.ZERO or left > ABOUT_FAR or _about_went > ABOUT_AFTER:
		_about = step_ / far


## Crusade War 4 (B2): one look at the hazards for a plain squad on the march: a hit holds the lead short of the edge and tells the director once.
func _hazard_look() -> void:
	var to := _point()
	if (current_order != Order.MARCH and current_order != Order.CHARGE) or to == Vector2.INF or _members.is_empty():
		clear_halt()
		return
	var hit := lip_probe(_lead, to, march_speed(), [self])
	if hit.is_empty():
		clear_halt()
		return
	_halt_at = hit.halt_at
	halted = true
	if int(hit.id) != _halt_id:
		_halt_id = int(hit.id)  # (another hazard took over the halt: it is told again)
		_halt_told = false
	if not _halt_told and _lead.distance_to(_halt_at) <= 0.15:  # (it tells the director once it stands there)
		_halt_told = true
		hazard_report(hit)


## The hazard the block's front meets in its next HALT_LOOK of travel toward `to` (a block passes its members as `squads`): the lead's ray and the rays of the outermost figures
## either side of it, each from the foremost figure's reach. {} for none, else the earliest hit plus `halt_at` (where the lead is to stand so that the front row stops HALT_GAP before
## the edge), `dir`, and `inside` (the lead already stands in the hazard). `hazards_live` false (the director: nothing on the field) returns at once.
func lip_probe(lead_: Vector2, to: Vector2, speed: float, squads: Array) -> Dictionary:
	if not hazards_live or not hazard_check.is_valid() or to == Vector2.INF:
		return {}
	var v := to - lead_
	var dist := v.length()
	if dist < 0.05:
		return {}
	var dir := v / dist
	var side := Vector2(-dir.y, dir.x)
	var look := maxf(speed * WarHazards.HALT_LOOK, WarHazards.HALT_GAP + 0.5)
	var front := 0.0
	var wing := 0.0
	for sq: WarSquad in squads:
		var ext := sq.front_extent(lead_, dir)
		front = maxf(front, ext.x)
		wing = maxf(wing, ext.y)
	var best := {}
	var best_off := 0.0
	var offs: Array[float] = [0.0]
	if wing > 0.3:
		offs.append(wing)
		offs.append(-wing)
	for off: float in offs:
		var a: Vector2 = lead_ + side * off + dir * front
		var hit: Dictionary = hazard_check.call(a, a + dir * minf(dist, look))
		if not hit.is_empty() and (best.is_empty() or float(hit.s) < float(best.s) - 1e-6):
			best = hit
			best_off = off
	if best.is_empty():
		return {}
	var stand: Vector2 = (best.enter as Vector2) - side * best_off - dir * (WarHazards.HALT_GAP + front)
	if (stand - lead_).dot(dir) < 0.0:
		stand = lead_  # (no step back: it stops where it is)
	best["halt_at"] = stand
	best["dir"] = dir
	best["inside"] = float(best.s) <= 0.0 and not (hazard_check.call(lead_, lead_) as Dictionary).is_empty()
	return best


## How far past `from` along `dir` the foremost living figure stands (x, 0 for none ahead, at most FRONT_ALLOW) and how far to either side of the line the widest stands (y, at most 4).
func front_extent(from: Vector2, dir: Vector2) -> Vector2:
	var front := 0.0
	var wing := 0.0
	var side := Vector2(-dir.y, dir.x)
	for p in _members:
		if is_instance_valid(p) and p.is_alive():
			var r: Vector2 = p.ground_pos - from
			front = maxf(front, r.dot(dir))
			wing = maxf(wing, absf(r.dot(side)))
	return Vector2(minf(front, FRONT_ALLOW), minf(wing, 4.0))


## The director took the squad off the hazard (a detour, a bridge): it marches again at once.
func clear_halt() -> void:
	halted = false
	_halt_told = false
	_halt_id = -1


## Crusade War 4 (I1): the squad's front has fallen into a hole that opened under it: its lead is set back to `to`, on firm ground at the side its living stand on, and it holds there.
func fall_back(to: Vector2) -> void:
	ranks_stand()
	ranks_let_go()
	_lead = to
	_halt_at = to
	_road_anew()


## Tells the director this squad (or its block) has halted at a hazard.
func hazard_report(hit: Dictionary) -> void:
	if _d != null and _d.has_method(&"on_lip"):
		_d.call(&"on_lip", self, hit)


## A block's figure within one slot of its slot is pulled onto it (a lerp, then exactly): the block moves as one rectangle, no figure drifts about its post. A figure in melee
## contact, one that has broken or one the god holds is left to himself.
## Queue figure `p`'s route to `to` (a figure queued twice keeps his newest): started by _drain_sends a few a frame.
func _queue_send(p: Person, to: Vector2, hurried: bool) -> void:
	if _send_at.has(p):
		_send_to[_send_at[p]] = [p, to, hurried]
		return
	_send_at[p] = _send_to.size()
	_send_to.append([p, to, hurried])


## Start up to SENDS_PER_STEP queued routes (a figure that died since is skipped).
func _drain_sends() -> void:
	if _send_to.is_empty():
		return
	var n := mini(SENDS_PER_STEP, _send_to.size())
	for i in n:
		var row: Array = _send_to[i]
		var p: Person = row[0] if is_instance_valid(row[0]) else null
		if p != null and p.is_alive() and not _waits_to_turn(p):
			p.send_to_post(row[1], false, bool(row[2]))
	_send_to = _send_to.slice(n)
	_send_at.clear()
	for i in _send_to.size():
		if is_instance_valid(_send_to[i][0]):
			_send_at[_send_to[i][0]] = i


## How many routes wait to be started (a test reads it).
func sends_waiting() -> int:
	return _send_to.size()


func _lock(delta: float) -> void:
	if current_order == Order.ROUT or _broken:
		return
	var k := minf(1.0, 14.0 * delta)
	_lane_walk = maxf(_lane_walk - delta, 0.0)
	if not _out.is_empty():
		_sync_ranks()
	# (CW4 A5: the frame's slot arithmetic of _slot_world, with what is the same for every figure read once: a block locks each of its figures every frame.)
	var across := Vector2(-facing.y, facing.x)
	var bent := not _bend.is_empty()
	var filed := false
	var rides := riding()
	var n_tmpl := _tmpl.size()
	for p in _members:
		if not is_instance_valid(p) or p.mind != Person.Mind.POST or p.state == DummyEnemy.State.DEAD or p.parked or p._down_pending or p._down_left > 0.0 or p._getup_left > 0.0:  # (a man at his post is never one the god holds: held_by_god() is other minds; one parked at the edge or at rest is not on the field)
			continue
		var s: int = _slot_of.get(p, -1)
		var i := out_place(p) if s < 0 else -1
		if s < 0 and i < 0:
			continue
		var slot: Vector2
		if s < 0:
			slot = ranks.pos[i]
		elif s >= n_tmpl:
			slot = _lead
		else:
			var back: float = _tmpl[s].y
			if bent:
				if not filed:
					_index()  # (once, where _offset would first have asked)
					filed = true
				back += float(_bend.get(_files[s], 0.0))
			slot = _lead + (across * _tmpl[s].x - facing * back)
			if rides:
				slot -= across * _tmpl[s].x * (1.0 - ride_width(slot.x))
		var d := p.ground_pos.distance_to(slot)
		if d >= LOCK_REACH:
			continue
		var turner: Variant = _turn_go.get(p.get_instance_id()) if not _turn_go.is_empty() else null
		if turner != null and (float(turner.x) >= 0.0 or (d >= TURN_NEAR and _turn_left > _turn_span + TURN_WAIT)):
			continue  # (he waits for his moment, or walks to his place in the new front by himself; one who should long be there, held up by a wall's corner, is taken along as a man of a block always is)
		var np := slot if d < 0.06 else p.ground_pos.lerp(slot, k)
		if turner != null:
			np = p.ground_pos.move_toward(slot, float(turner.y) * delta)
			p.show_walk(LOOK)
		if _lane_walk > 0.0 and d >= 0.06:
			np = p.ground_pos.move_toward(np, WarRanks.STEP_PACE * delta)
			p.show_walk(LOOK)
		if hazards_live and hazard_check.is_valid() and not (hazard_check.call(np, np) as Dictionary).is_empty():
			continue  # (CW4 B2: never onto ground inside a pit, a crack or fire: he holds at the lip)
		if d > LOCK_JUMP and turner == null:  # only a real jump is a warp: the audit still sees a locked figure's pace
			p.warps += 1
		if np != p.ground_pos:  # (most men of a body stand on their places already)
			p.be_carried(np)
		p.held_on_post()
		p._sync_position()
		if turner != null:
			p.post_straight(np, facing, true)  # (his own feet rest meanwhile)


## The facing wheels toward `want` at TURN_RATE (slower for a squad that carries ranks: wheel_rate of its farthest rank). A turn of TURN_WALK or more is walked instead (_face_anew), when the squad can;
## while its men are on their way, one of TURN_AGAIN or more.
func _turn(want: Vector2, delta: float) -> void:
	_faced_for = Vector2.INF
	var diff := facing.angle_to(want)
	var rate := wheel_rate(rank_reach(Vector2.ZERO)) if carries_ranks() else TURN_RATE
	if face_to != Vector2.ZERO and current_order == Order.PRESS:
		rate = minf(TURN_RATE, FACED_WHEEL / maxf(maxf(rank_reach(Vector2.ZERO), front_reach()), 0.01))
	if absf(diff) >= TURN_WALK and carries_ranks() and turn_ready():
		if not _turning or absf(diff) >= TURN_AGAIN:
			_face_anew(want.normalized(), absf(diff) / rate)
		return
	if _turning and absf(diff) < TURN_WALK:
		return  # (it dresses its front when its men have come to their places: eased round now, those who stand already would be drawn along backwards)
	last_front.eases(facing, diff)
	var step := clampf(diff, -rate * delta, rate * delta)
	var was := facing
	facing = facing.rotated(step)
	if step == diff and facing == was:  # (what is left of the way is less than the last digit: another call would turn it no further)
		_faced_for = want
		_faced = facing


## What the squad was last told to face when it faced it to the last digit (INF: it did not), and its facing then: most squads, most of the time, and nothing is worked out for them (_advance).
var _faced_for := Vector2.INF
var _faced := Vector2.INF


## Whether the squad keeps its front for TURN_BACK before it goes back to the last one: not in contact, and none of those who turn as they always did (turn_stops: a loose mob of Halcyon's, the riders).
func _rests_between_turns() -> bool:
	return not clash.on and not (loose and side == SIDE_HALCYON) and _unit0 != WarUnits.H10


# --- A turn is walked (marching and turning like men, M2 to M4) ----------------

## Whether the squad's men are still on their way to their places in a new front, more than a few of them.
func turning() -> bool:
	return _turning


## Whether figure `p` stands and waits for his moment to walk to his place in the new front.
func _waits_to_turn(p: Person) -> bool:
	return not _turn_go.is_empty() and (_turn_go.get(p.get_instance_id(), Vector2(-1.0, 0.0)) as Vector2).x >= 0.0


func _step_share() -> float:
	return HALF_STEP if _turning else 1.0


## Whether the squad's men may walk to a new front now: it stands abreast, all its fighters on the map and in its hands, and it is not in contact (M8: a body in contact wheels as ever). A loose mob of Halcyon's and the
## riders turn as they always did.
func turn_ready() -> bool:
	return turn_stops() == &""


## Why the squad's men may not walk to a new front now (turn_ready), &"" when they may. A block asks `in_block`: whether it is in contact is its own to say (WarBattalion._turn_stops).
func turn_stops(in_block := false) -> StringName:
	if _shape == WarFormation.Shape.COLUMN or riding():
		return &"column"
	if figures_coming():  # (ranks who are still beyond the map's edge walk to their new places there, unseen)
		return &"coming"
	if _broken:
		return &"broken"
	if loose and side == SIDE_HALCYON:
		return &"mob"
	if _unit0 == WarUnits.H10:
		return &"rider"
	if ranks != null and ranks.detached():
		return &"detached"
	return &"fights" if clash.on and not in_block else &""


## Whether so many men at blows of so many living fighters make a contact.
static func in_contact(fights: int, fighters: int) -> bool:
	return fights > 0 and float(fights) >= CONTACT_SHARE * float(fighters) - 0.001


## The squad faces `want` from now on, `seconds` being the time it took to wheel there. One that chooses its own ground turns round the end man of its front row on the side it turns to (M3): its lead moves so that his
## place stays where it is. Any other keeps the lead it is given, and so does one of whom any man fights: a body does not shift its ground before a foe. One with ranks still beyond the map's edge neither shifts nor waits for
## its men at the half step: it has its hour on the road.
func _face_anew(want: Vector2, seconds: float) -> void:
	var was := turn_begin()
	var pivot := _lead
	if side == SIDE_HALCYON and face_to == Vector2.ZERO and front_to == Vector2.ZERO and fighting() == 0 and not _coming:
		var end := front_end(signf(facing.angle_to(want)))
		var stays := _lead + in_world(end, facing)
		if lead_may_turn(_lead, stays - in_world(end, want), current_order, _point(), halted) and faces_after(stays - in_world(end, want), want, [self]):
			pivot = stays
			_lead = stays - in_world(end, want)
	last_front.left(facing)
	facing = want
	turn_walk(was, pivot, seconds, _coming)


## A place in a body's frame (x across, y back) as an offset in the world, for the way it faces.
static func in_world(l: Vector2, face: Vector2) -> Vector2:
	return Vector2(-face.y, face.x) * l.x - face * l.y


## The place in the frame of the end man of the front row on side `s` (1: the squad's right, -1: its left).
func front_end(s: float) -> Vector2:
	var all := _tmpl.duplicate()
	if ranks != null:
		for i in ranks.size():
			if ranks.is_living(i):
				all.append(ranks.local[i])
	var front := INF
	for v in all:
		front = minf(front, v.y)
	var end := Vector2.ZERO
	var most := -INF
	for v in all:
		if v.y <= front + 0.1 and v.x * s > most:
			most = v.x * s
			end = v
	return end


## Whether a turning body's lead may go from `from` to `to`, so that it turns round its end man, on order `o` to `goal`: it is on its way somewhere (a body that holds, or stands at the point it presses, would only have to
## walk back), the ground there is open and on the field with no hazard on the way, and its goal does not come to lie another way.
func lead_may_turn(from: Vector2, to: Vector2, o: int, goal: Vector2, halted_: bool) -> bool:
	if (o != Order.MARCH and o != Order.CHARGE and o != Order.PRESS) or halted_ or not WarField.MAP.has_point(to):
		return false
	if goal != Vector2.INF:
		if from.distance_to(goal) <= from.distance_to(to) * 2.0 or absf(from.direction_to(goal).angle_to(to.direction_to(goal))) >= TURN_WALK:
			return false
	var grid: WalkGrid = _d.crowd._grid if _d != null and _d.crowd != null else null
	if grid != null and not grid.open_ground(to) and grid.open_ground(from):
		return false
	return not hazards_live or not hazard_check.is_valid() or (hazard_check.call(from, to) as Dictionary).is_empty()


## Whether a body of `squads` that faces `want` from a lead at `to` still has the foes it sees before it, less than TURN_WALK off its front. Turned round its end man a wide body leaves a foe near its flank beside it, and
## would have to turn again, and again: it turns round its lead.
static func faces_after(to: Vector2, want: Vector2, squads: Array) -> bool:
	var seen := Vector2.ZERO
	for sq: WarSquad in squads:
		if sq._foe_dir != Vector2.ZERO and sq._foe_at != Vector2.INF:
			seen += to.direction_to(sq._foe_at)
	return seen == Vector2.ZERO or absf(want.angle_to(seen)) < TURN_WALK


## Before the squad's front or lead is set anew for a walked turn: whoever rests stands up, and the answer is where each rank stands (turn_walk).
func turn_begin() -> PackedVector2Array:
	wake_all_rest()
	return rank_points_now()


## The squad's front and lead have been set anew, `was` is what turn_begin() answered: every man walks from where he stands to his place, rank and fighter by the same rules, each after his wait (WarRanks.wait_of, by his
## distance from `pivot`) and at his own pace, so that the last is there in TURN_SPAN times `seconds`. A fighter goes no faster than one who closes a gap (WarPace.dress_cap): his speed is not the turn's to raise.
## `forming`: the body forms abreast out of a column. Its men walk in the same way, each in his own time, the ranks at their own step and the fighters as fast as they may (MA-8), and the body does not wait for them at the half step, as it never did.
func turn_walk(was: PackedVector2Array, pivot: Vector2, seconds: float, forming := false) -> void:
	var span := seconds * TURN_SPAN
	if not forming:
		_turning = true
		_turn_span = span
		_turn_left = span * 2.0 + TURN_WAIT + 0.5
	_ranks_turn(was, pivot, span, forming)
	var most := _turn_most()
	var longest := 0.0
	for p in _members:
		if not is_instance_valid(p) or not p.is_alive() or p.parked or p.is_down() or flees(p) or held(p):
			continue
		var id := p.get_instance_id()
		var slot := slot_of(p)
		var far := p.ground_pos.distance_to(slot) if slot != Vector2.INF else 0.0
		if far <= TURN_THERE:
			_turn_go.erase(id)
			continue
		var i := out_place(p)
		var k: int = i if i >= 0 else int(_slot_of[p])
		var wait := WarRanks.wait_of(k, p.ground_pos.distance_to(pivot))
		var pace := clampf(maxf(WarRanks.STEP_PACE * WarRanks.pace_of(k), far / maxf(span - wait, 0.1)), WarPace.DRESS_MIN, most)
		longest = maxf(longest, wait + far / pace)
		if p.mind == Person.Mind.FIGHT:
			_turn_go[id] = Vector2(-1.0, pace)  # (he fights on where he is, and comes after)
			continue
		var starts := _look_clock + wait
		if _turn_go.has(id):
			starts = maxf(minf(starts, (_turn_go[id] as Vector2).x), -1.0)  # (he is on his way already, or waits for his moment; whether his new way is open is yet to be asked)
		_turn_go[id] = Vector2(starts, pace)
		if starts >= 0.0:
			p.post_straight(p.ground_pos, p.ground_pos.direction_to(slot))  # (he stands, facing the way he is to go, until it is his turn, as the ranks do)
	if forming:  # (the body has no time of its own for it: its fighters have as long as the longest way of one of them takes, and none is taken along before that, _lock)
		_turn_span = maxf(_turn_span, longest) if _turning else longest
		_turn_left = maxf(_turn_left, _turn_span * 2.0 + TURN_WAIT + 0.5)


## The ranks' part of a walked turn (turn_walk), `span` being the time their last man has for it.
func _ranks_turn(was: PackedVector2Array, pivot: Vector2, span: float, forming: bool) -> void:
	if ranks == null or was.size() != ranks.size():
		return
	var limit := ranks.run_max
	ranks.run_max = 0.0  # (as in walk_from: their new places are asked for, not walked to)
	if rank_layer != null:
		rank_layer.resync()
		rank_layer.sync_geometry()
	ranks.set_frame(_lead, facing)  # (the new places are first asked for in turn_from, which must know how each man stood before)
	ranks.turn_time = span
	ranks.turn_from(was, pivot, forming)
	ranks.run_max = limit
	if rank_layer != null:
		rank_layer.mark_dirty()


## Fighter `p` of a turn, at `pace`, goes to his place `slot` straight, as the ranks beside him go, when the way there is open; false when he must go by a route.
func _walks_straight(p: Person, slot: Vector2, pace: float) -> bool:
	var open := _straight_there(p, slot)
	_turn_go[p.get_instance_id()] = Vector2(GOES_STRAIGHT if open else -1.0, pace)
	if open and p.ground_pos.distance_to(slot) >= TURN_NEAR:
		p.post_straight(slot, facing, true)
	return open


## The fastest a fighter walks to his place in a new front: as one who closes a gap.
func _turn_most() -> float:
	if _rides():
		return WarPace.dress_cap(WarPace.gallop_speed(_slowest(), 1.0))
	return maxf(WarPace.DRESS_MIN, WarPace.march_speed(_slowest(), 1.0) * (WarPace.DRESS_CAP + WarPace.CLOSE_GAIN * WarPace.CLOSE_MAX))


## The body charges on and has come into contact on its way to a new front: its fighters are led by their places again and go with it, as in any charge (MA-14). A leash round where each stood would hold them at the first foes
## they met while the body goes on without them.
func charge_on() -> void:
	_turn_go.clear()
	_turning = false


## The turn goes on: each fighter sets off when his wait is over (one who has met a foe goes on when he is done with him), and who has come to his place, runs or has gone is of it no more. The squad waits for its last men no longer once TURN_HOME of its living are in their
## places, when it breaks, or when the time is long past.
func _turn_step(delta: float) -> void:
	if not _turning and _turn_go.is_empty():
		return
	_turn_left -= delta
	if clash.on and current_order == Order.CHARGE and not anchor.is_valid():
		charge_on()
	if _turn_left <= 0.0 or _broken or current_order == Order.ROUT or current_order == Order.GUARD or current_order == Order.CREW:
		_turning = false
		_turn_go.clear()
		return
	var there := TURN_THERE if anchor.is_valid() or hold_line else TURN_NEAR  # (nobody draws the men of any other squad onto their places)
	var seen := false
	if not _turn_go.is_empty():
		var across := Vector2(-facing.y, facing.x)
		var n_plain := _tmpl.size() if _bend.is_empty() else 0
		for p in _members:
			if not is_instance_valid(p):
				continue
			var id := p.get_instance_id()
			var row: Variant = _turn_go.get(id)
			if row == null:
				continue
			var go: Vector2 = row
			var dead := p.state == DummyEnemy.State.DEAD
			var stands := p.mind == Person.Mind.POST
			var s: int = _slot_of.get(p, -1)
			if go.x > _look_clock and stands and not dead and s >= 0:
				seen = true  # (he waits for his moment, and he has a place: where it is matters to no one yet)
				continue
			var slot := _lead + (across * _tmpl[s].x - facing * _tmpl[s].y) if s >= 0 and s < n_plain else slot_of(p)
			var fights := p.mind == Person.Mind.FIGHT
			if dead or not (stands or fights) or slot == Vector2.INF or (go.x < 0.0 and p.ground_pos.distance_to(slot) <= there):
				_turn_go.erase(id)
				continue
			seen = true
			if fights:
				_turn_go[id] = Vector2(-1.0, go.y)
				continue
			if go.x >= 0.0 and _look_clock >= go.x:
				_cap(p, go.y)
				if not _walks_straight(p, slot, go.y):
					_queue_send(p, slot, true)
			elif go.x == GOES_STRAIGHT and p._path.is_empty() and p.ground_pos.distance_to(slot) >= TURN_NEAR:  # (his place goes on with the body: he keeps walking to where it is now. Whether the way is open is asked again at every look)
				p.post_straight(slot, facing, true)
		if not seen:
			_turn_go.clear()
	if _turning:
		var n := turn_count()
		_turning = float(n.x) < TURN_HOME * float(n.y)


## Its living as a turn counts them: x of them are not on their way to a place in the new front, y there are in all.
func turn_count() -> Vector2i:
	var there := 0
	var all := 0
	var none := _turn_go.is_empty()
	for p in _members:
		if is_instance_valid(p) and p.state != DummyEnemy.State.DEAD:
			all += 1
			if none or p.mind == Person.Mind.FIGHT or not _turn_go.has(p.get_instance_id()):
				there += 1
	if ranks != null:
		there += ranks.count_alive() - ranks.turning_count()
		all += ranks.count_alive()
	return Vector2i(there, all)


func _slowest() -> float:
	var pace := 99.0
	for p in _members:
		if is_instance_valid(p):
			pace = minf(pace, p.pace)
	return pace if pace < 99.0 else rank_pace


## The dead among its figures go to its list of the fallen (take_fallen) and leave its books: at each look, and before the director lets the squad go (CrusadeDirector._book_fallen).
func reap() -> void:
	var live: Array[Person] = []
	var freed := false
	for p in _members:
		if is_instance_valid(p) and p.is_alive():
			live.append(p)
			continue
		if is_instance_valid(p):
			_fallen.append({"unit": _unit.get(p, ""), "role": _role.get(p, ""), "named_id": int(named.get(p, -1)), "id": p.get_instance_id()})
			_roll.erase(p.get_instance_id())
			_note_hole(p)
		else:
			freed = true
		_role.erase(p)  # (the books keyed by the figure let him go, freed or not)
		_unit.erase(p)
		named.erase(p)
	_members = live
	if freed:
		_reap_freed()
		if not _rest_man.is_empty():
			_reap_rest()
	if _members.is_empty():
		_fled = 0


## One look: reap the fallen, count the fled, pick the shape, dress the ranks, then each figure fights or takes its slot.
func _look() -> void:
	credit_kills()
	_rank_box = rank_box_now()
	reap()
	_coming = offstage or _parked > 0 or (ranks != null and ranks.veil_x > -INF and _ranks_veiled() > 0)
	if _parked == 0:  # (a squad still coming on fills no place: its men beyond the edge keep theirs)
		if wide_files > 0:
			_fill_files()
		elif not _holes.is_empty():
			_fill_holes()
	_fled = 0
	if _members.is_empty():
		return
	if stationed:
		for p in _members:
			if p.mind == Person.Mind.PANIC or p.mind == Person.Mind.FLEE or p.mind == Person.Mind.CONFUSED:
				_fled += 1
		return
	if perched:
		_look_perched()
		return
	var foes: Array[Person] = []
	var scan := _spread() + (SIGHT_CHARGE if current_order == Order.CHARGE else FORM_LEAVE)
	var at := centre()
	if current_order != Order.ROUT and _d != null and _d.crowd != null and _d.crowd._field != null:
		foes = _foes_within(at, scan)
	var others := _leave_alone(foes)
	var active: Array[Person] = []
	var lying: Array[Person] = []  # (A6: the front at rest: they keep their slots, and the look sends them nowhere)
	var away := {}  # (the rank places whose men run or are held: the files close up past them)
	for p in _members:
		if p.parked:
			if not _rest_at.is_empty() and _rest_at.has(p.get_instance_id()):
				lying.append(p)
			continue  # (still beyond the map's edge)
		if flees(p):
			_fled += 1  # (Discord's confusion counts as flight: half a death, until it wears off, spec 8)
			_note_away(p, away)
			_cap(p, INF)
			_unleash(p)
			continue
		if held(p):
			p.rides_on = false
			_note_away(p, away)
			_cap(p, INF)
			_unleash(p)
			continue  # a whisper's order (the attack order on a crusader foe) is the god's: the squad does not take him back
		active.append(p)
	if ranks != null:
		ranks.set_away(away)
	_judge_break()
	_pick_shape(foes, at)
	var dressed := active
	if not lying.is_empty():
		dressed = active.duplicate()
		dressed.append_array(lying)
	if _parked > 0:
		pass  # (the slots stand as they are until the last figure is on the map: one beyond it keeps his)
	elif _out.is_empty():
		_dress(dressed)
	else:
		_sync_ranks()
		var front: Array[Person] = []
		for p in dressed:
			if not _out.has(p.get_instance_id()):
				front.append(p)
		_dress(front)  # (those who are out of the ranks take no slot of the front: their own places wait for them)
	_update_bend(active, foes)
	_see(foes)
	var behind := 0.0
	var n_ring := active.size()
	var slots := PackedVector2Array()  # (where each stands now: nothing below moves a slot)
	for k in n_ring:
		slots.append(_slot_pos(active[k], k, n_ring))
	if hold_line or loose:
		_see_near(slots, active)
	var roomy := _elbows_on()
	if roomy:
		var riders: Array[Person] = []
		for p in active:
			if out_place(p) < 0:
				riders.append(p)
		_elbows_look(riders, foes)
	var me := get_instance_id()
	var k_ring := 0
	var march := march_speed()  # (CW3-2: the caps below are made from the squad's march speed, its lead's speed now and, for riders, its gallop)
	var gallop := WarPace.gallop_speed(_slowest(), _pace_scale) if _rides() else 0.0
	var rides := riding()
	if rides:
		gallop = maxf(gallop, ride)
	for p in active:
		p.blow_scale = aura(p)
		p.rides_on = rides
		if current_order == Order.MARCH:
			if not is_equal_approx(float(p.pace_holds.get(me, 1.0)), FIGURE_STEP):
				p.hold_pace(me, FIGURE_STEP)  # the whole column steps at one pace, the lead's
		elif p.pace_holds.has(me):
			p.free_pace(me)
		var slot := slots[k_ring]
		k_ring += 1
		if current_order == Order.ROUT:
			_cap(p, WarPace.rout_speed(gallop if gallop > 0.0 else march))
			_unleash(p)
			_run(p, slot)
			continue
		behind += p.ground_pos.distance_to(slot)
		var blow: float = _blow.get(p, 0.0)
		var foe: Person = null
		var lash := _leash_for(p)  # (CW3-4: -1 for a figure that is not tethered; else how far from his slot he may go)
		var turner: Variant = _turn_go.get(p.get_instance_id()) if not _turn_go.is_empty() else null
		if lash >= 0.0 and turner != null:
			lash = maxf(lash, LEASH_FIGHT)  # (on his way to a new front he fights where he is met, whatever row he is of; the leash stays where the fight began, so he follows nobody)
			p.leash = {"at": p.ground_pos if p.mind != Person.Mind.FIGHT or p.leash.is_empty() else p.leash.at, "r": lash}
		elif lash >= 0.0:
			p.leash = {"at": slot, "r": lash}
		elif not p.leash.is_empty():
			p.leash = {}
		if roomy:
			if out_place(p) < 0 and _elbow_send(p, blow, foes, others, gallop):
				continue
			if blow > 0.0:  # (in the wedge, or a man of the ranks: he keeps his place, and strikes who is at his blade)
				foe = _in_the_way(p, others)
				foe = foe if foe != null else _in_the_way(p, foes)
				if foe != null and p.ground_pos.distance_to(foe.ground_pos) <= p.fight_reach + 0.1:
					p.leash = {"at": p.ground_pos, "r": 0.0}
				else:
					foe = null
		elif blow > 0.0 and not passive and not rides:
			var astray := face_to != Vector2.ZERO and lash >= 0.0 and p.ground_pos.distance_to(slot) > lash + ASTRAY  # (a man of a company who was carried off goes to his place in the line first)
			var may := not astray and _may_engage(p, foes)
			if turner != null and lash >= 0.0:
				foe = _met_on_the_way(p, foes, lash, may)
			elif may:
				foe = _nearest(p, foes, slot, lash + p.fight_reach if lash >= 0.0 else -1.0)
			elif hold_line:
				var threats := _threats(p, foes)  # (CW3 fix wave: a row behind the fighting ones still strikes back at a foe at his own blade who came from behind or the flank, or who has just hit him)
				if not threats.is_empty():
					foe = _nearest(p, threats, slot, lash + p.fight_reach if lash >= 0.0 else -1.0)
			if foe == null and turner != null and lash < 0.0:
				var met := _threats(p, foes)  # (M8: a foe at his blade comes before his place, whichever side he stands on)
				if not met.is_empty():
					foe = _nearest(p, met)
			if not others.is_empty() and (foe == null or p.ground_pos.distance_to(foe.ground_pos) > BLOCKS):
				var barring := _in_the_way(p, others)
				foe = barring if barring != null else foe
		elif rides and blow > 0.0 and p.swing_rest() <= 0.0:
			var by := _in_the_way(p, foes, true)
			by = by if by != null else _in_the_way(p, others, true)
			if by != null:
				p.strike_by(by, blow)
		if foe != null:
			if not _rank_aim.is_empty():
				_rank_aim.erase(p.get_instance_id())
			_note_on(p, foe)
			_cap(p, WarPace.dress_cap(gallop) if gallop > 0.0 else WarPace.contact_cap(march))
			if p.mind != Person.Mind.FIGHT or p.fight_target != foe:
				p.fight(foe, FIGHT_SECONDS, blow, Person.FightRule.TARGET_ONLY, maxf(_sight_for(p), SIGHT_SHOOTER if foe.fight_reach > 3.0 and p.fight_reach < 3.0 else 0.0))
			continue
		if p.mind == Person.Mind.FIGHT:
			p.stop_fighting()
		if p.fight_reach > 1.0:
			_aim_at_ranks(p, blow)
		if turner != null and _waits_to_turn(p):
			continue  # (he has yet to set off: _turn_step sends him)
		if turner != null:
			_cap(p, float(turner.y))
			if _walks_straight(p, slot, float(turner.y)):
				continue  # (a route planned anew at every look leads back to the cell behind him)
			if p.mind == Person.Mind.POST and p._path.is_empty() and p.ground_pos.distance_to(slot) >= TURN_NEAR:
				if float(turner.x) == GOES_STRAIGHT:
					p.post_straight(p.ground_pos, facing)  # (his straight way has just been closed: he stands until his route begins, and takes no step more toward a fire)
				_queue_send(p, slot, true)  # (his route is spent, or has yet to begin: he does not walk on without one)
				continue
		elif gallop > 0.0:
			_cap(p, WarPace.dress_cap(gallop))
		elif current_order == Order.CREW:
			_cap(p, WarPace.crew_cap(_lead_speed, DummyEnemy.WALK_SPEED * p.pace, p.ground_pos.distance_to(_lead)))
		else:
			var with := maxf(_lead_speed, march) if face_to != Vector2.ZERO else _lead_speed  # (a man left behind by his company makes up the way when it stands too)
			_cap(p, WarPace.dress_cap(with, march, p.ground_pos.distance_to(slot)))
		var aim := slot + (_ahead() * MARCH_LEAD if current_order == Order.MARCH else Vector2.ZERO)  # a figure stops short of its post: aim a step ahead of a moving slot
		if not _out.is_empty() and out_place(p) >= 0 and _off_the_grid(p, aim):
			p.post_straight(aim, facing, current_order == Order.CHARGE or p.ground_pos.distance_to(slot) > CATCH_UP)
			continue
		var off := p.anchor.distance_to(aim)
		if p.mind != Person.Mind.POST or off > (0.15 if current_order == Order.MARCH else 0.6):
			var hurried: bool = current_order == Order.CHARGE or rides or p.ground_pos.distance_to(slot) > CATCH_UP
			if p.mind == Person.Mind.POST and p.nudge_post(aim):  # (CW3-2: a slot that moved a little moves the route's last point; a new route starts at the cell behind him, and a figure no longer sprints to make that up)
				p.hurrying = hurried
			else:
				_queue_send(p, aim, hurried)
		if p.mind == Person.Mind.POST and (anchor.is_valid() or tight or rides or (not _out.is_empty() and out_place(p) >= 0)):
			p.stand_face = facing  # a block's figure stands on its spot facing the block's way, never shifting about (and so does a man out of the ranks, among ranks who stand still)
	_look_done()
	_pace_scale = 1.0
	if not active.is_empty() and current_order == Order.MARCH and not _turning and not rides:  # (a turning squad goes at the half step already)
		var mean := behind / float(active.size())  # (A6: the awake only: a man at rest stands on his slot, and the lead waits for the front as it did with every man awake)
		if mean > HOLD_BACK_AT:  # the lead waits for the ranks to dress: down to HOLD_BACK of its pace at 0.8 units of mean slot error
			_pace_scale = lerpf(1.0, HOLD_BACK, clampf((mean - HOLD_BACK_AT) / 0.5, 0.0, 1.0))
	if rests or not _rest_at.is_empty():
		_rest_look(active, lying, foes)


## The living of the other side within `r` of `at`, in the open and on their feet, in the field's order. The war's own look wakes nobody (EnemyField.fighters_in_radius): a rank within reach is shot at as a rank.
## (One pass over the field, and nobody of ours is listed first to be left out after: every squad asks this at every look.)
func _foes_within(at: Vector2, r: float) -> Array[Person]:
	var out: Array[Person] = []
	var r2 := r * r
	var all: Array[DummyEnemy] = _d.crowd._field._enemies  # (typed: every question to each of them is a direct one)
	for e in all:
		if not is_instance_valid(e) or e.ground_pos.distance_squared_to(at) > r2:
			continue
		var q := e as Person
		if q != null and q.side != side and q.side != 0 and q.state != DummyEnemy.State.DEAD and not q.inside and not (q._down_pending or q._down_left > 0.0 or q._getup_left > 0.0):  # (is_alive() and is_down(), written out)
			out.append(q)
	return out


## A perched squad's look: the figures stay where they were set down (pace held at nothing, no goal, no path) and each picks a foe within his own sight and shoots or strikes it.
func _look_perched() -> void:
	var id := get_instance_id()
	var at := centre()
	var far := 0.0
	var reach := 0.0
	for p in _members:
		far = maxf(far, p.ground_pos.distance_to(at))
		reach = maxf(reach, p.fight_reach)
	var foes: Array[Person] = []
	if _d != null and _d.crowd != null and _d.crowd._field != null:
		foes = _foes_within(at, far + reach + 1.0)
	_see(foes)
	for p in _members:
		if p.mind == Person.Mind.PANIC or p.mind == Person.Mind.FLEE or p.mind == Person.Mind.CONFUSED:
			_fled += 1
			continue
		if p.is_down() or p.held_by_god() or p.whisper_held():
			continue
		if not p.pace_holds.has(id):
			p.hold_pace(id, 0.0)
			p.post = p.ground_pos  # (a fight's end sends him back to his post: it is where he stands)
		p.blow_scale = aura(p)
		var blow: float = _blow.get(p, 0.0)
		var foe: Person = null
		if blow > 0.0 and not passive:
			foe = _nearest(p, foes)
		if foe != null:
			if not _rank_aim.is_empty():
				_rank_aim.erase(p.get_instance_id())
			_note_on(p, foe)
			if p.mind != Person.Mind.FIGHT or p.fight_target != foe:
				p.fight(foe, FIGHT_SECONDS, blow, Person.FightRule.TARGET_ONLY, _sight_for(p))
			continue
		if p.mind == Person.Mind.FIGHT:
			p.stop_fighting()
		if p.fight_reach > 1.0:
			_aim_at_ranks(p, blow)  # (CW4: no fighter in reach: the wall's archers shoot the host's ranks)
		if p.mind != Person.Mind.HOLD:
			p.hold_ground()
	_look_done()


## Whether no figure can walk to `aim`, or from where `p` stands: the ranks stand and march where the camp's tents are and off the map's edge. A man out of them goes there as they do, straight
## (Person.post_straight); sent by a route he would end on the nearest open cell, with everyone else whose place is closed. Ground a pit or a crack has closed is none of it: straight on would be into the hole
## (or off a bridge's side), so he goes by a route there.
func _off_the_grid(p: Person, aim: Vector2) -> bool:
	if p.grid == null or (p.grid.open_ground(aim) and p.grid.open_ground(p.ground_pos)):
		return false
	return not hazards_live or not hazard_check.is_valid() or (hazard_check.call(p.ground_pos, aim) as Dictionary).is_empty()


## Whether `p` can walk to `aim` in a straight line, as the ranks do: open ground all the way and no hazard, or ground off the grid that only the ranks' way leads over.
func _straight_there(p: Person, aim: Vector2) -> bool:
	if p.grid == null or _off_the_grid(p, aim):
		return true
	var n := ceili(p.ground_pos.distance_to(aim) / WalkGrid.CELL)
	for k in n + 1:
		if not p.grid.open_ground(p.ground_pos.lerp(aim, float(k) / maxf(n, 1.0))):
			return false
	return not hazards_live or not hazard_check.is_valid() or (hazard_check.call(p.ground_pos, aim) as Dictionary).is_empty()


## `p` is the figure of slot `k` from now on, living or fallen.
func _enter(p: Person, k: int) -> void:
	_k_of[p] = k
	_fig_at[k] = p
	_enrol(p, k)


## The rank place kept for `p`, a man of the ranks who is a Person for a while (-1: he is one of the front, or not of this squad).
func out_place(p: Person) -> int:
	if _out.is_empty():
		return -1
	var row: Variant = _out.get(p.get_instance_id())
	return int(row.i) if row != null else -1


## Whether any of its men may have a part of his own (role_of): the marks ask before they look every man up.
func has_parts() -> bool:
	return _parts


## Whether nobody is out of the ranks (the marks ask before they look every man up).
func none_out() -> bool:
	return _out.is_empty()


func _note_away(p: Person, away: Dictionary) -> void:
	var i := out_place(p)
	if i >= 0:
		away[i] = true


## The rows of the men who are out (instance id -> row): the host walks them at its look.
func out_rows() -> Dictionary:
	return _out


## How many of them are living.
func out_count() -> int:
	var n := 0
	for id: int in _out:
		var p: Variant = _out[id].p
		if is_instance_valid(p) and (p as Person).is_alive():
			n += 1
	return n


## The ranks' world points are exact for the lead, the facing and the road now.
func _sync_ranks() -> void:
	if rank_layer != null:
		rank_layer.sync_geometry()
	ranks.set_frame(_lead, facing)
	ranks.refresh()


## `p` holds a rank place no more: he fell, he left the squad, or he has become one of the front. The file closes over the place.
func _leave_place(id: int) -> void:
	var row: Variant = _out.get(id)
	if row == null:
		return
	_out.erase(id)
	var i := int(row.i)
	var f := ranks.file_of(i)
	ranks.give_up(i)
	ranks.settle_file(f)
	if rank_layer != null:
		rank_layer.mark_dirty()


## `p` is on the squad's roll (`k` -1: he comes from another squad, which keeps his kills).
func _enrol(p: Person, k: int) -> void:
	_roll[p.get_instance_id()] = {"unit": str(_unit.get(p, "")), "role": str(_role.get(p, "")), "k": k}


## `p`, one of this squad's living figures, is the town's named veteran `id`.
func name_figure(p: Person, id: int) -> void:
	named[p] = id
	_name_at[int(_k_of.get(p, -1))] = id


## Notes that `p` is on `foe` at this look: the foe's credit, if he falls before the next look, goes to the lowest slot of the figures on him.
func _note_on(p: Person, foe: Person) -> void:
	var k: int = _k_of.get(p, -1)
	if k < 0:
		return
	var id := foe.get_instance_id()
	if not _on.has(id) or int(_on[id].k) > k:
		_on[id] = {"foe": foe, "k": k}


## Credits the foes the last look saw us on that are dead now (a freed foe is dead), each to the figure that was on him (the lower slot when two were), once over every squad of ours; then
## forgets them. An arrow counts the same: the archer was on the foe at the last look.
func credit_kills() -> void:
	for id: int in _on:
		var foe: Variant = _on[id].foe
		var dead: bool = not is_instance_valid(foe) or not (foe as Person).is_alive()
		if dead and not kill_ledger.has(id):
			kill_ledger[id] = true
			if not Person.blade_kills.has(id):
				continue  # (CW3 fix wave: a god's power, a stone or a bite felled him: no veteran's credit)
			var k := int(_on[id].k)
			_kills[k] = int(_kills.get(k, 0)) + 1
	_on.clear()


## How many foes `p` (of this squad, living or fallen) has brought down.
func kills_of(p: Person) -> int:
	return int(_kills.get(_k_of.get(p, -1), 0))


## The tally of every figure the squad was made with: [{"k": slot, "kills": n, "named_id": id or -1, "alive": bool}] (a fallen figure's too; its Person is not read after it is freed).
## It walks the slots, never a dictionary keyed by figures: two freed figures that stood at one address are equal keys, so such a loop goes round for ever and a lookup finds the wrong one.
func tally() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k: int in _fig_at:
		var p: Variant = _fig_at[k]
		var alive: bool = (ranks != null and ranks.is_living(p)) if p is int else (is_instance_valid(p) and (p as Person).is_alive())  # (an int: he fell back into that rank)
		out.append({"k": k, "kills": int(_kills.get(k, 0)), "named_id": int(_name_at.get(k, -1)), "alive": alive})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.k) < int(b.k))
	return out


## A squad whose fled are BREAK_SHARE of its living breaks and runs; it forms again, under the order it had, once fewer than RALLY_SHARE are still fleeing.
## The front is judged by itself, as it is with nobody out of the ranks (Crusade War 4); the men a power has woken are judged with the whole squad, the ranks too, as the same squad all of fighters would be.
## Either is enough to break it, and both must hold again before it rallies.
func _judge_break() -> void:
	var n := _members.size()
	var fled_ := _fled
	var all := n
	if not _out.is_empty():
		all += ranks.count_alive()
		n -= _out.size()
		for id: int in _out:
			var p: Variant = _out[id].p
			if is_instance_valid(p) and [Person.Mind.PANIC, Person.Mind.FLEE, Person.Mind.CONFUSED].has((p as Person).mind):
				fled_ -= 1
	if not _broken:
		var runs := (n >= BREAK_MIN and float(fled_) >= float(n) * BREAK_SHARE) or (all >= BREAK_MIN and float(_fled) >= float(all) * BREAK_SHARE)
		if runs and current_order != Order.GUARD and current_order != Order.CREW:
			if riding():
				_ride_ends()  # (their ranks go to their places from where the road has them)
			_broken = true
			_saved_order = current_order
			_saved_target = target
			current_order = Order.ROUT
			target = Vector2.INF
			_formed = false
			_foe_dir = Vector2.ZERO
	elif (float(fled_) < float(n) * RALLY_SHARE or (n == 0 and not _out.is_empty())) and (_out.is_empty() or float(_fled) < float(all) * RALLY_SHARE):
		_broken = false
		current_order = _saved_order
		target = _saved_target
		_slot_of.clear()
		_look_in = 0.0


## Figure `p` goes at most `v` a second from now on (INF: no cap); his walking pace follows at once.
func _cap(p: Person, v: float) -> void:
	if p.speed_cap != v:
		p.speed_cap = v
		p.refresh_pace()


func _run(p: Person, to: Vector2) -> void:
	if p.mind == Person.Mind.FIGHT:
		p.stop_fighting()
	if p.mind != Person.Mind.POST or p.anchor.distance_to(to) > 0.6:
		_queue_send(p, to, true)


## The shape the squad stands in now (a wedge unit is always a wedge): a line when a foe is within FORM_RANGE (FORM_LEAVE once formed), else a
## column on the march. A change of shape has the figures take their new slots front to back along the way they will face.
func _pick_shape(foes: Array[Person], at: Vector2) -> void:
	if current_order == Order.GUARD or current_order == Order.CREW or current_order == Order.ROUT:
		_foe_dir = Vector2.ZERO
		return
	var near := INF
	var near_pos := Vector2.INF
	for q in foes:
		var d := q.ground_pos.distance_to(at)
		if d < near:
			near = d
			near_pos = q.ground_pos
	_foe_dir = (near_pos - at).normalized() if near_pos != Vector2.INF and near <= FORM_LEAVE else Vector2.ZERO
	_foe_at = near_pos if _foe_dir != Vector2.ZERO else Vector2.INF
	_formed = near <= (FORM_LEAVE if _formed else FORM_RANGE)
	var column := current_order == Order.MARCH and not _formed and wide_files == 0
	var want_shape: int = int(shape_from.call()) if shape_from.is_valid() else WarFormation.shape_for(_unit0, column)
	if _parked > 0:
		want_shape = _shape
	if want_shape != _shape:
		ranks_stand()
		var was := rank_points_now()  # (Crusade War 4 A4: the ranks, a block's and a plain squad's, walk to the new shape's places from where they stand)
		_shape = want_shape
		_tmpl_n = 0  # the slots of the new shape are made in _dress()
		_indexed = false
		_bend.clear()
		_slot_of.clear()
		ranks_resync()
		if _shape == WarFormation.Shape.COLUMN or riding():
			walk_from(was)
		else:
			_ranks_turn(was, _lead, 0.0, true)  # (out of the column each man goes his own way to his place in the line)
		var to := _point()
		_dir_for_sort = _foe_dir if _foe_dir != Vector2.ZERO else ((to - _lead).normalized() if current_order == Order.MARCH and to != Vector2.INF and to != _lead else facing)


## Dress the ranks: the figures keep the slot they hold; a hole (a death, a fled figure, a figure that has left) is filled from the rear, the
## figure of the highest slot taking the free slot nearest to him. A squad with no slots yet (a new shape) lines its figures up front to back
## along the way it will face.
func _dress(active: Array[Person]) -> void:
	var n := active.size()
	var size := maxi(maxi(_started, _members.size() - _out.size()), 1)
	if _tmpl_n != size or _tmpl.size() != size:
		if _tmpl_n == 0 or _tmpl.size() != size:
			_tmpl = _layout(size)
			_indexed = false
		_tmpl_n = size
	for pv: Variant in _slot_of.keys():  # (untyped: a crew the powers killed whole is freed before its squad dresses again)
		if not is_instance_valid(pv):
			_slot_of.erase(pv)
			continue
		if not active.has(pv):
			_slot_of.erase(pv)
	if wide_files > 0:
		_dress_wide(active)
		return
	if _slot_of.is_empty() and n > 0:
		var dir := _dir_for_sort if _dir_for_sort != Vector2.ZERO else facing
		var across := Vector2(-dir.y, dir.x)
		var mid := centre()
		var order_: Array[Person] = active.duplicate()
		order_.sort_custom(func(a: Person, b: Person) -> bool:
			var da := (a.ground_pos - mid).dot(dir)
			var db := (b.ground_pos - mid).dot(dir)
			if absf(da - db) > 0.45:
				return da > db
			return absf((a.ground_pos - mid).dot(across)) < absf((b.ground_pos - mid).dot(across)))
		for i in n:
			_slot_of[order_[i]] = i
		return
	if hold_line:
		_dress_files(active, n)
		return
	var held := {}
	var pending: Array[Person] = []
	for p in active:
		var s: int = _slot_of.get(p, -1)
		if s >= 0 and s < n and not held.has(s):
			held[s] = true
		else:
			pending.append(p)
	if pending.is_empty():
		return
	pending.sort_custom(func(a: Person, b: Person) -> bool: return int(_slot_of.get(a, 1 << 20)) < int(_slot_of.get(b, 1 << 20)))
	for p in pending:
		var best := -1
		var best_d := INF
		for s in n:
			if held.has(s):
				continue
			var d := p.ground_pos.distance_squared_to(_slot_world(s))
			if d < best_d:
				best_d = d
				best = s
		if best >= 0:
			held[best] = true
			_slot_of[p] = best


func _sight_for(p: Person) -> float:
	if perched:
		return p.fight_reach + 0.5 if p.fight_reach > 1.0 else WarWallWalk.DECK_REACH
	var base: float = _sight.get(p, SIGHT_MARCH)
	match current_order:
		Order.HOLD, Order.PRESS:
			return minf(base, maxf(SIGHT_HOLD, p.fight_reach + 0.5))
		Order.CHARGE:
			return SIGHT_CHARGE
		Order.SHOOT:
			return p.fight_reach + 0.5 if p.fight_reach > 1.0 else SIGHT_HOLD
		Order.GUARD:
			return SIGHT_GUARD
		Order.CREW:
			return SIGHT_CREW
	return base


## Whether figure `p` may go for a foe now: in a shield line the front FIGHT_ROWS rows fight and the rows behind hold their slots; in any other line the front rank fights and the ranks behind hold theirs
## (unless a foe is at his own blade); a loose unit and a shooting line all fight, and a guard, a crew or a march in column fight as ever.
func _may_engage(p: Person, foes: Array[Person]) -> bool:
	if hold_line and current_order != Order.GUARD and current_order != Order.CREW:
		return fight_row(p) < FIGHT_ROWS  # (Task 4: fighters and woken ranks alike; every row behind waits, whatever stands at its blade)
	var out := out_place(p) >= 0  # (a man of the ranks is a rear rank of the line, whatever slot 0 may do)
	if _shape == WarFormation.Shape.COLUMN or current_order == Order.GUARD or current_order == Order.CREW or current_order == Order.CHARGE:
		return true
	var st := WarFormation.style(_unit0)
	if bool(st.get("all", false)):
		return true
	var k: int = _slot_of.get(p, 0)
	if not out and _rank_of_slot(k) < int(st.get("engage", 1)):
		return true
	var at := p.ground_pos
	for q in foes:
		if is_instance_valid(q) and q.ground_pos.distance_squared_to(at) <= 2.6:
			return true
	return false


## WarFormation.rank_of(_unit0, _shape, _tmpl_n, k, in_battalion()), from a table made once for the shape (rank_of lays out the whole shape at every call, and
## every figure of a line asks at every look; Crusade War 4 A5). The key leaves out the unit's style (WarFormation.style: its ranks, files and gaps): styles are constants and nothing changes one at runtime.
## In a company: the row of the whole company the place is in (the centre's spears stand behind its veterans' rows).
func _rank_of_slot(k: int) -> int:
	if wide_files > 0:
		return _row_at(_seat(k)) if k >= 0 else row0
	var block := close_gaps()
	if _rk_shape != _shape or _rk_n != _tmpl_n or _rk_block != block or _rk_unit != _unit0:
		_rk_shape = _shape
		_rk_n = _tmpl_n
		_rk_block = block
		_rk_unit = _unit0
		_rk = WarFormation.ranks_of_slots(_unit0, _shape, _tmpl_n, block)
	return _rk[k] if k >= 0 and k < _rk.size() else 0


## The foes a rank that may not engage still answers (CW3 fix wave): one within his own reach who stands behind him or on his flank (more than 60 degrees off the squad's facing),
## or who struck him within the last two seconds.
func _threats(p: Person, foes: Array[Person]) -> Array[Person]:
	_scratch.clear()
	var all_round := not _turn_go.is_empty() and _turn_go.has(p.get_instance_id())  # (a man on his way to a new front has no side covered)
	var reach := p.fight_reach + 0.6
	var reach2 := reach * reach
	var now: float = _d.crowd.clock() if _d != null and _d.crowd != null else 0.0
	var hitter: Person = null
	if p.struck_by != null and now - p.struck_at <= THREAT_MEMORY:
		hitter = p.struck_by.get_ref() as Person
	var at := p.ground_pos
	if is_same(foes, _look_foes):
		for j in _look_at.size():
			var to := _look_at[j] - at
			var dd := to.length_squared()
			if dd <= reach2 and _look_foes[j].is_alive() and (all_round or _look_foes[j] == hitter or to.dot(facing) < 0.5 * sqrt(dd)):
				_scratch.append(_look_foes[j])
		return _scratch
	for q in foes:
		if not is_instance_valid(q):
			continue
		var off := q.ground_pos - at
		var d2 := off.length_squared()
		if d2 > reach2 or not q.is_alive():
			continue
		if all_round or q == hitter or off.dot(facing) < 0.5 * sqrt(d2):
			_scratch.append(q)
	return _scratch


## Whom figure `p`, a man on his way to his place in a new front, fights (M8), when he is on a leash: `lash` round where he stands, or where his fight began (p.leash). A foe at his blade or who has just struck him first; else,
## if he is of those who fight (`may`), the nearest one within his leash and reach from there, as the leash itself judges it (Person._fight_step). A foe near his place, still out of his reach, waits until he is there: taken
## sooner, the leash ended that fight in the next frame and sent him away, look after look. Else the one he is at, whom a blow has thrown back: he is not done with him.
func _met_on_the_way(p: Person, foes: Array[Person], lash: float, may: bool) -> Person:
	var at: Vector2 = p.leash.at
	var lim := lash + p.fight_reach
	var foe := _nearest(p, _threats(p, foes), at, lim)
	if foe == null and may:
		foe = _nearest(p, foes, at, lim)
	if foe == null and p.mind == Person.Mind.FIGHT:
		var on: Variant = p.fight_target
		if is_instance_valid(on) and (on as Person).is_alive() and (on as Person).ground_pos.distance_to(at) <= lim:
			foe = on
	return foe


## Where figure `p` (the `k`th of `n` active) stands now: a guard or a crew rings its charge, a broken squad's figure runs to its own scatter point, else the
## slot he holds in the formation.
func _slot_pos(p: Person, k: int, n: int) -> Vector2:
	match current_order:
		Order.GUARD, Order.CREW:
			if current_order == Order.CREW and crew_stand.is_valid():
				crew_slots[p.get_instance_id()] = Vector2i(k, n)
				return _lead + (crew_stand.call(k, n) as Vector2)
			var a := TAU * float(k) / float(maxi(n, 1))
			return _lead + Vector2.from_angle(a) * (1.5 if current_order == Order.GUARD else 1.2)
		Order.ROUT:
			var dest := rout_to if rout_to != Vector2.INF else _lead - facing * 40.0
			var j: int = _slot_of.get(p, k)
			return dest + Vector2.from_angle(float(j) * 2.399963) * (2.0 + float(j % 5) * 1.3)
	var i := out_place(p)
	if i >= 0:
		return ranks.pos[i]
	return _slot_world(_slot_of.get(p, k))


## Slot `s` of the template in the world: across the facing, back behind the front rank, round the lead point.
func _slot_world(s: int) -> Vector2:
	if s < 0 or s >= _tmpl.size():
		return _lead
	return _lead + _offset(s)


## The template slot `s` as an offset from the lead for the facing now.
func _offset(s: int) -> Vector2:
	if s < 0 or s >= _tmpl.size():
		return Vector2.ZERO
	var across := Vector2(-facing.y, facing.x)
	var back: float = _tmpl[s].y
	if not _bend.is_empty():
		_index()
		back += float(_bend.get(_files[s], 0.0))  # (CW3-6: a pressed file steps back, all its ranks together)
	if riding():
		return across * _tmpl[s].x * ride_width((_lead + across * _tmpl[s].x - facing * back).x) - facing * back
	return across * _tmpl[s].x - facing * back


func _nearest(p: Person, foes: Array[Person], slot := Vector2.INF, lim := -1.0) -> Person:
	var sight := _sight_for(p)
	var lim_sq := lim * lim
	var best: Person = null
	var best_d := sight * sight
	var best_rank := 1 << 30
	# (CW4 A5: what does not change from foe to foe is read once, and the distance comes before the calls: every squad's look asks this of each of its figures over a hundred foes. The same foe is taken.)
	var at := p.ground_pos
	var sight_sq := sight * sight
	var shooters := current_order == Order.HOLD and p.fight_reach < 3.0  # (a holding man who is no shooter sees a shooter farther off: SIGHT_SHOOTER)
	var far_sq := maxf(sight_sq, SIGHT_SHOOTER * SIGHT_SHOOTER) if shooters else sight_sq
	if is_same(foes, _look_foes):
		return _nearest_seen(p, slot, lim, sight_sq, far_sq)
	for q in foes:
		if not is_instance_valid(q):
			continue
		var d := q.ground_pos.distance_squared_to(at)
		if d > far_sq:
			continue  # (beyond the farthest reach any foe of his is seen at)
		var reach_sq := far_sq if shooters and q.fight_reach > 3.0 else sight_sq
		if d > reach_sq or not q.is_alive():
			continue
		if lim >= 0.0 and q.ground_pos.distance_squared_to(slot) > lim_sq:
			continue  # (CW3-4: a leashed figure takes only a foe within reach of his slot's leash, whatever else he sees)
		var rank := int(prefer.call(q)) if prefer.is_valid() else 0
		if rank >= SKIP_RANK:
			continue
		if rank < best_rank or (rank == best_rank and d <= best_d):
			best_rank = rank
			best_d = d
			best = q
	return best


## _nearest() of the foes this look has noted (_see): the same foe, but where each stands and what the squad's `prefer` makes of him are read once for all its men.
func _nearest_seen(p: Person, slot: Vector2, lim: float, sight_sq: float, far_sq: float) -> Person:
	var best: Person = null
	var best_d := sight_sq
	var best_rank := 1 << 30
	var at := p.ground_pos
	var leashed := lim >= 0.0
	var from := slot if leashed else at  # (the narrower ring first, a leashed man's round his slot: it leaves out nearly all of a hundred foes)
	var near_sq := lim * lim if leashed else far_sq
	var asked: Variant = _look_near if leashed and _look_near != null else _look_at.size()
	for j: int in asked:
		var g := _look_at[j]
		if g.distance_squared_to(from) > near_sq:
			continue
		var d := g.distance_squared_to(at)
		if d > far_sq:
			continue
		var q := _look_foes[j]
		if (d > sight_sq and q.fight_reach <= 3.0) or not q.is_alive():  # (far_sq is the farther only for a man who sees a shooter farther off)
			continue
		var rank := _look_rank[j]
		if rank == RANK_UNASKED:
			rank = int(prefer.call(q)) if prefer.is_valid() else 0
			_look_rank[j] = rank
		if rank < SKIP_RANK and (rank < best_rank or (rank == best_rank and d <= best_d)):
			best_rank = rank
			best_d = d
			best = q
	return best


## Of the foes this look has noted, those whom any of `men` may take on his leash: within the longest leash and reach of the box round their `slots`, and round those on their way to a new front, whose leash is where they
## stand or where their fight began. Each of them asks these few, in the same order, and not the hundred.
func _see_near(slots: PackedVector2Array, men: Array[Person]) -> void:
	if slots.is_empty() or _look_at.size() < 8:
		return
	var reach := 0.0
	for p in men:
		reach = maxf(reach, p.fight_reach)
	var box := Rect2(slots[0], Vector2.ZERO)
	for s in slots:
		box = box.expand(s)
	if not _turn_go.is_empty():
		for p in men:
			if _turn_go.has(p.get_instance_id()):
				box = box.expand(p.ground_pos)
				if not p.leash.is_empty():
					box = box.expand(p.leash.at)
	box = box.grow(maxf(loose_leash if loose else 0.0, maxf(LEASH_FIGHT, REAR_LEAN)) + reach + 0.01)
	var near := PackedInt32Array()
	for j in _look_at.size():
		if box.has_point(_look_at[j]):
			near.append(j)
	_look_near = near


## The foes of this look, noted for _nearest() and _threats() (_look_done() forgets them: nobody has moved or fallen meanwhile).
func _see(foes: Array[Person]) -> void:
	_look_foes = foes
	_look_near = null
	_look_at.resize(foes.size())
	_look_rank.resize(foes.size())
	_look_rank.fill(RANK_UNASKED)
	for j in foes.size():
		_look_at[j] = foes[j].ground_pos


func _look_done() -> void:
	_look_foes = []
	_look_near = null
	_look_at.resize(0)


## The file and the rank of every slot of the template now (made when the template changes).
func _index() -> void:
	if _indexed and _files.size() == _tmpl.size():
		return
	var n := maxi(_tmpl_n, _tmpl.size())
	_indexed = true
	if wide_files > 0:
		_files.resize(n)
		_ranks.resize(n)
		for k in n:
			var seat := _seat(k)
			_files[k] = seat % wide_files
			_ranks[k] = _row_at(seat)
		return
	_files = WarFormation.files_of(_unit0, _shape, n, close_gaps())
	_ranks = WarFormation.ranks_of_slots(_unit0, _shape, n, close_gaps())


## How far from his slot figure `p` may go (CW3-4), or -1 for a figure that is not tethered: a loose mob's LEASH_LOOSE, a shield line's fighting rows LEASH_FIGHT, the rows behind them REAR_LEAN.
func _leash_for(p: Person) -> float:
	if not (hold_line or loose) or current_order == Order.GUARD or current_order == Order.CREW or current_order == Order.ROUT:
		return -1.0
	if loose:
		return loose_leash
	return LEASH_FIGHT if fight_row(p) < FIGHT_ROWS else REAR_LEAN


func _unleash(p: Person) -> void:
	if not p.leash.is_empty():
		p.leash = {}


## Dress a line file by file (CW3-5): the figure behind a gap in the same file steps up first (the file closes forward, every rank), then the figures that hold no place (a rank that has gone, a
## figure that has left) take the holes that remain, front rank first, the nearest to each. With none left behind, the line shortens from its ends (the template is centre-out).
func _dress_files(active: Array[Person], n: int) -> void:
	_index()
	var by_slot := {}
	var pending: Array[Person] = []
	for p in active:
		var k: int = _slot_of.get(p, -1)
		if k >= 0 and k < n and not by_slot.has(k):
			by_slot[k] = p
		else:
			pending.append(p)
	var per_file := {}
	for k in n:
		var f: int = _files[k] if k < _files.size() else 0
		if not per_file.has(f):
			per_file[f] = []
		(per_file[f] as Array).append(k)
	for f: int in per_file:
		var ks: Array = per_file[f]
		var figs: Array[Person] = []
		for k: int in ks:
			if by_slot.has(k):
				figs.append(by_slot[k])
		for i in ks.size():
			var k2: int = ks[i]
			if i < figs.size():
				by_slot[k2] = figs[i]
				_slot_of[figs[i]] = k2
			else:
				by_slot.erase(k2)
	for k in n:
		if by_slot.has(k) or pending.is_empty():
			continue
		var best := 0
		var best_d := INF
		var at := _slot_world(k)
		for i in pending.size():
			var d := pending[i].ground_pos.distance_squared_to(at)
			if d < best_d:
				best_d = d
				best = i
		var q: Person = pending[best]
		pending.remove_at(best)
		by_slot[k] = q
		_slot_of[q] = k


## A company's dress (P14): each file closes forward by itself, and a man who holds no place (he has stepped up, or he is himself again after a fright or a whisper) takes a free place of his own file, else the
## nearest free one. Nobody leaves his file for another's gap: the next look fills that from the gap's own file (_fill_files), or it stays.
func _dress_wide(active: Array[Person]) -> void:
	_index()
	var n := _tmpl.size()
	var by_slot := {}
	var pending: Array[Person] = []
	for p in active:
		var k: int = _slot_of.get(p, -1)
		if k >= 0 and k < n and not by_slot.has(k):
			by_slot[k] = p
		else:
			pending.append(p)
	var free := {}  # file -> its free places, front row first
	var by_file: Array[Array] = []  # file -> its places, front row first
	by_file.resize(wide_files)
	for k in n:
		by_file[_files[k]].append(k)
	for f in wide_files:
		var places := by_file[f]
		var men: Array[Person] = []
		for k: int in places:
			if by_slot.has(k):
				men.append(by_slot[k])
		for i in men.size():
			_hold(men[i], places[i])
		free[f] = places.slice(men.size())
	var late: Array[Person] = []
	for p in pending:
		var own: Array = free.get(int(_own_file.get(p.get_instance_id(), -1)), [])
		if own.is_empty():
			late.append(p)
		else:
			_hold(p, int(own.pop_front()))
	for p in late:
		var best := -1
		var best_f := -1
		var best_d := INF
		for f in wide_files:
			if (free[f] as Array).is_empty():
				continue
			var k: int = free[f][0]
			var d := p.ground_pos.distance_squared_to(_slot_world(k))
			if d < best_d:
				best_d = d
				best = k
				best_f = f
		if best >= 0:
			_hold(p, best)
			(free[best_f] as Array).pop_front()


## `p` holds place `k` of the front (in a company its file is his from now on).
func _hold(p: Person, k: int) -> void:
	_slot_of[p] = k
	if wide_files > 0:
		_own_file[p.get_instance_id()] = _seat(k) % wide_files


## The place in the company's grid that front slot `k` is, counted from this squad's first row (its fighters', then its ranks', then those of any fighters more than it was made with).
func _seat(k: int) -> int:
	if _started > 0 and k >= _started and ranks != null:
		return seat0 + k + ranks.size()
	return seat0 + k


## The company's row that place `seat` of this squad is in now (0: the company's front row).
func _row_at(seat: int) -> int:
	return row0 + seat / wide_files - _up_of(seat % wide_files)


func _up_of(file: int) -> int:
	return _up[file] if file < _up.size() else 0


## Whether the squad stands at a block's close gaps: in a block, in column on the road it came to in one, or a squad set tight (our companies).
func close_gaps() -> bool:
	return in_battalion() or tight or (_road_close and _shape == WarFormation.Shape.COLUMN)


## Whether the squad is one of a company of our line.
func in_company() -> bool:
	return wide_files > 0


## The template of the front for `n` figures as the squad stands now: its company's grid, else its unit's shape.
func _layout(n: int) -> PackedVector2Array:
	return _aside(_plain_layout(n))


## _layout() with no lane in it.
func _plain_layout(n: int) -> PackedVector2Array:
	if wide_files == 0:
		return WarFormation.slots(_unit0, _shape, n, close_gaps(), max_files)
	var made := mini(n, _started) if _started > 0 else n
	var out := _wide(0, made)
	if n > made:
		out.append_array(_wide(_seat(made) - seat0, n - made))
	return out


## The places `offs` with the lanes open now: whoever stands in one is beside it, behind his company (WarBattleLine.lane_slots, in a frame that leans as the engine's road does).
func _aside(offs: PackedVector2Array) -> PackedVector2Array:
	if not _ceded.is_empty():
		var rows: PackedFloat32Array = _ceded.rows
		for k in offs.size():
			if offs[k].x * float(_ceded.s) > rows[clampi(roundi(offs[k].y / WarFormation.BLOCK_GAP_Y), 0, rows.size() - 1)]:
				offs[k].x -= float(_ceded.s) * float(_ceded.wide)
	for l in _lanes:
		var upright: Array[Vector2] = []
		for v in offs:
			upright.append(Vector2(v.x - l.z * v.y, v.y))
		var laid := WarBattleLine.lane_slots(upright, l.x, l.y, _lane_rows, l.w)
		for k in offs.size():
			if laid[k] != upright[k]:
				offs[k] = Vector2(laid[k].x + l.z * laid[k].y, laid[k].y)
	return offs


## The squad opens `lanes` (Vector3: _lanes without its last number; none: it shuts them) for the engines that go through it, the men in the way `rows` rows back: `rows` is as many as stand one behind another
## there, whatever squads they are of, so nobody comes to stand in another. Everybody walks to his new place, fighter and rank; he keeps his file and his row, and has his place there again when the lane shuts.
func open_lanes(lanes: Array[Vector3], rows: int) -> void:
	var same := lanes.size() == _lanes.size() and (lanes.is_empty() or rows == _lane_rows)
	for k in lanes.size() if same else 0:
		same = same and absf(lanes[k].x - _lanes[k].x) < LANE_SAME and is_equal_approx(lanes[k].y, _lanes[k].y) and absf(lanes[k].z - _lanes[k].z) < LANE_SAME
	if same:
		return
	ranks_stand()
	var were := _lanes
	_lanes = []
	for l in lanes:
		var split := l.x
		for was in were:
			if absf(was.x - l.x) < l.y:
				split = was.w  # (the lane it had, moved on: everybody keeps his side of it)
		_lanes.append(Vector4(l.x, l.y, l.z, split))
	_lane_rows = rows
	_places_anew()


## The squad gives up end `s` of its front (_ceded; no `rows`: it has it back). Whoever has his place there walks to one beyond the other end, `wide` across, in the row he is in: so nobody comes to stand in another, and the
## rest fight on where they are.
func cede_end(s: float, wide: float, rows: PackedFloat32Array) -> void:
	var to := {} if rows.is_empty() else {"s": s, "wide": wide, "rows": rows}
	if to == _ceded:
		return
	ranks_stand()
	_ceded = to
	_places_anew()


## Everybody has the place the layout gives him now and walks there.
func _places_anew() -> void:
	_lane_walk = LANE_WALK
	var size := maxi(maxi(_started, _members.size() - _out.size()), 1)
	_tmpl = _layout(size)
	_tmpl_n = size
	_indexed = false
	if ranks != null:
		ranks.walk_next = true
	ranks_resync()


## How many rows deep the squad's places are with no lane in it (from the front row of its company).
func rows_deep() -> int:
	var front := maxi(maxi(_started, _members.size() - _out.size()), 1)
	var laid: Dictionary = rank_layout.call(self, ranks.size()) if ranks != null and wide_files == 0 and rank_layout.is_valid() else {}
	var asked := [front, ranks.size() if ranks != null else -1, _started, wide_files, seat0, row0, _up, _unit0, _shape, close_gaps(), max_files]
	if laid.is_empty() and asked == _deep_for:
		return _deep  # (the grid is the same at every look until one of these changes; what the director lays is not: rank_layout)
	var deep := 0.0
	for v in _plain_layout(front):
		deep = maxf(deep, v.y)
	if ranks != null:
		for v: Vector2 in (laid.offs if not laid.is_empty() else _ranks_plain(ranks.size()).offs):
			deep = maxf(deep, v.y)
	_deep_for = asked if laid.is_empty() else []
	_deep = ceili(deep / WarFormation.BLOCK_GAP_Y - 0.01) + 1
	return _deep


## `n` places of the company's grid from this squad's place `from` on, each file as far up as it has closed.
func _wide(from: int, n: int) -> PackedVector2Array:
	var out := WarFormation.wide_slots(n, wide_files, seat0 + from)
	for k in n:
		out[k].y += float(row0 - _up_of((seat0 + from + k) % wide_files)) * WarFormation.BLOCK_GAP_Y
	return out


## The walk clock's ripple for a place `l` of the frame (WarFormation.stagger, from the place itself).
func _stagger(l: Vector2) -> float:
	var st := WarFormation.style(_unit0)
	var gy := float(st.gap_y) * (1.1 if _shape == WarFormation.Shape.COLUMN else 1.0)
	return float(roundi(l.y / gy)) * WarFormation.STAGGER_RANK + float(posmod(roundi(l.x / float(st.gap_x) * 2.0), 5)) * WarFormation.STAGGER_FILE


## The company row (0: the front) `p` fights in (P15): a fighter's by his place, awake or at rest; a man out of the ranks' by his rank place, behind the rows the fighters fill. -1 for one who holds no place now.
func fight_row(p: Person) -> int:
	var i := out_place(p)
	if i >= 0:
		return _rank_fight_row(i, _ranks_front())
	if not _slot_of.has(p):
		return -1
	return _rank_of_slot(int(_slot_of[p]))


## The company row of the first row of ranks, the same for every rank: a company's own, else the rows the fighters fill.
func _ranks_front() -> int:
	return row0 if wide_files > 0 else WarFormation._depth_dims(_unit0, _shape, _started, ranks.size(), max_files).y


## fight_row() of rank `i`, who need not be awake; `front` is _ranks_front().
func _rank_fight_row(i: int, front: int) -> int:
	return front + ranks.row_of(i) - (_up_of(ranks.file_of(i)) if wide_files > 0 else 0)


## _ranks_front() of a shield line whose ranks may fight, -1 for a squad none of whose ranks does: asked once for all of rank_fights().
func fighting_front() -> int:
	if ranks == null or not hold_line or current_order == Order.GUARD or current_order == Order.CREW or current_order == Order.ROUT:
		return -1
	return _ranks_front()


## Whether rank `i` stands in a fighting row (`front`: fighting_front()): he wakes for a foe at WarHost.WAKE_FIGHT_R, any other rank at CONTACT_WAKE_R.
func rank_fights(i: int, front: int) -> bool:
	return front >= 0 and _rank_fight_row(i, front) < FIGHT_ROWS


## The gaps of a company's squad: per file of its grid, how many of the places it was made with have no man any more. The squad behind it in the grid closes up by them (close_up). Of a broken squad the front runs
## and the ranks stand on: only the places behind the last man who stands in a file are gaps, so nobody closes up onto a standing man or past him.
func file_gaps() -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(wide_files)
	if _broken or current_order == Order.ROUT:
		var last := PackedInt32Array()  # per file: the row of its last standing man (-1: none)
		last.resize(wide_files)
		last.fill(-1)
		if ranks != null:
			for i in ranks.size():
				if ranks.is_living(i):
					last[ranks.file_of(i)] = maxi(last[ranks.file_of(i)], ranks.row_of(i))
		for k in _started + _ranks_started:
			var seat := seat0 + k
			out[seat % wide_files] += 1 if seat / wide_files > last[seat % wide_files] else 0
		return out
	for k in _started + _ranks_started:
		out[(seat0 + k) % wide_files] += 1
	for f in _owned():
		out[f] -= 1
	if ranks != null:
		for i in ranks.size():
			if ranks.state[i] != WarRanks.State.DEAD and ranks.state[i] != WarRanks.State.GONE:
				out[ranks.file_of(i)] -= 1
	for f in wide_files:
		out[f] = maxi(out[f], 0)
	return out


## The files whose places living fighters hold, one entry a man (those of the fallen are let go here).
func _owned() -> PackedInt32Array:
	var out := PackedInt32Array()
	for id: int in _own_file.keys():
		var p := instance_from_id(id) as Person if is_instance_id_valid(id) else null
		if p == null or not p.is_alive():
			_own_file.erase(id)
		else:
			out.append(int(_own_file[id]))
	return out


## The squad before this one in the company's grid has `gaps` places empty in each file (file_gaps): the men of the file behind move up as many rows (P5), and step back when its men are in their places again.
## Nobody of another file stirs.
func close_up(gaps: PackedInt32Array) -> void:
	if wide_files == 0 or gaps == _up:
		return
	ranks_stand()
	_up = gaps.duplicate()
	_tmpl = _layout(maxi(_tmpl.size(), 1))
	_indexed = false
	if ranks != null:
		ranks.shift(_ranks_layout(ranks.size()).offs)
		if rank_layer != null:
			rank_layer.mark_dirty()
	_rest_settle(false)


## A company's empty places are filled at each look, HOLES_PER_LOOK at most, each by the next man of its own file (P14); a file with nobody left keeps its gap.
func _fill_files() -> void:
	if ranks == null or _broken or current_order == Order.ROUT or ranks.detached() or ranks.count_alive() + ranks.count_out() == 0:
		return
	var empty := PackedInt32Array()
	empty.resize(wide_files)
	for k in _started:
		empty[_seat(k) % wide_files] += 1
	for f in _owned():
		empty[f] -= 1
	var left := HOLES_PER_LOOK
	for k in mini(_started, wide_files):  # (the first place of each file: the front row, from the middle out)
		var f := _seat(k) % wide_files
		while left > 0 and empty[f] > 0 and step_up(k) != null:
			empty[f] -= 1
			left -= 1


## A pressed file bends back, an eased one comes forward (CW3-6): each front-rank figure counts the foes within his reach (and a half step) at this look; BEND_PRESS of them step his file back
## BEND_STEP, fewer ease it forward BEND_STEP, between 0 and BEND_MAX. Only a standing line bends (a march, a charge, a rout straighten it), and none with a lane open: a file that steps back beside a lane that runs aslant
## steps into it.
func _update_bend(active: Array[Person], foes: Array[Person]) -> void:
	var fore := (_lead - _bend_lead).dot(facing)
	_bend_lead = _lead
	if wide_files > 0 or not hold_line or _shape != WarFormation.Shape.LINE or (current_order != Order.HOLD and current_order != Order.PRESS) or foes.is_empty():
		if not _bend.is_empty():
			_bend.clear()
		return
	_index()
	var pressed := {}
	for p in active:
		var k: int = _slot_of.get(p, -1)
		if k < 0 or k >= _ranks.size() or _ranks[k] != 0:
			continue
		var near := 0
		var reach_sq := (p.fight_reach + 0.5) * (p.fight_reach + 0.5)
		for q in foes:
			if is_instance_valid(q) and q.ground_pos.distance_squared_to(p.ground_pos) <= reach_sq:
				near += 1
		pressed[_files[k]] = near >= BEND_PRESS and _lanes.is_empty()
	var ease := BEND_STEP * (0.5 if fore > march_speed() * LOOK * 0.5 else 1.0)  # (while the squad walks forward half as fast: its men make that way too)
	var next := {}
	for f: int in pressed:
		var b: float = _bend.get(f, 0.0)
		b = minf(b + BEND_STEP, BEND_MAX) if bool(pressed[f]) else b - ease
		if b > 0.001:
			next[f] = b
	_bend = next


## How far file `file` is bent back now (0: none).
func file_bend(file: int) -> float:
	return float(_bend.get(file, 0.0))


## Where this squad stands in its block: "left", "centre" or "right" (the banner of a broken line names it).
func place_in_block() -> String:
	return block_place


func _spread() -> float:
	return WarFormation.GAP_SPREAD * ceilf(sqrt(float(maxi(_members.size(), 1)))) * 1.5


## The shape the squad stands in now (WarFormation.Shape): a column on the march, a line facing the foe, the knights' wedge.
func shape() -> int:
	return _shape


## Whether a foe is near enough that the squad stands formed (as a line facing him).
func formed() -> bool:
	return _formed


## Whether the squad has broken and runs (its fled over BREAK_SHARE, until it rallies).
func broken() -> bool:
	return _broken


## Whether its unit rides (the knights' squad: a charge of hooves raises more dust). The Champion sits on a horse only on his road to our front (CX-2-11).
func mounted() -> bool:
	return _unit0 == WarUnits.H4 or _unit0 == WarUnits.H10 or (_unit0 == WarUnits.H9 and riding())


## Whether its lead gallops on a charge (CW3-1).
func _rides() -> bool:
	return mounted()


## The squad's lead's speed on a march now (CW3-2): a block's member reads the block's.
func march_speed() -> float:
	if anchor.is_valid() and _block_march >= 0.0:
		return _block_march
	return ride if riding() else WarPace.march_speed(_slowest(), _pace_scale)


## How fast the lead moved last frame.
func lead_speed_now() -> float:
	return _lead_speed


## A battalion tells its member how fast the block's lead moved this frame and what the block's march speed is; `way_` is the way his place goes when it is not the way he faces (he walks back or across to it).
func set_block_speeds(now: float, march: float, way_ := Vector2.ZERO) -> void:
	_lead_speed = now
	_block_march = march
	_way = way_


## The way the squad's men are drawn: as it faces, but for a block's member on his way back or across to his place in a column that stands, and for a body that has turned about to go to its place (goes()).
func way() -> Vector2:
	if _way != Vector2.ZERO and anchor.is_valid():
		return _way
	return _about if _about != Vector2.ZERO else facing


## The way a figure aims ahead of his slot on the march.
func _ahead() -> Vector2:
	return _way if _way != Vector2.ZERO and anchor.is_valid() else facing


## The rank (0: the front) of the slot `p` holds now; -1 for a figure with none (down, fled, held).
func rank_of(p: Person) -> int:
	if not _slot_of.has(p):
		return -1
	if wide_files > 0:
		return _seat(int(_slot_of[p])) / wide_files  # (of this squad's own rows: fight_row() has the company's)
	return WarFormation.rank_of(_unit0, _shape, _tmpl_n, int(_slot_of[p]), close_gaps())


## Whether `p` holds a slot of the front.
func has_slot(p: Person) -> bool:
	return _slot_of.has(p)


## The ground point `p`'s slot is at (INF for a figure with none); for a man out of the ranks, his rank place.
func slot_of(p: Person) -> Vector2:
	if not _slot_of.has(p):
		var i := out_place(p)
		return rank_world(i) if i >= 0 else Vector2.INF
	return _slot_world(int(_slot_of[p]))


## The places of the men who are in them, as a part of the squad's body (CrusadeDirector._body_points): each at rest, and with `within` of 0 or more each awake who stands that near his place; one who walks to his
## place in a new front (turn_walk) counts where he is, as the ranks who turn do. Whoever flees, is down or is
## in the god's hand is none of it. (flees(), held() and slot_of() written out: the director asks this of a hundred and more men at every look.)
func placed_men(within: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var across := Vector2(-facing.y, facing.x)
	var plain := _bend.is_empty()
	var none_rest := _rest_at.is_empty()
	var turns := not _turn_go.is_empty()
	for p in _members:
		if not is_instance_valid(p) or p.state == DummyEnemy.State.DEAD:
			continue
		var rests := not none_rest and _rest_at.has(p.get_instance_id())
		if not rests and within < 0.0:
			continue
		var m := p.mind
		if m == Person.Mind.PANIC or m == Person.Mind.FLEE or m == Person.Mind.CONFUSED or p.is_down() or (m != Person.Mind.POST and (p.held_by_god() or p.whisper_held())):
			continue
		if turns and not rests and _turn_go.has(p.get_instance_id()):
			out.append(p.ground_pos)
			continue
		var s: int = _slot_of.get(p, -1)
		var slot: Vector2
		if plain and s >= 0 and s < _tmpl.size():
			slot = _lead + (across * _tmpl[s].x - facing * _tmpl[s].y)
		else:
			slot = slot_of(p)
		if rests or (slot != Vector2.INF and p.ground_pos.distance_to(slot) <= within):
			out.append(slot)
	return out


## Where the squad's dust is kicked up (INF when it is not marching or charging): behind the last rank, so the trail follows the column.
func dust_point() -> Vector2:
	if not dust_tail or _broken or offstage or not any_alive() or (current_order != Order.MARCH and current_order != Order.CHARGE) or _lead.distance_to(_point() if _point() != Vector2.INF else _lead) <= 0.05:
		return Vector2.INF
	if anchor.is_valid() and _lead_speed <= MOVE_EPS:
		return Vector2.INF  # (a block's column standing on the road)
	var depth := 0.0
	if not _tmpl.is_empty() and not _members.is_empty():
		depth = _tmpl[_tmpl.size() - 1].y
	if ranks != null and ranks.count_alive() > 0 and not ranks._tpl.is_empty():
		depth = maxf(depth, ranks._tpl[ranks._tpl.size() - 1].y)  # (Crusade War 4: the ranks stand behind the figures: the dust is behind them)
	var at := _lead - facing * (depth + 0.9)
	if rank_layer != null and rank_layer.in_trail() and column_trail.is_valid() and column_back.is_valid():
		at = column_trail.call(PackedFloat32Array([float(column_back.call()) + depth + 0.9]))[0]
	return at if at.x >= WarField.MAP.position.x else Vector2.INF  # (no dust is kicked up beyond the map's edge)


## The figure that carries the squad's banner (the one in the first slot) when the squad is a body of BANNER_MIN or more on the march or in line; null else.
## Of a company's squads the first living one bears its one banner (P19: bears_banner, set by the director).
func banner_carrier() -> Person:
	if wide_files > 0:
		return front_figure() if _carries_banner() and not offstage else null
	if (in_battalion() and not solo_block) or _members.size() < BANNER_MIN or offstage:
		return null  # a battalion's block carries one banner (WarBattalion.banner_carrier)
	return front_figure()


## The figure in the first slot (a living one that is not down), or null while the squad is broken, guarding or crewing: the block's banner stands on him.
func front_figure() -> Person:
	if _broken or current_order == Order.GUARD or current_order == Order.CREW or current_order == Order.ROUT:
		return null
	# (The banners ask this of every squad at every frame: a man is asked how he is only when his slot comes before the best so far, and nobody after the man in the first slot.)
	var best: Person = null
	var best_s := 1 << 30
	for p in _members:
		if not is_instance_valid(p):
			continue
		var k: int = _slot_of.get(p, 1 << 29)
		if k < best_s and p.is_alive() and not p.is_down() and not p.parked:
			best_s = k
			best = p
			if k <= 0:
				break
	return best


## The share of his unit's blow figure `p` strikes with now: the best multiplier of a bearer or Prophet of this squad within AURA_R (their own stats) or of `extra_aura` (1.0 with none), times the squad's own
## share (`blow_base`) and the director's cut.
func aura(p: Person) -> float:
	var best := 1.0
	for a in _auras:
		var h: Person = a[0]
		if is_instance_valid(h) and h.is_alive() and h != p and h.ground_pos.distance_to(p.ground_pos) <= float(a[1]):
			best = maxf(best, float(a[2]))
	if extra_aura.is_valid():
		best = maxf(best, float(extra_aura.call(p)))
	if blow_cut.is_valid():
		best *= float(blow_cut.call(p))
	return best * blow_base


## The blow figure `p` strikes with now: his unit's blow times his aura and the director's cut (what a fight of his would deal; CW3-20's deck melee uses it).
func blow_of(p: Person) -> float:
	return float(_blow.get(p, 0.0)) * aura(p)


## How many of the squad's living figures are fighting now (no list is built: the director counts engagement every look).
func fighting() -> int:
	var n := 0
	for p in _members:
		if is_instance_valid(p) and p.state != DummyEnemy.State.DEAD and p.mind == Person.Mind.FIGHT:
			n += 1
	return n


## The ground points of its living figures who are fighting now, added up, and how many they are: [x, y, n] (the war's light looks for the fight).
func fight_sum() -> Vector3:
	var out := Vector3.ZERO
	for p in _members:
		if is_instance_valid(p) and p.state != DummyEnemy.State.DEAD and p.mind == Person.Mind.FIGHT:
			out += Vector3(p.ground_pos.x, p.ground_pos.y, 1.0)
	return out


## How many of its fighters fight a foe at hand: one who shoots is not in contact with whom he shoots at.
func at_blows() -> int:
	var n := 0
	for p in _members:
		if is_instance_valid(p) and p.state != DummyEnemy.State.DEAD and p.mind == Person.Mind.FIGHT and p.fight_reach <= SHOOTS_FROM:
			n += 1
	return n


## (Here and in the counts below the state is read where is_alive() would be asked: they are made of every squad many times a look.)
func members() -> Array[Person]:
	var live: Array[Person] = []
	for p in _members:
		if is_instance_valid(p) and p.state != DummyEnemy.State.DEAD:
			live.append(p)
	return live


## Arrows came down at `points`: its men out of the ranks who stand within `reach` of one and are not at the blade cover themselves. For the eye alone.
func cover_near(points: PackedVector2Array, reach: float, seconds: float) -> void:
	for p in _members:
		if not is_instance_valid(p) or p.mind == Person.Mind.FIGHT or p.parked or p.state == DummyEnemy.State.DEAD:
			continue
		var g := p.ground_pos
		for at in points:
			if g.distance_squared_to(at) <= reach * reach:
				p.cover(seconds)
				break


## Whether `p` is one of members().
func has_living(p: Person) -> bool:
	return p.is_alive() and _members.has(p)


func alive() -> int:
	return members().size()


## How many were placed at the start.
func started() -> int:
	return _started


## Keeps the squad to at most `files` files across (0 puts its own shape back): the slots change and the figures walk to them.
func narrow(files: int) -> void:
	if max_files == files or wide_files > 0:  # (a company is as wide as it is)
		return
	ranks_stand()
	max_files = files
	var size := maxi(maxi(_started, _members.size() - _out.size()), 1)
	_tmpl = _layout(size)
	_tmpl_n = size
	_indexed = false
	if ranks != null:
		ranks.walk_next = true  # (each walks to his new place: nobody jumps when the block narrows or widens)
	ranks_resync()  # (the ranks behind them keep to the same files)


## The slots again, for a block (close) or a plain squad (its own gaps): the figures stand where the new slots are at once (a battalion forming or letting go).
func reslot() -> void:
	var size := maxi(maxi(_started, _members.size() - _out.size()), 1)
	_tmpl = _layout(size)
	_tmpl_n = size
	_indexed = false
	ranks_resync()
	if in_battalion():
		for p in _members:
			if is_instance_valid(p) and p.is_alive() and p.mind != Person.Mind.FIGHT:
				var k: int = _slot_of.get(p, -1)
				if k >= 0:
					p.ground_pos = _slot_world(k)
					p.warps += 1
					p._sync_position()
	_rest_settle(in_battalion())


## The squad stands at `lead_` facing `face` at once (the deploy places our blocks, it never walks them): every living figure is set on the slot it holds
## (the nearest walkable spot to it), at rest at his post.
func snap(lead_: Vector2, face: Vector2) -> void:
	_lead = lead_
	facing = face.normalized() if face != Vector2.ZERO else facing
	_road_anew()
	ranks_resync()
	if ranks != null:
		ranks.set_down()  # (placed, never walked)
	var grid: WalkGrid = _d.crowd._grid if _d != null and _d.crowd != null else null
	for p in _members:
		if not is_instance_valid(p) or not p.is_alive():
			continue
		var k: int = _slot_of.get(p, -1)
		if k < 0:
			continue
		var at := _slot_world(k)
		if grid != null:
			var w := grid.nearest_walkable(at)
			if w != Vector2.INF:
				at = w
		p.ground_pos = at
		p.warps += 1
		p._sync_position()
		p.anchor = at
	_rest_settle(true)


## The reach of every figure gains `extra` over what it was made with (the hill's archers, spec 4.2): the sight follows it. 0 puts it back.
func set_reach_bonus(extra: float) -> void:
	for p in _members:
		if not is_instance_valid(p):
			continue
		if not _reach0.has(p):
			_reach0[p] = p.fight_reach
		p.fight_reach = float(_reach0[p]) + extra
		_sight[p] = maxf(p.fight_reach + 2.0, SIGHT_MARCH) if p.fight_reach > 1.0 else SIGHT_MARCH


## A battalion's member takes his lead and facing from his place in the block now.
func follow_block() -> void:
	_lead = anchor.call()
	if face_with.is_valid():
		facing = face_with.call()


## Whether a battalion holds this squad in its block.
func in_battalion() -> bool:
	return anchor.is_valid()


## What a battalion reads each frame (no array is built): the pace the slowest figure can make, the lead's pace share while figures straggle, the way to the
## nearest foe seen at the last look (ZERO: none), and how many are alive.
func slowest_pace() -> float:
	return _slowest()


func pace_scale() -> float:
	return _pace_scale


func foe_dir() -> Vector2:
	return _foe_dir


## Whether a living foe stands within `r` of one of its men, figure or rank (a column that waits to form asks).
func foe_within(r: float) -> bool:
	if _d == null or _d.crowd == null or _d.crowd._field == null:
		return false
	var box := Rect2(centre(), Vector2.ZERO)  # (what the squad covers: a deep column reaches far behind its figures)
	for p in _members:
		if is_instance_valid(p) and p.is_alive() and not p.parked:
			box = box.expand(p.ground_pos)
	if ranks != null and ranks.count_alive() > 0:
		var back := ranks_bounds()
		if ranks.any_shown():
			box = box.expand(back.position).expand(back.end)
	for e in _d.crowd._field.fighters_in_radius(box.get_center(), box.size.length() * 0.5 + r):
		var q := e as Person
		if q == null or q.side == 0 or q.side == side or q.inside or q.is_down():
			continue
		if rank_nearest(q.ground_pos, r) >= 0:
			return true
		for p in _members:
			if is_instance_valid(p) and p.is_alive() and not p.parked and p.ground_pos.distance_to(q.ground_pos) <= r:
				return true
	return false


func living() -> int:
	var n := 0
	for p in _members:
		if is_instance_valid(p) and p.state != DummyEnemy.State.DEAD:
			n += 1
	return n


## Crusade War 4: the front (the living Persons but those only out of the ranks for a while); `alive_count` is everyone, the ranks too.
func front_count() -> int:
	return living() - (out_count() if not _out.is_empty() else 0)


## The whole squad on the field: its living fighters and its living ranks.
func alive_count() -> int:
	return living() + (ranks.count_alive() if ranks != null else 0)


## Whether anybody of the squad lives, fighter or rank: alive_count() > 0 without counting them all (every road, block and body is asked at every step).
func any_alive() -> bool:
	if ranks != null and ranks.count_alive() > 0:
		return true
	for p in _members:
		if is_instance_valid(p) and p.state != DummyEnemy.State.DEAD:
			return true
	return false


## Gives the squad its ranks and the layer that draws them (the director makes both; the layer is a child of the figures' y-sorted parent).
func attach_ranks(r: WarRanks, layer: WarRankLayer) -> void:
	ranks = r
	rank_layer = layer
	_ranks_started = r.size()
	ranks_resync()


## Someone of it has been given his number (WarTorches looks for the bearers then).
var looks_new := true


## Everybody's look once the squad stands among the others (WarRanks.look_beside, `stood`: those dressed before). His place is reckoned here: nothing the battle reads is made for it.
func dress_apart(stood: Dictionary) -> void:
	looks_new = true
	var heads := 4 if PeopleArt.looks_of(_fig_spec.get("design", "")) == 4 else 5
	var across := Vector2(-facing.y, facing.x)
	for p in _members:
		if is_instance_valid(p) and _slot_of.has(p) and int(_slot_of[p]) < _tmpl.size():
			var l := _tmpl[_slot_of[p]]
			p.war_look = WarRanks.look_beside(index + 500, _slot_of[p], _lead + across * l.x - facing * l.y, heads, stood)
	if ranks != null:
		for i in ranks.size():
			var l := ranks.local[i]
			ranks.look[i] = WarRanks.look_beside(index, i, _lead + across * l.x - facing * l.y, heads, stood)


## The ranks' points are made for the squad as it stands now: asked for before its shape, its files or its lead is changed, so that each man walks to his new place from where he stands.
func ranks_stand() -> void:
	if ranks != null:
		_sync_ranks()


## The ranks no longer move with the squad: each walks from where he stands to his place (the lead is about to be set down somewhere else).
func ranks_let_go() -> void:
	if ranks != null:
		ranks.let_go()


## How many ranks the squad was made with (a block's column offsets leave room for them).
func started_ranks() -> int:
	return _ranks_started


## The ranks' offsets again for the shape now (a change of shape, a reslot, a snap): behind the `_started` fighters, then the layer draws them afresh.
func ranks_resync() -> void:
	if ranks == null:
		return
	var laid := _ranks_layout(ranks.size())
	ranks.files = int(laid.files)
	ranks.seat0 = _started + seat0 if wide_files > 0 else 0
	ranks.own_files = wide_files > 0
	var offs: Array[Vector2] = laid.offs
	var phases := PackedFloat32Array()
	phases.resize(offs.size())
	for i in offs.size():
		phases[i] = _stagger(offs[i])
	ranks.set_locals(offs, phases)
	if rank_layer != null:
		rank_layer.mark_dirty()


## The places of `n` ranks behind the front as the squad stands now, {"files", "offs": Array[Vector2]}: its company's grid (P4: whatever way it faces), else what the director lays (rank_layout), else the
## formation's own depth.
func _ranks_layout(n: int) -> Dictionary:
	var laid := _ranks_plain(n)
	if not _lanes.is_empty() or not _ceded.is_empty():
		var offs: Array[Vector2] = []
		offs.assign(_aside(PackedVector2Array(laid.offs)))
		laid.offs = offs
	return laid


## _ranks_layout() with no lane in it.
func _ranks_plain(n: int) -> Dictionary:
	var offs: Array[Vector2] = []
	if wide_files > 0:
		for v in _wide(_started, n):
			offs.append(v)
		return {"files": wide_files, "offs": offs}
	var laid: Dictionary = rank_layout.call(self, n) if rank_layout.is_valid() else {}
	if not laid.is_empty():
		offs.assign(laid.offs)
		return {"files": int(laid.files), "offs": offs}
	return {"files": WarFormation.depth_files(_unit0, _shape, _started, n, max_files), "offs": WarFormation.depth_slots(_unit0, _shape, _started, n, close_gaps(), max_files)}


## Where rank `i` stands in the world now (INF without ranks).
func rank_world(i: int) -> Vector2:
	if ranks == null or i < 0 or i >= ranks.size():
		return Vector2.INF
	if rank_layer != null:
		rank_layer.sync_geometry()
	ranks.set_frame(_lead, facing)
	return ranks.world_of(i)


## The ranks' frame as the squad stands now, without the column walk (a read that may lag one clip frame in a column: the shots and centres of the ranks use it).
func _ranks_frame() -> void:
	if rank_layer == null or not rank_layer.in_trail():
		ranks.set_frame(_lead, facing)


## The living rank nearest `at` within `reach` (-1 for none): the cheap read of a shot's aim (no trail walk).
func rank_nearest(at: Vector2, reach: float) -> int:
	if ranks == null or ranks.count_alive() == 0:
		return -1
	_ranks_frame()
	return ranks.nearest(at, reach)


## The living ranks in `box` (ranks_in_radius for a box).
func ranks_in_box(box: Rect2) -> PackedInt32Array:
	if ranks == null or ranks.count_alive() == 0:
		return PackedInt32Array()
	_ranks_frame()
	return ranks.in_rect(box)


## The living ranks within `r` of `at` (the cheap read; a stone's reach).
func ranks_in_radius(at: Vector2, r: float) -> PackedInt32Array:
	if ranks == null or ranks.count_alive() == 0:
		return PackedInt32Array()
	_ranks_frame()
	return ranks.in_radius(at, r)


## `p` leaves the fighters (killed, handed on, released): his place is a hole the ranks fill at the next look (only where ranks stand).
func _note_hole(p: Person) -> void:
	if out_place(p) >= 0:
		_leave_place(p.get_instance_id())
		return
	_own_file.erase(p.get_instance_id())  # (a company looks for its empty places itself: _fill_files)
	if wide_files > 0 or ranks == null or ranks.count_alive() + ranks.count_out() == 0 or not _slot_of.has(p):
		return
	var k := int(_slot_of[p])
	if k >= 0:
		_holes.append(k)


## The fighters whose bodies were freed since the last look (a power or a crack took them off the field): their falls from the roll, by id, and their places from what the dead still hold.
func _reap_freed() -> void:
	for id: int in _roll.keys():
		if not is_instance_id_valid(id):
			var r: Dictionary = _roll[id]
			_fallen.append({"unit": r.unit, "role": r.role, "named_id": int(_name_at.get(int(r.k), -1)), "id": id})
			_roll.erase(id)
			_leave_place(id)
	var men := _slot_of.keys()
	var held := _slot_of.values()
	_slot_of = {}
	for i in men.size():
		if is_instance_valid(men[i]):
			_slot_of[men[i]] = held[i]
		elif wide_files == 0 and ranks != null and ranks.count_alive() + ranks.count_out() > 0:
			_holes.append(int(held[i]))


## Up to HOLES_PER_LOOK places are filled this look; the rest wait for the next.
func _fill_holes() -> void:
	if _broken or current_order == Order.ROUT:
		_holes.clear()  # (a squad that has broken, or runs, wakes no one: its ranks stay where they stand)
		return
	if ranks != null and ranks.detached():
		return  # (the ranks are away on the god's word: the places wait for them)
	var n := mini(_holes.size(), HOLES_PER_LOOK)
	for j in n:
		if step_up(_holes[j]) == null:
			_holes = _holes.slice(j)
			if ranks == null or ranks.count_alive() + ranks.count_out() == 0:
				_holes.clear()
			return  # (none can step up now: the places wait for the men a power still has)
	_holes = _holes.slice(n)


## A rank takes the place of a fighter who fell or left from `hole_slot` (a slot of the squad's template): the front of the file whose column is nearest the fallen man's, else the front of the nearest file that has any rank. The
## CW3 dress has moved the file's rear fighter forward already, so the hole is the back-most fighter place of the file, just before the ranks; the woken figure walks up into it and the ranks behind close up one gap (`settle_file`).
## Null when no rank is left (the squad is what CW3 made). In a company only the hole's own file steps up (P14): null when it has nobody, or nobody who can come now.
func step_up(hole_slot: int) -> Person:
	if ranks == null or _d == null:
		return null
	var ready := {}
	for id: int in _out:  # (a man of the file who is awake already, on his feet and nobody's prisoner, steps up himself: no one is woken to walk past him)
		var q: Variant = _out[id].p
		if is_instance_valid(q) and _able(q as Person):
			ready[int(_out[id].i)] = q
	if ranks.count_alive() == 0 and ready.is_empty():
		return null
	var x := 0.0
	if hole_slot >= 0 and hole_slot < _tmpl.size():
		x = _tmpl[hole_slot].x
	var i := ranks.step_up_for(x, ready) if wide_files == 0 else ranks.front_of_file(_seat(hole_slot) % wide_files, ready)
	if i < 0:
		return null
	var f := ranks.file_of(i)
	if ready.has(i):
		var up: Person = ready[i]
		_leave_place(up.get_instance_id())
		if wide_files > 0:
			_own_file[up.get_instance_id()] = f
		return up  # (the dress gives him the free slot)
	var p := _d.wake_rank(self, i, Wake.STEP_UP)
	if wide_files > 0 and p != null:
		_own_file[p.get_instance_id()] = f
	ranks.settle_file(f)
	if rank_layer != null:
		rank_layer.mark_dirty()
	return p


## A figure made as the squad's own are (stats, blow, sight) standing at `at`, not yet one of its fighters (the director dresses him, then `adopt`s him).
func make_figure(at: Vector2) -> Person:
	return _spawn(_fig_spec, _tint, at)


## make_figure(), of a parked Person of the crowd's (Crowd.park): he stands at `at` itself.
func take_figure(p: Person, at: Vector2) -> void:
	_d.crowd.unpark(p, at)
	p.post = at
	p.anchor = at
	p._target = at
	_outfit(p, _fig_spec, _tint)


## Whether `p` could go where he is sent now: living, on his feet, in nobody's hand and not running scared.
func _able(p: Person) -> bool:
	return p.is_alive() and not (p.is_down() or p.is_frozen() or p.held_by_god() or p.whisper_held() or p.mind == Person.Mind.PANIC or p.mind == Person.Mind.FLEE or p.mind == Person.Mind.CONFUSED)


## `p`, the man of rank `i` (which is OUT: WarRanks.send_out), fights with the squad from his own place for a while; `why` is a Wake. `turns` is the pace of one who was on his way to his place in a new front, 0 for any
## other: he goes on with that walk as a fighter does (_turn_go), so he fights where he is met and not at a place far off; woken by a foe he stands until the squad's next look has seen whom he fights.
func adopt_out(p: Person, i: int, phase: float, why: int, turns := 0.0) -> void:
	_members.append(p)
	if not _rank_k.has(i):
		_rank_k[i] = _started + _woken
		_woken += 1
	_enter(p, _rank_k[i])
	_out[p.get_instance_id()] = {"p": p, "i": i, "why": why, "quiet": 0.0}
	if turns > 0.0:
		_goes_on_turning(p, turns, ranks.world_of(i), why == Wake.CONTACT)
	p.set_walk_phase(phase)


## `p`, a man of the ranks who has woken on his way to his place in a new front, is a fighter of that turn from now on (_turn_go): he walks on at `turns`, his pace as a rank, `place` being about where he goes, and the squad
## waits for him as long as that takes. `waits`: he stands first until the squad's next look.
func _goes_on_turning(p: Person, turns: float, place: Vector2, waits: bool) -> void:
	var pace := clampf(turns, WarPace.DRESS_MIN, _turn_most())
	_turn_go[p.get_instance_id()] = Vector2(_look_clock + LOOK if waits else -1.0, pace)
	_turn_left = maxf(_turn_left, p.ground_pos.distance_to(place) / pace + TURN_WAIT)


## `p`, a man out of the ranks, falls back into his place from where he stands: he is a rank again with the health and the walk phase he has, and no figure of the squad's. False when he holds no place.
## (Whoever owns the Person parks him: WarHost.)
func release_to_rank(p: Person) -> bool:
	var i := out_place(p)
	if i < 0:
		return false
	_sync_ranks()
	var id := p.get_instance_id()
	var clock := 0.0
	var ahead := facing
	if rank_layer != null:
		clock = rank_layer.clock_of(i) - ranks.phase[i]
		ahead = rank_layer.place_dir(i)
	if ranks.put_back(ranks.slot[i], p.ground_pos, p.health, maxf(p._anim, 0.25) - clock, ahead) != i:
		return false
	if p.war_look >= 0:
		ranks.look[i] = p.war_look
	_out.erase(id)
	_fig_at[_rank_k[i]] = i
	_forget(p)
	if rank_layer != null:
		rank_layer.mark_dirty()
	return true


## Nothing of the squad's knows `p` any more (its books are keyed by the figure: he may stand up again as another man).
func _forget(p: Person) -> void:
	var id := p.get_instance_id()
	_members.erase(p)
	for book: Dictionary in [_blow, _role, _unit, _sight, _slot_of, _k_of, _reach0, named]:
		book.erase(p)
	_roll.erase(id)
	_own_file.erase(id)
	_rank_aim.erase(id)
	_on.erase(id)
	_turn_go.erase(id)
	if not _auras.is_empty():
		_auras = _auras.filter(func(a: Array) -> bool: return not is_same(a[0], p))
	if _send_at.has(p):
		_send_to[int(_send_at[p])][0] = null
		_send_at.erase(p)


## `p` joins the squad's fighters, holding template slot `slot` (a slot another fighter holds, or -1, leaves him to the dress: the nearest free place) with the walk phase `phase`. `turns`: as in adopt_out(), for a rank who
## steps up on his way to his place in a new front: his way is about that to the lead, round which the front stands.
func adopt(p: Person, slot: int, phase: float, turns := 0.0) -> void:
	_members.append(p)
	_enter(p, _started + _woken)
	_woken += 1
	if slot >= 0 and not _slot_of.values().has(slot):
		_hold(p, slot)
	if turns > 0.0:
		_goes_on_turning(p, turns, _slot_world(slot), false)
	p.set_walk_phase(phase)


## A shooter with no fighter in reach takes the nearest rank of the other side in reach (the director's `rank_target`): `p` aims at it and `_rank_shots` fires at his swing's rhythm. Nothing in reach: no aim.
func _aim_at_ranks(p: Person, blow: float) -> void:
	if p.fight_reach <= 1.0 or blow <= 0.0 or passive or _d == null or current_order == Order.ROUT or _lead_speed > MOVE_EPS:
		_rank_aim.erase(p.get_instance_id())
		return
	var hit: Dictionary = _d.rank_target(side, p.ground_pos, p.fight_reach)
	if hit.is_empty():
		_rank_aim.erase(p.get_instance_id())
		return
	var id := p.get_instance_id()
	var prev: Dictionary = _rank_aim.get(id, {})
	_rank_aim[id] = {"p": p, "sq": hit.sq, "i": int(hit.i), "in": float(prev.get("in", p.swing_rest())), "rest": bool(hit.get("rest", false))}


## Fires the shooters' rank shots as a fighter fires: a shot every `fight_swing`, the swing shown, the shot flying (the same layer, the same kind); the blow hurts the rank.
func _rank_shots(delta: float) -> void:
	for id: int in _rank_aim.keys():
		var a: Dictionary = _rank_aim[id]
		var pv: Variant = a.p
		if not is_instance_valid(pv) or not (pv as Person).is_alive():
			_rank_aim.erase(id)
			continue
		var p := pv as Person
		if p.mind == Person.Mind.FIGHT or flees(p) or held(p):
			_rank_aim.erase(id)  # (a figure in flight, down, held or fighting a foe takes no aim)
			continue
		a["in"] = float(a.get("in", 0.0)) - delta
		var tsq: WarSquad = a.sq
		var i := int(a.i)
		if float(a["in"]) > 0.0:
			if p.war_fight and float(a["in"]) < WarVolley.FLIGHT.y + WarFight.DRAW:
				_aims(p, tsq, i, bool(a.get("rest", false)), float(a["in"]))
			continue
		if bool(a.get("rest", false)):
			_rest_shot(id, p, tsq, i)  # (A6 fix 1: a man at rest of the front is the row the shot lands on)
			continue
		if tsq == null or tsq.ranks == null or i >= tsq.ranks.size() or not tsq.ranks.is_living(i):
			_rank_aim.erase(id)
			continue
		var to := tsq.rank_world(i)
		if not tsq.ranks.shown(i) or p.ground_pos.distance_to(to) > p.fight_reach + 0.5:  # (CW4 A4 fix 1: a rank gone behind the veil since the aim, a column going home, is no mark)
			_rank_aim.erase(id)
			continue
		a["in"] = p.fight_swing
		p.shoot_at_point(to)
		if _d.hurt_rank(tsq, i, blow_of(p), &"frenzy") and side == SIDE_OURS:
			var k: int = _k_of.get(p, -1)
			if k >= 0:
				_kills[k] = int(_kills.get(k, 0)) + 1  # (a rank brought down by a shot counts for the shooter as a foe does)


## For the eye alone: `p` has his bow on row `i` of `tsq`, whom his blow strikes in `left` seconds.
func _aims(p: Person, tsq: WarSquad, i: int, resting: bool, left: float) -> void:
	if tsq == null:
		return
	if resting:
		if tsq.rest != null and i >= 0 and i < tsq.rest.size() and tsq.rest.is_living(i):
			p.take_aim(tsq.rest.pos[i], left)
	elif tsq.ranks != null and i < tsq.ranks.size() and tsq.ranks.is_living(i) and tsq.ranks.shown(i):
		p.take_aim(tsq.ranks.pos[i], left)  # (as they were last counted: rank_world() would count them anew)


## Crusade War 4 (A6 fix 1, spec 5.2: a shot that lands in a block hits whoever is there): shooter `p` (his aim `id`) shoots the man at rest of `tsq`'s rest row `i`. The man takes it lying, as a rank
## takes a shot (hurt_at_rest); one it would fell wakes, and the shot fells him as it fells a fighter (his fall, his place and the war's count are a fighter's). A row emptied since the aim, or gone out of
## reach, is no mark.
func _rest_shot(id: int, p: Person, tsq: WarSquad, i: int) -> void:
	if tsq == null or tsq.rest == null or i < 0 or i >= tsq.rest.size() or not tsq.rest.is_living(i):
		_rank_aim.erase(id)
		return
	var to := tsq.rest.pos[i]
	if p.ground_pos.distance_to(to) > p.fight_reach + 0.5:
		_rank_aim.erase(id)
		return
	_rank_aim[id]["in"] = p.fight_swing
	p.shoot_at_point(to)
	var blow := blow_of(p)
	var q := tsq.hurt_at_rest(i, blow)
	if q == null:
		return
	q.hurt(blow, p)
	if not q.is_alive() and side == SIDE_OURS and not kill_ledger.has(q.get_instance_id()):
		kill_ledger[q.get_instance_id()] = true  # (no other of ours is credited with him: credit_kills reads the ledger)
		var k: int = _k_of.get(p, -1)
		if k >= 0:
			_kills[k] = int(_kills.get(k, 0)) + 1  # (as for a rank: the shot brought him down)


## The world AABB of the living ranks and the places kept for those who are out (empty with none).
func ranks_bounds() -> Rect2:
	if ranks == null:
		return Rect2()
	_sync_ranks()
	return ranks.bounds()


## The squad's centre: the mean of its living fighters, else the middle of its ranks (its lead point when it has neither).
func centre() -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for p in _members:
		if is_instance_valid(p) and p.state != DummyEnemy.State.DEAD:
			sum += p.ground_pos
			n += 1
	if n > 0:
		return sum / float(n)
	if ranks != null and ranks.count_alive() > 0:  # (CW4: no fighter left, the ranks are the squad)
		_ranks_frame()
		return ranks.centroid()
	return _lead


## Where the squad means to be (the lead point), so a mark can sit there before the figures have gathered.
func lead() -> Vector2:
	return _lead


## How many of its figures were running scared at the last look.
func fled() -> int:
	return _fled


## `n` living figures with no role move to `other` (a ram's fresh crew sent from a footman squad): their blow, unit and sight go with them.
## The figures handed over, fewer than `n` when the squad has fewer to spare; `skip` (a Callable(p) -> bool) names figures that are not to go.
func hand_to(other: WarSquad, n: int, skip := Callable()) -> Array[Person]:
	var out: Array[Person] = []
	var going: Array[int] = []
	for k in _members.size():
		var p: Variant = _members[k]
		if not is_instance_valid(p) or out.size() >= n:
			continue
		var spared := skip.is_valid() and bool(skip.call(p))  # (a figure the god holds takes no job)
		if not spared and p.is_alive() and str(_role.get(p, "")) == "":
			out.append(p)
			going.append(k)
	for p in out:
		wake_man(p, false)  # (A6: a man at rest stands up before he goes; one record for all, A6 fix 1)
	_strike_off(going)
	for p in out:
		_note_hole(p)
		_roll.erase(p.get_instance_id())
		other._members.append(p)
		other._blow[p] = _blow.get(p, 0.0)
		other._role[p] = ""
		other._unit[p] = _unit.get(p, "")
		other._sight[p] = _sight.get(p, SIGHT_MARCH)
		other._enrol(p, -1)
		_blow.erase(p)
		_role.erase(p)
		_unit.erase(p)
		_sight.erase(p)
		_slot_of.erase(p)
	return out


## Crusade War 4 (D3): the figure `p` (a living one with no role) moves to `other` with his blow, unit and sight, as hand_to() does for any of a squad's figures: the builders go to their own
## squad and come back to the one they left. False when `p` is not a plain figure of this squad.
func hand_figure(p: Person, other: WarSquad, slot := -1) -> bool:
	if not _members.has(p) or not is_instance_valid(p) or not p.is_alive() or str(_role.get(p, "")) != "":
		return false
	wake_man(p, false)
	_members.erase(p)
	_own_file.erase(p.get_instance_id())
	other._members.append(p)
	other._blow[p] = _blow.get(p, 0.0)
	other._role[p] = ""
	other._unit[p] = _unit.get(p, "")
	other._sight[p] = _sight.get(p, SIGHT_MARCH)
	_blow.erase(p)
	_role.erase(p)
	_unit.erase(p)
	_sight.erase(p)
	_slot_of.erase(p)
	if slot >= 0 and not other._slot_of.values().has(slot):
		other._hold(p, slot)  # (given back before any look has dressed the squad: he takes the slot he left)
	return true


## Crusade War 4 (I1): `p`, a man out of the ranks (adopt_out), goes to `other` for a while (a builder): his place in the ranks is kept for him, OUT, and he is `other`'s on the roll, so a fall at the
## work is counted once, there. The place he keeps, or -1 when he is no man out of this squad's ranks.
func lend_out(p: Person, other: WarSquad) -> int:
	var i := out_place(p)
	if i < 0 or not hand_figure(p, other):
		return -1
	var id := p.get_instance_id()
	_out.erase(id)
	_roll.erase(id)
	other._enrol(p, -1)
	return i


## Crusade War 4 (I1): `p`, lent out of rank place `i` (lend_out), comes back from `from`: a man out of the ranks again (`why`), who walks to his place and falls in when he has stood there quiet
## (WarHost). False when the place is no longer his (given up meanwhile) or he is not `from`'s to give.
func take_back_out(p: Person, from: WarSquad, i: int, why: int) -> bool:
	if ranks == null or i < 0 or i >= ranks.size() or ranks.state[i] != WarRanks.State.OUT or not is_instance_valid(p) or not from.hand_figure(p, self):
		return false
	from._roll.erase(p.get_instance_id())
	_enter(p, int(_rank_k.get(i, _started + _woken)))
	_out[p.get_instance_id()] = {"p": p, "i": i, "why": why, "quiet": 0.0}
	return true


## Crusade War 4 (I1): the man lent out of rank place `i` will not come back (a builder killed at the work): the place is given up as a fallen man's is, and the file closes over it.
func give_up_place(i: int) -> void:
	if ranks == null or i < 0 or i >= ranks.size() or ranks.state[i] != WarRanks.State.OUT:
		return
	var f := ranks.file_of(i)
	ranks.give_up(i)
	ranks.settle_file(f)
	if rank_layer != null:
		rank_layer.mark_dirty()


## The slot figure `p` holds in this squad's formation (-1 for none).
func slot_index(p: Person) -> int:
	return _slot_of.get(p, -1)


## `list` leave the squad quietly: no fall is recorded for them (the load that climbs down the wall is not dead; a figure lifted off the wall goes back to a squad of the host).
func release_figures(list: Array) -> void:
	var gone := []  # (one freed before he was released has no id to ask for: he is the freed man of the roll that he is among the freed members, whatever the order of the living)
	for id: int in _roll:
		if not is_instance_id_valid(id):
			gone.append(id)
	var freed := 0
	var going: Array[int] = []
	for k in _members.size():
		var p: Variant = _members[k]
		var id := 0
		if is_instance_valid(p):
			id = p.get_instance_id()
		else:
			id = gone[freed] if freed < gone.size() else 0
			freed += 1
		var named_here := false
		for q: Variant in list:
			named_here = named_here or is_same(q, p)  # (not has(): to it one freed man is as good as another)
		if not named_here:
			continue
		going.append(k)
		if is_instance_valid(p):
			wake_man(p, false)
			_note_hole(p)
			p.speed_cap = INF
			p.leash = {}
		else:
			_leave_place(id)
		_roll.erase(id)
		_blow.erase(p)
		_role.erase(p)
		_unit.erase(p)
		_sight.erase(p)
		_slot_of.erase(p)
	_strike_off(going)


## The members at the places `going` (ascending) leave the list; whoever else in it is freed stays for the next look to reap (no typed list takes him any more).
func _strike_off(going: Array[int]) -> void:
	for n in range(going.size() - 1, -1, -1):
		_members.remove_at(going[n])


## Figures that have fallen since the last call, [{unit, role}], for the director's morale: the list is cleared.
func take_fallen() -> Array[Dictionary]:
	var out := _fallen
	_fallen = []
	return out


## Whether `p` is a straggler: away from the squad's lead by more than STRAGGLE (spec 10.1). A man out of the ranks is one when he is that far from his own place: the last rows stand further back than that. One on his way to
## his place in a new front is none, however far it is: the lead has its place in the front at once.
func straggler(p: Person) -> bool:
	if _turn_go.has(p.get_instance_id()):
		return false
	var i := out_place(p)
	return p.ground_pos.distance_to(_lead if i < 0 else rank_world(i)) > STRAGGLE


## The role of `p` in this squad ("", "bearer", "priest", "prophet" or "champion").
func role_of(p: Person) -> String:
	return str(_role.get(p, ""))


## The figures as placed, living or not (read only; the marks walk it without building an array).
func roster() -> Array[Person]:
	return _members


# --- Crusade War 4 (A4): the Great Host on the road ---------------------------------------------------------------------------------

## Whether any of the squad is still beyond the map's west edge (as of its last look).
func coming() -> bool:
	return _coming


## Whether any of its figures is still beyond the map's west edge (its ranks aside: a deep block standing near the edge may keep its back rows beyond it till it marches).
func figures_coming() -> bool:
	return offstage or _parked > 0


func _ranks_veiled() -> int:
	_sync_ranks()
	return ranks.veiled()


## The squad waits beyond the edge from now on: its lead and facing are where it stands (a block's, or its own), its figures stand on their slots there, parked, and its ranks are veiled at the map's edge.
func stay_off() -> void:
	wake_all_rest()
	offstage = true
	_coming = true
	if anchor.is_valid():
		_lead = anchor.call()
		if face_with.is_valid():
			facing = face_with.call()
	_shape = int(shape_from.call()) if shape_from.is_valid() else WarFormation.shape_for(_unit0, wide_files == 0)
	if ranks != null:
		ranks.set_down()  # (set beyond the edge, not walked there)
	_slot_of.clear()
	_tmpl = _layout(maxi(_started, 1)) if wide_files > 0 else WarFormation.slots(_unit0, _shape, maxi(_started, 1), close_gaps())
	_tmpl_n = maxi(_started, 1)
	_indexed = false
	for k in _members.size():
		_hold(_members[k], k)
	ranks_resync()
	if ranks != null:
		ranks.veil_x = WarField.MAP.position.x
	for p in _members:
		if not is_instance_valid(p) or p.parked:
			continue
		var at := _slot_world(int(_slot_of[p]))
		p.ground_pos = Vector2(maxf(at.x, WarField.EDGE_X), at.y)  # (he waits at the map's edge, hidden: he stands up at his slot as it crosses it)
		p.post = p.ground_pos
		p.anchor = p.ground_pos
		_d.crowd.park(p)
		_parked += 1


## The squad sets out from beyond the edge: from now on it steps, and its figures come out at their slots as these cross the edge.
func come_on() -> void:
	offstage = false


func _come_on(delta: float) -> void:
	if _parked > 0:
		var left := 0
		for p in _members:
			if not is_instance_valid(p) or not p.parked or resting(p):
				continue
			var at := _slot_world(int(_slot_of.get(p, 0)))
			if at.x < WarField.EDGE_X or not p.is_alive():
				p.ground_pos = Vector2(maxf(at.x, WarField.EDGE_X), at.y)  # (he waits at the edge, unseen, till his slot crosses it)
				left += 1
				continue
			_d.crowd.unpark(p, at)
			p.post = at
			p.post_straight(at, facing, false)
			p.face_toward(_ahead())
			p.show_walk(LOOK)
			p.modulate.a = 0.0
			_fading[p.get_instance_id()] = p
		_parked = left
	for id: int in _fading.keys():
		var p: Variant = _fading[id]
		if not is_instance_valid(p):
			_fading.erase(id)
			continue
		var c: Color = p.modulate
		c.a = minf(1.0, c.a + delta / FADE_IN)
		p.modulate = c
		if c.a >= 1.0:
			_fading.erase(id)


## The middle of the ranks that can be seen (INF when none can): a squad of ranks alone is marked there.
func shown_centre() -> Vector2:
	if ranks == null or ranks.count_alive() == 0:
		return Vector2.INF
	_sync_ranks()
	return ranks.shown_mean()


## How fast a body that carries ranks may wheel when its farthest rank stands `reach` from the point it wheels about (radians a second).
static func wheel_rate(reach: float) -> float:
	return minf(TURN_RATE, WHEEL_RUN / maxf(reach, 0.01))


## Whether the squad carries ranks now (living ones): only such a body wheels slower than TURN_RATE.
func carries_ranks() -> bool:
	return ranks != null and ranks.count_alive() > 0


## How far its farthest living rank stands from a point `off` ahead of its lead in its frame (x across, y back: a block's lead, for a member at that offset), as of its last look and again as
## soon as its ranks are more or fewer or laid out anew (a column that joins deepens it at once). The corner of the box they stand in (rank_box_now: the men still walking up from far off count
## by their places only).
func rank_reach(off: Vector2) -> float:
	if ranks != null and (ranks.size() != _box_n or ranks.layout != _box_layout):
		_box_n = ranks.size()
		_box_layout = ranks.layout
		_rank_box = rank_box_now()
	var across := maxf(absf(off.x + _rank_box.position.x), absf(off.x + _rank_box.end.x))
	return Vector2(across, maxf(absf(off.y + _rank_box.position.y), absf(off.y + _rank_box.end.y))).length()


## How far the farthest slot of its figures stands from its lead (the template; 0 with none): how far a turn of its facing swings them.
func front_reach() -> float:
	if _tmpl != _reach_tmpl:
		_reach_tmpl = _tmpl.duplicate()
		_reach_front = 0.0
		for v in _tmpl:
			_reach_front = maxf(_reach_front, v.length())
	return _reach_front


var _reach_tmpl := PackedVector2Array()  # (the places front_reach() was last asked of, and its answer)
var _reach_front := 0.0


## The box the living ranks fill in the squad's frame (x across, y back): their places, and where those at or near theirs stand now (a rank that steps up a row). A man still walking up from
## farther off (a column that fell in on the move far behind) counts by his place only: the frame's turn does not swing him (A4 fix 2). Empty with none.
func rank_box_now() -> Rect2:
	return ranks.box_local() if ranks != null and ranks.count_alive() > 0 else Rect2()


## How deep the squad stands behind its lead now (its figures' slots and its ranks' places): where a column falls in behind it.
func depth_now() -> float:
	var depth := 0.0
	if not _tmpl.is_empty() and not _members.is_empty():
		depth = _tmpl[_tmpl.size() - 1].y
	if ranks != null:
		for i in ranks.size():
			if ranks.is_living(i) or ranks.state[i] == WarRanks.State.OUT:
				depth = maxf(depth, ranks.local[i].y)
	return depth


## The director lays the ranks other places than before (rank_layout): each goes there from where he is, carried along with the squad.
func lay_ranks_anew() -> void:
	if ranks == null:
		return
	var was := rank_points_now()
	ranks_resync()
	walk_from(was)


## Those of its figures who fell and are not yet told (the director's look takes them): neither living nor in the war's count of the fallen until then.
func untold() -> int:
	var n := _fallen.size()
	for p in _members:
		if not is_instance_valid(p) or not p.is_alive():
			n += 1
	return n


## Where each rank stands in the world now (exact), for a change of places the ranks walk (walk_from). Empty without living ranks.
func rank_points_now() -> PackedVector2Array:
	if ranks == null or ranks.count_alive() == 0:
		return PackedVector2Array()
	_sync_ranks()
	return ranks.pos.duplicate()


## The living ranks walk from `was` (rank_points_now() before the change) to their new places.
func walk_from(was: PackedVector2Array) -> void:
	if ranks == null or was.size() != ranks.size():
		return
	var pace := ranks.run_max
	ranks.run_max = 0.0  # (their new places are asked for, not walked to)
	if rank_layer != null:
		rank_layer.resync()
	_sync_ranks()
	ranks.walk_from(was, rank_layer.place_dir if rank_layer != null else func(_i: int) -> Vector2: return facing)
	ranks.run_max = pace
	if rank_layer != null:
		rank_layer.mark_dirty()


## The ranks `list` of `other` (a column of ranks that has come up behind this squad) fall in behind its own: each takes the free place nearest where he stands and walks there; a man of them who is out
## of the ranks for a while is this squad's man out from now on. Nobody is made, nobody is lost.
func take_in(other: WarSquad, list: PackedInt32Array) -> void:
	if list.is_empty() or ranks == null:
		return
	var was := rank_points_now()
	other._sync_ranks()
	var n0 := ranks.size()
	var n := n0 + list.size()
	var held := {}
	for i in n0:
		if ranks.is_living(i) or ranks.state[i] == WarRanks.State.OUT:
			held[ranks.slot[i] - ranks.first_slot] = true
	var offs: Array[Vector2] = _ranks_layout(n).offs
	var across := Vector2(-facing.y, facing.x)
	var mine := PackedVector2Array()  # where each of them stands in this squad's frame
	for i in list:
		var rel := other.ranks.pos[i] - _lead
		mine.append(Vector2(rel.dot(across), -rel.dot(facing)))
	var places := PackedInt32Array()
	places.resize(list.size())
	places.fill(-1)
	var left := list.size()
	for k in offs.size():
		if left == 0:
			break
		if held.has(k):
			continue
		var best := -1
		for j in list.size():
			if places[j] < 0 and (best < 0 or mine[j].distance_squared_to(offs[k]) < mine[best].distance_squared_to(offs[k])):
				best = j
		places[best] = k
		left -= 1
	var at := PackedVector2Array()
	for i in list:
		at.append(other.ranks.pos[i])
	var outs := {}  # their index there -> the out row of the man
	for id: int in other._out:
		outs[int(other._out[id].i)] = id
	var made := ranks.adopt_rows(other.ranks, list, places, at, _lead, facing)
	_ranks_started += list.size()
	was.resize(n)
	for j in list.size():
		was[n0 + j] = at[j]
	ranks_resync()
	for j in list.size():
		ranks.phase[made[j]] = other.ranks.phase[list[j]]  # (each keeps his own step)
	walk_from(was)
	for j in list.size():
		if not outs.has(list[j]):
			continue
		var id: int = outs[list[j]]
		var row: Dictionary = other._out[id]
		var p: Variant = row.p
		other._out.erase(id)
		if not is_instance_valid(p):
			give_up_place(made[j])  # (his body is gone: his place closes, and his fall is `other`'s to tell, whose roll still has him)
			continue
		var man := p as Person
		_blow[man] = other._blow.get(man, 0.0)
		_role[man] = ""
		_unit[man] = other._unit.get(man, _unit0)
		_sight[man] = other._sight.get(man, SIGHT_MARCH)
		other._forget(man)
		_members.append(man)
		_rank_k[made[j]] = _started + _woken
		_woken += 1
		_enter(man, _rank_k[made[j]])
		_out[id] = {"p": man, "i": made[j], "why": int(row.why), "quiet": 0.0}
	other.ranks.veil_x = -INF
	if other.rank_layer != null:
		other.rank_layer.mark_dirty()


# --- Crusade War 4 (A6): the front at rest ------------------------------------------------------------------------------------------

## Whether `p` is one of the front at rest: his Person parked, a row of the rest store standing at his slot, drawn by the rest layer.
func resting(p: Person) -> bool:
	return not _rest_at.is_empty() and _rest_at.has(p.get_instance_id())


## How many of the front rest now.
func resting_count() -> int:
	return _rest_at.size()


## The rest store's row of `p` (-1: he is awake).
func rest_row(p: Person) -> int:
	return int(_rest_at.get(p.get_instance_id(), -1))


## Whether the front may rest now: a squad of a kind that rests (`rests`) in the host, no crew (passive), nobody mounted, not the Champion's; all of it on the map, whole, on the march, holding, pressing
## or shooting (a charge, a rout, a guard or a crew wakes it), its ranks not away on the god's word nor round a hole, not held at a hazard's edge.
func _may_rest() -> bool:
	return rests and host != null and rank_layer != null and not passive and not _rides() and not offstage and _parked == 0 and not _broken and not halted \
		and (current_order == Order.MARCH or current_order == Order.HOLD or current_order == Order.PRESS or current_order == Order.SHOOT) \
		and (ranks == null or (not ranks.detached() and ranks.loose_count() == 0))


## Whether the man `p` may go for a foe at his blade by his place alone (_may_engage with no foe at hand): a shield line's fighting rows, every man of a loose or shooting body.
## A shield line's row is read from the keyed table (fight_row), never from _index(): the look's own cache is built when the look wants it, not earlier by the rest's question.
func _engages(p: Person) -> bool:
	return _may_engage(p, _no_foes)


## The nearest foe of the rest look's reads (_body_at and _body_kind, _foe_ranks) who wakes a man standing at `at` by his reaches `rr` (_reaches), or keeps a man awake: the square of his distance, INF
## for none. A foe up on the wall's deck counts only for one who strikes at the deck (a rank's reach, rr.z, of his own).
func _foe_gap(at: Vector2, rr: Vector3) -> float:
	var best := INF
	var deck := rr.z > 0.0  # (one who waits behind the fighting rank strikes nobody up on the deck)
	var r2 := rr.x * rr.x
	var s2 := rr.y * rr.y
	for j in _body_at.size():
		var kind := _body_kind[j]
		if not deck and (kind & 2) != 0:
			continue
		var d := _body_at[j].distance_squared_to(at)
		if d < best and d <= (s2 if (kind & 1) != 0 else r2):
			best = d
	if deck:
		var k2 := rr.z * rr.z
		for g in _foe_ranks:
			var d := g.distance_squared_to(at)
			if d < best and d <= k2:
				best = d
	return best


## A foe body's kind for the rest look's reads: bit 1 a shooter (reach > 3), bit 2 up on the wall's deck.
static func _kind_of(q: Person) -> int:
	return (1 if q.fight_reach > 3.0 else 0) | (2 if q.deck_h > 0.0 else 0)


## The reaches _foe_gap goes by for `p` (`waking`, or awake: REST_MORE farther, so a man does not rest at the edge of where he would wake): x for a foe on the ground, y for a foe who shoots, z for a foe's
## rank (-1: a rank wakes him only as it comes to his blade, as the host's contact wake has it). A shooter goes by his shot (a foe or a rank in range keeps him awake). A man who may go for a foe by his
## place goes by how far his look takes one (_nearest): his sight, a foe's shooter farther off in a hold (SIGHT_SHOOTER), but a tethered man no farther than his tether (A6 fix 1: _tether); and by the
## foe's ranks at CONTACT_WAKE_R. A man of a shield line behind its fighting rows, who waits, by his blade: a foe on the ground within CONTACT_WAKE_R, as the ranks behind him wake.
func _reaches(p: Person, waking: bool) -> Vector3:
	var more := 0.0 if waking else REST_MORE
	if p.fight_reach > 1.0:
		var r := maxf(_sight_for(p), p.fight_reach + 0.5) + WAKE_PAD + more
		return Vector3(r, r, r)
	if _engages(p):
		var body := _sight_for(p)
		var shot := maxf(body, SIGHT_SHOOTER) if current_order == Order.HOLD else body
		var tie := _tether(p)
		if tie >= 0.0:
			body = minf(body, tie)
			shot = minf(shot, tie)
		return Vector3(body + WAKE_PAD + more, shot + WAKE_PAD + more, WarHost.CONTACT_WAKE_R + WAKE_PAD + more)
	var w := WarHost.CONTACT_WAKE_R + (0.0 if waking else REST_MORE_W)
	return Vector3(w, w, -1.0)


## How far from his slot `p`'s look takes a foe (A6 fix 1: _nearest's `lim`, his leash (_leash_for) and his reach), at least CONTACT_WAKE_R; -1 for a man who is not tethered.
func _tether(p: Person) -> float:
	if not (hold_line or loose) or current_order == Order.GUARD or current_order == Order.CREW or current_order == Order.ROUT:
		return -1.0
	return maxf(_leash_for(p) + p.fight_reach, WarHost.CONTACT_WAKE_R)


## Whether a foe of `near` (fighters of the foe's) keeps `p` awake by the front's rest rule (_foe_gap, as for a man awake): what WarHost asks of a man out of the ranks before he falls back in.
## Ruling (A6 fix 1, Task 4): a man out of the ranks goes by his row as any man does: in a fighting row by his tether, behind them a foe within CONTACT_WAKE_R + REST_MORE_W (2.0) keeps him out, as
## it keeps a man behind the fighting rows (test_war_wake's "a foe near" stands at 1.8 for it).
## `noted`: note_foes() has them already.
func foe_keeps_awake(p: Person, near: Array[Person], noted := false) -> bool:
	if not noted:
		note_foes(near)
	var rr := _reaches(p, false)
	var at := p.ground_pos
	var deck := rr.z > 0.0
	for j in _body_at.size():  # (_foe_gap() < INF, done with the first foe who is near enough)
		var kind := _body_kind[j]
		var r := rr.y if (kind & 1) != 0 else rr.x
		if _body_at[j].distance_squared_to(at) <= r * r and (deck or (kind & 2) == 0):
			return true
	return false


## The foes of `near`, noted once for every man foe_keeps_awake() is asked about at one look.
func note_foes(near: Array[Person]) -> void:
	_body_at.resize(0)
	_body_kind.resize(0)
	_foe_ranks.resize(0)
	for q in near:
		_body_at.append(q.ground_pos)
		_body_kind.append(_kind_of(q))


## Whether nothing has hold of `p` but his squad: at his post on his feet, in nobody's hand, nothing on him, no power reaching into his ground since the host's last look, struck by nobody of late; no
## man of a role or a name, nobody out of the ranks.
func _restful(p: Person) -> bool:
	if p.mind != Person.Mind.POST or p.state != DummyEnemy.State.WANDER or p.fight_target != null or p.inside or p.deck_h > 0.0:
		return false
	if p.wait > 0.0 or p.is_down() or p._frozen > 0.0 or p.sick_left > 0.0 or p.badge_left > 0.0 or p.scorched_left > 0.0:
		return false
	if not p.statuses.is_empty() or not p.carried_laws.is_empty() or p.law != null:
		return false
	if named.has(p) or str(_role.get(p, "")) != "" or out_place(p) >= 0:
		return false
	for held: Variant in p.pace_holds:
		if int(held) != get_instance_id() and float(p.pace_holds[held]) < 0.999 and (_d == null or int(held) != _d.get_instance_id()):
			return false  # (something has him by the legs)
	if p.struck_by != null and _d != null and _d.crowd != null and _d.crowd.clock() - p.struck_at <= THREAT_MEMORY:
		return false
	return host == null or not host.touched(p.ground_pos)


## Whether a hazard (WarHazards: a pit, a ford's ditch, a fire) lies within HAZARD_BERTH of the squad's men, `active` and `lying`.
func _hazard_near(active: Array[Person], lying: Array[Person]) -> bool:
	var hz: WarHazards = ranks.hazards if ranks != null else null
	if hz == null or hz.count() == 0:
		return false
	var box := Rect2(_lead, Vector2.ZERO)
	for p in active:
		box = box.expand(p.ground_pos)
	for p in lying:
		box = box.expand(p.ground_pos)
	return not hz.near_box(box, HAZARD_BERTH).is_empty()


## Whether this squad's front man carries the banner its block or itself shows (WarBanners): he never rests.
func _carries_banner() -> bool:
	if wide_files > 0 or (in_battalion() and not solo_block):
		return bears_banner.is_valid() and bool(bears_banner.call())
	return _members.size() >= BANNER_MIN


## The place of template slot `k` in the frame (x across, y back), its file's bend with it.
func _rest_local(k: int) -> Vector2:
	var l: Vector2 = _tmpl[k]
	if not _bend.is_empty():
		_index()
		l.y += float(_bend.get(_files[k], 0.0))
	return l


## One look at the front's rest (the end of _look): the resting walk to their slots as they are now; those with a foe near, or with something on them, wake; the quiet of the awake who hold their
## places rest after REST_QUIET, RESTS_PER_LOOK at most at one look. A man with a foe within CONTACT_WAKE_R wakes at once; of the others WAKES_PER_LOOK wake, the nearest danger first (A6 fix 1, I2).
func _rest_look(active: Array[Person], lying: Array[Person], foes: Array[Person]) -> void:
	if not _may_rest() or _hazard_near(active, lying):
		wake_all_rest()
		_calm.clear()
		return
	var changed := false
	if rest != null:
		rest.set_frame(_lead, facing)
		for p in lying:
			var k: int = _slot_of.get(p, -1)
			var i := rest_row(p)
			if k < 0 or k >= _tmpl.size():
				wake_man(p, false)  # (he holds no slot of the front now)
				changed = true
				continue
			var l := _rest_local(k)
			if rest.local[i].distance_to(l) > REST_SHIFT:
				wake_man(p, false)  # (his place has gone elsewhere: he walks there on his own feet)
				changed = true
			else:
				rest.place(i, l)
	# The banner's man never rests: the first slot's (A6 fix 1: one at rest who has come to it stands up, so the banner does not go to another awake man and jump back when he wakes).
	var keep: Person = null
	if _carries_banner():
		keep = _first_in_slot()
		if keep != null and resting(keep):
			wake_man(keep, false)
			changed = true
	# Who is asked: the men at rest (each may wake) and the quiet awake on their slots (each may rest); with none of either the foe is not looked for.
	var may: Array[Person] = []
	for p in active:
		if p != keep and _restful(p) and _slot_of.get(p, -1) >= 0 and p.ground_pos.distance_to(_slot_world(int(_slot_of[p]))) <= LOCK_REACH:
			may.append(p)
	var asked: Array[Person] = []
	for p in lying:
		if resting(p):
			asked.append(p)
	if asked.is_empty() and may.is_empty():
		_calm.clear()
		if changed:
			rest_layer.record_soon()
		return
	var n_lying := asked.size()
	asked.append_array(may)
	# Each man's reaches, once (the men at rest by their wake reach, the awake by their rest reach), and the foe near them no farther than the farthest of those: his fighters and his front at rest, and
	# his ranks.
	_reach_of.resize(asked.size())
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var far_body := 0.0
	var far_rank := -1.0
	for j in asked.size():
		var p := asked[j]
		var rr := _reaches(p, j < n_lying)
		_reach_of[j] = rr
		lo = lo.min(p.ground_pos)
		hi = hi.max(p.ground_pos)
		far_body = maxf(far_body, maxf(rr.x, rr.y))
		far_rank = maxf(far_rank, rr.z)
	var round_ := Rect2(lo, hi - lo)
	var box := round_.grow(far_body)
	_body_at.resize(0)
	_body_kind.resize(0)
	_foe_ranks.resize(0)
	for q in foes:
		var g := q.ground_pos
		if box.has_point(g):
			_body_at.append(g)
			_body_kind.append(_kind_of(q))
	host.foe_points(self, box, _body_at, _body_kind, round_.grow(far_rank) if far_rank > 0.0 else Rect2(), _foe_ranks)
	# Who wakes: a man with a foe within CONTACT_WAKE_R at once, whatever the count; of the others, those with something on them first, then those with a foe in reach, the nearest first: WAKES_PER_LOOK.
	var woke := 0
	var waiting := 0
	var contact := WarHost.CONTACT_WAKE_R * WarHost.CONTACT_WAKE_R
	_gap.resize(n_lying)
	for j in n_lying:
		var p := asked[j]
		var g := _foe_gap(p.ground_pos, _reach_of[j])
		_gap[j] = -1.0  # (-1: wakes now, or not at all; else the square of his danger's distance, 0 for one with something on him)
		if g <= contact:
			wake_man(p, false)
			woke += 1
		elif not _restful(p):
			_gap[j] = 0.0
			waiting += 1
		elif g < INF:
			_gap[j] = g
			waiting += 1
	var took := 0
	while took < WAKES_PER_LOOK and waiting > 0:
		var best := 0
		var best_g := INF
		for j in n_lying:
			if _gap[j] >= 0.0 and _gap[j] < best_g:
				best_g = _gap[j]
				best = j  # (a tie goes to the first asked: the roll's order)
		wake_man(asked[best], false)
		_gap[best] = -1.0
		took += 1
		waiting -= 1
	woke += took
	var calm := {}
	var rested := 0
	for j in range(n_lying, asked.size()):
		var p := asked[j]
		if _foe_gap(p.ground_pos, _reach_of[j]) < INF:
			continue
		var id := p.get_instance_id()
		var since: float = _calm.get(id, _look_clock)
		if _look_clock - since >= REST_QUIET - 0.001 and rested < RESTS_PER_LOOK and rest_man(p, false):
			rested += 1
			continue
		calm[id] = since
	_calm = calm
	if changed or woke > 0 or rested > 0:
		rest_layer.record_soon()  # (one record for all who rested or woke: _rest_step's tick makes it this frame)


## The living man on his feet who holds the lowest slot, awake or at rest (front_figure() asks only the awake: the banner stands on a man on the field), or null.
func _first_in_slot() -> Person:
	var best: Person = null
	var best_s := 1 << 30
	for p in _members:
		if is_instance_valid(p) and p.is_alive() and not p.is_down() and (not p.parked or resting(p)):
			var k: int = _slot_of.get(p, 1 << 29)
			if k < best_s:
				best_s = k
				best = p
	return best


## A blow of `amount` (a shot, a stone) lands on the man at rest of row `i` (A6 fix 1, spec 5.2: what lands in a block hits whoever is there): he takes it lying, as a rank takes one, and rests on
## (null). A blow that would fell him wakes him where his row stood, and he is the caller's to strike as a fighter is struck: his fall, his place and the war's count are a fighter's. Null too for an
## empty row.
func hurt_at_rest(i: int, amount: float) -> Person:
	var v: Variant = _rest_man.get(i)
	if v == null or not is_instance_valid(v):
		return null
	var p := v as Person
	if p.health - amount > 0.0:
		p.health -= amount
		rest.hp[i] = p.health
		return null
	return wake_row(i, false)


## The man at rest nearest `at` within `reach`, his rest row (-1 for none): the cheap read of a shot's aim (CrusadeDirector.rank_target), as rank_nearest is for the ranks.
func rest_nearest(at: Vector2, reach: float) -> int:
	if _rest_man.is_empty() or rest == null:
		return -1
	rest.set_frame(_lead, facing)
	return rest.nearest(at, reach)


## The men at rest whose bodies were freed while they lay (A6 fix 1, I3): their rows are emptied and their books cleaned, by the ids kept for the rows.
func _reap_rest() -> void:
	var gone := PackedInt32Array()
	for i: int in _rest_man:
		var v: Variant = _rest_man[i]
		if not is_instance_valid(v):
			gone.append(i)
	for i in gone:
		_rest_man.erase(i)
		_rest_at.erase(int(_rest_id.get(i, 0)))
		_rest_id.erase(i)
		rest.kill(i, WarRanks.State.GONE)
	if not gone.is_empty():
		rest_layer.record_soon()


## The rest store and its layer (the squad's ranks' unit and look; a sibling of the rank layer), and the host's block for it, made the first time a man rests. False when the squad cannot have one.
func _rest_ready() -> bool:
	if rest != null:
		return true
	if ranks == null or rank_layer == null or host == null:
		return false
	var n := maxi(maxi(_tmpl.size(), _started), _members.size()) + REST_SPARE
	rest = WarRanks.new()
	rest.setup(ranks.unit, side, ranks.design, 0, n, 1, ranks.hp_full)
	for i in n:
		rest.kill(i, WarRanks.State.GONE)  # (every row empty: a man who rests takes one)
	rest.set_frame(_lead, facing)
	rest_layer = WarRankLayer.new()
	rest_layer.name = "WarRest"
	rest_layer.rigid = true
	rest_layer.setup(self, rest, ranks.design, rank_layer.tint)
	var parent := rank_layer.get_parent()
	if parent != null:
		parent.add_child(rest_layer)
	host.add_rest(self)
	return true


## `p`, a front man awake at his slot, rests: a row of the rest store takes him from where he stands (his health, the walk frame he shows), steps to his slot, and his Person is parked. False when
## no row is free.
func rest_man(p: Person, draw := true) -> bool:
	if not _rest_ready() or not _slot_of.has(p):
		return false
	var i := -1
	for k in rest.size():
		if rest.state[k] == WarRanks.State.GONE:
			i = k
			break
	if i < 0:
		return false
	rest.set_frame(_lead, facing)
	var clock := rest_layer.clock_of(i) - rest.phase[i]
	rest.seat(i, _rest_local(int(_slot_of[p])), p.ground_pos, p.health, maxf(p._anim, 0.25) - clock, facing)
	rest.look[i] = maxi(p.war_look, 0)
	p.cover_until = -1.0
	var id := p.get_instance_id()
	_rest_at[id] = i
	_rest_man[i] = p
	_rest_id[i] = id
	if _send_at.has(p):
		_send_to[int(_send_at[p])][0] = null  # (the route he was to take waits for nobody)
		_send_at.erase(p)
	if p.mind == Person.Mind.FIGHT:
		p.stop_fighting()
	_d.crowd.park(p)
	if draw:
		rest_layer.record_now()
	else:
		rest_layer.record_soon()
	return true


## `p`, a front man at rest, wakes: his Person stands where his row stands, facing the squad's way, on the row's walk frame, and the row is empty again. The squad's look sends him on as any of its men.
func wake_man(p: Person, draw := true) -> void:
	var i := rest_row(p)
	if i >= 0:
		wake_row(i, draw)


## The man of rest row `i` wakes (wake_man): his Person, or null when the row holds nobody. `draw` records the layer at once (false: once before the frame is drawn, however many wake: record_soon).
func wake_row(i: int, draw := true) -> Person:
	var v: Variant = _rest_man.get(i)
	if v == null:
		return null
	_rest_man.erase(i)
	var id := int(_rest_id.get(i, 0))
	_rest_id.erase(i)
	if not is_instance_valid(v):
		_rest_at.erase(id)  # (A6 fix 1, I3: a man freed at rest leaves no book)
		rest.kill(i, WarRanks.State.GONE)
		if draw:
			rest_layer.record_now()
		else:
			rest_layer.record_soon()
		return null
	var p := v as Person
	_rest_at.erase(p.get_instance_id())
	rest.set_frame(_lead, facing)
	var at := rest_layer.world_of(i)
	var phase := rest_layer.clock_of(i)
	var walking := rest_layer.anim_of(i) != WarRankLayer.ANIM_IDLE
	rest.kill(i, WarRanks.State.GONE)
	if draw:
		rest_layer.record_now()
	else:
		rest_layer.record_soon()
	_d.crowd.unpark(p, at)
	p.post = at
	p.post_straight(at, facing, false)
	p.face_toward(way() if way() != Vector2.ZERO else facing)
	if p.lights != null:
		p.take_light()
	p._stride = false  # (the stride he had when he lay down is no step of his now: he shows the clip the row showed)
	p.walk_anim_until = p._life_t + LOOK if walking else -1.0
	p.set_walk_phase(phase)
	_calm.erase(p.get_instance_id())
	return p


## Every man at rest wakes (the squad charges, breaks, leaves the field, is turned, hands figures on).
func wake_all_rest() -> void:
	if _rest_man.is_empty():
		return
	var rows := _rest_man.keys()
	rows.sort()
	for i: int in rows:
		wake_row(i, false)
	rest_layer.record_now()


## The resting stand where their rows stand: their Persons' points (the squad's middle, a stone's reach, the director's reads) follow the rows each frame; the rest layer's turn.
func _rest_step(delta: float) -> void:
	if rest_layer == null:
		return
	if _rest_man.is_empty() and rest_layer.shown_last() == 0:
		return
	rest_layer.tick(delta)
	if _rest_man.is_empty():
		return
	if _lead == _rest_synced.lead and facing == _rest_synced.facing and rest.stepping() == 0 and _rest_synced.n == _rest_man.size() and _rest_synced.stepped == 0:
		return  # (nothing of the rows has moved since the last frame)
	_rest_synced.lead = _lead
	_rest_synced.facing = facing
	_rest_synced.n = _rest_man.size()
	_rest_synced.stepped = rest.stepping()
	rest.set_frame(_lead, facing)
	rest.refresh()
	for i: int in _rest_man:
		var v: Variant = _rest_man[i]
		if is_instance_valid(v):
			(v as Person).ground_pos = rest.pos[i]


## The night is over: the men at rest (in no list of the crowd's) and the rest layer are freed.
func free_rest() -> void:
	for i: int in _rest_man:
		var v: Variant = _rest_man[i]
		if is_instance_valid(v):
			if (v as Person).is_inside_tree():
				(v as Person).queue_free()
			else:
				(v as Person).free()
	_rest_man.clear()
	_rest_at.clear()
	_rest_id.clear()
	_calm.clear()
	if is_instance_valid(rest_layer):
		if rest_layer.is_inside_tree():
			rest_layer.queue_free()
		else:
			rest_layer.free()
	rest_layer = null
	rest = null


## The rows of the men at rest take their slots' places in the frame as they are now: set on them (`now`: the squad's figures were set down) or walking there.
func _rest_settle(now: bool) -> void:
	if _rest_man.is_empty():
		return
	rest.set_frame(_lead, facing)
	for i: int in _rest_man:
		var v: Variant = _rest_man[i]
		if not is_instance_valid(v):
			continue
		var k: int = _slot_of.get(v, -1)
		if k >= 0 and k < _tmpl.size():
			rest.place(i, _rest_local(k), now)
	rest_layer.mark_dirty()
