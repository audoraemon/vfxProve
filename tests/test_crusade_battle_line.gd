extends RefCounted
## Our line on the field (Crusade War 4, the Battle Line, Task 6): it steps out to meet Halcyon's bodies, an outer company turns in on the side of a body the centre holds, everybody walks home again, and what
## stands in its way (a company killed whole or broken, a pit) does not undo it. Headless, on the director test's real War Field.

const Dir := preload("res://tests/test_crusade_director.gd")
const Co := preload("res://tests/test_crusade_companies.gd")
const HM := preload("res://tests/test_war_hazard_march.gd")
const FxStage := preload("res://tests/fx_stage.gd")
const F := Vector2(-1.0, 0.0)
const S := WarBattleLine.State


static func run(t) -> void:
	await t.process_frame  # (the hazards' registry reads the tree's group)
	_at_home(t)
	_battle(t)
	_goes_home(t)
	_follows_front(t)
	_company_lost(t)
	_pit_before_line(t)
	_pit_on_turn(t)
	for kind in ["pit", "crack", "fire"]:
		_opens_behind(t, kind, false)
		_opens_behind(t, kind, true)
	_lifted_and_set_down(t)
	_rank_woken_mid_step(t)
	_prophet_and_box(t)
	_bodies(t)
	_rear_rank(t)


## The Capital's battle at level 7 with nobody of Halcyon's on the road (no route is walked, no horn sounds): what stands on the field is what the case puts there.
static func _empty(muster: CrusadeMuster = null) -> Dictionary:
	var s := Dir._world(1, [], muster if muster != null else Co.capital())
	var d: CrusadeDirector = s.d
	d._routes.clear()
	d._go_at.clear()
	Dir._run(s, 1.0)
	return s


## Halcyon's line blocks, the first of them first.
static func _blocks(d: CrusadeDirector) -> Array[WarBattalion]:
	var out: Array[WarBattalion] = []
	for b in d.battalions:
		if not b.solo and b.alive_count() > 0 and not d._offstage.has(b) and String(d._role.get(b.members()[0], "")) == "line":
			out.append(b)
	return out


## Sets block `b` down `v` before our line's home and `u` to its left, and lets it press there as a block that has come up the road does. Its men outlast the case: a body that thins out is another matter.
static func _put(d: CrusadeDirector, b: WarBattalion, v: float, u := 0.0) -> void:
	var at: Vector2 = d._anchors.line + F * v + Vector2(0.0, u)
	for sq in b.members():
		for p in sq.members():
			p.health = 1.0e6
		for i in sq.ranks.size() if sq.ranks != null else 0:
			sq.ranks.hp[i] = 1.0e6
	b.place_at(at, -F)
	b.order(WarSquad.Order.CHARGE, d._front_point(CrusadeDirector.CONTACT_GAP, at))
	d._press_after(b, "line", d._front_point(CrusadeDirector.CONTACT_GAP, at))


## Takes `b` off the field again: far up the road, where it holds.
static func _away(d: CrusadeDirector, b: WarBattalion) -> void:
	d._press_to.erase(b)
	d._pressing.erase(b)
	b.place_at(Vector2(-20.0, 0.0), -F)
	b.order(WarSquad.Order.HOLD, Vector2(-20.0, 0.0))


static func _judged(d: CrusadeDirector, name: String) -> WarBattleLine.Company:
	for c in d._battle_companies:
		if c.name == name:
			return c
	return null


## How far the farthest of our companies' men stands from his place (whoever flees, is held or fights a foe left out).
static func _off_place(d: CrusadeDirector) -> float:
	var most := 0.0
	for c: Dictionary in d._companies:
		for sq: WarSquad in c.squads:
			for p in sq.members():
				if p.is_alive() and not sq.resting(p) and not WarSquad.flees(p) and not WarSquad.held(p) and p.mind != Person.Mind.FIGHT:
					most = maxf(most, p.ground_pos.distance_to(sq.slot_of(p)))
			for i in sq.ranks.size() if sq.ranks != null else 0:
				if sq.ranks.is_living(i):
					var l: Vector2 = sq.ranks.local[i]
					most = maxf(most, sq.rank_world(i).distance_to(sq.lead() + Vector2(-sq.facing.y, sq.facing.x) * l.x - sq.facing * l.y))
	return most


