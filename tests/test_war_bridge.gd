extends RefCounted
## The bridge (Crusade War 4, Task B3, spec §6): a pit across the only ford closes the way, so Halcyon's crew carries timber and bridges it in view.
##  - the host halts at the lip, BRIDGE_CREW come from the block, fetch timber at WarField.TIMBER, carry it back, and the countdown runs BRIDGE_SECONDS from the timber's arrival;
##    the bridge STANDS, the walk grid opens its strip, the block crosses in column, nobody falls, and the ram follows;
##  - a Smite takes 1 of BRIDGE_HP (three casts wreck it), a fire kind wrecks it at once; whoever stands on a wrecked bridge falls, the strip is shut, the host halts again;
##  - the whole crew killed: the countdown stops, a new crew comes after BRIDGE_RETRY and the timber stays where it fell; the pit ending mid-build: ABANDONED, nobody stuck;
##  - doing nothing: the host still crosses within the carry, the 12 s and 20 s, and no stall passes 60 s;
##  - the countdown tag is shown while it builds; the sounds are existing one-shots.

const TD := preload("res://tests/test_crusade_director.gd")
const HM := preload("res://tests/test_war_hazard_march.gd")
const FxStage := preload("res://tests/fx_stage.gd")
const RAM := preload("res://tests/test_war_ram.gd")
const DT := TD.DT


static func run(t) -> void:
	await t.process_frame
	_constants(t)
	_host_crosses(t)
	_hits(t)
	_whole_deck(t)
	_deck_kept_in_place(t)
	_own_shapes(t)
	_ember_on_deck(t)
	_ember_on_a_half_deck(t)
	_over_a_crack(t)
	_crew_killed(t)
	_pit_ends(t)
	_wreck_drops(t)
	_wreck_halts(t)
	_lip_clear(t)
	_crack_lip_clear(t)
	_ram_follows(t)
	_engine_asks(t)
	_engine_goes_down(t)
	_engine_on_the_lip(t)
	_engine_when_the_pit_closes(t)
	_hole_under_an_engine(t)
	_every_engine_sinks(t)
	_ours_bridge(t)
	_sounds(t)


## A pit across the ford (the B2 no-way-round scene), a block marching at it. `pit_r` its radius.
static func _scene(pit_r := 4.0, with_pit := true) -> Dictionary:
	var s := HM._stage(Vector2(-22.0, 8.0))
	var d: CrusadeDirector = s.d
	var b: WarBattalion = s.b
	var fy := (d.field as WarField).ford_y()
	if fy < 0.0:  # (the field draws the other ford: the block starts on its bank)
		b.place_at(Vector2(-22.0, fy), Vector2.RIGHT)
	var r: Dictionary = d._routes[b]
	r.i = 1
	b.order(WarSquad.Order.MARCH, r.pts[1])
	var pit: SolarisPit = HM._pit(s, Vector2(-10.5, fy), pit_r) if with_pit else null
	s["pit"] = pit
	s["fy"] = fy
	s["core"] = pit_r * SolarisPit.FALL_SHARE
	s["rim"] = pit_r * 1.06  # (the drawn hole: shaders/solaris_pit.gdshader draws it to radius x (1 +- 0.06); written out, not read from the code)
	var tally := {"n": 0}  # (every death by the pit, whoever and however: the pit's own swallow and a forced fall alike)
	(d.crowd._field as EnemyField).enemy_killed.connect(func(_e: DummyEnemy, kind: StringName) -> void:
		if kind == &"pit":
			tally.n = int(tally.n) + 1)
	s["tally"] = tally
	return s


static func _bridge(s: Dictionary) -> WarBridge:
	return (s.d as CrusadeDirector)._bridge_of((s.pit as SolarisPit)._hazard_id)


## Runs until the pit's bridge reaches `stage` (stopping that step), or `limit` seconds pass; true when it did.
static func _until(s: Dictionary, stage: int, limit: float, each := Callable()) -> bool:
	for i in roundi(limit / DT):
		TD._run(s, DT, func() -> void:
			if s.pit != null:
				(s.pit as SolarisPit).advance(DT)
			if each.is_valid():
				each.call())
		var br := _bridge(s)
		if br != null and br.stage() == stage:
			return true
	return false


## Steps `seconds` more with the pit advanced, until `stop` (a Callable() -> bool) says so.
static func _go(s: Dictionary, seconds: float, each := Callable()) -> void:
	TD._run(s, seconds, func() -> void:
		if s.pit != null:
			(s.pit as SolarisPit).advance(DT)
		if each.is_valid():
			each.call())


static func _constants(t) -> void:
	t.check(WarBridge.BRIDGE_SECONDS == 12.0 and WarBridge.BRIDGE_CREW == 4 and WarBridge.CARRY_PACE == 0.8 and WarBridge.BRIDGE_HP == 3
		and WarBridge.BRIDGE_RETRY == 10.0 and WarBridge.BRIDGE_W == 2.0, "the Numbers table: 12 s, 4 builders, 0.8, 3 hp, 10 s retry, 2.0 wide")
	t.check(WarField.TIMBER.x < WarField.CAMP.end.x + 4.0 and WarField.TIMBER.x > WarField.CAMP.end.x and not WarField.CAMP.has_point(WarField.TIMBER), "the timber pile lies by the camp's road, outside the camp")
	var wf := WarField.fixed([0, 0, 0, 0, 0])
	var clear := true
	for rc in wf.tents() + wf.our_tents() + [WarField.HILL, WarField.WOOD, WarField.WALL]:
		clear = clear and not (rc as Rect2).grow(0.5).has_point(WarField.TIMBER) and not (rc as Rect2).grow(0.5).has_point(WarField.TIMBER_OURS)
	t.check(clear, "both timber piles stand on open ground (no tent, hill, wood or wall)")


