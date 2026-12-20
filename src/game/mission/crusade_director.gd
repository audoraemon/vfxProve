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
## Crusade War 3 (Task 8): the ids of the named veterans who fell (once each), who stands where (id -> Person), and the ledger our squads share so a foe is credited once.
var _named_fell: Array[int] = []
var _named_at := {}
var _kill_ledger := {}
var _banners_taken := 0
var _oil_heat := {}
var _paid := 0
var _bolt_men := {}
## Crusade War 3 (CW3-16 to CW3-23): our archers on the wall walk in two perched squads (north, south of the gate), each figure's slot on it, the figures gliding along it to a new slot
## (figure -> slot), when each figure of the deck melee may strike again, whether the tower's give-way has been called, whether the catapult's turn on the wall was told, and the mounted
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
	morale.setup(muster.host, muster.crusade)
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
	_anchors = WarDeploy.anchors(field, "gate")  # the host stands at the gate until a deploy says otherwise (Mission applies the player's choice before the clock)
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


## Mission calls `_unhook_collapse()` (the base's own listener) just before this, at every start and every next night: teardown() does not call super.
func teardown() -> void:
	if crowd != null and is_instance_valid(crowd):
		crowd.flee_rule = Callable()
		if crowd.remains != null:
			crowd.remains.material = null
		if _killed_hooked and is_instance_valid(crowd._field) and crowd._field.enemy_killed.is_connected(_on_killed):
			crowd._field.enemy_killed.disconnect(_on_killed)
	_killed_hooked = false
	if is_instance_valid(ram):
		if is_instance_valid(crowd) and is_instance_valid(crowd._field):
			crowd._field.remove(ram)
		if ram.is_inside_tree():
			ram.queue_free()
		else:
			ram.free()
	ram = null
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
	_line_broken.clear()
	_escorts.clear()
	_held.clear()
	_rear_cache.clear()
	_rear_at = -1.0
	_hunted.clear()
	_quarry_named.clear()
	_named_at.clear()
	_named_fell.clear()
	_kill_ledger.clear()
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


func _squad(side: int, unit: String, n: int, role: String, at: Vector2, kind: String) -> WarSquad:
	var tint := Color("e8d9a0") if side == WarSquad.SIDE_HALCYON else WarPalette.god_colour()
	var sq := WarSquad.make(self, side, _spec(unit, n, role, tint), at, halcyon.size() + ours.size(), marks, _seeds)
	_role[sq] = kind
	(halcyon if side == WarSquad.SIDE_HALCYON else ours).append(sq)
	for p in sq.members():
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
	if side == WarSquad.SIDE_OURS:
		sq.blow_cut = _crest_edge
	if side == WarSquad.SIDE_HALCYON:
		sq.extra_aura = _aura_halcyon
		sq.blow_cut = _cut_halcyon
		if unit == WarUnits.H3:
			for p in sq.members():
				_bolt_men[p] = true
			sq.prefer = _prefer_crossbow
		elif unit == WarUnits.H4 or unit == WarUnits.H10:
			for p in sq.members():
				_mounted[p] = true
	else:
		sq.extra_aura = _aura_ours
		for p in sq.members():
			p.deathless = Callable(self, "spares_from_god")  # the god's own casts never kill our host (CW-W8); a crusader's blade (frenzy) still does
			p.deathless_all = true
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
	return sq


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
				sq = _squad(WarSquad.SIDE_HALCYON, unit, n, "", camp_at, kind)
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
				sq = _squad(WarSquad.SIDE_HALCYON, unit, n, "", field.knight_line()[0], kind)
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
				sq = _squad(WarSquad.SIDE_OURS, unit, n, "", at, kind)
				sq.order(WarSquad.Order.HOLD, at)
			"shoot":
				continue  # CW3-16: every archer stands on the wall walk, spawned together below
			"charge":
				var halves: Array[int] = []
				halves.append(n - n / 2 if n >= 4 else n)
				if n >= 4:
					halves.append(n / 2)
				for half in halves:
					var post := WarDeploy.flank_post(_anchors, flank_i % 2, flank_i / 2)
					var guard := _squad(WarSquad.SIDE_OURS, unit, half, "", post, kind)
					guard.order(WarSquad.Order.HOLD, post)
					_ours_plan.append({"sq": guard, "kind": kind, "row": "", "k": flank_i, "total": 0})
					made[i] = guard
					flank_i += 1
				continue
			"gate":
				var at: Vector2 = _anchors.veterans  # the veterans are the centre of the line's front rank (CW3-9)
				sq = _squad(WarSquad.SIDE_OURS, unit, n, "", at, kind)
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
		sq.named[p] = int(v.get("id", 0))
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
		if _turned.has(sq) or String(_role.get(sq, "")) == "prophet":
			continue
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
	_wall_slot[p] = slot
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
		n += sq.alive()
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
		if host.alive() == 0:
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


