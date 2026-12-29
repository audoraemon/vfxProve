class_name WarFieldCity
extends CityDef
## The War Field as a pocket city (Crusade War §9): an 80 x 48 ground outside the besieged town's gate, nobody in it, and no fixed
## look (each crusade rolls DAY or NIGHT, WarField.look_roll()). The stream, the wood, the tents and the wall are WalkGrid blockers,
## never Structures, so no power can break one; the gate is the director's. The art is WarFieldArt (greybox).
##
## The layout depends on the night's NightVariety draw. NightVariety.of(crowd, "crusade") needs the crowd's seed, and that seed is the
## one Mission.start() hands Crowd.setup(), known before the town and the walk grid are built; so the mission calls
## draw(seed_value) (the same stream, NightVariety.seeded(seed, "crusade")) right after City.use() and before Town.build().
## by_id() builds the default field (all choices 0) for any other reader.

var field: WarField = WarField.fixed([0, 0, 0, 0, 0])
## The town named on the gatehouse banner.
var town_name := ""


func _init(f: WarField = null) -> void:
	if f != null:
		field = f


## The night's field, drawn from the stream NightVariety.of(crowd, "crusade") will be, given the same seed. Call before Town.build().
func draw(seed_value: int) -> WarField:
	field = WarField.drawn(NightVariety.seeded(seed_value, "crusade"))
	return field


func id() -> StringName: return &"crusade_field"
func pocket() -> bool: return true
## No fixed look: the crusade's roll (WarField.look_roll()) decides, like any night's.
func fixed_look() -> int: return -1
func map() -> Rect2: return WarField.MAP
func town() -> Rect2: return WarField.MAP
func citizens() -> int: return 0
func soldiers() -> int: return 0
func wishes() -> bool: return false
func exits() -> Array[Vector2]: return []
func long_steps() -> bool: return true
func districts() -> Array: return []
func structures() -> Array[Dictionary]: return []
func border() -> float: return 0.0
## The camera sees the high land north of the field (WarHighLand).
func drawn() -> Rect2: return super() if WarLand.old() else WarFieldFloor.area()
## Not a town: no crickets, birds or far-off bell (the battle's own sounds are the director's).
func town_ambience() -> bool: return false
func pocket_art() -> Node2D: return WarFieldArt.new().setup(field, town_name)
## The drawn road is WarField.road() (a polyline); CityDef.roads() is a list of Rect2 that town duties read, and a pocket has none.
func roads() -> Array: return []


## Nothing a power clears a street through (Eminent Domain, Erasing Distance): the same blockers.
func fixed_solids() -> Array[Rect2]: return blockers()


## The stream (not its ford), the wood, both camps' tents, the wall, the farms' and the village's houses (the old look too: the battle is one).
func blockers() -> Array[Rect2]:
	var out: Array[Rect2] = []
	out.append_array(field.stream())
	out.append(field.wood())
	out.append_array(field.tents())
	out.append_array(field.our_tents())
	out.append(field.wall())
	out.append_array(WarFarm.solids())
	out.append_array(WarVillage.solids())
	out.append_array(WarFieldDressing.solids(field))
	return out


## The look being built (TownLook.active, set by Town.build() before the grade and the light pools read this city).
static func _night() -> bool:
	return TownLook.active == Town.Look.NIGHT


## NIGHT is moonlight, a little paler than the town's so the field reads; DAY keeps its look's own clear, slightly warm grade. `calm` is left to the look's own (0.85), so the stream greys under the moon as the town's river does.
func look_grade() -> Dictionary:
	if not _night():
		# The high land and the woods past the map's edge are to be seen: the look's haze and sunbeams over them are thinner than round a town.
		return {} if WarLand.old() else {"haze": 0.24, "haze_start": 7.0, "haze_end": 34.0, "beam": 0.2}
	return {"lift": Vector3(0.0, 0.012, 0.045), "gain": Vector3(0.52, 0.56, 0.76), "warm": Vector3(1.08, 1.02, 0.95),
		"cool": Vector3(0.96, 1.0, 1.07), "vignette": 0.5}


## NIGHT: a fire among the tents, one more by the road in the camp, the bridge's baskets, the wall's fires (on its towers and beside the gate: these two pools stay when the
## gate falls, the light map takes none away) and the light out of the town's windows; on the old terrain a torch on the wall at the gate and either side of it.
## DAY: no light map (TownLook.light_gain).
func look_lights() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not _night():
		return out
	var old := WarLand.old()
	for g in WarFieldArt.fires(field):
		out.append({"pos": Iso.ground_to_screen(g) + Vector2(0.0, -10.0), "g": g, "radius": 70.0 if old else 124.0, "color": Color(1.0, 0.66, 0.30),
			"flicker": 1.0, "alpha": 0.75 if old else 1.0})
	for g in WarFieldArt.torches() if old else [] as Array[Vector2]:
		out.append({"pos": Iso.ground_to_screen(g) + Vector2(0.0, -WarFieldArt.WALL_H), "g": g, "radius": 54.0,
			"color": Color(1.0, 0.74, 0.40), "flicker": 0.7, "alpha": 0.6})
	if not old:
		for at in WarStoneBridge.fires(field):
			out.append({"pos": at + Vector2(0.0, 12.0), "g": Iso.screen_to_ground(at + Vector2(0.0, WarStoneBridge.HIGH)), "radius": 92.0, "color": Color(1.0, 0.70, 0.34), "flicker": 0.8, "alpha": 0.9})
		for at in WarCurtain.flames():
			out.append({"pos": at + Vector2(0.0, -2.0), "g": Vector2(WarCurtain.FACE, Iso.screen_to_ground(at).y), "radius": 78.0, "color": Color(1.0, 0.72, 0.38), "flicker": 0.8, "alpha": 0.85})
		for l: Array in WarTown.LIGHTS:
			out.append({"pos": Iso.ground_to_screen(Vector2(l[0], l[1])) + Vector2(0.0, -14.0), "g": Vector2(l[0], l[1]), "radius": l[2], "color": Color(1.0, 0.76, 0.46), "flicker": 0.25, "alpha": 0.75})
	# the torch posts along both lines, and the two burning farmsteads (a wide flickering glow)
	for g: Vector2 in WarFarm.TORCH_POSTS:
		out.append({"pos": Iso.ground_to_screen(g) + WarFarm.POST_FLAME * (1.0 if old else 0.4), "g": g, "radius": 52.0 if old else 96.0, "color": Color(1.0, 0.70, 0.34),
			"flicker": 0.8, "alpha": 0.6 if old else 0.9})
	for g: Vector2 in WarFarm.burning():
		out.append({"pos": Iso.ground_to_screen(g) + Vector2(0.0, -34.0 if old else -16.0), "g": g, "radius": 110.0 if old else 210.0, "color": Color(1.0, 0.52, 0.2),
			"flicker": 1.0, "alpha": 0.85 if old else 1.0})
	return out


func place(name: StringName) -> Vector2:
	match name:
		&"gate": return field.gate_at()
		&"ford": return field.ford().get_center()
		&"hill": return field.hill().get_center()
		&"camp": return field.camp().get_center()
	return Vector2.INF
