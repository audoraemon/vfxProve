class_name WarFieldArt
extends Node2D
## The War Field's art (Crusade War §9, §10, the dressing pass): the town's own look on a battlefield. A handful of nodes, each a batched layer, all
## of it from ONE texture (WarFieldAtlas) except the baked ground:
##   - ground: one baked texture (WarFieldFloor): meadow, the battle lane's trampled earth, camps, road, stream and ford, the hill, the wood's floor
##     and the besieged town behind the wall, its houses painted in (WarTown), with the village's yards (WarVillage); the old terrain has bare cobbles there;
##   - back / front: what stands past the map's edge, where nobody walks. South of it, in front of everyone, the woods and a fence; north of it a fence:
##     the woods, stones and windmill of the high land and the west are painted into the ground (WarCountry). The old terrain draws rows of trees in both;
##   - camp: Halcyon's white and gold pavilions, standards and armoury racks on the tent blockers, our militia's tents on theirs, and the camp fires;
##   - wood / grove / reeds: the deep wood in one layer, the grove's few trees at its east end each at its own foot (solid ground), the stream's reeds;
##   - house: each of the empty village's six houses on the map, a node of its own that sorts with the figures (the rest of the village stands in `front`);
##   - wall / gate: the besieged town's wall (WarCurtain; the old terrain's is the Citadel's, mirrored to run along the east edge) with the gate in a node
##     of its own that sorts behind the ram, so the gate blows can be seen: it shows the gate whole, scarred (4 blows left) and a ruin (broken).
##   - litter / wreck (CW3): the dressing's low pieces in one flat layer, and each tall piece (broken cart, fence, boulder, tent, tree, graves) a node of its own
##     that sorts with the figures; the flat litter is baked into the ground (WarFieldFloor.DecalPaint);
##   - farm (polish lane B): the farmland's low flat pieces under everyone (hedge bushes, stone walls, our stakes, the torch posts), a node of its own for each of the four
##     steadings (two burning) and each haystack so they sort with the figures, the fire (WarFire: flames, smoke columns, embers), the believers
##     on the wall (WarCheer), and, from attach(), the battle's scars (WarScars) and the sky to dawn (WarDawn).
## Never a node per tuft, tree or tent. Every standing piece is on a blocker (WarFieldCity.blockers()) or on ground nobody walks.

const WALL_H := 44.0
const FLAT_Z := -9
## North and west edge trees and the camps stand above the ground and under every figure.
const BACK_Z := -8
const GATE_BLOWS := 8
## The wall's sprites: their front corner x (the wall's west face is WarField.WALL.position.x = 35), the segment length and the towers' front x.
const WALL_FRONT_X := 35.6
const TOWER_FRONT_X := 36.3
const SEG := 2.8
## The towers' front-corner y: off the gate bay, so the ram's sight line stays clear (north / south of the gate), then the mid and corner towers.
const TOWER_Y := [-4.4, 6.8, -14.0, 14.0, -22.6, 24.6]
## The town's name plate (Crusade War 3 §4.3): on the gatehouse's front face just over the arch, under the crenellations (a carved lintel sign), `PLATE_LIFT` px above the gate's middle at its foot, PLATE_SIZE big, in the gate's own node (it sorts with the gate).
const PLATE_LIFT := 21.0
const PLATE_SIZE := Vector2(53.0, 10.0)
## The arch stands this many px east (screen) of the gate's middle ground point; the plate is centred on the arch (measured in a capture).
const PLATE_SHIFT := 10.0
## Which sprite stands on each of Halcyon's five tent blockers, and on each of ours.
const PAVILIONS := ["halcyon_pavilion_b", "halcyon_pavilion_a", "halcyon_pavilion_large", "halcyon_pavilion_a", "halcyon_pavilion_b"]
const MILITIA := ["militia_tent_a", "militia_tent_b", "militia_tent_b", "militia_tent_a"]
## Two standards either side of the road where it runs through the camp (Crusade War 4: the later waves come on between them) and the armoury racks in the gaps between the tents (ground units).
const STANDARDS := [Vector2(-36.9, -2.9), Vector2(-36.9, 2.9)]
const RACKS := [Vector2(-38.7, -7.6), Vector2(-38.7, 7.6)]

