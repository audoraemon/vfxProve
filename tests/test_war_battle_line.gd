extends RefCounted
## WarBattleLine (the Battle Line, Task 5): the companies' states and places from scripted bodies stepped at DT. No node, no director.

const DT := 0.25
const F := Vector2(-1.0, 0.0)  # the line faces Halcyon; side_of(F) is +y, our left
const HOME_X := 28.0


static func run(t) -> void:
	_numbers(t)
	_companies(t)
	_stand(t)
	_step_out(t)
	_turn_in(t)
	_second_body(t)
	_other_body_out_of_reach_of_the_front(t)
	_centre_never_turns(t)
	_home_again(t)
	_broken(t)
	_rallied(t)
	_small(t)
	_ground(t)
	_hole_behind(t)
	_side_pose(t)
	_walked_away(t)
	_vanished(t)
	_held_at_the_limit(t)
	_past_the_line(t)
	_side_kept(t)
	_touch_remembered(t)
	_narrow(t)
	_way_home_shut(t)
	_wavers(t)
	_swings(t)
	_same_twice(t)


static func _numbers(t) -> void:
	t.near(WarBattleLine.WALK, DummyEnemy.WALK_SPEED, 0.0001, "the line reckons with the walk's pace")
	t.near(WarBattleLine.STEP_MAX, 2.6, 0.0001, "STEP_MAX (P2)")


static func _shape(list: Array[Dictionary]) -> String:
	var out := PackedStringArray()
	for c in list:
		out.append("%s %d files %d+%d at %.3f" % [c.name, int(c.files), int(c.spears), int(c.vets), float(c.y)])
	return ", ".join(out)


## The three companies of our foot: their files, who stands in each, and where their middles are along the line.
static func _companies(t) -> void:
	var a := WarBattleLine.companies(115, 0)
	t.check(a.size() == 3 and a[0].name == "left" and a[1].name == "centre" and a[2].name == "right" and int(a[0].files) == 13 and int(a[1].files) == 13 and int(a[2].files) == 13, "115 spears stand in 39 files, 13 to a company (%s)" % _shape(a))
	t.check(a.size() == 3 and is_equal_approx(a[0].y, 5.85) and float(a[1].y) == 0.0 and is_equal_approx(a[2].y, -5.85), "the left company's middle is 5.85 to our left, the right's as far the other way")
	var b := WarBattleLine.companies(39, 76)
	t.check(b.size() == 3 and int(b[1].files) == 26 and int(b[1].vets) == 76 and int(b[0].vets) == 0 and int(b[2].vets) == 0 and int(b[0].files) == 7 and int(b[2].files) == 6, "76 veterans fill a centre of 26 files, the spears are the two ends (%s)" % _shape(b))
	var c := WarBattleLine.companies(4, 0)
	t.check(c.size() == 1 and c[0].name == "centre" and int(c[0].files) == 2 and int(c[0].spears) == 4, "four men are one company of two files (%s)" % _shape(c))
	t.check(WarBattleLine.companies(0, 0).is_empty(), "nobody is no company")
	var bad_sum := ""
	var bad_gap := ""
	var bad_empty := ""
	var bad_small := ""
	var bad_deep := ""
	for spears in 151:
		for vets in 81:
			var list := WarBattleLine.companies(spears, vets)
			var n := 0
			var v := 0
			for i in list.size():
				var men := int(list[i].spears) + int(list[i].vets)
				n += men
				v += int(list[i].vets)
				if men <= 0 or int(list[i].files) <= 0:
					bad_empty = "%d+%d: %s" % [spears, vets, _shape(list)]
				if list.size() > 1 and list[i].name != "centre" and men < WarBattleLine.COMPANY_MIN:
					bad_small = "%d+%d: %s" % [spears, vets, _shape(list)]
				if men > int(list[i].files) * WarBattleLine.ROWS or men <= int(list[i].files) * (WarBattleLine.ROWS - 1) and int(list[i].files) > 2:
					bad_deep = "%d+%d: %s" % [spears, vets, _shape(list)]
				if int(list[i].vets) > 0 and list[i].name != "centre":
					bad_sum = "%d+%d: %s" % [spears, vets, _shape(list)]
				if i > 0:
					var halves := (float(int(list[i - 1].files) - 1) + float(int(list[i].files) - 1)) * 0.5 * WarFormation.BLOCK_GAP_X
					var gap := float(list[i - 1].y) - float(list[i].y) - halves
					if gap > WarFormation.BLOCK_GAP_X + 0.001 or gap < WarFormation.BLOCK_GAP_X - 0.001:
						bad_gap = "%d+%d: %s" % [spears, vets, _shape(list)]
			if n != spears + vets or v != vets:
				bad_sum = "%d+%d: %s" % [spears, vets, _shape(list)]
	t.check(bad_sum == "", "for 0-150 spears and 0-80 veterans the men add up and every veteran is in the centre (%s)" % bad_sum)
	t.check(bad_gap == "", "neighbours touch: one file's gap between them (%s)" % bad_gap)
	t.check(bad_empty == "", "no company is empty (%s)" % bad_empty)
	t.check(bad_small == "", "neither outer company is under COMPANY_MIN men (%s)" % bad_small)
	t.check(bad_deep == "", "every company stands ROWS deep (%s)" % bad_deep)


