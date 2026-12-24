class_name CrusadeDirector
extends MissionDirector
## Halcyon's crusade at our gate (Crusade War spec 6, 7.1, CW10, CW11, CW19, CW31, CW32): the battle on the War Field. The host Halcyon sends
## (CrusadeMuster) marches the road from its camp to the ford, the line and the gate with a ram and a Champion; our Faithful Host (the town's
## believer militia) holds the line, the hill and the gate; the god turns it with powers. Everything on the field is a director-owned WarSquad of
## Persons on two `side`s (no town duty), and the director runs the stage table (spec 6.1) on the battle clock, both morale bars (WarMorale),
## the War Priests' Sanctified Ground (WarSanctum), the ram and our gate (WarRam) and the side marks and streaks (WarMarks, WarShots).
## Won: Halcyon's morale at 0, or the field cleared after wave 3. Lost: the gate broken, our morale at 0, or dawn. The win is judged first in every step (CW11).
## No random number is drawn here: squads, spawns, orders and the schedule are fixed; the field's NightVariety draw was made before the town
## was built (WarFieldCity.draw()), and each figure's own rng is seeded from the director's own fixed generator, never the crowd's.
##
## Pace (WALK_SPEED 0.6 units/s, so the camp to the ford is 35 s at pace 1.0): the vanguard and the ram set out at 0:00, the crossbows
## halt at the ford at 0:30 and shoot, the knights ride at 0:45, the second wave leaves the camp at 2:00 and the Champion at 2:30.
## Unhindered, the ram stands at our gate at 200 s and the eighth blow falls at about 232 s.

enum Phase { BATTLE, WON, LOST }

const BenchProf := preload("res://src/core/bench_prof.gd")

# --- the stage table (spec 6.1), seconds on the battle clock -------------------------------------------------------------------------
## The host breaks camp and starts down the road (the first thing it does; the muster forms up before).
const HOST_MOVES_AT := 0.0
## (CW3-10: the brawlers no longer run out at 20 s; they are the flank guard and hold their posts.)
## Halcyon comes in three waves (CW-P16): the foot and the ram at 0:00, the pikes, crossbows and flagellants at WAVE2_AT, the knights and the Champion with his
## priest and guard at WAVE3_AT. Every wave advances until it is engaged.
const SECOND_WAVE_AT := 84.0
const KNIGHTS_AT := 168.0
const CHAMPION_AT := 168.0
## Halcyon's marching figures go this much faster than their unit table's pace (a wave crosses the field in about a minute).
const WAVE_PACE := 2.0
## The squads of a wave leave the camp this far apart, so the fights begin one after another (CW-P16: no long quiet while Halcyon stands).
const WAVE_STAGGER := 14.0
## Battalions (CW2-4) leave the camp this far apart: the three squads of a block march as one, so a wave sends fewer, bigger fights, further apart than the lone squads did.
const BATTALION_STAGGER := 28.0
## Seconds with no engagement before Halcyon's holding squads close on our line (CW-P20).
const PUSH_AFTER := 20.0
## A crusader who reaches the west edge while Halcyon's morale is below this leaves the field (CW28).
const LEAVE_MORALE := 30.0
const CHAMPION_WOUNDS := 3
## The Champion is felled by the god's powers (three wounds, or frail and then any blow), not by the militia's blades: his health is this many times a
## soldier's two (CW-P4); the frail still fall to the first blow.
const CHAMPION_HEALTH := 40.0
## The first War Priest chants this long after the start; each next one CHANT_STAGGER later, so no two rings fall together.
const FIRST_CHANT := 30.0
const CHANT_STAGGER := 7.0
## The footman squads that set out at 0:00 with the flagellants; the other footmen wait for the second wave.
const VANGUARD_LINES := 2
const RAM_REACH := 1.0
const WARN_REPEAT := 10.0
## The Champion within this of one of ours costs our morale (CHAMPION_PER_SECOND).
const NEAR_LINE := 6.0
## A god's kill within this of one of ours gives our morale back.
const GOD_NEAR := 10.0
const LOOK := 0.25
## A dev or behaviour_check run with no muster on its def (CW-P3): Aldermere at 198 believers, no veterans.
const DEV_TOWN := "aldermere"
const DEV_BELIEVERS := 198
## The director's own generator seeds each figure's rng (never the crowd's).
const SEED := 20261214
## Every timed wait of the battle is at most this (the spec's rule: no wait over 60 s).
const LONGEST_WAIT := 60.0
## Where our spear line stands across the road (x): before the gate, far enough past the ford that the host meets it in the open.
const LINE_X := 31.0
## Our veterans stand this far before the spear line, the centre of the front rank (CW3-9; was a shield rank before the line).
const VET_FRONT := WarDeploy.VET_FRONT
## Crusade War 3 (CW3-8, CW3-10, CW3-7): where Halcyon's front rank halts before ours (one spear's reach), how far from its post a flank guard goes out, and the banner of a broken member.
const CONTACT_GAP := 0.9
const FLANK_REACH := 5.0
const BANNER_LINE_BREAKS := "THE LINE BREAKS %s"
const BANNER_NAMED_FALLS := "%s FALLS"
const LINE_PLACES := {"left": "ON THE LEFT", "centre": "IN THE CENTRE", "right": "ON THE RIGHT"}
## A wave advances to this far short of our line and fights what comes within its sight (CW-P16: it is engaged, not besieging; the halt-short of CW-P14 is
## only where a wave has reached our line).
const HOST_STANDS_SHORT := 3.5
## The brawlers run out only at a squad that has come this close to our line (alone in the open they are cut down for nothing).
const BRAWL_REACH := 26.0
## The militia are farmers with spears: their blows land this share as often as a crusader's (CW-P6; balance knob).
const MILITIA_BLOW := 0.5
## Crusaders in plate: their health is this many times the unit table's, bearers and priests excepted (CW-P6; balance knob).
const PLATE := 2.5
## Each War Priest walks this far to one side of his escort's middle, by turns, so the rings of three neighbours' squads never touch.
const PRIEST_ASIDE := 2.5

# --- the words (spec 0, 3.2, 6.1, 6.2) ------------------------------------------------------------------------------------------------
const STEP_RAM := "Break the ram"
const STEP_SPIRIT := "Break their spirit"
const STEP_CHAMPION := "Fell the Champion"
const STEP_GATE := "Hold the gate"
const BANNER_MARCH := "HALCYON'S CRUSADE MARCHES ON %s"
const BANNER_KNIGHTS := "THE KNIGHTS CHARGE THE %s FLANK"
const BANNER_SECOND := "THE SECOND WAVE CROSSES"
const BANNER_CHAMPION := "THE CHAMPION RIDES"
## Said with the wave's horn and dust, TELEGRAPH seconds before it leaves camp.
const BANNER_DUST_SECOND := "DUST ON THE ROAD - THE SECOND WAVE COMES"
const BANNER_DUST_ZEALOT := "THE ZEALOT SOUNDS HIS HORNS EARLY - THE SECOND WAVE COMES"
const BANNER_DUST_THIRD := "HORNS IN THE CAMP - THE KNIGHTS AND THE CHAMPION COME"
const BANNER_RAM_AT := "THE RAM IS AT THE GATE"
const BANNER_RAM_WRECKED := "THE RAM IS WRECKED"
const BANNER_RAM_STANDS := "THE RAM STANDS - ITS CREW IS GONE"
const BANNER_DAWN := "DAWN - THE CRUSADE HOLDS THE FIELD"
const BANNER_WON := "THE CRUSADE IS BROKEN"
const BANNER_GATE := "THE GATE IS BROKEN"
const BANNER_ROUTED := "THE HOST BREAKS"
const BANNER_CHAMPION_DOWN := "THE CHAMPION IS FELLED"
const BANNER_CREW_TURNED := "THE RAM'S CREW LAY DOWN THE RAM"
const BANNER_TURNED := "THE %s FOLLOW THEIR BANNER TO YOU"
## What a turned squad is called in the banner, by its unit.
const TURN_NAMES := {"H1": "CRUSADERS", "H2": "PIKEMEN", "H3": "CROSSBOWMEN", "H5": "ZEALOTS", "H4": "KNIGHTS", "H10": "RIDERS"}
const TAG_RAM_BLOWS := "RAM - GATE %d"
const TAG_CHAMPION := "CHAMPION"
const TAG_PRIEST := "WAR PRIEST"
const TAG_SANCTIFYING := "SANCTIFYING %d"
const TAG_BEARER := "STANDARD BEARER"
const TAG_PROPHET := "OUR PROPHET"
## Crusade War 3 (Task 9): the commanders' tags (WarCommander.TAGS is the family); each counts or names what he is about to do.
const TAG_EARLY := "EARLY CHARGE %d"
const TAG_ESCORT := "ESCORT"
const TAG_SIEGE_HOLDS := "SIEGE HOLDS %d"
const TAG_HUNTERS := "HUNTERS - %s"
const BANNER_SIEGE_GOES := "THE ENGINES STRIKE - THE SIEGE-MASTER'S HOST ADVANCES"
const BANNER_HUNT := "THE HUNTERS RUN FOR %s"
const EARLY_TAG_SECONDS := 10.0
const GOAL_UNNAMED := "from the town"
const WORDS_BLIGHT := "BLIGHT - THE RAM ROTS"
## Crusade War 2 (Task 6): Halcyon's tools. No power is named in any of them (MissionVerbs).
const BANNER_TOWER_ROLLS := "A SIEGE TOWER ROLLS WITH THE SECOND WAVE"
const BANNER_CATAPULT_ROLLS := "A CATAPULT ROLLS UP THE ROAD"
const BANNER_TOWER_DOCKED := "THE SIEGE TOWER IS AT THE WALL"
const BANNER_TOWER_LANDED := "ITS LOAD STANDS ON THE WALL"
const BANNER_UNBAR := "THE LOAD UNBARS THE GATE"
const BANNER_TOWER_WRECKED := "THE SIEGE TOWER IS WRECKED"
const BANNER_TOWER_CREW_TURNED := "THE TOWER'S CREW LAY IT DOWN"
const BANNER_CATAPULT_WRECKED := "THE CATAPULT IS WRECKED"
const BANNER_CATAPULT_WALL := "THE CATAPULT TURNS ON THE WALL"
const BANNER_CATAPULT_TURNED := "THE CATAPULT'S CREW TURN IT ON HALCYON"
const TAG_RIDERS := "RIDERS %d"
const TAG_CAPTAIN := "RIDERS' CAPTAIN"
## The wall walk where the tower's load stands: a figure of it within this of the dock, at or past the wall's face, counts for the unbar (one lifted off the wall does not).
const WALL_X := 35.0
const WALL_REACH := 3.5
## Polish lane M: a wave's horn and dust plume sound this long before the wave leaves camp (the telegraph), and the music's heat for each tier of the battle
## (Music.set_intensity: the base stem from 0.2, the drums from 0.33, the lead from 0.66; the chase stems play under 0.66 while the Champion rides).
const TELEGRAPH := 8.0
const HEAT_OPENING := 0.12
const HEAT_WAVE_1 := 0.32
const HEAT_WAVE_2 := 0.5
const HEAT_WAVE_3 := 0.6
const HEAT_AFTER_CHAMPION := 0.85
## The militia cheer at most this often when the god casts (seconds on the battle clock).
const CHEER_EVERY := 5.0

## A battle moment worth a sound (WarSound maps `kind` to a cue): WarSound's own kinds, and where it happens.
signal cue(kind: StringName, at: Vector2)

var phase := Phase.BATTLE
var field: WarField
var muster: CrusadeMuster
var morale := WarMorale.new()
var sanctum := WarSanctum.new()
var ram: WarRam
var marks: WarMarks
var shots: WarShots
var dust: WarDust
var banners: WarBanners
var champion: Person
var prophet: Person
var priests: Array[Person] = []
var bearers: Array[Person] = []
## Halcyon's squads and ours, in muster order (priests, bearers, the Champion and his guard are squads of their own).
var halcyon: Array[WarSquad] = []
var ours: Array[WarSquad] = []
## The blocks of both sides (CW2-1): up to three squads of one unit, one role and one wave under one banner. A squad outside every block is a plain squad.
var battalions: Array[WarBattalion] = []
## Seconds on the battle clock.
var elapsed := 0.0
## The bench (`--bench`): nobody falls, both morale bars stay full, and the night never ends, so the frames are timed against the whole field.
var benching := false

var _art: WarFieldArt
var _seeds := RandomNumberGenerator.new()
var _reason := ""
var _gate_broken := false
## squad -> the muster's role for it ("line", "hold", "shoot", "vanguard", "flank", "guard", "crew", "priest", "bearer", "champion", "gate", ...).
var _role := {}
## squad or battalion -> {"pts": Array[Vector2], "i": int, "then": Order, "to": Variant}: the road a squad (or a block, under its first member) walks, a waypoint at a time.
var _routes := {}
var _wave := {}
## priest or bearer squad -> the body squad he walks with (null: with the Champion).
var _hosts := {}
var _fig := {}
var _stage := {}
var _wounds := 0
## The squads that arrive with wave 3 (the Champion's guard, his priest and himself), not spawned until then (CW-P17), and whether he has been felled.
var _late: Array[Dictionary] = []
var _champ_down := false
## squad or battalion -> the battle second it leaves camp (its wave's start plus its place in the wave).
var _go_at := {}
## Squads of Halcyon's that a Mind Whisper turned to our side for good (CW-W9): their dead are no loss of ours.
var _turned := {}
## Mind Whisper casts on a bearer or a crewman waiting to be judged ({who, at}).
var _pending_whispers: Array[Dictionary] = []
## Engagement (CW-P16): the last second a fight began or a figure fell, and the longest stretch with none while Halcyon still stood.
var _last_engage := 0.0
var _gap_max := 0.0
var _fighting := 0
var _last_push := 0.0
## Task 8: the number of the power cast now (cast_begin), and the cast that dealt the Champion's last wound: one cast is one wound, as it is one ram blow.
var _cast_no := 0
var _wound_cast := -1
var _marked := {}
var _fled := {}
var _max_hp := {}
var _crew_squad: WarSquad
var _warn_in := 0.0
var _warn_last := ""
var _near_t := 0.0
var _look_t := 0.0
var _leave_t := 0.0
var _heal_t := 0.0
var _steps := {"ram": false, "spirit": false, "champion": false, "gate": false}
var _killed_hooked := false
## The HUD's views, rebuilt on the look tick (they are asked for every frame).
var _tags_cache: Array[MapTag] = []
var _rows_cache := PackedStringArray()
var _marks_cache := {}
var _bar_cache := {}
var _snd: WarSound
var _moments: WarMoments
## The waves whose horn has sounded (1: the second, 2: the third), the squads that have routed, and when the militia last cheered.
var _told := {}
var _routed := {}
var _cheer_at := -99.0
## The priests whose ring lay at the last look (a new ring is a chant heard).
var _ringed := {}
## Crusade War 2 (Task 5): the position our host stands at now (WarDeploy.anchors), its perks, the works on the field (null for none), our squads' places
## in it (for placing them again), the fallen and the banners counted for the report, the oil's heat, what the Faith paid for the works, the pace-hold key.
var _anchors := {}
var _perks := {}
var works: WarWorks
var _ours_plan: Array[Dictionary] = []
## Crusade War 3: a block or squad of Halcyon's foot on its way to the point where it presses our line (mover -> point; it takes the PRESS order on arriving), and our squads whose line has broken (squad -> true).
var _press_to := {}
var _line_broken := {}
var _fallen_ours := 0
## Ranks that fell since the last look (the engagement gap counts them as deaths) and the cast number each fallen crusader's power death is booked to (instance id -> cast; blows of the war are not here).
var _rank_deaths := 0
var _death_cast := {}
## Crusade War 3 (Task 8): the ids of the named veterans who fell (once each), who stands where (id -> Person), and the ledger our squads share so a foe is credited once.
var _named_fell: Array[int] = []
var _named_at := {}
var _kill_ledger := {}
var _banners_taken := 0
var _oil_heat := {}  # the oil's heat in whoever stands in a lit patch, by instance id (BURN_KILL kills)
var _bolt_men := {}
## Crusade War 3 (CW3-16 to CW3-23): our archers on the wall walk in two perched squads (north, south of the gate), each figure's slot on it, the figures gliding along it to a new slot
## (instance id -> slot, for both: a figure may be freed while he has one), when each figure of the deck melee may strike again, whether the tower's give-way has been called, whether the catapult's turn on the wall was told, and the mounted
## figures of Halcyon's (the archers shoot a rider or a knight before a footman).
var wall_archers: Array[WarSquad] = []
var _wall_slot := {}
var _gliding := {}
var _deck_next := {}
var _gave_way := false
var _wall_told := false
var _mounted := {}
var _weapon_blow := false  # true while a stone or a deck blow of Halcyon's is being dealt: its frenzy death is a crusader's
var _hold_key := 0
## How far a tool crewman stands from any living War Priest or Standard Bearer (spec 0: three neighbouring rings never fall within 3.2).
const RING_APART := 3.2
## Crusade War 2 (Task 6), Halcyon's tools: the siege tower and the catapult (engines in the crowd's field like the ram), the riders' squad and its captain, the squads that man them,
## the tool squads waiting for wave 2 and the riders waiting for their hour, the gate's blows left (the ram's and the tower's unbar share it), and the figures no militia blade
## picks (person -> {"engine": the engine they serve, "load": whether they are the tower's load}).
var tower: WarTower
var catapult: WarCatapult
var riders: WarSquad
var captain: Person
var _tower_crew: WarSquad
var _tower_load: WarSquad
var _cat_crew: WarSquad
var _tools_late: Array[Dictionary] = []
var _riders_entry := {}
var _gate := WarRam.GATE_BLOWS
var _guarded := {}
var _plume_t := 0.0
## Crusade War 3 (Task 9, CW3-31 to CW3-36): the commander's plan (WarCommander.plan, read once at _begin; the Marshal's is CW2's numbers), when wave 2 leaves, the Siege-master's escorts
## (squad -> the engine it walks beside), his halted movers, the clock of his wait (-1: no mover has halted yet), whether it is over and how many stones the catapult has thrown; the
## Hunter's quarry among our named veterans ({"p", "rank"}, best first) and which of Halcyon's squads the hunt has gathered.
var _plan := {}
var _second_at := SECOND_WAVE_AT
var _escorts := {}
var _held := {}
## The rear rank of our line, looked up every REAR_LOOK seconds for the riders' and knights' goals (positions), and when it was looked up.
var _rear_cache: Array[Vector2] = []
var _rear_at := -1.0
const REAR_LOOK := 0.5
var _siege_clock := -1.0
var _siege_done := false
var _stones := 0
var _quarry_named: Array[Dictionary] = []
var _hunted := {}


func _begin() -> void:
	var city := City.current()
	field = (city as WarFieldCity).field if city is WarFieldCity else WarField.fixed([0, 0, 0, 0, 0])
	var from_def: CrusadeMuster = rules.mission.muster if rules != null and rules.mission != null else null
	muster = from_def if from_def != null else CrusadeMuster.make(DEV_TOWN, DEV_BELIEVERS, 0)
	var town_id: String = muster.town if muster.town != "" else DEV_TOWN
	if rules != null and rules.mission != null and rules.mission.goal.contains(GOAL_UNNAMED):
		rules.mission.goal = rules.mission.goal.replace(GOAL_UNNAMED, "from %s" % Conquest.town_name(town_id))  # a --play night has no GodNight def: name the muster's town
	_plan = WarCommander.plan(muster.commander)  # CW3-31: every knob of the temperament is read here, once
	_second_at = float(_plan.second_wave_at)
	morale.setup(muster.total(CrusadeMuster.OURS_SIDE), muster.total(CrusadeMuster.CRUSADE_SIDE))  # (CW4 A2: a death is a share of the whole host, fighters and ranks)
	morale.theirs_floor = 1.0  # CW-P21: no break before wave 3 is on the field
	_seeds.seed = SEED
	WarPalette.set_god_colour(_god_colour())
	if crowd != null:
		crowd.flee_rule = _flee_rule
		if crowd.remains != null:
			crowd.remains.material = WarPalette.material()  # a militia corpse keeps the key-green swap (no raw #3cff3c on the dead)
		if is_instance_valid(crowd._field):
			crowd._field.enemy_killed.connect(_on_killed)
			_killed_hooked = true
	if town != null and town.pocket_art is WarFieldArt:
		_art = town.pocket_art as WarFieldArt
		marks = WarMarks.new()
		marks.name = "WarMarks"
		marks.z_index = WarFieldArt.FLAT_Z + 1  # on the ground, under every figure
		_art.add_child(marks)
		_art.attach(town, self, crowd)  # polish B: the battle's scars and the sky to dawn
		shots = WarShots.new()
		shots.name = "WarShots"
		shots.z_index = 1
		_art.add_child(shots)
		dust = WarDust.new().setup(self, town.look != Town.Look.DAY)
		dust.name = "WarDust"
		dust.z_index = WarFieldArt.FLAT_Z + 1  # on the ground, under every figure
		_art.add_child(dust)
		banners = WarBanners.new().setup(self)
		banners.name = "WarBanners"
		banners.z_index = 1  # above the figures: the colours lead the column
		_art.add_child(banners)
		if ctx != null and ctx.sfx != null:
			_snd = WarSound.new().setup(self, ctx)
			_art.add_child(_snd)
		if ctx != null:
			_moments = WarMoments.new().setup(self, ctx)
			_art.add_child(_moments)
	_hold_key = get_instance_id()
	_perks = WarDeploy.perks("gate")  # (the wall's reach and cover hold at every position)
	_anchors = WarDeploy.anchors(field, "gate")  # the host stands at the gate until stand_at says otherwise
	Person.blade_kills.clear()  # (a battle that ended with no teardown leaves no stale ids to the next)
	_spawn_halcyon()
	_spawn_ours()
	for r: Dictionary in _routes.values():  # (CW3-8: where Halcyon's foot halts depends on whether our front rank has its veterans: the routes are made again now that ours stands)
		if r.has("ts"):
			r.to = _route_to(r)
			r.pts = _route_pts(r)
	_make_ram()
	_wire_orders()
	_name_quarry()
	_escort_ram()
	for p: Person in _fig.keys():
		_max_hp[p] = p.health
	_refresh_views()
	_banner(BANNER_MARCH % Conquest.town_name(town_id).to_upper())
	if commander() != WarCommander.MARSHAL:
		_banner(WarCommander.led_by(commander(), muster.commander_name).to_upper())  # the leader, so the player sees whose battle this is
	cue.emit(WarSound.MARCH, field.champion_start())
	_lanes_begin()


## Mission calls `_unhook_collapse()` (the base's own listener) just before this, at every start and every next night: teardown() does not call super.
func teardown() -> void:
	if crowd != null and is_instance_valid(crowd):
		crowd.flee_rule = Callable()
		crowd.hole_check = Callable()
		if crowd.remains != null:
			crowd.remains.material = null
		if _killed_hooked and is_instance_valid(crowd._field) and crowd._field.enemy_killed.is_connected(_on_killed):
			crowd._field.enemy_killed.disconnect(_on_killed)
	_killed_hooked = false
	_bridges_clear()
	if is_instance_valid(ram):
		if is_instance_valid(crowd) and is_instance_valid(crowd._field):
			crowd._field.remove(ram)
		if ram.is_inside_tree():
			ram.queue_free()
		else:
			ram.free()
	ram = null
	if _site != null:
		_site.teardown()
		_site = null
	_builders_sq = null
	_builder_pace.clear()
	_builder_slot.clear()
	_builder_rank.clear()
	if is_instance_valid(works):
		if works.is_inside_tree():
			works.queue_free()
		else:
			works.free()
	works = null
	for engine: Variant in [tower, catapult]:
		if is_instance_valid(engine):
			if is_instance_valid(crowd) and is_instance_valid(crowd._field):
				crowd._field.remove(engine)
			if (engine as Node).is_inside_tree():
				(engine as Node).queue_free()
			else:
				(engine as Node).free()
	tower = null
	catapult = null
	riders = null
	captain = null
	_tower_crew = null
	_tower_load = null
	_cat_crew = null
	_tools_late.clear()
	_riders_entry = {}
	_guarded.clear()
	_oil_heat.clear()
	_ours_plan.clear()
	_press_to.clear()
	_wraps.clear()
	_wrap_fit_hints.clear()
	_wrap_told.clear()
	_wrap_t = 0.0
	wrap_log.clear()
	_line_broken.clear()
	_escorts.clear()
	_held.clear()
	_rear_cache.clear()
	_rear_at = -1.0
	_hunted.clear()
	_host_teardown()
	_quarry_named.clear()
	_named_at.clear()
	_named_fell.clear()
	_kill_ledger.clear()
	_death_cast.clear()
	_rank_deaths = 0
	Person.blade_kills.clear()
	_bolt_men.clear()
	wall_archers.clear()
	_wall_slot.clear()
	_gliding.clear()
	_deck_next.clear()
	_mounted.clear()
	if is_instance_valid(_moments):
		_moments.teardown()
	for n: Node in [marks, shots, dust, banners, _moments]:
		if is_instance_valid(n):
			if n.is_inside_tree():
				n.queue_free()
			else:
				n.free()
	marks = null
	shots = null
	dust = null
	banners = null
	_snd = null
	_moments = null
	_told.clear()
	_routed.clear()
	_ringed.clear()
	for b in battalions:
		b.dissolve()  # the squads' Callables capture the block: break the cycle
	battalions.clear()
	halcyon.clear()
	ours.clear()
	_routes.clear()
	_go_at.clear()
	_turned.clear()
	_pending_whispers.clear()
	WarPalette.reset()  # the battle's god colour and material go with it, on a win, a loss or an abandon alike


## The Mission Info Panel's pictures on this night (the spots of MissionInfo.CRUSADE); anything else is the default's.
func info_spot(key: String) -> Dictionary:
	var s := CrusadeInfo.spot(self, key)
	return s if not s.is_empty() else super.info_spot(key)


# --- the muster ----------------------------------------------------------------------------------------------------------------------

func _god_colour() -> Color:
	var type := rules.mission.god_type if rules != null and rules.mission != null else ""
	if type == "":
		type = god_hint  # a --play night's def names no god (the type came from the command line)
	return GodSelectScreen.GOD_COL.get(type, WarPalette.DEFAULT_GOD)


static func _spec(unit: String, n: int, role: String, tint: Color) -> Dictionary:
	return {"tint": tint, "members": [{"unit": unit, "design": WarUnits.design(unit), "n": n, "role": role, "stats": WarUnits.stats(unit)}]}


func _squad(side: int, unit: String, n: int, role: String, at: Vector2, kind: String, ranks := 0) -> WarSquad:
	var tint := Color("e8d9a0") if side == WarSquad.SIDE_HALCYON else WarPalette.god_colour()
	var sq := WarSquad.make(self, side, _spec(unit, n, role, tint), at, halcyon.size() + ours.size(), marks, _seeds)
	_role[sq] = kind
	(halcyon if side == WarSquad.SIDE_HALCYON else ours).append(sq)
	for p in sq.members():
		_dress_figure(sq, p, unit, side)
	if side == WarSquad.SIDE_OURS:
		sq.blow_cut = _crest_edge
	if side == WarSquad.SIDE_HALCYON:
		sq.extra_aura = _aura_halcyon
		sq.blow_cut = _cut_halcyon
		if unit == WarUnits.H3:
			sq.prefer = _prefer_crossbow
	else:
		sq.extra_aura = _aura_ours
		sq.blow_base = MILITIA_BLOW
		sq.kill_ledger = _kill_ledger
		sq.prefer = _prefer_wall_archer if unit == WarUnits.F2 else _prefer_fighter
	sq.passive = kind == "crew" or kind == "tower_crew" or kind == "tower_load" or kind == "cat_crew"
	# CW3-3, CW3-8: our spears and veterans and Halcyon's line footmen and pikes hold a shield line; the flagellants charge as a loose mob; our brawlers are the flank guard (loose, leashed to FLANK_REACH)
	sq.hold_line = (side == WarSquad.SIDE_OURS and (kind == "line" or kind == "gate")) or (side == WarSquad.SIDE_HALCYON and (kind == "line" or kind == "hold"))
	sq.loose = kind == "vanguard" or (side == WarSquad.SIDE_OURS and kind == "charge")
	if side == WarSquad.SIDE_OURS and kind == "charge":
		sq.loose_leash = FLANK_REACH
	sq.rout_to = field.gate_front() if side == WarSquad.SIDE_OURS else field.road()[0]  # a broken squad runs home: ours to the gate, theirs back to the camp
	if ranks > 0:
		_host_ranks(sq, unit, side, ranks)
	return sq


## Everything a figure of `unit` wears into the war that is his own, not his squad's (CW4 A2): the figure's mark, his shot layer, Halcyon's plate, the sanctum's shelter or the Champion's wounds, the bolt or the mount, our host's
## deathless clause, and his full health. A spawned figure and a rank woken into the host are dressed by it alike, so a woken man's stats equal a spawned man's.
func _dress_figure(sq: WarSquad, p: Person, unit: String, side: int) -> void:
	var role := sq.role_of(p)
	_fig[p] = true
	if p.fight_reach > 1.0 and shots != null:
		p.shot_layer = shots
		p.shot_kind = WarShots.Kind.BOLT if unit == WarUnits.H3 else WarShots.Kind.ARROW
	if side == WarSquad.SIDE_HALCYON and role == "":
		p.health *= PLATE
	if side == WarSquad.SIDE_HALCYON and role != "priest":
		if role == "champion":
			p.deathless = _champion_spares
			p.deathless_all = true  # the pit's and the gate's deaths are wounds too, never one stroke
			p.fearless_left = 1.0e9  # the Champion ignores fear (spec 8)
			p.health = CHAMPION_HEALTH
		else:
			sanctum.protect(p)
	if side == WarSquad.SIDE_HALCYON:
		if unit == WarUnits.H3:
			_bolt_men[p] = true
		elif unit == WarUnits.H4 or unit == WarUnits.H10:
			_mounted[p] = true
	else:
		p.deathless = Callable(self, "spares_from_god")  # the god's own casts never kill our host (CW-W8); a crusader's blade (frenzy) still does
		p.deathless_all = true
	_max_hp[p] = p.health  # (the bench heals every figure back to it)


func _spawn_halcyon() -> void:
	var starts := field.squad_starts()
	var formation := field.formation()
	var body: Array[WarSquad] = []
	var priest_n := 0
	var bearer_n := 0
	var line_n := 0
	var priest_total := muster.count(WarUnits.H6)
	var entries := muster.squads(CrusadeMuster.CRUSADE_SIDE)
	var groups := WarBattalion.plan(entries)
	var ats := {}
	var body_n := 0
	for i in entries.size():
		if ["line", "hold", "shoot", "vanguard"].has(String(entries[i].role)):
			ats[i] = starts[body_n % starts.size()]
			body_n += 1
	var block_at := _block_points(entries, groups, ats, Vector2.RIGHT)
	_camp_places(entries, groups, ats, block_at)  # (CW4 A4: wave 1 stands on open ground in the camp, clear of its things and of the gateway)
	var made := {}  # entry index -> its squad
	var entry_i := -1
	for e in entries:
		entry_i += 1
		var unit := String(e.unit)
		var n := int(e.count)
		var kind := String(e.role)
		var sq: WarSquad
		match kind:
			"line", "hold", "shoot", "vanguard":
				var camp_at: Vector2 = block_at[entry_i] if block_at.has(entry_i) else starts[body.size() % starts.size()]
				var all_ranks := int(e.get("ranks", 0))
				var camp_ranks := _camp_ranks(e) if kind == "line" else all_ranks  # (CW4 A4: the rest of a camp squad's ranks come on behind its block in a column)
				sq = _squad(WarSquad.SIDE_HALCYON, unit, n, "", camp_at, kind, camp_ranks)
				if all_ranks > camp_ranks:
					_camp_rest[sq] = all_ranks - camp_ranks
				made[entry_i] = sq
				body.append(sq)
				var wave := 0 if kind == "line" else 1
				line_n += 1
				_wave[sq] = wave
				for p in sq.members():
					p.pace *= (WAVE_PACE * 1.25 if wave == 0 else WAVE_PACE)  # the wave closes the field in about a minute
					p.refresh_pace()
				var lane_t := (float((body.size() - 1) % 6) + 0.5) / 6.0
				var route := {"pts": [], "i": 0, "then": WarSquad.Order.MARCH, "to": Vector2.ZERO, "live": false, "ts": [lane_t], "back": 2.0 if kind == "hold" else 0.0, "j": body.size() - 1, "block": false, "press": kind != "shoot"}
				if bool(_plan.siege_hold) and kind != "shoot":
					route["hold"] = true  # the Siege-master's foot halts short of our line until an engine strikes (CW3-35)
				route.to = _route_to(route)
				route.pts = _route_pts(route)
				_routes[sq] = route
			"flank":
				sq = _squad(WarSquad.SIDE_HALCYON, unit, n, "", field.knight_line()[0], kind, int(e.get("ranks", 0)))
				_wave[sq] = -1
			"guard":
				_late.append(e)  # arrives with wave 3 (CW-P17)
				continue
			"tower_crew", "tower_load", "cat_crew":
				_tools_late.append(e)  # the tools leave camp with wave 2 (CW2-19, CW2-20)
				continue
			"riders":
				_riders_entry = e  # the riders ride in at WarRiders.RIDERS_AT (CW2-21)
				continue
			"crew":
				sq = _squad(WarSquad.SIDE_HALCYON, unit, n, "", field.road()[0], kind)
				_crew_squad = sq
				_wave[sq] = -1
			"priest":
				var with_champion := priest_n == priest_total - 1
				if with_champion:
					_late.append(e)
					priest_n += 1
					continue
				var at := field.priest_starts()[priest_n]
				sq = _squad(WarSquad.SIDE_HALCYON, unit, 1, "priest", at, kind)
				priests.append(sq.priest)
				_wave[sq] = -1 if with_champion else -2
				_hosts[sq] = null if with_champion else priest_n
				priest_n += 1
			"bearer":
				sq = _squad(WarSquad.SIDE_HALCYON, unit, 1, "bearer", field.bearer_starts()[bearer_n], kind)
				bearers.append(sq.bearer)
				_wave[sq] = -2
				_hosts[sq] = bearer_n
				bearer_n += 1
			"champion":
				_late.append(e)
				continue
	for g in groups:  # the blocks: one road, one lane, one start for the whole block, under its first member
		var members: Array[WarSquad] = []
		var lane_ts := []
		for i in g:
			members.append(made[i])
			lane_ts.append_array((_routes[made[i]] as Dictionary).ts)
		var route: Dictionary = _routes[members[0]]
		route.ts = lane_ts
		route.block = true
		route.to = _route_to(route)
		route.pts = _route_pts(route)  # a block keeps to the road: the middle of the ford (a column fits its four units), then the road's bend
		var block := WarBattalion.make(members)
		battalions.append(block)
		_routes[block] = route
		for m in members:
			_routes.erase(m)
	# Each priest and bearer walks with the body squad that stands on his formation slot (a squad index into the twelve starts).
	for sq in halcyon:
		if _hosts.has(sq) and _hosts[sq] != null:
			var i := int(_hosts[sq])
			var slots: Array = formation.priests if _role[sq] == "priest" else formation.bearers
			var j := int(slots[i]) if i < slots.size() else i
			_hosts[sq] = body[j % body.size()] if not body.is_empty() else null
	# Priest chants, staggered so the rings never fall together; the Champion's priest is the last.
	var k := 0
	for sq in halcyon:
		if _role[sq] == "priest":
			var host: WarSquad = _hosts[sq] if _hosts[sq] != null else _champion_squad()
			sanctum.add_priest(sq.priest, host, FIRST_CHANT + CHANT_STAGGER * float(k))
			k += 1


## The start of every grouped entry (entry index -> lead point): a block stands abreast across `facing`, centred on the middle of the points `ats` (entry index -> where
## the squad would stand alone) its members would have had one by one, one figure gap between its squads' grids.
func _block_points(entries: Array, groups: Array[PackedInt32Array], ats: Dictionary, facing: Vector2) -> Dictionary:
	var out := {}
	for g in groups:
		var units := PackedStringArray()
		var ns := PackedInt32Array()
		var sum := Vector2.ZERO
		for i in g:
			units.append(String(entries[i].unit))
			ns.append(int(entries[i].count))
			sum += ats[i]
		var pts := WarBattalion.points(units, ns, WarBattalion.ABREAST, sum / float(g.size()), facing)
		for k in g.size():
			out[g[k]] = pts[k]
	return out


## The block `sq` stands in now (null for a plain squad, or one that has left).
func block_of(sq: WarSquad) -> WarBattalion:
	for b in battalions:
		if b.has(sq):
			return b
	return null


## What walks the road for `sq`: its block (while it is a member, even the last one, a plain squad now), else the squad.
func _mover(sq: WarSquad) -> Variant:
	for b in battalions:
		if b.members().has(sq):
			return b
	return sq


## A squad that left its block (it routed, was turned or handed figures to a crew) keeps the road the block walked, from where it was.
func _collect_left() -> void:
	for b in battalions:
		for sq in b.take_left():
			if not halcyon.has(sq) or _turned.has(sq):
				continue
			if _routes.has(b):
				_routes[sq] = (_routes[b] as Dictionary).duplicate()
			if _go_at.has(b):
				_go_at[sq] = _go_at[b]


## The lead of the Champion's own squad (his priest stands with him and the ring settles the way he faces).
func _champion_squad() -> WarSquad:
	for sq in halcyon:
		if _role[sq] == "champion":
			return sq
	return null


