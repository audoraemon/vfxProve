extends RefCounted
## Crusade War 4, the Battle Line: where our reserve (Task 7), Halcyon's sharing of our front (Task 8) and the lane for the engines (Task 9) meet.
##  - a half of the reserve in the place of a company that is gone is a part of our front: a body takes a place before it, nobody goes round our end past it; on its way it is none;
##  - a body that goes round our end and is met by a half stays there and fights it;
##  - a body that presses where the ram or the tower has to pass opens its ranks for it and closes them again; a company of ours that has turned in gives up the end that lies in its way, and fights on;
##  - the ram's guards, the Champion with his knights and the foot behind the ram stop at our front, with a lane open there;
##  - the Prophet walks aside from an engine to the side where no foe stands.

const Dir := preload("res://tests/test_crusade_director.gd")
const BL := preload("res://tests/test_crusade_battle_line.gd")
const Res := preload("res://tests/test_crusade_reserve.gd")
const Wrap := preload("res://tests/test_crusade_wrap.gd")
const Lane := preload("res://tests/test_crusade_lane.gd")
const Co := preload("res://tests/test_crusade_companies.gd")
const F := Vector2.LEFT
## No man stands nearer to an engine's middle than this as it goes by.
const CLEAR := 0.8


static func run(t) -> void:
	await t.process_frame  # (the hazards' registry reads the tree's group)
	_half_is_front(t)
	_half_on_its_way(t)
	_half_in_the_centre(t)
	_wrapper_is_met(t)
	for road in 3:
		_ram_behind_a_body(t, road)
	_ram_behind_a_body(t, 1, true)
	for road in 3:
		_tower_behind_a_body(t, road)
	_ram_and_a_turned_company(t)
	for road in 3:
		_guards_stop(t, road)
		_champion_stops(t, road)
	_prophet_and_the_end(t)


## Aldermere's dev host on road `road` with nobody on the way.
static func _dev(road: int) -> Dictionary:
	var s := Dir._world(1, [road, 0])
	var d: CrusadeDirector = s.d
	d._routes.clear()
	d._go_at.clear()
	Dir._run(s, 1.0)
	return s


## `at` seen from our front: x along it (+ our left), y before it.
static func _seen(d: CrusadeDirector, at: Vector2) -> Vector2:
	var o := at - d.line_front()
	return Vector2(o.dot(WarDeploy.side_of(F)), o.dot(F))


