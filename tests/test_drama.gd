extends RefCounted
## A more dramatic picture (docs/superpowers/specs/2026-12-31-drama.md): the town's mood, the great moments and the aftermath. All of it only shows
## what the game does: no die of the game is thrown, a scripted run has none of the time or camera changes, and every dial goes back to today's.

const Dragon := preload("res://src/fx/set2/dragonfire_parade.gd")


static func run(t) -> void:
	_dials(t)
	_follows(t)
	_fires(t)
	_power_fire(t)
	_where(t)
	_moment(t)
	_grim(t)
	_settings(t)


static func _build(look: int) -> Array:
	TownLook.active = look
	var env := EnvironmentField.new()
	env.lights = LightField.new()
	var ground := Node2D.new()
	var town := Town.new()
	town.look = look
	town.build(env, ground)
	return [town, env, ground]


static func _free(parts: Array) -> void:
	var town: Town = parts[0]
	var env: EnvironmentField = parts[1]
	var lights := env.lights
	town.teardown()
	town.free()
	env.clear()
	env.free()
	(parts[2] as Node).free()
	lights.free()


## Calm changes nothing, every mood has every dial, and no mood takes people from sight: the middle of the picture keeps enough of its light.
static func _dials(t) -> void:
	for by_night in [false, true]:
		var calm := TownMood.at_mood(0.0, by_night)
		t.check(calm.hi == Vector3.ONE and calm.lo == Vector3.ONE and calm.sat == 1.0 and calm.con == 1.0 and calm.edge == 0.0 and calm.cloud == 1.0
			and calm.wide == 0.0 and calm.shut == 0.0 and calm.blaze == 0.0 and calm.ash == 0.0 and calm.embers == 0.0 and calm.pall == 0.0, "a calm town looks as it did")
		var least := 9.0
		var whole := true
		for i in 31:
			var d := TownMood.at_mood(i * 0.1, by_night)
			whole = whole and d.size() == calm.size()
			least = minf(least, ((d.hi as Vector3) * Vector3(0.299, 0.587, 0.114)).dot(Vector3.ONE) * (1.0 - 0.5 * float(d.pall)))
		t.check(whole and least > 0.5, "every mood leaves more than half the light (%.2f)" % least)
		for k: Dictionary in (TownMood.AFTER_NIGHT if by_night else TownMood.AFTER_DAY):
			t.check(k.keys() == calm.keys(), "the aftermath turns the same dials")
	t.check(TownMood.OF_STAGE.size() == AlarmManager.Stage.size(), "every stage of the alarm has its mood")
	var up := true
	for i in range(1, TownMood.OF_STAGE.size()):
		up = up and TownMood.OF_STAGE[i] > TownMood.OF_STAGE[i - 1]
	t.check(up, "each worse than the one before")


static func _follows(t) -> void:
	seed(9)
	var next := randi()
	seed(9)
	var parts := _build(Town.Look.DAY)
	var town: Town = parts[0]
	var m := town.mood
	t.check(m != null, "a town by day has its mood")
	if m == null:
		_free(parts)
		return
	var mat := town.mood.grade.mat
	var warm: Vector3 = mat.get_shader_parameter("warm")
	m.step(1.0)
	t.check(mat.get_shader_parameter("warm") == warm and town.air.closing == 0.0, "with nobody alarmed the light stays")
	var crowd := Crowd.new()
	crowd.alarms = AlarmManager.new()
	m.crowd = crowd
	crowd.alarms.stage = AlarmManager.Stage.CITY_EMERGENCY
	var most := 0.0
	var was := m.mood
	var spent := 0.0
	while m.mood < 2.0 and spent < 60.0:
		m.step(0.1)
		most = maxf(most, m.mood - was)
		was = m.mood
		spent += 0.1
	t.check(absf(spent - 2.0 * TownMood.STEP) < 0.3 and most < 0.011, "the light goes slowly (%.0f s, %.3f at a time)" % [spent, most])
	var dark: Vector3 = mat.get_shader_parameter("warm")
	t.check(dark.x < warm.x * 0.75 and town.air.closing > 0.7 and float(mat.get_shader_parameter("cloud_wide")) > 0.1, "an emergency has a dark, closed sky")
	town.air.step(20.0)
	t.check(town.air.overcast > 0.7 and town.air.rain == 0.0, "closed, and no rain for that")
	m.end_with(1.0)
	for i in 40:
		m.step(0.1)
	t.check(m.after == 1.0 and float(mat.get_shader_parameter("ash")) > 0.8 and (mat.get_shader_parameter("warm") as Vector3).x > dark.x, "after the end the light is pale, and ash falls")
	t.check(randi() == next, "no die of the game was thrown")
	crowd.free()
	_free(parts)


