extends RefCounted
## Halcyon's parties in the Cube (Cube Awaken Task 7): an inquisitor and soldiers come in at an entrance within 3 s, march the maze at one fixed
## pace, light the Lantern stone (3 s beside it; the tree stops growing while it burns), kill chanters, stand the ring and block the open
## Believer Gate; a frightened inquisitor runs out along the road to the nearest entrance and leaves alive; a party cut off from its goal
## leaves; an ended party returns the night to Plan and the next Begin sends the next party. Nothing here is random: two builds agree.

const CD := preload("res://tests/test_cube_director.gd")
const DT := 0.1


static func run(t) -> void:
	_march(t)
	_waves(t)
	_fled(t)
	_bent(t)
	_stay(t)
	_soldiers_steady(t)
	_calm_resumes(t)
	_repeat(t)
	_none_loses(t)
	_stuck(t)
	_sealed(t)
	_in_the_walls(t)
	_ordered_fight(t)
	City.use(&"aldermere")


## Plan -> Begin -> the party in -> to the stone -> lit -> the gate and the ring -> the inquisitor dies -> the soldiers retreat -> Plan.
static func _march(t) -> void:
	var s := _lone()
	var d: CubeDirector = s.d
	var banners: Array[String] = s.banners
	var crowd: Crowd = s.crowd
	var spawn := d.maze.entrance_spawns()[0]
	t.check(d.party() == null and not d.lit(), "no party in Plan")
	d.begin()
	var party := d.party()
	t.check(party != null and d.parties_sent == 1 and banners.has(CubeDirector.PARTY_BANNER % [1, 3]), "Begin sends party 1 and says so: %s" % [banners])
	_run(s, 3.0)
	t.check(party.members().size() == 4 and party.inquisitor.is_alive(), "1 inquisitor + 3 soldiers within 3 s (§6.2)")
	t.check(party.members().all(func(p: Person) -> bool: return s.grid.walkable(p.ground_pos) and p.ground_pos.distance_to(spawn) < 3.0), "at the west entrance")
	t.check(party.inquisitor.answers_lure and party.soldiers.all(func(p: Person) -> bool: return p.soldier and not p.answers_lure and p.hurrying), "roles: he can be lured, they cannot")
	t.check(party.members().all(func(p: Person) -> bool: return d.busy(p) and not _on_duty(crowd, p) and p.post_group == -1 and p.corps == Person.Corps.NONE and p.pace == d.chamber.pace),
		"no town duty touches them (§11), one pace for all")
	t.check(party.soldiers.all(func(p: Person) -> bool: return p.tabard_tint.a > 0.0) and party.inquisitor.profile.role == CitizenProfile.Role.CLERGY, "gold tabards, a cleric's robe")
	t.check(d.tags().any(func(g: MapTag) -> bool: return g.label == CubeDirector.TAG_INQUISITOR and g.edge and g.who == party.inquisitor), "the inquisitor is tagged and edge-arrowed")
	t.check(d.strip_rows().is_empty() and party.lighting_left() == -1.0, "nothing is lit or counted yet")
	var stone_tag := func() -> Array: return d.tags().filter(func(g: MapTag) -> bool: return g.at == d.maze.stone_at())
	t.check(stone_tag.call().is_empty() and d.stone_in() == -1.0, "the stone has no label while no inquisitor is in the court (second review)")
	# To the stone, watching the replacements that come in while the soldiers work.
	var stone := d.maze.stone_at()
	var gate := d.maze.believer_gates()[d.believers.open_gate]
	var seen: Array[Person] = []
	var died_at: Array[Vector2] = []
	var watch := func() -> void:
		for w in d.believers.walkers():
			if not seen.has(w):
				seen.append(w)
		for w in seen:
			if is_instance_valid(w) and not w.is_alive() and not died_at.has(w.ground_pos):
				died_at.append(w.ground_pos)
	var warned := [-1.0]
	var waited := [0.0]
	var t_stone := _until(s, 160.0, func() -> bool:
		watch.call()
		if warned[0] < 0.0 and d.stone_in() >= 0.0:
			warned[0] = d.stone_in()
			t.check(stone_tag.call().size() == 1 and stone_tag.call()[0].label == CubeDirector.TAG_STONE % ceili(d.stone_in()) and stone_tag.call()[0].edge, "the label says what he will stop, and when")
		elif warned[0] >= 0.0:
			waited[0] += DT
		return party.lighting_left() > 0.0)
	t.check(t_stone > 0.0 and t_stone < 120.0, "he reaches the stone (%.0f s)" % t_stone)
	t.check(warned[0] > d.chamber.light_seconds and absf(warned[0] - waited[0] - d.chamber.light_seconds) < 1.5, "warned from the court's edge, and truly: %.1f s said, %.1f s walked + 3" % [warned[0], waited[0]])
	t.check(party.lighting_left() > 0.0 and d.strip_rows().size() == 1 and absf(float(d.strip_rows()[0]["in"]) - party.lighting_left()) < 0.001, "lighting counts down on the strip")
	t.check(d.tags().any(func(g: MapTag) -> bool: return g.label == CubeDirector.TAG_INQUISITOR and g.ring >= 0.0), "a ring on his tag while he lights")
	var g0 := d.growth.value
	var t_lit := _until(s, 8.0, func() -> bool:
		watch.call()
		return d.lit())
	t.check(t_lit > 2.5 and t_lit < 4.0 and banners.has(CubeDirector.LIT_BANNER) and party.lighting_left() == -1.0, "lit after 3 s (%.1f)" % t_lit)
	t.check(d.tags().any(func(g: MapTag) -> bool: return g.label == CubeDirector.TAG_BURNING), "the stone says the tree is stopped")
	var g1 := d.growth.value
	_run(s, 5.0, watch)
	t.check(d.growth.value == g1 and d.not_growing() == CubeDirector.WHY_LIT, "the tree stands still while it burns (%.2f -> %.2f -> %.2f)" % [g0, g1, d.growth.value])
	# He must stay beside it.
	var inq := party.inquisitor
	var home := inq.ground_pos
	inq.ground_pos = stone + Vector2(0.0, 6.0)
	_run(s, 0.3)
	t.check(not d.lit() and banners.has(CubeDirector.OUT_BANNER), "he must stay beside it (§6.2)")
	inq.ground_pos = home
	# The soldiers: the gate and the ring.
	_run(s, 40.0, watch)
	t.check(_at_gate(d, party) == 1 and _on_ring(d, party) == 2, "1 blocker for 3 soldiers (%d at the gate, %d on the ring)" % [_at_gate(d, party), _on_ring(d, party)])
	t.check(d.believers.chanting() < 8, "soldiers kill chanting believers (%d chant)" % d.believers.chanting())
	t.check(d.gate_guarded() and not died_at.any(func(v: Vector2) -> bool: return v.distance_to(gate) < 6.0) and d.believers.reserve >= d.chamber.reserve - d.chamber.replace_group,
		"while he holds the gate the replacements wait inside (%s died, reserve %d)" % [died_at, d.believers.reserve])
	t.check(d.believers.waiting() > 0 and banners.count(CubeDirector.HELD_BANNER) == 1 and d.tags().any(func(g: MapTag) -> bool: return g.label == CubeDirector.TAG_HELD), "and the gate says so")
	var blocker: Person = null
	for p in party.soldiers:
		if p.is_alive() and p.ground_pos.distance_to(gate) < 4.5:
			blocker = p
	var kept := d.believers.reserve
	if blocker != null:
		blocker.die(&"smite")
	_run(s, 0.3)
	if d.believers.chanting() == 0:
		t.check(d.why_waiting() == CubeDirector.WHY_COURT and d.believers.reserve == kept and d.tags().any(func(g: MapTag) -> bool: return g.label == CubeDirector.TAG_COURT),
			"the ring dead and soldiers in the court: they still wait, and the gate says why")
		for p in party.soldiers:
			if p.is_alive():
				p.die(&"smite")
		_run(s, 0.3)
	t.check(blocker != null and d.why_waiting() == "" and d.believers.reserve < kept, "cleared, those who waited come out at once (%d -> %d)" % [kept, d.believers.reserve])
	# He dies: the soldiers go out.
	party.inquisitor.die(&"smite")
	_run(s, 1.0)
	t.check(party.members().all(func(p: Person) -> bool: return p.goal() == d.nearest_entrance(p.ground_pos) or _near(p.ground_pos, d.maze.entrance_spawns())),
		"soldiers retreat to the nearest entrance when he is gone (§6.3)")
	t.check(not d.lit(), "and the stone goes out")
	var t_end := _until(s, 200.0, func() -> bool: return d.phase == CubeDirector.Phase.PLAN)
	t.check(t_end >= 0.0 and d.holds_time() and banners.has(CubeDirector.BROKEN_BANNER) and d.party() == null, "back to Plan (%.0f s)" % t_end)
	t.check(d.chamber.party_at(d.parties_sent).soldiers == 3 and d.next_entrance() == 1, "the next Begin sends party 2, from the east")
	d.begin()
	t.check(d.party() != null and d.parties_sent == 2 and banners.has(CubeDirector.PARTY_BANNER % [2, 3]), "party 2 comes in with 3 soldiers")
	_run(s, 3.0)
	t.check(d.party().members().size() == 4 and d.party().members().all(func(p: Person) -> bool: return p.ground_pos.distance_to(d.maze.entrance_spawns()[1]) < 3.0), "at the east entrance")
	CD._done(s)
	# Two builds: the same spots, the same paces (no luck).
	var a := _positions_after(12.0)
	var b := _positions_after(12.0)
	t.check(not a.is_empty() and a == b, "same spots and paces in two builds: %s" % [a])
	# Five soldiers: two block the open gate, three stand the ring; the blockers move when the player switches the gate.
	s = _lone()
	d = s.d
	d.parties_sent = 3
	d.chamber.parties[3] = {"entrance": 1, "soldiers": 5}  # a bigger escort than Tier 1 sends
	d.begin()
	party = d.party()
	_run(s, 3.0)
	t.check(party.soldiers.size() == 5 and party._job.values().filter(func(j: Dictionary) -> bool: return int(j.role) == CubeParty.Role.BLOCK).size() == 2, "5 soldiers: 2 blockers")
	_until(s, 200.0, func() -> bool: return _at_gate(d, party) == 2)
	t.check(_at_gate(d, party) == 2 and _on_ring(d, party) == 3, "blockers 2 for 5 soldiers (%d, %d)" % [_at_gate(d, party), _on_ring(d, party)])
	s.rules.might = MightPool.make(20)
	t.check(d.set_open_gate(1) == "" and d.believers.open_gate == 1, "the player switches the open gate (3 Might)")
	var gate1 := d.maze.believer_gates()[1]
	var t_move := _until(s, 90.0, func() -> bool: return party.soldiers.filter(func(p: Person) -> bool: return p.is_alive() and p.ground_pos.distance_to(gate1) < 4.5).size() >= 2)
	t.check(t_move >= 0.0, "the blockers move to the other gate when the player opens it (%.0f s)" % t_move)
	CD._done(s)