func _spawn_ours() -> void:
	var line_total := 0
	var entries := muster.squads(CrusadeMuster.OURS_SIDE)
	for e in entries:
		if String(e.role) == "line":
			line_total += 1
	var line_k := 0
	var flank_i := 0  # CW3-10: the brawlers are the flank guard, two halves behind the line's two ends, so they have no row
	var ats := {}  # where each squad would stand alone, then where its block puts it
	var rows := {}  # entry index -> {row, k, total}: its place in the position's rows (WarDeploy.place), kept to place it again
	for i in entries.size():
		match String(entries[i].role):
			"line":
				rows[i] = {"row": "line", "k": line_k, "total": line_total}
				line_k += 1
		if rows.has(i):
			ats[i] = WarDeploy.place(_anchors, rows[i].row, int(rows[i].k), int(rows[i].total))
	var groups := WarBattalion.plan(entries)
	var block_at := _block_points(entries, groups, ats, Vector2.LEFT)
	var made := {}
	for i in entries.size():
		var e: Dictionary = entries[i]
		var unit := String(e.unit)
		var n := int(e.count)
		var kind := String(e.role)
		var sq: WarSquad
		match kind:
			"line":
				var at: Vector2 = block_at.get(i, ats[i])
				sq = _squad(WarSquad.SIDE_OURS, unit, n, "", at, kind, int(e.get("ranks", 0)))
				sq.order(WarSquad.Order.HOLD, at)
			"shoot":
				continue  # CW3-16: every archer stands on the wall walk, spawned together below
			"charge":
				var halves: Array[int] = []
				halves.append(n - n / 2 if n >= 4 else n)
				if n >= 4:
					halves.append(n / 2)
				var rank_first := roundi(float(e.get("ranks", 0)) * float(halves[0]) / float(maxi(n, 1))) if halves.size() > 1 else int(e.get("ranks", 0))
				var rank_halves := [rank_first, int(e.get("ranks", 0)) - rank_first]  # (the guard's two halves share the ranks as they share the figures)
				var half_i := 0
				for half in halves:
					var post := WarDeploy.flank_post(_anchors, flank_i % 2, flank_i / 2)
					var guard := _squad(WarSquad.SIDE_OURS, unit, half, "", post, kind, int(rank_halves[half_i]))
					half_i += 1
					guard.order(WarSquad.Order.HOLD, post)
					_ours_plan.append({"sq": guard, "kind": kind, "row": "", "k": flank_i, "total": 0})
					made[i] = guard
					flank_i += 1
				continue
			"gate":
				var at: Vector2 = _anchors.veterans  # the veterans are the centre of the line's front rank (CW3-9)
				sq = _squad(WarSquad.SIDE_OURS, unit, n, "", at, kind, int(e.get("ranks", 0)))
				sq.order(WarSquad.Order.HOLD, at)
				_stand_named(sq)
			"prophet":
				var at: Vector2 = _anchors.prophet
				sq = _squad(WarSquad.SIDE_OURS, unit, 1, "prophet", at, kind)
				sq.order(WarSquad.Order.HOLD, at)
				prophet = sq.prophet
		made[i] = sq
		_ours_plan.append({"sq": sq, "kind": kind, "row": String(rows[i].row) if rows.has(i) else "", "k": int(rows[i].k) if rows.has(i) else 0,
				"total": int(rows[i].total) if rows.has(i) else 0})
	_spawn_wall_archers(entries)
	for g in groups:  # our blocks hold where their squads would have: the middle of their old points
		var members: Array[WarSquad] = []
		var sum := Vector2.ZERO
		for i in g:
			members.append(made[i])
			sum += ats[i]
		var block := WarBattalion.make(members)
		battalions.append(block)
		block.order(members[0].current_order, sum / float(g.size()))


## Crusade War 3 (CW3-9, spec 7.3): the town's named veterans are the first figures of the veterans' squad, whose first slots are the front rank's centre, highest rank in the middle. Each carries his
## rank in pips and a pennant in the god's colour (Person.rank_pips, vet_colour); the muster's list is clipped to the veterans, so no one is left without a place.
func _stand_named(sq: WarSquad) -> void:
	if muster == null or muster.named.is_empty():
		return
	var order_: Array[int] = []
	for i in muster.named.size():
		order_.append(i)
	order_.sort_custom(func(a: int, b: int) -> bool:
		var va: Dictionary = muster.named[a]
		var vb: Dictionary = muster.named[b]
		var ra := CrusadeBook.rank_of(va)
		var rb := CrusadeBook.rank_of(vb)
		if ra != rb:
			return ra > rb
		if int(va.get("kills", 0)) != int(vb.get("kills", 0)):
			return int(va.get("kills", 0)) > int(vb.get("kills", 0))
		return int(va.get("id", 0)) < int(vb.get("id", 0)))
	var figures := sq.members()
	for j in mini(order_.size(), figures.size()):
		var v: Dictionary = muster.named[order_[j]]
		var p := figures[j]
		sq.name_figure(p, int(v.get("id", 0)))
		_named_at[int(v.get("id", 0))] = p
		p.rank_pips = CrusadeBook.rank_of(v)
		p.vet_colour = WarPalette.god_colour()


## The name of the named veteran with `id` ("" for none).
func named_name(id: int) -> String:
	if muster == null:
		return ""
	var words := muster.named_words()
	for i in muster.named.size():
		if int(muster.named[i].get("id", -1)) == id and i < words.size():
			return words[i]
	return ""


## The named veterans on their feet: [{"id", "name", "rank", "kills" (this battle), "person"}], in the muster's order.
func named_living() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if muster == null:
		return out
	var words := muster.named_words()
	for i in muster.named.size():
		var id := int(muster.named[i].get("id", -1))
		var p: Variant = _named_at.get(id)
		if p != null and is_instance_valid(p) and (p as Person).is_alive():
			out.append({"id": id, "name": words[i] if i < words.size() else "", "rank": CrusadeBook.rank_of(muster.named[i]), "kills": _battle_kills(p), "person": p})
	return out


func _battle_kills(p: Person) -> int:
	for sq in ours:
		if sq.named.has(p):
			return sq.kills_of(p)
	return 0


## The ids of the named veterans who have fallen: the ones a squad's look has told of, and any that is dead now but not yet seen by a look (the battle's last quarter second), so the report hides no loss.
func named_fell() -> Array[int]:
	var out := _named_fell.duplicate()
	for id: int in _named_at:
		var p: Variant = _named_at[id]
		if not out.has(id) and (not is_instance_valid(p) or not (p as Person).is_alive()):
			out.append(id)
	out.sort()
	return out


## Every figure of our own militia with his kills this battle: {"<squad index>:<slot>": {"kills", "named_id" (-1 none), "unit", "alive", "slot"}} for Conquest.name_veterans (a squad turned from Halcyon and
## the Prophet's own are left out: they are no veteran of the town's).
func kills_report() -> Dictionary:
	var out := {}
	for sq in ours:
		if _turned.has(sq) or String(_role.get(sq, "")) == "prophet" or String(_role.get(sq, "")) == "builders":
			continue  # (the builders' squad is a place the site holds figures in, not a veteran squad)
		for row in sq.tally():
			out["%d:%d" % [sq.index, int(row.k)]] = {"kills": int(row.kills), "named_id": int(row.named_id), "unit": sq.unit(), "alive": bool(row.alive), "slot": int(row.k)}
	return out


## CW3-16, CW3-17: every archer of ours stands on the wall walk, at every position, in two perched squads: the north side's and the south side's. The first `n` slots of WarWallWalk fill
## front rank first, nearest the gate first, north and south in turn, so ten archers stand five a side. A figure is set down (never pathed) drawn WarWallWalk.deck_h up.
func _spawn_wall_archers(entries: Array) -> void:
	var total := 0
	var unit := WarUnits.F2
	for e in entries:
		if String(e.role) == "shoot":
			total += int(e.count)
			unit = String(e.unit)
	if total <= 0:
		return
	var slots := WarWallWalk.slots()
	var surplus := maxi(total - slots.size(), 0)  # one archer to a slot; the rest of a muster that outgrows the walk stands in the line (no hidden loss)
	total -= surplus
	var mine: Array[Array] = [[], []]  # [north slots, south slots]
	for i in total:
		var slot: Vector2 = slots[i % slots.size()]
		mine[0 if slot.y < 0.0 else 1].append(slot)
	for side in 2:
		var at_slots: Array = mine[side]
		if at_slots.is_empty():
			continue
		var sq := _squad(WarSquad.SIDE_OURS, unit, at_slots.size(), "", at_slots[0], "shoot")
		sq.perched = true
		sq.order(WarSquad.Order.HOLD, at_slots[0])
		var figures := sq.members()
		for j in mini(figures.size(), at_slots.size()):
			_perch(figures[j], at_slots[j])
		sq.set_reach_bonus(float(_perks.get("wall_reach", 0.0)))
		wall_archers.append(sq)
	if surplus > 0:
		var at: Vector2 = _anchors.veterans
		var rest := _squad(WarSquad.SIDE_OURS, unit, surplus, "", at, "line")
		rest.order(WarSquad.Order.HOLD, at)
		_ours_plan.append({"sq": rest, "kind": "line", "row": "", "k": 0, "total": 0})


## Set `p` down on the wall walk at `slot`: no goal, no path, no pace (his squad holds it), drawn up on the walk, never shoved by a blow.
func _perch(p: Person, slot: Vector2) -> void:
	_wall_slot[p.get_instance_id()] = slot
	p.wrap_to(slot, false)
	p.hold_ground()
	p.braced = true
	p.deck_h = WarWallWalk.deck_h(slot.y)
	p.z_index = WarTower.DOCKED_Z
	p.post = slot


## How many of our archers stand on the wall walk now (alive).
func archers_on_wall() -> int:
	var n := 0
	for sq in wall_archers:
		n += sq.alive_count()
	return n


func _make_ram() -> void:
	var parent: Node = crowd._parent if crowd != null else null
	var road := field.road()
	ram = WarRam.new().setup(crowd._field if crowd != null else null, parent, road, crowd)
	if crowd != null and crowd._grid != null:
		ram.breach_with(crowd._grid, field.gate_rect())
	ram.crew = _crew_squad.members() if _crew_squad != null else []
	ram.new_crew_provider = _new_crew
	ram.cast_serial = func() -> int: return _cast_no
	ram.obstacle = func() -> bool: return works != null and works.holds(ram.road_progress(), field.road())  # the barricade holds every engine (CW2-10)
	ram.obstacle_struck.connect(func() -> void:
		if works != null:
			works.strike_barricade())
	ram.gate_struck.connect(_on_gate_struck)
	ram.gate_broken.connect(_break_gate)
	ram.ram_wrecked.connect(_on_ram_wrecked)
	if marks != null:
		marks.add_figure(ram, func() -> int: return WarSquad.SIDE_HALCYON)


## The first orders: Halcyon's host waits at its camp for its wave, the ram's crew rings the ram, the guard rings the Champion, the escorts walk.
func _wire_orders() -> void:
	for sq in halcyon:
		match String(_role[sq]):
			"crew":
				sq.order(WarSquad.Order.CREW, ram)
			"guard":
				sq.order(WarSquad.Order.GUARD, champion)
			"priest":
				if _hosts[sq] == null:
					sq.order(WarSquad.Order.GUARD, champion)
				else:
					sq.order(WarSquad.Order.GUARD, _escort(_hosts[sq], 1.5 + float(field.formation().depth), (float(priests.find(sq.priest) % 3) - 1.0) * PRIEST_ASIDE))
			"bearer":
				if _hosts[sq] != null:
					sq.order(WarSquad.Order.GUARD, _escort(_hosts[sq], 7.0 + float(field.formation().depth)))
				else:
					sq.order(WarSquad.Order.HOLD, sq.lead())
			_:
				var block := block_of(sq)
				if block == null:
					sq.order(WarSquad.Order.HOLD, sq.lead())
				elif block.members()[0] == sq:
					block.order(WarSquad.Order.HOLD, block.lead())


## A Callable giving the point `behind` units behind `host`'s lead (negative: in front), as a single figure's guard slot wants it.
func _escort(host: WarSquad, behind: float, aside := 0.0) -> Callable:
	return func() -> Vector2:
		if host.alive_count() == 0:
			return Vector2.INF
		return host.lead() - host.facing * behind - Vector2(1.5, aside)


## The waypoints a body squad walks from the camp: the ford's west bank, its east bank, then our line (CHARGE). Lane `j` keeps the squads apart on the ford.
func _march_points(j: int) -> Array[Vector2]:
	var fy := field.ford_y()
	var lane := (float(j % 5) - 2.0) * 0.4
	var out: Array[Vector2] = [Vector2(WarField.STREAM_X - 3.0, fy + lane), Vector2(WarField.STREAM_X + WarField.STREAM_W + 3.0, fy + lane)]
	return out


## Where Halcyon's route `r` ends: the position's front less HOST_STANDS_SHORT (and `back` more for the squads that hold), spread along the line by the lane shares `ts`
## (the mean of the block's members' lanes); a shooter's route (`shoot_i`) ends 7 before the line, spread five ways. At the gate this is the numbers it always was.
func _route_to(r: Dictionary) -> Vector2:
	var a := _anchors
	var side := WarDeploy.side_of(a.facing)
	if r.has("shoot_i"):
		return a.line + a.facing * 7.0 + side * ((float(int(r.shoot_i)) - 2.0) * 2.5)
	var y := 0.0
	for t in (r.ts as Array):
		y += lerpf(-float(a.line_span), float(a.line_span), float(t))
	y /= float((r.ts as Array).size())
	var short := float(_plan.halt_short) if bool(r.get("hold", false)) and not _siege_done else CONTACT_GAP
	return a.line + a.facing * (_vet_front() + short) + side * y  # CW3-8: the foot's front rank ends one reach before ours (the veterans' rank at the centre)


## The waypoints of route `r` to its end: a block keeps to the road (_block_points_road), a plain squad to its lane of the ford; at the FORD position the host stops in the
## water, so the east bank is no waypoint.
func _route_pts(r: Dictionary) -> Array[Vector2]:
	var out: Array[Vector2] = _block_points_road(r.to) if bool(r.block) else _march_points(int(r.j))
	if String(_anchors.at) == "ford" and out.size() > 1:
		out.remove_at(1)
	if r.has("in"):  # (CW4 A4: a body that comes on from beyond the map's edge walks in through the camp's gateway first)
		var into: Array[Vector2] = []
		into.assign(r["in"])
		into.append_array(out)
		return into
	return out


## The road a block walks to `to`: the ford's two banks on its middle line, then the road's bends short of the stop (the farm and the fields lie off the road, so the
## column stays a column; a block cut across the open ground broke up on the farm's fences and stacks).
func _block_points_road(to: Vector2) -> Array[Vector2]:
	var out := _march_points(2)
	var road := field.road()
	for i in range(3, road.size() - 1):
		if road[i].x < to.x - 6.0:
			out.append(road[i])
	return out


## Squads of `wave` start their road (0: the vanguard at 0:00, 1: the second wave), from `at` (now, when -1). CW4 A4: a mover planned already (_plan_roads) keeps its time.
func _start_wave(wave: int, at := -1.0) -> void:
	var base := elapsed if at < 0.0 else at
	var k := 0
	var walk: Array[WarSquad] = halcyon
	if bool(_plan.vanguard_first):  # the Zealot's flagellants lead each wave (CW3-36)
		walk = []
		for sq in halcyon:
			if String(_role[sq]) == "vanguard":
				walk.append(sq)
		for sq in halcyon:
			if String(_role[sq]) != "vanguard":
				walk.append(sq)
	for sq in walk:
		var mover: Variant = _mover(sq)
		if mover is WarBattalion and (mover as WarBattalion).members()[0] != sq:
			continue  # a block starts once, under its first member
		if int(_wave.get(sq, -1)) != wave or not _routes.has(mover):
			continue
		if _go_at.has(mover) or bool(_routes[mover].get("live", false)):
			k += 1
			continue
		_go_at[mover] = base + (BATTALION_STAGGER if mover is WarBattalion and not (mover as WarBattalion).solo else WAVE_STAGGER) * float(k)
		k += 1
		var kind := String(_role[sq])
		if kind == "shoot":
			_routes[mover].then = WarSquad.Order.SHOOT
			_routes[mover].shoot_i = halcyon.find(sq) % 5
			_routes[mover].to = _route_to(_routes[mover])
		elif kind == "vanguard":
			_routes[mover].then = WarSquad.Order.CHARGE
		elif bool(_plan.press_at_once) and (kind == "line" or kind == "hold"):
			_routes[mover].then = WarSquad.Order.CHARGE  # the Zealot's blocks go on at the charge and press where they come (CW3-36)
		if bool(_routes[mover].get("hold", false)):
			_routes[mover].then = WarSquad.Order.HOLD  # a halted mover of the Siege-master stands at his halt (CW3-35)
			_routes[mover].press = false
		elif _plan.hunt.has("vanguard") and kind == "vanguard":
			_routes[mover].to = _hunt_goal(_front_goal(mover))  # the hunt's flagellants run at our leaders (CW3-34)
			_routes[mover].press = false


func _begin_route(sq: Variant) -> void:  # a squad, or a block (it answers `order` the same)
	var r: Dictionary = _routes[sq]
	r.live = true
	r.i = 0
	sq.order(WarSquad.Order.MARCH, (r.pts as Array)[0])


func _follow_routes() -> void:
	for sq: Variant in _go_at.keys():
		if elapsed >= float(_go_at[sq]):
			_go_at.erase(sq)
			_begin_route(sq)
	for sq: Variant in _routes.keys():
		var r: Dictionary = _routes[sq]
		if not bool(r.live) or sq.alive_count() == 0:
			continue
		var pts: Array = r.pts
		var i := int(r.i)
		if i >= pts.size():
			continue
		if sq.lead().distance_to(pts[i]) <= 1.2:
			i += 1
			r.i = i
			if i < pts.size():
				sq.order(WarSquad.Order.CHARGE if bool(r.get("gallop", false)) else WarSquad.Order.MARCH, pts[i])
			elif r.has("shoot_i") and (String(_anchors.at) == "gate" or bool(_plan.crossbow_flanks)):
				_split_to_stands(sq)  # CW3-22: at the gate (the Siege-master's at every position) the crossbows part to the two flank stands
			else:
				sq.order(r["then"], r["to"])
				if bool(r.get("hold", false)) and not _siege_done:
					_held[sq] = true  # CW3-35: halted before our line; the wait's clock starts with the first
					if _siege_clock < 0.0:
						_siege_clock = elapsed
				elif bool(r.get("press", false)) and r["to"] is Vector2:
					_press_after(sq, "line", r["to"])


## CW3-22: Halcyon's crossbow block (or the one squad of them) has reached its last waypoint at the gate: each squad walks to one of the two FLANK_SHOT stands, the first of the block to the
## north one, the last to the south one, a middle one to the nearer, a second at the same stand a pace behind the first; there it shoots.
func _split_to_stands(mover: Variant) -> void:
	var members: Array[WarSquad] = []
	if mover is WarBattalion:
		members.append_array((mover as WarBattalion).members())
	else:
		members.append(mover)
	members.sort_custom(func(a: WarSquad, b: WarSquad) -> bool: return a.centre().y < b.centre().y)
	var used := [0, 0]
	for k in members.size():
		var m := members[k]
		var stand := 0 if m.centre().y < 0.0 else 1
		if members.size() > 1:
			if k == 0:
				stand = 0
			elif k == members.size() - 1:
				stand = 1
		var at: Vector2 = _flank_stand(stand) + Vector2(1.5 * float(used[stand]), 0.0)
		used[stand] = int(used[stand]) + 1
		if mover is WarBattalion:
			(mover as WarBattalion).release(m)
			(mover as WarBattalion).take_left()  # (the squads that part here walk the stands, not the block's old road: _collect_left must not hand them it)
		_routes[m] = {"pts": [at], "i": 0, "then": WarSquad.Order.SHOOT, "to": at, "live": true}
		m.order(WarSquad.Order.MARCH, at)


## The crossbows' stand `i` (0 north, 1 south): FLANK_SHOT at the gate; elsewhere (only the Siege-master's crossbows go) a pace before the line's end, just past it.
func _flank_stand(i: int) -> Vector2:
	if String(_anchors.at) == "gate":
		return WarDeploy.FLANK_SHOT[i]
	return _anchors.line + _anchors.facing * 0.5 + WarDeploy.side_of(_anchors.facing) * ((-1.0 if i == 0 else 1.0) * (float(_anchors.line_span) + 1.0))


# --- Halcyon's commander (Crusade War 3, Task 9; CW3-31 to CW3-36) ----------------------------------------------------------------------

## The commander's WarCommander id (the Marshal for a muster that names none).
func commander() -> String:
	return WarCommander.valid(muster.commander) if muster != null else WarCommander.MARSHAL


## Our leaders the Hunter runs for, best first: each named veteran of the muster, the figure `_stand_named` gave his name to (`_named_at`), ranked by CrusadeBook.rank_of, then by kills.
## Nothing for any other commander.
func _name_quarry() -> void:
	_quarry_named = []
	if commander() != WarCommander.HUNTER:
		return
	var words := muster.named_words()
	for i in muster.named.size():
		var v: Dictionary = muster.named[i]
		var p: Variant = _named_at.get(int(v.get("id", -1)))
		if p == null or not is_instance_valid(p):
			continue
		_quarry_named.append({"p": p, "rank": CrusadeBook.rank_of(v), "kills": int(v.get("kills", 0)), "i": i, "name": words[i] if i < words.size() else ""})
	_quarry_named.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.rank) != int(b.rank):
			return int(a.rank) > int(b.rank)
		if int(a.kills) != int(b.kills):
			return int(a.kills) > int(b.kills)
		return int(a.i) < int(b.i))


## Whether `q` is one of our leaders the Hunter hunts (the Prophet, a named veteran).
func _is_quarry(q: Person) -> bool:
	if q == prophet:
		return true
	for n in _quarry_named:
		if n.p == q:
			return true
	return false


## The Hunter's quarry now: our Prophet while he lives, then the named veterans by rank; null when none stands (the party goes where CW2 sent it).
func _quarry() -> Person:
	if prophet != null and is_instance_valid(prophet) and prophet.is_alive():
		return prophet
	for q in _quarry_named:
		var p: Person = q.p if is_instance_valid(q.p) else null
		if p != null and p.is_alive():
			return p
	return null


## The quarry's words for a tag: "OUR PROPHET", or the named veteran's own name (his rank and name as the Results screen has them).
func _quarry_words() -> String:
	var q := _quarry()
	if q == null:
		return ""
	if q == prophet:
		return TAG_PROPHET
	for n in _quarry_named:
		if n.p == q:
			return String(n.name).to_upper() if String(n.name) != "" else "A %s" % CrusadeBook.rank_title(int(n.rank)).to_upper()
	return ""


## A goal for the hunting party: where our quarry stands, else `fallback`'s answer (a Callable returning a point, CW2's target).
func _hunt_goal(fallback: Callable) -> Callable:
	return func() -> Vector2:
		var q := _quarry()
		return q.ground_pos if q != null else fallback.call()


func _front_goal(mover: Variant) -> Callable:
	return func() -> Vector2:
		return _front_point(CONTACT_GAP, mover.centre() if is_instance_valid(mover) and mover.alive_count() > 0 else Vector2(_anchors.line))


## Where the late push sends `sq`: the hunting party at our leaders (a goal), every other at the front point nearest `c`.
func _push_goal(sq: WarSquad, c: Vector2) -> Variant:
	var role := String(_role[sq])
	if (role == "flank" and _plan.hunt.has("flank")) or (role == "vanguard" and _plan.hunt.has("vanguard")):
		return _hunt_goal(func() -> Vector2: return _front_point(CONTACT_GAP, c))
	return _front_point(CONTACT_GAP, c)


## The party's marks for the tags: the figures the hunt has gathered (its knights, its riders, its flagellants).
func _hunting(sq: WarSquad) -> bool:
	var role := String(_role[sq])
	return (role == "flank" and _plan.hunt.has("flank")) or (role == "riders" and _plan.hunt.has("riders")) or (role == "vanguard" and _plan.hunt.has("vanguard")) or (role == "guard" and bool(_plan.hunt_guard) and _hunted.has(sq))


## Whether a hunter of the party has left its camp (the tags show only a party that is hunting).
func _on_the_field(sq: WarSquad) -> bool:
	if sq.offstage:
		return false
	match String(_role[sq]):
		"flank":
			return _stage.has("knights")
		"vanguard":
			var mover: Variant = _mover(sq)
			return not _routes.has(mover) or bool(_routes[mover].get("live", false))
	return true


## Wave 3: the Champion's guard leaves him to join the hunt (the Champion still has his priest).
func _hunt_guard() -> void:
	if not bool(_plan.hunt_guard):
		return
	for sq in halcyon:
		if String(_role[sq]) == "guard" and sq.alive_count() > 0:
			_hunted[sq] = true
			sq.order(WarSquad.Order.CHARGE, _hunt_goal(_front_goal(sq)))
	if _quarry() != null:
		_banner(BANNER_HUNT % _quarry_words())


## The Siege-master's first escort: the first footman block (or squad) of wave 1 walks beside the ram.
func _escort_ram() -> void:
	if not _plan.escort.has("ram") or ram == null:
		return
	_escort_with("line", ram, "ram")


## The Siege-master's second escort, with wave 2: the first pike block walks beside the tower, else the catapult.
func _escort_engine() -> void:
	if not _plan.escort.has("engine"):
		return
	var engine: Variant = tower if is_instance_valid(tower) else catapult
	if is_instance_valid(engine):
		_escort_with("hold", engine, "tower" if engine == tower else "catapult")


## The first mover (block or squad) of Halcyon's foot of `role` that has not set out stops marching the road and rings `engine` at ESCORT_OFFSET beside it, at the engine's own pace.
func _escort_with(role: String, engine: DummyEnemy, _what: String) -> void:
	var movers: Array = []
	for sq in halcyon:
		if String(_role[sq]) != role or sq.alive_count() == 0 or _escorts.has(sq):
			continue
		var mover: Variant = _mover(sq)
		if mover is WarBattalion and (mover as WarBattalion).members()[0] != sq:
			continue
		if not _routes.has(mover) or (bool(_routes[mover].get("live", false)) and not _still_coming(mover)) or _escort_later.has(mover):
			continue
		movers.append(mover)
		break
	if movers.is_empty():
		return
	if not _escort_when_on(movers[0], engine):
		_escort_mover(movers[0], engine)


## `mover` stops marching the road and rings `engine` (_escort_with).
func _escort_mover(mover: Variant, engine: DummyEnemy) -> void:
	var squads: Array[WarSquad] = []
	if mover is WarBattalion:
		squads.append_array((mover as WarBattalion).members())
		(mover as WarBattalion).dissolve()
		battalions.erase(mover)
	else:
		squads.append(mover)
	_routes.erase(mover)
	_go_at.erase(mover)
	var k := 0
	for sq in squads:
		_escorts[sq] = engine
		sq.order(WarSquad.Order.GUARD, _escort_point(engine, k))
		k += 1


## A point ESCORT_OFFSET beside `engine` (the `k`th escort squad: north, south, then behind it), as a goal the guard follows.
func _escort_point(engine: DummyEnemy, k: int) -> Callable:
	return func() -> Vector2:
		if not is_instance_valid(engine) or engine.wrecked():
			return Vector2.INF
		var side := WarCommander.ESCORT_OFFSET * (1.0 if k % 2 == 0 else -1.0)
		var back := WarCommander.ESCORT_OFFSET * float(k / 2)
		return engine.ground_pos + Vector2(-back, side)


## The escorts of an engine that is gone charge our line (looked at on the look tick).
func _escort_look() -> void:
	for sq: WarSquad in _escorts.keys():
		var engine: Variant = _escorts[sq]
		if is_instance_valid(engine) and not (engine as DummyEnemy).wrecked():
			continue
		_escorts.erase(sq)
		if sq.alive_count() > 0 and not _turned.has(sq):
			sq.order(WarSquad.Order.CHARGE, _front_point(CONTACT_GAP, sq.centre()))
			_press_after(sq, String(_role[sq]), _front_point(CONTACT_GAP, sq.centre()))


## The Siege-master's wait ends (CW3-35): an engine struck, or SIEGE_WAIT passed since the first mover halted. Every halted mover goes on at our line and every later one goes straight to contact.
func _siege_release(by_engine: bool) -> void:
	if _siege_done or not bool(_plan.siege_hold):
		return
	_siege_done = true
	for mover: Variant in _held.keys():
		if is_instance_valid(mover) and mover.alive_count() > 0:
			var sq: WarSquad = mover.members()[0] if mover is WarBattalion else mover
			mover.order(WarSquad.Order.CHARGE, _front_point(CONTACT_GAP, mover.centre()))
			_press_after(mover, String(_role[sq]), _front_point(CONTACT_GAP, mover.centre()))
	_held.clear()
	for mover: Variant in _routes.keys():  # the movers still marching: their road ends at contact now
		var r: Dictionary = _routes[mover]
		if bool(r.get("hold", false)):
			r.hold = false
			r.press = true
			r.then = WarSquad.Order.MARCH
			r.to = _route_to(r)
	if by_engine:
		_banner(BANNER_SIEGE_GOES)


func _siege_step() -> void:
	if _siege_clock >= 0.0 and not _siege_done and elapsed - _siege_clock >= WarCommander.SIEGE_WAIT:
		_siege_release(false)
	if _siege_done:
		_held.clear()


## The commanders' tags: the Zealot's countdown on each block 10 s before it leaves, the Siege-master's ESCORT and SIEGE HOLDS n, the Hunter's party with its quarry.
func _commander_tags(out: Array[MapTag]) -> void:
	match commander():
		WarCommander.ZEALOT:
			for mover: Variant in _routes.keys():  # a block still in camp: its charge is its wave's hour until the wave starts, then its own place in it
				if not is_instance_valid(mover) or mover.alive_count() == 0 or _offstage.has(mover):
					continue
				var r: Dictionary = _routes[mover]
				var coming := r.has("in")  # (Crusade War 4 A4: a block of a later wave walking in from the edge to its place: its charge is its hour)
				if bool(r.get("live", false)) and not coming:
					continue
				var left: float = float(r.hour) - elapsed if coming else (float(_go_at[mover]) - elapsed if _go_at.has(mover) else _second_at - elapsed)
				if left > 0.0 and left <= EARLY_TAG_SECONDS:
					out.append(MapTag.place(mover.lead(), LegendPanel.DANGER, TAG_EARLY % ceili(left), 0.0, true))
		WarCommander.SIEGE:
			for sq: WarSquad in _escorts.keys():
				if sq.alive_count() > 0:
					out.append(MapTag.place(sq.lead(), LegendPanel.DANGER, TAG_ESCORT, 0.0, true))
			if _siege_clock >= 0.0 and not _siege_done:
				var left := ceili(WarCommander.SIEGE_WAIT - (elapsed - _siege_clock))
				for mover: Variant in _held.keys():
					if is_instance_valid(mover) and mover.alive_count() > 0:
						out.append(MapTag.place(mover.lead(), LegendPanel.DANGER, TAG_SIEGE_HOLDS % maxi(left, 1), 0.0, true))
		WarCommander.HUNTER:
			var words := _quarry_words()
			if words == "":
				return
			for sq in halcyon:
				if sq.alive_count() > 0 and _hunting(sq) and _on_the_field(sq):
					out.append(MapTag.place(sq.lead(), LegendPanel.DANGER, TAG_HUNTERS % words, 0.0, true))


# --- the wall walk: the archers' glide, the deck melee ---------------------------------------------------------------------------------

## Each frame the figures giving way glide along the walk at DECK_PACE, their walk clip shown (CW3-17, CW3-24).
func _wall_step(delta: float) -> void:
	if _gliding.is_empty():
		return
	for k: int in _gliding.keys():
		var p: Person = instance_from_id(k) as Person if is_instance_id_valid(k) else null
		if p == null or not p.is_alive():
			_gliding.erase(k)
			continue
		var to: Vector2 = _gliding[k]
		var d := to - p.ground_pos
		var step := WarWallWalk.DECK_PACE * delta
		if d.length() <= step:
			p.ground_pos = to
			p.post = to
			_gliding.erase(k)
		else:
			p.ground_pos += d.normalized() * step
			p.show_walk(WarTower.WALK_SHOW)
		p._sync_position()


## One look at the wall: the tower docked makes the archers near its dock give way (once), and the landed load and the archers trade blows where they stand within reach.
func _wall_look() -> void:
	if wall_archers.is_empty():
		return
	if not _gave_way and is_instance_valid(tower) and tower.is_docked():
		_gave_way = true
		_give_way(WarTower.TOWER_DOCK)
	_deck_melee()


## CW3-20: every archer whose slot lies within GIVE_WAY of `dock` (or on the load's places) glides to the nearest free slot toward the gate, or where none is free the rank presses together along the walk
## (WarWallWalk.give_way): the load lands in nobody, beside the men who fight it.
func _give_way(dock: Vector2) -> void:
	var taken: Array[Vector2] = []
	var who := {}  # slot -> the archer on it
	for sq in wall_archers:
		for p in sq.members():
			if is_instance_valid(p) and _wall_slot.has(p.get_instance_id()):
				var slot: Vector2 = _wall_slot[p.get_instance_id()]
				taken.append(slot)
				who[slot] = p
	var moves := WarWallWalk.give_way(taken, dock)
	for old: Vector2 in moves:
		var p: Person = who[old]
		var to: Vector2 = moves[old]
		_wall_slot[p.get_instance_id()] = to
		_gliding[p.get_instance_id()] = to


## CW3-20: a figure of the landed load and an archer on the walk within DECK_REACH trade blows: each strikes the nearest of the other side at his swing rate for his unit's blow, with no path
## and no Person fight.
func _deck_melee() -> void:
	if _tower_load == null or not is_instance_valid(tower) or not tower.has_landed():
		return
	var load_figs: Array[Person] = []
	for p in _tower_load.members():
		if is_instance_valid(p) and p.is_alive() and not p.inside and WarWallWalk.on_walk(p.ground_pos):
			load_figs.append(p)
	if load_figs.is_empty():
		return
	var archers: Array[Person] = []
	var squad_of := {}
	for sq in wall_archers:
		for p in sq.members():
			if is_instance_valid(p) and p.is_alive() and not p.inside and WarWallWalk.on_walk(p.ground_pos):
				archers.append(p)
				squad_of[p] = sq
	if archers.is_empty():
		return
	var blows: Array = []  # [striker, struck, striker's squad]
	for a in archers:
		var foe := _nearest_within(a, load_figs, WarWallWalk.DECK_REACH)
		if foe != null:
			blows.append([a, foe, squad_of[a]])
	for l in load_figs:
		var foe := _nearest_within(l, archers, WarWallWalk.DECK_REACH)
		if foe != null:
			blows.append([l, foe, _tower_load])
	for b: Array in blows:
		var striker: Person = b[0]
		var struck: Person = b[1]
		if not is_instance_valid(striker) or not striker.is_alive() or not is_instance_valid(struck) or not struck.is_alive():
			continue
		if elapsed < float(_deck_next.get(striker, 0.0)):
			continue
		_deck_next[striker] = elapsed + striker.fight_swing
		_weapon_blow = true
		(b[2] as WarSquad)._note_on(striker, struck)  # (a deck blow counts for its striker like any blade's)
		struck.hurt((b[2] as WarSquad).blow_of(striker), null)
		if not struck.is_alive():
			Person.blade_kills[struck.get_instance_id()] = true
		_weapon_blow = false


func _nearest_within(p: Person, among: Array[Person], reach: float) -> Person:
	var best: Person = null
	var best_d := reach
	for q in among:
		if not is_instance_valid(q) or not q.is_alive():
			continue
		var d := q.ground_pos.distance_to(p.ground_pos)
		if d <= best_d:
			best_d = d
			best = q
	return best


# --- the aura, the new crew, the Champion, the flight ---------------------------------------------------------------------------------

func _aura_halcyon(p: Person) -> float:
	for b in bearers:
		if is_instance_valid(b) and b.is_alive() and b != p and b.ground_pos.distance_to(p.ground_pos) <= WarSquad.AURA_R:
			return float(WarUnits.stats(WarUnits.H7).aura.mult)
	return 1.0


func _aura_ours(p: Person) -> float:
	if prophet != null and is_instance_valid(prophet) and prophet.is_alive() and prophet != p and prophet.ground_pos.distance_to(p.ground_pos) <= WarSquad.AURA_R:
		return float(WarUnits.stats(WarUnits.F5).aura.mult)
	return 1.0


## The militia's blades never pick the ram's crew (they work behind the ram's pavis; only a power stops the ram: CW-P7), and take fighters before
## bearers, priests and the Champion.
func _prefer_fighter(q: Person) -> int:
	return _rank_for(q, false)


## The wall archers' ranking (CW3-18, spec 5.2): the tower's landed load first (nobody else can reach it, and a spear never walks at it), then a crossbowman, then a rider or a knight, then
## the foe in contact with our line (the nearest of the rest). Engine crews stay skipped (CW-P7, CW2-T6d).
func _prefer_wall_archer(q: Person) -> int:
	var r := _rank_for(q, true)
	if r >= WarSquad.SKIP_RANK:
		return r
	if not _guarded.is_empty() and _guarded.has(q) and bool((_guarded[q] as Dictionary).load):
		return 0
	if _bolt_men.has(q):
		return 1
	if _mounted.has(q):
		return 2
	return 3 + r


