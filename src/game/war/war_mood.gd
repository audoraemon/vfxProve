class_name WarMood
extends TownMood
## The war's mood (docs/superpowers/specs/2027-01-02-war-drama.md): the light and the sky over the War Field follow the battle, from today's clear light while the host comes, over a closing sky once the
## lines have met, to a red one with ash and embers for the last charge; won, the clouds open, lost, it goes grey. Light stays on the fight: a break in the clouds lies over the men at the blade and goes with them
## (the grade's gap_*), because on a dark field nobody tells a man from the ground. It lays its dials over WarDawn's light and reads the battle; nothing reads it, and no light of it is in LightField.
## `-- --war-mood=off` leaves the light as it was, `--war-mood=0` to `3` (`2.5`) holds one, `--war-mood=won` and `lost` the end's.

## The mood at each turn of the battle: the second wave's horn, the lines at each other's throat, both sides worn down to the last wave's call, the call itself, and the charge.
const AT_HORN := 0.5
const AT_MEET := 1.0
const AT_WORN := 2.0
const AT_CALL := 2.5
const AT_CHARGE := 3.0
## The line is broken or half the gate is gone: no better than this.
const AT_BREACH := 2.3
## Seconds from one whole mood to the next, and for the light to turn at the end.
const WAR_STEP := 9.0
const WAR_TURN := 4.0
## So many at the blade and the lines have met.
const MEET := 8
## So many squads are asked a frame whether they fight; the break in the clouds goes after the fight so fast (share a second).
const ASKED := 4
## The dials move over many seconds, so they are set every so many seconds only, and oftener while a god's power dims the picture or lights it; the break in the clouds drifts at every frame.
const EVERY := 0.08
const EVERY_BY_POWER := 0.025
const DRIFT := 0.55
## The break's reach beyond the men (world px), and the least and the most of its length to either side (ground units).
const GAP_REACH := 225.0
## How much of the colours the mood has taken comes back in it.
const GAP_COLOUR := 0.4
const GAP_LEAST := 2.0
const GAP_MOST := 11.0
## A burning farm's and a haystack's light on the ground: reach (world px) and strength.
const FARM_LIGHT := Vector2(210.0, 0.85)
const HAY_LIGHT := Vector2(150.0, 0.75)

## As TownMood's, and `gap`: how far the break in the clouds gives the light back, `gap_tint`: its colour, `smoke`: how far the columns have grown (WarFire.grow()).
const WAR_DAY := [
	{"hi": Vector3.ONE, "lo": Vector3.ONE, "sat": 1.0, "con": 1.0, "edge": 0.0, "cloud": 1.0, "wide": 0.0, "shut": 0.0, "blaze": 0.0, "fire": 0.0, "ash": 0.0, "embers": 0.0,
		"pall": 0.0, "pall_col": Vector3(0.60, 0.60, 0.62), "gap": 0.0, "gap_tint": Vector3.ONE, "smoke": 0.0},
	{"hi": Vector3(0.84, 0.85, 0.92), "lo": Vector3(0.70, 0.75, 0.90), "sat": 0.82, "con": 1.03, "edge": 0.14, "cloud": 2.0, "wide": 0.10, "shut": 0.0, "blaze": 0.5, "fire": 0.4, "ash": 0.0, "embers": 0.0,
		"pall": 0.03, "pall_col": Vector3(0.42, 0.42, 0.48), "gap": 0.85, "gap_tint": Vector3(1.04, 1.01, 0.95), "smoke": 0.35},
	{"hi": Vector3(0.72, 0.71, 0.80), "lo": Vector3(0.58, 0.63, 0.84), "sat": 0.74, "con": 1.05, "edge": 0.28, "cloud": 2.2, "wide": 0.14, "shut": 0.0, "blaze": 1.0, "fire": 0.9, "ash": 0.15, "embers": 0.1,
		"pall": 0.06, "pall_col": Vector3(0.32, 0.29, 0.33), "gap": 0.85, "gap_tint": Vector3(1.02, 0.97, 0.90), "smoke": 0.75},
	{"hi": Vector3(0.96, 0.62, 0.47), "lo": Vector3(0.60, 0.42, 0.48), "sat": 0.84, "con": 1.08, "edge": 0.38, "cloud": 1.9, "wide": 0.14, "shut": 0.0, "blaze": 1.3, "fire": 0.92, "ash": 0.55, "embers": 0.8,
		"pall": 0.09, "pall_col": Vector3(0.44, 0.18, 0.12), "gap": 0.82, "gap_tint": Vector3(1.07, 0.94, 0.80), "smoke": 1.0}]