## A wave (first review): three groups in one Begin, each at its time with a banner and a countdown; one inquisitor's death sends nobody home while
## another is about, the last one's sends them all; the Plan comes back only when every group is gone, and a cleared maze calls the next group in at once.
static func _waves(t) -> void:
	var s := CD._world()
	var d: CubeDirector = s.d
	var banners: Array[String] = s.banners
	var groups := d.chamber.groups_at(0)
	t.check(d.next_line() == CubeDirector.NEXT_LINE % [3, 9, "WEST"] and d.hud_lines().has(d.next_line()), "the Plan says what comes, and from where (%s)" % d.next_line())
	d.begin()
	t.check(d.parties().size() == 1 and banners.has(CubeDirector.WAVE_BANNER % [1, 3, 9]), "Begin sends the first group and names the wave: %s" % [banners])
	t.near(d.next_group_in(), float(groups[1].after), 0.11, "the next group is counted down")
	t.check(d.strip_rows().any(func(r: Dictionary) -> bool: return absf(float(r["in"]) - d.next_group_in()) < 0.01), "on the strip")
	_run(s, float(groups[1].after) - 1.0)
	t.check(d.parties().size() == 1, "not before its time")
	_run(s, 2.0)
	t.check(d.parties().size() == 2 and banners.has(CubeDirector.FOLLOW_BANNER % int(groups[1].soldiers)), "at its time it comes in and is announced")
	_run(s, float(groups[2].after) - float(groups[1].after) + 3.0)
	t.check(d.parties().size() == 3 and d.next_group_in() < 0.0 and d.marchers().size() == 12, "three groups: 3 inquisitors and 9 soldiers (%d)" % d.marchers().size())
	var three := d.parties()
	three[0].inquisitor.die(&"smite")
	_run(s, 1.0)
	t.check(not d.wave_broken() and three[0].soldiers.all(func(p: Person) -> bool: return three[0]._role_of(p) != CubeParty.Role.RETREAT), "one inquisitor dead: his soldiers fight on")
	three[1].inquisitor.die(&"smite")
	three[2].inquisitor.die(&"smite")
	_run(s, 1.0)
	t.check(d.wave_broken() and d.marchers().all(func(p: Person) -> bool: return p.goal() == d.nearest_entrance(p.ground_pos) or _near(p.ground_pos, d.maze.entrance_spawns())), "the last one dead: every soldier walks out")
	t.check(d.phase == CubeDirector.Phase.FIGHT, "the Fight lasts until they are gone")
	var out := _until(s, 200.0, func() -> bool: return d.phase == CubeDirector.Phase.PLAN)
	t.check(out >= 0.0 and out <= d.chamber.rout_seconds and d.party() == null and d.parties_sent == 1 and banners.has(CubeDirector.BROKEN_BANNER), "the rest rout and the Plan is back within rout_seconds: no straggler buys free growth (%.1f s)" % out)
	CD._done(s)
	# A wave from both sides: the Plan says so and marks both entrances.
	s = CD._world()
	d = s.d
	d.parties_sent = 2
	t.check(d.next_entrances() == [0, 1] and d.next_line() == CubeDirector.NEXT_LINE % [3, 9, "WEST AND EAST"], "both sides are announced (%s)" % d.next_line())
	t.check(d.tags().filter(func(g: MapTag) -> bool: return g.label == CubeDirector.TAG_NEXT).size() == 2, "and both entrances are tagged NEXT")
	d.begin()
	_run(s, 16.0)
	t.check(d.parties().size() == 2 and d.parties()[1].inquisitor.ground_pos.distance_to(d.maze.entrance_spawns()[1]) < 4.0, "the second group comes in from the east")
	# A whole group dead at one blow still counts: the wave breaks when the others' inquisitors fall.
	_run(s, 15.0)
	var last := d.parties()
	for g in last:
		for p in g.members():
			if g != last[0] or p == g.inquisitor:
				p.die(&"smite")
	_run(s, 0.3)
	t.check(d.wave_broken(), "groups wiped out at one blow break the wave too")
	CD._done(s)
	# The first group wiped out at the door: no waiting, the next one comes at once.
	s = CD._world()
	d = s.d
	d.begin()
	_run(s, 3.0)
	for p in d.party().members():
		p.die(&"smite")
	_run(s, 1.0)
	t.check(d.parties().size() == 1 and d.parties()[0].group == 1 and d.phase == CubeDirector.Phase.FIGHT, "an empty maze calls the next group in at once")
	CD._done(s)


