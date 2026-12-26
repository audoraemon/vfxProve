extends RefCounted
## WarBattleLine's pure answers for the reserve (Task 7), Halcyon's place on our front (Task 8) and the engines' lane (Task 9).

const F := Vector2(-1.0, 0.0)  # the line faces Halcyon; side_of(F) is +y, our left


static func run(t) -> void:
	_reserve_each_why(t)
	_reserve_both(t)
	_reserve_one_stays(t)
	_reserve_errands(t)
	_reserve_dead_half(t)
	_reserve_last_half(t)
	_reserve_same_twice(t)
	_reserve_ends(t)
	_reserve_places(t)
	_reserve_worn_place(t)
	_free_front_cases(t)
	_free_front_property(t)
	_lane_cases(t)
	_lane_property(t)


# --- the reserve ---------------------------------------------------------------------------------------------------------------------


static func _company(name: String, y: float, full := 40) -> WarBattleLine.Company:
	var c := WarBattleLine.Company.new()
	c.name = name
	c.home = Vector2(28.0, y)
	c.half = 2.7
	c.at = c.home
	c.face = F
	c.alive = full
	c.set_meta(WarBattleLine.FULL_META, full)
	return c


static func _three() -> Array[WarBattleLine.Company]:
	var out: Array[WarBattleLine.Company] = [_company("left", 5.85), _company("centre", 0.0), _company("right", -5.85)]
	return out


static func _fighting(c: WarBattleLine.Company, alive: int) -> void:
	c.alive = alive
	c.touching = true
	c.state = WarBattleLine.State.FIGHT


static func _halves() -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"i": 0, "alive": 20, "busy": ""}, {"i": 1, "alive": 20, "busy": ""}]
	return out


## A body beside the line's left (`s` +1) or right end.
static func _end(id: int, s: int, away := 2.0) -> Dictionary:
	return {"id": id, "at": Vector2(28.0, float(s) * (8.55 + away)), "s": s}


static func _call(c: Array[WarBattleLine.Company], ends: Array, halves: Array[Dictionary]) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	list.assign(ends)
	return WarBattleLine.reserve_calls(c, list, halves)


## The director's part: each half takes its errand's "busy", or none.
static func _feed(halves: Array[Dictionary], calls: Array[Dictionary]) -> void:
	for h in halves:
		h.busy = ""
		for x in calls:
			if int(x.i) == int(h.i):
				h.busy = String(x.busy)


## "i:why" of every call, in the halves' order.
static func _told(calls: Array[Dictionary]) -> Array:
	var out := []
	for x in calls:
		out.append("%d:%s" % [x.i, x.why])
	out.sort()
	return out


static func _reserve_each_why(t) -> void:
	t.check(_call(_three(), [], _halves()).is_empty(), "nothing to do, nobody is sent")
	for side in [[0, 0, 1], [2, 1, -1]]:  # company, the near half, its side
		var c := _three()
		c[side[0]].broken = true
		var calls := _call(c, [], _halves())
		t.check(_told(calls) == ["%d:broke" % side[1]], "a broken company gets the near half (%s)" % [_told(calls)])
		if calls.size() == 1:
			t.check((calls[0].to as Vector2).distance_to(c[side[0]].home) < 0.01, "at its place (%s)" % calls[0].to)
		var e := _end(7, side[2])
		calls = _call(_three(), [e], _halves())
		t.check(_told(calls) == ["%d:end" % side[1]], "a body at an end gets the near half (%s)" % [_told(calls)])
		if calls.size() == 1:
			t.check((calls[0].to as Vector2).distance_to(e.at) < 0.01, "where it is")
		c = _three()
		_fighting(c[side[0]], 27)
		calls = _call(c, [], _halves())
		t.check(_told(calls) == ["%d:worn" % side[1]], "a worn company gets the near half (%s)" % [_told(calls)])
		c = _three()
		_fighting(c[side[0]], 28)
		t.check(_call(c, [], _halves()).is_empty(), "0.7 of its men is not worn")
		c = _three()
		c[side[0]].alive = 10
		t.check(_call(c, [], _halves()).is_empty(), "a worn company out of contact calls nobody")
	# the place of a broken company keeps the line's step
	var c := _three()
	for x in c:
		x.at = x.home + F * 2.0
	c[0].broken = true
	c[0].at = c[0].home
	var calls := _call(c, [], _halves())
	t.check(calls.size() == 1 and (calls[0].to as Vector2).distance_to(c[0].home + F * 2.0) < 0.01, "a broken place is in the stepped-out line (%s)" % [calls])
	t.check(_call(_three(), [_end(7, 1, 9.5)], _halves()).is_empty(), "a body 9 away is let be")