const WAR_NIGHT := [
	{"hi": Vector3.ONE, "lo": Vector3.ONE, "sat": 1.0, "con": 1.0, "edge": 0.0, "cloud": 1.0, "wide": 0.0, "shut": 0.0, "blaze": 0.0, "fire": 0.0, "ash": 0.0, "embers": 0.0,
		"pall": 0.0, "pall_col": Vector3(0.14, 0.16, 0.24), "gap": 0.0, "gap_tint": Vector3.ONE, "smoke": 0.0},
	{"hi": Vector3(0.95, 0.98, 1.03), "lo": Vector3(0.90, 0.95, 1.03), "sat": 0.92, "con": 1.02, "edge": 0.05, "cloud": 1.6, "wide": 0.08, "shut": 0.0, "blaze": 0.35, "fire": 0.0, "ash": 0.0, "embers": 0.0,
		"pall": 0.0, "pall_col": Vector3(0.12, 0.14, 0.22), "gap": 0.9, "gap_tint": Vector3(1.10, 1.13, 1.18), "smoke": 0.35},
	{"hi": Vector3(0.90, 0.89, 0.98), "lo": Vector3(0.84, 0.86, 1.0), "sat": 0.88, "con": 1.05, "edge": 0.12, "cloud": 1.6, "wide": 0.12, "shut": 0.0, "blaze": 0.7, "fire": 0.0, "ash": 0.1, "embers": 0.25,
		"pall": 0.03, "pall_col": Vector3(0.13, 0.11, 0.17), "gap": 0.9, "gap_tint": Vector3(1.12, 1.12, 1.14), "smoke": 0.75},
	{"hi": Vector3(1.26, 0.80, 0.66), "lo": Vector3(1.14, 0.74, 0.72), "sat": 0.94, "con": 1.08, "edge": 0.16, "cloud": 1.3, "wide": 0.12, "shut": 0.0, "blaze": 1.0, "fire": 0.0, "ash": 0.5, "embers": 0.9,
		"pall": 0.08, "pall_col": Vector3(0.30, 0.10, 0.08), "gap": 0.35, "gap_tint": Vector3(1.12, 1.05, 1.0), "smoke": 1.0}]
## The end's light: won, and lost.
const END_DAY := [
	{"hi": Vector3(1.10, 1.01, 0.86), "lo": Vector3(0.98, 0.95, 0.96), "sat": 1.0, "con": 1.02, "edge": 0.05, "cloud": 0.9, "wide": 0.0, "shut": 0.0, "blaze": 0.3, "fire": 0.5, "ash": 0.15, "embers": 0.15,
		"pall": 0.05, "pall_col": Vector3(0.90, 0.78, 0.56), "gap": 0.0, "gap_tint": Vector3.ONE, "smoke": 0.8},
	{"hi": Vector3(0.80, 0.78, 0.82), "lo": Vector3(0.68, 0.70, 0.80), "sat": 0.48, "con": 0.96, "edge": 0.30, "cloud": 1.6, "wide": 0.14, "shut": 0.0, "blaze": 0.7, "fire": 0.9, "ash": 0.9, "embers": 0.15,
		"pall": 0.18, "pall_col": Vector3(0.50, 0.47, 0.48), "gap": 0.0, "gap_tint": Vector3.ONE, "smoke": 1.0}]