static func _company(name: String, y: float, half := 2.7) -> WarBattleLine.Company:
	var c := WarBattleLine.Company.new()
	c.name = name
	c.home = Vector2(HOME_X, y)
	c.half = half
	c.alive = 40
	return c


static func _three() -> Array[WarBattleLine.Company]:
	var out: Array[WarBattleLine.Company] = [_company("left", 5.85), _company("centre", 0.0), _company("right", -5.85)]
	return out


static func _line(companies: Array[WarBattleLine.Company]) -> WarBattleLine:
	return WarBattleLine.new().setup(F, companies)


## A body whose front stands `v` before the line's home, its middle `u` to the left, `hw` to each side and `deep` behind the front.
static func _body(id: int, v: float, u: float, hw: float, deep := 3.0) -> Dictionary:
	var side := WarDeploy.side_of(F)
	var o := Vector2(HOME_X, 0.0)
	var pts := PackedVector2Array()
	for du in [-hw, 0.0, hw]:
		for dv in [0.0, deep]:
			pts.append(o + side * (u + du) + F * (v + dv))
	return {"id": id, "pts": pts, "lead": o + side * u + F * v, "face": -F, "hw": hw, "deep": deep}


## Steps `line` for `seconds` with the same bodies; returns the events.
static func _step(line: WarBattleLine, bodies: Array, seconds: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var list: Array[Dictionary] = []
	list.assign(bodies)
	for i in int(round(seconds / DT)):
		out.append_array(line.look(DT, list))
	return out


static func _kinds(events: Array[Dictionary], kind: String) -> Array:
	var out := []
	for e in events:
		if String(e.kind) == kind:
			out.append(String(e.company))
	return out


static func _all_home(t, c: Array[WarBattleLine.Company], what: String) -> void:
	for x in c:
		t.check(x.state == WarBattleLine.State.STAND, "%s: %s stands (state %d)" % [what, x.name, x.state])
		t.check(x.at.distance_to(x.home) < 0.01, "%s: %s is home (%s)" % [what, x.name, x.at])
		t.check(x.face.distance_to(F) < 0.01, "%s: %s faces the foe (%s)" % [what, x.name, x.face])


static func _stand(t) -> void:
	var c := _three()
	var line := _line(c)
	_all_home(t, c, "at setup")
	var ev := _step(line, [], 5.0)
	_all_home(t, c, "nobody there")
	ev.append_array(_step(line, [_body(1, 7.5, 0.0, 8.0)], 5.0))
	_all_home(t, c, "a body 7.5 off")
	t.check(ev.is_empty(), "a quiet line says nothing (%s)" % [ev])
	t.near(line.out(), 0.0, 0.0001, "a quiet line is at home")


static func _step_out(t) -> void:
	var c := _three()
	var line := _line(c)
	var v := 12.0
	var same := true
	var most := 0.0
	var events: Array[Dictionary] = []
	var met := false
	for i in 160:
		v = maxf(v - 0.6 * DT, 3.5)
		var bodies: Array[Dictionary] = [_body(1, v, 0.0, 8.5)]
		events.append_array(line.look(DT, bodies))
		var d := (c[0].at - c[0].home).dot(F)
		for x in c:
			same = same and absf((x.at - x.home).dot(F) - d) < 0.001
			met = met or x.state == WarBattleLine.State.MEET
		most = maxf(most, d)
		if v > 7.01:
			t.near(d, 0.0, 0.0001, "no step before the body is within 7 (it is %f off)" % v)
	t.check(same, "the three step out together")
	t.check(met, "they are seen to MEET")
	t.check(most <= WarBattleLine.STEP_MAX + 0.0001, "never past STEP_MAX (%f)" % most)
	t.near(line.out(), most, 0.0001, "out() is the line's distance")
	t.near(v - line.out(), WarBattleLine.CONTACT_GAP, 0.1, "they stop a contact's gap short")
	for x in c:
		t.check(x.state == WarBattleLine.State.FIGHT and x.touching, "%s fights what it touches" % x.name)
	t.check(_kinds(events, "out") == [""], "one step out is told once (%s)" % [_kinds(events, "out")])
	# a body that comes on past the halt does not push the line home
	var before := line.out()
	_step(line, [_body(1, 2.6, 0.0, 8.5)], 6.0)
	t.check(line.out() >= before - 0.0001, "the line does not give ground while a body is near (%f)" % line.out())
	# a body that halts short: the line goes out only until it touches
	var c2 := _three()
	var line2 := _line(c2)
	_step(line2, [_body(1, 2.5, 0.0, 8.5)], 10.0)
	t.near(line2.out(), 1.6, 0.001, "no farther than touching")


static func _turn_in(t) -> void:
	var c := _three()
	var line := _line(c)
	var bodies: Array[Dictionary] = [_body(1, 3.5, 0.0, 2.25)]
	var touched := -1.0
	var turned := {}
	var events: Array[Dictionary] = []
	var corner := false
	for i in 80:
		var now := float(i + 1) * DT
		events.append_array(line.look(DT, bodies))
		if touched < 0.0 and c[1].touching:
			touched = now
		for x in [c[0], c[2]]:
			corner = corner or (x.state != WarBattleLine.State.TURN_IN and x.touching)
			if not turned.has(x.name) and x.state == WarBattleLine.State.TURN_IN:
				turned[x.name] = now
	t.check(touched > 0.0, "the centre touches the body before it")
	t.check(not corner, "a body before the centre alone touches no outer company before its turn (P1)")
	for name in ["left", "right"]:
		var after := float(turned.get(name, -100.0)) - touched
		t.check(after >= WarBattleLine.TURN_AFTER - DT - 0.001 and after <= WarBattleLine.TURN_AFTER + DT + 0.001, "%s turns in after TURN_AFTER, not before (%f)" % [name, after])
	t.check(c[0].face.distance_to(Vector2(0.0, -1.0)) < 0.01, "left faces (0, -1): %s" % c[0].face)
	t.check(c[2].face.distance_to(Vector2(0.0, 1.0)) < 0.01, "right faces (0, 1): %s" % c[2].face)
	for x in [c[0], c[2]]:
		t.check(x.state == WarBattleLine.State.TURN_IN and x.touching, "%s reaches the body's side" % x.name)
		t.check(x.at.distance_to(x.home) <= WarBattleLine.TURN_MAX + 0.001, "%s stays within 7 of home (%f)" % [x.name, x.at.distance_to(x.home)])
	# the inner end level with the body's front row, a contact's gap off its side
	t.check(c[0].at.distance_to(Vector2(HOME_X - 6.2, 2.25 + 0.9)) < 0.05, "left stands along the body's side (%s)" % c[0].at)
	t.check(c[2].at.distance_to(Vector2(HOME_X - 6.2, -2.25 - 0.9)) < 0.05, "right stands along the body's side (%s)" % c[2].at)
	var told := _kinds(events, "turn")
	told.sort()
	t.check(told == ["left", "right"], "each turn is told once (%s)" % [told])


static func _second_body(t) -> void:
	var first := _body(1, 3.5, 0.0, 2.25)
	var second := _body(2, 6.0, 5.85, 2.0)
	var c := _three()
	var line := _line(c)
	var turned := false
	var list: Array[Dictionary] = [first, second]
	for i in 80:
		line.look(DT, list)
		turned = turned or c[0].state == WarBattleLine.State.TURN_IN
	t.check(not turned, "a body 6 before the left company keeps it in line")
	t.check(c[2].state == WarBattleLine.State.TURN_IN, "the right one turns all the same")
	var c2 := _three()
	var line2 := _line(c2)
	_step(line2, [first], 12.0)
	t.check(c2[0].state == WarBattleLine.State.TURN_IN, "left has turned")
	_step(line2, [first, second], DT)
	t.check(c2[0].state != WarBattleLine.State.TURN_IN, "and is called back (state %d)" % c2[0].state)
	t.check(c2[0].face.distance_to(F) < 0.01, "facing the foe again")
	_step(line2, [first, second], 15.0)
	t.check(c2[0].at.distance_to(c2[0].home + F * line2.out()) < 0.01, "back in its place in the line (%s)" % c2[0].at)


## A body not yet near the line but on the turn's clock: at home depth 0 the reckoning is from the home front, not the stepped one.
static func _other_body_out_of_reach_of_the_front(t) -> void:
	var c := _three()
	var line := _line(c)
	_step(line, [_body(1, 3.5, 0.0, 2.25), _body(2, 9.0, 5.85, 2.0)], 20.0)
	t.check(c[0].state == WarBattleLine.State.TURN_IN, "a body 9 off does not hold the left company")


static func _centre_never_turns(t) -> void:
	var c := _three()
	var line := _line(c)
	var list: Array[Dictionary] = [_body(1, 3.5, 5.85, 2.25)]
	var seen := {}
	for i in 80:
		line.look(DT, list)
		seen[c[1].state] = true
	t.check(not seen.has(WarBattleLine.State.TURN_IN), "the centre never turns in")
	t.check(c[2].state != WarBattleLine.State.TURN_IN, "nor the far company while the centre touches nobody")


static func _home_again(t) -> void:
	var c := _three()
	var line := _line(c)
	_step(line, [_body(1, 3.5, 0.0, 2.25)], 20.0)
	var out := line.out()
	var ev := _step(line, [], WarBattleLine.BACK_AFTER - DT)
	t.near(line.out(), out, 0.0001, "the line waits 3 s before it goes")
	t.check(c[0].state != WarBattleLine.State.TURN_IN, "the turned company leaves when its body is gone")
	ev.append_array(_step(line, [], 2.0 * DT))
	t.check(c[1].state == WarBattleLine.State.BACK, "then it walks home (state %d)" % c[1].state)
	ev.append_array(_step(line, [], 20.0))
	_all_home(t, c, "after the fight")
	t.near(line.out(), 0.0, 0.0001, "the line is home")
	t.check(_kinds(ev, "back") == [""], "coming home is told once (%s)" % [_kinds(ev, "back")])


static func _trace(c: WarBattleLine.Company) -> String:
	return "%d %.3f %.3f %.1f %.1f %s" % [c.state, c.at.x, c.at.y, c.face.x, c.face.y, c.touching]


static func _broken(t) -> void:
	var whole := _three()
	var short := _three()
	short[0].broken = true
	var a := _line(whole)
	var b := _line(short)
	var list: Array[Dictionary] = [_body(1, 3.5, 0.0, 2.25)]
	var same := true
	for i in 80:
		a.look(DT, list)
		b.look(DT, list)
		for k in [1, 2]:
			same = same and _trace(whole[k]) == _trace(short[k])
	t.check(same, "a broken left company changes nothing for the others")
	t.check(short[0].state == WarBattleLine.State.STAND and short[0].at == short[0].home, "a broken company is skipped")
	# broken in the middle of its turn; and an empty one
	var c := _three()
	var line := _line(c)
	_step(line, list, 12.0)
	c[0].broken = true
	c[2].alive = 0
	var ev := _step(line, list, 5.0)
	t.check(c[1].state == WarBattleLine.State.FIGHT, "the centre fights on")
	t.check(c[0].state == WarBattleLine.State.STAND and c[2].state == WarBattleLine.State.STAND and ev.is_empty(), "and nobody waits for the gone")


static func _rallied(t) -> void:
	var c := _three()
	c[0].broken = true
	var line := _line(c)
	var list: Array[Dictionary] = [_body(1, 3.5, 0.0, 8.5)]
	_step(line, list, 10.0)
	c[0].broken = false
	_step(line, list, DT)
	t.check(c[0].at.distance_to(c[0].home) <= WarBattleLine.WALK * DT + 0.001, "a rallied company walks out, it does not jump")
	_step(line, list, 8.0)
	t.check(c[0].at.distance_to(c[1].at - c[1].home + c[0].home) < 0.01 and c[0].state == WarBattleLine.State.FIGHT, "and takes its place")


static func _small(t) -> void:
	var one: Array[WarBattleLine.Company] = [_company("centre", 0.0, 0.5)]
	var line := _line(one)
	_step(line, [_body(1, 3.5, 0.0, 2.25)], 12.0)
	t.check(one[0].state == WarBattleLine.State.FIGHT, "one company alone steps out and fights")
	var none: Array[WarBattleLine.Company] = []
	t.check(_step(_line(none), [_body(1, 3.5, 0.0, 2.25)], 1.0).is_empty(), "no company, no error")


static func _ground(t) -> void:
	var c := _three()
	var line := _line(c)
	line.ground = func(from: Vector2, to: Vector2, _half: float) -> Vector2: return from + (to - from).limit_length(1.0)
	_step(line, [_body(1, 3.5, 0.0, 8.5)], 10.0)
	t.near(line.out(), 1.0, 0.001, "the ground holds the line")
	for x in c:
		t.near((x.at - x.home).dot(F), 1.0, 0.001, "%s stops with the others" % x.name)
	# one company's ground holds them all, and ground lost under the line brings it back at once
	var c2 := _three()
	var line2 := _line(c2)
	_step(line2, [_body(1, 3.5, 0.0, 8.5)], 10.0)
	line2.ground = _hole(0.0, 9.0)
	_step(line2, [_body(1, 3.5, 0.0, 8.5)], DT)
	t.near(line2.out(), 0.0, 0.001, "a pit before the left company brings the whole line in")
	t.near(c2[2].at.distance_to(c2[2].home), 0.0, 0.001, "the right one with it")


## Ground with a hole before the left company, from `lo` to `hi` before its home, across the line: nobody walks into it from either side, and who stands in it may walk out toward home.
static func _hole(lo: float, hi: float) -> Callable:
	return func(from: Vector2, to: Vector2, _half: float) -> Vector2:
		var a := (from - Vector2(HOME_X, 0.0)).dot(F)
		var b := (to - Vector2(HOME_X, 0.0)).dot(F)
		if from.y <= 1.0 or (a <= lo and b <= lo) or (a >= hi and b >= hi):
			return to
		if a <= lo:
			return from + F * (lo - a)
		if a >= hi:
			return from + F * (hi - a)
		return to if b < a and hi > 5.0 else from


## A hole opens between the line, which stands out, and its home: the line stays out while it has a body before it, walks home as far as it can, waits there for 2 s, then goes on and is home; for a fire it waits
## until it is out. Ahead of it the hole does not hold it from walking home.
static func _hole_behind(t) -> void:
	for fire in [false, true]:
		var c := _three()
		var line := _line(c)
		_step(line, [_body(1, 3.5, 0.0, 8.5)], 10.0)
		t.near(line.out(), 2.6, 0.001, "(the line is out)")
		line.ground = _hole(0.8, 1.4)
		if fire:
			line.burning = func(_from: Vector2, _to: Vector2, _half: float) -> bool: return true
		var events := _step(line, [_body(1, 3.5, 0.0, 8.5)], 5.0)
		t.check(absf(line.out() - 2.6) < 0.001 and events.is_empty(), "what opens behind it does not draw the line back (%.2f)" % line.out())
		_step(line, [], WarBattleLine.BACK_AFTER + 1.2 / WarBattleLine.WALK + 1.0)
		t.near(line.out(), 1.4, 0.001, "nobody near, it walks home as far as the edge")
		_step(line, [], 0.5)
		t.near(line.out(), 1.4, 0.001, "and waits there")
		_step(line, [], 5.0)
		if fire:
			t.near(line.out(), 1.4, 0.001, "a fire it waits for")
			line.ground = Callable()
			line.burning = Callable()
			_step(line, [], 3.0)
		t.near(line.out(), 0.0, 0.001, "then it goes on, and is home")
	var c2 := _three()
	var line2 := _line(c2)
	_step(line2, [_body(1, 3.5, 0.0, 8.5)], 10.0)
	line2.ground = _hole(2.8, 3.4)
	_step(line2, [_body(1, 3.5, 0.0, 8.5)], 2.0)
	t.near(line2.out(), 2.6, 0.001, "a hole before it leaves it where it stands")
	_step(line2, [], 10.0)
	t.near(line2.out(), 0.0, 0.001, "and it walks home from it")


static func _side_pose(t) -> void:
	var left := _company("left", 5.85)
	# P2's numbers: the line out by 2.6, the body's front a contact's gap beyond it
	var wide := WarBattleLine.side_pose(left, _body(1, 3.5, 0.0, 2.25), F)
	t.near((wide.at as Vector2).distance_to(left.home), 6.76, 0.01, "beside a block of half width 2.25")
	var slim := WarBattleLine.side_pose(left, _body(1, 3.5, 0.0, 1.125), F)
	t.near((slim.at as Vector2).distance_to(left.home), 7.0, 0.001, "beside one of 1.125 it slides to 7")
	t.near((HOME_X - (slim.at as Vector2).x), 3.5 + 2.7 - 0.34, 0.01, "by 0.34 toward our line")
	t.near((slim.at as Vector2).y, 1.125 + 0.9, 0.001, "still a contact's gap off its side")
	t.check(WarBattleLine.side_pose(left, _body(1, 3.5, 0.0, 0.5), F).is_empty(), "too far for a slide of 0.45: none")
	var right := _company("right", -5.85)
	t.check((WarBattleLine.side_pose(right, _body(1, 3.5, 0.0, 2.25), F).face as Vector2).distance_to(Vector2(0.0, 1.0)) < 0.01, "the right one faces left")


## The three with the left and right turned in on a body before the centre.
static func _turned(body: Dictionary) -> Array:
	var c := _three()
	var line := _line(c)
	_step(line, [body], 24.0)
	return [c, line]


static func _released(t, x: WarBattleLine.Company, what: String) -> void:
	t.check(x.state != WarBattleLine.State.TURN_IN, "%s: %s is let go (state %d)" % [what, x.name, x.state])
	t.check(not x.touching, "%s: %s touches nothing" % [what, x.name])
	t.check(x.face.distance_to(F) < 0.01, "%s: %s faces the foe again (%s)" % [what, x.name, x.face])


static func _walked_away(t) -> void:
	var set_up := _turned(_body(1, 3.5, 0.0, 2.25))
	var c: Array[WarBattleLine.Company] = set_up[0]
	var line: WarBattleLine = set_up[1]
	t.check(c[0].state == WarBattleLine.State.TURN_IN, "left has turned")
	var v := 3.5
	for i in 200:
		v = minf(v + 0.6 * DT, 33.5)
		var list: Array[Dictionary] = [_body(1, v, 0.0, 2.25)]
		line.look(DT, list)
	_released(t, c[0], "the body walks 30 up the field")
	_step(line, [_body(1, 33.5, 0.0, 2.25)], 30.0)
	_all_home(t, c, "after it has walked away")
	# and one that is suddenly far off is not touched across the gap
	var again := _turned(_body(1, 3.5, 0.0, 2.25))
	_step(again[1], [_body(1, 33.5, 0.0, 2.25)], DT)
	_released(t, (again[0] as Array[WarBattleLine.Company])[0], "the body is 30 up the field")


static func _vanished(t) -> void:
	var set_up := _turned(_body(1, 3.5, 0.0, 2.25))
	var c: Array[WarBattleLine.Company] = set_up[0]
	_step(set_up[1], [_body(2, 3.5, 0.0, 2.25)], DT)
	_released(t, c[0], "its body is gone from the list")


## Past TURN_MAX by a hair, with the body's side still before the company: it holds its place; further off, it goes.
static func _held_at_the_limit(t) -> void:
	var set_up := _turned(_body(1, 3.5, 0.0, 1.125))
	var c: Array[WarBattleLine.Company] = set_up[0]
	var line: WarBattleLine = set_up[1]
	var at := c[0].at
	_step(line, [_body(1, 3.5, 0.0, 0.9)], 2.0)
	t.check(c[0].state == WarBattleLine.State.TURN_IN and c[0].at.distance_to(at) < 0.01, "it holds beside a body thinned a little")
	_step(line, [_body(1, 3.5, 0.0, 0.5)], DT)
	_released(t, c[0], "the side has drawn off")


static func _past_the_line(t) -> void:
	for v in [-20.0, -7.5, 7.5, 20.0]:
		t.check(WarBattleLine.side_pose(_company("left", 5.85), _body(1, v, 0.0, 2.25), F).is_empty(), "no turn on a front row %f from home" % v)
	t.check(WarBattleLine.side_pose(_company("left", 5.85), _body(1, -6.9, -1.0, 0.2), F).is_empty(), "no slide forward onto a body behind")
	var set_up := _turned(_body(1, 3.5, 0.0, 2.25))
	var c: Array[WarBattleLine.Company] = set_up[0]
	_step(set_up[1], [_body(1, 0.5, 0.0, 2.25)], DT)
	_released(t, c[0], "its body has gone past the line")


static func _side_kept(t) -> void:
	var set_up := _turned(_body(1, 3.5, 0.0, 2.25))
	var c: Array[WarBattleLine.Company] = set_up[0]
	var was := c[0].at
	_step(set_up[1], [_body(1, 3.5, 8.0, 2.25)], DT)
	_released(t, c[0], "its body has crossed to its other side")
	t.check(c[0].at.distance_to(was) <= WarBattleLine.WALK * DT + 0.001, "and it does not jump")


static func _touch_remembered(t) -> void:
	var c := _three()
	var line := _line(c)
	var touching: Array[Dictionary] = [_body(1, 3.5, 0.0, 2.25)]
	var drawn: Array[Dictionary] = [_body(1, 4.0, 0.0, 2.25)]
	_step(line, touching, 4.5)
	var missed := false
	for i in 40:
		line.look(DT, drawn if i % 6 == 0 else touching)
		if i == 0:
			missed = not c[1].touching and c[1].state != WarBattleLine.State.FIGHT
	t.check(missed, "a look without a touch is no FIGHT")
	t.check(c[0].state == WarBattleLine.State.TURN_IN, "one untouched look does not start the count again")
	# a body's front row falls and the next steps up: its nearest man is out of the centre's touch for 2 s in every 3 (measured at the Capital: 1 to 2.5 s, again and again)
	var c3 := _three()
	var line3 := _line(c3)
	_step(line3, touching, 4.5)
	for i in 40:
		line3.look(DT, touching if i % 12 < 4 else drawn)
	t.check(c3[0].state == WarBattleLine.State.TURN_IN, "a company turns in beside a body whose front row falls and is filled again")
	var c2 := _three()
	var line2 := _line(c2)
	for i in 40:
		if c2[0].free_for <= 0.0:
			line2.look(DT, touching)
	t.check(c2[0].free_for > 0.0 and c2[0].state != WarBattleLine.State.TURN_IN, "the count runs")
	_step(line2, drawn, WarBattleLine.TOUCH_KEEP + 2.0 * DT)
	t.near(c2[0].free_for, 0.0, 0.0001, "a touch lost for longer is forgotten")


## Which of the three touch a body of half width `hw` at `u`, once the line has stepped out to it.
static func _touched_by(u: float, hw: float) -> Array:
	var c := _three()
	var line := _line(c)
	_step(line, [_body(1, 3.5, u, hw, 0.0)], 5.0)
	var out := []
	for x in c:
		if x.touching and x.state == WarBattleLine.State.FIGHT:
			out.append(x.name)
	return out


static func _narrow(t) -> void:
	t.check(_touched_by(5.85, 0.0) == ["left"], "a single man inside a company's span counts for it (%s)" % [_touched_by(5.85, 0.0)])
	t.check(_touched_by(9.5, 0.0).is_empty(), "one outside every span counts for none")
	t.check(_touched_by(0.0, 2.25) == ["centre"], "a body 4.5 wide before the centre counts for neither outer company (%s)" % [_touched_by(0.0, 2.25)])
	t.check(_touched_by(2.925, 1.125) == ["left", "centre"], "a body 2.25 wide on a seam counts for both (%s)" % [_touched_by(2.925, 1.125)])


static func _way_home_shut(t) -> void:
	var set_up := _turned(_body(1, 3.5, 0.0, 2.25))
	var c: Array[WarBattleLine.Company] = set_up[0]
	var line: WarBattleLine = set_up[1]
	var at := c[0].at
	# the line's own ground (from a home) is open; the left company cannot take a step from where it stands
	line.ground = func(from: Vector2, to: Vector2, _half: float) -> Vector2: return from if from.distance_to(at) < 0.01 else to
	_step(line, [], 1.75)
	t.check(c[0].at.distance_to(at) < 0.01, "shut in, it waits")
	_step(line, [], 0.5)
	t.check(c[0].at.distance_to(c[0].home + F * line.out()) < 0.01, "after 2 s its place is its slot (%s)" % c[0].at)


## A body that wavers across a limit (another body 7 before the left company's home, then the turned company's own body about our front row) calls it back once: it does not go back and forth.
static func _wavers(t) -> void:
	for row: Array in [["another body wavers 7 off", 7.3, 3.5, 0.5, 0.0, 20], ["its own body wavers across our front row", INF, -0.9, 0.0, 0.4, 16]]:
		var c := _three()
		var line := _line(c)
		var turns := 0
		var backs := 0
		var was := false
		for i in 960:  # (240 s; the body stands 5 or 4 s on each side of the limit)
			var sway := 1.0 if (i / int(row[5])) % 2 == 0 else -1.0
			var list: Array[Dictionary] = [_body(1, float(row[2]) + sway * float(row[4]), 0.0, 2.25)]
			if float(row[1]) < INF:
				list.append(_body(2, float(row[1]) + sway * float(row[3]), 5.85, 2.0))
			turns += _kinds(line.look(DT, list), "turn").count("left")
			var now := c[0].state == WarBattleLine.State.TURN_IN
			backs += 1 if was and not now else 0
			was = now
		t.check(turns >= 1 and turns <= 2 and backs <= 1, "%s: the left company turns once and is called back once at the most in 240 s (%d turns, %d back)" % [row[0], turns, backs])
	# called back, it turns again once the other body has drawn well off
	var c2 := _three()
	var line2 := _line(c2)
	_step(line2, [_body(1, 3.5, 0.0, 2.25)], 12.0)
	_step(line2, [_body(1, 3.5, 0.0, 2.25), _body(2, 6.0, 5.85, 2.0)], 12.0)
	t.check(line2.in_line(0) and line2.in_line(1) and not line2.in_line(2), "called back it stands in line again; the right one is still turned in")
	_step(line2, [_body(1, 3.5, 0.0, 2.25), _body(2, 7.3, 5.85, 2.0)], 12.0)
	t.check(line2.in_line(0), "7.3 off is not far enough")
	_step(line2, [_body(1, 3.5, 0.0, 2.25), _body(2, 12.0, 5.85, 2.0)], 12.0)
	t.check(not line2.in_line(0) and c2[0].state == WarBattleLine.State.TURN_IN, "12 off it turns in again")


## A deep block turned by `by` about the middle of its front rank, which stands `v` before home and `u` to the left.
static func _swung(id: int, v: float, u: float, hw: float, deep: float, by: float) -> Dictionary:
	var side := WarDeploy.side_of(F)
	var mid := Vector2(HOME_X, 0.0) + side * u + F * v
	var pts := PackedVector2Array()
	for i in 6:
		for j in int(deep / 0.6) + 1:
			pts.append(mid + (side * lerpf(-hw, hw, float(i) / 5.0) + F * 0.6 * float(j)).rotated(by))
	return {"id": id, "pts": pts, "lead": mid, "face": (-F).rotated(by), "hw": hw, "deep": deep}


## Halcyon's long block swings about its lead as it presses: only its front rows count for what it lies before and where its side is, not how far its rear swings out.
static func _swings(t) -> void:
	var c := _three()
	var line := _line(c)
	var turns := 0
	var touched := false
	for i in 480:  # (120 s, a swing in 20 s; it stands before the right company alone)
		var list: Array[Dictionary] = [_swung(1, 3.5, -4.9, 2.25, 15.0, deg_to_rad(25.0) * sin(float(i) * DT * TAU / 20.0))]
		turns += _kinds(line.look(DT, list), "turn").size()
		touched = touched or c[1].touching
	t.check(not touched and turns == 0, "a block before the right company whose rear swings out is not before the centre, and nobody turns in on it (%d turns)" % turns)
	var c2 := _three()
	var line2 := _line(c2)
	var most := 0.0
	var on := 0
	for i in 480:
		var list: Array[Dictionary] = [_swung(1, 3.5, 0.0, 2.25, 15.0, deg_to_rad(25.0) * sin(float(i) * DT * TAU / 20.0))]
		line2.look(DT, list)
		if i > 120 and c2[0].state == WarBattleLine.State.TURN_IN:
			on += 1
			most = maxf(most, absf((c2[0].at - Vector2(HOME_X, 0.0)).dot(WarDeploy.side_of(F)) - 2.25 - WarBattleLine.CONTACT_GAP))
	t.check(on > 300 and most <= 1.5, "a company turned in on a swinging block stays at the side of its front (%d looks, %.2f off at the most)" % [on, most])


static func _same_twice(t) -> void:
	var runs: Array[String] = []
	for r in 2:
		var c := _three()
		var line := _line(c)
		var text := ""
		var v := 12.0
		for i in 240:
			v = maxf(v - 0.6 * DT, 3.5)
			var list: Array[Dictionary] = []
			if i < 150:
				list.append(_body(1, v, 0.0, 2.25))
			if i > 90 and i < 120:
				list.append(_body(2, 5.0, 5.85, 2.0))
			for e in line.look(DT, list):
				text += "%s %s;" % [e.kind, e.company]
			for x in c:
				text += _trace(x) + ";"
		runs.append(text)
	t.check(runs[0] == runs[1], "the same script gives the same battle")
