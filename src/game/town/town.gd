class_name Town
extends Node
## Builds Aldermere (TownLayout) into an EnvironmentField: every building with its role, the fortified Citadel, the
## market fountain, the decor (TownDecor), the chimney smoke, and the town floor on the battlefield's ground plane.


## The world's decor: y-sorted in with everyone else, and dimmed with the ambient light as a whole.
class DecorLayer extends Node2D:
	var lights: LightField

	func _ready() -> void:
		y_sort_enabled = true

	func _process(_delta: float) -> void:
		var a := lights.ambient if lights else 1.0
		var t := lights.tint if lights else Color.WHITE
		var m := Color(a * t.r, a * t.g, a * t.b)
		if not modulate.is_equal_approx(m):
			modulate = m

## The town's warm evening light, after the reference: everything lit takes this colour (LightField.tint); windows,
## torches and lamps do not, so they glow against it.
const EVENING := Color(1.03, 0.93, 0.8)
## The ground takes a deeper gold than the buildings: in the reference the low sun turns its dirt and cobbles
## orange while its stone stays grey and its slate blue (tools/dev/match_interior.py measures the whole).
const GROUND_EVENING := Color(1.06, 0.92, 0.74)
## The dock's health (v0.05): a wooden pier, weaker than the stone bridge's kind default.
const DOCK_HP := 80.0

## The town's lighting look (TownLook). CURRENT is today's build with no extra nodes; DAY and NIGHT are the lighting
## proof: a neutral ground bake, then the look's shadows, grade, pools and mist.
enum Look { CURRENT, DAY, NIGHT }
## Chosen before build(); a rebuild in another look is teardown() then build() again.
var look: Look = Look.CURRENT
## The hour of a DAY town (TownHour): a look, and at DAWN the thick mist Mission lays (DawnMist). Chosen before build(), as `look` is.
var hour := TownHour.NOON
## The weather (TownSky), only a look. Chosen before build() too.
var sky := TownSky.FAIR
## The time of the year (TownSeason), only a look. Chosen before build() too.
var season := TownSeason.SUMMER

var citadel: Citadel
## The last bridge built (Aldermere's one bridge; the capital's third bridge).
var bridge: Structure
## Every crossing over the water, in build order: each BRIDGE-kind structure but the dock (and a capital set standing
## over the water, BuildingTypes.OVER_WATER) whose footprint meets a
## river (Aldermere: its one bridge). A fallen one closes the water under it (WalkGrid, CityDef.fallen_bridge()).
var bridges: Array[Structure] = []
## The river boats' landing (v0.05), and the postern in the south wall that leads down to it (also in gates, last).
var dock: Structure
var postern: Structure
var gates: Array[Structure] = []
var fountain: Structure
var smoke: ChimneySmoke
## Null when built without a ground plane (headless tests).
var floor_node: TownFloor
var forest: ForestLayer
## The low plants that sway (PlantLayer), between the floor and the forest.
var plant_layer: PlantLayer
## The rivers' living water (DAY and NIGHT), or null.
var water: TownWater
## Draws a dawn's thick mist (DawnMist) where it lies: on the ground, and in low banks among the houses. Nothing for null, or in a town with no mist.
func lay_mist(mist: DawnMist) -> void:
	if mist == null or not is_instance_valid(_env):
		return
	for n in _look_nodes.duplicate():
		if n is TownMist:
			for bank in (n as TownMist).lay_banks(mist.rects):
				_add_look_node(bank, _env.world_parent)


## The living air (TownAir): clouds, leaves, rain; null where there is none.
var air: TownAir
## The town's mood (TownMood): the light follows the alarm; null where it does not.
var mood: TownMood
## Everything this town put into the field, so teardown() can take exactly that back out.
var _built: Array[Structure] = []
var _decor: Array[Decor] = []
var _decor_layer: DecorLayer
## The art a pocket city stands on its ground (CityDef.pocket_art()), or null: a town has none. teardown() frees it.
var pocket_art: Node2D
## Plays each collapse (collapse_cue()). Set by whoever builds the town on a battlefield; null in tests.
var sfx: Sfx
## Ground kept bare (dev only: the town debug scene's GPT showcase district, GptShowcase). Set before build(): no decor
## or rocky outcrop is laid inside, and the trees and fields standing on it are taken out again once built (built
## first, so every other building keeps its seed). Empty everywhere else: the game and the tests never set it.
var keep_clear: Array[Rect2] = []

