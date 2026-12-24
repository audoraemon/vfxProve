extends RefCounted
## WarCatapult (Crusade War 2 Task 4): its emplacement in all 72 layouts, the roll to it, a stone every 14 s with its shadow 2.5 s before and its landing numbers, no target no throw,
## two blows (one per cast), the crew rule (held crew cannot load, one fresh crew), Skylift refused on the engine, a turned crew asking for Halcyon's block, and the wreck cancelling a stone.

const SQ := preload("res://tests/test_war_squad.gd")
const DT := SQ.DT
const ROAD_FROM := Vector2(-26.0, -20.0)
const SITE := Vector2(-10.0, -20.0)


static func _crew(s: Dictionary, cat: WarCatapult, at: Vector2, index := 0) -> WarSquad:
	var m := SQ._melee("H8", "crusader_footman", 3)
	var sq := SQ._squad(s, WarSquad.SIDE_HALCYON, [m], at, index)
	sq.order(WarSquad.Order.CREW, cat)
	return sq


## The world and a catapult on a 40-unit road emplaced at SITE (16 along), its crew of three, a log of every signal, and a target the test sets.
static func _world(site := SITE) -> Dictionary:
	var s := SQ._world()
	var road := PackedVector2Array([ROAD_FROM, ROAD_FROM + Vector2(40.0, 0.0)])
	var cat := WarCatapult.new().setup(s.field, s.world, road, site, s.crowd)
	s["cat"] = cat
	s["clock"] = 0.0
	s["target"] = Vector2(5.0, -20.0)
	s["asked"] = []
	s["serial"] = 0
	s["log"] = {"warned": [], "thrown": [], "landed": [], "hurt": [], "wrecked": 0, "cancelled": [], "emplaced": -1.0}
	cat.target_provider = func(for_halcyon: bool) -> Vector2:
		s.asked.append(for_halcyon)
		return s.target
	cat.hurt_at = func(at: Vector2, r: float, hurt: float) -> void: s.log.hurt.append([s.clock, at, r, hurt])
	cat.cast_serial = func() -> int: return s.serial
	cat.throw_warned.connect(func(at: Vector2, eta: float) -> void: s.log.warned.append([s.clock, at, eta]))
	cat.stone_thrown.connect(func(from: Vector2, to: Vector2, flight: float) -> void: s.log.thrown.append([s.clock, from, to, flight]))
	cat.stone_landed.connect(func(at: Vector2) -> void: s.log.landed.append([s.clock, at]))
	cat.catapult_wrecked.connect(func() -> void: s.log.wrecked += 1)
	cat.throw_cancelled.connect(func(at: Vector2) -> void: s.log.cancelled.append(at))
	cat.emplaced.connect(func() -> void: s.log.emplaced = s.clock)
	var squad := _crew(s, cat, road[0])
	cat.crew = squad.members()
	return s


static func _go(s: Dictionary, seconds: float, each := Callable()) -> void:
	var cat: WarCatapult = s.cat
	SQ._run(s, seconds, func() -> void:
		s.clock += DT
		cat.tick(DT)
		if each.is_valid():
			each.call())


static func _done(s: Dictionary) -> void:
	if is_instance_valid(s.cat):
		(s.cat as WarCatapult).free()
	SQ._done(s)


## One cast's blow (a new serial each).
static func _cast(s: Dictionary, kind := &"lightning") -> bool:
	s.serial += 1
	return (s.field as EnemyField).kill(s.cat, kind)


static func run(t) -> void:
	_emplacements(t)
	_throws(t)
	_no_target(t)
	_blows(t)
	_wreck_cancels(t)
	_crew_rule(t)
	_held_and_turned(t)
	_refusals(t)
	_marks_and_shots(t)
	_parts(t)
	_stone_in_view(t)
	_fallback(t)


