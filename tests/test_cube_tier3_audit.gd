extends RefCounted
## Every Tier 3 key of the six god types in The Elder Tree's maze (cube_t3; Cube higher Awakens Task 13). The probe is
## `behaviour_check --scenario=cube_t3 --case=probe --god=<type>:3`; the findings table is in the task's report. Real effects through Rules.cast on an
## FxStage context. A case of a key that misbehaved asserts the Cube rule's outcome beside a control without it (Task 15).

const CR := preload("res://tests/cube_rig.gd")
const FreedLog := preload("res://tests/freed_log.gd")
const CP := preload("res://tests/test_cube_party.gd")
const CW := preload("res://tests/test_cube_powers.gd")
const FxStage := preload("res://tests/fx_stage.gd")
const CUBE_KIT := preload("res://tools/dev/routes/cube_kit.gd")
const KEYS := ["solaris", "dragon", "guise", "walker", "unseen", "dreamless", "deep", "mirror", "erase", "disorder", "clearmind", "saint"]
const STEP := 1.0 / 30.0


static func run(t) -> void:
	GodTree.dev_fill = true
	_all_keys(t)
	_cast_clean(t)
	_erase_walls(t)
	_deep_carry(t)
	_deep_lambda(t)
	_solaris(t)
	_disorder(t)
	_dreamless_light(t)
	_clearmind_light(t)
	GodTree.dev_fill = false
	City.use(&"aldermere")


static func _all_keys(t) -> void:
	var keys: Array[String] = []
	for type: String in GodTree.RING:
		for key in GodTree.keys_for(type, 3):
			if not GodTree.keys_for(type, 2).has(key):
				keys.append(String(key))
	var want: Array[String] = []
	want.assign(KEYS)
	keys.sort()
	want.sort()
	t.check(keys == want, "the audit's keys are the six types' Tier 3 (%s)" % ",".join(keys))


## The Elder Tree with the gates its west door's plan raises, one party of three soldiers (bearer, breaker) from that door, 3 s in, and a real-effect caster.
static func _world(key: String) -> Dictionary:
	var s := CR.world("cube_t3", PackedStringArray([key]))
	var d: CubeDirector = s.d
	var bf := FxStage.make(7)
	bf.ctx.env = s.env
	bf.ctx.field = s.field
	bf.ctx.crowd = s.crowd
	bf.ctx.rules = s.rules
	bf.ctx.field.bounds = City.current().map()
	s["bf"] = bf
	var rules: Rules = s.rules
	rules.free_play = true
	var ctx := bf.ctx
	rules.caster = func(sc: GDScript, g: Vector2, e: Dictionary) -> FxTimeline:
		return FxTimeline.cast(sc, ctx, g, e)
	CR.wave(s, [{"entrance": 0, "soldiers": 3, "bearer": true, "breaker": true}] as Array[Dictionary])
	d.lone = true
	for g: int in CUBE_KIT.plan_gates("cube_t3", [0]):
		d.toggle_gate(g)
	d.begin()
	CP._run(s, 3.0)
	s["party"] = d.party()
	return s


static func _done(s: Dictionary) -> void:
	CR.done(s)
	FxStage.drop(s.bf)


static func _cast(s: Dictionary, at: Vector2, extra := {}) -> FxTimeline:
	return (s.rules as Rules).cast(0, at, extra)


## Steps the night, the effect, and whatever the effect leaves that runs on frames (particles, a Solaris pit).
static func _play(s: Dictionary, fx: FxTimeline, seconds: float, each := Callable()) -> void:
	var rules: Rules = s.rules
	var crowd: Crowd = s.crowd
	var bf: Battlefield = s.bf
	for i in int(roundf(seconds / STEP)):
		rules.advance(STEP)
		crowd.step_people(STEP)
		if is_instance_valid(fx) and not fx.finished:
			fx._process(STEP)
		for layer: Node in [bf.ctx.ground, bf.ctx.world, bf.ctx.overhead, bf.ctx.overhead_back]:
			for n in layer.get_children():
				if not n.is_queued_for_deletion() and (n is SolarisPit or n is PixelParticles):
					n.call(&"advance" if n is SolarisPit else &"_process", STEP)
		if each.is_valid():
			each.call()


## Solid cells of the gates still raised (the breaker's own work takes a gate out of the count).
static func _gates(s: Dictionary) -> Dictionary:
	var d: CubeDirector = s.d
	var out := {}
	for g in d.raised.size():
		if d.raised[g]:
			out[g] = _solid(s.grid, [d.maze.slots()[g].rect] as Array[Rect2])
	return out


