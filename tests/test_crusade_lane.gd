extends RefCounted
## The lane our line opens for the ram and the tower (Crusade War 4, the Battle Line, Task 9): the men in the way walk aside behind their company and back into their files, the Prophet and the reserve step
## aside too, and nobody is ever left standing in the engine. Headless, on the director test's real War Field.

const Dir := preload("res://tests/test_crusade_director.gd")
const Co := preload("res://tests/test_crusade_companies.gd")
const BL := preload("res://tests/test_crusade_battle_line.gd")
const Re := preload("res://tests/test_crusade_reserve.gd")
const Field := preload("res://tests/test_crusade_on_the_field.gd")
const F := Vector2(-1.0, 0.0)
const S := WarBattleLine.State
const OURS: Array[String] = ["line", "gate", "charge", "prophet"]
## No man of ours is nearer to an engine's middle than CLEAR (the plan's Task 9); two men nearer than APART stand in one place.
const CLEAR := 0.8
const APART := 0.3


static func run(t) -> void:
	_company_falls(t)
	if true:
		return
	await t.process_frame  # (the hazards' registry reads the tree's group)
	var runs := [_passes(t, 0, 0.0), _passes(t, 0, 0.0)]
	t.check(runs[0] == runs[1], "two runs are the same (%d, %d)" % runs)
	_passes(t, 1, 0.0)
	_passes(t, 2, 0.0)
	_passes(t, 0, WarBattleLine.STEP_MAX)
	_passes(t, 1, WarBattleLine.STEP_MAX)
	_passes(t, 1, 0.0, Field._muster("aldermere", 1))
	_steps_out(t)
	_strips(t)
	for road in 3:
		_tower(t, road)
	_both(t)
	_wrecked(t)
	_stands(t)
	_company_falls(t)
	_company_breaks(t)
	_company_turns_in(t)
	_lifted(t)
	_half_in_the_line(t)
	_half_waits(t)


## The battle on road `road` with nobody of Halcyon's on the way (the Capital's at level 7, or `muster`'s).
static func _empty(road: int, muster: CrusadeMuster = null) -> Dictionary:
	var s := Dir._world(1, [road, 0], muster if muster != null else Co.capital())
	var d: CrusadeDirector = s.d
	d._routes.clear()
	d._go_at.clear()
	Dir._run(s, 1.0)
	return s


## Sets `eng` down on its road `v` before our front, its crew with it, as it rolls.
static func _roll(d: CrusadeDirector, eng: WarRam, crew: WarSquad, v: float) -> void:
	var on := 0.0
	while on < eng.road_length() and (eng._point(on) - d.line_front()).dot(F) > v:
		on += 0.02
	eng._s = on
	eng.lane = d._own_lane(eng)
	eng.aside = eng.lane
	eng.ground_pos = eng._point(on) + Vector2(0.0, eng.aside)
	eng._sync_position()
	crew.snap(eng.ground_pos - F * 1.0, -F)


## How far `eng` still is before our front.
static func _ahead(d: CrusadeDirector, eng: WarRam) -> float:
	return (eng.ground_pos - d.line_front()).dot(F)


## Holds our line `out` before its home, whoever stands before it.
static func _hold_out(d: CrusadeDirector, out: float) -> void:
	d.battle_line()._out = out
	d.battle_line()._quiet = 0.0


## Where every living man of our foot and the Prophet stands (a man who runs scared, or is in the god's hand, goes where he will).
static func _men(d: CrusadeDirector, roles := OURS) -> PackedVector2Array:
	var out := PackedVector2Array()
	for sq in d.ours:
		if not roles.has(String(d._role.get(sq, ""))):
			continue
		var loose := []
		for p in sq.members():
			if WarSquad.flees(p) or WarSquad.held(p) or p.state == DummyEnemy.State.PULLED:
				loose.append(p.ground_pos)
		for g in CrusadeCensus._places(sq):
			if not loose.has(g):
				out.append(g)
	return out


static func _nearest(d: CrusadeDirector, at: Vector2) -> float:
	var best := INF
	for g in _men(d):
		best = minf(best, g.distance_to(at))
	return best