## Halcyon's crossbows at the gate (CW3-22): the wall archers first, then the figures at the ends of our line, then the rest; anywhere else as every blade (CW2).
func _prefer_crossbow(q: Person) -> int:
	var r := _rank_for(q, false)
	if r < WarSquad.SKIP_RANK and not _plan.hunt.is_empty() and _is_quarry(q):
		return -1  # the Hunter's crossbows take our Prophet and our named veterans before anyone (CW3-34)
	if r >= WarSquad.SKIP_RANK or String(_anchors.at) != "gate":
		return r
	if _wall_slot.has(q.get_instance_id()):
		return 0
	if absf((q.ground_pos - _anchors.line).dot(WarDeploy.side_of(_anchors.facing))) >= float(_anchors.line_span) - 2.0:
		return 1 + r
	return 2 + r


func _rank_for(q: Person, archer: bool) -> int:
	if _crew_squad != null and _crew_squad.members().has(q):
		return WarSquad.SKIP_RANK
	if not _guarded.is_empty() and _guarded.has(q):
		var g: Dictionary = _guarded[q]
		if bool(g.load):
			if not archer or not is_instance_valid(tower) or not tower.has_landed():
				return WarSquad.SKIP_RANK  # on the road beside the tower, or up on the wall where only an arrow reaches: not a spear's (CW2-19)
		elif is_instance_valid(g.engine) and not (g.engine as DummyEnemy).wrecked():
			return WarSquad.SKIP_RANK  # an engine's crew works behind its pavis: only a power stops the engine (CW-P7, CW2-19, CW2-20)
	return 2 if bearers.has(q) or priests.has(q) or q == champion else 0


## The ram's fresh crew (WarRam asks after NEW_CREW_SECONDS): four from the footman squad nearest to it.
func _new_crew() -> Array:
	var best: WarSquad = null
	var best_d := INF
	for sq in halcyon:
		if String(_role[sq]) != "line" or sq.alive() < 2:
			continue
		var d := sq.centre().distance_to(ram.ground_pos)
		if d < best_d:
			best_d = d
			best = sq
	var out: Array = []
	if best != null:
		out.append_array(best.hand_to(_crew_squad, mini(CrusadeMuster.CREW, best.alive() - 1), func(q: Person) -> bool: return q.held_by_god() or q.whisper_held()))
		var donor := block_of(best)
		if donor != null and not out.is_empty():
			donor.release(best)  # it gave figures to the crew: it fights on as a squad of its own
	return out


## The Champion's power wounds (spec 5.2): the first two are spared, the third kills; a ring spares the blow itself, a melee blow never is spared.
func _champion_spares(p: Person, kind: StringName) -> bool:
	if kind == &"frenzy":
		return false
	if sanctum.spares(p, kind):
		return true
	if kind == &"deathmark":
		return false  # Death Mark's one blow kills him (CW-P4)
	if _cast_no > 0 and _cast_no == _wound_cast:
		return true  # the same cast's later hits (fire, rot, a storm's strokes) are no new wound
	_wound_cast = _cast_no
	_wounds += 1
	return _wounds < CHAMPION_WOUNDS


## Rules.cast tells the director a power is about to take effect (before its first, instant hit): the cast's number.
func cast_begin(key: String, at: Vector2, extra := {}) -> void:
	_cast_no += 1
	morale.cast_began(_cast_no)
	if works != null:
		works.light_near(at, _cast_no)  # a cast aimed within 1.5 of an oil pot fires it (CW2-9); its burn is this cast's
	if elapsed - _cheer_at >= CHEER_EVERY and ours_centre() != Vector2.INF:
		_cheer_at = elapsed
		cue.emit(WarSound.CAST, ours_centre())
	if _art != null:
		_art.cast(key, at)  # polish B: its scorch or crater on the ground, the wall's cheer
	if key == "whisper":
		_whisper_watch(at, extra)


## CW-W9: a Mind Whisper on a Standard Bearer of Halcyon's turns him and the squad he leads to our side; on a ram crewman (CW-W9b) the whole crew. Only when the whisper
## itself took: the cast is noted here and judged at the next look, when the whispered figure is held (the power's own success; its script is untouched). Nobody else
## turns: the Champion, his guard, the priests and every footman are whispered one at a time as the power says.
func _whisper_watch(at: Vector2, extra: Dictionary) -> void:
	var who: Variant = extra.get("target")
	if not (who is Person) or not is_instance_valid(who):
		who = MindWhisperFx.pick(crowd._field, at) if crowd != null and is_instance_valid(crowd) and crowd._field != null else null
	if not (who is Person) or (who as Person).whisper_held():
		return  # (one already held cannot tell us this cast took)
	var crew := _crew_squad != null and ram != null and _crew_squad.members().has(who)
	if crew or bearers.has(who) or _tool_crew_kind(who as Person) != "" or (captain != null and who == captain):
		_pending_whispers.append({"who": who, "at": elapsed})


## Judges the noted whispers: a figure now held by the whisper turns his squad; one not held within 2 s was not taken (resisted, shaken, inside).
func _whisper_resolve() -> void:
	var keep: Array[Dictionary] = []
	for w in _pending_whispers:
		var who: Variant = w.who
		if not is_instance_valid(who) or not (who as Person).is_alive():
			continue
		if (who as Person).whisper_held():
			_whisper_turns(who as Person)
		elif elapsed - float(w.at) < 2.0:
			keep.append(w)
	_pending_whispers = keep


func _whisper_turns(who: Person) -> void:
	if _crew_squad != null and ram != null and _crew_squad.members().has(who):
		_turn_crew()
		return
	var tool_kind := _tool_crew_kind(who)
	if tool_kind != "":
		_turn_tool_crew(tool_kind)
		return
	if captain != null and who == captain and riders != null:
		_turn_riders()
		return
	if not bearers.has(who):
		return
	for sq in halcyon:
		if _role[sq] == "bearer" and sq.members().has(who):
			var host: WarSquad = _hosts.get(sq)
			var name_of := ""
			var squads: Array[WarSquad] = [sq]
			if host != null and halcyon.has(host) and String(_role[host]) != "champion" and String(_role[host]) != "guard" and not host.offstage:  # (CW4 A4: a squad still beyond the map's edge is nobody's to turn)
				squads.append(host)
				name_of = String(TURN_NAMES.get(_unit_of(host), "crusaders"))
			for t in squads:
				_turn(t)
			bearers.erase(who)
			_banners_taken += 1  # a bearer turned is a banner taken (CW2-14)
			morale.defection()
			_banner(BANNER_TURNED % (name_of if name_of != "" else "standard bearer's guard"))
			return


## CW-W9b: a Mind Whisper on any ram crewman turns the whole crew to our side. The ram stands still (no crew beside it) until Halcyon pulls a fresh crew from the footman
## squad nearest to it (WarRam's own count: after NEW_CREW_SECONDS, walking up, at most NEW_CREWS times); the turned crew count as fled for Halcyon.
func _turn_crew() -> void:
	if ram == null or not is_instance_valid(ram) or ram.wrecked() or _crew_squad == null:
		return
	var old := _crew_squad
	ram.crew = []
	old.passive = false
	_role[old] = "turned"
	_turn(old)
	morale.defection()
	_crew_squad = _squad(WarSquad.SIDE_HALCYON, WarUnits.H8, 0, "", ram.ground_pos, "crew")
	_wave[_crew_squad] = -1
	_crew_squad.order(WarSquad.Order.CREW, ram)
	_banner(BANNER_CREW_TURNED)


func _unit_of(sq: WarSquad) -> String:
	for p in sq.members():
		return String(sq._unit.get(p, ""))
	return ""


## `sq` goes over to our side for good: its figures and its mark, counted fled for Halcyon's morale (half a death each, never rallied), and it fights for us.
func _turn(sq: WarSquad) -> void:
	sq.wake_all_rest()  # (A6: every man of it stands up to change sides: none is turned while parked)
	sq.rests = false
	_rank_deaths += _book_fallen(sq, true)  # (those who fell before it turned fell for Halcyon)
	var ran := 0
	for p in sq.members():
		ran += 1 if WarSquad.flees(p) else 0
	morale.rallied(maxi(int(_fled.get(sq, 0)) - ran, 0))  # (one who ran and has died since the last look: his death is told whole, so the half of one he had cost comes back, as in any look)
	var n := sq.alive_count()  # (the ranks turn with the squad: they are of its side, and flee with it for Halcyon's morale)
	_theirs_turned += n
	if sq.ranks != null:
		sq.ranks.side = WarSquad.SIDE_OURS
	halcyon.erase(sq)
	ours.append(sq)
	sq.side = WarSquad.SIDE_OURS
	sq.facing = Vector2.LEFT
	_turned[sq] = true
	_routes.erase(sq)
	_go_at.erase(sq)
	_press_to.erase(sq)
	_fled.erase(sq)
	var block := block_of(sq)
	if block != null:
		block.release(sq)  # a turned squad leaves its block (CW2-2); the rest close up
	var carrier: Variant = _mover(sq)
	if carrier is WarBattalion:  # the block's last member (a plain squad already, so release did nothing): the block's road is not ours to walk
		_routes.erase(carrier)
		_go_at.erase(carrier)
		(carrier as WarBattalion).dissolve()
	for p in sq.members():
		p.free_pace(_hold_key)  # (the stakes and the wade slow Halcyon's figures only: ours walk free)
		p.side = WarSquad.SIDE_OURS
		mark_ours(p)
		p.deathless = Callable(self, "spares_from_god")  # CW-W8 holds for them too: the god's own casts never kill them
		p.deathless_all = true
	sq.blow_base = MILITIA_BLOW
	sq.prefer = _prefer_fighter
	sq.extra_aura = _aura_ours
	morale.fled(n)
	var kind := String(_role.get(sq, ""))
	if kind == "line" or kind == "hold":
		sq.hold_line = true  # CW3-8: a turned footmen's squad stands as a block at the nearer end of our line (a crew never does: CW-W9b)
		sq.loose = false
		sq.order(WarSquad.Order.MARCH, _line_end(sq.centre()))
	else:
		sq.order(WarSquad.Order.MARCH, _front_point(4.0, sq.centre()))  # they join our shieldwall where it stands and meet the next wave with it


## The point `gap` before our front rank (the veterans' at the centre), level with `c` along the line (kept within its span): where a block that charges stands to press (CW3-8).
func _front_point(gap: float, c: Vector2) -> Vector2:
	var a := _anchors
	var side := WarDeploy.side_of(a.facing)
	var span := float(a.line_span)
	return a.line + a.facing * (_vet_front() + gap) + side * clampf((c - a.line).dot(side), -span, span)


## How far the front rank's centre stands before the spear line: the veterans' half step when our host has veterans, else nothing (the spears are the front rank).
func _vet_front() -> float:
	for e in _ours_plan:
		if String(e.kind) == "gate":
			return VET_FRONT
	return 0.0


## The point behind the end of our line nearer to `c` (a turned squad stands there as a block, a rallied member of the line comes back to it).
func _line_end(c: Vector2) -> Vector2:
	var a := _anchors
	var side := WarDeploy.side_of(a.facing)
	var span := float(a.line_span) + 1.5
	var out := signf((c - a.line).dot(side))
	return a.line - a.facing * 1.5 + side * (out if out != 0.0 else 1.0) * span


func _champion_goal() -> Vector2:
	if ram != null and is_instance_valid(ram) and not ram.wrecked():
		return ram.ground_pos + Vector2(-2.5, 0.0)  # he rides to the ram and stands guard over it (the line is not his errand)
	return field.gate_front()


## Where a frightened figure runs: Halcyon's to the west edge, ours to the gate (CW28).
func _flee_rule(p: Person, want: Vector2) -> Vector2:
	if not _fig.has(p):
		return want
	var to := Vector2(field.west_edge() + 1.0, p.ground_pos.y) if p.side == WarSquad.SIDE_HALCYON else field.gate_front()
	return _walkable(to)


func _on_gate_struck(_left: int) -> void:
	_siege_release(true)
	_gate_blow(false)


## One blow on our gate: the ram's own strike, or one of the siege tower's unbar (`quiet`: no ram sound). The gate's blows left are counted here, so the ram and the tower
## share them (the ram's own count is read only by the ram), and the gate falls the moment they are gone however it fell.
func _gate_blow(quiet: bool) -> void:
	if not quiet:
		cue.emit(WarSound.RAM, field.gate_front())
	morale.gate_struck()
	_gate = maxi(_gate - 1, 0)
	if _art != null:
		_art.set_gate(_gate)
	if _gate <= 0:
		_break_gate()


func _break_gate() -> void:
	if _gate_broken:
		return
	_gate_broken = true
	if crowd != null and crowd._grid != null:
		crowd._grid.stamp(field.gate_rect(), false)  # (the ram's own breach does it too; the tower's unbar has no ram to)
	cue.emit(WarSound.GATE_BREAK, field.gate_front())


func _on_ram_wrecked() -> void:
	morale.ram_wrecked()
	_steps.ram = true
	_banner(BANNER_RAM_WRECKED)


func _on_killed(e: DummyEnemy, kind: StringName) -> void:
	if kind == &"frenzy" or phase != Phase.BATTLE:
		return
	var p := e as Person
	if p == null or p.side != WarSquad.SIDE_HALCYON:
		return
	_death_cast[p.get_instance_id()] = _cast_no  # (F6: a power's death is booked to the cast live when he fell; morale caps a cast's toll)
	for sq in ours:
		for q in sq.members():
			if q.ground_pos.distance_to(p.ground_pos) <= GOD_NEAR:
				morale.god_kill_near_host(_cast_no)
				return


# --- the step ------------------------------------------------------------------------------------------------------------------------

func step(delta: float) -> void:
	if phase != Phase.BATTLE or field == null:
		return
	elapsed += delta
	_hold_stone_shadow()
	_stages()
	_follow_routes()
	_wall_step(delta)
	if works != null:
		works.tick(delta)
	var t_squads := BenchProf.begin()
	for b in battalions:
		b.step(delta)  # the blocks first: each member's lead is read from its block
	_collect_left()
	for sq in halcyon:
		sq.step(delta)
	for sq in ours:
		sq.step(delta)
	BenchProf.add(&"war_squads", t_squads)
	_lanes_step(delta)
	sanctum.step(delta)
	_look_t += delta
	if _look_t >= LOOK:
		var t_look := BenchProf.begin()
		_look(_look_t)
		BenchProf.add(&"war_look", t_look)
		_look_t = 0.0
	_leave_t += delta
	if _leave_t >= 0.5:
		_leave_t = 0.0
		_leave_field()
	if benching:
		_bench_step(delta)
		return
	_warn(delta)
	_judge()


## A stone's shadow stays while the stone is still to fall: a frozen catapult's countdown waits, and its shadow waits with it (it would drop an unshadowed stone otherwise).
func _hold_stone_shadow() -> void:
	if marks == null or not is_instance_valid(catapult):
		return
	var aim := catapult.aim()
	if aim != Vector2.INF and catapult.next_in() > 0.0:
		marks.extend_shadow(aim, marks.now() + catapult.next_in())


## Halcyon's fallen of `sq` that are not yet told, into the morale (each death by the cast that felled him) and the war's count; how many. `leaving`: the squad leaves Halcyon's books now, so those its
## own look has not seen yet are told too.
func _book_fallen(sq: WarSquad, leaving := false) -> int:
	if leaving:
		sq.reap()
	var n := 0
	for f in sq.take_fallen():
		n += 1
		_theirs_fallen += 1
		var gone_id := int(f.get("id", 0))
		morale.crusader_died(int(_death_cast.get(gone_id, 0)))
		_death_cast.erase(gone_id)
		match String(f.role):
			"bearer":
				_banners_taken += 1  # a bearer felled is a banner taken, if the crusade is won (CW2-14)
				morale.bearer_fell()
				cue.emit(WarSound.BEARER, sq.lead())
			"priest":
				morale.priest_fell()
	return n


## One look at the field a quarter second apart: the fallen into morale, the fled, the Champion's reach, whispers.
func _look(dt: float) -> void:
	_work_effects(dt)
	var deaths := 0
	var fighting := 0
	for sq in halcyon:
		deaths += _book_fallen(sq)
		_count_fled(sq, false)
		fighting += sq.fighting()
	for sq in ours:
		for f in sq.take_fallen():
			deaths += 1
			if not _turned.has(sq):
				morale.militia_died()
				_fallen_ours += 1  # each costs a believer of the town on a won crusade (CW2-13); the Prophet counts, a turned squad's figures do not
			if String(f.role) == "prophet":
				morale.prophet_fell()
			var fell := int(f.get("named_id", -1))
			if fell >= 0 and not _named_fell.has(fell):
				_named_fell.append(fell)
				_banner(BANNER_NAMED_FALLS % named_name(fell).to_upper())
				cue.emit(WarSound.NAMED_FALLS, sq.lead())
		_count_fled(sq, true)
		fighting += sq.fighting()
	deaths += _rank_deaths  # (a rank that fell is a death at this look too)
	_rank_deaths = 0
	var ringed := {}
	for r in sanctum.rings():
		var key := Vector2i(r.at)
		ringed[key] = true
		if not _ringed.has(key):
			cue.emit(WarSound.CHANT, r.at)
	_ringed = ringed
	_whisper_resolve()
	_tools_look()
	_escort_look()
	_siege_step()
	_wall_look()
	_press_look()
	_wrap_look(dt)
	_line_look()
	_note_engagement(deaths, fighting)
	_push()
	if champion != null and not _champ_down and (not is_instance_valid(champion) or not champion.is_alive()):
		_champ_down = true
		_steps.champion = true
		morale.champion_felled()
		_banner(BANNER_CHAMPION_DOWN)
	_near_t += dt
	if champion != null and is_instance_valid(champion) and champion.is_alive() and bool(_stage.get("champion", false)):
		if _our_near(champion.ground_pos, NEAR_LINE):
			morale.champion_near(_near_t)
	_near_t = 0.0
	_mark_whispers()
	if _art != null and rules != null:
		_art.set_progress(1.0 - rules.time_left / CrusadeBook.DAWN)  # polish B: the light comes up as the clock runs out
	_refresh_views()


## Engagement (CW-P16): a fight begun or a figure fallen restarts the gap; the longest gap while Halcyon still has figures standing is kept for the gate's report.
func _note_engagement(deaths: int, now: int) -> void:
	if deaths > 0 or now > _fighting:
		_last_engage = elapsed
	_fighting = now
	if living(halcyon) > 0:
		_gap_max = maxf(_gap_max, elapsed - _last_engage)


## Halcyon's foot `mover` (a block or a squad of `role`) presses our line once it stands at `to` (CW3-8); other roles never press.
func _press_after(mover: Variant, role: String, to: Vector2) -> void:
	if role == "line" or role == "hold" or role == "vanguard":
		_press_to[mover] = to


## The movers that have reached the point they press take the PRESS order there: hold formed, front rank fights from its slots, the rear waits (the lead stands, it is not sent).
func _press_look() -> void:
	if _press_to.is_empty():
		return
	for mover: Variant in _press_to.keys():
		if not is_instance_valid(mover) or mover.alive_count() == 0:
			_press_to.erase(mover)
			continue
		var to: Vector2 = _press_to[mover]
		if mover.lead().distance_to(to) <= 0.6:
			mover.order(WarSquad.Order.PRESS, to)
			_press_to.erase(mover)


# --- Crusade War 4 (Z1): the wrap -----------------------------------------------------------------------------------------------
# The user's choice for cause C (2026-12-22): Halcyon's overhang walks round the ends of our line and attacks. Every WRAP_LOOK, a foot body that presses (WRAP_ROLES; never an
# engine, a crew, an engine's escort, a priest, a bearer, the Champion's knights, a halted body or a hunt) and has at least WRAP_SHARE of its fighters past an end of our line
# swings round that end: out to WRAP_BERTH past our outer man, back along our flank, and presses it from the side WRAP_GAP off, its front from WRAP_AHEAD before our front
# corner backward. One body at each end (WRAP_PER_SIDE); a spent one (gone, broken, turned) frees its place. The first body that
# presses before our line holds the front; another that comes to a held front goes round the nearer free end. A body past an end with no place left closes in on our front when
# nobody presses it. A wrap goes only where the whole body, once formed, stands clear of a wall, the stream, a tent and a hazard, whichever way it wheels (its place slides along
# our flank to find room, else no wrap this look), once every man of it can walk straight to its first point, on a way round any hazard. At its point it presses (wheels to
# meet whoever is nearest); having fought nobody for WRAP_IDLE looks it steps in to the nearest of our men. Our line keeps its facing: its end men fight the wrap as it comes.
# Told once an end (BANNER_WRAP).

const WRAP_ROLES := ["line", "hold", "vanguard"]
const WRAP_SHARE := 0.5
const WRAP_BERTH := 1.5
const WRAP_GAP := CONTACT_GAP
const WRAP_AHEAD := 1.0
## (Z1 rebalance: 1, was 2. A second body behind the first took our line from the rear, and at the ford our host broke before the Champion's hour whatever the god did.)
const WRAP_PER_SIDE := 1
const WRAP_LOOK := 1.0
## How far past the end of our line a fighter's place must lie to count as past it (half a body).
const WRAP_PAST := 0.45
## A wrapper at its point that has fought nobody for WRAP_IDLE looks steps in to the nearest of our men within WRAP_REACH (to WRAP_GAP off him).
const WRAP_IDLE := 2
const WRAP_REACH := 10.0
const BANNER_WRAP := "HALCYON GOES ROUND OUR LINE %s"
## Our line standing with its back to our wall (its rear within WRAP_WALL of it: the gate stand) is never gone round: behind its ends stand the flank guard and the veterans under
## the wall's bows, and a block sent in there is cut down (Z1: with the wrap there, doing nothing broke Halcyon at 171-208 s and the gate never fell). The user's decision
## (2026-12-24): keep it, no wrap at the gate stand.
const WRAP_WALL := 6.0
## mover -> {"s": the end it went round (+1 along WarDeploy.side_of(facing), -1 the other, 0 our front), "to": the point it presses, "at": when, "idle": looks without a fight}.
var _wraps := {}  # (keyed by the mover itself: every loop over it is untyped and checks is_instance_valid first; never loop it typed)
## For each of _wrap_begin's 17 places, the last sample _wrap_fits found blocked there: [its face's index, its t step, its r step] (see _wrap_fits).
var _wrap_fit_hints: Array = []
var _wrap_t := 0.0
var _wrap_told := {}
## Every wrap begun, in order ({"t", "s", "to", "role", "n"}): the tests and the captures read it.
var wrap_log: Array[Dictionary] = []


## Our line's box from the line's centre, on its own axes: "lo"/"hi" across it (WarDeploy.side_of(facing)), "front"/"back" along the facing. Our line's and veterans' living men
## at their places (resting men too) and their ranks. Empty when none stands.
func _our_line_box() -> Dictionary:
	var f: Vector2 = _anchors.facing
	var side := WarDeploy.side_of(f)
	var o: Vector2 = _anchors.line
	var lo := INF
	var hi := -INF
	var fr := -INF
	var bk := INF
	for sq in ours:
		var r := String(_role.get(sq, ""))
		if (r != "line" and r != "gate") or _turned.has(sq):
			continue
		var pts := PackedVector2Array()
		for p in sq.members():
			pts.append(sq.slot_of(p))
		if sq.ranks != null and sq.ranks.count_alive() > 0:
			var b := sq.ranks_bounds()
			pts.append_array(PackedVector2Array([b.position, b.end, Vector2(b.position.x, b.end.y), Vector2(b.end.x, b.position.y)]))
		for g: Vector2 in pts:
			var u := (g - o).dot(side)
			var v := (g - o).dot(f)
			lo = minf(lo, u)
			hi = maxf(hi, u)
			fr = maxf(fr, v)
			bk = minf(bk, v)
	if lo == INF:
		return {}
	return {"lo": lo, "hi": hi, "front": fr, "back": bk}


## Where our line stands now (its centre where the captains put it; LINE_X on the gate's road before they choose): the policies read it.
func line_at() -> Vector2:
	return _anchors.get("line", Vector2(LINE_X, 0.0))


## Whether our line's rear stands within WRAP_WALL of our wall (see WRAP_WALL).
func _wrap_walled(box: Dictionary) -> bool:
	var back: Vector2 = (_anchors.line as Vector2) + (_anchors.facing as Vector2) * float(box.back)
	var r := WarField.WALL
	return back.distance_to(Vector2(clampf(back.x, r.position.x, r.end.x), clampf(back.y, r.position.y, r.end.y))) <= WRAP_WALL


## The living fighters of a mover (a block's members' or a squad's own).
func _mover_men(mover: Variant) -> Array[Person]:
	var out: Array[Person] = []
	if mover is WarBattalion:
		for m in (mover as WarBattalion).members():
			out.append_array(m.members())
	else:
		out.append_array((mover as WarSquad).members())
	return out


func _wrap_look(dt: float) -> void:
	_wrap_t -= dt
	if _wrap_t > 0.0 or _anchors.is_empty():
		return
	_wrap_t = WRAP_LOOK
	var per := {1: 0, -1: 0, 0: 0}
	for mover: Variant in _wraps.keys():  # (movers are squads and blocks, never figures)
		if not is_instance_valid(mover) or mover.alive_count() == 0 or _wrap_spent(mover) or (int(_wraps[mover].s) == 0 and _front_left(mover)):
			_wraps.erase(mover)
			continue
		per[int(_wraps[mover].s)] += 1
		if int(_wraps[mover].s) != 0:
			_wrap_step(mover)
	if int(per[1]) >= WRAP_PER_SIDE and int(per[-1]) >= WRAP_PER_SIDE and int(per[0]) > 0:
		return
	var box := {}  # (our line's box, measured at the first body that may wrap: the same answer, not paid on a look with none)
	for sq in halcyon:
		if not WRAP_ROLES.has(String(_role.get(sq, ""))) or sq.alive_count() == 0 or sq.offstage or _escorts.has(sq) or _hunting(sq):
			continue
		var mover: Variant = _mover(sq)
		if mover is WarBattalion and (mover as WarBattalion).members()[0] != sq:
			continue
		if _wraps.has(mover) or _held.has(mover) or _wrap_order(mover) != WarSquad.Order.PRESS:
			continue
		if box.is_empty():
			box = _our_line_box()
			if box.is_empty() or _wrap_walled(box):
				return
		var s := _wrap_side(mover, box)
		if s == 0:  # (before our line: the first holds the front; one that comes to a front already held goes round the nearer end that is free)
			if int(per[0]) == 0:
				_wraps[mover] = {"s": 0, "to": mover.lead(), "at": elapsed, "held": true}
				per[0] += 1
				continue
			var ld: Vector2 = mover.lead()
			var u: float = (ld - (_anchors.line as Vector2)).dot(WarDeploy.side_of(_anchors.facing)) - (float(box.hi) + float(box.lo)) * 0.5
			var near := 1 if u >= 0.0 else -1
			for e: int in [near, -near]:
				if int(per[e]) < WRAP_PER_SIDE and _wrap_begin(mover, sq, e, box):
					per[e] += 1
					break
			continue
		if int(per[s]) < WRAP_PER_SIDE and _wrap_begin(mover, sq, s, box):
			per[s] += 1
		elif int(per[0]) == 0 and not _front_planned(mover, box) and _close_in(mover, sq, box):
			per[0] += 1


func _wrap_order(mover: Variant) -> int:
	return (mover as WarBattalion).current_order() if mover is WarBattalion else int((mover as WarSquad).current_order)


## Whether the body that holds the front holds it no more: halted (at a hazard, or for the Siege-master's wait), or told to stand or to walk with something. Pressing, charging or marching up, it holds it.
func _front_left(mover: Variant) -> bool:
	return bool(mover.halted) or _held.has(mover) or not [WarSquad.Order.PRESS, WarSquad.Order.CHARGE, WarSquad.Order.MARCH].has(_wrap_order(mover))


## A wrap is spent when its body has broken, routed or turned (its place at our end is free for the next).
func _wrap_spent(mover: Variant) -> bool:
	var squads: Array = (mover as WarBattalion).members() if mover is WarBattalion else [mover]
	for m: WarSquad in squads:
		if not _turned.has(m) and not m.broken() and halcyon.has(m):
			return false
	return true


## The end of our line `mover` lies past (+1, -1), 0 when less than WRAP_SHARE of its fighters' places are past either end.
func _wrap_side(mover: Variant, box: Dictionary) -> int:
	var side := WarDeploy.side_of(_anchors.facing)
	var o: Vector2 = _anchors.line
	var men := _mover_men(mover)
	if men.is_empty():
		return 0
	var past_hi := 0
	var past_lo := 0
	for p in men:
		var u := (p.ground_pos - o).dot(side)
		if u > float(box.hi) + WRAP_PAST:
			past_hi += 1
		elif u < float(box.lo) - WRAP_PAST:
			past_lo += 1
	var need := float(men.size()) * WRAP_SHARE
	if float(past_hi) >= need and past_hi >= past_lo:
		return 1
	if float(past_lo) >= need:
		return -1
	return 0


## Sends `mover` round end `s` of our line (box `box`) to press its flank; false when the ground gives it no place or no way there (it is looked at again next time).
func _wrap_begin(mover: Variant, sq: WarSquad, s: int, box: Dictionary) -> bool:
	var f: Vector2 = _anchors.facing
	var sv := WarDeploy.side_of(f) * float(s)
	var o: Vector2 = _anchors.line
	var lead: Vector2 = mover.lead()
	var face: Vector2 = (mover as WarBattalion).facing if mover is WarBattalion else (mover as WarSquad).facing
	var across := WarDeploy.side_of(face)
	var hw := 0.0
	for p in _mover_men(mover):
		hw = maxf(hw, absf((p.ground_pos - lead).dot(across)))
	hw = clampf(hw, 1.0, 4.0)
	var ext := float(box.hi) if s > 0 else -float(box.lo)
	var to := o + sv * (ext + WRAP_GAP) + f * (float(box.front) + WRAP_AHEAD - hw)
	var shape := _wrap_shape(mover)
	var base := to
	var found := false
	for k in 17:  # (here, then 0.5 back, 0.5 forward, 1 back...: a wall, the stream or a pit near our flank moves its place along it)
		var c := base + f * (0.5 * float(int((k + 1) / 2.0)) * (-1.0 if k % 2 == 1 else 1.0))
		if _wrap_fits(c, [-sv, -f, (-sv - f).normalized()], shape, k):
			to = c
			found = true
			break
	if not found:
		return false
	var pts: Array = []
	var out_by := ext + WRAP_BERTH + hw
	if (lead - o).dot(f) > float(box.front) - 0.5 and (lead - o).dot(sv) < out_by:
		pts.append(o + sv * out_by + f * (float(box.front) + hw + WRAP_BERTH))  # (in front of our corner: out past the end first, clear of it)
	pts.append(to + sv * WRAP_BERTH)
	if not _wrap_way_clear(lead, pts, hw):
		var path: PackedVector2Array = crowd._grid.path(lead, to) if crowd != null and crowd._grid != null else PackedVector2Array()
		if path.is_empty() or hazards == null:
			return false
		pts = _detour_points(lead, to, path, hw)
		pts.pop_back()  # (the press point is the route's end, not a waypoint)
		if pts.is_empty():
			pts.append(lead)
	if not _wrap_formed(mover, pts[0]) or not _wrap_formed(mover, to):
		return false  # (some of it still across the stream or round a corner: it goes once every man can walk straight to its first point)
	_routes[mover] = {"pts": pts, "i": 0, "then": WarSquad.Order.CHARGE, "to": to, "live": true, "press": true, "wrap": s}
	_press_to.erase(mover)
	_wraps[mover] = {"s": s, "to": to, "at": elapsed, "idle": 0}
	mover.order(WarSquad.Order.MARCH, pts[0])
	wrap_log.append({"t": elapsed, "s": s, "to": to, "role": String(_role.get(sq, "")), "n": mover.alive_count()})
	if not _wrap_told.has(s):
		_wrap_told[s] = true
		_banner(BANNER_WRAP % _wrap_words(s))
	return true


## Whether every fighter of `mover` can walk straight to `at` over open ground (no wall, no stream; a hazard is the route's to go round).
func _wrap_formed(mover: Variant, at: Vector2) -> bool:
	if crowd == null or crowd._grid == null:
		return true
	var grid: WalkGrid = crowd._grid
	for p in _mover_men(mover):
		var span := at - p.ground_pos
		var steps := maxi(int(span.length() / (WalkGrid.CELL * 0.5)), 1)
		for i in range(1, steps + 1):
			if not grid.open_ground(p.ground_pos + span * (float(i) / float(steps))):
				return false
	return true


## A wrapper at its point (pressing) that has fought nobody for WRAP_IDLE looks steps in toward the nearest of our men within WRAP_REACH, to WRAP_GAP off him, on open ground with a
## clear way (else it stays).
func _wrap_step(mover: Variant) -> void:
	var e: Dictionary = _wraps[mover]
	if _wrap_order(mover) != WarSquad.Order.PRESS:
		e.idle = 0
		return
	var squads: Array = (mover as WarBattalion).members() if mover is WarBattalion else [mover]
	for m: WarSquad in squads:
		if m.fighting() > 0:
			e.idle = 0
			return
	e.idle = int(e.get("idle", 0)) + 1
	if int(e.idle) < WRAP_IDLE:
		return
	var lead: Vector2 = mover.lead()
	var best := WRAP_REACH
	var at := Vector2.INF
	for sq in ours:
		if _turned.has(sq) or sq.offstage:
			continue
		for p in sq.members():
			var dd := p.ground_pos.distance_to(lead)
			if dd < best:
				best = dd
				at = p.ground_pos
	if at == Vector2.INF or best <= WRAP_GAP + 0.5:
		return
	var dir := (at - lead) / best
	var to := lead + dir * (best - WRAP_GAP)
	var hw := 1.0
	for p in _mover_men(mover):
		hw = maxf(hw, absf((p.ground_pos - lead).dot(WarDeploy.side_of(dir))))
	hw = minf(hw, 4.0)
	if not _wrap_fits(to, [dir], _wrap_shape(mover)) or not _wrap_way_clear(lead, [to], hw):
		return
	e.idle = 0
	e.to = to
	_routes[mover] = {"pts": [to], "i": 0, "then": WarSquad.Order.CHARGE, "to": to, "live": true, "press": true, "wrap": int(e.s)}
	mover.order(WarSquad.Order.MARCH, to)


## Whether a foot body of Halcyon's other than `skip` presses our front, or is on its way to: its press point (or its road's end) lies before our line within its span.
func _front_planned(skip: Variant, box: Dictionary) -> bool:
	var side := WarDeploy.side_of(_anchors.facing)
	var o: Vector2 = _anchors.line
	var points: Array[Vector2] = []
	for mover: Variant in _press_to.keys():
		if mover != skip and is_instance_valid(mover) and mover.alive_count() > 0 and not _wraps.has(mover):
			points.append(_press_to[mover])
	for mover: Variant in _routes.keys():
		if mover == skip or not is_instance_valid(mover) or mover.alive_count() == 0 or _wraps.has(mover):
			continue
		var r: Dictionary = _routes[mover]
		if bool(r.get("press", false)) and r.get("to") is Vector2:
			points.append(r.to)
	for sq in halcyon:
		var mover: Variant = _mover(sq)
		if mover == skip or _wraps.has(mover) or sq.alive_count() == 0 or not WRAP_ROLES.has(String(_role.get(sq, ""))) or _wrap_order(mover) != WarSquad.Order.PRESS:
			continue
		points.append(mover.lead())
	for q in points:
		var u := (q - o).dot(side)
		if u >= float(box.lo) and u <= float(box.hi):
			return true
	return false


## A body past an end of our line whose end is taken, while nobody presses our front: it closes in along our front and presses it there (the wrap's front place, `_wraps` s 0).
func _close_in(mover: Variant, sq: WarSquad, box: Dictionary) -> bool:
	var f: Vector2 = _anchors.facing
	var side := WarDeploy.side_of(f)
	var o: Vector2 = _anchors.line
	var lead: Vector2 = mover.lead()
	var face: Vector2 = (mover as WarBattalion).facing if mover is WarBattalion else (mover as WarSquad).facing
	var hw := 0.0
	for p in _mover_men(mover):
		hw = maxf(hw, absf((p.ground_pos - lead).dot(WarDeploy.side_of(face))))
	var w := (float(box.hi) - float(box.lo)) * 0.5
	var mid := (float(box.hi) + float(box.lo)) * 0.5
	var room := maxf(w - minf(hw, w), 0.0)
	var c := clampf((lead - o).dot(side), mid - room, mid + room)
	var to := o + f * (float(box.front) + CONTACT_GAP) + side * c
	var pts: Array = [to]
	if not _wrap_way_clear(lead, pts, clampf(hw, 1.0, 4.0)):
		return false
	_routes[mover] = {"pts": pts, "i": 0, "then": WarSquad.Order.CHARGE, "to": to, "live": true, "press": true, "wrap": 0}
	_press_to.erase(mover)
	_wraps[mover] = {"s": 0, "to": to, "at": elapsed}
	mover.order(WarSquad.Order.MARCH, to)
	wrap_log.append({"t": elapsed, "s": 0, "to": to, "role": String(_role.get(sq, "")), "n": mover.alive_count()})
	return true


## How a body of `mover`'s stands once formed in its arrangement now, from its lead: Vector2(half its width, its depth) over its members' places, their figures' slots and their
## ranks (at least 1 by 1).
func _wrap_shape(mover: Variant) -> Vector2:
	var hw := 1.0
	var deep := 1.0
	var squads: Array = (mover as WarBattalion).members() if mover is WarBattalion else [mover]
	for m: WarSquad in squads:
		if m.alive_count() == 0:
			continue
		var off: Vector2 = (mover as WarBattalion).offset_of(m) if mover is WarBattalion else Vector2.ZERO
		var fr := m.front_reach()
		var b := Rect2(Vector2(-fr, 0.0), Vector2(2.0 * fr, fr))
		if m.ranks != null and m.ranks.count_alive() > 0:
			b = b.merge(m.rank_box_now())
		hw = maxf(hw, maxf(absf(off.x + b.position.x), absf(off.x + b.end.x)))
		deep = maxf(deep, off.y + b.end.y)
	return Vector2(hw, deep)


