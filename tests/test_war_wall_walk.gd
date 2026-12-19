extends RefCounted
## WarWallWalk and perched squads (Crusade War 3 Task 3a): the slots (16 + 16, the fill order, clear of the wall towers), the side and the drawn height, the give-way for a docked tower,
## and a perched squad that picks foes and shoots without ever moving or being sent anywhere.

const SQ := preload("res://tests/test_war_squad.gd")


static func run(t) -> void:
	_slots(t)
	_fill(t)
	_give_way(t)
	_perched(t)
	_unperched(t)


static func _slots(t) -> void:
	var all := WarWallWalk.slots()
	t.check(all.size() == 32, "the walk has 16 front and 16 back slots (%d)" % all.size())
	var front := 0
	var back := 0
	var clear := true
	var on := true
	var distinct := {}
	for s in all:
		front += 1 if is_equal_approx(s.x, WarWallWalk.FRONT_X) else 0
		back += 1 if is_equal_approx(s.x, WarWallWalk.BACK_X) else 0
		on = on and WarWallWalk.on_walk(s)
		distinct[s] = true
		for ty: float in WarFieldArt.TOWER_Y:
			clear = clear and absf(s.y - ty) >= 0.6 - 0.002
	t.check(front == 16 and back == 16 and distinct.size() == 32, "sixteen on each rank, all distinct")
	t.check(clear, "no slot within 0.6 of a wall tower's front corner")
	t.check(on, "every slot is on the walk")
	t.check(not WarWallWalk.on_walk(Vector2(30.0, -5.0)) and not WarWallWalk.on_walk(Vector2(36.2, 0.0)) and not WarWallWalk.on_walk(Vector2(36.2, 20.0)), "ground in front of the wall, the gate's opening and the far wall are not the walk")
	t.check(is_equal_approx(all[0].x, WarWallWalk.FRONT_X) and is_equal_approx(all[16].x, WarWallWalk.BACK_X) and absf(all[0].y) == 3.0 and WarWallWalk.side_of(all[0].y) == -1 and WarWallWalk.side_of(all[1].y) == 1,
		"the front rank is filled first, nearest the gate, north then south")
	t.check(WarWallWalk.WALK_H == WarTower.WALK_H and WarTower.SLOT_XS[0] == WarWallWalk.FRONT_X and WarTower.SLOT_XS[1] == WarWallWalk.BACK_X and WarTower.SLOT_XS[0] == 36.2 and WarTower.SLOT_XS[1] == 36.9 and WarTower.WALK_H == 72.0,
		"the tower reads the walk's numbers, unchanged")
	t.check(is_equal_approx(WarWallWalk.deck_h(-9.0), 72.0) and is_equal_approx(WarWallWalk.deck_h(0.0), 72.0) and is_equal_approx(WarWallWalk.deck_h(9.0), 72.0), "the drawn height is 72 everywhere until measured")
	t.check(WarWallWalk.DECK_PACE == 0.8 and WarWallWalk.GIVE_WAY == 2.4 and WarWallWalk.DECK_REACH == 1.1, "the walk's numbers are the spec's")


static func _fill(t) -> void:
	var all := WarWallWalk.slots()
	for n_and_sides in [[10, 5, 5], [13, 7, 6]]:
		var n: int = n_and_sides[0]
		var north := 0
		var south := 0
		for i in n:
			if WarWallWalk.side_of(all[i].y) < 0:
				north += 1
			else:
				south += 1
		t.check(north == n_and_sides[1] and south == n_and_sides[2], "%d archers stand %d north and %d south (%d, %d)" % [n, n_and_sides[1], n_and_sides[2], north, south])
	var prev := 0.0
	var steps_ok := true
	for i in range(2, 16, 2):  # each side's slots run outward from the gate
		steps_ok = steps_ok and absf(all[i].y) >= absf(all[i - 2].y) - 0.001
	t.check(steps_ok, "each side fills outward from the gate")
	prev += 0.0


static func _give_way(t) -> void:
	var all := WarWallWalk.slots()
	var dock := Vector2(34.5, -9.2)
	var taken: Array[Vector2] = []
	for i in 10:
		taken.append(all[i])
	var moves := WarWallWalk.give_way(taken, dock)
	var in_zone := 0
	var ok := true
	var load_ok := true
	var target_taken := {}
	for s in taken:
		target_taken[s] = true
	for s in taken:
		if absf(s.y - dock.y) <= WarWallWalk.GIVE_WAY:
			in_zone += 1
			ok = ok and moves.has(s)
		else:
			ok = ok and not moves.has(s)
	var targets := {}
	for s: Vector2 in moves:
		var to: Vector2 = moves[s]
		ok = ok and absf(to.y - dock.y) > WarWallWalk.GIVE_WAY and WarWallWalk.side_of(to.y) == WarWallWalk.side_of(s.y) and absf(to.y) < absf(s.y) and not targets.has(to) and not target_taken.has(to)
		targets[to] = true
		for i in WarTower.LOAD_SIZE:
			load_ok = load_ok and WarTower.wall_slot(i, dock).distance_to(to) > 0.05
	t.check(in_zone > 0 and ok, "every archer within 2.4 of the dock moves to a free slot toward the gate, nobody else (%d moved)" % in_zone)
	t.check(load_ok, "none moves onto the load's places")
	# the whole walk's north end full: a full side moves what it has room for on its own side (CW3 fix wave: never across the gate), and the rest stay where they stand
	var crowd_n: Array[Vector2] = []
	for i in 16:
		crowd_n.append(all[i])
	var m3 := WarWallWalk.give_way(crowd_n, dock)
	var zone_n := 0
	for s in crowd_n:
		zone_n += 1 if absf(s.y - dock.y) <= WarWallWalk.GIVE_WAY else 0
	var crossed := 0
	for s: Vector2 in m3:
		crossed += 1 if WarWallWalk.side_of(s.y) != WarWallWalk.side_of((m3[s] as Vector2).y) else 0
	t.check(m3.size() > 0 and m3.size() <= zone_n and crossed == 0, "sixteen archers with the north end full move on their own side only (%d of %d move, %d crossed)" % [m3.size(), zone_n, crossed])
	var sparse: Array[Vector2] = [all[6], all[8], all[10]]  # front -7, -8, -9: the slots nearer the gate are free
	var m4 := WarWallWalk.give_way(sparse, dock)
	var front_only := m4.size() == 3
	for s: Vector2 in m4:
		front_only = front_only and is_equal_approx((m4[s] as Vector2).x, WarWallWalk.FRONT_X)
	t.check(front_only, "while the front rank has room they take front slots")
	# the front rank of the gate side full: the back rank takes them
	var packed: Array[Vector2] = []
	for s in all:
		if WarWallWalk.side_of(s.y) < 0 and is_equal_approx(s.x, WarWallWalk.FRONT_X):
			packed.append(s)
	var m2 := WarWallWalk.give_way(packed, dock)
	var back_used := false
	for s: Vector2 in m2:
		back_used = back_used or is_equal_approx((m2[s] as Vector2).x, WarWallWalk.BACK_X)
	t.check(m2.size() > 0 and back_used, "with the front rank full they go to the back rank")
	t.check(WarWallWalk.give_way([] as Array[Vector2], dock).is_empty(), "nobody on the walk, nothing moves")