## With nobody near, the line stands at home, holds, faces west and says nothing.
static func _at_home(t) -> void:
	var s := _empty()
	var d: CrusadeDirector = s.d
	Dir._run(s, 5.0)
	var ok: bool = d.battle_line() != null and d.line_front() == d._anchors.line and d.line_at() == d._anchors.line
	for c: Dictionary in d._companies:
		for sq: WarSquad in c.squads:
			ok = ok and sq.current_order == WarSquad.Order.HOLD and sq.lead().distance_to(c.home) < 0.001 and sq.facing.distance_to(F) < 0.001
	t.check(ok, "nobody near: the companies hold at home and line_front() is the line's home (%s)" % str(d.line_front()))
	var said := 0
	for b: String in s.banners:
		said += 1 if b.contains("THE LINE") or b.contains("COMPANY TURNS IN") else 0
	t.check(said == 0 and d._bodies_near().is_empty(), "and nothing is told (%d)" % said)
	# sent on another errand a company's squad has nothing left of the line's rules; back at its place it has them again
	var sent: WarSquad = Co.company(d, "left").squads[0]
	t.check(sent.face_to == F, "(it is told which way to face)")
	sent.order(WarSquad.Order.MARCH, d._anchors.line + F * 4.0)
	Dir._run(s, 1.0)
	t.check(sent.current_order == WarSquad.Order.MARCH and sent.face_to == Vector2.ZERO, "sent on a march it goes as any other squad (%s)" % str(sent.face_to))
	sent.order(WarSquad.Order.HOLD, _judged(d, "left").home)
	Dir._run(s, 0.6)
	t.check(sent.face_to == F, "holding its place again it is told where to face")
	Dir._done(s)


## The Capital's night at level 7 with no god, 200 s, twice: the line is out within 10 s of the first body's coming within 7, the companies in MEET stand level, nobody is led past 7.0 from home,
## an outer company turns in on a body that presses our centre, each banner is had once at the most, and the second run is the first.
static func _battle(t) -> void:
	var lines: Array[String] = []
	for go in 2:
		var s := Dir._world(1, [], Co.capital())
		var d: CrusadeDirector = s.d
		var census := CrusadeCensus.new()
		var lg := {"near": -1.0, "out": -1.0, "uneven": 0.0, "home_max": 0.0, "next": 0.0, "turned": 0}
		Dir._run(s, 200.0, func() -> void:
			if d.phase != CrusadeDirector.Phase.BATTLE:
				return
			if d.elapsed >= float(lg.next):
				lg.next = float(lg.next) + 1.0
				census.note(CrusadeCensus.read(d))
				lg.turned = int(lg.turned) + (1 if d._battle_companies.any(func(c: WarBattleLine.Company) -> bool: return c.state == S.TURN_IN) else 0)
				if float(lg.near) < 0.0:
					for b in d._bodies_near():
						for p: Vector2 in b.pts:
							var off: Vector2 = p - d.line_front()
							if off.dot(F) <= WarBattleLine.MEET_AT and off.dot(F) > 0.0 and absf(off.y) <= float(d._anchors.line_span) and float(lg.near) < 0.0:
								lg.near = d.elapsed
			if d.battle_line().out() > 0.0 and float(lg.out) < 0.0:
				lg.out = d.elapsed
			var lo := INF
			var hi := -INF
			for i in d._companies.size():
				var c := d._battle_companies[i]
				for sq: WarSquad in d._companies[i].squads:
					if sq.alive_count() == 0 or sq.broken():
						continue
					lg.home_max = maxf(float(lg.home_max), sq.lead().distance_to(c.home))
					if c.state == S.MEET and d.battle_line().in_line(i) and not d._line_broken.has(sq):
						var v := (sq.lead() - c.home).dot(F)
						lo = minf(lo, v)
						hi = maxf(hi, v)
			if hi > lo:
				lg.uneven = maxf(float(lg.uneven), hi - lo))
		var sum := census.summary()
		lines.append("%.4f %.2f %.3f %d %d %.2f" % [sum.share, sum.idle_max, sum.home_max, sum.through, sum.rows, d.elapsed])
		if go == 0:
			t.check(float(lg.near) > 0.0 and float(lg.out) > 0.0 and float(lg.out) - float(lg.near) <= 10.0, "the line is out within 10 s of the first body within 7 (%.1f, %.1f s)" % [lg.near, lg.out])
			t.check(float(lg.uneven) <= 0.3, "the companies step out together (%.2f between them at the most)" % lg.uneven)
			t.check(float(lg.home_max) <= WarBattleLine.TURN_MAX + 0.001 and float(lg.home_max) > 1.0, "no company is led past 7.0 from home (%.2f)" % lg.home_max)
			t.near(float(sum.home_max), float(lg.home_max), 0.7, "the census reads as much (home_max)")
			var banners: Array[String] = s.banners
			t.check(banners.count(CrusadeDirector.BANNER_LINE_OUT) == 1, "THE LINE STEPS OUT is told once (%d)" % banners.count(CrusadeDirector.BANNER_LINE_OUT))
			for name in ["LEFT", "RIGHT"]:
				t.check(banners.count(CrusadeDirector.BANNER_TURNS_IN % name) <= 1, "THE %s COMPANY TURNS IN is told once at the most" % name)
			t.check(int(lg.turned) >= 10, "an outer company turns in (%d s of the 200)" % lg.turned)
		Dir._done(s)
	t.check(lines[0] == lines[1], "two runs give the same census (%s | %s)" % [lines[0], lines[1]])