## Whether a body of `shape` (_wrap_shape) pressing at `at` stands clear facing each of `faces`: no wall, no stream, no pit under any of its places (a bush or a fence post its
## men step round), whichever of those ways it wheels to meet our men.
func _wrap_fits(at: Vector2, faces: Array, shape: Vector2, slot := 0) -> bool:
	if crowd == null or crowd._grid == null:
		return true
	var grid: WalkGrid = crowd._grid
	# Its samples: every 0.5 across (t) and deep (r) for each facing. The answer is every sample's, so they are looked at in the order that fails soonest (Z1 review: 17
	# places x 3 facings x every place of a body took up to 6 ms a look at the Capital's level 7): the sample last found blocked at this place (`slot`, one of
	# _wrap_begin's 17) first, then that facing and the others, each from its far rank (the stream or the wall lies beyond our flank). t and r are stepped by 0.5 from
	# -shape.x and from 0 as before, so the samples are the same points and the answer the same.
	var ts := PackedFloat64Array()
	var t := -shape.x
	while t <= shape.x + 0.001:
		ts.append(t)
		t += 0.5
	var rs := PackedFloat64Array()
	var r := 0.0
	while r <= shape.y + 0.001:
		rs.append(r)
		r += 0.5
	while _wrap_fit_hints.size() <= slot:
		var h0: Array[int] = [0, 0, 0]
		_wrap_fit_hints.append(h0)
	var hint: Array[int] = _wrap_fit_hints[slot]
	var hf: int = hint[0]
	var hti: int = hint[1]
	var hri: int = hint[2]
	if hf < faces.size() and hti < ts.size() and hri < rs.size():
		var hg: Vector2 = faces[hf]
		if _wrap_blocked(grid, at + WarDeploy.side_of(hg) * ts[hti] - hg * rs[hri]):
			return false
	var order: Array[int] = []
	if hf < faces.size():
		order.append(hf)
	for i in faces.size():
		if i != hf:
			order.append(i)
	for i in order:
		var g: Vector2 = faces[i]
		var across := WarDeploy.side_of(g)
		for ri in range(rs.size() - 1, -1, -1):
			for ti in ts.size():
				if _wrap_blocked(grid, at + across * ts[ti] - g * rs[ri]):
					var nh: Array[int] = [i, ti, ri]
					_wrap_fit_hints[slot] = nh
					return false
	return true


## A hazard's ground (a pit, a fire, a crack), or a solid wider than a body (a wall, the stream, a tent: solid a body's length either way too).
func _wrap_blocked(grid: WalkGrid, g: Vector2) -> bool:
	if grid.walkable(g):
		return false
	if grid.open_ground(g):
		return true
	return (not grid.open_ground(g + Vector2(1.0, 0.0)) and not grid.open_ground(g - Vector2(1.0, 0.0))) or (not grid.open_ground(g + Vector2(0.0, 1.0)) and not grid.open_ground(g - Vector2(0.0, 1.0)))


## Whether the straight legs from `lead` through `pts` cross no solid and no hazard (`hw` the body's half width).
func _wrap_way_clear(lead: Vector2, pts: Array, hw: float) -> bool:
	var from := lead
	for q: Vector2 in pts:
		if crowd != null and crowd._grid != null and not crowd._grid.clear_line(from, q):
			return false
		if hazards != null and hazards.count() > 0 and not hazards.blocks(from, q, hw * 0.5, true).is_empty():
			return false
		from = q
	return true


## "ON THE LEFT" / "ON THE RIGHT": the place of our line's end squad at end `s` (its block's words), by the facing when it stands in none.
func _wrap_words(s: int) -> String:
	var side := WarDeploy.side_of(_anchors.facing)
	var o: Vector2 = _anchors.line
	var best: WarSquad = null
	var best_u := -INF
	for sq in ours:
		if String(_role.get(sq, "")) == "line" and sq.alive_count() > 0:
			var u := (sq.centre() - o).dot(side) * float(s)
			if u > best_u:
				best_u = u
				best = sq
	var place := best.place_in_block() if best != null else ""
	if place != "left" and place != "right":
		place = "left" if s > 0 else "right"
	return String(LINE_PLACES[place])


## A member of our line that breaks (CW-L5, half its living fled) is a visible event (CW3-7): the banner names where it broke, a cue and a shake; a rallied member comes back to stand behind the
## line's nearer end as a plain squad (no rejoin, CW2-2).
func _line_look() -> void:
	for sq in ours:
		if not sq.hold_line or _turned.has(sq):
			continue
		if sq.broken():
			if not _line_broken.has(sq) and sq.alive_count() > 0:
				_line_broken[sq] = true
				_banner(BANNER_LINE_BREAKS % String(LINE_PLACES.get(sq.place_in_block(), "IN THE CENTRE")))
				cue.emit(WarSound.LINE_BREAKS, sq.centre())
		elif _line_broken.has(sq):
			_line_broken.erase(sq)
			if sq.alive_count() > 0 and not sq.in_battalion():
				sq.order(WarSquad.Order.HOLD, _line_end(sq.centre()))


## CW-P20, the late push: when nothing has been engaged for PUSH_AFTER seconds (a standoff, a ram that stands, a wave halted short) Halcyon's holding and riding
## squads and the Champion close on our line, so the battle never sits still while Halcyon has unbroken squads. Wave pressure, no number changed.
func _push() -> void:
	var after := float(_plan.push_after)
	if elapsed < _second_at or elapsed - _last_engage < after or elapsed - _last_push < after:
		return
	_last_push = elapsed
	for sq in ours:  # CW-W9c: a turned squad charges the nearest of Halcyon's with our line
		if _turned.has(sq) and sq.alive_count() > 0 and sq != _cat_crew:  # (a turned catapult crew keeps working it, for us)
			sq.order(WarSquad.Order.CHARGE, _nearest_squad_of(sq))
	for sq in halcyon:
		if sq.alive_count() == 0:
			continue
		match String(_role[sq]):
			"hold", "line", "vanguard", "flank", "champion":
				if String(_role[sq]) == "flank" and elapsed < KNIGHTS_AT:
					continue  # the knights ride with wave 3, never from camp before it
				var mover: Variant = _mover(sq)
				if (_routes.has(mover) and not bool(_routes[mover].get("live", false))) or _offstage.has(mover):
					continue  # still in its camp (or beyond the edge) waiting for its wave
				if _escorts.has(sq) or _held.has(mover):
					continue  # CW3-35: an escort walks with its engine, a halted mover waits for the siege's release
				if _wraps.has(mover) and int(_wraps[mover].s) != 0:
					continue  # (CW4 Z1: a body gone round our end presses our flank; the push does not call it back to the front)
				var block := block_of(sq)
				if block == null:
					sq.order(WarSquad.Order.CHARGE, _push_goal(sq, sq.centre()))
					_press_after(sq, String(_role[sq]), _front_point(CONTACT_GAP, sq.centre()))
				elif block.members()[0] == sq:  # a block charges as one, once
					block.order(WarSquad.Order.CHARGE, _push_goal(sq, block.centre()))
					_press_after(block, String(_role[sq]), _front_point(CONTACT_GAP, block.centre()))


## The longest stretch so far with no fight begun and no figure fallen while Halcyon still stood (seconds).
func engage_gap() -> float:
	return _gap_max


## Whether the squad `b` walks with has left its camp (its wave has started and its place in the stagger has come): a policy turns a bearer when his squad is on the field.
func bearer_marching(b: Person) -> bool:
	for sq in halcyon:
		if String(_role[sq]) == "bearer" and sq.members().has(b):
			var host: WarSquad = _hosts.get(sq)
			if host == null:
				return true
			var started := 1 if _stage.has("second") else (0 if _stage.has("host") else -1)
			return int(_wave.get(host, -1)) <= started and not _go_at.has(_mover(host))
	return false


func _count_fled(sq: WarSquad, our_side: bool) -> void:
	if our_side:
		return  # CW-W8: the god's own fear, Discord or whisper on our line costs our host no spirit
	var now := sq.fled()
	var was := int(_fled.get(sq, 0))
	if now == 0:
		_routed.erase(sq)
	elif not _routed.has(sq) and now >= 2 and now * 2 >= sq.alive():
		_routed[sq] = true  # a squad half in flight has broken: its banner falls and it cries out (look and sound only)
		cue.emit(WarSound.ROUT, sq.lead())
	if now > was:
		morale.fled(now - was, our_side)
	elif now < was:
		morale.rallied(was - now, our_side)
	_fled[sq] = now


func _our_near(at: Vector2, reach: float) -> bool:
	for sq in ours:
		for q in sq.members():
			if q.ground_pos.distance_to(at) <= reach:
				return true
	return false


## A whispered crusader wears our mark while the order holds (CW31); his own gold comes back after.
func _mark_whispers() -> void:
	if marks == null:
		return
	for sq in halcyon:
		for p in sq.members():
			var held := p.whisper_held()
			if held and not _marked.has(p):
				_marked[p] = true
				marks.add_figure(p, func() -> int: return WarMarks.allegiance(p))
			elif not held and _marked.has(p):
				_marked.erase(p)
				marks.remove(p)


## A turned crusader (a squad that swapped sides for good) or a raised dead wears our mark. `v` is any figure with a ground_pos.
func mark_ours(v: Variant) -> void:
	if v is Person:
		(v as Person).war_side_mark = WarSquad.SIDE_OURS
	if marks != null:
		marks.add_figure(v, func() -> int: return WarSquad.SIDE_OURS)


## Crusaders fleeing at the west edge with Halcyon's morale low leave the field (CW28); above LEAVE_MORALE they come back once calm.
func _leave_field() -> void:
	if morale.theirs >= LEAVE_MORALE:
		return
	for sq in halcyon:
		for p in sq.members():
			if (p.mind == Person.Mind.PANIC or p.mind == Person.Mind.FLEE) and p.ground_pos.x <= field.west_edge() + 3.0 and p != champion:
				if crowd != null:
					crowd._field.remove(p)
					crowd.soldiers.erase(p)
					crowd.citizens.erase(p)
				_fig.erase(p)
				p.queue_free()


func _stages() -> void:
	if elapsed >= _second_at - TELEGRAPH and not _told.has(1):
		_told[1] = true
		cue.emit(WarSound.COMMANDER_HORN if commander() == WarCommander.ZEALOT else WarSound.HORN, field.camp().get_center())
		_banner(BANNER_DUST_ZEALOT if commander() == WarCommander.ZEALOT else BANNER_DUST_SECOND)
	if elapsed >= KNIGHTS_AT - TELEGRAPH and not _told.has(2):
		_told[2] = true
		cue.emit(WarSound.HORN, field.champion_start())
		_banner(BANNER_DUST_THIRD)
	if elapsed >= HOST_MOVES_AT and not _stage.has("host"):
		_stage["host"] = true
		_start_wave(0)
	if elapsed >= _second_at and not _stage.has("second"):
		_stage["second"] = true
		_start_wave(1)
		_banner(BANNER_SECOND)
		_arrive_tools()
		_escort_engine()
	if elapsed >= KNIGHTS_AT and not _stage.has("knights"):
		_stage["knights"] = true
		for sq in halcyon:
			if String(_role[sq]) == "flank":
				_ride_knights(sq)
		_banner(BANNER_KNIGHTS % field.flank_name())
		cue.emit(WarSound.KNIGHTS, field.knight_line()[0])
	if elapsed >= CHAMPION_AT and not _stage.has("champion"):
		_stage["champion"] = true
		_arrive_champion()
		_ride_champion()
		_banner(BANNER_CHAMPION)
		_banner(WarScenes.champion_line_at(muster.champion, field) if muster != null and muster.champion >= 0 else WarScenes.champion_line(field))
		cue.emit(WarSound.CHAMPION, field.champion_start())
	if ram != null and ram.at_gate() and not _stage.has("ram_at"):
		_stage["ram_at"] = true
		_banner(BANNER_RAM_AT)
	if ram != null and not ram.wrecked() and ram.crews_left() == 0 and ram.crew_beside() < WarRam.CREW_MIN and not _stage.has("ram_stands"):
		_stage["ram_stands"] = true
		_banner(BANNER_RAM_STANDS)
	if not _riders_entry.is_empty():
		_riders_stage()


## Wave 3 brings the Champion, his guard and his priest onto the field (CW-P17): until now none of them exists, so no power can strike them.
func _arrive_champion() -> void:
	morale.theirs_floor = 0.0  # wave 3 is on the field: the spirit can break now (CW-P21)
	var guard_sq: WarSquad
	var priest_sq: WarSquad
	for e in _late:
		var unit := String(e.unit)
		var n := int(e.count)
		var kind := String(e.role)
		var sq: WarSquad
		match kind:
			"guard":
				sq = _squad(WarSquad.SIDE_HALCYON, unit, n, "", field.champion_start() + Vector2(1.5, 0.0), kind)
				guard_sq = sq
			"priest":
				sq = _squad(WarSquad.SIDE_HALCYON, unit, 1, "priest", field.champion_start() + Vector2(2.0, 0.0), kind)
				priests.append(sq.priest)
				priest_sq = sq
			"champion":
				sq = _squad(WarSquad.SIDE_HALCYON, unit, 1, "champion", field.champion_start(), kind)
				champion = sq.champion
		_wave[sq] = -1
		for p in sq.members():
			_max_hp[p] = p.health
	_late.clear()
	if champion == null:
		return
	if guard_sq != null:
		guard_sq.order(WarSquad.Order.GUARD, champion)
		_hunt_guard()  # the Hunter's guard leaves the Champion to join the hunt
	if priest_sq != null:
		_hosts[priest_sq] = null
		priest_sq.order(WarSquad.Order.GUARD, champion)
		sanctum.add_priest(priest_sq.priest, _champion_squad(), FIRST_CHANT)


## Our brawlers run at the nearest crusader squad that has reached the ford or crossed it (a Callable the squad reads each look).
func _nearest_squad_of(mine: WarSquad) -> Callable:
	return func() -> Vector2:
		var best := Vector2.INF
		var best_d := INF
		var from := mine.centre()
		for sq in halcyon:
			if sq.alive_count() == 0 or (sq.centre() - _anchors.line).dot(_anchors.facing) > BRAWL_REACH:
				continue
			var kind := String(_role[sq])
			if kind == "priest" or kind == "bearer" or kind == "crew" or kind == "guard" or kind == "tower_crew" or kind == "tower_load" or kind == "cat_crew":
				continue
			var d := sq.centre().distance_to(from)
			if d < best_d:
				best_d = d
				best = sq.centre()
		return best


## The middle of our living archers (they stand on the wall walk), else the Prophet's place.
func _archer_centre() -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for sq in wall_archers:
		for p in sq.members():
			sum += p.ground_pos
			n += 1
	if n > 0:
		return sum / float(n)
	return prophet.ground_pos if prophet != null and is_instance_valid(prophet) else _anchors.prophet


## The knights ride the drawn flank at pace 1.6 (waypoints of WarField.knight_line()), then charge: at the gate our line as before, at the ford and the hill the nearer end of our line (CW3-23;
## the archers are on the wall, out of their reach).
func _ride_knights(sq: WarSquad) -> void:
	var line := field.knight_line()
	var pts: Array[Vector2] = []
	for i in range(1, line.size() - 1):
		pts.append(line[i])
	var charge_to: Variant = Vector2(minf(line[line.size() - 1].x, LINE_X - minf(float(_plan.halt_short), HOST_STANDS_SHORT)), line[line.size() - 1].y)
	if String(_anchors.at) != "gate":
		charge_to = _knight_goal(sq)  # at the ford and the hill the knights ride at the nearer end of our line (CW3-23)
	if _plan.hunt.has("flank"):  # the Hunter's knights ride at our leaders first, then where they would have gone (CW3-34)
		var fixed: Variant = charge_to
		charge_to = _hunt_goal(fixed if fixed is Callable else func() -> Vector2: return fixed)
	_routes[sq] = {"pts": pts, "i": 0, "then": WarSquad.Order.MARCH, "to": charge_to, "live": false}
	sq.order(WarSquad.Order.MARCH, pts[0])


## Where the knights of `sq` charge at the ford and the hill: the rear of the nearer end of our line, followed as the fight moves (our line's centre when none stands).
func _knight_goal(sq: WarSquad) -> Callable:
	return func() -> Vector2:
		var g := _line_end_goal(sq.centre())
		return g if g != Vector2.INF else Vector2(_anchors.line)


func _ride_champion() -> void:
	var sq := _champion_squad()
	if sq == null:
		return
	var fy := field.ford_y()
	var pts: Array[Vector2] = [Vector2(WarField.STREAM_X - 3.0, fy), Vector2(WarField.STREAM_X + WarField.STREAM_W + 3.0, fy)]
	_routes[sq] = {"pts": pts, "i": 0, "then": WarSquad.Order.MARCH, "to": _champion_goal, "live": true}
	sq.order(WarSquad.Order.MARCH, pts[0])


## Our morale warnings (no hidden losses): at 40 and 20, repeated every WARN_REPEAT seconds while it stays below.
func _warn(delta: float) -> void:
	var words := morale.warning()
	if words == "":
		_warn_last = ""
		_warn_in = 0.0
		return
	_warn_in -= delta
	if words != _warn_last or _warn_in <= 0.0:
		_warn_last = words
		_warn_in = WARN_REPEAT
		_banner(words)
		cue.emit(WarSound.DISMAY, field.gate_front())


## Win checks first, then loss checks (CW11): a winning strike never also loses.
func _judge() -> void:
	if morale.routed_theirs():
		_steps.spirit = true
		_end(Phase.WON, "broken")
	elif _stage.has("champion") and living(halcyon) == 0:
		_steps.spirit = true
		_end(Phase.WON, "cleared")
	elif _gate_broken:
		_end(Phase.LOST, "gate")
	elif morale.routed_ours():
		_end(Phase.LOST, "routed")
	elif rules != null and rules.time_left <= 0.0:
		_end(Phase.LOST, "dawn")


func _end(to: Phase, why: String) -> void:
	phase = to
	_reason = why
	if is_instance_valid(tower):
		tower.halt()  # it docks, lands and unbars nothing more
	if is_instance_valid(catapult):
		catapult.stand_down()  # no more stones, no shadow left to fall
	if to == Phase.WON:
		_steps.gate = true
		cue.emit(WarSound.WIN, field.gate_front())
	else:
		cue.emit(WarSound.LOSE, field.gate_front())
	match why:
		"broken", "cleared":
			_banner(BANNER_WON)
		"gate":
			_banner(BANNER_GATE)
		"routed":
			_banner(BANNER_ROUTED)
		"dawn":
			_banner(BANNER_DAWN)


func _banner(text: String) -> void:
	if rules != null:
		rules.banner.emit(text)


## The bench: every figure healed each frame (the peak is all of them standing), both bars full, nothing ends.
func _bench_step(delta: float) -> void:
	morale.ours = WarMorale.START
	morale.theirs = WarMorale.START
	for k: Variant in _max_hp.keys():  # untyped: a freed figure is a key too, and assigning it to a typed loop variable errors
		if is_instance_valid(k) and (k as Person).is_alive():
			(k as Person).health = float(_max_hp[k])
	for list: Array in [halcyon, ours, host_reserve]:  # (F20: the ranks stand at full health too: a rank-only host loses nobody to a bench's shots)
		for sq: WarSquad in list:
			if sq.ranks != null:
				sq.ranks.heal_all()


## The bench's view: the middle of every living figure and how many there are (the bench times the frames with the camera on the fight).
func bench_focus() -> Dictionary:
	var sum := Vector2.ZERO
	var n := 0
	var all := 0
	for k: Variant in _fig.keys():
		if is_instance_valid(k) and (k as Person).is_alive():
			sum += (k as Person).ground_pos
			all += 1
			if not (k as Person).parked:
				n += 1  # (A6: the figures on the field, a man at rest not among them: the live count the bench reports)
	return {"at": sum / maxf(all, 1.0), "n": n}


## A photograph aid (Game --shots): the ground point a view name means, INF for none: "fight" every living figure's middle, "host" Halcyon's, "ours" ours, or "<x>x<y>".
func focus_at(view: String) -> Vector2:
	if view == "fight":
		return bench_focus().at
	if view == "host" or view == "ours":
		var side := WarSquad.SIDE_HALCYON if view == "host" else WarSquad.SIDE_OURS
		var sum := Vector2.ZERO
		var n := 0
		for k: Variant in _fig.keys():
			if is_instance_valid(k) and (k as Person).is_alive() and (k as Person).side == side:
				sum += (k as Person).ground_pos
				n += 1
		return sum / float(n) if n > 0 else Vector2.INF
	if view == "front" or view == "meet":
		# "front": the middle of Halcyon's twelve leading figures; "meet": half way between the closest pair, one of each side.
		var theirs: Array[Person] = []
		var mine: Array[Person] = []
		for k: Variant in _fig.keys():
			if is_instance_valid(k) and (k as Person).is_alive() and not (k as Person).inside:
				(theirs if (k as Person).side == WarSquad.SIDE_HALCYON else mine).append(k as Person)
		if view == "front":
			theirs.sort_custom(func(a: Person, b: Person) -> bool: return a.ground_pos.x > b.ground_pos.x)
			var sum := Vector2.ZERO
			var n := mini(12, theirs.size())
			for i in n:
				sum += theirs[i].ground_pos
			return sum / float(n) if n > 0 else Vector2.INF
		var best := INF
		var at := Vector2.INF
		for a: Person in theirs:
			for b: Person in mine:
				var d := a.ground_pos.distance_squared_to(b.ground_pos)
				if d < best:
					best = d
					at = (a.ground_pos + b.ground_pos) * 0.5
		return at
	var xy := view.split("x")
	return Vector2(float(xy[0]), float(xy[1])) if xy.size() == 2 else Vector2.INF


## `--bench` (Mission): both hosts stay at peak and the field is never settled.
func bench() -> void:
	benching = true


# --- the ending ----------------------------------------------------------------------------------------------------------------------

## How the battle ended: "broken" or "cleared" (won), "gate", "routed" or "dawn" (lost); "" while it runs.
func reason() -> String:
	return _reason


func lost_reason() -> String:
	return _reason if phase == Phase.LOST else ""


func stages_done() -> bool:
	return phase == Phase.WON


## Our militia on their feet (the Prophet is not counted): the survivors the town keeps as veterans, up to a third of the host (GodNight reads it); squads turned from Halcyon do not count.
func survivors() -> int:
	var n := 0
	for sq in ours:
		if String(_role[sq]) != "prophet" and not _turned.has(sq):  # a squad that came over from Halcyon is no veteran of the town's
			n += sq.alive_count()
	return n + living(host_reserve)


func report() -> Dictionary:
	var out := {"crusade": {"won": phase == Phase.WON, "survivors": survivors(), "reason": _reason, "town": muster.town if muster != null else "",
		"host": muster.host if muster != null else 0, "crusaders": muster.crusade if muster != null else 0, "our_morale": int(morale.ours),
		"their_morale": int(morale.theirs), "fallen": _fallen_ours, "banners": _banners_taken if phase == Phase.WON else 0,
		"captains": captains(),
		"level": muster.level if muster != null else 1, "tools": Array(muster.tools) if muster != null else [],
		"champion": muster.champion if muster != null and muster.champion >= 0 else WarScenes.champion_index(field),
		"champion_felled": _champ_down or (champion != null and not (is_instance_valid(champion) and champion.is_alive())),
		"kills": kills_report(), "named_fell": named_fell()}}
	_lanes_report(out)
	return out


## The chase stems play while the Champion rides (the spec's music line), the battle's own layers before and after.
func music_mood() -> StringName:
	return &"chase" if phase == Phase.BATTLE and _stage.has("champion") else &""


## How many figures are in a fight now, and the middle of them ({n, at}); `at` is INF with none. Sound only (WarSound counts twice a second).
func engaged() -> Dictionary:
	var n := 0
	var sum := Vector2.ZERO
	for list: Array[WarSquad] in [halcyon, ours]:
		for sq in list:
			for p in sq.members():
				if p.mind == Person.Mind.FIGHT and p.is_alive():
					n += 1
					sum += p.ground_pos
	return {"n": n, "at": sum / float(n) if n > 0 else Vector2.INF}


# --- the powers' hooks ---------------------------------------------------------------------------------------------------------------

## CW-W8: our militia, veterans and Prophet are spared every death a power deals; only a crusader's blow (frenzy) kills them.
func spares_from_god(p: Person, kind: StringName) -> bool:
	if p == null or p.side != WarSquad.SIDE_OURS:
		return false
	# a frenzy death is a crusader's blade only when Halcyon's figure struck it, or his stone or deck blow (`_weapon_blow`); a hound's bite, a maddened friend's blow or any power's own
	# frenzy kill (the Grave Tide's slam) is the god's, and spares (CW3 task 3)
	return kind != &"frenzy" or not (p.blow_side == WarSquad.SIDE_HALCYON or _weapon_blow)


func spares_from_risen(p: Person) -> bool:
	return p != null and WarMarks.allegiance(p) == WarSquad.SIDE_OURS


func cast_refusal(key: String, at: Vector2, _extra := {}) -> String:
	var why := ""
	for e: Variant in [ram, tower, catapult]:  # Skylift cannot take up any engine (CW21, CW2-19, CW2-20)
		if is_instance_valid(e):
			why = String(e.refusal_for(key, at))
			if why != "":
				break
	if why == "" and sanctum.refusal(at) != "":
		return "ground"
	return why


func refused_words(_slot: int, reason_code: String) -> String:
	match reason_code:
		"heavy":
			return WarRam.LIFT_WORDS
		"ground":
			return WarSanctum.WORDS
	return ""


## Why a cast of `key` at `at` would fail now, in the HUD's words ("" when it would not).
func why_not(key: String, at: Vector2) -> String:
	return refused_words(0, cast_refusal(key, at))


## The nearest engine (the ram, the siege tower, the catapult) a power's point `at` falls on, or null (the ram first at a tie).
func _engine_at(at: Vector2) -> Variant:
	var best: Variant = null
	var best_d := INF
	for e: Variant in [ram, tower, catapult]:
		if is_instance_valid(e) and (e.takes(at, RAM_REACH) as Vector2) != Vector2.INF:
			var d := (e.ground_pos as Vector2).distance_to(at)
			if d < best_d:
				best_d = d
				best = e
	return best


func ember_target(at: Vector2) -> Vector2:
	var e: Variant = _engine_at(at)
	return e.ground_pos if e != null else Vector2.INF


## CW4 Z3: an Ember aimed at the planks of a bridge burns it, whoever stands there.
func ember_deck(at: Vector2) -> Vector2:
	return at if _deck_at(at) != null else Vector2.INF


func embered(at: Vector2) -> bool:
	var br := _deck_at(at)
	if br != null:
		br.die(&"fire")
		return true
	var e: Variant = _engine_at(at)
	return e != null and e.take_blow(&"fire")  # a burn is two blows on the tower (wood)


func blight_target(at: Vector2) -> Vector2:
	var e: Variant = _engine_at(at)
	return e.ground_pos if e != null else Vector2.INF


func blighted(at: Vector2) -> bool:
	var e: Variant = _engine_at(at)
	return e != null and e.take_blow(&"rot")


func blight_words(at: Vector2) -> String:
	return WORDS_BLIGHT if blight_target(at) != Vector2.INF else ""


func busy(p: Person) -> bool:
	return _fig.has(p)


# --- what the player sees ------------------------------------------------------------------------------------------------------------

func tags() -> Array[MapTag]:
	for i in range(_tags_cache.size() - 1, -1, -1):
		var who = _tags_cache[i].who
		if who == null:
			continue  # a place's tag (the riders' entry) marks no one
		if not is_instance_valid(who) or (who is Person and not (who as Person).is_alive() and who != ram):
			_tags_cache.remove_at(i)
	return _tags_cache


func _build_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if ram != null and is_instance_valid(ram) and not ram.wrecked():
		out.append(MapTag.person(ram, LegendPanel.DANGER, ram.tag_words(), true))
	for engine: Variant in [tower, catapult]:
		if is_instance_valid(engine) and not (engine as DummyEnemy).wrecked() and String(engine.tag_words()) != "":
			out.append(MapTag.person(engine, LegendPanel.DANGER, String(engine.tag_words()), true))
	if not _riders_entry.is_empty() and not _stage.has("riders") and elapsed >= WarRiders.RIDERS_AT - WarRiders.TELEGRAPH:
		out.append(MapTag.place(WarRiders.entry(field).from, LegendPanel.DANGER, TAG_RIDERS % ceili(WarRiders.RIDERS_AT - elapsed), 0.0, true))
	if captain != null and is_instance_valid(captain) and captain.is_alive() and riders != null and not _turned.has(riders):
		out.append(MapTag.person(captain, LegendPanel.DANGER, TAG_CAPTAIN, true))
	if champion != null and is_instance_valid(champion) and champion.is_alive():
		out.append(MapTag.person(champion, LegendPanel.DANGER, TAG_CHAMPION, true))
	for p in priests:
		if is_instance_valid(p) and p.is_alive():
			var left := sanctum.chant_left(p)
			out.append(MapTag.person(p, LegendPanel.DANGER, TAG_SANCTIFYING % ceili(left) if left > 0.0 else TAG_PRIEST, true))
	for b in bearers:
		if is_instance_valid(b) and b.is_alive():
			out.append(MapTag.person(b, LegendPanel.DANGER, TAG_BEARER, true))
	if prophet != null and is_instance_valid(prophet) and prophet.is_alive():
		out.append(MapTag.person(prophet, LegendPanel.CLEAR, TAG_PROPHET, true))
	_hazards_tags(out)
	_commander_tags(out)
	_works_tags(out)
	return out


func hud_rows() -> PackedStringArray:
	return _rows_cache


func _build_rows() -> PackedStringArray:
	return PackedStringArray([STEP_RAM, STEP_SPIRIT, STEP_CHAMPION, STEP_GATE])


func row_marks() -> Dictionary:
	return _marks_cache


func _build_marks() -> Dictionary:
	return {STEP_RAM: "ok" if _steps.ram else "", STEP_SPIRIT: "ok" if _steps.spirit else "", STEP_CHAMPION: "ok" if _steps.champion else "",
		STEP_GATE: "ok" if _steps.gate else ""}


func war_bar() -> Dictionary:
	return _bar_cache


## The war bar's numbers (the HUD draws them at the top centre): each side's spirit as a share of its half, the god's colour and Halcyon's gold, the lock while
## CW-P21's floor holds (a wave still to come), the gate's blows left of GATE_BLOWS, the two hosts' figures and the four steps' ticks.
func _build_bar() -> Dictionary:
	return {"ours": clampf(morale.ours / 100.0, 0.0, 1.0), "theirs": clampf(morale.theirs / 100.0, 0.0, 1.0),
		"ours_col": WarPalette.side_colour(WarSquad.SIDE_OURS), "theirs_col": WarPalette.HALCYON_GOLD, "locked": morale.theirs_floor > 0.0,
		"gate": _gate, "gate_max": WarRam.GATE_BLOWS, "ours_n": living(ours) + living(host_reserve), "theirs_n": living(halcyon),
		"steps": [_steps.ram, _steps.spirit, _steps.champion, _steps.gate]}


## Rebuilds the HUD's tags, rows, marks and colours (the look tick, and once at the start).
func _refresh_views() -> void:
	_tags_cache = _build_tags()
	_rows_cache = _build_rows()
	_marks_cache = _build_marks()
	_bar_cache = _build_bar()


func living(list: Array[WarSquad]) -> int:
	var n := 0
	for sq in list:
		n += sq.alive_count()  # (Crusade War 4: the fighters and the ranks behind them)
	return n


## The strip's rows: the stages still to come and the ram's arrival and the gate's fall, as `{"in": seconds, "label": words}`.
func strip_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if phase != Phase.BATTLE:
		return out
	for row in [[_second_at, "The second wave crosses"], [KNIGHTS_AT, "The knights and the Champion arrive"]]:
		if elapsed < float(row[0]):
			out.append({"in": float(row[0]) - elapsed, "label": String(row[1])})
	if ram != null and not ram.wrecked():
		var fall := gate_eta()
		if fall > 0.0:
			out.append({"in": fall, "label": "The gate falls"})
	if is_instance_valid(tower) and not tower.wrecked() and not tower.is_docked():
		out.append({"in": tower.eta(), "label": "The siege tower reaches the wall"})
	if not _riders_entry.is_empty() and elapsed < WarRiders.RIDERS_AT:
		out.append({"in": WarRiders.RIDERS_AT - elapsed, "label": "The riders ride in"})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["in"]) < float(b["in"]))
	return out


## Seconds until the gate falls if nothing changes (the ram's way to the gate at its pace, then its blows), -1 once it is broken or the ram is gone.
func gate_eta() -> float:
	if ram == null or ram.wrecked() or ram.gate_is_broken():
		return -1.0
	var to_go := 0.0
	if not ram.at_gate():
		to_go = WarRam.ARRIVE_SECONDS * (1.0 - ram.road_progress() / maxf(ram.road_length(), 0.01))
	return to_go + float(_gate) * WarRam.RAM_STRIKE


## The loss warning: the gate's fall inside the last minute.
func threats() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var eta := gate_eta()
	if phase == Phase.BATTLE and eta > 0.0 and eta <= LONGEST_WAIT and ram.at_gate():
		out.append(NightThreat.make(&"gate", "THE GATE FALLS", "STOP THE RAM", eta, ram.ground_pos))
	if phase == Phase.BATTLE and is_instance_valid(tower) and tower.unbar_running():
		out.append(NightThreat.make(&"unbar", "THE LOAD UNBARS THE GATE", "BREAK THE TOWER OR ITS LOAD", tower.unbar_left(), tower.ground_pos))
	return out


func tour() -> Array:
	var out := []
	out.append([field.camp().get_center(), "Halcyon's host."])
	out.append([_anchors.line if not _anchors.is_empty() else Vector2(LINE_X, 0.0), "Your line."])
	out.append([field.gate_at(), "Your gate."])
	return out


# --- the opening and ending scenes (polish lane M) -----------------------------------------------------------------------------------

## The opening pan is quick: a 0.5 s move and a 0.667 s hold per stop, 4.0 s in all (Mission reads it as the tour's pace).
func tour_pace() -> Vector2:
	return Vector2(0.5, 2.0 / 3.0)


## The herald's proclamation and our Prophet's answer, banner lines said after the pan while the clock still waits (Mission, intro only).
func opening_lines() -> Array[String]:
	var out: Array[String] = []
	for l: String in WarScenes.proclamation(field):
		out.append(l)
	return out


## Where the speaker of line `i` stands: the herald is the first Standard Bearer of Halcyon's host, the Prophet is our Prophet (the camp and our line when none is on the field).
func opening_spot(i: int) -> Vector2:
	if field == null:
		return Vector2.INF
	if i == 0:
		for b in bearers:
			if is_instance_valid(b) and b.is_alive():
				return b.ground_pos
		return field.camp().get_center()
	if prophet != null and is_instance_valid(prophet):
		return prophet.ground_pos
	return _anchors.line if not _anchors.is_empty() else Vector2(LINE_X, 0.0)


## Mission says line `i`: the herald's trumpet, then our Prophet's reply, each where the speaker stands.
func opening_said(i: int) -> void:
	var at := opening_spot(i)
	if at != Vector2.INF:
		cue.emit(WarSound.HERALD if i == 0 else WarSound.PROPHET, at)


## The camera rests on the speaker while a line is up.
func opening_focus(i: int) -> Vector2:
	return opening_spot(i)


## Any key press skips the opening, not only Space, Enter and a click.
func skip_on_any_key() -> bool:
	return true


# --- the position and the works (Crusade War 4: no Deploy panel and no Faith; the captains choose, lane D) ------------------------------------------------------

## The works laid on the field now (WarWorks.setup's input): {"at", "works"}. Only the bench and the dev tools lay any here; the captains' own works come with D3.
var _deploy := WarDeploy.DEFAULT.duplicate(true)
var _captains := {"at": "gate", "works": [], "why": "", "banner": "", "line": ""}


## What the captains chose for this night: {"at", "works", "why", "banner", "line"} (WarCaptains.choose; the gate, no works and no words before the battle has begun).
func captains() -> Dictionary:
	return _captains


## The bench's field (`--bench-works`, CW3's bench): our host at the gate (F32: the captains' table never moves it) and WORKS_MAX works, every one complete at 0 s, no builders.
func bench_works() -> void:
	if elapsed > 0.0 or phase != Phase.BATTLE or field == null:
		return
	_site_end()
	_deploy = WarDeploy.valid({"at": "gate", "works": {"stakes": 1, "oil": 2, "barricade": 1}})
	if String(_anchors.at) != "gate":
		stand_at("gate")
	_lay_works()
	_site = WarWorksSite.new().setup(self, {"at": "gate", "works": ["stakes", "oil", "oil", "barricade"], "complete": true})