var field: WarField
var town_name := ""
var _blows_left := GATE_BLOWS
var _ground: WarFieldFloor
var _gate_node: Bulk
## The field's fire (flames, smoke columns, embers): one node.
var dress: Array[Dictionary] = []
var fire: WarFire
## The woods drawn over the ground (WarCountry): south of the map, and the deep wood on it. Empty on the old terrain and in a headless run.
var _front: Array[Dictionary] = []
var _wood: Array[Dictionary] = []
## The believers on the wall.
var cheer: WarCheer
## The stone bridge at the crossing (null on the old terrain).
var bridge: WarStoneBridge
## The battle's scars and the sky to dawn, attached by the director (attach()).
var scars: WarScars
var dawn: WarDawn
var air: WarAir


## A batched layer: one node drawing a list of sprites (what it draws is `kind`).
class Bulk extends Node2D:
	var art: WarFieldArt
	var kind: StringName
	## Which steading or haystack (kinds &"stead" and &"hay").
	var idx := -1

	func _draw() -> void:
		art._draw_bulk(self)


func setup(f: WarField, town := "") -> WarFieldArt:
	field = f
	town_name = town
	name = "WarFieldArt"
	y_sort_enabled = true
	_ground = WarFieldFloor.new().setup(f, WarFieldArt.fires(f))
	_ground.z_index = FLAT_Z
	dress = WarFarm.dressing(f)
	if not WarLand.old() and DisplayServer.get_name() != "headless":
		_front = WarCountry.front()
		_wood = WarCountry.wood()
		_ground.country = _painted()
		_ground.standing = _standing(_ground.country)
	add_child(_ground)
	# The stream's flowing water, a child of the ground so it draws just above the bake and below everything else (the rich ground makes its own river).
	if WarLand.old() and _ground.uses_fills() == false and DisplayServer.get_name() != "headless":
		_ground.add_child(WarFieldWater.new().setup(f))
	if not WarLand.old():
		if DisplayServer.get_name() != "headless":
			WarLand.here = f
		bridge = WarStoneBridge.new().setup(f)
		add_child(bridge)
	_bulk(&"back", BACK_Z, Vector2.ZERO)
	_bulk(&"camp", BACK_Z, Vector2.ZERO)
	# The wood's trees stand at the wood's north-east corner's depth: people north of it stand behind them, people east of it in front.
	_bulk(&"wood", 0, Iso.ground_to_screen(Vector2(WarField.WOOD.end.x, WarField.WOOD.position.y)))
	if not WarLand.old():
		for i in WarCountry.GROVE.size():
			_bulk(&"grove", 0, Iso.ground_to_screen(WarCountry.GROVE[i]), i)
	_bulk(&"reeds", 0, Iso.ground_to_screen(Vector2(WarField.STREAM_X, 24.0)))
	# The wall stands at the far south-east: nobody stands east of it.
	_bulk(&"wall", 0, Iso.ground_to_screen(Vector2(40.0, 27.0)))
	# The gate's group sorts at its north end, so the ram (and the crew) at the gate stand in front of it and the blows can be seen.
	_gate_node = _bulk(&"gate", 0, Iso.ground_to_screen(Vector2(WarField.WALL.position.x, -3.0)))
	_bulk(&"front", 0, Iso.ground_to_screen(Vector2(34.0, 34.0)))
	# The farmland: the low flat things (hedges, walls, stakes, posts) under everyone; each steading and haystack stands in the sorted world at its own foot.
	_bulk(&"farm", BACK_Z, Vector2.ZERO)
	# The road's dressing (WarFarm.dressing): the low pieces in one flat layer, each tall one (wagon, cross, ruin, watchtower) sorted with the figures at its own foot.
	_bulk(&"dress", BACK_Z, Vector2.ZERO)
	for i in dress.size():
		if dress[i].tall:
			_bulk(&"tall", 0, Iso.ground_to_screen(dress[i].at), i)
	# The dressing (CW3 Task 5): the low pieces in one flat layer under everyone, each tall wreck, tree and grave cluster sorted with the figures at its own foot.
	_bulk(&"litter", BACK_Z, Vector2.ZERO)
	var wrecks := WarFieldDressing.tall(f)
	for i in wrecks.size():
		_bulk(&"wreck", 0, Iso.ground_to_screen(wrecks[i].at), i)
	for i in WarFarm.STEADS.size():
		_bulk(&"stead", 0, Iso.ground_to_screen(WarFarm.STEADS[i].at), i)
	if not WarLand.old():
		for i in WarVillage.HOUSES.size():
			_bulk(&"house", 0, Iso.ground_to_screen(WarVillage.HOUSES[i].at), i)
		if DisplayServer.get_name() != "headless":
			add_child(WarTown.Smoke.new().setup(TownLook.active == Town.Look.NIGHT))
	for i in WarFarm.HAYSTACKS.size():
		_bulk(&"hay", 0, Iso.ground_to_screen(WarFarm.HAYSTACKS[i] + Vector2(0.0, 0.3)), i)
	fire = WarFire.new().setup(f, TownLook.active == Town.Look.NIGHT)
	add_child(fire)
	cheer = WarCheer.new().setup()
	add_child(cheer)
	return self


