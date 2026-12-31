class_name TownMood
extends Node
## The town's mood (docs/superpowers/specs/2026-12-31-drama.md): the light and the sky of the DAY and NIGHT looks follow how alarmed the town is, from
## today's calm over a cold, clouded light to a dark sky under which every fire lights its street, and to the red light, ash and embers of a town that
## breaks down. Ambience gives each mood its bed (heard_mood). It only turns the colour grade's own dials (TownGrade, town_grade.gdshader), over what
## the look, the hour, the season and the weather made of them, and asks the living air for a closed sky. Nothing in the rules reads it, and it reads
## the alarm (AlarmManager.stage), the fires and the powers' lights. Not in the
## pockets, whose light is their own. `-- --mood=off` leaves the picture as it was; `-- --mood=0` to `3` (`2.5`) holds one, `-- --mood=after` the aftermath's.

## The mood of each AlarmManager.Stage.
const OF_STAGE := [0.0, 0.5, 1.0, 2.0, 2.5, 3.0]
## Seconds from one whole mood to the next.
const STEP := 10.0
## Smaller changes than this are not handed on.
const LEAST := 0.004
## What each whole mood does, by day and by night. `hi` and `lo` multiply the light of the bright and of the dark; `sat` and `con` the saturation and the
## contrast; `edge` darkens the picture's edges (added to the vignette); `cloud` multiplies the clouds' shadows and `wide` spreads them; `shut` closes the
## sky (TownAir.closing); `blaze` is how far the fires light the streets, `fire` how far a power's flames keep their own colours (the night's grade keeps them anyway); `ash` and `embers` fill the air; `pall` hangs a haze of `pall_col` in it.
const DAY := [
	{"hi": Vector3.ONE, "lo": Vector3.ONE, "sat": 1.0, "con": 1.0, "edge": 0.0, "cloud": 1.0, "wide": 0.0, "shut": 0.0, "blaze": 0.0, "fire": 0.0, "ash": 0.0, "embers": 0.0,
		"pall": 0.0, "pall_col": Vector3(0.60, 0.60, 0.62)},
	{"hi": Vector3(0.89, 0.92, 0.98), "lo": Vector3(0.82, 0.89, 1.0), "sat": 0.78, "con": 1.02, "edge": 0.08, "cloud": 1.4, "wide": 0.07, "shut": 0.0, "blaze": 0.35, "fire": 0.3, "ash": 0.0, "embers": 0.0,
		"pall": 0.0, "pall_col": Vector3(0.50, 0.52, 0.58)},
	{"hi": Vector3(0.70, 0.71, 0.83), "lo": Vector3(0.55, 0.63, 0.86), "sat": 0.72, "con": 1.03, "edge": 0.30, "cloud": 1.4, "wide": 0.12, "shut": 0.75, "blaze": 1.0, "fire": 0.92, "ash": 0.0, "embers": 0.0,
		"pall": 0.0, "pall_col": Vector3(0.26, 0.24, 0.30)},
	{"hi": Vector3(0.93, 0.53, 0.41), "lo": Vector3(0.50, 0.31, 0.38), "sat": 0.80, "con": 1.08, "edge": 0.44, "cloud": 1.4, "wide": 0.14, "shut": 0.85, "blaze": 1.3, "fire": 0.92, "ash": 0.8, "embers": 1.0,
		"pall": 0.12, "pall_col": Vector3(0.44, 0.16, 0.10)}]