## A block before the centre: the line meets it, the two outer companies turn in on its sides, and once it is gone everybody is back on his own place at home within 20 s, holding.
static func _goes_home(t) -> void:
	var s := _empty()
	var d: CrusadeDirector = s.d
	var b := _blocks(d)[0]
	_put(d, b, 9.0)
	var seen := {}
	Dir._run(s, 30.0, func() -> void:
		for c in d._battle_companies:
			if c.state == S.TURN_IN:
				seen[c.name] = true)
	t.check(d.battle_line().out() > 1.0, "a block before the centre brings the line out (%.2f)" % d.battle_line().out())
	t.check(seen.has("left") and seen.has("right") and not seen.has("centre"), "both outer companies turn in on it (%s)" % str(seen.keys()))
	for name in ["LEFT", "RIGHT"]:
		t.check((s.banners as Array[String]).count(CrusadeDirector.BANNER_TURNS_IN % name) == 1, "THE %s COMPANY TURNS IN is told once" % name)
	var left: WarSquad = Co.company(d, "left").squads[0]
	t.check(left.facing.distance_to(_judged(d, "left").face) < 0.1, "the left company's men face its side (%s)" % str(left.facing))
	t.check(left.lead().distance_to(_judged(d, "left").at) < 0.3, "and stand where the line wants them (%.2f off)" % left.lead().distance_to(_judged(d, "left").at))
	var fighting := 0
	for c: Dictionary in d._companies:
		for sq: WarSquad in c.squads:
			fighting += sq.fighting()
	t.check(fighting > 0, "our men fight there (%d)" % fighting)
	_away(d, b)
	Dir._run(s, 20.0)
	var ok: bool = d.battle_line().out() == 0.0 and d.line_front() == d._anchors.line
	for c: Dictionary in d._companies:
		for sq: WarSquad in c.squads:
			ok = ok and sq.current_order == WarSquad.Order.HOLD and sq.lead().distance_to(c.home) < 0.06 and sq.facing.distance_to(F) < 0.05
	t.check(ok, "the block gone, the companies hold at home again after 20 s (out %.2f)" % d.battle_line().out())
	t.check(_off_place(d) <= 0.6, "every man within 0.6 of his place (%.2f)" % _off_place(d))
	t.check((s.banners as Array[String]).count(CrusadeDirector.BANNER_LINE_HOME) == 1, "THE LINE COMES HOME is told")
	_put(d, b, 9.0)
	Dir._run(s, 12.0)
	t.check(d.battle_line().out() > 0.5 and (s.banners as Array[String]).count(CrusadeDirector.BANNER_LINE_OUT) == 1, "it steps out again, and the banner is had once a battle")
	Dir._done(s)