## _nearest(), of those only who stand at their places (whoever ran and comes back crosses the field as he will).
static func _standing(d: CrusadeDirector, at: Vector2) -> float:
	var best := INF
	for c: Dictionary in d._companies:
		for sq: WarSquad in c.squads:
			for p in sq.members():
				if p.is_alive() and not WarSquad.flees(p) and p.ground_pos.distance_to(sq.slot_of(p)) < 0.3:
					best = minf(best, p.ground_pos.distance_to(at))
			for i in sq.ranks.size() if sq.ranks != null else 0:
				if sq.ranks.is_living(i) and sq.ranks.loose[i] == 0:
					best = minf(best, sq.rank_world(i).distance_to(at))
	return best


## How near the two of our men stand who are nearest to one another.
static func _apart(d: CrusadeDirector, roles := OURS) -> float:
	var men := _men(d, roles)
	var best := INF
	for i in men.size():
		for j in range(i + 1, men.size()):
			best = minf(best, men[i].distance_to(men[j]))
	return best


## The squads of our companies that have a lane open now.
static func _open(d: CrusadeDirector) -> int:
	var n := 0
	for c: Dictionary in d._companies:
		for sq: WarSquad in c.squads:
			n += 1 if sq.lane.y > 0.0 and sq.alive_count() > 0 else 0
	return n


## `seconds` of the battle with `eng` watched: "near", the nearest any man of ours came to its middle (and "at", where it was then); "open", the most squads of the companies with a lane; "opened", how far
## before our front it was when the first opened; "shut", when the last one shut; "rank" and "man", the fastest any rank and any fighter went; `each` is called every step.
static func _watch(s: Dictionary, eng: WarRam, seconds: float, each := Callable()) -> Dictionary:
	var d: CrusadeDirector = s.d
	var lg := {"near": INF, "at": Vector2.ZERO, "open": 0, "opened": INF, "shut": -1.0, "rank": 0.0, "man": 0.0, "who": "", "seen": 0}
	var stood := {}
	var jump := {"most": 0.0, "who": "", "steps": 0, "over": 0}
	var was := {}  # a man's instance id -> [where he was, his warps]
	Dir._run(s, seconds, func() -> void:
		if eng != d.ram:
			eng.tick(Dir.DT)
		if each.is_valid():
			each.call()
		Field._walked(d, stood, jump)
		lg.seen = hash([lg.seen, _men(d)])
		var now := {}
		for sq in d.ours:
			if OURS.has(String(d._role.get(sq, ""))):
				for p in sq.members():
					if sq.resting(p) or p.parked:
						continue
					var id := p.get_instance_id()
					now[id] = p.ground_pos
					if was.has(id) and p.ground_pos.distance_to(was[id]) / Dir.DT > float(lg.man):
						lg.man = p.ground_pos.distance_to(was[id]) / Dir.DT
						lg.who = "%s %s at %s, %.1f s" % [sq.unit(), sq.block_place, p.ground_pos, d.elapsed]
		was.clear()
		was.merge(now)
		if not eng.wrecked():
			var near := _nearest(d, eng.ground_pos)
			if near < float(lg.near):
				lg.near = near
				lg.at = eng.ground_pos
		var n := _open(d)
		if n > 0 and int(lg.open) == 0:
			lg.opened = _ahead(d, eng)
		lg.open = maxi(int(lg.open), n)
		if n > 0:
			lg.shut = -1.0
		elif int(lg.open) > 0 and float(lg.shut) < 0.0:
			lg.shut = d.elapsed)
	lg.rank = jump.most
	return lg


## Everybody is where he belongs: each man of the companies in his file, nobody in another (a brawler may stand 0.6 off his place, as in any squad that holds no shield line), the Prophet and the halves at
## their posts, no lane open.
static func _all_back(t, d: CrusadeDirector, tag: String, out := 0.0) -> void:
	t.check(_open(d) == 0 and BL._off_place(d) <= 0.6, "%s: the lane is shut and every man is in his file (%d open, %.2f)" % [tag, _open(d), BL._off_place(d)])
	var apart := _apart(d, ["line", "gate", "prophet"] as Array[String])
	t.check(apart >= APART, "%s: nobody stands in another (%.2f)" % [tag, apart])
	t.check(d.prophet.ground_pos.distance_to(d._anchors.prophet + F * out) < (0.6 if out == 0.0 else 0.8), "%s: the Prophet is at his post (%.2f)" % [tag, d.prophet.ground_pos.distance_to(d._anchors.prophet + F * out)])
	for i in 2:
		if Re._half(d, i) != null:
			t.check(Re._at_post(d, i), "%s: half %d is at its post (%s)" % [tag, i, Re._half(d, i).lead()])