## A power's fire under an alarmed day sky: its own colours, its light on the streets, and a picture that never goes black.
static func _power_fire(t) -> void:
	var day: Dictionary = TownLook.grade(Town.Look.DAY)
	var red := day.duplicate()
	var at := TownMood.at_mood(3.0, false)
	red.warm = (day.warm as Vector3) * (at.hi as Vector3)
	red.cool = (day.cool as Vector3) * (at.lo as Vector3)
	red.keep_fire = at.fire
	var plain := red.duplicate()
	plain.keep_fire = 0.0
	var off := func(c: Color, g: Dictionary, near: float) -> float:
		var o := TownGrade.grade_pixel(c, g, 0.2, near)
		return Vector3(o.r - c.r, o.g - c.g, o.b - c.b).length()
	var flame := Color(1.0, 0.75, 0.30)
	var ember := Color(0.88, 0.29, 0.07)
	t.check(off.call(flame, red, 1.0) < 0.12 and off.call(flame, plain, 1.0) > 0.25, "a power's flame keeps its colour under the red sky (%.2f, was %.2f)" % [off.call(flame, red, 1.0), off.call(flame, plain, 1.0)])
	t.check(off.call(ember, red, 1.0) < 0.10 and off.call(ember, plain, 1.0) > 0.15, "and so does running lava")
	t.check(TownGrade.grade_pixel(ember, red, 0.2, 0.0).is_equal_approx(TownGrade.grade_pixel(ember, plain, 0.2, 0.0)), "a red roof with no power near it takes the sky's colour")
	var same := true
	for c: Color in [Color(0.85, 0.78, 0.66), Color(1.0, 0.89, 0.76), Color(1.0, 0.90, 0.63), Color(0.20, 0.30, 0.62), Color(0.45, 0.60, 0.30), Color(0.35, 0.32, 0.30)]:
		same = same and TownGrade.grade_pixel(c, red, 0.2, 1.0).is_equal_approx(TownGrade.grade_pixel(c, plain, 0.2, 1.0))
	t.check(same, "paving, linen, a banner, grass and shade take the sky's colour even beside it")
	t.check(TownMood.at_mood(0.0, false).fire == 0.0 and TownMood.at_mood(3.0, true).fire == 0.0, "a calm day and every night are as they were")
	var src := FileAccess.get_file_as_string("res://src/game/town/town_grade.gdshader")
	t.check(src.contains("smoothstep(0.50, 0.85, c.r) * smoothstep(0.38, 0.58, c.r - c.b)"), "the shader and grade_pixel() know fire by the same colours")
	t.check(TownMood.back_for(0.0, 0.5, 1.0) == 0.0 and TownMood.back_for(3.0, 0.0, 0.0) == 0.0, "no light is given back in a calm town, nor without a power")
	t.check(TownMood.back_for(3.0, 0.0, 1.0) > 0.5 and TownMood.back_for(2.0, 0.0, 1.0) < 0.15, "a storm gets light back under the red sky, hardly any under the cold one")
	var m := TownMood.new()
	m.grade = TownGrade.new()
	var field := LightField.new()
	m.grade.lights = field
	field.pulse(Vector2(2, 2), 3.0, Color(1.0, 0.6, 0.2), 1.0, 5.0)
	field.pulse(Vector2(9, 2), 3.0, Color(0.7, 0.8, 1.0), 1.0, 5.0)
	t.check(m.power_blazes(1.0).size() == 1 and m.power_blazes(0.0).is_empty(), "a power's fire lights the street, a bolt's cold light does not")
	var own := Node2D.new()
	field.pulse(Vector2(4, 9), 3.0, Color(1.0, 0.6, 0.2), 1.0, 5.0)
	field._dynamic[-1].quad = own
	t.check(m.power_blazes(1.0).size() == 2, "a light with its own pool on the ground lights the street too")
	own.visible = false
	t.check(m.power_blazes(1.0).size() == 1, "but not one whose pool is hidden: its power draws that light itself")
	field._dynamic.pop_back()
	own.free()
	for i in 6:
		field.pulse(Vector2(i, 6), 3.0, Color(1.0, 0.6, 0.2), 1.0, 5.0)
	t.check(m.power_blazes(1.0).size() == TownMood.POWER_BLAZES and TownMood.POWER_BLAZES < TownMood.BLAZES, "only the strongest, so burning houses keep their light")
	m.night = true
	t.check(m.power_blazes(1.0).is_empty() and m.light_back() == 0.0, "the night has its light map and needs neither")
	field.free()
	m.grade.free()
	m.free()


