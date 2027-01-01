class_name Crowd
extends Node
## The people of Aldermere: 110 citizens who wander their street, panic, flee to the exits and queue at the
## gates, and 50 soldiers who hold their posts until the alarm or the first blow on the Citadel sends them to
## ring it. Everyone is an ordinary unit in EnemyField, so every effect kills, knocks, pulls, freezes and lifts
## them as it does the sandbox's troopers. Numbers are the spec's starting values (§3).

const BenchProf := preload("res://src/core/bench_prof.gd")

signal escaped(person: Person)
signal alarm_changed(value: float)
## The bell tolled a lie (The Bell Lies): at the tower.
signal bell_lied(at: Vector2)
signal rallied
## A loud power's danger has just landed (v0.11.2, spec §3.2): at its first impact, not at its cast. `points` are the danger's
## points (cast_points()). Directors that judge a cast as danger read this, not Rules.cast_made.
## `radius` is the danger's radius at the cast's ability level (on_cast()), so a director judges the number the town fled.
signal danger_landed(key: String, points: Array[Vector2], radius: float)
## A soldier duty has something to tell the player (a banner): its kind (GuardJobs.Kind), the text, and where it happened.
signal duty_event(kind: int, text: String, at: Vector2)
## A cast was seen by `witness` (Town Suspicion): `look` is its Suspicion look, `before` and `after` the town's Suspicion.state()
## around it (equal once the town knows).
signal sign_seen(witness: Person, look: StringName, before: StringName, after: StringName)

## What a lying bell takes off the alarm, and how long its hearers take heart (false_bell()).
const LIE_CALM := 8.0
const LIE_REASSURE := 8.0

## The town scale upgrade doubled the people along with the town (110 + 50 before).
const CITIZENS := 220
const SOLDIERS := 100
## A city dealing by district (_district_plan()) gives each district a household per this many of its citizens.
const HOUSEHOLD := 4
## Soldier posts: drilling in the yard, on the walls and gates, guarding the Citadel, patrolling in pairs.
const POST_YARD := 30
const POST_WALLS := 30
const POST_CITADEL := 20
const POST_PATROL := 20
## A city's own posting (CityDef.soldier_posts()): how far each post is spread, how near its point a wall patrol must be
## to have arrived, and how long it stands there before walking on to its loop's next point.
const CITY_POST_SPREAD := 0.25
const LOOP_REACH := 0.6
## How near his post a street beat man must be to have arrived (his first post is the pair's spread spot, not a beat point).
const BEAT_REACH := 1.0
## How long a beat man may spend on one leg before he takes the next point (ground that cannot be reached never strands him), and
## the seconds each beat adds to its pair's first pause.
const BEAT_LEG_LIMIT := 20.0
## How near his post a beat man counts as arrived though his goal is still set (a post on ground's edge is a jitter, not a reach).
const BEAT_ARRIVED := 0.3
const BEAT_FIRST_PAUSE := 0.35
## How far either side of a street's centre line the two men of a pair that joins a beat walk (join_beat()).
const BEAT_SIDE := 0.35
const LOOP_PAUSE := 2.0
## How many waypoints ahead a city's faced gate (CityDef.gate_outward()) looks for itself on a waiting person's path.
const GATE_AHEAD := 24
## A rescue squad's size (v0.07).
const RESCUE_SQUAD := 3
const ALARM_BUILDING := 2.0
const ALARM_KILL := 0.5
const ALARM_CITADEL_HIT := 10.0
## The staged alarm (AlarmManager) replaced v0.03's rally at 25 and town-wide flight at 50: the soldiers rally at
## City Emergency (alarm 25) and citizens evacuate at the Evacuation stage.
## At City Emergency this share of citizens (and every merchant: the market closes) goes home to regroup.
const REGROUP_SHARE := 0.3
## A household regrouping at home leaves together at the evacuation once every member still regrouping is home,
## or after HOUSEHOLD_WAIT seconds. Farmhouse households are numbered from FARM_FAMILY.
const HOUSEHOLD_WAIT := 20.0
const HOME_REACH := 1.2
const FARM_FAMILY := 10000
## A cast this close frightens a citizen; a collapse this close does too.
const PANIC_CAST := 7.0
## Alarm from events counts this share of its worth before the bell has rung (_hear_alarm()).
const UNWARNED_ALARM := 0.5
## The quiet powers (v0.05). Silent Doom's deaths go unseen unless someone stands within DOOM_WITNESS of one: then
## those near it panic, and the death counts like any other. Blight jams a gate for GATE_JAM seconds; it added
## BLIGHT_ALARM until the Veil rework (spec 11.1: no Veil power raises alarm), which nothing adds now.
const DOOM_WITNESS := 2.0
## witnesses_of()'s sight for a death: each man's own witness_reach() (DOOM_WITNESS, or a sweep man's WATCH_SIGHT, scaled at night).
const WITNESS_REACH := -1.0
const BLIGHT_ALARM := 1.0
const GATE_JAM := 30.0
## A Thornwall (v0.06) growing out of the street: this much alarm for a wall (its segments within THORN_WALL seconds
## of each other count once), and calm citizens within THORN_LOOK (times sight_scale_at()) stop to look at it.
const THORN_ALARM := 1.0
const THORN_WALL := 1.0
const THORN_LOOK := 3.0
## A fallen building: its danger's radius past the footprint's reach, and how far it is seen and heard.
const COLLAPSE_RADIUS := 1.0
const COLLAPSE_SIGHT := 4.0
## How far a sweep man (Person.watch_far) sees a power or a death: the day's reach, scaled by sight_scale at night.
const WATCH_SIGHT := 4.0
const COLLAPSE_SOUND := 6.0
const COLLAPSE_SECONDS := 3.0
## A frightened citizen's fright spreads to calm people within this, after SPREAD_DELAY seconds.
const SPREAD_REACH := 2.5
const SPREAD_DELAY := Vector2(0.5, 1.5)
## How often people walking into a lasting danger (a tornado, a fire) are checked for it.
const WATCH_HZ := 4.0
## One person through a gate this often. 0.6 s was the spec's starting value, calibrated against people who
## stalled at every path waypoint; once they really ran (milestone 5) 42 escaped in the first 34 s against a
## loss limit of 38. At 2 s the gates are the bottleneck the spec describes: crowds pile up in front of them.
const GATE_INTERVAL := 2.0
## The postern down to the dock (v0.05) is a narrow door: one person this often, about the boats' own pace -- by
## default; the profile sets it (ResponseProfile.postern_interval, v0.08.2).
const POSTERN_INTERVAL := 3.0
## How far beyond a gate's footprint its queue reaches, so people are held just before the arch as well.
const GATE_DOOR := 0.45
## A gate's waiting crowd: how far in front of the doorway it may reach, and how far apart two waiting people
## stand. People never collide, so without spots of their own a crowd of thirty stood on three pixels.
const QUEUE_REACH := 3.2
const QUEUE_SPACING := 0.34
## The waiting crowd forms this far inside the town from the doorway, where the wall does not hide it -- the
## camera looks from the south-east, and a 34-px wall covers about 2.1 units of ground behind it.
const QUEUE_DEPTH0 := 2.2
## Where the soldiers ring the Citadel.
const RING_RADIUS := 3.4
## A rallied soldier this far past RING_RADIUS still stands on the ring (v0.09.1): it garrisons the Citadel
## (Citadel.garrison) and is the reserve a dead marshal, escort or rescuer is replaced from (_refill()).
const RING_REACH := 1.0
## Voices: at most this many a second across the whole town, refilling steadily, so 160 people can never drown
## the powers. A cast is heard from at most VOICES_PER_CAST of the people it frightened, the nearest first.
const VOICE_BUDGET := 4.0
const VOICES_PER_CAST := 3

## The sound of a town running: a panic level that follows how many citizens are running -- none with nobody,
## full at BED_FULL -- easing at BED_EASE a second so it swells and fades instead of jumping. The Ambience plays the
## crowd's beds and cries by it (natural sound pass 3).
const BED_FULL := 40.0
const BED_EASE := 1.5

var citizens: Array[Person] = []
var soldiers: Array[Person] = []
## How many were spawned, so milestone 3's stability can measure losses against the starting town (children too).
## Crusade War: the ending of a won battle moves the armies itself (WarRout). The hidden are not stepped, and nobody is moved aside (ElbowRoom).
var ending_hold := false
## Cube Awaken: a mission may set a rule (Callable(person, want) -> Vector2) that turns "run away to `want`" into a point that can be reached
## (a maze's walls). Unset: flee_point() hands `want` back.
var flee_rule := Callable()
## Cube Awaken Task 9: a mission may set a rule (Callable(person, want) -> Vector2) for where a power puts or sends a person (Skylift's and
## Mirrorfold's landing, a whisper's walk, the law's set-back at its edge): a maze's walls make "want" a point that may be inside a wall or
## toward the tree. Unset: send_point() hands `want` back.
var send_rule := Callable()
var spawned_citizens := 0
## How many of them are children (Children; spawn_children()).
var spawned_children := 0
## Where calm citizens go next (v0.04); made by spawn().
var routine: RoutineManager
## The dangers people know of (v0.04 local awareness).
var threats := ThreatManager.new()
## The town's short memory (TimeTrail): where everyone stood and what they were doing, the last TimeTrail.KEEP seconds,
## for the powers that turn people back (Yesterday's Door). Written at the end of the crowd's frame; it changes nothing.
var trail := TimeTrail.new()
## A frightened citizen's fright reaches the calm people beside it after a moment: [due clock, person].
var _spreads: Array = []
var _watch_in := 0.0
## The town's alarm in stages (v0.04).
var alarms := AlarmManager.new()
## How strange the town finds the night (Town Suspicion): fed one sign per witnessed cast.
var suspicion := Suspicion.new()
## How long a witness's thought tag stays up (seconds).
const THOUGHT_SECONDS := 2.5
## What a calm witness says of each natural look (Town Suspicion); the state after the sign overrides it once the town is uneasy or knows.
const THOUGHT_CALM := {&"lightning": "JUST A STORM", &"storm": "JUST A STORM", &"fire": "FIRE!", &"quake": "EARTHQUAKE!",
	&"flood": "THE RIVER!", &"miasma": "BAD AIR", Suspicion.NOISE: "WHAT WAS THAT?"}
## The newest sign's witness, its words and colour, and the seconds left to show them.
var _thought_who: Person = null
var _thought_text := ""
var _thought_color := Color.WHITE
var _thought_left := 0.0
## True once keeper_due() has sent the bellkeeper (one call); cleared by clear().
var _keeper_sent := false
## Which way out each evacuee takes (v0.04); made by spawn().
var evac: EvacuationManager
## Fires and the citizens fighting them (v0.04 P1); made by setup().
var fires: FireManager
## The night's Civilization Traits (Mission sets it; Descent owns them): they scale a sign, a fire, and hear its events.
var traits: Array[CivTrait] = []
## The street piles a fallen building drops (soldier jobs).
var piles: PileManager
## Which ordinary guards are away on a job (fires; piles later), and the hooks by which a mission's director claims soldiers.
var guard_jobs: GuardJobs
## The Citadel guard (a duty of the board's): forms at rally().
var guard: CitadelGuard
## Corpse duty (a duty of the board's): a beat pair inspects a body, reports it and carries it off the street.
var corpses: CorpseDuty
## The cordon duty (soldier duties, slice c): two soldiers rope off a street beside a doused fire or a fall.
var cordon: CordonDuty
## The sweep duty (soldier duties, slice d): four soldiers go door to door through a district after a seen power or a Local Emergency.
var sweep: SweepDuty
## The gate check (soldier duties, slice e): the wall guards at a gate see through a guise or the god's hold on someone passing.
var gate_check: GateCheck
## The shelter escort (soldier duties, slice f): two soldiers lead a household waiting at home to a shelter with room.
var shelter_escort: ShelterEscort
## Places the wishes may not pick a person from (the Warning rework, spec 4: the quiet posts' rings): each Vector3(x, y, radius). Empty everywhere
## but the board Warning, whose director names them (MissionDirector.wish_keepout()) before the wishes are heard.
var wish_keepout: Array[Vector3] = []
## Each `func(p: Person) -> bool`: true when a director holds `p` (reserved, busy), so no job may take him.
var mission_holds: Array[Callable] = []
## Each `func() -> Array[Vector2]`: places a mission wants kept open (used from the piles).
var mission_points: Array[Callable] = []
## How ready the town is (v0.05): which responses it has and how strong. Mission sets it before spawn().
var profile := ResponseProfile.for_tier(ResponseProfile.DEFAULT)
## The Watchful Bell (god P3, MS §4, R12): every bell climb is this many times longer than the profile's `bell_climb` (the god's stolen gift
## sets 1.2 on a later night; Mission sets it from the def's gifts before spawn()). Exactly 1.0 otherwise, so `x * 1.0` leaves every
## climb, and every reference, as it was. The stand-in's ESCORT_CLIMB stacks on top; the Herald's descent is not a climb and never reads it.
var climb_scale := 1.0
## Plagues Stay Away (higher Awakens §5): sickness, curses and madness pass on this many times as often (their intervals are divided by
## it; chances and radii are not touched). Mission sets it before spawn(). Exactly 1.0 without the gift.
var spread_scale := 1.0
## Halcyon's Voice (higher Awakens §5): guards and clergy take fright from this many times as far and freeze this many times
## shorter (nerve_of()). Mission sets it before spawn(). Exactly 1.0 without the gift.
var panic_scale := 1.0
## How far the town sees (NightRules): every sight reach -- the calm turning to look at a cast's build-up, a collapse's sight, the
## witness of a quiet death, a guard spotting a body or the god's work -- is this many times its constant. NightRules.DAY_SIGHT by day
## (and on a CURRENT look, and wherever no mission set it); Mission sets NightRules.NIGHT_SCALE at NIGHT (NightRules.apply()), and
## Evernight darkens it to that for as long as it holds. Hearing never reads it.
var sight_scale := NightRules.DAY_SIGHT
## Sturdy buildings people take cover in (v0.04 P2); made by spawn().
var shelters: ShelterManager
var _stage_in := 0.0
## The Bell Tower and its bellkeeper (v0.05); made by spawn().
var bell: BellNetwork
## The clergy's Banishing Rite at the cathedral (v0.05); made by spawn().
var rite: BanishingRite
## The engineers from the workshop (v0.05); made by spawn().
var engineers: EngineerManager
## The river boats at the dock (v0.05); made by spawn().
var ferry: RiverFerry
## Pestilence's spread (v0.06); made by spawn().
var plague: PlagueManager
## Madness Bloom's madness (a Disorder status); made by spawn().
var madness: MadnessManager
## The town's dogs and cats (AnimalPack); made by spawn() when AnimalPack.enabled, else null.
var animals: AnimalPack
## The visitors from the other side walking the town now (Visitors.setup() adds a pack, its clear() takes it out), for
## the powers that move whoever walks a place (The Folded Ward).
var visitors: Array[Visitors] = []
## Decree's laws on places (LawZone; add_law()), stepped every frame after the people (step_laws()).
var laws: Array[LawZone] = []
## Voice of God's Silence: until this clock nobody can shout, pass a fright on, call for help or ring the bell.
var _hush_until := -INF
## Places hushed (Pale Reign): [{at, r, until}] -- nobody inside shouts or cries out, and a bell there makes no sound.
var _hushes: Array = []
## Until when the bell lies (bell_lies()), on the crowd's clock.
var _bell_lies_until := -INF
## Seconds left of time standing still (freeze()).
var _freeze_left := 0.0
## Where nothing is seen (veil()): [{at, r, until}] on the crowd's clock.
var _veils: Array = []
## What the town has been told a building is (mark_structure()): Structure -> [mark, until] on the crowd's clock.
var _struct_marks := {}
## The rule every door in town obeys (set_doors()): &"shut", &"open" or &"" for none, until _doors_until on the crowd's clock.
var _doors := &""
var _doors_until := -INF
## The soldiers' roles (v0.07); made by spawn().
var marshals: MarshalManager
## The patrols' escorts for the responders (v0.07); made by spawn().
var escorts: EscortManager
## The rescue squads and the people trapped under collapsed shelters (v0.07); made by spawn().
var rescue: RescueManager
## House Life: who lives where and who is inside each dwelling and shelter (HouseRegistry). Set by Town.attach_houses() at the end
## of spawn() in the DAY and NIGHT looks while HouseLife.on; null in CURRENT, with HouseLife off, and after clear().
var houses: HouseRegistry
## The carts in the streets (CartTraffic), or null. Drawing only.
var carts: CartTraffic
## What people do in the streets (StreetLife), or null. Drawing only.
var street: StreetLife
## The seed setup() was given, for managers that must not draw from the crowd's own rng (which would move everyone).
var _seed := 0
## Draw the town's responses: over the world (the bell's climb, the clergy's halos) and on the ground (the rite's
## ring, under the people and buildings).
var _drawer: Node2D
var _ground_drawer: Node2D
## Households waiting to leave together: family -> clock the evacuation found them.
var _households := {}
## Silent Doom's dead, judged for witnesses once all of a cast's victims have fallen (_settle_doom()).
## Each victim's own doom's dusk patch (own_dusk()), by the victim's instance id: passed over when his death is judged (_doom_witness()).
var _doom_dusk := {}
var _doomed: Array[Person] = []
## Blighted gates -> the clock they free themselves at.
var _jams := {}
## Gates held shut (v0.09, hold_gate()) -> the clock they let people through again.
var _held := {}
## Where the engineers work from, found by spawn() (v0.09: raise_profile() may appoint them later).
var _workshop := Vector2.INF
## When the last thorn wall's alarm was raised.
var _thorn_alarm_at := -INF
var spawned_soldiers := 0
var alarm := 0.0
var escaped_count := 0
var killed_citizens := 0
var killed_soldiers := 0
## The battlefield's Sfx; null in tests, which still count what would have played.
var sfx: Node
var voices_played := 0
var _voice_tokens := VOICE_BUDGET
## A death you can hear (v0.11.2): asked once for every body that falls, in _on_killed(). Pure; draws no number from any rng.
var deaths := DeathVoices.new()
## Blows and orders you can hear (natural sound pass 5). Pure; draws no number from any rng.
var soldier_voices := SoldierVoices.new()
var _bed_level := 0.0
## The town's whole dead (Death's powers raise and move them). Always on. Freed by clear()
## (null after it): a reader checks it.
var remains: Remains
## The withering (Withering, R36): laid by wither(), stepped after the remains, cleared with the town.
var withering: Withering
## The dusk ledger (the law of the Veil): made beside the remains, off until Rules.setup() finds a Veil power in the loadout
## (VeilRules.wants()); stepped after the withering, cleared with the town. Empty, it changes nothing.
var dusk: Dusk
## The thick mist of a dawn (DawnMist): Mission lays it once, over two quarters; null, no mist, at every other hour and wherever nobody laid it.
var mist: DawnMist
## A NIGHT mission (NightRules.apply() sets it): everywhere outdoors is dark for the Veil's powers (in_dark()). Sight at night is
## sight_scale's, not this flag's.
var night_mission := false
## Dread of the Dark (Veil): the live dreads, {"id", "at", "r", "until"} (dread(), dreaded()). Person._step_blocked() reads only
## whether it is empty, so the walk is unchanged with none.
var dreads: Array[Dictionary] = []
## Crusade War 4: the War Field's holes (WarHazards.deeper(from, to) -> bool): whether a step takes a walker from firm ground or a bridge's deck into a pit or a crack, or deeper into one. Only the
## War Field sets it; everywhere else it is empty and Person._step_blocked() never calls it.
var hole_check := Callable()
var _next_dread := 1
## Evernight's town-wide veil (veil_all()): ids of the _veils entries it laid.
var _next_veil_all := 1
## Blight's lasting footholds (Veil, ruling C3): the blighted buildings that hold lasting dusk, oldest first. Filled by Blight,
## read by Evernight's dawn; emptied with the crowd.
var footholds: Array[Structure] = []
## The kill kinds that take a person without a trace (Veil: The Swallowing Dark, Evernight, Dreamless on a sleeper, Shadow Play's
## soldiers): no voice, no incident, no alarm, no remain (take()).
const SILENT_KINDS: Array[StringName] = [&"void", &"night", &"dreamt", &"shade", &"edge"]
## Who a mission's director keeps alive (MissionDirector.keeps_alive, registered by its setup()): spared() asks them.
var mission_keeps: Array[Callable] = []
## Who a mission's director has the risen pass over (MissionDirector.spares_from_risen, registered by its setup()): risen_spared() asks them.
var mission_risen: Array[Callable] = []
## Who a mission's director counts as keeping watch beside the soldiers (MissionDirector.watches(), registered by its setup()): is_watch() asks.
var mission_watch: Array[Callable] = []
## The Veil's Pale Eye ledger (PaleEye.mark() makes it on first use); null until a level-5 twist eyes someone. Cleared with the town.
var pale_eye: PaleEye
## Silent Doom's victims whose witnesses a twist answers (answer_doom()): [victim, answer] pairs, forgotten when the settle has named them.
var _doom_answers: Array = []
## The burning (Burning: Ember on a person): laid by burn(), stepped after the town's orders (_advance()), cleared with the town.
var burning: Burning
## The trail fire (TrailFire: Ember's level 5 Fire Trail, short-lived burning ground that hurts who crosses it): null until the
## first is laid (trail_fires()), so a town that never lays one makes nothing for it and nothing in it moves; stepped after the
## burning (_advance()), cleared with the town.
var trail_fire: TrailFire
## The town's sound: its beds, the crowd's panic and the calls (natural sound passes 2 and 3).
var _ambience: Ambience
## Set by stop_bed(): once the mission is quitting, _update_bed() must not revive the bed even though the
## crowd (unlike the frozen pause) keeps processing for the few frames Battlefield.quit() waits out.
var _bed_stopped := false