static func _gates_hold(s: Dictionary, before: Dictionary) -> bool:
	var now := _gates(s)
	return now.keys().all(func(g: int) -> bool: return int(now[g]) >= int(before.get(g, 0)))


## Cells under `rects` that are solid now.
static func _solid(grid: WalkGrid, rects: Array[Rect2]) -> int:
	return CW._solid_count(grid, rects, Rect2())


static func _walled(s: Dictionary) -> Array[Person]:
	var d: CubeDirector = s.d
	var out: Array[Person] = []
	var all: Array[Person] = d.marchers()
	all.append_array(d.believers.all())
	for p in all:
		if p.is_alive() and not (s.grid as WalkGrid).walkable(p.ground_pos) \
				and (s.grid as WalkGrid).nearest_walkable(p.ground_pos, 2).distance_to(p.ground_pos) > WalkGrid.CELL * 0.75:
			out.append(p)
	return out


## The keys that never opened a wall nor moved a man into one: cast on the party in its corridor, 8 s; walls and raised gates stay solid and
## nobody is inside a wall.
static func _cast_clean(t) -> void:
	for key: String in ["solaris", "dragon", "guise", "walker", "unseen", "dreamless", "mirror", "disorder", "clearmind", "saint"]:
		var s := _world(key)
		var d: CubeDirector = s.d
		var party: CubeParty = s.party
		var man := party.soldiers[0]
		var at := man.ground_pos
		var extra := {}
		if key == "walker":
			(s.field as EnemyField).kill(party.soldiers[1], &"mob")
			at = party.soldiers[1].ground_pos
			extra = {"to": d.maze.tree_at() + Vector2(2.6, 0.0)}
		elif key == "mirror":
			extra = {"dir": Vector2(1, 0), "length": 4.0, "to": d.maze.tree_at() + Vector2(2.6, 0.0)}
		var walls := d.maze.walls()
		var before := _solid(s.grid, walls)
		var gates := _gates(s)
		t.check(not gates.is_empty(), "a gate stands as %s is cast" % key)
		var fx := _cast(s, at, extra)
		t.check(fx != null, "%s casts on the party in the Elder maze" % key)
		_play(s, fx, 8.0)
		t.check(_solid(s.grid, walls) >= before, "%s opens no wall cell (%d -> %d)" % [key, before, _solid(s.grid, walls)])
		t.check(_gates_hold(s, gates), "%s opens no raised gate cell" % key)
		t.check(_walled(s).is_empty(), "%s leaves nobody inside a wall (%d)" % [key, _walled(s).size()])
		_done(s)


## Erasing Distance folds the ground along its line, and in the Cube opens no street (MissionDirector.opens_streets()): every wall cell and raised
## gate cell stays solid. Control, under a director that does not say so: it cuts through both.
static func _erase_walls(t) -> void:
	for rule_on in [true, false]:
		var s := _world("erase")
		var d: CubeDirector = s.d
		var walls := d.maze.walls()
		var wall := walls[0]
		for w in walls:
			if w.get_center().length() < wall.get_center().length():
				wall = w  # the one nearest the tree
		var dir := Vector2(1, 0) if wall.size.x < wall.size.y else Vector2(0, 1)
		var from := wall.get_center() - dir * 1.5
		var before := _solid(s.grid, walls)
		if not rule_on:
			(s.rules as Rules).director = MissionDirector.new()
		var fx := _cast(s, from, {"dir": dir, "to": from + dir * 3.0})
		t.check(fx != null, "erase casts across a wall (rule %s)" % [rule_on])
		_play(s, fx, 12.0)
		var after := _solid(s.grid, walls)
		if rule_on:
			t.check(after >= before, "erase opens no maze wall cell (%d -> %d solid)" % [before, after])
		else:
			t.check(after < before, "control: with streets opened it does, for good (%d -> %d)" % [before, after])
		_done(s)
		var s2 := _world("erase")
		var d2: CubeDirector = s2.d
		var g: int = d2.raised.find(true)
		var rect: Rect2 = d2.maze.slots()[g].rect
		var across := Vector2(1, 0) if rect.size.x < rect.size.y else Vector2(0, 1)
		var solid := _solid(s2.grid, [rect] as Array[Rect2])
		if not rule_on:
			(s2.rules as Rules).director = MissionDirector.new()
		var fx2 := _cast(s2, rect.get_center() - across * 1.5, {"dir": across, "to": rect.get_center() + across * 1.5})
		_play(s2, fx2, 8.0)
		var now := _solid(s2.grid, [rect] as Array[Rect2])
		if rule_on:
			t.check(d2.raised[g] and now >= solid, "erase leaves the raised gate shut (%d -> %d)" % [solid, now])
		else:
			t.check(now < solid, "control: with streets opened it cuts through the gate (%d -> %d)" % [solid, now])
		_done(s2)