static func _fires(t) -> void:
	var m := TownMood.new()
	var crowd := Crowd.new()
	var env := EnvironmentField.new()
	crowd.fires = FireManager.new().setup(crowd, env, 3)
	m.crowd = crowd
	var made: Array[Structure] = []
	for i in 12:
		var s := Structure.new()
		s.setup(Rect2(i * 3.0, 4.0, 2.0, 2.0), 20.0, Structure.Kind.HOUSE, i)
		made.append(s)
		crowd.fires.fires[s] = {"intensity": 0.2 + i * 0.05, "renew_in": 0.0, "responders": [], "caught": 0}
	t.check(m.blazes(0.0).is_empty(), "in a calm town a fire lights only what it did")
	var list := m.blazes(1.0)
	t.check(list.size() == TownMood.BLAZES, "the nearest fires light the streets, at most %d" % TownMood.BLAZES)
	t.check(TownMood._blaze(Vector2.ZERO, 1.0, 1.0).z > TownMood._blaze(Vector2.ZERO, 0.2, 1.0).z, "a great fire lights more of the street")
	for s in made:
		s.free()
	crowd.fires.fires.clear()
	m.free()
	crowd.free()
	env.free()


static func _where(t) -> void:
	TownLook.active = Town.Look.CURRENT
	t.check(not TownMood.on(), "CURRENT keeps its one light")
	TownLook.active = Town.Look.NIGHT
	t.check(TownMood.on(), "the night has moods too")
	City.use(&"crusade_field")
	t.check(City.current().pocket() and not TownMood.on(Town.Look.NIGHT), "the battlefield has a light of its own")
	City.use(&"aldermere")
	TownLook.active = Town.Look.CURRENT


static func _moment(t) -> void:
	var was := Settings.live_moments
	Settings.live_moments = false
	t.check(not GreatMoment.on(PackedStringArray()), "none in a headless run")
	Settings.live_moments = true
	t.check(GreatMoment.on(PackedStringArray()) and not GreatMoment.on(PackedStringArray(["--moments=off"])) and not GreatMoment.on(PackedStringArray(["--flow-test"])),
		"on by default, and off by the flag and in the play-through test")
	t.check(not GreatMoment.is_great("smite") and not GreatMoment.is_great("whisper") and not GreatMoment.is_great("no such power"), "a small power is no great moment")
	var great := 0
	for key in PowerBook.keys():
		great += int(GreatMoment.is_great(key))
	t.check(GreatMoment.is_great("dragon") and GreatMoment.SHOWS.all(func(k: String) -> bool: return k in PowerBook.keys()), "the dragon is a sight, whatever it costs")
	t.check(great >= 15 and great < PowerBook.keys().size() * 0.6, "%d of %d powers are great" % [great, PowerBook.keys().size()])
	# left in the middle of one (the mission is freed): the clock and the sounds go on as before
	var night := Mission.new()
	night._bf = Battlefield.new()
	night._bf.ctx.impact = Impact.new()
	var left := GreatMoment.new().setup(night)
	left.phase = GreatMoment.Phase.HOLD
	night._bf.ctx.impact.set_base_time_scale(GreatMoment.SLOW)
	t.check(is_equal_approx(Sfx.speed, GreatMoment.SLOW), "the player's own slow motion takes the sounds all the way down")
	night._bf.ctx.impact.set_base_time_scale(GreatMoment.SLOW, Impact.heard_at(GreatMoment.SLOW))
	t.check(Sfx.speed > 0.8 and Sfx.speed < 1.0, "a great moment's slow clock only makes them heavier: the strike still cracks (%.2f)" % Sfx.speed)
	left._exit_tree()
	t.check(Engine.time_scale == 1.0 and Sfx.speed == 1.0 and not left.running(), "a mission left in the middle of one leaves no slow clock and no slow sounds")
	for n: Node in [left.bars, left, night._bf.ctx.impact, night._bf, night]:
		n.free()
	var g := GreatMoment.new().setup(null)
	t.check(not g.begin(Vector2.ZERO), "none without a night")
	g._on_killed(null, &"fire")
	t.check(g.last_place() == Vector2.INF, "no last blow where nothing fell")
	g._note(Vector2(3, 4))
	t.check(g.last_place() == Vector2(3, 4), "the last blow is where something last fell")
	g.step(0.1, GreatMoment.FRESH + 0.1)
	t.check(g.last_place() == Vector2.INF, "and is forgotten soon")
	for key: String in GreatMoment.OF_SIGHT:
		t.check(key == "bell" or key in GreatMoment.WAR.values() or GreatMoment.is_great(key), "%s has a way of being shown, and is shown" % key)
	var rises := Dragon.T_RISE - Dragon.T_ERUPT
	var dragon: Dictionary = GreatMoment.OF_SIGHT.dragon
	t.check(float(dragon.late) <= rises and float(dragon.late) > rises - 0.2 and (GreatMoment.IN + float(dragon.hold)) * float(dragon.slow) >= Dragon.RISE_TIME,
		"the dragon's moment begins as it rises, and lasts until it stands")
	var one: Array[Vector2] = [Vector2(2, 2)]
	g._on_landed("dragon", one, 1.0)
	t.check(g._due == "dragon" and g._due_at == Vector2(2, 2), "it does not begin when the ground breaks")
	g.step(0.1, 5.0)
	t.check(g._due == "" and g._struck.is_empty(), "and with no night to show it in, not at all")
	var line: Array[Vector2] = [Vector2(0, 0), Vector2(5, 0), Vector2(10, 0)]
	g._on_landed("shatter", line, 1.0)
	t.check(g._due == "shatter" and g._due_at == Vector2(GreatMoment.BEGINS, 0), "what strikes along a line is looked at where it begins")
	g.step(0.1, 5.0)
	g.say("THE CITY HAS FALLEN")
	g.release(true)
	t.check(g.words != "", "how the night ended stays on the bar through the quiet view")
	g.release()
	t.check(g.words == "" and g.share == 0.0 and not g.bars.visible, "and goes with the bars")
	var widest := 0.0
	for title: String in ResultsScreen.ACT_TITLES.values() + ["MANIFESTATION ENDED", "THE CITY HAS FALLEN"]:
		widest = maxf(widest, UiTheme.width_in(title, UiTheme.SIZE_BIG, 9999.0))
	t.check(widest < 640.0 * 0.8, "every ending's words fit the bar (%d px at most)" % widest)
	g.bars.free()
	g.free()
	Settings.live_moments = was


