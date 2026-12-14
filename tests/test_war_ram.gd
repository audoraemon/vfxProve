extends RefCounted
## WarRam (Crusade War Task 6): the pace to the gate, the gate's eight strikes, power blows, melee that cannot hurt it, the crew rule and
## its two new crews, Blight and Ember through a director, Skylift refused before payment, and Leaving Is Prohibited holding it.

const SQ := preload("res://tests/test_war_squad.gd")
const DT := SQ.DT


## A director of the test's own, the way CrusadeDirector will answer the powers.
class RamDir extends MissionDirector:
	var ram: WarRam
	var sanctum: WarSanctum

	func blight_target(at: Vector2) -> Vector2:
		return ram.takes(at, 1.0) if ram != null else Vector2.INF

	func blighted(at: Vector2) -> bool:
		return ram != null and ram.takes(at, 1.0) != Vector2.INF and ram.take_blow(&"rot")

	func ember_target(at: Vector2) -> Vector2:
		return ram.takes(at, 1.0) if ram != null else Vector2.INF

	func embered(at: Vector2) -> bool:
		return ram != null and ram.takes(at, 1.0) != Vector2.INF and ram.take_blow(&"fire")

	func cast_refusal(key: String, at: Vector2, _extra := {}) -> String:
		var why := ram.refusal_for(key, at) if ram != null else ""
		if why == "" and sanctum != null and sanctum.refusal(at) != "":
			return "ground"
		return why

	func refused_words(_slot: int, reason: String) -> String:
		return WarRam.LIFT_WORDS if reason == "heavy" else (WarSanctum.WORDS if reason == "ground" else "")


static func _crew(s: Dictionary, ram: WarRam, at: Vector2, index := 0) -> WarSquad:
	var m := SQ._melee("H8", "crusader_footman", 4)
	var sq := SQ._squad(s, WarSquad.SIDE_HALCYON, [m], at, index)
	sq.order(WarSquad.Order.CREW, ram)
	return sq


## The world, a ram on a 40-unit road with its crew of four, and counters for its signals.
static func _ram_world(road_len := 40.0) -> Dictionary:
	var s := SQ._world()
	var road := PackedVector2Array([Vector2(-26.0, -20.0), Vector2(-26.0 + road_len, -20.0)])
	var ram := WarRam.new().setup(s.field, s.world, road, s.crowd)
	s["ram"] = ram
	s["log"] = {"gate": [], "wrecked": 0, "broken": 0, "blows": 0}
	ram.gate_struck.connect(func(left: int) -> void: s.log.gate.append([s.clock, left]))
	ram.ram_wrecked.connect(func() -> void: s.log.wrecked += 1)
	ram.gate_broken.connect(func() -> void: s.log.broken += 1)
	ram.blow_taken.connect(func(_left: int) -> void: s.log.blows += 1)
	s["clock"] = 0.0
	var squad := _crew(s, ram, road[0])
	ram.crew = squad.members()
	return s


static func _go(s: Dictionary, seconds: float, each := Callable()) -> void:
	var ram: WarRam = s.ram
	SQ._run(s, seconds, func() -> void:
		s.clock += DT
		ram.tick(DT)
		if each.is_valid():
			each.call())


static func _done(s: Dictionary) -> void:
	if is_instance_valid(s.ram):
		(s.ram as WarRam).free()
	SQ._done(s)


static func run(t) -> void:
	_pace_and_gate(t)
	_blows(t)
	_crew_rule(t)
	_hooks(t)
	_law(t)
	_breach(t)


## Unhindered, it is at the gate in 200 s and the gate falls to eight strikes four seconds apart.
static func _pace_and_gate(t) -> void:
	var s := _ram_world()
	var ram: WarRam = s.ram
	var st := {"arrive": -1.0}
	_go(s, 205.0, func() -> void:
		if st.arrive < 0.0 and ram.at_gate():
			st.arrive = s.clock)
	t.check(st.arrive > 190.0 and st.arrive < 210.0, "unhindered it reaches the gate at %.1f s (200 +- 10)" % st.arrive)
	_go(s, 40.0)
	var strikes: Array = s.log.gate
	var gaps_ok := strikes.size() == 8
	for i in range(1, strikes.size()):
		gaps_ok = gaps_ok and absf(float(strikes[i][0]) - float(strikes[i - 1][0]) - WarRam.RAM_STRIKE) < 0.15
	t.check(gaps_ok and ram.gate_left() == 0 and s.log.broken == 1 and ram.gate_is_broken(),
		"eight strikes four seconds apart break the gate (%d strikes, gate %d, broken %d)" % [strikes.size(), ram.gate_left(), s.log.broken])
	t.check(strikes.size() == 8 and strikes[0][1] == 7 and strikes[7][1] == 0 and float(strikes[7][0]) < st.arrive + 8.0 * WarRam.RAM_STRIKE + 6.0,
		"the gate falls about 230 s in (last strike at %.1f s)" % float(strikes[strikes.size() - 1][0]))
	_done(s)


