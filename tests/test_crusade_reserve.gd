extends RefCounted
## Our reserve on the field (Crusade War 4, the Battle Line, Task 7): the brawlers' two halves wait behind the line, walk to where it needs them (the place of a company that is gone, a body at an end of the
## line or behind it, the company that has lost the most men), and walk back to their posts. Headless, on the director test's real War Field.

const Dir := preload("res://tests/test_crusade_director.gd")
const Co := preload("res://tests/test_crusade_companies.gd")
const BL := preload("res://tests/test_crusade_battle_line.gd")
const HM := preload("res://tests/test_war_hazard_march.gd")
const F := Vector2(-1.0, 0.0)
const S := WarBattleLine.State


static func run(t) -> void:
	await t.process_frame  # (the hazards' registry reads the tree's group)
	_waits(t)
	_riders(t)
	_riders_in_battle(t)
	_blades_and_the_wall(t)
	_broken_company(t)
	_gone_company(t)
	_worn_company(t)
	_worn_out_of_line(t)
	_one_look(t)
	_both_ends(t)
	_pit_on_the_way(t)
	_pit_in_the_place(t)
	_lifted_on_the_way(t)
	_breaks_on_the_way(t)
	_half_falls(t)


## The squad of half `i` (0 the left one).
static func _half(d: CrusadeDirector, i: int) -> WarSquad:
	var squads := d._half_squads(i)
	return squads[0] if not squads.is_empty() else null


static func _post(d: CrusadeDirector, i: int) -> Vector2:
	return (d._anchors.reserve as Array)[i]


static func _told(s: Dictionary) -> int:
	return (s.banners as Array[String]).count(CrusadeDirector.BANNER_RESERVE)


static func _at_post(d: CrusadeDirector, i: int) -> bool:
	var sq := _half(d, i)
	return sq.current_order == WarSquad.Order.HOLD and sq.lead().distance_to(_post(d, i)) < 0.06 and sq.facing.distance_to(F) < 0.05


## Every man of the company `name` runs for `seconds`.
static func _frighten(d: CrusadeDirector, name: String, seconds: float) -> void:
	for sq: WarSquad in Co.company(d, name).squads:
		sq.wake_all_rest()
		for i in sq.ranks.size() if sq.ranks != null else 0:
			d.wake_rank(sq, i, WarSquad.Wake.WORK)
		for p in sq.members():
			p.panic(p.ground_pos + F, seconds, &"test")


## `n` men of the company `name` fall (all of them: -1), its ranks first.
static func _fall(d: CrusadeDirector, name: String, n := -1) -> void:
	var left := n if n >= 0 else 1 << 20
	for sq: WarSquad in Co.company(d, name).squads:
		for i in sq.ranks.size() if sq.ranks != null else 0:
			if left > 0 and sq.ranks.is_living(i):
				d.hurt_rank(sq, i, 999.0, &"frenzy")
				left -= 1
	for sq: WarSquad in Co.company(d, name).squads:
		if left <= 0:
			return
		sq.wake_all_rest()
		for p in sq.members():
			if left > 0:
				Co.fell(d, sq, p)
				left -= 1


## The whole squad `sq` falls.
static func _kill(d: CrusadeDirector, sq: WarSquad) -> void:
	for i in sq.ranks.size() if sq.ranks != null else 0:
		if sq.ranks.is_living(i):
			d.hurt_rank(sq, i, 999.0, &"frenzy")
	sq.wake_all_rest()
	for p in sq.members():
		Co.fell(d, sq, p)


static func _waits(t) -> void:
	var s := BL._empty()
	var d: CrusadeDirector = s.d
	Dir._run(s, 5.0)
	t.check(_half(d, 0).lead().y > 0.0 and _half(d, 1).lead().y < 0.0, "half 0 is the left one")
	t.check(_at_post(d, 0) and _at_post(d, 1) and _told(s) == 0, "nobody near: both halves hold their posts, nothing is told")
	Dir._done(s)