## The stone can be followed (Crusade War 4 play-test fault 10): it is lifted from the loader's hands over the rim into the cup, stands in the cup till the arm has swung up, leaves from there, flies
## over an arc and comes down on the point it was thrown at.
static func _stone_in_view(t) -> void:
	var s := _world()
	var cat: WarCatapult = s.cat
	var lift := []
	var slam := [0, 0]
	_go(s, 105.0, func() -> void:
		var at := cat.lifted_stone()
		if at != Vector2.INF:
			lift.append([cat.load_phase(), at, cat.stone_in_cup()])
		if cat._arm_loosed:
			slam[0 if cat.since_release() < WarRig.SLAM else 1] += 1 if cat.stone_in_cup() else 0)
	t.check(cat._has_thrown and lift.size() >= 5, "the loader's stone is lifted into the cup in view (%d looks)" % lift.size())
	if lift.size() >= 5:
		var side := -1.0 if cat.drawn_left() else 1.0
		var hand := WarParts.crew_px("catapult", "sw" if cat.drawn_left() else "se", &"load", 0) + WarRig.stone_hand(3, 5, false) * Vector2(side, 1.0)
		var cup := cat.cup_px(WarRig.ARM_COCKED)
		var top := 0.0
		var both := false
		var span := 1.0  # (the looks of one load: the first is near the hands, the last near the cup)
		for r in lift:
			top = maxf(top, minf(hand.y, cup.y) - (r[1] as Vector2).y)
			both = both or bool(r[2])
			span = minf(span, float(r[0]))
		t.check(span < WarRig.LOAD_LIFT + 0.12 and (lift[0][1] as Vector2).distance_to(hand) < 6.0, "it starts from his hands (%s, hands %s)" % [lift[0][1], hand])
		t.check(top >= 5.0 and not both, "goes up over the rim (%.1f px) and is never drawn twice" % top)
	# In flight: from the cup's place with the arm up, over the straight line, down on the target.
	var from := Vector2(3.0, 2.0)
	var to := Vector2(19.0, -3.0)
	var up := cat.cup_px(0.0)
	t.check(up.y < -28.0, "the cup of the raised arm is over the machine (%s)" % up)
	var shots := WarShots.new()
	shots.throw_stone(from, up, to, WarCatapult.STONE_FLIGHT)
	t.check(shots.stones().is_empty(), "the stone is still in the cup while the arm swings up")
	shots.step(WarRig.SLAM + 0.001)
	var a: Array = shots.stones()
	t.check(a.size() == 1 and (a[0].at as Vector2).distance_to(Iso.ground_to_screen(from) + up) < 2.0, "it leaves from the cup at the arm's height (%s)" % str(a))
	shots.step(0.42)
	var m: Array = shots.stones()
	var straight := (Iso.ground_to_screen(from) + up).lerp(Iso.ground_to_screen(to), 0.5)
	t.check(m.size() == 1 and (m[0].at as Vector2).y < straight.y - 40.0, "it flies an arc over the straight line (%s)" % str(m))
	t.check(m.size() == 1 and (m[0].ground as Vector2).distance_to(Iso.ground_to_screen(from).lerp(Iso.ground_to_screen(to), 0.5)) < 12.0 and (m[0].dust as PackedVector2Array).size() == WarShots.STONE_STREAK.size() + 1, "its shadow runs along the ground under it, dust behind it")
	shots.step(WarCatapult.STONE_FLIGHT - WarRig.SLAM - 0.42 - 0.005)
	var z: Array = shots.stones()
	t.check(z.size() == 1 and (z[0].at as Vector2).distance_to(Iso.ground_to_screen(to)) < 6.0, "and comes down where it was aimed (%s, aim %s)" % [str(z), Iso.ground_to_screen(to)])
	shots.step(0.02)
	t.check(shots.stones().is_empty(), "and is gone when it has landed")
	shots.free()
	_done(s)


static func _emplacements(t) -> void:
	var bad := ""
	var n := 0
	for picks in WarField.combinations():
		var f := WarField.fixed(picks)
		var blockers := WarFieldCity.new(f).blockers()
		var road := f.road()
		var centres: Array[Vector2] = [Vector2(31.0, 0.0), Vector2(-6.5, 8.0), Vector2(-6.5, -8.0), Vector2(-6.5, f.ford_y()), Vector2(9.0, -10.5)]
		for c in centres:
			n += 1
			var at := WarCatapult.emplacement(f, c)
			var near := INF
			for i in range(1, road.size()):
				near = minf(near, Geometry2D.get_closest_point_to_segment(at, road[i - 1], road[i]).distance_to(at))
			if near > 0.05:
				bad = "%s %s: the emplacement %s is %.2f off the road" % [str(picks), str(c), str(at), near]
			elif f.ford().grow(1.0).has_point(at):
				bad = "%s %s: the emplacement %s is in the ford" % [str(picks), str(c), str(at)]
			elif not WarField.MAP.has_point(at):
				bad = "%s %s: the emplacement %s is off the map" % [str(picks), str(c), str(at)]
			else:
				for r in blockers:
					if r.grow(0.3).has_point(at):
						bad = "%s %s: the emplacement %s is in the blocker %s (water included)" % [str(picks), str(c), str(at), str(r)]
						break
			if bad != "":
				break
		if bad != "":
			break
	t.check(n == 360 and bad == "", "the emplacement for every position's line centre is on the road, off the water, the ford and every blocker in all 72 layouts (%d, %s)" % [n, bad])
	var f0 := WarField.fixed([0, 0, 0, 0, 0])
	var gate_at := WarCatapult.emplacement(f0, Vector2(31.0, 0.0))
	t.check(gate_at.distance_to(Vector2(31.0, 0.0)) >= WarCatapult.CATAPULT_RANGE - 0.3 and gate_at.x > 5.0 and gate_at.x < 14.0,
		"at the gate it stands CATAPULT_RANGE back along the road from the line (%s)" % str(gate_at))


