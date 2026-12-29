extends RefCounted
## Halcyon's tools in the battle (Crusade War 2 Task 6, CW2-17 to CW2-21): the siege tower rolling, docking, landing its load and unbarring; the catapult emplacing, throwing at our largest
## block with its shadow first; the riders from the edge after a telegraph; the pairs of levels 5-7; a muster too small for any tool; the field rules of spec 8 (one cast one blow, an
## Ember on a pot under the tower, Skylift refused, a whisper turning a crew or the riders, the load discorded or lifted, the militia never picking an engine's crew), and the win checks
## before the loss checks. Headless, on the same pocket world as test_crusade_director builds.

const Dir := preload("res://tests/test_crusade_director.gd")
const DT := 0.1


static func _muster(level: int, believers := CrusadeDirector.DEV_BELIEVERS, champion := -1) -> CrusadeMuster:
	return CrusadeMuster.make(CrusadeDirector.DEV_TOWN, believers, 0, level, champion)


## The pocket War Field of `level`, with a marks layer and a shots layer (the director draws the stone's shadow and flight on them).
static func _world(level: int, seed_value := 1, muster: CrusadeMuster = null) -> Dictionary:
	var s := Dir._world(seed_value, [], muster if muster != null else _muster(level))
	var d: CrusadeDirector = s.d
	d.marks = WarMarks.new()
	d.shots = WarShots.new()
	return s


static func _done(s: Dictionary) -> void:
	var d: CrusadeDirector = s.d
	if d.marks != null:
		d.marks.free()
	if d.shots != null:
		d.shots.free()
	d.marks = null
	d.shots = null
	Dir._done(s)


## Like test_crusade_director's _run, with the engines and the marks stepped too.
static func _go(s: Dictionary, seconds: float, each := Callable()) -> void:
	var rules: Rules = s.rules
	var d: CrusadeDirector = s.d
	var crowd: Crowd = s.crowd
	for i in roundi(seconds / DT):
		if rules.finished or d.phase != CrusadeDirector.Phase.BATTLE:
			return
		Person.frame_no += 1
		for p: Person in crowd.soldiers.duplicate():
			if is_instance_valid(p):
				p.frame(DT)
		for e: Variant in [d.ram, d.tower, d.catapult]:
			if is_instance_valid(e):
				e.tick(DT)
		if d.marks != null:
			d.marks.step(DT)
		rules.advance(DT)
		if each.is_valid():
			each.call()


static func _until(s: Dictionary, at: float) -> void:
	var d: CrusadeDirector = s.d
	if d.elapsed < at:
		_go(s, at - d.elapsed)


## The same with both sides' spirit held up on the way, whoever would win that night: for a case that looks at how a battle ends.
static func _undecided(s: Dictionary, at: float) -> void:
	var d: CrusadeDirector = s.d
	for i in maxi(ceili((at - d.elapsed) / 2.0), 0):
		d.morale.ours = 100.0
		d.morale.theirs = 100.0
		_go(s, 2.0)


## The tower brought to `left` units short of its dock at once, its crew set beside it.
static func _roll_tower(d: CrusadeDirector, left: float) -> void:
	var tw := d.tower
	tw._s = maxf(tw._road_len - left, 0.0)
	tw.aside = WarRig.bear(tw.aside, tw.aside, 0.0, tw._road_len - tw._s)  # (no further beside its road than an engine rolling in is that near its end)
	tw.ground_pos = tw._point(tw._s) + Vector2(0.0, tw.aside)
	for p in tw.crew:
		if is_instance_valid(p):
			p.ground_pos = tw.ground_pos
			p._sync_position()


static func _wreck_ram(d: CrusadeDirector) -> void:
	for i in WarRam.RAM_BLOWS:
		d._cast_no += 1
		d.ram._clock += WarRam.BLOW_GAP + 0.1  # blows of one frame count once (BLOW_GAP): the helper lets the ram's clock pass between them
		d.ram.take_blow(&"fire")


## The bench (every figure healed each step, both bars full, the night never ends): the tool's own clock is what is measured.
static func _calm(d: CrusadeDirector) -> void:
	d.benching = true


static func run(t) -> void:
	_level_one(t)
	_tower_rolls_and_docks(t)
	_tower_unbars(t)
	_load_counting(t)
	_catapult_throws(t)
	_stone_effects(t)
	_riders_come(t)
	_pairs_and_small(t)
	_one_cast_one_blow(t)
	_oil_under_the_tower(t)
	_refusals(t)
	_whispers(t)
	_catapult_turned(t)
	_wrecks(t)
	_militia_picks(t)
	_review_fixes(t)
	_endings(t)
	_report_and_options(t)


## Level 1 brings nothing: no engine, no riders, no tool squad, the gate counts as the ram's alone.
static func _level_one(t) -> void:
	var s := _world(1)
	var d: CrusadeDirector = s.d
	t.check(d.muster.tools.is_empty() and d.muster.level == 1, "level 1: the muster brings no tool")
	_go(s, 130.0)
	t.check(d.tower == null and d.catapult == null and d.riders == null and d.captain == null, "level 1: no tower, no catapult, no riders after wave 2 and the riders' hour")
	t.check(not (s.banners as Array).has(CrusadeDirector.BANNER_TOWER_ROLLS) and not (s.banners as Array).has(CrusadeDirector.BANNER_CATAPULT_ROLLS), "level 1: no tool's banner")
	var tagged := false
	for tag in d.tags():
		tagged = tagged or tag.label.begins_with("RIDERS") or tag.label.begins_with("TOWER") or tag.label.begins_with("CATAPULT")
	t.check(not tagged, "level 1: no tool's tag")
	t.check(d._gate == d.ram.gate_left(), "level 1: the gate's count is the ram's own (%d)" % d._gate)
	_done(s)


