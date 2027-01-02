class_name Person
extends DummyEnemy
## A citizen or a soldier of Aldermere: the same unit every effect already kills, knocks, pulls, freezes and
## lifts, with a brain that walks the town's paths. Citizens go calm -> panicked -> fleeing -> escaped, queueing
## at the gates on the way out. Soldiers hold a post, march to the Citadel when the rally sounds, and never flee.

enum Mind { CALM, PANIC, FLEE, POST, RALLY, HOLD, OBSERVE, RECOVER, REGROUP, DUTY, ASSIST, SHELTER, CONFUSED, WHISPERED,
	COMPELLED, FIGHT, ASLEEP }
## What a citizen is trying to do (v0.04), read from its mind: going about its day, stopping to look at something,
## running from danger nearby, evacuating through a gate, or cautiously returning once a danger has passed.
enum Intent { ROUTINE, OBSERVE, LOCAL_FLEE, REGROUP, EVACUATE, REROUTE, RECOVER, ASSIST, SHELTER, CONFUSED, WHISPERED,
	GATHER, FRENZY }
## How much a citizen knows of the danger (v0.04's awareness levels; Emergency and Collapse come with the staged
## alarm).
enum Awareness { UNAWARE, CONCERNED, THREATENED, EMERGENCY, COLLAPSE }
## A soldier's role (v0.07): none (the Citadel's guard and anyone over the profile's counts), marshal at a way out,
## escort for a responder, or rescue squad; v0.10 M3's Lantern Knight, Broken Lanterns' shrine guard.
enum Corps { NONE, MARSHAL, ESCORT, RESCUE, KNIGHT }

const PANIC_SPEED := 1.6
const FLEE_SPEED := 1.2
## How long a fright can last before it settles even if the person never reached safety (walled in, a path that
## keeps closing).
const PANIC_SECONDS := 12.0
## A local flight runs to this far beyond the threat's radius (plus up to LOCAL_FLEE_JITTER more).
const LOCAL_FLEE := 3.0
const LOCAL_FLEE_JITTER := 2.0
## A frightened person still inside the threat's radius plus this is not yet safe.
const THREAT_MARGIN := 1.5
## Seconds a person freezes when something turns them to PANIC from another mind (v0.11.2, spec §3.3), before they run. Each
## person's own value, fixed by their rng seed (startle_seconds()).
const STARTLE := Vector2(0.4, 0.8)
## Closer than this (tiles) to what frightened it, a startled citizen cowers; farther, it points and shouts (drawing only).
const COWER_REACH := 3.0
## The flinch of a steadied person (fair life, 2026-11-20): a man told there is nothing to fear still turns at a blow. He
## freezes his own startle_seconds() facing it and stares at it until FLINCH_SECONDS from the start, then carries on. He
## never moves (no step: user ruling 2026-11-24). No mind, anchor or awareness changes.
const FLINCH_SECONDS := 2.0
## How often a soldier standing at its post plays its talk (seconds, min and max; drawing only).
const TALK_EVERY := Vector2(8.0, 15.0)
## How long, of every TALK_EVERY, a soldier at its post talks in its pauses (seconds).
const TALK_WINDOW := 4.0
## How near its stop a calm citizen must be to stand there instead of milling (tiles).
const STOP_REACH := 1.2
## How long a person stops to look at something it saw or heard (seconds, min and max), and how long one waits where
## it ran to (or after looking) before going back to its day.
const OBSERVE_SECONDS := Vector2(1.0, 3.0)
const RECOVER_WAIT := Vector2(5.0, 10.0)
## Walking back after a fright, a little slower than a stroll.
const RECOVER_PACE := 0.8
## A fire responder hurries.
const ASSIST_PACE := 1.5
## Close enough to count as arrived.
const GOAL_REACH := 0.45
## Seconds before a person gives a stuck goal another try. Cinderfall repeatedly invalidates routes (fallen
## buildings, the bridge closing), so raised from 2.5 to spread the A* replanning out over fewer per-second calls.
const REPATH := 4.0
## The stuck watchdog (_watch_stuck()). A body may stand where the walk grid has a cell closed (a gap between two
## houses wider than two margins but too narrow for a cell); from there the straight step to its waypoint can cross a
## margin, and the slide that lets a walker graze a corner rocks it to and fro on the spot for good. One walking a path
## to a goal, whose distance to its waypoint has not dropped by UNSTICK_GAIN for UNSTICK_AFTER, takes
## the walk back onto open ground on its own path (_way_out(): the nearest cell of it it can reach past the footprints),
## its step check on the footprints alone (margin 0.0: it may brush a wall, never go through one), given the walk's
## time and UNSTICK_FOR more, then plans its way again from there.
## Whoever is meant to stand -- queued, held, asleep, down, at its spot -- is never counted.
const UNSTICK_AFTER := 2.0
const UNSTICK_FOR := 1.0
const UNSTICK_GAIN := 0.05
## The way out is searched in steps of UNSTICK_STEP, each point UNSTICK_CLEAR off every footprint, up to UNSTICK_REACH
## each way (_way_out()); with none, the nearest free cell within UNSTICK_CELLS. Within UNSTICK_NEAR of its end the step
## back is done.
const UNSTICK_STEP := 0.1
const UNSTICK_CLEAR := 0.05
const UNSTICK_REACH := 2.5
const UNSTICK_CELLS := 4
const UNSTICK_NEAR := 0.1
const UNSTICK_DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
## Every unstick there has been (the stall probe and the tests read it).
static var unsticks := 0
## Chance per frame that a calm citizen strolls to the market or back home.
const STROLL_CHANCE := 0.004
## How far a calm citizen drifts from home, and a posted soldier from its spot.
const CALM_SPREAD := 1.4
## How far a citizen with a routine mills about the place it is at (its anchor).
const PLACE_SPREAD := 0.6
const POST_SPREAD := 0.35
## How far around its feet (ground units) a person looks for buildings it might be drawn against. A building
## further away cannot overlap it on screen.
const SORT_REACH := 3.0
## How often a person re-reads its draw order. 160 people against the buildings around each of them is real
## work; ten times a second is plenty for someone walking under two units a second.
const SORT_HZ := 10.0
## A person's sprite on screen, relative to its feet: wide enough for a spear, tall enough for a helmet.
const SPRITE_BOX := Rect2(-6.0, -18.0, 12.0, 19.0)
## People sprites: rows above the feet that stay with the legs when a laser cuts a person in two.
const SPRITE_WAIST := 7.0
## Where the watchman's lantern hangs beside his sprite (v0.08), facing right: its iron cap, from his ground point,
## against the side of the coat at the leading hand; mirrored facing left. The sprite's arms swing within its frames
## (they do not rise as the procedural ones do when running), so the lantern stays put.
const SPRITE_LANTERN := Vector2i(3, -8)
## Where the Mayor's chain lies across the stand-in sprite's chest, and the noble's crown sits on its head, from the
## ground point: the chain's left pixel (3 across), and the crown's x and y for _draw_crown() (a 5x1 band under 3 points).
const SPRITE_CHAIN := Vector2i(-1, -10)
const SPRITE_CROWN := Vector2i(-1, -17)
## _sprite_signature()'s multipliers folded for its quiet case: past the frame, the tumble, lift, frost and flash terms
## (1024 * 97^3) and the state's 7; after the height, the swirl, cough, stage, whisper and grey (guise, withering) terms.
const SIG_SPRITE_QUIET := 1024 * 97 * 97 * 97 * 7
const SIG_SPRITE_OVERLAYS := 9 * 5 * (SICK_STAGES + 1) * 2 * 3
## A lightning hit's blue flash (DummyEnemy._tint's).
const COL_LIGHTNING_FLASH := Color("5aa8ff")
## Ground fire (Dragonfire): the soot a scorched person shows, darkest at 0.45 and fading over the last 2 s.
const SCORCH_COLOR := Color(0.12, 0.09, 0.08)
const SCORCH_STRENGTH := 0.45
## How many flame frames a burning person flickers through (_draw_flames()).
const FLAME_FRAMES := 10
## A burning person's flames (_draw_flames(), the user's playtest 2026-11-20), from the sheet all fire is drawn from (FireArt): one behind him,
## twice his height, and these low ones before him: [px beside him, share of his height], so his face and arms still show.
const LOW_FLAMES := [[-5, 0.85], [5, 0.7], [0, 0.5]]
const COL_FLAME_MID := Color("ffa030")
const COL_FIRE_GLOW := Color(1.0, 0.5, 0.15, 0.22)
const COL_FIRE_SMOKE := Color(0.24, 0.21, 0.19, 0.4)
const FIRE_SPARKS := 3
## The least light a channel is divided by when his fire is drawn unlit (unlit()).
const UNLIT_FLOOR := 0.2
const FIRE_SMOKE := 3
## Drawn above a building's footprint: its height plus a roof or battlements (HouseArt.RISE_MAX and a chimney).
const ROOF_MARGIN := 40.0
## Each person's speed is scaled by a pace drawn from this range, so a crowd is not a marching column.
const PACE_RANGE := Vector2(0.85, 1.2)
## A child's people sprite while it wears a grown-up's design standing in for its own (PeopleArt.STAND_INS): drawn this
## much smaller, feet on its ground point.
const CHILD_STAND_IN_SCALE := 0.78
## A soldier's and a child's head heights for a map tag (tag_head(); a citizen's is DummyEnemy.TAG_HEAD).
const TAG_HEAD_SOLDIER := 20.0
const TAG_HEAD_CHILD := 15.0
## One panicked dash: how far (ground units), and how far it may veer from straight away (radians).
const DASH := Vector2(1.6, 3.2)
const DASH_VEER := 0.6
## While its route out is being planned a fleeing person scurries in hops this long, without path-finding.
const SCURRY := 0.9
## How finely straight_clear() looks along a straight walk (ground units).
const STRAIGHT_SAMPLE := 0.1
## Chance per think that a running person stumbles, and how long they are down for.
const STUMBLE_CHANCE := 0.006
const STUMBLE_SECONDS := 0.45
## Madness breaking: how long a citizen screams, clutching its head, before the frenzy starts.
const SCREAM_SECONDS := 1.0
## A bystander struck in a fight: how long it lies where it fell, then how long it takes to get up (then it flees).
const DOWN_SECONDS := 1.0
const GETUP_SECONDS := 0.7  # the getup clip is 7 frames at 10 fps
## How long the swing pose shows after a blow lands: the whole clip plays within it.
const SWING_SHOW := 0.35

const CIT_SKIN := [Color("c89a72"), Color("b07a52"), Color("8a5a3a")]
const CIT_TUNIC := [Color("8a5a3a"), Color("6a6a4a"), Color("7a4a4a"), Color("4a5a6a"), Color("8a7a4a"), Color("6a5a7a")]
const CIT_HAIR := [Color("3a2a1a"), Color("5a4a2a"), Color("24201c"), Color("7a5a3a")]
const CIT_LEGS := Color("453c33")
## Minds a Will-o'-Wisp can draw (lure()).
const LURABLE := [Mind.CALM, Mind.RECOVER, Mind.OBSERVE, Mind.REGROUP]
## A soldier's lurable minds (v0.11.1): standing at his post or holding the ground, besides the citizens' LURABLE. RALLY,
## DUTY, ASSIST and FIGHT stay deaf to a lure: a soldier going somewhere is not idle.
const SOLDIER_LURABLE := [Mind.POST, Mind.HOLD]
## Discord (v0.06): a confused citizen ambles at this share of a walk, under a violet swirl.
const CONFUSED_PACE := 0.7
const COL_DISCORD := Color("b070ff")
## Mind Whisper (v0.08): the gold of the eye over a whispered citizen.
const COL_WHISPER := Color("f0d070")
## Mind Whisper (v0.08.1): seconds after a whisper wears off before the same person can be whispered to again. Counted
## from when it wore off: counted from the cast it changes nothing, as a messenger's whispers already come ~24 s apart.
const SHAKE_OFF := 20.0
## Pestilence (v0.06): the sick move at this share of their pace; SICK_MOTE is the green the targeting preview rings them in.
const SICK_PACE := 0.7
## Blight's quarry illness (make_ill()): the pace it keeps, under its own key in pace_holds (instance ids are positive; this is not one).
const ILL_PACE := 0.5
const ILL_HOLD := -1
## How near the home point a sick person must come to be taken indoors (send_home_sick()).
const SICK_HOME_REACH := 0.9
const SICK_MOTE := Color("a8d060")
## Pestilence (v0.07.1): the sick go through these colours as death nears, one for each of SICK_STAGES steps: bright
## green when caught, then yellow-green, amber, orange and red. Saturated, so they stay readable under the evening light.
const SICK_COLORS: Array[Color] = [Color("8ee04a"), Color("d8e040"), Color("f0b030"), Color("f07028"), Color("e8302c")]
const SICK_STAGES := 5
## How strongly the sickness colours the skin, and the clothes (and a soldier's mail), which show through (2027-01-02).
const SICK_SKIN := 0.7
const SICK_CLOTH := 0.35
## Where a standing sprite's face is (measured over all the designs, 2027-01-02): the shares of its height from the feet up, and the
## pixels of its cell before and behind the feet's middle, toward the side he looks to. That patch takes the skin's strength.
const SICK_FACE := Vector2(0.6, 0.8)
const SICK_FACE_WIDE := Vector2i(5, 2)
## A compulsion (Divine Congregation, and any Dominion power after it): one at least WILL_FIRM strong is not broken by
## an evacuation, a duty or a regrouping; one of WILL_ABSOLUTE or more is not broken even by a danger on top of it.
const WILL_FIRM := 0.75
const WILL_ABSOLUTE := 1.0
## Fighting (a maddened citizen's frenzy, a soldier engaging one): how far one looks for someone to go for, how near it
## must be to strike, how often it strikes and looks again, and a soldier's blow.
const FIGHT_SIGHT := 3.0
const FIGHT_REACH := 0.45
const FIGHT_SWING := 0.8
const FIGHT_RETARGET := 0.6
const SOLDIER_BLOW := 0.5
## Health, for blows (hurt()): a citizen falls to three frenzied blows, a soldier to twice as many.
const HEALTH_CITIZEN := 1.0
const HEALTH_SOLDIER := 2.0
## A Lantern Knight's (v0.10 M3): three times a soldier's.
const HEALTH_KNIGHT := HEALTH_SOLDIER * 3.0
## Whom a fighter may go for (fight()): anyone near (a maddened frenzy); only hostiles, the fighting citizens (a
## soldier engaging one); only its given target, the fight ending with it (Voice of God's Judge); only the other side
## (Divine Schism); only its own kind, soldier against soldiers and citizen against citizens (Turncoat); only those of
## one kind, `fight()`'s `kind` (Manufactured Hatred).
enum FightRule { ANYONE, HOSTILES, TARGET_ONLY, OTHER_SIDE, OWN_KIND, OF_KIND }
## A mark's glyph: five rows of five bits, the top row first. The diamond is a compulsion's own.
const GLYPH_DIAMOND: Array[int] = [0b00100, 0b01110, 0b11111, 0b01110, 0b00100]
const COL_MARK_EDGE := Color(0.12, 0.08, 0.02)
## The marks' place in the redraw signature: above the walk frames and the sickness (SIG_WALK * 64 clears both).
const SIG_MARK := SIG_WALK * 64
## The town's responders dress for their duty (v0.05), so the player can pick them out: clergy in a cream robe with a
## gold stole, engineers in a leather apron and cap with a hammer, the bellkeeper in a navy coat with a brass badge.
const CLERGY_ROBE := Color("e4dcc4")
const CLERGY_STOLE := Color("d8b23a")
const ENG_APRON := Color("5a3a22")
const ENG_CAP := Color("c08a3a")
const ENG_HAFT := Color("6b4428")
const ENG_IRON := Color("a0a6ae")
const KEEPER_COAT := Color("2c3a5c")
const KEEPER_BADGE := Color("e0b84a")
## The watchman (v0.08): a dark cloak, and a lit lantern in his leading hand.
const WATCH_CLOAK := Color("2a2630")
const WATCH_LANTERN := Color("ffd27a")
## The Mayor (v0.09): a dark red robe and a gold chain of office. The Prince's noble: a purple cape and a gold crown.
const MAYOR_ROBE := Color("7a1e22")
const MAYOR_CHAIN := Color("e0b84a")
const NOBLE_CAPE := Color("4a2a6a")
const NOBLE_CROWN := Color("e8c24a")
const SOL_MAIL := Color("6a6f78")
const SOL_MAIL_HI := Color("8d939c")
const SOL_HELM := Color("484d56")
const SOL_TABARD := Color("1f3f8a")
const SOL_SHIELD := Color("2f5cc0")
const SOL_GOLD := Color("d8b23a")
const SOL_HAFT := Color("5a4a3a")
const SOL_TIP := Color("b8bcc4")
## The roles' looks (v0.07): a red tabard for a marshal, a white one for an escort, and a shovel for a rescue squad.
const SOL_MARSHAL := Color("a02424")
const SOL_ESCORT := Color("e4e0d6")
const SOL_SHOVEL := Color("8a8e96")
## A Lantern Knight's gold tabard (v0.10 M3).
const SOL_KNIGHT := Color("e0b84a")

var mind := Mind.CALM
var soldier := false
## A director's tabard colour for a soldier who is of no corps (look only; alpha 0 = the town's own). The Cube's party wears a Knight's gold.
var tabard_tint := Color(0, 0, 0, 0)
## A soldier's role (v0.07; Crowd._assign_corps()) and the post it was given at spawn, which it goes back to.
var corps := Corps.NONE
var post := Vector2.INF
## The post the town gave him (soldier jobs): his spawn post, or the loop point a wall patrol last walked to. Crowd sets it;
## a mission director never does, so `post == town_post` says nobody has re-posted him. INF for a citizen.
var town_post := Vector2.INF
## Which posting he belongs to (Crowd._assign_corps()): 0 yard, 1 walls, 2 citadel, 3 patrol; -1 for add_soldier() soldiers and citizens.
var post_group := -1
## How near his anchor a soldier must stand to count as at it (at_own_post(), on_watch()).
const WATCH_REACH := 1.0
## Which street beat he walks (Crowd._start_loops(), CityDef.street_beats()), or -1: set once, never cleared.
var beat_index := -1
## On a guard job (GuardJobs.take/release/prune/close/clear set and clear it, nobody else).
var on_guard_job := false
## Soldiers drilling (CityDef.drill_spots()): what it faces at its post (a practice dummy); INF for none.
var drill_face := Vector2.INF
## The middle of the talking group a fair goer stands in (MarketPanicDirector via FairLife): standing on duty with no goal he
## faces it and shows the talk art; INF for none (fair life, 2026-11-20).
var chat_at := Vector2.INF
## A soldier sent somewhere at a run (v0.07: escorts, marshals, rescue squads); send_to_post() sets it.
var hurrying := false
## The way a soldier faces standing at his anchor (a Citadel guard man in his rank, later a corpse watcher or a cordon end); INF
## for none. send_to_post() and hold_ground() clear it, so a caller sets it right after its send_to_post().
var stand_face := Vector2.INF
## Down on one knee over something (a corpse inspector): the stumble pose held on its last frame while he stands still.
var crouching := false
## Seconds a soldier still stands talking (a cordon man to a citizen he turns back; later duties reuse it): while above zero and
## not striding, _interact_anim() shows the talk loop in any mind. Counted down in tick(); every duty that sets it clears it.
var talk_left := 0.0
## Town Talk has him in a conversation: standing calm with nothing else to show, he shows the talk loop (_interact_anim()).
## Drawing only, never read by the brain; talk_on() and talk_off() set it.
var talking := false
## ElbowRoom's own note on him: the seconds he may still step aside for where he stands, below 0 while he is off the screen.
var elbow_left := -1.0
var elbow_to := Vector2.ZERO  # the step aside he is taking: `elbow` goes there at elbow_speed, while elbow_moving
var elbow_speed := 0.0
var elbow_moving := false
var elbow_free := false  # nobody was in his way when he last looked
## Where he truly was at its last look, and the way he has got on since, evened out (cells a second; INF: not known).
var elbow_at := Vector2.INF
var elbow_way := Vector2.INF
## The facing (PeopleArt.Facing) he shows while he takes steps aside from where he stands, else -1.
var elbow_face := -1
## And the way he looks as he stands about with others or before a stall (PeopleArt.Facing), or -1: as the rules have it.
var elbow_gaze := -1
## Drawn on one spot, wherever the rules have him (keep_at()): a mourner on his knees. Drawing only, never read by the brain.
var kept := false
## On the way back from where he was kept to his true place (let_go()): a power counts him there, not yet where he is seen.
var homeward := false
## The move a written scene asks of him while somebody speaks (a place in PeopleArt.ANIMS), below 0 for none; act_on() and
## act_off() set it. Drawing only, never read by the brain: it shows while he stands and nothing else has his body.
var acting := -1
## The act he performs (PeopleArt.act_of()), &"" for none: perform() and act_off() set it. Shown where `acting` is, which is ACT then.
const ACT := 99
var act := &""
var _act_shown := -1
## The act he walks in while nothing troubles him (StreetLife.GAITS: with a lantern, skipping, with a tray), &"" for his plain walk. Drawing only.
var walk_act := &""
## What he carries (a place in PeopleArt.LOADS), or -1: in his arms as he walks, on the ground beside him as he stands (Loads). Drawing only, as are the
## ways he has gone since the night began.
var burden := -1
## The stall he sells at, while he stands behind its counter (serve()); null otherwise.
var at_counter: Structure = null
var trips := 0
## What he takes along (CartTraffic): 0 nothing, 1 a hand cart he pushes, 2 a donkey before a cart. Drawing only.
var with_cart := 0
## The town's people throw a shadow in their own shape, and not a bar (Town.build() sets it, and Mission not for a crusade: a war's ranks have the bar, and one who leaves his rank must not
## change his). `--shapes=off`: the bar for all.
static var shaped := false
## His own clock (_life_t) when it was asked for: a move that plays once begins then, not when he stopped.
var _act_from := 0.0
## A sweep man sees a power or a death from Crowd.WATCH_SIGHT, not DOOM_WITNESS. Set and cleared only by SweepDuty and GateCheck.
var watch_far := false
## A far watcher's own reach (Civilization Traits §5.6: a bell-tower worker); 0 for Crowd.WATCH_SIGHT. Set and cleared only by BellRepairTrait.
var watch_sight := 0.0
## Held at (or out of) a watchman's post by the board Warning's StarfallDirector (it alone sets it): a wall loop does not walk him on.
var post_held := false
## A soldier the god's hand has taken (v0.11.1; _hold_begin()): what he was doing (mind, anchor, hurrying), so that when the
## hold lifts he goes back to exactly that -- a Knight to his post, a ring slot to the ring, a man on a director's duty to
## the duty -- and not to his spawn post (_soldier_back()).
var _held_saved := false
var _held_mind := Mind.POST
var _held_anchor := Vector2.ZERO
var _held_hurrying := false
## A director's charge that answers a lure from DUTY (v0.11.1, spec §7.3): Wren coming for the flame, Pip, a listener who is not
## rapt. The director sets it on one of its own people and reads the lure as the god's hand. false for everyone else.
var answers_lure := false
## How near a Will-o'-Wisp's light must stand to a charge (answers_lure) for it to draw him: WillOWisp.CHARGE_LURE_R, or more for a crowd the
## director means the Wisp to gather (The Sermon's listeners: WillOWisp.LURE_REACH, since the preacher's ring lies well beyond 3 units of the
## god's house). Any other lure (a Death Mark's body) reaches a charge only within CHARGE_LURE_R (lure()'s `reach`).
var lure_reach := WillOWisp.CHARGE_LURE_R
## A charge (answers_lure) drawn from DUTY: when the lure ends he goes back to his duty (his anchor), not to a day he does not have.
var _duty_lured := false
## Drawn by a lure (lure()) and still staring: with WHISPERED, CONFUSED and COMPELLED the god's hold on him (held_by_god()).
var _lured := false
## Home for a citizen, posted spot for a soldier: where it drifts around when it has nowhere to be.
var anchor := Vector2.ZERO
## A citizen's role and the places of its day (Crowd sets it; null for soldiers and people made on their own).
var profile: CitizenProfile
## A child's (Children): the grown-ups of its family, whom it runs to when frightened, and the one it is keeping close
## to (null for none).
var kin: Array[Person] = []
var _guardian: Person
## Seconds until a child keeping close may plan a new walk to its grown-up (_keep_close()).
var _follow_in := 0.0
## Its routine (RoutineManager): seconds left at the place it is at, and the kind of place it last went to.
var stay_left := 0.0
var last_place := -1
## Its way out (v0.04): the crowd's EvacuationManager (citizens only), when it last chose, and seconds left showing
## the reroute.
var evac: EvacuationManager
## Fighting a fire (v0.04 P1; FireManager runs the round): the burning building, whether it is at the water or
## carrying a full bucket, and seconds left filling or dousing.
var assist_fire: Structure
var assist_at_water := false
var assist_full := false
var assist_wait := 0.0
## Kept on its fire through the evacuation (v0.08.2): an engineer, who works on while the town leaves, unlike the
## fire brigade.
var assist_stays := false
## Beating out a patch of burning ground (Dragonfire Parade; FireManager runs the round): the patch, whether it stands at
## its beat spot, seconds to its next swing, and its slot on the patch's ring.
var assist_patch: GroundFire
var assist_beating := false
var _beat_in := 0.0
var assist_slot := 0
## Seconds until a beater short of its ring spot may pick a new one (FireManager.RESPOT).
var assist_respot_in := 0.0
## On an engineer team while the engineers are out (v0.09.1; EngineerManager sets it): a fright or a shelter never sends it
## to the gates for good, it goes back to its team once calm. Cleared when its team stands down (Crowd.off_duty()).
var engineer_duty := false
## Taking cover (v0.04 P2; ShelterManager runs it): the crowd's manager, the building sought or sheltered in, its
## door, and whether it is inside (hidden, out of every effect's reach, not stepped).
var shelters: ShelterManager
var shelter: Structure
var shelter_door := Vector2.INF
var inside := false
## Kept indoors for the whole mission by a NIGHT (NightRules.apply; Blight's sick and a Curfew's people too: `curfewed`): hidden like
## `inside`, and also passed over by the crowd's sweeps (regroup, evacuation, households, the spread of fright, fire recruiting) and the
## routine, so it stays CALM with no goal. Never use a plain `inside` guard for that: rubble and ferry people are inside too, and CURRENT
## must not change.
var night_indoors := false
## Resting indoors at home for a routine stay (House Life spec 3a; RoutineManager sets it in DAY and NIGHT while
## HouseLife.rest_indoors): hidden and `inside` like night_indoors, but never night_indoors itself. HouseRegistry counts it.
var rest_indoors := false
## Kept at home by a Curfew (Civilization Traits §5.2; curfew()): indoors as NightRules keeps people, but reachable -- CurfewTrait lets him
## out of his door when his house catches fire or the evacuation calls (end_curfew()), and kills him there when it falls. NightRules' own
## people never have it.
var curfewed := false
var route_since := -INF
var rerouting := 0.0
var grid: WalkGrid
## An anchor a calm citizen's drift found no route to, and the grid's version then (_drift()): not asked for again until
## it has set out on another route (set_goal()) or the grid changes.
var _no_route_to := Vector2.INF
var _no_route_version := -1
## The city's water (CityDef.rivers()), read again whenever the city changes: nobody steps off dry ground into it
## (_step_blocked()).
static var _rivers: Array[Rect2] = []
static var _rivers_of: CityDef
## Whether the city has the river rules at all (CityDef.river_rules(): the capital's; Aldermere's walkers never had them).
static var _river_rule := false
## Seconds this person must stand still (a gate queue sets it every frame it holds someone back).
var wait := 0.0
## This person's spot in a gate's waiting crowd, or Vector2.INF. While set, it walks there and stands; the gate
## clears it (release_from_queue) when it lets the person through or the person leaves the crowd.
var queue_spot := Vector2.INF
## Crowd clock time this person joined its gate's queue, so _gates() can order the crowd by who has waited
## longest -- immune to the spots array's own distance-to-face ordering, which zig-zags between the two sides
## of a row and so is not itself a stable left-to-right order to sort by. Negative while not queued.
var queue_since := -1.0
## The gate this person was just released from and is walking to, or null. Set by the gate itself
## (release_from_queue() only clears queue_spot); cleared once it is through, dead, no longer fleeing, or has
## wandered too far off to still be "on its way out". While set, this person does not rejoin that gate's
## waiting crowd, even though it is not the only one with a pass any more.
var passing_gate: Structure = null
## The field of buildings, for sorting against them. Null in tests that build a person without a town.
var env: EnvironmentField
## The people-sprite frame its last drawing showed (covered-outline, TagOutlines): the atlas rect, where it went (local px from the
## draw origin) and whether that drawing was the standing body (not dead, not hoisted, a sprite at all). Drawing only: nothing reads it
## but the tag outline, which traces that frame where something stands in front of it.
var drawn_src := Rect2()
var drawn_dst := Rect2()
var drawn_upright := false
## The atlas that frame is in (a 48 px war design is in the war atlas, not the people atlas): what an overlay of it draws from.
var drawn_atlas: Texture2D
## This person's own speed multiplier, drawn from PACE_RANGE, so a crowd is not a marching column.
var pace := 1.0
## Seconds until the next draw-order reading, staggered by instance so a crowd does not all re-sort together.
var _sort_in := 0.0
## Where the last reading was taken, and the field's destroy_epoch then.
var _sort_feet := Vector2.INF
var _sort_drawn := Vector2.INF  # the same for where he is drawn, when elbow room has moved him
## The structure he stands on the deck of (deck_h px up): drawn after it, whatever his feet say (the Trial's platform, t2review D).
var deck_of: Structure = null
var _sort_epoch := -1
## Draw-order candidates per SORT_CELL cell (see _sort_candidates()), for the field and layout they were built from.
static var _sort_cells := {}
static var _sort_cells_env: EnvironmentField
static var _sort_cells_epoch := -1
const SORT_CELL := 0.5
## Where the fright came from, so a dash and a scurry run away from it, and its radius.
var _threat := Vector2.INF
var _threat_r := 1.0
var awareness := Awareness.UNAWARE
var _observe_left := 0.0
## Pestilence (v0.06): seconds left to live, sick; 0 is healthy (PlagueManager spreads it and ends it).
var sick_left := 0.0
## Pestilence (v0.07.1): the seconds the sickness ran in all, from infect(), to tell how far along it is.
var sick_total := 0.0
## Foul Dead (Pestilence, level 5; shared hook): the instance id of the cast whose plague this is, 0 for any other (PlagueManager
## copies it from the one who gave it on). Read only through PlagueManager.foul.
var plague_src := 0
## Bad Counsel (Bound by Rule's cousin, Disorder level 5; shared hook): the laws this person carries away, kind -> seconds left.
## Crowd.in_law() holds true for them while a kind has time left; tick() runs them down and erases them at 0.
var carried_laws := {}
## Party to the Bond (Bound in Law, level 5; shared hook): who struck this person last, and the crowd clock when (-1.0: never).
var struck_by: WeakRef = null
var struck_at := -1.0
## Counts every time code set this figure down somewhere (wrap_to, a block forming, a slot lock, a ring-apart): the speed audit reads it to tell a placement from a walk.
var warps := 0
## Instance ids of figures a blade or an arrow struck dead (a figure's `hurt` with a striker, or a deck blow the director marks): the War Field credits a kill only for these, never for a god's power or a stone.
static var blade_kills := {}
## Deathless (Corpse Guise, level 5; shared hook): asked as `deathless.call(self, kind)` before a death; true cancels it (the
## person is knocked down where they stand and nothing else happens). Empty: no one is spared. Never asked for &"pit", &"gone" or &"rite"
## unless `deathless_all`.
var deathless := Callable()
## Deathless for every kind (t2review final review I3; a mission director's flag, the Mask's suspects): `deathless` is asked for &"pit",
## &"gone" and &"rite" too, so the Mask's ward and escort answer every death. False: as before (Corpse Guise never sets it).
var deathless_all := false
## Madness-proof (t2review, user decision 2026-12-10; a mission director's flag): Madness never takes him -- not a Bloom's cast, not its
## spread, not afflict() (MadnessManager.resists()) -- so no madness frenzy takes him over; and a madman's frenzy never picks him (_fightable(),
## Ruling V7.24). Any other harm still reaches him. False: as before.
var madness_proof := false
## How long a Deathless fall lies (the hook's owner sets it; the get-up follows).
var deathless_lie := DOWN_SECONDS
## Discord (v0.06): seconds of confusion left, and whether it was fleeing when it struck.
var _confused_left := 0.0
var _was_fleeing := false
## Discord's swirl is drawn over a confused head unless the confusion was given without it (a maddened wander).
var _confused_swirl := true
## A compulsion (Mind.COMPELLED, Intent.GATHER): seconds left, how strongly it holds (WILL_*), and the mark worn over
## the head. Generic: the power that lays it says where, how long and how firmly.
var _compel_left := 0.0
var compel_will := 0.0
var compel_mark := Color(1.0, 0.85, 0.4)
## The sprite a kneeling believer of the Cube shows (CubeChant.pose(): frame << 7 | animation << 2 | facing), below 0 for the pray clip itself. With one
## set the compulsion's mark is not drawn over the head: the ring is the sign. Drawing only.
var rite_pose := -1
## Fighting (Mind.FIGHT, Intent.FRENZY): seconds left, the one gone for (null: whoever is nearest), the blow dealt, and
## the timers. A soldier engaging the maddened picks only among hostiles; a frenzied citizen goes for anyone.
var fight_target: Person
var _fight_left := 0.0
var _fight_blow := 0.34
var _swing_in := 0.0
var _retarget_in := 0.0
var _fight_rule := FightRule.ANYONE
var _fight_sight := FIGHT_SIGHT
## What the fight is for (the `kind` of fight()): &"madness" is a frenzy, whose fighters lurch.
var fight_kind := &""
## Seconds left of fearing nothing (Rewrite Priority's Ignore, Collective Delusion's All Is Well): no danger frightens
## it, nothing makes it look, no evacuation calls it; and whether it was fleeing when reassured, to flee again after.
var fearless_left := 0.0
var _reassured_fled := false
## The side it has been set on (Divine Schism; 0: none): under FightRule.OTHER_SIDE a fighter goes for the other one.
var side := 0
## War figures (Crusade War, spec 5, 10, 11; a director sets them, every default leaves a town person as it was): the design it
## wears by name ("": today's choice by role and corps), how far it strikes (a bow's), the seconds between its swings, the
## aura's multiplier on its blows, the size it is drawn at, and the streak layer a ranged swing draws into (WarShots).
var design_wanted := ""
## A soldier of the war: his number among the looks of his kind (0..255, PeopleArt.look_name; -1, everybody else: none). For the eye alone.
var war_look := -1
## Until when (_life_t) he holds his shield over his head for an arrow that came down beside him, or ducks (cover()).
var cover_until := -1.0
## The allegiance the side marks show for a turned or raised figure (WarMarks; -1: none, the mark follows `side`, or a whisper's order).
var war_side_mark := -1
var fight_reach := FIGHT_REACH
var fight_swing := FIGHT_SWING
## Crusade War 4 (A2): a War Field figure's arm rests `fight_swing` between two blows whoever they fall on (a squad re-aims its figures every look: each new foe would else give a free blow at once).
## False, every town figure: a new fight strikes at once, as before. `_struck_out_at`: when he last struck, on his own clock (_life_t).
var swing_carries := false
var _struck_out_at := -INF
var blow_scale := 1.0
var draw_scale := 1.0
var shot_layer: WarShots = null
var shot_kind := 0
var _design_wanted_seen := ""
var _war_look_seen := -1
var _wears_look := false
## A compulsion's pace (a run: Voice of God's Flee), its pose (&"kneel") and its mark's glyph.
var _compel_run := false
var compel_pose := &""
var compel_glyph: Array[int] = GLYPH_DIAMOND
## A badge over the head (a side's mark, the silenced, the condemned): its glyph, its colour, the seconds it has left.
var badge_glyph: Array[int] = GLYPH_DIAMOND
var badge_color := Color.WHITE
var badge_left := 0.0
## Seconds left that this person shows soot from a ground fire (GroundFire.SCORCH_SHOW when scorched).
var scorched_left := 0.0
## How many times his flames were drawn (_draw_flames(); the tests count it). Drawing only.
var flame_draws := 0
## Health, for blows (hurt()); set by setup_person().
var health := HEALTH_CITIZEN
## Named statuses a power lays on a person (a Disorder power's madness, 0..1), by name. The manager that lays one
## reads and steps it; the person only carries it, and responds to what the manager asks of it.
var statuses := {}
## Blind (Veil, Person.blind_for()): seconds left; the status &"blind" stands while it runs. Turned away (turn_away()): seconds he takes
## up no new fight target.
var _blind_left := 0.0
var _turn_left := 0.0
## The crowd clock of the last step a dread refused him (_step_blocked()); -INF for none (Veil: Dread of the Dark's twist reads it).
var dread_balked_at := -INF
## Powers' holds on its pace, by the power's instance id -> the share kept (hold_pace()).
var pace_holds := {}
## The most this figure walks a second (units a second), set by his War Field squad at each look (WarSquad); INF (the default, every figure outside the War Field) is no cap.
var speed_cap := INF
## Crusade War 3 (CW3-4): a fighter tethered to his slot, `{"at": Vector2, "r": float}` (empty: none, every figure outside the War Field). A leashed fighter never sets a goal farther than `r` from `at`,
## and a target beyond `r + fight_reach + LEASH_SLACK` of `at` ends the fight (he goes back to his post). A figure the god holds, a whisper's order, a panic or a flight ignores it. Only WarSquad sets it.
var leash := {}
## He rides along a road with his squad (WarSquad.ride_on) and turns on nobody who strikes him: he strikes back as he passes (strike_by). Only WarSquad sets it.
var rides_on := false
## How far past `r + fight_reach` a foe may drift from the leash's point before the fighter lets him go (no flapping at the edge).
const LEASH_SLACK := 0.4
## Decree's law on it (LawMark), while one holds it; null for none. Only LawMark sets it: ask LawMark, never this.
var law: LawMark
## The field this person is in, for blows that kill (null for one made on its own).
var field: EnemyField
## The crowd this person is one of (null for one made on its own): its choice points ask the laws on places it holds
## (Crowd.in_law(); LawZone.DISORDER), never a power by name.
var crowd: Crowd
## Mind Whisper (v0.08): seconds of lingering left once it has arrived, and whether it fled before (or must flee after).
var _whisper_left := 0.0
var _whisper_fled := false
## Mind Whisper's attack order (whisper_fight()) is what the fight is: when it ends he comes to as a whisper wears off (_wake()). Any other
## fight() clears it.
var _ordered := false
## Mind Whisper (v0.08.1): seconds left of shaking the last whisper off (see SHAKE_OFF); 0 for anyone never whispered.
## Counted down in tick(), so it runs on at any thinking rate, off screen or held still.
var _shaken_left := 0.0
## Held String (Mind Whisper level 5): the whisper now on this person leaves no shake-off when it wears off (_wake()). Set by hold_string()
## after the whisper is laid; any whisper laid (whisper()) clears it first, so a level 1-4 whisper shakes as always.
var _held_string := false
## Seconds left face-down after a stumble; see is_stumbling().
var _stumble := 0.0
## Seconds of sleep left (Mind.ASLEEP; sleep()).
var _sleep_left := 0.0
## The sleep now is deep (sleep(.., true): Slumber in the dark, Dreamless): no noise wakes it, only a hurt.
var _deep_sleep := false
## Blight on a person (Veil): ill and sent home (send_home_sick()); he walks to `_sick_home` and is taken indoors there for the mission.
var home_sick := false
var _sick_home := Vector2.INF
## Seconds of Blight's quarry illness left (make_ill()): half pace under its own pace hold (ILL_HOLD).
var _ill_left := 0.0
## Seconds left screaming (scream()), and how long the scream is in all: it holds the person still.
var _scream_left := 0.0
var _scream_total := SCREAM_SECONDS
## A blow knocked it down and it is still sliding (the down timer starts when the slide ends), the seconds left lying
## down and then getting up (is_down()).
var _down_pending := false
var _down_left := 0.0
var _down_total := DOWN_SECONDS  # the lie now under way, in all (the down pose's clock)
var _down_lie := DOWN_SECONDS  # how long the pending knock-down will lie
var _getup_left := 0.0
## Seconds left of showing the swing pose after a blow it struck.
var _swing_left := 0.0
## The Crusade's fight as it is shown (WarFight; off for everybody in a town). A blow on him makes him give way once the blade is down: when that is, on his own clock (`_reel_at`), and where to,
## in screen pixels (`_reel_way`). `_blows_until`: till then he shows a blow, his own or another's. No rule reads any of them.
var war_fight := false
## What health he came to the field with: at half of it or less he limps, and there is blood on his cloth.
var war_health := 0.0
## Told when a blade or an arrow kills him, before anybody hears of it: a rider's horse may run off (WarStrays). Invalid for everybody else.
var unhorsed := Callable()
var _reel_at := -INF
var _reel_way := Vector2.ZERO
var _blows_until := -INF
## When the swing he shows began (a shooter draws before his shot falls); when the arrow he has in the air comes down; how long after his blow his arrow lands, had he no time to loose it before.
var _shows_from := -INF
var _lands_at := -INF
var _sent_to := Vector2.INF
var shot_late := 0.0
## Seconds left frozen in fright before running (v0.11.2, STARTLE); see startled().
var _startle_left := 0.0
## The flinch (fair life, 2026-11-20): seconds left of it, how long it has run and where it looks.
var _flinch_left := 0.0
var _flinch_t := 0.0
var _flinch_from := Vector2.INF
## Drawing state for the people sprites (PeopleArt), never read by the brain: it stepped this tick, the step went
## toward the back of the screen (a back view), and which of a role's two looks it wears (hashed from its home or
## post, never drawn from rng; -1 until first drawn).
var _stride := false
var _back := false
## Seconds it has stood still (drawing only: a pray or a look-up plays from when it stops).
var _still_t := 0.0
## (Phase 2 people art) The thing it observes is up in the sky (the watchman's falling star): it looks up. Drawing only;
## observe() clears it, the caller sets it after.
var look_up := false
## Seconds left digging: RescueManager sets it while this one digs at the rubble (it stands still and shows the dig).
var dig_shown := 0.0
## Crusade War 4 (C2): an engine's crew shows the move its work calls for (PeopleArt.ANIMS index of push, haul or load) while `crew_show_left` runs; `crew_phase` (0..1) pins the
## clip to the engine's own rhythm (the wind-up, the ratchet), below 0 it loops. A design without art for the move draws `work`. Neutral: -1 and 0, the choice unchanged.
const CREW_LOAD_ANIM := 19  # PeopleArt.ANIMS index of `load`: the loader holds the catapult's stone in his hands
var crew_anim := -1
var crew_phase := -1.0
var crew_face := 0
var crew_show_left := 0.0
## Crusade War 4 (B3): a bridge's carrier shows a plank on his shoulder while `carry_left` runs (the bridge sets it every step). Drawn in his own draw order: behind a figure that walks away, over one that walks toward us.
var carry_left := 0.0
## Seconds since it was set up, for the soldier's talk at its post (drawing only, never reset).
var _life_t := 0.0
## Crusade War 3 (CW3-24): a figure a director moves by hand (the tower's ramp, the wall walk) shows its walk clip while `_life_t` is below this (neutral 0: the clip choice is unchanged).
var walk_anim_until := 0.0
## Crusade War 3 (CW3-16, CW3-20): a figure set down on the wall walk is not shoved by a blow (the wall is solid ground to the grid: a shove would walk him off the walk). Neutral false.
var braced := false
## Crusade War 3 (CW-W8): the side of the figure whose blow is killing this one, only while `hurt()` hands the death on (0 otherwise: a power, an animal's bite, a shard, a blow with no
## attacker). A director's `deathless` reads it to tell a crusader's blade from the god's own power.
var blow_side := 0
## Crusade War 3 (Task 8, spec 7.3): a named veteran's rank in pips (1-3; 0, every other figure, draws nothing) and the colour of his thin pennant (alpha 0: none). Only the crusade director sets them;
## they are drawn in this figure's own body, over his head, so the figures in front of him cover them as they cover him.
var rank_pips := 0
var vet_colour := Color(0, 0, 0, 0)
var _look := -1.0
## The design _design() picked, its PeopleArt.info() table, and what it was picked for (manifest load, role, corps).
var _design_key := -1
var _design_name := ""
var _design_info: Array
## How many pixels taller than the people atlas's figure this design stands (PeopleArt.extra_height()): his marks are raised by it. 0 today.
var _design_taller := 0