## Rolls, emplaces, throws every 14 s: shadow 2.5 s ahead of the landing at the same point, the stone leaves 0.9 s before, and the landing hurts 1.6 for 1.5.
static func _throws(t) -> void:
	var s := _world()
	var cat: WarCatapult = s.cat
	_go(s, 8.0)
	t.check(not cat.is_emplaced() and cat.tag_words() == "CATAPULT - ROLLING" and cat.ground_pos.x > ROAD_FROM.x + 3.0, "it rolls out of camp (%s)" % cat.tag_words())
	_go(s, 62.0)
	var em: float = s.log.emplaced
	t.check(cat.is_emplaced() and em > 20.0 and em < 26.0 and cat.ground_pos.distance_to(SITE) < 0.1, "it stands at its emplacement at %.1f s (16 units at its pace)" % em)
	var landed: Array = s.log.landed
	t.check(landed.size() == 3, "a throw every 14 s once emplaced: 3 stones by 70 s (%d)" % landed.size())
	var gaps_ok := landed.size() >= 2 and absf(float(landed[0][0]) - em - WarCatapult.CATAPULT_EVERY) < 0.4
	for i in range(1, landed.size()):
		gaps_ok = gaps_ok and absf(float(landed[i][0]) - float(landed[i - 1][0]) - WarCatapult.CATAPULT_EVERY) < 0.25
	t.check(gaps_ok, "the first stone lands 14 s after it is in place, the rest 14 s apart")
	var warned: Array = s.log.warned
	var thrown: Array = s.log.thrown
	var hurt: Array = s.log.hurt
	var ok := warned.size() == landed.size() and thrown.size() == landed.size() and hurt.size() == landed.size()
	for i in mini(landed.size(), mini(warned.size(), mini(thrown.size(), hurt.size()))):
		ok = ok and absf(float(landed[i][0]) - float(warned[i][0]) - WarCatapult.STONE_WARN) < 0.15 and warned[i][1] == landed[i][1] and float(warned[i][2]) == WarCatapult.STONE_WARN
		ok = ok and absf(float(landed[i][0]) - float(thrown[i][0]) - WarCatapult.STONE_FLIGHT) < 0.15 and thrown[i][2] == landed[i][1] and float(thrown[i][3]) == WarCatapult.STONE_FLIGHT
		ok = ok and hurt[i][1] == landed[i][1] and float(hurt[i][2]) == 1.6 and float(hurt[i][3]) == 1.5
	t.check(ok, "each stone: the shadow 2.5 s before at the same point, the throw 0.9 s before, hurt_at with r 1.6 and 1.5")
	t.check(not (s.asked as Array).has(true) and (s.asked as Array).size() >= 3, "an untouched crew asks for our block")
	var shown := cat.tag_words()
	t.check(shown.begins_with("CATAPULT - NEXT ") and cat.next_in() > 0.0, "the tag counts to the next stone ('%s')" % shown)
	# A stone shows as a WarShots arc: STONE kind, no node, one draw call's worth of segments.
	var shots := WarShots.new()
	shots.add(cat.ground_pos, Vector2(5.0, -20.0), WarShots.Kind.STONE, WarCatapult.STONE_FLIGHT)
	shots.step(0.45)
	t.check(shots.live() == 1 and shots.segments().size() == 2 * WarShots.STONE_SEGMENTS and shots._colours().size() == WarShots.STONE_SEGMENTS, "a stone in flight is one live shot of %d segments" % WarShots.STONE_SEGMENTS)
	shots.step(0.5)
	t.check(shots.live() == 0 and shots.segments().is_empty(), "and it is gone when it lands")
	shots.free()
	_done(s)