## The whole story with the host doing nothing but marching: halt, crew, timber, 12 s, STANDING, the block across in column, nobody in the pit.
static func _host_crosses(t) -> void:
	var s := _scene()
	var d: CrusadeDirector = s.d
	var b: WarBattalion = s.b
	var pit: SolarisPit = s.pit
	var core: float = s.core
	var grid: WalkGrid = d.crowd._grid
	var log := {"halt": -1.0, "called": -1.0, "carry": -1.0, "build": -1.0, "stand": -1.0, "cross": -1.0, "col": false, "nearest": INF, "crew_n": 0, "timber_seen": false, "hv_t": 0.0, "hv_max": 0.0, "edge": {},
		"stall": 0.0, "stall_max": 0.0, "reached": false, "last": Vector2.INF, "tag": "", "planks": [], "left_at_build": -1.0}
	TD._run(s, 150.0, func() -> void:
		pit.advance(DT)
		var br := _bridge(s)
		var lead := b.lead()
		if log.last != Vector2.INF:
			# once at our line (contact distance from our front, which steps out to meet it) it may stand and fight; stopped anywhere short of it, across or not, is still a stall
			log.reached = bool(log.reached) or (float(log.cross) >= 0.0 and (lead - d.line_front()).dot(d._anchors.facing) <= CrusadeDirector.CONTACT_GAP + 0.1)
			log.stall = float(log.stall) + DT if lead.distance_to(log.last) < 0.02 and not bool(log.reached) else 0.0
			log.stall_max = maxf(float(log.stall_max), float(log.stall))
		log.last = lead
		if b.halted and float(log.halt) < 0.0:
			log.halt = d.elapsed
		if br != null:
			if float(log.called) < 0.0:
				log.called = d.elapsed
			var st := br.stage()
			if st == WarBridge.Stage.CARRYING and float(log.carry) < 0.0:
				log.carry = d.elapsed
				log.crew_n = br.crew().alive()
			if br.crew() != null and br.crew().lead().distance_to(WarField.TIMBER) < 1.5:
				log.timber_seen = true
			if st == WarBridge.Stage.BUILDING:
				if float(log.build) < 0.0:
					log.build = d.elapsed
					log.left_at_build = br.left()
				if not log.has("card"):
					var titles := PackedStringArray()
					for c: Dictionary in MissionInfo.panel_for(s.rules).cards:
						titles.append(String(c.title))
					log.card = titles
					log.spot = d.info_spot("bridge")
				if log.tag == "":
					for tg in d.tags():
						if String(tg.label).begins_with("BRIDGE 0:"):
							log.tag = tg.label
				if (log.planks as Array).is_empty() or (log.planks as Array)[-1] != br.planks_laid():
					(log.planks as Array).append(br.planks_laid())
			if st == WarBridge.Stage.STANDING and float(log.stand) < 0.0:
				log.stand = d.elapsed
		if float(log.stand) >= 0.0 and b.arrangement() == WarBattalion.COLUMN and lead.x > pit.center.x - core:
			log.col = true
		log.hv_t = float(log.hv_t) + DT if _hovering(s) > 0 else 0.0
		log.hv_max = maxf(float(log.hv_max), float(log.hv_t))
		if br != null and br.stage() == WarBridge.Stage.BUILDING and br.left() < 8.0:
			var look := _edge_look(br)  # (the best look of the last eight seconds: the builders step up a plank at a time)
			if (log.edge as Dictionary).is_empty() or int(look.near) + int(look.work) > int((log.edge as Dictionary).near) + int((log.edge as Dictionary).work):
				log.edge = look
		if lead.x > pit.center.x + core + 3.0 and float(log.cross) < 0.0:
			log.cross = d.elapsed)
	var br := _bridge(s)
	t.check(float(log.halt) >= 0.0 and d.bridge_calls.size() >= 1 and br != null, "the host halted at the pit across the ford and asked; a bridge was called")
	t.check(br != null and br.lip.x < pit.center.x and br.far.x > pit.center.x and absf(br.lip.y - s.fy) < 0.5 and absf(br.lip.distance_to(br.far) - 2.0 * float(s.rim)) < 1.0,
		"it spans the pit along the road (lip %s, far %s)" % [str(br.lip if br != null else Vector2.ZERO), str(br.far if br != null else Vector2.ZERO)])
	t.check(int(log.crew_n) == WarBridge.BRIDGE_CREW, "BRIDGE_CREW came from the block (%d)" % int(log.crew_n))
	t.check(log.timber_seen, "the crew walked to the timber pile at WarField.TIMBER")
	t.check(float(log.build) > float(log.carry) and float(log.stand) > float(log.build), "carrying, then building, then standing")
	var count := float(log.stand) - float(log.build)
	t.check(absf(count - WarBridge.BRIDGE_SECONDS) <= 0.4 and float(log.left_at_build) > WarBridge.BRIDGE_SECONDS - 0.3, "the countdown is 12 s from the timber's arrival (%.2f s, left %.2f at the start)" % [count, float(log.left_at_build)])
	t.check((log.card as PackedStringArray).has("The bridge") and (log.card as PackedStringArray).find("The bridge") == 1, "the Info Panel carries the bridge's card after the ram's while one builds (%s)" % str(log.card))
	t.check((log.spot as Dictionary).has("at") and (br == null or ((log.spot as Dictionary).at as Vector2).distance_to(br.ground_pos) < 0.01), "and its picture is the bridge")
	t.check(String(log.tag) != "", "the countdown tag is shown while it builds (%s)" % String(log.tag))
	var planks: Array = log.planks
	var one_by_one := planks.size() >= 6
	for i in range(1, planks.size()):
		one_by_one = one_by_one and int(planks[i]) == int(planks[i - 1]) + 1
	t.check(one_by_one and br != null and int(planks[-1]) >= br.plank_total() - 1 and br.planks_laid() == br.plank_total(), "the planks are laid one by one (%s)" % str(planks))
	t.check(float(log.cross) > 0.0 and log.col, "the block crossed in column (at %.1f s)" % float(log.cross))
	t.check(float(log.hv_max) <= 0.5 and int(s.tally.n) == 0 and pit.fallen == 0, "nobody hovered over the open pit for more than 0.5 s (%.1f s) and none fell (%d by the pit)" % [float(log.hv_max), int(s.tally.n)])
	var edge: Dictionary = log.edge
	t.check(not edge.is_empty() and int(edge.near) == WarBridge.BRIDGE_CREW and int(edge.left) >= 1 and int(edge.right) >= 1 and int(edge.work) >= 3,
		"the four builders stand at the edge of the planks, on both sides of the line, with the work clip (%s)" % str(edge))
	var free := _free_crossing()
	var delay := float(log.cross) - free
	var budget := (float(log.build) - float(log.halt)) + WarBridge.BRIDGE_SECONDS + 20.0
	t.check(float(log.cross) > 0.0 and free > 0.0 and delay <= budget, "doing nothing: across within the pit's own way (%.1f s) + carry + 12 s + 20 s (%.1f late of %.1f)" % [free, delay, budget])
	t.check(float(log.stall_max) < 60.0, "and no stall over 60 s (longest %.1f s)" % float(log.stall_max))
	t.check(br != null and grid.walkable(Vector2(pit.center.x, s.fy)) and not grid.walkable(Vector2(pit.center.x, s.fy + 2.4)), "the strip over the pit is open ground and the pit beside it is still shut")
	t.check(not b.halted and not d._hz_detours.has(b) and not b.force_column, "afterwards the block is not halted, not in column by force, not stuck")
	t.check(d.crowd.soldiers.size() > 0 and _hovering(s) == 0, "every figure of the host is on firm ground")
	HM._drop(s, [pit])


## The same march with no pit: seconds until the block's lead stands as far east as the host-crosses scene's crossing line.
static func _free_crossing() -> float:
	var s := _scene(4.0, false)
	var d: CrusadeDirector = s.d
	var b: WarBattalion = s.b
	var at := -10.5 + 4.0 * SolarisPit.FALL_SHARE + 3.0
	var when := {"t": -1.0}
	TD._run(s, 120.0, func() -> void:
		if b.lead().x > at and float(when.t) < 0.0:
			when.t = d.elapsed)
	HM._drop(s, [])
	return float(when.t)


## The builders' stand at the edge of the planks: how many of the crew are within 1.6 along and 1.0 across of the front rank's post, how many on each side of the line, how many show the work clip.
static func _edge_look(br: WarBridge) -> Dictionary:
	var out := {"near": 0, "left": 0, "right": 0, "work": 0}
	if br.crew() == null:
		return out
	var d := (br.far - br.lip).normalized()
	var perp := Vector2(-d.y, d.x)
	var post := br.stand_at()
	for p in br.crew().members():
		if not is_instance_valid(p) or not p.is_alive():
			continue
		var rel: Vector2 = p.ground_pos - post
		if absf(rel.dot(d) + 0.45) <= 1.9 and absf(rel.dot(perp)) <= 1.0:
			out.near = int(out.near) + 1
			if rel.dot(perp) < -0.05:
				out.left = int(out.left) + 1
			if rel.dot(perp) > 0.05:
				out.right = int(out.right) + 1
		if p.crew_show_left > 0.0 and p.crew_anim == 14:
			out.work = int(out.work) + 1
	return out


## Whether `g` is on the deck as drawn, written out: 1.0 either side of the line from lip to far, from 0.7 short of the near lip to 0.7 past the far one; while the planks are still being laid
## only as far as they reach (their share of the whole).
static func _on_deck(br: WarBridge, g: Vector2) -> bool:
	if br == null or not br.live():
		return false
	var d := (br.far - br.lip).normalized()
	var rel := g - br.strip_a()  # (the drawn planks run from strip_a to strip_b: END_REACH past each lip, more where the way meets the hole aslant)
	var total := br.strip_a().distance_to(br.strip_b())
	var share := 1.0 if br.stage() == WarBridge.Stage.STANDING else float(br.planks_laid()) / float(br.plank_total())
	return absf(rel.dot(Vector2(-d.y, d.x))) <= 1.0 and rel.dot(d) >= 0.0 and rel.dot(d) <= total * share