## Power blows: two leave it rolling, the third wrecks it; melee never counts; one cast's blows count once.
static func _blows(t) -> void:
	var s := _ram_world()
	var ram: WarRam = s.ram
	var field: EnemyField = s.field
	_go(s, 2.0)
	var s0 := ram.road_progress()
	t.check(not field.kill(ram, &"frenzy") and ram.blows_left() == 3, "a melee blow is nothing")
	t.check(not field.kill(ram, &"lightning") and ram.blows_left() == 2 and not ram.wrecked(), "the first power kill is a blow, and it stands")
	t.check(not field.kill(ram, &"lightning") and ram.blows_left() == 2, "the same cast's second blow counts once")
	_go(s, 1.0)
	t.check(not field.kill(ram, &"stone") and ram.blows_left() == 1 and not ram.wrecked(), "two blows leave it rolling")
	_go(s, 2.0)
	t.check(ram.road_progress() > s0 + 0.2, "and it rolls on (%.2f -> %.2f)" % [s0, ram.road_progress()])
	_go(s, 1.0)
	var counted := field.kill(ram, &"fire")
	t.check(counted and ram.wrecked() and not ram.is_alive() and s.log.wrecked == 1 and s.log.blows == 3, "the third wrecks it: it burns out and the field counts the kill")
	var at := ram.road_progress()
	_go(s, 5.0)
	t.check(ram.road_progress() == at and ram.tag_words() == "", "a wrecked ram rolls no more")
	ram.knock(Vector2.ONE)
	t.check(ram.state == DummyEnemy.State.DEAD and not ram.fold(Vector2.ZERO), "nothing shoves or folds it")
	_done(s)


## With fewer than two crew beside it, it stops; a new crew comes after 20 s, at most twice; then it stands for good.
static func _crew_rule(t) -> void:
	var s := _ram_world()
	var ram: WarRam = s.ram
	var field: EnemyField = s.field
	var made := {"n": 0}
	ram.new_crew_provider = func() -> Array:
		made.n += 1
		return _crew(s, ram, ram.ground_pos, 1 + made.n).members()
	_go(s, 10.0)
	var s0 := ram.road_progress()
	t.check(s0 > 1.0 and ram.crew_beside() >= 2 and ram.new_crew_in() < 0.0 and ram.tag_words().begins_with("RAM - GATE"), "rolling with its crew; the tag reads the gate")
	# Cut the crew down to one.
	var live := ram.crew.filter(func(p: Person) -> bool: return is_instance_valid(p) and p.is_alive())
	for k in 3:
		field.kill(live[k], &"lightning")
	_go(s, 1.0)
	var stopped := ram.road_progress()
	_go(s, 6.0)
	t.check(ram.crew_beside() < 2 and ram.road_progress() == stopped, "with fewer than two crew it stops")
	t.check(ram.new_crew_in() > 10.0 and ram.new_crew_in() < 20.0 and ram.tag_words().begins_with("NEW CREW"), "a new crew is coming: %.1f s, tag '%s'" % [ram.new_crew_in(), ram.tag_words()])
	_go(s, 15.0)
	t.check(made.n == 1 and ram.crew_beside() >= 2, "20 s on the first new crew has come (%d made, %d beside)" % [made.n, ram.crew_beside()])
	var before := ram.road_progress()
	_go(s, 5.0)
	t.check(ram.road_progress() > before, "and it rolls again")
	# The second crew comes, then none more.
	for round in 2:
		for p in ram.crew:
			if is_instance_valid(p) and p.is_alive():
				field.kill(p, &"lightning")
		_go(s, 24.0)
	t.check(made.n == 2 and ram.crews_left() == 0, "two new crews at most (%d)" % made.n)
	for p in ram.crew:
		if is_instance_valid(p) and p.is_alive():
			field.kill(p, &"lightning")
	var left := ram.road_progress()
	_go(s, 40.0)
	t.check(made.n == 2 and ram.road_progress() == left and ram.new_crew_in() < 0.0 and ram.tag_words() == "RAM STANDS",
		"with no crew and none coming it stands for good, and the tag says so ('%s')" % ram.tag_words())
	_done(s)