## A frightened inquisitor runs along the walk grid to the nearest entrance, never closer to the tree by road, and leaves alive; his soldiers
## retreat, leave, and the party is ended.
static func _fled(t) -> void:
	for how in ["panic", "flee"]:
		var s := _lone()
		var d: CubeDirector = s.d
		d.begin()
		var party := d.party()
		_run(s, 3.0)
		var inq := party.inquisitor
		var start := _until(s, 30.0, func() -> bool: return d._road(inq.ground_pos, d.maze.entrance_spawns()[0]) > 12.0)
		inq.fearless_left = 0.0
		var exit := d.nearest_entrance(inq.ground_pos)
		t.check(exit != Vector2.INF and crowd_flee_ok(d, inq), "%s: the flee rule answers with a road point toward the nearest entrance" % how)
		var tree_road := [d._road(inq.ground_pos, d.maze.tree_at())]
		var closer := [false]
		var track := func() -> void:
			if is_instance_valid(inq) and inq.is_alive():
				var r := d._road(inq.ground_pos, d.maze.tree_at())
				if r >= 0.0 and r < tree_road[0] - 0.8:
					closer[0] = true
				tree_road[0] = maxf(tree_road[0], r)
		if how == "panic":
			inq.panic(inq.ground_pos + Vector2(1.0, 0.0), 30.0, &"smite", false)
			# A fright is one run of FLEE_RUN, then it wears off; a danger that stays keeps him running (the test scares him again).
			_until(s, 200.0, func() -> bool:
				track.call()
				if is_instance_valid(inq) and inq.is_alive() and inq.mind != Person.Mind.PANIC and not party.fled():
					inq.panic(inq.ground_pos + Vector2(1.0, 0.0), 30.0, &"smite", false)
				return party.fled())
		else:
			inq.flee()
			_until(s, 200.0, func() -> bool:
				track.call()
				return party.fled())
		t.check(party.fled() and not closer[0], "%s: he ran out by the road, never closer to the tree" % how)
		t.check(not party.inquisitor_here() and (inq == null or not is_instance_valid(inq) or inq.is_alive()) and not d.lit(), "%s: and left alive" % how)
		var t_end := _until(s, 200.0, func() -> bool: return d.phase == CubeDirector.Phase.PLAN)
		t.check(t_end >= 0.0 and d.party() == null and d.holds_time(), "%s: the soldiers retreat and the party is ended (%.0f s)" % [how, t_end])
		CD._done(s)