var _field: EnemyField
var _env: EnvironmentField
var _town: Town
var _grid: WalkGrid
var _parent: Node2D
var _rng := RandomNumberGenerator.new()
## True while spawn() deals the people out: _spot_near() leaves points in pockets where they fall until _onto_streets().
var _spawning := false
## Gate -> the crowd clock time it may pass someone again.
var _gate_next := {}
## Gate -> its queue spots, nearest the doorway first. Built when the town is first asked about, per gate.
var _spots := {}
var _clock := 0.0
## Loud casts whose danger has not landed yet (v0.11.2): {at: crowd-clock seconds it lands, points, radius, reach, key}.
var _held_dangers: Array[Dictionary] = []
var _rallied := false
## Whether rally() ran (forgo_rally() sets _rallied alone: no guard formed).
var _called_up := false
var _fled_all := false
var _citadel_hit := false
## Seconds until EnemyField.purge() runs again (about once a second; mirrors the gate clock's pacing).
var _purge_in := 1.0
## The soldiers' post groups' sizes, in post order (yard, walls, Citadel, patrols): Aldermere's POST_* constants, or the
## city's own (CityDef.soldier_posts()), and whether it is the city's.
var post_counts: Array[int] = [POST_YARD, POST_WALLS, POST_CITADEL, POST_PATROL]
## One person through a gate this often: GATE_INTERVAL, or the city's (CityDef.gate_interval()), read at spawn().
var gate_interval := GATE_INTERVAL
## How many citizens the gates examined in the last frame, gate by gate (Task 14's test): only the fleeing and the
## passing are looked at.
var gate_visits := 0
var _city_posts := false
## The wall patrols walking their loops (CityDef.patrol_loops()): [soldier, the loop's points (walkable), the point it
## is walking to or standing at, its loop's index, when it reached that point (-1: not yet)].
var _loops: Array = []
## The street pairs walking their beats (CityDef.street_beats()), shaped as `_loops`' entries with the beat's index for the
## loop's, each man his own points (the beat's, moved by his spawn offset from the pair's post and kept between the beat's ends), then [5] when his current leg
## began, [6] the extra seconds of his first pause (0.35 a beat, so the pairs' path searches do not bunch) and [7] the index in
## this list of his pair's other man (-1: none): kept apart so loop_of() stays "walks a wall loop".
var _beats: Array = []
## Steps the people (see Ticker).
var _ticker: Ticker


## Steps the whole crowd from one node in the world, placed just before the first person: people do not process
## on their own (Person.ticked), so the engine makes one call a frame instead of one per person.
## Draws the town's responses over the world: the Bell Tower's climb and ring (BellNetwork.draw()) and the Banishing
## Rite's ring (BanishingRite.draw()).
class ResponseDrawer extends Node2D:
	var crowd: Crowd
	## Drawing on the ground, under the people (the rite's ring), rather than over everything.
	var ground := false

	func _draw() -> void:
		if crowd == null:
			return
		if crowd.bell != null and not ground:
			crowd.bell.draw(self)
		if crowd.rite != null:
			if ground:
				crowd.rite.draw_ground(self)
			else:
				crowd.rite.draw_over(self)
		if crowd.engineers != null and not ground:
			crowd.engineers.draw(self)
		if crowd.rescue != null and not ground:
			crowd.rescue.draw(self)
		if crowd.plague != null and ground:
			crowd.plague.draw_ground(self)
		if crowd.madness != null:
			if ground:
				crowd.madness.draw_ground(self)
			else:
				crowd.madness.draw_over(self)
		if crowd.guard_jobs != null:
			for kind in crowd.guard_jobs.duties:
				if ground:
					(crowd.guard_jobs.duties[kind] as Duty).draw_ground(self)
				else:
					(crowd.guard_jobs.duties[kind] as Duty).draw(self)

	## Whether anything is on show now.
	func showing() -> bool:
		return crowd != null and ((crowd.bell != null and (crowd.bell.state == BellNetwork.State.CLIMBING
			or crowd.bell.ring_show > 0.0)) or (crowd.rite != null and crowd.rite.glow > 0.0)
			or (crowd.engineers != null and crowd.engineers.working())
			or (crowd.rescue != null and not crowd.rescue.trapped.is_empty())
			or (crowd.plague != null and crowd.plague.any_in_open())
			or (crowd.madness != null and crowd.madness.any_in_open()) or _duty_showing())

	## Whether any soldier duty has something on show.
	func _duty_showing() -> bool:
		if crowd.guard_jobs == null:
			return false
		for kind in crowd.guard_jobs.duties:
			if (crowd.guard_jobs.duties[kind] as Duty).showing():
				return true
		return false


class Ticker extends Node:
	var crowd: Crowd

	func _process(delta: float) -> void:
		crowd.step_people(delta)


## The town walk grid (a read, for the policies).
func walk_grid() -> WalkGrid:
	return _grid


func setup(field: EnemyField, env: EnvironmentField, town: Town, grid: WalkGrid, parent: Node2D,
		seed_value: int) -> Crowd:
	_field = field
	_env = env
	_town = town
	_grid = grid
	_parent = parent
	_rng.seed = seed_value
	_seed = seed_value
	Person.offscreen_every = City.current().offscreen_every()
	env.structure_destroyed.connect(_on_structure_destroyed)
	env.structure_blighted.connect(_on_blighted)
	# A structure built or taken away (v0.06's thorns) may stand on a gate's queue: find the spots again.
	env.structure_added.connect(_on_structure_added)
	env.structure_removed.connect(func(_s: Structure) -> void: _spots.clear())
	alarms.stage_changed.connect(_on_stage)
	suspicion.off = City.current().pocket()  # no town to grow suspicious in a pocket
	suspicion.became_known.connect(func(_why: String) -> void: _send_keeper())
	sign_seen.connect(_on_sign_seen)
	fires = FireManager.new().setup(self, env, seed_value + 17)
	piles = PileManager.new().setup(self, env, grid)
	guard_jobs = GuardJobs.new().setup(self)
	# A pocket (the Cube) has no town duty: the board stays empty and the duty fields stay null. guard_jobs itself is always built (never
	# null); guard, corpses, cordon, sweep, gate_check and shelter_escort are null in a pocket, so a reader of those checks for null.
	if not City.current().pocket():
		guard = CitadelGuard.new().setup(guard_jobs, self) as CitadelGuard
		guard_jobs.add_duty(guard)
		corpses = CorpseDuty.new().setup(guard_jobs, self) as CorpseDuty
		guard_jobs.add_duty(corpses)
		cordon = CordonDuty.new().setup(guard_jobs, self) as CordonDuty
		guard_jobs.add_duty(cordon)
		sweep = SweepDuty.new().setup(guard_jobs, self) as SweepDuty
		guard_jobs.add_duty(sweep)
		gate_check = GateCheck.new().setup(guard_jobs, self) as GateCheck
		guard_jobs.add_duty(gate_check)
		shelter_escort = ShelterEscort.new().setup(guard_jobs, self) as ShelterEscort
		guard_jobs.add_duty(shelter_escort)
	remains = Remains.new().setup(field)
	parent.add_child(remains)
	withering = Withering.new(field)
	dusk = Dusk.new()
	parent.add_child(dusk)
	burning = Burning.new(self)
	field.enemy_killed.connect(_on_killed)
	field.enemy_struck.connect(_on_struck)
	if town.citadel != null:
		town.citadel.health_changed.connect(_on_citadel_health)
		town.citadel.fallen.connect(_on_citadel_fallen)
		town.citadel.garrison = ring_count  # (v0.09.1) the Citadel asks once per hit
	return self


## Where `p` should run when it wants to flee toward `want`: the flee rule's answer, else `want` itself.
func flee_point(p: Person, want: Vector2) -> Vector2:
	if flee_rule.is_valid():
		return flee_rule.call(p, want)
	return want


## Where a power that sets `p` down or sends him to `want` may put him: the send rule's answer, else `want` itself.
func send_point(p: Person, want: Vector2) -> Vector2:
	if send_rule.is_valid():
		return send_rule.call(p, want)
	return want


## Spawns the people: by default the city's numbers (CityDef.citizens(), soldiers(): Aldermere's CITIZENS and
## SOLDIERS). A city with spawn_roles() deals its citizens by district and job (_district_plan()); else by
## CitizenProfile.SHARES into every house.
func spawn(citizen_count := -1, soldier_count := -1) -> void:
	if citizen_count < 0:
		citizen_count = City.current().citizens()
	if soldier_count < 0:
		soldier_count = City.current().soldiers()
	alarms.regroup_seconds = profile.regroup_seconds  # God-Resistant evacuates sooner (v0.08.2)
	suspicion.wary = profile.wary
	if not profile.boats and is_instance_valid(_town.postern) and _town.postern.walkable:
		_town.bar_postern()
		_grid.refresh(_town.postern)
	var homes: Array[Structure] = []
	for s in _env.structures():
		if s.role == &"house":
			homes.append(s)
	_spawning = true
	var anchors := _snapped_anchors()
	var plan := _district_plan(City.current().spawn_roles(), citizen_count, anchors)
	var at_home := 0
	for i in citizen_count:
		var profile: CitizenProfile
		if not plan.is_empty():
			profile = _job_profile(plan[i], anchors)
		else:
			var home_i := at_home % maxi(homes.size(), 1)
			var home: Structure = homes[home_i] if not homes.is_empty() else null
			at_home += 1
			profile = _profile(i, citizen_count, home, anchors)
			profile.family = home_i
		# Each starts somewhere in its day: at home, at work or at a leisure spot.
		var starts: Array[Vector2] = [profile.home]
		if profile.works():
			starts.append(profile.work)
		for g in profile.leisure:
			starts.append(g)
		var at := _spot_near(starts[_rng.randi_range(0, starts.size() - 1)], 0.3)
		var p := _add_person(false, at)
		p.anchor = at
		p.profile = profile
		citizens.append(p)
	gate_interval = City.current().gate_interval()
	for spot in _soldier_posts(soldier_count):
		soldiers.append(_add_person(true, spot))
	_spawning = false
	_onto_streets(anchors)
	_assign_corps()
	_start_loops()
	var no_stalls: Array[Vector2] = []
	routine = RoutineManager.new().setup(self, _rng.randi(), anchors.get("stall", no_stalls))
	evac = EvacuationManager.new().setup(self, _grid, _town, _rng.randi())
	var keeper := _appoint_bellkeeper(anchors)
	bell = BellNetwork.new().setup(self, _env, keeper, keeper.profile.work if keeper != null else Vector2.INF)
	rite = BanishingRite.new().setup(self, _env, _grid)
	var workshop := City.current().landmark(&"workshop")
	_workshop = _nearest_of(anchors.get("craft", []), Vector2(workshop.get_center().x, workshop.end.y + 0.35))
	engineers = EngineerManager.new().setup(self, _env, _grid, _town, _appoint_engineers(_workshop), _workshop)
	ferry = RiverFerry.new().setup(self, _env, _grid, _field)
	plague = PlagueManager.new().setup(self, _field, _seed + 41)
	madness = MadnessManager.new().setup(self, _field, _seed + 43)
	marshals = MarshalManager.new().setup(self, _town, _grid)
	escorts = EscortManager.new().setup(self)
	rescue = RescueManager.new().setup(self, _field)
	if ferry.state != RiverFerry.State.ENDED:
		evac.add_boat_exit(ferry.board_at, ferry)
	if _drawer == null or not is_instance_valid(_drawer):
		_drawer = _response_drawer("ResponseDrawer", 60, false)
		_ground_drawer = _response_drawer("ResponseGround", -3, true)
	(_drawer as ResponseDrawer).crowd = self
	(_ground_drawer as ResponseDrawer).crowd = self
	piles.attach(_parent)
	shelters = ShelterManager.new().setup(self, _env, _field)
	for p in citizens:
		p.evac = evac
		p.shelters = shelters
	spawned_citizens = citizens.size()
	spawned_soldiers = soldiers.size()
	if _ticker == null:
		# Made after the people, so their instance ids (which stagger their timers) are what they always were, then
		# moved to just before the first of them: the crowd is stepped where its people used to be in the frame.
		_ticker = Ticker.new()
		_ticker.name = "CrowdTicker"
		_ticker.crowd = self
		_parent.add_child(_ticker)
		var first: Node = citizens[0] if not citizens.is_empty() else (soldiers[0] if not soldiers.is_empty() else null)
		if first != null and first.get_parent() == _parent:
			_parent.move_child(_ticker, first.get_index())
	# The children after everyone else, on their own rng (seed + Children.SEED_OFFSET): nobody before them moves.
	var pocket := City.current().pocket()
	if Children.enabled and not pocket:
		spawn_children(anchors)
	# Last of all, so nothing made before them is numbered differently; their own rng (seed + AnimalPack.SEED_OFFSET).
	if AnimalPack.enabled and animals == null and not pocket:
		animals = AnimalPack.new().setup(self, _grid, _parent, _seed)
		_parent.add_child(animals)
		animals.spawn()
	# House Life (DAY and NIGHT only): who lives where, read once everyone is here; it draws no number.
	if is_instance_valid(_town):
		_town.attach_houses(self)


## The town's children (Children): Children.count_for() the grown citizens spawned, each in a family that has grown-ups
## (the families in a stride through them, so they spread over the town), at its home with 1-3 places to play near it.
## Drawn on a generator of their own, after every other draw, so the grown-ups and everything else keep their numbers.
## Once only; spawn() calls it while Children.enabled (a dev stage may call it later). The new children's count.
func spawn_children(anchors := {}) -> int:
	if spawned_children > 0 or citizens.is_empty():
		return 0
	if anchors.is_empty():
		anchors = _snapped_anchors()
	var crng := RandomNumberGenerator.new()
	crng.seed = _seed + Children.SEED_OFFSET
	# Each family with a living grown-up at home, in the order its first member was spawned: [family, a member].
	var fams: Array = []
	var seen := {}
	for p in citizens:
		if not is_instance_valid(p) or p.profile == null or p.profile.family < 0 or p.profile.is_child():
			continue
		if not seen.has(p.profile.family):
			seen[p.profile.family] = fams.size()
			fams.append([p.profile.family, p])
	if fams.is_empty():
		return 0
	# A shuffle on the children's own rng (Array.shuffle() would draw from the global one).
	for i in range(fams.size() - 1, 0, -1):
		var j := crng.randi_range(0, i)
		var tmp: Variant = fams[i]
		fams[i] = fams[j]
		fams[j] = tmp
	var n := Children.count_for(citizens.size())
	var play_kinds: Array = Children.PLAY
	var any_play := false
	for k: String in play_kinds:
		any_play = any_play or not (anchors.get(k, []) as Array).is_empty()
	if not any_play:
		play_kinds = CitizenProfile.LEISURE
	var made: Array[Person] = []
	for c in n:
		var fam: Array = fams[c % fams.size()]
		var elder: Person = fam[1]
		var pr := CitizenProfile.new()
		pr.role = CitizenProfile.Role.CHILD
		pr.job = &"child"
		pr.family = fam[0]
		pr.home = elder.profile.home
		pr.district = elder.profile.district
		var h := pr.home
		var near: Array[Vector2] = []
		for k: String in play_kinds:
			near.append_array(anchors.get(k, []))
		near.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(h) < b.distance_squared_to(h))
		near = near.slice(0, Children.PLAY_NEAREST)
		for k in crng.randi_range(1, 3):
			if not near.is_empty():
				var g: Vector2 = near[crng.randi_range(0, near.size() - 1)]
				if not pr.leisure.has(g):
					pr.leisure.append(g)
		var at := _spot_near(h, Children.START_SPREAD, crng)
		var p := _add_person(false, at, crng)
		p.anchor = at
		p.profile = pr
		p.evac = evac
		p.shelters = shelters
		p.stay_left = crng.randf_range(0.0, 12.0)
		citizens.append(p)
		made.append(p)
	# Each child knows its family's grown-ups (Person.kin): whom it runs to when frightened.
	for p in made:
		for q in citizens:
			if is_instance_valid(q) and q.profile != null and not q.profile.is_child() and q.profile.family == p.profile.family:
				p.kin.append(q)
	spawned_children = made.size()
	spawned_citizens = citizens.size()
	return made.size()


## The children still in the roster (alive or not).
func children() -> Array[Person]:
	var out: Array[Person] = []
	for p in citizens:
		if is_instance_valid(p) and p.is_child():
			out.append(p)
	return out


## The drawer over the people (z 60), where short-lived effects such as the plague's puffs go; null before spawn().
func overlay() -> Node2D:
	return _drawer if is_instance_valid(_drawer) else null


func _response_drawer(label: String, z: int, on_ground: bool) -> ResponseDrawer:
	var d := ResponseDrawer.new()
	d.name = label
	d.z_index = z
	d.ground = on_ground
	_parent.add_child(d)
	return d


func _nearest(pts: Array[Vector2], to: Vector2) -> Vector2:
	var best := pts[0]
	for g in pts:
		if g.distance_squared_to(to) < best.distance_squared_to(to):
			best = g
	return best


