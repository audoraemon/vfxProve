extends RefCounted
## The host's arrival, the fear of a god's power and the field afterwards (docs/superpowers/specs/2027-01-02-war-drama.md): all of it for the eye alone.

const Dir := preload("res://tests/test_crusade_director.gd")
const Rig := preload("res://tests/test_war_ranks_powers.gd")
const TM := preload("res://tests/test_town_talk_mission.gd")


static func run(t) -> void:
	var looks := PeopleArt.war_looks
	PeopleArt.set_war_looks(true)
	_frightened(t)
	_left_out(t)
	_all_hosts(t)
	PeopleArt.set_war_looks(looks)
	_arrival(t)
	_afterwards(t)
	await _left_alone(t)


## A power strikes beside a block: the nearest are thrown down, those behind them driven back, the rest turn to it; and in a few seconds each stands as he stood, where he stood.
static func _frightened(t) -> void:
	var s := Rig.world()
	var sq := Rig.block(s)
	Rig.run_for(s, 0.5)
	var layer := sq.rank_layer
	var at := sq.ranks.pos[8]
	var before := [sq.ranks.pos.duplicate(), sq.ranks.changes, sq.ranks.state.duplicate()]
	var n := layer.fright_at(at, 0.3)
	t.check(n >= 6 and n == layer._frights.size(), "%d men are frightened" % n)
	var seen := [0, 0, 0]
	for i: int in layer._frights:
		seen[int(layer._frights[i][2])] += 1
	t.check(seen[0] > 0 and seen[1] > 0, "some are thrown down, some driven back (%s)" % [seen])
	t.check(int(layer._frights[8][2]) == WarRankLayer.Fright.THROWN, "he who stands in it is thrown")
	var far := 0.0
	var flat := 0
	var wrong := 0
	for k in 24:
		Rig.run_for(s, 0.05)
		for i: int in layer._frights:
			var how := layer.fright_of(i)
			if how.is_empty():
				continue
			far = maxf(far, (how[0] as Vector2).length())
			flat += int(how[1] == WarRankLayer.RISE and how[2] == WarRankLayer.LIES)
			wrong += int(how[1] >= 0 and how[2] >= int(layer._info[15][int(how[1]) * 4 + int(how[3])]))
	t.check(far > 4.0 and far <= WarRankLayer.THROWN_PX * 1.2 + 1.0, "they are drawn up to %.0f px beside their places" % far)
	t.check(wrong == 0, "every picture is one of its clip's")
	t.check(flat > 0, "the thrown lie on the ground")
	t.check(before == [sq.ranks.pos, sq.ranks.changes, sq.ranks.state], "no man's place, and nothing else of the battle's, is touched")
	Rig.run_for(s, 6.0)
	t.check(layer._frights.is_empty(), "then each stands as he stood")
	layer.fright_at(at, 0.3)
	var drawn := true
	for k in 20:
		Rig.run_for(s, 0.1)
		layer._fright_beat = -1
		layer._frighten()
		for i: int in layer._frights:
			drawn = drawn and layer._frights[i][5] == layer.fright_of(i)
	t.check(drawn and not layer._frights.is_empty(), "each is drawn as he is at that moment")
	layer._frights.clear()
	Rig.done(s)


## Its own side knows whose power it is; men on the march, and blocks out of reach, take no fright.
static func _left_out(t) -> void:
	var s := Rig.world()
	var sq := Rig.block(s)
	Rig.run_for(s, 0.5)
	var layer := sq.rank_layer
	var at := sq.ranks.pos[8]
	t.check(layer.fright_at(at + Vector2(40.0, 0.0), 1.0) == 0, "far away nobody is frightened")
	layer.fright_at(at, 0.3, false)
	t.check(not layer._frights.values().any(func(f: Array) -> bool: return int(f[2]) == WarRankLayer.Fright.STARES), "the god's own side does not stare")
	layer._frights.clear()
	layer._anim = WarRankLayer.ANIM_WALK
	t.check(layer.fright_at(at, 0.3) == 0, "nor do men on the march stop for it")
	layer._anim = WarRankLayer.ANIM_IDLE
	layer.fright_at(at, 0.3)
	(s.field as EnemyField).compel_ranks(&"kneel", 6.0, sq.lead() + Vector2(4.0, 0.0), 0.0)
	Rig.run_for(s, 0.3)
	t.check(sq.ranks.detached() and layer._frights.is_empty(), "a god's word is stronger than fright")
	Rig.done(s)


## Every power that lands is heard, and the switch turns it off.
static func _all_hosts(t) -> void:
	var s := Rig.world()
	var sq := Rig.block(s)
	Rig.run_for(s, 0.5)
	var d := CrusadeDirector.new()
	d.halcyon.append(sq)
	var m := WarMoments.new().setup(d, null)
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	m.set_process(false)
	var at: Array[Vector2] = [sq.ranks.pos[8]]
	WarMoments.fear = false
	m._feared("fx_x", at, 0.5)
	t.check(sq.rank_layer._frights.is_empty(), "--fear=off: nobody is")
	WarMoments.fear = true
	m._feared("fx_x", at, 0.5)
	t.check(not sq.rank_layer._frights.is_empty(), "a power that lands frightens the block it lands in")
	m.queue_free()
	Rig.done(s)