## Our host stands at position `at` (only before the clock; lanes A, B, C and the tests use it): every squad of ours but the archers (they stay on the wall walk) is placed on its row there and faces the foe, and Halcyon's routes end at the
## position's front (a host not yet on the road).
func stand_at(at: String) -> void:
	if elapsed > 0.0 or phase != Phase.BATTLE or field == null:
		return  # before the clock only
	_anchors = WarDeploy.anchors(field, at)
	_perks = WarDeploy.perks(at)
	var lone := {}  # squad -> where it would stand alone
	for e in _ours_plan:
		var sq: WarSquad = e.sq
		match String(e.kind):
			"gate":
				lone[sq] = _anchors.veterans
			"prophet":
				lone[sq] = _anchors.prophet
			"charge":
				lone[sq] = WarDeploy.flank_post(_anchors, int(e.k) % 2, int(e.k) / 2)
			_:
				lone[sq] = WarDeploy.place(_anchors, String(e.row), int(e.k), int(e.total))
	var done := {}
	for b in battalions:
		var mem := b.members()
		if mem.is_empty() or not lone.has(mem[0]):
			continue  # (one of Halcyon's)
		var sum := Vector2.ZERO
		for sq in mem:
			sum += lone[sq]
			done[sq] = true
		var centre := sum / float(mem.size())
		b.order(mem[0].current_order, centre)
		b.place_at(centre, _anchors.facing)
	for sq: WarSquad in lone:
		if done.has(sq):
			continue
		sq.order(sq.current_order, lone[sq])
		sq.snap(lone[sq], _anchors.facing)
	for sq in ours:  # (CW4 seam of A4 and D1: the gate's yard lays each ranked squad's rows from where every squad of ours stands and faces; a squad placed while the rest still faced the old position kept rows laid without them)
		if sq.ranks != null and sq.rank_layout.is_valid():
			sq.ranks_resync()
			sq.ranks.set_down()
	for sq in wall_archers:  # (the archers never move: they are on the wall at every position, CW3-16)
		sq.set_reach_bonus(float(_perks.get("wall_reach", 0.0)))
	for r: Dictionary in _routes.values():
		if r.has("ts"):
			r.to = _route_to(r)
			r.pts = _route_pts(r)
	for col in _columns:  # (A4 fix 1, F0: the columns were made before the deploy, on the gate's road: at the ford they walked on past their blocks, through our line, and the foes woke their ranks)
		var cr: Dictionary = _routes.get(_solo_of(col), {})
		if not cr.is_empty():
			cr.pts = _column_road(_column_for.get(col))


## The works of `_deploy` laid on the field (the old ones taken up), each built to `progress` (1: whole; the captains' site lays them at 0 and builds them in view); none when it names none.
func _lay_works(progress := 1.0) -> void:
	if is_instance_valid(works):
		if works.is_inside_tree():
			works.get_parent().remove_child(works)
		works.free()
	works = null
	if (_deploy.works as Dictionary).is_empty():
		return
	works = WarWorks.new().setup(field, _deploy, progress)
	if _art != null:
		_art.add_child(works)


## CW3 fix wave (the hill's own defence, in place of the archers it lost): a figure of ours standing on the hill strikes `crest_blow` times as hard. 1.0 elsewhere and at the other positions.
func _crest_edge(p: Person) -> float:
	if not _perks.has("crest_blow") or not field.hill().has_point(p.ground_pos):
		return 1.0
	return float(_perks.crest_blow)


## The share of its blow a Halcyon figure keeps now: the wade in the ford (FORD), every blow at a figure on the hill (HILL, CW3-19), a bolt at a figure on the wall walk (the merlons,
## every position, CW3-22). 1.0 elsewhere.
func _cut_halcyon(p: Person) -> float:
	if _perks.is_empty():
		return 1.0
	var cut := 1.0
	if _perks.has("wade_blow") and field.ford().has_point(p.ground_pos):
		cut *= float(_perks.wade_blow)
	var foe := p.fight_target
	if foe != null and is_instance_valid(foe):
		if _perks.has("uphill_blow") and field.hill().has_point(foe.ground_pos):
			cut *= float(_perks.uphill_blow)
		if _perks.has("wall_cover") and _bolt_men.has(p) and WarWallWalk.on_walk(foe.ground_pos):
			cut *= float(_perks.wall_cover)
	return cut


## The works and the position's perks on Halcyon's figures, at each look: the pace shares (stakes and the barricade x0.5, the wade and the hill x0.7), the mounted figures
## the stakes hurt, and the oil burning. Nothing at all when there are none (the gate with no works: every run as it was).
func _work_effects(dt: float) -> void:
	if works == null and not _perks.has("wade_pace") and not _perks.has("uphill_pace"):
		return
	var stakes := works != null and int(works.standing().stakes) > 0
	var ford := field.ford()
	var hill := field.hill()
	for sq in halcyon:
		for p in sq.members():
			var share := works.pace_mult(p, true) if works != null else 1.0
			if _perks.has("wade_pace") and ford.has_point(p.ground_pos):
				share *= float(_perks.wade_pace)
			if _perks.has("uphill_pace") and hill.has_point(p.ground_pos):
				share *= float(_perks.uphill_pace)
			if not is_equal_approx(float(p.pace_holds.get(_hold_key, 1.0)), share):
				if is_equal_approx(share, 1.0):
					p.free_pace(_hold_key)
				else:
					p.hold_pace(_hold_key, share)
			if stakes:
				var hurt := works.touch(p)
				if hurt > 0.0:
					p.hurt(hurt, null)  # the row's point, a crusader blow: it never kills as a power does
	_burn_oil(dt)


## The oil that burns (WarWorks.lit): each Halcyon figure and engine standing in a patch is scorched, and falls to the fire after GroundFire.BURN_KILL seconds in it. The patch's
## burn is its cast's (CW-W1): the cast's number is the director's while it burns, so one cast is one blow on an engine and one wound on the Champion however long it burns.
## Our host and the risen are spared (CW-W8), a figure inside a Sanctified ring is spared by the ring itself.
func _burn_oil(dt: float) -> void:
	if works == null or crowd == null or crowd._field == null:
		return
	var lit := works.lit()
	if lit.is_empty():
		_oil_heat.clear()
		return
	var saved := _cast_no
	var inside := {}
	for patch: Dictionary in lit:
		_cast_no = int(patch.cast)
		for e in crowd._field.in_radius(patch.at, float(patch.r)):
			var p := e as Person
			if p != null and (p.inside or p.side != WarSquad.SIDE_HALCYON or spares_from_risen(p)):
				continue
			if p == null and not (e == ram or e == tower or e == catapult):
				continue  # (the engines burn: the ram, the tower, the catapult)
			var id := e.get_instance_id()  # (keyed by instance id, never by the figure: a freed one is no key, I1)
			inside[id] = true
			var heat := float(_oil_heat.get(id, 0.0)) + dt
			if p != null and not _oil_heat.has(id):
				p.panic(patch.at, float(patch.r) + GroundFire.THREAT_PAD, &"fire", false)
			if p != null:
				p.scorched_left = GroundFire.SCORCH_SHOW
			if heat >= GroundFire.BURN_KILL - 0.001:
				heat = 0.0
				crowd._field.kill(e, &"fire", patch.at)
			_oil_heat[id] = heat
	_cast_no = saved
	for id: int in _oil_heat.keys():
		if not inside.has(id):
			_oil_heat.erase(id)


# --- Halcyon's tools (Crusade War 2: CW2-17 to CW2-21) -------------------------------------------------------------------------------------

## Wave 2 brings the level's engines out of camp: the siege tower with its crew and its load, the catapult with its crew. They are made now, not at the start, so no power finds
## them before they roll (as the Champion, CW-P17).
func _arrive_tools() -> void:
	if _tools_late.is_empty():
		return
	for e in _tools_late:
		var role := String(e.role)
		var sq := _squad(WarSquad.SIDE_HALCYON, String(e.unit), int(e.count), "", field.road()[0], role)
		_wave[sq] = -1
		for p in sq.members():
			_max_hp[p] = p.health
			_nudge_from_rings(p)
		match role:
			"tower_crew":
				_tower_crew = sq
			"tower_load":
				_tower_load = sq
			"cat_crew":
				_cat_crew = sq
	_tools_late.clear()
	var parent: Node = crowd._parent if crowd != null else null
	if _tower_crew != null and _tower_load != null:
		_make_tower(parent)
	if _cat_crew != null:
		_make_catapult(parent)


func _make_tower(parent: Node) -> void:
	tower = WarTower.new().setup_tower(crowd._field if crowd != null else null, parent, WarTower.road_to_bend(field), WarTower.TOWER_DOCK, crowd)
	tower.take_lane(-ENGINE_LANE)
	tower.crew = _tower_crew.members()
	tower.new_crew_provider = func() -> Array: return _fresh_crew(tower, _tower_crew, CrusadeMuster.CREW)
	tower.cast_serial = func() -> int: return _cast_no
	var road := WarTower.road_for(field)
	tower.obstacle = func() -> bool: return works != null and works.holds(tower.road_progress(), road)  # the barricade holds every engine (CW2-10)
	tower.obstacle_struck.connect(func() -> void:
		if works != null:
			works.strike_barricade())
	tower.load_provider = func() -> Array: return _tower_load.members() if _tower_load != null else []
	tower.unbar_counts = _load_counts
	tower.docked.connect(_on_tower_docked)
	tower.landed.connect(_on_tower_landed)
	tower.unbarred.connect(_on_unbarred)
	tower.tower_wrecked.connect(_on_tower_wrecked)
	for p in _tower_crew.members():
		_guarded[p] = {"engine": tower, "load": false}
	for p in _tower_load.members():
		_guarded[p] = {"engine": tower, "load": true}
	_tower_crew.order(WarSquad.Order.CREW, tower)
	_tower_load.order(WarSquad.Order.GUARD, tower)  # the load walks beside it (its crew rings it closer)
	if marks != null:
		marks.add_figure(tower, func() -> int: return WarSquad.SIDE_HALCYON)
	_banner(BANNER_TOWER_ROLLS)
	cue.emit(WarSound.TOWER_LEAVES, field.road()[0])


func _make_catapult(parent: Node) -> void:
	var at := WarCatapult.emplacement(field, _anchors.line)
	catapult = WarCatapult.new().setup(crowd._field if crowd != null else null, parent, field.road(), at, crowd)
	catapult.take_lane(ENGINE_LANE)
	catapult.crew = _cat_crew.members()
	catapult.new_crew_provider = func() -> Array: return _fresh_crew(catapult, _cat_crew, CrusadeMuster.CAT_CREW)
	catapult.cast_serial = func() -> int: return _cast_no
	catapult.target_provider = _stone_target
	catapult.hurt_at = _stone_hurts
	var road := field.road()
	catapult.obstacle = func() -> bool: return works != null and works.holds(catapult.road_progress(), road)
	catapult.obstacle_struck.connect(func() -> void:
		if works != null:
			works.strike_barricade())
	catapult.throw_warned.connect(func(to: Vector2, eta: float) -> void:
		if marks != null:
			marks.add_shadow(to, WarCatapult.STONE_R, marks.now() + eta))  # the stone's shadow: no hidden hit
	catapult.wall_every = int(_plan.wall_every)
	catapult.stone_thrown.connect(func(from: Vector2, to: Vector2, flight: float) -> void:
		_stones += 1
		if _stones >= 2:
			_siege_release(true)  # the catapult's second stone is an engine's strike (CW3-35)
		cue.emit(WarSound.CATAPULT_THROW, from)
		if shots != null:
			shots.throw_stone(from, catapult.cup_px(0.0), to, flight, WarWallWalk.deck_h(to.y) if WarWallWalk.on_walk(to) else 0.0))
	catapult.throw_cancelled.connect(func(to: Vector2) -> void:
		if marks != null:
			marks.drop_shadow(to))
	catapult.stone_landed.connect(func(to: Vector2) -> void:
		if marks != null:
			marks.drop_shadow(to)  # (it has fallen: the shadow goes with it, the clock's end being only the least it lasts)
		cue.emit(WarSound.STONE_LANDS, to))
	catapult.catapult_wrecked.connect(_on_catapult_wrecked)
	for p in _cat_crew.members():
		_guarded[p] = {"engine": catapult, "load": false}
	_cat_crew.order(WarSquad.Order.CREW, catapult)
	if marks != null:
		marks.add_figure(catapult, func() -> int: return WarSquad.SIDE_HALCYON)
	_banner(BANNER_CATAPULT_ROLLS)


## A fresh crew of `n` for `engine` from the footman squad nearest to it, handed into `into` (the engine's crew squad); they are no militia's to pick while it stands.
func _fresh_crew(engine: DummyEnemy, into: WarSquad, n: int) -> Array:
	var best: WarSquad = null
	var best_d := INF
	for sq in halcyon:
		if String(_role[sq]) != "line" or sq.alive() < 2:
			continue
		var d := sq.centre().distance_to(engine.ground_pos)
		if d < best_d:
			best_d = d
			best = sq
	var out: Array = []
	if best != null:
		out.append_array(best.hand_to(into, mini(n, best.alive() - 1), func(q: Person) -> bool: return q.held_by_god() or q.whisper_held()))
		var donor := block_of(best)
		if donor != null and not out.is_empty():
			donor.release(best)
	for p in out:
		_guarded[p] = {"engine": engine, "load": false}
		_nudge_from_rings(p)
	return out


## Spec 0: nobody of a tool crew stands within RING_APART of a living War Priest or Standard Bearer (their rings and Silent Doom's radius never fall together). A figure that comes
## out of camp or from a footman squad is moved the short way off any such figure, to the nearest walkable spot clear of all of them.
func _nudge_from_rings(p: Person) -> void:
	for _i in 8:
		var worst: Person = null
		var worst_d := RING_APART
		for o in priests + bearers:
			if o == null or not is_instance_valid(o) or o == p:
				continue
			var q := o as Person
			if q == null or not q.is_alive():
				continue
			var d := q.ground_pos.distance_to(p.ground_pos)
			if d <= worst_d:
				worst_d = d
				worst = q
		if worst == null:
			return
		var away := p.ground_pos - worst.ground_pos
		away = away.normalized() if away.length() > 0.01 else Vector2.LEFT
		var to := worst.ground_pos + away * (RING_APART + 0.15)
		if crowd != null and crowd._grid != null:
			var w := crowd._grid.nearest_walkable(to)
			if w != Vector2.INF:
				to = w
		p.ground_pos = to
		p.warps += 1
		p._sync_position()


## Which engine's crew `p` is on ("tower", "catapult", "" for neither or one whose engine is wrecked).
func _tool_crew_kind(p: Person) -> String:
	if p == null:
		return ""
	if _tower_crew != null and is_instance_valid(tower) and not tower.wrecked() and _tower_crew.members().has(p):
		return "tower"
	if _cat_crew != null and is_instance_valid(catapult) and not catapult.wrecked() and not catapult.turned and _cat_crew.members().has(p):
		return "catapult"
	return ""


## CW-W9b for the tools: a Mind Whisper that took on a crewman turns the whole crew. The tower's crew lay it down (it stands still until Halcyon pulls a fresh crew, once); the
## catapult's keep working it, for us, and it throws at Halcyon's densest block (CW2-20).
func _turn_tool_crew(kind: String) -> void:
	if kind == "tower":
		var old := _tower_crew
		tower.crew = []
		old.passive = false
		_role[old] = "turned"
		for p in old.members():
			_guarded.erase(p)
		_turn(old)
		morale.defection()
		_tower_crew = _squad(WarSquad.SIDE_HALCYON, WarUnits.H8, 0, "", tower.ground_pos, "tower_crew")
		_wave[_tower_crew] = -1
		_tower_crew.order(WarSquad.Order.CREW, tower)
		_banner(BANNER_TOWER_CREW_TURNED)
	else:
		var old := _cat_crew
		_role[old] = "turned"
		_turn(old)
		old.order(WarSquad.Order.CREW, catapult)  # they stay at the arm
		catapult.turned = true
		catapult.new_crew_provider = Callable()  # no crew of Halcyon's takes it back
		morale.defection()
		_banner(BANNER_CATAPULT_TURNED)


func _turn_riders() -> void:
	_turn(riders)
	morale.defection()
	_banner(BANNER_TURNED % String(TURN_NAMES.get(WarUnits.H10, "RIDERS")))


## Whether a figure of the tower's load counts for the unbar: standing, in his right mind, and on the wall walk (one lifted off it does not).
func _load_counts(p: Variant) -> bool:
	if p == null or not is_instance_valid(p) or not p.is_alive() or p.inside:
		return false
	if p.mind == Person.Mind.PANIC or p.mind == Person.Mind.FLEE or p.mind == Person.Mind.CONFUSED:
		return false
	return _on_wall(p.ground_pos)


func _on_wall(at: Vector2) -> bool:
	return at.x >= WALL_X and absf(at.y - WarTower.TOWER_DOCK.y) <= WALL_REACH


func _on_tower_docked() -> void:
	_siege_release(true)
	morale.tower_docked()
	_banner(BANNER_TOWER_DOCKED)
	cue.emit(WarSound.TOWER_DOCKS, tower.ground_pos)


func _on_tower_landed(_figures: Array) -> void:
	if _tower_load != null:
		_tower_load.stationed = true  # set down on the wall: no goal, no pace, no post (the squad only reaps and counts them)
	_banner(BANNER_TOWER_LANDED)


## The load's unbar: the gate loses UNBAR_BLOWS and the load climbs down into the town and leaves the field (not dead, not fled).
func _on_unbarred(blows: int) -> void:
	_banner(BANNER_UNBAR)
	cue.emit(WarSound.UNBAR, field.gate_front())
	for i in blows:
		_gate_blow(true)
	if _tower_load == null:
		return
	var going := _tower_load.members()
	_tower_load.release_figures(going)
	for p in going:
		tower.let_go(p)
		_guarded.erase(p)
		_fig.erase(p)
		if crowd != null:
			crowd._field.remove(p)
			crowd.soldiers.erase(p)
			crowd.citizens.erase(p)
		if p.is_inside_tree():
			p.queue_free()
		else:
			p.free()


func _on_tower_wrecked() -> void:
	morale.tower_wrecked()
	_banner(BANNER_TOWER_WRECKED)
	if tower.has_landed():
		_release_crew(_tower_crew)  # the load stays set down on the wall (CW2-T4-3); the crew that rolled it has no engine to work: it fights
		return
	for sq: WarSquad in [_tower_crew, _tower_load]:  # before it docked: its men come off it and fight as the line does
		_release_crew(sq)


## An engine's men whose engine is wrecked: no longer passive or guarded, they charge to our line as the footmen do (CW2-R fix: they stood idle and a cleared field never won).
func _release_crew(sq: WarSquad) -> void:
	if sq == null:
		return
	for p in sq.members():
		_guarded.erase(p)
	sq.passive = false
	sq.order(WarSquad.Order.CHARGE, _front_point(CONTACT_GAP, sq.centre()))


func _on_catapult_wrecked() -> void:
	morale.catapult_wrecked()
	_banner(BANNER_CATAPULT_WRECKED)
	_release_crew(_cat_crew)


## A figure of the load lifted off the wall (Skylift) is no longer set down: his pace is his own, and he walks back to a squad of the host.
func _free_load(p: Person) -> void:
	tower.let_go(p)
	_guarded.erase(p)
	var best: WarSquad = null
	var best_d := INF
	for sq in halcyon:
		var kind := String(_role[sq])
		if (kind == "line" or kind == "hold") and sq.alive_count() > 0:
			var d := sq.centre().distance_to(p.ground_pos)
			if d < best_d:
				best_d = d
				best = sq
	if best != null:
		_tower_load.hand_to(best, 1, func(q: Person) -> bool: return q != p)


func _tools_look() -> void:
	if is_instance_valid(tower) and tower.has_landed() and _tower_load != null and _tower_load.stationed:
		var lifted: Array[Person] = []
		for p in _tower_load.members():
			if not _on_wall(p.ground_pos):
				lifted.append(p)
		for p in lifted:
			_free_load(p)
	if dust != null and not _riders_entry.is_empty() and not _stage.has("riders") and elapsed >= WarRiders.RIDERS_AT - WarRiders.TELEGRAPH:
		dust.add(WarRiders.entry(field).from, true)  # the plume at the edge (the telegraph)


## The telegraph (CW-M-3): the horn, the banner and the plume TELEGRAPH seconds before; then the riders enter.
func _riders_stage() -> void:
	if elapsed >= WarRiders.RIDERS_AT - WarRiders.TELEGRAPH and not _told.has(3):
		_told[3] = true
		cue.emit(WarSound.RIDERS_HORN, WarRiders.entry(field).from)
		_banner(WarRiders.banner_words(field))
	if elapsed >= WarRiders.RIDERS_AT and not _stage.has("riders"):
		_stage["riders"] = true
		_ride_riders()


## Six riders enter from the edge opposite the knights' flank and ride the lane to our side, then charge our archers, then the Prophet, then our nearest block; one carries the pennant.
func _ride_riders() -> void:
	var e := WarRiders.entry(field)
	var lane: PackedVector2Array = e.lane
	var sq := _squad(WarSquad.SIDE_HALCYON, String(_riders_entry.unit), int(_riders_entry.count), "", e.from, "riders")
	_wave[sq] = -1
	riders = sq
	for p in sq.members():
		_max_hp[p] = p.health
	var first := sq.members()
	if not first.is_empty():
		captain = first[0]
		captain.design_wanted = "halcyon_rider_captain"  # the taller pennant (WarUnits H10's note)
	var pts: Array[Vector2] = []
	for i in range(1, lane.size()):
		pts.append(lane[i])
	_routes[sq] = {"pts": pts, "i": 0, "then": WarSquad.Order.CHARGE, "to": _rider_goal, "live": true, "gallop": true}  # the riders ride the lane at the charge's pace, not the column's march (CW2-T6q)
	sq.order(WarSquad.Order.CHARGE, pts[0])
	cue.emit(WarSound.RIDERS_HOOVES, e.from)  # a short one-shot at the charge, never a loop


## Where the riders go (CW3-23): our Prophet while he lives, then the rear rank of our line's nearer end, then our nearest block (the archers are on the wall, out of their reach).
func _rider_goal() -> Vector2:
	if _plan.hunt.has("riders"):  # the Hunter's riders: the Prophet, then the named by rank
		var q := _quarry()
		if q != null:
			return q.ground_pos
	if prophet != null and is_instance_valid(prophet) and prophet.is_alive():
		return prophet.ground_pos
	var from: Vector2 = riders.centre() if riders != null and riders.alive_count() > 0 else _anchors.line
	var end := _line_end_goal(from)
	if end != Vector2.INF:
		return end
	var best := Vector2(_anchors.line)
	var best_d := INF
	for sq in ours:
		if sq.alive_count() > 0 and not wall_archers.has(sq) and String(_role.get(sq, "")) != "builders":
			var d := sq.centre().distance_to(from)
			if d < best_d:
				best_d = d
				best = sq.centre()
	return best


## A figure of the rear rank of our line (the spears and the veterans; the archers are on the wall) nearest to `from`: the end of the line nearer to it. INF with none standing.
func _line_end_goal(from: Vector2) -> Vector2:
	if _rear_at < 0.0 or elapsed - _rear_at >= REAR_LOOK or elapsed < _rear_at:  # (CW3 fix wave: the rear rank is looked for twice a second, not on every frame of every rider's goal)
		_rear_at = elapsed
		_rear_cache.clear()
		var back := -INF
		for sq in ours:
			if wall_archers.has(sq) or (String(_role[sq]) != "line" and String(_role[sq]) != "gate"):
				continue
			for p in sq.members():
				back = maxf(back, (_anchors.line - p.ground_pos).dot(_anchors.facing))
		for sq in ours:
			if wall_archers.has(sq) or (String(_role[sq]) != "line" and String(_role[sq]) != "gate"):
				continue
			for p in sq.members():
				if (_anchors.line - p.ground_pos).dot(_anchors.facing) >= back - 0.5:
					_rear_cache.append(p.ground_pos)  # (the rear rank only)
	var best := Vector2.INF
	var best_d := INF
	for at in _rear_cache:
		var d := at.distance_to(from)
		if d < best_d:
			best_d = d
			best = at
	return best


## CW3-21: the wall's stone: the side of the gate (north, south) with the most living archers within CATAPULT_REACH of the catapult (the north on a tie), aimed at the archer of that side nearest
## the side's middle. INF with no archer on the walk in reach.
func _wall_stone_target() -> Vector2:
	var sides: Array[Array] = [[], []]
	for sq in wall_archers:
		for p in sq.members():
			if p.is_alive() and p.ground_pos.distance_to(catapult.ground_pos) <= WarCatapult.CATAPULT_REACH:
				sides[0 if p.ground_pos.y < 0.0 else 1].append(p)
	var pick: Array = sides[0] if sides[0].size() >= sides[1].size() else sides[1]
	if pick.is_empty():
		return Vector2.INF
	var mid := Vector2.ZERO
	for p: Person in pick:
		mid += p.ground_pos
	mid /= float(pick.size())
	var best := Vector2.INF
	var best_d := INF
	for p: Person in pick:
		var d := p.ground_pos.distance_to(mid)
		if d < best_d - 0.0001:
			best_d = d
			best = p.ground_pos
	return best


## The ground the catapult's next stone should land on: the middle of the block with the most living figures within CATAPULT_REACH of it (ours; Halcyon's own once its crew has turned),
## placed on the figure of that block nearest its middle so the stone falls on someone. INF for none in reach.
func _stone_target(for_halcyon: bool) -> Vector2:
	if not for_halcyon and is_instance_valid(catapult) and catapult.wall_turn():
		var wall := _wall_stone_target()
		if wall != Vector2.INF:
			if not _wall_told:
				_wall_told = true
				_banner(BANNER_CATAPULT_WALL)
			return wall
	var best := Vector2.INF
	var best_n := 0
	var seen := {}
	for sq in (halcyon if for_halcyon else ours):
		if sq.alive_count() == 0 or seen.has(sq):
			continue
		if not for_halcyon and wall_archers.has(sq):
			continue  # (CW3 fix wave: the wall's turn aims at the walk, every other stone goes to the ground)
		var kind := String(_role[sq])
		if for_halcyon and (kind == "tower_crew" or kind == "tower_load" or kind == "cat_crew" or kind == "crew" or kind == "priest" or kind == "bearer"):
			continue
		var group: Array[WarSquad] = [sq]
		var block := block_of(sq)
		if block != null:
			group = block.members()
		var n := 0
		var sum := Vector2.ZERO
		for g in group:
			seen[g] = true
			n += g.alive_count()
			sum += g.centre() * float(g.alive_count())
		if n == 0:
			continue
		var mid := sum / float(n)
		if mid.distance_to(catapult.ground_pos) > WarCatapult.CATAPULT_REACH or n <= best_n:
			continue
		var on := mid
		var on_d := INF
		for g in group:
			for p in g.members():
				var d := p.ground_pos.distance_to(mid)
				if d < on_d:
					on_d = d
					on = p.ground_pos
		best_n = n
		best = on
	return best


## A stone lands: every figure of the side it falls on within `r` takes `hurt` (a crusader's blow: it kills, the god's spares do not apply, CW-W8); one on the barricade takes a strike.
func _stone_hurts(at: Vector2, r: float, hurt: float) -> void:
	if WarWallWalk.on_walk(at):  # CW3-21: a stone on the wall walk hurts every figure up there within the radius, the landed load as well as the archers
		for sides in [halcyon, ours]:
			for sq in sides:
				for p in sq.members():
					if not p.inside and not p.parked and WarWallWalk.on_walk(p.ground_pos) and p.ground_pos.distance_to(at) <= r:
						_weapon_blow = true
						p.hurt(hurt, null)
						_weapon_blow = false
		return
	var turned_arm := is_instance_valid(catapult) and catapult.turned
	var struck: Array = [halcyon] if turned_arm else [ours, host_reserve]
	for list: Array in struck:
		for sq: WarSquad in list:
			if sq.resting_count() > 0:  # (A6 fix 1: a stone falls on a man at rest as on a rank: he takes it lying and rests on; one it fells wakes first, for the blow below to fell him as a fighter)
				for p in sq.members():
					if sq.resting(p) and p.ground_pos.distance_to(at) <= r:
						var cover := float(_perks.crest_cover) if not turned_arm and _perks.has("crest_cover") and field.hill().has_point(p.ground_pos) else 1.0
						sq.hurt_at_rest(sq.rest_row(p), hurt * cover)
			for p in sq.members():
				if not p.inside and not p.parked and p.ground_pos.distance_to(at) <= r:  # (CW4 A4 fix 1: a man still beyond the map's edge, parked at it, is not on the field)
					_weapon_blow = true
					p.hurt(hurt * (float(_perks.crest_cover) if not turned_arm and _perks.has("crest_cover") and field.hill().has_point(p.ground_pos) else 1.0), null)
					_weapon_blow = false
			if sq.ranks != null and sq.ranks.count_alive() > 0:  # (CW4 A2: the stone falls among the ranks too: each within r takes it, the crest's cover as a fighter's)
				for i in sq.ranks_in_radius(at, r):
					var cover := float(_perks.crest_cover) if not turned_arm and _perks.has("crest_cover") and field.hill().has_point(sq.ranks.pos[i]) else 1.0
					hurt_rank(sq, i, hurt * cover, &"frenzy")
	if not turned_arm and works != null and works.barricade_within(at, r):
		works.strike_barricade()


## The ending plays a little longer than the usual slow motion: the banner needs its raise (real seconds).
func ending_seconds() -> float:
	return 5.5


## The music's heat for the situation (Mission takes the greater of it and the city's own): the tiers of the battle.
func music_heat() -> float:
	if phase != Phase.BATTLE:
		return HEAT_AFTER_CHAMPION if phase == Phase.WON else 0.0
	if _champ_down:
		return HEAT_AFTER_CHAMPION
	if _stage.has("champion"):
		return HEAT_WAVE_3  # under CHASE_UNTIL: the chase stems play (music_mood) while he rides
	if _stage.has("second"):
		return HEAT_WAVE_2
	if elapsed > 0.0:
		return HEAT_WAVE_1
	return HEAT_OPENING


## The middle of our living figures (the Prophet's squad included), Vector2.INF with none: where the militia cheer and raise their banner.
func ours_centre() -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for sq in ours:
		for p in sq.members():
			sum += p.ground_pos
			n += 1
	return sum / float(n) if n > 0 else Vector2.INF


## === CW4 seams: each lane fills its own section below; until then every hook is a no-op ===
func _lanes_begin() -> void:  # the last line of _begin, after the banners
	_host_begin()
	_hazards_begin()
	_works_begin()
	_engines_begin()


func _lanes_step(delta: float) -> void:  # each battle step, right after the squads' step and before the win/loss checks
	_host_step(delta)
	_hazards_step(delta)
	_works_step(delta)
	_engines_step(delta)


func _lanes_report(out: Dictionary) -> void:  # the end of report()
	_host_report(out)
	_hazards_report(out)
	_works_report(out)


# === CW4 lane A: the Great Host ===
## Crusade War 4 (A4): wave 1 forms in the camp with at most CAMP_RANKS rows of ranks behind each squad; the rest of its ranks come on from beyond the map's west edge as a column of ranks for each block, the first at
## RESERVE_AT and one every RESERVE_EVERY after (each later if the road is taken), and fall in behind their block. Waves 2 and 3 wait beyond the edge too and march in along the road in column, each setting out
## so long before its CW3 hour (_plan_roads) that it stands at its CW3 place when CW3's set out from there. A column waits COLUMN_GAP behind the body ahead of it on the road, never more than ROAD_PATIENCE in
## all (fix 1: it was ROAD_PATIENCE at a time, and a column held again and again never fell in).
const CAMP_RANKS := 3
const RESERVE_AT := 20.0
const RESERVE_EVERY := 10.0
const COLUMN_GAP := 3.0
const ROAD_PATIENCE := 30.0
## A body of the later waves is at its CW3 place this long before its hour (to stand formed there when it sets out, as CW3's stood in the camp).
const FORM_TIME := 4.0
## Where a column of ranks waits in the camp's gateway while a block of the camp sets out across its road; the point it crosses the camp by.
const CAMP_GATE_X := -35.5
const GATEWAY_AT := Vector2(-36.0, 0.0)
## How many files a column of ranks has for each squad of the block it falls in behind.
const COLUMN_FILES := 3
## A column falls in when its lead is this near its block's rear and the block stands.
const JOIN_REACH := 1.5
## Crusade War 4 A4 fix 1: no column waits for ever. JOIN_PATIENCE after its road is done a column falls in on the move, whatever its block does and wherever it is: its men walk from where they
## stand to their places behind the block (take_in: the ranks' own step, no pop), and while they walk the block wheels no faster than its farthest man may (WarSquad.rank_reach). Measured on the
## commanders' battles (dev, levels 1 and 5, before fix 1): a column that fell in behind a block that stood did so 7 to 22 s after its road was done; the ones that went on longer (38 s, and one
## never) followed a block that pressed on. A column beyond the edge gives the road to a wave due at the entry (_wave_due) no more than COLUMN_YIELD after its time, then comes on as any body does
## (the entry clear, or ROAD_PATIENCE). Measured before fix 1: the longest yield was 60.3 s, the Siege-master's fourth column at level 5 behind three waves, so the bound changes no battle measured.
const JOIN_PATIENCE := 20.0
const COLUMN_YIELD := 60.0
## Our ranks before the wall (at the gate): the last row stands this far before the wall's face, the rows no nearer than RANK_GAP_MIN.
const WALL_CLEAR := 0.4
const RANK_GAP_MIN := 0.33
## The rows of our ranks in the gate's yard stand YARD_GAP apart if files can be added for it: a plain squad's ranks widen to the gate's towers (YARD_HALF either side of the gate). Packed
## closer, every foe at the gate front stood within reach of a crowd of them, and their wakes broke the fighters' budget.
const YARD_GAP := 0.9
const YARD_HALF := 4.0
## Our archers' reserve: so many files, and at most so many archers go up the stairs at one look.
const RESERVE_FILES := 6
const REFILL_PER_LOOK := 2

## Our archers the wall has no slot for: a rank-only squad (no fighters) standing at WarWallWalk.RESERVE behind the gate. It is not in `ours`; `living` and the counts add it.
var host_reserve: Array[WarSquad] = []
## Wakes and sleeps the ranks (Crusade War 4 A3): the pool of Persons, the blocks the field's queries reach. Null before the battle begins.
var war_host: WarHost = null
## Wave 1's squads with ranks still to come: squad -> how many come in its block's column.
var _camp_rest := {}
## The movers (blocks, solo columns) still beyond the map's edge; how long each has stood at the entry for the road ahead; where each stood in CW3's camp.
var _offstage: Array = []
var _entry_wait := {}
var _cw3_at := {}
## The columns of ranks on the road and the mover each falls in behind; those that turned back; how long each has stood for the road ahead in all; when each first stood at its road's end.
var _columns: Array[WarSquad] = []
var _column_for := {}
var _homeward := {}
var _road_hold := {}
var _road_done := {}
## How many of Halcyon's went home (a column with no block left to join), fell (or left the field running: their squads find them gone and tell them with the fallen), and went over to us (how many of ours
## fell is `_fallen_ours`).
var _gone_home := 0
var _theirs_fallen := 0
var _theirs_turned := 0
## The priests and bearers whose host is still beyond the edge (they stand at their places till it has come past).
var _await := {}
## Our archers' planned places on the wall walk (the ones the reserve keeps full).
var _wall_plan: Array[Vector2] = []
var _roads_planned := false
var _road_t := 0.0
var _refill_t := 0.0
## The Siege-master's engine escort chosen while its body was still coming on: mover -> engine.
var _escort_later := {}


func _host_begin() -> void:
	var n := muster.archers_reserve()
	if n > 0:
		var stats := WarUnits.stats(WarUnits.F2)
		var spec := {"tint": WarPalette.god_colour(), "members": [{"unit": WarUnits.F2, "design": WarUnits.design(WarUnits.F2), "n": 0, "role": "", "stats": stats}]}
		var sq := WarSquad.make(self, WarSquad.SIDE_OURS, spec, WarWallWalk.RESERVE, halcyon.size() + ours.size(), null, _seeds)
		_role[sq] = "reserve"
		sq.rank_layout = _reserve_layout
		_host_ranks(sq, WarUnits.F2, WarSquad.SIDE_OURS, n)
		host_reserve.append(sq)
	var held := {}
	for v: Vector2 in _wall_slot.values():
		held[v] = true
	_wall_plan.clear()
	for slot in WarWallWalk.slots():
		if held.has(slot):
			_wall_plan.append(slot)
	for sq in ours:
		if sq.ranks != null and ["line", "gate", "charge"].has(String(_role[sq])):
			sq.rank_layout = _our_layout
			sq.ranks_resync()
	_stage_later_waves()
	_make_columns()
	_bar_cache = _build_bar()  # (the bar of _begin was made before the reserve and the columns were)
	var ranked: Array[WarSquad] = []
	for list: Array[WarSquad] in [halcyon, ours, host_reserve]:
		for sq in list:
			if sq.ranks != null:
				ranked.append(sq)
	if crowd == null or crowd._field == null:
		return
	war_host = WarHost.new().setup(self, SEED)  # (with nobody in ranks yet, too: a body that comes later may have them)
	for sq in ranked:
		war_host.add(sq)