## The riders of Aldermere's level 7 ride in beside our line, from either edge, with our archers on the wall: the half on their side meets them before they are 3 s behind the line.
static func _riders(t) -> void:
	var sides := {}
	for seed_value in [1, 2, 3, 4, 5, 6]:
		if sides.size() == 2:
			break
		var s := Dir._world(seed_value, [], CrusadeMuster.make("aldermere", 198, 0, 7))
		var d: CrusadeDirector = s.d
		var south := d.field.flank_north()
		if sides.has(south) or d._riders_entry.is_empty():
			Dir._done(s)
			continue
		sides[south] = true
		d._routes.clear()
		d._go_at.clear()
		Dir._run(s, 1.0)
		d._ride_riders()
		var i := 0 if south else 1
		var half := _half(d, i)
		var lg := {"t": 0.0, "met": INF, "prophet": INF, "rear": INF, "went": false}
		var rear: float = d._anchors.line.x + WarFormation.BLOCK_GAP_Y * float(WarBattleLine.ROWS - 1)
		Dir._run(s, 40.0, func() -> void:
			lg.t = float(lg.t) + Dir.DT
			lg.went = lg.went or String(d._reserve[i].busy).begins_with("end:")
			for p in d.riders.members():
				if not p.is_alive():
					continue
				if absf(p.ground_pos.y) <= float(d._anchors.line_span) and p.ground_pos.x >= rear:
					lg.rear = minf(float(lg.rear), float(lg.t))
				if d.prophet.is_alive() and p.ground_pos.distance_to(d.prophet.ground_pos) < 1.5:
					lg.prophet = minf(float(lg.prophet), float(lg.t))
				for q in half.members():
					if lg.went and q.is_alive() and not half.resting(q) and q.ground_pos.distance_to(p.ground_pos) < 1.0:  # (on its errand: not one whom they ride down at his post)
						lg.met = minf(float(lg.met), float(lg.t)))
		var name := "south" if south else "north"
		t.check(bool(lg.went) and float(lg.met) < INF, "riders from the %s: the half on their side goes out to them (met at %.1f s, at the Prophet %.1f, behind the line %.1f)" % [name, lg.met, lg.prophet, lg.rear])
		t.check(float(lg.met) < INF and float(lg.met) <= float(lg.rear) + 3.0, "no later than 3 s after they are behind the line (met %.1f, behind the line %.1f)" % [lg.met, lg.rear])
		t.check(_told(s) == 1, "THE RESERVE GOES IN is told once (%d)" % _told(s))
		Dir._done(s)
	t.check(sides.size() == 2, "(riders from both edges)")


