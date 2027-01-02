class_name WarAir
extends Node
## The War Field's air and firelight on the redesigned land (docs/superpowers/plans/2026-12-30-war-terrain-part4.md): the shadows of clouds drift over
## the field as they do over the towns (the colour grade draws them, on TownAir's wind), and at NIGHT the fires on the bridge glitter in
## the river (war_river.gdshader), fade as the dawn comes, and go out with the gate or the ground under them. It hands numbers to shaders that run
## anyway and draws nothing itself. Looks only.

## How dark a cloud's shadow is, by day and by moonlight: lighter than a town's (TownAir.CLOUD_DAY), or the men in it would stand out much less.
const CLOUD_DAY := 0.16
const CLOUD_NIGHT := 0.14
## How far a fire's light glitters on the river round it (px).
const REACH := 118.0
## The river near the bridge, where the light map's light is taken off the water: from the bridge's side to this far from the crossing (ground units).
## North of it the far parapet stands before the water.
const WET_FROM := 2.3
const PARAPET := 0.55
const WET_TO := 9.0
const WET_STEP := 0.5
## A pool this near the fire that went out goes dark with it (ground units).
const POOL := 0.5

var field: WarField
var drift := Vector2.ZERO
var _grade: ShaderMaterial
var _water: ShaderMaterial
var _clouds := false
var _bridge: WarStoneBridge
## The light map's strength at the start of the night, and the share of it the river shows now.
var _full := 0.0
var _share := 1.0
## The fires that are out: the ground point of each one's pool -> the dim laid over it (TownPools.dim()).
var _dark := {}
## The same dims by who laid them: fires that are out, not darkness that puts others out (WarTorches).
static var doused := {}


func setup(f: WarField, town: Town, river: WarRiver, bridge: WarStoneBridge, town_name: String) -> WarAir:
	name = "Air"
	field = f
	var h := absi(hash(town_name))
	drift = Vector2(h % 900, (h / 900) % 900)  # one town, one sky: two photographs of it can be compared
	var night: bool = TownLook.active == Town.Look.NIGHT
	if town != null:
		for n in town.look_nodes():
			if n is TownGrade:
				_grade = (n as TownGrade).mat
			elif n is TownPools:
				(n as TownPools).damp(waters(field))
	if _grade != null and not "--air=off" in OS.get_cmdline_user_args():
		_clouds = true
		_grade.set_shader_parameter("cloud", CLOUD_NIGHT if night else CLOUD_DAY)
		_grade.set_shader_parameter("cloud_drift", drift)
	if night:
		_bridge = bridge
		if _grade != null:
			_full = float(_grade.get_shader_parameter("light_gain"))
			if WarNight.on:
				_grade.set_shader_parameter("light_knee", WarNight.KNEE)
		if river != null:
			_water = river.material as ShaderMaterial
		if bridge != null:
			bridge.fires_changed.connect(_on_fires)
		_on_fires()
	set_process(_grade != null)
	return self


## Whether clouds drift over the field.
func clouded() -> bool:
	return _clouds


func _process(delta: float) -> void:
	if _clouds:
		drift += TownAir.WIND * delta
		_grade.set_shader_parameter("cloud_drift", drift)
	if _water != null and _full > 0.0:
		var share := float(_grade.get_shader_parameter("light_gain")) / _full  # (WarDawn lowers it as the sky brightens)
		if absf(share - _share) > 0.01:
			_share = share
			_water.set_shader_parameter("lamp_light", share)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for g: Vector2 in _dark:
			TownPools.undim(_dark[g])
			doused.erase(_dark[g])


## The gate has `blows_left` left: the light of a bracket that fell goes with it.
func set_gate(blows_left: int) -> void:
	var left := WarCurtain.flames(blows_left)
	for at in WarCurtain.flames():
		_douse(WarCurtain.flame_ground(at), not left.has(at))


func _on_fires() -> void:
	var l := lamps(field, _bridge)
	if _water != null:
		_water.set_shader_parameter("lamps", l)
		_water.set_shader_parameter("lamp_count", l.size())
	for i in l.size():
		_douse(WarStoneBridge.post_ground(field, i), l[i].w == 0.0)


## Takes the light of the pool at `g` off the light map, or gives it back.
func _douse(g: Vector2, out: bool) -> void:
	if out and not _dark.has(g):
		_dark[g] = hash([get_instance_id(), g])
		doused[_dark[g]] = true
		TownPools.dim(_dark[g], g, POOL, 1.0)
	elif not out and _dark.has(g):
		TownPools.undim(_dark[g])
		doused.erase(_dark[g])
		_dark.erase(g)


## The bridge's fires for the river's shader: the flame (screen px), how high it burns over the water (px), how far its light glitters there (0: it
## is out).
static func lamps(f: WarField, bridge: WarStoneBridge = null) -> PackedVector4Array:
	var out := PackedVector4Array()
	var at := WarStoneBridge.fires(f)
	for i in at.size():
		out.append(Vector4(at[i].x, at[i].y, WarStoneBridge.HIGH + WarLand.SINK, REACH if bridge == null or bridge.lit[i] else 0.0))
	return out


## The open water either side of the bridge (screen px), a strip each: the light map's light is taken off it (TownPools.damp()).
static func waters(f: WarField) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for side: float in [-1.0, 1.0]:
		var west := PackedVector2Array()
		var east := PackedVector2Array()
		var d := WET_FROM + (PARAPET if side < 0.0 else 0.0)
		while d <= WET_TO:
			var y := f.ford_y() + side * d
			var b := WarLand.banks(f, y)
			west.append(WarLand.on_water(Vector2(b.x, y)))
			east.append(Iso.ground_to_screen(Vector2(b.y, y)))
			d += WET_STEP
		east.reverse()
		west.append_array(east)
		out.append(west)
	return out
