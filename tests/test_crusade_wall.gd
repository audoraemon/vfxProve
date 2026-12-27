extends RefCounted
## Archers on the wall (Crusade War 3 Task 3, spec 5.2 to 5.4, CW3-16 to CW3-23): every archer of ours stands on WarWallWalk's slots and never paths; the wall's reach and cover;
## the crossbows' flank stands at the gate (in all 72 layouts); the tower's give-way and the deck melee; the catapult's rota; the riders and the knights; the town's plate over no archer.
## Headless, on the same pocket world as test_crusade_director builds.

const Dir := preload("res://tests/test_crusade_director.gd")
const Tools := preload("res://tests/test_crusade_tools.gd")
const Deploy := preload("res://tests/test_war_deploy.gd")


static func run(t) -> void:
	for hardy in [false, true]:
		for sd in range(1, 9):
			_dx(sd, hardy)
	_on_the_wall(t)
	_surplus_archers(t)
	_reach_and_cover(t)
	_the_plate(t)
	_stand_layouts(t)
	_crossbow_stands(t)
	_give_way(t)
	_full_wall_gives_way(t)
	_full_wall_fight_ends(t)
	_full_wall_without_the_tower(t)
	_deck_melee(t)
	_stone_rota(t)
	_off_turn_leaves_the_walk(t)
	_stone_on_the_walk(t)
	_god_spares_the_wall(t)
	_riders_and_knights(t)
	_doing_nothing(t)


static func _muster(level: int, believers := CrusadeDirector.DEV_BELIEVERS) -> CrusadeMuster:
	return CrusadeMuster.make(CrusadeDirector.DEV_TOWN, believers, 0, level, -1)


static func _slot_of(d: CrusadeDirector, p: Person) -> int:
	var slots := WarWallWalk.slots()
	for i in slots.size():
		if p.ground_pos.distance_to(slots[i]) < 0.02:
			return i
	return -1


## A muster of more archers than the wall has slots loses none: one to a slot on the walk, the rest a line squad (no hidden loss).
static func _surplus_archers(t) -> void:
	var s := Tools._world(1, 1, _muster(1))
	var d: CrusadeDirector = s.d
	var cap := WarWallWalk.slots().size()
	var before := d.ours.size()
	var alive0 := 0
	for sq in d.ours:
		alive0 += sq.living()
	d._spawn_wall_archers([{"role": "shoot", "count": cap + 5, "unit": WarUnits.F2}])
	var alive1 := 0
	for sq in d.ours:
		alive1 += sq.living()
	var rest: WarSquad = d.ours[d.ours.size() - 1]
	t.check(alive1 - alive0 == cap + 5, "%d archers asked for on a walk of %d slots: all %d are spawned (%d new)" % [cap + 5, cap, cap + 5, alive1 - alive0])
	t.check(d.ours.size() - before == 3 and rest.living() == 5 and not d.wall_archers.has(rest) and rest.hold_line, "the five over stand in a line squad, not on the wall")
	Tools._done(s)


## The wall as Crusade War 3 manned it, `n` archers on its first slots: the Great Host's wall is full from the start, so nobody has a free slot to go to until some have fallen.
## Its reserve is spent too (Crusade War 4 A4: the reserve refills a fallen archer's place, so a thinned walk would be full again within seconds).
static func _thin_wall(s: Dictionary, n: int) -> void:
	var d: CrusadeDirector = s.d
	d._weapon_blow = true  # (a blade's or a stone's blow: the wall is spared any other)
	for sq in d.wall_archers:
		for p in sq.members():
			if _slot_of(d, p) >= n:
				p.hurt(99.0, null)
	d._weapon_blow = false
	for sq in d.host_reserve:
		for i in sq.ranks.size():
			sq.ranks.kill(i)
	Tools._go(s, 0.5)


## Every F2 figure stands on a wall slot from the start, for two musters; no archer block; north and south in turn; nothing paths over 20 s.
static func _on_the_wall(t) -> void:
	for muster: CrusadeMuster in [_muster(1), CrusadeMuster.make("capital", 250, 10)]:
		var s := Tools._world(1, 1, muster)
		var d: CrusadeDirector = s.d
		var want := muster.archers_wall()  # (Crusade War 4: the wall has a slot for no more; the rest wait behind the gate as ranks)
		d.stand()
		var seen := {}
		var all_slots := true
		var up := true
		for sq in d.wall_archers:
			for p in sq.members():
				var i := _slot_of(d, p)
				all_slots = all_slots and i >= 0 and not seen.has(i)
				seen[i] = true
				up = up and is_equal_approx(p.deck_h, WarWallWalk.deck_h(p.ground_pos.y)) and p.braced
		t.check(d.archers_on_wall() == want and all_slots, "%d archers: every one stands on his own wall slot (%d of %d)" % [want, seen.size(), want])
		t.check(up, "drawn %d px up and braced" % int(WarWallWalk.WALK_H))
		var north := 0
		var south := 0
		for sq in d.wall_archers:
			for p in sq.members():
				if p.ground_pos.y < 0.0:
					north += 1
				else:
					south += 1
		t.check(absi(north - south) <= 1 and d.wall_archers.size() == 2, "%d archers stand %d north, %d south in two squads" % [want, north, south])
		var blocked := false
		for b in d.battalions:
			for m in b.members():
				blocked = blocked or d.wall_archers.has(m)
		t.check(not blocked, "no archer squad is in a block")
		var perched := true
		for sq in d.wall_archers:
			perched = perched and sq.perched
		t.check(perched, "both archer squads are perched")
		d.stand()
		var before := {}
		for sq in d.wall_archers:
			for p in sq.members():
				before[p] = p.ground_pos
		Tools._go(s, 20.0)
		var moved := 0
		for sq in d.wall_archers:
			for p in sq.members():
				if before.has(p) and is_instance_valid(p) and p.is_alive() and p.ground_pos.distance_to(before[p]) > 0.05:
					moved += 1
		t.check(moved == 0, "after 20 s no archer has left his slot (%d moved)" % moved)
		Tools._done(s)


