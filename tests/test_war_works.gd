extends RefCounted
## WarWorks (Crusade War 2 Task 3): stakes slow a footman and hurt and halt a rider once each (spent after six), oil lights only within 1.5 and carries
## the cast's number, a barricade holds a stub ram for exactly three strikes and then lets it roll on, figures cross it at x0.5, and with no
## works nothing changes (the ram with an empty obstacle is today's ram).

const SQ := preload("res://tests/test_war_squad.gd")
const RT := preload("res://tests/test_war_ram.gd")
const DT := SQ.DT


static func run(t) -> void:
	_stakes(t)
	_oil(t)
	_none(t)
	_barricade(t)


static func _person(s: Dictionary, i: int, design: String, at: Vector2) -> Person:
	var p: Person = (s.crowd as Crowd).citizens[i]
	p.design_wanted = design
	p.ground_pos = at
	return p


static func _stakes(t) -> void:
	var s := SQ._world()
	var field := WarField.fixed([0, 0, 0, 0, 0])
	var w := WarWorks.new().setup(field, {"at": "gate", "works": {"stakes": 1}})
	var sp: PackedVector2Array = WarDeploy.work_spots(field, "gate").stakes
	var mid := (sp[0] + sp[1]) * 0.5
	var foot := _person(s, 0, "crusader_footman", mid)
	t.check(w.pace_mult(foot, true) == 0.5, "stakes slow a Halcyon footman to x0.5")
	t.check(w.pace_mult(foot, false) == 1.0, "our own figures are not slowed")
	foot.ground_pos = mid + Vector2(-3.0, 0.0)
	t.check(w.pace_mult(foot, true) == 1.0, "outside the row, no slow")
	foot.ground_pos = mid
	t.check(w.touch(foot) == 0.0 and foot.wait == 0.0, "a footman is neither hurt nor halted")
	var hurt := 0.0
	var riders: Array[Person] = []
	for i in 8:
		var r := _person(s, 1 + i, "holy_knight", mid + Vector2(0.0, -2.0 + float(i) * 0.5))
		r.wait = 0.0
		riders.append(r)
	var first := w.touch(riders[0])
	t.check(first == 2.0 and absf(riders[0].wait - 1.5) < 0.001, "a mounted figure takes 2.0 and halts 1.5 s (%.2f, wait %.2f)" % [first, riders[0].wait])
	t.check(w.touch(riders[0]) == 0.0, "once per figure")
	var hits := 1
	for i in range(1, 8):
		if w.touch(riders[i]) > 0.0:
			hits += 1
	t.check(hits == 6 and w.standing().stakes == 0, "the row is spent after six mounted hits (%d)" % hits)
	t.check(w.pace_mult(foot, true) == 1.0, "a spent row slows no one")
	foot.ground_pos = mid
	var dead := WarWorks.new().setup(field, {"at": "gate", "works": {}})
	t.check(dead.pace_mult(foot, true) == 1.0 and dead.touch(riders[0]) == 0.0 and dead.standing() == {"stakes": 0, "oil": 0, "lit": 0, "barricade": 0},
		"with no works nothing changes")
	hurt += 0.0
	w.free()
	dead.free()
	SQ._done(s)


static func _oil(t) -> void:
	var field := WarField.fixed([0, 0, 0, 0, 0])
	var w := WarWorks.new().setup(field, {"at": "gate", "works": {"oil": 2}})
	var pots: Array = WarDeploy.work_spots(field, "gate").oil
	t.check(w.standing().oil == 2 and w.lit().is_empty(), "two unlit pots")
	t.check(w.light_near(pots[0] + Vector2(1.6, 0.0), 4).is_empty() and w.lit().is_empty(), "a cast aimed 1.6 away lights nothing")
	var got := w.light_near(pots[0] + Vector2(1.4, 0.0), 7)
	t.check(got.size() == 1 and got[0].at == pots[0] and got[0].r == 2.5 and got[0].cast == 7, "a cast within 1.5 lights the pot and carries its number")
	t.check(w.light_near(pots[0], 8).is_empty(), "a lit pot cannot be lit again")
	t.check(w.lit().size() == 1 and absf(float(w.lit()[0].left) - 10.0) < 0.001 and w.standing().oil == 1 and w.standing().lit == 1, "it burns 10 s")
	w.tick(9.0)
	t.check(w.lit().size() == 1, "still burning at 9 s")
	w.tick(1.5)
	t.check(w.lit().is_empty() and w.standing().oil == 1 and w.standing().lit == 0, "burned out at 10 s; the other pot stands")
	t.check(w.light_near(pots[0], 9).is_empty(), "a spent pot is gone")
	w.free()


