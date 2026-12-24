extends RefCounted
## Blocks halt at a pit's lip and go round it; engines wait (Crusade War 4, Task B2, spec §6):
##  - a pit on the block's way east of the ford: the block halts HALT_GAP short of the lip (its front figure within 0.3 of that), goes round in column on a route of at most six
##    points, rejoins its road, and no figure enters the pit's ground (grown by 0.2);
##  - a pit that opens under a block drops those inside (kind pit) and nobody after;
##  - fire across the road with open ground beside: the block goes round; fire filling the ford: it waits (told), loses nobody, and crosses once the fire is out;
##  - a crack across the road whose end is near: the block goes round; one across the whole bank: no way round, so `_call_bridge` is asked and the block holds;
##  - the ram, the catapult and the tower each hold when `hazard_hold` says so and never strike anything, and roll again when it lets go; the director wires them;
##  - a battle with no hazard is the same battle with the check unset or set (same-run twins, never a recorded constant: F24).

const TD := preload("res://tests/test_crusade_director.gd")
const FxStage := preload("res://tests/fx_stage.gd")
const RAM := preload("res://tests/test_war_ram.gd")
const CAT := preload("res://tests/test_war_catapult.gd")
const TOWER := preload("res://tests/test_war_tower.gd")
const DT := TD.DT
## The leg east of the ford: from (-6, 8) toward the road's bend at (4, -4) (route point 2 of every block's route in world 1).
const LEG_FROM := Vector2(-6.0, 8.0)
const LEG_TO := Vector2(4.0, -4.0)
const ON_LEG := Vector2(-1.0, 2.0)


static func run(t) -> void:
	await t.process_frame  # the registry reads the tree's group
	_pit_goes_round(t)
	_pit_under_a_block(t)
	_fire_goes_round(t)
	_fire_in_the_ford(t)
	_parade_on_the_ford(t)
	_crack_near_end(t)
	_crack_whole_bank(t)
	_no_way_round(t)
	_wing_pit(t)
	_engines_hold(t)
	_director_wires_engines(t)
	_no_hazard_twins(t)


## A crusade world seed 1 with a staged effects field sharing its soldiers, and its first (live) block set down at `at` on the leg's way, marching to route point 2.
static func _stage(at := LEG_FROM) -> Dictionary:
	var s := TD._world(1)
	TD._run(s, 1.0)
	var bf := FxStage.make(41)
	bf.ctx.field = s.field  # the effects hurt the war's own soldiers
	s["bf"] = bf
	var d: CrusadeDirector = s.d
	var b: WarBattalion = d.battalions[0]
	var r: Dictionary = d._routes[b]
	r.i = 2
	r.live = true
	var face := (LEG_TO - LEG_FROM).normalized()
	b.place_at(at, face)
	b.order(WarSquad.Order.MARCH, r.pts[2])
	s["b"] = b
	s["sqs"] = b.members().duplicate()
	var figs := []
	for sq: WarSquad in s.sqs:
		figs.append_array(sq.members())
	s["figs"] = figs
	TD._run(s, 0.3)
	return s


static func _drop(s: Dictionary, nodes: Array) -> void:
	for n: Node in nodes:
		if is_instance_valid(n):
			n.free()
	FxStage.drop(s.bf)
	TD._done(s)


static func _pit(s: Dictionary, at: Vector2, r: float, armed := true) -> SolarisPit:
	var pit := SolarisPit.new().setup(s.field, at, r, 1.0)
	(s.bf as Battlefield).ctx.world.add_child(pit)
	pit.armed = armed
	return pit


## The nearest any figure of the block stands to `at`.
static func _nearest(s: Dictionary, at: Vector2) -> float:
	var best := INF
	for sq: WarSquad in s.sqs:
		for p in sq.members():
			best = minf(best, p.ground_pos.distance_to(at))
	return best