static func crowd_flee_ok(d: CubeDirector, p: Person) -> bool:
	var q := d.crowd.flee_point(p, p.ground_pos + Vector2(1, 0))
	var exit := d.nearest_entrance(p.ground_pos)
	return q != p.ground_pos and d._road(q, exit) < d._road(p.ground_pos, exit) and d._grid.walkable(q)


## The flee rule is the one authority: with the west way out sealed, the nearest road out runs by the court (toward the tree), and a frightened
## inquisitor in the FLEE mind never gets closer to the tree by road; he holds or leaves by a road that does not.
static func _bent(t) -> void:
	var s := _lone()
	var d: CubeDirector = s.d
	var grid: WalkGrid = s.grid
	d.begin()
	var party := d.party()
	_run(s, 3.0)
	var inq := party.inquisitor
	_until(s, 80.0, func() -> bool: return d._road(inq.ground_pos, d.maze.entrance_spawns()[0]) > 25.0)
	inq.fearless_left = 0.0
	var base := d._road(inq.ground_pos, d.maze.tree_at())
	var nearest := d.nearest_entrance(inq.ground_pos)
	var q: Vector2 = d.crowd.flee_point(inq, inq.ground_pos + Vector2(1, 0))
	t.check(q == inq.ground_pos or d._road(q, d.maze.tree_at()) >= base - 0.01, "the rule never answers a point closer to the tree by road")
	# Seal the first corridor behind him, so the west entrance has no road and the east one runs by the court.
	_seal(grid, Rect2(d.maze.entrance_spawns()[0] + Vector2(7.0, -2.0), Vector2(4.0, 4.0)), true)
	var east := d.nearest_entrance(inq.ground_pos)
	t.check(east == d.maze.entrance_spawns()[1] or east == Vector2.INF, "west is shut: the nearest road out is east (%s)" % [east])
	var lowest := [base]
	inq.flee()
	_run(s, 40.0, func() -> void:
		if is_instance_valid(inq) and inq.is_alive():
			lowest[0] = minf(lowest[0], d._road(inq.ground_pos, d.maze.tree_at())))
	t.check(lowest[0] >= base - 0.8, "FLEE with a bent road: never closer to the tree by road (%.1f -> %.1f)" % [base, lowest[0]])
	CD._done(s)
	if nearest == Vector2.INF:
		t.check(false, "he had a road out before the seal")