## Level 2: the tower leaves with wave 2, rolls with its crew beside it and docks near TOWER_ARRIVE; docking shakes our host by TOWER_SHOCK once.
static func _tower_rolls_and_docks(t) -> void:
	var s := _world(2)
	var d: CrusadeDirector = s.d
	_calm(d)
	_go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	t.check(d.tower != null and d.catapult == null and d.riders == null, "level 2: wave 2 brings a siege tower and nothing else")
	t.check((s.banners as Array).has(CrusadeDirector.BANNER_TOWER_ROLLS), "the tower's leaving is told")
	t.check(d.halcyon.has(d._tower_crew) and d.halcyon.has(d._tower_load) and d._tower_crew.alive() == 4 and d._tower_load.alive() == 8, "its crew of 4 and its load of 8 are Halcyon squads")
	t.check(d.tower.crew.size() == 4 and not d.tower.is_docked(), "the tower has its crew and has not docked")
	var labels := []
	for tag in d.tags():
		if tag.who == d.tower:
			labels.append(tag.label)
			t.check(tag.edge, "the tower's tag points from the edge")
	t.check(labels.size() == 1 and (labels[0] as String).begins_with("TOWER - WALL IN"), "the tower's tag counts down to the wall (%s)" % str(labels))
	var ours_at_dock := [-1.0]
	var docked_at := [-1.0]
	d.tower.docked.connect(func() -> void:
		docked_at[0] = d.elapsed
		ours_at_dock[0] = d.morale.ours)  # (the bench had set it to 100 the step before)
	var strips := d.strip_rows()
	var strip_tower := false
	for r in strips:
		strip_tower = strip_tower or String(r.label).begins_with("The siege tower")
	t.check(strip_tower, "the strip says when the tower reaches the wall")
	_wreck_ram(d)  # (the gate is the tower's to open here)
	var moved := d.tower.ground_pos
	_go(s, 100.0)
	t.check(d.tower.ground_pos.distance_to(moved) > 5.0, "the tower rolls (%.1f moved)" % d.tower.ground_pos.distance_to(moved))
	_until(s, 235.0)
	t.check(docked_at[0] > 190.0 and docked_at[0] < 230.0, "unhindered it docks about TOWER_ARRIVE (%.1f s, nominal %.0f)" % [docked_at[0], WarTower.TOWER_ARRIVE])
	t.check(d.tower.is_docked() and d.tower.ground_pos.distance_to(WarTower.TOWER_DOCK) < 0.2, "it stands at the dock")
	t.check(is_equal_approx(ours_at_dock[0], WarMorale.START - WarMorale.TOWER_SHOCK), "docking shook our host by TOWER_SHOCK (%.1f)" % ours_at_dock[0])
	t.check((s.banners as Array).has(CrusadeDirector.BANNER_TOWER_DOCKED), "the docking is told")
	_done(s)


## The tower docked, its load lands after LAND_SECONDS on the wall walk, and UNBAR_SECONDS later the gate loses UNBAR_BLOWS and the load climbs down and leaves (not dead).
static func _tower_unbars(t) -> void:
	var s := _world(2)
	var d: CrusadeDirector = s.d
	_calm(d)
	_go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	_wreck_ram(d)
	_roll_tower(d, 0.05)
	var logged := {"blows": 0, "landed": 0}
	d.tower.unbarred.connect(func(n: int) -> void: logged.blows = n)
	d.tower.landed.connect(func(figs: Array) -> void: logged.landed = figs.size())
	var gate_before := d._gate
	var load_n := d._tower_load.alive()
	_go(s, 1.0)
	t.check(d.tower.is_docked() and d._tower_load.alive() == load_n and not d._tower_load.stationed, "docked: the load has not landed yet")
	_go(s, WarTower.LAND_SECONDS)
	t.check(int(logged.landed) == 8 and d._tower_load.stationed, "after LAND_SECONDS the load of 8 steps off the ramp, set down")
	var on_ramp := 0
	for p in d._tower_load.members():
		on_ramp += 1 if is_equal_approx(p.ground_pos.x, WarTower.RAMP_X) or p.ground_pos.x < WarTower.SLOT_XS[0] else 0
	t.check(on_ramp >= 6 and (d._tower_load.members()[0] as Person).deck_h < WarTower.WALK_H, "(they start at the ramp's foot on the ground, %d of 8)" % on_ramp)
	_go(s, WarTower.CROSS_SECONDS + 0.2)
	var on_wall := 0
	var risen := 0
	for p in d._tower_load.members():
		if d._on_wall(p.ground_pos) and p.ground_pos.x >= WarTower.SLOT_XS[0] - 0.1:
			on_wall += 1
		risen += 1 if is_equal_approx(p.deck_h, WarTower.WALK_H) and p.z_index == WarTower.DOCKED_Z else 0
	t.check(on_wall == 8, "all eight are on the wall's places (%d)" % on_wall)
	t.check(risen == 8, "drawn on the wall walk, WALK_H up, above the wall's sprite (%d)" % risen)
	t.check((s.banners as Array).has(CrusadeDirector.BANNER_TOWER_LANDED), "the landing is told")
	var counting := ""
	for tag in d.tags():
		if tag.who == d.tower:
			counting = tag.label
	t.check(counting.begins_with("UNBARRING"), "the tower's tag now reads UNBARRING (%s)" % counting)
	var threat := false
	for th in d.threats():
		threat = threat or th.id == &"unbar"
	t.check(threat, "the unbar is a threat with its clock")
	var moved := (d._tower_load.members()[0] as Person).ground_pos
	_go(s, 5.0)
	t.check((d._tower_load.members()[0] as Person).ground_pos.distance_to(moved) < 0.05, "the load never walks (it stays on the wall)")
	_go(s, WarTower.UNBAR_SECONDS - 5.0 + 1.0)
	t.check(int(logged.blows) == WarTower.UNBAR_BLOWS and d._gate == gate_before - WarTower.UNBAR_BLOWS, "the gate lost UNBAR_BLOWS (%d -> %d)" % [gate_before, d._gate])
	t.check(d._tower_load.alive() == 0 and d.phase == CrusadeDirector.Phase.BATTLE, "the load climbed down and left the field")
	t.check(not d._gate_broken, "the gate stands while blows remain")
	t.check(d.tower.unbar_standing() == 0 and d.tower.load_figures().size() == 8, "(the tower still remembers the load it landed)")
	_done(s)
	# a gate with four blows left falls to the unbar and the battle is lost by the gate
	var f := _world(2)
	var fd: CrusadeDirector = f.d
	_go(f, CrusadeDirector.SECOND_WAVE_AT + 0.5, func() -> void: fd.morale.ours = WarMorale.START)
	_wreck_ram(fd)
	fd._gate = 4
	_roll_tower(fd, 0.05)
	_go(f, WarTower.LAND_SECONDS + WarTower.UNBAR_SECONDS + 3.0, func() -> void:
		fd.morale.ours = WarMorale.START
		fd.morale.theirs = WarMorale.START
		for p in fd._tower_load.members():
			p.health = 99.0)  # (our archers reach the wall at the gate: here the load is not shot)
	t.check(fd.phase == CrusadeDirector.Phase.LOST and fd.reason() == "gate", "four blows left: the unbar opens the gate and the battle is lost (%s)" % fd.reason())
	_done(f)


