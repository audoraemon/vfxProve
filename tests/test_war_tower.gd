extends RefCounted
## WarTower (Crusade War 2 Task 4): the road and the dock in all 72 layouts, the arrival at 205 s from a start at 84 s, three blows (fire two, one per cast), the crew rule, docking and landing,
## the load on the wall walk (stationed, never walking: the wall is solid in the real grid), the unbar that counts only while three stand, and the wreck, the halt and the refusals.

const SQ := preload("res://tests/test_war_squad.gd")
const RIDERS := preload("res://tests/test_war_riders.gd")
const DT := 0.25
const START := WarTower.TOWER_START


## Stub crew: soldiers set down on the tower each step (never stepped themselves), so only crew_beside() is under test.
static func _stubs(crowd: Crowd, n: int) -> Array[Person]:
	var out: Array[Person] = []
	for i in n:
		out.append(crowd.add_soldier(Vector2(20.0, 25.0)))
	return out


## A tower with stub crew on `field`, in a world `s` (it needs s.field, s.world, s.crowd): `s.tower`, `s.crew`, `s.clock`, `s.log`.
static func _tower(s: Dictionary, f: WarField, crew_n := 4) -> WarTower:
	var tw := WarTower.new().setup_tower(s.field, s.world, WarTower.road_to_bend(f), WarTower.TOWER_DOCK, s.crowd)
	s["tower"] = tw
	if crew_n > 0 or not s.has("crew"):
		s["crew"] = _stubs(s.crowd, crew_n)
	tw.crew = s.crew
	s["clock"] = 0.0
	s["serial"] = 0
	s["log"] = {"docked": [], "landed": [], "unbarred": [], "wrecked": 0}
	tw.cast_serial = func() -> int: return s.serial
	tw.docked.connect(func() -> void: s.log.docked.append(s.clock))
	tw.landed.connect(func(figures: Array) -> void: s.log.landed.append([s.clock, figures]))
	tw.unbarred.connect(func(blows: int) -> void: s.log.unbarred.append([s.clock, blows]))
	tw.tower_wrecked.connect(func() -> void: s.log.wrecked += 1)
	return tw


static func _go(s: Dictionary, seconds: float, dt := DT, each := Callable()) -> void:
	var tw: WarTower = s.tower
	for i in roundi(seconds / dt):
		s.clock += dt
		for p in s.crew:
			if is_instance_valid(p) and p.is_alive():
				p.ground_pos = tw.ground_pos
		tw.tick(dt)
		if each.is_valid():
			each.call()


static func _cast(s: Dictionary, kind := &"lightning") -> bool:
	s.serial += 1
	return (s.field as EnemyField).kill(s.tower, kind)


static func _free_tower(s: Dictionary) -> void:
	if is_instance_valid(s.tower):
		(s.tower as WarTower).free()


static func run(t) -> void:
	_numbers(t)
	_roads_and_arrival(t)
	_blows(t)
	_crew_rule(t)
	_refusals(t)
	_dock_sequence(t)
	_cross_walk(t)
	_wall_walk(t)
	_wrecks(t)
	_halt_and_crew(t)


static func _numbers(t) -> void:
	t.check(WarTower.TOWER_BLOWS == 3 and WarTower.TOWER_ARRIVE == 205.0 and WarTower.TOWER_NEW_CREWS == 1 and WarTower.LAND_SECONDS == 6.0 and WarTower.UNBAR_SECONDS == 20.0 \
			and WarTower.UNBAR_MIN == 3 and WarTower.UNBAR_BLOWS == 4 and WarTower.TOWER_DOCK == Vector2(34.5, -9.2), "the tower's numbers are the spec's")
	var slots := {}
	var on_wall := true
	for i in WarTower.LOAD_SIZE:
		var g := WarTower.wall_slot(i)
		slots[g] = true
		on_wall = on_wall and WarField.WALL.has_point(g) and not WarField.fixed([0, 0, 0, 0, 0]).gate_rect().grow(0.5).has_point(g)
	t.check(slots.size() == 8 and on_wall, "the load's eight places are distinct, on the wall walk and clear of the gate's opening")