## The design's PeopleArt.info() table (block, silhouette block, foot, cell, frames, flags), empty before the first draw. Shadow Play
## reads the silhouette frame from it for its edge.
func silhouette_src() -> Array:
	return _design_info


var _path := PackedVector2Array()
var _leg := 0
var _goal := Vector2.INF
## Bent roads (bend_roads()): where every route it plans leads instead (Vector2.INF when its roads are straight), for how
## much longer, and how far about that point it mills.
var _bend_to := Vector2.INF
var _bend_left := 0.0
var _bend_gather := 0.0
## Held off a place (hold_off()): the ground it is kept off, for how much longer, the goal it means to take up again when
## let in, and the spot it mills about meanwhile.
var _off_rect := Rect2()
var _off_left := 0.0
var _off_goal := Vector2.INF
var _off_home := Vector2.INF
## The stuck watchdog (_watch_stuck()): the waypoint watched, the nearest it has got to it, seconds without getting
## nearer; and while it steps back onto open ground, the way there, the point of it walked to, and the seconds left.
var _stuck_to := Vector2.INF
var _stuck_best := INF
var _stuck_t := 0.0
var _unstick_way := PackedVector2Array()
var _unstick_leg := 0
var _unstick_left := 0.0
var _panic_left := 0.0
var _repath_in := 0.0
var _skin := Color.WHITE
var _tunic := Color.WHITE
var _hair := Color.WHITE
## Flips every eligible tick(): half the crowd starts true and half false (see setup_person), so _think()
## calls spread evenly across frames instead of the whole crowd thinking on the same frame and idling on the
## next. A per-instance toggle rather than a global frame count, so it alternates correctly however tick() is
## driven (real per-frame play, or a test calling it directly in a tight loop).
var _think_due := true
## Seconds since the last _think() call; handed to it as its delta so timers (wait, _panic_left, _repath_in)
## still decay in real time despite thinking at half rate.
var _think_accum := 0.0
## Time a person has not been updated for (off screen, or unhurried on it), handed to its next update (see frame()).
var _offscreen_delta := 0.0

## What the camera shows, in world (screen) pixels, grown by a margin; set every frame by the Battlefield. An
## empty rect (headless tests, before the first frame) counts everyone as seen.
static var view := Rect2()
## An off-screen person is updated every this many frames, with the time it skipped. Most of the town is off
## screen at play zoom, and nobody can see a stride or a light reading there.
const OFFSCREEN_EVERY := 3
## The rate in play: the city's (CityDef.offscreen_every(), set by Crowd.setup()); Aldermere's is OFFSCREEN_EVERY.
static var offscreen_every := OFFSCREEN_EVERY
## The frame count the LOD staggers by: the engine's (-1), or one a test sets, since the test runner never advances frames.
static var frame_no := -1
## The engine's count is read from here (0 in play). The test runners set it to the engine's count before each suite: a suite that
## awaits frames advances the engine's count for every suite after it, and a calm person staggered off the frame it was left on
## would never step again (CALM_EVERY) -- the suites after it would see a different town than they see alone.
static var frame_base := 0

## On screen, a calm citizen or a soldier at his post is updated every this many frames, with the time it skipped:
## they amble or stand, and a step every other frame does not show. With ~100 people on screen at the market this
## halves most of the crowd's cost there. Anyone frightened, fleeing, knocked, pulled, stumbling or held at a gate
## is updated every frame.
const CALM_EVERY := 2
## How fast a townsman's and a child's legs go as they walk, against the clip as it is drawn (_legs()): fitted to how far a step of theirs reaches.
const LEGS_GROWN := 1.4
const LEGS_CHILD := 1.9
## That for one picture of his clip (_design()).
var _leg_rate := LEGS_GROWN / 8.0
## Whether people walk smoothly on the screen: placed on its own pixels, and moved in every frame. Drawing only. Off where nobody watches.
static var smooth := false


## Whether this run draws people walking smoothly: one that is seen, or --smooth-walk asks for it; never with --no-smooth-walk.
static func smooth_allowed(args: PackedStringArray) -> bool:
	return not "--no-smooth-walk" in args and ("--smooth-walk" in args or DisplayServer.get_name() != "headless")


## A longer step than this (world pixels) is no step: he is there at once.
const MOST_LAG := 6.0
## How far beside himself he is drawn at most (world pixels), how fast his picture takes a new way, and how fast it comes back to him (seconds).
static var MOST_LEAD := 5.0
static var EASE := 0.25
static var PULL := 0.5
## How far (as a share of his pace) he has to go up or down, left or right, before he turns his face that way.
static var FACE_EDGE := 0.25
## A soldier in the lines of a battle keeps his footing in the picture (`_firm`) while the rules have him step to and fro about it, no farther
## off than FOOTING (world pixels, up and down the screen counted double: the ground is seen at a slant). He gets it when he has hardly come
## along (FIRM pixels a second) for all his steps of the last SWAY seconds (`_come`).
static var FOOTING := 14.0
static var FIRM := 7.0
static var SWAY := 0.6
## One of the lines who goes no faster than this (pixels a second), or is carried in his block, keeps his face to the foe; and how far his foe
## has to be to one side, as a share of the way to him, before he turns his head there.
const BACKS_OFF := 40.0
const FOE_EDGE := 0.35
## One whose squad carries him faster than this (pixels a second) is drawn walking.
const CARRIED_WALKS := 8.0
var _firm := false
var _come := Vector2.ZERO
## How far his squad has carried him since his last frame (world pixels): be_carried().
var _carried := Vector2.ZERO
## How far beside his feet he is drawn, and how his picture moves (world pixels a second): _walk_evenly().
var _lead := Vector2.ZERO
var _run := Vector2.ZERO
## How far beside his feet he is drawn on the short cut at the start of a route: from where, past which waypoint, to which (ground), and how long
## the rules' way is (0: he is on none). _short_cut().
var _short := Vector2.ZERO
var _cut_from := Vector2.ZERO
var _cut_via := Vector2.ZERO
var _cut_to := Vector2.ZERO
var _cut_len := 0.0
## The way his picture faces as he walks (PeopleArt.Facing; -1: as the rules have it), and how the rules had it then.
var _walk_face := -1
var _own_face := 0
## DummyEnemy._art_signature()'s multipliers for its walk step and its state, when every term between is zero.
const SIG_WALK := 1024 * 97 * 97 * 97 * 97 * 131 * 7
const SIG_STATE := 131 * 7
## Whether the camera showed this person when its frame began (see view).
var _seen := true
## Stepped by its crowd's ticker (Crowd.step_people) rather than processing on its own: one engine call per
## person every frame was a measurable share of a person's cost.
var ticked := false
## This person's place in its crowd's spawn order (Crowd sets it; -1 for one made on its own). The crowd staggers
## its thinking, light readings and off-screen updates by it. By instance id they shifted with any unrelated change
## that made one object more or fewer, which made the crowd's runs impossible to compare across changes.
var stagger := -1
## Out of the living world for a while, whole (Crowd.park): in no list, unseen, unstepped. Nothing that still holds him (a shot in the air, a power's old list) can harm him or take his mind.
var parked := false


## What the crowd staggers by: the spawn order, or the instance id for a person made on its own.
func stagger_key() -> int:
	return stagger if stagger >= 0 else get_instance_id()


## `at` is where it stands and what it treats as home (or its post). Seed `rng` before calling this.
func setup_person(is_soldier: bool, at: Vector2, w: WalkGrid) -> Person:
	soldier = is_soldier
	grid = w
	anchor = at
	ground_pos = at
	mind = Mind.POST if is_soldier else Mind.CALM
	health = HEALTH_SOLDIER if is_soldier else HEALTH_CITIZEN
	_think_due = stagger_key() % 2 == 0
	_skin = CIT_SKIN[rng.randi() % CIT_SKIN.size()]
	_tunic = CIT_TUNIC[rng.randi() % CIT_TUNIC.size()]
	_hair = CIT_HAIR[rng.randi() % CIT_HAIR.size()]
	pace = rng.randf_range(PACE_RANGE.x, PACE_RANGE.y)
	_pick_target()
	return self


func _in_view() -> bool:
	return _seen


func _ready() -> void:
	super()
	Moonlit.wear(self)
	if stagger >= 0:
		_light_in = float(stagger % 16) / (LIGHT_HZ * 16.0)
	if ticked:
		set_process(false)


func _process(delta: float) -> void:
	frame(delta)


## One frame of this person: the camera check, the off-screen throttle, the tick, then the light and the redraw
## check. A crowd's people are stepped by its ticker instead of processing one by one (see ticked).
func frame(delta: float) -> void:
	if home_sick and inside:
		return  # sick in bed for the rest of the mission (send_home_sick()): a soldier is stepped indoors too, so he is held here
	# Looked up once a frame: the base unit and the brain both ask.
	_seen = not view.has_area() or view.has_point(stand_px)  # (by where he stands, not where he is drawn: how often he thinks hangs on it)
	var every := 1
	if not _seen:
		# The city's slower rate is for the unhurried only: anyone fleeing, frightened or knocked off screen keeps
		# OFFSCREEN_EVERY (at 6 the capital's fleeing jammed at its gates, Task 14).
		every = offscreen_every if offscreen_every != OFFSCREEN_EVERY and unhurried() else OFFSCREEN_EVERY
	elif mind != Mind.FIGHT and unhurried():  # (who fights is never unhurried)
		every = CALM_EVERY
	if every > 1:
		_offscreen_delta += delta
		if ((frame_no if frame_no >= 0 else Engine.get_process_frames() - frame_base) + stagger_key()) % every != 0:
			if lag != _lead + _short - _carried:
				lag = _lead + _short - _carried
				_sync_drawn()
			return
		delta = _offscreen_delta
		_offscreen_delta = 0.0
	elif _offscreen_delta > 0.0:
		delta += _offscreen_delta
		_offscreen_delta = 0.0
	if BenchProf.on:
		BenchProf.count(&"people_ticked")
	if smooth and _seen:
		var was := ground_pos
		var aside := elbow + _short
		_placing = true  # he is placed once, when it is known where
		tick(delta)
		if elbow_moving:
			ElbowRoom.glide(self, delta)
		_placing = false
		if _cut_len > 0.0 or _short != Vector2.ZERO:
			_short = _short_cut(delta)
		if ground_pos != was or elbow + _short != aside or _run != Vector2.ZERO or _lead != Vector2.ZERO or _carried != Vector2.ZERO:
			var d := ground_pos - was
			_walk_evenly(Vector2((d.x - d.y) * 32.0, (d.x + d.y) * 16.0) + elbow + _short - aside + _carried, delta, every == CALM_EVERY)
			lag += _short
			if _carried != Vector2.ZERO:
				_carried = Vector2.ZERO
				if not _stride and not _firm and _run.length_squared() > CARRIED_WALKS * CARRIED_WALKS:
					show_walk(0.12)  # he does not slide along on standing feet
		_sync_drawn()
	else:
		tick(delta)
		if elbow_moving:
			ElbowRoom.glide(self, delta)
	_refresh(delta)


## His squad sets him on `to`, a little way off (WarSquad._lock()): he is there for the rules at once, and in the picture he walks it with
## his own next step.
func be_carried(to: Vector2) -> void:
	if smooth and _seen:
		var d := to - ground_pos
		var step := Vector2((d.x - d.y) * 32.0, (d.x + d.y) * 16.0)
		if step.length_squared() < MOST_LAG * MOST_LAG:
			_carried += step
			lag -= step
	ground_pos = to


## Has him drawn walking evenly, though the rules step him unevenly: in this tick of `delta` seconds he went `step` (world pixels). His route
## goes by half cells, now this way and now that, and he misses a step at each bend: in the picture he keeps his pace, takes the bends in a
## curve, and is never more than MOST_LEAD beside himself. One who is stepped every second frame (`halves`) is drawn half-way first.
func _walk_evenly(step: Vector2, delta: float, halves: bool) -> void:
	var from := _lead - step  # where he was drawn, seen from where he is now
	if step.length_squared() > MOST_LAG * MOST_LAG:  # thrown, set down, carried: he is there at once
		_lead = Vector2.ZERO
		_run = Vector2.ZERO
		_short = Vector2.ZERO
		_cut_len = 0.0
		from = Vector2.ZERO
		_firm = false
		_come = Vector2.ZERO
	elif side != 0 and not leash.is_empty() and _keeps_footing(from, step, delta):
		_lead = from
		_run = Vector2.ZERO
	elif step != Vector2.ZERO or (_run != Vector2.ZERO and _goal != Vector2.INF and _idle <= 0.0 and state == State.WANDER and _still_t < 0.1):
		if step != Vector2.ZERO:
			_run = step / delta if _run == Vector2.ZERO else _run + (step / delta - _run) * minf(delta / EASE, 1.0)
		_lead = (from + _run * delta) * maxf(1.0 - delta / PULL, 0.0)
		var most := maxf(MOST_LEAD, from.length() - 20.0 * delta)  # (one who kept his footing may be farther off: he makes it up as he goes)
		if _lead.length_squared() > most * most:
			_lead = _lead.normalized() * most
	else:
		_run = Vector2.ZERO
		_lead = _lead.move_toward(Vector2.ZERO, delta * 12.0)
	lag = (from + _lead) * 0.5 if halves else _lead
	# The way he faces: where the picture goes, and not over the shoulder and back for a hair's breadth. When he halts he keeps it until the
	# rules turn him; after a step aside he looks the way he took it.
	var own := (2 if _back else 0) + (1 if _facing > 0 else 0)
	if side != 0 and not leash.is_empty() and (_firm or _carried != Vector2.ZERO or _run.length_squared() < BACKS_OFF * BACKS_OFF) and _face_foe():
		pass
	elif elbow_face >= 0:
		_walk_face = elbow_face
	elif _run == Vector2.ZERO or _still_t > 0.0 or state != State.WANDER:
		if own != _own_face:
			_walk_face = -1
		return
	else:
		var edge := _run.length_squared() * FACE_EDGE * FACE_EDGE if _walk_face >= 0 else -1.0
		var right := _run.x > 0.0 if _run.x * _run.x > edge else _walk_face % 2 == 0
		var up := _run.y < 0.0 if _run.y * _run.y > edge else _walk_face >= 2
		_walk_face = (0 if right else 1) + (2 if up else 0)  # (PeopleArt.Facing)
	_own_face = own


## Whether he, a soldier of the lines, is drawn standing where he stood (`from`: that place, seen from where the rules have him now).
func _keeps_footing(from: Vector2, step: Vector2, delta: float) -> bool:
	_come += (step / delta - _come) * minf(delta / SWAY, 1.0)
	var off := from.x * from.x + 4.0 * from.y * from.y
	if _firm:
		_firm = off < FOOTING * FOOTING
	else:
		_firm = off < FOOTING * FOOTING * 0.25 and _come.x * _come.x + 4.0 * _come.y * _come.y < FIRM * FIRM
	return _firm


## A soldier of the lines who stands or steps slowly looks at his foe, else the way his squad faces, and gives way without turning his back.
## He does not turn his head for a hair's breadth. False: he has neither.
func _face_foe() -> bool:
	var off: Vector2
	if is_instance_valid(fight_target):
		off = Iso.ground_to_screen(fight_target.ground_pos - ground_pos) - _lead
	elif stand_face != Vector2.INF:
		off = Iso.ground_to_screen(stand_face) * 0.5
	else:
		return false
	if _walk_face < 0:
		_walk_face = (0 if _facing > 0 else 1) + (2 if _back else 0)
	var edge := FOE_EDGE * sqrt(off.x * off.x + 4.0 * off.y * off.y)
	var right := off.x > 0.0 if absf(off.x) > edge else _walk_face % 2 == 0
	var up := off.y < 0.0 if absf(off.y) * 2.0 > edge else _walk_face >= 2
	_walk_face = (0 if right else 1) + (2 if up else 0)
	return true


## Calm or at a post, wandering, and nothing holding or tripping it (a soldier hurrying to its post is not): updated at
## CALM_EVERY on screen.
func unhurried() -> bool:
	var calm := mind == Mind.CALM or mind == Mind.POST or mind == Mind.OBSERVE or mind == Mind.RECOVER \
		or mind == Mind.REGROUP or mind == Mind.COMPELLED
	return calm and state == State.WANDER and not is_frozen() and _stumble <= 0.0 and _startle_left <= 0.0 and _flinch_left <= 0.0 and wait <= 0.0 and not hurrying \
		and _scream_left <= 0.0 and _down_left <= 0.0 and _getup_left <= 0.0 and not _down_pending


# --- Brain -------------------------------------------------------------------

func tick(delta: float) -> void:
	if law != null:
		LawMark.step(self, delta)
	if not carried_laws.is_empty():
		_run_carried_laws(delta)
	if _shaken_left > 0.0:
		_shaken_left = maxf(_shaken_left - delta, 0.0)
	if talk_left > 0.0:
		talk_left = maxf(talk_left - delta, 0.0)
	if _bend_to != Vector2.INF:
		_bend_left -= delta
		if _bend_left <= 0.0:
			unbend_roads()
	if _off_left > 0.0:
		_off_left -= delta
		if _off_left <= 0.0:
			end_hold_off()
	if state == State.WANDER and _frozen <= 0.0:
		_think_accum += delta
		if _think_due:
			_think(_think_accum)
			_think_accum = 0.0
		_think_due = not _think_due
	if _ill_left > 0.0:
		_ill_left -= delta
		if _ill_left <= 0.0:
			_ill_left = 0.0
			free_pace(ILL_HOLD)
	if _blind_left > 0.0 or _turn_left > 0.0:
		_run_blind(delta)
	if (mind == Mind.ASLEEP or _scream_left > 0.0 or _down_left > 0.0 or _getup_left > 0.0) and state == State.WANDER:
		_idle = maxf(_idle, delta + 0.01)  # held (asleep, screaming, down): a goal set from outside cannot creep it for a tick, whatever the tick
	elif state == State.WANDER and not statuses.is_empty() and is_dreaded() and not is_shadow():
		_idle = maxf(_idle, delta + 0.01)  # Dread of the Dark: frozen where he stands while the dread is on him (a sleeper sleeps instead)
	var before := ground_pos
	super(delta)
	if war_fight and state == State.DEAD and _kind == &"frenzy":
		modulate.a = 1.0  # (the ledger's picture of him takes over from his own where he lies: he does not fade away first)
	_track_stride(ground_pos - before, delta)
	_watch_stuck(delta)
	if _down_pending and state == State.WANDER:
		# The knock-back slide is over: it lies where it came to rest.
		_down_pending = false
		_down_left = _down_lie
		_down_total = _down_lie
		_down_lie = DOWN_SECONDS
		_idle = maxf(_idle, 0.2)  # not a tick of creep before the first think


## Bad Counsel: the carried laws run down, and are erased at 0.
func _run_carried_laws(delta: float) -> void:
	for kind in carried_laws.keys():
		var left := float(carried_laws[kind]) - delta
		if left <= 0.0:
			carried_laws.erase(kind)
		else:
			carried_laws[kind] = left


## A death, unless `deathless` spares it (Corpse Guise, level 5): the person falls where they stand and stays alive, and
## nothing else happens (EnemyField.kill() sees a living person and counts, announces and leaves nothing).
func die(kind: StringName, source := Vector2.INF) -> void:
	if parked:
		return
	if deathless.is_valid() and (deathless_all or (kind != &"pit" and kind != &"gone" and kind != &"rite")) and state != State.DEAD \
			and bool(deathless.call(self, kind)):
		knock_down(deathless_lie, true)
		return
	super(kind, source)
	if war_fight and kind == &"frenzy":
		_flash = 0.0  # (no man turns white on the Crusade's field)
		if unhorsed.is_valid():
			unhorsed.call(self)


## For the people sprites only: whether it stepped this tick, and whether toward the back of the screen.
func _track_stride(d: Vector2, delta: float) -> void:
	_stride = d.length_squared() > 1e-10
	if not _stride and _life_t < walk_anim_until:
		_anim += delta  # moved by a director's glide: the walk cycle runs though his own step is nothing
	_still_t = 0.0 if _stride else _still_t + delta
	if dig_shown > 0.0:
		dig_shown = maxf(dig_shown - delta, 0.0)
	if crew_show_left > 0.0:
		crew_show_left = maxf(crew_show_left - delta, 0.0)
	if carry_left > 0.0:
		carry_left = maxf(carry_left - delta, 0.0)
	_life_t += delta
	if _stride and absf(d.x + d.y) > 1e-6:
		_back = d.x + d.y < 0.0