const NIGHT := [
	{"hi": Vector3.ONE, "lo": Vector3.ONE, "sat": 1.0, "con": 1.0, "edge": 0.0, "cloud": 1.0, "wide": 0.0, "shut": 0.0, "blaze": 0.0, "fire": 0.0, "ash": 0.0, "embers": 0.0,
		"pall": 0.0, "pall_col": Vector3(0.14, 0.16, 0.24)},
	{"hi": Vector3(0.93, 0.97, 1.03), "lo": Vector3(0.90, 0.95, 1.03), "sat": 0.88, "con": 1.02, "edge": 0.05, "cloud": 1.5, "wide": 0.07, "shut": 0.0, "blaze": 0.4, "fire": 0.0, "ash": 0.0, "embers": 0.0,
		"pall": 0.0, "pall_col": Vector3(0.12, 0.14, 0.22)},
	{"hi": Vector3(0.86, 0.86, 0.98), "lo": Vector3(0.80, 0.84, 1.0), "sat": 0.85, "con": 1.06, "edge": 0.14, "cloud": 1.4, "wide": 0.12, "shut": 0.6, "blaze": 0.9, "fire": 0.0, "ash": 0.0, "embers": 0.0,
		"pall": 0.0, "pall_col": Vector3(0.12, 0.11, 0.18)},
	{"hi": Vector3(1.34, 0.78, 0.60), "lo": Vector3(1.20, 0.70, 0.66), "sat": 0.92, "con": 1.10, "edge": 0.20, "cloud": 1.2, "wide": 0.12, "shut": 0.6, "blaze": 1.2, "fire": 0.0, "ash": 0.7, "embers": 1.0,
		"pall": 0.13, "pall_col": Vector3(0.30, 0.10, 0.08)}]
## The aftermath's light, over a town hardly touched and over one in ruins.
const AFTER_DAY := [
	{"hi": Vector3(1.03, 0.99, 0.94), "lo": Vector3(0.95, 0.96, 1.02), "sat": 0.92, "con": 0.98, "edge": 0.06, "cloud": 0.8, "wide": 0.0, "shut": 0.0, "blaze": 0.0, "fire": 0.0, "ash": 0.0, "embers": 0.0,
		"pall": 0.05, "pall_col": Vector3(0.86, 0.80, 0.72)},
	{"hi": Vector3(1.0, 0.94, 0.92), "lo": Vector3(0.90, 0.92, 1.04), "sat": 0.52, "con": 0.90, "edge": 0.16, "cloud": 0.6, "wide": 0.0, "shut": 0.55, "blaze": 0.45, "fire": 0.92, "ash": 0.9, "embers": 0.10,
		"pall": 0.26, "pall_col": Vector3(0.74, 0.69, 0.68)}]
const AFTER_NIGHT := [
	{"hi": Vector3(1.10, 1.08, 1.04), "lo": Vector3(1.08, 1.08, 1.04), "sat": 0.92, "con": 0.98, "edge": 0.0, "cloud": 0.8, "wide": 0.0, "shut": 0.0, "blaze": 0.0, "fire": 0.0, "ash": 0.0, "embers": 0.0,
		"pall": 0.05, "pall_col": Vector3(0.34, 0.38, 0.50)},
	{"hi": Vector3(1.24, 1.16, 1.06), "lo": Vector3(1.20, 1.14, 1.04), "sat": 0.58, "con": 0.94, "edge": 0.06, "cloud": 0.6, "wide": 0.0, "shut": 0.5, "blaze": 0.6, "fire": 0.0, "ash": 0.9, "embers": 0.18,
		"pall": 0.26, "pall_col": Vector3(0.36, 0.36, 0.42)}]
## Seconds for the light to turn to the aftermath's.
const TURN := 2.5
## The fires that light the streets: at most so many, looked for so often (seconds); a whole one's reach (world px), and what a small one has of it.
const BLAZES := 8
## A power's own fire lights the streets under a dark day sky too (the night has its light map): the strongest few, softer than a burning house, and
## over a little more than the ground its light reaches.
const POWER_BLAZES := 4
const POWER_SHARE := 0.6
const POWER_REACH := 1.5
## A power that darkens the picture (Impact.dim, the storm's cloud) finds it dark already: by day the mood gives so much of the light back. Under the
## emergency's cold light a storm looks as it should, so there it gives back little.
const DIM_BACK := 1.2
const CLOUD_BACK := Vector2(0.10, 0.55)
const LOOK := 0.25
const REACH := 140.0
const SMALL := 0.55

## What Ambience hears of it: the mood (0-3), how far the light has turned to the aftermath's (0-1), and how grim that is. All 0 without a mood.
static var heard_mood := 0.0
static var heard_after := 0.0
static var heard_grim := 0.0

static var _flag := ""
static var _read := false

var town: Town
var crowd: Crowd
var grade: TownGrade
var night := false
## Where the light is between the moods, and where it goes.
var mood := 0.0
var goal := 0.0
## The aftermath: how far the light has turned to it (0-1), and how grim it is (0-1); `ending`: it turns.
var after := 0.0
var grim := 0.0
var ending := false
var _base := {}
var _sent := {}
var _look_in := 0.0
var _town_blazes := PackedVector4Array()
var _blazes := 0
var _by_power := false