## Squads of `wave` start their road (0: the vanguard at 0:00, 1: the second wave).
func _start_wave(wave: int) -> void:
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
		_go_at[mover] = elapsed + (BATTALION_STAGGER if mover is WarBattalion else WAVE_STAGGER) * float(k)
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
		if not bool(r.live) or sq.alive() == 0:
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
		return _front_point(CONTACT_GAP, mover.centre() if is_instance_valid(mover) and mover.alive() > 0 else Vector2(_anchors.line))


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
		if String(_role[sq]) == "guard" and sq.alive() > 0:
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
		if String(_role[sq]) != role or sq.alive() == 0 or _escorts.has(sq):
			continue
		var mover: Variant = _mover(sq)
		if mover is WarBattalion and (mover as WarBattalion).members()[0] != sq:
			continue
		if not _routes.has(mover) or bool(_routes[mover].get("live", false)):
			continue
		movers.append(mover)
		break
	if movers.is_empty():
		return
	var mover: Variant = movers[0]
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
		if sq.alive() > 0 and not _turned.has(sq):
			sq.order(WarSquad.Order.CHARGE, _front_point(CONTACT_GAP, sq.centre()))
			_press_after(sq, String(_role[sq]), _front_point(CONTACT_GAP, sq.centre()))


## The Siege-master's wait ends (CW3-35): an engine struck, or SIEGE_WAIT passed since the first mover halted. Every halted mover goes on at our line and every later one goes straight to contact.
func _siege_release(by_engine: bool) -> void:
	if _siege_done or not bool(_plan.siege_hold):
		return
	_siege_done = true
	for mover: Variant in _held.keys():
		if is_instance_valid(mover) and mover.alive() > 0:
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
				if not is_instance_valid(mover) or mover.alive() == 0 or bool(_routes[mover].get("live", false)):
					continue
				var left: float = float(_go_at[mover]) - elapsed if _go_at.has(mover) else _second_at - elapsed
				if left > 0.0 and left <= EARLY_TAG_SECONDS:
					out.append(MapTag.place(mover.lead(), LegendPanel.DANGER, TAG_EARLY % ceili(left), 0.0, true))
		WarCommander.SIEGE:
			for sq: WarSquad in _escorts.keys():
				if sq.alive() > 0:
					out.append(MapTag.place(sq.lead(), LegendPanel.DANGER, TAG_ESCORT, 0.0, true))
			if _siege_clock >= 0.0 and not _siege_done:
				var left := ceili(WarCommander.SIEGE_WAIT - (elapsed - _siege_clock))
				for mover: Variant in _held.keys():
					if is_instance_valid(mover) and mover.alive() > 0:
						out.append(MapTag.place(mover.lead(), LegendPanel.DANGER, TAG_SIEGE_HOLDS % maxi(left, 1), 0.0, true))
		WarCommander.HUNTER:
			var words := _quarry_words()
			if words == "":
				return
			for sq in halcyon:
				if sq.alive() > 0 and _hunting(sq) and _on_the_field(sq):
					out.append(MapTag.place(sq.lead(), LegendPanel.DANGER, TAG_HUNTERS % words, 0.0, true))