## The nearest any of the block's figures stands to `fire`'s centre while it burns (INF once it is out): the fire's harm needs a town the staged world lacks, so what is checked
## is that nobody stood in it.
static func _near_burning(s: Dictionary, fire: GroundFireSprite) -> float:
	if fire.patch.out:
		return INF
	return _nearest(s, fire.patch.at)


static func _banners(s: Dictionary, text: String) -> int:
	var n := 0
	for b: String in s.banners:
		if b == text:
			n += 1
	return n


static func _pit_goes_round(t) -> void:
	var s := _stage()
	var d: CrusadeDirector = s.d
	var b: WarBattalion = s.b
	var pit := _pit(s, ON_LEG, 3.0)
	var core := 3.0 * 1.06  # (the drawn rim: radius x 1.06)
	var road: Array = (d._routes[b].pts as Array).slice(2) + [d._routes[b].to]  # (its road from the end of this leg on)
	var log := {"nearest": INF, "gap_at_halt": -1.0, "column": false, "told_halt": false}
	TD._run(s, 70.0, func() -> void:
		pit.advance(DT)
		log.nearest = minf(float(log.nearest), _nearest(s, ON_LEG))
		if d._hz_detours.has(b) and not log.told_halt:  # (it takes the way round the step it stands at the edge)
			log.told_halt = true
			log.gap_at_halt = _nearest(s, ON_LEG) - core
		if d._hz_detours.has(b) and b.arrangement() == WarBattalion.COLUMN:
			log.column = true)
	t.check(log.told_halt, "the block halted at the pit's edge and told the director")
	t.check(float(log.gap_at_halt) >= WarHazards.HALT_GAP - 0.3 and float(log.gap_at_halt) <= WarHazards.HALT_GAP + 0.3,
		"its front figure stood HALT_GAP (+ 0.3) from the lip (%.2f)" % float(log.gap_at_halt))
	t.check(log.column, "it went round in column")
	t.check(_banners(s, CrusadeDirector.BANNER_HOST_HALTS) == 1 and _banners(s, CrusadeDirector.BANNER_HOST_ROUND) == 1, "told once each: the halt and the way round (%s)" % str(s.banners))
	t.check(d.bridge_calls.is_empty(), "it needed no bridge")
	t.check(float(log.nearest) >= core + 0.2, "no figure entered the pit's ground, grown by 0.2 (nearest %.2f of %.2f)" % [float(log.nearest), core])
	var off := INF
	for k in range(1, road.size()):
		off = minf(off, b.lead().distance_to(Geometry2D.get_closest_point_to_segment(b.lead(), road[k - 1], road[k])))
	t.check(off <= 1.5 and pit.fallen == 0, "it rejoined its road past the pit (lead %s, %.2f off it, %d fell)" % [str(b.lead()), off, pit.fallen])
	var others := 0  # (CW4 A4: the columns of ranks walk the same road and go round the same pit; each detour left must be one still on its way)
	var on_way := true
	for mover: Variant in d._hz_detours.keys():
		if mover != b:
			others += 1
			var r: Variant = d._routes.get(mover)
			on_way = on_way and r != null and int((r as Dictionary).i) <= int((d._hz_detours[mover] as Dictionary).end) and mover.alive_count() > 0
	t.check(not d._hz_detours.has(b) and not b.force_column and on_way, "and the detour is over: no longer in column by force (and the %d detour(s) left are other bodies still on their way round)" % others)
	_drop(s, [pit])


static func _pit_under_a_block(t) -> void:
	var s := _stage(ON_LEG)
	var pit := _pit(s, ON_LEG, 3.0, false)
	TD._run(s, 0.1)
	pit.armed = true  # it opens under the block
	TD._run(s, 3.0, func() -> void: pit.advance(DT))
	var fell := pit.fallen
	t.check(fell > 0, "those standing in it when it opened fell (%d)" % fell)
	TD._run(s, 40.0, func() -> void: pit.advance(DT))
	t.check(pit.fallen == fell, "and nobody after: %d then, %d now" % [fell, pit.fallen])
	_drop(s, [pit])


