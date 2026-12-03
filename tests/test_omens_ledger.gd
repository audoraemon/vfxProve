extends RefCounted
## OmensLedger (Tier 2): the Three Omens' sign rules, pure logic over hand-built WitnessLog-shaped events.

var _crowds: Array = []


func _make() -> OmensLedger:
	_crowds = []
	for _c in 3:
		var m: Array = []
		for _i in 8:
			m.append(RefCounted.new())
		_crowds.append(m)
	return OmensLedger.new().setup(_crowds)


## An event whose witnesses are the first n members of each listed crowd ({crowd: n}).
func _ev(kind: StringName, time: float, seen: Dictionary) -> Dictionary:
	var w: Array = []
	for c in seen:
		for i in int(seen[c]):
			w.append(_crowds[c][i])
	return {"kind": kind, "key": "x", "at": Vector2.ZERO, "time": time, "witnesses": w, "victims": [], "factions": {}}


func _away() -> Array[bool]:
	return [false, false, false]


func _free() -> Array[bool]:
	return [true, true, true]


func _res(r: Array[Dictionary], crowd: int) -> StringName:
	for d in r:
		if d.crowd == crowd:
			return d.result
	return &"absent"


static func run(t) -> void:
	var s := new()
	var l := s._make()
	t.check(l.believers() == 0 and not l.won() and l.kind_of(0) == &"", "a new ledger has no believers")
	var r := l.offer(s._ev(&"death", 1.0, {0: 4}), s._away())
	t.check(s._res(r, 0) == &"believe" and l.kind_of(0) == &"death", "an unnatural sign seen by 4 with the priest away: believe")

	l = s._make()
	r = l.offer(s._ev(&"death", 1.0, {0: 3}), s._away())
	t.check(s._res(r, 0) == &"too_few" and l.kind_of(0) == &"", "3 witnesses: too_few")

	l = s._make()
	r = l.offer(s._ev(&"death", 1.0, {0: 5}), s._free())
	t.check(s._res(r, 0) == &"pending" and l.kind_of(0) == &"", "priest free: pending")
	l.explained(0)
	t.check(l.kind_of(0) == &"" and l.interrupted(0).result == &"none", "explained() drops it, nothing counts")

	l = s._make()
	l.offer(s._ev(&"death", 1.0, {0: 5}), s._free())
	var d := l.interrupted(0)
	t.check(d.result == &"believe" and l.kind_of(0) == &"death", "pending then interrupted(): the crowd believes")

	l = s._make()
	l.offer(s._ev(&"death", 1.0, {0: 5}), s._free())
	l.offer(s._ev(&"plague", 3.0, {0: 5}), s._free())
	t.check(l.interrupted(0).result == &"believe" and l.kind_of(0) == &"plague", "a newer pending sign replaces the older one")

	l = s._make()
	r = l.offer(s._ev(&"sky", 1.0, {0: 5}), s._away())
	t.check(s._res(r, 0) == &"opened" and l.kind_of(0) == &"", "a natural sign alone only opens")
	r = l.offer(s._ev(&"fire", 20.0, {0: 5}), s._away())
	t.check(s._res(r, 0) == &"believe" and l.kind_of(0) == &"fire", "a second sign of a different kind within 30 s: believe, the second sign's kind")

	l = s._make()
	l.offer(s._ev(&"sky", 1.0, {0: 5}), s._away())
	r = l.offer(s._ev(&"earth", 40.0, {0: 5}), s._away())
	t.check(s._res(r, 0) == &"opened" and l.kind_of(0) == &"", "a second natural sign after 30 s opens again, no belief")
	r = l.offer(s._ev(&"fire", 60.0, {0: 5}), s._away())
	t.check(s._res(r, 0) == &"believe", "...and the new opener then closes")

	l = s._make()
	l.offer(s._ev(&"sky", 1.0, {0: 5}), s._away())
	r = l.offer(s._ev(&"sky", 10.0, {0: 5}), s._away())
	t.check(s._res(r, 0) == &"opened" and l.kind_of(0) == &"", "the same natural kind twice does not close the pair")

	# the opening sign may be a held kind
	l = s._make()
	l.offer(s._ev(&"sky", 1.0, {0: 5}), s._away())
	l.offer(s._ev(&"earth", 2.0, {0: 5}), s._away())
	t.check(l.kind_of(0) == &"earth", "crowd 0 believes in earth")
	r = l.offer(s._ev(&"earth", 100.0, {1: 5}), s._away())
	t.check(s._res(r, 1) == &"opened", "the opening sign may be a held kind")
	r = l.offer(s._ev(&"fire", 110.0, {1: 5}), s._away())
	t.check(s._res(r, 1) == &"believe" and l.kind_of(1) == &"fire", "...and a fire closes it: crowd 1 believes in fire")

	# explained() cancels an open pair
	l = s._make()
	l.offer(s._ev(&"sky", 1.0, {0: 5}), s._away())
	r = l.offer(s._ev(&"earth", 6.0, {0: 5}), s._free())
	t.check(s._res(r, 0) == &"pending", "a natural closing sign with the priest free: pending")
	l.explained(0)
	r = l.offer(s._ev(&"fire", 8.0, {0: 5}), s._away())
	t.check(s._res(r, 0) == &"believe" and l.kind_of(0) == &"fire", "explained() drops only the pending sign: the earlier opener still closes")

	l = s._make()
	l.offer(s._ev(&"sky", 1.0, {0: 5}), s._free())
	l.explained(0)
	r = l.offer(s._ev(&"earth", 5.0, {0: 5}), s._away())
	t.check(s._res(r, 0) == &"opened" and l.kind_of(0) == &"", "an explained pending natural opener leaves the next natural sign only opening")

	l = s._make()
	l.offer(s._ev(&"sky", 1.0, {0: 5}), s._away())
	r = l.offer(s._ev(&"earth", 31.0, {0: 5}), s._away())
	t.check(s._res(r, 0) == &"believe", "a pair at exactly 30.0 s counts")
	l = s._make()
	l.offer(s._ev(&"sky", 1.0, {0: 5}), s._away())
	r = l.offer(s._ev(&"earth", 31.5, {0: 5}), s._away())
	t.check(s._res(r, 0) == &"opened", "a pair at 30.5 s does not")

	# held kinds as closing sign, and unnatural held openers
	l = s._make()
	l.offer(s._ev(&"fire", 1.0, {0: 5}), s._away())
	l.offer(s._ev(&"sky", 2.0, {0: 5}), s._away())
	l.offer(s._ev(&"earth", 50.0, {1: 5}), s._away())
	r = l.offer(s._ev(&"sky", 60.0, {1: 5}), s._away())
	t.check(s._res(r, 1) == &"held_kind" and l.kind_of(1) == &"", "a held kind as the closing sign: held_kind")

	l = s._make()
	l.offer(s._ev(&"death", 1.0, {0: 5}), s._away())
	r = l.offer(s._ev(&"death", 60.0, {1: 5}), s._away())
	t.check(s._res(r, 1) == &"held_kind" and l.kind_of(1) == &"", "an unnatural held kind alone: held_kind")
	r = l.offer(s._ev(&"fire", 80.0, {1: 5}), s._away())
	t.check(s._res(r, 1) == &"believe" and l.kind_of(1) == &"fire", "an unnatural held opener is closed by a new natural kind")

	l = s._make()
	l.offer(s._ev(&"death", 1.0, {0: 5}), s._away())
	l.offer(s._ev(&"death", 60.0, {1: 5}), s._away())
	r = l.offer(s._ev(&"fire", 95.0, {1: 5}), s._away())
	t.check(s._res(r, 1) == &"opened", "...but not after 30 s")

	# one event, two crowds
	l = s._make()
	r = l.offer(s._ev(&"death", 1.0, {0: 6, 1: 5}), s._away())
	t.check(s._res(r, 0) == &"believe" and s._res(r, 1) == &"other_crowd" and l.kind_of(1) == &"", "one event, two crowds: the larger witness count takes it")
	l = s._make()
	r = l.offer(s._ev(&"death", 1.0, {1: 5, 2: 5}), s._away())
	t.check(s._res(r, 1) == &"believe" and s._res(r, 2) == &"other_crowd", "a tie goes to the lower index")
	l = s._make()
	r = l.offer(s._ev(&"death", 1.0, {0: 3, 1: 4}), s._away())
	t.check(s._res(r, 1) == &"believe" and s._res(r, 0) == &"other_crowd", "only a crowd with 4+ can take it")
	l = s._make()
	r = l.offer(s._ev(&"death", 1.0, {0: 3, 1: 2}), s._away())
	t.check(s._res(r, 0) == &"too_few" and s._res(r, 1) == &"too_few", "nobody has 4: too_few for each crowd that saw it")
	l = s._make()
	l.offer(s._ev(&"death", 1.0, {0: 5}), s._away())
	r = l.offer(s._ev(&"fire", 2.0, {0: 5}), s._away())
	l.offer(s._ev(&"sky", 3.0, {0: 5}), s._away())
	t.check(l.kind_of(0) == &"death" and r.is_empty(), "a believing crowd stays believing")

	l = s._make()
	l.offer(s._ev(&"death", 1.0, {0: 5}), s._away())
	l.offer(s._ev(&"plague", 2.0, {1: 5}), s._away())
	t.check(l.believers() == 2 and not l.won(), "two believers do not win")
	l.offer(s._ev(&"madness", 3.0, {2: 5}), s._away())
	t.check(l.won() and l.believers() == 3, "won() after three different kinds")

	# members are held by reference: a person who joins later counts
	l = s._make()
	s._crowds[0].append(RefCounted.new())
	var ev := s._ev(&"death", 1.0, {0: 3})
	ev.witnesses.append(s._crowds[0][8])
	t.check(s._res(l.offer(ev, s._away()), 0) == &"believe", "the member arrays are held by reference")

	s._peek_matches_apply(t)