## What is painted into the ground (the new land): the high land's and the west's country, the besieged town and the village's yards, back to front.
static func _painted() -> Array[Dictionary]:
	var out := WarCountry.back()
	out.append_array(WarTown.pieces())
	out.append_array(WarCurtain.north())
	out.append_array(WarVillage.low())
	WarCountry._sort(out)
	return out


func _exit_tree() -> void:
	if WarLand.here == field:
		WarLand.here = null


func _bulk(kind: StringName, z: int, at: Vector2, idx := -1) -> Bulk:
	var b := Bulk.new()
	b.name = String(kind) if idx < 0 else "%s_%d" % [kind, idx]
	b.idx = idx
	b.art = self
	b.kind = kind
	b.z_index = z
	b.position = at
	add_child(b)
	return b


## The director's one call at the start: the scars layer (reads the director and the crowd's Remains), the air (WarAir: clouds, the
## fires in the river) and the dawn (moves the town grade). The grade belongs to the
## town, which builds it before the art's first frame; a headless run has none and the dawn is inert.
func attach(town: Town, director: MissionDirector, crowd: Crowd) -> void:
	scars = WarScars.new().setup(field, director, crowd)
	add_child(scars)
	if bridge != null and director is CrusadeDirector:
		bridge.watch(director)
		if _ground.river != null:
			_ground.river.watch(director)
	if not WarLand.old():
		air = WarAir.new().setup(field, town, _ground.river, bridge, town_name)
		add_child(air)
		air.set_gate(_blows_left)
		bridge.fires_changed.connect(func() -> void: fire.set_posts(bridge.lit))
	dawn = WarDawn.new().setup(town, TownLook.active == Town.Look.NIGHT)


## The battle clock's progress to dawn, 0 at the start to 1 at the end (the sky brightens through the town grade).
func set_progress(p: float) -> void:
	if dawn != null:
		dawn.set_progress(p)


## A power was cast at `at`: its mark on the ground, and the wall roars.
func cast(key: String, at: Vector2) -> void:
	if scars != null:
		scars.cast(key, at)
	if cheer != null:
		cheer.burst()


## The besieged town's name on the gate's banner.
func set_town(town: String) -> void:
	town_name = town
	if _gate_node != null:
		_gate_node.queue_redraw()