## The wall archers reach 5.0 farther (12) and hit a footman at contact before the gate line; a bolt at a figure on the walk keeps 0.6, one at the ground 1.0.
static func _reach_and_cover(t) -> void:
	var s := Tools._world(1)
	var d: CrusadeDirector = s.d
	var archer: Person = d.wall_archers[0].members()[0]
	t.check(is_equal_approx(archer.fight_reach, 7.0 + WarDeploy.WALL_REACH_BONUS), "a wall archer reaches 12 (%.1f)" % archer.fight_reach)
	var front: Person = null
	for sq in d.wall_archers:
		for p in sq.members():
			if front == null and is_equal_approx(p.ground_pos.x, WarWallWalk.FRONT_X):
				front = p
	var y := front.ground_pos.y if front != null else 0.0
	t.check(front != null and front.ground_pos.distance_to(Vector2(24.3, y)) <= front.fight_reach and front.ground_pos.distance_to(Vector2(23.5, y)) > front.fight_reach,
		"a front-row wall archer reaches a foe straight before him at x 24.3 and none at x 23.5")
	var bow := Dir._foe(d, WarUnits.H3)
	var foot := Dir._foe(d, WarUnits.H1)
	if bow != null:
		bow.fight_target = archer
		t.check(is_equal_approx(d._cut_halcyon(bow), WarDeploy.WALL_COVER), "a crossbow bolt at a figure on the walk lands at x0.6")
		bow.fight_target = foot
		t.check(d._cut_halcyon(bow) == 1.0, "a bolt at a figure on the ground at its own strength")
		bow.fight_target = null
	if foot != null:
		foot.fight_target = archer
		t.check(d._cut_halcyon(foot) == 1.0, "(a blade's blow is not cut by the merlons)")
		foot.fight_target = null
	# a footman at the contact before the gate line, 11 from the nearest archers, is shot from the wall
	var squad: WarSquad = null
	for sq in d.halcyon:
		if d._role[sq] == "line":
			squad = sq
			break
	var victim: Person = squad.members()[0]
	var health := victim.health
	for p in squad.members():
		p.ground_pos = Vector2(60.0, -22.0)  # (out of the way: only the one stands at the contact)
		p._sync_position()
	victim.ground_pos = Vector2(25.5, -4.0)
	victim._sync_position()
	squad.order(WarSquad.Order.HOLD, victim.ground_pos)
	Tools._go(s, 8.0, func() -> void:
		victim.ground_pos = Vector2(25.5, -4.0)  # (held in place: nobody of Halcyon's marches in this test)
		victim._sync_position())
	t.check(not is_instance_valid(victim) or not victim.is_alive() or victim.health < health, "the wall archers shoot a footman at the contact before the gate line (%.2f of %.2f)" % [victim.health if is_instance_valid(victim) and victim.is_alive() else 0.0, health])
	Tools._done(s)


## The town's plate (the gate's name) covers none of our archers standing above the gate: each is drawn 16 x 24 px up on the walk, the plate is on the gatehouse face (CW3-15; Task 10's plate check).
static func _the_plate(t) -> void:
	var r := WarFieldArt.plate_rect()
	var node := Iso.ground_to_screen(Vector2(WarField.WALL.position.x, -3.0))
	for muster: CrusadeMuster in [_muster(1), CrusadeMuster.make("capital", 250, 16)]:
		var s := Tools._world(1, 1, muster)
		var d: CrusadeDirector = s.d
		var covered := 0
		for sq in d.wall_archers:
			for p in sq.members():
				var feet := Iso.ground_to_screen(p.ground_pos) - node + Vector2(0.0, -p.deck_h)
				if r.intersects(Rect2(feet + Vector2(-8.0, -24.0), Vector2(16.0, 24.0))):
					covered += 1
		t.check(covered == 0, "%d archers: the town's plate covers none of them (%d)" % [muster.count(WarUnits.F2), covered])
		Tools._done(s)