func _think(delta: float) -> void:
	if badge_left > 0.0:
		badge_left = maxf(badge_left - delta, 0.0)
	if scorched_left > 0.0:
		scorched_left = maxf(scorched_left - delta, 0.0)
	if fearless_left > 0.0:
		fearless_left = maxf(fearless_left - delta, 0.0)
		if fearless_left <= 0.0 and _reassured_fled:
			# The false calm wears off, and the town is still leaving.
			_reassured_fled = false
			if mind == Mind.CALM or mind == Mind.RECOVER:
				mind = Mind.CALM
				flee()
	if mind == Mind.ASLEEP:
		# Asleep where it stands: nothing is thought, nothing planned; only a loud blow nearby, a hurt, or the end of
		# the sleep wakes it (wake()).
		_sleep_left = maxf(_sleep_left - delta, 0.0)
		_idle = maxf(_idle, 0.05)
		if _sleep_left <= 0.0:
			wake()
		return
	_repath_in = maxf(_repath_in - delta, 0.0)
	if _swing_left > 0.0:
		_swing_left = maxf(_swing_left - delta, 0.0)
	if _scream_left > 0.0:
		# Screaming, hands to the head: stands still, whatever else it had to do.
		_scream_left = maxf(_scream_left - delta, 0.0)
		_idle = maxf(_idle, 0.2)
		return
	if _down_left > 0.0:
		# Knocked down: lies still, then gets up.
		_down_left = maxf(_down_left - delta, 0.0)
		if _down_left <= 0.0:
			_getup_left = GETUP_SECONDS
		_idle = maxf(_idle, 0.2)
		return
	if _getup_left > 0.0:
		_getup_left = maxf(_getup_left - delta, 0.0)
		_idle = maxf(_idle, 0.2)
		return
	if home_sick:
		_walk_home_sick()
		return
	# A path can run out short of the goal: the goal sits inside a building, the way changed under us (a
	# bridge fell), or an effect threw us off it. Whatever the mind, drop the goal so it can plan a new one.
	# Checked even while held at a gate: otherwise a citizen whose path ran out inside gate range can only
	# recover by chance, when it happens to become that gate's leader.
	if _goal != Vector2.INF and _path.is_empty() and _repath_in <= 0.0 \
			and ground_pos.distance_to(_goal) > GOAL_REACH:
		_goal = Vector2.INF
		_repath_in = 0.3
	if wait > 0.0:
		# Held in a gate queue: stand still, but keep the fright timer running.
		wait = maxf(wait - delta, 0.0)
		_panic_left = maxf(_panic_left - delta, 0.0)
		_idle = maxf(_idle, 0.05)
		return
	if _flinch_left > 0.0 and _flinch_think(delta):
		return
	if _startle_left > 0.0 and mind != Mind.PANIC:
		_startle_left = 0.0  # something else took the mind (a whisper, a Dominion): no freeze left to serve
	if _startle_left > 0.0:
		# Frozen in fright (v0.11.2): stands still, draws nothing, and the fright timer runs on.
		_startle_left = maxf(_startle_left - delta, 0.0)
		_panic_left = maxf(_panic_left - delta, 0.0)
		_idle = maxf(_idle, 0.05)
		return
	if _stumble > 0.0:
		_stumble = maxf(_stumble - delta, 0.0)
		_idle = maxf(_idle, 0.05)
		return
	if not soldier and is_running() and rng.randf() < STUMBLE_CHANCE:
		_stumble = STUMBLE_SECONDS
		return
	if queue_spot != Vector2.INF:
		# Waiting at a gate: shuffle to this spot in the crowd and stand. The fright keeps ticking.
		_panic_left = maxf(_panic_left - delta, 0.0)
		walk_speed = WALK_SPEED * pace
		if ground_pos.distance_to(queue_spot) > 0.06:
			_target = queue_spot
			_idle = 0.0
		else:
			_idle = maxf(_idle, 0.1)
		return
	walk_speed = _mind_speed()
	rerouting = maxf(rerouting - delta, 0.0)
	if mind == Mind.PANIC:
		_panic_left -= delta
		if _panic_left <= 0.0:
			_settle()
		elif _guardian != null:
			_keep_close(delta)
	elif mind == Mind.OBSERVE:
		_observe_left -= delta
		if _goal == Vector2.INF:
			_idle = maxf(_idle, 0.1)  # stands and looks; one drawn by a wisp (lure()) walks there first
		if _observe_left <= 0.0:
			if _duty_lured and _lured:
				_duty_lured = false
				_lured = false
				go_duty(anchor)
			else:
				_recover(rng.randf_range(1.0, 3.0))
	elif mind == Mind.CONFUSED:
		_confused_left -= delta
		if _confused_left <= 0.0:
			_come_to()
	elif mind == Mind.COMPELLED:
		_compel_left -= delta
		if _goal == Vector2.INF:
			_idle = maxf(_idle, 0.1)  # gathered: stands where it was drawn to
		if _compel_left <= 0.0:
			release_compulsion()
	elif mind == Mind.FIGHT:
		_fight_left -= delta
		if _fight_left <= 0.0:
			stop_fighting()
		else:
			_fight_step(delta)
	elif mind == Mind.WHISPERED:
		if _goal == Vector2.INF:
			# There (or as near as the way allowed): stand and linger.
			_idle = maxf(_idle, 0.1)
			_whisper_left -= delta
			if _whisper_left <= 0.0:
				_wake()
	if mind == Mind.DUTY and chat_at != Vector2.INF and _goal == Vector2.INF:
		_face_chat()
	match mind:
		Mind.FLEE:
			if _goal == Vector2.INF:
				if _repath_in <= 0.0:
					_plan_exit()
				elif ground_pos.distance_to(_target) < 0.1:
					_scurry()
		Mind.POST, Mind.RALLY:
			if _goal == Vector2.INF and _repath_in <= 0.0 and ground_pos.distance_to(anchor) > GOAL_REACH * 2.0:
				set_goal(anchor)
		Mind.CALM:
			# A citizen with a day of its own goes where RoutineManager sends it; one made on its own strolls.
			if profile == null and _goal == Vector2.INF and rng.randf() < STROLL_CHANCE:
				set_goal(City.current().landmark(&"market_square").get_center() if rng.randf() < 0.5 else anchor)
		Mind.HOLD:
			_idle = maxf(_idle, 0.2)
	_sort_in -= delta
	# Off screen, who stands in front of whom shows nobody; the view's margin updates it before it can.
	if env != null and _sort_in <= 0.0 and _in_view():
		_sort_in = 1.0 / SORT_HZ + float(stagger_key() % 7) * 0.001
		# Standing where it stood, with no building fallen since, the answer cannot have changed.
		if at_counter != null and is_instance_valid(at_counter):
			var behind := seen_ground()  # drawn after the stall he stands in, and seen through its gap only
			sort_bias = maxf(at_counter.base_position().y + 0.5 - (behind.x + behind.y) * 16.0, 0.0)
			_sort_drawn = Vector2.INF
		elif deck_of != null and is_instance_valid(deck_of):
			# On a deck (the Trial's platform): drawn after the platform he stands on.
			sort_bias = maxf(deck_of.base_position().y + 1.0 - (ground_pos.x + ground_pos.y) * 16.0, 0.0)
			stand_bias = sort_bias
		else:
			var fallen := env.destroy_epoch != _sort_epoch
			if ground_pos != _sort_feet or fallen:
				_sort_feet = ground_pos
				_sort_epoch = env.destroy_epoch
				stand_bias = sort_bias_for(ground_pos, _sort_candidates(ground_pos), SORT_REACH)
			var drawn := seen_ground()  # who stands in front of what goes by where he is drawn
			if drawn == ground_pos:
				sort_bias = stand_bias
			elif drawn != _sort_drawn or fallen:
				sort_bias = sort_bias_for(drawn, _sort_candidates(drawn), SORT_REACH)
			_sort_drawn = drawn


## Show the walk clip for the next `seconds` though no step of his own is taken (a director's glide moves him; CW3-24). Call it every tick of the glide.
func show_walk(seconds: float) -> void:
	walk_anim_until = _life_t + seconds


## An engine's crew shows `anim` (a PeopleArt.ANIMS index) for `seconds` more, at clip phase `phase` (0..1; below 0 the clip loops). The engine calls it every step.
## `face` (+1 right, -1 left on screen, 0 his own) is the way the clip faces while it shows: a crew works facing its engine, never the way its last step happened to point (CW4 C3).
func show_crew(anim: int, seconds: float, phase := -1.0, face := 0) -> void:
	crew_anim = anim
	crew_phase = phase
	crew_show_left = seconds
	crew_face = face


## A bridge's carrier shows a plank on his shoulder for `seconds` more.
func show_carry(seconds: float) -> void:
	carry_left = seconds


## Where in its walk cycle the figure stands, in walk-clock seconds (the war squads stagger their ranks, so a column steps as a ripple, not as one).
func set_walk_phase(t: float) -> void:
	_anim = t


## Turn to face the ground direction `dir` at once (the sprite's facing: east when screen x leads, a back view when it looks up the screen). A rank that wakes into the host faces the way it stood.
func face_toward(dir: Vector2) -> void:
	_facing = 1 if dir.x - dir.y > 0.0 else -1
	_back = dir.x + dir.y < 0.0


## Shoots at the ground point `to` where no Person stands (a rank of the Great Host): the swing shows and the shot flies as at a figure. The blow is the caller's.
func shoot_at_point(to: Vector2) -> void:
	_facing = 1 if to.x - to.y > ground_pos.x - ground_pos.y else -1
	_strikes_now()
	if shoots():
		_shot_falls(to, 0.0)


## Crusade War, the climax: a rider's blow at `foe` as he goes by; he rides on. The caller asks swing_rest() first. Nobody strikes out of ice, from the
## ground or under Decree's NO ARMS.
func strike_by(foe: Person, blow: float) -> void:
	if is_frozen() or is_down() or (crowd != null and crowd.disarmed(self, foe)):
		return
	_strikes_now()
	foe.hurt(blow * blow_scale, self)


## His blow or his shot falls now: the swing shows, and his arm must rest.
func _strikes_now() -> void:
	_swing_left = SWING_SHOW
	_struck_out_at = _life_t
	if war_fight and not shoots():
		_shows_from = _life_t
		_blows_until = maxf(_blows_until, _life_t + SWING_SHOW)


## His shot strikes `to` now. Its arrow left the string in time to come down with it; if it could not, it flies now.
func _shot_falls(to: Vector2, up_to: float) -> void:
	if not war_fight:
		shot_layer.add(ground_pos, to, shot_kind, 0.0, deck_h, up_to)
		return
	shot_late = 0.0
	if absf(_life_t - _lands_at) <= WarFight.SAME_SHOT and to.distance_squared_to(_sent_to) < WarFight.SAME_MAN * WarFight.SAME_MAN:
		return
	shot_late = WarVolley.QUICK
	_shows_from = _life_t - WarFight.DRAW
	_blows_until = maxf(_blows_until, _shows_from + WarFight.SHOT_SHOW)
	shot_layer.loose(ground_pos, to, shot_kind, WarVolley.QUICK, deck_h, up_to)


## For the eye alone: his next shot strikes `to` in `left` seconds. He draws in time, and looses so that the arrow comes down with the blow.
func take_aim(to: Vector2, left: float, up_to := 0.0) -> void:
	if left <= 0.0 or _life_t <= _lands_at + WarFight.SAME_SHOT:
		return
	var flight := WarVolley.flight(ground_pos, to, shot_kind)
	if left > flight + WarFight.DRAW:
		return
	if _life_t - _shows_from > WarFight.SHOT_SHOW:
		_shows_from = _life_t
		_blows_until = maxf(_blows_until, _life_t + WarFight.SHOT_SHOW)
	if left <= flight:
		_lands_at = _life_t + left
		_sent_to = to
		shot_layer.loose(ground_pos, to, shot_kind, left, deck_h, up_to)


## `by` has struck him (WarFight): he gives way when the blade is down, or now if it was an arrow.
func reel(by: Person) -> void:
	if _life_t < _reel_at:
		return  # (one blow at a time)
	var near := is_instance_valid(by)
	_reel_at = _life_t + (0.0 if not near else (by.shot_late if by.shoots() else WarFight.BLADE_DOWN))
	_reel_way = Vector2.ZERO
	if near:
		_reel_way = (Iso.ground_to_screen(ground_pos) - Iso.ground_to_screen(by.ground_pos)).normalized() * (WarFight.BACK_RIDDEN_PX if WarFight.rides(by.design_worn()) else WarFight.BACK_PX)
	_blows_until = maxf(_blows_until, _reel_at + WarFight.REEL)


## Where he will be in `seconds` if he keeps to his way (an archer's eye).
func walks_to(seconds: float) -> Vector2:
	return ground_pos + (_target - ground_pos).limit_length(walk_speed * seconds) if _stride else ground_pos


## Whether his blow is a shot.
func shoots() -> bool:
	return shot_layer != null and fight_reach > 1.0


## The pose code of the blow he strikes or takes now without its facing, or -1: he shows what he does as ever.
func _blow_pose(facing: int) -> int:
	if state != State.WANDER and state != State.KNOCKBACK:
		return -1
	var since := _life_t - _shows_from
	var show := WarFight.SHOT_SHOW if shoots() else SWING_SHOW
	if since < show and not (_stride and shoots()):
		_design()
		var n: int = _design_info[4][7 * 4 + facing]
		return mini(int(since / show * float(n)), n - 1) << 7 | 7 << 2
	if _life_t < _reel_at + WarFight.REEL:
		var guard := WarFight.guard_of(_design()) if _life_t >= _reel_at else -1
		if guard >= 0:
			return guard << 7 | 7 << 2
		if state == State.KNOCKBACK:
			return 0
	return -1


## The seconds until his arm is ready again after his last blow or shot (0: ready).
func swing_rest() -> float:
	return maxf(_struck_out_at + fight_swing - _life_t, 0.0)


## Recompute the walking pace from the current pace and statuses (a director that rescales `pace` calls this after).
func refresh_pace() -> void:
	walk_speed = _mind_speed()


func _mind_speed() -> float:
	# A status may slow it too (Death Mark's "slow": the share of its pace it keeps), or a power's hold on its pace
	# (pace_hold()): the stronger of the two.
	var v := FLEE_SPEED * pace if mind == Mind.FIGHT else _base_speed()
	if sick_left > 0.0 or not statuses.is_empty() or not pace_holds.is_empty():
		v = v * (SICK_PACE if sick_left > 0.0 else 1.0) * minf(float(statuses.get(&"slow", 1.0)), pace_hold())
	if grid != null:
		v *= grid.pace_at(ground_pos)
	# Crusade War 3 (CW3-2): the War Field's squad caps its figure's speed, last of all, so no status or hold ever raises it; a power's panic and flight are the god's, never capped.
	if speed_cap != INF and mind != Mind.PANIC and mind != Mind.FLEE:
		v = minf(v, speed_cap)
	return v


## A power holds its pace (`share` of it kept, 0 for no step of its own), under its own `source` (the power's instance id):
## several holds stack as the strongest of them, and each power lifts only its own (free_pace()). Kept apart from statuses
## "slow", which the missions and Death Mark write as they like: a power saving and restoring that one could undo another's.
func hold_pace(source: int, share: float) -> void:
	pace_holds[source] = share
	walk_speed = _mind_speed()


func free_pace(source: int) -> void:
	if pace_holds.erase(source):
		walk_speed = _mind_speed()


## The share of its pace now that is a walk (1.0 when it walks already, or slower): what a hold to a walk keeps (Decree's
## NO RUNNING, LawZone).
func walk_share() -> float:
	var full := _base_speed()
	return clampf(WALK_SPEED * pace / full, 0.0, 1.0) if full > 0.0 else 1.0


## The share of its pace the powers' holds leave it (1.0 for none).
func pace_hold() -> float:
	var m := 1.0
	for v in pace_holds.values():
		m = minf(m, float(v))
	return m


func _base_speed() -> float:
	match mind:
		Mind.PANIC:
			return PANIC_SPEED * pace
		Mind.RALLY:
			if corps != Corps.NONE:
				return PANIC_SPEED * pace
			return WALK_SPEED * ASSIST_PACE * pace
		Mind.RECOVER:
			return WALK_SPEED * RECOVER_PACE * pace
		Mind.ASSIST:
			return WALK_SPEED * ASSIST_PACE * pace
		Mind.SHELTER, Mind.DUTY:
			return PANIC_SPEED * pace
		Mind.CONFUSED:
			return WALK_SPEED * CONFUSED_PACE * pace
		Mind.COMPELLED:
			return (FLEE_SPEED if _compel_run else WALK_SPEED) * pace
		Mind.FLEE, Mind.FIGHT:
			return FLEE_SPEED * pace
		_:
			if mind == Mind.POST and hurrying:
				return PANIC_SPEED * pace
			return WALK_SPEED * pace * (Children.WALK_PACE if is_child() else 1.0)


## Whether it is on its way somewhere (a goal it has not reached).
func has_goal() -> bool:
	return _goal != Vector2.INF


## Whether the path ahead (the waypoint it is walking to and the `ahead` after it) runs through `r`.
func path_crosses(r: Rect2, ahead: int) -> bool:
	for k in range(maxi(_leg - 1, 0), mini(_leg + ahead, _path.size())):
		if r.has_point(_path[k]):
			return true
	return false


## Walk to `g` along the grid's path. A goal inside a building routes to its doorstep.
func set_goal(g: Vector2) -> void:
	if mind == Mind.ASLEEP:
		return  # a sleeper goes nowhere (Curfew)
	if _off_left > 0.0 and _off_rect.has_point(g):
		# Held off the place it means to go (hold_off()): it keeps the goal for when it is let in, and mills where it is.
		_off_goal = g
		_goal = Vector2.INF
		_path = PackedVector2Array()
		_leg = 0
		_repath_in = REPATH
		return
	_goal = g
	_leg = 0
	_no_route_to = Vector2.INF
	# Bent roads (bend_roads()): the goal stays its own, the route leads to the bend.
	_path = grid.path(ground_pos, g if _bend_to == Vector2.INF else _bend_to) if grid != null else PackedVector2Array()
	_repath_in = REPATH
	_idle = 0.0
	_pick_target()
	if smooth and _seen and short_cuts and _leg == 1 and _path.size() > 1 and _clear_to(_path[1]):
		_cut_via = _path[0]
		_cut_to = _path[1]
		_cut_from = ground_pos + Iso.screen_to_ground(_short)
		_cut_len = ground_pos.distance_to(_cut_via) + _cut_via.distance_to(_cut_to)


## Whether nobody is drawn turning back at the start of a route (_short_cut()).
static var short_cuts := true


## A route begins in the middle of the cell he stands in, often behind him. In the picture he does not turn back to it: while the rules take him
## there and on to the second waypoint he is drawn on the straight line to that, and is there when they are. What he is drawn beside himself for it.
func _short_cut(delta: float) -> Vector2:
	var rest := INF
	if _cut_len > 0.0:
		if _leg == 1 and _target == _cut_via:
			rest = ground_pos.distance_to(_cut_via) + _cut_via.distance_to(_cut_to)
		elif _leg == 2 and _target == _cut_to:
			rest = ground_pos.distance_to(_cut_to)
	if rest > _cut_len * 1.1:  # he is past it, was sent elsewhere, or was pushed
		_cut_len = 0.0
		if _short.length_squared() > 4.0:
			show_walk(0.1)
		return _short.move_toward(Vector2.ZERO, delta * 24.0)
	return Iso.ground_to_screen(_cut_to.lerp(_cut_from, minf(rest / _cut_len, 1.0)) - ground_pos)


## Whether nothing stands between him and `to`, a waypoint in the next cell.
func _clear_to(to: Vector2) -> bool:
	return ground_pos.distance_to(to) < WalkGrid.CELL * 2.2 and grid.walkable(ground_pos) and grid.walkable(ground_pos.lerp(to, 0.33)) \
		and grid.walkable(ground_pos.lerp(to, 0.66))


## Let a waiting person go: leave its spot and pick its route up again from where it stands (the waypoint it
## was heading for when it joined the crowd may now be behind it).
func release_from_queue() -> void:
	if queue_spot == Vector2.INF:
		return
	queue_spot = Vector2.INF
	queue_since = -1.0
	if _goal != Vector2.INF:
		set_goal(_goal)


## Next waypoint, or a drift around the anchor when there is nothing to walk to. DummyEnemy calls this
## whenever it reaches its current target.
func _pick_target() -> void:
	if queue_spot != Vector2.INF:
		_target = queue_spot
		return
	if is_running() or mind == Mind.RALLY:
		# DummyEnemy.tick() just set _idle before calling us, to pause at every target it reaches. That
		# suits a calm stroll but not a sprint: cancel it so a runner never stops between waypoints.
		_idle = 0.0
	if _unstick_left > 0.0:
		# Stepping back onto open ground (_watch_stuck()): that is where it walks until it is there.
		_unstick_next()
		_idle = 0.0
		return
	while _leg < _path.size():
		var p := _path[_leg]
		_leg += 1
		if grid != null and not grid.walkable(p):
			# The way closed under us (the bridge fell, a wall's rubble shifted the grid): drop the plan and
			# let the mind make a new one instead of walking through it.
			_goal = Vector2.INF
			_repath_in = 0.0
			break
		if ground_pos.distance_to(p) > 0.08:
			# The base unit's pause after every target, applied to a path of half-unit grid waypoints, turns
			# every walk into stop-and-go; nobody (calm or not) should stall mid-path, only on arrival.
			_idle = 0.0
			_target = p
			return
	_path = PackedVector2Array()
	_leg = 0
	if _goal != Vector2.INF and ground_pos.distance_to(_goal) > GOAL_REACH:
		# Out of waypoints but not there: hold position until the next plan.
		_target = ground_pos
		_repath_in = minf(_repath_in, 0.3)
		return
	_goal = Vector2.INF
	if mind == Mind.PANIC:
		_settle()
		return
	if mind == Mind.OBSERVE or mind == Mind.ASSIST or mind == Mind.SHELTER or mind == Mind.DUTY \
			or mind == Mind.WHISPERED or mind == Mind.COMPELLED or mind == Mind.FIGHT:
		_target = ground_pos
		return
	if mind == Mind.FLEE:
		_scurry()
		return
	if (mind == Mind.RALLY or mind == Mind.POST) and stand_face != Vector2.INF \
			and ground_pos.distance_to(anchor) <= GOAL_REACH * 2.0:
		# A guard man in his rank: he stands on his spot facing the way he was given, never shifting about.
		hurrying = false
		_target = anchor
		_facing = 1 if stand_face.x - stand_face.y > 0.0 else -1
		_back = stand_face.x + stand_face.y < 0.0
		return
	if mind == Mind.POST and ground_pos.distance_to(anchor) <= GOAL_REACH * 2.0:
		# At its post (the reach _think() re-paths beyond): shifting about it is at a walk again. A goal dropped short of
		# the post (the way closed) is not an arrival: the re-path keeps the run.
		hurrying = false
		if drill_face != Vector2.INF and anchor == post and corps == Corps.NONE:
			# At drill: it stands on its spot facing its dummy instead of shifting about.
			_target = anchor
			var d := drill_face - ground_pos
			_facing = 1 if d.x - d.y > 0.0 else -1
			_back = d.x + d.y < 0.0
			return
	_drift()


## A calm citizen arrived at a work, errand or leisure stop (RoutineManager.Place), within STOP_REACH of it: it stands
## there, working or talking, until the routine sends it on. At home it mills about as before.
func _at_stop() -> bool:
	return mind == Mind.CALM and not soldier and (last_place == RoutineManager.Place.WORK
		or last_place == RoutineManager.Place.ERRAND or last_place == RoutineManager.Place.LEISURE) \
		and ground_pos.distance_to(anchor) <= STOP_REACH


## A small aimless step: citizens milling about their street, soldiers shifting at their post. Walked straight, with no
## route, so it goes only where a straight walk is open ground (straight_clear()): the spot drawn about the anchor, else
## that spot turned a quarter, a half and three quarters about the anchor, else half and then a quarter of the way to it.
## None open: a calm citizen out of its street (farther from its anchor than twice the spread) walks back to the anchor
## by a route (set_goal()) -- or, with no route there, mills about where it stands (the same spot and its turns, about its
## feet); anyone else, or with nothing open, stands, and the next drift tries again. The spot is drawn as it always was (two
## draws), so the alternatives cost the random sequence nothing.
func _drift() -> void:
	if (dig_shown > 0.0 or _at_stop()) and _bend_to == Vector2.INF:
		# (Interaction art) At a work, errand or leisure stop, or digging at the rubble: it stays on its spot -- unless its
		# roads are bent (bend_roads()): then it mills about the bend like everyone caught.
		_target = ground_pos
		return
	var spread := POST_SPREAD
	if mind == Mind.CALM or mind == Mind.RECOVER or mind == Mind.REGROUP or mind == Mind.CONFUSED:
		spread = CALM_SPREAD if profile == null else PLACE_SPREAD
	var off := Vector2(rng.randf_range(-spread, spread), rng.randf_range(-spread, spread))
	# Bent roads (bend_roads()): it mills about the bend instead, within its gather.
	var home := anchor
	if _bend_to != Vector2.INF:
		home = _bend_to
		off = off.limit_length(_bend_gather)
	# Held off a place (hold_off()): it mills about where it was turned away to, never onto the place.
	if _off_left > 0.0:
		home = _off_home
	var to := _drift_spot(home + off)
	if _drift_open(to):
		_target = to
		return
	for turn in [PI * 0.5, PI, PI * 1.5]:
		var other := _drift_spot(home + off.rotated(turn))
		if _drift_open(other):
			_target = other
			return
	for part in [0.5, 0.25]:
		var short := ground_pos.lerp(to, part)
		if _drift_open(short):
			_target = short
			return
	if mind == Mind.CALM and _off_left <= 0.0 and ground_pos.distance_to(home) > spread * 2.0:
		# Out of its street (a stroll, a goal given up at a doorstep) with no straight way back: home by the streets.
		if grid == null or anchor != _no_route_to or grid.version != _no_route_version:
			set_goal(anchor)
			if not _path.is_empty():
				return
			# No route there (its anchor lies in a corner the walk grid has shut off): not asked again until it has
			# walked a route somewhere else or the grid changes.
			_goal = Vector2.INF
			_no_route_to = anchor
			_no_route_version = grid.version if grid != null else -1
		# It mills about where it stands instead.
		for turn in [0.0, PI * 0.5, PI, PI * 1.5]:
			var here := _drift_spot(ground_pos + off.rotated(turn))
			if straight_clear(here):
				_target = here
				return
	_target = ground_pos


## A drift may go to `to`: a straight walk there is clear (straight_clear()), and it is not on a place it is held off.
func _drift_open(to: Vector2) -> bool:
	if _off_left > 0.0 and _off_rect.has_point(to):
		return false
	return straight_clear(to)


## A drift's spot on open ground: `to`, or the nearest open cell within 3 (where it stands when there is none).
func _drift_spot(to: Vector2) -> Vector2:
	if grid == null:
		return to
	var free := grid.nearest_walkable(to, 3)
	return free if free != Vector2.INF else ground_pos


## Whether a straight walk from where it stands to `to` stays on ground a body can really cross: it touches no cell the
## walk grid has closed (every cell the line passes through, corners too -- WalkGrid.clear_line()'s half-cell samples can
## step over a corner) -- which rules out every gap beside a house or a tree the grid shuts but a building's margin lets a
## body into -- and, looked at every STRAIGHT_SAMPLE, no building's margin as its steps see it (step_margin). One already
## standing in a closed cell or a margin (put there by a shove, a fold, a spawn) may walk out of it, as _step_blocked()
## lets it step out of a margin: the stretch before the walk is out of it does not count, any after does -- but on the way
## out of a margin it never steps into a footprint it was not already in, and it must end on an open cell. A walk of no
## length is clear. True with neither a grid nor a field to ask (each is asked only when there).
func straight_clear(to: Vector2) -> bool:
	var span := to - ground_pos
	if span.length_squared() < 0.000001:
		return true
	if grid != null and not _cells_open(ground_pos, to):
		return false
	var n := maxi(ceili(span.length() / STRAIGHT_SAMPLE), 1)
	var in_margin := block_env != null and block_env.blocked(ground_pos, step_margin)
	var in_foot := in_margin and block_env.blocked(ground_pos, 0.0)
	for k in range(1, n + 1):
		var p := ground_pos + span * (float(k) / float(n))
		if block_env != null:
			if not block_env.blocked(p, step_margin):
				in_margin = false
				in_foot = false
			elif not in_margin:
				return false
			elif block_env.blocked(p, 0.0):
				if not in_foot:
					return false
			else:
				in_foot = false
	return true


## straight_clear()'s grid half: every walk-grid cell the line from `a` to `b` passes through is open (where the line runs
## exactly through a cell corner, both cells beside it as well), but for a first stretch of closed cells when `a` is in
## one; and the cell of `b` is open.
func _cells_open(a: Vector2, b: Vector2) -> bool:
	var g := grid.grid
	var id := grid.world_to_id(a)
	var last := grid.world_to_id(b)
	var off := not (g.is_in_boundsv(id) and not g.is_point_solid(id))
	var span := b - a
	var sx := 1 if span.x > 0.0 else -1
	var sy := 1 if span.y > 0.0 else -1
	var cell := WalkGrid.CELL
	var t_x := INF if span.x == 0.0 else ((float(id.x + (1 if sx > 0 else 0)) * cell) - a.x) / span.x
	var t_y := INF if span.y == 0.0 else ((float(id.y + (1 if sy > 0 else 0)) * cell) - a.y) / span.y
	var d_x := INF if span.x == 0.0 else cell / absf(span.x)
	var d_y := INF if span.y == 0.0 else cell / absf(span.y)
	var guard := absi(last.x - id.x) + absi(last.y - id.y) + 2
	while id != last and guard > 0:
		guard -= 1
		var through: Array[Vector2i] = []
		if absf(t_x - t_y) < 0.000001:
			through = [id + Vector2i(sx, 0), id + Vector2i(0, sy)]
			id += Vector2i(sx, sy)
			t_x += d_x
			t_y += d_y
		elif t_x < t_y:
			id.x += sx
			t_x += d_x
		else:
			id.y += sy
			t_y += d_y
		through.append(id)
		for c: Vector2i in through:
			if g.is_in_boundsv(c) and not g.is_point_solid(c):
				off = false
			elif not off:
				return false
	# Still in the closed cells at `b`: no way out along this line (nor, never reaching `b`'s cell, any line at all).
	return not off and id == last


## The stuck watchdog (UNSTICK_AFTER): after the step, see whether this walker has got nearer its waypoint; stuck, it
## steps back onto open ground and plans again (_unstick()).
func _watch_stuck(delta: float) -> void:
	if _unstick_left > 0.0:
		_unstick_left -= delta
		if _unstick_left <= 0.0 or ground_pos.distance_to(_unstick_way[_unstick_way.size() - 1]) <= UNSTICK_NEAR:
			_end_unstick()
		return
	if _path.is_empty() or not _walking_a_path():
		_stuck_to = Vector2.INF
		_stuck_t = 0.0
		return
	var d := ground_pos.distance_to(_target)
	if _target != _stuck_to or d <= _stuck_best - UNSTICK_GAIN:
		_stuck_to = _target
		_stuck_best = d
		_stuck_t = 0.0
		return
	_stuck_t += delta
	if _stuck_t >= UNSTICK_AFTER:
		_unstick()


## Out in the open on its feet, free to walk (not queued, held, asleep, down, frozen, startled, stumbling or pausing),
## on a path to a goal it has not reached, and not standing on the waypoint it walks to -- the only walker the watchdog
## counts. One holding a spot (a post, a door, a place to watch or work from) has its waypoint at its feet.
func _walking_a_path() -> bool:
	if _goal == Vector2.INF or _path.is_empty() or state != State.WANDER or inside or queue_spot != Vector2.INF:
		return false
	if mind == Mind.ASLEEP or mind == Mind.HOLD or is_frozen() or wait > 0.0 or _idle > 0.0:
		return false
	if _scream_left > 0.0 or _down_left > 0.0 or _getup_left > 0.0 or _down_pending or _stumble > 0.0 or _startle_left > 0.0:
		return false
	# Short of the waypoint by more than a step's arrival (ARRIVE), not by half a goal's reach: a walker pinned a hair
	# short of a waypoint inside a building's margin (the step past it refused, the slide too) never arrives, and must count.
	return ground_pos.distance_to(_goal) > GOAL_REACH and ground_pos.distance_to(_target) > ARRIVE