var _env: EnvironmentField
## The Battlefield the town was built under (its ground plane's parent), or null.
var _bf: Battlefield
## The nodes a non-CURRENT look added (all in group TownLook.GROUP); teardown() frees them.
var _look_nodes: Array[Node] = []
## The look's extra lights (TownLookDecor; DAY and NIGHT only, null in CURRENT).
var look_decor: TownLookDecor
## House Life (DAY and NIGHT while HouseLife.on; null in CURRENT): who lives where and who is inside (also the crowd's `houses`),
## and the node that steps it. attach_houses() makes them once the crowd has spawned; teardown() lets them go.
var houses: HouseRegistry
var house_life: HouseLife
## What destruction left on the ground round the houses, or null (attach_houses()).
var marks: HouseMarks
## The crowd attach_houses() handed the registry to, so teardown() can take it back.
var _houses_crowd: Crowd
## The countryside (DAY and NIGHT): the farms past the map's edge, and the animals at grass there and in the pastures.
var far_farms: FarFarms
var herds: Herds
var river_life: RiverLife
var critters: Critters
## What the town's trees, rocks and fences hide on screen (TownDecor.screens_of()), for the small animals.
var screens := []
## The barrels, crates, tables and logs that stand about (TownDecor.goods_of()), for those who give a show.
var goods := []
## The instance id of the town whose look currently owns the statics (Structure.cast_shadows, TownLook.active): a
## town freed or torn down puts them back only while it is still the owner, so an older town never undoes a newer one's.
static var _look_owner := 0