static func _perched(t) -> void:
	var s := SQ._world()
	var at := Vector2(-10.0, -20.0)
	var sq := SQ._squad(s, WarSquad.SIDE_OURS, [SQ._archer(4)], at)
	var foe_sq := SQ._squad(s, WarSquad.SIDE_HALCYON, [SQ._melee("H1", "crusader_footman", 3)], Vector2(-5.0, -20.0), 1)
	foe_sq.order(WarSquad.Order.HOLD, Vector2(-5.0, -20.0))
	var tw := WarTower.new()
	var spots: Array[Vector2] = []
	for i in sq.members().size():
		var spot := at + Vector2(0.0, float(i) * 0.7 - 1.0)
		spots.append(spot)
		tw.station(sq.members()[i], spot)
	sq.perched = true
	sq.order(WarSquad.Order.HOLD, at)
	var st := {"posted": false, "fought": false, "drift": 0.0}
	var any_hurt := {"n": 0}
	var probe := func() -> void:
		for i in sq.members().size():
			var p: Person = sq.members()[i]
			st.posted = st.posted or p.anchor.distance_to(spots[i]) > 0.01 and p.mind == Person.Mind.POST
			st.fought = st.fought or p.mind == Person.Mind.FIGHT
			st.drift = maxf(st.drift, p.ground_pos.distance_to(spots[i]))
		any_hurt.n = maxi(any_hurt.n, foe_sq.started() - foe_sq.alive())
		for q in foe_sq.members():
			if is_instance_valid(q) and q.is_alive() and q.health < 2.0:
				any_hurt.n = maxi(any_hurt.n, 1)
	SQ._run(s, 20.0, probe)
	var hurt: int = any_hurt.n
	t.check(st.fought and hurt > 0, "a perched squad picks a foe in reach and shoots it (%d foes hurt)" % hurt)
	t.check(st.drift == 0.0, "and never moves from its slot (drift %.3f over 20 s)" % st.drift)
	t.check(not st.posted, "a perched squad never sends a figure to a post of its own (his post is where he stands)")
	for p in sq.members():
		p.free_pace(sq.get_instance_id())
	tw.free()
	SQ._done(s)
	# a foe out of reach is not chased
	var s2 := SQ._world()
	var sq2 := SQ._squad(s2, WarSquad.SIDE_OURS, [SQ._archer(3)], at)
	var far := SQ._squad(s2, WarSquad.SIDE_HALCYON, [SQ._melee("H1", "crusader_footman", 2)], Vector2(10.0, -20.0), 1)
	far.order(WarSquad.Order.HOLD, Vector2(10.0, -20.0))
	var tw2 := WarTower.new()
	var drift := 0.0
	for p in sq2.members():
		tw2.station(p, at)
	sq2.perched = true
	SQ._run(s2, 10.0)
	for p in sq2.members():
		drift = maxf(drift, p.ground_pos.distance_to(at))
	t.check(drift == 0.0 and sq2.alive() == 3, "a foe 20 away is not chased (drift %.3f)" % drift)
	tw2.free()
	SQ._done(s2)


## `perched` false is the default and the squad's old path: the same duel falls the same way twice with it left alone, and it falls differently once the squads are perched (so the flag is live
## and the default is the path that was not perched).
static func _unperched(t) -> void:
	var seen: Array[String] = []
	for k in 3:
		var s := SQ._duel_world()
		if k == 2:
			for sq: WarSquad in s.squads:
				sq.perched = true
		SQ._run(s, 30.0)
		var hp := PackedStringArray()
		for p: Person in s.all:
			hp.append("%.2f@%.2f,%.2f" % [(p.health if p.is_alive() else -1.0), p.ground_pos.x, p.ground_pos.y])
		seen.append(",".join(hp))
		SQ._done(s)
	t.check(seen[0] == seen[1] and not (WarSquad.new() as WarSquad).perched, "a squad left unperched falls the same 30 s checksum twice, and perched is false by default")
	t.check(seen[2] != seen[0], "the same duel with the squads perched is another fight (the flag is live)")