func _host_step(delta: float) -> void:
	var t := BenchProf.begin()
	if not _roads_planned:
		_roads_planned = true
		_plan_roads()
	_enter_step(delta)
	_arrive_step()
	_road_t += delta
	if _road_t >= LOOK:
		_road_t = 0.0
		_road_look()
	_refill_t += delta
	if _refill_t >= LOOK:
		_refill_t = 0.0
		_wall_refill()
	for sq in halcyon:
		if sq.rank_layer != null:
			sq.rank_layer.tick(delta)
	for sq in ours:
		if sq.rank_layer != null:
			sq.rank_layer.tick(delta)
	for sq in host_reserve:
		if sq.rank_layer != null:
			sq.rank_layer.tick(delta)
	for sq in host_reserve:
		if not sq.roster().is_empty():  # (archers of the reserve a foe or a power has woken: they fight as a squad of ours, and fall as ours do)
			sq.step(delta)
			for f in sq.take_fallen():
				_rank_deaths += 1
				morale.militia_died()
				_fallen_ours += 1
	BenchProf.add(&"war_ranks", t)
	if war_host != null:
		war_host.step(delta)
	if BenchProf.on:
		var fighters := 0
		var behind := 0
		var lying := 0
		for sq in halcyon:
			fighters += sq.front_count()
			behind += sq.ranks.count_alive() if sq.ranks != null else 0
			lying += sq.resting_count()
		for sq in ours:
			fighters += sq.front_count()
			behind += sq.ranks.count_alive() if sq.ranks != null else 0
			lying += sq.resting_count()
		BenchProf.count(&"resting", lying)
		for sq in host_reserve:
			behind += sq.ranks.count_alive()
		BenchProf.count(&"fighters", fighters)
		BenchProf.count(&"ranks", behind)


func _host_report(_out: Dictionary) -> void:
	pass


# --- wave 1 in the camp --------------------------------------------------------------------------------------------------------------

## How many of a wave-1 squad's ranks stand behind it in the camp: CAMP_RANKS rows of its files.
static func _camp_ranks(e: Dictionary) -> int:
	var r := int(e.get("ranks", 0))
	if String(e.role) != "line" or r <= 0:
		return r
	return mini(r, CAMP_RANKS * WarFormation.depth_files(String(e.unit), WarFormation.Shape.LINE, int(e.count), r))


## The things of the camp a block keeps clear of (its tents, standards, racks and fires, the ram's place), as boxes.
func _camp_things() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for r: Rect2 in field.tents():
		out.append(r.grow(0.3))
	for g: Vector2 in WarFieldArt.STANDARDS + WarFieldArt.RACKS + WarFieldArt.fires(field):
		out.append(Rect2(g - Vector2(0.75, 0.75), Vector2(1.5, 1.5)))
	out.append(Rect2(field.road()[0] - Vector2(2.0, 1.5), Vector2(4.0, 3.0)))
	return out


## Wave 1's places in the camp (entry index -> lead), each block (and lone squad) as near CW3's place as the camp allows: its whole depth on open ground, clear of the camp's things, of the blocks placed
## before it and of the gateway the later waves come through (|y| < GATEWAY). `block_at` holds CW3's places of the grouped ones; it gets the new ones.
func _camp_places(entries: Array, groups: Array[PackedInt32Array], ats: Dictionary, block_at: Dictionary) -> void:
	var grid: WalkGrid = crowd._grid if crowd != null else null
	var things := _camp_things()
	var taken: Array[Rect2] = []
	var bodies: Array[PackedInt32Array] = []
	var grouped := {}
	for g in groups:
		if String(entries[g[0]].role) == "line":
			bodies.append(g)
			for i in g:
				grouped[i] = true
	for i in entries.size():
		if String(entries[i].role) == "line" and not grouped.has(i) and ats.has(i):
			bodies.append(PackedInt32Array([i]))
	for g in bodies:
		var units := PackedStringArray()
		var ns := PackedInt32Array()
		var want := Vector2.ZERO
		var depth := 0.0
		var width := 0.0
		var block := g.size() > 1
		for i in g:
			var unit := String(entries[i].unit)
			units.append(unit)
			ns.append(int(entries[i].count))
			want += ats[i]
			depth = maxf(depth, WarFormation.extent_ranked(unit, WarFormation.Shape.LINE, int(entries[i].count), _camp_ranks(entries[i]), block).y)
			width += WarFormation.extent(unit, WarFormation.Shape.LINE, int(entries[i].count), block).x
		width += WarFormation.BLOCK_GAP_X * float(g.size() - 1)
		want /= float(g.size())
		var best := want
		var found := false
		for ring in 13:
			for dx: float in [0.0, -0.5, 0.5, -1.0, 1.0, -1.5]:
				for dy: float in ([0.0] if ring == 0 else [0.5 * ring, -0.5 * ring]):
					var at := want + Vector2(dx, dy)
					var box := Rect2(at.x - depth - 0.35, at.y - width * 0.5 - 0.35, depth + 0.7, width + 0.7)
					if _camp_box_free(box, grid, things, taken):
						best = at
						found = true
						break
				if found:
					break
			if found:
				break
		taken.append(Rect2(best.x - depth - 0.35, best.y - width * 0.5 - 0.35, depth + 0.7, width + 0.7).grow(0.3))
		if not block:
			block_at[g[0]] = best
			continue
		var pts := WarBattalion.points(units, ns, WarBattalion.ABREAST, best, Vector2.RIGHT)
		for k in g.size():
			block_at[g[k]] = pts[k]


func _camp_box_free(box: Rect2, grid: WalkGrid, things: Array[Rect2], taken: Array[Rect2]) -> bool:
	if box.position.y < WarField.GATEWAY and box.end.y > -WarField.GATEWAY:
		return false  # (the later waves come through the camp there)
	for r in things:
		if r.intersects(box):
			return false
	for r in taken:
		if r.intersects(box):
			return false
	if grid == null:
		return true
	var y := box.position.y
	while y <= box.end.y + 0.001:
		var x := box.position.x
		while x <= box.end.x + 0.001:
			if not grid.walkable(Vector2(x, y)):
				return false
			x += 0.45
		y += 0.45
	return true


# --- the later waves beyond the edge -----------------------------------------------------------------------------------------------

## The movers of waves 2 and 3 (the pikes, the crossbows, the flagellants, the knights) wait beyond the map's west edge in column, their figures parked; each squad alone is a column of its own
## (WarBattalion.make_solo) so its ranks follow the road. Their priests and bearers stand at their places till they come.
func _stage_later_waves() -> void:
	var edge := Vector2(WarField.EDGE_X, field.road()[0].y)
	for sq in halcyon.duplicate():
		var kind := String(_role[sq])
		if not ["hold", "shoot", "vanguard", "flank"].has(kind):
			continue
		var mover: Variant = _mover(sq)
		if mover is WarBattalion and (mover as WarBattalion).members()[0] != sq:
			continue
		if _offstage.has(mover):
			continue
		var b: WarBattalion = mover if mover is WarBattalion else null
		if b == null:
			b = WarBattalion.make_solo(sq)
			battalions.append(b)
			if _routes.has(sq):
				_routes[b] = _routes[sq]
				_routes.erase(sq)
		_cw3_at[b] = b.lead()
		b.order(WarSquad.Order.HOLD, edge)
		b.column_at(edge, Vector2.RIGHT)
		for m in b.members():
			m.stay_off()
		_offstage.append(b)
	for sq in halcyon:
		var host: Variant = _hosts.get(sq)
		if host is WarSquad and (host as WarSquad).offstage:
			_await[sq] = true
			sq.order(WarSquad.Order.HOLD, sq.lead())


## Each wave-1 block (or lone squad) with ranks still to come gets its column of ranks, waiting beyond the edge at the road's end.
func _make_columns() -> void:
	var k := 0
	var done := {}
	for sq in halcyon.duplicate():
		if not _camp_rest.has(sq):
			continue
		var mover: Variant = _mover(sq)
		if done.has(mover):
			continue
		done[mover] = true
		var n := 0
		var squads: Array[WarSquad] = []
		if mover is WarBattalion:
			squads.append_array((mover as WarBattalion).members())
		else:
			squads.append(sq)
		for m in squads:
			n += int(_camp_rest.get(m, 0))
		if n <= 0:
			continue
		var col := _squad(WarSquad.SIDE_HALCYON, sq.unit(), 0, "", field.entry_point(), "column")
		_wave[col] = 0
		col.rank_pace = float(WarUnits.stats(sq.unit()).pace) * WAVE_PACE * 1.25  # (its block's own pace: the first wave's)
		var files := COLUMN_FILES * squads.size()
		col.rank_layout = func(_s: WarSquad, count: int) -> Dictionary: return _column_layout(files, count)
		_host_ranks(col, sq.unit(), WarSquad.SIDE_HALCYON, n)
		var b := WarBattalion.make_solo(col)
		battalions.append(b)
		b.order(WarSquad.Order.HOLD, field.entry_point())
		b.column_at(field.entry_point(), Vector2.RIGHT)
		col.stay_off()
		_columns.append(col)
		_column_for[col] = mover
		_offstage.append(b)
		_go_at[b] = RESERVE_AT + RESERVE_EVERY * float(k)
		_routes[b] = {"pts": _column_road(mover), "i": 0, "then": WarSquad.Order.MARCH, "to": _rear_goal(col), "live": false, "due": _go_at[b]}  # ("due": its time, kept once _go_at has let it go: COLUMN_YIELD counts from it)
		k += 1


## The road a column of ranks walks to its block `mover`: the camp's gateway, then the block's own road (to its rear, _rear_goal, after it). Made again when a deploy moves the host's stop
## (_stand_at): a column must never keep the gate's road at the ford or the hill (A4 fix 1).
func _column_road(mover: Variant) -> Array[Vector2]:
	var pts: Array[Vector2] = [GATEWAY_AT]
	var r: Dictionary = (_routes[mover] as Dictionary) if _routes.has(mover) else {}
	for p: Vector2 in (r.get("pts", []) as Array):
		pts.append(p)
	return pts


## A column of ranks `files` wide, rows one block gap apart, left to right across (so its files fall in behind the squads abreast in order).
static func _column_layout(files: int, n: int) -> Dictionary:
	var offs: Array[Vector2] = []
	var f := maxi(mini(files, n), 1)
	var full := (n / f) * f
	for j in n:
		var across := float(f - 1) if j < full else float(n - full - 1)  # (a short last row stands in the middle of the road, not to one side)
		offs.append(Vector2((float(j % f) - across * 0.5) * WarFormation.BLOCK_GAP_X, float(j / f) * WarFormation.BLOCK_GAP_Y))
	return {"files": f, "offs": offs}


## The roads of the later waves, once the host stands where the deploy put it. Each mover keeps CW3's hour and road (_start_wave, as if it stood in the camp: KNIGHTS_AT for the knights); before
## that it walks in from the edge through the camp's gateway to the place it stood at in CW3, to be there FORM_TIME before its hour. Two that would meet at the entry: the earlier one sets out sooner,
## so the later one keeps its time (the road takes one body at a time, COLUMN_GAP apart); of two with one hour the shorter goes first (it stands the shorter wait). At its place each stands as CW3's
## did (_arrive_step) till its hour.
func _plan_roads() -> void:
	_start_wave(1, _second_at)
	var edge := Vector2(WarField.EDGE_X, field.road()[0].y)
	var plan: Array = []  # [CW3's hour, its length, its turn, mover, its way in]
	var k := 0
	for mover: Variant in _offstage:
		var b := mover as WarBattalion
		var sq := b.members()[0]
		if _columns.has(sq):
			continue
		k += 1
		var start: Vector2 = _cw3_at[b]
		var into: Array[Vector2] = [GATEWAY_AT, start]
		var hour := KNIGHTS_AT
		if String(_role[sq]) == "flank":
			_routes[b] = {"pts": into.duplicate(), "i": 0, "then": WarSquad.Order.HOLD, "to": start, "live": false}
		elif _routes.has(b) and _go_at.has(b):
			hour = float(_go_at[b])
		else:
			continue
		var r: Dictionary = _routes[b]
		r["in"] = into
		r["hour"] = hour
		r["start"] = start
		r.pts = _route_pts(r) if r.has("ts") else into.duplicate()
		plan.append([hour, _length_of(b), k, b, _way_time(b, [edge, GATEWAY_AT, start])])
	plan.sort_custom(func(x: Array, y: Array) -> bool:  # (the last to set out first)
		if float(x[0]) != float(y[0]):
			return float(x[0]) > float(y[0])
		if float(x[1]) != float(y[1]):
			return float(x[1]) > float(y[1])
		return int(x[2]) > int(y[2]))
	var next_in := INF
	for row: Array in plan:
		var b: WarBattalion = row[3]
		var at := minf(float(row[0]) - float(row[4]) - FORM_TIME, next_in - (float(row[1]) + COLUMN_GAP) / _march_of(b))
		_go_at[b] = at
		next_in = at


## Each frame: a mover of the later waves that has reached its CW3 place stands there as CW3's stood in the camp (a lone squad is a plain squad again, a block holds) and sets out on CW3's road at
## CW3's hour (_follow_routes); the knights stand till the knights' stage sends them (_ride_knights).
func _arrive_step() -> void:
	for b: WarBattalion in _cw3_at.keys():
		if not _routes.has(b):
			continue
		var r: Dictionary = _routes[b]
		if not r.has("in") or not bool(r.get("live", false)) or int(r.i) < (r["in"] as Array).size() or b.members().is_empty():
			continue
		var sq := b.members()[0]
		var start: Vector2 = r.start
		r.erase("in")
		if String(_role[sq]) == "flank":
			_routes.erase(b)
			_let_go(b)
			sq.order(WarSquad.Order.HOLD, start)
			continue
		r.pts = _route_pts(r)
		r.i = 0
		r.live = false
		_go_at[b] = maxf(float(r.hour), elapsed)
		if b.solo:
			_let_go(b)
			sq.order(WarSquad.Order.HOLD, start)
		else:
			b.order(WarSquad.Order.HOLD, start)


## Whether `mover` (a squad's block, or the squad) has come in and stands at, or has left, its CW3 place.
func _arrived(sq: WarSquad) -> bool:
	var mover: Variant = _mover(sq)
	return not sq.offstage and not (_routes.has(mover) and (_routes[mover] as Dictionary).has("in"))


func _march_of(mover: Variant) -> float:
	var s := 99.0
	if mover is WarBattalion:
		for m in (mover as WarBattalion).members():
			s = minf(s, m.slowest_pace())
	else:
		s = (mover as WarSquad).slowest_pace()
	return WarPace.march_speed(s if s < 99.0 else 1.0, 1.0)


func _way_time(mover: Variant, path: Array) -> float:
	var length := 0.0
	for i in path.size() - 1:
		length += (path[i] as Vector2).distance_to(path[i + 1])
	return length / _march_of(mover)


## Each frame: a mover whose time has come and that is still beyond the edge comes on once the road at the entry is clear (another body's tail more than COLUMN_GAP on), or after ROAD_PATIENCE.
func _enter_step(delta: float) -> void:
	if _offstage.is_empty():
		return
	for mover: Variant in _offstage.duplicate():
		var b := mover as WarBattalion
		if not _routes.has(b) or not bool(_routes[b].get("live", false)):
			continue
		if not b.members().is_empty() and _columns.has(b.members()[0]) and elapsed - float(_routes[b].get("due", elapsed)) < COLUMN_YIELD and _wave_due(b):
			b.wait = true  # (a column of ranks gives the road to a wave that must come on before the column would be clear of the entry, COLUMN_YIELD after its time at most: the waves keep their hours)
			continue
		var wait := float(_entry_wait.get(b, 0.0))
		if wait < ROAD_PATIENCE and not _entry_clear(b):
			_entry_wait[b] = wait + delta
			b.wait = true
			continue
		_entry_wait.erase(b)
		b.wait = false
		_offstage.erase(b)
		for m in b.members():
			m.come_on()


## How long `b` holds the entry from where it waits: till its tail is COLUMN_GAP past the map's edge, at its march.
func _entry_time(b: WarBattalion) -> float:
	return maxf(WarField.EDGE_X + COLUMN_GAP + _length_of(b) - b.lead().x, 0.0) / _march_of(b)


## Whether a body of the later waves comes on now, or must within the time the column `col_b` would hold the entry (one whose time is long past and that has not come is not waited for).
func _wave_due(col_b: WarBattalion) -> bool:
	var need := _entry_time(col_b)
	for other: Variant in _offstage:
		var o := other as WarBattalion
		if o == col_b or o.members().is_empty() or _columns.has(o.members()[0]) or not _routes.has(o):
			continue
		if bool(_routes[o].get("live", false)):
			return true
		if _go_at.has(o) and float(_go_at[o]) - elapsed < need and float(_go_at[o]) > elapsed - ROAD_PATIENCE:
			return true
	return false


## Whether the road at `b`'s entry is clear: no other body on it there, its tail more than COLUMN_GAP from where `b`'s lead stands.
func _entry_clear(b: WarBattalion) -> bool:
	var at := b.lead()
	for other: WarBattalion in battalions:
		if other == b or _offstage.has(other) or other.members().is_empty() or other.alive_count() == 0:
			continue
		if not _routes.has(other) or not bool(_routes[other].get("live", false)):
			continue
		if _tail_x(other) < at.x + COLUMN_GAP and absf(other.lead().y - at.y) < 6.0 and other.lead().x < CAMP_GATE_X + 8.0:
			return false
	return true


## How long a mover stands along its road (its lead to its last rank).
func _length_of(mover: Variant) -> float:
	if mover is WarBattalion:
		var b := mover as WarBattalion
		var mem := b.members()
		if mem.is_empty():
			return 0.0
		var last := mem[mem.size() - 1]
		return b.offset_of(last).y + last.depth_now() if b.arrangement() == WarBattalion.COLUMN else last.depth_now()
	return (mover as WarSquad).depth_now()


## The x of a mover's tail (it walks the road east: its lead less its length, roughly).
func _tail_x(mover: Variant) -> float:
	return mover.lead().x - _length_of(mover)


# --- the columns of ranks ----------------------------------------------------------------------------------------------------------

## The point behind `col`'s block where it falls in: a rank's gap behind the block's last rank (followed as the block moves).
func _rear_goal(col: WarSquad) -> Callable:
	return func() -> Vector2:
		var to: Variant = _column_for.get(col)
		if to == null or not is_instance_valid(to) or to.alive_count() == 0:
			return col.lead()
		return _rear_of(to)


func _rear_of(mover: Variant) -> Vector2:
	if mover is WarBattalion:
		var b := mover as WarBattalion
		var back := 0.0
		for m in b.members():
			back = maxf(back, b.offset_of(m).y + m.depth_now())
		return b.lead() - b.facing * (back + 1.0)
	var sq := mover as WarSquad
	return sq.lead() - sq.facing * (sq.depth_now() + 1.0)


## Each look: the columns of ranks hold behind the body ahead of them, fall in behind their block once it stands, find another when it is gone, and go home when there is none; the priests and bearers
## of a body that has come past walk with it again; the Siege-master's escort that was still coming on takes its engine; a solo column of the later waves that has formed up is a plain squad again.
func _road_look() -> void:
	for col in _columns.duplicate():
		_column_look(col)
	for sq: WarSquad in _await.keys():
		var host: Variant = _hosts.get(sq)
		if not (host is WarSquad) or not is_instance_valid(host) or (host as WarSquad).alive_count() == 0 or not halcyon.has(sq) or sq.alive_count() == 0:  # (the priest himself has fallen: nobody is left to send, and he may be freed)
			_await.erase(sq)
			continue
		var h := host as WarSquad
		if _arrived(h) and not h.coming():
			_await.erase(sq)
			_walk_with_host(sq)
	for mover: Variant in _escort_later.keys():
		if not is_instance_valid(mover) or mover.alive_count() == 0:
			_escort_later.erase(mover)
		elif not _figures_coming(mover):
			var engine: Variant = _escort_later[mover]
			_escort_later.erase(mover)
			if is_instance_valid(engine):
				_escort_mover(mover, engine)
	for b: WarBattalion in battalions.duplicate():
		if not b.solo or b.members().is_empty() or _columns.has(b.members()[0]) or _offstage.has(b):
			continue
		var sq := b.members()[0]
		var r: Dictionary = _routes.get(b, {})
		var kind := String(_role.get(sq, ""))
		var done := r.is_empty() or int(r.get("i", 0)) >= (r.pts as Array).size()
		if kind == "flank" and (done or elapsed >= KNIGHTS_AT - 0.5):
			_let_go(b)
		elif kind == "vanguard" and not sq.coming() and (done or sq.formed() or sq.lead().x > WarField.STREAM_X + WarField.STREAM_W + 3.0):
			_let_go(b)


## The solo column `b` is a plain squad from here: its road, its press and its order go with it.
func _let_go(b: WarBattalion) -> void:
	var sq := b.members()[0]
	b.release(sq)
	b.take_left()
	if _routes.has(b):
		_routes[sq] = _routes[b]
		_routes.erase(b)
	if _go_at.has(b):
		_go_at[sq] = _go_at[b]
		_go_at.erase(b)
	if _press_to.has(b):
		_press_to[sq] = _press_to[b]
		_press_to.erase(b)
	if _wraps.has(b):
		_wraps[sq] = _wraps[b]
		_wraps.erase(b)
	if _held.has(b):
		_held[sq] = true
		_held.erase(b)
	battalions.erase(b)


func _still_coming(mover: Variant) -> bool:
	if mover is WarBattalion:
		for m in (mover as WarBattalion).members():
			if m.offstage or m.coming():
				return true
		return false
	return (mover as WarSquad).offstage or (mover as WarSquad).coming()


func _figures_coming(mover: Variant) -> bool:
	if mover is WarBattalion:
		for m in (mover as WarBattalion).members():
			if m.figures_coming():
				return true
		return false
	return (mover as WarSquad).figures_coming()


func _column_look(col: WarSquad) -> void:
	var b := _solo_of(col)
	if b == null or col.alive_count() == 0:
		_drop_column(col)
		return
	if _homeward.has(col):
		if col.out_count() == 0 and col.ranks.veiled() == col.ranks.count_alive() and col.lead().x < WarField.ENTRY_X:
			_gone_home += col.alive_count()
			_drop_column(col)
		return
	var to: Variant = _column_for.get(col)
	if to == null or not is_instance_valid(to) or to.alive_count() == 0 or (to is WarBattalion and (to as WarBattalion).members().is_empty()) or (to is WarSquad and not halcyon.has(to)):
		to = _another_block(col)
		if to == null:
			if _offstage.has(b):
				_gone_home += col.alive_count()
				_drop_column(col)
			else:
				_go_home(col, b)
			return
		_column_for[col] = to
	if _offstage.has(b) or col.ranks.detached():
		return
	var r: Dictionary = _routes.get(b, {})
	var stood := float(_road_hold.get(col, 0.0))
	b.wait = stood < ROAD_PATIENCE and _column_holds(col, b)
	_road_hold[col] = stood + (LOOK if b.wait else 0.0)  # (in all: held again and again, a column never came up)
	if r.is_empty() or int(r.get("i", 0)) < (r.pts as Array).size():
		return
	if not _road_done.has(col):
		_road_done[col] = elapsed
	if col.lead().distance_to(_rear_of(to)) <= JOIN_REACH and (_stands(to) or _escorting(to)):
		_join(col, to)
	elif elapsed - float(_road_done[col]) >= JOIN_PATIENCE:
		_join(col, to)  # (it falls in on the move: its men walk to their places behind the block from where they stand)


## Whether `mover` walks beside an engine (the Siege-master's escort): at the engine's pace, so its column falls in behind it on the move (waiting for it to stand, the column crawled at
## the ram's pace and held the road behind it for half a minute).
func _escorting(mover: Variant) -> bool:
	if mover is WarBattalion:
		for m in (mover as WarBattalion).members():
			if _escorts.has(m):
				return true
		return false
	return _escorts.has(mover)


## Whether `col` must stand where it is: a body marching the road ahead of it within COLUMN_GAP of its lead (not its own block, nor one that stands), or (in the camp's gateway) a block of the
## camp about to set out before it could pass.
func _column_holds(col: WarSquad, b: WarBattalion) -> bool:
	var at := col.lead()
	var v := maxf(WarPace.march_speed(col.slowest_pace(), 1.0), 0.1)
	for other: WarBattalion in battalions:
		if other == b or other.members().is_empty() or _offstage.has(other) or other.alive_count() == 0 or other == _column_for.get(col):
			continue
		var r: Dictionary = _routes.get(other, {})
		if r.is_empty():
			continue
		if not bool(r.get("live", false)):
			if at.x < CAMP_GATE_X and at.x > CAMP_GATE_X - 1.0 and _go_at.has(other):
				var clear := (other.lead().x + COLUMN_GAP + _length_of(b) - at.x) / v
				if float(_go_at[other]) - elapsed < clear:
					return true
			continue
		if other.lead().x <= at.x or other.current_order() != WarSquad.Order.MARCH:
			continue
		var length := _length_of(other)
		var pts := PackedVector2Array([other.lead(), other.lead() - other.facing * length])
		if other.arrangement() == WarBattalion.COLUMN:
			pts = other.trail_points(PackedFloat32Array([0.0, length * 0.25, length * 0.5, length * 0.75, length]))
		for p in pts:
			if p.distance_to(at) < COLUMN_GAP and p.x >= at.x - 0.5:
				return true
	return false


## Whether `mover` stands (formed and not on the march): a column falls in behind a block that stands, not one that walks.
func _stands(mover: Variant) -> bool:
	if mover is WarBattalion:
		var b := mover as WarBattalion
		if b.arrangement() == WarBattalion.COLUMN:
			return false
		for m in b.members():
			if m.lead_speed_now() > 0.1:
				return false
		return true
	return (mover as WarSquad).lead_speed_now() <= 0.1 and (mover as WarSquad).shape() != WarFormation.Shape.COLUMN


## The nearest living block of footmen (else a footman squad with ranks of its own) for a column whose block is gone; null when none is left.
func _another_block(col: WarSquad) -> Variant:
	var best: Variant = null
	var best_d := INF
	for b in battalions:
		if b.solo or b.members().is_empty() or b.alive_count() == 0 or String(_role.get(b.members()[0], "")) != "line" or b.members()[0].side != WarSquad.SIDE_HALCYON:
			continue
		var d := b.lead().distance_to(col.lead())
		if d < best_d:
			best_d = d
			best = b
	if best != null:
		return best
	for sq in halcyon:
		if String(_role[sq]) != "line" or sq.in_battalion() or sq.ranks == null or sq.alive_count() == 0 or sq.broken():
			continue
		var d := sq.lead().distance_to(col.lead())
		if d < best_d:
			best_d = d
			best = sq
	return best


## `col` falls in behind `to`: its files to the squads abreast in order (three files each), every man walking to the free place nearest him. The column is no more; nobody was made or lost.
func _join(col: WarSquad, to: Variant) -> void:
	_rank_deaths += _book_fallen(col, true)
	var squads: Array[WarSquad] = []
	if to is WarBattalion:
		var blk := to as WarBattalion
		squads.append_array(blk.members())
		squads.sort_custom(func(x: WarSquad, y: WarSquad) -> bool: return blk.offset_of(x).x < blk.offset_of(y).x)
	else:
		squads.append(to)
	var take := []
	for m in squads:
		take.append(PackedInt32Array())
	var files := maxi(col.ranks.files, 1)
	for i in col.ranks.size():
		if not (col.ranks.is_living(i) or col.ranks.state[i] == WarRanks.State.OUT):
			continue
		var k := mini(col.ranks.file_of(i) * squads.size() / files, squads.size() - 1)
		var list: PackedInt32Array = take[k]
		list.append(i)
		take[k] = list
	for k in squads.size():
		if squads[k].ranks != null:
			squads[k].take_in(col, take[k])
	var fled := int(_fled.get(col, 0))
	if fled > 0 and not squads.is_empty():
		_fled[squads[0]] = int(_fled.get(squads[0], 0)) + fled
		_fled.erase(col)
	_drop_column(col)


## `col` turns about and leaves by the west edge, the way it came (a wide turn, so it does not walk through itself).
func _go_home(col: WarSquad, b: WarBattalion) -> void:
	_homeward[col] = true
	b.wait = false
	var at := col.lead()
	var aside := Vector2(0.0, 3.5 if at.y <= 0.0 else -3.5)
	var road_y := field.road()[0].y
	var pts: Array[Vector2] = [at + col.facing * 1.5 + aside, Vector2(maxf(at.x - 1.0, CAMP_GATE_X), at.y + aside.y), Vector2(CAMP_GATE_X - 2.0, road_y + aside.y * 0.3), Vector2(WarField.ENTRY_X - 30.0, road_y)]
	_routes[b] = {"pts": pts, "i": 0, "then": WarSquad.Order.MARCH, "to": pts[pts.size() - 1], "live": true}
	b.order(WarSquad.Order.MARCH, pts[0])


func _solo_of(sq: WarSquad) -> WarBattalion:
	for b in battalions:
		if b.solo and b.members().has(sq):
			return b
	return null


## `col` leaves the battle's books (it fell in, went home, or is gone): its block, its road, its layer, the host's queries.
func _drop_column(col: WarSquad) -> void:
	_rank_deaths += _book_fallen(col, true)
	if col.alive_count() == 0:
		_count_fled(col, false)  # (those of its dead who ran are no longer fled)
	var b := _solo_of(col)
	if b != null:
		b.dissolve()
		battalions.erase(b)
		_routes.erase(b)
		_go_at.erase(b)
		_offstage.erase(b)
		_entry_wait.erase(b)
		_press_to.erase(b)
	for p in col.roster():
		if is_instance_valid(p) and p.is_alive() and war_host != null:
			war_host.sleep(col, p)
	if war_host != null:
		war_host.remove(col)
	if is_instance_valid(col.rank_layer):
		if col.rank_layer.is_inside_tree():
			col.rank_layer.queue_free()
		else:
			col.rank_layer.free()
	col.rank_layer = null
	if marks != null:
		marks.remove(col)
	halcyon.erase(col)
	_columns.erase(col)
	_column_for.erase(col)
	_homeward.erase(col)
	_road_hold.erase(col)
	_road_done.erase(col)
	_routes.erase(col)
	_fled.erase(col)
	_wave.erase(col)


## The Siege-master's escort when its body is still coming on: it takes the engine once its last figure is on the map (true: put off). Its last rows of ranks may stand beyond the edge
## a while yet (a deep block at its place near the camp's west side): they follow it.
func _escort_when_on(mover: Variant, engine: DummyEnemy) -> bool:
	if not _figures_coming(mover):
		return false
	_escort_later[mover] = engine
	return true


## A priest or bearer whose host has come past walks with it again, as at the start (_wire_orders).
func _walk_with_host(sq: WarSquad) -> void:
	var host: WarSquad = _hosts[sq]
	if String(_role[sq]) == "priest":
		sq.order(WarSquad.Order.GUARD, _escort(host, 1.5 + float(field.formation().depth), (float(priests.find(sq.priest) % 3) - 1.0) * PRIEST_ASIDE))
	else:
		sq.order(WarSquad.Order.GUARD, _escort(host, 7.0 + float(field.formation().depth)))


## The columns of ranks still on the road (or still beyond the edge), and how many of Halcyon's went home.
func columns_left() -> int:
	return _columns.size()


func gone_home() -> int:
	return _gone_home


## Halcyon's lost: the fallen (figures and ranks, those not yet told too, and those that left the field running, whom their squads tell as fallen) and those that went over to us. With the living, the
## group still to come and those gone home they are the muster.
func fallen_theirs() -> int:
	var n := _theirs_fallen + _theirs_turned
	for sq in halcyon:
		n += sq.untold()
	return n


## Ours lost: the fallen of ours (a turned squad's are not ours), those not yet told too.
func fallen_ours() -> int:
	var n := _fallen_ours
	for list: Array[WarSquad] in [ours, host_reserve]:
		for sq in list:
			if not _turned.has(sq):
				n += sq.untold()
	return n


# --- our side: the ranks before the wall, the wall's reserve ----------------------------------------------------------------------

## Our ranked squads at the gate keep their ranks on the open ground between the line and the wall (the gate's yard): the spears' rows first, the veterans' behind them, all at one row gap, no
## nearer than RANK_GAP_MIN, the last on the last open ground before the wall. The spears keep their own files (CW3's frontage) and their own rows while they fit; files are added (the veterans'
## first) only when they do not. The brawlers' halves stand their ranks beside their posts, outward along the wall. Elsewhere (the ford, the hill) every squad has the formation's own, as deep as the
## field behind it goes (_deep_layout).
func _our_layout(sq: WarSquad, n: int) -> Dictionary:
	if String(_anchors.at) != "gate" or n <= 0 or sq.facing.x > -0.5:
		return _deep_layout(sq, n)
	if String(_role[sq]) == "charge":
		return _beside_layout(sq, n)
	var yard := _gate_yard()
	if not yard.has(sq):
		return {}
	var row: Dictionary = yard[sq]
	if bool(row.own):
		return {}
	var files := int(row.files)
	var gx := WarFormation.BLOCK_GAP_X if sq.in_battalion() else float(WarFormation.style(sq.unit()).gap_x)
	var order := WarFormation._centre_out(files)
	var out: Array[Vector2] = []
	for j in n:
		out.append(Vector2((float(order[j % files]) - float(files - 1) * 0.5) * gx, float(row.first) + float(j / files) * float(row.gap)))
	return {"files": files, "offs": out}


## The gate's yard for our ranked squads at the line (see _our_layout): squad -> {"files", "gap", "first" (its first row, back from its lead), "own" (the formation's own layout fits as it is)}.
func _gate_yard() -> Dictionary:
	var spears: Array[WarSquad] = []
	var vets: Array[WarSquad] = []
	for q in ours:
		if q.ranks == null or q.ranks.size() == 0 or q.facing.x > -0.5 or _turned.has(q):
			continue
		match String(_role[q]):
			"line":
				spears.append(q)
			"gate":
				vets.append(q)
	if spears.is_empty() and vets.is_empty():
		return {}
	var files := {}
	var nominal := 9.0
	var x0 := -INF  # (the fighters' back row: the yard begins behind it)
	for q: WarSquad in spears + vets:
		var st := WarFormation.style(q.unit())
		var gy := WarFormation.BLOCK_GAP_Y if q.in_battalion() else float(st.gap_y)
		var dims := WarFormation._depth_dims(q.unit(), q.shape(), q.started(), q.ranks.size())
		files[q] = int(dims.x)
		nominal = minf(nominal, gy)
		x0 = maxf(x0, q.lead().x + float(dims.y - 1) * gy)
	var x1 := _yard_end(x0, spears + vets)
	var gap := nominal
	var rows_s := 0
	var rows_v := 0
	for _try in 40:
		rows_s = 0
		rows_v = 0
		for q in spears:
			rows_s = maxi(rows_s, ceili(float(q.ranks.size()) / float(files[q])))
		for q in vets:
			rows_v = maxi(rows_v, ceili(float(q.ranks.size()) / float(files[q])))
		gap = minf(nominal, (x1 - x0) / float(maxi(rows_s + rows_v, 1)))
		if gap >= minf(YARD_GAP, nominal):
			break
		var wider: Array[WarSquad] = []
		if not vets.is_empty() and int(files[vets[0]]) < 16:
			wider = vets
		else:
			for q in spears:
				if not q.in_battalion() and float(int(files[q])) * WarFormation.style(q.unit()).gap_x <= 2.0 * YARD_HALF:  # (a block's members stand side by side: their ranks keep their own width)
					wider.append(q)
		if wider.is_empty():
			if gap >= RANK_GAP_MIN:
				break
			wider = vets if not vets.is_empty() else spears
		for q in wider:
			files[q] = int(files[q]) + 1
	var out := {}
	var roomy := vets.is_empty() and gap >= nominal
	for q in spears:
		out[q] = {"files": files[q], "gap": gap, "first": x0 + gap - q.lead().x, "own": roomy}
	for q in vets:
		out[q] = {"files": files[q], "gap": gap, "first": x0 + gap * float(rows_s + 1) - q.lead().x, "own": false}
	return out


## The last open ground before the wall behind our line from `x0` (the walk grid's own: a town's wall is thicker in places), a little short of it.
func _yard_end(x0: float, squads: Array) -> float:
	var grid: WalkGrid = crowd._grid if crowd != null else null
	var end := WarField.WALL.position.x - WALL_CLEAR
	if grid == null:
		return end
	for q: WarSquad in squads:
		for dy: float in [-1.0, 0.0, 1.0]:
			var x := x0
			while x + 0.1 <= end and grid.walkable(Vector2(x + 0.1, q.lead().y + dy)):
				x += 0.1
			end = minf(end, x)
	return end - 0.05


## A half of the brawlers at the gate: its ranks three deep beside its post, outward along the wall (away from the gate), clear of its own figures.
func _beside_layout(sq: WarSquad, n: int) -> Dictionary:
	var out_sign := -1.0 if sq.lead().y >= 0.0 else 1.0  # (x across is -y for a squad facing west: outward is +y in the south, -y in the north)
	var front := WarFormation.extent(sq.unit(), sq.shape(), maxi(sq.started(), 1), sq.in_battalion())
	var deep := 3
	var start := front.x * 0.5 + 0.8
	var out: Array[Vector2] = []
	for j in n:
		out.append(Vector2(out_sign * (start + float(j / deep) * 0.55), -0.6 + float(j % deep) * 0.6))
	return {"files": deep, "offs": out}


## Our archers' reserve behind the gate: a block RESERVE_FILES across (along the wall), its rows going back into the town.
func _reserve_layout(_sq: WarSquad, n: int) -> Dictionary:
	var out: Array[Vector2] = []
	for j in n:
		out.append(Vector2((float(j % RESERVE_FILES) - float(RESERVE_FILES - 1) * 0.5) * 0.55, float(j / RESERVE_FILES) * 0.6))
	return {"files": RESERVE_FILES, "offs": out}