## Door to the Deep carries people only over ground the walk grid has open (the Cube has a send rule): nobody is taken into a wall or the trunk.
## Control, without the rule: the water takes a man into the trunk.
static func _deep_carry(t) -> void:
	for rule_on in [true, false]:
		var s := _world("deep")
		var d: CubeDirector = s.d
		var stone := d.snap(d.maze.stone_at())
		var party: CubeParty = s.party
		var crowd: Crowd = s.crowd
		var send := crowd.send_rule
		crowd.send_rule = Callable()  # staging, as the probe gathers a party round a spot
		var i := 0
		for p: Person in party.members():
			p.fold((s.grid as WalkGrid).nearest_walkable(stone + Vector2.from_angle(TAU * float(i) / 4.0) * 1.5, 12))
			i += 1
		if rule_on:
			crowd.send_rule = send
		var fx := _cast(s, stone)
		t.check(fx != null, "deep casts at the stone (rule %s)" % [rule_on])
		var worst := [0]
		_play(s, fx, 20.0, func() -> void: worst[0] = maxi(worst[0], _walled(s).size()))
		if rule_on:
			t.check(worst[0] == 0, "deep carries nobody into a wall or the trunk (%d at once)" % worst[0])
		else:
			t.check(worst[0] > 0, "control: without the rule it does (%d at once)" % worst[0])
		_done(s)


## FxParts.emitter()'s stop event holds the particle node's id, not the node: an emitter that has freed itself by then (Door to the Deep's, in
## any town) raises no error when the event runs, and a living one is still stopped by it. A freed capture is no script error, so the runner does
## not count it: FreedLog does. The suite's stage
## is not in the tree, so the effect makes no emitters here: the same calls are made on the helper.
static func _deep_lambda(t) -> void:
	for freed in [true, false]:
		var bf := FxStage.make(7)
		var fx := DoorToTheDeepFx.new()
		fx.ctx = bf.ctx
		var holder := Node.new()
		var stop := DoorToTheDeepFx.SPAN + DoorToTheDeepFx.DRAIN
		fx.duration = stop + 1.0
		var p := FxParts.emitter(fx, holder, Vector2.ZERO, PixelParticles.Shape.SQUARE, [Color.WHITE], 16.0, stop, {"life": Vector2(0.25, 0.6)})
		if freed:
			p.free()  # as auto_free does when the last particle dies
		var log := FreedLog.new()
		OS.add_logger(log)
		fx._process(stop + 0.1)
		OS.remove_logger(log)
		t.check(log.n == 0, "the stop event names no freed object (freed %s, %d: %s)" % [freed, log.n, log.first])
		if freed:
			t.check(fx._events.is_empty(), "the stop event of a freed emitter runs")
		else:
			t.check(not p.emitting, "a living emitter is stopped by its event")
		holder.free()
		fx.free()
		FxStage.drop(bf)


## The Light of Solaris on the only road: the pit takes whoever walks into it, and in the higher chambers closes after seal_life() from the cast;
## its ground is as it was. A wave from that door ends, the next one too. Control: in a chamber that cuts no seal it stays.
static func _solaris(t) -> void:
	for rule_on in [true, false]:
		var s := _world("solaris")
		var d: CubeDirector = s.d
		var life := d.chamber.seal_life
		if not rule_on:
			d.chamber.seal_life = 0.0
		var party: CubeParty = s.party
		var path := d._grid.path(d.maze.entrance_spawns()[0], d.maze.tree_at())
		var at := CubeDirector._along(path, 12.0)
		var fx := _cast(s, at)
		t.check(fx != null, "solaris casts on the west road (rule %s)" % [rule_on])
		var walls := d.maze.walls()
		var before := _solid(s.grid, walls)
		_play(s, fx, 40.0)
		t.check(d.phase == CubeDirector.Phase.PLAN and party.ended(), "a wave with a Solaris pit on its only road ends (phase %d)" % d.phase)
		t.check(_solid(s.grid, walls) >= before and d._grid.reaches(d.maze.entrance_spawns()[0], d.maze.tree_at()), "the pit shuts no road on the grid")
		CR.wave(s, [{"entrance": 0, "soldiers": 3, "bearer": true, "breaker": true}] as Array[Dictionary])
		d.begin()
		var second := d.party()
		var pit := (fx as LightOfSolaris).pit
		var taken := pit.fallen
		_play(s, fx, 15.0)
		var men := pit.fallen - taken
		t.check(men > 0, "the pit still takes the next wave 55 s after the cast (%d of it)" % men)
		_play(s, fx, 10.0)
		if rule_on:
			t.check(pit.closed and not pit.armed and pit.hazard_area().is_empty(), "65 s after the cast it has closed and takes nobody")
			var man: Person = second.members()[0] if not second.members().is_empty() else (s.d as CubeDirector).believers.all()[0]
			man.ground_pos = pit.center
			t.check(pit.swallow() == 0 and man.is_alive(), "a man on the closed ground stands")
		else:
			t.check(not pit.closed and pit.armed, "control: without the rule it is still open")
		_play(s, fx, 65.0)
		t.check(second.ended() and d.phase == CubeDirector.Phase.PLAN, "and the next wave ends too (rule %s, phase %d)" % [rule_on, d.phase])
		d.chamber.seal_life = life
		_done(s)