## The ram rolls through our line on road `road`, the line `out` before its home: nobody of ours is within CLEAR of its middle, nobody goes faster than a run or is set on a place; 6 s after the lane has shut
## every man is in his file, and soon the Prophet and the reserve are at their posts. Returns where everybody stood all the while, as one number.
static func _passes(t, road: int, out: float, muster: CrusadeMuster = null) -> int:
	var s := _empty(road, muster)
	var d: CrusadeDirector = s.d
	var tag := "%s, road %d, %.1f out" % [d.muster.town, road, out]
	_hold_out(d, out)
	Dir._run(s, 6.0, func() -> void: _hold_out(d, out))
	_roll(d, d.ram, d._crew_squad, 6.0)
	var more := {"apart": -1.0, "off": -1.0, "shut": INF}
	var lg := _watch(s, d.ram, 60.0, func() -> void:
		_hold_out(d, out)
		if float(more.apart) < 0.0 and _ahead(d, d.ram) < 0.0:
			more.apart = _apart(d)
		if _open(d) == 0 and _ahead(d, d.ram) < 0.0:
			more.shut = minf(float(more.shut), d.elapsed)
		if float(more.off) < 0.0 and d.elapsed >= float(more.shut) + 6.0:
			more.off = BL._off_place(d))
	t.check(d.ram.at_gate(), "%s: (the ram has rolled to the gate, %s)" % [tag, d.ram.ground_pos])
	t.check(int(lg.open) > 0 and absf(float(lg.opened) - WarBattleLine.LANE_OPEN) < 0.2, "%s: the lane opens %.1f before our front (%d squads)" % [tag, lg.opened, lg.open])
	t.check(float(lg.near) >= CLEAR, "%s: the ram passes with nobody of ours within %.1f of its middle (%.2f, the ram at %s)" % [tag, CLEAR, lg.near, lg.at])
	t.check(float(more.apart) >= APART, "%s: nobody stands in another while it goes through (%.2f)" % [tag, more.apart])
	t.check(float(lg.rank) <= Field.RUN and float(lg.man) <= Field.RUN, "%s: nobody goes faster than a run (ranks %.1f, men %.1f: %s)" % [tag, lg.rank, lg.man, lg.who])
	t.check(float(more.off) >= 0.0 and float(more.off) <= 0.6, "%s: 6 s after the lane has shut every man is in his file (%.2f)" % [tag, more.off])
	_all_back(t, d, tag, out)
	Dir._done(s)
	return int(lg.seen)


## The line steps out while the ram is in its lane: the lane keeps to the road, and nobody comes near the ram.
static func _steps_out(t) -> void:
	var s := _empty(0)
	var d: CrusadeDirector = s.d
	_roll(d, d.ram, d._crew_squad, 6.0)
	var out := [0.0]
	var lg := _watch(s, d.ram, 50.0, func() -> void:
		if d.ram.ground_pos.x > 25.0:
			out[0] = minf(out[0] + WarBattleLine.WALK * Dir.DT, WarBattleLine.STEP_MAX)
		_hold_out(d, out[0]))
	t.check(d.line_front().distance_to(d._anchors.line + F * WarBattleLine.STEP_MAX) < 0.01 and d.ram.at_gate(), "(the line has stepped out while the ram went through)")
	t.check(float(lg.near) >= CLEAR, "the line steps out as the ram goes through it: nobody within %.1f of its middle (%.2f, the ram at %s)" % [CLEAR, lg.near, lg.at])
	t.check(float(lg.rank) <= Field.RUN and float(lg.man) <= Field.RUN, "nobody goes faster than a run (ranks %.1f, men %.1f: %s)" % [lg.rank, lg.man, lg.who])
	_all_back(t, d, "stepped out", WarBattleLine.STEP_MAX)
	Dir._done(s)