## How many living figures of the war stand over the pit as DRAWN (radius x 1.06, written out) and not on the deck as drawn.
static func _hovering(s: Dictionary, only := {}) -> int:
	var br := _bridge(s)
	var pit: SolarisPit = s.pit
	var n := 0
	for p: Person in (s.d as CrusadeDirector).crowd.soldiers:
		if not only.is_empty() and (not is_instance_valid(p) or not only.has(p.get_instance_id())):
			continue
		if is_instance_valid(p) and p.is_alive() and p.ground_pos.distance_to(pit.center) <= pit.radius * 1.06 and not _on_deck(br, p.ground_pos):
			n += 1
	return n


## Blows: a Smite (lightning) takes 1 hp, three casts wreck it, a fire kind wrecks it at once; the pit's own taking and melee never hurt it.
static func _hits(t) -> void:
	var s := _scene()
	var d: CrusadeDirector = s.d
	t.check(_until(s, WarBridge.Stage.BUILDING, 90.0), "(a bridge in BUILDING for the blows)")
	var br := _bridge(s)
	if br == null:
		HM._drop(s, [s.pit])
		return
	var f: EnemyField = d.crowd._field
	var before := br.left()
	t.check(f.in_radius(br.ground_pos, 1.0).has(br), "the powers find it in the EnemyField")
	f.kill(br, &"lightning", br.ground_pos)
	t.check(br.hp_left() == WarBridge.BRIDGE_HP - 1 and br.stage() == WarBridge.Stage.BUILDING, "a Smite on the BUILDING bridge takes 1 hp (%d left)" % br.hp_left())
	f.kill(br, &"lightning", br.ground_pos)
	t.check(br.hp_left() == WarBridge.BRIDGE_HP - 1, "a second blow of the same instant counts once")
	_go(s, 0.6)
	f.kill(br, &"lightning", br.ground_pos)
	t.check(br.hp_left() == 1 and br.stage() == WarBridge.Stage.BUILDING, "the second cast: 1 hp left")
	f.kill(br, &"pit", br.ground_pos)
	f.kill(br, &"frenzy", br.ground_pos)
	t.check(br.hp_left() == 1, "the pit's taking and a blade never hurt it")
	_go(s, 0.6)
	f.kill(br, &"lightning", br.ground_pos)
	t.check(br.stage() == WarBridge.Stage.WRECKED and not br.is_alive(), "three casts wreck it")
	t.check(d.crowd._grid.walkable(Vector2(s.pit.center.x, s.fy)) == false, "a wrecked bridge leaves the pit shut")
	HM._drop(s, [s.pit])
	# fire at once
	var s2 := _scene()
	t.check(_until(s2, WarBridge.Stage.BUILDING, 90.0), "(another bridge in BUILDING)")
	var b2 := _bridge(s2)
	if b2 != null:
		(s2.d as CrusadeDirector).crowd._field.kill(b2, &"fire", b2.ground_pos)
		t.check(b2.stage() == WarBridge.Stage.WRECKED and b2.hp_left() == WarBridge.BRIDGE_HP, "a fire cast wrecks it at once")
		t.check(HM._banners(s2, CrusadeDirector.BANNER_BRIDGE_BROKEN) >= 1, "and it is told")
	HM._drop(s2, [s2.pit])


## Kills everything an area query of a power gives, as the powers do (one cast: `serial` is the cast's number).
static func _blow(s: Dictionary, found: Array[DummyEnemy], kind := &"lightning") -> void:
	var d: CrusadeDirector = s.d
	d._cast_no += 1
	for e in found:
		d.crowd._field.kill(e, kind, Vector2.ZERO)


## Z3 item 3 (spec §6: "any damaging power on it"): a blow whose area touches ANY part of the deck counts, whatever shape the power asks the field with; once a cast, 1 of 3 hp.
static func _whole_deck(t) -> void:
	var s := _scene()
	var d: CrusadeDirector = s.d
	var f: EnemyField = d.crowd._field
	t.check(f.wide.is_empty(), "no bridge: the field has no wide body, its queries are the scans they always were")
	t.check(_until(s, WarBridge.Stage.STANDING, 120.0), "(a standing bridge for the blows off its middle)")
	var br := _bridge(s)
	if br == null:
		HM._drop(s, [s.pit])
		return
	var u := br.dir()
	var v := Vector2(-u.y, u.x)
	var near := br.strip_a() + u * 0.3  # (a third of a unit onto the planks, well off the bridge's middle)
	var end := br.strip_b() - u * 0.3
	var probes := {
		"a circle over the near end": func() -> Array[DummyEnemy]: return f.in_radius(near - u * 0.6, 0.6),
		"a circle beside the far end that laps one plank": func() -> Array[DummyEnemy]: return f.in_radius(end + v * 1.5, 0.6),
		"a box over the far end": func() -> Array[DummyEnemy]: return f.in_rect(Rect2(end - Vector2(0.4, 0.4), Vector2(0.8, 0.8))),
		"boxes, one over the near end": func() -> Array[DummyEnemy]: return f.in_rects([Rect2(near + Vector2(0.0, 9.0), Vector2.ONE), Rect2(near - Vector2(0.4, 0.4), Vector2(0.8, 0.8))] as Array[Rect2]),
		"a lane across the far end": func() -> Array[DummyEnemy]: return f.in_lane(end - v * 4.0, v, 0.3, 0.0, 8.0),
		"a cone at the near end": func() -> Array[DummyEnemy]: return f.in_cone(near - u * 2.5, u, 2.6, 0.5),
	}
	for what: String in probes:
		br._hp = WarBridge.BRIDGE_HP
		_go(s, 0.6)
		_blow(s, (probes[what] as Callable).call())
		t.check(br.hp_left() == WarBridge.BRIDGE_HP - 1, "%s counts as one blow (%d hp left)" % [what, br.hp_left()])
	br._hp = WarBridge.BRIDGE_HP
	_go(s, 0.6)
	_blow(s, f.in_radius(end + v * 1.7, 0.6))
	_blow(s, f.in_lane(end + u * 1.0 - v * 4.0, v, 0.3, 0.0, 8.0))
	t.check(br.hp_left() == WarBridge.BRIDGE_HP, "a blow that stops short of the planks does not count (%d hp left)" % br.hp_left())
	_blow(s, f.in_radius(near, 0.6))
	d._cast_no -= 1
	_go(s, 0.6)
	_blow(s, f.in_radius(end, 0.6))
	t.check(br.hp_left() == WarBridge.BRIDGE_HP - 1, "two areas of one cast count once (%d hp left)" % br.hp_left())
	var one := 0
	for e in f.in_radius(br.ground_pos, 6.0):
		one += 1 if e == br or e is WarBridge.DeckPart else 0
	t.check(one == 1, "however much of the deck an area covers, the bridge is in its answer once (%d)" % one)
	t.check(not f.fighters_in_radius(near, 0.6).any(func(e: DummyEnemy) -> bool: return not e is Person), "the war's own looks do not see the deck")
	_go(s, 0.6)
	_blow(s, f.in_radius(near, 0.6))
	_go(s, 0.6)
	_blow(s, f.in_radius(end, 0.6))
	t.check(br.stage() == WarBridge.Stage.WRECKED and f.wide.is_empty(), "three casts on its ends wreck it, and the field forgets the deck")
	HM._drop(s, [s.pit])