## A fallen archer's place on the wall is taken from the reserve: one of it comes up the stairs nearest the place and walks the walk to it (at most REFILL_PER_LOOK at one look). A place the docked
## tower's load stands on is left to it.
func _wall_refill() -> void:
	if host_reserve.is_empty() or wall_archers.is_empty() or war_host == null:
		return
	var res := host_reserve[0]
	if res.ranks.count_alive() == 0:
		return
	var held := {}
	for sq in wall_archers:
		for p in sq.members():
			if _wall_slot.has(p.get_instance_id()):
				held[_wall_slot[p.get_instance_id()]] = true
	var docked := is_instance_valid(tower) and tower.is_docked()
	var sent := 0
	for slot in _wall_plan:
		if sent >= REFILL_PER_LOOK or res.ranks.count_alive() == 0:
			return
		if held.has(slot) or (docked and WarWallWalk._in_the_way(slot, WarTower.TOWER_DOCK)):
			continue
		var sq: WarSquad = null
		for w in wall_archers:
			if (w.lead().y < 0.0) == (slot.y < 0.0):
				sq = w
		if sq == null:
			continue
		var stairs := WarWallWalk.stairs_for(slot)
		res._sync_ranks()
		var i := res.ranks.nearest(stairs, 1.0e6)
		if i < 0:
			return
		var r := res.ranks.take(i)
		var p := war_host.figure_for(sq, stairs)
		_dress_figure(sq, p, sq.unit(), WarSquad.SIDE_OURS)
		p.health = float(r.hp)
		_max_hp[p] = p.health
		sq.adopt(p, -1, float(r.phase))
		_perch(p, stairs)
		_wall_slot[p.get_instance_id()] = slot
		_gliding[p.get_instance_id()] = slot
		sq.set_reach_bonus(float(_perks.get("wall_reach", 0.0)))
		if res.rank_layer != null:
			res.rank_layer.mark_dirty()
		held[slot] = true
		sent += 1


## Rank `i` of `sq` wakes into a fighter (`why` is a WarSquad.Wake): the host's work (WarHost.wake). Null when there is no such living rank.
func wake_rank(sq: WarSquad, i: int, why: int) -> Person:
	return war_host.wake(sq, i, why) if war_host != null else null


func dress_woken(sq: WarSquad, p: Person) -> void:
	_dress_figure(sq, p, sq.unit(), sq.side)
	if _wave.has(sq) and int(_wave[sq]) >= 0:
		p.pace *= (WAVE_PACE * 1.25 if int(_wave[sq]) == 0 else WAVE_PACE)  # (as the squad's own figures: the wave closes the field in about a minute)
		p.refresh_pace()
	if _turned.has(sq):
		mark_ours(p)


func forget_woken(_sq: WarSquad, p: Person) -> void:
	for book: Dictionary in [_fig, _bolt_men, _mounted, _max_hp, _marked]:
		book.erase(p)
	sanctum.unprotect(p)
	if marks != null:
		marks.remove(p)


## The other side's nearest living rank within `reach` of `at`, {sq, i}, or {} (a shooter with no fighter in reach shoots a rank; the rank's own squad answers the cheap read). Crusade War 4 A6 fix 1:
## a man of a front at rest is such a row too, {sq, i, "rest": true} (i his rest row; spec 5.2: a shot that lands in a block hits whoever is there): the front row of a block at rest is shot before
## the ranks behind it, as its men awake were.
func rank_target(side: int, at: Vector2, reach: float) -> Dictionary:
	var best_sq: WarSquad = null
	var best_i := -1
	var best_d := INF
	var best_rest := false
	var lists: Array = [ours, host_reserve] if side == WarSquad.SIDE_HALCYON else [halcyon]
	for list: Array in lists:
		for sq: WarSquad in list:
			if sq.ranks != null and sq.ranks.count_alive() > 0:
				var i := sq.rank_nearest(at, reach)
				if i >= 0:
					var d := sq.ranks.pos[i].distance_squared_to(at)
					if d < best_d:
						best_d = d
						best_sq = sq
						best_i = i
						best_rest = false
			if sq.resting_count() > 0:
				var j := sq.rest_nearest(at, reach)
				if j >= 0:
					var d := sq.rest.pos[j].distance_squared_to(at)
					if d < best_d:
						best_d = d
						best_sq = sq
						best_i = j
						best_rest = true
	if best_sq == null:
		return {}
	return {"sq": best_sq, "i": best_i, "rest": best_rest}


## A blow of `amount` on rank `i` of `sq` (a shot, a stone). True when it died: a value-only remain is left where it fell, the squad's file closes up and the war counts the death.
func hurt_rank(sq: WarSquad, i: int, amount: float, kind: StringName) -> bool:
	if sq == null or sq.ranks == null or not sq.ranks.is_living(i):
		return false
	var f := sq.ranks.file_of(i)
	var at := sq.rank_world(i)
	var facing := WarRankLayer.facing_index(sq.facing)
	if not sq.ranks.hurt(i, amount):
		return false
	if crowd != null and crowd.remains != null:
		crowd.remains.add_value(at, WarUnits.design(sq.unit()), facing, true, kind)
	sq.ranks.settle_file(f)
	if sq.rank_layer != null:
		sq.rank_layer.mark_dirty()
	_on_rank_killed(sq, i, kind)
	return true


## A rank fell. Morale and the town's losses count it as a fighter's death: Halcyon's by the cast that killed it (a blow of the war is never capped), ours by the militia's share and a fallen believer on a won crusade
## (a turned squad's figures do not count). A god's power that fells Halcyon's rank near our host gives the host heart, as for a fighter.
func _on_rank_killed(sq: WarSquad, i: int, kind: StringName) -> void:
	if sq.side == WarSquad.SIDE_HALCYON:
		_theirs_fallen += 1
	if phase != Phase.BATTLE:
		return
	_rank_deaths += 1
	if sq.side == WarSquad.SIDE_HALCYON:
		var cast := _cast_no if kind != &"frenzy" else 0
		morale.crusader_died(cast)
		if kind != &"frenzy":
			var at := sq.ranks.pos[i]
			for q in ours:
				for f in q.members():
					if f.ground_pos.distance_to(at) <= GOD_NEAR:
						morale.god_kill_near_host(cast)
						return
	elif not _turned.has(sq):
		morale.militia_died()
		_fallen_ours += 1


## Crusade War 4 (A6): the kinds of squad whose front rests at its slots when no foe is near (WarSquad.rests): the foot of both lines, Halcyon's shooters and flagellants, our veterans and flank guard.
const REST_KINDS := ["line", "hold", "shoot", "vanguard", "gate", "charge"]


## A squad that stands by itself keeps its ranks within this of its lead (the hill, the largest body's goal, is 36 from the field's far edge; a wheel swings the last row the whole of its depth), and
## within EDGE_KEEP of the field's north and south edges.
const DEEPEST := 16.0
const EDGE_KEEP := 0.5


## The ranks of a squad whose formation would stand deeper than DEEPEST, or past the field's edge behind it: more files, fewer rows, at the formation's own gaps ({}: its own layout fits). The last squad of a
## block takes the columns of ranks of all three in behind it: two hundred men in its own four files were a tail of fifty units, and as it wheeled for the hill the tail swung off the field. In a block
## with others beside it a squad keeps to its own files, and so does one in column, in a wedge or on a bridge.
func _deep_layout(sq: WarSquad, n: int) -> Dictionary:
	if n <= 0 or sq.shape() != WarFormation.Shape.LINE or sq.max_files > 0:
		return {}
	var block := block_of(sq)
	if block != null and block.members().size() > 1:
		return {}
	var own := WarFormation.depth_slots(sq.unit(), sq.shape(), sq.started(), n, sq.in_battalion())
	var room := minf(DEEPEST, _field_behind(sq.lead(), sq.facing))
	if own[n - 1].y <= room:
		return {}
	var st := WarFormation.style(sq.unit())
	var gx := WarFormation.BLOCK_GAP_X if sq.in_battalion() else float(st.gap_x)
	var gy := WarFormation.BLOCK_GAP_Y if sq.in_battalion() else float(st.gap_y)
	var rows := maxi(floori((room - own[0].y) / gy + 0.001) + 1, 1)
	var files := ceili(float(n) / float(rows))
	var order := WarFormation._centre_out(files)
	var out: Array[Vector2] = []
	for j in n:
		out.append(Vector2((float(order[j % files]) - float(files - 1) * 0.5) * gx, own[0].y + float(j / files) * gy))
	return {"files": files, "offs": out}


## How far the field goes behind a body at `at` that faces `facing`, to its north or south edge less EDGE_KEEP (the west is the way in, the east the wall).
static func _field_behind(at: Vector2, facing: Vector2) -> float:
	if facing.y < -0.01:
		return (WarField.MAP.end.y - EDGE_KEEP - at.y) / -facing.y
	if facing.y > 0.01:
		return (at.y - WarField.MAP.position.y - EDGE_KEEP) / facing.y
	return INF


## `sq` gets `n` ranks of `unit` behind its fighters: their store and the layer that draws them (a child of the figures' y-sorted parent).
func _host_ranks(sq: WarSquad, unit: String, side: int, n: int) -> void:
	var hp0 := float(WarUnits.stats(unit).health) * (PLATE if side == WarSquad.SIDE_HALCYON else 1.0)
	var r := WarRanks.new()
	r.setup(unit, side, WarUnits.design(unit), sq.started(), n, 1, hp0)
	var tint := Color("e8d9a0") if side == WarSquad.SIDE_HALCYON else WarPalette.god_colour()
	var layer := WarRankLayer.new()
	layer.name = "WarRanks"
	layer.setup(sq, r, WarUnits.design(unit), tint)
	var parent: Node = crowd._parent
	if parent == null:
		parent = crowd
	parent.add_child(layer)
	if side == WarSquad.SIDE_HALCYON and not sq.rank_layout.is_valid():
		sq.rank_layout = _deep_layout
	sq.attach_ranks(r, layer)
	sq.rests = REST_KINDS.has(String(_role.get(sq, ""))) and not sq.mounted() and unit != WarUnits.H9  # (A6: the foot of the line rest at their slots; crews, riders, knights, the Champion's, the reserve never)
	if war_host != null:
		war_host.add(sq)  # (a squad that comes with ranks once the battle runs)


func _host_teardown() -> void:
	for sq in halcyon:  # (a body still beyond the edge: its figures are parked, the crowd's clear() does not free them)
		for p in sq.members():
			if is_instance_valid(p) and p.parked:
				if p.is_inside_tree():
					p.queue_free()
				else:
					p.free()
	if war_host != null:
		war_host.teardown()
		war_host = null
	for list: Array[WarSquad] in [halcyon, ours, host_reserve]:
		for sq in list:
			if is_instance_valid(sq.rank_layer):
				if sq.rank_layer.is_inside_tree():
					sq.rank_layer.queue_free()
				else:
					sq.rank_layer.free()
			sq.rank_layer = null
	host_reserve.clear()
	_camp_rest.clear()
	_offstage.clear()
	_entry_wait.clear()
	_cw3_at.clear()
	_columns.clear()
	_column_for.clear()
	_homeward.clear()
	_road_hold.clear()
	_road_done.clear()
	_await.clear()
	_wall_plan.clear()
	_escort_later.clear()
	_gone_home = 0
	_theirs_fallen = 0
	_theirs_turned = 0
	_roads_planned = false
	_road_t = 0.0
	_refill_t = 0.0


# === CW4 lane B: hazards ===
## The War Field's lasting hazards (pits, cracks, fire) as the walk grid knows them; null with no walk grid (a test world without a crowd).
var hazards: WarHazards = null


## Told once per hazard and side (B2).
const BANNER_HOST_HALTS := "THE HOST HALTS AT THE EDGE"
const BANNER_HOST_ROUND := "THE HOST GOES ROUND"
const BANNER_HOST_WAITS := "THEY WAIT FOR THE FIRE TO DIE"
## The bridge (B3): the call, the standing, the breaking, the crew lost.
const BANNER_BRIDGE_CALLED := "THE HOST FETCHES TIMBER TO BRIDGE THE EDGE"
const BANNER_BRIDGE_STANDS := "THE BRIDGE STANDS"
const BANNER_BRIDGE_BROKEN := "THE BRIDGE IS BROKEN"
const BANNER_BRIDGE_LOST := "THE BRIDGERS ARE LOST: A NEW CREW COMES"
const TAG_BRIDGE_CREW := "BRIDGE CREW"
## A detour may be this many times the straight way (WarHazards.DETOUR_MAX) and is told in at most this many points.
const DETOUR_POINTS := 6
## The least a block's half width counts for on a detour.
const DETOUR_HALF_WIDTH := 1.5
## A way round a fire leads somewhere: the road on from its end is looked at for this far (_fire_shuts).
const FIRE_ONWARD := 12.0
## Every time a block halted at a pit or a crack with no way round, each {id, kind, enter, ...}: what the bridge (B3) answers.
var bridge_calls: Array = []
var _hz_told := {}  # "side:id:text" -> true
var _fire_words := {}  # side -> what it was last told of the fire that burns now (_fire_banner)
var _hz_detours := {}  # mover -> {"id": the hazard it goes round, "end": the route index of the detour's last point}
var _hz_hold := {}  # engine instance id -> whether a hazard holds it now
var _hz_in := 0.0
## Hazard id -> the WarBridge asked for it (the latest); mover -> the hazard id it halted at and waits for a bridge over; side -> the timber pile drawn for it.
var _bridges := {}
## False: an ask for a bridge is recorded in bridge_calls and nothing is built (the halt tests watch the halt alone).
var bridge_enabled := true
var _bridge_waiters := {}
var _piles := {}
## Movers (and engine crews) kept to a narrow column for a bridge: mover -> true. They go back to their own shape once past.
var _narrowed := {}
## A work or a dropped banner this near a hole's drawn edge has lost its ground (over_hole).
const HOLE_LEAN := 0.25
var _fell_seen := []  # [the works, the hazards' stamp, their moves] the works were last looked over for
## Files across on a bridge's deck (the deck is BRIDGE_W wide; a figure's body 0.35, the files 0.45-0.8 apart).
const DECK_FILES := 2


func _hazards_begin() -> void:
	if crowd != null and crowd._grid != null:
		hazards = WarHazards.new().setup(self, crowd._grid)
		crowd.hole_check = hazards.deeper
		_hazards_wire()


func _hazards_step(delta: float) -> void:
	if hazards == null:
		return
	hazards.step(delta)
	_works_fall()
	_bridges_step(delta)
	_engines_fall()
	_hz_in -= delta
	if _hz_in > 0.0:
		return
	_hz_in = WarHazards.LOOK
	_hazards_wire()
	_hazards_detours_end()
	if not _fire_words.is_empty() and not hazards.burns():
		_fire_words.clear()  # (the next fire is told anew)
	if hazards.count() == 0:
		for k: Variant in _hz_hold.keys():
			_hz_hold[k] = false  # (nothing on the field: every engine rolls, and nothing is looked at)
		return
	_hazards_engines()


## Whether the ground at `at` has fallen away under what stood or lay there (a pit, a crack; a bridge over it is no ground).
func over_hole(at: Vector2) -> bool:
	return hazards != null and hazards.hole_at(at, HOLE_LEAN)


## Works over a hole that opened, moved or grew (or laid over one) go down with their ground.
func _works_fall() -> void:
	if works == null or hazards.count() == 0:
		return
	var seen := [works.get_instance_id(), hazards.stamp, hazards.moved]
	if seen == _fell_seen:
		return
	_fell_seen = seen
	if works.fall(over_hole) and _site != null:
		_site.ground_fell()


## An engine over an open hole goes down with its ground, by its own wreck: the bridge broke under it, or a pit or a crack opened there (that takes one of its blows as any power does, and left it
## hanging over the hole).
func _engines_fall() -> void:
	if hazards.count() == 0:
		return
	for eng: Variant in [ram, tower, catapult]:
		if eng == null or not is_instance_valid(eng):
			continue
		var hole := hazards.hole_under(eng.ground_pos)
		if hole != Vector2.INF:
			eng.sink(hole)


## Every squad of both sides asks the hazards before it marches on; every engine has its hold (squads and engines come after the begin: waves, tools, reserves).
func _hazards_wire() -> void:
	var live := hazards != null and hazards.count() > 0
	for sq in halcyon + ours:
		if not sq.hazard_check.is_valid():
			sq.hazard_check = _hazard_ask.bind(sq.get_instance_id())
		sq.hazards_live = live
		if sq.ranks != null:
			sq.ranks.hazards = hazards
	for eng: Variant in [ram, tower, catapult]:
		if eng != null and is_instance_valid(eng) and not eng.hazard_hold.is_valid():
			var id: int = eng.get_instance_id()
			eng.hazard_hold = func() -> bool: return bool(_hz_hold.get(id, false))


## WarSquad.hazard_check: the first pit, crack or fire on the way a -> b, leaving out the hazard the squad's block is going round now.
func _hazard_ask(a: Vector2, b: Vector2, sq_id: int) -> Dictionary:
	if hazards == null or hazards.count() == 0:
		return {}
	var skip := -1
	if not _hz_detours.is_empty() and a.distance_to(b) > 0.01:  # (a point test, the figures' lock, never skips)
		var sq := instance_from_id(sq_id) as WarSquad
		if sq != null and _hz_detours.has(_mover(sq)):
			skip = int((_hz_detours[_mover(sq)] as Dictionary).id)
	return hazards.blocks(a, b, 0.0, true, skip)


## A block (or a plain squad) has halted HALT_GAP short of a hazard's edge. A way round that is at most DETOUR_MAX times the straight way becomes the route's next leg (the
## block in column); else for fire it waits until it ends; else it asks for a bridge and holds. Each is told once per hazard and side. A way round a fire is one only when the block
## can walk it to the end and on (_fire_shuts): the dragon's breath is many small fires, and round the first of them it only came to stand before the second.
func on_lip(sq: WarSquad, hit: Dictionary) -> void:
	if hazards == null:
		return
	var mover: Variant = _mover(sq)
	var fire: bool = hit.kind == &"fire"
	if not fire:
		_hazard_banner(sq.side, int(hit.id), BANNER_HOST_HALTS)
	var goal: Variant = mover.target() if mover is WarBattalion else mover.target
	if goal is Vector2 and not fire and _bridges.has(int(hit.id)) and is_instance_valid(_bridges[int(hit.id)]) and (_bridges[int(hit.id)] as WarBridge).stage() == WarBridge.Stage.STANDING:
		_cross_bridge(sq, mover, _bridges[int(hit.id)], goal)  # (a bridge stands over it: the block crosses it in column)
		return
	if goal is Vector2:
		var lead: Vector2 = mover.lead()
		var path := hazards.detour(lead, goal)
		var straight := lead.distance_to(goal)
		if not path.is_empty() and _path_length(path) <= WarHazards.DETOUR_MAX * maxf(straight, 1.0) and not (fire and _path_burns(path)):
			var kept := _detour_points(lead, goal, path, _block_half_width(sq, mover, lead, goal))
			if not (fire and _fire_shuts(mover, lead, kept)):
				_set_route(sq, mover, int(hit.id), kept, goal)
				if fire:
					_fire_banner(sq.side, int(hit.id), BANNER_HOST_ROUND)
				else:
					_hazard_banner(sq.side, int(hit.id), BANNER_HOST_ROUND)
				return
	if fire:
		_fire_banner(sq.side, int(hit.id), BANNER_HOST_WAITS)
		return
	if not bool(hit.get("inside", false)):
		var ask := hit.duplicate()  # (a block that stands in the hazard asks for no bridge over it)
		ask["mover"] = mover
		ask["side"] = sq.side
		ask["goal"] = goal if goal is Vector2 else Vector2.INF
		_call_bridge(ask)


## A block (the `hit` carries its `mover`, `side` and `goal`) halted at a pit or a crack with no way round: it asks for a bridge over it. The ask is recorded; the first for a hazard
## makes the bridge (BRIDGE_CREW come from the block at the lip, fetch timber and build it in view); later asks wait for the same bridge; a wrecked one is asked again.
func _call_bridge(hit: Dictionary) -> void:
	bridge_calls.append(hit)
	if not bridge_enabled or hazards == null or crowd == null or crowd._field == null:
		return
	var id := int(hit.id)
	var mover: Variant = hit.get("mover")
	if mover != null:
		_bridge_waiters[mover] = id
		_narrow(mover, DECK_FILES)  # (it waits in the narrow column it will cross in: the figures tidy up on their own time)
	var cur: Variant = _bridges.get(id)
	if cur != null and is_instance_valid(cur) and (cur as WarBridge).live():
		return
	_new_bridge(id, hit, cur != null)


## The bridge over hazard `id` for the ask `hit` (the span along the road where it crosses the hazard, else along the block's way); `again`: a wrecked one is asked for anew, so
## its crew comes after BRIDGE_RETRY.
func _new_bridge(id: int, hit: Dictionary, again: bool) -> void:
	var span := _bridge_span(id, hit)
	if span.is_empty():
		return
	var side := int(hit.get("side", WarSquad.SIDE_HALCYON))
	var br := WarBridge.new().setup(self, id, span.lip, span.far, side)
	br.goal = hit.get("goal", Vector2.INF)
	br.cast_serial = func() -> int: return _cast_no
	br.first_wait = WarBridge.BRIDGE_RETRY if again else 0.0
	br.place(crowd._field, crowd._parent)
	_bridges[id] = br
	if not _piles.has(side) or not is_instance_valid(_piles[side]):
		_piles[side] = WarBridge.TimberPile.new().place(WarBridge.timber_for(side), crowd._parent)
	_banner(BANNER_BRIDGE_CALLED)


## Where a bridge over hazard `id` lies: {lip, far} along the road where it crosses the hazard near the asking block (the engines roll the road), else along the block's own way. An engine that asks
## brings its own `way`.
func _bridge_span(id: int, hit: Dictionary) -> Dictionary:
	if hit.has("way"):
		return _engine_span(id, hit.way)
	var enter: Vector2 = hit.enter
	var dir: Vector2 = hit.get("dir", Vector2.RIGHT)
	var asked: Vector2 = dir  # (the asker's way: the near end of the bridge is the one it stands at)
	var road := field.road()
	for i in range(1, road.size()):
		var h := hazards.blocks(road[i - 1], road[i], 0.0)
		if not h.is_empty() and int(h.id) == id and (h.enter as Vector2).distance_to(enter) <= 8.0:
			enter = h.enter
			dir = (road[i] - road[i - 1]).normalized()
			break
	var out := enter
	var steps := 0
	while steps < 160 and not hazards.blocks(out, out, 0.0).is_empty():
		out += dir * 0.25
		steps += 1
	if steps >= 160:
		return {}
	if enter.distance_to(out) < 1.0:
		out = enter + dir
	if dir.dot(asked) < 0.0:
		return {"lip": out, "far": enter}  # (it comes at the hazard against the road, as our side does: the bridge starts at its edge)
	return {"lip": enter, "far": out}


## The bridge an engine asks for: where the road crosses the hole, so that the host and the other engines cross there too, when that lies within DECK_NEAR of the engine's own `way`; else along that way
## itself (a hole beside the middle of the road, or on the tower's last leg, which is no road of anyone else's).
func _engine_span(id: int, way: PackedVector2Array) -> Dictionary:
	var on_road := _span_over(id, field.road(), 0.0)
	if not on_road.is_empty() and absf((on_road.lip as Vector2).y - _way_y(way, (on_road.lip as Vector2).x)) <= DECK_NEAR:
		return on_road
	return _span_over(id, way)


## Where `way` runs over hazard `id`: {lip, far}, from the hole's edge to where it leaves the hole for good; {} when it meets none of it. A way that passes the hole within `reach` (the engine is wider
## than its line) gets its planks along that stretch.
func _span_over(id: int, way: PackedVector2Array, reach := WarHazards.HALT_GAP) -> Dictionary:
	for margin: float in ([0.0, reach] if reach > 0.0 else [0.0]):
		for i in range(1, way.size()):
			var lip := hazards.meets(id, way[i - 1], way[i], margin)
			if lip == Vector2.INF:
				continue
			var at := lip
			var far := Vector2.INF
			var j := i
			for step in 160:  # (along the way, bends and all, and on past its end: the bridge is the straight line between its ends)
				if j + 1 < way.size() and at.distance_to(way[j]) <= 0.25:
					at = way[j]
					j += 1
				else:
					at += (way[j] - way[j - 1]).normalized() * 0.25
				if hazards.past_edge(id, at) <= margin:
					far = Vector2.INF
				elif far == Vector2.INF:
					far = at
			if far == Vector2.INF:
				return {}
			return {"lip": lip, "far": far if far.distance_to(lip) >= 1.0 else lip + (way[i] - way[i - 1]).normalized()}
	return {}


## The height (ground y) of `way` at `x` (its ends' beyond them); every road of the field runs from west to east.
static func _way_y(way: PackedVector2Array, x: float) -> float:
	for i in range(1, way.size()):
		if x <= way[i].x:
			return lerpf(way[i - 1].y, way[i].y, clampf((x - way[i - 1].x) / maxf(way[i].x - way[i - 1].x, 0.0001), 0.0, 1.0))
	return way[way.size() - 1].y if way.size() > 0 else 0.0


## The block (or squad) `mover` of `sq` marches over the standing bridge `br` to `goal`: its route's next leg is lined up on the bridge, over it and on, the block in column.
func _cross_bridge(sq: WarSquad, mover: Variant, br: WarBridge, goal: Vector2) -> void:
	var lead: Vector2 = mover.lead()
	var d := br.dir()
	var kept: Array = []
	for pt: Vector2 in [br.lip - d * 2.0, br.lip - d * 0.3, br.far + d * 1.5]:
		if (pt - lead).dot(d) > 0.3:
			kept.append(pt)  # (a point behind the lead is no leg: the crew that built it stands on the deck already and goes on, never back)
	kept.append(goal)
	_bridge_waiters.erase(mover)
	_narrow(mover, DECK_FILES)
	_set_route(sq, mover, br.hazard_id, kept, goal, true)


## Whether a bridge is called or stands now; and the first such bridge (by hazard id), null for none.
func bridge_live() -> bool:
	return live_bridge() != null


func live_bridge() -> WarBridge:
	var ids := _bridges.keys()
	ids.sort()
	for id: int in ids:
		var br := _bridge_of(id)
		if br != null and br.live():
			return br
	return null


## The bridge whose planks lie under `at`, null for none.
func _deck_at(at: Vector2) -> WarBridge:
	for id: int in _bridges:
		var br := _bridge_of(id)
		if br != null and br.takes(at, 0.05) != Vector2.INF:
			return br
	return null


func _bridge_of(id: int) -> WarBridge:
	var b: Variant = _bridges.get(id)
	return b as WarBridge if b != null and is_instance_valid(b) else null


## The ground of every bridge: each stepped here, not by its own frames.
func _bridges_step(delta: float) -> void:
	for id: int in _bridges.keys():
		var br := _bridge_of(id)
		if br == null:
			_bridges.erase(id)
			continue
		br.step(delta)


## A crew for `br`: BRIDGE_CREW fighters from the nearest line squad of its side to the lip (a block of Halcyon's line, as the ram's fresh crew comes). Null when none can be spared.
func bridge_crew(br: WarBridge, any := false) -> WarSquad:
	var list: Array[WarSquad] = halcyon if br.side == WarSquad.SIDE_HALCYON else ours
	var best: WarSquad = null
	var best_d := INF
	for sq in list:
		var kind := String(_role.get(sq, ""))
		var fit := kind == "line" or (br.side == WarSquad.SIDE_OURS and (kind == "gate" or kind == "charge")) or (any and kind != "bridge")  # (any: nobody of the line could be spared for NO_CREW_FALLBACK s)
		if not fit or sq.alive() < 3 or sq.passive or _turned.has(sq):
			continue
		var dd := sq.centre().distance_to(br.lip)
		if dd < best_d:
			best_d = dd
			best = sq
	if best == null:
		return null
	var crew := _squad(br.side, _unit_of(best), 0, "", best.lead(), "bridge")
	_wave[crew] = -1
	crew.passive = true
	var got := best.hand_to(crew, mini(WarBridge.BRIDGE_CREW, best.alive() - 1), func(q: Person) -> bool: return q.held_by_god() or q.whisper_held())
	var donor := block_of(best)
	if donor != null and not got.is_empty():
		donor.release(best)  # it gave figures to the crew: it fights on as a squad of its own
	if got.is_empty():
		(halcyon if br.side == WarSquad.SIDE_HALCYON else ours).erase(crew)
		return null
	return crew


## The bridge stands: every block that waited at its lip crosses it, and the crew goes on over it as a squad of the line.
func bridge_stands(br: WarBridge) -> void:
	_banner(BANNER_BRIDGE_STANDS)
	bridge_cue(&"stands", br.ground_pos)
	_refresh_views()
	for mover: Variant in _bridge_waiters.keys():
		if int(_bridge_waiters[mover]) != br.hazard_id:
			continue
		if not is_instance_valid(mover) or mover.alive_count() == 0 or not bool(mover.halted):  # (a block whose front has fallen is not gone while its ranks stand)
			_bridge_waiters.erase(mover)
			continue
		var goal: Variant = mover.target() if mover is WarBattalion else mover.target
		var rep: WarSquad = (mover as WarBattalion).members()[0] if mover is WarBattalion else mover
		if goal is Vector2:
			_cross_bridge(rep, mover, br, goal)
	_bridge_release_crew(br, true)


## The whole crew is gone: the host is told, a new crew comes after the bridge's wait.
func bridge_crew_lost(br: WarBridge) -> void:
	_banner(BANNER_BRIDGE_LOST)


## The bridge is wrecked (a standing one drops those on it with the hazard's kind). Those that were crossing look at the hazard again; those still waiting ask for a new bridge.
func bridge_wrecked(br: WarBridge, was_standing: bool) -> void:
	_banner(BANNER_BRIDGE_BROKEN)
	bridge_cue(&"breaks", br.ground_pos)
	_refresh_views()
	_bridge_release_crew(br, false)
	for mover: Variant in _hz_detours.keys():
		if int((_hz_detours[mover] as Dictionary).id) == br.hazard_id and was_standing and bool((_hz_detours[mover] as Dictionary).get("bridge", false)):
			if mover is WarBattalion:
				(mover as WarBattalion).force_column = false
			_hz_detours.erase(mover)
			_narrow(mover, 0)
	var again := {}
	for mover: Variant in _bridge_waiters.keys():
		if int(_bridge_waiters[mover]) == br.hazard_id and is_instance_valid(mover) and mover.alive_count() > 0:
			again = {"id": br.hazard_id, "enter": br.lip, "dir": br.dir(), "side": br.side, "goal": br.goal}
			break
	if not again.is_empty() and hazards != null and hazards.has(br.hazard_id):
		_new_bridge(br.hazard_id, again, true)


## The hazard ended before (or while) it stood: nobody waits for it any more.
func bridge_abandoned(br: WarBridge) -> void:
	_bridge_release_crew(br, false)
	for mover: Variant in _bridge_waiters.keys():
		if int(_bridge_waiters[mover]) == br.hazard_id:
			_bridge_waiters.erase(mover)
			_narrow(mover, 0)
	if is_instance_valid(crowd) and is_instance_valid(crowd._field):
		crowd._field.remove(br)


## The crew is a squad of the line again, on its way to where its block went (over the bridge when it stands).
func _bridge_release_crew(br: WarBridge, over: bool) -> void:
	var crew := br.crew()
	if crew == null:
		return
	crew.passive = false
	_role[crew] = "line"
	if crew.alive() > 0 and br.goal != Vector2.INF:
		if over:
			_cross_bridge(crew, crew, br, br.goal)
		else:
			crew.order(WarSquad.Order.MARCH, br.goal)
	br.release_crew()


## One of the bridge's one-shot cues (plank, stands, breaks) at `at`.
func bridge_cue(kind: StringName, at: Vector2) -> void:
	cue.emit(StringName("bridge_%s" % kind), at)


## Tells the timber pile of `side` how many planks it holds.
func bridge_pile(side: int, planks: int) -> void:
	if _piles.has(side) and is_instance_valid(_piles[side]):
		(_piles[side] as WarBridge.TimberPile).set_planks(planks)


## The map tags of the bridges that build (the countdown) or fetch (the timber).
func _hazards_tags(out: Array[MapTag]) -> void:
	for id: int in _bridges.keys():
		var br := _bridge_of(id)
		if br == null or String(br.tag_words()) == "":
			continue
		out.append(MapTag.place(br.tag_at(), LegendPanel.DANGER if br.side == WarSquad.SIDE_HALCYON else LegendPanel.CLEAR, br.tag_words(), 0.0, true))


## Frees every bridge and pile (the night is over).
func _bridges_clear() -> void:
	for id: int in _bridges.keys():
		var br := _bridge_of(id)
		if br == null:
			continue
		if is_instance_valid(crowd) and is_instance_valid(crowd._field):
			crowd._field.remove(br)
		br.free_art()
		if br.is_inside_tree():
			br.queue_free()
		else:
			br.free()
	_bridges.clear()
	_bridge_waiters.clear()
	_narrowed.clear()
	for side: int in _piles.keys():
		if is_instance_valid(_piles[side]):
			if (_piles[side] as Node).is_inside_tree():
				(_piles[side] as Node).queue_free()
			else:
				(_piles[side] as Node).free()
	_piles.clear()


func _hazard_banner(side: int, id: int, text: String) -> void:
	var key := "%d:%d:%s" % [side, id, text]
	if _hz_told.has(key):
		return
	_hz_told[key] = true
	_banner(text)


## The words for a fire: one breath burns as several hazards, so a side is told when what it does changes, not at every one of them.
func _fire_banner(side: int, id: int, text: String) -> void:
	if String(_fire_words.get(side, "")) == text:
		return
	_fire_words[side] = text
	_hazard_banner(side, id, text)


static func _path_length(path: PackedVector2Array) -> float:
	var n := 0.0
	for i in range(1, path.size()):
		n += path[i - 1].distance_to(path[i])
	return n


## Whether a route (raw grid points) still runs through burning ground: then it is no way round.
func _path_burns(path: PackedVector2Array) -> bool:
	for i in range(1, path.size()):
		var h := hazards.blocks(path[i - 1], path[i], 0.0, true)
		if not h.is_empty() and h.kind == &"fire":
			return true
	return false


## Whether the way round a fire is none: its legs `kept`, as the block would walk them from `lead`, run through burning ground, or the mover's road on from there is shut by fire within
## FIRE_ONWARD with no way round that either.
func _fire_shuts(mover: Variant, lead: Vector2, kept: Array) -> bool:
	var legs := PackedVector2Array([lead])
	legs.append_array(PackedVector2Array(kept))
	if _path_burns(legs):
		return true
	if not _routes.has(mover):
		return false
	var r: Dictionary = _routes[mover]
	var pts: Array = (r.pts as Array) + ([r.to] if r.get("to") is Vector2 else [])  # (its last point is where it goes on from, to the spot it was sent to)
	var from: Vector2 = kept[kept.size() - 1]
	var left := FIRE_ONWARD
	for i in range(int(r.i) + 1, pts.size()):
		if left <= 0.0:
			break
		var to: Vector2 = pts[i]
		var hit := hazards.blocks(from, to, 0.0, true)
		if not hit.is_empty() and hit.kind == &"fire" and float(hit.s) <= left:
			var way := hazards.detour(from, to)
			if way.is_empty() or _path_length(way) > WarHazards.DETOUR_MAX * maxf(from.distance_to(to), 1.0) or _path_burns(way):
				return true
		left -= from.distance_to(to)
		from = to
	return false


## `kept` (ending on `goal`) becomes the mover's route from its current point on (a mover with no route gets a one-leg route to its order), the hazard `id` is left out of its
## looks until it has passed the last point, the block goes in column, and it marches at once.
func _set_route(sq: WarSquad, mover: Variant, id: int, kept: Array, goal: Vector2, over_bridge := false) -> void:
	var gallop := false
	var r: Dictionary
	if _routes.has(mover):
		r = _routes[mover]
		var pts: Array = r.pts
		var i := mini(int(r.i), pts.size())
		var rest := pts.slice(i + 1) if i < pts.size() else []
		r.pts = pts.slice(0, i) + kept + rest
		r.i = i
		r.live = true
		gallop = bool(r.get("gallop", false))
	else:
		r = {"pts": kept, "i": 0, "then": sq.current_order, "to": goal, "live": true}
		_routes[mover] = r
	_hz_detours[mover] = {"id": id, "end": int(r.i) + kept.size() - 1, "bridge": over_bridge}
	if mover is WarBattalion:
		(mover as WarBattalion).force_column = true
	mover.clear_halt()
	mover.order(WarSquad.Order.CHARGE if gallop else WarSquad.Order.MARCH, kept[0])


## How far to either side of its lead's way the block's figures stand (a column's files, a line's wing), at least DETOUR_HALF_WIDTH (a column swings wide on the inside of a
## turn), at most 3: a detour keeps this much clear of the hazard's edge.
func _block_half_width(sq: WarSquad, mover: Variant, lead: Vector2, goal: Vector2) -> float:
	var way := (goal - lead).normalized()
	var squads: Array = (mover as WarBattalion).members() if mover is WarBattalion else [sq]
	var w := 0.0
	for m in squads:
		for p in m.members():
			if is_instance_valid(p) and p.is_alive():
				w = maxf(w, absf((p.ground_pos - lead).cross(way)))
	return clampf(w, DETOUR_HALF_WIDTH, 3.0)


