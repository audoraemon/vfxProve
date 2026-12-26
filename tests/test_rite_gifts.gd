extends RefCounted
## Higher Awakens §5: the three gifts. Walls that Hold (buildings take 1.2x), Plagues Stay Away (sickness, curses and madness spread
## 1.25x as often), Halcyon's Voice (guards and clergy take fright from 1.2x as far and freeze 1.2x shorter). Without a gift every
## scale is exactly 1.0. Mission.start() cannot run in a suite, so the lines that hand the def's gifts over are checked in its source.

const Bell := preload("res://tests/test_watchful_bell.gd")
const Erase := preload("res://tests/test_decree_erase.gd")
const Anath := preload("res://tests/test_dominion_twist_anathema.gd")
const Schism := preload("res://tests/test_schism.gd")


static func run(t) -> void:
	_scales(t)
	_damage(t)
	_once(t)
	_crack_stays_standing(t)
	_spread(t)
	_panic(t)
	_mission_reads_def(t)


static func _scales(t) -> void:
	var none := PackedStringArray()
	for what in ["climb", "damage", "spread", "panic"]:
		t.check(RiteBook.scale(none, what) == 1.0, "no gifts: %s is exactly 1.0 (%s)" % [what, RiteBook.scale(none, what)])
	var bell := PackedStringArray([RiteBook.WATCHFUL_BELL])
	t.check(RiteBook.scale(bell, "damage") == 1.0 and RiteBook.scale(PackedStringArray(["no_such_gift"]), "panic") == 1.0,
		"a gift without the number, or an unknown one: exactly 1.0")
	var all := PackedStringArray([RiteBook.WATCHFUL_BELL, RiteBook.WALLS_THAT_HOLD, RiteBook.PLAGUES_STAY_AWAY, RiteBook.HALCYONS_VOICE])
	for pair in [["climb", 1.2], ["damage", 1.2], ["spread", 1.25], ["panic", 1.2]]:
		t.check(is_equal_approx(RiteBook.scale(all, pair[0]), pair[1]), "all four gifts: %s %s (%s)" % [pair[0], pair[1], RiteBook.scale(all, pair[0])])
	t.check(RiteBook.climb_scale(all) == RiteBook.scale(all, "climb"), "climb_scale() is scale(\"climb\")")
	for row in [[RiteBook.WALLS_THAT_HOLD, "Walls that Hold", "Buildings take 20% more damage", "the town's walls crack 20% sooner"],
			[RiteBook.PLAGUES_STAY_AWAY, "Plagues Stay Away", "Sickness, curses and madness spread 25% faster", "sickness, curses and madness spread 25% faster"],
			[RiteBook.HALCYONS_VOICE, "Halcyon's Voice", "Guards and clergy panic 20% sooner", "guards and clergy panic 20% sooner"]]:
		t.check(RiteBook.gift_name(row[0]) == row[1] and RiteBook.gift_effect(row[0]) == row[2]
			and String(RiteBook.GIFTS.get(row[0], {}).get("stolen", "")) == row[3], "%s: its name and lines" % row[1])


static func _house(env: EnvironmentField, at: Vector2) -> Structure:
	var s := env.add_structure(Rect2(at, Vector2(0.6, 0.6)), 18.0, Structure.Kind.HOUSE, &"house")
	s.max_hp = 100.0
	s.hp = 100.0
	return s


static func _damage(t) -> void:
	for scale in [1.0, 1.2]:
		var env := EnvironmentField.new()
		var before := _house(env, Vector2(0, 0))
		env.damage_scale = scale
		var after := _house(env, Vector2(3, 0))
		var left := 50.0 if scale == 1.0 else 40.0
		for s: Structure in [before, after]:
			s.damage(50.0, s.center(), &"stone")
			t.check(is_equal_approx(s.hp, left), "scale %s: a house of 100 hit for 50 has %s left (%s)" % [scale, left, s.hp])
		var whole := _house(env, Vector2(6, 0))
		whole.damage(50.0, whole.center(), &"stone", true)
		t.check(whole.hp == 50.0, "scale %s: an exact 50 is 50 (%s)" % [scale, whole.hp])
		env.clear()
		t.check(env.damage_scale == 1.0, "clear() puts the scale back")
		env.free()