## Stuck: walk the way out (_way_out()) on the footprints alone, for UNSTICK_FOR beyond the time the walk takes.
func _unstick() -> void:
	_stuck_to = Vector2.INF
	_stuck_t = 0.0
	var way := _way_out()
	if way.is_empty():
		return
	unsticks += 1
	_unstick_way = way
	_unstick_leg = 0
	var length := ground_pos.distance_to(way[0])
	for k in range(1, way.size()):
		length += way[k - 1].distance_to(way[k])
	_unstick_left = UNSTICK_FOR + length / maxf(walk_speed, 0.1)
	step_margin = 0.0
	_target = way[0]
	_idle = 0.0


## The next point of the way out, or the last held until the step back is done (_pick_target() while unsticking).
func _unstick_next() -> void:
	while _unstick_leg < _unstick_way.size() - 1 and ground_pos.distance_to(_unstick_way[_unstick_leg]) < ARRIVE * 2.0:
		_unstick_leg += 1
	_target = _unstick_way[_unstick_leg]


## Back on open ground (or the time is up): the body's margin again, and the way to its goal planned from here.
func _end_unstick() -> void:
	_unstick_left = 0.0
	_unstick_way = PackedVector2Array()
	step_margin = STEP_MARGIN
	if _goal != Vector2.INF and state != State.DEAD:
		set_goal(_goal)


## The way back onto open ground: the shortest walk (in UNSTICK_STEP steps, each point UNSTICK_CLEAR off every
## footprint, within UNSTICK_REACH) to a cell of the path still ahead whose centre is clear of the margins, ending on
## that centre -- the walk grid has the gap closed, so its own way out can lead into a pocket it has no route from.
## With no such way, the nearest free cell clear of the margins within UNSTICK_CELLS that a straight walk reaches
## without entering a footprint. Empty when there is neither.
func _way_out() -> PackedVector2Array:
	var out := PackedVector2Array()
	if grid == null or block_env == null:
		return out
	var want := {}
	for k in range(maxi(_leg - 1, 0), _path.size()):
		if not block_env.blocked(_path[k]):
			want[grid.world_to_id(_path[k])] = true
	var reach := roundi(UNSTICK_REACH / UNSTICK_STEP)
	var from := {Vector2i.ZERO: Vector2i.ZERO}  # lattice point -> the one it was reached from
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	var head := 0
	while head < queue.size() and not want.is_empty():
		var c := queue[head]
		head += 1
		var at := ground_pos + Vector2(c) * UNSTICK_STEP
		var id := grid.world_to_id(at)
		if c != Vector2i.ZERO and want.has(id):
			var k := c
			while k != Vector2i.ZERO:
				out.append(ground_pos + Vector2(k) * UNSTICK_STEP)
				k = from[k]
			out.reverse()
			out.append(grid.id_to_world(id))
			return _pulled(out)
		for dir: Vector2i in UNSTICK_DIRS:
			var n := c + dir
			if from.has(n) or absi(n.x) > reach or absi(n.y) > reach:
				continue
			var p := ground_pos + Vector2(n) * UNSTICK_STEP
			if block_env.blocked(p, UNSTICK_CLEAR) or block_env.blocked((at + p) * 0.5, 0.0):
				continue
			from[n] = c
			queue.append(n)
	var best := Vector2.INF
	var best_d := INF
	var me := grid.world_to_id(ground_pos)
	for dy in range(-UNSTICK_CELLS, UNSTICK_CELLS + 1):
		for dx in range(-UNSTICK_CELLS, UNSTICK_CELLS + 1):
			var c := me + Vector2i(dx, dy)
			if not grid.grid.is_in_boundsv(c) or grid.grid.is_point_solid(c):
				continue
			var w := grid.id_to_world(c)
			var d := w.distance_to(ground_pos)
			if d < best_d and d > UNSTICK_NEAR and not block_env.blocked(w) and _footprints_clear(ground_pos, w, 0.0):
				best = w
				best_d = d
	if best != Vector2.INF:
		out.append(best)
	return out