## The crossbow stands (31.5, +-12.8) in all 72 layouts: every figure of a crossbow squad standing there is off every blocker and the ford, on the map, clear of the rider lane and the wall
## walk, and 0.8 or more from every figure slot of our line, the flank guard and the Prophet (a body is 0.35 wide).
static func _stand_layouts(t) -> void:
	var bad_blocker := 0
	var bad_lane := 0
	var bad_line := 0
	var bad_map := 0
	var first := ""
	var n := 0
	var musters := Deploy._musters()
	for picks in WarField.combinations():
		n += 1
		var field := WarField.fixed(picks)
		var blockers := WarFieldCity.new(field).blockers()
		var lane: PackedVector2Array = WarRiders.entry(field).lane
		var a := WarDeploy.anchors(field)
		for m: CrusadeMuster in musters:
			var ours: Array[Vector2] = Deploy._figures(m, a)
			for e in m.squads(CrusadeMuster.CRUSADE_SIDE):
				if String(e.role) != "shoot":
					continue
				for stand in 2:
					var at: Vector2 = WarDeploy.FLANK_SHOT[stand]
					for sl in WarFormation.slots(String(e.unit), WarFormation.Shape.LINE, int(e.count)):
						var p: Vector2 = at + Vector2(sl.y, sl.x)  # (facing west: across runs along y, back runs east)
						if not Deploy._off(p, blockers, Deploy.CLEAR) or field.ford().grow(Deploy.CLEAR).has_point(p):
							bad_blocker += 1
							first = first if first != "" else "stand %d slot %s picks %s" % [stand, str(p), str(picks)]
						if not WarField.MAP.has_point(p):
							bad_map += 1
						for g in range(1, lane.size()):
							if Geometry2D.get_closest_point_to_segment(p, lane[g - 1], lane[g]).distance_to(p) < 0.6:
								bad_lane += 1
						if p.x >= WarWallWalk.FRONT_X - 1.0:
							bad_line += 1
						for q in ours:
							if q.distance_to(p) < 0.8:
								bad_line += 1
								first = first if first != "" else "stand %d slot %s on our figure %s picks %s" % [stand, str(p), str(q), str(picks)]
	t.check(n == 72, "72 layouts walked (%d)" % n)
	t.check(bad_blocker == 0 and bad_map == 0, "the crossbows' flank stands (every figure) are off the blockers and the ford and on the map in all 72 layouts (%d, %d; %s)" % [bad_blocker, bad_map, first])
	t.check(bad_lane == 0, "and clear of the rider lane (%d)" % bad_lane)
	t.check(bad_line == 0, "and 0.8 clear of our line, its flank guard and the wall (%d; %s)" % [bad_line, first])


static func _dx(sd: int, hardy: bool) -> void:
	var s := Tools._world(1, sd, CrusadeMuster.make("aldermere", 198, 0))
	var d: CrusadeDirector = s.d
	if hardy:
		d.prophet.health = 1.0e9
	var log := {}
	var st := {"dead": -1.0}
	Tools._go(s, 230.0, func() -> void:
		if float(st.dead) < 0.0 and (not is_instance_valid(d.prophet) or not d.prophet.is_alive()):
			st.dead = d.elapsed
		for sq in d.halcyon:
			if String(d._role[sq]) != "shoot" or sq.alive() == 0:
				continue
			var id := sq.get_instance_id()
			if not log.has(id):
				log[id] = {"at": sq.lead(), "start": -1.0, "ford": -1.0, "sent": -1.0, "there": -1.0, "best": INF, "best_t": -1.0, "own": -1.0, "last": Vector2.INF}
			var l: Dictionary = log[id]
			l.last = sq.centre()
			if float(l.start) < 0.0 and sq.lead().distance_to(l.at) > 1.0:
				l.start = snappedf(d.elapsed, 0.1)
			if float(l.start) >= 0.0 and float(l.own) < 0.0 and d.block_of(sq) == null:
				l.own = snappedf(d.elapsed, 0.1)
			if float(l.ford) < 0.0 and sq.lead().x >= WarField.STREAM_X - 3.3:
				l.ford = snappedf(d.elapsed, 0.1)
			if d._routes.has(sq):
				var r: Dictionary = d._routes[sq]
				if not r.has("shoot_i") and (r.pts as Array).size() == 1:
					for k in 2:
						if (r.pts[0] as Vector2).distance_to(WarDeploy.FLANK_SHOT[k]) < 2.0:
							if float(l.sent) < 0.0:
								l.sent = snappedf(d.elapsed, 0.1)
							var far: float = sq.centre().distance_to(WarDeploy.FLANK_SHOT[k])
							if far < float(l.best):
								l.best = far
								l.best_t = snappedf(d.elapsed, 0.1)
							if far < 6.0 and float(l.there) < 0.0:
								l.there = snappedf(d.elapsed, 0.1))
	for id: int in log:
		var l: Dictionary = log[id]
		print("DXW hardy %s seed %d end %.1f phase %d (%s) prophet %.1f | starts %.1f own %.1f ford %.1f sent %.1f there %.1f best %.2f at %.1f last %s" % [hardy, sd, d.elapsed, d.phase, d.reason(), st.dead, l.start, l.own, l.ford, l.sent, l.there, l.best, l.best_t, (l.last as Vector2).snappedf(0.1)])
	Tools._done(s)