## A filtered building keeps its own rules, and a filter that hands the blow back is not scaled twice.
static func _once(t) -> void:
	var env := EnvironmentField.new()
	env.damage_scale = 1.2
	var s := _house(env, Vector2.ZERO)
	s.damage_filter = func(b: Structure, amount: float, source: Vector2, kind: StringName) -> void:
		b.damage_filter = Callable()
		b.damage(amount, source, kind)
	s.damage(50.0, s.center(), &"fire")
	t.check(is_equal_approx(s.hp, 40.0), "a blow the filter hands back costs 60, not 72 (%s left)" % [s.hp])
	env.clear()
	env.free()
	var health := []
	for scale in [1.0, 1.2]:
		var e := EnvironmentField.new()
		e.damage_scale = scale
		var c := Citadel.new().setup(e, TownLayout.CITADEL_ORIGIN)
		c.parts[0].damage(50.0, c.origin, &"stone")
		health.append(c.health)
		e.clear()
		e.free()
	t.check(health[0] == health[1] and health[0] < 1000.0, "a Citadel part hit for 50 costs the same at 1.0 and 1.2 (%s)" % [health])


static func _crack_stays_standing(t) -> void:
	for scale in [1.0, 1.2]:
		var made := Erase._setup()
		var env: EnvironmentField = made[1]
		var ctx: FxContext = made[5]
		env.damage_scale = scale
		var s := _house(env, Erase.FROM + Vector2(1.2, 2.0))
		var keep := s.max_hp * (Structure.CRACK_AT - EraseFx.CRACK_BELOW)
		var fx: EraseFx = FxTimeline.cast(load(Erase.PATH), ctx, Erase.FROM, {"to": Erase.FROM + Erase.DIR * Erase.LEN})
		fx._crack()
		t.check(not s.destroyed and is_equal_approx(s.hp, keep), "scale %s: the crack leaves the house standing at %s (%s)" % [scale, keep, s.hp])
		fx.free()
		var shed := _house(env, Vector2(-24.0, 14.0))
		shed.hp = 70.0
		var swell: MagnifyFx = FxTimeline.cast(load("res://src/fx/decree/magnify.gd"), ctx, shed.center())
		swell._process(MagnifyFx.T_SWELL + 0.05)
		t.check(is_equal_approx(shed.hp, 70.0 - 30.0 * (MagnifyFx.FACTOR - 1.0)), "scale %s: Magnify takes the same extra of a house that lost 30 (%s left)" % [scale, shed.hp])
		swell.free()
		Erase._done(made)


## Seconds between the next two times `left` (a countdown) is set anew, stepping `step` DT at a time; -1.0 if it is not.
static func _interval(left: Callable, step: Callable) -> float:
	const DT := 0.01
	var last: float = left.call()
	var since := 0.0
	var seen := 0
	for i in 600:
		step.call(DT)
		since += DT
		var now: float = left.call()
		if now > last:
			seen += 1
			if seen == 2:
				return since
			since = 0.0
		last = now
	return -1.0


static func _spread(t) -> void:
	for gifts: PackedStringArray in [PackedStringArray(), PackedStringArray([RiteBook.PLAGUES_STAY_AWAY])]:
		var scale := RiteBook.scale(gifts, "spread")
		var every := 1.0 / scale
		var made := Schism._setup()
		var crowd: Crowd = made[0]
		var grid: WalkGrid = made[2]
		var ctx: FxContext = made[5]
		var at := grid.nearest_walkable(TownLayout.MARKET_SQUARE.get_center())
		# The managers take the scale at setup, as they do in a night: Mission sets it before spawn().
		crowd.spread_scale = scale
		var plague := PlagueManager.new().setup(crowd, made[3], 46)
		var madness := MadnessManager.new().setup(crowd, made[3], 48)
		var p: Person = crowd.citizens[0]
		p.infect(PlagueManager.PLAGUE_LIFE)
		var got := _interval(func() -> float: return plague._spread_in, plague.step)
		t.near(got, every, 0.015, "plague: %s s between two spreads" % every)
		p.sick_left = 0.0
		var q: Person = crowd.citizens[1]
		q.statuses[MadnessManager.STATUS] = 0.1
		got = _interval(func() -> float: return madness._propagate_in, madness.step)
		t.near(got, every, 0.015, "madness: %s s between two spreads" % every)
		var schism: DivineSchismFx = FxTimeline.cast(load(Schism.PATH), ctx, at, {"mode": "spreading"})
		schism._process(DivineSchismFx.T_BREAK + 0.05)
		got = _interval(func() -> float: return schism._recruit_in, schism._process)
		t.near(got, every, 0.015, "Schism: %s s between two rounds of recruiting" % every)
		schism.free()
		Schism._done(made)

		var a := Anath._setup()
		var town: Crowd = a[0]
		town.spread_scale = scale
		var actx: FxContext = a[5]
		var radius := float(PowerBook.stat({"level": 5}, "anathema", "RADIUS", AnathemaFx.RADIUS))
		var blocks := Anath._block(a, radius)
		var fx: AnathemaFx = FxTimeline.cast(load("res://src/fx/dominion/anathema.gd"), actx, blocks.click, {"mode": "cursed", "level": 5})
		var spread_at := AnathemaFx.T_CAST + 20.0 / scale
		fx._process(AnathemaFx.T_CAST + 0.05)
		fx._process(spread_at - 0.1 - fx.t)
		var early := fx.spread.size()
		fx._process(0.2)
		t.check(early == 0 and not fx.spread.is_empty(), "Anathema: the mark leaps at T_CAST + %s (%d before, %d after)" % [20.0 / scale, early, fx.spread.size()])
		fx.free()
		Anath._done(a)