## The gate by how many blows it has left: whole, scarred, a ruin.
func set_gate(blows_left: int) -> void:
	_blows_left = clampi(blows_left, 0, GATE_BLOWS)
	if fire != null and not WarLand.old():
		fire.set_gate(_blows_left)
		if air != null:
			air.set_gate(_blows_left)
	if _gate_node != null:
		_gate_node.queue_redraw()


## The plate's rectangle in screen pixels, relative to the gate node (where `_draw_gate` draws it).
static func plate_rect() -> Rect2:
	var node := Iso.ground_to_screen(Vector2(WarField.WALL.position.x, -3.0))
	if not WarLand.old():  # (it rises with the wall by half a px each px)
		return Rect2(WarCurtain.plate_at() - node, Vector2.ZERO).grow_individual(PLATE_SIZE.x * 0.5, PLATE_SIZE.y * 0.5 + PLATE_SIZE.x * 0.25, PLATE_SIZE.x * 0.5, PLATE_SIZE.y * 0.5 + PLATE_SIZE.x * 0.25)
	var mid := Iso.ground_to_screen(Vector2(WALL_FRONT_X - 0.3, 0.0)) - node
	return Rect2(mid + Vector2(PLATE_SHIFT - PLATE_SIZE.x * 0.5, -PLATE_LIFT - PLATE_SIZE.y), PLATE_SIZE)


## Which still the gate wears with `blows_left` blows to break: whole above 4, scarred from 4 to 1, a ruin once it is broken.
static func gate_sprite(blows_left: int) -> String:
	if blows_left <= 0:
		return "citadel_gate_ruins"
	return "citadel_gate_damaged" if blows_left <= GATE_BLOWS / 2 else "citadel_gate"


func gate_blows_left() -> int:
	return _blows_left


## How many layers the field is drawn in (each batched): the draw budget.
func draw_layers() -> int:
	return get_child_count()


## Where the camps' fires burn (their light pools at NIGHT): three in Halcyon's camp between the tents' row and the squads, one in each of our camps.
static func fires(_f: WarField) -> Array[Vector2]:
	var out: Array[Vector2] = [Vector2(-36.3, -7.6), Vector2(-36.3, 3.8), Vector2(-36.3, 12.4)]
	var tents := WarField.OUR_TENTS
	for i in range(0, tents.size(), 2):
		out.append((tents[i].get_center() + tents[i + 1].get_center()) * 0.5)
	return out


## The wall's torches: the gate and either side.
static func torches() -> Array[Vector2]:
	return [Vector2(34.8, -8.0), Vector2(34.8, 0.0), Vector2(34.8, 8.0)]


## Every sprite the camp node draws: {set, at} (ground feet). Pavilions on the tent blockers, ours on theirs, the standards, racks and fires.
func camp_items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var tents := WarField.TENTS
	for i in tents.size():
		out.append({"set": PAVILIONS[i], "at": tents[i].get_center()})
	for g: Vector2 in STANDARDS:
		out.append({"set": "halcyon_standard", "at": g})
	for g: Vector2 in RACKS:
		out.append({"set": "halcyon_rack", "at": g})
	var ours := WarField.OUR_TENTS
	for i in ours.size():
		out.append({"set": MILITIA[i], "at": ours[i].get_center()})
	for g in WarFieldArt.fires(field):
		out.append({"set": "camp_fire", "at": g})
	return out