## The city's anchors(), each point moved onto the nearest walkable cell.
func _snapped_anchors() -> Dictionary:
	var out := {}
	var raw := City.current().anchors()
	for k in raw:
		var pts: Array[Vector2] = []
		for g: Vector2 in raw[k]:
			var w := g if _grid.walkable(g) else _grid.nearest_walkable(g)
			if w != Vector2.INF:
				pts.append(w)
		out[k] = pts
	return out


## The `i`-th citizen's profile: its role (CitizenProfile.role_for()), its home in front of `home`, a workplace of
## its role's kinds, and 1-3 leisure spots among the nearest to home.
func _profile(i: int, n: int, home: Structure, anchors: Dictionary) -> CitizenProfile:
	var pr := CitizenProfile.new()
	pr.role = CitizenProfile.role_for(i, n)
	var h := home.center() if home != null else Vector2.ZERO
	# One exact point per house, so a household shares its home (spread 0: the point itself, or the nearest walkable).
	pr.home = _spot_near(h + Vector2(0.0, home.footprint.size.y * 0.5 + 0.35) if home != null else h, 0.0)
	if CitizenProfile.WORK.has(pr.role):
		var pool: Array[Vector2] = []
		for k: String in CitizenProfile.WORK[pr.role]:
			pool.append_array(anchors.get(k, []))
		if pr.role == CitizenProfile.Role.FARMER:
			# Farmers live out at the farmhouse nearest their field.
			if not pool.is_empty():
				pr.work = pool[_rng.randi_range(0, pool.size() - 1)]
				var barns: Array[Vector2] = anchors.get("barn", [])
				if not barns.is_empty():
					pr.home = _nearest(barns, pr.work)
					# A farmhouse's household (Crowd.spawn() gives townsfolk their house's index).
					pr.family = FARM_FAMILY + barns.find(pr.home)
				h = pr.home
		else:
			pool.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(h) < b.distance_squared_to(h))
			pool = pool.slice(0, CitizenProfile.WORK_NEAREST)
			if not pool.is_empty():
				pr.work = pool[_rng.randi_range(0, pool.size() - 1)]
	var near: Array[Vector2] = []
	for k: String in CitizenProfile.LEISURE:
		near.append_array(anchors.get(k, []))
	near.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(h) < b.distance_squared_to(h))
	near = near.slice(0, CitizenProfile.LEISURE_NEAREST)
	for k in _rng.randi_range(1, 3):
		if not near.is_empty():
			pr.leisure.append(near[_rng.randi_range(0, near.size() - 1)])
	return pr


## A city's citizens dealt by district and job (CityDef.spawn_roles()), `n` in all (each count scaled when `n` is not
## the city's total, the rounding carried so they sum to `n`): one [job, district, home point, family] per citizen,
## district by district. A district's households are its "home" anchors; one with fewer than a household per
## HOUSEHOLD citizens also takes its jobs' workplaces inside it (the monks' monastery), then the nearest homes beyond
## it. Empty when the city deals by shares.
func _district_plan(roles: Dictionary, n: int, anchors: Dictionary) -> Array:
	var out: Array = []
	var total := 0
	for d: StringName in roles:
		for job: StringName in roles[d]:
			total += int(roles[d][job])
	if total == 0 or n <= 0:
		return out
	var homes: Array[Vector2] = anchors.get("home", [] as Array[Vector2])
	var families := {}
	var seen := 0
	for d: StringName in roles:
		var area := City.current().landmark(d)
		var count := 0
		var jobs: Array = []
		for job: StringName in roles[d]:
			var before := roundi(float(seen) * n / total)
			seen += int(roles[d][job])
			var k := roundi(float(seen) * n / total) - before
			count += k
			for j in k:
				jobs.append(job)
		if jobs.is_empty():
			continue
		var pool: Array[Vector2] = []
		for g in homes:
			if area.has_point(g):
				pool.append(g)
		var want := ceili(float(count) / HOUSEHOLD)
		if pool.size() < want:
			for job: StringName in roles[d]:
				for kind: String in CitizenProfile.JOBS[job][1]:
					for g: Vector2 in anchors.get(kind, []):
						if area.has_point(g) and not pool.has(g):
							pool.append(g)
		if pool.size() < want:
			var rest: Array[Vector2] = []
			for g in homes:
				if not pool.has(g):
					rest.append(g)
			var c := area.get_center()
			rest.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(c) < b.distance_squared_to(c))
			pool.append_array(rest.slice(0, want - pool.size()))
		for i in jobs.size():
			var at := pool[i % pool.size()] if not pool.is_empty() else area.get_center()
			if not families.has(at):
				families[at] = families.size()
			out.append([jobs[i], d, at, families[at]])
	return out


## A citizen dealt by _district_plan() (`plan`: [job, district, home point, family]): its job's role, its home, a
## workplace among the WORK_NEAREST of its job's kinds nearest home, and its leisure: 1-3 of the LEISURE_NEAREST
## leisure spots nearest home, then the nearest point of each of its job's routine kinds.
func _job_profile(plan: Array, anchors: Dictionary) -> CitizenProfile:
	var pr := CitizenProfile.new()
	var job: Array = CitizenProfile.JOBS[plan[0]]
	pr.job = plan[0]
	pr.district = plan[1]
	pr.role = job[0]
	pr.family = plan[3]
	pr.home = _spot_near(plan[2], 0.0)
	var h := pr.home
	var by_home := func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(h) < b.distance_squared_to(h)
	var pool: Array[Vector2] = []
	for k: String in job[1]:
		pool.append_array(anchors.get(k, []))
	pool.sort_custom(by_home)
	pool = pool.slice(0, CitizenProfile.WORK_NEAREST)
	if not pool.is_empty():
		pr.work = pool[_rng.randi_range(0, pool.size() - 1)]
	var near: Array[Vector2] = []
	for k: String in CitizenProfile.LEISURE:
		near.append_array(anchors.get(k, []))
	near.sort_custom(by_home)
	near = near.slice(0, CitizenProfile.LEISURE_NEAREST)
	for k in _rng.randi_range(1, 3):
		if not near.is_empty():
			pr.leisure.append(near[_rng.randi_range(0, near.size() - 1)])
	for k: String in job[2]:
		var pts: Array[Vector2] = anchors.get(k, [] as Array[Vector2])
		if not pts.is_empty():
			pr.leisure.append(_nearest(pts, h))
	return pr


## Walkable ground within `spread` of `about`, or the nearest walkable point to it; once the people are spawned, either
## moved to the nearest ground with a route to the streets when it lies in a pocket the grid could not join
## (WalkGrid.on_streets()), drawing no more numbers for that. `rng` draws the spread (the crowd's own when null).
func _spot_near(about: Vector2, spread: float, rng: RandomNumberGenerator = null) -> Vector2:
	var r := rng if rng != null else _rng
	for attempt in 8:
		var candidate := about + Vector2(r.randf_range(-spread, spread), r.randf_range(-spread, spread))
		if _grid.walkable(candidate):
			return candidate if _spawning else _on_streets(candidate)
	var free := _grid.nearest_walkable(about)
	if free == Vector2.INF:
		return about
	return free if _spawning else _on_streets(free)


## The people just spawned and the city's `anchors` (as _snapped_anchors() made them), every point in a pocket the grid
## could not join moved to the nearest ground with a route to the streets: each citizen's home, work and leisure spots,
## each person's anchor (and where it stands, if there). Run once the spawn has dealt everyone out, so the spawn draws the
## same numbers as it always did and only the points in pockets move.
func _onto_streets(anchors: Dictionary) -> void:
	for k in anchors:
		var pts: Array[Vector2] = anchors[k]
		for i in pts.size():
			pts[i] = _on_streets(pts[i])
	for p: Person in citizens + soldiers:
		var a := _on_streets(p.anchor)
		if a != p.anchor:
			if p.ground_pos == p.anchor:
				p.ground_pos = a
				p._target = a
			p.anchor = a
		var pr := p.profile
		if pr == null:
			continue
		pr.home = _on_streets(pr.home)
		if pr.works():
			pr.work = _on_streets(pr.work)
		for i in pr.leisure.size():
			pr.leisure[i] = _on_streets(pr.leisure[i])


## `g`, or the nearest ground with a route to the streets when it lies in a pocket off them (`g` when there is none).
func _on_streets(g: Vector2) -> Vector2:
	if _grid.on_streets(g):
		return g
	var w := _grid.nearest_walkable(g, WalkGrid.SNAP_CELLS, true)
	return w if w != Vector2.INF else g


## `seeds` draws its rng's seed (the crowd's own when null: the children's is theirs, Children).
func _add_person(is_soldier: bool, at: Vector2, seeds: RandomNumberGenerator = null) -> Person:
	var p := Person.new()
	p.ticked = true
	p.stagger = citizens.size() + soldiers.size()
	p.rng.seed = (seeds if seeds != null else _rng).randi()
	_field.add(p)
	p.setup_person(is_soldier, at, _grid)
	p.env = _env
	p.field = _field
	p.crowd = self
	_parent.add_child(p)
	return p


## A soldier come mid-mission (v0.10 M3: Broken Lanterns' Lantern Knights), standing at `at` as its post: one of the
## town's soldiers from now on, after those spawned, with no corps until its caller gives it one.
## `seeds` draws his rng's seed in place of the crowd's own (the War Field's squads: no figure moves the crowd's stream).
func add_soldier(at: Vector2, seeds: RandomNumberGenerator = null) -> Person:
	var p := _add_person(true, at, seeds)
	p.post = at
	soldiers.append(p)
	return p


## A soldier made ahead of need (Crusade War 4: WarHost's pool), parked at once: whole and dressed as add_soldier() makes one, but in nobody's list until unpark(). `stagger_` is his turn among the
## crowd's throttled people (the crowd's size does not grow with the parked, so it cannot give him one).
func add_parked(seeds: RandomNumberGenerator, stagger_: int) -> Person:
	var p := Person.new()
	p.ticked = true
	p.stagger = stagger_
	p.rng.seed = seeds.randi()
	_field.add(p)
	p.setup_person(true, Vector2.ZERO, _grid)
	p.env = _env
	p.field = _field
	p.crowd = self
	p.visible = false
	_parent.add_child(p)
	park(p)
	return p


## `p` leaves the living town without dying: out of the crowd's lists and the field's, unseen and unstepped, so no system can iterate, count, harm or free him. Whoever parks him owns him (clear() does
## not free him) and gives him back with unpark(). For a figure with no job of the town's (a beat, a rescue): those keep lists of their own.
func park(p: Person) -> void:
	soldiers.erase(p)
	citizens.erase(p)
	_field.remove(p)
	p.parked = true
	p.visible = false
	p.set_process(false)


## A parked figure stands in the world again at `at`, the last of its lists. No walk brought him there: it counts as a warp.
func unpark(p: Person, at: Vector2) -> void:
	if p.soldier:
		soldiers.append(p)
	else:
		citizens.append(p)
	_field.add(p)
	p.parked = false
	p.visible = true
	p.set_process(not p.ticked)
	p.ground_pos = at
	p.warps += 1
	p._sync_position()


## The soldiers' roles (v0.07), from their posts (_soldier_posts() lays them out yard, walls, Citadel, patrols): the
## barracks yard's first profile.rescue_squads x RESCUE_SQUAD form the rescue squads, the walls' first
## profile.marshals_per_exit x ways out become marshals, and the patrols' first escort_cap() escort the responders. The
## Citadel's guard and anyone over the counts keep v0.06's ways (posts, investigations, the rally). Each remembers its
## post. The yard's last, on a city's drill spots, drill there (Person.drill_face).
func _assign_corps() -> void:
	var exits := _marshal_exits()
	var cap := escort_cap(profile)
	var yard := post_counts[0]
	var walls := post_counts[1]
	var patrols_from := post_counts[0] + post_counts[1] + post_counts[2]
	# A city's drill spots are its yard's last posts (CityDef.drill_spots()): those soldiers face their dummies.
	var drills: Array[Dictionary] = []
	if _city_posts:
		drills = City.current().drill_spots()
	var drill_from := yard - drills.size()
	for i in soldiers.size():
		var p := soldiers[i]
		p.post = p.anchor
		p.town_post = p.post
		p.post_group = 0 if i < yard else (1 if i < yard + walls else (2 if i < patrols_from else (3 if i < patrols_from + post_counts[3] else 0)))
		if i < yard:
			if i < profile.rescue_squads * RESCUE_SQUAD:
				p.corps = Person.Corps.RESCUE
			elif i >= drill_from:
				p.drill_face = drills[i - drill_from].face
		elif i < yard + walls:
			if i - yard < profile.marshals_per_exit * exits:
				p.corps = Person.Corps.MARSHAL
		elif i >= patrols_from:
			if i - patrols_from < cap:
				p.corps = Person.Corps.ESCORT


## How many ways out the marshals man: Aldermere's two gates (and the postern and the dock with the boats); a city
## with its own posting, every gate (and the dock with the boats).
func _marshal_exits() -> int:
	if _city_posts:
		return _town.gates.size() + (1 if profile.boats else 0)
	return 2 + (2 if profile.boats else 0)


## The wall patrols' loops (CityDef.patrol_loops()): the first patrols, in pairs from evenly spaced starts, each loop's
## points snapped to open ground.
func _start_loops() -> void:
	_loops.clear()
	_beats.clear()
	var i := post_counts[0] + post_counts[1] + post_counts[2]
	var loops := City.current().patrol_loops()
	for k in loops.size():
		var points: Array[Vector2] = []
		for g: Vector2 in loops[k].points:
			var w := _grid.nearest_walkable(g)
			points.append(w if w != Vector2.INF else g)
		var pairs := int(loops[k].walkers) / 2
		for pair in pairs:
			var at := CityDef.loop_start(pair, pairs, points.size())
			for m in 2:
				if i < soldiers.size():
					_loops.append([soldiers[i], points, at, k, -1.0])
					i += 1
	var beats := City.current().street_beats()
	for k in beats.size():
		var first := _beats.size()
		for m in 2:
			if i < soldiers.size():
				var off: Vector2 = soldiers[i].post - (beats[k].post as Vector2)
				var points := _beat_points(beats[k], off)
				soldiers[i].beat_index = k
				_beats.append([soldiers[i], points, int(beats[k].start), k, -1.0, _clock, BEAT_FIRST_PAUSE * k, -1])
				i += 1
		if _beats.size() - first == 2:
			_beats[first][7] = first + 1
			_beats[first + 1][7] = first


## One man's points on street beat `beat` (a CityDef.street_beats() entry): the beat's own, moved by `off` and kept between the beat's
## ends along its street, each snapped to open ground.
func _beat_points(beat: Dictionary, off: Vector2) -> Array[Vector2]:
	var points: Array[Vector2] = []
	var raw := Rect2(beat.points[0], Vector2.ZERO)
	for g: Vector2 in beat.points:
		raw = raw.expand(g)
	for g: Vector2 in beat.points:
		var at := g + off
		if raw.size.y >= raw.size.x:
			at.y = clampf(at.y, raw.position.y, raw.end.y)
		else:
			at.x = clampf(at.x, raw.position.x, raw.end.x)
		var w := _grid.nearest_walkable(at)
		points.append(w if w != Vector2.INF else at)
	return points


## A pair more on street beat `k` (CityDef.street_beats()), from point `start` of its loop, one man either side of the street (BEAT_SIDE):
## a town that doubles its patrols (Civilization Traits §5.2, Curfew) sends them from the barracks yard. They join the patrol group (post
## group 3), are posted at `start` and walk on as the beat's own pair does (_walk_loops()), each waiting for the other. Nothing for a beat
## the city lacks.
func join_beat(pair: Array[Person], k: int, start: int) -> void:
	var beats := City.current().street_beats()
	if k < 0 or k >= beats.size():
		return
	var raw := Rect2(beats[k].points[0], Vector2.ZERO)
	for g: Vector2 in beats[k].points:
		raw = raw.expand(g)
	var across := Vector2(BEAT_SIDE, 0.0) if raw.size.y >= raw.size.x else Vector2(0.0, BEAT_SIDE)
	var first := _beats.size()
	for m in pair.size():
		var p := pair[m]
		var points := _beat_points(beats[k], across * (-1.0 if m % 2 == 0 else 1.0))
		var at := posmod(start, points.size())
		p.post_group = 3
		p.beat_index = k
		p.post = points[at]
		p.town_post = p.post
		p.send_to_post(p.post)
		_beats.append([p, points, at, k, -1.0, _clock, BEAT_FIRST_PAUSE * k, -1])
	if _beats.size() - first == 2:
		_beats[first][7] = first + 1
		_beats[first + 1][7] = first


## Which street beat `p` walks (its index in CityDef.street_beats()), or -1.
func beat_of(p: Variant) -> int:
	for e in _beats:
		if e[0] == p:
			return e[3]
	return -1


## Which wall patrol loop `p` walks (its index in CityDef.patrol_loops()), or -1.
func loop_of(p: Person) -> int:
	for e in _loops:
		if e[0] == p:
			return e[3]
	return -1


## The wall patrols walk on: one at its point (and without a role, at its post, not looking at an incident, the town
## not rallied) stands LOOP_PAUSE, then makes for the loop's next point, which becomes its post.
func _walk_loops() -> void:
	_walk_list(_loops, LOOP_REACH, false)
	_walk_list(_beats, BEAT_REACH, true)


## One list of walkers (`_loops` or `_beats`) walks on. The call-up stops the wall loops, not the beats; a beat man somebody
## re-posted (a director's stationed man) or a mission names is left alone.
func _walk_list(list: Array, reach: float, beats: bool) -> void:
	for e in list:
		if not is_instance_valid(e[0]):
			continue
		var p: Person = e[0]
		if not p.is_alive() or (_rallied and not beats) or p.corps != Person.Corps.NONE or p.mind != Person.Mind.POST \
				or guard_jobs.on_job(p) or p.post_held or (beats and (not p.on_beat() or held_by_mission(p))):  # (a wall loop never walks on a man the board Warning holds at a post)
			if beats:
				e[4] = -1.0
				e[5] = _clock
			continue
		var stale: bool = beats and _clock - float(e[5]) > BEAT_LEG_LIMIT
		if p.has_goal() and not stale and not (beats and p.ground_pos.distance_to(p.post) <= BEAT_ARRIVED):
			if beats:
				e[4] = -1.0
			continue
		var points: Array[Vector2] = e[1]
		var go := stale
		if not stale:
			var here: Vector2 = p.post if beats else points[e[2]]
			if p.ground_pos.distance_to(here) > reach:
				e[4] = -1.0
			elif float(e[4]) < 0.0:
				e[4] = _clock + (float(e[6]) if beats else 0.0)
				if beats:
					e[6] = 0.0
			else:
				go = _clock - float(e[4]) >= LOOP_PAUSE and (not beats or _mate_ready(e))
		if go:
			e[2] = (int(e[2]) + 1) % points.size()
			e[4] = -1.0
			if beats:
				e[5] = _clock
			p.post = points[e[2]]
			p.town_post = p.post
			p.send_to_post(p.post)