# --- the wall walk: the archers' glide, the deck melee ---------------------------------------------------------------------------------

## Each frame the figures giving way glide along the walk at DECK_PACE, their walk clip shown (CW3-17, CW3-24).
func _wall_step(delta: float) -> void:
	if _gliding.is_empty():
		return
	for k in _gliding.keys():
		if not is_instance_valid(k) or not (k as Person).is_alive():
			_gliding.erase(k)
			continue
		var p: Person = k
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


## CW3-20: every archer whose slot lies within GIVE_WAY of `dock` (or on the load's places) glides to the nearest free slot toward the gate (WarWallWalk.give_way).
func _give_way(dock: Vector2) -> void:
	var taken: Array[Vector2] = []
	var who := {}  # slot -> the archer on it
	for sq in wall_archers:
		for p in sq.members():
			if _wall_slot.has(p):
				var slot: Vector2 = _wall_slot[p]
				taken.append(slot)
				who[slot] = p
	var moves := WarWallWalk.give_way(taken, dock)
	for old: Vector2 in moves:
		var p: Person = who[old]
		var to: Vector2 = moves[old]
		_wall_slot[p] = to
		_gliding[p] = to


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
	if _wall_slot.has(q):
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
			if host != null and halcyon.has(host) and String(_role[host]) != "champion" and String(_role[host]) != "guard":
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
	var n := sq.alive()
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
	for sq in ours:
		for q in sq.members():
			if q.ground_pos.distance_to(p.ground_pos) <= GOD_NEAR:
				morale.god_kill_near_host()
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


## One look at the field a quarter second apart: the fallen into morale, the fled, the Champion's reach, whispers.
func _look(dt: float) -> void:
	_work_effects(dt)
	var deaths := 0
	var fighting := 0
	for sq in halcyon:
		for f in sq.take_fallen():
			deaths += 1
			morale.crusader_died()
			match String(f.role):
				"bearer":
					_banners_taken += 1  # a bearer felled is a banner taken, if the crusade is won (CW2-14)
					morale.bearer_fell()
					cue.emit(WarSound.BEARER, sq.lead())
				"priest":
					morale.priest_fell()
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
		if not is_instance_valid(mover) or mover.alive() == 0:
			_press_to.erase(mover)
			continue
		var to: Vector2 = _press_to[mover]
		if mover.lead().distance_to(to) <= 0.6:
			mover.order(WarSquad.Order.PRESS, to)
			_press_to.erase(mover)


## A member of our line that breaks (CW-L5, half its living fled) is a visible event (CW3-7): the banner names where it broke, a cue and a shake; a rallied member comes back to stand behind the
## line's nearer end as a plain squad (no rejoin, CW2-2).
func _line_look() -> void:
	for sq in ours:
		if not sq.hold_line or _turned.has(sq):
			continue
		if sq.broken():
			if not _line_broken.has(sq) and sq.alive() > 0:
				_line_broken[sq] = true
				_banner(BANNER_LINE_BREAKS % String(LINE_PLACES.get(sq.place_in_block(), "IN THE CENTRE")))
				cue.emit(WarSound.LINE_BREAKS, sq.centre())
		elif _line_broken.has(sq):
			_line_broken.erase(sq)
			if sq.alive() > 0 and not sq.in_battalion():
				sq.order(WarSquad.Order.HOLD, _line_end(sq.centre()))