static func _roads_and_arrival(t) -> void:
	var s := SQ._world()
	var worst := 0.0
	var bad := ""
	var n := 0
	for picks in WarField.combinations():
		var f := WarField.fixed(picks)
		var road := WarTower.road_for(f)
		var blockers := WarFieldCity.new(f).blockers()
		var leg_a := road[road.size() - 2]
		var leg_b := road[road.size() - 1]
		var steps := int(leg_a.distance_to(leg_b) / 0.5)
		for k in steps + 1:
			var p := leg_a.lerp(leg_b, float(k) / float(maxi(steps, 1)))
			for r in blockers:
				if r.grow(0.3).has_point(p):
					bad = "%s: the dock leg meets %s at %s" % [str(picks), str(r), str(p)]
		if leg_b != WarTower.TOWER_DOCK or leg_a != f.road()[f.road().size() - 2] or road.size() != f.road().size():
			bad = "%s: the tower's road is not the ram's road to its last bend, then the dock" % str(picks)
		var tw := _tower(s, f, 4 if n == 0 else 0)
		_go(s, 140.0)
		n += 1
		var arrive: float = START + (s.log.docked[0] if not (s.log.docked as Array).is_empty() else 999.0)
		worst = maxf(worst, absf(arrive - WarTower.TOWER_ARRIVE))
		if absf(arrive - WarTower.TOWER_ARRIVE) > 5.0:
			bad = "%s: docked at %.1f s" % [str(picks), arrive]
		if (s.log.docked as Array).size() != 1 or not tw.is_docked() or tw.ground_pos.distance_to(WarTower.TOWER_DOCK) > 0.01:
			bad = "%s: docked %d times, at %s" % [str(picks), (s.log.docked as Array).size(), str(tw.ground_pos)]
		(s.field as EnemyField).remove(tw)
		_free_tower(s)
		if bad != "":
			break
	t.check(n == 72 and bad == "", "unhindered it docks at 205 s +-5 from a start at 84 s on every layout (worst %.1f s off, %s)" % [worst, bad])
	SQ._done(s)


static func _blows(t) -> void:
	var s := SQ._world()
	var tw := _tower(s, WarField.fixed([0, 0, 0, 0, 0]))
	_go(s, 2.0)
	t.check(not (s.field as EnemyField).kill(tw, &"frenzy") and tw.blows_left() == 3, "a melee blow is nothing")
	t.check(not _cast(s) and tw.blows_left() == 2, "a power blow is one")
	t.check(not (s.field as EnemyField).kill(tw, &"lightning") and tw.blows_left() == 2, "the same cast again counts once")
	_go(s, 1.0)
	t.check(_cast(s, &"fire") and tw.wrecked() and tw.blows_left() == 0, "a power blow and a fire blow (1 + 2) wreck it")
	_free_tower(s)
	# Fire counts two.
	var tw2 := _tower(s, WarField.fixed([0, 0, 0, 0, 0]))
	_go(s, 1.0)
	t.check(not _cast(s, &"fire") and tw2.blows_left() == 1 and not tw2.wrecked(), "a fire blow counts two")
	_go(s, 1.0)
	t.check(not (s.field as EnemyField).kill(tw2, &"fire") and tw2.blows_left() == 1, "two burns of one cast count once (a cast's second burn)")
	_go(s, 1.0)
	t.check(_cast(s, &"lightning") and tw2.wrecked() and s.log.wrecked == 1, "one more cast wrecks it, and says so once")
	_free_tower(s)
	# A cast's lightning then its fire: the heavier counts, not both.
	var tw3 := _tower(s, WarField.fixed([0, 0, 0, 0, 0]))
	_go(s, 1.0)
	s.serial += 1
	(s.field as EnemyField).kill(tw3, &"lightning")
	(s.field as EnemyField).kill(tw3, &"fire")
	t.check(tw3.blows_left() == 1, "a cast's lightning and its fire count two together, not three (%d left)" % tw3.blows_left())
	(s.field as EnemyField).kill(tw3, &"fire")
	t.check(tw3.blows_left() == 1, "and a third hit of that cast is nothing")
	_go(s, 1.0)
	_cast(s, &"fire")
	t.check(tw3.wrecked() and tw3.tag_words() == "", "a second fire cast wrecks it (never below none)")
	var at := tw3.ground_pos
	_go(s, 5.0)
	t.check(tw3.ground_pos == at and tw3.state == DummyEnemy.State.DEAD and not tw3.fold(Vector2.ZERO), "a wrecked tower rolls no more")
	_free_tower(s)
	SQ._done(s)


