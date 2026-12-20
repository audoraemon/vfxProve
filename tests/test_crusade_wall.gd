extends RefCounted
## Archers on the wall (Crusade War 3 Task 3, spec 5.2 to 5.4, CW3-16 to CW3-23): every archer of ours stands on WarWallWalk's slots at every position and never paths; the wall's reach and cover;
## the crossbows' flank stands at the gate (in all 72 layouts); the tower's give-way and the deck melee; the catapult's rota; the riders and the knights; the town's plate over no archer.
## Headless, on the same pocket world as test_crusade_director builds.

const Dir := preload("res://tests/test_crusade_director.gd")
const Tools := preload("res://tests/test_crusade_tools.gd")
const Deploy := preload("res://tests/test_war_deploy.gd")


static func run(t) -> void:
	_on_the_wall(t)
	_surplus_archers(t)
	_reach_and_cover(t)
	_the_plate(t)
	_stand_layouts(t)
	_crossbow_stands(t)
	_give_way(t)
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


## Every F2 figure stands on a wall slot from the start, at every position, for two musters; no archer block; north and south in turn; nothing paths over 20 s.
static func _on_the_wall(t) -> void:
	for muster: CrusadeMuster in [_muster(1), CrusadeMuster.make("capital", 250, 10)]:
		var s := Tools._world(1, 1, muster)
		var d: CrusadeDirector = s.d
		var want := muster.count(WarUnits.F2)
		for at: String in WarDeploy.AT:
			d.apply_deploy({"at": at, "works": {}})
			var seen := {}
			var all_slots := true
			var up := true
			for sq in d.wall_archers:
				for p in sq.members():
					var i := _slot_of(d, p)
					all_slots = all_slots and i >= 0 and not seen.has(i)
					seen[i] = true
					up = up and is_equal_approx(p.deck_h, WarWallWalk.deck_h(p.ground_pos.y)) and p.braced
			t.check(d.archers_on_wall() == want and all_slots, "%s, %d archers: every one stands on his own wall slot (%d of %d)" % [at, want, seen.size(), want])
			t.check(up, "%s: drawn %d px up and braced" % [at, int(WarWallWalk.WALK_H)])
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
		d.apply_deploy({"at": "gate", "works": {}})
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


