class_name WarDawn
extends RefCounted
## The sky to dawn (polish lane B): the battle clock is the night's countdown to dawn, so the town grade slowly brightens and warms as it runs out, and the
## last minute is the light coming up. It moves the grade's own shader uniforms (TownGrade.mat), nothing else: no node, no new pass.
##   - NIGHT: from the moonlit blue grey (WarFieldCity.look_grade()) to a rose-gold first light, the flames' own light fading as the sky takes over.
##   - DAY: RULING (polish lane B): both looks brighten toward dawn, so the countdown reads the same in either, and a day battle never darkens under the players'
##     eyes. A day battle begins in a cool grey-gold haze (late-afternoon smoke over the field), clears to the day's own grade through the middle, and ends in
##     a low golden glow. (A late afternoon sinking to dusk reads as time running out too, but the figures lose contrast exactly when the fight is hardest.)
## Progress is 0 at the start and 1 at the clock's end; the uniforms are only written when it has moved enough to see.

const STEP := 0.004

var grade: TownGrade
var night := false
## The war's mood, whose dials lie over the values here (WarMood.over()); null: none.
var mood: WarMood
var _first := {}
var _mid := {}
var _last_p := -1.0


## Looks the town's grade up and keeps the first values (after the pocket's own override). The town's look nodes hold it.
func setup(town: Town, is_night: bool) -> WarDawn:
	night = is_night
	if town == null:
		return self
	for n in town.look_nodes():
		if n is TownGrade:
			grade = n
	if grade == null or grade.mat == null:
		return self
	var m := grade.mat
	var base := {}
	for k: String in ["lift", "gain", "warm", "cool", "vignette", "saturation", "light_gain"]:
		base[k] = m.get_shader_parameter(k)
	_first = base.duplicate()
	if night:
		# the key the end of the night reaches: rose-gold light, a brighter gain, no moon-grey
		_mid = {"lift": Vector3(0.05, 0.028, 0.03), "gain": Vector3(0.98, 0.86, 0.82), "warm": Vector3(1.22, 1.05, 0.86),
			"cool": Vector3(1.0, 0.96, 0.98), "vignette": 0.30, "saturation": 1.0, "light_gain": _scaled(base.light_gain, 0.45)}
	else:
		# DAY: the start is hazier and cooler than the look; the end is gold
		_first = {"lift": _v(base.lift) + Vector3(0.012, 0.014, 0.022), "gain": _v(base.gain) * Vector3(0.90, 0.92, 0.99),
			"warm": _v(base.warm) * Vector3(0.96, 0.98, 1.02), "cool": _v(base.cool), "vignette": base.vignette, "saturation": 0.90,
			"light_gain": base.light_gain}
		_mid = {"lift": _v(base.lift) + Vector3(0.03, 0.012, -0.01), "gain": _v(base.gain) * Vector3(1.06, 1.0, 0.86),
			"warm": _v(base.warm) * Vector3(1.10, 1.02, 0.88), "cool": _v(base.cool), "vignette": base.vignette, "saturation": 1.08,
			"light_gain": base.light_gain}
		_day_base = base
	set_progress(0.0)
	return self


var _day_base := {}


static func _v(x: Variant) -> Vector3:
	return x if x is Vector3 else Vector3.ONE


static func _scaled(x: Variant, k: float) -> Variant:
	return float(x) * k if x != null else null


## The uniform values at progress `p` (0..1), as {name: value}: NIGHT blends the first values into the dawn key over the whole battle, a little late (easing in);
## DAY goes first -> the look's own grade by 0.55 -> the golden end.
func values_at(p: float) -> Dictionary:
	var out := {}
	var e := pow(clampf(p, 0.0, 1.0), 1.25 if night else 1.0)
	for k: String in _mid:
		var a: Variant = _first.get(k)
		var b: Variant = _mid[k]
		if a == null or b == null:
			continue
		if night:
			out[k] = _mix(a, b, e)
		else:
			var own: Variant = _day_base.get(k, a)
			if e < 0.55:
				out[k] = _mix(a, own, e / 0.55)
			else:
				out[k] = _mix(own, b, (e - 0.55) / 0.45)
	return out


static func _mix(a: Variant, b: Variant, t: float) -> Variant:
	if a is Vector3 and b is Vector3:
		return (a as Vector3).lerp(b as Vector3, t)
	if (a is float or a is int) and (b is float or b is int):
		return lerpf(float(a), float(b), t)
	return b if t >= 0.5 else a


## The battle's progress to dawn: writes the uniforms when it has moved by STEP.
func set_progress(p: float) -> void:
	p = clampf(p, 0.0, 1.0)
	if grade == null or grade.mat == null or absf(p - _last_p) < STEP:
		return
	_last_p = p
	write()


## Writes the light as it is now, the mood's dials over it.
func write() -> void:
	if not is_instance_valid(grade) or grade.mat == null:
		return
	var vals := values_at(progress())
	if is_instance_valid(mood):
		vals = mood.over(vals)
	for k: String in vals:
		grade.mat.set_shader_parameter(k, vals[k])


func progress() -> float:
	return maxf(_last_p, 0.0)