## Halcyon's foot follows our front: a block that presses at our home front, one on its way there and one still on the road are led to where our line stands once it has stepped out; the Siege-master's halt and
## the shooters' stands are measured from home.
static func _follows_front(t) -> void:
	var s := _empty()
	var d: CrusadeDirector = s.d
	var b := _blocks(d)[0]
	_put(d, b, 9.0)
	Dir._run(s, 15.0)
	var out := d.battle_line().out()
	t.check(out > 1.0 and b.current_order() == WarSquad.Order.PRESS, "the line is out %.2f and the block presses it" % out)
	for k in 40:  # (our line may have stepped out a moment ago: it follows)
		if absf((b.lead() - d.line_front()).dot(F) - CrusadeDirector.CONTACT_GAP) < 0.12:
			break
		Dir._run(s, Dir.DT)
	out = d.battle_line().out()
	var gap := (b.lead() - d.line_front()).dot(F)
	t.near(gap, CrusadeDirector.CONTACT_GAP, 0.12, "a reach before our front as it stands now")
	var far := d._route_to({"ts": [0.5], "hold": false})
	t.near((far - d._anchors.line).dot(F), out + CrusadeDirector.CONTACT_GAP, 0.01, "a road ends at our front as it stands")
	d._plan["halt_short"] = 5.0
	d._siege_done = false
	t.near((d._route_to({"ts": [0.5], "hold": true}) - d._anchors.line).dot(F), 5.0, 0.01, "the Siege-master's halt is measured from home")
	t.near((d._route_to({"shoot_i": 2}) - d._anchors.line).dot(F), 7.0, 0.01, "and so are the shooters' stands")
	var road := _blocks(d)[1]
	var was: Vector2 = d._anchors.line + F * CrusadeDirector.CONTACT_GAP + Vector2(0.0, 3.0)
	d._routes[road] = {"pts": [Vector2(10.0, 0.0), was], "i": 0, "then": WarSquad.Order.MARCH, "to": was, "live": false, "press": true}
	d._follow_front()
	var r: Dictionary = d._routes[road]
	t.check((r.to as Vector2).distance_to(d.line_front() + F * CrusadeDirector.CONTACT_GAP + Vector2(0.0, 3.0)) < 0.31 and (r.pts as Array)[1] == r.to, "a road still ahead ends at the front too (%s)" % str(r.to))
	# the Siege-master's road follows it once the siege is over, not before
	var halt: Vector2 = d._anchors.line + F * 5.0
	d._routes[road] = {"pts": [Vector2(10.0, 0.0), halt], "i": 0, "then": WarSquad.Order.MARCH, "to": halt, "live": false, "press": false, "hold": true}
	d._follow_front()
	t.check(d._routes[road].to == halt, "a road that halts short stays while the siege lasts")
	d._siege_done = true
	d._follow_front()
	t.near(((d._routes[road].to as Vector2) - d.line_front()).dot(F), CrusadeDirector.CONTACT_GAP, 0.01, "the siege over, it ends at our front as it stands")
	d._routes.erase(road)
	# a body that presses our front follows it, one that goes round an end does not
	for round_it: bool in [false, true]:
		var to: Vector2 = d.line_front() + F * (CrusadeDirector.CONTACT_GAP + 1.0)
		d._press_to.erase(b)
		b.order(WarSquad.Order.PRESS, to)
		d._pressing[b] = to
		if round_it:
			d._wraps[b] = {"s": 1}
		d._follow_front()
		t.check(d._pressing.has(b) != round_it, "a body %s" % ("on its way round an end does not follow it" if round_it else "that presses our front follows it"))
		d._wraps.erase(b)
	Dir._done(s)


## Review focus 2: the left company is killed whole while it turns in, then the right one breaks: the battle runs on for 60 s and the centre fights.
static func _company_lost(t) -> void:
	var s := _empty()
	var d: CrusadeDirector = s.d
	var b := _blocks(d)[0]
	_put(d, b, 9.0, 1.7)  # (before the centre and a little to the left: its far side is at the edge of what the right company can reach, which goes back into line)
	d._places[b] = 1.7  # (its place on our front, not the middle of it)
	var c := _judged(d, "left")
	var right := _judged(d, "right")
	var in_line := func() -> bool: return right.state == S.MEET and d.battle_line().in_line(d._battle_companies.find(right))
	for i in roundi(40.0 / Dir.DT):
		Dir._run(s, Dir.DT)
		if c.state == S.TURN_IN and not c.touching and c.at.distance_to(c.home) > 1.5 and in_line.call():
			break
	t.check(c.state == S.TURN_IN and not c.touching and in_line.call(), "(the left company is on its way round, the right one stands in line)")
	_dbg(d, b, right, "lost A")
	for sq: WarSquad in Co.company(d, "left").squads:
		for i in sq.ranks.size() if sq.ranks != null else 0:
			d.hurt_rank(sq, i, 999.0, &"frenzy")
		sq.wake_all_rest()
		for p in sq.members():
			Co.fell(d, sq, p)
	Dir._run(s, 0.5)
	t.check(c.alive == 0 and c.state == S.STAND, "it is killed whole (%d left)" % c.alive)
	_dbg(d, b, right, "lost B")
	t.check(in_line.call(), "(the right one stands in line, waiting: %s)" % S.keys()[right.state])
	for sq: WarSquad in Co.company(d, "right").squads:
		sq.wake_all_rest()
		for i in sq.ranks.size() if sq.ranks != null else 0:
			d.wake_rank(sq, i, WarSquad.Wake.WORK)
		for p in sq.members():
			p.panic(p.ground_pos + F, 20.0, &"test")
	Dir._run(s, 2.0)
	t.check(right.broken, "the right one is broken")
	var lg := {"fights": 0, "frames": 0}
	Dir._run(s, 58.0, func() -> void:
		lg.frames = int(lg.frames) + 1
		for sq: WarSquad in Co.company(d, "centre").squads:
			if sq.fighting() > 0:
				lg.fights = int(lg.fights) + 1)
	t.check(int(lg.frames) > roundi(50.0 / Dir.DT) and int(lg.fights) * 2 > int(lg.frames), "60 s on the centre still fights (%d of %d frames)" % [lg.fights, lg.frames])
	Dir._done(s)