## The stay: every road out goes closer to the tree, so the rule answers where he stands, and a frightened inquisitor's road to the tree never drops.
static func _stay(t) -> void:
	var s := _lone()
	var d: CubeDirector = s.d
	d.begin()
	var party := d.party()
	_run(s, 3.0)
	var inq := party.inquisitor
	_until(s, 80.0, func() -> bool: return d._road(inq.ground_pos, d.maze.entrance_spawns()[0]) > 25.0)
	inq.fearless_left = 0.0
	_seal(s.grid, Rect2(d.maze.entrance_spawns()[0] + Vector2(7.0, -2.0), Vector2(4.0, 4.0)), true)
	var base := d._road(inq.ground_pos, d.maze.tree_at())
	var q: Vector2 = d.crowd.flee_point(inq, inq.ground_pos + Vector2(1, 0))
	t.check(q == inq.ground_pos, "every road out goes closer: the rule answers where he stands (%s)" % [q])
	var lowest := [base]
	var frightened := [0.0]
	inq.panic(inq.ground_pos + Vector2(1.0, 0.0), 30.0, &"smite", false)
	var seen := _until(s, 10.0, func() -> bool:
		if is_instance_valid(inq) and inq.is_alive() and (inq.mind == Person.Mind.PANIC or inq.mind == Person.Mind.FLEE):
			frightened[0] += DT
			lowest[0] = minf(lowest[0], d._road(inq.ground_pos, d.maze.tree_at()))
		elif is_instance_valid(inq) and inq.is_alive():
			# A fright with nowhere to run wears off at once: scare him again, as a danger that stays would.
			inq.panic(inq.ground_pos + Vector2(1.0, 0.0), 30.0, &"smite", false)
		return false)
	t.check(seen < 0.0 and frightened[0] >= 2.0, "he was frightened (PANIC or FLEE) for %.1f of the 10 s, so the next check is not vacuous" % frightened[0])
	t.check(lowest[0] >= base - 0.8, "frightened for 10 s he never gets closer to the tree by road (%.1f -> %.1f)" % [base, lowest[0]])
	CD._done(s)


## Soldiers do not panic: a cast's fright and a fear beside them leave them marching, then fighting.
static func _soldiers_steady(t) -> void:
	var s := _lone()
	var d: CubeDirector = s.d
	d.begin()
	var party := d.party()
	_run(s, 5.0)
	for p in party.soldiers:
		p.panic(p.ground_pos + Vector2(0.8, 0.0), 6.0, &"smite", true)
	_run(s, 2.0)
	t.check(party.soldiers.all(func(p: Person) -> bool: return p.mind == Person.Mind.POST or p.mind == Person.Mind.FIGHT) and party.soldiers.size() == 4 - 1,
		"a cast's fright leaves the soldiers marching: %s" % [party.soldiers.map(func(p: Person) -> int: return p.mind)])
	var before := party.soldiers.map(func(p: Person) -> Vector2: return p.ground_pos)
	_run(s, 4.0)
	var moved := 0.0
	for i in before.size():
		moved = maxf(moved, before[i].distance_to(party.soldiers[i].ground_pos))
	t.check(moved > 2.0, "and they go on (%.1f)" % moved)
	var inq := party.inquisitor
	t.check(party.soldiers.all(func(p: Person) -> bool: return p.mind != Person.Mind.PANIC and p.mind != Person.Mind.FLEE) and inq.is_alive(), "no soldier in PANIC or FLEE")
	CD._done(s)