static func _none(t) -> void:
	# the ram with an empty obstacle is today's ram: same arrival, same gate strikes
	var s := RT._ram_world()
	var ram: WarRam = s.ram
	t.check(not ram.obstacle.is_valid(), "a ram has no obstacle by default")
	var st := {"arrive": -1.0}
	RT._go(s, 205.0, func() -> void:
		if st.arrive < 0.0 and ram.at_gate():
			st.arrive = s.clock)
	t.check(st.arrive > 190.0 and st.arrive < 210.0, "an empty obstacle: the ram reaches the gate as before (%.1f s)" % st.arrive)
	RT._done(s)


static func _barricade(t) -> void:
	var field := WarField.fixed([0, 0, 0, 0, 0])
	var s := SQ._world()
	var road := field.road()
	var ram := WarRam.new().setup(s.field, s.world, road, s.crowd)
	s["ram"] = ram
	s["clock"] = 0.0
	var works := WarWorks.new().setup(field, {"at": "gate", "works": {"barricade": 1}})
	ram.obstacle = func() -> bool: return works.holds(ram.road_progress(), road)
	var log := {"strikes": [], "broke": 0}
	ram.obstacle_struck.connect(func() -> void:
		log.strikes.append(s.clock)
		if works.strike_barricade():
			log.broke += 1)
	var crew: Array[Person] = []
	for i in 4:
		crew.append(_person(s, 20 + i, "crusader_footman", road[0]))
	ram.crew = crew  # the test's walk grid is a strip: the crew stands beside the ram where it is
	var bs: PackedVector2Array = WarDeploy.work_spots(field, "gate").barricade
	var s_b := WarDeploy.road_s(road, (bs[0] + bs[1]) * 0.5)
	var held := {"from": -1.0, "at": -1.0}
	RT._go(s, 160.0, func() -> void:
		for c in crew:
			c.ground_pos = ram.ground_pos
		if held.from < 0.0 and works.holds(ram.road_progress(), road):
			held.from = s.clock
			held.at = ram.road_progress())
	var strikes: Array = log.strikes
	t.check(held.from > 0.0 and absf(float(held.at) - s_b) < 1.0, "the ram stops at the barricade (s %.2f of %.2f)" % [held.at, s_b])
	t.check(strikes.size() == 3 and log.broke == 1, "exactly three strikes break it (%d, broke %d)" % [strikes.size(), log.broke])
	var gaps := strikes.size() == 3 and absf(float(strikes[0]) - float(held.from) - 4.0) < 0.2 and absf(float(strikes[2]) - float(strikes[0]) - 8.0) < 0.2
	t.check(gaps, "a strike every 4 s (12 s held)")
	t.check(ram.road_progress() > s_b + 2.0 and works.standing().barricade == 0 and not works.holds(ram.road_progress(), road), "then it rolls on (s %.2f)" % ram.road_progress())
	# figures cross it at x0.5, then freely once it is broken
	var mid := (bs[0] + bs[1]) * 0.5
	var p := _person(s, 0, "crusader_footman", mid)
	var fresh := WarWorks.new().setup(field, {"at": "gate", "works": {"barricade": 1}})
	t.check(fresh.pace_mult(p, true) == 0.5 and fresh.pace_mult(p, false) == 1.0, "figures cross a standing barricade at x0.5")
	t.check(works.pace_mult(p, true) == 1.0, "and freely once it is broken")
	t.check(not fresh.holds(0.0, road) and fresh.holds(s_b, road), "it holds an engine only when it arrives")
	fresh.free()
	works.free()
	RT._done(s)