## `way` with every point dropped that a straight walk between its neighbours, UNSTICK_CLEAR off every footprint, does
## not need (a staircase of lattice steps becomes a few straight legs).
func _pulled(way: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var at := ground_pos
	var i := 0
	while i < way.size():
		var j := way.size() - 1
		while j > i and not _footprints_clear(at, way[j], UNSTICK_CLEAR):
			j -= 1
		at = way[j]
		out.append(at)
		i = j + 1
	return out


## Whether a straight walk from `a` to `b` keeps `margin` off every footprint (sampled every 0.05).
func _footprints_clear(a: Vector2, b: Vector2, margin: float) -> bool:
	var n := maxi(ceili(a.distance_to(b) / 0.05), 1)
	for k in range(1, n + 1):
		if block_env.blocked(a.lerp(b, float(k) / float(n)), margin):
			return false
	return true


# --- What the town does to a person ------------------------------------------

## A danger of radius `radius` at `from` is on top of it: run clear of it, to LOCAL_FLEE beyond its edge, then
## wait and go back to its day (_settle()). Not to a gate: evacuation is the staged alarm's call. A soldier (v0.11.1) runs
## from a danger the god lays on him as a citizen does (the town's own frights are not laid on him: Crowd._react()); he
## never takes cover, and settled he goes back to what he was doing (_soldier_back()).
## `startle` false skips the freeze of a fresh fright (a person in a ground fire does not stand still in it). `may_shelter` false
## skips the shelter roll (a status that kills him where he stands: Withering.SHELTERS). `forced` is a power's own touch on this very person
## (Divine Schism, the law mark): a shelter escort never steadies it away.
func panic(from: Vector2, radius := 1.0, kind := &"", startle := true, may_shelter := true, forced := false) -> void:
	if mind == Mind.ASLEEP and state != State.DEAD:
		if _deep_sleep:
			return  # a deep sleep (Veil) sleeps through any noise; only a hurt wakes it
		wake()  # a danger close enough to frighten is loud enough to wake
	if resists_mind() or mind == Mind.FLEE or mind == Mind.SHELTER or inside or state == State.DEAD or mind == Mind.FIGHT:
		return
	if home_sick or (not statuses.is_empty() and (is_shadow() or is_dreaded())):
		return  # the sick walk home whatever happens; a shadow sees nothing; the dreaded cannot run (Veil)
	if held_by_will(WILL_ABSOLUTE):
		return  # a Dominion stronger than fear
	if fearless_left > 0.0 and not burning():
		flinch(from)  # a mind told there is nothing to fear still turns -- unless he is on fire (fair life, 2026-11-20)
		return
	if not forced and crowd != null and crowd.shelter_escort != null and crowd.shelter_escort.steadied(self, from, radius):
		return  # a household led to shelter holds against a near miss while its escort stands by (ShelterEscort)
	# A sturdy building nearby may be better than running (ShelterManager).
	if may_shelter and shelters != null and mind != Mind.PANIC and shelters.try_shelter(self, from, radius, kind):
		awareness = Awareness.THREATENED
		return
	_drop_hold_off()  # a fright ends any hold-off: nothing is kept back to be restored over the flight
	var from_other_mind := mind != Mind.PANIC
	_hold_begin()
	mind = Mind.PANIC
	awareness = Awareness.THREATENED
	# Set here, not left for the next _think(): that can be a frame away now that thinking is half-rate, and a
	# jolt should visibly speed someone up the instant it lands, not on a coin-flip frame.
	walk_speed = _mind_speed()
	_panic_left = PANIC_SECONDS
	_threat = from
	_threat_r = radius
	# A child runs to a grown-up of its own family nearby instead, and keeps close for its fright (Children).
	if not _run_to_kin():
		_flee_local()
	if from_other_mind and startle:
		# (v0.11.2) Frozen first: _idle too, as thinking is half-rate and the base tick would step on the off frame.
		_startle_left = startle_seconds()
		_idle = maxf(_idle, _startle_left)


## How long this person freezes in fright (v0.11.2, STARTLE): a hash of their own rng seed, fixed and never drawn from any
## generator, so no random stream shifts.
func startle_seconds() -> float:
	var h := posmod(rng.seed * 2654435761, 1000)
	var wait := STARTLE.x + (STARTLE.y - STARTLE.x) * float(h) / 999.0
	return wait / crowd.nerve_of(self) if crowd != null else wait


## Frozen in fright, before running (v0.11.2).
func startled() -> bool:
	return _startle_left > 0.0


## A steadied person's start at `from` (fair life, 2026-11-20): turn to it, freeze startle_seconds(), stare until
## FLINCH_SECONDS from the start, then carry on; he does not move meanwhile. His mind, anchor and
## awareness are untouched and nothing is drawn from any generator. Refused while one runs, and for the dead, those
## indoors, and anyone not calm, recovering, looking or on duty (a duty citizen still walking to a goal keeps going; a soldier: not at his post, or hurrying).
func flinch(from: Vector2) -> void:
	if _flinch_left > 0.0 or state == State.DEAD or inside or night_indoors or held_by_will(WILL_ABSOLUTE) or resists_mind():
		return
	# The same eligibility observe() always had: a soldier standing at his post, a citizen calm, recovering, looking or on duty.
	if soldier:
		if mind != Mind.POST or hurrying:
			return
	elif not (mind == Mind.CALM or mind == Mind.RECOVER or mind == Mind.OBSERVE or mind == Mind.DUTY):
		return
	elif mind == Mind.DUTY and has_goal():
		return  # on his way somewhere on purpose (a bolting lamb, an escort): he keeps going (fair life T5)
	if soldier and has_goal():
		return  # a soldier walking back to his post keeps going the same way (fair life final review M5)
	_flinch_left = FLINCH_SECONDS
	_flinch_t = 0.0
	_flinch_from = from
	_idle = maxf(_idle, startle_seconds())
	_face_flinch()


## A fair goer standing in his talking group faces its middle (fair life, 2026-11-20). The flinch's own facing wins while it
## runs: _think() returns before it gets here.
func _face_chat() -> void:
	var d := chat_at - ground_pos
	if absf(d.x - d.y) > 0.0001:
		_facing = 1 if d.x - d.y > 0.0 else -1
	if absf(d.x + d.y) > 0.0001:
		_back = d.x + d.y < 0.0


func flinching() -> bool:
	return _flinch_left > 0.0


## Where the flinch looks: the one place his facing is set while it runs (a talk pose must give way to it).
func _face_flinch() -> void:
	var d := _flinch_from - ground_pos
	if absf(d.x - d.y) > 0.0001:
		_facing = 1 if d.x - d.y > 0.0 else -1
	if absf(d.x + d.y) > 0.0001:
		_back = d.x + d.y < 0.0


## Something else has taken the mind while a flinch runs (a whisper, a compel, a confuse, a fight, a director's duty order):
## the flinch is over, as the startle is (final review I1). A flinch never sets a goal, so a goal
## on a duty citizen is always someone else's order.
func _flinch_overruled() -> bool:
	if held_by_will(WILL_ABSOLUTE) or resists_mind():
		return true
	if soldier:
		return mind != Mind.POST or hurrying or has_goal()  # a duty order (a gate checker stepping out, a beat) ends the stare (soldier duties merge)
	if not (mind == Mind.CALM or mind == Mind.RECOVER or mind == Mind.OBSERVE or mind == Mind.DUTY):
		return true
	return mind == Mind.DUTY and _goal != Vector2.INF


## A flinch cut short by an order that takes the mind (final review I1): no stare left, and he stands
## where he is, so the order's own goal is the next thing he walks to.
func _flinch_end() -> void:
	if _flinch_left <= 0.0:
		return
	_flinch_left = 0.0
	_target = ground_pos
	_idle = 0.0


## One think of a flinch; true when it holds the person this think (he freezes and stares).
func _flinch_think(delta: float) -> bool:
	if _flinch_overruled():
		_flinch_left = 0.0
		return false
	if state != State.WANDER or inside or mind == Mind.PANIC or mind == Mind.FLEE or mind == Mind.SHELTER or mind == Mind.ASLEEP:
		_flinch_left = 0.0
		return false
	var freeze := startle_seconds()
	_flinch_t += delta
	_flinch_left = maxf(FLINCH_SECONDS - _flinch_t, 0.0)
	if _flinch_left <= 0.0:
		if mind == Mind.DUTY:
			# Back to his place (he never left it): as a duty always does.
			if _goal == Vector2.INF and ground_pos.distance_to(anchor) < 2.0 and straight_clear(anchor):
				_target = anchor
				_idle = 0.0
			else:
				set_goal(anchor)
		return false
	if _flinch_t < freeze:
		_idle = maxf(_idle, 0.25)  # thinking is half-rate: hold him past the next think
		_face_flinch()
		return true
	_idle = maxf(_idle, 0.25)
	_face_flinch()
	return true


## Something happened within sight or earshot at `from`: stop and look at it for a moment. Only a calm or recovering
## citizen does (v0.11.1: and a soldier standing at his post); the frightened and the fleeing are past looking. A positive `seconds` sets how long (v0.08: the
## watchman staring at the falling star), else it is OBSERVE_SECONDS at random.
func observe(from: Vector2, seconds := -1.0) -> void:
	if night_indoors or resists_mind() or state == State.DEAD:
		return
	if home_sick or (not statuses.is_empty() and (is_shadow() or is_dreaded())):
		return  # (Veil) the sick, a shadow and the dreaded look at nothing
	if fearless_left > 0.0:
		flinch(from)  # told there is nothing to fear, he still turns to look (fair life, 2026-11-20)
		return
	if soldier:
		if mind != Mind.POST or hurrying:
			return  # a soldier looks up from his post; one going somewhere has no time
	elif not (mind == Mind.CALM or mind == Mind.RECOVER):
		return
	_hold_begin()
	_lured = false
	look_up = false
	mind = Mind.OBSERVE
	awareness = maxi(awareness, Awareness.CONCERNED) as Awareness
	_threat = from
	_observe_left = seconds if seconds > 0.0 else rng.randf_range(OBSERVE_SECONDS.x, OBSERVE_SECONDS.y)
	_goal = Vector2.INF
	_path = PackedVector2Array()
	_leg = 0
	_target = ground_pos
	walk_speed = _mind_speed()


## Pestilence (v0.06): catch the plague, with `seconds` to live. Soldiers too (v0.07.1); the dead and the already sick
## do not.
func infect(seconds: float) -> bool:
	if state == State.DEAD or sick_left > 0.0:
		return false
	sick_left = seconds
	sick_total = seconds
	walk_speed = _mind_speed()
	return true


## Pestilence (v0.07.1): 0 when healthy, else 1..SICK_STAGES by how much of the sickness has run.
func sick_stage() -> int:
	if sick_left <= 0.0 or state == State.DEAD:
		return 0
	var run := 1.0 - sick_left / maxf(sick_total, 0.001)
	return clampi(1 + int(run * float(SICK_STAGES)), 1, SICK_STAGES)


## Pestilence (v0.07.1): the sickness's colour now, green when caught to red near death; white when healthy.
func sick_color() -> Color:
	var stage := sick_stage()
	return SICK_COLORS[stage - 1] if stage > 0 else Color.WHITE


## Discord (v0.06): forget everything for `seconds` -- duty, the day, even the way out -- and amble about where it
## stands under a violet swirl; then pick up again (flee if it was fleeing, else back to its day, where a responder's
## manager takes it back). A fright still works on it.
func confuse(seconds: float, swirl := true) -> void:
	if resists_mind() or inside or state == State.DEAD:
		return
	_hold_begin()
	_was_fleeing = mind == Mind.FLEE
	_confused_swirl = swirl
	release_from_queue()
	passing_gate = null
	mind = Mind.CONFUSED
	_confused_left = seconds
	anchor = ground_pos
	_goal = Vector2.INF
	_path = PackedVector2Array()
	_leg = 0
	walk_speed = _mind_speed()
	_drift()


## The confusion lifts.
func _come_to() -> void:
	_confused_left = 0.0
	if _was_fleeing and not soldier:
		mind = Mind.CALM
		flee()
	else:
		_recover(rng.randf_range(1.0, 2.0))


## Drawn by a Will-o'-Wisp (v0.06): walk to `at` and stand staring at the light for `seconds` (the watching mind,
## with a walk first), then back to its day. Only a citizen going about its day, watching, recovering or regrouping
## comes, and (v0.11.1) a soldier standing at his post or holding the ground (SOLDIER_LURABLE), and a director's charge
## on duty that answers a lure (answers_lure); true when it did. `from` is where the lure comes from when that is not `at` (the
## Wisp's light, whose drawn stand round it): a charge answers only a source within `reach` of him (WillOWisp.CHARGE_LURE_R, whatever
## casts it -- a Death Mark's body too, Decision 28; the Wisp passes his lure_reach); he returns to his duty when it ends.
func lure(at: Vector2, seconds: float, from := Vector2.INF, reach := WillOWisp.CHARGE_LURE_R) -> bool:
	if resists_mind() or inside or state == State.DEAD:
		return false
	if answers_lure and ground_pos.distance_to(from if from != Vector2.INF else at) > reach:
		return false
	if soldier:
		if not mind in SOLDIER_LURABLE or hurrying:
			return false
	elif not (mind in LURABLE or (answers_lure and mind == Mind.DUTY)):
		return false
	elif crowd != null and not answers_lure and crowd.cordon_blocks(ground_pos, at):
		return false  # a cordon's rope lies between a citizen and the light (CordonDuty)
	if answers_lure and not soldier:
		_duty_lured = mind == Mind.DUTY or (_duty_lured and mind == Mind.OBSERVE and _lured)
	else:
		_duty_lured = false
	_hold_begin()
	_lured = true
	mind = Mind.OBSERVE
	awareness = maxi(awareness, Awareness.CONCERNED) as Awareness
	_threat = at
	_observe_left = seconds
	walk_speed = _mind_speed()
	set_goal(at)
	return true


## Mirrorfold Passage: set down at `to` (or the nearest ground to it) in mid-stride and none the wiser. Its mind is
## untouched; it walks on to wherever it was going -- its goal, or the step it was taking -- by a new path from where
## it now stands. A place held in a gate's queue is let go: the gate takes it back when it comes round again. False
## when it is inside somewhere or there is no ground there.
func fold(to: Vector2) -> bool:
	if inside or state == State.DEAD:
		return false
	if crowd != null:
		to = crowd.send_point(self, to)  # a maze's walls (Crowd.send_rule); unset: `to` as it was
	if grid != null and not grid.walkable(to):
		to = grid.nearest_walkable(to, 4)
		if to == Vector2.INF:
			return false
	var bound := _goal if _goal != Vector2.INF else _target
	queue_spot = Vector2.INF
	queue_since = -1.0
	ground_pos = to
	_sync_position()
	set_goal(bound)
	return true


## Stepped out of a falling building's footprint (Crowd.clear_ground): set down at `to` where it stands, its goal kept
## and re-planned from there; a place in a gate's queue is given up unless `keep_queue`. Not for people inside somewhere.
func step_out(to: Vector2, keep_queue := false) -> void:
	if not keep_queue:
		queue_spot = Vector2.INF
		queue_since = -1.0
	# Set down, not stuck: the stuck watchdog starts over, and a step back onto open ground it was taking (_unstick())
	# is over -- that way was planned on ground that has just fallen in.
	_stuck_to = Vector2.INF
	_stuck_t = 0.0
	if _unstick_left > 0.0:
		_unstick_left = 0.0
		_unstick_way = PackedVector2Array()
		step_margin = STEP_MARGIN
	ground_pos = to
	_sync_position()
	_target = ground_pos
	if _goal != Vector2.INF:
		set_goal(_goal)


## Space folded under it (The Folded Ward): set down at `to` -- open ground its caller has chosen -- in mid-stride, and
## none the wiser. Its mind is untouched. With `walk_on` it goes on where it was going: to its goal, by a way planned
## again from `to`; with no goal, the step it was taking is carried along with it (or, where that step is not open from
## `to`, it stands and its next step is its own). With `walk_on` false it is only stopped at `to` and its walk goes on
## from there. A throw flies on from `to`. Either way the jump is not being stuck: the stuck watchdog starts over and a
## step back onto open ground it was taking is over. A place held in a gate's queue is let go. False when it is dead,
## frozen or inside somewhere, and it stays where it is.
func wrap_to(to: Vector2, walk_on := true) -> bool:
	if inside or state == State.DEAD or is_frozen():
		return false
	var shift := to - ground_pos
	_stuck_to = Vector2.INF
	_stuck_t = 0.0
	if _unstick_left > 0.0:
		_unstick_left = 0.0
		_unstick_way = PackedVector2Array()
		step_margin = STEP_MARGIN
	ground_pos = to
	warps += 1
	_sync_position()
	if not walk_on:
		return true
	if queue_spot != Vector2.INF:
		queue_spot = Vector2.INF
		queue_since = -1.0
	if _goal != Vector2.INF:
		set_goal(_goal)
	elif state == State.WANDER:
		var step := _target + shift
		_target = step if straight_clear(step) else to
	return true


## Turned away from a place (The Folded Ward's NO WAY IN): for `seconds` it is held off `r`. It walks on along `heading`
## for `walk_away` seconds (as far as a straight walk is open), then mills about where it stands, never onto `r`. Any
## route it means to take into `r` -- its goal now, a post, a street, an errand -- is kept for later and not walked
## (set_goal()); a goal outside `r` it walks as ever (a fright sends it off as usual). When the time is up (or
## end_hold_off()) it takes up the goal it was kept from, if any. Its mind is untouched; nothing is drawn from any rng
## here. No path is walked while it mills, so the stuck watchdog has nothing to count. With `path_too` a goal outside `r` whose
## path runs through it (path_crosses(), CordonDuty.PATH_AHEAD ahead) is kept back too. False when it is dead or inside.
func hold_off(r: Rect2, seconds: float, heading: Vector2, walk_away: float, path_too := false) -> bool:
	if state == State.DEAD or inside or seconds <= 0.0:
		return false
	var kept := _off_goal if _off_left > 0.0 else Vector2.INF
	if _goal != Vector2.INF and (r.has_point(_goal) or (path_too and path_crosses(r, CordonDuty.PATH_AHEAD))):
		kept = _goal
	_off_rect = r
	_off_left = seconds
	_off_goal = kept
	if kept != Vector2.INF:
		_goal = Vector2.INF
		_path = PackedVector2Array()
		_leg = 0
		_repath_in = REPATH
	_stuck_to = Vector2.INF
	_stuck_t = 0.0
	# On along the heading it came out with, as far as walk_away takes it on open ground off the place.
	var away := ground_pos
	var dir := heading.normalized() if heading.length() > 0.0001 else Vector2.ZERO
	for part: float in [1.0, 0.5, 0.25]:
		var to := ground_pos + dir * walk_speed * walk_away * part
		if not r.has_point(to) and straight_clear(to):
			away = to
			break
	_off_home = away
	if _goal == Vector2.INF and state == State.WANDER:
		_target = away
		_idle = 0.0
	return true


## Let in again: no longer held off its place; the goal it was kept from is taken up from where it stands.
func end_hold_off() -> void:
	if _off_left <= 0.0 and _off_goal == Vector2.INF:
		return
	_off_left = 0.0
	var g := _off_goal
	_off_goal = Vector2.INF
	_off_home = Vector2.INF
	if g != Vector2.INF and state != State.DEAD and not inside and _goal == Vector2.INF \
			and (mind == Mind.CALM or mind == Mind.RECOVER or mind == Mind.REGROUP):
		set_goal(g)


## A fright (flee(), panic()) ends a hold-off with no goal given back: the flight is his own.
func _drop_hold_off() -> void:
	_off_left = 0.0
	_off_goal = Vector2.INF
	_off_home = Vector2.INF


## Whether it is held off a place now (hold_off()).
func held_off() -> bool:
	return _off_left > 0.0


## The ground it is held off now (hold_off()); an empty rect when it is not.
func held_rect() -> Rect2:
	return _off_rect if _off_left > 0.0 else Rect2()


## Where it means to be: its goal; or, kept from one (hold_off()), that goal; else its anchor (a citizen's street, a
## soldier's post).
func bound_for() -> Vector2:
	if _goal != Vector2.INF:
		return _goal
	if _off_goal != Vector2.INF:
		return _off_goal
	return anchor


## The roads lie (All Roads Lead Here): for `seconds`, every route it plans -- home, to its post, to a gate, away from a
## danger, wherever any mind sends it (set_goal()) -- leads to `to` instead. Its mind and its goal stay its own: it
## arrives, finds it is not where it meant to be, plans again, and the new route brings it back. Milling about (_drift())
## it mills within `gather` of `to`; a gate's waiting crowd lets it go (Crowd._gates()). Walking somewhere, it takes the
## bent road at once; one inside a building is caught when it comes out and plans its way. False when it is dead.
func bend_roads(to: Vector2, seconds: float, gather: float) -> bool:
	if state == State.DEAD:
		return false
	_bend_to = to
	_bend_left = seconds
	_bend_gather = gather
	if inside:
		return true
	passing_gate = null
	if queue_spot != Vector2.INF:
		release_from_queue()  # re-plans its goal, by the bent road
	elif _goal != Vector2.INF:
		set_goal(_goal)
	return true


## The roads run true again: one walking somewhere plans its own goal anew from where it stands; one standing or milling
## goes back to its day by its own mind (the drift about its anchor, the post, the way out).
func unbend_roads() -> void:
	if _bend_to == Vector2.INF:
		return
	_bend_to = Vector2.INF
	_bend_left = 0.0
	if state == State.DEAD or inside:
		return
	if _goal != Vector2.INF:
		set_goal(_goal)


## Whether its roads are bent now (bend_roads()).
func roads_bent() -> bool:
	return _bend_to != Vector2.INF


## Where its bent roads lead (Vector2.INF when they run true).
func bent_to() -> Vector2:
	return _bend_to


## Minds another power or one of the town's managers holds a person in (rewind()): on a duty, at a fire, taking cover,
## regrouping with the household, confused, whispered, compelled, fighting, asleep. The hold is its owner's to end.
const REWIND_HELD := [Mind.DUTY, Mind.ASSIST, Mind.SHELTER, Mind.REGROUP, Mind.CONFUSED, Mind.WHISPERED, Mind.COMPELLED,
	Mind.FIGHT, Mind.ASLEEP]
## A soldier's orders (rewind()): his post, the rally, holding the ground.
const REWIND_ORDERS := [Mind.POST, Mind.RALLY, Mind.HOLD]


## Turned back (Yesterday's Door; `was` is a record from TimeTrail.back()): put back where it stood then and, where that is
## its own to take up again, doing what it did then; then it stands dazed `daze` seconds and carries on from there (a
## danger still about frightens it again as usual). False when it is left as it is. The rules:
##   - Only one on its feet out in the open now, and out in the open then, is turned back: the dead stay dead; one inside a
##     building now or then, or thrown, pulled or frozen in ice now, is left. It stands on the nearest open walk-grid cell
##     to where it stood (within 4); with none it is left. A gate's queue, a stumble, a fright's freeze, a fall, a step
##     back onto open ground it was in are over: none of them had happened then.
##   - A mind of its own is put back with what it was counting down: its day (CALM, RECOVER: its anchor, the stay left, the
##     place it was walking to), a fright (PANIC: the danger, the seconds of it left, where it was running), its flight
##     (FLEE: the way out it was making for, or a new plan at once), a look (OBSERVE: at what, and the seconds left); its
##     awareness too.
##   - A mind held by another power or a manager (REWIND_HELD, or staring at a lure), now or then, is kept as it is now: a
##     hold put back without its owner would never end, and one taken away would leave its owner waiting. Only the body
##     steps back; it walks on to where the hold sends it.
##   - A soldier's orders (REWIND_ORDERS) are kept as they are now -- whoever gave them does not give them twice: he steps
##     back and walks to them again. A fright or a look he was in then is put back, his orders saved under it as under
##     any hold; one he is in now and was not then is over, and he goes back to his orders.
func rewind(was: Dictionary, daze := 0.0) -> bool:
	if was.is_empty() or state != State.WANDER or is_frozen() or inside or bool(was.get("inside", false)):
		return false
	var to: Vector2 = was.get("pos", ground_pos)
	if grid != null and not grid.walkable(to):
		to = grid.nearest_walkable(to, 4)
		if to == Vector2.INF:
			return false
	queue_spot = Vector2.INF
	queue_since = -1.0
	passing_gate = null
	wait = 0.0
	_stumble = 0.0
	_startle_left = 0.0
	_flinch_left = 0.0
	_get_up_now()
	_unstick_left = 0.0
	_unstick_way = PackedVector2Array()
	step_margin = STEP_MARGIN
	_stuck_to = Vector2.INF
	_stuck_t = 0.0
	_velocity = Vector2.ZERO
	ground_pos = to
	_sync_position()
	var then := int(was.get("mind", mind))
	var then_lured := bool(was.get("lured", false))
	var own_then := then in [Mind.CALM, Mind.RECOVER, Mind.PANIC, Mind.FLEE] or (then == Mind.OBSERVE and not then_lured)
	if mind in REWIND_HELD or lured() or then in REWIND_HELD or (then == Mind.OBSERVE and then_lured):
		_walk_on()
	elif soldier:
		if mind in REWIND_ORDERS and (then == Mind.PANIC or then == Mind.OBSERVE):
			_hold_begin()
			_take_up(was)
		elif mind in REWIND_ORDERS or not own_then and not then in REWIND_ORDERS:
			_walk_on()
		elif then in REWIND_ORDERS:
			_soldier_back()  # a fright or a look now that he was not in then: back to his orders, as the hold saved them
		else:
			_take_up(was)
	elif own_then:
		_take_up(was)
	else:
		_walk_on()
	if daze > 0.0:
		wait = maxf(wait, daze)
		_idle = maxf(_idle, daze)
	return true


## rewind()'s kept mind: on to the goal it has now by a route from where it stands -- for a soldier away from the post he
## was given, to it -- or, with none, standing where it is put.
func _walk_on() -> void:
	var bound := _goal
	if bound == Vector2.INF and (mind == Mind.POST or mind == Mind.RALLY) and ground_pos.distance_to(anchor) > GOAL_REACH * 2.0:
		bound = anchor
	if bound != Vector2.INF:
		set_goal(bound)
	else:
		_path = PackedVector2Array()
		_leg = 0
		_target = ground_pos


## rewind()'s own mind taken up again from the record `was`.
func _take_up(was: Dictionary) -> void:
	var then := int(was.get("mind", mind)) as Mind
	var timer := float(was.get("timer", 0.0))
	_lured = false
	mind = then
	awareness = int(was.get("awareness", awareness)) as Awareness
	if then == Mind.PANIC or then == Mind.OBSERVE:
		_threat = was.get("threat", Vector2.INF)
		_threat_r = float(was.get("threat_r", 1.0))
	_panic_left = timer if then == Mind.PANIC else 0.0
	rerouting = 0.0
	if then == Mind.OBSERVE:
		_observe_left = timer
	if then == Mind.CALM or then == Mind.RECOVER:
		anchor = was.get("anchor", anchor)
		stay_left = timer
	walk_speed = _mind_speed()
	_goal = Vector2.INF
	_path = PackedVector2Array()
	_leg = 0
	_target = ground_pos
	var g: Vector2 = was.get("goal", Vector2.INF)
	if then == Mind.FLEE and g == Vector2.INF:
		_repath_in = 0.0  # its way out planned again at once
	elif then != Mind.OBSERVE and g != Vector2.INF:
		set_goal(g)


# --- Generic status and intent modifiers (Dominion, Disorder) ---------------------

## Whether a compulsion of at least `level` holds this person now.
func held_by_will(level: float) -> bool:
	return mind == Mind.COMPELLED and compel_will >= level


## A compulsion (Divine Congregation): walk, as if of its own mind, to `spot` and stay there `seconds`, held by
## `will` (WILL_FIRM keeps it through an evacuation; WILL_ABSOLUTE through a danger on top of it), with `mark` over
## the head (`glyph`). `run` makes it a run, `pose` (&"kneel") how it holds itself. A place in a gate's queue is given
## up, and a fight dropped. True when it took.
func compel(spot: Vector2, seconds: float, will: float, mark: Color, run := false, pose := &"",
		glyph: Array[int] = GLYPH_DIAMOND) -> bool:
	if resists_mind() or inside or state == State.DEAD:
		return false
	_hold_begin()
	fight_target = null
	_fight_left = 0.0
	_compel_run = run
	compel_pose = pose
	compel_glyph = glyph
	release_from_queue()
	passing_gate = null
	queue_spot = Vector2.INF
	queue_since = -1.0
	mind = Mind.COMPELLED
	_compel_left = seconds
	compel_will = will
	compel_mark = mark
	_panic_left = 0.0
	anchor = spot
	walk_speed = _mind_speed()
	set_goal(spot)
	return true


## The compulsion lifts: a soldier goes back to its post, anyone else looks about for a moment and then takes up
## its day again (the routine decides where; nothing of what it meant to do before is forced on it).
func release_compulsion() -> void:
	if mind != Mind.COMPELLED:
		return
	_compel_left = 0.0
	compel_will = 0.0
	_compel_run = false
	compel_pose = &""
	if soldier:
		_soldier_back()
	else:
		_recover(rng.randf_range(1.0, 2.5))


## Whether this person's mind is beyond the god's hand (v0.11.1): false for everyone. The one hook for the later "strong ones"
## -- a corps or a role that answers true is deaf to every hold the god lays: Mind Whisper, Discord, lures, a power's fright,
## calm, and every compulsion or fight a power sets (panic(), observe(), confuse(), lure(), reassure(), whisper() and
## compel() ask it; so do the powers' fight() entry points).
func resists_mind() -> bool:
	return parked


## Whether this person passes as the walking dead now (Corpse Guise, Death III: statuses[&"guise"] holds the seconds left, laid,
## counted down and taken off by CorpseGuiseFx). The one hook the watch reads: a guised person is never seen, seized, reported
## or witnessing (EscortDirector._seen_by(), MissionDirector.faithful_seeing(), Crowd.nearest_witness()), never chosen by a
## soldier on the watch to fight (_fightable()), spared by Death's undead (Visitors' spare_guise), and drawn greyed, shambling head down.
func guised() -> bool:
	return statuses.has(&"guise")


## A gate guard sees through him (GateCheck): the guise comes off and any hold of the god's ends as if it had worn off -- a whisper
## (end_whisper()), a confusion (_come_to()), a compulsion (release_compulsion()), a stare at a lure (it ends at his next think).
## True when anything ended.
func unmask() -> bool:
	var ended := statuses.erase(&"guise")
	match mind:
		Mind.WHISPERED:
			end_whisper()
			ended = true
		Mind.CONFUSED:
			_come_to()
			ended = true
		Mind.COMPELLED:
			release_compulsion()
			ended = true
		Mind.OBSERVE:
			if _lured:
				_observe_left = 0.0
				ended = true
	return ended


## Whether a withering is on him now (Withering, R36: statuses[&"wither"] holds the seconds left, laid, counted down and
## taken off by the crowd's Withering). Drawn grey (Withering.TINT), as the guised are.
func withered() -> bool:
	return statuses.has(&"wither")


## Whether he is alight now (Burning: statuses[&"burning"] holds the seconds left, laid, counted down and taken off by the
## crowd's Burning). Flames are drawn on him (_draw_flames()); drawing only.
func burning() -> bool:
	return statuses.has(&"burning")


## The grey his sprite is drawn in: the withering's, else the walking dead's (Corpse Guise), else none (white). 2, 1, 0 in
## the draw signatures.
func _grey() -> int:
	return 2 if withered() else (1 if guised() else 0)


## Whether the god's hand is on him now (v0.11.1): whispered, confused, compelled, or staring at a lure. A director that
## takes its soldiers back to their places at its looks leaves a held one be: the hold ends by itself and he is sent back
## (_soldier_back()).
func held_by_god() -> bool:
	return mind == Mind.WHISPERED or mind == Mind.CONFUSED or mind == Mind.COMPELLED \
		or (mind == Mind.OBSERVE and _lured)


## A soldier's hold begins: remember what he was doing (once; a hold that replaces a hold keeps the first). Minds that are
## themselves a hold or a pause (a fright, a look, a fight) are no state to go back to: his post then.
func _hold_begin() -> void:
	_flinch_end()
	if not soldier or _held_saved:
		return
	_held_saved = true
	match mind:
		Mind.WHISPERED, Mind.CONFUSED, Mind.OBSERVE, Mind.PANIC, Mind.COMPELLED, Mind.RECOVER, Mind.FIGHT, Mind.FLEE:
			_held_mind = Mind.POST
			_held_anchor = post if post != Vector2.INF else ground_pos
			_held_hurrying = false
		Mind.ASSIST:
			# A fire fighter's round is its manager's, and it goes on without him: he comes back to his post and the rescue
			# squad's or engineer team's next look puts him on a fire again.
			_held_mind = Mind.POST
			_held_anchor = post if post != Vector2.INF else ground_pos
			_held_hurrying = false
			assist_fire = null
			assist_full = false
			assist_at_water = false
			assist_stays = false
			assist_patch = null
			assist_beating = false
		_:
			_held_mind = mind
			_held_anchor = anchor
			_held_hurrying = hurrying


## His duty ended (Crowd.off_duty()) while the god held him: what the hold goes back to is his post, not the duty (v0.11.1), which
## nobody owns any more and would leave him standing on DUTY for good.
func forget_hold_duty() -> void:
	if _held_saved and (_held_mind == Mind.DUTY or _held_mind == Mind.ASSIST):
		_held_mind = Mind.POST
		_held_anchor = post if post != Vector2.INF else ground_pos
		_held_hurrying = false


## A soldier's hold lifts: back to what he was doing before it (_hold_begin()) -- a ring slot to the ring, a Knight or guard
## to the post his director gave him, a man on duty to it -- or, with nothing saved, to the post he was given at spawn.
## Never into a citizen's recovery or day, and never flight.
func _soldier_back() -> void:
	_lured = false
	var m := Mind.POST
	var at := post if post != Vector2.INF else ground_pos
	var hurry := false
	if _held_saved:
		m = _held_mind
		at = _held_anchor
		hurry = _held_hurrying
	_held_saved = false
	match m:
		Mind.RALLY:
			var face := stand_face
			send_to_post(at, true, hurry)
			stand_face = face
		Mind.DUTY:
			go_duty(at)
			if mind != Mind.DUTY:
				send_to_post(at, false, hurry)
		Mind.HOLD:
			hold_ground()
		_:
			send_to_post(at, false, hurry)


## Its head's height for a map tag (DummyEnemy.tag_head()): a soldier's helmet stands higher, a child lower.
func tag_head() -> float:
	if soldier:
		return TAG_HEAD_SOLDIER + _design_taller
	return (TAG_HEAD_CHILD if is_child() else TAG_HEAD) + _design_taller


## Indoors (a shelter, a house, a cell, the ferry) is never drawn, whatever its visibility says.
func tag_drawn() -> bool:
	return not inside and super()


## One of the town's children (Children).
func is_child() -> bool:
	return not soldier and profile != null and profile.role == CitizenProfile.Role.CHILD


## What it is, for the powers that tell people apart: a soldier, or its role's name (clergy, engineer, merchant... child).
func kind() -> StringName:
	if soldier:
		return &"soldier"
	if profile != null:
		return StringName(CitizenProfile.Role.keys()[profile.role].to_lower())
	return &"citizen"


## Told there is nothing to fear, for `seconds` (Collective Delusion): whatever fright, flight or watching it was in is
## dropped and it goes back to its day; nothing frightens it meanwhile; and if it was leaving the town, it leaves again
## when the calm wears off.
func reassure(seconds: float) -> void:
	if inside or state == State.DEAD or resists_mind():
		return
	var fled := mind == Mind.FLEE
	fearless_left = maxf(fearless_left, seconds)
	_reassured_fled = _reassured_fled or fled
	if mind in [Mind.PANIC, Mind.FLEE, Mind.OBSERVE, Mind.REGROUP, Mind.RECOVER]:
		release_from_queue()
		passing_gate = null
		_recover(rng.randf_range(0.5, 1.5))


## Whatever holds this person now holds it `k` times as long (Magnify): confusion, a compulsion, a fight, fearing
## nothing, a whisper's linger, a panic, a badge; a sickness runs its course `k` times as fast. Generic: it knows no
## power by name. True when there was anything to magnify.
func magnify(k: float) -> bool:
	if inside or state == State.DEAD or k <= 0.0:
		return false
	var any := false
	if sick_left > 0.0:
		sick_left /= k
		any = true
	if _confused_left > 0.0:
		_confused_left *= k
		any = true
	if mind == Mind.COMPELLED and _compel_left > 0.0:
		_compel_left *= k
		any = true
	if mind == Mind.FIGHT and _fight_left > 0.0:
		_fight_left *= k
		any = true
	if fearless_left > 0.0:
		fearless_left *= k
		any = true
	if _whisper_left > 0.0:
		_whisper_left *= k
		any = true
	if _panic_left > 0.0:
		_panic_left *= k
		any = true
	if badge_left > 0.0:
		badge_left *= k
	if _blind_left > 0.0:
		_blind_left *= k
	return any


## Fall asleep where it stands for `seconds` (Curfew): Mind.ASLEEP, down on the ground, thinking nothing. Whatever it
## was doing is dropped -- a queue, a fight, a flight -- and the day is picked up again on waking. Woken early by a
## loud blow nearby (Crowd._react()), by a hurt, or by anything that takes the mind (a compulsion). Anyone inside and
## the dead do not sleep. True when it took. `deep` (Veil: Slumber in the dark, Dreamless): no noise wakes it -- not a blow, not a
## danger (panic()) -- only a hurt; a light sleep laid on a deep one keeps it deep.
func sleep(seconds: float, deep := false) -> bool:
	if inside or state == State.DEAD or seconds <= 0.0:
		return false
	_deep_sleep = deep or (mind == Mind.ASLEEP and _deep_sleep)
	_hold_begin()
	release_from_queue()
	passing_gate = null
	fight_target = null
	_fight_left = 0.0
	_panic_left = 0.0
	_startle_left = 0.0
	_flinch_left = 0.0
	mind = Mind.ASLEEP
	_sleep_left = seconds
	_goal = Vector2.INF
	_path = PackedVector2Array()
	return true


## Wakes: a soldier goes back to his post, anyone else looks about and takes up its day.
func wake() -> void:
	if mind != Mind.ASLEEP:
		return
	_sleep_left = 0.0
	_deep_sleep = false
	if soldier:
		send_to_post(post if post != Vector2.INF else ground_pos)
	else:
		_recover(rng.randf_range(0.5, 1.5))


## Ends a fright, a lure or a sleep now, a deep one too (the Cube's Lantern bearer): a soldier goes back to his post, anyone else recovers at
## once. False when none held him. A whisper, a compulsion and a stun are not ended, nor a confusion: that is lifted by the private _come_to().
func come_to() -> bool:
	if state == State.DEAD or inside or not (mind == Mind.PANIC or mind == Mind.FLEE or mind == Mind.ASLEEP or lured()):
		return false
	_sleep_left = 0.0
	_deep_sleep = false
	_startle_left = 0.0
	_observe_left = 0.0
	_duty_lured = false
	_recover(0.0)
	return true


func is_asleep() -> bool:
	return mind == Mind.ASLEEP


## Asleep in a deep sleep (sleep(.., true)): noise does not wake it; a hurt still does.
func is_deep_asleep() -> bool:
	return mind == Mind.ASLEEP and _deep_sleep


## The watch's one question (Veil, Cloak of Night): is this person hidden from the watch -- passing as the walking dead (guised(),
## Corpse Guise) or cloaked (statuses[&"cloak"], laid and lifted by Cloak of Night). What the watch reads: the witness check, a
## soldier's choice of whom to fight, the Faithful's sight, the escort's watch and searchers, the inquisitors. Death's own readers (his
## undead sparing the guised, the grey draw) stay on guised(): the cloaked walk normally and the dead do not spare them.
func hidden_from_watch() -> bool:
	return statuses.has(&"guise") or statuses.has(&"cloak")


## Shadow Play (Veil): this person is their own shadow now (statuses[&"shadow"], laid and lifted by the effect). The shadow goes on with
## the task, but sees nothing and does nothing: it is no witness, reports nothing, never cries out, is not frightened, does not flee,
## takes no fight, seizes no one and rings no bell; and it is not afraid of the dark (a dread neither stops nor freezes it).
func is_shadow() -> bool:
	return statuses.has(&"shadow")


## Dread of the Dark (Veil): the dread is on this person (statuses[&"dread"], laid and lifted by the effect): frozen where he stands,
## silent -- he cannot walk, flee, shout, ring, fight or seize, and he is no witness. A sleeper sleeps (asleep beats frozen).
func is_dreaded() -> bool:
	return statuses.has(&"dread")


## The one read for what a person does for the town (Veil ruling C13): a shadow or a dreaded person sees, seizes, finds, reports and
## delivers nothing (is_shadow(), is_dreaded()). Behind the cheap empty test: nothing changes without a Veil status.
func veil_blind() -> bool:
	return not statuses.is_empty() and (statuses.has(&"shadow") or statuses.has(&"dread") or statuses.has(&"blind"))


## Blind (Veil, the twists): for `seconds` he sees, seizes, finds, reports and delivers nothing (veil_blind()) -- but he still walks, flees,
## fights and cries out. The longest wins; nothing for the dead. The status is erased when it runs out (tick()).
func blind_for(seconds: float) -> void:
	if state == State.DEAD or seconds <= 0.0:
		return
	_blind_left = maxf(_blind_left, seconds)
	statuses[&"blind"] = true


func is_blind() -> bool:
	return statuses.has(&"blind")


## Cloak of Night's turned watch (Veil, VL10): drops a pursuit and takes up no new fight target for `seconds`, and is blind for the same
## time. A soldier is back at his post; anyone else calm, with no goal. False for the dead and the indoors.
func turn_away(seconds: float) -> bool:
	if inside or state == State.DEAD or seconds <= 0.0:
		return false
	_turn_left = maxf(_turn_left, seconds)
	blind_for(seconds)
	if mind == Mind.ASLEEP:
		return true  # a sleeper is not woken: he is blind, and turned
	release_from_queue()
	passing_gate = null
	fight_target = null
	_fight_left = 0.0
	_ordered = false
	if soldier:
		send_to_post(post if post != Vector2.INF else ground_pos)
	elif mind != Mind.FLEE and mind != Mind.PANIC and mind != Mind.SHELTER:
		mind = Mind.CALM
		_goal = Vector2.INF
		_path = PackedVector2Array()
	return true


## tick(): the blind and the turned run down; the status goes at 0.
func _run_blind(delta: float) -> void:
	if _turn_left > 0.0:
		_turn_left = maxf(_turn_left - delta, 0.0)
	if _blind_left > 0.0:
		_blind_left -= delta
		if _blind_left <= 0.0:
			_blind_left = 0.0
			statuses.erase(&"blind")


## Blight on a person (Veil): ill without a sound, he walks home -- his house's point (profile.home), a soldier to the barracks yard,
## one with neither to the nearest house -- and is taken indoors there for the rest of the mission, as a NIGHT mission keeps its
## citizens (NightRules.apply(): inside, night_indoors, hidden, out of the field). Not a death: he is alive and counted among the living.
## Whatever he was doing is dropped first: a queue, a fight, a fright, a fire, a duty (can_take_duty() is false from now on, so no duty
## takes him again; a carter's load is the Harvest's to drop, HarvestDirector._dropped_look()). Nothing frightens him on the way.
## Nothing for the dead, the indoors or one already sent.
func send_home_sick() -> void:
	if home_sick or inside or state == State.DEAD:
		return
	home_sick = true
	_sick_home = _home_point()
	release_from_queue()
	passing_gate = null
	fight_target = null
	_fight_left = 0.0
	_ordered = false
	_panic_left = 0.0
	_startle_left = 0.0
	_stumble = 0.0
	wait = 0.0
	_held_saved = false
	_lured = false
	_duty_lured = false
	hurrying = false
	engineer_duty = false
	assist_fire = null
	assist_patch = null
	assist_beating = false
	assist_full = false
	assist_at_water = false
	assist_stays = false
	shelter = null
	if mind == Mind.ASLEEP:
		_sleep_left = 0.0
		_deep_sleep = false
	mind = Mind.POST if soldier else Mind.CALM
	anchor = _sick_home if _sick_home != Vector2.INF else ground_pos
	walk_speed = _mind_speed()
	_goal = Vector2.INF
	_path = PackedVector2Array()
	_leg = 0
	_repath_in = 0.0
	_walk_home_sick()


## Where the sick walk to (send_home_sick()): the home point, snapped to walkable ground; a soldier's barracks yard; else the nearest
## house's door; else where he stands.
func _home_point() -> Vector2:
	var home := Vector2.INF
	if soldier:
		home = City.current().landmark(&"barracks_yard").get_center()
	elif profile != null and profile.home != Vector2.INF:
		home = profile.home
	elif env != null:
		var best := INF
		for s in env.structures():
			if is_instance_valid(s) and not s.destroyed and s.role == &"house":
				var d := s.distance_to(ground_pos)
				if d < best:
					best = d
					home = s.center()
	if home != Vector2.INF and grid != null:
		var w := grid.nearest_walkable(home, 8)
		home = w if w != Vector2.INF else home
	return home if home != Vector2.INF else ground_pos


## One look of the sick walk (_think()): there, he is taken indoors; else he walks on, whatever took his mind on the way.
func _walk_home_sick() -> void:
	mind = Mind.POST if soldier else Mind.CALM
	hurrying = false
	walk_speed = _mind_speed()
	if ground_pos.distance_to(_sick_home) <= SICK_HOME_REACH:
		_goal = Vector2.INF
		_path = PackedVector2Array()
		inside = true
		night_indoors = true
		visible = false
		if field != null:
			field.remove(self)
		return
	if (_goal != Vector2.INF and _goal.distance_to(_sick_home) > 0.01) or (_goal == Vector2.INF and _repath_in <= 0.0):
		# Sent somewhere else (a post, a routine): home again at once. Lost his way (the path ran out): once a REPATH.
		set_goal(_sick_home)
		if _path.is_empty():
			_target = _sick_home  # no way there on the grid (a step away): walk straight
			_idle = 0.0
	elif _path.is_empty() and ground_pos.distance_to(_target) < 0.05:
		_target = _sick_home
		_idle = 0.0


## Kept at home by a Curfew (Civilization Traits §5.2; CurfewTrait): taken indoors at `home`, his house's point, as NightRules.apply() keeps
## its people -- inside, night_indoors, hidden, out of the field, so every sweep and the routine pass him over, nothing that hits out of doors
## finds him and he witnesses nothing -- and marked `curfewed`, so the trait can let him out again (end_curfew()). Nothing for the dead or
## one already indoors.
func curfew(home: Vector2) -> void:
	if inside or state == State.DEAD:
		return
	curfewed = true
	inside = true
	night_indoors = true
	visible = false
	ground_pos = home
	anchor = home
	_target = home
	_goal = Vector2.INF
	_path = PackedVector2Array()
	_leg = 0
	if field != null:
		field.remove(self)


## A curfewed person comes out of his door, where he went in (CurfewTrait: his house on fire, the evacuation's call, or its fall): an
## ordinary citizen in the street again, seen and reachable like anyone. Nothing for one not curfewed.
func end_curfew() -> void:
	if not curfewed:
		return
	curfewed = false
	inside = false
	night_indoors = false
	visible = true
	if field != null:
		field.add(self)


## Blight on a mission's quarry (Veil): ill for `seconds` -- half pace (ILL_PACE, under its own pace hold), nothing dropped, nothing
## else changed -- then well again. A second illness gives the longer of the two.
func make_ill(seconds: float) -> void:
	if state == State.DEAD or seconds <= 0.0:
		return
	_ill_left = maxf(_ill_left, seconds)
	hold_pace(ILL_HOLD, ILL_PACE)


## Seconds of the quarry illness left (0 when well).
func ill_left() -> float:
	return _ill_left


## Seconds of sleep left (0 when awake).
func sleep_left() -> float:
	return _sleep_left if mind == Mind.ASLEEP else 0.0


## Hypnotized for `seconds` (Clear Mind): it senses nothing special -- no danger frightens it, nothing makes it look,
## no evacuation calls it (fearless_left) -- and goes on with what it was doing. A fright it was in is dropped for its
## day (a soldier's, his post); unlike reassure() it does not go when the trance ends: it never knew. True when it took.
func entrance(seconds: float) -> bool:
	if inside or state == State.DEAD or resists_mind():
		return false
	fearless_left = maxf(fearless_left, seconds)
	_reassured_fled = false
	if mind in [Mind.PANIC, Mind.FLEE, Mind.OBSERVE, Mind.REGROUP, Mind.RECOVER]:
		release_from_queue()
		passing_gate = null
		_recover(rng.randf_range(0.5, 1.5))
	return true


## A badge over the head for `seconds`: `glyph` in `color` (a side's mark, the silenced, the condemned).
func set_badge(glyph: Array[int], color: Color, seconds: float) -> void:
	badge_glyph = glyph
	badge_color = color
	badge_left = seconds


func clear_badge() -> void:
	badge_left = 0.0


## A moment's hesitation: stand, and turn to look the other way.
func hesitate(seconds: float) -> void:
	if state == State.DEAD:
		return
	_idle = maxf(_idle, seconds)
	_facing = -_facing


## Rooted to the spot for `seconds`, whatever it was doing (the gate queue's hold, used by a stun).
func stun(seconds: float) -> void:
	if state == State.DEAD or parked:
		return
	wait = maxf(wait, seconds)


## Go for someone (Mind.FIGHT) for `seconds`, striking `blow` of their health each swing: `target` or, when null,
## whoever `rule` allows (FightRule) within `sight`. Ends on its own (stop_fighting()).
func fight(target: Person, seconds: float, blow: float, rule := FightRule.ANYONE, sight := FIGHT_SIGHT, kind := &"") -> void:
	if inside or state == State.DEAD:
		return
	if home_sick or (not statuses.is_empty() and (is_shadow() or is_dreaded())):
		return  # (Veil) the sick, a shadow and the dreaded fight nobody
	release_from_queue()
	passing_gate = null
	_held_saved = false  # a fight takes him over: nothing of an earlier hold is left to go back to
	_flinch_end()
	_ordered = false
	mind = Mind.FIGHT
	fight_target = target
	_fight_left = seconds
	_fight_blow = blow
	_fight_rule = rule
	_fight_sight = sight
	fight_kind = kind
	_swing_in = swing_rest() if swing_carries else 0.0
	_retarget_in = 0.0
	_panic_left = 0.0
	_goal = Vector2.INF
	_path = PackedVector2Array()
	_leg = 0
	walk_speed = _mind_speed()


## Clutch its head and scream for `seconds`, rooted to the spot (the madness breaking). Death, freezing and a knock-back
## cut it short.
func scream(seconds: float) -> void:
	if state == State.DEAD or parked or is_frozen() or seconds <= 0.0:
		return
	_scream_left = seconds
	_scream_total = seconds
	_idle = maxf(_idle, seconds)


## A knock-back cuts a scream short, and throws a person who is down: it is not lying there any more.
func knock(v: Vector2) -> void:
	if parked:
		return
	super(v)
	if state == State.KNOCKBACK:
		_scream_left = 0.0
		_get_up_now()


## A pull (gravity, a tornado) throws a person who is down too, and cuts a scream short.
func pull_step(center: Vector2, strength: float, swirl: float, delta: float) -> void:
	if parked:
		return
	var from := ground_pos
	super(center, strength, swirl, delta)
	# A maze's walls stop a pull (Crowd.send_rule; unset in every town): he is held against them.
	if _walled() and not grid.clear_line(from, ground_pos):
		ground_pos = from
	if state == State.PULLED:
		_scream_left = 0.0
		_get_up_now()


## A pull's end: in a maze he stands on ground that can be walked.
func release() -> void:
	var pulled := state == State.PULLED
	super()
	if pulled and _walled() and not grid.walkable(ground_pos):
		var near := grid.nearest_walkable(ground_pos)
		if near != Vector2.INF:
			ground_pos = near


## Whether the ground he is on has walls no pull may take him through (a maze night).
func _walled() -> bool:
	return crowd != null and crowd.send_rule.is_valid() and grid != null


## Frozen mid-scream, it screams no more.
func freeze(seconds: float, on_thaw := Callable()) -> void:
	if parked:
		return
	super(seconds, on_thaw)
	if is_frozen():
		_scream_left = 0.0


## Up now, whatever is left of the lie or the get-up (Deathless's fall ends at its own clock).
func stand_up() -> void:
	_get_up_now()


## Moved by something else while down: the down and get-up timers are cleared and it behaves as normal.
func _get_up_now() -> void:
	_down_pending = false
	_down_lie = DOWN_SECONDS
	_down_left = 0.0
	_getup_left = 0.0


func is_screaming() -> bool:
	return _scream_left > 0.0 and state == State.WANDER and not is_frozen()


## Knocked down by a blow: after the knock-back slide it lies still for DOWN_SECONDS, then gets up for GETUP_SECONDS.
## Its mind is its own business (hurt() frightens it as the blow lands), and its flight waits until it is up.
## `lie` is how long it lies (DOWN_SECONDS by default). `force` (Deathless): lies now even when frozen or already down.
func knock_down(lie := DOWN_SECONDS, force := false) -> void:
	if state == State.DEAD or parked:
		return
	if force:
		_down_pending = false
		_down_lie = DOWN_SECONDS
		_down_left = lie
		_down_total = lie
		_getup_left = 0.0
		_scream_left = 0.0
		_startle_left = 0.0
		_idle = maxf(_idle, 0.2)
		return
	if is_frozen() or is_down():
		return
	_down_lie = lie
	_down_pending = true
	_scream_left = 0.0
	_startle_left = 0.0  # a fright freeze waiting to start would freeze it again once it is up


## Lying or getting up after a knock-down: it cannot be picked as a target (but a fight set on it still goes on).
func is_down() -> bool:
	return state != State.DEAD and (_down_pending or _down_left > 0.0 or _getup_left > 0.0)


## The fight is over: a soldier back to its post, a citizen to come round where it stands.
func stop_fighting() -> void:
	if mind != Mind.FIGHT:
		return
	fight_target = null
	_fight_left = 0.0
	if _ordered:
		_ordered = false
		_wake()  # a whisper's order is over: he comes to as the whisper wears off, and shakes it off
		return
	if soldier:
		send_to_post(post if post != Vector2.INF else ground_pos)
	else:
		_recover(rng.randf_range(2.0, 4.0))


## Whether `p` is someone a fighter may go for. A Variant: a target freed mid-fight (a body taken away) is no one, and a typed
## Person argument would throw on it before it could be asked.
func _fightable(v: Variant) -> bool:
	if v == null or not is_instance_valid(v):
		return false
	var p := v as Person
	if p == null or p == self or not p.is_alive() or p.inside or not p.visible:
		return false
	if p.madness_proof and fight_kind == &"madness":
		return false  # a madman passes over the madness-proof (a director's flag: the Usurper's council, Ruling V7.24) for the next person
	if p.is_down() and _fight_rule != FightRule.TARGET_ONLY:
		return false  # nobody is beaten on the ground; a mob set on one person (a verdict) still finishes it
	if p.law != null and LawMark.spares(self, p, _fight_rule):
		return false  # the law hides him (a NOBODY, or an OFFICER from a guard)
	if _turn_left > 0.0 and (_fight_rule == FightRule.HOSTILES or _fight_rule == FightRule.OWN_KIND):
		return false  # turned away (turn_away()): he takes up no new target for now
	if soldier and (_fight_rule == FightRule.HOSTILES or _fight_rule == FightRule.OWN_KIND) and p.hidden_from_watch():
		return false  # Corpse Guise or Cloak of Night: the watch's own choice looks straight past them (a frenzy or a power's order does not)
	match _fight_rule:
		FightRule.HOSTILES:
			# A fighting citizen, or a fighter set on another side (a soldier turned).
			return p.mind == Mind.FIGHT and (not p.soldier or p.side != side)
		FightRule.OWN_KIND:
			return p.soldier == soldier
		FightRule.OF_KIND:
			return p.kind() == fight_kind
		FightRule.TARGET_ONLY:
			return p == fight_target
		FightRule.OTHER_SIDE:
			return p.side != 0 and p.side != side
	return true


## One frame of fighting: look again for someone every FIGHT_RETARGET, go to them, strike within FIGHT_REACH every
## FIGHT_SWING.
func _fight_step(delta: float) -> void:
	if not statuses.is_empty() and (is_shadow() or is_dreaded()):
		stop_fighting()  # (Veil) a fight he was in ends when he becomes a shadow or the dread falls on him
		return
	_retarget_in -= delta
	_swing_in -= delta
	if not is_instance_valid(fight_target):
		fight_target = null  # freed mid-fight (a body taken away): nothing below reads it
	var foe := fight_target
	var fit: bool
	if _fight_rule == FightRule.TARGET_ONLY and foe != null and foe.law == null and fight_kind != &"madness":  # (a soldier of the war's lines, a hundred and more of them at a time: what _fightable() asks of such a one)
		fit = foe.state != State.DEAD and not foe.inside and foe != self and foe.visible
	else:
		fit = _fightable(foe)
	if not fit:
		if _fight_rule == FightRule.TARGET_ONLY:
			stop_fighting()  # the one it was set on is gone: nothing more to do
			return
		fight_target = null
	var tethered := not leash.is_empty() and not _ordered  # (CW3-4: a fight in the god's hand, a whisper's order, is never on a leash; held_by_god() minds are not fighting)
	if tethered and fight_target != null and (fight_target.ground_pos).distance_to(leash.at) > float(leash.r) + fight_reach + LEASH_SLACK:
		stop_fighting()  # his foe has drawn off beyond the leash: back to his slot, he never chases
		return
	if fight_target == null or _retarget_in <= 0.0:
		_retarget_in = FIGHT_RETARGET
		# A frenzy turns on whoever is nearest now; the rest keep the one they have until it is gone. Under Decree's
		# Disorder (LawZone) every look goes wrong: he swaps the one he has for the farthest in his sight.
		var wrong := crowd != null and crowd.in_law(self, LawZone.DISORDER)
		# Under Decree's NO SIGHT (LawZone) he sees no farther than its cap, into it or out of it (Crowd.sight()).
		var lawful := crowd != null and not crowd.laws.is_empty()
		if field != null and (fight_target == null or _fight_rule == FightRule.ANYONE or wrong):
			var best: Person = fight_target
			var best_d := best.ground_pos.distance_to(ground_pos) if best != null else (-INF if wrong else INF)
			# (The ranks of a war host are no fighters yet: his look wakes none of them but the one a frenzy would take, below, and a law that sends his eye to the farthest.)
			for e in field.in_radius(ground_pos, _fight_sight) if wrong else field.fighters_in_radius(ground_pos, _fight_sight):
				var q := e as Person
				if not _fightable(q):
					continue
				var d := q.ground_pos.distance_to(ground_pos)
				if lawful and d > crowd.sight(self, q.ground_pos, _fight_sight):
					continue
				if d > best_d if wrong else d < best_d:
					best = q
					best_d = d
			if not wrong and _fight_rule != FightRule.TARGET_ONLY and not field.rank_hosts.is_empty():
				var woken := field.wake_nearer(ground_pos, minf(best_d, _fight_sight)) as Person
				if _fightable(woken):
					best = woken
			fight_target = best
		if fight_target != null:
			# A new path only when they have moved: a street of fighters must not all ask for one every look.
			var go := fight_target.ground_pos
			if tethered:
				var off: Vector2 = go - Vector2(leash.at)
				if off.length() > float(leash.r):
					go = Vector2(leash.at) + off.normalized() * float(leash.r)  # (the edge of the leash, toward him: close enough to strike a foe within `r + reach`)
			if _goal == Vector2.INF or _goal.distance_to(go) > 0.75:
				set_goal(go)
		elif _goal == Vector2.INF:
			_drift()
	if fight_target == null:
		return
	if ground_pos.distance_to(fight_target.ground_pos) <= fight_reach:
		_goal = Vector2.INF
		if not _path.is_empty():
			_path = PackedVector2Array()
		_leg = 0
		_target = ground_pos
		_facing = 1 if fight_target.ground_pos.x - fight_target.ground_pos.y > ground_pos.x - ground_pos.y else -1
		# Under Decree's NO ARMS (LawZone) no guard strikes, in it or into it (Crowd.disarmed()): he stands over him.
		if war_fight and _swing_in > 0.0 and shoots():
			take_aim(fight_target.walks_to(_swing_in), _swing_in, fight_target.deck_h)
		if _swing_in <= 0.0 and not (crowd != null and LawMark.is_guard(self) and crowd.disarmed(self, fight_target)):
			_swing_in = fight_swing
			_strikes_now()
			if shoots():
				_shot_falls(fight_target.ground_pos, fight_target.deck_h)
			fight_target.hurt(_fight_blow * blow_scale, self)


## Struck for `amount` of health by `by`: a flash and a shove, and death (damage kind frenzy) at none left. A struck
## soldier turns on its attacker; a struck citizen runs from it.
func hurt(amount: float, by: Person) -> void:
	if state == State.DEAD or parked:
		return
	if field != null:
		field.enemy_struck.emit(self, by)
	if by != null and is_instance_valid(by):
		struck_by = weakref(by)
		struck_at = crowd.clock() if crowd != null else 0.0
	if mind == Mind.ASLEEP:
		wake()
	health -= amount
	if statuses.has(&"frail"):
		health = 0.0  # the frail fall to any blow (Death Mark)
	if war_fight:
		reel(by)
	else:
		flash(0.08)
	var lying := is_down()  # already on the ground: struck again, it neither slides nor rises sooner
	if by != null and is_instance_valid(by) and not lying and not braced:
		var away := ground_pos - by.ground_pos
		knock((away.normalized() if away.length() > 0.01 else Vector2.RIGHT) * 1.2)
	if health <= 0.0:
		if field != null:
			if by != null and is_instance_valid(by):
				blade_kills[get_instance_id()] = true
			blow_side = int(by.side) if by != null and is_instance_valid(by) else 0
			field.kill(self, &"frenzy", by.ground_pos if by != null and is_instance_valid(by) else Vector2.INF)
			blow_side = 0
		return
	if by == null or not is_instance_valid(by) or mind == Mind.FIGHT or lying:
		return
	if soldier:
		if leash.is_empty() and not rides_on:  # (CW3-4: a leashed War Field figure fights only where his squad sends him, so a rear rank struck from afar never turns on its own)
			fight(by, 20.0, SOLDIER_BLOW, FightRule.HOSTILES)
	else:
		# A bystander is frightened as before, and knocked flat: it lies there, and runs when it is up.
		panic(by.ground_pos, 0.5, &"frenzy")
		knock_down()
## Bitten for `amount` of health by an animal at `from` (AnimalPack: a maddened dog or cat): a flash and a shove away
## from it, and death (damage kind frenzy, as a frenzy's blow) at none left. A citizen is frightened and knocked flat;
## a soldier stands (he cuts the animal down, AnimalPack).
func hurt_from(amount: float, from: Vector2) -> void:
	if state == State.DEAD or parked:
		return
	if mind == Mind.ASLEEP:
		wake()
	health -= amount
	if statuses.has(&"frail"):
		health = 0.0
	flash(0.08)
	var lying := is_down()
	if not lying:
		var away := ground_pos - from
		knock((away.normalized() if away.length() > 0.01 else Vector2.RIGHT) * 0.8)
	if health <= 0.0:
		if field != null:
			field.kill(self, &"frenzy", from)
		return
	if soldier or mind == Mind.FIGHT or lying:
		return
	panic(from, 0.5, &"frenzy")
	knock_down()


## Mind Whisper (v0.08): drop whatever it was doing -- its day, a duty, an errand, even flight -- walk to `to` and
## linger there `linger` seconds under a gold glyph, then pick up again: flight if it was fleeing, else back to its day,
## where a duty's manager takes it back. Anyone inside and the dead do not hear it (a soldier does, v0.11.1: he goes back to what he was doing), nor (v0.08.1) anyone still
## shaking the last one off; true when it did. One still under a whisper hears a new one -- the shake-off starts when
## it wears off -- and keeps the flight it owes.
func whisper(to: Vector2, linger: float) -> bool:
	if resists_mind() or inside or state == State.DEAD or shaken():
		return false
	_held_string = false
	_hold_begin()
	if mind != Mind.WHISPERED:
		_whisper_fled = mind == Mind.FLEE or (mind == Mind.CONFUSED and _was_fleeing)
	release_from_queue()
	passing_gate = null
	mind = Mind.WHISPERED
	_whisper_left = linger
	_confused_left = 0.0
	_panic_left = 0.0
	# Up from a stumble too: a whispered person never runs, so never stumbles, and the pose signatures count on it.
	_stumble = 0.0
	if crowd != null:
		to = crowd.send_point(self, to)  # a maze's walls (Crowd.send_rule); unset: `to` as it was
	anchor = to
	walk_speed = _mind_speed()
	set_goal(to)
	return true


## Mind Whisper's attack order (the order wheel): whispered where he stands -- so the flight he owes is kept and the whisper's shake-off
## applies -- then set on `foe` alone for `seconds`, striking `blow` of their health a swing. When the fight ends (time, or the foe gone)
## he comes to as after a whisper (_wake()). True when the whisper took. (A soldier's hold saved by the whisper is cleared by fight(), as in
## Voice of God's judge: afterwards he goes to his post, not back to where he held.)
func whisper_fight(foe: Person, seconds: float, blow: float) -> bool:
	if not whisper(ground_pos, seconds):
		return false
	fight(foe, seconds, blow, FightRule.TARGET_ONLY)
	_ordered = true
	return true


## Whether a whisper's order is on him now (whispered, or the ordered fight it sets): the War Field's side marks read it (CW31).
func whisper_held() -> bool:
	return mind == Mind.WHISPERED or (mind == Mind.FIGHT and _ordered)


## Held String (Mind Whisper level 5): the whisper just laid on this person leaves no shake-off when it wears off, so they can be whispered
## again at once. Call it after whisper() / whisper_fight() took; a later whisper laid without it clears the flag.
func hold_string() -> void:
	_held_string = true


## The whisper (or the whispered fight) on this person ends now, as if it had worn off (_wake(), stop_fighting()): what lays a whisper
## for a fixed time of its own lets them go with it (Raise the Dead's spirit leaving its host). Nothing for anyone not whispered.
func end_whisper() -> void:
	if mind == Mind.WHISPERED:
		_wake()
	elif mind == Mind.FIGHT and _ordered:
		stop_fighting()


## Procession (Will-o'-Wisp level 5): the light a lured person stares at has moved; their goal and the spot they watch move to `spot`.
## Only for someone alive and still staring at a light (mind OBSERVE, lured): true when it took. Its stare (_observe_left) runs on.
func relure(spot: Vector2) -> bool:
	if state == State.DEAD or mind != Mind.OBSERVE or not _lured:
		return false
	_threat = spot
	redirect(spot)
	return true


## A new goal for someone already walking (Procession's light moves on): set_goal(), without the step back to the middle of the cell it stands in
## that a fresh path begins with -- re-sent every half second, that step would hold a walker in place.
func redirect(spot: Vector2) -> void:
	if mind == Mind.ASLEEP:
		return  # a sleeper goes nowhere (set_goal's own rule)
	set_goal(spot)
	if _leg >= 1 and _leg < _path.size():
		var first := _path[_leg - 1]
		if (first - ground_pos).dot(_path[_leg] - first) < 0.0:
			_pick_target()


## Staring at a light it was lured to (a Will-o'-Wisp's, a body's) (v0.11.1: The Bell-Ringers' relay passes such a man over -- he looks at the light, not at the road).
func lured() -> bool:
	return mind == Mind.OBSERVE and _lured


## Seconds of confusion left while confused, else 0 (v0.11.1: The Informer reads a Discord that has just taken a contact).
func confused_left() -> float:
	return _confused_left if mind == Mind.CONFUSED else 0.0


## Seconds of lingering left while whispered, else 0.
func whispered_left() -> float:
	return _whisper_left if mind == Mind.WHISPERED else 0.0


## Mind Whisper (v0.08.1): a whisper let it go less than SHAKE_OFF seconds ago, and another would not take.
func shaken() -> bool:
	return _shaken_left > 0.0


## The town is evacuating while it is whispered: it flees once the whisper wears off.
func whisper_resume_flee() -> void:
	_whisper_fled = true


## The whisper wears off: flight again if it fled before (or the town evacuated meanwhile), else back to its day. It
## shakes the whisper off for SHAKE_OFF seconds (v0.08.1).
func _wake() -> void:
	_whisper_left = 0.0
	_shaken_left = 0.0 if _held_string else SHAKE_OFF
	_held_string = false
	if _whisper_fled and not soldier:
		_whisper_fled = false
		mind = Mind.CALM
		flee()
	else:
		_recover(rng.randf_range(1.0, 2.0))


## Run to a walkable point LOCAL_FLEE beyond the threat's edge, straight away from it (or a dash when none is
## found).
func _flee_local() -> void:
	var to := _threat  # under Decree's Disorder (LawZone) the worst way there is: into the danger's heart, no roll in it
	if crowd == null or not crowd.in_law(self, LawZone.DISORDER):
		var away := ground_pos - _threat
		var dir := away.normalized() if away.length() > 0.01 else Vector2.RIGHT.rotated(rng.randf() * TAU)
		dir = dir.rotated(rng.randf_range(-DASH_VEER, DASH_VEER) * 0.5)
		to = _threat + dir * (_threat_r + LOCAL_FLEE + rng.randf_range(0.0, LOCAL_FLEE_JITTER))
	if crowd != null:
		to = crowd.flee_point(self, to)  # a maze's walls make "away" a path (Crowd.flee_rule); unset: `to` as it was
	if grid != null:
		var free := grid.nearest_walkable(to, 8)
		to = free if free != Vector2.INF else ground_pos
	if to.distance_to(ground_pos) <= GOAL_REACH:
		_dash()
		return
	set_goal(to)


## A frightened child's grown-up (Children): the nearest of its kin within Children.FOLLOW_REACH who is out of doors,
## alive and calm or frightened (not fleeing the town, nor held by a power); null for none.
func _pick_guardian() -> Person:
	var best: Person = null
	var best_d := Children.FOLLOW_REACH
	for q: Variant in kin:
		if not _kin_ok(q):
			continue
		var d: float = q.ground_pos.distance_to(ground_pos)
		if d <= best_d:
			best = q
			best_d = d
	return best


## Untyped: the grown-up may be freed, and a typed argument would stop the caller half way.
func _kin_ok(q: Variant) -> bool:
	return is_instance_valid(q) and q.is_alive() and not q.inside and q.visible and q.mind in [Mind.CALM, Mind.PANIC,
		Mind.RECOVER, Mind.OBSERVE, Mind.REGROUP]


## Whether it ran to a grown-up of its family (a child with one near: _pick_guardian()).
func _run_to_kin() -> bool:
	_guardian = _pick_guardian() if is_child() else null
	if _guardian == null:
		return false
	_follow_in = 0.0
	_keep_close()
	return true


## Beside its grown-up, Children.FOLLOW_GAP from them on its own side: walk there when they have moved off, else stand.
## Its grown-up gone (dead, inside, fleeing the town): it runs from the danger on its own.
func _keep_close(delta := 0.0) -> void:
	_follow_in -= delta
	if not _kin_ok(_guardian):
		_guardian = null
		_flee_local()
		return
	var at := _guardian.ground_pos
	var d := ground_pos.distance_to(at)
	if d <= Children.FOLLOW_GAP + 0.3:
		if _goal == Vector2.INF:
			_target = ground_pos
		return
	if _goal != Vector2.INF and (_goal.distance_to(at) <= Children.FOLLOW_GAP + 0.5 or _follow_in > 0.0):
		return  # on its way to them still, or planned a moment ago: no path-finding every think
	_follow_in = 0.4
	var away := ground_pos - at
	var spot := at + (away.normalized() if away.length() > 0.01 else Vector2.RIGHT) * Children.FOLLOW_GAP
	if grid != null:
		var free := grid.nearest_walkable(spot, 3)
		spot = free if free != Vector2.INF else at
	set_goal(spot)


## The flight is over: still inside the danger, run on; clear of it, wait where it is and then go back to its day. A
## child keeping close to its grown-up (_keep_close()) stays by them while its fright lasts.
func _settle() -> void:
	if _guardian != null and _panic_left > 0.0 and _kin_ok(_guardian):
		_target = ground_pos
		return
	if ground_pos.distance_to(_threat) < _threat_r + THREAT_MARGIN and _panic_left > 0.0:
		_flee_local()
		return
	_recover(rng.randf_range(RECOVER_WAIT.x, RECOVER_WAIT.y))


## Wait `wait` seconds where it stands, then its routine picks up again (RoutineManager), steering clear of the
## ground the danger left.
func _recover(wait: float) -> void:
	_lured = false
	_guardian = null
	if soldier:
		_soldier_back()  # a soldier's day is his post: no wait, no routine
		return
	mind = Mind.RECOVER
	_panic_left = 0.0
	anchor = ground_pos
	stay_left = wait
	_goal = Vector2.INF
	_path = PackedVector2Array()
	_leg = 0
	walk_speed = _mind_speed()
	_drift()


## Where it is walking to (Vector2.INF when nowhere).
func goal() -> Vector2:
	return _goal


## A better way out: head for `exit` instead (EvacuationManager, at its clock `now`).
func reroute(exit: Vector2, now: float) -> void:
	route_since = now
	rerouting = 1.0
	set_goal(exit)


## What it is trying to do (Intent), read from its mind.
func intent() -> Intent:
	if mind == Mind.FLEE and rerouting > 0.0:
		return Intent.REROUTE
	match mind:
		Mind.OBSERVE:
			return Intent.OBSERVE
		Mind.PANIC:
			return Intent.LOCAL_FLEE
		Mind.FLEE:
			return Intent.EVACUATE
		Mind.RECOVER:
			return Intent.RECOVER
		Mind.REGROUP:
			return Intent.REGROUP
		Mind.ASSIST:
			return Intent.ASSIST
		Mind.SHELTER:
			return Intent.SHELTER
		Mind.CONFUSED:
			return Intent.CONFUSED
		Mind.COMPELLED:
			return Intent.GATHER
		Mind.FIGHT:
			return Intent.FRENZY
		Mind.WHISPERED:
			return Intent.WHISPERED
	return Intent.ROUTINE


## Run to the door of `s` to take cover inside.
func seek_shelter(s: Structure, door: Vector2) -> void:
	mind = Mind.SHELTER
	shelter = s
	shelter_door = door
	walk_speed = PANIC_SPEED * pace
	set_goal(door)


## Out of cover (or giving up on it): to the gates if the town is evacuating, else back to its day. An engineer on its
## team goes back to it either way (v0.09.1).
func leave_shelter(evacuate: bool) -> void:
	shelter = null
	if evacuate and not engineer_duty:
		mind = Mind.CALM
		flee()
	else:
		_recover(rng.randf_range(2.0, 4.0))


## Turn out to fight the fire on `s` (FireManager sends it for water). A soldier only when sent by its rescue squad
## or its engineer team (force); `stays` keeps it on through the evacuation (an engineer, v0.08.2).
func assist(s: Structure, force := false, stays := false) -> void:
	if night_indoors or (soldier and not force) or state == State.DEAD or mind == Mind.FLEE or mind == Mind.FIGHT \
			or held_by_will(WILL_FIRM):
		return
	_held_saved = false
	mind = Mind.ASSIST
	assist_fire = s
	assist_stays = stays
	assist_at_water = false
	assist_full = false
	assist_wait = 0.0
	assist_patch = null
	assist_beating = false
	walk_speed = _mind_speed()


## Turn out to beat out the patch of burning ground `patch` (FireManager sends it to the ring): a citizen's work, under the
## same refusals as assist(). It carries no water, and a threat does not frighten it while it works.
func beat(patch: GroundFire) -> void:
	if soldier or state == State.DEAD or mind == Mind.FLEE or mind == Mind.FIGHT or held_by_will(WILL_FIRM):
		return
	_held_saved = false
	mind = Mind.ASSIST
	assist_patch = patch
	assist_fire = null
	assist_beating = false
	assist_stays = false
	_beat_in = 0.0
	assist_respot_in = 0.0
	walk_speed = _mind_speed()


## Swing at the ground point `g`: face it, as the fight does, and show the blow.
func swing_at(g: Vector2) -> void:
	_facing = 1 if g.x - g.y > ground_pos.x - ground_pos.y else -1
	_swing_left = SWING_SHOW


## Stop fighting a fire: wait a moment, then back to its day (a soldier goes back to its post).
func stand_down() -> void:
	assist_fire = null
	assist_patch = null
	assist_beating = false
	assist_full = false
	assist_at_water = false
	assist_stays = false
	if mind == Mind.ASSIST:
		if soldier:
			send_to_post(post if post != Vector2.INF else ground_pos)  # a rescue squad back to its post (v0.07)
		else:
			_recover(rng.randf_range(2.0, 4.0))


## Walk to `g` and stand there (a responder's round).
func walk_to(g: Vector2) -> void:
	anchor = g
	set_goal(g)


## City Emergency (v0.04): go home to `home` and wait there with the family until the evacuation or the danger.
func regroup(home: Vector2) -> void:
	if night_indoors or soldier or state == State.DEAD or mind == Mind.FLEE or mind == Mind.FIGHT or held_by_will(WILL_FIRM) or fearless_left > 0.0:
		return
	mind = Mind.REGROUP
	awareness = maxi(awareness, Awareness.EMERGENCY) as Awareness
	anchor = home
	walk_speed = _mind_speed()
	set_goal(home)


## The bellkeeper's duty: walk to the Bell Tower's foot `steps` to climb it and ring the bell (BellNetwork).
func go_ring(steps: Vector2) -> void:
	go_duty(steps)


## A duty for the town (v0.05): run to `at` and stand there -- the bellkeeper at the tower's foot, a cleric at
## its place in the Banishing Rite's ring. A fright still breaks it (panic()); Crowd.off_duty() ends it.
## Soldiers take duties too (v0.07): an escort taking over the bell or an engineer's place.
func go_duty(at: Vector2) -> void:
	if not can_take_duty():
		return
	_held_saved = false
	_flinch_end()
	mind = Mind.DUTY
	anchor = at
	walk_speed = _mind_speed()
	set_goal(at)


## Whether go_duty() would take now: not dead, fleeing or fighting, nor held by a firm compulsion (god T1R H8: a mission picks its
## errand-runners from those who can).
func can_take_duty() -> bool:
	return not (state == State.DEAD or mind == Mind.FLEE or mind == Mind.FIGHT or held_by_will(WILL_FIRM) or home_sick or burning())  # a man on fire takes no duty (fair life, 2026-11-20)


## A panicked dash: away from the danger, veering, to the nearest walkable point.
func _dash() -> void:
	var away := ground_pos - _threat if _threat != Vector2.INF else Vector2.RIGHT.rotated(rng.randf() * TAU)
	var dir := (away.normalized() if away.length() > 0.01 else Vector2.RIGHT).rotated(rng.randf_range(-DASH_VEER, DASH_VEER))
	var to := ground_pos + dir * rng.randf_range(DASH.x, DASH.y)
	if crowd != null:
		to = crowd.flee_point(self, to)  # a maze's walls make "away" a path (Crowd.flee_rule)
	if grid != null:
		var free := grid.nearest_walkable(to, 6)
		to = free if free != Vector2.INF else ground_pos
	if to.distance_to(ground_pos) <= GOAL_REACH:
		# Nowhere to dash (hemmed in by walls): scurry instead. set_goal() on a point already reached would
		# arrive at once, dash again, and recurse forever.
		_scurry()
		return
	set_goal(to)


## Keep running while the route out is still being planned: a short straight hop away from the danger. No
## path-finding -- the stagger exists so a whole town does not path-find in one frame. Only a hop a straight walk can
## really make (straight_clear()): away, else a quarter turn either side; none, and it keeps the target it had.
func _scurry() -> void:
	if crowd != null and crowd.flee_rule.is_valid():
		# A maze's flee rule is the one authority (Cube Awaken R6): a hop is a step along its road, and where it says stay, he stays.
		var along := crowd.flee_point(self, ground_pos)
		if along.distance_to(ground_pos) <= GOAL_REACH:
			_goal = Vector2.INF  # the road he was on is dropped too: a fright with no road out holds him where he stands
			_path = PackedVector2Array()
			_leg = 0
			_target = ground_pos
			return
		var hop := (along - ground_pos).normalized() * SCURRY
		if straight_clear(ground_pos + hop):
			_target = ground_pos + hop
		return
	var away := ground_pos - _threat if _threat != Vector2.INF else Vector2.RIGHT.rotated(rng.randf() * TAU)
	var dir := (away.normalized() if away.length() > 0.01 else Vector2.RIGHT).rotated(rng.randf_range(-0.8, 0.8))
	for turn in [0.0, PI * 0.5, -PI * 0.5]:
		var to := ground_pos + dir.rotated(turn) * SCURRY
		if straight_clear(to):
			_target = to
			return


func is_running() -> bool:
	return state != State.DEAD and (mind == Mind.PANIC or mind == Mind.FLEE or mind == Mind.FIGHT
		or (mind == Mind.RALLY and corps != Corps.NONE)
		or (mind == Mind.COMPELLED and _compel_run))


func is_stumbling() -> bool:
	return _stumble > 0.0 or mind == Mind.ASLEEP


## Head for the nearest exit there is still a route to. The plan itself is staggered, so a town-wide panic
## does not ask for a hundred paths in the same frame.
func flee() -> void:
	if night_indoors or soldier or mind == Mind.FLEE or state == State.DEAD or mind == Mind.FIGHT or held_by_will(WILL_FIRM):
		return
	if home_sick or (not statuses.is_empty() and (is_shadow() or is_dreaded())):
		return  # (Veil) the sick walk home; a shadow keeps the queue; the dreaded cannot walk
	if fearless_left > 0.0:
		_reassured_fled = true  # it will go when the calm wears off
		return
	mind = Mind.FLEE
	_drop_hold_off()
	walk_speed = _mind_speed()
	_panic_left = 0.0
	_goal = Vector2.INF
	_path = PackedVector2Array()
	_leg = 0
	_repath_in = rng.randf_range(0.05, 2.4)


## The map changed under everyone (a bridge fell): throw this plan away so the mind makes a new one. The
## retry is staggered, like flight's, so a hundred people do not all ask for a route in the same frame.
func replan() -> void:
	_path = PackedVector2Array()
	_leg = 0
	_goal = Vector2.INF
	_repath_in = rng.randf_range(0.05, 0.8)


func _plan_exit() -> void:
	var exit := Vector2.INF
	if evac != null:
		exit = evac.choose(self)
		route_since = evac._clock
	elif grid != null:
		exit = grid.nearest_exit(ground_pos)
	if exit == Vector2.INF:
		# Sealed in: mill about and try again shortly -- or, stranded in the river (a bridge fell under it), first make
		# for the nearest dry ground.
		_repath_in = 1.5
		if grid != null and _river_rules() and not grid.walkable(ground_pos) and _in_river(ground_pos):
			var land := grid.nearest_walkable(ground_pos)
			if land != Vector2.INF:
				_target = land
				return
		_drift()
		return
	set_goal(exit)


static func _in_river(g: Vector2) -> bool:
	_sync_rivers()
	for r: Rect2 in _rivers:
		if r.has_point(g):
			return true
	return false


static func _river_rules() -> bool:
	_sync_rivers()
	return _river_rule


static func _sync_rivers() -> void:
	if City.active != _rivers_of:
		_rivers_of = City.current()
		_rivers = _rivers_of.rivers()
		_river_rule = _rivers_of.river_rules()


## The base unit's rule (a building's margin), and never off dry ground into the water -- a river cell the walk grid
## keeps closed: a straight walk to a target (a scurry, a drift, a queue spot) can cut a bank's corner. One standing in
## the water (a bridge fell under it) may step anyway, and wades out.
func _step_blocked(step: Vector2) -> bool:
	if super(step):
		return true
	# Dread of the Dark (Veil): nobody steps from outside into dreaded ground -- he waits at its edge until the dread ends. A shadow is
	# not afraid of the dark; one already inside is held by the dread on him (is_dreaded()), not by the edge.
	if crowd != null and not crowd.dreads.is_empty() and not is_shadow() and crowd.dreaded(ground_pos + step) \
			and not crowd.dreaded(ground_pos):
		dread_balked_at = crowd.clock()
		return true
	# Crusade War 4: nobody walks into a pit or a crack (or deeper in), nor off a bridge's deck: the ground opening under him, a push or the bridge's wreck drops him, never a step of his own.
	if crowd != null and crowd.hole_check.is_valid() and state == State.WANDER and bool(crowd.hole_check.call(ground_pos, ground_pos + step)):
		return true
	if grid == null:
		return false
	if not _river_rules():
		return false
	var to := ground_pos + step
	return not grid.walkable(to) and _in_river(to) and grid.walkable(ground_pos)


## Soldiers only: stand at `at` (its starting post, or a slot on the Citadel's rally ring), at a walk or, `hurried`
## (escorts, marshals, rescue squads), at a run.
func send_to_post(at: Vector2, rally := false, hurried := false) -> void:
	if state == State.DEAD or burning():
		return  # a man on fire is sent nowhere (fair life, 2026-11-20)
	_held_saved = false  # sent somewhere by someone (a town order -- the rally, the marshals, a rescue -- wins over any hold, WILL_FIRM too)
	anchor = at
	stand_face = Vector2.INF
	mind = Mind.RALLY if rally else Mind.POST
	hurrying = hurried
	walk_speed = _mind_speed()
	set_goal(at)


## Crusade War 3 (CW3-2): a soldier walking a route to his post whose post has moved a little (a marching slot) has the route's last point follow it, so no new route starts at the
## cell behind him (at a walk a figure sent anew every look went back and forth and got nowhere). False when he has no route under way past its last turn or the post moved
## more than NUDGE_MAX: send_to_post() then. Only the War Field's squads call it.
const NUDGE_MAX := 2.0


func nudge_post(at: Vector2) -> bool:
	if grid == null or _goal == Vector2.INF or _path.is_empty() or _leg >= _path.size() or at.distance_to(_goal) > NUDGE_MAX:
		return false
	var cell := grid.nearest_walkable(at)
	if cell == Vector2.INF:
		return false
	anchor = at
	_goal = at
	_path[_path.size() - 1] = cell
	return true


## Crusade War 4: his squad holds him on his post (WarSquad's lock carries him with it), so the route he walked there is spent up to its last point, the post itself: what is
## left is that point twice, the shape nudge_post() moves. A route left as it was while the lock carried him leads back the way the block came, and the first time the lock
## let him go (his slot leapt as the block wheeled) he walked back along it, straight over whatever had opened across that way since (a pit's hole). Only the War Field's squads call it.
func held_on_post() -> void:
	if _goal == Vector2.INF or _path.is_empty() or _leg >= _path.size():
		return
	var last := _path[_path.size() - 1]
	if _leg == 1 and _path.size() == 2 and _path[0] == last and _target == last:
		return  # (spent already: a locked man is held every frame, and the same route needs no new array; Crusade War 4 A5)
	_path = PackedVector2Array([last, last])
	_leg = 1
	_target = last


## Crusade War 4: his post is `at`, where no route leads (inside the camp's tents, off the map's edge), and he goes there as the ranks he belongs to do: straight, and stands on the spot facing `face`.
## Called at every look, so that no route is planned meanwhile. Only the War Field's squads call it, for a man out of the ranks.
func post_straight(at: Vector2, face: Vector2, hurried := false) -> void:
	if state == State.DEAD or burning():
		return
	_held_saved = false
	anchor = at
	stand_face = face
	mind = Mind.POST
	hurrying = hurried
	walk_speed = _mind_speed()
	bounds = bounds.expand(ground_pos).expand(at)  # (a step of his is not pulled back onto the map)
	_goal = Vector2.INF
	_path = PackedVector2Array()
	_leg = 0
	_repath_in = REPATH
	_idle = 0.0
	_target = at


## An ordinary guard standing at the post the town gave him (GuardJobs' "standing at his post"): alive, POST or HOLD,
## not in the god's hand, not re-posted, and within WATCH_REACH of it.
func at_own_post() -> bool:
	return soldier and state != State.DEAD and (mind == Mind.POST or mind == Mind.HOLD) and not held_by_god() \
			and anchor.is_equal_approx(post) and ground_pos.distance_to(anchor) <= WATCH_REACH


## Whether he counts as keeping watch for a mission (as EscortDirector's _watching): out of doors, not in the god's hand, not
## away on a guard job, and either on duty or at his station (a director-stationed soldier counts; a guard away on a fire or a
## pile never does).
func on_watch() -> bool:
	if not soldier or state == State.DEAD or inside or held_by_god() or on_guard_job or on_beat() or veil_blind():
		return false  # (Veil C13: a shadow or a dreaded man keeps no watch -- he sees nothing; at_own_post() still counts his post held)
	if _gate_guard():
		return mind == Mind.POST or mind == Mind.HOLD  # a gate guard keeps his watch wherever his check has taken him
	return mind == Mind.DUTY or ((mind == Mind.POST or mind == Mind.HOLD) and ground_pos.distance_to(anchor) <= WATCH_REACH)


## Where a watcher is judged to stand: a gate guard holding a GATE record (GateCheck) at his town post, wherever his check has stepped
## him (so a door's verdict does not flip with traffic); anyone else where he is.
func watch_at() -> Vector2:
	return town_post if _gate_guard() else ground_pos


## Whether he holds a GATE record (GateCheck) and has a town post.
func _gate_guard() -> bool:
	return town_post != Vector2.INF and crowd != null and crowd.guard_jobs != null and crowd.guard_jobs.kind_of(self) == GuardJobs.Kind.GATE


## Whether he is walking his street beat: a beat man, no corps, and nobody has re-posted him (his post is his town post and his
## anchor), so a director's stationed man (anchor away from his post) is not on his beat and watches as any guard.
func on_beat() -> bool:
	return beat_index >= 0 and corps == Corps.NONE and post.is_equal_approx(town_post) and anchor.is_equal_approx(post)


## Back to his post after a job: a soldier the god holds has his saved hold rewritten to the post (so the hold lifts into it);
## any other is sent there.
func back_to_post() -> void:
	if _held_saved and held_by_god():
		_held_mind = Mind.POST
		_held_anchor = post if post != Vector2.INF else ground_pos
		_held_hurrying = false
	else:
		send_to_post(post if post != Vector2.INF else ground_pos)


## Stop caring: soldiers hold the Citadel's rubble once it has fallen.
func hold_ground() -> void:
	if state == State.DEAD:
		return
	_held_saved = false
	stand_face = Vector2.INF
	mind = Mind.HOLD
	walk_speed = _mind_speed()
	_goal = Vector2.INF
	_path = PackedVector2Array()
	_leg = 0
	_target = ground_pos


## True once a fleeing citizen has reached the exit it was walking to; the Crowd then removes it.
func has_escaped() -> bool:
	if mind != Mind.FLEE or _goal == Vector2.INF or ground_pos.distance_to(_goal) > GOAL_REACH:
		return false
	# At the dock it waits for the boat (RiverFerry), which carries it off. Asked last: every citizen is asked every
	# frame, and the call costs more than the checks above.
	return evac == null or not evac.is_boat_exit(_goal)


# --- Draw order ----------------------------------------------------------------

## The sort-key shift (screen px) that draws a person at `feet` after every building in `near` it stands in
## front of and before every one it stands behind, counting only buildings that overlap it on screen. 0 when
## its own feet already do that, or when nothing can (it would have to be before and after the same key).
static func sort_bias_for(feet: Vector2, near: Array[Structure], reach := INF) -> float:
	var own := (feet.x + feet.y) * 16.0
	var me := Rect2(Iso.ground_to_screen(feet) + SPRITE_BOX.position, SPRITE_BOX.size)
	var lo := -INF
	var hi := INF
	for s in near:
		if not is_instance_valid(s) or s.destroyed or s.walkable:
			continue
		var fp := s.footprint
		if fp.has_point(feet) or not _screen_box(fp, s.height).intersects(me):
			continue
		if reach < INF and not fp.grow(reach).has_point(feet):
			continue
		# Where it stands when still: a shudder moves the node a pixel or two, and the draw order should not.
		var key := s.base_position().y
		if feet.x >= fp.end.x or feet.y >= fp.end.y:
			lo = maxf(lo, key + 1.0)
		else:
			hi = minf(hi, key - 1.0)
	if (own >= lo and own <= hi) or lo > hi:
		return 0.0
	return (lo if own < lo else hi) - own


## The buildings someone standing anywhere in the half-unit cell of `feet` (this person's own) could be drawn against: within
## SORT_REACH of it, and with a screen box (at full height) that can meet the sprite there. A handful instead of
## the dozens within reach, cached per cell until the town changes; sort_bias_for() still checks each exactly.
func _sort_candidates(feet := ground_pos) -> Array[Structure]:
	if _sort_cells_env != env or _sort_cells_epoch != env.layout_epoch:
		_sort_cells.clear()
		_sort_cells_env = env
		_sort_cells_epoch = env.layout_epoch
	var c := Vector2i(floori(feet.x / SORT_CELL), floori(feet.y / SORT_CELL))
	if _sort_cells.has(c):
		return _sort_cells[c]
	var x0 := c.x * SORT_CELL
	var y0 := c.y * SORT_CELL
	var x1 := x0 + SORT_CELL
	var y1 := y0 + SORT_CELL
	# Every sprite box whose feet fall in the cell: the cell's diamond on screen, widened by the sprite.
	var region := Rect2((x0 - y1) * 32.0 + SPRITE_BOX.position.x, (x0 + y0) * 16.0 + SPRITE_BOX.position.y,
		(x1 - y0 - x0 + y1) * 32.0 + SPRITE_BOX.size.x, (x1 + y1 - x0 - y0) * 16.0 + SPRITE_BOX.size.y)
	var list: Array[Structure] = []
	for s in env.near(Vector2(x0, y0) + Vector2(SORT_CELL, SORT_CELL) * 0.5, SORT_REACH + SORT_CELL * 0.7072):
		if not s.walkable and _screen_box(s.footprint, s.max_height).intersects(region):
			list.append(s)
	_sort_cells[c] = list
	return list


## A footprint's box on screen, raised by its height and a roof. Its corners' iso extremes, written out: this
## runs for every building near every person ten times a second, and building it from a corner list allocated.
static func _screen_box(fp: Rect2, h: float) -> Rect2:
	var x0 := (fp.position.x - fp.end.y) * 32.0
	var x1 := (fp.end.x - fp.position.y) * 32.0
	var y0 := (fp.position.x + fp.position.y) * 16.0 - h - ROOF_MARGIN
	var y1 := (fp.end.x + fp.end.y) * 16.0
	return Rect2(x0, y0, x1 - x0, y1 - y0)


# --- Drawing -----------------------------------------------------------------

func _draw_body(lift: int, top_only: int) -> void:
	drawn_upright = false
	if state != State.DEAD and burning() and _lift <= 8.0:
		_draw_fire_glow(lift)
	if mind == Mind.COMPELLED and compel_pose == &"kneel" and state != State.DEAD 			and not (SpriteArt.on() and PeopleArt.ready() and _prays()):
		# On its knees: the body down, no legs under it (unless the sprite has a pray of its own).
		lift += 3
		top_only = 1
	if SpriteArt.on() and PeopleArt.ready():
		_draw_sprite(lift, top_only)
	elif soldier:
		_draw_soldier(lift, top_only)
	else:
		_draw_citizen(lift, top_only)
	if state != State.DEAD:
		_draw_marks(lift - _design_taller)
		if burning():
			_draw_flames(lift)


## Alight (Burning; made bigger after the user's playtest, 2026-11-20): LOW_FLAMES before his body, over the tall flame behind it
## (_draw_fire_glow()); FIRE_SPARKS sparks rising over them and a thin wisp of smoke above. They burn with the seconds he has left
## (_flame_frame()), each person on his own phase (his instance id: drawing only). Drawn untinted (fire is not dimmed by his soot) and
## unlit (not dimmed by the night: fire_colour()). Drawing only.
func _draw_flames(lift: int) -> void:
	flame_draws += 1
	var k := _flame_frame()
	var tall := _fire_tall()
	var ph := (get_instance_id() & 0xffff) % FLAME_FRAMES
	for i in LOW_FLAMES.size():
		_flame(float(tall) * float(LOW_FLAMES[i][1]), Vector2(LOW_FLAMES[i][0], lift + (2 if i == 2 else 1)), ph + i * 3)
	var top := lift - tall * 2
	for j in FIRE_SPARKS:
		var rise := (k * 4 + j * 7 + ph * 3) % 12
		_fire_px((j * 5 + ph + k) % 9 - 4, top + 2 - rise, 1, 1, Color(COL_HOT, 1.0 - float(rise) / 12.0))
	for j in FIRE_SMOKE:
		var sx := (j + (k + ph) / 2) % 3 - 1
		_fire_px(sx, top - 4 - j * 4 - k % 2, 2, 2, Color(COL_FIRE_SMOKE, COL_FIRE_SMOKE.a * (1.0 - 0.3 * float(j))))


## Alight: a warm glow on the ground under him and the tall flame behind him, both under his body. Unlit, as his flames (fire_colour()). Drawing only.
func _draw_fire_glow(lift: int) -> void:
	draw_set_transform(_draw_origin, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 13.0, fire_colour(COL_FIRE_GLOW))
	draw_circle(Vector2.ZERO, 7.0, fire_colour(Color(COL_FLAME_MID, 0.28)))
	draw_set_transform(_draw_origin)
	_flame(float(_fire_tall()) * 1.8, Vector2(0, lift), get_instance_id() & 0xffff)


## How tall he stands, for his fire (px).
func _fire_tall() -> int:
	return 18 + _design_taller if SpriteArt.on() and PeopleArt.ready() else 14


## One flame about `size` px high with its foot at `at`, on its own phase.
func _flame(size: float, at: Vector2, phase: int) -> void:
	var frames := FireArt.frames_of("flames", size, float(phase % 7) / 7.0)
	FireArt.draw(self, frames[posmod(phase - _flame_frame(), frames.size())], at, fire_colour(Color.WHITE))


## A pixel run of fire, untinted (DummyEnemy._px() would tint it with his soot or a flash) and unlit (fire_colour()).
func _fire_px(x: int, y: int, w: int, h: int, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), fire_colour(c))