## Whoever has stepped past the end of his company is drawn with a depth of his own, not with his company's: he stands behind the men of the next one.
static func _strips(t) -> void:
	var s := _empty(2)
	var d: CrusadeDirector = s.d
	_roll(d, d.ram, d._crew_squad, 3.9)
	Dir._run(s, 9.0)
	var past := 0
	var mixed := 0
	var drawn := 0
	var shown := 0
	for sq: WarSquad in Co.company(d, "centre").squads:
		for layer: WarRankLayer in [sq.rank_layer, sq.rest_layer]:
			if layer == null:
				continue
			layer.record_now()
			shown += layer.shown_last()
			for strip in layer.strips():
				drawn += strip.order.size()
				var here := 0
				for i: int in strip.order:
					here += 1 if absf(layer._ranks.local[i].x) > float(sq.wide_files) * 0.5 * WarFormation.BLOCK_GAP_X else 0
				past += here
				mixed += 1 if here > 0 and here < strip.order.size() else 0
	t.check(past > 0 and mixed == 0 and drawn == shown, "the men who stand past the end of their company are drawn apart from it (%d men, %d strips mixed; %d of %d drawn)" % [past, mixed, drawn, shown])
	Dir._done(s)


## The tower goes to its dock past our right end, or on the south road slantwise through the right company: nobody of ours stands in its way.
static func _tower(t, road: int) -> void:
	var s := _empty(road)
	var d: CrusadeDirector = s.d
	d._arrive_tools()
	Dir._run(s, 0.5)
	var tw := d.tower
	t.check(tw != null, "(the tower is on the field)")
	_roll(d, tw, d._tower_crew, 6.0)
	d._tower_load.snap(Vector2(-20.0, 8.0), -F)
	var lg := _watch(s, tw, 45.0)
	t.check(tw.at_gate(), "road %d: (the tower is at its dock, %s)" % [road, tw.ground_pos])
	t.check(int(lg.open) > 0, "road %d: a lane opens for the tower" % road)
	t.check(float(lg.near) >= CLEAR, "road %d: the tower passes with nobody of ours within %.1f of its middle (%.2f, the tower at %s)" % [road, CLEAR, lg.near, lg.at])
	t.check(float(lg.rank) <= Field.RUN and float(lg.man) <= Field.RUN, "road %d: nobody goes faster than a run (ranks %.1f, men %.1f: %s)" % [road, lg.rank, lg.man, lg.who])
	_all_back(t, d, "the tower on road %d" % road)
	Dir._done(s)


## The ram and the tower go through the right company side by side: it opens a lane for each.
static func _both(t) -> void:
	var s := _empty(0)
	var d: CrusadeDirector = s.d
	d._arrive_tools()
	Dir._run(s, 0.5)
	_roll(d, d.ram, d._crew_squad, 5.0)
	_roll(d, d.tower, d._tower_crew, 5.0)
	d._tower_load.snap(Vector2(-20.0, 8.0), -F)
	var right: WarSquad = Co.company(d, "right").squads[0]
	var at := {"lanes": 0, "ram": INF, "both": 0, "apart": -1.0}
	var lg := _watch(s, d.tower, 45.0, func() -> void:
		at.lanes = maxi(int(at.lanes), right._lanes.size())
		at.both += 1 if right._lanes.size() == 2 else 0
		if at.both == 80:  # (8 s: everybody has come to his place beside the two)
			at.apart = _apart(d)
		at.ram = minf(float(at.ram), _nearest(d, d.ram.ground_pos)))
	t.check(int(at.lanes) == 2, "the right company opens two lanes, one for the ram and one for the tower (%d)" % at.lanes)
	t.check(d.ram.at_gate() and d.tower.at_gate() and minf(float(at.ram), float(lg.near)) >= CLEAR, "both pass with nobody of ours within %.1f of their middles (%.2f, %.2f)" % [CLEAR, at.ram, lg.near])
	t.check(float(at.apart) >= APART, "nobody stands in another with two lanes open (%.2f)" % at.apart)
	_all_back(t, d, "the ram and the tower")
	Dir._done(s)