static func flag() -> String:
	if not _read:
		_read = true
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--mood="):
				_flag = a.trim_prefix("--mood=")
	return _flag


static func on(look = TownLook.active) -> bool:
	return flag() != "off" and look != Town.Look.CURRENT and not City.current().pocket()


func setup(t: Town, grade_node: TownGrade, look_value: int) -> TownMood:
	name = "TownMood"
	town = t
	grade = grade_node
	night = look_value == Town.Look.NIGHT
	for k: String in ["warm", "cool", "saturation", "contrast", "vignette", "cloud"]:
		var v: Variant = grade.mat.get_shader_parameter(k)
		_base[k] = v if v != null else {"warm": Vector3.ONE, "cool": Vector3.ONE, "saturation": 1.0, "contrast": 1.0, "vignette": 0.0, "cloud": 0.0}[k]
	if flag().is_valid_float():
		mood = clampf(flag().to_float(), 0.0, 3.0)
	elif flag() == "after":
		after = 1.0
		grim = 1.0
		ending = true
	return self


## The aftermath begins over a town `how_grim` (0-1) hit.
func end_with(how_grim: float) -> void:
	grim = clampf(how_grim, 0.0, 1.0)
	ending = true


## The dials at `m` (0-3) by day or by night.
static func at_mood(m: float, by_night: bool) -> Dictionary:
	var keys: Array = NIGHT if by_night else DAY
	var i := clampi(int(m), 0, keys.size() - 2)
	return mixed(keys[i], keys[i + 1], clampf(m - i, 0.0, 1.0))