## The grid route kept `half_width` + 0.6 clear of every hazard (a figure at the block's side must not stand in it), cut to the fewest legs that stay so, at most
## DETOUR_POINTS, ending on `goal`.
func _detour_points(lead: Vector2, goal: Vector2, path: PackedVector2Array, half_width := 0.0) -> Array:
	var clear := half_width + 0.6
	var grid: WalkGrid = crowd._grid
	var raw: Array[Vector2] = []
	for i in range(1, path.size()):
		if path[i].distance_to(lead) > 0.4:
			var q := hazards.pushed(path[i], clear)
			raw.append(q if grid.walkable(q) else path[i])
	if raw.is_empty() or raw[raw.size() - 1].distance_to(goal) > 0.4:
		raw.append(goal)
	else:
		raw[raw.size() - 1] = goal
	var kept: Array = []
	var cur := lead
	var k := 0
	while k < raw.size():
		var j := raw.size() - 1
		while j > k and not hazards.blocks(cur, raw[j], clear - 0.3, true).is_empty():
			j -= 1
		kept.append(raw[j])
		cur = raw[j]
		k = j + 1
	while kept.size() > DETOUR_POINTS:  # (a winding way: every other middle point goes; the first and the goal stay)
		var thin: Array = [kept[0]]
		for m in range(1, kept.size() - 1):
			if m % 2 == 0:
				thin.append(kept[m])
		thin.append(kept[kept.size() - 1])
		kept = thin
	return kept


## A detour is over once the mover has passed its last point: it is no longer in column by force, and the hazard counts again.
func _hazards_detours_end() -> void:
	if _hz_detours.is_empty():
		return
	for mover: Variant in _hz_detours.keys():
		var dt: Dictionary = _hz_detours[mover]
		var r: Variant = _routes.get(mover)
		if r == null or int((r as Dictionary).i) > int(dt.end) or mover.alive_count() == 0:
			if mover is WarBattalion:
				(mover as WarBattalion).force_column = false
			_hz_detours.erase(mover)
			_narrow(mover, 0)


## `mover` (a block or a squad) keeps to at most `files` files across, 0 puts its own shape back.
func _narrow(mover: Variant, files: int) -> void:
	if mover == null or not is_instance_valid(mover):
		_narrowed.erase(mover)
		return
	mover.narrow(files)
	if files > 0:
		_narrowed[mover] = true
	else:
		_narrowed.erase(mover)


## Engine crews keep to a narrow column within 14 units of a bridge that builds or stands (they walk beside the engine over the deck).
func _narrow_crews(eng: Variant) -> void:
	var near := false
	for id: int in _bridges.keys():
		var br := _bridge_of(id)
		if br != null and (br.stage() == WarBridge.Stage.BUILDING or br.stage() == WarBridge.Stage.STANDING) and (eng.ground_pos as Vector2).distance_to(br.ground_pos) <= 14.0:
			near = true
	var crews: Array = []
	if eng == ram:
		crews = [_crew_squad]
	elif eng == tower:
		crews = [_tower_crew, _tower_load]
	elif eng == catapult:
		crews = [_cat_crew]
	for c: Variant in crews:
		if c != null and is_instance_valid(c) and (c.max_files > 0) != near:
			_narrow(c, DECK_FILES if near else 0)


## Each engine holds at a pit's or crack's lip: the next 2 units of its road, grown by HALT_GAP, meet one. Over a hole with a bridge it rolls so long as the way it is about to take stays off the hole or on
## the planks; else it stands and bears over to the deck, and rolls back a little where the hole's edge is in the way of that.
func _hazards_engines() -> void:
	for eng: Variant in [ram, tower, catapult]:
		if eng == null or not is_instance_valid(eng):
			continue
		var road: PackedVector2Array = WarTower.road_for(field) if eng is WarTower else field.road()
		var s: float = eng.road_progress()
		var here := _road_at(road, s)
		var dir := _road_at(road, s + 0.5) - here
		var held := false
		if not _bridges.is_empty() or not _narrowed.is_empty():
			for k: Variant in _narrowed.keys():
				if not is_instance_valid(k) or k.alive_count() == 0:
					_narrowed.erase(k)  # (a squad that fell whole, its ranks too, keeps no entry)
			_narrow_crews(eng)
		if dir.length() > 0.001:
			var pos: Vector2 = eng.ground_pos
			var step_v := dir.normalized()
			var bridged := hazards.bridged_ids()  # (a standing bridge lets it through, so long as the way it is about to take keeps to the strip)
			var hit := hazards.blocks(pos, pos + step_v * 2.0, WarHazards.HALT_GAP, false, bridged)
			held = not hit.is_empty()
			if held and not eng.wrecked():
				var way := _own_way(eng, s)
				if absf(float(eng.aside) - _own_lane(eng)) < 0.01 and _way_meets(way, int(hit.id), WarHazards.HALT_GAP) == Vector2.INF:
					held = false  # (its road bends away from the hole before it)
				else:
					_engine_asks(hit, way)
			if not held and not bridged.is_empty():
				held = _rolls_into_hole(eng, eng.lane, 0.5 if eng.steered and absf(float(eng.lane) - float(eng.aside)) < DECK_TRUE else 2.0)
			var side: float = (float(eng.lane) if eng.steered else _own_lane(eng)) - float(eng.aside)
			eng.side_shut = absf(side) > 0.01 and hazards.deeper(pos, pos + Vector2(0.0, clampf(side, -0.5, 0.5)))
		_hz_hold[eng.get_instance_id()] = held


## Whether `eng`, rolling on and bearing over to `lane` (or to the deck it steers for), would stand over a hole within `reach`, or beside the middle of that deck: it lines up before it rolls onto it.
func _rolls_into_hole(eng: Variant, lane: float, reach: float) -> bool:
	var road := _engine_road(eng)
	var deck: Dictionary = _deck_of.get(eng.get_instance_id(), {}) if eng.steered else {}
	var k := 0.5
	while k <= reach:
		var at := _road_at(road, eng.road_progress() + k)
		at.y += WarRig.bear(eng.aside, lane if deck.is_empty() else _deck_lane(deck, road, at.x), k)
		if not hazards.blocks(at, at, 0.0).is_empty():
			return true
		if not deck.is_empty() and at.x > (deck.a as Vector2).x and at.x < (deck.b as Vector2).x and Geometry2D.get_closest_point_to_segment(at, deck.a, deck.b).distance_to(at) > DECK_SIDE:
			return true
		k += 0.5
	return false


## How far beside `road` the deck runs at `x`: before it, as far as at its near end.
static func _deck_lane(deck: Dictionary, road: PackedVector2Array, x: float) -> float:
	var a: Vector2 = deck.a
	var b: Vector2 = deck.b
	var on := clampf(x, a.x, b.x)
	return lerpf(a.y, b.y, (on - a.x) / (b.x - a.x)) - _way_y(road, on)


## An engine halted at a pit or a crack that no block asked about: it calls the bridge itself (the crew's way on is the gate), else it would wait for the whole hazard.
func _engine_asks(hit: Dictionary, way: PackedVector2Array) -> void:
	if not (hit.kind == &"pit" or hit.kind == &"crack"):
		return
	var cur := _bridge_of(int(hit.id))
	if cur != null and cur.live():
		return
	_call_bridge({"id": int(hit.id), "kind": hit.kind, "enter": hit.enter, "way": way, "side": WarSquad.SIDE_HALCYON, "goal": WarField.GATE_AT})


static func _road_at(road: PackedVector2Array, s: float) -> Vector2:
	var left := maxf(s, 0.0)
	for i in range(1, road.size()):
		var seg := road[i - 1].distance_to(road[i])
		if left <= seg or i == road.size() - 1:
			return road[i - 1].lerp(road[i], clampf(left / seg, 0.0, 1.0)) if seg > 0.0 else road[i]
		left -= seg
	return road[0] if road.size() > 0 else Vector2.ZERO


func _hazards_report(_out: Dictionary) -> void:
	pass


# === CW4 lane C: engines ===
## How long a crew move shows after each step (the step refreshes it every frame, so it ends within this of the engine stopping or the crew leaving).
const CREW_SHOW := 0.25
const CREW_GLIDE := 0.95  # a crew figure glides to his stand point at most this share of his own walking pace (steering and glide together: nobody skates)
## The engines whose signals are wired (instance id -> true; the tower and the catapult are made with wave 2), and each one's rolled px at the last step.
var _eng_wired := {}
var _eng_rolled := {}
var _crew_set := {}  # crew squad instance id -> true once its figures were set down on their points
var _crew_last := {}  # crew figure instance id -> where the last crew step left him (what his own steering moved since is no glide's to repeat)


func _engines_begin() -> void:
	_eng_wired.clear()
	_eng_rolled.clear()
	_crew_set.clear()
	_crew_last.clear()
	_own_shut.clear()
	_deck_of.clear()
	_engines_wire()


func _engines_step(delta: float) -> void:
	_engines_wire()
	_engines_lanes()
	if ram != null and is_instance_valid(ram) and not ram.wrecked():
		_engine_crew(ram, _crew_squad, &"ram", delta)
	if tower != null and is_instance_valid(tower) and not tower.wrecked():
		_engine_crew(tower, _tower_crew, &"tower", delta)
	if catapult != null and is_instance_valid(catapult) and not catapult.wrecked():
		_engine_crew(catapult, _cat_crew, &"catapult", delta)


## The ram has the middle of the road, the tower rolls this far north of it and the catapult this far south, from the camp to their places (Crusade War 4 Z3: they set out from one point at one pace and
## stood in one another half the way; so an engine passes another that has stopped beside it, never through it). As wide as the ford lets their crews keep their feet dry.
const ENGINE_LANE := 1.4
## A bridge's deck is one engine wide: an engine leaves its lane for the deck within DECK_SEES of it, once every engine ahead of it is DECK_APART off.
const DECK_SEES := 10.0
const DECK_APART := 3.2
## How far aside of its road an engine goes for a bridge: DECK_NEAR for any it comes by, and DECK_FAR (as far as _bridge_span looks for the road) when the hole under that bridge lies across the engine's
## own way: one hole has one bridge, and it may lie on another's way. Within DECK_TRUE of the deck's middle it is on its line; it never rolls along the deck further than DECK_SIDE off it.
const DECK_NEAR := ENGINE_LANE + 1.0
const DECK_FAR := 8.0
const DECK_TRUE := 0.3
const DECK_SIDE := 0.5
## Which holes lie across each engine's own way: engine id -> {"seen": the registry's count of changes, hazard id: where its way first meets it (INF: nowhere)}.
var _own_shut := {}
var _deck_of := {}  # engine id -> the deck it comes to or is on (_deck_ahead)


## Each engine keeps to its lane, or steers for the deck of the bridge it comes to; two never share the deck: the one behind waits.
func _engines_lanes() -> void:
	var out := []
	for eng: Variant in [ram, tower, catapult]:
		if eng != null and is_instance_valid(eng) and not eng.wrecked():
			out.append(eng)
	var bridged: Array = hazards.bridged_ids() if hazards != null else []
	for i in out.size():
		var eng: Variant = out[i]
		eng.lane = _own_lane(eng)
		eng.give_way = false
		eng.steered = false
		if hazards == null or hazards.count() == 0:
			eng.side_shut = false
		if bridged.is_empty():
			continue
		var deck := _deck_ahead(eng)
		_deck_of[eng.get_instance_id()] = deck
		if deck.is_empty():
			if absf(float(eng.lane) - float(eng.aside)) > 0.01 and _rolls_into_hole(eng, eng.lane, 2.0) and not _rolls_into_hole(eng, eng.aside, 2.0):
				eng.lane = eng.aside  # (over a bridge, with the hole still between it and its lane: straight on until it can bear back)
			continue
		var first := true
		for j in out.size():
			if j != i and out[j].ground_pos.distance_to(eng.ground_pos) < DECK_APART and _goes_first(out[j], eng, deck, j < i) and not _out_of_the_way(out[j], int(deck.id)):
				first = false
		if first or absf(float(deck.lane) - float(eng.aside)) < DECK_TRUE:
			eng.lane = deck.lane
			eng.steered = true
			eng.give_way = not first


## Whether engine `a` crosses before engine `b` where both come to the one deck: the one further along it, and before it the one nearer its end (an engine that has yet to bear over to the deck waits for
## the one that stands before it, never rolls into it). `tie`: which of two that are as near.
func _goes_first(a: Variant, b: Variant, deck: Dictionary, tie: bool) -> bool:
	var way: Vector2 = ((deck.b as Vector2) - (deck.a as Vector2)).normalized()
	var on := []
	for eng: Variant in [a, b]:
		var from: Vector2 = (eng.ground_pos as Vector2) - (deck.a as Vector2)
		var along := from.dot(way)
		on.append(along if along >= 0.0 else -from.length())
	return on[0] > on[1] or (on[0] == on[1] and tie)


## Whether `eng` stands for good (at its place, or with no crew and none to come) clear of the planks over hole `id`: no reason for another to wait. One left on the planks bars them.
func _out_of_the_way(eng: Variant, id: int) -> bool:
	var stays: bool = eng.is_emplaced() if eng == catapult else eng.at_gate()
	if not stays:
		stays = eng.crew_beside() < WarRam.CREW_MIN and eng.crews_left() == 0
	return stays and not hazards.on_strip(id, eng.ground_pos)


func _own_lane(eng: Variant) -> float:
	return -ENGINE_LANE if eng == tower else (ENGINE_LANE if eng == catapult else 0.0)


func _engine_road(eng: Variant) -> PackedVector2Array:
	return WarTower.road_for(field) if eng == tower else field.road()


## The way `eng` rolls when nothing is in it, from `s` along its road: its lane, and for the ram and the tower the road's own end.
func _own_way(eng: Variant, s := 0.0) -> PackedVector2Array:
	var road := _engine_road(eng)
	var lane := _own_lane(eng)
	var total := WarCatapult._length_of(road)
	var stops: Array[float] = [s, total]
	var run := 0.0
	for i in range(1, road.size() - 1):
		run += road[i - 1].distance_to(road[i])
		if run > s:
			stops.append(run)
	if eng != catapult and total - absf(lane) / WarRig.LANE_RATE > s:
		stops.append(total - absf(lane) / WarRig.LANE_RATE)
	stops.sort()
	var out := PackedVector2Array()
	for at in stops:
		out.append(_road_at(road, at) + Vector2(0.0, WarRig.bear(lane, lane, 0.0, INF if eng == catapult else total - at)))
	return out


## Where `eng`'s own way first meets hole `id`; INF when it runs clear of it.
func _own_way_meets(eng: Variant, id: int) -> Vector2:
	var key: int = eng.get_instance_id()
	var seen := [hazards.stamp, hazards.moved]
	if not _own_shut.has(key) or (_own_shut[key] as Dictionary).seen != seen:
		_own_shut[key] = {"seen": seen}
	var book: Dictionary = _own_shut[key]
	if not book.has(id):
		book[id] = _way_meets(_own_way(eng), id, 0.0)
	return book[id]


## Where `way` first meets hole `id` grown by `margin`; INF when it runs clear of it.
func _way_meets(way: PackedVector2Array, id: int, margin: float) -> Vector2:
	for i in range(1, way.size()):
		var at := hazards.meets(id, way[i - 1], way[i], margin)
		if at != Vector2.INF:
			return at
	return Vector2.INF


## The deck an engine comes to (or is on): {id, a, b (its strip's near and far end), lane (how far beside the engine's road it runs there; before the deck, at its near end)}; {} for none within DECK_SEES,
## or when it runs across the road, or too far from it (DECK_NEAR, or DECK_FAR for a hole that lies across the engine's own way).
func _deck_ahead(eng: Variant) -> Dictionary:
	var best := {}
	var at: Vector2 = eng.ground_pos
	for id: int in hazards.bridged_ids():
		var br: Dictionary = hazards._bridges[id]
		var a: Vector2 = br.a
		var b: Vector2 = br.b
		if a.x > b.x:
			a = br.b
			b = br.a
		var shut := _own_way_meets(eng, id)
		var from := a.x if shut == Vector2.INF else minf(a.x, shut.x)
		if b.x - a.x < 0.5 or from - at.x > DECK_SEES or _is_over(at, id, a, b, shut):
			continue
		var road := _engine_road(eng)
		if eng == catapult and a.x > _road_at(road, eng.place_s()).x:
			continue  # (its place lies this side of the hole)
		var most := absf(a.y - _way_y(road, a.x))
		if shut == Vector2.INF:
			most = maxf(most, absf(b.y - _way_y(road, b.x)))
		if most > (DECK_NEAR if shut == Vector2.INF else DECK_FAR) and not hazards.on_strip(id, at):
			continue
		if best.is_empty() or a.x < (best.a as Vector2).x:
			best = {"id": id, "a": a, "b": b}
			best["lane"] = _deck_lane(best, road, at.x)
	return best


## Whether an engine at `at` has hole `id`, bridged from `a` to `b`, behind it. `shut`: where its own way meets the hole (INF: it runs clear, and the deck's far end tells). A crack that lies aslant has the
## deck further on or further back than the place where the engine's own way meets it: then it is the side of the hole the engine stands on that counts.
func _is_over(at: Vector2, id: int, a: Vector2, b: Vector2, shut: Vector2) -> bool:
	if shut == Vector2.INF or hazards.on_strip(id, at):
		return at.x > b.x
	if at.x < minf(a.x, shut.x):
		return false
	var near := hazards.meets(id, at, a, 0.0) == Vector2.INF
	var far := hazards.meets(id, at, b, 0.0) == Vector2.INF
	if near != far:
		return far
	return at.x > (b.x if near else shut.x)


## Wires each live engine's look-and-listen signals once: the ram's blows raise the dust at its head, the catapult clicks and slams, the tower's ramp thuds and raises dust.
func _engines_wire() -> void:
	if ram != null and is_instance_valid(ram) and not _eng_wired.has(ram.get_instance_id()):
		_eng_wired[ram.get_instance_id()] = true
		var struck := func() -> void:
			if is_instance_valid(ram) and dust != null:
				dust.add(ram.ground_pos + ram.heading() * 0.9)
		ram.gate_struck.connect(func(_left: int) -> void: struck.call())
		ram.obstacle_struck.connect(struck)
	if tower != null and is_instance_valid(tower) and not _eng_wired.has(tower.get_instance_id()):
		_eng_wired[tower.get_instance_id()] = true
		tower.ramp_down.connect(func() -> void:
			if not is_instance_valid(tower):
				return
			cue.emit(WarSound.RAMP_THUD, tower.ground_pos)
			if dust != null:
				dust.add(tower.ground_pos + Vector2(0.6, 0.0), true))
	if catapult != null and is_instance_valid(catapult) and not _eng_wired.has(catapult.get_instance_id()):
		_eng_wired[catapult.get_instance_id()] = true
		catapult.ratchet_clicked.connect(func() -> void:
			if is_instance_valid(catapult):
				cue.emit(WarSound.RATCHET, catapult.ground_pos))
		catapult.arm_slammed.connect(func() -> void:
			if not is_instance_valid(catapult):
				return
			cue.emit(WarSound.ARM_SLAM, catapult.ground_pos)
			if dust != null:
				dust.add(catapult.ground_pos))


## An engine's crew at work: where they stand (the engine's authored stand points, glided to exactly: the squad's own steering lags a rolling engine by a step or two), the way they face
## (the engine's drawn way, never the last step's) and the move each shows (push, haul, load), refreshed each step. `eng` is untyped: the three engines. The haulers' rope is held out
## only while a hauling clip shows (the engine draws it from the hands to its tied end).
func _engine_crew(eng, squad: WarSquad, kind: StringName, delta: float) -> void:
	if squad == null:
		return
	if not squad.crew_stand.is_valid():
		squad.crew_slots.clear()
		var eng_id: int = eng.get_instance_id()  # (by id: a lambda that captures the engine itself logs "Lambda capture ... was freed" on every call once it is gone, guard or not)
		squad.crew_stand = func(k: int, n: int) -> Vector2:
			var e: Object = instance_from_id(eng_id)
			return e.crew_stand(k, n) if e != null else Vector2.ZERO
	var rolled: float = eng.rolled_px()
	var rolling: bool = rolled > float(_eng_rolled.get(eng.get_instance_id(), rolled)) + 0.001
	_eng_rolled[eng.get_instance_id()] = rolled
	var push := PeopleArt.ANIMS.find(&"push")
	var haul := PeopleArt.ANIMS.find(&"haul")
	var load_i := PeopleArt.ANIMS.find(&"load")
	var left: bool = eng.drawn_left()
	var face := -1 if left else 1
	var origin := Iso.ground_to_screen(eng.ground_pos)
	var hands := PackedVector2Array()
	var sag := 0.0
	if not _crew_set.has(squad.get_instance_id()):
		_crew_set[squad.get_instance_id()] = true
		_crew_set_down(eng, squad)  # a crew is on its points when its engine first rolls: set down like a block forming (Person.warps), never slid there
	for p in squad.members():
		var slot: Vector2i = squad.crew_slots.get(p.get_instance_id(), Vector2i(-1, -1))
		if slot.x < 0 or p.mind == Person.Mind.FIGHT or not WarSquad.steerable(p) or p.ground_pos.distance_to(eng.ground_pos) > WarRam.CREW_NEAR + 1.0:
			continue  # (a figure the squad does not steer is not put anywhere either: no glide, no clip, no rope hand; he walks back by the squad's steering when he recovers)
		var k := slot.x
		var n := slot.y
		_crew_glide(p, eng.ground_pos + (eng.crew_stand(k, n) as Vector2), delta)
		_crew_last[p.get_instance_id()] = p.ground_pos
		var hauling := -1.0
		match kind:
			&"ram":
				var haulers := mini(2, n - 2) if n > 2 else 0
				var phase := WarRig.ram_haul_phase(eng.blow_in())
				if k >= n - haulers and phase >= 0.0:
					p.show_crew(haul, CREW_SHOW, phase, face)
					hauling = phase
				elif rolling or eng.blow_in() < INF:
					p.show_crew(push, CREW_SHOW, -1.0, face)
			&"tower":
				if rolling:
					p.show_crew(push, CREW_SHOW, -1.0, face)
			&"catapult":
				var lphase: float = eng.load_phase()
				var wphase := WarRig.winch_phase(eng.winch_t(), eng.reload_time())
				if k == n - 1 and n > 1 and lphase >= 0.0:
					p.show_crew(load_i, CREW_SHOW, lphase, face)
				elif k == n - 1 and n > 1 and p.crew_anim == load_i:
					p.show_crew(-1, 0.0)  # the clip is over and the arm is loaded: the stone is out of his hands at once
				elif k != n - 1 and wphase >= 0.0:
					p.show_crew(haul, CREW_SHOW, wphase, face)
					hauling = wphase
				elif rolling:
					p.show_crew(push, CREW_SHOW, -1.0, face)
		if hauling >= 0.0:
			hands.append(Iso.ground_to_screen(p.ground_pos) - origin + WarRig.hand_px(&"haul", left))
			sag = maxf(sag, 2.0 if hauling < 0.3 else (1.0 if hauling < 0.5 else 0.0))
	if kind != &"tower":
		if hands.is_empty():
			eng.rope.clear()
		else:
			eng.rope.set_hands(hands, sag)


## Sets every steerable figure of a crew squad down on his stand point (Person.wrap_to counts a warp, as a block forming does), where that point is walkable ground.
func _crew_set_down(eng, squad: WarSquad) -> void:
	var n := squad.members().size()
	var grid: WalkGrid = crowd._grid if crowd != null else null
	var k := 0
	for p in squad.members():
		var to: Vector2 = eng.ground_pos + (eng.crew_stand(k, n) as Vector2)
		k += 1
		if not WarSquad.steerable(p) or p.mind == Person.Mind.FIGHT or p.ground_pos.distance_to(eng.ground_pos) > WarRam.CREW_NEAR + 1.0:
			continue
		if grid != null and not grid.walkable(to):
			continue
		if p.wrap_to(to, false):
			_crew_last[p.get_instance_id()] = p.ground_pos


## Glides a crew figure to his stand point `to` (ground) over walkable ground only. What his own steering moved him since the last step comes off the budget (CREW_GLIDE of his walking
## pace), so steering and glide together never take him faster than a man may walk.
func _crew_glide(p: Person, to: Vector2, delta: float) -> void:
	var d := to - p.ground_pos
	var len_ := d.length()
	if len_ < 0.01:
		return
	var moved := p.ground_pos.distance_to(_crew_last.get(p.get_instance_id(), p.ground_pos))
	var budget := DummyEnemy.WALK_SPEED * p.pace * CREW_GLIDE * delta - moved
	if budget <= 0.0:
		return
	var at := p.ground_pos + d * minf(1.0, budget / len_)
	var grid: WalkGrid = crowd._grid if crowd != null else null
	if grid != null and not grid.walkable(at):
		return  # never onto a wall or a house: the squad's steering walks him round
	p.ground_pos = at
	p._sync_position()


# === CW4 lane D: the captains ===
func _works_begin() -> void:
	if muster == null:
		return
	_captains = WarCaptains.choose(commander(), Array(muster.tools), muster.host, muster.crusade)
	_captains_stand()
	_banner(String(_captains.banner))


## The dev override (`--captains=<at>`): the host stands at `at` and the works follow the table's row for it. Before the clock only.
func force_captains_at(at: String) -> void:
	if elapsed > 0.0 or phase != Phase.BATTLE or field == null or muster == null or not at in WarDeploy.AT:
		return
	_captains = WarCaptains.choose_at(commander(), Array(muster.tools), muster.host, muster.crusade, at)
	_captains_stand()


## Our host stands where the captains chose and their works are marked out, none built yet: the builders (D3, WarWorksSite) raise them from 0 s in view.
func _captains_stand() -> void:
	_site_end()
	var counts := {}
	for w: Variant in _captains.works:
		counts[String(w)] = int(counts.get(String(w), 0)) + 1
	_deploy = WarDeploy.valid({"at": _captains.at, "works": counts})
	stand_at(String(_captains.at))
	_lay_works(0.0)
	if works != null and not (_captains.works as Array).is_empty():
		_site = WarWorksSite.new().setup(self, {"at": _captains.at, "works": _captains.works})


## The captains' site (null when there is none): the builders and their works.
func works_site() -> WarWorksSite:
	return _site


func _site_end() -> void:
	if _site != null:
		_site.cancel()
	_site = null


func _works_step(delta: float) -> void:
	if _site != null:
		_site.step(delta)
	if not _builder_pace.is_empty() or not _builder_rank.is_empty():
		_builders_settle()


## A builder hurries until he is back at his post (or in a fight): then his pace is his own again. One out of the ranks who fell at the work leaves his place there to the file.
func _builders_settle() -> void:
	for id: int in _builder_rank.keys():
		var lent: Dictionary = _builder_rank[id]
		if not is_instance_valid(lent.p) or not (lent.p as Person).is_alive():
			if is_instance_valid(lent.sq):
				(lent.sq as WarSquad).give_up_place(int(lent.i))
			_builder_rank.erase(id)
	for id: int in _builder_pace.keys():  # (keyed by instance id, never by the figure: a freed figure is no key)
		var row: Dictionary = _builder_pace[id]
		var p: Variant = row.p
		if not is_instance_valid(p) or not (p as Person).is_alive() or (p as Person).parked:
			_builder_pace.erase(id)
			continue
		var q := p as Person
		if _builders_sq != null and _builders_sq.members().has(q):
			continue  # still working
		if q.mind != Person.Mind.POST or q.ground_pos.distance_to(q.anchor) <= 0.8:
			q.pace = float(row.pace)
			_builder_pace.erase(id)
			q.refresh_pace()


func _works_report(out: Dictionary) -> void:
	if _site == null:
		return
	var built: Array[float] = []
	for i in _site.count():
		built.append(_site.progress(i))
	out["works_built"] = built
	out["fire_arrows"] = _site.arrows_loosed


## The tag over the works while they go up (WORKS 0:20), in the HUD's list.
func _works_tags(out: Array[MapTag]) -> void:
	if _site == null:
		return
	var t := _site.tag()
	if not t.is_empty():
		out.append(MapTag.place(t.at, LegendPanel.CLEAR, String(t.words), 0.0, true))


# --- D3: the builders, the fire arrows, and who stands near ----------------------------------------------------------------------------------

## The squad the builders belong to while they work (a passive squad of ours; they come back to the squads they left).
var _builders_sq: WarSquad
var _site: WarWorksSite
var _volley_no := 0  # the cast serial of the fire-arrow volley that landed last, and when
var _volley_at := -1.0
var _builder_pace := {}  # builder's instance id -> {p, pace: the pace he had before he hurried}
var _builder_slot := {}  # builder's instance id -> the slot he held in his squad and where he stood
var _builder_rank := {}  # builder out of the ranks: instance id -> {p, sq, i: the rank place he keeps there} (I1)


## `n` figures of our line (the rearmost of each squad in turn, none from a squad of 3 or fewer: a donor never drops below 3, and never a named veteran) leave their squads for the builders'. [{p, sq (the squad he left), post (where he stood)}].
func builders_enlist(n: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var donors: Array[WarSquad] = []
	for sq in ours:
		if String(_role.get(sq, "")) == "line" and not _turned.has(sq) and not wall_archers.has(sq):
			donors.append(sq)
	if donors.is_empty() or n <= 0:
		return out
	if _builders_sq == null:
		_builders_sq = _squad(WarSquad.SIDE_OURS, WarUnits.F1, 0, "", _anchors.line, "builders")
		_builders_sq.stationed = true  # (set down: no dress, no path, no fight orders: the site sends them)
	var k := 0
	var dry := 0
	while out.size() < n and dry < donors.size():
		var sq := donors[k % donors.size()]
		k += 1
		var best: Person = null
		var best_v := -INF
		if sq.alive() >= 4:
			for q in sq.members():
				if is_instance_valid(q) and q.is_alive() and not sq.named.has(q) and not q.held_by_god() and not q.whisper_held() and sq.role_of(q) == "":
					var v: float = (_anchors.line - q.ground_pos).dot(_anchors.facing)  # the rearmost
					if v > best_v + 0.0001:
						best_v = v
						best = q
		if best == null:
			dry += 1
			continue
		dry = 0
		var post := best.anchor
		var slot := sq.slot_index(best)
		if sq.hand_figure(best, _builders_sq):
			best.speed_cap = INF
			best.leash = {}
			var own: float = (_builder_pace[best.get_instance_id()] as Dictionary).pace if _builder_pace.has(best.get_instance_id()) else best.pace  # (a builder a cancelled site gave back is still hurrying home: his own pace is the one kept, never the hurried one)
			_builder_pace[best.get_instance_id()] = {"p": best, "pace": own}
			best.pace = own * WarWorksSite.BUILD_PACE  # they hurry with their loads
			best.refresh_pace()
			_builder_slot[best.get_instance_id()] = slot
			out.append({"p": best, "sq": sq, "post": post})
	if out.size() < n:
		out.append_array(_builders_from_ranks(n - out.size(), donors))
	return out


## Crusade War 4 (I1): the line could not spare `n` more builders: they come out of the ranks of F1's line squads, the rearmost first and the squads in turn. Each wakes for the work (Wake.WORK),
## keeps his place in the ranks while he works for the builders' squad, and goes back to it when the work is done (builder_return); his post is that place.
func _builders_from_ranks(n: int, donors: Array[WarSquad]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var pool: Array[WarSquad] = []
	for sq in donors:
		if sq.unit() == WarUnits.F1 and sq.ranks != null and war_host != null:
			pool.append(sq)
	var k := 0
	var dry := 0
	while out.size() < n and dry < pool.size():
		var sq := pool[k % pool.size()]
		k += 1
		var i := -1
		var best_v := -INF
		for j in sq.ranks.size():
			if sq.ranks.is_living(j) and sq.ranks.loose[j] == 0 and sq.ranks.state[j] == WarRanks.State.IN_RANK:
				var v: float = (_anchors.line - sq.rank_world(j)).dot(_anchors.facing)  # the rearmost
				if v > best_v + 0.0001:
					best_v = v
					i = j
		var p: Person = wake_rank(sq, i, WarSquad.Wake.WORK) if i >= 0 else null
		if p == null:
			dry += 1
			continue
		var post := sq.rank_world(i)
		if not _lend_builder(sq, p, i):
			dry += 1
			continue
		dry = 0
		p.speed_cap = INF
		p.leash = {}
		var id := p.get_instance_id()
		_builder_rank[id] = {"p": p, "sq": sq, "i": i}
		_builder_pace[id] = {"p": p, "pace": p.pace}
		p.pace *= WarWorksSite.BUILD_PACE  # they hurry with their loads
		p.refresh_pace()
		out.append({"p": p, "sq": sq, "post": post})
	return out


## `p`, just woken out of rank `i` of `sq`, goes over to the builders. When he cannot (his squad will not hand him on, or he holds another place than `i`), he is a rank again at once:
## never a man awake and out of the ranks for nothing (I1 fix round 1).
func _lend_builder(sq: WarSquad, p: Person, i: int) -> bool:
	var j := sq.lend_out(p, _builders_sq)
	if j == i:
		return true
	if j >= 0:
		sq.take_back_out(p, _builders_sq, j, WarSquad.Wake.WORK)
	if war_host != null:
		war_host.sleep(sq, p)
	return false


## Builder `p` walks (hurried: he carries his work) to `g`.
func builder_go(p: Person, g: Vector2) -> void:
	if is_instance_valid(p):
		p.send_to_post(g, false, true)


## Builder `p` goes back to squad `sq` (or the first line squad that still stands) and his squad sends him to his place.
func builder_return(p: Person, sq: WarSquad, post: Vector2) -> void:
	_builder_back(p, sq, post)


func _builder_back(p: Person, sq: WarSquad, post := Vector2.INF) -> void:
	if not is_instance_valid(p) or _builders_sq == null:
		return
	var lent: Variant = _builder_rank.get(p.get_instance_id())
	if lent != null:
		_builder_rank.erase(p.get_instance_id())
		var home: WarSquad = (lent as Dictionary).sq if is_instance_valid((lent as Dictionary).sq) else null
		if home != null and ours.has(home) and not _turned.has(home) and home.take_back_out(p, _builders_sq, int((lent as Dictionary).i), WarSquad.Wake.WORK):
			p.stand_face = Vector2.INF
			return  # (back to his own place in the ranks: his squad walks him there and he falls in)
		if home != null:
			home.give_up_place(int((lent as Dictionary).i))  # (his place is no more: he joins a squad of the line as one of its fighters, below)
	var to := sq
	if to == null or not ours.has(to) or to.alive() == 0 or _turned.has(to):
		to = null
		for q in ours:
			if String(_role.get(q, "")) == "line" and q.alive() > 0 and not _turned.has(q):
				to = q
				break
	if to == null:
		for q in ours:  # (no line squad stands: a gate or reserve squad of ours takes him in; never the Prophet's, a crew's or the knights')
			if q != _builders_sq and q.alive() > 0 and not _turned.has(q) and not wall_archers.has(q) and String(_role.get(q, "")) in ["line", "gate", "reserve"]:
				to = q
				break
	if to == null:
		_builder_slot.erase(p.get_instance_id())
		_builders_sq.release_figures([p])  # (none left to take him: he leaves quietly and stands where he is)
		return
	p.stand_face = Vector2.INF
	var slot: int = int(_builder_slot.get(p.get_instance_id(), -1)) if to == sq and elapsed <= 0.0 else -1  # (before the clock runs the squad has not dressed again: he is back in his own slot, at his post)
	_builder_slot.erase(p.get_instance_id())
	if elapsed <= 0.0 and to == sq and post != Vector2.INF:
		p.send_to_post(post, false, false)
	_builders_sq.hand_figure(p, to, slot)


## How many of Halcyon's men stand within `r` of `at`: the figures (none inside a building) and the ranks, read without waking anybody (Crusade War 4, I1: D3 counted the figures, and its read
## woke every rank it passed).
func halcyon_near(at: Vector2, r: float) -> int:
	if crowd == null or crowd._field == null:
		return 0
	var ef := crowd._field as EnemyField
	var n := 0
	for e in ef.fighters_in_radius(at, r):
		var p := e as Person
		if p != null and p.side == WarSquad.SIDE_HALCYON and p.is_alive() and not p.inside:
			n += 1
	for host in ef.rank_hosts:
		n += host.count_in_radius(at, r, WarSquad.SIDE_HALCYON)
	return n


## The nearest living wall archer looses one fire arrow at `spot`, flying `flight` seconds. False when no archer is left.
func loose_fire_arrow(spot: Vector2, flight: float) -> bool:
	var best: Person = null
	var best_d := INF
	for sq in wall_archers:
		for p in sq.members():
			if is_instance_valid(p) and p.is_alive() and not p.inside:
				var dd := p.ground_pos.distance_to(spot)
				if dd < best_d:
					best_d = dd
					best = p
	if best == null:
		return false
	if shots != null:
		shots.add(best.ground_pos, spot, WarShots.Kind.FIRE, flight, WarWallWalk.deck_h(best.ground_pos.y) if WarWallWalk.on_walk(best.ground_pos) else 0.0, 0.0)
	cue.emit(WarSound.FIRE_ARROW, best.ground_pos)
	return true


## A fire arrow comes down on `spot`: any oil there catches, with a cast serial of its own (F5: never -1, so the Champion and the engines take one blow however long it burns).
func fire_arrow_lands(spot: Vector2) -> void:
	if works == null:
		return
	var any := false
	for u in works.unlit_spots():
		any = any or u.distance_to(spot) <= WarWorks.OIL_LIGHT_R
	if not any:
		return  # (a god's cast got there first: nothing to light, no serial taken)
	if elapsed != _volley_at or _volley_no <= 0:
		_cast_no += 1  # (a new volley: a serial of its own)
		_volley_no = _cast_no
		_volley_at = elapsed
	if not works.light_near(spot, _volley_no).is_empty():  # (the arrows of one volley land in one step and share the serial: a Champion in two overlapping patches is one wound)
		cue.emit(WarSound.OIL_LIT, spot)


## A sound of the works (the builders' knock) at `at`.
func works_cue(kind: StringName, at: Vector2) -> void:
	cue.emit(kind, at)


## A banner of the works (the half-built ones).
func works_told(text: String) -> void:
	_banner(text)