static func _reserve_both(t) -> void:
	var c := _three()
	c[0].broken = true
	var calls := _call(c, [_end(7, -1)], _halves())
	t.check(_told(calls) == ["0:broke", "1:end"], "broken left and riders on the right send both (%s)" % [_told(calls)])
	calls = _call(_three(), [_end(7, -1), _end(8, 1)], _halves())
	t.check(_told(calls) == ["0:end", "1:end"], "a body at each end sends both (%s)" % [_told(calls)])
	for x in calls:
		var near_left: bool = (x.to as Vector2).y > 0.0
		t.check(near_left == (int(x.i) == 0), "each half to its own side")
	c = _three()
	c[1].broken = true
	calls = _call(c, [_end(7, 1), _end(8, -1)], _halves())
	t.check(_told(calls) == ["0:end", "1:broke"], "with both ends called the broken centre still comes first, and the left end keeps its own half (%s)" % [_told(calls)])
	c = _three()
	c[0].broken = true
	calls = _call(c, [_end(7, 1), _end(8, -1)], _halves())
	t.check(_told(calls) == ["0:broke", "1:end"], "and the second half goes to the other side, not the same (%s)" % [_told(calls)])


static func _reserve_one_stays(t) -> void:
	var c := _three()
	_fighting(c[0], 10)
	_fighting(c[2], 20)
	var calls := _call(c, [], _halves())
	t.check(_told(calls) == ["0:worn"], "worn left and worn right send only one, to the worst (%s)" % [_told(calls)])
	c = _three()
	c[0].broken = true
	calls = _call(c, [_end(7, 1)], _halves())
	t.check(_told(calls) == ["0:broke"], "two calls on one side send one (%s)" % [_told(calls)])
	c = _three()
	_fighting(c[2], 10)
	calls = _call(c, [_end(7, 1)], _halves())
	t.check(_told(calls) == ["0:end"], "a worn company on the other side does not take the second (%s)" % [_told(calls)])