## ground: the battlefield's ground plane, or null for no floor. shake: camera the Citadel shakes when parts fall.
func build(env: EnvironmentField, ground: Node2D = null, shake: CameraShake = null) -> void:
	_env = env
	TownLook.active = look
	TownHour.active = hour
	TownSeason.turn(season if look != Look.CURRENT and City.current().fixed_look() < 0 else TownSeason.SUMMER)
	_look_owner = get_instance_id()
	Structure.cast_shadows = look == Look.CURRENT
	Person.shaped = not City.current() is WarFieldCity and not "--shapes=off" in OS.get_cmdline_user_args()
	Structure.lamp_glow = look != Look.DAY
	Structure.steady_light = look == Look.NIGHT
	SpriteView.window_boost = TownLook.window_boost(look)
	SpriteView.look_params = TownLook.sprite_params(look)
	var ground_tint := TownLook.ground_tint(look)
	var light_tint := TownLook.light_tint(look)
	env.structure_destroyed.connect(_on_structure_destroyed)
	if not env.decor_removed.is_connected(_on_decor_removed):
		env.decor_removed.connect(_on_decor_removed)
	if env.lights != null:
		env.lights.tint = light_tint
		if look != Look.CURRENT:
			env.lights.ambient = TownLook.ambient(look)
	# Battlefield rewrites the ambient every frame from the dim: hand it the look's own as the base.
	_battlefield_of(ground)
	if _bf != null:
		_bf.base_ambient = TownLook.ambient(look)
	var city := City.current()
	for d in city.structures():
		var s := env.add_structure(d.rect, d.height, d.kind, d.role, d.tag)
		_built.append(s)
		if s.art_tag == &"postern":
			postern = s
		elif s.kind == Structure.Kind.GATE:
			gates.append(s)
		elif s.role == &"dock":
			dock = s
			# A wooden pier: easier to break than the stone bridge.
			s.max_hp = DOCK_HP
			s.hp = DOCK_HP
		elif s.kind == Structure.Kind.BRIDGE and not (s.role == CapitalPlots.ROLE and BuildingTypes.over_water(s.art_tag)):
			# (a capital set standing over the water, the ferry landing or the sluice, is no crossing)
			bridge = s
			if _over_water(s.footprint):
				bridges.append(s)
	if postern != null:
		gates.append(postern)
	if not keep_clear.is_empty():
		for s in _built.duplicate():
			if s.kind in [Structure.Kind.TREE, Structure.Kind.FARM_FIELD] and _kept_clear_rect(s.footprint):
				_built.erase(s)
				env.remove(s, false)
	# One Citadel node for the life of this town: setup() resets its state, so a rebuild reuses it instead of
	# orphaning the old node — and anything connected to its signals stays connected.
	# A pocket (the Cube's ground) has no Citadel at all: `citadel` stays null.
	if not city.pocket():
		if not is_instance_valid(citadel):
			citadel = Citadel.new()
			citadel.name = "Citadel"
			add_child(citadel)
		citadel.setup(env, city.citadel_origin(), shake)
		_built.append_array(citadel.parts)
	# Built last so every other building keeps the seed it had before the fountain existed.
	for f: Rect2 in city.fountains():
		var built := env.add_structure(f, 24.0, Structure.Kind.FOUNTAIN, &"decor")
		_built.append(built)
		if fountain == null:
			fountain = built
	for w: Rect2 in city.wells():
		_built.append(env.add_structure(w, 12.0, Structure.Kind.FOUNTAIN, &"decor", &"well"))
	var baked: Array[Dictionary] = []
	if env.world_parent != null:
		_decor_layer = DecorLayer.new()
		_decor_layer.name = "Decor"
		_decor_layer.lights = env.lights
		env.world_parent.add_child(_decor_layer)
	# A pocket stands no decor, shrubs or border woods of its own; its art (CityDef.pocket_art()) stands in the y-sorted world.
	if city.pocket() and env.world_parent != null:
		pocket_art = city.pocket_art()
		if pocket_art != null:
			env.world_parent.add_child(pocket_art)
	screens = []
	goods = []
	for d in ([] if city.pocket() else TownDecor.spots()):
		if Herds.on() and Herds.replaces(d):
			continue
		if not keep_clear.is_empty() and _kept_clear_rect(Rect2(d.at - d.size.abs(), d.size.abs() * 2.0)):
			continue
		if not d.bake or not Herds.on() or not FarFarms.clears(d.at, not d.kind in [Decor.Kind.OAK, Decor.Kind.PINE]):
			screens.append_array(TownDecor.screens_of(d))
			goods.append_array(TownDecor.goods_of(d))
		if d.bake and ground != null:
			baked.append(d)
			continue
		var dec := Decor.new().setup(d.kind, d.at, d.size, d.seed)
		dec.scale_mul = float(d.get("scale", 1.0))
		dec.parts = d.get("parts", [])
		env.add_decor(dec)
		_decor.append(dec)
		if _decor_layer != null:
			_decor_layer.add_child(dec)
		for p: Dictionary in dec.parts:
			if DecorSprites.animated(p.kind, p.seed, p.size, p.at, true):
				dec.followers.append(_stand_in(p))
	var houses: Array[Structure] = []
	for s in _built:
		# The cottages, and the capital's ChatGPT plots whose type smokes (BuildingTypes: their art has a chimney key).
		if (s.kind == Structure.Kind.HOUSE and s.role == &"house") \
				or (s.role == CapitalPlots.ROLE and bool(BuildingTypes.info(s.art_tag).get("smokes", false))):
			houses.append(s)
	if look != Look.CURRENT:
		# The looks smoke from every chimney a sprite has (an armoury, a monastery), not only the houses'.
		for s in _built:
			if not houses.has(s) and s.sprite is Dictionary and not (s.sprite as Dictionary).is_empty() 					and s.sprite.get("chimney", Vector2.INF) != Vector2.INF and not s.sprite.get("own_smoke", false):
				houses.append(s)
	smoke = ChimneySmoke.new().setup(houses)
	smoke.tall = look != Look.CURRENT
	smoke.day = look == Look.DAY
	smoke.name = "ChimneySmoke"
	smoke.lights = env.lights
	if TownAir.on():
		smoke.as_plumes(look == Look.NIGHT)
	if env.fx_back != null:
		env.fx_back.add_child(smoke)
	if ground != null:
		baked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return (a.at as Vector2).x + (a.at as Vector2).y < (b.at as Vector2).x + (b.at as Vector2).y)
		# The baked trees sway, so they are drawn by the forest layer; the rest is painted into the floor.
		var trees: Array[Dictionary] = []
		var flat: Array[Dictionary] = []
		for d in baked:
			var tree: bool = d.kind in [Decor.Kind.OAK, Decor.Kind.PINE]
			if Herds.on() and FarFarms.clears(d.at, not tree):
				continue  # a farm or a herd is there
			(trees if tree else flat).append(d)
		# The floor's shrubs and its baked reeds, bushes and flowers sway in the plant layer while their sprites are
		# on (TownFloor.plant_in_layer); the floor bakes whichever the layer does not draw. Both share these pieces.
		var shrubs: Array[Dictionary] = []
		for s: Dictionary in ([] if city.pocket() else TownFloor.shrub_spots()):
			if not (Herds.on() and FarFarms.clears(s.at, true)):
				shrubs.append(s.duplicate())
		var plants: Array[Dictionary] = shrubs.duplicate()
		for d in flat:
			if d.kind in Decor.PLANTS:
				plants.append(d)
		if TownFall.on():
			TownFall.stand_back(trees)
			TownFall.stand_back(plants)
		# A plant a baked piece is painted over (a shrub under a garden plot) stays in the bake, still.
		TownFloor.mark_under(plants, flat)
		# Pieces drawn live while sprites are on (an animated set, and the baked pieces painted over it): each gets a
		# live stand-in, and the floor, the plant layer and the forest leave it out while it shows.
		TownFloor.mark_live(baked)
		var lit := Color(ground_tint.r / light_tint.r, ground_tint.g / light_tint.g, ground_tint.b / light_tint.b)
		for d in baked:
			if d.get("live", false):
				_stand_in(d, lit * (d.get("tint", Color.WHITE) as Color))
		floor_node = TownFloor.new()
		floor_node.name = "TownFloor"
		floor_node.baked_decor = flat
		floor_node.shrubs = shrubs
		floor_node.keep_clear = keep_clear
		floor_node.tint = ground_tint
		ground.add_child(floor_node)
		ground.move_child(floor_node, 0)
		plants.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return (a.at as Vector2).x + (a.at as Vector2).y < (b.at as Vector2).x + (b.at as Vector2).y)
		plant_layer = PlantLayer.new()
		plant_layer.name = "Plants"
		plant_layer.plants = plants
		# Lit as the floor's texture is: the baked plants took its tint.
		plant_layer.modulate = ground_tint
		ground.add_child(plant_layer)
		ground.move_child(plant_layer, 1)
		forest = ForestLayer.new()
		forest.name = "Forest"
		forest.trees = trees
		forest.border = not city.pocket()
		# Lit as the floor's texture is: the baked trees took its tint.
		forest.modulate = ground_tint
		ground.add_child(forest)
		ground.move_child(forest, 2)
	if look != Look.CURRENT:
		_build_look(ground)