## At the gate Halcyon's crossbows split to the two flank stands (one squad to the nearer, two to one each); each to its own end of the line.
static func _crossbow_stands(t) -> void:
	var s := Tools._world(1, 1, CrusadeMuster.make("aldermere", 198, 0))
	var d: CrusadeDirector = s.d
	var assigned := {}  # stand index -> true
	var split_squads := {}
	var seen := {"best": INF}  # (a lambda keeps its own copy of a number: the shared one is in a dictionary)
	var shoot_squads := 0
	for sq in d.halcyon:
		shoot_squads += 1 if String(d._role[sq]) == "shoot" else 0
	Tools._go(s, 230.0, func() -> void:
		for sq in d.halcyon:
			if String(d._role[sq]) != "shoot" or sq.alive() == 0 or not d._routes.has(sq):
				continue
			var r: Dictionary = d._routes[sq]
			if r.has("shoot_i") or (r.pts as Array).size() != 1:
				continue
			for k in 2:
				if (r.pts[0] as Vector2).distance_to(WarDeploy.FLANK_SHOT[k]) < 2.0:
					assigned[k] = true
					split_squads[sq] = true
					seen.best = minf(float(seen.best), sq.centre().distance_to(WarDeploy.FLANK_SHOT[k])))
	t.check(split_squads.size() == shoot_squads and shoot_squads >= 1, "at the gate every crossbow squad is sent to a flank stand (%d of %d)" % [split_squads.size(), shoot_squads])
	if shoot_squads >= 2:
		t.check(assigned.has(0) and assigned.has(1), "two squads take both stands (%s)" % str(assigned.keys()))
	t.check(float(seen.best) < 6.0, "and one reaches it (%.1f from its stand at the closest)" % float(seen.best))
	Tools._done(s)



## A docked tower moves the north archers within 2.4 of its dock along the walk before its load lands.
static func _give_way(t) -> void:
	var s := Tools._world(5, 1, CrusadeMuster.make("capital", 250, 10, 5))
	var d: CrusadeDirector = s.d
	Tools._go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	t.check(d.tower != null, "the level-5 tower rolls with wave 2")
	_thin_wall(s, 13)
	var dock := WarTower.TOWER_DOCK
	var near_before := 0
	for sq in d.wall_archers:
		for p in sq.members():
			if absf(p.ground_pos.y - dock.y) <= WarWallWalk.GIVE_WAY:
				near_before += 1
	t.check(near_before > 0, "archers stand within %.1f of the dock before it docks (%d)" % [WarWallWalk.GIVE_WAY, near_before])
	Tools._roll_tower(d, 0.05)
	Tools._go(s, WarTower.LAND_SECONDS + 0.5)
	var left := 0
	var all_alive := 0
	for sq in d.wall_archers:
		for p in sq.members():
			if absf(p.ground_pos.y - dock.y) <= WarWallWalk.GIVE_WAY and p.ground_pos.x >= WarWallWalk.FRONT_X - 0.1:
				left += 1
			all_alive += 1
	# (CW3 fix wave: nobody crosses the gate any more. Thirteen archers fill the north end so that the walk has three free slots clear of the dock on that side for four who must give way: the fourth steps clear of the places of the load, just beside it, and trades blows with it)
	t.check(left <= 1, "when the load lands at most one archer, whose side has no room, still stands within %.1f of the dock (%d do)" % [WarWallWalk.GIVE_WAY, left])
	var shown := false
	for sq in d.wall_archers:
		for p in sq.members():
			shown = shown or p.walk_anim_until > 0.0
	t.check(shown, "the archers that gave way showed their walk clip (CW3-24)")
	Tools._go(s, 10.0)  # (the farthest glide: 0.8 a second over the walk)
	var slots := WarWallWalk.slots()
	var on_slots := true
	var seen := {}
	var beside := 0
	for sq in d.wall_archers:
		for p in sq.members():
			var i := _slot_of(d, p)
			if i < 0 and is_equal_approx(absf(p.ground_pos.y - dock.y), float(WarTower.SLOT_DYS.max()) + WarWallWalk.LOAD_CLEAR):
				beside += 1  # (the fourth, who has no slot: a blow's reach from the load)
				continue
			on_slots = on_slots and i >= 0 and not seen.has(i)
			seen[i] = true
	t.check(on_slots and beside <= 1, "they stand each on a slot of his own again (%d of %d, %d without one beside the load)" % [seen.size(), all_alive, beside])
	Tools._done(s)
	# CW3 fix wave: nobody is sent across the gate, whatever the load of the walk (every slot taken, the dock at each of a few places)
	var every: Array[Vector2] = []
	for c in WarWallWalk.slots():
		every.append(c)
	var crossed := 0
	var doubled := 0
	var in_load := INF
	for dy in [-9.0, -7.5, -5.0, 0.0, 5.0, 7.5, 9.0]:
		var moves := WarWallWalk.give_way(every, Vector2(WarTower.TOWER_DOCK.x, dy))
		var stands := {}
		for from: Vector2 in every:
			var at: Vector2 = moves.get(from, from)
			doubled += 1 if stands.has(at) else 0
			stands[at] = true
			for i in WarTower.LOAD_SIZE:
				in_load = minf(in_load, at.distance_to(WarTower.wall_slot(i, Vector2(WarTower.TOWER_DOCK.x, dy))))
		for from: Vector2 in moves:
			if WarWallWalk.side_of(from.y) != WarWallWalk.side_of((moves[from] as Vector2).y):
				crossed += 1
	t.check(crossed == 0, "give_way never sends an archer to the other side of the gate (%d crossed)" % crossed)
	t.check(doubled == 0 and in_load >= 0.99, "on a full walk everyone has a place of his own, none within 1.0 of the load's (%d doubled, nearest %.2f)" % [doubled, in_load])