static func _reserve_errands(t) -> void:
	# broken: held until it rallies
	var c := _three()
	c[0].broken = true
	var h := _halves()
	_feed(h, _call(c, [], h))
	t.check(h[0].busy == "broke:left" and h[1].busy == "", "the errand is told back (%s)" % [h])
	for i in 3:
		_feed(h, _call(c, [], h))
	t.check(h[0].busy == "broke:left", "it holds the place while the company is away")
	c[0].broken = false
	t.check(_call(c, [], h).is_empty(), "rallied: it goes back to its post")
	# end: held while the body stands within 9, and by the same half
	h = _halves()
	h[1].busy = "end:7"
	var calls := _call(_three(), [_end(7, 1)], h)
	t.check(_told(calls) == ["1:end"], "a half keeps its own errand, near side or not (%s)" % [_told(calls)])
	t.check(_call(_three(), [], h).is_empty(), "the body gone, it goes back")
	t.check(_told(_call(_three(), [_end(7, 1, 7.5)], h)) == ["1:end"], "the body 10 away, a little over what sends it, it stays at it")
	t.check(_call(_three(), [_end(7, 1, WarBattleLine.END_AWAY_KEEP + 0.5)], h).is_empty(), "well away, it goes back")
	# the crossbows' man at (31.5, 12.8) is 7.8 from Aldermere's left company at home and 9.25 once the line has stepped out: the line's own step does not call the half home and send it again
	h = _halves()
	var bows: Dictionary = {"id": 4, "at": Vector2(31.5, 12.8), "s": 1}
	var told := []
	for look in 6:
		c = _three()
		for x in c:
			x.at = x.home + F * (WarBattleLine.STEP_MAX if look % 2 == 1 else 0.0)
		_feed(h, _call(c, [bows], h))
		told.append(h[0].busy)
	t.check(told == ["end:4", "end:4", "end:4", "end:4", "end:4", "end:4"], "nor does the line's step in and out (%s)" % [told])
	# worn: held while in contact, even between two touches
	c = _three()
	_fighting(c[0], 10)
	h = _halves()
	_feed(h, _call(c, [], h))
	t.check(h[0].busy == "worn:left", "sent to the worn company")
	c[0].touching = false
	c[0].state = WarBattleLine.State.MEET
	t.check(_told(_call(c, [], h)) == ["0:worn"], "one look without a touch does not bring it back")
	_fighting(c[2], 5)
	t.check(_told(_call(c, [], h)) == ["0:worn"], "and a worse one elsewhere does not move it")
	c[0].state = WarBattleLine.State.BACK
	c[2].touching = false
	c[2].state = WarBattleLine.State.BACK
	t.check(_call(c, [], h).is_empty(), "out of contact: it goes back")
	# a broken company takes over from a worn one
	c = _three()
	_fighting(c[0], 10)
	h = _halves()
	_feed(h, _call(c, [], h))
	c[2].broken = true
	calls = _call(c, [], h)
	t.check(_told(calls) == ["1:broke"], "the worn errand is dropped, one half still stays (%s)" % [_told(calls)])


static func _reserve_dead_half(t) -> void:
	var c := _three()
	c[0].broken = true
	var h := _halves()
	h[0].alive = 0
	h[0].busy = "broke:left"
	var calls := _call(c, [], h)
	t.check(_told(calls) == ["1:broke"], "a half with nobody alive is never sent (%s)" % [_told(calls)])
	h[1].alive = 0
	t.check(_call(c, [_end(7, -1)], h).is_empty(), "nor the other")


## One half left and both outer places empty: it takes the one on its own side and does not walk past it to the other (seen at the Capital: the right half crossed the whole line to the left place).
static func _reserve_last_half(t) -> void:
	for alive in [0, 1]:
		var c := _three()
		c[0].broken = true
		c[2].broken = true
		var h := _halves()
		h[1 - alive].alive = 0
		var calls := _call(c, [], h)
		t.check(_told(calls) == ["%d:broke" % alive] and calls.size() == 1 and (calls[0].to as Vector2).distance_to(c[0 if alive == 0 else 2].home) < 0.01, "the last half (%d) takes the empty place on its own side (%s)" % [alive, calls])
		calls = _call(_three(), [_end(7, 1), _end(8, -1)], h)
		t.check(calls.size() == 1 and String(calls[0].busy) == ("end:7" if alive == 0 else "end:8"), "and the body at its own end (%s)" % [calls])
		c[1].broken = true
		calls = _call(c, [], h)
		t.check(calls.size() == 1 and String(calls[0].busy) == "broke:centre", "the centre's place still comes first (%s)" % [calls])
		c = _three()
		c[0 if alive == 1 else 2].broken = true
		calls = _call(c, [_end(7, 1 if alive == 0 else -1)], h)
		t.check(_told(calls) == ["%d:broke" % alive], "and a broken company on the other side before a body on its own (%s)" % [calls])


static func _reserve_same_twice(t) -> void:
	var runs := []
	for r in 2:
		var c := _three()
		c[1].broken = true
		var h := _halves()
		var text := ""
		for i in 6:
			var calls := _call(c, [_end(7, 1), _end(8, -1)] if i % 3 != 2 else [], h)
			_feed(h, calls)
			text += str(_told(calls))
		runs.append(text)
	t.check(runs[0] == runs[1], "the same calls twice")



# --- the reserve on the field --------------------------------------------------------------------------------------------------------