## The colour to draw his fire in so that it shows as `c` under the light on him: his modulate (DummyEnemy._refresh(): the
## ambient, the night's tint and the lamplight) multiplies all he draws, and fire is its own light, so it is not dimmed or
## cooled at night (the user's playtest: "I barely see the burning effect"). Drawing only. It lags the light by at most one of
## his redraws (the light is read at LIGHT_HZ, the flames redraw with their frames).
func fire_colour(c: Color) -> Color:
	return unlit(c, modulate)


## `c` divided by the light `m` (each channel floored at UNLIT_FLOOR, so a dark spot cannot blow it up): drawn under `m` it
## shows as `c` (the renderer clamps after the multiply). Its alpha is kept (his fade on death is not light).
static func unlit(c: Color, m: Color) -> Color:
	return Color(c.r / maxf(m.r, UNLIT_FLOOR), c.g / maxf(m.g, UNLIT_FLOOR), c.b / maxf(m.b, UNLIT_FLOOR), c.a)


## Which of FLAME_FRAMES the flames show now: they flicker as his seconds run down.
func _flame_frame() -> int:
	return int(float(statuses.get(&"burning", 0.0)) * 10.0) % FLAME_FRAMES


## What a power has laid on it, over the head: a compulsion's mark (its glyph, drifting up and down with its steps,
## and a ring of the same light at the feet) and, above that, a badge. Each on a dark plate, to read on any ground.
func _draw_marks(lift: int) -> void:
	if rank_pips > 0:
		_draw_rank(lift)
	var y := (-25 if soldier else -22) + lift - (int(_anim * 2.0) % 2)
	if mind == Mind.ASLEEP:
		_draw_sleep(lift)
	if mind == Mind.COMPELLED and rite_pose < 0:
		_glyph(compel_glyph, y, compel_mark)
		draw_set_transform(_draw_origin, 0.0, Vector2(1.0, 0.5))
		draw_arc(Vector2.ZERO, 7.0, 0.0, TAU, 12, Color(compel_mark, 0.85), 1.0)
		draw_set_transform(_draw_origin)
		y -= 8
	if badge_left > 0.0:
		_glyph(badge_glyph, y, badge_color)