## A patch of burning ground `radius` wide, with `strength` left (0.1 burns out in 4 s).
static func _fire(s: Dictionary, at: Vector2, radius: float, strength := 1.0) -> GroundFireSprite:
	var patch := GroundFire.new(at, radius, 77)
	patch.strength = strength
	return GroundFireSprite.new().setup(patch, (s.bf as Battlefield).ctx)


static func _fire_goes_round(t) -> void:
	var s := _stage()
	var d: CrusadeDirector = s.d
	var b: WarBattalion = s.b
	var fire := _fire(s, ON_LEG, 2.0)
	var log := {"nearest": INF}
	TD._run(s, 60.0, func() -> void:
		fire.advance(DT)
		log.nearest = minf(float(log.nearest), _near_burning(s, fire)))
	t.check(_banners(s, CrusadeDirector.BANNER_HOST_ROUND) == 1 and _banners(s, CrusadeDirector.BANNER_HOST_WAITS) == 0, "fire across the road with open ground beside: it goes round (%s)" % str(s.banners))
	t.check(float(log.nearest) > 2.0, "and nobody stood in it while it burned (nearest %.2f of 2.0)" % float(log.nearest))
	t.check(b.lead().x > LEG_TO.x - 4.0, "it is past the fire (lead %s)" % str(b.lead()))
	_drop(s, [fire])


## Fire the width of the ford (the block waits on the near bank): told, nobody burns, and once it is out the block crosses.
static func _fire_in_the_ford(t) -> void:
	var s := _stage(Vector2(-18.0, 8.0))
	var d: CrusadeDirector = s.d
	var b: WarBattalion = s.b
	var r: Dictionary = d._routes[b]
	r.i = 0  # route point 0 (-15, 8): the ford's near bank; the block marches east through it
	b.order(WarSquad.Order.MARCH, r.pts[0])
	var ford_y := (d.field as WarField).ford_y()
	var fire := _fire(s, Vector2(-10.5, ford_y), 3.0, 0.4)  # 16 s of fire
	var log := {"waiting_since": -1.0, "crossed_at": -1.0, "out_at": -1.0, "nearest": INF}
	TD._run(s, 120.0, func() -> void:
		fire.advance(DT)
		if log.waiting_since < 0.0 and b.halted and b._halt_told:
			log.waiting_since = d.elapsed
		log.nearest = minf(float(log.nearest), _near_burning(s, fire))
		if log.out_at < 0.0 and fire.patch.out:
			log.out_at = d.elapsed
		if log.crossed_at < 0.0 and b.lead().x > -8.0:
			log.crossed_at = d.elapsed)
	t.check(float(log.waiting_since) >= 0.0 and _banners(s, CrusadeDirector.BANNER_HOST_WAITS) == 1, "fire filling the ford: the block waits, and says so once (%s)" % str(s.banners))
	t.check(_banners(s, CrusadeDirector.BANNER_HOST_ROUND) == 0 and d.bridge_calls.is_empty(), "there is no way round and no bridge asked")
	t.check(float(log.nearest) > 3.0, "nobody stood in the fire while it burned (nearest %.2f of 3.0)" % float(log.nearest))
	t.check(float(log.out_at) > 0.0 and float(log.crossed_at) > float(log.out_at), "it crossed once the fire was out (out %.1f s, crossed %.1f s)" % [float(log.out_at), float(log.crossed_at)])
	_drop(s, [fire])