## The three companies in a line that has stepped out by `out`.
static func _stepped(out: float, c := _three()) -> WarBattleLine:
	var line := WarBattleLine.new().setup(F, c)
	line._out = out
	for x in c:
		x.at = x.home + F * out
	return line


## A body of men a half apart: across from `u0` to `u1` (+ our left, from the line's middle), its front `v` before the line's home, `deep` deep.
static func _body(id: int, u0: float, u1: float, v: float, deep := 1.2) -> Dictionary:
	var pts := PackedVector2Array()
	for k in maxi(roundi((u1 - u0) / 0.5), 0) + 1:
		for j in roundi(deep / 0.6) + 1:
			pts.append(Vector2(28.0 - v - 0.6 * j, minf(u0 + 0.5 * k, u1)))
	return {"id": id, "pts": pts, "lead": Vector2(28.0 - v, (u0 + u1) * 0.5), "face": -F, "hw": (u1 - u0) * 0.5, "deep": deep}


static func _ends(line: WarBattleLine, bodies: Array, kept: Array = []) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	list.assign(bodies)
	var ids: Array[int] = []
	ids.assign(kept)
	return line.ends(list, ids)


## Which bodies are the reserve's: beside our end, behind the line, past our end by more than half of their width once they have come up to our front. (Our line goes from -8.55 to 8.55.)
static func _reserve_ends(t) -> void:
	var line := _stepped(2.0)
	t.check(_ends(line, [_body(1, -2.0, 2.0, 2.9), _body(2, 5.0, 9.5, 2.9)]).is_empty(), "a body before our line is the line's")
	t.check(_ends(line, [_body(1, 9.5, 13.0, 8.0)]).is_empty(), "one still 6 before our front is nobody's yet")
	var got := _ends(line, [_body(3, 10.0, 12.0, -1.0, 0.0), _body(4, -12.0, -10.0, 0.0, 0.0)])
	t.check(got.size() == 2 and int(got[0].id) == 3 and int(got[0].s) == 1 and int(got[1].id) == 4 and int(got[1].s) == -1, "a body beside each end, with its side (%s)" % [got])
	if got.size() == 2:
		t.check((got[0].at as Vector2).distance_to(Vector2(29.0, 10.0)) < 0.01 and (got[1].at as Vector2).distance_to(Vector2(28.0, -10.0)) < 0.01, "at its man nearest to us (%s, %s)" % [got[0].at, got[1].at])
	got = _ends(line, [_body(5, -2.0, 1.0, -3.0)])
	t.check(got.size() == 1 and int(got[0].s) == -1, "a body behind the line, on the side it stands more to (%s)" % [got])
	got = _ends(line, [_body(6, 7.5, 11.5, 2.9)])
	t.check(got.size() == 1 and (got[0].at as Vector2).y > 8.5, "a body that has come up mostly past our end, at its nearest man out there (%s)" % [got])
	t.check(_ends(line, [_body(6, 6.0, 10.0, 2.9)]).is_empty() and _ends(line, [_body(6, 6.0, 10.0, 2.9)], [6]).size() == 1, "with 0.7 of it before our line it is the line's, unless a half is at it")
	t.check(_ends(line, [_body(6, 4.5, 9.0, 2.9)], [6]).is_empty(), "wholly before us it is the line's for good")
	t.check(_ends(line, [_body(7, 0.0, 0.0, 3.0, 0.0)]).is_empty(), "one man before our line is before it (the Champion)")
	# a body whose men have come through the line, its lead still pressing before it (seen at the Capital: 74 men behind our front, and nobody was sent)
	var pressing := _body(9, 3.0, 7.0, 2.9)
	var through := pressing.duplicate()
	through.pts = (pressing.pts as PackedVector2Array) + PackedVector2Array([Vector2(28.4, 4.0), Vector2(28.9, 4.4), Vector2(29.4, 4.1)])
	got = _ends(line, [through])
	t.check(got.size() == 1 and int(got[0].s) == 1 and (got[0].at as Vector2).x > 28.0, "three men behind our rear row: the body is behind the line, at the nearest of them (%s)" % [got])
	var one := pressing.duplicate()
	one.pts = (pressing.pts as PackedVector2Array) + PackedVector2Array([Vector2(28.9, 4.4)])
	t.check(_ends(line, [one]).is_empty() and _ends(line, [one], [9]).size() == 1, "one man who has slipped through calls nobody, but a half that is at them stays for the last")
	var among := pressing.duplicate()
	among.pts = (pressing.pts as PackedVector2Array) + PackedVector2Array([Vector2(26.5, 4.0), Vector2(26.9, 4.4), Vector2(27.2, 4.1)])
	t.check(_ends(line, [among]).is_empty(), "men among our own rows are the line's")
	# the line without its left company ends at the centre's
	var c := _three()
	c[0].broken = true
	line = _stepped(2.0, c)
	got = _ends(line, [_body(8, 5.0, 8.0, 2.9)])
	t.check(got.size() == 1 and int(got[0].s) == 1, "before the place of a company that is gone it is at our end (%s)" % [got])
	for x in c:
		x.alive = 0
	t.check(_ends(line, [_body(8, 5.0, 8.0, 2.9)]).is_empty(), "no company left, no line")