## The nodes of a non-CURRENT look: the shadow layer, the mist, the light map and the grade, each through
## _add_look_node().
func _build_look(ground: Node2D) -> void:
	if ground != null:
		# Over the floor, the plants and the forest, under everything that stands.
		# The forest's baked trees and the border band's (ForestLayer adds those later; they stand in the same woods).
		var shaded: Array[Dictionary] = []
		if forest != null:
			shaded.append_array(forest.trees)
			if forest.border:
				shaded.append_array(TownDecor.border_trees())
		if FarFarms.on():
			_build_farms(ground)
		var shadows := TownShadows.new().setup(_env, look, shaded)
		_add_look_node(shadows, ground)
		ground.move_child(shadows, mini(3, ground.get_child_count() - 1))
		if far_farms != null:
			# Under the woods: a tree before a field stands over it.
			ground.move_child(far_farms.flat, forest.get_index() if forest != null else shadows.get_index())
			shadows.add_far(FarFarms.pieces())
		# The mist (and DAY's sunbeams) on the ground over the shadows, under everything that stands.
		var mist := TownMist.new().setup(look)
		_add_look_node(mist, ground)
		ground.move_child(mist, mini(shadows.get_index() + 1, ground.get_child_count() - 1))
		# The rivers' water, on the floor under the plants (a pocket has none, and the war's field draws its own stream).
		if TownRelief.on() and is_instance_valid(floor_node) and not TownMist.water_rects().is_empty():
			water = TownWater.new().setup(self, forest.trees, plant_layer.plants)
			_add_look_node(water, ground)
			ground.move_child(water, floor_node.get_index() + 1)
	# The look's extra lights (round 2, visual only): wall-walk torches, house lanterns, street lamps, y-sorted in the
	# world beside the decor. Before the light map, which takes a pool from each.
	_add_herds()
	_add_river()
	_add_critters()
	look_decor = TownLookDecor.new().setup(self, look)
	_add_look_node(look_decor, _env.world_parent if _env.world_parent != null else null)
	# Its lamp and lantern posts cast shadows too (round 9).
	for n in _look_nodes:
		if n is TownShadows:
			(n as TownShadows).add_look_props(look_decor)
	# The light map (every lamp, torch and lit window drawn into a small buffer; NIGHT only: nobody lights a lamp by day,
	# round 4), then the grade over the world, which crossfades it in: under Battlefield's glow layer.
	var light: Texture2D = null
	if TownLook.light_gain(look) > 0.0:
		var pools := TownPools.new().setup(self)
		_add_look_node(pools)
		light = pools.light_texture()
		if water != null:
			water.light(pools)
	if TownRelief.on():
		_add_look_node(TownPowerLight.new().setup(self))
	var grade := TownGrade.new().setup(look, light)
	grade.lights = _env.lights
	_add_look_node(grade)
	if TownAir.on():
		_add_air(grade, ground)
	if TownMood.on(look):
		mood = TownMood.new().setup(self, grade, look)
		_add_look_node(mood)
	# The glow over the graded world, under Battlefield's glow layer.
	_add_look_node(TownBloom.new().setup(look))


