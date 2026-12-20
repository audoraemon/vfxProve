extends RefCounted
## WarSquad (Crusade War Task 5): spawn, formation, march, hold, a fight to a result, fearless and frightened figures, a ranged squad's
## halt at its reach, no town duty, and the same deaths every time. Headless, on a free strip of ground stamped into Aldermere's
## grid (the War Field's own pocket is another lane's; the squads ask the grid only for walkable ground).

const DT := 0.05
const STRIP := Rect2(-28.0, -26.0, 56.0, 12.0)
const PIN := 4242


static func _melee(unit := "H1", design := "crusader_footman", n := 10, role := "") -> Dictionary:
	return {"unit": unit, "design": design, "n": n, "role": role,
		"stats": {"health": 2.0, "blow": 0.5, "reach": 0.0, "swing": 0.8, "pace": 1.0, "fearless": false, "aura": {}}}


static func _spear(n := 10) -> Dictionary:
	var m := _melee("F1", "militia_spear", n)
	m.stats.reach = 0.9
	return m


static func _archer(n := 10) -> Dictionary:
	var m := _melee("F2", "militia_archer", n)
	m.stats.health = 1.0
	m.stats.blow = 0.35
	m.stats.reach = 7.0
	m.stats.swing = 2.0
	return m


static func _world() -> Dictionary:
	var env := EnvironmentField.new()
	var town := Town.new()
	town.build(env)
	var grid := WalkGrid.new().setup(env, town)
	grid.stamp(STRIP, false)
	var field := EnemyField.new()
	field.env = env
	field.bounds = TownLayout.MAP
	var world := Node2D.new()
	var crowd := Crowd.new().setup(field, env, town, grid, world, 5)
	crowd.profile = ResponseProfile.for_tier(ResponseProfile.Tier.PREPARED)
	crowd.spawn()
	var i := 0
	for p in crowd.citizens + crowd.soldiers:
		p.ground_pos = Vector2(26.0 - float(i % 20) * 0.3, 26.0 - float(i / 20) * 0.3)
		p.mind = Person.Mind.CALM
		p.hold_pace(PIN, 0.0)
		i += 1
	Person.frame_no = 0
	var d := MissionDirector.new()
	d.crowd = crowd
	return {"env": env, "town": town, "grid": grid, "field": field, "world": world, "crowd": crowd, "d": d, "all": [] as Array[Person], "squads": []}


static func _done(s: Dictionary) -> void:
	Person.frame_no = -1
	(s.crowd as Crowd).clear()
	(s.world as Node).free()


## A squad of `members` for `side` at `at`, its figures kept in s.all to be stepped, ordered.
static func _squad(s: Dictionary, side: int, members: Array, at: Vector2, index := 0) -> WarSquad:
	var sq := WarSquad.make(s.d, side, {"members": members, "tint": Color(0.9, 0.8, 0.3) if side == WarSquad.SIDE_HALCYON else Color(0.3, 0.7, 0.4)}, at, index)
	for p in sq.members():
		(s.all as Array).append(p)
	(s.squads as Array).append(sq)
	return sq


static func _run(s: Dictionary, seconds: float, each := Callable()) -> void:
	for i in roundi(seconds / DT):
		Person.frame_no += 1  # the engine's frame count does not move inside a test: Person's calm-rate skipping reads this
		for sq: WarSquad in s.squads:
			sq.step(DT)
		for p: Person in s.all:
			if is_instance_valid(p):
				p.frame(DT)
		if each.is_valid():
			each.call()


static func run(t) -> void:
	_spawn(t)
	_march_hold(t)
	_duel(t)
	_fear(t)
	_ranged(t)
	_deterministic(t)
	_routes_spread(t)