const END_NIGHT := [
	{"hi": Vector3(1.20, 1.10, 1.0), "lo": Vector3(1.12, 1.08, 1.02), "sat": 1.0, "con": 1.0, "edge": 0.0, "cloud": 0.8, "wide": 0.0, "shut": 0.0, "blaze": 0.35, "fire": 0.0, "ash": 0.1, "embers": 0.3,
		"pall": 0.03, "pall_col": Vector3(0.40, 0.36, 0.40), "gap": 0.0, "gap_tint": Vector3.ONE, "smoke": 0.8},
	{"hi": Vector3(0.92, 0.92, 0.98), "lo": Vector3(0.90, 0.92, 0.98), "sat": 0.58, "con": 0.96, "edge": 0.16, "cloud": 1.2, "wide": 0.10, "shut": 0.0, "blaze": 0.6, "fire": 0.0, "ash": 0.9, "embers": 0.2,
		"pall": 0.16, "pall_col": Vector3(0.24, 0.24, 0.30), "gap": 0.0, "gap_tint": Vector3.ONE, "smoke": 1.0}]

static var _war_flag := ""
static var _war_read := false

## Whether the lines have met in this battle.
var met := false
## The break in the clouds: its two ends (world px) and how far it has opened (0-1).
var gap_line := Vector4.ZERO
var opened := 0.0
var _gap_goal := Vector4.ZERO
var _gap_wanted := false
var _dref: WeakRef
var _dawn: WarDawn
var _fire: WarFire
## The fight is looked for a few squads a frame: which comes next, and [the middles of those at blows, how many men].
var _look_at := 0
var _seen := PackedVector2Array()
var _seen_n := 0
var _cloud := 0.0
var _owed := 0.0
var _drifted := 0.0
var _gap_sent := Vector4.INF
var _gap_share := -1.0


static func war_flag() -> String:
	if not _war_read:
		_war_read = true
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--war-mood="):
				_war_flag = a.trim_prefix("--war-mood=")
	return _war_flag


static func wanted() -> bool:
	return war_flag() != "off"


## `cloud`: how dark WarAir's clouds are on a calm field.
func watch(d: MissionDirector, sky: WarDawn, flames: WarFire, cloud: float) -> WarMood:
	name = "WarMood"
	_dref = weakref(d) if d != null else null
	_dawn = sky
	_fire = flames
	_cloud = cloud
	grade = sky.grade
	night = sky.night
	_base = {"contrast": 1.0}
	if grade != null and grade.mat != null:
		var c: Variant = grade.mat.get_shader_parameter("contrast")
		_base.contrast = float(c) if c != null else 1.0
	sky.mood = self
	var held := war_flag()
	if held.is_valid_float():
		mood = clampf(held.to_float(), 0.0, 3.0)
	elif held == "won" or held == "lost":
		after = 1.0
		grim = 1.0 if held == "lost" else 0.0
		ending = true
	set_process(grade != null and grade.mat != null)
	return self


func _process(delta: float) -> void:
	_owed += delta
	if _owed < (EVERY_BY_POWER if _power_at_work() else EVERY):
		_drift(delta)
		_drifted += delta
		return
	var owed := _owed
	_owed = 0.0
	step(owed)


func _power_at_work() -> bool:
	return _by_power or (is_instance_valid(grade) and is_instance_valid(grade.lights) and grade.lights.dimmed > 0.0)


func _exit_tree() -> void:
	pass  # (what Ambience hears of a town's mood is none of the field's)


func _director() -> CrusadeDirector:
	return _dref.get_ref() as CrusadeDirector if _dref != null else null


## The mood a battle is in: `horn`: the second wave is called; `has_met`; `spirit`: of the side that has less (0-100); `charge`: WarLastCharge.State; `breach`: the line is broken or the gate half gone.
static func goal_of(horn: bool, has_met: bool, spirit: float, charge: int, breach: bool) -> float:
	var out := AT_HORN if horn else 0.0
	if has_met:
		out = lerpf(AT_MEET, AT_WORN, clampf(inverse_lerp(100.0, WarLastCharge.CALL_SPIRIT, spirit), 0.0, 1.0))
	if breach:
		out = maxf(out, AT_BREACH)
	if charge == WarLastCharge.State.CALLED:
		out = maxf(out, AT_CALL)
	elif charge > WarLastCharge.State.CALLED:
		out = AT_CHARGE
	return out


## How much of the sun still flashes on steel: all of it under the open sky, hardly any once it has closed, and some again in the last red light.
func sun() -> float:
	return clampf(1.0 - 0.9 * mood, 0.1, 1.0) + 0.35 * clampf(mood - AT_WORN, 0.0, 1.0)