## The farms past the map's edge (FarFarms): what stands in the y-sorted world, the fields on the ground, the smoke over all.
func _build_farms(ground: Node2D) -> void:
	far_farms = FarFarms.new().setup(self, _env)
	_add_look_node(far_farms, _env.world_parent)
	_add_look_node(far_farms.flat, ground)
	if far_farms.smoke != null and _env.fx_back != null:
		_add_look_node(far_farms.smoke, _env.fx_back)


## The herds in the pastures and past the map's edge (Herds), new ones at every call; `crowd`: whose dangers they and the reapers flee.
func _add_herds(crowd: Crowd = null) -> void:
	if herds != null:
		_look_nodes.erase(herds)
		_free(herds)
		herds = null
	if not Herds.on() or _env.world_parent == null:
		return
	herds = Herds.new().setup(crowd)
	_add_look_node(herds, _env.world_parent)
	if far_farms != null:
		far_farms.watch(crowd)


## The boats and the ducks of the river (RiverLife), as the herds are.
func _add_river(crowd: Crowd = null) -> void:
	if river_life != null:
		_look_nodes.erase(river_life)
		_free(river_life)
		river_life = null
	if not RiverLife.on() or _env.world_parent == null:
		return
	river_life = RiverLife.new().setup(_env, water, crowd)
	_add_look_node(river_life, _env.world_parent)


## All that hides small things on the ground: the decor's (`screens`) and the border woods' trees.
func hiding() -> Array:
	var out := screens.duplicate()
	for d in ([] if City.current().pocket() else TownDecor.border_trees()):
		out.append_array(TownDecor.screens_of(d))
	return out


## The small life of the town (Critters), as the herds are.
func _add_critters(crowd: Crowd = null) -> void:
	if critters != null:
		_look_nodes.erase(critters)
		_free(critters)
		critters = null
	if not Critters.on() or _env.world_parent == null:
		return
	critters = Critters.new().setup(_env, crowd, hiding())
	_add_look_node(critters, _env.world_parent)