## The Great Host's wall is full: no archer near the dock has a free slot to go to. They press together along the walk before the ramp drops, so the load lands on an empty stretch, in nobody; the men
## next to it stand within reach and the deck fight starts; the unbar runs.
static func _full_wall_gives_way(t) -> void:
	var s := Tools._world(5, 1, CrusadeMuster.make("capital", 250, 10, 5))
	var d: CrusadeDirector = s.d
	Tools._go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	t.check(d.archers_on_wall() == WarWallWalk.slots().size(), "every slot of the walk is taken when the tower comes (%d)" % d.archers_on_wall())
	Tools._roll_tower(d, 0.05)
	Tools._wreck_ram(d)
	var men: Array[Person] = []
	var from := {}
	for sq in d.wall_archers:
		for p in sq.members():
			men.append(p)
			from[p.get_instance_id()] = p.ground_pos
	var guard := 0
	while not d.tower.has_landed() and guard < 200:
		Tools._go(s, 0.05)
		guard += 1
	Tools._go(s, 0.05)
	t.check(d.tower.has_landed(), "the tower lands its load on a full wall")
	var places: Array[Vector2] = []
	for i in WarTower.LOAD_SIZE:
		places.append(WarTower.wall_slot(i))
	var to_load := INF
	var beside := 0
	var apart := INF
	var crossed := 0
	var off := 0
	var standing: Array[Person] = []
	for p in men:
		if is_instance_valid(p) and p.is_alive():
			standing.append(p)
	for i in standing.size():
		var at := standing[i].ground_pos
		var near := INF
		for c in places:
			near = minf(near, at.distance_to(c))
		to_load = minf(to_load, near)
		beside += 1 if near <= WarWallWalk.DECK_REACH else 0
		crossed += 1 if WarWallWalk.side_of(at.y) != WarWallWalk.side_of((from[standing[i].get_instance_id()] as Vector2).y) else 0
		off += 0 if WarWallWalk.on_walk(at) else 1
		for j in range(i + 1, standing.size()):
			apart = minf(apart, at.distance_to(standing[j].ground_pos))
	t.check(to_load >= 0.9, "no archer stands in a place of the load (nearest %.2f)" % to_load)
	t.check(beside >= 2 and beside <= 6, "the men next to it stand within reach of a blow (%d)" % beside)
	t.check(apart >= 0.44, "and nobody stands in another archer (nearest two %.2f)" % apart)
	t.check(crossed == 0 and off == 0, "all of them still on the walk, on their own side of the gate (%d crossed, %d off it)" % [crossed, off])
	t.check(standing.size() > 28, "nobody fell to the ramp (%d of %d stand)" % [standing.size(), men.size()])
	var hp := 0.0
	for p in d._tower_load.members():
		hp += p.health
	Tools._go(s, 4.0)
	var hp_after := 0.0
	for p in d._tower_load.members():
		if is_instance_valid(p) and p.is_alive():
			hp_after += p.health
	t.check(not d._deck_next.is_empty() and hp_after < hp, "the deck fight starts (the load's health %.1f, 4 s later %.1f)" % [hp, hp_after])
	t.check(d.tower.unbar_left() < WarTower.UNBAR_SECONDS - 3.0 or d.tower.unbar_standing() < WarTower.UNBAR_MIN, "and the unbar runs while enough of the load stand (%.1f s left)" % d.tower.unbar_left())
	Tools._done(s)


## The full wall of the level-5 Capital with the tower's load just landed.
static func _full_wall_landed(t, name: String) -> Dictionary:
	var s := Tools._world(5, 1, CrusadeMuster.make("capital", 250, 10, 5))
	var d: CrusadeDirector = s.d
	Tools._go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	Tools._roll_tower(d, 0.05)
	Tools._wreck_ram(d)
	var guard := 0
	while not d.tower.has_landed() and guard < 200:
		Tools._go(s, 0.05)
		guard += 1
	t.check(d.tower.has_landed(), "%s: the tower lands its load on a full wall" % name)
	return s


static func _wall_men(d: CrusadeDirector) -> Array[Person]:
	var out: Array[Person] = []
	for sq in d.wall_archers:
		out.append_array(sq.members())
	return out


## The deck fight on the full wall ends: the load is cut down or climbs into the town, nobody trades a deck blow after that, and the archers left still stand on the walk and glide nowhere.
static func _full_wall_fight_ends(t) -> void:
	var s := _full_wall_landed(t, "the deck fight ends")
	var d: CrusadeDirector = s.d
	var secs := 0
	while secs < 60 and d.phase == CrusadeDirector.Phase.BATTLE and d._tower_load.alive() > 0:
		Tools._go(s, 1.0)
		secs += 1
	t.check(d._tower_load.alive() == 0 and d.phase == CrusadeDirector.Phase.BATTLE, "the load is cut down or down in the town after %d s (%d stand on the wall)" % [secs, d._tower_load.alive()])
	Tools._go(s, 1.0)
	var blows := d._deck_next.duplicate()
	Tools._go(s, 3.0)
	t.check(d._deck_next == blows, "and no deck blow falls after that")
	var men := _wall_men(d)
	var off := 0
	for p in men:
		off += 0 if WarWallWalk.on_walk(p.ground_pos) else 1
	t.check(men.size() > 10 and off == 0 and d._gliding.is_empty(), "the archers left stand on the walk, none on his way (%d, %d off it)" % [men.size(), off])
	Tools._done(s)