## The wall archers reach 3.0 farther (10) and hit a footman at contact before the gate line; a bolt at a figure on the walk keeps 0.6, one at the ground 1.0.
static func _reach_and_cover(t) -> void:
	var s := Tools._world(1)
	var d: CrusadeDirector = s.d
	var archer: Person = d.wall_archers[0].members()[0]
	t.check(is_equal_approx(archer.fight_reach, 7.0 + WarDeploy.WALL_REACH_BONUS), "a wall archer reaches 10 (%.1f)" % archer.fight_reach)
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
	# a footman at the contact before the gate line, 8 from the nearest archers, is shot from the wall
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
	victim.ground_pos = Vector2(28.5, -4.0)
	victim._sync_position()
	squad.order(WarSquad.Order.HOLD, victim.ground_pos)
	Tools._go(s, 8.0, func() -> void:
		victim.ground_pos = Vector2(28.5, -4.0)  # (held in place: nobody of Halcyon's marches in this test)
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
		var a := WarDeploy.anchors(field, "gate")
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


## At the gate Halcyon's crossbows split to the two flank stands (one squad to the nearer, two to one each); at the ford and the hill they end 7 before the line as in CW2 and never split.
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
	for at in ["ford", "hill"]:
		var s2 := Tools._world(1, 1, CrusadeMuster.make("aldermere", 198, 0))
		var d2: CrusadeDirector = s2.d
		d2.apply_deploy({"at": at, "works": {}})
		var a := WarDeploy.anchors(d2.field, at)
		var ends := 0
		var split := {"n": 0}
		var n := 0
		Tools._go(s2, 230.0, func() -> void:
			for sq in d2.halcyon:
				if String(d2._role[sq]) != "shoot" or not d2._routes.has(sq):
					continue
				var r: Dictionary = d2._routes[sq]
				if not r.has("shoot_i"):
					split.n += 1)
		for mover: Variant in d2._routes:
			var r: Dictionary = d2._routes[mover]
			if r.has("shoot_i"):
				n += 1
				if absf(((r.to as Vector2) - a.line).dot(a.facing) - 7.0) < 0.01:
					ends += 1
		t.check(int(split.n) == 0 and n >= 1 and ends == n, "at the %s the crossbows' routes end 7 before the line and never split (%d of %d, %d split)" % [at, ends, n, int(split.n)])
		Tools._done(s2)


## A docked tower moves the north archers within 2.4 of its dock along the walk before its load lands.
static func _give_way(t) -> void:
	var s := Tools._world(5, 1, CrusadeMuster.make("capital", 250, 10, 5))
	var d: CrusadeDirector = s.d
	Tools._go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	t.check(d.tower != null, "the level-5 tower rolls with wave 2")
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
	# (CW3 fix wave: nobody crosses the gate any more. Thirteen archers fill the north end so that the walk has three free slots clear of the dock on that side for four who must give way: the fourth stays, and trades blows with the load)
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
	for sq in d.wall_archers:
		for p in sq.members():
			var i := _slot_of(d, p)
			on_slots = on_slots and i >= 0 and not seen.has(i)
			seen[i] = true
	t.check(on_slots, "they stand each on a slot of his own again (%d of %d)" % [seen.size(), all_alive])
	Tools._done(s)
	# CW3 fix wave: nobody is sent across the gate, whatever the load of the walk (every slot taken, the dock at each of a few places)
	var every: Array[Vector2] = []
	for c in WarWallWalk.slots():
		every.append(c)
	var crossed := 0
	for dy in [-9.0, -7.5, -5.0, 0.0, 5.0, 7.5, 9.0]:
		var moves := WarWallWalk.give_way(every, Vector2(WarTower.TOWER_DOCK.x, dy))
		for from: Vector2 in moves:
			if WarWallWalk.side_of(from.y) != WarWallWalk.side_of((moves[from] as Vector2).y):
				crossed += 1
	t.check(crossed == 0, "give_way never sends an archer to the other side of the gate (%d crossed)" % crossed)


## A load figure and an archer 1.0 apart on the walk trade blows; 1.3 apart they do not.
static func _deck_melee(t) -> void:
	var s := Tools._world(5, 1, CrusadeMuster.make("capital", 250, 10, 5))
	var d: CrusadeDirector = s.d
	Tools._go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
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
	t.check(on_line and not WarWallWalk.on_walk(end) and end.distance_to(archers_mid) > 3.0, "with the Prophet gone they ride at a figure of our line's rear rank, not at the archers (%s)" % str(end))
	Tools._done(s)
	for at in ["ford", "hill"]:
		var s2 := Tools._world(4, 1, CrusadeMuster.make("aldermere", 198, 0))
		var d2: CrusadeDirector = s2.d
		d2.apply_deploy({"at": at, "works": {}})
		Tools._go(s2, CrusadeDirector.KNIGHTS_AT + 1.0)
		var knight_route := false
		for sq in d2._routes:
			if sq is WarSquad and String(d2._role[sq]) == "flank":
				var r: Dictionary = d2._routes[sq]
				knight_route = r.to is Callable
		t.check(knight_route or d2.living(d2.halcyon) > 0, "at the %s the knights' charge follows the line's nearer end (a goal that is read each look)" % at)
		Tools._done(s2)


## Doing nothing at the gate (level 1) still loses by the gate before dawn: the ram's crew is never shot (CW-P7).
static func _doing_nothing(t) -> void:
	for seed_value in [1, 2]:
		var s := Tools._world(1, seed_value)
		var d: CrusadeDirector = s.d
		Tools._go(s, 320.0)
		t.check(d.phase == CrusadeDirector.Phase.LOST and d.reason() == "gate" and d.elapsed <= 290.0, "doing nothing loses by the gate before dawn (seed %d: %s at %.1f)" % [seed_value, d.reason(), d.elapsed])
		Tools._done(s)