## The living air (TownAir): the clouds' shadows and the rain in the grade, the wet on the floor under the water, the leaves over the
## town and on its ground.
func _add_air(grade: TownGrade, ground: Node2D) -> void:
	air = TownAir.new().setup(self, look, sky)
	air.grade = grade
	grade.mat.set_shader_parameter("cloud", TownAir.CLOUD_NIGHT if look == Look.NIGHT else TownHour.pick(look, &"cloud", TownAir.CLOUD_DAY))
	if ground != null and is_instance_valid(floor_node):
		for lies: Node2D in [air.make_leaves(true), air.make_wet()]:
			_add_look_node(lies, ground)
			ground.move_child(lies, floor_node.get_index() + 1)
	if _env.fx_back != null:
		_add_look_node(air.make_leaves(false), _env.fx_back)
	for n in _look_nodes:
		if n is TownMist:
			air.beams = (n as TownMist).beams()
		elif n is TownShadows:
			air.shadows.assign([(n as TownShadows).group, (n as TownShadows).tree_group])
	_add_look_node(air)


## House Life (docs/superpowers/specs/2026-12-01-kak-house-life-design.md): in the DAY and NIGHT looks while HouseLife.on, builds
## the HouseRegistry over `crowd` (just spawned: Crowd.spawn() calls this last), hands it to the crowd (Crowd.houses), and adds
## the house nodes as look nodes, each set up with the registry and this town: HouseLife, HouseDayLife, HouseDogs and HouseHover
## in the y-sorted world (under the town headless), HouseSounds and TownSounds under the town. In CURRENT, or with HouseLife.on off, the crowd
## gets no registry and nothing is added. A second call (a respawn) replaces the first.
func attach_houses(crowd: Crowd) -> void:
	_detach_houses()
	if look == Look.CURRENT or not HouseLife.on or crowd == null:
		return
	houses = HouseRegistry.new().setup(_env, crowd)
	crowd.houses = houses
	_houses_crowd = crowd
	_add_herds(crowd)
	_add_river(crowd)
	_add_critters(crowd)
	if is_instance_valid(mood):
		mood.crowd = crowd
	var world: Node = _env.world_parent
	house_life = HouseLife.new().setup(houses, self)
	house_life.name = "HouseLife"
	_add_look_node(house_life, world)
	var day := HouseDayLife.new().setup(houses, self)
	day.name = "HouseDayLife"
	_add_look_node(day, world)
	var doors := HouseDoors.new().setup(crowd)
	doors.name = "HouseDoors"
	doors.process_priority = 1  # after the people have stepped
	_add_look_node(doors, world)
	if HouseMarks.on() and HouseYards.on() and is_instance_valid(floor_node):
		marks = HouseMarks.new().setup(self, _env, crowd)
		marks.name = "HouseMarks"
		_add_look_node(marks, floor_node.get_parent())
		var over: Node = floor_node  # over the shadows, as the yards themselves are, or soot in the shade would be blue
		for n in _look_nodes:
			if n is TownShadows and n.get_parent() == floor_node.get_parent():
				over = n
		floor_node.get_parent().move_child(marks, over.get_index() + (1 if over.get_index() < marks.get_index() else 0))
	if CartTraffic.on():  # before the loads: who has a cart carries nothing
		_add_look_node(CartTraffic.new().setup(crowd, _env), world)
	if Loads.on():
		var loads := Loads.new().setup(crowd, floor_node)
		if marks != null:
			_add_look_node(loads, marks.get_parent())
			marks.get_parent().move_child(loads, marks.get_index() + 1)  # what falls lies on the soot
		else:
			_add_look_node(loads)
	var dogs := HouseDogs.new().setup(houses, self)
	dogs.name = "HouseDogs"
	_add_look_node(dogs, world)
	var hover := HouseHover.new().setup(houses, self)
	hover.name = "HouseHover"
	_add_look_node(hover, world)
	var sounds := HouseSounds.new().setup(houses, self)
	sounds.name = "HouseSounds"
	_add_look_node(sounds)
	_add_look_node(TownSounds.new().setup(crowd, self))