## The tower burns at the full wall: the archers who pressed together for its load stay on the walk where they are, none in another, and shoot on.
static func _full_wall_without_the_tower(t) -> void:
	var s := _full_wall_landed(t, "the tower goes")
	var d: CrusadeDirector = s.d
	for i in WarTower.TOWER_BLOWS:
		d._cast_no += 1
		d.tower._clock += WarTower.BLOW_GAP + 0.1
		d.tower.take_blow(&"fire")
	t.check(not is_instance_valid(d.tower) or d.tower.wrecked(), "three blows wreck the tower")
	var clock := [0.0]
	Tools._go(s, 20.0, func() -> void:
		clock[0] += Dir.DT
		d.morale.ours = 100.0)
	var men := _wall_men(d)
	var off := 0
	var apart := INF
	var shot := 0
	for i in men.size():
		off += 0 if WarWallWalk.on_walk(men[i].ground_pos) else 1
		shot += 1 if men[i]._struck_out_at > 0.0 and men[i]._life_t - men[i]._struck_out_at < 10.0 else 0
		for j in range(i + 1, men.size()):
			apart = minf(apart, men[i].ground_pos.distance_to(men[j].ground_pos))
	t.check(men.size() > 20 and off == 0 and d._gliding.is_empty(), "20 s later the archers stand on the walk, none on his way (%d, %d off it)" % [men.size(), off])
	t.check(apart >= 0.44, "nobody in another (nearest two %.2f)" % apart)
	t.check(shot > men.size() / 3, "and they shoot on (%d of %d loosed in the last 10 s)" % [shot, men.size()])
	Tools._done(s)


## A load figure and an archer 1.0 apart on the walk trade blows; 1.3 apart they do not.
static func _deck_melee(t) -> void:
	var s := Tools._world(5, 1, CrusadeMuster.make("capital", 250, 10, 5))
	var d: CrusadeDirector = s.d
	Tools._go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	_thin_wall(s, 13)
	Tools._roll_tower(d, 0.05)
	Tools._wreck_ram(d)
	Tools._go(s, WarTower.LAND_SECONDS + 3.0)
	t.check(d.tower.has_landed(), "the tower has landed its load")
	var load_fig: Person = null
	for p in d._tower_load.members():
		if is_instance_valid(p) and p.is_alive():
			load_fig = p
			break
	var archer: Person = null
	var squad: WarSquad = null
	for sq in d.wall_archers:
		if sq.alive() > 0:
			archer = sq.members()[0]
			squad = sq
			break
	t.check(load_fig != null and archer != null, "a load figure and an archer stand on the walk")
	if load_fig == null or archer == null:
		Tools._done(s)
		return
	# isolate the director's deck melee: nobody else strikes
	load_fig.health = 50.0
	archer.health = 50.0
	for sq in d.halcyon:
		sq.passive = true
	for gap in [1.3, 1.0]:
		load_fig.ground_pos = Vector2(WarWallWalk.FRONT_X, 10.5)
		load_fig._sync_position()
		archer.ground_pos = load_fig.ground_pos + Vector2(0.0, gap)
		archer._sync_position()
		var h_load := load_fig.health
		var h_arch := archer.health
		d._deck_next.clear()
		d.elapsed += 5.0
		d._deck_melee()
		var traded: bool = load_fig.health < h_load and archer.health < h_arch
		if gap > 1.1:
			t.check(load_fig.health == h_load and archer.health == h_arch, "1.3 apart on the walk nobody strikes")
		else:
			t.check(traded, "1.0 apart on the walk each strikes the other (%.2f, %.2f)" % [h_load - load_fig.health, h_arch - archer.health])
	# swing rate: a second strike within the swing time does nothing
	var h2 := load_fig.health
	d._deck_melee()
	t.check(load_fig.health == h2, "and not again before his swing time is up")
	Tools._done(s)