## The same in a battle nobody has staged: the riders come at their own hour, no man on our wall is their foe, none of them stays at its foot, and they come to our line's rear or to a half; the near half goes and meets them.
static func _riders_in_battle(t) -> void:
	var s: Dictionary
	for seed_value in [1, 2, 3, 4, 5, 6]:
		s = Dir._world(seed_value, [], CrusadeMuster.make("aldermere", 198, 0, 7))
		if not (s.d as CrusadeDirector)._riders_entry.is_empty():
			break
		Dir._done(s)
	var d: CrusadeDirector = s.d
	Dir._run(s, WarRiders.RIDERS_AT)
	var i := 0 if d.field.flank_north() else 1
	var rear: float = d._anchors.line.x + WarFormation.BLOCK_GAP_Y * float(WarBattleLine.ROWS - 1)
	var on := {}
	var lg := {"perched": 0, "foot": 0.0, "came": INF, "met": INF, "went": false, "n": 0}
	Dir._run(s, 45.0, func() -> void:
		if d.riders == null:
			return
		lg.n = d.riders.alive_count()
		lg.went = lg.went or String(d._reserve[i].busy).begins_with("end:")
		var foot := false
		for p in d.riders.members():
			if not p.is_alive():
				continue
			var foe: Variant = p.fight_target
			var up: bool = foe != null and is_instance_valid(foe) and d._wall_slot.has((foe as Person).get_instance_id())
			var id: int = p.get_instance_id()
			on[id] = int(on.get(id, 0)) + 1 if up else 0  # (a rider without a foe turns on whoever has just struck him, until his squad's next look)
			lg.perched += 1 if float(on[id]) * Dir.DT > WarSquad.LOOK + 0.01 else 0
			foot = foot or (p.ground_pos.x > 33.4 and absf(p.ground_pos.y) > 6.0)
			if absf(p.ground_pos.y) <= float(d._anchors.line_span) and p.ground_pos.x >= rear:
				lg.came = minf(float(lg.came), d.elapsed)
			for half in d._half_squads(i):
				for q in half.members():
					if q.is_alive() and not half.resting(q) and q.ground_pos.distance_to(p.ground_pos) < 1.0:
						lg.came = minf(float(lg.came), d.elapsed)
						if lg.went:
							lg.met = minf(float(lg.met), d.elapsed)
		if foot:
			lg.foot = float(lg.foot) + Dir.DT)
	t.check(int(lg.perched) == 0 and float(lg.foot) < 1.0, "in a real battle no rider picks a man on the wall (%d looks) nor stands at its foot (%.1f s)" % [lg.perched, lg.foot])
	t.check(float(lg.came) < WarRiders.RIDERS_AT + 25.0, "they reach the line's rear or a half (at %.1f s)" % lg.came)
	t.check(lg.went and float(lg.met) < INF, "and the near half goes and meets them (at %.1f s, %d of them left)" % [lg.met, lg.n])
	Dir._done(s)


## Of Halcyon's squads only the crossbows take a man on the wall for their foe; a blade takes him only once he is down from it.
static func _blades_and_the_wall(t) -> void:
	var s := Dir._world(1, [], CrusadeMuster.make("aldermere", 198, 0, 7))
	var d: CrusadeDirector = s.d
	Dir._run(s, 1.0)
	d._ride_riders()
	d._squad(WarSquad.SIDE_HALCYON, WarUnits.H1, 4, "", d.field.road()[0], "guard")  # (the Champion's guard comes with the third wave)
	var archer: Person = d.wall_archers[0].members()[0]
	var up := archer.ground_pos
	var foes: Array[Person] = [archer]
	var picks := {}
	var down := {}
	for sq in d.halcyon:
		if sq.members().is_empty() or sq.passive:
			continue
		var p := sq.members()[0]
		var at := p.ground_pos
		p.ground_pos = up + F * 1.95
		if sq._nearest(p, foes) == archer:
			picks[String(d._role[sq])] = true
		archer.ground_pos = up + F * 3.0
		if sq._nearest(p, foes) == archer:
			down[String(d._role[sq])] = true
		archer.ground_pos = up
		p.ground_pos = at
	t.check(picks.keys() == ["shoot"], "only the crossbows pick a man on the wall (%s)" % [picks.keys()])
	t.check(down.has("riders") and down.has("flank") and down.has("guard") and down.has("line"), "off the wall every blade does (%s)" % [down.keys()])
	Dir._done(s)


## The right company breaks: the half behind it takes its place in the line and faces west; the company back, the half walks to its post and holds there.
static func _broken_company(t) -> void:
	var s := BL._empty()
	var d: CrusadeDirector = s.d
	var c := BL._judged(d, "right")
	_frighten(d, "right", 25.0)
	Dir._run(s, 12.0)
	var sq := _half(d, 1)
	t.check(c.broken and sq.lead().distance_to(c.home) < 0.06 and sq.facing.distance_to(F) < 0.1, "the right half stands in the broken company's place, facing west (%.2f off)" % sq.lead().distance_to(c.home))
	t.check(_at_post(d, 0) and _told(s) == 1, "the other half stays, and it is told once")
	for i in 60:
		if not c.broken:
			break
		Dir._run(s, 1.0)
	t.check(not c.broken, "(the company has rallied)")
	Dir._run(s, 15.0)
	t.check(_at_post(d, 1) and String(d._reserve[1].busy) == "", "it is back at its post (%.2f off)" % sq.lead().distance_to(_post(d, 1)))
	Dir._run(s, 12.0)
	t.check(sq.resting_count() >= sq.members().size() - 1, "its men rest at their places there, but for the banner's man (%d of %d)" % [sq.resting_count(), sq.members().size()])
	_frighten(d, "right", 10.0)
	Dir._run(s, 5.0)
	t.check(String(d._reserve[1].busy) == "broke:right" and _told(s) == 1, "called again it goes again, untold")
	Dir._done(s)