## Takes the House Life registry back from the crowd and frees the house nodes (attach_houses(), teardown()).
func _detach_houses() -> void:
	if is_instance_valid(_houses_crowd) and _houses_crowd.houses == houses:
		_houses_crowd.houses = null
	_houses_crowd = null
	if houses != null:
		houses.release()
	houses = null
	house_life = null
	marks = null
	for n in _look_nodes.duplicate():
		if n is HouseLife or n is HouseDayLife or n is HouseMarks or n is Loads or n is CartTraffic or n is HouseDoors or n is HouseDogs or n is HouseHover or n is HouseSounds or n is TownSounds:
			_look_nodes.erase(n)
			_free(n)


## The decor pieces this town stands in the world itself, those the floor leaves out among them.
func standing() -> Array[Decor]:
	return _decor


## The Battlefield the town was built under, or null (headless): the house hover reads its mouse_ground().
func battlefield() -> Battlefield:
	return _bf


## Adds a look node under `parent` (the town itself if null) and remembers it, so teardown() frees exactly these.
func _add_look_node(n: Node, parent: Node = null) -> void:
	n.add_to_group(TownLook.GROUP)
	_look_nodes.append(n)
	(parent if parent != null else self).add_child(n)


## The nodes this town's look added (none in CURRENT).
func look_nodes() -> Array[Node]:
	return _look_nodes


## `--look=day|night|current` among the command-line arguments; anything else is CURRENT.
static func look_from_args(args: PackedStringArray) -> Look:
	for a in args:
		if a.begins_with("--look="):
			match a.substr(7):
				"day":
					return Look.DAY
				"night":
					return Look.NIGHT
	return Look.CURRENT


## Whether `r` touches the ground kept bare (keep_clear).
func _kept_clear_rect(r: Rect2) -> bool:
	for k: Rect2 in keep_clear:
		if k.intersects(r, true):
			return true
	return false


## A live sprite_only Decor for a piece drawn elsewhere while sprites are off: a baked piece TownFloor.mark_live()
## marked (the floor, the plant layer and the forest leave it out while sprites are on), or a pile's animated part
## (Decor.pile_parts_drawn). It shows while sprites are on. The placement data is untouched. `mul`: its tint_mul (a
## baked piece's light), set before it joins the decor layer, whose _ready() (in the game) colours it.
func _stand_in(d: Dictionary, mul := Color.WHITE) -> Decor:
	var dec := Decor.new().setup(d.kind, d.at, d.size, d.seed)
	dec.sprite_only = true
	dec.tint_mul = mul
	_decor.append(dec)
	if _decor_layer != null:
		_decor_layer.add_child(dec)
	return dec


## Take this town out of the world: its buildings (the Citadel's parts included) leave the field, the floor is
## freed, and the town forgets them so build() can run again.

## No river boats, no way down to them (v0.05): the postern is barred, a wall like any other until something breaks
## it open. The caller re-stamps the walk grid (WalkGrid.refresh()).
func bar_postern() -> void:
	if not is_instance_valid(postern) or not postern.walkable:
		return
	postern.walkable = false
	_env.reindex()


## The town gets its river boats after all (v0.09, Crowd.raise_profile()): the barred postern opens again, the inverse
## of bar_postern() -- the barring never changed its art, so it is drawn as it was. The caller re-stamps the walk grid.
func open_postern() -> void:
	if not is_instance_valid(postern) or postern.walkable or postern.destroyed:
		return
	postern.walkable = true
	_env.reindex()


func teardown() -> void:
	if _env.structure_destroyed.is_connected(_on_structure_destroyed):
		_env.structure_destroyed.disconnect(_on_structure_destroyed)
	if _env.decor_removed.is_connected(_on_decor_removed):
		_env.decor_removed.disconnect(_on_decor_removed)
	for s in _built:
		if is_instance_valid(s):
			_env.remove(s, false)
	_built.clear()
	gates.clear()
	bridge = null
	bridges.clear()
	dock = null
	postern = null
	fountain = null
	if _env.lights != null:
		_env.lights.tint = Color.WHITE
		if look != Look.CURRENT:
			_env.lights.ambient = 1.0
	_detach_houses()
	for n in _look_nodes:
		_free(n)
	_look_nodes.clear()
	look_decor = null
	far_farms = null
	herds = null
	river_life = null
	critters = null
	water = null
	air = null
	_release_look()
	_env.clear_decor()
	for d in _decor:
		_free(d)
	_decor.clear()
	_free(_decor_layer)
	_decor_layer = null
	_free(pocket_art)
	pocket_art = null
	_free(smoke)
	smoke = null
	_free_floor()