## The powers that carry their catch (the tornado, the wave) move whatever a query gave them: the bridge stays where it was built, and takes the one blow at the end.
static func _deck_kept_in_place(t) -> void:
	var s := _scene()
	var d: CrusadeDirector = s.d
	var f: EnemyField = d.crowd._field
	t.check(_until(s, WarBridge.Stage.STANDING, 120.0), "(a standing bridge for the wave)")
	var br := _bridge(s)
	if br == null:
		HM._drop(s, [s.pit])
		return
	var mid := (br.lip + br.far) * 0.5
	var caught := f.in_radius(mid, 1.0).filter(func(e: DummyEnemy) -> bool: return not e is Person)
	for e: DummyEnemy in caught:
		e.ground_pos += Vector2(0.0, 7.0)
		e.state = DummyEnemy.State.PULLED
		e.z_index = 9
	_go(s, 0.3)
	t.check(caught.size() == 1 and br.ground_pos.distance_to(mid) < 0.001 and br.z_index == 0, "a wave that carries its catch off does not carry the bridge (%s, z %d)" % [str(br.ground_pos - mid), br.z_index])
	_blow(s, f.in_radius(br.strip_b(), 0.4))
	t.check(br.hp_left() == WarBridge.BRIDGE_HP - 1, "and it is hit where it stands")
	var thaws := {"n": 0}
	f.freeze_radius(br.strip_a(), 0.5, 1.0, func(e: DummyEnemy) -> void:
		if not e is Person:
			thaws.n += 1)
	_go(s, 1.3)
	t.check(int(thaws.n) == 1, "ice on the deck runs out as on anyone (its burst is the frost's blow) (%d)" % int(thaws.n))
	HM._drop(s, [s.pit])


## The powers that look with a shape of their own (Heaven Splitter's fissures, the dragon's breath, the decree's lines, burning ground) ask the field for the deck too.
static func _own_shapes(t) -> void:
	var s := _scene()
	var d: CrusadeDirector = s.d
	var f: EnemyField = d.crowd._field
	t.check(f.wide_in(PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])).is_empty(), "no bridge: no deck in any shape")
	t.check(_until(s, WarBridge.Stage.STANDING, 120.0), "(a standing bridge for the fire)")
	var br := _bridge(s)
	if br == null:
		HM._drop(s, [s.pit])
		return
	var at := br.strip_b() - br.dir() * 0.4
	var heat := {}
	var patch := GroundFire.new(at + Vector2(-br.dir().y, br.dir().x) * 1.3, 0.7, 5)
	for i in ceili((GroundFire.BURN_KILL + 0.3) / 0.25):
		GroundFire.scorch(f, [patch], heat, 0.25)
	t.check(br.stage() == WarBridge.Stage.WRECKED, "burning ground that laps the deck's end burns it down as it kills a man (%.1f s)" % GroundFire.BURN_KILL)
	HM._drop(s, [s.pit])
	var s2 := _scene()
	t.check(_until(s2, WarBridge.Stage.STANDING, 120.0), "(another for the cone)")
	var b2 := _bridge(s2)
	if b2 != null:
		var f2: EnemyField = (s2.d as CrusadeDirector).crowd._field
		var u := b2.dir()
		var v := Vector2(-u.y, u.x)
		var from := b2.ground_pos + v * 5.0
		var aim := (b2.strip_b() - u * 0.2 - from).normalized()
		_blow(s2, f2.wide_in(EnemyField.cone_poly(from, aim, 7.0, 0.06)))
		t.check(b2.hp_left() == WarBridge.BRIDGE_HP - 1, "a narrow beam over the deck's far end touches it")
		_blow(s2, f2.wide_in(EnemyField.cone_poly(from, aim.rotated(PI), 7.0, 0.06)))
		_blow(s2, f2.wide_in(EnemyField.strip_poly(from, from + u * 6.0, 1.0)))
		_go(s2, 0.6)
		t.check(b2.hp_left() == WarBridge.BRIDGE_HP - 1, "one the other way, or a strip beside it, does not")
		_blow(s2, f2.wide_in(EnemyField.strip_poly(b2.far - v * 3.0, b2.far + v * 3.0, 0.1)))
		t.check(b2.hp_left() == WarBridge.BRIDGE_HP - 2, "a thin line across it does")
	HM._drop(s2, [s2.pit])


## An Ember cast at `at` in the staged world, to the end of its fall.
static func _ember(s: Dictionary, at: Vector2) -> EmberFx:
	var ctx: FxContext = (s.bf as Battlefield).ctx
	ctx.rules = s.rules
	ctx.crowd = s.crowd
	(s.d as CrusadeDirector).cast_begin("ember", at)
	var fx: EmberFx = FxTimeline.cast(load("res://src/fx/ruin/ember.gd"), ctx, at)
	fx._process(EmberFx.T_LAND + 0.05)
	return fx


## Z3 item 2 (spec §6: "fire burns it"): an Ember whose point is on the deck burns the bridge down, with a man under it or without; one on a man beside the bridge is that man's.
static func _ember_on_deck(t) -> void:
	for with_man: bool in [false, true]:
		var s := _scene()
		var d: CrusadeDirector = s.d
		t.check(_until(s, WarBridge.Stage.STANDING, 120.0), "(a standing bridge for the Ember)")
		var br := _bridge(s)
		if br == null:
			HM._drop(s, [s.pit])
			continue
		var u := br.dir()
		var v := Vector2(-u.y, u.x)
		var at := br.strip_b() - u * 0.8 + v * 0.4
		var men: Array[Person] = []
		for p: Person in d.crowd.soldiers:
			if is_instance_valid(p) and p.is_alive() and not p.parked and p.side == WarSquad.SIDE_HALCYON and men.size() < 2:
				men.append(p)
		if with_man:
			men[0].ground_pos = at
			men[0]._sync_position()
		else:
			t.check(d.crowd._field.fighters_in_radius(at, EmberFx.PERSON_R).is_empty(), "(nobody stands under the spark)")
		# beside it: a man off the deck, within the spark's reach of him and not of the deck
		var off := br.strip_b() + u * 1.2
		men[1].ground_pos = off
		men[1]._sync_position()
		var beside := _ember(s, off)
		t.check(beside.victim == men[1] and br.stage() == WarBridge.Stage.STANDING, "an Ember on a man beside the bridge is his (as ever), the bridge stands")
		beside.free()
		t.check(br.stage() == WarBridge.Stage.STANDING and d.ember_deck(at) == at, "(the point is on the deck)")
		var fx := _ember(s, at)
		t.check(br.stage() == WarBridge.Stage.WRECKED and fx.lit, "an Ember on the deck %s burns the bridge down" % ("with a man under it" if with_man else "with nobody there"))
		t.check(HM._banners(s, CrusadeDirector.BANNER_BRIDGE_BROKEN) == 1 and d.ember_deck(at) == Vector2.INF, "it is told, and there is no deck there any more")
		fx.free()
		HM._drop(s, [s.pit])


## The planks laid so far are a deck too: the powers and the Ember find them, not the open hole beyond them; planks that wait for a new crew are no safer.
static func _ember_on_a_half_deck(t) -> void:
	var s := _scene()
	var d: CrusadeDirector = s.d
	var f: EnemyField = d.crowd._field
	t.check(_until(s, WarBridge.Stage.BUILDING, 90.0), "(a bridge in BUILDING)")
	var br := _bridge(s)
	if br == null:
		HM._drop(s, [s.pit])
		return
	_go(s, 5.0)
	var u := br.dir()
	var past := br.edge() + u * 1.5
	t.check(br.planks_laid() > 0 and br.planks_laid() < br.plank_total() and d.ember_deck(past) == Vector2.INF, "past the last plank there is no deck (%d of %d)" % [br.planks_laid(), br.plank_total()])
	_blow(s, f.in_radius(br.strip_a() + u * 0.2, 0.3))
	t.check(br.hp_left() == WarBridge.BRIDGE_HP - 1, "a blow on the first planks counts while it is built")
	for p in br.crew().members().duplicate():
		f.kill(p, &"frenzy", p.ground_pos)
	_go(s, 0.3)
	t.check(br.stage() == WarBridge.Stage.CALLED and br.planks_laid() > 0, "(its crew is dead, the planks lie)")
	var at := br.strip_a() + u * 0.4
	var fx := _ember(s, at)
	t.check(br.stage() == WarBridge.Stage.WRECKED and fx.lit, "an Ember on the planks laid burns them, crew or no crew")
	fx.free()
	HM._drop(s, [s.pit])