## The left company is killed whole, and two blocks of Halcyon's press our front (the first goes for our centre, the next before the gone company): the left half stands there in the line, as far out as the line is, and
## fights the block before it.
static func _gone_company(t) -> void:
	var s := BL._empty()
	var d: CrusadeDirector = s.d
	var c := BL._judged(d, "left")
	_fall(d, "left")
	Dir._run(s, 10.0)
	var sq := _half(d, 0)
	t.check(c.alive == 0 and sq.lead().distance_to(c.home) < 0.06, "the left half holds the place of a company that is gone (%.2f off)" % sq.lead().distance_to(c.home))
	BL._put(d, BL._blocks(d)[0], 9.0, 0.5)
	BL._put(d, BL._blocks(d)[1], 11.0, 5.5)
	var lg := {"fights": 0, "n": 0, "off": 0.0}
	Dir._run(s, 20.0)
	Dir._run(s, 10.0, func() -> void:
		lg.n = int(lg.n) + 1
		lg.fights = int(lg.fights) + (1 if sq.fighting() > 0 else 0)
		lg.off = maxf(float(lg.off), absf((sq.lead() - d.line_front()).dot(F))))
	t.check(d.battle_line().out() > 1.0 and float(lg.off) < 0.5, "the line steps out and the half with it (%.2f out, %.2f from its front at the most)" % [d.battle_line().out(), lg.off])
	t.check(int(lg.fights) * 2 > int(lg.n), "it fights there (%d of %d looks)" % [lg.fights, lg.n])
	t.check(_at_post(d, 1), "the right half stays at its post")
	Dir._done(s)


## The centre has lost half of its men in the fight: one half comes up close behind the rows that still stand; as these thin out it moves up into the hole and fights. Out of contact it goes back.
static func _worn_company(t) -> void:
	var s := BL._empty()
	var d: CrusadeDirector = s.d
	var c := BL._judged(d, "centre")
	var b := BL._blocks(d)[0]
	BL._put(d, b, 9.0)
	for i in 40:
		if c.touching:
			break
		Dir._run(s, 0.5)
	t.check(c.touching and d._reserve.all(func(h: Dictionary) -> bool: return h.busy == ""), "(the centre fights, nobody is called)")
	_fall(d, "centre", c.alive / 2)
	for h in d._reserve:
		h.x = 9.0  # (left over from another company)
	for k in 10:
		if d._reserve.any(func(h: Dictionary) -> bool: return h.busy != ""):
			break
		Dir._run(s, 0.5)
	var i := 0 if String(d._reserve[0].busy) != "" else 1
	t.check(String(d._reserve[i].busy) == "worn:centre" and String(d._reserve[1 - i].busy) == "", "one half is sent to the worn centre (%s, %s)" % [d._reserve[0].busy, d._reserve[1].busy])
	t.check((d._worn_place({"x": 0.0}, 1).at as Vector2).distance_to(d._reserve[i].at) < 0.01, "to the place it would have with no errand before this one")
	var sq := _half(d, i)
	Dir._run(s, 14.0)
	var back := (c.at - sq.lead()).dot(c.face)
	t.check(back > 0.5 and back < 1.9 and absf((sq.lead() - c.at).y) <= c.half, "it stands close behind the company's rows, %.2f behind its front" % back)
	_fall(d, "centre", c.alive * 2 / 3)
	var lg := {"fights": 0, "n": 0}
	Dir._run(s, 2.0)
	Dir._run(s, 10.0, func() -> void:
		lg.n = int(lg.n) + 1
		lg.fights = int(lg.fights) + (1 if sq.fighting() > 0 else 0))
	var up := (c.at - sq.lead()).dot(c.face)
	t.check(up < back - 0.3 and int(lg.fights) * 2 > int(lg.n), "with a third of these left it stands %.2f behind the front, and its men fight (%d of %d looks)" % [up, lg.fights, lg.n])
	BL._away(d, b)
	Dir._run(s, 25.0)
	t.check(_at_post(d, i), "the block gone, it is at its post again (%.2f off)" % sq.lead().distance_to(_post(d, i)))
	Dir._done(s)