## Where a half stands at a body: between it and the post, a contact's gap off, or beside our end when the body is still before our front.
static func _reserve_places(t) -> void:
	var line := _stepped(2.0)
	var post := Vector2(31.0, 3.5)
	var p := line.end_place(_body(1, 12.8, 16.0, -3.5, 0.0), post, post, 1.6, false)  # (the crossbows' stand)
	var man := Vector2(31.5, 12.8)
	var at: Vector2 = p.at
	t.check(absf(at.distance_to(man) - WarBattleLine.CONTACT_GAP) < 0.01 and at.distance_to(post) < man.distance_to(post) and p.face == Vector2.ZERO, "a contact's gap off its nearest man, on our side of him, facing whoever is nearest (%s)" % [p])
	p = line.end_place(_body(1, 7.0, 12.0, 2.9), post, post, 1.6, false)
	at = p.at
	t.check(absf(at.x - 26.0) < 0.01 and at.y - 1.6 > 8.55 and at.y < 11.0 and p.face == F, "a body before our front and past our end is met beside that end, in the line (%s)" % [p])
	p = line.end_place(_body(1, -12.0, -7.0, 2.9), Vector2(31.0, -3.5), Vector2(31.0, -3.5), 1.6, false)
	t.check(absf((p.at as Vector2).y + at.y) < 0.01, "at the right end the same the other way round (%s)" % [p])
	p = line.end_place(_body(1, 9.0, 12.0, 2.4), post, post, 1.6, false)
	t.check(absf((p.at as Vector2).x - 26.5) < 0.01, "never nearer than a contact's gap (%s)" % [p])
	p = line.end_place(_body(1, 3.5, 3.5, -3.0, 0.0), post, post, 1.6, false)
	t.check(not p.is_empty() and is_finite((p.at as Vector2).x) and is_finite((p.at as Vector2).y), "one who stands on the post itself (%s)" % [p])
	var two := {"id": 1, "pts": PackedVector2Array([Vector2(30.0, 12.0), Vector2(33.0, 12.2)]), "lead": Vector2(31.5, 12.0), "face": Vector2(0.0, -1.0), "hw": 1.5, "deep": 0.0}
	at = line.end_place(two, post, Vector2(32.6, 11.2), 1.6, false).at
	t.check(absf(at.distance_to(Vector2(33.0, 12.2)) - WarBattleLine.CONTACT_GAP) < 0.01, "of its men the one nearest to where the half is: it does not cross from one to the other (%s)" % at)
	# a man who hovers at our front: the half keeps the kind of place it has, and goes to the other only when he is a contact's gap behind the front (and back once he is before it)
	var beside := false
	var places := []
	for look in 6:
		var w := line.end_place(_body(1, 10.0, 10.0, 2.1 if look % 2 == 0 else 1.9, 0.0), post, post, 1.6, beside)
		beside = w.beside
		places.append(w.beside)
	t.check(places == [true, true, true, true, true, true], "a man at our front does not send it from one place to the other (%s)" % [places])
	t.check(not line.end_place(_body(1, 10.0, 10.0, 1.0, 0.0), post, post, 1.6, true).beside, "well behind our front he is met where he is")
	t.check(not line.end_place(_body(1, 10.0, 10.0, 1.9, 0.0), post, post, 1.6, false).beside, "and then so until he is before it again")
	t.check(line.end_place(_body(1, -2.0, 2.0, 2.9), post, post, 1.6, false).is_empty(), "a body the line has before it has no place for a half")
	# the place of a company that is gone
	var hole := Vector2(26.0, 5.85)
	var none: Array[Dictionary] = []
	t.check(line.hole_place(hole, post, 1.6, none).distance_to(hole) < 0.01, "an empty place is taken as it is")
	var there: Array[Dictionary] = [_body(1, 4.0, 8.0, 1.5)]
	t.check(line.hole_place(hole, post, 1.6, there).distance_to(Vector2(27.4, 5.85)) < 0.01, "a foe who has come into it is met a contact's gap before him (%s)" % line.hole_place(hole, post, 1.6, there))
	there = [_body(1, 4.0, 8.0, -2.8)]
	t.check(absf(line.hole_place(hole, post, 1.6, there).x - 31.0) < 0.01, "but never from behind the post")
	var slipped := _body(1, 4.0, 8.0, 1.5)
	slipped.pts = (slipped.pts as PackedVector2Array) + PackedVector2Array([Vector2(29.5, 5.0)])
	there = [slipped]
	t.check(line.hole_place(hole, post, 1.6, there).distance_to(Vector2(27.4, 5.85)) < 0.01, "one of them who has slipped past the half does not pull it back (%s)" % line.hole_place(hole, post, 1.6, there))
	there = [_body(1, 5.5, 5.5, 1.0, 0.0)]
	t.check(line.hole_place(hole, post, 1.6, there).distance_to(hole) < 0.01, "nor does one man alone keep it from the place")
	there = [_body(1, -4.0, 0.0, 0.5)]
	t.check(line.hole_place(hole, post, 1.6, there).distance_to(hole) < 0.01, "one beside it is no matter")