## What his shadow and his rank are painted from, [texture, white pixel]: his body's own atlas (PeopleArt.paint_of()).
func paint() -> Array:
	_design()
	return _design_info[8]


## One solid rect of a rank mark, drawn from his atlas's white square like the shadow (CW3 fix wave: an untextured rect would split the crowd's draw batch for each named veteran).
func _rank_rect(r: Rect2, c: Color) -> void:
	if SpriteArt.on() and PeopleArt.ready():
		var from := paint()
		draw_texture_rect_region(from[0], r, from[1], c, false, false)
	else:
		draw_rect(r, c)


## A named veteran's rank (Crusade War 3, Task 8): gold pips in a short dark bar over his head, and a thin pennant on a pole at his shoulder in his god's colour, untinted and unlit
## (fire_colour) so they read at night. Small on purpose: three pixels a pip, a flag four by three. Drawing only.
func _draw_rank(lift: int) -> void:
	var n := clampi(rank_pips, 1, 3)
	var top := (-26 if soldier else -23) + lift
	var w := n * 4 + 1
	var x0 := -w / 2
	_rank_rect(Rect2(x0, top, w, 5), fire_colour(Color(0.04, 0.03, 0.05, 0.85)))
	for i in n:
		_rank_rect(Rect2(x0 + 1 + i * 4, top + 1, 3, 3), fire_colour(Color(1.0, 0.82, 0.26)))
	if vet_colour.a > 0.0:  # the pennant: a pole at his shoulder, its flag at head height (under the pips), so it stays well below the block banners
		var px := 5
		var fy := top + 6
		_rank_rect(Rect2(px - 1, fy, 3, 21), fire_colour(Color(0.04, 0.03, 0.05, 0.9)))
		_rank_rect(Rect2(px, fy, 1, 20), fire_colour(Color(0.78, 0.74, 0.66)))
		_rank_rect(Rect2(px + 1, fy - 1, 6, 5), fire_colour(Color(0.04, 0.03, 0.05, 0.9)))
		_rank_rect(Rect2(px + 1, fy, 5, 3), fire_colour(vet_colour))


## A five-by-five glyph centred over the head at height `y`, on a dark plate.
## Asleep: two small z's drifting up off the head.
func _draw_sleep(lift: int) -> void:
	var k := fmod(_anim * 0.8, 1.0)
	for i in 2:
		var kk := fmod(k + 0.5 * float(i), 1.0)
		var x := 3 + int(kk * 4.0)
		var y := -10 + lift - int(kk * 9.0)
		var col := Color(0.95, 0.9, 1.0, 1.0 - kk * 0.7)
		_px(x, y, 3, 1, col)
		_px(x + 1, y + 1, 1, 1, col)
		_px(x, y + 2, 3, 1, col)


func _glyph(rows: Array[int], y: int, col: Color) -> void:
	_px(-3, y - 3, 7, 7, COL_MARK_EDGE)
	for r in 5:
		var bits := rows[r]
		for c in 5:
			if bits & (1 << (4 - c)):
				_px(c - 2, y - 2 + r, 1, 1, col)


## What the marks add to the redraw signature.
func _mark_signature() -> int:
	var marked := mind == Mind.COMPELLED or badge_left > 0.0 or mind == Mind.ASLEEP
	return (1 if mind == Mind.COMPELLED else 0) + (2 if mind == Mind.FIGHT else 0) + (4 if badge_left > 0.0 else 0) \
		+ (8 if compel_pose == &"kneel" else 0) + 16 * (side % 3) + (64 if marked and int(_anim * 2.0) % 2 == 1 else 0)


## With the people sprites, the shadow comes from his own atlas's white square: an untextured rect between two atlas draws
## would split the crowd into a draw batch a person (+~190 calls in the mission bench).
func _draw_shadow(r: Rect2, c: Color) -> void:
	var art := SpriteArt.on() and PeopleArt.ready()
	if art:
		_design()
		_pose_drawn = _sprite_pose_code()
		r = PeopleArt.under(_design_info, _pose_drawn & 127, r)
	# CURRENT (the contact shadow on): as given, with no look array built per draw.
	if not Structure.cast_shadows:
		var look_shadow := foot_shadow(r, c)
		r = look_shadow[0]
		c = look_shadow[1]
	if at_counter != null and is_instance_valid(at_counter):
		return
	if art:
		if PeopleArt.casts() and state != State.DEAD and _lift <= 8.0 and deck_h == 0.0 and (_pose_drawn >> 2 & 31) != 4:  # (4: he lies)
			PeopleArt.draw_shadow(self, _design_info, _pose_drawn & 127, _pose_drawn >> 7, Vector2.ZERO, TownHour.sun_fall(), TownLook.shadow_colour(TownLook.active),
				_draw_origin, _own_scale())
			return
		var from: Array = _design_info[8]
		draw_texture_rect_region(from[0], r, from[1], c, false, false)
	else:
		super(r, c)


## A child in a grown-up's design (its own not in the atlas yet) is drawn smaller.
func _own_scale() -> float:
	return CHILD_STAND_IN_SCALE if is_child() and not _design_name.begins_with("child") else draw_scale


## He stands behind the counter of the stall `s` (HouseChores, Trades), or no longer (null).
func serve(s: Structure) -> void:
	if at_counter == s:
		return
	at_counter = s
	_sort_in = 0.0
	queue_redraw()


## Seen behind his counter only where the stall's canopy and its wares leave a gap: no shadow, no load.
func _draw_at_counter(skin: Color) -> void:
	_design()
	var code := _pose_drawn if _pose_drawn >= 0 else _sprite_pose_code()
	var row := (code >> 2 & 31) * 4 + (code & 3)
	var n: int = _design_info[4][row]
	var feet := Iso.ground_to_screen(ground_pos) + elbow
	PeopleArt.draw_through(self, _design_info, row, (code >> 7) % n, _src_of(_design_info, row, code >> 7, n), _dst_of(_design_info, Vector2.ZERO), skin,
		Trades.window(SpriteArt.stall_no(at_counter)), (at_counter.base_position() - feet).round())


## He takes up load `i` (PeopleArt.LOADS), or has his hands free (-1).
func carry(i: int) -> void:
	if burden != i:
		burden = i
		queue_redraw()


## His load: in his arms as he walks, rising and falling with his head; else on the ground beside him.
func _draw_burden(code: int, lift: int) -> void:
	var from := PeopleArt.load_rect(burden)
	if from.size.x <= 0.0:
		return
	var k: float = _design_info[7]
	var way := 1.0 if (code & 3) == PeopleArt.Facing.SE or (code & 3) == PeopleArt.Facing.NE else -1.0
	var at := PeopleArt.PUT_BY_SEAT if (code >> 2 & 31) == SIT_ANIM else PeopleArt.PUT_DOWN
	if (code >> 2 & 31) == 1:
		var behind := (code & 3) >= PeopleArt.Facing.NE
		at = PeopleArt.HELD_BACK if behind else PeopleArt.HELD_FRONT
		var bob: Array = _design_info[16]
		if not bob.is_empty():
			var sinks: Array = bob[1 if behind else 0]
			at.y += float(sinks[(code >> 7) % sinks.size()])
	at.x *= way
	draw_texture_rect_region(_design_info[6], Rect2((at - Vector2(from.size.x * 0.5, from.size.y)) * k + Vector2(0.0, lift), from.size * k), from, Color.WHITE, false, false)


## The rect and colour of a foot shadow: as given, or in the DAY and NIGHT looks (Structure.cast_shadows off) a small
## ellipse of the look's cast-shadow colour, leaning with the sun: it begins under the feet (moved aside with them it left them in the air).
static func foot_shadow(r: Rect2, c: Color) -> Array:
	if not Structure.cast_shadows:
		r = Rect2(r.position, r.size + Vector2(2, 0))
		c = TownLook.shadow_colour(TownLook.active)
		c.a = minf(c.a * 1.6, 0.6)
	return [r, c]


## A death with no effect of its own (the quiet powers, the plague): with the people sprites, the body falls and lies
## (its death animation) where the procedural one left a dark smear.
func _draw_corpse() -> void:
	if SpriteArt.on() and PeopleArt.ready():
		_draw_body(0, 0)
	else:
		super()


## The PeopleArt facing it lies in when it falls (a remain keeps this, Remains).
func remain_facing() -> int:
	if _back:
		return PeopleArt.Facing.NE if _facing > 0 else PeopleArt.Facing.NW
	return PeopleArt.Facing.SE if _facing > 0 else PeopleArt.Facing.SW


## The design it wears (PeopleArt): its role's or its corps', the look hashed once from where it lives.
func _design() -> String:
	if _look < 0.0:
		_look = ArtKit.hash01(int(anchor.x * 64.0) * 73856093 ^ int(anchor.y * 64.0) * 19349663, 7)
	var role := profile.role if profile != null else 0
	var key := ((PeopleArt.generation * 64 + role) * 16 + corps) * 2 + (1 if soldier else 0)
	if design_wanted != _design_wanted_seen:
		_design_wanted_seen = design_wanted
		_design_key = -1
	if war_look != _war_look_seen:
		_war_look_seen = war_look
		_design_key = -1
	if key != _design_key:
		_design_key = key
		_design_name = PeopleArt.design_named(design_wanted, soldier) if design_wanted != "" \
			else PeopleArt.design_for(soldier, role, corps, _look)
		if design_wanted == "" and not soldier:
			_design_name = PeopleArt.folk(_design_name, role, stagger_key())
		if design_wanted == "" and not soldier and role != CitizenProfile.Role.MAYOR and role != CitizenProfile.Role.NOBLE:
			_design_name = PeopleArt.dyed(_design_name, stagger_key())  # (who has a part to play wears what he is known by)
		if war_look >= 0:
			_design_name = PeopleArt.look_name(_design_name, war_look)
		_wears_look = "~" in _design_name
		_design_info = PeopleArt.info(_design_name)
		_leg_rate = (LEGS_CHILD if is_child() else LEGS_GROWN) / 8.0
		_design_taller = PeopleArt.extra_height(_design_name)
	return _design_name


## The people sprite's [animation, facing, frame] for what it is doing: its fall when dead, still while frozen, screaming, lying down or getting up, swinging, on one
## knee in a stumble, running when lifted, knocked or frightened, walking when it stepped, else idle; facing the way it
## last stepped. Stumble and death hold their last frame.
func _sprite_pose() -> Array:
	var code := _sprite_pose_code()
	return [PeopleArt.ANIMS[code >> 2 & 31], code & 3, code >> 7]


## How fast his legs go as he walks, against the clip as it is drawn: with his own pace, and a child's faster, whose steps are small. Else the ground
## slides away under him and he seems to float. A step takes as long in a clip of six pictures (`count`) as in one of eight. A soldier's legs go with
## his rank's (WarRankLayer draws the ranks by the same clock).
func _legs(count: int) -> float:
	_design()
	return 1.0 if soldier else pace * _leg_rate * float(count)


## The way he is drawn facing now (PeopleArt.Facing).
func drawn_facing() -> int:
	return _sprite_pose_code() & 3


## _sprite_pose() folded into one int, frame << 7 | ANIMS index << 2 | facing: every person on screen asks for it every
## frame (_sprite_signature()), so it allocates nothing and reads its frame counts from the cached design table.
func _sprite_pose_code() -> int:
	var facing: int
	if _back:
		facing = PeopleArt.Facing.NE if _facing > 0 else PeopleArt.Facing.NW
	else:
		facing = PeopleArt.Facing.SE if _facing > 0 else PeopleArt.Facing.SW
	if _walk_face >= 0:
		facing = _walk_face
	if crew_face != 0 and crew_show_left > 0.0 and crew_anim >= 0:
		facing = PeopleArt.Facing.SE if crew_face > 0 else PeopleArt.Facing.SW
	if elbow_face >= 0 and (side == 0 or leash.is_empty()):
		facing = elbow_face
	var striding := not kept and ((_stride and not _firm) or _life_t < walk_anim_until)  # (one kept on his knees shows no step)
	if elbow_gaze >= 0 and not striding and mind == Mind.CALM:
		facing = elbow_gaze
	var anim := 0
	var t := _anim
	var span := 0.0
	_act_shown = -1
	if state == State.DEAD and _kind != &"gone":  # one gone through a door of stars does not fall: it fades standing
		anim = 4
		t = _dead_time
		if war_fight and _kind == &"frenzy" and _life_t < _reel_at:
			return facing  # (the blade is not down yet)
		if war_fight and _kind == &"frenzy" and _life_t - _reel_at < _dead_time:
			t = _life_t - _reel_at
	elif _frozen > 0.0:
		return facing
	elif _scream_left > 0.0 and state == State.WANDER:
		anim = 5
		t = _scream_total - _scream_left
	elif _down_left > 0.0 and state == State.WANDER:
		# Knocked down: the death fall, held on its last frame.
		anim = 4
		t = maxf(_down_total - _down_left, 0.0)
	elif _getup_left > 0.0 and state == State.WANDER:
		anim = 8
		t = GETUP_SECONDS - _getup_left
	elif _stumble > 0.0 or mind == Mind.ASLEEP:
		anim = 3
		t = STUMBLE_SECONDS - _stumble if _stumble > 0.0 else STUMBLE_SECONDS  # asleep: down, and staying down
	elif crouching and not striding:
		anim = 3
		t = STUMBLE_SECONDS  # the stumble's last frame, held
	elif _life_t < _blows_until and _lift <= 8.0 and _blow_pose(facing) >= 0:
		return _blow_pose(facing) | facing
	elif _swing_left > 0.0 and state == State.WANDER and not war_fight:
		anim = 7
		t = SWING_SHOW - _swing_left
		span = SWING_SHOW
	elif _lift > 8.0 or state == State.PULLED or state == State.KNOCKBACK:
		anim = 2
	elif _flinch_left > 0.0 and _flinch_t < startle_seconds() and state == State.WANDER and _own_art(12):
		# A steadied person's start (fair life): the same cower or point as a fright's freeze.
		anim = 12 if ground_pos.distance_to(_flinch_from) < COWER_REACH else 10
		if anim == 10 and not _own_art(10):
			anim = 12
		span = startle_seconds()
		t = _flinch_t
	elif _startle_left > 0.0 and state == State.WANDER and _own_art(12):
		# Frozen in fright: a threat close by, it cowers; farther off, it points and shouts (phase 2).
		anim = 12 if ground_pos.distance_to(_threat) < COWER_REACH else 10
		if anim == 10 and not _own_art(10):
			anim = 12
		span = startle_seconds()
		t = span - _startle_left
	elif crew_show_left > 0.0 and mind != Mind.FIGHT and crew_anim >= 0 and (_own_art(crew_anim) or (not striding and _own_art(14))):
		# A crew at its engine (CW4 C2): the move its work calls for; a design with no art of it draws `work` standing, or its walk while it moves.
		anim = crew_anim if _own_art(crew_anim) else 14
		if crew_phase >= 0.0:
			span = 1.0
			t = minf(crew_phase, 0.999)
		else:
			t = _life_t
	elif striding:  # (before all that is done standing: everybody on the screen asks every frame)
		# is_frozen() and is_running(), inline: it is not dead here.
		anim = 2 if mind == Mind.PANIC or mind == Mind.FLEE or (mind == Mind.RALLY and corps != Corps.NONE) else 1
		if not statuses.is_empty() or mind == Mind.FIGHT:
			if (mind == Mind.FIGHT and fight_kind == &"madness") or (anim == 1 and guised()):
				_design()
				if _has_own_art(6):
					anim = 6  # the zombie lurch of a frenzy; the guised shamble head down as the walking dead do
	elif mind == Mind.FIGHT and dig_shown <= 0.0 and acting < 0 and talk_left <= 0.0:
		pass  # (a fighter at the blade, between two blows: he stands)
	elif mind == Mind.COMPELLED and _prays():
		if rite_pose >= 0:
			return rite_pose
		anim = 9
		t = _still_t
	elif mind == Mind.OBSERVE and look_up and _own_art(11):
		anim = 11
		t = _still_t
	elif dig_shown > 0.0 and _own_art(15):
		anim = 15
		t = _still_t
	elif mind == Mind.ASSIST and assist_fire != null and assist_full and not has_goal() \
			and _own_art(16):
		# At the fire's edge with a full bucket: the throw plays across the wait before the douse.
		anim = 16
		span = FireManager.ACT
		t = span - clampf(assist_wait, 0.0, span)
	elif acting >= 0 and state == State.WANDER and mind != Mind.PANIC and mind != Mind.FLEE \
			and not held_by_god() and _act_anim() >= 0:
		if acting == ACT:
			_act_shown = PeopleArt.act_frame(PeopleArt.act_of(_design(), act), facing, _life_t - _act_from if kept else minf(_still_t, _life_t - _act_from))
			return _act_shown << 7 | facing  # (he stands, to all who ask for his pose: his shadow, his outline)
		anim = _act_anim()
		t = _life_t - _act_from
		if not kept:  # (a kept one's shuffle does not begin the move again)
			t = minf(_still_t, t)
	else:
		var shown := _interact_anim()
		if shown >= 0:
			anim = shown
			t = _still_t
	if anim == 1 and not soldier:
		if with_cart == 1 and _own_art(CART_ANIM):
			anim = CART_ANIM
		_design()
		if walk_act != &"" and (mind == Mind.CALM or (mind == Mind.DUTY and walk_act == &"round")) and with_cart == 0 \
				and (burden < 0 or walk_act == &"tray") and PeopleArt.has_act(_design_name, walk_act, facing):  # (the tray is his load)
			var way := PeopleArt.act_of(_design_name, walk_act)
			_act_shown = PeopleArt.act_frame(way, facing, t * _legs(8) * PeopleArt.FPS_AT[1] / (way[6] as float))
			return _act_shown << 7 | 1 << 2 | facing
		t *= _legs(_design_info[4][anim * 4 + facing])
	var frame := int(t * PeopleArt.FPS_AT[anim])
	if span > 0.0:
		# The whole clip plays within the window it is shown for.
		_design()
		var n: int = _design_info[4][anim * 4 + facing]
		frame = mini(int(t / span * float(n)), n - 1)
	elif anim == SIT_ANIM:
		_design()
		frame = _sit_frame(t, _design_info[4][anim * 4 + facing])
	elif PeopleArt.ONCE_AT[anim]:
		_design()
		frame = mini(frame, _design_info[4][anim * 4 + facing] - 1)
	elif war_look >= 0 and anim <= 1:
		if war_look != _war_look_seen:
			_design()
		if _wears_look:
			return _soldier_frame(frame, anim, facing)
	return frame << 7 | anim << 2 | facing


## A soldier of the war with a look of his own, who stands or walks: standing he is never quite still (PeopleArt.stand_frame), and under arrows he covers himself; at the blade, or under a god's word, he does neither.
func _soldier_frame(frame: int, anim: int, facing: int) -> int:
	var held := mind == Mind.FIGHT or mind == Mind.COMPELLED
	if not held and _life_t < cover_until:
		return PeopleArt.Alive.COVER << 7 | facing if anim == 0 else frame << 7 | PeopleArt.UNDER_ARROWS << 2 | facing
	if anim == 0:
		frame = frame & 3 if held else PeopleArt.stand_frame(war_look, frame)
	elif war_fight and badly_hurt():
		anim = PeopleArt.LIMP
	return frame << 7 | anim << 2 | facing


func badly_hurt() -> bool:
	return health <= war_health * 0.5


## The moves (PeopleArt.ANIMS) in which nothing he carried is seen: he runs, falls, lies, fights.
const EMPTY_HANDED := [2, 3, 4, 5, 6, 7, 8, 12, 16]
## Sitting (PeopleArt.ANIMS): the frame half way down, the one he rests on, and the bite from there to the last, every so many seconds.
const SIT_ANIM := 25
## Walking behind a hand cart, both hands on its shafts (CartTraffic).
const CART_ANIM := 26
const SIT_DOWN := 0.22
const BITE_EVERY := 5.0


## The frame of one who has sat for `t` seconds, `n` in the clip: down, then still, with a bite now and then, each in their own time.
func _sit_frame(t: float, n: int) -> int:
	if t < SIT_DOWN or n < 3:
		return 0
	var since := fmod(t - SIT_DOWN + float(posmod(rng.seed, 89)) / 20.0, BITE_EVERY)
	var bite := int((since - 1.5) * PeopleArt.FPS_AT[SIT_ANIM])
	return 2 + bite if since >= 1.5 and bite < n - 2 else 1


## An arrow came down beside him (the war's looks only).
func cover(seconds: float) -> void:
	if war_look >= 0:
		cover_until = _life_t + seconds


## The talk or work this one shows standing (interaction art), or -1: a calm citizen arrived at a work stop is at his own trade
## where his design has it drawn (else he works, as at an errand stop), at a leisure stop talks; filling a bucket at the water works; a soldier standing at its post talks one loop
## every TALK_EVERY seconds (its phase from its seed, so a garrison does not move as one).
func _interact_anim() -> int:
	if mind == Mind.ASSIST and assist_at_water and not has_goal():
		return 14 if _own_art(14) else -1
	if mind == Mind.DUTY and chat_at != Vector2.INF and not soldier and not has_goal() and _flinch_left <= 0.0 and _own_art(13):
		return 13  # a fair goer talking in his group (fair life, 2026-11-20)
	if soldier:
		if talk_left > 0.0 and not _stride:
			return 13 if _own_art(13) else -1
		if mind != Mind.POST or hurrying or has_goal() or not _own_art(13):
			return -1
		var every := TALK_EVERY.x + (TALK_EVERY.y - TALK_EVERY.x) * float(posmod(rng.seed * 40503, 997)) / 996.0
		# Its pauses between shifts are short: it talks in those that fall in a TALK_WINDOW of every `every` seconds.
		return 13 if fmod(_life_t + float(posmod(rng.seed, 89)) / 10.0, every) < TALK_WINDOW else -1
	if mind != Mind.CALM or has_goal():
		return -1
	if last_place == RoutineManager.Place.WORK and _own_art(TRADE_ANIM) and _at_trade():
		return TRADE_ANIM
	if last_place == RoutineManager.Place.WORK or last_place == RoutineManager.Place.ERRAND:
		return 14 if _own_art(14) else -1
	if last_place == RoutineManager.Place.LEISURE:
		return 13 if _own_art(13) else -1
	return 13 if talking and _own_art(13) else -1


## The move of his own trade (PeopleArt.ANIMS): the farmer's hoe, the smith's hammer, the merchant's book.
const TRADE_ANIM := 20
## How far from a field's edge a farmer still hoes it, in units.
const FIELD_NEAR := 1.6
var _trade_for := Vector2.INF
var _trade := false


## Whether the trade his looks show is what he does where he works: not one who only wears another's looks (the watchman the bell keeper's, the Mayor a
## merchant's), and a farmer in a field, not at the mill. Asked every frame, worked out once a place.
func _at_trade() -> bool:
	if _trade_for == anchor:
		return _trade
	_trade_for = anchor
	var role: int = profile.role if profile != null else -1
	_trade = not role in [CitizenProfile.Role.WATCHMAN, CitizenProfile.Role.MAYOR, CitizenProfile.Role.NOBLE]
	if role == CitizenProfile.Role.FARMER:
		_trade = City.current().fields().any(func(r: Rect2) -> bool: return r.grow(FIELD_NEAR).has_point(anchor))
	return _trade


## The move asked of him, or the talk where his design has no art of it (a guard has no pray), or -1.
func _act_anim() -> int:
	if acting == ACT:
		return 0 if PeopleArt.has_act(_design(), act) else -1
	if _own_art(acting):
		return acting
	return 13 if _own_art(13) else -1


## Asks him to show the move `anim` (a place in PeopleArt.ANIMS), from its first frame; asked again for the one he shows,
## it goes on.
func act_on(anim: int) -> void:
	if acting == anim:
		return
	acting = anim
	act = &""
	_act_from = _life_t
	queue_redraw()


## Asks him to perform `name`, a move outside PeopleArt.ANIMS, from its first picture (`late`: so many seconds into it); asked again, he goes on with it.
## False: he is not drawn in it.
func perform(name: StringName, late := 0.0) -> bool:
	if acting == ACT and act == name:
		return true
	if not PeopleArt.has_act(_design(), name):
		return false
	acting = ACT
	act = name
	_act_from = _life_t - late
	queue_redraw()
	return true


## The scream, the start or the flinch it is in ends here (the aftermath: nobody cries out any more).
func fall_silent() -> void:
	_scream_left = 0.0
	_startle_left = 0.0
	_flinch_left = 0.0


func act_off() -> void:
	if acting < 0:
		return
	acting = -1
	act = &""
	queue_redraw()


## Draws him with his feet on the ground point `at`, turned to `face` (PeopleArt.Facing), while the rules have him where he
## really is: people who look at rest shuffle, and a kneeling one would slide on his knees. Asked every frame until let_go().
func keep_at(at: Vector2, face: int) -> void:
	kept = true
	homeward = false
	_lead = Vector2.ZERO  # none of the even walk's lag either, or he would still slide a little
	_run = Vector2.ZERO
	_short = Vector2.ZERO
	_cut_len = 0.0
	_carried = Vector2.ZERO
	lag = Vector2.ZERO
	elbow = Iso.ground_to_screen(at) - Iso.ground_to_screen(ground_pos)
	elbow_to = elbow
	elbow_moving = false
	elbow_face = face
	elbow_gaze = -1
	_sync_drawn()