static func war_mood(m: float, by_night: bool) -> Dictionary:
	var keys: Array = WAR_NIGHT if by_night else WAR_DAY
	var i := clampi(int(m), 0, keys.size() - 2)
	return mixed(keys[i], keys[i + 1], clampf(m - i, 0.0, 1.0))


## The dials now, the end's among them.
func dials() -> Dictionary:
	var now := war_mood(mood, night)
	if after > 0.0:
		now = mixed(now, (END_NIGHT if night else END_DAY)[1 if grim > 0.5 else 0], smoothstep(0.0, 1.0, after))
	return now


func step(delta: float) -> void:
	var d := _director()
	var held := war_flag() != ""
	if d != null:
		_look_for_fight(d)
	if d != null and not held:
		if d.phase != CrusadeDirector.Phase.BATTLE and not ending:
			end_with(0.0 if d.phase == CrusadeDirector.Phase.WON else 1.0)
		if not ending:
			goal = goal_of(d.second_called(), met, minf(d.morale.theirs, d.morale.ours), d.last_charge.state if d.last_charge != null else 0, d.breached())
		mood = move_toward(mood, goal, delta / WAR_STEP)
		after = move_toward(after, 1.0 if ending else 0.0, delta / WAR_TURN)
	var now := dials()
	var back := light_back()
	if back > 0.0:
		now.hi *= 1.0 + back
		now.lo *= 1.0 + back
	_send(now)
	_open_gap(delta, now)
	if _fire != null:
		_fire.grow(float(now.smoke))
	_look_in -= delta
	var powers := power_blazes(float(now.blaze))
	if _look_in <= 0.0:
		_look_in = LOOK
		_town_blazes = _field_blazes(float(now.blaze))
	elif powers.is_empty() and not _by_power:
		return
	_by_power = not powers.is_empty()
	_light_streets(powers)


## WarDawn's values under the mood: what it writes for the light, the colours and the picture's edge.
func over(vals: Dictionary) -> Dictionary:
	if _sent.is_empty():
		return vals
	var out := vals.duplicate()
	out.warm = (vals.get("warm", Vector3.ONE) as Vector3) * (_sent.hi as Vector3)
	out.cool = (vals.get("cool", Vector3.ONE) as Vector3) * (_sent.lo as Vector3)
	out.saturation = float(vals.get("saturation", 1.0)) * float(_sent.sat)
	out.vignette = minf(float(vals.get("vignette", 0.0)) + float(_sent.edge), 0.85)
	return out


func _send(now: Dictionary) -> void:
	var same := not _sent.is_empty()
	for k: String in now:
		if not same:
			break
		same = (now[k] as Vector3).distance_to(_sent[k]) < LEAST if now[k] is Vector3 else absf(now[k] - _sent[k]) < LEAST
	if same:
		return
	_sent = now
	if _dawn != null:
		_dawn.write()
	if not is_instance_valid(grade) or grade.mat == null:
		return
	var m := grade.mat
	m.set_shader_parameter("contrast", float(_base.contrast) * float(now.con))
	m.set_shader_parameter("cloud", minf(_cloud * float(now.cloud), 0.6))
	for k: String in ["ash", "embers", "pall", "pall_col"]:
		m.set_shader_parameter(k, now[k])
	m.set_shader_parameter("cloud_wide", now.wide)
	m.set_shader_parameter("keep_fire", now.fire)
	# What the break gives back: the light the mood has taken, in the break's own colour.
	m.set_shader_parameter("gap_hi", Vector3.ONE / (now.hi as Vector3).max(Vector3(0.2, 0.2, 0.2)) * (now.gap_tint as Vector3))
	m.set_shader_parameter("gap_sat", lerpf(1.0, 1.0 / maxf(float(now.sat), 0.3), GAP_COLOUR))
	m.set_shader_parameter("gap_lo", Vector3.ONE / (now.lo as Vector3).max(Vector3(0.2, 0.2, 0.2)) * (now.gap_tint as Vector3))