## Every low sprite of the farm layer: {set, at}. Hedge bushes, stone wall pieces, our stakes in front of the line and the torch posts.
static func farm_items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for h: Dictionary in WarFarm.HEDGES:
		var i := 0
		for g: Vector2 in WarFarm.hedge_points(h):
			out.append({"set": "bush_%d" % (1 + posmod(i + roundi(g.x), 3)), "at": g})
			i += 1
	for w: Dictionary in WarFarm.WALLS:
		for g: Vector2 in WarFarm.wall_points(w):
			out.append({"set": "stone_wall_x" if w.axis == "x" else "stone_wall_y", "at": g})
	for y: float in WarFarm.STAKE_YS:
		out.append({"set": "militia_barricade_y", "at": Vector2(WarFarm.STAKE_X, y - 1.2)})
	for g: Vector2 in WarFarm.TORCH_POSTS:
		out.append({"set": "torch_post", "at": g})
	return out


## Everything that stands on the field and casts a shadow, as {set, at, up, flip} (the last two only where they count).
func _standing(country: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append_array(country)
	out.append_array(_front)
	out.append_array(_wood)
	out.append_array(WarCountry.grove())
	for list: Array in [dress, WarFieldDressing.tall(field), WarFieldDressing.low(field), camp_items(), farm_items()]:
		for d: Dictionary in list:
			if not String(d.set).begins_with("reeds_") and d.set != "camp_fire":
				out.append({"set": WarLand.picture(d.set), "at": d.at, "flip": WarLand.mirrored(d)})
	for d: Dictionary in WarFarm.STEADS:
		out.append({"set": WarFarm.stead_sprite(d), "at": d.at})
	for g: Vector2 in WarFarm.HAYSTACKS:
		out.append({"set": "haystack", "at": g + Vector2(0.0, 0.3)})
	out.append_array(WarVillage.HOUSES)
	return out


func _draw_bulk(b: Bulk) -> void:
	var o := b.position
	match b.kind:
		&"back":
			if WarLand.old():
				_layer(b, WarFieldScenery.back(), WarFieldScenery.fences().filter(func(d: Dictionary) -> bool: return d.y < 0.0), o, true)
			else:  # (the woods there are painted into the ground)
				_layer(b, [], WarCountry.fences().filter(func(d: Dictionary) -> bool: return d.y < 0.0), o, true)
		&"front":
			_layer(b, WarFieldScenery.front() if WarLand.old() else _front, WarFieldScenery.fences().filter(func(d: Dictionary) -> bool: return d.y > 0.0), o, false)
		&"camp":
			_layer(b, camp_items(), [], o, true)
		&"wood":
			_layer(b, WarFieldScenery.wood() if WarLand.old() else _wood, [], o, true)
		&"grove":
			var g: Dictionary = WarCountry.grove()[b.idx]
			WarFieldAtlas.draw(b, g.set, Vector2.ZERO)
		&"reeds":
			_layer(b, WarFieldScenery.reeds(field), [], o, true)
		&"farm":
			_layer(b, farm_items(), [], o, true)
		&"dress":
			var low: Array[Dictionary] = []
			for d: Dictionary in dress:
				if not d.tall:
					low.append(d)
			_layer(b, low, [], o, true)
		&"tall":
			WarFieldAtlas.draw(b, WarLand.picture(dress[b.idx].set), Vector2.ZERO)
		&"litter":
			for d: Dictionary in WarFieldDressing.low(field):
				WarFieldAtlas.draw(b, WarLand.picture(d.set), WarLand.foot(field, d) - o, WarLand.mirrored(d))
		&"wreck":
			var w: Dictionary = WarFieldDressing.tall(field)[b.idx]
			WarFieldAtlas.draw(b, WarLand.picture(w.set), Vector2.ZERO, WarLand.mirrored(w))
		&"stead":
			WarFieldAtlas.draw(b, WarFarm.stead_sprite(WarFarm.STEADS[b.idx]), Vector2.ZERO)
		&"house":
			WarFieldAtlas.draw(b, WarVillage.HOUSES[b.idx].set, Vector2.ZERO)
		&"hay":
			WarFieldAtlas.draw(b, "haystack", Vector2.ZERO)
		&"wall":
			_draw_wall(b)
		&"gate":
			_draw_gate(b)


## One layer's pieces back to front (x + y): the fences' posts in front of the trees on the north edge and behind them on the south.
func _layer(ci: CanvasItem, items: Array[Dictionary], fences: Array, origin: Vector2, fences_front: bool) -> void:
	var posts: Array[Dictionary] = []
	for f: Dictionary in fences:
		var x: float = f.from
		while x < f.to:
			posts.append({"set": f.set, "at": Vector2(x, f.y)})
			x += 0.5
	var list: Array[Dictionary] = items.duplicate()
	list.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return a.at.x + a.at.y < c.at.x + c.at.y)
	if not fences_front:
		for d: Dictionary in posts:
			WarFieldAtlas.draw(ci, d.set, Iso.ground_to_screen(d.at) - origin)
	for d: Dictionary in list:
		WarFieldAtlas.draw(ci, WarLand.picture(d.set), WarLand.foot(field, d) - origin)
	if fences_front:
		for d: Dictionary in posts:
			WarFieldAtlas.draw(ci, d.set, Iso.ground_to_screen(d.at) - origin)