## CW-P20, the late push: when nothing has been engaged for PUSH_AFTER seconds (a standoff, a ram that stands, a wave halted short) Halcyon's holding and riding
## squads and the Champion close on our line, so the battle never sits still while Halcyon has unbroken squads. Wave pressure, no number changed.
func _push() -> void:
	var after := float(_plan.push_after)
	if elapsed < _second_at or elapsed - _last_engage < after or elapsed - _last_push < after:
		return
	_last_push = elapsed
	for sq in ours:  # CW-W9c: a turned squad charges the nearest of Halcyon's with our line
		if _turned.has(sq) and sq.alive() > 0 and sq != _cat_crew:  # (a turned catapult crew keeps working it, for us)
			sq.order(WarSquad.Order.CHARGE, _nearest_squad_of(sq))
	for sq in halcyon:
		if sq.alive() == 0:
			continue
		match String(_role[sq]):
			"hold", "line", "vanguard", "flank", "champion":
				if String(_role[sq]) == "flank" and elapsed < KNIGHTS_AT:
					continue  # the knights ride with wave 3, never from camp before it
				var mover: Variant = _mover(sq)
				if _routes.has(mover) and not bool(_routes[mover].get("live", false)):
					continue  # still in its camp waiting for its wave
				if _escorts.has(sq) or _held.has(mover):
					continue  # CW3-35: an escort walks with its engine, a halted mover waits for the siege's release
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
			if sq.alive() == 0 or (sq.centre() - _anchors.line).dot(_anchors.facing) > BRAWL_REACH:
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


## The bench's view: the middle of every living figure and how many there are (the bench times the frames with the camera on the fight).
func bench_focus() -> Dictionary:
	var sum := Vector2.ZERO
	var n := 0
	for k: Variant in _fig.keys():
		if is_instance_valid(k) and (k as Person).is_alive():
			sum += (k as Person).ground_pos
			n += 1
	return {"at": sum / maxf(n, 1.0), "n": n}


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
			n += sq.alive()
	return n


func report() -> Dictionary:
	return {"crusade": {"won": phase == Phase.WON, "survivors": survivors(), "reason": _reason, "town": muster.town if muster != null else "",
		"host": muster.host if muster != null else 0, "crusaders": muster.crusade if muster != null else 0, "our_morale": int(morale.ours),
		"their_morale": int(morale.theirs), "fallen": _fallen_ours, "banners": _banners_taken if phase == Phase.WON else 0,
		"deploy": {"at": String(_deploy.at), "works": (_deploy.works as Dictionary).duplicate(), "price": _paid},
		"level": muster.level if muster != null else 1, "tools": Array(muster.tools) if muster != null else [],
		"champion": muster.champion if muster != null and muster.champion >= 0 else WarScenes.champion_index(field),
		"champion_felled": _champ_down or (champion != null and not (is_instance_valid(champion) and champion.is_alive())),
		"kills": kills_report(), "named_fell": named_fell()}}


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


func embered(at: Vector2) -> bool:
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
	_commander_tags(out)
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
		"gate": _gate, "gate_max": WarRam.GATE_BLOWS, "ours_n": living(ours), "theirs_n": living(halcyon),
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
		n += sq.alive()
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


# --- the deploy (Crusade War 2: the panel's side is Task 7's, the choice's effect on the field is here) ------------------------------------------------------

var _deploy := WarDeploy.DEFAULT.duplicate(true)


## The crusade opens with a deploy for a player's run (Mission skips it for a scripted one and for one with no god slot).
func wants_deploy() -> bool:
	return true


## What the panel offers (CrusadeDeploy.options_for's keys, and the positions with their words, the works with their prices and the banners on the walls). `believers`
## stays -1 (Mission fills it with the carried believers, so the panel can say what each fallen costs).
func deploy_options() -> Dictionary:
	var o := CrusadeDeploy.options_for(rules.mission, -1)
	var positions: Array[Dictionary] = []
	for at: String in WarDeploy.AT:
		positions.append({"at": at, "words": WarDeploy.words(at)})
	o["positions"] = positions
	o["works"] = WarDeploy.WORKS
	o["veteran_cap"] = o.get("vet_cap", 0)
	o["banners"] = int(o.get("trophies", 0))
	o["town_percent"] = -1
	return o