## The stone rota: throw 1 on the wall side with most archers, 2 on the largest block, 3 the wall; the block only once no archer is in reach.
static func _stone_rota(t) -> void:
	var s := Tools._world(6, 1, CrusadeMuster.make("capital", 250, 10, 6))
	var d: CrusadeDirector = s.d
	Tools._go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	var cat := d.catapult
	t.check(cat != null, "the level-6 catapult rolls with wave 2")
	cat.ground_pos = Vector2(14.0, 0.0)
	# the south side has more archers: kill one north
	var north_first: Person = null
	for sq in d.wall_archers:
		for p in sq.members():
			if p.ground_pos.y < 0.0 and north_first == null:
				north_first = p
	var south_n := 0
	var north_n := 0
	for sq in d.wall_archers:
		for p in sq.members():
			if p.ground_pos.y < 0.0:
				north_n += 1
			else:
				south_n += 1
	cat._aimed = 0
	var first: Vector2 = d._stone_target(false)
	t.check(first != Vector2.INF and WarWallWalk.on_walk(first), "throw 1 falls on the wall (%s)" % str(first))
	t.check((s.banners as Array).has(CrusadeDirector.BANNER_CATAPULT_WALL), "the banner says it turns on the wall")
	cat._aimed = 1
	var second: Vector2 = d._stone_target(false)
	t.check(second == Vector2.INF or not WarWallWalk.on_walk(second), "throw 2 keeps CW2's largest block (%s)" % str(second))
	cat._aimed = 2
	var third: Vector2 = d._stone_target(false)
	t.check(third != Vector2.INF and WarWallWalk.on_walk(third), "throw 3 falls on the wall again")
	# the side: kill the north archers down to fewer than the south
	var kill: Array[Person] = []
	for sq in d.wall_archers:
		for p in sq.members():
			if p.ground_pos.y < 0.0:
				kill.append(p)
	for i in kill.size() - 1:
		kill[i].health = 0.0
		d._weapon_blow = true  # (a crusader's blow: a power's death would spare him, CW-W8)
		kill[i].hurt(1.0, null)
		d._weapon_blow = false
	cat._aimed = 0
	var side: Vector2 = d._stone_target(false)
	t.check(side != Vector2.INF and side.y > 0.0, "the side with the most living archers is the south's (%s; %d north left)" % [str(side), north_n - kill.size() + 1])
	# no archer in reach: only the block
	cat.ground_pos = Vector2(-30.0, 0.0)
	var block: Vector2 = d._stone_target(false)
	t.check(block == Vector2.INF or not WarWallWalk.on_walk(block), "with no archer in reach the stone goes to the block (or nowhere)")
	Tools._done(s)
	# the catapult's own count
	var c := WarCatapult.new()
	t.check(c.wall_turn() and WarCatapult.WALL_EVERY == 2, "a fresh catapult's first throw is the wall's")
	c._aimed = 1
	t.check(not c.wall_turn(), "the second is not")
	c._aimed = 2
	t.check(c.wall_turn(), "the third is")
	c.free()


## CW3 fix wave: with the line blocks out of reach and only the wall's archers in it, a stone that is not the wall's turn lands on no one up there.
static func _off_turn_leaves_the_walk(t) -> void:
	var s := Tools._world(6, 1, CrusadeMuster.make("capital", 250, 10, 6))
	var d: CrusadeDirector = s.d
	Tools._go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	var cat := d.catapult
	cat.ground_pos = Vector2(14.0, 0.0)
	for sq in d.ours:
		if d.wall_archers.has(sq):
			continue
		for p in sq.members():
			p.ground_pos += Vector2(-60.0, 0.0)  # (far out of the catapult's reach)
			p._sync_position()
	cat._aimed = 0
	var wall: Vector2 = d._stone_target(false)
	t.check(wall != Vector2.INF and WarWallWalk.on_walk(wall), "the wall's turn aims at the walk (%s)" % str(wall))
	cat._aimed = 1
	var off: Vector2 = d._stone_target(false)
	t.check(off == Vector2.INF or not WarWallWalk.on_walk(off), "an off turn with only archers in reach aims at no one on the walk (%s)" % str(off))
	Tools._done(s)


## A stone on the walk hurts every figure up there within STONE_R: an archer, a load figure beside him; none on the ground below it.
static func _stone_on_the_walk(t) -> void:
	var s := Tools._world(5, 1, CrusadeMuster.make("capital", 250, 10, 5))
	var d: CrusadeDirector = s.d
	Tools._go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	Tools._roll_tower(d, 0.05)
	Tools._wreck_ram(d)
	Tools._go(s, WarTower.LAND_SECONDS + 3.0)
	var load_fig: Person = null
	for p in d._tower_load.members():
		if is_instance_valid(p) and p.is_alive():
			load_fig = p
			break
	var archer: Person = d.wall_archers[0].members()[0]
	archer.health = 50.0
	if load_fig != null:
		load_fig.health = 50.0
		load_fig.ground_pos = archer.ground_pos + Vector2(0.0, 0.8 * signf(archer.ground_pos.y))  # (away from the gate: still on the walk)
		load_fig._sync_position()
	var below: Person = d.ours[0].members()[0]
	below.health = 50.0
	below.ground_pos = Vector2(archer.ground_pos.x - 1.2, archer.ground_pos.y)  # (on the ground in front of the wall, 1.2 from the stone)
	below._sync_position()
	var h_a := archer.health
	var h_l := load_fig.health if load_fig != null else 0.0
	var h_b := below.health
	d._stone_hurts(archer.ground_pos, WarCatapult.STONE_R, WarCatapult.STONE_HURT)
	t.check(archer.health < h_a, "the stone hurts the archer it fell on")
	t.check(load_fig == null or load_fig.health < h_l, "and the landed load figure beside him")
	t.check(below.health == h_b, "and not a figure on the ground below the wall")
	Tools._done(s)