## The sound a structure makes coming down, by what it is built of: stone for fortifications and the big civic
## buildings, timber for houses, stalls and farm buildings, a tree's own; none for torch and lamp posts or fields.
static func collapse_cue(s: Structure) -> StringName:
	match s.kind:
		Structure.Kind.TREE:
			return &"collapse_tree"
		Structure.Kind.HOUSE, Structure.Kind.MARKET_STALL, Structure.Kind.CRATES:
			return &"collapse_timber"
		Structure.Kind.TORCH, Structure.Kind.FARM_FIELD:
			return &""
	return &"collapse_stone"


## A structure came down: its material's crash where it stood, louder the bigger it was.
func _on_structure_destroyed(s: Structure, _kind: StringName) -> void:
	if sfx == null:
		return
	var cue := collapse_cue(s)
	if cue == &"":
		return
	sfx.play(cue, s.center(), lerpf(-3.0, 1.0, clampf(s.footprint.get_area() / 6.0, 0.0, 1.0)))


## Free a node now if it never entered the tree, else at the end of the frame.
## A decor piece the field let go of (EnvironmentField.remove_decor(): Skylift carried it off): forgotten here too,
## its stand-ins with it, before the field frees them.
func _on_decor_removed(d: Decor) -> void:
	_decor.erase(d)
	if is_instance_valid(d):
		for f in d.followers:
			_decor.erase(f)


func _free(n: Node) -> void:
	if not is_instance_valid(n):
		return
	if n.is_inside_tree():
		n.queue_free()
	else:
		n.free()


func _exit_tree() -> void:
	_free_floor()
	_release_look()


func _battlefield_of(ground: Node2D) -> void:
	_bf = ground.get_parent() as Battlefield if ground != null else null


## A town freed without teardown() must not leave its look's statics behind. Only while its look is still set: a town
## torn down has put them back already, and a newer town may own them now.
func _release_look() -> void:
	if _look_owner == get_instance_id():
		if is_instance_valid(_bf):
			_bf.base_ambient = 1.0
		_look_owner = 0
		Structure.cast_shadows = true
		Structure.lamp_glow = true
		Structure.steady_light = false
		SpriteView.window_boost = 0.0
		SpriteView.look_params = {}
		TownLook.active = Look.CURRENT
		TownHour.active = TownHour.NOON
		TownSeason.turn(TownSeason.SUMMER)
	_bf = null


func _notification(what: int) -> void:
	# The floor hangs under the battlefield's ground plane, not under this node, so it has to be freed by
	# hand whichever way the town goes away — including a town that never entered the scene tree.
	if what == NOTIFICATION_PREDELETE:
		_free_floor()
		_release_look()
		# Decor that never entered a tree (headless) would leak otherwise.
		for d in _decor:
			if is_instance_valid(d) and not d.is_inside_tree():
				d.free()
		if is_instance_valid(smoke) and not smoke.is_inside_tree():
			smoke.free()


func _free_floor() -> void:
	if is_instance_valid(floor_node):
		# queue_free() only marks the node for deferred deletion — it stays a child of the ground plane until
		# the engine next flushes that queue. A rebuild that never yields a frame (this happens synchronously
		# in headless tests) would then add a second floor beside the still-attached old one, so a floor
		# outside the tree (headless: the ground plane is never added anywhere) is freed immediately instead.
		if floor_node.is_inside_tree():
			floor_node.queue_free()
		else:
			floor_node.free()
	floor_node = null
	if is_instance_valid(forest):
		if forest.is_inside_tree():
			forest.queue_free()
		else:
			forest.free()
	forest = null
	if is_instance_valid(plant_layer):
		if plant_layer.is_inside_tree():
			plant_layer.queue_free()
		else:
			plant_layer.free()
	plant_layer = null


static func _over_water(r: Rect2) -> bool:
	for w: Rect2 in City.current().rivers():
		if w.intersects(r):
			return true
	return false