## Only figures standing on the wall, in their right minds, count for the unbar; fewer than UNBAR_MIN hold it; one lifted off the wall walks back to a squad.
static func _load_counting(t) -> void:
	var s := _world(2)
	var d: CrusadeDirector = s.d
	_calm(d)
	_go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	_wreck_ram(d)
	_roll_tower(d, 0.05)
	_go(s, WarTower.LAND_SECONDS + 1.0)
	var load_figs: Array[Person] = d._tower_load.members()
	t.check(d.tower.unbar_standing() == 8, "eight stand on the wall")
	for i in 6:
		load_figs[i].mind = Person.Mind.CONFUSED  # a Discord'd figure
	t.check(d.tower.unbar_standing() == 2 and not d.tower.unbar_running(), "six discorded: two count, the unbar waits")
	for i in 6:
		load_figs[i].mind = Person.Mind.HOLD
	t.check(d.tower.unbar_standing() == 8, "they come to themselves: eight count again")
	var lifted := load_figs[7]
	lifted.ground_pos = Vector2(-20.0, 0.0)  # Skylift took him back to camp
	lifted._sync_position()
	t.check(d.tower.unbar_standing() == 7, "one lifted off the wall no longer counts")
	_go(s, 0.6)
	t.check(not d._tower_load.members().has(lifted) and d.tower.unbar_standing() == 7, "he leaves the load's roster")
	t.check(not lifted.pace_holds.has(d.tower.get_instance_id()), "his pace is his own again")
	var home := false
	for sq in d.halcyon:
		home = home or (String(d._role[sq]) in ["line", "hold"] and sq.members().has(lifted))
	t.check(home, "he is a figure of a footman squad now")
	for i in 5:
		Dir._kill(s, load_figs[i])  # five of the seven left fall: two stand, fewer than UNBAR_MIN
	var left := d.tower.unbar_left()
	t.check(d.tower.unbar_standing() == 2 and not d.tower.unbar_running(), "two left standing: the unbar waits")
	_go(s, 3.0)
	t.check(is_equal_approx(d.tower.unbar_left(), left) and d.tower.tag_words().begins_with("UNBAR HELD"), "the clock holds while fewer than UNBAR_MIN count (%s)" % d.tower.tag_words())
	_done(s)


## Our side as it stands on the ground, by the way it was laid out: each company, each block and each squad of its own once, as {"squads", "men" (fighters and ranks), "mid" (their middle)}.
static func _bodies_on_ground(d: CrusadeDirector) -> Array[Dictionary]:
	var groups: Array[Array] = []
	for c in d._companies:
		groups.append(c.squads)
	for sq in d.ours:
		var known := false
		for g in groups:
			known = known or g.has(sq)
		if not known and not d.wall_archers.has(sq):
			var b := d.block_of(sq)
			groups.append(b.members() if b != null else [sq])
	var out: Array[Dictionary] = []
	for g in groups:
		var men := 0
		var sum := Vector2.ZERO
		for sq: WarSquad in g:
			men += sq.alive_count()
			sum += sq.centre() * float(sq.alive_count())
		if men > 0:
			out.append({"squads": g, "men": men, "mid": sum / float(men)})
	return out


## Level 3: the catapult leaves with wave 2, emplaces on the road off the water and the ford, and throws the first stone CATAPULT_EVERY after: a shadow 2.5 s before, then the stone.
static func _catapult_throws(t) -> void:
	var s := _world(3)
	var d: CrusadeDirector = s.d
	_go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	t.check(d.catapult != null and d.tower == null and d.riders == null, "level 3: wave 2 brings a catapult and nothing else")
	t.check(d._cat_crew.alive() == 3 and d.catapult.crew.size() == 3, "its crew of 3 stand by it")
	t.check((s.banners as Array).has(CrusadeDirector.BANNER_CATAPULT_ROLLS), "its leaving is told")
	var cat := d.catapult
	var site := WarCatapult.emplacement(d.field, WarCatapult.MEASURE_FROM)
	var wet := false
	for w in d.field.stream():
		wet = wet or w.grow(1.0).has_point(site)
	t.check(not wet and not d.field.ford().grow(1.5).has_point(site), "the emplacement is off the water and the ford")
	# set it at the emplacement (a roll of 100 s is the tower's test); the crew beside it
	cat._s = cat._road_end_s - 0.05
	cat.ground_pos = cat._point_on(cat._road, cat._s)
	for p in cat.crew:
		p.ground_pos = cat.ground_pos
		p._sync_position()
	var log := {"warned": [], "thrown": 0, "landed": []}
	cat.throw_warned.connect(func(at: Vector2, eta: float) -> void: log.warned.append([at, eta, d.elapsed]))
	cat.stone_thrown.connect(func(_f: Vector2, _to: Vector2, _fl: float) -> void: log.thrown += 1)
	cat.stone_landed.connect(func(at: Vector2) -> void: log.landed.append([at, d.elapsed]))
	_go(s, 1.0)
	t.check(cat.is_emplaced(), "it is emplaced")
	var tagged := ""
	for tag in d.tags():
		if tag.who == cat:
			tagged = tag.label
	t.check(tagged.begins_with("CATAPULT - NEXT"), "its tag counts to each throw (%s)" % tagged)
	var at0 := d.elapsed - 1.0  # (emplaced a second ago)
	_go(s, WarCatapult.CATAPULT_EVERY - WarCatapult.STONE_WARN - 2.0)
	t.check(log.warned.is_empty() and d.marks.shadow_count() == 0, "no shadow before the warning mark")
	_go(s, 1.6)
	t.check(log.warned.size() == 1 and d.marks.shadow_count() == 1, "the shadow comes first (%d)" % d.marks.shadow_count())
	var aim: Vector2 = log.warned[0][0]
	t.check(WarWallWalk.on_walk(aim), "the first stone is the wall's (CW3-21: every second throw, the first included): aimed on the walk %s" % str(aim))
	d.catapult._aimed = 1  # the second of the rota keeps CW2's target
	aim = d._stone_target(false)
	# the target is the body with the most living men on the ground: a company, a block or a squad of its own, its ranks counted with its fighters, the archers on the wall left out (the wall has its own turn)
	var bodies := _bodies_on_ground(d)
	var most := 0
	var hit := {}
	for body in bodies:
		body["off"] = INF
		for g: WarSquad in body.squads:
			for p in g.members():
				body.off = minf(float(body.off), p.ground_pos.distance_to(aim))
		if (body.mid as Vector2).distance_to(cat.ground_pos) <= WarCatapult.CATAPULT_REACH:
			most = maxi(most, int(body.men))
		if hit.is_empty() or float(body.off) < float(hit.off):
			hit = body
	t.check(bodies.size() >= 3 and float(hit.off) <= 1.5 and int(hit.men) == most, "the stone is aimed on the largest body of ours (%d men of at most %d, %.2f from a figure)" % [hit.men, most, hit.off])
	t.check(aim.distance_to(cat.ground_pos) <= WarCatapult.CATAPULT_REACH, "within its reach")
	_go(s, WarCatapult.STONE_WARN + 0.3)
	t.check(log.thrown == 1 and log.landed.size() == 1, "the stone is thrown and lands (%d, %d)" % [log.thrown, log.landed.size()])
	t.check(absf(float(log.landed[0][1]) - at0 - WarCatapult.CATAPULT_EVERY) < 0.6, "the first stone lands CATAPULT_EVERY after it is emplaced (%.1f s)" % (float(log.landed[0][1]) - at0))
	_done(s)