## Z3 item 1: over a crack (drawn in the ground, its node's z 4 there) the deck is drawn as over a pit: under every figure, the rail over them, never above by the crack's z.
static func _over_a_crack(t) -> void:
	var s := HM._stage(Vector2(-22.0, 8.0))
	var d: CrusadeDirector = s.d
	var b: WarBattalion = s.b
	var fy := (d.field as WarField).ford_y()
	if fy < 0.0:
		b.place_at(Vector2(-22.0, fy), Vector2.RIGHT)
	var r: Dictionary = d._routes[b]
	r.i = 1
	b.order(WarSquad.Order.MARCH, r.pts[1])
	var fis := HM._crack(s, Vector2(-10.5, fy - 8.0), Vector2(-10.5, fy + 8.0), 1.2)
	var got := {"br": null, "build": 0, "stand": 0, "bad": 0}
	var look := func(br: WarBridge) -> bool:  # (the deck node is a sibling of the figures: one z, and its sort key above every point of the planks)
		var deck: Node2D = br._deck
		var top := minf(Iso.ground_to_screen(br.strip_a()).y, Iso.ground_to_screen(br.strip_b()).y) - WarBridge.HALF * 32.0
		return deck.z_index == 0 and deck.get_parent() == br.get_parent() and deck.position.y < top and br._rail.z_index == 1 and br.z_index == 0
	TD._run(s, 150.0, func() -> void:
		fis.advance(DT)
		var br := d._bridge_of(fis._hazard_id)
		if br == null:
			return
		got.br = br
		if br.stage() == WarBridge.Stage.BUILDING or br.stage() == WarBridge.Stage.STANDING:
			got["build" if br.stage() == WarBridge.Stage.BUILDING else "stand"] += 1
			got.bad += 0 if look.call(br) else 1)
	t.check(int(got.build) > 0 and int(got.stand) > 0 and int(got.bad) == 0, "over a crack the deck lies under the men while it is built and while it stands (%d looks building, %d standing, %d wrong)" % [int(got.build), int(got.stand), int(got.bad)])
	if got.br != null and is_instance_valid(got.br):
		d.crowd._field.kill(got.br, &"fire", Vector2.ZERO)
		t.check((got.br as WarBridge).z_index == 0 and not (got.br as WarBridge)._deck.visible, "and its wreck sorts with the world over the crack")
	HM._drop(s, [fis])


## The whole crew dies: the countdown stops where it is, a new crew comes after BRIDGE_RETRY, the timber stays; the build goes on from where it stopped.
static func _crew_killed(t) -> void:
	var s := _scene()
	var d: CrusadeDirector = s.d
	t.check(_until(s, WarBridge.Stage.BUILDING, 90.0), "(a bridge in BUILDING for the crew's death)")
	var br := _bridge(s)
	if br == null:
		HM._drop(s, [s.pit])
		return
	_go(s, 4.0)
	var crew := br.crew()
	for p in crew.members().duplicate():
		d.crowd._field.kill(p, &"lightning", p.ground_pos)
	_go(s, 0.3)
	var stopped := br.left()
	t.check(br.stage() == WarBridge.Stage.CALLED and stopped < WarBridge.BRIDGE_SECONDS - 3.0, "the whole crew dead: the bridge goes back to CALLED with %.1f s left" % stopped)
	_go(s, 6.0)
	t.check(is_equal_approx(br.left(), stopped) and br.crew() == null, "the countdown stopped, no crew yet (%.2f)" % br.left())
	_go(s, 4.8)
	t.check(br.crew() != null and br.crew() != crew and br.crew().alive() >= 2, "a new crew arrives after BRIDGE_RETRY (10 s)")
	var started := br.left()
	_go(s, 3.0)
	t.check(br.left() < started - 1.0 or br.stage() == WarBridge.Stage.STANDING, "and the build goes on from the planks laid")
	t.check(_until(s, WarBridge.Stage.STANDING, 40.0), "it stands in the end")
	HM._drop(s, [s.pit])
	# A crew killed carrying: the timber stays where it fell, and the new crew goes to it there.
	var s2 := _scene()
	var d2: CrusadeDirector = s2.d
	var seen := {"ok": false}
	var got := _until(s2, WarBridge.Stage.CARRYING, 60.0)
	var b2 := _bridge(s2)
	t.check(got and b2 != null, "(a bridge in CARRYING)")
	if b2 != null:
		for i in 600:
			TD._run(s2, DT, func() -> void: (s2.pit as SolarisPit).advance(DT))
			if b2._carrying and b2.crew() != null and b2.crew().lead().distance_to(WarField.TIMBER) > 4.0:
				seen.ok = true
				break
		t.check(seen.ok, "the crew picked the timber up and carried it away from the pile")
		var fell_at := b2.crew().lead()
		for p in b2.crew().members().duplicate():
			d2.crowd._field.kill(p, &"lightning", p.ground_pos)
		TD._run(s2, 0.5)
		t.check(b2.stage() == WarBridge.Stage.CALLED and b2.timber_at().distance_to(fell_at) < 1.5 and b2.timber_at().distance_to(WarField.TIMBER) > 2.0,
			"the timber lies where it fell (%s), not at the pile" % str(b2.timber_at()))
		_go(s2, 10.5)
		var fresh := b2.crew()
		t.check(fresh != null and fresh.alive() >= 2, "a new crew came after the retry wait")
		var reached := {"ok": false}
		_go(s2, 30.0, func() -> void:
			if b2.crew() != null and b2.crew().lead().distance_to(b2.timber_at()) < 2.0 or b2.stage() == WarBridge.Stage.BUILDING:
				reached.ok = true)
		t.check(reached.ok, "which went to the timber where it lay")
		t.check(_until(s2, WarBridge.Stage.STANDING, 60.0), "and the bridge stands in the end")
	HM._drop(s2, [s2.pit])


## The pit ending mid-build: ABANDONED, the crew rejoins, the host goes on, nobody stuck.
static func _pit_ends(t) -> void:
	var s := _scene()
	var d: CrusadeDirector = s.d
	var b: WarBattalion = s.b
	var pit: SolarisPit = s.pit
	t.check(_until(s, WarBridge.Stage.BUILDING, 90.0), "(a bridge in BUILDING for the pit's end)")
	var br := _bridge(s)
	if br == null:
		HM._drop(s, [pit])
		return
	var crew := br.crew()
	_go(s, 3.0)
	pit.free()
	TD._run(s, 1.0)
	t.check(br.stage() == WarBridge.Stage.ABANDONED and br.crew() == null, "the pit ending mid-build gives ABANDONED and lets go of the crew")
	t.check(not crew.passive and crew.alive() > 0, "the crew is a squad of the line again")
	TD._run(s, 40.0)
	t.check(not b.halted and b.lead().x > -6.0, "the block went on across the ford (lead %s)" % str(b.lead()))
	t.check(crew.lead().x > -8.0 or crew.alive() == 0, "and the crew rejoined it (%s)" % str(crew.lead()))
	HM._drop(s, [])