func _wall_piece(ci: CanvasItem, sprite: String, front: Vector2, origin: Vector2, flip: bool) -> void:
	WarFieldAtlas.draw(ci, sprite, Iso.ground_to_screen(front) - origin, flip)


## The wall between the field and the town: on the old terrain the Citadel's wall piece every SEG along the east edge but the gate's, then the towers over it.
func _draw_wall(b: Bulk) -> void:
	var o := b.position
	if not WarLand.old():
		for p in WarCurtain.pieces():
			WarFieldAtlas.draw(b, p[0], (p[1] as Vector2) - o)
		return
	var m := WarField.MAP
	var ys: Array[float] = []
	var y := -1.5 * SEG
	while y > m.position.y - SEG:
		ys.append(y)
		y -= SEG
	y = 2.5 * SEG
	while y < m.end.y + SEG * 1.5:
		ys.append(y)
		y += SEG
	ys.sort()
	for yy: float in ys:
		_wall_piece(b, "citadel_wall", Vector2(WALL_FRONT_X, yy), o, true)
	# the towers stand a little east of the wall's line (their front corner), so they stand over the pieces beside them
	var towers: Array[float] = []
	towers.assign(TOWER_Y)
	towers.sort()
	for ty: float in towers:
		_wall_piece(b, "citadel_tower", Vector2(TOWER_FRONT_X, ty), o, false)


## The gate and its two flanking pieces: whole, scarred, or ruined by the blows, with the town's name on a plate above it.
func _draw_gate(b: Bulk) -> void:
	var o := b.position
	if not WarLand.old():
		for p in WarCurtain.beside_gate():
			WarFieldAtlas.draw(b, p[0], (p[1] as Vector2) - o)
		WarFieldAtlas.draw(b, WarCurtain.gate_picture(_blows_left), WarCurtain.gate_at() - o)
		if town_name != "" and _blows_left > 0:  # (it fell with the arch it hung on)
			WarCurtain.draw_plate(b, o, town_name, ThemeDB.fallback_font)
		return
	_wall_piece(b, "citadel_wall", Vector2(WALL_FRONT_X, -SEG * 0.5), o, true)
	_wall_piece(b, "citadel_wall", Vector2(WALL_FRONT_X, SEG * 1.5), o, true)
	_wall_piece(b, gate_sprite(_blows_left), Vector2(WALL_FRONT_X, SEG * 0.5), o, true)
	if town_name != "":
		var r := plate_rect()
		b.draw_rect(r, Color(0.45, 0.10, 0.10))
		b.draw_rect(r, Color(0.96, 0.88, 0.60), false, 1.0)
		var font := ThemeDB.fallback_font
		b.draw_string(font, r.position + Vector2(1.0, PLATE_SIZE.y - 2.0), town_name.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, PLATE_SIZE.x - 2.0, 7, Color(0.96, 0.88, 0.60))
