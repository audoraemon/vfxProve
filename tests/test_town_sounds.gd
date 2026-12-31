extends RefCounted
## The living town (TownSounds, docs/superpowers/specs/2027-01-01-living-town-sound.md): the water, the mills, people at work and the farm animals are heard
## from where they are, at the frame the picture strikes, softer and never gone in a panic, and nothing sounds in FLOW, --capture and headless runs
## (the suite turns it on and puts it back).

const Reg := preload("res://tests/test_house_registry.gd")
const DT := 1.0 / 30.0


## Counts what sounded: cue -> [ground points].
class Ear extends RefCounted:
	var heard := {}

	func hear(cue: StringName, at: Vector2) -> void:
		if not heard.has(cue):
			heard[cue] = []
		heard[cue].append(at)

	func times(cue: StringName) -> int:
		return heard.get(cue, []).size()


static func run(t) -> void:
	var was := TownSounds.on
	var mood := [TownMood.heard_mood, TownMood.heard_after, TownMood.heard_grim]
	t.check(not was, "a headless run is silent by default")
	TownMood.heard_mood = 0.0
	TownMood.heard_after = 0.0
	_catalog(t)
	_numbers(t)
	_seasons(t)
	_work_rows(t)
	_town(t)
	TownSounds.on = was
	TownMood.heard_mood = mood[0]
	TownMood.heard_after = mood[1]
	TownMood.heard_grim = mood[2]


static func _catalog(t) -> void:
	var cues: Array = [&"oar_stroke", &"duck_dabble", &"duck_flush", &"herd_bolt", &"flock_bolt"]
	for row: Array in TownSounds.WORK:
		cues.append(row[3])
	cues.append_array(TownSounds.CALLS.keys())
	for cue: StringName in cues:
		t.check(Sfx.CATALOG.has(cue) and not Sfx.CATALOG[cue].get("loop", false) and Sfx.paths_for(cue).size() >= 2, "%s is in the catalog, in more than one take" % cue)
	for cue: StringName in TownSounds.LOOPS:
		t.check(Sfx.CATALOG.has(cue) and Sfx.CATALOG[cue].get("loop", false), "%s is in the catalog and loops" % cue)
		t.check(Sfx.load_stream(cue).get_length() >= 8.0, "%s is long enough not to be heard going round" % cue)


static func _numbers(t) -> void:
	t.check(TownSounds.zoom_db(TownSounds.ZOOM_EVEN) == 0.0 and TownSounds.zoom_db(0.85) < -2.0 and TownSounds.zoom_db(2.4) > 2.0, "nearer is louder")
	t.check(TownSounds.zoom_db(0.1) == TownSounds.ZOOM_DB.x and TownSounds.zoom_db(9.0) == TownSounds.ZOOM_DB.y, "within bounds")
	t.check(TownSounds.hush(0.0, 0.0, 0.0) == 1.0, "a calm town hears all its water")
	var least := TownSounds.hush(1.0, 3.0, 1.0)
	t.check(least > 0.05 and least < 0.3, "the worst night leaves a little of it (%.2f)" % least)
	t.check(TownSounds.hush(1.0, 0.0, 0.0) < TownSounds.hush(0.4, 0.0, 0.0) and TownSounds.hush(0.0, 3.0, 0.0) < 1.0 and TownSounds.hush(0.0, 0.0, 1.0) < 1.0,
		"a panic, a dark mood and the aftermath each take it down")
	t.check(TownSounds.calm(0.0, 0.0, 0.0) and not TownSounds.calm(0.6, 0.0, 0.0) and not TownSounds.calm(0.0, 2.0, 0.0) and not TownSounds.calm(0.0, 0.0, 0.2),
		"no animal calls at ease in a frightened, dark or ruined town")
	t.check(TownSounds.gap(&"rooster_crow", false, TownHour.DAWN).y < TownSounds.gap(&"rooster_crow", false, TownHour.NOON).x, "the cock crows at dawn, and seldom after")
	t.check(TownSounds.gap(&"rooster_crow", true, TownHour.NOON) == Vector2.ZERO and TownSounds.gap(&"hen_cluck", true, TownHour.NOON) == Vector2.ZERO, "and the hens sleep")
	var was := TownSeason.now
	TownSeason.now = TownSeason.SUMMER
	var near := TownSounds.bus_of(0.4)
	TownSeason.now = TownSeason.WINTER
	t.check(near == Sfx.BUS and TownSounds.bus_of(0.4) == Sfx.BUS_MID, "the snow takes the edge off a sound sooner")
	TownSeason.now = was