static func _no_target(t) -> void:
	var s := _world()
	var cat: WarCatapult = s.cat
	s.target = Vector2.INF
	_go(s, 60.0)
	t.check(cat.is_emplaced() and s.log.warned.is_empty() and s.log.landed.is_empty() and s.log.hurt.is_empty(), "no target in reach: no shadow, no stone")
	t.check(cat.tag_words() == "CATAPULT - HOLDS" and cat.next_in() <= WarCatapult.STONE_WARN + 0.05, "it holds, and the tag says so ('%s')" % cat.tag_words())
	s.target = Vector2(0.0, -18.0)
	_go(s, 1.0)
	t.check(s.log.warned.size() == 1 and s.log.landed.is_empty(), "a target appears: the shadow comes at once")
	_go(s, 2.8)
	t.check(s.log.landed.size() == 1 and absf(float(s.log.landed[0][0]) - float(s.log.warned[0][0]) - 2.5) < 0.15, "and the stone lands 2.5 s after it")
	_done(s)


## Two power blows wreck it, one per cast; melee is nothing; it burns out where it stands.
static func _blows(t) -> void:
	var s := _world()
	var cat: WarCatapult = s.cat
	var field: EnemyField = s.field
	_go(s, 5.0)
	t.check(not field.kill(cat, &"frenzy") and cat.blows_left() == 2, "a melee blow is nothing")
	t.check(not _cast(s) and cat.blows_left() == 1 and not cat.wrecked(), "the first power blow leaves it standing")
	t.check(not field.kill(cat, &"lightning") and cat.blows_left() == 1, "the same cast's second hit counts once")
	_go(s, 1.0)
	var counted := _cast(s, &"fire")
	t.check(counted and cat.wrecked() and not cat.is_alive() and s.log.wrecked == 1, "the second cast wrecks it (a fire blow is one here, not two)")
	var at := cat.ground_pos
	_go(s, 5.0)
	t.check(cat.ground_pos == at and cat.tag_words() == "" and cat.takes(at, 5.0) == Vector2.INF, "a wrecked catapult does nothing more")
	cat.knock(Vector2.ONE)
	t.check(cat.state == DummyEnemy.State.DEAD and not cat.fold(Vector2.ZERO) and not cat.wrap_to(Vector2.ZERO), "nothing shoves or folds it")
	_done(s)


## Wrecked under a shadow: the stone never falls, and the shadow is cancelled.
static func _wreck_cancels(t) -> void:
	var s := _world()
	var cat: WarCatapult = s.cat
	_go(s, 40.0)
	var base: int = s.log.landed.size()
	# Run to the next shadow, then wreck it before the stone comes down.
	var guard := 0
	while s.log.warned.size() <= base and guard < 400:
		_go(s, DT)
		guard += 1
	var shadow := cat.aim()
	t.check(shadow != Vector2.INF and cat.next_in() > 2.0, "a stone is under its shadow (%.2f s to go)" % cat.next_in())
	_cast(s)
	_go(s, 0.5)
	_cast(s)
	t.check(cat.wrecked() and s.log.cancelled == [shadow] and cat.aim() == Vector2.INF, "wrecked under the shadow: the throw is cancelled")
	var landed_before: int = s.log.landed.size()
	_go(s, 6.0)
	t.check(s.log.landed.size() == landed_before and s.log.hurt.size() == landed_before, "the stone never falls")
	# The marks take the shadow off.
	var marks := WarMarks.new()
	marks.add_shadow(shadow, 1.6, marks.now() + 2.5)
	marks.drop_shadow(shadow)
	t.check(marks.shadow_count() == 0, "and the shadow can be taken off the ground")
	t.check(WarMarks.on_wall(Vector2(WarField.WALL.position.x + 0.5, 0.0)) and not WarMarks.on_wall(Vector2(WarField.WALL.position.x - 0.5, 0.0)),
		"a mark on the wall's footprint is drawn over the wall sprite (WallOver), one in front of it on the ground")
	marks.free()
	# stand_down: a battle won with a stone under its shadow.
	var s2 := _world()
	var c2: WarCatapult = s2.cat
	_go(s2, 40.0)
	var guard2 := 0
	while c2.aim() == Vector2.INF and guard2 < 600:
		_go(s2, DT)
		guard2 += 1
	var landed2: int = s2.log.landed.size()
	c2.stand_down()
	_go(s2, 6.0)
	t.check(s2.log.landed.size() == landed2 and s2.log.cancelled.size() == 1 and c2.tag_words() == "", "the battle over: the stone under its shadow does not fall")
	_done(s2)
	_done(s)