static func _crew_rule(t) -> void:
	var s := SQ._world()
	var f := WarField.fixed([0, 0, 0, 0, 0])
	var tw := _tower(s, f)
	var made := {"n": 0}
	tw.new_crew_provider = func() -> Array:
		made.n += 1
		var fresh := _stubs(s.crowd, 3)
		for p in fresh:
			(s.crew as Array).append(p)
		return fresh
	_go(s, 10.0)
	var s0 := tw.road_progress()
	t.check(s0 > 1.0 and tw.crew_beside() >= 2 and tw.tag_words().begins_with("TOWER - WALL IN ~"), "rolling with its crew; the tag gives its arrival ('%s')" % tw.tag_words())
	t.check(tw.eta() > 100.0 and tw.eta() < 125.0, "its ETA is about 111 s at 10 s (%.1f)" % tw.eta())
	var crew1: Array[Person] = []
	crew1.append_array(tw.crew)
	for k in 3:
		(s.field as EnemyField).kill(crew1[k], &"lightning")
	_go(s, 1.0)
	var stopped := tw.road_progress()
	_go(s, 6.0)
	t.check(tw.crew_beside() < 2 and tw.road_progress() == stopped, "with fewer than two crew it stands")
	t.check(tw.new_crew_in() > 8.0 and tw.tag_words().begins_with("NEW CREW"), "a fresh crew is coming ('%s')" % tw.tag_words())
	_go(s, 15.0)
	t.check(made.n == 1 and tw.crew_beside() >= 2 and tw.road_progress() > stopped, "20 s on the one fresh crew has come and it rolls again")
	for p in tw.crew:
		if is_instance_valid(p) and p.is_alive():
			(s.field as EnemyField).kill(p, &"lightning")
	var left := tw.road_progress()
	_go(s, 60.0)
	t.check(made.n == 1 and tw.crews_left() == 0 and tw.road_progress() == left and tw.tag_words() == "TOWER STANDS", "one fresh crew only: then it stands for good ('%s')" % tw.tag_words())
	_free_tower(s)
	SQ._done(s)


static func _refusals(t) -> void:
	var s := SQ._world()
	var tw := _tower(s, WarField.fixed([0, 0, 0, 0, 0]))
	_go(s, 5.0)
	t.check(tw.refusal_for("skylift", tw.ground_pos + Vector2(1.0, 0.0)) == "heavy" and tw.refusal_for("skylift", tw.ground_pos + Vector2(9.0, 0.0)) == "", "Skylift on the tower is refused, away from it not")
	t.check(tw.takes(tw.ground_pos, 1.0) == tw.ground_pos and tw.takes(tw.ground_pos + Vector2(4.0, 0.0), 1.0) == Vector2.INF, "Ember and Blight may take it")
	tw.knock(Vector2.ONE)
	t.check(not tw.wrap_to(Vector2.ZERO) and not tw.fold(Vector2.ZERO), "nothing shoves or folds it")
	_free_tower(s)
	SQ._done(s)


## A real War Field world and a tower docked on it with a load of eight on the wall walk.
static func _dock_world(counts := Callable()) -> Dictionary:
	var s := RIDERS.pocket([0, 0, 0, 0, 0])
	var f: WarField = (s.city as WarFieldCity).field
	var tw := _tower(s, f)
	var load: Array[Person] = []
	for i in 8:
		var at: Vector2 = (s.grid as WalkGrid).nearest_walkable(Vector2(-33.0, -4.0 + float(i)))
		var p := (s.crowd as Crowd).add_soldier(at)
		p.set_meta(&"load_i", i)
		load.append(p)
	s["load"] = load
	tw.load_provider = func() -> Array: return load
	if counts.is_valid():
		tw.unbar_counts = counts
	return s


static func _dock_done(s: Dictionary) -> void:
	_free_tower(s)
	RIDERS.pocket_done(s)