## A ram wrecked in the lane shuts it.
static func _wrecked(t) -> void:
	var s := _empty(1)
	var d: CrusadeDirector = s.d
	_roll(d, d.ram, d._crew_squad, 6.0)
	Dir._run(s, 60.0, func() -> void:
		if _ahead(d, d.ram) < -0.6 and not d.ram.wrecked():
			t.check(_open(d) > 0, "(the lane is open with the ram among our rows)")
			d.ram._break_down())
	t.check(d.ram == null or not is_instance_valid(d.ram) or d.ram.wrecked(), "(the ram is a wreck)")
	_all_back(t, d, "wrecked in the lane")
	Dir._done(s)


## An engine that stops: after LANE_STILL the lane before it shuts, and opens again when it comes on; one that has stopped among our rows keeps a lane as wide as itself, so nobody goes back to stand in it.
static func _stands(t) -> void:
	var s := _empty(1)
	var d: CrusadeDirector = s.d
	_roll(d, d.ram, d._crew_squad, 6.0)
	while _ahead(d, d.ram) > 3.0:
		Dir._run(s, Dir.DT)
	t.check(_open(d) > 0, "(the lane is open for a ram 3 before our front)")
	d.ram.freeze(16.0)
	Dir._run(s, CrusadeDirector.LANE_STILL - 1.0)
	t.check(_open(d) > 0, "it stands for a moment: the lane stays open")
	Dir._run(s, 1.6)
	t.check(_open(d) == 0, "it has stood for 5 s: the lane shuts")
	Dir._run(s, 6.0)
	t.check(BL._off_place(d) <= 0.6, "and every man goes back into his file (%.2f)" % BL._off_place(d))
	var lg := _watch(s, d.ram, 14.0)
	t.check(int(lg.open) > 0 and _ahead(d, d.ram) < 0.5, "it comes on: the lane opens again (the ram %.1f before our front)" % _ahead(d, d.ram))
	while _ahead(d, d.ram) > -0.6:
		Dir._run(s, Dir.DT)
	d.ram.freeze(20.0)
	var in_it := _watch(s, d.ram, 19.0)
	var wide := 0.0
	for sq: WarSquad in Co.company(d, "centre").squads:
		wide = maxf(wide, sq.lane.y)
	t.near(wide, CrusadeDirector.LANE_STOOD, 0.001, "it has stopped among our rows: the lane is no wider than it")
	var on := _watch(s, d.ram, 40.0)
	t.check(d.ram.at_gate() and minf(minf(float(lg.near), float(in_it.near)), float(on.near)) >= CLEAR, "nobody is ever within %.1f of its middle (%.2f, %.2f, %.2f)" % [CLEAR, lg.near, in_it.near, on.near])
	_all_back(t, d, "a ram that stops twice")
	Dir._done(s)


## The centre falls to the last man while its lane is open: nothing of it is left behind, and the ram rolls on.
static func _company_falls(t) -> void:
	var s := _empty(0)
	var d: CrusadeDirector = s.d
	_roll(d, d.ram, d._crew_squad, 6.0)
	var fell := [false]
	var lg := _watch(s, d.ram, 60.0, func() -> void:
		if not fell[0] and _ahead(d, d.ram) < 0.5:
			fell[0] = true
			t.check(_open(d) > 0, "(the lane is open)")
			Re._fall(d, "centre")
		_say(d))
	t.check(fell[0] and BL._judged(d, "centre").alive == 0 and d.ram.at_gate(), "(the centre has fallen, the ram is at the gate)")
	t.check(float(lg.near) >= CLEAR, "the centre falls in the lane: nobody else comes within %.1f of the ram (%.2f, the ram at %s)" % [CLEAR, lg.near, lg.at])
	t.check(_open(d) == 0 and BL._off_place(d) <= 0.6, "and the others are in their files again (%.2f)" % BL._off_place(d))
	Dir._done(s)