static func _calm(p: Person, at: Vector2, role := -1) -> void:
	if role >= 0:
		p.profile.role = role
	p.ground_pos = at
	p.mind = Person.Mind.POST if p.soldier else Person.Mind.CALM


static func _frightened(p: Person) -> bool:
	return p.mind == Person.Mind.PANIC or p.mind == Person.Mind.SHELTER


## A priest and a merchant `far` to each side of `at`, a soldier `far` below it, all calm.
static func _place(crowd: Crowd, at: Vector2, far: float) -> void:
	_calm(crowd.citizens[0], at + Vector2(far, 0.0), CitizenProfile.Role.CLERGY)
	_calm(crowd.citizens[1], at + Vector2(-far, 0.0), CitizenProfile.Role.MERCHANT)
	_calm(crowd.soldiers[0], at + Vector2(0.0, far))


static func _panic(t) -> void:
	for scale in [1.0, 1.2]:
		var s := Bell._world(ResponseProfile.unaware(), 1.0)
		var crowd: Crowd = s.crowd
		crowd.panic_scale = scale
		var gift: bool = scale > 1.0
		var at := Vector2(0.8, 2.0)
		var i := 0
		for p in crowd.citizens + crowd.soldiers:
			p.ground_pos = Vector2(-27.0 + float(i % 20) * 0.3, -27.0 + float(i / 20) * 0.3)
			i += 1
		var priest: Person = crowd.citizens[0]
		var merchant: Person = crowd.citizens[1]
		var soldier: Person = crowd.soldiers[0]
		_place(crowd, at, 4.0)
		t.check(crowd.nerve_of(priest) == scale and crowd.nerve_of(soldier) == scale and crowd.nerve_of(merchant) == 1.0,
			"(clergy and soldiers take the scale %s, others 1.0)" % scale)
		var points: Array[Vector2] = [at]
		crowd._react(points, 2.0, 8.0, at)
		t.check(_frightened(priest) == gift and not _frightened(merchant), "scale %s, 4.0 from a danger of 2.0: the priest runs only with the gift, the merchant not" % scale)
		t.check(not _frightened(soldier), "scale %s: an ordinary danger leaves the soldier standing" % scale)
		_place(crowd, at, 4.0)
		crowd._react(points, 2.0, 8.0, at, &"", true)
		t.check(_frightened(soldier) == gift and not _frightened(merchant), "scale %s, soldiers_too: the soldier 4.0 away runs only with the gift" % scale)
		# Walking into a lasting danger: the margin alone is multiplied (1.5 x 1.2, so 3.8 from the middle).
		crowd.threats.register(at, 2.0, 0.5, 6.0, 4.0, 6.0, &"nova")
		_place(crowd, at, 3.7)
		crowd._watch_threats()
		t.check(_frightened(priest) == gift and not _frightened(merchant), "scale %s: walking into a danger, the priest at 3.7 runs only with the gift" % scale)
		var freeze := priest.startle_seconds()
		crowd.panic_scale = 1.0
		t.check(is_equal_approx(freeze, priest.startle_seconds() / scale), "scale %s: the priest's freeze is divided by it (%s of %s)" % [scale, freeze, priest.startle_seconds()])
		Bell._drop(s)


static func _mission_reads_def(t) -> void:
	var src := FileAccess.get_file_as_string("res://src/game/mission.gd")
	var spawn_at := src.find("_crowd.spawn(citizens, people - citizens)")
	for line in ["_crowd.climb_scale = RiteBook.climb_scale(_def.gifts)", "_bf.ctx.env.damage_scale = RiteBook.scale(_def.gifts, \"damage\")",
			"_crowd.spread_scale = RiteBook.scale(_def.gifts, \"spread\")", "_crowd.panic_scale = RiteBook.scale(_def.gifts, \"panic\")"]:
		var set_at := src.find(line)
		t.check(set_at >= 0 and spawn_at > set_at, "Mission.start() does `%s` before spawn() (%d < %d)" % [line, set_at, spawn_at])
