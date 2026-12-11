extends RefCounted
## The Cube's ground (Cube Awaken Task 1): a pocket city is no town. It stays out of City.IDS, the World Map and the DEV list, its
## Town builds no Citadel, its Crowd no duty, bell, Suspicion, animals or children, and the mission code knows its fixed look.


static func run(t) -> void:
	City.use(&"aldermere")
	City.register(PocketFixtureCity.ID, PocketFixtureCity.new())
	_lists(t)
	_pocket_world(t)
	_split_and_look(t)
	City.unregister(PocketFixtureCity.ID)
	City.use(&"aldermere")
	t.check(City.current() is AldermereCity and not City.has(PocketFixtureCity.ID), "the pocket test leaves Aldermere active and the fixture gone")


static func _lists(t) -> void:
	t.check(City.IDS == [&"aldermere", &"capital"] and not (&"cube_t1" in City.ids()), "a pocket is no town: IDS and ids() unchanged")
	t.check(City.has(&"cube_t1") and &"cube_t1" in City.POCKETS, "City.has knows the pocket")
	t.check(Conquest.towns() == PackedStringArray(["aldermere", "capital"]), "the World Map's towns are unchanged")
	t.check(not AldermereCity.new().pocket() and not CapitalCity.new().pocket(), "no town is a pocket")
	t.check(AldermereCity.new().fixed_look() == -1 and AldermereCity.new().pocket_art() == null, "a town has no fixed look or pocket art")
	t.check(PocketFixtureCity.new().pocket() and PocketFixtureCity.new().fixed_look() == Town.Look.NIGHT, "the fixture is a night pocket")


static func _pocket_world(t) -> void:
	City.use(PocketFixtureCity.ID)
	var env := EnvironmentField.new()
	var town := Town.new()
	town.build(env)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = City.current().map()
	var world := Node2D.new()
	var crowd := Crowd.new().setup(field, env, town, grid, world, 5)
	crowd.spawn(0, 0)
	t.check(town.citadel == null, "no Citadel in a pocket")
	t.check(crowd.citizens.is_empty() and crowd.soldiers.is_empty(), "no townsfolk")
	t.check(crowd.sweep == null and (crowd.guard_jobs == null or crowd.guard_jobs.duties.is_empty()), "no town duty exists")
	t.check(crowd.guard_jobs != null and crowd.guard == null and crowd.gate_check == null, "a pocket keeps guard_jobs and has no guard or gate check")
	t.check(crowd.animals == null and crowd.spawned_children == 0, "no animals, no children")
	# A person of the director's dies; nothing in the town answers.
	var p := crowd._add_person(false, Vector2(10, 10))
	var stage := crowd.alarms.stage
	field.enemy_killed.emit(p, &"strike")
	for i in 100:
		crowd.advance(0.1)
	t.check(crowd.alarms.stage == stage and not crowd.alarms.bell_rung, "a death in a pocket moves no alarm and rings no bell")
	t.check(crowd.suspicion.value == 0.0 and not crowd.suspicion.known, "no Suspicion in a pocket")
	crowd.suspicion.sign(Suspicion.UNNATURAL)
	t.check(not crowd.suspicion.known, "an unnatural sign teaches a pocket nothing")
	crowd.rally()
	t.check(crowd.ring_count() == 0 and not crowd.on_ring(p), "a call-up in a pocket calls nobody")
	crowd.clear()
	town.teardown()
	world.free()
	env.clear()
	env.free()
	town.free()


static func _split_and_look(t) -> void:
	t.check(Mission.town_split(0, 0, 0) == 0 and Mission.town_split(200, 150, 50) == 150, "the split never divides by zero")
	t.check(Mission.pick_look(PocketFixtureCity.new(), Town.Look.DAY, PackedStringArray(["--look=day"])) == Town.Look.NIGHT, "fixed look wins")
	t.check(Mission.pick_look(AldermereCity.new(), -1, PackedStringArray()) == Town.look_from_args(PackedStringArray()), "towns as before")
	t.check(Mission.pick_look(AldermereCity.new(), Town.Look.DAY, PackedStringArray()) == Town.Look.DAY, "a town's override still applies")