## Z3 item 4: the dragon's breath lies on the ford as eight small fires, each a hazard of its own. The first of them can be walked round, the road behind it cannot: the block that halts there waits,
## and says THAT (it said THE HOST GOES ROUND, took a few steps and stood still for twenty seconds). It says "round" only for a way it then walks without halting at the fire again.
static func _parade_on_the_ford(t) -> void:
	var s := _stage(Vector2(-22.0, 8.0))
	var d: CrusadeDirector = s.d
	var b: WarBattalion = s.b
	var r: Dictionary = d._routes[b]
	r.i = 0
	b.order(WarSquad.Order.MARCH, r.pts[0])
	var fires: Array[GroundFireSprite] = []
	for at: Vector2 in [Vector2(-11.04, 9.80), Vector2(-13.68, 8.61), Vector2(-9.00, 8.60), Vector2(-11.86, 7.67), Vector2(-7.45, 5.92), Vector2(-10.52, 5.64), Vector2(-13.39, 6.27), Vector2(-9.77, 3.32)]:
		fires.append(_fire(s, at, 0.7, 1.0))
	var log := {"seen": 0, "first": "", "rounds": 0, "broken": 0, "round_on": false, "stood": 0.0, "stood_untold": 0.0, "nearest": INF, "out_at": -1.0, "over_at": -1.0}
	TD._run(s, 150.0, func() -> void:
		var burning := 0
		for f in fires:
			f.advance(DT)
			burning += 0 if f.patch.out else 1
			log.nearest = minf(float(log.nearest), _near_burning(s, f))
		if burning == 0 and float(log.out_at) < 0.0:
			log.out_at = d.elapsed
		while int(log.seen) < s.banners.size():
			var words: String = s.banners[int(log.seen)]
			log.seen = int(log.seen) + 1
			if words == CrusadeDirector.BANNER_HOST_ROUND or words == CrusadeDirector.BANNER_HOST_WAITS:
				if String(log.first) == "":
					log.first = words
				log.round_on = words == CrusadeDirector.BANNER_HOST_ROUND
				log.rounds = int(log.rounds) + (1 if log.round_on else 0)
		if b.halted and burning > 0:
			log.stood = float(log.stood) + DT
			if log.round_on:
				log.broken = int(log.broken) + 1
				log.stood_untold = float(log.stood_untold) + DT
		if float(log.over_at) < 0.0 and b.lead().x > -5.0:
			log.over_at = d.elapsed)
	t.check(float(log.stood) > 3.0 and String(log.first) == CrusadeDirector.BANNER_HOST_WAITS and _banners(s, CrusadeDirector.BANNER_HOST_WAITS) == 1,
		"eight fires on the ford: the block waits %.1f s, and that is what it says, once (%s)" % [float(log.stood), str(s.banners)])
	t.check(float(log.stood_untold) < 0.5, "it never says it goes round and then stands at the fire (%.1f s of it, %d rounds told)" % [float(log.stood_untold), int(log.rounds)])
	t.check(float(log.nearest) > 0.7 and float(log.over_at) > 0.0, "nobody stood in a fire while it burned (nearest %.2f of 0.7), and the block is over the ford at %.1f s (the last fire out at %.1f s)" % [float(log.nearest), float(log.over_at), float(log.out_at)])
	_drop(s, fires)


static func _crack(s: Dictionary, a: Vector2, b: Vector2, half := 0.8) -> EarthshatterFx.Fissure:
	var fis := EarthshatterFx.Fissure.new().setup(s.field, a, b, half, 5)
	(s.bf as Battlefield).ctx.ground.add_child(fis)
	fis.armed = true
	fis.reach = a.distance_to(b)
	return fis


static func _crack_near_end(t) -> void:
	var s := _stage()
	var d: CrusadeDirector = s.d
	var b: WarBattalion = s.b
	var across := Vector2(0.77, 0.64)
	var fis := _crack(s, ON_LEG - across * 3.0, ON_LEG + across * 3.0)
	var log := {"nearest_to_line": INF}
	TD._run(s, 70.0, func() -> void:
		for sq: WarSquad in s.sqs:
			for p in sq.members():
				var q := Geometry2D.get_closest_point_to_segment(p.ground_pos, fis.a, fis.b)
				log.nearest_to_line = minf(float(log.nearest_to_line), p.ground_pos.distance_to(q)))
	t.check(_banners(s, CrusadeDirector.BANNER_HOST_ROUND) == 1 and d.bridge_calls.is_empty(), "a crack whose end is near: the block goes round, no bridge (%s)" % str(s.banners))
	t.check(float(log.nearest_to_line) > 0.8 and b.lead().x > LEG_TO.x - 4.0, "nobody stepped into it, and the block is past it (nearest %.2f)" % float(log.nearest_to_line))
	_drop(s, [fis])


