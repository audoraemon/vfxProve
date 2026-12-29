class_name WarAir
extends Node
## The War Field's air and firelight on the redesigned land (docs/superpowers/plans/2026-12-30-war-terrain-part4.md): the shadows of clouds drift over
## the field as they do over the towns (the colour grade draws them, TownAir's own strength and wind), and at NIGHT the fires on the bridge streak on
## the river (war_river.gdshader). It hands numbers to shaders that run anyway and draws nothing itself. Looks only; without a grade (a headless run)
## it does nothing.

## How far a fire's light glitters on the river round it (px).
const REACH := 118.0
## The river near the bridge, where the light map's light is taken off the water: from the bridge's side to this far from the crossing (ground units).
## North of it the far parapet stands before the water.
const WET_FROM := 2.3
const PARAPET := 0.55
const WET_TO := 9.0
const WET_STEP := 0.5

var drift := Vector2.ZERO
var _grade: ShaderMaterial


func setup(field: WarField, town: Town, river: WarRiver, town_name: String) -> WarAir:
	name = "Air"
	var h := absi(hash(town_name))
	drift = Vector2(h % 900, (h / 900) % 900)  # one town, one sky: two photographs of it can be compared
	var night: bool = TownLook.active == Town.Look.NIGHT
	if town != null:
		for n in town.look_nodes():
			if n is TownGrade and not "--air=off" in OS.get_cmdline_user_args():
				_grade = (n as TownGrade).mat
			elif n is TownPools:
				(n as TownPools).damp(waters(field))
	if _grade != null:
		_grade.set_shader_parameter("cloud", TownAir.CLOUD_NIGHT if night else TownAir.CLOUD_DAY)
		_grade.set_shader_parameter("cloud_drift", drift)
	if night and river != null and river.material != null:
		var l := lamps(field)
		(river.material as ShaderMaterial).set_shader_parameter("lamps", l)
		(river.material as ShaderMaterial).set_shader_parameter("lamp_count", l.size())
	set_process(_grade != null)
	return self


func _process(delta: float) -> void:
	drift += TownAir.WIND * delta
	_grade.set_shader_parameter("cloud_drift", drift)


## The fires that show in the river, for its shader: the flame (screen px), how high it burns over the water (px), how far its light glitters there.
static func lamps(field: WarField) -> PackedVector4Array:
	var out := PackedVector4Array()
	for at in WarStoneBridge.fires(field):
		out.append(Vector4(at.x, at.y, WarStoneBridge.HIGH + WarLand.SINK, REACH))
	return out


## The open water either side of the bridge (screen px), a strip each: the light map's light is taken off it (TownPools.damp()).
static func waters(field: WarField) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for side: float in [-1.0, 1.0]:
		var west := PackedVector2Array()
		var east := PackedVector2Array()
		var d := WET_FROM + (PARAPET if side < 0.0 else 0.0)
		while d <= WET_TO:
			var y := field.ford_y() + side * d
			var b := WarLand.banks(field, y)
			west.append(WarLand.on_water(Vector2(b.x, y)))
			east.append(Iso.ground_to_screen(Vector2(b.y, y)))
			d += WET_STEP
		east.reverse()
		west.append_array(east)
		out.append(west)
	return out