## Docked at TOWER_DOCK: `docked` once, the load on the wall six seconds later, the unbar 20 s while three count, then 4 gate blows once.
static func _dock_sequence(t) -> void:
	var standing := {"n": 8}
	var s := _dock_world(func(p: Person) -> bool: return (s_index(p) < standing.n))
	var tw: WarTower = s.tower
	_go(s, 160.0, 0.25)
	t.check(tw.is_docked() and (s.log.docked as Array).size() == 1, "it docks, once")
	var docked_at: float = s.log.docked[0]
	t.check((s.log.landed as Array).size() == 1 and absf(float(s.log.landed[0][0]) - docked_at - WarTower.LAND_SECONDS) < 0.6, "its load lands LAND_SECONDS after it docks")
	var figs: Array = s.log.landed[0][1]
	var on_wall := figs.size() == 8
	var solid := true
	for i in figs.size():
		var p: Person = figs[i]
		on_wall = on_wall and p.ground_pos == WarTower.wall_slot(i) and WarField.WALL.has_point(p.ground_pos)
		solid = solid and not (s.grid as WalkGrid).walkable(p.ground_pos)
	var risen := true
	for p: Person in figs:
		risen = risen and is_equal_approx(p.deck_h, WarTower.WALK_H) and p.z_index == WarTower.DOCKED_Z
	t.check(on_wall and solid, "eight figures stand on the wall walk (solid ground in the grid, so they are placed, not walked)")
	t.check(risen, "they are drawn on the walk (WALK_H up, above the wall sprite)")
	t.check((s.log.unbarred as Array).size() == 1 and s.log.unbarred[0][1] == 4 and absf(float(s.log.unbarred[0][0]) - float(s.log.landed[0][0]) - WarTower.UNBAR_SECONDS) < 0.6,
		"with all eight standing the unbar falls %d s after the landing: 4 gate blows" % int(WarTower.UNBAR_SECONDS))
	_dock_done(s)

	# Only while three stand: with two the countdown waits; with three it runs 20 s to 4 blows, once.
	standing = {"n": 2}
	var s2 := _dock_world(func(p: Person) -> bool: return (s_index(p) < standing.n))
	var tw2: WarTower = s2.tower
	_go(s2, 140.0, 0.25)
	_go(s2, 25.0, 0.25)
	t.check(tw2.unbar_left() == WarTower.UNBAR_SECONDS and (s2.log.unbarred as Array).is_empty() and tw2.tag_words().begins_with("UNBAR HELD"), "with two standing it does not count ('%s')" % tw2.tag_words())
	standing.n = 3
	_go(s2, 10.0, 0.25)
	t.check(absf(tw2.unbar_left() - 10.0) < 0.6 and tw2.tag_words() == "UNBARRING 10" and tw2.unbar_running(), "with three it counts: 10 s left ('%s')" % tw2.tag_words())
	standing.n = 2
	_go(s2, 8.0, 0.25)
	t.check(absf(tw2.unbar_left() - 10.0) < 0.6 and (s2.log.unbarred as Array).is_empty(), "it waits again when one is lost")
	standing.n = 8
	_go(s2, 12.0, 0.25)
	t.check((s2.log.unbarred as Array).size() == 1 and s2.log.unbarred[0][1] == 4 and tw2.is_unbarred(), "at 0 it fires unbarred(4), once")
	_go(s2, 30.0, 0.25)
	t.check((s2.log.unbarred as Array).size() == 1 and tw2.tag_words() == "", "and never again")
	_dock_done(s2)


## The load crossing the ramp shows its walk clip (a director's move is no step of his own, CW3-24); standing on the walk it does not; a Person never shown a walk is unchanged.
static func _cross_walk(t) -> void:
	var s := _dock_world()
	var tw: WarTower = s.tower
	var guard := 0
	while not tw.has_landed() and guard < 2000:
		_go(s, 0.25, 0.25)
		guard += 1
	var figs: Array = s.log.landed[0][1] if not (s.log.landed as Array).is_empty() else []
	t.check(figs.size() == 8, "the load landed (%d)" % figs.size())
	var stranger := (s.crowd as Crowd).add_soldier(Vector2(20.0, 25.0))
	var before := stranger._sprite_pose_code()
	var walking := 0
	var seen := 0
	for i in 4:
		_go(s, 0.25, 0.25)
		Person.frame_no += 1
		for p: Person in figs:
			p.tick(0.25)
			seen += 1
			walking += 1 if p._sprite_pose()[0] == &"walk" else 0
	t.check(walking == seen and seen == 32, "while the load crosses the ramp every figure shows his walk clip (%d of %d)" % [walking, seen])
	_go(s, 3.0, 0.25)
	var still := 0
	for i in 8:
		Person.frame_no += 1
		for p: Person in figs:
			p.tick(0.25)
	for p: Person in figs:
		still += 1 if p._sprite_pose()[0] == &"idle" or p._sprite_pose()[0] == &"talk" else 0
	t.check(still == 8, "standing on the walk again they do not walk (%d idle of 8)" % still)
	t.check(stranger.walk_anim_until == 0.0 and stranger._sprite_pose_code() == before, "a Person never given a walk shows what he showed before")
	_dock_done(s)


static func s_index(p: Person) -> int:
	return int(p.get_meta(&"load_i", 99))


