extends RefCounted
## MissionDirector's opt-in helpers (Tier 1 groundwork G5): confused_at() with DREAMT, send_off_watchers() with watcher_gone, and burn_why() (moved from
## WarningDirector, whose why-not still says what it said: test_warning_rework and test_starfall pin that).

static var _gone := []


static func run(t) -> void:
	_confused(t)
	_watchers(t)
	_burn(t)
	Person.frame_no = -1


static func _world() -> Dictionary:
	City.use(&"aldermere")
	var env := EnvironmentField.new()
	var town := Town.new()
	town.build(env)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = City.current().map()
	var node := Node2D.new()
	var crowd := Crowd.new().setup(field, env, town, grid, node, 3)
	crowd.spawn()
	var d := MissionDirector.new()
	d.setup(null, crowd, town, null)
	return {"crowd": crowd, "node": node, "d": d}


static func _calm(crowd: Crowd, skip := 0) -> Person:
	var seen := 0
	for v: Variant in crowd.citizens:
		var p := v as Person
		if MissionDirector._alive(p) and not p.inside and p.mind == Person.Mind.CALM:
			if seen == skip:
				return p
			seen += 1
	return null


static func _confused(t) -> void:
	var s := _world()
	var d: MissionDirector = s.d
	var p := _calm(s.crowd)
	var at := p.ground_pos
	t.check(not d.confused_at(p, at, 2.0), "a calm man is not confused")
	p.mind = Person.Mind.CONFUSED
	t.check(d.confused_at(p, at, 2.0), "confused within r of the place: yes")
	t.check(not d.confused_at(p, at + Vector2(5.0, 0.0), 2.0), "confused but farther than r from the place: no")
	t.check(not d.confused_at(null, at, 2.0), "a freed man is nobody")
	t.check(MissionDirector.DREAMT % "WARDEN" == "THE WARDEN THINKS HE DREAMT IT", "the DREAMT pattern reads as the Warning's own banner")
	t.check(MissionDirector.DREAMT % "WATCHMAN" == WarningDirector.DREAMT_BANNER, "and gives the Warning's text for its watchman")
	(s.node as Node2D).free()


static func _watchers(t) -> void:
	var s := _world()
	var d: MissionDirector = s.d
	var crowd: Crowd = s.crowd
	_gone.clear()
	d.watcher_gone.connect(func(p: Person) -> void: _gone.append(p))
	var in_town := _calm(crowd, 0)
	var out := _calm(crowd, 1)
	var far := Vector2(-400.0, -400.0)
	for q in [Vector2(-400, -400), Vector2(400, 400), Vector2(400, -400), Vector2(-400, 400)]:
		if Walls.outside(q) and Walls.way_off(q) != Vector2.INF:
			far = q
			break
	out.ground_pos = far
	d.send_off_watchers([in_town, out])
	t.check(d.is_leaving(out) and not d.is_leaving(in_town), "a watcher out of the walls is sent off; one inside is left")
	t.check(_gone.size() == 1 and _gone[0] == out, "watcher_gone is emitted once, for him")
	d.send_off_watchers([in_town, out])
	t.check(_gone.size() == 1, "and not again while he walks off")
	d.send_off_watchers([null, out])
	t.check(_gone.size() == 1, "a freed man in the list is skipped")
	d.leaving.clear()
	d.send_off_watchers([out])
	t.check(_gone.size() == 1 and not d.is_leaving(out), "one attempt per watcher: he is not tried again")
	(s.node as Node2D).free()


static func _burn(t) -> void:
	var s := _world()
	var d: MissionDirector = s.d
	var p := _calm(s.crowd)
	var at := p.ground_pos
	t.check(d.burn_why("ember", at, [p]) == MissionDirector.BURN_BANNER, "Ember on a man outdoors: he runs burning")
	t.check(d.burn_why("ember", at + Vector2(30.0, 0.0), [p]) == "", "Ember far from him says nothing")
	t.check(d.burn_why("smite", at, [p]) == "", "a key without the burn verb says nothing")
	t.check(d.burn_why("ember", at, [p], func() -> bool: return true) == "", "a cast that could stop him anyway says nothing")
	t.check(d.burn_why("ember", at, [p], func() -> bool: return false) == MissionDirector.BURN_BANNER, "a stops that says no still says he runs burning")
	t.check(d.burn_why("ember", at, [null]) == "", "a freed man is not reached")
	p.inside = true
	t.check(d.burn_why("ember", at, [p]) == "", "a man indoors is not reached")
	t.check(WarningDirector.BURN_BANNER == MissionDirector.BURN_BANNER, "the Warning reads the same banner (inherited)")
	(s.node as Node2D).free()