static func _grim(t) -> void:
	t.check(Aftermath.how_grim(1.0) == 0.0 and Aftermath.how_grim(0.4) == 1.0 and Aftermath.how_grim(0.75) == 0.5, "how grim it looks follows what was lost")
	var none: Array[Rect2] = []
	var nobody: Array[Vector2] = []
	t.check(Aftermath.worst_place(none, nobody) == Vector2.INF, "nothing fell: the view stays where it is")
	var ruins: Array[Rect2] = [Rect2(0, 0, 2, 2), Rect2(30, 30, 2, 2), Rect2(33, 30, 2, 2), Rect2(30, 33, 2, 2)]
	t.check(Aftermath.worst_place(ruins, nobody).distance_to(Vector2(31, 31)) < 4.0, "the view goes where most has fallen")
	var bodies: Array[Vector2] = [Vector2(10, 10)]
	t.check(Aftermath.worst_place(none, bodies) == Vector2(10, 10), "or where one died")
	t.check(Aftermath.fallen_round(Vector2(31, 31), ruins, nobody) > Aftermath.fallen_round(Vector2(1, 1), ruins, nobody) and Aftermath.fallen_round(Vector2(80, 80), ruins, bodies) == 0.0,
		"what lies near counts, what lies far does not")
	var even := true
	for shape: Array in Aftermath.BEATS + [Aftermath.SITS]:
		even = even and shape.all(func(row: String) -> bool: return row.length() == (shape[0] as String).length())
	t.check(even, "every crow is drawn whole")
	t.check(Aftermath.facing(Vector2(1, 0)) == PeopleArt.Facing.SE and Aftermath.facing(Vector2(-1, 0)) == PeopleArt.Facing.NW, "one turns to whom he mourns")


static func _settings(t) -> void:
	var path := "user://test_drama_settings.cfg"
	var s := Settings.new()
	t.check(s.great_moments, "great moments are on until switched off")
	s.great_moments = false
	s.save_to(path)
	t.check(not Settings.new().load_from(path).great_moments, "and the switch is kept")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var row := -1
	for i in OptionsPanel.ROWS.size():
		if OptionsPanel.ROWS[i][0] == "great_moments":
			row = i
	t.check(row >= 0 and OptionsPanel.is_toggle(row), "Options has their tick box")
	t.check(OptionsPanel.BAR_TOP + (OptionsPanel.ROWS.size() - 1) * OptionsPanel.ROW_GAP + OptionsPanel.BAR_HEIGHT < OptionsPanel.PANEL.end.y - 20.0, "and every row fits the panel")