static func _dbg(d: CrusadeDirector, b: WarBattalion, c: WarBattleLine.Company, what: String) -> void:
	var o := d.battle_line()._origin
	for body: Dictionary in d._bodies_near():
		var m := WarBattleLine._measure(body, o, F)
		if m.is_empty():
			continue
		var pose := WarBattleLine.side_pose(c, body, F)
		print("DBG %s t%.2f body %d lo %.3f hi %.3f near %.3f lead %.3f face %s pose %s c.at %s" % [what, d.elapsed, body.id, m.lo, m.hi, m.near, m.lead, str(body.face), str(pose), str(c.at)])
	for sq in b.members():
		var off := 0.0
		for i in sq.ranks.size() if sq.ranks != null else 0:
			if sq.ranks.is_living(i):
				var l: Vector2 = sq.ranks.local[i]
				off = maxf(off, sq.rank_world(i).distance_to(sq.lead() + Vector2(-sq.facing.y, sq.facing.x) * l.x - sq.facing * l.y))
		print("DBG   sq shape %d face %s lead %s fights %d of %d alive %d step %d off %.2f front_to %s turning %s" % [sq.shape(), str(sq.facing), str(sq.lead()), sq.fighting(), sq.living(), sq.alive_count(), sq.ranks.stepping() if sq.ranks != null and sq.ranks.has_method("stepping") else -1, off, str(sq.front_to), str(sq.turning())])


static func _with_pits(s: Dictionary) -> void:
	var bf := FxStage.make(41)
	bf.ctx.field = s.field
	s["bf"] = bf


static func _drop(s: Dictionary, pits: Array) -> void:
	for n: Node in pits:
		if is_instance_valid(n):
			n.free()
	FxStage.drop(s.bf)
	Dir._done(s)


## How many of ours stand in the drawn pit at `at` of radius `r`.
static func _ours_in(d: CrusadeDirector, at: Vector2, r: float) -> int:
	var n := 0
	for sq in d.ours:
		for p in sq.members():
			n += 1 if p.is_alive() and not sq.resting(p) and p.ground_pos.distance_to(at) < r else 0
		for i in sq.ranks.size() if sq.ranks != null else 0:
			n += 1 if sq.ranks.is_living(i) and sq.rank_world(i).distance_to(at) < r else 0
	return n


## Review focus 3: a pit whose lip is 2 before the line's home: the line stops at the lip and nobody of ours is ever in it.
static func _pit_before_line(t) -> void:
	var s := _empty()
	var d: CrusadeDirector = s.d
	_with_pits(s)
	var at: Vector2 = d._anchors.line + F * 3.0
	var pit := HM._pit(s, at, 1.0)
	_put(d, _blocks(d)[0], 9.0)
	var lg := {"most": 0.0, "in": 0}
	Dir._run(s, 25.0, func() -> void:
		lg.most = maxf(float(lg.most), d.battle_line().out())
		lg["in"] = maxi(int(lg["in"]), _ours_in(d, at, 1.0)))
	t.check(float(lg.most) > 0.5 and float(lg.most) <= 2.0 - WarHazards.HAZARD_MARGIN + 0.1, "a pit 2 before the line keeps it at the lip (%.2f out)" % lg.most)
	t.check(int(lg["in"]) == 0, "nobody of ours is in it (%d)" % lg["in"])
	_drop(s, [pit])


## A pit under the turning company's way stops the turn; the pit closed and the block gone, everybody is home within 25 s.
static func _pit_on_turn(t) -> void:
	var s := _empty()
	var d: CrusadeDirector = s.d
	_with_pits(s)
	var b := _blocks(d)[0]
	_put(d, b, 9.0)
	var c := _judged(d, "left")
	for i in roundi(40.0 / Dir.DT):
		Dir._run(s, Dir.DT)
		if c.state == S.TURN_IN:
			break
	t.check(c.state == S.TURN_IN, "(the left company turns in)")
	if c.state != S.TURN_IN:
		_drop(s, [])
		return
	var from := c.at
	var pose := WarBattleLine.side_pose(c, d._bodies_near()[0], F)
	var at := from.lerp(pose.at, 0.5) + F * (c.half * 0.5) if not pose.is_empty() else from + F * 3.0
	var pit := HM._pit(s, at, 0.8)
	var lg := {"in": 0}
	Dir._run(s, 15.0, func() -> void: lg["in"] = maxi(int(lg["in"]), _ours_in(d, at, 0.8)))
	t.check(not c.touching and (pose.is_empty() or c.at.distance_to(pose.at) > 1.0), "the pit stops the turn (%.2f short)" % (c.at.distance_to(pose.at) if not pose.is_empty() else -1.0))
	t.check(int(lg["in"]) == 0, "nobody of ours is in it (%d)" % lg["in"])
	_away(d, b)
	pit.free()
	Dir._run(s, 25.0)
	t.check(d.battle_line().out() == 0.0 and c.at.distance_to(c.home) < 0.01 and _off_place(d) <= 0.6, "the pit closed, the line is home within 25 s (%.2f out, %.2f off)" % [c.at.distance_to(c.home), _off_place(d)])
	_drop(s, [])