## Spawn: ten in formation, on a side, no town duty.
static func _spawn(t) -> void:
	var s := _world()
	var at := Vector2(-20.0, -20.0)
	var sq := _squad(s, WarSquad.SIDE_OURS, [_spear(10)], at)
	t.check(sq.alive() == 10 and sq.started() == 10, "a squad of 10 spawns 10 figures")
	var spread := 0.0
	var duty := false
	for p in sq.members():
		spread = maxf(spread, p.ground_pos.distance_to(sq.centre()))
		duty = duty or p.post_group != -1 or p.corps != Person.Corps.NONE or p.on_guard_job or p.on_beat()
		t.check(p.side == WarSquad.SIDE_OURS and p.soldier and p.design_wanted == "militia_spear" and p.fight_reach == 0.9
			and is_equal_approx(p.health, 2.0) and p.tabard_tint.a > 0.0, "a figure is a spearman of our side, health 2, reach 0.9, tinted")
	t.check(spread > 0.5 and spread < 4.0, "they stand in ranks round the centre, not on one spot (%.2f)" % spread)
	t.check(not duty, "a squad's figures take no town duty: no post group, no corps, no guard job, no beat")
	var f := WarSquad.make(s.d, WarSquad.SIDE_HALCYON, {"members": [_melee("H5", "flagellant", 3), _melee("H7", "standard_bearer", 1, "bearer")]}, Vector2(-20.0, -18.0), 1)
	t.check(f.alive() == 4 and f.bearer != null and f.bearer.is_alive(), "a squad names its bearer")
	_done(s)


## Marching: the squad reaches a point 12 units off at its pace and keeps its ranks; holding: it stands where told.
static func _march_hold(t) -> void:
	var s := _world()
	var sq := _squad(s, WarSquad.SIDE_HALCYON, [_melee("H1", "crusader_footman", 10)], Vector2(-24.0, -20.0))
	var c0 := sq.centre()
	var goal := Vector2(-12.0, -20.0)
	sq.order(WarSquad.Order.MARCH, goal)
	_run(s, 14.0)
	var c6 := sq.centre()
	t.check(c6.x > c0.x + 1.5 and c6.x < -12.0, "marching: it is on the road after 14 s (x %.1f)" % c6.x)
	_run(s, 36.0)
	var far := 0.0
	for p in sq.members():
		far = maxf(far, p.ground_pos.distance_to(goal))
	t.check(sq.centre().distance_to(goal) < 2.0 and far < 5.5, "after 50 s it stands at the goal, in ranks (centre %.1f off, widest %.1f)" % [sq.centre().distance_to(goal), far])
	# Hold: told to hold a point, it goes there and stays.
	var at := Vector2(-10.0, -20.0)
	sq.order(WarSquad.Order.HOLD, at)
	_run(s, 10.0)
	var c := sq.centre()
	_run(s, 10.0)
	t.check(c.distance_to(sq.centre()) < 0.5 and sq.centre().distance_to(at) < 1.5, "holding: it stays on its line (%.2f)" % sq.centre().distance_to(at))
	_done(s)


## Two squads of 10 meet and fight to a result within 60 s with deaths on both sides.
static func _duel_world() -> Dictionary:
	var s := _world()
	var a := _squad(s, WarSquad.SIDE_HALCYON, [_melee("H1", "crusader_footman", 10)], Vector2(-20.0, -20.0), 0)
	var b := _squad(s, WarSquad.SIDE_OURS, [_melee("F1", "militia_spear", 10)], Vector2(-9.0, -20.0), 1)
	a.order(WarSquad.Order.MARCH, Vector2(-5.0, -20.0))
	b.order(WarSquad.Order.HOLD, Vector2(-9.0, -20.0))
	return s


static func _duel(t) -> void:
	var s := _duel_world()
	var a: WarSquad = s.squads[0]
	var b: WarSquad = s.squads[1]
	var a_down := 0
	var b_down := 0
	var clock := 0.0
	var ended := -1.0
	for i in roundi(60.0 / DT):
		_run(s, DT)
		clock += DT
		if a.alive() == 0 or b.alive() == 0:
			ended = clock
			break
	a_down = a.started() - a.alive()
	b_down = b.started() - b.alive()
	t.check(ended > 0.0 and a_down + b_down >= 10 and (a_down > 0 or b_down > 0),  # spears hold a shieldwall: two ranks fight to the footmen's one
		"two squads of 10 fight to a result inside 60 s, with deaths (result at %.1f s; %d and %d down)" % [ended, a_down, b_down])
	var fallen := a.take_fallen()
	t.check(fallen.size() > 0 and fallen[0].has("unit") and a.take_fallen().is_empty(), "the fallen are handed to the director once")
	_done(s)