## With fewer than two crew beside it, it stops; one fresh crew after 20 s, then it stands for good.
static func _crew_rule(t) -> void:
	var s := _world()
	var cat: WarCatapult = s.cat
	var field: EnemyField = s.field
	var made := {"n": 0}
	cat.new_crew_provider = func() -> Array:
		made.n += 1
		return _crew(s, cat, cat.ground_pos, 1 + made.n).members()
	_go(s, 5.0)
	var live := cat.crew.filter(func(p: Person) -> bool: return is_instance_valid(p) and p.is_alive())
	field.kill(live[0], &"lightning")
	field.kill(live[1], &"lightning")
	_go(s, 1.0)
	var stopped := cat.road_progress()
	_go(s, 6.0)
	t.check(cat.crew_beside() < 2 and cat.road_progress() == stopped, "with one crewman left it stops rolling")
	t.check(cat.new_crew_in() > 8.0 and cat.new_crew_in() < 20.0 and cat.tag_words().begins_with("NEW CREW"), "a fresh crew is coming ('%s')" % cat.tag_words())
	_go(s, 16.0)
	t.check(made.n == 1 and cat.crew_beside() >= 2, "the fresh crew came after 20 s")
	_go(s, 30.0)
	t.check(cat.is_emplaced(), "and it rolls on into place")
	for p in cat.crew:
		if is_instance_valid(p) and p.is_alive():
			field.kill(p, &"lightning")
	var landed: int = s.log.landed.size()
	_go(s, 45.0)
	t.check(made.n == 1 and cat.tag_words() == "CATAPULT STANDS" and s.log.landed.size() <= landed + 1, "with none left and no second crew it stands for good ('%s')" % cat.tag_words())
	var after: int = s.log.landed.size()
	_go(s, 30.0)
	t.check(s.log.landed.size() == after, "and throws nothing more")
	_done(s)


## A held crewman cannot load (it stops, and its countdown waits); a turned crew asks for Halcyon's own block.
static func _held_and_turned(t) -> void:
	var s := _world()
	var cat: WarCatapult = s.cat
	var hold := {"on": false}
	cat.crew_free = func(_p: Person) -> bool: return not hold.on
	_go(s, 30.0)
	var landed: int = s.log.landed.size()
	hold.on = true
	_go(s, 1.0)
	var left := cat.next_in()
	_go(s, 40.0)
	t.check(s.log.landed.size() <= landed + 1 and cat.next_in() >= left - 3.0, "held crew cannot load: the countdown stops (%.1f -> %.1f)" % [left, cat.next_in()])
	var frozen_at: int = s.log.landed.size()
	_go(s, 20.0)
	t.check(s.log.landed.size() == frozen_at, "and no stone is thrown while they are held")
	hold.on = false
	_go(s, 20.0)
	t.check(s.log.landed.size() > frozen_at, "set free, it throws again")
	cat.turned = true
	s.asked.clear()
	_go(s, 20.0)
	t.check(not (s.asked as Array).is_empty() and (s.asked as Array).all(func(b: bool) -> bool: return b), "a turned crew asks the provider for Halcyon's point")
	_done(s)


static func _refusals(t) -> void:
	var s := _world()
	var cat: WarCatapult = s.cat
	_go(s, 5.0)
	t.check(cat.refusal_for("skylift", cat.ground_pos + Vector2(1.0, 0.0)) == "heavy" and cat.refusal_for("skylift", cat.ground_pos + Vector2(8.0, 0.0)) == "", "Skylift on the catapult is refused, away from it it is not")
	t.check(cat.refusal_for("smite", cat.ground_pos) == "" and WarCatapult.LIFT_WORDS == "TOO HEAVY TO LIFT", "no other power is refused")
	t.check(cat.takes(cat.ground_pos + Vector2(0.5, 0.0), 1.0) == cat.ground_pos and cat.takes(cat.ground_pos + Vector2(5.0, 0.0), 1.0) == Vector2.INF, "Blight and Ember may take it as a target within reach")
	_done(s)