static func c_state(d: CrusadeDirector, sq: WarSquad) -> String:
	for i in d._companies.size():
		if (d._companies[i].squads as Array).has(sq):
			return "%s %s" % [d._battle_companies[i].name, S.keys()[d._battle_companies[i].state]]
	return "?"


## Every living man of ours by a name of his own ("squad:p:id" a fighter, "squad:r:row" a rank): where he stands, and how far off his place.
static func _where(d: CrusadeDirector) -> Dictionary:
	var out := {}
	for c: Dictionary in d._companies:
		for sq: WarSquad in c.squads:
			for p in sq.members():
				if p.is_alive() and not sq.resting(p) and not WarSquad.flees(p) and not WarSquad.held(p):
					out["%d:p:%d" % [d.ours.find(sq), p.get_instance_id()]] = [p.ground_pos, sq.slot_of(p), p.mind == Person.Mind.FIGHT]
			for i in sq.ranks.size() if sq.ranks != null else 0:
				if sq.ranks.is_living(i):
					var l: Vector2 = sq.ranks.local[i]
					out["%d:r:%d" % [d.ours.find(sq), i]] = [sq.rank_world(i), sq.lead() + Vector2(-sq.facing.y, sq.facing.x) * l.x - sq.facing * l.y, false]
	return out


## Review focus 3, behind the line: a pit, a crack or a fire opens between the line's rear row and its home, while it stands out in contact with a block, or right on its way while it walks home (`back`).
## Nobody walks into it in 25 s, nobody whose place is clear of it is left standing off that place, a line in contact stays where it is, and once the hazard is gone it comes home by itself.
static func _opens_behind(t, kind: String, back: bool) -> void:
	var s := _empty()
	var d: CrusadeDirector = s.d
	_with_pits(s)
	var what := "a %s behind the line %s" % [kind, "on its way home" if back else "in contact"]
	var b := _blocks(d)[0]
	_put(d, b, 9.0)
	var centre := _judged(d, "centre")
	for i in roundi(40.0 / Dir.DT):
		Dir._run(s, Dir.DT)
		if d.battle_line().out() >= WarBattleLine.STEP_MAX - 0.01 and centre.touching:
			break
	t.check(d.battle_line().out() >= WarBattleLine.STEP_MAX - 0.01 and centre.touching, "(%s: the line is out and in contact)" % what)
	if back:
		_away(d, b)
		for i in roundi(20.0 / Dir.DT):
			Dir._run(s, Dir.DT)
			if d.battle_line().out() < WarBattleLine.STEP_MAX - 0.6:
				break
		t.check(d.battle_line().out() < WarBattleLine.STEP_MAX - 0.6 and centre.state == S.BACK, "(%s: it walks home)" % what)
	var stood := d.battle_line().out()
	# the rear row stands 1.2 behind the front one; the hole's near edge lies just behind it
	var at: Vector2 = d.line_front() - F * (WarFormation.BLOCK_GAP_Y * float(WarBattleLine.ROWS - 1) + 1.0) + Vector2(0.0, 1.6)
	var hazard: Node = null
	match kind:
		"pit":
			hazard = HM._pit(s, at, 0.6)
		"crack":
			hazard = HM._crack(s, at + Vector2(0.0, -4.5), at + Vector2(0.0, 1.5), 0.5)
		"fire":
			hazard = HM._fire(s, at, 0.6)
	Dir._run(s, 0.2)
	t.check(d.hazards.count() > 0, "(%s: it is known)" % what)
	var was_in := {}
	var first := _where(d)
	for k: String in first:
		was_in[k] = not d.hazards.blocks(first[k][0], first[k][0], -0.05, true).is_empty()
	var lg := {"in": 0, "least": INF, "next": 0.0, "still": 0}
	var last := {}
	var stood_for := {}  # (a man's name -> seconds on end he has stood off his place without a foe, a place in the hazard left out)
	Dir._run(s, 25.0, func() -> void:
		lg.least = minf(float(lg.least), d.battle_line().out())
		var now := _where(d)
		var inside := 0
		for k: String in now:
			if not bool(was_in.get(k, false)) and not d.hazards.blocks(now[k][0], now[k][0], -0.05, true).is_empty():
				inside += 1
		lg["in"] = maxi(int(lg["in"]), inside)
		if d.elapsed < float(lg.next):
			return
		lg.next = d.elapsed + 1.0
		for k: String in now:
			var still: bool = last.has(k) and (now[k][0] as Vector2).distance_to(last[k][0]) < 0.05 and not bool(now[k][2]) and (now[k][0] as Vector2).distance_to(now[k][1]) > 0.6
			still = still and d.hazards.blocks(now[k][1], now[k][1], WarHazards.HAZARD_MARGIN + 0.3, true).is_empty()
			stood_for[k] = int(stood_for.get(k, 0)) + 1 if still else 0
			if int(stood_for[k]) >= 3:
				var parts := k.split(":")
				var sq_: WarSquad = d.ours[int(parts[0])]
				var more := ""
				if parts[1] == "r":
					var i_ := int(parts[2])
					more = "loose %d turns %d way %d start %.2f now %.2f needs %.2f shut %.2f" % [sq_.ranks.loose[i_], sq_.ranks._turns[i_], sq_.ranks.on_way[i_], sq_.ranks._start[i_], sq_.ranks._now, sq_.ranks._needs[i_], sq_.ranks._shut[i_]]
				else:
					var p_ := instance_from_id(int(parts[2])) as Person
					more = "mind %d path %d anchor %s go %s cap %.2f" % [p_.mind, p_._path.size(), str(p_.anchor), str(sq_._turn_go.get(int(parts[2]), "-")), p_.speed_cap]
				print("DBG still %s t%.1f %s %d s at %s place %s | %s | sq fights %d turning %s face %s to %s c %s" % [what, d.elapsed, k, stood_for[k], str(now[k][0]), str(now[k][1]), more, sq_.fighting(), str(sq_.turning()), str(sq_.facing), str(sq_.face_to), str(c_state(d, sq_))])
			lg.still = maxi(int(lg.still), int(stood_for[k]))
		last.clear()
		last.merge(now))
	t.check(int(lg["in"]) == 0, "%s: nobody walks into it (%d at once)" % [what, lg["in"]])
	t.check(int(lg.still) < 5, "%s: nobody is left standing off his place (%d s at the most)" % [what, lg.still])
	if not back:
		t.check(float(lg.least) >= stood - 0.05, "%s: the line does not go back for it (%.2f of %.2f)" % [what, lg.least, stood])
		_away(d, b)
		Dir._run(s, 6.0)
	hazard.free()
	Dir._run(s, 25.0)
	t.check(d.battle_line().out() == 0.0 and _off_place(d) <= 0.6, "%s: gone, the line is home within 25 s (%.2f out, %.2f off)" % [what, d.battle_line().out(), _off_place(d)])
	_drop(s, [])