## The wall is solid in the real grid: figures set down on it must never walk, planned a path or lose their place, in 60 s of the engine's own frames, even listed in a squad.
static func _wall_walk(t) -> void:
	var s := RIDERS.pocket([0, 0, 0, 0, 0])
	var f: WarField = (s.city as WarFieldCity).field
	var tw := _tower(s, f)
	var sq := WarSquad.make(s.d, WarSquad.SIDE_HALCYON, {"members": [SQ._melee("H1", "crusader_footman", 8)], "tint": Color(0.9, 0.8, 0.3)}, Vector2(-20.0, -2.0), 0)
	tw.load_provider = func() -> Array: return sq.members()
	_go(s, 140.0, 0.25)
	var figs: Array = s.log.landed[0][1] if not (s.log.landed as Array).is_empty() else []
	t.check(figs.size() == 8 and tw.has_landed(), "the load of a squad landed on the wall")
	var goals := 0
	var moved := 0.0
	var start: Array[Vector2] = []
	for p: Person in figs:
		start.append(p.ground_pos)
		goals += 1 if p.has_goal() else 0
	t.check(goals == 0, "no figure of the load has a goal or a path when it lands")
	# 60 s of the real frames, the squad still listing them (the director must take them off it, but nothing here walks them if it does not).
	var ever_goal := 0
	for i in 1200:
		Person.frame_no += 1
		sq.step(0.05)
		for p: Person in figs:
			p.frame(0.05)
			if p.has_goal():
				ever_goal += 1
	for i in figs.size():
		moved = maxf(moved, (figs[i] as Person).ground_pos.distance_to(start[i]))
	t.check(moved < 0.01, "after 60 s of frames, squad orders and all, no figure has moved from its place on the wall (%.3f)" % moved)
	var still_on := true
	for p: Person in figs:
		still_on = still_on and WarField.WALL.has_point(p.ground_pos) and p.is_alive()
	t.check(still_on, "and all eight are still on the wall")
	print("  [wall walk] goals planned while the squad listed them: %d of %d figure-steps" % [ever_goal, 1200 * figs.size()])
	_free_tower(s)
	RIDERS.pocket_done(s)


## Wrecked while docked (before the load lands) and mid-unbar: the countdown stops and nothing fires.
static func _wrecks(t) -> void:
	var s1 := _dock_world()
	var tw1: WarTower = s1.tower
	var guard := 0
	while not tw1.is_docked() and guard < 2000:
		_go(s1, 0.25)
		guard += 1
	_go(s1, 3.0, 0.25)
	_cast(s1, &"fire")
	_go(s1, 1.0)
	_cast(s1, &"fire")
	t.check(tw1.wrecked() and s1.log.wrecked == 1, "wrecked while docked")
	_go(s1, 40.0, 0.25)
	t.check((s1.log.landed as Array).is_empty() and (s1.log.unbarred as Array).is_empty() and tw1.tag_words() == "", "wrecked before the load lands: it never lands and nothing unbars")
	_dock_done(s1)

	var s2 := _dock_world()
	var tw2: WarTower = s2.tower
	guard = 0
	while not tw2.has_landed() and guard < 2000:
		_go(s2, 0.25)
		guard += 1
	_go(s2, 8.0, 0.25)
	var left := tw2.unbar_left()
	t.check(left < 14.0 and left > 8.0, "mid-unbar: %.1f s left" % left)
	_cast(s2, &"fire")
	_go(s2, 1.0)
	_cast(s2, &"fire")
	_go(s2, 40.0, 0.25)
	t.check(tw2.wrecked() and tw2.unbar_left() >= left - 1.5 and (s2.log.unbarred as Array).is_empty(), "wrecked mid-unbar: the countdown stops and the gate takes no blow (%.1f left)" % tw2.unbar_left())
	_dock_done(s2)


## The battle over before it docks: nothing happens. A crew gone after docking: the unbar goes on.
static func _halt_and_crew(t) -> void:
	var s := _dock_world()
	var tw: WarTower = s.tower
	_go(s, 100.0, 0.25)
	tw.halt()
	_go(s, 60.0, 0.25)
	t.check((s.log.docked as Array).is_empty() and (s.log.landed as Array).is_empty() and (s.log.unbarred as Array).is_empty() and tw.tag_words() == "", "docking after the battle is won: nothing happens")
	_dock_done(s)

	var s2 := _dock_world()
	var tw2: WarTower = s2.tower
	var guard := 0
	while not tw2.is_docked() and guard < 2000:
		_go(s2, 0.25)
		guard += 1
	for p in s2.crew:
		(s2.field as EnemyField).kill(p, &"lightning")
	_go(s2, 40.0, 0.25)
	t.check((s2.log.landed as Array).size() == 1 and (s2.log.unbarred as Array).size() == 1, "its crew gone (or turned) once it is docked: the load still lands and unbars")
	_dock_done(s2)