## Whether a beat man's pair mate lets him move on: he is gone from the beat (dead, on a job, stationed, held), or stands at the
## same point and has paused his full time, or is already a step ahead. A mate still a step behind is waited for, so a pair walks together.
func _mate_ready(e: Array) -> bool:
	if int(e[7]) < 0:
		return true
	var m: Array = _beats[e[7]]
	if not is_instance_valid(m[0]):
		return true  # the mate's body is freed: a typed assignment of it would be a runtime error
	var q: Person = m[0]
	if not q.is_alive() or not q.on_beat() or guard_jobs.on_job(q) or held_by_mission(q):
		return true
	var n: int = (e[1] as Array).size()
	var ahead := posmod(int(m[2]) - int(e[2]), n)
	if ahead == 0:
		return float(m[4]) >= 0.0 and _clock - float(m[4]) >= LOOP_PAUSE
	return ahead <= n - ahead


## How many escorts a town keeps (v0.09.1: by need): escorts_per_duty for each duty EscortManager can give them -- the
## bell, the rite and each engineer team the profile has. The other patrols keep no role, and rally.
static func escort_cap(pr: ResponseProfile) -> int:
	return pr.escorts_per_duty * ((1 if pr.bell else 0) + (1 if pr.rite else 0) + pr.engineer_teams)


## The spec's posting: the yard, the wall towers and gates, the Citadel, and street patrols in pairs. A city with its own
## posting (CityDef.soldier_posts()) lays out its groups instead (_city_soldier_posts()).
func _soldier_posts(count: int) -> Array[Vector2]:
	var groups := City.current().soldier_posts()
	_city_posts = not groups.is_empty()
	if _city_posts:
		return _city_soldier_posts(groups, count)
	post_counts = [POST_YARD, POST_WALLS, POST_CITADEL, POST_PATROL]
	var out: Array[Vector2] = []
	for i in POST_YARD:
		out.append(_spot_near(City.current().landmark(&"barracks_yard").get_center(), 1.4))
	var guard_spots: Array[Vector2] = []
	for s in _env.structures():
		if s.role == &"tower" or s.role == &"gate":
			guard_spots.append(s.center())
	for i in POST_WALLS:
		var about: Vector2 = guard_spots[i % maxi(guard_spots.size(), 1)] if not guard_spots.is_empty() else Vector2.ZERO
		out.append(_spot_near(about, 1.2))
	for i in POST_CITADEL:
		var a := TAU * float(i) / float(POST_CITADEL)
		out.append(_spot_near(City.current().citadel_origin() + Vector2(cos(a), sin(a)) * RING_RADIUS, 0.8))
	# Pairs walk the streets inside the walls; their posts are points spread along each street's centre line.
	var streets: Array[Rect2] = []
	var town := City.current().town()
	for road: Rect2 in City.current().roads():
		if town.encloses(road):
			streets.append(road)
	# A city with no street inside its walls has no patrols (their posts go to the barracks yard below).
	for i in (POST_PATROL if not streets.is_empty() else 0):
		var road := streets[(i / 2) % streets.size()]
		var along := (float((i / 2) / streets.size()) + 0.5) / ceilf(float(POST_PATROL / 2) / streets.size())
		var point := Vector2(road.get_center().x, lerpf(road.position.y, road.end.y, along)) if road.size.y > road.size.x \
			else Vector2(lerpf(road.position.x, road.end.x, along), road.get_center().y)
		out.append(_spot_near(point, 0.8))
	while out.size() > count:
		out.pop_back()
	while out.size() < count:
		out.append(_spot_near(City.current().landmark(&"barracks_yard").get_center(), 1.4))
	return out