static func _seasons(t) -> void:
	var summer := Ambience.targets(false, 0.0, 0.0)
	var autumn := Ambience.targets(false, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, TownSeason.AUTUMN)
	var winter := Ambience.targets(false, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, TownSeason.WINTER)
	t.check(summer.amb_autumn == 0.0 and summer.amb_winter == 0.0 and summer.amb_day == 1.0, "a summer's day is as it was")
	t.check(autumn.amb_autumn == 1.0 and autumn.amb_winter == 0.0 and autumn.amb_day == 1.0, "leaves blow over an autumn day")
	t.check(winter.amb_winter == 1.0 and winter.amb_autumn == 0.0 and winter.amb_day == Ambience.WINTER_LEFT, "a soft wind over the snow, and the summer's birds gone")
	var night := Ambience.targets(true, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, TownSeason.WINTER)
	t.check(night.amb_night == Ambience.WINTER_LEFT and night.amb_winter == 1.0 and night.amb_day == 0.0, "and its crickets by night")
	t.check(Ambience.targets(false, 1.0, 0.0, 0.0, 3.0, 0.0, 0.0, TownSeason.WINTER).amb_winter < 0.3, "the wind gives way as the day's bed does")
	t.check(Ambience.BIRDS_LEFT.size() == 3 and Ambience.BIRDS_LEFT[TownSeason.SUMMER] == 1.0 and Ambience.BIRDS_LEFT[TownSeason.WINTER] < Ambience.BIRDS_LEFT[TownSeason.AUTUMN], "fewer birds as the year goes")


static func _work_rows(t) -> void:
	for row: Array in TownSounds.WORK:
		var anim := PeopleArt.ANIMS.find(row[0])
		var design: String = row[1] if row[1] != "" else "resident_a"
		t.check(anim >= 0 and PeopleArt.has(design) and int(row[2]) < PeopleArt.frame_count(design, row[0], 0), "%s of %s has the frame its tool strikes in" % [row[0], design])
		t.check(TownSounds.work_of(design + "#red", anim) == row, "in any dye")
	t.check(TownSounds.work_of("craft_b", PeopleArt.ANIMS.find(&"trade")).is_empty(), "a potter makes no blow")
	t.check(TownSounds.work_of("craft_a", 0).is_empty(), "nor a smith at rest")


static func _town(t) -> void:
	var w := Reg._world(Town.Look.DAY)
	var town: Town = w.town
	var crowd: Crowd = w.crowd
	var sounds: TownSounds = null
	for n in town._look_nodes:
		if n is TownSounds:
			sounds = n
	t.check(sounds != null, "a DAY town has its sounds")
	if sounds == null:
		Reg._done(w)
		return
	sounds.step(0.5)
	t.check(sounds._voices.is_empty(), "silent: it makes no player")
	# The herds and the boats live in the y-sorted world, which this small town has none of yet.
	(w.env as EnvironmentField).world_parent = w.world
	town._add_herds(crowd)
	town._add_river(crowd)
	TownSounds.on = true
	var ear := Ear.new()
	sounds.sounded.connect(ear.hear)
	sounds._rng.seed = 7
	_loops(t, sounds, crowd)
	_people(t, sounds, crowd, ear)
	_boats(t, sounds, town, ear)
	_animals(t, sounds, town, ear)
	TownSounds.on = false
	sounds.step(DT)
	t.check(sounds.want_of(&"river_loop") == 0.0, "turned off, it stops")
	Reg._done(w)
	t.check(not is_instance_valid(sounds), "and it goes with the town")