## Fright that wears off before an entrance: he marches again.
static func _calm_resumes(t) -> void:
	var s := _lone()
	var d: CubeDirector = s.d
	d.begin()
	var party := d.party()
	_run(s, 3.0)
	var inq := party.inquisitor
	_until(s, 60.0, func() -> bool: return d._road(inq.ground_pos, d.maze.entrance_spawns()[0]) > 14.0)
	var stone := d.maze.stone_at()
	var before := d._road(inq.ground_pos, stone)
	inq.fearless_left = 0.0
	inq.panic(inq.ground_pos + Vector2(0.5, 0.0), 1.0, &"smite", false)
	_run(s, 1.0)
	t.check(inq.mind == Person.Mind.PANIC, "the fright took him")
	var calm := _until(s, 40.0, func() -> bool: return inq.mind == Person.Mind.DUTY)
	t.check(calm >= 0.0 and not party.fled() and party.inquisitor_here(), "calm again before an entrance: he is still here (%.0f s)" % calm)
	var after0 := d._road(inq.ground_pos, stone)
	_run(s, 30.0)
	t.check(party.inquisitor_here() and d._road(inq.ground_pos, stone) < after0 - 5.0 and inq.mind == Person.Mind.DUTY, "and he marches again (%.1f -> %.1f, was %.1f)" % [after0, d._road(inq.ground_pos, stone), before])
	CD._done(s)


## After party 4 is ended, party 5 is party 1's shape (3 soldiers, west).
static func _repeat(t) -> void:
	var s := _lone()
	var d: CubeDirector = s.d
	d.parties_sent = 4
	d.begin()
	_run(s, 3.0)
	t.check(d.parties_sent == 5 and d.party().members().size() == 4 and d.party().members().all(func(p: Person) -> bool: return p.ground_pos.distance_to(d.maze.entrance_spawns()[0]) < 3.0), "party 5 is party 1's shape")
	t.check((s.banners as Array[String]).has(CubeDirector.PARTY_BANNER % [5, 3]), "its banner")
	CD._done(s)


## The player does nothing at all (presses Begin each time the Plan returns, casts nothing, moves no gate): the tree does not ripen.
static func _none_loses(t) -> void:
	var s := CD._world()
	var d: CubeDirector = s.d
	var rules: Rules = s.rules
	var best: Array = []
	var best_sum := -1
	for set: Array in d.maze.legal_sets(d.chamber.stones):
		var sum := 0
		for n in d.maze.steps_with(set):
			sum += n
		if sum > best_sum:
			best_sum = sum
			best = set
	for i in best:
		d.toggle_gate(i)
	var lit_at := [-1.0]
	var lit_growth := [-1.0]
	var starts := [0]
	var clock := 0.0
	d.begin()
	starts[0] += 1
	while not rules.finished and clock < 900.0:
		rules.advance(DT)
		(s.crowd as Crowd).step_people(DT)
		clock += DT
		if d.lit() and lit_at[0] < 0.0:
			lit_at[0] = clock
			lit_growth[0] = d.growth.value
		if d.phase == CubeDirector.Phase.PLAN and not rules.finished:
			d.begin()
			starts[0] += 1
	t.check(lit_at[0] >= 0.0 and lit_growth[0] < 100.0, "the first inquisitor lights the stone while the tree is at %.1f%%" % lit_growth[0])
	t.check(rules.finished and not rules.won and d.phase == CubeDirector.Phase.LOST, "doing nothing loses (%d parties, tree %.0f%%, %.0f s)" % [starts[0], d.growth.value, clock])
	CD._done(s)