## The left company has turned in on a block's side and is worn there: the half takes its place in the line, which it has left open, and does not walk out into the field after it.
static func _worn_out_of_line(t) -> void:
	var s := BL._empty()
	var d: CrusadeDirector = s.d
	var c := BL._judged(d, "left")
	var b := BL._blocks(d)[0]
	BL._put(d, b, 9.0)
	for i in 80:
		if c.state == S.TURN_IN and c.touching:
			break
		Dir._run(s, 0.5)
	t.check(c.state == S.TURN_IN and c.touching, "(the left company has turned in and fights)")
	_fall(d, "left", c.alive / 2)
	var lg := {"out": 0.0, "called": false}
	var sq := _half(d, 0)
	Dir._run(s, 16.0, func() -> void:
		lg.called = lg.called or String(d._reserve[0].busy) == "worn:left"
		lg.out = maxf(float(lg.out), (sq.lead() - d.line_front()).dot(F)))
	var place := c.home + F * d.battle_line().out()
	t.check(bool(lg.called) and absf(sq.lead().y - c.home.y) < 0.3 and sq.lead().distance_to(place) < 1.5, "the left half stands in the place it left (%.2f off)" % sq.lead().distance_to(place))
	t.check(float(lg.out) < 0.3, "and never before our front (%.2f)" % lg.out)
	Dir._done(s)


## A block that swings is beside our line for a single look now and then: a half goes only when the body is still there at the next look, and one it is at is not lost by it.
static func _one_look(t) -> void:
	var s := BL._empty()
	var d: CrusadeDirector = s.d
	var pts := PackedVector2Array([Vector2(28.0, 11.0), Vector2(28.0, 11.5), Vector2(28.0, 12.0)])
	var there: Array[Dictionary] = [{"id": 3, "pts": pts, "lead": Vector2(28.0, 11.5), "face": -F, "hw": 0.5, "deep": 0.0}]
	var gone: Array[Dictionary] = []
	for look in 2:
		d._reserve_look(there)
		t.check(String(d._reserve[0].busy) == "" and _told(s) == 0, "a body there for one look calls nobody (%s)" % d._reserve[0].busy)
		d._reserve_look(gone)
	d._reserve_look(there)
	d._reserve_look(there)
	t.check(String(d._reserve[0].busy) == "end:3" and _told(s) == 1, "there at two looks in a row it does (%s)" % d._reserve[0].busy)
	Dir._done(s)


## A body beside each end of the line: both halves go, each to its own side, and are home again when the bodies are gone.
static func _both_ends(t) -> void:
	var s := BL._empty()
	var d: CrusadeDirector = s.d
	var bows: Array[WarSquad] = []
	for sq in d.halcyon:
		if String(d._role[sq]) == "shoot" and bows.size() < 2:
			bows.append(sq)
	t.check(bows.size() == 2, "(two squads of crossbows)")
	for k in bows.size():
		var sq := bows[k]
		var block := d.block_of(sq)
		sq.come_on()
		if block != null:
			d._offstage.erase(block)
			block.release(sq)
		var at: Vector2 = WarDeploy.FLANK_SHOT[k]
		sq.order(WarSquad.Order.SHOOT, at)
		sq.snap(at, Vector2(0.0, signf(-at.y)))
	Dir._run(s, 1.0)
	t.check(String(d._reserve[0].busy).begins_with("end:") and String(d._reserve[1].busy).begins_with("end:"), "the crossbows at their two stands call both halves (%s, %s)" % [d._reserve[0].busy, d._reserve[1].busy])
	var fights := [0, 0]
	Dir._run(s, 28.0, func() -> void:
		for i in 2:
			fights[i] += 1 if _half(d, i).fighting() > 0 else 0)
	for i in 2:
		var sq := _half(d, i)
		t.check(signf(sq.lead().y) == (1.0 if i == 0 else -1.0) and absf(sq.lead().y) > 9.0 and int(fights[i]) > 20, "half %d fights at its own side's (%s, in %d looks)" % [i, sq.lead(), fights[i]])
	for sq in bows:
		sq.snap(Vector2(-20.0, signf(sq.lead().y) * 5.0), -F)
	Dir._run(s, 30.0)
	t.check(_at_post(d, 0) and _at_post(d, 1), "the crossbows gone, both are home")
	Dir._done(s)