## Wrecked with figures on it: everyone on the deck falls at once (a sanctum ring's spare or a champion's wounds guard against a power, not against missing ground), the strip is shut.
static func _wreck_drops(t) -> void:
	var s := _scene()
	var d: CrusadeDirector = s.d
	var pit: SolarisPit = s.pit
	t.check(_until(s, WarBridge.Stage.STANDING, 120.0), "(a standing bridge)")
	var br := _bridge(s)
	if br == null:
		HM._drop(s, [pit])
		return
	_go(s, 40.0)  # (the block is across)
	var spots := [-0.85, -0.5, -0.15, 0.15, 0.5, 0.85]
	var placed: Array[Person] = []
	var dir := (br.far - br.lip).normalized()
	var perp := Vector2(-dir.y, dir.x)
	var k := 0
	for p: Person in d.crowd.soldiers:
		if is_instance_valid(p) and p.is_alive() and k < spots.size() and p.side == WarSquad.SIDE_HALCYON:
			p.ground_pos = br.lip.lerp(br.far, 0.3 + 0.07 * float(k)) + perp * float(spots[k])
			p._sync_position()
			if k < 3:
				p.deathless = func(_q: Person, _kind: StringName) -> bool: return true  # (a ring's spare on the first three)
				p.deathless_all = true
			placed.append(p)
			k += 1
	var on_now := 0
	for p in placed:
		on_now += 1 if _on_deck(br, p.ground_pos) else 0
	var dead0 := int(s.tally.n)
	t.check(placed.size() == 6 and on_now == 6, "six figures set on the standing deck (%d on it as drawn)" % on_now)
	_go(s, 0.2)
	var alive_on := 0
	for p in placed:
		alive_on += 1 if p.is_alive() else 0
	t.check(alive_on == 6 and int(s.tally.n) == dead0, "the standing bridge takes none of them")
	for p in placed:
		p.ground_pos = br.lip.lerp(br.far, 0.5) + perp * float(spots[placed.find(p)])  # (the block's posts pulled some off: all six on the deck again)
		p._sync_position()
	var figs := {}  # (the figures on the field at the wreck, by instance id; a rank woken later is not one of them)
	for p: Person in d.crowd.soldiers:
		if is_instance_valid(p) and p.is_alive() and not p.parked:
			figs[p.get_instance_id()] = true
	d.crowd._field.kill(br, &"fire", br.ground_pos)
	var down := 0
	for p in placed:
		down += 0 if p.is_alive() else 1
	t.check(br.stage() == WarBridge.Stage.WRECKED and down == 6, "the wreck takes all six at once, the three with a ring's spare too (%d down)" % down)
	_go(s, 0.5)
	t.check(_hovering(s, figs) == 0, "and 0.5 s after it no figure stands over the hole (%d)" % _hovering(s, figs))
	# CW4 A4: the block's ranks walk up over the deck from behind (a column falls in on the move). A rank on the lip at the wreck walks out at the ranks' own STEP_PACE (I1: near a hole a rank walks
	# the ground itself), and one woken on the way is listed to walk out at the hazards' next look.
	var lip_s := (float(s.rim) - float(s.core)) / WarRanks.STEP_PACE + WarHazards.LOOK + 2.0 * DT
	_go(s, lip_s - 0.5)
	t.check(_hovering(s) == 0, "and %.2f s after it (the lip at a rank's pace, and a look) nobody at all, the ranks woken on the lip too (%d)" % [lip_s, _hovering(s)])
	t.check(not d.crowd._grid.walkable(Vector2(pit.center.x, s.fy)), "the strip is shut again")
	HM._drop(s, [pit])


## Figures at rest on the lip, between the fall line (0.9) and the drawn rim (1.06): at both lips, three of them ring-spared. They walk out, none teleports, none dies.
static func _lip_clear(t) -> void:
	var s := _scene()
	var d: CrusadeDirector = s.d
	var pit: SolarisPit = s.pit
	var placed: Array[Person] = []
	var spots := [Vector2(-3.8, -0.6), Vector2(-3.85, 0.7), Vector2(-3.9, 0.0), Vector2(3.8, -0.6), Vector2(3.85, 0.7), Vector2(3.9, 0.0)]
	for p: Person in d.crowd.soldiers:
		if is_instance_valid(p) and p.is_alive() and placed.size() < spots.size() and p.side == WarSquad.SIDE_HALCYON:
			p.ground_pos = pit.center + (spots[placed.size()] as Vector2)
			p._sync_position()
			if placed.size() % 2 == 0:
				p.deathless = func(_q: Person, _kind: StringName) -> bool: return true
				p.deathless_all = true
			placed.append(p)
	var rim := float(s.rim)
	var in_band := 0
	for p in placed:
		var dist := p.ground_pos.distance_to(pit.center)
		in_band += 1 if dist > pit.radius * 0.9 and dist <= rim else 0
	t.check(placed.size() == 6 and in_band == 6, "six figures rest on the lip between the fall line and the drawn rim (%d)" % in_band)
	var last := {}
	for p in placed:
		last[p.get_instance_id()] = p.ground_pos
	var jump := {"max": 0.0}
	_go(s, 1.5, func() -> void:
		for p in placed:
			if is_instance_valid(p):
				jump.max = maxf(float(jump.max), p.ground_pos.distance_to(last[p.get_instance_id()]))
				last[p.get_instance_id()] = p.ground_pos)
	var still := 0
	var dead := 0
	for p in placed:
		still += 1 if p.is_alive() and p.ground_pos.distance_to(pit.center) <= rim else 0
		dead += 0 if p.is_alive() else 1
	t.check(still == 0 and dead == 0 and int(s.tally.n) == 0, "1.5 s on, nobody rests inside the drawn rim (%d), none fell (%d dead, %d by the pit)" % [still, dead, int(s.tally.n)])
	t.check(float(jump.max) <= 0.4, "they walked out: no step of more than 0.4 in a 0.1 s frame (%.3f)" % float(jump.max))
	t.check(_hovering(s) == 0, "and the drawn count of the field is 0")
	HM._drop(s, [pit])


## The same on a crack's lip: between the fall line (0.9 of the half-width) and the drawn width.
static func _crack_lip_clear(t) -> void:
	var s := HM._stage(Vector2(-22.0, 8.0))
	var d: CrusadeDirector = s.d
	var fy := (d.field as WarField).ford_y()
	var fis := HM._crack(s, Vector2(-10.0, fy - 6.0), Vector2(-10.0, fy + 6.0), 1.2)
	TD._run(s, 0.3)
	var p: Person = (s.figs as Array)[0]
	var at := Vector2(-10.0 + 1.15, fy)  # (1.15 off the spine: past the fall line 1.08, inside the drawn 1.2)
	p.ground_pos = at
	p._sync_position()
	p.hold_ground()  # (he stands where he is: at rest on the lip)
	var put := absf(p.ground_pos.x - -10.0)
	TD._run(s, 0.4)  # (clear of the drawn width in well under 1.5 s; after that the figure's own way is its squad's business)
	var off := absf(p.ground_pos.x - -10.0)
	t.check(put > 1.08 and put <= 1.2 and p.is_alive() and off > 1.2, "a figure on the crack's lip (%.2f off) walked clear of the drawn width (%.2f) and lived" % [put, off])
	HM._drop(s, [fis])


## Wrecked before the host is across: the strip is hazard ground again, the block stays outside the pit and asks anew.
static func _wreck_halts(t) -> void:
	var s := _scene()
	var d: CrusadeDirector = s.d
	var b: WarBattalion = s.b
	var pit: SolarisPit = s.pit
	var crew_ids := {"list": []}
	t.check(_until(s, WarBridge.Stage.STANDING, 120.0, func() -> void:
		var live := _bridge(s)
		if live != null and live.crew() != null:
			crew_ids.list = live.crew().members().duplicate()), "(a standing bridge, the block not yet on it)")
	var br := _bridge(s)
	if br == null:
		HM._drop(s, [pit])
		return
	var mid := Vector2(pit.center.x, s.fy)
	t.check(d.crowd._grid.walkable(mid), "(the strip is open while it stands)")
	var calls := d.bridge_calls.size()
	d.crowd._field.kill(br, &"fire", br.ground_pos)
	_go(s, 25.0)
	t.check(not d.crowd._grid.walkable(mid), "wrecked: the strip is unwalkable again")
	var block_dead := 0
	for p: Person in s.figs:
		block_dead += 0 if p.is_alive() or (crew_ids.list as Array).has(p) else 1  # (the four builders stood on the deck and fell with it)
	t.check(b.lead().x < pit.center.x - float(s.rim) and _hovering(s) == 0 and block_dead == 0, "the block waits outside the pit (lead %s), nobody over the hole, none of the block fell (%d)" % [str(b.lead()), block_dead])
	t.check(d.bridge_calls.size() > calls and _bridge(s) != br, "and it asked anew: a new bridge (%d new asks)" % (d.bridge_calls.size() - calls))
	HM._drop(s, [pit])