static func mixed(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var out := {}
	for key: String in a:
		out[key] = (a[key] as Vector3).lerp(b[key], k) if a[key] is Vector3 else lerpf(a[key], b[key], k)
	return out


func _process(delta: float) -> void:
	step(delta)
	heard_mood = mood
	heard_after = after
	heard_grim = grim


func _exit_tree() -> void:
	heard_mood = 0.0
	heard_after = 0.0
	heard_grim = 0.0


func step(delta: float) -> void:
	if not flag().is_valid_float() and flag() != "after":
		goal = float(OF_STAGE[crowd.alarms.stage]) if is_instance_valid(crowd) and crowd.alarms != null else 0.0
		mood = move_toward(mood, goal, delta / STEP)
		after = move_toward(after, 1.0 if ending else 0.0, delta / TURN)
	var now := at_mood(mood, night)
	if after > 0.0:
		var keys: Array = AFTER_NIGHT if night else AFTER_DAY
		now = mixed(now, mixed(keys[0], keys[1], grim), smoothstep(0.0, 1.0, after))
	var back := light_back()
	if back > 0.0:
		now.hi *= 1.0 + back
		now.lo *= 1.0 + back
	_send(now)
	_look_in -= delta
	var powers := power_blazes(float(now.blaze))
	if _look_in <= 0.0:
		_look_in = LOOK
		_town_blazes = blazes(float(now.blaze))
	elif powers.is_empty() and not _by_power:
		return
	_by_power = not powers.is_empty()
	_light_streets(powers)


func _send(now: Dictionary) -> void:
	var same := not _sent.is_empty()
	for k: String in now:
		if not same:
			break
		same = (now[k] as Vector3).distance_to(_sent[k]) < LEAST if now[k] is Vector3 else absf(now[k] - _sent[k]) < LEAST
	if same:
		return
	_sent = now
	if is_instance_valid(town) and is_instance_valid(town.air):
		town.air.closing = float(now.shut)
	if not is_instance_valid(grade) or grade.mat == null:
		return
	var m := grade.mat
	m.set_shader_parameter("warm", (_base.warm as Vector3) * (now.hi as Vector3))
	m.set_shader_parameter("cool", (_base.cool as Vector3) * (now.lo as Vector3))
	m.set_shader_parameter("saturation", float(_base.saturation) * float(now.sat))
	m.set_shader_parameter("contrast", float(_base.contrast) * float(now.con))
	m.set_shader_parameter("vignette", minf(float(_base.vignette) + float(now.edge), 0.85))
	m.set_shader_parameter("cloud", minf(float(_base.cloud) * float(now.cloud), 0.6))
	m.set_shader_parameter("cloud_wide", now.wide)
	m.set_shader_parameter("keep_fire", now.fire)
	m.set_shader_parameter("ash", now.ash)
	m.set_shader_parameter("embers", now.embers)
	m.set_shader_parameter("pall", now.pall)
	m.set_shader_parameter("pall_col", now.pall_col)


## The light of the fires on the streets round them (the shader's blaze_on()): [world px x, y, reach, strength], a power's before the town's.
func _light_streets(powers: PackedVector4Array) -> void:
	if not is_instance_valid(grade) or grade.mat == null:
		return
	var list := powers.duplicate()
	list.append_array(_town_blazes.slice(0, BLAZES - list.size()))
	if list.is_empty() and _blazes == 0:
		return
	_blazes = list.size()
	grade.mat.set_shader_parameter("blaze_count", _blazes)
	if _blazes > 0:
		list.resize(BLAZES)
		grade.mat.set_shader_parameter("blaze_at", list)


## How much light the mood gives back by day while a power darkens the picture, as a share of it.
func light_back() -> float:
	if night or not is_instance_valid(grade) or not is_instance_valid(grade.lights):
		return 0.0
	return back_for(mood, grade.lights.dimmed, TownAir.wrath_cloud)


static func back_for(m: float, dimmed: float, cloud: float) -> float:
	return maxf(dimmed * DIM_BACK, cloud * lerpf(CLOUD_BACK.x, CLOUD_BACK.y, smoothstep(2.0, 3.0, m))) * smoothstep(0.5, 2.0, m)


## The warm lights of the powers at work (never a bolt's or a beam's cold one), by day, the strongest first.
func power_blazes(share: float) -> PackedVector4Array:
	if night or share <= 0.01 or not is_instance_valid(grade) or not is_instance_valid(grade.lights):
		return PackedVector4Array()
	var out: Array[Vector4] = []
	for l in grade.lights._dynamic:
		if is_instance_valid(l.quad) and not (l.quad as CanvasItem).visible:
			continue  # (its power draws its own light on the ground, as Dominion's windows do: a lamp on top would wash that out)
		var c: Color = l.color
		var strength := clampf(float(l.intensity), 0.0, 1.0)
		if strength > 0.05 and c.r > c.b * 1.25:
			var at := Iso.ground_to_screen(l.pos)
			out.append(Vector4(at.x, at.y, maxf(Iso.radius_to_screen(float(l.radius)).x * POWER_REACH, 60.0), POWER_SHARE * share * strength))
	if out.size() > 1:
		out.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.w * a.z > b.w * b.z)
		out.resize(mini(out.size(), POWER_BLAZES))
	return PackedVector4Array(out)


## The burning buildings and ground, those that light most of the picture first.
func blazes(share: float) -> PackedVector4Array:
	if share <= 0.01 or not is_instance_valid(crowd) or crowd.fires == null:
		return PackedVector4Array()
	var out: Array[Vector4] = []
	for s: Variant in crowd.fires.fires:
		if is_instance_valid(s):
			# (from the foot of its walls on the near side: a burning house lights the street before it more than the roofs behind)
			var foot: Rect2 = (s as Structure).footprint
			out.append(_blaze(Iso.ground_to_screen(foot.get_center() + foot.size * 0.3), float(crowd.fires.fires[s].intensity), share))
	for p: GroundFire in crowd.fires.patches:
		out.append(_blaze(Iso.ground_to_screen(p.at), p.strength * 0.6, share))
	if out.size() > BLAZES - POWER_BLAZES:
		var eye := Person.view.get_center()  # (screen px of the world, where the camera looks)
		out.sort_custom(func(a: Vector4, b: Vector4) -> bool: return Vector2(a.x, a.y).distance_to(eye) - a.z < Vector2(b.x, b.y).distance_to(eye) - b.z)
		out.resize(mini(out.size(), BLAZES))
	return PackedVector4Array(out)


static func _blaze(at: Vector2, level: float, share: float) -> Vector4:
	return Vector4(at.x, at.y, REACH * lerpf(SMALL, 1.0, clampf(level, 0.0, 1.0)), share * smoothstep(0.0, 0.5, level))