## A pit on the half's way to its errand: it goes round, nobody of ours is ever in it, no bridge is asked for, nobody says the host goes round.
static func _pit_on_the_way(t) -> void:
	var s := BL._empty()
	var d: CrusadeDirector = s.d
	BL._with_pits(s)
	var c := BL._judged(d, "right")
	var post := _post(d, 0)
	# the left half's way to the right company's place, with the right half gone
	_kill(d, _half(d, 1))
	Dir._run(s, 0.5)
	var at := post.lerp(c.home, 0.5) - F * 0.6
	var pit := HM._pit(s, at, 0.7)
	_fall(d, "right")
	var lg := {"in": 0}
	Dir._run(s, 40.0, func() -> void: lg["in"] = maxi(int(lg["in"]), BL._ours_in(d, at, 0.7)))
	var sq := _half(d, 0)
	t.check(String(d._reserve[0].busy) == "broke:right" and sq.lead().distance_to(c.home) < 0.3, "the left half comes to the right company's place round a pit (%.2f off)" % sq.lead().distance_to(c.home))
	t.check(int(lg["in"]) == 0 and pit.fallen == 0, "nobody of ours is ever in it (%d, %d fell)" % [lg["in"], pit.fallen])
	t.check(d.bridge_calls.is_empty() and HM._banners(s, CrusadeDirector.BANNER_HOST_HALTS) == 0 and HM._banners(s, CrusadeDirector.BANNER_HOST_ROUND) == 0, "it asks for no bridge, and nobody says that the host halts")
	BL._drop(s, [pit])


## A pit in the place itself: the half stands at the edge, and takes the place once the pit has closed.
static func _pit_in_the_place(t) -> void:
	var s := BL._empty()
	var d: CrusadeDirector = s.d
	BL._with_pits(s)
	var c := BL._judged(d, "left")
	_fall(d, "left")
	Dir._run(s, 0.2)
	var pit := HM._pit(s, c.home, 1.2)
	var lg := {"in": 0}
	Dir._run(s, 20.0, func() -> void: lg["in"] = maxi(int(lg["in"]), BL._ours_in(d, c.home, 1.2)))
	var sq := _half(d, 0)
	t.check(sq.lead().distance_to(c.home) > 1.2 and sq.lead().distance_to(c.home) < 4.0 and int(lg["in"]) == 0, "it stands at the pit's edge (%.2f from its middle), nobody in it (%d)" % [sq.lead().distance_to(c.home), lg["in"]])
	pit.free()
	Dir._run(s, 12.0)
	t.check(sq.lead().distance_to(c.home) < 0.06, "the pit closed, it takes the place (%.2f off)" % sq.lead().distance_to(c.home))
	BL._drop(s, [])