## A city's own posting, its groups in post order (yard, walls, Citadel, patrols), each post spread a little; cut short
## or filled up in the barracks yard to `count`, as Aldermere's is.
func _city_soldier_posts(groups: Dictionary, count: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	post_counts = []
	for k: String in ["yard", "walls", "citadel", "patrol"]:
		var list: Array = groups.get(k, [])
		post_counts.append(list.size())
		for g: Vector2 in list:
			out.append(_spot_near(g, CITY_POST_SPREAD))
	while out.size() > count:
		out.pop_back()
	while out.size() < count:
		out.append(_spot_near(City.current().landmark(&"barracks_yard").get_center(), 1.4))
	return out


## How loud the panic bed should be, 0 to 1, for this many running citizens.
static func bed_level_for(running: int) -> float:
	return clampf(float(running) / BED_FULL, 0.0, 1.0)


## How much the town is panicking, 0 to 1: the panic bed's own level (the ambience dips under it).
func panic_level() -> float:
	return _bed_level


## The mission paused (or the results are up over it): hold the bed where it is.
func pause_bed(paused: bool) -> void:
	if _ambience != null:
		_ambience.pause(paused)


## Silence the bed outright (the mission is quitting): unlike pause_bed(), nothing resumes it -- the crowd keeps
## processing for the few frames Battlefield.quit() waits out, and without this latch a still-running citizen
## would have _update_bed() call play() right back. Battlefield.quit() stops its own Sfx pool and waits out the
## audio thread before it exits -- the bed is not in that pool, so it needs to be stopped before that wait, or
## a bed still playing at process exit leaks its audio playback.
func stop_bed() -> void:
	_bed_stopped = true
	if _ambience != null:
		_ambience.stop()


func alive_citizens() -> int:
	return _alive(citizens)


func alive_soldiers() -> int:
	return _alive(soldiers)


func _alive(list: Array[Person]) -> int:
	var n := 0
	for p in list:
		if is_instance_valid(p) and p.is_alive():
			n += 1
	return n


func _process(delta: float) -> void:
	advance(delta)


## One frame of every person, citizens then soldiers: the order they were spawned, which was the order the engine
## processed them in when each processed itself.
func step_people(delta: float) -> void:
	# While time stands still (freeze()) the living do not move or think; the dead still fall.
	var still := is_frozen()
	var t0 := BenchProf.begin()
	for p in citizens:
		if is_instance_valid(p) and not p.inside and not (still and p.is_alive()):
			p.frame(delta)
	for p in soldiers:
		if is_instance_valid(p) and not (still and p.is_alive()) and not (ending_hold and not p.visible):
			p.frame(delta)
	BenchProf.add(&"people", t0)
	if not laws.is_empty():
		step_laws(delta)


## A law on a place holds from now (Decree; LawZone) until its seconds run out, it is lifted (remove_law()) or `holder`
## (the effect that laid it; null for none) goes: freed, it holds no more, and leaving the tree it is lifted at once.
func add_law(z: LawZone, holder: Node = null) -> void:
	if z == null or laws.has(z):
		return
	z.hold_by(holder)
	laws.append(z)
	if holder != null and is_instance_valid(holder):
		holder.tree_exiting.connect(remove_law.bind(z), CONNECT_ONE_SHOT)


## The law is lifted: it holds no more, and lets go of everyone it held. Any other law on the same ground still holds.
func remove_law(z: LawZone) -> void:
	if z == null:
		return
	laws.erase(z)
	z.lift()


## The crowd's own clock, seconds (Person.struck_at reads it).
func clock() -> float:
	return _clock


## Whether `p` (a person or a visitor; null or a freed body: false) stands where a law of `kind` holds now. Indoors or
## not: the one asking decides what an indoor person makes of it.
func in_law(p: Variant, kind: StringName) -> bool:
	# Bad Counsel (Disorder, level 5): a person carries a law with them for a while (Person.carried_laws); a visitor never does.
	if is_instance_valid(p) and p is Person and float((p as Person).carried_laws.get(kind, 0.0)) > 0.0:
		return true
	return law_of(p, kind) != null


## The first law of `kind` holding now where `p` (a person or a visitor) stands, or null (as in_law()).
func law_of(p: Variant, kind: StringName) -> LawZone:
	if laws.is_empty() or not is_instance_valid(p):
		return null
	return law_at(p.ground_pos, kind)


## The first law of `kind` holding now at `g`, or null (a building's middle, where its door is barred; where a fall is seen).
func law_at(g: Vector2, kind: StringName) -> LawZone:
	for z in laws:
		if z.alive() and z.holds(kind) and z.contains(g):
			return z
	return null


## How far `p` sees toward `at`, at most `reach`: under Decree's NO SIGHT (LawZone.SIGHT_CAP) no farther than its cap, when
## he or `at` stands where it holds. `reach` itself at once with no law laid. Every guard's sight and every witness's reach
## asks here (MissionDirector._sees, EscortDirector._seen_by, LawMark's hunt, Person's fight pick).
func sight(p: Variant, at: Vector2, reach: float) -> float:
	if laws.is_empty() or reach <= LawZone.SIGHT_CAP:
		return reach
	if law_at(at, LawZone.NO_SIGHT) != null or (is_instance_valid(p) and law_at(p.ground_pos, LawZone.NO_SIGHT) != null):
		return LawZone.SIGHT_CAP
	return reach


## Whether Decree's NO ARMS (LawZone) bars a guard's blow or seizure between `by` and `p`: either stands where it holds.
## False at once with no law laid. Asked by Person's blow, EscortDirector._seen_by and the Harvest's guard.
func disarmed(by: Variant, p: Variant) -> bool:
	return not laws.is_empty() and (law_of(by, LawZone.NO_ARMS) != null or law_of(p, LawZone.NO_ARMS) != null)


## One frame of every law on a place (step_people() calls it after the people move; tests may call it directly): time
## runs, the ended are dropped, and NO LEAVING holds its own. Who stands about the laws is taken once for all of them.
func step_laws(delta: float) -> void:
	var near := Rect2()
	var holding := false
	_drop_ended_laws()
	for z in laws:
		if z.holds_people() and not z.stepped_by_holder:
			near = near.merge(z.bounds()) if holding else z.bounds()
			holding = true
	var people: Array = []
	var beasts: Array = []
	if holding:
		people = _field.in_rect(near)
		_beasts_in(near, beasts)
	for z in laws:
		if not z.stepped_by_holder:
			z.step(delta, people, beasts)
	_drop_ended_laws()


## One frame of a law its holder steps on its own clock (LawZone.stepped_by_holder): who stands about it is taken for
## it alone, then it steps as step_laws() would step it.
func step_law(z: LawZone, delta: float) -> void:
	var people: Array = []
	var beasts: Array = []
	if z.holds_people() and z.alive():
		var near := z.bounds()
		people = _field.in_rect(near)
		_beasts_in(near, beasts)
	z.step(delta, people, beasts)


## Whether `p` is cornered by the dead: any visitor pack's undead holds him in reach (Visitors.corners(), R30). A status of
## the crowd's, whatever power sent them.
func cornered(p: Person) -> bool:
	for pack: Visitors in visitors:
		if pack.corners(p):
			return true
	return false


## The living visitors standing in `near`, added to `out`.
func _beasts_in(near: Rect2, out: Array) -> void:
	for pack: Visitors in visitors:
		for a in pack.living():
			if near.has_point(a.ground_pos):
				out.append(a)


## Every law whose time has run out, or whose effect is gone, is lifted.
func _drop_ended_laws() -> void:
	for i in range(laws.size() - 1, -1, -1):
		if not laws[i].alive():
			var z := laws[i]
			laws.remove_at(i)
			z.lift()


## Gate queues, escapes and the crowd clock. Runs from _process; tests call it directly.
func advance(delta: float) -> void:
	if _freeze_left > 0.0:
		_freeze_left -= delta
		return
	var t0 := BenchProf.begin()
	_advance(delta)
	BenchProf.add(&"crowd", t0)


func _advance(delta: float) -> void:
	_clock += delta
	suspicion.advance(delta)
	# The town's one call is spent once the bell has left idle by any route during an emergency (as the first Local Emergency was).
	if not _keeper_sent and bell != null and bell.state != BellNetwork.State.IDLE and alarms.stage >= AlarmManager.Stage.LOCAL_EMERGENCY:
		_keeper_sent = true
	_thought_left = maxf(0.0, _thought_left - delta)
	if remains != null:
		remains.step(delta)
	if withering != null:
		withering.step(delta)
	if dusk != null:
		dusk.step(delta)
	if not dreads.is_empty():
		_prune_dreads()  # (Veil) a spent dread is let go, so the walk's check is free again
	threats.step(delta)
	_land_held()
	_spread_fright()
	_watch_in -= delta
	if _watch_in <= 0.0:
		_watch_in = 1.0 / WATCH_HZ
		_watch_threats()
	if routine != null:
		var t_routine := BenchProf.begin()
		routine.step(delta)
		BenchProf.add(&"routine", t_routine)
	if evac != null:
		var t_evac := BenchProf.begin()
		evac.step(delta)
		BenchProf.add(&"evac", t_evac)
	var t_fires := BenchProf.begin()
	fires.step(delta)
	BenchProf.add(&"fires", t_fires)
	guard_jobs.step(delta)
	if shelters != null:
		shelters.step(delta)
	_stage_in -= delta
	if _stage_in <= 0.0:
		_stage_in = 0.5
		alarms.update(alarm, threats.active_count(), _clock)
	if bell != null:
		bell.step(delta)
	if rite != null:
		rite.step(delta)
	if engineers != null:
		engineers.step(delta)
	if ferry != null:
		ferry.step(delta)
	if plague != null:
		plague.step(delta)
	if madness != null:
		madness.step(delta)
	if marshals != null:
		marshals.step(delta)
	if escorts != null:
		escorts.step(delta)
	if rescue != null:
		rescue.step(delta)
	piles.step(delta)
	# After the town's orders (a rescue squad's recall, the marshals, the escorts): a burning man any of them sent off this
	# frame is running again before his feet move (Burning._keep_running()).
	if burning != null:
		burning.step(delta)
	if trail_fire != null:
		trail_fire.step(delta)
	if is_instance_valid(_drawer):
		# Redrawn while something shows, and once more as it stops, to clear it.
		var showing := (_drawer as ResponseDrawer).showing()
		if showing or _drawer.get_meta("shown", false):
			_drawer.set_meta("shown", showing)
			_drawer.queue_redraw()
			if is_instance_valid(_ground_drawer):
				_ground_drawer.queue_redraw()
	_settle_doom()
	_free_jams()
	_tend_households()
	if not _loops.is_empty() or not _beats.is_empty():
		var t_loops := BenchProf.begin()
		_walk_loops()
		BenchProf.add(&"loops", t_loops)
	var t_gates := BenchProf.begin()
	_gates()
	BenchProf.add(&"gates", t_gates)
	_escapes()
	_prune_soldiers()
	_voice_tokens = minf(VOICE_BUDGET, _voice_tokens + VOICE_BUDGET * delta)
	deaths.step(delta)
	_purge_in -= delta
	if _purge_in <= 0.0:
		_purge_in = 1.0
		_field.purge()
	_update_bed(delta)
	var t_trail := BenchProf.begin()
	trail.step(delta, citizens, soldiers)
	BenchProf.add(&"trail", t_trail)


## Rows fanned out in front of a gate's doorway on the town side, starting QUEUE_DEPTH0 in (beyond the wall's
## own shadow) and nearest that point first, walkable only. The crowd widens as it backs into the town, the way
## a real one does.
func queue_spots(gate: Structure) -> Array[Vector2]:
	if _spots.has(gate):
		return _spots[gate]
	var out_dir := outward_of(gate)
	var side := Vector2(-out_dir.y, out_dir.x)
	var face := gate.center() - out_dir * (absf(gate.footprint.size.dot(out_dir)) * 0.5 + GATE_DOOR)
	# Built as one continuous path, nearest row first and snaking left-right-left row to row (not always left
	# to right) -- not re-sorted by plain distance to face, which would let a row's far edge sort ahead of the
	# next row's near centre and zig-zag between the two sides of a single row. _gates() advances the whole
	# waiting crowd by one array index at a time as people are let through, so a neighbour in the fan has to be
	# a neighbour in this array too (in both directions, row to row as well as within one), or the person
	# handed that index has to cross the row -- or jump from one edge of the fan clear over to the other -- to
	# reach it.
	var spots: Array[Vector2] = []
	var row := 0
	var depth := QUEUE_DEPTH0
	while depth <= QUEUE_DEPTH0 + QUEUE_REACH:
		var half := 1.2 + depth * 0.6
		var count := int(half * 2.0 / QUEUE_SPACING) + 1
		var stagger := QUEUE_SPACING * 0.5 if row % 2 == 1 else 0.0
		var order := range(count) if row % 2 == 0 else range(count - 1, -1, -1)
		for i in order:
			var spot := face - out_dir * depth + side * (-half + stagger + QUEUE_SPACING * float(i))
			if _grid == null or _grid.walkable(spot):
				spots.append(spot)
		row += 1
		depth += QUEUE_SPACING * 0.87
	_spots[gate] = spots
	return spots


## The way out through a gate: straight across the wall it stands in, away from the town. (Its centre's direction
## from the town's middle only works for a gate in the middle of its wall; the Side Gate is not.)
static func outward_of(gate: Structure) -> Vector2:
	var o := City.current().gate_outward(gate.footprint)
	if o != Vector2.INF:
		return o  # a city whose gates face their own way (the capital's two rings)
	var c := gate.center()
	if absf(c.x) > absf(c.y):
		return Vector2(signf(c.x), 0.0)
	return Vector2(0.0, signf(c.y))


## How many people are waiting at a gate right now.
func waiting_at(gate: Structure) -> int:
	var n := 0
	var spots := queue_spots(gate)
	for p in citizens:
		if is_instance_valid(p) and p.queue_spot != Vector2.INF and spots.has(p.queue_spot):
			n += 1
	return n


func _gates() -> void:
	# Only the fleeing and those a gate has let through matter to any gate (Task 14): found once a frame, in the
	# citizens' order, so every gate below sees them as it saw them in the whole list -- a calm town's gates look at
	# nobody. Nothing a gate does makes anyone flee or pass but the fleeing, so the list holds for every gate.
	var moving: Array[Person] = []
	for p in citizens:
		if is_instance_valid(p) and (p.passing_gate != null or p.mind == Person.Mind.FLEE):
			moving.append(p)
	gate_visits = 0
	var shut := doors_shut()  # every door shut (Every Door): no gate lets anyone through
	for gate in _town.gates:
		if not is_instance_valid(gate) or gate.destroyed:
			_release_all(gate)
			continue  # rubble is no bottleneck
		if not gate.walkable:
			continue  # a barred postern
		var centre := gate.center()
		var outward := outward_of(gate)
		# A city whose gates face their own way (CityDef.gate_outward()) has gates close together: each holds only those
		# whose way out runs through it (_heading_through()).
		var faced := City.current().gate_outward(gate.footprint) != Vector2.INF
		var spots := queue_spots(gate)
		var face := centre - outward * (absf(gate.footprint.size.dot(outward)) * 0.5 + GATE_DOOR)
		# Each person this gate has released keeps its own pass until it is through (more than a third of the
		# way past the doorway's centre line), dead, no longer fleeing, or has wandered off -- unlike the old
		# single shared pass, several can be on their way out at once, so a slow one never looks like a jam.
		for p in moving:
			if p.passing_gate != gate:
				continue
			var rel := p.ground_pos - centre
			if rel.dot(outward) > 0.3 or not p.is_alive() or p.mind != Person.Mind.FLEE \
					or p.ground_pos.distance_to(face) > QUEUE_DEPTH0 + QUEUE_REACH + 2.0:
				p.passing_gate = null
		# The waiting crowd: fleeing, in front of the doorway, not yet released.
		var crowd_here: Array[Person] = []
		for p in moving:
			gate_visits += 1
			if not p.is_alive() or p.mind != Person.Mind.FLEE or p.passing_gate == gate:
				continue
			var rel := p.ground_pos - centre
			var in_front := rel.dot(outward) <= 0.0 \
				and p.ground_pos.distance_to(face) <= QUEUE_DEPTH0 + QUEUE_REACH + 0.5
			if in_front and faced and not _heading_through(p, gate, spots):
				in_front = false
			if in_front and p.roads_bent():
				in_front = false  # its way out leads elsewhere (Person.bend_roads()): no place in this crowd
			if in_front:
				crowd_here.append(p)
			elif spots.has(p.queue_spot):
				p.release_from_queue()  # it left this gate's crowd (thrown clear, or through)
		if crowd_here.is_empty():
			continue
		# Order by who joined the queue first, not by distance: a distance sort every tick re-ranked people as
		# they walked (two people converging from the same direction kept overtaking each other in "distance
		# to face", so the gate kept swapping which spot each of them was walking to, and neither ever
		# arrived). Arrival order does not have that problem, and unlike ordering by the spot each person
		# already holds, it also is not upset by queue_spots()'s own distance sort, which zig-zags between the
		# two sides of a row rather than running left to right -- two neighbours could hold spots on opposite
		# sides of the same row and, ordered by spot index, swap them outright the next time the queue shuffled
		# forward. A newcomer with no turn yet falls in after everyone already waiting, nearest the face first.
		crowd_here.sort_custom(func(a: Person, b: Person) -> bool:
			if a.queue_since < 0.0 and b.queue_since < 0.0:
				return a.ground_pos.distance_squared_to(face) < b.ground_pos.distance_squared_to(face)
			if a.queue_since < 0.0 or b.queue_since < 0.0:
				return b.queue_since < 0.0
			if not is_equal_approx(a.queue_since, b.queue_since):
				return a.queue_since < b.queue_since
			# Joined in the same tick (a burst of newcomers gets one queue_since between them): break the tie
			# by spawn order (stagger_key), which never changes, rather than leaving it to sort_custom's own stability --
			# that let two same-tick joiners flip order the next time the queue's composition changed.
			return a.stagger_key() < b.stagger_key())
		# The gate opens on the clock alone: each passer now keeps its own pass, so there is no "previous
		# passer must be gone" condition to also satisfy, only the interval -- and that alone still limits the
		# gate to one release per GATE_INTERVAL.
		var first := 0
		# A blighted gate is jammed (v0.05), a held one too (v0.09), every gate while the doors are shut (Every Door):
		# its crowd waits, nobody passes.
		if _clock >= float(_gate_next.get(gate, -1.0)) and not gate.blighted \
				and _clock >= float(_held.get(gate, -1.0)) and not shut:
			var interval := profile.postern_interval if gate.art_tag == &"postern" else gate_interval
			# Marshals at the mouth (v0.07) let them through faster.
			_gate_next[gate] = _clock + interval / (marshals.speed_at(face) if marshals != null else 1.0)
			crowd_here[0].release_from_queue()
			crowd_here[0].passing_gate = gate
			if gate_check != null:
				gate_check.note_release(crowd_here[0], gate)  # looked at after the loop: the queue is as without checkers
			first = 1
		for i in range(first, crowd_here.size()):
			var slot := i - first
			var p: Person = crowd_here[i]
			if p.queue_since < 0.0:
				p.queue_since = _clock
			p.queue_spot = spots[mini(slot, spots.size() - 1)]
	if gate_check != null:
		gate_check.apply_pending()


## Whether `p` is on its way through `gate`: the gate lies within GATE_AHEAD waypoints of its path. While it has no
## path (planning anew), it keeps the place it holds in this gate's crowd, if any.
func _heading_through(p: Person, gate: Structure, spots: Array[Vector2]) -> bool:
	if not p.has_goal():
		return p.queue_spot != Vector2.INF and spots.has(p.queue_spot)
	if BenchProf.on:
		BenchProf.count(&"heading_checks")
	return p.path_crosses(gate.footprint.grow(GATE_DOOR), GATE_AHEAD)


## A gate that fell lets its whole crowd go, waiting or already walking through it.
func _release_all(gate: Structure) -> void:
	# Untyped: a gate that fell before anyone queued at it has no spots yet, and the [] default is an untyped Array.
	var spots: Array = _spots.get(gate, [])
	for p in citizens:
		if not is_instance_valid(p):
			continue
		if spots.has(p.queue_spot):
			p.release_from_queue()
		if p.passing_gate == gate:
			p.passing_gate = null


## Someone got away other than on foot through an exit: carried off by the river boats (RiverFerry, which has
## already taken it out of the field).
func escape(p: Person) -> void:
	escaped_count += 1
	escaped.emit(p)
	citizens.erase(p)
	p.queue_free()


func _escapes() -> void:
	# Rebuilt rather than erased in place: a citizen DummyEnemy frees itself when its death fade ends, and
	# Array.erase() on an already-freed object raises a TypedArray validation error instead of removing it.
	var remaining: Array[Person] = []
	var shut := doors_shut()  # every door shut (Every Door): nobody leaves the town by any way out
	for p in citizens:
		if not is_instance_valid(p):
			continue
		if not shut and p.is_alive() and p.has_escaped():
			escaped_count += 1
			escaped.emit(p)
			_field.remove(p)
			p.queue_free()
			continue
		remaining.append(p)
	citizens = remaining


## Drop freed soldiers from the roster, the same way _escapes() prunes citizens -- never Array.erase() a freed
## object, that raises a typed-array error. A dead-but-not-yet-freed corpse stays here; rally() filters those.
func _prune_soldiers() -> void:
	var remaining: Array[Person] = []
	for p in soldiers:
		if is_instance_valid(p):
			remaining.append(p)
	soldiers = remaining


func _update_bed(delta: float) -> void:
	if _bed_stopped:
		return  # the mission quit; nothing revives the bed after that, even a citizen still running
	var running := 0
	for p in citizens:
		if is_instance_valid(p) and p.is_alive() and (p.mind == Person.Mind.PANIC or p.mind == Person.Mind.FLEE):
			running += 1
	_bed_level = move_toward(_bed_level, bed_level_for(running), BED_EASE * delta)
	if sfx == null or DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	if _ambience == null:
		_ambience = Ambience.new().setup(self)
		_ambience.name = "Ambience"
		add_child(_ambience)


## One voice from `p`, if the budget allows it.
func _voice(p: Person, cue: StringName) -> void:
	if is_hushed() or is_hushed_at(p.ground_pos):
		return
	if not p.statuses.is_empty() and (p.is_shadow() or p.is_dreaded()):
		return  # (Veil) a shadow says nothing; the dreaded cannot shout
	if _voice_tokens < 1.0:
		return
	_voice_tokens -= 1.0
	voices_played += 1
	if sfx != null:
		sfx.play(cue, p.ground_pos)


## A few of the people just frightened near `at` cry out, nearest first.
func _yelp(frightened: Array[Person], at: Vector2) -> void:
	frightened.sort_custom(func(a: Person, b: Person) -> bool:
		return a.ground_pos.distance_squared_to(at) < b.ground_pos.distance_squared_to(at))
	for i in mini(frightened.size(), VOICES_PER_CAST):
		_voice(frightened[i], &"cit_yelp")


## A cast of power `key` was made (v0.04; v0.11.2: a loud power's danger is held until its impact, PowerBook.IMPACT, and the
## calm who see the build-up look at it; below, what the impact does): it registers a threat (PowerBook.REACH), and the people it reaches react
## by how near they are -- inside its area plus Person.THREAT_MARGIN they run clear of it, within sight or earshot
## they stop and look, beyond that nobody notices. A lane power (`dir` set, `length` above zero) is a threat along
## its whole lane: a tsunami's far end runs through streets the player never pressed on. `scale` widens the danger with the
## cast (Smite's Gathered Storm: SmiteFx.grow_of(), Targeting._on_cast_made()).
func on_cast(ground: Vector2, dir := Vector2.ZERO, length := 0.0, key := "", level := 1, scale := 1.0) -> void:
	if is_veiled(ground):
		return  # cast where nothing is seen (Unseen Hour): no look, no danger, no unease
	suspicion.excuse(PowerBook.look(key))  # a natural-looking cast excuses its kinds of death, seen or not
	var size := Suspicion.size_of(level, scale)  # how much the town makes of it (Suspicion Calm)
	if PowerBook.is_quiet(key):
		# Nothing for the town to see (v0.05): Silent Doom and Blight report their own effects. A quiet power may still
		# unsettle it a little (its book entry's "alarm": a congregation forming, a bloom of madness).
		var unease := float(PowerBook.get_power(key).get("alarm", 0.0))
		if unease > 0.0:
			add_alarm(unease)
		var quiet_look := PowerBook.look(key)
		if quiet_look != Suspicion.NONE:
			_sign([ground] as Array[Vector2], Suspicion.QUIET_SIGN_SIGHT, quiet_look, 1.0, size)
		return
	var reach: Array = PowerBook.REACH.get(key, PowerBook.REACH_DEFAULT)
	var radius := _cast_radius(key, level) * scale
	var points := cast_points(ground, dir, length, radius)
	var impact := PowerBook.impact(key)
	if impact <= 0.0:
		_land(key, points, radius, reach, ground, size)  # a key with no impact (a scripted test's "", the sandbox) lands at once
		return
	# (v0.11.2, spec §3.2) A loud power's danger counts from its first impact: the cast only holds it, and the calm people
	# who can see the build-up stop and look at it.
	_held_dangers.append({"at": _clock + impact, "points": points, "radius": radius, "reach": reach, "key": key,
		"ground": ground, "size": size})
	_look(points, float(reach[0]))


## Danger held for the impact (on_cast()): how many casts are still building up.
func held_count() -> int:
	return _held_dangers.size()


## Lets go of every held danger (v0.11.2): an act that ends before the impact never frightens anyone. Called by clear() and by
## Mission.next_act() (the crowd outlives an act).
func drop_held() -> void:
	_held_dangers.clear()


## The held dangers whose moment has come land (advance()).
func _land_held() -> void:
	if _held_dangers.is_empty():
		return
	var due: Array[Dictionary] = []
	var later: Array[Dictionary] = []
	for h in _held_dangers:
		(due if float(h.at) <= _clock else later).append(h)
	_held_dangers = later
	for h in due:
		_land(String(h.key), h.points, float(h.radius), h.reach, h.ground, float(h.size))


## A loud danger lands: it is registered and everyone it reaches reacts, as on_cast() always did (v0.04), then
## `danger_landed` tells the directors.
func _land(key: String, points: Array[Vector2], radius: float, reach: Array, ground: Vector2, size := 1.0) -> void:
	var look := PowerBook.look(key)
	if look != Suspicion.NONE:
		_sign(points, float(reach[0]), look, minf(radius, float(reach[0]) * 0.5), size, float(reach[1]))
	for point in points:
		threats.register(point, radius, float(reach[2]), float(reach[3]), float(reach[0]), float(reach[1]),
			StringName(key))
	_react(points, radius, float(reach[1]), ground, StringName(key))
	danger_landed.emit(key, points, radius)


## The nearest living person, citizen or soldier, not inside and not asleep, within `sight` x sight_scale of any of `points`:
## who saw a cast (Town Suspicion). Anyone within `clear` of a point is inside the cast's own danger, its victim and no witness.
## Null when nobody saw, and in a hushed town. `scaled` false (an earshot): the night does not shorten it.
func sign_witness(points: Array[Vector2], sight: float, clear := 0.0, scaled := true) -> Person:
	if is_hushed():
		return null
	var best: Person = null
	var base := sight * (sight_scale if scaled else 1.0)
	var best_d := INF
	for group: Array[Person] in [citizens, soldiers]:
		for p in group:
			if not is_instance_valid(p) or not p.is_alive() or p.inside or p.is_asleep():
				continue
			var near := INF
			var lost := 1.0  # (a dawn's mist on the line to the nearest point)
			for point in points:
				var d := p.ground_pos.distance_to(point)
				if d < near:
					near = d
					lost = mist_share(p.ground_pos, point, true) if scaled else 1.0
			# A trait's far watcher (Person.watch_sight) sees a cast, never a mere noise, from his own reach when that is farther.
			var reach := maxf(base, p.watch_sight * sight_scale) if scaled and p.watch_far and p.watch_sight > 0.0 else base
			if near >= clear and near <= reach * lost and near <= best_d:
				best = p
				best_d = near
	return best


## One cast of `look` over `points`, if someone saw it: the town counts one sign of `size` (Suspicion.size_of()), however many points
## the cast has. Seen by nobody, a loud cast heard within `sound` counts Suspicion.HEARD of that, and an unnatural one heard is only a
## strange noise (Suspicion.NOISE), not proof (Suspicion Calm).
func _sign(points: Array[Vector2], sight: float, look: StringName, clear := 0.0, size := 1.0, sound := 0.0) -> void:
	var witness := sign_witness(points, sight, clear)
	var heard := false
	if witness == null and sound > 0.0:
		witness = sign_witness(points, sound, clear, false)
		heard = true
	if witness == null:
		return
	var scale := 1.0
	for tr in traits:
		scale *= tr.sign_scale(witness, points, look, heard)
	if scale == 0.0:
		# A trait lets this sign pass: nothing added, nothing remembered, nothing said. Only a trait whose own 0 silenced a sign the town
		# would have counted is told, with 0 added: that is its own act (ruling R18a, Thunderstorm's gain). No other trait counts it.
		if suspicion.counts(Suspicion.NOISE if heard and look == Suspicion.UNNATURAL else look):
			for tr in traits:
				if tr.sign_scale(witness, points, look, heard) == 0.0:
					tr.on_sign(witness, points, look, heard, 0.0)
		return
	var before := suspicion.state()
	var cast_look := look
	var added := 0.0
	if heard:
		look = Suspicion.NOISE if look == Suspicion.UNNATURAL else look
		added = suspicion.sign(look, size * Suspicion.HEARD, scale)
	else:
		added = suspicion.sign(look, size, scale)
	if added > 0.0:
		# Each trait counts what this sign did (CivTrait.on_sign(), ruling R18); a sign that added nothing here counts for none.
		for tr in traits:
			tr.on_sign(witness, points, cast_look, heard, added)
	sign_seen.emit(witness, look, before, suspicion.state())


## Whether a trait's person on his own duty answers the Banishing Rite's call as a calm cleric would (CivTrait.answers_rite(): Religious
## Night's preachers, Civilization Traits §5.3). False with no traits.
func answers_rite(p: Person) -> bool:
	for tr in traits:
		if tr.answers_rite(p):
			return true
	return false


## The witness of a sign says what the town thinks: a tag over his head for THOUGHT_SECONDS (the newest replaces the last), and a
## shout the first time the town turns uneasy. The shout spends a voice token: tokens gate only the sound and voices_played, never
## behaviour or a random draw, so no simulation state moves.
func _on_sign_seen(witness: Person, look: StringName, before: StringName, after: StringName) -> void:
	if before == &"known":
		return  # the town already knows: nothing left to say
	_thought_who = witness
	_thought_left = THOUGHT_SECONDS
	match after:
		&"known":
			_thought_text = "THIS IS NO ACCIDENT"
			_thought_color = UiTheme.COL_BAD
		&"uneasy":
			_thought_text = "AGAIN?"
			_thought_color = UiTheme.COL_GOLD
		_:
			_thought_text = String(THOUGHT_CALM.get(look, ""))
			_thought_color = UiTheme.COL_DIM
	if after == &"uneasy" and before == &"calm":
		_voice(witness, &"cit_shout")


## The witness's thought as a map tag: at most one, none once its time is up or its witness is gone.
func thought_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if _thought_left > 0.0 and _thought_text != "" and is_instance_valid(_thought_who) and _thought_who.is_alive():
		out.append(MapTag.person(_thought_who, _thought_color, _thought_text, false))
	return out


## The build-up of a loud power (v0.11.2): the calm citizens within its sight of a point turn to look at it. Soldiers stay at
## their posts; those the impact will reach are judged when it lands.
## Everyone calm enough to look whose nearest of `points` lies within `reach` times the sight scale of that line (sight_scale_at():
## dusk at either end shortens it) stops and looks at it.
func _look(points: Array[Vector2], reach: float) -> void:
	for p in citizens:
		if not is_instance_valid(p) or not p.is_alive() or p.inside:
			continue
		var best := INF
		var at := Vector2.INF
		for point in points:
			var d := p.ground_pos.distance_to(point)
			if d < best:
				best = d
				at = point
		if best <= reach * sight_scale_at(p.ground_pos, at):
			p.observe(at)


## Where a cast of danger `radius` at `ground` is a threat (on_cast()): there, or for a lane power (`dir` set, `length`
## above zero) a point every `radius` (at least 1) along its lane and one at its end. Read by the Festival's director
## too (v0.09.1), for the goers a cast breaks.
static func cast_points(ground: Vector2, dir: Vector2, length: float, radius: float) -> Array[Vector2]:
	var points: Array[Vector2] = [ground]
	if dir != Vector2.ZERO and length > 0.0:
		var step := maxf(radius, 1.0)
		var along := step
		var unit := dir.normalized()
		while along < length:
			points.append(ground + unit * along)
			along += step
		points.append(ground + unit * length)
	return points


## A cast's danger radius: its area on the ground at ability level `level` (Targeting.area_at(); level 1 is Targeting.AREAS), or
## v0.03's fright less the margin. The town's danger follows the level; PowerBook.REACH and IMPACT do not (R5a).
static func _cast_radius(key: String, level := 1) -> float:
	var a: Dictionary = Targeting.area_at(key, level)
	if a.has("r"):
		return float(a.r) + float(a.get("roam", 0.0))
	if a.has("half"):
		return float(a.half) + 1.0
	return PANIC_CAST - Person.THREAT_MARGIN


## Something frightening at `at` of `radius` (a maddened citizen turning on the crowd): a danger the town knows of for
## `seconds`, seen to `sight` and heard to `sound`, and everyone in reach reacts now (_react()). `fresh_only` (R49): a
## citizen already panicking is left to the flight he is in -- not sent running afresh from here -- so a fright renewed every
## second (a ghost horde's) costs no new route for those it already has running.
func fright(at: Vector2, radius: float, severity: float, seconds: float, sight: float, sound: float, kind: StringName,
		soldiers_too := false, fresh_only := false) -> void:
	if is_veiled(at):
		return  # nothing there is seen (Unseen Hour)
	threats.register(at, radius, severity, seconds, sight, sound, kind)
	var points: Array[Vector2] = [at]
	if soldiers_too:
		_field.wake_radius(at, (radius + Person.THREAT_MARGIN) * panic_scale)  # (the ranks who would run: those farther off would only look round, and stay ranks)
	_react(points, radius, sound, at, kind, soldiers_too, fresh_only)


## Everyone reached by a danger at `points` of `radius`, heard as far as `sound`: the near run, the rest look. Citizens;
## and with `soldiers_too` (v0.11.1: a power's fright -- Collective Delusion's false danger -- not an ordinary cast's danger,
## where soldiers stand fast) the soldiers too, who run and look as citizens do but do not cry out or pass a fright on.
func _react(points: Array[Vector2], radius: float, sound: float, yelp_at: Vector2, kind := &"", soldiers_too := false,
		fresh_only := false) -> void:
	var frightened: Array[Person] = []
	for p in citizens:
		if not is_instance_valid(p) or not p.is_alive():
			continue
		var best := INF
		var at := Vector2.INF
		for point in points:
			var d := p.ground_pos.distance_to(point)
			if d < best:
				best = d
				at = point
		if p.inside:
			continue
		if p.mind == Person.Mind.ASLEEP and best <= sound and not p.is_deep_asleep():
			p.wake()  # a loud blow wakes the sleeping (Curfew); not a deep sleep (Veil)
		if best <= (radius + Person.THREAT_MARGIN) * nerve_of(p):
			var was := p.mind
			if fresh_only and was == Person.Mind.PANIC:
				continue  # running already: left to his flight (R49)
			p.panic(at, radius, kind)
			if p.mind == Person.Mind.PANIC and was != Person.Mind.PANIC:
				frightened.append(p)
				_spreads.append([_clock + _rng.randf_range(SPREAD_DELAY.x, SPREAD_DELAY.y), p])
		elif best <= sound:
			p.observe(at)
	for p in soldiers:
		if not is_instance_valid(p) or p.mind != Person.Mind.ASLEEP or p.inside or p.is_deep_asleep():
			continue
		for point in points:
			if p.ground_pos.distance_to(point) <= sound:
				p.wake()  # a soldier too
				break
	if soldiers_too:
		for p in soldiers:
			if not is_instance_valid(p) or not p.is_alive() or p.inside:
				continue
			var best := INF
			var at := Vector2.INF
			for point in points:
				var d := p.ground_pos.distance_to(point)
				if d < best:
					best = d
					at = point
			if best <= (radius + Person.THREAT_MARGIN) * nerve_of(p):
				p.panic(at, radius, kind)
			elif best <= sound:
				p.observe(at)
	_yelp(frightened, yelp_at)


## How much sooner `p` takes fright than the rest (Halcyon's Voice): panic_scale for a soldier or a cleric, else exactly 1.0.
func nerve_of(p: Person) -> float:
	if p.soldier or (p.profile != null and CitizenProfile.is_clergy(p.profile.role)):
		return panic_scale
	return 1.0


## Frights passed on: a moment after a citizen was frightened, the calm people beside it stop and look its way.
func _spread_fright() -> void:
	if is_hushed():
		_spreads.clear()  # nobody can pass a fright on
		return
	var due: Array = []
	var later: Array = []
	for s in _spreads:
		(due if float(s[0]) <= _clock else later).append(s)
	_spreads = later
	for s in due:
		# Checked before the typed assignment: assigning a freed person to a Person variable is an error.
		if not is_instance_valid(s[1]):
			continue
		var src: Person = s[1]
		for p in citizens:
			if is_instance_valid(p) and p != src and p.is_alive() and not p.night_indoors and p.mind == Person.Mind.CALM \
					and p.ground_pos.distance_to(src.ground_pos) <= SPREAD_REACH:
				p.observe(src._threat)


## People who walk into a lasting danger (a tornado still spinning) run from it too.
func _watch_threats() -> void:
	if threats.active_count() == 0:
		return
	for p in citizens:
		if not is_instance_valid(p) or not p.is_alive():
			continue
		if not (p.mind == Person.Mind.CALM or p.mind == Person.Mind.OBSERVE or p.mind == Person.Mind.RECOVER
				or p.mind == Person.Mind.COMPELLED):
			continue  # the compelled keep their survival (unless held absolutely: Person.panic())
		var t := threats.first_near(p.ground_pos, Person.THREAT_MARGIN * nerve_of(p))
		if not t.is_empty():
			p.panic(t.at, float(t.radius), t.kind)


## What happened in town reaching the alarm (a collapse, a death, a hit on the Citadel): until the Bell Tower has
## rung, only those nearby know, so it counts UNWARNED_ALARM of its worth (v0.05) -- a town kept from its bell
## mobilizes slower. Once the bell has rung, everything counts in full.
func _hear_alarm(points: float) -> void:
	if is_hushed():
		return  # nobody can call for help
	add_alarm(points if alarms.bell_rung else points * UNWARNED_ALARM)


## Silence the town for `seconds` (Voice of God): no shouts, no fright passed from one to the next, no call for help
## -- what happens raises no alarm and brings no one to look -- and no bell.
func hush(seconds: float) -> void:
	_hush_until = maxf(_hush_until, _clock + seconds)


func is_hushed() -> bool:
	return _clock < _hush_until


## Silence one place, within `r` of `at`, for `seconds` (Pale Reign): nobody there shouts or cries out (_voice(),
## _voice_death()), and a bell tower there makes no sound (BellNetwork._ring(): the keeper tries again). Unlike hush(),
## frights still pass, the alarm is still raised and the town still comes to look.
func hush_at(at: Vector2, r: float, seconds: float) -> void:
	_hushes = _hushes.filter(func(h: Dictionary) -> bool: return _clock < float(h.until))
	_hushes.append({"at": at, "r": r, "until": _clock + seconds})


func is_hushed_at(pos: Vector2) -> bool:
	for h: Dictionary in _hushes:
		if _clock < float(h.until) and (h.at as Vector2).distance_to(pos) <= float(h.r):
			return true
	return false


## Nothing within `r` of `at` is seen for `seconds` (Unseen Hour): no cast there is looked at or feared, no death or
## collapse there raises the alarm or brings anyone, no danger is registered there, no fire there is fought. The
## people inside go on as they were; what is done to them is done.
func veil(at: Vector2, r: float, seconds: float) -> void:
	_veils.append({"at": at, "r": r, "until": _clock + seconds})
	threats.blind = is_veiled


## True when a live Unseen Hour veil's circle reaches into the circle of radius `r` about `at` (Evernight's town-wide veil too).
func veil_reaches(at: Vector2, r: float) -> bool:
	for v: Dictionary in _veils:
		if _clock < float(v.until) and (v.at as Vector2).distance_to(at) <= r + float(v.r):
			return true
	return false


func is_veiled(at: Vector2) -> bool:
	for v: Dictionary in _veils:
		if _clock < float(v.until) and (v.at as Vector2).distance_to(at) <= float(v.r):
			return true
	return false


## The law of the Veil (VeilRules): is `at` dark ground -- a dusk patch covers it, Unseen Hour's veil covers it, the mission is a
## NIGHT mission, or Evernight is up. Only the Veil's powers read it (their two sizes, the aim ring).
func in_dark(at: Vector2) -> bool:
	return (dusk != null and (dusk.everywhere or dusk.covers(at))) or is_veiled(at) or night_mission


## Evernight (Veil): nothing anywhere in town is seen for `seconds` -- Unseen Hour's rule everywhere (is_veiled() is true at every
## point) until it runs out or end_veil_all() lifts it. A veil laid meanwhile (veil()) keeps its own time. Returns its id.
func veil_all(seconds: float) -> int:
	var id := _next_veil_all
	_next_veil_all += 1
	_veils.append({"at": Vector2.ZERO, "r": INF, "until": _clock + seconds, "all": id})
	threats.blind = is_veiled
	return id


func end_veil_all(id: int) -> void:
	_veils = _veils.filter(func(v: Dictionary) -> bool: return int(v.get("all", 0)) != id)


## Dread of the Dark (Veil): for `seconds`, every piece of dark ground (in_dark()) within `reach` of `at` is dreaded (dreaded()):
## nobody outside steps into it (Person._step_blocked()). Returns its id for end_dread(). Quiet: no danger, no alarm, no fright.
func dread(at: Vector2, reach: float, seconds: float) -> int:
	_prune_dreads()
	var id := _next_dread
	_next_dread += 1
	dreads.append({"id": id, "at": at, "r": reach, "until": _clock + seconds})
	return id


func end_dread(id: int) -> void:
	dreads = dreads.filter(func(d: Dictionary) -> bool: return int(d.id) != id)


## Lets the spent dreads go, so `dreads` is empty again once every one has run out (the crowd's step, and dreaded()).
func _prune_dreads() -> void:
	dreads = dreads.filter(func(d: Dictionary) -> bool: return _clock < float(d.until))


## Whether `at` is dreaded now: a live dread reaches it and it is dark ground (in_dark()).
func dreaded(at: Vector2) -> bool:
	if dreads.is_empty():
		return false
	var spent := false
	var hit := false
	for d in dreads:
		if _clock >= float(d.until):
			spent = true
		elif not hit and (d.at as Vector2).distance_to(at) <= float(d.r):
			hit = true
	if spent:
		_prune_dreads()
	return hit and in_dark(at)


## Whether `p` is spared Evernight's automatic takes (Veil spec 5.9): the god's own believer (profile.faith BELIEVER; the church's
## FAITHFUL are not), or one the mission's director keeps alive (MissionDirector.keeps_alive()).
func spared(p: Person) -> bool:
	if p == null or not is_instance_valid(p):
		return false
	if p.profile != null and p.profile.faith == CitizenProfile.Faith.BELIEVER:
		return true
	for c in mission_keeps:
		if c.is_valid() and c.call(p):
			return true
	return false


## Whether a mission's director has Raise the Dead's risen pass over `p` (any registered hook says so); false in a town.
func risen_spared(p: Person) -> bool:
	for c in mission_risen:
		if c.is_valid() and c.call(p):
			return true
	return false


## Whether `p` keeps the town's watch (Veil, VL3): any soldier, or whoever a mission's director names (mission_watch).
func is_watch(p: Person) -> bool:
	if p == null or not is_instance_valid(p):
		return false
	if p.soldier:
		return true
	for c in mission_watch:
		if c.is_valid() and c.call(p):
			return true
	return false


## Takes `p` without a trace (Veil): killed with a silent kind (SILENT_KINDS: no body, no sound, no remain; _on_killed() lets it pass
## unseen) and hidden at once. False when there is nobody to take (gone, dead, or spared by Corpse Guise's Deathless).
func take(p: Person, kind: StringName) -> bool:
	if p == null or not is_instance_valid(p) or not p.is_alive() or _field == null:
		return false
	if not _field.kill(p, kind):
		return false
	p.visible = false
	return true


## Lays a dusk patch (Dusk.lay()): its id, 0 with no ledger or the ledger off.
func lay_dusk(at: Vector2, r: float, seconds: float) -> int:
	return dusk.lay(at, r, seconds) if dusk != null else 0


## The sight scale of a line from `viewer` to `seen`: sight_scale, shortened to NightRules.NIGHT_SCALE when either end lies in a dusk
## patch or in a dawn's mist -- once, never twice (a NIGHT mission's NIGHT_SCALE stays NIGHT_SCALE). Vector2.INF for an end means no such point. An
## empty ledger and no mist return sight_scale exactly.
func sight_scale_at(viewer: Vector2, seen: Vector2) -> float:
	if mist != null and (mist.covers(viewer) or mist.covers(seen)):
		return minf(sight_scale, NightRules.DAY_SIGHT * DawnMist.SIGHT)
	if dusk == null or dusk.count() == 0:
		return sight_scale
	if (viewer != Vector2.INF and dusk.covers(viewer)) or (seen != Vector2.INF and dusk.covers(seen)):
		return minf(sight_scale, NightRules.NIGHT_SCALE)
	return sight_scale


## What a dawn's mist leaves of a line from `viewer` to `seen` (DawnMist): SIGHT when either end lies in it, else 1.0. For the reaches that know no
## sight_scale -- the missions' guards, and the directors who judge a death by the day's distance; the rest ask sight_scale_at(). `scaled`: for a reach
## that sight_scale has shortened already, so that the mist takes no more of an Evernight's than it leaves of a day's.
func mist_share(viewer: Vector2, seen: Vector2, scaled := false) -> float:
	if mist == null or not (mist.covers(viewer) or mist.covers(seen)):
		return 1.0
	return minf(sight_scale, NightRules.DAY_SIGHT * DawnMist.SIGHT) / sight_scale if scaled else DawnMist.SIGHT


## Lays the withering on `p` for `seconds`, panicking him from `from` (Withering.lay()): false when nothing was laid
## (gone, dead, inside, or withering already).
func wither(p: Person, seconds: float, from: Vector2) -> bool:
	return withering != null and withering.lay(p, seconds, from)


## Sets `p` alight for `seconds`, from `from` (Burning.lay()); a building he brushes catches at `level`: false when nothing
## was laid (gone, dead, inside, or burning already).
func burn(p: Person, seconds: float, from: Vector2, level := Burning.LIGHT_AT) -> bool:
	return burning != null and burning.lay(p, seconds, from, level)


## The town's trail fire (TrailFire), made on the first ask with its look in the town's world: lay patches with its lay().
func trail_fires() -> TrailFire:
	if trail_fire == null:
		trail_fire = TrailFire.new(_field, _env)
	if is_instance_valid(_parent):
		trail_fire.attach(_parent)
	return trail_fire


## The town is told what `s` is, for `seconds` (Anathema): a `mark` the managers read -- &"cursed": nobody will be
## inside it, fight its fire or climb it; &"hallowed": everyone must be inside and stays. A later mark replaces an
## earlier one.
func mark_structure(s: Structure, mark: StringName, seconds: float) -> void:
	if is_instance_valid(s):
		_struct_marks[s] = [mark, _clock + seconds]


## The mark on `s` now, or &"" for none (or one that has run out).
func structure_mark(s: Structure) -> StringName:
	if not _struct_marks.has(s):
		return &""
	var m: Array = _struct_marks[s]
	if _clock >= float(m[1]):
		_struct_marks.erase(s)
		return &""
	return m[0]


## Every door in town obeys one rule for `seconds` (Every Door), read where people go in and out:
##   &"shut"  no building lets anyone in or out (ShelterManager: nobody gets into a shelter, nobody inside comes out,
##            whatever happens to it), nobody climbs the bell tower (BellNetwork: a bell already rung goes on), and nobody
##            leaves the town: a gate lets nobody through (its crowd waits at it), nobody escapes by any way out on foot,
##            nobody boards the boat (RiverFerry).
##   &"open"  no building takes anyone in (shelters, the bell tower); the ways out of town work as ever. Whoever is
##            inside is not moved here: the caller throws them out (ShelterManager.throw_out()).
## &"" (or 0 seconds) lifts it; a later rule replaces an earlier one.
func set_doors(mode: StringName, seconds: float) -> void:
	_doors = mode if seconds > 0.0 else &""
	_doors_until = _clock + seconds if _doors != &"" else -INF


## The doors' rule now (set_doors()), or &"" for none (or one that has run out).
func doors() -> StringName:
	if _doors != &"" and _clock >= _doors_until:
		_doors = &""
	return _doors


## Whether every door is shut now (set_doors(&"shut")): nobody goes in or out of a building or the town.
func doors_shut() -> bool:
	return doors() == &"shut"


## Whether every door stands open now (set_doors(&"open")): no building takes anyone in.
func doors_open() -> bool:
	return doors() == &"open"


## Time stands still in the town for `seconds` (Abolition's clock): nobody alive moves or thinks, and nothing of the
## town's own runs -- its clock, its fires, its bell, its sickness. What a power does to it meanwhile is still done.
func freeze(seconds: float) -> void:
	_freeze_left = maxf(_freeze_left, seconds)


func is_frozen() -> bool:
	return _freeze_left > 0.0


## The warning is taken back (The Bell Lies): the town is as if its bell had never rung -- no citizen holds itself in
## an emergency for the bell's sake, and the keeper is left to ring again.
func unring_bell() -> void:
	alarms.bell_rung = false
	for p in citizens:
		if is_instance_valid(p) and p.is_alive() and p.awareness == Person.Awareness.EMERGENCY:
			p.awareness = Person.Awareness.CONCERNED
	if bell != null:
		bell.unring()


## For `seconds` the bell lies (The Bell Lies): rung, it tolls that all is well (false_bell()).
func bell_lies(seconds: float) -> void:
	_bell_lies_until = maxf(_bell_lies_until, _clock + seconds)


func is_bell_lying() -> bool:
	return _clock < _bell_lies_until


## Seconds the bell still lies, on the crowd's clock (god T1R): 0 when it does not. Only reads.
func lie_left() -> float:
	return maxf(0.0, _bell_lies_until - _clock)


## The bell tolls, and it says all is well: the town is not warned, its alarm falls by LIE_CALM, and every citizen
## who hears it -- all of them -- takes heart for LIE_REASSURE (Person.reassure()).
func false_bell(at := City.current().landmark(&"bell_tower").get_center()) -> void:
	for p in citizens:
		if is_instance_valid(p) and p.is_alive():
			p.reassure(LIE_REASSURE)
	if sfx != null:
		sfx.play(&"town_bell", at)
	add_alarm(-LIE_CALM)
	bell_lied.emit(at)


func add_alarm(points: float) -> void:
	var before := alarm
	alarm = clampf(alarm + points, 0.0, 100.0)
	if alarm != before:
		alarm_changed.emit(alarm)
	alarms.update(alarm, threats.active_count(), _clock)


## A new alarm stage (AlarmManager.stage_changed): what the town does about it.
func _on_stage(stage: AlarmManager.Stage, _reason: String) -> void:
	match stage:
		AlarmManager.Stage.CITY_EMERGENCY:
			suspicion.know("the town is in emergency")
			if sfx != null:
				sfx.play(&"town_horn", City.current().citadel_origin())
			rally()
			_regroup()
			if rite != null:
				rite.begin()
			if engineers != null:
				engineers.begin()
		AlarmManager.Stage.EVACUATION, AlarmManager.Stage.COLLAPSE:
			# The boats first, so the first evacuees to plan their way out already see the dock.
			if ferry != null:
				ferry.begin()
			if marshals != null:
				marshals.begin()
			_evacuate()
	_send_keeper()


## Whether the town sends the bellkeeper now (Town Suspicion): there is a bell, a district is in local emergency or worse, and
## the town either knows or the district's incidents are not all explained by a natural power. Deaths a natural power explains
## wait until the town knows: delay only, never sooner than the old first Local Emergency.
func keeper_due() -> bool:
	return bell != null and alarms.stage >= AlarmManager.Stage.LOCAL_EMERGENCY and (suspicion.known or alarms.unexplained_emergency())


## Sends the bellkeeper the first time keeper_due() holds; asked after every incident, every stage change and when the town knows.
func _send_keeper() -> void:
	if _keeper_sent or not keeper_due():
		return
	_keeper_sent = true
	bell.call_keeper()


## Everyone still in town makes for the gates.
func _evacuate() -> void:
	if _fled_all:
		return
	_fled_all = true
	for p in citizens:
		if not is_instance_valid(p) or not p.is_alive():
			continue
		if p.night_indoors:
			continue  # kept indoors by a NIGHT (NightRules): the sweep passes them over
		if p.mind == Person.Mind.SHELTER:
			continue  # ShelterManager sends them to the gates
		if p.mind == Person.Mind.DUTY:
			continue  # the bellkeeper and the clergy stay at their duty (off_duty() sends them on after)
		if p.mind == Person.Mind.ASSIST and p.assist_stays:
			continue  # an engineer at a fire works on (v0.08.2), as at its other duties
		if p.engineer_duty:
			continue  # an engineer on its team, frightened or waiting at home, goes back to it when calm (v0.09.1)
		if p.mind == Person.Mind.REGROUP and p.profile != null:
			# A household waiting at home leaves together (_tend_households()).
			if not _households.has(p.profile.family):
				_households[p.profile.family] = _clock
			continue
		if p.mind == Person.Mind.WHISPERED:
			p.whisper_resume_flee()  # Mind Whisper (v0.08): it lingers first, then flees
			continue
		p.flee()
	var shouted := 0
	for p in citizens:
		if shouted >= 2:
			break
		if is_instance_valid(p) and p.is_alive():
			_voice(p, &"cit_shout")
			shouted += 1


## Households regrouped at home leave together: once every member still regrouping is home, or after a while.
func _tend_households() -> void:
	if _households.is_empty():
		return
	for fam in _households.keys():
		var members: Array[Person] = []
		var home_all := true
		for p in citizens:
			if is_instance_valid(p) and p.is_alive() and not p.night_indoors and p.mind == Person.Mind.REGROUP and p.profile != null \
					and p.profile.family == fam:
				members.append(p)
				home_all = home_all and not p.has_goal() and p.ground_pos.distance_to(p.profile.home) <= HOME_REACH
		if members.is_empty():
			_households.erase(fam)
		elif home_all or _clock - float(_households[fam]) >= HOUSEHOLD_WAIT:
			for p in members:
				p.flee()
			_households.erase(fam)


## City Emergency: the market closes (merchants go home) and REGROUP_SHARE of the rest go home to wait with theirs.
func _regroup() -> void:
	for i in citizens.size():
		var p := citizens[i]
		if not is_instance_valid(p) or not p.is_alive() or p.profile == null or p.night_indoors:
			continue
		if p.mind != Person.Mind.CALM and p.mind != Person.Mind.RECOVER:
			continue
		var merchant := p.profile.role == CitizenProfile.Role.MERCHANT
		# Whole households regroup together, chosen by family.
		if merchant or float((absi(p.profile.family) * 37 + 11) % 100) < REGROUP_SHARE * 100.0:
			p.regroup(p.profile.home)


## Someone's duty is done (the bell rung, the rite over): to the gates if the town is evacuating, else home to wait
## with the family.
func off_duty(p: Person) -> void:
	if not is_instance_valid(p) or not p.is_alive():
		return
	var on_team := p.engineer_duty
	p.engineer_duty = false
	if p.soldier and p.held_by_god():
		p.forget_hold_duty()  # (v0.11.1) held as his duty ends: the hold lifts at his post, not on a duty nobody owns
	if p.mind != Person.Mind.DUTY:
		if on_team and _fled_all and not p.soldier and (p.mind in EngineerManager.AVAILABLE
				or p.mind == Person.Mind.PANIC or p.mind == Person.Mind.ASSIST):
			# An engineer frightened off its team (or at a fire), whose team now stands down after the evacuation: to
			# the gates with the rest (v0.09.1), as one on duty would be.
			if p.mind == Person.Mind.ASSIST:
				p.stand_down()
			p.flee()
		return
	if p.soldier:
		p.send_to_post(p.post if p.post != Vector2.INF else p.ground_pos)  # back to its post (v0.07)
		return
	if _fled_all:
		p.mind = Person.Mind.CALM
		p.flee()
	elif p.profile != null:
		p.regroup(p.profile.home)


## The engineers' teams (v0.05): the craftsfolk living nearest the workshop -- two for each of the profile's teams --
## take the role, working at the workshop (`at`). None when the profile has no engineers.
func _appoint_engineers(at: Vector2) -> Array[Person]:
	var out: Array[Person] = []
	var want := profile.engineer_teams * 2
	if want <= 0 or at == Vector2.INF:
		return out
	var pool: Array[Person] = []
	for p in citizens:
		if p.profile != null and p.profile.role == CitizenProfile.Role.CRAFT:
			pool.append(p)
	pool.sort_custom(func(a: Person, b: Person) -> bool:
		return a.profile.home.distance_squared_to(at) < b.profile.home.distance_squared_to(at))
	for p in pool.slice(0, want):
		p.profile.role = CitizenProfile.Role.ENGINEER
		p.profile.work = at
		out.append(p)
	return out


## The point of `pts` nearest `to`, or Vector2.INF when there are none.
func _nearest_of(pts: Array, to: Vector2) -> Vector2:
	var best := Vector2.INF
	for g: Vector2 in pts:
		if best == Vector2.INF or g.distance_squared_to(to) < best.distance_squared_to(to):
			best = g
	return best


## A Bell Tower needs its keeper (v0.05): the resident living nearest it takes the post, working at the tower's foot.
## None in an Unprepared town.
func _appoint_bellkeeper(anchors: Dictionary) -> Person:
	var foot: Array = anchors.get("bell", [])
	if not profile.bell or foot.is_empty():
		return null
	var best: Person = null
	for p in citizens:
		if p.profile != null and p.profile.role == CitizenProfile.Role.RESIDENT and (best == null
				or p.profile.home.distance_to(foot[0]) < best.profile.home.distance_to(foot[0])):
			best = p
	if best != null:
		best.profile.role = CitizenProfile.Role.BELLKEEPER
		best.profile.work = foot[0]
	return best


## The Bell Tower rings (BellNetwork): every citizen learns of the danger, and the town calls City Emergency and the
## evacuation sooner.
func ring_bell(at := City.current().landmark(&"bell_tower").get_center()) -> void:
	alarms.bell_rung = true
	suspicion.know("the bell rings")
	for p in citizens:
		if is_instance_valid(p) and p.is_alive():
			p.awareness = maxi(p.awareness, Person.Awareness.EMERGENCY) as Person.Awareness
	if sfx != null:
		sfx.play(&"town_bell", at)
	alarms.update(alarm, threats.active_count(), _clock)


## A district's emergency, or a power seen in it: asks for a sweep of the district (SweepDuty.request(): a Lantern Knight or any man
## with a corps is never sent, and a hushed or veiled place, a swept district or a full board asks for none).
func _investigate(at: Vector2) -> void:
	if sweep != null:
		sweep.request(at)


## The call-up: the Citadel guard forms (CitadelGuard.call_up()); the rest of the soldiers keep the city. The board stays open
## until the Citadel falls.
func rally() -> void:
	if _rallied:
		return
	_rallied = true
	_called_up = true
	if guard != null and guard_jobs.is_open():
		guard.call_up()
	if sfx != null:
		sfx.play(&"sol_rally", City.current().citadel_origin())
	rallied.emit()


## Whether `p` stands in the Citadel guard on his slot (v0.09.1's ring, now the guard's ranks): see CitadelGuard.on_slot().
## Untyped: `soldiers` can still hold one freed since the last _prune_soldiers(), and a typed parameter would raise on it
## before is_instance_valid() could look.
func on_ring(p: Variant) -> bool:
	return guard != null and guard.on_slot(p)


## How many soldiers stand on their slots in the guard (v0.09.1): the Citadel's garrison, asked once per hit on it.
func ring_count() -> int:
	if not _rallied:
		return 0
	var n := 0
	for p in soldiers:
		if on_ring(p):
			n += 1
	return n


## The reserve: once the soldiers were called up, a marshal, escort or rescuer killed is replaced by the nearest free guard
## on the board, or with none, by the nearest town man of the Citadel guard (his slot reopens; a director's man never goes).
## That soldier takes the role and the dead one's post, and the role's manager puts it to work: a marshal at its way out, an
## escort on the duty it guarded (or one short of escorts), a rescuer in its squad. One replacement for each death.
func _refill(dead: Person) -> void:
	if guard == null or not called_up() or not dead.corps in [Person.Corps.MARSHAL, Person.Corps.ESCORT, Person.Corps.RESCUE]:
		return
	var best: Person = null
	for p in soldiers:
		if guard_jobs.is_free(p) and (best == null
				or p.ground_pos.distance_squared_to(dead.ground_pos) < best.ground_pos.distance_squared_to(dead.ground_pos)):
			best = p
	if best == null:
		for p in guard.job.crew if guard.job != null else []:
			if is_instance_valid(p) and p.is_alive() and not guard.is_mission(p) and (best == null
					or p.ground_pos.distance_squared_to(dead.ground_pos) < best.ground_pos.distance_squared_to(dead.ground_pos)):
				best = p
		if best == null:
			return
		guard_jobs.drop(guard.job, best)
	if guard_jobs.on_job(best):
		guard_jobs.pull(best)  # a gate checker (the only free man with a record) gives his GATE job up before he takes a role
	best.corps = dead.corps
	best.post = dead.post
	match dead.corps:
		Person.Corps.MARSHAL:
			if marshals != null:
				marshals.refill(best, dead)
		Person.Corps.ESCORT:
			if escorts != null:
				escorts.refill(best, dead)
		Person.Corps.RESCUE:
			if rescue != null:
				rescue.refill(best, dead)


## Up to `n` open cell centres of the barracks yard (within 3.0 of its centre, the reach widening by 1.0 until `n` are found, on the grid's own cells), none within 0.3 of a
## living soldier's town post, nearest the centre first, ties by (y, x): where the stood-down Citadel men go. Draws no number.
func yard_spots(n: int) -> Array[Vector2]:
	var c := City.current().landmark(&"barracks_yard").get_center()
	var taken: Array[Vector2] = []
	for p in soldiers:
		if is_instance_valid(p) and p.is_alive() and p.town_post != Vector2.INF:
			taken.append(p.town_post)
	var cands: Array[Vector2] = []
	var base := _grid.world_to_id(c)
	var reach := 3.0
	while true:
		cands.clear()
		var r := ceili(reach / WalkGrid.CELL) + 1
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var at := _grid.id_to_world(base + Vector2i(dx, dy))
				if at.distance_to(c) > reach or not _grid.walkable(at):
					continue
				var clear := true
				for t in taken:
					if t.distance_to(at) < 0.3:
						clear = false
						break
				if clear:
					cands.append(at)
		if cands.size() >= n or reach > 40.0:
			break
		reach += 1.0
	cands.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		var da := a.distance_to(c)
		var db := b.distance_to(c)
		if da != db:
			return da < db
		if a.y != b.y:
			return a.y < b.y
		return a.x < b.x)
	var out: Array[Vector2] = []
	out.assign(cands.slice(0, n))
	return out