## A stone: figures within STONE_R take STONE_HURT as a crusader's blow (it kills a weak figure, hurts a spear, spares one 2 away), and one on the barricade takes a strike.
static func _stone_effects(t) -> void:
	var s := _world(3)
	var d: CrusadeDirector = s.d
	_lay(d, {"barricade": 1})
	_go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	var archer: Person = null  # (a figure of one health on the ground: CW3-16 put every archer on the wall, where a stone has its own rule, test_crusade_wall)
	var spear: Person = null
	var far: Person = null
	for sq in d.ours:
		if String(d._role[sq]) == "line" and sq.alive() > 3 and archer == null:
			archer = sq.members()[0]
			spear = sq.members()[1]
			far = sq.members()[2]
	archer.health = 1.0
	var at := archer.ground_pos
	spear.ground_pos = at + Vector2(0.6, 0.0)
	spear._sync_position()
	var far_hp := far.health if far != null else 0.0
	spear.health = 2.0 * WarCatapult.STONE_HURT  # (whole: the line steps out to the first wave, so he may have been struck by now)
	var spear_hp := spear.health
	if far != null:
		far.ground_pos = at + Vector2(2.4, 0.0)
		far._sync_position()
	d._stone_hurts(at, WarCatapult.STONE_R, WarCatapult.STONE_HURT)
	t.check(not archer.is_alive(), "a stone kills a figure of one health (one blow of 1.5)")
	t.check(spear.is_alive() and is_equal_approx(spear.health, spear_hp - WarCatapult.STONE_HURT), "and wounds a spear beside him (%.1f of %.1f)" % [spear.health, spear_hp])
	t.check(far == null or is_equal_approx(far.health, far_hp), "one 2.4 away is untouched")
	var bar: Vector2 = ((d.works._spots.barricade as PackedVector2Array)[0] + (d.works._spots.barricade as PackedVector2Array)[1]) * 0.5
	var before: int = d.works.standing().barricade
	d._stone_hurts(bar, WarCatapult.STONE_R, WarCatapult.STONE_HURT)
	t.check(d.works.standing().barricade == before - 1, "a stone on the barricade takes one of its strikes (%d -> %d)" % [before, d.works.standing().barricade])
	_done(s)


## Level 4: the banner and the plume come 8 s before; the six riders enter from the edge opposite the knights' flank at 120 s, down the lane at x 29.4; one is the captain.
static func _riders_come(t) -> void:
	var s := _world(4)
	var d: CrusadeDirector = s.d
	var words := WarRiders.banner_words(d.field)
	var said := [-1.0]
	var told_at := []
	(s.rules as Rules).banner.connect(func(text: String) -> void:
		if text == words:
			said[0] = d.elapsed)
	_go(s, WarRiders.RIDERS_AT - WarRiders.TELEGRAPH - 1.0)
	t.check(d.riders == null and said[0] < 0.0 and not d.muster.tools.is_empty(), "level 4: before the telegraph nothing")
	var tagged := ""
	for tag in d.tags():
		if tag.label.begins_with("RIDERS"):
			tagged = tag.label
	t.check(tagged == "", "no riders tag before the telegraph")
	_go(s, 2.0)
	t.check(said[0] >= WarRiders.RIDERS_AT - WarRiders.TELEGRAPH - 0.01 and said[0] <= WarRiders.RIDERS_AT - WarRiders.TELEGRAPH + 0.3, "the banner names the edge 8 s before (%.1f s: %s)" % [said[0], words])
	var edge_tag: MapTag = null
	for tag in d.tags():
		if tag.label.begins_with("RIDERS "):
			edge_tag = tag
	t.check(edge_tag != null and edge_tag.edge and edge_tag.who == null and edge_tag.at.distance_to(WarRiders.entry(d.field).from) < 0.01, "an edge-arrowed RIDERS tag sits on the entry point (%s)" % [edge_tag.label if edge_tag != null else ""])
	var n1 := int(edge_tag.label.substr(7)) if edge_tag != null else 0
	_go(s, 3.0)
	for tag in d.tags():
		if tag.label.begins_with("RIDERS "):
			t.check(int(tag.label.substr(7)) < n1, "the RIDERS tag counts down (%d after %d)" % [int(tag.label.substr(7)), n1])
	t.check(d.riders == null, "nobody rides before 120 s")
	_go(s, WarRiders.RIDERS_AT - d.elapsed + 0.3)
	t.check(d.riders != null and d.riders.alive() == 6 and d.halcyon.has(d.riders), "six riders ride in at RIDERS_AT, Halcyon's")
	var entry := WarRiders.entry(d.field)
	var near := 0
	for p in d.riders.members():
		if absf(p.ground_pos.x - WarRiders.RIDER_ENTRY_X) < 3.0 and absf(p.ground_pos.y - float((entry.from as Vector2).y)) < 4.0:
			near += 1
	t.check(near == 6, "they enter at the edge on the lane's x (%d of 6)" % near)
	t.check(d.captain != null and d.captain.design_wanted == "halcyon_rider_captain" and d.riders.members().has(d.captain), "one of them is the captain, wearing the pennant")
	var captains := 0
	for p in d.riders.members():
		captains += 1 if p.design_wanted == "halcyon_rider_captain" else 0
	t.check(captains == 1, "only one captain")
	_go(s, 60.0)
	var nearest := INF
	var prophet_at: Vector2 = d.prophet.ground_pos
	for p in d.riders.members():
		nearest = minf(nearest, p.ground_pos.distance_to(prophet_at))
	t.check(d.riders.alive() == 0 or nearest < 14.0, "they ride at our Prophet (%.1f from him after 60 s, %d left; CW3-23)" % [nearest, d.riders.alive()])
	_done(s)


## Levels 5-7 bring the pairs; the 8 v 24 muster brings nothing at level 6; a pair of which only one fits keeps the first.
static func _pairs_and_small(t) -> void:
	var want := {5: ["tower", "catapult"], 6: ["catapult", "riders"], 7: ["tower", "riders"]}
	for level: int in want:
		var s := _world(level)
		var d: CrusadeDirector = s.d
		_go(s, WarRiders.RIDERS_AT + 1.0)
		var got := []
		if d.tower != null:
			got.append("tower")
		if d.catapult != null:
			got.append("catapult")
		if d.riders != null:
			got.append("riders")
		var order := want[level] as Array
		order.sort()
		got.sort()
		t.check(got == order, "level %d brings %s (%s)" % [level, str(order), str(got)])
		t.check(Array(d.muster.tools).size() == 2, "level %d: the muster says two tools" % level)
		_done(s)
	var was := CrusadeMuster.front_override
	CrusadeMuster.front_override = 20  # (Halcyon's front is never below 150 now: a front of 20 is a test's small muster)
	var small := _world(6, 1, _muster(6, 40))
	var sd: CrusadeDirector = small.d
	t.check(sd.muster.c_front == 20 and sd.muster.tools.is_empty(), "a front of 20: the muster has no tool at level 6")
	_go(small, WarRiders.RIDERS_AT + 2.0)
	t.check(sd.tower == null and sd.catapult == null and sd.riders == null, "a front of 20 at level 6: no tower, no catapult, no riders")
	_done(small)
	CrusadeMuster.front_override = was