## A member with no road to where he goes leaves within stuck_seconds + 1 s: walking out when an entrance has a road, gone when it has none.
static func _stuck(t) -> void:
	var s := _lone()
	var d: CubeDirector = s.d
	d.begin()
	var party := d.party()
	_run(s, 3.5)
	var grid: WalkGrid = s.grid
	var limit := d.chamber.stuck_seconds + 1.0
	# He reaches nothing: a pocket walled in on every side (thick enough that no snap finds a way out).
	var victim: Person = party.soldiers[2]
	var at := d.maze.entrance_spawns()[0] + Vector2(0.0, 6.0)
	grid.stamp(Rect2(at - Vector2.ONE * 7.0, Vector2.ONE * 14.0), true)
	grid.stamp(Rect2(at - Vector2.ONE * 0.6, Vector2.ONE * 1.2), false)
	victim.ground_pos = at
	var role := party._role_of(victim)
	var gone := _until(s, limit + 2.0, func() -> bool: return not party.members().has(victim))
	t.check(gone >= 0.0 and gone <= limit, "a member who reaches nothing leaves within stuck_seconds + 1 s (%.1f s)" % gone)
	t.check(party.inquisitor_here() and party.members().size() == 3, "the rest of the party goes on")
	# Another has a road out but none to his place: he walks out.
	var walker: Person = party.soldiers[1]
	var ring_at: Vector2 = party._spot(walker)
	var closed := Rect2(ring_at - Vector2.ONE * 3.0, Vector2.ONE * 6.0)
	var cells := _seal(grid, closed, true)
	var out := _until(s, limit, func() -> bool: return party._role_of(walker) == CubeParty.Role.RETREAT)
	t.check(out >= 0.0 and out <= limit and walker.goal() == d.nearest_entrance(walker.ground_pos), "one with a road out but none to his place heads for the nearest entrance (%.1f s)" % out)
	_seal(grid, closed, false, cells)
	# The party still ends.
	party.inquisitor.die(&"smite")
	var t_end := _until(s, 200.0, func() -> bool: return d.phase == CubeDirector.Phase.PLAN)
	t.check(t_end >= 0.0 and d.party() == null, "and the party still ends (%.0f s)" % t_end)
	CD._done(s)


## A temporary stamp across the route stops the march; unstamped, every member moves again within 1 s.
static func _sealed(t) -> void:
	var s := _lone()
	var d: CubeDirector = s.d
	var grid: WalkGrid = s.grid
	d.begin()
	var party := d.party()
	_run(s, 3.2)
	# Across the first corridor, just inside the maze: the only way in.
	var at := d.maze.entrance_spawns()[0] + Vector2(7.0, 0.0)
	var cells := _seal(grid, Rect2(at - Vector2.ONE * 2.0, Vector2.ONE * 4.0), true)
	t.check(not cells.is_empty(), "the stamp closes some cells of the route")
	_run(s, 3.0)
	var held := _spots(party)
	_run(s, 3.0)
	var still := _spots(party)
	var moved := 0.0
	for i in held.size():
		moved = maxf(moved, held[i].distance_to(still[i]))
	t.check(moved < 0.6 and party.members().size() == 4, "sealed, the march stops (moved %.2f)" % moved)
	_seal(grid, Rect2(), false, cells)
	_run(s, 1.0)
	var free := _spots(party)
	var every := true
	for i in still.size():
		every = every and still[i].distance_to(free[i]) > 0.3
	t.check(every, "unstamped, every member moves again within 1 s")
	CD._done(s)


## A night whose waves are their first group alone, so one party's march is not disturbed by the next (CubeDirector.lone).
static func _lone() -> Dictionary:
	var s := CD._world()
	(s.d as CubeDirector).lone = true
	return s


# --- helpers ---------------------------------------------------------------------------------------------------------------------

static func _run(s: Dictionary, seconds: float, each := Callable()) -> void:
	var rules: Rules = s.rules
	var crowd: Crowd = s.crowd
	var n := int(roundf(seconds / DT)) if seconds >= 1.0 else int(roundf(seconds / 0.05))
	var dt := seconds / float(n) if n > 0 else DT
	for i in n:
		if rules.finished:
			return
		rules.advance(dt)
		crowd.step_people(dt)
		if each.is_valid():
			each.call()


## Runs until `cond` holds (checked each step) or `limit` seconds pass; the seconds it took, or -1 when it did not hold.
static func _until(s: Dictionary, limit: float, cond: Callable) -> float:
	var rules: Rules = s.rules
	var crowd: Crowd = s.crowd
	var clock := 0.0
	while clock < limit:
		if cond.call():
			return clock
		rules.advance(DT)
		crowd.step_people(DT)
		clock += DT
	return clock if cond.call() else -1.0


static func _spots(party: CubeParty) -> Array:
	return party.members().map(func(p: Person) -> Vector2: return p.ground_pos)


static func _near(at: Vector2, list: Array[Vector2]) -> bool:
	return list.any(func(v: Vector2) -> bool: return at.distance_to(v) < 1.0)