## The player's choice (WarDeploy.valid clamps it), applied any number of times before the clock: the last stands. Our blocks are placed (never walked) at the position's
## anchors, Halcyon's host is told where to meet them, the works are laid; once the clock has run it is refused.
func apply_deploy(d: Dictionary) -> void:
	if elapsed > 0.0 or phase != Phase.BATTLE or field == null:
		return
	_deploy = WarDeploy.valid(d)
	if String(_deploy.at) != String(_anchors.at):
		_stand_at(String(_deploy.at))
	_lay_works()


## The Faith the works cost this night, told by Mission when the clock starts (0 for a run that pays nothing): the report's deploy price.
func deploy_paid(price: int) -> void:
	_paid = price


## The works could not be paid when the clock started: the position stands, no work is laid and the report's price is 0 (apply_deploy is still open at the clock's first moment).
func refuse_works() -> void:
	apply_deploy({"at": _deploy.at, "works": {}})
	_paid = 0


func deploy() -> Dictionary:
	return _deploy


func deploy_ghosts() -> Array:
	return CrusadeDeploy.ghosts_for(field, _deploy)


## Our host stands at position `at`: every squad of ours but the archers (they stay on the wall walk) is placed on its row there and faces the foe, and Halcyon's routes end at the
## position's front (a host not yet on the road).
func _stand_at(at: String) -> void:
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
	for sq in wall_archers:  # (the archers never move: they are on the wall at every position, CW3-16)
		sq.set_reach_bonus(float(_perks.get("wall_reach", 0.0)))
	for r: Dictionary in _routes.values():
		if r.has("ts"):
			r.to = _route_to(r)
			r.pts = _route_pts(r)


## The works of the deploy laid on the field (the old ones taken up); none for a deploy that buys none.
func _lay_works() -> void:
	if is_instance_valid(works):
		if works.is_inside_tree():
			works.get_parent().remove_child(works)
		works.free()
	works = null
	if (_deploy.works as Dictionary).is_empty():
		return
	works = WarWorks.new().setup(field, _deploy)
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
			inside[e] = true
			var heat := float(_oil_heat.get(e, 0.0)) + dt
			if p != null and not _oil_heat.has(e):
				p.panic(patch.at, float(patch.r) + GroundFire.THREAT_PAD, &"fire", false)
			if p != null:
				p.scorched_left = GroundFire.SCORCH_SHOW
			if heat >= GroundFire.BURN_KILL - 0.001:
				heat = 0.0
				crowd._field.kill(e, &"fire", patch.at)
			_oil_heat[e] = heat
	_cast_no = saved
	for e in _oil_heat.keys():
		if not inside.has(e):
			_oil_heat.erase(e)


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
			shots.add(from, to, WarShots.Kind.STONE, flight, 0.0, WarWallWalk.deck_h(to.y) if WarWallWalk.on_walk(to) else 0.0))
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
		if (kind == "line" or kind == "hold") and sq.alive() > 0:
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
	var from: Vector2 = riders.centre() if riders != null and riders.alive() > 0 else _anchors.line
	var end := _line_end_goal(from)
	if end != Vector2.INF:
		return end
	var best := Vector2(_anchors.line)
	var best_d := INF
	for sq in ours:
		if sq.alive() > 0 and not wall_archers.has(sq):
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
		if sq.alive() == 0 or seen.has(sq):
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
			n += g.alive()
			sum += g.centre() * float(g.alive())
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
					if not p.inside and WarWallWalk.on_walk(p.ground_pos) and p.ground_pos.distance_to(at) <= r:
						_weapon_blow = true
						p.hurt(hurt, null)
						_weapon_blow = false
		return
	var turned_arm := is_instance_valid(catapult) and catapult.turned
	for sq in (halcyon if turned_arm else ours):
		for p in sq.members():
			if not p.inside and p.ground_pos.distance_to(at) <= r:
				_weapon_blow = true
				p.hurt(hurt * (float(_perks.crest_cover) if not turned_arm and _perks.has("crest_cover") and field.hill().has_point(p.ground_pos) else 1.0), null)
				_weapon_blow = false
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