## The ram's road crosses a pit no block asked about: the ram halts at the lip and calls the bridge itself, then rolls over it.
static func _engine_asks(t) -> void:
	var s := _scene()
	var d: CrusadeDirector = s.d
	var b: WarBattalion = s.b
	var pit: SolarisPit = s.pit
	d._routes.erase(b)
	b.place_at(Vector2(-40.0, 8.0), Vector2.RIGHT)
	b.order(WarSquad.Order.HOLD, b.lead())  # (the block is far away and asks for nothing)
	var ram: WarRam = d.ram
	ram._s = 11.0
	ram.ground_pos = CrusadeDirector._road_at(d.field.road(), 11.0)
	var log := {"held": false, "over": false, "engine_call": false}
	_go(s, 150.0, func() -> void:
		if d._hz_hold.get(ram.get_instance_id(), false):
			log.held = true
		for c: Dictionary in d.bridge_calls:
			if not c.has("mover"):
				log.engine_call = true
		var br := _bridge(s)
		if br != null and ram.ground_pos.x > br.far.x + 0.5:
			log.over = true)
	t.check(log.held and log.engine_call and _bridge(s) != null, "no block asked: the ram halted at the lip and called the bridge itself")
	t.check(log.over and int(s.tally.n) == 0 and not ram.wrecked(), "and rolled over it once it stood, without falling (%d by the pit)" % int(s.tally.n))
	HM._drop(s, [pit])


## Our side's bridge: one of our squads marches across the pit with no way round; our crew (the same class, our timber by the wall) builds it and our squad crosses.
static func _ours_bridge(t) -> void:
	var s := _scene()
	var d: CrusadeDirector = s.d
	var b: WarBattalion = s.b
	var pit: SolarisPit = s.pit
	d._routes.erase(b)
	b.place_at(Vector2(-40.0, 8.0), Vector2.RIGHT)
	b.order(WarSquad.Order.HOLD, b.lead())  # (Halcyon's block waits far off, and so does the rest of the host: _host_waits)
	var mover: WarSquad = null
	for sq in d.ours:
		if sq.alive() >= 6 and not d._turned.has(sq) and mover == null:
			mover = sq
	t.check(mover != null, "(a squad of ours to march)")
	if mover == null:
		HM._drop(s, [pit])
		return
	for sq in (d.block_of(mover).members() if d.block_of(mover) != null else [mover]):
		d._role[sq] = "hold"  # (the block that asks is no donor: its crew comes from the line by our wall, nearer our timber)
	var blk := d.block_of(mover)
	var go: Variant = blk if blk != null else mover  # (our line stands in blocks: the block marches, never one member)
	d._routes.erase(go)
	d._go_at.erase(go)
	if blk != null:
		blk.place_at(Vector2(-3.0, s.fy), Vector2.LEFT)
	else:
		mover.snap(Vector2(-3.0, s.fy), Vector2.LEFT)
	go.order(WarSquad.Order.MARCH, Vector2(-24.0, s.fy))
	var lead_of := func() -> Vector2: return go.lead()
	var log := {"ask": false, "timber": false, "stand": false, "side": -1, "crew_ours": false, "over": false, "hover": 0}
	var men: int = go.alive_count()
	var all_over := func() -> bool:
		var n := 0
		for sq: WarSquad in (blk.members() if blk != null else [mover]):
			for p in sq.members():
				n += 1 if p.ground_pos.x < pit.center.x - float(s.core) - 1.0 else 0
			n += sq.alive_count() - sq.alive() if sq.ranks != null and _ranks_past(sq, pit.center.x - float(s.core) - 1.0) else 0
		return n == men
	var each := func() -> void:
		_host_waits(d)
		var br := _bridge(s)
		for c: Dictionary in d.bridge_calls:
			if int(c.get("side", -1)) == WarSquad.SIDE_OURS:
				log.ask = true
		if br != null:
			log.side = br.side
			if br.crew() != null:
				log.crew_ours = br.crew().side == WarSquad.SIDE_OURS and d.ours.has(br.crew())
				if br.crew().lead().distance_to(WarField.TIMBER_OURS) < 2.5:
					log.timber = true
			if br.stage() == WarBridge.Stage.STANDING:
				log.stand = true
		log.hover = maxi(int(log.hover), _hovering(s))
		if (lead_of.call() as Vector2).x < pit.center.x - float(s.core) - 1.0:
			log.over = true
	for i in 48:
		if all_over.call():
			break
		_go(s, 10.0, each)
	t.check(log.ask and int(log.side) == WarSquad.SIDE_OURS, "our squad halted at the pit and asked: the bridge is ours")
	t.check(log.crew_ours and log.timber, "its crew is ours and went to our timber by the wall (%s)" % str(log))
	t.check(log.stand and log.over, "it stood and our squad crossed it (lead %s)" % str(lead_of.call()))
	t.check(all_over.call(), "and every man of it, however wide it stands (%d of %d alive)" % [go.alive_count(), men])
	t.check(int(log.hover) == 0 and int(s.tally.n) == 0, "nobody hovered or fell (%d at most, %d by the pit)" % [log.hover, int(s.tally.n)])
	HM._drop(s, [pit])


## Whether every rank of `sq` stands west of `x`.
static func _ranks_past(sq: WarSquad, x: float) -> bool:
	for i in sq.ranks.size():
		if sq.ranks.is_living(i) and sq.ranks.world_of(i).x >= x:
			return false
	return true


## Keeps Halcyon's host where it stands: the bridge of ours is looked at alone. Left to itself the second wave's crossbows come within shot of the pit at about 140 s and shoot the crew off the
## half-built deck (before the Battle Line our crew was lent by a squad nearer our timber, and the bridge stood at 122 s).
static func _host_waits(d: CrusadeDirector) -> void:
	for sq in d.halcyon:
		var mover: Variant = d._mover(sq)
		d._routes.erase(mover)
		d._go_at.erase(mover)
		if sq.current_order != WarSquad.Order.HOLD:
			mover.order(WarSquad.Order.HOLD, mover.lead())


## The ram: it holds at the lip until the bridge stands, rolls over it, and holds again when it is wrecked (a ram on a wrecked bridge falls with it).
static func _ram_follows(t) -> void:
	var s := _scene()
	var d: CrusadeDirector = s.d
	var pit: SolarisPit = s.pit
	var ram: WarRam = d.ram
	ram._s = 11.0  # (a few units short of the pit's near lip, on the road's first leg)
	ram.ground_pos = CrusadeDirector._road_at(d.field.road(), 11.0)
	var log := {"held": -1.0, "over": false, "at_stand": -1.0}
	_go(s, 200.0, func() -> void:
		var br := _bridge(s)
		if br != null and br.stage() != WarBridge.Stage.STANDING and float(log.held) < 0.0 and d._hz_hold.get(ram.get_instance_id(), false):
			log.held = ram.road_progress()
		if br != null and br.stage() == WarBridge.Stage.STANDING and float(log.at_stand) < 0.0:
			log.at_stand = ram.road_progress()
		if br != null and ram.ground_pos.x > br.far.x + 0.5:
			log.over = true)
	t.check(float(log.held) > 0.0, "the ram held at the lip while the bridge was still to build (%.2f)" % float(log.held))
	t.check(log.over and pit.fallen == 0, "and rolled over once it stood; it did not fall (%d)" % pit.fallen)
	t.check(not ram.wrecked(), "the ram is whole")
	HM._drop(s, [pit])