## `secs` of the town heard from ground point `g`.
static func _hear(sounds: TownSounds, g: Vector2, secs: float, zoom := 1.3) -> void:
	for i in int(secs / DT):
		sounds.hear(DT, Iso.ground_to_screen(g), 560.0, zoom)


static func _loops(t, sounds: TownSounds, crowd: Crowd) -> void:
	var river := City.current().landmark(&"river")
	var bank := Vector2(8.0, river.position.y)
	_hear(sounds, bank, 0.5)
	t.check(sounds.want_of(&"river_loop") == 1.0, "the river is heard from its bank")
	var at := Vector2.INF
	for v in sounds._voices:
		if v.cue == &"river_loop":
			at = v.at
	t.check(at.distance_to(Iso.ground_to_screen(bank)) < 40.0, "at the point of it that is nearest")
	t.check(sounds.want_of(&"fall_loop") == 0.0, "and the fall, far up the map, is not")
	var b := City.current().landmark(&"river_west")
	_hear(sounds, b.position + Vector2(1.0, 1.0), 0.5)
	t.check(sounds.want_of(&"fall_loop") == 1.0, "the fall is heard where it falls")
	for cue: StringName in [&"watermill_loop", &"windmill_loop"]:
		var mill := City.current().landmark(&"watermill" if cue == &"watermill_loop" else &"windmill")
		_hear(sounds, mill.get_center(), 0.5)
		t.check(sounds.want_of(cue) == 1.0, "%s turns where it stands" % cue)
	var fountain: Structure = null
	for s in crowd._env.structures():
		if s.kind == Structure.Kind.FOUNTAIN and s.art_tag != &"well":
			fountain = s
	t.check(fountain != null, "the town has a fountain")
	if fountain != null:
		_hear(sounds, fountain.center(), 0.5)
		var own := str(fountain.get_instance_id())
		t.check(own in sounds.following(&"fountain_loop"), "a fountain plays")
		fountain.destroyed = true
		_hear(sounds, fountain.center(), 0.5)
		t.check(not own in sounds.following(&"fountain_loop"), "and a broken one is still")
		fountain.destroyed = false
	var falling := TownAir.falling
	TownAir.falling = 0.0
	_hear(sounds, Vector2.ZERO, 0.5)
	t.check(sounds.want_of(&"rain_roof") == 0.0 and sounds.want_of(&"rain_river") == 0.0, "no rain, no drops")
	TownAir.falling = 1.0
	_hear(sounds, City.current().town().get_center(), 0.5)
	t.check(sounds.want_of(&"rain_roof") == 1.0, "rain is heard on the roofs in the town")
	_hear(sounds, bank, 0.5)
	t.check(sounds.want_of(&"rain_river") == 1.0, "and on the river by its bank")
	TownAir.falling = falling


## A smith at his anvil: a blow each time his hammer comes down, and none from one who runs.
static func _people(t, sounds: TownSounds, crowd: Crowd, ear: Ear) -> void:
	var smith: Person = null
	var trade := PeopleArt.ANIMS.find(&"trade")
	for p in crowd.citizens:
		if p.is_alive() and p.design_worn().begins_with("craft_a"):
			smith = p
			break
	t.check(smith != null, "the town has a smith")
	if smith == null:
		return
	var was_kept := smith.kept
	smith.kept = true
	smith.inside = false
	smith.visible = true
	smith.mind = Person.Mind.CALM
	smith.act_on(trade)
	var g := smith.ground_pos
	_hear(sounds, g, 0.4)
	var before := ear.times(&"anvil_hit")
	var blows := 0
	var last := -1
	var n := PeopleArt.frame_count(smith.design_worn(), &"trade", 0)
	for i in 180:
		smith._life_t += DT
		var code := smith._sprite_pose_code()
		var frame := (code >> 7) % n if (code >> 2 & 31) == trade else -1
		if frame == 4 and last != 4:
			blows += 1
		last = frame
		sounds.hear(DT, Iso.ground_to_screen(g), 560.0, 1.3)
	var heard := ear.times(&"anvil_hit") - before
	t.check(blows == 5 and heard == blows, "a blow each time the hammer comes down (%d of %d)" % [heard, blows])
	smith.mind = Person.Mind.PANIC
	before = ear.times(&"anvil_hit")
	_hear(sounds, g, 0.5)
	before = ear.times(&"anvil_hit")
	for i in 60:
		smith._life_t += DT
		sounds.hear(DT, Iso.ground_to_screen(g), 560.0, 1.3)
	t.check(ear.times(&"anvil_hit") == before, "and none from a smith who runs")
	smith.mind = Person.Mind.CALM
	smith.act_off()
	smith.kept = was_kept