## A man lifted while the line stands at home and set down while it is out walks to his place in the line as it is then (there he fights, so he stands a lean off it).
static func _lifted_and_set_down(t) -> void:
	var s := _empty()
	var d: CrusadeDirector = s.d
	var sq: WarSquad = Co.company(d, "centre").squads[0]
	sq.wake_all_rest()
	var p := sq.members()[1]
	var from: Vector2 = d._anchors.line - F * 2.0
	_put(d, _blocks(d)[0], 9.0)
	Dir._run(s, 12.0, func() -> void:  # (in the air 2 behind the line, as a tornado or the Skylift holds him)
		p.state = DummyEnemy.State.PULLED
		p.ground_pos = from)
	t.check(d.battle_line().out() > 1.0, "(the line is out, %.2f)" % d.battle_line().out())
	p.release()
	var lg := {"last": from, "jump": 0.0, "best": INF}
	Dir._run(s, 14.0, func() -> void:
		lg.jump = maxf(float(lg.jump), p.ground_pos.distance_to(lg.last))
		lg.last = p.ground_pos
		var slot := sq.slot_of(p)
		if slot != Vector2.INF:
			lg.best = minf(float(lg.best), p.ground_pos.distance_to(slot)))
	t.check(p.is_alive() and float(lg.best) < 1.0, "set down behind the line he comes to his place in it (%.2f; he is at %s, his place %s, mind %d)" % [lg.best, str(p.ground_pos), str(sq.slot_of(p)), p.mind])
	t.check((p.ground_pos - from).dot(F) > 2.0 and float(lg.jump) < 0.3, "on his own feet (%.2f in one frame at the most)" % lg.jump)
	Dir._done(s)