## The bank hangs at the map's edge while the host is still to come, men on the march raise dust, and under a closed sky steel does not flash.
static func _arrival(t) -> void:
	var s := Dir._world(1, [], null, Town.Look.DAY)
	var d := s.d as CrusadeDirector
	var a := WarArrival.new().setup(d, false)
	a.step(0.1)
	t.check(a.under.live() > 80 and a.above.live() > 20, "the wall of dust stands there from the first moment (%d, %d)" % [a.under.live(), a.above.live()])
	var view := Person.view
	var puffs := a.under._count + a.above._count
	Person.view = Rect2(600.0, 0.0, 1280.0, 720.0)
	for k in 30:
		a.step(0.1)
	t.check(a.under._count + a.above._count == puffs, "nobody looks that way: not a puff is made")
	Person.view = Rect2(-1500.0, -900.0, 1280.0, 720.0)
	a.step(0.1)
	t.check(a.under._count + a.above._count > puffs + 100, "and it hangs there at once when one does")
	Person.view = view
	var was := a.bank
	for sq in d.halcyon:
		sq.offstage = false
	a.awaited = false
	a._ask = 99.0
	for k in 30:
		a.step(0.1)
	t.check(was == 1.0 and a.bank < 0.5, "when all have come it settles")
	a.bank = 0.0
	var mover: WarSquad = null
	for sq in d.halcyon:
		if sq.ranks != null and (mover == null or sq.ranks.count_alive() > mover.ranks.count_alive()):
			mover = sq
	t.check(mover != null, "(a block)")
	if mover != null:
		var at := mover.ranks.pos.duplicate()
		var state: int = a._rng.state
		var crowd: int = (s.crowd as Crowd)._rng.state
		a.passed(mover)
		t.check(mover.ranks.pos == at and (s.crowd as Crowd)._rng.state == crowd, "its dust moves no man and draws no number of the battle's (%d)" % int(a._rng.state != state))
	var mood := WarMood.new()
	mood.mood = 0.0
	var clear := mood.sun()
	mood.mood = 1.5
	t.check(clear == 1.0 and mood.sun() < 0.2, "under a closed sky steel does not flash")
	mood.free()
	a.free()
	var night := WarArrival.new().setup(d, true)
	t.check(night.glints == null, "nor by night")
	night.free()
	Dir._done(s)


## The field afterwards: it goes where most have fallen, and each searcher goes to one who lies there, no two to the same.
static func _afterwards(t) -> void:
	var w := WarAftermath.new()
	w.place = Vector2(20, 0)
	var bodies: Array[Vector2] = []
	for i in 40:
		bodies.append(Vector2(16.0 + float(i % 8) * 1.3, -3.0 + float(i / 8) * 1.4))
	w._rng.seed = 1
	w._send_out(bodies)
	t.check(w.searchers.size() >= 4 and w.searchers.size() <= WarAftermath.SEARCHERS.size(), "%d go out" % w.searchers.size())
	var apart := INF
	for a: Dictionary in w.searchers:
		t.check(PeopleArt.info(a.look).size() > 15 and bodies.has(a.body) and (a.to as Vector2).distance_to(a.body) < 1.0, "%s goes to one who lies there" % a.look)
		for b: Dictionary in w.searchers:
			if a != b:
				apart = minf(apart, (a.body as Vector2).distance_to(b.body))
	t.check(apart >= WarAftermath.APART, "no two to the same (%.1f)" % apart)
	w.time = WarAftermath.DARKENS
	var comes: Dictionary = w.searchers[-1]
	var first := w._now(comes)
	w.time = WarAftermath.FIELD_SECONDS
	var last := w._now(comes)
	t.check(first[1] == WarAftermath.WALK and last[1] == WarAftermath.PRAY and last[0] == comes.to, "he walks up and kneels before the view is over")
	t.check(w.over(), "and the view ends")
	w.free()


## An hour later no soldier is left on it, drawn or walking; a whole engine does not see its crew gone and has nobody run off; and no oil burns any more.
static func _left_alone(t) -> void:
	var m: Mission = await TM._start(t, MissionBook.WARNING)
	var d := CrusadeDirector.new()
	d.works = WarWorks.new()
	d.folk = WarFolk.new().setup(d, false)
	m.battlefield().add_child(d.folk)
	var engine := WarEngineBody.new()
	var drawn: Array[Node2D] = [WarRankLayer.new(), WarEngineHand.new()]
	for n: Node2D in [drawn[0], drawn[1], engine, d.works]:
		m.battlefield().add_child(n)
	engine.set_process(true)
	m.crowd()._field.rank_hosts.append(RefCounted.new())
	var w := WarAftermath.new()
	w.mission = m
	w._d = weakref(d)
	w._an_hour_later()
	t.check(not drawn[0].visible and not drawn[1].visible, "no block and no engine's hand is drawn")
	t.check(not engine.is_processing(), "an engine has nobody run off")
	t.check(d.works.cold, "no oil burns any more")
	t.check(not d.folk.people.is_empty() and not d.folk.is_processing() and not d.folk.people.any(func(o: WarFolk.One) -> bool: return o.visible), "the square and the camps are empty")
	t.check(d.folk.things.any(func(h: WarFolk.Thing) -> bool: return h.horse != "") and not d.folk.things.any(func(h: WarFolk.Thing) -> bool: return h.horse != "" and h.visible), "the horses are led away")
	t.check(m.crowd()._field.rank_hosts.is_empty(), "and no fire wakes a man out of the ranks")
	var left := 0
	for p: Variant in m.crowd().citizens + m.crowd().soldiers:
		left += int(is_instance_valid(p) and p.is_alive() and p.visible and not WarWallWalk.on_walk(p.ground_pos))
	t.check(left == 0, "and nobody walks there (%d)" % left)
	w.free()
	for n: Node2D in [drawn[0], drawn[1], engine, d.works, d.folk]:
		n.free()
	await TM._end(t, m)