## Raise the town's readiness mid-mission (v0.09, between the acts of a night): never lower. Responses the old profile
## lacked turn on -- the rite, the boats (and the postern), the engineers, more marshals -- unless their building is
## gone (a fallen or defiled cathedral, a ruined or defiled dock: that response stays ended); ones already due by the
## alarm stage start at once. The escorts follow the new duties (v0.09.1, _raise_escorts(); not announced). The rescue
## squads are not raised: RescueManager groups its squads at setup. Returns what turned on.
func raise_profile(p: ResponseProfile) -> PackedStringArray:
	var on := PackedStringArray()
	if p.level() <= profile.level():
		return on
	profile = p
	alarms.regroup_seconds = p.regroup_seconds
	suspicion.wary = p.wary
	if bell != null and bell.state in [BellNetwork.State.IDLE, BellNetwork.State.WAITING]:
		bell.climb = p.bell_climb * climb_scale
	if p.rite and rite != null and rite.off_by_profile and _standing(rite.cathedral):
		rite = BanishingRite.new().setup(self, _env, _grid)
		if rite.state != BanishingRite.State.ENDED:
			on.append("rite")
	if p.boats and ferry != null and ferry.off_by_profile and _standing(ferry.dock):
		if is_instance_valid(_town.postern) and not _town.postern.walkable and not _town.postern.destroyed:
			_town.open_postern()
			_grid.refresh(_town.postern)
		ferry = RiverFerry.new().setup(self, _env, _grid, _field)
		if ferry.state != RiverFerry.State.ENDED:
			evac.add_boat_exit(ferry.board_at, ferry)
			on.append("boats")
	if p.engineer_teams > 0 and engineers != null and engineers.teams.is_empty():
		engineers = EngineerManager.new().setup(self, _env, _grid, _town, _appoint_engineers(_workshop), _workshop)
		if not engineers.teams.is_empty():
			on.append("engineers")
	if _raise_marshals() > 0:
		on.append("marshals")
	if alarms.stage >= AlarmManager.Stage.CITY_EMERGENCY:
		if on.has("rite"):
			rite.begin()
		if on.has("engineers"):
			engineers.begin()
	_raise_escorts()  # (unannounced: the duties that need them are)
	if alarms.stage >= AlarmManager.Stage.EVACUATION:
		if on.has("boats"):
			ferry.begin()
		if marshals != null:
			marshals.begin()
	return on