static func _crack_whole_bank(t) -> void:
	var s := _stage()
	var d: CrusadeDirector = s.d
	var b: WarBattalion = s.b
	var fis := _crack(s, Vector2(0.0, -23.5), Vector2(0.0, 23.5))
	TD._run(s, 40.0)
	t.check(d.bridge_calls.size() >= 1 and d.bridge_calls[0].kind == &"crack", "a crack across the whole bank: no way round, so the bridge is asked (%d asks)" % d.bridge_calls.size())
	t.check(b.halted and b.lead().x < 0.0 - WarHazards.HALT_GAP + 0.2, "and the block holds short of it (lead %s)" % str(b.lead()))
	t.check(_banners(s, CrusadeDirector.BANNER_HOST_HALTS) == 1 and _banners(s, CrusadeDirector.BANNER_HOST_ROUND) == 0, "told: the halt, no way round")
	var asks := d.bridge_calls.size()
	TD._run(s, 10.0)
	t.check(d.bridge_calls.size() == asks, "it asks once, not every look")
	_drop(s, [fis])


## Every figure of the block: the nearest to `at` (the lip is `core` from it) and the nearest to the crack segment a-b.
static func _dist_to_crack(s: Dictionary, a: Vector2, b: Vector2) -> float:
	var best := INF
	for sq: WarSquad in s.sqs:
		for p in sq.members():
			best = minf(best, p.ground_pos.distance_to(Geometry2D.get_closest_point_to_segment(p.ground_pos, a, b)))
	return best


## The hazard has no way round within DETOUR_MAX: the block (abreast at the charge, or in column on the march) halts, asks for a bridge, and for 30 s after the halt every figure
## stays outside the hazard, nobody falls, and the block is still halted. Pit across the ford; a crack at 45 degrees across the road east of it.
static func _no_way_round(t) -> void:
	for abreast in [true, false]:
		var name := "abreast" if abreast else "column"
		var s := _stage(Vector2(-22.0, 8.0))
		var d: CrusadeDirector = s.d
		d.bridge_enabled = false  # (B3: the halt alone is watched here; test_war_bridge builds the bridge)
		var b: WarBattalion = s.b
		var r: Dictionary = d._routes[b]
		r.i = 1  # (-6, 8): through the ford
		b.order(WarSquad.Order.CHARGE if abreast else WarSquad.Order.MARCH, r.pts[1])
		var pit := _pit(s, Vector2(-10.5, (d.field as WarField).ford_y()), 4.0)
		var core := 4.0 * 1.06  # (the drawn rim)
		var log := {"told": false, "gap": -1.0, "arr": -1, "nearest": INF, "unhalted": false, "at": 0.0}
		TD._run(s, 60.0, func() -> void:
			pit.advance(DT)
			if not log.told and b._halt_told:
				log.told = true
				log.at = d.elapsed
				log.arr = b.arrangement()
			if log.told and float(log.gap) < 0.0 and d.elapsed >= float(log.at) + 6.0:
				log.gap = _nearest(s, pit.center) - core  # (the front row once the block has closed up at the edge)
			if log.told:
				log.nearest = minf(float(log.nearest), _nearest(s, pit.center) - core)
				if not b.halted:
					log.unhalted = true)
		t.check(log.told and d.bridge_calls.size() >= 1, "%s: a pit across the ford, no way round: the block halted and asked for a bridge" % name)
		t.check(int(log.arr) == (WarBattalion.ABREAST if abreast else WarBattalion.COLUMN), "%s: and it stood in that arrangement (%d)" % [name, int(log.arr)])
		t.check(float(log.gap) >= WarHazards.HALT_GAP - 0.3 and float(log.gap) <= WarHazards.HALT_GAP + 0.3, "%s: its front row stood HALT_GAP (+- 0.3) from the lip once closed up (%.2f)" % [name, float(log.gap)])
		t.check(float(log.nearest) >= 0.0 and pit.fallen == 0, "%s: for the 60 s after, every figure stayed out of the pit (nearest %.2f from the lip, %d fell)" % [name, float(log.nearest), pit.fallen])
		t.check(b.halted and not log.unhalted, "%s: and the block is still halted" % name)
		_drop(s, [pit])
	# A crack at 45 degrees across the road, from the map's south-west to its north-east edge: the abreast block's wing meets it first.
	var s2 := _stage()
	var d2: CrusadeDirector = s2.d
	d2.bridge_enabled = false
	var b2: WarBattalion = s2.b
	b2.order(WarSquad.Order.CHARGE, d2._routes[b2].pts[2])
	var ca := Vector2(-26.5, -23.5)
	var cb := Vector2(20.5, 23.5)
	var fis := _crack(s2, ca, cb)
	var log2 := {"told": false, "nearest": INF, "unhalted": false}
	TD._run(s2, 60.0, func() -> void:
		if not log2.told and b2._halt_told:
			log2.told = true
		if log2.told:
			log2.nearest = minf(float(log2.nearest), _dist_to_crack(s2, ca, cb))
			if not b2.halted:
				log2.unhalted = true)
	t.check(log2.told and d2.bridge_calls.size() >= 1 and d2.bridge_calls[0].kind == &"crack", "crack at 45 degrees, no way round: halted, bridge asked (%d asks)" % d2.bridge_calls.size())
	t.check(float(log2.nearest) > 0.8 * 0.9 and b2.halted and not log2.unhalted, "every figure stayed out of it for 60 s and the block is still halted (nearest %.2f)" % float(log2.nearest))
	_drop(s2, [fis])