## peek() says what offer() then does (priest away): natural and unnatural kinds, an opener inside, at and outside the 30 s window, a same-kind
## opener, and a held kind.
func _peek_matches_apply(t) -> void:
	var cases := [
		["unnatural", &"death", [], null],
		["natural, no opener", &"sky", [], null],
		["natural, opener 10 s", &"fire", [[&"sky", 1.0]], null],
		["natural, opener exactly 30 s", &"fire", [[&"sky", 1.0]], 31.0],
		["natural, opener past 30 s", &"fire", [[&"sky", 1.0]], 31.5],
		["natural, same-kind opener", &"sky", [[&"sky", 1.0]], null],
		["natural held, no opener", &"sky", [], null, &"sky"],
		["natural held, closing opener", &"fire", [[&"sky", 1.0]], null, &"fire"],
		["unnatural held", &"death", [], null, &"death"],
	]
	var bad := PackedStringArray()
	for c: Array in cases:
		var l := _make()
		if c.size() > 4:
			if SignKinds.natural(c[4]):  # a natural kind is held only after a pair
				l.offer(_ev(&"fire" if c[4] == &"sky" else &"sky", 0.2, {1: 5}), _away())
			l.offer(_ev(c[4], 0.5, {1: 5}), _away())  # crowd 1 holds it
		for o: Array in c[2]:
			l.offer(_ev(o[0], o[1], {0: 5}), _away())
		var at: float = 11.0 if c[3] == null else c[3]
		var asked := l.peek(0, c[1], at)
		var did := _res(l.offer(_ev(c[1], at, {0: 5}), _away()), 0)
		if asked != did:
			bad.append("%s: %s vs %s" % [c[0], asked, did])
	t.check(bad.is_empty(), "peek() answers what offer() then does (%s)" % "; ".join(bad))