## Draws them `px` (world pixels) beside where the rules have them, on the way round a house from its painted door (HouseDoors) or back from a
## chore (HouseChores): asked every frame until it is ZERO. A power that picks people counts them at their true place meanwhile (`homeward`).
func come_from(px: Vector2) -> void:
	elbow = px
	elbow_to = px
	elbow_moving = false
	homeward = px != Vector2.ZERO
	if px == Vector2.ZERO:
		elbow_face = -1
	_sync_drawn()


## The design they wear now, its dye with it (PeopleArt).
func design_worn() -> String:
	return _design()


## Grief is shown only: who kneels (`kept`) may be drawn a step from where the rules have him, and is so still on his way back
## from there (`homeward`): a power that picks people counts him at his true place both times.
func aim_ground() -> Vector2:
	return ground_pos if kept or homeward else seen_ground()


## He is kept no longer, and steps back to his true place as one who makes way does (ElbowRoom.glide()).
func let_go() -> void:
	if not kept:
		return
	kept = false
	elbow_face = -1
	elbow_to = Vector2.ZERO
	elbow_speed = ElbowRoom.over(-elbow, ElbowRoom.STEP)
	elbow_moving = elbow != Vector2.ZERO
	# A hair short of SETTLE: with the whole of it, elbow room would take him for one just arriving and leave him where he knelt.
	elbow_left = ElbowRoom.SETTLE - 0.01
	# A body must lie, and a flight or a fall start, where the rules have them: no step home for those, they are there now.
	if state != State.WANDER or is_down() or is_frozen():
		elbow = Vector2.ZERO
		elbow_to = Vector2.ZERO
		elbow_moving = false
		_sync_drawn()
	homeward = elbow != Vector2.ZERO


## Town Talk takes him into a conversation, drawn `shift_x` pixels aside. It asks for its own redraw: the shift across
## is in no art signature.
func talk_on(shift_x: float) -> void:
	talking = true
	draw_shift = Vector2(shift_x, 0.0)
	_sync_position()
	queue_redraw()


## Turns him, as drawn, to `toward`: a drawn place in world pixels (position + draw_shift), because two on one ground
## point have no direction between them. Nothing while he strides: his walk turns him.
func talk_face(toward: Vector2) -> void:
	if _stride:
		return
	var across := toward.x - (position.x + draw_shift.x)
	# Nobody to either side (the middle one of three): the side he has will do, but not his back to them.
	var face := _facing if across == 0.0 else (1 if across > 0.0 else -1)
	if face == _facing and not _back:
		return
	_facing = face
	_back = false
	queue_redraw()


## His conversation is over: drawn where he stands again, or still `shift_x` pixels aside while Town Talk walks him back.
func talk_off(shift_x := 0.0) -> void:
	talking = false
	draw_shift = Vector2(shift_x, 0.0)
	_sync_position()
	queue_redraw()


## _has_own_art(), its design table loaded first.
func _own_art(anim: int) -> bool:
	_design()
	return _has_own_art(anim)


## Praying (phase 2): on its knees by Voice of God's Kneel, or gathered by Divine Congregation (pose &"pray"), and its
## design has the pray.
func _prays() -> bool:
	return mind == Mind.COMPELLED and state != State.DEAD and (compel_pose == &"kneel" or compel_pose == &"pray") 		and _own_art(9)


## Whether this design has art of its own for the animation (ANIMS index), not its idle standing in (the manifest's
## `own` bitmask, written by tools/dev/make_people_atlas.py).
func _has_own_art(anim: int) -> bool:
	return (int(_design_info[5]) >> anim) & 1 == 1


## What colours the sprite now, as the colour to draw its silhouette in over it (alpha: how strongly): the way
## DummyEnemy._tint() colours the procedural body — a hit's flash, ice, gravity's void, a char, sickness (v0.07.1: the
## stage's colour, sick_color(), as strongly as _draw_citizen() lerps the clothes and skin to it).
func _sprite_tint() -> Color:
	if _flash > 0.0:
		if _kind == &"lightning" and int(_flash * 40.0) % 2 == 0:
			return Color(COL_LIGHTNING_FLASH, 1.0)
		return Color(1.0, 1.0, 1.0, 1.0)
	if is_frozen():
		return Color(COL_ICE, 0.6 * clampf(_frozen, 0.0, 1.0))
	if _kind == &"gravity" and state == State.DEAD:
		return Color(COL_VOID, _char * 0.8)
	if _kind == &"gone" and state == State.DEAD:
		return Color(gone_light, _char * 0.9)
	if _char > 0.0:
		return Color(COL_CHAR, _char * 0.85)
	if sick_left > 0.0 and state != State.DEAD:
		return Color(sick_color(), SICK_CLOTH)
	if scorched_left > 0.0 and state != State.DEAD:
		return Color(SCORCH_COLOR, SCORCH_STRENGTH * clampf(scorched_left / 2.0, 0.0, 1.0))
	return Color(0.0, 0.0, 0.0, 0.0)


## The atlas rect of frame `frame` of row `row` (anim index * 4 + facing) in a design's info table (`n` frames in the row; frames wrap).
static func _src_of(info: Array, row: int, frame: int, n: int) -> Rect2:
	var cell: Vector2 = info[3]
	return Rect2((info[0] as Vector2) + Vector2((frame % n) * cell.x, info[9][row] * cell.y), cell)


## The rect that puts a design's feet on `foot_at` (a design's info table).
static func _dst_of(info: Array, foot_at: Vector2) -> Rect2:
	return PeopleArt.dst(info, foot_at)


## The atlas rect `_draw_sprite` cuts for `design`'s animation `anim` (a PeopleArt.ANIMS index), `facing` (PeopleArt.Facing) and `frame`: a figure drawn
## without a Person (the war's rank layers) takes the very same rect.
static func sprite_src(design: String, anim: int, facing: int, frame: int) -> Rect2:
	var info := PeopleArt.info(design)
	var row := anim * 4 + facing
	return _src_of(info, row, frame, int(info[15][row]))


## Where `_draw_sprite` puts the sprite (lift 0, draw scale 1): its feet on `screen_foot`.
static func sprite_dst(design: String, screen_foot: Vector2) -> Rect2:
	return _dst_of(PeopleArt.info(design), screen_foot)


## How much of a design's cell, from its top and in the atlas's own pixels, is drawn of a figure cut at the waist (`info`: PeopleArt.info(), `taller`: PeopleArt.extra_height()): a war's rank layer cuts its kneeling men here too.
static func cut_height(info: Array, taller: int) -> float:
	return maxf((info[2] as Vector2).y - (SPRITE_WAIST + float(taller / 2)) / (info[7] as float), 1.0)


## The person drawn from the people atlas: the frame for what it does (_sprite_pose()) with its feet on its ground
## point, its white silhouette over it at the strength of whatever tints it, then the cough, the watchman's lantern,
## Discord's swirl and Mind Whisper's eye, placed for the sprite's taller body.
## The atlas and the default shader are every person's, so the whole crowd stays one draw batch.
func _draw_sprite(lift: int, top_only: int) -> void:
	# PeopleArt.frame_rect(), silhouette_rect() and foot(), from the design's cached table (PeopleArt.info()).
	_design()
	var code := _pose_drawn if _pose_drawn >= 0 else _sprite_pose_code()
	var row := (code >> 2 & 31) * 4 + (code & 3)
	var n: int = _design_info[15][row]
	var cell: Vector2 = _design_info[3]
	var off := Vector2(((code >> 7) % n) * cell.x, _design_info[9][row] * cell.y)
	var src := _src_of(_design_info, row, code >> 7, n)
	var sil := Rect2(_design_info[1] + off, cell)
	var foot: Vector2 = _design_info[2]
	var dst := _dst_of(_design_info, Vector2(0.0, lift))
	# A child in a grown-up's design (its own not in the atlas yet): smaller, its feet where they were.
	# Everyone else keeps _dst_of()'s own rect, the very one a rank layer draws (a second sum differs in its last digit).
	var own_scale := _own_scale()
	var sk := own_scale * (_design_info[7] as float)
	if own_scale != 1.0:
		dst = Rect2(Vector2(-foot.x * sk, -foot.y * sk + lift), src.size * sk)
	if top_only != 0:
		# The laser's cut: only what is above the waist slides off; DummyEnemy draws the legs left standing.
		var keep := cut_height(_design_info, _design_taller)
		src.size.y = keep
		sil.size.y = keep
		dst.size.y = keep * sk
	if _life_t < _blows_until and _lift <= 8.0:
		dst.position += (_reel_way * WarFight.given(_life_t - _reel_at)).round()
	var atlas: Texture2D = _design_info[6]
	drawn_atlas = atlas
	drawn_src = src
	drawn_dst = dst
	drawn_upright = state != State.DEAD and _lift <= 8.0
	var carry_bob := 0
	if carry_left > 0.0 and state != State.DEAD:
		carry_bob = 1 if sin(float((code >> 7) % n) / float(maxi(n, 1)) * TAU * 2.0) > 0.0 else 0  # (the plank rises and falls with the step of the walk clip)
		if _back:
			_draw_carry(lift, carry_bob)  # (walking away: the plank lies behind the shoulders, its ends past the body)
	# The guised (Corpse Guise) wear the walking dead's grey, as Death's zombies do (DeathParts.ZOMBIE_TINT), and the withering
	# its own (Withering.TINT); still one batch.
	var grey := _grey() if state != State.DEAD else 0
	# His load: before him as he comes toward us, behind him as he goes away, and beside his feet as he stands.
	var held := burden >= 0 and at_counter == null and state != State.DEAD and _lift <= 0.0 and not (code >> 2 & 31) in EMPTY_HANDED \
		and not (_act_shown >= 0 and (code >> 2 & 31) == 1)  # (the innkeeper, who carries his tray)
	var in_front := held and (code >> 2 & 31) == 1 and (code & 3) < PeopleArt.Facing.NE
	if held and not in_front:
		_draw_burden(code, lift)
	var skin := Withering.TINT if grey == 2 else (DeathParts.ZOMBIE_TINT if grey == 1 else Color.WHITE)
	if at_counter != null and is_instance_valid(at_counter) and state != State.DEAD:
		_draw_at_counter(skin)
		return
	if _act_shown >= 0:
		PeopleArt.draw_act(self, _design_info, PeopleArt.act_of(_design_name, walk_act if (code >> 2 & 31) == 1 else act), _act_shown, code & 3, Vector2(0.0, lift), sk, skin)
	else:
		draw_texture_rect_region(atlas, dst, src, skin, false, false)
		PeopleArt.draw_cloth(self, _design_info, row, (code >> 7) % n, dst, skin, src.size.y)
		if war_fight and badly_hurt() and top_only == 0:
			PeopleArt.draw_blood(self, _design_info, row, (code >> 7) % n, dst, skin)
	var tint := _sprite_tint()
	if tint.a > 0.01:
		draw_texture_rect_region(atlas, dst, sil, tint, false, false)
		if sick_left > 0.0 and is_equal_approx(tint.a, SICK_CLOTH) and (code & 3) < PeopleArt.Facing.NE and top_only == 0 and _lift <= 8.0:
			# His face, once more over the clothes' tint, up to the skin's strength.
			var tall := float(-SPRITE_CROWN.y - 1 + _design_taller) * own_scale / sk
			var high := floorf(foot.y - tall * SICK_FACE.y)
			var at := Vector2(floorf(foot.x) - float(SICK_FACE_WIDE.y if code & 3 == PeopleArt.Facing.SE else SICK_FACE_WIDE.x), high)
			var face := Vector2(float(SICK_FACE_WIDE.x + SICK_FACE_WIDE.y), ceilf(foot.y - tall * SICK_FACE.x) - high)
			draw_texture_rect_region(atlas, Rect2(dst.position + at * sk, face * sk), Rect2(sil.position + at, face),
				Color(tint, 1.0 - (1.0 - SICK_SKIN) / (1.0 - SICK_CLOTH)), false, false)
	if state == State.DEAD:
		return
	if in_front:
		_draw_burden(code, lift)
	if carry_left > 0.0 and not _back:
		_draw_carry(lift, carry_bob)  # (walking toward us: over the shoulder in front of the body)
	if crew_show_left > 0.0 and crew_phase >= 0.0 and crew_phase < WarRig.LOAD_LIFT and crew_anim == CREW_LOAD_ANIM and (code >> 2 & 31) == CREW_LOAD_ANIM:
		_draw_crew_stone(code, n, lift)
	if sick_left > 0.0:
		_px(2 if _facing > 0 else -3, -16 - int(_anim * 2.0) % 4 + lift - _design_taller, 1, 1, sick_color().lightened(0.35))
	if _is_watchman() and _act_shown < 0:
		# His lantern (v0.08), hanging from the leading hand beside the sprite: an iron cap over a 1x2 glow.
		var at := _sprite_lantern()
		_px(at.x, at.y + lift, 1, 1, COL_DARK)
		_px(at.x, at.y + 1 + lift, 1, 2, WATCH_LANTERN)
	elif _is_mayor():
		# His chain of office (v0.09) over the merchant standing in for him: 3 px across the chest, dipping in the middle.
		_px(SPRITE_CHAIN.x, SPRITE_CHAIN.y + lift, 3, 1, MAYOR_CHAIN)
		_px(SPRITE_CHAIN.x + 1, SPRITE_CHAIN.y + 1 + lift, 1, 1, MAYOR_CHAIN)
	elif _is_noble():
		_draw_crown(SPRITE_CROWN.x, SPRITE_CROWN.y + lift - _design_taller)
	if mind == Mind.CONFUSED:
		var turn := int(_anim * 3.0)
		for k in 4:
			var a := float((turn + k) % 8) * TAU / 8.0
			_px(roundi(cos(a) * 3.0), -22 + roundi(sin(a) * 1.0) + lift - _design_taller, 1, 1, COL_DISCORD)
	if mind == Mind.WHISPERED:
		# Mind Whisper's glyph (v0.08): a small gold eye over the head.
		_px(-1, -22 + lift - _design_taller, 3, 1, COL_WHISPER)
		_px(0, -23 + lift - _design_taller, 1, 3, COL_WHISPER)


## A plank on the shoulder (CW4 B3): 15 px long along his way, three rows (a light top edge, the wood, the dark under side) and a dark end each, in the war atlas's wood palette.
func _draw_carry(lift: int, bob: int) -> void:
	var slope := -0.2 if _back else 0.2
	for i in 15:
		var x := (i - 7) * _facing
		var y := lift - 12 + bob + roundi(float(i - 7) * slope)
		var end := i == 0 or i == 14
		_px(x, y - 1, 1, 1, Color("3a2818") if end else Color("a87c48"))
		_px(x, y, 1, 1, Color("3a2818") if end else Color("8a6238"))
		_px(x, y + 1, 1, 1, Color("3a2818"))


## The loose stone in a loader's two hands while his load clip plays (CW4 C3): the catapult's stone, placed by the clip's frame until it goes up into the cup (WarRig.LOAD_LIFT: the catapult draws it from
## there, WarCatapult.lifted_stone). `code` is the pose code of this draw, `n` the clip's frame count.
func _draw_crew_stone(code: int, n: int, lift: int) -> void:
	var left := (code & 3) == PeopleArt.Facing.SW or (code & 3) == PeopleArt.Facing.NW
	var stone := WarParts.stone("sw" if left else "se")
	if stone.is_empty():
		return
	var hand := WarRig.stone_hand((code >> 7) % n, n, (code & 3) >= PeopleArt.Facing.NE)
	var r: Rect2 = stone.rect
	var at := Vector2(-hand.x if left else hand.x, hand.y + float(lift)) - (stone.pivot as Vector2)
	draw_texture_rect_region(stone.tex, Rect2(at.round(), r.size), r, Color.WHITE, false, false)


## Townsfolk: bare head, tunic, no armour. Smaller than the soldiers so a crowd reads at a glance.
func _draw_citizen(lift: int, top_only: int) -> void:
	var running := is_running()
	var step := int(_anim * _walk_rate()) % 2 if state != State.DEAD and not is_frozen() and not is_stumbling() else 0
	if is_stumbling():
		lift += 2  # down on one knee
	var f := _facing
	var role := profile.role if profile != null else -1
	# The plague (v0.06) greens the skin and the clothes, going red as death nears (v0.07.1).
	var sick := sick_left > 0.0 and state != State.DEAD
	var tint := sick_color() if sick else Color.WHITE
	var skin := _skin.lerp(tint, SICK_SKIN) if sick else _skin
	var legs := CIT_LEGS.lerp(tint, SICK_CLOTH) if sick else CIT_LEGS
	if role == CitizenProfile.Role.CHILD:
		_draw_child(lift, top_only, step, running, skin, legs, tint, sick)
		return
	if role == CitizenProfile.Role.CLERGY or role == CitizenProfile.Role.MONK:
		# A robe to the ground (no legs showing), a gold stole down its front.
		var robe := CLERGY_ROBE.lerp(tint, SICK_CLOTH) if sick else CLERGY_ROBE
		if top_only == 0:
			_px(-3, -4 + lift, 6, 4, robe.darkened(0.14))
		_px(-3, -10 + lift, 6, 6, robe)
		_px(-3, -10 + lift, 6, 1, robe.lightened(0.2))
		_px(-1, -10 + lift, 1, 8, CLERGY_STOLE)
	else:
		var coat := KEEPER_COAT if role == CitizenProfile.Role.BELLKEEPER else (
			WATCH_CLOAK if role == CitizenProfile.Role.WATCHMAN else (
			MAYOR_ROBE if role == CitizenProfile.Role.MAYOR else (
			NOBLE_CAPE if role == CitizenProfile.Role.NOBLE else _tunic)))
		if sick:
			coat = coat.lerp(tint, SICK_CLOTH)
		if top_only == 0:
			_px(-2, -4 + lift, 2, 4 - step, legs)
			_px(1, -4 + lift, 2, 3 + step, legs)
		_px(-3, -10 + lift, 6, 6, coat)
		_px(-3, -10 + lift, 6, 1, coat.lightened(0.18))
		if role == CitizenProfile.Role.ENGINEER:
			_px(-2, -8 + lift, 4, 4, ENG_APRON)
		elif role == CitizenProfile.Role.BELLKEEPER:
			_px(1, -8 + lift, 1, 1, KEEPER_BADGE)
		elif role == CitizenProfile.Role.MAYOR:
			# The chain of office (v0.09): 3 px across the chest, dipping in the middle.
			_px(-1, -9 + lift, 3, 1, MAYOR_CHAIN)
			_px(0, -8 + lift, 1, 1, MAYOR_CHAIN)
	var arm_y := -12 if running else -9
	_px(-4, arm_y + lift, 1, 3, skin)
	_px(3, arm_y + lift, 1, 3, skin)
	_px(-2, -13 + lift, 4, 3, skin)
	if sick:
		# A cough: a green mote drifting up from the mouth with its steps.
		_px(2 if f > 0 else -3, -14 - int(_anim * 2.0) % 4 + lift, 1, 1, tint.lightened(0.35))
	if role == CitizenProfile.Role.ENGINEER:
		# A leather cap, and a hammer in the leading hand.
		_px(-2, -14 + lift, 4, 2, ENG_CAP)
		var hx := 4 if f > 0 else -5
		_px(hx, arm_y - 1 + lift, 1, 4, ENG_HAFT)
		_px(hx - 1, arm_y - 2 + lift, 3, 1, ENG_IRON)
	else:
		_px(-2, -13 + lift, 4, 1, _hair)
	if role == CitizenProfile.Role.NOBLE:
		_draw_crown(-1, -14 + lift)
	if role == CitizenProfile.Role.WATCHMAN and state != State.DEAD:
		# His lantern, hanging from the leading hand: an iron cap over a 1x2 glow.
		var lx := 3 if f > 0 else -4
		_px(lx, arm_y + 3 + lift, 1, 1, COL_DARK)
		_px(lx, arm_y + 4 + lift, 1, 2, WATCH_LANTERN)
	if state != State.DEAD or _char < 0.5:
		_px(0 if f > 0 else -1, -12 + lift, 1, 1, COL_DARK)
	if mind == Mind.FIGHT and state != State.DEAD:
		# Frenzy: the arms thrown up, a red eye.
		_px(-4, -15 + lift, 1, 2, skin)
		_px(3, -15 + lift, 1, 2, skin)
		_px(0 if f > 0 else -1, -12 + lift, 1, 1, Color("ff3030"))
	if mind == Mind.CONFUSED and _confused_swirl and state != State.DEAD:
		# Discord's swirl over the head: four violet motes turning with its steps.
		var turn := int(_anim * 3.0)
		for k in 4:
			var a := float((turn + k) % 8) * TAU / 8.0
			_px(roundi(cos(a) * 3.0), -17 + roundi(sin(a) * 1.0) + lift, 1, 1, COL_DISCORD)
	if mind == Mind.WHISPERED and state != State.DEAD:
		# Mind Whisper's glyph: a small gold eye over the head.
		_px(-1, -17 + lift, 3, 1, COL_WHISPER)
		_px(0, -18 + lift, 1, 3, COL_WHISPER)


## A child (Children), the procedural way: about three quarters of a grown-up's height (legs 3, tunic 4, head 3 against
## 4, 6 and 3), so the head is the bigger share of it.
func _draw_child(lift: int, top_only: int, step: int, running: bool, skin: Color, legs: Color, tint: Color,
		sick: bool) -> void:
	var f := _facing
	var coat := _tunic.lerp(tint, SICK_CLOTH) if sick else _tunic
	if top_only == 0:
		_px(-2, -3 + lift, 2, 3 - step, legs)
		_px(0, -3 + lift, 2, 2 + step, legs)
	_px(-2, -7 + lift, 4, 4, coat)
	_px(-2, -7 + lift, 4, 1, coat.lightened(0.18))
	var arm_y := -9 if running else -7
	_px(-3, arm_y + lift, 1, 2, skin)
	_px(2, arm_y + lift, 1, 2, skin)
	_px(-2, -10 + lift, 4, 3, skin)
	_px(-2, -10 + lift, 4, 1, _hair)
	if sick:
		_px(2 if f > 0 else -3, -11 - int(_anim * 2.0) % 4 + lift, 1, 1, tint.lightened(0.35))
	if state != State.DEAD or _char < 0.5:
		_px(0 if f > 0 else -1, -9 + lift, 1, 1, COL_DARK)
	if mind == Mind.FIGHT and state != State.DEAD:
		_px(-3, -12 + lift, 1, 2, skin)
		_px(2, -12 + lift, 1, 2, skin)
		_px(0 if f > 0 else -1, -9 + lift, 1, 1, Color("ff3030"))
	if mind == Mind.CONFUSED and _confused_swirl and state != State.DEAD:
		var turn := int(_anim * 3.0)
		for k in 4:
			var a := float((turn + k) % 8) * TAU / 8.0
			_px(roundi(cos(a) * 3.0), -14 + roundi(sin(a) * 1.0) + lift, 1, 1, COL_DISCORD)
	if mind == Mind.WHISPERED and state != State.DEAD:
		_px(-1, -14 + lift, 3, 1, COL_WHISPER)
		_px(0, -15 + lift, 1, 3, COL_WHISPER)


## Town guard: mail, royal blue tabard, helmet, spear and shield.
func _draw_soldier(lift: int, top_only: int) -> void:
	var step := int(_anim * _walk_rate()) % 2 if state != State.DEAD and not is_frozen() else 0
	var f := _facing
	# The plague (v0.07.1) colours a soldier too.
	var sick := sick_left > 0.0 and state != State.DEAD
	var tint := sick_color() if sick else Color.WHITE
	var mail := SOL_MAIL.lerp(tint, SICK_CLOTH) if sick else SOL_MAIL
	var skin := _skin.lerp(tint, SICK_SKIN) if sick else _skin
	if top_only == 0:
		_px(-3, -5 + lift, 2, 5 - step, SOL_HELM)
		_px(1, -5 + lift, 2, 4 + step, SOL_HELM)
	_px(-4, -11 + lift, 8, 6, mail)
	_px(-4, -11 + lift, 8, 1, SOL_MAIL_HI)
	var tabard := SOL_MARSHAL if corps == Corps.MARSHAL else (SOL_ESCORT if corps == Corps.ESCORT
		else (SOL_KNIGHT if corps == Corps.KNIGHT else SOL_TABARD))
	if tabard_tint.a > 0.0:
		tabard = tabard_tint  # a director's look for a soldier of no corps (the Cube's party)
	if sick:
		tabard = tabard.lerp(tint, SICK_CLOTH)
	_px(-2, -9 + lift, 4, 4, tabard)
	_px(-5, -10 + lift, 1, 3, skin)
	_px(4, -10 + lift, 1, 3, skin)
	_px(-3, -15 + lift, 6, 4, SOL_HELM)
	_px(-3, -15 + lift, 6, 1, SOL_MAIL_HI)
	if state != State.DEAD or _char < 0.5:
		_px(-1 if f > 0 else -2, -13 + lift, 3, 1, COL_DARK)
	# Spear in the leading hand, shield on the other arm.
	if corps == Corps.RESCUE:
		# A shovel, blade up over the shoulder.
		_px(5 * f, -14 + lift, 1, 9, SOL_HAFT)
		_px(5 * f - 1, -17 + lift, 3, 3, SOL_SHOVEL)
	else:
		_px(5 * f, -17 + lift, 1, 12, SOL_HAFT)
		_px(5 * f, -18 + lift, 1, 2, SOL_TIP)
	_px(-5 * f, -10 + lift, 2 * f, 5, SOL_SHIELD)
	_px(-4 * f, -8 + lift, 1, 1, SOL_GOLD)
	if sick:
		# A cough from under the helm.
		_px(2 if f > 0 else -3, -16 - int(_anim * 2.0) % 4 + lift, 1, 1, tint.lightened(0.35))


func _pose_signature() -> int:
	return (1 if is_running() else 0) + (2 if is_stumbling() else 0) + (4 if mind == Mind.CONFUSED and _confused_swirl else 0) \
		+ (5 if mind == Mind.WHISPERED else 0)


## DummyEnemy._art_signature(), folded ahead of time for a person on its feet with nothing lifting, freezing or
## flashing it: the same integer, so it redraws exactly when it did, for a fraction of the work. Every person
## on screen asks this every frame.
func _art_signature() -> int:
	if (SpriteArt._args_read and SpriteArt._enabled and PeopleArt._ready) or (SpriteArt.on() and PeopleArt.ready()):  # (the plain case without two calls a man a frame)
		return _sprite_signature()
	if statuses.has(&"burning") and state != State.DEAD:
		# Alight (Burning): the whole fold, and the flames' frame on top.
		return (super() + _mark_signature() * SIG_MARK) * (FLAME_FRAMES + 1) + 1 + _flame_frame()
	if state != State.WANDER or _lift != 0.0 or _frozen > 0.0 or _flash > 0.0:
		return super() + _mark_signature() * SIG_MARK
	var running := is_running()
	var rate: float
	if running:
		rate = 8.0 if soldier else 10.0
	else:
		rate = 5.0 if soldier else 6.0
	var walk := int(_anim * rate) % 2 * 2 + (1 if _facing > 0 else 0)
	# A confused citizen is never running, so 4 never adds to the others' 3: pose stays under the next term's 7. A
	# whispered one (v0.08) neither runs nor stumbles (whisper() stands it up), so 5 is free too.
	var pose := (1 if running else 0) + (2 if is_stumbling() else 0) + (4 if mind == Mind.CONFUSED else 0) \
		+ (5 if mind == Mind.WHISPERED else 0)
	# Sickness (v0.06) above the walk frames, by stage (v0.07.1), so the sprite redraws as it turns from green to red.
	return (walk + 4 * (sick_stage() if sick_left > 0.0 else 0)) * SIG_WALK + int(state) * SIG_STATE + (int(_draw_origin.y) + 64) * 7 + pose \
		+ _mark_signature() * SIG_MARK


## _art_signature() for the people sprites: the frame (_sprite_pose()) and everything drawn over or around it, so a
## person redraws exactly when its picture changes. Folded with multiplies, like the procedural one.
func _sprite_signature() -> int:
	if state == State.DEAD:
		return super._art_signature()
	if _life_t < _blows_until and _life_t >= _reel_at and _life_t < _reel_at + WarFight.REEL:
		var off := (_reel_way * WarFight.given(_life_t - _reel_at)).round()  # (he gives way, by whole pixels)
		return -2 - ((_sprite_pose_code() * 32 + int(off.x) + 16) * 32 + int(off.y) + 16)
	var code := _sprite_pose_code()
	var sig: int = (code >> 2 & 31) * 4 + (code & 3)
	sig = sig * 16 + (code >> 7) % 16
	if _lift == 0.0 and deck_h == 0.0 and _frozen <= 0.0 and _flash <= 0.0 and sick_left <= 0.0 and mind != Mind.CONFUSED \
			and scorched_left <= 0.0 and (statuses.is_empty() or not statuses.has(&"burning")):
		# The common case, nothing lifting, freezing, flashing, sickening or confusing it: the fold below with its
		# zero terms multiplied out ahead of time, the same integer (int arithmetic wraps the same either way).
		return ((sig * SIG_SPRITE_QUIET + int(state)) * 131 + int(_draw_origin.y) + 64) * SIG_SPRITE_OVERLAYS \
			+ (3 if mind == Mind.WHISPERED else 0) + (0 if statuses.is_empty() else _grey())
	sig = sig * 1024 + (int(_anim * 1.4 * 8.0) % 1024 if _lift > 8.0 else 0)
	sig = sig * 97 + int(round(_lift + deck_h))
	sig = sig * 97 + int(_frozen * 8.0)
	sig = sig * 97 + int(_flash * 40.0)
	sig = sig * 7 + int(state)
	sig = sig * 131 + int(_draw_origin.y) + 64
	# The overlays, each its own term: Discord's swirl, the cough, the sickness's stage (v0.07.1: its tint goes green
	# to red) and Mind Whisper's eye (v0.08). The watchman's lantern goes with the facing, already in.
	sig = sig * 9 + (1 + int(_anim * 3.0) % 8 if mind == Mind.CONFUSED else 0)
	sig = sig * 5 + (1 + int(_anim * 2.0) % 4 if sick_left > 0.0 else 0)
	sig = sig * (SICK_STAGES + 1) + sick_stage()
	sig = sig * 2 + (1 if mind == Mind.WHISPERED else 0)
	sig = sig * 3 + _grey()  # Corpse Guise's grey, or the withering's
	if scorched_left > 0.0:
		# Soot (ground fire) fades in steps; unscorched, the integer is the quiet fold's.
		sig = sig * 5 + int(clampf(scorched_left / 2.0, 0.0, 1.0) * 4.0) + 1
	if statuses.has(&"burning"):
		# Alight (Burning): the flames' frame on top; not alight, the integer is as it was.
		sig = sig * (FLAME_FRAMES + 1) + 1 + _flame_frame()
	return sig


## Where the watchman's lantern cap sits beside his sprite now (SPRITE_LANTERN, by facing), from his feet.
func _sprite_lantern() -> Vector2i:
	return Vector2i(SPRITE_LANTERN.x if _facing > 0 else -SPRITE_LANTERN.x - 1, SPRITE_LANTERN.y)


func _is_watchman() -> bool:
	return not soldier and profile != null and profile.role == CitizenProfile.Role.WATCHMAN


func _is_mayor() -> bool:
	return not soldier and profile != null and profile.role == CitizenProfile.Role.MAYOR


func _is_noble() -> bool:
	return not soldier and profile != null and profile.role == CitizenProfile.Role.NOBLE


## The Prince's gold crown (v0.09): a 5x1 band centred on x + 1, with three points over it a pixel apart, so they read
## as points and not a block (the band's left pixel is at x - 1, y).
func _draw_crown(x: int, y: int) -> void:
	_px(x - 1, y, 5, 1, NOBLE_CROWN)
	_px(x - 1, y - 1, 1, 1, NOBLE_CROWN)
	_px(x + 1, y - 1, 1, 1, NOBLE_CROWN)
	_px(x + 3, y - 1, 1, 1, NOBLE_CROWN)


func _walk_rate() -> float:
	if is_running():
		return 8.0 if soldier else 10.0
	return 5.0 if soldier else 6.0