## A pit beside the lead's way that only the block's wing would meet (abreast, at the charge): the probe covers the front's width, and nobody is dragged in by the lock.
static func _wing_pit(t) -> void:
	var s := _stage()
	var d: CrusadeDirector = s.d
	var b: WarBattalion = s.b
	b.order(WarSquad.Order.CHARGE, d._routes[b].pts[2])
	var side := Vector2(0.77, 0.64)
	var at := ON_LEG + side * 3.0
	var pit := _pit(s, at, 2.0)
	var core := 2.0 * 1.06  # (the drawn rim)
	var log := {"nearest": INF, "halted": false}
	TD._run(s, 40.0, func() -> void:
		pit.advance(DT)
		log.nearest = minf(float(log.nearest), _nearest(s, at) - core)
		if b.halted or d._hz_detours.has(b):
			log.halted = true)
	t.check(log.halted, "a pit only the wing would meet halts the block too")
	t.check(float(log.nearest) >= 0.0 and pit.fallen == 0, "nobody went into it (nearest %.2f from the lip, %d fell)" % [float(log.nearest), pit.fallen])
	_drop(s, [pit])


## Each engine holds while `hazard_hold` says so, never strikes, and rolls again when it lets go.
static func _engines_hold(t) -> void:
	var hold := {"on": false, "struck": 0}
	# The ram.
	var rs := RAM._ram_world(60.0)
	var ram: WarRam = rs.ram
	ram.hazard_hold = func() -> bool: return hold.on
	ram.obstacle_struck.connect(func() -> void: hold.struck += 1)
	RAM._go(rs, 6.0)
	var at := ram.road_progress()
	hold.on = true
	RAM._go(rs, 10.0)
	t.check(at > 0.0 and ram.road_progress() == at, "the ram holds while a hazard lies ahead (%.2f -> %.2f)" % [at, ram.road_progress()])
	hold.on = false
	RAM._go(rs, 4.0)
	t.check(ram.road_progress() > at and hold.struck == 0, "and rolls when it ends; it struck nothing")
	RAM._done(rs)
	# The catapult.
	hold.on = false
	var cs := CAT._world()
	var cat: WarCatapult = cs.cat
	cat.hazard_hold = func() -> bool: return hold.on
	cat.obstacle_struck.connect(func() -> void: hold.struck += 1)
	CAT._go(cs, 5.0)
	at = cat.road_progress()
	hold.on = true
	CAT._go(cs, 8.0)
	t.check(at > 0.0 and cat.road_progress() == at, "the catapult holds at the lip (%.2f -> %.2f)" % [at, cat.road_progress()])
	hold.on = false
	CAT._go(cs, 3.0)
	t.check(cat.road_progress() > at and hold.struck == 0, "and rolls when it ends; it struck nothing")
	CAT._done(cs)
	# The tower.
	hold.on = false
	var ts := TOWER._dock_world()
	var tw: WarTower = ts.tower
	tw.hazard_hold = func() -> bool: return hold.on
	tw.obstacle_struck.connect(func() -> void: hold.struck += 1)
	TOWER._go(ts, 20.0, 0.25)
	at = tw.road_progress()
	hold.on = true
	TOWER._go(ts, 10.0, 0.25)
	t.check(at > 0.0 and tw.road_progress() == at, "the tower holds at the lip (%.2f -> %.2f)" % [at, tw.road_progress()])
	hold.on = false
	TOWER._go(ts, 4.0, 0.25)
	t.check(tw.road_progress() > at and hold.struck == 0, "and rolls when it ends; it struck nothing")
	TOWER._dock_done(ts)