## The shadows live in the one marks layer, the stone in the one shots layer: no node, no new draw call; the old kinds draw as before.
static func _marks_and_shots(t) -> void:
	var marks := WarMarks.new()
	marks.add_shadow(Vector2(5.0, 0.0), 1.6, marks.now() + 2.5)
	marks.add_shadow(Vector2(8.0, 2.0), 1.6, marks.now() + 5.0)
	t.check(marks.shadow_count() == 2 and marks.get_child_count() == 0, "two shadows, in the layer's own buffers (no node)")
	marks.step(2.6)
	t.check(marks.shadow_count() == 1 and marks.shadow_at(0) == Vector2(8.0, 2.0), "a shadow goes out when its time comes")
	for i in WarMarks.SHADOW_CAP + 4:
		marks.add_shadow(Vector2(float(i), 0.0), 1.6, marks.now() + 9.0)
	t.check(marks.shadow_count() == WarMarks.SHADOW_CAP, "the shadows are capped at %d" % WarMarks.SHADOW_CAP)
	# the wall count follows every add, drop and clear (no loop on a frame that changed nothing)
	var wm := WarMarks.new()
	var on := Vector2(WarField.WALL.position.x + 0.5, 0.0)
	t.check(not wm._on_wall_any(), "an empty layer has nothing on the wall")
	wm.add_shadow(Vector2(0.0, 5.0), 1.0, wm.now() + 1.0)
	t.check(not wm._on_wall_any(), "a shadow off the wall does not count")
	wm.add_shadow(on, 1.0, wm.now() + 2.0)
	t.check(wm._on_wall_any(), "a shadow on the wall counts at once")
	wm.step(2.5)
	t.check(not wm._on_wall_any(), "and not once it has gone out")
	wm.add_shadow(on, 1.0, wm.now() + 2.0)
	wm.clear()
	t.check(not wm._on_wall_any(), "nor once the layer is cleared")
	wm.free()
	marks.free()
	var shots := WarShots.new()
	var landed := {"n": 0}
	shots.landed = func(_a: Vector2, _b: Vector2, _k: int) -> void: landed.n += 1
	shots.add(Vector2.ZERO, Vector2(5.0, 0.0), WarShots.Kind.ARROW)
	shots.add(Vector2.ZERO, Vector2(5.0, 0.0), WarShots.Kind.STONE, 1.0)
	t.check(landed.n == 1 and shots.get_child_count() == 0, "a stone is not told to the sparks at launch, and adds no node")
	t.check(shots.segments().size() == 2 + 2 * WarShots.STONE_SEGMENTS and shots._colours().size() == 1 + WarShots.STONE_SEGMENTS, "an arrow is one segment, a stone three, in one array")
	shots.step(WarShots.LIFE + 0.05)
	t.check(shots.live() == 1, "the arrow is gone after its life; the stone flies on to its own")
	shots.free()