## Where the men at the blade are: a few squads are asked each frame, and when all have answered the break's goal is laid over them.
func _look_for_fight(d: CrusadeDirector) -> void:
	var ours := d.ours.size()
	var all := ours + d.halcyon.size()
	for i in mini(ASKED, all - _look_at):
		var sq: WarSquad = d.ours[_look_at] if _look_at < ours else d.halcyon[_look_at - ours]
		var s := sq.fight_sum()
		if s.z > 0.0:
			_seen.append(Vector2(s.x, s.y) / s.z)
			_seen_n += int(s.z)
		_look_at += 1
	if _look_at < all:
		return
	var at := _seen
	var n := _seen_n
	_look_at = 0
	_seen = PackedVector2Array()
	_seen_n = 0
	if n >= MEET:
		met = true
	_gap_wanted = n >= MEET and d.phase == CrusadeDirector.Phase.BATTLE
	if not _gap_wanted:
		return
	var goal_line := band(at)
	if opened <= 0.0:
		gap_line = goal_line
	_gap_goal = goal_line


## The band (world px, from end to end) that lies over the ground points `at`, along the way they are spread.
static func band(at: PackedVector2Array) -> Vector4:
	var mid := Vector2.ZERO
	for p in at:
		mid += p / float(at.size())
	var xx := 0.0
	var yy := 0.0
	var xy := 0.0
	for p in at:
		var v := p - mid
		xx += v.x * v.x
		yy += v.y * v.y
		xy += v.x * v.y
	var along := Vector2.from_angle(0.5 * atan2(2.0 * xy, xx - yy)) if at.size() > 1 and xx + yy > 0.5 else Vector2.DOWN
	if along.y < 0.0:
		along = -along
	var half := GAP_LEAST
	for p in at:
		half = maxf(half, absf((p - mid).dot(along)))
	half = minf(half, GAP_MOST)
	var a := Iso.ground_to_screen(mid - along * half)
	var b := Iso.ground_to_screen(mid + along * half)
	return Vector4(a.x, a.y, b.x, b.y)


func _open_gap(delta: float, now: Dictionary) -> void:
	opened = move_toward(opened, 1.0 if _gap_wanted else 0.0, delta / 3.0)
	var share := float(now.gap) * smoothstep(0.0, 1.0, opened)
	if is_instance_valid(grade) and grade.mat != null and (absf(share - _gap_share) > 0.002 or (share == 0.0 and _gap_share != 0.0)):
		_gap_share = share
		grade.mat.set_shader_parameter("gap_open", share)
		grade.mat.set_shader_parameter("gap_reach", GAP_REACH)
	_drift(maxf(delta - _drifted, 0.0))
	_drifted = 0.0


## The break goes after the fight.
func _drift(delta: float) -> void:
	if opened <= 0.0:
		return
	if gap_line.distance_squared_to(_gap_goal) > 0.01:
		gap_line = gap_line.lerp(_gap_goal, 1.0 - exp(-DRIFT * delta))
	if _gap_share > 0.0 and (_gap_sent == Vector4.INF or gap_line.distance_squared_to(_gap_sent) > 1.0) and is_instance_valid(grade) and grade.mat != null:
		_gap_sent = gap_line
		grade.mat.set_shader_parameter("gap_line", gap_line)


## The farms, the haystacks and the wrecks that burn, and their light on the ground.
func _field_blazes(share: float) -> PackedVector4Array:
	var out := PackedVector4Array()
	if share <= 0.01:
		return out
	for g in WarFarm.burning():
		var at := Iso.ground_to_screen(g)
		out.append(Vector4(at.x, at.y, FARM_LIGHT.x, FARM_LIGHT.y * share))
	if _fire != null:
		for h in _fire.hay_burns():
			out.append(Vector4(h.x, h.y, HAY_LIGHT.x, HAY_LIGHT.y * share * h.z))
		for s in _fire.stead_fires():
			out.append(Vector4(s.x, s.y, FARM_LIGHT.x, FARM_LIGHT.y * share * s.z))
	if is_inside_tree():
		for n in get_tree().get_nodes_in_group(WarEngineBody.LEFT):
			var b := n as WarEngineBody
			if b != null and b.burnt >= 0.0 and b.gone < 0.0 and out.size() < BLAZES - POWER_BLAZES:
				out.append(Vector4(b.global_position.x, b.global_position.y, FARM_LIGHT.x, FARM_LIGHT.y * share * WarEngineBody.blaze(b.burnt)))
	return out