## Blight and Ember take it through the director's hooks; Skylift aimed at it is refused before any cooldown.
static func _hooks(t) -> void:
	var s := _ram_world()
	var ram: WarRam = s.ram
	var dir := RamDir.new()
	dir.ram = ram
	dir.crowd = s.crowd
	var rules := Rules.new().setup(PackedStringArray(["ember", "skylift", "blight"]), null, s.env, s.field, s.crowd, s.town)
	rules.caster = func(_sc: GDScript, _g: Vector2, _e: Dictionary) -> FxTimeline: return null
	rules.director = dir
	var refused: Array[String] = []
	rules.cast_refused.connect(func(_slot: int, reason: String) -> void: refused.append(reason))
	_go(s, 2.0)
	var at := ram.ground_pos
	var pick := BlightFx.choose(s.env, s.crowd, dir, at)
	t.check(pick.kind == &"director" and pick.at == ram.ground_pos, "Blight takes the ram as the director's thing")
	t.check(dir.blight_target(at + Vector2(5.0, 0.0)) == Vector2.INF, "and not a spot far from it")
	t.check(dir.blighted(at) and ram.blows_left() == 2, "a rot is one blow")
	_go(s, 1.0)
	t.check(dir.ember_target(at) == ram.ground_pos and dir.embered(at) and ram.blows_left() == 1, "Ember lands on it: one blow")
	# Skylift: refused before payment, no cooldown; a lift well away is not refused.
	var cd := rules.cooldown_left(1)
	var cast := rules.cast(1, at + Vector2(1.0, 0.0), {})
	t.check(cast == null and refused == ["heavy"] and rules.cooldown_left(1) == cd and dir.refused_words(1, "heavy") == "TOO HEAVY TO LIFT",
		"Skylift aimed at the ram is refused 'heavy', nothing paid, no cooldown (%s)" % str(refused))
	rules.cast(1, at + Vector2(10.0, 0.0), {})
	t.check(refused == ["heavy"] and rules.cooldown_left(1) > 0.0, "Skylift elsewhere casts as usual")
	# Ember's own effect asks the hook as the spark lands.
	_go(s, 1.0)
	var ctx := FxContext.new()
	ctx.env = s.env
	ctx.field = s.field
	ctx.crowd = s.crowd
	ctx.rules = rules
	ctx.rng = RandomNumberGenerator.new()
	ctx.overhead = Node2D.new()
	ctx.ground = Node2D.new()
	var fx: EmberFx = FxTimeline.cast(load("res://src/fx/ruin/ember.gd"), ctx, ram.ground_pos, {})
	t.check(fx != null and fx.landing() == ram.ground_pos, "an Ember cast at the ram means to land on it")
	if fx != null:
		fx._process(EmberFx.T_LAND + 0.1)
		t.check(fx.lit and ram.wrecked(), "and its spark lands: the third blow wrecks the ram (lit %s)" % str(fx.lit))
		fx._process(3.0)
		fx.free()
	ctx.overhead.free()
	ctx.ground.free()
	rules.free()
	_done(s)


## Held still inside a Leaving Is Prohibited circle, rolling again when it lifts.
static func _law(t) -> void:
	var s := _ram_world()
	var ram: WarRam = s.ram
	var crowd: Crowd = s.crowd
	_go(s, 4.0)
	var zone := LawZone.circle(ram.ground_pos, 3.0, [LawZone.NO_LEAVING] as Array[StringName], 30.0)
	crowd.add_law(zone)
	var held := ram.road_progress()
	_go(s, 6.0)
	t.check(crowd.in_law(ram, LawZone.NO_LEAVING) and ram.road_progress() == held, "inside Leaving Is Prohibited the ram does not move")
	crowd.remove_law(zone)
	_go(s, 4.0)
	t.check(ram.road_progress() > held + 0.2, "and rolls again when it lifts")
	_done(s)


## The gate breaking clears its cells: no path through the wall before, a path after.
static func _breach(t) -> void:
	var s := _ram_world(10.0)
	var ram: WarRam = s.ram
	var grid: WalkGrid = s.grid
	grid.stamp(Rect2(0.0, -30.0, 1.0, 60.0), true)
	var gate := Rect2(-0.5, -21.0, 2.0, 2.0)
	var a := Vector2(-5.0, -20.0)
	var b := Vector2(6.0, -20.0)
	ram.breach_with(grid, gate)
	t.check(grid.path(a, b).is_empty(), "before the gate breaks there is no path through the wall")
	_go(s, 60.0)
	t.check(not ram.gate_is_broken() and grid.path(a, b).is_empty(), "a ram still at work leaves the wall shut")
	_go(s, 185.0)
	t.check(ram.gate_is_broken() and not grid.path(a, b).is_empty(), "after gate_broken a path runs through the gate")
	_done(s)