## Where in a worn company a half goes: behind the files that have lost the most, in the front row where nobody of them stands.
static func _reserve_worn_place(t) -> void:
	var gaps := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 3, 3, 3, 3])
	var w := WarBattleLine.worn_place(gaps, 4, 0.0)
	t.check(absf(float(w.x) - 4.5 * WarFormation.BLOCK_GAP_X) < 0.001 and int(w.rows) == 0, "into the hole at the company's end (%s)" % [w])
	w = WarBattleLine.worn_place(PackedInt32Array([1, 1, 1, 1, 1, 1, 1, 1]), 8, 0.0)
	t.check(absf(float(w.x)) < 0.001 and int(w.rows) == 2, "behind the two rows left of one worn alike (%s)" % [w])
	w = WarBattleLine.worn_place(PackedInt32Array([3, 3, 0]), 8, 0.0)
	t.check(absf(float(w.x)) < 0.001 and int(w.rows) == 1, "a company narrower than the half (%s)" % [w])
	gaps = PackedInt32Array([2, 1, 0, 0, 0, 0, 1, 2])
	var a := WarBattleLine.worn_place(gaps, 2, -1.0)
	var b := WarBattleLine.worn_place(gaps, 2, 1.0)
	t.check(float(a.x) < -1.0 and float(b.x) > 1.0, "of two holes alike the one it stands at (%s, %s)" % [a, b])


# --- the free front ------------------------------------------------------------------------------------------------------------------


static func _taken(spans: Array) -> Array[Vector2]:
	var out: Array[Vector2] = []
	out.assign(spans)
	return out