static func _boats(t, sounds: TownSounds, town: Town, ear: Ear) -> void:
	var river := town.river_life
	t.check(river != null, "the town has its boats")
	if river == null:
		return
	var b: RiverLife.Boat = null
	for one in river.boats:
		if one.way != 0 and not one.poled():
			b = one
	if b == null:
		b = river._launch("skiff", 1, Vector2(4.0, river.lane_y(4.0)))
	var before := ear.times(&"oar_stroke")
	for i in int(RiverLife.STROKE * 4.0 / DT):
		b.t += DT
		sounds.hear(DT, Iso.ground_to_screen(b.at), 560.0, 1.3)
	var strokes := ear.times(&"oar_stroke") - before
	t.check(strokes >= 3 and strokes <= 5, "a stroke of the oars each time they go in (%d in four)" % strokes)


static func _animals(t, sounds: TownSounds, town: Town, ear: Ear) -> void:
	t.check(not sounds.callers(&"hen_cluck").is_empty() or not HouseYards.on(), "hens in their yards")
	var herds := town.herds
	t.check(herds != null and not herds.beasts().is_empty() and herds.beasts().size() == herds.count(), "every beast of the herds")
	if herds == null:
		return
	var sheep: Herds.Beast = null
	for b in herds.beasts():
		if not b.cow:
			sheep = b
	t.check(sheep != null and sounds.callers(&"sheep_baa").has(sheep.at) and not sounds.callers(&"cow_moo").has(sheep.at), "a sheep bleats and does not low")
	var before := ear.times(&"sheep_baa")
	_hear(sounds, sheep.at, 45.0)
	t.check(ear.times(&"sheep_baa") - before >= 2, "the flock is heard beside it (%d)" % (ear.times(&"sheep_baa") - before))
	TownMood.heard_mood = 2.5
	before = ear.times(&"sheep_baa")
	_hear(sounds, sheep.at, 30.0)
	t.check(ear.times(&"sheep_baa") == before, "and is quiet under a dark sky")
	TownMood.heard_mood = 0.0
	var state := sheep.state
	sheep.state = Herds.BOLTING
	before = ear.times(&"flock_bolt")
	_hear(sounds, sheep.at, 2.0)
	t.check(ear.times(&"flock_bolt") == before + 1 and ear.times(&"herd_bolt") == 0, "a flock that bolts is heard once, and as sheep")
	sheep.state = state
	var duck: RiverLife.Duck = town.river_life.ducks[0] if town.river_life != null and not town.river_life.ducks.is_empty() else null
	t.check(duck != null, "the river has its ducks")
	if duck == null:
		return
	duck.col = RiverLife.Col.SWIM
	_hear(sounds, duck.at, 0.5)
	before = ear.times(&"duck_dabble")
	duck.col = RiverLife.Col.DIP
	_hear(sounds, duck.at, 2.5)
	t.check(ear.times(&"duck_dabble") == before + 1, "a duck's head goes under once")
	before = ear.times(&"duck_flush")
	duck.fear = 1.0
	_hear(sounds, duck.at, 1.0)
	t.check(ear.times(&"duck_flush") == before + 1, "and it takes off with a splash")
	duck.fear = 0.0