## The whole half is lifted on its march and set down behind its way: it goes on to its errand on its own feet.
static func _lifted_on_the_way(t) -> void:
	var s := BL._empty()
	var d: CrusadeDirector = s.d
	var c := BL._judged(d, "left")
	_fall(d, "left")
	Dir._run(s, 3.0)
	var sq := _half(d, 0)
	t.check(sq.current_order == WarSquad.Order.MARCH, "(the half marches)")
	var men := sq.members().duplicate()
	var from := {}
	for p in men:
		from[p.get_instance_id()] = p.ground_pos + Vector2(1.0, 2.0)
	Dir._run(s, 6.0, func() -> void:
		for p in men:
			p.state = DummyEnemy.State.PULLED
			p.ground_pos = from[p.get_instance_id()])
	for p in men:
		p.release()
	var lg := {"jump": 0.0}
	Dir._run(s, 20.0, func() -> void:
		for p in men:
			lg.jump = maxf(float(lg.jump), p.ground_pos.distance_to(from[p.get_instance_id()]))
			from[p.get_instance_id()] = p.ground_pos)
	var off := 0.0
	for p in men:
		off = maxf(off, p.ground_pos.distance_to(sq.slot_of(p)))
	t.check(String(d._reserve[0].busy) == "broke:left" and sq.lead().distance_to(c.home) < 0.06 and off < 1.2, "set down it comes to the place (its lead %.2f off, a man %.2f from his slot at the most)" % [sq.lead().distance_to(c.home), off])
	t.check(float(lg.jump) < 0.3, "on its own feet (%.2f in one frame at the most)" % lg.jump)
	Dir._done(s)


## The half breaks on its march: the other takes the errand. Rallied while that one is there, it goes home; with the other gone it takes the errand up again.
static func _breaks_on_the_way(t) -> void:
	var s := BL._empty()
	var d: CrusadeDirector = s.d
	var c := BL._judged(d, "left")
	_fall(d, "left")
	Dir._run(s, 3.0)
	var sq := _half(d, 0)
	var other := _half(d, 1)
	sq.wake_all_rest()
	for i in sq.ranks.size() if sq.ranks != null else 0:
		d.wake_rank(sq, i, WarSquad.Wake.WORK)
	for p in sq.members():
		p.panic(p.ground_pos + F, 6.0, &"test")
	Dir._run(s, 1.0)
	t.check(sq.broken() and String(d._reserve[0].busy) == "" and String(d._reserve[1].busy) == "broke:left", "it breaks on the way and the other half goes (%s, %s)" % [d._reserve[0].busy, d._reserve[1].busy])
	for i in 60:
		if not sq.broken():
			break
		Dir._run(s, 1.0)
	t.check(not sq.broken(), "(it has rallied)")
	Dir._run(s, 40.0)
	t.check(_at_post(d, 0) and other.lead().distance_to(c.home) < 0.06, "rallied it goes to its post, the other holds the place (%.2f, %.2f off)" % [sq.lead().distance_to(_post(d, 0)), other.lead().distance_to(c.home)])
	_kill(d, other)
	Dir._run(s, 15.0)
	t.check(String(d._reserve[0].busy) == "broke:left" and sq.lead().distance_to(c.home) < 0.06, "the other gone it takes the errand up again (%.2f off)" % sq.lead().distance_to(c.home))
	Dir._done(s)


## A half that falls on its errand is mourned by nobody: the other takes the errand over, and with both gone the battle runs on.
static func _half_falls(t) -> void:
	var s := BL._empty()
	var d: CrusadeDirector = s.d
	_fall(d, "left")
	Dir._run(s, 3.0)
	t.check(String(d._reserve[0].busy) == "broke:left", "(the left half is on its way)")
	for i in 2:
		_kill(d, _half(d, i))
		Dir._run(s, 1.0)
		if i == 0:
			t.check(String(d._reserve[0].busy) == "" and String(d._reserve[1].busy) == "broke:left", "the other half takes it over (%s, %s)" % [d._reserve[0].busy, d._reserve[1].busy])
	BL._put(d, BL._blocks(d)[0], 9.0)
	Dir._run(s, 15.0)
	t.check(d.elapsed > 20.0 and d._reserve.all(func(h: Dictionary) -> bool: return h.busy == ""), "with both gone nobody is sent and the battle runs on (%.0f s)" % d.elapsed)
	Dir._done(s)