## The director gives its ram a hold, and a pit on the ram's road holds it short of the lip until the pit is gone, without a blow on our barricade.
static func _director_wires_engines(t) -> void:
	var s := TD._world(1)
	var d: CrusadeDirector = s.d
	d.bridge_enabled = false  # (B3: the ram's hold alone is watched here; test_war_bridge builds the bridge for it)
	TD._run(s, 0.5)
	var bf := FxStage.make(42)
	bf.ctx.field = s.field
	s["bf"] = bf
	t.check(d.ram != null and d.ram.hazard_hold.is_valid(), "the director gives the ram its hold")
	var road := d.field.road()
	var struck := {"n": 0}
	d.ram.obstacle_struck.connect(func() -> void: struck.n += 1)
	var at := CrusadeDirector._road_at(road, 10.0)
	var pit := _pit(s, at, 2.0)
	TD._run(s, 50.0, func() -> void: pit.advance(DT))
	var held := d.ram.road_progress()
	t.check(held > 0.0 and held < 10.0 - 2.0 * 1.06, "a pit on its road holds the ram short of the lip (%.2f)" % held)
	TD._run(s, 5.0, func() -> void: pit.advance(DT))
	t.check(d.ram.road_progress() == held and struck.n == 0, "it keeps waiting and strikes nothing")
	pit.free()
	TD._run(s, 5.0)
	t.check(d.ram.road_progress() > held, "and rolls on once the pit is gone")
	_drop(s, [])


## A battle with no hazard: the check unset and the check set give the same 30 s of every soldier's place.
static func _sum(crowd: Crowd) -> String:
	var out := PackedStringArray()
	for p: Person in crowd.soldiers:
		if is_instance_valid(p):
			out.append("%d:%.3f,%.3f" % [1 if p.is_alive() else 0, p.ground_pos.x, p.ground_pos.y])
	return "\n".join(out).sha256_text()


static func _no_hazard_twins(t) -> void:
	var sums: Array[String] = []
	for with_check in [false, true]:
		var s := TD._world(2)
		var d: CrusadeDirector = s.d
		TD._run(s, 0.5)
		if not with_check:
			d.hazards = null  # nothing wires a squad again
			for sq in d.halcyon + d.ours:
				sq.hazard_check = Callable()
		TD._run(s, 30.0)
		sums.append(_sum(s.crowd))
		var wired := 0
		for sq in d.halcyon + d.ours:
			wired += 1 if sq.hazard_check.is_valid() else 0
		t.check((wired > 0) == with_check, "twin %s: the squads' check is %s" % [str(with_check), "set" if with_check else "unset"])
		TD._done(s)
	t.check(sums[0] == sums[1], "30 s of a hazard-free battle: the check unset and set give the same places")