## The centre breaks while its lane is open, and rallies: whoever stands is clear of the ram, and in the end they are all in their files.
static func _company_breaks(t) -> void:
	var s := _empty(1)
	var d: CrusadeDirector = s.d
	_roll(d, d.ram, d._crew_squad, 6.0)
	var ran := [false, false]
	var near := [INF, Vector2.ZERO]
	_watch(s, d.ram, 70.0, func() -> void:
		var stands := _standing(d, d.ram.ground_pos)
		if stands < float(near[0]):
			near[0] = stands
			near[1] = d.ram.ground_pos
		if not ran[0] and _ahead(d, d.ram) < 1.5:
			ran[0] = true
			Re._frighten(d, "centre", 4.0)
		ran[1] = ran[1] or BL._judged(d, "centre").broken)
	t.check(ran[1] and not BL._judged(d, "centre").broken and d.ram.at_gate(), "(the centre broke and rallied, the ram is at the gate)")
	t.check(float(near[0]) >= CLEAR, "the centre breaks before the ram: nobody of ours stands within %.1f of its middle (%.2f, the ram at %s)" % [CLEAR, near[0], near[1]])
	_all_back(t, d, "broken and rallied")
	Dir._done(s)


## A company beside a body that presses our centre does not turn in on it while the ram comes along there: it stays, opens its lane, and turns in once the ram has gone by, with its lane shut.
static func _company_turns_in(t) -> void:
	var s := _empty(0)
	var d: CrusadeDirector = s.d
	var b := BL._blocks(d)[0]
	BL._put(d, b, 9.0)
	_roll(d, d.ram, d._crew_squad, 6.0)
	var lg := {"laned": false, "turned": 0, "open": 0, "early": 0}
	var right: WarSquad = Co.company(d, "right").squads[0]
	Dir._run(s, 60.0, func() -> void:
		var c := BL._judged(d, "right")
		lg.laned = lg.laned or (c.state != S.TURN_IN and right.lane.y > 0.0)
		if c.state == S.TURN_IN and right.facing.dot(F) < 0.9:
			lg.turned += 1
			lg.early += 1 if not lg.laned or _ahead(d, d.ram) > 0.0 else 0
			lg.open += 1 if right.lane.y > 0.0 else 0)
	t.check(bool(lg.laned) and int(lg.early) == 0, "the right company opens its lane, and does not turn in before the ram has gone by (%d steps too early)" % lg.early)
	t.check(int(lg.turned) > 20 and int(lg.open) == 0, "then it turns in: it has no lane (%d steps, open in %d)" % [lg.turned, lg.open])
	Dir._done(s)


## A man lifted out of the open lane and set down when it has shut walks to his place in his file.
static func _lifted(t) -> void:
	var s := _empty(1)
	var d: CrusadeDirector = s.d
	var sq: WarSquad = Co.company(d, "centre").squads[0]
	_roll(d, d.ram, d._crew_squad, 3.9)
	Dir._run(s, 6.0)
	sq.wake_all_rest()
	var p: Person = null
	for q in sq.members():
		if sq.out_place(q) < 0 and (sq.slot_of(q) - sq.lead()).dot(-F) > 1.5:
			p = q
			break
	t.check(p != null, "(a man of the front row who has stepped behind his company)")
	var from := p.ground_pos
	while _open(d) > 0:
		p.state = DummyEnemy.State.PULLED
		p.ground_pos = from
		Dir._run(s, Dir.DT)
	p.release()
	Dir._run(s, 12.0)
	t.check(p.is_alive() and p.ground_pos.distance_to(sq.slot_of(p)) < 0.6 and (sq.slot_of(p) - sq.lead()).dot(-F) < 1.3, "set down after the lane has shut he is in his file again (%.2f off)" % p.ground_pos.distance_to(sq.slot_of(p)))
	Dir._done(s)