## Crusade War 4 C2: the parts. The wheel steps with the roll (anti-slide, its own 8 steps), the chocks go in at set-up, the arm is winched in clicks over the reload, a load pose
## shows as the stone goes in, and on release the arm slams the crossbar and the frame hops.
static func _parts(t) -> void:
	var s := _world()
	var cat: WarCatapult = s.cat
	var e := WarParts.engine("catapult", "se")
	t.check(not e.is_empty() and cat.wheel_frame_now() >= 0, "parts.json has the catapult, drawn from its parts")
	var spec := WarParts.wheel_spec(e)
	var per := TAU * float(spec[0]) / float(spec[1])
	t.check(int(spec[1]) == 8, "its one wheel is stepped through 8 turns in code")
	var st := {"frame": cat.wheel_frame_now(), "last": cat.rolled_px(), "since": 0.0, "worst": 0.0, "changes": 0, "chocks_early": 0.0, "clicks": 0, "slams": 0, "slam_at": -1.0, "adv": 0, "start": cat.rolled_px(), "exact": true}
	cat.ratchet_clicked.connect(func() -> void: st.clicks += 1)
	cat.arm_slammed.connect(func() -> void:
		st.slams += 1
		st.slam_at = s.clock)
	_go(s, 24.0, func() -> void:
		st.since += cat.rolled_px() - float(st.last)
		st.last = cat.rolled_px()
		var f := cat.wheel_frame_now()
		st.exact = st.exact and f == WarRig.wheel_frame(cat.rolled_px(), float(spec[0]), int(spec[1]))
		if f != st.frame:
			st.adv += posmod(f - int(st.frame), int(spec[1]))
			st.changes += 1
			st.frame = f
			st.since = 0.0
		st.worst = maxf(float(st.worst), float(st.since))
		if not cat.is_emplaced():
			st.chocks_early = maxf(float(st.chocks_early), cat.chocks_now()))
	# One loop of the strip is a quarter turn (2 pi r / 4 rolled), so each frame is 1/8 of that: the frame always equals the distance rolled, and the frames advanced add up to it (a tick may rolls several).
	var want := int(floorf(cat.rolled_px() / per)) - int(floorf(float(st.start) / per))
	t.check(bool(st.exact) and absi(int(st.adv) - want) <= 1 and st.changes > 20, "the wheel strip advances with the distance rolled (%.2f px a frame): %d frames over %.0f px, want %d, exact %s" % [per, st.adv, cat.rolled_px() - float(st.start), want, st.exact])
	t.check(absf(per * float(spec[1]) - TAU * float(e.wheels[0].radius) / 4.0) < 0.0001, "one loop of the strip is 2 pi r / 4 rolled")
	t.check(float(st.chocks_early) == 0.0, "no chocks while it rolls")
	var em: float = s.log.emplaced
	t.check(em > 20.0 and absf(cat.arm_angle()) < 0.01, "set up at %.1f s, the arm up at the crossbar" % em)
	# Chocks over CHOCK_T from set-up.
	var ck := []
	var arm := []
	var load := []
	var hop := []
	var armed := {"last_t": 0.0}
	_go(s, 30.0, func() -> void:
		ck.append([cat.since_set(), cat.chocks_now()])
		arm.append([cat.winch_t(), cat.arm_angle()])
		load.append([cat.winch_t(), cat.load_phase(), cat.arm_loaded(), cat._arm_loosed, cat._has_thrown])
		hop.append([cat.since_release(), cat.arm_angle(), cat.hop_px()]))
	var ck_ok := true
	for r in ck:
		ck_ok = ck_ok and absf(float(r[1]) - clampf(float(r[0]) / WarRig.CHOCK_T, 0.0, 1.0)) < 0.0001
	t.check(ck_ok and cat.chocks_now() == 1.0, "the chocks go in over %.1f s from set-up and stay" % WarRig.CHOCK_T)
	# The winch: clicks between plateaus, never backwards, fully winched by the release.
	var levels := {}
	var mono := true
	var prev := -1.0
	var peak := 0.0
	var prev_t := 0.0
	var reload_samples := 0
	for r in arm:
		var t_w: float = r[0]
		if t_w < 0.0:
			continue
		reload_samples += 1
		if t_w < prev_t - 0.5:
			prev = -1.0  # a new reload (a stone landed)
		prev_t = t_w
		mono = mono and float(r[1]) >= prev - 0.0001
		prev = float(r[1])
		peak = maxf(peak, prev)
		levels[snappedf(float(r[1]), 0.5)] = true
	t.check(reload_samples > 100 and mono, "the arm is winched down and never lets back during the reload (%d samples)" % reload_samples)
	t.check(levels.size() >= WarRig.RATCHET_STEPS and absf(peak - WarRig.ARM_COCKED) < 0.5, "in ratchet plateaus (%d levels seen) up to the cocked arm (%.1f)" % [levels.size(), peak])
	t.check(st.clicks >= WarRig.RATCHET_STEPS - 1 and st.clicks <= 3 * (WarRig.RATCHET_STEPS - 1), "a click for each ratchet step: %d clicks over two reloads and the start of a third" % st.clicks)
	# The load pose (CW4 C3): the first stone comes loaded (loaded arm, no loader clip). After a release the arm is empty through the flight, the return, the winch and the first half
	# of the load; the loader's clip runs over the LOAD_T before LOAD_END (rising 0 to 1) and the arm is loaded from the moment it ends until the next release.
	var first_ok := true
	var first_n := 0
	var empty_after := true
	var seen := 0
	var in_window := true
	var rising := true
	var lp := -1.0
	var loaded_exact := true
	var loaded_after := 0
	var loaded_early := false
	for r in load:
		var t_w: float = r[0]
		var ph: float = r[1]
		var loaded: bool = r[2]
		if not bool(r[4]):
			first_n += 1
			first_ok = first_ok and loaded and ph < 0.0
			continue
		if bool(r[3]):
			empty_after = empty_after and not loaded
			continue
		if t_w < 0.0:
			continue
		loaded_exact = loaded_exact and loaded == (t_w >= WarCatapult.LOAD_END)
		if ph >= 0.0:
			seen += 1
			in_window = in_window and t_w >= WarCatapult.LOAD_END - WarRig.LOAD_T and t_w < WarCatapult.LOAD_END and not loaded
			if ph < lp - 0.5:
				lp = -1.0  # the next stone's load
			rising = rising and ph >= lp - 0.0001
			lp = ph
		else:
			loaded_early = loaded_early or (loaded and t_w < WarCatapult.LOAD_END)
			if loaded:
				loaded_after += 1
	t.check(first_n > 20 and first_ok, "the first stone comes loaded: loaded arm and no loader clip before the first release (%d samples)" % first_n)
	t.check(empty_after, "the arm is empty from the release until the stone lands")
	t.check(seen > 20 and in_window and rising, "a load pose shows in the %.0f s before LOAD_END, rising, the arm still empty (%d samples)" % [WarRig.LOAD_T, seen])
	t.check(loaded_exact and not loaded_early and loaded_after > 20, "the arm is empty until the clip ends and loaded after it (%d loaded samples)" % loaded_after)
	# The release (CW4 C3 art round 1): cocked to the upright stop in SLAM (3 drawn frames), the frame hops on the frame the arm hits the stop and the arm stays upright until the winch starts.
	var hop_ok := false
	var hop_upright := true
	var home_ok := false
	for r in hop:
		var since: float = r[0]
		if since < INF and float(r[2]) > 0.001:
			hop_ok = true
			hop_upright = hop_upright and absf(float(r[1])) < 0.0001
		if since < INF and since > WarRig.SLAM + 0.02 and since < 0.6 and absf(float(r[1])) < 0.01:
			home_ok = true
	t.check(hop_ok and hop_upright and home_ok, "the frame hops with the arm upright and the arm stays upright after the slam (%s %s %s)" % [hop_ok, hop_upright, home_ok])
	t.check(WarRig.SLAM <= 3.0 / 60.0 + 0.0001, "the arm goes from cocked to upright in at most 3 drawn frames (SLAM %.3f s)" % WarRig.SLAM)
	var frames := []
	for i in 5:
		frames.append(snappedf(float(WarRig.throw(float(i) / 60.0)["arm"]), 0.01))
	t.check(frames[0] == WarRig.ARM_COCKED and frames[3] == 0.0 and frames[4] == 0.0 and frames[1] > frames[2] and frames[2] > frames[3], "five frames from the release: cocked, falling, falling, upright, upright (%s)" % str(frames))
	t.check(float(WarRig.throw(WarRig.SLAM)["hop"]) >= 0.5 and float(WarRig.throw(WarRig.SLAM)["arm"]) == 0.0 and float(WarRig.throw(WarRig.SLAM - 0.001)["hop"]) == 0.0 and float(WarRig.throw(WarRig.SLAM + 0.01)["hop"]) > 0.0 and float(WarRig.throw(WarRig.SLAM + 0.01)["arm"]) == 0.0, "the hop starts on the frame the arm hits the stop")
	t.check(st.slams >= 1 and st.slams == int(s.log.thrown.size()), "one slam signal for each release (%d slams, %d throws)" % [st.slams, s.log.thrown.size()])
	_done(s)


static func _fallback(t) -> void:
	SpriteArt.set_enabled(true)
	WarParts.set_enabled(false)
	var s := _world()
	var cat: WarCatapult = s.cat
	_go(s, 5.0)
	var sheet := PeopleArt.catapult_sheet()
	var ok := true
	var expect := Rect2()
	if sheet.is_empty():
		t.check(true, "no war atlas here: nothing to compare")
	else:
		var o: Array = sheet.origin
		expect = Rect2(Vector2(o[0], o[1]) + Vector2(0, int(sheet.rows.loaded.se)) * Vector2(sheet.cell[0], sheet.cell[1]), Vector2(sheet.cell[0], sheet.cell[1]))
		ok = cat.art_mode() == &"sheet" and cat.wheel_frame_now() == -1 and cat.sheet_src(sheet) == expect
	WarParts.set_enabled(true)  # restored before any check can fail
	t.check(ok, "without parts.json the catapult draws today's loaded rect %s" % expect)
	_done(s)