## How much of a body at `u` is on our front and in nobody's span, by cutting it into small pieces.
static func _free_by_pieces(u: float, hw: float, lo: float, hi: float, taken: Array[Vector2]) -> float:
	var n := 400
	var free := 0
	for k in n:
		var p := u - hw + 2.0 * hw * (float(k) + 0.5) / float(n)
		if p < lo or p > hi:
			continue
		var held := false
		for s in taken:
			held = held or (p >= s.x and p <= s.y)
		if not held:
			free += 1
	return float(free) / float(n)


static func _free_front_cases(t) -> void:
	t.near(WarBattleLine.free_front(-8.0, 8.0, _taken([]), 2.7, 1.5), 1.5, 0.001, "an empty front gives the wanted place")
	t.near(WarBattleLine.free_front(-8.0, 8.0, _taken([]), 2.7, 30.0), 8.0 - 0.4 * 2.7, 0.001, "past the end: as far as 0.7 of it is on the front")
	var one := _taken([Vector2(-2.7, 2.7)])
	t.near(WarBattleLine.free_front(-8.0, 8.0, one, 2.7, 0.0), 0.7 * 5.4, 0.001, "beside the body on the middle, on our left when both are as near")
	t.near(WarBattleLine.free_front(-8.0, 8.0, one, 2.7, -0.5), -0.7 * 5.4, 0.001, "or on the nearer side")
	var taken := _taken([])
	for i in 3:
		var u := WarBattleLine.free_front(-8.0, 8.0, taken, 2.7, 0.0)
		t.check(u != INF, "body %d finds room" % (i + 1))
		taken.append(Vector2(u - 2.7, u + 2.7))
	t.check(WarBattleLine.free_front(-8.0, 8.0, taken, 2.7, 0.0) == INF, "the fourth gets INF (%s)" % [taken])
	t.check(WarBattleLine.free_front(-8.0, 8.0, _taken([Vector2(-9.0, 9.0)]), 0.0, 0.0) == INF, "a lone man finds none on a full front")
	t.check(WarBattleLine.free_front(-1.0, 1.0, _taken([]), 2.7, 0.0) == INF, "a front too short for it")


static func _free_front_property(t) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261224
	var bad_over := 0
	var bad_none := 0
	var bad_near := 0
	var found := 0
	var none := 0
	for run in 300:
		var lo := rng.randf_range(-10.0, -1.0)
		var hi := rng.randf_range(1.0, 10.0)
		var taken := _taken([])
		for i in rng.randi_range(0, 4):
			var a := rng.randf_range(lo - 3.0, hi)
			taken.append(Vector2(a, a + rng.randf_range(0.0, 6.0)))
		var hw := rng.randf_range(0.3, 3.5)
		var want := rng.randf_range(lo - 4.0, hi + 4.0)
		var u := WarBattleLine.free_front(lo, hi, taken, hw, want)
		if u == INF:
			none += 1
		else:
			found += 1
			if _free_by_pieces(u, hw, lo, hi, taken) < 0.7 - 0.006:
				bad_over += 1
		# a sweep of every place: none fits when it says INF, and none that clearly fits is nearer than its answer
		var x := lo - hw
		while x <= hi + hw:
			if _free_by_pieces(x, hw, lo, hi, taken) >= 0.7 + 0.006:
				if u == INF:
					bad_none += 1
					break
				if absf(x - want) < absf(u - want) - 0.02:
					bad_near += 1
					break
			x += 0.05
	t.check(found > 50 and none > 20, "the layouts try both answers (%d, %d)" % [found, none])
	t.check(bad_over == 0, "no answer overlaps a taken span by more than the rule allows (%d)" % bad_over)
	t.check(bad_none == 0, "INF only when nothing fits (%d)" % bad_none)
	t.check(bad_near == 0, "the answer is the nearest to the wanted place (%d)" % bad_near)


# --- the lane ------------------------------------------------------------------------------------------------------------------------


static func _offs(points: PackedVector2Array) -> Array[Vector2]:
	var out: Array[Vector2] = []
	out.assign(Array(points))
	return out