## A response's building is there to use (raise_profile()): found, standing and not blighted.
static func _standing(s: Structure) -> bool:
	return is_instance_valid(s) and not s.destroyed and not s.blighted


## More marshals for a raised profile: soldiers on the walls without a role take it, in post order, up to the new count.
func _raise_marshals() -> int:
	var exits := _marshal_exits()
	var want := profile.marshals_per_exit * exits
	var have := 0
	for p in soldiers:
		if is_instance_valid(p) and p.is_alive() and p.corps == Person.Corps.MARSHAL:
			have += 1
	var added := 0
	for i in range(post_counts[0], mini(post_counts[0] + post_counts[1], soldiers.size())):
		if have + added >= want:
			break
		var p := soldiers[i]
		if is_instance_valid(p) and p.is_alive() and p.corps == Person.Corps.NONE:
			p.corps = Person.Corps.MARSHAL
			added += 1
	return added


## More escorts for a raised profile (v0.09.1): patrols without a role take it, in post order, up to the new
## escort_cap().
func _raise_escorts() -> int:
	var want := escort_cap(profile)
	var have := 0
	for p in soldiers:
		if is_instance_valid(p) and p.is_alive() and p.corps == Person.Corps.ESCORT:
			have += 1
	var added := 0
	var first := post_counts[0] + post_counts[1] + post_counts[2]
	for i in range(first, mini(first + post_counts[3], soldiers.size())):
		if have + added >= want:
			break
		var p := soldiers[i]
		if is_instance_valid(p) and p.is_alive() and p.corps == Person.Corps.NONE:
			p.corps = Person.Corps.ESCORT
			added += 1
	return added


## Hold a gate shut for `seconds` (v0.09: the festival's crowd jams the gates): its queue waits, nobody passes.
func hold_gate(g: Structure, seconds: float) -> void:
	_held[g] = _clock + seconds


## Whether a mission's director holds `p` (any registered hook says so; hooks whose object is gone are skipped).
func held_by_mission(p: Person) -> bool:
	for c in mission_holds:
		if c.is_valid() and c.call(p):
			return true
	return false


## The places a route must keep open between (the exits, the gates, the Citadel, and what a mission names), each snapped to
## the nearest walkable ground; the piles' gap rule reads it.
func route_points() -> Array[Vector2]:
	var raw: Array[Vector2] = []
	var city := City.current()
	raw.append_array(city.exits())
	raw.append_array(city.gate_exits())
	for g in _town.gates:
		if is_instance_valid(g):
			raw.append(g.footprint.get_center())
	var ci := city.citadel_origin()
	if ci != Vector2.INF:
		raw.append(ci)
	for c in mission_points:
		if c.is_valid():
			raw.append_array(c.call())
	var out: Array[Vector2] = []
	for g in raw:
		var w := _grid.nearest_walkable(g)
		if w != Vector2.INF:
			out.append(w)
	return out


## A mission ended or restarted: drop every hook (they point at its director).
func clear_mission_hooks() -> void:
	mission_holds.clear()
	mission_points.clear()
	mission_keeps.clear()
	mission_risen.clear()
	mission_watch.clear()


## Whether the soldiers were called up to the Citadel: rally() ran (a leaderless town's forgo_rally() alone is not a call-up).
func called_up() -> bool:
	return _called_up


## The leaderless town (v0.09: the Prince died unseen): the soldiers never rally on the Citadel.
func forgo_rally() -> void:
	_rallied = true


func clear() -> void:
	if is_instance_valid(_ticker):
		if _ticker.is_inside_tree():
			_ticker.queue_free()
		else:
			_ticker.free()
	_ticker = null
	for p in citizens + soldiers:
		if is_instance_valid(p):
			if p.is_inside_tree():
				p.queue_free()
			else:
				p.free()
	citizens.clear()
	soldiers.clear()
	if animals != null and is_instance_valid(animals):
		animals.clear()
		if animals.is_inside_tree():
			animals.queue_free()
		else:
			animals.free()
	animals = null
	# The ledger of bodies goes with the crowd (an R restart): cut off the field at once, so no death between this clear and the
	# frame's end is written down, then freed; the next setup() makes a fresh one.
	if remains != null and is_instance_valid(remains):
		if is_instance_valid(_field) and _field.enemy_killed.is_connected(remains._on_killed):
			_field.enemy_killed.disconnect(remains._on_killed)
		remains.enabled = false
		if remains.is_inside_tree():
			remains.queue_free()
		else:
			remains.free()
	remains = null
	visitors.clear()
	for z in laws:
		z.lift()
	laws.clear()
	threats.clear()
	_spreads.clear()
	_held_dangers.clear()
	alarms.reset()
	fires.clear()
	piles.clear()
	piles.free_layer()
	guard_jobs.clear()
	clear_mission_hooks()
	houses = null  # the town's registry outlives no crowd (Town.attach_houses() makes a fresh one on the next spawn())
	if shelters != null:
		shelters.clear()
	_households.clear()
	_doomed.clear()
	_doom_dusk.clear()
	_doom_answers.clear()
	if pale_eye != null and is_instance_valid(pale_eye):
		pale_eye.queue_free()
	pale_eye = null
	_jams.clear()
	_held.clear()
	_thorn_alarm_at = -INF
	_hush_until = -INF
	_hushes.clear()
	_bell_lies_until = -INF
	_freeze_left = 0.0
	_veils.clear()
	dreads.clear()
	footholds.clear()
	_struct_marks.clear()
	if withering != null:
		withering.clear()
	if dusk != null and is_instance_valid(dusk):
		dusk.enabled = false
		dusk.clear()
		if dusk.is_inside_tree():
			dusk.queue_free()
		else:
			dusk.free()
	dusk = null
	mist = null
	night_mission = false
	if burning != null:
		burning.clear()
	if trail_fire != null:
		trail_fire.clear()
		trail_fire.free_layer()
	for d in [_drawer, _ground_drawer]:
		if is_instance_valid(d):
			(d as Node).queue_free()
	_drawer = null
	_ground_drawer = null
	bell = null
	rite = null
	engineers = null
	ferry = null
	if plague != null:
		plague.clear()
	plague = null
	if madness != null:
		madness.clear()
	madness = null
	if marshals != null:
		marshals.clear()
	marshals = null
	if escorts != null:
		escorts.clear()
	escorts = null
	if rescue != null:
		rescue.clear()
	rescue = null
	_gate_next.clear()
	_spots.clear()
	_loops.clear()
	_beats.clear()
	gate_interval = GATE_INTERVAL
	# The city's LOD rate goes with its crowd: nothing built after this one inherits it (setup() sets it again).
	Person.offscreen_every = Person.OFFSCREEN_EVERY
	post_counts = [POST_YARD, POST_WALLS, POST_CITADEL, POST_PATROL]
	_city_posts = false
	alarm = 0.0
	escaped_count = 0
	killed_citizens = 0
	killed_soldiers = 0
	spawned_citizens = 0
	spawned_children = 0
	spawned_soldiers = 0
	_rallied = false
	_called_up = false
	_fled_all = false
	_citadel_hit = false
	_clock = 0.0
	_purge_in = 1.0
	_voice_tokens = VOICE_BUDGET
	voices_played = 0
	deaths.reset()
	trail.clear()
	suspicion.reset()
	_keeper_sent = false
	_thought_who = null
	_thought_left = 0.0