## A rank woken while its company is in mid step stands exactly where he was drawn.
static func _rank_woken_mid_step(t) -> void:
	var s := _empty()
	var d: CrusadeDirector = s.d
	_put(d, _blocks(d)[0], 9.0)
	var sq: WarSquad = Co.company(d, "left").squads[0]
	for i in roundi(20.0 / Dir.DT):
		Dir._run(s, Dir.DT)
		if d.battle_line().out() > 0.8 and sq.lead_speed_now() > 0.1:
			break
	t.check(sq.lead_speed_now() > 0.1, "(the company is walking, %.2f)" % sq.lead_speed_now())
	var pick := -1
	for i in sq.ranks.size():
		if sq.ranks.is_living(i) and sq.ranks.state[i] == WarRanks.State.IN_RANK:
			pick = i
	t.check(pick >= 0, "(a rank to wake)")
	var was := sq.rank_world(pick)
	var p := d.wake_rank(sq, pick, WarSquad.Wake.WORK)
	t.check(p != null and p.ground_pos.distance_to(was) < 0.01, "a rank woken in mid step does not jump (%.3f)" % (p.ground_pos.distance_to(was) if p != null else -1.0))
	Dir._done(s)


## The Prophet goes out behind the centre and home with it; the line's box is that of the companies that stand in it, so a turned one is no part of it (P17).
static func _prophet_and_box(t) -> void:
	var s := _empty()
	var d: CrusadeDirector = s.d
	var whole := d._our_line_box()
	var b := _blocks(d)[0]
	_put(d, b, 9.0)
	Dir._run(s, 30.0)
	var out := d.battle_line().out()
	var behind := (d.prophet.ground_pos - d.line_front()).dot(-F)
	t.check(out > 1.0 and absf(behind - WarDeploy.PROPHET_BACK) < 0.7, "the Prophet walks %.2f behind the front, %.2f out" % [behind, out])
	t.check(not d.battle_line().in_line(0) and not d.battle_line().in_line(2), "(both outer companies are turned in)")
	var box := d._our_line_box()
	var half: float = Co.company(d, "centre").half
	t.check(float(whole.hi) > half + 2.0 and float(box.hi) <= half + 0.6 and float(box.lo) >= -half - 0.6, "the box is the centre's while they are away (%.2f to %.2f; at home %.2f to %.2f)" % [box.lo, box.hi, whole.lo, whole.hi])
	_away(d, b)
	Dir._run(s, 20.0)
	t.check(d.prophet.ground_pos.distance_to(d._anchors.prophet) < 1.0, "he is home again (%.2f off)" % d.prophet.ground_pos.distance_to(d._anchors.prophet))
	Dir._done(s)


## What is a body: a block is one, with its men at their places; one of its men far from the rest is no part of it; a broken squad, an engine's crew and whoever is far off are none.
static func _bodies(t) -> void:
	var s := _empty()
	var d: CrusadeDirector = s.d
	t.check(d._bodies_near().is_empty(), "nobody near is no body")
	var b := _blocks(d)[0]
	b.place_at(d._anchors.line + F * 8.0, -F)
	b.order(WarSquad.Order.HOLD, b.lead())
	Dir._run(s, 1.0)
	var bodies := d._bodies_near()
	t.check(bodies.size() == 1 and int(bodies[0].id) >= 0 and int(bodies[0].id) == int(d._body_ids[b.get_instance_id()]) and (bodies[0].lead as Vector2) == b.lead(), "a block is one body (%d)" % bodies.size())
	var men := b.alive_count()
	t.check(bodies.size() == 1 and (bodies[0].pts as PackedVector2Array).size() == men, "with all its %d men (%d)" % [men, (bodies[0].pts as PackedVector2Array).size() if bodies.size() == 1 else -1])
	var man: Person = null
	for q in b.members()[0].members():
		if not b.members()[0].resting(q):
			man = q
	b.members()[0].wake_all_rest()
	if man == null:
		man = b.members()[0].members()[0]
	man.ground_pos = d._anchors.line + F * 1.0
	var near := INF
	for g: Vector2 in d._bodies_near()[0].pts:
		near = minf(near, (g - d._anchors.line).dot(F))
	t.check(near > 6.0, "a man who has run 7 ahead of it is no part of its front (%.2f)" % near)
	for name in ["ram", "crew"]:
		for sq in d.halcyon:
			if String(d._role[sq]) == name:
				sq.snap(d._anchors.line + F * 6.0, -F)
	t.check(d._bodies_near().size() == 1, "an engine's crew is none")
	Dir._done(s)


## The riders' goal behind our line is a man of its rearmost row, and in a big host that row stands in the ranks (P17).
static func _rear_rank(t) -> void:
	var s := _empty()
	var d: CrusadeDirector = s.d
	var sq: WarSquad = Co.company(d, "left").squads[0]
	var rear := -INF
	for i in sq.ranks.size():
		if sq.ranks.is_living(i):
			rear = maxf(rear, sq.rank_world(i).x)
	d._rear_at = -1.0
	var goal := d._line_end_goal(Vector2(30.0, 20.0))
	t.check(rear > 28.5 and goal.x >= rear - 0.51 and goal.y > 4.0, "the end of the line's rear row, ranks and all (%s; the rear at %.2f)" % [str(goal), rear])
	Dir._done(s)