static func _lane_cases(t) -> void:
	var gy := WarFormation.BLOCK_GAP_Y
	var offs: Array[Vector2] = [Vector2(-0.5, 0.0), Vector2(0.5, gy), Vector2(0.0, 0.0), Vector2(2.0, 0.0), Vector2(1.0, 0.0)]
	var got := WarBattleLine.lane_slots(offs, 0.0, 1.0, 3)
	t.check(got.size() == 5, "one place for each")
	t.check(got[0].distance_to(Vector2(-1.5, 3.0 * gy)) < 0.001, "half a unit inside the left edge goes half outside it, three rows back (%s)" % got[0])
	t.check(got[1].distance_to(Vector2(1.5, 4.0 * gy)) < 0.001, "and on the right (%s)" % got[1])
	t.check(got[2].distance_to(Vector2(2.0, 3.0 * gy)) < 0.001, "the man on the lane's middle goes to one side (%s)" % got[2])
	t.check(got[3] == offs[3] and got[4] == offs[4], "outside it, or at its edge, nobody moves")
	t.check(WarBattleLine.lane_slots(offs, 0.0, 0.0, 3) == offs, "a lane of no width is none")
	# the lane has moved on since it opened, its men parted at 0: each keeps his side of it, however near the other edge has come
	var on := WarBattleLine.lane_slots(offs, 0.7, 1.0, 3, 0.0)
	t.check(on[1].distance_to(Vector2(2.9, 4.0 * gy)) < 0.001 and on[2].distance_to(Vector2(3.4, 3.0 * gy)) < 0.001 and on[4].distance_to(Vector2(2.4, 3.0 * gy)) < 0.001,
		"a lane that has moved to the right keeps on its right those who went there (%s, %s, %s)" % [on[1], on[2], on[4]])
	t.check(on[0] == offs[0], "and lets go whom it has left")


static func _lane_property(t) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261225
	var inside := 0
	var moved_outside := 0
	var shared := 0
	var count := 0
	var moved := 0
	for files in range(2, 27):
		for run in 40:
			# a company: veterans in front (often none), spears behind them from the seat after the last veteran
			var vets := rng.randi_range(0, files * 2) if run % 2 == 0 else 0
			var spears := rng.randi_range(1, files * WarBattleLine.ROWS)
			var row0 := vets / files
			var rows := (vets + spears + files - 1) / files
			var vet_offs := _offs(WarFormation.wide_slots(vets, files))
			var spear_offs := _offs(WarFormation.wide_slots(spears, files, vets % files))
			var half := rng.randf_range(0.2, 2.2)
			var reach := float(files) * 0.5 * WarFormation.BLOCK_GAP_X + half + 1.0
			var x := rng.randf_range(-reach, reach)
			var half_used := WarBattleLine.LANE_HALF if run % 4 == 0 else half
			var split := rng.randf_range(-1.0, 1.0)
			var all: Array[Vector2] = []
			for part in [[vet_offs, 0], [spear_offs, row0]]:
				var offs: Array[Vector2] = part[0]
				var got := WarBattleLine.lane_slots(offs, x, half_used, rows, x + split) if run % 3 == 0 else WarBattleLine.lane_slots(offs, x, half_used, rows)
				count += int(got.size() != offs.size())
				for k in mini(got.size(), offs.size()):
					if absf(got[k].x - x) < half_used - 0.001:
						inside += 1
					if absf(offs[k].x - x) >= half_used and got[k] != offs[k]:
						moved_outside += 1
					moved += int(got[k] != offs[k])
					all.append(got[k] + Vector2(0.0, float(part[1]) * WarFormation.BLOCK_GAP_Y))
			for a in all.size():
				for b in range(a + 1, all.size()):
					if all[a].distance_to(all[b]) < 0.05:
						shared += 1
	t.check(moved > 1000, "the lanes cross the companies (%d moved)" % moved)
	t.check(count == 0, "one place for each man")
	t.check(inside == 0, "nobody is left in the lane (%d)" % inside)
	t.check(moved_outside == 0, "nobody outside it moves (%d)" % moved_outside)
	t.check(shared == 0, "no two men share a place (%d)" % shared)