## Everyone alive and outside standing on a closed cell in `r` (ground units: a falling footprint, a pile cell; grown by a
## cell, for those whose cell it closed) steps out over its edge to the nearest open ground (WalkGrid.step_out_of()); nobody
## elsewhere in town moves. One standing in `r` itself gives up a place in a gate's queue; one only in its margin keeps it.
## Returns how many moved.
func clear_ground(r: Rect2) -> int:
	var moved := 0
	var near := r.grow(WalkGrid.CELL)
	for p in citizens + soldiers:
		if not is_instance_valid(p) or not p.is_alive() or p.inside:
			continue
		if not near.has_point(p.ground_pos) or _grid.walkable(p.ground_pos):
			continue
		var to := _grid.step_out_of(p.ground_pos, r)
		if to == Vector2.INF:
			to = _grid.nearest_walkable(p.ground_pos)
		if to == Vector2.INF or to == p.ground_pos:
			continue
		p.step_out(to, not r.has_point(p.ground_pos))
		moved += 1
	return moved


func _on_structure_destroyed(s: Structure, _kind: StringName) -> void:
	if s.role == &"thorns" or s.role == &"windfall" or s.role == LawRubble.ROLE:
		return  # a bramble, a dropped pile or law rubble burnt or blasted away: no incident, nothing to flee
	var at := s.center()
	if not is_veiled(at):  # a fall nobody sees (Unseen Hour) is no incident
		if s.role != &"citadel":
			_hear_alarm(ALARM_BUILDING)
		if s.role != &"citadel" and not is_hushed():
			if alarms.incident(at, suspicion.explains(&"collapse")):
				_investigate(at)
			_send_keeper()
		var radius := s.footprint.size.length() * 0.5 + COLLAPSE_RADIUS
		threats.register(at, radius, 0.4, COLLAPSE_SECONDS, COLLAPSE_SIGHT * sight_scale_at(Vector2.INF, at), COLLAPSE_SOUND, &"collapse")
		var points: Array[Vector2] = [at]
		_react(points, radius, COLLAPSE_SOUND, at, &"collapse")
	if is_instance_valid(_town) and s in _town.bridges:
		# A way over the river just closed: everyone already walking needs a new plan.
		for p in citizens:
			if is_instance_valid(p) and p.is_alive() and p.mind == Person.Mind.FLEE:
				p.replan()
	if s.leaves_ruin():
		clear_ground(WalkGrid.solid_rect(s.footprint))
		var piled := piles.piles.size()
		piles.on_fall(s)
		if cordon != null:
			cordon.request(s, piles.centre(piles.piles.back()) if piles.piles.size() > piled else s.center())


## The sound of a body falling (v0.11.2, DeathVoices): positional, at the body. In a hushed town (or a hushed place: Pale
## Reign) nobody cries out, so the fall is all that is heard (a quiet kind's cue).
func _voice_death(p: Person, kind: StringName) -> void:
	if p.war_fight and kind == &"frenzy":
		return  # a soldier of the Crusade who falls to a weapon: the battle tells it (WarEar)
	var cues := deaths.heard(p.ground_pos, &"doom" if is_hushed() or is_hushed_at(p.ground_pos) else kind, p.soldier, _clock, p.is_child())
	if sfx == null:
		return
	for c: Array in cues:
		sfx.play(c[0], c[1])


## A blow you can hear (SoldierVoices): a soldier's spear or anyone else's fist, at the one struck.
func _on_struck(e: DummyEnemy, by: DummyEnemy) -> void:
	if sfx == null:
		return
	var who := by as Person
	var struck := e as Person
	if struck != null and struck.war_fight and who != null and is_instance_valid(who) and who.war_fight:
		return  # two of the Crusade's hosts: the battle tells its own blows (WarEar)
	var cue := soldier_voices.blow(who != null and is_instance_valid(who) and who.soldier, _clock)
	if cue != &"":
		sfx.play(cue, e.ground_pos)


func _on_killed(e: DummyEnemy, kind: StringName) -> void:
	var p := e as Person
	if p == null:
		return
	if p.soldier:
		killed_soldiers += 1
		_refill(p)
	else:
		killed_citizens += 1
	if kind == &"gone" or SILENT_KINDS.has(kind):
		return  # walked through a door of stars (The Far Gate), or taken by the Veil (take()): no cry, no body, nothing for the town to find
	_voice_death(p, kind)
	if City.current().pocket():
		return  # a pocket has no town to raise: a death there is a death, no alarm, no sweep, no keeper
	if kind == &"grave" or kind == &"borrowed":
		return  # the Walker's quiet kill: a body, a slump, no alarm (Borrowed Life's is no body at all)
	if is_veiled(p.ground_pos):
		return  # a death nobody sees (Unseen Hour)
	if kind == &"doom" or kind == &"dreamless":
		_doomed.append(p)  # seen or not, judged once the cast's other victims have fallen too (Dreamless's found body: the same rule)
		return
	var remain := remains.of_body(p) if remains != null else null
	if remain != null:
		remain.counted = not is_hushed()  # a hushed kill reaches here but raises no alarm: a body found later adds it
	if not is_hushed() and alarms.incident(p.ground_pos, suspicion.explains(kind)):
		_investigate(p.ground_pos)
	_hear_alarm(ALARM_KILL)
	_send_keeper()


## How near a death must be seen from (NightRules): DOOM_WITNESS times sight_scale (NightRules.DAY_SIGHT by day), less at night or
## (the law of the Veil) when the death at `at` lies in dusk (sight_scale_at(); INF: no place, the town's own scale).
func doom_witness(at := Vector2.INF) -> float:
	return DOOM_WITNESS * sight_scale_at(Vector2.INF, at)


## How near a death must be seen from by day, whatever the night: DOOM_WITNESS x NightRules.DAY_SIGHT. The directors that judge their own
## witnesses of a death (and place the men who are to see one) read this, as witness_reach(p, true) does.
static func day_witness() -> float:
	return DOOM_WITNESS * NightRules.DAY_SIGHT


## How far `p` sees a death or a power: a sweep man (`watch_far`) WATCH_SIGHT, scaled at night; anyone else DOOM_WITNESS, scaled at
## night (`day` true: the day's distance, DOOM_WITNESS x NightRules.DAY_SIGHT, whatever the night). The one rule every witness
## search asks; for a man who is not `watch_far` it is the reach the search had before. `at` (the law of the Veil): the death's place, so
## dusk at the witness or at it shortens the line (sight_scale_at()); INF, the town's own scale.
func witness_reach(p: Person, day := false, at := Vector2.INF) -> float:
	var scale := sight_scale if at == Vector2.INF else sight_scale_at(p.ground_pos, at)
	var plain := DOOM_WITNESS * (NightRules.DAY_SIGHT if day else scale)
	var far := p.watch_sight if p.watch_sight > 0.0 else WATCH_SIGHT  # (a trait's worker looks farther than a sweep man)
	return maxf(far * scale, plain) if p.watch_far else plain


## Whether the segment `a`-`b` crosses a live cordon's rope (false at once with none live): a lure through it fails.
func cordon_blocks(a: Vector2, b: Vector2) -> bool:
	return cordon != null and cordon.blocks(a, b)


## The nearest living person -- citizen or soldier, not inside -- within DOOM_WITNESS of `at`, or null: who saw a death
## there (v0.08: Silent Doom's witness rule, and The Warning's relay). `exclude` is never chosen. TempleReport._witness() keeps a
## copy of this search that passes over its own skip list (v0.11 M5): a change to the rule here belongs there too. One hidden from the
## watch (Corpse Guise, Cloak of Night: Person.hidden_from_watch()), a shadow, the dreaded and the blind (Veil: Person.veil_blind()) are no
## witness; `skip` (instance ids) are never chosen either.
func nearest_witness(at: Vector2, exclude: Person = null, skip: Dictionary = {}) -> Person:
	var best: Person = null
	var best_d := INF
	# The law of the Veil: dusk at the witness or at the death shortens each line on its own (witness_reach() at `at`,
	# sight_scale_at()); an empty ledger keeps the one reach for everyone.
	var each := mist != null or (dusk != null and dusk.count() > 0)
	for group: Array[Person] in [citizens, soldiers]:
		for p in group:
			if not is_instance_valid(p) or p == exclude or not p.is_alive() or p.inside or LawMark.unseen_by_all(p):
				continue
			if not p.statuses.is_empty() and (p.hidden_from_watch() or p.veil_blind()):
				continue
			if not skip.is_empty() and skip.has(p.get_instance_id()):
				continue
			if cordon != null and cordon.crew_blind(p, at):
				continue  # a cordon man looks outward: nothing inside his own rope is seen by him
			var d := p.ground_pos.distance_to(at)
			if d <= best_d and d <= witness_reach(p, false, at if each else Vector2.INF):  # a sweep man sees farther
				best = p
				best_d = d
	return best


## The nearest living person -- citizen or soldier, out of doors, awake, not in the god's hand, not guised, not unseen -- who saw a
## power land at `points` from OUTSIDE its danger: farther than `radius` from every point and within his reach of one (WATCH_SIGHT
## for a sweep man, else DOOM_WITNESS, both scaled at night and cut by a law's NO SIGHT). Ties go to the lower stagger. Null for
## none. `seen_at`, when given, gets the point he witnessed it at (the nearest to him). A man within `radius` of a point is that
## cast's own victim and no witness yet (R21: he tells only if he comes out alive): the people who qualify otherwise are put in
## `inside` (sorted by stagger) and the point nearest each in `inside_at`, when those are given.
func power_witness(points: Array[Vector2], radius: float, seen_at: Array[Vector2] = [], inside: Array[Person] = [],
		inside_at: Array[Vector2] = []) -> Person:
	var best: Person = null
	var best_d := INF
	var best_at := Vector2.INF
	var in_found: Array = []
	for group: Array[Person] in [citizens, soldiers]:
		for p in group:
			if not can_witness(p):
				continue
			var far := maxf(witness_reach(p), radius)
			var in_d := INF
			var in_pt := Vector2.INF
			var out_d := INF
			var out_pt := Vector2.INF
			for at in points:
				var d := p.ground_pos.distance_to(at)
				if d <= radius:
					if d < in_d:
						in_d = d
						in_pt = at
					continue
				if d > far or d > sight(p, at, witness_reach(p, false, at)):  # (the law of the Veil: dusk shortens the line)
					continue
				if d < out_d:
					out_d = d
					out_pt = at
			if in_pt != Vector2.INF:
				in_found.append([p, in_pt])
			elif out_pt != Vector2.INF and (best == null or out_d < best_d or (out_d == best_d and p.stagger < best.stagger)):
				best = p
				best_d = out_d
				best_at = out_pt
	seen_at.clear()
	if best != null:
		seen_at.append(best_at)
	inside.clear()
	inside_at.clear()
	in_found.sort_custom(func(x: Array, y: Array) -> bool: return (x[0] as Person).stagger < (y[0] as Person).stagger)
	for e: Array in in_found:
		inside.append(e[0])
		inside_at.append(e[1])
	return best


## Whether `p` could witness anything now (power_witness()'s filter, and witnesses_of()'s): a living person out of doors, awake, not
## in the god's hand, not guised and not unseen by all. Only reads.
func can_witness(p: Variant) -> bool:
	if not is_instance_valid(p):
		return false
	var q: Person = p
	return q.is_alive() and not q.inside and q.mind != Person.Mind.ASLEEP and not q.held_by_god() and not q.guised() \
		and not LawMark.unseen_by_all(q)


## Everyone -- citizen or soldier -- who saw something at `points` (Tier 2 groundwork: WitnessLog): every person who can_witness(),
## is not in `exclude`, and stands within sight of one point. `sight_reach` is the day's sight of the thing seen, shortened by dusk or
## night on the line (sight_scale_at()); WITNESS_REACH asks each man's own witness_reach() instead (a death). A law's NO SIGHT cuts
## either (sight()). `subjects` (a quiet cast, pre-flight B2: its subjects are its audience): the asleep and those in the god's hand count
## too, since the cast has already taken them when it is reported (Rules.cast_made comes after the effect is built). Sorted by stagger.
## Only reads.
func witnesses_of(points: Array[Vector2], sight_reach: float, exclude: Array[Person] = [], subjects := false) -> Array[Person]:
	var out: Array[Person] = []
	if points.is_empty():
		return out
	for group: Array[Person] in [citizens, soldiers]:
		for p in group:
			if not (can_witness(p) or (subjects and _taken_witness(p))) or (not exclude.is_empty() and exclude.has(p)):
				continue
			for at in points:
				var reach := witness_reach(p, false, at) if sight_reach < 0.0 else sight_reach * sight_scale_at(p.ground_pos, at)
				if p.ground_pos.distance_to(at) <= sight(p, at, reach):
					out.append(p)
					break
	out.sort_custom(func(a: Person, b: Person) -> bool:
		return a.stagger < b.stagger or (a.stagger == b.stagger and a.get_instance_id() < b.get_instance_id()))
	return out


## can_witness() but for being asleep or in the god's hand (witnesses_of()'s `subjects`).
func _taken_witness(p: Variant) -> bool:
	if not is_instance_valid(p):
		return false
	var q: Person = p
	return q.is_alive() and not q.inside and not q.guised() and not LawMark.unseen_by_all(q)


## Silent Doom's dead (v0.05), judged after all of a cast's victims have fallen (so they never witness each other):
## nobody living within DOOM_WITNESS, and the town never knows; otherwise those near panic at a small danger and the
## death raises the alarm like any other. The seen victims are reacted to together (v0.07.1): with no cap a cast can
## take a crowd, and a witness among them would otherwise panic -- and plan a fresh path -- once for each.
func _settle_doom() -> void:
	if _doomed.is_empty():
		return
	var dead := _doomed
	_doomed = []
	if not _doom_answers.is_empty():
		_answer_doomed(dead)
	var own := _doom_dusk
	_doom_dusk = {}
	var seen_at: Array[Vector2] = []
	for v in dead:
		if not is_instance_valid(v):
			continue
		var at := v.ground_pos
		var seen := _doom_witness(v, own) != null
		if not seen:
			continue
		var body := remains.of_body(v) if remains != null else null
		if body != null:
			body.counted = true  # a doom judged seen wrote its incident and alarm below: a found body adds none (R18)
		if sweep != null:
			sweep.on_seen(at)
			sweep.request(at)
		threats.register(at, 0.6, 0.3, 3.0, doom_witness(at), DOOM_WITNESS + 1.0, &"doom")
		seen_at.append(at)
		if alarms.incident(at):
			_investigate(at)
		_hear_alarm(ALARM_KILL)
	if not seen_at.is_empty():
		_react(seen_at, 0.6, DOOM_WITNESS + 1.0, seen_at[0], &"doom")
	_send_keeper()


## A level-5 Silent Doom asks for its victim's witness (VL8): `answer` is called once with whoever the settle names as `victim`'s witness
## (the answer may take him). Forgotten when the settle has named the witnesses, or by unanswer_doom().
func answer_doom(victim: Person, answer: Callable) -> void:
	if victim != null and answer.is_valid():
		_doom_answers.append([victim, answer])


## Takes back every victim `answer` was registered for (a cast ending before it struck).
func unanswer_doom(answer: Callable) -> void:
	var keep: Array = []
	for e in _doom_answers:
		if e[1] != answer:
			keep.append(e)
	_doom_answers = keep


## _settle_doom(), before it judges: every registered victim among `dead` (in order) names his nearest witness first (nobody is
## answered before all are named: a chain of deaths is one hop); then each distinct witness (first naming wins) is answered once.
func _answered_witnesses(dead: Array[Person]) -> Array:
	var named: Array = []  # [witness, answer], in the order named
	var seen := {}
	var rest: Array = []
	for e in _doom_answers:
		var v: Person = e[0] if is_instance_valid(e[0]) else null
		if v == null or not dead.has(v):
			if v != null:
				rest.append(e)  # not dead (spared by a Deathless): keeps its place until its cast takes it back
			continue
		var w := _doom_witness(v, _doom_dusk)
		if w != null and not seen.has(w.get_instance_id()):
			seen[w.get_instance_id()] = true
			named.append([w, e[1]])
	_doom_answers = rest
	return named


## A Silent Doom lays its dusk patch `id` where it struck `victims` (SilentDoom, VeilParts.land()): their deaths are judged as if that
## patch were not laid (_doom_witness()).
func own_dusk(victims: Array, id: int) -> void:
	if id <= 0:
		return
	for v in victims:
		if is_instance_valid(v):
			_doom_dusk[v.get_instance_id()] = id


## The nearest witness of doomed `v`'s death (nearest_witness() where he lies), `own` the victims' own dusk patches (_doom_dusk). Ruling (user, 2026-12-01): a Silent Doom's deaths are
## judged as though that doom's own dusk patch were not laid -- the town's sight there is sight_scale_at() without it (by day
## DOOM_WITNESS x 0.75 = 1.5, wider than the doom's own circle); any other dusk (another doom's patch, Shadow Play's, a blighted
## foothold) still shortens the line, and at NIGHT or under Evernight the town's own 0.45 holds (0.9: nobody beyond the circle sees).
func _doom_witness(v: Person, own: Dictionary) -> Person:
	if dusk == null:
		return nearest_witness(v.ground_pos)
	var was := dusk.passed_over
	dusk.passed_over = int(own.get(v.get_instance_id(), 0))
	var w := nearest_witness(v.ground_pos)
	dusk.passed_over = was
	return w


func _answer_doomed(dead: Array[Person]) -> void:
	for n in _answered_witnesses(dead):
		var w: Person = n[0] if is_instance_valid(n[0]) else null
		var answer: Callable = n[1]
		if is_instance_valid(w) and answer.is_valid():
			answer.call(w)


## Something built mid-mission (v0.06): the gate spots are found again round it; a thorn wall is noticed.
func _on_structure_added(s: Structure) -> void:
	_spots.clear()
	if s.role != &"thorns":
		return
	if _clock - _thorn_alarm_at > THORN_WALL:
		_thorn_alarm_at = _clock
		add_alarm(THORN_ALARM)
	for p in citizens:
		if is_instance_valid(p) and p.is_alive() and not p.night_indoors 				and p.ground_pos.distance_to(s.center()) <= THORN_LOOK * sight_scale_at(p.ground_pos, s.center()):
			p.observe(s.center())


## Blight (v0.05): a gate jams for GATE_JAM seconds. (Veil, spec 11.1: Blight raises no alarm any more; BLIGHT_ALARM is no longer
## added -- the jam is the gate's use gone, not an alarm.)
func _on_blighted(s: Structure) -> void:
	if s.kind == Structure.Kind.GATE:
		_jams[s] = _clock + GATE_JAM


func _free_jams() -> void:
	if _jams.is_empty():
		return
	for g in _jams.keys():
		if _clock >= float(_jams[g]):
			_jams.erase(g)
			if is_instance_valid(g):
				_env.unblight(g)


## The Citadel reports every hit that takes health; the first one is the alarm bell.
func _on_citadel_health(_fraction: float) -> void:
	if _citadel_hit:
		return
	_citadel_hit = true
	suspicion.know("the Citadel is struck")
	_hear_alarm(ALARM_CITADEL_HIT)
	rally()


## Order breaks down (the Citadel fell, or stability ran out; Rules calls this).
func order_collapses() -> void:
	if alarms.collapsed:
		return
	alarms.collapsed = true
	alarms.update(alarm, threats.active_count(), _clock)


func _on_citadel_fallen() -> void:
	guard_jobs.close()
	order_collapses()
	for p in soldiers:
		if is_instance_valid(p) and p.is_alive() and p.corps == Person.Corps.NONE:
			p.hold_ground()