## Sets the ram down on its road where the road passes `x`, at a stand (its place is its progress along the road).
static func _ram_at(d: CrusadeDirector, x: float) -> void:
	var road := d.field.road()
	var at := 0.0
	while at < d.ram.road_length() and CrusadeDirector._road_at(road, at).x < x:
		at += 0.02
	d.ram._s = at
	d.ram.ground_pos = CrusadeDirector._road_at(road, at)
	d.ram._sync_position()


## A scene with the ram on the standing bridge's middle and what the director told of it: {s, br, told, crew: those of its crew set down on firm ground}; br null when no bridge came.
static func _ram_on_the_deck() -> Dictionary:
	var s := _scene()
	var d: CrusadeDirector = s.d
	var out := {"s": s, "br": null, "told": [], "crew": []}
	if not _until(s, WarBridge.Stage.STANDING, 120.0):
		return out
	var br := _bridge(s)
	out.br = br
	d.rules.banner.connect(func(text: String) -> void: out.told.append(text))
	_ram_at(d, br.ground_pos.x)
	for p: Person in d.ram.crew:
		if is_instance_valid(p) and p.is_alive():
			p.ground_pos = br.lip - br.dir() * 1.5
			p._sync_position()
			out.crew.append(p)
	return out


## Z3: the bridge breaks under the ram: it goes down with the planks by its own wreck (the words, the step, no blow left), and out of the picture. Its crew on firm ground live.
static func _engine_goes_down(t) -> void:
	var o := _ram_on_the_deck()
	var s: Dictionary = o.s
	var d: CrusadeDirector = s.d
	var br: WarBridge = o.br
	t.check(br != null, "(a standing bridge under the ram)")
	if br == null:
		HM._drop(s, [s.pit])
		return
	var ram: WarRam = d.ram
	_go(s, 2.0 * DT)
	t.check(not ram.wrecked() and (s.pit as SolarisPit).over(ram.ground_pos) and ram.blows_left() == WarRam.RAM_BLOWS, "the ram stands on the planks over the pit, whole")
	var crew: Array = o.crew
	for p: Person in crew:
		p.ground_pos = br.lip - br.dir() * 1.5
	d.crowd._field.kill(br, &"fire", br.ground_pos)
	_go(s, 2.0 * DT)
	t.check(ram.wrecked() and ram.blows_left() == 0, "the bridge breaks: the ram is wrecked with it")
	t.check((o.told as Array).count(CrusadeDirector.BANNER_RAM_WRECKED) == 1 and bool(d._steps.ram), "told once, in the words of its own wreck (%s)" % str(o.told))
	var alive := 0
	for p: Person in crew:
		alive += 1 if p.is_alive() else 0
	t.check(not crew.is_empty() and alive == crew.size(), "its crew on firm ground live (%d of %d)" % [alive, crew.size()])
	t.check(ram._kind == &"pit" and ram.z_index == 0, "it falls as those who stood there do, no burnt wreck in the air (%s)" % ram._kind)
	HM._drop(s, [s.pit])


## On the lip, short of the fall line, it stays whole when the bridge breaks; and when the ground under it goes too, it goes.
static func _engine_on_the_lip(t) -> void:
	var o := _ram_on_the_deck()
	var s: Dictionary = o.s
	var d: CrusadeDirector = s.d
	var br: WarBridge = o.br
	if br == null:
		t.check(false, "(a standing bridge by the ram)")
		HM._drop(s, [s.pit])
		return
	var pit: SolarisPit = s.pit
	_ram_at(d, pit.center.x - float(s.core) - 0.15)
	t.check(not pit.over(d.ram.ground_pos) and d.ram.ground_pos.distance_to(pit.center) < float(s.rim), "(the ram stands on the lip, inside the drawn rim)")
	d.crowd._field.kill(br, &"fire", br.ground_pos)
	_go(s, 1.0)
	t.check(not d.ram.wrecked() and d.ram.blows_left() == WarRam.RAM_BLOWS, "the bridge breaks: the ram on the lip is whole")
	HM._drop(s, [pit])


## The hole closes under the bridge: it is abandoned, and the ram on it stands on firm ground.
static func _engine_when_the_pit_closes(t) -> void:
	var o := _ram_on_the_deck()
	var s: Dictionary = o.s
	var d: CrusadeDirector = s.d
	var br: WarBridge = o.br
	if br == null:
		t.check(false, "(a standing bridge under the ram)")
		HM._drop(s, [s.pit])
		return
	_go(s, 2.0 * DT)
	(s.pit as SolarisPit).free()
	s.pit = null
	TD._run(s, 1.0)
	t.check(br.stage() == WarBridge.Stage.ABANDONED and not d.ram.wrecked() and d.ram.blows_left() == WarRam.RAM_BLOWS, "the pit closes: the bridge is abandoned, the ram on it is whole")
	HM._drop(s, [])


## A pit, then a crack, that opens right under the ram takes it by the same rule (until Z3 it took one blow and hung over the hole).
static func _hole_under_an_engine(t) -> void:
	for kind: String in ["pit", "crack"]:
		var s := HM._stage(Vector2(-22.0, 8.0))
		var d: CrusadeDirector = s.d
		_ram_at(d, -4.0)  # (far from the block, so that no one else asks for a bridge)
		var at := d.ram.ground_pos
		var told := []
		d.rules.banner.connect(func(text: String) -> void: told.append(text))
		var hole: Node2D = HM._pit(s, at, 2.0) if kind == "pit" else HM._crack(s, at - Vector2(0.0, 4.0), at + Vector2(0.0, 4.0), 1.2)
		TD._run(s, 0.6, func() -> void: hole.call(&"advance", DT))
		t.check(d.ram.wrecked() and d.ram._kind == &"pit" and told.count(CrusadeDirector.BANNER_RAM_WRECKED) == 1, "a %s under the ram takes it down, told once (%d blows left, %s)" % [kind, d.ram.blows_left(), str(told)])
		t.check(d._bridges.is_empty(), "and a fallen ram asks for no bridge over it")
		HM._drop(s, [hole])


## Each engine's sink() is its own wreck, told once, drawn falling; one wrecked already over the hole goes down too and is told no second time.
static func _every_engine_sinks(t) -> void:
	var road := PackedVector2Array([Vector2.ZERO, Vector2(20.0, 0.0)])
	var ram := WarRam.new().setup(null, null, road)
	var tower := WarTower.new().setup_tower(null, null, road, Vector2(22.0, 0.0))
	var cat := WarCatapult.new().setup(null, null, road, Vector2(10.0, 0.0), null)
	for row: Array in [[ram, ram.ram_wrecked, "ram"], [tower, tower.tower_wrecked, "tower"], [cat, cat.catapult_wrecked, "catapult"]]:
		var eng: DummyEnemy = row[0]
		var told := [0]
		(row[1] as Signal).connect(func() -> void: told[0] += 1)
		eng.call(&"sink", eng.ground_pos + Vector2(1.0, 0.0))
		eng.call(&"sink", eng.ground_pos + Vector2(1.0, 0.0))
		t.check(eng.call(&"wrecked") and int(eng.call(&"blows_left")) == 0 and told[0] == 1 and eng._kind == &"pit", "the %s goes down once, by its own wreck (%d told)" % [row[2], told[0]])
	var burnt := WarRam.new().setup(null, null, road)
	burnt._wreck()
	burnt.call(&"sink", Vector2(1.0, 0.0))
	t.check(burnt._kind == &"pit", "a wreck that burns over the hole goes down as well")
	for n: Node in [ram, tower, cat, burnt]:
		n.free()


## The cues are existing one-shots of the catalog; no loop.
static func _sounds(t) -> void:
	var ok := true
	for k: StringName in [WarSound.BRIDGE_PLANK, WarSound.BRIDGE_STANDS, WarSound.BRIDGE_BREAKS]:
		ok = ok and WarSound.CUES.has(k) and Sfx.CATALOG.has((WarSound.CUES[k] as Array)[0])
	t.check(ok, "the plank, the standing and the breaking are existing catalog cues")
