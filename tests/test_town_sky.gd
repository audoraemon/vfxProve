extends RefCounted
## The weather (TownSky, docs/superpowers/specs/2026-12-30-weather.md): a mission's sky is fair, grey, a storm or snow. Looks only.


static func run(t) -> void:
	var was: int = TownAir._on
	var look: int = TownLook.active
	TownAir._on = 1
	TownLook.active = Town.Look.DAY
	TownSky.enabled = true
	_picked(t)
	_grey(t)
	_storm(t)
	_snow(t)
	_off(t)
	for s: int in [TownSky.STORM, TownSky.SNOW]:
		_in_town(t, s)
	TownAir._on = was
	TownLook.active = look


static func _picked(t) -> void:
	t.check(TownSky.from_args(["--weather=storm"]) == TownSky.STORM and TownSky.from_args(["--weather=snow"]) == TownSky.SNOW
		and TownSky.from_args(["--weather=what"]) == TownSky.FAIR and TownSky.from_args([]) == TownSky.FAIR, "--weather= picks one")
	var slot := GodSlot.new()
	seed(9)
	var next := randi()
	seed(9)
	var n := [0, 0, 0, 0]
	var steady := true
	var mist := 0
	for i in 4000:
		slot.seed = i * 7919 + 3
		var s := TownSky.roll(slot, "warning", TownHour.NOON)
		n[s] += 1
		steady = steady and s == TownSky.roll(slot, "warning", TownHour.NOON)
		mist += int(TownSky.roll(slot, "warning", TownHour.DAWN) != TownSky.FAIR or TownSky.roll(slot, "warning", TownHour.EVENING) != TownSky.FAIR)
	t.check(randi() == next, "the sky throws none of the game's dice")
	t.check(steady and mist == 0, "the same sky after a return, and an evening's and a dawn's are fair")
	t.check(n[TownSky.FAIR] > 2600 and n[TownSky.STORM] > 400 and n[TownSky.SNOW] == 0 and n[TownSky.GREY] > 400, "most skies are fair, and no snow in summer %s" % [n])
	n = [0, 0, 0, 0]
	for i in 4000:
		slot.seed = i * 7919 + 3
		n[TownSky.roll(slot, "warning", TownHour.NOON, TownSeason.WINTER)] += 1
	t.check(n[TownSky.SNOW] > 1300 and n[TownSky.STORM] == 0 and n[TownSky.FAIR] > 1200, "a winter has snow and no storm %s" % [n])


static func _air(sky: int) -> TownAir:
	var air := TownAir.new().setup(null, Town.Look.DAY, sky)
	air._rng.seed = 11
	air._look_at = 1.0e9  # (no town to look at)
	return air


static func _grey(t) -> void:
	var air := _air(TownSky.GREY)
	var least := 1.0
	var fell := 0
	for i in 36000:
		air.step(0.1)
		least = minf(least, air.overcast)
		fell += int(air.rain > 0.0)
	t.check(least >= TownAir.SKIES[TownSky.GREY].closed - 0.001, "a grey sky stays closed (%.2f)" % least)
	t.check(fell > 3000 and fell < 26000, "with a light rain now and then (%d s in an hour)" % (fell / 10))
	t.check(air._hard() == 0.0 and air.snow == 0.0 and TownAir.thunders == 0, "and no storm")
	air.free()


static func _storm(t) -> void:
	var air := _air(TownSky.STORM)
	t.check(air.overcast == 1.0 and air.rain == 1.0, "a storm is there when the mission opens")
	var lit := 0
	var last := -1.0e9
	var close := 1.0e9
	for i in 36000:
		var before := air.glow
		air.step(0.1)
		if air.glow > before:
			lit += 1
			close = minf(close, i * 0.1 - last)
			last = i * 0.1
	t.check(lit > 90 and lit < 280 and close >= TownAir.LIGHTNING.x - 0.2, "far lightning now and then (%d in an hour), never a flicker (%.1f s apart)" % [lit, close])
	t.check(absi(TownAir.thunders - lit) <= 1, "and each has its thunder (%d)" % TownAir.thunders)
	air._process(0.0)
	t.check(TownAir.hard == air.rain, "who listens hears that it rains hard")
	air.rain = 1.0
	air.raining = true
	air._burns = true
	for i in 30:
		air.step(0.1)
	t.check(air.rain == 0.0 and air.overcast == 1.0, "a storm does not rain on a burning town either, but its sky stays dark")
	air._exit_tree()
	t.check(TownAir.hard == 0.0, "and it is still once the town is gone")
	air.free()


static func _snow(t) -> void:
	var air := _air(TownSky.SNOW)
	var wet := 0.0
	for i in 1200:
		air.step(0.1)
		wet = maxf(wet, maxf(air.rain, air.wet))
	t.check(wet == 0.0 and air.lies > 0.9, "snow lies, and it does not rain (%.2f)" % air.lies)
	air._burns = true
	for i in 40:
		air.step(0.1)
	t.check(air.snow == 0.0 and air.lies > 0.8, "it stops over a burning town, and what lies melts slowly")
	air.free()


static func _off(t) -> void:
	TownSky.enabled = false
	var air := _air(TownSky.STORM)
	t.check(air.sky == TownSky.FAIR and air.overcast == 0.0, "--weather=off: every sky is a fair one")
	air.free()
	TownSky.enabled = true
	# Every setting TownAir hands over is one the shaders have.
	var grade := FileAccess.get_file_as_string("res://src/game/town/town_grade.gdshader")
	for k: String in ["storm", "snow", "glow", "rain", "overcast"]:
		t.check(grade.contains("uniform float %s = " % k), "the grade has %s" % k)
	t.check(FileAccess.get_file_as_string("res://src/game/town/town_wet.gdshader").contains("uniform float lies = "), "the ground has its snow")
	t.check(ProjectSettings.has_setting("shader_globals/snow_lies"), "and one number tells every shader how much lies")
	t.check(ProjectSettings.has_setting("shader_globals/sky_shut"), "and one how closed the sky is, so no wall stands in the sun under cloud")
	for path: String in ["res://src/environment/art/structure_sprite.gdshader", "res://shaders/wind.gdshader"]:
		var code := FileAccess.get_file_as_string(path)
		t.check(code.contains("snow.gdshaderinc") and code.contains("snow_over("), "snow lies on what %s draws" % path.get_file())


static func _in_town(t, sky: int) -> void:
	var name: String = TownSky.NAMES[sky]
	var env := EnvironmentField.new()
	env.lights = LightField.new()
	var ground := Node2D.new()
	var town := Town.new()
	town.look = Town.Look.DAY
	town.sky = sky
	town.build(env, ground)
	var air := town.air
	air._send()
	var mat := air.grade.mat
	t.check(air.sky == sky and air.ground_wet.visible, "%s: the town opens under it" % name)
	if sky == TownSky.STORM:
		t.check(float(mat.get_shader_parameter("storm")) == 1.0 and float(mat.get_shader_parameter("rain")) == 1.0, "storm: dark and pouring")
	else:
		t.check(float(mat.get_shader_parameter("snow")) == 1.0 and float(air.ground_wet.material.get_shader_parameter("lies")) > 0.0, "snow: in the air and on the ground")
	town.teardown()
	town.free()
	env.clear()
	env.lights.free()
	env.free()
	ground.free()