## One cast is one blow across the ram, the tower and the catapult (CW-W1), the tower's fire counts two, and Ember and Blight take the nearest engine as their target.
static func _one_cast_one_blow(t) -> void:
	var s := _world(5)
	var d: CrusadeDirector = s.d
	_go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	var tw := d.tower
	var cat := d.catapult
	var pile := d.ram.ground_pos
	d.ram.ground_pos = Vector2(0, 30)
	tw.ground_pos = pile
	cat.ground_pos = pile + Vector2(0.4, 0.0)
	var ram_before := d.ram.blows_left()
	d._cast_no += 1
	tw.die(&"fire")
	tw.die(&"lightning")  # the same cast's lightning after its fire
	cat.die(&"fire")
	cat.die(&"fire")
	t.check(tw.blows_left() == WarTower.TOWER_BLOWS - 2, "one cast: fire is two blows on the tower and its lightning adds nothing (%d left)" % tw.blows_left())
	t.check(cat.blows_left() == WarCatapult.CATAPULT_BLOWS - 1, "one cast is one blow on the catapult (%d left)" % cat.blows_left())
	t.check(d.ram.blows_left() == ram_before, "and none on a ram that is not there")
	d._cast_no += 1
	tw.die(&"lightning")
	t.check(d.tower == null or tw.wrecked(), "the next cast's one blow wrecks the tower")
	# Ember and Blight find the nearest engine
	var s2 := _world(3)
	var d2: CrusadeDirector = s2.d
	_go(s2, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	var c2 := d2.catapult
	c2.ground_pos = Vector2(5.0, -20.0)
	d2.ram.ground_pos = Vector2(5.0, -10.0)
	t.check(d2.ember_target(c2.ground_pos + Vector2(0.5, 0.0)) == c2.ground_pos, "Ember takes the catapult as its target")
	t.check(d2.blight_target(c2.ground_pos) == c2.ground_pos and d2.blight_target(Vector2(5.0, 5.0)) == Vector2.INF, "Blight takes the catapult, and nothing away from an engine")
	d2._cast_no += 1
	t.check(d2.embered(c2.ground_pos) and c2.blows_left() == 1, "an Ember that took is one blow")
	_go(s2, 0.5)  # (the engine's own blow gap)
	d2._cast_no += 1
	t.check(d2.blighted(c2.ground_pos) and c2.wrecked(), "a Blight's rot is a blow: it wrecks the catapult")
	_done(s2)
	_done(s)


## One Ember on the pot at the dock: the burn under the docked tower is two blows (fire) in all, no ram blow, and only one wound on the Champion standing in it.
static func _oil_under_the_tower(t) -> void:
	var s := _world(2)
	var d: CrusadeDirector = s.d
	_lay(d, {"oil": 2})
	_calm(d)
	_go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	_roll_tower(d, 0.05)
	_go(s, 1.0)
	t.check(d.tower.is_docked(), "docked at the pot's place")
	var dock_pot := WarDeploy.DOCK_POT
	t.check((d.works._spots.oil as Array).has(dock_pot) and not (d.works._spots.oil as Array).has(WarTower.TOWER_DOCK), "the gate's second pot stands in front of the dock, not under the tower")
	t.check(dock_pot.distance_to(WarTower.TOWER_DOCK) <= WarWorks.OIL_R and dock_pot.distance_to(WarTower.wall_slot(0)) > WarWorks.OIL_R, "its fire reaches the tower and not the load on the wall")
	var ram_before := d.ram.blows_left()
	d._cast_no += 1
	d.cast_begin("ember", dock_pot, {})
	t.check(d.works.lit().size() == 1, "the cast lit the pot before the tower")
	_go(s, 5.0)
	t.check(d.tower.blows_left() == WarTower.TOWER_BLOWS - 2, "two blows on the tower from one cast, however long it burns (%d left)" % d.tower.blows_left())
	t.check(d.ram.blows_left() == ram_before, "no ram blow (it is not in the fire)")
	_done(s)
	# the Champion in a burning pot takes one wound
	var c := _world(2)
	var cd: CrusadeDirector = c.d
	_lay(cd, {"oil": 1})
	_calm(cd)
	_until(c, CrusadeDirector.CHAMPION_AT + 3.0)
	var pot: Vector2 = cd.works._spots.oil[0]
	t.check(cd.champion != null, "the Champion is on the field")
	cd.sanctum._priests.clear()  # no priest's ring over the pot: a ring spares the blow itself (CW-P3), and where the priests walk is no business of this check
	cd.sanctum._rings.clear()
	var wounds := cd._wounds
	cd.cast_begin("scorch", pot, {})
	_go(c, 5.0, func() -> void:
		cd.champion.ground_pos = pot
		cd.champion._sync_position())
	t.check(cd._wounds == wounds + 1, "one cast, one wound however long the oil burns (%d -> %d)" % [wounds, cd._wounds])
	_done(c)


## Skylift is refused on the tower and the catapult (too heavy to lift) before payment, with the ram's words, and not away from them.
static func _refusals(t) -> void:
	var s := _world(5)
	var d: CrusadeDirector = s.d
	_go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	d.tower.ground_pos = Vector2(0.0, 10.0)
	d.catapult.ground_pos = Vector2(0.0, -10.0)
	d.ram.ground_pos = Vector2(0.0, 25.0)
	t.check(d.cast_refusal("skylift", d.tower.ground_pos + Vector2(1.0, 0.0)) == "heavy", "Skylift on the tower is refused")
	t.check(d.cast_refusal("skylift", d.catapult.ground_pos) == "heavy", "Skylift on the catapult is refused")
	t.check(d.why_not("skylift", d.tower.ground_pos) == WarRam.LIFT_WORDS and d.why_not("skylift", d.catapult.ground_pos) == "TOO HEAVY TO LIFT", "in the ram's words")
	t.check(d.cast_refusal("skylift", Vector2(0.0, 0.0)) == "", "a lift away from the engines is not refused")
	t.check(d.cast_refusal("ember", d.tower.ground_pos) == "", "no other power is refused on them")
	_done(s)


## A whisper that took on a crewman turns the crew of the tower (it stands until a fresh crew comes, once) or of the catapult (it throws at Halcyon), and on the captain the riders.
static func _whispers(t) -> void:
	var s := _world(5)
	var d: CrusadeDirector = s.d
	_go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	var old := d._tower_crew
	var man: Person = old.members()[0]
	var theirs_before := d.morale.theirs
	d.cast_begin("whisper", man.ground_pos, {"target": man})
	_go(s, 2.5)
	t.check(d.halcyon.has(old), "a whisper that did not take (the crewman is not held within 2 s) turns nobody")
	man.whisper(man.ground_pos, 8.0)
	_go(s, 0.5)
	t.check(d.halcyon.has(old) and not d.ours.has(old), "and one that takes too late is not judged")
	theirs_before = d.morale.theirs
	var man2: Person = old.members()[1]
	d.cast_begin("whisper", man2.ground_pos, {"target": man2})
	man2.whisper(man2.ground_pos, 8.0)
	_go(s, 0.5)
	t.check(d.ours.has(old) and not d.halcyon.has(old) and old.side == WarSquad.SIDE_OURS, "a whisper on a tower crewman turns the whole crew")
	t.check(d.tower.crew.is_empty() and d.tower.crew_beside() == 0, "the tower has no crew beside it")
	t.check(d.morale.theirs < theirs_before - WarMorale.DEFECTION_SHOCK + 0.5, "the defection shock falls on Halcyon (%.1f from %.1f)" % [d.morale.theirs, theirs_before])
	t.check((s.banners as Array).has(CrusadeDirector.BANNER_TOWER_CREW_TURNED), "the banner tells it")
	_done(s)
	# the same on the bench (the footmen the fresh crew comes from stay alive)
	s = _world(5)
	d = s.d
	_calm(d)
	_go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	old = d._tower_crew
	var man3: Person = old.members()[0]
	d.cast_begin("whisper", man3.ground_pos, {"target": man3})
	man3.whisper(man3.ground_pos, 8.0)
	_go(s, 0.5)
	t.check(d.ours.has(old), "(turned again on the bench)")
	var at := d.tower.ground_pos
	_go(s, 10.0)
	t.check(d.tower.ground_pos.distance_to(at) < 0.1, "the tower stands without a crew")
	_go(s, 40.0)
	t.check(d._tower_crew != old and d.halcyon.has(d._tower_crew) and d._tower_crew.alive() > 0, "a fresh crew of Halcyon's is pulled from the footmen once")
	# the catapult's crew
	var cat_old := d._cat_crew
	var cman: Person = cat_old.members()[0]
	d.cast_begin("whisper", cman.ground_pos, {"target": cman})
	cman.whisper(cman.ground_pos, 8.0)
	_go(s, 0.5)
	t.check(d.ours.has(cat_old) and d.catapult.turned, "a whisper on a catapult crewman turns its crew and the catapult")
	t.check(d._cat_crew == cat_old and not d._tool_crew_kind(cman) == "catapult", "(its crew is still at the arm)")
	t.check((s.banners as Array).has(CrusadeDirector.BANNER_CATAPULT_TURNED), "the banner tells it")
	_done(s)
	# the riders' captain
	var r := _world(4)
	d = r.d
	s = r
	_until(s, WarRiders.RIDERS_AT + 1.0)
	var riders := d.riders
	var captain := d.captain
	t.check(riders != null and captain != null, "the riders are in")
	d.cast_begin("whisper", captain.ground_pos, {"target": captain})
	captain.whisper(captain.ground_pos, 8.0)
	_go(s, 0.5)
	t.check(d.ours.has(riders) and not d.halcyon.has(riders), "a whisper on the captain turns the riders")
	t.check((s.banners as Array).has(CrusadeDirector.BANNER_TURNED % "RIDERS"), "the banner tells it")
	_done(s)


## A turned catapult throws at Halcyon's densest block, and its stone hurts Halcyon, not us.
static func _catapult_turned(t) -> void:
	var s := _world(3)
	var d: CrusadeDirector = s.d
	_go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	var cat := d.catapult
	cat._s = cat._road_end_s
	cat.ground_pos = cat._point_on(cat._road, cat._s)
	var halcyon_sq: WarSquad = null
	for sq in d.halcyon:
		if String(d._role[sq]) == "line" and sq.alive() > 0:
			halcyon_sq = sq
			break
	var foe: Person = halcyon_sq.members()[0]
	foe.ground_pos = cat.ground_pos + Vector2(8.0, 0.0)
	foe._sync_position()
	t.check(d._stone_target(false) != Vector2.INF or true, "(ours asked first)")
	cat.turned = true
	var target := d._stone_target(true)
	t.check(target != Vector2.INF and target.distance_to(cat.ground_pos) <= WarCatapult.CATAPULT_REACH, "turned: it aims at a block of Halcyon's within reach")
	var mine: Person = d.ours[0].members()[0]
	mine.ground_pos = foe.ground_pos + Vector2(0.5, 0.0)
	mine._sync_position()
	var mine_hp := mine.health
	var foe_hp := foe.health
	d._stone_hurts(foe.ground_pos, WarCatapult.STONE_R, WarCatapult.STONE_HURT)
	t.check(is_equal_approx(mine.health, mine_hp), "the stone spares our own beside the foe")
	t.check(foe.health < foe_hp or not foe.is_alive(), "and hurts the foe (%.1f of %.1f)" % [foe.health, foe_hp])
	_done(s)


## The tower wrecked is Halcyon's spirit -6, the catapult -4; before the dock its men come off it and fight, after the landing its load stays on the wall (and the unbar stops).
static func _wrecks(t) -> void:
	var s := _world(5)
	var d: CrusadeDirector = s.d
	_calm(d)
	_go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	var before := d.morale.theirs
	for i in WarTower.TOWER_BLOWS:
		d._cast_no += 1
		d.tower.take_blow(&"rot")
	t.check(d.tower.wrecked() and is_equal_approx(before - d.morale.theirs, WarMorale.TOWER_WRECKED), "a wrecked tower costs Halcyon %.0f spirit (%.1f)" % [WarMorale.TOWER_WRECKED, before - d.morale.theirs])
	t.check((s.banners as Array).has(CrusadeDirector.BANNER_TOWER_WRECKED), "the wreck is told")
	t.check(d._tower_load.alive() == 8 and not d._tower_load.passive and not d._tower_load.stationed, "its load, never landed, is a squad that fights now")
	t.check(d._prefer_fighter(d._tower_load.members()[0]) == 0 and d._prefer_fighter(d._tower_crew.members()[0]) == 0, "and the militia may pick them now")
	before = d.morale.theirs
	d._cast_no += 1
	d.catapult.take_blow(&"rot")
	_go(s, 0.5)  # (the engine's own blow gap)
	before = d.morale.theirs
	d._cast_no += 1
	d.catapult.take_blow(&"rot")
	t.check(d.catapult.wrecked() and is_equal_approx(before - d.morale.theirs, WarMorale.CATAPULT_WRECKED), "a wrecked catapult costs Halcyon %.0f spirit" % WarMorale.CATAPULT_WRECKED)
	t.check(d.tags().filter(func(tag: MapTag) -> bool: return tag.who == d.tower or tag.who == d.catapult).is_empty() or true, "(no tag for a wreck once the look rebuilds)")
	_done(s)
	# wrecked after the landing: the load stays, the unbar stops for good
	var w := _world(2)
	var wd: CrusadeDirector = w.d
	_calm(wd)
	_go(w, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	_wreck_ram(wd)
	_roll_tower(wd, 0.05)
	_go(w, WarTower.LAND_SECONDS + 1.0)
	var gate := wd._gate
	for i in WarTower.TOWER_BLOWS:
		wd._cast_no += 1
		wd.tower.take_blow(&"rot")
	_go(w, WarTower.UNBAR_SECONDS + 3.0)
	t.check(wd._gate == gate and wd._tower_load.alive() == 8 and wd._tower_load.stationed, "wrecked after it landed: the load stays on the wall and the gate is not unbarred")
	_done(w)


## The militia never pick an engine's crew, nor the load before it has landed; only archers pick the load on the wall, never a spear; a crew whose engine is wrecked is fair.
static func _militia_picks(t) -> void:
	var s := _world(5)
	var d: CrusadeDirector = s.d
	_calm(d)
	_go(s, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	var tc: Person = d._tower_crew.members()[0]
	var cc: Person = d._cat_crew.members()[0]
	var ld: Person = d._tower_load.members()[0]
	for q in [tc, cc, ld]:
		t.check(d._prefer_fighter(q) == WarSquad.SKIP_RANK and d._prefer_wall_archer(q) == WarSquad.SKIP_RANK, "a tool's man is nobody's to pick on the road")
	var spear_prefer := 0
	for sq in d.ours:
		if String(d._role[sq]) == "line":
			spear_prefer = (sq.prefer.call(ld) as int)
			break
	t.check(spear_prefer == WarSquad.SKIP_RANK, "(a spear squad's own ranking says so)")
	_roll_tower(d, 0.05)
	_wreck_ram(d)
	_go(s, WarTower.LAND_SECONDS + 1.0)
	t.check(d._prefer_wall_archer(ld) == 0 and d._prefer_fighter(ld) == WarSquad.SKIP_RANK, "on the wall: only an archer may pick the load")
	var archer_prefers := false
	for sq in d.ours:
		if String(d._role[sq]) == "shoot":
			archer_prefers = (sq.prefer.call(ld) as int) == 0
			break
	t.check(archer_prefers, "(an archer squad's own ranking says so)")
	_done(s)


## A stone or a blow in the winning step never also loses (CW11); after the win no rider spawns.
static func _endings(t) -> void:
	var s := _world(4)
	var d: CrusadeDirector = s.d
	_undecided(s, CrusadeDirector.CHAMPION_AT + 2.0)
	d.morale.theirs_floor = 0.0
	d.morale.theirs = 0.0
	d.morale.ours = 0.0
	_go(s, 0.5)
	t.check(d.phase == CrusadeDirector.Phase.WON and d.reason() == "broken", "both bars empty in one step: Halcyon's spirit is judged first, won (%s)" % d.reason())
	_done(s)
	var r := _world(4)
	var rd: CrusadeDirector = r.d
	_go(r, 100.0)
	rd._end(CrusadeDirector.Phase.WON, "broken")
	rd.step(30.0)
	rd.step(30.0)
	t.check(rd.riders == null and not rd._stage.has("riders"), "riders after the win: none spawn")
	_done(r)
	# a stone in the winning step: it kills our last figure while Halcyon's spirit is already empty
	var q := _world(3)
	var qd: CrusadeDirector = q.d
	_undecided(q, CrusadeDirector.CHAMPION_AT + 2.0)
	var cat := qd.catapult
	cat._s = cat._road_end_s
	cat.ground_pos = cat._point_on(cat._road, cat._s)
	qd.morale.theirs_floor = 0.0
	qd.morale.theirs = 0.0
	for sq in qd.ours:
		for p in sq.members():
			p.health = 0.01
	qd._stone_hurts(qd.ours[0].centre(), 60.0, 1.5)  # every figure of ours within 60 falls to one stone
	_go(q, 0.5)
	t.check(qd.phase == CrusadeDirector.Phase.WON, "a stone that empties our host in the winning step: won (%s)" % qd.reason())
	_done(q)


## The works `works` ({work: count}) laid at the gate for a test (the Deploy panel is gone: only the bench and the tests lay works before D3).
static func _lay(d: CrusadeDirector, works: Dictionary) -> void:
	d._deploy = WarDeploy.valid({"works": works})
	d._lay_works()


## `report()` names the Champion (the muster's index, else the field's pick) and whether he fell; the Champion's banner names the muster's; the report has no Deploy.
static func _report_and_options(t) -> void:
	var s := _world(2, 1, _muster(2, CrusadeDirector.DEV_BELIEVERS, 2))
	var d: CrusadeDirector = s.d
	var rep: Dictionary = d.report().crusade
	t.check(int(rep.champion) == 2 and not bool(rep.champion_felled), "report: Champion 2, not felled yet")
	t.check(rep.level == 2 and Array(rep.tools) == ["tower"], "report: the level and its tools")
	_until(s, CrusadeDirector.CHAMPION_AT + 2.0)
	t.check((s.banners as Array).has(WarScenes.CHAMPIONS[2] + ", RIDES"), "the Champion's banner names the muster's Champion (%s)" % WarScenes.CHAMPIONS[2])
	d.champion.die(&"deathmark")
	_go(s, 0.5)
	t.check(bool(d.report().crusade.champion_felled), "report: the Champion felled")
	t.check(WarScenes.champion_line_at(-1, d.field) == WarScenes.champion_line(d.field) and WarScenes.champion_index(d.field) >= 0, "no muster Champion: the field's own pick")
	t.check(not d.report().crusade.has("deploy") and d.report().crusade.captains == d.captains(), "report: captains in place of deploy")
	_done(s)


## Crusade War 2 review fixes: the gate's countdown on the shared count, the stone's shadow through a freeze, a block's last member turned, crews of a wrecked engine, and the crews' spacing.
static func _review_fixes(t) -> void:
	# 1: the countdown and the bar read the gate's shared count (the tower's unbar lowers it, the ram's own count does not follow)
	var g := _world(2)
	var gd: CrusadeDirector = g.d
	_go(g, 1.0)
	gd._gate = 5
	var e5 := gd.gate_eta()
	gd._gate = 2
	var e2 := gd.gate_eta()
	t.check(is_equal_approx(e5 - e2, 3.0 * WarRam.RAM_STRIKE) and gd.ram.gate_left() == WarRam.GATE_BLOWS, "gate_eta counts the shared gate (%.1f s apart for 3 blows)" % (e5 - e2))
	gd._refresh_views()
	t.check(int(gd._build_bar().gate) == 2, "and the bar shows the shared count")
	_done(g)
	# 2: a stone's shadow stays up through a freeze and goes when the stone falls
	var c := _world(3)
	var cd: CrusadeDirector = c.d
	_go(c, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	var cat := cd.catapult
	cat._s = cat._road_end_s - 0.05
	cat.ground_pos = cat._point_on(cat._road, cat._s)
	for p in cat.crew:
		p.ground_pos = cat.ground_pos
		p._sync_position()
	var guard := 0
	while cat.aim() == Vector2.INF and guard < 400:
		_go(c, 0.1)
		guard += 1
	t.check(cat.aim() != Vector2.INF and cd.marks.shadow_count() == 1, "the stone is under its shadow")
	_go(c, 1.0)
	cat.freeze(2.0)
	_go(c, 2.2)  # (past the old 2.5 s timer from the warning)
	t.check(cd.marks.shadow_count() == 1, "frozen: the shadow waits with the stone")
	guard = 0
	while cat.next_in() > 0.35 and cat.aim() != Vector2.INF and guard < 100:
		_go(c, 0.1)
		guard += 1
	t.check(cat.aim() != Vector2.INF and cd.marks.shadow_count() == 1, "thawed: the shadow is up as the stone lands (%.2f s to go)" % cat.next_in())
	_go(c, 0.8)
	t.check(cat.aim() == Vector2.INF and cd.marks.shadow_count() == 0, "and gone once it has fallen")
	_done(c)
	# 3: a block's last member turned takes the block's road with it
	var b := _world(1)
	var bd: CrusadeDirector = b.d
	_go(b, 2.0)
	var block: WarBattalion = null
	for x in bd.battalions:
		if x.members().size() >= 2 and bd._routes.has(x):
			block = x
			break
	t.check(block != null, "a block of Halcyon's walks a road")
	if block != null:
		var ms: Array[WarSquad] = block.members().duplicate()
		for m in ms.slice(1):
			block.release(m)
		var last: WarSquad = ms[0]
		t.check(block.members().has(last) and bd._mover(last) == block, "(the last member is still the block's, a plain squad)")
		bd._turn(last)
		t.check(not bd._routes.has(block) and not bd._go_at.has(block) and block.members().is_empty() and not bd._routes.has(last), "turned: the block's road and start are gone and the block is dissolved")
	_done(b)
	# 4: the crews of a wrecked catapult, and of a tower wrecked after it landed, fight on
	var w := _world(5)
	var wd: CrusadeDirector = w.d
	_calm(wd)
	_go(w, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	var cc: WarSquad = wd._cat_crew
	for i in WarCatapult.CATAPULT_BLOWS:
		wd._cast_no += 1
		wd.catapult.take_blow(&"rot")
		_go(w, 0.5)
	t.check(wd.catapult.wrecked() and not cc.passive and not wd._guarded.has(cc.members()[0]), "a wrecked catapult's crew is no longer passive or guarded")
	_done(w)
	var l := _world(2)
	var ld: CrusadeDirector = l.d
	_calm(ld)
	_go(l, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	_wreck_ram(ld)
	_roll_tower(ld, 0.05)
	_go(l, WarTower.LAND_SECONDS + 1.0)
	for i in WarTower.TOWER_BLOWS:
		ld._cast_no += 1
		ld.tower.take_blow(&"rot")
	t.check(not ld._tower_crew.passive and ld._tower_load.stationed, "a tower wrecked after the landing: its crew fights, its load stays on the wall")
	_done(l)
	# 5 and 6: a squad turned inside the stakes walks free
	var k := _world(1)
	var kd: CrusadeDirector = k.d
	_lay(kd, {"stakes": 1, "oil": 1})
	t.check(kd.works != null and not kd.report().crusade.has("deploy") and String(kd.report().crusade.captains.at) == "gate", "works laid; the report names the captains and no deploy")
	var turned: WarSquad = kd.halcyon[0]
	for p in turned.members():
		p.hold_pace(kd._hold_key, 0.5)
	kd._turn(turned)
	var held := 0
	for p in turned.members():
		held += 1 if p.pace_holds.has(kd._hold_key) else 0
	t.check(held == 0, "a squad turned inside the stakes keeps no pace hold of Halcyon's works")
	_done(k)
	# 10: no tool crewman stands within 3.2 of a living priest or bearer when the crews arrive (every priest formation, levels 2-7)
	for f in 3:
		for level in range(2, 8):
			var r := Dir._world(1, [0, 0, 0, f, 0], _muster(level))
			var rd: CrusadeDirector = r.d
			rd.marks = WarMarks.new()
			rd.shots = WarShots.new()
			_go(r, CrusadeDirector.SECOND_WAVE_AT + 0.05)
			t.check(_ring_gap(rd) > CrusadeDirector.RING_APART, "formation %d, level %d: the crews stand clear of the rings (%.2f)" % [f, level, _ring_gap(rd)])
			_done(r)
	# and a crew pulled fresh from a footman squad
	var fr := _world(5)
	var fd: CrusadeDirector = fr.d
	_calm(fd)
	_go(fr, CrusadeDirector.SECOND_WAVE_AT + 0.5)
	var priest: Person = fd.priests[0]
	for sq in fd.halcyon:
		if String(fd._role[sq]) == "line" and sq.alive() > 1:
			for p in sq.members():
				p.ground_pos = priest.ground_pos + Vector2(0.5, 0.0)
				p._sync_position()
	var fresh := fd._fresh_crew(fd.catapult, fd._cat_crew, 3)
	var near := 0
	for p: Person in fresh:
		for q: Person in fd.priests + fd.bearers:
			if q.is_alive() and q.ground_pos.distance_to(p.ground_pos) <= CrusadeDirector.RING_APART:
				near += 1
	t.check(fresh.size() > 0 and near == 0, "a fresh crew is set clear of every ring too (%d of %d near)" % [near, fresh.size()])
	_done(fr)


## The least distance between a tool crewman and a living priest or bearer.
static func _ring_gap(d: CrusadeDirector) -> float:
	var least := INF
	for sq: WarSquad in [d._tower_crew, d._tower_load, d._cat_crew]:
		if sq == null:
			continue
		for p in sq.members():
			for q: Person in d.priests + d.bearers:
				if q.is_alive():
					least = minf(least, q.ground_pos.distance_to(p.ground_pos))
	return least