## Where the men of `squads` have their places, fighters and ranks.
static func _spots(squads: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for sq: WarSquad in squads:
		for p in sq.members():
			if p.is_alive() and sq.slot_of(p) != Vector2.INF:
				out.append(sq.slot_of(p))
		for i in sq.ranks.size() if sq.ranks != null else 0:
			if sq.ranks.is_living(i):
				out.append(sq.rank_world(i))
	return out


static func _nearest(pts: PackedVector2Array, at: Vector2) -> float:
	var best := INF
	for g in pts:
		best = minf(best, g.distance_to(at))
	return best


## How far the rearmost place of `pts` is behind our front row (less than 0: before it).
static func _behind(d: CrusadeDirector, pts: PackedVector2Array) -> float:
	var most := -INF
	for g in pts:
		most = maxf(most, -_seen(d, g).y)
	return most


## The left company is gone and a half stands in its place: with one body before our centre the next takes a place before the half, which fights it. With our front taken nobody goes round that end.
static func _half_is_front(t) -> void:
	var s := BL._empty()
	var d: CrusadeDirector = s.d
	Res._fall(d, "left")
	Wrap._hardy(d)
	Dir._run(s, 10.0)
	var home := BL._judged(d, "left").home
	var half := Res._half(d, 0)
	t.check(half.lead().distance_to(home) < 0.1, "(the left half stands in the place of the left company)")
	var b := BL._blocks(d)
	BL._put(d, b[0], 9.0, 0.5)
	BL._put(d, b[1], 11.0, 5.5)
	Dir._run(s, 20.0)
	var right := d._battle_companies.find(BL._judged(d, "right"))
	var lg := {"n": 0, "fights": 0, "off": 0.0, "left": 0, "held": 0, "other": 0}
	Dir._run(s, 10.0, func() -> void:
		lg.n += 1
		lg.fights += 1 if half.fighting() > 0 else 0
		lg.off = maxf(lg.off, absf(_seen(d, half.lead()).y))
		lg.held += 1 if not d._end_stands(1) else 0
		lg.other += 1 if d._end_stands(-1) == d.battle_line().in_line(right) else 0
		lg.left += 1 if d._places.has(b[1]) and absf(float(d._places[b[1]]) - _seen(d, home).x) < 2.0 else 0)
	t.check(absf(float(d._places.get(b[0], INF))) < 0.1, "the first body presses our centre (%.2f)" % d._places.get(b[0], INF))
	t.check(lg.left == lg.n, "the second has its place before the half (%d of %d looks, at %.2f)" % [lg.left, lg.n, d._places.get(b[1], INF)])
	t.check(lg.fights * 2 > lg.n and lg.off < 0.5, "and the half fights it, in the line (%d of %d looks, %.2f off)" % [lg.fights, lg.n, lg.off])
	t.check(lg.held == lg.n, "nobody is sent round the end the half holds (%d of %d looks)" % [lg.held, lg.n])
	t.check(lg.other == lg.n, "the other end is free while the company there stands in line, as without the half (%d of %d looks)" % [lg.other, lg.n])
	var box: Dictionary = d._our_line_box()
	t.check(float(box.hi) > _seen(d, home).x + 1.0, "the half is in our line's box (it ends at %.2f, the place is at %.2f)" % [box.hi, _seen(d, home).x])
	Dir._done(s)


## On its way to that place the half is no front, nor is one that stands there on another errand, or fallen.
static func _half_on_its_way(t) -> void:
	var s := BL._empty()
	var d: CrusadeDirector = s.d
	Res._fall(d, "left")
	var half := Res._half(d, 0)
	var lg := {"way": 0, "early": 0}
	Dir._run(s, 10.0, func() -> void:
		if half.current_order == WarSquad.Order.MARCH:
			lg.way += 1
			lg.early += 1 if float(d._front_now().hi) > 4.0 else 0)
	t.check(lg.way > 10 and lg.early == 0, "a half that walks there is no front yet (%d steps, front in %d)" % [lg.way, lg.early])
	t.check(float(d._front_now().hi) > 8.0, "standing there it is (our front ends at %.2f)" % d._front_now().hi)
	var busy: String = d._reserve[0].busy
	d._reserve[0].busy = "end:3"
	t.check(float(d._front_now().hi) < 4.0, "on another errand there it is none (%.2f)" % d._front_now().hi)
	d._reserve[0].busy = busy
	Res._kill(d, half)
	t.check(float(d._front_now().hi) < 4.0, "nor when it has fallen (%.2f)" % d._front_now().hi)
	Dir._done(s)


## A half in the centre's place is front as any company, but not our centre: that rule goes by the company.
static func _half_in_the_centre(t) -> void:
	var s := BL._empty()
	var d: CrusadeDirector = s.d
	Res._fall(d, "centre")
	Dir._run(s, 14.0)
	var front: Dictionary = d._front_now()
	t.check((front.gaps as Array).is_empty() and float(front.centre) == INF, "a half in the centre's place: no gap in our front, and no centre (%d gaps, centre %.1f)" % [(front.gaps as Array).size(), front.centre])
	t.check((front.homes as Array).all(func(h: Dictionary) -> bool: return h.name != "centre"), "nobody prefers its place")
	Dir._done(s)


## The third body goes round our end and a half comes to meet it: the body stays at its point and fights, and is not sent anywhere else.
static func _wrapper_is_met(t) -> void:
	var s := _dev(1)
	var d: CrusadeDirector = s.d
	Wrap._hardy(d)
	var b := Wrap._fill(d)
	BL._put(d, b[2], 16.0, 0.5)
	Dir._run(s, 16.0)
	var e: Dictionary = d._wraps.get(b[2], {}).duplicate()
	t.check(not e.is_empty(), "(the third body has gone round our end)")
	var i := 0 if int(e.get("s", 1)) > 0 else 1
	var lg := {"n": 0, "round": 0, "off": 0.0, "met": 0, "fights": 0}
	Dir._run(s, 30.0, func() -> void:
		lg.n += 1
		lg.round += 1 if d._wraps.has(b[2]) and int(d._wraps[b[2]].s) == int(e.s) else 0
		lg.off = maxf(lg.off, b[2].lead().distance_to(e.to))
		lg.met += 1 if Res._half(d, i).fighting() > 0 and String(d._reserve[i].busy).begins_with("end:") else 0
		lg.fights += 1 if b[2].members().any(func(m: WarSquad) -> bool: return m.fighting() > 0) else 0)
	t.check(lg.met > 50, "the half on that side has come to it and fights (%d of %d looks)" % [lg.met, lg.n])
	t.check(lg.round == lg.n and lg.off < 0.3 and Wrap._log(d).size() == 1, "the body stays at our end (%d of %d looks, %.2f off its point, sent round %d times)" % [lg.round, lg.n, lg.off, Wrap._log(d).size()])
	t.check(lg.fights * 2 > lg.n, "and fights there (%d of %d looks)" % [lg.fights, lg.n])
	Dir._done(s)


## Halcyon's bodies press the Capital's front (`dev`: Aldermere's, where the third goes round an end) when the ram comes up behind them on road `road` and goes through our line: none of their places is within CLEAR of its
## middle, none of them comes through our line after it, and they keep their places: with the ram gone every man is in his row again and a body presses our centre.
static func _ram_behind_a_body(t, road: int, dev := false) -> void:
	var s := _dev(road) if dev else Lane._empty(road)
	var d: CrusadeDirector = s.d
	Wrap._hardy(d)
	var b := BL._blocks(d)
	var n := mini(b.size(), 3)
	for k in n:
		BL._put(d, b[k], 6.0 + 2.0 * float(k), [0.5, 5.8, -5.8][k])
	Dir._run(s, 12.0)
	Lane._roll(d, d.ram, d._crew_squad, 24.0)
	var lg := {"near": INF, "at": Vector2.ZERO, "through": -INF, "open": 0, "moves": 0}
	var was := {}
	Dir._run(s, 100.0, func() -> void:
		lg.open = maxi(lg.open, Lane._open(d))
		for k in n:
			var spots := _spots(b[k].members())
			var x := _nearest(spots, d.ram.ground_pos)
			if x < lg.near:
				lg.near = x
				lg.at = _seen(d, d.ram.ground_pos)
			lg.through = maxf(lg.through, _behind(d, spots))
			var u := float(d._places.get(b[k], INF))
			if was.has(k) and absf(float(was[k]) - u) > 0.1:
				lg.moves += 1
			was[k] = u)
	t.check(_seen(d, d.ram.ground_pos).y < -1.5 and lg.open > 0, "road %d, %d bodies: (the ram has gone through our line by its lane, %s)" % [road, n, _seen(d, d.ram.ground_pos)])
	t.check(lg.near >= CLEAR, "road %d: Halcyon's bodies leave the ram's way free (%.2f from its middle, the ram at %s)" % [road, lg.near, lg.at])
	t.check(lg.through < 0.0, "road %d: none of them follows it through our line (%.2f behind our front)" % [road, lg.through])
	t.check(lg.moves <= 4 * n, "road %d: they do not go to and fro (%d changes of place, %d bodies)" % [road, lg.moves, n])
	t.check(b.all(func(x: WarBattalion) -> bool: return x.members().all(func(m: WarSquad) -> bool: return m._lanes.is_empty())), "road %d: with the ram gone their ranks are closed again" % road)
	t.check(dev or b.any(func(x: WarBattalion) -> bool: return absf(float(d._places.get(x, INF))) < 0.1), "road %d: and a body presses our centre" % road)
	Dir._done(s)


## The tower rolls faster than the ram and may cross our front aslant: it has its way free too.
static func _tower_behind_a_body(t, road: int) -> void:
	var s := Lane._empty(road)
	var d: CrusadeDirector = s.d
	Wrap._hardy(d)
	d._arrive_tools()
	Dir._run(s, 0.5)
	for eng: Variant in [d.ram, d.catapult]:
		if eng != null and is_instance_valid(eng):
			eng.ground_pos = Vector2(-20.0, 8.0)  # (the tower alone, for this look)
	var b := BL._blocks(d)
	var n := mini(b.size(), 3)
	for k in n:
		BL._put(d, b[k], 6.0 + 2.0 * float(k), [0.5, 5.8, -5.8][k])
	Dir._run(s, 12.0)
	Lane._roll(d, d.tower, d._tower_crew, 14.0)
	d._tower_load.snap(Vector2(-20.0, 8.0), -F)
	var lg := {"near": INF, "at": Vector2.ZERO, "open": 0}
	Dir._run(s, 45.0, func() -> void:
		d.tower.tick(Dir.DT)
		for k in n:
			for m: WarSquad in b[k].members():
				lg.open += 1 if not m._lanes.is_empty() else 0
			var x := _nearest(_spots(b[k].members()), d.tower.ground_pos)
			if x < lg.near:
				lg.near = x
				lg.at = _seen(d, d.tower.ground_pos))
	t.check(_seen(d, d.tower.ground_pos).y < -1.5, "road %d: (the tower has gone through our line, %s)" % [road, _seen(d, d.tower.ground_pos)])
	t.check(lg.near >= CLEAR, "road %d: Halcyon's bodies leave the tower's way free (%.2f from its middle, the tower at %s, %d steps with a lane)" % [road, lg.near, lg.at, lg.open])
	Dir._done(s)


const MEN_IN_WAY := 2


## The right company has turned in on a body before our centre when the ram comes on the road beside it: it fights on there, nobody of it has his place within CLEAR of the ram's middle or in another's, and with the ram gone
## everybody has his own again. A man at a foe goes up to LEASH_FIGHT from his place and may come nearer: not more than MEN_IN_WAY of them at once.
static func _ram_and_a_turned_company(t) -> void:
	var s := Lane._empty(0)
	var d: CrusadeDirector = s.d
	Wrap._hardy(d)
	BL._put(d, BL._blocks(d)[0], 6.0)
	Dir._run(s, 25.0)
	var c := BL._judged(d, "right")
	t.check(c.state == WarBattleLine.State.TURN_IN, "(the right company has turned in)")
	Lane._roll(d, d.ram, d._crew_squad, 14.0)
	var right: Array[WarSquad] = Co.company(d, "right").squads
	var lg := {"near": INF, "at": Vector2.ZERO, "n": 0, "in": 0, "fights": 0, "ceded": 0, "apart": INF, "men": 0, "most": 0}
	Dir._run(s, 75.0, func() -> void:
		var x := _nearest(_spots(right), d.ram.ground_pos)
		if x < lg.near:
			lg.near = x
			lg.at = _seen(d, d.ram.ground_pos)
		var men := 0
		for g in Lane._men(d):
			men += 1 if g.distance_to(d.ram.ground_pos) < CLEAR else 0
		lg.men += men
		lg.most = maxi(lg.most, men)
		lg.n += 1
		lg.in += 1 if c.state == WarBattleLine.State.TURN_IN else 0
		lg.fights += 1 if right.any(func(m: WarSquad) -> bool: return m.fighting() > 0) else 0
		if right.any(func(m: WarSquad) -> bool: return not m._ceded.is_empty()):
			lg.ceded += 1
			if lg.ceded == 90:  # (9 s: everybody has come to his place)
				var spots := _spots(right)
				for i in spots.size():
					for k in i:
						lg.apart = minf(lg.apart, spots[i].distance_to(spots[k])))
	t.check(lg.near >= CLEAR, "nobody has his place in the ram's way out there (%.2f from its middle, the ram at %s)" % [lg.near, lg.at])
	t.check(lg.most <= MEN_IN_WAY, "and at most %d men fight their way into it (%d at once, %d in all looks)" % [MEN_IN_WAY, lg.most, lg.men])
	t.check(lg.ceded > 50 and lg.apart > 0.3, "the company gives up its end for it, and nobody has his place in another's (%d steps, %.2f apart)" % [lg.ceded, lg.apart])
	t.check(lg.in == lg.n and lg.fights * 10 > lg.n * 8, "it stays turned in and fights on (%d and %d of %d steps)" % [lg.in, lg.fights, lg.n])
	t.check(_seen(d, d.ram.ground_pos).y < -2.5 and right.all(func(m: WarSquad) -> bool: return m._ceded.is_empty()), "with the ram gone everybody has his place again")
	Dir._done(s)


## The ram's guards walk with it as far as our front and fight there while it goes on by its lane, also the squad that walks beside it past our line's end.
static func _guards_stop(t, road: int) -> void:
	var s := _dev(road)
	var d: CrusadeDirector = s.d
	Wrap._hardy(d)
	var b := BL._blocks(d)[0]
	var squads := b.members().duplicate()
	Wrap._ram_near(s)
	BL._put(d, b, 9.0, (d.ram.ground_pos - d._anchors.line).y)
	d._press_to.erase(b)
	d._escort_mover(b, d.ram)
	var lg := {"behind": -INF, "open": 0, "fights": 0}
	Dir._run(s, 40.0, func() -> void:
		lg.behind = maxf(lg.behind, _behind(d, _spots(squads)))
		lg.open = maxi(lg.open, Lane._open(d))
		var now := 0
		for sq: WarSquad in squads:
			now += sq.fighting()
		lg.fights = maxi(lg.fights, now))
	t.check(_seen(d, d.ram.ground_pos).y < 0.0 and lg.open > 0, "road %d: (the ram goes through our line by a lane, %s)" % [road, _seen(d, d.ram.ground_pos)])
	t.check(d._escorts.is_empty() and lg.behind <= 0.0, "road %d: its guards stop at our front (%.2f behind it, %d still beside the ram)" % [road, lg.behind, d._escorts.size()])
	t.check(lg.fights > 4, "road %d: and fight there (%d)" % [road, lg.fights])
	Dir._done(s)


## So does the Champion with his knights.
static func _champion_stops(t, road: int) -> void:
	var s := _dev(road)
	var d: CrusadeDirector = s.d
	Wrap._hardy(d)
	d._stage["champion"] = true
	d._arrive_champion()
	d._ride_champion()
	var sq := d._champion_squad()
	var party := [sq]
	for h in d.halcyon:
		if h == sq or String(d._role[h]) == "guard":
			Wrap._stand_at(h, Vector2(8.0, 0.5))
			if h != sq:
				party.append(h)
			for p in h.members():
				p.health = 1.0e6
	d._routes[sq].i = (d._routes[sq].pts as Array).size()
	sq.order(WarSquad.Order.MARCH, d._champion_goal)
	Wrap._ram_near(s)
	var lg := {"behind": -INF, "man": -INF, "open": 0}
	Dir._run(s, 50.0, func() -> void:
		lg.behind = maxf(lg.behind, _behind(d, _spots(party)))
		lg.man = maxf(lg.man, -_seen(d, d.champion.ground_pos).y)
		lg.open = maxi(lg.open, Lane._open(d)))
	t.check(_seen(d, d.ram.ground_pos).y < -1.5 and lg.open > 0, "road %d: (the ram goes through our line by a lane, %s)" % [road, _seen(d, d.ram.ground_pos)])
	t.check(lg.behind <= 0.0 and lg.man < 0.6, "road %d: the Champion and his %d squads of knights stop at our front (their places %.2f behind it, he %.2f)" % [road, party.size() - 1, lg.behind, lg.man])
	Dir._done(s)


## A body stands at our end, and a half of ours with it, when the ram sends the Prophet aside: he goes to the other side. With nobody at an end he goes as he did.
static func _prophet_and_the_end(t) -> void:
	for e: int in [1, -1]:
		var s := _dev(1)
		var d: CrusadeDirector = s.d
		Wrap._hardy(d)
		d.prophet.health = 1.0e6
		var b := Wrap._fill(d)
		BL._put(d, b[2], 16.0, 0.5 * float(e))
		Dir._run(s, 16.0)
		t.check(d._wraps.has(b[2]) and int(d._wraps[b[2]].s) == e, "(a body stands at our end %d)" % e)
		Lane._roll(d, d.ram, d._crew_squad, 5.5)
		var lg := {"foe": INF, "ram": INF, "aside": 0.0}
		Dir._run(s, 32.0, func() -> void:
			var at: Vector2 = d.prophet.ground_pos
			var foes := PackedVector2Array()
			for x in b:
				foes.append_array(_spots(x.members()))
			lg.foe = minf(lg.foe, _nearest(foes, at))
			lg.ram = minf(lg.ram, at.distance_to(d.ram.ground_pos))
			lg.aside = maxf(lg.aside, -_seen(d, at).x * float(e))
			if int(d.elapsed * 60.0 + 0.5) % 120 == 0:
				var line := ""
				for body: Dictionary in d._bodies_near():
					var m := WarBattleLine._measure(body, d.battle_line()._origin, BL.F)
					line += " [%d %.2f..%.2f near %.2f]" % [body.id, m.get("lo", 0.0), m.get("hi", 0.0), m.get("near", 0.0)]
				print("DBG prophet end %d t%.1f at %s by %s ram %s wraps %s%s" % [e, d.elapsed, str(_seen(d, at)), str(_seen(d, d._prophet_by)), str(_seen(d, d.ram.ground_pos)), str(d._wraps.has(b[2])), line]))
		t.check(lg.foe > 1.5, "end %d: the Prophet, aside for the ram, keeps clear of the body there (%.2f)" % [e, lg.foe])
		t.check(lg.ram >= 1.6 and lg.aside > 3.0, "end %d: he stands on the other side of the road (%.2f), %.2f from the ram at the nearest" % [e, lg.aside, lg.ram])
		Dir._done(s)