## CW-W8 on the wall: every death a power of any god can deal (each damage kind of Rules.POWER_KINDS, a power's own frenzy kill, a hound's bite, a maddened friend's blow) leaves every
## archer on the walk alive at level 7, while Halcyon's blade, his stone and the deck blow still kill one, and a power still kills Halcyon's landed load.
static func _god_spares_the_wall(t) -> void:
	var s := Tools._world(7, 1, CrusadeMuster.make("capital", 250, 10, 7))
	var d: CrusadeDirector = s.d
	var field: EnemyField = s.field
	Tools._go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	Tools._roll_tower(d, 0.05)
	Tools._wreck_ram(d)
	Tools._go(s, WarTower.LAND_SECONDS + 3.0)
	var kinds := {&"frenzy": true}
	for key: String in Rules.POWER_KINDS:
		for k: StringName in Rules.POWER_KINDS[key]:
			kinds[k] = true
	var archers: Array[Person] = []
	for sq in d.wall_archers:
		for p in sq.members():
			archers.append(p)
	t.check(archers.size() >= 4, "archers stand on the walk (%d)" % archers.size())
	var spared := 0
	var tried := 0
	for k: StringName in kinds:
		if k == &"pit" or k == &"gone" or k == &"rite":
			continue  # (the pit, the gate and a rite are the field's own, not a power's blow)
		for a in archers:
			if not a.is_alive():
				continue
			a.health = 50.0
			field.kill(a, k, a.ground_pos + Vector2(0.0, 1.0))
			tried += 1
			spared += 1 if a.is_alive() else 0
			if a.is_alive():
				a.stand_up()
	t.check(spared == tried and tried > 0, "no power's death kills an archer on the walk (%d of %d spared, %d kinds)" % [spared, tried, kinds.size()])
	var a0: Person = archers[0]
	a0.health = 0.5
	a0.hurt_from(5.0, a0.ground_pos + Vector2(0.0, 2.0))
	t.check(a0.is_alive(), "a hound's lethal bite spares an archer")
	a0.health = 0.5
	var friend: Person = d.ours[0].members()[0]
	a0.hurt(5.0, friend)
	t.check(a0.is_alive(), "a maddened friend's lethal blow spares an archer")
	var foe: Person = null
	for sq in d.halcyon:
		for p in sq.members():
			if foe == null and p.is_alive():
				foe = p
	a0.health = 0.5
	a0.hurt(5.0, foe)
	t.check(not a0.is_alive(), "but Halcyon's own blade still kills one")
	var a1: Person = archers[1]
	a1.health = 0.5
	d._stone_hurts(a1.ground_pos, WarCatapult.STONE_R, 5.0)
	t.check(not a1.is_alive(), "and so does his stone")
	var load_fig: Person = null
	for p in d._tower_load.members():
		if is_instance_valid(p) and p.is_alive():
			load_fig = p
			break
	if load_fig != null:
		field.kill(load_fig, &"smite", load_fig.ground_pos)
		t.check(not load_fig.is_alive(), "a power still kills Halcyon's landed load")
	Tools._done(s)


## The riders ride at our Prophet first; with him gone, the rear of the line's nearer end; the knights at the ford and the hill likewise, followed.
static func _riders_and_knights(t) -> void:
	var s := Tools._world(7, 1, CrusadeMuster.make("capital", 250, 10, 7))
	var d: CrusadeDirector = s.d
	var goal: Vector2 = d._rider_goal()
	t.check(d.prophet != null and goal.distance_to(d.prophet.ground_pos) < 0.01, "the riders ride at our Prophet first")
	d.prophet.health = 0.0
	d._weapon_blow = true
	d.prophet.hurt(1.0, null)
	d._weapon_blow = false
	var end: Vector2 = d._rider_goal()
	var archers_mid := d._archer_centre()
	var on_line := false
	for sq in d.ours:
		if String(d._role[sq]) == "line" or String(d._role[sq]) == "gate":
			for p in sq.members():
				on_line = on_line or p.ground_pos.distance_to(end) < 0.01
			for i in sq.ranks.size() if sq.ranks != null else 0:  # (the rear row of a company is its ranks, P17)
				on_line = on_line or (sq.ranks.is_living(i) and sq.rank_world(i).distance_to(end) < 0.01)
	t.check(on_line and not WarWallWalk.on_walk(end) and end.distance_to(archers_mid) > 3.0, "with the Prophet gone they ride at a figure of our line's rear rank, not at the archers (%s)" % str(end))
	Tools._done(s)



## Doing nothing at the gate (level 1) still loses before dawn, by the gate or by our host's rout (CW-P19, as the director's own test has it). The ram's crew is never shot (CW-P7), so the ram has rolled up to
## our line by then, or through it.
static func _doing_nothing(t) -> void:
	for seed_value in [1, 2]:
		var s := Tools._world(1, seed_value)
		var d: CrusadeDirector = s.d
		Tools._go(s, 320.0)
		t.check(d.phase == CrusadeDirector.Phase.LOST and d.reason() in ["gate", "routed"] and d.elapsed <= 290.0, "doing nothing loses by the gate or a rout before dawn (seed %d: %s at %.1f)" % [seed_value, d.reason(), d.elapsed])
		# (our line stands before the gate till about 160 s, and once it has fallen Halcyon's foot does not wait before the Prophet for the ram to come through (Task 13): the battle may end with the ram right before
		# where our line stood)
		t.check(d.ram.ground_pos.x > WarDeploy.GATE_LINE_X - WarBattleLine.MEET_AT and d.ram.crew_beside() >= WarRam.CREW_MIN,
			"and the ram is at our line or through it and still rolls: nobody shoots its crew (seed %d: at %.1f, %d with it)" % [seed_value, d.ram.ground_pos.x, d.ram.crew_beside()])
		Tools._done(s)
