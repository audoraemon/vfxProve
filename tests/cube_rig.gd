extends RefCounted
## A night of any Cube chamber for the higher Awakens' suites: test_cube_director's world, built on that chamber's pocket city with The
## Sapling's mission frame and the chamber's own clock. Time is stepped by test_cube_party's helpers.

const CD := preload("res://tests/test_cube_director.gd")
const CP := preload("res://tests/test_cube_party.gd")


static func world(chamber_id: String, keys := PackedStringArray()) -> Dictionary:
	City.use(StringName(chamber_id))
	var env := EnvironmentField.new()
	var world_node := Node2D.new()
	env.world_parent = world_node
	var ground := Node2D.new()
	var town := Town.new()
	town.look = Town.Look.NIGHT
	town.build(env, ground)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = City.current().map()
	var crowd := Crowd.new().setup(field, env, town, grid, world_node, 5)
	crowd.spawn(0, 0)
	var def := MissionBook.cube_t1()
	def.city = StringName(chamber_id)
	def.clock = CubeChamber.for_id(chamber_id).dawn
	var rules := Rules.new().setup(keys if not keys.is_empty() else def.default_loadout, null, env, field, crowd, town, def)
	rules.caster = func(_sc: GDScript, _g: Vector2, _e: Dictionary) -> FxTimeline: return null
	var banners: Array[String] = []
	rules.banner.connect(func(text: String) -> void: banners.append(text))
	var d := def.make_director() as CubeDirector
	d.setup(rules, crowd, town, null)
	rules.director = d
	return {"env": env, "town": town, "grid": grid, "world": world_node, "ground": ground, "field": field, "crowd": crowd, "rules": rules,
		"d": d, "def": def, "banners": banners}


## Makes `groups` this world's next wave: [{"entrance", "soldiers", "after", "bearer", "breaker"}] as CubeChamber.groups_at() gives them
## (`after` 14 s a group when not named). The other waves of the list are as they were.
static func wave(s: Dictionary, groups: Array[Dictionary]) -> void:
	var d: CubeDirector = s.d
	var first: Dictionary = groups[0].duplicate()
	var follow: Array[Dictionary] = []
	for i in range(1, groups.size()):
		var g: Dictionary = groups[i].duplicate()
		if not g.has("after"):
			g["after"] = 14.0 * i
		follow.append(g)
	first["follow"] = follow
	var parties := d.chamber.parties.duplicate()
	parties[d.parties_sent % parties.size()] = first
	d.chamber.parties = parties


static func step(s: Dictionary, seconds: float, each := Callable()) -> void:
	CP._run(s, seconds, each)


static func until(s: Dictionary, limit: float, cond: Callable) -> float:
	return CP._until(s, limit, cond)


static func done(s: Dictionary) -> void:
	CD._done(s)
	City.use(&"aldermere")