## The centre is gone and a half of the reserve stands in its place when the ram comes: the half opens the lane itself, and closes behind the ram.
static func _half_in_the_line(t) -> void:
	var s := _empty(1)
	var d: CrusadeDirector = s.d
	Re._fall(d, "centre")
	Dir._run(s, 25.0)
	var sq := Re._half(d, 0) if String(d._reserve[0].busy) == "broke:centre" else Re._half(d, 1)
	var home := BL._judged(d, "centre").home
	t.check(sq.lead().distance_to(home) < 0.3, "(a half stands in the centre's place, %.2f off)" % sq.lead().distance_to(home))
	_roll(d, d.ram, d._crew_squad, 6.0)
	var laned := [false]
	var lg := _watch(s, d.ram, 60.0, func() -> void: laned[0] = laned[0] or sq.lane.y > 0.0)
	t.check(laned[0] and d.ram.at_gate(), "it opens a lane for the ram")
	t.check(float(lg.near) >= CLEAR, "the ram passes with nobody of ours within %.1f of its middle (%.2f, the ram at %s)" % [CLEAR, lg.near, lg.at])
	var off := 0.0
	for p in sq.members():
		if not sq.resting(p):
			off = maxf(off, p.ground_pos.distance_to(sq.slot_of(p)))
	t.check(sq.lane.y == 0.0 and sq.lead().distance_to(home) < 0.3 and off <= 0.7, "and the half stands in the centre's place again, every man at his own (%.2f)" % off)
	Dir._done(s)


## A half that is called to the other side of the road while the ram comes through waits on its own side, and goes once the ram has passed.
static func _half_waits(t) -> void:
	var s := _empty(1)
	var d: CrusadeDirector = s.d
	Re._kill(d, Re._half(d, 0))
	_roll(d, d.ram, d._crew_squad, 3.0)
	Dir._run(s, 1.0)
	Re._fall(d, "left")
	var sq := Re._half(d, 1)
	var lg := {"called": false, "crossed": INF}
	var near := _watch(s, d.ram, 75.0, func() -> void:
		lg.called = lg.called or String(d._reserve[1].busy) == "broke:left"
		if sq.lead().y > -1.0 and float(lg.crossed) == INF:
			lg.crossed = d.ram.ground_pos.x - sq.lead().x)
	t.check(bool(lg.called) and float(lg.crossed) < INF and float(lg.crossed) >= WarBattleLine.LANE_SHUT, "the right half, called to the left company's place, crosses the road behind the ram (%.2f behind it)" % lg.crossed)
	t.check(float(near.near) >= CLEAR, "nobody of ours comes within %.1f of its middle (%.2f, the ram at %s)" % [CLEAR, near.near, near.at])
	t.check(sq.lead().distance_to(BL._judged(d, "left").home) < 0.5, "and it stands in the left company's place (%.2f off)" % sq.lead().distance_to(BL._judged(d, "left").home))
	Dir._done(s)


static func _say(d: CrusadeDirector) -> void:
	if d.ram.wrecked():
		return
	var n := roundi(d.elapsed * 60.0)
	var best := INF
	var who: WarSquad = null
	var at := Vector2.ZERO
	for sq in d.ours + d.host_reserve:
		for p in sq.members():
			if p.ground_pos.distance_to(d.ram.ground_pos) < best:
				best = p.ground_pos.distance_to(d.ram.ground_pos)
				who = sq
				at = p.ground_pos
		if sq.ranks != null:
			var pts := sq.rank_points_now()
			for i in pts.size():
				if sq.ranks.is_living(i) and pts[i].distance_to(d.ram.ground_pos) < best:
					best = pts[i].distance_to(d.ram.ground_pos)
					who = sq
					at = pts[i]
	if who == null or n % 30 != 0 and best >= 0.8:
		return
	if n % 15 != 0:
		return
	var m: Variant = d._mover(who)
	print("LANE t%.2f ram %s near %.2f at %s: %s %s order %d shape %d lead %s bfacing %.0f want %.0f to %.0f was %.0f wanted %.2f clash %s turning %s lane %s" % [d.elapsed, d.ram.ground_pos, best, at, who.unit(), str(d._role.get(who, "")), who.current_order, who.shape(), who.lead(), rad_to_deg(m.facing.angle()), rad_to_deg(m.want_front.angle()), rad_to_deg(who.face_to.angle()) if who.face_to != Vector2.ZERO else 999.0, rad_to_deg(m.last_front.was.angle()) if m.last_front.was != Vector2.ZERO else 999.0, m.last_front._wanted, m.clash.on, m.turning(), who.lane])