## Disorder sends the frightened into the danger's heart, but the maze's flee rule ignores the wanted point: nobody runs toward the tree.
static func _disorder(t) -> void:
	var s := _world("disorder")
	var d: CubeDirector = s.d
	var crowd: Crowd = s.crowd
	var inq: Person = (s.party as CubeParty).inquisitor
	CP._until(s, 60.0, func() -> bool: return d._road(inq.ground_pos, d.maze.entrance_spawns()[0]) > 14.0)
	var fx := _cast(s, inq.ground_pos)
	t.check(fx != null, "disorder casts on the inquisitor")
	_play(s, fx, DisorderFx.T_LAND + 0.1)
	t.check(crowd.in_law(inq, LawZone.DISORDER), "he stands under the law")
	inq.fearless_left = 0.0
	var road := d._road(inq.ground_pos, d.maze.tree_at())
	var ahead := CubeDirector._along(d._grid.path(inq.ground_pos, d.maze.tree_at()), 6.0)
	inq._threat = ahead  # the danger lies between him and the tree: disorder runs him into it
	inq._threat_r = 1.0
	inq._flee_local()
	var to := inq.goal()
	t.check(to != Vector2.INF and d._road(to, d.maze.tree_at()) >= road - 0.01, "under Disorder a fright still never runs him toward the tree (%.1f -> %.1f)" % [road, d._road(to, d.maze.tree_at())])
	var rule := crowd.flee_rule
	crowd.flee_rule = Callable()
	inq._flee_local()
	t.check(d._road(inq.goal(), d.maze.tree_at()) < road - 1.0, "control: without the flee rule it does (%.1f)" % d._road(inq.goal(), d.maze.tree_at()))
	crowd.flee_rule = rule
	_done(s)


## Dreamless' deep sleep beside the lantern: the bearer's light wakes the sleeper, and the woken one does not die at the rest's end.
static func _dreamless_light(t) -> void:
	for lit in [false, true]:
		var s := _world("dreamless")
		var d: CubeDirector = s.d
		var party: CubeParty = s.party
		var bearer := (d.rule(&"bearer") as CubeBearer).bearer()
		var man: Person = null
		for p in party.soldiers:
			if p != bearer:
				man = p
		if not lit:
			(s.field as EnemyField).kill(bearer, &"mob")
		var fx := _cast(s, man.ground_pos) as DreamlessFx
		t.check(fx != null, "dreamless casts on a marcher by the bearer (light %s)" % [lit])
		if fx != null:
			_play(s, fx, DreamlessFx.T_SIT + 8.0)
			var asleep: bool = is_instance_valid(man) and man.is_alive() and man.is_asleep()
			if lit:
				t.check(not asleep, "the light wakes him")
				_play(s, fx, fx.lv_rest)
				t.check(is_instance_valid(man) and man.is_alive(), "and he lives past the rest's end")
			else:
				t.check(asleep, "control: with no bearer he sleeps on")
		_done(s)


## Clear Mind holds nothing the light ends: the entranced walk on, the light still wakes nobody from it, and the trance stands.
static func _clearmind_light(t) -> void:
	var s := _world("clearmind")
	var bearer := ((s.d as CubeDirector).rule(&"bearer") as CubeBearer).bearer()
	var fx := _cast(s, bearer.ground_pos) as ClearMindFx
	t.check(fx != null, "clearmind casts on the bearer's party")
	if fx != null:
		_play(s, fx, ClearMindFx.T_CAST + 5.0)
		t.check(bearer.fearless_left > 0.0 and not bearer.is_asleep() and bearer.mind != Person.Mind.PANIC,
			"the bearer is entranced, and the light has nothing to end")
	_done(s)