## A fearless squad does not panic under a fear call; an ordinary one does, and counts its fled.
static func _fear(t) -> void:
	var s := _world()
	var m := _melee("H5", "flagellant", 5)
	m.stats.fearless = true
	var brave := _squad(s, WarSquad.SIDE_HALCYON, [m], Vector2(-20.0, -20.0), 0)
	var meek := _squad(s, WarSquad.SIDE_OURS, [_spear(5)], Vector2(15.0, -20.0), 1)
	_run(s, 1.0)
	for sq in [brave, meek]:
		for p in sq.members():
			p.panic(p.ground_pos + Vector2(1.0, 1.0), 6.0, &"test")
	_run(s, 0.6)
	var braves := 0
	for p in brave.members():
		if p.mind == Person.Mind.PANIC or p.mind == Person.Mind.FLEE:
			braves += 1
	var meeks := 0
	for p in meek.members():
		if p.mind == Person.Mind.PANIC or p.mind == Person.Mind.FLEE:
			meeks += 1
	t.check(braves == 0 and brave.fled() == 0, "a fearless squad does not panic under a fear call")
	t.check(meeks == 5 and meek.fled() == 5, "an ordinary squad does, and its squad counts the fled (%d, %d)" % [meeks, meek.fled()])
	_done(s)


## A ranged squad halts at its reach and shoots: it never closes to melee on an enemy that holds its ground.
static func _ranged(t) -> void:
	var s := _world()
	var shooters := _squad(s, WarSquad.SIDE_HALCYON, [_archer(8)], Vector2(-26.0, -20.0), 0)
	var line := _squad(s, WarSquad.SIDE_OURS, [_spear(8)], Vector2(-8.0, -20.0), 1)
	shooters.order(WarSquad.Order.SHOOT, Vector2(-2.0, -20.0))
	line.order(WarSquad.Order.HOLD, Vector2(-8.0, -20.0))
	var st := {"closest": INF, "blood": -1.0, "clock": 0.0}
	var probe := func() -> void:
		st.clock += DT
		for p in shooters.members():
			for q in line.members():
				st.closest = minf(st.closest, p.ground_pos.distance_to(q.ground_pos))
		if st.blood < 0.0:
			for q in line.members():
				if q.health < 2.0:
					st.blood = st.clock
	_run(s, 50.0, probe)
	var closest: float = st.closest
	var first_blood: float = st.blood
	t.check(first_blood > 0.0, "the archers hurt the line from afar (first blood at %.1f s)" % first_blood)
	t.check(closest > 3.5 and closest < 8.0, "they halt near their reach of 7 and never close to melee (closest %.2f)" % closest)
	_done(s)


## No luck: the same squads and the same orders fall the same way twice.
static func _deterministic(t) -> void:
	var seen: Array[String] = []
	for k in 2:
		var s := _duel_world()
		_run(s, 25.0)
		var a: WarSquad = s.squads[0]
		var b: WarSquad = s.squads[1]
		var hp := PackedStringArray()
		for p: Person in s.all:
			hp.append("%.2f" % (p.health if p.is_alive() else -1.0))
		seen.append("%d %d %s" % [a.alive(), b.alive(), ",".join(hp)])
		_done(s)
	t.check(seen[0] == seen[1], "the same squads fight to the same end twice: %s" % seen[0].substr(0, 40))


## A lone squad of 24 told to march starts its figures' routes a few a frame (SENDS_PER_STEP), not all in the one look frame; every one is on his way inside the second.
static func _routes_spread(t) -> void:
	var s := _world()
	var sq := _squad(s, WarSquad.SIDE_OURS, [_spear(24)], Vector2(-20.0, -20.0))
	sq.order(WarSquad.Order.MARCH, Vector2(0.0, -20.0))
	var st := {"first": -1, "gone": -1.0, "t": 0.0}
	_run(s, 1.0, func() -> void:
		st.t += DT
		var w := sq.sends_waiting()
		if int(st.first) < 0 and w > 0:
			st.first = w
		if float(st.gone) < 0.0 and int(st.first) > 0 and w == 0:
			st.gone = st.t)
	var waiting0 := int(st.first)
	var gone := float(st.gone)
	var routed := 0
	for p in sq.members():
		routed += 1 if p.mind == Person.Mind.POST and p.anchor != Vector2.INF else 0
	t.check(waiting0 > WarSquad.SENDS_PER_STEP, "a look queues the whole squad's routes (%d waiting), not sent in one frame" % waiting0)
	t.check(gone > 0.0 and gone <= 0.6 and routed >= 20, "and every figure is on his way within %.2f s (%d of 24 routed)" % [gone, routed])
	_done(s)