static func _on_duty(crowd: Crowd, p: Person) -> bool:
	return crowd.guard_jobs != null and crowd.guard_jobs.kind_of(p) != null and crowd.guard_jobs.kind_of(p) != -1 and p.on_guard_job


static func _at_gate(d: CubeDirector, party: CubeParty) -> int:
	var gate := d.maze.believer_gates()[d.believers.open_gate]
	return party.soldiers.filter(func(p: Person) -> bool: return p.is_alive() and p.ground_pos.distance_to(gate) < 4.5).size()


static func _on_ring(d: CubeDirector, party: CubeParty) -> int:
	return party.soldiers.filter(func(p: Person) -> bool: return p.is_alive() and p.ground_pos.distance_to(d.maze.tree_at()) < 5.0).size()


## Closes (or reopens) each walkable cell of `rect` one stamp at a time, the way a power's wall does; returns the cells closed.
static func _seal(grid: WalkGrid, rect: Rect2, on: bool, cells: Array = []) -> Array:
	if on:
		var out: Array = []
		var c0 := grid.world_to_id(rect.position)
		var c1 := grid.world_to_id(rect.end)
		for y in range(c0.y, c1.y + 1):
			for x in range(c0.x, c1.x + 1):
				var c := grid.id_to_world(Vector2i(x, y))
				if rect.has_point(c) and grid.walkable(c):
					out.append(c)
		for c: Vector2 in out:
			grid.stamp(Rect2(c - Vector2.ONE * 0.05, Vector2.ONE * 0.1), true)
		return out
	for c: Vector2 in cells:
		grid.stamp(Rect2(c - Vector2.ONE * 0.05, Vector2.ONE * 0.1), false)
	return []


## The members' spots after `seconds` of a fresh night (for the no-luck check).
static func _positions_after(seconds: float) -> Array:
	var s := _lone()
	var d: CubeDirector = s.d
	d.begin()
	_run(s, seconds)
	var out := []
	for p in d.party().members():
		out.append([snappedf(p.ground_pos.x, 0.0001), snappedf(p.ground_pos.y, 0.0001), p.pace])
	CD._done(s)
	return out


## How far `at` stands inside the deepest maze wall that holds it (0 when in none).
static func _depth(d: CubeDirector, at: Vector2) -> float:
	var deepest := 0.0
	for w: Rect2 in d.maze.walls():
		if w.has_point(at):
			deepest = maxf(deepest, minf(minf(at.x - w.position.x, w.end.x - at.x), minf(at.y - w.position.y, w.end.y - at.y)))
	return deepest


## Never in a wall (§4): all four party shapes (3 west, 4 east, 4 west, 5 east) march in, stand the ring and block the gate, with a gate raised;
## checked every step, no member is ever more than 0.25 inside a wall.
static func _in_the_walls(t) -> void:
	for n in 4:
		var s := CD._world()
		var d: CubeDirector = s.d
		d.toggle_gate(3)
		d.toggle_gate(0)
		d.parties_sent = n
		d.begin()
		var worst := [0.0, Vector2.ZERO]
		var watch := func() -> void:
			if d.party() == null:
				return
			for p in d.party().members():
				var depth := _depth(d, p.ground_pos)
				if depth > worst[0]:
					worst[0] = depth
					worst[1] = p.ground_pos
		_run(s, 260.0, watch)
		t.check(worst[0] <= 0.25, "party %d (%d soldiers, entrance %d): nobody more than 0.25 inside a wall (worst %.2f at %s)" % [
			n + 1, int(d.chamber.party_at(n).soldiers), int(d.chamber.party_at(n).entrance), worst[0], worst[1]])
		CD._done(s)


## Mind Whisper's attack order (Person.whisper_fight) is a FIGHT mind the party must not take back at its next look; a fight that is no order still is.
static func _ordered_fight(t) -> void:
	var s := _lone()
	var d: CubeDirector = s.d
	d.begin()
	var party := d.party()
	_run(s, 3.0)
	var inq := party.inquisitor
	var ordered: Person = party.soldiers[0]
	var plain: Person = party.soldiers[1]
	t.check(ordered.whisper_fight(inq, 20.0, Person.SOLDIER_BLOW), "the whisper's attack order takes")
	plain.fight(inq, 20.0, Person.SOLDIER_BLOW, Person.FightRule.TARGET_ONLY)
	_run(s, 1.0)
	t.check(ordered.mind == Person.Mind.FIGHT and ordered.fight_target == inq, "the ordered soldier keeps his fight across the party's looks (%s)" % [ordered.mind])
	t.check(plain.mind != Person.Mind.FIGHT or plain.fight_target != inq, "an unordered fight is still taken back (%s)" % [plain.mind])
	CD._done(s)
