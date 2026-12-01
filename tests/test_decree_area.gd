extends RefCounted
## The mouse wheel sizes a Decree circle while it is aimed (Discord idea "Adjust Some ability and some feature"): No Leave, No Breath,
## Disorder, Fenced Rule, Closing Cage and Sealed Verdict take the wheel as their circle's size, from half to all of the level's radius,
## a tenth a notch; a new aim starts whole; the cast is told the size ("area") and its circle is that big. Other powers leave the wheel
## to the camera.


static func run(t) -> void:
	var made := _crowd()
	_aim(t, made)
	_cast(t, made)
	_done(made)


static func _crowd() -> Array:
	var env := EnvironmentField.new()
	var town := Town.new()
	town.build(env)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = TownLayout.MAP
	var world := Node2D.new()
	var crowd := Crowd.new().setup(field, env, town, grid, world, 5)
	crowd.profile = ResponseProfile.for_tier(ResponseProfile.Tier.ORGANIZED)
	crowd.spawn()
	return [crowd, env, world, field, grid, town]


static func _done(made: Array) -> void:
	(made[0] as Crowd).clear()
	(made[2] as Node).free()


## The aim: the wheel's steps, the clamp, the ring, the reset, what the cast is told -- and a power that is not one of the six.
static func _aim(t, made: Array) -> void:
	var rules := Rules.new().setup(PackedStringArray(["noleave", "smite"]), null, made[1], made[3], made[0], made[5])
	rules.free_play = true  # no cooldown between the two casts
	var casts: Array = []
	rules.caster = func(_s: GDScript, g: Vector2, e: Dictionary) -> FxTimeline:
		casts.append([g, e])
		return null
	var aim := Targeting.new().setup(rules, made[0])
	var at := Vector2(2.0, 1.0)
	t.check(Targeting.AREA_KEYS == ["noleave", "breath", "disorder", "fenced", "cage", "sealed"], "the six Decree circles take the wheel")
	t.check(not aim.wheel_area(true) and aim.area_scale == 1.0, "nothing focused: the wheel is the camera's")
	aim.pick(0)
	var whole := float(aim.area().r)
	t.check(is_equal_approx(whole, NoLeaveFx.RADIUS) and aim.area_scale == 1.0, "No Leave focused: the ring is whole (%.2f)" % whole)
	t.check(aim.wheel_area(true) and aim.area_scale == 1.0, "the wheel up at the full size is taken, and stays at 100%")
	t.check(aim.wheel_area(false) and is_equal_approx(aim.area_scale, 0.9) and is_equal_approx(float(aim.area().r), whole * 0.9)
		and is_equal_approx(aim.preview_r(), whole * 0.9), "one notch down: 90%, and the ring with it")
	for i in 20:
		aim.wheel_area(false)
	t.check(aim.area_scale == Targeting.AREA_MIN and is_equal_approx(float(aim.area().r), whole * 0.5),
		"twenty more notches down: no less than half (%.2f)" % aim.area_scale)
	t.check(aim.area_label() == "50%", "the ring's label says 50%% (%s)" % aim.area_label())
	aim.wheel_area(true)
	aim.wheel_area(true)
	t.check(is_equal_approx(aim.area_scale, 0.7), "two notches up: 70%% (%.2f)" % aim.area_scale)
	for i in 20:
		aim.wheel_area(true)
	t.check(aim.area_scale == 1.0, "twenty up: no more than all of it")
	for i in 5:
		aim.wheel_area(false)
	aim.press(at)
	aim.release(at)
	t.check(casts.size() == 1 and is_equal_approx(float(casts[0][1].get("area", 0.0)), 0.5),
		"the cast at 50%% is told so (%s)" % [casts[0][1] if not casts.is_empty() else {}])
	t.check(aim.slot == -1 and aim.area_scale == 1.0, "and it went out: the next aim starts whole")
	aim.pick(0)
	aim.wheel_area(false)
	aim.unfocus()
	aim.pick(0)
	t.check(aim.area_scale == 1.0, "focused again after letting go: whole")
	aim.press(at)
	aim.release(at)
	t.check(casts.size() == 2 and not (casts[1][1] as Dictionary).has("area"), "a whole cast carries no area: its extra is as it always was")
	aim.pick(1)
	t.check(not aim.wheel_area(false) and aim.area_scale == 1.0 and is_equal_approx(float(aim.area().r), float(Targeting.area_at("smite", 1).r)),
		"Smite focused: the wheel is the camera's and its ring is its own")
	aim.free()
	rules.free()


## The cast: every one of the six reads "area" into its circle; No Leave's law at half size holds a man at 0.75 of the radius only
## at full size.
static func _cast(t, made: Array) -> void:
	var crowd: Crowd = made[0]
	var grid: WalkGrid = made[4]
	var ctx := FxContext.new()
	ctx.env = made[1]
	ctx.field = made[3]
	ctx.crowd = crowd
	ctx.rng = RandomNumberGenerator.new()
	ctx.rng.seed = 3
	ctx.overhead = Node2D.new()
	ctx.ground = Node2D.new()
	var at := grid.nearest_walkable(TownLayout.MARKET_SQUARE.get_center())
	var paths := {"noleave": "res://src/fx/decree/leaving_is_prohibited.gd", "breath": "res://src/fx/decree/breathing_is_prohibited.gd",
		"disorder": "res://src/fx/decree/disorder.gd", "fenced": "res://src/fx/decree/fenced_rule.gd",
		"cage": "res://src/fx/decree/the_closing_cage.gd", "sealed": "res://src/fx/decree/the_sealed_verdict.gd"}
	for key: String in paths:
		var whole: FxTimeline = FxTimeline.cast(load(paths[key]), ctx, at, {})
		var half: FxTimeline = FxTimeline.cast(load(paths[key]), ctx, at, {"area": 0.5})
		var r := float(whole.get("lv_radius"))
		t.check(is_equal_approx(float(half.get("lv_radius")), r * 0.5) and is_equal_approx(r, float(Targeting.area_at(key, 1).r)),
			"%s: area 0.5 halves its circle (%.2f of %.2f)" % [key, float(half.get("lv_radius")), r])
		whole.end_now()
		half.end_now()
		whole.free()
		half.free()
	# Who is caught: a man at 0.75 of No Leave's radius is inside its law at full size, not at half.
	var man: Person = crowd.citizens[0]
	for scale: float in [1.0, 0.5]:
		man.ground_pos = at + Vector2(NoLeaveFx.RADIUS * 0.75, 0.0)
		var wall: NoLeaveFx = FxTimeline.cast(load(paths["noleave"]), ctx, at, {} if scale == 1.0 else {"area": scale})
		wall._process(NoLeaveFx.T_SEAL + 0.05)
		var held := wall.law != null and wall.law.contains(man.ground_pos)
		t.check(held == (scale == 1.0), "No Leave at %d%%: a man at 0.75 of the radius is %s" % [roundi(scale * 100.0),
			"held" if held else "free"])
		wall.end_now()
		wall.free()
	ctx.overhead.free()
	ctx.ground.free()
